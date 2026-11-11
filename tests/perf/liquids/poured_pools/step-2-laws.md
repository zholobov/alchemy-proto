# Task 16b, step 2: a law-set under which poured pools settle and sort (report)

Work done in the scratch mirror of `d3df064` only. Nothing committed, the checkout untouched. Log: `task-16b-laws-probe.log` in the plan's workspace, deleted after the final review.

## 1. Status

**No law-set passes the family.** The family was run twice (six sets, 58 scenes each). The best result is 18 of 58 scenes meeting every criterion (H1 and H2 as the brief states them, with or without own weights). The acceptance scene A1 comes to rest under no set that sorts it.

- H1 as stated (K1+K3+K4+K6) rests every one-liquid fill, and 21 of 47 two-liquid scenes, 31 of the 47 unsorted.
- H1 with H2 as stated (K7+K8+K9 added) sorts what comes to rest, and fewer scenes come to rest: 13 of 47 two-liquid scenes, 10 with own weights (K13).
- Nine further candidates (K10 to K18, section 2) were each tried one at a time. None gives a set that rests and sorts A1.
- What fails is narrow and repeatable (section 6): a top layer that fills between about a quarter and three quarters of its row after a pour. 24 of 24 generated pours of 3 and 6 cells fail under both H1+H2 sets; 8 of 8 full-row pours beside the well pass every criterion.
- Two outcomes are **not understood** and are named as such in section 9. No set is recommended for building as a cure of the acceptance scene. Section 7 gives the smallest honest end.

## 2. The candidate laws (switches in the mirror, default off)

| law | one sentence | stage | verdict |
| --- | --- | --- | --- |
| K1 | The pull acts only at a deficit of at least the spawn amount. | 7 | kept (H1) |
| K3 | A request enters as particles of at most the spawn amount. | the boundary (spawn) | kept (H1) |
| K4 | A cell is full for a particle when the particle does not fit into it (fill + amount above a cell). | 13b support and carry | kept (H1) |
| K5 | Step 1's afloat-in-room clause. | 13b | superseded by K7 |
| K6 | The push acts only at an excess of at least the spawn amount. | 7 | kept (H1): this is what the push needs |
| K7 | A full cell above holds a lighter particle down only when it holds no heavier liquid. | 13b | sorts; keeps layers moving |
| K8 | A held particle with a lower place beside it takes gravity's quantum toward that side. | 13b, a new pass | flattens fills; a pump as stated (section 5) |
| K9 | A cell holds up a particle that does not fit into it only when it holds no liquid lighter than the particle. | 13b | sorts; keeps layers moving |
| K10 | Each particle's amount and mass are shared among the four nearest cells by its bilinear weights. | 2, 3, 3b | rejected: changes the meaning of every threshold |
| K11 | Stage 7's correction alone reads that shared fill. | 7 (a gather) | rests A1 only where sorting is left undone |
| K12 | The correction is solved for on its own and displaces particles without entering their velocities. | 7 to 14, a second solve | no effect on the churn |
| K13 | In stage 3b every particle weighs as itself (R24 withdrawn). | 3b | cleaner rest states; does not cure the churn |
| K14 | A particle that takes 13b's push keeps none of its own velocity. | 13 | rejected: a lone mercury particle no longer sinks (suite) |
| K15 | The pressure's free surface over a top FLUID cell lies where the column's liquid reaches. | 8, 9 | rests the one-liquid control with K8; not the two-liquid pours |
| K16 | A lighter particle rises when it fits above or the cell above holds heavier liquid, and a FLUID cell holds up a particle lighter than its majority. | 13b | no effect on the churn |
| K17 | K1's and K6's bands are strict (nothing moves at exactly a particle). | 7 | no effect |
| K18 | K8 sets the sideways velocity to the quantum, it does not add to it. | 13b | speed falls from 32_400 to 4_203, still no rest |

K2 was rejected in step 1.

## 3. H1 tested (granularity)

**The arithmetic the brief asks for.** With every particle at most the spawn amount S and a pull only at a deficit of at least S, a pull that draws one particle cannot overfill: the deficit was at least the particle. A push that throws one particle of amount a out of an excess e leaves a deficit of a - e, under S, so no pull follows. What the push needs is the same band: with a push at any excess above the rest band, an excess under a particle still moves a whole particle and leaves the hunting of step 1's M1. With K6 the 11/16 fill rests at tick 24, without it at 105 (V2 against V1). With K3 the split has nothing to divide: it only divides particles above the spawn amount, and none enters.

**Where H1 fails.** The arithmetic assumes a move moves one particle. Stage 7 moves whatever lies within reach of a face. Traced in A1 under K1+K3+K4+K6+K7+K8+K9: mercury particles sit in the bottom 1 to 18% of cell (10,8), a slab at the face to (10,9); blocks of 2 to 4 particles cross together, (10,8) reads 75% then 145% and (10,9) 75% then 125% from one substep to the next. The state after the move calls for the reverse move whatever the band. Making the bands strict (K17) changes nothing. Sharing the fill across the face (K11) removes that flip, and A1 then rests under K11, K3+K11 and K3+K11+K15 (ticks 246, 379, 152), unsorted in 3 to 4 columns with a largest fill of 1.25 to 1.63 cells. Every sorting or particle law added to K3+K11 unrests it within the 400-tick horizon (X2 to X5, Y0 to Y5, Z0, Q1, R1); K15 alone keeps it (T4).

## 4. H2 tested (potential)

**The counter.** Potential is the sum of amount times density times height; the instrument counts each upward move by the stage that made it. In A1's steady churn:

| set | window | raised | lowered | raised by stage 13 | by 13b's push | by 14 | by K8 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| K1+K3+K4+K6+K7+K8+K9 | 480 substeps from tick 200 | 7.63e12 | 8.36e12 | 87% (16_648 moves) | 3.5% | 2.1% | 7.3% |
| K3+K11 | 240 from tick 200 | 3.97e12 | 4.14e12 | 96% (9_145 moves) | 3.9% | 0.5% | off |
| K3+K11+K12 | 240 from tick 300 | 4.41e12 | 4.31e12 | 96% (9_024 moves) | 2.1% | 2.4% | off |

Stage 13 (the velocities the pressure solve hands back) makes nearly all of the lifting. It still does with the correction taken out of the velocities altogether (K12). So the lift is the projection's answer to uneven columns, not the correction's inertia. Every cell of the mercury row is pushed and pulled in turn, for instance (10,9) pushed in 124 and pulled in 116 of 240 substeps under K3+K11.

**Exchange (K7, K9).** It does what H2 says where the scene rests: under K1+K3+K4+K6+K7+K8+K9+K13 every two-liquid scene at rest is sorted with no mixed row left (10 of 10). It also keeps layers moving: 21 two-liquid scenes rest without it, 13 with it. The unit suite gives the smallest case: `twin_lone_tracer_pool_rests` (one foreign particle in a pool) no longer comes to rest under K7+K9+K13. Not traced.

**Levelling (K8).** It gives scenario 1's flat top row: fills 8/16 to 15/16 end with every cell of the top row FLUID (7 of 7), where without it fills 10/16 to 16/16 leave droplets on row 8. As stated it is a pump (section 5).

## 5. What the controls show

**The churn needs no second liquid.** Control `a1w` is A1's stream onto a floor of water (13 cells of one liquid, row 8 at 45%):

| laws | a1w |
| --- | --- |
| in force | no rest (93 moving, max 7_335) |
| K1+K3+K4+K6 | rest at 57, top row ragged (FLUID 2 of 11) |
| K1+K3+K4+K6+K8 | no rest (81 moving, max 32_400) |
| K1+K3+K4+K6+K8+K18 | no rest (82 moving, max 4_203) |
| K1+K3+K4+K6+K8+K15 | rest at 124, FLUID 9 of 11, largest fill 1.000 |
| K1+K3+K4+K6+K8+K12 | no rest (32 moving, max 7_595) |

K8 adds a quantum to a velocity of which the 19/20 blend keeps nineteen twentieths, so its terminal speed is 20 quanta, 65_520 a substep; stage 13b's push in force has the same form (about 61_000 for water in mercury). The largest speeds seen in the churn sit at that scale: 66_816, 66_807, 59_769, 52_552 and 45_677.

**The motion is sideways, in the top layer.** In A1 at ticks 300 to 305 (K1+K3+K4+K6+K7+K8+K9+K13+K14) all 122 particles lie in rows 8 to 10, 75 to 81 move in FLUID cells and 8 to 14 in AIR cells, and of the 24 fastest listed 21 move mainly sideways (vx of 9_712 to 37_864 either way) and 3 mainly up or down (vy of 10_554 to 21_147), water and mercury alike.

**A level thin layer is stable.** Painted layers of 2, 4 and 6 eighths of water over the full mercury row rest two ticks after painting, sorted, under K1+K3+K4+K6+K7+K8+K9+K13. Under the laws in force the 4-eighths and 6-eighths layers do not rest within 200 ticks. So the trouble is reaching the level state after a pour, not holding it.

**The state it hunts in.** A1 at tick 300 (H1+H2 with K13), in the map's digits (eighths of a cell, as I read them): row 8 holds water 3,5,1,3,5,5,6,0,1,5,6 and mercury 2,3,2 over the well; the mercury row reads above 8, 8, 6, 7, above 8, above 8, 7 with up to 2 eighths of water inside three of its cells. The heavy row is over its capacity by the water it holds, and the layer above straddles the half-cell threshold of the FLUID type cell by cell.

## 6. The family

58 scenes: fills k/16 for k = 6 to 16 (250 ticks); A1, A3's six, A5, A7, A8 (300), A6 (400); 36 generated pours `gen:depth:cells:nozzle:rate` (mercury depth 1 or 2 rows; 3, 6 or 11 cells of water; nozzle over the well x=8, the floor row's end x=11, a ledge x=13; rate 1/2 or 1/4 a tick; 300 ticks). Rest means every later tick's substeps skipped for 20 ticks. No identity failed in any run.

| set | at rest | every criterion | fills at rest, passing | A scenes at rest | generated at rest, passing | two-liquid unsorted | over a cell and a particle | rest ticks min, median, max |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| K1+K3+K4+K6 | 32 | 12 | 11, 2 | 2 | 19, 8 | 31 of 47 | 16 | 12, 65, 287 |
| K1+K3+K4+K6+K7+K8+K9 | 24 | 18 | 11, 8 | 3 | 10, 8 | 28 | 21 | 12, 65, 244 |
| the same with K13 | 21 | 18 | 11, 8 | 2 | 8, 8 | 22 | 14 | 12, 35, 277 |
| K1+K3+K4+K6+K7+K9+K13+K14 | 26 | 15 | 11, 2 | 3 | 12, 10 | 19 | 18 | 12, 96, 276 |
| the same with K17 | 27 | 15 | 11, 2 | 2 | 14, 11 | 21 | 15 | 12, 103, 277 |
| K3+K11+K15 | 38 | 4 | 11, 3 | 6 | 21, 0 | 32 | 45 | 37, 129, 296 |

**By the amount poured** (generated pours, at rest of 12 each):

| set | 3 cells | 6 cells | 11 cells |
| --- | --- | --- | --- |
| K1+K3+K4+K6+K7+K8+K9 | 0 | 0 | 10 |
| the same with K13 | 0 | 0 | 8, all passing every criterion |

Under the set with K13 the four full-row pours that fail are the four with the nozzle over the well; the eight beside it rest at ticks 107 to 277 and are sorted, with no mixed row, the heavy top level and no cell above a cell and a particle.

**Fills.** All eleven rest under every set (26 to 75 ticks under the sets with K8, 24 to 46 under K1+K3+K4+K6). The top row is all FLUID for 8/16 to 15/16 with K8. It is not for 6/16 and 7/16 (the top row holds 37% and 47% of its width: a film, FLUID 0 and 2 of 7) and for 16/16 (a droplet on row 8). The stream saturates: fills from 12/16 up deliver about 7 cells (row 9 at 6.0 to 6.4 cells of 7), so the fills cover top rows of 37% to about 90% of row 9 and no layer over a full row. `a1w` covers that case.

**The family's table for K1+K3+K4+K6+K7+K8+K9+K13** (the other five are in the log, section 5):

| scene | rest tick | sorting (unsorted columns, mixed rows, heavy top spread) or top row | largest fill, cells over | top layer | fails |
| --- | --- | --- | --- | --- | --- |
| fill:6/16 | 35 | FLUID 0 of 7 | 1.094, 0 | row 9: 2.62 cells of 7 | top row FLUID 0 of 7 |
| fill:7/16 | 75 | FLUID 2 of 7 | 1.057, 0 | row 9: 3.31 cells of 7 | top row FLUID 2 of 7 |
| fill:8/16 | 28 | FLUID 7 of 7 | 0.958, 0 | row 9: 4.00 cells of 7 | none |
| fill:9/16 | 26 | FLUID 7 of 7 | 0.938, 0 | row 9: 4.69 cells of 7 | none |
| fill:10/16 | 28 | FLUID 7 of 7 | 1.094, 0 | row 9: 5.12 cells of 7 | none |
| fill:11/16 | 30 | FLUID 7 of 7 | 1.081, 0 | row 9: 5.75 cells of 7 | none |
| fill:12/16 | 32 | FLUID 7 of 7 | 1.064, 0 | row 9: 6.00 cells of 7 | none |
| fill:13/16 | 29 | FLUID 7 of 7 | 1.081, 0 | row 9: 6.06 cells of 7 | none |
| fill:14/16 | 35 | FLUID 7 of 7 | 1.118, 0 | row 9: 6.06 cells of 7 | none |
| fill:15/16 | 32 | FLUID 7 of 7 | 1.116, 0 | row 9: 6.12 cells of 7 | none |
| fill:16/16 | 32 | FLUID 0 of 11 | 1.085, 0 | row 8: 0.00 cells of 11 | top row FLUID 0 of 11 |
| a1 | none in 300 | 1, 2, 1 | 1.125, 0 | row 8: 5.38 cells of 11 | not at rest (81 moving, max 41124); unsorted in 1 columns; 2 mixed rows in a column |
| a3:0 | none in 300 | 0, 1, 1 | 1.250, 1 | row 8: 5.06 cells of 11 | not at rest (98 moving, max 47955); 1 cells above a cell and a particle (largest 1.25) |
| a3:1 | none in 300 | 0, 1, 1 | 1.125, 0 | row 8: 5.00 cells of 11 | not at rest (90 moving, max 34667) |
| a3:2 | none in 300 | 1, 2, 1 | 1.125, 0 | row 7: 0.00 cells of 11 | not at rest (82 moving, max 36182); unsorted in 1 columns; 2 mixed rows in a column |
| a3:3 | none in 300 | 1, 2, 1 | 1.208, 1 | row 8: 8.06 cells of 11 | not at rest (141 moving, max 14036); unsorted in 1 columns; 2 mixed rows in a column; 1 cells above a cell and a particle (largest 1.21) |
| a3:4 | none in 300 | 1, 1, 1 | 1.625, 2 | row 7: 1.31 cells of 11 | not at rest (134 moving, max 32171); unsorted in 1 columns; 2 cells above a cell and a particle (largest 1.63) |
| a3:5 | none in 300 | 0, 1, 0 | 1.042, 0 | row 8: 2.00 cells of 11 | not at rest (67 moving, max 35883) |
| a5 | none in 300 | 1, 1, 1 | 1.344, 1 | row 6: 0.00 cells of 12 | not at rest (198 moving, max 31319); unsorted in 1 columns; 1 cells above a cell and a particle (largest 1.34) |
| a6 | none in 400 | 0, 1, 1 | 1.375, 1 | row 8: 5.25 cells of 11 | not at rest (115 moving, max 38607); 1 cells above a cell and a particle (largest 1.37) |
| a7 | 12 | 0, 0, 0 | 1.000, 0 | row 8: 11.00 cells of 11 | none |
| a8 | 71 | 0, 0, 0 | 1.000, 0 | row 7: 0.62 cells of 11 | none |
| gen:1:3:8:2 | none in 300 | 1, 1, 1 | 1.125, 0 | row 8: 2.94 cells of 11 | not at rest (48 moving, max 30287); unsorted in 1 columns |
| gen:1:3:8:4 | none in 300 | 0, 1, 1 | 1.125, 0 | row 8: 2.81 cells of 11 | not at rest (76 moving, max 48474) |
| gen:1:3:11:2 | none in 300 | 1, 2, 1 | 1.083, 0 | row 8: 3.19 cells of 11 | not at rest (81 moving, max 40841); unsorted in 1 columns; 2 mixed rows in a column |
| gen:1:3:11:4 | none in 300 | 0, 1, 1 | 1.125, 0 | row 8: 3.31 cells of 11 | not at rest (81 moving, max 42085) |
| gen:1:3:13:2 | none in 300 | 0, 1, 1 | 1.125, 0 | row 8: 3.25 cells of 11 | not at rest (80 moving, max 27391) |
| gen:1:3:13:4 | none in 300 | 0, 1, 1 | 1.125, 0 | row 8: 3.12 cells of 11 | not at rest (81 moving, max 24025) |
| gen:1:6:8:2 | none in 300 | 0, 1, 1 | 1.321, 1 | row 8: 6.25 cells of 11 | not at rest (99 moving, max 47923); 1 cells above a cell and a particle (largest 1.32) |
| gen:1:6:8:4 | none in 300 | 1, 1, 1 | 1.125, 0 | row 8: 5.81 cells of 11 | not at rest (106 moving, max 21659); unsorted in 1 columns |
| gen:1:6:11:2 | none in 300 | 1, 1, 1 | 1.125, 0 | row 8: 5.81 cells of 11 | not at rest (89 moving, max 26119); unsorted in 1 columns |
| gen:1:6:11:4 | none in 300 | 0, 1, 1 | 1.125, 0 | row 8: 5.94 cells of 11 | not at rest (92 moving, max 37952) |
| gen:1:6:13:2 | none in 300 | 0, 1, 1 | 1.042, 0 | row 8: 6.06 cells of 11 | not at rest (90 moving, max 36021) |
| gen:1:6:13:4 | none in 300 | 2, 2, 1 | 1.125, 0 | row 8: 5.94 cells of 11 | not at rest (108 moving, max 38400); unsorted in 2 columns; 2 mixed rows in a column |
| gen:1:11:8:2 | none in 300 | 1, 1, 1 | 1.625, 2 | row 7: 1.31 cells of 11 | not at rest (134 moving, max 32171); unsorted in 1 columns; 2 cells above a cell and a particle (largest 1.63) |
| gen:1:11:8:4 | none in 300 | 1, 1, 1 | 1.125, 0 | row 7: 1.06 cells of 11 | not at rest (154 moving, max 17144); unsorted in 1 columns |
| gen:1:11:11:2 | 139 | 0, 0, 0 | 1.125, 0 | row 7: 1.00 cells of 11 | none |
| gen:1:11:11:4 | 112 | 0, 0, 0 | 1.083, 0 | row 7: 0.81 cells of 11 | none |
| gen:1:11:13:2 | 147 | 0, 0, 0 | 1.083, 0 | row 7: 0.62 cells of 11 | none |
| gen:1:11:13:4 | 108 | 0, 0, 0 | 1.104, 0 | row 7: 0.81 cells of 11 | none |
| gen:2:3:8:2 | none in 300 | 1, 1, 1 | 1.300, 2 | row 7: 3.50 cells of 11 | not at rest (139 moving, max 44811); unsorted in 1 columns; 2 cells above a cell and a particle (largest 1.30) |
| gen:2:3:8:4 | none in 300 | 1, 3, 1 | 1.250, 1 | row 7: 3.25 cells of 11 | not at rest (134 moving, max 44780); unsorted in 1 columns; 3 mixed rows in a column; 1 cells above a cell and a particle (largest 1.25) |
| gen:2:3:11:2 | none in 300 | 2, 2, 1 | 1.250, 1 | row 7: 3.19 cells of 11 | not at rest (142 moving, max 38301); unsorted in 2 columns; 2 mixed rows in a column; 1 cells above a cell and a particle (largest 1.25) |
| gen:2:3:11:4 | none in 300 | 1, 2, 1 | 1.063, 0 | row 7: 3.31 cells of 11 | not at rest (140 moving, max 35621); unsorted in 1 columns; 2 mixed rows in a column |
| gen:2:3:13:2 | none in 300 | 0, 1, 1 | 1.167, 1 | row 7: 3.06 cells of 11 | not at rest (146 moving, max 45582); 1 cells above a cell and a particle (largest 1.17) |
| gen:2:3:13:4 | none in 300 | 1, 2, 1 | 1.125, 0 | row 7: 3.44 cells of 11 | not at rest (168 moving, max 42211); unsorted in 1 columns; 2 mixed rows in a column |
| gen:2:6:8:2 | none in 300 | 1, 1, 1 | 1.125, 0 | row 7: 5.81 cells of 11 | not at rest (187 moving, max 25890); unsorted in 1 columns |
| gen:2:6:8:4 | none in 300 | 3, 2, 1 | 1.125, 0 | row 7: 5.94 cells of 11 | not at rest (165 moving, max 29037); unsorted in 3 columns; 2 mixed rows in a column |
| gen:2:6:11:2 | none in 300 | 0, 1, 1 | 1.250, 1 | row 7: 6.06 cells of 11 | not at rest (177 moving, max 24931); 1 cells above a cell and a particle (largest 1.25) |
| gen:2:6:11:4 | none in 300 | 2, 2, 1 | 1.250, 1 | row 7: 6.00 cells of 11 | not at rest (189 moving, max 48331); unsorted in 2 columns; 2 mixed rows in a column; 1 cells above a cell and a particle (largest 1.25) |
| gen:2:6:13:2 | none in 300 | 0, 1, 1 | 1.250, 3 | row 7: 5.62 cells of 11 | not at rest (194 moving, max 36324); 3 cells above a cell and a particle (largest 1.25) |
| gen:2:6:13:4 | none in 300 | 0, 1, 1 | 1.125, 0 | row 7: 6.19 cells of 11 | not at rest (150 moving, max 27929) |
| gen:2:11:8:2 | none in 300 | 1, 1, 1 | 1.125, 0 | row 6: 0.81 cells of 12 | not at rest (206 moving, max 16138); unsorted in 1 columns |
| gen:2:11:8:4 | none in 300 | 1, 2, 1 | 1.125, 0 | row 6: 0.44 cells of 12 | not at rest (210 moving, max 15988); unsorted in 1 columns; 2 mixed rows in a column |
| gen:2:11:11:2 | 108 | 0, 0, 0 | 1.125, 0 | row 6: 0.19 cells of 12 | none |
| gen:2:11:11:4 | 107 | 0, 0, 0 | 1.125, 0 | row 6: 0.94 cells of 12 | none |
| gen:2:11:13:2 | 131 | 0, 0, 0 | 1.125, 0 | row 6: 1.00 cells of 12 | none |
| gen:2:11:13:4 | 277 | 0, 0, 0 | 1.062, 0 | row 6: 0.81 cells of 12 | none |

**Each failure.**
- Fills 6/16, 7/16, 16/16: at rest; the top row is a film, which the all-FLUID measure cannot pass. Not a hunting.
- Pours of 3 and 6 cells, A1, A3:0 to A3:3, A6 (top layer a quarter to three quarters of its row): not at rest, 67 to 160 particles moving at 14_000 to 48_000. Partly explained: the one-liquid control shows K8's push alone sustains this motion, and the potential account shows the projection lifting. Without K8 the two-liquid scenes still churn (V1 to V3, V7, W5), and that part is **not understood**.
- Full-row pours over the well (4), A3:4, A5: not at rest under the set with K13; two of the four rest (unsorted) under K1+K3+K4+K6+K7+K8+K9 and two (sorted) under the K14 set; A5 rests under K1+K3+K4+K6+K7+K8+K9 and at 125 under the K14 set. Set-dependent, **not understood**.

## 7. The smallest honest end

**Can be asserted** (figures under K1+K3+K4+K6+K7+K8+K9+K13):
- Scenario 1 for fills 8/16 to 15/16: rest within 35 ticks, flat top row. For 6/16, 7/16 and 16/16: rest within 75 ticks, top row a film.
- A7 (rest at 12) and A8 (71): sorted, no mixed row, largest fill exactly a cell.
- A full row of water poured beside the well onto mercury of one or two rows: 8 of 8 rest by tick 277, sorted.

**Cannot be asserted under any set tried:** A1 as specified (5 cells over the well), A3, A6, any pour leaving a top layer between about a quarter and three quarters of its row, a full-row pour over the well.

**If only H1 is built** (K1+K3+K4+K6): every fill rests within 46 ticks, `a1w` at 57, A7 at 12, A8 at 81; top rows stay ragged and two-liquid columns unsorted (31 of 47).

## 8. Termination argument

None can be given. No quantity was found that the laws cannot raise. Potential is raised mainly by stage 13 in every set measured (87 to 96% of the raising). The places a stage can raise it, and what bounds each:
- Stage 13, relieving an over-full cell upward: bounded by the over-fill present, which only an entering particle creates.
- Stage 13, answering uneven columns: **unbounded as measured**; this is the open part.
- Stage 13b's push and K8's push: each adds a quantum a substep to a kept velocity; bounded only by the blend, at 20 quanta. K18 bounds K8's at one quantum and motion still persists.
- Stage 7's correction: bounded by the bands K1 and K6 for one particle; not for a slab at a face.

## 9. Existing tests (unit suite in mirror copies, without `-d`)

| set | passed of 526 | failing |
| --- | --- | --- |
| K1+K3+K4+K6 | 509 | 17 |
| K1+K3+K4+K6+K7+K9+K13 | 500 | 26 |
| the same with K14 | 493 | 33 |

Under K1+K3+K4+K6 the 17 are: the pins of the laws changed (`spawn_request_above_cell_enters_as_parts`, `spawn_expand_parts_law`, `bridge_apply_requests_become_particles`, `bridge_apply_request_above_cell_enters_as_parts`, `divergence_density_correction`); tests that pin replayed figures (`liquids_golden_hash`, `golden_scene_shape`, `liquids_determinism_twice`, `liquids_skip_on_off`, `liquids_save_load_mid_run`, `inputs_spigot_held_on_in_the_cauldron`, `scenario_1_spigot_fill_rests`, `scenario_5_stream_washes_sand`: the pins move; whether each property under its pin still holds I did not check one by one, and scenario 1's flat top row does not hold without K8); `twin_pour_rests` (rests at substep 139 where 198 was pinned: the property holds); and three whose property I did not check: `tick_light_pile_under_water_rises` (2 requests and 1 remove where 1 and 0 were pinned), `tick_light_bed_under_pool_comes_to_rest`, `tick_rest_and_lift_meet_in_one_apply` (2 requests and 2 removes where 1 and 1).

Adding K7+K9+K13 adds nine: the pins of 13b and 3b (`buoyancy_quantum`, `buoyancy_afloat_at_surface`, `g2p_carried_air_particle_follows_grid`, `advect_carried_air_particle_no_gravity`, `mass_supported_loads_medium`, `mass_afloat_loads_medium`); `twin_layered_pool_rests` and `twin_thin_light_layer_rests` (both still rest, at substeps 7 and 16 where 8 and 23 were pinned); and **`twin_lone_tracer_pool_rests`, which no longer rests (rest -1): a property broken.**

K14 breaks **`twin_mercury_sinks`** (the particle stays in its row for 60 substeps) and slows `twin_bubble_rises`. K14 is rejected for that.

## 10. Costs

- **Stages changed.** H1: 7 (K1, K6), the boundary (K3), 13b (K4). H2: 13b (K7, K9), one new per-particle pass after 13b (K8), 3b (K13). Of the others, K11 needs a gather of neighbours' particles in stage 7, K12 a second pressure solve a substep, K15 one weight in stages 8 and 9.
- **Look.** K3 makes the stream of eighth-cell particles (A1 holds 122 particles at tick 300). Without K8, fills from 10/16 leave droplets on the row above the pool; with it they join the pool. Films on a full row stay where they are under every set.
- **Suite time.** Not measured: the suites ran in mirror copies on a shared machine without `-d`.

## 11. What I am unsure of

1. Why a two-liquid layer of a quarter to three quarters of a row never rests once exchange is on. Tested and excluded as the sole cause: the correction's inertia (K12), R24's loading (K13), the unbounded drift (K14), the head of a half-full cell (K15), the afloat clause (K16), the bands' strictness (K17), K8's accumulation (K18).
2. Why full-row pours over the well differ from those beside it, and differ between sets.
3. Why K14 stops a lone mercury particle; why the lone tracer does not rest under K7+K9+K13. Neither traced.
4. The horizon is 300 ticks. Under K3+K11 A1 rested at 379, so a "none in 300" under the K11 sets may rest later; under the H1+H2 sets A1 still had 80 to 100 particles moving at tick 400.
5. K11, K12 and K15 are sketches in the twin: not checked against the hash point or for the GLSL port's cost.
6. The potential account for K1+K3+K4+K6+K7+K8+K9 is from figures recorded when the run was made; its raw output was not kept.

**The three smallest scenes to trace next**, each one mechanism: `twin_lone_tracer_pool_rests` under K7+K9+K13 (exchange, one particle); `a1w` under K1+K3+K4+K6+K8+K18 (levelling, one liquid, 82 moving at 4_203); `a1w` under K1+K3+K4+K6+K8+K15, the variant where the one-liquid layer over a full row rested flattest (FLUID 9 of 11, largest fill 1.000), whose family was not run.

## 12. Variants

Each cell: the rest tick, or "no" with the particles moving and the largest speed at the end; then for two liquids [unsorted columns / most mixed rows in a column / heavy top spread], for one liquid [top row, FLUID cells of its width].

**Short list (11/16 fill, A8 300 ticks, A1 400 ticks):**

| variant | laws | fill:11/16 | a8 | a1 |
| --- | --- | --- | --- | --- |
| V0 | the laws in force | no (4 moving, max 2433) [row 8, 0 of 11] | no (37 moving, max 5027) [0/1/1] | no (97 moving, max 45677) [2/2/1] |
| V1 | K1+K3+K4 | 105 [row 8, 0 of 11] | 144 [0/1/1] | no (97 moving, max 26403) [3/2/1] |
| V2 | K1+K3+K4+K6 | 24 [row 8, 0 of 11] | 81 [0/1/1] | no (92 moving, max 34325) [4/2/1] |
| V3 | K1+K3+K4+K7+K9 | 105 [row 8, 0 of 11] | 59 [0/1/1] | no (81 moving, max 28240) [1/2/1] |
| V4 | K1+K3+K4+K7+K8+K9 | 95 [row 9, 7 of 7] | 79 [0/1/1] | no (94 moving, max 31667) [2/2/1] |
| V5 | K1+K3+K4+K6+K7+K8+K9 | 30 [row 9, 7 of 7] | 77 [0/1/1] | no (87 moving, max 32694) [3/2/1] |
| V6 | K3+K7+K8+K9 | no (1 moving, max 744) [row 9, 7 of 7] | 77 [0/0/0] | no (87 moving, max 60277) [1/2/1] |
| V7 | K1+K3+K4+K6+K7+K9 | 24 [row 8, 0 of 11] | 63 [0/1/1] | no (89 moving, max 26521) [1/1/1] |
| W0 | K10 | 48 [row 8, 0 of 11] | no (113 moving, max 31586) [1/1/1] | 324 [3/2/1] |
| W1 | K7+K9+K10 | 30 [row 8, 0 of 11] | no (21 moving, max 5500) [1/2/2] | 100 [1/1/1] |
| W2 | K7+K8+K9+K10 | 42 [row 8, 0 of 11] | no (66 moving, max 41584) [0/0/0] | no (3 moving, max 2877) [1/1/1] |
| W3 | K3+K7+K8+K9+K10 | 42 [row 8, 0 of 11] | no (94 moving, max 25226) [0/0/0] | 106 [1/0/0] |
| W4 | K1+K3+K4+K6+K7+K8+K9+K10 | 27 [row 9, 7 of 7] | no (81 moving, max 8089) [0/0/0] | no (18 moving, max 9537) [1/1/0] |
| X0 | K11 | 34 [row 8, 0 of 11] | 76 [0/1/0] | 246 [3/2/1] |
| X1 | K3+K11 | 34 [row 8, 0 of 11] | 69 [0/1/1] | 379 [3/3/1] |
| X2 | K3+K7+K9+K11 | 30 [row 8, 0 of 11] | 70 [0/1/1] | no (100 moving, max 22026) [1/1/1] |
| X3 | K3+K7+K8+K9+K11 | 33 [row 9, 7 of 7] | 79 [0/0/0] | no (94 moving, max 35112) [1/2/1] |
| X4 | K1+K3+K4+K6+K7+K8+K9+K11 | 30 [row 9, 7 of 7] | 62 [0/1/0] | no (96 moving, max 66816) [1/2/1] |
| X5 | K3+K4+K7+K8+K9+K11 | 33 [row 9, 7 of 7] | 79 [0/0/0] | no (94 moving, max 35112) [1/2/1] |
| Y0 | K3+K8+K11 | 65 [row 8, 0 of 11] | 77 [0/1/0] | no (98 moving, max 39393) [1/2/1] |
| Y1 | K3+K9+K11 | 30 [row 8, 0 of 11] | 71 [0/1/1] | no (86 moving, max 30898) [2/2/1] |
| Y2 | K3+K7+K11 | 34 [row 8, 0 of 11] | 67 [0/1/1] | no (91 moving, max 36970) [0/1/1] |
| Y3 | K3+K5+K11 | 34 [row 8, 0 of 11] | 74 [0/1/1] | no (85 moving, max 24634) [0/1/1] |
| Y4 | K1+K3+K4+K11 | 42 [row 8, 0 of 11] | 101 [0/1/1] | no (99 moving, max 27651) [0/1/1] |
| Y5 | K1+K3+K4+K6+K11 | 25 [row 8, 0 of 11] | 61 [0/1/1] | no (94 moving, max 26517) [0/1/1] |
| Z0 | K3+K11+K12 | 40 [row 8, 0 of 11] | 66 [0/1/1] | no (67 moving, max 42854) [1/2/1] |
| Z1 | K3+K12 | no (0 moving, max 0) [row 8, 0 of 11] | 75 [0/1/1] | no (97 moving, max 15214) [3/2/1] |
| Z2 | K3+K7+K9+K11+K12 | 45 [row 8, 0 of 11] | 62 [0/1/1] | no (87 moving, max 31459) [1/1/1] |
| Z3 | K3+K7+K8+K9+K11+K12 | 44 [row 8, 0 of 11] | 66 [0/0/0] | no (73 moving, max 33575) [1/2/1] |
| Z4 | K1+K3+K4+K6+K7+K8+K9+K11+K12 | 32 [row 8, 0 of 11] | 64 [0/1/0] | no (80 moving, max 59769) [1/2/1] |
| Z5 | K12 | no (0 moving, max 0) [row 8, 0 of 11] | no (1 moving, max 1110) [0/1/1] | no (72 moving, max 10844) [2/3/1] |
| Q0 | K13 | no (4 moving, max 2433) [row 8, 0 of 11] | 96 [0/0/0] | no (114 moving, max 52552) [4/3/1] |
| Q1 | K3+K11+K13 | 34 [row 8, 0 of 11] | 93 [0/0/0] | no (73 moving, max 38560) [2/1/1] |
| Q2 | K3+K11+K12+K13 | 40 [row 8, 0 of 11] | 172 [0/0/0] | no (78 moving, max 43491) [3/3/1] |
| Q3 | K3+K7+K9+K11+K13 | 30 [row 8, 0 of 11] | 70 [0/1/0] | no (95 moving, max 24419) [3/2/1] |
| Q4 | K3+K7+K8+K9+K11+K12+K13 | 44 [row 8, 0 of 11] | 65 [0/1/0] | no (67 moving, max 26716) [2/2/1] |
| Q5 | K1+K3+K4+K6+K7+K8+K9+K13 | 30 [row 9, 7 of 7] | 71 [0/0/0] | no (88 moving, max 29490) [0/1/1] |
| R0 | K14 | no (4 moving, max 2433) [row 8, 0 of 11] | no (56 moving, max 7016) [0/1/1] | no (80 moving, max 13788) [2/3/1] |
| R1 | K3+K11+K14 | 34 [row 8, 0 of 11] | 81 [1/2/1] | no (93 moving, max 24702) [4/2/1] |
| R2 | K1+K3+K4+K6+K7+K8+K9+K14 | 30 [row 9, 7 of 7] | 184 [0/0/0] | no (88 moving, max 34728) [2/3/1] |
| R3 | K1+K3+K4+K6+K7+K8+K9+K13+K14 | 30 [row 9, 7 of 7] | 150 [0/0/0] | no (94 moving, max 21085) [0/1/1] |
| R4 | K3+K7+K8+K9+K11+K14 | 33 [row 9, 7 of 7] | 107 [0/1/0] | no (84 moving, max 38364) [2/2/1] |
| R5 | K1+K3+K4+K5+K14 | 105 [row 8, 0 of 11] | 64 [1/2/1] | no (101 moving, max 15391) [5/2/1] |
| T0 | K15 | no (4 moving, max 2639) [row 8, 0 of 11] | no (4 moving, max 2706) [0/0/0] | no (87 moving, max 13705) [3/2/1] |
| T1 | K3+K15 | no (4 moving, max 2639) [row 8, 0 of 11] | no (63 moving, max 4687) [0/1/1] | no (103 moving, max 20541) [4/2/1] |
| T2 | K1+K3+K4+K6+K7+K8+K9+K15 | 45 [row 9, 7 of 7] | no (2 moving, max 1291) [0/0/0] | no (98 moving, max 66807) [1/2/1] |
| T3 | K1+K3+K4+K6+K7+K8+K9+K13+K15 | 45 [row 9, 7 of 7] | no (20 moving, max 3697) [0/0/0] | no (102 moving, max 45356) [1/2/1] |
| T4 | K3+K11+K15 | 73 [row 8, 0 of 11] | 106 [0/1/1] | 152 [4/3/1] |
| T5 | K1+K3+K4+K6+K7+K8+K9+K13+K14+K15 | 45 [row 9, 7 of 7] | 173 [0/0/0] | no (95 moving, max 23887) [1/2/1] |

**With two thin pours (300 ticks each):**

| variant | laws | fill:11/16 | a8 | a1 | gen:1:6:11:4 | gen:2:3:13:2 |
| --- | --- | --- | --- | --- | --- | --- |
| U0 | K1+K3+K4+K6+K7+K8+K9+K13+K17 | 30 [row 9, 7 of 7] | 66 [0/1/0] | no (79 moving, max 43413) [1/1/1] | no (101 moving, max 33886) [0/1/1] | no (154 moving, max 49852) [0/1/1] |
| U1 | K1+K3+K4+K6+K7+K8+K9+K17 | 30 [row 9, 7 of 7] | 65 [0/1/1] | no (85 moving, max 26192) [0/1/1] | no (92 moving, max 20184) [1/1/1] | no (153 moving, max 27767) [1/1/1] |
| U2 | K1+K3+K4+K6+K7+K8+K9+K13+K16+K17 | 30 [row 9, 7 of 7] | 63 [0/0/0] | no (70 moving, max 19653) [1/1/1] | no (96 moving, max 21517) [0/1/1] | no (159 moving, max 28579) [0/1/1] |
| U3 | K1+K3+K4+K6+K7+K8+K9+K13+K16 | 30 [row 9, 7 of 7] | 79 [0/0/0] | no (86 moving, max 29547) [0/1/1] | no (91 moving, max 29474) [0/1/0] | no (157 moving, max 43824) [0/1/1] |
| U4 | K1+K3+K4+K6+K7+K8+K9+K11+K13+K17 | 30 [row 9, 7 of 7] | 67 [0/1/0] | no (70 moving, max 45841) [2/2/1] | no (83 moving, max 31125) [0/1/1] | no (122 moving, max 21996) [0/1/1] |
| U5 | K1+K3+K4+K6+K7+K8+K9+K11+K13+K16+K17 | 30 [row 9, 7 of 7] | 58 [0/1/0] | no (84 moving, max 30156) [0/1/1] | no (99 moving, max 31779) [0/1/1] | no (163 moving, max 39995) [0/1/1] |

**With A1's stream onto water:**

| variant | laws | fill:11/16 | a8 | a1 | gen:1:6:11:4 | gen:2:3:13:2 | a1w |
| --- | --- | --- | --- | --- | --- | --- | --- |
| W0 | K1+K3+K4+K6+K8+K18 | 76 [row 9, 7 of 7] | 83 [1/2/1] | no (82 moving, max 35475) [4/2/1] | no (105 moving, max 50024) [3/2/1] | no (58 moving, max 6803) [5/2/1] | no (82 moving, max 4203) [row 8, 7 of 11] |
| W1 | K1+K3+K4+K6+K7+K8+K9+K13+K18 | 76 [row 9, 7 of 7] | 114 [0/0/0] | no (108 moving, max 19651) [1/2/1] | no (107 moving, max 15039) [0/1/1] | no (149 moving, max 17681) [1/2/1] | no (82 moving, max 4203) [row 8, 7 of 11] |
| W2 | K1+K3+K4+K6+K7+K8+K9+K13+K14+K18 | 76 [row 9, 7 of 7] | 99 [0/0/0] | no (104 moving, max 13844) [0/1/1] | no (116 moving, max 31545) [0/1/1] | no (154 moving, max 24801) [0/1/1] | no (82 moving, max 4203) [row 8, 7 of 11] |
| W3 | K1+K3+K4+K6+K7+K8+K9+K13+K14+K15+K18 | 52 [row 9, 7 of 7] | no (32 moving, max 5338) [0/0/0] | no (96 moving, max 13109) [0/1/1] | no (88 moving, max 33307) [1/2/1] | no (140 moving, max 16366) [0/1/1] | 90 [row 8, 8 of 11] |
| W4 | K1+K3+K4+K6+K7+K8+K9+K13+K14+K16+K17+K18 | 76 [row 9, 7 of 7] | 111 [0/0/0] | no (79 moving, max 24252) [0/1/1] | no (96 moving, max 7340) [1/1/1] | no (158 moving, max 8113) [0/1/1] | 116 [row 8, 4 of 11] |
| W5 | K1+K3+K4+K6+K7+K9+K13+K14 | 24 [row 8, 0 of 11] | 77 [0/0/0] | no (90 moving, max 13814) [1/1/1] | no (101 moving, max 26596) [0/1/1] | 248 [0/1/1] | 57 [row 8, 2 of 11] |

**Controls** (painted thin layers `thin:eighths:m` over mercury or `:w` over water; `a1w`; `fill:21/16` delivers what 16/16 does):

| variant | laws | thin:4:m | thin:4:w | thin:2:m | thin:6:m | a1w |
| --- | --- | --- | --- | --- | --- | --- |
| H12w | K1+K3+K4+K6+K7+K8+K9+K13 | 12 [0/0/0] | 12 [row 8, 11 of 11] | 12 [0/0/0] | 12 [0/0/0] | no (81 moving, max 32400) [row 8, 7 of 11] |
| V0 | the laws in force | no (87 moving, max 33239) [1/2/1] | 17 [row 8, 11 of 11] | 16 [0/0/0] | no (49 moving, max 8998) [0/1/1] | no (93 moving, max 7335) [row 8, 4 of 11] |

| variant | laws | a1w | fill:21/16 |
| --- | --- | --- | --- |
| 0 | the laws in force | no (93 moving, max 7335) [row 8, 4 of 11] | 192 [row 8, 0 of 11] |
| 1 | K1+K3+K4+K6 | 57 [row 8, 2 of 11] | 33 [row 8, 0 of 11] |
| 2 | K1+K3+K4+K6+K8 | no (81 moving, max 32400) [row 8, 7 of 11] | 32 [row 8, 0 of 11] |
| 3 | K3+K11 | 104 [row 8, 1 of 11] | 44 [row 8, 0 of 11] |
| 4 | K3+K11+K15 | 103 [row 8, 6 of 11] | 89 [row 8, 0 of 11] |
| 5 | K1+K3+K4+K6+K8+K15 | 124 [row 8, 9 of 11] | 98 [row 9, 7 of 7] |
| 6 | K1+K3+K4+K6+K8+K11 | 49 [row 8, 1 of 11] | 30 [row 9, 7 of 7] |
| 7 | K1+K3+K4+K6+K8+K12 | no (32 moving, max 7595) [row 8, 6 of 11] | 32 [row 9, 7 of 7] |
| 8 | K1+K3+K4+K6+K8+K11+K12+K15 | 72 [row 8, 4 of 11] | 56 [row 9, 7 of 7] |

## 13. Files

- This report: `tests/perf/liquids/poured_pools/step-2-laws.md`
- Log (results, accounts, the laws' code as a diff against `d3df064`): `task-16b-laws-probe.log` in the plan's workspace, deleted after the final review
- The switches and the probes: `tests/perf/liquids/poured_pools/laws-and-probes.diff`, a patch against `d3df064` (switches in `src/liquids/liq_knobs.gd`; probes in `tests/probes/`: `c3.gd` the family's criteria, `c2.gd` the potential account, `c5.gd` who moves). The runners the probes' headers name were shell wrappers of `godot --path . --headless --script tests/probes/<probe> -- <arguments>`; see `README.md`.
