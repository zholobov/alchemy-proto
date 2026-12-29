# Coarse-grid core (piece 1) design

Date: 2026-10-11. Status: as built. Amended 2026-10-18 by the gas pass redesign `2026-10-18-gas-pooling-design.md` (sections 5, 6.1, 6.5, 10.3, 14, 16) and 2026-10-27 by the exact arithmetic design `2026-10-20-exact-arithmetic-design.md` (its 9.1 table: sections 2, 3, 4.1, 4.2, 5, 6.1, 6.5, 6.7, 7, 8, 9, 10, 13.1, 13.3, 14 and 16 in integer terms, the laws as integer chains with their rounding stated; `FRAC_ONE = 2^20` is one cell or 1.0, `ENERGY_ONE = 2^14`, `TEMP_ONE = 2^16`, `POS_ONE = 2^16`, `TICK_HZ = 10`); and 2026-12-27 by the liquids design `2026-11-02-liquids-design.md` as built (its section 12: sections 3, 4.3, 6.1, 6.3, 6.4, 6.5.1, 6.5.6, 9.1, 9.2, 9.4, 10.2, 14 and 15, each a dated paragraph at its clause), and on the same date by the liquids plan's final review (rulings R471, R473 and R476: sections 4.3, 6.5.6, 6.7 and 13.3, each a dated paragraph at its clause). Supersedes the simulation parts of `2026-04-05-alchemy-prototype-design.md`.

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
- **Integer arithmetic throughout** (exact design 2026-10-20). The simulator's state is integer quanta, every operation in the update path is integer arithmetic with a stated rounding (the giver keeps the remainder; nothing is deleted), every constant is an integer rational per second divided by `TICK_HZ`, and nothing in the update path is a float. Rendering and inspection convert at their boundary.
- **Reproducibility.** The tick is a pure function of the state and its tick-stamped inputs: no clock, no engine random source, a defined order, exact sleeping, an integer save and a state hash. A replay reaches the same hash on any machine and build.

## 3. Architecture

```
          per frame (60 Hz)                       per tick (10 Hz, synchronous, main thread)
  Godot physics  ──bodies──┐                 ┌─────────────────────────────────┐
  liquid solver ──particles┤  stamp/merge ──▶│ build  heat  chemistry  powder  │
  (GPU, PIC/FLIP)          │                 │ gas  handoffs  eviction  sleep  │
                           │                 └──────────────┬──────────────────┘
  composition shader ◀─────┘ snapshot ◀── publish ◀── edits/spawns/body writes
```

Three movers own matter between ticks:

| mover | owns | runs |
|---|---|---|
| liquid solver (integer PIC/FLIP on the GPU, exact design 9.2; today's float `ParticleFluidSolver` until that design lands) | liquids, gas inside liquid (bubbles), sediment | per frame |
| cell bodies (our own integer engine of cell clumps, exact design 9.3; not Godot `RigidBody2D`) | solid cells of each body | per frame |
| cell world (`src/cells/`) | powder in air, settled piles, atmosphere gas, walls | per tick |

The cell world is the meeting point, not the single source of truth. Every tick the solver and bodies stamp their matter into it, heat and chemistry run on the merged cells, and results go back to the owners as edits. The tick runs synchronously on the main thread (plan 2's decision, exact design P4); there is no worker thread.

Amended 2026-12-27 (the liquids design `2026-11-02-liquids-design.md`, sections 3 and 12; the liquids plan, Tasks 8, 13 and 21b, `fbe1a7e`, `e333bec` and `e1a6777`): the liquid solver of the cell world is the liquids design's integer PIC/FLIP solver, `LiquidSolver` with its twin `LiquidTwinSolver` and its GPU form `LiquidGpuSolver` (`src/liquids/`), not the float `ParticleFluidSolver`, which only the legacy scene runs. It runs two substeps a physics frame, twelve a tick, and the tick is its boundary: the readback, the build, the tick's inputs and passes, and the apply, before any substep runs (section 10.2's amendment).

## 4. Cell world data

### 4.1 Constants

| name | value | meaning |
|---|---|---|
| `W`, `H` | 96, 72 | grid size; x right, y down, row 0 at the top |
| `CELL_PX` | 8 | screen pixels per cell; grid area 768x576 |
| `SLOTS` | 6 | portion slots per cell |
| `STAMP_SLOTS` | 8 | body stamp records per cell |
| `CHUNK` | 8 | chunk edge in cells; 12x9 chunks |
| `TICK_HZ` | 10 | ticks per second (`FixedMath`); a rate per second in data divides by it in the law; there is no `TICK_DT` |
| `FRAC_ONE` | 2^20 | one full cell of amount, room or coverage, or 1.0 for a ratio (`FixedMath`) |
| `ENERGY_ONE` | 2^14 | one cell of water warmed by one degree |
| `TEMP_ONE` | 2^16 | one degree absolute; temperature is derived, never state |
| `POS_ONE` | 2^16 | one cell of fall or rise in the carries |
| `T_AMBIENT_Q` | 293 * `TEMP_ONE` = 19_202_048 | ambient, absolute; there is no `T_ZERO` |
| `PARTICLES_PER_CELL` | 8 | solver constant; one full cell |

### 4.2 Arrays

All state is packed arrays, one per field, so a pass is a pure function over arrays and can later move to C++ without a layout change. Slot arrays are indexed `cell * SLOTS + slot`.

Per slot:

| array | type | meaning |
|---|---|---|
| `substance` | Int32 | substance id, 0 = empty slot |
| `amount` | Int64 | `FRAC_ONE` quanta, see 4.3; a slot at amount 0 is empty and compacted away (no dust threshold) |
| `owner` | Int32 | `OWNER_POWDER` 1, `OWNER_GAS` 2, `OWNER_LIQUID` 3, body `4 + body_id` |
| `solvent` | Int32 | slot index of the solvent for a dissolved portion, else -1 |

Per cell:

| array | type | meaning |
|---|---|---|
| `count` | Int32 | used slots |
| `energy` | Int64 | `ENERGY_ONE` quanta, the one thermal state of the cell; its temperature `(energy << 22) / thermal_mass` is derived when asked (7.1), never stored |
| `mask` | Int32 | 0 open, 1 wall, 2 open sky |
| `wall_substance` | Int32 | vessel material for wall cells |
| `fall_carry` | Int64 | `POS_ONE` quanta of fall carried by the powder pass (6.1) |
| `rise_carry_sub`, `rise_carry` | Int32, Int64 | the substance whose parcel owns the cell's advection carry (-1 none) and the `POS_ONE` quanta of rise carried (6.5.4); state, so a save and load keeps a parcel's pace |
| `settled` | Int32 | 1 when the cell's powder did not move last tick |
| `stamp_body`, `stamp_cell`, `stamp_cov` | Int32, Int32, Int64 | `STAMP_SLOTS` records per cell: which body cells cover this cell and by how much (`FRAC_ONE`) |
| `stamp_count` | Int32 | used stamp records |

Per chunk: `chunk_changed` (set during a tick), `chunk_active` (computed at tick start), `chunk_heat_active`.

There is no remainders dictionary: a quantity that does not split evenly stays with its giver as whole quanta (exact design R1), and solver edits and spawns are integer quanta (exact design 9.2). Per tick, not state: `spawn_requests` (`{cell, substance, kind, amount, energy}`, sorted by that key at the end of every pass that appends them) and `overflow_count`.

### 4.3 Portion kinds and amounts

| portion | owner | amount means | takes room |
|---|---|---|---|
| solid in a body | body | volume fraction of the cell | yes |
| powder | powder pass | volume fraction | yes |
| liquid, bubble gas, sediment | liquid solver | particle count / 8 | yes |
| atmosphere gas | gas pass | quantity; 1 = one cell of gas at ambient | no, takes what is left |
| dissolved | same as its solvent | quantity; concentration = quantity / solvent amount | no |

Room of a cell = `FRAC_ONE - sum of room-taking amounts`, clamped at 0, in `FRAC_ONE` quanta (volume fractions and quantities are `FRAC_ONE` quanta: one cell is 2^20). Wall cells have room 0.

Rules:
- Same substance, same owner and same solvent merge into one portion. Energy is merged with the amounts (see 7.1).
- The room-taking sum may exceed 1 for one tick after a mover moved; movers resolve it (section 6.4). Nothing in the cell world deletes matter to fix overfill.
- A reaction that would need room the cell lacks is blocked and logged.
- A seventh distinct portion at stamp-in first pushes the cell's atmosphere gas to the neighbour with most room. If the cell still overflows, it is logged as an error; `SLOTS` is raised rather than matter dropped.

Amended 2026-12-27 (the liquids design `2026-11-02-liquids-design.md`, section 5; the liquids plan, Tasks 1 and 10, `3ef22e1` and `84f5611`): a liquid, bubble or sediment portion's amount is the exact sum of its particles' amounts in `FRAC_ONE`, not a particle count over 8. A particle holds any amount from 1 to `FRAC_ONE`; a spawn is `FRAC_ONE / 8` (`LiquidConstants.SPAWN_AMOUNT_Q`), and `CellWorld.PARTICLES_PER_CELL` = 8 is the solver's target density, not an amount unit. A merge portion the build cannot place in a cell without a free slot is logged with nothing dropped: it stays in the solver's particles and is booked as handed until a build enters it (the liquids design's 7.4, step 3).

Amended 2026-12-27 (the liquids plan's final review; ruling R471; the liquids design `2026-11-02-liquids-design.md`, 7.4 step 3 as amended): the last rule, a seventh portion pushing the cell's atmosphere gas first, is the stamp-in's, a body's (section 8.2), and is not built with the bodies. It is not the liquid build's rule. The build does not push a cell's atmosphere gas aside to free a slot: a merge slot, an overflow entry or an escaped portion that finds no slot is logged ("tick build: cell N has no slot for <substance>") and kept out of the world, booked as handed: a liquid slot or entry stays in the solver's particles, which the next merge presents again, and an escaped portion waits in the bridge's carried rows and is added first at the next build (`LiquidBridge._add_liquid`, `LiquidBridge._add_gas`).

### 4.4 Walls and boundary

The vessel is a static mask built once by the receptacle at the new grid: the oval interior is open, cells outside the oval below the rim are wall with `wall_substance` iron, cells above the rim are open, and the grid's outer edge above the rim is open sky. Wall cells take part in the heat pass only. The burner cells are the wall cells directly below the lowest open row of each interior column.

## 5. Substances

Amended 2026-10-27 (exact design 4.5): every property the simulator reads is an integer export in a declared unit, `density_ppm`, `heat_capacity_ppm`, `conductivity_thermal_ppm`, `support_strength_ppm`, `permeability_ppm` and the rest in parts per million of 1.0, thresholds in millidegrees absolute (negative for none), latent heats and energy densities in thousandths of the energy unit; `CellProps` converts them to `FRAC_ONE` quanta at load (`floor(ppm * 2^20 / 10^6)`). The float names below are read-only getters over the integer fields for the legacy simulation. The defaults, in the old units, were and remain:

| property | default | used by |
|---|---|---|
| `heat_capacity` | 1.0 | thermal mass, per unit mass |
| `latent_heat_fusion` | 0.0 | melting and freezing, per unit mass |
| `latent_heat_vaporisation` | 0.0 | boiling and condensing, per unit mass |
| `support_strength` | 10.0 | powder support factor for bodies; liquids use 1 |
| `permeability` | 1.0 | gas transport through a packed powder cell: 1 fully, 0 sealed (6.5) |

Existing properties used by piece 1: `phase`, `density`, `viscosity`, `conductivity_thermal`, `melting_point`, `boiling_point`, `flammability`, `burn_rate`, `energy_density`, `burn_products`, colours.

New resources: `air` (gas, density 0.0012, the atmosphere), `sand` (powder, density 2.5), `lead` (solid, density 11.3). Water gets `latent_heat_vaporisation` 540 and `latent_heat_fusion` 80; steam gets `heat_capacity` 0.5; air 0.24; iron 0.11. Other values are set in the plan and tuned.

Mass of a portion is `amount * density` for every kind, where a gas quantity of 1 is the mass of one cell of that gas at ambient. Thermal mass is `mass * heat_capacity`.

## 6. Movement

### 6.1 Powder pass

Owns powder in air and settled piles. Nothing in the cell world moves powder through liquid.

Structure (exact design S1, as built in Task 6): a tick is `FALL_SUBSTEPS` = 3 substeps (30 cells per second over `TICK_HZ`); substep `k` of tick `t` has the global index `g = 3 t + k` and two phases of work units that share no writes. The vertical phase treats every column as a unit and walks it bottom-up over the cells of active chunks (a sleeping chunk's cells are skipped eight at a time and are never origins, but may be targets) (2026-12-28: narrowed by the pass-speed design, section 5.1; the results are unchanged). The diagonal phase treats column pairs as units, `(x, x + 1)` for even `x` at parity `g % 2 == 0` and for odd `x` at parity 1, an edge column left unpaired doing nothing; a pair walks its rows bottom-up, the left column first within a row. There is no randomness: the side a blocked grain rolls to is the parity, a column of grains falls together within a substep, and a pile grows to both sides over two substeps.

Speed into a target cell, as a `FRAC_ONE` fraction of full speed: `f = clamp(mul_div(rho_p - rho_t, FRAC_ONE, rho_p), 0, FRAC_ONE)` with `rho_t` the room-taking density of the target, `Σ (amount * density_q) >> 20` over its room-taking portions, formed only when `rho_t < rho_p` (D1) and only when the target holds a powder lighter than the grain; into liquid or room `f` is `FRAC_ONE`; 0 when blocked or on the bottom row. The carry is the cell's (`fall_carry`, `POS_ONE` scale) and grows once per substep by `(f * POS_ONE) >> 20`, fed by the first powder portion in slot order with a positive factor in the phase evaluated (straight down in the vertical phase, else toward this substep's partner in the diagonal phase); when the carry reaches `POS_ONE` that portion moves one cell, the destination inherits `carry - POS_ONE` (overwriting its own), the origin's carry becomes 0 and its cell-mates wait for a later substep. The diagonal phase spends the carry but never adds to a cell the vertical phase fed, so a portion moves at most one cell per substep and three per tick, and a grain that fell rolls only in a later substep. Amended 2026-11-02: a cell the vertical phase found blocked takes its straight-down step in the diagonal phase when a roll earlier in the pair's walk has vacated the cell below it (or left lighter powder there by a swap), instead of being passed over until the next vertical phase; the cell below is in the pair's own column, so the unit still writes only its two columns, the carry still grows once per substep and a portion still moves one cell per substep, and a packed column that lands compacts as its lowest free grain rolls off (one grain per paired side per substep) where the pass-over dilated it into a lattice of one-row holes falling at full speed (the sandbox striping of 2026-11-02; `powder_landed_column_stays_packed`, the swap case and the reverse-unit equality `powder_swap_below_frees_grain_same_phase`). Rest: at a substep's end the carry of a cell of an active chunk is reset to 0 only when no powder portion of it has an exit below, down-left or down-right, whatever the parity; otherwise a short carry is kept and accumulates across substeps and ticks, so a fractional sinking speed moves eventually (sand over ash at `f` 838_860: two, two and three cells in three ticks).

What a target cell does with incoming amount `m`, first matching rule only:
- **Holds liquid** (liquid-owned amount at or above `LIQ_MIN_Q` = `FRAC_ONE / 8` = 131_072): handoff. The whole portion becomes a sediment spawn request `{cell, substance, kind, amount, energy}` with its energy share by R2 (the fine chain, 7.1), the portion removed, even when the cell has room (rule order).
- **Has room `r > 0`**: takes `min(m, r)`. The target's gas moves back to the source cell by the displacement law: `frac = FRAC_ONE - mul_div(C_after, FRAC_ONE, C_before)` with `C = max(room, R_MIN_Q)` and `R_MIN_Q = FRAC_ONE / 20`, each gas portion moving `(amount * frac) >> 20` with its energy by R2 and the remainder staying (R1), so the target's pressure is unchanged: `taken / room` while the room left is at least `R_MIN_Q`, and a grain that fills the cell leaves `R_MIN_Q / C_before` of each gas portion in the pore (52_428 of a full cell of air). Gas the source cannot take stays where it is and counts an overflow.
- **Full of lighter powder** (`rho' < rho_p`): swap `min(m, a')` with the lightest lighter portion, the lowest slot among equals (P3); the lighter portion moves to the source cell; both energy shares are formed from the pre-swap state before either side moves (R2); both cells are compacted.
- **Wall, body coverage at or above `BODY_SOLID_Q` = `FRAC_ONE / 2`, denser or equal-density powder, or no room and no liquid**: blocked.

A move a cell cannot take (six slots and no portion of the arriving substance, on either side of a swap) is refused before anything moves, so a refusal has nothing to roll back. Every move carries energy by R2. Both cells of a move are marked and un-settled; a cell whose carry changed without a move is marked too, since the carry is state (P5). `settled` is set at the tick's end for a cell whose powder neither left nor arrived. The spawn requests are put in canonical order at the end of the run (P3). Settled powder with amount at or above `POWDER_SOLID_Q` = `FRAC_ONE / 2` goes into the solver's obstacle mask at the tick.

Amended 2026-12-27 (the liquids design `2026-11-02-liquids-design.md`, sections 7.4 and 12; the liquids plan, Tasks 11 and 14, `ef0744e` and `2b609a1`; rulings R55, R57 and R63): the rule "Holds liquid" reads the cell's liquid alone and needs density. A target takes the portion by handoff when it holds at least `LIQ_MIN_Q` of liquid-phase `OWNER_LIQUID` portions (`CellWorld.carrier_amount`; bubbles and sediment are no liquid) and the grain is denser than that liquid (`density_q` above `CellWorld.liquid_density`, strict): `PowderPass._sinks`, the one predicate the speed factor and the move read. A powder no denser than the cell's liquid skips the rule and the cell is judged as any other (its room, else the full-cell rule); the handoff pass lifts or erodes it back (the liquids design's 7.5). `CellWorld.liquid_amount`, which the gas pass's closed rule reads, counts the `OWNER_LIQUID` portions that are not gas-phase, so no bubble. In the paragraph on the diagonal step, the reverse-unit equality belongs to `powder_landed_column_stays_packed`, which runs the landing with `reverse_units` both ways; `powder_swap_below_frees_grain_same_phase` holds the swap case.

### 6.2 Eviction

After bodies are stamped (8.2), each cell with body coverage at least `BODY_SOLID` and powder portions evicts them: breadth-first search outward over cells that are not wall and have body coverage below `BODY_SOLID`, up to radius 6, filling the nearest cells with room first. Under a sinking ball the cells below are full, so the sand goes sideways and up and a rim forms. Energy moves with the mass. If no room is found within the radius the powder stays and a warning is logged.

### 6.3 Erosion and sediment

**Erosion.** Each tick, for each settled powder cell with a liquid-holding 4-neighbour: `v` = the largest liquid speed among those neighbours (from the velocity readback, 9.3). Critical speed `v_crit = EROSION_K * sqrt(max(rho_p / rho_l - 1, 0))`, `EROSION_K` = 8 (sand in water: about 10 cells/s). Erosion rate `EROSION_RATE * max(v / v_crit - 1, 0)` cells per second, `EROSION_RATE` = 0.5. The eroded amount spawns as sediment particles in the fastest neighbour, remainder kept. A powder lighter than the liquid has `v_crit` 0 and is entrained at once, which is floating.

**Sediment** is a solver particle of kind sediment and a solid-phase substance. The solver advects and pressure-projects it like any particle; the Archimedes term in `pflip_advect.glsl` settles it by its density.

**Rest handoff.** A cell whose merged readback shows sediment, whose cell below is in the obstacle mask (wall, settled powder, body), and whose liquid speed is below `REST_SPEED` = 1 cell/s hands its sediment back: an edit removes those particles and `count / 8` is added to a powder portion of the substance with the cell's temperature. When that portion reaches `POWDER_SOLID` the cell joins the mask next tick and the next layer can rest on it.

Amended 2026-12-27 (the liquids design `2026-11-02-liquids-design.md`, sections 7.5 and 12, with its 7.5 amendment of this date; the liquids plan, Task 14 with its fix rounds, `e333bec` and `2b609a1`; rulings R37, R50 to R59 and R62): the three rules as `HandoffPass` runs them, in quanta. Erosion: `EROSION_K_Q` = 52_428 and `EROSION_RATE_TICK_Q` = 52_428 a tick (the constants above as integer rationals), `v_crit = isqrt(EROSION_K_Q^2 * (rho_p - rho_l) / rho_l)`, `v` the neighbour's readback speed, and a settled cell gives one powder portion a tick to a 4-neighbour holding at least `LIQ_MIN_Q` of liquid. The eroded amount goes to the neighbour offering the most, the first in the order right, down, left, up on a tie, which for one liquid is the fastest; a powder no denser than the liquid is lifted only by the neighbour above, at any speed, up to what that liquid can still carry (R62), and not by a neighbour beside or below. Sediment is moved by the liquids solver's stages; the Archimedes term of `pflip_advect.glsl` is the legacy solver's, and a sediment particle sinks through liquid by the settle stage (the liquids design's 6.6 as amended). Rest handoff: the cell's own readback velocity under `8 * REST_SPEED_Q` = 5_240 `POS_ONE` a tick on each axis, a tenth of a cell a tick, over an obstacle of the mask or in the grid's bottom row; the sediment portion's amount, not `count / 8`, moves to the powder owner whole (`CellWorld.move_owner`), and its energy stays in the cell; the light sediment the cell's liquid floats stays liquid-owned (R56).

### 6.4 Overfill and yielding

When portions exceed a cell, movers resolve it in this order, and nothing is deleted:
1. Gas yields: the gas pass pushes quantity to neighbours; in a cell with no room and a liquid portion the gas becomes solver particles (6.5).
2. Liquid yields: the solver pushes particles out of obstacle cells.
3. Powder yields: eviction (6.2).
4. Bodies never yield; only Godot physics moves them.

Amended 2026-12-27 (the liquids design `2026-11-02-liquids-design.md`, sections 7.4, 7.5 and 12, with the settling design's amendment of its section 12; the liquids plan, Tasks 11 and 12, `ef0744e` and `4fa851a`): with liquid, overfill begins at the bridge's build. A cell that holds atmosphere gas and that the merge's room-taking slots would close (room 0, liquid at or above `LIQ_MIN_Q`) joins the tick's displacement blob, and the paint's displacement law (`GasDisplacement.run`, with no pore gas kept) pushes its gas downhill to open cells before the slots are added. Then gas yields: gas with no way out stays, the cell's room sum exceeds one for a tick, and the gas pass traps it at the next tick as bubble particles (6.5.6). Liquid yields in the solver by its settle stage, which passes a crowded cell's excess to its neighbours (the settling design, `2026-11-23-liquid-settling-design.md`, 7.4), not by a density correction; a particle inside an obstacle after a mask change is pushed to the nearest open 4-neighbour (the liquids design's 6.1, stage 14).

### 6.5 Gas pass

Atmosphere gas is one portion per substance per cell, amount = quantity `Q_s` in `FRAC_ONE` quanta; only gas-owned portions move here, never powder, liquid, bodies or solutes. Pressure is uniform within a connected body of free air at the end of every tick up to the floors of R1, buoyant gas crosses the pot in whole-cell exchanges, one cell per substep at a speed set by the density contrast, and packed powder throttles gas by its `permeability`. The pass runs over the cells of active chunks and the bodies they belong to, in the order of 6.5.8, each step reading one consistent state. Every number is an integer at its design scale and every chain is in the code comment of the function that owns it (`GasField`, `GasPooling`, `GasAdvection`, `GasPass`); the gas design's section 9 is the record of how these rules were built.

**6.5.1 Cell classes and quantities.** Per cell, cached in persistent packed arrays:
- `kind`, in precedence: **wall** (mask wall); **sky** (mask sky); **closed** (room 0 and liquid at or above `LIQ_MIN_Q`); **pile** (powder plus body coverage at or above `POWDER_SOLID_Q`); **free** otherwise, a cell partly filled with liquid included (its gas sits above the surface).
- `tau = mul_div(e_ambient(cap), FRAC_ONE, energy)`, the energy the cell's thermal mass would hold at ambient over the energy it holds (exact design 4.3; `FRAC_ONE` when either is 0): exactly `FRAC_ONE` for a cell created at ambient, `FRAC_ONE / 2` at twice its ambient energy; capacity `C = (max(room, R_MIN_Q) * tau) >> 20` with `R_MIN_Q` = `FRAC_ONE / 20` = 52_428; quantity `Q`, the sum of the gas portions; pressure `P = mul_div(Q, FRAC_ONE, C)`, so `FRAC_ONE` of ambient air in an empty cell has pressure `FRAC_ONE`, two units at twice the ambient energy, and a hot cell holds less gas at the same pressure.
- density index `d = (mul_div(Σ mass_s, FRAC_ONE, Q) * tau) >> 20` with each portion's mass `(Q_s * density_q) >> 20` floored, the mean reference density of the mix per unit quantity; 0 without gas.
- link permeability `perm`: `FRAC_ONE` for a free or sky cell, 0 for a wall or closed cell, and for a pile `mul_div(Σ (amount * permeability_q) >> 20, FRAC_ONE, powder + body)` over its powder portions, bodies counting 0. A pair's permeability is the smaller of its two cells'. It scales every transport across a pile face, the link (6.5.3), the advection exchange (6.5.4) and the diffusion flux (6.5.5), and 0 blocks all three: a sealed powder or a plate stops pressure, parcels and composition alike, and a parcel under or inside a sealed pile rests.

Amended 2026-12-27 (the liquids design `2026-11-02-liquids-design.md`, sections 7.4 and 12, builder check question 2; the liquids plan, Task 11, `ef0744e`): the closed class's liquid figure is `CellWorld.liquid_amount`, the `OWNER_LIQUID` portions of substances that are not gas-phase, liquid and sediment, and no bubble. It is the cell world's reading of the solver's `fill_liquid`, so the closed rule and the solver's free-surface conversion read one quantity against `LIQ_MIN_Q` and cannot trap and free a bubble by turns.

The caches are refreshed, not rebuilt: the snapshot refreshes every cell of a chunk that is active or that an earlier pass of the tick changed (so an energy the heat pass set reaches pooling the same tick), each step refreshes the cells it changed before the next step reads them, and the tick ends with every changed cell refreshed, so the field is exact when the tick ends, in sleeping chunks too. The refresh compacts nothing: there is no dust, a slot at amount 0 is dropped by the pass that emptied it (R3). A refresh that changes a cell's kind raises `kinds_changed`, and the body labels (6.5.2) are rebuilt only then. The whole grid is refreshed once, at the first tick on a world, a world told apart by identity.

**6.5.2 Bodies and pooling.** A body is a 4-connected set of free cells: walls, closed cells and piles split bodies, sky cells are the boundary, not members, and a body with a sky-adjacent member touches the sky. The labels persist across ticks and are rebuilt by an iterative flood fill in ascending cell order when `kinds_changed` is set. Nothing happens while no chunk is active. Every body that holds a cell of an active chunk is levelled whole, its sleeping cells included, so a pour on the floor sees the sky through the sleeping air above it.

For a body, `p = mul_div(Σ Q_i, FRAC_ONE, Σ C_i)` over its cells, or `FRAC_ONE` for a body touching the sky; each cell's target is `(p * C_i) >> 20` and its delta `Q_i - target`. A body is levelled only when some cell is out of band, `|delta| > (PRESSURE_EPS_Q * C_i) >> 20` with `PRESSURE_EPS_Q` = 5242 (the floor of 0.005 * 2^20); then every cell with a non-zero delta takes part (there is no `MOVE_EPS`):
- a cell above target gives `mul_div(amount_s, delta, Q)` of each gas portion in slot order, so its composition is unchanged and the floor's remainder stays (R1: it keeps up to a quantum per portion), each share with its energy by thermal mass (R2), into the body's pool;
- the deficit cells are served in ascending cell order. A deficit cell whose six slots cannot take every pool substance is skipped and counted in `overflow_count`; the tick reports the overflows. In a sealed body cell `i` receives `mul_div(deficit_i, moved, D)` of the pool mix, `D` the sum of the eligible deficits, no cell taking the rest; nothing moves in a sealed body without a surplus cell or without an eligible deficit cell. In a body touching the sky a deficit cell takes `min(deficit_i, pool left)` first and the rest of its deficit, less what the pool delivered, as ambient air with `ambient_energy_of`, booked as entered. A delivery gives each pool substance `mul_div(give, held_s, pool left)`; a share that floors to 0 stays in the pool and lands where it reaches one, so a trace is never smeared into dust; the delivery's energy is the pool's share by the fine thermal mass of what arrived, the pool's thermal mass recomputed from its contents before each give;
- a sky body's leftover pool is pushed into its sky-adjacent cells in ascending order, each taking `min(mul_div(L, C_e, C_exit) + carry, pool left)`, no cell taking the rest; each exit cell first gives at most that much of its own mix to the sky (each portion `mul_div(amount_s, out, Q)` with its R2 share, booked as left), then takes its share, so a surplus larger than the top layer's content stays there at raised pressure and leaves over the following ticks with the top layer's composition; an exit cell without a slot for a pool substance counts an overflow and hands its share on; what no exit cell takes, the floors' remainder included, is booked as left with the pool's energy, substance by substance, and energy no matter could carry as energy left;
- a sealed body's pool returns what it still holds, matter per substance and energy, to the lowest-index giver (a substance that cell has no slot for goes to the next giver, then to the eligible deficit cells; nothing is dropped), and energy its matter could not carry goes to the lowest-index giver too.

Every cell whose quantity or energy pooling changed is refreshed and marked, whatever its band (P5: a trace delivered into a sleeping chunk wakes it); the band is the trigger only, so a levelled body marks nothing the tick after. After pooling every cell is within its band of its target in the frame the run read; the floors and the delivered energies can put a refreshed cell out of its band again, so a levelling may take a few ticks before the band holds in the refreshed frame (the sealed 4x4 body of `pooling_sealed_conserves` is quiet from its sixth run), and then the body sleeps. The pool's composition means surplus from one place lands spread across the body in the same tick; that is the one approximation, and it is the one a real pot makes in a millisecond.

The pass keeps a per-tick ledger (`GasLedger`, integers) of what left and entered through the sky, per substance and as energy, from the exit cells, the ambient fills and the sky reset (6.5.7), so a whole-tick conservation test closes its books to the quantum: per substance `total(after) == total(before) - Σ net(sub)`, and likewise for energy with `energy_net()`.

**6.5.3 Pile links.** Pile cells belong to no body; gas crosses a pile face by a throttled exchange listed once per tick from the snapshot. Pairs are listed from each active free or pile cell and each in-bounds 4-neighbour of kind free or pile: a pile pairs with a free neighbour always, and with a pile neighbour to its right or below or in a sleeping chunk; a free cell pairs with a pile neighbour only when that pile's chunk sleeps. Free-free pairs are pooling's. The pair is oriented from the higher cached pressure `h` to the lower `l` (D1) and skipped when `dp = P_h - P_l < PRESSURE_EPS_Q` or its permeability is 0; otherwise

`q_eq = mul_div(dp, mul_div(C_h, C_l, C_h + C_l), FRAC_ONE)`, the transfer that would equalise the pair, and `q = ((perm_pair >> PORE_SHIFT) * q_eq) >> 20` with `PORE_SHIFT` = 2: a quarter of `q_eq` at full permeability (2.5 per second over `TICK_HZ`), the `EQUALISE_SHIFT` = 2 clamp implied because `perm` is at most `FRAC_ONE`, so four neighbours cannot push a cell past any of them and the explicit step stays stable in full cells, whose capacity is near `R_MIN_Q`; a lower permeability throttles the link and 0 seals it.

The listed quantity is applied as a fraction of the live source quantity, each gas portion moving `(amount_s * q) / Q_src` (floor, the remainder staying) with its energy by R2, so a cell feeding several links gives each its own flux. A full cell beside air settles without overshoot (the pressure difference falls by about three quarters a tick) and its chunk sleeps once the pair is within the floor; a free cell beside a pile takes or gives what the link moves, and pooling levels it across its body in the same tick.

**6.5.4 Buoyant advection.** Gas rises in whole-cell exchanges, one cell per substep (exact design S1, as built in Task 9): `RISE_SUBSTEPS` = 10 substeps per tick, 100 cells per second over `TICK_HZ` at full lift. At the start of the run the pass lists, in ascending order, every column holding a gas portion with a positive lift in an origin cell of a chunk the walk visits, one active this tick or marked this tick (exact design P5 as built: a chunk marked this tick is one an all-awake run visits, so visiting it can only agree; final review, 2026-11-01); origins are free and pile cells, wall, closed and sky cells are never origins, a sky cell is a target and a cell of a sleeping chunk may be a target, the exchange marking it so that the walk, which reads the marks live, carries the parcel on from the next substep instead of stalling it for the rest of the tick. A parcel never leaves its column and an exchange changes only two cells of one column, so the list is exact for the tick and a uniform atmosphere lists nothing. Each substep walks every listed column top-down as a work unit (2026-12-28: narrowed by the pass-speed design, section 5.2; the results are unchanged), so a parcel that rose is not processed again in the substep and a parcel below sees what came down; the exchange marks that cell below as well, so the sinking front of what came down cannot enter a chunk the walk would skip (exact design P5 as built; `advection_sinking_front_sleeping_exact`).
- lift `f = clamp(mul_div(d_u - w, FRAC_ONE, d_u), 0, FRAC_ONE)` against the cell above `u`, with `w = (density_q[s] * tau[cell]) >> 20` the parcel's weight at its cell's temperature, formed only when `w < d_u` (D1); 0 when `u` is off the grid, a wall or a closed cell, when the pair permeability is 0, when `u` holds no gas, or when `f` is below `LIFT_EPS_Q = PRESSURE_EPS_Q` (a one-quantum temperature difference rests, so a levelled body sleeps; R5). Full lift is the limit of a weightless parcel and no gas with mass reaches it (steam under ambient air lifts at 524_288, half).
- the carry is the cell's (`rise_carry` at the `POS_ONE` scale, `rise_carry_sub` naming the feeder), fed once per substep by the gas portion with the greatest lift, ties to the lowest slot (the most buoyant gas rises first, so steam does not wait behind warm air), by `(f * POS_ONE) >> 20`; it persists when another portion takes over the feeding. At `POS_ONE` that portion exchanges one cell up: `carry - POS_ONE` travels with it to `u`, overwriting any carry there, unless `u` is a sky cell, where the parcel's motion ends; the origin's carry is cleared and its cell-mates wait for a later substep. A cell without a rising portion holds parcels at rest with carry 0.
- an exchange: `up = (min(q, Q_u) * perm_pair) >> 20` of the parcel goes up with its energy share and the same `up` of the upper cell's mix comes down, `(amount_m * up) / Q_u` per portion (floor, the remainder staying in `u`) with their energy shares, every share formed from the state before either side moves, so the pair's quantities are unchanged up to the floors and no imbalance is created. A parcel larger than the gas above it splits: the part that fits goes on, the rest stays. Both slot checks run before anything moves; a refused exchange or an `up` of 0 leaves the carry 0 (the parcel is at rest this substep; a parcel refused every substep by a full cell keeps its chunk awake, an accepted cost). Steam under air goes up and the air comes down; a hot cell under a cold one of the same gas exchanges upward, which is convection; steam under loose sand enters the pile one pore's worth per exchange, throttled by the pair permeability; a heavy gas sinks because the lighter gas beneath it rises through it, so there is no downward walk.
- both cells of an exchange are compacted, refreshed and marked; a carry write that changes the stored value marks the cell, because the carry is state (P5).

**6.5.5 Diffusion.** Composition blurs between neighbours after advection. Pairs are listed once per tick from the live world: right and down from each cell of an active chunk, left and up when that neighbour's chunk sleeps; both cells free, pile or sky (a sky cell diffuses like any other); a pair whose two cells hold one gas portion of the same substance each has nothing to mix and is skipped. Per substance, with `x` the mole fraction `mul_div(Q_s, FRAC_ONE, Q)`, from the side with the higher fraction to the other,

`scale = ((min(Q_a, Q_b) * perm_pair) >> 20) / DIFF_DIVISOR` with `DIFF_DIVISOR` = 50 (0.2 per second over `TICK_HZ`), and `d = (scale * (x_hi - x_lo)) >> 20`,

listed when `d` is at least one quantum (no `MOVE_EPS`): composition moves, not net quantity, each flux with its energy by R2, and a trace keeps spreading until the sides differ by under 51 quanta of `FRAC_ONE`. A rising puff therefore spreads into wisps rather than a plug, and a sealed pile passes nothing.

**6.5.6 Trapping.** No flux enters a closed cell. A closed cell of an active chunk converts its gas: one gas spawn request per gas portion in slot order with that portion's quantity and its energy share (R2, from the cell as it then is), the quantity removed and the cell compacted. A trapped pocket keeps its volume because the solver is incompressible.

**Free-surface handoff** (the other direction): a cell whose merged readback shows gas particles and holds no liquid portion loses those particles through an edit and gains `count * FRAC_ONE / 8` of atmosphere gas quantity with the particles' energy; pooling then levels it across its body.

Amended 2026-12-27 (the liquids design `2026-11-02-liquids-design.md`, sections 7.4, 7.5 and 12; the liquids plan, Tasks 8, 12 and 13, `fbe1a7e`, `4fa851a` and `e333bec`): trapping's spawn requests are `KIND_GAS` requests the bridge's apply hands the solver, each a bubble particle of the request's amount (a request above a cell divides into parts of at most a cell, the liquids design's 7.3). The free-surface handoff runs in the solver, not by an edit: stage 15 converts a gas particle in a cell whose `fill_liquid` is under `LIQ_MIN_Q`, with no liquid in the open cell above (a top-row cell counting the sky as open; under an obstacle only where the cell's `fill_all` is under `FLUID_FILL_Q`), its amount and energy going to the cell's escaped sums, and the next build adds the escaped sums to the cell as `OWNER_GAS` portions with their amounts and energies, not `count * FRAC_ONE / 8`. A whole-cell bubble deep in a pool stays a bubble; a bubble under at least an eighth of a cell of liquid rises and converts in the cell above.

Amended 2026-12-27 (the liquids plan's final review; ruling R471; Task 24a's review, its M5): in the paragraph above, "with no liquid in the open cell above" is a shorthand. The rule built is the liquids design's 7.5 as amended (`LiqSurface`, `src/liquids/twin/stage_surface.gd`): the cell above is open and its `fill_liquid` is under `LIQ_MIN_Q`, so it may hold liquid under an eighth of a cell; the clauses in the brackets (the sky, an obstacle above) stand as written. The liquids design's 6.1, stage 15, carries the same amendment.

**6.5.7 Open sky.** The sky is the world's boundary: gas that advects into a sky cell has left the world. So has the liquid solver's matter (ruling R76, 2026-11-10, plan Task 15b; liquids design 7.4 step 3): the liquid, bubbles and sediment that the tick boundary's merge reports in a sky cell enter nothing and leave the world at the build, booked per substance and as energy in the bridge ledger's sky figures, so a full cauldron overflows out of the world. After pooling, every sky cell is rewritten to exactly `FRAC_ONE` of air at ambient energy for that air (`ambient_energy_of(FRAC_ONE, air)` = 1378), and the difference is booked, not the content: per gas portion the net, amount minus its target (`FRAC_ONE` for air, 0 otherwise), is left with its energy share (R2) when positive and entered as ambient air with `ambient_energy_of` when negative, a missing air portion counting `FRAC_ONE` entered; then the residual `e_before - e_after - e_left + e_entered` (the retained matter's change to ambient and the floors of the shares) is booked as energy left when positive and entered when negative, so the ledger's energy net is exactly the cell's energy before minus after. A sky cell is marked when an amount or its energy changed.

**6.5.8 Order and marking.** Snapshot (6.5.1), pile links (6.5.3), buoyant advection (6.5.4), diffusion (6.5.5), trapping (6.5.6), refresh, pooling (6.5.2), sky reset (6.5.7), refresh, the canonical sort of the spawn requests. Pooling after the transports means every tick ends levelled up to the floors. Every step marks every cell it changed, quantity, energy or carry; a quiet field marks nothing. No flux crosses a wall. The pass has no randomness: the same inputs give the same arrays.

### 6.6 Liquid solver

Dynamics are unchanged. The bridge (9) gives it the obstacle mask, spawns and an edit buffer, and reads back merged cells and velocities.

Obstacle mask per cell: 1 for walls (as today), body cells with coverage at least `BODY_SOLID` (updated per frame from the body loop, 8.3), and settled powder with amount at least `POWDER_SOLID` (updated per tick). The bridge keeps the powder part between ticks; the body loop combines its part with it before each upload.

### 6.7 Chunk sleeping

A tick marks `chunk_changed` for any chunk where a pass changed an amount, an energy, a carry or the mask: every change, with no threshold, because the marks are what make sleeping exact (exact design P5: a chunk asleep gives the same state as a chunk visited, and the tests compare the two). At the next tick start a chunk is active if it or any of its 8 neighbours changed. Chunks containing stamped bodies or solver-owned portions count as changed. Powder, gas, chemistry, handoffs and eviction visit active chunks only (2026-12-28: narrowed by the pass-speed design, sections 5.1 and 5.2; the results are unchanged). The heat pass keeps `heat_active` exactly: a chunk is heat-active for the next tick when a pair in it moved at least one energy quantum this tick or a burner cell in it changed; it also visits chunks that are active from transport, since moved matter can create a difference the previous heat pass never saw (2026-12-28: narrowed by the pass-speed design, section 5.4; the results are unchanged). A pair that cannot conduct (conductivity 0 on either side) or whose flux floors to 0 does not keep a chunk heat-active, so a chunk sleeps when nothing in it would move (there is no `HEAT_EPS`; the tail before sleep is longer than the float's half-degree cut: the settled pile sleeps 18 ticks after rest, inside the 30-tick window). The sleeping rules kept as quanta are the pressure band `PRESSURE_EPS_Q` (the link floor and pooling's trigger), the lift floor `LIFT_EPS_Q` and the powder rest rule (6.1).

Amended 2026-12-27 (the liquids plan's final review; ruling R471; the liquids design `2026-11-02-liquids-design.md`, 7.4 and section 10, item 6, as amended; the liquids plan, Task 22b, `dcabe8e` and `4db8554`; ruling R132): "chunks containing ... solver-owned portions count as changed" is not built. The bridge's build marks a cell (`ChunkSleep.mark_cell`) only where its portions or its energy change, and is not made at all where it would be the identity (`LiquidBridge._build_is_identity`, the bridge's identity skip), so a pool whose merge did not change leaves its chunks unmarked and the passes' own sleeping passes them by. The skip is exact by P5: a run with every chunk marked before each tick reaches the same hash at every tick (`passes_skip_unchanged_liquid_chunks`). Chunks containing stamped bodies are the body design's.

Amended 2026-12-27 (the liquids plan's final review; ruling R471; the liquids plan, Task 14 and Task 22b, `e333bec` and `dcabe8e`): the handoffs do not "visit active chunks only". `HandoffPass.run` (`src/cells/handoff_pass.gd`) walks every cell holding a liquid-owned portion (the sediment rest rule) unless the liquid rests (`LiquidBridge.rests`), and every settled cell (the erosion rule), whatever its chunk: a liquid that moves without changing a cell's amounts can erode a settled cell in a chunk asleep (`rest_mask_follows_an_erosion_in_a_chunk_asleep`). Chemistry is not built (the chemistry design's) and eviction is the body design's.

Randomness: none in the migrated passes; the powder diagonal is the pair parity (6.1). When a design needs a draw it takes `FixedMath.hash32(run_seed, tick, cell, draw)`, a stateless published hash that is the same on CPU and GPU, never a `RandomNumberGenerator`; `CellTick.run_seed` is carried for it.

## 7. Heat

### 7.1 Energy accounting

A cell's energy `E` (`ENERGY_ONE` quanta) is the state. Its thermal mass `C = Σ (mass * heat_capacity)` over its portions plus, for a wall cell, the wall material at amount one, is derived by the coarse chain of the exact design's 4.3 (`mass = (amount * density_q) >> 20`, `C = Σ (mass * heat_capacity_q) >> 20`, floored per portion, never clamped: `M_MIN` is gone), and its temperature `(E << 22) / C` is derived when asked, 0 for a cell with no thermal mass, which holds no energy and takes part in no exchange. Every exchange moves energy and temperature follows. Moving matter carries `energy_share`: `mul_div(E, s, C_fine)` with `s` the fine thermal mass of the moved amount (`(amount * density_q * heat_capacity_q) >> 30`, `FINE_SHIFT` 30) and `C_fine` the cell's before the move, everything when `s` covers the cell, the remainder staying with the source (exact design R1, R2); the destination's temperature follows from its energy over its thermal mass. The floors carry a measured bias: a cell that only gives warms, since each share floors and the remainder stays (1.6 K over about fifty ticks for a cell painted with steam every tick), accepted at the final review of 2026-11-01 and noted at `energy_share`; the unbiased nearest-rounding share `(2 * E * s + C) / (2 * C)` stays exact and conserving if it ever matters (exact design R2). Matter entering at ambient brings `ambient_energy_of(amount, substance)`, the fine proportion of a full cell's creation figure, so an injection agrees with `set_ambient`.

An empty open cell holds no energy; the first mass to arrive brings its energy with it. At stamp-in (8.2, 9.2) the carriers bring their energy: particles their energy per substance, body cells theirs, powder, gas and walls the cell's own.

### 7.2 Conduction

For each pair of 4-neighbours visited once (right and down, plus the pairs that cross in from chunks the pass does not visit), from a snapshot of the visited cells' thermal mass, energy, temperature and conductivity taken at the start of the substep (exact design S1), with `h` the hotter cell and `c` the cooler so that every operand is non-negative (D1), and the conductivities amount-weighted (`conductivity_of`; walls: the material):

```
diff  = temp[h] - temp[c]                                 # TEMP, > 0
k     = min(cond[h], cond[c]) / (TICK_HZ * substeps)      # FRAC per substep, floor
clamp = mul_div(cap[h], cap[c], 4 * (cap[h] + cap[c]))    # FRAC: a quarter of the equalising rate
q     = (min(k, clamp) * diff) >> 22                      # ENERGY, floor
delta[h] -= q;  delta[c] += q                             # applied once every pair of the substep is listed
```

The clamp is a quarter of the energy that would equalise the pair, so four neighbours cannot push a cell past any of them; this keeps the explicit scheme stable for any property values, including near-massless air, and the proof is an integer inequality pinned for the extreme masses. A tie, a thermal mass of 0 on either side or a flux that floors to 0 moves nothing. `substeps` is the dial on the heat pass (default 1): the substeps divide the tick's time, each a snapshot-apply cycle over `1 / substeps` of the tick with the clamp applied per cycle, so a rate-limited pair conducts about the same per tick whatever the count and the dial changes only how far the clamp lets fast materials spread. The floor leaves the hotter cell a sliver below one quantum (R1); air-to-air conduction floors to nothing below a 1.7-degree difference (the clamp 37 over 2^22) and air-to-iron below 0.85, which matters little since heat moves through gas by advection.

### 7.3 Sources and boundary

- Burner: a temperature source, not a power (the exact design's 4.5 bounds every source; a fixed power is unbounded). While on, each burner cell (4.4) with a thermal mass is set after conduction to `energy_at(cap, burner_temperature_q)`, with `burner_temperature_q` the development dial, 800 degrees absolute (527 Celsius) by default; the difference is booked in the heat pass's ledger as `burner_energy_in` or `burner_energy_out`. Heat reaches the vessel by conduction at the law's rate, so no cell can pass the burner's temperature. The burner switch is a tick input event (exact design P1), which the sandbox's key queues for the next tick. The real burner tool is piece 3.
- Reactions: burning pays `burned_mass * energy_density` into the cell (plan 2, in energy quanta).
- Boundary: wall cells on the grid edge, except burner cells (a source is not a sink), and open-sky cells relax toward `e_ambient(cap)` by a floored tenth of the difference per tick (`BOUNDARY_DIVISOR` = 10: 1.0 per second over `TICK_HZ`), the difference formed from the larger side (D1) and booked as `boundary_energy_out` or `boundary_energy_in`, so that `total energy after == before + burner_energy_in - burner_energy_out + boundary_energy_in - boundary_energy_out` to the quantum (exact design T2).

### 7.4 Phase changes

Run in the chemistry pass after conduction. For a portion whose temperature passed its threshold:

```
excess = (T - T_threshold) * M            # energy above the threshold
converted = min(amount, excess / (density * L))
E -= converted * density * L               # T returns to the threshold
```

`L` is `latent_heat_vaporisation` for boiling and condensing, `latent_heat_fusion` for melting and freezing. Freezing and condensing release the energy with the same formula and opposite sign. The converted amount becomes an edit on the portion's owner and a product in the owner decided by 10.2. Phase-change targets (water, steam, ice) stay as the current `ReactionRules` maps them; the data-driven mapping is piece 2. Plan 2 writes this as an integer chain (the exact design's 5.3 is the model; R6: the excess is formed in energy quanta and the amount consumed in proportion, floored, with thresholds in `TEMP_ONE` quanta from the millidegree data).

### 7.5 Solver temperature

Particles carry temperature (9.1). The solver's existing per-cell temperature upload, used for thermal expansion of density, is replaced by the particle temperature: `pflip_compute_cell_density.glsl` applies `THERMAL_EXPANSION` from the merge pass's mean particle temperature. Each tick the edit buffer writes the cell's new temperature back to the particles in it.

## 8. Bodies

Superseded 2026-10-27 by the exact design's 9.3 and 9.4: every solid is a body of cell clumps moved by our own integer engine (poses in `POS_ONE` and `TURN_ONE`, sine and cosine from a table, integer square roots, contacts resolved from a snapshot in a fixed number of iterations), not `RigidBody2D`, and the coupling to the grid is by four-by-four occupancy masks. The template, stamping, medium-force, rest and shape rules below stand as the behaviour that design must keep, in quanta (`amounts` as `FRAC_ONE`, energies per body cell in place of temperatures).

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

Superseded 2026-10-27 by the exact design's 9.2: an integer particle layout (positions and velocities in `POS_ONE`, energy per particle in `ENERGY_ONE`, concentrations as `FRAC_ONE` fractions), integer sums in the merge readback (no `temp_sum_fp * 256`), edits and spawns as whole quanta with no fractional remainders. The passes and buffers below stand as the shape of the bridge.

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

Amended 2026-12-27 (the liquids design `2026-11-02-liquids-design.md`, sections 4 and 12; the liquids plan, Tasks 1 and 3, `3ef22e1` and `e403b7d`, with the settling design's word 14): a particle is 16 int32 words, 64 bytes, in the order `LiquidConstants` names them: `pos_x`, `pos_y`, `vel_x`, `vel_y` (`POS_ONE`), `substance`, `kind` (`KIND_LIQUID`, `KIND_GAS`, `KIND_SEDIMENT`), `amount` (`FRAC_ONE`, 1 to `FRAC_ONE`, 0 dead), `energy` (`ENERGY_ONE`), two solute ids with their amounts, `carry_x`, `carry_y`, `sink_credit` (`W_SINK_CREDIT`) and one reserved word. There is no `alive` word (a particle at amount 0 is dead and compacted away), no float, and no per-substep mean of temperature or concentration: a particle carries its own energy and solutes, and heat conducts in the cell world between the build and the apply (the liquids design's 7.4).

### 9.2 Merge readback

New pass `pflip_merge_cells.glsl` after p2g: per cell, up to 4 slots keyed by substance id, claimed with atomics:

```
int   substance;  int count;  int temp_sum_fp;   // temperature * 256
int   dissolved_id[2];  int conc_sum_fp[2];       // concentration * 65536
```

Read back at the tick boundary with the existing readback mechanism. Kind is derived on the CPU from the substance's phase. The worker turns slots into portions: amount `count / 8`, owner liquid, temperature `temp_sum / count`, and dissolved portions with quantity `mean concentration * amount` pointing at the liquid slot. `LiquidReadback` gains these fields plus `velocity: PackedVector2Array` (9.3); `markers`, `secondary_markers` and `densities` stay for the renderer and existing consumers.

Amended 2026-12-27 (the liquids design `2026-11-02-liquids-design.md`, sections 7.2 and 12, with its 7.2 amendment of this date; the liquids plan, Tasks 10 and 21a, `84f5611` and `3ed6792`): the merge is built order-free and read as `BridgeReadback`. Per cell up to `MERGE_SLOTS` = 4 slots keyed by (substance, kind), each with its count, its amount sum and energy sum (two words each) and two solute ids with their amount sums, built from a scratch indexed by (cell, substance, kind) that every live particle adds to by integer atomic adds, ranked by substance id, then kind. A fifth key of a cell, or a third solute id of a key, goes to the readback's overflow list with nothing dropped, and the build logs it. The device's passes are `liq_merge_scatter`, `liq_merge_compact`, `liq_merge_escaped` and `liq_velocity_field`, packed into one buffer read once a tick. The build turns a slot into an `OWNER_LIQUID` portion with the slot's amount and energy (a portion's kind is its substance's phase); `LiquidReadback` and its float fields are the legacy scene's.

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

Amended 2026-12-27 (the liquids design `2026-11-02-liquids-design.md`, sections 7.3 and 12, with its 7.3 amendment of this date; the liquids plan, Tasks 8, 10, 13 and 21b, `fbe1a7e`, `84f5611`, `e333bec` and `e1a6777`): the edits are `LiquidEdits`, a list of integer edits per cell, not dense arrays: `remove(cell, substance, kind, up_to)`, `set_energy(cell, energy)` (an energy, not a temperature), `scale_solute` and `add_solute`. A remove takes `floor(amount * R / T)` from each matching particle and the remainder in index order; `set_energy` partitions the figure by fine thermal mass, the remainder to the lowest-index particle; every effect is known on the CPU when the edit is queued, and nothing is confirmed back but the count of spawn entries taken. The apply runs on the device as `liq_apply` with the compaction, the spawns and the merge and split (`LiquidGpuApply`). Spawns are `{cell, substance, kind, amount, energy}` requests in integer quanta, placed in the cell by `FixedMath.hash32` with velocity 0. No edit or spawn is fractional: there is no remainder dictionary.

### 9.5 Liquid layer texture

New pass `pflip_cell_texture.glsl` writes an RGBA8 texture per frame: dominant particle substance in the cell, density byte, dominant kind, 0. Exposed through `Texture2DRD` to the composition shader.

## 10. Tick pipeline

### 10.1 Boundary (main thread, every sixth physics frame)

The tick is synchronous (plan 2's decision, exact design P4): the same function is called at the boundary on the main thread and there is no worker thread to join; "the worker" below is that call.

1. Join the worker; blocks only when a tick overran, which is counted.
2. Apply the finished tick's outputs: edit buffer to the GPU and dispatch; spawn list; body writes (8.2, 8.6); wall temperatures; obstacle mask from settled powder.
3. Publish the snapshot: duplicate the cell arrays for the renderer and inspector; write the cell-world layer and temperature textures.
4. Gather inputs: merge and velocity readback, body transforms and cell arrays, queued dispensing and burner input, the tick index.
5. Start the worker on the next tick.

The worker sees only arrays and the input copies. Rendering-device calls and physics objects stay on the main thread. Single-threaded, by decision: the same function called synchronously at the boundary; a worker thread is not planned.

### 10.2 Worker tick order

As built for plan 1 (`CellTick.run_tick`): `begin_tick`, the input events stamped with this tick (paint and burner, exact design P1), the sleep flags, heat, powder, gas, in that order, then the integer timings and the messages; `tick_index` grows once per tick. As built with a liquid solver attached (liquids design `2026-11-02-liquids-design.md`, section 3): `begin_tick`, the bridge ledger's clear, the bridge's build, then the input events, the sleep flags, heat, powder, gas, the handoffs and the bridge's apply. There the build comes before the inputs (ruling R71, 2026-11-10, plan Task 15), so that it exchanges the world's liquid for the solver's before an input touches a cell and drops exactly the liquid share the last apply gave; an input then acts on the merged world. Without a solver there is no build and the order is plan 1's. The full order:

0. **Inputs**: the tick-stamped events of this tick, in arrival order; the powder paint displaces the blob's gas by the displacement law before it is added. With a liquid solver they are applied after step 1, the build (ruling R71, 2026-11-10, plan Task 15: the build must find each cell as the last apply left it).
1. **Build**: drop liquid- and body-owned portions; stamp bodies; merge solver slots; set each cell's energy (7.1); mark chunks.
2. **Eviction** (6.2).
3. **Heat** (7.2, 7.3).
4. **Chemistry**: the current seven `ReactionRules` ported to portions in the same cell, minus rule 5 (heat transfer, now the heat pass), plus phase changes (7.4). Products inherit the owner of the consumed reactant of the same phase; otherwise by phase: solid to powder, liquid to the solver, gas to the solver if the cell holds liquid and to the atmosphere otherwise. A product needing room the cell lacks blocks the reaction and logs it. The rule rewrite, cross-cell reactions and data-driven products are piece 2.
5. **Powder** (6.1).
6. **Gas** (6.5).
7. **Handoffs**: free surface, trapped gas, sediment rest (6.3, 6.5).
8. **Sleep flags** (6.7).
9. Outputs: edit buffer, spawn list, body writes, changed-cell list for unfreezing, snapshot arrays, per-pass timings.

Edits address cells, not particles, and apply one tick after they were decided. The solver has moved up to one tick by then; that is intended at this coarseness.

Amended 2026-12-27 (the liquids design `2026-11-02-liquids-design.md`, sections 3, 7.3, 7.4 and 12, with its section 3 amendment of this date; the liquids plan, Tasks 12, 13 and 15 and the safety item after Task 22a, part 2, `4fa851a`, `e333bec`, `b38cbf4` and `c77da63`): with a liquid solver attached the tick's first act is the solver's readback (`LiquidBridge.take_readback`), before `begin_tick`. A tick whose readback is not taken, from a solver that is lost or cannot be used, does not run: its messages say "tick N did not run" and why, and nothing moves. Step 1's build runs the displacement law over the cells the merge closes before it adds the merge's slots (`GasDisplacement.run`; 6.4 as amended). Edits apply at the end of the boundary that ends the tick which queued them, before any substep runs, on exactly the particles the merge described: the solver has not moved since the readback, so an edit's effect on the books is known when it is queued, and the solver does not move between an edit's decision and its apply.

### 10.3 Budget

| | M5 Max | floor (5x) |
|---|---|---|
| wall time per tick | 100 ms | 100 ms |
| worker budget, as M5 Max work | 20 ms | 20 ms |
| probe tick, single substance, 96x72 (measured) | 5.9 ms | |
| left for portions, heat, chemistry, bridge | about 14 ms | |
| boundary work on the main thread | 2 ms | |

Chunk sleeping carries this: most of the grid is still air or settled matter. If the busy scene (13.3) misses the budget after sleeping, the hot pass moves to a C++ GDExtension with the same arrays; that is the agreed fallback, not a redesign.

The gas pass's fixed cost while anything moves is the pooling reduction over the atmosphere body, one flat loop over the cached arrays; its variable cost is GDScript call overhead per active chunk across the snapshot, links, advection and diffusion. Float world, measured headless on the M5 Max (2026-10-18): 0.003 ms per tick idle (the whole tick 0.4 ms), and at the first tick after the disturbance 9.2 ms for the thin pour with 30 active chunks and 13.4 ms for the steam puff with 43, about 0.25 ms per active chunk, both over the gas design's 8 ms gate, which held to about 20 active chunks. 2026-10-20: accepted as-is for now by the user. Integer world (2026-10-27, commit e5245dc, re-run at the documents commit): idle gas 0.002 ms mean and 0.003 max, the whole tick 0.530 mean and 0.571 max (PASS); the thin pour at rest from tick 2 and asleep at tick 4, tick-1 gas 13.989 ms (13.521 re-run) with 30 active chunks; the steam puff gone at tick 12 and asleep at 15, tick-1 gas 44.506 ms (41.020 re-run) with 43 active chunks, about 28 ms of it advection over 94 listed columns because pooling spread the puff body-wide in tick 0 and every changed cell is marked (exact sleeping); about 0.4 ms per active chunk, against the float's 0.25 for two reasons: the S1 column walk visits every cell of every active chunk in a listed column ten times per tick, the larger term, and the P5 marking widens the awake set (the remedy named in the exact design's section 10, per-column parcel lists, addresses the walk). Both are over the 8 ms gate and over the exact design's G5 throughput gate (1.2 times the float figures), whose verdicts `tests/perf/gas_probe.gd` prints; the G5 miss is recorded in the exact design's section 10 and was accepted as unmet for now by the user on 2026-11-02, as the 8 ms gate before it.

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
- every assertion is an integer equality (exact design T1): law tests derive their quanta by hand in a comment, scenario tests assert ledger identities, structural facts and values pinned by replay;
- powder: a free grain falls three cells a tick, one per substep, a column falls together, piles form by the pair parity, denser sinks through lighter at the floored pace of its carry, every swap, push-back and hand-off conserves amount and energy to the quantum, and reversing the unit order changes nothing;
- gas: a body of free air pools to its pressure in one tick up to the floors and a body touching the sky to pressure `FRAC_ONE`, what crosses the sky booked in the ledger to the quantum; gas rises one cell per substep at full lift, five cells a tick at steam's half lift under air (`advection_half_lift_five_cells`), warm gas ends above cold, diffusion goes toward halves;
- heat: conduction conserves energy exactly and never overshoots for extreme masses (an integer inequality), the burner holds its temperature and the ledger closes, latent heat holds the plateau and converts at the expected rate (plan 2);
- portions: merge rules, overflow handling, edits and spawns in whole quanta, stamp coverage sums to exactly `FRAC_ONE` (plan 3);
- determinism: the same state and inputs give identical hashes after 100 ticks; sleeping on and off give the same hash; a save and load mid-run does not change the hash; the golden pour and puff hashes hold.
- every feature: each rule, formula, threshold and interaction the spec states has at least one unit test that pins it; `tests/COVERAGE.md` maps spec rules to test names, every plan extends it with a closing audit task, and a plan is not done while it has an open gap;
- chemistry (plan 2): one test per reaction rule (holds below its threshold, fires above it, products and ratios from the `.tres` data, reactant mass equals product mass, energy paid in per `energy_density`, the rate an integer rational per second over `TICK_HZ`), one per phase change (plateau, conversion rate, reversal on cooling, energy conserved), a substance-pair interaction matrix that puts every ordered pair of substances in contact for a fixed number of ticks (amount and energy conserved, no NaN, no negative amount, no overflow, outcome matches an expected table of reacts / dissolves / inert), and dissolution accounting (concentration, precipitation when the solvent leaves).

### 13.2 Solver, with a GPU (`tests/integration`, windowed)

Edit pass removes exact counts and sets temperatures; merge readback matches a CPU count of a known particle set; velocity readback matches a known flow; gas and sediment handoffs round-trip without losing matter.

### 13.3 Scenarios (`tests/gameplay`, the definition of done)

Scenes at 96x72 run for a fixed number of ticks and assert ranges:
- boiling pot: water holds within 2 degrees of the boiling point, steam rate matches burner power over latent heat within 20 percent, bubbles join the atmosphere and leave through the open sky;
- lead ball on sand: dent 1 to 3 cells, rim at least 1 cell, the ball frozen within 2 s;
- plank on sand: rests within half a cell of the surface; ice floats and iron sinks as today;
- water jet on a sand pile: the pile loses at least 10 cells in 5 s and sediment deposits downstream;
- sand poured on water: all of it settles on the bottom within 5 s;
- every scenario: amount per substance and total energy change only by booked sources, sinks and reactions, exactly (exact design T2);
- perf gate: the busy scene (boiling pot, sand pile, two bodies, jet) keeps the worker tick under 20 ms on the M5 Max with no overruns and boundary work under 2 ms;
- fps under load as today.

Amended 2026-12-27 (the liquids plan's final review; rulings R471 and R473; the record `tests/perf/liquids/jet/jet-probe-report.md`, `6a4af65`): "water jet on a sand pile: the pile loses at least 10 cells in 5 s and sediment deposits downstream" is read by no test, and its figure is not met as measured on 2026-12-27 on the twin. The erosion law's own requests (6.3) take at most 2.440 cells in 5 s (the sandbox's spigot straight down on a flat bed of sand two rows deep), 0.040 at best on a heap, and 0.141 on the wash scene of record. Counted as sand gone from the pile by any cause, a sloped bank struck by the stream loses 11.003 and 15.360 cells: its face slides into the water, set off by the erosion's bites. The sediment's travel downstream and its return to powder are held by the liquids design's scenario 5 and its wash scene. The figure stands as written: told to the owner on 2026-12-27, not yet decided by the owner (the choice put: a known limit, the figure retired for the liquids design's scenario 5, or a change of what the erosion law reads). Amended 2026-12-28 (the owner's word of 2026-12-28, "record current numbers"; the liquids ledger's ruling R481): decided by the owner. The figures measured on 2026-12-27 above stand as the record of what the erosion law does; the figure of 10 cells in 5 s stays unmet as a known limit, read by no test; nothing of the erosion law changes.

### 13.4 Manual

"Build and run" means import and launch; the user drives the scene. No test suite runs unless asked.

## 14. Code layout

New, under `src/cells/`, one class per file:

| file | responsibility |
|---|---|
| `fixed_math.gd` | the scale constants, `mul_div`, `div_floor`, `isqrt`, `from_ppm`, the stateless hash and the FNV fold (exact design 4, 5, P2, P7) |
| `cell_world.gd` | arrays, constants, accessors, room, the thermal-mass chains, energy shares, the state hash |
| `cell_tick.gd` | boundary, worker thread, input and output passing |
| `build_pass.gd` | stamp, merge, temperature at stamp-in, chunk marking |
| `eviction_pass.gd` | 6.2 |
| `heat_pass.gd` | 7 |
| `chemistry_pass.gd` | 10.2 step 4 |
| `powder_pass.gd` | 6.1 |
| `gas_pass.gd` | 6.5: definitions, constants, order, pile links, diffusion, trapping, sky reset |
| `gas_field.gd` | 6.5.1, 6.5.2: per-cell gas caches, kinds, permeability, body labels |
| `gas_pooling.gd`, `gas_ledger.gd` | 6.5.2: body levelling, the sky ledger |
| `gas_advection.gd` | 6.5.4 |
| `handoff_pass.gd` | 6.3, 6.5 |
| `chunk_sleep.gd` | 6.7 |
| `liquid_bridge.gd` | readback parsing, edit buffer, spawn list, obstacle mask |
| `cell_body.gd`, `cell_body_manager.gd`, `body_template.gd` | 8 |
| `vessel.gd` | static mask, burner cells, boundary cells |
| `cell_renderer.gd`, `cell_compose.gdshader` | 11.1 |
| `cell_inspector.gd` | 11.2 |

Solver: new `pflip_merge_cells.glsl`, `pflip_apply_edits.glsl`, `pflip_cell_texture.glsl`; changed `pflip_g2p.glsl`, `pflip_compute_cell_density.glsl`, `particle_fluid_solver.gd`, `liquid_readback.gd`.

Amended 2026-12-27 (the liquids design `2026-11-02-liquids-design.md`, sections 3 and 12; the liquids plan, Tasks 1 to 23b, `3ef22e1` to `e4ee104`): the solver is new and lives apart from the legacy files, which it does not change. `src/liquids/` holds the interface `liquid_solver.gd`, the GPU solver and its helpers (`liquid_gpu_solver.gd`, `liquid_gpu_frame.gd`, `liquid_gpu_apply.gd`, `liquid_substep_driver.gd`, `liquid_dispatch_plan.gd`, `liquid_readback_layout.gd`, `liquid_readback_hold.gd`, `liquid_apply_layout.gd`, `liquid_apply_rest.gd`, `liquid_shaders.gd`), the state and its checks (`liquid_state.gd`, `liquid_state_range.gd`, `liquid_table_range.gd`, `liquid_constants.gd`, `liquid_math.gd`, `liquid_edits.gd`, `bridge_readback.gd`) and the layer (`liquid_layer.gd`); `src/liquids/twin/` holds the twin, `liquid_twin_solver.gd` and one class a file, each a stage or a part of the settle stage (the `settle_*.gd` files); the shaders are `src/shaders/liquids/` (`liq_*.glsl` and five `.glslinc` includes). Under `src/cells/`: `liquid_bridge.gd` (the readback taken, the build, the apply, the obstacle mask), `bridge_ledger.gd`, `gas_displacement.gd` (the displacement law the paint and the build share), `handoff_pass.gd` (6.3), `liquid_layer_pacer.gd`, `sandbox_spigot.gd` and `liquid_choice.gd` (the sandbox's spigot and liquid).

## 15. Removals

- GPU powder grid: `src/simulation/gpu_simulation.gd`, `particle_grid.gd`, `src/shaders/particle_update.glsl`, `fields_update.glsl`.
- Gas solver: `src/simulation/vapor_sim.gd`, `src/shaders/fluid_advect.glsl`, `fluid_body_forces.glsl`, `fluid_classify.glsl`, `fluid_damping.glsl`, `fluid_divergence.glsl`, `fluid_gradient.glsl`, `fluid_jacobi.glsl`. `fluid_wall_zero.glsl` stays; the liquid solver dispatches it.
- `src/simulation/mediator.gd`, `polygon_rasterizer.gd`.
- All of `src/fields/` and `src/rendering/`.
- Web: the Web preset in `export_presets.cfg`, `run/main_scene.web` in `project.godot`, `.github/workflows/web-probe.yml` (removed 2026-11-02, ahead of the plan). The public Pages site and the remote `gh-pages` branch were taken down on 2026-11-02 at the user's request: the branch was deleted and GitHub unpublished the site with it, its API refusing a direct deactivation.
- `spike/` entirely (removed 2026-11-02, ahead of the plan). `doc/spikes/` and `doc/perf/` stay.
- Tests tied to removed code: `tests/fluid_test.*`, `tests/unit/test_polygon_rasterizer.gd`, `tests/integration/test_rb_obstacle_mask.gd`; gameplay tests are rewritten per 13.3.
- The six `@warning_ignore` lines in `src/main.gd` are in code that is rewritten; none may return. Amended 2026-12-28 (the owner's word of 2026-12-28, "fix"; the liquids ledger's ruling R482): the file was not rewritten, and the six lines are removed. Each stood on an integer division, whose warning is off for the whole project since the exact arithmetic design's D5, so each suppressed nothing; `guard_integer_division_off_no_warning_ignore` now walks every script under `src`, `tests` and `tools`, so none may return there or anywhere.

Amended 2026-12-27 (the liquids design `2026-11-02-liquids-design.md`, section 12, with its amendment of this date; the liquids plan, Tasks 4 and 18, `d777a90` and `f3f5030`): the float liquid solver (`src/simulation/particle_fluid_solver.gd`), its `pflip_*.glsl` shaders, `liquid_readback.gd`, `tests/integration/test_rb_obstacle_mask.gd` and `tests/pflip_test.tscn` are replaced in the cell world by the liquids design's solver, which uses none of them; they stay in the tree with the legacy scene (`src/main.tscn`) and are removed with it. `fluid_wall_zero.glsl` is no part of the liquid solver: it stays with the legacy files, and the integer solver's wall zero is its own stage, `liq_wall_zero.glsl` (the liquids design's 6.1, stage 4). The liquid solver kept and changed in the paragraph below is the legacy scene's.

Kept and changed: the liquid solver and its shaders, `liquid_readback.gd`, `rigid_body_mgr.gd` (becomes `cell_body_manager.gd`), `receptacle.gd` (becomes `vessel.gd` plus scene wiring), `src/interaction/`, `src/debug/`, `src/substance/`, `data/substances/`, `main.gd` and `main.tscn`.

`CLAUDE.md` is updated: the architecture section describes the cell world, the solver and bodies meeting each tick; the fields convention is removed; the grid constants and the "no situation-specific rules" principle are stated.

## 16. Constants summary

Integer quanta since 2026-10-27 (`FRAC_ONE` = 2^20, `POS_ONE` = 2^16, `TEMP_ONE` = 2^16, `TICK_HZ` = 10); a rate per second is a divisor or a shift in the law, never a float.

| name | value | section |
|---|---|---|
| `FALL_SUBSTEPS` | 3 per tick (30 cells/s over `TICK_HZ`) | 6.1 |
| `LIQ_MIN_Q` | `FRAC_ONE / 8` = 131_072 | 6.1 |
| `POWDER_SOLID_Q`, `BODY_SOLID_Q` | `FRAC_ONE / 2` | 6.1, 8.3 |
| `EROSION_K`, `EROSION_RATE` | 8, 0.5 (plan 2, as integer rationals then) | 6.3 |
| `REST_SPEED` | 1 cell/s (plan 2) | 6.3 |
| `R_MIN_Q` | `FRAC_ONE / 20` = 52_428 (floor) | 6.1, 6.5 |
| `RISE_SUBSTEPS` | 10 per tick (100 cells/s over `TICK_HZ`) | 6.5 |
| `PORE_SHIFT` | 2 (a quarter of the equalising transfer per tick: 2.5 per second over `TICK_HZ`) | 6.5 |
| `EQUALISE_SHIFT` | 2, the link clamp, implied by `PORE_SHIFT` | 6.5 |
| `PRESSURE_EPS_Q` | 5242 (floor of 0.005 `FRAC_ONE`) | 6.5, the link floor and pooling's trigger band |
| `LIFT_EPS_Q` | = `PRESSURE_EPS_Q` | 6.5, the lift floor |
| `DIFF_DIVISOR` | 50 (0.2 per second over `TICK_HZ`) | 6.5 |
| `T_AMBIENT_Q` | 293 `TEMP_ONE` = 19_202_048, absolute | 6.5, 7 |
| `FINE_SHIFT` | 30, the fine thermal-mass scale of energy transport | 7.1 |
| `substeps` (heat pass) | 1 | 7.2 |
| `burner_temperature_q` | 800 `TEMP_ONE` (dial) | 7.3 |
| `BOUNDARY_DIVISOR` | 10 (1.0 per second over `TICK_HZ`) | 7.3 |
| `FREEZE_SPEED`, `FREEZE_FRAMES` | 0.5 cells/s, 3 (the body design, in `POS_ONE` then) | 8.5 |
| `CELL_MIN` | 0.05 (the body design) | 8.6 |
| `RENDER_SOLID_Q`, `PARTIAL_BELOW_Q` | `FRAC_ONE / 4`, 3 `FRAC_ONE / 4` | 11.1 |

Removed with the float world: `TICK_DT`, `FALL_SPEED`, `LIQ_MIN`, `R_MIN`, `RISE_SPEED`, `PORE_RATE`, `EQUALISE_FRACTION`, `PRESSURE_EPS`, `DIFF_RATE`, `MOVE_EPS`, `AMOUNT_EPS`, `T_AMBIENT` 20, `T_ZERO`, `HEAT_EPS`, `TEMP_MARK_EPS`, `M_MIN`, `HEAT_SUBSTEPS`, `BURNER_POWER`, `BOUNDARY_RATE`.

All are initial values to be tuned; none changes the rules.
