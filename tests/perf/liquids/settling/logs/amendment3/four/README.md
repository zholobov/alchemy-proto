# Four liquids in one bowl as record scenes of the runner (amendment 3's plan, Task F7; rulings R413 and R415)

`w:four` and `w:four:15` are scenes of the tree's 96 by 72 runner (`settling_run96.gd`) from Task F7, built as Task F4's scratch copy built them (`../law_check/four/a3dev_four.patch`): the sandbox, the spigot pouring mercury, water, oil and acid in turn, 30 ticks each (`:15`: 15 each), 600 ticks run, the end state's rows printed as `LAYER` lines. The unit suite holds the scene's name and its queued inputs (`tests/unit/test_settling_args.gd`: `run96_four_is_a_scene`, `run96_four_queues_four_liquids`). Records, not gates: there is no reference row for them in H9.

## What ran

`SETTLING_DIR=tests/perf/liquids/settling/logs/amendment3 SETTLING_JOBS=2 SETTLING_TIMEOUT=10800 timeout 11500 tests/perf/liquids/settling/run_arm.sh four w:four w:four:15`: two processes, headless on the twin, no `-d`, `< /dev/null`; 2026-12-26 23:54 to 2026-12-27 00:28 (`w:four:15` 1 704 s, `w:four` 2 061 s), exit 0, no job cut, no script error line (`queue.txt`). The tree: `3ef76bf` with Task F7's change to the probe and the runner.

## Against the figures expected

| scene | expected (the scratch copy's runs, `../law_check/four/w_four.txt`) | read here |
| --- | --- | --- |
| `w:four` | end hash 9031443206576751185, first asleep at tick 379 | the `CRSR` line: stop 120, first_sleep 379, ticks_run 600, hash 9031443206576751185, unsorted 8911, live 1199: **met** |
| `w:four:15` | end hash -7425521557895614244, first asleep at 352 | the `CRSR` line: stop 60, first_sleep 352, ticks_run 600, hash -7425521557895614244, unsorted 0, live 570: **met** |

More than the two figures: every `LAYER`, `CRSR` and `RUN96END` line of each scene equals the scratch copy's line for line (7 lines for `w:four`, 5 for `w:four:15`).

## The layers of `w:four` at the end

`LAYER` lines of `run96__w_four.log`, top row first (q; a cell is 1 048 576 q): row 66 oil 15 430 780, water 77 151, acid 87 388; row 67 water 27 192 662, oil 13 606 700, mercury 35 340, acid 30 666; row 68 acid 28 919 426, mercury 3 910 780, water 1 767 667; row 69 mercury 24 117 239; row 70 mercury 1 048 576. Under the first law the same scene ends asleep from 268 with `unsorted 0`, hash 7634472613984723916, live 1 099 (`../law_check/four/controller/w_four_tree_law.txt`); the drawn picture at the end is the same under both laws, cell for cell (`../law_check/four/controller/README.md`, `picture.txt`).
