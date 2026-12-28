# The liquids plan's final fix dispatch: report (2026-12-27)

Base `c50c3cf`, branch `feature/liquids`. Commits: `6d11011` (fix(cells): items A code/tests/matrix, B, C, E, F, G) and
`0dc9f5b` (docs(liquids): A's amendment and D). `project.godot` (the owner's editor line) was never staged. No subagent. No
Godot process but my own, each headless, time-limited, stdin from `/dev/null`; every `-d` run through `tests/godot_safe.sh`.
Logs: `final-fix-logs/` beside this file (gate runs `gate1_*`, `gate2_*`; mutations `mut_*`; single suites `suite_*`; the
scratch runner `run_one.gd`, the mutation driver `mutate.py`, `gates.sh`, `suites.sh`).

## A. The state hash folds the bridge's carried rows (I1)

**Form chosen: a second function beside `fold_waiting`**, `LiquidBridge.fold_carried(h)`, chained behind it:
`CellTick.state_hash` returns `bridge.fold_carried(bridge.fold_waiting(fnv1a64(world_hash, solver_hash)))`.

- `src/cells/liquid_bridge.gd`: new `const CARRIED_MARK := -1` (lines 403-406, above the members); header paragraph on
  what is folded (345-349); `fold_carried` (1031-1059): returns `h` while `carried_over` is empty, else folds
  `CARRIED_MARK` and each row's `cell, substance, kind, amount, energy` in list order.
- **How the lists are kept apart:** what waits always begins with `waiting_first` (>= 0) and each entry with a cell (>= 0);
  the mark (-1) stands where one of those would. So the word sequences differ: one row waiting / none carried folds
  `[wf, row]`, one carried / none waiting `[-1, row]` (same length, differ in one word: provably different hashes, since
  `x -> (x ^ v) * P` is a bijection in x and in v); one waiting + one carried folds `[wf, row, -1, row]`, two waiting
  `[wf, row, row]` (without the mark these two are the same words). Asserted in the test (both pairs).
- `src/cells/cell_tick.gd`: `state_hash` (line 336) and its comment (319-330).
- Replicas of the hash formula updated to match (formulas, not pins): `tests/integration/liquids/liquid_scenarios_96.gd`
  `hash_of` (319-326; it is held equal to `t.state_hash()` at each scene's last tick) and `tests/unit/test_liquid_lost.gd:215`
  (`lost_tick_without_a_readback_changes_nothing`: its standing tick carries a steam row, line 100, so the head's replica
  would differ from the new `state_hash`; comment and message updated, 168-170, 222).
- **Test** `bridge_carried_rows_hashed` (`tests/unit/test_liquid_bridge.gd:2487-2567`), on `_carried_scene` at tick 0's
  hash point. Hand derivation (in its comment): the row is `[50, 5, 1, 131_072, 5000]` (cell (2,6) of the 8-wide world is
  6*8+2 = 50; steam id 5; KIND_GAS 1; ONE/8 = 2^20/8 = 131_072). Clauses: the hash with the row, with amount 131_073, with
  the list emptied: three different numbers; the emptied one equals the head's form
  `fold_waiting(fnv1a64(world, solver))`; row waiting alone != row carried alone; row waiting+carried != row waiting twice;
  lists restored hash as the first; `L.loaded(...)` copy hashes as the first and carries the row; books ok.
  Green: `-8721454714906607857` with the row, `-8723818664907072282` raised, `6040508625644546964` emptied = head's form.
- **Red runs** (each through the wrapper, "no script error", the file restored byte for byte by `mutate.py`):
  - a1, fold left out (`fold_carried` returns h): FAIL, the three hashes all `6040508625644546964`; also waiting-and-carried
    = waiting-alone.
  - a2, mark left out: FAIL, waiting-and-carried `-8178962095916145284` = waiting-twice `-8178962095916145284`.
  - a3, amount left out of the row's words: FAIL, with-row = raised = `5114681069223027877`.
  - a4, mark folded for an empty list: FAIL, emptied `6089557078166516177` against the head's `6040508625644546964`.
- No pinned unit hash moved: the whole unit suite passes (gate 2). The 96x72 pins are the controller's detector run (not
  run by me).
- **Matrix** D8, row P7: before "`CellTick.state_hash` folds the world's with the solver's and, only while something
  waits, the waiting entries; ... a tick over the stub solver calls exactly `unusable`, `readback`, `set_obstacles`,
  `apply`"; after: adds "then, only while a row is carried ..., the mark `LiquidBridge.CARRIED_MARK` and the carried rows'
  five words each: [the clauses of the test]", the stub's call list ends with `unusable`, and the test list names
  `bridge_carried_rows_hashed`.
- **Design** (commit 2): liquids design section 8, a new "Amended 2026-12-27 (the liquids plan's final review, its finding
  I1; ruling R476; `6d11011`)" paragraph behind the existing P7 amendment: what is folded, why (matter held in neither side
  at the hash point; follows from nothing hashed; R108's reason), the mark and why, nothing folded for an empty list, the
  test. The status line names the final review's amendments in sections 3, 6.1, 7.3 and 8.

## B. A stopped sandbox drops its inputs (I2)

- `src/cells/cells_sandbox.gd` `_run_tick` (259-271): `if _filter.stopped: _take_pending_events(); return` before
  `tick.apply_inputs(...)`, with a comment saying why (R476), that the frame that sets `stopped` ran its tick and logged
  before the test can fire, and that it is held by reading (COVERAGE D3). The class header (41-45) says it too.
- Checked by reading: `stopped` is set only inside `_filter.lines_of(tick.messages, ...)`, which runs after `tick.run_tick()`
  in the same `_run_tick`; the early return is at the top of the next tick frame. So the first stopped tick frame runs, its
  "did not run" (or, now, "lost its solver in its apply") line and `STOPPED_LINE` are logged, and only later frames drop.
  `_run_frame_substeps` already refuses while stopped. `CellTick`'s input contract is unchanged.
- Not covered (said, not changed): the B key's burner event calls `tick.apply_inputs` directly from `_unhandled_input`, so
  while stopped each B press still appends one event to `CellTick.pending` (bounded by key presses; outside the brief's
  form, which is `_run_tick`).
- **Matrix** D3, row "3, timing (fix round 1 of Task 24b ...)": before it ended "... calls `step` and `reset`: read, not run
  (the sandbox cannot load in a script run)"; after it adds "Read, not run, too (... I2; ruling R476): once its
  `TickMessageFilter` says the liquids stopped, `CellsSandbox._run_tick` takes the frame's pending events, drops them and
  returns before `run_tick` ...; the frame that sets `stopped` has run its tick and logged its two lines before the test can
  fire".

## C. The tick that loses the solver in its apply says so in that tick (Q1, U3; R160)

- `src/cells/cell_tick.gd`: `const LOST_IN_APPLY := " lost its solver in its apply: "` (110-114); in `run_tick` behind
  `bridge.apply` and its timestamp (279-282): `if solver != null: var lost_in_apply := solver.unusable(); if != "":
  messages.append("tick %d%s%s" % [tick_index, LOST_IN_APPLY, lost_in_apply])`. Outside the timings. Class header (81-88)
  and `run_tick`'s comment (242-244) say it. The interface's `unusable` comment (`src/liquids/liquid_solver.gd:62-67`) says
  the tick asks once behind the apply.
- `src/cells/tick_message_filter.gd`: **form chosen: a second pattern beside `DID_NOT_RUN`** in the one branch:
  `line.contains(DID_NOT_RUN) or line.contains(CellTick.LOST_IN_APPLY)` (line 35), so whichever comes first logs the line
  with `STOPPED_LINE` and sets `stopped`; later lines of either kind log nothing (header 11-18, `stopped`'s comment 24).
- `tests/unit/stub_liquid_solver.gd`: `var why_behind_apply := ""` (67-71); `apply` sets `why` from it after counting.
- **Tests:**
  - `lost_in_the_apply_said_in_its_tick` (`tests/unit/test_liquid_lost.gd:753-823`; const `LOST_IN_APPLY_LINE` at 50-51):
    4x4 world, stub with one readback laid and `why_behind_apply`: messages exactly
    `["tick 0 lost its solver in its apply: the solver is lost: in apply, the proof of the edits was refused"]`, calls
    `[unusable, readback, set_obstacles, apply, unusable]`, tick_index 1, cell 5 holds `[water, ONE/4]`; a fresh filter logs
    `[line, STOPPED_LINE]` and is stopped after that tick; the next tick says `tick 1 did not run: <same words>`, asks
    `[unusable]` alone, stays at 1, the filter logs nothing; a usable stub's tick says nothing and calls the same five.
  - `message_filter_stopped_by_a_loss_in_the_apply` (`tests/unit/test_tick_message_filter.gd:74-111`): at 1000 the loss
    line gives `[line, "liquids stopped: press R to reset"]`, stopped; the next tick's "did not run" at 1100 gives `[]`; the
    loss line again at 60 000 gives `[]`; another shape at 61 000 is logged; a filter fed the loss line alone is stopped;
    the line formed from `CellTick.LOST_IN_APPLY` is the line tested.
  - Pin updated by hand: `lost_stub_hands_the_readbacks_laid` (`test_liquid_lost.gd:705-708, 746-747`): the tick's call
    list `[unusable, readback, set_obstacles, apply]` is now `[..., apply, unusable]` (comment and message too). No other
    stub call-list pin changed (`layer_pacer_order` and `liquid_frame_cadence` drive the stub without `run_tick`).
- **Red runs:**
  - c1, question left out (`if false:`): `lost_in_the_apply_said_in_its_tick` FAIL, first tick said `[]`, logged `[]`; the
    next tick's line logged with the stop line (one tick late).
  - c2, the question asked before the apply: FAIL in both `lost_in_the_apply_said_in_its_tick` (said `[]`, calls
    `[unusable, readback, unusable, set_obstacles, apply]`) and `lost_stub_hands_the_readbacks_laid`.
  - c3, filter with `DID_NOT_RUN` alone: `message_filter_stopped_by_a_loss_in_the_apply` FAIL (first call logged the line
    without the stop line, the "did not run" line then logged its own stop line, stopped-after-first false); c3b, same break
    on the lost suite: `lost_in_the_apply_said_in_its_tick` FAIL (logged `[line]` only).
- M1 left; the GPU solver untouched.
- **Matrix** D3, row "3, amended (R140): the tick that does not run": the behaviour gains "A tick that runs and loses its
  solver in its apply says so in its own tick (ruling R160; ...): ... appends "tick N lost its solver in its apply: " and the
  reason, so the stub's calls of a tick are `unusable`, `readback`, `set_obstacles`, `apply`, `unusable`; the sandbox's filter
  stops on that line ..., once, and the next tick's "did not run" adds nothing"; tests gain `lost_in_the_apply_said_in_its_tick`,
  `message_filter_stopped`, `message_filter_stopped_by_a_loss_in_the_apply`.

## D. The designs' sentences (commit 2)

Each a new paragraph "Amended 2026-12-27 (the liquids plan's final review; ruling ...)" beside its clause; the original
sentence stays. Status lines: the core design's now ends its 2026-12-27 list with "and on the same date by the liquids plan's
final review (rulings R471, R473 and R476: sections 4.3, 6.5.6, 6.7 and 13.3, each a dated paragraph at its clause)"; the
liquids design's names "the liquids plan's final review's of the same date in sections 3, 6.1, 7.3 and 8 (rulings R471, R473
and R476)" and its list of the core's amended sections gains 6.7 and 13.3.

1. Core 6.7, before: "Chunks containing stamped bodies or solver-owned portions count as changed." After (new paragraph
   under 6.7): not built; the build marks a cell (`ChunkSleep.mark_cell`) only where its portions or energy change, and is not
   made where it would be the identity (`LiquidBridge._build_is_identity`); the skip is exact by P5
   (`passes_skip_unchanged_liquid_chunks`); Task 22b `dcabe8e`, `4db8554`, R132; stamped bodies are the body design's.
2. Core 6.7, before: "Powder, gas, chemistry, handoffs and eviction visit active chunks only." After (second paragraph):
   `HandoffPass.run` walks every cell holding a liquid-owned portion unless the liquid rests (`LiquidBridge.rests`), and every
   settled cell, whatever its chunk (`rest_mask_follows_an_erosion_in_a_chunk_asleep`); chemistry not built, eviction the
   body design's.
3. Core 4.3, before: "A seventh distinct portion at stamp-in first pushes the cell's atmosphere gas to the neighbour with
   most room. ..." After: the rule is the stamp-in's, a body's (section 8.2), not built; the liquid build does not push gas
   aside: a slot, overflow entry or escaped portion with no slot is logged ("tick build: cell N has no slot for <substance>")
   and booked as handed, a liquid one kept in the solver's particles, an escaped one in the carried rows (liquids 7.4 step 3
   as amended; `_add_liquid`, `_add_gas`).
4. Liquids 6.1 stage 15 and core 6.5.6's amendment, before: "with no liquid in the open cell above". After (one paragraph in
   each): shorthand of liquids 7.5 as amended, the rule built (`LiqSurface`, `stage_surface.gd`, `liq_surface.glsl`): the cell
   above open with `fill_liquid` under `LIQ_MIN_Q` (it may hold liquid under an eighth), or an obstacle over a cell whose
   `fill_all` is under `FLUID_FILL_Q`; the top row counts the sky as open.
5. Liquids section 3, before: "`CellsSandbox.TICK_FRAMES` 6". After: reads `SandboxCadence.TICK_FRAMES` 6
   (`src/cells/sandbox_cadence.gd`) since `a24685d` (R469), with what `SandboxCadence` owns and `liquid_frame_cadence`.
6. Liquids 7.3, before: "the share is exact on the cell world's side and the partition sums to it exactly on the solver's;
   the twin asserts both". After: the share is exact by `energy_share` and asserted nowhere; `LiqApply._set_energy` asserts
   the figure is 0 or more and that a figure above 0 has a live lowest index; the sum holds by construction (floors, the
   remainder to the lowest live index) and `apply_set_energy_partition` checks it; no assert added.
7. Core 13.3, before: "water jet on a sand pile: the pile loses at least 10 cells in 5 s and sediment deposits downstream".
   After (paragraph behind the list): read by no test, not met as measured on 2026-12-27 on the twin; 2.440 cells at most by
   the erosion law's own requests (sandbox spigot straight down on a flat bed two rows deep), 0.040 at best on a heap, 0.141
   on the wash scene of record; by any cause a sloped bank loses 11.003 and 15.360 cells (the face slides, set off by the
   erosion's bites); record `tests/perf/liquids/jet/jet-probe-report.md`, `6a4af65`; "told to the owner on 2026-12-27, not
   yet decided by the owner" with the three choices. The figure is not changed and nothing says it is accepted.
   **Matrix**: a new 13.3 row before "sand poured on water" with those figures, tests "no test; the record ... (`6a4af65`)",
   status `with the owner (no test)` (a status I added to the header's list, with one line defining it).

## E. Two stale comments and one row

- `src/liquids/liquid_solver.gd:6-16`: now names the GPU solver as `LiquidGpuSolver` (`src/liquids/liquid_gpu_solver.gd`,
  stages under `src/shaders/liquids`), says both solvers implement every method (checked: all 17 methods defined in both),
  and drops "the twin of this task leaves ... to the plan's Tasks 10 and 23". Proof:
  `diff <(git show c50c3cf:src/liquids/liquid_solver.gd | grep -v '^[[:space:]]*#') <(grep -v '^[[:space:]]*#' src/liquids/liquid_solver.gd)`
  prints nothing (exit 0).
- `tests/unit/test_liquid_boundary.gd:1531-1534`: "Its relief is the density correction's, not the merge's" now "Its relief
  is not the merge's: since the settling plan's Task 14 it is the settle stage's (stage 14b's compression term,
  LiqSettlePotential, relieves an over-full cell; the density correction that relieved it before left the solver then,
  LiqDivergence's header)". Read from `stage_divergence.gd:14-27` ("stage 14b's compression term relieves an over-full cell")
  and `settle_potential.gd:18`.
- `tests/COVERAGE.md`, core 13.3: new row "fps under load as today": no test; `tests/perf/liquids/REPORT.md` (the G6 probe);
  G6 recorded unmet (pointing to D9's "T7, G6" row); status `probe (perf)`.
- The matrix's Run line: 1 074 -> 1 077.

## F. Three record scripts without the entry guard

`tests/perf/liquids/settling_spikes/playtest-1/pour_probe.gd:19-22`,
`tests/perf/liquids/settling/diagnosis/pump/pincheck/pin_check.gd:9-12` and `front_check.gd:9-12`: the runner's `_init`
guard (`if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1": print("REFUSED: ..."); quit(2); return`)
as the first statement of `_init`, the line `test_entry_guard.gd`'s `GUARD` constant matches directly under the signature.
Nothing else changed; the entry guard test's walk unchanged (these sit under `.gdignore` and are still not walked). Not run
(they are records; a bare `-d` run is forbidden and a wrapped run would run the probe whole).

## G. The frame's header (addendum; second pass S1 to S5)

Each checked against the code before writing; all five are as the reviewer says.
- S1 (`liquid_gpu_frame.gd:109-111`): `non_state_rows` (572-582 at the base) is 7 rows + `LiquidApplyLayout.rows`' 5 = 12.
  Now "Twelve buffers beside the state's: the ten below and the liquid layer's two, LAYER_MERGE and LAYER (the paragraph on
  the liquid layer's two buffers, below)".
- S2 (98-104): `read_state`'s one caller is `_download` (`liquid_gpu_solver.gd:1080`), called by download_state (637), the
  hash (676), the save (696), the load (728) and the slow readback (1478); `write_state`'s one caller is the slow readback
  (1484); an upload uses `write_state_over` (607). Now names those callers, says the slow readback alone runs within a tick
  and alone calls `write_state`.
- S3 (216-217, 291-293; and `tests/integration/liquids/test_liquid_lost_read.gd:16-17`): `tests/perf/liquids/device_stall/`
  holds no REPORT.md (`call_timing.gd`, `settle_timing.gd`, `stall_probe.gd`); the record is `tests/perf/liquids/REPORT.md`
  ("Part 4: a write that waits" at its line 4861). Both now give that path.
- S4 (274-276): `liq_merge_escaped.glsl:107-114` stores `RB_NONCE` eighth in `head`. Now "among the first stores of the
  build's last dispatch (the header's, in the invocation of row 0)".
- S5: (a) 28: "The doors (write, read, record) and submit"; `submit` (922-928) takes no wait. (b) 147-152: the declared set
  (SET_DECLARED) and a second of one of three kinds: exchanged (SET_EXCHANGED, `liq_jacobi`), the layer's of each of the two
  merge files (SET_LAYER), and the stamp's stage's set a buffer (SEAL_FILE, `_make_seal_sets`); (c) 184-185: the layer's
  runs "go on a second uniform set of each, the plan's third kind of set (LiquidDispatchPlan.LAYER_SETS, SET_LAYER)".
  Checked in `liquid_dispatch_plan.gd:270-285` and `_make_stages`/`_make_seal_sets`.
- Comment lines alone, both files: the stripped-text diff against `c50c3cf` prints nothing for
  `src/liquids/liquid_gpu_frame.gd` and for `tests/integration/liquids/test_liquid_lost_read.gd` (exit 0 each).
  `liquid_gpu_solver.gd` untouched.

## What I did not do, and why

- M1, M2, M3, M5, M7, Task 22c, any stage text: out of the dispatch.
- The 96x72 twin runner and the windowed runner: the controller's (the brief and R476 (3), (4)).
- The B key's burner event while stopped (section B): outside `_run_tick`, left and said.
- No run of the three record scripts (F).

## Gates

All on the final tree (run `gate2`, after every edit; `gate1` was the same before item G and a sandbox comment):
1. `timeout 1800 godot --headless --import --path . < /dev/null`: exit 0, 0 `ERROR` lines (`final-fix-logs/gate2_import.log`).
2. Unit, through the wrapper under `-d`: `Total: 1077  Passed: 1077  Failed: 0` (1 074 at the base + 3:
   `bridge_carried_rows_hashed`, `lost_in_the_apply_said_in_its_tick`, `message_filter_stopped_by_a_loss_in_the_apply`),
   0 `[FAIL]`, 0 `WARNING`, last line `godot_safe: no script error (Godot's exit status 0).` (`gate2_unit.log`).
3. Integration headless, through the wrapper: `Total: 12  Passed: 1  Failed: 0  Skipped: 11`, `godot_safe: no script error`
   (`gate2_integration.log`).
4. `git diff --stat c50c3cf HEAD -- src/shaders data` prints nothing; `project.godot` is still ` M`, never staged; nothing
   staged after the two commits.

Every mutation run ended "godot_safe: no script error" with its test FAIL as listed above; no run was INVALID or STOPPED.

## Concerns

- The fold changes `CellTick.state_hash` and `run_tick` on every windowed scene's path: the windowed runner on both drivers
  and the controller's 96x72 detector run are the checks I did not make (by the brief).
- `liquid_scenarios_96.gd` `hash_of` (an integration helper) now folds the carried rows too, so that it stays equal to
  `t.state_hash()`; it moves no pin unless a scene carries a row at a hash point (the detector run's question).
- New matrix status `with the owner (no test)`, defined in the header; the controller may prefer another word.

## Second addendum (the re-check's M1 and M2; commit `afa0f48`)

Tests alone: `git diff --stat 0dc9f5b HEAD` names `tests/COVERAGE.md`, `tests/unit/test_liquid_bridge.gd` and
`tests/unit/test_tick_message_filter.gd` only. No new test name (the unit count stays 1 077). M3 (the B key) left.

- **M1**, `bridge_carried_rows_hashed` extended (what it held before is kept): (a) each of the row's five words (cell 50,
  substance 5, kind 1, amount 131 072, energy 5000) raised by one in turn, the others as laid, gives a hash other than the
  row's (five numbers, each compared with it); (b) a second carried row `{51, steam, KIND_GAS, 1000, 7}` beside the first
  hashes otherwise than the first row alone and otherwise than the second row alone.
  - Red, energy left out of `fold_carried`'s key list (`mut_h1.log`): the energy word raised hashes
    `4976063439231210685`, equal to the row's `4976063439231210685`. FAIL.
  - Red, the loop folding the first row alone (`carried_over.slice(0, 1)`, `mut_h2.log`): the two rows hash
    `-8721454714906607857`, equal to the first alone. FAIL.
- **M2**, `message_filter_stopped_by_a_loss_in_the_apply` extended: a fresh filter fed "tick 7: lost its solver" at 0 ms and
  "solver lost its solver in its apply: x" at 100 ms logs each alone (no stop line), and `stopped` stays false.
  - Red, the pattern loosened to `"lost its solver"` (`mut_h3.log`): the first line logged as
    `["tick 7: lost its solver", "liquids stopped: press R to reset"]`, stopped true. FAIL.
- Each mutation was run through the wrapper with the scratch runner on the one suite ("no script error"), and the file was
  restored byte for byte. `git diff --stat -- src` printed nothing after the three.
- Matrix: in D8 row P7, the test's description gains "each of the row's five words raised by one hashes otherwise than the
  row, a second carried row beside it hashes otherwise than either row alone". In D3 row R140, the description gains "a line
  that only resembles it (beginning "tick " with part of the words, or holding the words whole without beginning "tick ") is
  any line and stops nothing".
- Gates: import exit 0, 0 ERROR lines (`gate3_import.log`). Unit through the wrapper: `Total: 1077  Passed: 1077  Failed: 0`,
  0 `[FAIL]`, 0 `WARNING`, last line `godot_safe: no script error (Godot's exit status 0).` (`gate3_unit.log`).
  `project.godot` is not staged.
