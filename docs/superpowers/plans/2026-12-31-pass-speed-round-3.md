# Pass Speed, Round 3 (W6 to W10, F10 to F12) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Status:** written 2026-12-31 by the round's planner on the controller's decisions D1 to D13 (below), on the owner's word of the same day ("start all three in parallel now"). Read by the controller on 2026-12-31 and taken as it stands (the controller's rulings on it are in the plan's ledger, PS3-R1 up); nothing of it is built. The branch is merged only after the playtest of 2027-01-03, on the owner's word.

**Goal:** Make the cell world's tick pass by work that changes nothing, in five places, and write three of its walks as the same statements with fewer calls, so that a resting tick costs at most 35 percent, a moving tick at most 92 percent and an awake sand block's tick at most 83 percent of what each costs at `0a534e6`, with every result identical.

**Architecture:** Five rules (W6 to W10), each a switch that is on by default, a count of its last run, tests of its own and a scene of the soak, as the design's section 5 asks of W1 to W4; two of them (W9, W10) read the sleeper's marks across one tick behind a guard. Three forms (F10 to F12), each written once in `src/cells` with no switch and held to round 2's references by a differential test with one mutation check a law copy, a count, the soak's reference tick and gate E4's hashes, as the design's section 15 asks of F1 to F9. No law changes, no substance's data changes, nothing a rule or a form adds is state.

**Tech Stack:** Godot 4.8, GDScript, integer fixed-point (`src/cells`); the unit runner `tests/unit/run_unit_tests.gd` through `tests/godot_safe.sh`; the probes under `tests/perf/`.

**Spec:** `docs/superpowers/specs/2026-12-28-pass-speed-design.md` ("the design"): section 5 (what a rule carries), section 9 (the rule of admission), section 15 (what a form carries) and **section 16**, this round's admission, appended with this plan: each task names the part of section 16 that is its invariant. The measurements are spike 3's: `tests/perf/passes/spike-3/report.md`, `README.md` and `diffs/`. The controller's decisions for the round are D1 to D13; this plan's own are R3-L1 to R3-L14; its ledger's rulings are numbered PS3-R1 up; the rulings of rounds 1 and 2 stand (PS-R4, PS-R7, PS-R10, PS-R12, PS-R14).

## Where this plan fits

Worktree `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3`, branch `feature/pass-speed-round-3`, head `0a534e6` (where `experiment/blocky-grid` also stands): "the round's start". The unit total there is 1154; another branch will change the total before the merge, so **each task states its total as the total before the task plus k**, with the tests it adds named. Each task works on the head the task before left. Order (D6): the rules that copy nothing and lean on nothing new (Tasks 1 and 2), the two that read the marks (Tasks 3 and 4), the two forms that copy little (Tasks 5 and 6), the round's one large copy (Task 7), the equality gates and the timing gates' scripts (Task 8), then the controller's timing runs, the coverage audit (Task 9), the documents (Task 10), the whole-branch review. The plan's workspace is `.superpowers/sdd/2026-12-31-pass-speed-round-3/` inside the worktree (git-ignored: ledger `progress.md`, `reports/task-N.md`, `logs/task-N/`). The scratch folder is `/private/tmp/claude-501/s/920716249564/scratchpad/round-3/` (the dispatch confirms the path).

## Global Constraints

- **Stopping processes (the owner's rule, word for word):**

  > Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop.
  >
  > - Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). On macOS an option after the pattern of `pkill`/`pgrep` is read as a second pattern: `pkill -f name -n` once ended every other terminal tab and browser tab here (2026-12-15).
  > - Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit.
  > - Put this rule in every subagent's brief. When a subagent says it stopped something, check what its command could match before calling it harmless.
  > - The hook `~/.claude/hooks/signal-guard.py` enforces this for shell commands. When it refuses a command, do not rephrase the command to get it through: ask me.

  This rule goes into every dispatch of this plan. Other Godot processes on this machine belong to other sessions and other projects: never signal them and never change their priority. An implementer whose command the hook or the permission system refuses does not rephrase it and does not reach the same end another way: the implementer reports it to the controller, who asks the owner. The hook also refuses a command that runs or reads a script file the same command wrote or unpacked: a script is written (or a tree unpacked) by one command and run by a later one. Text that holds signal-sending command words (a brief, a report, this plan, a gate script) is written with the file tool, never through a shell command; the gate scripts hold no such word and stop a run by `timeout` alone.
- **A Godot run must never abort the engine.** Every run under `-d` goes through `tests/godot_safe.sh`, runs expected to fail included (a failing-first run, a mutation check). A run the wrapper calls INVALID or STOPPED is not a green run, whatever its totals say. Never set `GODOT_SAFE` by hand; `GODOT_SAFE_TIMEOUT` and `GODOT_SAFE_MAX_ERRORS` may be set. A new script entry point under `tests/` or `tools/` carries the entry guard (`tests/unit/test_entry_guard.gd` holds that); this plan adds none (R3-L11).
- **The work happens in the worktree `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3` and nowhere else.** Nothing is read-written, staged or run in the main checkout outside this worktree, nor in the owner's worktree `/Users/zholobov/src/gd-alchemy-proto-manual`. Scratch trees live under the scratch folder. One Godot run at a time in this plan; other sessions run Godot on this machine, so every timing a task takes is indicative and is written with `uptime` beside it (D7).
- **Every result unchanged (D2).** No law changes, no golden, no pinned figure and no `.tres` changes. No existing test is edited, except the edits R3-L9 lists, each named in its task; none of them weakens an assertion and none deletes a test. A reference under `tests/unit/` is not edited at all.
- **Files this plan never touches:** `project.godot` (never staged), `CLAUDE.md` (D11: Task 10 writes the wording the round makes necessary into the plan's record for the owner), `src/liquids/**`, `src/shaders/**`, `data/**`, `tests/perf/passes/paint_probe.gd`, `tests/perf/gas_probe.gd`, `tests/perf/liquids/bridge_probe.gd`, `tests/perf/liquids/idle_probe.gd` (the same probe text runs on the round's start and on its head). No stage text changes, so no windowed run is owed. A task that finds it must change one of these stops and reports.
- **Not in this round (D1, D10; section 16.8):** L1, A3b, W9's two further steps, anything spike 3 counted and did not build, per-cell marks for the powder pass (another spike is examining them), anything that changes a result or puts a new duty on writers of the world. A task that finds its rule or form cannot be written without one of these stops and reports.
- **Git.** Work on `feature/pass-speed-round-3` in the worktree. Stage by path, never `git add -A` or `git add .`. Never `project.godot`. Never push. A new `.gd` file is committed with the `.gd.uid` the import writes for it. Each commit message ends with `Co-Authored-By: <your model's name> <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV`.
- **Code.** GDScript only; integer arithmetic only in `src/cells` (no `float(`, which `tests/unit/test_static_guards.gd` enforces); never `@warning_ignore`; no new warning (a warning is a failure: a local that shadows a member is renamed). Nothing a rule or a form adds is hashed or saved. A rule's switch is a member that is `true` when its object is made; a form has no switch. A comment in `src` says what its statements are, which rule or law they belong to (W6 to W10, F10 to F12) and what they lean on; it never names a spike or a candidate's id (P8, G2 and the like stay in the record). A timed double under `tests/perf/liquids/` is brought in step in the task that changes what it repeats, by calling the pass's own method, never by repeating a rule's text; every probe's printed lines keep their form.
- **The spike's diffs are models, not patches.** Each `tests/perf/passes/spike-3/diffs/c_<id>.diff` also carries its siblings' code behind switches set to false and switches a form must not have; a task takes only its own candidate's statements, re-derived on the head's file, and its section says what must differ.
- **Tests.** The suites' form: `static func _test_x() -> Dictionary` returning `H.result(name, ok, msg)`. **The unit runner's rule: every `_test_...` function is called by name in its suite's `run_tests()`; a helper that is not a test is not named `_test_...`.** This plan gives result names (`powder_substeps_count`); the function's name follows its suite's habit. Every expected value is an integer derived in the test's comment from the scene and the laws' chains, never copied from a run; every assertion is an exact equality (a soak sum is read only as 0 or above 0); each test's comment ends with its `Break:` line. A value this plan pins without a full trace (the Self-review lists them) is derived by its implementer, and a derivation that gives another number is reported before the test is written to it (PS-R10).
- **A rule counts as held only by something that fails when the rule is broken, and each such claim names a logged run.** Every mutation check is run through the wrapper and its log kept; the task's report names the mutation, the test that failed and the log. A differential test that passes before the change is accepted only with its mutation checks run and logged (PS-R4, PS-R7). A mutation a test does not see means its scene does not reach the branch: the scene is widened until it does; a mutation is never dropped, except where the report proves that no state can show it, and the reviewer checks that proof.
- **Mutations are made in a scratch copy, never in the worktree, and never staged.** Once a task: the folder made, then `git archive HEAD | tar -x -C /private/tmp/claude-501/s/920716249564/scratchpad/round-3/tree-N` in one command, then `timeout 1800 godot --headless --import --path <that tree> < /dev/null` in the next. For each mutation: the task's changed files are copied in from the worktree by path, the mutation is made there with the file tool, the one suite is run from inside the scratch tree through its wrapper, the log is copied to `<workspace>/logs/task-N/mut-<n>-<name>.log`, and the mutated file is copied in again from the worktree. Behind the last one `diff -r` of `src` and of `tests/unit` between the worktree and the scratch tree prints nothing, and `git status --short` in the worktree shows the task's own files alone.
- **Runs.** From the worktree's root, every run with a time limit:
  - import, after adding a script: `timeout 1800 godot --headless --import --path . < /dev/null`
  - the unit suite (the only run of record): `GODOT_SAFE_TIMEOUT=3000 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null`, green when it prints `Total: N  Passed: N  Failed: 0`, no `WARNING` line, and the wrapper's last line is `godot_safe: no script error (Godot's exit status 0).`
  - one suite (failing-first and mutation runs only; it prints `PARTIAL RUN` and is never a run of record): the same with `-- --suite=<file name>` before `< /dev/null` and `GODOT_SAFE_TIMEOUT=900`
  - the hash check (no `-d`), in every task that changes a file under `src`: `timeout 900 godot --path . --headless --script tests/perf/liquids/bridge_probe.gd -- --parts < /dev/null > <log 1>` and `timeout 900 godot --path . --headless --script tests/perf/liquids/idle_probe.gd -- --parts < /dev/null > <log 2>`, one at a time; green when `grep -h "hash after the last tick" <log 1> <log 2> | grep -o "tick -\?[0-9]*"` gives 16 lines equal to `tests/perf/passes/spike-1/hashes/h_base.txt` line for line (`diff` prints nothing)
  - Every commit of code is preceded by a green run of the whole suite. A task whose run of record takes above 9 minutes reports it before committing.
  - Milliseconds are never taken from one take: only ratios of takes made in turn, with `uptime` written beside each. The shell is zsh: quote every glob (`--include='*.gd'`); `sed` is BSD's; `grep` is ugrep (no `\b` in `-E`).
- **Records.** Every report, log and result is saved unasked: a task's report and logs go to the plan's workspace, and the controller moves them to `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/` before the workspace is deleted.
- **Wording.** In every document, comment and report: "the owner", never a pronoun.
- **Seats (D12).** Controller and the final whole-branch review: Fable, high effort. Implementers: Opus, high effort, except Task 4 and Task 7: Fable, high effort (each task's head names its seat). One reviewer a task: Opus, high effort. Scoped re-checks and text-only rounds: Sonnet. Never the highest effort setting. An implementer dispatches no subagents.

## Review Focus

Failure modes this round invites and no task's tests would otherwise exercise, most likely first. Each has its test in the task that owns the code.

1. **"One tick ago" that is not** (W9, W10). The guard's record is of this pass, this world, this sleeper and the tick before; a `begin_tick` with no run of the pass behind it, a tick in which the gas pass returned before its snapshot, another sleeper whose count of ticks happens to fit, a list of boundary cells grown in place, a world loaded mid-run: each makes the record say nothing. Expected: the pass works as with the rule off. Tasks 3 and 4: `heat_relax_by_marks_guard`, `gas_snap_by_marks_guard`, the counts' sequences; `soak_loaded_mid_run` unedited. As built (PS3-R10): W10's guard is a chain of looks in which the gas pass's early return with no chunk active is itself a look that keeps the chain, so such a tick no longer makes the record say nothing, and the run behind it has the rule on; and for W10 a load starts a new chain on a whole refresh, so the rule may be on from the new pass's first snapshot.
2. **A stale word that no hash shows** (W10). The state hash does not hold the gas field. Expected: the field's seven arrays equal a fresh refresh's wherever the rule passed a chunk by. Task 4 compares the arrays (`PassSpeedHelpers.fields_differ`), never the hash alone; the soak compares them after every tick.
3. **A count that keeps its name and loses its meaning** (F10). Spike 3's first form of H1 kept every hash and moved `conductivities_formed`; its kept form kept the figure with a stamp array of its own. Expected: `conductivities_formed` counts the conductivities formed, `clamped_pairs` the pairs put out, and the test of "formed once a cycle" still reads the array the walk writes. Task 5.
4. **A timed double that repeats a `run` and not its rule** (W6, W7, W10). `TimedPowderPass.run` repeats `PowderPass.run` statement for statement; in the spike the two powder rules showed in the plain runs alone. Expected: the double calls the pass's method and counts what the pass counts. Task 1: `powder_substeps_count`'s double witness and `soak_timed_doubles_in_step`; Task 4: the double's `refreshed` figure.
5. **A comparison made empty** (PS-R12). An off run whose rule is on, or a count read on a run that returned early. Expected: `run_pair` stops on an off run whose `substeps_walked`, `quiet_begin` or `snap_passed` says the rule ran, and each soak scene named asserts its count above 0. Tasks 1 to 4.
6. **A scratch array or a record read before something sized or wrote it** (W6's return leaves the scratch unsized; spike 3's A3b met 221 script errors this way). Expected: a pass handed a second world of another size, first at rest and then awake, gives what a fresh pass gives. Task 1: `powder_head_return_exact`'s `second_world`; Task 7: `powder_second_world_resizes` unedited.
7. **A state the law functions answer and no tick makes** (F12): a body-owned slot with a solvent word, a wall that holds a portion, a slot of amount 0, a carrier of amount 0 before a division, masses whose floors differ a slot from their sum. Expected: `_speed_walk` gives `_speed_factor`'s value in every one. Task 7's bench.

## The controller's decisions for this round (D1 to D13)

- **D1 Built:** P8, S1, H2, P6, A3, G2, H1, P9. **Left out:** L1 and A3b; section 16.8 names them with the spike's figures.
- **D2 Every result identical:** the sixteen state hashes of the bridge and idle probes equal the base's; the gas probe's and the sand block's lines equal with the timings out; the unit suite passes with no warning. No `.tres` changes. No law changes.
- **D3 Each candidate carries the discipline of its kind:** forms as section 15, rules as section 5.
- **D4 H2 and G2 widen what a write without its mark breaks:** each gets a test that fails when a writer does not mark; section 16.7 says what a writer owes.
- **D5 P6 is the round's one large copy:** each copy has its marker and its own mutation check; its implementer is the proof-heavy seat.
- **D6 Order:** P8, S1, P9; then H2 and G2; then H1 and A3; then P6; then the correctness gates; then the coverage audit; then the documents.
- **D7 Gates:** correctness gates are run by a task's implementer; timing runs of record are the controller's alone, on a quiet machine after the tasks. The plan defines the timing gates and leaves their running to the controller.
- **D8 Totals:** "the total before the task plus k", k exact, the tests named.
- **D9 The sand block's probe:** decided in R3-L11.
- **D10 Not in this plan:** per-cell marks for the powder pass; section 16.9 leaves the powder pass described for them.
- **D11 `CLAUDE.md` is not edited by any task;** the last task writes the wording into the plan's record.
- **D12 Seats,** as the Global Constraints give them.
- **D13 Standing rules,** as the Global Constraints give them.

## What the controller's decisions left to the plan, decided here

- **R3-L1 Names.** W6 = P8, W7 = P9, W8 = S1, W9 = H2, W10 = G2; F10 = H1, F11 = A3, F12 = P6. Code, tests and `tests/COVERAGE.md` use the design's names; the record gives the spike's ids beside them.
- **R3-L2 A rule's members.**

  | Rule | Switch (`true` when made) | Count of the last run | Where the test stands |
  |---|---|---|---|
  | W6 | `PowderPass.head_return` | `PowderPass.substeps_begun` (0 on a head return, else `FALL_SUBSTEPS`) | `PowderPass._returns_at_head` |
  | W7 | `PowderPass.skip_unheld` | `PowderPass.substeps_walked` (the substeps whose walks were made) | `PowderPass._begin_substep` |
  | W8 | `ChunkSleep.quiet_fill` | `ChunkSleep.quiet_begin` (1 when the last `begin_tick` filled, else 0) | `ChunkSleep.begin_tick` |
  | W9 | `HeatPass.relax_by_marks` | `HeatPass.relaxed_cells` (the boundary cells the last relaxation did not pass by) | `HeatPass._relax` |
  | W10 | `GasPass.snap_by_marks` | `GasPass.snap_passed` (the cells of the chunks the last snapshot passed by; set to 0 at `_snapshot`'s head, so a run that returns before its snapshot leaves the last figure, as `passed_segments` does) | `GasPass._snapshot` |

- **R3-L3 A form's members.** No switch. Counts only the form's own text increments, 0 on a reference: `HeatPass.clamped_pairs` (F10), `GasAdvection.rise_origins` (F11), `PowderPass.speed_walks` (F12). Each is counted in a local and added once a walk, is reset where its pass resets its other counts, and enters `PassSpeedHelpers.fast_counts`.
- **R3-L4 No new reference class.** `ReferenceHeatPass`, `ReferenceGasAdvection` and `ReferencePowderPass` stand unedited and serve F10 to F12: each still calls the law functions where the form writes them in (section 16.4). `PowderPass._speed_factor` stays in `src` (the rest rule calls it) and is what `_speed_walk` is compared with. `GasAdvection._feeding_slot` stays in `src` with no caller there (section 16.6).
- **R3-L5 F10's counts.** `conductivities_formed` keeps its meaning and reads less; `clamped_pairs` is new; the spike's stamp array for the count is not built (section 16.6, Review Focus 3).
- **R3-L6 The harness.** `tests/unit/pass_speed_helpers.gd` gains `const PASSED_KEYS: PackedStringArray` (`"w1"` to `"w4"` at Task 1's start; each rule task appends its key) and `static func no_passed() -> Dictionary` (every key of `PASSED_KEYS` at 0); `run_pair` makes `passed` by it, and the soak's three literals of the four keys (`_add_passed`'s list, `soak_sleeps_and_wakes`' `r2` and `sum`) read them. `set_rules` writes every switch of R3-L2; `set_references` carries the pass's own new switches to the reference it makes. What `run_pair` adds a tick, and where it stops:

  | Key | Added | On which ticks | The run stops when |
  |---|---|---|---|
  | `w6` | `off.powder.substeps_begun - on.powder.substeps_begun` | every tick | (none: an off run with the rule on gives 0, and the scene's assertion fails) |
  | `w7` | `on.powder.substeps_begun - on.powder.substeps_walked` | ticks in which the on run's world hash changed | `off.powder.substeps_walked != off.powder.substeps_begun` |
  | `w8` | `on.sleep.quiet_begin` | every tick | `off.sleep.quiet_begin != 0` |
  | `w9` | `off.heat.relaxed_cells - on.heat.relaxed_cells` | every tick | (none, as `w6`) |
  | `w10` | `on.gas.snap_passed` | ticks in which the hash changed and `on.sleep.active_count() > 0` (the tick's gas pass made its snapshot) | `off.gas.snap_passed != 0` |

  A stop's text is `the off run's <member> is <n>, not <m>`, as the two that stand. W6, W8 and W9 act where nothing changes, so their keys are added on every tick; `run_pair`'s comment says so for each key.
- **R3-L7 The soak scenes.** `soak_sleeps_and_wakes` asserts `w6`, `w8` and `w9` above 0 over its two parts (the tick at which each part falls asleep is a tick with no chunk marked); `soak_pool_moving` and `soak_layered_pool_moving` assert `w7` and `w10` above 0. `soak_puff_and_sinking_front` asserts `fast["rise_origins"]` above 0; `_walked` also reads `fast["speed_walks"]` above 0; `soak_reference_tick_is_the_references` reads `clamped_pairs`. If a named scene reads 0 for its key, the implementer finds why before choosing another scene, and reports it.
- **R3-L8 Markers.** Every place F10 to F12 repeat a law function's statements carries `# In place: <Class>.<function>` (or words for a text that has no function in `src`) on the line above, and `IN_PLACE_COPIES` in `tests/unit/test_static_guards.gd` gains the lines as built, under a comment head a form, in the file's order; `guard_in_place_copies_listed` and `guard_in_place_no_near_miss` then pass. The rules W6 to W10 repeat no law and carry no marker.
- **R3-L9 Existing tests this plan edits** (none weakened, none deleted): `soak_reference_tick_is_the_references` (reads `clamped_pairs` above 0 where it read `conductivities_formed`, and its stop text names it: Task 5); `soak_timed_doubles_in_step` (compares the new counts as well: Tasks 1, 3, 4, 5, 6, 7); the soak scenes of R3-L7 (assert their new keys as well); `advection_walks_are_the_reference_walks` (witnesses added: Task 6); `guard_in_place_copies_listed`'s list (Tasks 5, 6, 7). Any other existing test that fails is a finding: the task stops and reports.
- **R3-L10 What W9 and W10 owe D4.** Each has (a) a test that makes a write by hand with its mark, spent by `begin_tick` or made since, and compares with the rule off; (b) in the same test, the same write without its mark, asserted to differ in exactly the cell written, so the scene is known to reach a cell the rule passes by; (c) a pair test that differs in the one switch alone, on a scene in which a real writer (the heat pass's `_apply`) writes cells of a chunk the rule would pass by; and (d) the mutation `HeatPass._apply` without its `sleep.mark_cell(cell)`, under which (c) fails.
- **R3-L11 No sand block probe enters the repository (D9).** `tests/perf/passes/paint_probe.gd` is run unchanged on the start and on the head: it lays the sand block record's two scenes by the tick's own paint road, it stands in both trees with its entry guard and its Key Commands line, and its 166 ticks after the stroke's paint are ticks of the same awake block the spike timed for 1 553 (64 chunks active, 476 cells of powder in every one). The resting phase is the bridge probe's `rest` and the idle probe's unmarked row. A new probe would need a new entry point, a guard entry and a `CLAUDE.md` line, for a figure the paint probe already prints.
- **R3-L12 The timing gates** are section 16.10's table; "The timing gates" below says how a figure is taken. Task 8 writes and tries their scripts; the runs of record are the controller's.
- **R3-L13 Seats.** Task 7 (F12): Fable, high effort (D5). Task 4 (W10): Fable, high effort, because W4, the one earlier rule that reads the marks, was corrected twice during its build, W10 reads the same marks across two ticks, and the state hash does not hold what it could spoil. Every other task: Opus, high effort.
- **R3-L14 Proportion.** The plan holds the decisions an implementer cannot make alone, not the code: a walk's body is the spike's diff, re-derived on the head's file.

## The steps of a rule task (Tasks 1 to 4)

Each rule task runs these steps in this order; its own section gives the particulars. One action a step, each with the result that shows it done.

- [ ] **R1: Declare.** Add the task's switch, count and method heads to `src` with bodies that keep today's walk (the switch is read by nothing yet, the count is written where its section says, a new method returns the value that passes nothing by), and the harness's changes of its section. Import. Result: the import prints no error; the one-suite run of each suite the task touches is green.
- [ ] **R2: Write the tests** of the task's section, each expected value derived in its comment, each listed in its suite's `run_tests()`.
- [ ] **R3: The failing-first run.** Run each touched suite alone through the wrapper. Result: the tests the section names as failing first print `[FAIL]`, every other test of the suite passes, the wrapper's last line says no script error; logs at `<workspace>/logs/task-N/failing-first-<suite>.log`.
- [ ] **R4: Write the rule,** with the spike's diff as its model and the differences its section names. The comment above the rule's test says why nothing moves (section 16.5's words in short) and what it leans on.
- [ ] **R5: The touched suites, one at a time.** Result: each green.
- [ ] **R6: The timed double and the soak,** as the section says. Result: `test_pass_speed_soak` alone is green.
- [ ] **R7: The whole suite and the hash check.** Result: `Total: N  Passed: N  Failed: 0` with N the total before the task plus the section's k, no `WARNING`, no script error; the 16 hash lines equal.
- [ ] **R8: The mutations** of the section, each in the scratch tree as the Global Constraints say. Result: each named test prints `[FAIL]` under its mutation and the wrapper's last line says no script error (a mutation that makes a script error is not a check: it is made again as one that does not); the scratch tree equals the worktree behind the last.
- [ ] **R9: Commit** the task's files by path with the message its section gives, and write `<workspace>/reports/task-N.md`: what was built, each mutation with the test that failed and its log, the suite's total and time, the hash check's result, anything found.

## The steps of a form task (Tasks 5 to 7)

- [ ] **S1: Declare the count** (a member that stays 0) and add it to `fast_counts` and to the timed double's reset if its pass's `run` is repeated there. Import. Result: no error.
- [ ] **S2: Write the tests** of the task's section: the differential (product against reference or law, witnesses as an exact list of ones) and the count.
- [ ] **S3: The failing-first run.** Result: the count test prints `[FAIL]`; the differential passes, the two being one text still: not yet a holder (PS-R4).
- [ ] **S4: Write the form,** each law copy under its marker, and add the marker lines to `IN_PLACE_COPIES` as built. Result: `test_static_guards` alone is green.
- [ ] **S5: The touched suites, one at a time,** and the soak's edits of the section. Result: each green.
- [ ] **S6: The whole suite and the hash check.** Result as R7.
- [ ] **S7: The mutations:** one for each marked copy and for each branch of it the section lists, each failing the differential; one for the count; one seen by the soak's reference tick. Result as R8.
- [ ] **S8: Commit and report** as R9; the report holds a table: marker, mutation, the test that failed, the log.

---

### Task 1: W6 and W7, the powder pass's run; the harness's keys

**Seat:** Opus, high effort. **Invariants:** section 16.5, W6 and W7. **Model:** `tests/perf/passes/spike-3/diffs/c_P8.diff` and `c_P9.diff` (their lines in `run` alone; `_speed_walk` and the `speed_walk` switch in those files are Task 7's and are not taken). The two rules share one task and one commit because both change `PowderPass.run`, the one timed double that repeats it and the same harness, and the count test reads both.

**Files:**
- Modify: `src/cells/powder_pass.gd` (`run`; four members; two methods)
- Modify: `tests/perf/liquids/timed_powder_pass.gd` (`run`)
- Modify: `tests/unit/pass_speed_helpers.gd` (`PASSED_KEYS`, `no_passed`, `set_rules`, `set_references`, `run_pair`)
- Modify: `tests/unit/test_powder_pass.gd` (three tests)
- Modify: `tests/unit/test_pass_speed_soak.gd` (R3-L6's literals; R3-L7's assertions; `soak_timed_doubles_in_step`)

**Interfaces:**
- Consumes: `ChunkSleep.active`, `PowderPass._find_holders(world: CellWorld, sleep: ChunkSleep) -> void`, `PowderPass._holds`, `PowderPass._fed`, `CellWorld.sort_spawn_requests()`.
- Produces: `PowderPass.head_return: bool`, `PowderPass.skip_unheld: bool`, `PowderPass.substeps_begun: int`, `PowderPass.substeps_walked: int` (both set to 0 at `run`'s head with the other counts, before the head return); `func _returns_at_head(sleep: ChunkSleep) -> bool` (true when `head_return` is on and no chunk is active); `func _begin_substep(world: CellWorld, sleep: ChunkSleep) -> bool` (clears the fed flags, searches the holders, counts `substeps_begun`; returns false, the walks to be passed by, when `skip_unheld` is on and no flag of `_holds` is 1; else counts `substeps_walked` and returns true). `PassSpeedHelpers.PASSED_KEYS`, `PassSpeedHelpers.no_passed()`, keys `w6`, `w7` (R3-L6).

**What must differ from the spike:** the two tests stand in the two methods, so that `TimedPowderPass.run` calls them where `PowderPass.run` does; on a head return `run` sorts the requests and returns, and the double does the same and notes every span it notes on any other run (0 for each timed one, its census as before), so a probe's lines keep their form and their counts of ticks; the counts are new; the scratch is not sized on a head return.

**Tests** (suite `test_powder_pass`; k = 3; all three fail first):

1. `powder_substeps_count`. World 24 by 16 of air (three chunks by two). Seven runs, each of a new `PowderPass` and, beside it on a copy of the world, of a new `TimedPowderPass` with the same switches, `tick_index` 0; reads `[substeps_begun, substeps_walked]`: (1) every chunk active, switches as made: `[3, 0]`; (2) the same with `skip_unheld` false: `[3, 3]`; (3) the same with `pass_by_empty` false: `[3, 3]` (every flag is 1); (4) one portion of sand in (0, 15), every chunk active: `[3, 3]`; (5) air, no chunk active (asserted: `active_count()` 0): `[0, 0]`; (6) the same with `head_return` false: `[3, 0]`; (7) the same with both false: `[3, 3]`. Asserts the seven pairs, the double's pairs equal to them, and the two worlds' hashes equal behind each run. Break: `_begin_substep` always true: run 1 reads `[3, 3]`.
2. `powder_head_return_exact`. Witnesses, a list of ones: `equal` (a blob of sand on 24 by 16, one pass with the switches as made and one with `head_return` false, each on its own world and sleeper, `begin_tick` and `run` a tick until `active_count()` is 0, five ticks more, a portion painted with its mark on both, on until asleep again, at most 300 ticks in all: the worlds' hashes, the sleepers' flags (`PassSpeedHelpers.sleepers_differ`) and the requests equal behind every tick); `slept` (the five ticks were reached); `returned` (in each of the five the first reads `substeps_begun` 0 and the second 3); `woke` (the tick behind the paint reads 3 in both); `sorted` (two spawn requests laid out of their canonical order on a world with no chunk active: behind `run` the list equals the list `sort_spawn_requests` leaves on a copy); `second_world` (a pass that ran on the 24 by 16 world is handed a 40 by 24 world, first with no chunk active, then awake with a portion of sand: the world and the counts are what a new pass gives). Break: the head return without `world.sort_spawn_requests()`: `sorted` is 0.
3. `powder_skip_unheld_exact`. Witnesses: `stale_carry` (the scene of `powder_stale_carry_in_empty_chunk_cleared`, a pass as made beside one with `skip_unheld` false: equal worlds and carries, the carry 0, the first reads `[3, 1]`); `painted_between` (a run on air, awake, reads `[3, 0]`; sand is painted with its mark, `begin_tick`, a second run reads `[3, 3]` and leaves the world the other pass leaves); `pour_equal` (the blob's pour for 40 ticks, the two equal behind every tick); `flags_off` (`pass_by_empty` false, `skip_unheld` true, air: `[3, 3]`). Break: the skip tested before the search for holders: `painted_between` is 0 (the second run reads the first run's flags and walks nothing).

**Soak:** R3-L6 for `w6` and `w7`; `soak_sleeps_and_wakes` asserts `w6` above 0; the two moving pools assert `w7` above 0; `soak_timed_doubles_in_step` compares `powder.substeps_begun` and `powder.substeps_walked` as well.

**Mutations (R8):**

| n | Mutation | Must fail |
|---|---|---|
| 1 | `_returns_at_head` returns `head_return` alone | `powder_substeps_count` |
| 2 | the head return without the requests' sort | `powder_head_return_exact` |
| 3 | `_begin_substep` tests the flags before it searches | `powder_skip_unheld_exact` |
| 4 | `_begin_substep` passes by without reading `skip_unheld` | `powder_substeps_count` |
| 5 | `set_rules` does not write `powder.head_return` | `soak_sleeps_and_wakes` |
| 6 | `set_rules` does not write `powder.skip_unheld` | `soak_pool_moving` (the stop of R3-L6) |
| 7 | `TimedPowderPass.run` without the head return | `powder_substeps_count` |

- [ ] **Steps R1 to R9.** Commit: `perf(powder): W6 and W7, the pass returns at its head when no chunk is active and passes by a substep's walks when no chunk holds powder`. Total: the total before the task plus 3.

---

### Task 2: W8, the sleeper's quiet tick

**Seat:** Opus, high effort. **Invariant:** section 16.5, W8. **Model:** `tests/perf/passes/spike-3/diffs/c_R.diff`, its lines in `chunk_sleep.gd` alone.

**Files:**
- Modify: `src/cells/chunk_sleep.gd` (`begin_tick`; two members)
- Modify: `tests/unit/pass_speed_helpers.gd` (`PASSED_KEYS`, `set_rules`, `run_pair`)
- Modify: `tests/unit/test_chunk_sleep.gd` (two tests)
- Modify: `tests/unit/test_pass_speed_soak.gd` (`soak_sleeps_and_wakes`)

**Interfaces:**
- Consumes: `ChunkSleep.changed`, `active`, `neighbour_woken`, `ticks`.
- Produces: `ChunkSleep.quiet_fill: bool`; `ChunkSleep.quiet_begin: int` (written by every `begin_tick`: 1 when it filled, else 0); key `w8`. `begin_tick` on a quiet tick fills `active` and `neighbour_woken` with 0, counts `ticks` and returns; `changed` is already clear and is not written. `mark_all`, `heat_active`, `heat_cycles` and `heat_ticks` are not touched.

**What must differ from the spike:** the count; the comment (why the walk would write the same: section 16.5).

**Tests** (suite `test_chunk_sleep`; k = 2; both fail first):

1. `chunk_sleep_quiet_fill_is_the_walk`. Two pairs of sleepers, one of each pair with `quiet_fill` false: of a 24 by 24 world (three chunks by three) and of a 20 by 12 world (three by two, the last column of chunks four cells wide). For every set of chunks (512 and 64 sets): the set's chunks are marked on both (`mark_cell` of each chunk's first cell), `begin_tick` on both, then `begin_tick` on both again with nothing marked, so the fill meets the flags the marked tick left. Behind each `begin_tick`: `PassSpeedHelpers.sleepers_differ` empty and `ticks` equal; behind each second one, `quiet_begin` 1 on the first sleeper and 0 on the other. Asserts the number of sets with every check good: `[512, 64]`. No randomness. Break: the fill without `neighbour_woken.fill(0)`: fewer than 512.
2. `chunk_sleep_quiet_begin_count`. A 24 by 24 sleeper. `mark_all()`, `begin_tick()`; `begin_tick()`; `mark_cell(0)`, `begin_tick()`; `begin_tick()`. Reads behind each `[quiet_begin, ticks, active_count()]`: `[0, 1, 9]`, `[1, 2, 0]`, `[0, 3, 4]`, `[1, 4, 0]`; with `quiet_fill` false the same sequence reads `[0, 1, 9]`, `[0, 2, 0]`, `[0, 3, 4]`, `[0, 4, 0]`. Break: the fill without `ticks += 1`: the second reads `[1, 1, 0]`.

**Soak:** R3-L6 for `w8`; `soak_sleeps_and_wakes` asserts `w8` above 0.

**Mutations (R8):**

| n | Mutation | Must fail |
|---|---|---|
| 1 | the fill does not count `ticks` | `chunk_sleep_quiet_begin_count` |
| 2 | the fill without `neighbour_woken.fill(0)` | `chunk_sleep_quiet_fill_is_the_walk` |
| 3 | the fill without `active.fill(0)` | `chunk_sleep_quiet_fill_is_the_walk` |
| 4 | the fill made whenever `quiet_fill` is on (the test of `changed` dropped) | `chunk_sleep_quiet_fill_is_the_walk` |
| 5 | `set_rules` does not write `sleep.quiet_fill` | `soak_sleeps_and_wakes` (the stop of R3-L6) |

- [ ] **Steps R1 to R9.** Commit: `perf(sleep): W8, begin_tick with no chunk marked fills its flags`. Total: the total before the task plus 2.

---

### Task 3: W9, the boundary's relaxation by the marks

**Seat:** Opus, high effort. **Invariant:** section 16.5, W9, and section 16.7. **Model:** `tests/perf/passes/spike-3/diffs/c_R.diff`, its lines in `heat_pass.gd` that belong to `_relax` (the members `relax_by_marks`, `_relax_world`, `_relax_sleep`, `_relax_tick`, `_relax_list` and the walk's test). The same file's `clamp_first` switch and `_count_stamp` array are not taken (Task 5 builds F10 another way).

**Files:**
- Modify: `src/cells/heat_pass.gd` (`_relax`; six members)
- Modify: `tests/unit/pass_speed_helpers.gd` (`PASSED_KEYS`, `set_rules`, `set_references`, `run_pair`)
- Modify: `tests/unit/test_heat_pass.gd` (four tests)
- Modify: `tests/unit/test_pass_speed_soak.gd` (`soak_sleeps_and_wakes`, `soak_timed_doubles_in_step`)

**Interfaces:**
- Consumes: `ChunkSleep.active`, `changed`, `ticks`, `chunk_of(cell: int) -> int`; `HeatPass._relax(world: CellWorld, props: CellProps, boundary_cells: PackedInt32Array, sleep: ChunkSleep) -> void`.
- Produces: `HeatPass.relax_by_marks: bool`; `HeatPass.relaxed_cells: int` (written once by every `_relax`: the cells of the list it did not pass by the rule, counted before the test of the thermal mass); the guard's record, private: the world, the sleeper and the sleeper's `ticks` of the last relaxation and a copy of its list. Key `w9`. `TimedHeatPass` calls `_relax` as a unit and needs no change.

**The guard, exactly:** the rule is on for a call of `_relax` when the switch is on and the last call of this pass's `_relax` was on the same world object, the same sleeper object, a list equal to this one cell for cell, and at `sleep.ticks` one less than now. The record is written by every call, the rule on or off, and its list is a copy (`duplicate()`), since a caller may grow its array in place. A second call within one tick (a test's, or a tick of two heat runs) finds the tick equal and has the rule off.

**What must differ from the spike:** the count; the comment (section 16.5's reasoning in short, the guard clause by clause, the lean on writers as `_visits`' comment words it, and `mark_all()` as the remedy).

**Tests** (suite `test_heat_pass`; k = 4):

1. `heat_relaxed_cells_count` (fails first). World 24 by 8 of air at ambient (three chunks in a row), no burner, the list the 24 cells of the bottom row; one pass, one sleeper; the test asserts behind run 1 that nothing was marked. Reads `relaxed_cells` behind each of eight runs: (1) `mark_all`, `begin_tick`, run: 24 (no relaxation before it); (2) `begin_tick`, run: 0; (3) `mark_cell` of (0, 7), `begin_tick`, run: 16 (chunks 0 and 1 active); (4) `begin_tick`, `mark_cell` of (23, 7), run: 8 (chunk 2 marked since); (5) `begin_tick`, `begin_tick`, run: 24 (two ticks since); (6) `begin_tick`, run with the 24 cells of the top row: 24 (another list); (7) `begin_tick`, run with the top row: 0; (8) `begin_tick`, `relax_by_marks` false, run: 24. A second pass with the switch false from the start reads 24 eight times. Break: the record's tick not written when the rule is off: run 7 reads 24.
2. `heat_relax_by_marks_marked_write_exact` (its third witness fails first). Two passes, the second with the switch false, each on its own 24 by 8 world and sleeper, the bottom row the list, both run twice so the first has its rule on. Witnesses: `marked_before` (the energy of (20, 7) raised by 1 000 quanta with `mark_cell`, `begin_tick`, run: every cell's energy equal in the two, `boundary_energy_out` equal and above 0); `marked_since` (`begin_tick` first, then the same write with its mark, run: the same); `unmarked_is_passed_by` (a new pair; `begin_tick`, the same write with no mark, run: the chunk is asleep, so no pair of it is weighed; the second pass leaves the cell 100 quanta lower, a tenth of 1 000, the first leaves it as written, and no other cell differs). The third witness shows the scene reaches a cell the rule passes by, and is the test that tells of a writer that does not mark. Break: the rule reading `active` alone: `marked_since` is 0.
3. `heat_relax_by_marks_guard` (passes first; held by its mutations). Witnesses, each a pair as in test 2, each with a write to (20, 7) whose mark is no longer in the flags, the two equal behind the run: `two_begin_ticks` (the write marked, then two `begin_tick`s); `other_sleeper` (the write marked on the first sleeper; the run handed a second sleeper of the same size with nothing active and `ticks` one more than the last run's); `other_world` (a second world of the same size, hot in (20, 7), handed with the same sleeper and list one tick on); `other_list` (the list replaced by one that holds (20, 7) where it did not); `list_grown_in_place` (the same array object, (20, 6) appended behind a write to it); `load` (new pass, new sleeper on the same world: the first relaxation weighs all). Break: the guard without its sleeper clause: `other_sleeper` is 0.
4. `heat_relax_by_marks_hot_boundary_exact` (passes first; held by mutation 6). Two passes, the second with the switch false, each on its own world and sleeper: 40 by 8 of air (five chunks in a row) with a strip of iron wall in rows 6 and 7 from x 28 to x 35; the list is the strip's four cells of row 7 in the last chunk, (32, 7) to (35, 7); both passes run twice so the first has its rule on. The iron of (30, 6), in the chunk before the last, is raised by 30 degrees by hand with its mark; then `begin_tick` and `run` a tick on each until both sleepers show no chunk active and no chunk heat-active for five ticks, at most 3 000 ticks. Asserts: every cell's energy and the sleepers' flags equal behind every tick, the end reached, and the first pass's `relaxed_cells` 0 in each of the five. Why the mutation shows: the heat reaches (32, 7) in the third tick through pairs of heat-active chunks; with `_apply` marking nothing, no chunk is active or marked by then, the first pass passes the cell by and the second relaxes it. Break: `HeatPass._apply` without its mark: the two part by the third tick.

**Soak:** R3-L6 for `w9`; `soak_sleeps_and_wakes` asserts `w9` above 0; `soak_timed_doubles_in_step` compares `heat.relaxed_cells` as well.

**Mutations (R8):**

| n | Mutation | Must fail |
|---|---|---|
| 1 | the rule's test reads `active` alone (not `changed`) | `heat_relax_by_marks_marked_write_exact` |
| 2 | the guard without `ticks` one less (any earlier relaxation serves) | `heat_relax_by_marks_guard` (`two_begin_ticks`) and `heat_relaxed_cells_count` |
| 3 | the guard without the sleeper's clause | `heat_relax_by_marks_guard` |
| 4 | the guard without the world's clause | `heat_relax_by_marks_guard` |
| 5 | the record keeps the caller's array, not a copy | `heat_relax_by_marks_guard` (`list_grown_in_place`) |
| 6 | `HeatPass._apply` without `sleep.mark_cell(cell)` (R3-L10 d) | `heat_relax_by_marks_hot_boundary_exact` |
| 7 | `set_rules` does not write `heat.relax_by_marks` | `soak_sleeps_and_wakes` (`w9` reads 0) |

Under mutation 6 the whole soak suite is run once as well and the scenes that fail are written into the report: a record, since that mutation breaks exact sleeping for both runs of a pair alike.

- [ ] **Steps R1 to R9.** Commit: `perf(heat): W9, the boundary's relaxation passes by a cell whose chunk is neither active nor marked`. Total: the total before the task plus 4.

---

### Task 4: W10, the gas snapshot by the marks

**Seat:** Fable, high effort (R3-L13). **Invariant:** section 16.5, W10, and section 16.7. **Model:** `tests/perf/passes/spike-3/diffs/c_G2.diff`, its lines in `_snapshot` and the members `snap_by_marks`, `snap_passed`, `_snap_sleep`, `_snap_world`, `_snap_ticks`. The same file's `links_in_place` and `_list_pile_links` are L1 and are not built.

**Files:**
- Modify: `src/cells/gas_pass.gd` (`_snapshot`; five members)
- Modify: `tests/perf/liquids/timed_gas_pass.gd` (the `refreshed` figure)
- Modify: `tests/unit/pass_speed_helpers.gd` (`PASSED_KEYS`, `set_rules`, `set_references`, `run_pair`)
- Modify: `tests/unit/test_gas_pass.gd` (four tests)
- Modify: `tests/unit/test_pass_speed_soak.gd` (the two moving pools, `soak_timed_doubles_in_step`)

**Interfaces:**
- Consumes: `ChunkSleep.active`, `changed`, `neighbour_woken`, `ticks`; `GasPass._snapshot(world: CellWorld, props: CellProps, sleep: ChunkSleep) -> void`; `GasField.refresh_list`; `PassSpeedHelpers.fields_differ(a: GasField, b: GasField) -> String`.
- Produces: `GasPass.snap_by_marks: bool`; `GasPass.snap_passed: int` (R3-L2); the guard's record, private, written by every `_snapshot`. Key `w10`. A chunk the rule passes by is not put on the refresh list and its cells are still put on the list of active cells, in the order the walk lists them today. `ReferenceGasPass` inherits `_snapshot` and is not edited. `TimedGasPass` notes as `refreshed` the cells its snapshot refreshed (`_refresh_n` behind `_snapshot`), and its `_refreshed` method leaves; the probes' line keeps its form.

**The guard, exactly:** the rule is on for a call of `_snapshot` when the switch is on and the last call of this pass's `_snapshot` was with the same world object and the same sleeper object at `sleep.ticks` one less than now. A run that returns before its snapshot writes no record, so the snapshot behind it has the rule off.

**What must differ from the spike:** the comment (section 16.5's induction in short: what a chunk woken by a neighbour alone says about its own marks, why the field's words then stand current, the guard clause by clause, the lean and its remedy); the double's figure.

**Tests** (suite `test_gas_pass`; k = 4):

1. `gas_snap_passed_count` (fails first). World 24 by 8 of air at ambient, no sky cells, one pass, one sleeper; the test asserts behind each run that the run marked nothing. Reads `snap_passed` behind each of seven runs: (1) `mark_all`, `begin_tick`, run: 0; (2) `mark_cell(0)`, `begin_tick`, run: 64 (chunk 1 woken by chunk 0's mark; chunk 2 asleep); (3) `begin_tick`, run: 64 (no chunk active: the run returns before its snapshot and the count holds its last figure); (4) `mark_cell(0)`, `begin_tick`, run: 0 (the snapshot before this one was two ticks ago); (5) `mark_cell(0)`, `begin_tick`, `mark_cell` of (8, 0), run: 0 (chunk 1 woken and marked); (6) `mark_cell(0)`, `begin_tick`, run: 64; (7) the same with `snap_by_marks` false: 0. A second pass with the switch false from the start reads 0 seven times. Behind every run the two passes' fields agree (`fields_differ` empty). Break: the record written when a run returns early: run 4 reads 64.
2. `gas_snap_by_marks_marked_write_exact` (its third witness fails first). Two passes, the second with the switch false, each on its own 24 by 8 world of air and its own sleeper, both run as runs 1 and 2 of test 1 so the first has its rule on. A write: a portion of steam put by hand into (12, 3), a cell of chunk 1. Witnesses: `marked_before` (the write with `mark_cell`, then `mark_cell(0)`, `begin_tick`, `_snapshot` called directly on both: `fields_differ` between the two empty, and each field equal to a new field's `refresh_all` of its world); `marked_since` (`mark_cell(0)`, `begin_tick`, then the write with its mark, `_snapshot`: the same); `unmarked_is_passed_by` (`mark_cell(0)`, `begin_tick`, the write with no mark, `_snapshot`: the second pass's field equals a fresh one; the first's seven words differ from a fresh one's in cell (12, 3) and in no other cell). Break: the rule reading `neighbour_woken` alone: `marked_since` is 0.
3. `gas_snap_by_marks_guard` (passes first; held by its mutations). Witnesses, each ending with the first pass's field equal to a fresh one: `two_begin_ticks` (the write marked, `begin_tick`, then `mark_cell(0)`, `begin_tick`, `_snapshot`: the mark was spent with no snapshot); `other_sleeper` (the write marked on the first sleeper; `_snapshot` handed a second sleeper of the same size, `ticks` one more than the record's, chunk 1 woken by a neighbour alone); `load` (a new pass on the same world: `refresh_all`, and its first snapshot passes nothing by). A tick whose run returned before its snapshot needs no witness of its own here: no chunk was marked at its `begin_tick`, the guard's one clause on `ticks` covers it with `two_begin_ticks`, and test 1's run 4 pins what the pass then does. The world's clause: a new world makes `run` refresh the whole field before any snapshot, so no state reached through `run` shows it; the implementer shows it by `_snapshot` called directly with a second world, or proves in the report that no call can, and the reviewer checks which. Break: the guard without its sleeper clause: `other_sleeper` is 0.
4. `gas_snap_by_marks_under_heat_exact` (passes first; held by mutation 5). Two sides, the second's gas pass with the switch false: each side a 24 by 8 world of air with a 3 by 3 block of iron wall centred on (20, 4), a heat pass and a gas pass, its own sleeper. The block's centre is raised to 800 degrees with its mark at the start. Forty ticks, each: `mark_cell(8)` (a cell of chunk 1: chunk 2 is woken by a neighbour in every tick), `begin_tick`, the heat pass's `run`, the gas pass's `run`. Asserts: behind every tick the worlds' hashes equal and `fields_differ` empty; the first gas pass's `snap_passed` above 0 in some tick; each side's field equal to a fresh refresh behind the last tick. Break: `HeatPass._apply` without its mark: the fields part (`tau` of an air cell beside the block).

**Soak:** R3-L6 for `w10`; `soak_pool_moving` and `soak_layered_pool_moving` assert `w10` above 0; `soak_timed_doubles_in_step` compares `gas.snap_passed` as well.

**Mutations (R8):**

| n | Mutation | Must fail |
|---|---|---|
| 1 | the rule's test reads `neighbour_woken` alone (not `changed`) | `gas_snap_by_marks_marked_write_exact` |
| 2 | the guard without `ticks` one less | `gas_snap_by_marks_guard` and `gas_snap_passed_count` |
| 3 | the guard without the sleeper's clause | `gas_snap_by_marks_guard` |
| 4 | a chunk passed by is not put on the list of active cells | `gas_snap_by_marks_under_heat_exact` or a soak pool (the implementer names which, and widens test 4 if neither) |
| 5 | `HeatPass._apply` without `sleep.mark_cell(cell)` (R3-L10 d) | `gas_snap_by_marks_under_heat_exact`, by the field |
| 6 | `set_rules` does not write `gas.snap_by_marks` | `soak_pool_moving` (the stop of R3-L6) |
| 7 | the world's clause dropped | the witness the implementer wrote for it, or the report's proof |

Under mutation 5 the whole soak suite is run once as well and its failing scenes written into the report, as in Task 3.

- [ ] **Steps R1 to R9.** Commit: `perf(gas): W10, the snapshot passes by a chunk only a neighbour's mark woke`. Total: the total before the task plus 4.

---

### Task 5: F10, a pair's clamp before its conductivities

**Seat:** Opus, high effort. **Invariant:** section 16.6, F10. **Model:** `tests/perf/passes/spike-3/diffs/c_H1.diff`, for where the test stands in `_conduct_chunk`.

**Files:**
- Modify: `src/cells/heat_pass.gd` (`_conduct_chunk`, `_enter`; one member)
- Modify: `tests/unit/pass_speed_helpers.gd` (`fast_counts`: `clamped_pairs` directly behind `conductivities_formed`)
- Modify: `tests/unit/test_heat_pass.gd` (two tests)
- Modify: `tests/unit/test_substance_data.gd` (one test)
- Modify: `tests/unit/test_static_guards.gd` (`IN_PLACE_COPIES`: one line)
- Modify: `tests/unit/test_pass_speed_soak.gd` (`soak_reference_tick_is_the_references`, `soak_timed_doubles_in_step`)

**Interfaces:**
- Consumes: `HeatPass._conduct_chunk(world: CellWorld, props: CellProps, sleep: ChunkSleep, chunk: int) -> void`; `ReferenceHeatPass` (unedited); `PassSpeedHelpers.set_references`.
- Produces: `HeatPass.clamped_pairs: int` (set to 0 in `_enter` beside `conductivities_formed`; the pairs of the run the clamp's test put out; 0 on `ReferenceHeatPass`). In `_conduct_chunk`, for a pair past the tie test: the clamp is formed once, by the one formula the walk has today, moved before the conductivities; a pair whose clamp times its temperature difference shifted right by 22 is 0 is counted and passed by; any other pair goes on as today, and the flux reads the clamp already formed.

**What must differ from the spike:** no switch (`clamp_first` is not built); the clamp's formula stands once, not twice; no `_count_stamp`: `conductivities_formed` is counted where a conductivity is formed, as today (R3-L5); one marker, in words, above the test: `# In place: the pair's flux (the clamp in the rate's place)`; the comment gives section 16.6's bound (`0 <= min(rate, clamp) <= clamp`, so a flux of 0 wherever the test's product floors to 0) and its lean on a rate that is not negative.

**Tests** (k = 3):

1. `heat_clamped_pairs_count` (suite `test_heat_pass`; fails first). The soak's reference scene in small: one iron wall cell among air, every cell's energy at ambient for its thermal mass, so the wall's and the air's temperatures differ by the floors of their energies alone (216 quanta of temperature in the soak's scene; the implementer derives this scene's figure from the suite's constants: clamp `301 * 907_749 / (4 * (301 + 907_749))` = 75, and 75 times the difference, shifted right by 22, is 0). One run: `[clamped_pairs, conductivities_formed]` is `[4, 0]`; on a `ReferenceHeatPass`, `[0, 0]`. Break: the count not reset in `_enter`: a second run reads 8.
2. `heat_clamped_pairs_are_the_reference_pairs` (suite `test_heat_pass`; passes first; held by its mutations). A product pass and a `ReferenceHeatPass` on two copies of one hand-laid world, two runs each, compared cell for cell in energy and in the sleepers' flags behind each run. Witnesses, each a pair the scene lays and the test's comment derives: `under_the_floor` (the clamp's product one under 2^22: put out); `at_the_floor` (the product exactly 2^22 in a pair whose clamp binds: let through, and one quantum moves, as in the reference); `rate_stops_it` (the clamp's test lets the pair through and the rate, below the clamp, still floors to 0); `rate_below_clamp_moves` (a pair whose flux is set by the rate); `clamp_binds` (a pair whose flux is set by the clamp); `zero_conductivity` (a cell whose conductivity is 0); `wall_pair`; `across_chunks` (a pair whose cells lie in two chunks); `portion_bound` (the pair of `heat_clamp_binds_at_the_portion_bound`: the test's product is the one the flux forms when the clamp binds, so its 64-bit bound is the law's own, said in the comment); `second_run` (a second run of each pass, with `conductivities_formed` of the product as the comment derives it for both runs); `two_cycles` (the same pair of passes made again with `substeps` 2 on fresh copies: a conductivity is formed once a cycle, behind the clamp's test). Break: the test's shift made 21: `at_the_floor`'s neighbour pair, whose product lies between 2^21 and 2^22, moves in the reference and not in the product.
3. `substance_data_conductivities_not_negative` (suite `test_substance_data`; passes first; a guard of data). Every row of the props table the shipped substances make has `conductivity_q` at 0 or above. Break: a row with a negative conductivity (shown by a row added by hand in the scratch tree).

`heat_conductivities_formed_count` is not edited: its second run's air pairs have a clamp of 37 and a difference whose product, shifted, is 46 (the planner's arithmetic; the implementer checks it), so its `[0, 5]` stands. If it fails, stop and report.

**Soak:** `soak_reference_tick_is_the_references` reads `clamped_pairs` above 0 where it read `conductivities_formed` above 0, and its message names the count (its scene's every differing pair is put out by the clamp: 75 times 216); `soak_timed_doubles_in_step` compares `heat.clamped_pairs` as well. `IN_PLACE_COPIES` gains the one line under a head `# heat_pass.gd: form F10, a pair's clamp before its conductivities`.

**Mutations (S7):**

| n | Mutation | Must fail |
|---|---|---|
| 1 | the test's shift 21 | `heat_clamped_pairs_are_the_reference_pairs` |
| 2 | the test's `== 0` made `<= 1` | the same (`at_the_floor`) |
| 3 | the clamp in the test without its factor 4 | the same |
| 4 | the test's temperature difference taken the other way round (its shifted product is then never 0) | `heat_clamped_pairs_count` |
| 5 | `clamped_pairs` counted for every pair past the tie test | `heat_clamped_pairs_count` |
| 6 | mutation 1 again, the whole soak suite run | a pair scene's reference tick (the report names the scene and the tick) |

- [ ] **Steps S1 to S8.** Commit: `perf(heat): F10, a pair's clamp is tested before its conductivities are formed`. Total: the total before the task plus 3.

---

### Task 6: F11, the rise's feeding test in its walk

**Seat:** Opus, high effort. **Invariant:** section 16.6, F11. **Model:** `tests/perf/passes/spike-3/diffs/c_A3.diff` (the lines in `_rise_column`). `c_A3b.diff` is not built.

**Files:**
- Modify: `src/cells/gas_advection.gd` (`_rise_column`, `run`; one member)
- Modify: `tests/unit/pass_speed_helpers.gd` (`fast_counts`: `rise_origins` directly behind `unwalked_origins`, 0 when no advection is made)
- Modify: `tests/unit/test_gas_advection.gd` (one test; witnesses of one)
- Modify: `tests/unit/test_static_guards.gd` (`IN_PLACE_COPIES`: the lines as built)
- Modify: `tests/unit/test_pass_speed_soak.gd` (`soak_puff_and_sinking_front`, `soak_timed_doubles_in_step`)

**Interfaces:**
- Consumes: `GasAdvection._rise_column(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, x: int) -> void`; `GasAdvection._feeding_slot(world: CellWorld, props: CellProps, field: GasField, cell: int, u: int) -> int` and `_lift(props: CellProps, field: GasField, cell: int, sub: int, u: int) -> int`, both static, both staying in `src` unedited; `_list_columns`' in-place copies of the two as the model of the markers (two pairs of lines: above the upper cell's test, above the slot loop); `ReferenceGasAdvection` (unedited).
- Produces: `GasAdvection.rise_origins: int` (set to 0 in `run` beside `unwalked_origins`; the origin cells whose feeding slot the rise found by its own loop; 0 on `ReferenceGasAdvection`). `_rise_column` no longer calls `_feeding_slot`; the call of `_lift` for the chosen slot's advance stays a call, as the spike left it (using the loop's own best lift there was not measured).

**What must differ from the spike:** the markers, real ones (`# In place: GasAdvection._feeding_slot`, `# In place: GasAdvection._lift`, as the listing carries them); the count; the locals for the field's and the world's arrays are taken once a call of `_rise_column`, behind anything in the call that could replace an array (Review Focus 6).

**Tests** (suite `test_gas_advection`; k = 1):

1. `advection_rise_origins_count` (fails first). The suite's count world (`_count_world`). In air at ambient: 0 (no column is listed). With one portion of steam in (3, 7) and `pass_by_dead` false: the figure the implementer derives in the comment from the ten substeps and the origins each walks (the planner's untraced figure is 80: PS-R10 applies); on a `ReferenceGasAdvection`: 0. Break: the count added a slot, not an origin: a cell with two gas slots counts 2.
2. `advection_walks_are_the_reference_walks` (existing; witnesses added; held by the mutations). Every branch of the copy must be reached **in the rise** (a substep behind the first, where the listing's verdict no longer decides): an origin with two gas slots of different densities and one with three; a tie of lifts, taken by the first slot; a lift one quantum under `LIFT_EPS_Q` and one at it; no cell above; a wall above; a closed cell above; a pair permeability of 0; an upper cell with no gas; a slot of amount 0; a dissolved gas slot if `_feeding_slot` reads the solvent word. The implementer lists for each added witness which branch it reaches.

**Soak:** `soak_puff_and_sinking_front` asserts `fast["rise_origins"]` above 0; `soak_timed_doubles_in_step` compares `gas.advection.rise_origins` as well.

**Mutations (S7):** one for each condition of the copy as built, each failing `advection_walks_are_the_reference_walks`; at the least:

| n | Mutation | Must fail |
|---|---|---|
| 1 | the strictly-greater test of the best lift made greater-or-equal (a tie takes the last slot) | the differential |
| 2 | the band's test `>= LIFT_EPS_Q` made `>` | the differential |
| 3 | the upper cell's wall-or-closed test dropped | the differential |
| 4 | the pair permeability's test dropped | the differential |
| 5 | the upper cell's no-gas test dropped, or the report's proof that `_lift` then returns under the band for every slot | the differential, or the proof |
| 6 | the lift's density read from the cell where the law reads the cell above | the differential |
| 7 | each remaining early return of `_lift`'s copy, one mutation each | the differential, or a proof |
| 8 | `rise_origins` counted a slot | `advection_rise_origins_count` |
| 9 | mutation 1 again, the whole soak suite run | a pair scene's reference tick (named in the report) |

- [ ] **Steps S1 to S8.** Commit: `perf(gas): F11, the rise finds its feeding slot in its own walk`. Total: the total before the task plus 1.

---

### Task 7: F12, the speed factor in one walk of the target

**Seat:** Fable, high effort (D5: the round's one large copy). **Invariant:** section 16.6, F12; section 16.9 is the description of the pass this task leaves. **Model:** `tests/perf/passes/spike-3/diffs/c_P6.diff` (`_speed_walk` and its two callers).

**Files:**
- Modify: `src/cells/powder_pass.gd` (`_fall_column`, `_roll_pair`, `run`; one member; one static function)
- Modify: `tests/perf/liquids/timed_powder_pass.gd` (the count's reset, where `run`'s other resets are repeated)
- Create: `tests/unit/powder_speed_walks.gd` (the bench; not a suite)
- Modify: `tests/unit/pass_speed_helpers.gd` (`fast_counts`: `speed_walks` directly behind `roll_walks`)
- Modify: `tests/unit/test_powder_pass.gd` (two tests)
- Modify: `tests/unit/test_static_guards.gd` (`IN_PLACE_COPIES`: the lines as built)
- Modify: `tests/unit/test_pass_speed_soak.gd` (`_walked`, `soak_timed_doubles_in_step`)

**Interfaces:**
- Consumes: `static func PowderPass._speed_factor(world: CellWorld, props: CellProps, cur: int, s: int, dst: int) -> int` (stays, unedited: the law, called by `_has_exit` and by `ReferencePowderPass`'s walks); `PowderPass._sinks`, `_lightest_powder_slot`; `CellWorld.body_coverage`, `room`, `is_room_taking`, `room_taking_density`, `mass_of`, `carrier_amount`, `carrier_mass`, `liquid_density`, `is_powder` (all unedited); `ReferencePowderPass` (unedited).
- Produces: `static func _speed_walk(count_a: PackedInt32Array, mask_a: PackedInt32Array, own_a: PackedInt32Array, solv_a: PackedInt32Array, amt_a: PackedInt64Array, sub_a: PackedInt32Array, dens: PackedInt64Array, phase: PackedInt32Array, sub: int, dst: int) -> int`: for the portion's substance `sub` and a target cell `dst` (below 0 when off the grid), the value `_speed_factor` gives for a slot of that substance and that target. `PowderPass.speed_walks: int` (set to 0 at `run`'s head with the other counts; the calls of `_speed_walk` in the run, counted in a local a walk and added once; 0 on `ReferencePowderPass`). `tests/unit/powder_speed_walks.gd`: `static func bench(props: CellProps) -> CellWorld` (the hand-laid world of the test) and `static func cases(world: CellWorld) -> Array` (each case a name, a target cell and the branch it reaches).

**What must differ from the spike:** no switch (`speed_walk` is not built: the two walks call `_speed_walk` alone); real markers, one above each place the walk repeats a law function's statements: `PowderPass._speed_factor` (its head's tests and its verdict), `CellWorld.body_coverage`, `CellWorld.room`, `CellWorld.is_room_taking`, `CellWorld.room_taking_density`, `CellWorld.mass_of`, `CellWorld.carrier_amount`, `CellWorld.carrier_mass`, `CellWorld.liquid_density`, `PowderPass._sinks`, `PowderPass._lightest_powder_slot`, `CellWorld.is_powder`; the list pinned is the lines as built. Before writing, the implementer reads each of the twelve functions on the head and writes in the report, a function a row, the statement of the walk that repeats it and any place the spike's text and the law could part (the order of the tests in `_speed_factor`; a body-owned slot that carries a solvent word; which owners take room; where each product is floored; the carrier's amount at 0 before the division): the spike's text is right only where that table says so. The rest rule (`_has_exit`) is not changed: it keeps calling `_speed_factor`.

**Tests** (suite `test_powder_pass`; k = 2):

1. `powder_speed_walk_is_the_speed_factor` (passes as soon as `_speed_walk` exists; held by its mutations). On the bench, for every powder substance of the props table laid as a portion in a source cell and every case's target: `_speed_walk(...)` equals `_speed_factor(world, props, cur, s, dst)`. Asserts the number of comparisons and the number equal, both the product the comment derives, and that each of the three verdicts (0, ONE, a value strictly between) occurs. The bench's cases, each named with the branch it reaches: off the grid; a wall; a wall that holds a portion; body coverage exactly at `BODY_SOLID_Q` and one quantum under; a body-owned slot with a solvent word; a liquid carrier exactly at `LIQ_MIN_Q` and one under, each lighter than, as dense as and denser than the powder; two liquids whose mean density lies on the other side of the powder's from the first one's; a liquid-owned portion whose substance is no liquid; a dissolved slot; gas alone; room of exactly 0, of one quantum, and a cell taken above ONE; a lighter powder, one as dense and a denser one in a full cell; a lighter powder of amount 0; a lighter powder that is dissolved; an empty cell; two slots whose masses floored a slot differ from their sum floored. States no tick makes are laid by hand and said so in the comment (design, section 15, "States outside the design"). Break: the lighter-powder test without `a > 0`: the amount-0 case differs.
2. `powder_speed_walks_count` (fails first). World 24 by 16, every chunk active, one run: one portion of sand in (0, 15) reads the figure the implementer derives in the comment from the three substeps (the planner's untraced figure is 7); air reads 0; a `ReferencePowderPass` on the sand reads 0. Break: the count added a slot weighed by `_has_exit`: more.

`powder_walks_are_the_reference_walks`, `powder_walks_count`, `powder_second_world_resizes` and `powder_no_search_at_rest` are not edited and must pass.

**Soak:** `_walked` also reads `fast["speed_walks"]` above 0; `soak_timed_doubles_in_step` compares `powder.speed_walks` as well. `IN_PLACE_COPIES` gains the lines under a head `# powder_pass.gd: form F12, the speed factor in one walk of the target`.

**Mutations (S7):** one for each marker, each failing `powder_speed_walk_is_the_speed_factor`, each named in the report's table with the case that saw it; a marker whose copy has two conditions gets one for each. At the least: the wall test dropped; `>= BODY_SOLID_Q` made `>`; the body sum behind the solvent test; gas made room-taking; the room test `> 0` made `>= 0`; the taken mass floored once over the sum; `>= LIQ_MIN_Q` made `>`; the carrier's phase test dropped; the sinking test `>` made `>=`; the carrier's mean density taken from the first liquid; the lighter test `<` made `<=`; the lighter test without the amount; the lighter test without the solvent; the verdict's `mul_div` operands swapped. Then: `speed_walks` counted a slot (fails `powder_speed_walks_count`); and one of the above again with the whole soak suite and `powder_walks_are_the_reference_walks` run (the report names what fails; if neither does, the walks' own differential does not reach that branch and the report says so: the bench is what holds it).

- [ ] **Steps S1 to S8.** Commit: `perf(powder): F12, the fall's and the roll's speed factor in one walk of the target`. Total: the total before the task plus 2.

---

### Task 8: The equality gates and the timing gates' scripts

**Seat:** Opus, high effort. No file under `src` or `tests/unit` changes.

**Files:**
- Create: `tests/perf/passes/gates/round-3/e4.sh.txt`, `paint_norm.py.txt`, `m1.sh.txt`, `m2.sh.txt`, `m4.sh.txt`, `m5.sh.txt`, `summarize.py.txt`, `README.md` (what each script runs and how a figure is read), and `logs/` (the logs of this task's runs)

**Interfaces:**
- Consumes: `tests/perf/passes/gates/round-2/e4.sh.txt`, `m1.sh.txt`, `m2.sh.txt`, `summarize.py.txt` (the models: scratch trees by `git archive`, takes in turn, `uptime` beside each); `tests/perf/passes/gates/gas_norm.py.txt`; `tests/perf/passes/gates/round-2/logs/e4-gas-base.norm.txt`; `tests/perf/passes/spike-1/hashes/h_base.txt`.
- Produces: the scripts, each taking its trees' paths and its rounds as arguments, each run with `timeout`, none holding a signal-sending word; three scratch trees under the scratch folder: `start` (`0a534e6`), `base` (`40d9f59`), `head` (the branch's head), each unpacked by one command and imported by the next.

- [ ] **Step 1: The trees.** Result: three trees, each import without error; the report gives each tree's commit.
- [ ] **Step 2: E5.** The unit suite on the worktree (the run of record: the total, the time, no warning, no script error), then `GODOT_SAFE_TIMEOUT=900 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd < /dev/null`. Result: the suite green at the total Task 7 left; the integration runner `12 run, 1 passed, 0 failed, 11 skipped` and no script error.
- [ ] **Step 3: E4, the hashes.** The hash check of the Global Constraints on the head tree. Result: 16 lines equal to `h_base.txt`.
- [ ] **Step 4: E4, the gas probe.** `timeout 900 godot --path <head> --headless --script tests/perf/gas_probe.gd < /dev/null`, normalised by `gas_norm.py.txt`. Result: `diff` against `e4-gas-base.norm.txt` prints nothing.
- [ ] **Step 5: E4, the paint probe.** Write `paint_norm.py.txt`: it takes out the environment line, the `=== done` line, every `<number> ms` and `<number> us`, every figure of a `RATIO` line, and runs of spaces, and keeps the hashes, the equality lines and the walk's counts. Run `timeout 900 godot --path <tree> --headless --script tests/perf/passes/paint_probe.gd < /dev/null` on `start` and on `head`, one at a time. Result: the two normalised logs are equal but for the lines the report lists and explains (expected: none; a count the references' takes print that a rule changed is a finding to report, not to normalise away), and both scenes' state hashes are the record's (`stroke` -1100131243989461843, `pour` 2650561245057032214).
- [ ] **Step 6: The timing scripts,** as "The timing gates" below defines the takes. Result: each script run for one round with its logs kept and `summarize.py.txt` printing each gate's ratio with the load beside it: an indicative figure, written as such.
- [ ] **Step 7: Commit** the folder by path: `test(perf): round 3's equality gates and its timing gates' scripts`. The report gives every gate's result and, for step 6, the load.

---

### The timing gates (the controller's runs, between Task 8 and Task 9)

Not a task of an implementer (D7). On a quiet machine (no other session running Godot; load under 3 before a take, each take's `uptime` kept), the controller runs Task 8's scripts on the three trees and writes the logs under `tests/perf/passes/gates/round-3/logs/`.

- **A take** is one process of one probe on one tree, no `-d`. **A round** is one take a tree, the trees' order alternating between rounds. **A figure** is the mean the probe prints; **a gate's ratio** is the median over the rounds of the head's figure divided by the median of the start's.
- **M1** (six rounds, trees `start`, `base`, `head`): `bridge_probe.gd -- --only=moving,layered_moving`, the whole tick's mean of each scene. Met when the head over the start is at most 0.92 in both. The head over the base is recorded with no bound.
- **M4** (twelve rounds, `start`, `head`): `bridge_probe.gd -- --only=rest`, the whole tick, at most 0.35; `idle_probe.gd`, the row with no chunk marked, at most 0.30.
- **M5** (six rounds, `start`, `head`): `paint_probe.gd -- --only=stroke`, the line `forms, after ticks`: its `total mean` at most 0.83 and its `powder mean` at most 0.67.
- **M2** (twelve rounds, `start`, `head`): the gas probe's pour and puff at tick 1, as round 2's `m2.sh.txt` reads them, and the idle probe's row marked every tick: each at most 1.10.
- A miss of M1, M4 or M5 with the counts as designed is written into the record and brought to the owner as a finding; a miss of M2 is looked into before the branch is offered (design, section 16.10).

---

### Task 9: The coverage audit

**Seat:** Opus, high effort. A task of its own (D6); it changes tests only where it finds a gap.

**Files:**
- Modify: `tests/COVERAGE.md` (Part E: a new section "Round 3: the rules W6 to W10 and the forms F10 to F12", appended as one block behind "Round 2: the forms F1 to F9", so that another branch's edits of the file merge beside it)
- Modify, only for a gap found: the suite that owns it

**Interfaces:**
- Consumes: the reports and mutation logs of Tasks 1 to 7 in the workspace; `IN_PLACE_COPIES`; section 16.
- Produces: rows `| section | rule | tests | status |` in the file's form.

- [ ] **Step 1: A row for every claim of section 16.5 to 16.7:** each rule's "why nothing moves", each clause of each guard, each switch's off road, each count, each form's law copies, what a writer owes. Result: every row names its tests and has status `pinned`, `probe (passes)` or `comment (no test)`.
- [ ] **Step 2: Every marker of the round has its mutation.** For each line the round added to `IN_PLACE_COPIES`, the row names the mutation's log. Result: no marker without a log; one found is a gap.
- [ ] **Step 3: Every count has its pin and its soak scene; every switch is written by `set_rules` and carried by `set_references`.** Result: a table of the eight; a missing cell is a gap.
- [ ] **Step 4: Close each gap** with a test and its mutation check (the scratch tree, the wrapper, the log), or bring it to the controller when closing it needs a decision. Result: the whole suite green at the total before the task plus the tests added, each named in the report.
- [ ] **Step 5: Commit** by path: `docs(coverage): round 3's rows, and the gaps the audit closed`.

---

### Task 10: The documents

**Seat:** Opus, high effort. Text alone; no file under `src` or `tests/unit` changes.

**Files:**
- Modify: `tests/perf/passes/REPORT.md` (a new section (9), "Round 3", behind section (8))
- Modify: `docs/superpowers/specs/2026-12-28-pass-speed-design.md` (section 16: its status line and whatever the build made different)
- Modify: `tests/COVERAGE.md` (the gates' row for round 3)
- Create: `<workspace>/claude-md-suggested-wording.md` (the plan's record; the controller archives it under `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/`)

- [ ] **Step 1: The record's section (9).** What was built (the eight, each with its commit, its switch or its count, the spike's id beside the design's name); the equality gates' results (Task 8); the timing gates' ratios from the controller's logs, each with its bound, its rounds and its loads; each rule's and form's own part before and after on the head where the probes' parts show it; what was seen and not built (section 16.8); **what is left of the moving tick, the resting tick and the awake sand block's tick and what each part is made of**, since by section 16.11 this is the last round of this road. Result: every figure names its log.
- [ ] **Step 2: Section 16 brought to what was built:** its head and its first paragraph say built, with the branch's head; each place where the build differs from the text is rewritten and the difference named in the task's report. Result: `grep -n "not yet built" docs/superpowers/specs/2026-12-28-pass-speed-design.md` finds no line of section 16.
- [ ] **Step 3: `tests/COVERAGE.md`:** the gates' row (E4 with the paint probe's lines, E5, M1, M2, M4, M5) with the logs.
- [ ] **Step 4: The wording for `CLAUDE.md`, written into the plan's record and not into `CLAUDE.md` (D11).** The file gives, for the owner to apply or not, the exact replacement text of three items of the Conventions: (a) the item of the rules W1 to W4: it gains W6 to W10 with each one's switch and count (R3-L2), their scenes (R3-L7), and that W8's switch stands on the sleeper; (b) the item of the forms: it gains F10 to F12, that round 2's references serve them, the new differentials' names and the count of marker lines as built; (c) the item of the marks: beside W4, the boundary's relaxation (W9) and the gas snapshot (W10) read the marks strictly, with section 16.7's two consequences and `mark_all()` as the remedy. It says that Key Commands needs no change (R3-L11). Result: the file exists, each item given as the full new text of its bullet.
- [ ] **Step 5: Commit** the three repository files by path: `docs: round 3's record, the design's section 16 as built, the coverage rows`.

---

### The whole-branch review

**Seat:** Fable, high effort. Over `0a534e6..HEAD`: the Review Focus list item by item; each guard's clauses against section 16.5's reasoning; each marker against its law function, statement for statement; every edit of an existing test against R3-L9; the Global Constraints (no `@warning_ignore`, no file of the never-touched list in the diff, every commit by path); the gates' logs. Minor findings of the task reviews that waited are settled here.

## Self-review

**Values this plan pins without a full trace** (each derived by its implementer in the test's comment; another number is reported before the test is written to it, PS-R10): `powder_substeps_count`'s seven pairs and `[3, 1]` for the stale carry; `chunk_sleep_quiet_begin_count`'s `active_count()` of 9 and 4; `heat_relaxed_cells_count`'s `[24, 0, 16, 8, 24, 24, 0, 24]`; the 100 quanta of `heat_relax_by_marks_marked_write_exact`'s third witness (1 000 over the target divided by `BOUNDARY_DIVISOR`, the cell at its target before the write); the third tick of `heat_relax_by_marks_hot_boundary_exact`; `gas_snap_passed_count`'s `[0, 64, 64, 0, 0, 64, 0]`; `heat_clamped_pairs_count`'s `[4, 0]`; that `heat_conductivities_formed_count` stands at `[0, 5]`; `advection_rise_origins_count`'s 80; `powder_speed_walks_count`'s 7.

**Facts only a run can give** (each with the run that settles it):
- Whether `soak_sleeps_and_wakes` reads `w6`, `w8`, `w9` above 0 and the moving pools `w7`, `w10` above 0: the soak suite alone, in Tasks 1 to 4, step R6.
- Whether `HeatPass._apply` without its mark fails `heat_relax_by_marks_hot_boundary_exact` and `gas_snap_by_marks_under_heat_exact` as reasoned: mutation 6 of Task 3 and mutation 5 of Task 4. If a scene does not fail, it is widened (a hotter cell, a strip or a block nearer the cells the rule passes by), never the mutation dropped.
- Whether still air at ambient is marked by a heat or a gas run (the count tests assert it is not).
- Whether the paint probe's normalised lines are equal on the start and the head: Task 8, step 5.
- Whether the bounds of section 16.10 are met: the controller's runs.

**Where this plan departs from a decision's letter:** D6 lists P8, S1, P9; P8 and P9 share Task 1 (one `run`, one timed double), S1 is Task 2: no candidate leans on a later one. D3 asks that the form a form replaced be kept as its reference: round 2's references are kept and serve; none is added (R3-L4).
