# The gas-pocket fixtures to 100 ticks under the flat law (amendment 3's plan, Task F7; a record, not a gate)

The 40 fixtures of ruling R152 (the set `pockets`, the design's risk 9, amendment 3's risk 46) run 100 ticks on the tree at `3ef76bf` (the flat law, Task F6), as spike 7's controller ran them under LZ (`settling_spikes/spike-7/logs/controller/part4/ctl12/PLZ`).

## What ran

`SETTLING_DIR=tests/perf/liquids/settling/logs/amendment3 SETTLING_JOBS=1 SETTLING_TIMEOUT=14400 timeout 15000 tests/perf/liquids/settling/run_arm.sh pockets100 --ticks=100 pockets`: one process, headless, no `-d`, `< /dev/null`; 2026-12-26 23:50 to 2026-12-27 00:07, 1 013 s, exit 0, no job cut (`queue.txt`). The working tree was `3ef76bf` with only `project.godot`'s line of the owner's uncommitted when it started.

## What it shows

- `pockets.log`: the set's log as written. One script error line: `Assertion failed: LiqViscosity: the Laplacian does not fit a signed word` (`stage_viscosity.gd:168`), the open bound B4, in `pockets:cold:6:2:2` at substep 268; the probe runs without the debugger, records the stop and goes on. Its own gate lines: H1 to H4 PASS over 23 at rest, H5 FAIL (a hole or a short cell, the bubbles left): read at 100 ticks, a set whose gates read its 20 (the set is run by name, ruling R283).
- `totals.txt` (`pockets_totals.py.txt`, run as `python3 -I pockets_totals.py.txt <settling_spikes/spike-7/tools> <dir> <name>`): the totals of the controller's table `ctl12/pockets100_totals.md` by spike 7's own measures (`tools/verdict.py`). The tool prints that table again from the spike's logs, figure for figure, for its three arms (PLZ, PR0, PLV), and then this folder: **1 of 40 stopped (on B4), 23 bubbles left in 17 fixtures, 22 stranded drawn cells in 17, 2 never drawn-quiet (`pockets:rest:6:1:0`, `pockets:rest:6:2:3`), 2 never without motion, medians 14 and 18, 989 drawn changes after tick 50**: the spike's LZ line.
- `against_spike_PLZ.txt`: the 40 rows against `ctl12/PLZ`'s by `../h9/rows_whole.py.txt` (every key both carry but the time: no key differs in any row), and the course lines by `course_equal.py.txt` (all 4 122 lines `CRSH`, `CRS`, `CRSW`, `CRSE`, `CRSR` equal, scene by scene, line for line). The tree's run is the spike's run.
