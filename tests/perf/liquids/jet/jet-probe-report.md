# The jet on a sand pile: the measure (report, 2026-12-27)

The brief: `jet-probe-brief.md` beside this file. Everything was run on the twin (`LiquidTwinSolver`), headless, without `-d`, in a scratch copy of `bc4a49a` (`git archive bc4a49a`), Godot 4.8. Nothing in the checkout was changed. The probe is `jet-probe/jet_probe.gd.txt`, the logs are `jet-probe/*.log`. Every figure below is copied from a log line `JET <arm> SUM ...`. One cell of sand is `FRAC_ONE` = 1 048 576 quanta. "Cells" are floored to three decimals. `v_crit` for sand beside water is 64 210 (POS_ONE a tick, 0.98 cells a tick).

## 1. The answer in three lines

1. **The rate law (core 6.3, the erosion requests).** The most sand a stream a player can make took off a pile in 5 s (50 ticks) is **2 559 271 quanta = 2.440 cells**. That is arm E3: the sandbox's spigot aimed straight down onto a flat bed of sand two rows high on the vessel's floor. On the brief's four heap placements (arm C) the best is **42 083 quanta = 0.040 cells** (C4, the stream aimed level and running down the face of a wedge).
   Counted by **sand gone from the cells the pile held at tick 0, by every cause**, the best is **15.360 cells** (C5, a wedge struck at 45 degrees). C4 lost 11.003 cells. Almost none of that is the rate law: it is the powder pass sliding the face into the water. The rate law's own requests in C5 total 0.028 cells. They are what starts the slide: with the erosion walk left out, the same scenes lose nothing (C4x, C5x: 0).
2. **Arm A reproduces the test's figure.** It made 10 sediment requests summing 148 495 quanta, equal word for word to `WASH_REQUESTS`. The state hash at the last hash point is 782 238 095 601 321 121, equal to `GOLDEN_96_WASH`. The 16x12 scene also reproduces: 29 649 quanta into the landing cell, the 8 requests of `WASH_REQUESTS`, and the hash `WASH_HASH`.
3. **"10 cells in 5 s" is within the law's arithmetic but not within what the solver hands it.** At `VEL_CAP_Q` a single cell would give 23 cells in 50 ticks. The readback speed beside a pile, though, never went above 3.984 `v_crit` (E3) and, on the heaps, above 1.282 `v_crit` (C). The rate law misses 10 cells:
   - by **a factor of 4.1** at its best (E3);
   - by **about 250** on the brief's heap placements (C4);
   - by **71** on the scene of record (A).

   Counted as sand that left the pile by any cause, C4 and C5 meet it (11.0 and 15.4 cells). In both, the powder pass moves the sand, and the rate law only sets it off.

## 2. The table

Every arm is 60 ticks at 96x72 with the pile painted at tick 0. The window is ticks 0 to 49: the stream's first 50 ticks, 5 s. The columns:
- **eroded**: the sum of the rate law's sediment requests in the window.
- **slid**: sediment handed to the solver in the window by the powder pass's sink rule (grains entering a cell of water). One grain can be counted more than once if it rests and slides again.
- **gone**: sand no longer in the cells that held sand at tick 0, read at tick 49.
- **ret.**: sand returned to powder by the rest rule over the whole run.
- **far**: the farthest cell it rested in, in cells from the pile.

The books are closed in every arm: the sand is conserved at 60 of 60 hash points, the T2 identity holds at every hash point, the mirror law is never off, and each erosion request equals its cell's fall in powder.

| arm | stream (rate a tick, launch speed, aim) | pile | eroded (quanta / cells) | cells eroded | best v/v_crit (ticks fast) | slid (cells) | gone at 49 (cells) | ret. (quanta), far |
|---|---|---|---|---|---|---|---|---|
| A | the test's spigot, column 57: half a cell a tick, 1 cell a tick down, on ticks 0 to 29 | 2 cells, (58,69), (59,69) | 148 495 / 0.141 | 2 | 1.849 (8) | 0 | 0.095 | 148 495, 21 |
| B | the same, on ticks 0 to 49 | the same | 159 609 / 0.152 | 2 | 1.849 (10) | 0 | 0.105 | 145 785, 21 |
| C1 | sandbox spigot: 1 cell a tick, 4 cells a tick, straight down | heap of 65 cells, apex (48,62) under the nozzle | 0 / 0.000 | 0 | 0.831 (0) | 0 | 0.000 | 0, - |
| C2 | the same, straight down | heap of 99, apex (52,60): the jet on its left face, 4 rows below the apex | 11 478 / 0.010 | 2 | 1.080 (2) | 3.111 | 1.909 | 4 982 090, 11 |
| C3 | the same, straight down | heap of 36 whose left toe is (49,69): the jet beside its edge, as in A | 41 002 / 0.039 | 7 | 1.247 (4) | 10.090 | 4.315 | 10 659 588, 16 |
| C4 | the same, aimed level to the right: (4, 0) cells a tick | wedge of 361 filling the right bowl under the face x + y = 128: the stream meets the face near the wall and runs down it | 42 083 / 0.040 | 8 | 1.278 (5) | 20.229 | 11.003 | 10 563 114, 1 |
| C5 | the same, aimed 45 degrees down-right: (2.83, 2.83) cells a tick | the same wedge, struck near (72,56) | 29 608 / 0.028 | 2 | 1.282 (1) | 30.017 | **15.360** | 35 061 819, 11 |
| E1 | C4's stream | the floor row and the well, 24 cells, 1 high | 0 / 0.000 | 0 | 0 (0) | 0 | 0.000 | 0, - |
| E2 | C4's stream | rows 68, 69 and the well, 57 cells, 2 high | 0 / 0.000 | 0 | 0 (0) | 0 | 0.000 | 0, - |
| **E3** | C1's stream, straight down | E2's bed | **2 559 271 / 2.440** | 12 | 3.984 (27) | 0.240 | 1.611 | 2 765 504, 6 |
| E4 | C1's stream | the bowl filled from row 65 down, 192 cells, a flat top 51 wide | 2 349 335 / 2.240 | 12 | 3.139 (26) | 0.062 | 1.220 | 2 229 535, 10 |
| E5 | C1's stream | the bowl filled from row 62 down, 367 cells, a flat top 61 wide | 1 192 094 / 1.136 | 11 | 2.870 (23) | 0.067 | 0.852 | 1 235 566, 1 |
| C4x | C4 with the erosion walk left out (the probe's counterfactual, not the game's law) | C4's | 0 (walk out) | 0 | 1.107 (3) | 0 | 0.000 | 0, - |
| C5x | C5, the same | C5's | 0 (walk out) | 0 | 3.017 (11) | 0 | 0.000 | 0, - |

More figures from the same logs:
- **Settled sand's fall at tick 49.** This is the brief's check. It equals the erosion only where nothing slides.
  - A: 0. Everything washed off had rested again by tick 49.
  - B: 0.025 cells.
  - C2: 0.377. C4: 12.931. C5: 9.175. E3: 0.260. E4: 1.188. E5: 0.734.
  - C3: -2.797. Three of its painted cells were still falling at tick 0, so they were not yet "settled" there.
- **Sand suspended at tick 49** (liquid-owned or handed): C4 12.675 cells and C5 6.609 cells, both carried in the water film running down the face.
- **The pile's own two cells in A and B.** A's 148 495 quanta are all rate-law erosions. 99 880 (0.095 cells) came from the pile's edge (58,69). 48 615 came from a grain washed off at tick 16 that rested at (56,69) and eroded again into the landing cell.
- **The whole run (ticks 0 to 59).** The rate law's figure grows a little after the stream stops, while the pool sloshes:
  - C2: 0.221 cells (2.480 `v_crit` at tick 55).
  - C3: 0.110. C5: 0.096.
  - E3: 2.690. E4: 2.586. E5: 1.443.
  - A, B, C1, C4, E1, E2: unchanged.

## 3. What limits it

From the per-tick lines (`JET <arm> tick N: ...`):

1. **The law reads the grid's velocity, not the jet's.** The readback speed is the mean of a cell's two face velocities, the field stage 12 leaves (`StageMerge._velocity`). Stages 4 and 12 zero every face that has no `TYPE_FLUID` cell on either side, or has a wall or obstacle cell on either side. A cell is `TYPE_FLUID` only at `FLUID_FILL_Q`, half a cell.
   The spigot pours one cell a tick. Falling at 8 to 9 cells a tick, that fills each cell of the jet to about a ninth. So the jet is `TYPE_AIR` all the way down, and its cells read 0:
   - In C1 every cell of the grid reads 0 at ticks 1 to 10, while the particles fall at up to 579 916, which is 9.03 `v_crit`.
   - In A the same holds up to tick 14.

   Only half-full cells carry a speed, and those are the pool the jet makes where it lands. The largest readback speed in the whole grid ("grid v/v_crit at the gate") stays at 0.3 to 4 `v_crit` in every arm (3.984 at the most, E3's tick 22). It is never near the 9 `v_crit` at which the particles arrive.
2. **The face toward the pile is always zero.** The settled pile is in the obstacle mask, so a liquid cell beside it reads only half the flow straight into the pile. Only flow along the surface counts whole. This is why the flat beds (E3, E4) do best: the stream lands on a flat top and spreads sideways along it. E3 had a neighbour faster than `v_crit` on 27 of the 50 ticks, up to 3.984 `v_crit`.
   On the heaps the stream lands on a slope or a peak. It pools at once in the hollows beside the heap and reads at most 1.28 `v_crit` (C1 to C5).
3. **The pool buries the pile, and few cells are fast at once.** The stream brings 50 cells of water in 5 s into a closed bowl.
   - **Exposed cells**: cells with a neighbour at or above `LIQ_MIN_Q`. These grow through the run: E3 from 1 to 52, C4 to 30, C1 to 15.
   - **Fast cells**: exposed cells whose neighbour is faster than `v_crit`. These stay at 0 to 7 a tick. A cell erodes at most one portion a tick, and only on the ticks it is fast.
   - E3: at most 6 cells, on 27 ticks. A and B: 1 or 2, on 8 and 10 ticks. C4: 1 or 2, on 5 ticks.

   As the bed is buried the speeds fall. E3 eroded 1 672 832 quanta in ticks 13 to 29 and 886 439 in ticks 30 to 49.
4. **Thin water does not count.** The film running down a face is mostly under `LIQ_MIN_Q`, the "," cells in the pictures. It is no neighbour for erosion and no cell for the sink rule. E1 and E2 lost nothing: C4's stream reaches the floor bed only as a film under the gate (exposed 0 to 4, best 0.195 `v_crit`).
5. **The slides that move whole cells need the erosion to start them.** In C2 to C5 a small bite of the rate law opens room in a cell of the face. Grains above then step into it, and a grain whose next cell down or across holds water at `LIQ_MIN_Q` sinks into it whole as sediment (`PowderPass._sinks`, rulings R55 and R63). The face slides layer by layer:
   - C3: 4.9 cells at tick 21, two ticks after an erosion of 3 088 quanta.
   - C4: 2.0 cells at each of ticks 26 and 27, after erosions at ticks 24 and 26 (11 248 and 14 600 quanta). It reached 20.229 cells slid in the window.

   With the erosion walk left out, nothing slides at all (C4x and C5x: 0 handed, 0 gone). In C5x the intact face read up to 3.017 `v_crit` on 11 ticks, so the stream there is not weak; the slide in C5 changed the face before the stream could work on it.

## 4. Arm D: the law's ceiling, by arithmetic

`offer = min(amount, mul_div(EROSION_RATE_TICK_Q, v - v_crit, v_crit))` with `EROSION_RATE_TICK_Q` = 52 428 and `v_crit` = 64 210. Ten cells in 50 ticks is 10 485 760 quanta, so it needs `10 485 760 / (50 * offer)` cells eroding on every one of the 50 ticks. The probe's `D` line gives every row but the E3 and particle rows, which use the same formula (python, integer).

| v (POS_ONE a tick) | v / v_crit | offer a tick | a second (10 ticks) | in 50 ticks | cells eroding every tick for 10 cells |
|---|---|---|---|---|---|
| 655 360 (`VEL_CAP_Q`, one axis) | 10.206 | 482 678 | 4 826 780 | 24 133 900 (23.015 cells) | 0.434 |
| 926 819 (both axes at the cap) | 14.434 | 704 327 | 7 043 270 | 35 216 350 (33.584 cells) | 0.297 |
| 579 916 (the jet's particles where they land, C1) | 9.031 | 421 078 | 4 210 780 | 21 053 900 (20.078 cells) | 0.498 |
| 262 144 (the spigot's launch speed, 4 cells a tick) | 4.082 | 161 614 | 1 616 140 | 8 080 700 (7.706 cells) | 1.297 |
| 255 812 (E3's best) | 3.983 | 156 444 | 1 564 440 | 7 822 200 (7.459 cells) | 1.340 |
| 128 420 (2 v_crit) | 2.000 | 52 428 | 524 280 | 2 621 400 (2.499 cells) | 4.000 |
| 118 724 (A's best) | 1.848 | 44 511 | 445 110 | 2 225 550 (2.122 cells) | 4.711 |
| 82 317 (the best in C) | 1.281 | 14 784 | 147 840 | 739 200 (0.704 cells) | 14.185 |

So the law needs either one cell beside water at 9 `v_crit` or more on every tick, or several cells at E3's best speed held on every tick. What the solver gave was E3's 1 to 6 cells, on 27 of 50 ticks, at 1 to 4 `v_crit`, which came to 2.440 cells. If the law read the particles' landing speed (9.03 `v_crit`) in one cell beside the pile on every tick, it would give 20 cells. The grid never shows that speed in a half-full cell.

## 5. The piles at the end of each arm (tick 59)

`#` settled sand powder, `+` sand powder not settled, `:` sediment (liquid-owned sand), `~` liquid at `LIQ_MIN_Q` or more, `,` liquid below it, `.` open, `=` wall. Row numbers are on the left, and only the rows that hold something are shown.

The columns shown:
- A, B: x = 30 to 66.
- C1 to C3, E1 to E3: x = 28 to 68.
- C4, C5: x = 40 to 94.
- E4: x = 20 to 76.
- E5: x = 16 to 80.

At tick 59, A's stream has been off for 30 ticks, and every other arm's for 10.

```
A
68 ==..........................,,,,,,,==
69 =======#~~~~~~~~#~~~~~~~~##~##=======
70 ==================#==================
B
66 .........................~..,........
67 ...................,....~,~,~........
68 ==...............~~~~~~~~~:~~~~~~~~==
69 =======#~~~~~~~~#~:~~~~~~~~~##=======
70 ==================#==================
C1 (the heap whole, in its pool)
62 ................~..~#~,..................
63 ................~~~###~,,................
64 ................~~#####~~................
65 ..............,~~#######~,,..............
66 .............~~~#########~~,.............
67 =~~~~~~~~~~~~~~###########~~~~~~~~...~~~=
68 ====~~~~~~~~~~#############~~~~~~~~~~====
69 =========~~~~###############~~~~=========
C2 (the apex gone; the slid sand rests at the toe and to the left)
61 .........,............,~~#,..............
62 ....................,,,####,.............
63 .............,,....,:+######,............
64 ............,.,..,~:#########,...........
65 ........,,~~,,..~~~###########~..........
66 .,~~~~~~~~~~~~~~~~#############,.........
67 =~~~~~~~~~~~~~~~~###############,.......=
68 ====#~~~~~~~~~~~#################,,..====
69 =========#~#~###################=========
C3 (the heap's top slid into the pool beside it)
65 .................,..,,.~~.,#,............
66 .........~~~~~~,~~~,~~~.,~###............
67 =~~~~~~~~~~~~~~~~~~~~~~~######..........=
68 ====#~~#~~~~~~~~~~:~~~#########......====
69 =========##~~#~#################=========
C4 (the face's top layer turned to sediment in the film: the ':' column)
37 ............................................,,,......#=
38 ...........................................,...~~~~~##=
40 ............................................~.~~~~####=
42 ...........................................~:~########=
45 ........................................~::###########=
48 .....................................:::#############==
52 .................................:::##############=====
56 .............................~::###############========
60 ........................~:~:##############=============
64 .....................:::############===================
66 .....................~#########========================
68 ...................~#####==============================
69 .........,,,,,~~~~~#===================================
C5 (the face's lower half stripped a cell deep, the sand gathered at the foot)
52 ....................................,#############=====
54 .............................,..~~~##############======
56 ............................~~:::##############========
58 ...........................:::###############==========
60 ................,.......,:::##############=============
62 ................,......:::#############================
64 .....................:::############===================
66 .............~.~~,~:::#########========================
67 ..........,~~~:~:~:~~#######===========================
68 .......,~:~::::~~##+#####==============================
69 .,,,,,,~~:#####+####===================================
E1 (untouched: the film reaches it below the gate)
67 =...................................~~~~=
68 ====................,,,,,,,,,,,~~~~~~====
69 =========#######################=========
E2 (untouched)
67 =..................,,,,,,,,,,,,~~~~~~~~~=
68 ====#################################====
69 =========#######################=========
E3 (the bed whole; the eroded sand re-rested on it as a broken row 67)
66 ,.....~~~~~~~~~~~~.~...,~:~:~~~~~~,......
67 =####~:~##~####::+~+~~+~~#~###:###~~#~#~=
68 ====#############+###################====
69 =========#######################=========
E4
63 .................~~~~~~:,..:,:~:~~~~~~~~~,...............
64 =~~~#~~~~~##~~####~~~#:~+~~~~:++:~:##~##~:#~~~~##~~#~~~~=
65 ===###################################################===
E5
60 ......................~~~~~~,~,,,::::~~~~~:~~....................
61 ,,,,,,~~~~~+~####~~#~#~#~~~~++:~~~~~~~~~~~~#~~#~~##~#~#+~~~,,,,,,
62 ==###########################+#################################==
```

The full pictures, every row, are at the end of each arm's log.

## 6. How the scenes are built, the commands, the run times, and what the code says against the brief

**The probe** is `jet-probe/jet_probe.gd.txt`, which ran as `tests/perf/jet_probe.gd` in the copy. It has the same entry guard as the twin runner and it `extends SceneTree`.
- **Scenes.** Each scene is `LiquidScenarios96.cauldron()`: the sandbox's 96x72 iron vessel full of air, run seed 42, with a `LiquidTwinSolver` attached.
- **Pile.** Each pile cell gets a paint event at tick 0: sand, `FRAC_ONE`, `OWNER_POWDER`.
- **Streams.**
  - A and B use the test's spigot, `LiquidScenarios96.pour` at column 57, exactly as `TestLiquidScenariosGpu.scene("wash")` builds it.
  - C and E use the sandbox's spigot as a player has it: `SandboxSpigot.event(tick, SandboxSpigot.nozzle_of(world, vessel), SandboxSpigot.aim_of(nozzle, pointer), water, on)`. The pointer is the named cell's centre. The event is on at tick 0 and off at tick 50.
- **Ticks.** Each tick runs through `LiquidScenarios96.advance`, the test's own sequence: the substeps the tick before owes, then `run_tick` with the T2 identity read.
- **The erosion counter.** `t.handoffs` is replaced by `ProbeHandoff`. It extends `HandoffPass`, and its `run` is `HandoffPass.run` word for word with reads around each cell's `_rest` and `_erode`. That is how the rate law's requests are told apart from the powder pass's slides.
  The copy is the pass:
  - arm A's hash equals `GOLDEN_96_WASH`, and the 16x12 scene's equals `WASH_HASH`;
  - every arm of the record round hashes the same as the same arm of the first round (`jet-probe/round1/`, an earlier version of the probe with fewer readings), A, B and C1 to C5 compared.
- **The "x" arms** set `erode_off`, which skips the `_erode` call. This is the probe's counterfactual, not the game's law.

**Commands**, run in the copy:
- Import once: `timeout 1800 godot --headless --import --path . < /dev/null` (`import.log`).
- Each arm: `timeout 1800 godot --path . --headless --script tests/perf/jet_probe.gd -- <arm> < /dev/null > jet-probe/<arm>.log 2>&1`.
- The vessel's spans, arm D and the 16x12 check in one run: `-- spans D small` (`spans_D_small.log`).

No `-d` was used, one Godot process ran at a time, and every log was searched for `ERROR`, `SCRIPT ERROR` and `WARNING`: none.

**Run times.** The machine was loaded by other projects' runs (load average 14 to 21), so the twin took 2.5 to 5.5 s a tick.

| arm | A | B | C1 | C2 | C3 | C4 | C5 | E1 | E2 | E3 | E4 | E5 | C4x | C5x |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| seconds | 305 | 318 | 323 | 252 | 277 | 212 | 238 | 201 | 147 | 151 | 135 | 149 | 149 | 141 |

The 16x12 check took 6 s.

**Where the code says otherwise than the brief (the code wins):**
- **The spigot.** The brief asks for "the spigot's greatest rate and speed" and "the nozzle ... placed". The sandbox's spigot has one rate, `RATE_Q` = one cell a tick, and one launch speed, `SPIGOT_SPEED_Q` = 4 cells a tick. Its nozzle is fixed at the centre of the rim row, cell (48, 12) (`SandboxSpigot.nozzle_of`). A player chooses only the aim's direction, by the mouse. So the arms place the pile, which a player paints anywhere, and the aim; the nozzle stays where the sandbox puts it.
- **Aim does not change the landing speed.** Every aim lands at about the same speed for a given row: the launch speed squared plus twice the gravity times the drop. At the floor that is about 9 cells a tick, under `VEL_CAP_Q`'s 10.
- **The law as the brief states it is short of the code in three ways that limit it:**
  - a neighbour counts only at `carrier_amount >= LIQ_MIN_Q`, an eighth of a cell;
  - a cell erodes at most one portion a tick;
  - `v` is the readback, the mean of the cell's two grid faces with obstacle faces zeroed. It is not the liquid's particle speed.
- **"As a check, the fall of the settled powder's total".** This measures the erosion only where no grain slides and nothing rests again. In A the settled total is back where it started by tick 49, and in C3 it rises. The probe's check is per request instead: each erosion request equals its cell's fall in powder (true in every arm). The settled fall is reported beside it.
- **The test's "ten sediment requests"** are all rate-law erosions. None is a powder-pass hand-off. Two of them (48 615 quanta, from ticks 22 to 34) erode a grain that was washed off and rested again, not the pile itself. The pile's two cells lost 99 880 quanta.
- **Line numbers.** The brief's are right: `critical_speed` is at line 166 of `handoff_pass.gd`, and `_rate_offer` at 335 to 348.

**What I did not measure:**
- **The device.** Only the twin was run. The device's equality with the twin is the project's parity tests' claim, not checked here.
- **The sandbox's own cadence** of six calls of two substeps a frame. Every run here is one call of twelve.
- **Other liquids.** The player can pick another liquid with M. Sand is light in mercury, so the lift law, not the rate law, would act.
- **A player moving the aim during a run, or painting during the stream.** Every aim is fixed and every pile is painted whole at tick 0.
- **Other pile sizes and positions** beyond the twelve scenes, and any run longer than 60 ticks.
- **The counterfactual on C2 and C3.** Only C4x and C5x were run.
- **Whether the powder pass's slide is physically right,** and how the owner wants "the pile loses" counted: the rate law alone, or every cause.
