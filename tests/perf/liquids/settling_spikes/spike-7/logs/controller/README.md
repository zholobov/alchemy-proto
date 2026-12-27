# The controller's sample re-runs of spike 7 part 1

Run on an independent copy of the worktree (`scratchpad/chk7`: a worktree at `079f573` with `spike-7/spike.diff` applied, which gave the seat's worktree file for file), by `ctl7.sh` through the seat's own `tools/compare_arm.sh`.

Compared with the seat's logs in `logs/R0`, `logs/FX` and `logs/fixtures` on the `CRS`, `CRSE` and `CRSR` lines (the tick lines with the drawn grid, the end state, the row):

| run | R0 | FX |
| --- | --- | --- |
| family@fill:9/16 | the same hash and the same 135 tick lines | the same |
| b:rise:Oil | 301 tick lines, 0 differing | 301, 0 |
| b:dam:Oil | 301, 0 | 301, 0 |
| pours2@pour2:mw | 324, 0 (twin hash -3468778703066853129) | 331, 0 (twin hash 468324443544456268) |
| the 45 fixtures | not run | every FIX line equal |

`ctl7_vessel.sh` ran width:vessel under R0 and FX (part 1's two runs were cut by their job cap); see the section on the vessel below.

# The controller's sample re-runs of spike 7 part 2 (`part2/`)

Run on a second independent copy (`scratchpad/chk8`: a worktree at `079f573` with `spike-7/spike-2.diff` applied, which gave the seat's worktree file for file but for its gates output folder), by `part2/ctl8.sh`, 2026-12-25 00:10 to 00:17. Every run equal to the seat's lines.

| run | result | against the seat's |
| --- | --- | --- |
| a3:5 under R0, R0s, F9, F9s, FX, FXs, FC, FCs | sorted from 43, 34, 42, 35, 52, 128, 180, 61 | the same figures; the tick lines of R0, FX, FXs, FC, FCs equal (151, 159, 238, 286, 167 lines, 0 differing) |
| fill:9/16 under R0 and FX on part 2's law files | 129 tick lines each | equal to my part 1 re-runs: the switches off change nothing |
| fill:9/16 under C1g (`lone,ride`) | the two stranded cells FX draws are not drawn | 129 tick lines, 0 differing |
| pockets:rest:6:2:3 under FX, FX with `lone`, FX with `ride` | script errors 0, 0, and the failed assertion of `div_oriented_i64` | as reported |
| the 53 fixtures with the tick boundary under R0, FX, FC | | 53 FIXT and 53 DRAWN lines each, all equal |

# The full-width vessel under R0 and FX (`vessel/`)

`ctl7_vessel.sh` on `scratchpad/chk7`, 2026-12-24 22:08 to 2026-12-25 00:54 (R0 10 018 s, FX 7 885 s, two Godot processes, the machine loaded). width:vessel is one liquid: water poured into a bowl 92 columns wide until tick 184; each run goes 60 ticks past its held rest. `vessel/verdict_R0_FX.md` is `tools/verdict.py` over the two logs; `vessel/sheet_vessel.png` and `vessel/anim_vessel.gif` are `tools/pictures.py`'s.

FX is worse than the tree on it in A, B and C:

| | R0 | FX |
| --- | --- | --- |
| at rest, from the stop | +79 | +126 |
| drawn-still | +31 | +123 |
| drawn sorted (no air drawn under water) | +16 | +47 |
| motion 0 | +35 | +66 |
| particles moving at the stop, at ticks 196, 204, 216, 232 | 3 312, 2 827, 495, 12, 0 | 6 308, 8 191, 6 391, 3 636, 283 |
| drawn changes in ticks 185 to 214, 215 to 244, 245 to 309 | 368, 3, 0 | 741, 144, 13 |
| flicker (a drawn change later than quiet + 20) | 0 | 5 |
| the end state | flat: top row's largest cell 41 701 q, spread 90 395 q | a strip of 14 thin top cells drawn at the right wall: top row's largest cell 89 415 q, spread 161 977 q |
| live particles at the end | 19 538 | 16 245 |

The rest tick, the spread and the live count are spike 5's figures for F9 on this scene to the q (one liquid: `loudx` does not act). Books exact, no script error, fixed point 1 under both.

## The same scene under FX with `lone` and under C1g (`lone,ride`)

`ctl8_vessel.sh` on `scratchpad/chk8` (`079f573` with `spike-2.diff`), 2026-12-25 00:56 to 03:19 (FX with `lone` 8 221 s, C1g 8 549 s; exit 0, no script error, books exact). In one liquid the arm LU of part 3 (FX with `loudfall`, `lone`, `loudway`) is FX with `lone`: fill:9/16 ends on the same hash under both (`part3/`). The verdicts are `vessel/verdict_R0_FXlone.md`, `verdict_FX_FXlone.md`, `verdict_R0_C1g.md`, `verdict_FX_C1g.md`; `vessel/sheet_vessel_lone.png` shows R0, FX and FX with `lone` side by side, `vessel/anim_vessel_lone.gif` R0 beside FX with `lone`.

| | R0 | FX | FX with `lone` | C1g |
| --- | --- | --- | --- | --- |
| at rest, from the stop | +79 | +126 | +139 | +155 |
| drawn-still | +31 | +123 | +118 | +152 |
| drawn sorted | +16 | +47 | +51 | +49 |
| motion 0 | +35 | +66 | +60 | +58 |
| drawn cell changes in ticks 185 to 214, 215 to 244, 245 to 274, 275 to 304, 305 on | 368, 3, 0, 0, 0 | 741, 144, 8, 4, 1 | 598, 124, 14, 18, 0 | 735, 146, 16, 5, 9 |
| flicker | 0 | 5 | 0 | 0 |
| the end state | flat | a strip: 14 drawn cells over the amount | flat: drawn cells equal the amount; spread 109 710 q | steps 1, 4 drawn cells over the amount; spread 139 687 q |
| live particles at the end | 19 538 | 16 245 | 16 659 | 16 959 |

`lone` takes the strip and the flicker away and leaves the time: the surface is still about 12 s after the pour stops where the tree's is still after 3. On the sheet the bulk looks alike under all three from about tick 216; what goes on changing under the flat arms is a layer one cell high on top of the pool along both walls, which shrinks slowly until about tick 300.

# The controller's sample re-runs of spike 7 part 3 (`part3/`)

`part3/ctl9.sh` on `scratchpad/chk9` (a fresh worktree at `079f573` with `spike-3.diff` applied and imported; every source file equal to the seat's worktree), 2026-12-25 03:02 to 03:10, four lanes, headless. LU is `flat,change,both,paceup,paydue,loudx,loudfall,lone,loudway`; LT is FX with `loudfall`.

| run | what was compared | result |
| --- | --- | --- |
| a3:5 under LU, plain | 133 tick lines against `logs/LU/family.log` | equal; sorted from 26, at rest 32 |
| a3:5 under LU, inputs 3 ticks later | 300 tick lines against `logs/LUs3` | equal; sorted from 35, never asleep, 1 540 q unsorted |
| a3:5 under LT, inputs 2 ticks later | 300 tick lines against `logs/LTs2` | equal; never sorted, 18 789 q unsorted |
| a3:5 under FX, inputs 3 ticks later | 300 tick lines against `logs/FXs3` | equal; never sorted, 37 088 q unsorted |
| fill:9/16 under R0 and under FX | 129 tick lines each against part 1's `logs/R0`, `logs/FX` | equal: with every new switch off R0 is R0 and FX is FX |
| fill:9/16 under LU | against `logs/LU/family.log` | equal |
| fill:9/16 under FX with `lone` | against my own run under LU | equal: in one liquid LU is FX with `lone` |
| the 53 fixtures under LU with the tick boundary | FIXT and DRAWN lines against `logs/fixtures3/LU_boundary.txt` | 53 and 53, equal; no script error |
| the pockets set under LT | 40 rows against `logs/LT/pockets.log` | every end hash equal; 7 script error lines in the same four fixtures (rest:6:2:0, rest:6:2:1, rest:10:1:1, rest:10:2:1), all `LiqViscosity: the Laplacian does not fit a signed word` |
| pockets:rest:6:2:0 under FX | script errors | none |
| pour:Water under LU | 224 tick lines against `logs/LU/pours__pour_Water.log` | equal; stop 60, at rest 123 (+63: gate K1's 50 fails) |
| b:rise:Oil under LU with the boundary | 301 tick lines against `logs/LUb` | equal; asleep at 7, never sorted |

# The controller's runs after spike 7 part 4 (`part4/`)

2026-12-25, 05:59 to 08:04, and three more vessel samples an arm from 08:04 to 10:35 (the last part of this section; it changes the reading of the vessel given just above it). Machine time only, no agent. Every run headless, under `timeout`, without `-d`, through the seat's own `tools/compare_arm.sh`.

The copies: `scratchpad/chk10`, a fresh worktree at `079f573` with `spike-4.diff` applied and imported (import exit 0, no error line; every source file equal to the seat's worktree), and `scratchpad/chk11`, the same with one more change, `part4/tools/chk11_ctl_ticks.diff`: an environment switch `CTL_TICKS` for the run length of the sets `deep` and `pockets` (unset, nothing changes).

The arms: FX = `flat,change,both,paceup,paydue,loudx`; LV = FX + `liqfall,lone,loudway` (part 4's candidate); LW = LV + `rounds4`; LX = LV + `seatshare`; **LZ = LV + `rounds4,seatshare`** (the arm run over the whole ring here); R0 the tree's law. A trailing `s` is the second sample (inputs a tick later).

The queues (`part4/tools/`): `ctl10.sh` with `ctl10_worker.sh` (six workers, 68 jobs, `ctl10/queue.txt.taken`), `ctl11.sh` (four workers, 8 jobs), `ctl12.sh` on chk11 (three workers, 15 jobs), `ctl13.sh` (six workers, 6 jobs). Every job ended with exit 0; no cut file; no line holding `SCRIPT ERROR` outside the pockets named below; books exact in every run (`tools/books.py`: LZ 341 runs, LZs 172, LZb 5, LZshuf 8, the long pockets 80 an arm).

My own small tools, in `part4/tools/`: `ctl_course.py` (the drawn end-state measures at every tick of a scene), `ctl_jolt.py` and `ctl_jolt_ring.py` (the largest one-tick change of net momentum), `ctl_air.py` (drawn cells in the air of a poured bowl; crude: it counts the stream's tail; **withdrawn**, see the five-sample part), and for the five-sample part `ctl_vessel.py` (a vessel run's times in one row), `ctl_spray.py` (bursts of spray), `ctl_plume.py` and `ctl_plume_ring.py` (pale cells inside the body).

## Sample re-runs of part 4's rows: all equal

| run | against | result |
| --- | --- | --- |
| family@fill:9/16 under R0, under FX | `logs/R0`, `logs/FX` | the same end hash: with every switch off R0 is R0 and FX is FX |
| family@a3:5 under LV; the same with the inputs 3 ticks later | `logs/LV`, `logs/LVs3` | equal |
| the 40 pockets under LV | `logs/LV`, `logs/FX` | 40 of 40 end hashes equal to both; no script error (20 ticks a fixture) |
| b:rise:Oil under LW with the boundary | `logs/LWb` | equal: asleep at 114, unsorted 0 |
| w:bowl:32:72 under R0, LV, LX | `logs/BR0`, `logs/BLV`, `logs/BLS` | equal. Motion 0 from +32, +58, +36; last drawn change +26, +49, +30; drawn changes 273, 529, 269 |
| pour:Water under LX | `logs/LX` | equal |
| the 53 fixtures under LZ with the boundary | `logs/fixtures4/LZ_boundary.txt` | the file is identical |

## The whole ring under LZ, two samples (`ctl10/LZ`, `ctl10/LZs`, `ctl10/LZb`, `ctl10/LZshuf`, `ctl10/LZcost`; the tables in `ctl10/tables/`)

Part 4 ran neither switch over the whole ring. Here: the family, the pockets, both pours, both second pours, w:three, w:pour2:Oil:Water, w:idle, both w:second, game, deep, odd, the nine sinks, the four g: scenes, rows, seven bare scenes, outside, heap, flips, order; the second sample on every scene that has inputs.

Against the tree by the two-sample rule (`judge_ring_LZ_R0.md`, 130 scenes):

| | scenes |
| --- | --- |
| later on a drawn time | 0 |
| later, not drawn | 2: rows:drop:oil (at rest 20 for 9), w:three (sorted from 180 and 127 for 28 and 37) |
| end state worse, drawn | 1: deep:Water, by the last tick of a 60-tick run that ends while 1 488 to 2 257 particles move in every arm (the longer run is below) |
| end state worse in q | 1: w:idle (spread 60 953 q for 41 706) |
| stillness worse | 0 |
| sooner on a drawn time | 13 (a3:4, a6, deep:Water, g:poured, game:poured, gen:1:11:8:2, gen:1:3:8:4, gen:1:6:8:2, gen:2:6:11:2, odd:three, pour2:wm, rows:rec:acid_water, w:second:Mercury) |
| end state better, drawn; in q | 10; 6 |

The totals, first and second sample: stranded drawn cells 2 and 3 for the tree's 27 and 36; scene-ticks with a denser liquid drawn over a lighter 610 and 359 for 1 528 and 1 071; cells that hold liquid and are not drawn 164 (4 048 652 q) and 144 for 106 (2 170 256 q) and 71.

- **The 53 fixtures** (`judge_fixtures_LZ_R0.md`): later 0; later, not drawn, 5 (c:prefix and c:small sorted from 18 for 5; f:three sorted from 210 for 197; f:three_keys never at rest for 2; h:bead_ledge at rest 15 for 3); worse 0; better 7; wrong at the end 2 for the tree's 8; never at rest 1 for 3.
- **The five bare scenes with the boundary** (`judge_bare_LZb_R0.md`): nothing drawn later or worse; b:dam:Oil flicker 0 for the tree's 9, its motion 0 from 68 for 55.
- **G4**: the four order scenes end on one hash plain and with the threads shuffled (two shuffled runs).
- **The gates** (`gates_LZ.txt`, `gates_LZs.txt`): 79 of 81 in the first sample (K1 and K5 on pour:Water, as LV), 44 of 46 in the second (K5 on pour:Water, and **H4 on the pours: one tick, 56, of pour:Water ends with a cell 14.5 % over a cell**; LV has none, the tree none; not drawn).
- **The cost counts** (`ctl10/LZcost/cost/`): poured tick 57, 6 802 counted steps and 220 in the heaviest thread; the one-liquid state 1 162 and 48: LV's figures.
- **In one liquid** LZ is LX and LW is LV: pour:Water in both samples, deep, the deep bowl, on one hash. w:three under LZ ends on LX's hash too.
- **Sudden changes of momentum** (`ctl_jolt_ring.py`, the largest one-tick change of a scene's net momentum after its tick 12): LZ's is over twice the tree's in 2 rows (a3:5 and deep:Water, 162 and 165 for 73 and 80), the tree's over twice LZ's in 23.
- **w:three by switch** (`ctl11/`): sorted from (amounts, not drawn) 118 under LV, 180 under LX, 186 under LW, 180 and 127 under LZ, for the tree's 28 and 37. LX's and LZ's first sample has a flicker of 9 for 0; the second has none.

## The deep column run to its rest (`ctl12/DR0`, `DLV`, `DLZ`; `judge_deep240_*.md`)

deep:Water is a laid scene (no second sample: the shifted run ends on the plain run's hash) and its 60 ticks end before any arm rests. Over the 60 ticks the drawn measures are not worse under LZ than under the tree (`ctl_course.py`: stranded cells in 4 ticks for the tree's 9, steps 1.93 a tick for 1.92); only the last tick's reading is. Run 240 ticks on chk11:

| | R0 | LV | LZ |
| --- | --- | --- | --- |
| drawn-still from | 120 | 134 | 142 |
| at rest | 127 | 141 | 148 |
| drawn sorted from | 102 | 121 | 48 |
| the end | 1 stranded drawn cell | none | none |

So its end is better and its picture is still 2.2 s later (14.2 s for 12.0 s) on its one sample.

## The gas pockets on what is drawn (`ctl10/tables/judge_pockets_*.md`; the long runs in `ctl12/PR0`, `PLV`, `PLZ`)

No part compared the pockets with the tree on anything but the stops (part 3: "nothing else of the pockets was compared").

- **At their 20 ticks**, against `logs/R0p`: every flat arm reads end state worse in 16 or 17 of the 40 and better in 4 or 5 (FX, LV, LW 17 and 4; LX, LZ 16 and 5). LX against LV reads 15 worse and 7 better, so much of it is the scatter of a run cut while it moves.
- **Run 100 ticks** (`ctl12/pockets100_totals.md`):

| | R0 | LV | LZ |
| --- | --- | --- | --- |
| fixtures stopped by the assertion `LiqViscosity: the Laplacian does not fit a signed word` | 2 (rest:10:2:0 at tick 2, rest:10:2:1 at tick 0) | 1 (cold:6:2:5 at tick 37) | 1 (cold:6:2:2 at tick 22) |
| bubbles left in the pool at the end; fixtures with one | 19; 15 | 25; 18 | 23; 17 |
| never drawn-quiet in the 100 ticks | 0 | 1 (rest:6:1:0) | 2 (rest:6:1:0, rest:6:2:3) |
| median drawn-still from; motion 0 from | 13; 18.5 | 15; 20 | 14; 18 |
| drawn changes after tick 50, all fixtures | 533 | 716 | 989 |
| by the judging rule against R0: later, end state worse; sooner, end state better | | 12, 11; 5, 4 | 6, 12; 6, 5 |

  **Part 4's "no pocket stops under the candidate" holds for the 20 ticks only**: over 100 ticks each flat arm stops in one fixture, on the tree's own open bound (B4), where the tree stops in its two. In the two fixtures that never go quiet the mercury stands 6 to 8 drawn cells over its amount with the steam spread through it, and keeps changing (`ctl12/pictures/`); the tree is quiet there from 59 and 17.

## The full-width vessel, two samples an arm (`ctl10/VR0s`, `ctl10/VLZs`; the first samples are `vessel/R0` and part 4's `logs/VLS`)

| run | stop | drawn-still from | motion 0 from | drawn changes after the stop | first asleep |
| --- | --- | --- | --- | --- | --- |
| R0, first (width:vessel) | 184 | +31 | +35 | 371 | +79 |
| R0, second (w:bowl:96:72, inputs a tick later) | 185 | +61 | +28 | 206 | +96 |
| FX, first | 184 | +123 | +66 | 898 | +126 |
| LV (FX with `lone`), first | 184 | +118 | +60 | 754 | +139 |
| LZ (= LX), first (part 4's run) | 184 | +72 | +37 | 348 | +94 |
| LZ, second | 185 | +130 | +38 | 566 | not in its 138 ticks |

- By the two-sample rule LZ's picture is still later than the tree's (its sooner sample +72, the tree's later +61). **With five samples an arm it is not: see the next part.** The body stops moving at about the same time (3.7 and 3.8 s for 2.8 and 3.5 s).
- What changes late is one thing under both laws: the pale layer one cell high on top of the pool (row 38) goes undrawn a cell at a time from its inner edge toward a wall, no particle moving. The tree's second sample does it over 22 cells until +61; LZ's second over 38 cells until +130 (`tools/p4_late.py`).
- **A burst of spray is the tree's own.** Where a bubble reaches the surface a cluster of cells is thrown up to 25 or 30 cells high: in the tree's second sample at ticks 25 and 36, in LZ's second sample at tick 174 (11 ticks before the stop, which is part of why that sample's layer is wider). Neither first sample has one. `ctl_jolt.py`: ticks after tick 12 whose net momentum changes by over 400 (1e9): the tree 0 and 6, LX's first sample 0, LZ's second 4, FX 64, LV 50. `seatshare` takes most of the flat law's jolts away.

The pictures (`ctl10/pictures/`): `sheet_vessel_second_sample_R0_LZ.png`, `anim_vessel_second_sample_R0_LZ.gif`, `grid_vessel_LZs_eruption.png` (ticks 171 to 188), `grid_vessel_R0s_early_splash.png` (ticks 17 to 55), `sheet_vessel_pour_end_*.png`, `sheet_deep_water_R0_LV_LZ_LZs.png`, two pocket sheets.

## The full-width vessel, five samples an arm (`ctl13/`; 08:04 to 10:35)

`tools/ctl13.sh`, six workers on `scratchpad/chk10`: `w:bowl:96:72` with the inputs 2, 3 and 4 ticks later (`SPK_SHIFT`), under the tree's law (`VR0s2`, `VR0s3`, `VR0s4`) and under LZ (`VLZs2`, `VLZs3`, `VLZs4`), 200 ticks after the stop (`P4_AFTER=200`). Every job exit 0, no script error line, books exact, no cut file; the ten runs end on ten different hashes; no new crash report (the two of part 3 only). The tables are `ctl13/tables/`, by `tools/ctl_vessel.py`, `ctl_plume.py`, `ctl_plume_ring.py` and `ctl_spray.py` (mine, written for this).

| run | stop | drawn-still from | motion 0 from | drawn changes after the stop | first asleep | ran after the stop |
| --- | --- | --- | --- | --- | --- | --- |
| R0, first (width:vessel) | 184 | +31 | +35 | 371 | +79 | 139 |
| R0, inputs 1 tick later | 185 | +61 | +28 | 206 | +96 | 138 |
| R0, 2 ticks later | 185 | +78 | +34 | 239 | +127 | 198 |
| R0, 3 ticks later | 185 | **+173** | +32 | 270 | +175 | 198 |
| R0, 4 ticks later | 185 | +59 | +31 | 245 | +86 | 198 |
| LZ, first (part 4's `logs/VLS`) | 184 | +72 | +37 | 348 | +94 | 139 |
| LZ, 1 tick later | 185 | +130 | +38 | 566 | not in its 138 | 138 |
| LZ, 2 ticks later | 185 | +84 | +42 | 466 | +111 | 198 |
| LZ, 3 ticks later | 185 | +139 | +41 | 417 | +145 | 198 |
| LZ, 4 ticks later | 185 | +113 | +48 | 499 | +115 | 198 |

(Correction, 2026-12-26, and its end: the row "LZ, first" is part 4's `logs/VLS`, which was run **without `rounds4`** (LV + `seatshare`), not under LZ's full list. The vessel was then run under the full list, unshifted (`part4/ctl14/VLZ0/`, 02:24 to 04:16 on 2026-12-26, one process, headless on the twin, exit 0, no script error): **it ends on the same line as `logs/VLS`** (stop 184, first asleep 278, 324 ticks, hash 1195740678890627274, live 17 885). So the fourth round changes nothing on the vessel and the row is LZ's in fact. The same holds in `pour:Water` (`ctl10/chk_LX` against `ctl10/LZ`) and `w:bowl:32:72` (`logs/BLS` against `ctl10/LZ`).)

Sorted, with the median:

| | the tree | LZ |
| --- | --- | --- |
| drawn-still from | 31, 59, 61, 78, 173 (61) | 72, 84, 113, 130, 139 (113) |
| motion 0 from | 28, 31, 32, 34, 35 (32) | 37, 38, 41, 42, 48 (41) |
| drawn changes after the stop | 206, 239, 245, 270, 371 (245) | 348, 417, 466, 499, 566 (466) |
| first asleep | 79, 86, 96, 127, 175 (96) | 94, 111, 115, 145, none in 138 (115) |

- **The picture's stillness is no longer "later" by the judging rule** (later only when the candidate's soonest sample is over 10 ticks after the reference's latest): LZ's soonest is +72 and the tree's latest +173. The tree's own samples run from 3.1 to 17.3 s after the stop, LZ's from 7.2 to 13.9 s. It still leans longer: the medians are 11.3 s for 6.1 s, and four of the tree's five samples are sooner than every one of LZ's (rank sum: 6 of the 25 pairs have the tree later; at five and five the two-sided 5 % bound is 2, so the samples do not tell the two apart).
- **The body moves about a second longer, steadily**: every LZ sample's motion ends after every tree sample's, by 2 to 20 ticks (medians 4.1 s for 3.2 s). Inside the rule's 10 ticks, so not "later" by the rule; a steady difference all the same.
- **The late changes are one thing in all ten runs**: row 38 (a few of row 39), the pale layer on top of the pool going undrawn a cell at a time with no particle moving. In the tree's slowest sample it is a cell every 3 to 8 ticks over columns 54 to 72, until +173 (`tools/p4_late.py`). How long it lasts is how wide the layer is when the body stops.
- **Spray** (`ctl_spray.py`: drawn cells two rows or more above the surface and three columns or more from the stream; a burst is three such cells or more over consecutive ticks). `ctl_air.py`'s counts are withdrawn: once the pale top row passes half the grid's width (under LZ it does) it took the pool's top a row higher, found no stream column and counted the stream itself.

  | run | bursts (ticks: most cells in a tick, reach over the surface in cells) |
  | --- | --- |
  | R0, first | none |
  | R0, 1 tick later | 26 to 33: 10 cells, 25; 36 to 56: 12 cells, 36 |
  | R0, 2 ticks later | 23 to 25: 4 cells, 8 |
  | R0, 3 ticks later | 23 to 29: 5 cells, 19; 58 to 61: 4 cells, 4 |
  | R0, 4 ticks later | 21 to 30: 9 cells, 37 |
  | LZ, first | none |
  | LZ, 1 tick later | 175 to 188: 16 cells, 25 |
  | LZ, 2, 3, 4 ticks later | none |
  | FX, first; LV, first | none; 180 to 182: 4 cells, 3 |

  The tree throws spray in four of its five samples, always early in the pour (ticks 21 to 61, the pool still shallow); LZ in one of five, late in the pour.
- **New, seen on the sheet and then counted: a trail of pale cells under the stream** (`ctl_plume.py`: a drawn cell in its partial tone below the pool's top row with a drawn cell directly over and under it). During the pour (tick 13 to the stop):

  | | cell-ticks in the pour | ticks of the pour with any | most in a tick | after the stop: cell-ticks; the last tick with a pale cell, a bubble or a gap inside the body |
  | --- | --- | --- | --- | --- |
  | the tree, five samples | 71 to 159 | 47 to 76 of 173 | 4 to 13 | 6 to 9; +9 to +27 |
  | LZ, five samples | 1 033 to 1 457 | 169 to 173 of 173 | 13 to 17 | 58 to 119; +17 to +36 |
  | FX; LV (first samples) | 2 209; 2 104 | 172 | 22; 29 | 144; 103; +46; +50 |

  Under LZ six to eight pale cells stand in a trail up to about ten cells deep under the stream's entry in every tick of the pour; under the tree it is under one a tick and the body is drawn whole (`ctl13/pictures/sheet_vessel_mid_pour_R0s2_LZs2.png`, `sheet_vessel_pour_end_R0s2_LZs2_LZs4.png`). `seatshare` halves FX's. It is not a state fault (a pale cell is a cell under three quarters full) and no judge measure holds it (they are times and end states). **Where**: the two bowls only. Enclosed pale cells (`ctl_plume_ring.py`: pale with a drawn cell on all four sides) over the ring: LZ over twice the tree in 0 of 134 scenes (first samples; totals 6 547 for the tree's 9 514) and 0 of 67 (second samples; 4 111 for 6 672), the tree over twice LZ in 16 and 16; the vessel 1 361 to 1 716 for 215 to 306; the deep narrow bowl `w:bowl:32:72` 450 for 168 (LV 662). Not traced.
- Drawn cells of another dominant inside the pool (bubbles of gas, palette 1): 52 to 100 cell-ticks in the pour under the tree, 35 to 173 under LZ: one scale.

The pictures (`ctl13/pictures/`): `sheet_vessel_mid_pour_R0s2_LZs2.png` (ticks 60, 110, 160), `sheet_vessel_pour_end_R0s2_LZs2_LZs4.png` (ticks 172 to 194).

## For amendment 3's draft: the four pours' times by the judge's measures (2026-12-26)

No new run. `part4/tools/ctl_gate_times.py <tools dir> <scene> name=dir ...` prints, for one scene in several arm folders, `verdict.py`'s own `stillness` and `times` (the tick from which the picture is still, the ticks after the stop of sorted, drawn sorted, still, rest and motion 0). Its output for `pour:Water`, `pour:Mercury`, `pour2:wm` and `pour2:mw` under the tree's two samples (`logs/R0`, `logs/R0s`) and LZ's two (`part4/ctl10/LZ`, `LZs`) is `part4/ctl10/tables/pours_times.txt`. It is the source of the table in section 8.1 of `docs/superpowers/specs/2026-12-26-liquid-settling-amendment-3-design.md`: under LZ `pour:Water`'s picture is still 15 ticks after the stop in both samples (the tree 13 and 15), no particle holds a velocity from 19 (the tree 19), and the solver is asleep at +54 and +32 (the tree +35 and +30), which is why gate K1's 50 ticks fail in the first sample while nothing drawn differs.

The builder check of that draft is `../../builder-check-amendment-3.md`.

## The six probe sets the candidate's ring never ran (`part4/ctl15/`; 2026-12-26, 03:25 to 04:26)

Found while amendment 3's plan was written: the settling probe has nineteen sets and every ring of this spike ran thirteen. Never run under the candidate: `width` (the twenty boxes of amendment 2; only the set's twenty-first scene, the vessel, ran, by the other runner), `slack`, `motion`, `eruption`, `trap` and `sliver`. `part4/tools/ctl15.sh`, five workers on `scratchpad/chk10`, by `tools/compare_arm.sh` (`SPK_PAST=100`): each box a job and each small set a job, under LZ (`ctl15/WLZ`) and under the tree's law (`ctl15/WR0`); 50 jobs, every one exit 0, no cut file, no script error line, books exact in every row, no new crash report. One sample an arm.

**The gates under LZ** (`ctl15/tables/gates_WLZ.txt`; the tree's law by the same reader in `gates_WR0.txt`): every line of the five small sets passes, with the figures of the tree's record: K7 `motion` (the bubble credited at tick 7, the first landing speed 85 248), K1 `slack` (at rest within 60 ticks), H7 `eruption`, the trap's H4. The width lines read "incomplete: 1 of 21 scenes missing: width:vessel; the rows given read PASS; 20 at rest, fixed point broken in: none" in both arms (the vessel is not in this run).

**End hashes:** `eruption` (2), `trap` and the twelve `sliver` scenes end on the tree's own hash under LZ. The others differ, as the law does.

(Corrected 2026-12-27, Task F10's review, fix round 1; ruling R425: the twelve `sliver` scenes did not run LZ. The set runs the settle stage alone, and that walk called the tree's first law directly, past the spike's switch, so their equal hashes say nothing of LZ. Run under the flat law, 8 of the 12 reach no fixed point within the set's 600 substeps: `tests/perf/liquids/settling/logs/amendment3/sliver_check/README.md`. The sentence above stands as the record of what was read.)

**Times** (`ctl15/tables/verdict_WR0_WLZ.md`, by `tools/verdict.py`; 24 scenes with a course in both arms): later by more than 10 ticks: none, on any of sorted, drawn sorted, still, at rest, motion 0. Sooner by more than 10: the picture still in 9 scenes, at rest in 4.

| box | at rest, the tree | at rest, LZ | picture still, the tree | picture still, LZ |
| --- | --- | --- | --- | --- |
| `width:16:Oil` | 67 | 69 | 7 | 8 |
| `width:33:Oil` | 246 | 244 | 61 | 40 |
| `width:64:Water` | 275 | 268 | 100 | 61 |
| `width:64:Acid` | 393 | 384 | 143 | 86 |
| `width:64:Oil` | 750 | 732 | 270 | 165 |
| `width:90:Mercury` | 164 | 163 | 73 | 51 |
| `width:90:Water` | 473 | 457 | 205 | 123 |
| `width:90:Acid` | 678 | 658 | 293 | 176 |
| `width:90:Oil` | 1291 | 1255 | 556 | 337 |
| `width:half:90` | 479 | 472 | 196 | 192 |

Every box of the twenty is asleep at a fixed point at its run's end in both arms. LZ is at rest later than the tree in two rows, by two ticks each (`width:16:Oil` 69 for 67, `motion:wash` 16 for 14 after its stop).

**The judge's one "worse" line** is `width:half:90`, "flicker 24 for 0". It is the rule's letter and not a difference on screen: in both arms the film's edge changes one drawn cell at a time every few ticks until tick 192 (LZ) and 196 (the tree), 92 and 90 drawn changes in all. Under LZ one pause between two of those changes is ten ticks long (ticks 88 to 97), which the rule reads as "quiet from 88" and then counts the 24 later changes as flicker; under the tree the longest pause is eight ticks, so nothing is counted.

**What it changes:** amendment 3's gate H9 takes `ctl15/WLZ`'s 38 `ROW` lines into its reference, so that the build is held to all nineteen sets (the design's dated note of 2026-12-26; ruling R396).
