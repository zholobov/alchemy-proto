# Liquids: integer particles on the GPU and the bridge to the cell world

Date: 2026-11-02. Status: builder-checked 2026-11-02 (section 14), for the user's approval; the user approved the experience, the acceptance set, the mixing physics and the displacement of flooded air in the brainstorm of 2026-11-02 and left every other technical call to the author. Binding above this document: the exact arithmetic design (`2026-10-20-exact-arithmetic-design.md`, "exact" below), whose section 9.2 this document fills in, and the coarse-grid core design (`2026-10-11-coarse-grid-core-design.md`, "core" below), whose bridge sections it implements and amends (section 12). The recon behind it is `doc/notes/2026-11-02-liquids-brainstorm-prep.md` ("prep" below), which carries the file and line pointers into the float solver.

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

The tick boundary is the only point where the solver's state is read, written, hashed or saved. Its order on the main thread:

1. Readback: one sync, then the merge, the velocity field, the escaped sums, the spigot sums and the changed flag of the substeps just run are read back (section 7.2); skipped when the CPU knows the solver did nothing since the last readback (section 6.4).
2. Build: the displacement law runs over the cells the merge overfills, then the cell world drops its liquid-owned portions, takes the merge's slots and credits the escaped gas to the atmosphere (section 7.4).
3. The cell world's tick runs (heat, powder, gas, later chemistry, the handoffs of section 7.5) and queues its edits and spawn requests; its own books move when an edit or request is queued (section 7.3).
4. Apply: the edits, then compaction, then the spawns, then the obstacle mask when it changed and the spigot state are dispatched to the solver, before any substep runs, so every edit lands on exactly the particles the merge described (section 7.3). A hash or save reads the solver back now, when asked (section 8).

Then six physics frames of two substeps each, and the boundary again. Steps 1 and 2 close the substeps just run; steps 3 and 4 are the tick. The state hash of a tick (section 8) is taken after step 4, one point in time: the cell world after its passes, the solver after their edits and before any substep. Nothing moves between the readback and the apply, which is what lets every edit's effect on the books be known when it is queued, with no confirmation round trip (builder check, section 14).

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
| `carry_x`, `carry_y` | `POS_ONE` | the advection remainders of stage 14 (section 6.1), under `SUBSTEPS_PER_TICK` in magnitude |
| two words reserved | | zero; the hash covers them |

Per-cell grid state: `u` faces `(w + 1) * h`, `v` faces `w * (h + 1)`, each a velocity in `POS_ONE` per tick (int32); `p` per cell in `PRESS_ONE`; `type` per cell (`WALL`, `FLUID`, `AIR`); `fill_liquid` per cell (`FRAC_ONE`, the summed amount of the liquid and sediment particles) and `fill_all` (the same plus the gas particles: everything that takes room, core 4.3); `mass` per cell (`FRAC_ONE` scale, Σ amount × density_q >> 20 over every particle); `rho` per cell (`FRAC_ONE`, mass over `fill_all`, so a cell holding a bubble is lighter than its neighbours and the projection lifts the bubble, section 6.6). The two fills are the builder check's question 2 (section 14): density, the cell type and the density correction count every particle; the free-surface rule of section 7.5 counts the liquid alone, by the cell world's constant. The pressure grid persists between substeps and between ticks: it is state, in the save and the hash, and the next solve starts from it (section 6.3).

Bounds the builder's scales must meet, each with a range test:

- B1 Every stored value fits int32; every intermediate is one `umulExtended` or `imulExtended` product or a 64-by-32 division (exact 3.2, S3). The twin asserts the int32 fit at every store, since GDScript's 64 bits would hide a wrap the GPU suffers.
- B2 A bilinear weight is the exact product of two `POS_ONE` fractions scaled to `WEIGHT_ONE` (exact 9.2), floor once; `WEIGHT_ONE` is small enough that `vel * weight` fits one product.
- B3 A face accumulator sums `vel * weight` over every particle touching the face. With 8 particles per cell as the target and up to 4 cells per face, the bound is the cap times the weight sum times the particle count; where that reaches 2^31 the accumulator is two words, a low word and a carry word, each updated by an integer atomic add with the carry taken from the returned old value (order-free, exact S4). The same for the per-cell amount, mass and energy sums of the merge where the per-cell energy ceiling reaches 2^31.
- B4 Pressure: hydrostatic pressure at the bottom of a full cauldron of mercury (density 13_546_000 ppm over 72 rows at gravity 60 cells per second squared) fits with headroom for a splash of four times that; a Jacobi term `p * inv_rho` with `inv_rho` up to the steam figure (about 1667 `FRAC_ONE`, exact 4.3 data bounds) goes through the 64-by-32 division.
- B5 Signed quantities (velocities, gradients, the FLIP delta) divide by orienting first: the magnitude is divided, the sign restored, so a mirrored scene mirrors exactly (exact D1). A shift on a negative value is never used.
- B6 The 64-by-32 division routine (exact 11) is one shared GLSL function and one twin function with the same name, tested against `FixedMath.mul_div` on an edge-case set added to `tests/perf/exact_arith` (prep risk 5), before any stage uses it.

Rate constants, as integer rationals (exact R4): gravity `GRAVITY_Q` = 60 cells per second squared, applied per substep as `(60 * POS_ONE) / (TICK_HZ * TICK_HZ * SUBSTEPS_PER_TICK)` worked once into a quantum count in the code comment; the speed cap `VEL_CAP_Q`; the viscosity scale; the density correction stiffness; the spigot spread. Every float-era threshold (prep 2.3) is decided against a rule in section 6 or dropped.

## 5. Particles

A particle is a parcel of one substance of one kind with an amount, an energy and up to two solutes. Eight per cell is the solver's target density, not an amount unit (user decision 2026-11-02; amends core 4.3): water spawns at `FRAC_ONE / 8` per particle, chemistry may shrink any particle to any amount, a cell's liquid amount is the exact sum of its particles' amounts, and conservation is a plain sum. Density correction (section 6.3) targets `fill_all` = `FRAC_ONE`, not a count.

Merging and splitting keep the density near the target without creating or deleting matter: at the tick boundary, a cell whose particle count exceeds `MERGE_ABOVE` = 16 merges its two lowest-index particles of the same substance, kind and solute set into one (amounts and energies summed, positions and velocities the amount-weighted mean, floors, the remainder of the position to the lower index); a cell under `SPLIT_BELOW` = 4 with a particle above `FRAC_ONE / 8` splits it in two halves (the odd quantum to the lower index) at the same position offset by `SPLIT_OFFSET_Q` = `POS_ONE / 8` on the axis the hash chooses (P2). Both run on the CPU side of the boundary over the readback's cell lists in cell order and particle-index order, so they are defined (P3). The builder may move them to the GPU with an order-free formulation; the twin stays the reference.

Compaction. A particle whose amount reaches 0 (consumed, converted, merged away) is dead. Dead slots are compacted at the tick boundary by a prefix sum over the alive flags in index order, which is deterministic; indices are stable within a tick. The CPU knows the live count from the readback.

Kinds. `KIND_LIQUID` takes room and carries solutes. `KIND_GAS` is a bubble: it takes room (core 4.3), rises by the projection (section 6.6), and converts to atmosphere gas where the liquid is thin (section 7.5). `KIND_SEDIMENT` is powder in the liquid (core 6.3): it takes room, sinks by the projection, carries no solutes, and hands back to the powder pass at rest (section 7.5).

## 6. The solver

### 6.1 Substep order

One substep, every stage a compute dispatch over work units that share no writes (exact S1; the units are particles for the particle stages, cells or faces for the grid stages):

1. clear the grid accumulators;
2. particle-to-grid: each particle adds `vel * weight` and `weight` to its four u-faces and four v-faces, and its amount, mass and energy to its cell, by integer atomic adds (section 4, B3);
3. normalise: face velocity = Σ(vel × weight) / Σweight, floor by orientation (B5), 0 where Σweight is 0; `fill_liquid`, `fill_all`, `mass`, `rho` per cell (section 4) and, from the per-substance amount sums stage 2 also accumulates (`cell_sub_amount`, the scratch the merge scatter of 7.2 reads too), the cell's dominant substance (ruling R23, 2026-11-09: the largest sum, the lower id on a tie, 0 for an empty cell); the cell type: `WALL` from the obstacle mask, `FLUID` where `fill_all >= FLUID_FILL_Q` = `FRAC_ONE / 2`, else `AIR`;
4. zero the faces with no fluid side (`fluid_wall_zero` as today);
5. save the face velocities for the FLIP delta;
6. gravity on the grid: every v-face with a fluid side gets the per-substep gravity quantum;
7. divergence per fluid cell, plus the density correction: a fluid cell with `fill_all` above `FRAC_ONE` adds `(fill_all - FRAC_ONE) * DENSITY_STIFFNESS_Q >> 20` to its divergence, a law that pushes crowded cells apart (the float solver's 500 becomes a quantum rational);
8. pressure: `JACOBI_ITERATIONS` iterations of the variable-density Jacobi relaxation (section 6.3), ping-pong between two buffers, starting from the previous substep's pressure;
9. gradient: each face with a fluid side subtracts `(p_here - p_there) * inv_rho_face` scaled to velocity, floor by orientation;
10. extrapolate twice: a face with no fluid side takes the mean of its valid neighbour faces (floor by orientation);
11. viscosity: each face adds `visc_face * Laplacian`, `visc_face` the amount-weighted mean of the two cells' substance viscosities from `viscosity_q` (section 6.5);
12. zero the wall faces again;
13. grid-to-particle: each particle samples the new and the saved face velocities bilinearly and sets `vel = vel + delta * FLIP_NUM / FLIP_DEN + (pic - vel) * (FLIP_DEN - FLIP_NUM) / FLIP_DEN` with the blend `FLIP_NUM / FLIP_DEN` = 19 / 20 (the float's 0.95; a numerical constant, the same for every liquid), then the rest rule of section 6.4 and the cap;
   13b. buoyancy on the particle (added 2026-11-08 after probe 1, section 6.6): each particle in a `FLUID` cell adds `div_oriented_i64(GRAVITY_SUBSTEP_Q * (rho_self - rho_amb), max(rho_self, rho_amb))` to `vel_y`, `rho_self` its substance's `density_q` and `rho_amb` the `density_q` of its cell's dominant substance (stage 3: the largest summed amount, the lower id on a tie; ruling R23, 2026-11-09), then the cap, unless the layer it pushes toward supports it (ruling R22: the cell below a sinking particle or above a rising one is off the grid, an obstacle, or full and its dominant substance not lighter, or not heavier, than the particle), in which case nothing is stored; exactly 0 for every particle of its cell's majority, so a cell of one substance stores nothing;
14. advect: each particle moves by its velocity over the substep (`vel / SUBSTEPS_PER_TICK`, the remainder kept in the particle's `carry_x`, `carry_y` as the powder and gas passes keep theirs), the wall test on x then y against the obstacle mask, a blocked axis clamped to the cell edge and its velocity component zeroed; a particle inside a wall after a mask change is pushed to the nearest open 4-neighbour in a fixed search order;
15. the free-surface conversion of gas particles in cells whose `fill_liquid` is under `LIQ_MIN_Q` with no liquid in the open cell above (section 7.5, amended 2026-11-08) and the changed flag (section 6.4).

Gravity is on the grid (stage 6), not on the particles, so a resting pool's projection sees it and cancels it in the same solve. This is the standard form and the one that makes a fixed point reachable. The Archimedes term of stage 13b is on the particle because it is a force relative to the cell's mean density; it leaves that fixed point alone under the support rule of section 6.6: a cell of one liquid gets 0, and a mixed cell at rest, its particles pushing toward packed layers that do not yield, stores nothing.

### 6.2 Particle-to-grid and the free surface

Bilinear weights from the particle's position within the staggered cell of each face, each weight an exact product of two `POS_ONE` fractions floored to `WEIGHT_ONE` (B2). Particles in `AIR` cells still contribute, so a droplet in flight has a velocity to sample; the extrapolation passes give the surface particles a field. A particle in an `AIR` cell keeps its own velocity through stage 13 (the float's skip) and falls under gravity applied directly to it in stage 14, the same quantum as stage 6, so free flight and the pool share one gravity.

### 6.3 The pressure solve

The variable-density Jacobi of the float solver (prep 1.2, stage 11) in integers: per fluid cell, `p_new = (Σ_n w_n * p_n - div * PRESS_SCALE) / Σ_n w_n` over the four neighbours, `w_n = (inv_rho_c + inv_rho_n) / 2` for a fluid neighbour, a wall neighbour skipped, an air neighbour contributing `p = 0` with the cell's own `inv_rho`; `inv_rho` = `FRAC_ONE * FRAC_ONE / rho` floored once per cell per substep; the products through `umulExtended` and the division through the 64-by-32 routine (B4). `JACOBI_ITERATIONS` is fixed (exact S2); its value is the builder's after the probe of section 10, 40 being the float solver's and the starting point.

The solve starts from the pressure the previous substep left, so a pool at rest converges across substeps to its hydrostatic solution. A Jacobi write is kept only when the new value differs from the current by more than `P_SETTLE_Q` = 1 quantum; a converged solve therefore reproduces itself exactly and is a fixed point (section 6.4). This is a stopping rule for the iteration, a numerical law stated as one, not a dust threshold on matter.

### 6.4 Rest and sleeping (exact P5)

The solver skips substeps that would change nothing. After each substep a changed flag (one int per substep, a pair used in turn, set by integer atomic OR from any thread that stored a motion value different from the one it read: a position, a carry, a velocity, a face, a pressure, a fill, a kind or an amount) says whether the substep moved anything. Within a tick the skip is on the GPU: every stage of a substep early-outs when the previous substep's flag is clear. Across ticks it is on the CPU: the flag is part of the readback, and when it was clear, the spigot is off and the boundary applies no remove, spawn or mask change, the CPU dispatches no substep and skips the next readback, reusing the merge it holds. The skip is exact by construction: a substep is a pure function of the state, and a state the substep mapped to itself is mapped to itself again. Energy and solute edits do not set the flag and do not wake the solver: energy and solutes ride on the particles and feed nothing in the motion (a liquid's density is its data value at every temperature, section 2), so a heated pool at rest stays asleep while its particle energies follow the cell world's; the readback after such an edit still runs, since the merge changed.

Fixed points must be reachable. Two laws make them so:

- The rest rule: after the grid-to-particle update, a particle whose speed in each axis is below `REST_SPEED_Q` (a quantum count, the builder's after the probe, of the order of a hundredth of a cell per tick) in a `FLUID` cell has its velocity set to 0. This is a damping law on momentum, stated as one; it deletes no matter. The powder pass's rest rule and `LIFT_EPS_Q` are its precedents (exact R5).
- The pressure stopping rule of section 6.3.

With both, a resting pool reaches a state where gravity and the pressure gradient cancel to within the rest rule, velocities are 0, positions do not move and the pressure reproduces itself: the flag stays clear and the solver costs nothing until something touches it. The acceptance scenario of section 9 pins this; if the probe of section 10 finds no reachable fixed point at a reasonable `REST_SPEED_Q`, the fallback is that liquids never sleep (core 6.7 as written) and the scenario is dropped, which the user must be told.

### 6.5 Viscosity and settling

Each liquid carries `viscosity_ppm` in its data (converted to `viscosity_q` by `CellProps.add_ppm`, a new column). It is the one knob for how a liquid damps: stage 11 diffuses face velocity by it. The FLIP blend is a fixed numerical constant and not data. The authored values are tuned by eye, not taken from a table: water's so that a cauldron sloshing from a stream calms in a few seconds after the spigot stops, mercury's so that a stream landing on it raises a brief ripple that dies at once, honey's so that it barely sloshes (the user's descriptions of 2026-11-02). The viscosity data of the legacy float solver is not reused.

### 6.6 What the float solver had and this one does not

Buoyancy comes from the projection: a parcel lighter than its surroundings rises and a heavier one sinks because the variable-density solve, with `rho` over `fill_all` (section 4), puts a pressure gradient across the density difference. The float solver added an Archimedes `RISE` term with a 3-of-4 cardinal rule and a −3 g clamp, an Atwood `SINK` boost added in April to break a meta-stable equilibrium, and a drag that switched on by density and speed (prep 2.7 item 12). None is carried. The plan's first probe (section 10) runs steam up through water and mercury down through water on the twin with the projection alone; if the integer projection fails to sort them within the scenario's window, the fallback is the generic Archimedes law `g * (1 - rho_ambient / rho_self)` on the particle, which is physics and not a patch, added as a single stage with a range row, and the design is amended to say so.

Amended 2026-11-08 after probe 1 (plan Task 9, `tests/perf/liquids/REPORT.md`; ruling R20 of the plan's ledger; built as plan Task 9b): the projection alone did not sort the tracers. A one-in-eight steam particle's cell is 12.5 percent lighter than water and the solve lifts it by 29 to 86 velocity quanta per substep, which the rest rule zeroes (0.01 cells per tick with the rule off); a one-in-eight mercury particle's cell sinks at 0.15 to 0.3 cells per tick; 80 Jacobi sweeps change neither. In PIC/FLIP the particles of a cell sample one field, so a sub-cell density difference gets no separating force from the grid. The fallback is taken as stage 13b of section 6.1 (`LiqBuoyancy`): every live particle in a `FLUID` cell adds `div_oriented_i64(GRAVITY_SUBSTEP_Q * (rho_self - rho_cell), max(rho_cell, rho_self))` to `vel_y`, then the cap, with `rho_self` its substance's `density_q` and `rho_cell` its cell's `rho` of this substep (mass over `fill_all`, section 4). This is the net Archimedes force per unit of the heavier phase's mass, so `|a| <= g` with no clamp constant: for a particle heavier than its cell it is the own-mass form `g * (1 - rho_cell / rho_self)` exactly, Archimedes' law on the particle; for a lighter one the force is taken per unit of the displaced liquid's mass, which bounds a bubble's rise by g, where the own-mass form written above gives steam in water `3276 - 5_461_263` quanta per substep, 1666 g, and would put the bubble at the speed cap in one substep (the float solver's -3 g clamp was the constant that hid this, and it is not carried). The drag that gives a terminal relative speed is the PIC fraction of the FLIP blend already in stage 13, 1 / 20 per substep: the particle's velocity relaxes toward its cell's at that rate, so the relative speed settles near 20 a, a cell per tick at a = g. A law on the two densities only: the probe's steam particle (629 in a cell of 917_582) gets -3273 per substep and its mercury particle (14_155_776 in 2_686_976) +2654 (`buoyancy_quantum` derives both). Amended again 2026-11-09 after the stage's first review (ruling R22): the term alone never let a mixed cell rest, since it is re-added every substep and, where the particle cannot move, stored and zeroed again by stage 14's wall test, two stores that keep the changed flag set (the probe's mercury tracer on the floor read `vy 0` with `verdict 1` for the rest of its run; the interface cells of a layered pool would do the same, and scenario 3 of section 9 would be unreachable for one). So the term is the buoyant push toward the cell the particle would move into, `dest`, the cell below for a sinking term and the cell above for a rising one, and a packed layer supports it: the term is 0 and nothing is stored when `dest` is off the grid or an obstacle, or when `dest` is full (`fill_all[dest] >= FRAC_ONE`) and its medium is not lighter than the particle for a sinking term or not heavier for a rising one; otherwise it applies. This is the integer counterpart of the normal force of an incompressible layer, a law on fills and densities only: the interface cell of a layered pool, mercury on the floor and a packed pocket under a plate reach a fixed point, while a tracer through a full column of a lighter (or heavier) liquid still sinks (or rises), the full cell it enters being mostly lighter (or heavier) than it (`buoyancy_supported_by_layer`; `twin_layered_pool_rests` rests a sorted water-over-mercury pool from the cold start). Amended once more 2026-11-09 after the stage's second review (ruling R23): the ambient density is the `density_q` of the cell's majority substance by amount, `rho_amb = density_q[dominant[cell]]` (stage 3 ranks the per-substance amount sums of stage 2, the lower id winning a tie), not the cell's mean `rho`, and the support rule compares the destination's majority density likewise. The mean, inflated by one heavy particle, gave the waters around a sinking tracer a term of their own (-1997 in a cell of seven waters and a mercury particle) that expelled them whenever the cell above was not full and pumped the pool into a churn the flag never cleared, and a cell of one gas read stage 3's floors (seven steam particles, `rho` 628 against 629, a term of 5). Against the majority the majority is at rest by construction, at any fill and whatever the floors: every particle of a cell's majority substance gets exactly 0 and stores nothing, and only a minority phase moves, a mercury or steam tracer in water at +3033 and -3274, the water in a cell that is mostly mercury at -3033 (`buoyancy_quantum`). Under these rules a resting pool's fixed point (section 6.4) stands as far as this stage is concerned: a majority particle stores nothing, and a minority particle at rest is supported. What the stage cannot give: a lone heavy particle on the floor leaves its cell's mean `rho`, which the projection of 6.3 weighs, 2.5 times its neighbours', and the probe's one-tracer pool does not rest under any of the three forms (Task 9b's reports), where the same pool with mercury's `density_q` set to water's rests at substep 18; the projection's density for a mixed cell is the open question that follows. Range row (B1): the product `GRAVITY_SUBSTEP_Q * |rho_self - rho_cell|` is at most `3276 * 14_155_776 = 46_374_322_176`, under 2^63, one `imulExtended` product on the GPU and native on the twin, divided by a word by orientation (B5), and the quotient at most 3276 (`buoyancy_range_bound` drives both ends). The rerun of probe 1 with the stage (REPORT.md): the steam tracer rises from row 14 to row 4 in 150 substeps and converts above the surface at 154, its velocity settling at 55_000 to 64_000 quanta per tick upward; the mercury tracer sinks from row 4 to row 14 in 156 substeps at 50_000 to 56_000 downward; max |p| 60_318 in the cold-start transient, the residual at most 1458, no guard fired, and the books close (the `fill_all` total drops by the converted bubble's 131_072, which the escaped sums hold). What the stage does not do: a whole cell of one gas gets no term (its `rho` is its own density) and rises by the projection alone, at the cap for steam.

Also not carried: the thermal factor on density (non-goal), the `MIN_DENSITY` floor (the spike found floors hurt), the 1e-6 weight test (an integer Σweight is 0 or not), `SAFE_MARGIN` (an integer clamp to the cell edge is exact), the kill mask (matter is never deleted; particles leave by conversion, handoff or consumption with the books kept).

### 6.7 The spigot and the stream

The spigot is the sandbox's water tool and a tick input event: `{tick, type: "spigot", x_q, y_q, vel_x_q, vel_y_q, substance, rate_q, on}` with the nozzle position in `POS_ONE`, the aim as a velocity in `POS_ONE` per tick, and `rate_q` the amount per tick in `FRAC_ONE`. While on, the solver spawns `rate_q / SUBSTEPS_PER_TICK` per substep (the remainder carried to the next substep, R1) as particles of `FRAC_ONE / 8` each plus one smaller remainder particle when the amount does not divide, at the nozzle, with the aim velocity perturbed per particle by `FixedMath.hash32(run_seed, tick, substep, index)` into a cone of `SPIGOT_SPREAD_Q` (a `FRAC_ONE` fraction of the speed, perpendicular to the aim). The perturbation is applied at the nozzle and grows into a spread with distance by free flight alone, which is what makes the stream fuzzier away from the spigot without a distance rule. Spawned water arrives at `ambient_energy_of` (exact R2, the paint law). The sandbox aims the spigot with the mouse and toggles it with a key; the sampling happens per physics frame into the pending event as the paint does, and the tick sees one event.

### 6.8 Obstacles

The obstacle mask per cell is the vessel's wall mask plus every cell whose settled powder is at or above `POWDER_SOLID_Q` (core 6.1, 6.6), uploaded at the boundary when it changed; a change sets the changed flag so a sleeping solver wakes (section 6.4). Bodies add to it when the coupling design lands, with the sixteenths of exact 9.4 replacing the whole-cell test in stage 14; the golden hashes change then and are re-pinned.

## 7. The bridge

### 7.1 What crosses, in both directions

Down (solver to cell world, once per tick): the merge, the velocity field, the escaped sums, the spigot sums, the changed flag. Up (cell world to solver, once per tick): the obstacle mask when changed, the edits, the spawns, the spigot state. Nothing is confirmed back: the solver does not move between the readback and the apply (section 3), so the cell world knows every edit's effect when it queues it.

### 7.2 The readback

- The merge: per cell up to `MERGE_SLOTS` = 4 slots keyed by (substance, kind), each with the amount sum, the energy sum, the particle count and the solute sums (two ids with amounts). Built order-free: a GPU scratch indexed by (cell, substance id) accumulates by integer atomic adds, and a per-cell pass compacts the scratch in substance-id order into the slots; a fifth substance in a cell is an error logged by the build step with nothing dropped (the cell keeps the scratch's figure as a fifth slot in the readback's overflow list and the build step raises `MERGE_SLOTS` at the next commit; core 4.3's seventh-portion rule).
- The velocity field: per cell the mean of its four face velocities, `POS_ONE` per tick, for erosion (core 6.3) and the inspector.
- The escaped sums: per cell per gas substance, the amount and energy of gas particles converted at the free surface during the tick's substeps (section 7.5).
- The spigot sums: the amount and energy the spigot spawned during the tick's substeps, one pair per tick; the ledger books them as the tick's spigot input (section 7.4), and T2 asserts they equal the figures the CPU derives from the event's schedule (`rate_q`, its carry, the particle sizes, `ambient_energy_of` per particle).
- The changed flag of the last substep run (section 6.4).

The readback is one `buffer_get_data` per buffer after one sync; its cost is a gate of G6 and a probe of section 10.

### 7.3 Edits and spawns

Edits are per cell, applied at the boundary (section 3, step 4) over the particles the merge described, which are still exactly the cell's particles: nothing moved since the readback. The cell world's own books move when an edit is queued, by its existing laws (a portion changes owner or cell, the energy by `energy_share`), so every figure below is known on the CPU and nothing waits for the solver:

- `remove(cell, substance, kind, up_to_amount)`: `R = min(up_to, T)`, `T` the merge slot's amount, is the amount removed, credited to its taker as the edit is queued (the amount leaves the cell's liquid-owned portion then; the energy it carries is `energy_share` of the fine thermal mass of `R`, as the gas pass's trap takes it today). In the solver each matching particle gives `floor(amount * R / T)`, and the remainder is taken in index order from the lowest-index matching particle that still holds some, then the next, until `R` is met (a serial walk, one thread per edited cell, P3; always feasible, the particles hold `T`). Takers: the powder pass for sediment at rest, chemistry for consumption, the chemistry design for blending and precipitation.
- `set_energy(cell, energy)`: the cell's liquid energy after heat and chemistry: `energy_share` of the fine thermal mass of the cell's liquid-owned portions, which the bridge forms at the apply from the cell as it stands after the passes, for every cell holding liquid-owned portions. It is sent when that share differs from the merge's energy sum for the cell, or an amount or solute edit touched the cell this tick (then after those edits); a cell at rest whose energy the passes did not touch gets none, since its share equals what the merge read back (section 7.4), so a sleeping pool receives nothing. The solver partitions the figure among the cell's particles by fine thermal mass (`thermal_mass_fine_of`, the cell world's function ported under the same name): `floor(energy * m_i / M)` with `M` the particles' sum, the remainder to the lowest-index particle with amount above 0, everything to it when `M` is 0, and 0 to a particle at amount 0. No delta and no confirmation: the share is exact on the cell world's side and the partition sums to it exactly on the solver's; the twin asserts both.
- `scale_solute(cell, substance, num, den)` and `add_solute(cell, solvent, substance, amount)`: the chemistry design's, defined here so the struct has room; the cell world's dissolved portions move as the edit is queued.

Within the apply the order is fixed: amount and solute edits, then `set_energy`, then compaction, then the spawns, then the mask and the spigot state, each a dispatch over work units that share no writes (per particle, or per edited cell for the serial walks).

Spawns: a sorted list of `{cell or position, substance, kind, amount, energy, vel}` from the powder pass's sediment requests and the gas pass's trapped-gas requests (built today, `CellWorld.sort_spawn_requests`: the matter and its `energy_share` leave the cell world's books as the request is made, and T2 counts the requests until the next build returns them through the merge), from paint (liquid painted into a cell is a request there with `ambient_energy_of`, as the powder paint enters its matter) and from the spigot (section 6.7, spawned by the solver itself inside the substeps); appended at the boundary after compaction, indices assigned by position in the sorted list, positions inside the cell by `FixedMath.hash32` (P2), velocity 0. The core design's "edits apply one tick later" (10.2) is amended: edits apply at the end of the boundary that ends the tick which queued them, before any substep.

### 7.4 The build step and the merged cell

At the boundary (section 3, step 2), in cell order:

1. The liquid's share leaves: the cell's energy drops by `energy_share` of the fine thermal mass of its `OWNER_LIQUID` portions, the same function on the same state that formed the last apply's `set_energy`, so what leaves is exactly what the solver was given; the portions are dropped (core 10.2 step 1).
2. Displacement (user decision 2026-11-02, builder check question 3): atmosphere gas takes no room (core 4.3), so the trigger is the gas pass's closed rule, not room: a cell that holds atmosphere gas and that the merge's room-taking slots (liquid, sediment and bubbles together) would close, its room reaching 0 with its liquid figure at or above `LIQ_MIN_Q`, joins the tick's displacement blob. Over the blob the paint's displacement law runs (`CellTick._displace_blob_gas`, core 6.4: exit distances by a breadth-first walk to open cells outside the blob, gas flowing strictly downhill, farthest cells first and cells ascending within a distance, portions in slot order, the remainder staying, the energy by the fine chain) with one difference: a closing cell gives all of its gas, the pore rule's `keep` being 0 since liquid has no pores; an open cell is in bounds, not a wall, outside the blob and not closed (a pile takes gas into its pores, a cell under liquid takes none). A rising level therefore pushes the air ahead of it. Gas with no way out stays: the cell's room sum exceeds one for a tick (`room` reads 0), the gas pass's closed rule traps it at the next tick as a bubble, and the solver's density correction spreads the crowding (core 6.4, gas yields first). Those bubbles are the entrainment of a stream that closes over air, the only bubbles a pour makes; a pocket of air sealed under liquid stays trapped and bubbles out through it.
3. The merge's slots are added as `OWNER_LIQUID` portions with their amounts and energies (a slot of a gas substance is a bubble, of a powder substance sediment: a portion's kind is its substance's phase), the escaped sums as `OWNER_GAS` portions with theirs, and the cell is compacted. A cell without a free slot for a merge portion is an error the build logs with nothing dropped (the overflow list of section 7.2); the builder raises `CellWorld.SLOTS` at the next commit.

From then until the next apply the liquid is cell contents: the heat pass conducts with its thermal mass, the gas pass sees it as room taken, the powder pass hands grains that enter a liquid cell to the solver as sediment spawns (core 6.1), chemistry will react with it. The cell world's `liquid_amount`, which the gas pass's closed rule and the powder pass's handoff rule read against `LIQ_MIN_Q`, is amended to count the liquid-owned portions of liquid-phase and powder-phase substances only, not bubbles: it is then the cell world's reading of the solver's `fill_liquid`, and the two rules that share the constant agree (builder check question 2).

The mirror: after the apply, the solver's particles are the cell world's `OWNER_LIQUID` portions plus the tick's spawn requests, slot for slot and cell for cell, and their energies sum per cell to the liquid's share plus the requests' energies. A T2 test reads the solver back after the apply in the golden scenarios and asserts it.

Conservation, at the hash point of every tick: Σ cell world + Σ the tick's spawn requests (matter the solver took at the apply, which the next build returns through the merge) = the start + Σ inputs − Σ sky, per substance and for energy, the inputs being the paint and the spigot. The ledger (`GasLedger` today, extended to a bridge ledger) books the paint and the spigot sums in, the requests across and the sky out, and the T2 tests assert the identity after every tick of every scenario; the solver's total is not added, the mirror stands for it. The cell world's energy changes at the build by the liquid's motion alone, `E_merge - E_share + E_escaped` per cell, whose sum over the grid is the spigot's energy, so the identity is the cell world's T2 identity of today with the spigot as one more input.

### 7.5 Handoffs

- Free surface, bubbles (core 6.5.6, gas design rule 9): a gas particle that is, at the end of stage 14, in a cell whose `fill_liquid` is under `LIQ_MIN_Q` (the cell world's constant, uploaded once: a bubble under less than an eighth of a cell of liquid has surfaced) and over which no liquid lies, the cell directly above it being no obstacle and under `LIQ_MIN_Q` of liquid too, a top-row cell counting the sky as open (amended 2026-11-08, ruling R19, after probe 1 found a cell of pure steam converting in place wherever it was, its own `fill_liquid` being 0: a whole-cell bubble deep in the pool, and a pocket under a plate or a settled pile, stay bubbles; the price is that a bubble under a thin film of liquid waits one row more), is converted on the GPU in stage 15: its amount and energy go to the cell's escaped sums by atomic add and it dies. The conversion happens where and when the particle is, so no bubble is removed from a cell it has left. A bubble that reaches a surface cell still holding an eighth of liquid or more rises through it by stage 13b and the projection and converts in the cell above. The escaped gas joins the atmosphere of the cell it converted in (section 7.4), which the gas pass then sees as open, so a bubble cannot be trapped and freed by turns.
- Sediment rest (core 6.3): the handoff pass, at the tick, finds cells with sediment over an obstacle cell whose velocity readback is under `REST_SPEED_Q * 8` (one tenth of a cell per tick) converts the cell's liquid-owned sediment portion to a powder-owned one (the energy stays in the cell; the liquid's share shrinks with its thermal mass and the apply's `set_energy` follows) and queues `remove(cell, substance, KIND_SEDIMENT, all)`; the next tick's powder pass moves the grains.
- Erosion (core 6.3): the powder pass reads the velocity readback: a settled surface cell beside a liquid cell whose speed exceeds `v_crit = EROSION_K * isqrt(rho_p / rho_l - 1)` (integer rationals, `FixedMath.isqrt`) erodes at `EROSION_RATE` into a sediment spawn request. Built as the core design states it, with the readback this design provides.
- Powder entering liquid (core 6.1): the powder pass's sediment requests, as built, now have a taker.
- Overfill (core 6.4): the build's displacement law moves the atmosphere gas ahead of the liquid (section 7.4); what it cannot move is trapped, and the solver's density correction pushes particles out of crowded cells, so a cell whose room sum exceeds one for a tick recovers by the projection.

### 7.6 Rendering

A GPU pass writes the liquid layer texture per physics frame: RGBA8 per cell, the dominant liquid substance, a full or partial flag at `fill_all` against `RENDER_SOLID_Q` and `PARTIAL_BELOW_Q` as the cell renderer does for powder, the dominant gas or sediment in the blue channel. For the first build the texture crosses the CPU (27 KB, about 0.17 ms by the exactness probe's measure) into the renderer's `_liquid_tex`; moving the solver to the main `RenderingDevice` for `Texture2DRD` is a later change that does not touch the laws. The inspector shows the merged slots with owner `liquid`, the cell velocity, and the particle count.

## 8. Reproducibility, save, hash

- P1: no wall time; the spigot, paint and obstacle changes are tick-stamped inputs; the substep count per tick is fixed.
- P2: the spigot's spread, a spawn's position inside its cell and the split axis come from `FixedMath.hash32`; nothing else draws.
- P3: particle sums are integer atomic adds; the merge compacts in substance-id order; remainders go to the lowest-index particle, found by an integer atomic min per (cell, substance); compaction is a prefix sum in index order; spawns are appended in sorted order.
- P4: the boundary runs on the main thread; the GPU work between boundaries is a fixed sequence.
- P5: section 6.4; the tests run every scenario with the skip on and off and compare hashes, with a vacuity guard that the skip fired while something still moved elsewhere.
- P6: the save is the cell world's save plus the particle buffer (its carries included), the pressure grid, the live count and the spigot state (its rate carry included), all integers; a save and load mid-run does not change the hash. The changed flag is not state: a loaded solver runs its next substep, which maps a resting state to itself (P5).
- P7: `state_hash` extends the cell world's: after its arrays, the particle buffer in index order field by field, then `p`, folded by `FixedMath.fnv1a64`. Computed from a readback only when asked (determinism tests, saves, the probe), never per tick.
- P8: the `RenderingDevice` is the port target, not a float helper; the GLSL is integer only and the static guard's shader walk (exact T5) activates with the first solver shader: `float`, `vec`, `double`, `uniform float` fail the suite outside the display shaders, which are allowlisted by name.

## 9. Testing

As the exact design's section 7, with these specifics:

- T1 equalities; the twin's law tests derive their quanta by hand in the comment, one stage at a time on grids of a few cells (a 4x4 pool, a 1x8 column, one particle on one face).
- T2 ledgers: the bridge identity of section 7.4 after every tick of every scenario, per substance and for energy; the mirror law of section 7.4 after the apply of every tick of the golden scenarios; the spigot sums against the CPU's derivation.
- T3 range rows for position, velocity, pressure, the face accumulators, the merge sums and energy per particle (the rows exact 4.4 left to this design), each with a test driving the bound.
- T4 determinism: each scenario twice; with the skip on and off; a save and load mid-run; committed golden hashes for the twin's small full-pipeline scene (about 16x12 cells, 200 particles, 20 ticks) and, windowed, for the 96x72 scenarios.
- T5 the static guard's shader walk.
- T6 the 18 rows of `tests/COVERAGE.md` marked "deferred (plan 2)" that belong here (prep 1.6 lists them by line) and every rule of this document, in the coverage matrix; among them the build's displacement (a cell the merge closes beside an open cell pushes its air there before the slots are added, one with no way out keeps it and the gas pass traps it the next tick), the two fills (a cell of seven eighths water and an eighth of steam is `FLUID` with `rho` under water's; a bubble under an eighth of liquid converts, one under more rises), and the heated pool at rest that receives energy edits and stays asleep.
- T7 probes: the perf probe for G6; the exactness probe gains the 64-by-32 division cases and the readback-size cases of section 10.
- T8 parity: the twin and the GPU hash-identical at every tick boundary over the golden scenarios, windowed, run by hand on a new machine or Godot version like `gpu_integer.gd`; a debugging switch reads back and compares every buffer after every substep.

Where tests run: the twin's tests in `tests/unit` headless, in the suite; the GPU tests in `tests/integration`, windowed, skipped headless with a printed SKIP line that the runner counts and reports, never a silent pass.

Acceptance scenarios (user-approved set, 2026-11-02), each a replayed scene with a committed hash and the books closed to the quantum, each as an integer fact rather than a look:

1. The spigot fills the empty cauldron for 30 ticks and stops; within 50 more ticks every particle velocity is 0, the solver is asleep, the solver holds no gas particle (the air the fill displaced is in the atmosphere, and what the stream entrained has bubbled out), and the top liquid row is flat (the count of `FLUID` cells in it equals the vessel's width at that row).
2. Water poured onto mercury: after settling, every mercury particle is below every water particle in its column, the interface is one row, and the solver sleeps.
3. A sealed pool at rest: from a filled, calm start the hash repeats from the first tick and the solver dispatches nothing (the skip counter equals the substep count).
4. A steam bubble released at the bottom reaches the surface and joins the atmosphere: the atmosphere's steam gains the bubble's amount and energy, the solver holds no gas particle, the books close.
5. The stream washes grains off the edge of a sand pile: the pile's edge cell loses powder, sediment particles exist downstream, and after the stream stops they rest and return to powder with the amounts conserved.

Scenarios 1 to 3 run on the twin at a reduced size in the unit suite and at 96x72 windowed; 4 and 5 need the cell world and run at 96x72 windowed, with a small twin version where the laws allow.

## 10. Risks and probes

The plan's first tasks are probes; each has a fallback written here so the plan does not stall:

1. The integer variable-density solve at the steam-to-mercury contrast: overflow, bias or a stalled solve shows as creeping pools or bubbles that stop. Probe: the twin's Jacobi and gradient on a 16x16 water column with one gas cell and one mercury cell, 40 iterations, against a float64 reference, printing the residual divergence, max |p| and the drift over 100 substeps; derive `PRESS_ONE` and the pressure bound on paper first. Fallback: a higher `JACOBI_ITERATIONS`, then the Archimedes stage of section 6.6. Outcome (plan Task 9, 2026-11-08, `tests/perf/liquids/REPORT.md`): the solve held (max |p| within 4 percent of the hydrostatic after the transient, the residual under 130 quanta, no guard at the contrast), but neither tracer sorted at 40 or at 80 sweeps, so the Archimedes stage was taken as stage 13b (Task 9b, section 6.6 as amended), after which the steam tracer reaches the surface row in 150 substeps and the mercury tracer the floor in 156.
2. Reachable rest: the same column, from a calm start, counting substeps until the changed flag clears at candidate `REST_SPEED_Q` values. Fallback: liquids never sleep (section 6.4).
3. Readback cost: `buffer_get_data` at 256 KB, 1 MB and 4 MB on this machine, added to the exactness probe. Fallback: fewer merge fields per tick, the particle buffer never read per tick.
4. The 64-by-32 division's edge cases: B6, before any stage uses it.
5. Accumulator wrap: the scale budget on paper, then a range test driving 32 particles at the cap into one face.
6. Idle cost of a pool in the cell world's passes: a probe painting liquid portions into rows 40 to 70 and timing 100 ticks with those chunks marked changed; the gate is G6's budget. Fallback: the passes skip liquid-only chunks whose merge did not change, exact because the merge is the only writer.
7. Order dependence: once a pipeline exists, every golden scenario on Metal and under `--rendering-driver vulkan` with equal hashes, the exactness probe's method.

## 11. Decisions recorded for other designs

- Mixing (user decision 2026-11-02, "3 plus 4"): every liquid carries Hansen's three solubility parameters in its data (dispersion, polar, hydrogen bonding, in thousandths of MPa^½), every metal its metallic radius in picometres; two liquids blend when their Hansen distance squared, `4 (dD1 - dD2)^2 + (dP1 - dP2)^2 + (dH1 - dH2)^2`, is under a radius squared that grows with temperature, and two metals when their radii are within 15 percent. The rule is generic and the data real; the chemistry design owns it, with dissolving limits, supersaturation (a cooled solution stays liquid until a seed exists; user decision 2026-11-02), heat of solution and crystallising onto neighbouring crystal cells. This design provides what it needs: solutes on particles, the merge's solute sums, `scale_solute` and `add_solute`, and `remove` for precipitation.
- Bodies in liquid: the velocity readback and the per-cell `fill_all` and `rho` are what the coupling design reads for buoyancy and drag; the obstacle mask takes the body cells.

## 12. Amendments to the designs of record

The plan's documents task writes these: core 3 (the solver runs two substeps per physics frame, the tick the boundary), 4.3 (amount per particle, eight the target density, `PARTICLES_PER_CELL` a density constant), 6.3 and 6.5.6 (as section 7.5), 9.1 (the 64-byte struct), 9.2 (the merge built order-free with an overflow list), 9.4 (the edits of section 7.3: in energy with the partition rule, every effect known on the CPU when queued, nothing confirmed), 10.2 (edit timing: at the end of the boundary, before any substep; step 1's build runs the displacement law), 6.4 (overfill: displacement at the build, then gas yields), 6.1 and 6.5 (`liquid_amount` counts no bubbles), 14 (`src/liquids/`, the twin, the shaders' directory), 15 (the float solver, its shaders, `liquid_readback.gd`, `test_rb_obstacle_mask.gd` and `pflip_test.tscn` are replaced by this design and removed with the legacy scene; `fluid_wall_zero.glsl` is rewritten in integers, not kept); exact 4.4 (the new range rows), 9.2 (status: this document), 11 (the 64-by-32 routine now specified by B6); gas design 9 (rule 9's handoff as section 7.5; the closed rule's liquid figure excludes bubbles); `tests/COVERAGE.md` (the 18 rows and the new ones); `CLAUDE.md` (the solver's directory, the windowed integration command, the data columns).

## 13. Left to the builder

- `PRESS_ONE`, `WEIGHT_ONE`, the accumulator word split, the pressure bound: derived on paper under section 4 and pinned by range tests.
- `JACOBI_ITERATIONS` and `REST_SPEED_Q` after the probes of section 10.
- The 64-by-32 division routine and its edge-case set.
- The particle struct's word order, the buffer layouts, the workgroup sizes, the compute-list batching between boundaries.
- The twin's class structure, one class per stage, and the small golden scene.
- The spigot's sandbox controls, `SPIGOT_SPREAD_Q`, the default `rate_q`.
- The authored viscosity values (section 6.5) and the data conversion for the new columns (`viscosity_ppm`; the Hansen and radius columns are the chemistry design's).
- The integration runner's SKIP reporting.
- The per-cell particle index lists (a counting sort by cell at the boundary) that the apply's serial walks, the merge and the split read.
- Whether an energy-only apply to a sleeping solver skips the readback by shadowing the merge on the CPU (exact, since the CPU knows what it set and that nothing moved); the mirror test pins it either way.

## 14. The builder check (2026-11-02)

A fresh reader planned from the draft and came back with three questions; the answers are in the sections named and recorded here with who decided.

1. Energy across the bridge (author's call). The draft applied edits after the tick's substeps against figures formed before them, so an absolute `set_energy` counted the energy of every bubble that escaped meanwhile twice, and removals needed a confirmation round trip. Fixed by order, not by a delta: edits apply at the end of the boundary, before any substep (section 3), on exactly the particles the merge described; the liquid's share leaves the cell at the build by the same function that formed it (section 7.4); nothing is confirmed, and T2's identity is the cell world's own with the spigot as an input and the solver standing behind the mirror (section 7.4).
2. Two fills (author's call). `fill_all` counts every particle for density, the cell type and the density correction, so a bubble is lighter than its neighbours and the projection lifts it; `fill_liquid` counts liquid and sediment for the free-surface rule, at the cell world's `LIQ_MIN_Q`, and the cell world's `liquid_amount` is amended to read the same quantity, so the gas pass's closed rule and the solver's conversion rule cannot trap and free a bubble by turns (sections 4, 6.1, 7.4, 7.5).
3. Flooded air (user's call, 2026-11-02: "displacement law"). The build runs the paint's displacement law over the cells the merge overfills before adding its slots: air a rising level can push ahead of it leaves, air a stream closes over is trapped and bubbles out, the entrainment a plunging stream makes (section 7.4). The alternative, every flooded cell releasing its air as a bubble, was shown to the user and declined.
