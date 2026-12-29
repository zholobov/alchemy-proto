# The sand block that did not come to rest: the controller's examination

Asked by the owner on 2026-12-28 ("yes to all four", answer 4: examine the painted sand block that
never came to rest in the earlier scratch probe, and report before changing anything). Examined on
2026-12-28 from 23:42 to 2026-12-29 00:03, in a scratch copy of `a6dcbed` made with `git archive`
(never the checkout), headless, no `-d`, one Godot run at a time, machine load 8 to 29 (other
projects' runs and round 2's Task 1). Nothing in the repository was changed.

## The earlier observation

Round 1's ledger, line 202 (the controller's probe `w1_pile_probe.gd.txt`, kept here as
`earlier-w1_pile_probe.gd.txt` with its log): "a block of sand painted straight into the vessel's
lowest 12 or 30 rows did not come to rest within 1,000 ticks, rule on or off". That probe laid each
cell by hand: every portion removed, then sand of a whole cell. It watched 400 + 600 ticks.

## What was run

`sand_block_probe.gd.txt` (run by `sand_run.sh.txt`): a 96 by 72 vessel of iron full of air, no
liquid solver, the block laid one of five ways, then ticks until every chunk has been asleep for 60
ticks. After every tick the probe compares each cell's powder amount and gas amount with the tick
before, and reads the sleeper's count of active chunks and the tick's own timings.

| Way of laying the sand | Sand cells | The last tick in which powder moved | Asleep at tick | Ticks awake after the last paint |
|---|---|---|---|---|
| `bare`, 12 rows: pores empty (the earlier scene) | 499 | never moved | 1,254 | 1,254 |
| `bare`, 30 rows: pores empty (the earlier scene) | 2,011 | never moved | 6,478 | 6,478 |
| `pore`, 12 rows: each cell by the tick suite's fixture `_fill_sand` (the pore share kept, the rest discarded) | 499 | never moved | 1 | 1 |
| `events`, 12 rows: 499 powder paint events in one tick (the sandbox's event) | 499 | 0 | 1,502 | 1,502 |
| `stroke`, 12 rows: two 3 by 3 blobs a tick from the floor up, 34 ticks of painting | 476 | 33 (the last paint) | 1,586 | 1,553 |
| `pour`: a 3 by 3 blob painted at (48, 30) in each of 80 ticks, the sand falling into a heap | 323 | 105 | 120 | 41 |

A tick is 100 ms of game time: 1,553 ticks are about 2.6 minutes, 6,478 about 10.8 minutes, 41
about 4 seconds.

## What keeps the world awake

**The sand does not.** In the block scenes no cell's powder amount changes after the tick that laid
it. What changes, tick after tick, is the gas in the sand's cells.

- `bare`: the pores start empty. Air comes in from above (the world's air rises, through the sky)
  at some thousands of quanta a link a tick, until a sand cell holds about 51,000 quanta (the
  equilibrium pore share of air at ambient is 52,428: `R_MIN_Q`, a twentieth of a cell).
- `events` and `stroke`: the paint displaces the blob's air into the cells around it. When the
  strokes end the sand cells hold 343,704 quanta a cell, 6.5 times the pore share; after the
  one-tick block, 219,348 (4.2 times). That air then leaves through the pile and the sky.
- `pour`: every cell of the heap ends at exactly 52,428. The powder pass's own exchange leaves the
  pore share, so there is nothing to equalise and the world sleeps 15 ticks after the last grain
  lands.

**Why it takes so long.** A link that has a pile cell on either side moves, a tick,
`(perm_pair >> PORE_SHIFT)` of the transfer that would equalise the pair: a quarter at full
permeability (`src/cells/gas_pass.gd:26-30`, `_list_link` at `:225-263`; gas design 4.3's
`PORE_RATE`). Sand's permeability is full, in the test props the probe uses
(`tests/unit/cell_test_helpers.gd`, `make_props`) and in the game's data (`sand.tres` sets none, and
`SubstanceDef.permeability_ppm` defaults to 1,000,000). A difference under `PRESSURE_EPS_Q` (half a
percent of ambient, `src/cells/gas_field.gd:26-31`) does not drive a link. So a pressure difference
laid across many rows of sand is passed on row by row, a quarter of each pair's difference a tick,
and the time grows faster than the depth: 12 rows took 1,254 ticks, 30 rows 6,478 (5.2 times the
ticks for 2.6 times the rows). It ends with every link inside the band: the resting pile keeps a
slope of about 250 quanta a row (0.5 percent), up or down by how it was laid: 52,044 at the top to
49,552 at the floor after `bare`, 52,885 to 55,116 after `stroke`. The controller did not derive
the measured times from the law; they are the probe's.

**Why painting onto sand compresses air into it.** The paint's displacement
(`CellTick._displace_blob_gas`, `src/cells/cell_tick.gd:733-737`, calling `GasDisplacement.run`)
takes "every open cell outside the blob" as an exit: in bounds, not a wall, and the paint's
`is_target` accepts every cell (`src/cells/gas_displacement.gd:20-50`). A sand cell already laid
beside the blob is an exit like a free cell, and each downhill neighbour gets an equal share. A
sand cell's gas capacity is a twentieth of a free cell's, so the same share raises its pressure
twenty times as much. A cell painted while it holds compressed air also keeps the pore share of
what it holds (ruling R23: the pore keeps the cell's pressure).

This is the law as the design states it (core 6.1 and 6.4, ruling R23), not a defect of the build.

## What it costs while it lasts

Nothing moves on screen. The tick's CPU side, from the `stroke` log (microseconds, load 11 to 13):

| Tick | Active chunks | Pore gas a cell | Heat | Powder | Gas | Whole tick |
|---|---|---|---|---|---|---|
| 33 (the last paint) | 64 | 343,704 | 4,402 | 10,598 | 23,171 | 38,288 |
| 399 | 61 | 101,924 | 4,448 | 10,423 | 19,093 | 34,065 |
| 799 | 46 | 62,198 | 3,135 | 10,391 | 16,350 | 29,975 |
| 1,199 | 32 | 54,616 | 2,388 | 10,044 | 10,198 | 22,729 |
| 1,499 | 12 | 53,592 | 855 | 6,590 | 5,261 | 12,805 |
| 1,586 (asleep) | 0 | 53,576 | 189 | 486 | 4 | 776 |

The powder pass spends about 10 ms a tick on a pile in which no grain moves: its chunks are awake
and hold powder, so rule W1 does not pass them by. With the 30-row block 60 chunks stay awake and
the earlier probe read 66 to 76 ms a tick.

## Why no test showed it

The design's gate (gas design section 6, `tick_thin_pour_sleeps` and `tick_settled_pile_sleeps` in
`tests/unit/test_cell_tick.gd`, "asleep within 30 ticks of rest") lays its sand with the fixture
`_fill_sand`, which keeps exactly the pore share and discards the rest ("the fixture need not
conserve during painting: the sandbox pushes that share into the cells around",
`test_cell_tick.gd:751-769`). The `pore` run above is that fixture on the 499-cell block: asleep at
tick 1. No test lays a block by the sandbox's own paint events and waits for sleep, so nothing
holds how long that takes.

## One variant, measured in the scratch copy alone

`variant-b.diff`: the paint's `is_target` refuses a cell that holds powder, so displaced air goes
into free cells only. It is a change of a law (results change wherever sand is painted beside
sand), tried only to see how much of the slow case is the air pushed into neighbouring sand.

| Way | As built: ticks awake after the last paint | Variant: the same |
|---|---|---|
| `stroke`, 12 rows | 1,553 (pores at 343,704 when the strokes end) | 885 (pores at 77,269) |
| `events`, 12 rows, one tick | 1,502 | 1,502 (no line of the log differs: the block's exits are free cells either way) |
| `pour` | 41 | 71 |

It takes four tenths off the stroke case, does nothing for a block laid in one tick and makes the
pour a little slower. The rest of the stroke case is air the stroke compresses ahead of itself in
the free cells it then paints, and the slow link. So the variant is not a remedy by itself.

## What was not measured

- The same scenes with the GPU solver and liquid in the vessel (the playtest's configuration).
- A displacement that shares by the exits' capacities, a faster pile link (`PORE_SHIFT`), a wider
  band (`PRESSURE_EPS_Q`): each changes how gas moves through every pile (steam through sand
  included) and wants a design of its own.
- A pile painted in place and then left under a burner or a steam puff.

## Files

`sand_block_probe.gd.txt`, `sand_run.sh.txt`, `variant-b.diff`, `earlier-w1_pile_probe.gd.txt`, and
under `logs/`: `as-built-<mode>-<rows>-<ticks>.log` (six), `variant-b-<mode>-<rows>-<ticks>.log`
(three), `earlier-task7-w1-pile-probe.log`.
