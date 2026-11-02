# Liquids: integer particles on the GPU and the bridge to the cell world

Date: 2026-11-02. Status: draft for the builder check; the user approved the experience, the acceptance set and the mixing physics in the brainstorm of 2026-11-02 and left every technical call to the author. Binding above this document: the exact arithmetic design (`2026-10-20-exact-arithmetic-design.md`, "exact" below), whose section 9.2 this document fills in, and the coarse-grid core design (`2026-10-11-coarse-grid-core-design.md`, "core" below), whose bridge sections it implements and amends (section 12). The recon behind it is `doc/notes/2026-11-02-liquids-brainstorm-prep.md` ("prep" below), which carries the file and line pointers into the float solver.

## 1. Intent

Water and the other liquids are the game's main medium: the player pours them, they slosh, settle, layer, carry heat, wash sand, float wood and later tip out of improvised bowls. The float PIC/FLIP solver of the legacy scene does the motion well but cannot replay: its arithmetic drifts across machines and it reads the frame clock. This design rewrites it as the exact design demands, integers on the GPU with a GDScript twin, and builds the bridge through which liquids become ordinary cell contents at every tick, so heat, chemistry, powder and gas see them and the books close to the quantum.

What the user described, in their words made precise:

- A spigot the player aims pours a stream through the air. The stream breaks up with distance: droplets near the end of the arc, not a solid bar.
- Where the stream lands it shoves sand aside and keeps the pool sloshing with waves while it runs. Once it stops, the pool calms over a few seconds and ends flat.
- Water carries momentum; that is what makes it feel like water. Later, floating bodies bob with the waves and the currents under them until the pool is calm (the coupling design).
- Liquids are a family with their own density and viscosity: mercury sits under water, ripples briefly when water lands on it, and the stream loses its punch in the upper layer; a thick liquid sloshes slowly and settles fast.
- Water that touches a material reacts with it, so liquid in a cell is cell contents for chemistry.
- Liquids move smoothly every frame, unlike sand, which steps at the tick. The contrast reads as liquid against granular (user decision 2026-11-02).

## 2. Goals, non-goals, anti-goals

Goals:

- G1 Replay. The solver is a pure integer function of its state and the tick's inputs; the same scene replays to the same hash on any machine and driver (exact P1 to P8, G1).
- G2 Conservation across the bridge. Per-substance amount and energy change only by booked spawns, edits, handoffs and the sky; every scenario test asserts it with equality (exact G2, T2).
- G3 Momentum. A stream has punch, a pool sloshes and waves travel; damping is a law on data, not a side effect of the arithmetic.
- G4 Smooth motion. The liquid advances two solver steps per physics frame; the cell world reads it at tick boundaries.
- G5 Shader-native. The solver is integer GLSL from the first line with a GDScript twin that is the reference (exact S1 to S6, T8).
- G6 Budget on the M5 Max: the solver's per-frame cost on the main thread under 2 ms, the tick's readback and merge under 2 ms, with the cauldron half full of water (about 28 thousand particles); the perf probe prints a PASS or FAIL per gate.

Non-goals (each a later design or a ruled deferral):

- Surface tension, and bubble volume that depends on pressure or temperature (deferred by the user 2026-10-11).
- Thermal expansion and convection of liquids: a liquid's density is its data value at every temperature in this build.
- Dissolving limits, supersaturation, crystallising and the blending of miscible liquids: the chemistry design. Section 11 records what the user decided for it and what this design provides.
- Bodies in liquid, buoyancy on bodies, the four-by-four occupancy masks: the coupling design (exact 9.4). Walls and settled powder are whole-cell obstacles here.
- A pressure grid finer than the cell grid. The multiplier is named and pinned at 1.
- The replay recorder; the liquid state enters the save and the hash (section 8) and that is all.

Anti-goals, a failure even if it works:

- A float, `vec`, `double` or `float` constant anywhere in the solver's state or update path, GLSL included; a wall-time delta anywhere.
- A write whose value depends on thread order: a last-writer id, a racy slot claim, a "first N die" kill.
- Matter deleted by a kill mask or a dust threshold (exact R3); a tolerance in a test (exact T1).
- A situation-specific term that exists to hide a numerical fault, where a generic law would do (the "emergent, not rules" principle). Section 6.6 says which float-era terms are not carried and why.

## 3. Shape

Three pieces:

1. The solver (`src/liquids/liquid_solver.gd` and `src/shaders/liquids/*.glsl`): owns the particles and the MAC grid, runs on its own `RenderingDevice`, advances in substeps, and exposes a readback at the tick and a liquid layer texture per frame.
2. The twin (`src/liquids/twin/`): one GDScript class per stage, the same names and the same chains as the GLSL, run headless on small grids by the unit suite; the reference the GPU must match bit for bit (exact S6, T8).
3. The bridge (`src/cells/liquid_bridge.gd` and `src/cells/handoff_pass.gd`): at the tick boundary it merges the solver's cells into the cell world, applies the cell world's edits and spawns to the solver, and books every transfer.

Timing. The physics frame runs at 60 Hz; the cell tick every sixth physics frame (`CellsSandbox.TICK_FRAMES` 6). Each physics frame dispatches two solver substeps; a tick holds `SUBSTEPS_PER_TICK` = 12 substeps. The substep is the law's time unit: a rate per second divides by `TICK_HZ * SUBSTEPS_PER_TICK` = 120, as an integer rational (exact R4), never a float delta. The number of physics frames per tick is fixed, so a dropped render frame changes nothing: Godot's physics catch-up runs the same substeps in the same order. The legacy scene's accumulator and `MAX_SUBSTEPS` do not exist here (prep 1.1).

The tick boundary is the only point where the solver's state is read, written, hashed or saved. Its order on the main thread, after the cell world's own passes of the previous tick have run and queued their edits:

1. Apply: the queued edits and spawns of the tick just ended are dispatched to the solver (section 7.3). After this dispatch the solver's buffers are the tick's end state; a hash or save reads them back now, when asked (section 8).
2. Readback: the merge, the velocity field, the escaped sums and the edit confirmations of the substeps just run are read back (section 7.2).
3. Build: the cell world drops its liquid-owned portions and takes the merge's slots, credits the escaped gas to the atmosphere and the confirmed removals to their takers (section 7.4).
4. The cell world's tick runs (heat, powder, gas, later chemistry, the handoffs of section 7.5), and queues the next edits and spawns.

Then six physics frames of two substeps each, and the boundary again. Step 1 of the boundary belongs to the tick that ended; steps 2 to 4 open the next. The state hash of a tick (section 8) is taken after step 4 of that tick's boundary processing and step 1 of the next, which is one point in time: the cell world after its passes, the solver after their edits.

## 4. Numbers

Scales are the exact design's (4.1): `FRAC_ONE` = 2^20 for amounts, `ENERGY_ONE` = 2^14 for energy, `POS_ONE` = 2^16 for positions and velocities, `TICK_HZ` 10. Two scales are new and named here: `PRESS_ONE`, the pressure quantum, and `WEIGHT_ONE`, the bilinear weight quantum. Their values are the builder's, derived on paper under the bounds below and pinned by range tests (exact T3, 4.4); the design fixes what they must satisfy.

Per-particle state, int32 each, 16 words (64 bytes; amends core 9.1's 48 bytes):

| field | scale | range |
|---|---|---|
| `pos_x`, `pos_y` | `POS_ONE` | inside the grid: 0 to `width * POS_ONE` |
| `vel_x`, `vel_y` | `POS_ONE` per tick, signed | at most `VEL_CAP_Q` = 10 cells per tick (655_360) in each axis |
| `substance` | id | 1 to 255 |
| `kind` | `KIND_LIQUID`, `KIND_GAS`, `KIND_SEDIMENT` (core 4.3) | |
| `amount` | `FRAC_ONE` | 1 to `FRAC_ONE`; 0 is dead and compacted away |
| `energy` | `ENERGY_ONE` | at most the per-cell ceiling of exact 4.4 (a particle never holds more than a cell) |
| `solute_a`, `solute_amt_a`, `solute_b`, `solute_amt_b` | id, `FRAC_ONE` | two dissolved slots (core 9.1) |
| four words reserved | | zero; the hash covers them |

Per-cell grid state: `u` faces `(w + 1) * h`, `v` faces `w * (h + 1)`, each a velocity in `POS_ONE` per tick (int32); `p` per cell in `PRESS_ONE`; `type` per cell (`WALL`, `FLUID`, `AIR`); `fill` per cell (`FRAC_ONE`, the summed liquid and sediment amount); `mass` per cell (`FRAC_ONE` scale, Σ amount × density_q >> 20); `rho` per cell (`FRAC_ONE`, mass over fill). The pressure grid persists between substeps and between ticks: it is state, in the save and the hash, and the next solve starts from it (section 6.3).

Bounds the builder's scales must meet, each with a range test:

- B1 Every stored value fits int32; every intermediate is one `umulExtended` or `imulExtended` product or a 64-by-32 division (exact 3.2, S3). The twin asserts the int32 fit at every store, since GDScript's 64 bits would hide a wrap the GPU suffers.
- B2 A bilinear weight is the exact product of two `POS_ONE` fractions scaled to `WEIGHT_ONE` (exact 9.2), floor once; `WEIGHT_ONE` is small enough that `vel * weight` fits one product.
- B3 A face accumulator sums `vel * weight` over every particle touching the face. With 8 particles per cell as the target and up to 4 cells per face, the bound is the cap times the weight sum times the particle count; where that reaches 2^31 the accumulator is two words, a low word and a carry word, each updated by an integer atomic add with the carry taken from the returned old value (order-free, exact S4). The same for the per-cell amount, mass and energy sums of the merge where the per-cell energy ceiling reaches 2^31.
- B4 Pressure: hydrostatic pressure at the bottom of a full cauldron of mercury (density 13_546_000 ppm over 72 rows at gravity 60 cells per second squared) fits with headroom for a splash of four times that; a Jacobi term `p * inv_rho` with `inv_rho` up to the steam figure (about 1667 `FRAC_ONE`, exact 4.3 data bounds) goes through the 64-by-32 division.
- B5 Signed quantities (velocities, gradients, the FLIP delta) divide by orienting first: the magnitude is divided, the sign restored, so a mirrored scene mirrors exactly (exact D1). A shift on a negative value is never used.
- B6 The 64-by-32 division routine (exact 11) is one shared GLSL function and one twin function with the same name, tested against `FixedMath.mul_div` on an edge-case set added to `tests/perf/exact_arith` (prep risk 5), before any stage uses it.

Rate constants, as integer rationals (exact R4): gravity `GRAVITY_Q` = 60 cells per second squared, applied per substep as `(60 * POS_ONE) / (TICK_HZ * TICK_HZ * SUBSTEPS_PER_TICK)` worked once into a quantum count in the code comment; the speed cap `VEL_CAP_Q`; the viscosity scale; the density correction stiffness; the spigot spread. Every float-era threshold (prep 2.3) is decided against a rule in section 6 or dropped.

## 5. Particles

A particle is a parcel of one substance of one kind with an amount, an energy and up to two solutes. Eight per cell is the solver's target density, not an amount unit (user decision 2026-11-02; amends core 4.3): water spawns at `FRAC_ONE / 8` per particle, chemistry may shrink any particle to any amount, a cell's liquid amount is the exact sum of its particles' amounts, and conservation is a plain sum. Density correction (section 6.3) targets `fill` = `FRAC_ONE`, not a count.

Merging and splitting keep the density near the target without creating or deleting matter: at the tick boundary, a cell whose particle count exceeds `MERGE_ABOVE` = 16 merges its two lowest-index particles of the same substance, kind and solute set into one (amounts and energies summed, positions and velocities the amount-weighted mean, floors, the remainder of the position to the lower index); a cell under `SPLIT_BELOW` = 4 with a particle above `FRAC_ONE / 8` splits it in two halves (the odd quantum to the lower index) at the same position offset by `SPLIT_OFFSET_Q` = `POS_ONE / 8` on the axis the hash chooses (P2). Both run on the CPU side of the boundary over the readback's cell lists in cell order and particle-index order, so they are defined (P3). The builder may move them to the GPU with an order-free formulation; the twin stays the reference.

Compaction. A particle whose amount reaches 0 (consumed, converted, merged away) is dead. Dead slots are compacted at the tick boundary by a prefix sum over the alive flags in index order, which is deterministic; indices are stable within a tick. The CPU knows the live count from the readback.

Kinds. `KIND_LIQUID` takes room and carries solutes. `KIND_GAS` is a bubble: it takes room (core 4.3), rises by the projection (section 6.6), and converts to atmosphere gas at the free surface (section 7.5). `KIND_SEDIMENT` is powder in the liquid (core 6.3): it takes room, sinks by the projection, carries no solutes, and hands back to the powder pass at rest (section 7.5).

## 6. The solver

### 6.1 Substep order

One substep, every stage a compute dispatch over work units that share no writes (exact S1; the units are particles for the particle stages, cells or faces for the grid stages):

1. clear the grid accumulators;
2. particle-to-grid: each particle adds `vel * weight` and `weight` to its four u-faces and four v-faces, and its amount, mass and energy to its cell, by integer atomic adds (section 4, B3);
3. normalise: face velocity = Σ(vel × weight) / Σweight, floor by orientation (B5), 0 where Σweight is 0; `fill`, `mass`, `rho` per cell; the cell type: `WALL` from the obstacle mask, `FLUID` where `fill >= FLUID_FILL_Q` = `FRAC_ONE / 2`, else `AIR`;
4. zero the faces with no fluid side (`fluid_wall_zero` as today);
5. save the face velocities for the FLIP delta;
6. gravity on the grid: every v-face with a fluid side gets the per-substep gravity quantum;
7. divergence per fluid cell, plus the density correction: a fluid cell with `fill` above `FRAC_ONE` adds `(fill - FRAC_ONE) * DENSITY_STIFFNESS_Q >> 20` to its divergence, a law that pushes crowded cells apart (the float solver's 500 becomes a quantum rational);
8. pressure: `JACOBI_ITERATIONS` iterations of the variable-density Jacobi relaxation (section 6.3), ping-pong between two buffers, starting from the previous substep's pressure;
9. gradient: each face with a fluid side subtracts `(p_here - p_there) * inv_rho_face` scaled to velocity, floor by orientation;
10. extrapolate twice: a face with no fluid side takes the mean of its valid neighbour faces (floor by orientation);
11. viscosity: each face adds `visc_face * Laplacian`, `visc_face` the amount-weighted mean of the two cells' substance viscosities from `viscosity_q` (section 6.5);
12. zero the wall faces again;
13. grid-to-particle: each particle samples the new and the saved face velocities bilinearly and sets `vel = vel + delta * FLIP_NUM / FLIP_DEN + (pic - vel) * (FLIP_DEN - FLIP_NUM) / FLIP_DEN` with the blend `FLIP_NUM / FLIP_DEN` = 19 / 20 (the float's 0.95; a numerical constant, the same for every liquid), then the rest rule of section 6.4 and the cap;
14. advect: each particle moves by its velocity over the substep (`vel / SUBSTEPS_PER_TICK`, the remainder kept in a per-particle carry in `POS_ONE` as the powder and gas passes keep theirs), the wall test on x then y against the obstacle mask, a blocked axis clamped to the cell edge and its velocity component zeroed; a particle inside a wall after a mask change is pushed to the nearest open 4-neighbour in a fixed search order;
15. the free-surface conversion of gas particles (section 7.5) and the changed flag (section 6.4).

Gravity is on the grid (stage 6), not on the particles, so a resting pool's projection sees it and cancels it in the same solve. This is the standard form and the one that makes a fixed point reachable.

### 6.2 Particle-to-grid and the free surface

Bilinear weights from the particle's position within the staggered cell of each face, each weight an exact product of two `POS_ONE` fractions floored to `WEIGHT_ONE` (B2). Particles in `AIR` cells still contribute, so a droplet in flight has a velocity to sample; the extrapolation passes give the surface particles a field. A particle in an `AIR` cell keeps its own velocity through stage 13 (the float's skip) and falls under gravity applied directly to it in stage 14, the same quantum as stage 6, so free flight and the pool share one gravity.

### 6.3 The pressure solve

The variable-density Jacobi of the float solver (prep 1.2, stage 11) in integers: per fluid cell, `p_new = (Σ_n w_n * p_n - div * PRESS_SCALE) / Σ_n w_n` over the four neighbours, `w_n = (inv_rho_c + inv_rho_n) / 2` for a fluid neighbour, a wall neighbour skipped, an air neighbour contributing `p = 0` with the cell's own `inv_rho`; `inv_rho` = `FRAC_ONE * FRAC_ONE / rho` floored once per cell per substep; the products through `umulExtended` and the division through the 64-by-32 routine (B4). `JACOBI_ITERATIONS` is fixed (exact S2); its value is the builder's after the probe of section 10, 40 being the float solver's and the starting point.

The solve starts from the pressure the previous substep left, so a pool at rest converges across substeps to its hydrostatic solution. A Jacobi write is kept only when the new value differs from the current by more than `P_SETTLE_Q` = 1 quantum; a converged solve therefore reproduces itself exactly and is a fixed point (section 6.4). This is a stopping rule for the iteration, a numerical law stated as one, not a dust threshold on matter.

### 6.4 Rest and sleeping (exact P5)

The solver skips substeps that would change nothing. After each substep a changed flag (one int, set by integer atomic OR from any thread that stored a value different from the one it read) says whether any particle or grid value changed. When the flag is clear at the end of a substep and no edit or spawn has arrived since, the following substeps are skipped until the next boundary that applies an edit or spawn, or whose obstacle mask changed. The skip is exact by construction: a substep is a pure function of the state, and a state the substep mapped to itself is mapped to itself again.

Fixed points must be reachable. Two laws make them so:

- The rest rule: after the grid-to-particle update, a particle whose speed in each axis is below `REST_SPEED_Q` (a quantum count, the builder's after the probe, of the order of a hundredth of a cell per tick) in a `FLUID` cell has its velocity set to 0. This is a damping law on momentum, stated as one; it deletes no matter. The powder pass's rest rule and `LIFT_EPS_Q` are its precedents (exact R5).
- The pressure stopping rule of section 6.3.

With both, a resting pool reaches a state where gravity and the pressure gradient cancel to within the rest rule, velocities are 0, positions do not move and the pressure reproduces itself: the flag stays clear and the solver costs nothing until something touches it. The acceptance scenario of section 9 pins this; if the probe of section 10 finds no reachable fixed point at a reasonable `REST_SPEED_Q`, the fallback is that liquids never sleep (core 6.7 as written) and the scenario is dropped, which the user must be told.

### 6.5 Viscosity and settling

Each liquid carries `viscosity_ppm` in its data (converted to `viscosity_q` by `CellProps.add_ppm`, a new column). It is the one knob for how a liquid damps: stage 11 diffuses face velocity by it. The FLIP blend is a fixed numerical constant and not data. The authored values are tuned by eye, not taken from a table: water's so that a cauldron sloshing from a stream calms in a few seconds after the spigot stops, mercury's so that a stream landing on it raises a brief ripple that dies at once, honey's so that it barely sloshes (the user's descriptions of 2026-11-02). The viscosity data of the legacy float solver is not reused.

### 6.6 What the float solver had and this one does not

Buoyancy comes from the projection: a parcel lighter than its surroundings rises and a heavier one sinks because the variable-density solve puts a pressure gradient across the density difference. The float solver added an Archimedes `RISE` term with a 3-of-4 cardinal rule and a −3 g clamp, an Atwood `SINK` boost added in April to break a meta-stable equilibrium, and a drag that switched on by density and speed (prep 2.7 item 12). None is carried. The plan's first probe (section 10) runs steam up through water and mercury down through water on the twin with the projection alone; if the integer projection fails to sort them within the scenario's window, the fallback is the generic Archimedes law `g * (1 - rho_ambient / rho_self)` on the particle, which is physics and not a patch, added as a single stage with a range row, and the design is amended to say so.

Also not carried: the thermal factor on density (non-goal), the `MIN_DENSITY` floor (the spike found floors hurt), the 1e-6 weight test (an integer Σweight is 0 or not), `SAFE_MARGIN` (an integer clamp to the cell edge is exact), the kill mask (matter is never deleted; particles leave by conversion, handoff or consumption with the books kept).

### 6.7 The spigot and the stream

The spigot is the sandbox's water tool and a tick input event: `{tick, type: "spigot", x_q, y_q, vel_x_q, vel_y_q, substance, rate_q, on}` with the nozzle position in `POS_ONE`, the aim as a velocity in `POS_ONE` per tick, and `rate_q` the amount per tick in `FRAC_ONE`. While on, the solver spawns `rate_q / SUBSTEPS_PER_TICK` per substep (the remainder carried to the next substep, R1) as particles of `FRAC_ONE / 8` each plus one smaller remainder particle when the amount does not divide, at the nozzle, with the aim velocity perturbed per particle by `FixedMath.hash32(run_seed, tick, substep, index)` into a cone of `SPIGOT_SPREAD_Q` (a `FRAC_ONE` fraction of the speed, perpendicular to the aim). The perturbation is applied at the nozzle and grows into a spread with distance by free flight alone, which is what makes the stream fuzzier away from the spigot without a distance rule. Spawned water arrives at `ambient_energy_of` (exact R2, the paint law). The sandbox aims the spigot with the mouse and toggles it with a key; the sampling happens per physics frame into the pending event as the paint does, and the tick sees one event.

### 6.8 Obstacles

The obstacle mask per cell is the vessel's wall mask plus every cell whose settled powder is at or above `POWDER_SOLID_Q` (core 6.1, 6.6), uploaded at the boundary when it changed; a change sets the changed flag so a sleeping solver wakes (section 6.4). Bodies add to it when the coupling design lands, with the sixteenths of exact 9.4 replacing the whole-cell test in stage 14; the golden hashes change then and are re-pinned.

## 7. The bridge

### 7.1 What crosses, in both directions

Down (solver to cell world, once per tick): the merge, the velocity field, the escaped sums, the edit confirmations. Up (cell world to solver, once per tick): the obstacle mask when changed, the edits, the spawns, the spigot state.

### 7.2 The readback

- The merge: per cell up to `MERGE_SLOTS` = 4 slots keyed by (substance, kind), each with the amount sum, the energy sum, the particle count and the solute sums (two ids with amounts). Built order-free: a GPU scratch indexed by (cell, substance id) accumulates by integer atomic adds, and a per-cell pass compacts the scratch in substance-id order into the slots; a fifth substance in a cell is an error logged by the build step with nothing dropped (the cell keeps the scratch's figure as a fifth slot in the readback's overflow list and the build step raises `MERGE_SLOTS` at the next commit; core 4.3's seventh-portion rule).
- The velocity field: per cell the mean of its four face velocities, `POS_ONE` per tick, for erosion (core 6.3) and the inspector.
- The escaped sums: per cell per gas substance, the amount and energy of gas particles converted at the free surface during the tick's substeps (section 7.5).
- The confirmations: per edit of the previous tick that removed matter, the amount and energy actually removed (section 7.3).

The readback is one `buffer_get_data` per buffer after one sync; its cost is a gate of G6 and a probe of section 10.

### 7.3 Edits and spawns

Edits are per cell, applied by one dispatch at the boundary (section 3, step 1) over the cell's particles, each particle computing its own share from the cell's totals so the dispatch is order-free:

- `remove(cell, substance, kind, up_to_amount)`: each matching particle gives `floor(amount * up_to / total)`; the remainder stays with the lowest-index matching particle (R1); the amount and energy removed are reported in the next readback as a confirmation, and only then credited to the taker (confirm-then-credit; the matter is in flight for one tick and the books close exactly). Takers: the powder pass for sediment at rest, chemistry for consumption, the chemistry design for blending and precipitation.
- `set_energy(cell, energy)`: the cell's liquid energy after heat and chemistry, partitioned among its particles by fine thermal mass (R2), the remainder to the lowest-index particle; the delta from the merge's sum is booked by the heat ledger as the bridge's energy transfer.
- `scale_solute(cell, substance, num, den)` and `add_solute(cell, solvent, substance, amount)`: the chemistry design's, defined here so the struct has room.

Spawns: a sorted list of `{cell or position, substance, kind, amount, energy, vel}` from the powder pass's sediment requests and the gas pass's trapped-gas requests (built today, `CellWorld.sort_spawn_requests`), from paint and from the spigot; appended at the boundary after compaction, indices assigned by position in the sorted list. The core design's "edits apply one tick later" (10.2) is amended: edits apply at the boundary that ends the tick which queued them, before the next substeps; absolute transfers are confirmed before being credited.

### 7.4 The build step and the merged cell

At the boundary the cell world drops every `OWNER_LIQUID` portion and adds the merge's slots as `OWNER_LIQUID` portions with their amounts and energies (core 10.2 step 1), compacts, and credits the escaped sums to the atmosphere gas of their cells with their energy and the confirmed removals to their takers. From then until the next boundary the liquid is cell contents: the heat pass conducts with its thermal mass, the gas pass sees it as room taken, the powder pass hands grains that enter a liquid cell to the solver as sediment spawns (core 6.1), chemistry will react with it. The energy the cell world changes on a liquid portion comes back through `set_energy`.

Conservation at every boundary: Σ cell world + Σ solver particles + in-flight removals = Σ spawns − Σ sky, per substance and for energy. The ledger (`GasLedger` today, extended to a bridge ledger) books spawns in, escaped and confirmed amounts across, and the sky out, and the T2 tests assert the identity after every tick of every scenario.

### 7.5 Handoffs

- Free surface, bubbles (core 6.5.6, gas design rule 9): a gas particle that is in an `AIR` cell at the end of stage 14 is converted on the GPU in stage 15: its amount and energy go to the cell's escaped sums by atomic add and it dies. The conversion happens where and when the particle is, so no bubble is removed from a cell it has left. The one-substep overshoot above the surface (the bubble is in the air cell) is what a burst looks like.
- Sediment rest (core 6.3): the handoff pass, at the tick, finds cells with sediment over an obstacle cell whose velocity readback is under `REST_SPEED_Q * 8` (one tenth of a cell per tick) and queues `remove(cell, substance, KIND_SEDIMENT, all)`; the confirmed amount joins the powder the next tick.
- Erosion (core 6.3): the powder pass reads the velocity readback: a settled surface cell beside a liquid cell whose speed exceeds `v_crit = EROSION_K * isqrt(rho_p / rho_l - 1)` (integer rationals, `FixedMath.isqrt`) erodes at `EROSION_RATE` into a sediment spawn request. Built as the core design states it, with the readback this design provides.
- Powder entering liquid (core 6.1): the powder pass's sediment requests, as built, now have a taker.
- Overfill (core 6.4): gas yields first, then liquid: the solver's density correction pushes particles out of crowded cells, so a cell whose room sum exceeds one for a tick recovers by the projection.

### 7.6 Rendering

A GPU pass writes the liquid layer texture per physics frame: RGBA8 per cell, the dominant liquid substance, a full or partial flag at `fill` against `RENDER_SOLID_Q` and `PARTIAL_BELOW_Q` as the cell renderer does for powder, the dominant gas or sediment in the blue channel. For the first build the texture crosses the CPU (27 KB, about 0.17 ms by the exactness probe's measure) into the renderer's `_liquid_tex`; moving the solver to the main `RenderingDevice` for `Texture2DRD` is a later change that does not touch the laws. The inspector shows the merged slots with owner `liquid`, the cell velocity, and the particle count.

## 8. Reproducibility, save, hash

- P1: no wall time; the spigot, paint and obstacle changes are tick-stamped inputs; the substep count per tick is fixed.
- P2: the spigot's spread and the split axis come from `FixedMath.hash32`; nothing else draws.
- P3: particle sums are integer atomic adds; the merge compacts in substance-id order; remainders go to the lowest-index particle, found by an integer atomic min per (cell, substance); compaction is a prefix sum in index order; spawns are appended in sorted order.
- P4: the boundary runs on the main thread; the GPU work between boundaries is a fixed sequence.
- P5: section 6.4; the tests run every scenario with the skip on and off and compare hashes, with a vacuity guard that the skip fired while something still moved elsewhere.
- P6: the save is the cell world's save plus the particle buffer, the pressure grid, the live count, the substep carries, the pending edit confirmations and the spigot state, all integers; a save and load mid-run does not change the hash.
- P7: `state_hash` extends the cell world's: after its arrays, the particle buffer in index order field by field, then `p`, then the pending confirmations in edit order, folded by `FixedMath.fnv1a64`. Computed from a readback only when asked (determinism tests, saves, the probe), never per tick.
- P8: the `RenderingDevice` is the port target, not a float helper; the GLSL is integer only and the static guard's shader walk (exact T5) activates with the first solver shader: `float`, `vec`, `double`, `uniform float` fail the suite outside the display shaders, which are allowlisted by name.

## 9. Testing

As the exact design's section 7, with these specifics:

- T1 equalities; the twin's law tests derive their quanta by hand in the comment, one stage at a time on grids of a few cells (a 4x4 pool, a 1x8 column, one particle on one face).
- T2 ledgers: the bridge identity of section 7.4 after every tick of every scenario, per substance and for energy.
- T3 range rows for position, velocity, pressure, the face accumulators, the merge sums and energy per particle (the rows exact 4.4 left to this design), each with a test driving the bound.
- T4 determinism: each scenario twice; with the skip on and off; a save and load mid-run; committed golden hashes for the twin's small full-pipeline scene (about 16x12 cells, 200 particles, 20 ticks) and, windowed, for the 96x72 scenarios.
- T5 the static guard's shader walk.
- T6 the 18 rows of `tests/COVERAGE.md` marked "deferred (plan 2)" that belong here (prep 1.6 lists them by line) and every rule of this document, in the coverage matrix.
- T7 probes: the perf probe for G6; the exactness probe gains the 64-by-32 division cases and the readback-size cases of section 10.
- T8 parity: the twin and the GPU hash-identical at every tick boundary over the golden scenarios, windowed, run by hand on a new machine or Godot version like `gpu_integer.gd`; a debugging switch reads back and compares every buffer after every substep.

Where tests run: the twin's tests in `tests/unit` headless, in the suite; the GPU tests in `tests/integration`, windowed, skipped headless with a printed SKIP line that the runner counts and reports, never a silent pass.

Acceptance scenarios (user-approved set, 2026-11-02), each a replayed scene with a committed hash and the books closed to the quantum, each as an integer fact rather than a look:

1. The spigot fills the empty cauldron for 30 ticks and stops; within 50 more ticks every particle velocity is 0, the solver is asleep, and the top liquid row is flat (the count of `FLUID` cells in it equals the vessel's width at that row).
2. Water poured onto mercury: after settling, every mercury particle is below every water particle in its column, the interface is one row, and the solver sleeps.
3. A sealed pool at rest: from a filled, calm start the hash repeats from the first tick and the solver dispatches nothing (the skip counter equals the substep count).
4. A steam bubble released at the bottom reaches the surface and joins the atmosphere: the atmosphere's steam gains the bubble's amount and energy, the solver holds no gas particle, the books close.
5. The stream washes grains off the edge of a sand pile: the pile's edge cell loses powder, sediment particles exist downstream, and after the stream stops they rest and return to powder with the amounts conserved.

Scenarios 1 to 3 run on the twin at a reduced size in the unit suite and at 96x72 windowed; 4 and 5 need the cell world and run at 96x72 windowed, with a small twin version where the laws allow.

## 10. Risks and probes

The plan's first tasks are probes; each has a fallback written here so the plan does not stall:

1. The integer variable-density solve at the steam-to-mercury contrast: overflow, bias or a stalled solve shows as creeping pools or bubbles that stop. Probe: the twin's Jacobi and gradient on a 16x16 water column with one gas cell and one mercury cell, 40 iterations, against a float64 reference, printing the residual divergence, max |p| and the drift over 100 substeps; derive `PRESS_ONE` and the pressure bound on paper first. Fallback: a higher `JACOBI_ITERATIONS`, then the Archimedes stage of section 6.6.
2. Reachable rest: the same column, from a calm start, counting substeps until the changed flag clears at candidate `REST_SPEED_Q` values. Fallback: liquids never sleep (section 6.4).
3. Readback cost: `buffer_get_data` at 256 KB, 1 MB and 4 MB on this machine, added to the exactness probe. Fallback: fewer merge fields per tick, the particle buffer never read per tick.
4. The 64-by-32 division's edge cases: B6, before any stage uses it.
5. Accumulator wrap: the scale budget on paper, then a range test driving 32 particles at the cap into one face.
6. Idle cost of a pool in the cell world's passes: a probe painting liquid portions into rows 40 to 70 and timing 100 ticks with those chunks marked changed; the gate is G6's budget. Fallback: the passes skip liquid-only chunks whose merge did not change, exact because the merge is the only writer.
7. Order dependence: once a pipeline exists, every golden scenario on Metal and under `--rendering-driver vulkan` with equal hashes, the exactness probe's method.

## 11. Decisions recorded for other designs

- Mixing (user decision 2026-11-02, "3 plus 4"): every liquid carries Hansen's three solubility parameters in its data (dispersion, polar, hydrogen bonding, in thousandths of MPa^½), every metal its metallic radius in picometres; two liquids blend when their Hansen distance squared, `4 (dD1 - dD2)^2 + (dP1 - dP2)^2 + (dH1 - dH2)^2`, is under a radius squared that grows with temperature, and two metals when their radii are within 15 percent. The rule is generic and the data real; the chemistry design owns it, with dissolving limits, supersaturation (a cooled solution stays liquid until a seed exists; user decision 2026-11-02), heat of solution and crystallising onto neighbouring crystal cells. This design provides what it needs: solutes on particles, the merge's solute sums, `scale_solute` and `add_solute`, and `remove` for precipitation.
- Bodies in liquid: the velocity readback and the per-cell `fill` and `rho` are what the coupling design reads for buoyancy and drag; the obstacle mask takes the body cells.

## 12. Amendments to the designs of record

The plan's documents task writes these: core 3 (the solver runs two substeps per physics frame, the tick the boundary), 4.3 (amount per particle, eight the target density, `PARTICLES_PER_CELL` a density constant), 6.3 and 6.5.6 (as section 7.5), 9.1 (the 64-byte struct), 9.2 (the merge built order-free with an overflow list), 9.4 (`set_energy` in energy with the partition rule; confirm-then-credit), 10.2 (edit timing), 14 (`src/liquids/`, the twin, the shaders' directory), 15 (the float solver, its shaders, `liquid_readback.gd`, `test_rb_obstacle_mask.gd` and `pflip_test.tscn` are replaced by this design and removed with the legacy scene; `fluid_wall_zero.glsl` is rewritten in integers, not kept); exact 4.4 (the new range rows), 9.2 (status: this document), 11 (the 64-by-32 routine now specified by B6); gas design 9 (rule 9's handoff as section 7.5); `tests/COVERAGE.md` (the 18 rows and the new ones); `CLAUDE.md` (the solver's directory, the windowed integration command, the data columns).

## 13. Left to the builder

- `PRESS_ONE`, `WEIGHT_ONE`, the accumulator word split, the pressure bound: derived on paper under section 4 and pinned by range tests.
- `JACOBI_ITERATIONS` and `REST_SPEED_Q` after the probes of section 10.
- The 64-by-32 division routine and its edge-case set.
- The particle struct's word order, the buffer layouts, the workgroup sizes, the compute-list batching between boundaries.
- The twin's class structure, one class per stage, and the small golden scene.
- The spigot's sandbox controls, `SPIGOT_SPREAD_Q`, the default `rate_q`.
- The authored viscosity values (section 6.5) and the data conversion for the new columns (`viscosity_ppm`; the Hansen and radius columns are the chemistry design's).
- The integration runner's SKIP reporting.
