# Liquid Settling, Amendment 3: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The settle stage (stage 14b) becomes the flat law the spikes measured: a plan and an apply a phase, with the size rule's lone-particle clause, on the twin and on the device, held hash for hash to the spike's results; the tree's pass loop, its candidates, their tests and `liq_settle.glsl` leave.

**Architecture:** Ten tasks, F1 to F10, in the order of the design's section 9. F1 puts the candidate's five last changes on the device on a scratch copy and times them; its two figures (gate K11) decide whether anything is built. F2 to F4 write the law on the twin standalone, tests first, and F4 holds it to the spike's own code call by call. F5 gives the settling probe the spike's run rule, picture measure and 96 by 72 runner. F6 wires the law in, adds S33, removes the old candidates, and is held to the spike's end hashes (gate H9) before any figure is re-pinned. F7 writes the measuring's record. F8 and F9 put the two stages and S33 on the device and close on the windowed runner and K11. F10 writes the documents.

**Tech Stack:** Godot 4.8, GDScript; GLSL compute stages on a local rendering device; the twin (`src/liquids/twin/`) is the reference, stage for stage. The unit runner `tests/unit/run_unit_tests.gd` and the integration runner `tests/integration/run_integration_tests.gd`, both through `tests/godot_safe.sh`; the settling probe under `tests/perf/liquids/settling/`.

**Spec:** `docs/superpowers/specs/2026-12-26-liquid-settling-amendment-3-design.md` ("amendment 3"; approved by the owner on 2026-12-26; cited by section, law S26 to S33, bound N16 to N18, call C30 to C40, gate H9 and K11). It amends `2026-11-23-liquid-settling-design.md` ("the design") and its amendments 1 and 2. **The law as measured is code**: `src/liquids/twin/settle_flat.gd` and the `lone` clause of `src/liquids/twin/stage_merge_split.gd` in `tests/perf/liquids/settling_spikes/spike-7/spike-4.diff` (a diff against `079f573`), with exactly the switches `flat, change, both, paceup, paydue, loudx, liqfall, lone, loudway, rounds4, seatshare` on and every other switch off ("LZ"). Where amendment 3's words and that code differ, the code stands and the difference goes to the controller.

**Where this plan fits:** In place on `feature/liquids`, nothing pushed. The base is this plan's own commit; `git diff 079f573 HEAD -- src tests/unit tests/integration data` is empty there, so the spike's base and the tree's sources are one. The ledger is the settling plan's, `.superpowers/sdd/2026-11-23-liquid-settling/progress.md`; each task's brief, report and review go beside it as `task-F<n>-*`; rulings go on from R393. After F10 the settling plan's Tasks 21 and 22 run as changed below, then its final review, then the liquids plan resumes.

## Global Constraints

The settling plan's Global Constraints, amendment 1's and the Phase C file's bind every task here, with these:

- **The law is the spike's code under LZ.** No task improves it, simplifies a tie, or reorders a walk. A place where the code looks wrong is reported and built as the code has it. Amendment 3's section 12 lists what is left to the builder; this plan decides those below, and nothing else is the implementer's to change.
- **No static state** in `src/liquids/` (`guard_liquids_hold_no_static_state`): the spike's statics (`_op`, `_amt`, `_crossers`, `_against`, its counters) become fields of `LiquidState`, of a per-pair object, or of the tally.
- **GDScript only; one class a file; never `@warning_ignore`.** No float in the update path (the static guard walks the new files by their place).
- **A Godot run must never abort the engine.** Every run under `-d` goes through `tests/godot_safe.sh`, runs expected to fail and mutant runs included; a run the wrapper calls INVALID or STOPPED is neither green nor "seen to fail". Never set `GODOT_SAFE` by hand. A new `--script` entry point carries the guard `tests/unit/test_entry_guard.gd` holds.
- **Logs:** every debug print is under its switch before the first queued run; the first log's size is read after any edit to a print; no tool that reads a log whole is given a log above 200 MB (ruling R352).
- **Stopping processes** (the owner's rule, word for word): "Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit." Other Godot processes on this machine belong to other projects. When the hook refuses a command, do not rephrase it: hand back and say so; the identical command may be tried once more after a minute if the hook timed out (R353).
- **No wait loop is left running at a hand-back** (R202); a wait loop has a bound and prints "gave up".
- **Probe processes:** at most six at once (the owner allowed eight). A run of record carries no `-d`, runs headless under `timeout` with `< /dev/null`. Before any Godot process the probe lock is absent: `/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/PROBE_OF_RECORD.lock`.
- **A timing take is valid only on a quiet machine**: load average under 4 at its start (spike 6's takes were at 1.6 to 2.7), the lock held, one window at a time. If the machine does not go quiet within an hour, the task hands back and the controller asks the owner.
- **A windowed run is called a driver's only after its log's driver line is read and quoted** (R320). Shader changes are gated on Vulkan first, then Metal.
- **Git:** `project.godot` carries a line of the owner's editor and is never staged. Stage by the paths a step names; never `git add -A` or `git add .`; never `git stash`, `git checkout`, `git restore` or `git clean`; never push. A subagent's commit ends with its own model's `Co-Authored-By` line and `Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV`.
- **The scratch copy** is a git worktree outside the repo, made by the recipe of F1, Step 1. Nothing in it is committed; what a task makes there is saved into the repo as a diff and logs before the hand-back. The copy `scratchpad/chk10` belongs to the controller's records and is not edited.
- **A figure that differs goes to the controller.** A hash, a row, a count or a gate line that differs from this plan's or the reference's is reported with its log and stops the step. Nothing is re-pinned, loosened or explained away in a task (the design's lost-gate rule as amendment 3's 8.4 restates it).
- **All results are persisted in the repo** in the commit of the task that cites them: logs under `tests/perf/liquids/settling/logs/amendment3/<run>/`, device logs under `tests/perf/liquids/settling/logs/device/`, F1's under `tests/perf/liquids/settling_spikes/spike-8/`.
- **The window between the twin and the device.** From F6's commit to F9's the twin runs the flat law and the device the tree's old one. The two headless commands stay green throughout. The windowed runner is then knowingly unequal; F6 records which lines turn unequal and each of F8 and F9 names the lines it turns equal again. The sandbox runs the device and is not handed to the owner inside the window.
- **Tiers** (the owner's rule of 2026-11-22): a **law** task's implementer and its one reviewer are Fable high; a **normal** task's are Opus high; a scoped re-check of a small fix or a text-only round is Sonnet; never the max effort; one agent at a time.

## Review Focus

Inputs the design implies and no gate set exercises, most likely first. Each has its test in the task named.

- **A particle given two orders in one phase**, by a path no hand-built pair shows (a receiver of one class pair's share that is the giver of another's; a change's taker that is a crosser). Expected: never, by S26. Test: `phase_no_particle_holds_two_orders` (F4), a seeded sweep of generated pairs of two to four classes through the plan, checking the op bits before the apply.
- **Thread order.** The plan's pairs and the apply's particles in order, reversed and in a seeded shuffle must give one state. Test: `phase_threads_in_any_order` (F4) on the suite's small scenes; H6 shuffled in the record (F6).
- **Stale order words.** A state saved, copied or woken with order words left from another phase must give the same result as one with them clear. Test: `phase_stale_orders_change_nothing` (F4).
- **A table of more than 24 distinct classes.** Expected: refused at setup on the twin and on the device alike, one fault line, no run (N17). Tests: `table_range_classes_over_cap_refused` (F4), the windowed `liquid_table_refused` gains the case (F9).
- **A pair of gas alone with two gases** (risk 55): by S31's first clause it plans exchanges at S18's pace. Expected: the two gases sort by class, the books hold, no assert. Test: `loud_gas_alone_two_gases_sort` (F4), pinned by hand for its first exchange.
- **S33 on a full cell, a full pool, a particle in flight, and stale stage 3 fields** (risk 56). Expected: no division past `MERGE_ABOVE`, none without a free slot, none in flight; a spawn into a sleeping pool divides by the fields as they stand, the same on both sides. Tests: `size_rule_lone_*` (F6), the boundary parity's states (F8).
- **The probe on bad input**: a log above 200 MB, a reference row missing from the build's logs, a scene present twice (four scenes are in both `family` and `flips`). Expected: refused or reported by name, never a silent pass. Tests: F5, Step 6.

## What amendment 3 left to the plan, decided here

Each is the controller's call (ruling R393), binding on the tasks so that their interfaces meet.

1. **The order words on the twin** are one array in `LiquidState`, `settle_orders: PackedInt32Array`, `LiquidConstants.SETTLE_ORDER_WORDS` (6) words a particle slot, laid as the device lays them: the op bits, the amount, the energy, the two solute parts, the gain. It is a derived field: sized and zeroed in `_init`, not hashed, not saved, not compared by `LiquidParity.compare`, not copied by `LiquidParity.copy_of` (a copy starts clear). The apply clears a slot's six words when it has carried them out, as the device's does, so the array is all zero outside a phase. It is a stage's working memory and no state, and the state says so by name: `LiquidState.STAGE_WORK: PackedStringArray = ["settle_orders"]`. The guard `gpu_buffer_rows_cover_state` (`tests/unit/test_liquid_gpu_frame.gd`), which holds every array of the state to a row of `LiquidGpuFrame.buffer_rows`, takes a member named there as covered, does not count it among the rows' arrays, and fails if a name of the list is no `PackedInt32Array` of the state or is also a buffer row; from F8 it also holds each name to a row of `non_state_rows` of the same words (ruling R406, on F2's question: the plan had left the guard out).
2. **The twin's classes** (all in `src/liquids/twin/`):
   - `LiqSettleOrders` (`settle_orders.gd`): the layout and the op bits, and the writes with their assert's predicate.
   - `LiqSettleApply` (`settle_apply.gd`): the apply (S26, S32).
   - `LiqSettleDelivery` (`settle_delivery.gd`): one planned delivery, data only.
   - `LiqSettleDeliver` (`settle_deliver.gd`): S28.
   - `LiqSettlePlan` (`settle_plan.gd`): one pair's thread, an object as `LiqSettlePair` is (S27, S29, S30, S31).
   - `LiqSettlePhase` (`settle_phase.gd`): the stage standalone, until F6 moves its body into `LiqSettle.run` and `run_phase` and removes it.
3. **What stands of the tree's stage**: `LiqSettle`'s `PHASES`, `VERTICAL_FROM`, `REVERSED`, `pairs_of`, `pair_runs`, `gravity_open`, `books`; `LiqSettlePair`; `LiqSettlePotential`; `LiqSettleShare.paced_amount`; `LiqSettleSink`'s gain and cap; `LiqSettleTally`. What no caller under `src/` uses after F6 leaves with its tests (F6, Step 6).
4. **The flag for a shuffled order** is `LiqSettle.SHUFFLED := 4`, with the spike's seeds (`7919 + phase` for the pairs, `104729 + phase` for the particles) and its `_order` permutation, so that H6's shuffled runs can be compared with the spike's. With or without `REVERSED` it gives the shuffled order, which is the **ascending** order shuffled for the pairs and for the particles (the spike's `run_phase` reads `shuffled = reversed and shuf` and then passes `reversed and not shuffled` wherever it reverses: its switch `shuf` turns its reversed run into the shuffled one); `REVERSED` alone reverses the pairs' list and the particles' walk.
5. **The counts** are fields of `LiqSettleTally`, zero when no tally is given: `steps` (list entries visited in a stage call), `steps_most` (the heaviest pair), `transfers`, `exchanges_wanted`, `exchanges_made`, `round4` (exchanges that made a delivery in a fourth round), `seats`, `fall_pairs` (pairs that asked gravity by S31's third clause), `way_skips` (particles passed over by S31's second). S33's divisions and its refusals by the flight test are counted where the boundary's other counts are (read at F6's base).
6. **The device's stage files** are `liq_settle_plan.glsl` and `liq_settle_apply.glsl`; the order buffer is `settle_orders` in `LiquidGpuFrame.non_state_rows`. One text each, no variant compile.
7. **The probe's new arguments** are `--past=<n>` (ticks run past the held rest; default 100, `0` gives the form of the records before this plan) and `--shift=<n>` (every queued input n ticks later; default 0). The 96 by 72 runner is `tests/perf/liquids/settling/settling_run96.gd`; `run_arm.sh` takes its scenes as jobs (a job that begins `g:`, `w:` or `b:`).
8. **The reference of H9** is copied into the tree's records by F5 as `tests/perf/liquids/settling/logs/amendment3/reference/` (the `ROW` and `CRSR` lines alone, a file a log), from three folders of `spike-7/logs/controller/part4/`, each run under exactly LZ's switches with `SPK_PAST=100`: `ctl10/LZ/` (thirteen sets, 162 `ROW` lines, and 17 runner scenes), `ctl15/WLZ/` (the six sets the candidate's ring had left out: the twenty width boxes, `slack`, `motion`, `eruption`, `trap`, `sliver`; 38 `ROW` lines) and `ctl14/VLZ0/` (the vessel, `w:bowl:96:72`, one `CRSR` line). Together: 200 `ROW` lines over the probe's nineteen sets and 18 runner scenes (amendment 3, H9, as amended on 2026-12-26).
9. **F1's records** are a spike's by their nature (throwaway code on a scratch copy) and go to `tests/perf/liquids/settling_spikes/spike-8/`.

## File map

| file | task | what happens |
| --- | --- | --- |
| scratch copy: `src/shaders/liquids/liq_flat_plan.glsl`, `liq_flat_apply.glsl`, `liq_merge_split.glsl`, `src/liquids/liq_spike.gd` and the spike's counters | F1 | the five cures on the device; counts; saved as `spike-8/spike.diff` |
| `src/liquids/liquid_constants.gd` | F2, F6 | `SETTLE_ROUNDS`, `SETTLE_CLASSES`, `SETTLE_ORDER_WORDS` added (F2); `SETTLE_PASS_CAP` removed (F6) |
| `src/liquids/liquid_state.gd` | F2 | `settle_orders` |
| `src/liquids/twin/settle_orders.gd`, `settle_apply.gd` | F2 | created |
| `src/liquids/twin/settle_delivery.gd`, `settle_deliver.gd`, `settle_plan.gd` | F3, F4 | created (F3: the delivery, the single transfers); completed (F4: exchanges, pace, loud pairs) |
| `src/liquids/twin/settle_phase.gd` | F4, F6 | created (F4); removed, its body into `LiqSettle` (F6) |
| `src/liquids/twin/settle_tally.gd`, `stage_settle.gd` | F2, F4, F6 | the constant `SHUFFLED` (F2); the counts (F4); the pass loop, `choose`, `apply`, `PLAIN` leave (F6) |
| `src/liquids/liquid_table_range.gd` | F4 | the fault for more than `SETTLE_CLASSES` distinct classes |
| `src/liquids/twin/stage_merge_split.gd` | F6 | S33 |
| `src/liquids/twin/settle_choice.gd`, `settle_whole.gd`, and what is unused of `settle_share.gd`, `settle_sink.gd`, `settle_pair.gd`, `settle_potential.gd` | F6 | leave |
| `src/liquids/twin/liquid_twin_solver.gd` | F6 | untouched if `LiqSettle.run` keeps its signature; else its one call |
| `tests/unit/test_liquid_settle_apply.gd`, `_deliver.gd`, `_plan.gd`, `_exchange.gd`, `_pace.gd`, `_loud.gd`, `_phase.gd` | F2 to F4 | created |
| `tests/unit/test_liquid_settle.gd`, `_change.gd`, `_share.gd`, `_sink.gd`, `_pair.gd`, `_potential.gd`, `_scenes.gd`, `_pack.gd`, `test_liquid_size_rule.gd` | F6 | the removed candidates' tests leave; what stands stays; replay pins move; S33's tests added |
| `tests/perf/liquids/settling/settling_probe.gd`, `settling_gates.gd`, `settling_measure.gd`, `settling_scenes.gd`, `run_arm.sh`; new `settling_seen.gd`, `settling_course.gd`, `settling_run96.gd` | F5 | C38, C31 to C33, the comparer |
| `tests/perf/liquids/settling/REPORT.md`, `logs/amendment3/` | F5, F6, F7 | the reference; the record |
| `src/shaders/liquids/liq_settle_plan.glsl`, `liq_settle_apply.glsl`, `liq_merge_split.glsl`, `src/liquids/liquid_gpu_frame.gd`, `liquid_dispatch_plan.gd` | F8, F9 | the stages standalone and S33 (F8); the substep takes them (F9) |
| `src/shaders/liquids/liq_settle.glsl`, what is unread of `liquid_settle.glslinc`, the frame's `settle_work`, `tests/integration/liquids/liquid_settle_pack.gd` | F6, F9 | the pack with its unit test at F6 (it holds the old law to the twin); the shader and its buffer at F9 |
| `tests/integration/liquids/liquid_settle_states.gd`, `liquid_parity_scenes.gd`, `liquid_apply_states.gd`, `liquid_scenarios_96.gd`, `test_liquid_parity_*.gd`, `test_liquid_table_refused.gd`; `tests/unit/test_liquid_dispatch_plan.gd`, `test_liquid_shaders.gd` | F8, F9 | the parities retaken; the 96 by 72 pins re-pinned from the twin |
| the designs, `tests/COVERAGE.md`, `tests/perf/liquids/settling_spikes/README.md`, `CLAUDE.md` | F7, F10 | the documents |

---

### Task F1 (normal): The candidate's cures on the device, on a scratch copy; K11 decides (C35)

**Files:** the scratch copy alone, and the records `tests/perf/liquids/settling_spikes/spike-8/` (`report.md`, `spike.diff`, `tools/`, `logs/`) with a line in `tests/perf/liquids/settling_spikes/README.md`. Nothing under the repo's `src/`, `tests/unit/` or `tests/integration/` changes.

**Interfaces:**
- Consumes: spike 6's tools and procedure (`tests/perf/liquids/settling_spikes/spike-6/report.md` and `tools/`: `flat_parity.gd`, `scene_hashes.gd`, `compare_hashes.py`, `t1_settle.gd`, `t2_submissions.gd`, `run_one.sh`, `run_timed.sh`, `wait_quiet.sh`); the reference rows of `spike-7/logs/controller/part4/ctl10/LZ/`.
- Produces: `spike-8/spike.diff`, the scratch copy's whole change against `079f573`, whose two flat shaders and `liq_merge_split.glsl` are the texts F8 ports; the names of the counts (decision 5); K11's figures.

- [ ] **Step 1: The scratch copy.** `S=/private/tmp/claude-501/s/920716249564/scratchpad`. `git -C /Users/zholobov/src/gd-alchemy-proto worktree add --detach $S/a3dev 079f573`; `git -C $S/a3dev apply /Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7/spike-4.diff`; `godot --headless --import --path $S/a3dev` ends with no error line. Spike 6's tools are copied in where its report says they ran.
- [ ] **Step 2: The copy is the law.** Headless on the twin under LZ, by `spike-7/tools/compare_arm.sh` with `WT=$S/a3dev` and `OUT=$S/a3dev_logs`: the jobs `sink@sink:1` and `pours@pour:Water`. Expected: each `ROW` equals the reference's in `stop`, `rest`, `first_sleep`, `ticks_run`, `hash` and `twin_hash` (`pour:Water`: rest 114, 215 ticks, hash 5222101072060675409).
- [ ] **Step 3: Spike 6's device equals its twin at FX, before any change.** `flat_parity.gd` with `loudx states poured fill`, on Vulkan: 0 differing words; the log's driver line quoted.
- [ ] **Step 4: The counts.** In the scratch twin (counters of `LiqSpike`, no law changed, Step 2's two hashes unchanged): `round4`, `seats`, `fall_pairs`, `way_skips`, and S33's divisions and its refusals by the flight test. `flat_parity.gd` gains the arm LZ and prints the counts over the states it compared.
- [ ] **Step 5: The red run.** Parity under LZ with the shaders as spike 6 left them, on Vulkan. Expected: differing words above 0, in states where a count of Step 4 is above 0. This shows the check sees the cures; a 0 here means the states take none and Step 7 must add them first.
- [ ] **Step 6: The cures, one at a time, each followed by a parity run**, in this order: the fourth round (the loop's bound); the seat (one bit of the op word, one product and one division in the apply, N18); S31's second clause (a test in the walk of the delivery's giving cell and one more walk for the amounts); S31's third clause (a count in the gather's walk); S33 in `liq_merge_split.glsl` (a walk of the cell's list for "alone of its key", S4's flight test on stage 3's buffers, inside the cap of three and the free-slot rule). The re-read rule (R165) holds for every text. No law of the twin changes.
- [ ] **Step 7: The parity passes through every cure.** Over the states compared, each count of Step 4 is above 0; a state is added for a count at 0, and the states added are listed with what each takes. S33 is compared through the boundary (the apply's parity of Task 17 in the spike's form), with a state that takes it and a state refused by each of its five conditions. Expected: 0 differing words on Vulkan and on Metal, each driver line quoted.
- [ ] **Step 8: The whole scenes**, the device against the twin at every tick's hash point with the boundary in the tick, under LZ, on both drivers (`scene_hashes.gd`, `compare_hashes.py`): the game's `g:poured`, `g:fill`, `g:wash`, `g:laid` and the two-liquid `w:pour2:Oil:Water`. Expected: every tick equal. Each scene is run to the reference `CRSR` line's `ticks_run` where the tool can run it that far, and its hash there is the reference's; where it cannot, the report says so and the device's equality with the twin at every tick stands alone (pre-flight ruling R400).
- [ ] **Step 9: The mutants.** Five, one a cure, each a one-line break of that cure in the shader (the round bound at 3; the seat's quotient not taken; the test of the giving cell's walk dropped; the gather's count ignored; S33's "alone" test always true). Each turns Step 7's check red; each log is kept; the shader is restored and Step 7 run once more, green.
- [ ] **Step 10: K11's two figures**, by spike 6's procedure (the lock, the wait for quiet, the laws alternating within a take), on both drivers, LZ against the tree's law:
  - the stage: T1 on `poured` at tick 57 as the device reaches it under the tree's law, the four settle phases, plan and apply dispatches, the lists not counted; three takes, the middle one. **Gate: at most 3.0 ms.**
  - the call: T2, a call of the tick's twelve substeps, for `poured`, `wash` and `fill`, one run a driver. **Gate: no call at 100 ms or more.** The mean and longest call of each and the longest whole tick with its boundary are recorded.
- [ ] **Step 11: The records and the commit.** `spike-8/report.md` (what was built, the counts, the parity tables, the mutants, the times beside spike 6's, the driver lines, what was not done), `spike-8/spike.diff` (`git -C $S/a3dev diff` with the untracked files, by spike 7's `tools/make_diff4.sh` form), the tools and the logs; a paragraph in `settling_spikes/README.md`. `~/Library/Logs/DiagnosticReports/` holds no new Godot report (two of 2026-12-25 are known). Commit `docs(liquids): spike 8: the candidate's five cures on the device, equal to the twin on both drivers; K11's figures`.
- [ ] **Step 12: Hand back** K11 met or not met, with the figures. **The controller decides**: met, F2 begins; not met, the figures go to the owner before anything is built.

---

### Task F2 (law): The order words and the apply (S26's apply, S32, N18)

**Files:**
- Create: `src/liquids/twin/settle_orders.gd`, `src/liquids/twin/settle_apply.gd`
- Modify: `src/liquids/liquid_constants.gd`, `src/liquids/liquid_state.gd`, `src/liquids/twin/stage_settle.gd` (the constant `SHUFFLED := 4` alone), `tests/integration/liquids/liquid_parity.gd` (only if `copy_of` or `compare` walks every array by reflection: the orders are left out), `tests/unit/test_liquid_gpu_frame.gd` (the guard `gpu_buffer_rows_cover_state` takes `LiquidState.STAGE_WORK`, decision 1)
- Test: `tests/unit/test_liquid_settle_apply.gd`; rows in `tests/COVERAGE.md`

**Interfaces:**
- Produces:
  - `LiquidConstants.SETTLE_ROUNDS := 4`, `SETTLE_CLASSES := 24`, `SETTLE_ORDER_WORDS := 6`, each with its derivation in its comment (amendment 3, 6.1).
  - `LiquidState.settle_orders: PackedInt32Array`, `SETTLE_ORDER_WORDS * capacity` words, zero, and `LiquidState.STAGE_WORK: PackedStringArray = ["settle_orders"]` (decision 1).
  - `LiqSettleOrders`: `const OP := 0`, `AMOUNT := 1`, `ENERGY := 2`, `SOLUTE_A := 3`, `SOLUTE_B := 4`, `GAIN := 5`; the bits `CROSS := 1`, `GIVE := 2`, `RECV := 4`, `HOLDER := 8`, `UPPER := 16`, `EVEN := 32`, `PAY := 64`, `SEAT := 128`; `static func op(s: LiquidState, i: int) -> int`; `static func word(s: LiquidState, i: int, w: int) -> int`; `static func is_free(s: LiquidState, i: int) -> bool` (`free` is `Object`'s; the particle holds none of `CROSS`, `GIVE`, `RECV`); `static func add(s: LiquidState, i: int, bits: int) -> void`; `static func set_share(s: LiquidState, i: int, bits: int, amount: int, energy: int, solute_a: int, solute_b: int) -> void`; `static func set_gain(s: LiquidState, i: int, gain: int) -> void`; `static func clear_slot(s: LiquidState, i: int) -> void`; `static func order_of(n: int, reversed: bool, shuffled: bool, seed_value: int) -> PackedInt32Array` (the spike's `_order`, the walk order of `n` threads).
  - `LiqSettle.SHUFFLED := 4` (decision 4).
  - `LiqSettleApply`: `static func run_particle(s: LiquidState, i: int, phase: int) -> void`; `static func run(s: LiquidState, phase: int, flags: int = 0) -> void` (every slot under `s.live`, in the order `order_of(s.live, reversed, shuffled, 104729 + phase)` gives for the flags).

The law, from the spike's `_apply` under LZ (`hold` off, `paydue` on), one particle reading and writing its own words, in this order:

1. **The seat** (`SEAT` and `RECV`): the velocity word of the phase's axis becomes `sign(v) * mul_div_u(|v|, amount before, amount before + the share)`; `v == 0` is left; the carry and the other axis are not touched.
2. **The share** (`GIVE` or `RECV`): energy, the two solute amounts and the amount move by the order's words, down for a giver and up for a receiver.
3. **The credit** (`UPPER`): a holder's credit is its stored credit plus the gain; it pays `POS_ONE` when it crosses or holds `PAY`; a paying holder that crosses on an even row (`EVEN`) pays the gain as well; an upper particle that is no holder stores 0; what is stored is clamped to `[-POS_ONE, POS_ONE]`.
4. **The crossing** (`CROSS`): with `c` the particle's cell on the phase's axis, `face = ((c + 1) if (c & 1) == (phase & 1) else c) * POS_ONE`; the position becomes `face + (face - 1 - pos)`; the axis' velocity and carry are zeroed.

Then the slot's six words are cleared.

- [ ] **Step 1: The base.** `git status --short` shows ` M project.godot` alone. The import ends with no error line; the unit suite is 1 051 run, 1 051 passed, no script error, no warning.
- [ ] **Step 2: Stubs and the failing tests.** The two classes with their functions returning nothing or 0, the field and the constants, so that the tests fail as tests. In `test_liquid_settle_apply.gd`, each with its quanta derived in its comment and the break it catches named:
  - `orders_layout_and_bits`: the six offsets and eight bits by value; a share written and read back; `free` on both sides of each of its three bits.
  - `apply_cross_mirrors_by_cell_parity_and_phase`: a particle at position word `3 * 65_536 + 100` on the axis. Phase 1: `(3 & 1) == (1 & 1)`, the face is `262_144`, the position becomes `262_144 + (262_143 - 196_708) = 327_579`. Phase 0: the face is `196_608`, the position becomes `196_608 + (196_607 - 196_708) = 196_507`. The same on y for phases 3 and 2. The axis' velocity and carry are 0 after, the other axis' unchanged.
  - `apply_share_moves_amount_energy_and_solutes`: a giver and a receiver with the same order words; each of the four words down by them and up by them; the sums over the two unchanged.
  - `apply_seat_scales_the_axis_velocity`: amount before 100 000, share 25 000, velocity 20 000 on the axis: `20_000 * 100_000 / 125_000 = 16_000`; `-20_000` gives `-16_000`; a floor toward 0 on a quotient with a remainder (velocity 7, amount before 3, share 2: `21 / 5 = 4`, and `-7` gives `-4`); velocity 0 stays 0; the carry and the other axis are unchanged.
  - `apply_change_is_not_seated`: `RECV` without `SEAT` leaves the velocity.
  - `apply_credit_holder_gains_pays_and_clamps`: credit 60 000, gain 5 056: stored 65 056 when it neither crosses nor pays; with `CROSS`: `65_056 - 65_536 = -480`; with `CROSS` and `EVEN`: `-480 - 5_056 = -5_536`; with `PAY` and no `CROSS`: `-480`; credit 65 000 and gain 5 056 with no payment clamps to `65_536`; an upper non-holder with any credit stores 0; a particle without `UPPER` keeps its credit.
  - `apply_steps_in_order`: one upper holder that receives 25 000 and is seated (a receiver never crosses, S26): the seat reads the amount before the share is added (16 000, not `20_000 * 125_000 / 150_000 = 16_666`), the amount is then 125 000 and the credit its stored credit plus the gain; and one holder that gives with a crossing's change and crosses: its amount falls by the change, its credit pays, its position is mirrored and its axis velocity is 0. The test pins each word after.
  - `orders_walk_order`: `order_of` in order, reversed, and shuffled by the spike's permutation for a count of 5 with the seed `104729` (the expected list read once from the spike's `_order` in the scratch copy and written into the test with that said).
  - `apply_clears_its_orders`, `apply_threads_in_any_order` (in order, reversed, shuffled: one state, on a state of a dozen ordered particles).
  - `seat_range_row`: N18, `|v|` at `2^31 - 1` and amounts at `SHARE_CEIL_Q`, the product held in two words, the quotient at most `|v|`.
- [ ] **Step 3: Run them through `tests/godot_safe.sh`; each fails as a test** (not as a script error; a run the wrapper calls INVALID is not "seen to fail").
- [ ] **Step 4: Implement** `LiqSettleOrders` and `LiqSettleApply` as above. `set_share` asserts that the particle holds neither `GIVE` nor `RECV`; `add` asserts nothing (the spike marks a crosser, and the giver of a crossing with change, without one); `is_free` is the predicate F3's `write` asserts on a share's giver and receiver before it writes anything of that share, as the spike's `_write` does (pre-flight ruling R399).
- [ ] **Step 5: The gate.** The import; the unit suite, 1 051 and the new tests, no warning; the headless integration runner as at the base.
- [ ] **Step 6: The coverage rows** (S26's apply, S32, N18) and the commit `feat(liquids): the settle stage's order words and its apply (amendment 3, S26 and S32), standalone`.

---

### Task F3 (law): A delivery and the single transfer (S27, S28)

**Files:**
- Create: `src/liquids/twin/settle_delivery.gd`, `src/liquids/twin/settle_deliver.gd`, `src/liquids/twin/settle_plan.gd`
- Test: `tests/unit/test_liquid_settle_deliver.gd`, `tests/unit/test_liquid_settle_plan.gd`; rows in `tests/COVERAGE.md`

**Interfaces:**
- Consumes: F2's `LiqSettleOrders`; the tree's `LiqSettlePair`, `LiqSettle.gravity_open`, `LiqSettlePotential` (`comp_change`, `optimum`, `transfer`), `LiqSettleShare.paced_amount`.
- Produces:
  - `LiqSettleDelivery` (data): `whole: int`, `giver: int`, `receiver: int` (each -1 for none), `share: int`, `change: bool`, `due: bool`, `crossers: PackedInt32Array`, `steps: int`.
  - `LiqSettleDeliver`: `static func plan(...) -> LiqSettleDelivery`, the spike's `_deliver` under LZ, its statics turned into parameters (the list of the cell the delivery leaves, the other cell's, the class, `target`, `due_only`, the gain, the cap, the limit, `change`, `no_whole`, and the way a loud pair's delivery moves, 0 in a quiet pair); `static func write(s: LiquidState, d: LiqSettleDelivery, share: int) -> void`, the spike's `_write`. F3's report gives the final parameter list, which F4's dispatch carries.
  - `LiqSettlePlan`: `func _init(s: LiquidState, a: int, b: int, horizontal: bool, tally: LiqSettleTally = null)`; `func run() -> void` (the gather, the single transfers; F4 adds the exchanges after them); `var steps: int`.

The law is amendment 3's S27 and S28 and the spike's `_plan` to its call of `_exchanges`, and `_deliver`, `_write`, `_passed`, `_change_least`, `_dead_band` under LZ. Under LZ the switches read: `change` and `both` on; `relief`, `relief1`, `relieflight`, `over`, `over1`, `greedy`, `biggiver`, `small`, `near`, `nodead`, `nopace`, `changeroom`, `change1`, `quietchange`, `ride`, `swap`, `twice`, `hold` off. What a plan reads once and what moves with it is S26's paragraph "What a plan reads once".

- [ ] **Step 1: The base** (F2's commit): the import and the unit suite green.
- [ ] **Step 2: Stubs and the failing tests**, each derived by hand from S13's optimum and S28, on pairs of a few particles built with the suite's helpers (`tests/unit/liquid_test_helpers.gd`):
  - In `test_liquid_settle_plan.gd`: `single_particle_moves_down_when_it_fits` (5.10's first line, on both sides of `m <= F - F_b`); `single_worked_change` (5.10: `t_g = 100_000`, the particle of 131 072 stops the prefix, the share is 100 000, water's pace halves it to 50 000); `single_prefix_and_share` (5.10: 262 144 crosses whole, 37 856 is left, paced to 18 928); `single_pit_rests_under_the_dead_band` (5.10: a vertical pair, the lower cell 537 over, the upper with room: the optimum is -537, under `SHARE_MIN_Q`, dropped; and 1 024 over passes); `single_dead_band_at_1023_and_1024`; `single_pace_by_each_registry_liquid`; `single_classes_densest_first` (the second class planned on the sums the first left); `single_compression_alone_in_a_loud_pair` and `single_compression_alone_under_a_closed_guard` (gravity reads 0; the transfer is held to the interval that relieves the over-full cell); `plan_reads_guard_and_loudness_once` (a pair whose first class's transfer would close the guard: the second class is still planned under the guard as the phase found it).
  - In `test_liquid_settle_deliver.gd`: `deliver_prefix_on_both_sides_of_target`; `deliver_stopper_is_the_giver`; `deliver_giver_is_first_that_does_not_cross`; `deliver_receiver_is_smallest_of_the_key` with its tie and its ceiling at `SHARE_CEIL_Q`; `deliver_crossing_with_change` (no particle of the key in the other cell: the stopper crosses whole and gives its amount less the remainder to the smallest other particle of its key that stays, with that taker's tie and room); `deliver_change_floor_at_size_min`; `deliver_no_receiver_and_no_taker_passes_nothing`; `deliver_passes_over_an_ordered_particle`; `write_energy_and_solutes_in_proportion` for a share and for a change (`mul_div_u(word, share, held)` each); `write_marks_the_share_seated_and_the_change_not`.
- [ ] **Step 3: Each fails as a test.**
- [ ] **Step 4: Implement.** No static; the delivery's crossers are the delivery's field.
- [ ] **Step 5: The gate**, as F2's Step 5.
- [ ] **Step 6: The coverage rows** (S27, S28) and the commit `feat(liquids): the settle plan's single transfer and its delivery (amendment 3, S27 and S28), standalone`.

---

### Task F4 (law): The exchange, the sink pace, loud pairs; the phase whole; the law held to the spike's code (S29, S30, S31, S26, N16, N17)

**Files:**
- Modify: `src/liquids/twin/settle_plan.gd`, `src/liquids/twin/settle_tally.gd`, `src/liquids/liquid_table_range.gd`
- Create: `src/liquids/twin/settle_phase.gd`
- Test: `tests/unit/test_liquid_settle_exchange.gd`, `test_liquid_settle_pace.gd`, `test_liquid_settle_loud.gd`, `test_liquid_settle_phase.gd`; a row in `tests/unit/test_liquid_table_range.gd`; rows in `tests/COVERAGE.md`
- Records: `tests/perf/liquids/settling/logs/amendment3/law_check/`

**Interfaces:**
- Consumes: F2's and F3's classes; `LiqSettlePotential.xshare_gh_closed`, `xshare_amount`, `transfer_pair`, `less`; `LiqSettleSink`'s gain and cap; `LiqSettle.pairs_of`, `pair_runs`, `books`; `LiqCellLists.run`.
- Produces: `LiqSettlePhase.run(s: LiquidState, flags: int = 0, tally: LiqSettleTally = null) -> void` (four phases, the cell lists rebuilt before each, the books compared when a tally is given) and `run_phase(s, phase, flags, tally)` (the plan over the phase's pairs, taken by `LiqSettle.pairs_of(s, phase, reversed and not shuffled)` and walked in the order `order_of(count, false, shuffled, 7919 + phase)` gives, as the spike's `run_phase` does; then the apply over the slots by `LiqSettleApply.run`, whose walk is `order_of(live, reversed and not shuffled, shuffled, 104729 + phase)`); the tally's fields of decision 5; `LiquidTableRange`'s fault for more than `SETTLE_CLASSES` distinct classes (a class is `density_q >> SETTLE_RHO_SHIFT`).

The law is S29 to S31 and the spike's `_exchanges`, `_classes_no_gas`, `_moving_against` and the rest of `_plan` under LZ: `loudx`, `liqfall`, `loudway`, `rounds4`, `paceup`, `paydue` on; `loudfall`, `loudsink`, `loudfluid`, `loudlevel`, `loudlow`, `loudpart`, `loudroom`, `loudroomh`, `uplight`, `xchange`, `nox`, `swap` off. Two things the code does that the words were brought to (amendment 3, section 14) and that a builder working from intuition gets wrong: the walk that names the holders does not pass over a particle with an order; a due holder that gave the share pays only when the exchange's other side moved a whole particle by the prefix.

- [ ] **Step 1: The base** (F3's commit).
- [ ] **Step 2: The failing tests**, hand-derived:
  - `test_liquid_settle_exchange.gd`: `exchange_g_and_h_closed_form`; `exchange_direction_by_the_sign_of_g`; `exchange_equal_in_one_round`, `_in_two_rounds`, `_in_four_rounds`, `exchange_unequal_after_four_is_dropped`; `exchange_of_two_shares_under_the_dead_band` (dropped under `max(2, SHARE_MIN_Q)`), `_paced_by_the_more_viscous`, `_capped`; `exchange_passes_over_an_ordered_particle`; `exchange_a_class_in_one_exchange_only`; `exchange_amounts_summed_once`.
  - `test_liquid_settle_pace.gd`: `pace_holders_and_gain`; `pace_holder_with_an_order_is_still_a_holder`; `pace_due_on_both_sides_of_pos_one`; `pace_lighter_whole_particle_needs_a_passage`; `pace_due_holders_share_is_the_passage`; `pace_cap_holds_a_share_not_a_change`; `pace_who_pays_even_and_odd_row`; `pace_giver_pays_only_against_a_whole_crosser`; `pace_upper_non_holder_resets`; `pace_stored_range`; `pace_tracer_first_passage_at_substep_13` (5.10: `h = 409_600`, the value `-56_294_995_342_131_200`, `t = 131_072`, gain 5 056, due at 13) and `pace_tracer_six_rows_by_substep_78`; `pace_grain_passes_whole_and_water_rises_as_a_share` (5.10: 16 573 q to the particle of 114 499 q, gain 3 276).
  - `test_liquid_settle_loud.gd`: each of S31's three clauses on both sides of each of its conditions: the guard open and closed; a particle against the delivery's way at 16 383 and at 16 384, in each direction; that particle may still receive and take a change and is a holder; the upper cell typed FLUID and not; two classes that are no gas against one class and a gas; `loud_gas_alone_two_gases_sort` (Review Focus).
  - `test_liquid_settle_phase.gd`: `phase_plans_then_applies` (an order of each kind written and carried out); `phase_threads_in_any_order`, `phase_no_particle_holds_two_orders`, `phase_stale_orders_change_nothing` (Review Focus); `phase_keeps_the_books` (amount, energy and solutes by key over a stage call); `phase_steps_under_n16` (a range row: a pair of `n` classes and its lists' lengths against N16's count of walks); `phase_tally_counts` (each count of decision 5 by a pair built to raise it by one).
  - `test_liquid_table_range.gd`: `table_range_classes_over_cap_refused` (25 distinct classes: one fault line; 24: none).
- [ ] **Step 3: Each fails as a test.**
- [ ] **Step 4: Implement.**
- [ ] **Step 5: The gate**, as F2's Step 5.
- [ ] **Step 6: The law held to the spike's code, call by call**, in the scratch copy (F1's `a3dev`, or a fresh one by F1's Step 1 if the scratchpad was cleared; the shaders play no part). Every file F2 to F4 created or changed under `src/` is copied over it (in `stage_settle.gd` the one constant is added by hand, the copy's file keeping the spike's lines), and the import run. In the copy's `LiquidTwinSolver._run_substep`, under an environment switch `A3_CHECK`: before the settle call, `var c := LiquidParity.copy_of(s)`; `LiqSettlePhase.run(c, settle_flags, check_tally)`; then the spike's `LiqSettleFlat.run(s, settle_flags, settle_tally)`; then `LiquidParity.compare` of `c` and `s` over every array, the scalars and the changed flag; the count of calls, of differing calls and the first difference are printed at the run's end with `check_tally`'s counts. The run's own state is the spike's throughout, so its end hash is still the reference's. Run headless under LZ by `spike-7/tools/compare_arm.sh` (`WT` the copy), at most six processes: `sink` (its nine scenes), `pours@pour:Water`, `pours2@pour2:wm`, `pours2@pour2:mw`, `rows`, `odd`, `heap`, `order`, `flips`, `pockets`, and the runner's `b:sink:Mercury` and `w:three`. The set `order` runs each scene reversed as well, so the reversed order is in the check; `order` is run once more under LZ with the spike's switch `shuf`, the check handing `SHUFFLED` to the build's side on the calls the spike shuffles. **Expected: 0 differing calls in every job; every count of decision 5 above 0 over the jobs together; each job's `ROW` or `CRSR` line equal to the reference's.** A difference is traced to the pair and the walk and the build brought to the code; it is not a ruling of the task.
- [ ] **Step 7: The records** (`law_check/`: the patch of the copy's solver, the queue, each job's closing lines and its row, a table), the coverage rows (S26, S29, S30, S31, N16, N17) and the commit `feat(liquids): the flat settle law whole on the twin, standalone, equal to the spike's code call by call (amendment 3, S26 to S31)`.

---

### Task F5 (normal): The probe takes the spike's run rule, picture and runner (C38), the new readings (C31 to C33) and the comparer (H9)

**Files:**
- Create: `tests/perf/liquids/settling/settling_seen.gd`, `settling_course.gd`, `settling_run96.gd`
- Modify: `tests/perf/liquids/settling/settling_probe.gd`, `settling_gates.gd`, `settling_measure.gd`, `settling_scenes.gd` (only what the three need), `run_arm.sh`
- Test: `tests/unit/test_settling_measure.gd` and the gates' unit tests where the base has them, else `tests/unit/test_settling_gates.gd`; `tests/unit/test_entry_guard.gd` gains the new entry point
- Records: `tests/perf/liquids/settling/logs/amendment3/reference/`, `logs/amendment3/probe_check/`

**Interfaces:**
- Consumes: the spike's probe in `spike-4.diff` (`spk_seen.gd`, `spk_course.gd`, `spk_run96.gd`, its change to `settling_probe.gd`), less every use of `LiqSpike`; `spike-7/tools/verdict.py`'s `still_from` and `motion0` as the definitions (amendment 3, 8.1).
- Produces: the probe's arguments `--past=<n>` and `--shift=<n>` (decision 7); in each `ROW` the keys `first_sleep`, `ticks_run`, `still_from` (the tick of the last drawn change; the stop when none follows it), `motion0_from` (the first tick from which the `nonzero` count is 0 to the run's end, -1 when it never is); the per-tick `CRS` lines and the closing `CRSR` line in the spike's form, so that spike 7's tools read the tree's logs; `--compare=<dir> --against=<dir>`, which prints a line a scene (`H9 <scene>: EQUAL` or `DIFFERS <field>: <build> for <reference>`), a line for each reference scene the build's logs lack and for each scene met twice with unequal rows, and a closing `GATE H9: PASS|FAIL (<n> scenes, <m> differ, <k> missing)`; the gate reader's refusal of a log above 200 MB.

**No law changes:** `git diff --stat <base> -- src` is empty at the hand-back.

- [ ] **Step 1: The base** (F4's commit): import, unit suite, headless integration runner green.
- [ ] **Step 2: The gates' readings, tests first** (rows built by hand as dictionaries):
  - C31: a clause that names the tick of a sleep (K1's 50 and the slack probe's 60, K8's and C22's 100, K6's and K10's) is met when `still_from - stop` and `motion0_from - stop` are both at most the clause's ticks; the line prints the three times (still, no velocity, asleep) and says "met by C31" when the sleep alone is late. Tests on both sides of each bound, and a row that goes still and changes again (its `still_from` is the later tick).
  - C31, the counts: "at rest by the run's end" prints as a record, the scenes that end still and not asleep listed by name; a scene that ends not still is a FAIL line.
  - C32: K5's pit cell under `FRAC_ONE + SHARE_MIN_Q` (1 049 600 q): 1 049 599 passes, 1 049 600 fails.
  - C33: H4 at every tick's end of a pour set: no cell above `FRAC_ONE + SIZE_MAX_Q + 256`; at rest H4 as it stands.
  - K6's order clause stays on the ticks to flat and to asleep.
  - The reader: a log above 200 MB is refused with one line and exit status 2, by the file's length, before it is opened.
- [ ] **Step 3: Make them pass** in `settling_gates.gd` and `settling_measure.gd`.
- [ ] **Step 4: The run rule, the picture, the runner.** From the spike's files, as tools of the tree with the tree's entry guard: `settling_seen.gd` (the drawn picture by the layer's own rule, its last change), `settling_course.gd` (the `CRS` lines, `--past`, `--shift`), `settling_run96.gd` (the 96 by 72 scenes `g:`, `w:`, `b:` on the twin, the vessel `w:bowl:96:72` and the deep bowl `w:bowl:32:72` among them). The spike's environment switches become the arguments of decision 7; its `P4_*` prints and `spk_fixed.gd`, `spk_stage4.gd` are not taken. `run_arm.sh` passes the two arguments through and takes the runner's scenes as jobs.
- [ ] **Step 5: The reference.** `logs/amendment3/reference/`: for each log of the three folders of decision 8, a file of its `ROW` and `CRSR` lines alone; a `README.md` naming the source of each and the switches it ran under. Counted: 200 `ROW` lines (162 and 38) and the `CRSR` lines of 18 runner scenes (17 and the vessel).
- [ ] **Step 6: The comparer, tests first on small made-up folders**: equal; one field differing; a reference scene missing from the build; a scene twice with equal rows (one line) and with unequal rows (reported); a log above 200 MB refused.
- [ ] **Step 7: The probe is the spike's probe**, shown on the tree's law, which the spike's arm R0 ran (`spike-7/logs/R0/`, `SPK_PAST=100`). Headless, at most six processes, into `logs/amendment3/probe_check/`: `pours@pour:Water`, `pours@pour:Mercury`, `heap`, `odd`, `deep`, and the runner's `g:fill` and `b:column` (each is in R0). **Expected: `--compare` against R0's lines gives EQUAL for every scene in `stop`, `rest`, `first_sleep`, `ticks_run`, `hash` and `twin_hash`; `still_from - stop` and `motion0_from - stop` for `pour:Water` are 13 and 19 and for `pour:Mercury` 14 and 20** (`spike-7/logs/controller/part4/ctl10/tables/pours_times.txt`, the tree's first sample). With `--past=0` `sink:1`'s row is the row of `tests/perf/liquids/settling/logs/record/` but for its time field and the new keys.
- [ ] **Step 8: The gate** (import, unit suite with no warning, headless integration runner) and the commit `test(liquids): the settling probe runs past the rest, measures the drawn picture, runs the 96 by 72 scenes and compares against a reference; the gates read stillness (amendment 3, C31 to C33, C38)`.

---

### Task F6 (law): The law wired in; S33; the old candidates leave; held to the spike's hashes; every replay figure re-pinned

**Files:**
- Modify: `src/liquids/twin/stage_settle.gd`, `stage_merge_split.gd`, `settle_pair.gd`, `settle_potential.gd`, `settle_share.gd`, `settle_sink.gd`, `src/liquids/liquid_constants.gd`; `liquid_twin_solver.gd` only if the call changes
- Remove: `src/liquids/twin/settle_phase.gd`, `settle_choice.gd`, `settle_whole.gd`; `tests/unit/test_liquid_settle_pack.gd` and `tests/integration/liquids/liquid_settle_pack.gd` (Task 18's form of the old law); the removed candidates' tests
- Test: `tests/unit/test_liquid_size_rule.gd` (S33); every unit and headless integration test with a replay pin downstream of the substep
- Records: `tests/perf/liquids/settling/logs/amendment3/h9/`, `logs/amendment3/window/`

**Interfaces:**
- Consumes: F4's `LiqSettlePhase`; F5's probe and reference.
- Produces: `LiqSettle.run(s, flags, tally)` and `run_phase` with the flat law's body, their signatures unchanged; `LiqSettle.run_pair`, `choose`, `apply` and `PLAIN` gone; S33 in `LiqMergeSplit`'s division walk; the counts of S33's divisions and of its refusals by the flight test; the list of windowed lines that are unequal in the window.

S33 as the spike's clause has it, in the division walk after the clause that divides a particle above `SIZE_MAX_Q` and inside the same cap (`made >= SPLIT_BELOW - 1`) and free-slot test: a particle is halved when its amount is at least `2 * SIZE_MIN_Q`, the cell's live count with the divisions made here is under `MERGE_ABOVE`, its kind is `KIND_LIQUID`, it is the only live particle of its key in its cell (one walk of the cell's list), and it is not in flight (`LiqSettlePair.in_flight`, on the stage 3 fields as the last substep left them).

#### Part 1 (the implementer; nothing is committed)

- [ ] **Step 1: The base** (F5's commit): import, unit suite, headless integration runner green; the windowed runner's last record is 11 of 11 on both drivers (`tests/perf/liquids/settling/logs/device/`).
- [ ] **Step 2: S33's tests, failing first**, in `test_liquid_size_rule.gd`, hand-built cells: `size_rule_lone_divides` (a lone liquid particle of 40 000 q becomes two of 20 000 at the positions the division's rule gives); `size_rule_lone_refused_under_two_slivers` (32 767 stays, 32 768 divides); `size_rule_lone_refused_with_a_second_of_its_key`; `size_rule_lone_refused_for_gas_and_sediment`; `size_rule_lone_refused_in_flight`; `size_rule_lone_refused_at_merge_above` (the cell's count with the divisions made at 16); `size_rule_lone_inside_the_cap_of_three` (a cell with three particles over `SIZE_MAX_Q` and a lone one: three divisions, the lone one waits); `size_rule_lone_refused_without_a_free_slot`; `size_rule_lone_halves_not_joined_at_the_same_boundary`; `size_rule_lone_counts`.
- [ ] **Step 3: S33 implemented; its tests pass.**
- [ ] **Step 4: The wire-in.** `LiqSettle.run` and `run_phase` take `LiqSettlePhase`'s body; `settle_phase.gd` is removed and its tests call `LiqSettle`. The solver's call stands.
- [ ] **Step 5: The suite after the wire-in.** Run it. Every failing test is one of two kinds and is listed by name in the report under its kind: (a) a test of a candidate that has no law left; (b) a figure pinned by replay. A failing test that is neither is a finding and stops the task.
- [ ] **Step 6: The old candidates leave.** `run_pair`, `choose`, `apply`, `PLAIN`; `settle_choice.gd`, `settle_whole.gd`; `SETTLE_PASS_CAP`; then every function under `src/liquids/twin/settle_*.gd` that no file under `src/` calls any longer, found by a search for each function's name and listed in the report with the search's result. Their tests leave with them (kind (a)), listed by file and count; the tests of what stands stay and pass unchanged. `test_liquid_settle_pack.gd` and `liquid_settle_pack.gd` leave. **The windowed runner must stay free of script errors through the window**: a windowed test or fixture that reads the pack or a removed function is brought to compile, its settle clause then comparing the device's old stage with the twin's new one and expected unequal; the headless integration runner, which loads every test script, shows it (pre-flight ruling R401). `test_static_guards.gd` passes over the new files. The probe's uses of what left (`settling_probe.gd`, `settling_measure.gd`, `tests/perf/liquids/probe_twin_solver.gd`) are brought to the new names; scripts under `diagnosis/` and `settling_spikes/` are records and are not touched.
- [ ] **Step 7: The state for the record.** The import ends clean; the unit suite fails only on kind (b), listed; no script error; no warning. Hand back with the tree uncommitted and say so.

#### The record (the controller)

- [ ] **Step 8: H9 on the working tree.** The lock absent, no other Godot process of this session. Headless, six processes, into `tests/perf/liquids/settling/logs/amendment3/h9/`: the probe's nineteen sets by `run_arm.sh h9 ...` (the width boxes a scene a process; `pockets` by name) and the 18 runner scenes, the vessel among them (about two hours). Then `--compare=h9 --against=reference`. **Expected: `GATE H9: PASS`, 0 differ, 0 missing.** Then `--gates` over `h9/`: every gate line as `spike-7/logs/controller/part4/ctl10/tables/gates_LZ.txt` and `ctl15/tables/gates_WLZ.txt` have it, but K1 and K5 of the pours, which read PASS under C31 and C32, and the width set's lines, which read PASS with 21 scenes seen: the set's twenty-first scene, `width:vessel`, is run by the probe here (about two hours) and has no reference row, the vessel's reference being the runner's line; its row is judged by the gates alone, and if it ends still and not asleep it is listed as a record under C31. A scene that differs goes back to the implementer with its two lines to be traced (first to the stage or the boundary by a run of that scene in the scratch copy with F4's check); a gate line that differs goes to the owner. No new crash report.
- [ ] **Step 9: The window's base.** The windowed runner on Vulkan, then on Metal, on the working tree; no script error on either driver; the lines that are now unequal are listed in `logs/amendment3/window/README.md` with the first difference of each. Expected kind: the settle stage's parities, the tick and boundary parities, the driver's and the 96 by 72 scenes' pins; `liquid_table_refused` and `rb_obstacle_mask_blocks_liquid` still pass.

#### Part 2 (the implementer, resumed)

- [ ] **Step 10: The pins.** Every figure of kind (b) is re-pinned by replay on the tree as it stands: run twice, and with the sleeping skip on and off, the two agreeing; none edited by hand from a log of another build. `twin_mercury_sinks` keeps its claim and its pace's counts (the derived count, not a new figure). The 96 by 72 pins of `liquid_scenarios_96.gd` are F9's.
- [ ] **Step 11: The gate.** Import; unit suite all passed, no warning; headless integration runner as at the base less the pack.
- [ ] **Step 12: The coverage rows** (S33; the rows of S7, S8, S10, S15, S17 and S18's valuing marked `replaced (amendment 3, 2026-12-26)` with their tests named as removed) and **one commit**: `feat(liquids): the settle stage is the flat law (amendment 3): a plan and an apply a phase, the lone particle divided at the boundary; the pass loop and its candidates leave; equal to the spike's end hashes over nineteen sets and eighteen runner scenes`, with the logs of `h9/` and `window/`.

---

### Task F7 (normal): The measuring's record

**Files:**
- Modify: `tests/perf/liquids/settling/REPORT.md`, `tests/perf/liquids/settling_spikes/README.md`
- Records: `tests/perf/liquids/settling/logs/amendment3/pockets100/`, `logs/amendment3/shuffled/`

- [ ] **Step 1: The runs the record still lacks** (headless, at most six processes, each under its bound): the pocket fixtures to 100 ticks (`run_arm.sh pockets100 --ticks=100 pockets`), a record and not a gate (risk 46: expected 1 of 40 stopping on the open bound B4, 2 of 40 never drawn-quiet, 23 bubbles left, as the controller's run of the spike has them); H6's four scenes with the threads reversed and shuffled (`shuffled/`: each equal to its `h9/` row).
- [ ] **Step 2: `REPORT.md`**, a dated part "Amendment 3 (2026-12-26): the flat law", every figure read from `logs/amendment3/` and none from memory: H9's line; the gate lines by set with the three times of each C31 clause; the counts at rest as records with the scenes that end still and not asleep by name (risk 49); K5's pit amounts; H4's fullest cell and its tick; the sizes' figures of the design's 10.2 with the live count and free slots under S33 beside the spike's (risk 57); S33's divisions and its refusals by the flight test (risk 56); the pockets; the known limits of amendment 3's section 11 as the spike measured them, each with the scene of `h9/` that shows it and the words "the law's, not cured in this plan". The report's earlier text stays as written.
- [ ] **Step 3: `settling_spikes/README.md`**: a line that the flat law is in the tree from F6's commit, with the commit.
- [ ] **Step 4: Commit** `docs(liquids): the settling probe's record under the flat law (amendment 3)`.

---

### Task F8 (normal): The two stages on the device, standalone; S33 on the device

**Files:**
- Create: `src/shaders/liquids/liq_settle_plan.glsl`, `src/shaders/liquids/liq_settle_apply.glsl`
- Modify: `src/shaders/liquids/liq_merge_split.glsl`, `src/shaders/liquids/liquid_settle.glslinc` (what the new stages need), `src/liquids/liquid_gpu_frame.gd` (`settle_orders`), `src/liquids/liquid_dispatch_plan.gd` (`STAGE_FILES` and the names `dispatches_of` takes for a phase's plan, its apply, a phase whole and the stage whole; `SUBSTEP_STAGES` unchanged)
- Test: `tests/integration/liquids/liquid_settle_states.gd`, `test_liquid_parity_stages.gd`, `liquid_apply_states.gd`, `test_liquid_parity_boundary.gd`, `test_liquid_parity_apply.gd`; `tests/unit/test_liquid_shaders.gd`, `test_liquid_dispatch_plan.gd`
- Records: `tests/perf/liquids/settling/logs/device/` (`windowed_<driver>_taskF8*.log`, a table in the form of `task19`'s)

**Interfaces:**
- Consumes: `spike-8/spike.diff`'s `liq_flat_plan.glsl`, `liq_flat_apply.glsl` and its change to `liq_merge_split.glsl` (the texts that equalled the spike's twin under LZ); the twin's `LiqSettle.run_phase`, `LiqSettlePlan`, `LiqSettleApply` and its tally's counts.
- Produces: the stage names `liq_settle_plan_<phase>`, `liq_settle_apply_<phase>`, `liq_settle_flat_<phase>` (the cell lists, the plan, the apply) and `liq_settle_flat` (the four phases), which F9 puts in the substep.

- [ ] **Step 1: The base** (F7's commit) and the window's list (`logs/amendment3/window/README.md`).
- [ ] **Step 2: The parity tests, red first.** The stage parity's settle states compare the device's plan and apply with the twin phase by phase and the stage whole (`liquid_settle_states.gd`: its cases, and the states `spike-8` added so that every count of decision 5 is above 0; the test prints the counts and fails on a count at 0). The boundary's parity gains a state that takes S33 and one refused by each of its five conditions, and a spawn into a sleeping pool (risk 56). Run windowed on Vulkan with the new stage names unknown: the tests fail as tests, the driver line quoted.
- [ ] **Step 3: The two stages**, from `spike-8`'s texts: the tree's names, the switches' branches fixed as LZ has them and the others deleted, one text each (no `FLAT_LOUDX`), the header's order-free paragraph and the re-read rule (R165), the include hashes, `SETTLE_CLASSES` and `SETTLE_ROUNDS` from the constants. The order buffer `settle_orders`, six words a slot, in `non_state_rows`.
- [ ] **Step 4: S33 in `liq_merge_split.glsl`**, from `spike-8`'s text.
- [ ] **Step 5: The unit tests of the texts** (`test_liquid_shaders.gd`: the two files compile-check and include hashes; `test_liquid_dispatch_plan.gd`: the new names' dispatches: 7 a phase, 28 the stage whole).
- [ ] **Step 6: The gates.** Import; unit suite; headless integration runner; then the windowed runner on Vulkan, then on Metal. **Expected: the settle states' and the boundary's and apply's parity lines equal on both drivers, 0 differing words, every count above 0; the lines still unequal are the tick parity, the driver's and the 96 by 72 scenes' and are named as F9's.** One mutant of each stage (the plan's round bound at 3; the apply's seat not taken) and of S33 (its "alone" test always true) is run through the wrapper on a scratch copy of the tree and turns its parity red.
- [ ] **Step 7: The table and the commit** `feat(liquids): the flat settle law's two stages and the lone-particle clause on the device, equal to the twin standalone on both drivers (amendment 3, section 7)`.

---

### Task F9 (normal): The device's substep takes the two stages; `liq_settle` leaves; the windowed pins; K11 on the tree

**Files:**
- Modify: `src/liquids/liquid_dispatch_plan.gd` (the substep's settle stage is `liq_settle_flat`), `src/liquids/liquid_gpu_frame.gd`, `src/liquids/liquid_gpu_solver.gd` (the table's refusal by N17 where the device's setup checks the table), `tests/integration/liquids/liquid_parity_scenes.gd`, `liquid_scenarios_96.gd`, `test_liquid_parity_tick.gd`, `test_liquid_gpu_driver.gd`, `test_liquid_scenarios_gpu.gd`, `test_liquid_table_refused.gd`, `tests/unit/test_liquid_dispatch_plan.gd`, `test_liquid_shaders.gd`
- Remove: `src/shaders/liquids/liq_settle.glsl`, the frame's `settle_work` if no stage reads it, what no stage reads of `liquid_settle.glslinc`, `tests/integration/liquids/liquid_settle_states.gd`'s cases of the old form
- Records: `tests/perf/liquids/settling/logs/device/` (`taskF9.md`, the windowed logs, the timing logs)

- [ ] **Step 1: The base** (F8's commit).
- [ ] **Step 2: The substep.** `SUBSTEP_STAGES` and the fixture's `twin_stages()` agree again; the settle stage's dispatches are 28; the unit tests of the dispatch plan say so, red first.
- [ ] **Step 3: `liq_settle.glsl` leaves** with what only it read; `grep -rn "liq_settle\b\|settle_work" src tests/unit tests/integration` prints nothing but the new names and dated comments.
- [ ] **Step 4: N17 on the device**: a table of 25 distinct classes is refused at setup with the twin's fault line; `liquid_table_refused` gains the case.
- [ ] **Step 5: The 96 by 72 pins**, from the twin by replay (`tests/perf/liquids/scenarios_96_twin.gd`), twice and with the skip on and off. (The twin's own course on these scenes is held by H9 at F6; the pins' ticks are the fixture's and are not the reference's run lengths.)
- [ ] **Step 6: The gates.** Import; unit suite; headless integration runner; the windowed runner on Vulkan, then Metal. **Expected: 11 run, 11 passed on both drivers, no script error, each driver line quoted.**
- [ ] **Step 7: K11 on the tree**, on both drivers, under the lock, on a quiet machine: the stage (a timing of the four settle phases' plan and apply dispatches on `poured` at tick 57 as the device reaches it, three takes, the middle one; the tool is spike 6's `t1_settle.gd` brought to the tree's names as `tests/perf/liquids/device_stall/` holds its tools) **at most 3.0 ms**; the call (the tree's submissions probe on `poured`, `wash`, `fill`) **no call at 100 ms or more**. The mean and longest call of each and the longest whole tick with its boundary are recorded beside Task 20b's and spike 6's.
- [ ] **Step 8: `taskF9.md`** (the windowed table, the timing table, the driver lines) and the commit `feat(liquids): the device's substep runs the flat settle law; liq_settle leaves; 11 of 11 windowed on both drivers; K11 met (amendment 3)`.

---

### Task F10 (normal): The documents

**Files:**
- Modify: `docs/superpowers/specs/2026-11-23-liquid-settling-design.md`, `docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md`, `docs/superpowers/specs/2026-12-26-liquid-settling-amendment-3-design.md` (its status line: as built, with the rulings that amended it), `tests/COVERAGE.md`, `CLAUDE.md` (only if a command changed), the comments in `src/` and `tests/` that name the pass loop, `SETTLE_PASS_CAP` or a removed candidate

- [ ] **Step 1: The design's amendments**, each a dated paragraph in the document's own manner ("Amended 2026-12-26 (amendment 3, ...)"), nothing above it rewritten: the list of amendment 3's section 10, first bullet, text by text. Where the list turns on an outcome (a ruling from R393, a figure of F6's or F9's record), the outcome as recorded is written.
- [ ] **Step 2: Amendment 1**: C22 absorbed by C31, one dated sentence. Amendment 2: nothing.
- [ ] **Step 3: The comments.** `grep -rn -i "pass loop\|SETTLE_PASS_CAP\|settle_choice\|settle_whole\|LiqSettleChoice\|LiqSettleWhole" src tests/unit tests/integration tests/perf/liquids/settling/*.gd` prints nothing but dated notes. A stage file touched here changes in comments alone, shown by its comment-stripped text byte-equal, so no window is owed.
- [ ] **Step 4: `tests/COVERAGE.md`**: the rows of H9 and K11 as `probe (settling)` rows naming the record's run; the header's count.
- [ ] **Step 5: The gate** (import, unit suite, headless integration runner) and the commit `docs(liquids): the settling design amended by amendment 3 as built`.

---

## What this plan changes in the settling plan's Tasks 21 and 22

- **Task 21, Step 1** takes amendment 3's section 10, the bullet "Liquids", with the settling design's own section 11: where both speak of one section of the liquids design (6.1's stage 14b, 6.4's promise of rest, 5's size rule, 8's P3, 9's T7), one dated amendment says what the tree does after this plan. Its Step 2's list of comments is read again at its base. Its Step 3's manual checklist gains the known limits as things the owner may look at (a deep pool after a pour, the trail under the stream, a drop on a ledge).
- **Task 22, Step 1** gains rows for S26 to S33, N16 to N18, the constants of amendment 3's 6.1, C31 to C33 and the Review Focus tests of this plan; its Step 2 marks the replaced laws' rows as F6 left them and checks that no row names a removed test.
- The settling plan's final review then covers this plan's commits with the rest.

## Acceptance, by task

| task | what must be shown |
| --- | --- |
| F1 | 0 differing words on both drivers with every cure's count above 0; five mutants red; K11's two figures, met |
| F2 to F4 | each law's tests seen to fail and then pass; the unit suite green with no warning; F4: 0 differing calls against the spike's code in every job, every count above 0, every job's end line the reference's |
| F5 | no file under `src/` changed; the tree's probe equal to the spike's on the tree's law in six fields; the two stillness times of the two pours |
| F6 | `GATE H9: PASS` over the reference's 200 rows and 18 runner scenes; the gate lines as expected; one green commit; the window's list |
| F7 | every figure of the report traced to a log under `logs/amendment3/` |
| F8 | the settle states', boundary's and apply's parities equal on both drivers, counts above 0, three mutants red |
| F9 | 11 of 11 windowed on both drivers; K11 met on the tree |
| F10 | the greps of its Step 3 empty; both headless gates green |

## After F10 (the controller)

The settling plan's Tasks 21 and 22 as changed above; its final whole-branch review (Fable high) with the Minors collected since Task 1; then the liquids plan resumes (23b, 22c, the performance decision, Task 24, its final review, the merge held for the owner). The scratch worktrees (`a3dev`, `chk7` to `chk11`, `spike5`) are removed with `git worktree remove` once F9 is committed and their records are in the repo.

## Self-review notes (kept for the executor)

- **Spec coverage.** S26: F2, F4. S27, S28: F3. S29 to S31: F4. S32: F2. S33: F6 (twin), F8 (device). N16, N17: F4, F9. N18: F2. C30: F6, F9. C31 to C33, C38: F5. C34 (H9): F5, F6. C35 (K11): F1, F9. C36, C37: F2, F8. C39: F7. C40: F10 (the design's C6 amended) and F6's `size_rule_lone_divides`. Section 7: F8, F9. Section 8.5: F2 to F4, F6. Section 8.6: F6, F9. Section 10: F7, F10, Tasks 21 and 22. Risks 44 to 57: recorded in F7 from F6's logs; 52 is F1; 53 is F4's Step 6 and H9; 55 and 56 have their tests.
- **The one thing a task may not do** is decide that a difference from the spike is acceptable. Every such difference is the controller's, and a difference on anything drawn is the owner's.
- **Where a task's files are named by what they hold** (the gates' unit tests, the boundary's counters, the device's table check), the dispatch names the file after reading it at the task's base.
