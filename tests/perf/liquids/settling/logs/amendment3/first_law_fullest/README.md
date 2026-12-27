# The fullest cell under the first law, read with the flat law's key (amendment 3, ruling R435)

Run on 2026-12-27, 02:22 to 02:48, by the controller. Task F7's readings (`../readings/fullest.txt`) found three rows of the record `../h9/` whose fullest cell at some tick's end is above C33's bound (1 310 976 q, a cell and a quarter and the dead band's 256 q) in sets where no gate reads it: `deep:Mercury`, `deep:Water` and `pour2:wm`. The row key `fill_most_tick` is new with Task F5, so no row of the first law carried it. This folder reads it under the first law, so that the two laws stand side by side on one key.

## How it was made

- A copy of the tree at `f59402d` (`git archive f59402d`, imported once): the last commit before Task F6, so the settle stage is the first law (the pass loop and its candidates) and the probe is Task F5's, which already prints `fill_most_tick`.
- `SETTLING_JOBS=2 SETTLING_TIMEOUT=21600 timeout 22000 tests/perf/liquids/settling/run_arm.sh first deep pours2@pour2:wm`, headless, no debugger, `< /dev/null`. Both jobs status 0 (`queue.txt`: 1 516 s and 1 567 s), no script error line in either log, no crash report.
- `deep.log`, `pours2__pour2_wm.log`: the two logs whole. `fullest_by_tick.py.txt`: the tool that reads them beside `../h9/`'s; `fullest_by_tick.txt`: its output.

## What it shows

| scene | | first law (`f59402d`) | flat law (`../h9/`) |
|---|---|---|---|
| `deep:Mercury` | the fullest cell over the run | 2 927 554 q at tick 2 | 3 315 788 q at tick 2 |
| | ticks with a cell over a cell | 18, the last at tick 25 | 8, the last at tick 11 |
| | the most cells over at one tick | 48 at tick 2 | 54 at tick 3 |
| `deep:Water` | the fullest cell over the run | 1 533 288 q at tick 1 | 1 526 531 q at tick 2 |
| | ticks with a cell over a cell | 25, the last at tick 57 | 6, the last at tick 6 |
| | the most cells over at one tick | 33 at tick 2 | 29 at tick 2 |
| `pour2:wm` | the fullest cell over the run | 1 209 894 q at tick 134 (15.4 % over a cell) | 1 580 945 q at tick 128 (50.8 % over) |
| | ticks whose fullest cell is above C33's bound | 0 | 3 (tick 111: 27.4 %, tick 128: 50.8 %, tick 151: 34.5 %) |
| | ticks whose fullest cell is more than 10 % over a cell | 6 | 27 |
| | ticks with a cell over a cell (the course lines' `over`) | 3 (134, 148, 154), one cell each | 9 (111 to 159), one cell each but two at tick 151 |
| | the pour stops; first at rest | 147; 257 | 151; 207 |

**The deep columns are not the flat law's.** The scene lays 72 rows full with the pressure from 0, and the column falls into itself in its first ticks under either law. The first law's fullest cell is of the same size (mercury 2.79 cells for 3.16; water 1.46 for 1.46), and under the first law cells stay over a cell longer (to tick 25 and tick 57, for 11 and 6).

**The two-liquid pour is the flat law's.** With water pouring onto mercury, the fullest cell while the pour runs (ticks 100 to 161) is as a rule further over a cell under the flat law (27 ticks more than 10 % over, for 6), and at three ticks above C33's bound, the largest 50.8 % over at tick 128; under the first law it is never above the bound (the largest 15.4 %). At each such tick it is one cell (two at tick 151). From tick 165 the flat law's fullest cell is 0.1 % over a cell or less (the dead band), and the pool rests sooner (tick 207 for 257).

What this does not show: which cell it is, and whether anything of it is drawn (a cell over a cell is drawn as a full cell; the books are exact in both runs). C33's gate (H4 while a pour runs) reads the `pours` set alone, where the flat law's largest is within the bound.

## Where the pour's cell is (added 2026-12-27, 03:11)

`located_flat.txt`: the flat law's `pour2:wm` run again in a scratch copy whose probe also prints, at every tick whose fullest cell is more than 10 % over a cell, which cell it is, what it holds by substance and how full its four neighbours are (`located_patch.py.txt` is the patch; it reads and changes no state: the row's end hash equals `../h9/`'s, -7681352100516010899). The scene pours mercury first, lets it rest (a pool two rows deep on the floor, rows 68 and 69 of the 96 by 72 grid), then pours water onto it from tick 91 to 151.

- **In 17 of the 27 ticks the cell is in the mercury at the floor** (row 69, or the one-cell well under it at column 48), in columns 41 to 54 around the stream's landing point: a cell of mercury, with at most 0.22 of a cell of water carried down into it, its neighbours full or nearly so. The largest is this kind: tick 128, column 49, 1 551 782 q of mercury and 29 163 q of water in 15 particles.
- **In the other 10 ticks it is at the top of the mercury**: in 9 of them a cell of row 67 holding 0.79 to 0.97 of a cell of water and 0.16 to 0.39 of a cell of mercury (tick 151, column 53: 1 001 521 q of water and 408 423 q of mercury); in the other (tick 149, row 68, column 41) a cell of the mercury's top row holding 845197 q of mercury and 330979 q of water.
- The three ticks above C33's bound: 111 (column 52, the floor: mercury 1 204 733, water 131 125), 128 (above) and 151 (above). At the tick after each, the fullest cell is back within the bound and is another cell.

So the water's stream presses the shallow mercury pool under it: a floor cell of mercury holds up to half a cell more than a cell for a tick, and gives it back in the next. What is drawn of such a cell is a full cell of its majority (mercury at the floor; water at the top of the mercury, where up to 0.39 of a cell of mercury is in a cell drawn as water).
