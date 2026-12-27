# The sliver set under the flat law: the reference's lines were the first law's (the controller's check, 2026-12-26, ruling R425)

Found while reading the first partial result of H9's record (amendment 3's plan, Task F6, Step 8): the reference's twelve `sliver` rows carried the first law's tally (`taken`, `pairs_capped`, `valuations_most`), which the flat law does not fill.

## The cause

The sliver set runs the settle stage alone on a hand-laid row (`SettlingMeasure.settle_alone`: `LiquidTestHelpers.settle_fields`, then the stage, to a fixed point or the set's cap of 50 ticks, 600 substeps). In the spike's code that walk called `LiqSettle.run`, the tree's first law, directly. The spike's switch (`LiqSpike.on("flat")`) acted in `LiquidTwinSolver` alone. So under every arm of spikes 5 to 7 the sliver set measured the first law, and the two arms of `spike-7/logs/controller/part4/ctl15/` (the tree's law and LZ) could only agree. The design's sentence in 8.4, "the twelve `sliver` scenes end on the tree's own hash", and the five sliver lines of `ctl15/tables/gates_WLZ.txt` ("12 at rest") said nothing of the flat law. The design carries a dated correction.

No other set of the reference took that path: `settle_alone` is called at one place of the spike's probe, the sliver's; every other set runs through the solver, where the switch acts.

## What was run

| folder or file | what | made on |
| --- | --- | --- |
| `first_law/sliver.log` | the reference's file as Task F5 extracted it from `ctl15/WLZ/sliver.log` (its `ROW` and `CRSR` lines): the first law's rows | the spike's scratch copy, under LZ's switches, which the walk did not read |
| `spike_flat/sliver.log` | the set under **the spike's flat law**, with F4's call-by-call check on | the scratch spike copy (`079f573` with `spike-4.diff`, the tree's F2 to F4 classes and F4's check, `law_check/a3dev_check.patch`), patched by `a3dev_sliver.patch` so that the stage-alone walk runs `LiqSettleFlat` under the check; `LIQ_SPIKE='flat,change,both,paceup,paydue,loudx,liqfall,lone,loudway,rounds4,seatshare,shuf'` (`shuf` makes the second walk the shuffled one, as the tree's is by ruling R412), `A3_CHECK=1 SPK_COURSE=1 SPK_PAST=100` |
| `tree/sliver.log` | the set on **the tree** as Task F6's Part 1 left it (the frozen copy the record runs on), `run_arm.sh pre sliver` | the frozen copy |
| `spike_flat_long/sliver.log` | the set under the spike's flat law with the cap raised from 50 to 6 000 ticks (`SLIVER_TICKS` changed for the run and put back), the check off | the scratch spike copy |
| `seen_flat_600.txt` | what is drawn of each row, read after every substep by the layer's rule (the spike's `spk_seen.gd`), under the spike's flat law, 600 substeps; the tool is `a3_sliver_seen.gd.txt` | the scratch spike copy |
| `h9_against_first_law.txt` | H9's comparer on `tree/` against `first_law/` | the frozen copy |

## What they show

**The tree's law is the spike's flat law on this set.** `spike_flat/sliver.log`'s last line: `A3CHECK calls 11008 (reversed 0, shuffled 5504) differing 0 ... steps_differing 0 counts_differing 0`: each of the 11 008 settle calls of the two walks of the twelve scenes, run by the tree's classes on a copy and by the spike's code on the state, left the same state and the same counts. The twelve rows of `tree/` and of `spike_flat/` are equal on every key both carry (the controller's whole-row comparison; the exchanges are counted 1 126 and 1 126 under the two laws' names). H9's comparer on `tree/` against `spike_flat/`'s lines: `GATE H9: PASS (12 scenes, 0 differ, 0 missing)`.

**The flat law does not do on this row what the first law did.** Within the set's 600 substeps:

| scene | first law: fixed point after (substeps) | flat law: within 600 substeps | flat law, cap raised: fixed point after (substeps) | mercury's spread, start to end (q): first law | flat law at 600 | flat law at its fixed point |
| --- | --- | --- | --- | --- | --- | --- |
| `sliver:8:1` | 326 | none | 15 992 | 14 000 to 8 106 | 13 849 | 10 002 |
| `sliver:8:7` | 14 | none | 2 272 | 14 000 to 10 387 | 12 943 | 10 024 |
| `sliver:8:50` | 6 | 312 | 312 | 14 000 to 11 084 | 10 100 | 10 100 |
| `sliver:8:313` | 6 | 40 | 40 | 14 000 to 11 143 | 10 870 | 10 870 |
| `sliver:16:1` | 219 | none | 31 984 | 30 000 to 24 405 | 29 924 | 26 002 |
| `sliver:16:7` | 107 | none | 4 544 | 30 000 to 21 246 | 29 468 | 26 024 |
| `sliver:16:50` | 10 | none | 624 | 30 000 to 27 084 | 26 200 | 26 100 |
| `sliver:16:313` | 10 | 80 | 80 | 30 000 to 27 143 | 26 870 | 26 870 |
| `sliver:33:1` | 98 | none | 67 287 | 65 280 to 61 530 | 65 243 | 61 202 |
| `sliver:33:7` | 39 | none | 9 570 | 65 280 to 61 600 | 65 021 | 61 220 |
| `sliver:33:50` | 18 | none | 1 287 | 65 280 to 62 350 | 63 430 | 61 380 |
| `sliver:33:313` | 18 | 260 | 260 | 65 280 to 62 409 | 56 544 | 56 544 |

- Under the flat law the sand sliver goes round the row of full cells, a cell or two a substep, by the crossing with change (S28; the probe's table counts every take as `CHANGE`): in the 8-wide row its places are 0, 1, 3, 5, 7, 6, 4, 2 and round again. Each lap lowers the staircase's two end steps by about the sliver's amount, and the going round ends when they have fallen to about that amount: so the smaller the sliver, the longer the stage runs (2 000 laps for 1 q). In eleven of the twelve rows the steps between the two ends are exactly as laid at the fixed point (2 000 or 2 040 q) and the sliver is back in its first cell; the first law levelled part of the staircase. The twelfth, `sliver:33:313`, is the one row where the flat law's share exchanges ran too (the probe's table: `XSHARE 782, CHANGE 492`): all 32 steps changed (1 250 to 1 978 q between the ends), the spread fell by 8 736 q, and the sliver ended in the last cell.
- With the cap raised all twelve scenes reach a fixed point, the two walks equal, books exact (`books_bad` 0), no cell over, no hole, no short cell. The longest is `sliver:33:1`: 67 287 substeps, 5 608 ticks.
- **Nothing drawn changes** in the set's 600 substeps (`seen_flat_600.txt`): 0 cell-substeps with a drawn change in each of the twelve rows, no cell drawn otherwise at the end, and no cell's fill changes at all (every cell stays exactly full). The four rows that reach their fixed point within the 600 substeps, `sliver:33:313` among them, are covered whole by that reading. In the other rows, run on to their fixed point, the mercury of one end cell rises and that of the other falls by at most the end step (2 000 or 2 040 q in a cell of 1 048 576 q) and no other cell's amounts change between the sliver's passings; the drawn picture was not read past substep 600 in that reading.
- **Read over the whole length (added 2026-12-26, 22:59 to 23:07; `seen_flat_long.txt`):** the same tool in the scratch spike copy under the same switches, its cap raised to 72 000 substeps, so that every row is read to its fixed point (15 992, 2 272, 312, 40, 31 984, 4 544, 624, 80, 67 287, 9 570, 1 287 and 260 substeps, the long run's own figures). In each of the twelve rows: 0 cell-substeps with a drawn change, no cell drawn otherwise at the end than at the start, and the greatest change of one cell's fill between two substeps is 0 q. So nothing is seen of these rows from the first substep to the last; what the law does on them is long work on a picture that never changes. One headless process under `timeout`, exit 0, no script error line.
- The set's gate lines under the flat law (`settling_probe.gd -- --gates=` on `tree/`): H1, H2, H3, H4 and H5 PASS, H3 to H5 reading "4 at rest" where the first law's table read "12 at rest": the eight rows that have not reached a fixed point within the cap are not read by them.
- H9's comparer on `tree/` against the first law's lines (`h9_against_first_law.txt`): `GATE H9: FAIL (12 scenes, 8 differ, 0 missing)`, each `DIFFERS rest: -1 for 0`.

## What was done about it (ruling R425)

- H9's reference for the twelve sliver scenes, `reference/sliver.log`, now holds the `ROW` and `CRSR` lines of `spike_flat/sliver.log`: the measured law's own lines. The first law's are kept here.
- The design's 8.4 carries a dated correction; the behaviour goes among the known limits in the settling report (it is of risk 49's kind: right on screen and long awake) and is told to the owner.
- The tree's probe has no such path left: with the first law gone (Task F6), `settle_alone` runs `LiqSettle.run`, which is the flat law.
