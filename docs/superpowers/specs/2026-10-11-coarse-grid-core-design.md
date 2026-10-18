# Coarse-grid core (piece 1) design

Date: 2026-10-11. Status: draft for review. Supersedes the simulation parts of `2026-04-05-alchemy-prototype-design.md`.

## 1. Purpose and scope

The prototype pivots to a coarse cell world: 96x72 cells of 8 px, full physics kept, chunky rendering, native desktop. This spec covers piece 1, the core that everything else builds on:

- the cell world and its data model (portions with owners),
- the three movers (liquid solver on the GPU, rigid bodies, cell-world passes) and how they meet each tick,
- powder, gas and heat passes, handoffs between movers, erosion and sediment,
- bodies as cell grids with coverage stamping, a resisting-medium force and shape changes,
- a port of the existing reaction rules onto portions, with latent heat,
- the composition renderer, the inspector, debug views and the perf monitor,
- tests, acceptance scenarios and removals.

Out of scope, later pieces: the reaction engine rewrite (piece 2), tools such as the burner dial, lid and stirring (piece 3), explainability beyond the inspector (piece 4), the level (piece 5).

Deferred physics, decided 2026-10-11: surface tension in the liquid solver; pressure and temperature dependent bubble volume; partial solid cells in the pressure solve; static friction between bodies and powder; cross-cell reactions.

## 2. Principles

- **Native desktop.** Compute shaders are allowed. CPU-side work is budgeted against a floor 5x slower than the M5 Max.
- **Cells are the unit.** No physical units anywhere. Inside a cell there is no distance; between cells the distance is one. Speeds are cells per second, rates are per second.
- **Emergence.** Behaviour comes from generic laws (gravity, density, pressure, viscosity, energy conservation, rate laws) and per-substance data. No situation-specific rules.
- **GDScript.** C++ only if the floor budget fails. Substances and body templates are data.
- **One grid.** Simulation and rendering share the 96x72 grid.

## 3. Architecture

```
          per frame (60 Hz)                       per tick (10 Hz, worker thread)
  Godot physics  ──bodies──┐                 ┌─────────────────────────────────┐
  liquid solver ──particles┤  stamp/merge ──▶│ build  heat  chemistry  powder  │
  (GPU, PIC/FLIP)          │                 │ gas  handoffs  eviction  sleep  │
                           │                 └──────────────┬──────────────────┘
  composition shader ◀─────┘ snapshot ◀── publish ◀── edits/spawns/body writes
```

Three movers own matter between ticks:

| mover | owns | runs |
|---|---|---|
| liquid solver (`ParticleFluidSolver`, GPU) | liquids, gas inside liquid (bubbles), sediment | per frame |
| cell bodies (Godot `RigidBody2D` + cell grid) | solid cells of each body | per frame |
| cell world (`src/cells/`) | powder in air, settled piles, atmosphere gas, walls | per tick |

The cell world is the meeting point, not the single source of truth. Every tick the solver and bodies stamp their matter into it, heat and chemistry run on the merged cells, and results go back to the owners as edits.

## 4. Cell world data

### 4.1 Constants

| name | value | meaning |
|---|---|---|
| `W`, `H` | 96, 72 | grid size; x right, y down, row 0 at the top |
| `CELL_PX` | 8 | screen pixels per cell; grid area 768x576 |
| `SLOTS` | 6 | portion slots per cell |
| `STAMP_SLOTS` | 8 | body stamp records per cell |
| `CHUNK` | 8 | chunk edge in cells; 12x9 chunks |
| `TICK_DT` | 0.1 | seconds per tick (10 Hz) |
| `PARTICLES_PER_CELL` | 8 | solver constant; one full cell |

### 4.2 Arrays

All state is packed arrays, one per field, so a pass is a pure function over arrays and can later move to C++ without a layout change. Slot arrays are indexed `cell * SLOTS + slot`.

Per slot:

| array | type | meaning |
|---|---|---|
| `substance` | Int32 | substance id, 0 = empty slot |
| `amount` | Float32 | see 4.3 |
| `owner` | Int32 | `OWNER_POWDER` 1, `OWNER_GAS` 2, `OWNER_LIQUID` 3, body `4 + body_id` |
| `solvent` | Int32 | slot index of the solvent for a dissolved portion, else -1 |

Per cell:

| array | type | meaning |
|---|---|---|
| `count` | Int32 | used slots |
| `temperature` | Float32 | one temperature per cell |
| `mask` | Int32 | 0 open, 1 wall, 2 open sky |
| `wall_substance` | Int32 | vessel material for wall cells |
| `fall_carry` | Float32 | fractional cells carried by the powder pass |
| `settled` | Int32 | 1 when the cell's powder did not move last tick |
| `stamp_body`, `stamp_cell`, `stamp_cov` | Int32, Int32, Float32 | `STAMP_SLOTS` records per cell: which body cells cover this cell and by how much |
| `stamp_count` | Int32 | used stamp records |

Per chunk: `chunk_changed` (set during a tick), `chunk_active` (computed at tick start), `chunk_heat_active`.

Sparse: `remainders: Dictionary` keyed by `cell * 1024 + substance` holding the fractional particle left over from solver edits.

### 4.3 Portion kinds and amounts

| portion | owner | amount means | takes room |
|---|---|---|---|
| solid in a body | body | volume fraction of the cell | yes |
| powder | powder pass | volume fraction | yes |
| liquid, bubble gas, sediment | liquid solver | particle count / 8 | yes |
| atmosphere gas | gas pass | quantity; 1 = one cell of gas at ambient | no, takes what is left |
| dissolved | same as its solvent | quantity; concentration = quantity / solvent amount | no |

Room of a cell = `1 - sum of room-taking amounts`, clamped at 0. Wall cells have room 0.

Rules:
- Same substance, same owner and same solvent merge into one portion. Energy is merged with the amounts (see 7.1).
- The room-taking sum may exceed 1 for one tick after a mover moved; movers resolve it (section 6.4). Nothing in the cell world deletes matter to fix overfill.
- A reaction that would need room the cell lacks is blocked and logged.
- A seventh distinct portion at stamp-in first pushes the cell's atmosphere gas to the neighbour with most room. If the cell still overflows, it is logged as an error; `SLOTS` is raised rather than matter dropped.

### 4.4 Walls and boundary

The vessel is a static mask built once by the receptacle at the new grid: the oval interior is open, cells outside the oval below the rim are wall with `wall_substance` iron, cells above the rim are open, and the grid's outer edge above the rim is open sky. Wall cells take part in the heat pass only. The burner cells are the wall cells directly below the lowest open row of each interior column.

## 5. Substances

New `SubstanceDef` properties, with defaults so existing resources load unchanged:

| property | default | used by |
|---|---|---|
| `heat_capacity` | 1.0 | thermal mass, per unit mass |
| `latent_heat_fusion` | 0.0 | melting and freezing, per unit mass |
| `latent_heat_vaporisation` | 0.0 | boiling and condensing, per unit mass |
| `support_strength` | 10.0 | powder support factor for bodies; liquids use 1 |

Existing properties used by piece 1: `phase`, `density`, `viscosity`, `conductivity_thermal`, `melting_point`, `boiling_point`, `flammability`, `burn_rate`, `energy_density`, `burn_products`, colours.

New resources: `air` (gas, density 0.0012, the atmosphere), `sand` (powder, density 2.5), `lead` (solid, density 11.3). Water gets `latent_heat_vaporisation` 540 and `latent_heat_fusion` 80; steam gets `heat_capacity` 0.5; air 0.24; iron 0.11. Other values are set in the plan and tuned.

Mass of a portion is `amount * density` for every kind, where a gas quantity of 1 is the mass of one cell of that gas at ambient. Thermal mass is `mass * heat_capacity`.

## 6. Movement

### 6.1 Powder pass

Owns powder in air and settled piles. Nothing in the cell world moves powder through liquid.

Sweep: active chunks only, rows bottom up, x direction alternating each tick, each powder portion on its own.

Speed into a target cell: `v = FALL_SPEED * f` with `f = clamp((rho_p - rho_t) / rho_p, 0, 1)`, where `rho_t` is the room-taking mass per cell volume of the target, `sum(amount · density)` over its room-taking portions; into gas `f` is 1. `FALL_SPEED` = 30 cells/s. Cells per tick `n = floor(v * TICK_DT + fall_carry)`, the remainder stays in `fall_carry`. The portion moves up to `n` steps along its path, re-checking at each step.

Target order: straight down, else down-left or down-right in random order.

What a target cell does with incoming amount `m`, first matching rule only:
- **Holds liquid** (liquid-owned amount at least `LIQ_MIN` = 0.125): handoff. The whole portion moves: spawn sediment particles of the substance in the target cell by the remainder rule (9.4), with the source cell's temperature; the portion is removed.
- **Has room `r > 0`**: takes `min(m, r)`. Gas quantity `q = Q_t * taken / r_before` moves back to the source cell, so the gas density in the target is unchanged.
- **Full of lighter powder** (`rho' < rho_p`): swap `min(m, a')`; the lighter portion moves to the source cell.
- **Wall, body coverage at least `BODY_SOLID` = 0.5, denser powder, or no room and no liquid**: blocked.

Every move carries energy: the moved mass takes the source cell's temperature with it (7.1).

`settled` is set for powder cells whose portions did not move. Settled powder with amount at least `POWDER_SOLID` = 0.5 goes into the solver's obstacle mask at the tick.

### 6.2 Eviction

After bodies are stamped (8.2), each cell with body coverage at least `BODY_SOLID` and powder portions evicts them: breadth-first search outward over cells that are not wall and have body coverage below `BODY_SOLID`, up to radius 6, filling the nearest cells with room first. Under a sinking ball the cells below are full, so the sand goes sideways and up and a rim forms. Energy moves with the mass. If no room is found within the radius the powder stays and a warning is logged.

### 6.3 Erosion and sediment

**Erosion.** Each tick, for each settled powder cell with a liquid-holding 4-neighbour: `v` = the largest liquid speed among those neighbours (from the velocity readback, 9.3). Critical speed `v_crit = EROSION_K * sqrt(max(rho_p / rho_l - 1, 0))`, `EROSION_K` = 8 (sand in water: about 10 cells/s). Erosion rate `EROSION_RATE * max(v / v_crit - 1, 0)` cells per second, `EROSION_RATE` = 0.5. The eroded amount spawns as sediment particles in the fastest neighbour, remainder kept. A powder lighter than the liquid has `v_crit` 0 and is entrained at once, which is floating.

**Sediment** is a solver particle of kind sediment and a solid-phase substance. The solver advects and pressure-projects it like any particle; the Archimedes term in `pflip_advect.glsl` settles it by its density.

**Rest handoff.** A cell whose merged readback shows sediment, whose cell below is in the obstacle mask (wall, settled powder, body), and whose liquid speed is below `REST_SPEED` = 1 cell/s hands its sediment back: an edit removes those particles and `count / 8` is added to a powder portion of the substance with the cell's temperature. When that portion reaches `POWDER_SOLID` the cell joins the mask next tick and the next layer can rest on it.

### 6.4 Overfill and yielding

When portions exceed a cell, movers resolve it in this order, and nothing is deleted:
1. Gas yields: the gas pass pushes quantity to neighbours; in a cell with no room and a liquid portion the gas becomes solver particles (6.5).
2. Liquid yields: the solver pushes particles out of obstacle cells.
3. Powder yields: eviction (6.2).
4. Bodies never yield; only Godot physics moves them.

### 6.5 Gas pass

Atmosphere cells hold one gas portion per substance, amount = quantity `Q_s`. Per active cell: room `r = max(room, R_MIN)` with `R_MIN` = 0.05, total `Q`, pressure `P = (Q / r) * (T + T_ZERO) / (T_AMBIENT + T_ZERO)` with `T_ZERO` = 273, so ambient air at quantity 1 in an empty cell has pressure 1, and density index `d = (sum Q_s * rho_s) / Q * tau`, the mean reference density of the mix per unit quantity, with `tau = (T_AMBIENT + T_ZERO) / (T + T_ZERO)`.

Three exchanges with the 4-neighbours, each limited so no cell gives more than a quarter of its quantity per exchange per tick:
- **Pressure.** Flux `F = PRESSURE_RATE * (P_c - P_n) * TICK_DT`, `PRESSURE_RATE` = 2.0, carrying the source cell's composition and energy. Each exchange moves at most a quarter of the transfer that would equalise the pair, `q_eq = (P_a − P_b) / (1/(r_a τ_a) + 1/(r_b τ_b))`, so four neighbours cannot push a cell past any of them (the same clamp as 7.2); this keeps the explicit scheme stable for nearly full cells. An exchange is skipped when the pressure difference is below `PRESSURE_EPS` = 0.005, so a settled field stops exchanging and marking (the analogue of `HEAT_EPS`).
- **Buoyancy.** For the vertical pair (upper `u`, lower `l`) and each gas substance `s` with reference density `rho_s`: quantity of `s` moves up out of `l` by `BUOY_RATE * TICK_DT * Q_l,s * clamp((d_u - rho_s * tau_l) / d_u, 0, 1)` and down out of `u` by `BUOY_RATE * TICK_DT * Q_u,s * clamp((rho_s * tau_u - d_l) / d_l, 0, 1)`, `BUOY_RATE` = 2.0. In a vertical pair the per-substance fluxes are evaluated in order: lift from the lower cell first, then sink from the upper cell's updated state. A light gas climbs through a heavy one, a hot cell rises through a cold one of the same gas, and a stratified column stops moving.
- **Diffusion.** Per substance, `D = DIFF_RATE * (x_c - x_n) * TICK_DT * min(Q_c, Q_n)` where `x` is the mole fraction, `DIFF_RATE` = 0.2, kept well below `BUOY_RATE` so a light gas still stratifies above a heavy one. Moves composition, not net quantity.

No flux crosses a wall or enters a cell with room 0 and a liquid portion. A cell with room 0, a liquid portion and gas quantity converts it: spawn gas particles of each gas substance it holds, kind gas, in that cell by the remainder rule (9.4), one request per substance with that substance's quantity, and remove the quantity. A trapped pocket keeps its volume because the solver is incompressible.

**Free-surface handoff** (the other direction): a cell whose merged readback shows gas particles and holds no liquid portion loses those particles through an edit and gains `count / 8` of atmosphere gas quantity with the particles' mean temperature.

**Open sky.** After exchanges, open-sky cells relax: `Q_air` toward 1, other gases toward 0, temperature toward `T_AMBIENT` = 20, each by `min(1, SKY_RATE * TICK_DT)` of the difference, `SKY_RATE` = 5.

### 6.6 Liquid solver

Dynamics are unchanged. The bridge (9) gives it the obstacle mask, spawns and an edit buffer, and reads back merged cells and velocities.

Obstacle mask per cell: 1 for walls (as today), body cells with coverage at least `BODY_SOLID` (updated per frame from the body loop, 8.3), and settled powder with amount at least `POWDER_SOLID` (updated per tick). The bridge keeps the powder part between ticks; the body loop combines its part with it before each upload.

### 6.7 Chunk sleeping

A tick marks `chunk_changed` for any chunk where a portion, a temperature, or the mask changed. At the next tick start a chunk is active if it or any of its 8 neighbours changed. Chunks containing stamped bodies or solver-owned portions count as changed. Powder, gas, chemistry, handoffs and eviction visit active chunks only. The heat pass visits chunks whose largest temperature difference between any cell and a neighbour exceeds `HEAT_EPS` = 0.5 or that hold a source. It also visits chunks that are active from transport, since moved matter can create a difference the previous heat pass never saw. A pair that cannot conduct (conductivity 0 on either side) does not keep a chunk heat-active.

Randomness comes from one `RandomNumberGenerator` seeded per tick from a run seed and the tick index, so the cell world is deterministic given its inputs.

## 7. Heat

### 7.1 Energy accounting

A cell's thermal mass `M = sum(mass * heat_capacity)` over its portions and, for wall cells, the wall material at amount 1. `M` is clamped at `M_MIN` = 0.0001. Energy `E = M * T`. Every exchange moves energy; temperature follows from `E / M`. Moving mass between cells carries `mass * heat_capacity * T_source`, and the destination recomputes `T`.

An empty open cell holds no energy; the first mass to arrive sets its temperature. At stamp-in (8.2, 9.2) the cell's temperature is `sum(M_i * T_i) / sum(M_i)` over its carriers: particles bring their mean temperature per substance, body cells bring theirs, powder, gas and walls bring the cell's previous temperature.

### 7.2 Conduction

For each pair of 4-neighbours visited once (right and down), with `k = min(k_c, k_n)` where `k_c` is the amount-weighted `conductivity_thermal` of the cell's portions (walls: the wall material):

```
Q = min(k * TICK_DT, M_c * M_n / (4 * (M_c + M_n))) * (T_c - T_n)
E_c -= Q;  E_n += Q
```

The second term is a quarter of the energy that would equalise the pair, so four neighbours cannot push a cell past any of them. This keeps the explicit scheme stable for any property values, including near-massless air. `HEAT_SUBSTEPS` is the `substeps` dial on the heat pass (default 1); it repeats the pass within a tick for materials that need faster spread.

### 7.3 Sources and boundary

- Burner stub: `BURNER_POWER` = 50 energy per second into each burner cell (4.4), with a development dial and an on/off key. The real burner tool is piece 3.
- Reactions: burning pays `burned_mass * energy_density` into the cell.
- Boundary: wall cells on the grid edge, except burner cells (a source is not a sink), and open-sky cells relax toward `T_AMBIENT` by `min(1, BOUNDARY_RATE * TICK_DT)`, `BOUNDARY_RATE` = 1.0.

### 7.4 Phase changes

Run in the chemistry pass after conduction. For a portion whose temperature passed its threshold:

```
excess = (T - T_threshold) * M            # energy above the threshold
converted = min(amount, excess / (density * L))
E -= converted * density * L               # T returns to the threshold
```

`L` is `latent_heat_vaporisation` for boiling and condensing, `latent_heat_fusion` for melting and freezing. Freezing and condensing release the energy with the same formula and opposite sign. The converted amount becomes an edit on the portion's owner and a product in the owner decided by 10.2. Phase-change targets (water, steam, ice) stay as the current `ReactionRules` maps them; the data-driven mapping is piece 2.

### 7.5 Solver temperature

Particles carry temperature (9.1). The solver's existing per-cell temperature upload, used for thermal expansion of density, is replaced by the particle temperature: `pflip_compute_cell_density.glsl` applies `THERMAL_EXPANSION` from the merge pass's mean particle temperature. Each tick the edit buffer writes the cell's new temperature back to the particles in it.

## 8. Bodies

### 8.1 Template and body

`BodyTemplate` is a `Resource`: `rows: PackedStringArray` (one character per cell, `.` for empty) and `legend: Dictionary` (character to substance name). Piece 1 ships `plank` (wood, 6x2), `lead_ball` (lead, 4x4 with empty corners) and `crystal` (crystal, 2x2).

A `CellBody` is a `RigidBody2D` holding `cells: PackedInt32Array` (substance per body cell), `amounts: PackedFloat32Array`, `temperatures: PackedFloat32Array`, width and height. Collision is one `RectangleShape2D` per horizontal run of cells. Mass is `sum(amount * density)`, centre of mass from the cells. Godot moves it.

### 8.2 Stamping (per tick, on the worker)

The body loop passes each body's transform and cell arrays to the worker. For each body cell, 4x4 sample points inside it are transformed to world space; each sample adds `amount / 16` of coverage to the world cell it lands in. Coverage merges into a portion (substance, coverage, owner body) and appends a stamp record (body, body cell, coverage). A body cell's coverage sums to one across the cells it touches, up to sampling error, so stamping conserves mass. Temperature joins the cell by 7.1.

Write-back at the boundary: for each stamp record, the body cell receives the cell's temperature and any consumed amount split by `coverage / total coverage of that body cell`.

### 8.3 Per frame (main thread)

One loop per physics frame over all bodies, 2x2 samples per body cell:
- obstacle mask cells where coverage is at least `BODY_SOLID`,
- the body layer texture (11.1),
- the medium force (8.4).

### 8.4 Medium force

Powder is a resisting medium, not a collider. Bodies collide only with walls and each other.

The existing hydrostatic column in `rigid_body_mgr.gd` is generalised: a cell's weight in a column is `sum(density * amount * strength)` over its liquid-owned portions (strength 1, taken from the undisturbed reference column as today) and powder-owned portions (`support_strength`, taken from the actual column). Per body column, the net upward force is `(p_bottom - p_top) * g` applied at the column's bottom cell, so an off-centre landing tilts the body. Linear and angular damping scale with `sum(liquid amount + support_strength * powder amount)` over the body's overlapped cells, using the existing drag coefficient. The existing force cap stays.

With sand density 2.5 and `support_strength` 10: a 4-cell-tall lead ball sinks about 2 cells; a 2-cell-tall wood plank sits on top.

### 8.5 Rest

A body whose speed is below `FREEZE_SPEED` = 0.5 cells/s and angular speed below 0.1 rad/s for `FREEZE_FRAMES` = 3 consecutive physics frames while overlapping powder is frozen (`freeze = true`, static mode). It unfreezes when any cell in or adjacent to its footprint changed in the last tick, when another body contacts it (`contact_monitor` on, `body_entered`), when the player starts dragging it, or when it loses a cell.

### 8.6 Shape changes (at the boundary)

Body writes from the tick may reduce a body cell's amount or change its substance. A body cell with amount below `CELL_MIN` = 0.05 or whose substance is not solid phase is removed; its matter goes to the owner by phase (liquid spawns particles, gas becomes atmosphere quantity or bubble particles by 10.2, powder becomes a cell-world portion). The body then rebuilds shapes, mass and centre of mass. Connected components (4-neighbour) that come apart become separate bodies with the parent's linear and angular velocity. A body with no cells is freed.

## 9. The bridge

### 9.1 Particle layout

```
struct Particle {               // std430, stride 48
    vec2  pos;  vec2 vel;       // 0..15
    int   substance_id;         // 16
    int   alive;                // 20
    float temperature;          // 24
    int   kind;                 // 28: 0 liquid, 1 gas, 2 sediment
    int   dissolved_id[2];      // 32, 36
    float dissolved_conc[2];    // 40, 44
};
```

In `pflip_g2p.glsl`, each substep a particle takes the cell's mean temperature and mean concentrations (from the merge pass of the previous substep). That is conduction and diffusion inside the liquid: no distance inside a cell.

### 9.2 Merge readback

New pass `pflip_merge_cells.glsl` after p2g: per cell, up to 4 slots keyed by substance id, claimed with atomics:

```
int   substance;  int count;  int temp_sum_fp;   // temperature * 256
int   dissolved_id[2];  int conc_sum_fp[2];       // concentration * 65536
```

Read back at the tick boundary with the existing readback mechanism. Kind is derived on the CPU from the substance's phase. The worker turns slots into portions: amount `count / 8`, owner liquid, temperature `temp_sum / count`, and dissolved portions with quantity `mean concentration * amount` pointing at the liquid slot. `LiquidReadback` gains these fields plus `velocity: PackedVector2Array` (9.3); `markers`, `secondary_markers` and `densities` stay for the renderer and existing consumers.

### 9.3 Velocity readback

Cell-centred velocity from the MAC grid, written into a buffer by the merge pass and read back with it. Used by erosion, the rest handoff and the inspector.

### 9.4 Edit buffer

Dense per-cell arrays uploaded at the boundary and cleared after apply, applied by `pflip_apply_edits.glsl`, which generalises `pflip_apply_kills.glsl`:

| field | per cell | effect on each particle in the cell |
|---|---|---|
| `remove_substance[4]`, `remove_count[4]` | 4 pairs | the first `count` particles of that substance that claim a slot (atomic decrement) die |
| `remove_kind_all` | bit mask | every particle of that kind dies (handoffs) |
| `set_temperature` | float, NaN = none | temperature set |
| `scale_id[2]`, `scale_factor[2]` | 2 pairs | concentration of that dissolved id multiplied |
| `add_id[2]`, `add_solvent[2]`, `add_conc[2]` | 2 triples | concentration of that dissolved id raised by the value on particles of the solvent substance (dissolution) |

Spawns use the existing CPU path extended with kind, temperature and dissolved fields: `spawn_particles_batch(positions, substance_id, kind, temperature, dissolved)`. Positions are jittered inside the cell as the dispenser does today.

Fractional edits: `n = floor(x * 8 + remainders[key])`, remainder updated; same for spawns.

### 9.5 Liquid layer texture

New pass `pflip_cell_texture.glsl` writes an RGBA8 texture per frame: dominant particle substance in the cell, density byte, dominant kind, 0. Exposed through `Texture2DRD` to the composition shader.

## 10. Tick pipeline

### 10.1 Boundary (main thread, every sixth physics frame)

1. Join the worker; blocks only when a tick overran, which is counted.
2. Apply the finished tick's outputs: edit buffer to the GPU and dispatch; spawn list; body writes (8.2, 8.6); wall temperatures; obstacle mask from settled powder.
3. Publish the snapshot: duplicate the cell arrays for the renderer and inspector; write the cell-world layer and temperature textures.
4. Gather inputs: merge and velocity readback, body transforms and cell arrays, queued dispensing and burner input, the tick index.
5. Start the worker on the next tick.

The worker sees only arrays and the input copies. Rendering-device calls and physics objects stay on the main thread. Single-threaded first: the same function called synchronously at the boundary; the thread is the last task of piece 1.

### 10.2 Worker tick order

1. **Build**: drop liquid- and body-owned portions; stamp bodies; merge solver slots; set each cell's temperature (7.1); mark chunks.
2. **Eviction** (6.2).
3. **Heat** (7.2, 7.3).
4. **Chemistry**: the current seven `ReactionRules` ported to portions in the same cell, minus rule 5 (heat transfer, now the heat pass), plus phase changes (7.4). Products inherit the owner of the consumed reactant of the same phase; otherwise by phase: solid to powder, liquid to the solver, gas to the solver if the cell holds liquid and to the atmosphere otherwise. A product needing room the cell lacks blocks the reaction and logs it. The rule rewrite, cross-cell reactions and data-driven products are piece 2.
5. **Powder** (6.1).
6. **Gas** (6.5).
7. **Handoffs**: free surface, trapped gas, sediment rest (6.3, 6.5).
8. **Sleep flags** (6.7).
9. Outputs: edit buffer, spawn list, body writes, changed-cell list for unfreezing, snapshot arrays, per-pass timings.

Edits address cells, not particles, and apply one tick after they were decided. The solver has moved up to one tick by then; that is intended at this coarseness.

### 10.3 Budget

| | M5 Max | floor (5x) |
|---|---|---|
| wall time per tick | 100 ms | 100 ms |
| worker budget, as M5 Max work | 20 ms | 20 ms |
| probe tick, single substance, 96x72 (measured) | 5.9 ms | |
| left for portions, heat, chemistry, bridge | about 14 ms | |
| boundary work on the main thread | 2 ms | |

Chunk sleeping carries this: most of the grid is still air or settled matter. If the busy scene (13.3) misses the budget after sleeping, the hot pass moves to a C++ GDExtension with the same arrays; that is the agreed fallback, not a redesign.

## 11. Rendering and inspection

### 11.1 Composition

One canvas shader over the 768x576 grid area, nearest filtering, samples:
- cell-world layer (per tick): R substance id of the largest solid portion above `RENDER_SOLID` = 0.25, G flags (bit 0 partial, below 0.75), B dominant non-air gas id, A the dominant non-air gas quantity, 0..2 mapped to 0..255;
- liquid layer (per frame, 9.5);
- body layer (per frame): R substance id where coverage is at least `BODY_SOLID`;
- palette: 256x2 RGBA8, full and partial tone per substance, built once from the registry colours;
- temperature overlay (per tick, `FORMAT_RF`), drawn when toggled.

Per cell the shader draws, in order: body, powder, liquid (partial tone below density 0.75), gas tint by quantity, else background. Every cell is one flat colour. All CPU image building in `src/rendering/` is removed.

### 11.2 Inspector

Hovering a cell shows coordinates, temperature, gas pressure, room, chunk state, mask, liquid velocity, and every portion with substance, amount and owner (body portions name the body and cell). Clicking pins the cell. It reads the snapshot, so it refreshes at the tick.

### 11.3 Debug and perf

Toggles: temperature overlay, chunk activity, obstacle mask, particle count per cell. The FPS overlay stays always on. The game log stays. The perf monitor reports worker time per pass, total tick time, tick overruns, boundary time, and solver step time.

## 12. Dispensing

Shelf, drag and drop and dispenser stay, retargeted: powder writes portions (amount 1 per cell at the spout), liquid spawns particles as today, gas adds quantity, solids spawn a `CellBody` from a template at the cursor. Dragging a body unfreezes it. Dispensing requests are queued and applied by the worker at the next tick, except particle spawns, which go straight to the solver.

## 13. Testing

### 13.1 Unit, headless (`tests/unit`)

Passes on tiny grids with hand-built arrays:
- powder: falls at the cap, piles at the diagonal, denser sinks through lighter, eviction and every swap conserve amount and energy;
- gas: pressure exchange conserves quantity and settles flat, warm gas ends above cold, diffusion goes uniform;
- heat: conduction conserves energy and never overshoots for extreme masses, latent heat holds the plateau and converts at the expected rate;
- portions: merge rules, overflow handling, remainders accumulate to whole particles, stamp coverage sums to one within 2 percent;
- determinism: same seed and inputs give identical arrays after 100 ticks.
- every feature: each rule, formula, threshold and interaction the spec states has at least one unit test that pins it; `tests/COVERAGE.md` maps spec rules to test names, every plan extends it with a closing audit task, and a plan is not done while it has an open gap;
- chemistry (plan 2): one test per reaction rule (holds below its threshold, fires above it, products and ratios from the `.tres` data, reactant mass equals product mass, energy paid in per `energy_density`, rate scales with `TICK_DT`), one per phase change (plateau, conversion rate, reversal on cooling, energy conserved), a substance-pair interaction matrix that puts every ordered pair of substances in contact for a fixed number of ticks (amount and energy conserved, no NaN, no negative amount, no overflow, outcome matches an expected table of reacts / dissolves / inert), and dissolution accounting (concentration, precipitation when the solvent leaves).

### 13.2 Solver, with a GPU (`tests/integration`, windowed)

Edit pass removes exact counts and sets temperatures; merge readback matches a CPU count of a known particle set; velocity readback matches a known flow; gas and sediment handoffs round-trip without losing matter.

### 13.3 Scenarios (`tests/gameplay`, the definition of done)

Scenes at 96x72 run for a fixed number of ticks and assert ranges:
- boiling pot: water holds within 2 degrees of the boiling point, steam rate matches burner power over latent heat within 20 percent, bubbles join the atmosphere and leave through the open sky;
- lead ball on sand: dent 1 to 3 cells, rim at least 1 cell, the ball frozen within 2 s;
- plank on sand: rests within half a cell of the surface; ice floats and iron sinks as today;
- water jet on a sand pile: the pile loses at least 10 cells in 5 s and sediment deposits downstream;
- sand poured on water: all of it settles on the bottom within 5 s;
- every scenario: amount per substance and total energy change only by sources and reactions, within the eighth-cell tolerance;
- perf gate: the busy scene (boiling pot, sand pile, two bodies, jet) keeps the worker tick under 20 ms on the M5 Max with no overruns and boundary work under 2 ms;
- fps under load as today.

### 13.4 Manual

"Build and run" means import and launch; the user drives the scene. No test suite runs unless asked.

## 14. Code layout

New, under `src/cells/`, one class per file:

| file | responsibility |
|---|---|
| `cell_world.gd` | arrays, constants, accessors, room and energy helpers |
| `cell_tick.gd` | boundary, worker thread, input and output passing |
| `build_pass.gd` | stamp, merge, temperature at stamp-in, chunk marking |
| `eviction_pass.gd` | 6.2 |
| `heat_pass.gd` | 7 |
| `chemistry_pass.gd` | 10.2 step 4 |
| `powder_pass.gd` | 6.1 |
| `gas_pass.gd` | 6.5 |
| `handoff_pass.gd` | 6.3, 6.5 |
| `chunk_sleep.gd` | 6.7 |
| `liquid_bridge.gd` | readback parsing, edit buffer, spawn list, obstacle mask |
| `cell_body.gd`, `cell_body_manager.gd`, `body_template.gd` | 8 |
| `vessel.gd` | static mask, burner cells, boundary cells |
| `cell_renderer.gd`, `cell_compose.gdshader` | 11.1 |
| `cell_inspector.gd` | 11.2 |

Solver: new `pflip_merge_cells.glsl`, `pflip_apply_edits.glsl`, `pflip_cell_texture.glsl`; changed `pflip_g2p.glsl`, `pflip_compute_cell_density.glsl`, `particle_fluid_solver.gd`, `liquid_readback.gd`.

## 15. Removals

- GPU powder grid: `src/simulation/gpu_simulation.gd`, `particle_grid.gd`, `src/shaders/particle_update.glsl`, `fields_update.glsl`.
- Gas solver: `src/simulation/vapor_sim.gd`, `src/shaders/fluid_advect.glsl`, `fluid_body_forces.glsl`, `fluid_classify.glsl`, `fluid_damping.glsl`, `fluid_divergence.glsl`, `fluid_gradient.glsl`, `fluid_jacobi.glsl`. `fluid_wall_zero.glsl` stays; the liquid solver dispatches it.
- `src/simulation/mediator.gd`, `polygon_rasterizer.gd`.
- All of `src/fields/` and `src/rendering/`.
- Web: the Web preset in `export_presets.cfg`, `run/main_scene.web` in `project.godot`, `.github/workflows/web-probe.yml`. Taking the public Pages site down is confirmed with the user at that step.
- `spike/` entirely. `doc/spikes/` and `doc/perf/` stay.
- Tests tied to removed code: `tests/fluid_test.*`, `tests/unit/test_polygon_rasterizer.gd`, `tests/integration/test_rb_obstacle_mask.gd`; gameplay tests are rewritten per 13.3.
- The six `@warning_ignore` lines in `src/main.gd` are in code that is rewritten; none may return.

Kept and changed: the liquid solver and its shaders, `liquid_readback.gd`, `rigid_body_mgr.gd` (becomes `cell_body_manager.gd`), `receptacle.gd` (becomes `vessel.gd` plus scene wiring), `src/interaction/`, `src/debug/`, `src/substance/`, `data/substances/`, `main.gd` and `main.tscn`.

`CLAUDE.md` is updated: the architecture section describes the cell world, the solver and bodies meeting each tick; the fields convention is removed; the grid constants and the "no situation-specific rules" principle are stated.

## 16. Constants summary

| name | value | section |
|---|---|---|
| `FALL_SPEED` | 30 cells/s | 6.1 |
| `LIQ_MIN` | 0.125 | 6.1 |
| `POWDER_SOLID`, `BODY_SOLID` | 0.5 | 6.1, 8.3 |
| `EROSION_K`, `EROSION_RATE` | 8, 0.5 | 6.3 |
| `REST_SPEED` | 1 cell/s | 6.3 |
| `R_MIN` | 0.05 | 6.5 |
| `PRESSURE_RATE`, `BUOY_RATE`, `DIFF_RATE` | 2.0, 2.0, 0.2 | 6.5 |
| `EQUALISE_FRACTION` | 0.25 | 6.5 |
| `PRESSURE_EPS` | 0.005 | 6.5 |
| `SKY_RATE`, `T_AMBIENT`, `T_ZERO` | 5.0, 20, 273 | 6.5 |
| `HEAT_EPS` | 0.5 | 6.7 |
| `M_MIN` | 0.0001 | 7.1 |
| `HEAT_SUBSTEPS` | 1 | 7.2 |
| `BURNER_POWER`, `BOUNDARY_RATE` | 50, 1.0 | 7.3 |
| `FREEZE_SPEED`, `FREEZE_FRAMES` | 0.5 cells/s, 3 | 8.5 |
| `CELL_MIN` | 0.05 | 8.6 |
| `RENDER_SOLID` | 0.25 | 11.1 |

All are initial values to be tuned; none changes the rules.
