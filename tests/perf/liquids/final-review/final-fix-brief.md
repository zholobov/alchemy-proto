# The liquids plan's final fix dispatch (the controller's brief, 2026-12-27)

You are the implementer of ONE fix dispatch that closes a plan. The project: `/Users/zholobov/src/gd-alchemy-proto`, Godot 4.8, GDScript and GLSL; "Alchemy Prototype", a 2D simulation on a coarse cell grid in integer fixed point, with a particle liquid solver (`src/liquids`, its GDScript twin under `src/liquids/twin/`, its GPU stages under `src/shaders/liquids/`) joined to the cell world by a bridge (`src/cells/liquid_bridge.gd`, `src/cells/cell_tick.gd`). Branch `feature/liquids`, head `c50c3cf`, nothing pushed. Read `CLAUDE.md` first.

Every task of the plan was built and reviewed; the final whole-branch review (`final-review.md` beside this file: read its sections 1, 2 and 4) found **0 Critical, 2 Important, 9 Minor** and says "close after the listed fixes". This dispatch makes those fixes, with the text corrections the coverage audit queued. **No stage text changes** (nothing under `src/shaders/`), so the stage-text rule owes no window; the controller runs the windowed runner on both drivers at the closing gate all the same.

## Rules (each binds)

- Work in place in the checkout, on top of `c50c3cf`. `project.godot` carries one line changed by the owner's editor: **never stage it** (stage by path; never `git add -A` or `git add .`). No amend, no push, no branch change, no stash.
- **A Godot run must never abort the engine.** Every run under `-d` goes through `tests/godot_safe.sh`, a run expected to fail included (a failing-first run, a mutation's run). A run the wrapper calls INVALID or STOPPED is not a result. Never set `GODOT_SAFE` by hand. Headless only, **no window**. One Godot process of yours at a time, each with a time limit and stdin from `/dev/null`. The machine carries other projects' runs: a slow run is not a hung run.
- **Stopping processes (the owner's rule):** signal only a process that you started, by the pid it had when you started it or by its task id. Everything else on this Mac is not yours to stop: other Godot processes here belong to other projects; never signal them, never change their priority. Never use a command that stops processes by a name pattern, and never signal a pid taken from a listing. A hook enforces this on shell commands and may refuse a command whose text merely holds such a command's name, or one that runs a script made in the same command: **write a script file with the file tool in one step and run it in a later command.** If the hook refuses a command, do not rephrase it to get it through: stop and report the refusal.
- The unit runner takes no filter. To run one suite, use a scratch runner outside the tree that carries the entry guard, loads one suite file and calls its static `run_tests()` (an example to copy: `/private/tmp/claude-501/s/920716249564/scratchpad/rev24b-notes/run_one.gd`; the suite's file name in the environment variable `REV_SUITE`).
- Never `@warning_ignore`. GDScript only. No float in the cell world's update path or in `src/liquids`. Substances are data: change no `.tres`. Integers and exact equalities in tests, the expected figures derived by hand in the test's comment; a new test or clause is shown **red** under the break it is for (through the wrapper) and green without.
- No log or record read whole above 200 MB. No subagents. Do not read other agents' transcript files.
- When you write about the project's owner, write "the owner" (never a pronoun).
- Your commits end with these two lines: `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV`.
- Write your report with the file tool.

## The items

### A. The state hash folds the bridge's carried rows (the review's I1)

`CellTick.state_hash` (`src/cells/cell_tick.gd:311`) is the world's hash folded with the solver's, then `LiquidBridge.fold_waiting` (`src/cells/liquid_bridge.gd:1007-1019`), which folds what waits and nothing else. The bridge's `carried_over` (escaped gas a full cell refused at the build, `_add_gas`, `:1655`) is state at the hash point, in neither the world nor the solver; the save holds it and the hash does not. The rule (ruling R108's, as for what waits): **the carried rows are folded too, only while the list is not empty**, each row's `cell`, `substance`, `kind`, `amount`, `energy` in the list's order, behind what waits; a bridge with nothing carried and nothing waiting folds nothing, so every hash without a carried row is as it was.

- The code: the smallest form (a second function beside `fold_waiting`, or one function that folds both: your choice, said in the report); the bridge's header (`:342` and the lines around it) and `CellTick.state_hash`'s comment say what is folded. The two lists must not be confusable in the fold (a state with one row waiting and none carried must not hash as one with none waiting and that row carried): say how your form keeps them apart, and assert it in the test.
- The test: a clause in the manner of `pool_refusal_hashed_and_repeats` (`tests/unit/test_liquid_pool.gd`), on the fixture of `bridge_save_load_carried_over` (`tests/unit/test_liquid_bridge.gd`, where the carried rows at tick 0's hash point are `[[50, 5, 1, 131072, 5000]]`): the hash with that row, with the row's amount changed by one quantum, and with the list emptied are three different numbers; with nothing carried the hash equals the one the head gives today; a save and load gives the same hash. Red with the fold left out.
- No pinned hash may move: the whole unit suite passes unchanged (the reviewer's scratch run of such a fold moved none in 206 tests). The 96x72 pins: the controller is running the twin's headless runner of the twelve scenes on a copy with the fold forced, now; if a pin would move you are told in an addendum. You do not run that runner (about 17 minutes).
- The design: liquids design section 8 (P7, about line 315) gets a dated amendment in the form Task 24a used (search the design for `Amended 2026-12-27` and follow that form: a paragraph beside the clause, the status line at the document's head naming the amended section): the carried rows are folded while any is carried, and why (matter held in neither side at the hash point).
- The matrix: the P7 row of `tests/COVERAGE.md` (Part D, D8) names the new clause.

### B. A stopped sandbox drops its inputs (the review's I2)

`src/cells/cells_sandbox.gd` `_run_tick` (`:253-270`) calls `tick.apply_inputs(_take_pending_events())` on every tick frame; once the tick no longer runs (`_filter.stopped`: the solver is lost or refused its table, the log says "liquids stopped: press R to reset"), `CellTick.pending` grows by every painted cell and every spigot event until R, and `LiquidLayer.bytes_of(tick.bridge.readback)` is encoded again every tick frame of a readback that cannot change. The controller's ruling (R476): **the sandbox's form**: in `_run_tick`, while `_filter.stopped`, take the pending events, drop them and return, before `tick.run_tick()` (the stop is until R: nothing is lost that would have been applied). `CellTick`'s contract for inputs is not changed. The sandbox does not load in a script run, so the lines are held by reading: say so in the matrix (the row that lists the sandbox's lines held by reading, D3) and in the method's comment. Check by reading that the first stopped tick still logs its two lines (the "did not run" line and the stop line come from the tick frame that sets `stopped`, before your early return can fire).

### C. The tick that loses the solver in its apply says so in that tick (carried Q1 and U3; ruling R160)

Today a tick whose apply (or mask) is refused its proof and loses the solver says nothing in its own `messages`; the loss shows one tick late, when the next tick's readback finds the solver unusable (`CellTick.run_tick`, `src/cells/cell_tick.gd:239-240`, 262-263; `LiquidBridge.apply`). The rule: **behind `bridge.apply(...)` the tick asks `solver.unusable()` once; if it gives a reason, the tick appends one message in its own tick** naming the tick and the reason (your words; the form must be one `TickMessageFilter` can tell: see below). Nothing else of the tick changes (its passes have run; the books are as they are).

- `TickMessageFilter` (`src/cells/tick_message_filter.gd`) sets `stopped` and logs its stop line on a line of a tick that did not run. It must do the same, once, on the new line (a second pattern beside `DID_NOT_RUN`, or one pattern both lines share: your choice), so the sandbox stops driving the solver in the tick of the loss and not one tick late. The line of the next tick ("did not run") must then not log a second stop line (the filter's "once").
- Tests: over the stub solver (`tests/unit/stub_liquid_solver.gd`; `tests/unit/test_liquid_lost.gd` shows how a tick over the stub is pinned): a stub that turns unusable inside its `apply` (add the smallest switch to the stub if none exists) gives the tick's messages exactly the new line, in that tick; a stub that stays usable gives no such line (the existing pins of a tick's messages and of the stub's call list must still pass: if the new `unusable()` call adds an entry to the stub's call log that `lost_stub_hands_the_readbacks_laid` or another test pins, update that pin by hand and say so: the call list of a tick is then `unusable`, `readback`, `set_obstacles`, `apply`, `unusable`). And in `tests/unit/test_tick_message_filter.gd`: the new line stops the filter once, with the stop line, and a following "did not run" line adds nothing. Each red under its break.
- The review's M1 (an apply the GPU solver refuses on its arguments, `src/liquids/liquid_gpu_solver.gd:798-801`) is **left**: do not touch the GPU solver.
- The matrix: a row (or the existing row of the lost solver's messages) names the new tests.

### D. The designs' sentences (queued by the audit: rulings R471, R473; the review's Z1, Z2, Z3, Y1)

Each as a dated amendment in Task 24a's form (the original sentence stays where the form keeps it; the amendment says what is built, with the file and the commit or ruling where one exists; each document's status line names its amended sections). The core design is `docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md`, the liquids design `docs/superpowers/specs/2026-11-02-liquids-design.md`. The evidence for the first four is in `task-24b-report.md` (its section on where the design and the code differ) and `task-24b-review.md`, beside this file: read them before writing.

1. Core 6.7: "chunks containing solver-owned portions count as changed": the build marks a cell only where its portions or its energy change, and is not made where it would be the identity (the bridge's identity skip).
2. Core 6.7: the handoffs "visit active chunks only": `handoff_pass.gd` walks every cell holding a liquid-owned portion unless the liquid rests, and every settled cell.
3. Core 4.3: push-gas-first for a seventh portion is the stamp-in's rule; the liquid build logs the refusal and keeps the portion in the solver (liquids 7.4, step 3).
4. The shorthand "no liquid in the open cell above" in liquids 6.1, stage 15 (line 153) and in core 6.5.6's amendment: the rule (liquids 7.5 as amended; `src/liquids/twin/stage_surface.gd:9-12`) is the cell above open and its `fill_liquid` under `LIQ_MIN_Q`.
5. Liquids section 3 (line 57): `CellsSandbox.TICK_FRAMES` is `SandboxCadence.TICK_FRAMES` since `a24685d` (`src/cells/sandbox_cadence.gd`).
6. Liquids 7.3 (line 255): "the share exact and the partition summing to it, which the twin asserts": the twin's `_set_energy` (`src/liquids/twin/stage_apply.gd`) asserts a figure of 0 or more and a live lowest index; the sum holds by construction (the remainder goes to the lowest live index) and `apply_set_energy_partition` checks it. A sentence; no assert is added.
7. Core 13.3 (line 496): "water jet on a sand pile: the pile loses at least 10 cells in 5 s and sediment deposits downstream". Read by no test and not met as measured on 2026-12-27 on the twin (`tests/perf/liquids/jet/jet-probe-report.md`, commit `6a4af65`): the erosion law's own requests take at most 2.440 cells in 5 s (the sandbox's spigot straight down on a flat bed two rows deep), 0.040 at best on a heap, 0.141 on the wash scene of record; counted as sand gone from the pile by any cause, a sloped bank struck by the stream loses 11.003 and 15.360 cells (the face slides into the water, set off by the erosion's bites). The amendment states those figures and the record's path and says, in these words: **"told to the owner on 2026-12-27, not yet decided by the owner"** (the choice put: a known limit, the figure retired for the liquids design's scenario 5, or a change of what the erosion law reads). Do not write that it is accepted, and do not change the figure. The matrix gets a row for the line (no test; the record's path; with the owner).

### E. Two stale comments and one row (the review's M9, M4, M8)

- `src/liquids/liquid_solver.gd:13-16`: the interface's header speaks of tasks to come ("the twin of this task leaves readback, save, load, prepare_layer and layer_bytes to the plan's Tasks 10 and 23", "the GPU solver (plan Tasks 17 to 22)"): say what is so at the head. Comment lines alone: prove it (`diff <(git show c50c3cf:src/liquids/liquid_solver.gd | grep -v '^[[:space:]]*#') <(grep -v '^[[:space:]]*#' src/liquids/liquid_solver.gd)` prints nothing).
- `tests/unit/test_liquid_boundary.gd:1531`: "Its relief is the density correction's, not the merge's": the density correction left the solver with the settling plan; say what relieves it at the head (read the settle stage's role before writing; if you cannot tell, write the sentence in the past tense and say so in the report).
- `tests/COVERAGE.md`: core 13.3's line "fps under load as today" (core design, line 500) has no row: add one (no test; the liquids' frame figures are `tests/perf/liquids/REPORT.md`'s; the gate G6 recorded unmet).

### F. Three record scripts without the entry guard (the review's M6)

`tests/perf/liquids/settling_spikes/playtest-1/pour_probe.gd`, `tests/perf/liquids/settling/diagnosis/pump/pincheck/pin_check.gd` and `front_check.gd` beside it each `extends SceneTree` and carry no refusal of a bare `-d` run (`tests/unit/test_entry_guard.gd` skips a directory that holds a `.gdignore`). Add to each the guard its siblings carry (read `tests/perf/liquids/scenarios_96_twin.gd`'s `_process` for the form that fits a script with `_process`, or a runner's `_init` form; nothing else of the scripts changes). Do not change the entry guard test's walk.

### Not in this dispatch

The review's M1, M2, M3, M5, M7 (`@warning_ignore` in `src/main.gd`: the owner's to rule on); everything the review's table leaves; Task 22c; any change of a stage's text. If the reviewer's second pass (running now, on stages you do not touch) finds something for you, the controller sends it as an addendum.

## Gates (run them yourself; say the totals)

1. `timeout 1800 godot --headless --import --path . < /dev/null`: no `ERROR` line.
2. `GODOT_SAFE_TIMEOUT=3000 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null`: every test passes, no `[FAIL]`, no `WARNING`, the wrapper's "no script error"; say the count (1 074 at the base, plus what you add).
3. `GODOT_SAFE_TIMEOUT=3000 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd < /dev/null`: 12 run, 1 passed, 0 failed, 11 skipped as at the base.
4. `git diff --stat c50c3cf HEAD -- src/shaders data` prints nothing; `project.godot` not staged.

Logs under `.superpowers/sdd/2026-11-02-liquids-integer-solver/final-fix-logs/`.

## Git and the report

Two commits, each staged by path, each ending with your two attribution lines:

1. `fix(cells): the hash folds the bridge's carried rows, the tick says a solver lost in its apply, a stopped sandbox drops its inputs (the liquids plan's final review)`: items A (code, tests, matrix), B, C, E's comments and row, F.
2. `docs(liquids): the designs say what is built: the fold of the carried rows, six sentences the audit found, the jet's figure as measured (the liquids plan's final review)`: items A's amendment and D.

Write `.superpowers/sdd/2026-11-02-liquids-integer-solver/final-fix-report.md`: for each item: what changed (file and lines), the test or clause with its hand derivation, the red run's figures (expected and got) and the mutation, the row before and after; for D each sentence before and after; what you did not do and why; the gates' totals. Then answer in at most 10 lines: Status (DONE, DONE_WITH_CONCERNS, NEEDS_CONTEXT or BLOCKED), the two commits, each item in a word, the unit totals and the wrapper's last line, your concerns.
