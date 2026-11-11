# Task 16b, step 3: three traces, then one run of the family (report)

Work done in the scratch mirror of `d3df064` only. Nothing committed, the checkout untouched. H1 (K1+K3+K4+K6) is on in every run. Log: `task-16b-traces-probe.log` in the plan's workspace, deleted after the final review.

## 1. Status

Each of the three traces ends in a mechanism. None of them gives a law over H1 that I can argue for across the family:

- **Trace 1.** The half-cell reading is right, and it is half the story. The other half is an exchange of single particles with the full row under the layer. No set rests every one-liquid scene level. H1 alone rests all 21 of them, ragged.
- **Trace 2.** K13 keeps the lone tracer moving, not the exchange. Drop K13; R24 stays.
- **Trace 3.** The smallest scene that churns needs no exchange law and no mercury out of place: water laid unevenly on a full mercury row, under H1 alone. Its cycle is H1's own push and fit acting on more than one particle at a time. I have no generic law that cures it.
- **The family, once**, under H1+K7+K9+K15+K17: 30 of 58 at rest, 12 meeting every criterion. That is no better than step 2's sets (18 at best).

**The set I would build over H1: none.** The search ends here. Section 6 says what H1 alone can assert.

## 2. Trace 1: a one-liquid partial layer

### 2.1 The stroke, counted

`a1w` under H1+K8+K18, 240 substeps from tick 200, row 8 (the layer):

| what | count |
| --- | --- |
| type flips in the row (each of 11 cells, 11 to 33 times each way) | 469 |
| sideways crossings by stage 13, from a FLUID cell into an AIR cell | 128 |
| sideways crossings by stage 13, FLUID to FLUID and AIR to AIR | 9 and 11 |
| sideways crossings by K8 | 2 |
| stage 13's sideways crossings within 12 substeps of a flip of either cell | 134 of 148 |
| crossings out of and into the layer's row, up or down, by stage 13 | 214 out, 234 in |

Each cell's fill swings between an eighth and three quarters of a cell (8 to 50 sixty-fourths).

**The reading holds for the sideways stroke.** A FLUID cell carries a whole cell's head, sheds into its AIR neighbour, and the two swap sides of the threshold. K8 makes almost none of the crossings.

**A second stroke is larger and the reading does not name it.** The row under the layer holds a cell per cell, give or take a particle. H1's bands act at exactly a particle: a cell one over is pushed, a cell one under is pulled. In `lay:2` under H1+K15 every cell of the row under the layer is pushed in 22 to 32 and pulled in 23 to 32 of 120 substeps, and the commonest crossings are straight up out of that row (28, 28, 25, 24 per cell).

### 2.2 What K15 does

Settling window of `a1w` (ticks 14 to 34):

| set | flips | stage 13, FLUID into AIR | all of stage 13 sideways | K8's |
| --- | --- | --- | --- | --- |
| H1 | 350 | 133 | 170 | |
| H1+K15 | 52 | 32 | 67 | |
| H1+K8+K18 | 231 | 208 | 301 | 72 |
| H1+K8+K19 | 141 | 203 | 240 | 145 |
| H1+K8+K15+K19 | 42 | 170 | 205 | 139 |
| H1+K8+K15+K19+K20 | 896 | 221 | 253 | 3_482 |

- K15 removes most of the threshold stroke: flips fall from 350 to 52.
- **The threshold still injects a step, and it is under the rest speed.** A cell at 0.49 has no equation. At 0.51 its head is K15's floor, an eighth of a cell, which drives a side face by 3_276 / 8 = 409 a substep. The rest speed is 655, so a resting particle is not moved.
- **A cell between a half and 0.70 of a cell does not push at all.** The drive passes 655 only when the surface stands 0.2 of a cell above the centre. So K15 levels FLUID cells among themselves to within about 1.6 particles and leaves a mound of up to 0.70 beside a film.
- **A drive under the rest speed keeps a moving particle moving.** In `fill:9/16` under the K21 set two particles hold 1_865 and 1_836 sideways for good. By the blend's arithmetic that is the terminal speed of a drive of about 93 a substep (20 times it). The rest rule reads the velocity, not the drive.
- K15 alone leaves the second stroke: `lay:2` does not rest under H1+K15. With the bands strict (K17) it rests at 69.

### 2.3 K8's forms

| form | what it stores | result on the 21 one-liquid scenes |
| --- | --- | --- |
| K8: adds the quantum to the velocity | momentum, to 20 quanta | a pump (step 2: `a1w` 81 moving at 32_400) |
| K18: sets the velocity to the quantum | momentum of one quantum, which stage 2 hands to the grid | `a1w` 82 moving at 4_203 |
| K19: moves the place by the quantum, no velocity | none | 19 at rest; `a1w` and `lay:4` do not rest |
| K20: K19 for any surface particle beside a lower cell, all at once | none | flips back and forth: 3_482 crossings in 240 substeps |
| K21: K20, only the particle nearest the face, in one displacement | none | 17 to 19 at rest; films level |

K20 fails because every particle of a cell qualifies together and they cross as a block. K21 moves one particle a face a substep, and for that form the sum of the squares of the fills falls with every crossing, so it cannot cycle by itself. It levels what the pressure cannot: fills 6/16 and 7/16 end with a spread of 4 and 2 sixty-fourths (8 is a particle). It still leaves 2 to 4 scenes awake, through the creep of 2.2 and through the layer scenes.

**GLSL cost.** K19 is one particle pass. K21 is two: each particle's side from the fields, then a loop over its cell's list (stage 2's lists) to find whether it is the nearest. K15 is one weight for each FLUID cell under an AIR cell in stages 8 and 9, a division that can be written once a substep. K17 is two comparisons.

### 2.4 The 21 one-liquid scenes

The 11 fills, `a1w`, layers of 2, 4 and 6 eighths laid as whole cells from the left (`lay`), and 3 and 6 cells poured onto a water floor from x = 8, 11, 13 (`pw`). Level means the top layer's cells differ by at most a particle.

| set | at rest | level | largest spread at rest (particles) |
| --- | --- | --- | --- |
| H1 | 21 | 2 | 4.0 |
| H1+K17 | 20 | 0 | 5.0 |
| H1+K15 | 20 | 9 | 5.0 |
| H1+K15+K17 | 21 | 8 | 5.6 |
| H1+K8+K15 | 19 | 5 | 6.0 |
| H1+K8+K15+K18 | 20 | 6 | 6.0 |
| H1+K8+K19 | 19 | 3 | 4.1 |
| H1+K8+K15+K19 | 19 | 7 | 6.0 |
| H1+K8+K20+K21 | 17 | 9 | 3.0 |
| H1+K8+K17+K20+K21 | 19 | 8 | 3.0 |
| H1+K8+K15+K20+K21 | 17 | 8 | 4.0 |
| H1+K8+K15+K17+K20+K21 | 18 | 11 | 2.6 |

**No set rests every one-liquid scene level.** The smallest set under which every one rests is H1 itself (24 to 107 ticks). It rests because any state whose cells all stand on one side of the threshold is a fixed point, level or not: its spreads reach 4 particles, and most fills from 10/16 leave droplets on the row above. H1+K15+K17 also rests all 21 (32 to 271 ticks) and levels the FLUID top rows of fills 9/16 to 16/16 to within a particle (8/16 to 1.6), with droplets left on the row above; it does not level a film or a layer over a full row (spreads of 1.6 to 5.6 particles).

## 3. Trace 2: the lone tracer

| set | the flag first clears at substep | the tracer's path |
| --- | --- | --- |
| H1 | 137 | sinks to the floor row by 98, hops between (2,10) and (3,10) until 123 |
| H1+K7+K9 | 137 | the same, substep for substep |
| H1+K13 | never in 600 | still hopping at 454 |
| H1+K7+K9+K13 | never in 600 | the same figures as H1+K13 |
| H1+K7+K9+K15+K17 | 471 | sinks straight down by 99 |

**It is K13.** With every particle weighing as itself, the cell that holds the tracer on the floor is heavier than its neighbours, and the projection answers that with flow for ever. In the last 48 of 600 substeps: 16 to 37 particles move; stage 13 stores 960 velocities and stage 13b none; the tracer itself moves in 2 substeps; stage 7 pushes (2,9) in 12 and pulls (2,10) in 11; that column reads 1.25 cells over 0.875; two water particles cross between the two cells 9 and 3 times. The exchange clauses change nothing here: the run with them is identical to H1's.

**Drop K13. R24 stays.** Step 2's line that the tracer stops resting "under K7+K9+K13" should read "under K13".

## 4. Trace 3: the smallest two-liquid scene that churns

| set | 1: water at 6 eighths on six cells, five empty | 2: level water, one mercury particle lifted | 3: level water, one water particle inside |
| --- | --- | --- | --- |
| H1 | no rest (81 moving, max 35_612) | no rest (84, 59_045) | rest at 19, sorted |
| H1+K7+K9 | no rest (60, 35_687) | no rest (73, 20_797) | rest at 25 |
| H1+K7+K9+K15+K17 | no rest (62, 32_728) | rest at 12 | rest at 19 |
| the same with K8+K20+K21 | no rest (72, 41_180) | no rest (82, 21_607) | no rest (50, 44_350) |

**Scene 1 never rests, under H1 alone.** Uneven layers on a water floor do rest under H1 (`lay:2`, `lay:4`, `lay:6` at 35, 51, 30). So the smallest churn needs no exchange law, no levelling and no mercury out of place.

### 4.1 The cycle (scene 1, H1, column 6, from tick 100)

Fills in sixty-fourths (8 is a particle, 64 a cell); `corr` is stage 7's correction on the lower cell; `v` the face between the cells, negative upward.

```
0: up  0 AIR          | low 72 (Hg 56, W 16) corr -4096 | v -2100
4: up  0 AIR          | low 72 (Hg 56, W 16) corr -4096 | v -2002 | mercury 12 and 32 up by stage 13
5: up 16 AIR (Hg 16)  | low 56 (Hg 40, W 16) corr +4096 | v +1799 | mercury 12 down by stage 14; mercury 5 out sideways
6: up  8 AIR (Hg 8)   | low 56 (Hg 40, W 16) corr +4096 | v +1090 | mercury 32 down by stage 14; mercury 5 back in
7: up  0 AIR          | low 72 (Hg 56, W 16) corr -4096 | v -1682 | mercury 4 and 12 up by stage 13
8: up 16 AIR (Hg 16)  | low 56 (Hg 40, W 16) corr +4096 | v +2376 | mercury 4 and 12 down by stage 14
9: up  0 AIR          | low 72 (Hg 56, W 16) corr -4096 | ...
```

- **The state.** The mercury cell (6,9) holds nine particles for eight places: seven of mercury and two of water. The two water particles stay inside it because the cell above is AIR, and a lighter particle under an AIR cell is afloat (R61).
- **Up-stroke, stages 7 and 13.** The cell is over by exactly a particle, K6's push acts (-4_096), and the face above carries about 2_000 upward. The particles lying at that face are mercury, and two of them cross together.
- **What that state calls for.** The cell is now one under. Each of the two fits back (K4: 56 + 8 is not above 64), so neither is carried, and K1's pull acts at a deficit of exactly a particle (+4_096).
- **Down-stroke, stage 14.** Both fall back, in one substep or in two. In substep 6 the second one's fit test still reads room, because a third particle has just left sideways and returns in the same substep. The cell is nine again.
- **Period** 3 to 5 substeps. Over 240 substeps: 71 crossings of mercury up out of (6,9) by stage 13, and back by stage 13b (54), stage 13 (11) and stage 14; stage 13 makes 96% of the potential raised.

Two faults of H1 itself make the cycle, each a move right for one particle and made by more than one:
1. The push at an excess of one particle throws two, the pair at the face. The cell is left one under.
2. The fit test admits every particle that reads room in the substep's field. Two arrive for one place. The cell is left one over.

### 4.2 With exchange on (H1+K7+K9, column 7)

The same stroke with another down-stroke. The cell above is FLUID and mixed (two to four mercury particles and three of water) over a mercury cell that is exactly full. The projection passes mercury particle 17 down into the full cell, the cell is one over, K6 pushes, stage 13 returns a particle up. Particle 17 crosses the face 12 times in 44 substeps.

### 4.3 Scene 2's cycle

The hole (6,9) holds seven particles of mercury, one under. K1's pull acts at exactly a particle and the face above carries 3_028 to 3_156 downward. At substep 13 a water particle crosses down into the mercury row. The water cell above is then under half a cell and turns AIR, which starts trace 1's stroke in the layer. A second water particle follows at substep 22, the cell is one over, the push acts, and K7 sends the water back up at 25. With K15+K17 nothing is pulled at exactly a particle and the scene rests at tick 12.

### 4.4 Is there a cure that is a generic law

Not one I can state.
- Strict bands (K17) accept the cell that is one over or one under. Scene 1 still churns under them: two particles over is pushed, and the push still throws the pair at the face.
- Fault 1 needs the push to move no more than the excess. Stage 7 sets a face velocity, and every particle within reach of the face takes it. A law that picks one particle needs the gather of K21.
- Fault 2 needs two particles not to read the same room. That is the same gather on the way in.
- Under both lies the water held inside the heavy row (R61's afloat). K7 lets it out only when its own cell is over a cell, which is the state the push is already answering.

A solver in which each face passes at most what the state calls for is a different design of stages 7, 13b and 14, not a law added to these. **The search ends here.**

## 5. The family, once

Under H1+K7+K9+K15+K17, the set the traces pointed to: K15 for the threshold stroke, K17 for the exchange at exactly a particle, K7+K9 for sorting, K13 dropped, no K8.

| set | at rest | every criterion | fills at rest, passing | A scenes at rest | generated at rest, passing | two-liquid unsorted | over a cell and a particle | rest ticks min, median, max |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| H1+K7+K9+K15+K17 | 30 | 12 | 11, 2 | 4 | 15, 8 | 25 of 47 | 16 | 12, 123, 279 |
| step 2: H1 | 32 | 12 | 11, 2 | 2 | 19, 8 | 31 | 16 | 12, 65, 287 |
| step 2: H1+K7+K8+K9 | 24 | 18 | 11, 8 | 3 | 10, 8 | 28 | 21 | 12, 65, 244 |

- It does not pass. Six-cell pours: 0 of 12 at rest. Three-cell pours: 4 of 12, 3 of them unsorted. A1 does not rest.
- It rests later than H1 (median 123 against 65) and the lone tracer clears at 471 against 137: the creep of 2.2.
- The unit suite under it passes 489 of 526 (H1: 509). Among the 37 are `twin_pool_rests`, `twin_splash_rests`, `twin_mercury_sinks`, `twin_lone_tracer_pool_rests`, `scenario_3_sealed_pool_repeats` and `divergence_closes_interior_hole`. I did not check which are pins and which are properties.

So I do not argue for it.

**The family's table for H1+K7+K9+K15+K17:**

| scene | rest tick | sorting (unsorted columns, mixed rows, heavy top spread) or top row | largest fill, cells over | top layer | fails |
| --- | --- | --- | --- | --- | --- |
| fill:6/16 | 70 | FLUID 2 of 7 | 0.938, 0 | row 9: 2.81 cells of 7 | top row FLUID 2 of 7 |
| fill:7/16 | 55 | FLUID 2 of 7 | 1.021, 0 | row 9: 3.31 cells of 7 | top row FLUID 2 of 7 |
| fill:8/16 | 86 | FLUID 7 of 7 | 0.917, 0 | row 9: 4.06 cells of 7 | none |
| fill:9/16 | 81 | FLUID 0 of 11 | 0.938, 0 | row 8: 0.00 cells of 11 | top row FLUID 0 of 11 |
| fill:10/16 | 91 | FLUID 7 of 7 | 0.885, 0 | row 9: 5.31 cells of 7 | none |
| fill:11/16 | 72 | FLUID 0 of 11 | 1.031, 0 | row 8: 0.25 cells of 11 | top row FLUID 0 of 11 |
| fill:12/16 | 50 | FLUID 0 of 11 | 1.121, 0 | row 8: 0.00 cells of 11 | top row FLUID 0 of 11 |
| fill:13/16 | 35 | FLUID 0 of 11 | 1.074, 0 | row 8: 0.12 cells of 11 | top row FLUID 0 of 11 |
| fill:14/16 | 59 | FLUID 0 of 11 | 1.088, 0 | row 8: 0.06 cells of 11 | top row FLUID 0 of 11 |
| fill:15/16 | 63 | FLUID 0 of 11 | 1.075, 0 | row 8: 0.31 cells of 11 | top row FLUID 0 of 11 |
| fill:16/16 | 32 | FLUID 0 of 11 | 1.036, 0 | row 8: 0.12 cells of 11 | top row FLUID 0 of 11 |
| a1 | none in 300 | 2, 2, 1 | 1.250, 2 | row 8: 4.56 cells of 11 | not at rest (80 moving, max 34055); unsorted in 2 columns; 2 mixed rows in a column; 2 cells above a cell and a particle (largest 1.25) |
| a3:0 | none in 300 | 1, 1, 1 | 1.250, 1 | row 7: 0.12 cells of 11 | not at rest (98 moving, max 52401); unsorted in 1 columns; 1 cells above a cell and a particle (largest 1.25) |
| a3:1 | none in 300 | 0, 1, 1 | 1.250, 1 | row 8: 5.06 cells of 11 | not at rest (88 moving, max 48385); 1 cells above a cell and a particle (largest 1.25) |
| a3:2 | none in 300 | 0, 1, 1 | 1.250, 1 | row 8: 4.94 cells of 11 | not at rest (79 moving, max 31710); 1 cells above a cell and a particle (largest 1.25) |
| a3:3 | 158 | 1, 1, 1 | 1.125, 0 | row 8: 7.88 cells of 11 | unsorted in 1 columns |
| a3:4 | 121 | 1, 1, 1 | 1.125, 0 | row 7: 0.25 cells of 11 | unsorted in 1 columns |
| a3:5 | none in 300 | 1, 2, 1 | 1.125, 0 | row 8: 2.00 cells of 11 | not at rest (81 moving, max 11479); unsorted in 1 columns; 2 mixed rows in a column |
| a5 | none in 300 | 1, 1, 1 | 1.417, 1 | row 7: 7.44 cells of 11 | not at rest (75 moving, max 29038); unsorted in 1 columns; 1 cells above a cell and a particle (largest 1.42) |
| a6 | none in 400 | 1, 2, 1 | 1.208, 1 | row 8: 5.19 cells of 11 | not at rest (95 moving, max 25263); unsorted in 1 columns; 2 mixed rows in a column; 1 cells above a cell and a particle (largest 1.21) |
| a7 | 12 | 0, 0, 0 | 1.000, 0 | row 8: 11.00 cells of 11 | none |
| a8 | 168 | 0, 1, 0 | 1.125, 0 | row 7: 0.12 cells of 11 | none |
| gen:1:3:8:2 | 264 | 1, 1, 1 | 1.125, 0 | row 8: 2.88 cells of 11 | unsorted in 1 columns |
| gen:1:3:8:4 | 152 | 1, 2, 1 | 1.125, 0 | row 8: 2.50 cells of 11 | unsorted in 1 columns; 2 mixed rows in a column |
| gen:1:3:11:2 | none in 300 | 0, 1, 1 | 1.125, 0 | row 8: 3.19 cells of 11 | not at rest (28 moving, max 10471) |
| gen:1:3:11:4 | none in 300 | 1, 1, 2 | 1.125, 0 | row 7: 0.12 cells of 11 | not at rest (45 moving, max 13460); unsorted in 1 columns; heavy top spread 2 |
| gen:1:3:13:2 | none in 300 | 0, 1, 1 | 1.125, 0 | row 8: 2.75 cells of 11 | not at rest (2 moving, max 907) |
| gen:1:3:13:4 | 279 | 0, 1, 1 | 1.125, 0 | row 8: 2.81 cells of 11 | none |
| gen:1:6:8:2 | none in 300 | 2, 2, 1 | 1.125, 0 | row 7: 0.12 cells of 11 | not at rest (103 moving, max 26080); unsorted in 2 columns; 2 mixed rows in a column |
| gen:1:6:8:4 | none in 300 | 2, 2, 1 | 1.125, 0 | row 8: 6.44 cells of 11 | not at rest (112 moving, max 66032); unsorted in 2 columns; 2 mixed rows in a column |
| gen:1:6:11:2 | none in 300 | 0, 1, 1 | 1.125, 0 | row 8: 6.44 cells of 11 | not at rest (81 moving, max 37314) |
| gen:1:6:11:4 | none in 300 | 1, 2, 1 | 1.250, 2 | row 7: 0.00 cells of 11 | not at rest (85 moving, max 35385); unsorted in 1 columns; 2 mixed rows in a column; 2 cells above a cell and a particle (largest 1.25) |
| gen:1:6:13:2 | none in 300 | 0, 1, 1 | 1.125, 0 | row 7: 0.12 cells of 11 | not at rest (86 moving, max 21100) |
| gen:1:6:13:4 | none in 300 | 2, 2, 1 | 1.271, 3 | row 7: 0.12 cells of 11 | not at rest (106 moving, max 26550); unsorted in 2 columns; 2 mixed rows in a column; 3 cells above a cell and a particle (largest 1.27) |
| gen:1:11:8:2 | 121 | 1, 1, 1 | 1.125, 0 | row 7: 0.25 cells of 11 | unsorted in 1 columns |
| gen:1:11:8:4 | 158 | 1, 1, 1 | 1.125, 0 | row 7: 0.25 cells of 11 | unsorted in 1 columns |
| gen:1:11:11:2 | none in 300 | 0, 1, 1 | 1.208, 1 | row 7: 0.50 cells of 11 | not at rest (42 moving, max 5787); 1 cells above a cell and a particle (largest 1.21) |
| gen:1:11:11:4 | 146 | 0, 1, 1 | 1.125, 0 | row 7: 0.12 cells of 11 | none |
| gen:1:11:13:2 | 231 | 0, 1, 1 | 1.125, 0 | row 7: 0.38 cells of 11 | none |
| gen:1:11:13:4 | 179 | 0, 1, 1 | 1.125, 0 | row 7: 0.25 cells of 11 | none |
| gen:2:3:8:2 | 239 | 1, 1, 1 | 1.125, 0 | row 7: 2.62 cells of 11 | unsorted in 1 columns |
| gen:2:3:8:4 | none in 300 | 0, 1, 2 | 1.250, 1 | row 6: 0.38 cells of 12 | not at rest (117 moving, max 16518); heavy top spread 2; 1 cells above a cell and a particle (largest 1.25) |
| gen:2:3:11:2 | none in 300 | 0, 1, 1 | 1.125, 0 | row 7: 3.00 cells of 11 | not at rest (30 moving, max 7786) |
| gen:2:3:11:4 | none in 300 | 0, 1, 1 | 1.250, 4 | row 6: 0.06 cells of 12 | not at rest (170 moving, max 43180); 4 cells above a cell and a particle (largest 1.25) |
| gen:2:3:13:2 | none in 300 | 0, 1, 1 | 1.250, 1 | row 7: 2.81 cells of 11 | not at rest (88 moving, max 42308); 1 cells above a cell and a particle (largest 1.25) |
| gen:2:3:13:4 | none in 300 | 1, 2, 1 | 1.250, 1 | row 6: 0.12 cells of 12 | not at rest (157 moving, max 43520); unsorted in 1 columns; 2 mixed rows in a column; 1 cells above a cell and a particle (largest 1.25) |
| gen:2:6:8:2 | none in 300 | 4, 2, 1 | 1.250, 3 | row 6: 0.38 cells of 12 | not at rest (190 moving, max 53458); unsorted in 4 columns; 2 mixed rows in a column; 3 cells above a cell and a particle (largest 1.25) |
| gen:2:6:8:4 | none in 300 | 2, 2, 1 | 1.125, 0 | row 6: 0.12 cells of 12 | not at rest (174 moving, max 58111); unsorted in 2 columns; 2 mixed rows in a column |
| gen:2:6:11:2 | none in 300 | 1, 1, 1 | 1.125, 0 | row 7: 5.88 cells of 11 | not at rest (197 moving, max 25199); unsorted in 1 columns |
| gen:2:6:11:4 | none in 300 | 0, 1, 1 | 1.125, 0 | row 6: 0.19 cells of 12 | not at rest (189 moving, max 50197) |
| gen:2:6:13:2 | none in 300 | 1, 2, 1 | 1.333, 3 | row 6: 0.12 cells of 12 | not at rest (203 moving, max 39773); unsorted in 1 columns; 2 mixed rows in a column; 3 cells above a cell and a particle (largest 1.33) |
| gen:2:6:13:4 | none in 300 | 1, 2, 1 | 1.271, 2 | row 7: 5.50 cells of 11 | not at rest (195 moving, max 27850); unsorted in 1 columns; 2 mixed rows in a column; 2 cells above a cell and a particle (largest 1.27) |
| gen:2:11:8:2 | 74 | 1, 2, 1 | 1.125, 0 | row 7: 10.69 cells of 11 | unsorted in 1 columns; 2 mixed rows in a column |
| gen:2:11:8:4 | 126 | 1, 2, 1 | 1.125, 0 | row 6: 0.25 cells of 12 | unsorted in 1 columns; 2 mixed rows in a column |
| gen:2:11:11:2 | 146 | 0, 1, 1 | 1.125, 0 | row 6: 0.25 cells of 12 | none |
| gen:2:11:11:4 | 184 | 0, 1, 1 | 1.125, 0 | row 6: 0.44 cells of 12 | none |
| gen:2:11:13:2 | 128 | 0, 1, 1 | 1.125, 0 | row 7: 10.56 cells of 11 | none |
| gen:2:11:13:4 | 155 | 0, 1, 1 | 1.125, 0 | row 6: 0.19 cells of 12 | none |

## 6. For the build

### 6.1 What scenario 2 can assert under H1 alone

Ten two-liquid scenes rest sorted (no lighter particle under a heavier, one mixed row at most, the heavy top within a row, no cell above a cell and a particle):

| scene | rest tick |
| --- | --- |
| A7 | 12 |
| A8 | 81 |
| a full row poured beside the well, mercury one row: nozzle 11 at 1/4; nozzle 13 at 1/2 and 1/4 | 287; 100, 80 |
| a full row poured beside the well, mercury two rows: nozzle 11 at 1/2 and 1/4; nozzle 13 at 1/2 and 1/4 | 88, 100; 66, 120 |
| three cells poured from the ledge at 1/2, mercury one row | 104 |

- Seven of the eight full-row pours beside the well. The eighth (mercury one row, nozzle 11, 1/2 a tick) did not rest within 300 ticks.
- All but A7 end with one mixed row and the heavy top spread over two rows; none is unsorted.
- Eleven more two-liquid scenes rest under H1 unsorted. A1 does not rest.

### 6.2 The three `tick_` tests under H1

| test | does the property hold | what the run shows |
| --- | --- | --- |
| `tick_light_pile_under_water_rises` | **no** | The pile is lifted whole at tick 0 as pinned, then one remove and a second request follow. It ends at rest and conserved (no hash change over 100 ticks, no failed identity), but 3 eighths of the ash are powder again and 5 eighths liquid-owned, where all of it was pinned liquid-owned, and the lowest ash particle (y 422_961) lies under the highest water particle (y 395_742). |
| `tick_light_bed_under_pool_comes_to_rest` | **in part** | Lift, conservation and the end state hold: the three piles are lifted whole at tick 0, the ash totals are as pinned, thirteen floor cells are full of water with no ash, no identity fails. The rest by tick 82 does not: the hash changes in 85 of the next 100 ticks. Whether it rests later I did not run. |
| `tick_rest_and_lift_meet_in_one_apply` | **yes** | Tick 1's batch holds the pinned request and the pinned remove, the energies and the totals are as pinned, no identity fails. One more request and remove of an eighth follow at tick 3, so the pins after tick 1 move. |

## 7. What I am unsure of

1. Trace 3's cycle is traced in one column under each of two sets. The step 2 pours were not traced again; I take their churn to be this cycle because the build-down reaches it with nothing else in the scene.
2. Scene 2's cycle is read from its first 30 substeps only.
3. The level measure takes the highest row holding half a cell as the layer. Droplets above it are counted apart and do not enter the spread.
4. K15, K19, K20 and K21 are sketches in the twin. K21's argument (the sum of squares) covers its own moves, not its meeting with stage 13.
5. Why H1+K17 unrests `a1w` (74 moving at 3_096) was not traced.
6. Suite time was not measured.

## 8. Files

- This report: `tests/perf/liquids/poured_pools/step-3-traces.md`
- Log (every figure above, the family's lines, the laws' code as a diff against `d3df064`): `task-16b-traces-probe.log` in the plan's workspace, deleted after the final review
- The switches and the probes: `tests/perf/liquids/poured_pools/laws-and-probes.diff`. Probes of this step in `tests/probes/`: `d1.gd` (the stroke in a row), `d2.gd` (the lone tracer), `d3.gd` (one column substep by substep). Scenes of this step in `scenes.gd`: `lay:<eighths>`, `pw:<nozzle>:<cells>`, `t3:<1 to 3>`, `a1w`. Switches of this step in `src/liquids/liq_knobs.gd`: K19, K20, K21.
