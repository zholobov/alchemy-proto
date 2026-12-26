# Four classes in one pair, held to the spike's code (amendment 3, Task F4's review, fix round 1)

Run on 2026-12-26 in the scratch copy `a3dev`, as the check beside this folder was. The review of Task F4 found that two exchanges made in one pair, which need four classes, were held by nothing: the check's queue holds no scene of four liquids, and no unit test made two exchanges in a pair. Two things were run for it.

**Answer: the build and the spike's code agree on every pair and every call compared.** 600 generated pairs under three walks: 0 differing, 51 plans with two exchanges made on each side. Two scenes of four liquids: 4 535 and 4 211 settle calls, 0 differing.

## (a) The unit sweep's pairs through the build and through the spike's code

- The pairs are the unit sweep's (`tests/unit/liquid_settle_sweep.gd`, seeds 0 to 599), built in the copy from the same file copied byte for byte. `laid hash` in a closing line is a hash over every pair's particle words as laid: 142786215562274 in the copy and in the tree (`tree_sweep_counts.txt`, the unit sweep's own counts and that hash, printed by a scratch runner in the tree through `tests/godot_safe.sh`).
- The tool is `tests/perf/liquids/settling/a3_four.gd` in the copy (`a3dev_four.patch` holds it whole as an added file, with the scene of part (b)). For each pair and each walk: a copy of the state (`LiquidParity.copy_of`), the pair's one phase by the build (`LiqSettlePhase.run_phase`) on the copy, the same phase by the spike's code (`LiqSettleFlat.run_phase` under LZ) on the state, then `LiquidParity.compare` of the two and the build's order words, which must all be zero.
- The walks: no flag; `REVERSED` on both sides; `SHUFFLED` with `REVERSED` on the build's side against `REVERSED` under the spike's switch `shuf`.
- Beside the states, each pair compares the counts of its one phase: the steps (the spike's `LiqSpike.last_sum`), the exchanges wanted and made (the spike's own counters `x_wanted` and `x_made`, which the spike's code already held), the fourth rounds, the seats, the fall pairs, the way skips and the waits. "Two exchanges made" on the spike's side is `x_made` growing by 2 or more in the pair's phase.
- Headless, no debugger, under `timeout`, one process; exit 0, no script error line.

`a3_four.txt` holds the three closing lines. The same figures under each of the three walks:

| classes of the pair (of particles that take part) | pairs | plans with two exchanges made, build | the same, spike | differing | counts differing |
|---|---|---|---|---|---|
| 1 | 11 | 0 | 0 | 0 | 0 |
| 2 | 226 | 0 | 0 | 0 | 0 |
| 3 | 187 | 0 | 0 | 0 | 0 |
| 4 | 176 | 51 | 51 | 0 | 0 |
| **together** | **600** | **51** | **51** | **0** | **0** |

The counts over the 600 pairs, equal on both sides: steps 53 349, exchanges wanted 622, made 480, fourth rounds 0, seats 716, fall pairs 60, way skips 23, waits 204.

**The comparison can see a break of the second exchange alone** (`a3_four_broken_sums.txt`): with the four lines that move the plan's running sums after an exchange taken out of the copy's `settle_plan.gd` (the first exchange of a pair is then as before; a second one is planned on the sums as the single transfers left them), the tool reads 9 differing pairs and 10 pairs whose counts differ under each walk, the first at seed 67, a pair of four classes (the build then makes two exchanges in 54 pairs for the spike's 51). The file was restored from the tree's and compared.

What this does not hold: no generated pair takes an exchange to its fourth round (0 on both sides; the scenes `b:rise:Oil` of the check and `w:four` below do).

## (b) A first look at four liquids in one bowl

A record, not a gate: there is no reference row for it. `w:four` is the runner's `w:three` with a fourth liquid: the sandbox, the spigot pouring mercury, water, oil and acid in turn, 30 ticks each (120 ticks of pour), 600 ticks run; `w:four:15` the same with 15 ticks each. Both ran under the check (`A3_CHECK=1`, arm LZ, on the twin). `w_four.txt` holds their lines: the runner's `CRSR` and `RUN96END`, the check's closing line, the end state's rows (`LAYER`, the amount of each liquid in each row of cells, a print added to the copy's runner) and each liquid's mean height at the last tick (`MEAN`, computed by `means.py` from the last course line).

| scene | settle calls compared | differing | steps / counts differing | fourth rounds (build, spike) | asleep from tick | ticks run | `unsorted` at the end |
|---|---|---|---|---|---|---|---|
| `w:four` (30 ticks each) | 4 535 | 0 | 0 / 0 | 1, 1 | 379 | 600 | 8 911 q |
| `w:four:15` | 4 211 | 0 | 0 / 0 | 0, 0 | 352 | 600 | 0 |

Both pools come to rest (the twin sleeps, 259 and 292 ticks after the pour stops) and stay asleep to the end.

**The layers of `w:four` at the end**, top row first (amounts in cells, a cell being 1 048 576 q; the rows' widths are the vessel's):

| row | cells wide | oil | water | acid | mercury |
|---|---|---|---|---|---|
| 66 (the surface, a third full) | 45 | 14.72 | 0.07 | 0.08 | |
| 67 | 39 | 12.98 | 25.93 | 0.03 | 0.03 |
| 68 | 33 | | 1.69 | 27.58 | 3.73 |
| 69 | 23 | | | | 23.00 |
| 70 | 1 | | | | 1.00 |

The mean heights are in density order: oil 66.970, water 67.392, acid 68.292, mercury 69.250 rows from the top. Read by rows the four liquids lie in density order, each about a row deep, with these leftovers: 87 388 q of acid and 77 151 q of water in the surface row among the oil, and 35 340 q of mercury and 30 666 q of acid in the water's row. They are small (each under a tenth of a cell), the measure reads `unsorted 8911` q at the end (which of them it counts was not looked into), and the pool fell asleep with them in place. The build and the spike's code leave them alike (0 differing calls), so they are the law's under LZ and not the build's. `w:three` under the same arm ends with `unsorted 0` (the check's record `LZ/run96__w_three.txt`).

`w:four:15` is too shallow to show four layers: 55 cells of liquid in a bowl whose rows are 23 and 33 cells wide, so the oil and the water share one row (mean heights 68.246 and 68.250) and the acid and the mercury the next (69.430 and 69.503). Its measure reads `unsorted 0`.

A first run of `w:four` was stopped by its own task at tick 109 of 600 and started again with a longer time cap, because the whole unit suite was running beside it and the first cap would have cut it; nothing of it is recorded here.

## Files

- `a3dev_four.patch`: this round's change to the copy: the tool `a3_four.gd` (added) and the scene `w:four` with the `LAYER` print in `spk_run96.gd`. Beside it the copy took the tree's `tests/unit/liquid_settle_sweep.gd` unchanged.
- `a3_four.txt`, `a3_four_broken_sums.txt`: the tool's lines, as it stands and with the break above.
- `tree_sweep_counts.txt`: the unit sweep's counts in the tree and the hash of the pairs as laid.
- `w_four.txt`, `means.py`: the two scenes' lines and the tool that computed the `MEAN` lines.
