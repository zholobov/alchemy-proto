# Why a cell runs over a cell while water pours onto mercury (`pour2:wm`): a trace of both laws (2026-12-27)

A record for the owner's decision, made by the controller. `../first_law_fullest/README.md` holds what was found (the flat law's fullest cell at a tick's end is 1 580 945 q at tick 128, 50.8 % over a cell; the first law's 1 209 894 q at tick 134, 15.4 %) and where the cell is. This folder holds why. **The owner accepted the limit on 2026-12-27, with a gate on the two-liquid pours (ruling R444; the gate and the design's dated clause are Task F10's); a fix is not part of amendment 3's plan.**

## How it was read

Two scratch copies of the tree, never the checkout: the flat law's (`git archive 2836a3e`) and the first law's (`git archive f59402d`, the first law with Task F5's probe). The probe and the twin were patched to print; no patch writes a state:

- `../first_law_fullest/located_patch.py.txt`: a line `TF` at every tick whose fullest cell is more than 10 % over a cell (which cell, what it holds).
- `patch_trace.py.txt`: the state keeps the fill of every cell at marks through a tick, and the probe prints a line `TS` a substep at every `TF` tick: the tick's fullest cell at each mark, with the largest fill of any open cell beside it. The marks: `apply-in`, `spawned`, `apply-out` (the boundary); `pre`, `start` (before and after the spigot); `adv` (after the advection); `s0` to `s3` (after each settle phase, the flat law alone); `settled` (after the settle stage).
- `patch_trace2.py.txt` (the flat law alone): at ticks 111, 128 and 151, the three above C33's bound, a line `TP` before each settle phase (the watched cell and its two neighbours on the phase's axis: fill, pressure, amounts by substance; 5 is water, 7 is mercury) and a line `TO` for every order that moved an amount into or out of the watched cell (op bits as `LiqSettleOrders` has them: 1 crosses, 2 gives, 4 receives, 128 seats).
- `patch_trace3.py.txt`: a line `TM` at every tick: for each of the twelve substeps, the largest fill of any open cell after the advection and after the settle stage (`adv>settled`).

Each run: `run_arm.sh <arm> pours2@pour2:wm` in its copy, headless, no debugger, one process, under `timeout`. Every run ended with status 0 and no script error, and **every row's end hash equals the record's** (the flat law's -7681352100516010899, `../h9/`'s; the first law's 7477810065786444991, `../first_law_fullest/`'s): the patches read and change nothing. Runs: the flat law 06:22 to 06:38, 06:40 to 07:11 and 07:12 to 07:28 PST; the first law 06:23 to 06:56 and 06:58 to 07:31.

| file | what |
| --- | --- |
| `flat_marks.txt`, `first_marks.txt` | the `TF` and `TS` lines (each law's own ticks with a cell more than 10 % over: 27 and 6) |
| `flat_marks_read.txt`, `first_marks_read.txt` | `trace_read.py.txt` over them |
| `flat_pairs.txt` | the `TP` and `TO` lines of ticks 111, 128, 151 |
| `flat_every_tick.txt`, `first_every_tick.txt` | the `TM` lines, every tick of the run |
| `flat_every_tick_read.txt`, `first_every_tick_read.txt` | `tm_read.py.txt` over the sixty ticks of the water's pour (the flat law's ticks 92 to 151, the first law's 88 to 147: the pour starts when the mercury is at rest, which differs by law) |

## What it shows

**1. The stream's flow over-fills cells under both laws; the laws differ in what their settle stage leaves.** Over the sixty ticks of the water's pour, 720 substeps a law (`*_every_tick_read.txt`), the largest fill of any open cell:

| | the first law | the flat law |
| --- | --- | --- |
| after the advection: mean | 1 225 304 q (16.9 % over) | 1 256 053 q (19.8 %) |
| after the advection: more than 10 % over, 25 %, 50 % | 539, 122, 14 substeps | 600, 201, 9 |
| after the advection: the largest | 1 843 313 q (75.8 %) | 1 637 704 q (56.2 %) |
| after the settle stage: mean, median | 1 069 536 q (2.0 %), 1 048 576 q (0.0 %) | 1 121 381 q (6.9 %), 1 091 296 q (4.1 %) |
| after the settle stage: more than 10 % over, 25 %, 50 % | 43, 7, 0 substeps | 200, 37, 2 |
| after the settle stage: the largest | 1 433 791 q (36.7 %) | 1 580 945 q (50.8 %) |
| the settle stage left it lower than the advection did, higher, equal | 614, 1, 105 | 564, 35, 121 |
| at the ticks' ends: mean | 1 066 172 q (1.7 %) | 1 130 045 q (7.8 %) |
| at the ticks' ends: more than 10 % over, 25 % | 4 of 60, 0 | 22 of 60, 3 |
| at the ticks' ends: the largest | 1 209 894 q (15.4 %) | 1 580 945 q (50.8 %) |

A tick's end is the twelfth substep's; what the probe's `fill_most_tick` reads is the last row. Inside a tick both laws hold more than any tick's end shows. Over each law's own worst ticks (`*_marks_read.txt`) the largest at any mark is 1 696 102 q under the flat law (61.8 %; tick 144, substep 2, after phase 0) and 1 655 216 q under the first (57.9 %; tick 156, after the advection).

**2. Under the flat law the last amounts come into the cell by the settle phases, into a cell already over a cell** (`flat_marks.txt`, `flat_pairs.txt`). The rule is S13's compression point (`LiqSettlePotential.optimum`): with A and B the two cells' excesses over a cell, a pair's single transfer is `t_c = (2 (A - B) + w_a - w_b) / 4`, held in `[-B, A]`, where `w = SETTLE_PV_W * max(0, p)` and `SETTLE_PV_W` is 256. The pressure's part outweighs the excesses', so the cell at the higher pressure hands over its whole excess whatever the other holds. Tick 128, cell (49,69), a floor cell of mercury, its twelfth substep:

- phase 0, the pair (48,69), (49,69): fills 1 256 723 and 1 210 687 q, pressures 77 350 and 63 044. A = 208 147, B = 162 111, `w_a - w_b` = 256 * 14 306 = 3 662 336; the numerator 3 754 408 is held to 4 A = 832 588, so t = 208 147 = A. One mercury particle of 186 013 q crosses whole and a share of 22 134 q follows: the left cell ends at 1 048 576 q, a cell exactly, and (49,69) at 1 418 834 q.
- phase 1, the pair (49,69), (50,69): fills 1 418 834 and 1 210 687 q, pressures 63 044 and 87 054. The numerator -5 730 266 is held to -4 B = -648 444, so t = -162 111 = -B: the right cell's whole excess comes in, and (49,69) ends at 1 580 945 q, the tick's reading.
- phase 2, with (49,68) above: its fill 1 048 576 q, its pressure 90 272, higher than the floor cell's: the point is held to 0 and nothing leaves upward. Phase 3 pairs the floor cell with the wall.

The cell is a dip of the pressure field and takes both neighbours' whole excesses. The other two ticks read the same way: at tick 111 the cell (52,69) takes its left neighbour's 287 282 q of excess whole in the twelfth substep's phase 1 (pressures 91 949 and 66 300), that neighbour having taken its own from its left in phase 0; at tick 151 the cell (53,67) takes 360 035 q whole from the cell below in phase 3 (pressures 41 291 and 4 622), that cell having taken 413 282 q from the one below it in phase 2. An excess travels a cell a phase down the pressure and stands where the tick ends or where the pressure dips.

**3. The rule is not amendment 3's.** The potential's term `e * w` ("an excess passes toward the lower pressure") and S13's compression point are the settling design's of 2026-11-23 (its S6 and S13); the flat law reads them unchanged.

## What it does not show

- **Why the first law's settle stage leaves less.** Its passes were not traced pair by pair. A reading, not a measurement: the first law passed until no candidate improved, so an excess reached a cell with room within the substep, where the flat law's four phases carry it a cell or two. The table's row "left it higher" (1 for 35) is what is measured.
- Any other scene. Of the 95 rows of `../h9/` that carry `fill_most_tick`, `pour2:wm` is the only one above C33's bound but the two deep columns, which both laws have (`../readings/fullest.txt`); `pour2:mw` reads 1 226 629 q at tick 71 (17.0 %).
- The device. These are the twin's runs; the device is held to the twin by the parities.
- What an amount above a cell does where it is read. The bridge hands the cell world each cell's liquid amount at every tick's boundary (`src/cells/liquid_bridge.gd`, `_merge_liquid`; `CellWorld.liquid_amount`, which the gas field's room reads). Not tested here; the first law hands up to 15.4 % over in this scene too.
