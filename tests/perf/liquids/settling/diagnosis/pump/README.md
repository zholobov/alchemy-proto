# The film-front pump: the design round's records (2026-12-21)

Finding 2 of the record of 2026-12-20 (`../../REPORT.md`, "Open findings", 2) and the round that closed it. The design that came of it is `docs/superpowers/specs/2026-12-21-liquid-settling-amendment-2-design.md`. Nothing here is part of the project (`../.gdignore`); every run was made on a scratch copy of the tree, never on the tree.

## The spike (rulings R272; one seat, Opus high)

- `spike-pump-brief.md`: what the seat was asked: three candidate laws and one control, on copies of the tree with remedy A.
- `spike-pump-report.md`: its report. V0 is the laws as committed, V1 the vertical pairs first, V2a no relief against a flowing face, V2b no candidate at all against a flowing face.
- `spike-pump-logs/`: `pump.gd` (the runner: a width box as `SettlingScenes._width_box` lays it, bare or with `--boundary=1`, the twin's `apply` with no edit after every twelfth substep), the diffs of the variants (`diff_v1.diff`, `diff_v2a.diff`, `diff_v2b.diff`) and of their instrumented copies (`diff_v*_t.diff`), the queue scripts, `summarize.py` and `trace_sum.py`, `summary.md`, and `logs/` (every run, trace and unit log).

## The controller's sweep (ruling R274)

`controller/`: 28 runs with the spike's runner on its copies, a boundary a tick, each stopped two ticks after its first sleep.

- `run_ctl.sh`, `queue_ctl.sh`: one run, and the queue (at most eight at once, each under a time limit).
- `q_boundary.txt` and `.out`: the fourteen boxes at three eighths not yet run with a boundary on V0, V1 on the two oil boxes, the two oil boxes on V0's instrumented copy, oil films of one and two eighths at 33 and 90 columns. `summary_ctl.md` is their table.
- `q_half.txt` and `.out`, `summary_half.md`: the four water boxes at half a cell.
- `q_v1trace.txt` and `.out`: the two oil boxes on V1's instrumented copy, which prints a line for every relief taken (none was).
- `logs_ctl/`: the 28 logs, named `c_<copy>_w<columns>_<liquid>_e<eighths>_b1[_trace].log`.

## The rehearsal (ruling R275)

`rehearsal/`: the change of the design's C25 and C26 made on a copy of the commit `34bcd7e`, and the real probe run on it by the copy's own `run_arm.sh` with `--boundary=on`.

- `patch.py`: the change (the probe's boundary block opened to the width boxes, a count of the boundaries at which the live count rose, the 90 boxes' cap at 1 600 ticks).
- `run_boundary.sh`, `boundary_queue.out`: the queue of the twenty boxes, seven at once.
- `smoke/`: `width:16:Oil` alone, run first.
- `boundary/`: the twenty logs and `queue.txt`; `width__width_vessel.log` is a copy of the vessel's log of the record of the laws as committed (`../a7/task-A7-remedy-logs/record_a/`), put there so that the gates read the set whole; `gates.log` is the probe's `--gates` over the directory.
- `rows.md`: the twenty rows as a table, by `rows.py`.
- `import.log`: the copy's import.

## The split's mutants (ruling R276)

Two changes of the boundary's split (`rehearsal/patch_split.py`) on copies of the rehearsal's copy, the real probe with `--boundary=on` (`run_mutants.sh`, `mutants_queue.out`, `run_mutant_a90.sh`):

- `rehearsal/mutant_a/`: only a particle above `SIZE_MAX_Q` divides (the clause that divides above an eighth in a cell under four switched off): the oil boxes of 16, 33 and 90 columns.
- `rehearsal/mutant_b/`: no division at all, the rest of the walk running: the oil boxes of 16 and 33 columns.

## The unit tests' form, checked before the plan (ruling R277)

`pincheck/`: the two unit tests of the design's C27 as a scratch script, run by the controller on 2026-12-21 before the plan was written, so that the plan's pins and its mutants' expected figures are measured and not forecast.

- `pin_check.gd`: `SettlingScenes.build_twin("width:16:Oil")` run a tick at a time (twelve substeps by `run_substeps(0, 12)`, then with the boundary the twin's `apply` with no edit, no spawn and the state's spigot), to the first tick whose twelve substeps were all skipped and twenty ticks on; it prints the tick, the hash before and after that tick's boundary and twenty ticks on, and the sizes, the reach and the film's row.
- `pin_check_committed.log`: on the rehearsal's copy of the commit `34bcd7e` (its source is the commit's). Bare: tick 63, hash 1915649483234027728, 15 of 16 columns, largest 410 258 q, 2 above `SIZE_MAX_Q`, 176 live. With the boundary: tick 67, hash 1433972325552695852, 16 of 16, largest 131 072 q, none above, 199 live. In both the hash is the same before the tick's boundary, after it and twenty ticks on, and no substep runs after the first sleep. Without the debugger 13 s and 15 s; both under `-d` through `tests/godot_safe.sh`, 34 s with the engine's start.
- `pin_check_mutant_a.log`: on the copy with only the size rule's division. With the boundary: tick 72, hash 2516813942784037778, 16 of 16, largest 195 179 q, none above, 187 live.
- `pin_check_mutant_b.log`: on the copy with no division. With the boundary: the bare figures, every one.
- `unit_suite_mutant_b.log`: the whole unit suite on the copy with no division, through the copy's `tests/godot_safe.sh` (2026-12-21, 20:14 to 20:20). The wrapper calls the run invalid: 1 031 run, 980 passed, 51 failed, and 33 lines are script errors (`LiquidState.particle` and `cell_of_particle` out of bounds: tests that read a particle the split never made). The failing names hold the division's own tests (`size_division_edge`, `size_cap_of_three`, `split_below_halves`, `pool_split_waits_for_a_free_slot` and others). Two of the 51 are the copy's own and not the mutant's: `guard_entry_points_refuse_a_bare_debugger` (the scratch script `pin_check.gd` has no entry guard) and `scenes_width_boxes_relaid` (the copy carries the rehearsal's cap of 1 600). So the plan runs the two new tests alone on its mutant copy.
- `front_check.gd` and `front_check.log`: run by the controller on 2026-12-22 after the review of task B1, on the same copy (no debugger, 13 s, no error line): the bare box at its first tick asleep (tick 63, the same hash), every cell of the film's row with its particles. The front cell (15, 3) is one particle of 406 517 q; (13, 3) is one particle of 410 258 q, the largest; these two are the particles above `SIZE_MAX_Q`; every other cell of the row holds two to eight particles of 54 138 to 207 212 q; (16, 3) is dry. So the film's front is a lone particle above a quarter of a cell, and it is not the largest particle: the plan's Step 3 and Step 8 had put the largest at the front, and the test's comment and the coverage row were corrected in the task's fix round (ruling R281).

## Task B1's records (2026-12-22)

`task-B1/`: the one task of amendment 2's plan (`docs/superpowers/plans/2026-12-21-liquid-settling-amendment-2.md`), copied from the plan's workspace when the task was complete. Commits: `c5837b3` (the probe and the tests), `d0342c5` (the record `logs/record_width/` and the texts), `657b965` (the controller's marked corrections after the review), `719d519` (the fix round, text only).

- `task-B1-brief.md`, `global-constraints-B.md`: what the implementer was given (the task's text and the plan's header).
- `task-B1-report.md`: the implementer's report: part 1, part 2 and fix round 1, with the runs seen to fail first.
- `review-B1-report.md`: the task's one review (one Important, the plan's own text: the bare box's largest particle placed at the film's front; three Minors).
- `review-B1-fix1-report.md`: the scoped re-check of the fix round and of the controller's corrections (all addressed).
- `logs/`: the implementer's runs: `unit_step3b.log` (the two tests on each other's form and the stub in place: 1 033 run, 1 030 passed, 3 failed), `unit_step4.log` (green), `mutant_pair.log` (the pair alone on the copy with the walk's division off), `smoke/` (Step 7's three arms: `own`, `off`, `on`), `unit_fix1.log`, `integration_fix1.log` and `import_fix1.log` (the last gate, after the fix round), `check_rows.py` (its check of `rows.md` against the twenty ROW lines).
- `review-scripts/`: the reviewer's own checks of the report's figures against the records.
