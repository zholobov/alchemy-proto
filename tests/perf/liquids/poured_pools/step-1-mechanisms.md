# Task 16b, step 1: why a poured pool does not come to rest

Investigation only. Nothing in the repository's tracked files was changed and nothing committed. All runs were in a scratch copy of `d3df064` and copies of it; the raw output was `task-16b-probe.log` in the plan's workspace, deleted after the final review, and the switches and the probes' sources of all three steps are `laws-and-probes.diff` in this folder.

Status: the mechanisms of S1 and S2 are traced, and candidates that rest both are found. The acceptance scene A1 rests under none of them: a third mechanism runs there, traced in outline only, with no local change found. Details in section 5; what I am unsure of in section 9.

## 1. Solver or tick: the solver

The state of each scene at the hash point of tick 150 was run in the twin alone, with that tick's obstacle mask and no cell world, no bridge and no boundary (and, as a second run, with the solver's own apply every 12 substeps, so that the merge and the split run). Then the pipeline was run on for 150 ticks and what its boundary did to the solver was counted (probe `b1`).

| scene | the twin alone | with the solver's own apply | the pipeline, ticks 150 to 299 |
| --- | --- | --- | --- |
| S1, the fill at 11/16 | no clear verdict held in 3600 substeps; no state recurs | the same; the merge and split reshaped nothing | the apply woke the solver 0 times; 0 removes, 0 requests, 0 mask changes, 78 `SET_ENERGY`; no whole tick skipped |
| S2, A8 | none in 2400 substeps (33 particles moving at the end) | none (4 reshapes) | woke it 8 times, never from a clear verdict; 4 gas requests, 0 removes, 0 mask changes |
| A1 | none in 2400 (109 moving) | none (9 reshapes) | woke it 13 times, never from a clear verdict; 4 gas requests |

No boundary action keeps these pools awake: they never reach a clear verdict to be woken from. The cause is in the substep's laws.

## 2. S1, one liquid: the correction hunts on a cell its particles cannot fill exactly

Stage 13b stores nothing in S1 (0 velocity stores by buoyancy in every window). Every store is stage 13's and stage 14's (probe `b2`, an instrumented substep that snapshots the particle buffer around stages 13, 13b, 14 and 15, the pressure around stage 8, and the faces, fills and types against the substep before).

The pump, written as design 6.4 writes the one it found. The pool has one interior cell, the well (8, 10) under the floor row. The pour's particles are fragments, not particles of `SPAWN_AMOUNT_Q`: at 11/16 of a cell a tick each substep spawns 720_896 / 12 = 60_074 or 60_075, and the boundary's merge joins pairs into 120_149 (under R78's ceiling of 131_072). Seventeen of them leave the well at 1_021_268, 27_308 under a cell; one more puts it at 1_081_342 or 1_141_417, 32_766 or 92_841 over.

- Under, stage 7 adds (27_308 × 32_768) >> 20 = 853 to the well's divergence (the pull of R26) and the solve draws the particle at its top face in, at about 1040 quanta a tick.
- Over, stage 7 takes 1023 or 2901 (the push) and the solve throws that particle out, at about 1860.
- Each is above `REST_SPEED_Q` = 655, so the rest rule zeroes neither.

In 1200 substeps from tick 150: 226 crossings out of the well and 225 into it, every one stored by stage 13; the well pushed for 492 substeps and pulled for 708; the flag set in all 1200. Where a 120_149 particle sits at the face the stroke has a period of 4 substeps (in at substeps 303, 307, 311, 315, out one substep later each time); where a 60_075 one is deep in the cell one stroke takes about 140. No state recurs exactly within 3600 substeps, because each stroke heaves the column above the well: 28 round trips (8, 9) to (8, 8) and 32 (7, 9) to (7, 8), up by stage 13 and down by stage 14's gravity.

The band that would let it rest. A correction c moves a particle that is at rest only when c times its bilinear weight to the open face reaches 655, so nothing moves while |excess| × 32_768 >> 20 < 655: |excess| < 20_960 quanta, 2 percent of a cell. A whole number n of particles of amount a rests an interior cell only when |n a - FRAC_ONE| < 20_960. That one inequality accounts for Task 16's table:

| rate | particle a | the well's nearest fills | rests |
| --- | --- | --- | --- |
| 1/2 | 43_690.7 | 24 a = 1_048_576, exact | at tick 25 |
| 9/16 | 49_152 | 21 a = -16_384 | yes, late (56): inside the band, one particle coasting down to 655 |
| 5/8 | 54_613.3 | 19 a = -10_923 | yes, late (56), the same |
| 11/16 | 60_074.7 | 17 a = -27_308, 18 a = +32_766 | never: both outside the band |
| 3/4, 1 | cut by R74 to unequal ticks, so mixed amounts | by chance | 89; 192 |

The second stroke, seen at the setting of 1 (and at 3/4 under candidate K1). There the well stands 25_459 over (correction -795) for all 600 substeps and nothing leaves it: its particles are out of reach of the top face (795 × weight is under 655 below a weight of 0.82). The flux goes up through the floor row instead and throws a surface particle of (7, 9) into the air cell above, 22 times, by stage 13; it falls back each time by stage 14's gravity. It falls because R25 carries a particle only over a full cell and the cell under it is short of one (907_836 without the particle); it lands, and the flux throws it again. This is the first stroke of R25's pump, kept alive by an interior cell that stays over.

## 3. S2, two liquids: the pull fills a hole in the heavy layer with the light liquid and the buoyant push empties it

A8 from tick 150, 720 substeps. The mercury row has a hole: (10, 9) holds 786_432 of mercury and is 262_144 short, one painted particle; the missing mercury was thrown into the water row by the stream's one tick and rests there, supported over full mercury cells and on the ledge over the wall (the support rule, R22).

- Stage 7 pulls the hole at +8192. The lightest matter with a face on it is the water of (10, 8) above: 974 crossings (10, 8) to (10, 9), every one stored by stage 13.
- With two water particles in it the cell holds exactly a cell and is no longer corrected. The water is now a minority in a mercury cell, and the cell above it, having just given the water, is not full, so the support rule does not hold it: stage 13b pushes it up at 3033 a substep. 552 crossings back by stage 13b, and 419 by stage 13 in the substeps where five particles had entered and the cell stood 393_216 over (pushed at -12_288).
- Period 2 to 4 substeps. The cell was pulled for 361 of the 720 substeps and pushed for 257. A second hole, (6, 9), runs the same stroke: 257 down by stage 13, 155 up by 13b and 104 by 13.

Beside it in the same scene: stage 7 alone between mercury cells ((8, 9) at 1_179_648, 131_072 over, beside (9, 9) at 917_504, 131_072 under: 51 crossings each way, the row's particles being of 131_072 and 262_144: mechanism S1), and the surface stroke on the water row (up by stage 13, down by stage 14: (7, 8) 103, (4, 8) 80, (9, 8) 37).

## 4. One mechanism or several, and the earlier reading

Three.

- M1 (S1, and inside S2): stage 7's two-sided correction with particles that cannot fill a cell to within the rest rule's band. No buoyancy.
- M2 (S2): stage 7's pull with stage 13b's push at a hole in a heavy layer under a light one.
- M3 (A1, section 5): a heavy layer under a thin light layer vents upward and the vented particle falls back.

My earlier reading (the support and afloat clauses with stage 7's pull have no fixed point) was the hypothesis for M2. The instrument attributes every crossing to the stage that last stored the particle's velocity, so it could have shown the up-stroke to be stage 13's alone, or the hole cell not to alternate. It did not: 552 of the 971 up-crossings are stage 13b's and the cell alternates pulled and not corrected. The direct test: with the buoyant push withheld from a light particle that sits in a cell that is not over a cell, under a cell whose medium is not heavier (candidate K5), and stage 7 untouched, A8 rests at tick 76 with no gas request, and the same 720 substeps from tick 150 show no crossing and no corrected cell. The hypothesis survived. It is not the whole of S2, and it says nothing about S1.

## 5. Candidates

Each is one sentence, a law on fills, amounts and densities with no new constant. Built as switches in the mirror (`src/liquids/liq_knobs.gd`; the patch is in the log).

- K1, stage 7: an under-full cell below the surface is drawn closed only when a particle fits into the hole, its deficit at least `SPAWN_AMOUNT_Q`.
- K4, `carried_below` and the support rule: a cell carries a particle that does not fit into it, fill + amount above a cell (today: a cell that is full).
- K5, stage 13b: a rising particle that is not gas, in a cell holding at most a cell, is afloat under any cell whose medium is not heavier than it (today: under an AIR cell, or under a full cell of such a medium).
- K3, the spawn stage: a request enters as particles of at most the spawn amount (today: of at most a cell). Tried only in combination; not needed for S1 or S2.
- K2, K5 without "in a cell holding at most a cell": rejected. It keeps the light liquid inside an over-full heavy cell; A7, which rests at tick 20 today, traps half a cell of gas at tick 13 and never rests.

The scenes: the tick from which every tick's substeps are skipped to the end of the run, or "no" with the particles still moving at the end. Runs of 200 to 400 ticks (probe `b3`; a rested scene is watched for 30 ticks more).

| scene | laws in force | K1 | K1+K4 | K5 | K1+K5 | K1+K4+K5 | K1+K3+K4+K5 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| fill 9/16 | 56 | 30 | 185 (a) | as in force | 30 | 185 (a) | 185 (a) |
| fill 5/8 | 56 | 41 | 26 | as in force | 41 | 26 | 26 |
| fill 11/16 | no (4) | 24 | 105 | as in force | 24 | 105 | 105 |
| fill 3/4 | 89 (a) | no (38) | 32 | as in force | no (38) | 32 | 32 |
| fill 1 | 192 (a) | 57 | 43 | as in force | 57 | 43 | 43 |
| A1 | no (97) | no (89) | 84 (b) | no (86) | no (96) | no (71) | no (100) |
| A3, nozzle at (8, 6) | no (90) | no (100) | no (87) | no (100) | no (106) | no (98) | no (99) |
| A3, 1/8 a tick | no (91) | no (101) | no (89) | no (106) | no (96) | no (97) | no (85) |
| A3, 1/8 from (8, 7), no aim | no (94) | no (84) | no (101) | no (96) | no (91) | no (95) | no (98) |
| A3, 8 cells of water | no (91) | no (113) | no (12) | no (141) | no (12) | no (6) | no (0) (c) |
| A3, 11 cells of water | no (124) | no (99) | no (5) | no (92) | no (98) | 66 | no (11) |
| A3, half the mercury | no (20) | 289 | no (49) | no (63) | 206 | 196 | no (1) |
| A5 | no (101) | no (204) | no (199) | no (221) | no (173) | no (208) | 266 |
| A6 | no (121) | no (107) | no (113) | no (110) | no (108) | no (97) | no (97) |
| A8 (S2) | no (37) | 120 | no (16) | 76 | 76 | no (20) | 59 |
| A7 (control) | 20 | 20 | 20 | 20 | 20 | 20 | 12 |
| fill 1/2 (control) | 25 | 26 | 27 | as in force | 26 | 27 | 27 |

(a) At rest with one cell over the rest rule's band: the well stands over a cell (32_768, 3.1 percent, at 9/16 under K4) and its push reaches no particle. The laws in force rest the fills at 3/4 and at 1 the same way. (b) At rest, not layered: water under mercury in 4 columns. (c) No particle moving at tick 300, a whole skipped tick not yet seen.

What the table says.

- S1 is M1 and K1 removes it: 11/16 rests at tick 24 where it never did, 9/16 and 5/8 sooner (30 and 41 for 56), the setting of 1 at 57 for 192. K1 alone loses the fill at 3/4 (the second stroke of section 2: the well one particle over, the surface thrown and falling back for 480 substeps with nothing leaving the well); K4 seats the thrown particle and all five fills rest.
- S2 is M2 and K5 removes it, alone: A8 at 76. K1 alone also rests A8 (120).
- No set rests the poured two-liquid scenes with a thin water layer (A1, the first three of A3, A6). Those with a full water row come close under several sets and rest under some. The outcome flips with the set in no order I can explain (K4 with K5 loses A8 within 300 ticks; K1+K4 rests A1 unsorted): these scenes are sensitive, and a rest there is not robust.

A1 under the candidates (M3). From tick 200 under K1+K5, 600 substeps: every cell of the mercury row is pushed for 155 to 315 substeps and pulled for 58 to 184. Mercury leaves the row upward by stage 13 ((7, 9) to (7, 8) 189 times, (5, 9) 147, (6, 9) 132, (9, 9) 131, (11, 9) 124, (10, 9) 113, (8, 9) 105) and comes straight back, by stage 14's gravity where the water cell above is a film under half a cell (104, 84, 78, 51, 50, 32) and by stage 13 and 13b where it is FLUID. Sideways the row passes almost nothing ((7, 9) to (6, 9) 11, back 17), and it stays unlevel: at the end (6, 9) holds 524_287 beside (7, 9) at 1_310_720. My reading, not instrumented further: the correction's flux leaves by the lightest face, and the face up into the water has the mean inverse density (4854 + 65_536) / 2 = 35_195 against 4854 between two mercury cells, 7 to 1; what is vented has no sideways velocity and returns to the column it left. Under K1+K4+K5 the picture is the same (each mercury cell pushed 90 to 232 substeps and pulled 52 to 181).

## 6. The existing tests under the candidates

The whole unit suite in copies of the mirror, without `-d`, no script error in any run.

| set | pass / fail | tests that fail |
| --- | --- | --- |
| K5 | 521 / 5 | `buoyancy_quantum`, `buoyancy_afloat_at_surface`, `mass_supported_loads_medium`, `mass_afloat_loads_medium` (law tests whose hand figures state the clause K5 changes: "under a FLUID cell that is not full -3033"); `tick_light_bed_under_pool_comes_to_rest` (pin) |
| K1 | 516 / 10 | `twin_pour_rests`, `scenario_1_spigot_fill_rests`, `scenario_5_stream_washes_sand`, `tick_light_bed_under_pool_comes_to_rest`, `liquids_golden_hash`, `golden_scene_shape`, `liquids_determinism_twice`, `liquids_skip_on_off`, `liquids_save_load_mid_run`, `inputs_spigot_held_on_in_the_cauldron` (all pins) |
| K1+K5 | 512 / 14 | the union of the two |
| K1+K4+K5 | 512 / 14 | the same 14 |

Each failing rest or layering test keeps its property; only pins move:

| test | property | laws in force | K1 | K5 | K1+K5 | K1+K4+K5 |
| --- | --- | --- | --- | --- | --- | --- |
| `twin_pour_rests` | rests | substep 198 | 139 | 198 | 139 | 139 |
| `scenario_1_spigot_fill_rests` | still, flat, within 40 ticks | tick 24 | 25 | 24 | 25 | 26 |
| `tick_light_bed_under_pool_comes_to_rest` (3 piles) | comes to rest | last change tick 81 | 112 | 86 | 109 | 122 |
| the bed of 1 pile (same scene builder) | comes to rest | 67 | 53 | 64 | 60 | 84 |
| `scenario_5_stream_washes_sand` | sand conserved, all powder at the end, books | holds | holds, other requests | unchanged | holds | holds |
| `liquids_skip_on_off`, `liquids_save_load_mid_run` | the equalities | hold | hold | unchanged | hold | hold |

Every other test that asserts a rest or a layering passes unchanged under all four sets: `twin_pool_rests`, `twin_layered_pool_rests`, `twin_thin_light_layer_rests`, `twin_splash_rests`, `twin_lone_tracer_pool_rests` (its hole is exactly one particle, so K1 still closes it), `twin_bubble_rises`, `twin_mercury_sinks`, `tick_light_pile_beside_liquid_stays_dry`, `tick_light_pile_under_water_rises`, `tick_ash_onto_pool_lies_as_powder`, `tick_rest_and_lift_meet_in_one_apply`, `handoff_rest_round_trip_books`, `scenario_3_sealed_pool_repeats`, `scenario_4_bubble_to_atmosphere`, `liquids_sleep_vacuity`.

One scene moves without failing its test: the rise scene of `tick_light_pile_under_water_rises` last changes in tick 16 under K5, where it is 30 today (the ash stops in the first cell of its own kind it reaches); the test passes because it watches from its pinned tick on.

One cost that is not a rest: `inputs_spigot_held_on_in_the_cauldron`. Its laws hold (the books at 72 ticks, no particle above a cell, the delivery by the room), but the run changes: under K1 the tap delivers 21_979_614 in 72 ticks (16_247_138 today) and 2_337_676 leaves by the sky from tick 30 (nothing today); under K1+K4 18_868_362 delivered and 110_520 by the sky at tick 29. Without the pull on small deficits the nozzle's cell empties more often.

## 7. What each candidate costs

- K1: an interior cell may rest up to a particle short (an eighth of a cell), so a pool can stand a little looser than today, with more films above its surface (8 for 6 in `twin_pour_rests`); holes of a whole particle are still closed. Ten replay pins. The held-on figures above. Alone it loses the fill at 3/4.
- K4: a particle stays above a cell that is short by less than its own amount. The fill at 9/16 rests late (185 for 30 under K1 alone) with the well 3.1 percent over a cell: by the dispatch's own test (no seating in over-full cells) that case counts against it, though a push that reaches no particle is a fixed point of today's laws too (the fills at 3/4 and 1 rest that way today). With K5 it loses A8 within 300 ticks; I do not know why.
- K5: light liquid that falls into a hole of the heavy layer stays there, so the top heavy row can hold both (rows 8 and 9 in A8, per column the order holds). Four law tests re-derived, one pin.
- K3: 8 particles a painted cell where today there are 4; every pin of a scene with a request above an eighth moves.

## 8. The film under half a cell that does not flow: R25's own consequence, not these pumps

Probe `b4`, the twin alone: n water particles of an eighth laid at rest in the floor cell (5, 9) beside the empty (6, 9).

| n | the cell | what happens |
| --- | --- | --- |
| 3 | AIR (393_216, under half) | the flag is clear at substep 0 and nothing ever moves: all four faces 0, all three particles carried |
| 4 | FLUID (524_288) | flows right (face 1557, then 2346) until the cell holds 3; rests at substep 73 over columns 5 and 6 |
| 6, 8 | FLUID | the same, to columns 5 and 6, and 5 to 7; rests at 132 and 178, each cell under half |

A cell under half a cell is AIR: it has no equation, stage 12 zeroes the faces between AIR cells, and R25 gives its carried particles no gravity. So a heap spreads only while its cells are FLUID and freezes with up to half a cell at its edge. That is the FLUID threshold with R25, stores nothing and involves neither stage 7 nor stage 13b. It is why mercury thrown out of the well stays out.

## 9. Recommendation and what I am unsure of

Recommended, in this order:

1. K5. It is the smallest change, one clause of the support rule; it removes M2 alone; it moves five tests, four of them law tests of that clause.
2. K1 with K4 for the one-liquid fill, if the rest of every fill is wanted: all five rates rest. K1 alone if the held-on run and the fill at 3/4 can wait: it is the direct cure of M1 and moves ten pins either way.
3. Scenario 2 as poured (A1) stays unmet under every set. Either the scenario is asserted on the water laid over the mercury and then disturbed (A8, which rests under K5), or M3 gets its own investigation.

The design's fallback (6.4, liquids never sleep) would drop the skip and the facts that lean on it (the solver asleep in scenarios 1 and 3). It would not make the layers sort: A1 has water under mercury in 1 to 4 columns under every set, and the pumps would go on running in view.

Unsure:

- M3 is traced in outline. The split of the flux by inverse density is my reading of the stage, not a measurement.
- "No" in the table means within the run (200 to 400 ticks).
- Whether K1's threshold, the spawn amount, counts as a threshold on matter is the controller's call. It is the solver's own particle size, but painted liquid stands in particles of a quarter of a cell today, twice it (K3 would end that).
- The two-liquid outcomes flip between sets without an order I can explain, so I would not pin a rest tick on a poured two-liquid scene even where one is found.
- The K4 result at 9/16, and K4 with K5 on A8.
- I did not run the suite under `-d` in the mirror, and did not try the 96x72 size.
