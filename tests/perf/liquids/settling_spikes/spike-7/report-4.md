# Spike 7, part 4: the package, `loudfall` and gas, the wide pool, the sets not run before, the lone cell of oil

Written 2026-12-25 between 03:13 and the hand-back, by the seat of part 4 (`brief-4.md`). The worktree is `/private/tmp/claude-501/s/920716249564/scratchpad/spike5` (detached at `079f573`, holding `spike-3.diff`'s change and this part's on top; nothing committed, nothing staged). The whole change against `079f573` is `spike-4.diff`. No time was measured: the machine was loaded all night.

The arms, by their `LIQ_SPIKE` lists:

| name | list | what it is |
| --- | --- | --- |
| R0 | (unset) | the tree's settle law |
| FX | `flat,change,both,paceup,paydue,loudx` | the flat law as spike 6 put it on the device, with trading while moving |
| LU | FX + `loudfall,lone,loudway` | part 3's arm ("F13") |
| **LV** | FX + `liqfall,lone,loudway` | **the candidate of this part**: LU with `loudfall` kept to liquids |
| LW | LV + `rounds4` | the candidate with item 4's switch |
| LX | LV + `seatshare` | the candidate with item 2d's switch (the vessel's run of it is `logs/VLS`, the deep bowl's `logs/BLS`) |
| LZ | LV + `rounds4,seatshare` | both switches (fixtures and three bare scenes only) |

## 1. The package the owner decides on

Written for a reader who has not followed the spike. "The tree" is the settle law the repository holds today: exact, and the most expensive stage of the liquid solver on the device. "The flat law" is the cheaper law of spikes 5 and 6, which fits the device's shape. A tick is a tenth of a second; a cell holds 1 048 576 q; a cell is drawn when it holds a sixteenth of a cell or more.

### The candidate

**LV: the flat law with trading while moving (the arm FX that spike 6 put on the device), and three sentences more.** `LIQ_SPIKE=flat,change,both,paceup,paydue,loudx,liqfall,lone,loudway`.

| change | what it does | what it costs |
| --- | --- | --- |
| `lone` | at the tick boundary a liquid particle that is alone of its kind in its cell, and large enough, is divided in two, so that half of it can be passed on. It ends the strips and steps the flat law left at the foot of a thin layer (the vessel's end strip of 14 cells; 25 to 33 stranded drawn cells in the family under the tree, 34 under FX, 1 and 0 with it) | nothing in the plan thread. A surplus now spreads as a thin layer that is drawn a little longer (row 1 below); two sealed wells and a row of mercury come to rest later, not drawn; pour:Water rests later in one sample |
| `liqfall` | in a moving pool, two liquids one over the other are let fall through each other by gravity (without it a moving pair may only relieve compression, and with trading while moving the heavier liquid was thrown back up: a3:5 took 128 ticks or never sorted under FX). Changed in this part so that gas is not counted as a liquid: no gas pocket stops the solver now (section 2) | one counter in a walk the thread already makes; nothing counted |
| `loudway` | in a moving pair a particle that moves against the way an exchange would take it takes no part in it | one more walk of a moving two-liquid pair's lists: with the rest, 9.5 % more counted steps than FX on the poured state. Three fixtures of three liquids are right on screen and never asleep |

Two more changes were built in this part, each behind its own switch and **not part of LV**; each is a choice (the last heading of this section):

| change | what it does | what it costs | what it was run on |
| --- | --- | --- | --- |
| `rounds4` (section 5) | an exchange of two liquids is balanced in up to four rounds for three. It ends the second price below: a lone cell of a lighter liquid under a heavier one now rises as under the tree | the bound on a two-liquid pair's thread grows from 17 to 20 walks of its lists; on the poured state the count is unchanged (6 802) | the family (58 of 58 end hashes unchanged), the 40 pockets, the 53 fixtures (only the cured one changes), three bare scenes, the cost count. Not on second samples, the pours or the sets of section 4 |
| `seatshare` (section 3) | an amount passed through a face as a share arrives at rest, as a whole particle that crosses does. It gives the flat law the damping of the tree's stage. It ends row 1 below in the deep bowl (with it the candidate's last drawn change comes 4 ticks after the tree's, for 23 without it) and shortens it in the vessel (the picture still 4.1 s after the tree's, for 8.7 s without it) | one multiplication and division for a particle that receives a share; no walk | the deep bowl; the bowl 64 by 16 (on FX); the family in two samples (nothing later or worse than the tree or than LV, 6 scenes sooner than the tree on a drawn time); the 40 pockets (no stop); the 53 fixtures (nothing worse than LV; two of the three-liquid fixtures that never slept come to rest); five bare scenes with the boundary; pour:Water in two samples; the order set plain and reversed; one run of the full-width vessel. Not on the rest of the ring |

### What a player would see differently from the tree, worst first

Only what is drawn. The two-sample rule is brief-3's: a time is later when the candidate's sooner sample is more than 10 ticks (a second) behind the tree's later one.

| # | where | size | in how many scenes | what a player sees | picture | a cure seen? |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **a deep pool goes on moving after the pour stops** (one liquid poured into a deep bowl: the full-width vessel, width:vessel, 92 columns wide, in the controller's run of FX with `lone`, which is LV in one liquid; the deep narrow bowl `w:bowl:32:72` of this part) | the vessel: the picture is still **11.8 s after the stop for the tree's 3.1 s** (+118 ticks for +31), drawn changes after the stop 754 for 371, of them 156 later than 3 s after the stop for the tree's 3. The deep bowl: the last drawn change 4.9 s after the stop for 2.6 s (+49 for +26), drawn changes 529 for 273. While the pour runs, cells inside the pool flick between the full and the pale tone (the vessel's last 35 ticks of pour: 706 drawn changes under the surface rows for the tree's 47) | 2 of the 2 deep pours of one liquid that were run. Not in the three shallow bowls (48 by 12, 64 by 16, 96 by 16), not in pour:Water, g:fill, g:poured or the family by the rule | after the pour stops the surface goes on shimmering: a layer one cell high stands over the pool (along both walls in the vessel, over the whole width in the narrow bowl) and thins away column by column, for about 9 s longer in the vessel and 2 s longer in the narrow bowl. During the pour, pale cells come and go inside the pool under the stream. The end is flat, as the tree's (the strip of 14 cells that FX left is gone) | `pictures/part4/sheet_bowl_32_72.png`, `anim_bowl_32_72.gif`; the vessel: `logs/controller/vessel/sheet_vessel_lone.png`, `anim_vessel_lone.gif` | **`seatshare`** (section 3): in the deep bowl the last drawn change is at +30 for the tree's +26, 269 drawn changes for 273. The vessel under LV with `seatshare` (one run, `pictures/part4/sheet_vessel_seatshare.png`): no particle moving from +37 for the tree's +35 and LV's +60; drawn changes in the first 30 ticks after the stop 325 for the tree's 368 and LV's 598, and 23 later (LV 156, the tree 3): cells of the row over the widest row going undrawn one by one along the left wall, the last at +72, so **the picture is still 7.2 s after the stop for the tree's 3.1 s and LV's 11.8 s**; the end flat |
| 2 | **a drop set on a ledge runs out along it** (fixture h:bead_ledge) | at rest 1.5 s for the tree's 0.3 s; 8 drawn changes for 1 | 1 of 53 laid fixtures | a drop on a ledge spreads for about a second; under the tree it stays a drop | none made | none sought: it is `lone` dividing the drop |
| 3 | **two liquids in a sealed tube one cell wide trade places longer** (fixtures c:prefix, c:small) | sorted from tick 18 and 17 for the tree's 5; 6 drawn changes for 2 in c:prefix, 2 for 2 in c:small | 2 of 53 fixtures (three more wells are inside the rule's second) | the two liquids swap for about 1.8 s for 0.5 s | none made | `uplight` (part 3) sorts them from tick 2 but they never sleep under it; not taken |
| 4 | **an oil dam released flickers once more** (b:dam:Oil, with the tick boundary) | flicker 10 for the tree's 9 (drawn changes after the picture has gone quiet); drawn-still 12.3 s for 11.9 s (the same by the rule) | 1 of 2 dams with the boundary | one more cell that changes back and forth after the release | none made | with `seatshare` (`logs/LXb`) the flicker is 0 for the tree's 9; no particle moving from tick 68 for the tree's 55, not drawn |
| 5 | **a drop still in the air after a pour stops, and a wash that runs further to one side, each in one sample of two** (g:fill; g:wash; the course, section 4's D) | g:fill: at tick 43 the highest drawn liquid is at row 46 for the tree's 65 (19 rows; the tree's own scatter allows 14). g:wash: the drawn left edge 8 columns further left at tick 37, the right edge 7 columns short at tick 72 (allowed 6 and 4). In the second sample of each nothing differs | 2 of the 4 game scenes of the runner, one sample each | a drop is still falling at tick 43 where the tree's have landed; a wash leans further left. The times and the end states of both scenes are not later or worse | none made | the drop is FX's too (part 1: 15 rows at tick 41); not looked into |

The sets that no arm with `lone` had run before (section 4: outside, heap, sink, game, odd, deep, order, the game's wash and laid scenes, the second pours, the long idle, seven bare scenes) add no row by the rule: nothing in them is later than the tree, and nothing drawn is worse at the end; g:wash's course (row 5) is the one thing they add.

By the judging tool's letter there is one more, and it is not on screen: **gen:2:11:11:2 "end state worse: beads 1 for 0"** in both samples. The "bead" is a cell that holds 12 674 q (an 83rd of a cell) in two particles beside a cell of 10 813 q; the drawn threshold is 65 536 q, neither cell is drawn, and both laws draw the same 30 cells. The tool counts a cell of two particles beside an open cell it could flow into among its drawn measures whatever it holds. It is reported here as the tool's finding; it is `lone`'s (the particle is divided, the halves under the dead band stay).

### What is different and not seen: the prices

A later time where nothing drawn differs, or a state right on screen that is never asleep. Ticks from each arm's own stop; "a / b" are the two samples.

| where | size | scenes |
| --- | --- | --- |
| the deep pool of row 1 is at rest later | the vessel: at rest +139 for the tree's +79, no particle moving from +60 for +35; the end's spread 109 710 q for 90 395. The deep bowl: no particle moving from +58 for +32 | 2 of 2 |
| **a lone cell of a lighter liquid under a heavier one never rises** (b:rise:Oil, b:rise:Oil@17, fixture r:oil) | all of it unsorted and asleep at tick 7; the tree sorts it by 112, 56 and 26. In the game a one-cell blob of oil laid under water would stay there, drawn as water | 3. **Cured by `rounds4`** (114, 59, 27) |
| three liquids laid in a narrow vessel never go to sleep (fixtures f:three_uneven, f:three_keys, f:three) | right on screen from tick 6, 22 and 8; shares go on passing with no particle moving. The tree rests f:three_uneven at 204, rests f:three_keys wrong at tick 2, and does not sleep on f:three either | 3 of 53 fixtures |
| a sliver of mercury crosses one face for ever (a3:5 with its inputs three ticks later) | sorted from 35, never asleep, 1 540 q unsorted (a 680th of a cell) | 1 of 5 samples of one scene |
| a row of mercury laid on water sorts later (b:sinkrow:Mercury) | asleep at 68 for the tree's 45; the end flatter (spread 13 319 q for 48 671) | 1 |
| three liquids poured in the sandbox sort later (w:three) | sorted 118 ticks from the stop for the tree's 28 / 37 (one sample of LV; LU's second was 92); the picture is still at 18 for the tree's 118; the end flatter than the tree's (spread 57 922 q for 75 560) | 1 |
| a pool of water is at rest later in one sample (pour:Water) | at rest 63 / 41 for 35 / 30: the same by the two-sample rule, and gate K1 (50 ticks) fails in the first sample (the tree and FX pass it); gate K5 (its pit) fails, as under FX | 1 |
| a drop of oil on a row is at rest later (rows:drop:oil) | at rest 20 for 9 | 1 |
| the pool that pour:Water leaves is less level | the end's spread 61 093 q for the tree's 41 706 (FX 29 704); not drawn | 1 (and w:idle, the same pool) |

### What LV does better than the tree

| | the tree | FX | LV |
| --- | --- | --- | --- |
| stranded drawn cells at the end, the family's 58 scenes, a sample | 25 and 33 | 34 and 34 | **1 and 0** |
| scene-ticks with a denser liquid drawn over a lighter, the family, a sample | 838 and 873 | 161 and 164 | 177 and 155 |
| family scenes sooner than the tree on a drawn time, by the rule | | | 4 (a3:3, a3:4, gen:1:11:8:2, gen:1:6:8:2: drawn sorted 0 to 3 ticks from the stop for 15 to 18, drawn-still 9 for 20 and 26) |
| family end states better than the tree, by the rule | | | 7, and 1 in q; worse: the undrawn bead above |
| fixtures wrong at their end, of 53 | 8 | 8 | 5 (4 with `rounds4`) |
| gas-pocket fixtures that stop the solver, of 40 | 2 | 0 | 0 |
| the sets of section 4, sooner than the tree on a drawn time | | | odd:three (three liquids in the game's vessel: the picture still 3.5 s after the stop for 7.9 s), w:second:Mercury (1.5 s for 3.8 s) |
| the sets of section 4, end state better than the tree's | | | deep:Water (no stranded drawn cell for 1), deep:Mercury, odd:three; in q: odd:pocket, odd:sealed, both second pours |

### What can stop the solver

The 40 fixtures of gas pockets (steam under mercury) are the one place where a run stops on an assertion, and the assertion is the tree's own (`LiqViscosity: the Laplacian does not fit a signed word`, the open bound of the pressure stages, B4): **the tree stops in 2 of the 40, FX in 0, LV in 0** (part 3's arm LU in 4: that was `loudfall` reading a pocket's gas as a second liquid, section 2). LV with `rounds4` stops in 0. LV with `seatshare` stops in 0 (`logs/LX/pockets.log`: 40 rows, no script error). No other run of this part met a script error or a failed assertion (`logs/tables4/script_errors.txt`). The books (every amount accounted for) are exact in every run (`logs/tables4/books.txt`).

### What it costs to run

- **Counted steps** (the walks a plan thread makes, the measure spike 5 fixed): on the poured state at tick 57, **6 802 a substep for FX's 6 209 (9.5 % more) and 220 in the heaviest thread for 205**; on the one-liquid state 1 162 and 48, FX's figures to the step. The brief's limit was a quarter over FX (7 761). `rounds4` and `seatshare` add nothing to these counts.
- **On the device** (spike 6, **FX's figures, not LV's**: LV was not put on the device): the settle phases of the heavy substep about 1.5 ms (spike 6's report, its section on cost) for the tree's 29.8 ms; a poured tick 30 ms on average and 50 ms at its longest for the tree's 96 ms and 349 ms. LV's device form is two lines a change in section 6; no shader was written or changed in this part. No time was measured in this part.

### What is still not known

1. **Whether `seatshare` holds over the whole ring.** It was built at 03:43 of this part and judged on the family in two samples, the pockets, the fixtures, five bare scenes, pour:Water in two samples, the order set, the deep bowl and one run of the vessel (section 3). It changes every scene's course, and the rows, the second pours, w:three, the game scenes and the sets of section 4 were not run under it.
2. **The candidate's second samples of the pours.** LU's logs turned out not to stand for LV where a pour runs (section 2), so the pours were run again under LV itself late in this part: every first sample is in, and the second samples of pour:Water, pour:Mercury, pour2:mw and pour2:wm; **the second samples of w:three and w:pour2:Oil:Water under LV were not run**, so those two scenes stand on one sample of the candidate (w:three's first sample is LU's run to the bit; LU's second sample of it was sorted at 92).
3. **Why the pool's swing grows after the pour stops under the flat law, and the jolt of the vessel at ticks 177 to 180 under FX with `lone`** (15 846 particles moving where 6 555 moved four ticks earlier): read from the logs, not traced to a line of the law. Under LV with `seatshare` the jolt is not there (4 424 and 4 312 particles moving at those ticks) and the pool's net sideways momentum dies within 8 ticks of the stop (261 thousand millions at the stop, 30 at +8; the tree's largest after the stop is 72.7, FX with `lone`'s 552.8).
4. **LV on the device.** No shader was written for `lone`, `liqfall`, `loudway` or the two switches; the only cost known for LV is the count of steps (9.5 % over FX). `lone` acts at the tick boundary, outside the plan threads; what its divide costs on the device was not looked at.
5. **Pools deeper or wider than the vessel, and deep pours of two liquids.** Row 1 shows in both deep pours of one liquid that were run and in none of the shallow ones; no deep pour of two liquids was run longer than deep:Water and deep:Mercury at their 60-tick cut (both better than the tree's there).
6. **The tree's scatter on the sets of section 4**: the tree has one sample there, so a difference there was read without the second sample's check; and the course (D) has no yardstick outside the family and the game scenes. g:wash's course differs from the tree's in one sample of two.
7. **`rounds4` and `seatshare` together**: run on the 53 fixtures and three bare scenes with the boundary only (`logs/fixtures4/LZ_boundary.txt`, `logs/LZb`): against the tree nothing worse and nothing drawn later; the lone cell of oil asleep at 114 and 59 (the tree 114 and 58), the row of mercury at 43 (45); fixtures wrong at the end 2 (the tree 8), never at rest 1 (3). Not on the family or anything else.
8. **Nothing windowed ran**: every figure of this part is the twin's, headless.

### The choices that are the owner's

No recommendation is made here. Each choice with what it costs:

1. **Which law the settle stage is.**
   - *The tree's (today's).* Exact rest and exact sleep; on the device its stage takes 29.8 ms of the heavy substep and a poured tick is 96 ms on average and 349 ms at its longest (spike 6). Its own flaws on screen: 25 and 33 stranded drawn cells in the family, a denser liquid drawn over a lighter on 838 and 873 scene-ticks, 8 of 53 fixtures wrong at their end, 2 of 40 gas pockets stop the solver.
   - *FX (what spike 6 put on the device).* About 1.5 ms for the stage, a poured tick 30 ms on average and 50 ms at its longest. Drawn worse than the tree in the things parts 1 and 2 listed (stranded film cells and the vessel's end strip, two settles 11 and 20 ticks later, five sealed wells that never rest, a3:5 unsorted for 128 ticks or for good, the vessel still 9.2 s later).
   - *LV (FX and three sentences).* The five rows above: a deep pool shimmers for about 2 to 9 s longer after a pour; a drop on a ledge; two sealed wells; one more flicker on the oil dam; a lingering drop and a leaning wash in one sample of two. The prices above. 9.5 % more counted steps than FX; not on the device.
2. **`seatshare`, in or out.** In: the deep bowl is the tree's within 4 ticks and the vessel, in its one run, stops moving as the tree's does (no particle moving from +37 for +35; asleep at +94 for +79 and LV's +139; 348 drawn changes after the stop for the tree's 371 and LV's 754) and its picture is still 7.2 s after the stop for the tree's 3.1 s and LV's 11.8 s, the end flat; in the family nothing is later or worse than the tree in two samples and 6 scenes are sooner; two of the three three-liquid fixtures that never slept come to rest; the oil dam's flicker is gone; the row of mercury sorts at 41 for the tree's 43. Costs: one multiplication and one division for a particle that receives a share; it is a new sentence of the law that changes every scene's course, and most of the ring has not been run under it (item 1 of the list above). Out: row 1 stands as it is.
3. **`rounds4`, in or out.** In: a lone cell of a lighter liquid under a heavier rises as under the tree (asleep at 114 and 59 for the tree's 114 and 58); the family's end hashes do not change; the bound on a two-liquid pair's thread is 20 walks of its lists for 17, the count on the poured state unchanged. Not run on second samples, the pours or the sets of section 4. Out: such a cell stays where it is; on screen the two are the same (`pictures/part4/sheet_rise_oil.png`: no cell is drawn as oil from tick 7 either way).
4. **Whether a state that is right on screen and never asleep is accepted** (the goal as relaxed on Dec 24): under LV three fixtures of three liquids and one sample in five of a3:5 (a 680th of a cell crossing one face); with `seatshare` one of the three fixtures (f:three_keys).
5. **Whether the gates K1 and K5 of pour:Water may stay unmet**, as they are under FX: under LV pour:Water is at rest 63 ticks after the stop in the first sample (the gate is 50; the tree 35, FX 32) and 41 in the second (the tree 30), so K1 fails in one sample where the tree and FX pass; K5 (its pit) fails as under FX. By the two-sample rule the time is the same as the tree's. With `seatshare` the first sample is at 54.
6. **Whether the undrawn bead of gen:2:11:11:2 is a blocking finding**: by the judging tool's letter it is an end state worse than the tree's; on screen the two laws draw the same 30 cells. With `seatshare` it is not there.
7. **What comes before amendment 3 is written**: nothing more; or the candidate (with or without the two switches) over the whole ring in two samples; or the candidate on the device first (item 6 of the brief, not done). Each of the last two is about a part of this size.

## 2. `loudfall` and gas (item 1)

**The switch is `liqfall`; with it in `loudfall`'s place no gas-pocket fixture stops the twin (0 of 40, each on FX's end hash), and it differs from `loudfall` only where a pair holds gas.**

**How gas enters a pair** (`settle_pair.gd`): a gas particle is classed by its density as a liquid is, so its class is counted in the pair's classes, its amount in the pair's sums and fills; it takes no part (it is never a giver or a receiver) unless the pair holds gas alone, which is read as a loud pair. So a pair of mercury and steam has two classes, `loudfall`'s "two classes or more" is true of it, and the mercury over a pocket was asked down by gravity through a loud pair.

**The sentence** (in place of part 3's sentence 2): *a loud vertical pair whose gravity guard is open, whose particles that are no gas are of two classes or more and whose upper cell is typed FLUID asks its single transfers with gravity, as a quiet pair does; every other loud pair, and every pair whose guard is closed, asks them without gravity (relief only).*

**Can the plan thread make the statement from words it already reads?** Yes. The gather's walk already reads each particle's kind word (S4's "gas beside" test and C11's reading of a pair that is gas alone) and its class; the count of classes among the particles whose kind is no gas is one more counter in that walk. No walk is added, no word is read that was not read, and the cost count is LU's to the step (6 802 on poured at tick 57, section 6).

**The pockets** (`logs/LV/pockets.log`): 40 rows, no script error, the 40 end hashes equal FX's (`tools/p4_hash.py logs/LV logs/FX --only pockets`). The tree stops in 2 of the 40, FX in 0, LU in 4.

**The hash check against LU.** The brief's premise, that no family scene holds gas, is not so: seven family scenes hold a bubble of gas for 3 to 5 ticks (substance id 1 in their course lines; 120 146 q in gen:2:3:8:4), and in exactly those seven LV's end hash differs from LU's: gen:2:3:8:4, gen:2:3:11:4, gen:2:3:13:4, gen:2:6:13:4, gen:2:11:8:2, gen:2:11:8:4, gen:2:11:13:4. The other 51 family scenes end on LU's hash. So the family was run again under LV in both samples, and everything else LU ran that could hold gas (the pockets; a3:5 with its inputs 1 to 4 ticks later). Judged by the two-sample rule, LV against LU over the family (`logs/tables4/judge_LV_LU.md`): nothing later, nothing worse, nothing sooner and nothing better on any measure, drawn or not, in the 58 scenes with two samples an arm. In the second sample 50 of 58 end on LU's hash; the 8 that do not each hold a bubble for 4 to 7 ticks (a5 among them, which holds none in the first sample: which scenes trap one depends on the course). a3:5 with its inputs 1 to 4 ticks later ends on LU's hash in 4 of 4 (`logs/LVs1` to `LVs4`): the sliver of part 3's row 5 stands as it was (sorted from 35, 29, 35, 46; at rest 40, 35, never with 1 540 q unsorted, 51).

**Where LU's logs stand for LV: only where it was checked, and not where a pour runs.** I first took it that a scene whose course lines under LU show no third substance at any tick ran no pair with gas, and so is the same run under LV (gas enters a run only at a tick boundary, where the cell world's trapped gas is spawned as particles, `stage_spawn.gd`; a course line is printed every tick). **That is not so.** Of the three check runs under LV, g:poured ends on LU's hash, and **pour2:mw and w:pour2:Oil:Water do not** (`logs/tables4/hash_LV_LU.txt`), though neither log, LU's or LV's, shows gas in any course line. Their course lines are LU's to the last figure for 153 and 60 ticks and then part by a little; w:pour2:Oil:Water parts at tick 61, while only oil is in the vessel, and with one liquid the two switches can give different answers only where gas is the second class. So a bubble can be born at a tick boundary and be gone before that tick's course line is printed (read from the logs, not traced to the particle). LU's logs are LV's where the end hashes were compared: g:poured, the rows (19 of 19), the five bare scenes with the boundary (5 of 5), a3:5 with its inputs 1 to 4 ticks later (4 of 4), 51 and 50 of the family's 58; and the fixtures (judged, no finding). Everywhere else LV needs its own runs, and they were made late in this part (`logs/LV`, `logs/LVs`): the first samples of pour:Water (LU's hash), pour:Mercury (not LU's: a pour of one liquid, so gas again), pour2:mw and pour2:wm (not LU's), w:three (LU's), w:pour2:Oil:Water (not LU's), g:fill and g:poured (LU's), w:idle; the second samples of pour:Water (LUs' hash), pour:Mercury, pour2:mw (not LUs') and pour2:wm (LUs'). The second samples of w:three and w:pour2:Oil:Water were taken out of the queue for want of time. They are judged in section 4.

## 3. The wide pool (item 2)

**In short.** The end strip is `lone`'s to cure and it does (the controller's run). The long motion has a cause that the figures bear out and a change built for it. Under the flat law a deep pool carries about twice the motion while it is poured into and goes on swinging after the stop; under the tree it does not. The two laws level the same amounts; what differs is how much motion the stage takes out: the tree's stage passes two to three times as many whole particles through faces, each crossing seats its particle (velocity 0 on that axis), and so the tree's stage lowers the pool's sideways motion about four times as much a substep. The flat stage moves the same liquid mostly as shares, which take no motion out and on the vertical axis put some in. `seatshare` makes a share arrive at rest as a crossing does. With it the deep bowl's picture is still 4 ticks after the tree's (23 without it) and in the vessel no particle moves from 37 ticks after the stop for the tree's 35 and LV's 60; a thin layer along one wall still thins for 4 s more, so the vessel's picture is still 7.2 s after the stop for the tree's 3.1 s and LV's 11.8 s. It has not been judged over the whole ring.

### 2a. A cheap scene

A new runner scene, `w:bowl:<width>:<height>` (`spk_run96.gd`): the tree's cauldron of that size, water laid full below its widest row, the spigot over the middle column in the rim row until the widest row's worth is poured, then `P4_AFTER` ticks. `w:bowl:96:72` is width:vessel itself. `tools/p4_bowl.py`, `logs/tables4/bowls.md`; ticks are from each run's stop:

| scene | arm | moving at the stop, +12, +20, +32, +48 | motion 0 from | drawn changes +1 to +30, +31 to +60, +61 to +90, later | last drawn change | end spread q |
| --- | --- | --- | --- | --- | --- | --- |
| 48 by 12 (pour to tick 88) | the tree | 778, 0, 0, 0, 0 | +11 | 31, 10, 5, 0 | +74 | 109 884 |
| | FX | 893, 7, 0, 0, 0 | +15 | 75, 0, 0, 0 | +11 | 59 427 |
| 64 by 16 (to 120) | the tree | 1 388, 395, 24, 0, 0 | +22 | 113, 0, 3, 3 | +101 | 157 056 |
| | FX | 1 314, 345, 0, 0, 0 | +15 | 88, 0, 0, 0 | +30 | 109 843 |
| | FX + `seatshare` | 1 407, 211, 1, 0, 0 | +21 | 98, 0, 0, 0 | +13 | 63 912 |
| 96 by 16 (to 184) | the tree | 1 067, 34, 0, 0, 0 | +14 | 35, 12, 7, 20 | +136 | 160 882 |
| | FX | 1 422, 223, 0, 0, 0 | +16 | 82, 11, 17, 13 | +117 | 129 963 |
| **32 by 72** (to 56) | the tree | 2 764, 2 527, 1 535, 0, 0 | **+32** | 273, 0, 0, 0 | **+26** | 35 683 |
| | FX | 4 407, 3 761, 2 628, 178, 47 | **+52** | 298, 28, 0, 0 | **+41** | 60 516 |
| | LV (in one liquid: FX with `lone`) | 4 358, 3 866, 2 710, 611, 89 | **+58** | 420, 109, 0, 0 | **+49** | 49 594 |
| | **LV + `seatshare`** | 3 400, 2 866, 1 429, 37, 0 | **+36** | 269, 0, 0, 0 | **+30** | 29 982 |

**The shallow bowls do not show it, whatever their width: there the flat law comes to rest no later than the tree by the rule's 10 ticks, and its last drawn change is the sooner in all three. The deep narrow bowl does** (`w:bowl:32:72`: the vessel's depth and fall, 28 columns at its widest, 146 ticks for the vessel's 330): under FX motion 0 twenty ticks later, the last drawn change fifteen ticks later, 60 % more particles moving at the stop; under the candidate LV 26 and 23 ticks later, with twice the drawn changes after the stop (529 for 273: `lone` spreads the surplus as a layer one cell high over the whole surface, drawn until about tick 105; `pictures/part4/sheet_bowl_32_72.png`, `anim_bowl_32_72.gif`). So it is the depth of the pool and of the fall that brings the difference out, and the width that stretches it (the vessel: +66 for +35). This is the scene the candidates were tried on; the vessel was run once, at the end (2d).

### 2b. The mechanism: one figure a candidate

The two laws were run on one and the same state (`tests/perf/liquids/settling/spk_stage4.gd`, behind `P4_STAGE`: a copy of the tick's state is taken through a substep's stages up to the settle stage, then the four phases of each law run on copies of that; `tools/p4_cross.py`, `tools/p4_bowl.py --stage`; `logs/tables4/stage_cross.md`).

| candidate | the figure | so |
| --- | --- | --- |
| (i) the flat stage levels less a substep, and the heap stands longer | the levelling still open in every pair after one stage, 19 of the tree's states of the pour into 64 by 16: 477.6 cells after the flat stage, 471.2 after the tree's; amounts moved 42.7 cells for 48.6. On 15 of FX's states of the pour into 96 by 16 (`P4R` lines of `logs/BFX2`): of 4.12 cells of room under liquid the flat stage leaves 2.58 and the tree's 4.05; of 1.67 cells of compression 0.58 and 0.41 | no: within a tenth, and the flat stage fills more room |
| (ii) **the tree's stage takes motion out, the flat stage does not** | whole particles through faces, 19 states of FX's pour into 64 by 16: the tree 886 down, 863 up, 471 sideways; the flat stage 353, 59, 294. The motion those crossings carried and lost (amount times speed): 3.08M sideways and 2.71M vertical for 0.90M and 1.39M. The stage's whole effect on the sum of \|momentum\|: the tree lowers it 3.87M on x and 2.93M on y; the flat stage 1.02M and 0.84M. On the tree's own states: 1.3 % of the sideways motion a substep for 0.3 %. On four states of the vessel's own pour (FX's run of `w:bowl:96:72`, ticks 96 to 120): 2.3 % for 0.6 % on x, 0.8 % for 0.2 % on y, with 580 and 594 particles through faces sideways and vertically for 302 and 323. In the deep bowl on the tree's states the flat stage **raises** the vertical sum (by 0.68M in 6 states, where the tree's lowers it 1.35M): a share into a moving particle makes more of the liquid move at that speed | **yes** |
| (iii) the flat law's larger particles | at the end of 64 by 16 FX holds 2 561 particles for the tree's 2 938, none over half a cell in either; and (ii)'s figure is the same on the tree's own states, which are the tree's particles | no |
| (iv) more loud pairs under the flat law | loud pairs during the pour into 32 by 72: 176 to 198 horizontal for the tree's 127 to 133; the sum of \|momentum\| 31 to 39M on x for 14 to 16M, 79 to 92M on y for 42 to 45M (`logs/tables4/pour_32_72.md`). In the shallow bowls 1.1 to 1.3 times the tree's | a consequence of (ii), and the size of it: twice the motion in the deep pool |
| (v) the controller's: a thin top layer levels slower under the flat law | laid films with the tick boundary, `b:film:64:2:12:3` (three eighths of a cell along 12 columns at each wall of a pool 64 wide): drawn changes 26, 8, 2 in the windows of 30 ticks and the last at tick 63, under the tree and under FX alike; `b:film:64:2:12:6`: 38, 2 and 39, 1, the last at 31 under both | no: a film levels at one speed under both laws |

**What the vessel's own logs show** (the controller's runs; `tools/p4_slosh.py`, `logs/tables4/vessel_slosh.md`). The scene's net momentum on x, in thousands of millions: under the tree it is at most 72.7 after the stop and under a tenth of that from +21. Under FX it grows after the stop to 445.6 at +15 and changes sign twice before it is small at +40: the pool swings from wall to wall. Under FX with `lone` it is 552.8 at the stop, after a jolt in ticks 177 to 180 (+3 356, -4 301, -24, -2 852 in four ticks, 15 846 of 17 800 particles moving where 6 555 moved the tick before), and small from +26. Particles with a velocity at +16 and +32: the tree 2 175 and 12; FX 7 805 and 3 636; FX with `lone` 6 451 and 1 694. In the deep bowl the tree's pool swings too (286.5 at +14) and is still at +32.

**The picture, tick by tick** (`tools/p4_text.py`, `tools/p4_rows.py`, `tools/p4_bulk.py`). At the stop both laws show a thin layer in row 38, over the full row 39: the tree's over 38 columns, FX's over 78 (the same water is in the vessel, so FX's pool under it holds less: the room is spread in cells that are drawn full). The tree's layer is gone by tick 216, all at once, as its pool comes to rest. FX's pool is still swinging then, its layer stands at both walls and thins there column by column until about tick 300. During the pour the tree's drawn changes are over the surface (512 of 722 in ticks 150 to 184); the flat arms' are under it (FX with `lone`: 706 of 1 560 in rows 41 and deeper for the tree's 47, and 1 011 of the 1 560 a cell going between the full and the partial tone for the tree's 226; FX the same way, 645 of 1 277 in rows 40 and deeper for the tree's 64): rooms that are passed along in the pool.

**Not traced**: the jolt of ticks 177 to 180 under FX with `lone` (what in the substep sets nearly every particle of the pool moving in one tick), and why the swing grows after the stop under FX. Both are the substep's own stages acting on the state the flat law leaves; the settle stage gives no particle a velocity.

### 2c. The flicker and the strip

**The late drawn changes are not a cell going back and forth.** From tick 245 on every one of them is a cell of row 38 going from the partial tone to not drawn, once, column by column toward a wall (`tools/p4_late.py` on the controller's logs: FX 13 cells in 12 ticks, columns 8 down to 2 and 74 up to 79; FX with `lone` 32 cells in 27 ticks, columns 16 down to 2 and 77 up to 93). It is the layer of 2b thinning under the drawn threshold (a sixteenth of a cell). The bowl 96 by 16 shows the same march under both laws, the tree included (toward the middle there).

**The strip is the dead band's slope ending in a lone particle.** A layer on a pool rests as a slope of about 1 900 q a column: under twice SHARE_MIN_Q (1 024 q), two neighbours no longer share. Laid as a film and left (`logs/BFXc`, `logs/BLV`, the film scene with `SPK_CELLS=1`): under FX, and under the tree to within 400 q, the slope runs from 184 764 q at the wall down to a foot of 130 045 q that is **one particle beside an empty cell**; four columns between the two feet stay empty (60 cells drawn, spread 185 158 q). One particle cannot be shared into an empty cell under the flat law's delivery. Under LV (`lone` halves it) the feet meet: 64 cells drawn, the largest step between neighbours 2 039 q, spread 59 549 q, the last drawn change at tick 31 for 63. In the vessel the controller's run shows the same: flat with `lone`, a strip of 14 cells without.

### 2d. A change: `seatshare`

**The sentence** (to the apply of one particle): *a particle that receives a share through the pair's face has its velocity on the pair's axis multiplied by its amount before over its amount after, floored toward 0: the amount that passes arrives at rest on that axis, as a particle that crosses whole does (S9's seat).* A crossing's change, which stays in its own cell, is not seated. It keeps the form: the apply thread of the receiving particle reads its own amount and the amount it is given, and writes its own velocity word; no walk, no loop, nothing valued (the device lines are in section 6). The receiver's own momentum on the axis is kept to the rounding; what the passed amount carried is taken out.

**On one state** (`P4_ARM2`, the deep bowl's pour): with `seatshare` the flat stage lowers the sum of \|momentum\| by 2.87M on x and 2.79M on y, where FX's lowers 1.69M and 0.74M and the tree's 5.67M and 4.43M (FX's states); on the tree's states 1.40M and 0.90M for FX's 0.37M and -0.68M and the tree's 1.18M and 1.35M.

**On the bowls** (`logs/tables4/bowls.md`, `bowl_32_72.md`, `pour_32_72.md`; the table of 2a):

- **the deep bowl, the candidate with `seatshare` (`logs/BLS`) against the candidate without (`logs/BLV`) and the tree (`logs/BR0`)**: motion 0 from +36 for LV's +58 and the tree's +32; the last drawn change +30 for +49 and +26; drawn changes after the stop 269 for 529 and 273; particles moving at the stop 3 400 for 4 358 and 2 764; the end's spread 29 982 q for 49 594 and 35 683. During the pour the pool's sum of \|momentum\| is 22M on x and 58 to 59M on y, for LV's 30 to 37M and 77 to 89M and the tree's 14 to 16M and 42 to 45M: about two thirds of the way from the flat law to the tree. No script error, books exact.
- the bowl 64 by 16, FX with `seatshare` (`logs/BFS`) against FX and the tree: motion 0 from +21 for +15 and +22; the last drawn change +13 for +30 and +101; the end's spread 63 912 q for 109 843 and 157 056. The pour's momentum is FX's there (10.1M on x in ticks 90 to 119 for 10.8M; the tree 8.1M): in a shallow pool there is little to take out.

- **the full-width vessel, the candidate with `seatshare`** (`logs/VLS`, one run of this part's scene `w:bowl:96:72`; **it ended at 05:51, 140 ticks after the stop; no script error, books exact**) against the controller's runs of the tree and of FX with `lone` (which is LV in one liquid; `logs/controller/vessel/`). The two runners can be set side by side: this part's scene under FX (`logs/BFX`) follows the controller's FX run of width:vessel to within 15 particles in the count of those moving and to the printed figure in net momentum at every fourth tick from 16 before the stop to 36 after it, and has 743 drawn changes in ticks 185 to 214 for the controller's 741.

| the vessel, ticks from the stop (184) | the tree | FX with `lone` | LV with `seatshare` |
| --- | --- | --- | --- |
| particles moving 8 and 4 ticks before the stop | 3 571, 3 381 | 6 555, 15 543 (the jolt) | 4 471, 4 312 |
| particles moving at the stop, +12, +20, +32 | 3 312, 2 827, 495, 12 | 10 588, 7 570, 4 854, 1 694 | 4 132, 3 079, 1 610, 69 |
| no particle moving from | +35 | +60 | +37 |
| largest net momentum on x after the stop (thousand millions) | 72.7 | 552.8 | 261.0 at the stop, 56 at +4, 30 at +8 |
| drawn cell changes, ticks 185 to 214 | 368 | 598 | 325 |
| drawn cell changes, ticks 215 to 244 | 3 | 124 | 18 |
| drawn cell changes later | 0 | 32 (to +118) | 5 |
| the last drawn change | +31 | +118 | +72 |
| first asleep | +79 | +139 | +94 |
| the end | flat, spread 90 395 q | flat, spread 109 710 q | flat (row 39 drawn full from wall to wall, nothing drawn over it), spread 102 516 q |

  During the pour the pool's sum of \|momentum\| is 24 to 26M on x and 55 to 62M on y, for FX's 44 to 59M and 91 to 107M in the same scene (`logs/BFX`); drawn changes in the last 35 ticks of the pour 938 (the tree 722, FX 1 277, FX with `lone` 1 560). One thing stands out and was not looked into: through the last 16 ticks of the pour the pool's net momentum on x stays between -261 and -576 under LV with `seatshare`, where the tree's goes between -32 and +69: a steady figure of one sign, not a swing. The 23 drawn changes later than 30 ticks after the stop are all in row 38 (the row over the widest row): 3 cells becoming drawn at +31 to +33 and 20 going from drawn partial to not drawn, once each, column 23 down to column 4 along the left wall (`tools/p4_late.py`): the same thin layer thinning as under LV, on one side and sooner. So with `seatshare` the vessel's motion is the tree's (it stops within 2 ticks of the tree's), and what is left of row 1 is the thin layer's tail: 23 drawn changes over 4 s where the tree has 3 (`logs/VLS/run96__w_bowl_96_72.log`; `pictures/part4/sheet_vessel_seatshare.png` beside FX's run of the same scene).

**On the rest of what it ran on** (arm LX = LV with `seatshare`: `logs/LX`, `logs/LXs` with the inputs a tick later, `logs/LXb`, `logs/fixtures4/LX_boundary.txt`; no script error in any of them, books exact):

- **the family, two samples, against the tree** (`logs/tables4/judge_family_LX_R0.md`): nothing later and nothing worse on any measure; sooner on a drawn time in 6 scenes (a3:4, a6, gen:1:11:8:2, gen:1:3:8:4, gen:1:6:8:2, gen:2:6:11:2); end state better in 7 and in q in 1; stranded drawn cells 0 and 1 for the tree's 25 and 33; the undrawn bead of gen:2:11:11:2 is not there. Against LV (`judge_family_LX_LV.md`): nothing later or worse.
- **the 40 gas pockets**: no stop (the end hashes are no longer FX's: `seatshare` acts in every share).
- **the 53 fixtures with the boundary, against LV** (`judge_fixtures_LX_LV.md`): nothing drawn later, nothing worse; f:three and f:three_uneven, which never sleep under LV, are at rest at 217 and 115 (the tree: never, and 204); wrong at the end 3 for LV's 5 and the tree's 8; never at rest 1 (f:three_keys) for 3 and 3. With `rounds4` as well (`LZ_boundary.txt`, `judge_fixtures_LZ_R0.md`): wrong at the end 2, never at rest 1, the lone oil cell sorted from 27; against the tree nothing worse.
- **five bare scenes with the boundary** (`judge_bare_LXb_R0.md`, `judge_bare_LXb_LVb.md`): the oil dam's flicker 0 for LV's 10 and the tree's 9 (no particle moving from 68 for the tree's 55, not drawn); the row of mercury sorted at 41 for LV's 66 and the tree's 43; the lone cell of oil does not rise (that is `rounds4`'s).
- **pour:Water, two samples, against the tree by the rule** (`judge_pour_LX_R0.md`): nothing later or worse; in the first sample at rest 54 ticks after the stop (the tree 35; K1's 50 is not met there either) with the end's spread 60 953 q for 41 706; in the second the tree's figures.
- **the order set**: plain and reversed give one hash in 4 of 4 scenes (`logs/LX/order.log`); judged against LV nothing later or worse; the run with the threads shuffled was not made for it.

**What it was not run on**: anything else. It acts in every share of every pair, one liquid or two, so it changes every scene's course, and the candidate with it would have to be judged over the whole ring in two samples before it is called the same or better. That was not done: this part had the time for the bowls and one vessel run.

**The choices, and what each costs** (the owner's):

- **Leave it out**: row 1 of section 1 stands. The vessel under LV: the picture still 11.8 s after the stop for the tree's 3.1 s, the deep bowl 4.9 s for 2.6 s; the end flat.
- **Take `seatshare`**: on what it ran on, the pool behaves as the tree's (the deep bowl within 4 ticks; the vessel's motion within 2 ticks, its picture still 4.1 s after the tree's where LV's is 8.7 s after), the family, the fixtures and the bare scenes are not worse anywhere and better in several places. What it costs: a multiplication and a division in the apply of a particle that receives a share (no walk, no count in the plan); a new sentence of the law; and the candidate with it has not been judged on the rows, the second pours, w:three, the game scenes or the sets of section 4, nor run with the threads shuffled. The steady net momentum during the vessel's pour is unexplained.
- **Another lever on the same cause** was looked at and does not work: `greedy` (a single transfer passes over a particle too large to go whole and takes the next) adds a fifth to the crossings and does not lower the pool's momentum (`logs/BFG`).
- **Not looked at**: taking motion out in another stage (the viscosity or the pressure stage); they are the tree's and were not touched.

## 4. The sets not run before (item 3)

**In short: under LV none of the sets that no arm with `lone` had run shows anything later than the tree or than FX, drawn or not, or anything worse that is drawn, by the two-sample rule (one end state is worse in an amount no cell shows: the long idle's pool, which is pour:Water's, spread 61 093 q for 41 706); every gate the probe has over them passes, K3 complete, in both samples (the two gates that fail are pour:Water's, in a set that was run before); the order set gives one hash plain, reversed and shuffled; no run met a script error; the books are exact.** The one finding of the judging tool in all of LV's own runs is the undrawn bead of gen:2:11:11:2 (section 1). The tree had never run the nine sink scenes in this spike; they were run under it in this part (`logs/R0k`) so that the rule had a reference.

**What ran** (LV's own runs of this part: first sample `logs/LV`, second sample `logs/LVs`, inputs a tick later; the tree's and FX's samples are parts 1 to 3's; where the tree has one sample the rule ran with one):

| set | scenes | LV's samples | against the tree, by the rule | against FX, by the rule | LV's end hash equals FX's in |
| --- | --- | --- | --- | --- | --- |
| family | 58 | 2 | nothing later; sooner 4 drawn, 3 not drawn; end state better 7, better in q 1; "worse" 1 (the undrawn bead) | nothing later; the same bead; sooner 2 (a3:5, gen:1:3:8:4); end state better 9, better in q 2 | (differs: `lone`) |
| pockets | 40 | 1 | no stop (the tree stops in 2) | 40 of 40 on FX's end hash | 40 of 40 |
| outside (lay, thin, t3:1, a1w) | 8 | 2 | nothing later or worse | nothing | 7 of 8 |
| heap | 4 | 1 | nothing | nothing | 4 of 4 |
| flips (four family scenes with the type-flip trace) | 4 | 1 | the family's rows again (the same hashes) | | |
| order | 4, each plain and reversed, and shuffled (`logs/LVcost/LVshuf`) | 1 | the tree ran no order set in this spike | sooner: order:a3:5 drawn sorted 23 for 44; better: order:fill:11/16 | 0 of 4 |
| sink | 9 | 1 | nothing later or worse on any measure, 9 of 9 (the tree's reference was run in this part, `logs/R0k`: the tree had not run the sinks in this spike) | nothing | 9 of 9 |
| game | 6 | 1 | sooner, not drawn: game:poured at rest 39 for 77 | the same | 2 of 6 |
| odd | 4 | 1 | sooner: odd:three drawn-still 35 for 79 and at rest 73 for 191; odd:pocket motion 0 from 2 for 14; better in q: odd:pocket, odd:sealed | better in q: odd:three | 2 of 4 |
| deep | 2 | 1 | better: deep:Water (no stranded cell for 1), deep:Mercury (spread 39 794 q for 97 623; motion 0 from 30 for 45) | better, both | 0 of 2 |
| the game's wash and laid scenes (g:wash, g:laid) | 2 | 2 | nothing | nothing | 1 of 2 |
| g:fill, g:poured | 2 | 2 (the first samples run again under LV: LU's end hashes, 2 of 2) | nothing later or worse | nothing | |
| the second pours of the sandbox (w:second:Mercury, w:second:Water) | 2 | 1 | sooner: w:second:Mercury drawn-still 15 for 38; better in q: both (spread 37 513 q for 70 447; 51 988 for 72 643) | the same two | 0 of 2 |
| the long idle (w:idle) | 1 | 1 | nothing later; no drawn change in the idle ticks (0 after tick 130, as under the tree and FX), the picture still from 76 (the tree 73); worse in q: the end's spread 61 093 q for 41 706 (it is pour:Water's pool) | the same, FX's spread 29 704 | 0 of 1 |
| the bare scenes without the boundary (b:column, b:sink:Mercury, b:fall:Mercury, b:rise:Acid, b:riserow:Oil, b:dam:Acid, b:dam:Mercury) | 7 | 1 | nothing | nothing | 7 of 7 |
| rows | 19 | 1 (on LU's hashes, 19 of 19) | later, not drawn: rows:drop:oil at rest 20 for 9 (part 3's row); sooner: rows:rec:acid_water | nothing | |
| the pours of one liquid (pour:Water, pour:Mercury) | 2 | 2 | nothing later or worse by the rule (pour:Water at rest 63 / 41 for 35 / 30; its spread 61 093 / 49 944 q for 41 706 / 32 403; pour:Mercury's spread 36 789 q for 57 334) | pour:Water's spread worse in q (FX 29 704); pour:Mercury at rest sooner (23 for 35) | |
| the pours of two liquids (pour2:mw, pour2:wm) | 2 | 2 | nothing later or worse. pour2:mw: the picture still 46 / 34 ticks from the second stop for the tree's 41 / 29. pour2:wm: drawn sorted 0 / 7 for 18 / 16, the picture still 11 / 12 for 20 / 19, at rest 56 / 51 for 110 / 39 | later, not drawn: pour2:wm at rest 56 / 51 for FX's 26 / 32 | |
| three liquids in the sandbox (w:three) | 1 | 1 (LU's hash) | later, not drawn: sorted 118 from the stop for 28 / 37; sooner on screen: still at 18 for 118; better in q | sooner (still 18 for 37; FX never sorts it) | |
| oil then water in the sandbox (w:pour2:Oil:Water) | 1 | 1 | nothing later or worse (spread 36 653 q for 29 850; LU's was 64 506) | no particle moving from 16 for 28 | |
| the 53 fixtures and five bare scenes with the tick boundary | 58 | 1 | section 1's rows 2 to 4 and prices: no finding against LU (`judge_fixtures_LV_LU.md`; `logs/LVb` on LU's hashes 5 of 5) | | |

Tables: `logs/tables4/judge_own_LV_R0.md` and `judge_own_LV_FX.md` (all of LV's own runs at once, the pours in: 130 scenes against the tree, 174 against FX; against the tree: later 0; later and not drawn 2, rows:drop:oil and w:three; end state worse 1, the undrawn bead; worse in q 1, w:idle; sooner on a drawn time 7; end state better 10 and in q 7), `judge_sink_LV_R0.md`, `judge_family_LV_R0.md`, `by_set_R0_LV.md`, `by_set_FX_LV.md`, `verdict_R0_LV.md`, `verdict_FX_LV.md`. In most of the new sets the three sentences do nothing at all: the heap, the sinks, the bare scenes and seven of the eight outside scenes end on FX's end hash to the bit.

**The gates** (`tools/gates7.sh`, the probe's own gate reader over LV's logs): `logs/tables4/gates_LV.txt`, run again at 05:42 with LV's own pours in, **81 lines, 79 PASS**, over deep, family, flips, game, heap, odd, order, outside, pockets, pours, pours2, rows and sink; `gates_LVs.txt` (the second sample), 30 lines, 29 PASS. **K3 is complete in both** (family and outside together): under a sixteenth of a cell 66 of 66, within a 64th 35 (first sample) and 35 (second). H6 (the order set: 4 scenes, the hashes plain and reversed differ in none) passes, and the shuffled run gives the same four hashes (`tools/hashcheck.py logs/LVcost/LVshuf logs/LV`: 4 of 4). H2 over the pockets passes with 0 script errors (under LU it failed with 7). K9 (the sinks) and K6, K2 (the heap) pass. **Two gates fail, both on pour:Water in the pours set: K1 in the first sample (at rest 63 ticks after the stop, the gate is 50; the tree and FX pass) and K5 (its pit; FX fails it too, the tree passes).** In the second sample (`gates_LVs.txt`, run again at 05:47 with the pours in: family, outside, pours, pours2; **30 lines, 29 PASS**) K1 passes (pour:Water at rest 41 ticks after the stop) and K5 fails. K8 (the second pours asleep within the design's 100 ticks: +50 and +56, +35 and +51) passes in both.

**D, the course** (`tools/verdict.py` with the tree's second sample as the yardstick; it exists for the family and the runner's game scenes only): the family 24 scenes "different" and 34 unremarkable (FX in part 1: 25 and 33), of the same kinds as FX's: the poured water stays on the mercury where the tree lets it punch through (further left 10, higher 6, fewer drawn cells 5, its highest drawn liquid lower 3, less speckle 2, more momentum 1: fill:6/16). g:laid unremarkable in every measure in both samples; the two-liquid pours and w:three unremarkable in every measure; pour:Mercury's mercury 1.5 columns further left at tick 44 (the limit 1.4), as under LU. **g:wash, first sample: its drawn left edge is at column 38 at tick 37 for the tree's 46 (the yardstick's scatter 3, the limit 6) and its right edge at column 57 at tick 72 for 64 (scatter 2, limit 4): the wash runs further left; in the second sample (LVs against the tree's second sample) every measure of g:wash is unremarkable.** Under FX g:wash was unremarkable. One sample of two: not a finding by the two-sample rule's spirit, and not called "the same" here either. g:fill and g:poured, first sample (LV's own runs, on LU's hashes): g:fill's highest drawn liquid is at row 46 at tick 43 for the tree's 65 (a drop still in the air, 19 rows, limit 14: part 1's lingering drop, FX's 15 rows at tick 41); g:poured's water 2.4 columns further left at tick 66 (limit 2.0). In the second sample (LVs against the tree's second sample) every measure of both is unremarkable. So the drop of g:fill, like the wash, shows in one sample of two. For the other new sets there is no yardstick and no course verdict.

**E, physical sense** (`tools/escenes.py logs/R0 logs/FX logs/LV`, `logs/tables4/escenes.md`): the symmetric column (E1) keeps a drawn mirror image at its end under all three, and LV's run is FX's to the bit (centre of mass off by at most 0.11 cells at tick 2, the tree 0.23 at tick 5). Sinking, rising and the free fall (E2) are FX's to the bit: mercury falls free to the floor by tick 9 under all three, a cell of mercury sinks through water by tick 24 under all three, a row of oil rises by 258 under all three. The dams of acid and mercury (E3, E4) are FX's to the bit: the front within one column of the tree's at every tick, the order of the liquids by viscosity kept (mercury 36, acid 75 ticks to a still picture; the tree 35 and 73). The second pours (E5): no order fault, no floating cell, no flicker, no speckle at the end; drawn-still from 175 and 176 (the tree 198 and 176). E2's lone cell of oil is section 5.

## 5. The lone cell of oil (item 4)

**Traced, and cured by one switch, `rounds4`: an exchange is balanced in at most four rounds for three. With it the cell of oil rises as under the tree (b:rise:Oil asleep at 114 for the tree's 114, b:rise:Oil@17 at 59 for 58, r:oil sorted from 27 for 26), and nothing else that was run changes.**

**The trace** (`logs/P4_trace/r_oil_LV_trace.txt`: the fixture r:oil under LV with the tick boundary, the pair of cells 43 over 50; `SPK_DBG_CELL`). The state it sleeps in: each floor cell holds about a fifth of a cell of oil as two particles (82 394 q and 131 072 q in the traced cell) under a cell of water in eight particles of 131 072 q. The pair is paced (S18: gain 1 092 q a phase, cap 17 472 q).

1. Until the holders' credits reach their ceiling (65 536), the water side can deliver only the cap's share and the oil side nothing: there is no oil in the upper cell to receive a share, and `paceup` allows no whole crossing yet. The exchange is dropped as "nothing deliverable on a side".
2. With the credits at the ceiling the exchange is planned with `v` = 213 466 q (all the oil). Round 1: the water side delivers one due holder whole and a share, 148 544 q; the oil side both particles, 213 466 q. Unequal, so `v` is lowered to 148 544. Round 2: the oil side crosses the 82 394 q particle; the 131 072 q one stops the prefix, and its change has no taker (the only other oil particle is itself crossing): 82 394 q. Round 3, `v` = 82 394: the water side's due holder is too large for it, and it gives the cap's share, 17 472 q; the oil side 82 394. **Unequal after the three rounds: the exchange is dropped.** The credits stand at their ceiling, no word of the state changes, and the pool sleeps at tick 7 with all its oil under the water (`FIXC`: exchanges wanted 851, made 267, nothing deliverable 300, under the dead band 110, unequal after the rounds 174).
3. A fourth round would ask `v` = 17 472 q, which is at or over SIZE_MIN_Q (16 384): the oil side then delivers it as a crossing with change, and the two sides are equal.

**The switch** (`rounds4`, off by default): the loop of rounds in `_exchanges` runs four times. Its sentence: *in step 3, "balanced in at most three rounds" reads "in at most four rounds".* The bound on a plan thread grows by one round, which is two deliveries, under `3M` steps a class pair: `M * (2 + 2c + 13 * c(c-1)/2 + [c >= 2]) + c + c(c-1)/2`, which is `20M` for two classes (LV: `17M`) and `48M` for three (`39M`); one class is untouched. The device form: the fixed count of the rounds' loop is 4 for 3; nothing else.

**What it was run on** (LW = LV with `rounds4`):

| | LV (or LU where they are the same run) | LW | the tree |
| --- | --- | --- | --- |
| b:rise:Oil, with the boundary: first asleep | 7, never sorted | **114** | 114 |
| b:rise:Oil@17: first asleep | 7, never sorted | **59** | 58 |
| b:sinkrow:Mercury: first asleep | 68 | 68 (LU's end hash) | 45 |
| fixture r:oil: sorted from, at rest | never, 7 | **27, 29** | 26 |
| the other 52 fixtures (`judge_fixtures_LW_LU.md`) | | the same in every measure | |
| fixtures wrong at their end, of 53 | 5 | 4 | 8 |
| the family's 58 scenes, first sample | | LV's end hash in 58 of 58 | |
| the 40 gas pockets | 0 stop | 0 stop, FX's end hash in 40 of 40 | 2 stop |
| counted steps on poured at tick 57 (`logs/LWcost4`) | 6 802 | 6 802: no exchange of that state needs a fourth round | |
| the order set with the threads shuffled | LU's hashes in 4 of 4 | LU's hashes in 4 of 4 | |

In the 14 ticks of the trace under LW (`logs/P4_trace/r_oil_LW_trace.txt`) no exchange is dropped as unequal after the rounds (174 under LV) and 551 are made for 267.

**Not run under LW**: the family's second sample, the sets of section 4, the pours of one liquid (which `rounds4` cannot touch: an exchange needs two classes).

## 6. The candidate: the law, the bound, the cost, the device form

The candidate is LV: spike 5's flat law with `loudx` as part 1 wrote it, and three sentences. Sentences 1 and 3 are part 3's, unchanged; sentence 2 is changed in this part (section 2). `rounds4` (section 5) and `seatshare` (section 3) are switches of this part that are **not** in LV; each has its own sentence, bound and device lines in its section, and whether either goes in is the owner's.

### The sentences added to spike 5's law (`../spike-5/report.md`, section 2)

1. To the tick boundary's size rule, after "a particle over SIZE_MAX_Q is divided": **a liquid particle that is not in flight, holds at least twice SIZE_MIN_Q (2 * 16 384 q) and is the only live particle of its key in its cell is divided in two halves** (`lone`; unchanged).
2. To step 2 of the plan of one pair (the single transfers), in place of "in a loud pair, or with the guard closed, the optimum is asked without gravity": **a loud vertical pair whose gravity guard is open, whose particles that are no gas are of two classes or more and whose upper cell is typed FLUID (its fill at or over FLUID_FILL_Q = 524 288 q, half a cell) asks its single transfers as a quiet pair does, with gravity; every other loud pair, and every pair whose guard is closed, asks them without gravity (relief only)** (`liqfall`; changed in this part: part 3's `loudfall` counted the gas's class too).
3. To step 3 (the exchanges, which under `loudx` are planned in a loud pair too): **in a loud pair a particle that moves against the way a delivery would take it, on the pair's axis and at S5's speed (QUIET_SPEED_Q = 16 384) or more, takes no part in that delivery: it is not counted in the amount its class can give and the walk passes it over** (`loudway`; unchanged).

Nothing else of the law changes. The switches of parts 2 and 3 that are in the diff and off are part of nothing (report-3.md, section 5, lists them); so are this part's `greedy` (a diagnostic of section 3) and, until the owner says otherwise, `rounds4` and `seatshare`.

### The bound on a plan thread

`M` the particles of the pair's two cells, `c` its classes. Part 3's bound stands, `liqfall` adding one counter to the gather's walk and no walk:

    steps <= M * (2 + 2c + 10 * c(c-1)/2 + [c >= 2]) + c + c(c-1)/2

`4M` for one class, `17M` for two, `39M` for three. With `rounds4` the 10 is 13 (`20M`, `48M`). `seatshare` is in the apply thread: one multiplication and one division for a particle that receives a share, no walk.

### The cost counts (`../spike-5/tools/cost_arm.sh`, `logs/LVcost/cost/`, `logs/LWcost4/cost/`)

| state | | phase 0 | phase 1 | phase 2 | phase 3 | a substep | the heaviest thread |
| --- | --- | --- | --- | --- | --- | --- | --- |
| poured, tick 57 | FX | 1 691 | 1 601 | 2 030 | 887 | 6 209 | 205 |
| | LV | 1 920 | 1 809 | 2 162 | 911 | **6 802** | 220 |
| | LW (LV + `rounds4`) | 1 920 | 1 809 | 2 162 | 911 | 6 802 | 220 |
| fill, tick 52 (one liquid) | FX | 410 | 407 | 293 | 52 | 1 162 | 48 |
| | LV | 410 | 407 | 293 | 52 | 1 162 | 48 |

LV on poured: 9.5 % over FX's 6 209, inside the brief's quarter (the limit is 7 761); the most steps a particle of its pair 8.80 for FX's 7.23. These are LU's figures to the step: `liqfall` costs nothing counted. The crowd as laid (64, 256, 512, 1 200 particles in a cell) and scaled are spike 5's figures to the step (452 and 1 768 steps in phase 0 for 64 and 256). The states are the tree's at those ticks. `seatshare` was not counted: the counter counts the plan threads' walks, and it adds none.

### The device form, two lines a change (no GLSL was written; no shader or device file was touched)

- **`liqfall`**: the plan thread's gather already reads each listed particle's kind word and class; it keeps one more bit set a class (seen in a particle that is no gas) and the flag that asks the optimum with gravity becomes `quiet or (loud and guard and vertical and popcount(liquid classes) >= 2 and type[upper] == FLUID)`. No new word read or written, no walk.
- **`lone`** and **`loudway`**: part 3's lines (report-3.md, section 5), unchanged.
- **`rounds4`** (if taken): the constant of the rounds' loop in the exchange is 4; the loop's body is unchanged.
- **`seatshare`** (if taken): the apply thread of a particle whose order word says "receives a share through the face" already reads its own amount and the amount it receives and writes its amount; it also writes its velocity word on the phase's axis, `v * amount / (amount + received)` by the 64-bit product and quotient the stage has. No other thread reads that word in the phase.

## 7. What was not done

- **Item 6** (the candidate put through spike 6's device runner): dropped, as the brief allows. LV and the two switches exist only in the twin's GDScript; no shader, no device file and no windowed run was touched. Every device figure in this report is FX's, from spike 6.
- **Item 2a's windowed runs** (the device on the full-width vessel): not run; nothing windowed ran in this part.
- **Item 2b**: the jolt of the pool at ticks 177 to 180 of the vessel under FX with `lone`, and why the pool's swing grows after the stop under the flat law, were read from the logs and not traced to a line of the law. The vessel itself was not run under the tree or FX with the stage prints after the stop (FX's run with them, `logs/BFX`, covers the pour and the first 40 ticks after it).
- **`seatshare` over the whole ring**: it was run on the family in two samples, the pockets, the fixtures, five bare scenes with the boundary, pour:Water in two samples, the order set plain and reversed (not shuffled), the deep bowl, the bowl 64 by 16 (on FX) and one run of the vessel; **not** on the rows, the second pours, w:three, the game scenes or the sets of section 4. Its runs of pour2:mw, g:poured and g:fill were taken out of the queue, not started, to make room for the candidate's own pours.
- **`rounds4` over the whole ring**: run on the family (one sample), the pockets, the fixtures, three bare scenes and the cost count; not on second samples, the pours or the new sets. Its run of pour2:mw was taken out of the queue, not started, for the same reason.
- **The two switches together** (LV with `rounds4` and `seatshare`): run on the 53 fixtures and three bare scenes with the boundary only (section 1, what is still not known, item 7); the family under the two together was taken out of the queue, not started.
- **The candidate's second samples of w:three and w:pour2:Oil:Water**: not run (taken out of the queue for want of time, never started). LU's logs were found not to stand for LV where a pour runs only at 05:10 (section 2); the first samples of every pour and the second samples of the four probe pours were then run under LV itself.
- **The vessel under LV with `seatshare`** (`logs/VLS`): one run, one sample; LV without the switch was not run on the vessel in this part's runner (the controller's run of FX with `lone` stands for it; this part's FX run of the scene matches the controller's FX run).
- **Second samples of the tree for the sets new to this part** (outside, heap, sink, game, odd, deep, order, the bare scenes, w:second, w:idle): none exists, so the two-sample rule ran there with one sample of the tree (a difference inside a second is still read as the same; a larger one is called without the second sample's check). The candidate's second sample exists for the family, outside and the four game scenes of the runner.
- **D (the course) for the new sets**: the yardstick (the tree against itself a tick later) exists only for the family, the pours and the runner's game scenes; for the other new sets no course verdict was made.
- **`tools/p4_union.sh` and `tools/tables4.sh`** (two helper scripts): not written. The command that wrote them was held by the signal-guard hook's time-out twice (03:59 and 04:01); by the rule they were left unwritten and the tables were made by single calls of the existing tools.
- **No change for the three-liquid fixtures that never sleep, the sealed wells, the ledge drop or the sliver of a3:5**: they stand as part 3 left them.

## 8. Every command that ran Godot; what was stopped, refused, timed out, left running; crash reports

**This section's text is not here.** The command that put it in place was refused by the signal-guard hook at 05:07: the text held, inside a sentence saying that nothing had been signalled, the name of a signalling command. By the rule a refused command is not sent again in other words and its work is not done by another tool, so the step was stopped. What the section was to hold is delivered otherwise:

- **every command that ran Godot**: `logs/tables4/commands_taken.txt` (the queue's lines as the six workers took them, with the time and the worker, word for word) and `logs/P4_lists/check.out` (the parse checks); the tools behind the lines are `tools/compare_arm.sh`, `tools/p4_fixture.sh`, `tools/p4_check.sh`, `tools/gates7.sh` and `../spike-5/tools/cost_arm.sh`, each of which starts Godot headless, under `timeout`, with `< /dev/null` and without `-d`;
- **what was stopped, refused, timed out and left running, and the crash-report count**: the hand-back message of this part, and the running log (`logs/running-log.md`, the entries of 04:01, 05:07 and the last ones).
