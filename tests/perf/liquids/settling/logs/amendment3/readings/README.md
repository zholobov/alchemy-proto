# Readings of the record under the flat law (amendment 3's plan, Task F7, 2026-12-27)

The tables of the settling report's part "Amendment 3 (2026-12-26): the flat law" (`../../../REPORT.md`) that are read from the record's logs by a tool, each tool kept beside its output as `<name>.py.txt` (run with `python3`; none writes anything but its standard output). No Godot run was made for them.

| file | read from | what |
| --- | --- | --- |
| `rest_rows.txt` (`rest_rows.py.txt`) | `../h9/` | by set, the rows at rest (`rest` 0 or more) and those with a first sleep; every row not at rest by its run's end with its form, stop, rest, first sleep, `still_from`, `motion0_from`, ticks run, `past` and C31's "ends its run still" as `settling_gates.gd` reads it (`ends_still`) |
| `c31_times.txt` (`c31_times.py.txt`) | `../h9/` | for the family and the outside, whose K1 lines name no scene when all are met: C31's three times after the stop, the median and the latest with its scene |
| `fullest.txt` (`fullest.py.txt`) | `../h9/` | every FORM_TICK row's `fill_most_tick` (the fullest open cell at any tick's end, and its tick), against C33's bound of 1 310 976 q, and the fullest by set |
| `sizes.txt` (`sizes.py.txt`) | `../h9/`; then `../reference/` with the course lines of the spike's own logs (`settling_spikes/spike-7/logs/controller/part4/ctl10/LZ`, `ctl15/WLZ`, `ctl14/VLZ0`) | the sizes of the design's 10.2 by set at the runs' ends (risk 57), with the most live particles at any tick's end of a scene, the pool's capacity (`w * h * 16`) and its free slots then; the tree's table first, the spike's second |

The tools parse the probe's `ROW` lines with `../h9/rows_whole.py.txt`'s parser (passed as their second argument where they take one) and the course lines (`CRSH`, `CRS`, `CRSR`) as `SettlingCourse` prints them.
