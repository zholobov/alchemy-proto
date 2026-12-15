# Controller's diagnosis notes (ruling R205), 2026-12-13

Scratch tree: /private/tmp/claude-501/s/920716249564/scratchpad/diagc/tree (a copy of the working tree; variants behind the env var DIAG_VARIANT, read by LiqNormalise.diag_variant(); 0 = the laws as built). Diffs: h7_variants.diff (variants 1 and 2), slack_variant3.diff (variant 3).

## H7, the eruption (`eruption:mercury`, 17 particles at the cap under R24 on)

- Not new: the liquids record (tests/perf/liquids/REPORT.md, "The eruption of the scaled laid layer", and item 44 of its list) has the cause with counterfactuals, before the settling redesign: a FLUID cell in which a gas's amount ties or passes each liquid's names the gas its dominant substance (R23's ranking, the lower id on a tie; air is the lowest id); the liquid the cell below carries then weighs as the gas (R24's medium density for what `carried_below` holds): rho 1258, inv_rho 54 625 975; stages 8 and 9 weigh a face by the mean of the two cells' inv_rho, and the solve throws the liquid around the cell. Either counterfactual removes it.
- Reproduced on the scratch tree, variant 0: eruption:water fastest 264 721, capped 0; eruption:mercury capped 17, fastest 655 360 (h7_eruption_v0.log), equal to arm M1.
- Variant 1 (stage 3b alone: a liquid or sediment particle does not weigh as a medium that is a gas): capped 0 and fastest 0 in both rows; rho 524 916 and 7 078 516; the cell's dominant still air, so the bubble takes no push and does not move in that substep (h7_eruption_v1.log).
- Variant 2 (stage 3: the ranking leaves gas out of a cell that holds liquid or sediment): capped 0; fastest 3272 and 3275, the bubble's own buoyant term and nothing else; dominant water (4) and mercury (8); rho as variant 1 (h7_eruption_v2.log).
- Side effects, both variants: `motion` (the bubble and the wash), `trap` and `heap` end hash for hash as arm M1; K7 unchanged (h7_motion_v*.log, h7_trap_v*.log, h7_heap_v*.log). The game set under both: h7_game_v1.log, h7_game_v2.log (running).
- Standing: cause proven (the liquids record's counterfactuals and these two); both remedies stop the eruption in its reproduction.

## K1 slack (the still column never sleeps)

- Trace (slack_trace_t40.log, after 40 ticks): ten particles of 2645 keep a downward speed of 776 to 1350 q in rows 8 to 10, every other particle 0. After the projection every v face of the column reads +67 to +205 q (rows 8 to 13 printed): the solve leaves that much of gravity standing. The pressure is the same before and after the forty sweeps (a fixed point of the stopping rule P_SETTLE_Q = 1: a write within one quantum is not kept), its row step about 3178 to 3250 against the 3276 of gravity.
- The liquids design knew the slack (the comment of REST_SPEED_Q in liquid_constants.gd: one quantum a cell accumulated over the column, 26 q at eleven rows, "about 170 per face for a 72-row cauldron") and sized the rest speed (655) to zero it for a particle at rest. What it did not cover: a particle already above the rest speed is not zeroed, takes the slack's push in every substep through the FLIP share of the blend (19/20 of the field's change) and loses a twentieth of its speed over the field's to the PIC share, so it is held near 20 times the slack, 800 to 1350 q here, above the rest speed. Two stable states of one particle in one pool: 0, and creeping.
- Proof (slack_x1_zero_at_40.log): the scene run as the probe runs it, every velocity set to 0 at the end of tick 40: 8 substeps run in tick 41, then every substep skipped to tick 70 (asleep from tick 42). Nothing in the pool's layout forces the motion.
- It needs a deep column: at a slack under about 33 q a substep (some fourteen rows) the held speed is under 655 and the rest rule ends it; the 16x12 scenes are under that, the sandbox vessel and the 32-row and 72-row columns are over it. (Arithmetic from the trace, not yet measured by depth.)
- Variant 3 (stage 13: a change of the sampled field under REST_SPEED_Q in both axes is taken as no change, so a moving particle is treated as a resting one already is): slack has no velocity from tick 12 and is asleep from tick 18 (slack_v3.log); the target is 60.
- Variant 3's side effects: sets heap, motion, eruption, trap, slack, outside, pours, family under it: v3_<set>.log (running).

## H4 in `odd:sealed` (the controller's scene, R195: 25.5 cells of water in a sealed 6 by 4 box)

- sealed_p.log: the box is all FLUID with no free surface, so the solve's pressure has no zero of its own; started from 0 it stands symmetric about 0: -4911, -1636, +1636, +4911 by row. S6's compression term weighs an excess by `256 * max(0, p)`: 0 in the two upper rows, 418 816 and 1 257 216 in the two lower. The excess (1.5 cells = twelve particles of an eighth) stands in the twelve cells of weight 0, level across them to the dead band (1 174 788 to 1 184 045 q), and the two lower rows hold a cell (1 048 576 to 1 049 534 q). At rest from tick 3, H1 and H3 hold.
- H4 reads 5 cells over "a cell and a particle" by 3 000 to 4 400 q: twelve particles over twelve cells is a particle each, and the dead band's unevenness puts five of them past it.
- Standing: proven (the fills follow the weight's sign row for row). The code does what S6 says ("an excess passes toward the cell at the lower pressure"). The spec's risk 8 asks "evenly over", which S6 cannot give wherever the pressure differs between rows; and H4 cannot be met in a closed region for an excess of more than a particle a cell under any law. So this is the scene's verdict (R195) and risk 8's wording against the law, not a fault of the stage.
- Proposal: re-word the verdict of `odd:sealed` (at rest, H1, H3, the over level to the dead band within the rows that hold it) and say in H4 that a closed region laid with more than its room is not read by it. No law changes.

## H7 again: the game set under the two remedies

- h7_game_v1.log, h7_game_v2.log: all six game scenes end hash for hash as arm M1 (fill, fill_10, laid_scaled, poured, calm, level), gas 0 in each; H8 reads as under M1. Neither remedy moves any scene but the eruption's reproduction among eruption, motion, trap, heap and game.
- The controller's pick: variant 2 (the ranking leaves gas out of a cell that holds liquid or sediment). With it the bubble takes its own buoyant term in the eruption's substep (3272 and 3275), as a bubble in a liquid should; with variant 1 the cell's medium is still air and the bubble takes none. On the device it is two banks of the per-substance sum (condensed, gas) in stage 2 and the choice of bank in stage 3; `liq_p2g.glsl` is in Task 16's list already.

## The sixteen width boxes (R194), none asleep at their end

- width16_water_row3.log: the row above the floor row, laid as "half a cell a column", levels to 480 to 590 of 1024 a cell around the type threshold (FLUID from half a cell, 512 of 1024): its cells change type about 800 times in 20 ticks (3.4 a substep), 118 to 154 of 192 particles keep a velocity up to 7 500 q, never asleep in 200 ticks. This is the design's risk 4 (the half-cell FLUID threshold), which it names and does not cure.
- The band is a razor's edge. The same 16-wide water box with other amounts on that row (width_scene_knobs.diff; width16_water_cells*.log), per column in 1024ths and the first tick asleep: 256: 9; 384: 21; 448: 14; 480: 19; 496: 19; 504: 26; 512: never; 520: 22; 528: 19; 544: 16; 576: 17; 640: 22; 768: 23. One eighth of a cell more or less in the whole box (a 128th a column) and it sleeps.
- Standing: proven for the 16-wide water box. The sixteen boxes sit on the threshold by R194's layout and so measured risk 4, not the diffusion tail of risk 2 they were made for. Re-laid at three eighths a column (running): width_relaid_*.log.

## The trap's check does not tell C11 from its absence (R196's expectation unmet)

- From the builder's mutant (tests/perf/liquids/settling/logs/m1/trap_without_c11.*): with and without C11 escaped 0, gas conserved, H1 to H5 PASS; the fullest cell is 1 048 576 q with C11 and 1 572 864 q without. H4's trap clause reads "no cell over a cell and a particle of gas", and the request's particles are 786 432 q each, so a cell and a particle is 1 835 008 q and the bunched cell passes.
- Standing: read from the logs, no run of mine. A defect of the scene's check (the controller's, R193 and R196), not of the stage. The unit scene `settle_trapped_gas_spreads` holds the difference.
- Proposal: the trap's verdict reads the fullest corridor cell against a cell (at most FRAC_ONE at rest), which the mutant fails and the law meets exactly.

## The two ash tests of tests/unit/test_cell_tick.gd

- `tick_light_bed_under_pool_comes_to_rest` (the builder's trace bed_scene_m1.log, not rerun here): the bed lifts, all the ash ends afloat in row 8, the scene rests at about tick 21 to 40 (the pin is 112) with no gas request (nine were pinned); the one clause that fails is "every floor cell holds exactly a cell of water": 7 of 13 hold 1 047 598 to 1 048 538 q, inside the share's dead band of 1024 q under a cell (S11, S16: the stage fills a cell until the next share is under the band). A figure of the new law, to be re-taken by replay with the clause re-worded; the float is intact.
- `tick_light_pile_under_water_rises`: ash_rise_v0.log (the laws as built) and the builder's rise_scene_m1.log. The lift puts the pile's cell of ash into the water's cell (4,5), which then holds two cells of matter over the empty well cell (4,6), with dry ledge cells (3,5) and (5,5) beside it. The stage sheds the over down into the well and sideways onto the ledges (the horizontal phases run first); ash on a dry ledge rests and is handed to the powder grid. End (from tick 7, unchanged to tick 39): powder 610 109 q at (3,5), 311 862 q at (5,5), 64 512 q on the well floor under 1 023 574 q of water; 62 093 q afloat at (4,5); 22 632 q of water left at (3,4) and 2 370 q at (5,5). The test expected all 1 048 576 q afloat over a cell of water.
- Variant 4 (ash_variant4.diff: the vertical phases before the horizontal ones; ash_rise_v4.log): the water goes down whole, exactly a cell in the well with no ash under it and none left on the ledges; the ash still ends mostly on the ledges (131 072 q and 786 432 q powder, 131 072 q afloat), because a cell of floating ash level with dry ledges is levelled onto them like any liquid.
- Standing: the mechanism is read from the two runs (supported, not isolated substep by substep). The old expectation (a one-cell column of ash standing at ledge height) was what the old laws left, not a law. The new end is defensible but untidy under the built order (ash under water, water on the ledge), tidy under variant 4.
- Proposal: re-derive this test's end by replay with its words changed (the water goes down, the ash level with dry ledges spreads onto them and rests, what stays over water is afloat); the bed test keeps "a lifted bed ends afloat". Variant 4 is a change of S2's order for every scene and is not proposed on this scene alone; it is worth one measuring pass only if the two-liquid diagnosis also points at the phase order.

## The late sleep of a pool with no velocity left (K8's "asleep within 100": `pour2:wm` +126; the vessel's 87 ticks; the size rule's part)

- From the arms' own tick lines (logs/m1 and logs/m3, pours2__pour2_wm.log): size rule on, no velocity from tick 195 with the spread at 340 449 q, halving about every 30 ticks, asleep at 284 with 79 086 q; size rule off, no velocity from tick 175 with 204 420 q, halving about every 8 ticks, asleep at about 207 with 48 900 q. The one-liquid pour shows the same shape smaller (pours.log, pour:Water: asleep at 107 against 93).
- tail_pour_water_size_on.log and tail_pour_water_size_off.log (share_counters.diff: counters in the scratch copy's share law, off by default): from tick 85 both tails are shares alone (245 to 349 a tick), no move and no velocity. Before that, at ticks 80 to 82, the run without the size rule takes 50 and 95 whole moves a tick against 13 and 15, and 33 and 71 shares give way to a whole move by the remainder rule against 8 and 11; it holds 167 particles under a sixteenth of a cell against 78. With the size rule on the slivers have been mended into larger particles at each boundary, so there is less small change for whole moves, the coarse levelling is left to the paced share, and the pool enters the share-only tail less level (180 356 q against 122 418 q at tick 80).
- The share-only tail itself is diffusion at the pace: with water's half share the slowest mode of a pool 33 columns wide falls by about 0.87 in five ticks by arithmetic (a quarter of a difference a pair-phase, two phases a substep, (pi / 33)^2), and the run with the size rule on measures 0.77, 0.82, 0.86 from tick 85 to 100. This is the design's risk 2 (the wait grows with the width squared over the pace), which says "it costs time awake and not a look".
- Standing: supported by the counters and the arithmetic; not isolated by a counterfactual.
- So K8's asleep clause is missed by the tail, not by sorting: nothing moves and nothing visible changes in it. Choices for the owner: keep 100 and treat the tail as a defect to shorten (a law change: the pace, or the size rule's floor on a particle), or restate the bound from the wired tree as the design's own sentence on floors allows.

## The width boxes re-laid off the threshold (risk 2, the diffusion tail by width)

- width_relaid_*.log (the scratch copy's knobs, width_scene_knobs.diff: three eighths of a cell a column laid as whole cells from the left on the full floor row; the laws as built): the first tick asleep, water: 21 at 16 wide, 42 at 33, 95 at 64, 224 at 90; oil: 119 at 33, 388 at 90; mercury: 106 at 90. Every box sleeps and stays asleep to its end (400 or 800 ticks), no script error.
- The design's risk 2 forecast "30 ticks for water at 33 columns scales to about 220 at 90": met (42 and 224).
- So risk 2 reads as forecast, and the sixteen boxes of R194 owe their "never asleep" to the half-cell threshold alone (risk 4). Proposal: R194's boxes are re-laid at three eighths a column for the run of record, and one box is kept at exactly half a cell as risk 4's own probe, recorded as never asleep.

## Variant 3 (the still column's first cure) over the other sets: a trade, not a free cure

- v3_<set>.log, the scratch copy, against logs/m1; no script error in any set.
- Better: `slack` at rest (K1 PASS, at tick 18, target 60); `outside` K1 PASS, 8 of 8 (`lay:4:m` now rests; this is one of the two-liquid seat's scenes, so the still-column mechanism is at least part of it); `family` K1 57 of 58 within 50 ticks (54 under M1; only `a3:5` late); `pour:Mercury` at rest at 81 (96).
- Worse: `pour:Water` at rest at 121 (107 under M1), so K1 of `pours` FAIL (61 ticks after the stop, bound 50), and H4 of `pours` FAIL: one tick's end mid-pour (tick 56, the stream still entering) held a cell at 1 169 777 q. The like stands in every arm's two-liquid pours as built (one or two ticks each, 1 173 681 to 1 373 128 q; the gate reads the count for the one-liquid pours alone), so it is the gate's "no tick's end over during the pour" meeting a different trajectory rather than a new kind of fault; it is still a lost gate.
- Unchanged: `eruption`, `trap`, `heap` end hash for hash as M1 (the heap set's four scenes), K7 PASS (the bubble credited at tick 7, landing speed 85 248).
- `deep` under variant 3 (v3_deep.log): no gate changes (the set carries H1 to H5 only); `deep:Water` still has 3 503 of 5 638 particles moving at its end (5 317 of 5 657 under M1), `deep:Mercury` no velocity in either. Not one of the lost gates; not traced further.
- Why it disturbs a live pour: variant 3 drops every field change under the rest speed, in steady flow too, so slow flow loses the solve's small corrections. Variant 5 narrows it: the change is dropped only where the sampled field itself is under the rest speed in both axes before and after the solve ("a field at rest changes no particle"). `slack` under variant 5: at rest at tick 21, K1 PASS (v5_slack.log). Its pass over outside, pours, motion, heap, trap and family, and variants 2 and 5 together over eruption, slack, game and odd, were started at about 00:14 on 2026-12-14 (v5_<set>.log, v25_<set>.log; variants_all.diff holds every variant of the scratch copy).

## Variants 2 and 5 together (the eruption's cure and the narrow still-field rule): eruption, slack, game, odd

- v25_<set>.log against logs/m1; no script error in any set.
- `eruption`: H7 PASS (no particle at the cap in either row); both rows end hash-equal to M1's ends.
- `slack`: K1 PASS (at rest, within 60 ticks).
- `game`: H8 fails in `game:poured` alone. `game:laid_scaled` meets every clause (under M1: "layering: a 64th of water in row 69 under a 64th of mercury in row 68"); variant 2 alone left the whole game set hash-equal to M1, so the change is variant 5's. `game:fill_10` now reaches the fixed point (first sleep 45, 55 under M1). `game:poured` still does not end at rest at tick 90: 45 to 49 particles move at 12 900 to 19 600 q through ticks 85 to 89 (108 to 133 under M1), unsorted 0 at tick 89.
- `odd`: H4 fails in `odd:sealed` as before (the scene's verdict, above); one of four scenes ends hash-equal.

## Variant 5 over the other sets; the half-cell threshold (risk 4) is a separate cause; variant 6 and 7

- Variant 5 (v5_<set>.log against logs/m1; no script error): `slack` K1 PASS (rest at 21); `outside` K1 PASS (8 of 8 at rest; `lay:4:m` rests at tick 197, sorted from 174, never under M1; under variant 3 it rests at 39 and is never unsorted); `pours` every gate PASS, `pour:Mercury` at rest at 84 (96), `pour:Water` at 92 (107), no tick over; `motion` no gate changed (K7 PASS); `heap` and `trap` end hash-equal to M1; `family` K1 FAIL by one scene: 58 at rest, 52 within 50 ticks (floor 53; M1 54, variant 3 57).
- The family's two-liquid rest times scatter by tens of ticks from one variant to another in both directions (rest minus stop, M1 / variant 3 / variant 5): `a3:5` 58 / 214 / 60; `gen:2:6:8:2` 25 / 37 / 62; `gen:2:6:8:4` 29 / 23 / 57; `gen:2:6:11:2` 65 / 33 / 56; `gen:2:6:13:4` 62 / 28 / 56; the mean over the 58 is 26.1 / 26.1 / 27.3. In each the rest follows the sort by 7 to 10 ticks, so the count "within 50" is set by sorting times, not by the still-field rule. The count is not a clean discriminator between the variants.
- Neither variant 3 nor 5 stops the half-cell churn: `width:16:Water` laid at exactly half a cell is awake at tick 200 under both (width16_water_half_v3.log, _v5.log: 136 to 156 particles moving, about 2 000 type flips per 50 ticks). So the still-field rule is the cure of the slack alone. The two-liquid seat's working notes (two-liquid/notes.md, to be checked against its report) trace `lay:4:m` and `game:poured` to the same threshold (risk 4), and a "pump" at a cap-type edge over a dense liquid (the FLUID|AIR face weighs the FLUID side alone, the FLUID|FLUID face the mean, so mercury under an AIR cap reads 44 226 and under a FLUID water cap 9 376).
- Correction of the tail section above: arm M2 has the size rule on and its `pour2:wm` has no share tail at all (velocity to tick 252, asleep at 253, +95), so "the size rule makes the tail three times longer" does not stand as a cause. The seat's dumps give the direct reading: under M1 the pool froze as one slope across 45 columns, under M3 as a valley of two slopes of about 22; a diffusion's time goes with the square of the slope's length. The tail's length follows the shape the pool froze in.
- Variant 6 (variants_all.diff, stage_jacobi.gd and stage_gradient.gd of the scratch copy): an AIR cell that holds liquid is not vacuum in stages 8 and 9: it presses with theta = its condensed fill over FLUID_FILL_Q of the pressure a resting FLUID cell of its density reads (GRAVITY_SUBSTEP_Q * 2^16 / inv_rho). The head a column carries is then continuous in its top cell's fill at the type threshold (a cell at half reads a cell's head from either side), where the law in force reads a whole cell's head or none. Variant 7: the FLUID|AIR face weighs theta of the way from the FLUID side's inv_rho to the mean of the two (continuous at both ends; a no-op in one liquid).
- `width:16:Water` at exactly half a cell under variant 6 (width16_water_half_v6.log; _v67.log is the same to the line): asleep at tick 26, never under the law in force; 8 type flips in the first 50 ticks and none after (about 800 per 20 ticks before); the row rests as a staircase 526 to 499 of 1024 with eight cells FLUID and eight AIR. Control: the scratch copy with no variant still ends the eruption's two rows hash-equal to M1 (v0c_eruption.log).
- Started 01:03 on 2026-12-14: variant 67 over motion, outside, eruption, slack, heap, trap, odd, game, pours, family (v67_<set>.log); variants 2, 5, 6, 7 together over eruption, slack, motion, outside, odd, game, pours (v2567_<set>.log).

## Variants 6 and 7 over the sets (v67_<set>.log, v2567_<set>.log against logs/m1), and the defect found: liquid in flight pressed sideways

- Variant 67 alone, no script error in motion, outside, eruption, slack, heap, trap, odd, game, pours:
  - `motion` K7 PASS, the first landing speed 85 480 (85 248 under M1, 64 210 needed; K15 had left 41 309). The erosion stands.
  - `outside` K1 PASS: 8 of 8 at rest, all within 50 ticks. `lay:4:m` at rest at 26, never unsorted (never at rest under M1, sorted from 288); `t3:1` never unsorted (sorted from 17).
  - `heap` and `trap` end hash-equal to M1. `eruption` (H7) and `slack` (K1) fail as under M1: they are variants 2's and 5's.
  - `game`: `game:laid_scaled` meets every clause; `game:fill_10` reaches rest at 45. `game:poured`: no particle moving from tick 70 (108 to 133 moving through tick 89 under M1), sorted from 66 (89); two clauses still unmet: not asleep at tick 90 (a share tail with no velocity, spread 463 819 q at tick 70 falling about 11 000 q a tick) and "layering: a 64th of water in row 69 under a 64th of mercury in row 68" (the seat's C2).
  - `odd`: `odd:three` at rest at 208 (311), `odd:pile` at 13 (37), `odd:pocket` at 15 (22); `odd:sealed` as before.
  - `pours`: `pour:Mercury` at rest at 84 (96), `pour:Water` at 89 (107); H4 FAIL in `pour:Mercury`: one tick's end mid-pour (58) with a cell at 1 321 257 q.
  - `family`: THREE SCRIPT ERRORS, "LiqViscosity: the Laplacian does not fit a signed word", in `gen:2:6:8:2`, which then never rests (151 moving at the end, 67 302 q unsorted): K1 and K4 FAIL. 18 of the 47 two-liquid scenes have an interface row (8 under M1).
- Read of the defect: the variant gave every AIR cell that holds liquid a resting cell's pressure, a stream in flight included, so falling mercury pressed sideways on the cells it passed with up to a cell of mercury's head (44 226 against water's 3 276) each substep. Variant 8 restricts 6 and 7 to an AIR cell whose liquid is borne: the cell below is a wall, the grid's floor or a FLUID cell.
- Under 678: `width:16:Water` at exactly half a cell still sleeps at tick 26 with the same staircase (width16_water_half_v678.log); `gen:2:6:8:2` runs with no script error, at rest at 81 and sorted from 71 (v678_family__gen_2_6_8_2.log; under M1 at rest at 40, sorted from 32: this scene's sort time has moved with every variant, 17 / 32 / 55 / 56 ticks after the stop under M1 / 3 / 5 / 678).
- Variants 2, 5, 6, 7 together (the unrestricted 6), no script error in eruption, slack, motion, outside, odd, game and `pour2:wm`: H7 PASS; K1 slack PASS; K7 PASS (85 480); K1 outside PASS (8 of 8 within 50); `game`: `game:laid_scaled` fails its layering clause again (it met it under 67 alone and under 25: the clause turns on the beads' grain, as the seat's C2 says), `game:poured` has no particle moving at its end and fails the same two clauses as under 67; `pour2:wm` sorted +29, asleep +93 (126 under M1), both clauses of K8 met, a share tail of 60 ticks (91) from no velocity at +33.
- The run of `pour2:mw` under 2567 was stopped by the controller at about 01:36 (superseded by variant 8; its partial log is v2567_pours2__pour2_mw.stopped.log).
- Started at about 01:36: variants 2, 5, 6, 7, 8 together over eruption, slack, motion, outside, heap, trap, odd, game, pours; family, order, flips; pour2:wm, pour2:mw (v25678_<set>.log).

## Variants 2, 5, 6, 7, 8 together (the candidate as a whole): every set run so far, against logs/m1

No script error in any log. Gate lines PASS of printed, with M1's in brackets:

| set | 25678 | M1 | what changed |
| --- | --- | --- | --- |
| eruption | 6 of 6 | 5 of 6 | H7 PASS (no particle at the cap); both rows end hash-equal to M1 |
| slack | 6 of 6 | 5 of 6 | K1 PASS |
| motion | 6 of 6 | 6 of 6 | K7 PASS, the first landing speed 86 285 (85 248; 64 210 needed) |
| outside | 7 of 7 | 6 of 7 | K1 PASS: 8 of 8 at rest, all within 50 ticks; `lay:4:m` at rest at 26 and never unsorted |
| heap | 7 of 7 | 7 of 7 | every scene hash-equal to M1 |
| trap | 5 of 5 | 5 of 5 | hash-equal to M1 |
| odd | 4 of 5 | 4 of 5 | H4 `odd:sealed` as before (the scene's verdict); `odd:three` at rest at 285 (311), `odd:pile` at 19 (37) |
| game | 5 of 6 | 5 of 6 | H8 still FAIL, in `game:laid_scaled` (the layering clause, C2) and `game:poured` (no particle moving at the end, sorted from 64 (89), spread 47 786 q, not yet asleep at tick 90; the layering clause, C2) |
| pours | 6 of 8 | 8 of 8 | **two gates lost**: H4 (`pour:Mercury`, one tick's end over) and K5 (`pour:Water`, the pit cell 1 049 207 q at rest). `pour:Mercury` at rest at 88 (96), `pour:Water` at 88 (107) |
| family | all PASS | all PASS | K1 58 of 58 at rest, 54 within 50 ticks (54); K4 58 of 58 sorted; the mean rest minus stop 28.2 (26.1), the two-liquid mean sorted minus stop 21.9 (23.3); 15 of 47 two-liquid scenes with an interface row (8) |
| order | all PASS | all PASS | H6 PASS (the hashes do not differ in any of the 4) |
| flips | all PASS | all PASS | |
| pours2 | K8 PASS in both | K8 FAIL in both | `pour2:wm` sorted +23, asleep +73 (+29, +126); `pour2:mw` sorted +23, asleep +67 (+59, +72). Neither has an interface row (C2) |

- The two gates lost in `pours`:
  - K5: the pit cell of `pour:Water` rests 631 q over a cell, inside the share's dead band (1 024 q, S11). The laws as built leave the like at rest elsewhere (the fullest cell at rest: `pour2:mw` 1 049 347 q, the vessel 1 049 599 q, logs/m1); K5 reads the pit cell against exactly a cell and M1 met it by where the excess landed.
  - H4's pour clause: over_trace_pour_mercury_v25678.log: the cell is (48,70), the pit's bottom (wall below, left and right), under the stream at 60 000 to 66 000 q; over a cell and a particle for three substeps (tick 58 substep 11: 1 387 109 q; tick 59 substep 0: 1 433 928 q; substep 1: the cell above, 1 377 911 q), relieved by substep 11. Tick ends with the fullest cell over a cell by more than the dead band, mercury pour | water pour: M1 1 (most 1 102 961) | 5 (1 062 773); variant 5: 1 (1 113 444) | 5; 67: 2 (1 321 257) | 6; 2567: 0 | 2 (1 109 386); 25678: 1 (1 433 928) | 3. So the pit under the stream is compressed at tick ends under every variant, the laws as built included; under 67 and 25678 one such tick end passes "a cell and a particle". Standing: the event is traced, its cause is not (a guess: the borne cells under the stream change fill every substep, so the pressure they press with changes faster than forty sweeps settle, and mercury's is 13.5 times water's).
- Started at 02:21: the boxes laid at exactly half a cell under 25678 (v25678_half_<scene>.log: nine boxes), `sink` and `deep` (v25678_<set>.log).

## Variant 9: only liquid at rest presses (the pit under the stream)

- The guess above tested. Variant 9 (variants_all.diff): the fill an AIR cell presses with (variants 6 and 7) is its fill at rest: the condensed particles of the cell under QUIET_SPEED_Q in both axes. A stream passing through a borne cell is not a weight on the cell below.
- over_trace_pour_mercury_v0.log, _v256789.log (`pour:Mercury`, every substep of ticks 40 to 61, 264 substeps): substeps with a cell over a cell and a particle: the laws as built 0, the fullest cell of any substep 1 102 964 q; variants 2, 5, 6, 7, 8, 9 together 0, the fullest 1 163 334 q. Under 25678 (ticks 56 to 59 only): 3 substeps of 48 over, the fullest 1 433 928 q. So the over-full pit of 25678 goes with the stream's liquid pressing as a weight. Standing: supported by this one counterfactual on one scene.
- Started at 02:25: variants 2, 5, 6, 7, 8, 9 together over pours, eruption, slack, motion, outside, heap, trap, odd, game; family, order, flips, then pour2:wm and pour2:mw (v256789_<set>.log).

## The boxes laid at exactly half a cell under 25678 (risk 4's own probe)

- v25678_half_<scene>.log (width_trace.gd, the scene as R194 laid it): the first tick asleep: water 27 / 98 / 317 / 536 at 16 / 33 / 64 / 90 columns; oil 70 / 272 at 16 / 33 and not within 800 ticks at 90; mercury 11 at 16, 186 at 90. No script error. Under the laws as built none of the nine sleeps in 400 or 800 ticks (logs/m1/width__*.log), with about 2 000 type flips per 50 ticks and 130 to 150 particles moving in the 16-wide water box.
- `width:90:Oil` under 25678 is not churning: no particle moving from tick 199 at the latest, 0 or 1 type flip per 100 ticks; it is awake in the share tail at oil's pace (risk 2), and nothing moves in it.
- Against the same boxes laid off the threshold under the laws as built (three eighths a column: water 21 / 42 / 95 / 224, oil 119 / 388 at 33 / 90, mercury 106 at 90): on the threshold the tail is two to three times longer. So the candidate ends the churn; a level standing on the threshold still costs time awake.

## Variants 2, 5, 6, 7, 8, 9 together: nine sets (v256789_<set>.log against logs/m1); variant 9's test is too tight

- No script error. `pours` 8 of 8 PASS: `pour:Mercury` at rest at 85 (96), `pour:Water` at 95 (107), no tick over, the pit 1 048 576 q and 1 048 262 q. `eruption` 6 of 6, `slack` 6 of 6, `motion` 6 of 6 (K7: 85 248), `outside` 7 of 7 (8 of 8 at rest within 50), `heap` and `trap` as M1, `odd` H4 in `odd:sealed` as before.
- `game`: H8 FAIL in `game:laid_scaled` (the layering clause) and `game:poured`, where the churn is back: 69 particles moving at the end (0 under 25678, 108 to 133 under M1), sorted from 87 (64 under 25678), spread 211 078 q.
- Read: variant 9 counts as pressing only particles under QUIET_SPEED_Q (16 384) in both axes; the churn's own particles move at up to about 20 000, so a churning top row loses its head and the churn keeps itself going. The stream's particles move at 50 000 to 86 000.
- A second form of variant 9 (DIAG_FALL_Q in variants_all.diff): a particle presses unless it moves DOWN faster than a threshold; tried at 39 312 = GRAVITY_SUBSTEP_Q * SUBSTEPS_PER_TICK (what a tick of free fall gives from rest), which lies between the churn and the stream. Started at 03:06: game, outside, eruption, slack, motion, odd; the over trace of `pour:Mercury`, then pours, heap, trap (v256789f_<set>.log).
- More of 256789 (the quiet form), finished before the controller stopped that chain at 03:07 in `pour2:mw` (partial log v256789_pours2__pour2_mw.stopped.log): `family` every gate PASS with K1 58 of 58 at rest and all 58 within 50 ticks (54 under M1), K4 58 of 58, the mean rest minus stop 24.0 (26.1), the latest +42, 11 of 47 two-liquid scenes with an interface row; `order` and `flips` every gate PASS; `pour2:wm` K8 PASS (sorted +21, asleep +77). No script error.
- `sink` under 25678 (v25678_sink.log): no script error, every gate PASS; K9: sink:1 78 of 78, mercury_in_water 532 of 532, mercury_in_oil 1221 of 1221, mercury_in_acid 733 of 733, sand_in_water 821 of 821, grain_in_water 821 of 821, water_in_mercury 267 of 266, cell_of_mercury_in_water 532 of 532.
- Started at 03:07 under the fall form (v256789f_<set>.log): family, order, flips, sink, then pour2:wm and pour2:mw.

## `deep` under 25678; the fall form of variant 9 (v256789f_<set>.log), first results

- `deep` under 25678 (v25678_deep.log): no script error (the asserts of 7.3 hold at 72 rows), every gate PASS; `deep:Water` ends with 1 931 particles moving and a spread of 845 270 q (5 317 and 4 417 456 q under M1), `deep:Mercury` with none moving in both.
- The fall form (a particle presses unless it moves down faster than 39 312), read at 03:19:
  - `pour:Mercury` every substep of ticks 40 to 61 (over_trace_pour_mercury_v256789f.log): no substep over a cell and a particle, the fullest 1 129 236 q.
  - `pours`: 6 of 8. `pour:Mercury` at rest at 79, no tick over. `pour:Water`: one tick's end over mid-pour (tick 56, 1 160 855 q): H4 FAIL; at rest at 114, 54 ticks after the stop (bound 50): K1 FAIL. Its velocity ends at tick 78 as in the other runs; the share tail then runs 36 ticks from a spread of 193 797 q.
  - `game:poured`: no particle moving at the end, sorted from 65, spread 88 254 q: the churn does not come back under the fall form. H8 still fails by the tail-at-tick-90 and layering clauses.
  - `outside`, `eruption`, `heap`, `trap`: every gate PASS.
- `pour:Water`, ticks from the stop to rest, by run: M1 47; variant 3 61; 5 32; 67 29; 2567 28; 25678 28; 256789 35; 256789 fall 54. The bound is 50. In every run the velocity ends 18 to 20 ticks after the stop; the rest is the share tail, whose length follows the slope the pool froze in. So K1's pour clause sits inside this scene's run-to-run scatter, the laws as built included (47).

## The fall form of variant 9 (39 312), the rest of the sets (read at 04:32)

- No script error in any set. `family`: every gate PASS; K1 58 of 58 at rest, 57 within 50 ticks (54 under M1; not within: gen:1:3:8:4), K4 58 of 58, mean rest minus stop 27.3 (26.1), latest +53, 23 of 47 two-liquid scenes with an interface row (8 under M1, 15 under 25678, 11 under the quiet form). `order` (H6), `flips`, `sink` every gate PASS; K9 as under 25678 to the tick (78, 532, 1221, 733, 821, 821, 267 of 266, 532).
- `pours2`: K8's clauses met in both: `pour2:wm` sorted +25 asleep +53; `pour2:mw` sorted +26 asleep +72 (the gate line reads FAIL only because each run holds one of the two scenes).
- `game` 5 of 6 (H8: laid_scaled's layering clause; poured: nothing moving at the end, not asleep at 90, the layering clause); `outside` 7 of 7; `eruption` 6 of 6; `slack` 6 of 6; `motion` 6 of 6 (K7 85 248); `odd` 4 of 5 (`odd:sealed`; `odd:three` rest 246, `odd:pile` 27).

## What "over" is, and how near the plain pours run to it

- settling_measure.gd: a cell is over when its fill > ONE + its largest particle + OVER_Q (256). A pour's particle is 87 381 or 87 382 q, so the line is 1 136 214 q.
- The fullest tick-end cell up to the stop, by run (mercury | water): M1 1 102 961 | 1 049 559; variant 3 1 054 728 | 1 169 777 (over, tick 56); variant 5 1 048 576 | 1 070 133; 25678 1 433 928 (over, tick 58) | 1 048 576; 256789 quiet 1 048 576 | 1 048 576; 256789 fall 1 048 580 | 1 160 855 (over, tick 56).
- So the laws as built end a tick 33 253 q under the line in `pour:Mercury`; the quiet form is the only run where neither pour's tick-end cell passes one cell.
- Crash reports: 4 of Dec 13 and 1 of Dec 11, none new. The repo: HEAD 58e9400, 30 status entries, the same diff stat (21 files, 3505 insertions, 657 deletions). No probe of mine running.

## A third form of variant 9: falling liquid does not press, at the existing quiet speed

- Reason: 39 312 is a number picked between two measured speeds, which a law should not rest on. QUIET_SPEED_Q (16 384) is the constant S5 already uses for "quiet". The form: a particle presses unless it moves DOWN faster than QUIET_SPEED_Q (sideways and upward motion do not stop it pressing). DIAG_FALL_Q=16384, logs v256789q_<set>.log.
- Started at 04:32: `pours` and `game` under this form; and the substep trace of `pour:Water` (ticks 45 to 61) under the 39 312 form and under the laws as built (over_trace_pour_water_v256789f.log, _v0.log).

## CORRECTION: the substep trace counted "over" against the wrong line (04:36)

- over_trace.gd counts a cell over at fill > ONE + 131 072 (1 179 648 q). The probe's line for the plain pours is ONE + the cell's largest particle + 256 = 1 136 214 q (a pour's particle is 87 381 or 87 382 q). So "0 substeps over" in the entries above was read against a line 43 434 q too high. Recounted from the same logs against 1 136 214, the substeps whose fullest cell passes the line:
  - `pour:Mercury`, ticks 40 to 61 (264 substeps): laws as built 0 (fullest 1 102 964); 25678 (ticks 58 to 61 only, 48 substeps) 3, one at a tick's end, most 1 433 928 at (48,70); 256789 quiet 1 (t58 s9, (48,69), 1 163 334, not a tick's end, so the probe does not see it); 256789 fall 39 312: 0 (fullest 1 129 236).
  - `pour:Water`, ticks 45 to 61 (204 substeps): laws as built 0 (fullest 1 121 445); 256789 fall 39 312: 3, one at a tick's end (t56 s11, (48,69), 1 160 855), then (48,69) again at t57 s0 and (49,69) 1 136 950 at t57 s3.
- What the cell is (over_trace_pour_water_v256789f.log, t56 s11): (48,69), the cell over the pit's bottom, typed FLUID, with FLUID on every side (up 891 077, down 1 048 577, left 1 007 446, right 725 973), holding a particle moving at 462 689 q: the stream's own particle arriving in a cell that is already full. It is relieved by t57 s1. No AIR cell is next to it, so variants 6 to 9 do not act on this cell directly.
- The difference from the laws as built at the same substep: there the pit's bottom (48,70) stands at 967 924 q, 80 652 q short of a cell, and (48,69) at 1 048 571; under the candidate the pit's bottom is full to the quantum (1 048 577), so the arriving particle has no room below it.
- Read: under the candidates the column under the stream stands full, and an arriving stream particle puts its cell a quarter to a third of a particle past the line for one to three substeps in 200 to 260. Whether H4's pour clause sees it depends on whether the substep is a tick's last. The laws as built stay 14 769 q (water) and 33 250 q (mercury) under the line at every traced substep. So the pour clause is a real difference between the candidates and the laws as built, not sampling scatter; only its PASS or FAIL by form is sampling.

## The quiet-speed fall form (DIAG_FALL_Q=16384): pours and game (read at 04:43)

- v256789q_pours.log: 7 of 8, no script error. No tick's end over in either pour (the probe's own count), the pit 1 048 576 q and 1 047 945 q. `pour:Mercury` at rest at 91; `pour:Water` at 115, 55 ticks after the stop: K1 pours FAIL.
- v256789q_game.log: H8 FAIL as before; `game:poured` ends with 1 particle moving, sorted from 85, spread 883 252 q (the 39 312 form: 0 moving, sorted 65, 88 254 q; the quiet form: 69 moving, sorted 87, 211 078 q; 25678: 0 moving, sorted 64, 47 786 q; laws as built: 108 to 133 moving).
- So across the forms of "what presses": the stricter the test of rest, the more of the game-size pour's churn comes back; the looser, the fuller the column under a stream stands. No form tried clears both.

## SECOND CORRECTION to the substep recount (04:44)

- The recount "against 1 136 214" above assumed the over cell's largest particle is a pour's own particle (87 382 q). The probe's line is per cell: ONE + that cell's largest particle + 256, and a cell may hold a larger particle (v256789q_pours.log: `pour:Mercury`'s fullest tick-end cell is 1 189 973 q at tick 56 and the probe counts no cell over). Also over_trace.gd read the solver's cell sums, not a sum over the particles as the probe does.
- So of the substep counts above only the probe's own tick-end counts are exact. A new script, over_exact.gd, computes the probe's measure itself at every substep (fill and largest from the live particles); started at 04:44 for both pours over ticks 1 to 61 under the laws as built, 256789 quiet, fall 39 312, fall 16 384, then 25678 (over_exact_<scene>_<run>.log).
- The first launch of over_exact.gd failed to parse (a negative literal shifted left; my error): ten empty runs, each quit at once, no result, no crash report (the count of Godot reports is unchanged). Fixed, checked on two ticks, the empty logs removed, re-started at 04:45.

## The exact substep measure over the whole of both plain pours (over_exact_<scene>_<run>.log, read at 04:55)

The probe's own measure (fill and largest particle summed from the live particles; over when fill > ONE + largest + 256) at each of the 732 substeps of ticks 1 to 61. No script error.

| run | `pour:Mercury`: substeps over (a tick's last) | nearest to or furthest past the line | `pour:Water`: substeps over (a tick's last) | nearest to or furthest past the line |
| --- | --- | --- | --- | --- |
| laws as built | 0 (0) | 29 205 q under, t56 s10 (48,69) | 0 (0) | 9 175 q under, t54 s1 (51,69) |
| 25678 | 3 (1) | 302 239 q past, t58 s11 (48,70) | 1 (0) | 79 627 q past, t58 s7 (48,69) |
| 256789 quiet | 0 (0) | 38 817 q under, t58 s8 (48,69) | 0 (0) | 12 213 q under, t51 s2 (50,69) |
| 256789 fall 39 312 | 0 (0) | 256 q under, t56 s9 (48,69) | 2 (1) | 16 694 q past, t56 s10 (48,69) |
| 256789 fall 16 384 | 0 (0) | 34 635 q under, t56 s11 (48,69) | 1 (0) | 71 321 q past, t56 s8 (48,69) |

- This replaces both recounts above. The quiet form holds no cell over at any substep of either pour, with a margin like the laws as built; the "1 substep" I charged it with in the first correction was a cell holding a particle of 153 319 q (fill 1 163 334), which the probe's line allows.
- Every over cell is (48,69) or (48,70): the pit's column under the stream, typed FLUID.
- So among the forms the quiet one alone keeps the plain pours clean at every substep; its cost is in `game:poured` (69 particles moving at tick 89 against 0 under the fall 39 312 form and 108 to 133 under the laws as built).

## Completing two batteries (started 04:55; four processes, the cap)

- The quiet form (256789), the sets it still lacks: the nine exact-half-cell boxes (v256789_half_<scene>.log; the question: does a churning top row lose its head and keep churning, as in `game:poured`?), `pour2:mw` (v256789_pours2__pour2_mw.log), `sink`, `deep`.
- The small package alone, variants 2 and 5 (v25_<set>.log), the sets it lacks: pours, family, motion, outside, pour2:wm, pour2:mw, heap, trap, order, flips, sink, deep (eruption, slack, game, odd were run under 25 earlier).

## The small package alone, variants 2 and 5 (v25_<set>.log), the full battery (read at 05:52 to 05:54)

No script error in any set.

- `pours` 8 of 8: rest 84 and 92 (bound 110), no tick's end over, the pit 1 048 576 q and 1 048 020 q.
- `eruption` 6 of 6 (H7 PASS), `slack` 6 of 6 (K1 PASS), `motion` 6 of 6 (K7 85 248), `outside` 7 of 7 (8 of 8 at rest; `lay:4:m` at rest at 197, sorted from 174: the gate counts scenes at rest, not how late), `heap` 7 of 7, `trap` 5 of 5, `order` 6 of 6, `flips` 5 of 5, `sink` 6 of 6 (K9 to the tick as under every other run: 78, 532, 1221, 733, 821, 821, 267 of 266, 532), `deep` every gate PASS (`deep:Water` ends with 2 511 moving, spread 1 789 759 q; M1 5 317 and 4 417 456 q).
- `family`: K1 FAIL by one: 58 of 58 at rest, 52 within 50 ticks of the stop (floor 53; M1 54); not within: a3:5, gen:2:6:8:2, gen:2:6:8:4, gen:2:6:11:2, gen:2:6:11:4, gen:2:6:13:4. K4 58 of 58. Mean rest minus stop 27.3 (M1 26.1), latest +62. 10 of 47 interface rows.
- `pours2`: `pour2:wm` sorted +22, asleep +53: clauses met (M1: +29, +126: not met). `pour2:mw` sorted +40, asleep +58: the sorted clause (30) not met (M1: +59, +72: not met). K8 FAIL.
- `game` (run earlier): H8 FAIL: `laid_scaled` meets every clause; `game:poured` 45 to 49 moving at tick 89. `odd`: H4 in `odd:sealed` as before.
- So the small package clears H7, the slack's K1 and the outside's K1 (by count), half of K8, and one of H8's two scenes; it loses the family's K1 by one scene; every other gate reads as under M1.

## The end states of `heap` and `trap`, checked properly (05:54)

- My earlier "hash-equal" counts for these two sets came from a pairing that miscounted ("6 of 4"). Checked field by field: `heap`'s four twin hashes (4662971816691743244, -2886224038864397386, -7259387272470740455, 7522668862048850580) and `trap`'s hash (-1324769623597788747) are the same under M1, 5, 25, 25678, 256789 quiet and 256789 fall. The statements hold.

## The quiet form, more sets (05:54)

- `pour2:mw` (v256789_pours2__pour2_mw.log): sorted +25, asleep +63: K8's clauses met; with `pour2:wm` (+21, +77) K8 is met in both pours under the quiet form. `sink`: every gate PASS, K9 to the tick as above. `deep`: running.
- The half-cell boxes: my first launch split its arguments wrongly (a zsh word-split I assumed), so two runs got a bad scene name: one quit with a script error, one hung and was stopped by its task id; no crash report (count unchanged), both logs removed. Re-run: `width:16:Water` first asleep at tick 27, no type flip in the last 100 ticks (as under 25678). The other eight started at 05:54.

## The gate table by set and run (06:04; built from the logs' GATE lines; no script error in any)

| set | laws as built (M1) | 2+5 | 25678 | 256789 quiet | 256789 fall 39 312 |
| --- | --- | --- | --- | --- | --- |
| heap | 7/7 | 7/7 | 7/7 | 7/7 | 7/7 |
| pours | 8/8 | 8/8 | 6/8 (H4, K5) | 8/8 | 6/8 (H4, K1) |
| family | 8/8 | 7/8 (K1) | 8/8 | 8/8 | 8/8 |
| outside | 6/7 (K1) | 7/7 | 7/7 | 7/7 | 7/7 |
| eruption | 5/6 (H7) | 6/6 | 6/6 | 6/6 | 6/6 |
| slack | 5/6 (K1) | 6/6 | 6/6 | 6/6 | 6/6 |
| game | 5/6 (H8) | 5/6 (H8) | 5/6 (H8) | 5/6 (H8) | 5/6 (H8) |
| motion | 6/6 | 6/6 | 6/6 | 6/6 | 6/6 |
| order | 6/6 | 6/6 | 6/6 | 6/6 | 6/6 |
| deep | 5/5 | 5/5 | 5/5 | 5/5 | not run |
| flips | 5/5 | 5/5 | 5/5 | 5/5 | 5/5 |
| trap | 5/5 | 5/5 | 5/5 | 5/5 | 5/5 |
| odd | 4/5 (H4) | 4/5 (H4) | 4/5 (H4) | 4/5 (H4) | 4/5 (H4) |
| sink | (per scene in logs/m1) | 6/6 | 6/6 | 6/6 | 6/6 |
| pours2: wm sorted, asleep | +29, +126 (not met) | +22, +53 (met) | +23, +73 (met) | +21, +77 (met) | +25, +53 (met) |
| pours2: mw sorted, asleep | +59, +72 (not met) | +40, +58 (not met) | +23, +67 (met) | +25, +63 (met) | +26, +72 (met) |

- `deep` under the quiet form: 5 of 5, `deep:Water` ends with 1 300 moving, spread 895 531 q (M1 5 317 and 4 417 456 q).
- Not run under any candidate: the probe's own `width` and `sliver` sets (the half-cell boxes were run by width_trace.gd instead).

## `game:poured` after its stop, moving / top speed by tick (the T lines)

- M1: t61 342/32 822, t68 179/14 633, t75 60/25 029, t82 91/22 152, t89 108/18 625 (the churn rises again).
- 2+5: t68 277, t75 158, t82 46, t89 45/18 660.
- 25678: none moving from t68. Fall 39 312: t68 14, none from t75. Fall 16 384: t75 254, t82 54, t89 1.
- Quiet: t68 211/33 820, t75 157/34 376, t82 71/30 389, t89 69/5 844: falling, and the top speed at the end is under the quiet speed.
- Started at 06:04: tail_trace.gd on `game:poured` to tick 260 under the quiet form, the laws as built and 2+5 (tail_game_poured_<run>.log), to see when the motion ends.

## The whole-arm gates pass over each candidate's logs (gates_<run>.log; the probe's --gates; read at 06:23)

The probe's own gates pass (K3 and K8 among them) over a directory holding each candidate's set logs. M1's pass has 103 gate lines, 6 FAIL; the candidates' have 93 (no `width`, no `sliver` in the directory; the fall form 88, no `deep`).

| run | FAIL lines | which |
| --- | --- | --- |
| laws as built (M1) | 6 | H7 eruption; K1 outside; K1 slack; H8 game (laid_scaled, poured); H4 odd (sealed); K8 pours2 (both) |
| 2+5 | 4 | K1 family (52 of floor 53); H8 game (poured only); H4 odd; K8 pours2 (mw only, sorted +40) |
| 25678 | 4 | H8 game (both); H4 odd; H4 pours (pour:Mercury); K5 pours (pour:Water) |
| 256789 quiet | 2 | H8 game (both); H4 odd |
| 256789 fall 39 312 | 4 | H8 game (both); H4 odd; H4 pours (pour:Water); K1 pours (pour:Water) |

- K3 (family and outside together; floor 64 of 66 under a sixteenth): M1 64 (not: a8, lay:4:m), within a 64th 32; 2+5 64 (not: a8, gen:2:11:13:2), 31; 25678 66, 36; quiet 66, 32; fall 65 (not: a8), 32.
- K2 the largest spread: family 10 589 (M1), 10 524, 10 718, 10 725, 10 535; pours 56 402 (M1), 54 395, 56 360, 57 334, 61 483; heap 19 398 in all.
- K9 note: M1's `sink:mercury_in_oil` reads 1230 of 1221; every candidate reads 1221 of 1221. The other sink rows are the same in all.
- `sliver` (v256789_sliver.log, v25_sliver.log): 5 of 5 under the quiet form and under 2+5, as M1; no script error.
- NOT run under any candidate: the probe's `width` set (17 scenes, H1 to H5 only; about 5.8 hours of process time under M1, of which `width:vessel` is 3 hours). Nine of its boxes were run by width_trace.gd instead, which reads first sleep and script errors, not the gates.

## The half-cell boxes under the quiet form (v256789_half_<scene>.log)

- First tick asleep: water 27 / 98 / 317 / 536 at 16 / 33 / 64 / 90 columns; oil 70 / 272 at 16 / 33, not within 800 at 90 (nothing moving, 1 type flip in the last 100 ticks); mercury 11 at 16, 186 at 90. No script error. The same figures as under 25678 to the tick: in these boxes nothing moves fast enough for variant 9 to change anything.

## `game:poured` run to tick 260 (tail_game_poured_<run>.log, tail_trace.gd; read at 06:34)

The scene stops pouring at tick 40; the probe's run ends at tick 90, and H8's rest clause reads the run's end. No script error.

| run | last tick with a particle moving | first tick wholly skipped (asleep) | particles moving / spread (q) at t90, t100, t130, t200, t260 |
| --- | --- | --- | --- |
| laws as built | 257 | none within 260 | 99 / 343 585; 100 / 286 867; 88 / 603 045; 70 / 203 339; 0 / 58 698 |
| 2+5 | still moving at 260 | none within 260 | 42 / 791 746; 47 / 601 012; 59 / 573 976; 112 / 459 669; 67 / 304 161 |
| 256789 quiet | 93 | 104 | 57 / 152 515; 0 / 36 083; 0 / 31 715; 0 / 31 715; 0 / 31 715 |

- Under the laws as built and under 2+5 the churn of the game-size pour does not end: 70 to 110 particles (2+5: 40 to 110) keep moving for more than 200 ticks after the stop, with the spread between a fifth and more than half a cell. That is the head step at the type threshold (C1, risk 4) at game size.
- Under the quiet form the motion ends at tick 93 and the pool is asleep from tick 104 with a spread of 31 715 q: 14 ticks after the end of the probe's run. So H8's rest clause for this scene is missed by the run's length, not by a churn.
- (My first reading of these logs took the wrong field and printed nothing useful; the table is from the corrected fields: tick, skipped, live, nonzero, spread.)

## For the amendment's re-wordings (2026-12-14, 12:50 to 13:00; after the owner's "1. for 8 processes instead of 4 - yes")

Runs on the scratch copy with `layer_dump.gd` (kept here; a tick-form scene run as the probe runs it, then the layering by row and by cell). No script error in any. Logs: layer_laid_scaled_<v>_tick60.log, layer_laid_scaled_<v>_tick100.log (v0 the laws as built, v25 the small package, v256789 the full package), layer_poured_v256789.log (150 ticks), sealed_p_v256789.log.

- The probe runs the game scenes to the judges' own lengths (TestLiquidScenariosGpu.SCENES): laid_scaled 100 ticks (laid at tick 10), poured 90 (the spigot on from 10, off from 40). My summary's "laid_scaled's run ends 50 ticks after its stop" was wrong; it is 90, and `poured` 50.
- `game:laid_scaled` at tick 100, at rest from 94 (as built), 94 (small), 95 (full); the mercury's layering is the same at tick 60 and at tick 100 in each (frozen once motion ends at 32, 33, 18). No column unsorted in any (unsorted_q 0).
  - As built: one bead of 105 352 q of mercury at (52,68) over a full mercury cell, films of 10 102 to 16 263 q on x 55 to 57 and on the ledge columns 60 to 64 (209 914 q in row 68 in all); pockets of water in row 69 of 131 341 q (x 59), 25 300 (53), 7 446 (47), 164 087 q in all.
  - Small package: 121 531 q of mercury in row 68 (four cells, 27 731 to 34 760 q), 31 467 q of water in row 69 (no cell at a 64th: the old clause is met by that).
  - Full package: 95 320 q of mercury in row 68, all on the ledge columns 60 to 64 (16 152 to 22 214 q a cell; their floor is the top of row 69), and 58 407 q of water in row 69 (21 927, 15 591, 14 871, 6 018 q). The old clause fails on four ledge cells at a 64th or more and one pocket of 21 927 q.
- `game:poured` under the full package, run to tick 150: the last tick with a moving particle 93, at rest from 104 (64 ticks after the stop), unsorted_q 0, the top surface's spread 31 715 q. THE MERCURY'S SURFACE IS STEPPED, not beaded: row 68 holds 807 544 q of mercury, 64 094 to 71 662 q a cell on x 54 to 64 (pool columns 54 to 59 over full mercury cells, ledge columns 60 to 64) and 5 393 to 15 304 q on x 32 to 38; row 69 holds 996 260 q of water, 64 532 to 86 679 q a cell on x 41 to 53 and 20 876 q at x 39. Between columns 53 and 54 the mercury stands 130 108 q apart (984 044 q in row 69 against a full cell and 65 576 q above it), asleep. On a dry ledge in row 67: 99 532 q and 93 887 q of mercury and 250 385 q of water (the measure's beads, 443 804 q). Mercury particles 5 393 to 195 206 q, water 20 876 to 145 998 q.
  - Reading (by the laws, not isolated by a run): the two-liquid seat's C2 at the width of the pool. A plateau one particle thick cannot advance its edge: the edge cell's one particle passes whole at value 0 (the mirror state, refused by S7), and a share needs a particle of its key in the receiving cell. Where the edge cell holds two particles, one of them moves at a strict descent, so the edge stands no higher than one particle; the plateau behind it levels to the edge by shares.
  - So my report's words for H8's layering clause ("the interface is one particle grainy", "a lone bead") understate `game:poured`: there it is a step of an eighth of a cell across the pool, 0.77 of a cell of mercury above the line on one side and 0.95 of a cell of water under it on the other. The layer draws each of these cells by its majority (row 69 mercury, row 68 water), so it shows as one row.
- `odd:sealed` under the full package: the same figures as under the laws as built to the quantum (no AIR cell, no gas, nothing for S19 to S23 to act on): at rest from tick 3; the rows' fills 1 174 788 to 1 182 773, 1 176 034 to 1 184 045, 1 048 576 to 1 049 534, and 1 048 576 in every cell of the floor row: spreads 7 985, 8 011, 958 and 0 q, against (6 - 1) * (2 * 1024 - 1) = 10 235.
- By arithmetic, not run (for the amendment's 5.5): a mercury cell under a FLUID water cap reads 3 276 + 214 695 936 / 35 195 = 9 376 (as measured); under an empty AIR cell 214 695 936 / 4 854 = 44 230 (44 226 read). Under the candidate law a water film of 0.4 of a cell gives 2 620 + 214 695 936 / 29 126 = 9 991 and one of 0.1 gives 655 + 214 695 936 / 10 922 = 20 312: continuous in the film, and still falling as the film grows (the sign of the free surface's convention, a top cell counting a whole cell of its own density); the face between two mercury cells under films of 0.1 and 0.4 is driven 10 321 * 4 854 / 65 536 = 764 q a substep toward the thicker film.

## The owner's five checks (2026-12-14, from 13:15; ruling R214), as they come

All on the scratch copy, headless, none under -d, no engine abort.

### Width boxes under the full package (width_v256789/, the probe's own set, eight processes)

- All sixteen boxes ran to their end with no script error. At rest (tick): Water 28 / 99 / 318 / 537 at 16 / 33 / 64 / 90 columns (the trace of the night before read 27 / 98 / 317 / 536); Mercury 12 / 37 / 106 / 187; Acid 38 / 137 / 435 / 765; Oil 71 / 273 / never / never (the 64 and 90 boxes of oil are not at rest when their runs end). As built none of the sixteen slept. `width:vessel` still running at this entry; the gates H1 to H5 of the set are read when it ends.

### Check 2: why stage 11's word was passed under variants 6 + 7 (overflow_*.log; the trace hook is in variant0_and_trace.diff)

- overflow_v67_maxima.log (`family --scene=gen:2:6:8:2`, DIAG_VARIANT=67, a line a stage whose largest pressure or face passes 700 000): quiet to tick 23; at tick 23 substep 1, after stage 9, a v face of -12 004 895 q at (8,10) while the largest pressure is 110 201; substep 3 a u face of -231 787 421; substep 5 a u face of 1 397 145 256, and stage 11's assert three times.
- overflow_v67_dump.log, the cells about that face at tick 23 substep 1: cell (8,10) is a one-cell pit (walls left, right and below), FLUID, fill_all 1 048 576, fill_liquid 522 936 (so 525 640 q of gas), dominant 1 (air), rho 1 258, inv_rho 54 625 975. Those are the eruption's integers (H7's cause, the amendment's section 1). Its one open face is to (8,9), FLUID, inv_rho 6 724: a FLUID|FLUID face, weight (6 724 + 54 625 975) / 2 = 27 316 349, pressures 57 142 above and 85 953 in the pit: 28 811 * 27 316 349 / 65 536 = 12 008 840, the face read. No pressing AIR cell touches the pit or the cell above it: the face is one variants 6 and 7 do not form.
- Counterfactuals on the same scene: overflow_v267.log (variant 2 with 6 and 7, NO borne clause): no line over 5 000 000, no script error, at rest at 50, sorted from 40. overflow_m1.log (as built): none, at rest at 40.
- So the overflow was cause A (a gas leading a FLUID cell that holds liquid), reached under 6 + 7 because the pool moved differently, and it is S19 that removes it. The borne clause (variant 8) did not cure it: under 678 the run happened not to reach that state. **The amendment's draft is wrong where it gives the borne clause this reason** (its 3.4, its "each clause is there for a measured failure", 6.2's note on B4, risk 26). Whether the clause has any measured effect of its own is asked below (arms 256890 and 25690).

### Check 3: an uneven water film on mercury (film_trace.gd; film_<left>_<right>_v<variant>.log, 120 ticks each)

A 16-wide box, two rows of mercury laid full, the row above laid with `left` eighths of water a column on columns 1 to 8 and `right` eighths on columns 9 to 16.

| film (eighths) | as built | full package 256789 | S22 alone 25689 | S23 alone 25789 | candidate 256890 |
| --- | --- | --- | --- | --- | --- |
| 1 and 3 | asleep from 18, mercury never moves, largest mercury u face 2 | asleep from 18, mercury never moves, largest u 360 | asleep from 18, u 46 | asleep from 18, u 435 | asleep from 18, u 46 |
| 0 and 3 | asleep from 6, mercury never moves | **never asleep**: 237 particles moving at tick 119, 2 932 260 q of mercury out of its two rows, fastest mercury particle 72 338, largest u 18 820 | asleep from 6, mercury never moves, u 69 | **never asleep**: 204 moving, 2 844 582 q out, fastest 72 072 | asleep from 6, mercury never moves, u 69 |
| 0 and 1 | asleep from 1 | **never asleep**: 74 moving, 33 506 q out, fastest 65 520 | asleep from 1, u 23 | **never asleep**: 141 moving, 401 038 q out | asleep from 1, u 23 |
| 0 and 4 | asleep from 9 after a short motion (largest u 2 079, fastest mercury 3 356) | **never asleep**: 231 moving, 2 230 798 q out, fastest 73 201 | asleep from 9, u 2 255, fastest 3 141 | **never asleep**: 32 moving | asleep from 9, **no mercury motion** (u 88) |

- The first substep of 1 and 3 under the full package: the mercury row reads 18 069 at the thin end and 10 232 at the thick end (the hand values 18 079 and 10 233), and the largest face is 360 q, not the 581 the two isolated values give: the solve spreads the difference over several cells. So the amendment's "764 q a substep" for films of 0.1 and 0.4 overstates a film that covers the pool: such a film stays under the rest speed and levels by shares.
- A film with a dry edge is the failure. As built a film under half a cell is empty space to the pressure, so the mercury reads 44 224 everywhere and nothing moves; the film itself does not spread over the dry mercury (it ends 0 0 0 0 0 0 0 334 ... in 0 and 3: a film one particle thick does not advance its edge, the two-liquid seat's C2 again). Under S23 the mercury under the film reads 10 000 to 18 000 against 44 230 where it is dry, a standing difference of some 26 000 to 34 000 that drives the mercury from the dry part to under the film at up to 18 820 q a substep, for good.
- By the columns: it is S23 (the face's weight), not S22 (the pressing cell's pressure). S23 carries the FLUID|FLUID weight in force, the mean of the two inv_rho, into the film. That weight is the root: between water over mercury it gives the face a density of about twice water's (2 / (1/rho_w + 1/rho_m)), so mercury under a water cap reads 3 276 + 6 100 = 9 376 where mercury under nothing reads a whole cell of its own weight, 44 230. As built the same step drives the mercury wherever a FLUID water cap ends over it (0 and 4: the short motion; `lay:4:m` and `game:poured` awake).
- The candidate (variant 0, with S22 and without S23): a vertical face between two FLUID cells weighs by the LOWER cell's inv_rho, so every cell reads the pressure above it plus a whole cell of its own weight, as a top cell under AIR already does. Mercury then reads 44 230 dry, 44 230 + twice the film's weight under a film, and 47 506 under a FLUID water cap: continuous at half a cell and rising with the film. In a single liquid nothing changes (the two inv_rho are equal). On the four film scenes it rests as the laws as built do, and in 0 and 4 the mercury does not move at all.
- Not yet known of the candidate: every gate set (arms arm_v256890 and, without the borne clause, arm_v25690, started 14:00), the width set, K7 and K9 (the sinking times and the landing speed read pressures at an interface).

### Check 5: the deep column of water, run on (deep_water_long_v256789.log; series.gd, `deep:Water` for 400 ticks under 256789)

- The probe's `deep` set runs 60 ticks (SLACK_TICKS) and has no rest gate; at tick 60 the column still has about 1 300 particles moving, which is what the round had recorded as "still moving at its end".
- Run on, it comes to rest: the last particle stops at tick 97 (1 025 moving at tick 86, 491 at 94, 9 at 97), the first tick wholly skipped is 102, and it stays asleep to tick 400 with 5 595 live particles and no script error. So the open item was the run's length, not a failure to rest. As built the same column has 5 317 of 5 657 moving at tick 60 and was not run on (the slack probe, a 40-row column, never sleeps as built: cause B).

### The candidate (256890) on `game:poured`, run to tick 150 (layer_poured_v256890.log)

- Last tick with a moving particle 82 (93 under the full package), at rest from tick 126 (104): a share tail of 44 ticks with no velocity; stop 40, so asleep 86 ticks after it. No script error. `unsorted` 0.
- The water over the mercury is a film: row 68 holds 394 620 to 485 256 q of water a cell over 33 columns, under half a cell everywhere, so those cells are AIR to the pressure. That is why this scene turned on what a film is to the pressure.
- The step is still there, as expected of a law that does not touch the settle stage: row 68 holds mercury on x 32 to 37 (94 509 to 98 233 q a cell), none at x 38, 61 076 to 65 823 q on x 39 to 44, none on x 45 to 59, 11 730 to 16 173 q on x 60 to 64; row 69 is whole mercury under the plateaus and holds 64 120 to 89 261 q of water on x 45 to 59. Between x 44 and x 45 the mercury stands 125 196 q apart (130 108 under the full package).
- The first set back from the two arms, `outside`: both rest the eight scenes as the full package does (lay:4:m at 26 in all three; one tick's difference in lay:2:m and a1w), no script error.

### Check 4: the mercury step of `game:poured`, isolated (step_probe.gd; step_poured_v256890_seed.log; the candidate 256890, asleep from tick 126, read at tick 130)

Amounts in 1/1024 of a cell; row 68 is the film's row, row 69 the mercury's top whole row.

- The state, a particle at a time. Columns 32 to 36 are a ledge (row 69 is wall there): each holds two or three mercury particles, 92 to 95 in all, under the film. Column 37: one mercury particle of 92 over a whole mercury cell. Column 38: none. Columns 39 to 44: one mercury particle each, 59 to 64, over whole mercury cells. Columns 45 to 59: no mercury in row 68, and row 69 holds 958 to 936 of mercury with 62 to 87 of water in the cell. Columns 60 to 64 (a ledge again): one particle each, 11 to 15. The correction to the layer dumps above: part of what they called a plateau is mercury lying on the two ledges; the step of the free surface is columns 37 to 44 against 45 to 59, 0.115 to 0.15 of a cell.
- The pool is asleep and no particle has a velocity: the pressure holds nothing; only the settle stage could move it. What it values at the edges (LiqSettle.choose on the pair as it stands): at (37,68)-(38,68) and (38,68)-(39,68) nothing is chosen, 41 and 42 candidates valued, 10 exchanges with change refused for want of a receiver in each; at (44,68)-(45,68) nothing is chosen, 25 valued; at every vertical pair under those cells nothing is chosen.
- Counterfactual 1, the hole: 16 384 q carved out of column 37's particle into a new mercury particle in column 38, then 40 ticks: columns 32 to 44 end at 62, 63, 65, 67, 67, 66, 65, 64, 62, 60, 58, 57, 55, one smooth slope where they stood at 95, 93, 93, 93, 92, 92, 0, 64, 62, 61, 62, 60, 59. One particle in the empty cell and thirteen columns level, the ledge's mercury flowing down onto the pool. So the hole stood only because a share needs a particle of its key in the receiving cell (S10, S15).
- Counterfactual 2, the edge over the lower side: 16 384 q carved out of column 44's particle into a new particle in (45,68): it sinks into (45,69) (the cell's mercury rises from 958 to 962, its water falls from 62 to 56) and the edge stands as before, column 44 at 55 over a whole cell against column 45 with none. So at this edge the levelling is two steps, sideways and then down; the sideways step alone has value 0 (the mirror state) and S7 refuses it; no pair sees the descent that would follow.
- By accident, a third: a seed put into (31,68), which is wall, came out in (31,67) beside the splash bead of (30,67), and the bead of 124 then shared with it to 68 and 72. A bead on a dry ledge spreads as soon as its neighbour holds a particle of its key.
- So the step is the settle stage's own grain, in two forms: a share cannot found its receiver, and a whole particle's sideways move is valued without the fall that would follow it. It is no effect of the pressure laws: it is the same under the full package and under the candidate. The remedy, if the owner wants one, is in the settle stage (the amendment's risk 27), not in S19 to S23.

### The candidate over the gate sets (arm_v256890/, arm_v25690/; gates_v256890.log, gates_v25690.log; every set but width; no script error, no job cut)

| | full package 256789 (S23) | candidate 256890 (borne) | candidate 25690 (no borne clause) |
| --- | --- | --- | --- |
| gate lines, FAIL | 93, 2 | 98, 4 | 98, 4 |
| H8 game | laid_scaled and poured | poured alone | poured alone |
| H4 odd | sealed | sealed | sealed |
| K8 pours2 (sorted within 30, asleep within 100) | PASS: mw +21 / +63, wm +25 / +77 | **FAIL**: mw +25 / +72, wm +23 / **+128** | **FAIL**: mw +23 / +75, wm **+33** / +73 |
| K9 sink | PASS, every scene on its derived count | **FAIL**: mercury in oil 1 991 substeps of 1 221; water in mercury 267 of 266 (inside the window); the rest on their counts | the same |
| K1 family, within 50 | 58 of 58 | 57 (a3:5) | 57 (a3:5) |
| K3 under a sixteenth | 66 of 66 | 65 (a8) | 65 (a8) |
| K7 landing speed | 85 248 | 85 248 | 85 248 |
| K1 pours, K1 slack, K1 outside, K4, K5, H1 to H3, H5 to H7 | PASS | PASS | PASS |

- So the candidate is not a clean replacement: it loses K8 in `pour2:wm` (by 28 ticks of sleep, or by 3 ticks of sorting without the borne clause) and K9 in one scene.
- K9's cause, traced a tick at a time (sink_trace.gd; sink_trace_mercury_in_oil_v0.log and _v256890.log): as built the tracer stands still between its paced steps (velocity 0, 0; the cells above, at and under it read 5 147, 8 108, 11 108: oil's own profile), so the pace alone sinks it, as the design's 6.1 means. Under the candidate its cell carries its true weight to the pressure (9 966 against 4 939 above), the tracer keeps a velocity of 3 000 to 5 000 q a substep down and some hundreds sideways, wanders a column, and its credit is spent out of step: row 39 at tick 29 against row 40. The lower-cell weight gives back to the pressure a push on a dense minority that the design took away with stage 13b's. That is a conflict with the design's sinking model, not a detail.
- The borne clause, with and without, under the candidate: the same gates but for which clause of K8 is lost. No measured reason for it has been found in this round; its reason is the argument alone (liquid in free fall bears on nothing).

### Check 1 closed: the vessel and the width set's gates (width_v256789/width__width_vessel.log, gates_width_v256789.log)

- `width:vessel` under the full package: no script error, at rest at tick 244, 60 ticks after its stop at 184 (as built 378, 194 after); spread 102 501 q over 92 columns (131 414 as built); a fixed point; no wake after the first sleep; 6 423 s of one process against 10 691.
- The width set's gates: H1 to H5 PASS with 15 of 17 scenes at rest (as built 1 of 17, the vessel alone; the gates count scenes at rest and do not require one). Not at rest when their runs end: the 64 and 90 boxes of oil (the share tail on a wide pool, the design's risk 2).
- The set is one liquid, where S23 and variant 0 both equal the weight in force, so these figures are S19 + S20 + S22's.

### The fallback measured: S19 + S20 + S22 with no change of any face's weight (arm_v25689/, gates_v25689.log)

- 98 gate lines, 5 FAIL, no script error, no job cut: K1 family (56 of 58 at rest, 50 within 50 ticks), **K4 family (2 scenes end unsorted, the worst column 53 812 q: gen:2:6:8:2, gen:2:6:11:4)**, K3 (63 of 66 under a sixteenth), H8 (`game:laid_scaled` and `game:poured`; `game:poured` ends with 85 particles moving and 17 443 q unsorted in 3 columns), H4 (`odd:sealed`). K8 and K9 PASS (the pours +24 / +80 and +27 / +54; every sink scene on its derived count), K7 85 248, K1 pours, slack, outside PASS apart from the family; `lay:4:m` at rest at 121 (197 under S19 + S20; 26 under either face-weight change).
- So S22 without a change of the two-liquid face is worse than S19 + S20 alone (4 FAIL, none of them K4): the pressing film under half a cell makes the step to a FLUID cap of another liquid larger where it meets one, not smaller.

### All the packages beside each other (gate lines that fail; the width set is counted where it was run)

| package | FAIL | which | outside the gates |
| --- | --- | --- | --- |
| as built (arm M1) | 6 of 103 | H7; K1 slack; K1 outside; K8; H8; H4 sealed | |
| S19 + S20 | 4 of 93 | K1 family by one; K8 (mw sorted +40); H8 (poured never rests); H4 sealed | |
| S19 + S20 + S22 | 5 of 98 | K1 family; K4 family; K3; H8 (both scenes); H4 sealed | one liquid: as the next row |
| S19 + S20 + S22 + S23 (the amendment as drafted) | 2 of 93, and the width set's 5 PASS | H8 (the clauses C12 and C13 re-word); H4 sealed (C14) | **a film with a dry edge on a denser liquid churns without end** (film_*.log); the vessel asleep 60 ticks after its stop (194 as built), 14 of 16 boxes at rest, the deep column at rest from 102 |
| S19 + S20 + S22 + the lower-cell weight (variant 0) | 4 of 98 | H8 (poured: C12, C13); H4 sealed (C14); K8 (wm asleep +128); K9 (mercury in oil 1 991 of 1 221) | the film scenes rest as built |

No package is clean. What is left is one rule: the weight of a vertical face between two FLUID cells of different density. As built (the mean of the two inv_rho) it is the root of the two-liquid failures; S23 carries it into the film and breaks the film with a dry edge; the lower-cell weight mends the hydrostatics and gives the pressure a push on a dense minority, which the design had taken away, so the pace is no longer alone.

## The round on the two-liquid face (the owner's "option 1", 2026-12-14 from 15:50; rulings R217, R218)

The pass line is R218's. The scratch switches are in variant0_and_trace.diff (variant 0, DIAG_V0D, the trace hook).

### Candidate 1: the lower cell's weight on a vertical face between two FLUID cells of different leading substances; the mean in force within one medium (DIAG_V0D=1 with 256890)

- Why: variant 0 lost K9 because a dense minority's cell took its true weight to the pressure and the tracer no longer stood still between its paced steps. Within one medium the law in force leaves it at rest; the hydrostatics were wrong only where one medium lies on another.
- The four film scenes (film_<l>_<r>_v256890d.log): asleep from 18, 6, 1 and 9, the ticks as built; the mercury never moves in any (largest mercury u face 46, 69, 23, 88 q).
- The sink tracer in oil (sink_trace_mercury_in_oil_v256890d.log): velocity 0, 0 between its paced steps as under the laws as built; row 41 at tick 29 (40 as built, 39 under variant 0).
- The gate sets: arm_c1/, gates_c1.log (started 15:55).
- The gate sets under candidate 1 (arm_c1/, gates_c1.log; the arm ran 16:00 to 16:20, eight processes, no script error, no job cut): **98 gate lines, 2 FAIL**: H8 (`game:poured` alone: "the run does not end at rest (particles moving at the end 0)" and "a 64th of water in row 69 under a 64th of mercury in row 68", the two clauses C12 and C13 re-word) and H4 (`odd:sealed`, C14). K8 PASS (mw sorted +22 asleep +69; wm +26 / +56), K9 PASS (every scene on its derived count; water in mercury 267 of 266, inside the window), K1 family 58 of 58 within 50, K4 58 of 58, K3 65 of 66 (a8), K7 85 248, K1 pours, slack, outside PASS (`lay:4:m` at rest at 26).
- `game:poured` at its 90th tick: spread 64 279 q over 33 columns (171 086 under variant 0, 250 622 under S19 + S20 + S22), no beads (349 720 under variant 0), flat from tick 71, nothing moving.
- Films of other pairs (film_<l>_<r>_<lower>_<film>_{asbuilt,c1}.log; 0|3, 0|4 and 1|3 eighths; oil on water, water on acid, oil on mercury): candidate 1 is asleep at the tick of the laws as built in eight of nine and earlier in the ninth (oil 0|4 on mercury: 23 against 63, where as built throws the mercury at 24 399 q); the lower liquid's fastest particle is 0 or under the laws' as built in every one.

### The state no gate scene holds: an interface row whose cells lead differently (mix_trace.gd, run_mix.sh; ruling R219)

- By reading (stage_mass.gd, stage_buoyancy.gd): R24 loads a supported minority particle as its cell's leading substance, and both halves of an interface cell are supported, so a resting interface row is weighed by its leaders: 49 percent mercury reads as water, 51 percent as mercury. Two such columns differ, as built, by 0.862 g = 2 824 q at the interface row and by 12.5 g = 40 950 q in the mercury row under it; under candidate 1 or variant 0 by 12.5 g in both. No hydrostatic state exists for such a row under any face rule tried.
- Measured as built on 3|5 eighths in halves (the first, sequential run, stopped at tick 129 to run the set in parallel; its log replaced by the parallel run's): still churning at tick 129, 323 particles with a velocity, the largest u face 2 773 to 9 571 q, 210 031 q of mercury above the interface row, the row's leaders flipping tick by tick ("uuuuuuLLuuuuuLLL" at 129). So the laws as built do not rest this state: it is a defect in force, not one a candidate adds.
- The matrix (mix_<a>_<b>_<pattern>_{asbuilt,c1,v0,c2a}.log; 150 ticks; "sleep" is the first tick of the last run of wholly skipped ticks, -1 for none; "above" is the mercury above the interface row at the end; "spread" the difference between the fullest and the emptiest column of mercury at the end, of 262 144 q laid for 3|5):

| scene | as built | candidate 1 | variant 0 | candidate 2 (DIAG_MASS=a on variant 0) |
| --- | --- | --- | --- | --- |
| 3\|5 in halves | never; 320 with a velocity; above 289 547 q; spread 101 276 | never; 344; above 178 789; spread 54 375 | never; 369; above 379 181; spread 87 643 | **asleep from 18**; above 0; spread 27 888; largest u face 478 |
| 3\|5 alternate | never; 367; above 614 532; spread 85 162 | never; 389; above 608 282; spread 443 658 | never; 341; above 771 595; spread 147 175 | **asleep from 8**; above 0; spread 27 214; u 319 |
| 1\|7 in halves | never; 267; above 233 370; spread 80 192 | never; 346; above 537 932; spread 138 604 | never; 307; above 506 155; spread 70 764 | **asleep from 20**; above 0; spread 15 934; u 18 217 while it levels |
| 4\|4 | asleep from 1 | 1 | 1 | 1 |
| 4\|5 alternate | asleep from 2 (the row all mercury-led) | 3 | 3 | 2 |

- So the reading is measured: with the leaders of an interface row mixed, the laws as built, candidate 1 and variant 0 never rest (no face rule cures it), and the mass rule does: under candidate 2 the row rests with its leaders still mixed ("uuuuuuuuLLLLLLLL") and the mercury level to 0.027 of a cell. Candidate 1 fails R219's pass line.
- Two causes, then, in the two-liquid pressure, each with its own measured scene: (C1) the face rule (the mean of the two inv_rho under-reads a dense cell under a light one, so a column under a FLUID cap and one beside it under AIR disagree: the pours, `lay:4:m`, `game:poured`); (C2) the mass rule R24 (a stacked minority weighed as its cell's leader, so a row with mixed leaders has no hydrostatic state: the mix scenes).

### Candidate 2 (ruling R220; scratch copy tree2, candidate2_mass.diff): the lower cell's weight on every vertical FLUID|FLUID face, and a liquid or sediment minority particle loads as itself where a layer of liquid holds it, as the medium where an obstacle holds it or nothing does

- Film scenes (film_*_c2a.log): 1|3, 0|3, 0|1, 0|4 of water on mercury asleep from 18, 6, 1, 9 (the ticks as built), the mercury still (largest u face 46, 69, 23, 88); oil 0|4 on water 23, oil 0|4 on mercury 23 (63 as built), water 0|4 on acid 9.
- The sink tracers (sink_trace_*_c2a.log): mercury in oil stands at 0, 0 between its paced steps, row 41 at tick 29; water in mercury at the top by tick 29.
- `game:poured` to 150 ticks under candidate 1, for comparison (layer_poured_c1.log): at rest from 99, last moving tick 64, spread 50 973 q.
- The gate sets under candidate 2: arm_c2a/, gates_c2a.log (started 16:42).

- Candidate 2's gates (arm_c2a/, gates_c2a.log; 16:42 to 17:22, no script error, no job cut): **98 lines, 5 FAIL**: K8 (`pour2:mw` never sorted and never asleep, 362 moving at tick 489, 289 250 q unsorted in 12 columns; `pour2:wm` sorted +31 asleep +122), K1 and K4 family (`a3:5` never at rest, 67 moving, a 21 808 q particle unsorted), H8 (`game:poured`, the two re-worded clauses), H4 (`odd:sealed`). K9 PASS (every scene on its count), K3 64 of 66, outside 8 of 8. Candidate 2 fails.
- Its other scenes (mix_round2.out): a lone bead of 1 or 2 eighths of mercury on a full mercury layer rests under candidate 2 (from 35 and 26; as built from 1); 3|5 in halves rests from 18 with the mass rule under any face rule that reads no leader (the mean in force, m_a; variant 0, c2a and c2b) and never under candidate 1's face rule with it (c1_a: 163 with a velocity at 150); acid under water and water under oil rest as built too (25, 48): the churn needs mercury's density ratio.

### Which part of candidate 2 breaks the pours: `a3:5` under each face rule and mass rule (scene_a3_5_<face>_<mass>.log; run_scene.sh, then run2.sh)

`a3:5` is half a cell of mercury laid on the floor and water poured on it: the interface lies in the floor row at about half. Labels: face m (the mean in force), c1 (candidate 1), v0 (the lower cell's weight); mass r (R24 in force), a (held by a layer: itself; by an obstacle or by nothing: the medium), b (by an obstacle: the medium; else itself), u (the medium always), t (itself always), z (held by anything: itself; by nothing: the medium).

| | at rest | sorted from |
| --- | --- | --- |
| c1_r (candidate 1) | 63 | 56 |
| v0_r (variant 0) | at rest, not within 50 of the stop | |
| c1_u, v0_u | 190 | 181 |
| c1_a, c1_b, m_a, v0_a (candidate 2), v0_b | never (67 to 90 moving at tick 300) | |
| **v0_t** | **39** | 29 |
| **v0_z** | **46** | 39 |

- The cells at tick 120 (cell_dump.gd; cells_a3_5_c1_r.log, cells_a3_5_c1_b.log). Under candidate 1 the scene rests with every floor cell full and led by water by a margin of a hundredth of a cell (water 512 to 518 of 1024, mercury 504 to 510), so R24 weighs them all as water: it rests because the leaders happen to agree. Under mass b the floor row reads rho 1 048 576 where water leads (the mercury, held by the floor, loads as the medium) and 7.6 million where mercury leads (the water, held under the water above, loads as itself), cell beside cell, and the u faces between them run at 2 300 to 7 700 q: candidate 2's exception for a particle the floor holds is itself a leader flip. With no exception (t, z) the scene rests sooner than under any other law.
- So a held minority must load as itself whatever holds it, and then the face rule must read no leader (variant 0; the mean in force also reads none but keeps cause C1).

### Candidate 3 (ruling R222; tree2, DIAG_MASS=z on variant 0): each cell reads the pressure above it plus its own weight; a liquid or sediment minority particle loads its cell as itself wherever anything holds it (a layer, afloat, or an obstacle), and as the medium only while nothing holds it (the pace carries it)

- The sub-choice, on the quick scenes: with the unheld particle loading as itself (t) the sink tracer in oil is pushed again (velocity -2 336, 4 533 at tick 6: variant 0's K9 loss); loading as the medium (z) it stands at 0, 0 and is at row 41 at tick 29. z is candidate 3.
- Its awkward states (mix_*_v0_z.log, film_*_v0_z.log; "as built" beside it where run):

| scene | candidate 3 | as built |
| --- | --- | --- |
| 3\|5 halves; 3\|5 alternate; 1\|7 halves; 4\|4; 4\|5 alternate | asleep from 18; 8; 20; 1; 2 | never; never; never; 1; 2 |
| 3\|5 halves, the interface row on the floor (base 0) | 18 | 18 |
| 3\|5 halves, the interface row at the free surface (caps 0) | 18 | **never** (314 with a velocity, u 18 514) |
| 3\|5 halves on the floor at the free surface | 18 | |
| 4\|5 alternate on the floor | 2 | |
| a lone bead of 1 eighth on a full mercury layer; of 2 eighths | 35; 26 | 1 |
| a lone drop of 1 eighth on the floor under water | 24 | 1 |
| 3\|5 halves of water under oil; acid under water | 48; 25 | 48; 25 |
| 3\|5 halves of mercury under oil | 48 | **never** (359 with a velocity) |
| films of water on mercury 1\|3, 0\|3, 0\|1, 0\|4 | 18, 6, 1, 9, the mercury still | 18, 6, 1, 9 |
| films 0\|4: oil on water, oil on mercury, water on acid | 23, 23, 9 | 23, 63, 9 |
| the sink tracers: mercury in oil, water in mercury | at 0, 0 between steps | |

- The one cost seen: a lone bead on a layer, or a lone drop on the floor, takes 24 to 35 ticks to sleep where the laws in force take 1 (the largest u face 1 465 to 1 799 q meanwhile); nothing leaves its row and the bead stays a bead.
- The gate sets: arm_c3/, gates_c3.log (started 17:44).
- Candidate 3's gates (arm_c3/, gates_c3.log; 17:39 to 18:05, no script error, no job cut): **98 lines, 2 FAIL**: H8 (`game:poured`, the layering clause alone: the run now ends at rest inside its 90 ticks, spread 33 753 q, no beads) and H4 (`odd:sealed`). K8 PASS (mw sorted +16 asleep +52; wm +21 / +44: the best of any package), K9 PASS (every scene on its count), K1 family 58 of 58 within 50, K4 58 of 58, K3 65 of 66 (a8), K7 85 248, K1 pours, slack, outside, K5, H3 heap PASS.
- The large beads (mix_round3.out; one particle of 262 144 q, the largest size, unless said):

| scene | candidate 3 | as built |
| --- | --- | --- |
| a quarter-cell bead on a full mercury layer under water | asleep from 94 (u to 6 360; it shares into the layer, spread 67 501 at the end) | 1 |
| **a quarter-cell drop on the floor under water** | **never in 150 ticks** (26 with a velocity, the drop out of its row at the end) | (1 for an eighth) |
| a drop of 200 000 q on the floor, nothing above its row | asleep from 148 | |
| a quarter-cell bead of mercury on mercury under oil | 73 | |
| 3 eighths in one cell on the layer | 27 | |
| 5 eighths in one cell on the layer | 128 | 1 |

- So candidate 3 has one measured regression, and it is R24's own case: a lone drop too large for the rest threshold (an eighth rests, its standing u face 547 to 563 q against REST_SPEED_Q 655; a quarter does not) is pushed about by its own weight, since nothing can level it (a share needs a receiver). The sideways push is over-read: the cell reads the pressure at its bottom over its whole height, where a layer of depth a presses sideways over that depth only.

### Candidate 3q (ruling R223; tree2, DIAG_MASS=q on variant 0; `_run_q` in candidate2_mass.diff): the cell's density is the sideways thrust of its contents taken as stratified

- The law: the cell's liquid and sediment lie in slabs by density, heaviest lowest; slab i spans the heights b_i to t_i, fractions of the cell's liquid; rho = sum of rho_i * (t_i^2 - b_i^2). One substance alone: its density_q exactly, the law in force bit for bit. A denser layer of depth a under a lighter liquid: rho_light + (rho_heavy - rho_light) * a^2. A particle nothing holds counts in its cell's leading slab (candidate 3's clause, kept for K9). Gas as in force.
- Where the square comes from: the solver's convention is that a cell reads the pressure at its bottom and presses sideways with it over its whole height, which for a cell of one liquid is twice its mean head. A layer of depth a presses sideways over that depth only; its mean excess head over the cell's height is (rho_heavy - rho_light) * a^2 / 2, and twice that is the term. Candidate 3 read the bottom pressure of the stratified cell (linear in a), which over-reads the sideways push of a thin layer by 2 / a: eight times for a quarter-cell drop.
- The first scenes (18:10) and the rest (mix_round4.out, 18:20), every one without a script error:

| scene | candidate 3q | candidate 3 | as built |
| --- | --- | --- | --- |
| `a3:5` | at rest 48, sorted from 42 | 46, 39 | 63, 56 (candidate 1) |
| 3\|5 halves; alternate; 1\|7 halves; 4\|4; 4\|5 alternate | asleep from 18; 8; 24; 1; 2 | 18; 8; 20; 1; 2 | never; never; never; 1; 2 |
| 1\|3 halves; 5\|7 halves (the leaders agree) | 18; 18 | | 18; 18 |
| 0\|8 halves (a step of a whole cell) | 28, spread 27 991 | 32 | **never** |
| 3\|5 halves on the floor; at the free surface; both | 18; 18; 18 | 18; 18; 18 | 18; never; |
| 4\|5 alternate on the floor; an eighth's drop on the floor | 2; 1 | 2; 24 | ; 1 |
| a bead of 1, 2, 3 eighths on a full layer | 1; 1; 2 | 35; 26; 27 | 1 |
| **a quarter-cell drop on the floor under water** | **1** (largest u face 359) | never | |
| a quarter-cell bead on the layer; under oil | 4; 8 | 94; 73 | 1 |
| a drop of 200 000 q on the floor with nothing above its row | 2 | 148 | |
| 5 and 7 eighths in one cell on the layer (they slump at once) | 3; 3 | 128 | 1 |
| 3\|5 halves: water under oil; acid under water; mercury under oil | 48; 25; 48 | 48; 25; 48 | 48; 25; never |
| films of water on mercury 1\|3, 0\|3, 0\|1, 0\|4 | 18, 6, 1, 9, the mercury still | the same | the same |
| films 0\|4: oil on water, oil on mercury, water on acid | 23, 23, 9 | the same | 23, 63, 9 |
| the sink tracers in oil and in mercury | at 0, 0 between steps | the same | |

- So 3q keeps what candidate 3 gained (every row with mixed leaders rests) and gives back what it lost (a lone drop or bead of any size sleeps in 1 to 8 ticks).
- The gate sets: arm_c3q/, gates_c3q.log (started 18:21).
- Candidate 3q's gates (arm_c3q/, gates_c3q.log; 18:21 to 18:39, no script error, no job cut): **98 lines, 2 FAIL**: H8 (`game:poured`: the rest clause, nothing moving at its 90th tick, and the layering clause) and H4 (`odd:sealed`). K8 PASS (mw sorted +15 asleep +47; **wm sorted +23 asleep +96, four ticks inside the bound of 100**), K9 PASS (every scene on its count; water in mercury 267 of 266), K1 family 58 of 58 within 50, K4 58 of 58, **K3 66 of 66**, K7 85 248, H7, H3 heap, K1 pours, slack, outside, K5 PASS; `lay:4:m` at rest at 26, `t3:1` (three liquids) at 26.
- One liquid is untouched by the choice of face rule and mass rule: the final hashes of `pours`, `slack`, `eruption`, `heap`, `sliver` and `trap` are the same in arm_v256890, arm_c1, arm_c3 and arm_c3q.

### The round beside itself (every set but width; gate lines that fail; the hand-built scenes)

| package | FAIL | the two-liquid pours (K8: sorted, asleep after the stop) | rows with mixed leaders | lone beads and drops | films with a dry edge |
| --- | --- | --- | --- | --- | --- |
| as built | 6 of 103 | FAIL | never rest (mercury) | 1 tick | rest |
| the amendment as drafted (S23) | 2 of 93 | +21 / +63, +25 / +77 | not run | not run | **churn without end** |
| variant 0 (the lower cell's weight, R24) | 4 of 98 (K8, K9) | FAIL | never rest | | rest |
| candidate 1 (that weight between unlike leaders only, R24) | 2 of 98 | +22 / +69, +26 / +56 | **never rest** | (as built) | rest |
| candidate 2 (variant 0; held by a layer: itself; by the floor or nothing: the medium) | 5 of 98 (K8, K1, K4) | mw never | rest | 26 to 35 ticks | rest |
| candidate 3 (variant 0; held by anything: itself; by nothing: the medium) | 2 of 98 | +16 / +52, +21 / +44 | rest | an eighth 24 to 35; **a quarter on the floor never** | rest |
| **candidate 3q** (variant 0; the stratified cell's thrust; held by nothing: the leading slab) | 2 of 98 | +15 / +47, +23 / +96 | rest | 1 to 8 ticks, any size | rest |

The two lines every candidate from 1 on still fails are the ones the amendment's C12 to C14 re-word (the game-size pour's rest and layering clauses, the sealed box).
- `game:poured` run on to 150 ticks under 3q (layer_poured_c3q.log): **at rest from tick 105** (65 after the stop; C13's window is 100), the last tick with a moving particle 68, no column unsorted, no beads, spread 51 913 q. The interface at rest: row 68 holds 364 290 q of mercury, at most 34 768 q a cell (17 cells), and row 69 holds 357 487 q of water, at most 41 874 q a cell (12 cells): a thirtieth to a twenty-fifth of a cell. Under the drafted amendment the same pool slept with 807 544 q of mercury in row 68 at 64 094 to 71 662 q a cell and a step of an eighth between neighbours (8.1). The old clause (a 64th, 16 384 q) is still unmet; C12's re-worded clause is met (largest particles 221 551 and 137 138 q).
- Why `pour2:wm` sleeps later under 3q than under candidate 3 (+96 against +44; by reading the per-tick lines, not isolated by a run): in both the last particle stops by tick 178; the top surface's spread is then 234 263 q under 3q against 83 666 q, and what follows is the share tail (risk 2), about 2 000 to 3 000 q of spread a tick, ending at 78 669 q. The thrust of a thin heavy layer is the square of its depth where candidate 3's was the depth, so the pressure levels a thin layer less hard and leaves more to the shares. `pour2:mw` is the same under both (+47, +52); `game:poured` rests 65 ticks after its stop under 3q and inside its 90-tick run under candidate 3.
- The mirror of the floor drop, a water bead held under a lid inside mercury (MIX_LID=1, one and two eighths; `mix_*_caps0_lid_*.log`): asleep from tick 1 as built, under candidate 3 and under 3q, the largest u face 0 to 3 q. A lid's reaction balances a density difference in the row under it, where a floor's does not (a cell reads the pressure at its bottom), so only the floor's side needed the thrust.
- The width set under 3q (width_c3q/, 18:40 to 18:58; the sixteen boxes, the vessel not rerun): every final hash the same as under S19 + S20 + S22 alone (width_v256789/), box for box; no script error. One liquid is untouched by the two-liquid laws there too.
- Round 5 (mix_round5.out, round5.sh; one process at a time):

| scene | candidate 3q | as built |
| --- | --- | --- |
| a water dimple of one and of two eighths in a full mercury row under water; of one eighth at the free surface | asleep from 1 (u 181 to 361) | 1 |
| sand (laid as sediment) 3\|5 halves under water | 71 | 39 |
| **iron filings (sediment, 7.87) 3\|5 halves under water** | 71 | **never** (298 with a velocity, 392 610 q above the row) |
| a quarter-cell grain of sand, of iron filings, on the floor; of iron filings on its layer | 1 | 1 |
| a step of a whole cell (0\|8 halves): mercury under oil | 67 | **never** |

- **A step between weakly different liquids sleeps stepped, under every law alike** (mix_round6.out): acid under water 0\|8 ends with column 1 holding no acid in the interface row beside fifteen columns at 533 to 558 of 1 024; water under oil 0\|8 with two columns at 0, two full and twelve at about a half; acid under water 0\|4 with six columns at 0 beside ten at 0.4 of a cell. The end rows are the same number for number as built, under candidate 1, candidate 3 and 3q: the pressure never moves these (the largest u face 110 to 570 q, under the rest speed), and it is the settle stage's grain of check 5 (a share cannot found its receiver; a whole particle's sideways move at a level is worth nothing). Not this round's, and not new, but starker than the pours showed: with mercury the pressure's flow carries the liquid into every column first.
- The unit suite on the scratch copy with the package on (unit_suite_v0_p.log, against unit_suite_asbuilt_tree3.log; 967 tests): 64 fail with the switches off (Task 14's pins not yet taken) and 72 with them on. The nine that the package adds are all pins or hand derivations that move with the laws: `gradient_variable_density` (S24), `normalise_dominant_substance` and `buoyancy_range_bound` (S19), `normalise_two_fills_bubble` (S25's unheld clause), `twin_pool_rests`, `twin_layered_pool_rests`, `twin_thin_light_layer_rests`, `layered_pool_at_rest_stays_at_rest` (each still rests and stays sorted; the substep of rest and the hash move), `tick_ash_onto_pool_lies_as_powder` (one more tick to rest). `rest_gas_painted_into_a_resting_cell` fails as built and passes under the package. The two tests of C17 end as C17 words them (the bed: all the ash afloat, the floor cells full of water to the dead band; the pile: 913 791 q of ash at rest as powder and 134 785 q afloat).
- The rounding the amendment writes (R224; tree3, DIAG_MASS=p; candidate3q_mass_tree3.diff): a slab's weight is the difference of the floored squares, `(ht * ht >> 20) - (hb * hb >> 20)`, so the weights of a cell sum to FRAC_ONE exactly and rho_eff is never under its lightest slab's density (the scratch form `(ht * ht - hb * hb) >> 20` may lose a quantum a slab, and stage 8's word then leans on a density edge two above the table's). Quick scenes: `a3:5` at rest 50, sorted from 43 (48, 42 under q); the quarter drop on the floor 1; 3\|5 halves 18. Its gate arm: arm_c3p/, gates_c3p.log (started 19:05).
- Under the amendment's rounding (tree3, mass p), the two game-size scenes run on (layer_laid_v0_p.log, layer_poured_v0_p.log): `game:laid_scaled` at rest from tick 95, the last particle moving at tick 15, **the interface one row to the quantum** (row 69 full of mercury in all 23 cells, no mercury above, no water in or under it; under the drafted amendment 95 320 q above and 58 407 q of water in the row). `game:poured` to 160 ticks: at rest from tick 117 (77 after the stop), the last particle moving at 72, row 68 holding 187 589 q of mercury at most 25 391 q a cell, row 69 holding 144 476 q of water at most 17 860 q a cell, largest particles 227 605 and 141 951 q. (Under the first rounding: at rest from 105, 364 290 q at most 34 768 and 357 487 q at most 41 874.) The two roundings differ in the pour's details as two runs of a chaotic pour do.
- Pressures at rest read from cells (cells_thin_*_v0_q.log, cells_thin_6_m_asbuilt.log): mercury under a quarter-cell water film 45 865 (by the laws 44 230 + 1 638); under a three-quarter film, a FLUID cell at 3 271, 47 499; as built under the same FLUID film 9 378. The mercury's pressure now rises with the film over it.
- The quarter-cell drop on the floor under the laws as built, under candidate 1 and under S19 + S20 + S22 with the pressure as built (mix_round7.out): asleep from tick 1 in each (R24).
- Checked by arithmetic (python, the integer formulas): mercury under water by eighths reads 1 253 376, 1 867 776, 2 891 776, 4 325 376, 6 168 576, 8 421 376, 11 083 776; the first rounding's weights fall up to 5 q short of FRAC_ONE in 20 000 random cells and read a cell of density 131 as 130; the amendment's rounding sums to FRAC_ONE in every one.

### The law in the amendment's rounding over the gate sets (arm_c3p/, gates_c3p.log; 19:04 to 19:27, no script error, no job cut)

- **98 lines, 3 FAIL**: H8 (`game:poured`: the rest clause inside its 90-tick run and the layering clause, both as the design words them), H4 (`odd:sealed`), and **K8: `pour2:wm` sorted +24, asleep +110 against 100** (`pour2:mw` sorted +14, asleep +42). Everything else as under the first rounding: K9 every scene on its count, K1 family 58 of 58 within 50, K4 58 of 58, K3 66 of 66, K7 85 248, H7, heap, pours (+25, +35), slack (15), outside 8 of 8 (`lay:4:m` 26).
- So the law meets K8's sleep clause in one rounding by four ticks and misses it in the other by ten: it does not hold that bound. The two forms differ by at most a few parts in a million of a slab's weight.
- What the 110 ticks are (the per-tick lines of pours2__pour2_wm.log in each arm; stop at tick 147):

| form | last tick with a moving particle | the surface's spread at the first still tick | asleep after the stop | spread at rest |
| --- | --- | --- | --- | --- |
| candidate 1 | 176 | 165 361 q | +56 | 43 920 q |
| candidate 3 | 172 | 89 794 q | +44 | 55 022 q |
| S25, the first rounding | 175 | 226 855 q | +96 | 78 669 q |
| S25, the amendment's rounding | 177 | 275 352 q | +110 | 78 884 q |

  In every form the last particle with a velocity stops 25 to 30 ticks after the stop. From there no particle moves and the surface is levelled by shares alone, about 4 000 q of spread a tick falling to about 1 100: the share tail of the design's risk 2. Under S25 the pour is left rougher when the motion ends, and the tail is that much longer. The miss is the tail's, measured; why the surface is rougher is by reading (the thrust of a thin heavy layer is the square of its depth, so the flow levels it less).
- `game:poured` in the same arm: sorted from tick 69 (29 after its stop), spread 126 406 q at its 90th tick; run on (layer_poured_v0_p.log) at rest from 117.
- The hand-built scenes under the amendment's rounding (mix_round7.out, round7.sh): each as under the first rounding to within three ticks: 3|5 halves 18, alternate 8, 1|7 23, 0|8 31; on the floor, at the free surface, both 18; 1|3 and 5|7 18; 4|4 1; 4|5 alternate 2; mercury under oil 3|5 48, 0|8 65; iron filings and sand 3|5 71; films 18, 6, 1, 9 and oil on mercury 23; the quarter drop on the floor 1, on a layer 4, under oil 8; an eighth on the floor 1; 5 and 7 eighths in a cell 3; the sink tracer at 0, 0.
- Started 19:28, still running as this is written: the vessel (width_vessel_c3p/) and `deep:Water` run on to 220 ticks (deep_water_long_v0_p.log), both under the amendment's rounding.
- K8's history in `pour2:wm`, asleep after the stop (bound 100), each from its gates log: as built (arm M1) +126; S19 + S20 + S22 with the pressure as built +54; S24 with R24 +128; candidate 1 +56; candidate 3 +44; S25 first rounding +96; S25 in the amendment's rounding +110. `pour2:mw`: +72, +80, +72, +69, +52, +47, +42. The last tick with a moving particle in `pour2:mw` (stop 181): 209, 201, 199, 198 under candidate 1, candidate 3 and S25's two roundings.
- Under the amendment's rounding the one-liquid scenes end hash for hash as under the first rounding (pours, slack, heap, trap, sliver, eruption), and `heap`, `trap` and `odd:sealed` hash for hash as arm M1: a cell of one substance has one slab of weight FRAC_ONE in both.
- Round 8 (round8a.sh, round8b.sh; mix_round8a.out, mix_round8b.out; 19:32 to 19:35, no script error): the references and the scenes the amendment's table still lacked. As built: water under oil 3|5 asleep from 48, acid under water 3|5 from 25; the films on mercury 1|3, 0|3, 0|1, 0|4 from 18, 6, 1, 9 (under the film of exactly half a cell the mercury is stirred first, a particle to 3 356 q; under the others it never moves); **3|5 with the row on the floor and at the free surface: never** (26 particles with a velocity at tick 150); the quarter bead under oil on a layer 1; 7 eighths in a cell 2. Under the amendment's rounding: water under oil 3|5 48, acid under water 25, the oil film on water 23, the water film on acid 9, the three dimples 1, the two beads under a lid 1 (largest face 1 and 3 q), the quarter grains of sand and iron filings on the floor 1. So nine of the laid states never rest as built and all rest under S25 in the rounding written.
- Revision 2 of the amendment was written into docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md at 19:36 (status: not yet for approval; a copy in the workspace as diagnosis/amendment-1-revision-2.md). Corrected against the logs while assembling: the as-built rows hold 267 to 367 particles with a velocity at tick 150 (not 389); candidate 1's sort margins are 4 and 8 ticks (sorted +26 and +22 against 30), so "31 ticks to spare" holds of its sleep clause only; the arm of the amendment's rounding started 19:13 by its queue file (the notes above say 19:04 and 19:05).

### The two long runs under the amendment's package, read 21:12 (width_vessel_c3p/, deep_water_long_v0_p.log)

Both under S19 + S20 + S22 + S24 + S25 in the amendment's rounding (`DIAG_VARIANT=256890 DIAG_MASS=p`, tree3), started 19:28; no script error in either, neither cut.

- `width:vessel`: stop 184, at rest at tick 263, 79 ticks after the stop (as built 378, 194 after; the first draft's package 244, 60 after). Spread 90 395 q over 92 columns, 44 reached (as built 131 414, 24 reached; the first draft 102 501, 31 reached). A fixed point, books 0, no wake after the first sleep, live 19 538, 6 205 s of one process (6 423 under the first draft, 10 691 as built). The rows of H1 to H5 it gives read PASS (the gate lines print FAIL only as "incomplete": the sixteen boxes were not rerun in this directory; they end hash for hash as under S19 + S20 + S22, width_c3q/).
- `deep:Water` to tick 220: 2 223 particles moving at tick 60, 467 at 100, 130 at 120; the last moving particle at tick 124; tick 126 ran one substep; asleep from tick 127 and every tick after to 220; books failing 0; live 5 599. Under the first draft's package (deep_water_long_v256789.log): last moving 97, asleep from 102.
- Correction to earlier lines of these notes and of the amendment: the runs named "S19 to S22" for the vessel (width_v256789/) and for the deep column run on (deep_water_long_v256789.log) were made under 256789, which carries switch 7 (S23, since withdrawn). For the sixteen boxes that is no difference (one liquid, no gas: both sides of S23's face hold one `inv_rho`, and the boxes end hash for hash the same under 256890 with the mass law `q`). For the vessel and the deep column it is not known to be none.

### Why a column of water alone ends differently under S24 (face_probe.gd, gas_origin.gd; 21:20 to 21:50)

The question: `deep:Water` holds one liquid and no laid gas, yet arm_v25689 and arm_v256890 (and c1, c3, c3q, c3p) end it at different hashes, where every other one-liquid set ends the same.

- face_probe.gd (scratch, tree3/diag): each substep, the vertical FLUID|FLUID faces whose two cells hold different `inv_rho`, and those whose leaders differ; each tick a hash of every live particle's position, velocity and amount. The first form of it left out the tick's bookkeeping (`L.tick_booked`) and so ran another scene (6 168 particles to the end, at rest by tick 60, no such face at all); those two logs were overwritten by the corrected run and are not on record.
- Corrected, `deep:Water` to tick 62 under 25689 (face_probe_deep_water_m_r_62.log) and under 256890 with `p` (face_probe_deep_water_v0_p_62.log): the particle hashes are the same at ticks 0 to 7 and differ from tick 8. No face of two `inv_rho` before tick 8; from tick 8 on, 60 772 and 70 941 face-substeps of them over 55 ticks. At ticks 8 to 20 the leader is water on both sides of every one (S19 keeps the gas out of the ranking where a cell holds liquid); later a few cells are led by air, FLUID by gas alone over water: 169 face-substeps of two leaders over 16 ticks under 25689, the first at tick 21, and 12 over 6 ticks under 256890 with `p`, the first at tick 29. Those are the faces candidate 1's clause acts on, which is why arm_c1 ends `deep:Water` at a third hash (neither 25689's nor 256890's). The faces of two `inv_rho` are those of cells that hold gas: at tick 8, cell (9,15) `fill_all` 1 045 877 of which liquid 401 626, `rho` 403 436, `inv_rho` 170 335 against 65 536 above and below; cell (10,18) liquid 932 533 of 1 022 447, `rho` 956 473.
- gas_origin.gd (gas_origin_deep_water_v0_p.log): no gas particle at ticks 0 to 7; at tick 8 three particles of substance 1 (air), 734 165 q in all, in cells (9,15) and (10,18); 28 particles and 3 619 245 q by tick 11, some deep in the column ((6,42), (6,55)); 140 particles at tick 30 and 104 at tick 60 by the face probe's count. The column is laid full with the pressure from 0 and settles; where a cell opens, the cell world's air comes in as gas and rises.
- So the amendment's reading stands and is now measured: S24 changes a one-liquid scene only where gas lies in FLUID cells over the liquid, and in `deep` that gas is air drawn in by the column's own settling. `deep:Mercury` likewise ends differently under S24, and the same under candidate 1 as under 25689 (by the arms' final hashes; its faces were not probed).
- Not known: whether the vessel holds gas during its pour (it ends with none), and so whether the 19 ticks between the first draft's 60 and this package's 79 belong to S24 or to S23's leaving. R226 runs the vessel under 25689, under candidate 1 and under 25 to separate them (width_vessel_v25689/, width_vessel_c1/, width_vessel_v25/; started 21:37 in tree3, three processes, `SETTLING_TIMEOUT` 14 400).

### The vessel under every form (R226; width_vessel_v25/, width_vessel_v25689/, width_vessel_c1/; 21:37 to 23:37, tree3, three processes)

No script error in any, none cut; each a fixed point, books 0, no wake after the first sleep; the rows of H1 to H5 each gives read PASS. The stop is tick 184 in all.

| form | switches | at rest (after the stop) | last tick with a moving particle (after the stop) | spread at rest, q (columns reached of 92) | live | seconds |
| --- | --- | --- | --- | --- | --- | --- |
| as built (logs/m1) | none | 378 (+194) | not read | 131 414 (24) | | 10 691 |
| S19 + S20 | 25 | 255 (+71) | 219 (+35) | 147 321 (22) | 19 568 | 6 720 |
| S19 + S20 + S22, the pressure as built | 25689 | 267 (+83) | 206 (+22) | 152 213 (31) | 19 569 | 7 210 |
| candidate 1 | 256890, `DIAG_V0D=1` | 257 (+73) | 216 (+32) | 96 945 (36) | 19 578 | 6 859 |
| the first draft (S19 to S23) | 256789 | 244 (+60) | 218 (+34) | 102 501 (31) | 19 543 | 6 423 |
| the amendment (S19, S20, S22, S24, S25) | 256890, `DIAG_MASS=p` | 263 (+79) | 218 (+34) | 90 395 (44) | 19 538 | 6 205 |

- The `moving` and `nonzero` counts end on the same tick in each of the five scratch runs.
- Every run ends at its own hash, so S22 acts in the vessel (25 against 25689) and so does the face rule, candidate 1's clause among it (25689 against candidate 1 against the amendment). By the deep column's finding that needs cells of another `inv_rho`, which in one liquid is gas; the probe's tick lines do not count gas, so for the vessel this is read, not measured.
- The 19 ticks between the first draft's 60 and the amendment's 79: with S23 taken out and nothing put in, 83; with S24 and S25, 79. The first draft's run was made at midday in the scratch tree of that hour, the others tonight in tree3; the one-liquid pours end hash for hash the same in both, which is the ground for reading the 23 ticks as S23's.
- In every form the last particle stops 22 to 35 ticks after the stop and the 36 to 61 ticks after that are shares alone (risk 2's tail, as in `pour2:wm`). The amendment's form ends with the flattest surface of the six.
- No gate reads the vessel's rest; nothing here bears on the owner's choice.
