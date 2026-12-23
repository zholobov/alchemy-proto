# Liquid Settling: Pair Descent and Shares Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A poured pool of one liquid or two comes to rest asleep and in a right state (no cell over a cell and a particle, no hole, flat to the dead band, heavier under lighter), by one settle stage (stage 14b) that takes the place of stage 7's density correction and of stage 13b's push on liquids and sediment, the same bit for bit on the twin and on the GPU.

**Architecture:** The stage is built on the twin first and standalone: one class per law group, each law red first on pairs of a few particles with its quanta derived by hand, called by its tests and not by the substep. A probe in the tree (`tests/perf/liquids/settling/`) then carries the spec's scene sets, measures and gates. One task wires the stage into the twin's substep, measures on the wired working tree behind two temporary switches, removes them, measures again on the tree as it is committed, re-derives every pin and commits once. The GPU follows: the device's form is written out in GDScript and held to the twin headless, then transcribed to GLSL and gated by per-stage parity on both drivers, then wired into the device's substep with the windowed pins re-taken. The documents and the coverage audit close the plan.

**Tech Stack:** Godot 4.6.2, GDScript, integer compute GLSL on a local `RenderingDevice`; the headless unit runner `tests/unit/run_unit_tests.gd`, the integration runner `tests/integration/run_integration_tests.gd` (headless and windowed), probes under `tests/perf/liquids/`.

**Spec:** `docs/superpowers/specs/2026-11-23-liquid-settling-design.md` ("spec" below; its laws S1 to S18, bounds N1 to N9, calls C1 to C11, gates H1 to H8 and K1 to K9 are cited by name, its sections as spec 6.5 etc.). Approved by the owner on 2026-11-23; it is the binding authority and this plan reopens nothing it decides. It amends `docs/superpowers/specs/2026-11-02-liquids-design.md` ("liquids") and through it `2026-10-20-exact-arithmetic-design.md` ("exact"). The evidence: `tests/perf/liquids/settling_spikes/` (`README.md` first; `spike-4/spike.diff` is the cumulative throwaway code, its `stage_settle.gd` and the switch set `AX` of `spike-4/tools/variants.sh` being the design's basis). The spike code is a record of how a law was built and nothing more: it is not tested and is never copied blindly; every law here is built test first in the tree.

**Where this plan fits:** It runs in place on `feature/liquids` (base `18baa7f`), before the remaining tasks of the liquids plan (`docs/superpowers/plans/2026-11-02-liquids-integer-solver.md`): its Tasks 23b and 22c, the performance decision, Task 24, its final review and the merge, which the owner holds until this lands. This plan hands back to the liquids plan: Task 24's documents (the designs of record and the liquids design's "as built" status, read over the liquids design as Task 21 here amends it, and its audit over the coverage rows Task 22 here writes) and the owner's playtest (on the device from Task 20: the drops on ledges of C6, the flatness of C1, the tail of risk 2 on the vessel's widest row, the splash of risk 11). The ledger is the liquids plan's, `.superpowers/sdd/2026-11-02-liquids-integer-solver/progress.md`; rulings made while this plan runs are numbered there from R172 (R169 to R171 are the design's).

## Global Constraints

- GDScript only (no C#, no C++); one class per file; never `@warning_ignore`: the root cause of every warning is fixed. Integer laws on the twin, bit-equal on the GPU (exact S6, T8); no float anywhere in the update path, which the static guard enforces over `src/liquids/`, `src/liquids/twin/`, `src/cells/` and `src/shaders/liquids/` (the new files join its walks by their place).
- Behaviour comes from generic laws on fills, densities, pressures and viscosities, never from a rule keyed to a situation ("emergent, not rules"; spec 2's anti-goals: no relocation farther than the neighbouring cell, no term for the pit, a ledge, the top row or a ceiling, no rest by tolerating a wrong state, no dust threshold, no write whose value depends on thread order).
- Substances are data: no `.tres` changes. Every constant of spec 7.1 is the solver's, in `LiquidConstants`, with its derivation in its comment.
- Every simulation feature is unit tested with integer equalities and a hand derivation in the test's comment (exact T1); no tolerance inside a unit test; a multi-tick figure is "pinned by replay" and said to be so (T4); each law test names the break it catches, as the suite's tests do.
- Scales: `FRAC_ONE = 2^20` a cell, `POS_ONE = 2^16`, `SUBSTEPS_PER_TICK = 12`, `SPAWN_AMOUNT_Q = 131_072`. Every intermediate is one product of two words held in two words or a 64-by-32 division; signed quantities divide by orientation (liquids B1, B5). The stage's values stay under 2^62 in magnitude and the twin asserts each bound where the value is formed (spec 7.3), since its 64 bits would hide what the GPU's two words cannot hold.
- The gate after every task is two commands, both clean: `godot --headless --import --path .` after adding scripts, then `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd` (analyzer warnings print only under `-d`; a warning is a failure), and `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd` (the tests that need no device pass, the others print their counted SKIP, no script error). Every Godot run of a probe is under `timeout` and with `< /dev/null`. Before any Godot process the lock of the ledger's `probe-lock.md` is checked (ruling R146).
- A change to any file under `src/shaders/liquids/` is gated, beside the two commands, by the windowed runner on Vulkan first and then on Metal (`tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd`, then without the driver flag), never with `--generate-spirv-debug-info` (rulings R126, R161). The re-read rule holds for every stage text (R165): a value formed from a buffer read that the source assigns once is not used behind a store to its word. A change shown to be of comments alone (the comment-stripped text byte-equal) owes no window. An include that changes moves the `// include-hash` line of every stage that includes it (R92; the guard prints the line to write).
- Work in place on `feature/liquids`. Every commit is green by the two commands. Never push. Commit messages in the branch's style (`feat(liquids): ...`, `fix(liquids): ...`, `test(liquids): ...`, `docs(liquids): ...`), ending with:
  ```
  Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV
  ```
- The window between the twin and the device. From Task 14's commit to Task 20's the twin runs this design's laws and the device the laws before it. The two commands stay green throughout. The windowed runner then differs by that and by nothing else; each task of Phase C names the windowed tests it must turn equal again, and Task 20 closes on the whole runner on both drivers. The sandbox runs the device: it is not handed to the owner between those two commits.
- A Godot run never aborts the engine (the owner's rule of 2026-12-13, ruling R189): every run under `-d` goes through `tests/godot_safe.sh`, the runs that are meant to fail among them (a failing-first run, a mutant, a focused runner of a seat's own). Its last line says whether the run met a script error; a run it calls invalid or stopped is not a green run. A seat's own `--script` entry point carries the guard of `tests/unit/test_entry_guard.gd` as its first statement, and a seat's tool that launches Godot launches the wrapper. No run sets `GODOT_SAFE` by hand.
- A lost gate is never mended in a task. A hard gate of spec 10.3 lost, a counted gate under its floor, a cap that would change a result, or a risk probe that fails what its risk says must hold: the task stops, saves its tables where this plan says, and reports to the controller, who takes it to the owner. No figure is loosened and no law is invented in a task.
- All results are persisted in the repo (the owner's standing instruction: "always persist all results, reports etc"): every probe run this plan cites leaves its output under `tests/perf/liquids/settling/logs/<run>/` and its tables in `tests/perf/liquids/settling/REPORT.md`, in the commit of the task that cites it.
- Each task below is marked with its kind: **law** (its core is a proof or a new law) or **normal** (built from a detailed brief). One reviewer per task.

## Review Focus

- A dead particle (amount 0: a gas particle stage 15 converted, a particle a remove emptied, waiting for the boundary's compaction) in a pair's cell: it must be absent to the stage, in no fill, no candidate, and never the "smallest" receiver of a share. Pinned by `settle_dead_particle_absent` (Task 3) and `share_dead_particle_is_no_receiver` (Task 6).
- Two keys of one class in a pair (plain water beside water that carries a solute, as the bridge's `ADD_SOLUTE` already makes): they share only within a key and never swap; the pair must end its passes and level by whole moves, with no error. Pinned by `share_two_keys_one_class` (Task 6).
- Three classes in one pair (no scene of the evidence has a third liquid): the slope of the middle class counts the denser below it and lifts the lighter above it, and an exchange tries the other classes in class order. Pinned by `potential_three_classes_slope` (Task 2) and `exchange_three_classes_order` (Task 5).
- A grid with no wall ring (the sandbox's world has open sky in row 0; every fixture has a ring): the pairs of the last row and column, a particle whose cell below is off the grid, a mirror at the quantum beside a face. Pinned by `settle_open_grid_edges` (Task 4) and `pair_mirror_at_the_face_quantum` (Task 3).
- A state whose sink credit lies outside `-POS_ONE` to `POS_ONE` (a save from another build, an edited save): the twin's arithmetic would hide what the device's word wraps. The twin asserts the range of a credit where it reads one, as it does where it stores one. Pinned by `sink_credit_read_in_range` (Task 9).

## What the spec left to the builder (its section 13), decided here

1. **Names.** The constants keep spec 7.1's working names. The twin's classes: `LiqSettlePotential` (the arithmetic), `LiqSettlePair` (one pair's view and its three ways of applying), `LiqSettleChoice` (the best candidate so far), `LiqSettleWhole` (moves, swaps, exchanges, the exchange with change), `LiqSettleShare` (shares, exchange shares), `LiqSettleSink` (the pace), `LiqSettleTally` (counters a probe may hand in; they never feed the stage), `LiqSettle` (the stage: phases, passes). The working state lives in the `LiqSettlePair` of the pair being run; `LiquidState` gains no array.
2. **Deduplication.** The twin skips a candidate whose class, amount and gates equal an earlier one's of the same kind and direction (it has the same value and loses the tie), except the upper particle of a swap, an exchange or an exchange with change in a vertical pair of more than one class (S18 values each on its own). A flag runs the plain walk, and a test holds the two equal on drawn pairs (Task 9). The device's form does not deduplicate.
3. **S15's `g` and `h`.** The twin forms them from the exact values at `t` = 1 and 2, as measured; the closed form is a second function, a test holds the two equal, and the device takes the closed form.
4. **The asserts of N1 to N9.** Each bound is a named static predicate of `LiqSettlePotential` or `LiqSettleSink`, asserted where the value is formed; its range row calls the predicate at the edge and one past (the manner of `LiqViscosity.weight_fits`).
5. **The size rule before the wire-in.** It is built as a second entry of `LiqMergeSplit` (`run_sized`) with the walk in force untouched, and its device form in `LiquidApplyPack` beside the form in force; Task 14 folds each into the one walk.
6. **The measuring's arms.** Three runs of every set on the wired working tree, a fourth only if R24 goes: M1 (R24 on, size rule on), M2 (R24 off, size rule on), M3 (R24 on, size rule off: the spike's own setting but for the design's three choices of risk 19), M4 (R24 off, size rule off). The dead band is not varied (spike 4 measured both).
7. **The GLSL formulation.** One stage file `liq_settle.glsl`, its part the phase (0 to 3), one invocation a cell, which runs the pair when its cell is the pair's `a` and returns otherwise. No arrival log and no cap that can change a result: a cell's order is the merge of the pair's two sorted runs filtered by each particle's present cell; classes and class sums are re-formed by scans; the pace's working state (a holder's accrued credit and its gain) lives in a scratch buffer of two words a particle slot, `settle_work`, that no state compares; the paced keys are a fixed array of 64, which the pass cap of 32 bounds exactly. The cell lists are rebuilt before every phase (no elision: that is the performance plan's). The stage's constants are `const int` lines of an include, held to `LiquidConstants` by a headless test. Should a cap prove necessary, Task 18 stops: the cap is a law, goes into the twin first and comes back as a ruling (spec 9.1).
8. **The probe's layout** is Task 12's and 13's Files block; its record is one `REPORT.md` section a run with the raw logs beside it. The reduced unit scenes and their names are Task 14's.
9. **The order of tasks** within C10's frame is this document's.

## File map

- `src/liquids/twin/`: create `settle_potential.gd`, `settle_pair.gd`, `settle_choice.gd`, `settle_whole.gd`, `settle_share.gd`, `settle_sink.gd`, `settle_tally.gd`, `stage_settle.gd`; modify `stage_buoyancy.gd`, `stage_divergence.gd`, `stage_mass.gd` (by C5's outcome), `stage_merge_split.gd`, `liquid_twin_solver.gd`.
- `src/liquids/`: modify `liquid_constants.gd`, `liquid_state.gd`, `liquid_math.gd`, `liquid_dispatch_plan.gd`, `liquid_gpu_frame.gd`, `liquid_gpu_solver.gd`, `liquid_apply_rest.gd` (its docstring).
- `src/shaders/liquids/`: create `liq_settle.glsl`, `liquid_settle.glslinc`; modify `liq_divergence.glsl`, `liq_g2p.glsl`, `liq_p2g.glsl` (by C5's outcome), `liq_merge_split.glsl`, `liquid_grid.glslinc`, `liquid_math.glslinc`, and the `// include-hash` lines of every stage.
- `tests/unit/`: create `test_liquid_settle_potential.gd`, `test_liquid_settle_pair.gd`, `test_liquid_settle.gd`, `test_liquid_settle_share.gd`, `test_liquid_settle_change.gd`, `test_liquid_settle_sink.gd`, `test_liquid_size_rule.gd`, `test_liquid_settle_scenes.gd`, `test_liquid_settle_pack.gd`, `test_settling_measure.gd`; modify `liquid_test_helpers.gd` and the suites spec 10.5 names.
- `tests/integration/liquids/`: create `liquid_settle_pack.gd`, `liquid_settle_states.gd`; modify `liquid_apply_pack.gd`, `liquid_apply_states.gd`, `liquid_scenarios_96.gd`, the parity tests and `test_liquid_scenarios_gpu.gd`.
- `tests/perf/liquids/settling/`: create `settling_measure.gd`, `settling_scenes.gd`, `settling_gates.gd`, `settling_probe.gd`, `REPORT.md`, `logs/`. Also `tests/perf/liquids/eruption_scene.gd` (the eruption's scene, shared by its probe and this one).

---

## Phase A: the twin's laws, standalone

Nothing in this phase is called by the substep or by the boundary's apply: the driver, stage 7, stage 13b, stage 3b and `LiqMergeSplit.run` are as they stand, and every replay pin of the suite stands. Each task's tests call the new code directly.

### Task 1 (normal): The constants, the credit's word, the motion mask, the stateless guard

**Files:**
- Modify: `src/liquids/liquid_constants.gd`, `src/liquids/liquid_state.gd`
- Test: `tests/unit/test_liquid_constants.gd`, `tests/unit/test_liquid_state.gd`, `tests/unit/test_substance_data.gd`, `tests/unit/test_static_guards.gd`

**Interfaces:**
- Produces in `LiquidConstants`, each with its derivation and whose it is (spec 7.1): `SETTLE_PASS_CAP := 32`, `SETTLE_RHO_SHIFT := 6`, `SETTLE_PV_W := 256`, `QUIET_SPEED_Q := 16_384`, `SHARE_CEIL_Q := FixedMath.FRAC_ONE`, `SHARE_MIN_Q := 1024`, `SHARE_PACE_Q := 157_286`, `SINK_Q := 10_922`, `SIZE_MAX_Q := 262_144`, `SIZE_MIN_Q := 16_384`; `W_SINK_CREDIT := 14` in place of `W_RESERVED_0` (`W_RESERVED_1 := 15` stays reserved and zero). `DENSITY_STIFFNESS_Q` stays until Task 16, the device's stage 7 being its last reader; its comment says so.
- Produces in `LiquidState`: `MOTION_WORD_MASK` with bit 14, 0x707F = 28_799 (spec 6.1, 10.5); `static func credit_in_range(value: int) -> bool` (`-POS_ONE` to `POS_ONE`), asserted by `set_particle` for word 14 as the amount's range is (N9). Word 14 is 0 in every state until Task 9 stores one, so no pin moves. The include's copy of the mask (`liquid_grid.glslinc`, 12415) follows in Task 16.

- [ ] **Step 1: Write the failing tests.** `liquid_constants_pinned` gains the ten values and the word's name. `settle_constants_derived`: `SHARE_PACE_Q == CellTestHelpers.make_props().viscosity_q[MERCURY]`; `SINK_Q == (2 * 65_536) / 12`; `SINK_Q * 204_800 / 221_184 == 10_112`, `10_112 * 157_286 / 314_572 == 5056` and `5056 * 12 == 60_672` (C9's aim at stage 13b's 60_660); `SIZE_MAX_Q == FRAC_ONE / 4 == 2 * SPAWN_AMOUNT_Q`; `SIZE_MIN_Q == FRAC_ONE / 64`; `QUIET_SPEED_Q == POS_ONE / 4`. In `test_substance_data.gd`, `substance_data_share_pace_is_mercury`: the registry's mercury `viscosity_q` equals `SHARE_PACE_Q` (C2: a retuned mercury is seen). `state_motion_word_mask` (the test in force, re-derived): the mask is 28_799, a differing store of word 14 sets the flag, of word 15 does not. `state_credit_range`: 65_536 and -65_536 are in, 65_537 and -65_537 out. `guard_liquids_hold_no_static_state`: no `static var` in any file of `src/liquids/twin/`, none in `src/liquids/` but `liquid_gpu_frame.gd`'s `_nonce`, and no `OS.get_environment` or `OS.has_environment` under `src/liquids/`, `src/liquids/twin/` or `src/cells/`; two fixture strings prove the scanner. (A stage is a function of the state; this guard is also what cannot pass while Task 14's temporary switches stand.)
- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run both gates; PASS, 754 tests and the new ones.**
- [ ] **Step 5: Commit** `feat(liquids): the settle stage's constants, the sink credit's word and the stateless guard`

### Task 2 (law): The potential: S6, S13, N2 to N5, N8

**Files:**
- Create: `src/liquids/twin/settle_potential.gd`
- Test: create `tests/unit/test_liquid_settle_potential.gd`

**Interfaces:**
- Produces `class_name LiqSettlePotential`, static and without state. Class densities and class sums are `PackedInt64Array`s indexed by class, densest first. `class_of(density_q: int) -> int` (`>> SETTLE_RHO_SHIFT`); `excess(fill: int) -> int` (`max(0, fill - FRAC_ONE)`); `weight(p: int) -> int` (`SETTLE_PV_W * max(0, p)`); `comp_change(fill: int, fill_after: int, w: int) -> int` (`(e' - e) * (e' + e + w)`, N2); `slope(rho: PackedInt64Array, sums: PackedInt64Array, k: int, hh: int) -> int` (spec 6.4's `D`, N4); `cell_change(rho, sums, k: int, x: int, hh: int) -> int` (`x * (D + rho_k * x)`); `transfer(rho, sums_a, sums_b, k: int, t: int, hh_a: int) -> int` (`td`: `t` of class k from a to b, negative the other way; the arrays untouched); `transfer_pair(rho, sums_a, sums_b, k1: int, t1: int, k2: int, t2: int, hh_a: int) -> int` (the second valued on the sums as the first left them, the arrays restored); `optimum(rho, sums_a, sums_b, k: int, fill_a: int, fill_b: int, w_a: int, w_b: int, hh_a: int, gravity: bool) -> int` (S13's `t*`, every division by `LiquidMath.div_oriented_i64`; with `gravity` false `t_g` reads 0, N5's closed pass); `guard_open(x_hi: int, rho_hi: int, f_hi: int) -> bool` (N5: `((rho_hi * x_hi >> 20) + 1) * (FRAC_ONE + f_hi + x_hi) < 2^40`); `less(dcomp: int, dgrav: int, best_dcomp: int, best_dgrav: int) -> bool` (the strict lexicographic order); `fits_62(v: int) -> bool`. `hh_a` is `FRAC_ONE` for a vertical pair and 0 for a horizontal one; cell b's height is 0.

- [ ] **Step 1: Write the failing tests** (every figure derived in its comment; spec 6.10 gives the worked ones):
  - `potential_changes_match_whole_forms`: `comp_change` and `cell_change` against `e * e + e * w` and `sum of rho_k * s_k * (2 * hh + 2 * b_k + s_k)` formed whole, on small numbers, for one class and two, in both cells of a vertical pair.
  - `potential_three_classes_slope` (Review Focus): `rho = [221_184, 40_960, 16_384]`, `sums = [100, 200, 300]`, `hh = 0`: `slope(k = 1) == 34_406_400` (`40_960 * 600 + 2 * 16_384 * 300`) and `cell_change(k = 1, x = 10) == 348_160_000`, equal to the whole form's difference (10_260_480_000 less 9_912_320_000).
  - `potential_worked_change`: water at 600_000 and 400_000 q, horizontal: the slopes 19_660_800_000 and 13_107_200_000, `optimum == 100_000`, `transfer(t = 100_000) == -327_680_000_000_000`.
  - `potential_first_swap_value`: a holds mercury 131_072 and water 917_504 over b of water 1_048_576: `transfer_pair(mercury, 131_072, water, -131_072) == -56_294_995_342_131_200` with its four terms as spec 6.10 lists them, and `comp_change` 0 in both cells; the grain's `-854_165_915_959_296` for 16_573 q of sand (class 40_960) the same way.
  - `potential_optimum_level`: one class, neither cell over: `(F_a - F_b) / 2` truncated toward 0 (5 gives 2, -5 gives -2).
  - `potential_optimum_film`: 80_000 q of mercury over a cell at 968_726 q: the interval's top 79_850, `t_g` 79_925, `t* == 79_850`.
  - `potential_optimum_compression_point`: `F_a = FRAC_ONE + 100_000`, `F_b = FRAC_ONE - 20_000`, weights 0: `t* == 60_000` (both cells end 40_000 over); with `p_a = 100`, `p_b = 0`: 66_400.
  - `potential_pv_lower_pressure`: a cell over by one particle of 131_072 beside a cell exactly full: the move's `dcomp == 131_072 * 256 * (p_b - p_a)`, negative only toward the lower pressure.
  - `potential_weight_clamps`: `weight(-5) == 0`.
  - `potential_lexicographic`: `(-1, +10^15)` is less than `(0, -10^15)`; equal pairs are not less.
  - `potential_guard_edges` (N5): for a whole cell's particle of mercury (`x_hi = 2^20`, `rho_hi = 221_184`) open at `f_hi = 2_873_852` and closed at `2_873_853` (2.74 cells); for a quarter-cell particle open at 18_573_028 and closed one past (17.7 cells).
  - Range rows, one a bound (exact T3), each driving the predicate at its edge and one past with `BigIntHelpers` for the true value: `potential_range_comp_change` (N2: a net amount of 2^20, `e' + e + w` just under 2^40), `potential_range_compression_point` (N3), `potential_range_slope` (N4: a word fill, `rho` 1_048_575), `potential_range_gravity` (N5: under the open guard every `cell_change` is under 2^62 at the guard's edge), `potential_range_class_density` (N8: `class_of(131) == 2`).
- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement**, the asserts beside each formed value. - [ ] **Step 4: Run both gates; PASS.**
- [ ] **Step 5: Commit** `feat(liquids): the settle stage's potential, by its change, with its bounds`

### Task 3 (law): The pair: S3, S4, S5, S9, N1, the fit predicate

**Files:**
- Create: `src/liquids/twin/settle_pair.gd`
- Modify: `src/liquids/twin/stage_buoyancy.gd` (one function added), `tests/unit/liquid_test_helpers.gd`
- Test: create `tests/unit/test_liquid_settle_pair.gd`

**Interfaces:**
- Consumes: `LiqSettlePotential`; this substep's `type`, `fill_all`, `dominant`, `p`, the obstacle mask, `substance_density`.
- Produces `LiqBuoyancy.carried_fit(s: LiquidState, i: int) -> bool`: `carried_below` with "does not fit" (`fill_all[below] + amount > FRAC_ONE`) in place of "full"; the other clauses as they stand. `carried_below` is untouched until Task 14 folds the two.
- Produces `class_name LiqSettlePair`, `_init(s: LiquidState, a: int, b: int, horizontal: bool)`, read once at the pair's start: `a`, `b`, `horizontal`, `hh_a`, `rho`, `sums_a`, `sums_b`, `fill_a`, `fill_b` (exact sums over the live particles, the out ones included; asserted words, N1), `w_a`, `w_b`, `loud` (S5: any live particle at `QUIET_SPEED_Q` or more on an axis, or a pair of gas alone), `gas_alone` (C11: no live `KIND_LIQUID` or `KIND_SEDIMENT` particle in either cell). `members(side: int) -> PackedInt32Array` (side 0 is a, 1 is b: the live particles in the cell now, ascending index: S3's order, whatever crossed); `takes_part(i: int) -> bool` (S4: not in flight, and not gas unless `gas_alone`); `class_at(i: int) -> int` (the index into `rho`); `key_of(i: int) -> int` (equal exactly when substance, kind, `solute_a` and `solute_b` are); `amount_of(i: int) -> int`; `side_of(i: int) -> int`. Three ways of applying, each keeping the sums and fills current: `cross(i: int) -> void` (S9: the mirror across the shared face, the velocity and the carry of the crossed axis zeroed, the result asserted inside the pair), `swap(i: int, j: int) -> void` (both position words exchanged, the crossed axis zeroed on both), `pass_amount(giver: int, receiver: int, d: int) -> void` (S14: `d` of the amount and `E * d / A` of the energy and of each solute amount, floors, all of it when `d` is the whole amount; no other word). `static func in_flight(s: LiquidState, i: int) -> bool` (S4's three clauses with `carried_fit`).
- Produces in `LiquidTestHelpers`: `settle_pair(horizontal: bool) -> LiquidState` (a walled state whose two open cells are `a = width + 1` and `b = a + 1` or `a + width`, a floor under them); `lay(s: LiquidState, cell: int, sub: int, kind: int, amounts: Array[int]) -> PackedInt32Array` (a particle an amount, in the cell's sub-cell slots in order, velocity 0; the indices); `settle_fields(s: LiquidState) -> void` (stages 1 to 3c, `LiqClear` to `LiqDensity`, so that the fields are this substep's; `p` is the test's to set).

- [ ] **Step 1: Write the failing tests:**
  - `pair_classes_by_shift`: mercury 221_184, sand 40_960, water 16_384, steam 9, densest first; on a table of three liquids at `density_q` 1_048_576, 1_048_639 and 1_048_640 the first two are one class (16_384) and the third another (16_385).
  - `pair_order_by_index_after_crossing`: indices 0 and 2 in a, 1 and 3 in b; after `cross(2)`, `members(1) == [1, 2, 3]` and `members(0) == [0]`.
  - `settle_dead_particle_absent` (Review Focus): a particle at amount 0 in a is in no `members`, no fill and no sum.
  - `pair_out_particles_count`: a gas particle beside liquid and a flying one are in `fill_a` and the sums and `takes_part` is false for both.
  - `pair_flight_clauses`: each clause of S4 on its own: in an `AIR` cell over an `AIR` cell with room, in flight; in a `FLUID` cell, not; over a cell it does not fit whose majority is not lighter, over an obstacle and over the grid's end, not (carried); over a `FLUID` cell with room, not (seated).
  - `pair_gas_alone`: every live particle gas: `gas_alone`, `loud`, and the gas takes part; with 1 q of water in either cell: not `gas_alone`, the gas is out.
  - `pair_quiet_gate_edge`: a speed of 16_383 on both axes is quiet, 16_384 on either is loud, and an out particle's speed counts.
  - `pair_mirror_both_axes`: the horizontal pair of `settle_pair`, `b` in column 2: `pos_x` 100_000 becomes 162_143 (`2 * 131_072 - 1 - 100_000`) and back; `pos_y` kept; `vel_x` and `carry_x` 0, `vel_y` and `carry_y` kept; the vertical pair likewise on y. `pair_mirror_at_the_face_quantum` (Review Focus): `pos_x = face - 1` becomes `face`, and `face` becomes `face - 1`.
  - `pair_swap_positions`; `pair_pass_amount_proportion`: a giver of 200_000 q, energy 1001, solute amounts 7 and 0, `d = 50_000`: 250 of the energy and 1 of the solute pass, 751 and 6 stay, position, velocity and carries untouched; `d` the whole amount passes everything and leaves the giver dead.
  - `pair_fill_is_a_word` (N1): the predicate at `2^31 - 1` and one past.
  - `buoyancy_carried_fit_edge`: over a cell with exactly the particle's room, not carried; with one quantum less, carried.
- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run both gates; PASS.**
- [ ] **Step 5: Commit** `feat(liquids): the settle pair: classes, keys, order, who takes part, the mirror`

### Task 4 (law): The stage and whole moves: S1, S2, S7's pass, S16, N5's closed pass, C11

**Files:**
- Create: `src/liquids/twin/settle_choice.gd`, `src/liquids/twin/settle_whole.gd`, `src/liquids/twin/settle_tally.gd`, `src/liquids/twin/stage_settle.gd`
- Test: create `tests/unit/test_liquid_settle.gd`

**Interfaces:**
- Consumes: `LiqSettlePair`, `LiqSettlePotential`, `LiqCellLists.run`.
- Produces `class_name LiqSettleChoice`: the best candidate of a pass, `kind` (`NONE := 0`, `MOVE_AB := 1`, `MOVE_BA := 2`, `SWAP := 3`, `EXCHANGE := 4`, `SHARE := 5`, `XSHARE := 6`, `CHANGE := 7`), `dcomp`, `dgrav` (both 0 at the start, so a candidate stands only strictly under `(0, 0)`), and what its kind applies (`i`, `j`, `dir`, `klass`, `m`, `giver`, `receiver`, `amount`); `offer(kind: int, dcomp: int, dgrav: int) -> bool` (takes the candidate when it is strictly less: ties stay with the first).
- Produces `class_name LiqSettleTally`: `taken: PackedInt64Array` (by kind), `passes_closed`, `pairs_capped`, `waits`, `no_receiver`, `valuations_most`, `books_bad`. A stage handed none counts nothing; no count feeds a law.
- Produces `class_name LiqSettleWhole` with `static func moves(pair: LiqSettlePair, best: LiqSettleChoice, gravity: bool, plain: bool) -> void` (S7's candidates 1 and 2: each taking-part particle of a in a's order, then of b; in a loud pair, a closed pass or a pair of gas alone only with `dcomp < 0`).
- Produces `class_name LiqSettle`: `const REVERSED := 1`, `const PLAIN := 2`; `static func run(s: LiquidState, flags: int = 0, tally: LiqSettleTally = null) -> void` (S2: the four phases in order, `LiqCellLists.run` before each; with a tally, the books of `books` before and after and `books_bad` on a difference); `run_phase(s: LiquidState, phase: int, flags: int = 0, tally: LiqSettleTally = null) -> void` (the lists must be current); `run_pair(s: LiquidState, a: int, b: int, horizontal: bool, flags: int = 0, tally: LiqSettleTally = null) -> void` (up to `SETTLE_PASS_CAP` passes: the guard of N5 read at each pass's start, every candidate valued on the pair as it stands, the least taken and applied); `pairs_of(s: LiquidState, phase: int, reversed: bool) -> PackedInt32Array` (the pairs that run, `[a, b, ...]`, in walk order); `books(s: LiquidState) -> PackedInt64Array` (a substance's amount, energy and amount held as a solute). The stage writes particle words and the cell lists it rebuilds, nothing else (S1).

- [ ] **Step 1: Write the failing tests:**
  - `settle_phase_pairings`: a 4x4 open grid with a particle in every cell: 8, 4, 8 and 4 pairs in phases 0 to 3, x to `width - 2` and y to `height - 2`, no cell twice in a phase; a pair with an obstacle cell and a pair with no live particle are not in the list; `REVERSED` gives the same pairs in the opposite order.
  - `settle_move_down_when_it_fits` (S16): one water particle of 131_072 q over a cell of seven: it crosses, `dcomp` 0 and `dgrav == -562_949_953_421_312` (`2 * 16_384 * 131_072 * (917_504 + 131_072 - 1_048_576 - 131_072)`); over a cell of 917_505 q it stays in its cell.
  - `settle_level_whole_move`: on a floor, three eighths of water beside one: one crosses (`dgrav == -562_949_953_421_312`), leaving two and two; two beside one: no particle changes cell (the change is 0, not a descent).
  - `settle_relief_before_gravity`: a lower cell of nine eighths under a cell with room gives one particle up, against gravity.
  - `settle_pv_toward_lower_pressure`: a cell over by a particle beside a full one passes it when `p_a > p_b` and keeps it when `p_a < p_b`.
  - `settle_loud_pair_takes_only_relief`: at a speed of 16_384 the pair of `settle_level_whole_move` moves nothing, and a pair one particle over still relieves.
  - `settle_ties_to_first`: of two equal particles the lower index crosses.
  - `settle_pass_cap`: 40 particles of 16_384 q over an empty cell: exactly 32 cross in one run of the pair, `pairs_capped == 1`.
  - `settle_guard_closed_pass` (N5, H2): three whole-cell particles of mercury in a beside an empty b on a floor, `p` 0: the first pass is closed (`passes_closed == 1`) and takes the one move that relieves; the second is open and finds nothing: a holds two, b one.
  - `settle_gas_alone_relieves` (C11): nine eighths of steam beside an empty cell: one crosses and nothing more (eight and one stand: no levelling). `settle_gas_beside_liquid_never_moves`; `settle_flying_particle_untouched`.
  - `settle_open_grid_edges` (Review Focus): a 3x3 state with no obstacle at all, liquid in the last row and the last column: the four phases run, a bottom-row particle is carried by the grid's end, no index leaves the grid.
  - `settle_stage_writes_particles_only`: after a run that moves particles, `type`, `fill_all`, `dominant`, `p` and the cell sums are word for word what `settle_fields` left.
  - `settle_reversed_walk_equal`: a 6x5 scene of these candidates hashes alike under `flags` 0 and `REVERSED`.
  - In `test_static_guards.gd`, the float-free walk's test names `stage_settle.gd` and `settle_potential.gd` among the files it scanned (spec 10.4's last line).
- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run both gates; PASS.**
- [ ] **Step 5: Commit** `feat(liquids): the settle stage standalone: phases, passes and whole moves`

### Task 5 (law): Swaps and exchanges: S7's third and fourth candidates, S8

**Files:**
- Modify: `src/liquids/twin/settle_whole.gd`, `src/liquids/twin/stage_settle.gd`
- Test: `tests/unit/test_liquid_settle.gd`

**Interfaces:**
- Produces `LiqSettleWhole.swaps(pair: LiqSettlePair, best: LiqSettleChoice, gravity: bool, plain: bool) -> void` (taking-part particles of different classes, i in a's order and for each i, j in b's order) and `LiqSettleWhole.exchanges(pair: LiqSettlePair, best: LiqSettleChoice, plain: bool, tally: LiqSettleTally) -> void` (S8: only with more than one class, never in a loud pair or a closed pass; a to b then b to a; for each particle and each other class in class order the walk and its tries: the first m - 1 when the sum at m passes the particle's amount and m > 1, the first m, and all of them when every one falls short), valued by `transfer_pair`. `run_pair` calls them after the moves.
- The pace of Task 9 will make a vertical swap or exchange wait for a credit. So that these tests stand then, every particle of the upper cell in a vertical test of this task and of Task 8 is laid with word 14 at `POS_ONE`: nothing reads it yet, and under Task 9 the passage is due at once.

- [ ] **Step 1: Write the failing tests:**
  - `swap_first_of_a_sinking_tracer`: spec 6.10's pair (mercury 131_072 and water 917_504 over water 1_048_576): each move is refused (it puts a cell over), the swap is taken (`taken[SWAP] == 1`, the one-for-one exchange ties and comes later), the mercury is in b and both fills stand.
  - `swap_not_within_a_class`: two water particles of unequal amounts are never swapped.
  - `exchange_one_for_two`: a mercury particle of 262_144 q in a full a over b of eight water eighths: one for two, `dgrav == -112_589_990_684_262_400`, both cells exactly full after.
  - `exchange_three_tries`: a mercury particle of 300_000 q in a full a over b of seven water eighths and one particle of 93_216 q, last in order: the try of m - 1 = 2 is taken (`dcomp` 0, `dgrav == -130_149_741_135_659_008`; b ends exactly full, a 37_856 q under) and the try of m = 3 is refused (it puts a over); with a 93_216 q under a cell and b 93_216 q over (eight eighths and that particle), `p` 0: the try of m = 3 is taken (`dcomp == -8_689_222_656`, which the lone move up ties, and `dgrav == -125_930_869_956_280_320`, which it does not), both cells exactly full after; a whole-cell particle of mercury over five eighths of water: all five cross.
  - `exchange_three_classes_order` (Review Focus): mercury over a cell of sand and water: the tries are valued for sand, then water, and the candidate of least `dgrav` is taken.
  - `exchange_not_in_loud_pair`; `exchange_needs_two_classes`.
- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run both gates; PASS.**
- [ ] **Step 5: Commit** `feat(liquids): the settle stage's swaps and one-for-many exchanges`

### Task 6 (law): Shares: S10 to S14, N6

**Files:**
- Create: `src/liquids/twin/settle_share.gd`
- Modify: `src/liquids/twin/settle_pair.gd` (the paced keys), `src/liquids/twin/stage_settle.gd`
- Test: create `tests/unit/test_liquid_settle_share.gd`

**Interfaces:**
- Produces `LiqSettlePair.paced: Dictionary` (the keys marked in this pair in this phase) and `class_name LiqSettleShare` with `static func paced_amount(t: int, viscosity_q: int) -> int` (S12: with `v = max(1, viscosity_q)`, the whole of `t` when `v <= SHARE_PACE_Q`, else `max(1, |t| * SHARE_PACE_Q / v)` with the sign of `t`) and `static func shares(pair: LiqSettlePair, s: LiquidState, best: LiqSettleChoice, gravity: bool) -> void` (S10: for each key held by taking-part particles in both cells, in the order of its first particle in a, and not paced: the givers and receivers, the limits, `optimum`, the remainder rule (both least amounts read `FRAC_ONE + 1` in a loud pair), the clamp, the dead band, the pace; valued by `comp_change` and `transfer`; in a loud pair or a closed pass a candidate only with `dcomp < 0`). `run_pair` applies a share by `pass_amount` and marks a paced key.

- [ ] **Step 1: Write the failing tests:**
  - `share_worked_change`: on a floor, three water particles of 200_000 q beside two (600_000 and 400_000 q): no whole move descends, the optimum is 100_000, water passes 50_000 (half), valued `-245_760_000_000_000`, from a's first particle to b's first; a second pass of the same phase takes nothing (the key is paced); the next run of the pair shares again. The same amounts of the fixture's mercury pass 100_000 whole.
  - `share_film_tops_up`: a film particle of 80_000 q of mercury over a cell at 968_726 q (seven eighths and 51_222): 79_850 q pass to the lower cell's smallest particle, the lower cell holds `FRAC_ONE` exactly, 150 q stay above; water's first share is 39_925.
  - `share_remainder_rule_edge`: an optimum one quantum under the giver cell's least particle is shared; at the least particle there is no share and that particle crosses whole.
  - `share_ceiling`: a receiver at `FRAC_ONE` is none (`t_hi == 0`); the limits by `FRAC_ONE - amount` of the smallest receiver.
  - `share_dead_band_edge`: on a state with the registry's table, fills 2047 q apart share nothing (`|t| = 1023`) in mercury and in oil alike; 2048 apart (`|t| = 1024`) mercury passes 1024 and oil 219 (`1024 * 157_286 / 734_003`): the band is on the optimum, before the pace.
  - `share_pace_fractions`: `paced_amount(100_000, v)` on the registry's liquids: mercury 100_000, water 50_000, acid 37_499, oil 21_428; `paced_amount(1024, 200_000_000) == 1` and `(-1024, 200_000_000) == -1`; a viscosity of 0 shares the whole.
  - `share_vertical_and_horizontal`; `share_books_hold` (G3: `LiqSettle.books` equal before and after, energy and solutes with the remainder at the giver).
  - `share_dead_particle_is_no_receiver` (Review Focus): a dead particle of the key in the receiving cell is neither giver nor receiver.
  - `share_two_keys_one_class` (Review Focus): plain water and water with a solute at different fills each side: shares pass only within a key, no swap is valued, the pair ends its passes.
  - `share_amounts_at_the_ends` (risk 14): a giver of 1 q, a receiver at `FRAC_ONE - 1`, and a particle of `FRAC_ONE` on each side: no assert, the books hold.
  - `share_range_words` (N6): `|t| * SHARE_PACE_Q` under 2^39 at `|t| = 2^20`; `E * d / A` at `E = 2^31 - 1`.
- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run both gates; PASS.**
- [ ] **Step 5: Commit** `feat(liquids): the settle stage's shares: the remainder under one particle, the dead band, the pace`

### Task 7 (law): Exchange shares: S15, N7

**Files:**
- Modify: `src/liquids/twin/settle_share.gd`, `src/liquids/twin/settle_potential.gd`, `src/liquids/twin/stage_settle.gd`
- Test: `tests/unit/test_liquid_settle_share.gd`

**Interfaces:**
- Produces `LiqSettlePotential.xshare_gh(rho, sums_a, sums_b, k1: int, k2: int, hh_a: int) -> PackedInt64Array` (`[g, h]` from the exact changes at `t` = 1 and 2: `h = (E(2) - 2 * E(1)) / 2`, `g = E(1) - h`), `xshare_gh_closed(...)` with the same parameters (`g` from the slopes, `h = 2 * |rho(k1) - rho(k2)|`) and `xshare_amount(g: int, h: int, t_max: int) -> int` (0 when `g >= 0`, else `min(t_max, -g / (2 * h))`, the quotient compared as `|g| >= 2 * h * t_max` before it is formed, N7); `LiqSettleShare.exchange_shares(pair: LiqSettlePair, s: LiquidState, best: LiqSettleChoice) -> void` (S15: only with more than one class, never in a loud pair or a closed pass, and offered only when the best so far has `dcomp == 0`; `k1` in the order of its first particle in a and for each, `k2` in the order of its first particle in b; paced by the more viscous substance, both keys then marked). Applied as two `pass_amount`s.

- [ ] **Step 1: Write the failing tests:** `xshare_gh_two_forms` (three pairs by hand and 256 drawn by `FixedMath.hash32`: the two forms are equal, `h` positive whenever the classes differ); `xshare_none_when_g_not_negative`; `xshare_amount_and_bands` (`t_max` under `max(2, SHARE_MIN_Q)`: none; `t` under `SHARE_MIN_Q`: none; else the truncated quotient held to `t_max`, the least of the two givers' amounts and the two receivers' room); `xshare_vertical_sorts` (two full cells, each holding mercury and water in particles no swap or exchange fits: mercury passes down and water up by the same amount, both fills stand, `dgrav` as derived); `xshare_horizontal_levels_an_interface`; `xshare_paced_by_the_more_viscous` (mercury with water passes half of `t`, both keys paced); `xshare_only_when_nothing_lowers_compression`; `xshare_not_in_loud_pair`; `xshare_range_quotient` (N7).
- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run both gates; PASS.**
- [ ] **Step 5: Commit** `feat(liquids): the settle stage's exchange shares`

### Task 8 (law): The exchange with change: S17 (C8, R169)

**Files:**
- Modify: `src/liquids/twin/settle_whole.gd`, `src/liquids/twin/stage_settle.gd`
- Test: create `tests/unit/test_liquid_settle_change.gd`

**Interfaces:**
- `LiqSettleWhole.exchanges` gains, after the tries of each particle i and class `kc`: when the walk's sum passes `a_i` at its m-th particle `j_m` (m may be 1), `need = a_i` less the sum of the first m - 1; the receiver is the smallest particle of `j_m`'s key with `amount + need <= FRAC_ONE` among the source cell's taking-part particles other than i and then the m - 1 that cross, ties to the first, each in its order; no receiver, no candidate (`tally.no_receiver`). Its value is `transfer_pair(k_i, a_i, kc, -a_i)` with `dcomp` 0; it is offered only when the best so far has `dcomp == 0`. Applied: i crosses, the m - 1 cross back, `j_m` passes `need` to the receiver by `pass_amount`; neither `j_m` nor the receiver moves.

- [ ] **Step 1: Write the failing tests:**
  - `change_grain_value`: a sand grain of 16_573 q with water of 114_499 q and seven eighths in a, over eight eighths of water: `dgrav == -854_165_915_959_296`; after it the grain is in b whole, b's first eighth holds 114_499, a's particle of 114_499 holds 131_072, and both fills are `FRAC_ONE`.
  - `change_receiver_and_its_tie`: the receiver among the source cell's particles; among the m - 1 that cross when the source cell holds none of the key; of two equal, the source cell's first.
  - `change_ceiling_refuses_a_receiver`: `amount + need` one quantum over `FRAC_ONE` is no receiver.
  - `change_no_receiver_no_candidate` (risk 16): a grain in a cell of oil over a cell of water eighths, m = 1: nothing is taken, `no_receiver == 1`, the grain stays.
  - `change_fitting_swap_wins_the_tie`; `change_remainder_carries_energy_and_solutes`; `change_nothing_in_loud_pair`; `change_only_when_nothing_lowers_compression`.
  - `change_amounts_at_the_ends` (risk 14): a grain of 1 q, and a particle of `FRAC_ONE` against eighths.
- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run both gates; PASS.**
- [ ] **Step 5: Commit** `feat(liquids): the exchange with change: an irregular amount passes through full cells`

### Task 9 (law): The sink pace: S18, N9, and the walk's two exactness tests

**Files:**
- Create: `src/liquids/twin/settle_sink.gd`
- Modify: `src/liquids/twin/settle_pair.gd`, `settle_whole.gd`, `settle_share.gd`, `stage_settle.gd`; `tests/unit/liquid_test_helpers.gd` (`every_kind_scene`)
- Test: create `tests/unit/test_liquid_settle_sink.gd`; `tests/unit/test_liquid_settle.gd`

**Interfaces:**
- Produces `class_name LiqSettleSink`: `static func gain(rho_h: int, rho_l: int, viscosity_q: int) -> int` (`SINK_Q * (rho_h - rho_l) / rho_h`, then `* SHARE_PACE_Q / v` when `v > SHARE_PACE_Q`, floors, at least 1); `static func credit_fits(v: int) -> bool`; and an instance a pair, made for a vertical pair of more than one class and held as `LiqSettlePair.sink` (null otherwise): `_init(pair: LiqSettlePair, s: LiquidState)` (the upper cell's particles and every class's largest `viscosity_q`, read at the pair's start; each stored credit read asserted in range); `gain_of(k1: int, k2: int) -> int` (the medium the class of the two with the larger amount in the pair's two cells as they stand, the more viscous on a tie); `due(holder: int, k1: int, k2: int) -> bool` (the first valuation of a holder in the pair adds that candidate's gain to its stored credit and keeps both; true when the accrued credit is at least `POS_ONE`; false marks a wait); `pay(holder: int) -> void` (`POS_ONE`, and the gain as well when the pair's upper row is even); `share_cap(k1: int, k2: int) -> int` (`FRAC_ONE * g / POS_ONE`); `finish() -> void` (each holder's accrued credit stored held to `-POS_ONE` and `POS_ONE`; every live particle that was in the upper cell at the pair's start and was no holder stored 0); `waited: bool`.
- `swaps`, `exchanges` and the exchange with change ask `pair.sink.due(...)` for a candidate with `dcomp == 0` and `dgrav < 0` before it stands, and are never deduplicated on the upper particle then; the holder is the upper cell's particle (the swap's particle of a; the exchange's single particle a to b; the first of the group's walk b to a, which for an exchange with change of m = 1 is `j_m`). `exchange_shares` holds its amount, after S12's pace, to `max(1, min(t, share_cap))` in such a pair. `run_pair` pays on taking, calls `finish` at the pair's end, and counts `tally.waits` for a pair that waited.

- [ ] **Step 1: Write the failing tests:**
  - `sink_gain_table`: on the registry's table (classes mercury 221_184, sand 40_960, acid 22_937, water 16_384, oil 13_107): mercury in water 5056, in acid 3670, in oil 2201, sand in water 3276, water rising in mercury 10_112, oil rising in water 1092; `gain(3, 2, 0) == 3640` and `gain(1_048_575, 1_048_574, 0) == 1` (the floor).
  - `sink_medium_by_amount_and_tie`: the larger amount of the two classes names the medium; equal amounts, the more viscous; `v` the largest `viscosity_q` among the medium's live particles' substances.
  - `sink_holders`: of a swap, of an exchange each way and of an exchange with change with m = 1.
  - `sink_column_passages`: a walled column of seven full cells, six of water under one whose first eighth is mercury, `p` 0, the stage alone run a substep at a time (`settle_fields`, then `LiqSettle.run`): the tracer changes row at runs 13, 26, 39, 52, 65 and 78 and at no other, its credit after run 13 is 192 (`13 * 5056 - 65_536`), and the same holds with the column one row lower (the gain paid ahead on an even upper row).
  - `sink_reset_of_a_non_holder`: an upper particle that held no candidate ends the pair with a credit of 0. `sink_stored_range`: an accrued credit past `POS_ONE` is stored as `POS_ONE`.
  - `sink_credit_read_in_range` (Review Focus): `credit_fits` at `POS_ONE` and one past, both signs.
  - `sink_exchange_share_cap`: 80_896 q for mercury in water.
  - `sink_not_paced`: a horizontal pair, a move, a share within a class and a candidate that lowers compression are taken with a credit of 0.
  - `sink_waiting_pool_is_awake`: a waiting pair stores a grown credit and sets `changed[flag]`; with the tracer in the floor row a run of the stage sets no flag and moves no word.
  - `sink_shares_leave_credits`: a share, an exchange share and a change's remainder leave giver's and receiver's word 14.
  - `sink_range_products` (N9): `SINK_Q * (rho_h - rho_l)` under 2^34, `g * SHARE_PACE_Q` under 2^32, `FRAC_ONE * g` under 2^34, the accrued credit under `2 * POS_ONE`.
  - In `test_liquid_settle.gd`: `settle_every_kind_scene_vacuity` (a scene, `LiquidTestHelpers.every_kind_scene() -> LiquidState`, on which twelve runs of the stage take every kind: `taken[k] > 0` for k 1 to 7); `settle_reversed_walk_every_kind` (its hash after the twelve runs is the same under `REVERSED`: S2, H6 at unit scale); `settle_plain_walk_equal` (the same under `PLAIN`, and on 256 drawn pairs word for word: the deduplication is exact).
- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run both gates; PASS.**
- [ ] **Step 5: Commit** `feat(liquids): the sink pace: a credit a particle, by the two densities and the medium's viscosity`

### Task 10 (law): The size rule and the credit at the boundary: spec 6.11 and 6.9, on the twin

**Files:**
- Modify: `src/liquids/twin/stage_merge_split.gd`
- Test: create `tests/unit/test_liquid_size_rule.gd`; `tests/unit/test_liquid_boundary.gd` (the credit's tests)

**Interfaces:**
- Produces `LiqMergeSplit.run_sized(s: LiquidState, tick: int, run_seed: int) -> bool`, the boundary's walk with the size rule; `run` is as it stands. Per cell, in the walk's order: the mend (while the cell holds a sliver, a live particle under `SIZE_MIN_Q`, that has a partner, the lowest-index such sliver joins its lowest-index partner into the lower index by `_join`; a partner is another live particle of its key in the cell whose amount with the sliver's is at most `SIZE_MAX_Q`; whatever the cell's count); then the merge in force, unchanged; then the split pass over the cell's list, each particle once in list order: a particle splits by the split's law in force (halves, the odd quantum with the original, the half inside its cell by R91, only while the pool has a free slot) when its amount is above `SIZE_MAX_Q` whatever the cell's count, or above `SPAWN_AMOUNT_Q` in a cell under `SPLIT_BELOW`; at most `SPLIT_BELOW - 1` splits a cell a boundary by the two clauses together. Returns whether anything was mended, merged or split (R29's wake).
- `_join` takes the credit among its means (`W_SINK_CREDIT` in `MEAN_WORDS`: the amount-weighted mean by orientation; N9's two products under 2^36). With every credit 0 this changes no word of the walk in force. A split's half is a copy of its particle's words, the credit among them, as built.

- [ ] **Step 1: Write the failing tests:**
  - `size_mend_partner_and_ceiling`: a sliver of 16_383 q joins the lowest-index partner of its key into the lower index, in a cell of two particles as in one of twenty; 16_384 q is no sliver; a partner whose amount with the sliver's is 262_145 is none; a sliver alone of its key stays.
  - `size_division_edge`: in a cell of four particles, 262_144 q stays and 262_145 q becomes 131_073 and 131_072.
  - `size_cap_of_three`: five particles above `SIZE_MAX_Q` in one cell: three split at this boundary, two at the next.
  - `size_whole_cell_in_two_boundaries`: a particle of `FRAC_ONE` alone in its cell is four of 262_144 after two walks.
  - `size_mend_merge_split_in_one_cell`: one cell that mends, merges and splits at one boundary, in that order.
  - `size_moves_nothing_between_cells`: every cell's amount of every key is what it was, and every half lies in its particle's cell (liquids 7.4's mirror law).
  - `size_walk_in_force_within`: on the states of the split and merge tests in force (`merge_above_merges_lowest_pair`, `split_below_halves` and the R75, R78, R91 and R108 tests) `run_sized` gives what `run` gives.
  - `size_returns_reshaped`: true on a mend alone and on a division alone, false on a cell that does neither.
  - In `test_liquid_boundary.gd`: `credit_merge_and_mend_mean` (a merge of amounts 100_000 and 31_072 with credits 60_000 and 0 leaves 45_776, and -60_000 leaves -45_776; a mend by the same law on a sliver's amounts), `credit_split_copies`, `credit_spawn_and_spigot_zero` (`LiqSpawn` and `LiqSpigot` write word 14 as 0), `credit_edits_leave_it` (a REMOVE, a SET_ENERGY, a SCALE_SOLUTE and an ADD_SOLUTE leave word 14: spec 9.2), `credit_hashed_and_saved` (two states that differ in one credit hash differently; `LiquidTwinSolver.save` and `load` carry it), `credit_range_merge_products` (N9).
- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run both gates; PASS, every pin of the suite standing.**
- [ ] **Step 5: Commit** `feat(liquids): the size rule at the boundary, standalone, and the credit's mean and copy`

### Task 11 (law): The size rule in the device's form, in GDScript

**Files:**
- Modify: `tests/integration/liquids/liquid_apply_pack.gd`, `tests/integration/liquids/liquid_apply_states.gd`
- Test: `tests/unit/test_liquid_apply_pack.gd`

**Interfaces:**
- Consumes `LiqMergeSplit.run_sized`. Produces `LiquidApplyPack.merge_split_sized(s: LiquidState, tick: int, run_seed: int, ascending: bool) -> bool` beside `merge_split`, which stands: the device's road for the sized walk, part by part under the names `liq_merge_split.glsl` will take in Task 17 (a cell an invocation mends, merges and counts the splits it is due, at most `LiquidApplyLayout.SPLITS_PER_CELL`; the serial sum; a cell an invocation splits into the slots its sum names), with `join` taking the credit's mean in two words. Its header carries the argument that the mend's joins are the twin's, in the manner of the merge's proof in `liq_merge_split.glsl`'s header, and states that the pool's reserve and the splits' cover stand (three a cell). `LiquidApplyStates` gains the states of Task 10's tests.

- [ ] **Step 1: Write the failing tests:** `apply_pack_sized_equals_twin` (on every state of `LiquidApplyStates`, the new ones among them, and on 400 drawn states with slivers, particles above `SIZE_MAX_Q` and credits across their range: `merge_split_sized` leaves the words `run_sized` leaves, cells ascending and descending); `apply_pack_sized_cover` (no cell is counted more than three splits; a pool with fewer free slots than splits due takes the first of them in the twin's order).
- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run both gates; PASS.**
- [ ] **Step 5: Commit** `test(liquids): the size rule in the device's form, held to the twin`

### Task 12 (normal): The settling probe, part 1: the measures and the scenes

**Files:**
- Create: `tests/perf/liquids/settling/settling_measure.gd`, `tests/perf/liquids/settling/settling_scenes.gd`, `tests/perf/liquids/eruption_scene.gd`
- Modify: `tests/perf/liquids/eruption_probe.gd` (it builds its rows through `eruption_scene.gd`; its output is unchanged)
- Test: create `tests/unit/test_settling_measure.gd`

**Interfaces:**
- Produces `class_name SettlingMeasure` (spec 10.2's measures, ported from the spike's `spike_measure.gd` and re-read against the spec's words; all integers): `static func measure(t: CellTick) -> Dictionary` with `over` (cells above `FRAC_ONE` plus their own largest particle plus 256 q), `holes`, `short`, `spread_q`, `top_row`, `beads_q`, `unsorted_q` (the worst column's unsorted amount), `unsorted_columns`, `live`, `least_q`, `largest_q`, `under_min`, `above_max`, `moving`, `gas`; `static func fixed_point(t: CellTick) -> bool` (24 more substeps with the skip off set no flag and move no hash); `static func rest_tick(asleep: Array[bool], hold: int = 20) -> int`; `static func sorted_from(unsorted: PackedInt64Array) -> int` (the first tick from which the worst column holds at most `FRAC_ONE / 64` to the end).
- Produces `class_name SettlingScenes`: `static func names(set_name: String) -> PackedStringArray`, `static func build(scene: String) -> CellTick` (a twin attached, its events queued), `static func stop_tick(scene: String) -> int`, `static func ticks(scene: String) -> int`, `static func step(t: CellTick, scene: String, tick: int) -> void` (what a scene does between ticks: the second pour of the two-liquid pours once the first is asleep, a tracer made of a resting particle). The sets, by the spec's words and the spikes' encodings (`scenes.gd`, `spike_pour.gd`, `spike_pour2.gd`, `spike_heap.gd`, `spike_deep.gd`, `spike_sink.gd`, `spike_scn.gd` of `spike-4/spike.diff`): `pours`, `pours2`, `family` (58: `fill:6/16` to `fill:16/16`, 16b's eleven, the 36 `gen:`), `outside` (the eight), `heap`, `slack`, `sink` (scene 1 and the eight of the 96x72 well), `game` (H8's four, `fill`, `fill_10`, `laid_scaled` and `poured`, through `LiquidScenarios96`, and for scenario 3 at that size its `calm` and `level`, whose clause is that the hash repeats and the stage takes no candidate), `motion` (K7: scenario 4's bubble and scenario 5's wash as `TestLiquidScenarios` lays them, with the tick the bubble is credited and the first landing speed), `eruption` (the two rows with a quarter of a cell of air, through `EruptionScene`), `trap` (C11: more than a cell of gas and no liquid in a cell beside open cells, in cells stage 15 does not convert, as an R79 request leaves it; the scene is vacuous unless a gas particle lives at its end), `order` (H6's four: `a1` and `gen:2:6:13:2` for 60 ticks, `a3:5` for 120, `fill:11/16` for 40), and the risks' sets `width` (a flat-floored box 16, 33, 64 and 90 wide in the four liquids, and the vessel poured to its widest row), `deep` (the slack probe at 72 rows of water and of mercury), `odd` (a pocket under a plate; a sealed box holding more than its room; water, oil and mercury poured together; a pile settling into a resting pool), `flips` (the three late pours of 6 cells on two mercury rows and `fill:7/16`).
- Produces `class_name EruptionScene` with `static func row(liquid: int, air_eighths: int) -> Dictionary` (the scene and its printed integers, as the probe has them).

- [ ] **Step 1: Write the failing tests**, one a measure on states laid by hand: `measure_over` (a cell at `FRAC_ONE` plus its largest particle plus 256 is not over, one quantum more is), `measure_hole_and_short`, `measure_spread_and_beads` (the top among columns of half a cell or more; liquid in a column whose floor is above the top is beads, not spread), `measure_unsorted_amount` (a column of 131_072 q of mercury over 262_144 q of water reads 131_072; sorted reads 0), `measure_sizes`, `measure_rest_tick_and_sorted_from`, `scenes_sets_are_whole` (the family names 58, the outside 8, `sink` 9, `game` 6, `motion` 2; every name builds).
- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** - [ ] **Step 4: Run both gates; PASS; run the eruption probe once (`timeout 120 godot --path . --headless --script tests/perf/liquids/eruption_probe.gd < /dev/null`): its lines are those of its record.**
- [ ] **Step 5: Commit** `test(liquids): the settling probe's measures and scenes`

### Task 13 (normal): The settling probe, part 2: the runner, the gates, the record, the baseline

**Files:**
- Create: `tests/perf/liquids/settling/settling_gates.gd`, `tests/perf/liquids/settling/settling_probe.gd`, `tests/perf/liquids/settling/REPORT.md`, `tests/perf/liquids/settling/logs/base/`
- Modify: `tests/integration/liquids/liquid_scenarios_96.gd`; `tests/perf/liquids/twin_probe.gd`, `probe_twin_solver.gd`, `settle_probe.gd` (the correction's knob retired)

**Interfaces:**
- Produces `class_name SettlingGates`: the gates of spec 10.3 as functions of a set's rows, each returning its PASS or FAIL line, and their floors as constants: `K1_FAMILY_AT_REST := 58`, `K1_FAMILY_WITHIN_50 := 53`, `K1_OUTSIDE_AT_REST := 8`, `K1_SLACK_TICKS := 60`, `K1_POUR_TICKS := 50`, `K2_STEP_Q := 2 * SHARE_MIN_Q - 1` (the bound `(n - 1) * 2047`: 65_504 over the pours' 33 columns, 20_470 over the heap's 11), `K3_UNDER_SIXTEENTH := 64` (of 66; the count within a 64th printed beside it, not gated), `K4_FAMILY_SORTED := 58`, `K4_OUTSIDE_SORTED := 8`, `K6_TICKS := 50`, `K7_BUBBLE_TICK := 7`, `K7_LANDING_SPEED := 64_210`, `K8_SORTED_TICKS := 30`, `K8_ASLEEP_TICKS := 100`, K9's derived counts (532, 733, 1221, 821, 821, 266, 532; scene 1: 78 with the first move at 13; oil rising: the first move at 61 and 39 rows at tick 200) with its window as `met * 100 <= derived * 102` and `met >= derived`. H1 to H8 as spec 10.3 words them; H2 reads the tally's `passes_closed`; H8 reads `LiquidScenarios96.rest_clauses`.
- Produces `LiquidScenarios96.rest_clauses(scene_name: String, f: Dictionary) -> PackedStringArray`: the unmet clauses of the judges of `fill`, `fill_10`, `laid_scaled` and `poured` from a run's facts, with no pin in them, the flat clause and the layering clause in spec 10.1's words (the spread against the largest particle of the top rows and `(n - 1) * 2047`; a row r with under a 64th of mercury above it and under a 64th of water below). The windowed judges take it in Task 20.
- Produces the probe: `timeout 3600 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --set=<name> [--scene=<name>] < /dev/null > tests/perf/liquids/settling/logs/<run>/<set>.log`. A line a scene (stop, at rest, sorted from, the measures and the tick's state hash at the end, the waiting count, the most valuations in a pair in a phase, the passes closed, the exchanges with change refused, the beads, the boundary wakes after the first sleep), a table a set, a `GATE <name> <set>: PASS|FAIL` line a gate, and a tracer's crossings in `sink`. It drives the tree's own twin through `CellTick`, a substep at a time, and hands the twin a `LiqSettleTally` and the walk's flags once the twin has them (Task 14); before that the counts read 0. A set that outlasts its timeout is run scene by scene with `--scene`.
- The three older probes stop reading the correction, so that they still load when Task 14 removes it: `TwinProbeSolver` loses its stiffness knob and its call of `LiqDivergence.correction`, `twin_probe.gd` its part (c), `settle_probe.gd` its stiffness sweep and every print of the constant; each header says the sweep was of stage 7's correction and that its record stands in `tests/perf/liquids/REPORT.md`.

- [ ] **Step 1: Implement the gates, the clause reader and the probe.**
- [ ] **Step 2: The baseline, on the laws in force.** Run `pours`, `family`, `outside` and `game`; save the logs under `logs/base/`. Expected, and the check that the probe's measures and scenes are the spikes': neither pour asleep (305 and 248 particles moving 24 s after the stop; the pit at 5.467 and 5.544 cells with a hole above it), the family at rest in 11 of 58, 7 within 50 ticks, sorted strictly in 25; every K gate FAIL. A figure that differs from the spikes' V0 logs (`tests/perf/liquids/settling_spikes/spike-4/logs/`) is traced to a scene or a measure and mended before the task closes.
- [ ] **Step 3: Write `REPORT.md`:** what the probe is, its command, and the section "Run base: the laws in force at `<commit>`" with the tables.
- [ ] **Step 4: Run the three older probes once each under `timeout 600` with `< /dev/null`: no script error. Run both gates; PASS.**
- [ ] **Step 5: Commit** `test(liquids): the settling probe: sets, gates and the record, with the laws in force as its baseline`

## Phase B: the wire-in and the measuring

### Task 14 (law): The stage wired in, measured, pinned and committed once (C10)

**Files:**
- Modify: `src/liquids/twin/liquid_twin_solver.gd`, `stage_divergence.gd`, `stage_buoyancy.gd`, `stage_mass.gd` (only if R24 goes), `stage_merge_split.gd`; `tests/integration/liquids/liquid_apply_pack.gd`, `test_liquid_parity_stages.gd` (its tally's two lines that call `LiqDivergence.at_free_surface`, so the file still loads); `tests/perf/liquids/settling/settling_gates.gd`, `REPORT.md`, `logs/`; `tests/perf/liquids/eruption_probe.gd` (its recorded integers), `tests/perf/liquids/REPORT.md`
- Test: create `tests/unit/test_liquid_settle_scenes.gd`; modify every suite spec 10.5 names

**Interfaces:**
- Produces on `LiquidTwinSolver`: `LiqSettle.run(s, settle_flags, settle_tally)` between `LiqAdvect.run` and `LiqSurface.run` in `_run_substep`; `var settle_flags := 0` (the test switch of S2 and H6, 0 in use, as `skip_enabled` is P5's) and `var settle_tally: LiqSettleTally = null`; `apply` calls the sized walk.
- Produces the laws as they stand from here: `LiqDivergence.run` is the divergence alone (`correction` and `at_free_surface` are gone); `LiqBuoyancy.run` skips every particle that is not `KIND_GAS`; `carried_below` and the layer clause of `supported` read "does not fit" (`carried_fit` folds into `carried_below`, the one source); `LiqMergeSplit.run` is the sized walk (`run_sized` folds into it) and `LiquidApplyPack.merge_split` the sized form; stage 3b by C5's outcome.

The order of this task is binding. Nothing is committed before Step 9.

- [ ] **Step 1: The base's figures.** At the task's base both gates are green; note the unit suite's count and wall time (risk 13).
- [ ] **Step 2: Write the tests of the wire-in itself, red first:** `divergence_is_the_outflow_alone` (an over-full and an under-full interior `FLUID` cell with zero faces read `div` 0; `divergence_density_correction` and `divergence_closes_interior_hole` are removed with the law); `buoyancy_gas_alone` (the steam of `buoyancy_quantum` takes -3274 as before; its mercury and water minorities take nothing and store nothing); the support and afloat tests of `test_liquid_buoyancy.gd` on the fit test, on both sides of the quantum; `driver_runs_settle_after_advect` (one `run_substeps(0, 1)` equals the stages sequenced by hand with `LiqSettle.run` between stage 14 and stage 15); `apply_walks_sized`; and in `test_liquid_settle_scenes.gd`, their pins unset: `scenario_1_fill_eleven_sixteenths_rests`, `scenario_2_water_poured_on_mercury` (16b's A1), `settle_pit_holds_a_cell` (a one-cell well under a stream: at rest the well holds at most a cell and the cell above is not a hole), `settle_sliver_film_rests`, `settle_size_walk_wakes_and_sleeps`, `settle_trapped_gas_spreads`, `settle_save_load_mid_passage` (a save while a credit is not 0, continued, equals the uninterrupted run).
- [ ] **Step 3: Wire, on the working tree.** The edits of the Interfaces block, with two temporary switches and no other: a `static var` at the one line of `LiqMass.run` that chooses the density (R24 on: the line in force; off: every particle at its own `density_q`), and one at the line of `LiquidTwinSolver.apply` that calls the walk (size rule on: `run_sized`; off: `run`; the two walks both stand until Step 6 folds them, and `test_liquid_apply_pack.gd`'s tests follow the names then). The probe sets them from `--r24=on|off` and `--size=on|off`. While they stand, `guard_liquids_hold_no_static_state` fails and names the two lines, and the suite's replay pins fail: both are expected and nothing is pinned yet.
- [ ] **Step 4: Measure.** Every set of Task 12 under M1 (R24 on, size on), M2 (R24 off, size on) and M3 (R24 on, size off), a set a process, the logs under `logs/m1/`, `logs/m2/`, `logs/m3/`. Each arm's tables go into `REPORT.md` as they come, with the suite of gates per set.
- [ ] **Step 5: Decide, by the spec's rules and no other.**
  - **R24 (C5).** R24 goes when under M2 every hard gate holds, H7 among them, and the counts of K1 are no lower than under M1. Otherwise it stays, and whatever it leaves unmet is a lost gate. H7 lost under both: a lost gate; no law on R23's ranking is written here. If R24 goes, run M4 (R24 off, size off).
  - **The size rule (C4, spec 6.11).** Compare the arm with the rule on and the arm with it off at the chosen R24: the live count, the particles under `SIZE_MIN_Q` and above `SIZE_MAX_Q` at the end, every gate, and the ticks from the first sleep to the last wake by the walk. A scene that loses a gate with the rule on sends the rule back to the controller with its trace.
  - **N5 and N2 (risk 6).** `passes_closed` is 0 over every set (H2).
  - **The design's three choices (risk 19).** Under M3, each scene's rest tick, sorted-from tick and end measures beside spike 4's AX (`spike-4/logs/AX`, `family_table.md`, `sink_table.md`, `sizes_table.md`); every difference is listed with the choice it is traced to (the credit as a motion word, its mean at a merge, S3's order); one traced to none goes to the controller.
  - **The other risks this task carries:** 1 (K2, K3 and the count within a 64th, each arm); 3 (`lay:4:m` and `a3:5` in both tables, and a trace of `lay:4:m` a substep at a time if neither setting rests it); 5 (the boundary wakes after the first sleep); 12 (the most valuations in a pair in a phase, per set); 15 (the waiting count and the ticks awake of every scene; K8, K9); 16 (the exchanges with change refused for want of a receiver); 17 (H7's printed integers under both settings); 18 (`trap`, and K7 unchanged); 10 (the beads of every scene, reported).
  - **A lost gate.** If, on the arm chosen, a hard gate fails or a counted gate is under its floor: stop here. The working tree stays as it is, uncommitted; the tables and logs are in `tests/perf/liquids/settling/`; the report names the gate, the scene and its trace. The controller takes it to the owner and rules from R172; the record files are inert and may be committed alone on that ruling. No floor is lowered and no law is changed in this task.
- [ ] **Step 6: Remove the switches.** The chosen law stands alone at each of the two lines: `run_sized` becomes `run` and the walk in force's body goes, `merge_split_sized` becomes `merge_split` the same way, and stage 3b reads no switch. The probe's two arguments go; `git diff` shows no `static var`. The guard passes.
- [ ] **Step 7: Measure the tree as it will be committed.** Every set once more, the logs under `logs/record/`. Its tables must equal the chosen arm's line for line; a difference is a switch's leftover and is found before anything else. These tables are the record: `REPORT.md`'s section "Run of record" and a section of `tests/perf/liquids/REPORT.md` that points to it. `SettlingGates`' floors take the counts of this run where they are at or above the spec's (K1's 53 and 8, K3's 64 among them), each with the spec's floor beside it.
- [ ] **Step 8: Re-derive the pins (spec 10.5), on the tree as it will be committed.** Every unit test that fails now is of one of three classes, and any other failure is a defect to stop on: a replay pin (re-taken from the replay's own printed figure, the replay run twice and with the skip on and off; none typed by hand); a hand derivation whose law changed (re-derived in its comment); a test of a removed law (removed, to be marked in Task 22). By replay: `test_liquid_scenarios.gd` (`GOLDEN_LIQUIDS`, the golden scene's shape, the skip and save figures, `FILL_*`, `LAID_*`, `UNEVEN_*`, `CALM_*`, `BUBBLE_*`, `WASH_*`, the scenario figures), the eight scenes of `test_liquid_probes.gd`, the three sealed hashes of `test_liquid_portion_bound.gd`, what `test_liquid_bridge_rest.gd`, `test_liquid_idle.gd`, `test_liquid_pool.gd` and `test_liquid_boundary.gd` pin over a run with substeps, and Step 2's scenes. By hand: `test_liquid_buoyancy.gd`, `test_liquid_stages_grid.gd`, `test_liquid_pressure.gd`, `test_liquid_velocity.gd`, `test_liquid_particles.gd`, `test_liquid_edge_states.gd` and `test_liquid_particle_states.gd` where a carried particle or the correction stood in a derivation. Claims that change: `twin_mercury_sinks` (the tracer sinks by the stage at the pace: its first move at substep 13, row 8 at the test's substep 60, the floor row at substep 78; its comment is re-read to the pace); scenario 1's flat clause and scenario 2's layering in spec 10.1's words, scenario 2 met as poured; scenarios 4 and 5 keep their conditions (K7: the bubble credited at tick 7, the first landing speed above 64_210).
- [ ] **Step 9: Run both gates; PASS, no warning. Note the suite's count and wall time beside Step 1's; more than 30 s added goes to the controller before the commit (sizes are reduced before facts are dropped). Commit once**, `feat(liquids): stage 14b settles the pool: the correction and the push on liquids are gone, measured and re-pinned`, the message naming which rule moved each group of pins (exact T4), R24's outcome and the size rule's.

### Task 15 (normal): The risk probes on the committed tree

**Files:**
- Modify: `tests/perf/liquids/settling/REPORT.md`, `logs/risks/`; `tests/perf/liquids/settling/settling_scenes.gd` (the `pockets` set)

- [ ] **Step 1: Risk 2**, the set `width`: the ticks to flat within a particle and to asleep at each width in each liquid, beside the square law's reading (30 ticks for water at 33 columns is about 220 at 90). A record; the playtest's item is named in it.
- [ ] **Step 2: Risk 4**, the set `flips`: each scene traced a substep at a time for a top-row cell's flips between `AIR` and `FLUID`, counted until its rest.
- [ ] **Step 3: Risk 7**, the set `deep`: asleep within K1's 60 ticks, and the largest push on a particle at rest.
- [ ] **Step 4: Risk 8**, the set `odd`: each of the four recorded with its rest tick, its measures and H1 to H5. The one verdict the risk states: the sealed box must rest, evenly over (its excess spread to within a particle), with H1 and H3. Where the pocket under the plate sends its excess is recorded (sideways, by the spec's reading).
- [ ] **Step 5: Risk 9**, the set `pockets`: R152's fixtures (the 24 pools laid cold with a steam pocket and the 16 pockets made in a resting pool of mercury, of the source review's probes under the ledger's `review-22s-probes/s1src/`, with `task-22s-fix-2-rereview.md` naming them) are homed in `settling_scenes.gd`, since the ledger's workspace is not in the repo, and rerun; the count that stop the twin is recorded beside the old one. A record, not a gate (spec 7.4: B4 stays open).
- [ ] **Step 6: Record and commit.** Every table in `REPORT.md`'s section "The risk probes". A probe that fails what its risk says must hold (Steps 3 and 4) is reported to the controller as a finding against the committed tree; this task mends nothing in `src/`. Run both gates. Commit `test(liquids): the settling design's risk probes, recorded`.

## Phase C: the GPU

Performance is out of scope (C7): no task here is gated on a time, and `gpu_probe.gd` is not rerun.

*Amended 2026-12-22 (Phase C begins):* Task 16 is run as `docs/superpowers/plans/2026-12-22-liquid-settling-phase-c-tasks.md` restates it, and is followed by Tasks 16b and 16c, written out there. The twin took amendment 1's laws (S19 to S25) and remedy A's flag in the same stages after the text below was written, so Task 16's Step 4 ("equal for every stage alone") is read stage by stage: stage 3b's part moves to 16b, S20 in stage 13 moves in, `liquid_parity_stages` cannot print PASS before Task 20 (its list of the twin's stages gains the settle stage there), and `liquid_scenarios_gpu` fails from Task 16's commit until Task 20 re-takes its pins. Risk 41's width box with its boundaries (amendment 2) is taken in Task 20's tick parity, its boundary states in Task 17.

### Task 16 (normal): The device's changed stages: 7, 13b, the support, 3b, the mask

**Files:**
- Modify: `src/shaders/liquids/liq_divergence.glsl`, `liq_g2p.glsl`, `liq_p2g.glsl` (only if R24 went), `liquid_grid.glslinc`, every stage's `// include-hash` line; `src/liquids/liquid_gpu_frame.gd`, `src/liquids/liquid_constants.gd`
- Test: `tests/unit/test_liquid_gpu_frame.gd`, `test_liquid_constants.gd`, `test_liquid_shaders.gd`; `tests/integration/liquids/test_liquid_parity_stages.gd`, `liquid_edge_states.gd`, `liquid_particle_states.gd`

**Interfaces:**
- `liq_divergence` is the outflow alone (`correction` and `at_free_surface` leave it); the push block's word 12 keeps its place as `reserved_12`, 0, so the block stays 32 words; `LiquidConstants.DENSITY_STIFFNESS_Q` is removed. `liq_g2p` part 1 skips every particle that is not gas. `carried_below` and `supported` of the include's `LIQUID_GRID_SUPPORT` section read the fit test, so stage 3b, 13, 13b and 14 read one predicate still. `liq_p2g` part 1 weighs by Task 14's outcome. `MOTION_WORD_MASK` is 28799, so a differing store of word 14 sets the flag. `liq_spawn` and `liq_spigot` are read for word 14: each writes 0.

- [ ] **Step 1: Write the failing tests:** headless, `gpu_frame_push_words` (word 12 is 0 and named `reserved_12`), `liquid_constants_pinned` without the stiffness, `shaders_motion_mask_agrees` (the include's constant equals `LiquidState.MOTION_WORD_MASK`); windowed, the stage parity's clauses for stages 3b, 7, 13, 13b and 14 over its scenes and hand states, with the tally of branches re-counted (the correction's two branches gone, the fit test's two sides met, a liquid and a sediment minority met by 13b's skip).
- [ ] **Step 2: Run: the headless tests fail; windowed, the five stages differ.** - [ ] **Step 3: Implement**, the include-hash lines last, by the guard's print.
- [ ] **Step 4: Run both gates; then the windowed runner on Vulkan, then Metal.** Expected: `test_liquid_parity_stages` equal for every stage alone; the tests that run a whole substep, a tick or an apply still differ, by stage 14b and the boundary's walk and by nothing else, which the task's report shows by naming each failing test's first differing stage.
- [ ] **Step 5: Commit** `feat(liquids): the device's stage 7 without the correction, 13b for gas alone, the support by the fit test`

### Task 17 (normal): The device's boundary walk takes the size rule

**Files:**
- Modify: `src/shaders/liquids/liq_merge_split.glsl`; `src/liquids/liquid_apply_rest.gd` (its docstring: a cell that mended or divided nothing finds nothing again; a walk that did either wakes the device as a merge does)
- Test: `tests/integration/liquids/test_liquid_parity_apply.gd`

**Interfaces:**
- Consumes `LiquidApplyPack.merge_split` as Task 14 left it (the sized form) and `LiquidApplyStates`. The stage is its transcription, part for part: the mend in part 0 before the merge, the division's clause and the cap of `SPLITS_PER_CELL` in the count of splits due, `join` with the credit's mean, the half a copy. Its header takes the pack's argument for the mend and loses the sentence that defers a cell's count to the settling redesign. The re-read rule (R165) is read at every store of the new scan.

- [ ] **Step 1: Write the failing windowed test:** `test_liquid_parity_apply` gains the size rule's states and 400 drawn applies with slivers, particles above `SIZE_MAX_Q` and credits: the device equals the twin's apply word for word. - [ ] **Step 2: Run windowed: FAIL.** - [ ] **Step 3: Transcribe.**
- [ ] **Step 4: Run both gates; then windowed on Vulkan, then Metal:** the apply's parity equal on both; what still differs runs a substep, by stage 14b alone.
- [ ] **Step 5: Commit** `feat(liquids): the device's merge and split take the size rule and the credit`

### Task 18 (law): The settle stage in the device's form, in GDScript

**Files:**
- Create: `tests/integration/liquids/liquid_settle_pack.gd`, `tests/integration/liquids/liquid_settle_states.gd`
- Modify: `src/liquids/liquid_math.gd`
- Test: create `tests/unit/test_liquid_settle_pack.gd`; `tests/unit/test_liquid_math.gd`

**Interfaces:**
- Produces in `LiquidMath`, each the twin of the GLSL routine Task 19 adds under the same name, on words as the others are: `less64(hi_a: int, lo_a: int, hi_b: int, lo_b: int) -> bool` (signed two-word compare), `sub64(hi_a, lo_a, hi_b, lo_b) -> PackedInt32Array`, `mul64_32(hi: int, lo: int, b: int) -> PackedInt32Array` (a signed two-word value by a signed word, from two word products; the result asserted to fit two words). Any further routine the form needs is added the same way and named in the task's report.
- Produces `class_name LiquidSettleStates`: the pair states of the law tests of Tasks 3 to 9, each named, with the candidate kinds and branches it meets, and the arithmetic's edges (a fill at the word's end, `p = 2^31 - 1`, the guard's two sides at 2_873_852 and 2_873_853, whole-cell particles of mercury, classes 2 and 1_048_575, credits at both ends).
- Produces `class_name LiquidSettlePack` with `static func run_phase(s: LiquidState, phase: int, ascending: bool) -> void`: decision 7 of this plan written out as the stage will be, an invocation a cell under the names the GLSL will take. Every value past a signed word is two words through `LiquidMath`'s word routines; no GDScript int holds one except inside an assert. The stores are the device's (`LiquidApplyPack.set_particle`'s form: a word stored when it differs, the flag set for a motion word). `ascending` is the order the invocations of a phase are run in.

- [ ] **Step 1: Write the failing tests:** `liquid_math_less64_sub64` and `liquid_math_mul64_32_edges` (the ends of two words, a carry across the words with a negative term, 1024 drawn rows against GDScript's own 64 bits); `settle_pack_equals_twin_on_states` (every state of `LiquidSettleStates`, each phase: the pack leaves the words `LiqSettle.run_phase` leaves, and the tally of kinds and branches is met whole); `settle_pack_equals_twin_drawn` (1024 pairs drawn by `FixedMath.hash32`: amounts 1 to `FRAC_ONE`, the registry's substances and kinds, speeds on both sides of the quiet gate, pressures to `2^31 - 1`, credits in range); `settle_pack_order_free` (ascending and descending leave one state: S1); `settle_pack_every_kind_scene` (the scene of Task 9 over twelve substeps with the cell lists rebuilt as the stage rebuilds them).
- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** A cap the form cannot do without stops the task (decision 7). - [ ] **Step 4: Run both gates; PASS.**
- [ ] **Step 5: Commit** `test(liquids): the settle stage in the device's form, held to the twin`

### Task 19 (normal): `liq_settle.glsl`, bit-equal to the twin phase by phase

**Files:**
- Create: `src/shaders/liquids/liq_settle.glsl`, `src/shaders/liquids/liquid_settle.glslinc`
- Modify: `src/shaders/liquids/liquid_math.glslinc`, `tests/unit/shader_fixtures/routines_only.glsl`; `src/liquids/liquid_dispatch_plan.gd`, `liquid_gpu_frame.gd` (the scratch buffer `settle_work`, two words a particle slot, a row of `non_state_rows`), `liquid_gpu_solver.gd`; `tests/perf/exact_arith/gpu_liquid_math.gd`, `tests/perf/exact_arith/REPORT.md`
- Test: `tests/unit/test_liquid_dispatch_plan.gd`, `test_liquid_shaders.gd`; `tests/integration/liquids/test_liquid_parity_stages.gd`

**Interfaces:**
- Consumes `LiquidSettlePack` (the stage is its transcription, line for line under its names), `LiquidSettleStates`, Task 18's routines.
- Produces: `less64`, `sub64` and `mul64_32` in `liquid_math.glslinc`, each called by the routines' fixture; `liquid_settle.glslinc` with the stage's constants as `const int` lines (`SETTLE_PASS_CAP` to `SIZE_MIN_Q`, held to `LiquidConstants` by `shaders_settle_constants_agree`, headless); `liq_settle` in `LiquidDispatchPlan.STAGE_FILES`, with `dispatches_of("liq_settle_0")` to `("liq_settle_3")` one dispatch each (`["liq_settle", phase, OVER_NODES, SET_DECLARED]`, the cover `liq_cell_sort` has) and `dispatches_of("liq_settle")` the stage in the twin's sense, 24 dispatches: for each phase the five of `liq_cell_lists`, then the phase. `SUBSTEP_STAGES` does not name it yet: the stage is standalone on the device as it was on the twin. It asks `idle()` first, as every substep stage does, and writes the flag by an atomic OR.

- [ ] **Step 1: Write the failing tests:** headless, `plan_settle_dispatches` (the 24 rows and the four single ones), `shaders_settle_constants_agree`, and the shader guards' tests naming `liq_settle.glsl` and `liquid_settle.glslinc` among the files they scanned; windowed, a clause of `test_liquid_parity_stages`: the stage alone, the twin's `LiqSettle.run_phase` against `run_stage("liq_settle_<phase>")`, every buffer compared, on every state of `LiquidSettleStates` and on the stage parity's scenes after their stage 14, with the tally of kinds and branches met whole, and each case again over slots past `live` that hold words; and the whole stage, `LiqSettle.run` against `run_stage("liq_settle")`.
- [ ] **Step 2: Run: the headless two fail; windowed, FAIL at phase 0.** - [ ] **Step 3: Transcribe**, a phase to "equal" before the next; the re-read rule (R165) read at every store, each exception named in the stage's header with its parity row.
- [ ] **Step 4: The exactness probe:** new sections of `gpu_liquid_math.gd` after (l) for the three routines on Task 18's rows; run it on Metal and with `--rendering-driver vulkan`; every row equal; the RESULT lines into `tests/perf/exact_arith/REPORT.md`.
- [ ] **Step 5: Run both gates; then windowed on Vulkan, then Metal:** the stage's clauses equal on both; the whole-substep and tick tests still differ, by the stage's absence from the substep alone.
- [ ] **Step 6: Commit** `feat(liquids): liq_settle.glsl, bit-equal to the twin phase by phase`

### Task 20 (normal): The device's substep takes the stage; the windowed pins; the stall probe

**Files:**
- Modify: `src/liquids/liquid_dispatch_plan.gd` (`SUBSTEP_STAGES`), `liquid_gpu_solver.gd`
- Test: `tests/unit/test_liquid_dispatch_plan.gd`; `tests/integration/liquids/test_liquid_parity_tick.gd`, `test_liquid_parity_boundary.gd`, `test_liquid_gpu_driver.gd`, `test_liquid_scenarios_gpu.gd`; `tests/perf/liquids/REPORT.md`

**Interfaces:**
- `SUBSTEP_STAGES` names `liq_settle` between `liq_advect` and `liq_surface`; a substep is 89 dispatches, 90 with the spigot's (65 and 66 with the stage's 24). The within-tick skip covers them as every stage. The bridge, the readback, the hash's fold and the save's fields are unchanged in form (spec 9.2, 9.3): the particle buffer is taken whole, word 14 with it.

- [ ] **Step 1: Write the failing tests:** headless, `plan_dispatches_and_groups` re-derived (89 and 90, the stage's rows in their place); windowed, the tick parity over the stage (the substep stage by stage, the tick substep by substep, the call patterns, the scenes at rest as fixed points with the flag clear, a waiting passage keeping the device awake and a finished one letting it sleep), a save and a load on the device in the middle of a passage (a credit not 0 at the save; the continued run's hash equals the uninterrupted one's), and the boundary's parity over 20 ticks of the golden scene.
- [ ] **Step 2: Run: FAIL.** - [ ] **Step 3: Wire.**
- [ ] **Step 4: The windowed pins (spec 10.5, H8).** `GOLDEN_96_*` and every figure of `test_liquid_scenarios_gpu.gd` are re-taken from the device by replay, twice and on both drivers. The judges of `fill`, `fill_10`, `laid_scaled` and `poured` read `LiquidScenarios96.rest_clauses`: every clause is met, no clause is labelled UNMET, and `stale_unmet` and its calls go with the labels. The four scenes' hashes on the device equal those of the twin's `game` run of Task 14's record: a difference is a parity fault at the game's size and is found before any pin. A scene left unmet is a lost gate.
- [ ] **Step 5: Run both gates; then the whole windowed runner on Vulkan, then Metal: every test passes on both.** The window between the twin and the device is closed.
- [ ] **Step 6: The device stall probe (risk 12)**, by hand, on Metal and on Vulkan (`godot --path . --script tests/perf/liquids/device_stall/stall_probe.gd`, then with `--rendering-driver vulkan`), under the lock: its parts as recorded, now with the stage in the tick; the lines into `tests/perf/liquids/REPORT.md`'s section "A device that fails a wait", beside Task 14's count of the most valuations in a pair in a phase.
- [ ] **Step 7: Commit** `feat(liquids): the device's substep settles: tick parity on both drivers, the 96x72 scenes met and re-pinned`

## Phase D: the documents and the audit

### Task 21 (normal): The liquids design amended; the comments that deferred to the redesign

**Files:**
- Modify: `docs/superpowers/specs/2026-11-02-liquids-design.md`, `docs/superpowers/specs/2026-11-23-liquid-settling-design.md` (its status line), `CLAUDE.md`, `tests/perf/liquids/poured_pools/README.md`, `tests/perf/liquids/REPORT.md`, `doc/notes/2026-11-02-manual-checklist-integer-build.md`; the comments listed below

- [ ] **Step 1: The amendments of spec 11, text by text,** each a dated amendment in the liquids design's manner that cites the settling design: sections 2, 3, 4 (the particle table's `sink_credit` row and one reserved word; the grid state's `mass` by C5's outcome; B4's last sentence; the portion's bound, three sentences; the rate constants), 5, 6.1, 6.2, 6.3, 6.4, 6.5, 6.6, 7.3, 7.4, 7.5, 8 (P3, P5, P6, P7), 9 (scenarios 1 and 2, T6, T7), 10 (risk 2's outcome), 12 and 13. Where spec 11 gives the words, they are used; where it turns on an outcome (R24, a ruling from R172), the outcome as recorded is written.
- [ ] **Step 2: The comments that defer to "the settling redesign"**, each rewritten to what the design did (spec 7.4): the bound on a cell's fill is stated (the settle stage's compression term, with the measured fullest cell); B4's pressure bound is kept open, with what was removed and what was not measured; a liquid past 3 `FRAC_ONE` is taken up by no design (C7). Found at the plan's writing in `src/cells/cell_world.gd` (line 61), `cell_tick.gd` (659), `liquid_bridge.gd` (148), `src/liquids/liquid_table_range.gd` (94, 149, 170, 190), `src/liquids/twin/stage_gradient.gd` (49), `stage_density.gd` (31), `stage_merge_split.gd` (77, if Task 10 left it), `src/shaders/liquids/liq_viscosity.glsl` (51), `liq_gradient.glsl` (38), `liq_merge_split.glsl` (269, if Task 17 left it), `tests/unit/test_liquid_table_range.gd` (295), `tests/integration/liquids/test_liquid_scenarios_gpu.gd` (95), `tests/perf/liquids/eruption_probe.gd` (9); `grep -rn -i "settling redesign\|redesign of the settling\|settling laws'" src tests CLAUDE.md` must then print nothing outside `tests/perf/liquids/settling_spikes/`. A stage file touched here changes in comments alone: the comment-stripped text is shown byte-equal, so no window is owed.
- [ ] **Step 3: Elsewhere:** `CLAUDE.md` gains the settling probe's command among the key commands; `poured_pools/README.md` a line that its "what holds under the laws in the tree" is of the laws before the settling design; the settling design's status line reads as built, with the rulings from R172 that amended it; the manual checklist's liquids section gains the playtest's items this plan hands back (a one-liquid pour settles with no empty cell near the floor; water on mercury sorts and sleeps; drops on ledges; how flat the pool reads; mercury sinking through deep water at its pace).
- [ ] **Step 4: Run both gates; PASS. Commit** `docs(liquids): the liquids design amended by the settling design; the deferring comments say what was decided`

### Task 22 (normal): The coverage audit

**Files:**
- Modify: `tests/COVERAGE.md`; a test file only where a rule has none

- [ ] **Step 1: A row a rule**, in a new part of the matrix for the settling design, naming the test that pins it: S1 to S18; N1 to N9 (each range row); the constants of spec 7.1; spec 6.1's four other changes (stage 7 the divergence alone, stage 13b for gas alone, the fit test as the support test, the credit as a motion word); spec 6.9's credit at spawn, split, merge, mend, share, move, save and hash and across the bridge; spec 6.11's mend, division, cap and bounds; spec 6.10's derivations; C11; the scenarios of spec 10.1; the gates H1 to H8 and K1 to K9 as `probe (settling)` rows that name the gate and the record's run. The probe's measures have their rows too.
- [ ] **Step 2: The removed laws.** The rows of stage 7's correction, of its free-surface predicate and of stage 13b's push on liquids and sediment are marked `removed (settling design 2026-11-23)` with the commit, their tests named as removed; the header's count is updated.
- [ ] **Step 3: A rule with no test gets one here**, red first, in the suite of its law.
- [ ] **Step 4: Run both gates and the windowed runner on both drivers; PASS, no warning.**
- [ ] **Step 5: Commit** `docs(liquids): the settling design's coverage rows; the correction's rows retired`. The plan then hands back to the liquids plan: its Task 24's documents and the owner's playtest, then 23b, 22c, the performance decision, the final review and the merge.

---

## Self-review notes (kept for the executor)

- Spec coverage. S1, S2, S7, S16: Task 4. S3, S4, S5, S9: Task 3. S6, S13: Task 2. S8: Task 5. S10 to S14: Task 6. S15: Task 7. S17: Task 8. S18: Task 9. N1: Task 3; N2 to N5, N8: Task 2 (N5's closed pass: Task 4); N6: Task 6; N7: Task 7; N9: Tasks 9 and 10. Spec 6.1's other changes: Task 14 (twin), Task 16 (device); the credit as a motion word: Task 1. Spec 6.9: Tasks 9 and 10. Spec 6.11: Tasks 10, 11, 14, 17. Spec 7.1: Task 1 (`DENSITY_STIFFNESS_Q` leaves in Task 16). Spec 7.4: Tasks 14 and 21 (stated, kept open, out of scope). Spec 9: Tasks 16 to 20. Spec 10.2 and 10.3: Tasks 12 to 15. Spec 10.4: the law tasks and Task 14's scenes. Spec 10.5: Task 14 (the headless pins) and Task 20 (the windowed ones). Spec 11: Task 21. Spec 12: risks 1, 3, 5, 6, 10, 12, 13, 15 to 19 in Task 14; 2, 4, 7, 8, 9 in Task 15; 12's device half in Task 20; 14 in Tasks 6 and 8; 10 and 11 to the owner's playtest. C5, C10: Task 14. C11: Tasks 3, 4, 12, 14.
- Where a task's tests are laid for a later law: Tasks 5 and 8 lay the upper cell's credits at `POS_ONE` so that Task 9's pace finds each passage due; Tasks 4 and 6 assert on cells and amounts, not on kinds a later candidate could out-bid.
- The one conditional piece of work: M4 and the edits to `stage_mass.gd` and `liq_p2g.glsl` run only if R24 goes by C5's rule.
- What the plan could not settle and names for the controller: spec 10.5 lists the windowed pins among the wire-in task's, and the device has no stage 14b until Phase C, so they are re-taken in Task 20 and the windowed runner is knowingly unequal from Task 14 to Task 20 (Global Constraints); the trap scene's exact cells are Task 12's to find under the rule given there; R152's fixtures live in the ledger's workspace and are homed by Task 15.
