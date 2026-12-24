# Spike 5, part 2: six questions about arm F9

**Status: done, with the gaps of section 9.** Questions 1 to 6 are answered. The recommended arm does not change: neither of the brief's conditions for an F11 is met (no named switch meets K8; the pit's remedy holds, not without cost). K8's cause is found, S5's quiet gate, and a one-condition change that meets K8 was measured and is left for a ruling (sections 4.2, 4.5 and 8.2).

Two labels are used for arms that were run through sets so that they can be judged on figures; neither is a recommendation: **F11** = F9 + `relief1` (question 4's remedy in its narrower form) and **F12** = F11 + `loudx` (the quiet gate lifted for the exchanges only).

The brief is `brief-2.md`. Part 1's records (`report.md`, `spike.diff`, `logs/`, `tools/`) are as they were. Everything here is the twin, run headless in the worktree at `079f573`; no device code was written. F9 is `LIQ_SPIKE=flat,change,both,paceup,paydue`; R0 is the tree's own stage (no `LIQ_SPIKE`). Every switch of this part is behind `LiqSpike` and off by default: with them off, F9 reproduces part 1's end hash in 103 of 103 scenes run again, and the tree's laws theirs in the three scenes run again under them (gen:2:11:13:4, pour:Water, pour2:mw). Part 2's logs are under `logs/P2_*`, its tools under `tools/` (`spk_fixtures.gd`, `spk_dump2.gd`, `q1_table.py`, `q2_table.py`, `q2_fix_table.py`, `q3_table.py`, `q3_ticks.py`, `q3_curve.py`, `q5_table.py`, `fam_cmp.py`, `cost_arm.sh`, `collect2.sh`), the worktree's whole change in `spike-2.diff`. Ticks written `+n` are counted from the scene's stop (the end of its last pour).

## 1. The answers

**Question 1: are F9's rests fixed points of the tree's descent? In 71 of 104 scenes, yes; in the other 33 the tree still takes something, and what it takes is small.** In those 33 the tree's stage, run once on F9's rest, takes 1 to 32 candidates (the median 3); carried on for 60 ticks under the tree's laws, 32 of them move a cell's fill by at most 31 729 q, change no drawn cell and are asleep again within 12 ticks. The 33rd is pour2:wm, where the tree parts two liquids that F9 left sharing ledge cells (61 drawn cells change, asleep again 20 ticks on). No scene is unsorted, over-full or holed after the 60 ticks, and the tree does not mend F9's pit either (section 2).

**Question 2: can F9 rest in a wrong state? Yes: 6 of 45 fixtures, three shapes.** (i) The bead: a particle alone of its key in its pair and larger than S13's optimum has no prefix crossing, no receiver for a share and no partner for a change, so F9 rests with two liquids in one cell beside an empty one where the tree moves one out (h:bead, h:bead_w3, h:bead_ledge, h:keys_pair; pour2:wm's ledge cells are the same shape in a scene). (ii) A sealed column of three liquids (f:three_uneven): a cell over a cell by 936 q, under the dead band; F9 never sorts it and never sleeps in 1 500 ticks, the tree sorts it from tick 329. (iii) A sealed well with a key a particle (e:well_keys): F9 makes none of 17 971 exchanges it wants and never sorts; the tree sorts from tick 10. The remedies tried are not recommended: `over` and `over1` (the tree's whole move past the optimum) mend the bead on the fixtures and cost the scenes 21 to 131 ticks of sorting; `relief` mends (ii) and costs two liquids their sorting time; nothing narrow was found for (iii). In the other direction three fixtures rest unsorted under the tree and sorted under F9. The brief's shapes a to d and g show no difference of state (section 3).

**Question 3: K8. No: none of the three switches meets it, and together they are not the cause.** pour2:wm is sorted +36 under `twice`, +48 under `swap`, +46 under `change1,changeroom` (F9 +45, the tree +24, the line 30). What is left is S5's quiet gate: under both laws a scene is sorted in the tick or two in which its last pair of two liquids goes quiet, and that comes later under F9 (gen:2:11:13:4 +20 for +13, pour2:mw +25 for +13). With the gate lifted for F9's exchanges only (the switch `loudx`, first run as a diagnostic) pour2:wm is sorted at +18 and asleep at +26, pour2:mw sorted at +20, gen:2:11:13:4 at +15, all inside the line, and the family rests sooner than under the tree (median wait 19 ticks for 21; F9 24) with every gate of the family, the order set and the small sets passing, K7's landing speed included. It changes something F9 kept from the tree and is not one of the brief's remedies, so it is not folded in: sections 4.5 and 8.2 have what was run and what was not (the sink set and the device's form above all), for a ruling.

**Question 4: K5. The remedy holds, not without cost: the pit of pour:Water rests at 1 048 576 q, a cell exactly, and H4 fails in the same scene by its letter.** The brief's form (`relief`) costs two liquids their sorting (a3:5 sorted at tick 78 for 42); the same exemption in a pair of one class only (`relief1`) has no such cost and gives the two pours the same rows. Under either, the pit holds 1 275 294 q at the end of one tick during the pour (tick 58), which H4 reads in the pours; such ticks come under every law at about the same rate (in the family the tree has 2, F9 3, this arm 1) and whether the exemption makes this one was not isolated. Besides that pour:Water is asleep at tick 106 for F9's 92 (the tree 95), with a spread of 59 557 q for 29 704 q. So it is not folded in as a recommendation; F9 + `relief1` was run through the sets as F11 for the choice: the family 58 of 58 at rest within 50 ticks with the median wait F9's 24, the sink set on F9's hashes, the order set equal reversed and shuffled, 81 of 83 gate lines passing (not K8, not H4 for the pours; K5 passes), the step counts F9's to the step (sections 4.4, 5 and 8.1).

**Question 5: why fewer particles? The size rule's mend: 148 mends in pour:Water for the tree's 11, 1 011 in pour2:mw for 240.** F9's share takes as its giver the first particle of the class that does not cross, whatever its size, where the tree's takes the largest; small givers are drawn under SIZE_MIN_Q and mended away at the tick boundary. No rule of F9 removes a particle. There is a floor in effect: the count stops changing when the scene sleeps (the last change at tick 89 in pour:Water, 239 in pour2:mw) and no run shows it still falling at its end. Full cells at rest are not thinned: 11.58 particles in the mean for the tree's 10.58 in pour:Water (the least 10 for 8), 8.11 for 9.28 in pour2:mw (the least 5 under both).

**Question 6: the sets not run.** deep under F9 is as the record (neither column at rest within its 60 ticks, H1 to H5 PASS, 12.5 % and 13.2 % fewer particles). pockets: none of the 40 fixtures stops the twin under F9, where the record has 2 of 40. width:vessel comes to a right state and passes H1 to H5 (the width set is now complete: 21 of 21 at rest), but rests at +126 where the record rests at +79, with a spread of 161 977 q for 90 395 q: no particle moves from tick 250, and the stage alone goes on passing amounts for 60 ticks more. With the three sets added the gates over F9's logs read 112 of 114 (K8 and K5 not passing, as in part 1).

## 2. Question 1: are F9's rests fixed points of the tree's descent?

What was run. Every scene of the family, outside, pours, pours2, heap, rows, flips, odd and game sets under F9 with the helper `tests/perf/liquids/settling/spk_fixed.gd` on (the environment's `SPK_FIXED`; logs `logs/P2_Q1`). At a scene's held rest the helper (1) runs the tree's settle stage once on a copy of the state, as `SettlingMeasure.settle_alone` does (`LiqSettle.run` with a tally), and counts what it takes; (2) asks `SettlingMeasure.fixed_point_of` of the copy under the laws in the tree (24 substeps of the tree's whole solver with the sleep's skip off); (3) carries the scene itself on under the laws in the tree for 60 ticks, the first tick with the skip off (a sleeping solver skips its substeps and would never ask), and counts the candidates taken, the cell-ticks whose drawn state changed (R327's measures, `spk_seen.gd`), the greatest change of one cell's fill between two tick ends, and the tick from which the solver sleeps again. 104 scenes came to rest (the family's 58, outside 8, rows 19, heap 4, flips 4, odd 4, the two pours, the two pours2, and three of the game set: fill_10, laid_scaled, poured). The run is F9 itself: the end hashes of 103 scenes of 103 compared equal part 1's.

The sentence. In 71 of the 104 scenes F9's rest is a fixed point of the tree's stage, and of the tree's whole solver (the two readings agree in all 104); in the other 33 the tree's stage still takes 1 to 32 candidates, the largest thing it moves a whole particle of 206 100 q (pour2:wm), and what that comes to in the picture is nothing in 32 of the 33 (no drawn change; the tree sleeps again within 1 to 12 ticks, the fill of a cell moves by 31 729 q at most) and 61 drawn changes over 20 ticks in one, pour2:wm.

What the tree takes in the 33, by its kinds. In 13 of them it is a whole particle moved and a share back (or a few of each): F9 stopped where every share left was under the dead band, the tree gets under the dead band by moving a whole particle past the optimum and sharing the excess back; the net is small (over the 32 scenes other than pour2:wm the greatest fill change of a cell in the 60 ticks is 0 to 31 729 q, under 4 096 q in 23). In the other 20, two-liquid scenes all, an exchange share or an exchange with change is among them (in 9 nothing else): a trade F9 could not deliver. No scene is unsorted, over or holed at the end of the 60 ticks, and the tree carried on from F9's rest does not mend the pit either: pour:Water's pit cell reads 1 049 113 q at the end of the 60 ticks as at their start. pour2:wm is the one scene where the change can be seen (61 drawn cells change; none in any other scene). F9's run of it left liquid standing on the vessel's ledges: the probe's beads measure reads 1 974 524 q at F9's rest and 0 q at the tree's own rest of that scene. The dump of that rest (`tools/spk_dump2.gd`, `logs/P2_dump/pour2_wm_F9.txt`) shows 18 ledge cells of one or two particles each (rows 39 to 65), and in 6 of them one particle of each liquid in the one cell ((2, 39), (3, 45), (93, 45), (91, 50), (88, 54), (73, 65)). Carried on under the tree, the six are taken apart: the tree moves one of the two particles into the cell beside it (at (2, 39) the mercury's 74 647 q, at (93, 45) the water's 122 739 q, which is the scene's greatest fill motion), and the pool's top rows trade a little; the state is asleep again 20 ticks on. The liquid stays on the ledges under the tree too: the beads measure reads 1 974 524 q after the 60 ticks as before them, and the spread 70 400 q for 72 907 q. So the tree does not mend what F9's run left there; it only parts the two liquids of a shared cell. Section 3 has that mechanism on a fixture (the bead, h), and section 4.3 how the liquid came to be on the ledges.

| set | scenes at rest under F9 | fixed points of the tree's stage (0 candidates) | not fixed points | the most candidates the tree takes | the largest amount of one particle moved, q | scenes with a drawn change in the 60 ticks |
| --- | --- | --- | --- | --- | --- | --- |
| family | 58 | 38 | 20 | 8 | 107135 | 0 |
| flips | 4 | 2 | 2 | 8 | 78561 | 0 |
| game | 3 | 1 | 2 | 3 | 63983 | 0 |
| heap | 4 | 4 | 0 | 0 | 0 | 0 |
| odd | 4 | 2 | 2 | 14 | 120324 | 0 |
| outside | 8 | 7 | 1 | 16 | 86092 | 0 |
| pours2 | 2 | 0 | 2 | 32 | 206100 | 1 |
| pours | 2 | 1 | 1 | 12 | 47836 | 0 |
| rows | 19 | 16 | 3 | 17 | 189377 | 0 |
| all | 104 | 71 | 33 | 32 | 206100 | 1 |

| scene | at rest under F9 from | candidates the tree's stage takes at that rest | in cells | the largest amount moved by one, q | drawn changes in the 60 ticks | the greatest fill change of a cell, q | asleep again from |
| --- | --- | --- | --- | --- | --- | --- | --- |
| fill:7/16 | 26 | 2: 1 move b to a, 1 share | 2 | 38229 | 0 | 2636 | +1 |
| fill:9/16 | 28 | 3: 1 move a to b, 1 move b to a, 1 share | 2 | 47800 | 0 | 1465 | +1 |
| fill:15/16 | 27 | 3: 1 move a to b, 1 move b to a, 1 share | 2 | 53248 | 0 | 1586 | +1 |
| a3:1 | 61 | 1: 1 move b to a | 2 | 21364 | 0 | 19742 | +1 |
| gen:1:3:11:2 | 31 | 2: 1 exchange share, 1 exchange with change | 3 | 27177 | 0 | 0 | +2 |
| gen:1:6:8:4 | 61 | 2: 1 exchange share, 1 exchange with change | 3 | 21846 | 0 | 3883 | +3 |
| gen:1:6:11:4 | 67 | 6: 1 move a to b, 1 share, 1 exchange share, 3 exchange with change | 6 | 37241 | 0 | 31729 | +3 |
| gen:1:6:13:4 | 44 | 1: 1 move b to a | 2 | 25087 | 0 | 12124 | +2 |
| gen:1:11:8:4 | 76 | 2: 1 exchange share, 1 exchange with change | 3 | 20015 | 0 | 0 | +1 |
| gen:1:11:11:4 | 75 | 2: 1 move a to b, 1 share | 2 | 33880 | 0 | 31729 | +3 |
| gen:2:3:8:4 | 39 | 2: 1 exchange share, 1 exchange with change | 3 | 27851 | 0 | 610 | +2 |
| gen:2:3:11:4 | 46 | 2: 1 exchange share, 1 exchange with change | 3 | 28480 | 0 | 1878 | +2 |
| gen:2:6:8:4 | 47 | 3: 1 move b to a, 1 exchange share, 1 exchange with change | 5 | 22451 | 0 | 3013 | +2 |
| gen:2:6:11:4 | 54 | 8: 1 move a to b, 1 move b to a, 1 swap, 3 share, 1 exchange share, 1 exchange with change | 9 | 78561 | 0 | 1241 | +1 |
| gen:2:6:13:4 | 52 | 3: 1 share, 1 exchange share, 1 exchange with change | 4 | 10826 | 0 | 10454 | +3 |
| gen:2:11:8:2 | 55 | 2: 1 exchange share, 1 exchange with change | 3 | 1666 | 0 | 833 | +2 |
| gen:2:11:11:2 | 67 | 5: 1 move a to b, 1 move b to a, 1 swap, 1 share, 1 exchange share | 3 | 107135 | 0 | 1766 | +3 |
| gen:2:11:11:4 | 72 | 5: 2 exchange share, 3 exchange with change | 7 | 29392 | 0 | 756 | +3 |
| gen:2:11:13:2 | 57 | 3: 1 share, 1 exchange share, 1 exchange with change | 4 | 44745 | 0 | 2446 | +3 |
| gen:2:11:13:4 | 80 | 3: 2 exchange share, 1 exchange with change | 4 | 2154 | 0 | 943 | +2 |
| gen:2:6:11:4 | 54 | 8: 1 move a to b, 1 move b to a, 1 swap, 3 share, 1 exchange share, 1 exchange with change | 9 | 78561 | 0 | 1241 | +1 |
| fill:7/16 | 26 | 2: 1 move b to a, 1 share | 2 | 38229 | 0 | 2636 | +1 |
| game:fill_10 | 50 | 3: 1 move a to b, 1 move b to a, 1 share | 2 | 43691 | 0 | 2985 | +1 |
| game:poured | 134 | 2: 1 exchange share, 1 exchange with change | 3 | 63983 | 0 | 9561 | +3 |
| odd:pocket | 18 | 14: 2 move a to b, 6 move b to a, 6 share | 12 | 120324 | 0 | 8171 | +3 |
| odd:pile | 35 | 7: 1 move a to b, 2 move b to a, 1 swap, 2 share, 1 exchange share | 6 | 85227 | 0 | 1600 | +12 |
| a1w | 29 | 16: 3 move a to b, 7 move b to a, 6 share | 14 | 86092 | 0 | 1789 | +1 |
| pour2:mw | 245 | 31: 7 move a to b, 12 move b to a, 11 share, 1 exchange share | 28 | 148914 | 0 | 2623 | +2 |
| pour2:wm | 258 | 32: 7 move a to b, 13 move b to a, 1 swap, 10 share, 1 exchange share | 32 | 206100 | 61 | 122739 | +20 |
| pour:Water | 92 | 12: 6 move b to a, 6 share | 12 | 47836 | 0 | 1791 | +2 |
| rows:mix:1:7:half | 26 | 17: 6 move a to b, 6 move b to a, 5 share | 12 | 121457 | 0 | 2277 | +1 |
| rows:mix:0:8:half | 34 | 14: 1 move a to b, 4 move b to a, 1 swap, 2 exchange, 4 share, 2 exchange share | 11 | 189377 | 0 | 4591 | +2 |
| rows:drop:oil | 20 | 12: 6 move b to a, 6 share | 12 | 131142 | 0 | 23643 | +5 |

The 71 fixed points (0 candidates, 0 q, 0 drawn changes, the tree's solver asleep from the first tick after the forced one): family: fill:6/16, fill:8/16, fill:10/16, fill:11/16, fill:12/16, fill:13/16, fill:14/16, fill:16/16, a1, a3:0, a3:2, a3:3, a3:4, a3:5, a5, a7, a8, a6, gen:1:3:8:2, gen:1:3:8:4, gen:1:3:11:4, gen:1:3:13:2, gen:1:3:13:4, gen:1:6:8:2, gen:1:6:11:2, gen:1:6:13:2, gen:1:11:8:2, gen:1:11:11:2, gen:1:11:13:2, gen:1:11:13:4, gen:2:3:8:2, gen:2:3:11:2, gen:2:3:13:2, gen:2:3:13:4, gen:2:6:8:2, gen:2:6:11:2, gen:2:6:13:2, gen:2:11:8:4; flips: gen:2:6:8:2, gen:2:6:11:2; game: game:laid_scaled; heap: heap:Mercury, heap:Water, heap:Acid, heap:Oil; odd: odd:sealed, odd:three; outside: lay:2:m, lay:4:m, lay:6:m, t3:1, thin:2:m, thin:4:m, thin:6:m; pours: pour:Mercury; rows: rows:mix:3:5:half, rows:mix:3:5:alt, rows:mix:3:5:floor, rows:mix:3:5:surface, rows:mix:3:5:oil, rows:mix:3:5:iron, rows:film:1:3, rows:film:0:3, rows:film:0:1, rows:film:0:4, rows:film:0:4:oil, rows:drop:floor, rows:drop:layer, rows:drop:eighth, rows:rec:acid_water, rows:rec:water_oil.

## 3. Question 2: can F9 rest in a wrong state?

What was run. `tools/spk_fixtures.gd` builds each fixture on a bare twin (no world, as the probe's FORM_TWIN scenes: `SettlingScenes._twin` over a ring of wall, the liquid laid at rest particle by particle at the ambient energy) and runs it under the arm of `LIQ_SPIKE` to a held rest or 300 ticks, without the tick boundary (no particle is mended or divided, so the keys and amounts stay as laid); the measures are the probe's (`SettlingMeasure.measure_state`, `rest_tick`, `sorted_from`, `fixed_point_of`), the books are the amounts by substance against the start and the stage's own count. 45 fixtures, each under F9 and under R0 (logs `logs/P2_fixtures/F9.txt`, `R0.txt`; `F9_long.txt` and `R0_long.txt` hold three of them run to 1 500 ticks; the `stuck_*.txt` files four of them under each part-2 switch). A box is its interior inside a ring of wall, so every box is closed; "air above" is an empty row over the liquid, "sealed" is none. Books were kept in every fixture under every arm.

### 3.1 Where F9 rests, or stands, in a state the tree does not

Three shapes were found. None of them is one of the brief's a to d; two need a condition the pours do not make often (a particle alone of its key in its pair), the third needs three liquids in a sealed column.

**The bead (h:bead, h:bead_w3, h:bead_ledge, h:keys_pair).** One particle of mercury (100 000 q) and one of water (200 000 q) in one cell beside an empty cell. F9 rests with both in the one cell (spread 300 000 q, at rest from tick 2); the tree moves the mercury into the empty cell (spread 100 000 q). The same on a ledge and in the middle of a floor three wide, and with one liquid when the particles have keys of their own (h:keys_pair: 200 000 and 150 000 q in a cell beside 100 000 q: F9 rests at 350 000 against 100 000, the tree moves the 150 000 and rests at 200 000 against 250 000).
The mechanism, from the code's conditions. F9's single transfer of a class passes whole particles by the prefix rule only while their sum is at or under S13's optimum, and the remainder as a share to a particle of the same key in the other cell, or as a crossing with change against another particle of the key in the giving cell. A particle that is alone of its key in the pair's two cells and larger than the optimum has none of the three: nothing is delivered and the pair is at F9's rest. The tree's candidate 1, the move, takes any whole particle whose move lowers S6 strictly, which reaches to twice the optimum. In h:bead the mercury's optimum is between 50 000 and 60 000 q (half its amount, and a little more for the water that stands on it), its one particle is 100 000 q; the water's optimum is 150 000 q, its particle 200 000 q. h:bead_even is the control (mercury 200 000 q, water 100 000 q: the water is under its optimum, crosses whole, and F9's rest is the tree's), and h:lone_on_other another (no move lowers S6, both rest as laid).
A remedy was tried and is not recommended. The switch `over` (a single transfer that delivered nothing is tried as the tree's move: the smallest particle of the class without an order crosses whole when that leaves no cell over a cell that was not and S6's value of it is strictly under 0) and its narrower form `over1` (only when the walk found no particle of the key in the other cell) both give the tree's end state on all four fixtures (`F9over.txt`, `F9over1.txt`). On the scenes they cost far more than they mend: gen:2:11:13:4 sorts at tick 88 under `over` and 91 under `over1` (F9 67, the tree 60), pour2:wm sorts 176 ticks after its stop under `over` (F9 45). 340 to 388 such crossings in gen:2:11:13:4, 5 128 in pour2:wm. It is narrow in its condition and keeps the form (one candidate a class of a pair, valued against nothing but 0), but it is not general in its effect, so it is left out.

**The sealed column of three liquids (f:three_uneven).** A well one cell wide and three high, sealed: sevenths of mercury over fifths of water over sixths of oil, one key a liquid. The tree sorts it from tick 329 and rests from 355 (`R0_long.txt`). F9 does neither in 1 500 ticks: it stands with 1 496 198 q unsorted, never asleep, the same cells at tick 300 and at tick 1 500. The state it stands in: the top cell over by 936 q and the middle cell short by 936 q. The relief of 936 q is a share under the dead band (S11, 1 024 q) and no whole particle is that small, so F9 takes nothing for it. While it stands, the stage's debug print of the last tick (`dbg_three_uneven.txt`) shows the pair of the top and middle cells starting 8 substeps of 12 with all twelve particles of the two cells in the top cell's list (fills 2 097 152 and 0 q) and moving the same five back down each time (84 098 moves a to b in the tally over 1 500 ticks), and the pair below planning its exchange of mercury against oil 2 381 times and delivering it 15 times (2 366 "nothing deliverable on a side"). What carries the five particles up between two stages was not traced. With the dead band lifted for the relief of a cell over a cell (question 4's switch `relief`) the same fixture sorts from tick 267, earlier than the tree; with `twice` it comes to 767 q unsorted at tick 300, with `loudx` to 533 q; `swap`, `change1,changeroom` and `relief1` (the form recommended in section 5: it acts in pairs of one class, and this pair holds three) leave it as F9 does.
So this is the pit's defect (K5) in a place where it costs the order and the sleep and not 537 q of fill: a cell over a cell by less than the dead band, which F9 cannot relieve. In the tree the same amount is under the same dead band, and the tree gets past it by a whole move and a share back (section 2).

**The sealed well with a key a particle (e:well_keys).** One cell wide, two high, sealed: sevenths of mercury over fifths of water, every particle a key of its own. The tree sorts it from tick 10 (and is not asleep within 1 500 ticks: one particle keeps a velocity). F9 never sorts it and is never asleep (`F9_long.txt`): 17 971 exchanges wanted, none made (10 052 nothing deliverable on a side, 7 919 unequal after the three rounds), 70 081 relief moves b to a. With a key a particle no share has a receiver, so an exchange can only be whole particles both ways, and no prefix of the sevenths equals a prefix of the fifths short of the whole cell; why the whole cell both ways is not made here, as it is with air above, was not traced. The same well with a row of air above it (e:well_keys_open) F9 sorts in 2 ticks and the tree does not sort at all (below). Under `loudx` the sealed one comes to rest at tick 13 with 149 796 q unsorted; under every other switch it is as under F9.

### 3.2 Where both rest wrong, or only the tree does (the tree's own limits)

- e:step (one liquid, a key a particle, a step): both rest at 5, 4, 3 and 4 eighths of a cell in the four columns of the upper row, spread 262 144 q: a whole particle is the least that can pass and no move of one lowers S6 strictly. With one key (e:step_one_key) both level to 5 244 q.
- e:layer_uneven, e:layer_sealed, e:well_keys_open (a layer of mercury over water, a key a particle, amounts of no common measure): the tree rests unsorted from tick 2 or 3 with the whole layer of 1 048 576 q a column above the water (it takes nothing at all: no candidate of its builders trades unequal particles in full cells). F9 sorts all three by tick 2: its exchange of a whole cell both ways is one planning.
- f:three_keys (the sealed column of three liquids, a key a particle): the tree rests as laid (2 097 152 q unsorted, from tick 2). F9 rests from tick 9 with 1 797 560 q unsorted and with the middle cell at 1 098 508 q over a floor cell at 998 644 q: 49 932 q of compression that no particle of a key of its own can relieve (the probe's `over` measure reads 0 there). Both are wrong; F9's rest is wrong in one more way.
- f:three (eighths, one key a liquid, sealed, one wide): sorted under both (F9 from 186, the tree from 199), and under F9 not asleep in 1 500 ticks (the tree rests from 281). f:three_w2 (two wide) rests sorted from 17 under both.

### 3.3 The brief's a to d and the rest: no difference of state

- a (a sliver of the denser alone at the surface, 500, 5 000 and 20 000 q, one and three wide): both sink it and rest sorted; one wide at tick 11 against 10 or 11, three wide at 7 to 9 against 7 to 11, with spreads of 5 336 to 14 861 q against the tree's 7 375 to 14 520 q.
- b (a sliver of the lighter alone at the floor under the denser) and g1 (the sliver inside a full cell of the denser, part 1's F8 shape, open and sealed): both rest sorted at every size and at the same ticks (2 or 3).
- c (wrong order in a sealed well, no equal prefixes): both sort; F9 later, at 15 and 14 against 5 (c:prefix, c:small), the same at two wide (tick 2).
- d (every particle at the ceiling or within the dead band of it): both sort from tick 4 and rest at 5 to 7.
- g2, g4 (one large particle of mercury over a full cell of water), g5 (a's sliver with a key a particle): the same under both, to a tick. g3 (a floor cell 800 q richer than the level beside it): F9 rests with a spread of 2 042 q, the tree with 800 q: the dead band, as in part 1.

The table (300 ticks at most; "NOT at rest" rows are the ones run on to 1 500 ticks in 3.1 and 3.2):

| fixture | what it is | F9 | R0 (the tree) |
| --- | --- | --- | --- |
| a:w1:500 | a. a sliver of mercury alone at the surface above a full cell of water, one cell wide, air above, the sliver 500 q | at rest from 11; sorted; spread 0 q; books kept | at rest from 11; sorted; spread 0 q; books kept |
| a:w3:500 | a. the same in a box three cells wide (a full row of water), the sliver 500 q | at rest from 7; sorted; spread 5336 q; books kept | at rest from 7; sorted; spread 7375 q; books kept |
| b:w1:500 | b. a sliver of water alone at the floor under a full cell of mercury, one cell wide, air above, the sliver 500 q | at rest from 2; sorted; spread 0 q; books kept | at rest from 2; sorted; spread 0 q; books kept |
| b:w3:500 | b. the same three cells wide (the sliver in the middle floor cell, mercury beside and above it), the sliver 500 q | at rest from 3; sorted; spread 293 q; books kept | at rest from 3; sorted; spread 528 q; books kept |
| g1:in:500 | g. a sliver of water inside a full floor cell of mercury, a full cell of mercury and one of water over it, air above, the sliver 500 q | at rest from 2; sorted; spread 0 q; books kept | at rest from 2; sorted; spread 0 q; books kept |
| g1:sealed:500 | g. the same sealed (no air), the sliver 500 q | at rest from 2; sorted; spread 0 q; books kept | at rest from 2; sorted; spread 0 q; books kept |
| a:w1:5000 | a. a sliver of mercury alone at the surface above a full cell of water, one cell wide, air above, the sliver 5000 q | at rest from 11; sorted; spread 0 q; books kept | at rest from 10; sorted; spread 0 q; books kept |
| a:w3:5000 | a. the same in a box three cells wide (a full row of water), the sliver 5000 q | at rest from 9; sorted; spread 8546 q; books kept | at rest from 11; sorted; spread 12190 q; books kept |
| b:w1:5000 | b. a sliver of water alone at the floor under a full cell of mercury, one cell wide, air above, the sliver 5000 q | at rest from 2; sorted from 1; spread 0 q; books kept | at rest from 2; sorted from 1; spread 0 q; books kept |
| b:w3:5000 | b. the same three cells wide (the sliver in the middle floor cell, mercury beside and above it), the sliver 5000 q | at rest from 3; sorted from 1; spread 4630 q; books kept | at rest from 3; sorted from 1; spread 4630 q; books kept |
| g1:in:5000 | g. a sliver of water inside a full floor cell of mercury, a full cell of mercury and one of water over it, air above, the sliver 5000 q | at rest from 2; sorted from 1; spread 0 q; books kept | at rest from 2; sorted from 1; spread 0 q; books kept |
| g1:sealed:5000 | g. the same sealed (no air), the sliver 5000 q | at rest from 2; sorted from 1; spread 0 q; books kept | at rest from 2; sorted from 1; spread 0 q; books kept |
| a:w1:20000 | a. a sliver of mercury alone at the surface above a full cell of water, one cell wide, air above, the sliver 20000 q | at rest from 11; sorted from 6; spread 0 q; books kept | at rest from 10; sorted from 2; spread 0 q; books kept |
| a:w3:20000 | a. the same in a box three cells wide (a full row of water), the sliver 20000 q | at rest from 7; sorted from 3; spread 14861 q; books kept | at rest from 7; sorted from 2; spread 14520 q; books kept |
| b:w1:20000 | b. a sliver of water alone at the floor under a full cell of mercury, one cell wide, air above, the sliver 20000 q | at rest from 2; sorted from 1; spread 0 q; books kept | at rest from 2; sorted from 1; spread 0 q; books kept |
| b:w3:20000 | b. the same three cells wide (the sliver in the middle floor cell, mercury beside and above it), the sliver 20000 q | at rest from 3; sorted from 1; spread 19914 q; books kept | at rest from 3; sorted from 1; spread 19914 q; books kept |
| g1:in:20000 | g. a sliver of water inside a full floor cell of mercury, a full cell of mercury and one of water over it, air above, the sliver 20000 q | at rest from 2; sorted from 1; spread 0 q; books kept | at rest from 2; sorted from 1; spread 0 q; books kept |
| g1:sealed:20000 | g. the same sealed (no air), the sliver 20000 q | at rest from 2; sorted from 1; spread 0 q; books kept | at rest from 2; sorted from 1; spread 0 q; books kept |
| c:prefix | c. sealed well 1 by 2: mercury (5 particles) over water (6), no prefix of one equal to a prefix of the other | at rest from 16; sorted from 15; spread 0 q; books kept | at rest from 10; sorted from 5; spread 0 q; books kept |
| c:small | c. the same with every remainder of a mercury particle against the water's prefixes under SIZE_MIN_Q | at rest from 15; sorted from 14; spread 0 q; books kept | at rest from 10; sorted from 5; spread 0 q; books kept |
| c:w2 | c. the same shape two cells wide | at rest from 3; sorted from 2; spread 0 q; books kept | at rest from 3; sorted from 2; spread 0 q; books kept |
| d:ceil | d. sealed well: mercury (FRAC_ONE - 500 and 500 q) over water (FRAC_ONE - 700 and 700 q): no receiver has room | at rest from 6; sorted from 4; spread 0 q; books kept | at rest from 7; sorted from 4; spread 0 q; books kept |
| d:one | d. sealed well: one particle of a whole cell of mercury over one of water | at rest from 6; sorted from 4; spread 0 q; books kept | at rest from 6; sorted from 4; spread 0 q; books kept |
| d:one_two | d. sealed well: one whole-cell particle of mercury over two of water | at rest from 5; sorted from 4; spread 0 q; books kept | at rest from 5; sorted from 4; spread 0 q; books kept |
| e:step | e. one liquid, every particle a key of its own (equal eighths), a step two cells high beside one cell high, four wide, air above | at rest from 12; sorted; spread 262144 q; books kept | at rest from 12; sorted; spread 262144 q; books kept |
| e:step_one_key | e. the control: the same step with one key | at rest from 5; sorted; spread 5244 q; books kept | at rest from 5; sorted; spread 5244 q; books kept |
| e:layer | e. a layer of mercury over a layer of water, two wide, every particle a key of its own, equal eighths, air above | at rest from 3; sorted from 2; spread 0 q; books kept | at rest from 3; sorted from 2; spread 0 q; books kept |
| e:layer_uneven | e. the same with sevenths of mercury over fifths and sixths of water | at rest from 3; sorted from 2; spread 0 q; books kept | at rest from 3; UNSORTED 1048576 q; spread 0 q; books kept |
| e:layer_sealed | e. the same sealed | at rest from 3; sorted from 2; spread 0 q; books kept | at rest from 2; UNSORTED 1048576 q; spread 0 q; books kept |
| e:well_keys | e. sealed well 1 by 2: sevenths of mercury over fifths of water, every particle a key of its own | NOT at rest in 300 ticks; UNSORTED 1048576 q; spread 0 q; books kept | NOT at rest in 300 ticks; sorted from 10; spread 0 q; books kept |
| e:well_keys_open | e. the same with a row of air above | at rest from 3; sorted from 2; spread 0 q; books kept | at rest from 2; UNSORTED 1048576 q; spread 0 q; books kept |
| f:three | f. sealed well 1 by 3 of full cells: mercury over water over oil, eighths | NOT at rest in 300 ticks; sorted from 186; spread 0 q; books kept | NOT at rest in 300 ticks; sorted from 199; spread 0 q; books kept |
| f:three_w2 | f. the same two cells wide | at rest from 17; sorted from 16; spread 0 q; books kept | at rest from 17; sorted from 16; spread 0 q; books kept |
| f:three_uneven | f. the same one wide with sevenths, fifths and sixths | NOT at rest in 300 ticks; UNSORTED 1496198 q; spread 0 q; books kept | NOT at rest in 300 ticks; UNSORTED 711251 q; spread 0 q; books kept |
| f:three_keys | f. the same with every particle a key of its own | at rest from 9; UNSORTED 1797560 q; spread 0 q; books kept | at rest from 2; UNSORTED 2097152 q; spread 0 q; books kept |
| h:bead | h. a bead: one particle of mercury (100 000 q) and one of water (200 000 q) in one floor cell beside an empty cell | at rest from 2; sorted; spread 300000 q; books kept | at rest from 2; sorted; spread 100000 q; books kept |
| h:bead_w3 | h. the same in the middle of a floor three cells wide | at rest from 2; sorted; spread 300000 q; books kept | at rest from 2; sorted; spread 200000 q; books kept |
| h:bead_even | h. the control: mercury 200 000 q, water 100 000 q (the water is under its optimum and crosses whole) | at rest from 2; sorted; spread 100000 q; books kept | at rest from 2; sorted; spread 100000 q; books kept |
| h:bead_ledge | h. the bead on a ledge two cells wide over a drop of two rows | at rest from 2; sorted; spread 2397152 q; books kept | at rest from 2; sorted; spread 2297152 q; books kept |
| h:keys_pair | h. one liquid, three particles each a key of its own: 200 000 and 150 000 q in a cell, 100 000 q in the next | at rest from 2; sorted; spread 250000 q; books kept | at rest from 2; sorted; spread 50000 q; books kept |
| h:lone_on_other | h. one particle of water (250 000 q) beside a cell that holds 60 000 q of mercury only | at rest from 2; sorted; spread 190000 q; books kept | at rest from 2; sorted; spread 190000 q; books kept |
| g2:big_over | g. one particle of mercury at SIZE_MAX_Q alone above a full cell of water in eighths, one wide | at rest from 7; sorted from 2; spread 0 q; books kept | at rest from 7; sorted from 2; spread 0 q; books kept |
| g3:over_800 | g. one liquid on a floor two wide: eight eighths and 800 q more beside four eighths | at rest from 2; sorted; spread 2042 q; books kept | at rest from 2; sorted; spread 800 q; books kept |
| g4:lone_big | g. one particle of mercury (150 000 q) above a full cell of water in quarters, one wide | at rest from 7; sorted from 2; spread 0 q; books kept | at rest from 7; sorted from 2; spread 0 q; books kept |
| g5:keys_sliver | g. a's 5 000 q sliver with every particle a key of its own | at rest from 11; sorted; spread 0 q; books kept | at rest from 10; sorted; spread 0 q; books kept |

## 4. Question 3: K8, why two liquids sort later

The answer is a plain no for each of the three causes the brief named, and the mechanism is another one: the quiet gate.

### 4.1 The three switches

Each is one switch on top of F9 (`src/liquids/twin/settle_flat.gd`, described in `src/liquids/liq_spike.gd`):

- `twice` (i): a pair's exchanges are planned a second time in the phase, among the particles the first planning gave no order, on the sums it left; in a paced pair the two plannings' shares of the class passing down are held to S18's cap together. A fixed two.
- `swap` (ii): an exchange that can deliver nothing on a side is tried as a swap of two whole particles, the smallest of each of the two classes without an order (in a paced pair the smallest due holder), taken when it leaves no cell over a cell that was not and S6's value of it is strictly under (0, 0).
- `change1,changeroom` (iii): the crossing with change down to the dead band in place of SIZE_MIN_Q, and also where a receiver of the key exists but has room for less than the dead band.

K8's line is "sorted within 30 ticks of the stop" (and still within 50, asleep read against 100). Under F9 only pour2:wm misses it.

| scene | arm | stop | sorted from (after the stop) | at rest (after the stop) | first asleep | still at | unsorted q at the end | spread q | over, holes, short | fixed point, books | live | exchanges wanted (paced) | made (paced; second planning) | nothing deliverable | made as a swap | under the dead band | steps of the heaviest thread a particle of its pair | steps most: one thread, a substep |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour2:wm | R0 | 147 | 171 (+24) | 257 (+110) | 257 | 168 | 0 | 78884 | 0, 0, 0 | 1, 0 | 1177 | - | - | - | - | - | - | 0, 0 |
| pour2:wm | F9 | 157 | 202 (+45) | 258 (+101) | 258 | 199 | 0 | 72907 | 0, 0, 0 | 1, 0 | 905 | - | - | - | - | - | 8.40 | 193, 10100 |
| pour2:wm | twice | 157 | 193 (+36) | 287 (+130) | 287 | 190 | 0 | 78087 | 0, 0, 0 | 1, 0 | 911 | 134475 (5149) | 14203 (3801; 1250) | 34081 | 0 | 86191 | 13.50 | 308, 14295 |
| pour2:wm | swap | 157 | 205 (+48) | 286 (+129) | 286 | 198 | 0 | 79755 | 0, 0, 0 | 1, 0 | 897 | 74235 (4709) | 16185 (3877; 0) | 19500 | 230 | 38550 | 8.50 | 206, 10935 |
| pour2:wm | change1+changeroom | 148 | 194 (+46) | 289 (+141) | 289 | 184 | 0 | 78943 | 0, 0, 0 | 1, 0 | 903 | 80202 (4719) | 14498 (3906; 0) | 20305 | 0 | 45399 | 9.41 | 195, 9871 |
| pour2:wm | over | 142 | 318 (+176) | 326 (+184) | 326 | 310 | 0 | 38220 | 0, 0, 0 | 1, 0 | 846 | 103205 (8771) | 39157 (6035; 0) | 30591 | 0 | 33457 | 9.56 | 212, 11055 |
| pour2:mw | R0 | 181 | 195 (+14) | 223 (+42) | 223 | 223 | 0 | 43986 | 0, 0, 0 | 1, 0 | 1386 | - | - | - | - | - | - | 0, 0 |
| pour2:mw | F9 | 177 | 201 (+24) | 245 (+68) | 245 | 241 | 0 | 59724 | 0, 0, 0 | 1, 0 | 1064 | 52598 (5908) | 10148 (2629; 0) | 21036 | 0 | 21414 | 8.50 | 220, 13881 |
| pour2:mw | twice | 177 | 201 (+24) | 264 (+87) | 264 | 263 | 0 | 73602 | 0, 0, 0 | 1, 0 | 1087 | 112897 (8807) | 17765 (2450; 3757) | 39711 | 0 | 55421 | 13.88 | 319, 16804 |
| pour2:mw | swap | 177 | 202 (+25) | 259 (+82) | 259 | 253 | 0 | 68994 | 0, 0, 0 | 1, 0 | 1062 | 56498 (6291) | 10005 (2886; 0) | 19851 | 1035 | 26642 | 8.50 | 235, 13788 |
| pour2:mw | change1+changeroom | 189 | 216 (+27) | 250 (+61) | 250 | 249 | 0 | 45567 | 0, 0, 0 | 1, 0 | 1016 | 51625 (7003) | 11841 (3352; 0) | 19337 | 0 | 20447 | 8.60 | 219, 12956 |
| gen:2:11:13:4 | R0 | 47 | 60 (+13) | 67 (+20) | 67 | 60 | 0 | 21291 | 0, 0, 0 | 1, 0 | 270 | - | - | - | - | - | - | 0, 0 |
| gen:2:11:13:4 | F9 | 47 | 67 (+20) | 80 (+33) | 80 | 69 | 0 | 21692 | 0, 0, 0 | 1, 0 | 269 | 6947 (1072) | 2233 (905; 0) | 3696 | 0 | 1018 | 8.21 | 228, 3404 |
| gen:2:11:13:4 | twice | 47 | 66 (+19) | 81 (+34) | 81 | 72 | 0 | 20276 | 0, 0, 0 | 1, 0 | 255 | 12792 (1297) | 2769 (1065; 306) | 5915 | 0 | 4108 | 13.36 | 402, 4456 |
| gen:2:11:13:4 | swap | 47 | 66 (+19) | 79 (+32) | 79 | 71 | 0 | 22408 | 0, 0, 0 | 1, 0 | 264 | 6842 (1115) | 2146 (927; 0) | 3326 | 58 | 1370 | 8.50 | 219, 3658 |
| gen:2:11:13:4 | change1+changeroom | 47 | 66 (+19) | 82 (+35) | 82 | 73 | 0 | 20036 | 0, 0, 0 | 1, 0 | 255 | 6569 (1096) | 2143 (902; 0) | 2404 | 0 | 2022 | 8.44 | 251, 3495 |
| gen:2:11:13:4 | over | 47 | 88 (+41) | 93 (+46) | 93 | 88 | 0 | 23724 | 0, 0, 0 | 1, 0 | 227 | 8401 (1479) | 3369 (1218; 0) | 3478 | 0 | 1554 | 9.50 | 236, 3290 |

The stop of a two-liquid pour is its first liquid's rest plus the second pour's length, so it differs by arm; every figure in brackets is counted from the arm's own stop. F9's exchange counts for pour2:wm are not in the table: its run was made before the counting line was (the run with the counts is `twice`'s and the others'). game:poured was not run under these arms (section 9).

What each accounts for. pour2:wm is 21 ticks late against the tree (+45 for +24) and 15 over the line. `twice` takes 9 of the 21 (+36: still over the line), at the price of a later sleep (+130 for +101) and of 13.5 steps a particle of the heaviest pair for 8.4; on pour2:mw it takes 0 of 10 ticks and on gen:2:11:13:4 1 of 7. `swap` takes none (+48, +25, +19): the swaps it finds are few (230 made where 19 500 exchanges stayed undeliverable in pour2:wm, 1 035 and 19 851 in pour2:mw, 58 and 3 326 in gen:2:11:13:4). `change1,changeroom` takes none (+46 on pour2:wm, +27 on pour2:mw, +19 on gen:2:11:13:4). Together they are not the cause, so no arm of these was called F11.

### 4.2 What is left: the pool is loud for longer

Both laws keep S5's quiet gate: a pair in which any particle moves at QUIET_SPEED_Q or more takes only what lowers compression, no exchange. With the probe's counting line the pairs of two classes run in a tick and the loud ones among them were counted under both laws (the counters are in `LiqSettle.run_pair` and `LiqSettleFlat._plan`; logs `logs/P2_Q3R0c`, `logs/P2_Q3F9c`, `logs/P2_Q5R0`, `logs/P2_Q5F9`).

gen:2:11:13:4 (stop at tick 47):

| ticks after the stop | R0 (stop 47): unsorted q; pairs of two classes, loud; two-class crossings so far | F9 (stop 47): unsorted q; pairs of two classes, loud; two-class crossings so far | loudx (stop 47): unsorted q; pairs of two classes, loud; two-class crossings so far |
| --- | --- | --- | --- |
| -1 | 519137; 623, 414; 1294 | 709234; 691, 484; 908 | 147177; 556, 470; 5955 |
| +1 | 533168; 656, 488; 1352 | 623410; 707, 505; 957 | 133359; 559, 429; 6292 |
| +3 | 444916; 716, 452; 1460 | 740383; 630, 375; 1052 | 290624; 614, 552; 6679 |
| +5 | 431201; 640, 485; 1505 | 748834; 641, 303; 1159 | 53151; 580, 489; 6929 |
| +7 | 428478; 637, 301; 1701 | 646639; 593, 311; 1252 | 227171; 521, 425; 7145 |
| +9 | 346890; 476, 99; 2068 | 628767; 608, 232; 1380 | 84110; 520, 345; 7556 |
| +11 | 322248; 490, 99; 2406 | 964211; 560, 211; 1499 | 29458; 530, 173; 7821 |
| +13 | 5270; 511, 0; 2778 | 725930; 528, 213; 1660 | 28743; 477, 101; 8055 |
| +15 | 0; 405, 0; 2875 | 564167; 552, 201; 1790 | 0; 449, 33; 8182 |
| +17 | 0; 372, 0; 2885 | 134574; 465, 155; 1897 | 0; 384, 0; 8201 |
| +19 | 0; 31, 0; 2886 | 149642; 487, 65; 2099 | 0; 384, 0; 8201 |
| +21 | 0; 0, 0; 2886 | 0; 349, 0; 2214 | 0; 384, 0; 8201 |
| +23 | 0; 0, 0; 2886 | 0; 348, 0; 2232 | 0; 384, 0; 8201 |
| +25 | 0; 0, 0; 2886 | 0; 348, 0; 2233 | 0; 384, 0; 8201 |
| +27 | 0; 0, 0; 2886 | 0; 348, 0; 2233 | 0; 0, 0; 8201 |

- R0: no loud pair of two classes from tick 60 (+13) on
- F9: no loud pair of two classes from tick 67 (+20) on
- loudx: no loud pair of two classes from tick 63 (+16) on

pour2:mw:

| ticks after the stop | R0 (stop 181): unsorted q; pairs of two classes, loud; two-class crossings so far | F9 (stop 177): unsorted q; pairs of two classes, loud; two-class crossings so far |
| --- | --- | --- |
| -3 | 3792271; 1734, 929; 6853 | 4899915; 2548, 1284; 2003 |
| +0 | 3734035; 1789, 897; 7852 | 5478127; 2729, 1384; 2281 |
| +3 | 2183264; 1827, 974; 8764 | 3513508; 2732, 1206; 2957 |
| +6 | 1639638; 2002, 926; 9760 | 2159440; 2587, 1086; 3693 |
| +9 | 658019; 1886, 767; 10891 | 2172885; 2536, 1062; 4340 |
| +12 | 36407; 1484, 64; 12303 | 914760; 2686, 875; 5469 |
| +15 | 698; 1254, 0; 13380 | 1057232; 2228, 642; 6619 |
| +18 | 720; 1188, 0; 14217 | 709396; 1951, 381; 7817 |
| +21 | 0; 1152, 0; 14977 | 219172; 1688, 287; 8841 |
| +24 | 0; 1152, 0; 15685 | 4439; 1416, 27; 9564 |
| +27 | 0; 1152, 0; 15952 | 0; 1320, 0; 9955 |
| +30 | 0; 1152, 0; 15952 | 0; 1320, 0; 10148 |
| +33 | 0; 1152, 0; 15952 | 0; 1320, 0; 10148 |

- R0: no loud pair of two classes from tick 194 (+13) on
- F9: no loud pair of two classes from tick 202 (+25) on

Under each law the scene is sorted in the tick or two in which its last pair of two classes goes quiet: gen:2:11:13:4 at +13 under the tree (sorted +13) and +20 under F9 (sorted +20); pour2:mw at +13 under the tree (sorted +14) and +25 under F9 (sorted +24). Before that the unsorted amount under F9 stands on a plateau while the loud pairs die away slowly; under the tree they collapse within 4 to 6 ticks and the rest is traded at once. pour2:wm shows the same without the counters: its unsorted amount stays between 1.2 and 2.5 cells until +15 under the tree and until +30 under F9, then drains in 9 ticks under the tree and 18 under F9, and the count of moving particles is down to 700 at +15 under the tree and at +24 under F9 (`twice` at +18, `swap` at +21).

The diagnostic. The switch `loudx` lifts the gate for F9's exchanges only: a loud pair whose gravity guard is open plans its exchanges as a quiet one does; its single transfers stay relief only, so a loud pair still spreads nothing (logs `logs/P2_Q3L`).

| scene | the tree: sorted, at rest | F9 | F9 + `loudx` | K8's line |
| --- | --- | --- | --- | --- |
| pour2:wm | +24, +110 | +45, +101 | +18, +26 | 30 |
| pour2:mw | +14, +42 | +24, +68 | +20, +53 | 30 |
| gen:2:11:13:4 | +13, +20 | +20, +33 | +15, +27 | 30 |

The gate is the lateness: all of pour2:wm's 21 ticks and 6 more, 5 of gen:2:11:13:4's 7, 4 of pour2:mw's 10. With it lifted the three scenes are inside K8's line, and they sleep sooner than under F9 by 75, 15 and 6 ticks (pour2:wm 84 ticks sooner than under the tree). In the three runs no cell is over, there is no hole, the books are kept and the tree's solver holds the rest as a fixed point; pour2:wm's spread at rest is 22 023 q, the least of any arm's. The two liquids trade while the second still pours: at the stop of pour2:wm 879 769 q are unsorted (F9 1 465 979 q, the tree 1 446 067 q) and 22 796 two-class crossings have been made; in gen:2:11:13:4 5 955 a tick before the stop for F9's 908.

What is not explained. Why the pool stays loud longer under F9 than under the tree was not isolated; with the gate lifted for the exchanges it no longer matters to K8. Two things are measured and neither is shown to be the cause: F9 makes fewer two-class crossings while the pool is loud and trading (2 281 by the stop of pour2:mw for the tree's 7 852; 908 for 1 294 a tick before the stop of gen:2:11:13:4), so more is left unsorted when the pour stops; and in a quiet pair-run of two classes it makes about half the tree's crossings (one exchange a class pair a phase against the tree's 32 passes: in gen:2:11:13:4 from +9 to +13 some 0.2 a quiet pair-run against 0.45). `twice` was the direct test of the second and moved little, because its second planning is left the particles without an order and the same conditions of delivery. A remedy inside F9's form was not found in this part.

### 4.3 The accident of pour2:wm under F9

Part 1's and this part's F9 run of pour2:wm carries one thing more that the other arms' runs of the scene do not: just after its stop a spout stands 22 cells over the pool (the probe's spread reaches 23 382 703 q; no other arm's run of the scene exceeds 6 899 622 q after its stop), holes are counted until +27 (the tree +14, `twice` +7, `swap` +8, `change1,changeroom` +9), and 1 974 524 q of liquid is still on the vessel's ledges at rest (0 q in every other run of the scene, the tree's included). That is the state question 1 found the tree to change. It is one run's course and not the law's rule (the other four flat arms do not do it), but it is F9's recorded run, and K8's +45 is read from it; `swap`, which has no spout, is no earlier (+48).

The dump of that rest (`logs/P2_dump/pour2_wm_F9.txt`): the 1 974 524 q are 18 ledge cells of one or two particles each, thrown there by the spout. Carried on for 60 ticks under the tree's laws they stay (beads 1 974 524 q still): the tree parts the two liquids where a ledge cell holds one particle of each (6 cells) and leaves every particle on its ledge. So once the liquid is on the ledges neither law brings it down; the tree's run has none there because it had no spout. What made the spout in F9's run and in no other was not traced.

### 4.4 F11

No switch of question 3 meets K8 and question 4's remedy does not hold without cost, so by the brief's two rules there is no F11 in its sense. The label **F11** is used here for the one arm that was run through the sets all the same, **F9 + `relief1`** (`LIQ_SPIKE=flat,change,both,paceup,paydue,relief1`), so that it can be judged on figures. It is not a recommendation (section 5 has why).

**The family** (58 scenes; `logs/P2_F11`). At rest 58 of 58, all within 50 ticks of the stop; H1 to H5, K1, K2 (the largest spread 10 954 q) and K4 PASS. Scene by scene against F9 and the tree (the rows of F9 + `loudx` and of F12 belong to section 4.5):

| arm | scenes on F9's end hash | scenes that are not sorted at once (sorted from a tick over 0): median sorted after the stop | latest sorted | all scenes: median at rest after the stop | latest | rest against F9, scene by scene: earlier, same, later; mean ticks | live particles, the 58 scenes | mean spread q |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| the tree | 1 of 58 | +15 (46 scenes) | +30 | +21 | +37 | 34, 10, 14; -3.41 | 10216 | 15658 |
| F9 | 58 of 58 | +18 (46 scenes) | +33 | +24 | +43 | 0, 58, 0; +0.00 | 8915 | 15725 |
| F11 | 15 of 58 | +18 (46 scenes) | +35 | +24 | +44 | 10, 29, 19; +0.78 | 8963 | 16509 |
| F9 + loudx | 12 of 58 | +12 (46 scenes) | +39 | +19 | +45 | 39, 17, 2; -5.40 | 9011 | 16039 |
| F12 (F11 + loudx) | 3 of 58 | +11 (46 scenes) | +39 | +19 | +45 | 36, 16, 6; -5.21 | 9038 | 15852 |

**The order set** (`logs/P2_F11c`, `logs/P2_F11shuf`): H6 PASS; the four scenes end on the same hashes run plain, with the pairs' order reversed, and with the seeded shuffle of every pass's threads.

**The sink set** (`logs/P2_F11c`): the nine scenes end on F9's own hashes, so K9's rows are part 1's (its sink table), every one PASS, and H1 to H5 PASS.

**The pours and the two-liquid pours** (`logs/P2_Q4b`, `logs/P2_F11b`, `logs/P2_F11d`):

| scene | arm | stop | sorted from (after the stop) | at rest (after the stop) | first asleep | still at | spread q | over, holes, short | fixed point, books | live | pit q | flicker, fill motion q |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour:Water | the tree | 60 | from the start | 95 (+35) | 95 | 74 | 41706 | 0, 0, 0 | 1, 0 | 708 | 1048262 | 0, 0 |
| pour:Water | F9 | 60 | from the start | 92 (+32) | 92 | 76 | 29704 | 0, 0, 0 | 1, 0 | 657 | 1049113 | 0, 0 |
| pour:Water | F11 | 60 | from the start | 106 (+46) | 106 | 76 | 59557 | 0, 0, 0 | 1, 0 | 616 | 1048576 | 0, 0 |
| pour:Mercury | the tree | 60 | from the start | 85 (+25) | 85 | 75 | 57334 | 0, 0, 0 | 1, 0 | 668 | 1048576 | 0, 0 |
| pour:Mercury | F9 | 60 | from the start | 95 (+35) | 95 | 79 | 57304 | 0, 0, 0 | 1, 0 | 515 | 1048576 | 0, 0 |
| pour:Mercury | F11 | 60 | from the start | 91 (+31) | 91 | 74 | 56536 | 0, 0, 0 | 1, 0 | 537 | 1048576 | 0, 0 |
| pour2:wm | the tree | 147 | 171 (+24) | 257 (+110) | 257 | 168 | 78884 | 0, 0, 0 | 1, 0 | 1177 | 1048576 | 0, 0 |
| pour2:wm | F9 | 157 | 202 (+45) | 258 (+101) | 258 | 199 | 72907 | 0, 0, 0 | 1, 0 | 905 | 1049512 | 0, 0 |
| pour2:wm | F11 | 153 | 192 (+39) | 211 (+58) | 211 | 190 | 46211 | 0, 0, 0 | 1, 0 | 948 | 1048576 | 0, 0 |
| pour2:mw | the tree | 181 | 195 (+14) | 223 (+42) | 223 | 223 | 43986 | 0, 0, 0 | 1, 0 | 1386 | 1048576 | 0, 0 |
| pour2:mw | F9 | 177 | 201 (+24) | 245 (+68) | 245 | 241 | 59724 | 0, 0, 0 | 1, 0 | 1064 | 1048576 | 0, 0 |
| pour2:mw | F11 | 182 | 207 (+25) | 260 (+78) | 260 | 231 | 68768 | 0, 0, 0 | 1, 0 | 1076 | 1048576 | 0, 0 |

The pits are a cell exactly in all four. pour2:wm sorts at +39 (F9 +45, the line 30) and sleeps at +58 (F9 +101): better than F9's run, which had the spout of section 4.3, and still over K8's line. pour2:mw is a tick later sorted and 10 ticks later asleep than under F9.

**The small sets** (`logs/P2_F11e`: motion, eruption, trap, outside, heap, flips, slack, rows): every gate line as under F9, all PASS (K7's first landing speed 85 248 as under the tree).

**The gates over F11's logs** (`tools/gates.sh`, `logs/P2_gates/F11.txt`): 83 lines, 81 PASS. Not passing: **K8** (pour2:wm sorted +39; pour2:mw +25 is inside) and **H4 for the pours** (pour:Water: a cell over at one tick's end during the pour, section 5). K5 passes. F9 over the same sets does not pass K8 and K5 and passes H4. Not run under F11: the width boxes, the game set, odd, and question 6's three sets.

### 4.5 The gate lifted for the exchanges: what was run, for a ruling

`loudx` is not one of the brief's remedies and changes what F9 kept from the tree (S5), so it is offered as evidence and not folded in. Because it is the only thing found that meets K8, it was run further than a diagnostic needs, in the slots left free: alone on top of F9 (`logs/P2_Q3L`: the three scenes of section 4.2 and the family), and on top of F11 under the label **F12** (`LIQ_SPIKE=flat,change,both,paceup,paydue,relief1,loudx`; `logs/P2_F12`: the family, the order set, the two-liquid pours, the two pours, the small sets).

What the design gives as S5's reason is the stream: where it lands the stage would spread the film as fast as it arrives, no landing cell would be `FLUID` and nothing would erode. `loudx` leaves that as it is: in a loud pair the single transfers are still relief only; only the trade of two liquids, which changes no cell's fill beyond the dead band, is let through. The motion set's gate K7 reads the same under F12 as under F9 and the tree (the first landing speed 85 248, above 64 210).

The two-liquid pours:

| scene | arm | stop | sorted from (after the stop) | at rest (after the stop) | first asleep | still at | spread q | over, holes, short | fixed point, books | live | pit q |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour2:wm | the tree | 147 | 171 (+24) | 257 (+110) | 257 | 168 | 78884 | 0, 0, 0 | 1, 0 | 1177 | 1048576 |
| pour2:wm | F9 | 157 | 202 (+45) | 258 (+101) | 258 | 199 | 72907 | 0, 0, 0 | 1, 0 | 905 | 1049512 |
| pour2:wm | F11 | 153 | 192 (+39) | 211 (+58) | 211 | 190 | 46211 | 0, 0, 0 | 1, 0 | 948 | 1048576 |
| pour2:wm | F9 + loudx | 157 | 175 (+18) | 183 (+26) | 183 | 173 | 22023 | 0, 0, 0 | 1, 0 | 926 | 1048576 |
| pour2:wm | F12 | 153 | 172 (+19) | 206 (+53) | 206 | 168 | 78453 | 0, 0, 0 | 1, 0 | 941 | 1048576 |
| pour2:mw | the tree | 181 | 195 (+14) | 223 (+42) | 223 | 223 | 43986 | 0, 0, 0 | 1, 0 | 1386 | 1048576 |
| pour2:mw | F9 | 177 | 201 (+24) | 245 (+68) | 245 | 241 | 59724 | 0, 0, 0 | 1, 0 | 1064 | 1048576 |
| pour2:mw | F11 | 182 | 207 (+25) | 260 (+78) | 260 | 231 | 68768 | 0, 0, 0 | 1, 0 | 1076 | 1048576 |
| pour2:mw | F9 + loudx | 177 | 197 (+20) | 230 (+53) | 230 | 230 | 53822 | 0, 0, 0 | 1, 0 | 1083 | 1048576 |
| pour2:mw | F12 | 182 | 199 (+17) | 236 (+54) | 236 | 234 | 53426 | 0, 0, 0 | 1, 0 | 1054 | 1048576 |

The family's rows are in the table of section 4.4: under either arm with `loudx` 58 of 58 at rest within 50 ticks, the median wait for rest 19 ticks (F9 24, the tree 21), the scenes that take time to sort sorted at the median +12 or +11 (F9 +18, the tree +15); 39 of 58 scenes rest earlier than under F9 and 2 later (F12: 36 and 6). One scene is later sorted: a3:5 at +39 for F9's +29 and the tree's +30 (at rest +45 for +36 and +37). The greatest steps of one thread in the family are 277 (F9 + `loudx`) and 248 (F12) for F9's 249, of a substep 4 201 and 4 407 for 3 531: more pairs plan an exchange, none plans more than F9's bound allows.

**The gates over F12's logs** (`logs/P2_gates/F12.txt`): 77 lines, 75 PASS. **K8 passes** (pour2:wm sorted +19 and asleep +53, pour2:mw +17 and +54) and K5 passes. Not passing: H4 for the pours (pour:Water's one tick, which is `relief1`'s row: the two pours under F12 end on F11's hashes, a scene of one liquid having no pair `loudx` touches) and K3 (a8's spread at rest is 65 841 q, 305 q over a sixteenth of a cell; under F9 + `loudx` it is 64 191 q, under F9 62 982 q, under the tree 63 266 q). The order set under F12: H6 PASS, reversed (the shuffled run was not made).

The arms side by side, on the gates that tell them apart (every other gate line run reads the same):

| arm | K8 (sorted within 30 of the stop) | K5 (the pit at most a cell) | H4 in the pours (no cell over at any tick's end) | K3 (spread under a sixteenth) | gate lines passing, of those run |
| --- | --- | --- | --- | --- | --- |
| F9 | FAIL (pour2:wm +45) | FAIL (537 q over) | PASS | PASS | 112 of 114 |
| F11 = F9 + `relief1` | FAIL (pour2:wm +39) | PASS | FAIL (pour:Water, tick 58) | PASS | 81 of 83 |
| F9 + `loudx` | meets the line (+18, +20), not gated as a set | as F9 (the pours cannot differ) | as F9 | a8 at 64 191 q, inside | not run as a whole |
| F12 = F11 + `loudx` | PASS (+19, +17) | PASS | FAIL (pour:Water, tick 58) | FAIL (a8, 305 q over) | 75 of 77 |

Read plainly: `loudx` is what K8 needs and it costs nothing that was measured except a3:5's ten ticks; `relief1` buys K5 for H4's letter and, with `loudx`, tips a8 over K3's line by 305 q. If the gate may be lifted for the exchanges, F9 + `loudx` is the arm these figures favour, and it is the one of the four that was run least: its sink set, its order check and its gates as a whole are still to do.

What was not run under `loudx` or F12: the sink set (K9, the pace of a passage, is the measure most likely to feel a change in when exchanges are planned), the cost counts on the cost probe's states, the width boxes, the game set, odd, question 6's sets, and question 2's fixtures (except that the two stuck wells were run under F9 + `loudx`: e:well_keys then rests at tick 13 with 149 796 q unsorted, f:three_uneven is left 533 q unsorted at 300 ticks; section 3).

## 5. Question 4: the narrow remedy for the pit (K5)

Two forms were run (logs `logs/P2_Q4`, `logs/P2_Q4b`).

- `relief`, the brief's: the share of a single transfer whose giving cell holds more than a cell (`fill_from > FRAC_ONE`) is exempt from the dead band, down to 1 q; every other share keeps it.
- `relief1`: the same, in a pair that holds one class only.

The pit. Under either form the pit cell of pour:Water reads 1 048 576 q at rest (F9 1 049 113 q, 537 q over; the tree 1 048 262 q, 314 q short; F10 1 048 576 q), the pit of pour:Mercury 1 048 576 q as before, and K5's rows read PASS for both pours. Both pours are one-liquid scenes, so the two forms are the same law there and the two runs give the same rows to the hash. pour:Water is asleep from tick 106 (F9 92, the tree 95; F10 never), 46 ticks after its stop, with a spread of 59 557 q (F9 29 704 q, the tree 41 706 q, a sixteenth of a cell is 65 536 q) and 616 live particles (F9 657); pour:Mercury from tick 91 (F9 95, the tree 85), spread 56 536 q (F9 57 304 q). No flicker and no fill motion at rest under either.

The cost, and why two forms. `relief` is not without cost where two liquids sort: a3:5 sorts at tick 78 for F9's 42, a8 at 60 for 55, a1 at 34 for 30, gen:2:11:13:4 at 74 for 67. The cause, from the code: a share of a few quanta is an order like any other, and under F9's switch `both` a particle that holds an order of the phase takes no part in the pair's exchanges; a cell over a cell is common while two liquids trade places, so the small shares keep the giver and the receiver out of the exchange of that phase. `relief1` does not have that cost by its construction (no exchange is planned in a pair of one class): a1 and a3:5 end on F9's own hashes, a8 sorts at 55 as under F9 and rests a tick later, fill:11/16 keeps F9's ticks, gen:1:3:8:4 sorts 9 ticks earlier (32 for 41) and gen:2:11:13:4 5 later (72 for 67). Its price is pour:Water's 14 ticks of sleep and the wider spread, inside the sixteenth.

What `relief1` does not reach. A cell over a cell by less than the dead band in a pair of more than one class stays: the sealed column of three liquids of section 3.1 stands unsorted under `relief1` as under F9, and sorts under `relief`. The pits of the two-liquid pours are such pairs when they hold both liquids (pour2:wm's pit reads 1 049 512 q at F9's rest).

A cost found only when the gates were run over the whole of the arm's logs: **H4 fails for the pours by its letter.** In the pours H4 asks that no cell be over a cell and its largest particle at any tick's end, not only at rest. Under `relief` and `relief1` alike the pit of pour:Water holds 1 275 294 q at the end of tick 58, two ticks before the pour stops, and 1 056 940 q a tick later (F9's fullest cell at any tick's end of that scene is 1 089 345 q, the tree's 1 052 205 q). Such a tick is not peculiar to this arm: across the family the tree has 2 ticks with a cell over at a tick's end, F9 3, the arm with `relief1` 1; in the two-liquid pours the tree has 3 and 5, F9 6 and 3, the arm with `relief1` 12 and 4. H4 reads them in the pours set only, and there the tree and F9 have none and this arm has one. Whether the exemption itself makes that tick (no reason was found in the code: it only adds relief) or the changed course of the pour does was not isolated.

So the remedy holds, and not without cost: K5 passes, H4's letter fails in the same scene, the pool sleeps 14 ticks later. By the brief's rule ("if it holds without cost") it is therefore **not folded in as a recommendation**. The arm F9 + `relief1` was still run through the sets, under the label F11, so that the choice can be made on figures (section 4.4, and section 8 for its sentence and its cost counts); `relief` was not.

| scene | arm | sorted from (after the stop) | at rest (after the stop) | still at | spread q | over, holes, short | fixed point, books | live | pit q | flicker, fill motion q |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour:Water | R0 (the tree) | from the start | 95 (+35) | 74 | 41706 | 0, 0, 0 | 1, 0 | 708 | 1048262 | 0, 0 |
| pour:Water | F9 | from the start | 92 (+32) | 76 | 29704 | 0, 0, 0 | 1, 0 | 657 | 1049113 | 0, 0 |
| pour:Water | F10 (nodead) | from the start | never | 75 | 176 | 0, 0, 0 | -1, 0 | 664 | 1048576 | 0, 14 |
| pour:Water | relief | from the start | 106 (+46) | 76 | 59557 | 0, 0, 0 | 1, 0 | 616 | 1048576 | 0, 0 |
| pour:Water | relief1 | from the start | 106 (+46) | 76 | 59557 | 0, 0, 0 | 1, 0 | 616 | 1048576 | 0, 0 |
| pour:Mercury | R0 (the tree) | from the start | 85 (+25) | 75 | 57334 | 0, 0, 0 | 1, 0 | 668 | 1048576 | 0, 0 |
| pour:Mercury | F9 | from the start | 95 (+35) | 79 | 57304 | 0, 0, 0 | 1, 0 | 515 | 1048576 | 0, 0 |
| pour:Mercury | F10 (nodead) | from the start | 160 (+100) | 76 | 31 | 0, 0, 0 | 1, 0 | 506 | 1048576 | 0, 0 |
| pour:Mercury | relief | from the start | 91 (+31) | 74 | 56536 | 0, 0, 0 | 1, 0 | 537 | 1048576 | 0, 0 |
| pour:Mercury | relief1 | from the start | 91 (+31) | 74 | 56536 | 0, 0, 0 | 1, 0 | 537 | 1048576 | 0, 0 |
| a1 | R0 (the tree) | 30 (+17) | 40 (+27) | 29 | 14301 | 0, 0, 0 | 1, 0 | 158 | 0 | 0, 0 |
| a1 | F9 | 30 (+17) | 40 (+27) | 30 | 13831 | 0, 0, 0 | 1, 0 | 123 | 0 | 0, 0 |
| a1 | F10 (nodead) | 37 (+24) | 69 (+56) | 38 | 7 | 0, 0, 0 | 1, 0 | 116 | 0 | 0, 0 |
| a1 | relief | 34 (+21) | 39 (+26) | 32 | 13577 | 0, 0, 0 | 1, 0 | 113 | 0 | 0, 0 |
| a1 | relief1 | 30 (+17) | 40 (+27) | 30 | 13831 | 0, 0, 0 | 1, 0 | 123 | 0 | 0, 0 |
| a8 | R0 (the tree) | 48 (+7) | 55 (+14) | 53 | 63266 | 0, 0, 0 | 1, 0 | 138 | 0 | 0, 0 |
| a8 | F9 | 55 (+14) | 60 (+19) | 58 | 62982 | 0, 0, 0 | 1, 0 | 134 | 0 | 0, 0 |
| a8 | F10 (nodead) | 57 (+16) | 76 (+35) | 75 | 65543 | 0, 0, 0 | 1, 0 | 148 | 0 | 0, 0 |
| a8 | relief | 60 (+19) | 65 (+24) | 63 | 76988 | 0, 0, 0 | 1, 0 | 137 | 0 | 0, 0 |
| a8 | relief1 | 55 (+14) | 61 (+20) | 59 | 61558 | 0, 0, 0 | 1, 0 | 141 | 0 | 0, 0 |
| a3:5 | R0 (the tree) | 43 (+30) | 50 (+37) | 48 | 12802 | 0, 0, 0 | 1, 0 | 133 | 0 | 0, 0 |
| a3:5 | F9 | 42 (+29) | 49 (+36) | 43 | 5865 | 0, 0, 0 | 1, 0 | 119 | 0 | 0, 0 |
| a3:5 | F10 (nodead) | 150 (+137) | 177 (+164) | 152 | 7 | 0, 0, 0 | 1, 0 | 90 | 0 | 0, 0 |
| a3:5 | relief | 78 (+65) | 85 (+72) | 80 | 11686 | 0, 0, 0 | 1, 0 | 96 | 0 | 0, 0 |
| a3:5 | relief1 | 42 (+29) | 49 (+36) | 43 | 5865 | 0, 0, 0 | 1, 0 | 119 | 0 | 0, 0 |
| fill:11/16 | R0 (the tree) | from the start | 27 (+17) | 23 | 3832 | 0, 0, 0 | 1, 0 | 116 | 0 | 0, 0 |
| fill:11/16 | F9 | from the start | 25 (+15) | 20 | 4753 | 0, 0, 0 | 1, 0 | 111 | 0 | 0, 0 |
| fill:11/16 | F10 (nodead) | from the start | 33 (+23) | 20 | 5 | 0, 0, 0 | 1, 0 | 109 | 0 | 0, 0 |
| fill:11/16 | relief | from the start | 25 (+15) | 23 | 8245 | 0, 0, 0 | 1, 0 | 110 | 0 | 0, 0 |
| fill:11/16 | relief1 | from the start | 25 (+15) | 23 | 8245 | 0, 0, 0 | 1, 0 | 110 | 0 | 0, 0 |
| gen:2:11:13:4 | R0 (the tree) | 60 (+13) | 67 (+20) | 60 | 21291 | 0, 0, 0 | 1, 0 | 270 | 0 | 0, 0 |
| gen:2:11:13:4 | F9 | 67 (+20) | 80 (+33) | 69 | 21692 | 0, 0, 0 | 1, 0 | 269 | 0 | 0, 0 |
| gen:2:11:13:4 | F10 (nodead) | 82 (+35) | 144 (+97) | 85 | 13 | 0, 0, 0 | 1, 0 | 241 | 0 | 0, 0 |
| gen:2:11:13:4 | relief | 74 (+27) | 82 (+35) | 75 | 35719 | 0, 0, 0 | 1, 0 | 244 | 0 | 0, 0 |
| gen:2:11:13:4 | relief1 | 72 (+25) | 85 (+38) | 75 | 21439 | 0, 0, 0 | 1, 0 | 260 | 0 | 0, 0 |
| gen:1:3:8:4 | R0 (the tree) | 32 (+17) | 37 (+22) | 32 | 4594 | 0, 0, 0 | 1, 0 | 115 | 0 | 0, 0 |
| gen:1:3:8:4 | F9 | 41 (+26) | 45 (+30) | 42 | 13949 | 0, 0, 0 | 1, 0 | 94 | 0 | 0, 0 |
| gen:1:3:8:4 | F10 (nodead) | 34 (+19) | 67 (+52) | 33 | 11953 | 0, 0, 0 | 1, 0 | 116 | 0 | 0, 0 |
| gen:1:3:8:4 | relief | 39 (+24) | 43 (+28) | 37 | 14779 | 0, 0, 0 | 1, 0 | 107 | 0 | 0, 0 |
| gen:1:3:8:4 | relief1 | 32 (+17) | 35 (+20) | 29 | 13574 | 0, 0, 0 | 1, 0 | 114 | 0 | 0, 0 |

## 6. Question 5: why fewer particles at rest?

What was run. pour:Water and pour2:mw under R0 and under F9 with the probe's counting line on (`SPK_COUNT`: a `CNT` line a tick with the live particles after the tick's boundary and, since the tick before, the size rule's mends, merges and divisions counted in `LiqMergeSplit` and the givers a share emptied counted in both stages' shares; a `CNTEND` line with the particles of the full cells; logs `logs/P2_Q5R0`, `logs/P2_Q5F9`). The four runs end on part 1's hashes, so the counters change nothing.

The rule is 6.11's mend. The same particles are spawned under both laws (720 in pour:Water; the live count at the end is the spawned less the mends and merges plus the divisions less the emptied, to the particle in pour:Water and to 3 in pour2:mw). What differs is the size rule's work at the tick boundary:

| scene | arm | mends (a sliver under SIZE_MIN_Q joins a partner of its key in its cell) | merges (a cell of more than 16) | divisions | givers emptied by a share | live at the end |
| --- | --- | --- | --- | --- | --- | --- |
| pour:Water | R0 | 11 | 17 | 16 | 0 | 708 |
| pour:Water | F9 | 148 | 2 | 87 | 0 | 657 |
| pour2:mw | R0 | 240 | 138 | 84 | 0 | 1 386 |
| pour2:mw | F9 | 1 011 | 48 | 454 | 8 | 1 064 |

F9 makes 13 times the tree's mends in pour:Water and 4 times in pour2:mw, and 5 times the divisions. The net loss at the boundary (mends, merges and emptied givers less divisions) is 63 particles under F9 against 12 under the tree in pour:Water, which is the deficit of 51, and 613 against 294 in pour2:mw, 319 of the deficit of 322. A giver emptied by giving its whole amount is next to nothing (0 and 8).

Why F9's shares make slivers and oversized particles, from the code. The tree's share (S10, `LiqSettleShare._read`) takes as its giver the largest taking-part particle of the key in the giving cell and as its receiver the smallest under the ceiling in the other: every share evens the sizes. F9's share takes as its giver the first particle of the class, in the cell's order, that does not cross whole (`LiqSettleFlat._deliver`: the particle that stops the prefix, or the first that is not eligible), whatever its size, and as its receiver the smallest of the key in the other cell, up to the share's ceiling of a whole cell. A giver that is small already is drawn down under SIZE_MIN_Q (16 384 q) and the boundary mends it into a partner (one particle fewer); a receiver is filled past SIZE_MAX_Q (262 144 q) and the boundary divides it (one more), less often. The crossing with change adds to both (its change is a share by construction). No rule of F9 removes a particle; it is the size rule answering the sizes F9's choice of giver leaves. Naming the largest non-crossing particle of the class as the giver would be the tree's choice, at the cost of a walk to the end of the list in place of a walk to the stop; it was not run.

Is there a floor? Yes, in effect: the count stops falling when the stage stops. Under F9 the last tick in which the count changes is 89 in pour:Water (at rest from 92) and 239 in pour2:mw (at rest from 245); under R0 79 (95) and 200 (223). In game:poured (part 1's per-tick lines) F9's count is 345 at tick 80, 337 at 100, 329 at 120 and stays 329 to the run's end at 159 (at rest from 134), the tree's is 427 from tick 80 on. And the deficit does not grow with the time awake: the widest boxes of the width set, laid and not poured, end 11.5 % under the record after 473 ticks awake (width:90:Water, 1 037 for 1 172) and 12.3 % under after 164 (width:90:Mercury, 1 031 for 1 176). No run shows the count still falling at its end.

The full cells at rest are not thinned. Counting the live particles of the cells whose fill is within a 64th of a cell of full (`CNTEND`):

| scene | arm | full cells | particles in a full cell: mean | least | most | slivers under SIZE_MIN_Q in the whole state |
| --- | --- | --- | --- | --- | --- | --- |
| pour:Water | R0 | 24 | 10.58 | 8 | 12 | 0 |
| pour:Water | F9 | 24 | 11.58 | 10 | 14 | 0 |
| pour2:mw | R0 | 96 | 9.28 | 5 | 16 | 3 |
| pour2:mw | F9 | 96 | 8.11 | 5 | 12 | 6 |

In pour:Water F9's full cells hold more particles than the tree's, not fewer (the loss is in the partly filled cells of the surface row); in pour2:mw 13 % fewer in the mean and the same least, 5 (the size rule divides a particle of a cell that holds fewer than 4). So the brief's second worry (a floor of too few particles for the solver's motion) is not seen in these two scenes.

The counts tick by tick (every tenth tick; "so far" columns are running sums):

pour:Water (pour to tick 60):

| tick | R0 (the tree): live; mends, merges, divisions, givers emptied so far | F9: live; mends, merges, divisions, givers emptied so far |
| --- | --- | --- |
| 0 | 0; 0, 0, 0, 0 | 0; 0, 0, 0, 0 |
| 10 | 120; 0, 0, 0, 0 | 120; 0, 0, 0, 0 |
| 20 | 245; 0, 0, 5, 0 | 245; 5, 0, 10, 0 |
| 30 | 366; 0, 0, 6, 0 | 366; 7, 0, 13, 0 |
| 40 | 486; 0, 0, 6, 0 | 474; 22, 0, 16, 0 |
| 50 | 609; 0, 0, 9, 0 | 591; 49, 1, 41, 0 |
| 60 | 736; 0, 0, 16, 0 | 699; 82, 1, 62, 0 |
| 70 | 726; 0, 10, 16, 0 | 689; 117, 1, 87, 0 |
| 80 | 708; 11, 17, 16, 0 | 666; 139, 2, 87, 0 |
| 90 | 708; 11, 17, 16, 0 | 657; 148, 2, 87, 0 |
| 100 | 708; 11, 17, 16, 0 | 657; 148, 2, 87, 0 |
| 110 | 708; 11, 17, 16, 0 | 657; 148, 2, 87, 0 |
| 115 | 708; 11, 17, 16, 0 | (run ended) |

- R0 (the tree) at the end: live 708, slivers under SIZE_MIN_Q 0 | full cells 24 | particles in a full cell: mean 10.58, least 8, most 12
- F9 at the end: live 657, slivers under SIZE_MIN_Q 0 | full cells 24 | particles in a full cell: mean 11.58, least 10, most 14

pour2:mw (water to tick 100, mercury from the first rest for 40 ticks):

| tick | R0 (the tree): live; mends, merges, divisions, givers emptied so far | F9: live; mends, merges, divisions, givers emptied so far |
| --- | --- | --- |
| 0 | 0; 0, 0, 0, 0 | 0; 0, 0, 0, 0 |
| 10 | 120; 0, 0, 0, 0 | 120; 0, 0, 0, 0 |
| 20 | 245; 0, 0, 5, 0 | 245; 5, 0, 10, 0 |
| 30 | 366; 0, 0, 6, 0 | 366; 7, 0, 13, 0 |
| 40 | 486; 0, 0, 6, 0 | 474; 22, 0, 16, 0 |
| 50 | 609; 0, 0, 9, 0 | 591; 49, 1, 41, 0 |
| 60 | 736; 0, 0, 16, 0 | 699; 82, 1, 62, 0 |
| 70 | 847; 0, 9, 16, 0 | 807; 115, 1, 83, 0 |
| 80 | 947; 0, 30, 17, 0 | 909; 152, 4, 105, 0 |
| 90 | 1076; 0, 30, 26, 0 | 1015; 189, 5, 129, 0 |
| 100 | 1195; 0, 31, 26, 0 | 1101; 232, 7, 140, 0 |
| 110 | 1138; 3, 86, 27, 0 | 1045; 276, 35, 156, 0 |
| 120 | 1130; 7, 90, 27, 0 | 1019; 298, 39, 156, 0 |
| 130 | 1130; 7, 90, 27, 0 | 1016; 301, 39, 156, 0 |
| 140 | 1130; 7, 90, 27, 0 | 1052; 301, 39, 156, 0 |
| 150 | 1238; 7, 90, 27, 0 | 1153; 329, 39, 165, 0 |
| 160 | 1318; 30, 111, 31, 0 | 1232; 416, 43, 215, 0 |
| 170 | 1431; 63, 114, 60, 0 | 1293; 526, 43, 267, 1 |
| 180 | 1467; 146, 124, 68, 0 | 1303; 668, 45, 338, 2 |
| 190 | 1414; 214, 133, 81, 0 | 1214; 832, 48, 418, 5 |
| 200 | 1386; 240, 138, 84, 0 | 1110; 963, 48, 452, 8 |
| 210 | 1386; 240, 138, 84, 0 | 1077; 998, 48, 454, 8 |
| 220 | 1386; 240, 138, 84, 0 | 1069; 1006, 48, 454, 8 |
| 230 | 1386; 240, 138, 84, 0 | 1066; 1009, 48, 454, 8 |
| 240 | 1386; 240, 138, 84, 0 | 1064; 1011, 48, 454, 8 |
| 250 | (run ended) | 1064; 1011, 48, 454, 8 |
| 260 | (run ended) | 1064; 1011, 48, 454, 8 |
| 265 | (run ended) | 1064; 1011, 48, 454, 8 |

- R0 (the tree) at the end: live 1386, slivers under SIZE_MIN_Q 3 | full cells 96 | particles in a full cell: mean 9.28, least 5, most 16
- F9 at the end: live 1064, slivers under SIZE_MIN_Q 6 | full cells 96 | particles in a full cell: mean 8.11, least 5, most 12

## 7. Question 6: the sets not run in part 1

One queue under F9, one job at a time, at a lower priority behind the other questions (`logs/P2_F9sets`). The rows are in the gates run over F9's logs with these sets added (`logs/P2_gates/F9_with_q6.txt`): 114 gate lines, 112 PASS. The two not passing are part 1's, K8 (pour2:wm) and K5 (pour:Water); the width set's five H gates, which part 1 had as incomplete, now read PASS with 21 of 21 scenes at rest. Under F11 and F12 these three sets were not run.

### deep (the set's two scenes, deep:Water and deep:Mercury, run 60 ticks each, read against the record)

| scene | arm | at rest | over, holes, short | spread q | unsorted q | live | moving at the end | gas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| deep:Water | F9 | not within the run | 0, 0, 8 | 1 641 813 | 0 | 4 982 | 1 711 | 66 |
| deep:Water | the record | not within the run | 0, 0, 7 | 1 378 026 | 0 | 5 695 | 2 257 | 105 |
| deep:Mercury | F9 | not within the run | 0, 0, 0 | 127 246 | 0 | 5 096 | 0 | 0 |
| deep:Mercury | the record | not within the run | 0, 0, 0 | 97 623 | 0 | 5 871 | 0 | 0 |

Neither scene is at rest within its run under either law, as the record has it; H1 to H5 read PASS for the set under F9. F9's rows are the record's in kind: no cell over, no hole, short cells in deep:Water as in the record (8 for 7; the scene holds gas under both), a wider surface (19 % and 30 % more spread), 12.5 % and 13.2 % fewer particles.

### pockets (the set's 40 fixtures)

| | F9 | the record |
| --- | --- | --- |
| fixtures that stop the twin | 0 of 40 | 2 of 40 (pockets:rest:10:2:0 and pockets:rest:10:2:1) |
| error lines | 0 | 2 |
| largest pressure | 9 317 984 | 9 914 974 |
| largest face | 339 740 956 | 782 528 961 |
| H1 to H5 | PASS | PASS |

The two fixtures that stop the twin under the tree's laws do not stop it under F9. This is a count, not an explanation: why the flat stage's state keeps the pressure solve inside its bounds in those two fixtures was not looked into, and nothing says a third fixture could not stop it.

### width:vessel (the game's vessel filled across its 92 columns)

| | F9 | the record (`record_width`) |
| --- | --- | --- |
| the pour stops | 184 | 184 |
| at rest from | 310 (+126) | 263 (+79) |
| no particle moving from | 250 | not read |
| over, holes, short at rest | 0, 0, 0 | 0, 0, 0 |
| spread q over the 92 columns | 161 977 | 90 395 |
| the fullest cell at rest q | 1 049 599 | not read |
| live particles | 16 245 | 19 538 |
| fixed point of the tree's solver, books | yes, kept | yes, kept |
| the run took | 5 562 s | 5 645 s |

The vessel comes to a right state under F9 (no cell over by the probe's measure, no hole, no short cell, sorted, books kept, a fixed point) and H1 to H5 pass, but 47 ticks later than under the tree and with a surface 1.8 times as uneven (161 977 q is 15 % of a cell across 92 columns; the record's is 9 %). No particle moves from tick 250 on, yet the state is not held until 310 (the drawn cells last change at tick 308): for some 60 ticks the stage alone goes on passing amounts with every velocity at 0. That is the slow tail part 1 saw in the width boxes (width:90:Water at rest at 473), here in the game's own vessel. The fullest cell at rest is 1 023 q over a cell, inside the dead band: the pit's defect of K5 once more, which `relief1` is aimed at; the vessel was not run under it. 17 % fewer particles than the record.

## 8. The law: the recommended arm is unchanged; the two candidate sentences

**The recommended arm stays F9.** Neither of the brief's two conditions for an F11 was met (no switch of question 3 meets K8; question 4's remedy holds, not without cost). Two changes of one sentence each were run far enough to be ruled on, and this section records them as section 2 of `report.md` would have them, with their bound and cost.

### 8.1 F11 = F9 + `relief1` (K5 for H4's letter; section 5)

`LIQ_SPIKE=flat,change,both,paceup,paydue,relief1`. One sentence is added to step 2 (single transfers) of "The plan of one pair" in section 2 of `report.md`; nothing else of F9 changes:

> In a pair that holds one class, a single transfer out of a cell that holds more than a cell is not held to the dead band: its share is delivered down to 1 q.

In the code it is the value of one threshold (`LiqSettleFlat._plan`: `band` is 1 in place of `SHARE_MIN_Q` when the giving cell's fill is over `FRAC_ONE` and the pair has one class). What it does: the last few hundred q of an over-full cell's relief, which F9 dropped as under the dead band (the pit of pour:Water at rest 537 q over a cell), are passed on, so an over-full cell of one liquid relieves to a cell exactly. Why only a pair of one class: in a pair of two classes the tiny shares give their particles orders, and a particle with an order is out of the phase's exchange, which is what made `relief` (the same in every pair) sort two liquids later (section 5). The price is that an over-full cell in a pair of two classes keeps the dead band: pour2:wm's pit is exact under F11 in its run here (1 048 576 q), but no rule makes it so, and the sealed well f:three_uneven of section 3 stays stuck under F11 as under F9.

**The bound** is F9's, unchanged: no walk and no round is added, a threshold is read once a class. `4M` steps for one class, `16M` for two, `38M` for three.

**The cost counts again** (`tools/cost_arm.sh`, outputs in `logs/P2_cost`): every count is F9's, line for line (the three outputs differ from part 1's F9 outputs in the times only).

| state | F9 (part 1) | F11 |
| --- | --- | --- |
| poured at tick 57 (478 particles, 63 cells): steps of the plan threads by phase; a substep; the heaviest thread | 1 156, 1 175, 955, 484; 3 770; 155 | 1 156, 1 175, 955, 484; 3 770; 155 |
| fill at tick 52 (284 particles, 26 cells): a substep; the heaviest thread; the most steps a particle of its pair | 1 162; 48; 1.65 | 1 162; 48; 1.65 |
| the crowd, one cell of 1 176 slivers, 1.125 cells: steps of the four phases; the heaviest thread | 5 877, 6 684, 7 557, 3 087; 5 866 | 5 877, 6 684, 7 557, 3 087; 5 866 |

The switch changes nothing on these three states. In the runs the greatest steps of one thread and of a substep are in section 4.4's rows (the family: 259 and 3 976 under F11 for F9's 249 and 3 531, inside the same bound).

### 8.2 `loudx` (K8; sections 4.2 and 4.5), on top of F9 or of F11 (F12)

One condition of step 3 (exchanges) of "The plan of one pair" changes. `report.md` has: "Exchanges, in a quiet pair with the guard open and at least two classes". With `loudx`:

> Exchanges, in a pair with the guard open and at least two classes, quiet or loud.

Step 2 is as it was: in a loud pair the single transfers are asked without gravity (relief only). In the code it is one condition (`LiqSettleFlat._plan`: the exchanges are planned when `not relief_only`, and with the switch also when the pair is loud and `gravity` is open). "What is kept from the laws in the tree" would then read: the loud gate (S5) for the single transfers, not for the exchanges.

**The bound** is unchanged: it was stated for a pair that plans its exchanges, and no pair plans more than that; what grows is the number of pairs that plan them. In the family the greatest steps of one thread are 277 under F9 + `loudx` and 248 under F12 for F9's 249, the greatest sum of a substep 4 201 and 4 407 for 3 531.

**The cost count on poured at tick 57** (the one state of the three with two liquids; `logs/P2_cost/cost_poured_57_F9loudx.txt` and `_F12.txt`, the two arms the same to the step):

| | phase 0 | phase 1 | phase 2 | phase 3 | a substep | the heaviest thread |
| --- | --- | --- | --- | --- | --- | --- |
| F9, steps of the plan threads | 1 156 | 1 175 | 955 | 484 | 3 770 | 155 |
| F9 + `loudx` | 1 691 | 1 601 | 2 030 | 887 | 6 209 | 205 |

65 % more steps a substep on this state, where the pour is still falling and most pairs of two liquids are loud: the price of `loudx` is that those pairs now plan their exchanges. Against the tree's 442 142 steps on the same state it is 71 times fewer (F9: 117 times). The stage takes 30 exchange shares and 12 exchanges with change in the substep for F9's 6 and 2. The most steps a particle of its pair are 7.23 (F9 6.73). fill at tick 52 and the crowd were not run again under `loudx`: under F9 the stage takes only moves and shares on them, no kind of two classes.

## 9. What was not done

- **game:poured under question 3's arms.** The brief named four scenes; `twice`, `swap` and `change1,changeroom` were run on pour2:wm, pour2:mw and gen:2:11:13:4 only (game:poured is about half an hour a run on the loaded machine, and no arm came near K8's line on the scene that misses it).
- **Why the pool stays loud longer under F9** (section 4.2). The gate's share of the lateness is measured (the diagnostic `loudx`), its cause in the motion is not.
- **`loudx` as a law.** Run: three scenes and the family on top of F9; the family, the order set (plain and reversed), the pours, the two-liquid pours and eight small sets on top of F11 (F12), F12's gates, the cost count on poured. Not run under it: the sink set, the order set shuffled, the width boxes, the game set, odd, question 6's sets, the cost counts on fill and the crowd, F9 + `loudx`'s gates as a whole. No device form was written for anything in this part.
- **Whether `relief1` makes the tick with a cell over in pour:Water** (section 5) or the changed course of the pour does: not isolated.
- **What made the spout in F9's run of pour2:wm** (section 4.3): not traced.
- **The two sealed wells that never rest under F9** (section 3, f:three_uneven and e:well_keys). What lifts the particles of f:three_uneven's middle cell every tick was not traced, and why e:well_keys's whole-cell exchange is never delivered (10 052 times nothing deliverable, 7 919 times unequal after the rounds) was read from the counts only. `relief` unsticks the first and costs two-liquid scenes their sorting time; no narrow remedy was found.
- **The tree's choice of giver for F9's share** (the largest particle in place of the first that does not cross; section 6): named as the likely cure for the particle deficit, not built and not run.
- **Question 6 under F11 or F12**: deep, pockets and width:vessel were run under F9 only.
- **F11's sets**: the family, the order set (reversed and shuffled), the sink set, the pours, the two-liquid pours and eight small sets were run; the width boxes, the game set and odd were not, so F11's gates are read over 83 lines where F9's are read over 114.
- **Question 2's fixtures under the device's form**: everything in this part is the twin; no GLSL was written or run, as the brief has it.
- **A second run of F9's pour2:wm** to see how often the spout of section 4.3 comes: the twin is deterministic, so the same run gives the same spout; whether a neighbouring state (another pour length, another vessel) gives it was not tried.

## 10. Every command that ran Godot, and what was stopped, refused or left running

All in the worktree `/private/tmp/claude-501/s/920716249564/scratchpad/spike5`, all headless, all with `< /dev/null`, each under `timeout`, none under `-d`, none windowed. `SETTLING_DIR` was the scratch directory `/private/tmp/claude-501/s/920716249564/scratchpad/s5logs2` (copied to `logs/P2_*` at the end), never the record. `F9` below is `LIQ_SPIKE=flat,change,both,paceup,paydue`; `PROBE` is `tests/perf/liquids/settling/run_arm.sh` (the probe's queue: each job is `timeout <SETTLING_TIMEOUT> godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- ...`); `TOOLS` is this folder's `tools/`. Times are the machine's clock.

Queues (background, each `nohup timeout <cap> PROBE <arm dir> <jobs>`; the pid is the queue's own at its start):

| started | pid | arm dir | switches and environment | jobs, at once |
| --- | --- | --- | --- | --- |
| 12:26 | 98910 | F9sets | F9, `nice -n 10`, job cap 9 000 s | deep, pockets, width@width:vessel; 1 |
| 12:29 | 99965 | Q1 | F9, `SPK_FIXED=1` | pours2@pour2:wm, pours2@pour2:mw, game, family, odd, pours@pour:Water, pours@pour:Mercury, rows, outside, heap, flips; 5 |
| 13:01 | 7171 | Q3T | F9 + twice, `SPK_COUNT=1` | pours2@pour2:wm, pours2@pour2:mw; 2 |
| 13:01 | 7172 | Q3S | F9 + swap, `SPK_COUNT=1` | the same two; 2 |
| 13:01 | 7285 | Q4 | F9 + relief | family@a1, a8, a3:5, fill:11/16, gen:2:11:13:4, gen:1:3:8:4, pours@pour:Water, pours@pour:Mercury; 1 |
| 13:19 | 16225 | Q3O | F9 + over, `SPK_COUNT=1` | pours2@pour2:wm; 1 |
| 13:23 | 17704 | Q4b | F9 + relief1 | the eight jobs of Q4; 1 |
| 13:23 | 17705 | Q5F9 | F9, `SPK_COUNT=1` | pours@pour:Water, pours2@pour2:mw; 1 |
| 13:23 | 17706 | Q5R0 | no `LIQ_SPIKE` (the tree), `SPK_COUNT=1` | the same two; 1 |
| 13:23 | 17707 | Q3C | F9 + change1,changeroom, `SPK_COUNT=1` | family@gen:2:11:13:4, pours2@pour2:wm, pours2@pour2:mw; 1 |
| 13:38 | 22843 | F11 | F9 + relief1 | family; 1 |
| 13:43 | 24984 | F11b | F9 + relief1 | pours2@pour2:wm; 1 |
| 13:43 | 25047 | F11c | F9 + relief1 | order, sink, pours2@pour2:mw; 1 |
| 13:47 | 26844 | Q3L | F9 + loudx, `SPK_COUNT=1` | pours2@pour2:wm; 1 |
| 13:56 | 29457 | F11d | F9 + relief1 | pours2@pour2:mw; 1 |
| 13:57 | 29764 | Q3L | F9 + loudx, `SPK_COUNT=1` | pours2@pour2:mw, family; 1 |
| 14:01 | inside the cost chain (29458) | F11shuf | F9 + relief1 + shuf | order; 1 |
| 14:10 | 35281 | F12 | F9 + relief1 + loudx | pours2@pour2:wm; 1 |
| 14:10 | 35282 | F12 | the same | pours2@pour2:mw; 1 |
| 14:10 | 35283 | F12 | the same | order, family; 1 |
| 14:18 | 38113 | F11e | F9 + relief1 | motion, eruption, trap, outside, heap, flips, slack, rows; 1 |
| 14:20 | 39735 | F12 | F9 + relief1 + loudx | the same eight sets; 1 |
| 14:26 | 41307 | F12 | the same | pours@pour:Water, pours@pour:Mercury; 2 |

Every queue ended by itself with no job cut. F11c's third job (pour2:mw) was not run a second time: F11d's finished log of the same arm and scene was copied into F11c's directory before the queue reached it, and the queue kept it.

Foreground runs, one process at a time unless said:

- 12:27 to 12:29: the probe on one scene with the helper on, twice on a1 and once on rows:film:0:1 (`SPK_FIXED=1 LIQ_SPIKE=flat,change,both,paceup,paydue timeout 200 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --set=family --scene=a1 < /dev/null`, and the like for the rows scene; the helper's smoke: the first run of a1 printed a false books line, mended in the helper).
- 12:27 to 13:07: parse checks of the edited scripts after each round of edits (`timeout 60 godot --headless --path . --check-only --script <file> < /dev/null`), about a dozen, a second or two each.
- 12:59: `TOOLS/spk_fixtures.gd` under F9 and under no `LIQ_SPIKE` (two processes at once, `timeout 900` each), and beside them PROBE on family@gen:2:11:13:4 under F9 + twice (Q3T) and under F9 + swap (Q3S), one job each (four processes in all).
- 13:16: `TOOLS/spk_fixtures.gd` under F9, under no `LIQ_SPIKE` and under F9 + over (`timeout 300` each).
- 13:18: PROBE on family@gen:2:11:13:4 under F9 + over (Q3O), under F9 (Q3F9c) and under no `LIQ_SPIKE` (Q3R0c), `SPK_COUNT=1` each.
- 13:22: `TOOLS/spk_fixtures.gd` under F9 + over1; PROBE on family@gen:2:11:13:4 under F9 + over1 (Q3O1).
- 13:35: PROBE on family@gen:2:11:13:4 under F9 + loudx (Q3L); `SPK_TICKS=1500 ... TOOLS/spk_fixtures.gd -- e:well_keys f:three f:three_uneven` under F9 and under no `LIQ_SPIKE` (`timeout 200` each). This command ran past the harness's foreground limit and was moved to the background by the harness; it ended by itself (exit 0).
- 13:40: `TOOLS/spk_fixtures.gd -- e:well_keys f:three f:three_uneven f:three_keys` under F9 + relief, + twice, + swap, + change1,changeroom, + loudx (`timeout 100` each).
- 13:42: the same tool on f:three_uneven under F9 with `SPK_DBG_CELL=7`; then all fixtures under F9 + relief1.
- 13:50: the dump, in the background (pid 27949): `SPK_THEN=R0 SPK_THEN_TICKS=60 LIQ_SPIKE=flat,change,both,paceup,paydue nohup timeout 2700 godot --path . --headless --script TOOLS/spk_dump2.gd -- pour2:wm < /dev/null`. Ended by itself at about 14:08.
- 13:56: the cost chain for F11, in the background (pid 29458): `nohup timeout 3000 TOOLS/cost_arm.sh <worktree> <scratch logs> TOOLS flat,change,both,paceup,paydue,relief1 F11 < /dev/null`, which runs one process at a time: `TOOLS/spk_cost_scene.gd -- poured 57` and `-- fill 52` (`timeout 1500` each, the arm in `SPK_ARM`), `TOOLS/spk_crowd.gd -- 64 256 512 1200` and `-- scaled 64 128 256` (`timeout 400` each), then the queue F11shuf. Ended by itself at 14:02.
- 14:02, 14:25, 14:29, 14:31: `TOOLS/gates.sh <worktree> <an arm's logs> <out file>` four times (each `timeout 300 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --gates=spk_gates/<name> < /dev/null`): over F9's logs with deep and pockets, over F11's, over F9's with width:vessel added, over F12's.
- 14:29: the cost count on poured at tick 57 under F9 + loudx and under F12, two processes in the background (pids 42020, 42021): `env -u LIQ_SPIKE SPK_ARM=<arm> nohup timeout 900 godot --path . --headless --script TOOLS/spk_cost_scene.gd -- poured 57 < /dev/null`. Both ended by themselves within two minutes.

Stopped: nothing. No process was signalled in this part, mine or another's.

Refused: nothing. No command was refused by the hook or by the permission check in this part.

A slip against the brief's limit of six processes: at about 12:33 the parse checks of the part-2 edits (a second or two each) were run while six probe processes of mine were running (five of Q1 and one of F9sets), so for those seconds there were seven. Nothing else went over six; from then on no Godot command was started without a free slot.

Left running: nothing. At 14:31 the process list held no Godot process and no queue of this session (the only Godot processes on the machine were the other project's, under gd-endless-drive, which were never touched).
