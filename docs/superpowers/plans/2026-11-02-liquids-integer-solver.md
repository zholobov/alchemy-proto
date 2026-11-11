# Liquids: Integer Solver and Bridge Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Liquids run as integer PIC/FLIP particles on the GPU with a GDScript twin as the reference, and cross into the cell world at every tick through a bridge whose books close to the quantum, so that water pours from a spigot, sloshes, settles, layers under mercury, carries bubbles and sediment, and replays to the same hash on any machine.

**Architecture:** The twin is built first, one stage class per GLSL stage, with hand-derived law tests on grids of a few cells; the bridge is built against the twin headless, so the whole cell-world side (build, apply, handoffs, inputs, scenarios, determinism) is in the unit suite before a shader exists. The GPU solver is then a transcription of the twin, stage group by stage group, each group gated by a per-stage parity harness, and the 96x72 scenarios run windowed on both. The legacy float solver and its scene stay untouched until plan 4.

**Tech Stack:** Godot 4.6.2, GDScript, integer compute GLSL on a local `RenderingDevice`, headless unit runner `tests/unit/run_unit_tests.gd`, windowed integration runner `tests/integration/run_integration_tests.gd`, probes under `tests/perf/`.

**Spec:** `docs/superpowers/specs/2026-11-02-liquids-design.md` (the design, "design" below; its section numbers are cited as design 6.3 etc.). Binding above it: `docs/superpowers/specs/2026-10-20-exact-arithmetic-design.md` ("exact") and `docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md` ("core"). The recon with pointers into the float solver: `doc/notes/2026-11-02-liquids-brainstorm-prep.md`.

## Global Constraints

- GDScript only; one class per file; never `@warning_ignore`. The suite runs clean under `godot --path . --headless -d --script tests/unit/run_unit_tests.gd` after every task (`-d` prints the analyzer warnings; a warning is a failure). Import after adding scripts: `godot --headless --import --path .`.
- Scales (exact 4.1): `FRAC_ONE = 2^20`, `ENERGY_ONE = 2^14`, `TEMP_ONE = 2^16`, `POS_ONE = 2^16`, `TICK_HZ = 10`; new here (design 4): `SUBSTEPS_PER_TICK = 12`, `WEIGHT_ONE = 2^16`, `INV_RHO_SHIFT = 16`, pressure in water-velocity quanta (Task 1 pins every constant).
- Integers everywhere in `src/liquids/`, `src/cells/` and `src/shaders/liquids/`: no `float`, `vec`, `double`, float literal, `randf`, `randi`, `RandomNumberGenerator` or Godot float helper in the update path (exact P8, T5; design 2's anti-goals). The static guard walks both source directories and the liquids shaders (Task 17). Display code (`cell_renderer.gd`, `cell_inspector.gd`, `cells_sandbox.gd`) is allowlisted as today.
- Every stored value fits int32 and every intermediate is one `umulExtended`/`imulExtended` product, a 64-bit sum kept as two words, or the 64-by-32 division (design B1, B6); signed quantities divide by orienting first, never shifted while negative (B5); non-negative operands elsewhere (exact D1); `FixedMath.mul_div` for multiply-then-divide on the CPU (D4); the giver keeps the remainder (R1); energy follows fine thermal mass (R2); nothing is deleted (R3); rates are integer rationals per substep (R4).
- Reproducibility (exact P1 to P8, design 8): no wall time, frame delta or mouse state in a pass; `FixedMath.hash32` is the only random source; iteration in index order with documented tie-breaks; sleeping and skipping are exact no-ops with vacuity guards in their tests; the save is integer arrays; `state_hash` is FNV-1a 64 in a fixed order.
- Shader-readiness (exact S1 to S6): every stage is a dispatch over work units that share no writes (particles, cells, faces, or one edited cell for a serial walk); fixed iteration counts; integer order-free reductions by atomic add; scratch sized once; the twin is the reference and the GPU matches it bit for bit (T8).
- Tests are equalities on integers; every expected quantum in a law test is derived by hand in the test's comment (exact T1); scenario tests assert ledgers, structural facts and hashes "pinned by replay" (T1, T4); every rule of the design gets a row in `tests/COVERAGE.md` (T6, Task 24). The windowed tests print a counted `SKIP` line headless, never a silent pass.
- Substances are data: `viscosity_ppm` is read from the `.tres` resources (it already exists on `SubstanceDef`); no substance-specific branch anywhere.
- Commit messages end with the two trailers the session uses; never push. Work in place on the feature branch cut from `experiment/blocky-grid`.

## Review Focus

- A particle whose amount chemistry or a remove has driven to 0 but whose energy was not zeroed before compaction, losing energy: pinned by `apply_remove_dead_particle_gives_all` in Task 10.
- An edit queued for a cell the merge read as empty (its particles all moved out in the substeps between the readback and the queue): under the design's order nothing moves between them, but a stale held readback could; pinned by `bridge_apply_targets_merge_particles` in Task 13.
- A spigot aimed into a wall, off the grid or at `rate_q` 0, and a spigot event replayed from the log: pinned by `spigot_into_wall_spawns_nothing` and `inputs_spigot_replay` in Task 15.
- A cell with no free slot for a merge portion (six slots taken by air, powder, solutes and three liquid substances): the build must log and drop nothing; pinned by `bridge_build_overflow_logged_nothing_dropped` in Task 12.
- The 64-bit accumulator carry on the GPU when a low word crosses 2^32 with a negative term (two's complement across words): pinned by `gpu_liquid_math` section (f) in Task 2 and the range row `p2g_accumulator_32_at_cap` in Task 3.

---

## Phase A: foundations

### Task 1: Data column, fixture and constants

**Files:**
- Modify: `src/cells/cell_props.gd` (`add_ppm`, `from_substances`)
- Create: `src/liquids/liquid_constants.gd`
- Modify: `tests/unit/cell_test_helpers.gd` (`make_props`, a `MERCURY` id)
- Test: `tests/unit/test_cell_props.gd`, `tests/unit/test_substance_data.gd`, create `tests/unit/test_liquid_constants.gd`

**Interfaces:**
- Produces: `CellProps.viscosity_q: PackedInt64Array` (FRAC quanta, `from_ppm`); `add_ppm(..., p_permeability_ppm: int, p_viscosity_ppm: int = 0) -> int` (the new parameter last, defaulted, so every existing call stands); `CellTestHelpers.MERCURY := 8` added to the fixture by `add_ppm("Mercury", LIQUID, 13_500_000, 33_000, 300_000, 1_000_000, Color(0.78, 0.8, 0.85), 1_000_000, 150_000)`, water's fixture viscosity 300_000, every other fixture substance 0.
- Produces: `class_name LiquidConstants` with exactly these, each with its derivation in a comment:
  `SUBSTEPS_PER_TICK := 12`; `PARTICLE_WORDS := 16`; word offsets `W_POS_X 0, W_POS_Y 1, W_VEL_X 2, W_VEL_Y 3, W_SUBSTANCE 4, W_KIND 5, W_AMOUNT 6, W_ENERGY 7, W_SOLUTE_A 8, W_SOLUTE_AMT_A 9, W_SOLUTE_B 10, W_SOLUTE_AMT_B 11, W_CARRY_X 12, W_CARRY_Y 13, W_RESERVED_0 14, W_RESERVED_1 15`; `VEL_CAP_Q := 655_360`; `GRAVITY_SUBSTEP_Q := 3276` ((60 * 65_536) / (10 * 10 * 12) = 3276.8, floor); `WEIGHT_SHIFT := 16`, `WEIGHT_ONE := 65_536`; `INV_RHO_SHIFT := 16` (`inv_rho = (FRAC_ONE << 16) / rho`; water 65_536, mercury 4854, steam 109_251_950; four steam weights sum to 437_007_800, under 2^31); `FLUID_FILL_Q := 524_288`; `FLIP_NUM := 19`, `FLIP_DEN := 20`; `P_SETTLE_Q := 1`; `MERGE_SLOTS := 4`; `MERGE_ABOVE := 16`; `SPLIT_BELOW := 4`; `SPLIT_OFFSET_Q := 8192`; `SPAWN_AMOUNT_Q := 131_072`; `TYPE_AIR := 0`, `TYPE_FLUID := 1`, `TYPE_WALL := 2`; `KIND_*` re-exported from `CellWorld`; and the builder's, with a starting value and the probe that pins them named in the comment: `JACOBI_ITERATIONS := 40`, `REST_SPEED_Q := 655`, `DENSITY_STIFFNESS_Q := 32_768`, `SPIGOT_SPREAD_Q := 104_858` (a tenth), `EROSION_K_Q := 52_428` (8 cells per second as POS_ONE per tick, floor of 52_428.8), `EROSION_RATE_TICK_Q := 52_428` (half a cell per second per tick, FRAC).

- [ ] **Step 1: Write the failing tests**

In `test_cell_props.gd`: `props_viscosity_column`: `make_props().viscosity_q[WATER] == 314_572` (floor of 300_000 * 2^20 / 10^6), `[MERCURY] == 157_286`, `[SAND] == 0`, and the column has `size()` entries. In `test_substance_data.gd`: `substance_data_viscosity_loaded`: `CellProps.from_substances(SubstanceRegistry.substances)` gives `viscosity_q[id_of("Water")] == 314_572` and `[id_of("Mercury")] == 157_286`. In `test_liquid_constants.gd`: `liquid_constants_pinned` asserting every fixed value above by equality; `liquid_range_pressure_bound` (design B4, T3): with `rho_hg = 13_500_000 * 2^20 / 10^6` (floor, 14_155_776) and `inv_rho_hg = (FRAC_ONE << 16) / rho_hg` (4854), the per-row hydrostatic pressure `(GRAVITY_SUBSTEP_Q << 16) / inv_rho_hg` (44_230), times 72 rows (3_184_560), times 4 for a splash (12_738_240) is under 2^31; `inv_rho_steam = (FRAC_ONE << 16) / 629` (109_251_950) times 4 (437_007_800) is under 2^31; `inv_rho_steam * 12_738_240` is under 2^63. (`FRAC_ONE << 16` is 2^36, so the twin forms these as `LiquidMath.udiv64_32(16, 0, rho)`, the GPU's form.)

- [ ] **Step 2: Run them to verify they fail**

Run: `godot --path . --headless -d --script tests/unit/run_unit_tests.gd` (after `godot --headless --import --path .`). Expected: the four new names FAIL (missing column, missing class).

- [ ] **Step 3: Implement**

`add_ppm` appends `FixedMath.from_ppm(p_viscosity_ppm)` to `viscosity_q`; `from_substances` passes `d.viscosity_ppm`; the fixture gains mercury and the viscosities; `liquid_constants.gd` as listed.

- [ ] **Step 4: Run the suite; expected all PASS, count 308.**

- [ ] **Step 5: Commit** `feat(liquids): viscosity column, mercury fixture and the solver's constants`

### Task 2: The 64-by-32 division and the shared integer routines, twin and GLSL

**Files:**
- Create: `src/liquids/liquid_math.gd`, `src/shaders/liquids/liquid_math.glslinc` (created as `liquid_math.glsl` and renamed on 2026-11-11, Task 17's fix round 1: Godot imports every `.glsl` as a shader file, and an include, which holds no stage, was an import error; `.glslinc` is an extension no importer claims), `tests/perf/exact_arith/gpu_liquid_math.gd`
- Modify: `tests/perf/exact_arith/REPORT.md` (a section for the routine's run)
- Test: create `tests/unit/test_liquid_math.gd`

**Interfaces:**
- Produces `class_name LiquidMath`, static, every function the twin of a GLSL function of the same name in `liquid_math.glslinc`: `udiv64_32(hi: int, lo: int, d: int) -> int` (the quotient of the unsigned 64-bit value `hi * 2^32 + lo` by `d`, by 32 rounds of shift-subtract long division on 32-bit words; the caller guarantees the quotient fits 32 bits, which the twin asserts); `umod64_32(hi, lo, d) -> int`; `mul_div_u(a: int, b: int, c: int) -> int` (`umulExtended` then `udiv64_32`); `div_oriented(num: int, den: int) -> int` (`sign(num) * (|num| / den)` for `den > 0`, B5); `mul_div_oriented(a, b, c)`; `add64(hi_a, lo_a, hi_b, lo_b) -> PackedInt32Array` (two's complement 64-bit add across words with carry, the result as `[hi, lo]`); `mul64(a: int, b: int) -> PackedInt32Array` (signed product as `[hi, lo]`, `imulExtended`); `to_i64(hi, lo) -> int` and `from_i64(v) -> PackedInt32Array` for the twin's asserts. All words are held as GDScript ints in `[0, 2^32)` for unsigned and `[-2^31, 2^31)` for signed; the twin asserts the fit at every store (B1).
- The GLSL file carries the same functions on `uint`/`int` and `umulExtended`/`imulExtended`, no `uint64_t`, and a `#[compute]`-free body meant for `#include "liquid_math.glslinc"` splicing by the loader of Task 17.

- [ ] **Step 1: Write the failing tests**

`test_liquid_math.gd`: `liquid_math_udiv_edge_set`: for every `(hi, lo, d)` in the edge set {(0, 0, 1), (0, 1, 1), (0, 0xFFFFFFFF, 1), (0, 0xFFFFFFFF, 0xFFFFFFFF), (0x7FFFFFFF, 0xFFFFFFFF, 0x80000000), (d - 1, 0xFFFFFFFF, d) for d in {3, 0x10000, 0xFFFFFFFF}, (1, 0, 2), (0xFFFF, 0xFFFFFFFF, 0x10000)} the result equals `(hi * 2^32 + lo) / d` in GDScript and `umod64_32` the remainder; `liquid_math_udiv_hashed_pairs`: 4096 pairs drawn by `FixedMath.hash32(7, i, 0, 0)` and `hash32(7, i, 1, 0)` for `(hi, lo)` with `d = hash32(7, i, 2, 0) | 1` and `hi` reduced below `d` (so the quotient fits), equal to the GDScript quotient; `liquid_math_mul_div_matches_fixed_math`: `mul_div_u(a, b, c) == FixedMath.mul_div(a, b, c)` over 1024 hashed triples with `a, b < 2^31`, `c >= 1`, `a * b / c < 2^32`; `liquid_math_oriented_mirror`: `div_oriented(-7, 2) == -3 and div_oriented(7, 2) == 3`, `mul_div_oriented(-1000, 19, 20) == -950`, `div_oriented(-1, 2) == 0`; `liquid_math_add64_carry`: `add64(0, 0xFFFFFFFF, 0, 1) == [1, 0]`, `add64(0, 5, -1, 0xFFFFFFFD) == [0, 2]` (5 + (-3)), `add64(0, 1, -1, 0xFFFFFFFE) == [-1, 0xFFFFFFFF]` (1 + (-2) = -1).

- [ ] **Step 2: Run to verify they fail** (class missing).

- [ ] **Step 3: Implement `liquid_math.gd` and `liquid_math.glslinc`**, the GDScript a word-for-word twin of the GLSL's loop (the same 32 rounds, the same carry tests), so a later divergence is a transcription error and nothing else.

- [ ] **Step 4: Run the suite; expected PASS.**

- [ ] **Step 5: Write the windowed GPU probe** `tests/perf/exact_arith/gpu_liquid_math.gd` after `gpu_integer.gd`'s shape: it splices `liquid_math.glslinc` into a driver kernel, runs the edge set, the 4096 hashed pairs and 1024 `add64` carry cases including the negative-term carry of Review Focus item 5 (section (f)), compares every word with `LiquidMath` on the CPU under the default driver and under `--rendering-driver vulkan`, and prints `RESULT liquid_math: <n> of <n> equal | driver <name>`. Run it both ways: `godot --path . -d --script tests/perf/exact_arith/gpu_liquid_math.gd` and with `--rendering-driver vulkan`. Expected: every comparison equal on both. Record the two RESULT lines in `REPORT.md` under a new heading "Probe 4: the liquids' 64-by-32 routine (gpu_liquid_math.gd, windowed)".

- [ ] **Step 6: Commit** `feat(liquids): LiquidMath and liquid_math.glsl, the 64-by-32 division with its edge set and GPU probe`

### Task 3: The twin's state, the cell lists and stages 1 to 3

**Files:**
- Create: `src/liquids/liquid_state.gd`, `src/liquids/twin/stage_clear.gd`, `src/liquids/twin/stage_cell_lists.gd`, `src/liquids/twin/stage_p2g.gd`, `src/liquids/twin/stage_normalise.gd`, `tests/unit/liquid_test_helpers.gd`
- Test: create `tests/unit/test_liquid_state.gd`

**Interfaces:**
- Produces `class_name LiquidState` (`_init(p_width: int, p_height: int, p_sub_cap: int)`): `width`, `height`, `cell_count`, `sub_cap` (the number of substance ids, `props.size()`); `particles: PackedInt32Array` (`live * PARTICLE_WORDS`, the byte layout the GPU buffer uses), `live: int`; faces `u`, `v`, `u_old`, `v_old: PackedInt32Array` (`(width + 1) * height` and `width * (height + 1)`, `u` indexed `y * (width + 1) + x` for the face left of cell `(x, y)`, `v` indexed `y * width + x` for the face above cell `(x, y)`; y grows downward, `v` positive downward); accumulators `acc_u_lo, acc_u_hi, acc_u_w, acc_v_lo, acc_v_hi, acc_v_w: PackedInt32Array` (per face; `lo` unsigned word, `hi` signed carry word, `w` the weight sum); per cell `cell_amount_liquid, cell_amount_all, cell_mass, cell_energy_lo, cell_energy_hi, fill_liquid, fill_all, mass, rho, inv_rho, type, obstacle, div, p, p_next: PackedInt32Array`; `cell_start: PackedInt32Array` (`cell_count + 1`) and `cell_particles: PackedInt32Array` (`live`) (the per-cell particle lists, each cell's run in particle-index order); `changed: PackedInt32Array` of two flags and `flag: int` (the index of the flag the current substep writes); `substance_density, substance_viscosity, substance_capacity: PackedInt32Array` (`sub_cap` entries, the substance table the GPU uploads: `density_q`, `viscosity_q`, `heat_capacity_q`); `escaped_amount, escaped_energy_lo, escaped_energy_hi: PackedInt32Array` (`cell_count * sub_cap`); the spigot and merge fields are added by Tasks 8 and 10. Accessors `particle(i: int, word: int) -> int`, `set_particle(i, word, value)` (asserts the int32 fit), `u_index(x, y)`, `v_index(x, y)`, `cell_of_particle(i) -> int` (`pos >> POS_SHIFT` each axis), `append_particle(words: PackedInt32Array) -> int`.
- Produces stage classes, each `static func run(s: LiquidState) -> void`: `LiqClear` (zeroes the accumulators, the per-cell sums, the escaped sums and the next changed flag; stage 1), `LiqCellLists` (counting sort of the live particles by cell into `cell_start`/`cell_particles`, each cell's run then sorted ascending by particle index; the GPU's formulation of Task 21 does the same per cell), `LiqP2g` (stage 2: for every particle, bilinear weights to the four `u` faces and four `v` faces of its staggered cells, `w = (fx * fy) >> WEIGHT_SHIFT` with `fx, fy` the `POS_ONE` fractions, added to `acc_*_lo/hi` as `vel * w` through `LiquidMath.mul64` and `add64` and to `acc_*_w`; amount, mass `(amount * density_q) >> 20` and energy to the cell's sums, energy as two words; particles in `AIR` cells contribute too, design 6.2), `LiqNormalise` (stage 3: face velocity `= LiquidMath.div_oriented` of the 64-bit sum by `acc_w` through `udiv64_32` on the magnitude, 0 where `acc_w == 0`; per cell `fill_liquid = cell_amount_liquid`, `fill_all = cell_amount_all`, `mass`, `rho = mul_div_u(mass, FRAC_ONE, fill_all)` (0 when `fill_all == 0`), `inv_rho = (FRAC_ONE << INV_RHO_SHIFT) / rho` (0 when `rho == 0`), `type = TYPE_WALL` where `obstacle == 1`, else `TYPE_FLUID` where `fill_all >= FLUID_FILL_Q`, else `TYPE_AIR`).
- Produces `class_name LiquidTestHelpers`: `state(w: int, h: int) -> LiquidState` with the fixture's substance table (`CellTestHelpers.make_props()`), a wall border (`obstacle` 1 on the outer ring); `add(s, x_q, y_q, vx, vy, sub, kind, amount, energy) -> int` (appends a particle, solutes 0, carries 0); `props()`.

- [ ] **Step 1: Write the failing tests**

`test_liquid_state.gd`: `state_layout_sizes` (array sizes for a 6x4 state: `u` 28, `v` 30, `cell_count` 24, `escaped_*` `24 * 9`); `state_set_particle_rejects_wrap` (`set_particle` with `2^31` fails its assert: the test checks the twin's guard by a helper that returns false on a wrapped store); `cell_lists_index_ordered` (particles appended in cells 3, 1, 3, 1 give `cell_start[1] = 0, cell_start[2] = 2`, `cell_particles = [1, 3, 0, 2]`); `p2g_weights_exact` (one water particle at `(1 * POS_ONE + 16_384, 1 * POS_ONE + 49_152)` with `vx = 1000`, `vy = 0`, amount `SPAWN_AMOUNT_Q`, on a 4x4 state: the four `u` weights are 12_288, 4096, 36_864, 12_288 (the products `(65_536 - 16_384) * (65_536 - 49_152) >> 16` and so on, derived in the comment; their sum 65_536), and the four accumulators hold `1000 * w` with `hi` 0; `acc_u_w` sums to 65_536 over the four faces; `cell_amount_all[cell(1, 1)] == 131_072`, `cell_mass == 131_072` (water density 2^20), `cell_energy_lo` the energy given); `p2g_accumulator_32_at_cap` (design B3, T3: 32 particles at `vx = VEL_CAP_Q` placed so one face takes weight 65_536 from each: the face's two words equal `LiquidMath.from_i64(32 * 655_360 * 65_536)`, 1_374_389_534_720, `hi == 320`); `p2g_energy_two_words` (16 particles each with energy 2^28 in one cell: `cell_energy_lo == 0`, `cell_energy_hi == 1`, the per-cell energy sum crossing 2^32 as design B3 allows for a tick of overfill); `normalise_face_division` (from `p2g_weights_exact`'s state the face with weight 65_536 reads velocity 1000 exactly; a face with `acc_w == 0` reads 0; a negative velocity -1000 gives -1000, mirror); `normalise_two_fills_bubble` (design question 2: a cell with 7 water particles of `SPAWN_AMOUNT_Q` and one steam particle of `SPAWN_AMOUNT_Q`: `fill_liquid == 917_504`, `fill_all == 1_048_576`, `mass == 917_504 + ((131_072 * 629) >> 20) == 917_582`, `rho == 917_582`, `inv_rho == (2^36) / 917_582 == 74_891`, `type == TYPE_FLUID`; a cell of 3 water particles is `TYPE_AIR`; a wall cell is `TYPE_WALL` whatever it holds).

- [ ] **Step 2: Run to verify they fail.**

- [ ] **Step 3: Implement the state, the helpers and the four stage classes.**

- [ ] **Step 4: Run the suite; expected PASS.**

- [ ] **Step 5: Commit** `feat(liquids): LiquidState, the cell lists and the twin's stages 1 to 3`

## Phase B: the twin's laws

### Task 4: Stages 4 to 7: wall zero, save, gravity, divergence with the density correction

**Files:**
- Create: `src/liquids/twin/stage_wall_zero.gd`, `stage_save_vel.gd`, `stage_gravity.gd`, `stage_divergence.gd`
- Test: create `tests/unit/test_liquid_stages_grid.gd`

**Interfaces:**
- Consumes: `LiquidState`, `LiquidTestHelpers`.
- Produces: `LiqWallZero.run(s)` (a `u` or `v` face with no `TYPE_FLUID` cell on either side, or a `TYPE_WALL` cell on either side, is set to 0; design 6.1 stages 4 and 12), `LiqSaveVel.run(s)` (`u_old`, `v_old` copies), `LiqGravity.run(s)` (every `v` face with a `TYPE_FLUID` cell on either side and no wall side adds `GRAVITY_SUBSTEP_Q`), `LiqDivergence.run(s)` (per `TYPE_FLUID` cell `div = u[right] - u[left] + v[below] - v[above]`, then `div -= ((fill_all - FRAC_ONE) * DENSITY_STIFFNESS_Q) >> 20` when `fill_all > FRAC_ONE`; 0 for other cells).

- [ ] **Step 1: Write the failing tests**

`wall_zero_faces` (a 4x3 interior with one FLUID cell at (1, 1): its four faces keep their values, a face between two AIR cells is zeroed, a face against the wall ring is zeroed even with a FLUID side), `save_vel_copies`, `gravity_quantum` (a FLUID cell's two `v` faces each gain exactly 3276; an AIR cell's gain nothing; after 12 substeps a face holds 39_312), `divergence_signs` (a 1x3 FLUID row with `u` between cells 0 and 1 at 1000 and all else 0: `div[0] == 1000`, `div[1] == -1000`, `div[2] == 0`), `divergence_density_correction` (a FLUID cell with `fill_all == 1_179_648` (9 particles of `SPAWN_AMOUNT_Q`) and zero faces: `div == -((131_072 * 32_768) >> 20) == -4096`; at `fill_all == FRAC_ONE` no correction).

- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run; PASS.**

- [ ] **Step 5: Commit** `feat(liquids): twin stages 4 to 7`

### Task 5: Stages 8 and 9: the variable-density Jacobi and the gradient

**Files:**
- Create: `src/liquids/twin/stage_jacobi.gd`, `src/liquids/twin/stage_gradient.gd`
- Test: create `tests/unit/test_liquid_pressure.gd`

**Interfaces:**
- Produces: `LiqJacobi.run(s, iterations: int)`: `iterations` sweeps, ping-pong `p`/`p_next`, starting from the `p` the previous call left (design 6.3). Per `TYPE_FLUID` cell: over the four neighbours, a `TYPE_FLUID` neighbour contributes `w_n = (inv_rho_c + inv_rho_n) / 2` and `w_n * p_n`; a `TYPE_AIR` neighbour contributes `w_n = inv_rho_c` and `p = 0`; a `TYPE_WALL` neighbour is skipped; `p_new = (Σ w_n p_n - (div << INV_RHO_SHIFT)) / Σ w_n`, the numerator a 64-bit sum by `LiquidMath.mul64` and `add64`, the division `div_oriented` through `udiv64_32` on the magnitude; a non-fluid cell has `p_new = 0`. The write keeps the current value when `|p_new - p_cur| <= P_SETTLE_Q`. After the sweeps `p` holds the result (an odd count ends in `p_next`, copied back). `LiqGradient.run(s)`: every `u` face with a FLUID side and no wall side subtracts `((p_right - p_left) * inv_rho_face) >> INV_RHO_SHIFT` with `inv_rho_face = (inv_rho_left + inv_rho_right) / 2` (an AIR side contributes `p = 0` and its own `inv_rho` as the face's), the product by `mul64` and the shift as an oriented division by 65_536; `v` faces likewise with `p_below - p_above`.

- [ ] **Step 1: Write the failing tests**

`jacobi_two_iterations_three_cells` (a 3x1 interior: cells c0, c1 water `TYPE_FLUID` with `inv_rho` 65_536, c2 `TYPE_AIR`, walls elsewhere; `u` between c0 and c1 is 1000, all else 0; `div = [1000, -1000, 0]`; from `p = 0`: iteration 1 gives `p = [-1000, 500, 0]` (c0: `(0 - 1000 * 65_536) / 65_536`; c1: neighbours c0 at `w` 65_536 and the air cell at `w` 65_536, `(0 + 1000 * 65_536) / 131_072`), iteration 2 gives `[-500, 0, 0]`; the test asserts `p` after `run(s, 2)`); `jacobi_warm_start` (`run(s, 1)` twice equals `run(s, 2)` once); `jacobi_settle_fixed_point` (from the converged state of a 2-cell column the next `run(s, 40)` leaves `p` identical: with `P_SETTLE_Q` 1 a write within one quantum keeps the current value); `jacobi_wall_skipped_air_zero` (the counts of contributing neighbours in `jacobi_two_iterations_three_cells` are 1 and 2); `jacobi_mirror` (the 3x1 scene mirrored left to right gives mirrored `p` and negated `u`, exact); `gradient_three_cells` (after the two iterations above, the gradient leaves `u` between c0 and c1 at `1000 - ((0 - (-500)) * 65_536 >> 16) == 500` and the face between c1 and the air cell at 0); `gradient_variable_density` (water at `inv_rho` 65_536 beside mercury at 4854 with `p` 0 and 10_000: the face subtracts `(10_000 * 35_195) >> 16 == 5370`, `35_195` the mean weight).

- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run; PASS.**

- [ ] **Step 5: Commit** `feat(liquids): twin Jacobi and gradient`

### Task 6: Stages 10 to 12: extrapolation, viscosity, wall zero again

**Files:**
- Create: `src/liquids/twin/stage_extrapolate.gd`, `src/liquids/twin/stage_viscosity.gd`
- Test: create `tests/unit/test_liquid_velocity.gd`

**Interfaces:**
- Produces: `LiqExtrapolate.run(s)`: two passes; in each, a face with no FLUID side (invalid) whose four neighbouring faces of the same orientation include a valid one takes the oriented floor mean of its valid neighbours (`div_oriented(sum, count)`), the pass reading the faces as they were at the pass's start and marking the newly valid faces for the second pass. `LiqViscosity.run(s)`: per `u` face with a FLUID side, `visc_face = (visc_left * fill_left + visc_right * fill_right) / (fill_left + fill_right)` with the cell's `visc` the amount-weighted mean of its particles' `substance_viscosity` (summed in stage 2 as a per-cell `cell_visc_lo/hi` pair the task adds to `LiquidState` and `LiqP2g`; `visc = Σ(amount * viscosity_q) / fill_all`), and `u += (visc_face * laplacian) >> 20` with `laplacian = u_left + u_right + u_up + u_down - 4 u` over the same-orientation neighbours (oriented shift); `v` likewise. Stage 12 is `LiqWallZero.run` again.

- [ ] **Step 1: Write the failing tests**

`extrapolate_mean_of_valid` (an invalid `u` face with valid neighbours 100 and -31 and two invalid: `div_oriented(69, 2) == 34`; a second pass reaches a face two away), `viscosity_laplacian_quanta` (a face at 1000 between water cells (`viscosity_q` 314_572) with neighbours 0: `laplacian = -4000`, `u == 1000 + div_oriented(314_572 * -4000, 2^20) == 1000 - 1199 == -199`, the magnitude 1_258_288_000 / 1_048_576 flooring to 1199), `viscosity_amount_weighted` (a face between a full water cell and a full mercury cell: `visc_face == (314_572 + 157_286) / 2 == 235_929`).

- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run; PASS.**

- [ ] **Step 5: Commit** `feat(liquids): twin extrapolation and viscosity`

### Task 7: Stages 13 and 14: grid to particle, rest, cap, advection

**Files:**
- Create: `src/liquids/twin/stage_g2p.gd`, `src/liquids/twin/stage_advect.gd`
- Test: create `tests/unit/test_liquid_particles.gd`

**Interfaces:**
- Produces `LiqG2p.run(s)`: per particle in a `TYPE_FLUID` cell, `pic` and `old` the bilinear samples of `u`/`v` and `u_old`/`v_old` with the same weights as stage 2 (`Σ w_i u_i >> 16` as an oriented division by 65_536), `delta = pic - old`, `vel = vel + mul_div_oriented(delta, FLIP_NUM, FLIP_DEN) + mul_div_oriented(pic - vel, FLIP_DEN - FLIP_NUM, FLIP_DEN)`; then the rest rule (`|vel_x| < REST_SPEED_Q and |vel_y| < REST_SPEED_Q` sets both to 0, only in a FLUID cell) and the cap (each axis clamped to `±VEL_CAP_Q`). A particle in an AIR cell keeps its velocity (design 6.2). `LiqAdvect.run(s)`: per particle, if its cell is `TYPE_AIR`, `vel_y += GRAVITY_SUBSTEP_Q` (the cap again); per axis `total = vel + carry`, `step = div_oriented(total, SUBSTEPS_PER_TICK)`, `carry = total - step * SUBSTEPS_PER_TICK`; x moves first: if the cell the new x lands in is an obstacle, x is clamped to the current cell's edge nearest the wall (`cell * POS_ONE` or `(cell + 1) * POS_ONE - 1`), `vel_x = 0`, `carry_x = 0`; then y likewise; then the grid clamp; a particle still inside an obstacle (the mask changed) moves to the centre of the nearest open 4-neighbour in the order up, down, left, right, velocity 0.

- [ ] **Step 1: Write the failing tests**

`g2p_flip_blend` (a particle exactly on a `u` face so `pic == u` and `old == u_old`: `u` 1200, `u_old` 1100, `vel_x` 1000 gives `1000 + 95 + 10 == 1105`; the mirror `-1200, -1100, -1000` gives `-1105`), `g2p_rest_rule` (a FLUID-cell particle at `(REST_SPEED_Q - 1, REST_SPEED_Q - 1)` after a zero grid is `(0, 0)`; at `(REST_SPEED_Q, 0)` keeps `x`; an AIR-cell particle keeps its velocity), `g2p_cap` (a grid sample above the cap gives `VEL_CAP_Q`), `advect_carry_exact` (a particle with `vel_x` 100 in open cells moves exactly 100 in 12 substeps and its carry returns to 0; the sequence of steps is 8, 8, 9 repeated; `-100` moves exactly `-100`), `advect_wall_clamp` (a particle at `x = 2 * POS_ONE + 60_000` with `vel_x` 20_000 against a wall at column 3 ends at `3 * POS_ONE - 1` with `vel_x == 0` and `carry_x == 0`; `y` unaffected), `advect_air_gravity` (an AIR-cell particle gains 3276 of `vel_y` per substep; a FLUID-cell one gains none here), `advect_push_out_order` (a particle in a cell just turned obstacle with open cells below and left moves to the centre of the cell below).

- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run; PASS.**

- [ ] **Step 5: Commit** `feat(liquids): twin grid-to-particle and advection`

### Task 8: Stage 15, the changed flag, the substep driver and the spigot

**Files:**
- Create: `src/liquids/twin/stage_surface.gd`, `src/liquids/twin/stage_spigot.gd`, `src/liquids/liquid_solver.gd`, `src/liquids/twin/liquid_twin_solver.gd`
- Modify: `src/liquids/liquid_state.gd` (spigot state, `spigot_amount`, `spigot_energy`, `substeps_run`, `substeps_skipped`)
- Test: create `tests/unit/test_liquid_surface.gd`

**Interfaces:**
- Produces `LiqSurface.run(s)`: a `KIND_GAS` particle whose cell has `fill_liquid < CellWorld.LIQ_MIN_Q` adds its amount and energy to `escaped_*[cell * sub_cap + substance]` and dies (amount and energy set to 0, kind unchanged; design 7.5); every stage sets `s.changed[s.flag] = 1` when it stores a motion value different from the one it read (position, carry, velocity, face, pressure, fill, type, amount; this task adds the test-and-set to every earlier stage's store).
- Produces `LiqSpigot.run(s, tick: int, substep: int, run_seed: int)` (stage 0 of a substep, design 6.7): when `s.spigot.on`, `total = rate_q + carry`, `amount = total / SUBSTEPS_PER_TICK`, `carry = total % SUBSTEPS_PER_TICK`; `n = amount / SPAWN_AMOUNT_Q` particles of `SPAWN_AMOUNT_Q` plus one of `amount % SPAWN_AMOUNT_Q` when that is not 0, each appended at `(x_q, y_q)` with velocity `(vel_x_q, vel_y_q)` plus the perpendicular `(-vel_y_q, vel_x_q)` scaled by `f / FRAC_ONE` with `f = (FixedMath.hash32(run_seed, tick, substep, k) % (2 * SPIGOT_SPREAD_Q + 1)) - SPIGOT_SPREAD_Q` for the k-th particle of the substep (`mul_div_oriented`), kind `KIND_LIQUID`, energy `CellWorld.ambient_energy_of(amount, substance, props)` ported as `LiquidMath`-only arithmetic on the substance table (the same chain: `e_full = ((cap_full * T_AMBIENT_Q) >> 22)` with `cap_full = (density_q * heat_capacity_q) >> 20`, `e = mul_div_u(e_full, fine(amount), fine(FRAC_ONE))`, `fine(a) = (a * density_q * heat_capacity_q) >> 30` as a two-product chain); the particle's substance from the spigot; `spigot_amount` and `spigot_energy` accumulate per tick.
- Produces `class_name LiquidSolver` (the base, every method pushing an error): `setup(width: int, height: int, props: CellProps, run_seed: int) -> void`, `set_obstacles(mask: PackedInt32Array) -> void` (1 per obstacle cell; a change wakes the solver), `apply(edits: LiquidEdits, spawns: Array[Dictionary], spigot: Dictionary, tick_index: int) -> void` (Task 10 fills the twin's), `run_substeps(first: int, count: int) -> void`, `readback() -> BridgeReadback` (Task 10), `state_hash() -> int`, `save() -> Dictionary`, `load(data: Dictionary) -> void`, `live_count() -> int`, `substeps_run() -> int`, `substeps_skipped() -> int`, `readbacks_run() -> int`, `layer_bytes() -> PackedByteArray` (Task 23).
- Produces `class_name LiquidTwinSolver extends LiquidSolver` holding a `LiquidState`; `run_substeps(first, count)` runs, for each substep index `first .. first + count - 1`: the spigot stage, then stages 1 to 15 in the design's order (`LiqClear`, `LiqCellLists`, `LiqP2g`, `LiqNormalise`, `LiqWallZero`, `LiqSaveVel`, `LiqGravity`, `LiqDivergence`, `LiqJacobi(JACOBI_ITERATIONS)`, `LiqGradient`, `LiqExtrapolate`, `LiqViscosity`, `LiqWallZero`, `LiqG2p`, `LiqAdvect`, `LiqSurface`), flipping `s.flag` between substeps; a substep is skipped (counted in `substeps_skipped`) when the previous substep's flag is clear and nothing woke the solver since (`_woken` set by `set_obstacles` on a change, by `apply` when it carried a remove, a spawn or a spigot on, and cleared when a substep runs); the across-tick skip of design 6.4 is `run_substeps` returning at once when `_asleep` (the last substep's flag clear) and not `_woken`, and the spigot off. `spigot` state `{on, x_q, y_q, vel_x_q, vel_y_q, substance, rate_q, carry}` lives in `LiquidState`.

- [ ] **Step 1: Write the failing tests**

`surface_converts_thin_liquid` (a steam particle in a cell with one water particle of `SPAWN_AMOUNT_Q - 1` (under `LIQ_MIN_Q`) converts: `escaped_amount[cell * sub_cap + STEAM] == 131_072`, the energy words equal its energy, the particle's amount 0; in a cell with exactly `LIQ_MIN_Q` of water it stays), `changed_flag_fixed_point` (a 4x4 state with no particles: after one substep the flag is clear; a state with one falling particle sets it), `driver_skip_exact` (a resting state built by hand (one FLUID column with `p` hydrostatic and velocities 0 is not needed: a state with zero particles and `p` all 0 suffices) run 12 substeps with the skip on and with a test switch off gives equal `state_hash` and `substeps_skipped() == 11`), `driver_wakes_on_mask` (`set_obstacles` with a changed mask makes the next substep run), `spigot_schedule_one_cell_per_tick` (`rate_q = FRAC_ONE`, on, aimed `(0, 65_536)` at `(2 * POS_ONE, 2 * POS_ONE)`: 12 substeps append 12 particles of amounts 87_381, 87_381, 87_382 repeated, summing to 1_048_576, `spigot_amount == 1_048_576`, each energy the CPU's `CellWorld.ambient_energy_of(amount, WATER, props)` and `spigot_energy` their sum; `carry` ends 0), `spigot_spread_perpendicular` (with `SPIGOT_SPREAD_Q` and aim `(0, 65_536)` every spawned `vel_x` is within `±6553` (`mul_div_oriented(65_536, 104_858, 2^20)`) and equals `mul_div_oriented(-65_536, f_k, 2^20)` for the hash's `f_k`, `vel_y` 65_536), `spigot_off_spawns_nothing`.

- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run; PASS.**

- [ ] **Step 5: Commit** `feat(liquids): free-surface conversion, the changed flag, the twin driver and the spigot`

### Task 9: Probes 1 and 2 on the twin: the solve at the steam-to-mercury contrast and reachable rest

**Files:**
- Create: `tests/perf/liquids/twin_probe.gd`, `tests/perf/liquids/REPORT.md`
- Modify: `src/liquids/liquid_constants.gd` (`JACOBI_ITERATIONS`, `REST_SPEED_Q`, `DENSITY_STIFFNESS_Q` pinned with the probe's figures in their comments)
- Test: `tests/unit/test_liquid_surface.gd` gains three replay-pinned tests

**Interfaces:**
- Consumes `LiquidTwinSolver`, `LiquidTestHelpers`.

- [ ] **Step 1: Write the probe** (headless, not a unit test, `godot --path . --headless --script tests/perf/liquids/twin_probe.gd`): (a) design probe 1: a 16x16 state, water from row 4 to row 14 at 8 particles per cell, one steam particle of `SPAWN_AMOUNT_Q` at the bottom centre, one mercury particle of `SPAWN_AMOUNT_Q` at the top centre of the water; 100 substeps at `JACOBI_ITERATIONS` 40; print per 10 substeps the steam particle's row, the mercury particle's row, the max `|p|`, the residual `max |div|` after the gradient, and the total `fill_all` drift; GATE `steam reaches row 4 within 100 substeps` and `mercury reaches row 14 within 100 substeps`; (b) design probe 2: the same pool without the two particles, from a hand-set hydrostatic `p` (the per-row figure of Task 1's bound test for water, 3276 per row), counting substeps until the changed flag clears at `REST_SPEED_Q` in {164, 328, 655, 1311, 2621}; GATE `rests within 240 substeps at 655`; (c) the density correction: a cell overfilled to 12 particles spreads to under 9 within 24 substeps at `DENSITY_STIFFNESS_Q` in {8192, 32_768, 131_072}; print the chosen values.

- [ ] **Step 2: Run the probe; record the output in `tests/perf/liquids/REPORT.md`** with the three RESULT lines and the GATE verdicts. If a GATE fails: raise `JACOBI_ITERATIONS` to 80 and rerun once; if (a) still fails, report `DONE_WITH_CONCERNS` naming the fallback of design 6.6 (the Archimedes stage, Task 9b) so the controller rules; if (b) fails at every value, report the fallback of design 6.4 (liquids never sleep) the same way.

- [ ] **Step 3: Pin the constants** in `liquid_constants.gd` with the probe's figures in the comments, and write the three unit tests, each a small replay on the twin asserting the integer fact and the hash "pinned by replay": `twin_bubble_rises` (an 8x12 column, the steam particle's row at substep 60 equals the pinned row and is under its start), `twin_mercury_sinks`, `twin_pool_rests` (the flag clears by the pinned substep and the hash repeats from then).

- [ ] **Step 4: Run the suite; PASS.** - [ ] **Step 5: Commit** `feat(liquids): twin probes pin the Jacobi count, the rest speed and the stiffness`

### Task 9b (conditional, only on the controller's ruling after Task 9): the Archimedes stage

**Files:** create `src/liquids/twin/stage_buoyancy.gd`; modify `liquid_twin_solver.gd` (after stage 13), `liquid_constants.gd` (a range row), the design's 6.6 (the amendment the design asks for).

- [ ] Write `buoyancy_quantum` (a steam particle in a water cell gains `GRAVITY_SUBSTEP_Q * (1 - rho_ambient / rho_self)` as `3276 - mul_div_u(3276, rho_cell, rho_steam)` oriented, with the cell's `rho` as ambient) failing, implement `LiqBuoyancy.run(s)` as the one generic law of design 6.6, rerun Task 9's probe, pin, commit `feat(liquids): Archimedes stage (design 6.6 fallback)`.

### Task 10: The boundary on the twin: merge, readback, edits, compaction, spawns, merge and split, hash and save

**Files:**
- Create: `src/liquids/bridge_readback.gd`, `src/liquids/liquid_edits.gd`, `src/liquids/twin/stage_merge.gd`, `src/liquids/twin/stage_apply.gd`, `src/liquids/twin/stage_compact.gd`, `src/liquids/twin/stage_spawn.gd`, `src/liquids/twin/stage_merge_split.gd`
- Modify: `src/liquids/liquid_state.gd` (merge scratch and slots), `src/liquids/twin/liquid_twin_solver.gd` (`apply`, `readback`, `state_hash`, `save`, `load`)
- Test: create `tests/unit/test_liquid_boundary.gd`

**Interfaces:**
- Produces `class_name BridgeReadback`: `width`, `height`, `live`, `changed: bool`; per cell `MERGE_SLOTS` slots: `slot_substance, slot_kind, slot_count: PackedInt32Array`, `slot_amount, slot_energy, slot_solute_a, slot_solute_amt_a, slot_solute_b, slot_solute_amt_b: PackedInt64Array` (empty slot: substance 0), slots in substance-id order then kind; `overflow: Array[Dictionary]` (`{cell, substance, kind, amount, energy}` for a fifth key); `vel_x, vel_y: PackedInt32Array` per cell (the mean of the cell's four faces, oriented floor by 4); `escaped_cell, escaped_substance: PackedInt32Array`, `escaped_amount, escaped_energy: PackedInt64Array` (one entry per non-zero `(cell, substance)`, cell ascending then substance ascending); `spigot_substance: int`, `spigot_amount: int`, `spigot_energy: int`; helpers `cell_energy(cell) -> int`, `cell_fill_liquid(cell) -> int` (liquid and sediment slots), `slot_index(cell, substance, kind) -> int` (-1 when absent).
- Produces `class_name LiquidEdits`: `const REMOVE := 0, SET_ENERGY := 1, SCALE_SOLUTE := 2, ADD_SOLUTE := 3`; arrays `cell, kind: PackedInt32Array`, `a, b, c, d: PackedInt64Array`; `add_remove(cell, substance, kind, up_to, total)` stores `a = substance, b = kind, c = min(up_to, total), d = total` and returns `c`; `add_set_energy(cell, energy)` (`a = energy`); `add_scale_solute(cell, substance, num, den)`; `add_add_solute(cell, solvent, substance, amount)`; `sort()` (by cell, then kind, then a, then b); `size()`; `has_amount_edit(cell) -> bool`; `cells_with_edits() -> PackedInt32Array`.
- Produces the twin's boundary stages: `LiqMerge.run(s) -> BridgeReadback` (scatter every live particle's amount, energy, count and solutes into the `(cell, substance, kind)` scratch (`cell_count * sub_cap * 3` entries, added to `LiquidState`), then per cell compact the non-empty keys in substance-id order into the slots, the fifth and later into `overflow`; the velocity field; the escaped list from `escaped_*`; the spigot sums; `changed` from the last substep's flag; the scratch is cleared by `LiqClear`); `LiqApply.run(s, edits: LiquidEdits)` (one serial walk per edited cell over `cell_particles`, in `edits` order within the cell: REMOVE as design 7.3 (shares `floor(amount * c / d)` per matching particle, the remainder taken in index order from the first matching particle that still holds some; a particle brought to 0 also has its energy and solute amounts set to 0), SCALE_SOLUTE and ADD_SOLUTE on the slots, then SET_ENERGY as design 7.3 (`floor(a * m_i / M)` with `m_i = fine(amount_i, substance_i)`, the remainder to the lowest-index particle with amount above 0, everything to it when `M == 0`, 0 to a dead one); a REMOVE sets the changed flag, the others do not); `LiqCompact.run(s)` (prefix sum over `amount > 0` in index order; `live` updated; a dead particle's words are gone); `LiqSpawn.run(s, spawns: Array[Dictionary], tick: int, run_seed: int)` (the sorted requests appended in order with position `cell_x * POS_ONE + (h & 0xFFFF)`, `cell_y * POS_ONE + ((h >> 16) & 0xFFFF)` for `h = FixedMath.hash32(run_seed, tick, cell, k)` with `k` the request's rank within its cell, velocity 0, carries 0, the request's substance, kind, amount and energy; sets the changed flag when it appended); `LiqMergeSplit.run(s, tick: int, run_seed: int)` (per cell over its list: while the count exceeds `MERGE_ABOVE`, the two lowest-index particles sharing substance, kind, `solute_a` and `solute_b` merge into the lower index (amounts, energies and solute amounts summed; position and velocity the amount-weighted mean, oriented floor, the position remainder to the lower index; the higher dies); while the count is under `SPLIT_BELOW` and a particle holds more than `SPAWN_AMOUNT_Q`, the lowest-index such particle splits: the new particle takes `amount / 2` (the odd quantum stays), energy and solutes likewise, the same velocity, the position offset by `+SPLIT_OFFSET_Q` on the axis `FixedMath.hash32(run_seed, tick, cell, 0x5157) & 1` chooses (0 x, 1 y), appended at the end; design 5).
- Produces on `LiquidTwinSolver`: `apply(edits, spawns, spigot, tick_index)` runs `edits.sort()`, `LiqCellLists`, `LiqApply`, `LiqCompact`, `LiqSpawn`, `LiqCellLists`, `LiqMergeSplit`, `LiqCompact`, sets the spigot state (keeping the carry when the event changes nothing but `on`), records `_woken` and `_tick`; `readback()` returns the held readback when `_asleep and not _woken and not _edited and not spigot.on` (`_edited` set by any apply that carried an edit, cleared by a readback; design 6.4: an energy edit does not wake the solver but the merge changed, so the readback runs), else runs `LiqMerge`, counts it and holds the result; `state_hash()` folds `particles[0 .. live * 16)` word by word, then `p`, then the spigot fields and `carry`, by `FixedMath.fnv1a64` from `FNV_OFFSET`; `save()` returns `{particles, live, p, spigot}` (packed arrays and ints), `load` restores and marks the solver awake.

- [ ] **Step 1: Write the failing tests**

`merge_order_free` (the same particles appended in two orders give equal slots and an equal `overflow`), `merge_slots_substance_order` (water, steam bubble and sand sediment in one cell appear as slots in id order 4, 5, 2 → sorted [2 sediment, 4 liquid, 5 gas]), `merge_fifth_substance_overflows` (five substances in a cell: four slots, one overflow entry, amounts intact), `merge_velocity_field` (faces 100, 200, -300, 0 give `vel_x == 150` and `vel_y == div_oriented(-300, 2)`... the test states the face set and the oriented mean), `merge_escaped_list_order`, `apply_remove_walk_quanta` (three water particles of 100_000 at indices 0, 1, 2, `add_remove(cell, WATER, KIND_LIQUID, 200_000, 300_000)`: amounts after `[33_332, 33_334, 33_334]`, the returned `c == 200_000`), `apply_remove_dead_particle_gives_all` (a remove of the whole slot leaves every particle at amount 0 and energy 0, and compaction drops them with `live` reduced), `apply_set_energy_partition` (particles of fine mass 3 and 5 units (the test builds amounts whose `fine()` are in ratio 3 to 5), `add_set_energy(cell, 1001)`: energies `[376, 625]`; with `1000`: `[375, 625]`; a cell whose particles are all at amount 0 gets everything on none, the twin asserting the sum), `apply_energy_edit_keeps_flag_clear` (SET_ENERGY on a resting state leaves `changed` clear; REMOVE sets it), `compact_stable_prefix` (dead at indices 1 and 3 of 5: the survivors keep their order), `spawn_positions_hashed` (two requests in one cell get the positions the hash gives for ranks 0 and 1, inside the cell), `merge_above_merges_lowest_pair` (17 identical water particles: 16 after, index 0 holding `2 * SPAWN_AMOUNT_Q`, its position the floor mean), `split_below_halves` (one particle of 300_001 alone in a cell: two of 150_001 and 150_000, the second offset by 8192 on the hashed axis), `twin_save_load_hash` (a 20-substep run saved at substep 6 and continued equals the uninterrupted hash), `twin_hash_covers_pressure` (two states differing only in `p` hash differently).

- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run; PASS.**

- [ ] **Step 5: Commit** `feat(liquids): the twin's boundary: merge readback, edits, compaction, spawns, merge and split, hash and save`

## Phase C: the bridge, headless on the twin

### Task 11: Cell-world amendments and the shared displacement law

**Files:**
- Modify: `src/cells/cell_world.gd` (`liquid_amount`, new `liquid_fine_mass`, `liquid_energy_share`, `move_owner`), `src/cells/cell_tick.gd` (`_displace_blob_gas` delegates), `src/cells/gas_field.gd` (docstring of the closed rule)
- Create: `src/cells/gas_displacement.gd`
- Test: `tests/unit/test_cell_world.gd`, create `tests/unit/test_gas_displacement.gd`

**Interfaces:**
- Produces: `CellWorld.liquid_amount(cell)` counts `OWNER_LIQUID` portions whose substance's `props.phase` is not `GAS`, so it takes `props`: signature becomes `liquid_amount(cell: int, props: CellProps) -> int` (every caller updated: the powder pass, the gas field, the inspector); `liquid_fine_mass(cell, props) -> int` (Σ `thermal_mass_fine_of` over all `OWNER_LIQUID` portions, bubbles included); `liquid_energy_share(cell, props) -> int` (`energy_share(cell, liquid_fine_mass(cell, props), props)`); `move_owner(cell: int, slot: int, own: int) -> bool` (adds the slot's amount to the portion of the same substance under `own` by `add_portion`, zeroes the slot and compacts; false and nothing moved when no slot is free; the energy stays).
- Produces `class_name GasDisplacement` with `static func run(world: CellWorld, props: CellProps, sleep: ChunkSleep, blob: PackedInt32Array, keep_pore_gas: bool, is_target: Callable) -> void`: the paint's law moved out of `CellTick` verbatim (the breadth-first exit distances, the downhill flow farthest first, slot order, `move_amount`, marking and compaction), with `keep = mul_div(R_MIN_Q, tau, C)` when `keep_pore_gas` else 0, and `is_target.call(cell) -> bool` deciding which in-bounds non-wall cells outside the blob count as open (the paint passes a callable returning true; the build passes "not closed"). `CellTick._displace_blob_gas(blob)` becomes a one-line delegate with `keep_pore_gas = true`.

- [ ] **Step 1: Write the failing tests**

In `test_cell_world.gd`: `world_liquid_amount_excludes_bubbles` (a cell with water `ONE / 2` and steam `ONE / 4` both `OWNER_LIQUID`: `liquid_amount == 524_288`, `liquid_fine_mass` counts both, `room == 262_144`), `world_liquid_energy_share` (a cell of air ONE and water ONE / 2 at ambient: the share equals `energy_share(cell, thermal_mass_fine_of(ONE / 2, WATER))`, derived: water fine 2^29, air fine 309_165, energy the cell's), `world_move_owner` (a sediment sand portion becomes powder, merging with an existing sand powder portion; the energy unchanged; a full cell of six distinct substances refuses). In `test_gas_displacement.gd`: `displacement_paint_law_unchanged` (the existing `tick_powder_input_law` and `tick_input_log_complete` pass unchanged; this test re-runs the paint on the `_scene()` of the tick tests and compares the hash to the value those tests pin), `displacement_keep_zero_gives_all` (a 3x1 blob cell of air beside an open cell: with `keep_pore_gas` false the whole portion leaves), `displacement_target_predicate` (a neighbour the predicate refuses receives nothing and the gas stays).

- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run the suite; PASS, the paint's golden hashes unchanged.**

- [ ] **Step 5: Commit** `refactor(cells): liquid_amount counts no bubbles; the displacement law shared with the build`

### Task 12: The build step and the bridge ledger

**Files:**
- Create: `src/cells/liquid_bridge.gd`, `src/cells/bridge_ledger.gd`
- Test: create `tests/unit/test_liquid_bridge.gd`

**Interfaces:**
- Produces `class_name BridgeLedger`: `spigot_in: Dictionary[int, int]`, `spigot_energy_in: int`, `handed: Dictionary[int, int]`, `handed_energy: int`, `paint_in: Dictionary[int, int]`, `paint_energy_in: int`; `book_spigot(sub, amount, energy)`, `book_handed(requests: Array[Dictionary])` (replaces the previous tick's figures), `book_paint(sub, amount, energy)`, `clear()`; read by key only (P3).
- Produces `class_name LiquidBridge` (`_init(world: CellWorld, props: CellProps)`): `ledger: BridgeLedger`, `readback: BridgeReadback` (the last one built from), `edits: LiquidEdits` (the removes the handoff pass queues during the tick, consumed by `apply`), `obstacle_mask: PackedInt32Array`; `build(solver: LiquidSolver, sleep: ChunkSleep, messages: PackedStringArray) -> void`, design 7.4 in cell order: for every cell, step 1 (the share leaves, by `liquid_energy_share`, then every `OWNER_LIQUID` portion's amount is zeroed and the cell compacted); then the displacement blob (every cell with `gas_quantity > 0` that the merge's room-taking slot sum would close: `room - slot_sum <= 0` and the merge's liquid-and-sediment sum `>= LIQ_MIN_Q`) through `GasDisplacement.run(..., false, not_closed)` where `not_closed(c)` is `not (world.room(c) == 0 and world.liquid_amount(c, props) >= LIQ_MIN_Q)`; then step 3 (every slot added by `add_with_energy` as `OWNER_LIQUID`; a refused add appended to `messages` as `"tick build: cell %d has no slot for %s"` with the portion put on the overflow list of the readback held by the bridge, nothing dropped: the amount and energy are added to the ledger's `handed` so the books hold and the next build retries; the escaped list added as `OWNER_GAS`; the overflow list of the readback likewise, each entry also logged as `"tick build: cell %d holds a fifth substance, raise MERGE_SLOTS"`, design 7.2); the bridge books `spigot_in` from the readback and clears `handed`; every cell whose portions or energy changed is marked (`sleep.mark_cell`).
- The T2 identity the tests use from here on, at the hash point of every tick, per substance `sub`: `H.total_amount(world, sub) + ledger.handed.get(sub, 0) == start[sub] + ledger.paint_in.get(sub, 0) + ledger.spigot_in.get(sub, 0) - gas.ledger.net(sub)`; energy: `H.total_energy(world) + ledger.handed_energy == start_e + ledger.paint_energy_in + ledger.spigot_energy_in - gas.ledger.energy_net() + heat.burner_energy_in - heat.burner_energy_out + heat.boundary_energy_in - heat.boundary_energy_out`. Write it once as `LiquidTestHelpers.books_hold(t: CellTick, start: Dictionary, start_e: int) -> String` ("ok" or the first failing line).

- [ ] **Step 1: Write the failing tests**

`bridge_build_mirror` (an 8x8 world with water painted as `OWNER_LIQUID` in three cells and a twin solver holding the same particles: after `build` the portions equal the readback's slots cell for cell and the cell energies changed by `E_merge - E_share` exactly), `bridge_build_share_leaves` (a cell of air ONE plus water ONE / 2 at 300 K, the solver holding that water at a different energy: the cell's energy after equals `before - share + merge_energy`), `bridge_build_displaces_to_open_neighbour` (design question 3: a cell of air ONE beside an open air cell; the merge brings water ONE: before the add the air moves to the neighbour (its gas `2 * ONE`... the exact figure: all of it, the neighbour's air portion `ONE + ONE`), the cell ends with water ONE and no gas, no spawn request next tick), `bridge_build_no_way_out_traps` (the same cell walled on every side but the one the merge also closes: the air stays, `room == 0`, and the next gas pass raises one `KIND_GAS` request of `ONE` of air), `bridge_build_overflow_logged_nothing_dropped` (Review Focus 4: a cell whose six slots are taken; a merge slot for it: the message is appended, `handed` holds the amount and energy, the totals hold), `bridge_build_escaped_credited` (an escaped entry becomes an `OWNER_GAS` portion with its energy), `bridge_build_marks_changed_cells` (a cell whose merge equals its portions is not marked; one that differs is).

- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run; PASS.**

- [ ] **Step 5: Commit** `feat(cells): the bridge's build step and ledger`

### Task 13: The apply step and the tick's boundary order

**Files:**
- Modify: `src/cells/liquid_bridge.gd` (`apply`), `src/cells/cell_tick.gd` (`solver`, `bridge`, `run_tick` order, `run_substeps`, `state_hash`), `src/cells/cell_world.gd` (docstring of `spawn_requests`)
- Test: `tests/unit/test_liquid_bridge.gd`, `tests/unit/test_cell_tick.gd`

**Interfaces:**
- Produces `LiquidBridge.apply(solver: LiquidSolver, tick_index: int, spigot: Dictionary) -> void` (no `vessel`: the mask is read from the world): forms `LiquidEdits` from the queued removes (Task 14 queues them on `bridge.edits`) plus `SET_ENERGY` for every cell holding an `OWNER_LIQUID` portion whose `liquid_energy_share` differs from `readback.cell_energy(cell)` or that `edits.has_amount_edit(cell)`; converts `world.spawn_requests` (sorted) to the solver's spawns and books `handed`; rebuilds the obstacle mask (`mask == MASK_WALL` or `settled` powder `>= PowderPass.POWDER_SOLID_Q`) and calls `set_obstacles` only when it changed; calls `solver.apply(edits, spawns, spigot, tick_index)`; keeps the batch as `LiquidBridge.sent` (the edits the last apply sent, sorted, with the `SET_ENERGY` edits it formed, until the next apply) and leaves `edits` empty.
- Produces on `CellTick`: `var solver: LiquidSolver = null`, `var bridge: LiquidBridge` (made in `_init`), `var handoffs := HandoffPass.new()` (Task 14; a stub class with an empty `run` is created here so the order is in place), `run_tick()` in the order: `messages.clear()`, `world.begin_tick()`, `_apply_due()`, then if `solver`: `bridge.build(solver, sleep, messages)`; `sleep.begin_tick()`, heat, powder, gas, then if `solver`: `handoffs.run(world, props, bridge, sleep)` and `bridge.apply(solver, tick_index, pending_spigot)`; timings gain `"bridge"` only with a solver; the "no solver" message stays for a tick without one; `run_substeps(first: int = 0, count: int = LiquidConstants.SUBSTEPS_PER_TICK) -> void` (delegates to the solver; no-op without one); `state_hash() -> int` (`FixedMath.fnv1a64(world.state_hash(), solver.state_hash())` with a solver, else `world.state_hash()`); `pending_spigot: Dictionary` (the spigot event of the tick, Task 15; `CellTick.spigot_off()` until then) and `static spigot_off() -> Dictionary` (the complete off event: every field the solver's apply reads at its default).
- Produces `LiquidTestHelpers.cauldron(w: int, h: int) -> CellTick` (the fixture's iron vessel of that size full of air at ambient, a `LiquidTwinSolver` set up and attached) and `run(t: CellTick, ticks: int)` (`run_tick` then `run_substeps()` per tick).

- [ ] **Step 1: Write the failing tests**

`bridge_apply_sleeping_pool_no_edits` (a resting pool whose cells the passes did not touch: `apply` forms no edit and the solver stays asleep; vacuity: the world holds liquid), `bridge_apply_heated_cell_set_energy` (a liquid cell whose energy the test raised by 1000 quanta: one `SET_ENERGY` edit with `a == liquid_energy_share(cell)`; after the apply a readback's `cell_energy(cell)` equals it), `bridge_apply_amount_edit_forces_set_energy`, `bridge_apply_targets_merge_particles` (Review Focus 2: a cell's remove after a substep-free boundary removes from exactly the merge's particles: the readback's count and the solver's live count agree before and after), `bridge_apply_requests_become_particles` (a trapped-gas request becomes one `KIND_GAS` particle at the hashed position with the request's energy; `handed` holds it until the next build returns it: the T2 helper reports "ok" at both hash points), `bridge_apply_mask_from_settled_powder` (a settled sand cell at `POWDER_SOLID_Q` enters the mask; the solver wakes once), `tick_order_with_solver` (`run_tick` on `cauldron(8, 8)` with one painted water cell: the hash after the tick equals a hand-sequenced run of `build`, passes, `apply`), `tick_state_hash_covers_solver`.

- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run; PASS.**

- [ ] **Step 5: Commit** `feat(cells): the bridge's apply step and the tick's boundary order`

### Task 14: The handoff pass: sediment rest and erosion

**Files:**
- Create: `src/cells/handoff_pass.gd` (replacing Task 13's stub)
- Modify: `src/cells/powder_pass.gd` (docstring: the handoff now has a taker)
- Test: create `tests/unit/test_handoff_pass.gd`

**Interfaces:**
- Produces `class_name HandoffPass` with `run(world: CellWorld, props: CellProps, bridge: LiquidBridge, sleep: ChunkSleep) -> void`, cells in index order: sediment rest (design 7.5): an `OWNER_LIQUID` portion of a `POWDER`-phase substance in a cell whose cell below is in `bridge.obstacle_mask` (or off the grid) and whose readback velocity satisfies `|vel_x| < 8 * REST_SPEED_Q and |vel_y| < 8 * REST_SPEED_Q` is moved to `OWNER_POWDER` by `world.move_owner` and `bridge.edits.add_remove(cell, sub, KIND_SEDIMENT, amount, amount)` queued (a refused move leaves it); erosion (core 6.3 in quanta): for a settled powder cell with a 4-neighbour whose `liquid_amount >= LIQ_MIN_Q`, `v` the largest neighbour speed `FixedMath.isqrt(vel_x * vel_x + vel_y * vel_y)`, `rho_l = world.room_taking_density(nb, props)` of that neighbour, `rho_p = density_q[sub]` of the cell's top powder portion (the lowest slot): when `rho_p > rho_l`, `v_crit = FixedMath.isqrt(FixedMath.mul_div(EROSION_K_Q * EROSION_K_Q, rho_p - rho_l, rho_l))`, and when `v > v_crit`, `eroded = min(amount, FixedMath.mul_div(EROSION_RATE_TICK_Q, v - v_crit, v_crit))` leaves the portion with `energy_share` of its fine mass into a `spawn_requests` entry `{cell: nb, substance, kind: KIND_SEDIMENT, amount: eroded, energy}`, the requests sorted at the end; both rules mark the cells.

- [ ] **Step 1: Write the failing tests**

`handoff_sediment_rests_to_powder` (sand `ONE / 4` as `OWNER_LIQUID` over a wall with readback velocity `(0, 0)`: it becomes `OWNER_POWDER` and one remove of 262_144 is queued; at velocity `(8 * REST_SPEED_Q, 0)` nothing happens; over an open cell nothing happens), `handoff_erosion_quanta` (a settled sand cell (`density_q` 2_621_440) beside a water cell (`room_taking_density` 1_048_576) with readback velocity `(130_000, 0)`: `v_crit == 64_210` (the comment derives `isqrt(2_748_695_184 * 1_572_864 / 1_048_576) = isqrt(4_123_042_776)`, 64_210 squared being 4_122_924_100 and 64_211 squared 4_123_052_521), `eroded == 53_718` (`52_428 * 65_790 / 64_210`), one request in the water cell with that amount and the share's energy; at velocity 60_000 nothing), `handoff_erosion_lighter_powder_never` (ash lighter than mercury: no erosion at any speed).

- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run; PASS.**

- [ ] **Step 5: Commit** `feat(cells): handoff pass: sediment rest and erosion`

### Task 15: Inputs: the spigot event and liquid paint, logged and replayed

**Files:**
- Modify: `src/cells/cell_tick.gd` (`apply_inputs` docstring, `_apply_due`, `_type_of`, `_apply_paint`, new `_apply_spigot`), `src/cells/cell_world.gd` (nothing), `tests/unit/test_cell_tick.gd` (the input-log tests gain the new types)
- Test: create `tests/unit/test_liquid_inputs.gd`

**Interfaces:**
- Produces: a spigot event `{tick, type: "spigot", x_q, y_q, vel_x_q, vel_y_q, substance, rate_q, on}` (design 6.7) is logged to `inputs` as received and stored as `pending_spigot` for the tick's apply; one event per tick (a later one in the same tick replaces the earlier, logged both); an event whose nozzle cell is a wall or off the grid is stored with `on = false` and logged with `"applied": false`; a liquid paint event (`owner == OWNER_LIQUID`) enters nothing in the cell: it appends a `spawn_requests` entry `{cell, substance, kind: KIND_LIQUID, amount: min(amount, room), energy: ambient_energy_of(...)}` and books `paint_in`, logging `amount` and `energy` as the request's (0 when the room is 0); the replay of a log (the existing `tick_input_log_complete` pattern) covers both types.

- [ ] **Step 1: Write the failing tests**

`inputs_spigot_logged_and_pending` (the event appears in `inputs` and `pending_spigot`; the solver's spigot state after `apply` carries it), `spigot_into_wall_spawns_nothing` (Review Focus 3: a nozzle in a wall cell: logged `applied false`, the solver spawns nothing over a tick, the books hold), `spigot_rate_zero_spawns_nothing`, `inputs_liquid_paint_requests` (paint water ONE into an air cell: one request of ONE at ambient, `paint_in[WATER] == ONE`, the cell unchanged until the solver returns it; into a cell with room 0: the request is 0 and nothing is booked), `inputs_spigot_replay` (a 10-tick run with a spigot on at tick 1 and off at tick 6 replayed from `inputs` gives the same `state_hash`), `inputs_log_complete_with_liquids` (every event type the tick accepts is replayable: the existing test extended).

- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run; PASS.**

- [ ] **Step 5: Commit** `feat(cells): spigot and liquid paint inputs, logged and replayed`

### Task 16: The acceptance scenarios on the twin, determinism and the golden scene

**Files:**
- Test: create `tests/unit/test_liquid_scenarios.gd`; modify `tests/unit/liquid_test_helpers.gd` (`golden_scene()`)

**Interfaces:**
- Consumes everything above. Produces `LiquidTestHelpers.golden_scene() -> CellTick`: `cauldron(16, 12)` with the spigot on at tick 0 at the rim centre aimed down at `rate_q = FRAC_ONE / 2`, off at tick 8, run 20 ticks (about 200 particles); its hash is the committed `GOLDEN_LIQUIDS` of this suite and the scene the GPU parity tests replay (Tasks 18 to 22).

- [ ] **Step 1: Write the failing tests** (every multi-tick figure "pinned by replay", every ledger an equality; the suite's added run time at most 30 s, sizes reduced if needed with the facts kept)

`scenario_1_spigot_fill_rests` (`cauldron(16, 12)`, spigot on for 10 ticks then off; within 40 more ticks: every particle velocity is 0, `solver.substeps_skipped()` grows by 12 per tick at the end, no `KIND_GAS` particle lives, and the top liquid row's `TYPE_FLUID` count equals the vessel's open width at that row; the books hold every tick), `scenario_2_water_on_mercury` (mercury painted as liquid in the bottom rows, water poured on: after settling every mercury particle's row is at or below every water particle's row in its column, the interface is one row, the solver asleep), `scenario_3_sealed_pool_repeats` (a calm filled pool: the hash after tick 2 equals the hash after tick 1 and after tick 10; `substeps_run()` does not grow; the readback was skipped (a counter on the twin)), `scenario_4_bubble_to_atmosphere` (a steam `KIND_GAS` request at the bottom of a pool: within 30 ticks the solver holds no gas particle, the atmosphere's steam gained the request's amount and energy, the books hold), `scenario_5_stream_washes_sand` (a sand pile edge beside the stream: the edge cell loses powder, sediment particles exist downstream, after the stream stops they rest and return to powder; sand total conserved), `liquids_determinism_twice` (the golden scene twice: equal hashes), `liquids_skip_on_off` (the golden scene with the twin's skip switch off: equal hash; vacuity: skipped substeps were counted with the switch on), `liquids_save_load_mid_run` (a save at tick 7 continued to 20 equals the uninterrupted run; `CellTick.state_hash`), `liquids_golden_hash` (`golden_scene().state_hash() == GOLDEN_LIQUIDS`, the constant committed with the derivation comment "pinned by replay at <commit>"), `liquids_sleep_vacuity` (chunks slept while the pool moved elsewhere, the existing guard pattern).

- [ ] **Step 2: Run to verify they fail** (the golden constant unset fails by construction). - [ ] **Step 3: Pin the golden hash; fix what the scenarios expose, each fix with its own law test.** - [ ] **Step 4: Run the suite; PASS; note the run time.**

- [ ] **Step 5: Commit** `test(liquids): the acceptance scenarios on the twin, determinism and the golden scene`

## Phase D: the GPU

### Task 17: The GPU solver's skeleton, the loader, the guard's shader walk, the windowed harness and probe 3

**Files:**
- Create: `src/liquids/liquid_shaders.gd`, `src/liquids/liquid_gpu_solver.gd`, `tests/integration/liquids/liquid_parity.gd`, `tests/integration/liquids/test_liquid_gpu_smoke.gd`
- Modify: `tests/unit/test_static_guards.gd` (walk `src/liquids/` and `src/shaders/liquids/*.glsl`), `tests/integration/run_integration_tests.gd` (the liquids tests listed; a result whose `msg` begins with `SKIP` is counted and printed as `SKIP`, the summary line `Total/Passed/Failed/Skipped`), `tests/perf/exact_arith/gpu_integer.gd` (section (e): readback cost at 256 KB, 1 MB, 4 MB), `tests/perf/exact_arith/REPORT.md`
- Test: `tests/unit/test_static_guards.gd` gains `guard_liquids_shaders_integer_only`

**Interfaces:**
- Produces `class_name LiquidShaders`: `static func load_stage(rd: RenderingDevice, name: String) -> RID` (reads `res://src/shaders/liquids/<name>.glsl`, splices `#include "liquid_math.glslinc"` with that file's text, strips the `#[compute]` header as the exactness probe does, compiles from source and prints the compile error text on failure). Amended 2026-11-11 (fix round 1): `static func compile_stage(rd: RenderingDevice, name: String, stage_text: String) -> RID` compiles a stage given as its source text, so a test holds a stage, a failing one too, as a string; `load_stage` reads the file and calls it, and refuses a `name` that is not a plain stage name (`is_stage_name`: letters, digits, underscores, no path); a text that compiles to no module (an empty text, of which the device would make a shader with no stage and no error) is refused too (`compile_fault`).
- Produces `class_name LiquidGpuSolver extends LiquidSolver`: `setup` creates the local `RenderingDevice` (`RenderingServer.create_local_rendering_device()`; null means no GPU: `available() -> bool` false and every method a no-op that the sandbox reports), one storage buffer per `LiquidState` array with the same layout and the same names (`_buf: Dictionary[String, RID]`), the substance table, the constants as a push constant block; `upload_state(s: LiquidState)` and `download_state() -> LiquidState` (every buffer, for parity and the hash); `state_hash()` through `download_state`; `save`/`load` through them. No stage yet.
- Produces `tests/integration/liquids/liquid_parity.gd` (`class_name LiquidParity`): `static func compare(twin: LiquidState, gpu: LiquidState) -> String` ("equal" or the first differing array, index and the two values); `static func device_or_skip() -> Dictionary` (the SKIP result when `create_local_rendering_device()` is null).
- The guard: `src/liquids/*.gd` and `src/liquids/twin/*.gd` join the float-free walk; `src/shaders/liquids/*.glsl` are scanned for `\bfloat\b`, `\bvec[234]\b`, `\bdouble\b`, `\buniform float\b`, `\bsampler` and a float literal, with no allowlist. Amended 2026-11-11 (ruling R90, fix round 1): the text patterns are the early failure that names a line, over the stages (`*.glsl`) and the includes (`*.glslinc`); the exact check is `guard_liquids_spirv_no_float_type`: the SPIR-V module Godot's import compiled from each stage declares no float type (`OpTypeFloat`), read headless from the imported shader file, a stage that did not compile or whose import is stale being a failure. Two things follow for the tasks that write stages. The compiler leaves a function nothing calls out of a module, so the shared routines reach the check through `tests/unit/shader_fixtures/routines_only.glsl`, which calls every one: a routine added to `liquid_math.glslinc` is called there too, and the guard fails until it is. And Godot does not import a stage again when only a file it includes changed, so an import is told to be the compiled form of its stage by content, never by a file's time (ruling R92, 2026-11-11, fix round 2): every stage carries, under each `#include`, the line `// include-hash <the file's name as the #include has it> <the md5 of the file's text>`, and the guard holds each such line to the include as it is. After a change to an include the guard fails for every stage that includes it and gives the line to write; the changed line changes the stage's own text, so a plain import compiles the stage again. A touch of the include, or a branch switched away and back, changes no text and fails nothing.

- [ ] **Step 1: Write the failing tests**: `guard_liquids_shaders_integer_only` (a fixture string with `vec2` is rejected; the real directory passes); `test_liquid_gpu_smoke` (windowed: `upload_state(golden twin state)` then `download_state()` compares "equal"; headless: SKIP).

- [ ] **Step 2: Run the unit suite (fails on the guard), run the integration runner headless (prints 1 SKIP).** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run the unit suite PASS; run `godot --path . -d --script tests/integration/run_integration_tests.gd` windowed: the smoke test PASS.**

- [ ] **Step 5: Probe 3**: add section (e) to `gpu_integer.gd` timing `buffer_get_data` at 262_144, 1_048_576 and 4_194_304 bytes (20 reads each, mean and max), run it windowed, record in `REPORT.md`; if the 1 MB read exceeds 1 ms, note the fallback of design 10.3 for Task 21 (fewer merge fields per tick).

- [ ] **Step 6: Commit** `feat(liquids): GPU solver skeleton, shader loader, integer-only shader guard, parity harness and readback probe`

### Task 18: GLSL stages 1 to 7 with per-stage parity

**Files:**
- Create: `src/shaders/liquids/liq_clear.glsl`, `liq_cell_lists.glsl`, `liq_cell_sort.glsl`, `liq_p2g.glsl`, `liq_normalise.glsl`, `liq_wall_zero.glsl`, `liq_save_vel.glsl`, `liq_gravity.glsl`, `liq_divergence.glsl`
- Modify: `src/liquids/liquid_gpu_solver.gd` (pipelines, `run_stage(name)` for the harness, uniform sets)
- Test: create `tests/integration/liquids/test_liquid_parity_stages.gd`

**Interfaces:**
- Each shader is the transcription of its twin class: one invocation per particle (`liq_p2g`, 64 per workgroup), per face or per cell (`16 x 16`), `liq_cell_lists` an atomic histogram and prefix sum into `cell_start` then an unordered scatter, `liq_cell_sort` one invocation per cell sorting its run by particle index (insertion sort in place; runs are at most `MERGE_ABOVE + spawns`); the two-word accumulators by `atomicAdd` on the low word with the carry from the returned old value (design B3); the changed flag by `atomicOr`.
- Produces `LiquidGpuSolver.run_stage(name: String) -> void` (one dispatch, submit and sync, for the harness only) and `run_substeps` for stages 1 to 7 (the rest added by Tasks 19 and 20).
- Amended 2026-11-11 (as built). The twin's stage 3 is three classes since ruling R24, so the nine files hold ten classes: `liq_p2g` is `LiqP2g` and, as its part 1, `LiqMass` (stage 3b, with `LiqBuoyancy`'s predicate), and `liq_normalise` is `LiqNormalise` and, as its part 1, `LiqDensity` (stage 3c); `liq_cell_lists` has four parts (the entries zeroed, an atomic count, a serial prefix sum, an atomic scatter). The part a dispatch runs is word 26 of the push block (`part`, the first of the two words that were reserved). A cell's run has no cap since ruling R78, so `liq_cell_sort` is a heapsort in place, about `2 n log2 n` steps for a run of any length up to the capacity, with the run's bounds held inside the lists. A stage's uniform set is built from the stage's own buffer declarations (`LiquidShaders.bindings_of`), each bound under the name of the `LiquidState` array it declares; the loader refuses a module that declares a float type, by the guard's scan (`LiquidShaders.spirv_float_types`). A function two stages need and the include cannot hold (it reads a stage's buffers) is written in each, and the static guard holds every such function to one text (`guard_liquids_shared_functions_one_text`). `run_stage` runs a stage in the twin's sense, one or more dispatches (`LiquidGpuSolver.dispatches_of`), submitted once and waited for; `run_substeps(first, count)` records every dispatch of the `count` substeps and submits once, the wait taken when the device is next needed (`settle`). The parity runs over six scenes (the golden scene at tick 5, the scenario suite's spigot fill, bubble, sand wash and water laid on mercury mid-run, a 24x20 two-liquid pool), five states laid by hand (a crowded cell, a run of the whole capacity, a grid whose edges end past whole workgroups, a state with no particle, the sandbox's 96x72 with some 25 thousand particles) and a tally that every branch of the stages was met.
- Amended 2026-11-11 (fix round 1, the review's M3, M6, M7, M8 and M10; a refactor, no word of any buffer changed). What the stages share is written once, in includes: `liquid_math.glslinc` gains the two-word shift `shr64` and the multiply-shift `mul_shr` (three stages and two held a copy of each), with twins in `LiquidMath`, a unit test (`liquid_math_shr64_mul_shr`) and sections (i) and (j) of the exactness probe; a second include, `liquid_grid.glslinc`, the grid as every stage reads it, holds the push constant block, the scales and offsets, `kept` and `stencil`, and, in sections a stage turns on by a `#define` above its `#include` line because a function that reads a buffer compiles only where the buffer is declared, `side_type`, `u_kept` and `v_kept` (`LIQUID_GRID_TYPE`), `cell_of_particle` (`LIQUID_GRID_PARTICLES`) and `LiqBuoyancy`'s support predicate (`LIQUID_GRID_SUPPORT`). The earlier sentence of this task, that a function which reads a stage's buffers is written in each stage and held to one text, no longer holds: `guard_liquids_shared_functions_one_text` now fails a function that two files of the directory define. `LiquidShaders.splice` takes the text of any number of includes, each named by its own `#include` line and read as Godot's importer resolves it (`includes_of`, `include_path`; the n-th include is source string n in a compile error); the static guard uses the loader's reader, holds every stage's content line for each of its includes, has the routines' fixture name every `.glslinc` of the directory and call every function of each, and refuses an include that holds an `#include` of its own (the importer and the loader resolve a stage's own lines alone). The dispatch plan (the stage files, the stages of a substep, `dispatches_of`, `groups_of`) is `LiquidDispatchPlan` in `src/liquids/liquid_dispatch_plan.gd`; its unit test and the loader's five moved to `test_liquid_dispatch_plan.gd` and `test_liquid_shaders.gd`. The scalars' buffer has one name constant (`LiquidShaders.SCALARS_NAME`, which `LiquidGpuSolver.SCALARS_BUFFER` is).

- [ ] **Step 1: Write the failing windowed test** `test_liquid_parity_stages`: for the golden twin state after tick 5 (`golden_scene()` run to tick 5 and the substep before the readback), for each stage in order: run the twin's stage on a copy and the GPU's on the uploaded copy, `LiquidParity.compare` must be "equal" after every stage of substep 0 and again over the 12 substeps of the tick for the stages that exist; the message names the first differing stage.

- [ ] **Step 2: Run windowed: FAIL at stage 1.** - [ ] **Step 3: Write the shaders one at a time, each to "equal" before the next.** - [ ] **Step 4: Run windowed: PASS through stage 7; the unit suite still PASS (the guard reads the new files).**

- [ ] **Step 5: Commit** `feat(liquids): GLSL stages 1 to 7, bit-equal to the twin`

### Task 19: GLSL stages 8 to 12

**Files:** create `liq_jacobi.glsl`, `liq_gradient.glsl`, `liq_extrapolate.glsl`, `liq_viscosity.glsl`; modify `liquid_gpu_solver.gd` (the Jacobi ping-pong by two uniform sets, `JACOBI_ITERATIONS` dispatches with barriers; the extrapolation's two passes); extend `test_liquid_parity_stages.gd`.

- [ ] Steps as Task 18 for stages 8 to 12; the Jacobi's numerator by `imulExtended` and `add64`, the division by `udiv64_32` on the magnitude; commit `feat(liquids): GLSL pressure solve, gradient, extrapolation and viscosity`.

- Amended 2026-11-11 (as built). Four stage files hold the twin's classes of stages 8 to 11, and stage 12 is `liq_wall_zero` again. `liq_jacobi`: part 0 is one sweep, part 1 the twin's copy after an odd count; the solver gives the file a second uniform set in which `p` and `p_next` are bound to each other's buffers (`LiquidDispatchPlan.EXCHANGED`), and `LiquidDispatchPlan.jacobi_rows(n)` runs sweep k on the declared set for an even k and on the exchanged one for an odd k, then the copy after an odd count, so that the buffer `p` holds the result and `p_next` what the twin's holds after any count; a dispatch's row gains the set it runs on (`[stage file, part, what it covers, which set]`), and `run_jacobi(n)` is the harness's step at a count of its own. `liq_gradient` is one dispatch. `liq_extrapolate`: a part a pass, both lattices in each; the twin's masks are functions of the types, so the stage recomputes them (a face was valid when the second pass began if stage 4 kept it or it is a candidate with a kept neighbour), and it needs no copy of the faces, since a pass writes only faces that were not valid when it began and reads only faces that were. `liq_viscosity`: part 0 copies the two lattices into the solver's scratch buffers `u_src` and `v_src` (`LiquidGpuSolver.scratch_rows`: no `LiquidState` array, never uploaded, read back or compared), part 1 updates the kept faces from the copies. Where the twin leans on a bound it does not assert, the stage takes a road that needs none: the mean of two `inv_rho` is formed unsigned, the gradient's product is `p_here * weight + p_there * -weight` in two words (the difference of two pressures can pass a word), and the stopping rule compares the unsigned gap of the new pressure and the current one. The viscosity's weight sum is an unsigned word, asserted in the twin (`LiqViscosity.weight_fits`, `viscosity_weight_sum_range`). The parity gains two scenes at rest (the scenario suite's calm pool and its level row of water on mercury, past the substeps that bring their pressure to the fixed point), a state laid by hand for these stages (cells of steam alone, of sediment alone, mercury beside water, a FLUID cell boxed by obstacles, enclosed pairs of AIR cells, open air up to three faces from the fluid), a pressure left by no solve in every cell of the states laid by hand, 35 more branches in the tally, and three clauses: a second substep changes the twin's state wherever the solve has not converged, so the two-substep clause now tells a second substep that did not run (Task 18's mutant X7); the GPU's substep hands a fixed point back word for word with the flag clear; and the solve at the sweep counts 0, 1, 2, 3, `JACOBI_ITERATIONS - 1` and `JACOBI_ITERATIONS + 1`, twice in a row, equals the twin's in every array.
- Amended 2026-11-11 (fix round 1, the review's M1a, M2, M3, M4, M6 and M7; no law changed). The face viscosity's quotient is asserted in the twin to be a signed word that is not negative (`LiqViscosity.viscosity_fits`, ruling R103, with its rows in `viscosity_weight_sum_range`): the GPU takes it through `udiv64_32` and a cast, a weighted mean of the table's `viscosity_q` words always fits, and cell sums no stage 2 wrote now stop the twin where the device went wrong in silence. The stage parity gains a ninth clause, the edges: each of stages 8 to 11 alone, the twin's class against `run_stage` or `run_jacobi`, on fifteen cases laid by hand at the edge of what its twin class takes (`tests/integration/liquids/liquid_edge_states.gd`; `tests/unit/test_liquid_edge_states.gd` derives the twin's values there by hand): the stopping rule's gap of 2^32 - 1 after 1, 2 and `JACOBI_ITERATIONS` sweeps, a difference of two pressures of 2^32 - 1, a sum of two `inv_rho` past 2^31 in the solve and in the gradient, the viscosity's weight sums 2^32 - 2 and 2^31, a Laplacian whose partial sums pass a word, the extrapolation's mean of four words at the ends of the range, weights of 2^31 - 1 with pressures at both ends, the gradient's quotient at 2^31 - 1, and stage 9's rule that an AIR side stands at p = 0 whatever its word holds. The two-substep clause names, state by state, the words by which a second substep that did not run would be told (the faces and both pressure arrays in three states, the one word `changed[flag]` in eight, nothing in the two at rest), and the tally of branches is counted over the first input of each state, the input the stage by stage clause compares. `LiquidShaders.compile_stage` refuses a stage whose include holds an `#include` of its own (`nested_fault`), where it left the nested line to the compiler's error. The plan's test of the dispatches is `plan_dispatches_and_groups`.

### Task 20: GLSL stages 13 to 15, the spigot and the per-frame sequence

**Files:** create `liq_g2p.glsl`, `liq_advect.glsl`, `liq_surface.glsl`, `liq_spigot.glsl`; modify `liquid_gpu_solver.gd` (`run_substeps(first, count)` records one compute list of `count` substeps with the spigot stage first in each, the flag pair as a two-int buffer read by every stage's early-out, one `submit` per call and a `sync` only when a readback or the layer follows; the across-tick skip as the twin's; `ambient_energy_of` and `hash32` ported into `liquid_math.glslinc` (`hash32` is SplitMix64 on 64-bit words: port it as two-word arithmetic with `umulExtended`, and add `liquid_math_hash32_matches_fixed_math` to Task 2's unit test and section (g) to the GPU probe)); extend the parity test to whole substeps and the full tick.

- [ ] Steps as Task 18; the parity test now compares the full state after each of the 12 substeps and after a tick with the spigot on; commit `feat(liquids): GLSL particle update, surface conversion and spigot; full-substep parity`.

### Task 21: The GLSL boundary and the GPU readback

**Files:** create `liq_merge_scatter.glsl`, `liq_merge_compact.glsl`, `liq_velocity_field.glsl`, `liq_apply.glsl`, `liq_compact_scan.glsl`, `liq_compact_scatter.glsl`, `liq_spawn.glsl`, `liq_merge_split.glsl`; modify `liquid_gpu_solver.gd` (`apply`, `readback`: one `sync` then `buffer_get_data` of the slot arrays, the velocity field, the escaped list, the spigot sums and the flag into a `BridgeReadback`; the escaped list built by a per-cell compaction like the merge's); create `tests/integration/liquids/test_liquid_parity_boundary.gd`.

- [ ] Write the failing windowed test: the golden scene run 20 ticks on the twin and on the GPU (`CellTick` with each solver), `CellTick.state_hash()` equal after every tick and every `BridgeReadback` field equal; implement (the apply as one invocation per edited cell walking the cell's run; the compaction as a workgroup scan plus a second pass over workgroup totals; merge and split one invocation per cell); run windowed PASS; measure the readback (`Time.get_ticks_usec` around `readback()` at the cauldron half full, printed by the test) against the design's 2 ms; commit `feat(liquids): GLSL boundary; tick-level parity over the golden scene`.

### Task 22: The 96x72 scenarios on the GPU, both drivers, and the perf gates

**Files:** create `tests/integration/liquids/test_liquid_scenarios_gpu.gd`, `tests/perf/liquids/gpu_probe.gd`; modify `tests/perf/liquids/REPORT.md`.

- [ ] Write the windowed scenarios 1 to 5 at 96x72 (the sandbox's vessel, `Vessel.build(CellWorld.new(), IRON)`) as Task 16 wrote them at 16x12, each pinned with a committed hash in the test (`GOLDEN_96_*`), the twin not run at this size; run under Metal and `--rendering-driver vulkan` (design probe 7): equal hashes on both, recorded in the REPORT; write the perf probe (G6): the cauldron half full by the spigot (about 28 thousand particles), per physics frame the two substeps' main-thread cost (mean and max over 300 frames) under 2 ms, the readback and build per tick under 2 ms, printed as GATE lines; run it, record it; commit `test(liquids): 96x72 scenarios on Metal and Vulkan; the G6 perf probe`.

### Task 23: The sandbox, the liquid layer and the inspector

**Files:**
- Create: `src/liquids/liquid_layer.gd`, `src/shaders/liquids/liq_layer.glsl`
- Modify: `src/cells/cells_sandbox.gd` (the spigot tool, the solver per physics frame, the layer per frame, perf lines, the help line), `src/cells/cell_renderer.gd` (`update_liquid(bytes: PackedByteArray)`), `src/cells/cell_inspector.gd` (the liquid lines), `src/liquids/liquid_gpu_solver.gd` and `liquid_twin_solver.gd` (`layer_bytes()`), `doc/notes/2026-11-02-manual-checklist-integer-build.md` (a liquids section)
- Test: create `tests/unit/test_liquid_layer.gd`; modify `tests/unit/test_cell_inspector.gd`

**Interfaces:**
- Produces `class_name LiquidLayer` with `static func encode(rb: BridgeReadback, fill_all: PackedInt32Array, dominant: PackedInt32Array, out: PackedByteArray)`, RGBA8 per cell: R the dominant liquid substance id (0 when `fill_all < CellRenderer.RENDER_SOLID_Q`), G `fill_all * 255 / FRAC_ONE` (floor), B the dominant gas or sediment id, A the particle count clamped to 255; the GPU's `liq_layer.glsl` writes the same bytes from the per-cell sums (its dominant id the substance with the largest amount, ties to the lower id), the twin's `layer_bytes()` through `encode`.
- The sandbox: `KEY_W` toggles the spigot, the mouse aims it (the nozzle fixed at the rim centre, the aim vector from the nozzle to the pointer scaled to `SPIGOT_SPEED_Q := 4 * POS_ONE` per tick, sampled per physics frame into `pending_spigot` as the paint is, one event per tick), `KEY_L` paints water as liquid with the left button while held (as sand is painted); `_physics_process`: on a tick frame `tick.run_tick()` then `tick.run_substeps(0, 2)`, on the others `tick.run_substeps((frame % 6) * 2, 2)`; after the substeps `renderer.update_liquid(solver.layer_bytes())`; perf lines `solver frame`, `tick bridge`; the solver is `LiquidGpuSolver` when `available()`, else the sandbox logs "no GPU: liquids off" and runs without one.
- The inspector adds, for a cell with liquid portions, `liquid v (%d, %d) particles %d` from the bridge's readback.

- [ ] **Step 1: Write the failing tests**: `layer_encoding_bytes` (a cell of water `fill_all` 786_432 with 6 particles: bytes `[4, 191, 0, 6]`; a cell under `RENDER_SOLID_Q`: `[0, g, 0, n]`; a cell with a steam bubble: B 5), `layer_twin_matches_encode` (the twin's `layer_bytes()` equals `encode` on its readback), `inspector_liquid_lines`.
- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement**, then build and launch the sandbox (`godot --path . src/cells/cells_sandbox.tscn`, import first) and leave it to the user; append the liquids items to the manual checklist (spigot on and off, the pour calming, water on mercury, the bubble, the pile washed, the inspector line, the perf lines).
- [ ] **Step 4: Run the suite; PASS.** - [ ] **Step 5: Commit** `feat(sandbox): spigot, liquid layer and inspector lines`

### Task 24: Probe 6, the documents and the coverage audit

**Files:**
- Create: `tests/perf/liquids/idle_probe.gd`
- Modify: `docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md`, `2026-10-20-exact-arithmetic-design.md`, `2026-10-18-gas-pooling-design.md`, `2026-11-02-liquids-design.md` (status: as built, with every amendment the tasks made, Task 9b's if any), `CLAUDE.md`, `tests/COVERAGE.md`, `tests/perf/liquids/REPORT.md`

- [ ] **Step 1: Probe 6** (design 10.6, headless): a 96x72 world with water portions painted into rows 40 to 70 as `OWNER_LIQUID` and their chunks marked changed, no solver, 100 ticks: mean and max of the heat, powder and gas passes; GATE the whole tick under the G6 budget's 2 ms; record; if it fails, implement the fallback (the passes skip liquid-only chunks whose merge did not change, exact because the merge is the only writer) with a unit test `passes_skip_unchanged_liquid_chunks` and the P5 hash equality, and amend the design.
- [ ] **Step 2: The documents** as design 12 lists them, each amendment dated 2026-11 with the commit: core 3, 4.3, 6.1, 6.3, 6.4, 6.5, 6.5.6, 9.1, 9.2, 9.4, 10.2, 14, 15; exact 4.4 (the range rows the tasks pinned: weight, face accumulator, pressure, merge sums, energy per particle), 9.2 (status), 11; gas design 9 (rule 9 and the closed rule's liquid figure); `CLAUDE.md` (the solver's directory, the windowed integration command `godot --path . -d --script tests/integration/run_integration_tests.gd`, the probes, the data column); the liquids design's status line.
- [ ] **Step 3: The coverage audit** (the user's standing rule): every rule of the liquids design (sections 3 to 9 and 14) and every row of `tests/COVERAGE.md` marked "deferred (plan 2)" that this plan owns (lines 78, 79, 84, 85, 148, 155, 172, 229, 230, 251, 273, 287, 312, 327, 340, 354, 434, 438 at the plan's start; 79, 85, 172, 312, 434 and 438 stay deferred to the chemistry design, said so in their status) gets a row naming its test; the header's count updated; a rule with no test gets one in this task.
- [ ] **Step 4: Run the full unit suite under `-d` and the integration runner windowed; PASS, no warnings.**
- [ ] **Step 5: Commit** `docs(liquids): the designs of record amended, coverage matrix complete`

---

## Self-review notes (kept for the executor)

- Design coverage: 3 (Tasks 13, 20), 4 (1, 3), 5 (10), 6.1 to 6.8 (3 to 9, 17 to 20), 7.1 to 7.6 (10 to 15, 21, 23), 8 (10, 16, 17), 9 (16, 22, 24), 10 (2, 9, 17, 22, 24), 11 (nothing to build: data columns for the chemistry design are its own), 12 and 13 (24, and the constants of 1), 14 (recorded, 24).
- The twin's cost in the suite is the one open risk to the 30 s budget; Task 16 reduces sizes before it drops facts.
- Conditional work: Task 9b runs only on the controller's ruling after Task 9; Task 24's fallback only on a failed gate.
