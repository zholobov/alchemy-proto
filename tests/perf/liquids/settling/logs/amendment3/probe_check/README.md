# The probe's check (amendment 3, Task F5, Step 7)

The tree's settling probe and 96 by 72 runner (Task F5) held to spike 7's run R0 of the same law, today's (the tree at `a200952`, the flat law not yet in force). Made on 2026-12-26, headless, no `-d`, on the twin, Godot 4.8, by `run_arm.sh` with `SETTLING_DIR` set to this folder.

## The runs

- `build/`: `tests/perf/liquids/settling/run_arm.sh build odd deep pours@pour:Water pours@pour:Mercury g:fill b:column heap`, four at once, under the defaults `--past=100` and `--shift=0`. `queue.txt` gives each job's status and seconds (all status 0).
- `past0/`: `run_arm.sh past0 --past=0 sink@sink:1`, the form of the records before amendment 3.
- `r0/`: the `ROW` and `CRSR` lines of the same seven logs of `tests/perf/liquids/settling_spikes/spike-7/logs/R0/` (spike 7's run of today's law, `LIQ_SPIKE=''`, `SPK_PAST=100`, `SPK_SHIFT` unset, as its `arm.txt` records), nothing else and nothing changed: H9's reference for this check.

## What they give

`compare_build_r0.txt` (`settling_probe.gd -- --compare=<build> --against=<r0>`): every one of the 14 scenes EQUAL in `stop`, `rest`, `first_sleep`, `ticks_run`, `hash` and `twin_hash`; `GATE H9: PASS (14 scenes, 0 differ, 0 missing)`.

Every `CRS`, `CRSH`, `CRSW`, `CRSE` and `CRSR` line of the seven build logs equals R0's byte for byte (pour:Water 200 lines, pour:Mercury 190, heap 487, odd 728, deep 128, g:fill 184, b:column 205). The runner's header line alone differs: the spike printed its arm switch and `shift false`, the tree prints `past 100, shift 0`.

C31's times (the rows' `still_from - stop` and `motion0_from - stop`): pour:Water 13 and 19, pour:Mercury 14 and 20 (verdict.py's on R0).

`past0/sink__sink_1.log`'s row equals `tests/perf/liquids/settling/logs/record/sink__sink_1.log`'s in every key but `ms` (3195 for 2535), with `still_from` 0 and `motion0_from` 0 the only new keys.

`gates_build.txt`: the gates over `build/`, C31 to C33 read on real rows (pours: K1 PASS, K5 PASS with the pits 1 048 262 and 1 048 576 q, H4 PASS with the fullest cells 1 052 205 q at tick 71 and 1 115 974 q at tick 67; heap: K6 PASS); every gate line PASS (the four sets here are seen whole; deep's two scenes are not at rest by their runs' end, so H3 to H5 read none of them).

`compare_build_reference.txt`: the same build against `../reference/` (the flat law, LZ): it reads all of it, 214 scenes (196 of the probe, the four met in both family and flips read once each and no "twice" line, and 18 of the runner), 200 of them missing from this build and the 14 it has differing, as they must under a different law. A check of the reader, not a gate.

## Fix round 1 (Task F5's review, 2026-12-26)

The comparer moved to `SettlingCompare` (`settling_compare.gd`); it now names lines it cannot read, a reference scene without `stop`, and a ROW and CRSR line of one log that disagree. "Ends still" needs ten quiet ticks (ruling R417), and the gates read no C31 clause on a log whose header has no `past 100` (M8). The checks above, again with that code:

- `compare_build_r0.txt`: `GATE H9: PASS (14 scenes, 0 differ, 0 missing)`, as before.
- `compare_reference_self.txt` (the reference against itself): 214 lines `EQUAL`, `GATE H9: PASS (214 scenes, 0 differ, 0 missing)`.
- `compare_build_reference.txt`: unchanged.
- `gates_build.txt`: every gate line as before. These logs' headers say `past 100 ticks`. Every row a C31 clause reads (the pours in K1, the heap in K6) ends with no velocity, and its last drawn change is more than ten ticks before its last tick (pour:Water still from 73 of 196 ticks, pour:Mercury 74 of 186, the heap 3 to 20 of 106 to 133). So none of the lines items 3 to 5 change differs here. No C31 clause reads `odd` or `deep`; deep:Water's picture still changes at tick 59 of its 60. The first two lines (the engine's banner) are gone from the file.
- `gates_record_before_the_run_rule.txt`: the gates over `logs/record/` (made before the run rule: no `past` in their headers, no C31 readings). Every C31 clause (K1 family, outside, pours, slack; K6; K8; K10) reads "not read: the run did not go on 100 ticks past the rest (past none)" and is a FAIL.
- `bowl146/`: the job `w:bowl:32:72@146` run through `run_arm.sh` (`queue.txt`: `switches [--ticks=146 ]`, status 0). The runner's header reads "pour until tick 56, 146 ticks", and its CRSR has `stop 56`, `ticks_run 146`, as the reference's deep bowl. Its 150 course lines equal byte for byte those of spike 7's run of today's law with `P4_AFTER=90` (`settling_spikes/spike-7/logs/controller/part4/ctl10/chk_BR0/`: first_sleep 89, hash 6367891614156868348).

