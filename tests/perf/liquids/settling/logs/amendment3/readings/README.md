# Readings of the record under the flat law (amendment 3's plan, Task F7, 2026-12-27)

The tables of the settling report's part "Amendment 3 (2026-12-26): the flat law" (`../../../REPORT.md`) that are read from the record's logs by a tool, each tool kept beside its output as `<name>.py.txt` (run with `python3`; none writes anything but its standard output). No Godot run was made for them.

| file | read from | what |
| --- | --- | --- |
| `rest_rows.txt` (`rest_rows.py.txt`) | `../h9/` | by set, the rows at rest (`rest` 0 or more) and those with a first sleep; every row not at rest by its run's end with its form, stop, rest, first sleep, `still_from`, `motion0_from`, ticks run, `past` and C31's "ends its run still" as `settling_gates.gd` reads it (`ends_still`) |
| `c31_times.txt` (`c31_times.py.txt`) | `../h9/` | for the family and the outside, whose K1 lines name no scene when all are met: C31's three times after the stop, the median and the latest with its scene |
| `fullest.txt` (`fullest.py.txt`) | `../h9/` | every FORM_TICK row's `fill_most_tick` (the fullest open cell at any tick's end, and its tick), against C33's bound of 1 310 976 q, and the fullest by set |
| `sizes.txt` (`sizes.py.txt`) | `../h9/`; then `../reference/` with the course lines of the spike's own logs (`settling_spikes/spike-7/logs/controller/part4/ctl10/LZ`, `ctl15/WLZ`, `ctl14/VLZ0`) | the sizes of the design's 10.2 by set at the runs' ends (risk 57), with the most live particles at any tick's end of a scene, the pool's capacity (`w * h * 16`) and its free slots then; the tree's table first, the spike's second |
| `sizes_first_law.txt` (`sizes.py.txt`) | `../../record/` (the first law's run of record of 2026-12-20; no pockets set, no course lines) | the same sizes at the runs' ends under the first law (Task F7's fix round 1, for the rows above `SIZE_MAX_Q`); its command, from `logs/`, in its header |
| `gates_pours2.txt` | `../h9/` | Task F10 (2026-12-27; the owner's decision of that day, ruling R444): the probe's gates read back over the record by the probe itself (`settling_probe.gd -- --gates=`, headless, no `-d`; the command in its first line), with gate H4 reading the two-liquid pours at every tick's end: `GATE H4 pours2: PASS`, `pour2:mw` 1 226 629 q at tick 71 under C33's 1 310 976 q and `pour2:wm` 1 580 945 q at tick 128, its accepted figure; 114 gate lines, 114 PASS |
| `gates_pours2_against_h9.diff.txt` | `../h9/gates.txt`, `gates_pours2.txt` | the two sets of gate lines compared: one line differs, `GATE H4 pours2`, its verdict PASS in both and the tick-end reading added; no other gate line changes |
| `unit_taskF10_red.log`, `unit_taskF10.log` | the unit suite | Task F10's failing-first run of `gates_h4_pours2_read_the_accepted_figure` (1 060 run, 1 059 passed, that test failed, no script error) and its run with the gate's code |

Each output's first line is the command as run, from `logs/amendment3/` (`sizes_first_law.txt`'s from `logs/`); run again so, each output is reproduced line for line under it. `sizes.txt`'s second table was saved again in Task F7's fix round 1 (the review's I-2): its first form ran with placeholders for the spike's folders and read no course line of them.

The tools parse the probe's `ROW` lines with `../h9/rows_whole.py.txt`'s parser (passed as their second argument where they take one, loaded without its own comparison) and the course lines (`CRSH`, `CRS`, `CRSR`) as `SettlingCourse` prints them.
