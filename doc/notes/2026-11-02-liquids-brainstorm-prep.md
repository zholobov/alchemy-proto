# Liquids brainstorm prep (2026-11-02)

Recon for the liquids design brainstorm: the integer rewrite of the PIC/FLIP solver on the GPU, bound by the exact arithmetic design (`docs/superpowers/specs/2026-10-20-exact-arithmetic-design.md`, "exact" below) section 9.2 and by the bridge sections of the core design (`docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md`, "core" below). Branch `experiment/blocky-grid` at 266af7f. Facts first, then the bound checklist, then the decisions only the author can make, then risks, then a proposed opening. Line references are `file:line` at this commit.

## 1. What exists: the float solver as built

### 1.1 Shape and rate

- `ParticleFluidSolver` (`src/simulation/particle_fluid_solver.gd`, 937 lines) owns a local `RenderingDevice` (:175), 26 storage buffers and 17 pipelines; GDScript only dispatches, no physics runs on the CPU.
- Rate: `step(frame_delta)` (:196-220) is called once per render frame (`src/main.gd:218`, with `Engine.max_fps = 30` at `main.gd:35`; `tests/pflip_test.gd:104`). An accumulator runs substeps of `TARGET_DT` = 1/120 s (:44), at most `MAX_SUBSTEPS` = 3 per call (:47), the frame delta clamped to `MAX_FRAME_DT` 0.05 (:45, :206). At 30 FPS a frame needs 4 substeps, so the sim runs at three quarters of wall time (`tests/gameplay/test_buoyancy.gd:108-109`). The shader constants were tuned at 1/120 s and the file warns against changing it (:37-43; commit a86fa02 records the blob-splintering at 1/43 s).
- One submit and sync per substep (:334-335); the kill mask is flushed once per frame before the substeps (:209-211, :233-241); the readback runs once per frame after them (:220, :876-882).

### 1.2 Stages per substep (57 dispatches and 7 buffer copies, list order :259-331)

| # | stage | what it does | pointers |
|---|---|---|---|
| 1 | clear_grid | zero u, v, weights, count, substance, substance2, cell_mass | `pflip_clear_grid.glsl:58-71` |
| 2 | p2g | per particle, bilinear weights onto 4 u-faces and 4 v-faces, float `atomicAdd` of vel×w and w (`GL_EXT_shader_atomic_float`); `atomicAdd` of the particle count per cell and of mass = Σ substance density; substance id last-writer-wins, substance2 racy; position clamped to [0.5, w − 0.5] | `pflip_p2g.glsl:11, 86, 93-169, 185, 196-211` |
| 3 | normalize | u = Σvw / Σw where Σw > 1e-6 else 0; density = count / 8.0 | `pflip_normalize.glsl:44, 56-60, 75-79` |
| 4 | classify | WALL if boundary 0 or obstacle > 0; FLUID if density > 0.5 (4 of 8 particles); else AIR | `pflip_classify.glsl:53, 65-71` |
| 5 | wall_zero | faces with no FLUID side are zeroed | `fluid_wall_zero.glsl:59-85` |
| 6 | save_vel | u_old, v_old for the FLIP delta | `pflip_save_vel.glsl:40-47` |
| 7 | compute_cell_density | rho = mass / count, floored at 0.0012 | `pflip_compute_cell_density.glsl:41-57` |
| 8 | compute_ambient | ambient density per cell from the (racy) substance id, thermal factor 1 − 0.005 (T − 20) clamped to [0.1, 2] | `pflip_compute_ambient.glsl:39-65` |
| 9 | divergence | FLUID cells only: (u_r − u_l + v_b − v_t) / dt | `fluid_divergence.glsl:48-61` |
| 10 | density_correction | FLUID cells with density > 1: div −= excess × 500 | `pflip_density_correction.glsl:43-44, 57-65` |
| 11 | jacobi × 40 | ping-pong by two uniform sets (:283-294); variable density: face weight (1/rho_c + 1/rho_n) / 2, an AIR neighbour contributes p = 0 with the cell's own 1/rho, a WALL neighbour is skipped (zero gradient); p = (num − div) / den; non-fluid cells p = 0 | `pflip_jacobi.glsl:73-146` |
| 12 | gradient | u −= (p_here − p_left) × dt × inv_rho_face; both adjacent cells write the same value by symmetry | `pflip_gradient.glsl:14-17, 74-133` |
| 13 | extrapolate × 2 | an invalid face takes the mean of its valid neighbour faces; a copy after each pass | `pflip_extrapolate.glsl:75-146` |
| 14 | viscosity | u += visc × 10 × dt × Laplacian, visc the mean of the two cells' substance viscosities; a copy after | `pflip_viscosity.glsl:61, 65-84, 103-114` |
| 15 | wall_zero | again, after the velocity edits | |
| 16 | g2p | particles in non-FLUID cells are skipped; bilinear new and old; vel = mix(PIC, vel + delta, flip_ratio), per substance, default 0.95 | `pflip_g2p.glsl:62, 126-161` |
| 17 | advect | gravity 60 cells/s²; RISE branch when at least 3 of 4 cardinal ambient cells are 5 % denser: g (1 − rho_a / rho_s) clamped at −3 g; SINK branch when at least 3 are lighter liquid (ambient ≥ 0.1): g (1 + 2 A), A the Atwood number; thermal factor on self density; drag when local density ≥ 0.5 and speed < 50; cap 100 cells/s; move; wall test x then y, clamp to the current cell's edge with `SAFE_MARGIN` 0.001 and zero that component; clamp to the grid; a particle still inside a wall is pushed to the nearest open 4-neighbour | `pflip_advect.glsl:64-92, 158-178, 234-275, 288-332` |

Once per frame before the substeps, apply_kills marks every particle in a masked cell dead (`pflip_apply_kills.glsl:41-57`). Dead slots are never reused or compacted: `spawn_particles_batch` appends at `_particle_count` (:356-374) and `_alive_count` only grows (:352, :373), so the CPU does not know how many particles live.

### 1.3 Grid, particles, obstacles, free surface

- The MAC grid is the particle grid one to one: u faces (w + 1) × h, v faces w × (h + 1) (:173-174), cell-centred pressure, divergence, type, densities; workgroups 16 × 16 for grids and 64 for particles (:180-182). The legacy scene runs it at 200 × 150 (`src/receptacle/receptacle.gd:7-8, 77-79`); the bubble spike ran the same solver at 96 × 72 (`doc/spikes/2026-10-11-bubble-spike-results.md:15`); the core design puts it on the one 96 × 72 grid (core 2 "One grid"; `PARTICLES_PER_CELL` 8 at core 4.1 :69). "Pressure grid 96 × 72 with a multiplier knob" was a 2026-10-11 decision in the session notes, never written into a spec.
- Particles: a 24-byte struct, vec2 pos, vec2 vel, int substance, int alive (:32); `MAX_PARTICLES` 262,144 (:31). At 96 × 72 a full grid at 8 per cell is 55,296; the vessel interior is roughly two thirds of that. Substance table: vec4 (viscosity, flip_ratio, density, 0) per id, 64 ids (:33-34, :417-434).
- Free surface: classification by particle count; AIR cells carry p = 0 in the solve; particles in AIR cells free-fall on their own velocity (the g2p skip); the two extrapolation passes give surface particles a grid velocity to sample.
- Obstacles: a static boundary mask uploaded at setup (:509-519) plus a per-frame obstacle mask rasterised from the rigid bodies on the CPU (`src/simulation/rigid_body_mgr.gd:189-228`, `main.gd:208-214`, `polygon_rasterizer.gd`); whole cells only; classify and advect read it, the Jacobi only sees WALL cells.
- Temperature: a float Celsius per cell uploaded per frame (`main.gd:248`, :399-405) for thermal buoyancy; ambient density is computed per substep on the GPU (commit c478506).

### 1.4 What the CPU gets and gives

- Readback per frame: `density_float`, `substance`, `substance2` (:876-882), copied by `Receptacle.sync_from_gpu` (`receptacle.gd:192-217`, visibility threshold 0.005 at :189) into `LiquidReadback` (`src/simulation/liquid_readback.gd`: `markers`, `densities`, `secondary_markers`), read by the renderers, the mediator (`mediator.gd:14, 77-87`) and the body buoyancy (`rigid_body_mgr.gd:231` on). No velocity readback; no particle readback except `debug_particle_locations` (:902-937), which reads the whole buffer.
- Spawns: 8 jittered particles per cell with `randf` (`src/interaction/dispenser.gd:73-82`, `main.gd:311-330`) or `SubstanceRegistry.sim_rng` (`mediator.gd:343-352`). Kills: `mark_cell_for_kill` (:223-230) from `mediator.gd:336-340`; the matter is deleted.
- The cell world already emits what the bridge will consume and nothing consumes it: sediment requests `{cell, substance, kind, amount, energy}` (`src/cells/powder_pass.gd:279-290`), trapped-gas requests of `KIND_GAS` (`src/cells/gas_pass.gd:424-461`), sorted canonically (`cell_world.gd:123-131`), cleared at `begin_tick` (:118-120), reported as "no solver to take them" (`cell_tick.gd:100-101`). `OWNER_LIQUID` 3, `KIND_LIQUID/GAS/SEDIMENT`, `LIQ_MIN_Q`, `PARTICLES_PER_CELL` 8 are at `cell_world.gd:19-41`.

### 1.5 Costs on record

- Commit ef70469 (2026-04-09, 200 × 150, 40 Jacobi, 3 substeps): batching the dispatches took the solver from 50 ms to 6 ms per frame; the budget line then read "Fluid 4 ms, Sync 3 ms". Nothing measures the float solver at 96 × 72.
- `tests/perf/exact_arith/REPORT.md:187-199` (96 × 72 int32 kernel, this machine): 0.005-0.006 ms per dispatch inside one compute list, 0.14 ms per submit and sync, 0.15-0.17 ms per 27,648-byte `buffer_get_data`, 0.33-0.38 ms for a dispatch with sync and readback.
- GDScript as a solver (measured 2026-10-11 during the pivot; in the session notes, not in the repo): 40 Jacobi iterations at 96 × 72 take 9.2 ms; p2g and g2p for one velocity component over 13.8k particles take 5 ms. That is the CPU twin's cost per substep.
- Core 10.3 (:411-423): boundary work on the main thread 2 ms per tick, worker 20 ms, on the M5 Max.

### 1.6 Tests and the spike

- No unit test touches the solver. `tests/integration/test_rb_obstacle_mask.gd` (windowed; skipped headless at :18-20) floods 200 × 150 at 4 per cell, drops a wood block, runs 120 frames and passes when under 30 % of masked cells hold density above 0.1 (:137-139): a tolerance test that core 15 removes. `tests/pflip_test.tscn` is interactive.
- `tests/COVERAGE.md` carries 18 rows "deferred (plan 2)" that this work owns: lines 78, 79, 84, 85, 148, 155, 172, 229, 230, 251, 273, 287, 312, 327, 340, 354, 434, 438; T8 and S6 are "deferred (GPU port)" (:480, :494) and the particle range row "deferred (body design)" (:402).
- Bubble spike (`doc/spikes/2026-10-11-bubble-spike-results.md`): the stock solver at 96 × 72, a pool 38 deep at 8 per cell, steam particles at density 0.0006: single cells rise 16 cells/s, clusters 20-28, fizz 25-30 (:34-39); 20 runs, no NaN, no density floor needed and floors hurt (:41-46); a flat plate traps, a tilted plate sheds at the high edge (:52-59); above the surface steam keeps rising to the ceiling (:60-62). Owed: the free-surface handoff, nucleation and dissolution as rate laws, a per-particle amount (:73-76). Big bubbles become plumes without surface tension (:80-85). The probe code went with `spike/` (commit ed95095).

## 2. What is already bound (the checklist the design must satisfy)

### 2.1 Exact 9.2 (:315)

- [ ] positions and velocities in `POS_ONE` (2^16: one cell, one cell per tick)
- [ ] bilinear weights as exact products of `POS_ONE` fractions
- [ ] the pressure solve as a fixed number of integer Jacobi iterations (S2) with a stated headroom for pressure values
- [ ] particle-to-grid transfers by integer atomic adds (S4)
- [ ] particle temperature carried as energy per particle in `ENERGY_ONE`
- [ ] the merge readback counts particles and sums energies as integers
- [ ] edits and spawns as integer quanta with no fractional remainders
- [ ] bubbles remain gas particles in the solver
- [ ] its own design document, bound to sections 4 to 8; unit tests windowed on a GPU with a small CPU twin in GDScript for laws checkable on a few cells

### 2.2 Shader-readiness S1-S6 (:280-285) and the GPU facts (3.2 :68-75, 3.3 :83-109, REPORT facts 17-21)

- [ ] S1 snapshot, compute, apply in work units that share no writes; a fixed number of substeps; a test runs the units in reverse order
- [ ] S2 fixed iteration counts; S3 per-cell state in 32 bits, intermediates as `umulExtended` products; S4 integer, order-independent reductions (an integer atomic add qualifies); S5 scratch sized once; S6 the CPU implementation is the reference
- [ ] never a signed `%` with a negative operand, never a division by zero (both driver-dependent: floored under Metal, truncated under Vulkan); int32 add, subtract, multiply, divide and shifts are exact on both drivers; `umulExtended` and `imulExtended` are core; a 64-by-32 division is the builder's shared routine (exact 11 :361); no 64-bit state and no 64-bit atomics on the GPU; a per-tick readback is about a third of a millisecond, so dispatches are batched between readbacks

### 2.3 Scales, ranges, rounding (exact 4.1 :117-124, 4.3 :136, 4.4 :178-193, 5 :222-235)

- [ ] `FRAC_ONE` amounts and ratios, `ENERGY_ONE` energy, temperature derived, `POS_ONE` positions and velocities, `TICK_HZ` 10 with every rate per second divided by `TICK_HZ` in the law; the intermediate scale of every chain written in the code and in the rules of record
- [ ] 4.4: the range table owes rows for position, velocity, pressure, the face accumulators and energy per particle ("the particle and body designs add their rows", :193), each with a T3 range test; a product stays under 2^63 on the CPU and inside one `umulExtended` on the GPU
- [ ] D1 non-negative operands at every division (orient first), D2 `div_floor` where a sign is unavoidable, D3 ratios compared by cross-multiplication, D4 `mul_div`, D5 the warning off
- [ ] R1 the giver keeps the remainder; R2 energy follows matter by fine thermal mass; R3 nothing deleted (today's kill mask deletes matter); R4 every rate constant an integer rational (`GRAVITY` 60, `VISCOSITY_SCALE` 10, `DENSITY_STIFFNESS` 500, `DRAG_SCALE` 4, the 100 cells/s cap become quanta per tick); R5 every float threshold decided against a rule (`FLUID_THRESHOLD` 0.5, `MIN_DENSITY` 0.0012, the 1e-6 weight test, `POOL_DENSITY_THRESHOLD` 0.5, the 5 % interface, `SINK_AMBIENT_FLOOR` 0.1, `SAFE_MARGIN` 0.001); R6 rules act in energy and scale by amount

### 2.4 Reproducibility P1-P8 (:256-263)

- [ ] P1 no frame delta (`step(frame_delta)` goes), every input tick-stamped: spawns, edits, the obstacle mask, the burner
- [ ] P2 spawn jitter from `FixedMath.hash32`, never `randf` or `sim_rng`
- [ ] P3 a defined order: no last-writer-wins substance id, no order-dependent slot claim, no "the first N particles die", no order-dependent compaction
- [ ] P4 synchronous at the tick; P5 sleeping skips only what would change nothing (core 6.7 :238: chunks holding solver-owned portions count as changed)
- [ ] P6 the integer save includes the particle buffer; P7 the state hash covers the particles in a fixed order; P8 no float helper anywhere in the update path (the `RenderingDevice` is the port target, not a float helper)

### 2.5 Testing T1-T8 (:267-274)

- [ ] T1 equalities only; T2 ledgers per substance and for energy across the bridge (spawns in, edits out, handoffs both ways); T3 the new range rows; T4 twice, sleeping on and off, a save and load mid-run, committed goldens; T5 the guard's shader walk activates with the first update-path GLSL (`float`, `vec`, `double`; a display shader allowlisted; `tests/unit/test_static_guards.gd:20, 128-139` has no shader clause yet); T6 the 18 rows plus every new rule; T7 `gpu_integer.gd` stays the machine check; T8 CPU and GPU bit-identical over the golden scenarios

### 2.6 The core design's bridge

- [ ] 3 (:33-50): the solver runs per frame, the tick per 10 Hz synchronously; the solver owns liquids, gas inside liquid and sediment; stamp and merge at the tick
- [ ] 4.3 (:102-112): liquid, bubble gas and sediment amounts are particle count / 8 (`FRAC_ONE / 8` per particle) and take room; the room sum may exceed one for one tick (6.4 :172-178: gas yields, then liquid by the solver pushing particles out of obstacle cells, then powder, bodies never)
- [ ] 6.1 (:158) and 6.6 (:230-234): settled powder at or above `POWDER_SOLID_Q` joins the obstacle mask per tick, bodies at or above `BODY_SOLID` per frame; the bridge keeps the powder part and the body loop combines its part before each upload
- [ ] 6.3 (:164-170): erosion from the velocity readback, `v_crit = EROSION_K × sqrt(rho_p / rho_l − 1)` with `EROSION_K` 8 and `EROSION_RATE` 0.5 (16 :536-537: integer rationals and `isqrt`); sediment is a solver particle of kind sediment settled by the Archimedes term; the rest handoff removes sediment over an obstacle cell when the liquid speed is under `REST_SPEED` 1 cell/s and adds count / 8 to powder
- [ ] 6.5.6 (:222-224) and gas design 9.1 rule 9 (:168, :123): trapping produces `KIND_GAS` requests (built); the free-surface handoff removes gas particles from a cell with no liquid portion by an edit and adds count × `FRAC_ONE / 8` of atmosphere gas with their energy, pooling levelling it the same tick
- [ ] 7.1 (:246-248) and 7.5 (:282-284): particles bring their energy at stamp-in; thermal expansion in `compute_cell_density` from the merge's mean temperature; the edit buffer writes the cell's new temperature (energy) back to its particles each tick
- [ ] 9.1-9.5 (:329-378): the 48-byte struct with kind and two dissolved slots; the merge pass with up to 4 slots per cell keyed by substance, counts, energy sums, concentration sums; cell-centred velocity readback; the edit buffer fields (`remove_substance[4]` with counts, `remove_kind_all`, `set_temperature`, scale and add concentration) applied by `pflip_apply_edits.glsl`; spawns by the CPU path with kind, energy and dissolved fields; the "fractional edits with remainders" sentence (:374) is superseded by exact 9.1 (:306) and core 4.2 (:100); the liquid layer texture RGBA8 per frame through `Texture2DRD`
- [ ] 10.1-10.2 (:382-409): the boundary order; the build step drops liquid-owned portions and merges the solver slots every tick; edits address cells and apply one tick later
- [ ] 13.2 (:464-466) windowed solver tests; 14 (:504, :510) `liquid_bridge.gd`, `handoff_pass.gd`, `pflip_merge_cells.glsl`, `pflip_apply_edits.glsl`, `pflip_cell_texture.glsl`; 15 (:512-525): `fluid_wall_zero.glsl` stays, `fluid_divergence.glsl` is listed for removal although the solver dispatches it (:604; moot in a rewrite), `test_rb_obstacle_mask.gd` goes

### 2.7 Where a bound is in tension with the float solver's structure

1. Atomics against P3. Integer `atomicAdd` sums are order-free (S4), so p2g is fine; the last-writer substance id (p2g :202-211), a merge slot "claimed with atomics" (core 9.2), "the first `count` particles that claim a slot die" (core 9.4) and any GPU compaction are order-dependent. Order-free forms exist: a scratch indexed by substance id compacted in id order; `atomicMin` of the particle index per (cell, substance) as the deterministic "first" for remainders and kills; a prefix-sum compaction.
2. Rate. S2 and P1 want a fixed substep count per tick and no frame delta; the solver runs an accumulator of 1/120 s substeps per render frame, with its constants tuned to that dt. `POS_ONE` is "one cell per tick" (4.1), the shaders think in cells per second; dt = 1/12 tick is not a shift, 1/8 or 1/16 is.
3. int32 headroom at `POS_ONE`. A bilinear weight as the product of two `POS_ONE` fractions is 2^32 and does not fit; a velocity of 10 cells per tick is 655,360; vel × weight × the particles sharing a face overflows int32 unless the weight scale drops (2^8 per axis) or the accumulators are split. Pressure needs its own scale: hydrostatic p ≈ rho g H = 0.6 × 72 ≈ 43 in cell² per tick² for water. 1/rho for steam (`density_q` 629) is about 1667 at `FRAC` scale, so every Jacobi neighbour term is a `mul_div` through the 64-by-32 routine: 4 per cell per iteration, about 13 M per tick at 12 substeps.
4. D1 against signed velocities and gradients. The law must say whether a signed quotient truncates (antisymmetric: a mirrored scene mirrors exactly) or floors (`div_floor`); a shift on a negative value floors on both platforms (REPORT facts 6 and 17) and is not antisymmetric.
5. The 64-by-32 division routine is "left to the builder" (exact 11); its edge cases decide T8.
6. R3 against the kill mask and against whole-eighth particles: chemistry (core 7.4, 10.2 step 4) consumes fractions of a cell; without a per-particle amount a remainder must live somewhere the exact design removed (no remainders dictionary, core 4.2 :100), and the build step drops liquid-owned portions every tick.
7. "Edits address cells and apply one tick later" (core 10.2 :409) is safe for proportional scaling of what is there and unsafe for absolute transfers: the free-surface handoff credits the atmosphere at tick t and removes particles at t + 1 from a cell the bubble has left (it rises 1.6-3 cells per tick, spike :34-39), duplicating or losing matter against G2.
8. P5 against particles that never rest: gravity and the projection cancel only approximately, drag reaches zero in finite steps only if nothing feeds the velocity; core 6.7 keeps every chunk with solver portions awake, and the idle cost of a half-full cauldron is unmeasured.
9. T5's shader walk: the particle struct (`vec2`), `params.delta_time` (float) and every constant go integer; `pflip_cell_texture.glsl` needs the display allowlist.
10. Core 9.5's `Texture2DRD` samples a texture on the main `RenderingDevice`; the solver owns a local device (:175). Either the pipeline moves to the main device (no `submit`/`sync`; a readback stalls the render thread) or the per-frame texture crosses the CPU (27 KB, about 0.17 ms by REPORT 20).
11. Core 9.4's `set_temperature` "float, NaN = none" becomes an integer sentinel and an energy partition among the cell's particles (R2 by thermal mass, the remainder to a defined particle).
12. Emergent-not-rules against advect's extra terms: the Atwood SINK boost (added 2026-04-08, commit 5c9bfe0, to break a meta-stable equilibrium the variable-density Jacobi left), the −3 g clamp, the 3-of-4 cardinal rule and the conditional drag. Which are physics and which float-era patches is R5's question asked of the solver.

## 3. Decisions only the author can make

**D1. Solver rate.** Options: (a) a fixed count of substeps per tick, run two per physics frame at 60 Hz (12 of 1/120 s per tick, the tuned dt), the tick the readback and replay unit, frames display only; (b) a burst of N substeps at the tick boundary, nothing between ticks, so liquid steps at 10 Hz like powder; (c) 6 or 16 per tick for a per-frame or shift-friendly dt. Tradeoffs: (a) keeps the shaders' tuning and shows 60 Hz motion, which is what "momentum matters for the feel" (exact 9.2) buys, and leaves the inputs tick-stamped since the physics frame count per tick is fixed (`cells_sandbox.gd:16, 86-95` already ticks every sixth physics frame) at about 684 dispatches and 6 syncs per tick; (b) is cheapest and simplest to hash but makes liquid visibly stutter against the 60 Hz bodies; 6 per tick doubles dt and halves the speed cap (the blob splintering of a86fa02), 16 per tick is a shift but 2.67 per frame. Recommendation: (a), 12 per tick with dt as "divide by 12" in the law, and the cap stated in cells per tick (10). The FLIP ratio 0.95 stays; momentum lives on the particles, not the grid.

**D2. Particles per cell and the amount unit.** Options: (a) 8 per cell, each a fixed `FRAC_ONE / 8` with no amount field (core 4.3 as written): edits are whole particles, chemistry consumes in eighths; (b) 8 per cell as the target density plus an `amount` per particle in `FRAC_ONE` quanta, spawned at `FRAC_ONE / 8`: mass and the merge sum amounts, an edit scales amounts (order-free), a particle at amount 0 is compacted; (c) 16 per cell against stippling, at twice the p2g and buffer cost. Tradeoffs: (a) is the simplest struct and hash but needs a fractional remainder the exact design has no home for (tension 6); (b) makes "the giver keeps the remainder" work on the solver side and lets the chemistry consume millionths, at the cost of a fourth int in the struct and a fill fraction replacing the count in classify (fill ≥ `FRAC_ONE / 2` for FLUID, against `LIQ_MIN_Q` = `FRAC_ONE / 8` for "holds liquid" in the cell world: two thresholds to reconcile). Recommendation: (b), and amend core 4.3 accordingly; keep 8 as the density correction's target.

**D3. Pressure grid resolution.** Options: 1:1 with the 96 × 72 cells; 2× (192 × 144) with particles merged to the coarse cells; a multiplier constant fixed at 1 for the first build. Tradeoffs: 1:1 keeps one grid (core 2), a trivial merge, a small twin and a 1-cell-blocky surface that matches the aesthetic; 2× smooths flow at four times the Jacobi cost (cheap on the GPU) but complicates the velocity readback, the mask and the twin fourfold. Recommendation: 1:1, with the multiplier named in the design and pinned at 1.

**D4. The free-surface handoff and the edit protocol.** Options: (a) core 6.5.6 as written, CPU-decided at the tick, the edit one tick late (tension 7); (b) GPU-side conversion: a gas particle that enters a non-fluid cell is counted (amount, energy) into a per-cell "escaped" sum read back with the merge and booked into the atmosphere by the handoff pass, so ownership changes where the particle is; (c) a confirm-then-credit protocol for every absolute transfer: the edit says "remove up to N of s in cell c", the GPU reports what it removed and its energy in the next readback, and only then does the cell world credit the atmosphere or the powder; matter is in flight for one tick and the books close exactly. Tradeoffs: (a) breaks G2; (b) is exact and immediate but moves an ownership decision onto the GPU and needs the same for sediment rest, which is a CPU rule (speed under `REST_SPEED` over an obstacle); (c) keeps every ownership decision in the cell world at the cost of a one-tick delay and two more readback fields per slot. Recommendation: (c) as the general edit protocol, with (b) for bubbles only if the one-tick overshoot above the surface (1.6-3 cells, physically what a burst does) reads badly in play.

**D5. The CPU twin.** Options: (a) a GDScript reference of every stage, 1:1 with the GLSL (same names, same chains), unit-tested headless on tiny grids with hand-derived quanta, plus one small full-pipeline scene (about 16 × 12, 200 particles, 20 ticks) with a golden hash; the 96 × 72 parity run is a windowed probe like `gpu_integer.gd`; (b) a full twin that runs the 96 × 72 goldens in the suite (12 substeps at 9.2 + 5 ms is about 170 ms per tick, so 100 ticks is 17 s against a suite of 35 s today); (c) no twin, GPU tests only (fails S6 and leaves the suite blind headless, since the integration runner skips without a device). Recommendation: (a); the twin must also assert at every store that the value fits int32 (T3), since GDScript's 64 bits would hide a wrap the GPU suffers.

**D6. What "exact" means for the GPU parity.** Options: (a) bit-identical particle and grid buffers after every substep (a debugging mode with a readback per substep); (b) an identical state hash at every tick boundary, the substep order inside a tick fixed; (c) goldens only. The hash needs a fixed particle order: either index order with a deterministic compaction (prefix sum, or none on the GPU and a CPU compaction at the boundary when holes exceed a count) or a canonical order (sort by cell, substance, pos, vel, energy at hash time). Recommendation: (b) as the contract, (a) as the harness's switch; index order with prefix-sum compaction at the boundary; the hash computed on the CPU from a particle-buffer readback only when asked (determinism tests, saves), never per tick.

**D7. First acceptance scenario.** Options: (a) a poured column settling flat: a 5-wide stream from the top into the empty vessel for N ticks, asserting conservation to the quantum per substance and energy, every particle inside the vessel, the surface row as an integer fact (the count of cells at fill ≥ `FRAC_ONE / 2` in the top liquid row), and a committed hash; (b) the bubble spike as a test (needs the handoff first); (c) mercury through water (depends on D9). Recommendation: (a), plus "a sealed box of water at rest stays at rest" as the P5 scene: after K ticks every velocity is 0 and the hash repeats, or the design says why not (D8).

**D8. Sleeping.** Options: (a) liquids never sleep: chunks with solver portions stay awake (core 6.7 as written), the P5 tests exclude them, the idle cost with a pool is measured and accepted; (b) an exact rest rule: a cell whose particles all hold velocity 0 and whose face gradients are 0 skips the integration, exact only if the skipped work is provably a no-op; (c) a velocity dead-band, which deletes momentum, not matter, and so is a damping law rather than a dust rule, but must be written as one. Recommendation: (a) for the first build with the cost measured (risk 3), (b) parked with its proof obligation.

**D9. Which advect terms survive.** Keep as physics in integer rationals: gravity, the variable-density projection, the density correction, viscosity, extrapolation, the free surface. Decide: the Archimedes RISE term with its 3-of-4 rule and −3 g clamp (the spike's bubbles depend on it); the Atwood SINK boost (an explicit symmetry breaker); the density-and-speed-conditional drag; the thermal factor (becomes `tau`, exact 4.3). Recommendation: carry RISE and drag, drop the SINK boost unless a mercury-on-water probe in the float solver with `SINK_BOOST_K` 0 shows it never sorts (a one-constant change, windowed, half an hour), since integer floors give a different noise floor than float did.

**D10. Two smaller open items.** The device: keep the local `RenderingDevice` for the first build (parity harness, windowed tests, no render-thread coupling) and send the per-frame cell texture through the CPU until the renderer work lands, or move to the main device now for `Texture2DRD`. Obstacle granularity: whole-cell obstacles now (the static mask plus settled powder, bodies as the body design delivers them), with the sixteenths of exact 9.4 as a later change to advect's wall test, which will change the golden hashes when it lands.

## 4. Risks and unknowns, ranked, with the cheapest probe

1. **The integer variable-density Jacobi with an 800:1 contrast.** Bubbles put 1/rho ratios near 1667 into a 40-iteration solve where every term floors; overflow, bias or a stalled solve shows as creeping pools or bubbles that stop. Probe: a GDScript twin of `pflip_jacobi.glsl` and `pflip_gradient.glsl` on a 16 × 16 water column with one gas cell, 40 iterations, against a float64 reference; print the residual divergence, max |p| and the drift over 100 substeps (headless, half a day: `godot --path . --headless --script tests/perf/liquids/jacobi_int_probe.gd`). Derive the pressure scale bound on paper first.
2. **Readback cost per tick.** The merge (4 slots × about 8 ints per cell is about 884 KB), the velocity (55 KB) and, on save or hash, the particle buffer (55k × 48 B = 2.6 MB) against the 2 ms boundary budget; REPORT 20 only measured 27 KB. Probe: extend `gpu_integer.gd` section (c) with `buffer_get_data` of 256 KB, 1 MB and 4 MB, windowed, one hour.
3. **P5 with a pool that never sleeps.** The heat, powder and gas passes visit every chunk with liquid every tick. Probe, no solver needed: a `gas_probe.gd`-shaped headless script that paints `OWNER_LIQUID` water into rows 40-70 of the vessel, marks those chunks changed every tick and times 100 ticks; a second one in the twin: a sealed 8 × 8 box with 64 particles, count the ticks until the hash repeats, if ever (half a day both).
4. **Hidden order dependence.** `atomicMin` claims, kills by "first N", compaction. Probe once a pipeline exists: run a scene twice on Metal and once under `--rendering-driver vulkan` (REPORT's method) and compare hashes; before that, a design review against P3 line by line.
5. **The 64-by-32 division routine.** Wrong by one at an edge is a parity failure. Probe: add a (hi, lo) / d case set to `int32_ops.glsl` and `gpu_integer.gd` against `FixedMath.mul_div`, the 4096-pair harness as the template, two hours windowed.
6. **int32 wrap in the p2g accumulators.** Silent (exact 3.2). Probe: the scale budget on paper for the chosen weight scale, then a twin range test driving 64 particles at the cap into one face.
7. **The 4 × 4 coupling will change advect later** (D10), and the manual checklist of the integer build (`doc/notes/2026-11-02-manual-checklist-integer-build.md`) is still open, so the liquids build stands on an unchecked sandbox.

## 5. Proposed opening

Start with the rate, because every other number hangs on it: "Between two ticks, does the liquid advance in a fixed number of substeps run two per physics frame so the player sees 60 Hz motion, or in one burst at the tick like the powder? And if it runs between ticks, do we agree the tick stays the only point where the state is read back, hashed, saved and edited?" The answer fixes the velocity unit (cells per tick), the substep count (S2), the CFL cap, the readback cadence and budget, what "exact" means for T8, and whether the free-surface handoff can wait a tick; the amount unit (D2) is the natural second question, since it decides the particle struct and the edit protocol (D4) together.
