# Scoped re-check of the liquids plan's final fix dispatch (2026-12-27)

Checked: base `c50c3cf`, head `0dc9f5b` (`6d11011` code/tests/matrix/comments, `0dc9f5b` designs), in a scratch copy
(`/private/tmp/claude-501/s/920716249564/scratchpad/final-fix-rc`, `git archive 0dc9f5b`, imported once: 0 ERROR). Nothing in the
checkout was changed. Every run: headless, under `-d`, through `tests/godot_safe.sh`, one Godot process of mine at a time,
timeout, stdin from `/dev/null`; each ended "godot_safe: no script error"; none INVALID or STOPPED. Notes, scripts, logs:
`.../scratchpad/final-fix-rc-notes/` (`mutate.sh`, `mut.log`, `mut-*.log`, `run_one.gd` copied from `rev24b-notes`).

**Addressed: I1 yes, I2 yes, the tick's line yes, the sentences 8 of 8, the comments and rows yes, the guards yes.**

## A. The fold of the carried rows

1. **Nothing carried, nothing waiting: the same number.** `fold_waiting` is untouched by the diff. `fold_carried(h)` returns `h`
   at once while `carried_over` is empty; `state_hash` is `fold_carried(fold_waiting(fnv1a64(world, solver)))`, so with
   nothing carried the value is `fold_waiting(...)` as at `c50c3cf`, and with nothing waiting either it is `fnv1a64(world,
   solver)`. With only something waiting, `fold_carried` is the identity, so the hash is as at the base. Without a solver
   `state_hash` still returns the world's alone. The test holds it: `emptied == head` where `head` is the base's form,
   computed in the test. (Run state: the implementer's unit run moved no pin, 1077 of 1077.)
2. **The two lists cannot be confused by the form.** What waits folds `waiting_first` (>= 0) then entries each starting with a cell
   (>= 0); the carried list folds `CARRIED_MARK` (-1) first. Row waiting alone folds `[wf, r]`, row carried alone `[-1, r]`:
   same length, differ in the first word only, and `x -> (x ^ v) * P` is a bijection of the word for a given state, so the two
   hashes differ for certain (given the same h before). A waiting row plus a carried row folds `[wf, r, -1, r]` (12 words), two
   waiting `[wf, r, r]` (11 words); two carried `[-1, r1, r2]` (11 words) against one waiting plus one carried
   `[wf, r1, -1, r2]` (12 words). The mark is what makes the last pairs differ; without it `[wf, r, r]` is the same words for
   "waiting + carried" and "two waiting" (shown red by mutation a2 below). Different lengths collide only by 64-bit chance,
   as any fold of different word strings; the entries are five words each and aligned from the first word, so a -1 can only
   stand where a list begins. No collision shown.
3. **The test clause** `bridge_carried_rows_hashed` (`tests/unit/test_liquid_bridge.gd:2487-2567`): its relations are by hand
   (the row is `[50, 5, 1, 131072, 5000]`: cell (2,6) of the 8-wide world is 6*8+2 = 50; steam 5; KIND_GAS 1; ONE/8 =
   131072), three hashes differ, the emptied one equals the head's form, waiting-alone != carried, waiting+carried !=
   waiting-twice, restored = first, loaded = first. The hash values themselves cannot be by hand and are not asserted as
   numbers: only relations. Mutations run (suite `test_liquid_bridge.gd` alone, 31 results):

   | mutation (one edit with perl; file restored, `cmp` equal to `git show 0dc9f5b:`) | result |
   |---|---|
   | a1: fold left out (`if carried_over.is_empty() or not carried_over.is_empty(): return h`) | **RED** `bridge_carried_rows_hashed`: with the row, raised and emptied all `6040508625644546964`; 1 of 31 failed |
   | a2: the mark not folded (`h = FixedMath.fnv1a64(h, CARRIED_MARK)` -> `pass`) | **RED**: waiting+carried equals waiting-twice (`-8178962095916145284` in the text of the failure), the first three differ (`3843795029955324788`, `3846158979955789213`, `6040508625644546964`); 1 of 31 |
   | a3 (mine): only the first carried row folded (`carried_over.slice(0, 1)`) | **NOT caught** (31 of 31 pass) |
   | a4 (mine): the row's `energy` word left out of the fold | **NOT caught** (31 of 31 pass) |

   The two that survive are gaps in the clause, not in the code: the fixture carries one row and the test varies its amount
   alone, so a row's energy, and the order and count of rows, are not held (Minor M1).
4. **Save and load.** `load` copies `carried_over` from the data (deep copy) and the test's `L.loaded(...)` copy hashes as the
   saved tick (`loaded == with_row`) and carries the same row. Read `load` (lines 1073-1106): the list is restored before any
   hash is asked; `fold_carried` reads only `carried_over`. Yes.
5. **Comments.** The bridge's header (342-349) says the carried rows are folded behind what waits, and nothing for an empty list;
   `CellTick.state_hash`'s comment (316-330) says both lists, and that a solver that cannot hash gives the world's hash folded
   with 0, with what waits and with what is carried. True of the code. The replicas (`liquid_scenarios_96.gd` `hash_of`;
   `test_liquid_lost.gd:215`) follow the formula; no other replica of the formula exists under `src` or `tests` (grep of
   `fold_waiting`).

## B. The stopped sandbox (by reading)

`CellsSandbox._run_tick` now begins with `if _filter.stopped: _take_pending_events(); return`. `_filter.stopped` is set only by
`_filter.lines_of(tick.messages, ...)`, which runs after `tick.run_tick()` in the same `_run_tick`; so the frame that sets it
has run its tick and logged its two lines (the line and `STOPPED_LINE`); only the next tick frame drops. After it, `run_tick`
is not called, `apply_inputs` is not called, `CellTick.pending` does not grow, and `LiquidLayer.bytes_of(readback)` is not
encoded. Skipped on that road: `perf.report` of the tick's timings, `renderer.update_cells`, `renderer.update_liquid` of the
readback. Nothing of those changes while the tick does not run, so nothing that should run is skipped (the frame's cadence
substeps already refuse while stopped, `_run_frame_substeps`; `_draw_layer` is the cadence's own and is not on this road;
`_show_figures` runs from `_physics_process`). `_take_pending_events` clears `_pending_powder`, `_pending_gas`, `_pending_liquid`
and `_spigot_due`, so the sandbox's dictionaries do not grow either. `R` -> `_reset` builds a new world, tick, solver, filter
(`stopped` false), cadence, layer pacer, and clears the pending dictionaries: unchanged and complete. Not covered, as the
implementer said: the B key's `tick.apply_inputs` from `_unhandled_input` still appends one event per key press while stopped
(bounded by presses; Minor M3, a note).

## C. The tick's line in the tick of the loss

1. `run_tick`: behind `bridge.apply(...)` and its timestamp, with a solver, one `solver.unusable()`; a reason appends exactly one
   `"tick %d lost its solver in its apply: %s"`; usable appends nothing. Over the stub: `lost_in_the_apply_said_in_its_tick`
   pins the one line, the call list `[unusable, readback, set_obstacles, apply, unusable]`, tick 1, the next tick's
   "did not run" line, and the usable stub's silent tick.
2. The new ask is inside `if solver != null`, once per tick that runs; the early return of a tick that did not run is before it
   (so that tick still asks once, at its top, as before). The call list pin of `lost_stub_hands_the_readbacks_laid` was moved by
   hand to end with `unusable` (right: one more call at the end of the tick); no other pin moved (the unit run is green).
3. The filter: one branch `line.begins_with("tick ") and (contains(DID_NOT_RUN) or contains(CellTick.LOST_IN_APPLY))`, set once;
   test `message_filter_stopped_by_a_loss_in_the_apply` (the loss line stops with the stop line; "did not run" after adds
   nothing; the loss line again at 60 000 adds nothing; another shape is windowed as before). Mutations:

   | mutation | result |
   |---|---|
   | c1: the new message left out of `run_tick` (`if lost_in_apply == "never":`), suite `test_liquid_lost.gd` (12) | **RED** `lost_in_the_apply_said_in_its_tick`: said `[]`, logged `[]`, not stopped |
   | c2: the filter's new pattern left out, suite `test_tick_message_filter.gd` (3) | **RED** `message_filter_stopped_by_a_loss_in_the_apply`: the loss line logged alone, the "did not run" line logs its own stop line |
   | c3: same, on `test_liquid_lost.gd` | **RED** the same loss test: logged `[line]` without the stop line |
   | c4 (mine): the pattern loosened to `contains("lost its solver")` | **NOT caught** (3 of 3 pass) |

   c4 is the brief's "a line that merely resembles the new one does not stop it": no clause feeds the filter a resembling line
   (Minor M2).
4. On the GPU solver `unusable()` reads `_table_fault`, `_frame.available()` (`_rd != null`), `_lost`, `_range_fault`,
   `_scalars_fault`: fields alone, no device read. The twin and the stub answer from fields too. Yes.

## D. The designs

All present in the form the documents use, each a new paragraph after its clause ("Amended 2026-12-27 (the liquids plan's
final review; ruling ...)"); the `-U0` diff of `docs/` has no deleted line but the two status lines (each now naming the new
sections: core 4.3, 6.5.6, 6.7, 13.3; liquids 3, 6.1, 7.3, 8, and the core's list gains 6.7 and 13.3); nothing else changed.
Truth against the code at `0dc9f5b` (each opened):

1. core 6.7, chunks marked: `_build_is_identity`, `sleep.mark_cell` in `liquid_bridge.gd`; tests `passes_skip_unchanged_liquid_chunks`
   exists; `dcabe8e`, `4db8554` exist. True.
2. core 6.7, handoffs: `handoff_pass.gd` walks unless `bridge.rests(sleep)` (line 153); `rest_mask_follows_an_erosion_in_a_chunk_asleep`
   exists. True.
3. core 4.3: the refusal line "tick build: cell %d has no slot for %s" is at `liquid_bridge.gd:1700`; carried rows are
   added first at the next build (654-655). True.
4. liquids 6.1 stage 15 and core 6.5.6: `stage_surface.gd:9-17`, `:60`, `:75-84`: above open and `fill_liquid < LIQ_MIN_Q`, or an
   obstacle over a cell with `fill_all < FLUID_FILL_Q`, top row counts open. True.
5. liquids 3: `SandboxCadence.TICK_FRAMES` 6, `SUBSTEPS_PER_FRAME` = 12 / 6 = 2, `liquid_frame_cadence`; `a24685d` exists. True.
6. liquids 7.3: `_set_energy` (`stage_apply.gd:268-293`) asserts `energy >= 0` and `lowest >= 0 or energy == 0`; floors, the remainder to
   the lowest live index; `apply_set_energy_partition` exists. True.
7. core 13.3 jet: figures 2.440, 0.040, 0.141, 11.003, 15.360 all appear in `jet-probe-report.md` (rows E3, C4 / C5, A); record path
   exists; `6a4af65` exists; the line reads "told to the owner on 2026-12-27, not yet decided by the owner" and the added
   lines of the docs contain no "accepted". The figure is unchanged.
8. liquids 8 (I1): the amendment says what `fold_carried` does, the mark -1, nothing folded for an empty list, the test name.
   True of the code.

## E, F, G

- `liquid_solver.gd`, `liquid_gpu_frame.gd`, `test_liquid_lost_read.gd`, `test_liquid_boundary.gd`: the comment-stripped diff
  against `c50c3cf` (`grep -v '^[[:space:]]*#'` of both) prints nothing for each (exit 0). Item G's sentences, each true: S1
  `non_state_rows` has 7 rows + `LiquidApplyLayout.rows` 5 = 12 (the "ten" is five state-less + five apply buffers, plus the
  layer's two); S2 `read_state`'s one caller is `LiquidGpuSolver._download` (called by download_state, state_hash, save, load,
  readback) and `write_state`'s one caller is the slow readback (1484), an upload uses `write_state_over` (607); S3 `device_stall/`
  holds no REPORT.md, the record is `tests/perf/liquids/REPORT.md` (exists); S4 `liq_merge_escaped.glsl` `head` stores
  `RB_NONCE` among the first stores, in the invocation of row 0; S5 `submit()` takes no wait; the set kinds match
  `_make_stages` / `LiquidDispatchPlan`. `liquid_solver.gd`'s header says both solvers implement every method, true (all methods in
  both). `test_liquid_boundary.gd`'s corrected comment: stage 14b's compression term in `stage_divergence.gd` / `settle_potential.gd`
  relieves an over-full cell; true by the implementer's cited lines and the settling plan.
- `tests/COVERAGE.md`: the new rows (the fold's clause in P7, the tick's line, the sandbox's lines read not run in D3, the jet's
  line with the new status `with the owner (no test)` defined in the header, "fps under load as today" naming
  `tests/perf/liquids/REPORT.md` and D9's "T7, G6" row, which exists at line 1140): each true; every named test exists
  (`bridge_carried_rows_hashed`, `lost_in_the_apply_said_in_its_tick`, `message_filter_stopped`,
  `message_filter_stopped_by_a_loss_in_the_apply`). Run line 1 077 = the log's total.
- The three record scripts: each has exactly the four lines of the siblings' form (`bridge_probe.gd:77-81`: the `EngineDebugger`
  test, print, `quit(2)`, `return`) as the first statement of `_init`, which matches `test_entry_guard.gd`'s `GUARD`; numstat
  4 added, 0 removed in each. Nothing else changed.
- Nothing else moved: `git diff --stat c50c3cf 0dc9f5b` lists 19 files, each tied to an item; nothing under `src/shaders` or `data`;
  `liquid_gpu_solver.gd` untouched; no `@warning_ignore` added (grep of the added lines); `project.godot` in neither
  commit (still ` M` in the tree).
- The implementer's logs, final tree (written 22:54, after the last source edit at 22:49; the commits are 22:57):
  `gate2_unit.log`: `Total: 1077  Passed: 1077  Failed: 0`, 0 `[FAIL]`, 0 `WARNING`, last line "godot_safe: no script error
  (Godot's exit status 0)."; `gate2_integration.log`: `Total: 12  Passed: 1  Failed: 0  Skipped: 11`, no script error;
  `gate2_import.log`: 0 ERROR.

## H. New findings (only on what this dispatch wrote)

**Critical: 0. Important: 0. Minor: 3.**

- **M1 (test gap).** `bridge_carried_rows_hashed` holds one carried row and varies its amount alone: dropping the row's
  `energy` word from the fold, or folding only the first of several rows (mutations a4, a3), leaves it green. Smallest fix:
  in the same clause vary the row's energy by one and add a second carried row (or a list of two) and assert both change
  the hash.
- **M2 (test gap).** The filter's test has no clause for a line that merely resembles the loss line (mutation c4, a pattern
  loosened to `"lost its solver"`, is green). Smallest fix: feed the filter e.g. `"tick 7: lost its solver"` and
  `"solver lost its solver in its apply: x"` (not beginning "tick ") and assert it is windowed as any line and does not stop it.
- **M3 (note).** The B key's `tick.apply_inputs` from `_unhandled_input` still appends to `CellTick.pending` while stopped; bounded
  by key presses and outside the brief's `_run_tick` form; the implementer said so. Smallest fix, if wanted: skip the
  `apply_inputs` there while `_filter.stopped` (the log line can stay).

## What I did not check

The 96x72 pins and the windowed runner on both drivers (the controller's gates); the whole unit suite (read the implementer's
log only); the sandbox itself (it does not load in a script run: B is by reading); the three record scripts were not run; the
GLSL stages (untouched, by diff); the full text of the design's other sections beyond the hunks; the baseline suite runs of my
own (a no-edit baseline did not run: my script skipped it when the edit did not apply; the green state is shown by mutations
a3, a4 and c4 passing their suites unchanged otherwise, and by the implementer's log).

## Follow-up on afa0f48

Commit afa0f48 (tests alone on `0dc9f5b`: `tests/COVERAGE.md`, `tests/unit/test_liquid_bridge.gd`,
`tests/unit/test_tick_message_filter.gd`). A fresh `git archive afa0f48` in
`/private/tmp/claude-501/s/920716249564/scratchpad/final-fix-rc2`, imported once headless (0 ERROR). Nothing in the checkout
changed. Runs headless under `-d` through `tests/godot_safe.sh`, one at a time, `run_one.gd`, stdin from `/dev/null`; every run
ended "godot_safe: no script error"; none INVALID or STOPPED. Script `.../final-fix-rc-notes/mutate2.sh`, log `mut2.log`,
per-run logs `mut2-*.log`; each file restored and proved equal with `cmp` (and against `git show afa0f48:`) before the next.

| run | suite | result |
|---|---|---|
| baseline, no mutation | `test_liquid_bridge.gd` | green, 31 results, 0 failed |
| baseline, no mutation | `test_tick_message_filter.gd` | green, 3 results, 0 failed |
| (a) only the first carried row folded (`carried_over.slice(0, 1)`) | `test_liquid_bridge.gd` | **RED**, `bridge_carried_rows_hashed` (1 of 31) |
| (b) the row's `energy` word left out of the fold | `test_liquid_bridge.gd` | **RED**, `bridge_carried_rows_hashed` (1 of 31) |
| (c) the pattern loosened from `CellTick.LOST_IN_APPLY` to `"lost its solver"` | `test_tick_message_filter.gd` | **RED**, `message_filter_stopped_by_a_loss_in_the_apply` (1 of 3); the failure text shows the resembling line "tick 7: lost its solver" logged against the expectation of a filter not stopped |

All three were green on `0dc9f5b` and are red on afa0f48, each on an assertion of the named test.

Point 3, the diff of the two test files (read whole): the new clauses assert what their comments say, by relations written by
hand and no expected value taken from the code under test. The bridge's: each of the row's five words raised by one hashes
otherwise than the row (five inequalities against the row's own hash), the two rows hash otherwise than the first alone and
otherwise than the second alone (a second row `[51, steam, KIND_GAS, 1000, 7]` written in the test), and the row is restored
after each raise. The filter's: two lines that only resemble the loss line ("tick 7: lost its solver", which begins "tick " and
holds part of the words; "solver lost its solver in its apply: x", which holds `LOST_IN_APPLY` whole and does not begin "tick ")
are each logged alone with no stop line and the filter stays not stopped; the expected lines are literals.

Anything new: nothing. (Not checked again: the whole unit suite at afa0f48; the controller's gate covers it.)
