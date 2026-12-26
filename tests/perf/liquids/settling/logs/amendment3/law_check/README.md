# The flat law held to the spike's code, call by call (amendment 3, Task F4, Step 6)

Run on 2026-12-26 in the scratch copy `a3dev` (a worktree at `079f573` with spike 7's and spike 8's code, the copy the device tasks compare in). The question: does the tree's build of the flat law (`LiqSettlePhase.run`: `LiqSettlePlan`, `LiqSettleDeliver`, `LiqSettleApply`, `LiqSettleOrders`) leave the state the measured code (`LiqSettleFlat.run` under the candidate's switches, LZ) leaves, in every settle call of real scenes?

**Answer: yes, in every call compared.** 24 jobs, 50 208 settle calls, 0 differing calls, 0 calls whose counts differ; every job's `ROW` or `CRSR` lines equal the reference's where a reference exists.

## How the check works

- Every file Tasks F2 to F4 created or changed under `src/` was copied over the scratch copy (`liquid_constants.gd`, `liquid_state.gd`, `liquid_table_range.gd`, `twin/settle_orders.gd`, `twin/settle_apply.gd`, `twin/settle_delivery.gd`, `twin/settle_deliver.gd`, `twin/settle_plan.gd`, `twin/settle_phase.gd`, `twin/settle_tally.gd`); `twin/stage_settle.gd` keeps the spike's lines and takes the one constant `SHUFFLED` by hand. The import ran with exit 0 and no error line.
- A second file the build's side reads keeps the copy's lines and so differs from the tree's: `twin/settle_pair.gd`, by one counter of the spike's in `pass_amount` (two lines, `if held == d:` and `LiqSpike.emptied += 1`: a count, no law). It was not copied over because Tasks F2 to F4 did not change it. Every other file under `src/liquids/twin/` that the build's side reads is the tree's byte for byte.
- `a3dev_check.patch` is the rest of the change to the copy: a scratch class `A3Check` and one call of it in `LiquidTwinSolver._run_substep`, taken when the environment holds `A3_CHECK`; the two probes print its closing line.
- A settle call under the check: `LiquidParity.copy_of(s)`; the build's `LiqSettlePhase.run` on the copy with a tally of its own; the spike's `LiqSettleFlat.run` on the state itself; `LiquidParity.compare` of the two (the shape, the scalars, the spigot's keys, every array of the one list: the particle buffer and the changed flag among them); and the build's order words, which must all be zero. The run's own state is the spike's throughout, so its rows are the reference's.
- The flags: the build's side is handed `REVERSED` where the spike's flags hold it, and `SHUFFLED` with it where the spike's switch `shuf` is on (the spike shuffles under `REVERSED` and `shuf`). No other flag reaches the build's side (`PLAIN` is the tree law's and the spike does not read it).
- Beside the states, each call compares the counts: the build's steps of the call against the spike's (`LiqSpike.last_sum`), and the growth of the build's `round4`, `seats`, `fall_pairs` and `way_skips` against the growth of the spike's own counters `round4`, `seat_orders`, `fall_pairs` and `way_skips` (spike 8's). `steps_differing` and `counts_differing` in a closing line count the calls where they part.
- The closing line of a job, `A3CHECK calls ... differing ... build: ...; spike: ...`: the calls compared (with those run reversed and those run shuffled), the differing calls and the first difference, then the build's tally over the whole job and the spike's counters as its probe left them (the probe resets the spike's step counters a scene, so `steps_total` is the last scene's; the per-call comparison is what holds the steps).

## The queue

Headless, no debugger, each job under a time cap, at most five Godot processes of the task at once, by spike 7's runner:

```
A3_CHECK=1 WT=<a3dev> OUT=<runs> JOBS=3 RUN96_JOBS=1 CAP=5400 \
  tests/perf/liquids/settling_spikes/spike-7/tools/compare_arm.sh LZ \
  'flat,change,both,paceup,paydue,loudx,liqfall,lone,loudway,rounds4,seatshare' \
  sink@sink:1 heap order flips rows pockets odd \
  sink@sink:mercury_in_water sink@sink:mercury_in_oil sink@sink:mercury_in_acid \
  sink@sink:sand_in_water sink@sink:grain_in_water sink@sink:water_in_mercury \
  sink@sink:oil_in_water sink@sink:cell_of_mercury_in_water \
  pours@pour:Water pours2@pour2:wm pours2@pour2:mw b:sink:Mercury w:three
A3_CHECK=1 ... compare_arm.sh LZshuf '<the same>,shuf' order
A3_CHECK=1 ... compare_arm.sh LZextra '<the same>' b:rise:Oil b:riserow:Oil
A3_CHECK=1 SPK_BOUNDARY=1 ... compare_arm.sh LZb '<the same>' b:rise:Oil
```

**Eight job files of arm LZ lack the words "(reversed N, shuffled N)" in their closing line**: `LZ/flips.txt`, `LZ/heap.txt`, `LZ/odd.txt`, `LZ/pockets.txt`, `LZ/rows.txt`, `LZ/sink__sink_1.txt`, `LZ/run96__b_sink_Mercury.txt` and `LZ/run96__w_three.txt` (25 767 of the 50 208 calls; the only gas job, `pockets`, and the only three-liquid job, `w:three`, are among them). These eight jobs ran the check script as it stood before its edit of 11:55 on the day of the run; every other job ran it after. That edit added two call counters, `calls_reversed` and `calls_shuffled`, and those words to the closing line, and nothing else: what a call runs and compares was not touched, so the eight results stand. `a3dev_check.patch` records the script after the edit.

Each arm's folder here holds the runner's own `arm.txt` and `queue.txt` and, a job, its rows (`ROW`, `CRSR`), its gate lines, the check's lines and the probe's closing line. Every job ended with status 0; none was cut; no log holds a script error line. The logs whole are 4 MB together, the largest 0.76 MB (they stay in the scratchpad).

The references: `tests/perf/liquids/settling_spikes/spike-7/logs/controller/part4/ctl10/LZ` (and `LZshuf`, `LZb` beside it). The rows are compared with the wall time field left out (`tools/rows_cmp.py <an arm's logs> <the reference arm's logs>` prints the table below; `tools/records.py` wrote the job files).

## The table

Columns: the calls compared; the calls whose states differ; the calls whose steps / other counts differ; the build's counts over the job; the job's rows against the reference (the count of `ROW` and `CRSR` lines compared).

### Arm LZ (the task's queue: 20 jobs)

| job | calls | differing | steps / counts differing | transfers | exchanges wanted | exchanges made | round4 | seats | fall_pairs | way_skips | waits | rows |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| sink:1 | 82 | 0 | 0 / 0 | 0 | 245 | 6 | 0 | 0 | 0 | 0 | 75 | equal (2) |
| sink:mercury_in_water | 535 | 0 | 0 / 0 | 0 | 1 620 | 41 | 0 | 0 | 0 | 0 | 511 | equal (2) |
| sink:mercury_in_oil | 1 225 | 0 | 0 / 0 | 0 | 3 689 | 41 | 0 | 0 | 0 | 0 | 1 200 | equal (2) |
| sink:mercury_in_acid | 736 | 0 | 0 / 0 | 0 | 2 223 | 41 | 0 | 0 | 0 | 0 | 712 | equal (2) |
| sink:sand_in_water | 824 | 0 | 0 / 0 | 0 | 2 487 | 41 | 0 | 0 | 0 | 0 | 800 | equal (2) |
| sink:grain_in_water | 823 | 0 | 0 / 0 | 0 | 2 485 | 41 | 0 | 41 | 0 | 0 | 800 | equal (2) |
| sink:water_in_mercury | 298 | 0 | 0 / 0 | 0 | 879 | 41 | 0 | 0 | 0 | 0 | 246 | equal (2) |
| sink:oil_in_water | 2 401 | 0 | 0 / 0 | 0 | 7 219 | 39 | 0 | 0 | 0 | 0 | 2 380 | equal (2) |
| sink:cell_of_mercury_in_water | 537 | 0 | 0 / 0 | 0 | 4 900 | 307 | 0 | 401 | 0 | 0 | 2 554 | equal (2) |
| pours@pour:Water | 1 372 | 0 | 0 / 0 | 39 545 | 0 | 0 | 0 | 36 348 | 0 | 0 | 0 | equal (2) |
| pours2@pour2:wm | 2 453 | 0 | 0 / 0 | 105 018 | 83 445 | 42 940 | 0 | 175 888 | 13 259 | 13 717 | 15 630 | equal (2) |
| pours2@pour2:mw | 2 354 | 0 | 0 / 0 | 161 335 | 57 262 | 29 261 | 0 | 200 864 | 8 295 | 2 613 | 12 847 | equal (2) |
| rows | 4 523 | 0 | 0 / 0 | 23 356 | 50 558 | 38 532 | 0 | 99 944 | 194 | 1 | 938 | equal (38) |
| odd | 2 434 | 0 | 0 / 0 | 70 870 | 140 981 | 70 318 | 0 | 203 141 | 5 685 | 11 482 | 20 766 | equal (8) |
| heap | 825 | 0 | 0 / 0 | 6 913 | 0 | 0 | 0 | 6 908 | 0 | 0 | 0 | equal (8) |
| order (1 186 calls reversed) | 2 516 | 0 | 0 / 0 | 17 178 | 23 582 | 13 862 | 0 | 41 340 | 2 500 | 8 286 | 4 502 | equal (8) |
| flips | 1 501 | 0 | 0 / 0 | 15 260 | 20 184 | 12 533 | 0 | 35 913 | 4 025 | 6 069 | 4 786 | equal (8) |
| pockets | 12 691 | 0 | 0 / 0 | 131 652 | 0 | 0 | 0 | 121 200 | 0 | 0 | 0 | equal (80) |
| b:sink:Mercury | 290 | 0 | 0 / 0 | 0 | 2 641 | 212 | 0 | 306 | 0 | 0 | 1 374 | equal (1) |
| w:three | 3 421 | 0 | 0 / 0 | 104 104 | 297 736 | 119 226 | 0 | 327 580 | 8 978 | 11 422 | 22 788 | equal (1) |
| **together** | **41 841** | **0** | **0 / 0** | 675 231 | 702 136 | 327 482 | **0** | 1 249 874 | 42 936 | 53 590 | 92 909 | all equal |

The build's steps over the arm: 180 843 728. `passes_closed` and `books_bad` are 0 in every job.

### Arm LZshuf (the order set under the spike's `shuf`)

| job | calls | differing | steps / counts differing | transfers | exchanges wanted | exchanges made | round4 | seats | fall_pairs | way_skips | waits | rows |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| order (1 186 calls shuffled) | 2 516 | 0 | 0 / 0 | 17 178 | 23 582 | 13 862 | 0 | 41 340 | 2 500 | 8 286 | 4 502 | equal (8) |

The counts are the reversed run's: the order of the threads changes no state (gate H6 passes in both logs).

### Arms LZextra and LZb (three jobs beyond the task's queue, for the fourth round)

The task's queue never takes an exchange to its fourth round (`round4` 0 on both sides, in 327 482 exchanges made), so that part of the law was not held by it. Spike 8 found the fourth round in the bare scene `rise:Oil`; it was run under the check without the tick boundary and with it (`SPK_BOUNDARY=1`, the reference arm `LZb`), and `riserow:Oil` beside it.

| job | calls | differing | steps / counts differing | transfers | exchanges wanted | exchanges made | round4 | seats | fall_pairs | way_skips | waits | rows |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| b:rise:Oil | 1 410 | 0 | 0 / 0 | 0 | 16 514 | 6 953 | 5 | 13 710 | 0 | 0 | 7 151 | no reference under LZ without the boundary; the same row with and without the check |
| b:riserow:Oil | 3 094 | 0 | 0 / 0 | 0 | 15 510 | 110 | 0 | 0 | 0 | 0 | 15 400 | equal (1) |
| b:rise:Oil with the boundary | 1 347 | 0 | 0 / 0 | 0 | 14 350 | 3 278 | 27 | 6 326 | 0 | 0 | 7 664 | equal (1) |

`b:rise:Oil` without the boundary has no row in `ctl10`; the same job run in the copy without `A3_CHECK` gives the same `CRSR` line as under the check (hash -3142578552034732728, 920 live), so the check does not move the run.

## What the table says

- **0 differing calls in 50 208**, and no call in which the build's steps or its counts part from the spike's own.
- Every count of the plan's decision 5 is above 0 over the task's queue but `round4`; with the extra jobs `round4` is 32.
- The reversed order is in the check (1 186 calls) and the shuffled one (1 186 calls).
- None of the tree's asserts fired (no script error line in any log; the runs carry no debugger, and Godot's debug build still evaluates `assert`).

## Four classes in one pair (Task F4's review, fix round 1)

The queue above holds no scene of four liquids, and two exchanges made in one pair need four classes: that part of the law was held by nothing here. `four/` holds what was added for it: the unit sweep's generated pairs (two to four classes) run through the build and through the spike's code, one phase a pair, under the three walks, and a first look at a scene of four liquids under the check. See `four/README.md`.
