# The settling probe: its record

The settling design (`docs/superpowers/specs/2026-11-23-liquid-settling-design.md`, 10.2 and 10.3) gates the settle stage on scene sets measured by this probe. The settling plan built it in two tasks: Task 12 the measures and the scenes (`settling_measure.gd`, `settling_scenes.gd`), Task 13 the runner (`settling_probe.gd`), the gates (`settling_gates.gd`) and this record. The probe drives the tree's own twin (C10). It is not part of the unit suite: the twin at 96x72 takes seconds a tick. `tests/unit/test_settling_measure.gd` and `tests/unit/test_settling_gates.gd` hold its measures and its gates to hand-made rows.

## What it prints

- **A line per scene** (`SCENE ...`): the stop, the tick it is at rest from (-1 when awake at the end), the tick it is sorted from, and the end's measures. Those are over, holes, short, the surface spread over the pool's columns (and how many of them the top layer reaches), the top row and its largest particle, beads, the worst column's unsorted amount and the unsorted columns, the sizes, the moving and nonzero-velocity counts and the gas. Then the state hash at the end, the fixed point (1 met, 0 broken, -1 not at rest), the ticks whose conservation identity failed (books, below), and the stage's counts: waiting, most valuations of a pair in a phase, passes closed, exchanges with change refused and the stage's books. Last come the boundary wakes after the first sleep, the scene's milliseconds and the set's own fields (the pit, the second pour's start, the judges' clauses, the bubble's credit tick, the first landing speed, the trap's gas, the sink tracer's first move, arrival, wholeness and rise, the reversed walk's hash, the eruption's capped count).
- **A `ROW` line per scene**: the row the gates read, as `var_to_str`. `--gates=<dir>` reads them back and gates across sets (K3 spans the family and the outside).
- **A `T` line per tick** for the 96-wide scenes, a `TICK` line per tick (every tenth on the small grid) and a `CROSS` line per tracer crossing (up to 400) for the sink scenes.
- **A table per set** (Markdown) and one `GATE <name> <set>: PASS|FAIL (figures)` line per gate.

**A gate passes only over its sets seen whole** (ruling R199). Each gate reads the scenes of the sets it judges (`SettlingScenes.names`) and FAILs when any is missing from its rows. Its line then begins `incomplete:`, gives how many scenes are missing and names them (the first six and `...`), says what the rows it was given read on their own (`the rows given read PASS` or `FAIL`), and then the figures. So every gate line of a `--scene` run, or of a set cut short, reads FAIL: a gate over one scene is no gate.

**The books (H1).** Each form checks conservation where its state allows:

- FORM_TICK: the tick's ledger identity at every tick (`LiquidTestHelpers.tick_booked`).
- FORM_TWIN: at every tick's end, each substance's amount over the live particles, plus what escaped, less what the spigot made, equals its amount at the start (taken after the sink's tracer is made, since making it turns pool liquid into the tracer's substance).
- FORM_STATE: the stage's own books (amount, energy and solutes of each substance) before and after every run, with the walk and with PLAIN.
- FORM_ROW (the eruption): the same identity as FORM_TWIN, formed inside `EruptionScene.row` (ruling R200) at the end of each of its 40 ticks of rest against the laid pool, and after its one substep against the state as edited (the particles it takes out and the air it puts in are the scene's inputs). The eruption probe's own seven lines are byte-identical to their record with it.
- A row whose books could not be formed would say so (`books_checked` false, `books_why`), and H1 FAILs on it: H1 never passes on rows it did not check. No row of any set is such a row now.

**H2's two halves.** The passes closed by N5 come from the rows. The asserts of 7.3 fire as script errors, so `--gates` counts the lines of each set's log that begin with Godot's script error mark and any such line fails H2. In-process, the line says that this half is read by `--gates`.

## How a scene is run

- **FORM_TICK** (pours, pours2, family, outside, heap, slack, game, motion, order, deep, flips) runs as the sandbox runs a tick and as the spikes' `c3.gd` did. At tick i (from 0) come the substeps the tick before owed, one at a time (none at tick 0), then `SettlingScenes.step`, then the boundary with the tick's ledger identity read (`LiquidTestHelpers.tick_booked`). Tick i is asleep when all twelve of its substeps were skipped and i is after the stop. The per-tick series are read at the tick's end, after its substeps. The end measure, the hash and the fixed point are read at the last hash point. A scene ends once at rest (held 20 ticks), except the game set, which runs its judges' ticks whole.
- **FORM_TWIN** (sink, trap, width, odd) runs a bare twin a substep at a time. The escaped sums and the spigot's sum are read and cleared every substep (the books above). The well's sink scenes first run to their first sleep, then make the tracer and count substeps from it, the first 36 with the skip off (`spike_sink.gd`). A sink run ends six ticks after the tracer arrived, or at a tick that ran nothing after that. Whether the tracer is whole (still one particle of the amount it was placed with; for the cell of mercury, the whole cell in the floor row) is read at the end, apart from whether it arrived: oil rising in water is judged without arriving (K9, below). (2026-12-22: the twenty width boxes, `width:<w>:<liquid>` and `width:half:<w>`, take the tick's boundary after every twelfth substep, as the game runs a tick, and the other FORM_TWIN scenes stay bare; `--boundary=off` runs the boxes bare, as the record of 2026-12-20 did. Amendment 2 of the design, C25; "The width boxes as the game runs a tick", at the end of this file.)
- **FORM_STATE** (sliver) runs the settle stage alone, with the walk and with PLAIN (`SettlingMeasure.settle_alone`).
- **FORM_ROW** (eruption) is `EruptionScene.row`.
- The order set runs each scene twice, with the walk and reversed, and compares hashes (H6).

**The hand-off to Task 14.** Until the settling plan's Task 14, the twin's substep does not run the settle stage and takes no tally or walk flags (ruling R192). Every stage count therefore reads 0 for every set but the sliver, and the reversed run of the order set is the same run: H6 passes vacuously. The one place Task 14 hands them over is `_hand_off` in `settling_probe.gd`.

## The command

```sh
timeout 3600 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --set=<name> [--scene=<name>] [--ticks=<n>] < /dev/null > tests/perf/liquids/settling/logs/<run>/<set>.log
godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --gates=tests/perf/liquids/settling/logs/<run> < /dev/null
```

A run of record carries no `-d`. A set or scene that is not SettlingScenes' is refused with one line and exit status 2. `--ticks` cuts every scene (for smoke runs and traces; a run of record leaves it off). Under `-d` the probe refuses to run unless started through `tests/godot_safe.sh`. (2026-12-22: `--boundary=on|off` sets the bare twins' form. Unset, each set runs in its own form, the width boxes with a tick boundary and the sink set bare; `--boundary=on` gives the sink set the boundary as well; `--boundary=off` gives no bare twin one, the width boxes as the record of 2026-12-20 ran them. Any other value is refused with one line and exit status 2. A run of record leaves it unset.)

The sets `width` and `odd` are the controller's scenes (rulings R194 and R195), with no spike behind them. Their figures have nothing to be compared with.

## Run base: the laws in force at `35d674a`

The baseline is the tree at `35d674a`. The gates of record are `logs/base/gates.log`, read back from the rows of these logs by the committed probe (`--gates`); the GATE lines inside `pours.log`, `family.log`, `game.log` and `outside.log` are those each run printed in-process when it was made, and H2's wording in them is the first run's; `sliver.log` was rerun in fix round 2 (ruling R200, for the row's own fields) and its lines are the committed probe's. The source tree is as at `6664c3e`, the last commit to touch `src/`; Task 13 changes nothing under `src/`. The settle stage exists in the tree but the twin's substep does not run it (Task 14 wires it in). The logs are in `logs/base/`, one per set. The command is the one above, with no `-d` and with `< /dev/null`. Every log was searched for `SCRIPT ERROR` and `ERROR:`: none found in any of them.

| set | log | scenes | wall seconds |
| --- | --- | --- | --- |
| pours | `logs/base/pours.log` | 2 | 1176 |
| family | `logs/base/family.log` | 58 | 1894 |
| outside | `logs/base/outside.log` | 8 | 122 |
| game | `logs/base/game.log` | 6 | 621 |
| sliver | `logs/base/sliver.log` | 12 | 30 |

### What the gates say

Every K gate fails, as the plan expects on the laws in force. One hard gate fails as well: H4 in the pours, where a cell is over a cell and a particle at the end of 244 of the 260 ticks in each. In the trap (smoke run below) H4 fails too on its one row, as ruling R196 expects: gas escaped. H1 checked every row of the five sets of record (the tick's ledger identity in four, the stage's books in the sliver) and found no failure. H2's assert half found no script error in any of the five logs.

The gate lines were regenerated from the same rows after fix round 1 (ruling R199) by `--gates`: every verdict is the one the first record gave, and only the wording of H2 changed (it states its two halves). The rows themselves did not move: the sliver and the outside were rerun on the fixed probe and their `SCENE` and `ROW` lines are identical to the record's, the milliseconds aside; the pours, the family and the game run by the same code path (FORM_TICK), which the fix did not touch, so they were not rerun.

- **K1**:
  - Pours: neither pour is asleep. 24 s after the stop, at tick 300 (the check run below), 305 particles are still moving in the mercury pour and 248 in the water pour.
  - Family: 11 of 58 at rest, 7 of them within 50 ticks of the stop.
  - Outside: 4 of 8 at rest.
- **K4**: the family is sorted strictly (no unsorted amount at the end) in 25 of 58 and the outside in 7 of 8.
- **K5**: the pit cell (48, 70) holds 5 733 029 q (5.467 cells) under mercury and 5 813 737 q (5.544 cells) under water, with a hole above it in both.
- **K2**: none of the eleven fills is flat to the law's bound at rest; two of them are awake. The pours are awake.
- **K3**: fails across the family and the outside, as read by `--gates` below.
- **H8**: on the twin at 96x72, all four of `fill`, `fill_10`, `laid_scaled` and `poured` leave a clause unmet.

The gates of the run, read back from the logs (`--gates=tests/perf/liquids/settling/logs/base`, `logs/base/gates.log`):

```
GATE H1 family: PASS (scenes with a failed identity or books moved: none)
GATE H2 family: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 family: PASS (11 at rest, fixed point broken in: none)
GATE H4 family: PASS (11 at rest, over in: none)
GATE H5 family: PASS (11 at rest, a hole or a short cell in: none)
GATE K1 family: FAIL (at rest 11 of 58, within 50 ticks of the stop 7; not within: fill:11/16, fill:12/16, fill:14/16, fill:15/16, fill:16/16, a1, ...)
GATE K2 family: FAIL (11 scenes, the largest spread 624597 q; over the bound or awake: fill:6/16, fill:7/16, fill:8/16, fill:9/16, fill:10/16, fill:11/16, ...)
GATE K4 family: FAIL (sorted 25 of 58 (floor 58), the worst column 2621440 q; unsorted: a3:1, a3:2, a3:3, a3:4, a3:5, a5, ...)
GATE H1 game: PASS (scenes with a failed identity or books moved: none)
GATE H2 game: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 game: PASS (0 at rest, fixed point broken in: none)
GATE H4 game: PASS (0 at rest, over in: none)
GATE H5 game: PASS (0 at rest, a hole or a short cell in: none)
GATE H8 game: FAIL (4 of 4 scenes run, a clause unmet in: game:fill, game:fill_10, game:laid_scaled, game:poured)
GATE H1 outside: PASS (scenes with a failed identity or books moved: none)
GATE H2 outside: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 outside: PASS (4 at rest, fixed point broken in: none)
GATE H4 outside: PASS (4 at rest, over in: none)
GATE H5 outside: PASS (4 at rest, a hole or a short cell in: none)
GATE K1 outside: FAIL (at rest 4 of 8, within 50 ticks of the stop 4; not within: lay:2:m, lay:4:m, t3:1, a1w)
GATE K4 outside: FAIL (sorted 7 of 8 (floor 8), the worst column 131072 q; unsorted: lay:4:m)
GATE H1 pours: PASS (scenes with a failed identity or books moved: none)
GATE H2 pours: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 pours: PASS (0 at rest, fixed point broken in: none)
GATE H4 pours: FAIL (0 at rest, over in: pour:Mercury, pour:Water)
GATE H5 pours: PASS (0 at rest, a hole or a short cell in: none)
GATE K1 pours: FAIL (at rest 0 of 2, within 50 ticks of the stop 0; not within: pour:Mercury, pour:Water)
GATE K2 pours: FAIL (2 scenes, the largest spread 5571708 q; over the bound or awake: pour:Mercury, pour:Water)
GATE K5 pours: FAIL (not met in: pour:Mercury, pour:Water)
GATE H1 sliver: PASS (scenes with a failed identity or books moved: none)
GATE H2 sliver: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 sliver: PASS (12 at rest, fixed point broken in: none)
GATE H4 sliver: PASS (12 at rest, over in: none)
GATE H5 sliver: PASS (12 at rest, a hole or a short cell in: none)
GATE K3 family+outside: FAIL (under a sixteenth 5 of 66 (floor 64 of 66), within a 64th 4; not: fill:6/16, fill:8/16, fill:9/16, fill:10/16, fill:11/16, fill:12/16, ...)
```

### The tables

Columns: stop; the tick at rest (-1 awake at the end); +ticks after the stop; sorted from (the worst column at most a 64th to the end); over, holes and short at the end; the surface spread in q over the pool's n columns; beads; the worst column's unsorted amount (and the columns with any); live particles; particles with a nonzero velocity; the fixed point (1 met, -1 not at rest); tick-ledger failures; boundary wakes after the first sleep; seconds. The game set's judges' clauses are in its SCENE lines (`clauses`).

**pours**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour:Mercury | 60 | -1 | - | 0 | 6 | 1 | 7 | 5571708 | 59 | 0 | 0 (0) | 720 | 293 | -1 | 0 | 0 | 580 |
| pour:Water | 60 | -1 | - | 0 | 5 | 1 | 5 | 5491103 | 59 | 0 | 0 (0) | 720 | 304 | -1 | 0 | 0 | 595 |

**family**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fill:6/16 | 10 | 51 | 41 | 0 | 0 | 0 | 0 | 262144 | 7 | 0 | 0 (0) | 63 | 0 | 1 | 0 | 0 | 3 |
| fill:7/16 | 10 | 40 | 30 | 0 | 0 | 0 | 0 | 38234 | 7 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 3 |
| fill:8/16 | 10 | 25 | 15 | 0 | 0 | 0 | 0 | 218453 | 7 | 0 | 0 (0) | 94 | 0 | 1 | 0 | 0 | 2 |
| fill:9/16 | 10 | 56 | 46 | 0 | 0 | 0 | 0 | 245760 | 7 | 98304 | 0 (0) | 96 | 0 | 1 | 0 | 0 | 4 |
| fill:10/16 | 10 | 56 | 46 | 0 | 0 | 0 | 0 | 425982 | 7 | 0 | 0 (0) | 104 | 0 | 1 | 0 | 0 | 5 |
| fill:11/16 | 10 | -1 | - | 0 | 0 | 0 | 0 | 327682 | 7 | 420522 | 0 (0) | 109 | 4 | -1 | 0 | 0 | 24 |
| fill:12/16 | 10 | 89 | 79 | 0 | 0 | 0 | 0 | 624597 | 11 | 0 | 0 (0) | 105 | 0 | 1 | 0 | 0 | 8 |
| fill:13/16 | 10 | 57 | 47 | 0 | 0 | 0 | 0 | 460983 | 11 | 0 | 0 (0) | 109 | 0 | 1 | 0 | 0 | 5 |
| fill:14/16 | 10 | -1 | - | 0 | 0 | 0 | 0 | 524399 | 11 | 0 | 0 (0) | 108 | 2 | -1 | 0 | 0 | 24 |
| fill:15/16 | 10 | 112 | 102 | 0 | 0 | 0 | 0 | 428165 | 11 | 0 | 0 (0) | 111 | 0 | 1 | 0 | 0 | 11 |
| fill:16/16 | 10 | 192 | 182 | 0 | 0 | 0 | 0 | 368829 | 11 | 0 | 0 (0) | 105 | 0 | 1 | 0 | 0 | 18 |
| a1 | 13 | -1 | - | 298 | 1 | 0 | 4 | 1135956 | 11 | 0 | 0 (0) | 129 | 107 | -1 | 0 | 0 | 33 |
| a3:0 | 13 | -1 | - | 299 | 2 | 0 | 2 | 1223341 | 11 | 0 | 0 (0) | 123 | 76 | -1 | 0 | 0 | 34 |
| a3:1 | 43 | -1 | - | -1 | 3 | 0 | 0 | 1682093 | 11 | 0 | 1441792 (2) | 132 | 93 | -1 | 0 | 0 | 35 |
| a3:2 | 43 | -1 | - | -1 | 1 | 0 | 3 | 1190569 | 11 | 0 | 1572864 (2) | 121 | 62 | -1 | 0 | 0 | 32 |
| a3:3 | 19 | -1 | - | -1 | 1 | 0 | 3 | 567979 | 11 | 0 | 917504 (1) | 166 | 106 | -1 | 0 | 0 | 37 |
| a3:4 | 25 | -1 | - | -1 | 1 | 0 | 2 | 1048578 | 11 | 0 | 1048576 (1) | 185 | 109 | -1 | 0 | 0 | 40 |
| a3:5 | 13 | -1 | - | -1 | 0 | 0 | 2 | 1485482 | 11 | 0 | 917504 (2) | 111 | 61 | -1 | 0 | 0 | 28 |
| a5 | 19 | -1 | - | -1 | 2 | 0 | 8 | 2053462 | 12 | 262144 | 1310720 (3) | 216 | 168 | -1 | 0 | 0 | 46 |
| a7 | 10 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 0 |
| a8 | 41 | -1 | - | 253 | 0 | 0 | 4 | 786432 | 11 | 0 | 0 (0) | 149 | 94 | -1 | 0 | 0 | 31 |
| a6 | 130 | -1 | - | -1 | 2 | 0 | 3 | 1092262 | 11 | 0 | 436907 (3) | 147 | 121 | -1 | 0 | 0 | 37 |
| gen:1:3:8:2 | 9 | -1 | - | -1 | 0 | 0 | 3 | 961196 | 11 | 0 | 917504 (2) | 113 | 66 | -1 | 0 | 0 | 30 |
| gen:1:3:8:4 | 15 | -1 | - | -1 | 2 | 0 | 2 | 1376256 | 11 | 0 | 1179648 (3) | 110 | 55 | -1 | 0 | 0 | 31 |
| gen:1:3:11:2 | 9 | -1 | - | -1 | 0 | 0 | 0 | 1310721 | 11 | 0 | 131072 (1) | 99 | 31 | -1 | 0 | 0 | 29 |
| gen:1:3:11:4 | 15 | -1 | - | -1 | 0 | 0 | 1 | 1179648 | 11 | 109226 | 131072 (1) | 105 | 62 | -1 | 0 | 0 | 30 |
| gen:1:3:13:2 | 9 | 204 | 195 | -1 | 0 | 0 | 0 | 1092268 | 11 | 0 | 262144 (1) | 105 | 0 | 1 | 0 | 0 | 19 |
| gen:1:3:13:4 | 15 | -1 | - | 296 | 0 | 0 | 0 | 1092267 | 11 | 0 | 0 (0) | 105 | 56 | -1 | 0 | 0 | 29 |
| gen:1:6:8:2 | 15 | -1 | - | -1 | 2 | 0 | 4 | 1223341 | 11 | 0 | 1048576 (2) | 137 | 106 | -1 | 0 | 0 | 33 |
| gen:1:6:8:4 | 27 | -1 | - | -1 | 1 | 0 | 2 | 1048573 | 11 | 0 | 262144 (2) | 136 | 96 | -1 | 0 | 0 | 33 |
| gen:1:6:11:2 | 15 | -1 | - | -1 | 4 | 0 | 3 | 1966080 | 11 | 0 | 131072 (1) | 130 | 93 | -1 | 0 | 0 | 34 |
| gen:1:6:11:4 | 27 | -1 | - | 299 | 0 | 0 | 4 | 1267025 | 11 | 109226 | 0 (0) | 135 | 114 | -1 | 0 | 0 | 35 |
| gen:1:6:13:2 | 15 | -1 | - | -1 | 1 | 0 | 1 | 1485482 | 11 | 0 | 524288 (3) | 140 | 100 | -1 | 0 | 0 | 35 |
| gen:1:6:13:4 | 27 | -1 | - | -1 | 1 | 0 | 2 | 1376256 | 11 | 0 | 655360 (2) | 141 | 102 | -1 | 0 | 0 | 36 |
| gen:1:11:8:2 | 25 | -1 | - | -1 | 1 | 0 | 2 | 1048578 | 11 | 0 | 1048576 (1) | 185 | 109 | -1 | 0 | 0 | 42 |
| gen:1:11:8:4 | 47 | -1 | - | -1 | 1 | 0 | 3 | 917501 | 11 | 0 | 655360 (1) | 179 | 117 | -1 | 0 | 0 | 40 |
| gen:1:11:11:2 | 25 | -1 | - | -1 | 1 | 0 | 4 | 1004884 | 11 | 0 | 131072 (1) | 185 | 104 | -1 | 0 | 0 | 42 |
| gen:1:11:11:4 | 47 | -1 | - | 288 | 1 | 0 | 5 | 1332566 | 11 | 131071 | 0 (0) | 196 | 108 | -1 | 0 | 0 | 42 |
| gen:1:11:13:2 | 25 | -1 | - | 33 | 1 | 0 | 2 | 393214 | 11 | 0 | 0 (0) | 183 | 96 | -1 | 0 | 0 | 40 |
| gen:1:11:13:4 | 47 | -1 | - | 59 | 1 | 0 | 2 | 720898 | 11 | 0 | 0 (0) | 181 | 96 | -1 | 0 | 0 | 41 |
| gen:2:3:8:2 | 9 | -1 | - | -1 | 1 | 0 | 3 | 2402986 | 12 | 0 | 2097152 (3) | 184 | 148 | -1 | 0 | 0 | 41 |
| gen:2:3:8:4 | 15 | -1 | - | -1 | 2 | 0 | 5 | 873813 | 11 | 0 | 2359296 (4) | 194 | 145 | -1 | 0 | 0 | 43 |
| gen:2:3:11:2 | 9 | -1 | - | -1 | 2 | 0 | 4 | 1441793 | 11 | 262144 | 131072 (2) | 177 | 134 | -1 | 0 | 0 | 41 |
| gen:2:3:11:4 | 15 | -1 | - | -1 | 2 | 0 | 3 | 1048576 | 11 | 393216 | 393216 (3) | 172 | 144 | -1 | 0 | 0 | 40 |
| gen:2:3:13:2 | 9 | -1 | - | -1 | 1 | 0 | 3 | 1354413 | 11 | 0 | 786432 (4) | 186 | 148 | -1 | 0 | 0 | 42 |
| gen:2:3:13:4 | 15 | -1 | - | -1 | 1 | 0 | 7 | 1944235 | 12 | 0 | 152915 (1) | 178 | 142 | -1 | 0 | 0 | 40 |
| gen:2:6:8:2 | 15 | -1 | - | -1 | 3 | 0 | 4 | 1529173 | 12 | 0 | 1703936 (1) | 191 | 132 | -1 | 0 | 0 | 43 |
| gen:2:6:8:4 | 27 | -1 | - | 299 | 1 | 0 | 5 | 2075307 | 12 | 0 | 0 (0) | 187 | 152 | -1 | 0 | 0 | 40 |
| gen:2:6:11:2 | 15 | -1 | - | -1 | 4 | 0 | 5 | 1441793 | 12 | 0 | 131072 (2) | 220 | 171 | -1 | 0 | 0 | 44 |
| gen:2:6:11:4 | 27 | -1 | - | -1 | 0 | 0 | 4 | 3779244 | 12 | 0 | 524284 (3) | 140 | 86 | -1 | 0 | 0 | 34 |
| gen:2:6:13:2 | 15 | -1 | - | 298 | 1 | 0 | 2 | 1267027 | 11 | 87382 | 0 (0) | 178 | 147 | -1 | 0 | 0 | 39 |
| gen:2:6:13:4 | 27 | -1 | - | -1 | 4 | 0 | 3 | 4041388 | 12 | 0 | 65535 (1) | 158 | 94 | -1 | 0 | 0 | 36 |
| gen:2:11:8:2 | 25 | -1 | - | -1 | 2 | 0 | 1 | 611669 | 12 | 0 | 2097152 (1) | 268 | 86 | -1 | 0 | 0 | 50 |
| gen:2:11:8:4 | 47 | -1 | - | -1 | 3 | 0 | 2 | 961200 | 12 | 0 | 2621440 (1) | 271 | 149 | -1 | 0 | 0 | 51 |
| gen:2:11:11:2 | 25 | -1 | - | 69 | 1 | 0 | 2 | 480594 | 12 | 0 | 0 (0) | 262 | 94 | -1 | 0 | 0 | 49 |
| gen:2:11:11:4 | 47 | -1 | - | 155 | 2 | 0 | 9 | 1048574 | 12 | 0 | 0 (0) | 236 | 193 | -1 | 0 | 0 | 48 |
| gen:2:11:13:2 | 25 | -1 | - | -1 | 0 | 0 | 6 | 917501 | 12 | 0 | 131072 (2) | 267 | 219 | -1 | 0 | 0 | 53 |
| gen:2:11:13:4 | 47 | -1 | - | 289 | 1 | 0 | 5 | 895664 | 12 | 0 | 0 (0) | 256 | 168 | -1 | 0 | 0 | 51 |

**outside**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| lay:2:m | 10 | -1 | - | 297 | 1 | 0 | 2 | 1867776 | 11 | 0 | 0 (0) | 80 | 54 | -1 | 0 | 0 | 25 |
| lay:4:m | 10 | -1 | - | -1 | 3 | 0 | 3 | 786432 | 11 | 0 | 131072 (1) | 106 | 80 | -1 | 0 | 0 | 29 |
| lay:6:m | 10 | 38 | 28 | 0 | 0 | 0 | 0 | 524288 | 11 | 0 | 0 (0) | 84 | 0 | 1 | 0 | 0 | 2 |
| t3:1 | 10 | -1 | - | 299 | 2 | 0 | 0 | 1835008 | 11 | 0 | 0 (0) | 110 | 93 | -1 | 0 | 0 | 29 |
| a1w | 13 | -1 | - | 0 | 1 | 0 | 2 | 699048 | 11 | 0 | 0 (0) | 137 | 106 | -1 | 0 | 0 | 32 |
| thin:2:m | 10 | 12 | 2 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 54 | 0 | 1 | 0 | 0 | 0 |
| thin:4:m | 10 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 0 |
| thin:6:m | 10 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 0 |

**game**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| game:fill | 30 | -1 | - | 0 | 1 | 0 | 1 | 3407871 | 45 | 0 | 0 (0) | 215 | 140 | -1 | 0 | 0 | 154 |
| game:fill_10 | 10 | -1 | - | 0 | 1 | 0 | 0 | 1354405 | 33 | 0 | 0 (0) | 84 | 0 | -1 | 0 | 0 | 121 |
| game:laid_scaled | 10 | -1 | - | -1 | 3 | 214 | 28 | 25559040 | 91 | 131072 | 524288 (5) | 348 | 316 | -1 | 0 | 0 | 176 |
| game:poured | 40 | -1 | - | -1 | 2 | 0 | 5 | 2970964 | 45 | 0 | 262144 (1) | 373 | 310 | -1 | 0 | 0 | 165 |
| game:calm | 0 | -1 | - | 0 | 0 | 0 | 0 | 0 | 23 | 0 | 0 (0) | 192 | 0 | -1 | 0 | 0 | 0 |
| game:level | 10 | -1 | - | 0 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 228 | 0 | -1 | 0 | 0 | 1 |

### Beside V0: what differs and why

V0 is spike 1's run of the laws in force: `settling_spikes/spike-1/logs/V0/` (the family digest and the two pours to tick 200) and `spike-1/logs/explore/extra/V0.log` (the eight outside). Beside it stand playtest 1's pours to tick 300 (`settling_spikes/playtest-1/`) and spike 4's sink and pin (`spike-4/logs/sink_V0.out`).

**What is equal.**

- **The pours.** Every T line equals V0 at every one of ticks 1 to 200 in the live count, moving, nonzero, top speed, skipped, over and holes, both liquids.
  - The end of V0's run is equal too. At tick 200 the mercury pour reads moving 377, top speed 88 066, over 7, holes 1 and a pit of 5.467 cells; the water pour reads moving 325, top speed 76 940, over 4, holes 0 and a pit of 5.544 cells.
  - The check run to tick 300 (`logs/base/check/pours_301.log`) equals playtest 1's tick lines at ticks 30, 60, ..., 300 in particles, moving and top speed, both liquids: 20 of 20. At tick 300 that is moving 305 at top speed 60 027 for mercury and moving 248 at 32 241 for water.
  - The pours of record run 260 ticks (spike 4's `POUR_TICKS`). Their last tick reads moving 293 for mercury and 304 for water.
- **The family.** Every scene's tick at rest equals V0: 11 at rest, the same 11, at the same ticks (fill:6/16 at 51, fill:7/16 at 40, fill:8/16 at 25, fill:9/16 and fill:10/16 at 56, fill:12/16 at 89, fill:13/16 at 57, fill:15/16 at 112, fill:16/16 at 192, a7 at 13, gen:1:3:13:2 at 204). So do the moving count, over and holes at the end. Sorted, counted as no unsorted amount at the end, is 25 of 58 in both.
- **The outside.** Each scene's rest equals V0 (lay:6:m at 38, the three thin scenes at 12, 13 and 13, the other four awake), as do the moving count, over, holes and the unsorted columns. The end state itself is equal too: the twin's own hash at the end (`twin_hash` in the line; `hash` is the CellTick's) equals V0's `HASH` line bit for bit in all eight.
- **The sink.** sink:1 (smoke run) first moves at substep 22 and arrives whole at substep 95: V0's pin (22 and 95). The check run of the whole set (fix round 1, below) equals spike 4's V0 run in every first move and every arrival of all nine scenes.
- **The sliver.** All twelve scenes equal Task 12's table figure for figure (the sliver section below).
- **The trap.** 2 359 296 q of the 4 718 592 escaped, the rest conserved (smoke run; ruling R196's expected FAIL).

**The three allowed departures.** Each was traced on the end state by a trace script kept with the task's working records, outside the repository: it runs a scene as the probe does and, for every cell of the end state, applies both the spike's rule and the probe's, printing the count each gives and, for each cell only the probe counts, which of the spike's conditions it fails (a sixteenth above, a hole, the slack).

1. **Short: the slack, the hole and the sixteenth above.** The probe counts a cell short when the smallest particle of the cell above fits: fill + it <= FRAC_ONE (S16's fit). The spike also asked for a cell of a sixteenth somewhere above, did not count a hole as short, and allowed 256 q of slack. So the probe's count is the spike's plus three kinds of cell, and it differs only upward.
   - The traces show the spike's figure exactly in each case:
     - a8: 4 = V0's 2 + 2 within the slack (cells at 917 504 q under a particle of 131 072 q, fill + it exactly FRAC_ONE).
     - gen:1:3:8:2: 3 = V0's 1 + 1 within the slack + 1 with no sixteenth above.
     - a3:2: 3 = V0's 2 + 1 with no sixteenth above.
     - The mercury pour at tick 1: 5 = V0's 4 + 1 hole, cell (48, 17).
     - lay:4:m (outside): 3 = V0's 1 + 2 within the slack.
   - Why the scenes not traced one by one need no trace. Each of the spike's three extra conditions (a sixteenth above, not a hole, outside the slack) is one more thing a cell must meet to be counted, so every cell the spike counts the probe counts too. Each departure only adds cells to the count: `short` is never under V0's on the same end state, and the scenes that differ are exactly those whose end state holds at least one cell the probe's fit counts and the spike excluded: a hole under liquid, a cell with no cell of a sixteenth above it, or a cell whose fill and the smallest particle above come within the 256 q of slack of a cell. The logs agree: in every scene that differs, the probe's figure is above V0's. What the argument does not give, and no trace was made for, is which of the three kinds makes each difference in the scenes below.
   - Recounted from the logs (`logs/base/family.log` against V0's family digest): 18 family scenes differ in `short` and in nothing else, all upward. They are the three traced above (a8, gen:1:3:8:2 and a3:2) and fifteen more: a3:4, a3:5, a5, a6, gen:1:11:8:2, gen:1:11:11:2, gen:1:11:11:4, gen:1:11:13:2, gen:2:3:8:4, gen:2:3:13:2, gen:2:3:13:4, gen:2:6:8:2, gen:2:6:8:4, gen:2:11:11:4 and gen:2:11:13:2. A nineteenth family scene, gen:2:3:11:4, differs by the third departure only (below), not in `short`. Outside the family, lay:4:m differs in `short` (traced above), and the pours from tick 1.
2. **Spread: the dropped margin.** The low is taken over every column whose floor lies under the pool's top. The spike left out the columns within the top rows' largest particle of the top. V0 printed the spread as a float in particles, so it is not compared figure for figure. `tests/unit/test_settling_measure.gd` (`measure_departures_from_the_spike`) pins the departure on a state built by hand.
3. **Gas out of the surface and the unsorted measure.** The surface, the top row, its largest particle and the unsorted amount read only the kinds that are not gas.
   - One family scene differs by it. gen:2:3:11:4 has 3 unsorted columns against V0's 4. The trace finds one live gas particle, air of 125 611 q, in cell (8, 9). Column 8 is unsorted only when that particle is counted as the lighter liquid below. The scene is unsorted in both, so the sorted count (25) is equal.
   - The unit pin is the same test, with steam put in.

No other difference was found.

### The check run: the pours to tick 300

`logs/base/check/pours_301.log` is the pours set with `--ticks=301`: the playtest's 24 s after the stop. It is a check against playtest 1, not a run of record; the gates are read from `pours.log`. It ran on the probe as it stood before the last two fields of the row were added: the trap's `conserved` and the twin's own hash. Those fields change no figure.

### The sliver: a grain at an interface (ruling R185)

**What a sliver scene is.** A row of n cells side by side, every cell exactly full: a cell holds 1 048 576 q (quanta), and each cell here holds exactly that. Each cell has mercury under water. The mercury is a staircase: cell 0 holds 500 000 q of mercury, and each cell to the right holds a fixed step more (2000 q a column in the rows of 8 and 16 cells, 2040 q in the row of 33). The water fills each cell up to the full 1 048 576 q. In the first cell one grain of sand of q quanta takes the place of q quanta of water. The name `sliver:n:q` reads: n cells in the row, a grain of q quanta. The set has n = 8, 16 and 33 and q = 1, 7, 50 and 313: twelve scenes.

**Why the set exists.** Without the grain this row is at rest: every exchange that would level the mercury is under the dead band (S11: a share under 1024 q is not made) or stopped by the pace (S12: a slow liquid's key shares once in a pair in a phase). A trace run as the probe runs these scenes, with the grain left out (laid as 0 q), takes nothing in any of the three rows (a working trace of the task, not one of the logs of record). The exchange with change (S17) is held by neither law. It lets the grain cross a face whole while the same amount of the other liquid passes back; the review of Task 8 found, on a pair it replayed, that the grain crossing again with mercury passing the other way makes, over the round, an exchange of exactly the grain's amount. So with a grain of a third substance at the interface, the stage goes on levelling the mercury in steps of the grain's own amount, past the point where the dead band and the pace stopped it. It always ends: every take lowers the pool's potential strictly, and that potential is an integer bounded below (design 6.10). In all twelve scenes the stage reaches a fixed point well inside the 600 substeps run. The review of Task 8 found this case; ruling R185 kept the law as designed and put these scenes in the probe, so that the owner can choose with the figures in hand.

**How it is run.** Only here does the settle stage run before Task 14: the stage alone, on the state alone, for 600 substeps (50 ticks of 12 substeps), once with the walk in force and once with PLAIN (below).

**The columns.**

- **substeps with a take**: the substeps in which the stage did anything at all.
- **takes by kind**: what the stage did, counted by kind:
  - **XSHARE**, an exchange share (S15): two cells trade the same amount of two liquids, here mercury one way and water the other, so neither cell's fill changes.
  - **CHANGE**, an exchange with change (S17): one particle crosses the face whole, here the grain, and the same amount of another liquid passes the other way out of a larger particle, the "change", so again neither cell's fill changes.
  - **PLAIN**, as a column of its own (the last): the stage has a walk that skips candidates it has already valued and found no better. PLAIN is the same stage with that skipping off, every candidate valued. "PLAIN equal: true" means the two left the same state, word for word, and the same counts.
- **last take**: the substep of the stage's last take, and the same as whole ticks of 12 substeps and the substeps past them.
- **pairs capped**: the pair-phases that hit the pass cap. A substep runs in phases; in each phase every second pair of neighbouring cells is worked on. A pair-phase is one pair in one phase. In it the pair may take up to 32 candidates, one per pass (S7, `SETTLE_PASS_CAP`); one that takes a candidate in all 32 passes stops there and goes on in its next phase. That is a cap on work, not a refusal: nothing is turned down, it waits. N5's closed pass, which the gate H2 counts and must find none of, is another thing: the gravity guard that stops a pass from forming gravity at all where the arithmetic could overflow. None was closed in any sliver scene.
- **valuations most**: the most candidates one pair valued in one phase. A valuation is the stage working out the value of one candidate move on a pair; this is the work per pair-phase.
- **fixed point**: 1 when, at the end, one more run of the stage changes nothing.

| scene | substeps with a take | takes by kind | last take: substep (whole ticks + substeps) | pairs capped | valuations most | fixed point | PLAIN equal |
| --- | --- | --- | --- | --- | --- | --- | --- |
| sliver:8:1 | 326 | XSHARE 39, CHANGE 18961 | 326 (27, 2) | 537 | 673 | 1 | true |
| sliver:8:7 | 14 | XSHARE 24, CHANGE 519 | 14 (1, 2) | 16 | 673 | 1 | true |
| sliver:8:50 | 6 | XSHARE 17, CHANGE 116 | 6 (0, 6) | 1 | 672 | 1 | true |
| sliver:8:313 | 6 | XSHARE 18, CHANGE 14 | 6 (0, 6) | 0 | 147 | 1 | true |
| sliver:16:1 | 219 | XSHARE 147, CHANGE 13852 | 219 (18, 3) | 433 | 673 | 1 | true |
| sliver:16:7 | 107 | XSHARE 199, CHANGE 5589 | 107 (8, 11) | 153 | 673 | 1 | true |
| sliver:16:50 | 10 | XSHARE 49, CHANGE 116 | 10 (0, 10) | 1 | 672 | 1 | true |
| sliver:16:313 | 10 | XSHARE 50, CHANGE 14 | 10 (0, 10) | 0 | 147 | 1 | true |
| sliver:33:1 | 98 | XSHARE 153, CHANGE 3566 | 98 (8, 2) | 112 | 673 | 1 | true |
| sliver:33:7 | 39 | XSHARE 124, CHANGE 1300 | 39 (3, 3) | 41 | 673 | 1 | true |
| sliver:33:50 | 18 | XSHARE 118, CHANGE 90 | 18 (1, 6) | 1 | 672 | 1 | true |
| sliver:33:313 | 18 | XSHARE 118, CHANGE 14 | 18 (1, 6) | 0 | 147 | 1 | true |

**The ticks to the last take**, by grain and row width (whole ticks and the substeps past them):

| grain | 8 cells | 16 cells | 33 cells |
| --- | --- | --- | --- |
| 1 q | 27 + 2 | 18 + 3 | 8 + 2 |
| 7 q | 1 + 2 | 8 + 11 | 3 + 3 |
| 50 q | 0 + 6 | 0 + 10 | 1 + 6 |
| 313 q | 0 + 6 | 0 + 10 | 1 + 6 |

The 1 q row of 8 cells (`sliver:8:1`) is the row the plan names: 27 ticks and 2 substeps of takes, 18 961 exchanges with change, 39 exchange shares, 537 pair-phases at the cap and at most 673 valuations in one.

**Is 537 capped pair-phases expected, and what does it cost?** It is what the review of Task 8 predicted on this row: its model of the stage gave 18 961 crossings and 537 pair-phases at the cap for the 1 q grain on 8 cells. The design's own evidence had never met the cap (S7). What is shown: the count, 537 pair-phases at the cap in a run of 326 substeps with a take; the work in a pair-phase, at most 673 valuations; and that every scene ends at a fixed point of the stage, with the stage's books (amount, energy and solutes of each substance) equal before and after every run and the walk and PLAIN equal. At a fixed point no pair finds a first candidate, and the cap does not touch a pair's first candidate; so, by reading the law and not by a run, the state each scene ends in is a fixed point of the stage with or without the cap. What the cap does to the length of the tail and to the end state is **not shown**. No run without the cap was made: the cap is a constant of the design under `src/`, which this task leaves alone. The longer tails of the smaller grains (the table above) compare grains, not a run with the cap against one without, and are no evidence for the cap's cost.

**What moves on screen.** No cell's fill changes: every take keeps both of its cells exactly full (an exchange share trades equal amounts; an exchange with change passes back what crosses). What changes is where the mercury and the water meet in each cell, and where the grain is. The table below is the probe's record of it, read from the state at the start and the end of each scene and, for the grain, after every substep.

| scene | the grain: place @ substep first entered | the grain's place at the end (of 0 to n - 1) | mercury spread: start, end (q) | step between neighbours at the end: least, most (q) | faces whose step changed (of n - 1) |
| --- | --- | --- | --- | --- | --- |
| sliver:8:1 | 0@0 1@4 3@5 5@6 6@7 7@326 | 7 of 0 to 7 | 14000, 8106 | 0, 1764 | 7 of 7 |
| sliver:8:7 | 0@0 1@2 3@3 5@4 7@5 | 7 of 0 to 7 | 14000, 10387 | 1, 1929 | 7 of 7 |
| sliver:8:50 | 0@0 1@2 | 0 of 0 to 7 | 14000, 11084 | 26, 2013 | 7 of 7 |
| sliver:8:313 | 0@0 | 0 of 0 to 7 | 14000, 11143 | 34, 2001 | 7 of 7 |
| sliver:16:1 | 0@0 1@4 3@5 5@6 7@7 9@8 11@9 13@10 14@11 12@93 10@94 8@95 6@96 4@97 2@108 | 0 of 0 to 15 | 30000, 24405 | 1, 2005 | 15 of 15 |
| sliver:16:7 | 0@0 1@2 3@3 5@4 7@5 9@6 11@7 13@8 15@9 14@18 12@21 10@22 8@23 6@24 4@25 2@29 | 15 of 0 to 15 | 30000, 21246 | 6, 1912 | 15 of 15 |
| sliver:16:50 | 0@0 1@2 | 0 of 0 to 15 | 30000, 27084 | 26, 2007 | 10 of 15 |
| sliver:16:313 | 0@0 | 0 of 0 to 15 | 30000, 27143 | 34, 2000 | 7 of 15 |
| sliver:33:1 | 0@0 1@2 3@3 5@4 7@5 9@6 11@7 13@8 15@9 17@10 19@11 21@12 23@13 25@14 27@15 29@16 31@17 32@18 | 32 of 0 to 32 | 65280, 61530 | 0, 2040 | 16 of 32 |
| sliver:33:7 | 0@0 1@2 3@3 5@4 7@5 9@6 11@7 13@8 15@9 17@10 19@11 21@12 23@13 25@14 27@15 29@16 31@17 32@18 | 32 of 0 to 32 | 65280, 61600 | 4, 2040 | 14 of 32 |
| sliver:33:50 | 0@0 | 0 of 0 to 32 | 65280, 62350 | 37, 2040 | 9 of 32 |
| sliver:33:313 | 0@0 | 0 of 0 to 32 | 65280, 62409 | 106, 2040 | 9 of 32 |

Columns: each place the grain entered for the first time, with the substep (place 0 is the leftmost cell, where the grain is laid; n - 1 the rightmost); the grain's place at the end; the mercury's spread across the row (its largest cell less its smallest) at the start and at the end; the least and the most step between neighbouring cells at the end; and how many of the n - 1 faces between neighbours have a step different from the start's. The step at each face is in the scene's line (`mercury_steps_end`).

What the record shows, scene by scene:

- **The grain travels, then works where it ends.** With 1 q and 7 q it travels the row: in 8:1 it enters places 1, 3, 5 and 6 by substep 7 and the last place, 7, at substep 326, where it ends; in 8:7 it reaches place 7 by substep 5; in 33:1 and 33:7 it crosses the whole row in 18 substeps and ends in the last place; in 16:7 it reaches place 15 by substep 9, travels back as far as place 2 and ends in place 15; in 16:1 it reaches place 14 by substep 11, travels back from substep 93 and ends in place 0. With 50 q it enters place 1 at substep 2 and ends in place 0 in the rows of 8 and 16, and never leaves place 0 in the row of 33; with 313 q it never leaves place 0.
- **The end state is levelled at one face, and in two rows at two.** The face beside the place where the grain ends is levelled to almost nothing: 0 to 6 q in the 1 q and 7 q rows, and 26 to 106 q in the 50 q and 313 q rows (the face between places 0 and 1). In the 7 q rows the step there has passed zero and reversed: -1, -6 and -4 q in 8:7, 16:7 and 33:7 (the table's least step is its size, without the sign). Two rows have a second low face: 8:1's last two faces read 6 and 0 q, and 16:7 reads 98 q between places 1 and 2 beside the -6 q at its last face. Every other face keeps a step of 1166 to 2040 q, against 2000 q (2040 q in the row of 33) at the start.
- **The spread, before and after:** 8:1 14 000 to 8106 q; 8:7 14 000 to 10 387; 8:50 14 000 to 11 084; 8:313 14 000 to 11 143; 16:1 30 000 to 24 405; 16:7 30 000 to 21 246; 16:50 30 000 to 27 084; 16:313 30 000 to 27 143; 33:1 65 280 to 61 530; 33:7 65 280 to 61 600; 33:50 65 280 to 62 350; 33:313 65 280 to 62 409.
- **How large the change in the rest state is.** Beside the levelled faces the other steps shrink by up to 834 q (16:7, 1166 q left of 2000) and a few grow by up to 13 q (8:50, 2013 q), so the spread across the row falls by 42 percent in 8:1, 20 to 26 percent in the other rows of 8, 9 to 29 percent in the rows of 16, and 4 to 6 percent in the rows of 33. In the rows of 33 most faces are untouched: 16 of 32 changed in 33:1, 14 in 33:7 and 9 in 33:50 and 33:313, the untouched ones still at 2040 q. In the rows of 8 every face changed. In the six rows of 50 q and 313 q, faces far from the grain changed while it stayed at place 0 or 1: as far as the face between places 6 and 7 in the rows of 8, between 11 and 12 in the rows of 16 and between 30 and 31 in the rows of 33. Those rows took exchange shares (17 to 118, the table above); the record counts them and does not say which faces they crossed, and that each is of at least 1024 q is the law's (S11, the dead band), not a reading of the record. In a cell's terms all of it is small: the largest spread at the end, 62 409 q, is 6 percent of a cell, and the largest change of any one step, 2044 q (33:7's last face, from 2040 to -4 q), is a fifth of a percent of a cell.

**Checked by a second model.** The review of Task 8 wrote its own model of the stage. Run in the twin's phase order (the twin's first phase pairs the cells at even grid x, and the row's first cell sits at grid x 1), it agrees with the twin on every row it was run on: in the substeps with a take and in the takes counted, on eight of the twelve rows (8:1, 8:7, 8:50, 8:313, 16:1, 16:50, 33:1, 33:50). The other four (16:7, 16:313, 33:7 and 33:313) were not run in the model. In its own phase order the model runs one substep fewer in 8:50, 8:313, 16:50 and 33:1. All twelve scenes equal Task 12's table figure for figure. The grain's places and the mercury at the end were checked the same way: the re-review of fix round 1 replayed the walk on 8:1, 8:50 and 33:1 in a script of its own, and its grain trails, end spreads (8106, 11 084 and 61 530 q) and steps at the end equal the probe's record. Since 2026-12-27 (the settling plan's Task 22, its handed item 12; ruling R199) the two models and their logs are kept in the tree, under `diagnosis/sliver_models/`, in the workspace's layout, so that `task-12-logs/reviewer/row_phases.py` finds Task 8's model by its own relative path: Task 8's review's model, `task-8-logs/reviewer/impl_model.py`, its replay `replay.py` and its row runner `row.py`, with `row.log` and `replay.log` and the implementer's sweep log the replay reads, `task-8-logs/sweep_full.log.gz`; the run in the twin's phase order, `task-12-logs/reviewer/row_phases.py`, with `row_phases.log`; and the re-review's script, `task-13-logs/reviewer/sliver_grain.gd.txt` (the workspace's `sliver_grain.gd`, renamed so that the editor does not load it), with `sliver_grain.log`. They model the stage's first law, under which the check was made, and not the flat law of amendment 3.

### Smoke runs: one scene of every other set

These scenes come from the sets that have no run of record yet: the shortest scene of each, under a 600 s cap, in `logs/base/smoke/`. They check that the probe runs every form and every set's fields. They are not records of their sets. Every gate line of a smoke run reads FAIL (incomplete), since a gate passes only over its sets seen whole, except in `slack` and `trap`, sets of one scene, which a smoke run sees whole. The table gives the gates that FAIL on the scene's own row: from an incomplete line, those that say "the rows given read FAIL". They were rerun on the probe as committed after fix round 2.

| set | scene | seconds | result |
| --- | --- | --- | --- |
| heap | heap:Mercury | 1 | at rest 2; FAIL on its own row: K2 heap, K6 heap |
| slack | slack | 30 | at rest 19; FAIL on its own row: none |
| sink | sink:1 | 2 | at rest -1; FAIL on its own row: K9 sink |
| motion | motion:bubble | 1 | at rest 9; FAIL on its own row: K7 motion |
| eruption | eruption:water | 1 | at rest -1; FAIL on its own row: none |
| trap | trap | 1 | at rest 16; FAIL on its own row: H4 trap |
| order | order:fill:11/16 | 8 | at rest -1; FAIL on its own row: none |
| width | width:16:Water | 7 | at rest 49; FAIL on its own row: none |
| deep | deep:Water | 196 | at rest -1; FAIL on its own row: none |
| odd | odd:pocket | 35 | at rest -1; FAIL on its own row: none |
| flips | fill:7/16 | 4 | at rest 40; FAIL on its own row: none |
| pours2 | pour2:wm | 600 | cut by the 600 s cap at tick 254 (not waited for) |

The pours2 scene is cut by the cap as before, and was left so (not run to its end). Its mercury never sleeps, so the water is queued at the rest cap, tick 210, and the run would go on to 60 + 150 + 60 + 200 ticks. The sink's K9 reads sink:1's arrival at substep 95 against the pace's derived 78; 95 is V0's own figure.

**The sink set whole: a check run** (`logs/base/check/sink.log`, fix round 1). All nine sink scenes were run on the fixed probe, in 1807 s, so that K9 is read over the set it judges. It is a check, not a run of record; it ran on the probe before the last wording changes of the gate lines and of the eruption's line, which touch no sink figure, and its gates were read back from the log by `--gates` on the probe as committed. On the laws in force:

| scene | first move (substep) | arrived (substep) | derived | whole | rows risen |
| --- | --- | --- | --- | --- | --- |
| sink:1 | 22 | 95 | 78 | yes | 6 |
| sink:mercury_in_water | 23 | 612 | 532 | yes | 41 |
| sink:mercury_in_oil | 24 | 616 | 1221 | yes | 41 |
| sink:mercury_in_acid | 25 | 647 | 733 | yes | 41 |
| sink:sand_in_water | 36 | 1000 | 821 | yes | 41 |
| sink:grain_in_water | 38 | 934 | 821 | yes | 41 |
| sink:water_in_mercury | 27 | 667 | 266 | yes | 41 |
| sink:oil_in_water | 1051 (derived 61) | not in the 200 ticks | none asked | yes | 16 (39 asked) |
| sink:cell_of_mercury_in_water | 17 | 1283 | 532 | yes | 41 |

Every first move and every arrival equals spike 4's V0 run (`spike-4/logs/sink_V0.out`) figure for figure, the oil's end row (54, 16 rows above its start) and the cell of mercury's 1283 included. H1 to H5 PASS (the books checked at every tick's end in all nine), and K9 FAILs in all nine but none by a missing scene: as the plan expects, the sink is unpaced on the laws in force (too slow in five, too fast in two, oil 1051 against 61 and 16 rows against 39).

**The eruption set whole: a check run** (`logs/base/check/eruption.log`, fix round 2). Both rows on the committed probe: H1 PASS with the books formed in both (41 checks each, none failed), and H7 FAILs on the mercury row (17 particles at the cap), as the eruption's own record shows.

### The sets width and odd

`width` (four widths of four liquids and a vessel) and `odd` (`odd:pocket`, `odd:sealed`, `odd:three`, `odd:pile`) are the controller's scenes, rulings R194 and R195. No spike stands behind them, so there is no V0 figure to compare them with. Their first figures come from the smoke runs here and from the measuring task's runs.

## The stage wired in: the arms of the settling plan's Task 14 (2026-12-13)

Arms M1 to M3 measured the tree before amendment 1's laws (S19 to S22, S24, S25) were built; the tree with them is measured in "Run of record: amendment 1's laws as built (2026-12-20)", the last section of this report.

This section is the record of the measuring done on the working tree with stage 14b (`LiqSettle`) inside the twin's substep, stage 7's density correction removed and stage 13b's push kept for gas alone. The tree stood on `58e9400` and was **not committed**: the measuring ended at a lost gate (below, "Lost gates"), and by the plan's rule the tree stays as it is until the controller rules. The logs under `logs/m1`, `logs/m2`, `logs/m3`, `logs/m1_boundary`, `logs/m3_boundary` and `logs/traces` and this section are the inert record.

### The arms

Two temporary switches stood in the tree while these ran, and no other: `LiqMass.r24` (stage 3b reads the cell's dominant substance for a particle resting in a medium, rule R24, or the particle's own) and `LiquidTwinSolver.size_rule` (the boundary's walk mends sizes, design 6.11, or is the plain walk). The probe set them from `--r24=on|off` and `--size=on|off`.

| arm | R24 | size rule | logs |
| --- | --- | --- | --- |
| M1 | on | on | `logs/m1/` |
| M2 | off | on | `logs/m2/` |
| M3 | on | off | `logs/m3/` |

M4 (R24 off, size off) was not run: the plan runs it only if R24 goes, and R24 stays (below).

Every set ran in every arm: `pours`, `pours2`, `family`, `outside`, `heap`, `slack`, `sink`, `game`, `motion`, `eruption`, `trap`, `order`, `width`, `deep`, `odd`, `flips`, `sliver`; 138 rows an arm. The queue is `run_arm.sh` (ruling R201c): a set a process, and `pours2`, `sink` and `width` a scene a process (ruling R199), never more than four probe processes at once, no `-d`. Each arm's `queue.txt` is the queue's own record of every job. The gates were read back from each arm's rows with `--gates=<the arm's directory>` into `logs/<arm>/gates.log`, so every verdict below is a verdict on whole sets.

No log of M1 or M2 holds a `SCRIPT ERROR` or an `ERROR:` line. One log of M3 does: `logs/m3/deep.log` holds 38 of `SCRIPT ERROR: Assertion failed: LiqViscosity: the Laplacian does not fit a signed word` (`stage_viscosity.gd:168`), all in `deep:Mercury` with the size rule off; the probe runs without the debugger, so the run went on, and gate H2 reads it (below).

One cap was lifted, and is said here as ruling R199 asks. `width:vessel` holds 17 800 to 19 900 particles and runs at 22 to 27 s a tick while awake, for a 184-tick pour and then up to 300 ticks. Under M1 it could not finish within the queue's two-hour cap; its cap was lifted at 17:40 by ending the `timeout` wrapper alone, the probe ran to its own end (10 691 s) and its output, whole, was renamed from `.cut.txt` to `.log` by hand. `logs/m1/queue.txt` therefore reads "status 137" for it and carries a line saying so. Under M2 and M3 the vessel ran under an eight-hour cap (12 241 s and 15 566 s).

Wall seconds, the probe's own, summed over a set's processes:

| set | scenes | M1 | M2 | M3 |
| --- | --- | --- | --- | --- |
| deep | 2 | 1440 | 1113 | 995 |
| eruption | 2 | 0 | 0 | 0 |
| family | 58 | 1095 | 1600 | 1502 |
| flips | 4 | 249 | 138 | 183 |
| game | 6 | 694 | 669 | 693 |
| heap | 4 | 24 | 17 | 18 |
| motion | 2 | 5 | 3 | 4 |
| odd | 4 | 1855 | 591 | 811 |
| order | 4 | 290 | 127 | 196 |
| outside | 8 | 193 | 88 | 105 |
| pours | 2 | 606 | 528 | 485 |
| pours2 | 2 | 2106 | 1945 | 1805 |
| sink | 9 | 2116 | 2398 | 2053 |
| slack | 1 | 212 | 192 | 155 |
| sliver | 12 | 32 | 34 | 26 |
| trap | 1 | 0 | 0 | 0 |
| width | 17 | 21294 | 22930 | 25522 |
| all | | 32211 | 32373 | 34553 |

The machine was shared with another project's Godot runs throughout, so these are not clean timings.

### The gates of the three arms

Each arm's `gates.log` holds 103 gate lines. Every line of the three, side by side (a FAIL carries the gate's own words):

| gate | set | m1 | m2 | m3 |
| --- | --- | --- | --- | --- |
| H1 | deep | PASS | PASS | PASS |
| H1 | eruption | PASS | PASS | PASS |
| H1 | family | PASS | PASS | PASS |
| H1 | flips | PASS | PASS | PASS |
| H1 | game | PASS | PASS | PASS |
| H1 | heap | PASS | PASS | PASS |
| H1 | motion | PASS | PASS | PASS |
| H1 | odd | PASS | PASS | PASS |
| H1 | order | PASS | PASS | PASS |
| H1 | outside | PASS | PASS | PASS |
| H1 | pours | PASS | PASS | PASS |
| H1 | pours2 | PASS | PASS | PASS |
| H1 | sink | PASS | PASS | PASS |
| H1 | slack | PASS | PASS | PASS |
| H1 | sliver | PASS | PASS | PASS |
| H1 | trap | PASS | PASS | PASS |
| H1 | width | PASS | PASS | PASS |
| H2 | deep | PASS | PASS | **FAIL**: passes closed by N5 in: deep:Mercury; script errors in the set's log: 38 |
| H2 | eruption | PASS | PASS | PASS |
| H2 | family | PASS | PASS | PASS |
| H2 | flips | PASS | PASS | PASS |
| H2 | game | PASS | PASS | PASS |
| H2 | heap | PASS | PASS | PASS |
| H2 | motion | PASS | PASS | PASS |
| H2 | odd | PASS | PASS | PASS |
| H2 | order | PASS | PASS | PASS |
| H2 | outside | PASS | PASS | PASS |
| H2 | pours | PASS | PASS | PASS |
| H2 | pours2 | PASS | PASS | PASS |
| H2 | sink | PASS | PASS | PASS |
| H2 | slack | PASS | PASS | PASS |
| H2 | sliver | PASS | PASS | PASS |
| H2 | trap | PASS | PASS | PASS |
| H2 | width | PASS | PASS | PASS |
| H3 | deep | PASS | PASS | PASS |
| H3 | eruption | PASS | PASS | PASS |
| H3 | family | PASS | PASS | PASS |
| H3 | flips | PASS | PASS | PASS |
| H3 | game | PASS | PASS | PASS |
| H3 | heap | PASS | PASS | PASS |
| H3 | motion | PASS | PASS | PASS |
| H3 | odd | PASS | PASS | PASS |
| H3 | order | PASS | PASS | PASS |
| H3 | outside | PASS | PASS | PASS |
| H3 | pours | PASS | PASS | PASS |
| H3 | pours2 | PASS | PASS | PASS |
| H3 | sink | PASS | PASS | PASS |
| H3 | slack | PASS | PASS | PASS |
| H3 | sliver | PASS | PASS | PASS |
| H3 | trap | PASS | PASS | PASS |
| H3 | width | PASS | PASS | PASS |
| H4 | deep | PASS | PASS | PASS |
| H4 | eruption | PASS | PASS | PASS |
| H4 | family | PASS | PASS | PASS |
| H4 | flips | PASS | PASS | PASS |
| H4 | game | PASS | PASS | PASS |
| H4 | heap | PASS | PASS | PASS |
| H4 | motion | PASS | PASS | PASS |
| H4 | odd | **FAIL**: 4 at rest, over in: odd:sealed | **FAIL**: 4 at rest, over in: odd:sealed | **FAIL**: 4 at rest, over in: odd:sealed |
| H4 | order | PASS | PASS | PASS |
| H4 | outside | PASS | PASS | PASS |
| H4 | pours | PASS | PASS | PASS |
| H4 | pours2 | PASS | PASS | PASS |
| H4 | sink | PASS | PASS | PASS |
| H4 | slack | PASS | PASS | PASS |
| H4 | sliver | PASS | PASS | PASS |
| H4 | trap | PASS | PASS | PASS |
| H4 | width | PASS | PASS | PASS |
| H5 | deep | PASS | PASS | PASS |
| H5 | eruption | PASS | PASS | PASS |
| H5 | family | PASS | PASS | PASS |
| H5 | flips | PASS | PASS | PASS |
| H5 | game | PASS | PASS | PASS |
| H5 | heap | PASS | PASS | PASS |
| H5 | motion | PASS | PASS | PASS |
| H5 | odd | PASS | PASS | PASS |
| H5 | order | PASS | PASS | PASS |
| H5 | outside | PASS | PASS | PASS |
| H5 | pours | PASS | PASS | PASS |
| H5 | pours2 | PASS | PASS | PASS |
| H5 | sink | PASS | PASS | PASS |
| H5 | slack | PASS | PASS | PASS |
| H5 | sliver | PASS | PASS | PASS |
| H5 | trap | PASS | PASS | PASS |
| H5 | width | PASS | PASS | PASS |
| H6 | order | PASS | PASS | PASS |
| H7 | eruption | **FAIL**: 2 rows, a particle at the cap in: eruption:mercury | PASS | **FAIL**: 2 rows, a particle at the cap in: eruption:mercury |
| H8 | game | **FAIL**: 4 of 4 scenes run, a clause unmet in: game:laid_scaled, game:poured | **FAIL**: 4 of 4 scenes run, a clause unmet in: game:poured | **FAIL**: 4 of 4 scenes run, a clause unmet in: game:poured |
| K1 | family | PASS | **FAIL**: at rest 58 of 58, within 50 ticks of the stop 41; not within: a3:3, a3:4, gen:1:6:8:2, gen:1:6:8:4, gen:1:6:11:2, gen:1:6:11:4, ... | **FAIL**: at rest 58 of 58, within 50 ticks of the stop 51; not within: a3:5, gen:2:6:8:2, gen:2:6:8:4, gen:2:6:11:2, gen:2:6:11:4, gen:2:6:13:2, ... |
| K1 | outside | **FAIL**: at rest 7 of 8, within 50 ticks of the stop 7; not within: lay:4:m | **FAIL**: at rest 7 of 8, within 50 ticks of the stop 7; not within: lay:4:m | **FAIL**: at rest 7 of 8, within 50 ticks of the stop 7; not within: lay:4:m |
| K1 | pours | PASS | PASS | PASS |
| K1 | slack | **FAIL**: at rest 0 of 1, within 60 ticks of the stop 0; not within: slack | **FAIL**: at rest 0 of 1, within 60 ticks of the stop 0; not within: slack | **FAIL**: at rest 0 of 1, within 60 ticks of the stop 0; not within: slack |
| K2 | family | PASS | PASS | PASS |
| K2 | heap | PASS | PASS | PASS |
| K2 | pours | PASS | PASS | PASS |
| K3 | family+outside | PASS | PASS | PASS |
| K4 | family | PASS | PASS | PASS |
| K4 | outside | PASS | PASS | **FAIL**: sorted 7 of 8 (floor 8), the worst column 37280 q; unsorted: lay:4:m |
| K5 | pours | PASS | PASS | **FAIL**: not met in: pour:Water |
| K6 | heap | PASS | PASS | PASS |
| K7 | motion | PASS | PASS | PASS |
| K8 | pours2 | **FAIL**: pour2:mw sorted +59 asleep +72 unsorted 0 q in 0; pour2:wm sorted +29 asleep +126 unsorted 0 q in 0; not met: pour2:mw, pour2:wm | **FAIL**: pour2:mw sorted +26 asleep +59 unsorted 0 q in 0; pour2:wm sorted +36 asleep +95 unsorted 0 q in 0; not met: pour2:wm | PASS |
| K9 | sink | PASS | PASS | PASS |

### The decisions of Step 5, by the design's rules

**R24 (design C5): R24 stays.** The rule: R24 goes when under M2 every hard gate holds, H7 among them, and the counts of K1 are no lower than under M1; otherwise it stays, and what it leaves unmet is a lost gate.

- Under M2 H7 holds: both eruption rows read 0 particles at `VEL_CAP_Q` and a fastest speed of 0 (the stage-3b word: `rho` 524 916 and `inv_rho` 130 915 in the water row, 7 078 516 and 9 708 in the mercury row). Under M1 the same rows read `rho` 1 258 and `inv_rho` 54 625 975 (the steam's), a fastest speed of 264 721 with none at the cap in the water row and **17 particles at the cap (655 360) in the mercury row**. These are risk 17's printed integers under both settings.
- Under M2 not every hard gate holds: H8 fails in `game:poured` and H4 in `odd:sealed` (both fail under every arm).
- The counts of K1 are lower under M2: the family is at rest in 58 of 58 under both, but **within 50 ticks of the stop in 41 under M2 against 54 under M1** (floor 53). The outside (7 of 8), the pours (2 of 2) and the slack (0 of 1) count the same under both.

So R24 stays, M4 is not run, and H7 is what R24 leaves unmet: **a lost gate** (below). H7 is lost under M1 and M3 and held under M2, so it is not "lost under both"; no law on R23's ranking is written here.

What else R24 moves, for the controller's ruling. The family's late scenes, ticks from the stop to asleep:

| arm | within 50 | median | longest | the scenes over 50 |
| --- | --- | --- | --- | --- |
| M1 (R24 on) | 54 | 23 | 65 | a3:5 +58, gen:2:6:11:2 +65, gen:2:6:13:2 +57, gen:2:6:13:4 +62 |
| M2 (R24 off) | 41 | 21 | 175 | a3:3 +86, a3:4 +125, gen:1:6:8:2 +72, gen:1:6:8:4 +52, gen:1:6:11:2 +102, gen:1:6:11:4 +79, gen:1:6:13:2 +68, gen:1:11:8:2 +125, gen:1:11:8:4 +63, gen:1:11:13:2 +116, gen:1:11:13:4 +101, gen:2:6:8:4 +80, gen:2:6:11:2 +103, gen:2:6:13:2 +97, gen:2:6:13:4 +175, gen:2:11:8:2 +84, gen:2:11:13:4 +93 |
| M3 (R24 on, size off) | 51 | 24 | 107 | a3:5 +107, gen:2:6:8:2 +61, gen:2:6:8:4 +78, gen:2:6:11:2 +89, gen:2:6:11:4 +51, gen:2:6:13:2 +86, gen:2:6:13:4 +84 |

With R24 off, on the other hand: `game:laid_scaled` meets every clause of its judge (it fails the layering clause under M1); `pour2:mw` meets K8 (sorted +26, asleep +59; under M1 +59 and +72); K3's count within a 64th is 47 of 66 against 32; `odd:three` is asleep 65 ticks after its stop against 251; and the interface is one row (design 10.1) in 31 of the family's 47 two-liquid scenes against 8 (the table "The interface row at the end" below). The rule read by C5 decides for R24 all the same; these are for the ruling on the lost gates.

**The size rule (design C4, 6.11): it goes back to the controller.** The rule: compare the arm with the rule on (M1) and off (M3) at the chosen R24; a scene that loses a gate with the rule on sends the rule back to the controller with its trace. Three scenes lose a gate with the rule on that they hold with it off:

| scene | gate | rule on (M1) | rule off (M3) | trace |
| --- | --- | --- | --- | --- |
| `game:laid_scaled` | H8, the judge's layering clause | unmet: "a 64th of water in row 69 under a 64th of mercury in row 68" | every clause met, the interface at row 68 | `logs/traces/game_laid_scaled_m1_end.log`, `game_laid_scaled_m3_end.log` |
| `pour2:mw` | K8, sorted within 30 ticks of the stop | sorted +59 (asleep +72) | sorted +25 (asleep +63) | `logs/m1/pours2__pour2_mw.log`, `logs/m3/pours2__pour2_mw.log` (a `T` line a tick) |
| `pour2:wm` | K8, asleep within 100 ticks of the stop | asleep +126 (sorted +29) | asleep +57 (sorted +17) | `logs/m1/pours2__pour2_wm.log`, `logs/m3/pours2__pour2_wm.log` |

`game:laid_scaled` with the rule on ends still (its first sleep at tick 94) with the mercury's row 69 full but for three pockets of water (131 341 q in the row's last cell, 25 300 q and 7 446 q) and beads of mercury standing in row 68 above the full row (105 352 q in one cell, and 10 102 to 16 263 q in eight more): every column is sorted (K4's measure reads 0 q), and no row is the interface. With the rule off the same scene ends with the interface at row 68.

With the rule off, other gates are lost that the rule on holds:

| gate | rule on (M1) | rule off (M3) |
| --- | --- | --- |
| K1 family | 54 within 50 (floor 53) | **51** |
| K4 outside | 8 of 8 sorted | **7 of 8**: `lay:4:m` ends with 37 280 q unsorted in its worst column |
| K5 pours | met | **not met** in `pour:Water`: the pit cell holds 1 049 447 q, over a cell |
| H2 deep | holds | **fails**: N5 closed 25 passes in `deep:Mercury`, and the log holds 38 failed asserts of 7.3 (the viscosity Laplacian past a signed word) |
| `width:vessel` (no gate) | asleep at tick 378, flat within 131 414 q, no hole, no short cell | **never at rest**: 17 814 of 18 275 particles moving at tick 484, a particle at the cap, 5 holes, 173 short cells, 28 cells over, and the measure's `gas` reads 68 |

The measures the rule asks for, per set (A is M1, the rule on; B is M3, the rule off):

scenes in both: 138; with one state hash: 57

| set | scenes | at rest A / B | within 50 A / B | strictly sorted A / B | live A / B | under SIZE_MIN_Q A / B | above SIZE_MAX_Q A / B | wakes after the first sleep A / B | longest first sleep to last wake A / B | waiting A / B |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| deep | 2 | 0 / 0 | 0 / 0 | 2 / 2 | 11490 / 11776 | 4 / 110 | 0 / 57 | 0 / 0 | 0 / 0 | 0 / 0 |
| eruption | 2 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| family | 58 | 58 / 58 | 54 / 51 | 58 / 58 | 10130 / 10997 | 172 / 708 | 0 / 164 | 0 / 0 | 0 / 0 | 33727 / 52747 |
| flips | 4 | 4 / 4 | 3 / 1 | 4 / 4 | 775 / 827 | 5 / 22 | 0 / 14 | 0 / 0 | 0 / 0 | 4546 / 8370 |
| game | 6 | 0 / 0 | 0 / 0 | 5 / 5 | 1495 / 1578 | 15 / 27 | 0 / 6 | 0 / 0 | 0 / 0 | 1992 / 2804 |
| heap | 4 | 4 / 4 | 4 / 4 | 4 / 4 | 864 / 864 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| motion | 2 | 2 / 2 | 2 / 2 | 2 / 2 | 142 / 141 | 2 / 2 | 0 / 0 | 0 / 0 | 0 / 0 | 1 / 1 |
| odd | 4 | 4 / 4 | 3 / 3 | 4 / 4 | 1513 / 1637 | 16 / 24 | 8 / 9 | 0 / 0 | 0 / 0 | 8369 / 8843 |
| order | 4 | 2 / 0 | 1 / 0 | 3 / 3 | 626 / 670 | 8 / 11 | 0 / 3 | 0 / 0 | 0 / 0 | 1773 / 3078 |
| outside | 8 | 7 / 7 | 7 / 7 | 8 / 7 | 717 / 727 | 3 / 2 | 0 / 6 | 0 / 0 | 0 / 0 | 3125 / 3392 |
| pours | 2 | 2 / 2 | 2 / 2 | 2 / 2 | 1373 / 1427 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| pours2 | 2 | 2 / 2 | 0 / 0 | 2 / 2 | 2568 / 2858 | 2 / 20 | 0 / 10 | 0 / 0 | 0 / 0 | 11867 / 12246 |
| sink | 9 | 0 / 0 | 0 / 0 | 8 / 8 | 13777 / 13777 | 4 / 4 | 0 / 0 | 0 / 0 | 0 / 0 | 9287 / 9287 |
| slack | 1 | 0 / 0 | 0 / 0 | 1 / 1 | 2645 / 2650 | 0 / 9 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| sliver | 12 | 12 / 12 | 12 / 12 | 12 / 12 | 468 / 468 | 12 / 12 | 456 / 456 | 0 / 0 | 0 / 0 | 0 / 0 |
| trap | 1 | 1 / 1 | 1 / 1 | 1 / 1 | 8 / 8 | 0 / 0 | 7 / 7 | 0 / 0 | 0 / 0 | 0 / 0 |
| width | 17 | 1 / 0 | 0 / 0 | 17 / 17 | 29514 / 28019 | 9 / 1 | 113 / 205 | 0 / 0 | 0 / 0 | 0 / 0 |

"Longest first sleep to last wake" is the ticks from a scene's first sleep to its last wake by the walk: **0 in every scene of every arm**. No scene woke after its first sleep, and no boundary after a first sleep moved a live count. The rule in motion, before the first sleep, is in its own section below.

Neither setting of the size rule holds every gate, and this task chooses neither: the rule is the controller's.

**N5 and N2 (risk 6).** `passes_closed` is 0 in every scene of every set under M1 and under M2 (H2 holds in every set). Under M3 it is 25, all in `deep:Mercury` (above).

**The design's three choices (risk 19).** M3 is the arm like the spike's AX (R24 on, no size rule). Scene for scene against `settling_spikes/spike-4/logs/AX` (the table "M3 beside spike 4's AX" below):

- The sink set is AX's to the substep in all nine scenes: 78, 532, 1 230, 733, 821, 821, 267, 532, and the oil's first move at substep 61 with no arrival.
- Of the 66 scenes of the family and the outside, 16 are AX's in every column compared (rest tick, spread, unsorted amount, live count, least and largest particle, count under a 64th); nine of the eleven one-liquid fills are among them, and the other two fills differ in the spread alone or the spread and the least particle.
- The rest tick is the same in 24, later (or awake) in the arm in 23, earlier in 19; the largest moves are gen:2:6:13:2 (59 to 101), gen:2:6:13:4 (70 to 111), gen:2:6:8:4 (66 to 105), gen:2:6:11:4 (105 to 78), gen:1:6:13:4 (76 to 52).
- The summary counts agree with AX's: within a 64th of a cell 40 of 66 (AX 40); no unsorted amount in 65 (AX 65); the scene left is `lay:4:m` in both (37 280 q here, 5 108 q in AX; awake in both).

**No difference could be traced to one of the three choices** (the credit as a motion word, its mean at a merge, S3's order): the two switches of this task do not separate them, and the task allows no third. All 50 scenes that differ therefore go to the controller, as the plan says for a difference traced to none. What can be said: the scenes of one liquid, where no pair of two substances is ever valued, reproduce AX; the differences are in the scenes of two liquids.


### The other risks this task carries

**Risk 1 (K2, K3 and the count within a 64th, each arm).**

| | M1 | M2 | M3 |
| --- | --- | --- | --- |
| K2 pours, the larger spread | 56 402 q (n 33) | 56 402 q | 57 242 q |
| K2 family, the eleven fills, the largest spread | 10 589 q | 10 589 q | 10 589 q |
| K2 heap, the largest spread | 19 398 q (n 11) | 19 398 q | 19 398 q |
| K3 under a sixteenth of a cell (floor 64 of 66) | 64 (not: a8, lay:4:m) | 64 (not: a5, lay:4:m) | 64 (not: a8, lay:4:m) |
| within a 64th of a cell | 32 | 47 | 40 |

K2 and K3 hold in every arm, K3 at its floor exactly. No K shortfall of this record turns on the three places where the measures are stricter than the spikes' (short's slack, the spread's margin, gas left out of the surface): every counted gate that is lost is a scene awake or sorted late, which those margins do not enter, and the sandbox's vessel under M1 ends with no hole and no short cell.

**Risk 3 (`lay:4:m` and `a3:5`).** Both are in the table "`lay:4:m`, `a3:5`, `a1` and `a8` under the three arms" below. `a3:5` rests in every arm (asleep +58 under M1, +23 under M2, +107 under M3). `lay:4:m` rests under neither setting of R24 and is traced a substep at a time under both (`logs/traces/lay4m_m1_substeps.log`, `lay4m_m2_substeps.log`: ticks 200 to 207, 96 substeps each): no state repeats in the 96 substeps, so it is no short cycle; 50 to 60 particles move at a top speed of 8 000 to 18 000 q; the mercury is exactly the well and row 9 (eight cells), pockets of water stay in row 9 (46 813 q, 36 630 q and 26 748 q under M1) with lumps of mercury in row 8 (22 745 q and 168 063 q), and the stage takes moves, swaps, shares and exchanges with change in every substep while particles of mercury hop between rows 9 and 8.

**Risk 5 (the boundary wakes after the first sleep).** 0 in every scene of every arm.

**Risks 12, 15, 16, 10 and the owner's decision of 2026-12-13 (pairs at the pass cap), per set.** The tables "The stage's counts per set" below give, for each arm and set: the most valuations in a pair in a phase and its scene, the pair-phases at the pass cap and every scene that met it, the passes closed, the exchanges with change refused for want of a receiver, the waiting pair-phases, and the beads. Every scene's own figures (its ticks awake, its waiting count, its beads) are in the arms' tables at the end of this section. Under M1, the arm in force:

- A pair met the pass cap in `pour2:mw` (1 pair-phase), `pour2:wm` (4), `odd:three` (3), `lay:4:m` (3), `a5` (1), and in nine of the twelve scenes of the `sliver` set (1 295 pair-phases in all, 537 of them in `sliver:8:1`; the sliver is the stage run alone on a grain at an interface, ruling R185). No pass was closed by N5 anywhere.
- The most valuations in a pair in a phase: 6 060 (`pour2:wm`), 5 204 (`odd:three`), 2 196 (`a5`).
- Exchanges with change refused for want of a receiver: 47 314 over the family, 44 994 over the two pours, 15 161 in `odd` (13 528 in `odd:three`), 11 380 in the outside (11 169 in `lay:4:m`), 6 477 in the game set (5 428 in `game:poured`), 4 655 in `order`, 2 925 in the flips, 1 170 in the sink set (1 019 in the cell of mercury), and none in the sets of one liquid.
- Beads at the end: in 13 of the family's 58 scenes (the most 333 752 q, in `fill:12/16`), 445 737 q in `odd:three`, 80 676 q in `pour2:mw`, 153 177 q in `motion:wash`, 277 846 q in `order:fill:11/16`, 64 194 q in one of the flips.

**Risk 15, K8 and K9, and the watch of ruling R192.** K9 holds in every arm with the figures of the design: scene 1, 78 substeps of 78; mercury in water 532 of 532; in acid 733 of 733; in oil 1 230 of 1 221 (within 2 percent); sand, the eighth and the grain, 821 of 821; water rising in mercury 267 of 266; the cell of mercury 532 of 532, all of it; the oil in water makes its first move at substep 61 and has risen 39 rows whole at the end. The watch counts, for the sink's tracer or the watched particle of a two-liquid pour, the pair-phases its pair was valued in, those in which the pair was loud, and the moves it made by a paced and by an unpaced candidate (M1):

| scene | pair-phases | loud | moved, paced | moved, unpaced | beside it |
| --- | --- | --- | --- | --- | --- |
| pour2:mw | 4 826 | 1 153 | 2 | 125 | K8: sorted +59, asleep +72 (lost) |
| pour2:wm | 8 769 | 2 648 | 0 | 11 | K8: sorted +29, asleep +126 (lost) |
| sink:1 | 336 | 0 | 6 | 1 | K9: 78 of 78 |
| sink:mercury_in_water | 2 140 | 0 | 41 | 0 | 532 of 532 |
| sink:mercury_in_oil | 4 931 | 0 | 41 | 8 | 1 230 of 1 221 |
| sink:mercury_in_acid | 2 944 | 0 | 41 | 0 | 733 of 733 |
| sink:sand_in_water | 3 290 | 0 | 41 | 0 | 821 of 821 |
| sink:grain_in_water | 3 290 | 0 | 41 | 0 | 821 of 821 |
| sink:water_in_mercury | 1 089 | 0 | 41 | 0 | 267 of 266 |
| sink:oil_in_water | 9 539 | 0 | 39 | 0 | first move 61, risen 39 |
| sink:cell_of_mercury_in_water | 1 617 | 0 | 41 | 2 | 532 of 532 |

In the still pools of the sink set no pair of a tracer is ever loud and the tracer moves by the pace (the unpaced moves are 1, 8 and 2, in scene 1, the mercury in oil and the cell of mercury). In the pours the watched particle's pair is loud in a quarter to a third of its pair-phases and nearly every move it makes is unpaced. M2's and M3's counts are in their arms' tables.

**Risk 17.** H7's integers under both settings of R24 are in the R24 decision above.

**Risk 18 (`trap`, and K7).** `trap` holds in every arm: escaped 0, the gas conserved, no cell over, at rest at substep 2, H1 to H5 PASS. K7 is unchanged in every arm: the bubble is credited at tick 7 (no earlier than 7) and the first landing speed is 85 248 (above 64 210).

**The trap without C11 (rulings R196 and R201a).** The gas-alone clause was edited off in a scratch copy of the working tree (so that no arm's job could load the edited file) and `--set=trap` run on it: `logs/m1/trap_without_c11.diff` (the one line) and `logs/m1/trap_without_c11.mutant.txt`. The ruling expected the mutant to fail. **It does not**: H1 to H5 PASS, escaped 0, the gas conserved, at rest. What differs is the fullest cell: 1 572 864 q without C11 (the request's cell, a cell and a half of gas, untouched: no exchange is taken) against 1 048 576 q with it (one share taken). H4's "over" reads 0 in both, because a cell is over only above a cell and its largest particle, and the request's two particles are 786 432 q each. As built, the trap's check does not tell C11 from its absence. It is reported, not mended: no scene is re-laid and no gate is changed in this task.

### The size rule in motion (Task 10's review, risk 5)

Per set, from the live particles by cell before and after every boundary. Under M1:

| set | scenes | boundaries at which the live count fell (most, scene) | the largest fall of the live count [particles, tick] (scene) | the largest fall of one cell [fall, tick, cell, from, to] (scene) | boundaries after the first sleep that moved the live count | the tick after the largest mend [fullest cell q, top speed, cells over] | wakes after the first sleep |
| --- | --- | --- | --- | --- | --- | --- | --- |
| deep | 2 | 87 (49, deep:Water) | [54, 1] (deep:Water) | [9, 7, 160, 9, 0] (deep:Water) | 0 | [1499434, 61582, 24] | 0 |
| family | 58 | 1288 (57, a3:1) | [22, 41] (gen:1:11:13:4) | [15, 25, 155, 31, 16] (gen:1:6:13:4) | 0 | [1048576, 180196, 0] | 0 |
| flips | 4 | 96 (45, gen:2:6:11:4) | [16, 36] (gen:2:6:11:4) | [10, 13, 155, 26, 16] (gen:2:6:11:4) | 0 | [1048576, 43537, 0] | 0 |
| game | 6 | 78 (41, game:poured) | [11, 48] (game:poured) | [7, 48, 6577, 23, 16] (game:poured) | 0 | [1048576, 543832, 0] | 0 |
| heap | 4 | 0 (0, heap:Mercury) | [0, -1] (heap:Mercury) | [0, -1, -1, 0, 0] (heap:Mercury) | 0 | [] | 0 |
| motion | 2 | 11 (10, motion:wash) | [9, 14] (motion:wash) | [5, 9, 151, 21, 16] (motion:wash) | 0 | [1045843, 47085, 0] | 0 |
| odd | 1 | 66 (66, odd:three) | [9, 55] (odd:three) | [5, 130, 6499, 6, 1] (odd:three) | 0 | [1048576, 599572, 0] | 0 |
| order | 4 | 59 (27, order:a3:5) | [7, 29] (order:a1) | [6, 11, 168, 22, 16] (order:a1) | 0 | [1048576, 4363, 0] | 0 |
| outside | 8 | 83 (77, lay:4:m) | [3, 53] (lay:4:m) | [5, 11, 168, 21, 16] (a1w) | 0 | [1048576, 17394, 0] | 0 |
| pours | 2 | 51 (34, pour:Mercury) | [7, 51] (pour:Mercury) | [4, 51, 6665, 18, 14] (pour:Mercury) | 0 | [1048576, 596296, 0] | 0 |
| pours2 | 2 | 166 (92, pour2:wm) | [19, 165] (pour2:mw) | [5, 167, 6682, 12, 7] (pour2:mw) | 0 | [1050641, 593020, 0] | 0 |
| slack | 1 | 6 (6, slack) | [2, 10] (slack) | [1, 3, 140, 8, 7] (slack) | 0 | [1049553, 2029, 0] | 0 |
| width | 1 | 184 (184, width:vessel) | [14, 137] (width:vessel) | [4, 302, 3733, 5, 1] (width:vessel) | 0 | [1243912, 488054, 1] | 0 |

- **What the mend does to live counts.** The largest fall of one cell at one boundary is 15 particles, from 31 to 16 (`gen:1:6:13:4`, tick 25): the walk brings a cell above sixteen particles down to sixteen, and this is the common shape (26 to 16, 23 to 16, 22 to 16, 21 to 16 in other sets). The largest fall of a scene's live count at one boundary is 54 particles (`deep:Water`, tick 1) and, in the family, 22.
- **The wakes by the walk after the first sleep.** None, in any scene of any arm; no boundary after a first sleep changed a live count, so no sliver is re-made tick after tick once a pool sleeps.
- **Before the first sleep the walk does hold pools awake.** `width:vessel` under M1 has no velocity left from tick 291 (107 ticks after the pour's stop) and sleeps at tick 378: over those 87 ticks its live count falls from 19 825 to 19 770, a merge about every tick and a half, and it does not sleep until the falls end. The two-liquid pours show the like: `pour2:wm` under M1 has no velocity anywhere from tick 193 (+35) and sleeps at tick 284 (+126); in between its live count rises from 1 167 to 1 182 (to tick 236) and its spread is still falling (125 646 q at tick 250, 79 086 q at tick 283), so the pool is being moved by the stage's exchanges and the walk with no velocity in it. `pour2:mw` under M1 is the same shape: no velocity from tick 200 (+31), ten particles moving again at ticks 227 to 229, asleep at tick 241 (+72).
- **The fullest cell and the quiet gate on the tick after the largest mend**: the column "the tick after the largest mend" above; the fullest cell is a cell (1 048 576 q) or within 2 065 q of it in every set but `deep` (1 499 434 q, 24 cells over, in a column still falling at tick 1) and the vessel (1 243 912 q, one cell over, mid-pour at tick 137).
- **The sink's tracers against K9's 2 percent.** The sink set is twin-form and has no boundary of its own, so it was run again with a boundary every tick (`--boundary=on`; `logs/m1_boundary/` with the rule on, `logs/m3_boundary/` with it off). Every tracer's passage is the same to the substep with a boundary a tick as without, the rule on or off:

| scene | passage in substeps (first move; arrived; risen): M1, no boundary | M1 with a boundary a tick (size on) | M3 with a boundary a tick (size off) | live at the end: M1 / with boundary, size on / size off | boundaries at which the live count fell: size on / size off | watch, size on [pair-phases, loud, paced, unpaced] |
| --- | --- | --- | --- | --- | --- | --- |
| sink:1 | 13; 78; 6 | 13; 78; 6 | 13; 78; 6 | 336 / 336 / 336 | 0 / 0 | [336, 0, 6, 1] |
| sink:cell_of_mercury_in_water | 13; 532; 41 | 13; 532; 41 | 13; 532; 41 | 1680 / 1680 / 1680 | 0 / 0 | [1617, 0, 41, 2] |
| sink:grain_in_water | 21; 821; 41 | 21; 821; 41 | 21; 821; 41 | 1681 / 1681 / 1681 | 0 / 0 | [3290, 0, 41, 0] |
| sink:mercury_in_acid | 18; 733; 41 | 18; 733; 41 | 18; 733; 41 | 1680 / 1680 / 1680 | 0 / 0 | [2944, 0, 41, 0] |
| sink:mercury_in_oil | 30; 1230; 41 | 30; 1230; 41 | 30; 1230; 41 | 1680 / 1679 / 1680 | 1 / 0 | [4931, 0, 41, 8] |
| sink:mercury_in_water | 13; 532; 41 | 13; 532; 41 | 13; 532; 41 | 1680 / 1679 / 1680 | 1 / 0 | [2140, 0, 41, 0] |
| sink:oil_in_water | 61; never; 39 | 61; never; 39 | 61; never; 39 | 1680 / 1680 / 1680 | 0 / 0 | [9539, 0, 39, 0] |
| sink:sand_in_water | 21; 821; 41 | 21; 821; 41 | 21; 821; 41 | 1680 / 1680 / 1680 | 0 / 0 | [3290, 0, 41, 0] |
| sink:water_in_mercury | 7; 267; 41 | 7; 267; 41 | 7; 267; 41 | 1680 / 1680 / 1680 | 0 / 0 | [1089, 0, 41, 0] |

So the size rule in motion moves no passage time of K9: 0 percent in every scene. The walk merged one particle in each of two scenes (`sink:mercury_in_oil` and `sink:mercury_in_water`, 1 680 to 1 679) and none elsewhere.


### Lost gates

The arm in force by the decisions above is M1 (R24 stays; the size rule is on in the tree and is the design's law until the controller rules otherwise). On it two hard gates and one more hard gate of the controller's own scenes fail, and three counted gates are not met. By the plan's rule the task stops here: the working tree stays as it is, uncommitted; no floor is lowered, no law is changed, no scene is re-laid. Each gate, its scene and its trace:

| gate | scene | what it reads on M1 | under M2 | under M3 | trace |
| --- | --- | --- | --- | --- | --- |
| **H7** (hard) | `eruption:mercury` | 17 particles at `VEL_CAP_Q`, the fastest 655 360 | held: 0 at the cap, the fastest 0 | as M1 | `logs/m1/eruption.log` (the two rows and their integers) |
| **H8** (hard) | `game:poured` | not at rest at the judge's end (tick 90, 50 ticks after the pour's stop): 110 particles moving, 6 762 q unsorted; and the layering clause | not at rest: 198 moving, 6 325 q unsorted | not at rest: 124 moving, 564 q unsorted | `logs/traces/game_poured_m1_ticks.log` (240 ticks) |
| **H8** (hard) | `game:laid_scaled` | at rest, the layering clause unmet (water in row 69 under mercury in row 68) | met | met | `logs/traces/game_laid_scaled_m1_end.log` |
| **H4** (hard; a scene of ruling R195) | `odd:sealed` | at rest at tick 5 with 5 cells over | the same row, hash for hash | the same | `logs/traces/odd_sealed_m1.log` |
| **K1 outside** (floor 8 of 8) | `lay:4:m` | awake at tick 300 (290 ticks after its stop), 59 particles moving; sorted from tick 288 | awake, 52 moving, 2 037 q unsorted | awake, 67 moving, 37 280 q unsorted | `logs/traces/lay4m_m1_substeps.log`, `lay4m_m2_substeps.log` |
| **K1 slack** (asleep within 60 ticks) | `slack` | awake at tick 60, 8 particles moving | the same row | awake, 5 moving | `logs/traces/slack_m1_ticks.log` (100 ticks) |
| **K8** (sorted within 30 ticks of the stop, asleep within 100) | `pour2:mw` | sorted +59, asleep +72 | met: +26, +59 | met: +25, +63 | `logs/m1/pours2__pour2_mw.log` |
| **K8** | `pour2:wm` | sorted +29, asleep +126 | sorted +36, asleep +95 | met: +17, +57 | `logs/m1/pours2__pour2_wm.log` |

What the traces show:

- **`game:poured`** does not come to rest in 240 ticks, 200 after its pour stops. From tick 70 to tick 239 between 55 and 174 of its roughly 400 particles have a velocity at the end of every tick, the top speed is between 6 487 q and 43 398 q, a particle is at or above the quiet speed in 87 of the 170 ticks, all twelve substeps run in every tick, and the stage takes moves, swaps, shares and exchanges in every tick (tick 239: 25 and 9 moves, 2 swaps, 1 exchange, 297 shares, 14 shares across, 2 with change). It is the game-size form of what `lay:4:m` shows at unit size.
- **`lay:4:m`**: risk 3 above.
- **`odd:sealed`** (ruling R195's verdict: at rest, no cell over, the fullest and the least full cell within a particle, H3): the sealed box rests at tick 5 with its two top rows holding the whole excess, 1 174 788 q to 1 184 045 q a cell, and its two bottom rows at a cell (1 048 576 q to 1 049 534 q). The fullest and the least full cell differ by 135 469 q, more than a particle, and five cells stand above a cell and their largest particle. H3 holds (a fixed point). One liquid and no boundary, so neither switch reaches it. Whether the scene shows its risk or is to be re-laid is Task 15's by the ruling; here it is a hard gate read as built.
- **`slack`** (32 rows of water laid at rest in a 16-wide cauldron): by tick 9 all but 26 particles are still; from tick 20 to tick 99 between 7 and 12 particles keep a velocity of 1 052 q to 1 364 q, under the quiet speed, in rows 8 to 11 (the top of the column); every substep runs, the stage takes a few hundred shares in some ticks and nothing in 51 of the 100, and the solver never sleeps. The row is the same under M2 (one liquid).
- **The two-liquid pours**: the section on the size rule in motion above. Under M1 both pools have no velocity anywhere 31 and 35 ticks after their stops; `pour2:mw` is re-sorted once more at ticks 227 to 229 (ten particles move from a pool with no velocity) and sleeps at +72, and `pour2:wm` goes on being levelled with no velocity until it sleeps at +126.

Held on M1: H1, H2, H3 and H5 in every set; H4 in every set but `odd`; H6 (the order set's hashes agree); K1 family (58 of 58 at rest, 54 within 50 ticks of the stop, floor 53) and K1 pours (the mercury pour asleep 36 ticks after its stop and the water pour 47); K2 pours, family and heap; K3 (64 of 66, the floor); K4 (58 of 58 and 8 of 8); K5; K6 (the heaps asleep at ticks 5, 13, 17 and 32 and flat within a particle at 2, 4, 5 and 10, mercury to oil); K7; K9.

### Not gates, and to be ruled on with them

- **The interface row (design 10.1, scenario 2).** K4 reads every column sorted (no unsorted amount) in 58 of 58 and 8 of 8 under M1, and yet in 39 of the family's 47 two-liquid scenes no row is the interface as scenario 2 words it: beads of the denser liquid of a 64th of a cell or more stand one row above the full row while pockets of the lighter stay in that row, in other columns. Under M2 it is 16 of 47 and under M3 25 of 47 (the table below). The probe's gates do not read this clause. The unit suite does: the new scene test `scenario_2_water_poured_on_mercury` (`tests/unit/test_liquid_settle_scenes.gd`) asks for "an interface of one row", and on the wired tree at the switches' defaults it reads sorted from tick 33, asleep from tick 37 and **no interface row** (`step3_unit.log`), so pinning its figures would not make it pass. The probe's `a1`, the same scene, ends under M1 with every column sorted and no interface row, and under M2 with the interface at row 9.
- **The width boxes (ruling R194).** None of the sixteen boxes is asleep at its end (400 ticks at 16 and 33 wide, 800 at 64 and 90): half a row laid at the left of a box w wide is still being levelled, 122 to 815 particles moving at a top speed of 3 310 q to 6 653 q, and "flat within a particle" is first read between tick 347 and the last tick (never, in `width:16:Acid`). The vessel is in the table.
- **The deep column (ruling R193).** At tick 60 under M1 `deep:Water` has 5 317 of 5 657 particles moving, 4 cells over and 40 short; `deep:Mercury` has no velocity but is not asleep.

### The tables behind the decisions

**`lay:4:m`, `a3:5`, `a1` and `a8` under the three arms (risk 3)**

| scene | arm | stop | at rest | sorted from | moving at the end | unsorted q | spread q | beads q | live | under / above | waiting | most valuations | pair-phases at the cap | interface row |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| lay:4:m | M1 | 10 | awake at 300 | 288 | 59 | 0 | 96072 | 0 | 111 | 0 / 0 | 3109 | 944 | 3 | none |
| lay:4:m | M2 | 10 | awake at 300 | 298 | 52 | 2037 | 43974 | 0 | 105 | 5 / 0 | 2118 | 1057 | 3 | none |
| lay:4:m | M3 | 10 | awake at 300 | -1 | 67 | 37280 | 112862 | 0 | 130 | 0 / 0 | 3374 | 1144 | 2 | none |
| a3:5 | M1 | 13 | 71 | 64 | 0 | 0 | 12793 | 0 | 124 | 0 / 0 | 252 | 1104 | 0 | none |
| a3:5 | M2 | 13 | 36 | 27 | 0 | 0 | 13958 | 0 | 136 | 3 / 0 | 125 | 1680 | 0 | 9 |
| a3:5 | M3 | 13 | 120 | 111 | 0 | 0 | 3148 | 0 | 139 | 1 / 1 | 635 | 3919 | 0 | none |
| a1 | M1 | 13 | 37 | 33 | 0 | 0 | 13784 | 0 | 145 | 3 / 0 | 386 | 924 | 0 | none |
| a1 | M2 | 13 | 31 | 27 | 0 | 0 | 14619 | 0 | 153 | 7 / 0 | 255 | 837 | 0 | 9 |
| a1 | M3 | 13 | 56 | 48 | 0 | 0 | 14788 | 0 | 170 | 6 / 0 | 813 | 1018 | 0 | none |
| a8 | M1 | 41 | 55 | 51 | 0 | 0 | 75077 | 0 | 134 | 3 / 0 | 211 | 484 | 0 | none |
| a8 | M2 | 41 | 78 | 55 | 0 | 0 | 60537 | 0 | 151 | 5 / 0 | 247 | 1120 | 0 | 8 |
| a8 | M3 | 41 | 58 | 52 | 0 | 0 | 129334 | 0 | 136 | 5 / 7 | 160 | 327 | 0 | none |

**The two-liquid pours under the three arms (K8)**

| scene | arm | stop | sorted from (after the stop) | asleep (after the stop) | first tick with no velocity | live | under / above | beads q | spread q | interface row | pair-phases at the cap | most valuations | waiting | watch [pair-phases, loud, paced, unpaced] |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour2:mw | M1 | 169 | 228 (+59) | 241 (+72) | 200 (+31) | 1386 | 1 / 0 | 80676 | 62383 | none | 1 | 1763 | 4762 | [4826, 1153, 2, 125] |
| pour2:mw | M2 | 169 | 195 (+26) | 228 (+59) | 196 (+27) | 1373 | 3 / 0 | 0 | 50545 | none | 11 | 1794 | 4684 | [4574, 2444, 0, 23] |
| pour2:mw | M3 | 190 | 215 (+25) | 253 (+63) | 218 (+28) | 1508 | 16 / 2 | 73243 | 52715 | 68 | 11 | 3852 | 5783 | [3755, 503, 5, 115] |
| pour2:wm | M1 | 158 | 187 (+29) | 284 (+126) | 193 (+35) | 1182 | 1 / 0 | 0 | 79086 | none | 4 | 6060 | 7105 | [8769, 2648, 0, 11] |
| pour2:wm | M2 | 158 | 194 (+36) | 253 (+95) | 252 (+94) | 1130 | 2 / 0 | 0 | 44050 | none | 7 | 2425 | 6786 | [7296, 1609, 0, 21] |
| pour2:wm | M3 | 150 | 167 (+17) | 207 (+57) | 172 (+22) | 1350 | 4 / 8 | 0 | 48900 | none | 0 | 2477 | 6463 | [5465, 2693, 1, 45] |

**The width set (ruling R194: a risk probe, not a gate)**

The boxes are twin-form scenes of one liquid with no boundary, so neither switch reaches them: their rows are the same in the three arms (the hashes equal), and one row a box is given. The vessel is a tick-form pour and differs.

| scene | arm | ticks run | asleep at | flat within a particle from | moving at the end | top speed q | spread q | holes | short | over | live | above SIZE_MAX_Q | seconds |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:16:Acid | M1, M2, M3 | 400 | not asleep at its end | never | 142 | 6548 | 162009 | 0 | 0 | 0 | 192 | 0 | 119 |
| width:16:Mercury | M1, M2, M3 | 400 | not asleep at its end | 382 | 124 | 3967 | 34565 | 0 | 0 | 0 | 192 | 9 | 98 |
| width:16:Oil | M1, M2, M3 | 400 | not asleep at its end | 400 | 122 | 6653 | 113410 | 0 | 0 | 0 | 192 | 0 | 117 |
| width:16:Water | M1, M2, M3 | 400 | not asleep at its end | 349 | 138 | 4519 | 87243 | 0 | 0 | 0 | 192 | 0 | 134 |
| width:33:Acid | M1, M2, M3 | 400 | not asleep at its end | 400 | 299 | 6315 | 143990 | 0 | 0 | 0 | 396 | 0 | 266 |
| width:33:Mercury | M1, M2, M3 | 400 | not asleep at its end | 394 | 274 | 3310 | 148981 | 0 | 0 | 0 | 396 | 19 | 224 |
| width:33:Oil | M1, M2, M3 | 400 | not asleep at its end | 399 | 310 | 5062 | 91187 | 0 | 0 | 0 | 396 | 0 | 265 |
| width:33:Water | M1, M2, M3 | 400 | not asleep at its end | 347 | 294 | 6556 | 66272 | 0 | 0 | 0 | 396 | 1 | 271 |
| width:64:Acid | M1, M2, M3 | 800 | not asleep at its end | 800 | 569 | 6610 | 119147 | 0 | 0 | 0 | 768 | 0 | 1095 |
| width:64:Mercury | M1, M2, M3 | 800 | not asleep at its end | 686 | 504 | 5089 | 110317 | 0 | 0 | 0 | 768 | 29 | 899 |
| width:64:Oil | M1, M2, M3 | 800 | not asleep at its end | 800 | 569 | 6518 | 146088 | 0 | 0 | 0 | 768 | 0 | 1101 |
| width:64:Water | M1, M2, M3 | 800 | not asleep at its end | 643 | 585 | 5320 | 103416 | 0 | 0 | 0 | 768 | 3 | 980 |
| width:90:Acid | M1, M2, M3 | 800 | not asleep at its end | 799 | 779 | 5878 | 121723 | 0 | 0 | 0 | 1080 | 2 | 1268 |
| width:90:Mercury | M1, M2, M3 | 800 | not asleep at its end | 792 | 747 | 6062 | 149606 | 0 | 0 | 0 | 1080 | 39 | 1212 |
| width:90:Oil | M1, M2, M3 | 800 | not asleep at its end | 800 | 812 | 6454 | 173513 | 0 | 0 | 0 | 1080 | 0 | 1266 |
| width:90:Water | M1, M2, M3 | 800 | not asleep at its end | 790 | 815 | 6162 | 96319 | 0 | 0 | 0 | 1080 | 11 | 1288 |
| width:vessel | M1 | 399 | 378 | never | 0 | 0 | 131414 | 0 | 0 | 0 | 19770 | 0 | 10691 |
| width:vessel | M2 | 484 | not asleep at its end | never | 1 | 837 | 112359 | 0 | 0 | 0 | 19612 | 0 | 12241 |
| width:vessel | M3 | 484 | not asleep at its end | never | 17814 | 655360 | 5153937 | 5 | 173 | 28 | 18275 | 92 | 15566 |

**The interface row at the end (design 10.1, scenario 2: "there is a row r such that no cell above it holds a 64th of a cell or more of the denser liquid and no cell below it a 64th or more of the lighter"), scenes of two liquids or more**

| set | arm | a row | no such row |
| --- | --- | --- | --- |
| family | M1 | 8 | 39 |
| family | M2 | 31 | 16 |
| family | M3 | 22 | 25 |
| outside | M1 | 5 | 2 (lay:4:m, t3:1) |
| outside | M2 | 6 | 1 (lay:4:m) |
| outside | M3 | 5 | 2 (lay:4:m, t3:1) |
| flips | M1 | 0 | 3 (gen:2:6:8:2, gen:2:6:11:2, gen:2:6:11:4) |
| flips | M2 | 1 | 2 (gen:2:6:11:2, gen:2:6:11:4) |
| flips | M3 | 0 | 3 (gen:2:6:8:2, gen:2:6:11:2, gen:2:6:11:4) |
| order | M1 | 0 | 3 (order:a1, order:gen:2:6:13:2, order:a3:5) |
| order | M2 | 3 | 0 |
| order | M3 | 0 | 3 (order:a1, order:gen:2:6:13:2, order:a3:5) |
| game | M1 | 1 | 2 (game:laid_scaled, game:poured) |
| game | M2 | 2 | 1 (game:poured) |
| game | M3 | 2 | 1 (game:poured) |
| pours2 | M1 | 0 | 2 (pour2:mw, pour2:wm) |
| pours2 | M2 | 0 | 2 (pour2:mw, pour2:wm) |
| pours2 | M3 | 1 | 1 (pour2:wm) |
| odd | M1 | 1 | 1 (odd:three) |
| odd | M2 | 2 | 0 |
| odd | M3 | 1 | 1 (odd:three) |

**The stage's counts per set, M1**

| set | scenes | at rest | wakes after the first sleep | most valuations in a pair in a phase (scene) | pair-phases at the pass cap (scenes) | passes closed | changes refused for want of a receiver | waiting pair-phases, all (most, scene) | beads: scenes, most q (scene) | live | under SIZE_MIN_Q | above SIZE_MAX_Q |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| deep | 2 | 0 | 0 | 1281 (deep:Mercury) | 0 (none) | 0 | 0 | 0 (0, deep:Water) | 0, 0 (-) | 11490 | 4 | 0 |
| family | 58 | 58 | 0 | 2196 (a5) | 1 (a5 1) | 0 | 47314 | 33727 (2186, gen:2:11:11:4) | 13, 333752 (fill:12/16) | 10130 | 172 | 0 |
| flips | 4 | 4 | 0 | 1610 (gen:2:6:11:4) | 0 (none) | 0 | 2925 | 4546 (1907, gen:2:6:11:4) | 1, 64194 (gen:2:6:11:4) | 775 | 5 | 0 |
| game | 6 | 0 | 0 | 937 (game:poured) | 0 (none) | 0 | 6477 | 1992 (1878, game:poured) | 0, 0 (-) | 1495 | 15 | 0 |
| heap | 4 | 4 | 0 | 33 (heap:Mercury) | 0 (none) | 0 | 0 | 0 (0, heap:Mercury) | 0, 0 (-) | 864 | 0 | 0 |
| motion | 2 | 2 | 0 | 112 (motion:wash) | 0 (none) | 0 | 0 | 1 (1, motion:wash) | 1, 153177 (motion:wash) | 142 | 2 | 0 |
| odd | 4 | 4 | 0 | 5204 (odd:three) | 3 (odd:three 3) | 0 | 15161 | 8369 (5452, odd:three) | 1, 445737 (odd:three) | 1513 | 16 | 8 |
| order | 4 | 2 | 0 | 1798 (order:gen:2:6:13:2) | 0 (none) | 0 | 4655 | 1773 (1135, order:gen:2:6:13:2) | 1, 277846 (order:fill:11/16) | 626 | 8 | 0 |
| outside | 8 | 7 | 0 | 944 (lay:4:m) | 3 (lay:4:m 3) | 0 | 11380 | 3125 (3109, lay:4:m) | 0, 0 (-) | 717 | 3 | 0 |
| pours | 2 | 2 | 0 | 197 (pour:Mercury) | 0 (none) | 0 | 0 | 0 (0, pour:Mercury) | 0, 0 (-) | 1373 | 0 | 0 |
| pours2 | 2 | 2 | 0 | 6060 (pour2:wm) | 5 (pour2:mw 1, pour2:wm 4) | 0 | 44994 | 11867 (7105, pour2:wm) | 1, 80676 (pour2:mw) | 2568 | 2 | 0 |
| sink | 9 | 0 | 0 | 197 (sink:cell_of_mercury_in_water) | 0 (none) | 0 | 1170 | 9287 (2554, sink:cell_of_mercury_in_water) | 0, 0 (-) | 13777 | 4 | 0 |
| slack | 1 | 0 | 0 | 97 (slack) | 0 (none) | 0 | 0 | 0 (0, slack) | 0, 0 (-) | 2645 | 0 | 0 |
| sliver | 12 | 12 | 0 | 673 (sliver:8:1) | 1295 (sliver:8:1 537, sliver:8:7 16, sliver:8:50 1, sliver:16:1 433, sliver:16:7 153, sliver:16:50 1, sliver:33:1 112, sliver:33:7 41, sliver:33:50 1) | 0 | 0 | 0 (0, sliver:8:1) | 0, 0 (-) | 468 | 12 | 456 |
| trap | 1 | 1 | 0 | 6 (trap) | 0 (none) | 0 | 0 | 0 (0, trap) | 0, 0 (-) | 8 | 0 | 7 |
| width | 17 | 1 | 0 | 581 (width:vessel) | 0 (none) | 0 | 0 | 0 (0, width:16:Acid) | 0, 0 (-) | 29514 | 9 | 113 |

passes closed by N5, every set: 0

| scene | watch: pair-phases, loud, paced, unpaced | first move | arrived (substeps) | whole | K8/K9 reading |
| --- | --- | --- | --- | --- | --- |
| pour2:mw | [4826, 1153, 2, 125] | - | - | - | sorted +59, asleep +72 |
| pour2:wm | [8769, 2648, 0, 11] | - | - | - | sorted +29, asleep +126 |
| sink:1 | [336, 0, 6, 1] | 13 | 78 | True | arrived 78, risen 6 |
| sink:cell_of_mercury_in_water | [1617, 0, 41, 2] | 13 | 532 | True | arrived 532, risen 41 |
| sink:grain_in_water | [3290, 0, 41, 0] | 21 | 821 | True | arrived 821, risen 41 |
| sink:mercury_in_acid | [2944, 0, 41, 0] | 18 | 733 | True | arrived 733, risen 41 |
| sink:mercury_in_oil | [4931, 0, 41, 8] | 30 | 1230 | True | arrived 1230, risen 41 |
| sink:mercury_in_water | [2140, 0, 41, 0] | 13 | 532 | True | arrived 532, risen 41 |
| sink:oil_in_water | [9539, 0, 39, 0] | 61 | -1 | True | arrived -1, risen 39 |
| sink:sand_in_water | [3290, 0, 41, 0] | 21 | 821 | True | arrived 821, risen 41 |
| sink:water_in_mercury | [1089, 0, 41, 0] | 7 | 267 | True | arrived 267, risen 41 |

**The stage's counts per set, M2**

| set | scenes | at rest | wakes after the first sleep | most valuations in a pair in a phase (scene) | pair-phases at the pass cap (scenes) | passes closed | changes refused for want of a receiver | waiting pair-phases, all (most, scene) | beads: scenes, most q (scene) | live | under SIZE_MIN_Q | above SIZE_MAX_Q |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| deep | 2 | 0 | 0 | 1281 (deep:Mercury) | 0 (none) | 0 | 0 | 0 (0, deep:Water) | 1, 107834 (deep:Water) | 11501 | 4 | 0 |
| family | 58 | 58 | 0 | 3514 (gen:2:6:11:2) | 4 (gen:1:11:13:2 1, gen:2:3:8:2 1, gen:2:6:13:2 1, gen:2:11:8:4 1) | 0 | 45230 | 37485 (3264, gen:2:11:8:4) | 18, 333752 (fill:12/16) | 9904 | 245 | 0 |
| flips | 4 | 4 | 0 | 3514 (gen:2:6:11:2) | 0 (none) | 0 | 2344 | 3626 (1501, gen:2:6:11:4) | 1, 46650 (gen:2:6:11:4) | 797 | 12 | 0 |
| game | 6 | 0 | 0 | 844 (game:poured) | 0 (none) | 0 | 4991 | 2390 (2287, game:poured) | 0, 0 (-) | 1471 | 10 | 0 |
| heap | 4 | 4 | 0 | 33 (heap:Mercury) | 0 (none) | 0 | 0 | 0 (0, heap:Mercury) | 0, 0 (-) | 864 | 0 | 0 |
| motion | 2 | 2 | 0 | 112 (motion:wash) | 0 (none) | 0 | 0 | 1 (1, motion:wash) | 1, 153177 (motion:wash) | 142 | 2 | 0 |
| odd | 4 | 4 | 0 | 4566 (odd:three) | 0 (none) | 0 | 13074 | 8461 (5843, odd:three) | 1, 426901 (odd:three) | 1540 | 18 | 13 |
| order | 4 | 2 | 0 | 1680 (order:a3:5) | 1 (order:gen:2:6:13:2 1) | 0 | 1817 | 1452 (1072, order:gen:2:6:13:2) | 1, 277846 (order:fill:11/16) | 605 | 16 | 0 |
| outside | 8 | 7 | 0 | 1057 (lay:4:m) | 3 (lay:4:m 3) | 0 | 10635 | 2127 (2118, lay:4:m) | 0, 0 (-) | 713 | 9 | 0 |
| pours | 2 | 2 | 0 | 197 (pour:Mercury) | 0 (none) | 0 | 0 | 0 (0, pour:Mercury) | 0, 0 (-) | 1373 | 0 | 0 |
| pours2 | 2 | 2 | 0 | 2425 (pour2:wm) | 18 (pour2:mw 11, pour2:wm 7) | 0 | 36794 | 11470 (6786, pour2:wm) | 0, 0 (-) | 2503 | 5 | 0 |
| sink | 9 | 0 | 0 | 197 (sink:cell_of_mercury_in_water) | 0 (none) | 0 | 1170 | 9287 (2554, sink:cell_of_mercury_in_water) | 0, 0 (-) | 13777 | 4 | 0 |
| slack | 1 | 0 | 0 | 97 (slack) | 0 (none) | 0 | 0 | 0 (0, slack) | 0, 0 (-) | 2645 | 0 | 0 |
| sliver | 12 | 12 | 0 | 673 (sliver:8:1) | 1295 (sliver:8:1 537, sliver:8:7 16, sliver:8:50 1, sliver:16:1 433, sliver:16:7 153, sliver:16:50 1, sliver:33:1 112, sliver:33:7 41, sliver:33:50 1) | 0 | 0 | 0 (0, sliver:8:1) | 0, 0 (-) | 468 | 12 | 456 |
| trap | 1 | 1 | 0 | 6 (trap) | 0 (none) | 0 | 0 | 0 (0, trap) | 0, 0 (-) | 8 | 0 | 7 |
| width | 17 | 0 | 0 | 209 (width:vessel) | 0 (none) | 0 | 0 | 0 (0, width:16:Acid) | 0, 0 (-) | 29356 | 1 | 113 |

passes closed by N5, every set: 0

| scene | watch: pair-phases, loud, paced, unpaced | first move | arrived (substeps) | whole | K8/K9 reading |
| --- | --- | --- | --- | --- | --- |
| pour2:mw | [4574, 2444, 0, 23] | - | - | - | sorted +26, asleep +59 |
| pour2:wm | [7296, 1609, 0, 21] | - | - | - | sorted +36, asleep +95 |
| sink:1 | [339, 0, 6, 1] | 13 | 78 | True | arrived 78, risen 6 |
| sink:cell_of_mercury_in_water | [1615, 0, 41, 2] | 13 | 532 | True | arrived 532, risen 41 |
| sink:grain_in_water | [3290, 0, 41, 0] | 21 | 821 | True | arrived 821, risen 41 |
| sink:mercury_in_acid | [2950, 0, 41, 0] | 18 | 733 | True | arrived 733, risen 41 |
| sink:mercury_in_oil | [4934, 0, 41, 8] | 30 | 1230 | True | arrived 1230, risen 41 |
| sink:mercury_in_water | [2146, 0, 41, 0] | 13 | 532 | True | arrived 532, risen 41 |
| sink:oil_in_water | [9539, 0, 39, 0] | 61 | -1 | True | arrived -1, risen 39 |
| sink:sand_in_water | [3290, 0, 41, 0] | 21 | 821 | True | arrived 821, risen 41 |
| sink:water_in_mercury | [1097, 0, 41, 0] | 7 | 267 | True | arrived 267, risen 41 |

**The stage's counts per set, M3**

| set | scenes | at rest | wakes after the first sleep | most valuations in a pair in a phase (scene) | pair-phases at the pass cap (scenes) | passes closed | changes refused for want of a receiver | waiting pair-phases, all (most, scene) | beads: scenes, most q (scene) | live | under SIZE_MIN_Q | above SIZE_MAX_Q |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| deep | 2 | 0 | 0 | 1705 (deep:Mercury) | 1 (deep:Mercury 1) | 25 | 0 | 0 (0, deep:Water) | 0, 0 (-) | 11776 | 110 | 57 |
| family | 58 | 58 | 0 | 5492 (a3:0) | 6 (a3:0 1, gen:1:3:8:4 1, gen:2:11:8:4 1, gen:2:11:11:2 2, gen:2:11:13:2 1) | 0 | 94655 | 52747 (4071, gen:2:6:8:4) | 17, 333752 (fill:12/16) | 10997 | 708 | 164 |
| flips | 4 | 4 | 0 | 2988 (gen:2:6:11:4) | 0 (none) | 0 | 10722 | 8370 (3226, gen:2:6:11:2) | 1, 55677 (gen:2:6:11:4) | 827 | 22 | 14 |
| game | 6 | 0 | 0 | 1409 (game:poured) | 0 (none) | 0 | 9740 | 2804 (2639, game:poured) | 0, 0 (-) | 1578 | 27 | 6 |
| heap | 4 | 4 | 0 | 33 (heap:Mercury) | 0 (none) | 0 | 0 | 0 (0, heap:Mercury) | 0, 0 (-) | 864 | 0 | 0 |
| motion | 2 | 2 | 0 | 159 (motion:wash) | 0 (none) | 0 | 0 | 1 (1, motion:wash) | 1, 49559 (motion:wash) | 141 | 2 | 0 |
| odd | 4 | 4 | 0 | 4785 (odd:three) | 4 (odd:three 4) | 0 | 85211 | 8843 (5926, odd:three) | 1, 14847 (odd:three) | 1637 | 24 | 9 |
| order | 4 | 0 | 0 | 3919 (order:a3:5) | 0 (none) | 0 | 13816 | 3078 (1630, order:gen:2:6:13:2) | 1, 277846 (order:fill:11/16) | 670 | 11 | 3 |
| outside | 8 | 7 | 0 | 1144 (lay:4:m) | 2 (lay:4:m 2) | 0 | 20075 | 3392 (3374, lay:4:m) | 0, 0 (-) | 727 | 2 | 6 |
| pours | 2 | 2 | 0 | 177 (pour:Water) | 0 (none) | 0 | 0 | 0 (0, pour:Mercury) | 0, 0 (-) | 1427 | 0 | 0 |
| pours2 | 2 | 2 | 0 | 3852 (pour2:mw) | 11 (pour2:mw 11) | 0 | 42071 | 12246 (6463, pour2:wm) | 1, 73243 (pour2:mw) | 2858 | 20 | 10 |
| sink | 9 | 0 | 0 | 197 (sink:cell_of_mercury_in_water) | 0 (none) | 0 | 1170 | 9287 (2554, sink:cell_of_mercury_in_water) | 0, 0 (-) | 13777 | 4 | 0 |
| slack | 1 | 0 | 0 | 97 (slack) | 0 (none) | 0 | 0 | 0 (0, slack) | 0, 0 (-) | 2650 | 9 | 0 |
| sliver | 12 | 12 | 0 | 673 (sliver:8:1) | 1295 (sliver:8:1 537, sliver:8:7 16, sliver:8:50 1, sliver:16:1 433, sliver:16:7 153, sliver:16:50 1, sliver:33:1 112, sliver:33:7 41, sliver:33:50 1) | 0 | 0 | 0 (0, sliver:8:1) | 0, 0 (-) | 468 | 12 | 456 |
| trap | 1 | 1 | 0 | 6 (trap) | 0 (none) | 0 | 0 | 0 (0, trap) | 0, 0 (-) | 8 | 0 | 7 |
| width | 17 | 0 | 0 | 1346 (width:vessel) | 0 (none) | 0 | 0 | 0 (0, width:16:Acid) | 0, 0 (-) | 28019 | 1 | 205 |

passes closed by N5, every set: 25

| scene | watch: pair-phases, loud, paced, unpaced | first move | arrived (substeps) | whole | K8/K9 reading |
| --- | --- | --- | --- | --- | --- |
| pour2:mw | [3755, 503, 5, 115] | - | - | - | sorted +25, asleep +63 |
| pour2:wm | [5465, 2693, 1, 45] | - | - | - | sorted +17, asleep +57 |
| sink:1 | [336, 0, 6, 1] | 13 | 78 | True | arrived 78, risen 6 |
| sink:cell_of_mercury_in_water | [1617, 0, 41, 2] | 13 | 532 | True | arrived 532, risen 41 |
| sink:grain_in_water | [3290, 0, 41, 0] | 21 | 821 | True | arrived 821, risen 41 |
| sink:mercury_in_acid | [2944, 0, 41, 0] | 18 | 733 | True | arrived 733, risen 41 |
| sink:mercury_in_oil | [4931, 0, 41, 8] | 30 | 1230 | True | arrived 1230, risen 41 |
| sink:mercury_in_water | [2140, 0, 41, 0] | 13 | 532 | True | arrived 532, risen 41 |
| sink:oil_in_water | [9539, 0, 39, 0] | 61 | -1 | True | arrived -1, risen 39 |
| sink:sand_in_water | [3290, 0, 41, 0] | 21 | 821 | True | arrived 821, risen 41 |
| sink:water_in_mercury | [1089, 0, 41, 0] | 7 | 267 | True | arrived 267, risen 41 |

**The size rule in motion per set, M2**

| set | scenes | boundaries at which the live count fell (most, scene) | the largest fall of the live count [particles, tick] (scene) | the largest fall of one cell [fall, tick, cell, from, to] (scene) | boundaries after the first sleep that moved the live count | the tick after the largest mend [fullest cell q, top speed, cells over] | wakes after the first sleep |
| --- | --- | --- | --- | --- | --- | --- | --- |
| deep | 2 | 85 (47, deep:Water) | [54, 1] (deep:Water) | [10, 23, 192, 10, 0] (deep:Water) | 0 | [1499434, 61582, 24] | 0 |
| family | 58 | 1289 (69, gen:2:11:8:4) | [23, 53] (gen:2:11:11:4) | [16, 44, 168, 32, 16] (gen:1:11:11:4) | 0 | [1048576, 56053, 0] | 0 |
| flips | 4 | 71 (29, gen:2:6:11:4) | [17, 45] (gen:2:6:11:4) | [9, 13, 155, 25, 16] (gen:2:6:11:4) | 0 | [1048576, 17536, 0] | 0 |
| game | 6 | 73 (37, game:poured) | [12, 55] (game:poured) | [6, 16, 6768, 22, 16] (game:fill) | 0 | [1048576, 147207, 0] | 0 |
| heap | 4 | 0 (0, heap:Mercury) | [0, -1] (heap:Mercury) | [0, -1, -1, 0, 0] (heap:Mercury) | 0 | [] | 0 |
| motion | 2 | 11 (10, motion:wash) | [9, 14] (motion:wash) | [5, 9, 151, 21, 16] (motion:wash) | 0 | [1045843, 47146, 0] | 0 |
| odd | 1 | 47 (47, odd:three) | [11, 73] (odd:three) | [3, 64, 6661, 13, 10] (odd:three) | 0 | [1360860, 29771, 1] | 0 |
| order | 4 | 52 (24, order:gen:2:6:13:2) | [9, 30] (order:gen:2:6:13:2) | [6, 12, 168, 22, 16] (order:a1) | 0 | [1048576, 30831, 0] | 0 |
| outside | 8 | 84 (79, lay:4:m) | [3, 152] (lay:4:m) | [5, 11, 168, 21, 16] (a1w) | 0 | [1048576, 11406, 0] | 0 |
| pours | 2 | 51 (34, pour:Mercury) | [7, 51] (pour:Mercury) | [4, 51, 6665, 18, 14] (pour:Mercury) | 0 | [1048576, 596296, 0] | 0 |
| pours2 | 2 | 180 (108, pour2:wm) | [19, 169] (pour2:wm) | [7, 165, 6664, 15, 8] (pour2:mw) | 0 | [1048576, 83458, 0] | 0 |
| slack | 1 | 6 (6, slack) | [2, 10] (slack) | [1, 3, 140, 8, 7] (slack) | 0 | [1049553, 2029, 0] | 0 |
| width | 1 | 151 (151, width:vessel) | [11, 153] (width:vessel) | [3, 95, 3889, 19, 16] (width:vessel) | 0 | [1123531, 383308, 0] | 0 |

**The size rule in motion per set, M3**

| set | scenes | boundaries at which the live count fell (most, scene) | the largest fall of the live count [particles, tick] (scene) | the largest fall of one cell [fall, tick, cell, from, to] (scene) | boundaries after the first sleep that moved the live count | the tick after the largest mend [fullest cell q, top speed, cells over] | wakes after the first sleep |
| --- | --- | --- | --- | --- | --- | --- | --- |
| deep | 2 | 78 (47, deep:Water) | [54, 1] (deep:Water) | [10, 24, 176, 10, 0] (deep:Mercury) | 0 | [1499434, 61582, 24] | 0 |
| family | 58 | 1112 (61, gen:1:11:11:4) | [22, 51] (gen:2:11:8:4) | [18, 29, 153, 34, 16] (gen:1:6:11:4) | 0 | [1048576, 72967, 0] | 0 |
| flips | 4 | 82 (34, gen:2:6:11:4) | [12, 24] (gen:2:6:11:4) | [8, 10, 155, 24, 16] (gen:2:6:11:4) | 0 | [1048576, 180196, 0] | 0 |
| game | 6 | 49 (27, game:fill) | [9, 50] (game:poured) | [7, 28, 6768, 23, 16] (game:poured) | 0 | [1048576, 534004, 0] | 0 |
| heap | 4 | 0 (0, heap:Mercury) | [0, -1] (heap:Mercury) | [0, -1, -1, 0, 0] (heap:Mercury) | 0 | [] | 0 |
| motion | 2 | 11 (10, motion:wash) | [9, 12] (motion:wash) | [6, 12, 151, 22, 16] (motion:wash) | 0 | [1048576, 196576, 0] | 0 |
| odd | 1 | 31 (31, odd:three) | [6, 59] (odd:three) | [5, 61, 6682, 21, 16] (odd:three) | 0 | [1048576, 596296, 0] | 0 |
| order | 4 | 43 (16, order:gen:2:6:13:2) | [4, 99] (order:a3:5) | [6, 11, 168, 22, 16] (order:a1) | 0 | [1048576, 55578, 0] | 0 |
| outside | 8 | 5 (5, a1w) | [2, 16] (a1w) | [5, 11, 168, 21, 16] (a1w) | 0 | [1045010, 103748, 0] | 0 |
| pours | 2 | 36 (23, pour:Mercury) | [9, 68] (pour:Mercury) | [5, 68, 6578, 21, 16] (pour:Mercury) | 0 | [1048576, 34567, 0] | 0 |
| pours2 | 2 | 123 (62, pour2:wm) | [11, 105] (pour2:mw) | [6, 190, 6678, 22, 16] (pour2:mw) | 0 | [1141022, 593020, 0] | 0 |
| slack | 1 | 0 (0, slack) | [0, -1] (slack) | [0, -1, -1, 0, 0] (slack) | 0 | [] | 0 |
| width | 1 | 307 (307, width:vessel) | [45, 454] (width:vessel) | [6, 299, 3803, 22, 16] (width:vessel) | 0 | [1421367, 464440, 25] | 0 |

**M1 beside M2 (A is M1, R24 on; B is M2, R24 off), per set**

scenes in both: 138; with one state hash: 53

| set | scenes | at rest A / B | within 50 A / B | strictly sorted A / B | live A / B | under SIZE_MIN_Q A / B | above SIZE_MAX_Q A / B | wakes after the first sleep A / B | longest first sleep to last wake A / B | waiting A / B |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| deep | 2 | 0 / 0 | 0 / 0 | 2 / 2 | 11490 / 11501 | 4 / 4 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| eruption | 2 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| family | 58 | 58 / 58 | 54 / 41 | 58 / 58 | 10130 / 9904 | 172 / 245 | 0 / 0 | 0 / 0 | 0 / 0 | 33727 / 37485 |
| flips | 4 | 4 / 4 | 3 / 3 | 4 / 4 | 775 / 797 | 5 / 12 | 0 / 0 | 0 / 0 | 0 / 0 | 4546 / 3626 |
| game | 6 | 0 / 0 | 0 / 0 | 5 / 5 | 1495 / 1471 | 15 / 10 | 0 / 0 | 0 / 0 | 0 / 0 | 1992 / 2390 |
| heap | 4 | 4 / 4 | 4 / 4 | 4 / 4 | 864 / 864 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| motion | 2 | 2 / 2 | 2 / 2 | 2 / 2 | 142 / 142 | 2 / 2 | 0 / 0 | 0 / 0 | 0 / 0 | 1 / 1 |
| odd | 4 | 4 / 4 | 3 / 3 | 4 / 4 | 1513 / 1540 | 16 / 18 | 8 / 13 | 0 / 0 | 0 / 0 | 8369 / 8461 |
| order | 4 | 2 / 2 | 1 / 2 | 3 / 4 | 626 / 605 | 8 / 16 | 0 / 0 | 0 / 0 | 0 / 0 | 1773 / 1452 |
| outside | 8 | 7 / 7 | 7 / 7 | 8 / 7 | 717 / 713 | 3 / 9 | 0 / 0 | 0 / 0 | 0 / 0 | 3125 / 2127 |
| pours | 2 | 2 / 2 | 2 / 2 | 2 / 2 | 1373 / 1373 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| pours2 | 2 | 2 / 2 | 0 / 0 | 2 / 2 | 2568 / 2503 | 2 / 5 | 0 / 0 | 0 / 0 | 0 / 0 | 11867 / 11470 |
| sink | 9 | 0 / 0 | 0 / 0 | 8 / 8 | 13777 / 13777 | 4 / 4 | 0 / 0 | 0 / 0 | 0 / 0 | 9287 / 9287 |
| slack | 1 | 0 / 0 | 0 / 0 | 1 / 1 | 2645 / 2645 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| sliver | 12 | 12 / 12 | 12 / 12 | 12 / 12 | 468 / 468 | 12 / 12 | 456 / 456 | 0 / 0 | 0 / 0 | 0 / 0 |
| trap | 1 | 1 / 1 | 1 / 1 | 1 / 1 | 8 / 8 | 0 / 0 | 7 / 7 | 0 / 0 | 0 / 0 | 0 / 0 |
| width | 17 | 1 / 0 | 0 / 0 | 17 / 17 | 29514 / 29356 | 9 / 1 | 113 / 113 | 0 / 0 | 0 / 0 | 0 / 0 |

**M3 beside spike 4's AX (risk 19), the family and the outside**

66 scenes in the spike's AX digests, 66 in the arm's family and outside
| scene | at rest AX / arm | spread q AX / arm | unsorted q AX / arm | live AX / arm | least q AX / arm | largest q AX / arm | under a 64th AX / arm | sorted from (arm) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fill:6/16 | 29 / 29 | 684 / 684 | 0 / 0 | 83 / 83 | 32768 / 32768 | 131072 / 131072 | 0 / 0 | 0 |
| fill:10/16 | 28 / 28 | 7371 / 8427 | 0 / 0 | 115 / 115 | 39487 / 33958 | 111441 / 111441 | 0 / 0 | 0 |
| fill:14/16 | 29 / 29 | 7207 / 7207 | 0 / 0 | 120 / 120 | 36292 / 36292 | 86445 / 86445 | 0 / 0 | 0 |
| a3:0 | 47 / 40 | 11667 / 17702 | 0 / 0 | 156 / 158 | 614 / 849 | 262144 / 262144 | 9 / 4 | 29 |
| a3:4 | 54 / 49 | 13967 / 19776 | 0 / 0 | 246 / 253 | 782 / 1411 | 272623 / 458747 | 32 / 31 | 39 |
| a8 | 57 / 58 | 75225 / 129334 | 0 / 0 | 132 / 136 | 539 / 902 | 346157 / 356847 | 8 / 5 | 52 |
| gen:1:3:11:2 | 30 / 30 | 13552 / 14333 | 0 / 0 | 125 / 121 | 2907 / 1226 | 262145 / 262145 | 15 / 15 | 26 |
| gen:1:6:8:2 | 39 / 44 | 13530 / 16725 | 0 / 0 | 187 / 176 | 205 / 1805 | 263811 / 274865 | 4 / 19 | 39 |
| gen:1:6:13:2 | 49 / 52 | 18934 / 17634 | 0 / 0 | 172 / 177 | 3572 / 980 | 262144 / 176709 | 5 / 12 | 45 |
| gen:1:11:11:2 | 47 / 51 | 19809 / 14611 | 0 / 0 | 235 / 229 | 684 / 1500 | 262263 / 635138 | 24 / 22 | 42 |
| gen:2:3:8:2 | 29 / 35 | 14560 / 59552 | 0 / 0 | 211 / 201 | 806 / 3299 | 408410 / 349361 | 21 / 6 | 29 |
| gen:2:3:13:2 | 32 / 43 | 19571 / 18212 | 0 / 0 | 185 / 196 | 2742 / 18598 | 322524 / 388374 | 9 / 0 | 34 |
| gen:2:6:11:2 | 106 / 104 | 25915 / 10531 | 0 / 0 | 244 / 238 | 524 / 8041 | 278736 / 330640 | 9 / 5 | 99 |
| gen:2:11:8:2 | 53 / 60 | 27871 / 18386 | 0 / 0 | 300 / 315 | 2927 / 1013 | 383189 / 331699 | 19 / 16 | 50 |
| gen:2:11:13:2 | 56 / 46 | 19462 / 15148 | 0 / 0 | 307 / 307 | 1596 / 551 | 349766 / 349442 | 4 / 15 | 39 |
| fill:7/16 | 30 / 30 | 3503 / 3503 | 0 / 0 | 99 / 99 | 35388 / 35388 | 114689 / 114689 | 0 / 0 | 0 |
| fill:11/16 | 27 / 27 | 6548 / 6548 | 0 / 0 | 117 / 117 | 33794 / 33794 | 120150 / 120150 | 0 / 0 | 0 |
| fill:15/16 | 27 / 27 | 6074 / 6074 | 0 / 0 | 120 / 120 | 37843 / 37843 | 86046 / 86046 | 0 / 0 | 0 |
| a3:1 | 89 / 84 | 14328 / 13898 | 0 / 0 | 180 / 189 | 3476 / 3227 | 260730 / 285721 | 16 / 8 | 76 |
| a3:5 | 126 / 120 | 13810 / 3148 | 0 / 0 | 134 / 139 | 5555 / 5102 | 228701 / 357466 | 2 / 1 | 111 |
| a6 | 155 / 162 | 13656 / 13857 | 0 / 0 | 203 / 197 | 7621 / 3727 | 146699 / 167243 | 7 / 7 | 152 |
| gen:1:3:11:4 | 42 / 44 | 11995 / 12539 | 0 / 0 | 137 / 136 | 130 / 574 | 301990 / 325117 | 19 / 20 | 35 |
| gen:1:6:8:4 | 64 / 66 | 15366 / 28606 | 0 / 0 | 195 / 182 | 785 / 1041 | 320420 / 703725 | 14 / 11 | 60 |
| gen:1:6:13:4 | 76 / 52 | 22386 / 12200 | 0 / 0 | 172 / 168 | 2449 / 1501 | 262144 / 345566 | 3 / 11 | 44 |
| gen:1:11:11:4 | 75 / 77 | 17378 / 17685 | 0 / 0 | 221 / 231 | 1152 / 1324 | 209659 / 232915 | 15 / 18 | 68 |
| gen:2:3:8:4 | 32 / 30 | 17039 / 17861 | 0 / 0 | 232 / 244 | 533 / 609 | 534325 / 441214 | 37 / 39 | 26 |
| gen:2:3:13:4 | 38 / 38 | 17111 / 18140 | 0 / 0 | 182 / 189 | 9978 / 2061 | 395695 / 392325 | 15 / 13 | 30 |
| gen:2:6:11:4 | 105 / 78 | 9838 / 9946 | 0 / 0 | 228 / 241 | 1006 / 574 | 307587 / 389155 | 6 / 12 | 76 |
| gen:2:11:8:4 | 71 / 76 | 30103 / 16523 | 0 / 0 | 311 / 310 | 3324 / 879 | 649640 / 392288 | 24 / 19 | 67 |
| gen:2:11:13:4 | 72 / 70 | 23213 / 29045 | 0 / 0 | 287 / 300 | 2305 / 595 | 340725 / 390026 | 24 / 22 | 59 |
| fill:8/16 | 27 / 27 | 2433 / 2433 | 0 / 0 | 98 / 98 | 41345 / 41345 | 131072 / 131072 | 0 / 0 | 0 |
| fill:12/16 | 29 / 29 | 10145 / 10145 | 0 / 0 | 120 / 120 | 39312 / 39312 | 87660 / 87660 | 0 / 0 | 0 |
| fill:16/16 | 26 / 26 | 10589 / 10589 | 0 / 0 | 120 / 120 | 34786 / 34786 | 87382 / 87382 | 0 / 0 | 0 |
| a3:2 | 72 / 60 | 14507 / 15385 | 0 / 0 | 174 / 169 | 597 / 2618 | 235326 / 334506 | 15 / 9 | 54 |
| a5 | 61 / 53 | 19935 / 18133 | 0 / 0 | 265 / 278 | 7674 / 6672 | 279178 / 298597 | 3 / 6 | 45 |
| gen:1:3:8:2 | 38 / 36 | 10711 / 10891 | 0 / 0 | 129 / 129 | 5938 / 547 | 301719 / 268567 | 11 / 25 | 32 |
| gen:1:3:13:2 | 30 / 31 | 13542 / 13635 | 0 / 0 | 118 / 120 | 6613 / 3344 | 294312 / 290256 | 9 / 9 | 23 |
| gen:1:6:11:2 | 52 / 48 | 15455 / 13117 | 0 / 0 | 178 / 178 | 1267 / 835 | 262145 / 551444 | 8 / 9 | 41 |
| gen:1:11:8:2 | 54 / 49 | 13967 / 19776 | 0 / 0 | 246 / 253 | 782 / 1411 | 272623 / 458747 | 32 / 31 | 39 |
| gen:1:11:13:2 | 49 / 47 | 25862 / 20165 | 0 / 0 | 236 / 234 | 2161 / 604 | 661750 / 722589 | 23 / 31 | 38 |
| gen:2:3:11:2 | 29 / 30 | 10880 / 12188 | 0 / 0 | 191 / 194 | 783 / 775 | 484300 / 352094 | 8 / 25 | 25 |
| gen:2:6:8:2 | 75 / 76 | 41632 / 10724 | 0 / 0 | 238 / 249 | 5166 / 4258 | 285785 / 379987 | 3 / 5 | 71 |
| gen:2:6:13:2 | 59 / 101 | 15379 / 30211 | 0 / 0 | 242 / 240 | 1019 / 677 | 335173 / 302300 | 7 / 5 | 96 |
| gen:2:11:11:2 | 49 / 62 | 19413 / 17846 | 0 / 0 | 307 / 298 | 588 / 628 | 444894 / 357076 | 17 / 21 | 49 |
| fill:9/16 | 27 / 27 | 10464 / 10421 | 0 / 0 | 110 / 110 | 36864 / 36864 | 98304 / 98304 | 0 / 0 | 0 |
| fill:13/16 | 27 / 27 | 7301 / 7301 | 0 / 0 | 120 / 120 | 37706 / 37706 | 111847 / 111847 | 0 / 0 | 0 |
| a1 | 64 / 56 | 13386 / 14788 | 0 / 0 | 169 / 170 | 15778 / 892 | 177540 / 205681 | 1 / 6 | 48 |
| a3:3 | 45 / 43 | 18010 / 11369 | 0 / 0 | 222 / 219 | 9900 / 2016 | 178175 / 280787 | 14 / 12 | 37 |
| a7 | 13 / 13 | 0 / 0 | 0 / 0 | 76 / 76 | 262144 / 262144 | 262144 / 262144 | 0 / 0 | 0 |
| gen:1:3:8:4 | 36 / 38 | 10183 / 12849 | 0 / 0 | 166 / 159 | 524 / 542 | 338333 / 239137 | 24 / 27 | 32 |
| gen:1:3:13:4 | 35 / 35 | 14554 / 14554 | 0 / 0 | 117 / 117 | 818 / 818 | 351226 / 351226 | 7 / 7 | 26 |
| gen:1:6:11:4 | 55 / 47 | 7856 / 8108 | 0 / 0 | 187 / 186 | 2811 / 2538 | 204606 / 231034 | 3 / 22 | 41 |
| gen:1:11:8:4 | 72 / 78 | 20716 / 20038 | 0 / 0 | 238 / 250 | 554 / 1681 | 468799 / 366764 | 22 / 27 | 66 |
| gen:1:11:13:4 | 66 / 69 | 20719 / 23881 | 0 / 0 | 233 / 236 | 614 / 1205 | 511209 / 218477 | 25 / 27 | 56 |
| gen:2:3:11:4 | 35 / 36 | 18184 / 6605 | 0 / 0 | 211 / 227 | 2474 / 557 | 399084 / 524085 | 16 / 39 | 30 |
| gen:2:6:8:4 | 66 / 105 | 7605 / 7367 | 0 / 0 | 256 / 232 | 817 / 975 | 524267 / 279403 | 8 / 7 | 98 |
| gen:2:6:13:4 | 70 / 111 | 34808 / 17367 | 0 / 0 | 248 / 233 | 582 / 1090 | 262144 / 315219 | 5 / 10 | 108 |
| gen:2:11:11:4 | 76 / 76 | 17466 / 17465 | 0 / 0 | 307 / 295 | 1008 / 668 | 502440 / 384002 | 13 / 17 | 65 |
| lay:2:m | 25 / 25 | 14364 / 14364 | 0 / 0 | 66 / 66 | 64992 / 64992 | 262144 / 262144 | 0 / 0 | 0 |
| lay:4:m | -1 / -1 | 165980 / 112862 | 5108 / 37280 | 140 / 130 | 4891 / 22907 | 262144 / 255729 | 10 / 0 | -1 |
| lay:6:m | 24 / 24 | 17989 / 18340 | 0 / 0 | 76 / 76 | 173339 / 164692 | 262144 / 262144 | 0 / 0 | 0 |
| t3:1 | 25 / 25 | 25392 / 56794 | 0 / 0 | 83 / 84 | 9637 / 8104 | 373609 / 523521 | 1 / 2 | 16 |
| a1w | 30 / 30 | 5885 / 5885 | 0 / 0 | 165 / 165 | 43691 / 43691 | 212659 / 212659 | 0 / 0 | 0 |
| thin:2:m | 12 / 12 | 0 / 0 | 0 / 0 | 54 / 54 | 131072 / 131072 | 262144 / 262144 | 0 / 0 | 0 |
| thin:4:m | 13 / 13 | 0 / 0 | 0 / 0 | 76 / 76 | 131072 / 131072 | 262144 / 262144 | 0 / 0 | 0 |
| thin:6:m | 13 / 13 | 0 / 0 | 0 / 0 | 76 / 76 | 196608 / 196608 | 262144 / 262144 | 0 / 0 | 0 |

scenes compared 66: the same rest tick in 24, the arm later (or awake) in 23, earlier in 19

### Arm M1: every scene

The gates of the arm: `logs/m1/gates.log`.

| set | logs | scenes | wall seconds (the probe's own, summed over its processes) |
| --- | --- | --- | --- |
| pours2 | `logs/m1/pours2__*.log` (2) | 2 | 2106 |
| pours | `logs/m1/pours.log` | 2 | 606 |
| family | `logs/m1/family.log` | 58 | 1095 |
| game | `logs/m1/game.log` | 6 | 694 |
| sink | `logs/m1/sink__*.log` (9) | 9 | 2116 |
| width | `logs/m1/width__*.log` (17) | 17 | 21294 |
| deep | `logs/m1/deep.log` | 2 | 1440 |
| odd | `logs/m1/odd.log` | 4 | 1855 |
| flips | `logs/m1/flips.log` | 4 | 249 |
| order | `logs/m1/order.log` | 4 | 290 |
| outside | `logs/m1/outside.log` | 8 | 193 |
| heap | `logs/m1/heap.log` | 4 | 24 |
| slack | `logs/m1/slack.log` | 1 | 212 |
| motion | `logs/m1/motion.log` | 2 | 5 |
| eruption | `logs/m1/eruption.log` | 2 | 0 |
| trap | `logs/m1/trap.log` | 1 | 0 |
| sliver | `logs/m1/sliver.log` | 12 | 32 |

**pours2**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour2:wm | 158 | 284 | 126 | 187 | 0 | 0 | 0 | 79086 | 45 | 0 | 0 (0) | 1182 | 0 | 1 | 0 | 0 | 1146 |
| pour2:mw | 169 | 241 | 72 | 228 | 0 | 0 | 0 | 62383 | 45 | 80676 | 0 (0) | 1386 | 0 | 1 | 0 | 0 | 960 |

**pours2**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour2:wm | 7105 | 6060 | 4 | 0 | 18713 | MOVE_AB 19485, MOVE_BA 9998, SWAP 1578, EXCHANGE 364, SHARE 116152, XSHARE 19107, CHANGE 4747 | [8769, 2648, 0, 11] | 284 | 0 | -1 | 92 | 16 (170) | 184, 6499, 15, 10 | [1048576, 60481, 0] | 0 | -1 |
| pour2:mw | 4762 | 1763 | 1 | 0 | 26281 | MOVE_AB 31535, MOVE_BA 19996, SWAP 2415, EXCHANGE 283, SHARE 133751, XSHARE 11579, CHANGE 1886 | [4826, 1153, 2, 125] | 241 | 0 | -1 | 74 | 19 (165) | 167, 6682, 12, 7 | [1050641, 593020, 0] | 0 | -1 |

**pours**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour:Mercury | 60 | 96 | 36 | 0 | 0 | 0 | 0 | 56402 | 33 | 0 | 0 (0) | 671 | 0 | 1 | 0 | 0 | 326 |
| pour:Water | 60 | 107 | 47 | 0 | 0 | 0 | 0 | 55614 | 33 | 0 | 0 (0) | 702 | 0 | 1 | 0 | 0 | 280 |

**pours**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour:Mercury | 0 | 197 | 0 | 0 | 0 | MOVE_AB 8215, MOVE_BA 2779, SHARE 17407 | - | 96 | 0 | -1 | 34 | 7 (51) | 51, 6665, 18, 14 | [1048576, 596296, 0] | 0 | -2 |
| pour:Water | 0 | 154 | 0 | 0 | 0 | MOVE_AB 4900, MOVE_BA 3066, SHARE 23086 | - | 107 | 0 | -1 | 17 | 5 (83) | 75, 6481, 4, 2 | [1049390, 0, 0] | 0 | -2 |

**family**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fill:6/16 | 10 | 29 | 19 | 0 | 0 | 0 | 0 | 684 | 7 | 65536 | 0 (0) | 83 | 0 | 1 | 0 | 0 | 6 |
| fill:7/16 | 10 | 30 | 20 | 0 | 0 | 0 | 0 | 3503 | 7 | 0 | 0 (0) | 99 | 0 | 1 | 0 | 0 | 8 |
| fill:8/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 2433 | 7 | 0 | 0 (0) | 98 | 0 | 1 | 0 | 0 | 8 |
| fill:9/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 10421 | 7 | 199216 | 0 (0) | 110 | 0 | 1 | 0 | 0 | 9 |
| fill:10/16 | 10 | 28 | 18 | 0 | 0 | 0 | 0 | 8427 | 7 | 260378 | 0 (0) | 115 | 0 | 1 | 0 | 0 | 9 |
| fill:11/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 6548 | 7 | 277846 | 0 (0) | 117 | 0 | 1 | 0 | 0 | 9 |
| fill:12/16 | 10 | 29 | 19 | 0 | 0 | 0 | 0 | 10145 | 7 | 333752 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 10 |
| fill:13/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 7301 | 7 | 315154 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 9 |
| fill:14/16 | 10 | 29 | 19 | 0 | 0 | 0 | 0 | 7207 | 7 | 314820 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 9 |
| fill:15/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 6074 | 7 | 325179 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 8 |
| fill:16/16 | 10 | 26 | 16 | 0 | 0 | 0 | 0 | 10589 | 7 | 297290 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 5 |
| a1 | 13 | 37 | 24 | 33 | 0 | 0 | 0 | 13784 | 11 | 0 | 0 (0) | 145 | 0 | 1 | 0 | 0 | 19 |
| a3:0 | 13 | 36 | 23 | 29 | 0 | 0 | 0 | 14961 | 11 | 0 | 0 (0) | 138 | 0 | 1 | 0 | 0 | 13 |
| a3:1 | 43 | 75 | 32 | 65 | 0 | 0 | 0 | 17922 | 11 | 0 | 0 (0) | 124 | 0 | 1 | 0 | 0 | 24 |
| a3:2 | 43 | 69 | 26 | 63 | 0 | 0 | 0 | 16772 | 11 | 0 | 0 (0) | 114 | 0 | 1 | 0 | 0 | 19 |
| a3:3 | 19 | 55 | 36 | 45 | 0 | 0 | 0 | 18365 | 11 | 0 | 0 (0) | 179 | 0 | 1 | 0 | 0 | 21 |
| a3:4 | 25 | 51 | 26 | 39 | 0 | 0 | 0 | 25030 | 11 | 0 | 0 (0) | 218 | 0 | 1 | 0 | 0 | 22 |
| a3:5 | 13 | 71 | 58 | 64 | 0 | 0 | 0 | 12793 | 11 | 0 | 0 (0) | 124 | 0 | 1 | 0 | 0 | 20 |
| a5 | 19 | 48 | 29 | 40 | 0 | 0 | 0 | 43655 | 11 | 0 | 0 (0) | 272 | 0 | 1 | 0 | 0 | 28 |
| a7 | 10 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 0 |
| a8 | 41 | 55 | 14 | 51 | 0 | 0 | 0 | 75077 | 11 | 0 | 0 (0) | 134 | 0 | 1 | 0 | 0 | 5 |
| a6 | 130 | 174 | 44 | 164 | 0 | 0 | 0 | 13053 | 11 | 0 | 0 (0) | 153 | 0 | 1 | 0 | 0 | 26 |
| gen:1:3:8:2 | 9 | 29 | 20 | 24 | 0 | 0 | 0 | 14913 | 11 | 0 | 0 (0) | 116 | 0 | 1 | 0 | 0 | 6 |
| gen:1:3:8:4 | 15 | 36 | 21 | 30 | 0 | 0 | 0 | 14836 | 11 | 0 | 0 (0) | 124 | 0 | 1 | 0 | 0 | 9 |
| gen:1:3:11:2 | 9 | 34 | 25 | 25 | 0 | 0 | 0 | 13747 | 11 | 0 | 0 (0) | 123 | 0 | 1 | 0 | 0 | 7 |
| gen:1:3:11:4 | 15 | 35 | 20 | 28 | 0 | 0 | 0 | 18109 | 11 | 0 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 7 |
| gen:1:3:13:2 | 9 | 31 | 22 | 23 | 0 | 0 | 0 | 14953 | 11 | 0 | 0 (0) | 109 | 0 | 1 | 0 | 0 | 6 |
| gen:1:3:13:4 | 15 | 34 | 19 | 26 | 0 | 0 | 0 | 26833 | 11 | 0 | 0 (0) | 118 | 0 | 1 | 0 | 0 | 7 |
| gen:1:6:8:2 | 15 | 40 | 25 | 32 | 0 | 0 | 0 | 18246 | 11 | 0 | 0 (0) | 166 | 0 | 1 | 0 | 0 | 12 |
| gen:1:6:8:4 | 27 | 54 | 27 | 46 | 0 | 0 | 0 | 18728 | 11 | 0 | 0 (0) | 168 | 0 | 1 | 0 | 0 | 16 |
| gen:1:6:11:2 | 15 | 62 | 47 | 55 | 0 | 0 | 0 | 20335 | 11 | 0 | 0 (0) | 134 | 0 | 1 | 0 | 0 | 21 |
| gen:1:6:11:4 | 27 | 62 | 35 | 52 | 0 | 0 | 0 | 17632 | 11 | 0 | 0 (0) | 146 | 0 | 1 | 0 | 0 | 19 |
| gen:1:6:13:2 | 15 | 38 | 23 | 32 | 0 | 0 | 0 | 18081 | 11 | 0 | 0 (0) | 150 | 0 | 1 | 0 | 0 | 10 |
| gen:1:6:13:4 | 27 | 49 | 22 | 40 | 0 | 0 | 0 | 6534 | 11 | 0 | 0 (0) | 155 | 0 | 1 | 0 | 0 | 14 |
| gen:1:11:8:2 | 25 | 51 | 26 | 39 | 0 | 0 | 0 | 25030 | 11 | 0 | 0 (0) | 218 | 0 | 1 | 0 | 0 | 20 |
| gen:1:11:8:4 | 47 | 75 | 28 | 62 | 0 | 0 | 0 | 19688 | 11 | 0 | 0 (0) | 214 | 0 | 1 | 0 | 0 | 30 |
| gen:1:11:11:2 | 25 | 48 | 23 | 37 | 0 | 0 | 0 | 19492 | 11 | 0 | 0 (0) | 221 | 0 | 1 | 0 | 0 | 18 |
| gen:1:11:11:4 | 47 | 78 | 31 | 63 | 0 | 0 | 0 | 19249 | 11 | 21846 | 0 (0) | 201 | 0 | 1 | 0 | 0 | 31 |
| gen:1:11:13:2 | 25 | 45 | 20 | 36 | 0 | 0 | 0 | 20145 | 11 | 0 | 0 (0) | 225 | 0 | 1 | 0 | 0 | 16 |
| gen:1:11:13:4 | 47 | 71 | 24 | 57 | 0 | 0 | 0 | 25011 | 11 | 0 | 0 (0) | 206 | 0 | 1 | 0 | 0 | 27 |
| gen:2:3:8:2 | 9 | 26 | 17 | 17 | 0 | 0 | 0 | 17665 | 11 | 0 | 0 (0) | 194 | 0 | 1 | 0 | 0 | 8 |
| gen:2:3:8:4 | 15 | 32 | 17 | 27 | 0 | 0 | 0 | 9070 | 11 | 0 | 0 (0) | 204 | 0 | 1 | 0 | 0 | 11 |
| gen:2:3:11:2 | 9 | 36 | 27 | 27 | 0 | 0 | 0 | 18331 | 11 | 0 | 0 (0) | 189 | 0 | 1 | 0 | 0 | 11 |
| gen:2:3:11:4 | 15 | 31 | 16 | 27 | 0 | 0 | 0 | 27283 | 11 | 0 | 0 (0) | 189 | 0 | 1 | 0 | 0 | 11 |
| gen:2:3:13:2 | 9 | 33 | 24 | 23 | 0 | 0 | 0 | 28662 | 11 | 0 | 0 (0) | 184 | 0 | 1 | 0 | 0 | 11 |
| gen:2:3:13:4 | 15 | 41 | 26 | 33 | 0 | 0 | 0 | 16916 | 11 | 0 | 0 (0) | 171 | 0 | 1 | 0 | 0 | 13 |
| gen:2:6:8:2 | 15 | 40 | 25 | 32 | 0 | 0 | 0 | 22881 | 11 | 0 | 0 (0) | 233 | 0 | 1 | 0 | 0 | 20 |
| gen:2:6:8:4 | 27 | 56 | 29 | 50 | 0 | 0 | 0 | 12044 | 11 | 0 | 0 (0) | 235 | 0 | 1 | 0 | 0 | 29 |
| gen:2:6:11:2 | 15 | 80 | 65 | 74 | 0 | 0 | 0 | 27485 | 11 | 0 | 0 (0) | 223 | 0 | 1 | 0 | 0 | 47 |
| gen:2:6:11:4 | 27 | 75 | 48 | 71 | 0 | 0 | 0 | 25098 | 11 | 64194 | 0 (0) | 220 | 0 | 1 | 0 | 0 | 43 |
| gen:2:6:13:2 | 15 | 72 | 57 | 64 | 0 | 0 | 0 | 10391 | 11 | 0 | 0 (0) | 215 | 0 | 1 | 0 | 0 | 41 |
| gen:2:6:13:4 | 27 | 89 | 62 | 81 | 0 | 0 | 0 | 12930 | 11 | 0 | 0 (0) | 217 | 0 | 1 | 0 | 0 | 47 |
| gen:2:11:8:2 | 25 | 46 | 21 | 40 | 0 | 0 | 0 | 8465 | 11 | 70226 | 0 (0) | 309 | 0 | 1 | 0 | 0 | 28 |
| gen:2:11:8:4 | 47 | 74 | 27 | 60 | 0 | 0 | 0 | 23480 | 12 | 0 | 0 (0) | 317 | 0 | 1 | 0 | 0 | 47 |
| gen:2:11:11:2 | 25 | 46 | 21 | 37 | 0 | 0 | 0 | 17321 | 11 | 88595 | 0 (0) | 318 | 0 | 1 | 0 | 0 | 26 |
| gen:2:11:11:4 | 47 | 68 | 21 | 58 | 0 | 0 | 0 | 36069 | 12 | 0 | 0 (0) | 312 | 0 | 1 | 0 | 0 | 44 |
| gen:2:11:13:2 | 25 | 45 | 20 | 35 | 0 | 0 | 0 | 22837 | 12 | 0 | 0 (0) | 303 | 0 | 1 | 0 | 0 | 25 |
| gen:2:11:13:4 | 47 | 70 | 23 | 60 | 0 | 0 | 0 | 27297 | 12 | 0 | 0 (0) | 284 | 0 | 1 | 0 | 0 | 40 |

**family**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fill:6/16 | 0 | 65 | 0 | 0 | 0 | MOVE_AB 13, MOVE_BA 35, SHARE 147 | - | 29 | 0 | -1 | 10 | 6 (7) | 7, 168, 22, 16 | [1048576, 196576, 0] | 0 | -2 |
| fill:7/16 | 0 | 80 | 0 | 0 | 0 | MOVE_AB 24, MOVE_BA 36, SHARE 265 | - | 30 | 0 | -1 | 8 | 5 (7) | 7, 168, 21, 16 | [1032193, 196576, 0] | 0 | -2 |
| fill:8/16 | 0 | 69 | 0 | 0 | 0 | MOVE_AB 18, MOVE_BA 32, SHARE 169 | - | 27 | 0 | -1 | 11 | 5 (7) | 7, 168, 21, 16 | [917505, 180196, 0] | 0 | -2 |
| fill:9/16 | 0 | 78 | 0 | 0 | 0 | MOVE_AB 57, MOVE_BA 41, SHARE 231 | - | 27 | 0 | -1 | 7 | 4 (6) | 6, 168, 20, 16 | [1032192, 180196, 0] | 0 | -2 |
| fill:10/16 | 0 | 77 | 0 | 0 | 0 | MOVE_AB 135, MOVE_BA 56, SHARE 421 | - | 28 | 0 | -1 | 4 | 2 (7) | 7, 168, 18, 16 | [873816, 196576, 0] | 0 | -2 |
| fill:11/16 | 0 | 83 | 0 | 0 | 0 | MOVE_AB 83, MOVE_BA 52, SHARE 316 | - | 27 | 0 | -1 | 3 | 1 (6) | 6, 168, 17, 16 | [901122, 186748, 0] | 0 | -2 |
| fill:12/16 | 0 | 116 | 0 | 0 | 0 | MOVE_AB 116, MOVE_BA 53, SHARE 310 | - | 29 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:13/16 | 0 | 93 | 0 | 0 | 0 | MOVE_AB 146, MOVE_BA 66, SHARE 393 | - | 27 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:14/16 | 0 | 114 | 0 | 0 | 0 | MOVE_AB 111, MOVE_BA 57, SHARE 475 | - | 29 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:15/16 | 0 | 94 | 0 | 0 | 0 | MOVE_AB 100, MOVE_BA 51, SHARE 330 | - | 27 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:16/16 | 0 | 94 | 0 | 0 | 0 | MOVE_AB 96, MOVE_BA 42, SHARE 328 | - | 26 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| a1 | 386 | 924 | 0 | 0 | 913 | MOVE_AB 293, MOVE_BA 202, SWAP 82, EXCHANGE 10, SHARE 2517, XSHARE 621, CHANGE 188 | - | 37 | 0 | -1 | 11 | 7 (29) | 11, 168, 22, 16 | [1048576, 4363, 0] | 0 | -1 |
| a3:0 | 368 | 1012 | 0 | 0 | 902 | MOVE_AB 527, MOVE_BA 240, SWAP 128, EXCHANGE 15, SHARE 3300, XSHARE 531, CHANGE 182 | - | 36 | 0 | -1 | 13 | 10 (29) | 7, 136, 22, 16 | [1048576, 8818, 0] | 0 | -1 |
| a3:1 | 667 | 769 | 0 | 0 | 1588 | MOVE_AB 693, MOVE_BA 462, SWAP 174, EXCHANGE 18, SHARE 7621, XSHARE 963, CHANGE 303 | - | 75 | 0 | -1 | 57 | 11 (26) | 4, 56, 7, 1 | [1048576, 193299, 0] | 0 | -1 |
| a3:2 | 524 | 590 | 0 | 0 | 1556 | MOVE_AB 579, MOVE_BA 540, SWAP 157, EXCHANGE 5, SHARE 6386, XSHARE 963, CHANGE 291 | - | 69 | 0 | -1 | 52 | 16 (43) | 4, 120, 12, 1 | [1247193, 34295, 0] | 0 | -1 |
| a3:3 | 593 | 1425 | 0 | 0 | 1369 | MOVE_AB 492, MOVE_BA 725, SWAP 116, EXCHANGE 25, SHARE 4079, XSHARE 925, CHANGE 281 | - | 55 | 0 | -1 | 27 | 9 (34) | 11, 168, 22, 16 | [1048576, 35720, 0] | 0 | 8 |
| a3:4 | 379 | 1267 | 0 | 0 | 527 | MOVE_AB 343, MOVE_BA 437, SWAP 114, EXCHANGE 33, SHARE 3526, XSHARE 729, CHANGE 221 | - | 51 | 0 | -1 | 26 | 19 (38) | 36, 155, 19, 11 | [1048576, 3013, 0] | 0 | -1 |
| a3:5 | 252 | 1104 | 0 | 0 | 2089 | MOVE_AB 474, MOVE_BA 460, SWAP 89, EXCHANGE 31, SHARE 5509, XSHARE 1006, CHANGE 115 | - | 71 | 0 | -1 | 27 | 6 (26) | 9, 168, 20, 16 | [1048576, 67937, 0] | 0 | -1 |
| a5 | 1284 | 2196 | 1 | 0 | 599 | MOVE_AB 1209, MOVE_BA 950, SWAP 183, EXCHANGE 21, SHARE 5863, XSHARE 1548, CHANGE 614 | - | 48 | 0 | -1 | 19 | 7 (20) | 26, 155, 11, 7 | [1048576, 180196, 0] | 0 | -1 |
| a7 | 0 | 11 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| a8 | 211 | 484 | 0 | 0 | 197 | MOVE_AB 169, MOVE_BA 146, SWAP 60, EXCHANGE 5, SHARE 1998, XSHARE 594, CHANGE 105 | - | 55 | 0 | -1 | 4 | 4 (52) | 46, 150, 7, 5 | [1048576, 1060, 0] | 0 | -1 |
| a6 | 410 | 1130 | 0 | 0 | 1355 | MOVE_AB 926, MOVE_BA 672, SWAP 134, EXCHANGE 24, SHARE 4996, XSHARE 622, CHANGE 173 | - | 174 | 0 | -1 | 57 | 8 (27) | 7, 168, 22, 16 | [1048576, 19383, 0] | 0 | -1 |
| gen:1:3:8:2 | 258 | 778 | 0 | 0 | 245 | MOVE_AB 175, MOVE_BA 145, SWAP 35, EXCHANGE 6, SHARE 1772, XSHARE 422, CHANGE 124 | - | 29 | 0 | -1 | 6 | 8 (20) | 11, 168, 22, 16 | [1048576, 23246, 0] | 0 | -1 |
| gen:1:3:8:4 | 330 | 849 | 0 | 0 | 414 | MOVE_AB 476, MOVE_BA 183, SWAP 65, EXCHANGE 13, SHARE 2847, XSHARE 415, CHANGE 134 | - | 36 | 0 | -1 | 17 | 10 (12) | 12, 168, 26, 16 | [1048576, 190271, 0] | 0 | -1 |
| gen:1:3:11:2 | 209 | 553 | 0 | 0 | 224 | MOVE_AB 88, MOVE_BA 159, SWAP 33, EXCHANGE 1, SHARE 2087, XSHARE 609, CHANGE 108 | - | 34 | 0 | -1 | 6 | 5 (24) | 11, 155, 24, 16 | [1048576, 5956, 0] | 0 | -1 |
| gen:1:3:11:4 | 351 | 843 | 0 | 0 | 512 | MOVE_AB 268, MOVE_BA 177, SWAP 52, EXCHANGE 7, SHARE 2460, XSHARE 432, CHANGE 147 | - | 35 | 0 | -1 | 16 | 11 (25) | 10, 155, 24, 16 | [1048576, 144537, 0] | 0 | -1 |
| gen:1:3:13:2 | 205 | 649 | 0 | 0 | 308 | MOVE_AB 120, MOVE_BA 230, SWAP 41, EXCHANGE 4, SHARE 1832, XSHARE 331, CHANGE 78 | - | 31 | 0 | -1 | 7 | 3 (11) | 11, 155, 22, 16 | [1099633, 140650, 0] | 0 | 8 |
| gen:1:3:13:4 | 220 | 727 | 0 | 0 | 2336 | MOVE_AB 129, MOVE_BA 324, SWAP 71, EXCHANGE 15, SHARE 2134, XSHARE 332, CHANGE 121 | - | 34 | 0 | -1 | 13 | 13 (17) | 8, 141, 26, 16 | [1048576, 162628, 0] | 0 | -1 |
| gen:1:6:8:2 | 392 | 1106 | 0 | 0 | 671 | MOVE_AB 269, MOVE_BA 290, SWAP 75, EXCHANGE 11, SHARE 2397, XSHARE 587, CHANGE 170 | - | 40 | 0 | -1 | 14 | 11 (29) | 29, 155, 13, 6 | [1048576, 18830, 0] | 0 | -1 |
| gen:1:6:8:4 | 417 | 1328 | 0 | 0 | 343 | MOVE_AB 572, MOVE_BA 306, SWAP 87, EXCHANGE 21, SHARE 3265, XSHARE 560, CHANGE 196 | - | 54 | 0 | -1 | 36 | 15 (26) | 12, 168, 26, 16 | [959166, 171598, 0] | 0 | -1 |
| gen:1:6:11:2 | 650 | 1218 | 0 | 0 | 3002 | MOVE_AB 536, MOVE_BA 499, SWAP 127, EXCHANGE 7, SHARE 5784, XSHARE 996, CHANGE 265 | - | 62 | 0 | -1 | 30 | 8 (13) | 11, 155, 24, 16 | [1048576, 180196, 0] | 0 | -1 |
| gen:1:6:11:4 | 619 | 955 | 0 | 0 | 1386 | MOVE_AB 521, MOVE_BA 351, SWAP 110, EXCHANGE 15, SHARE 5072, XSHARE 907, CHANGE 267 | - | 62 | 0 | -1 | 37 | 16 (21) | 23, 155, 28, 16 | [1048576, 196576, 0] | 0 | 9 |
| gen:1:6:13:2 | 350 | 1012 | 0 | 0 | 473 | MOVE_AB 264, MOVE_BA 401, SWAP 84, EXCHANGE 10, SHARE 2463, XSHARE 579, CHANGE 166 | - | 38 | 0 | -1 | 15 | 8 (27) | 18, 139, 23, 16 | [1048576, 17445, 0] | 0 | -1 |
| gen:1:6:13:4 | 353 | 959 | 0 | 0 | 1096 | MOVE_AB 385, MOVE_BA 560, SWAP 115, EXCHANGE 17, SHARE 3685, XSHARE 875, CHANGE 300 | - | 49 | 0 | -1 | 27 | 15 (24) | 25, 155, 31, 16 | [1048576, 180196, 0] | 0 | -1 |
| gen:1:11:8:2 | 379 | 1267 | 0 | 0 | 527 | MOVE_AB 343, MOVE_BA 437, SWAP 114, EXCHANGE 33, SHARE 3526, XSHARE 729, CHANGE 221 | - | 51 | 0 | -1 | 26 | 19 (38) | 36, 155, 19, 11 | [1048576, 3013, 0] | 0 | -1 |
| gen:1:11:8:4 | 730 | 1386 | 0 | 0 | 1328 | MOVE_AB 1003, MOVE_BA 730, SWAP 166, EXCHANGE 39, SHARE 6192, XSHARE 1077, CHANGE 314 | - | 75 | 0 | -1 | 55 | 17 (43) | 12, 168, 26, 16 | [1048576, 180196, 0] | 0 | 8 |
| gen:1:11:11:2 | 354 | 1052 | 0 | 0 | 303 | MOVE_AB 335, MOVE_BA 403, SWAP 103, EXCHANGE 16, SHARE 3946, XSHARE 595, CHANGE 192 | - | 48 | 0 | -1 | 25 | 10 (24) | 11, 155, 24, 16 | [1048576, 176920, 0] | 0 | -1 |
| gen:1:11:11:4 | 844 | 975 | 0 | 0 | 1035 | MOVE_AB 1428, MOVE_BA 685, SWAP 207, EXCHANGE 23, SHARE 7072, XSHARE 1354, CHANGE 425 | - | 78 | 0 | -1 | 53 | 18 (62) | 23, 155, 28, 16 | [1048576, 4607, 0] | 0 | -1 |
| gen:1:11:13:2 | 246 | 1610 | 0 | 0 | 786 | MOVE_AB 375, MOVE_BA 342, SWAP 83, EXCHANGE 15, SHARE 2931, XSHARE 719, CHANGE 176 | - | 45 | 0 | -1 | 20 | 10 (35) | 19, 155, 24, 16 | [1048576, 6416, 0] | 0 | -1 |
| gen:1:11:13:4 | 687 | 767 | 0 | 0 | 3396 | MOVE_AB 1324, MOVE_BA 1042, SWAP 251, EXCHANGE 31, SHARE 7596, XSHARE 1491, CHANGE 545 | - | 71 | 0 | -1 | 50 | 22 (41) | 25, 155, 31, 16 | [1048576, 180196, 0] | 0 | -1 |
| gen:2:3:8:2 | 536 | 804 | 0 | 0 | 139 | MOVE_AB 343, MOVE_BA 210, SWAP 53, EXCHANGE 13, SHARE 2306, XSHARE 702, CHANGE 224 | - | 26 | 0 | -1 | 7 | 8 (17) | 13, 155, 12, 8 | [1048576, 8457, 0] | 0 | -1 |
| gen:2:3:8:4 | 663 | 1104 | 0 | 0 | 281 | MOVE_AB 423, MOVE_BA 296, SWAP 48, EXCHANGE 6, SHARE 2994, XSHARE 822, CHANGE 253 | - | 32 | 0 | -1 | 15 | 14 (18) | 18, 152, 27, 16 | [1048576, 68801, 0] | 0 | 8 |
| gen:2:3:11:2 | 376 | 745 | 0 | 0 | 353 | MOVE_AB 321, MOVE_BA 270, SWAP 57, EXCHANGE 8, SHARE 3746, XSHARE 498, CHANGE 151 | - | 36 | 0 | -1 | 7 | 5 (25) | 10, 155, 23, 16 | [1048576, 41758, 0] | 0 | -1 |
| gen:2:3:11:4 | 813 | 714 | 0 | 0 | 231 | MOVE_AB 452, MOVE_BA 312, SWAP 54, EXCHANGE 13, SHARE 3135, XSHARE 805, CHANGE 358 | - | 31 | 0 | -1 | 16 | 13 (25) | 13, 155, 26, 16 | [1048576, 8939, 0] | 0 | -1 |
| gen:2:3:13:2 | 507 | 717 | 0 | 0 | 552 | MOVE_AB 392, MOVE_BA 330, SWAP 80, EXCHANGE 11, SHARE 3559, XSHARE 676, CHANGE 202 | - | 33 | 0 | -1 | 10 | 5 (24) | 13, 140, 25, 16 | [1048576, 3208, 0] | 0 | -1 |
| gen:2:3:13:4 | 511 | 961 | 0 | 0 | 525 | MOVE_AB 407, MOVE_BA 320, SWAP 57, EXCHANGE 13, SHARE 4509, XSHARE 768, CHANGE 251 | - | 41 | 0 | -1 | 20 | 10 (15) | 11, 141, 24, 16 | [1048576, 152375, 0] | 0 | -1 |
| gen:2:6:8:2 | 1064 | 870 | 0 | 0 | 1000 | MOVE_AB 843, MOVE_BA 756, SWAP 163, EXCHANGE 38, SHARE 5592, XSHARE 1349, CHANGE 539 | - | 40 | 0 | -1 | 15 | 7 (20) | 13, 155, 9, 6 | [1048576, 38834, 0] | 0 | -1 |
| gen:2:6:8:4 | 1531 | 1020 | 0 | 0 | 938 | MOVE_AB 1642, MOVE_BA 845, SWAP 186, EXCHANGE 29, SHARE 7576, XSHARE 1796, CHANGE 671 | - | 56 | 0 | -1 | 35 | 18 (35) | 18, 152, 26, 16 | [1048576, 43176, 0] | 0 | -1 |
| gen:2:6:11:2 | 1575 | 984 | 0 | 0 | 1198 | MOVE_AB 1791, MOVE_BA 1632, SWAP 219, EXCHANGE 32, SHARE 13932, XSHARE 2143, CHANGE 725 | - | 80 | 0 | -1 | 28 | 8 (28) | 10, 155, 23, 16 | [1048576, 12807, 0] | 0 | -1 |
| gen:2:6:11:4 | 1907 | 1610 | 0 | 0 | 727 | MOVE_AB 1495, MOVE_BA 848, SWAP 203, EXCHANGE 27, SHARE 11195, XSHARE 2376, CHANGE 856 | - | 75 | 0 | -1 | 45 | 16 (36) | 13, 155, 26, 16 | [1048576, 43537, 0] | 0 | -1 |
| gen:2:6:13:2 | 1381 | 1798 | 0 | 0 | 1872 | MOVE_AB 1503, MOVE_BA 1129, SWAP 211, EXCHANGE 31, SHARE 11839, XSHARE 2195, CHANGE 640 | - | 72 | 0 | -1 | 28 | 7 (16) | 16, 141, 22, 16 | [1048576, 136036, 0] | 0 | -1 |
| gen:2:6:13:4 | 1831 | 985 | 0 | 0 | 3978 | MOVE_AB 2012, MOVE_BA 1183, SWAP 287, EXCHANGE 28, SHARE 14073, XSHARE 2409, CHANGE 951 | - | 89 | 0 | -1 | 49 | 13 (28) | 28, 141, 26, 16 | [1048576, 180196, 0] | 0 | -1 |
| gen:2:11:8:2 | 1313 | 1742 | 0 | 0 | 1271 | MOVE_AB 1272, MOVE_BA 775, SWAP 182, EXCHANGE 36, SHARE 5012, XSHARE 1945, CHANGE 561 | - | 46 | 0 | -1 | 24 | 9 (25) | 25, 122, 22, 16 | [1048576, 180196, 0] | 0 | -1 |
| gen:2:11:8:4 | 1893 | 1433 | 0 | 0 | 1424 | MOVE_AB 1986, MOVE_BA 1037, SWAP 329, EXCHANGE 50, SHARE 9032, XSHARE 2272, CHANGE 837 | - | 74 | 0 | -1 | 53 | 15 (46) | 18, 152, 26, 16 | [1048576, 167092, 0] | 0 | 7 |
| gen:2:11:11:2 | 734 | 969 | 0 | 0 | 332 | MOVE_AB 760, MOVE_BA 665, SWAP 126, EXCHANGE 19, SHARE 5330, XSHARE 944, CHANGE 357 | - | 46 | 0 | -1 | 24 | 8 (36) | 10, 155, 23, 16 | [1048576, 10874, 0] | 0 | 7 |
| gen:2:11:11:4 | 2186 | 1874 | 0 | 0 | 1379 | MOVE_AB 2100, MOVE_BA 1070, SWAP 323, EXCHANGE 46, SHARE 9643, XSHARE 2328, CHANGE 968 | - | 68 | 0 | -1 | 51 | 19 (50) | 13, 155, 26, 16 | [1134836, 61336, 0] | 0 | -1 |
| gen:2:11:13:2 | 774 | 1227 | 0 | 0 | 625 | MOVE_AB 804, MOVE_BA 454, SWAP 138, EXCHANGE 19, SHARE 6223, XSHARE 1092, CHANGE 392 | - | 45 | 0 | -1 | 21 | 13 (34) | 16, 141, 22, 16 | [1048576, 11879, 0] | 0 | -1 |
| gen:2:11:13:4 | 1464 | 1171 | 0 | 0 | 1009 | MOVE_AB 2026, MOVE_BA 1147, SWAP 235, EXCHANGE 21, SHARE 9995, XSHARE 1801, CHANGE 794 | - | 70 | 0 | -1 | 51 | 14 (34) | 28, 141, 26, 16 | [1048576, 150712, 0] | 0 | -1 |

**game**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| game:fill | 30 | -1 | - | 0 | 0 | 0 | 0 | 31828 | 23 | 0 | 0 (0) | 272 | 0 | -1 | 0 | 0 | 144 |
| game:fill_10 | 10 | -1 | - | 0 | 0 | 0 | 0 | 19531 | 23 | 0 | 0 (0) | 114 | 0 | -1 | 0 | 0 | 112 |
| game:laid_scaled | 10 | -1 | - | 25 | 0 | 0 | 0 | 61410 | 33 | 0 | 0 (0) | 260 | 0 | -1 | 0 | 0 | 202 |
| game:poured | 40 | -1 | - | 89 | 0 | 0 | 0 | 342192 | 33 | 0 | 6762 (1) | 429 | 110 | -1 | 0 | 0 | 231 |
| game:calm | 0 | -1 | - | 0 | 0 | 0 | 0 | 0 | 23 | 0 | 0 (0) | 192 | 0 | -1 | 0 | 0 | 0 |
| game:level | 10 | -1 | - | 0 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 228 | 0 | -1 | 0 | 0 | 2 |

**game**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| game:fill | 0 | 114 | 0 | 0 | 0 | MOVE_AB 281, MOVE_BA 291, SHARE 3777 | - | 68 | 0 | -1 | 27 | 8 (33) | 16, 6768, 22, 16 | [1010567, 543832, 0] | 0 | -2 |
| game:fill_10 | 0 | 87 | 0 | 0 | 0 | MOVE_AB 142, MOVE_BA 171, SHARE 3503 | - | 55 | 0 | -1 | 8 | 6 (16) | 16, 6768, 22, 16 | [1048574, 543832, 0] | 0 | -2 |
| game:laid_scaled | 114 | 259 | 0 | 0 | 1049 | MOVE_AB 219, MOVE_BA 144, SWAP 78, EXCHANGE 1, SHARE 29105, XSHARE 287, CHANGE 62 | - | 94 | 0 | -1 | 2 | 2 (31) | 18, 6683, 7, 6 | [1048576, 771, 0] | 0 | -1 |
| game:poured | 1878 | 937 | 0 | 0 | 5428 | MOVE_AB 2489, MOVE_BA 1495, SWAP 481, EXCHANGE 67, SHARE 25588, XSHARE 5288, CHANGE 1103 | - | -1 | 0 | -1 | 41 | 11 (48) | 48, 6577, 23, 16 | [1048576, 543832, 0] | 0 | -1 |
| game:calm | 0 | 2 | 0 | 0 | 0 | - | - | 2 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| game:level | 0 | 11 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 68 |

**sink**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sink:1 | 0 | -1 | - | 7 | 0 | 0 | 0 | 12174 | 6 | 0 | 0 (0) | 336 | 0 | -1 | 0 | 0 | 2 |
| sink:mercury_in_water | 0 | -1 | - | 45 | 0 | 0 | 0 | 25862 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 150 |
| sink:mercury_in_oil | 0 | -1 | - | 103 | 0 | 0 | 0 | 29005 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 354 |
| sink:mercury_in_acid | 0 | -1 | - | 62 | 0 | 0 | 0 | 6952 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 211 |
| sink:sand_in_water | 0 | -1 | - | 69 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 238 |
| sink:grain_in_water | 0 | -1 | - | 69 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1681 | 0 | -1 | 0 | 0 | 239 |
| sink:water_in_mercury | 0 | -1 | - | 23 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 80 |
| sink:oil_in_water | 0 | -1 | - | -1 | 0 | 0 | 0 | 0 | 5 | 0 | 2097152 (1) | 1680 | 0 | -1 | 0 | 0 | 681 |
| sink:cell_of_mercury_in_water | 0 | -1 | - | 45 | 0 | 0 | 0 | 23669 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 161 |

**sink**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sink:1 | 75 | 53 | 0 | 0 | 2 | MOVE_AB 2, MOVE_BA 5, SWAP 6, SHARE 240 | [336, 0, 6, 1] | 9 | 0 | -1 | - | - | - | - | - | 10 |
| sink:mercury_in_water | 511 | 47 | 0 | 0 | 0 | MOVE_AB 5, MOVE_BA 11, SWAP 41, SHARE 267 | [2140, 0, 41, 0] | 46 | 0 | -1 | - | - | - | - | - | 70 |
| sink:mercury_in_oil | 1209 | 99 | 0 | 0 | 149 | MOVE_AB 24, MOVE_BA 4, SWAP 47, SHARE 422 | [4931, 0, 41, 8] | 104 | 0 | -1 | - | - | - | - | - | 70 |
| sink:mercury_in_acid | 712 | 26 | 0 | 0 | 0 | SWAP 41, SHARE 136 | [2944, 0, 41, 0] | 63 | 0 | -1 | - | - | - | - | - | 70 |
| sink:sand_in_water | 800 | 26 | 0 | 0 | 0 | SWAP 41 | [3290, 0, 41, 0] | 70 | 0 | -1 | - | - | - | - | - | 70 |
| sink:grain_in_water | 800 | 30 | 0 | 0 | 0 | CHANGE 41 | [3290, 0, 41, 0] | 70 | 0 | -1 | - | - | - | - | - | 70 |
| sink:water_in_mercury | 246 | 26 | 0 | 0 | 0 | SWAP 41 | [1089, 0, 41, 0] | 24 | 0 | -1 | - | - | - | - | - | 29 |
| sink:oil_in_water | 2380 | 26 | 0 | 0 | 0 | SWAP 39 | [9539, 0, 39, 0] | -1 | 0 | -1 | - | - | - | - | - | -1 |
| sink:cell_of_mercury_in_water | 2554 | 197 | 0 | 0 | 1019 | SWAP 124, SHARE 61, XSHARE 98, CHANGE 213 | [1617, 0, 41, 2] | 47 | 0 | -1 | - | - | - | - | - | 70 |

**width**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | 184 | 378 | 194 | 0 | 0 | 0 | 0 | 131414 | 92 | 0 | 0 (0) | 19770 | 0 | 1 | 0 | 0 | 10691 |
| width:90:Water | 0 | -1 | - | 0 | 0 | 0 | 0 | 96319 | 90 | 0 | 0 (0) | 1080 | 817 | -1 | 0 | 0 | 1288 |
| width:90:Oil | 0 | -1 | - | 0 | 0 | 0 | 0 | 173513 | 90 | 0 | 0 (0) | 1080 | 822 | -1 | 0 | 0 | 1266 |
| width:90:Acid | 0 | -1 | - | 0 | 0 | 0 | 0 | 121723 | 90 | 0 | 0 (0) | 1080 | 788 | -1 | 0 | 0 | 1268 |
| width:90:Mercury | 0 | -1 | - | 0 | 0 | 0 | 0 | 149606 | 90 | 0 | 0 (0) | 1080 | 748 | -1 | 0 | 0 | 1212 |
| width:64:Water | 0 | -1 | - | 0 | 0 | 0 | 0 | 103416 | 64 | 0 | 0 (0) | 768 | 588 | -1 | 0 | 0 | 980 |
| width:64:Oil | 0 | -1 | - | 0 | 0 | 0 | 0 | 146088 | 64 | 0 | 0 (0) | 768 | 575 | -1 | 0 | 0 | 1101 |
| width:64:Acid | 0 | -1 | - | 0 | 0 | 0 | 0 | 119147 | 64 | 0 | 0 (0) | 768 | 573 | -1 | 0 | 0 | 1095 |
| width:64:Mercury | 0 | -1 | - | 0 | 0 | 0 | 0 | 110317 | 64 | 0 | 0 (0) | 768 | 504 | -1 | 0 | 0 | 899 |
| width:33:Water | 0 | -1 | - | 0 | 0 | 0 | 0 | 66272 | 33 | 0 | 0 (0) | 396 | 296 | -1 | 0 | 0 | 271 |
| width:33:Oil | 0 | -1 | - | 0 | 0 | 0 | 0 | 91187 | 33 | 0 | 0 (0) | 396 | 310 | -1 | 0 | 0 | 265 |
| width:33:Acid | 0 | -1 | - | 0 | 0 | 0 | 0 | 143990 | 33 | 0 | 0 (0) | 396 | 302 | -1 | 0 | 0 | 266 |
| width:33:Mercury | 0 | -1 | - | 0 | 0 | 0 | 0 | 148981 | 33 | 0 | 0 (0) | 396 | 274 | -1 | 0 | 0 | 224 |
| width:16:Water | 0 | -1 | - | 0 | 0 | 0 | 0 | 87243 | 16 | 0 | 0 (0) | 192 | 139 | -1 | 0 | 0 | 134 |
| width:16:Oil | 0 | -1 | - | 0 | 0 | 0 | 0 | 113410 | 16 | 0 | 0 (0) | 192 | 122 | -1 | 0 | 0 | 117 |
| width:16:Acid | 0 | -1 | - | 0 | 0 | 0 | 0 | 162009 | 16 | 0 | 0 (0) | 192 | 144 | -1 | 0 | 0 | 119 |
| width:16:Mercury | 0 | -1 | - | 0 | 0 | 0 | 0 | 34565 | 16 | 0 | 0 (0) | 192 | 124 | -1 | 0 | 0 | 98 |

**width**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | 0 | 581 | 0 | 0 | 0 | MOVE_AB 168584, MOVE_BA 172276, SHARE 4628285 | - | 378 | 0 | -1 | 184 | 14 (137) | 302, 3733, 5, 1 | [1243912, 488054, 1] | 0 | -2 |
| width:90:Water | 0 | 114 | 0 | 0 | 0 | MOVE_AB 151815, MOVE_BA 194708, SHARE 1868183 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:90:Oil | 0 | 104 | 0 | 0 | 0 | MOVE_AB 117031, MOVE_BA 158836, SHARE 1856201 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:90:Acid | 0 | 101 | 0 | 0 | 0 | MOVE_AB 140417, MOVE_BA 184594, SHARE 1898312 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:90:Mercury | 0 | 116 | 0 | 0 | 0 | MOVE_AB 40951, MOVE_BA 59498, SHARE 800666 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Water | 0 | 104 | 0 | 0 | 0 | MOVE_AB 122775, MOVE_BA 156367, SHARE 1433711 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Oil | 0 | 87 | 0 | 0 | 0 | MOVE_AB 104212, MOVE_BA 141842, SHARE 1528926 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Acid | 0 | 92 | 0 | 0 | 0 | MOVE_AB 116248, MOVE_BA 152596, SHARE 1486743 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Mercury | 0 | 126 | 0 | 0 | 0 | MOVE_AB 31969, MOVE_BA 45898, SHARE 578789 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Water | 0 | 102 | 0 | 0 | 0 | MOVE_AB 32315, MOVE_BA 41374, SHARE 373208 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Oil | 0 | 77 | 0 | 0 | 0 | MOVE_AB 28113, MOVE_BA 38153, SHARE 408072 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Acid | 0 | 87 | 0 | 0 | 0 | MOVE_AB 30126, MOVE_BA 39186, SHARE 387442 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Mercury | 0 | 109 | 0 | 0 | 0 | MOVE_AB 7267, MOVE_BA 10592, SHARE 139251 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:16:Water | 0 | 92 | 0 | 0 | 0 | MOVE_AB 15502, MOVE_BA 19604, SHARE 176647 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:16:Oil | 0 | 77 | 0 | 0 | 0 | MOVE_AB 13656, MOVE_BA 18922, SHARE 198756 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:16:Acid | 0 | 87 | 0 | 0 | 0 | MOVE_AB 14585, MOVE_BA 18841, SHARE 185447 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:16:Mercury | 0 | 89 | 0 | 0 | 0 | MOVE_AB 3449, MOVE_BA 4691, SHARE 62744 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |

**deep**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| deep:Water | 0 | -1 | - | 0 | 4 | 0 | 40 | 4417456 | 16 | 0 | 0 (0) | 5657 | 5329 | -1 | 0 | 0 | 941 |
| deep:Mercury | 0 | -1 | - | 0 | 0 | 0 | 0 | 132326 | 16 | 0 | 0 (0) | 5833 | 0 | -1 | 0 | 0 | 498 |

**deep**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| deep:Water | 0 | 357 | 0 | 0 | 0 | MOVE_AB 28503, MOVE_BA 35771, SHARE 696674 | - | -1 | 0 | -1 | 49 | 54 (1) | 7, 160, 9, 0 | [1499434, 61582, 24] | 0 | -2 |
| deep:Mercury | 0 | 1281 | 0 | 0 | 0 | MOVE_AB 12701, MOVE_BA 18641, SHARE 147159 | - | 57 | 0 | -1 | 38 | 54 (1) | 1, 160, 8, 0 | [3027304, 81872, 36] | 0 | -2 |

**odd**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| odd:pocket | 0 | 22 | 22 | 0 | 0 | 0 | 0 | 266874 | 12 | 0 | 0 (0) | 300 | 0 | 1 | 0 | 0 | 12 |
| odd:sealed | 0 | 5 | 5 | 0 | 5 | 0 | 0 | 16772 | 6 | 0 | 0 (0) | 204 | 0 | 1 | 0 | 0 | 2 |
| odd:three | 60 | 311 | 251 | 85 | 0 | 0 | 0 | 63708 | 33 | 445737 | 0 (0) | 561 | 0 | 1 | 0 | 0 | 1800 |
| odd:pile | 0 | 37 | 37 | 9 | 0 | 0 | 0 | 15129 | 12 | 0 | 0 (0) | 448 | 0 | 1 | 0 | 0 | 39 |

**odd**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| odd:pocket | 0 | 46 | 0 | 0 | 0 | MOVE_AB 194, MOVE_BA 195, SHARE 2317 | - | 22 | 0 | -1 | - | - | - | - | - | -2 |
| odd:sealed | 0 | 43 | 0 | 0 | 0 | MOVE_AB 15, SHARE 542 | - | 5 | 0 | -1 | - | - | - | - | - | -2 |
| odd:three | 5452 | 5204 | 3 | 0 | 13528 | MOVE_AB 3236, MOVE_BA 3391, SWAP 1282, EXCHANGE 132, SHARE 98991, XSHARE 43388, CHANGE 7473 | - | 311 | 0 | -1 | 66 | 9 (55) | 130, 6499, 6, 1 | [1048576, 599572, 0] | 0 | -1 |
| odd:pile | 2917 | 732 | 0 | 0 | 1633 | MOVE_AB 156, MOVE_BA 188, SWAP 101, EXCHANGE 21, SHARE 2280, XSHARE 5809, CHANGE 891 | - | 37 | 0 | -1 | - | - | - | - | - | 8 |

**flips**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| gen:2:6:8:2 | 15 | 40 | 25 | 32 | 0 | 0 | 0 | 22881 | 11 | 0 | 0 (0) | 233 | 0 | 1 | 0 | 0 | 42 |
| gen:2:6:11:2 | 15 | 80 | 65 | 74 | 0 | 0 | 0 | 27485 | 11 | 0 | 0 (0) | 223 | 0 | 1 | 0 | 0 | 103 |
| gen:2:6:11:4 | 27 | 75 | 48 | 71 | 0 | 0 | 0 | 25098 | 11 | 64194 | 0 (0) | 220 | 0 | 1 | 0 | 0 | 96 |
| fill:7/16 | 10 | 30 | 20 | 0 | 0 | 0 | 0 | 3503 | 7 | 0 | 0 (0) | 99 | 0 | 1 | 0 | 0 | 7 |

**flips**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| gen:2:6:8:2 | 1064 | 870 | 0 | 0 | 1000 | MOVE_AB 843, MOVE_BA 756, SWAP 163, EXCHANGE 38, SHARE 5592, XSHARE 1349, CHANGE 539 | - | 40 | 0 | -1 | 15 | 7 (20) | 13, 155, 9, 6 | [1048576, 38834, 0] | 0 | -1 |
| gen:2:6:11:2 | 1575 | 984 | 0 | 0 | 1198 | MOVE_AB 1791, MOVE_BA 1632, SWAP 219, EXCHANGE 32, SHARE 13932, XSHARE 2143, CHANGE 725 | - | 80 | 0 | -1 | 28 | 8 (28) | 10, 155, 23, 16 | [1048576, 12807, 0] | 0 | -1 |
| gen:2:6:11:4 | 1907 | 1610 | 0 | 0 | 727 | MOVE_AB 1495, MOVE_BA 848, SWAP 203, EXCHANGE 27, SHARE 11195, XSHARE 2376, CHANGE 856 | - | 75 | 0 | -1 | 45 | 16 (36) | 13, 155, 26, 16 | [1048576, 43537, 0] | 0 | -1 |
| fill:7/16 | 0 | 80 | 0 | 0 | 0 | MOVE_AB 24, MOVE_BA 36, SHARE 265 | - | 30 | 0 | -1 | 8 | 5 (7) | 7, 168, 21, 16 | [1032193, 196576, 0] | 0 | -2 |

**order**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| order:a1 | 13 | 37 | 24 | 33 | 0 | 0 | 0 | 13784 | 11 | 0 | 0 (0) | 145 | 0 | 1 | 0 | 0 | 49 |
| order:gen:2:6:13:2 | 15 | -1 | - | -1 | 0 | 0 | 0 | 429029 | 11 | 0 | 87771 (6) | 240 | 117 | -1 | 0 | 0 | 158 |
| order:a3:5 | 13 | 71 | 58 | 64 | 0 | 0 | 0 | 12793 | 11 | 0 | 0 (0) | 124 | 0 | 1 | 0 | 0 | 70 |
| order:fill:11/16 | 10 | -1 | - | 0 | 0 | 0 | 0 | 6548 | 7 | 277846 | 0 (0) | 117 | 0 | -1 | 0 | 0 | 11 |

**order**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| order:a1 | 386 | 924 | 0 | 0 | 913 | MOVE_AB 293, MOVE_BA 202, SWAP 82, EXCHANGE 10, SHARE 2517, XSHARE 621, CHANGE 188 | - | 37 | 0 | -1 | 11 | 7 (29) | 11, 168, 22, 16 | [1048576, 4363, 0] | 0 | -1 |
| order:gen:2:6:13:2 | 1135 | 1798 | 0 | 0 | 1653 | MOVE_AB 1416, MOVE_BA 1023, SWAP 183, EXCHANGE 26, SHARE 10092, XSHARE 1768, CHANGE 501 | - | -1 | 0 | -1 | 18 | 7 (16) | 16, 141, 22, 16 | [1048576, 136036, 0] | 0 | -1 |
| order:a3:5 | 252 | 1104 | 0 | 0 | 2089 | MOVE_AB 474, MOVE_BA 460, SWAP 89, EXCHANGE 31, SHARE 5509, XSHARE 1006, CHANGE 115 | - | 71 | 0 | -1 | 27 | 6 (26) | 9, 168, 20, 16 | [1048576, 67937, 0] | 0 | -1 |
| order:fill:11/16 | 0 | 83 | 0 | 0 | 0 | MOVE_AB 83, MOVE_BA 52, SHARE 316 | - | 27 | 0 | -1 | 3 | 1 (6) | 6, 168, 17, 16 | [901122, 186748, 0] | 0 | -2 |

**outside**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| lay:2:m | 10 | 25 | 15 | 0 | 0 | 0 | 0 | 14364 | 11 | 0 | 0 (0) | 66 | 0 | 1 | 0 | 0 | 3 |
| lay:4:m | 10 | -1 | - | 288 | 0 | 0 | 0 | 96072 | 11 | 0 | 0 (0) | 111 | 59 | -1 | 0 | 0 | 173 |
| lay:6:m | 10 | 24 | 14 | 0 | 0 | 0 | 0 | 18340 | 11 | 0 | 0 (0) | 77 | 0 | 1 | 0 | 0 | 3 |
| t3:1 | 10 | 25 | 15 | 17 | 0 | 0 | 0 | 14423 | 11 | 0 | 0 (0) | 92 | 0 | 1 | 0 | 0 | 4 |
| a1w | 13 | 30 | 17 | 0 | 0 | 0 | 0 | 5885 | 11 | 0 | 0 (0) | 165 | 0 | 1 | 0 | 0 | 7 |
| thin:2:m | 10 | 12 | 2 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 54 | 0 | 1 | 0 | 0 | 0 |
| thin:4:m | 10 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 0 |
| thin:6:m | 10 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 0 |

**outside**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| lay:2:m | 0 | 22 | 0 | 0 | 0 | MOVE_AB 9, MOVE_BA 3, SHARE 1399 | - | 25 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| lay:4:m | 3109 | 944 | 3 | 0 | 11169 | MOVE_AB 3400, MOVE_BA 2910, SWAP 1237, EXCHANGE 42, SHARE 46605, XSHARE 5904, CHANGE 1922 | - | -1 | 0 | -1 | 77 | 3 (53) | 299, 155, 10, 7 | [1048576, 17394, 0] | 0 | -1 |
| lay:6:m | 0 | 25 | 0 | 0 | 0 | MOVE_AB 8, MOVE_BA 5, SHARE 1383 | - | 24 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| t3:1 | 16 | 201 | 0 | 0 | 211 | MOVE_AB 78, MOVE_BA 15, SWAP 12, SHARE 1712, XSHARE 34, CHANGE 6 | - | 25 | 0 | -1 | 1 | 1 (19) | 17, 150, 7, 6 | [1048576, 1154, 0] | 0 | -1 |
| a1w | 0 | 94 | 0 | 0 | 0 | MOVE_AB 246, MOVE_BA 198, SHARE 1527 | - | 30 | 0 | -1 | 5 | 2 (16) | 11, 168, 21, 16 | [1045010, 103748, 0] | 0 | -2 |
| thin:2:m | 0 | 7 | 0 | 0 | 0 | - | - | 12 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| thin:4:m | 0 | 11 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| thin:6:m | 0 | 13 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |

**heap**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| heap:Mercury | 0 | 5 | 5 | 0 | 0 | 0 | 0 | 15242 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 2 |
| heap:Water | 0 | 13 | 13 | 0 | 0 | 0 | 0 | 18078 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 4 |
| heap:Acid | 0 | 17 | 17 | 0 | 0 | 0 | 0 | 18588 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 6 |
| heap:Oil | 0 | 32 | 32 | 0 | 0 | 0 | 0 | 19398 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 11 |

**heap**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| heap:Mercury | 0 | 33 | 0 | 0 | 0 | SHARE 439 | - | 5 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| heap:Water | 0 | 33 | 0 | 0 | 0 | SHARE 1268 | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| heap:Acid | 0 | 33 | 0 | 0 | 0 | SHARE 1813 | - | 17 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| heap:Oil | 0 | 33 | 0 | 0 | 0 | SHARE 3452 | - | 32 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |

**slack**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| slack | 0 | -1 | - | 0 | 0 | 0 | 0 | 201930 | 12 | 0 | 0 (0) | 2645 | 8 | -1 | 0 | 0 | 212 |

**slack**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| slack | 0 | 97 | 0 | 0 | 0 | MOVE_AB 547, MOVE_BA 819, SHARE 13469 | - | -1 | 0 | -1 | 6 | 2 (10) | 3, 140, 8, 7 | [1049553, 2029, 0] | 0 | -2 |

**motion**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| motion:bubble | 3 | 14 | 11 | 0 | 0 | 0 | 0 | 16530 | 11 | 0 | 0 (0) | 64 | 0 | 1 | 0 | 0 | 1 |
| motion:wash | 10 | 24 | 14 | 0 | 0 | 0 | 0 | 6631 | 5 | 153177 | 0 (0) | 78 | 0 | 1 | 0 | 0 | 3 |

**motion**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| motion:bubble | 0 | 50 | 0 | 0 | 0 | MOVE_AB 6, MOVE_BA 12, SHARE 292 | - | 14 | 0 | -1 | 1 | 1 (7) | - | [1048576, 15773, 0] | 0 | -2 |
| motion:wash | 1 | 112 | 0 | 0 | 0 | MOVE_AB 57, MOVE_BA 26, SWAP 1, SHARE 354 | - | 24 | 0 | -1 | 10 | 9 (14) | 9, 151, 21, 16 | [1045843, 47085, 0] | 0 | -2 |

**eruption**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| eruption:water | 0 | -1 | - | -1 | - | - | - | - | - | - | - | - | - | -1 | 0 | 0 | 0 |
| eruption:mercury | 0 | -1 | - | -1 | - | - | - | - | - | - | - | - | - | -1 | 0 | 0 | 0 |

**trap**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| trap | 0 | 2 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 (0) | 8 | 0 | 1 | 0 | 0 | 0 |

**trap**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| trap | 0 | 6 | 0 | 0 | 0 | SHARE 1 | - | 2 | 0 | -1 | - | - | - | - | - | -2 |

**sliver**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sliver:8:1 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 13 |
| sliver:8:7 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 0 |
| sliver:8:50 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 0 |
| sliver:8:313 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 0 |
| sliver:16:1 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 9 |
| sliver:16:7 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 3 |
| sliver:16:50 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 0 |
| sliver:16:313 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 0 |
| sliver:33:1 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 3 |
| sliver:33:7 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 1 |
| sliver:33:50 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 0 |
| sliver:33:313 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 0 |

**sliver**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sliver:8:1 | 0 | 673 | 537 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:8:7 | 0 | 673 | 16 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:8:50 | 0 | 672 | 1 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:8:313 | 0 | 147 | 0 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:1 | 0 | 673 | 433 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:7 | 0 | 673 | 153 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:50 | 0 | 672 | 1 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:313 | 0 | 147 | 0 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:1 | 0 | 673 | 112 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:7 | 0 | 673 | 41 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:50 | 0 | 672 | 1 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:313 | 0 | 147 | 0 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |


### Arm M2: every scene

The gates of the arm: `logs/m2/gates.log`.

| set | logs | scenes | wall seconds (the probe's own, summed over its processes) |
| --- | --- | --- | --- |
| pours2 | `logs/m2/pours2__*.log` (2) | 2 | 1945 |
| pours | `logs/m2/pours.log` | 2 | 528 |
| family | `logs/m2/family.log` | 58 | 1600 |
| game | `logs/m2/game.log` | 6 | 669 |
| sink | `logs/m2/sink__*.log` (9) | 9 | 2398 |
| width | `logs/m2/width__*.log` (17) | 17 | 22930 |
| deep | `logs/m2/deep.log` | 2 | 1113 |
| odd | `logs/m2/odd.log` | 4 | 591 |
| flips | `logs/m2/flips.log` | 4 | 138 |
| order | `logs/m2/order.log` | 4 | 127 |
| outside | `logs/m2/outside.log` | 8 | 88 |
| heap | `logs/m2/heap.log` | 4 | 17 |
| slack | `logs/m2/slack.log` | 1 | 192 |
| motion | `logs/m2/motion.log` | 2 | 3 |
| eruption | `logs/m2/eruption.log` | 2 | 0 |
| trap | `logs/m2/trap.log` | 1 | 0 |
| sliver | `logs/m2/sliver.log` | 12 | 34 |

**pours2**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour2:wm | 158 | 253 | 95 | 194 | 0 | 0 | 0 | 44050 | 45 | 0 | 0 (0) | 1130 | 0 | 1 | 0 | 0 | 947 |
| pour2:mw | 169 | 228 | 59 | 195 | 0 | 0 | 0 | 50545 | 45 | 0 | 0 (0) | 1373 | 0 | 1 | 0 | 0 | 998 |

**pours2**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour2:wm | 6786 | 2425 | 7 | 0 | 9462 | MOVE_AB 20402, MOVE_BA 10183, SWAP 1581, EXCHANGE 405, SHARE 88957, XSHARE 18287, CHANGE 4307 | [7296, 1609, 0, 21] | 253 | 0 | -1 | 108 | 19 (169) | 153, 6570, 15, 10 | [1048576, 83458, 0] | 0 | -1 |
| pour2:mw | 4684 | 1794 | 11 | 0 | 27332 | MOVE_AB 28799, MOVE_BA 18819, SWAP 2367, EXCHANGE 265, SHARE 125811, XSHARE 11846, CHANGE 2105 | [4574, 2444, 0, 23] | 228 | 0 | -1 | 72 | 15 (165) | 165, 6664, 15, 8 | [1048576, 593020, 0] | 0 | -1 |

**pours**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour:Mercury | 60 | 96 | 36 | 0 | 0 | 0 | 0 | 56402 | 33 | 0 | 0 (0) | 671 | 0 | 1 | 0 | 0 | 252 |
| pour:Water | 60 | 107 | 47 | 0 | 0 | 0 | 0 | 55614 | 33 | 0 | 0 (0) | 702 | 0 | 1 | 0 | 0 | 276 |

**pours**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour:Mercury | 0 | 197 | 0 | 0 | 0 | MOVE_AB 8215, MOVE_BA 2779, SHARE 17407 | - | 96 | 0 | -1 | 34 | 7 (51) | 51, 6665, 18, 14 | [1048576, 596296, 0] | 0 | -2 |
| pour:Water | 0 | 154 | 0 | 0 | 0 | MOVE_AB 4900, MOVE_BA 3066, SHARE 23086 | - | 107 | 0 | -1 | 17 | 5 (83) | 75, 6481, 4, 2 | [1049390, 0, 0] | 0 | -2 |

**family**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fill:6/16 | 10 | 29 | 19 | 0 | 0 | 0 | 0 | 684 | 7 | 65536 | 0 (0) | 83 | 0 | 1 | 0 | 0 | 4 |
| fill:7/16 | 10 | 30 | 20 | 0 | 0 | 0 | 0 | 3503 | 7 | 0 | 0 (0) | 99 | 0 | 1 | 0 | 0 | 4 |
| fill:8/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 2433 | 7 | 0 | 0 (0) | 98 | 0 | 1 | 0 | 0 | 3 |
| fill:9/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 10421 | 7 | 199216 | 0 (0) | 110 | 0 | 1 | 0 | 0 | 4 |
| fill:10/16 | 10 | 28 | 18 | 0 | 0 | 0 | 0 | 8427 | 7 | 260378 | 0 (0) | 115 | 0 | 1 | 0 | 0 | 4 |
| fill:11/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 6548 | 7 | 277846 | 0 (0) | 117 | 0 | 1 | 0 | 0 | 4 |
| fill:12/16 | 10 | 29 | 19 | 0 | 0 | 0 | 0 | 10145 | 7 | 333752 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 4 |
| fill:13/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 7301 | 7 | 315154 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 4 |
| fill:14/16 | 10 | 29 | 19 | 0 | 0 | 0 | 0 | 7207 | 7 | 314820 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 4 |
| fill:15/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 6074 | 7 | 325179 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 4 |
| fill:16/16 | 10 | 26 | 16 | 0 | 0 | 0 | 0 | 10589 | 7 | 297290 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 4 |
| a1 | 13 | 31 | 18 | 27 | 0 | 0 | 0 | 14619 | 11 | 0 | 0 (0) | 153 | 0 | 1 | 0 | 0 | 10 |
| a3:0 | 13 | 29 | 16 | 20 | 0 | 0 | 0 | 13723 | 11 | 0 | 0 (0) | 123 | 0 | 1 | 0 | 0 | 9 |
| a3:1 | 43 | 61 | 18 | 55 | 0 | 0 | 0 | 4996 | 11 | 0 | 0 (0) | 130 | 0 | 1 | 0 | 0 | 20 |
| a3:2 | 43 | 57 | 14 | 49 | 0 | 0 | 0 | 12101 | 11 | 0 | 0 (0) | 122 | 0 | 1 | 0 | 0 | 15 |
| a3:3 | 19 | 105 | 86 | 35 | 0 | 0 | 0 | 9552 | 11 | 0 | 0 (0) | 170 | 0 | 1 | 0 | 0 | 47 |
| a3:4 | 25 | 150 | 125 | 53 | 0 | 0 | 0 | 16061 | 11 | 0 | 0 (0) | 198 | 0 | 1 | 0 | 0 | 77 |
| a3:5 | 13 | 36 | 23 | 27 | 0 | 0 | 0 | 13958 | 11 | 0 | 0 (0) | 136 | 0 | 1 | 0 | 0 | 9 |
| a5 | 19 | 40 | 21 | 30 | 0 | 0 | 0 | 540526 | 11 | 0 | 0 (0) | 291 | 0 | 1 | 0 | 0 | 28 |
| a7 | 10 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 0 |
| a8 | 41 | 78 | 37 | 55 | 0 | 0 | 0 | 60537 | 11 | 0 | 0 (0) | 151 | 0 | 1 | 0 | 0 | 16 |
| a6 | 130 | 149 | 19 | 142 | 0 | 0 | 0 | 6024 | 11 | 0 | 0 (0) | 181 | 0 | 1 | 0 | 0 | 19 |
| gen:1:3:8:2 | 9 | 28 | 19 | 23 | 0 | 0 | 0 | 12134 | 11 | 0 | 0 (0) | 112 | 0 | 1 | 0 | 0 | 7 |
| gen:1:3:8:4 | 15 | 32 | 17 | 27 | 0 | 0 | 0 | 14172 | 11 | 0 | 0 (0) | 112 | 0 | 1 | 0 | 0 | 8 |
| gen:1:3:11:2 | 9 | 26 | 17 | 19 | 0 | 0 | 0 | 10143 | 11 | 43691 | 0 (0) | 116 | 0 | 1 | 0 | 0 | 6 |
| gen:1:3:11:4 | 15 | 35 | 20 | 29 | 0 | 0 | 0 | 13967 | 11 | 21845 | 0 (0) | 116 | 0 | 1 | 0 | 0 | 9 |
| gen:1:3:13:2 | 9 | 28 | 19 | 21 | 0 | 0 | 0 | 15144 | 11 | 0 | 0 (0) | 107 | 0 | 1 | 0 | 0 | 6 |
| gen:1:3:13:4 | 15 | 34 | 19 | 23 | 0 | 0 | 0 | 11945 | 11 | 0 | 0 (0) | 113 | 0 | 1 | 0 | 0 | 10 |
| gen:1:6:8:2 | 15 | 87 | 72 | 37 | 0 | 0 | 0 | 6774 | 11 | 0 | 0 (0) | 159 | 0 | 1 | 0 | 0 | 42 |
| gen:1:6:8:4 | 27 | 79 | 52 | 37 | 0 | 0 | 0 | 7500 | 11 | 0 | 0 (0) | 165 | 0 | 1 | 0 | 0 | 35 |
| gen:1:6:11:2 | 15 | 117 | 102 | 33 | 0 | 0 | 0 | 10932 | 11 | 40960 | 0 (0) | 149 | 0 | 1 | 0 | 0 | 45 |
| gen:1:6:11:4 | 27 | 106 | 79 | 42 | 0 | 0 | 0 | 4556 | 11 | 21845 | 0 (0) | 149 | 0 | 1 | 0 | 0 | 34 |
| gen:1:6:13:2 | 15 | 83 | 68 | 30 | 0 | 0 | 0 | 12743 | 11 | 0 | 0 (0) | 144 | 0 | 1 | 0 | 0 | 27 |
| gen:1:6:13:4 | 27 | 70 | 43 | 39 | 0 | 0 | 0 | 10344 | 11 | 0 | 0 (0) | 144 | 0 | 1 | 0 | 0 | 21 |
| gen:1:11:8:2 | 25 | 150 | 125 | 53 | 0 | 0 | 0 | 16061 | 11 | 0 | 0 (0) | 198 | 0 | 1 | 0 | 0 | 70 |
| gen:1:11:8:4 | 47 | 110 | 63 | 62 | 0 | 0 | 0 | 14034 | 11 | 0 | 0 (0) | 220 | 0 | 1 | 0 | 0 | 53 |
| gen:1:11:11:2 | 25 | 75 | 50 | 40 | 0 | 0 | 0 | 27414 | 11 | 40960 | 0 (0) | 188 | 0 | 1 | 0 | 0 | 33 |
| gen:1:11:11:4 | 47 | 91 | 44 | 60 | 0 | 0 | 0 | 18421 | 11 | 46931 | 0 (0) | 214 | 0 | 1 | 0 | 0 | 41 |
| gen:1:11:13:2 | 25 | 141 | 116 | 45 | 0 | 0 | 0 | 32646 | 11 | 0 | 0 (0) | 183 | 0 | 1 | 0 | 0 | 65 |
| gen:1:11:13:4 | 47 | 148 | 101 | 60 | 0 | 0 | 0 | 24363 | 11 | 0 | 0 (0) | 198 | 0 | 1 | 0 | 0 | 55 |
| gen:2:3:8:2 | 9 | 24 | 15 | 22 | 0 | 0 | 0 | 15653 | 11 | 0 | 0 (0) | 184 | 0 | 1 | 0 | 0 | 7 |
| gen:2:3:8:4 | 15 | 33 | 18 | 28 | 0 | 0 | 0 | 28832 | 11 | 0 | 0 (0) | 195 | 0 | 1 | 0 | 0 | 12 |
| gen:2:3:11:2 | 9 | 27 | 18 | 18 | 0 | 0 | 0 | 18474 | 11 | 0 | 0 (0) | 183 | 0 | 1 | 0 | 0 | 9 |
| gen:2:3:11:4 | 15 | 30 | 15 | 25 | 0 | 0 | 0 | 41408 | 11 | 0 | 0 (0) | 182 | 0 | 1 | 0 | 0 | 10 |
| gen:2:3:13:2 | 9 | 29 | 20 | 22 | 0 | 0 | 0 | 18125 | 11 | 0 | 0 (0) | 183 | 0 | 1 | 0 | 0 | 9 |
| gen:2:3:13:4 | 15 | 35 | 20 | 26 | 0 | 0 | 0 | 17928 | 11 | 0 | 0 (0) | 179 | 0 | 1 | 0 | 0 | 11 |
| gen:2:6:8:2 | 15 | 60 | 45 | 46 | 0 | 0 | 0 | 11857 | 11 | 0 | 0 (0) | 232 | 0 | 1 | 0 | 0 | 27 |
| gen:2:6:8:4 | 27 | 107 | 80 | 47 | 0 | 0 | 0 | 3826 | 11 | 63000 | 0 (0) | 238 | 0 | 1 | 0 | 0 | 53 |
| gen:2:6:11:2 | 15 | 118 | 103 | 28 | 0 | 0 | 0 | 10990 | 11 | 0 | 0 (0) | 226 | 0 | 1 | 0 | 0 | 53 |
| gen:2:6:11:4 | 27 | 55 | 28 | 48 | 0 | 0 | 0 | 22139 | 11 | 46650 | 0 (0) | 240 | 0 | 1 | 0 | 0 | 33 |
| gen:2:6:13:2 | 15 | 112 | 97 | 59 | 0 | 0 | 0 | 9250 | 11 | 0 | 0 (0) | 199 | 0 | 1 | 0 | 0 | 45 |
| gen:2:6:13:4 | 27 | 202 | 175 | 122 | 0 | 0 | 0 | 12891 | 11 | 0 | 0 (0) | 199 | 0 | 1 | 0 | 0 | 79 |
| gen:2:11:8:2 | 25 | 109 | 84 | 38 | 0 | 0 | 0 | 8192 | 11 | 95845 | 0 (0) | 299 | 0 | 1 | 0 | 0 | 67 |
| gen:2:11:8:4 | 47 | 86 | 39 | 76 | 0 | 0 | 0 | 17553 | 12 | 0 | 0 (0) | 279 | 0 | 1 | 0 | 0 | 62 |
| gen:2:11:11:2 | 25 | 70 | 45 | 51 | 0 | 0 | 0 | 23665 | 12 | 0 | 0 (0) | 274 | 0 | 1 | 0 | 0 | 43 |
| gen:2:11:11:4 | 47 | 94 | 47 | 68 | 0 | 0 | 0 | 26046 | 12 | 0 | 0 (0) | 292 | 0 | 1 | 0 | 0 | 66 |
| gen:2:11:13:2 | 25 | 72 | 47 | 39 | 0 | 0 | 0 | 35885 | 12 | 0 | 0 (0) | 282 | 0 | 1 | 0 | 0 | 39 |
| gen:2:11:13:4 | 47 | 140 | 93 | 55 | 0 | 0 | 0 | 17559 | 12 | 0 | 0 (0) | 298 | 0 | 1 | 0 | 0 | 84 |

**family**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fill:6/16 | 0 | 65 | 0 | 0 | 0 | MOVE_AB 13, MOVE_BA 35, SHARE 147 | - | 29 | 0 | -1 | 10 | 6 (7) | 7, 168, 22, 16 | [1048576, 196576, 0] | 0 | -2 |
| fill:7/16 | 0 | 80 | 0 | 0 | 0 | MOVE_AB 24, MOVE_BA 36, SHARE 265 | - | 30 | 0 | -1 | 8 | 5 (7) | 7, 168, 21, 16 | [1032193, 196576, 0] | 0 | -2 |
| fill:8/16 | 0 | 69 | 0 | 0 | 0 | MOVE_AB 18, MOVE_BA 32, SHARE 169 | - | 27 | 0 | -1 | 11 | 5 (7) | 7, 168, 21, 16 | [917505, 180196, 0] | 0 | -2 |
| fill:9/16 | 0 | 78 | 0 | 0 | 0 | MOVE_AB 57, MOVE_BA 41, SHARE 231 | - | 27 | 0 | -1 | 7 | 4 (6) | 6, 168, 20, 16 | [1032192, 180196, 0] | 0 | -2 |
| fill:10/16 | 0 | 77 | 0 | 0 | 0 | MOVE_AB 135, MOVE_BA 56, SHARE 421 | - | 28 | 0 | -1 | 4 | 2 (7) | 7, 168, 18, 16 | [873816, 196576, 0] | 0 | -2 |
| fill:11/16 | 0 | 83 | 0 | 0 | 0 | MOVE_AB 83, MOVE_BA 52, SHARE 316 | - | 27 | 0 | -1 | 3 | 1 (6) | 6, 168, 17, 16 | [901122, 186748, 0] | 0 | -2 |
| fill:12/16 | 0 | 116 | 0 | 0 | 0 | MOVE_AB 116, MOVE_BA 53, SHARE 310 | - | 29 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:13/16 | 0 | 93 | 0 | 0 | 0 | MOVE_AB 146, MOVE_BA 66, SHARE 393 | - | 27 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:14/16 | 0 | 114 | 0 | 0 | 0 | MOVE_AB 111, MOVE_BA 57, SHARE 475 | - | 29 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:15/16 | 0 | 94 | 0 | 0 | 0 | MOVE_AB 100, MOVE_BA 51, SHARE 330 | - | 27 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:16/16 | 0 | 94 | 0 | 0 | 0 | MOVE_AB 96, MOVE_BA 42, SHARE 328 | - | 26 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| a1 | 255 | 837 | 0 | 0 | 739 | MOVE_AB 208, MOVE_BA 169, SWAP 84, EXCHANGE 11, SHARE 1868, XSHARE 395, CHANGE 145 | - | 31 | 0 | -1 | 13 | 8 (25) | 12, 168, 22, 16 | [1048576, 6516, 0] | 0 | 9 |
| a3:0 | 235 | 894 | 0 | 0 | 715 | MOVE_AB 197, MOVE_BA 161, SWAP 69, EXCHANGE 19, SHARE 2338, XSHARE 440, CHANGE 143 | - | 29 | 0 | -1 | 14 | 7 (15) | 14, 136, 24, 16 | [1048576, 38072, 0] | 0 | -1 |
| a3:1 | 626 | 729 | 0 | 0 | 611 | MOVE_AB 609, MOVE_BA 396, SWAP 101, EXCHANGE 11, SHARE 5871, XSHARE 787, CHANGE 254 | - | 61 | 0 | -1 | 50 | 13 (39) | 4, 56, 7, 1 | [1048576, 173643, 0] | 0 | -1 |
| a3:2 | 310 | 620 | 0 | 0 | 1212 | MOVE_AB 272, MOVE_BA 368, SWAP 108, EXCHANGE 10, SHARE 5367, XSHARE 1045, CHANGE 200 | - | 57 | 0 | -1 | 44 | 12 (21) | 4, 120, 12, 1 | [1048576, 42001, 0] | 0 | 8 |
| a3:3 | 485 | 1276 | 0 | 0 | 867 | MOVE_AB 701, MOVE_BA 519, SWAP 121, EXCHANGE 16, SHARE 5079, XSHARE 807, CHANGE 251 | - | 105 | 0 | -1 | 24 | 11 (31) | 12, 168, 22, 16 | [1048576, 20923, 0] | 0 | 8 |
| a3:4 | 786 | 1426 | 0 | 0 | 2197 | MOVE_AB 1565, MOVE_BA 911, SWAP 220, EXCHANGE 53, SHARE 5974, XSHARE 1472, CHANGE 521 | - | 150 | 0 | -1 | 36 | 12 (45) | 45, 150, 23, 13 | [1048576, 35721, 0] | 0 | 8 |
| a3:5 | 125 | 1680 | 0 | 0 | 207 | MOVE_AB 160, MOVE_BA 118, SWAP 34, EXCHANGE 7, SHARE 1750, XSHARE 218, CHANGE 45 | - | 36 | 0 | -1 | 12 | 5 (10) | 10, 168, 21, 16 | [961196, 180196, 0] | 0 | 9 |
| a5 | 1141 | 1274 | 0 | 0 | 533 | MOVE_AB 914, MOVE_BA 736, SWAP 179, EXCHANGE 28, SHARE 5261, XSHARE 1295, CHANGE 566 | - | 40 | 0 | -1 | 14 | 9 (25) | 20, 136, 20, 16 | [1095726, 107663, 0] | 0 | 7 |
| a7 | 0 | 11 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| a8 | 247 | 1120 | 0 | 0 | 372 | MOVE_AB 377, MOVE_BA 344, SWAP 62, EXCHANGE 8, SHARE 4195, XSHARE 535, CHANGE 113 | - | 78 | 0 | -1 | 5 | 6 (51) | 47, 134, 9, 6 | [1048576, 31698, 0] | 0 | 8 |
| a6 | 249 | 1176 | 0 | 0 | 181 | MOVE_AB 797, MOVE_BA 263, SWAP 81, EXCHANGE 21, SHARE 2383, XSHARE 406, CHANGE 199 | - | 149 | 0 | -1 | 40 | 10 (141) | 139, 149, 23, 16 | [1048576, 11191, 0] | 0 | 8 |
| gen:1:3:8:2 | 255 | 905 | 0 | 0 | 96 | MOVE_AB 195, MOVE_BA 127, SWAP 41, EXCHANGE 13, SHARE 1645, XSHARE 351, CHANGE 131 | - | 28 | 0 | -1 | 7 | 11 (22) | 12, 168, 22, 16 | [1048576, 8528, 0] | 0 | -1 |
| gen:1:3:8:4 | 357 | 731 | 0 | 0 | 228 | MOVE_AB 295, MOVE_BA 186, SWAP 57, EXCHANGE 11, SHARE 2110, XSHARE 455, CHANGE 157 | - | 32 | 0 | -1 | 19 | 13 (27) | 10, 168, 25, 16 | [1048576, 4279, 0] | 0 | 8 |
| gen:1:3:11:2 | 193 | 1137 | 0 | 0 | 157 | MOVE_AB 162, MOVE_BA 122, SWAP 53, EXCHANGE 11, SHARE 1413, XSHARE 357, CHANGE 110 | - | 26 | 0 | -1 | 7 | 8 (17) | 12, 153, 20, 16 | [1141959, 43661, 0] | 0 | -1 |
| gen:1:3:11:4 | 305 | 970 | 0 | 0 | 235 | MOVE_AB 186, MOVE_BA 151, SWAP 36, EXCHANGE 5, SHARE 2293, XSHARE 526, CHANGE 177 | - | 35 | 0 | -1 | 19 | 13 (28) | 16, 155, 25, 16 | [1048576, 9038, 0] | 0 | -1 |
| gen:1:3:13:2 | 196 | 1362 | 0 | 0 | 816 | MOVE_AB 119, MOVE_BA 230, SWAP 79, EXCHANGE 10, SHARE 1878, XSHARE 317, CHANGE 108 | - | 28 | 0 | -1 | 8 | 4 (10) | 10, 155, 22, 16 | [1048576, 180196, 0] | 0 | -1 |
| gen:1:3:13:4 | 165 | 459 | 0 | 0 | 1109 | MOVE_AB 86, MOVE_BA 240, SWAP 63, EXCHANGE 2, SHARE 1887, XSHARE 277, CHANGE 107 | - | 34 | 0 | -1 | 13 | 11 (12) | 8, 141, 26, 16 | [1048576, 180196, 0] | 0 | 8 |
| gen:1:6:8:2 | 472 | 1401 | 0 | 0 | 1352 | MOVE_AB 602, MOVE_BA 390, SWAP 131, EXCHANGE 21, SHARE 3689, XSHARE 986, CHANGE 290 | - | 87 | 0 | -1 | 21 | 5 (17) | 12, 168, 22, 16 | [1048576, 162509, 0] | 0 | 8 |
| gen:1:6:8:4 | 438 | 890 | 0 | 0 | 557 | MOVE_AB 600, MOVE_BA 295, SWAP 90, EXCHANGE 15, SHARE 3096, XSHARE 604, CHANGE 200 | - | 79 | 0 | -1 | 34 | 15 (26) | 23, 168, 28, 16 | [1048576, 180196, 0] | 0 | 8 |
| gen:1:6:11:2 | 389 | 1277 | 0 | 0 | 407 | MOVE_AB 428, MOVE_BA 284, SWAP 88, EXCHANGE 16, SHARE 3059, XSHARE 720, CHANGE 287 | - | 117 | 0 | -1 | 15 | 9 (27) | 15, 168, 23, 16 | [1048576, 25815, 0] | 0 | 8 |
| gen:1:6:11:4 | 641 | 654 | 0 | 0 | 511 | MOVE_AB 602, MOVE_BA 418, SWAP 102, EXCHANGE 15, SHARE 3964, XSHARE 765, CHANGE 271 | - | 106 | 0 | -1 | 34 | 16 (23) | 23, 155, 29, 16 | [1048576, 196576, 0] | 0 | 8 |
| gen:1:6:13:2 | 358 | 1042 | 0 | 0 | 499 | MOVE_AB 302, MOVE_BA 410, SWAP 98, EXCHANGE 13, SHARE 3051, XSHARE 612, CHANGE 195 | - | 83 | 0 | -1 | 14 | 9 (27) | 10, 155, 22, 16 | [1048576, 34674, 0] | 0 | 8 |
| gen:1:6:13:4 | 456 | 735 | 0 | 0 | 1313 | MOVE_AB 280, MOVE_BA 464, SWAP 120, EXCHANGE 9, SHARE 3159, XSHARE 687, CHANGE 225 | - | 70 | 0 | -1 | 29 | 13 (24) | 24, 155, 27, 16 | [1048576, 180196, 0] | 0 | 8 |
| gen:1:11:8:2 | 786 | 1426 | 0 | 0 | 2197 | MOVE_AB 1565, MOVE_BA 911, SWAP 220, EXCHANGE 53, SHARE 5974, XSHARE 1472, CHANGE 521 | - | 150 | 0 | -1 | 36 | 12 (45) | 45, 150, 23, 13 | [1048576, 35721, 0] | 0 | 8 |
| gen:1:11:8:4 | 926 | 1475 | 0 | 0 | 2385 | MOVE_AB 1905, MOVE_BA 761, SWAP 259, EXCHANGE 40, SHARE 6154, XSHARE 1312, CHANGE 419 | - | 110 | 0 | -1 | 56 | 17 (32) | 23, 168, 28, 16 | [1048576, 170368, 0] | 0 | 8 |
| gen:1:11:11:2 | 710 | 1298 | 0 | 0 | 628 | MOVE_AB 1149, MOVE_BA 535, SWAP 215, EXCHANGE 35, SHARE 5245, XSHARE 1135, CHANGE 438 | - | 75 | 0 | -1 | 30 | 11 (35) | 15, 168, 23, 16 | [1048576, 32256, 0] | 0 | 8 |
| gen:1:11:11:4 | 1085 | 1238 | 0 | 0 | 3097 | MOVE_AB 1789, MOVE_BA 772, SWAP 350, EXCHANGE 48, SHARE 6510, XSHARE 1397, CHANGE 521 | - | 91 | 0 | -1 | 54 | 19 (50) | 44, 168, 32, 16 | [1048576, 83129, 0] | 0 | 8 |
| gen:1:11:13:2 | 474 | 1897 | 1 | 0 | 948 | MOVE_AB 965, MOVE_BA 601, SWAP 135, EXCHANGE 21, SHARE 6016, XSHARE 964, CHANGE 296 | - | 141 | 0 | -1 | 36 | 14 (34) | 23, 155, 24, 16 | [1048576, 72953, 0] | 0 | 8 |
| gen:1:11:13:4 | 751 | 785 | 0 | 0 | 2621 | MOVE_AB 1220, MOVE_BA 994, SWAP 175, EXCHANGE 20, SHARE 8385, XSHARE 1454, CHANGE 458 | - | 148 | 0 | -1 | 57 | 18 (32) | 45, 155, 29, 16 | [1048576, 180196, 0] | 0 | 8 |
| gen:2:3:8:2 | 575 | 1362 | 1 | 0 | 155 | MOVE_AB 231, MOVE_BA 189, SWAP 51, EXCHANGE 8, SHARE 1936, XSHARE 747, CHANGE 262 | - | 24 | 0 | -1 | 7 | 13 (16) | 16, 133, 15, 12 | [1048576, 12925, 0] | 0 | -1 |
| gen:2:3:8:4 | 901 | 744 | 0 | 0 | 229 | MOVE_AB 545, MOVE_BA 354, SWAP 81, EXCHANGE 6, SHARE 3963, XSHARE 960, CHANGE 318 | - | 33 | 0 | -1 | 19 | 10 (24) | 11, 168, 23, 16 | [1048576, 33614, 0] | 0 | -1 |
| gen:2:3:11:2 | 584 | 540 | 0 | 0 | 155 | MOVE_AB 310, MOVE_BA 178, SWAP 40, EXCHANGE 6, SHARE 2372, XSHARE 841, CHANGE 329 | - | 27 | 0 | -1 | 7 | 5 (17) | 17, 139, 13, 9 | [1048576, 16088, 0] | 0 | -1 |
| gen:2:3:11:4 | 641 | 776 | 0 | 0 | 83 | MOVE_AB 463, MOVE_BA 299, SWAP 52, EXCHANGE 9, SHARE 3021, XSHARE 646, CHANGE 306 | - | 30 | 0 | -1 | 12 | 13 (23) | 13, 155, 25, 16 | [1048576, 4078, 0] | 0 | -1 |
| gen:2:3:13:2 | 437 | 844 | 0 | 0 | 153 | MOVE_AB 207, MOVE_BA 230, SWAP 41, EXCHANGE 14, SHARE 3125, XSHARE 557, CHANGE 246 | - | 29 | 0 | -1 | 5 | 8 (21) | 12, 141, 21, 16 | [1048576, 4294, 0] | 0 | -1 |
| gen:2:3:13:4 | 547 | 890 | 0 | 0 | 170 | MOVE_AB 260, MOVE_BA 291, SWAP 45, EXCHANGE 3, SHARE 4013, XSHARE 667, CHANGE 311 | - | 35 | 0 | -1 | 15 | 11 (20) | 10, 141, 24, 16 | [1048576, 98930, 0] | 0 | -1 |
| gen:2:6:8:2 | 1091 | 1389 | 0 | 0 | 736 | MOVE_AB 790, MOVE_BA 603, SWAP 147, EXCHANGE 28, SHARE 4638, XSHARE 1324, CHANGE 484 | - | 60 | 0 | -1 | 16 | 14 (23) | 12, 168, 19, 16 | [1048576, 13246, 0] | 0 | 7 |
| gen:2:6:8:4 | 1513 | 1464 | 0 | 0 | 1550 | MOVE_AB 1609, MOVE_BA 930, SWAP 206, EXCHANGE 21, SHARE 7796, XSHARE 1733, CHANGE 663 | - | 107 | 0 | -1 | 34 | 15 (32) | 21, 168, 25, 16 | [1048576, 18248, 0] | 0 | 8 |
| gen:2:6:11:2 | 1034 | 3514 | 0 | 0 | 1203 | MOVE_AB 572, MOVE_BA 449, SWAP 180, EXCHANGE 18, SHARE 4980, XSHARE 1381, CHANGE 588 | - | 118 | 0 | -1 | 18 | 13 (20) | 16, 154, 19, 16 | [1048576, 55184, 0] | 0 | -1 |
| gen:2:6:11:4 | 1501 | 1408 | 0 | 0 | 405 | MOVE_AB 1348, MOVE_BA 651, SWAP 127, EXCHANGE 30, SHARE 7126, XSHARE 1423, CHANGE 625 | - | 55 | 0 | -1 | 29 | 17 (45) | 13, 155, 25, 16 | [1048576, 17536, 0] | 0 | -1 |
| gen:2:6:13:2 | 1072 | 1073 | 1 | 0 | 871 | MOVE_AB 596, MOVE_BA 543, SWAP 158, EXCHANGE 17, SHARE 7128, XSHARE 1461, CHANGE 631 | - | 112 | 0 | -1 | 24 | 9 (30) | 17, 125, 21, 16 | [1048576, 30831, 0] | 0 | 7 |
| gen:2:6:13:4 | 1332 | 946 | 0 | 0 | 1008 | MOVE_AB 1339, MOVE_BA 1025, SWAP 168, EXCHANGE 25, SHARE 9348, XSHARE 1640, CHANGE 640 | - | 202 | 0 | -1 | 43 | 12 (20) | 20, 141, 26, 16 | [1048576, 170368, 0] | 0 | 7 |
| gen:2:11:8:2 | 1566 | 1404 | 0 | 0 | 780 | MOVE_AB 1197, MOVE_BA 1055, SWAP 225, EXCHANGE 43, SHARE 6676, XSHARE 1989, CHANGE 691 | - | 109 | 0 | -1 | 31 | 9 (29) | 25, 122, 22, 16 | [1048576, 55455, 0] | 0 | 8 |
| gen:2:11:8:4 | 3264 | 2193 | 1 | 0 | 3271 | MOVE_AB 3840, MOVE_BA 2208, SWAP 492, EXCHANGE 92, SHARE 15440, XSHARE 3905, CHANGE 1421 | - | 86 | 0 | -1 | 69 | 19 (39) | 21, 168, 25, 16 | [1048576, 186748, 0] | 0 | -1 |
| gen:2:11:11:2 | 1795 | 1050 | 0 | 0 | 805 | MOVE_AB 1801, MOVE_BA 927, SWAP 245, EXCHANGE 55, SHARE 10041, XSHARE 2708, CHANGE 1011 | - | 70 | 0 | -1 | 35 | 10 (39) | 20, 139, 20, 16 | [1048576, 58691, 0] | 0 | 8 |
| gen:2:11:11:4 | 3096 | 1513 | 0 | 0 | 3574 | MOVE_AB 3433, MOVE_BA 1627, SWAP 589, EXCHANGE 72, SHARE 15203, XSHARE 3704, CHANGE 1553 | - | 94 | 0 | -1 | 59 | 23 (53) | 13, 155, 25, 16 | [1048576, 56053, 0] | 0 | 7 |
| gen:2:11:13:2 | 1035 | 1083 | 0 | 0 | 2014 | MOVE_AB 871, MOVE_BA 702, SWAP 209, EXCHANGE 39, SHARE 7290, XSHARE 1548, CHANGE 645 | - | 72 | 0 | -1 | 30 | 14 (32) | 17, 125, 21, 16 | [1048576, 34343, 0] | 0 | -1 |
| gen:2:11:13:4 | 2085 | 1282 | 0 | 0 | 1278 | MOVE_AB 2434, MOVE_BA 1494, SWAP 268, EXCHANGE 46, SHARE 11916, XSHARE 2627, CHANGE 1079 | - | 140 | 0 | -1 | 52 | 18 (39) | 20, 141, 26, 16 | [1048742, 180196, 0] | 0 | 7 |

**game**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| game:fill | 30 | -1 | - | 0 | 0 | 0 | 0 | 31828 | 23 | 0 | 0 (0) | 272 | 0 | -1 | 0 | 0 | 140 |
| game:fill_10 | 10 | -1 | - | 0 | 0 | 0 | 0 | 19531 | 23 | 0 | 0 (0) | 114 | 0 | -1 | 0 | 0 | 108 |
| game:laid_scaled | 10 | -1 | - | 0 | 0 | 0 | 0 | 60846 | 33 | 0 | 0 (0) | 260 | 0 | -1 | 0 | 0 | 200 |
| game:poured | 40 | -1 | - | 87 | 0 | 0 | 0 | 242076 | 33 | 0 | 6325 (1) | 405 | 198 | -1 | 0 | 0 | 217 |
| game:calm | 0 | -1 | - | 0 | 0 | 0 | 0 | 0 | 23 | 0 | 0 (0) | 192 | 0 | -1 | 0 | 0 | 0 |
| game:level | 10 | -1 | - | 0 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 228 | 0 | -1 | 0 | 0 | 2 |

**game**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| game:fill | 0 | 114 | 0 | 0 | 0 | MOVE_AB 281, MOVE_BA 291, SHARE 3777 | - | 68 | 0 | -1 | 27 | 8 (33) | 16, 6768, 22, 16 | [1010567, 543832, 0] | 0 | -2 |
| game:fill_10 | 0 | 87 | 0 | 0 | 0 | MOVE_AB 142, MOVE_BA 171, SHARE 3503 | - | 55 | 0 | -1 | 8 | 6 (16) | 16, 6768, 22, 16 | [1048574, 543832, 0] | 0 | -2 |
| game:laid_scaled | 103 | 331 | 0 | 0 | 202 | MOVE_AB 324, MOVE_BA 144, SWAP 82, EXCHANGE 3, SHARE 29060, XSHARE 163, CHANGE 51 | - | 93 | 0 | -1 | 1 | 1 (28) | 25, 6683, 8, 6 | [1048576, 3628, 0] | 0 | 68 |
| game:poured | 2287 | 844 | 0 | 0 | 4789 | MOVE_AB 2107, MOVE_BA 1991, SWAP 573, EXCHANGE 47, SHARE 28852, XSHARE 4641, CHANGE 1300 | - | -1 | 0 | -1 | 37 | 12 (55) | 28, 6768, 22, 16 | [1048576, 147207, 0] | 0 | -1 |
| game:calm | 0 | 2 | 0 | 0 | 0 | - | - | 2 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| game:level | 0 | 11 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 68 |

**sink**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sink:1 | 0 | -1 | - | 7 | 0 | 0 | 0 | 12174 | 6 | 0 | 0 (0) | 336 | 0 | -1 | 0 | 0 | 2 |
| sink:mercury_in_water | 0 | -1 | - | 45 | 0 | 0 | 0 | 25862 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 161 |
| sink:mercury_in_oil | 0 | -1 | - | 103 | 0 | 0 | 0 | 29005 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 485 |
| sink:mercury_in_acid | 0 | -1 | - | 62 | 0 | 0 | 0 | 6952 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 233 |
| sink:sand_in_water | 0 | -1 | - | 69 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 249 |
| sink:grain_in_water | 0 | -1 | - | 69 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1681 | 0 | -1 | 0 | 0 | 264 |
| sink:water_in_mercury | 0 | -1 | - | 23 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 88 |
| sink:oil_in_water | 0 | -1 | - | -1 | 0 | 0 | 0 | 0 | 5 | 0 | 2097152 (1) | 1680 | 0 | -1 | 0 | 0 | 754 |
| sink:cell_of_mercury_in_water | 0 | -1 | - | 45 | 0 | 0 | 0 | 23669 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 162 |

**sink**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sink:1 | 75 | 53 | 0 | 0 | 2 | MOVE_AB 2, MOVE_BA 5, SWAP 6, SHARE 240 | [339, 0, 6, 1] | 9 | 0 | -1 | - | - | - | - | - | 10 |
| sink:mercury_in_water | 511 | 47 | 0 | 0 | 0 | MOVE_AB 5, MOVE_BA 11, SWAP 41, SHARE 267 | [2146, 0, 41, 0] | 46 | 0 | -1 | - | - | - | - | - | 70 |
| sink:mercury_in_oil | 1209 | 99 | 0 | 0 | 149 | MOVE_AB 24, MOVE_BA 4, SWAP 47, SHARE 422 | [4934, 0, 41, 8] | 104 | 0 | -1 | - | - | - | - | - | 70 |
| sink:mercury_in_acid | 712 | 26 | 0 | 0 | 0 | SWAP 41, SHARE 136 | [2950, 0, 41, 0] | 63 | 0 | -1 | - | - | - | - | - | 70 |
| sink:sand_in_water | 800 | 26 | 0 | 0 | 0 | SWAP 41 | [3290, 0, 41, 0] | 70 | 0 | -1 | - | - | - | - | - | 70 |
| sink:grain_in_water | 800 | 30 | 0 | 0 | 0 | CHANGE 41 | [3290, 0, 41, 0] | 70 | 0 | -1 | - | - | - | - | - | 70 |
| sink:water_in_mercury | 246 | 26 | 0 | 0 | 0 | SWAP 41 | [1097, 0, 41, 0] | 24 | 0 | -1 | - | - | - | - | - | 29 |
| sink:oil_in_water | 2380 | 26 | 0 | 0 | 0 | SWAP 39 | [9539, 0, 39, 0] | -1 | 0 | -1 | - | - | - | - | - | -1 |
| sink:cell_of_mercury_in_water | 2554 | 197 | 0 | 0 | 1019 | SWAP 124, SHARE 61, XSHARE 98, CHANGE 213 | [1615, 0, 41, 2] | 47 | 0 | -1 | - | - | - | - | - | 70 |

**width**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | 184 | -1 | - | 0 | 0 | 0 | 0 | 112359 | 92 | 0 | 0 (0) | 19612 | 1 | -1 | 0 | 0 | 12241 |
| width:90:Water | 0 | -1 | - | 0 | 0 | 0 | 0 | 96319 | 90 | 0 | 0 (0) | 1080 | 817 | -1 | 0 | 0 | 1533 |
| width:90:Oil | 0 | -1 | - | 0 | 0 | 0 | 0 | 173513 | 90 | 0 | 0 (0) | 1080 | 822 | -1 | 0 | 0 | 1517 |
| width:90:Acid | 0 | -1 | - | 0 | 0 | 0 | 0 | 121723 | 90 | 0 | 0 (0) | 1080 | 788 | -1 | 0 | 0 | 1518 |
| width:90:Mercury | 0 | -1 | - | 0 | 0 | 0 | 0 | 149606 | 90 | 0 | 0 (0) | 1080 | 748 | -1 | 0 | 0 | 1137 |
| width:64:Water | 0 | -1 | - | 0 | 0 | 0 | 0 | 103416 | 64 | 0 | 0 (0) | 768 | 588 | -1 | 0 | 0 | 924 |
| width:64:Oil | 0 | -1 | - | 0 | 0 | 0 | 0 | 146088 | 64 | 0 | 0 (0) | 768 | 575 | -1 | 0 | 0 | 948 |
| width:64:Acid | 0 | -1 | - | 0 | 0 | 0 | 0 | 119147 | 64 | 0 | 0 (0) | 768 | 573 | -1 | 0 | 0 | 928 |
| width:64:Mercury | 0 | -1 | - | 0 | 0 | 0 | 0 | 110317 | 64 | 0 | 0 (0) | 768 | 504 | -1 | 0 | 0 | 796 |
| width:33:Water | 0 | -1 | - | 0 | 0 | 0 | 0 | 66272 | 33 | 0 | 0 (0) | 396 | 296 | -1 | 0 | 0 | 246 |
| width:33:Oil | 0 | -1 | - | 0 | 0 | 0 | 0 | 91187 | 33 | 0 | 0 (0) | 396 | 310 | -1 | 0 | 0 | 249 |
| width:33:Acid | 0 | -1 | - | 0 | 0 | 0 | 0 | 143990 | 33 | 0 | 0 (0) | 396 | 302 | -1 | 0 | 0 | 244 |
| width:33:Mercury | 0 | -1 | - | 0 | 0 | 0 | 0 | 148981 | 33 | 0 | 0 (0) | 396 | 274 | -1 | 0 | 0 | 199 |
| width:16:Water | 0 | -1 | - | 0 | 0 | 0 | 0 | 87243 | 16 | 0 | 0 (0) | 192 | 139 | -1 | 0 | 0 | 120 |
| width:16:Oil | 0 | -1 | - | 0 | 0 | 0 | 0 | 113410 | 16 | 0 | 0 (0) | 192 | 122 | -1 | 0 | 0 | 121 |
| width:16:Acid | 0 | -1 | - | 0 | 0 | 0 | 0 | 162009 | 16 | 0 | 0 (0) | 192 | 144 | -1 | 0 | 0 | 115 |
| width:16:Mercury | 0 | -1 | - | 0 | 0 | 0 | 0 | 34565 | 16 | 0 | 0 (0) | 192 | 124 | -1 | 0 | 0 | 94 |

**width**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | 0 | 209 | 0 | 0 | 0 | MOVE_AB 113449, MOVE_BA 108455, SHARE 2689411 | - | -1 | 0 | -1 | 151 | 11 (153) | 95, 3889, 19, 16 | [1123531, 383308, 0] | 0 | -2 |
| width:90:Water | 0 | 114 | 0 | 0 | 0 | MOVE_AB 151815, MOVE_BA 194708, SHARE 1868183 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:90:Oil | 0 | 104 | 0 | 0 | 0 | MOVE_AB 117031, MOVE_BA 158836, SHARE 1856201 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:90:Acid | 0 | 101 | 0 | 0 | 0 | MOVE_AB 140417, MOVE_BA 184594, SHARE 1898312 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:90:Mercury | 0 | 116 | 0 | 0 | 0 | MOVE_AB 40951, MOVE_BA 59498, SHARE 800666 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Water | 0 | 104 | 0 | 0 | 0 | MOVE_AB 122775, MOVE_BA 156367, SHARE 1433711 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Oil | 0 | 87 | 0 | 0 | 0 | MOVE_AB 104212, MOVE_BA 141842, SHARE 1528926 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Acid | 0 | 92 | 0 | 0 | 0 | MOVE_AB 116248, MOVE_BA 152596, SHARE 1486743 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Mercury | 0 | 126 | 0 | 0 | 0 | MOVE_AB 31969, MOVE_BA 45898, SHARE 578789 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Water | 0 | 102 | 0 | 0 | 0 | MOVE_AB 32315, MOVE_BA 41374, SHARE 373208 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Oil | 0 | 77 | 0 | 0 | 0 | MOVE_AB 28113, MOVE_BA 38153, SHARE 408072 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Acid | 0 | 87 | 0 | 0 | 0 | MOVE_AB 30126, MOVE_BA 39186, SHARE 387442 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Mercury | 0 | 109 | 0 | 0 | 0 | MOVE_AB 7267, MOVE_BA 10592, SHARE 139251 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:16:Water | 0 | 92 | 0 | 0 | 0 | MOVE_AB 15502, MOVE_BA 19604, SHARE 176647 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:16:Oil | 0 | 77 | 0 | 0 | 0 | MOVE_AB 13656, MOVE_BA 18922, SHARE 198756 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:16:Acid | 0 | 87 | 0 | 0 | 0 | MOVE_AB 14585, MOVE_BA 18841, SHARE 185447 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:16:Mercury | 0 | 89 | 0 | 0 | 0 | MOVE_AB 3449, MOVE_BA 4691, SHARE 62744 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |

**deep**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| deep:Water | 0 | -1 | - | 0 | 1 | 0 | 3 | 1139152 | 12 | 107834 | 0 (0) | 5668 | 2061 | -1 | 0 | 0 | 606 |
| deep:Mercury | 0 | -1 | - | 0 | 0 | 0 | 0 | 132326 | 16 | 0 | 0 (0) | 5833 | 0 | -1 | 0 | 0 | 507 |

**deep**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| deep:Water | 0 | 198 | 0 | 0 | 0 | MOVE_AB 14416, MOVE_BA 19656, SHARE 602365 | - | -1 | 0 | -1 | 47 | 54 (1) | 23, 192, 10, 0 | [1499434, 61582, 24] | 0 | -2 |
| deep:Mercury | 0 | 1281 | 0 | 0 | 0 | MOVE_AB 12701, MOVE_BA 18641, SHARE 147159 | - | 57 | 0 | -1 | 38 | 54 (1) | 1, 160, 8, 0 | [3027304, 81872, 36] | 0 | -2 |

**odd**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| odd:pocket | 0 | 22 | 22 | 0 | 0 | 0 | 0 | 266874 | 12 | 0 | 0 (0) | 300 | 0 | 1 | 0 | 0 | 7 |
| odd:sealed | 0 | 5 | 5 | 0 | 5 | 0 | 0 | 16772 | 6 | 0 | 0 (0) | 204 | 0 | 1 | 0 | 0 | 1 |
| odd:three | 60 | 125 | 65 | 81 | 0 | 0 | 0 | 63161 | 33 | 426901 | 0 (0) | 588 | 0 | 1 | 0 | 0 | 560 |
| odd:pile | 0 | 23 | 23 | 8 | 0 | 0 | 0 | 18913 | 12 | 0 | 0 (0) | 448 | 0 | 1 | 0 | 0 | 21 |

**odd**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| odd:pocket | 0 | 46 | 0 | 0 | 0 | MOVE_AB 194, MOVE_BA 195, SHARE 2317 | - | 22 | 0 | -1 | - | - | - | - | - | -2 |
| odd:sealed | 0 | 43 | 0 | 0 | 0 | MOVE_AB 15, SHARE 542 | - | 5 | 0 | -1 | - | - | - | - | - | -2 |
| odd:three | 5843 | 4566 | 0 | 0 | 11387 | MOVE_AB 4277, MOVE_BA 2817, SWAP 1297, EXCHANGE 169, SHARE 41232, XSHARE 8381, CHANGE 6938 | - | 125 | 0 | -1 | 47 | 11 (73) | 64, 6661, 13, 10 | [1360860, 29771, 1] | 0 | 69 |
| odd:pile | 2618 | 646 | 0 | 0 | 1687 | MOVE_AB 132, MOVE_BA 128, SWAP 107, EXCHANGE 20, SHARE 1710, XSHARE 3498, CHANGE 735 | - | 23 | 0 | -1 | - | - | - | - | - | 8 |

**flips**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| gen:2:6:8:2 | 15 | 60 | 45 | 46 | 0 | 0 | 0 | 11857 | 11 | 0 | 0 (0) | 232 | 0 | 1 | 0 | 0 | 36 |
| gen:2:6:11:2 | 15 | 118 | 103 | 28 | 0 | 0 | 0 | 10990 | 11 | 0 | 0 (0) | 226 | 0 | 1 | 0 | 0 | 62 |
| gen:2:6:11:4 | 27 | 55 | 28 | 48 | 0 | 0 | 0 | 22139 | 11 | 46650 | 0 (0) | 240 | 0 | 1 | 0 | 0 | 35 |
| fill:7/16 | 10 | 30 | 20 | 0 | 0 | 0 | 0 | 3503 | 7 | 0 | 0 (0) | 99 | 0 | 1 | 0 | 0 | 4 |

**flips**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| gen:2:6:8:2 | 1091 | 1389 | 0 | 0 | 736 | MOVE_AB 790, MOVE_BA 603, SWAP 147, EXCHANGE 28, SHARE 4638, XSHARE 1324, CHANGE 484 | - | 60 | 0 | -1 | 16 | 14 (23) | 12, 168, 19, 16 | [1048576, 13246, 0] | 0 | 7 |
| gen:2:6:11:2 | 1034 | 3514 | 0 | 0 | 1203 | MOVE_AB 572, MOVE_BA 449, SWAP 180, EXCHANGE 18, SHARE 4980, XSHARE 1381, CHANGE 588 | - | 118 | 0 | -1 | 18 | 13 (20) | 16, 154, 19, 16 | [1048576, 55184, 0] | 0 | -1 |
| gen:2:6:11:4 | 1501 | 1408 | 0 | 0 | 405 | MOVE_AB 1348, MOVE_BA 651, SWAP 127, EXCHANGE 30, SHARE 7126, XSHARE 1423, CHANGE 625 | - | 55 | 0 | -1 | 29 | 17 (45) | 13, 155, 25, 16 | [1048576, 17536, 0] | 0 | -1 |
| fill:7/16 | 0 | 80 | 0 | 0 | 0 | MOVE_AB 24, MOVE_BA 36, SHARE 265 | - | 30 | 0 | -1 | 8 | 5 (7) | 7, 168, 21, 16 | [1032193, 196576, 0] | 0 | -2 |

**order**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| order:a1 | 13 | 31 | 18 | 27 | 0 | 0 | 0 | 14619 | 11 | 0 | 0 (0) | 153 | 0 | 1 | 0 | 0 | 21 |
| order:gen:2:6:13:2 | 15 | -1 | - | 59 | 0 | 0 | 0 | 18538 | 11 | 0 | 0 (0) | 199 | 9 | -1 | 0 | 0 | 77 |
| order:a3:5 | 13 | 36 | 23 | 27 | 0 | 0 | 0 | 13958 | 11 | 0 | 0 (0) | 136 | 0 | 1 | 0 | 0 | 20 |
| order:fill:11/16 | 10 | -1 | - | 0 | 0 | 0 | 0 | 6548 | 7 | 277846 | 0 (0) | 117 | 0 | -1 | 0 | 0 | 7 |

**order**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| order:a1 | 255 | 837 | 0 | 0 | 739 | MOVE_AB 208, MOVE_BA 169, SWAP 84, EXCHANGE 11, SHARE 1868, XSHARE 395, CHANGE 145 | - | 31 | 0 | -1 | 13 | 8 (25) | 12, 168, 22, 16 | [1048576, 6516, 0] | 0 | 9 |
| order:gen:2:6:13:2 | 1072 | 1073 | 1 | 0 | 871 | MOVE_AB 594, MOVE_BA 539, SWAP 157, EXCHANGE 17, SHARE 7038, XSHARE 1461, CHANGE 631 | - | -1 | 0 | -1 | 24 | 9 (30) | 17, 125, 21, 16 | [1048576, 30831, 0] | 0 | 7 |
| order:a3:5 | 125 | 1680 | 0 | 0 | 207 | MOVE_AB 160, MOVE_BA 118, SWAP 34, EXCHANGE 7, SHARE 1750, XSHARE 218, CHANGE 45 | - | 36 | 0 | -1 | 12 | 5 (10) | 10, 168, 21, 16 | [961196, 180196, 0] | 0 | 9 |
| order:fill:11/16 | 0 | 83 | 0 | 0 | 0 | MOVE_AB 83, MOVE_BA 52, SHARE 316 | - | 27 | 0 | -1 | 3 | 1 (6) | 6, 168, 17, 16 | [901122, 186748, 0] | 0 | -2 |

**outside**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| lay:2:m | 10 | 25 | 15 | 0 | 0 | 0 | 0 | 14364 | 11 | 0 | 0 (0) | 66 | 0 | 1 | 0 | 0 | 2 |
| lay:4:m | 10 | -1 | - | 298 | 0 | 0 | 0 | 43974 | 11 | 0 | 2037 (1) | 105 | 52 | -1 | 0 | 0 | 75 |
| lay:6:m | 10 | 24 | 14 | 0 | 0 | 0 | 0 | 18340 | 11 | 0 | 0 (0) | 77 | 0 | 1 | 0 | 0 | 2 |
| t3:1 | 10 | 25 | 15 | 17 | 0 | 0 | 0 | 12484 | 11 | 0 | 0 (0) | 94 | 0 | 1 | 0 | 0 | 2 |
| a1w | 13 | 30 | 17 | 0 | 0 | 0 | 0 | 5885 | 11 | 0 | 0 (0) | 165 | 0 | 1 | 0 | 0 | 4 |
| thin:2:m | 10 | 12 | 2 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 54 | 0 | 1 | 0 | 0 | 0 |
| thin:4:m | 10 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 0 |
| thin:6:m | 10 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 0 |

**outside**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| lay:2:m | 0 | 22 | 0 | 0 | 0 | MOVE_AB 9, MOVE_BA 3, SHARE 1399 | - | 25 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| lay:4:m | 2118 | 1057 | 3 | 0 | 10526 | MOVE_AB 2435, MOVE_BA 2681, SWAP 1187, EXCHANGE 33, SHARE 42384, XSHARE 3497, CHANGE 1284 | - | -1 | 0 | -1 | 79 | 3 (152) | 56, 155, 7, 5 | [1048576, 11406, 0] | 0 | -1 |
| lay:6:m | 0 | 25 | 0 | 0 | 0 | MOVE_AB 8, MOVE_BA 5, SHARE 1383 | - | 24 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| t3:1 | 9 | 229 | 0 | 0 | 109 | MOVE_AB 87, MOVE_BA 21, SWAP 13, SHARE 1640, XSHARE 15, CHANGE 7 | - | 25 | 0 | -1 | 0 | 0 (-1) | 17, 154, 10, 7 | - | 0 | 8 |
| a1w | 0 | 94 | 0 | 0 | 0 | MOVE_AB 246, MOVE_BA 198, SHARE 1527 | - | 30 | 0 | -1 | 5 | 2 (16) | 11, 168, 21, 16 | [1045010, 103748, 0] | 0 | -2 |
| thin:2:m | 0 | 7 | 0 | 0 | 0 | - | - | 12 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| thin:4:m | 0 | 11 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| thin:6:m | 0 | 13 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |

**heap**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| heap:Mercury | 0 | 5 | 5 | 0 | 0 | 0 | 0 | 15242 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 1 |
| heap:Water | 0 | 13 | 13 | 0 | 0 | 0 | 0 | 18078 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 3 |
| heap:Acid | 0 | 17 | 17 | 0 | 0 | 0 | 0 | 18588 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 4 |
| heap:Oil | 0 | 32 | 32 | 0 | 0 | 0 | 0 | 19398 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 8 |

**heap**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| heap:Mercury | 0 | 33 | 0 | 0 | 0 | SHARE 439 | - | 5 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| heap:Water | 0 | 33 | 0 | 0 | 0 | SHARE 1268 | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| heap:Acid | 0 | 33 | 0 | 0 | 0 | SHARE 1813 | - | 17 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| heap:Oil | 0 | 33 | 0 | 0 | 0 | SHARE 3452 | - | 32 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |

**slack**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| slack | 0 | -1 | - | 0 | 0 | 0 | 0 | 201930 | 12 | 0 | 0 (0) | 2645 | 8 | -1 | 0 | 0 | 192 |

**slack**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| slack | 0 | 97 | 0 | 0 | 0 | MOVE_AB 547, MOVE_BA 819, SHARE 13469 | - | -1 | 0 | -1 | 6 | 2 (10) | 3, 140, 8, 7 | [1049553, 2029, 0] | 0 | -2 |

**motion**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| motion:bubble | 3 | 14 | 11 | 0 | 0 | 0 | 0 | 16530 | 11 | 0 | 0 (0) | 64 | 0 | 1 | 0 | 0 | 1 |
| motion:wash | 10 | 24 | 14 | 0 | 0 | 0 | 0 | 6717 | 5 | 153177 | 0 (0) | 78 | 0 | 1 | 0 | 0 | 2 |

**motion**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| motion:bubble | 0 | 50 | 0 | 0 | 0 | MOVE_AB 6, MOVE_BA 12, SHARE 292 | - | 14 | 0 | -1 | 1 | 1 (7) | - | [1048576, 15773, 0] | 0 | -2 |
| motion:wash | 1 | 112 | 0 | 0 | 0 | MOVE_AB 58, MOVE_BA 25, SWAP 1, SHARE 343 | - | 24 | 0 | -1 | 10 | 9 (14) | 9, 151, 21, 16 | [1045843, 47146, 0] | 0 | -2 |

**eruption**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| eruption:water | 0 | -1 | - | -1 | - | - | - | - | - | - | - | - | - | -1 | 0 | 0 | 0 |
| eruption:mercury | 0 | -1 | - | -1 | - | - | - | - | - | - | - | - | - | -1 | 0 | 0 | 0 |

**trap**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| trap | 0 | 2 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 (0) | 8 | 0 | 1 | 0 | 0 | 0 |

**trap**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| trap | 0 | 6 | 0 | 0 | 0 | SHARE 1 | - | 2 | 0 | -1 | - | - | - | - | - | -2 |

**sliver**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sliver:8:1 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 13 |
| sliver:8:7 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 0 |
| sliver:8:50 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 0 |
| sliver:8:313 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 0 |
| sliver:16:1 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 10 |
| sliver:16:7 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 4 |
| sliver:16:50 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 0 |
| sliver:16:313 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 0 |
| sliver:33:1 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 3 |
| sliver:33:7 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 1 |
| sliver:33:50 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 0 |
| sliver:33:313 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 0 |

**sliver**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sliver:8:1 | 0 | 673 | 537 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:8:7 | 0 | 673 | 16 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:8:50 | 0 | 672 | 1 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:8:313 | 0 | 147 | 0 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:1 | 0 | 673 | 433 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:7 | 0 | 673 | 153 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:50 | 0 | 672 | 1 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:313 | 0 | 147 | 0 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:1 | 0 | 673 | 112 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:7 | 0 | 673 | 41 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:50 | 0 | 672 | 1 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:313 | 0 | 147 | 0 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |


### Arm M3: every scene

The gates of the arm: `logs/m3/gates.log`.

| set | logs | scenes | wall seconds (the probe's own, summed over its processes) |
| --- | --- | --- | --- |
| pours2 | `logs/m3/pours2__*.log` (2) | 2 | 1805 |
| pours | `logs/m3/pours.log` | 2 | 485 |
| family | `logs/m3/family.log` | 58 | 1502 |
| game | `logs/m3/game.log` | 6 | 693 |
| sink | `logs/m3/sink__*.log` (9) | 9 | 2053 |
| width | `logs/m3/width__*.log` (17) | 17 | 25522 |
| deep | `logs/m3/deep.log` | 2 | 995 |
| odd | `logs/m3/odd.log` | 4 | 811 |
| flips | `logs/m3/flips.log` | 4 | 183 |
| order | `logs/m3/order.log` | 4 | 196 |
| outside | `logs/m3/outside.log` | 8 | 105 |
| heap | `logs/m3/heap.log` | 4 | 18 |
| slack | `logs/m3/slack.log` | 1 | 155 |
| motion | `logs/m3/motion.log` | 2 | 4 |
| eruption | `logs/m3/eruption.log` | 2 | 0 |
| trap | `logs/m3/trap.log` | 1 | 0 |
| sliver | `logs/m3/sliver.log` | 12 | 26 |

**pours2**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour2:wm | 150 | 207 | 57 | 167 | 0 | 0 | 0 | 48900 | 45 | 0 | 0 (0) | 1350 | 0 | 1 | 0 | 0 | 844 |
| pour2:mw | 190 | 253 | 63 | 215 | 0 | 0 | 0 | 52715 | 45 | 73243 | 0 (0) | 1508 | 0 | 1 | 0 | 0 | 961 |

**pours2**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour2:wm | 6463 | 2477 | 0 | 0 | 20204 | MOVE_AB 14246, MOVE_BA 9040, SWAP 1698, EXCHANGE 329, SHARE 74263, XSHARE 12988, CHANGE 4624 | [5465, 2693, 1, 45] | 207 | 0 | -1 | 62 | 9 (68) | 68, 6578, 21, 16 | [1048576, 34567, 0] | 0 | -1 |
| pour2:mw | 5783 | 3852 | 11 | 0 | 21867 | MOVE_AB 33779, MOVE_BA 20108, SWAP 2460, EXCHANGE 414, SHARE 137634, XSHARE 11467, CHANGE 3097 | [3755, 503, 5, 115] | 253 | 0 | -1 | 61 | 11 (105) | 190, 6678, 22, 16 | [1141022, 593020, 0] | 0 | 68 |

**pours**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour:Mercury | 60 | 88 | 28 | 0 | 0 | 0 | 0 | 57242 | 33 | 0 | 0 (0) | 706 | 0 | 1 | 0 | 0 | 235 |
| pour:Water | 60 | 93 | 33 | 0 | 0 | 0 | 0 | 31570 | 33 | 0 | 0 (0) | 721 | 0 | 1 | 0 | 0 | 249 |

**pours**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour:Mercury | 0 | 154 | 0 | 0 | 0 | MOVE_AB 4219, MOVE_BA 2119, SHARE 14135 | - | 88 | 0 | -1 | 23 | 9 (68) | 68, 6578, 21, 16 | [1048576, 34567, 0] | 0 | -2 |
| pour:Water | 0 | 177 | 0 | 0 | 0 | MOVE_AB 5858, MOVE_BA 3192, SHARE 19464 | - | 93 | 0 | -1 | 13 | 3 (82) | 72, 6586, 18, 16 | [1049480, 0, 0] | 0 | -2 |

**family**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fill:6/16 | 10 | 29 | 19 | 0 | 0 | 0 | 0 | 684 | 7 | 65536 | 0 (0) | 83 | 0 | 1 | 0 | 0 | 4 |
| fill:7/16 | 10 | 30 | 20 | 0 | 0 | 0 | 0 | 3503 | 7 | 0 | 0 (0) | 99 | 0 | 1 | 0 | 0 | 4 |
| fill:8/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 2433 | 7 | 0 | 0 (0) | 98 | 0 | 1 | 0 | 0 | 3 |
| fill:9/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 10421 | 7 | 199216 | 0 (0) | 110 | 0 | 1 | 0 | 0 | 4 |
| fill:10/16 | 10 | 28 | 18 | 0 | 0 | 0 | 0 | 8427 | 7 | 260378 | 0 (0) | 115 | 0 | 1 | 0 | 0 | 4 |
| fill:11/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 6548 | 7 | 277846 | 0 (0) | 117 | 0 | 1 | 0 | 0 | 4 |
| fill:12/16 | 10 | 29 | 19 | 0 | 0 | 0 | 0 | 10145 | 7 | 333752 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 4 |
| fill:13/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 7301 | 7 | 315154 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 4 |
| fill:14/16 | 10 | 29 | 19 | 0 | 0 | 0 | 0 | 7207 | 7 | 314820 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 4 |
| fill:15/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 6074 | 7 | 325179 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 4 |
| fill:16/16 | 10 | 26 | 16 | 0 | 0 | 0 | 0 | 10589 | 7 | 297290 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 4 |
| a1 | 13 | 56 | 43 | 48 | 0 | 0 | 0 | 14788 | 11 | 0 | 0 (0) | 170 | 0 | 1 | 0 | 0 | 27 |
| a3:0 | 13 | 40 | 27 | 29 | 0 | 0 | 0 | 17702 | 11 | 0 | 0 (0) | 158 | 0 | 1 | 0 | 0 | 18 |
| a3:1 | 43 | 84 | 41 | 76 | 0 | 0 | 0 | 13898 | 11 | 0 | 0 (0) | 189 | 0 | 1 | 0 | 0 | 44 |
| a3:2 | 43 | 60 | 17 | 54 | 0 | 0 | 0 | 15385 | 11 | 0 | 0 (0) | 169 | 0 | 1 | 0 | 0 | 27 |
| a3:3 | 19 | 43 | 24 | 37 | 0 | 0 | 0 | 11369 | 11 | 0 | 0 (0) | 219 | 0 | 1 | 0 | 0 | 19 |
| a3:4 | 25 | 49 | 24 | 39 | 0 | 0 | 0 | 19776 | 11 | 0 | 0 (0) | 253 | 0 | 1 | 0 | 0 | 22 |
| a3:5 | 13 | 120 | 107 | 111 | 0 | 0 | 0 | 3148 | 11 | 0 | 0 (0) | 139 | 0 | 1 | 0 | 0 | 50 |
| a5 | 19 | 53 | 34 | 45 | 0 | 0 | 0 | 18133 | 11 | 100725 | 0 (0) | 278 | 0 | 1 | 0 | 0 | 42 |
| a7 | 10 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 0 |
| a8 | 41 | 58 | 17 | 52 | 0 | 0 | 0 | 129334 | 11 | 0 | 0 (0) | 136 | 0 | 1 | 0 | 0 | 7 |
| a6 | 130 | 162 | 32 | 152 | 0 | 0 | 0 | 13857 | 11 | 0 | 0 (0) | 197 | 0 | 1 | 0 | 0 | 33 |
| gen:1:3:8:2 | 9 | 36 | 27 | 32 | 0 | 0 | 0 | 10891 | 11 | 0 | 0 (0) | 129 | 0 | 1 | 0 | 0 | 11 |
| gen:1:3:8:4 | 15 | 38 | 23 | 32 | 0 | 0 | 0 | 12849 | 11 | 0 | 0 (0) | 159 | 0 | 1 | 0 | 0 | 13 |
| gen:1:3:11:2 | 9 | 30 | 21 | 26 | 0 | 0 | 0 | 14333 | 11 | 0 | 0 (0) | 121 | 0 | 1 | 0 | 0 | 8 |
| gen:1:3:11:4 | 15 | 44 | 29 | 35 | 0 | 0 | 0 | 12539 | 11 | 0 | 0 (0) | 136 | 0 | 1 | 0 | 0 | 13 |
| gen:1:3:13:2 | 9 | 31 | 22 | 23 | 0 | 0 | 0 | 13635 | 11 | 0 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 7 |
| gen:1:3:13:4 | 15 | 35 | 20 | 26 | 0 | 0 | 0 | 14554 | 11 | 0 | 0 (0) | 117 | 0 | 1 | 0 | 0 | 8 |
| gen:1:6:8:2 | 15 | 44 | 29 | 39 | 0 | 0 | 0 | 16725 | 11 | 0 | 0 (0) | 176 | 0 | 1 | 0 | 0 | 15 |
| gen:1:6:8:4 | 27 | 66 | 39 | 60 | 0 | 0 | 0 | 28606 | 11 | 0 | 0 (0) | 182 | 0 | 1 | 0 | 0 | 33 |
| gen:1:6:11:2 | 15 | 48 | 33 | 41 | 0 | 0 | 0 | 13117 | 11 | 0 | 0 (0) | 178 | 0 | 1 | 0 | 0 | 21 |
| gen:1:6:11:4 | 27 | 47 | 20 | 41 | 0 | 0 | 0 | 8108 | 11 | 21846 | 0 (0) | 186 | 0 | 1 | 0 | 0 | 17 |
| gen:1:6:13:2 | 15 | 52 | 37 | 45 | 0 | 0 | 0 | 17634 | 11 | 0 | 0 (0) | 177 | 0 | 1 | 0 | 0 | 21 |
| gen:1:6:13:4 | 27 | 52 | 25 | 44 | 0 | 0 | 0 | 12200 | 11 | 0 | 0 (0) | 168 | 0 | 1 | 0 | 0 | 26 |
| gen:1:11:8:2 | 25 | 49 | 24 | 39 | 0 | 0 | 0 | 19776 | 11 | 0 | 0 (0) | 253 | 0 | 1 | 0 | 0 | 31 |
| gen:1:11:8:4 | 47 | 78 | 31 | 66 | 0 | 0 | 0 | 20038 | 11 | 0 | 0 (0) | 250 | 0 | 1 | 0 | 0 | 47 |
| gen:1:11:11:2 | 25 | 51 | 26 | 42 | 0 | 0 | 0 | 14611 | 11 | 0 | 0 (0) | 229 | 0 | 1 | 0 | 0 | 29 |
| gen:1:11:11:4 | 47 | 77 | 30 | 68 | 0 | 0 | 0 | 17685 | 11 | 62366 | 0 (0) | 231 | 0 | 1 | 0 | 0 | 37 |
| gen:1:11:13:2 | 25 | 47 | 22 | 38 | 0 | 0 | 0 | 20165 | 11 | 0 | 0 (0) | 234 | 0 | 1 | 0 | 0 | 20 |
| gen:1:11:13:4 | 47 | 69 | 22 | 56 | 0 | 0 | 0 | 23881 | 11 | 0 | 0 (0) | 236 | 0 | 1 | 0 | 0 | 31 |
| gen:2:3:8:2 | 9 | 35 | 26 | 29 | 0 | 0 | 0 | 59552 | 11 | 68624 | 0 (0) | 201 | 0 | 1 | 0 | 0 | 18 |
| gen:2:3:8:4 | 15 | 30 | 15 | 26 | 0 | 0 | 0 | 17861 | 11 | 0 | 0 (0) | 244 | 0 | 1 | 0 | 0 | 16 |
| gen:2:3:11:2 | 9 | 30 | 21 | 25 | 0 | 0 | 0 | 12188 | 11 | 0 | 0 (0) | 194 | 0 | 1 | 0 | 0 | 12 |
| gen:2:3:11:4 | 15 | 36 | 21 | 30 | 0 | 0 | 0 | 6605 | 11 | 0 | 0 (0) | 227 | 0 | 1 | 0 | 0 | 17 |
| gen:2:3:13:2 | 9 | 43 | 34 | 34 | 0 | 0 | 0 | 18212 | 11 | 0 | 0 (0) | 196 | 0 | 1 | 0 | 0 | 20 |
| gen:2:3:13:4 | 15 | 38 | 23 | 30 | 0 | 0 | 0 | 18140 | 11 | 0 | 0 (0) | 189 | 0 | 1 | 0 | 0 | 14 |
| gen:2:6:8:2 | 15 | 76 | 61 | 71 | 0 | 0 | 0 | 10724 | 11 | 0 | 0 (0) | 249 | 0 | 1 | 0 | 0 | 60 |
| gen:2:6:8:4 | 27 | 105 | 78 | 98 | 0 | 0 | 0 | 7367 | 11 | 36579 | 0 (0) | 232 | 0 | 1 | 0 | 0 | 80 |
| gen:2:6:11:2 | 15 | 104 | 89 | 99 | 0 | 0 | 0 | 10531 | 11 | 0 | 0 (0) | 238 | 0 | 1 | 0 | 0 | 86 |
| gen:2:6:11:4 | 27 | 78 | 51 | 76 | 0 | 0 | 0 | 9946 | 11 | 55677 | 0 (0) | 241 | 0 | 1 | 0 | 0 | 49 |
| gen:2:6:13:2 | 15 | 101 | 86 | 96 | 0 | 0 | 0 | 30211 | 11 | 0 | 0 (0) | 240 | 0 | 1 | 0 | 0 | 65 |
| gen:2:6:13:4 | 27 | 111 | 84 | 108 | 0 | 0 | 0 | 17367 | 11 | 82518 | 0 (0) | 233 | 0 | 1 | 0 | 0 | 67 |
| gen:2:11:8:2 | 25 | 60 | 35 | 50 | 0 | 0 | 0 | 18386 | 12 | 0 | 0 (0) | 315 | 0 | 1 | 0 | 0 | 39 |
| gen:2:11:8:4 | 47 | 76 | 29 | 67 | 0 | 0 | 0 | 16523 | 12 | 0 | 0 (0) | 310 | 0 | 1 | 0 | 0 | 55 |
| gen:2:11:11:2 | 25 | 62 | 37 | 49 | 0 | 0 | 0 | 17846 | 12 | 0 | 0 (0) | 298 | 0 | 1 | 0 | 0 | 40 |
| gen:2:11:11:4 | 47 | 76 | 29 | 65 | 0 | 0 | 0 | 17465 | 11 | 1811 | 0 (0) | 295 | 0 | 1 | 0 | 0 | 52 |
| gen:2:11:13:2 | 25 | 46 | 21 | 39 | 0 | 0 | 0 | 15148 | 12 | 0 | 0 (0) | 307 | 0 | 1 | 0 | 0 | 26 |
| gen:2:11:13:4 | 47 | 70 | 23 | 59 | 0 | 0 | 0 | 29045 | 12 | 0 | 0 (0) | 300 | 0 | 1 | 0 | 0 | 41 |

**family**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fill:6/16 | 0 | 65 | 0 | 0 | 0 | MOVE_AB 13, MOVE_BA 35, SHARE 147 | - | 29 | 0 | -1 | 10 | 6 (7) | 7, 168, 22, 16 | [1048576, 196576, 0] | 0 | -2 |
| fill:7/16 | 0 | 80 | 0 | 0 | 0 | MOVE_AB 24, MOVE_BA 36, SHARE 265 | - | 30 | 0 | -1 | 8 | 5 (7) | 7, 168, 21, 16 | [1032193, 196576, 0] | 0 | -2 |
| fill:8/16 | 0 | 69 | 0 | 0 | 0 | MOVE_AB 18, MOVE_BA 32, SHARE 169 | - | 27 | 0 | -1 | 11 | 5 (7) | 7, 168, 21, 16 | [917505, 180196, 0] | 0 | -2 |
| fill:9/16 | 0 | 78 | 0 | 0 | 0 | MOVE_AB 57, MOVE_BA 41, SHARE 231 | - | 27 | 0 | -1 | 7 | 4 (6) | 6, 168, 20, 16 | [1032192, 180196, 0] | 0 | -2 |
| fill:10/16 | 0 | 77 | 0 | 0 | 0 | MOVE_AB 135, MOVE_BA 56, SHARE 421 | - | 28 | 0 | -1 | 4 | 2 (7) | 7, 168, 18, 16 | [873816, 196576, 0] | 0 | -2 |
| fill:11/16 | 0 | 83 | 0 | 0 | 0 | MOVE_AB 83, MOVE_BA 52, SHARE 316 | - | 27 | 0 | -1 | 3 | 1 (6) | 6, 168, 17, 16 | [901122, 186748, 0] | 0 | -2 |
| fill:12/16 | 0 | 116 | 0 | 0 | 0 | MOVE_AB 116, MOVE_BA 53, SHARE 310 | - | 29 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:13/16 | 0 | 93 | 0 | 0 | 0 | MOVE_AB 146, MOVE_BA 66, SHARE 393 | - | 27 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:14/16 | 0 | 114 | 0 | 0 | 0 | MOVE_AB 111, MOVE_BA 57, SHARE 475 | - | 29 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:15/16 | 0 | 94 | 0 | 0 | 0 | MOVE_AB 100, MOVE_BA 51, SHARE 330 | - | 27 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:16/16 | 0 | 94 | 0 | 0 | 0 | MOVE_AB 96, MOVE_BA 42, SHARE 328 | - | 26 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| a1 | 813 | 1018 | 0 | 0 | 5380 | MOVE_AB 598, MOVE_BA 570, SWAP 190, EXCHANGE 43, SHARE 5012, XSHARE 1127, CHANGE 417 | - | 56 | 0 | -1 | 9 | 2 (11) | 11, 168, 22, 16 | [1048576, 199852, 0] | 0 | -1 |
| a3:0 | 476 | 5492 | 1 | 0 | 2469 | MOVE_AB 412, MOVE_BA 293, SWAP 121, EXCHANGE 20, SHARE 3560, XSHARE 904, CHANGE 423 | - | 40 | 0 | -1 | 5 | 6 (13) | 7, 136, 22, 16 | [1048576, 58267, 0] | 0 | -1 |
| a3:1 | 1156 | 1440 | 0 | 0 | 3854 | MOVE_AB 1527, MOVE_BA 691, SWAP 248, EXCHANGE 45, SHARE 6353, XSHARE 1326, CHANGE 561 | - | 84 | 0 | -1 | 52 | 19 (46) | 10, 168, 26, 16 | [930672, 100632, 0] | 0 | -1 |
| a3:2 | 931 | 1337 | 0 | 0 | 1957 | MOVE_AB 782, MOVE_BA 534, SWAP 197, EXCHANGE 26, SHARE 5936, XSHARE 1384, CHANGE 502 | - | 60 | 0 | -1 | 38 | 16 (41) | 11, 152, 32, 16 | [1048576, 52416, 0] | 0 | 8 |
| a3:3 | 347 | 1545 | 0 | 0 | 1632 | MOVE_AB 408, MOVE_BA 210, SWAP 82, EXCHANGE 16, SHARE 2202, XSHARE 742, CHANGE 210 | - | 43 | 0 | -1 | 15 | 8 (22) | 11, 168, 22, 16 | [1048301, 111463, 0] | 0 | -1 |
| a3:4 | 380 | 975 | 0 | 0 | 389 | MOVE_AB 348, MOVE_BA 298, SWAP 66, EXCHANGE 13, SHARE 2796, XSHARE 722, CHANGE 251 | - | 49 | 0 | -1 | 24 | 9 (27) | 11, 168, 22, 16 | [1045895, 105001, 0] | 0 | 8 |
| a3:5 | 635 | 3919 | 0 | 0 | 6135 | MOVE_AB 1360, MOVE_BA 1095, SWAP 372, EXCHANGE 100, SHARE 12932, XSHARE 2144, CHANGE 443 | - | 120 | 0 | -1 | 15 | 4 (99) | 9, 168, 20, 16 | [1048576, 55578, 0] | 0 | -1 |
| a5 | 1863 | 1757 | 0 | 0 | 2416 | MOVE_AB 1100, MOVE_BA 1125, SWAP 271, EXCHANGE 47, SHARE 7041, XSHARE 2445, CHANGE 1143 | - | 53 | 0 | -1 | 15 | 6 (34) | 33, 125, 22, 16 | [1048576, 52257, 0] | 0 | -1 |
| a7 | 0 | 11 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| a8 | 160 | 327 | 0 | 0 | 476 | MOVE_AB 204, MOVE_BA 153, SWAP 41, EXCHANGE 2, SHARE 2155, XSHARE 609, CHANGE 100 | - | 58 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -1 |
| a6 | 535 | 1569 | 0 | 0 | 919 | MOVE_AB 1106, MOVE_BA 428, SWAP 133, EXCHANGE 20, SHARE 4065, XSHARE 732, CHANGE 320 | - | 162 | 0 | -1 | 43 | 9 (26) | 7, 168, 22, 16 | [1048576, 28678, 0] | 0 | 8 |
| gen:1:3:8:2 | 420 | 1233 | 0 | 0 | 455 | MOVE_AB 279, MOVE_BA 231, SWAP 49, EXCHANGE 11, SHARE 2024, XSHARE 678, CHANGE 209 | - | 36 | 0 | -1 | 5 | 3 (15) | 11, 168, 22, 16 | [1048576, 117637, 0] | 0 | 8 |
| gen:1:3:8:4 | 511 | 1185 | 1 | 0 | 327 | MOVE_AB 389, MOVE_BA 219, SWAP 69, EXCHANGE 19, SHARE 2650, XSHARE 649, CHANGE 331 | - | 38 | 0 | -1 | 13 | 7 (12) | 11, 168, 24, 16 | [1048576, 197353, 0] | 0 | 8 |
| gen:1:3:11:2 | 532 | 1184 | 0 | 0 | 721 | MOVE_AB 209, MOVE_BA 206, SWAP 81, EXCHANGE 19, SHARE 2317, XSHARE 812, CHANGE 325 | - | 30 | 0 | -1 | 1 | 4 (11) | 11, 155, 23, 16 | [1084394, 173465, 0] | 0 | -1 |
| gen:1:3:11:4 | 516 | 1169 | 0 | 0 | 768 | MOVE_AB 336, MOVE_BA 241, SWAP 69, EXCHANGE 13, SHARE 2664, XSHARE 863, CHANGE 362 | - | 44 | 0 | -1 | 14 | 11 (17) | 17, 155, 25, 16 | [1048576, 196576, 0] | 0 | 8 |
| gen:1:3:13:2 | 218 | 752 | 0 | 0 | 277 | MOVE_AB 120, MOVE_BA 270, SWAP 27, EXCHANGE 3, SHARE 1910, XSHARE 394, CHANGE 125 | - | 31 | 0 | -1 | 2 | 6 (12) | 12, 155, 24, 16 | [1048576, 107832, 0] | 0 | -1 |
| gen:1:3:13:4 | 291 | 653 | 0 | 0 | 671 | MOVE_AB 114, MOVE_BA 297, SWAP 48, EXCHANGE 6, SHARE 2327, XSHARE 512, CHANGE 131 | - | 35 | 0 | -1 | 11 | 10 (8) | 8, 141, 26, 16 | [1048576, 180196, 0] | 0 | -1 |
| gen:1:6:8:2 | 457 | 1294 | 0 | 0 | 484 | MOVE_AB 573, MOVE_BA 235, SWAP 82, EXCHANGE 17, SHARE 2332, XSHARE 711, CHANGE 326 | - | 44 | 0 | -1 | 14 | 5 (30) | 11, 168, 22, 16 | [1048576, 52027, 0] | 0 | 8 |
| gen:1:6:8:4 | 1031 | 1364 | 0 | 0 | 2030 | MOVE_AB 1440, MOVE_BA 856, SWAP 224, EXCHANGE 26, SHARE 5767, XSHARE 1166, CHANGE 512 | - | 66 | 0 | -1 | 37 | 12 (22) | 11, 168, 24, 16 | [1048576, 180196, 0] | 0 | 8 |
| gen:1:6:11:2 | 908 | 1087 | 0 | 0 | 1341 | MOVE_AB 526, MOVE_BA 752, SWAP 113, EXCHANGE 23, SHARE 4855, XSHARE 1142, CHANGE 601 | - | 48 | 0 | -1 | 9 | 5 (31) | 11, 155, 23, 16 | [1048576, 14217, 0] | 0 | 8 |
| gen:1:6:11:4 | 469 | 1028 | 0 | 0 | 219 | MOVE_AB 320, MOVE_BA 226, SWAP 80, EXCHANGE 10, SHARE 2374, XSHARE 767, CHANGE 328 | - | 47 | 0 | -1 | 29 | 18 (29) | 29, 153, 34, 16 | [1088981, 179188, 0] | 0 | 8 |
| gen:1:6:13:2 | 517 | 1036 | 0 | 0 | 1391 | MOVE_AB 622, MOVE_BA 596, SWAP 141, EXCHANGE 26, SHARE 3502, XSHARE 799, CHANGE 360 | - | 52 | 0 | -1 | 6 | 10 (15) | 12, 155, 24, 16 | [1048576, 180196, 0] | 0 | 8 |
| gen:1:6:13:4 | 624 | 994 | 0 | 0 | 2392 | MOVE_AB 382, MOVE_BA 553, SWAP 146, EXCHANGE 20, SHARE 3626, XSHARE 1293, CHANGE 356 | - | 52 | 0 | -1 | 24 | 11 (20) | 20, 141, 27, 16 | [1048576, 180196, 0] | 0 | -1 |
| gen:1:11:8:2 | 380 | 975 | 0 | 0 | 389 | MOVE_AB 348, MOVE_BA 298, SWAP 66, EXCHANGE 13, SHARE 2796, XSHARE 722, CHANGE 251 | - | 49 | 0 | -1 | 24 | 9 (27) | 11, 168, 22, 16 | [1045895, 105001, 0] | 0 | 8 |
| gen:1:11:8:4 | 995 | 1190 | 0 | 0 | 5805 | MOVE_AB 1258, MOVE_BA 892, SWAP 262, EXCHANGE 66, SHARE 6429, XSHARE 1652, CHANGE 603 | - | 78 | 0 | -1 | 56 | 13 (32) | 11, 168, 24, 16 | [1048576, 183472, 0] | 0 | 8 |
| gen:1:11:11:2 | 765 | 971 | 0 | 0 | 1501 | MOVE_AB 522, MOVE_BA 604, SWAP 138, EXCHANGE 20, SHARE 4104, XSHARE 1126, CHANGE 431 | - | 51 | 0 | -1 | 25 | 10 (37) | 11, 155, 23, 16 | [1048576, 25962, 0] | 0 | -1 |
| gen:1:11:11:4 | 760 | 1488 | 0 | 0 | 1557 | MOVE_AB 1322, MOVE_BA 497, SWAP 217, EXCHANGE 37, SHARE 5301, XSHARE 1067, CHANGE 524 | - | 77 | 0 | -1 | 61 | 18 (29) | 29, 153, 34, 16 | [1088981, 180196, 0] | 0 | 8 |
| gen:1:11:13:2 | 309 | 1260 | 0 | 0 | 1082 | MOVE_AB 659, MOVE_BA 376, SWAP 115, EXCHANGE 14, SHARE 3084, XSHARE 888, CHANGE 280 | - | 47 | 0 | -1 | 19 | 10 (15) | 12, 155, 24, 16 | [1048576, 180196, 0] | 0 | 8 |
| gen:1:11:13:4 | 591 | 1351 | 0 | 0 | 2122 | MOVE_AB 752, MOVE_BA 580, SWAP 161, EXCHANGE 22, SHARE 5255, XSHARE 1010, CHANGE 358 | - | 69 | 0 | -1 | 48 | 13 (31) | 20, 141, 27, 16 | [1048576, 180196, 0] | 0 | 8 |
| gen:2:3:8:2 | 1010 | 1488 | 0 | 0 | 560 | MOVE_AB 621, MOVE_BA 429, SWAP 80, EXCHANGE 17, SHARE 3844, XSHARE 1263, CHANGE 543 | - | 35 | 0 | -1 | 4 | 16 (21) | 21, 2, 6, 0 | [1048576, 104308, 0] | 0 | -1 |
| gen:2:3:8:4 | 1178 | 1262 | 0 | 0 | 1046 | MOVE_AB 490, MOVE_BA 333, SWAP 101, EXCHANGE 18, SHARE 2955, XSHARE 1111, CHANGE 619 | - | 30 | 0 | -1 | 9 | 5 (15) | 11, 168, 23, 16 | [1048576, 171372, 0] | 0 | 7 |
| gen:2:3:11:2 | 697 | 1087 | 0 | 0 | 1063 | MOVE_AB 389, MOVE_BA 282, SWAP 83, EXCHANGE 26, SHARE 3074, XSHARE 1162, CHANGE 433 | - | 30 | 0 | -1 | 1 | 1 (11) | 9, 155, 19, 16 | [1048576, 172002, 0] | 0 | -1 |
| gen:2:3:11:4 | 962 | 971 | 0 | 0 | 757 | MOVE_AB 702, MOVE_BA 377, SWAP 115, EXCHANGE 22, SHARE 3816, XSHARE 1198, CHANGE 671 | - | 36 | 0 | -1 | 10 | 5 (14) | 10, 155, 24, 16 | [1048576, 186748, 0] | 0 | 7 |
| gen:2:3:13:2 | 747 | 875 | 0 | 0 | 813 | MOVE_AB 638, MOVE_BA 795, SWAP 87, EXCHANGE 18, SHARE 5699, XSHARE 892, CHANGE 414 | - | 43 | 0 | -1 | 2 | 3 (12) | 12, 140, 23, 16 | [1048576, 58541, 0] | 0 | -1 |
| gen:2:3:13:4 | 514 | 1063 | 0 | 0 | 1678 | MOVE_AB 268, MOVE_BA 315, SWAP 61, EXCHANGE 10, SHARE 3757, XSHARE 818, CHANGE 357 | - | 38 | 0 | -1 | 12 | 9 (15) | 14, 141, 25, 16 | [1048576, 167092, 0] | 0 | -1 |
| gen:2:6:8:2 | 2636 | 1625 | 0 | 0 | 3452 | MOVE_AB 2191, MOVE_BA 2121, SWAP 364, EXCHANGE 61, SHARE 12713, XSHARE 3082, CHANGE 1587 | - | 76 | 0 | -1 | 18 | 5 (26) | 59, 124, 21, 16 | [1048576, 45740, 0] | 0 | -1 |
| gen:2:6:8:4 | 4071 | 2522 | 0 | 0 | 6804 | MOVE_AB 3788, MOVE_BA 2660, SWAP 525, EXCHANGE 103, SHARE 17094, XSHARE 4243, CHANGE 2413 | - | 105 | 0 | -1 | 48 | 17 (27) | 27, 136, 26, 16 | [1048576, 170368, 0] | 0 | -1 |
| gen:2:6:11:2 | 3226 | 1723 | 0 | 0 | 3368 | MOVE_AB 4608, MOVE_BA 2811, SWAP 460, EXCHANGE 88, SHARE 18100, XSHARE 3678, CHANGE 1734 | - | 104 | 0 | -1 | 22 | 7 (57) | 31, 120, 21, 16 | [1048576, 54892, 0] | 0 | -1 |
| gen:2:6:11:4 | 2508 | 2988 | 0 | 0 | 3902 | MOVE_AB 2403, MOVE_BA 1278, SWAP 297, EXCHANGE 77, SHARE 11916, XSHARE 3323, CHANGE 1688 | - | 78 | 0 | -1 | 34 | 12 (24) | 10, 155, 24, 16 | [1048576, 180196, 0] | 0 | -1 |
| gen:2:6:13:2 | 2527 | 1310 | 0 | 0 | 3586 | MOVE_AB 2574, MOVE_BA 2251, SWAP 363, EXCHANGE 59, SHARE 16868, XSHARE 3295, CHANGE 1510 | - | 101 | 0 | -1 | 22 | 6 (78) | 78, 125, 22, 16 | [1048576, 21496, 0] | 0 | -1 |
| gen:2:6:13:4 | 2966 | 1718 | 0 | 0 | 5332 | MOVE_AB 3627, MOVE_BA 1830, SWAP 492, EXCHANGE 83, SHARE 18837, XSHARE 3760, CHANGE 1872 | - | 111 | 0 | -1 | 39 | 14 (25) | 25, 155, 31, 16 | [1048576, 173644, 0] | 0 | -1 |
| gen:2:11:8:2 | 1849 | 1482 | 0 | 0 | 1659 | MOVE_AB 1407, MOVE_BA 1232, SWAP 233, EXCHANGE 49, SHARE 7836, XSHARE 2254, CHANGE 1069 | - | 60 | 0 | -1 | 26 | 11 (29) | 34, 154, 21, 16 | [1048576, 36567, 0] | 0 | -1 |
| gen:2:11:8:4 | 2964 | 2782 | 1 | 0 | 2145 | MOVE_AB 2555, MOVE_BA 1795, SWAP 378, EXCHANGE 70, SHARE 9336, XSHARE 2978, CHANGE 1727 | - | 76 | 0 | -1 | 56 | 22 (51) | 27, 136, 26, 16 | [1048576, 72967, 0] | 0 | 7 |
| gen:2:11:11:2 | 1722 | 2650 | 2 | 0 | 2626 | MOVE_AB 1527, MOVE_BA 912, SWAP 253, EXCHANGE 42, SHARE 8468, XSHARE 2567, CHANGE 1323 | - | 62 | 0 | -1 | 30 | 9 (41) | 41, 116, 22, 16 | [1048576, 66826, 0] | 0 | 7 |
| gen:2:11:11:4 | 2921 | 4366 | 0 | 0 | 2856 | MOVE_AB 2342, MOVE_BA 1350, SWAP 366, EXCHANGE 53, SHARE 10649, XSHARE 3252, CHANGE 2035 | - | 76 | 0 | -1 | 53 | 19 (44) | 10, 155, 24, 16 | [1048576, 180196, 0] | 0 | 8 |
| gen:2:11:13:2 | 995 | 1673 | 1 | 0 | 2141 | MOVE_AB 673, MOVE_BA 858, SWAP 163, EXCHANGE 24, SHARE 5675, XSHARE 1320, CHANGE 672 | - | 46 | 0 | -1 | 19 | 11 (39) | 24, 155, 25, 16 | [1048576, 4738, 0] | 0 | -1 |
| gen:2:11:13:4 | 1664 | 1539 | 0 | 0 | 1708 | MOVE_AB 1468, MOVE_BA 954, SWAP 229, EXCHANGE 47, SHARE 8483, XSHARE 2032, CHANGE 1241 | - | 70 | 0 | -1 | 50 | 17 (50) | 25, 155, 31, 16 | [1048576, 68498, 0] | 0 | -1 |

**game**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| game:fill | 30 | -1 | - | 0 | 0 | 0 | 0 | 31828 | 23 | 0 | 0 (0) | 272 | 0 | -1 | 0 | 0 | 143 |
| game:fill_10 | 10 | -1 | - | 0 | 0 | 0 | 0 | 19531 | 23 | 0 | 0 (0) | 114 | 0 | -1 | 0 | 0 | 111 |
| game:laid_scaled | 10 | -1 | - | 35 | 0 | 0 | 0 | 60877 | 33 | 0 | 0 (0) | 253 | 0 | -1 | 0 | 0 | 209 |
| game:poured | 40 | -1 | - | 86 | 0 | 0 | 0 | 146865 | 33 | 0 | 564 (1) | 519 | 124 | -1 | 0 | 0 | 225 |
| game:calm | 0 | -1 | - | 0 | 0 | 0 | 0 | 0 | 23 | 0 | 0 (0) | 192 | 0 | -1 | 0 | 0 | 0 |
| game:level | 10 | -1 | - | 0 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 228 | 0 | -1 | 0 | 0 | 2 |

**game**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| game:fill | 0 | 114 | 0 | 0 | 0 | MOVE_AB 281, MOVE_BA 291, SHARE 3777 | - | 68 | 0 | -1 | 27 | 8 (33) | 16, 6768, 22, 16 | [1010567, 543832, 0] | 0 | -2 |
| game:fill_10 | 0 | 87 | 0 | 0 | 0 | MOVE_AB 142, MOVE_BA 171, SHARE 3503 | - | 55 | 0 | -1 | 8 | 6 (16) | 16, 6768, 22, 16 | [1048574, 543832, 0] | 0 | -2 |
| game:laid_scaled | 165 | 345 | 0 | 0 | 509 | MOVE_AB 252, MOVE_BA 133, SWAP 96, EXCHANGE 4, SHARE 30472, XSHARE 317, CHANGE 104 | - | 97 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 68 |
| game:poured | 2639 | 1409 | 0 | 0 | 9231 | MOVE_AB 2374, MOVE_BA 1986, SWAP 694, EXCHANGE 101, SHARE 26638, XSHARE 4249, CHANGE 1644 | - | -1 | 0 | -1 | 14 | 9 (50) | 28, 6768, 23, 16 | [1048576, 534004, 0] | 0 | -1 |
| game:calm | 0 | 2 | 0 | 0 | 0 | - | - | 2 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| game:level | 0 | 11 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 68 |

**sink**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sink:1 | 0 | -1 | - | 7 | 0 | 0 | 0 | 12174 | 6 | 0 | 0 (0) | 336 | 0 | -1 | 0 | 0 | 2 |
| sink:mercury_in_water | 0 | -1 | - | 45 | 0 | 0 | 0 | 25862 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 151 |
| sink:mercury_in_oil | 0 | -1 | - | 103 | 0 | 0 | 0 | 29005 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 349 |
| sink:mercury_in_acid | 0 | -1 | - | 62 | 0 | 0 | 0 | 6952 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 209 |
| sink:sand_in_water | 0 | -1 | - | 69 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 230 |
| sink:grain_in_water | 0 | -1 | - | 69 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1681 | 0 | -1 | 0 | 0 | 222 |
| sink:water_in_mercury | 0 | -1 | - | 23 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 76 |
| sink:oil_in_water | 0 | -1 | - | -1 | 0 | 0 | 0 | 0 | 5 | 0 | 2097152 (1) | 1680 | 0 | -1 | 0 | 0 | 661 |
| sink:cell_of_mercury_in_water | 0 | -1 | - | 45 | 0 | 0 | 0 | 23669 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 153 |

**sink**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sink:1 | 75 | 53 | 0 | 0 | 2 | MOVE_AB 2, MOVE_BA 5, SWAP 6, SHARE 240 | [336, 0, 6, 1] | 9 | 0 | -1 | - | - | - | - | - | 10 |
| sink:mercury_in_water | 511 | 47 | 0 | 0 | 0 | MOVE_AB 5, MOVE_BA 11, SWAP 41, SHARE 267 | [2140, 0, 41, 0] | 46 | 0 | -1 | - | - | - | - | - | 70 |
| sink:mercury_in_oil | 1209 | 99 | 0 | 0 | 149 | MOVE_AB 24, MOVE_BA 4, SWAP 47, SHARE 422 | [4931, 0, 41, 8] | 104 | 0 | -1 | - | - | - | - | - | 70 |
| sink:mercury_in_acid | 712 | 26 | 0 | 0 | 0 | SWAP 41, SHARE 136 | [2944, 0, 41, 0] | 63 | 0 | -1 | - | - | - | - | - | 70 |
| sink:sand_in_water | 800 | 26 | 0 | 0 | 0 | SWAP 41 | [3290, 0, 41, 0] | 70 | 0 | -1 | - | - | - | - | - | 70 |
| sink:grain_in_water | 800 | 30 | 0 | 0 | 0 | CHANGE 41 | [3290, 0, 41, 0] | 70 | 0 | -1 | - | - | - | - | - | 70 |
| sink:water_in_mercury | 246 | 26 | 0 | 0 | 0 | SWAP 41 | [1089, 0, 41, 0] | 24 | 0 | -1 | - | - | - | - | - | 29 |
| sink:oil_in_water | 2380 | 26 | 0 | 0 | 0 | SWAP 39 | [9539, 0, 39, 0] | -1 | 0 | -1 | - | - | - | - | - | -1 |
| sink:cell_of_mercury_in_water | 2554 | 197 | 0 | 0 | 1019 | SWAP 124, SHARE 61, XSHARE 98, CHANGE 213 | [1617, 0, 41, 2] | 47 | 0 | -1 | - | - | - | - | - | 70 |

**width**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | 184 | -1 | - | 0 | 28 | 5 | 173 | 5153937 | 92 | 0 | 0 (0) | 18275 | 17853 | -1 | 0 | 0 | 15566 |
| width:90:Water | 0 | -1 | - | 0 | 0 | 0 | 0 | 96319 | 90 | 0 | 0 (0) | 1080 | 817 | -1 | 0 | 0 | 1278 |
| width:90:Oil | 0 | -1 | - | 0 | 0 | 0 | 0 | 173513 | 90 | 0 | 0 (0) | 1080 | 822 | -1 | 0 | 0 | 1245 |
| width:90:Acid | 0 | -1 | - | 0 | 0 | 0 | 0 | 121723 | 90 | 0 | 0 (0) | 1080 | 788 | -1 | 0 | 0 | 1287 |
| width:90:Mercury | 0 | -1 | - | 0 | 0 | 0 | 0 | 149606 | 90 | 0 | 0 (0) | 1080 | 748 | -1 | 0 | 0 | 1086 |
| width:64:Water | 0 | -1 | - | 0 | 0 | 0 | 0 | 103416 | 64 | 0 | 0 (0) | 768 | 588 | -1 | 0 | 0 | 920 |
| width:64:Oil | 0 | -1 | - | 0 | 0 | 0 | 0 | 146088 | 64 | 0 | 0 (0) | 768 | 575 | -1 | 0 | 0 | 920 |
| width:64:Acid | 0 | -1 | - | 0 | 0 | 0 | 0 | 119147 | 64 | 0 | 0 (0) | 768 | 573 | -1 | 0 | 0 | 1022 |
| width:64:Mercury | 0 | -1 | - | 0 | 0 | 0 | 0 | 110317 | 64 | 0 | 0 (0) | 768 | 504 | -1 | 0 | 0 | 843 |
| width:33:Water | 0 | -1 | - | 0 | 0 | 0 | 0 | 66272 | 33 | 0 | 0 (0) | 396 | 296 | -1 | 0 | 0 | 240 |
| width:33:Oil | 0 | -1 | - | 0 | 0 | 0 | 0 | 91187 | 33 | 0 | 0 (0) | 396 | 310 | -1 | 0 | 0 | 237 |
| width:33:Acid | 0 | -1 | - | 0 | 0 | 0 | 0 | 143990 | 33 | 0 | 0 (0) | 396 | 302 | -1 | 0 | 0 | 241 |
| width:33:Mercury | 0 | -1 | - | 0 | 0 | 0 | 0 | 148981 | 33 | 0 | 0 (0) | 396 | 274 | -1 | 0 | 0 | 198 |
| width:16:Water | 0 | -1 | - | 0 | 0 | 0 | 0 | 87243 | 16 | 0 | 0 (0) | 192 | 139 | -1 | 0 | 0 | 113 |
| width:16:Oil | 0 | -1 | - | 0 | 0 | 0 | 0 | 113410 | 16 | 0 | 0 (0) | 192 | 122 | -1 | 0 | 0 | 115 |
| width:16:Acid | 0 | -1 | - | 0 | 0 | 0 | 0 | 162009 | 16 | 0 | 0 (0) | 192 | 144 | -1 | 0 | 0 | 115 |
| width:16:Mercury | 0 | -1 | - | 0 | 0 | 0 | 0 | 34565 | 16 | 0 | 0 (0) | 192 | 124 | -1 | 0 | 0 | 96 |

**width**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | 0 | 1346 | 0 | 0 | 0 | MOVE_AB 779329, MOVE_BA 845871, SHARE 16619714 | - | -1 | 0 | -1 | 307 | 45 (454) | 299, 3803, 22, 16 | [1421367, 464440, 25] | 0 | -2 |
| width:90:Water | 0 | 114 | 0 | 0 | 0 | MOVE_AB 151815, MOVE_BA 194708, SHARE 1868183 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:90:Oil | 0 | 104 | 0 | 0 | 0 | MOVE_AB 117031, MOVE_BA 158836, SHARE 1856201 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:90:Acid | 0 | 101 | 0 | 0 | 0 | MOVE_AB 140417, MOVE_BA 184594, SHARE 1898312 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:90:Mercury | 0 | 116 | 0 | 0 | 0 | MOVE_AB 40951, MOVE_BA 59498, SHARE 800666 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Water | 0 | 104 | 0 | 0 | 0 | MOVE_AB 122775, MOVE_BA 156367, SHARE 1433711 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Oil | 0 | 87 | 0 | 0 | 0 | MOVE_AB 104212, MOVE_BA 141842, SHARE 1528926 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Acid | 0 | 92 | 0 | 0 | 0 | MOVE_AB 116248, MOVE_BA 152596, SHARE 1486743 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Mercury | 0 | 126 | 0 | 0 | 0 | MOVE_AB 31969, MOVE_BA 45898, SHARE 578789 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Water | 0 | 102 | 0 | 0 | 0 | MOVE_AB 32315, MOVE_BA 41374, SHARE 373208 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Oil | 0 | 77 | 0 | 0 | 0 | MOVE_AB 28113, MOVE_BA 38153, SHARE 408072 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Acid | 0 | 87 | 0 | 0 | 0 | MOVE_AB 30126, MOVE_BA 39186, SHARE 387442 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Mercury | 0 | 109 | 0 | 0 | 0 | MOVE_AB 7267, MOVE_BA 10592, SHARE 139251 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:16:Water | 0 | 92 | 0 | 0 | 0 | MOVE_AB 15502, MOVE_BA 19604, SHARE 176647 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:16:Oil | 0 | 77 | 0 | 0 | 0 | MOVE_AB 13656, MOVE_BA 18922, SHARE 198756 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:16:Acid | 0 | 87 | 0 | 0 | 0 | MOVE_AB 14585, MOVE_BA 18841, SHARE 185447 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:16:Mercury | 0 | 89 | 0 | 0 | 0 | MOVE_AB 3449, MOVE_BA 4691, SHARE 62744 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |

**deep**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| deep:Water | 0 | -1 | - | 0 | 20 | 0 | 82 | 8747051 | 16 | 0 | 0 (0) | 5708 | 5606 | -1 | 0 | 0 | 515 |
| deep:Mercury | 0 | -1 | - | 0 | 8 | 5 | 218 | 7196677 | 16 | 0 | 0 (0) | 6068 | 5984 | -1 | 0 | 0 | 479 |

**deep**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| deep:Water | 0 | 569 | 0 | 0 | 0 | MOVE_AB 37731, MOVE_BA 49309, SHARE 675069 | - | -1 | 0 | -1 | 47 | 54 (1) | 7, 160, 9, 0 | [1499434, 61582, 24] | 0 | -2 |
| deep:Mercury | 0 | 1705 | 1 | 25 | 0 | MOVE_AB 55733, MOVE_BA 67856, SHARE 317516 | - | -1 | 0 | -1 | 31 | 54 (1) | 24, 176, 10, 0 | [3528570, 84192, 35] | 0 | -2 |

**odd**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| odd:pocket | 0 | 22 | 22 | 0 | 0 | 0 | 0 | 266874 | 12 | 0 | 0 (0) | 300 | 0 | 1 | 0 | 0 | 7 |
| odd:sealed | 0 | 5 | 5 | 0 | 5 | 0 | 0 | 16772 | 6 | 0 | 0 (0) | 204 | 0 | 1 | 0 | 0 | 1 |
| odd:three | 60 | 182 | 122 | 80 | 0 | 0 | 0 | 63508 | 33 | 14847 | 0 (0) | 685 | 0 | 1 | 0 | 0 | 769 |
| odd:pile | 0 | 37 | 37 | 9 | 0 | 0 | 0 | 15129 | 12 | 0 | 0 (0) | 448 | 0 | 1 | 0 | 0 | 32 |

**odd**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| odd:pocket | 0 | 46 | 0 | 0 | 0 | MOVE_AB 194, MOVE_BA 195, SHARE 2317 | - | 22 | 0 | -1 | - | - | - | - | - | -2 |
| odd:sealed | 0 | 43 | 0 | 0 | 0 | MOVE_AB 15, SHARE 542 | - | 5 | 0 | -1 | - | - | - | - | - | -2 |
| odd:three | 5926 | 4785 | 4 | 0 | 83578 | MOVE_AB 3109, MOVE_BA 3589, SWAP 1374, EXCHANGE 155, SHARE 76477, XSHARE 15320, CHANGE 14890 | - | 182 | 0 | -1 | 31 | 6 (59) | 61, 6682, 21, 16 | [1048576, 596296, 0] | 0 | -1 |
| odd:pile | 2917 | 732 | 0 | 0 | 1633 | MOVE_AB 156, MOVE_BA 188, SWAP 101, EXCHANGE 21, SHARE 2280, XSHARE 5809, CHANGE 891 | - | 37 | 0 | -1 | - | - | - | - | - | 8 |

**flips**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| gen:2:6:8:2 | 15 | 76 | 61 | 71 | 0 | 0 | 0 | 10724 | 11 | 0 | 0 (0) | 249 | 0 | 1 | 0 | 0 | 53 |
| gen:2:6:11:2 | 15 | 104 | 89 | 99 | 0 | 0 | 0 | 10531 | 11 | 0 | 0 (0) | 238 | 0 | 1 | 0 | 0 | 75 |
| gen:2:6:11:4 | 27 | 78 | 51 | 76 | 0 | 0 | 0 | 9946 | 11 | 55677 | 0 (0) | 241 | 0 | 1 | 0 | 0 | 50 |
| fill:7/16 | 10 | 30 | 20 | 0 | 0 | 0 | 0 | 3503 | 7 | 0 | 0 (0) | 99 | 0 | 1 | 0 | 0 | 3 |

**flips**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| gen:2:6:8:2 | 2636 | 1625 | 0 | 0 | 3452 | MOVE_AB 2191, MOVE_BA 2121, SWAP 364, EXCHANGE 61, SHARE 12713, XSHARE 3082, CHANGE 1587 | - | 76 | 0 | -1 | 18 | 5 (26) | 59, 124, 21, 16 | [1048576, 45740, 0] | 0 | -1 |
| gen:2:6:11:2 | 3226 | 1723 | 0 | 0 | 3368 | MOVE_AB 4608, MOVE_BA 2811, SWAP 460, EXCHANGE 88, SHARE 18100, XSHARE 3678, CHANGE 1734 | - | 104 | 0 | -1 | 22 | 7 (57) | 31, 120, 21, 16 | [1048576, 54892, 0] | 0 | -1 |
| gen:2:6:11:4 | 2508 | 2988 | 0 | 0 | 3902 | MOVE_AB 2403, MOVE_BA 1278, SWAP 297, EXCHANGE 77, SHARE 11916, XSHARE 3323, CHANGE 1688 | - | 78 | 0 | -1 | 34 | 12 (24) | 10, 155, 24, 16 | [1048576, 180196, 0] | 0 | -1 |
| fill:7/16 | 0 | 80 | 0 | 0 | 0 | MOVE_AB 24, MOVE_BA 36, SHARE 265 | - | 30 | 0 | -1 | 8 | 5 (7) | 7, 168, 21, 16 | [1032193, 196576, 0] | 0 | -2 |

**order**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| order:a1 | 13 | -1 | - | 48 | 0 | 0 | 0 | 14788 | 11 | 0 | 0 (0) | 170 | 0 | -1 | 0 | 0 | 40 |
| order:gen:2:6:13:2 | 15 | -1 | - | -1 | 0 | 0 | 2 | 1115369 | 11 | 0 | 209776 (3) | 244 | 130 | -1 | 0 | 0 | 68 |
| order:a3:5 | 13 | -1 | - | 111 | 0 | 0 | 0 | 3148 | 11 | 0 | 0 (0) | 139 | 0 | -1 | 0 | 0 | 81 |
| order:fill:11/16 | 10 | -1 | - | 0 | 0 | 0 | 0 | 6548 | 7 | 277846 | 0 (0) | 117 | 0 | -1 | 0 | 0 | 6 |

**order**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| order:a1 | 813 | 1018 | 0 | 0 | 5380 | MOVE_AB 598, MOVE_BA 570, SWAP 190, EXCHANGE 43, SHARE 5012, XSHARE 1127, CHANGE 417 | - | 56 | 0 | -1 | 9 | 2 (11) | 11, 168, 22, 16 | [1048576, 199852, 0] | 0 | -1 |
| order:gen:2:6:13:2 | 1630 | 1110 | 0 | 0 | 2301 | MOVE_AB 1672, MOVE_BA 1477, SWAP 229, EXCHANGE 48, SHARE 9261, XSHARE 2065, CHANGE 1056 | - | -1 | 0 | -1 | 16 | 3 (12) | 12, 140, 21, 16 | [1048576, 167092, 0] | 0 | -1 |
| order:a3:5 | 635 | 3919 | 0 | 0 | 6135 | MOVE_AB 1360, MOVE_BA 1095, SWAP 372, EXCHANGE 100, SHARE 12932, XSHARE 2144, CHANGE 443 | - | -1 | 0 | -1 | 15 | 4 (99) | 9, 168, 20, 16 | [1048576, 55578, 0] | 0 | -1 |
| order:fill:11/16 | 0 | 83 | 0 | 0 | 0 | MOVE_AB 83, MOVE_BA 52, SHARE 316 | - | 27 | 0 | -1 | 3 | 1 (6) | 6, 168, 17, 16 | [901122, 186748, 0] | 0 | -2 |

**outside**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| lay:2:m | 10 | 25 | 15 | 0 | 0 | 0 | 0 | 14364 | 11 | 0 | 0 (0) | 66 | 0 | 1 | 0 | 0 | 2 |
| lay:4:m | 10 | -1 | - | -1 | 0 | 0 | 0 | 112862 | 11 | 0 | 37280 (1) | 130 | 67 | -1 | 0 | 0 | 91 |
| lay:6:m | 10 | 24 | 14 | 0 | 0 | 0 | 0 | 18340 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 2 |
| t3:1 | 10 | 25 | 15 | 16 | 0 | 0 | 0 | 56794 | 11 | 0 | 0 (0) | 84 | 0 | 1 | 0 | 0 | 2 |
| a1w | 13 | 30 | 17 | 0 | 0 | 0 | 0 | 5885 | 11 | 0 | 0 (0) | 165 | 0 | 1 | 0 | 0 | 5 |
| thin:2:m | 10 | 12 | 2 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 54 | 0 | 1 | 0 | 0 | 0 |
| thin:4:m | 10 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 0 |
| thin:6:m | 10 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 0 |

**outside**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| lay:2:m | 0 | 22 | 0 | 0 | 0 | MOVE_AB 9, MOVE_BA 3, SHARE 1399 | - | 25 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| lay:4:m | 3374 | 1144 | 2 | 0 | 19298 | MOVE_AB 3085, MOVE_BA 3318, SWAP 1623, EXCHANGE 107, SHARE 44650, XSHARE 6248, CHANGE 1944 | - | -1 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -1 |
| lay:6:m | 0 | 25 | 0 | 0 | 0 | MOVE_AB 8, MOVE_BA 5, SHARE 1383 | - | 24 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| t3:1 | 18 | 201 | 0 | 0 | 777 | MOVE_AB 69, MOVE_BA 9, SWAP 59, EXCHANGE 2, SHARE 1510, XSHARE 47, CHANGE 12 | - | 25 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -1 |
| a1w | 0 | 94 | 0 | 0 | 0 | MOVE_AB 246, MOVE_BA 198, SHARE 1527 | - | 30 | 0 | -1 | 5 | 2 (16) | 11, 168, 21, 16 | [1045010, 103748, 0] | 0 | -2 |
| thin:2:m | 0 | 7 | 0 | 0 | 0 | - | - | 12 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| thin:4:m | 0 | 11 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| thin:6:m | 0 | 13 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |

**heap**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| heap:Mercury | 0 | 5 | 5 | 0 | 0 | 0 | 0 | 15242 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 1 |
| heap:Water | 0 | 13 | 13 | 0 | 0 | 0 | 0 | 18078 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 3 |
| heap:Acid | 0 | 17 | 17 | 0 | 0 | 0 | 0 | 18588 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 4 |
| heap:Oil | 0 | 32 | 32 | 0 | 0 | 0 | 0 | 19398 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 8 |

**heap**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| heap:Mercury | 0 | 33 | 0 | 0 | 0 | SHARE 439 | - | 5 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| heap:Water | 0 | 33 | 0 | 0 | 0 | SHARE 1268 | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| heap:Acid | 0 | 33 | 0 | 0 | 0 | SHARE 1813 | - | 17 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| heap:Oil | 0 | 33 | 0 | 0 | 0 | SHARE 3452 | - | 32 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |

**slack**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| slack | 0 | -1 | - | 0 | 0 | 0 | 0 | 28489 | 12 | 0 | 0 (0) | 2650 | 5 | -1 | 0 | 0 | 155 |

**slack**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| slack | 0 | 97 | 0 | 0 | 0 | MOVE_AB 504, MOVE_BA 732, SHARE 9945 | - | -1 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |

**motion**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| motion:bubble | 3 | 14 | 11 | 0 | 0 | 0 | 0 | 16530 | 11 | 0 | 0 (0) | 64 | 0 | 1 | 0 | 0 | 1 |
| motion:wash | 10 | 24 | 14 | 15 | 0 | 0 | 0 | 6584 | 5 | 49559 | 0 (0) | 77 | 0 | 1 | 0 | 0 | 2 |

**motion**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| motion:bubble | 0 | 50 | 0 | 0 | 0 | MOVE_AB 6, MOVE_BA 12, SHARE 292 | - | 14 | 0 | -1 | 1 | 1 (7) | - | [1048576, 15773, 0] | 0 | -2 |
| motion:wash | 1 | 159 | 0 | 0 | 0 | MOVE_AB 47, MOVE_BA 14, SWAP 4, SHARE 176 | - | 24 | 0 | -1 | 10 | 9 (12) | 12, 151, 22, 16 | [1048576, 196576, 0] | 0 | -2 |

**eruption**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| eruption:water | 0 | -1 | - | -1 | - | - | - | - | - | - | - | - | - | -1 | 0 | 0 | 0 |
| eruption:mercury | 0 | -1 | - | -1 | - | - | - | - | - | - | - | - | - | -1 | 0 | 0 | 0 |

**trap**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| trap | 0 | 2 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 (0) | 8 | 0 | 1 | 0 | 0 | 0 |

**trap**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| trap | 0 | 6 | 0 | 0 | 0 | SHARE 1 | - | 2 | 0 | -1 | - | - | - | - | - | -2 |

**sliver**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sliver:8:1 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 10 |
| sliver:8:7 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 0 |
| sliver:8:50 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 0 |
| sliver:8:313 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 0 |
| sliver:16:1 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 7 |
| sliver:16:7 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 3 |
| sliver:16:50 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 0 |
| sliver:16:313 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 0 |
| sliver:33:1 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 3 |
| sliver:33:7 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 1 |
| sliver:33:50 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 0 |
| sliver:33:313 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 0 |

**sliver**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sliver:8:1 | 0 | 673 | 537 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:8:7 | 0 | 673 | 16 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:8:50 | 0 | 672 | 1 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:8:313 | 0 | 147 | 0 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:1 | 0 | 673 | 433 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:7 | 0 | 673 | 153 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:50 | 0 | 672 | 1 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:313 | 0 | 147 | 0 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:1 | 0 | 673 | 112 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:7 | 0 | 673 | 41 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:50 | 0 | 672 | 1 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:313 | 0 | 147 | 0 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |

## Run of record: amendment 1's laws as built (2026-12-20)

This section is the record of the first run of every set on the tree with amendment 1's laws built in (`docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md`, section 5). It ran on Godot 4.8 on 2026-12-20, from 16:49 to 19:00; its logs are in `logs/record/`. The tree is the working tree as the amendment's building left it, **not committed**: the commit waits on the owner's reading of this section. (Updated 2026-12-21: the owner read it and decided both findings; the last bullet of "At a glance" says how, and the tree is committed with this report. The text below stands as written on 2026-12-20, with a dated paragraph where a decision changed what is true of the tree.)

**At a glance.**

- **The gates: all 109 gate lines pass** (`logs/record/gates.log`, the gates read back over the 161 rows of the 47 job logs). No hard gate and no counted gate is lost.
- **Open finding 1: a still pool whose pressure solve cycles never sleeps.** In a pool about five rows deep or more, a step in one cell's density (an eighth of a cell of mercury on the floor is enough) can leave the integer pressure solve flipping between two fields in every substep; the solver then reports a change and never sleeps, though nothing moves. The record holds it in four scenes of the `sink` set, where no gate reads sleep. A remedy was tried on copies of the tree and is not in it: on the copy the whole record comes back row for row, with those four scenes asleep and nothing else changed ("Open findings", below).
- **Open finding 2: a film's front can pump a floor particle back and forth.** Where a thin film stops short of a wall, the film's own pressure pushes one particle of the full row under its front over a cell face and the settle stage puts it back, every second substep. In `width:33:Oil` this lasts to tick 1 260; in `width:90:Oil` it closes into an exact cycle and never ends. Nothing was tried against it (below).
- **Two figures reported as measured, neither a gate:**
  - K8's reading (d) in `pour2:wm`, water poured onto mercury: asleep **110 ticks after its stop, against the design's 100**. The amendment forecast this figure; the owner took K8's sleep clause as a reading with no verdict (C22) on 2026-12-14.
  - The sixteen re-laid width boxes: under the amendment's laws the film runs further and sleeps later than under the laws as built (water at 16, 33, 64 and 90 columns first asleep at ticks 27, 128, 363 and 580, against 21, 42, 95 and 224 as built), and four of the sixteen are not asleep when their runs end: two cut by the set's cap, two held by finding 2. The amendment gave no forecast for these boxes under its own laws.
- Both findings and both figures go to the owner. The gates passing and the findings being open are both true.
- **Decided by the owner on 2026-12-21.** Finding 1 is closed: remedy A is adopted, the solver's flag is judged over the whole solve (the liquids design's 6.3 and 6.4 as amended that day), and the tree committed with this report carries it, built with its tests. The record of that tree is the run of 2026-12-20 on the remedy's copy (`diagnosis/a7/task-A7-remedy-logs/record_a/`): this record's rows word for word but for the time field, except the four mercury rows of the `sink` set, which sleep at ticks 46, 46, 63 and 103; no end hash differs and the gates are 109 of 109. Finding 2 stays open: the tree is committed with it recorded, and a design round on it comes before the device tasks.
- **Finding 2 closed (2026-12-22).** The design round found that the pump needs a lump above a quarter of a cell at a film's front, which only a bare twin keeps: the game gives every tick its boundary, whose walk divides it. No law changed (amendment 2 of the design, approved by the owner on 2026-12-21). The probe now runs the twenty width boxes as the game runs a tick, twelve substeps and then the boundary (`--boundary=off` runs them bare); on the tree every one is at rest with the film at the wall, the width set's five gates pass over 21 rows with 21 at rest, and two unit tests hold the cause. The record is the section at the end of this file, "The width boxes as the game runs a tick: finding 2 closed (2026-12-22)", its logs in `logs/record_width/`.

### Open findings

Neither finding is read by a gate, and neither was seen by the owner before this report. Their records are in `diagnosis/a7/` (its `README.md` says what each file is); the paths below are under it.

#### 1. A still pool whose pressure solve cycles never sleeps

**What happens.** The solver sleeps when a substep changes nothing. The pressure solve (stage 8, forty integer Jacobi sweeps a substep) can be caught in an exact alternation between two pressure fields a few quanta apart, a checkerboard over the deeper rows of the pool. Forty being even, each substep ends on the field it began with and the state hash stands; but every sweep stores in some cell a value other than the one it read, and that sets the solver's "changed" flag, so the pool never sleeps though no particle word is stored.

**Where the record shows it.** In four scenes of the `sink` set, the set in which a tracer sinks or rises through a still pool and the run goes on six ticks after it arrives; in these four the tracer is mercury (a particle, or in one scene a whole cell) sinking through water, acid or oil. In each, every tick after the arrival ran all twelve of its substeps, and at the end no particle moves and no velocity word is other than 0; none ever sleeps (first sleep -1):

| scene | the tracer arrived (substep) | ticks run | substeps run in each of the six ticks after the arrival | at the end: moving, nonzero, top speed | first sleep | on the remedy's copy: first sleep, ticks run, end hash equal |
| --- | --- | --- | --- | --- | --- | --- |
| sink:mercury_in_water | 532 | 50 | 12, 12, 12, 12, 12, 12 | 0, 0, 0 | -1 | 46, 46, yes |
| sink:cell_of_mercury_in_water | 532 | 50 | 12, 12, 12, 12, 12, 12 | 0, 0, 0 | -1 | 46, 46, yes |
| sink:mercury_in_acid | 733 | 67 | 12, 12, 12, 12, 12, 12 | 0, 0, 0 | -1 | 63, 63, yes |
| sink:mercury_in_oil | 1221 | 107 | 12, 12, 12, 12, 12, 12 | 0, 0, 0 | -1 | 103, 103, yes |

(The last column is from the run of these jobs on a copy of the tree with the remedy below, `task-A7-remedy-logs/probe_compare.txt`: the four rows sleep, and each ends on the record's own end hash.) **No gate reads sleep in the `sink` set**: K9 reads the tracer's passage, and H3 to H5 read only the scenes at rest, of which the set has none ("0 at rest" in its lines). That is how all 109 gate lines passed with these four rows awake.

**Since which law.** A still pool kept awake by the pressure solve alone is older than the amendment (measured on two older trees, below; that it is the same two-field cycle there is the diagnosis's inference); the amendment's density law (S25: a cell presses with its liquid taken as stratified, a held minority particle weighing as itself) is what leads a small drop of mercury into it. The unit test's pool (six columns by seven rows of water, an eighth of a cell of mercury sinking to the floor), run on the tree at each step of the amendment's building (the laws in the order they were built: S19, a cell that holds liquid or sediment is led by it and not by its gas; S20, a pressure field at rest changes no particle by its change; S21 and S22, liquid at rest in a top cell under half full presses on what bears it; S24, a vertical face between two full cells weighs by the lower cell; S25, above) (`task-A7-diag1-logs/d1b_t_*.log`, `d1b_wti.log`):

| tree | first substep asleep |
| --- | --- |
| before the settle stage was wired in | 138 |
| the settle stage wired in, no law of the amendment | 81 |
| with S19 and S20 | 81 |
| with S21, S22 and S24 as well | 124 |
| with S25 as well | never (6 000 substeps) |
| the working tree, the record's laws | never (6 000 substeps) |

After substep 77 no particle word is stored. When the drop reaches the floor, S25 steps that cell's inverse density from 65 536 to 54 827 on a pressure field that was exactly converged, and the next substep's sweeps fall into the cycle: 1 200 flips a substep (40 sweeps by 30 cells, rows 6 to 10), at most 11 quanta (`task-A7-diag1-report.md`, item 1). Before S25 a lone eighth of mercury weighed as the water around it, and the solve never saw a heavy cell. The lock itself is older: on the tree before the settle stage was wired in and on the tree with it wired in but no law of the amendment, a whole cell of mercury on the floor of the same pool, started from the same field at rest, stays awake to the end with 1 680 flips a substep and no particle stored (`d1c_tree_t_84ef44e_full.log`, `d1c_tree_t_65e9fc6_full.log`; that it is the same two-field cycle is the diagnosis's inference, the field was not printed). With S24 the same whole cell rests at substep 28, and on the tree of the record at 29; S25 then makes a single eighth a step of the size that falls in. Why the sweep cannot leave the cycle, as the diagnosis inferred it: the checkerboard is the Jacobi relaxation's slowest mode, its decay in one sweep (1.3 percent for this pool) is under the one quantum the integer division drops, and the stopping rule's dead band (`P_SETTLE_Q`, one quantum) cannot hold a cell whose two values differ by more (here by up to 11).

**How wide.** Eighteen pools laid at rest by hand, 2 400 substeps each, on the tree as it is (`task-A7-remedy-logs/w1_compare_three.txt`). Eight never rest: six columns by seven rows, by five, five by seven and nine by seven with an eighth of mercury on the floor; six by seven and 24 by 10 with a quarter; nine by twelve with a whole cell; six by seven started from the cycle's own field. Ten rest: pools two, three and four rows deep; 16 by 7 and 16 by 12 with an eighth; a grain of sand; an eighth of oil at the surface; the same pool started from a field of zero; the pool of water alone; six by seven with a whole cell. So it is a class: a pool about five rows deep or more whose converged pressure meets a step in one cell's density of about an eighth of mercury. The record's `rows:drop:*` scenes are two rows deep and sleep.

**What was tried.** A change of the flag rule alone, on scratch copies of the tree; **it is not in the tree**. Remedy A: the first sweep sets no flag, each later sweep sets it only where it stores a value other than the one it overwrites (the cell's value two sweeps before), and on an odd count the last sweep also where it stores a value other than the one it read; a solve that ends on the field it began with, after one field or two alternating, then leaves the flag clear (`remedy_a.diff`, three changed lines). Remedy B: the flag is set where the pressure after the solve differs from the pressure before it (`remedy_b.diff`). Neither changes any value the solver computes; each lets a state the substep maps to itself count as unchanged, as the liquids design's 6.4 says of a substep. On the copies:

- the unit suite (1 027 tests, as it stood before the last re-derivations): 1 017 pass on either copy, and the ten that fail are the same ten names that failed on the tree at that time (`unit_remedy_a.log`, `unit_remedy_b.log`); the test of this pool rests at substep 80 on the hash the tree reaches (3189890036079805101) and fails on its old pin alone (rest at 138);
- the unit suite as it now stands, on remedy A's copy brought to this tree (the solve's file alone differing; `unit_remedy_a_present.log`): 1 027 run, 1 026 pass, no script error and no warning; the one that fails is `twin_lone_tracer_pool_rests`, and it fails on its pins alone: the pool rests at substep 80 on that hash, where the test still holds the figures of the laws before the settle stage (rest at 138);
- the eighteen hand-laid pools: all eighteen rest under either remedy, the eight at substeps 1 to 23, every end hash equal to the tree's (`w1_compare_three.txt`);
- nine of the ten jobs of the record whose row ends never asleep (all but `deep:Water`), run again on remedy A's copy (`probe_compare.txt`): the four mercury rows sleep (the table above) and each runs four ticks fewer, on the record's end hash; the other five rows equal the record's in every field but the time.

The whole record was also run on remedy A's copy: the record's 47 jobs, every one ended with status 0, 38 of them in one queue and the nine of the bullet above run before it on the same copy, their logs kept (`task-A7-remedy-logs/record_a/`, whose `queue.txt` lists the 38; the nine's queue is `probe_remedy_a/queue.txt`; compared with this record in `task-A7-remedy-logs/record_a_compare.txt`). All 161 rows came back. 157 are this record's rows word for word but for the time field. The other four are the mercury rows of the table above, and they differ in three fields only: the first sleep (46, 46, 63 and 103), the ticks run (four fewer) and the first figure of the row's "watch", the count of pair phases in which the tracer was watched (fewer, as fewer substeps ran). No end hash differs in any row, and no table line differs in any job log. The gates read back over that run are 109 lines, all passing, each word for word this record's line under the floors as they now stand (`logs/record/gates_floors.log`).

Whether to adopt it is the owner's choice. Adopting it would take the twin's three lines with unit tests of the flag written first, one amended sentence in the liquids design's 6.4 and a line in its 6.3, and on the device one more read a cell in the sweep's shader (remedy A) or a third pressure buffer and a copy a substep (remedy B) (`task-A7-sleep-defect.md`).

**Decided and built (2026-12-21).** The owner chose remedy A. It is in the tree: `src/liquids/twin/stage_jacobi.gd` carries the three lines, and the liquids design's 6.3 and 6.4 each carry a paragraph dated that day with the rule. With comment lines and blank lines left out, the source of the tree differs from the source this record ran on in that one file, by those three lines and the texts of two assert messages (`src_record_to_a8.txt`), so the run of the whole record on the remedy's copy, two paragraphs above, is the record of the laws the tree holds: 157 rows as here but for the time field, the four mercury rows asleep at ticks 46, 46, 63 and 103, no end hash moved, 109 of 109 gate lines. Five unit tests hold the rule. Three are of the solve alone, each derived by hand: `jacobi_alternation_leaves_flag_clear` (two sealed cells swap their pressures in every sweep; after 2 and after 40 sweeps the field is the start's and the flag is clear, after 1 and after 3 it is the other field and the flag is set), `jacobi_change_in_first_sweep_sets_flag` (a field the first sweep alone changes sets the flag on an even count) and `jacobi_first_sweep_reads_no_scratch` (the first sweep compares nothing with the buffer it overwrites). Two are of this pool: `twin_lone_tracer_pool_rests`, its pins taken again by replay (rest at substep 80 on the hash 3189890036079805101), and `twin_tracer_pool_solve_alternates_at_rest` (on the rest state one sweep changes 30 cells by up to 11 quanta, two sweeps and forty give the rest field back with the flag clear). Five mutants of the rule each fail the tests named for them, and the task's review found the rule's proof sound and nothing but the solve reading the scratch buffer (`task-A8-report.md`, `review-A8-report.md`). The sleep of an alternating pool rests on the count of sweeps being even: on an odd count such a solve ends on its other field and the pool stays awake (the constant's comment says so). On the device the shader keeps the first rule until the device tasks port stage 8, so a windowed pool of this kind stays awake there as before; the first rule errs to that side only.

**Not established.** Why a pool of 16 columns rests where 5, 6 and 9 columns do not (the Jacobi spectrum hardly depends on the width). Whether a cycle of a period other than two can arise: none was seen, and the two remedies agreed on every run made of both.

**The test.** `twin_lone_tracer_pool_rests` is the unit test that holds this pool; it fails while the finding is open, and it is the only test of the suite that does (the suite on this tree: 1 027 run, 1 026 pass, `diagnosis/a7/controller-gate/gate_unit.log`). Since the rule was built on 2026-12-21 it passes on its re-taken pins, and the suite is 1 031 run, 1 031 passed (`diagnosis/a7/controller-gate-a8/gate_unit.log`).

#### 2. A film's front can pump a floor particle back and forth, in one box for ever

**What happens.** A width box is a full row of one liquid on a floor with a film of the same liquid over it, laid on the left and left to run to the right (the re-laid boxes, below). The film is thinner than half a cell, so its cells are `AIR` cells borne by the full row, and under S22 (liquid at rest in such a cell presses on the row under it) the film presses on the floor row where it lies and nothing presses past its front, so the floor row's pressure steps down at the front's face (the diagnosis's reading; not traced inside the solve, see below). Stage 13 (the grid-to-particle update, which gives each particle the field's velocity) gives one particle of the floor cell under the front a velocity over that face, faster than the rest speed (`REST_SPEED_Q`, 655); stage 14 (the advection, which moves the particles) carries it over; the settle stage's relief (the cell beyond then holds more than a cell, which the compression term of the settle stage's potential, the design's S6, counts first) moves it back to its mirror across the face and zeroes only its velocity across the face (S9, the design's rule for applying a whole move). The next push carries it over again.

**Where the record shows it.** `width:33:Oil` ends its 400 ticks with one particle moving (top speed 880 q) and the film over 30 of its 33 columns; `width:90:Oil` ends its 800 ticks with nothing moving and the film over 74 of 90 columns; neither is ever asleep. Diagnosis 3 ran both on, on the tree as the record ran it (each reproduces the record's end hash at the record's cap; `task-A7-diag3-report.md` and its logs).

**Since which law.** S22. The 33 box, first tick asleep by tree:

| tree | first tick asleep | log |
| --- | --- | --- |
| the settle stage wired in, no law of the amendment | 68 | `task-A7-diag3-logs/plain_65_33oil.log` |
| with S19 and S20 | 67 | `plain_43_33oil.log` |
| with S21, S22 and S24 as well | 1 260 | `plain_f2_33oil.log` |
| the tree of the record | 1 260 | `d3_33oil.log` (the same driver, instrumented; `plain_t_33oil.log` ran this tree to tick 300 only) |
| the tree of the record with S22's pressure returning 0 | 67 (and hash for hash the end of the tree with S19 and S20) | `plain_nos22_33oil.log` |

In the 33 box the film's shares run to about tick 250, and from there to tick 1 259 one floor particle is pumped every second substep. Its vertical velocity (-20 to -43) is never zeroed, since the rest rule needs both axes under the rest speed, so it creeps up its cell; when it has risen far enough its push falls to 655, the rest rule zeroes it, and the box sleeps at tick 1 260. S24 and S25 change nothing in this box (one liquid, one `FLUID` row). Without S22 the film's front also stops shorter, at column 27 against 30.

**How wide.** The 90 box: the film's shares end at about tick 1 140; from tick 925 two floor particles of the cell under the front are pumped across the same face; at tick 1 575 the vertical velocity of the one that still had any went to 0, and from then the state repeats exactly: the state after substep n equals the state after substep n - 45 for every n from 18 947 to 28 800, the end of the run at tick 2 400 (`d3_90oil.log`: 9 854 repeats; `d3_90oil_cycle.log` traces one whole period). Every velocity the push gives from rest in the period is 656 to 720, over the rest speed, so the rest rule never ends it. Of the sixteen re-laid boxes the pump is in these two. `width:64:Oil` and `width:90:Acid` also end with the front short of the wall (62 of 64, 86 of 90) and the same step in S22's pressing, but no particle pumps at their ends; the oil box of 33 columns laid at half a cell reaches the wall and sleeps at tick 273 (`d3_box33oil4.log`). So S22 gives the pump in two boxes of the sixteen (measured in both by a run with its pressure off: the 33 box above, the 90 box in the next paragraph). What picks those two, and what decides between a creep that ends (33) and a cycle that does not (90), is the diagnosis's inference from the traces and not measured: where one or two particles happen to sit, and whether the pumped particle still moves vertically.

The 90 box's pump needs S22 as the 33 box's does. The diagnosis did not run it; the controller did afterwards, with the diagnosis's own driver on the tree of the record with S22's pressure returning 0 (`task-A7-diag3-logs/controller/plain_nos22_90oil.log`): the box is asleep from tick 375, its film over 73 of the 90 columns. It is not a calm road: 245 to 526 velocity words are other than 0 at each printed tick from 50 to 300. So S22's pressure off is no remedy; the run only shows where the push comes from.

**What was tried.** Nothing: no remedy was tried. The pump is the composition of four clauses each followed as written (stage 13's push from S22's step, stage 14's step over the face, the relief by S6's compression term, S9's crossing to the mirror), and the diagnosis found no clause of the design or of the amendment that says what a pool does when a relief and the field's push act on the same particle at the same face in every substep. It needs a design round.

**Decided (2026-12-21).** The owner has the tree committed with this finding recorded as open, and a design round on it before the device tasks; candidate laws are measured on copies of the tree before any is proposed.

**Not established.** Why the pumped particle's push in the 33 box falls as it rises (measured only that it does, to 655 at substep 15 102). The step in the floor row's pressure at the front: inferred from S22 and confirmed only in effect, by the runs with S22's pressure off, not traced inside the solve. In the 90 box: how the particle's vertical velocity went to 0 at tick 1 575 (that substep lies between two saves) and why the pump began at tick 925.

**Closed (2026-12-22).** The design round (amendment 2 of the design, `docs/superpowers/specs/2026-12-21-liquid-settling-amendment-2-design.md`; its records in `diagnosis/pump/`) found the pump's cause in the form the boxes were run in, not in a law. The pump's front is a lone particle above a quarter of a cell, which the tick's boundary would divide; the game gives every tick its boundary, and the probe ran these boxes bare. Run with the boundary, `width:33:Oil` is at rest from tick 246 and `width:90:Oil` from tick 1 291, each with the film over every column and no particle above `SIZE_MAX_Q`, and on a copy with the walk's division switched off the bare form comes back (the 16 box on the bare run's own hash with its lump of 410 258 q, the 33 box awake at its cap with the film over 30 of 33 columns). No law changed. The record, the cause item by item and what the closure does not show are in the section "The width boxes as the game runs a tick: finding 2 closed (2026-12-22)" at the end of this file; `width_box_bare_keeps_lump_at_front` and `width_box_with_boundary_levels_to_wall` hold the cause.

### The rows that end never asleep

Every row of the record whose first sleep is -1, by a script over the record's `ROW` lines (`task-A7c-logs/awake_rows.py` and `build_section.py`, in the plan's workspace), classed: (a) the pressure solve's cycle (finding 1); (b) the pump (finding 2); (c) cut by its set's cap while converging or still travelling; (d) a set whose runs are not made to reach sleep. No row is left unclassed.

| scene | ticks run (the set's cap) | at the end: moving, nonzero, top speed | class | measured past the record (logs under `diagnosis/a7/`) |
| --- | --- | --- | --- | --- |
| sink:mercury_in_water | 50 (6 ticks after the arrival, or the set's 200 ticks) | 0, 0, 0 | (a) the pressure solve's cycle (finding 1) | on the remedy's copy asleep from tick 46 (`task-A7-remedy-logs/probe_compare.txt`) |
| sink:cell_of_mercury_in_water | 50 (6 ticks after the arrival, or the set's 200 ticks) | 0, 0, 0 | (a) the pressure solve's cycle (finding 1) | on the remedy's copy asleep from tick 46 (the same) |
| sink:mercury_in_acid | 67 (6 ticks after the arrival, or the set's 200 ticks) | 0, 0, 0 | (a) the pressure solve's cycle (finding 1) | on the remedy's copy asleep from tick 63 (the same) |
| sink:mercury_in_oil | 107 (6 ticks after the arrival, or the set's 200 ticks) | 0, 0, 0 | (a) the pressure solve's cycle (finding 1) | on the remedy's copy asleep from tick 103 (the same) |
| width:33:Oil | 400 (400 ticks at 16 and 33 columns, 800 at 64 and 90) | 1, 1, 880 | (b) the pump (finding 2) | run on: asleep from tick 1 260 (`task-A7-diag3-logs/d3_33oil.log`) |
| width:90:Oil | 800 (400 ticks at 16 and 33 columns, 800 at 64 and 90) | 0, 0, 0 | (b) the pump (finding 2) | run on to tick 2 400: never asleep, an exact cycle of 45 substeps from tick 1 575 (`d3_90oil.log`, `d3_90oil_cycle.log`) |
| width:64:Oil | 800 (400 ticks at 16 and 33 columns, 800 at 64 and 90) | 0, 0, 0 | (c) cut by the set's cap while converging (the share tail) | run on: asleep from tick 968 (`d3_64oil.log`) |
| width:90:Acid | 800 (400 ticks at 16 and 33 columns, 800 at 64 and 90) | 0, 0, 0 | (c) cut by the set's cap while converging (the share tail) | run on: asleep from tick 851 (`d3_90acid.log`) |
| sink:oil_in_water | 200 (6 ticks after the arrival, or the set's 200 ticks) | 0, 0, 0 | (c) cut by the set's cap while the tracer still travels (risen 39 of its 41 rows) | run on: the tracer arrives at substep 2 481 (in tick 207), asleep from tick 208 (`d3_sink_oil.log`) |
| deep:Water | 60 (60 ticks) | 2257, 2260, 61409 | (d) a set whose runs are not made to reach sleep (`deep`, 60 ticks) | not run on in the record; the amendment's scratch run of this package ran it on: asleep from tick 127 (amendment, risk 34) |

Under the rule adopted on 2026-12-21 (finding 1, "Decided and built") the four rows of class (a) sleep at the ticks of the last column; the table stands as the record of 2026-12-20. (2026-12-22: with the tick's boundary, as the probe now runs the width boxes, the four width rows of classes (b) and (c) are at rest: `width:33:Oil` from tick 246, `width:90:Oil` from 1 291, `width:64:Oil` from 750 and `width:90:Acid` from 678; the section at the end of this file.)

Class (d) is the `deep` set alone: the slack probe at 72 rows (a 16 by 80 cauldron filled from row 8, water and mercury), run 60 ticks by the probe's header and read by the hard gates alone; it is not run to its rest. (2026-12-22: both scenes run on to their rest, `deep:Water` asleep and at rest from tick 127 and `deep:Mercury` from 57; the section "The risk probes (2026-12-22)" at the end of this file.) `deep:Mercury` is asleep from tick 57 but not held at rest the 20 ticks the probe asks, so its "at rest" reads -1 in the tables while its first sleep is 57. Ten other rows read "at rest -1" with a first sleep for the same reason (the run ends before a rest is held 20 ticks): `game:fill` 68, `game:calm` 2, `game:level` 13, the three `order` scenes 40, 40 and 27, `sink:1` 8, `sink:grain_in_water` 70, `sink:sand_in_water` 70 and `sink:water_in_mercury` 26. The two `eruption` rows carry no first sleep: each is one substep after 40 ticks of rest against a laid pool (H7's form). The twelve `sliver` rows carry none either: that set runs the settle stage alone for a fixed count of substeps, with no solver to sleep, and its table prints -1 where a row has no such field.

### The gates

All 109 lines pass. They are the gates read back over the record's rows, `logs/record/gates.log`, as printed:

```
GATE H1 deep: PASS (scenes with a failed identity or books moved: none)
GATE H2 deep: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 deep: PASS (0 at rest, fixed point broken in: none)
GATE H4 deep: PASS (0 at rest, over in: none)
GATE H5 deep: PASS (0 at rest, a hole or a short cell in: none)
GATE H1 eruption: PASS (scenes with a failed identity or books moved: none)
GATE H2 eruption: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 eruption: PASS (0 at rest, fixed point broken in: none)
GATE H4 eruption: PASS (0 at rest, over in: none)
GATE H5 eruption: PASS (0 at rest, a hole or a short cell in: none)
GATE H7 eruption: PASS (2 rows, a particle at the cap in: none)
GATE H1 family: PASS (scenes with a failed identity or books moved: none)
GATE H2 family: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 family: PASS (58 at rest, fixed point broken in: none)
GATE H4 family: PASS (58 at rest, over in: none)
GATE H5 family: PASS (58 at rest, a hole or a short cell in: none)
GATE K1 family: PASS (at rest 58 of 58, within 50 ticks of the stop 58; not within: none)
GATE K2 family: PASS (11 scenes, the largest spread 10725 q; over the bound or awake: none)
GATE K4 family: PASS (sorted 58 of 58 (floor 58), the worst column 0 q; unsorted: none)
GATE H1 flips: PASS (scenes with a failed identity or books moved: none)
GATE H2 flips: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 flips: PASS (4 at rest, fixed point broken in: none)
GATE H4 flips: PASS (4 at rest, over in: none)
GATE H5 flips: PASS (4 at rest, a hole or a short cell in: none)
GATE H1 game: PASS (scenes with a failed identity or books moved: none)
GATE H2 game: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 game: PASS (3 at rest, fixed point broken in: none)
GATE H4 game: PASS (3 at rest, over in: none)
GATE H5 game: PASS (3 at rest, a hole or a short cell in: none)
GATE H8 game: PASS (4 of 4 scenes run, a clause unmet in: none)
GATE H1 heap: PASS (scenes with a failed identity or books moved: none)
GATE H2 heap: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 heap: PASS (4 at rest, fixed point broken in: none)
GATE H4 heap: PASS (4 at rest, over in: none)
GATE H5 heap: PASS (4 at rest, a hole or a short cell in: none)
GATE K2 heap: PASS (4 scenes, the largest spread 19398 q; over the bound or awake: none)
GATE K6 heap: PASS (ticks to asleep [5, 13, 17, 32] and to flat within a particle [2, 4, 5, 10], mercury to oil)
GATE H1 motion: PASS (scenes with a failed identity or books moved: none)
GATE H2 motion: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 motion: PASS (2 at rest, fixed point broken in: none)
GATE H4 motion: PASS (2 at rest, over in: none)
GATE H5 motion: PASS (2 at rest, a hole or a short cell in: none)
GATE K7 motion: PASS (the bubble credited at tick 7 (no earlier than 7), the first landing speed 85248 (above 64210))
GATE H1 odd: PASS (scenes with a failed identity or books moved: none)
GATE H2 odd: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 odd: PASS (4 at rest, fixed point broken in: none)
GATE H4 odd: PASS (4 at rest, over (odd:sealed: not at rest, a cell under a cell or a row's spread over (n - 1) * 2047) in: none)
GATE H5 odd: PASS (4 at rest, a hole or a short cell in: none)
GATE H1 order: PASS (scenes with a failed identity or books moved: none)
GATE H2 order: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 order: PASS (1 at rest, fixed point broken in: none)
GATE H4 order: PASS (1 at rest, over in: none)
GATE H5 order: PASS (1 at rest, a hole or a short cell in: none)
GATE H6 order: PASS (4 scenes, the hashes differ in: none)
GATE H1 outside: PASS (scenes with a failed identity or books moved: none)
GATE H2 outside: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 outside: PASS (8 at rest, fixed point broken in: none)
GATE H4 outside: PASS (8 at rest, over in: none)
GATE H5 outside: PASS (8 at rest, a hole or a short cell in: none)
GATE K1 outside: PASS (at rest 8 of 8, within 50 ticks of the stop 8; not within: none)
GATE K4 outside: PASS (sorted 8 of 8 (floor 8), the worst column 0 q; unsorted: none)
GATE H1 pours: PASS (scenes with a failed identity or books moved: none)
GATE H2 pours: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 pours: PASS (2 at rest, fixed point broken in: none)
GATE H4 pours: PASS (2 at rest, over in: none)
GATE H5 pours: PASS (2 at rest, a hole or a short cell in: none)
GATE K1 pours: PASS (at rest 2 of 2, within 50 ticks of the stop 2; not within: none)
GATE K2 pours: PASS (2 scenes, the largest spread 57334 q; over the bound or awake: none)
GATE K5 pours: PASS (not met in: none)
GATE H1 pours2: PASS (scenes with a failed identity or books moved: none)
GATE H2 pours2: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 pours2: PASS (2 at rest, fixed point broken in: none)
GATE H4 pours2: PASS (2 at rest, over in: none)
GATE H5 pours2: PASS (2 at rest, a hole or a short cell in: none)
GATE K8 pours2: PASS (pour2:mw sorted +14, last velocity +17, at the end 0 moving, asleep +42 (the design's 100: within), unsorted 0 q in 0; pour2:wm sorted +24, last velocity +30, at the end 0 moving, asleep +110 (the design's 100: over), unsorted 0 q in 0; not met: none)
GATE H1 rows: PASS (scenes with a failed identity or books moved: none)
GATE H2 rows: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 rows: PASS (19 at rest, fixed point broken in: none)
GATE H4 rows: PASS (19 at rest, over in: none)
GATE H5 rows: PASS (19 at rest, a hole or a short cell in: none)
GATE K10 rows: PASS (asleep by 100 with nothing above: rows:mix:3:5:half from 19 above 0 q; rows:mix:3:5:alt from 9 above 0 q; rows:mix:1:7:half from 24 above 0 q; rows:mix:0:8:half from 32 above 0 q; rows:mix:3:5:floor from 19 above 0 q; rows:mix:3:5:surface from 19 above 0 q; rows:mix:3:5:oil from 49 above 0 q; rows:mix:3:5:iron from 72 above 0 q; rows:film:1:3 from 19 above 0 q; rows:film:0:3 from 7 above 0 q; rows:film:0:1 from 2 above 0 q; rows:film:0:4 from 10 above 0 q; rows:film:0:4:oil from 24 above 0 q; rows:drop:floor from 2 above 0 q; rows:drop:layer from 5 above 0 q; rows:drop:oil from 9 above 0 q; rows:drop:eighth from 2 above 0 q; records, no verdict: rows:rec:acid_water from 32 above 0 q; rows:rec:water_oil from 37 above 0 q; not met: none)
GATE H1 sink: PASS (scenes with a failed identity or books moved: none)
GATE H2 sink: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 sink: PASS (0 at rest, fixed point broken in: none)
GATE H4 sink: PASS (0 at rest, over in: none)
GATE H5 sink: PASS (0 at rest, a hole or a short cell in: none)
GATE K9 sink: PASS (sink:1 78 of 78; sink:cell_of_mercury_in_water 532 of 532; sink:grain_in_water 821 of 821; sink:mercury_in_acid 733 of 733; sink:mercury_in_oil 1221 of 1221; sink:mercury_in_water 532 of 532; sink:oil_in_water first move 61 risen 39 whole true; sink:sand_in_water 821 of 821; sink:water_in_mercury 267 of 266; not met: none)
GATE H1 slack: PASS (scenes with a failed identity or books moved: none)
GATE H2 slack: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 slack: PASS (1 at rest, fixed point broken in: none)
GATE H4 slack: PASS (1 at rest, over in: none)
GATE H5 slack: PASS (1 at rest, a hole or a short cell in: none)
GATE K1 slack: PASS (at rest 1 of 1, within 60 ticks of the stop 1; not within: none)
GATE H1 sliver: PASS (scenes with a failed identity or books moved: none)
GATE H2 sliver: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 sliver: PASS (12 at rest, fixed point broken in: none)
GATE H4 sliver: PASS (12 at rest, over in: none)
GATE H5 sliver: PASS (12 at rest, a hole or a short cell in: none)
GATE H1 trap: PASS (scenes with a failed identity or books moved: none)
GATE H2 trap: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 trap: PASS (1 at rest, fixed point broken in: none)
GATE H4 trap: PASS (1 at rest, over (the fullest corridor cell over a cell), gas escaped or lost, or not at rest in: none)
GATE H5 trap: PASS (1 at rest, a hole or a short cell in: none)
GATE H1 width: PASS (scenes with a failed identity or books moved: none)
GATE H2 width: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 width: PASS (17 at rest, fixed point broken in: none)
GATE H4 width: PASS (17 at rest, over in: none)
GATE H5 width: PASS (17 at rest, a hole or a short cell in: none)
GATE K3 family+outside: PASS (under a sixteenth 66 of 66 (floor 64 of 66), within a 64th 35; not: none)
```

The same rows were read again against the counted floors as they now stand (`logs/record/gates_floors.log`: the floors of `settling_gates.gd` take the record's counts where they are at or above the design's, K1's family within 50 ticks 58 where the design had 53 and K3 66 where it had 64, the design's floor beside each in the file). All 109 lines pass there too, and one line differs from `gates.log`, K3's, which prints its new floor:

```
GATE K3 family+outside: PASS (under a sixteenth 66 of 66 (floor 66 of 66), within a 64th 35; not: none)
```

A job log's own `GATE` lines read "FAIL (incomplete: ...)" for a set split over several jobs (`pours2`, `sink`, `width`); they are not the set's verdict, `gates.log` is.

### K8: the two-liquid pours, four readings each

Amendment 1's C22 reads K8 as four readings of each two-liquid pour, the stop being the second pour's; (a), (b) and (c) are gates, and (d) is in its words "the ticks from the stop to the sleep, read and reported against the design's 100 at the run of record, with no verdict: a pour over 100 with (b) and (c) met is risk 2's measure and not a stop" (the owner took it on 2026-12-14). From the pours' `ROW` lines:

| pour | the second pour's stop | (a) sorted from (after the stop; bound 30) | (b) the last tick with any velocity (after the stop; bound 50) | (c) asleep by the run's end: first tick asleep; moving and nonzero at the end | (d) ticks from the stop to the sleep, against the design's 100 |
| --- | --- | --- | --- | --- | --- |
| pour2:mw | 181 | 195 (+14) | 198 (+17) | yes: 223; 0 and 0 | +42: within |
| pour2:wm | 147 | 171 (+24) | 177 (+30) | yes: 257; 0 and 0 | +110: **over by 10** |

In `pour2:wm` the last particle with a velocity stops 30 ticks after the stop; from there the pool is levelled by the settle stage's shares alone until it sleeps 110 ticks after the stop. This is the design's risk 2, the share tail, measured; the amendment forecast it to the tick (+110, its 3.1 and its risk 32). The gate line:

```
GATE K8 pours2: PASS (pour2:mw sorted +14, last velocity +17, at the end 0 moving, asleep +42 (the design's 100: within), unsorted 0 q in 0; pour2:wm sorted +24, last velocity +30, at the end 0 moving, asleep +110 (the design's 100: over), unsorted 0 q in 0; not met: none)
```

### The re-laid width boxes

The sixteen boxes (laid as amendment 1's C16 re-laid them) are a full floor row of one liquid with three eighths of a cell a column laid on the row above as whole cells from the left; the film then runs to the right. The set is a record, read by H1 to H5 alone, which pass. Beside each, where it was run, the same box under the laws as built, before the amendment (`diagnosis/controller/width_relaid_*.log`, Godot 4.6.2), and the boxes that diagnosis 3 ran past the cap:

| box | ticks run | first tick asleep | columns of the film's row the film reached | dry columns | spread q | moving at the end | as built, Godot 4.6.2: first tick asleep, dry columns at the end | run past the cap (diagnosis 3) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:16:Water | 47 | 27 | 16 of 16 | 0 | 28763 | 0 | 21, 1 of 16 | - |
| width:16:Oil | 83 | 63 | 15 of 16 | 1 | 436984 | 0 | not run | - |
| width:16:Acid | 68 | 48 | 16 of 16 | 0 | 29710 | 0 | not run | - |
| width:16:Mercury | 33 | 13 | 16 of 16 | 0 | 22573 | 0 | not run | - |
| width:33:Water | 148 | 128 | 32 of 33 | 1 | 475338 | 0 | 42, 5 of 33 | - |
| width:33:Oil | 400 | not asleep (-1) | 30 of 33 | 3 | 467797 | 1 | 119, 3 of 33 | asleep from 1 260 (the pump) |
| width:33:Acid | 173 | 153 | 32 of 33 | 1 | 439400 | 0 | not run | - |
| width:33:Mercury | 57 | 37 | 33 of 33 | 0 | 56563 | 0 | not run | - |
| width:64:Water | 383 | 363 | 63 of 64 | 1 | 462742 | 0 | 95, 13 of 64 | - |
| width:64:Oil | 800 | not asleep (-1) | 62 of 64 | 2 | 497232 | 0 | not run | asleep from 968 |
| width:64:Acid | 522 | 502 | 63 of 64 | 1 | 463966 | 0 | not run | - |
| width:64:Mercury | 143 | 123 | 63 of 64 | 1 | 457756 | 0 | not run | - |
| width:90:Water | 600 | 580 | 86 of 90 | 4 | 499607 | 0 | 224, 20 of 90 | - |
| width:90:Oil | 800 | not asleep (-1) | 74 of 90 | 16 | 614455 | 0 | 388, 19 of 90 | never (the pump's cycle) |
| width:90:Acid | 800 | not asleep (-1) | 86 of 90 | 4 | 507628 | 0 | not run | asleep from 851 |
| width:90:Mercury | 177 | 157 | 73 of 90 | 17 | 558241 | 0 | 106, 21 of 90 | - |

- **What was measured.** Twelve of the sixteen are asleep inside their runs. Twelve end with at least one column of the film's row the film never reached (all but `width:16:Water`, `width:16:Acid`, `width:16:Mercury` and `width:33:Mercury`), and their spread, 436 984 to 614 455 q, is the film's depth beside a dry column. Under the amendment's laws the film runs further and sleeps later than as built: water at 16, 33, 64 and 90 columns first asleep at 27, 128, 363 and 580 against 21, 42, 95 and 224, with 0, 1, 1 and 4 dry columns against 1, 5, 13 and 20. The amendment's 8.5 quotes 21, 42, 95 and 224 as the laws as built; it gave no forecast under its own laws.
- **What it is and is not.** The four boxes not asleep at their cap have two causes, as diagnosis 3 measured them by running them on: `width:64:Oil` and `width:90:Acid` are the share tail at oil's and acid's pace, asleep at ticks 968 and 851, cut by the set's cap of 800 (the design's risk 2: the time grows about as the square of the width); `width:33:Oil` and `width:90:Oil` are the pump of finding 2. The dry columns look like the amendment's risk 27 at a film's front (the risk is written of a step between two liquids: a share cannot found its receiver, and a whole particle's move to the side at one level is worth nothing). What is measured is one box: in `width:33:Oil` the front ends in a lone particle of 0.38 of a cell (`task-A7-diag3-logs/dcells_33oil_400.log`). That the same holds the other eleven fronts, and why nothing divides that particle, is the diagnosis's inference. It is not a gate lost. Two things the diagnosis saw in these boxes it did not explain: 4 577 flips of the pressure solve in one substep of `width:90:Acid`'s tick 650, and why `width:64:Oil` with S22's pressure off churns 150 to 340 moving particles from tick 50 to 200.
- **The four boxes at half a cell** (water, S22's probe of the type threshold): asleep at ticks 28, 99, 318 and 537, every column reached, a spread of 28 481, 62 009, 123 477 and 174 983 q, each under (n - 1) * 2 047 q; the amendment's scratch run gave the same four ticks. These are the boxes risk 2 first laid: on the tree before the amendment's laws (arm M1, `logs/m1/`) none of the four was asleep in its 400 or 800 ticks.
- **Run again with the tick's boundary (2026-12-22).** The sixteen boxes of this table and the four at half a cell were run again as the game runs a tick, twelve substeps and then the boundary, the 90 boxes to 1 600 ticks (amendment 2 of the design, C25 and C26): every one is at rest with the film over every column and no particle above `SIZE_MAX_Q`. The table is in the section "The width boxes as the game runs a tick: finding 2 closed (2026-12-22)" at the end of this file; the rows above stand as the record of the bare form.

### The amendment's risks, read from the sets

Each line gives the risk as the amendment's section 11 numbers it, and its figure in the record.

- **21, the head is continuous, not exact.** `flips` (four scenes kept for the type flips at the threshold): at rest at ticks 42, 38, 48 and 29, that is 27, 23, 21 and 19 ticks after their stops, with no wake after the first sleep; the boxes at half a cell at rest at 28, 99, 318 and 537; K1 over the family 58 of 58 within 50 ticks; K3 66 of 66. No row of the 161 has a wake after its first sleep or a boundary after it that changed its live count. The probe prints no count of type flips; the risk is read from these. (2026-12-22: the probe counts them now, under `--trace=flips`; the counts are in the section "The risk probes (2026-12-22)" at the end of this file.)
- **23, churning liquid has no head until it slows.** `game:poured`: the last tick with a moving particle is 72 (the spigot off from tick 40), at rest from tick 117.
- **31, `game:poured` sorts just inside K8's window.** Sorted from tick 69, 29 ticks after its stop; K8's bound is 30, and H8 does not read it.
- **28, S20 without the rest costs the family a counted gate.** K1 over the family: 58 of 58 within 50 ticks (the design's floor 53).
- **32, K8's sleep clause and the share tail.** The four readings above: `pour2:mw` +14, +17, asleep, +42; `pour2:wm` +24, +30, asleep, +110.
- **33, a mixed cell passes down the density it presses sideways with.** K3 66 of 66 under a sixteenth of a cell, 35 within a 64th; K4 58 of 58 and 8 of 8 sorted, the worst column 0 q; the eight `rows:mix:*` scenes (a row of mercury under water with mixed leaders) at rest from ticks 19, 9, 24, 32, 19, 19, 49 and 72 with 0 q above the row.
- **34, S24 acts at every stacked pair of densities, gas over liquid among them.** K7: the bubble credited at tick 7, the first landing speed 85 248; H7 passes; the sandbox's vessel at rest at tick 263, 79 ticks after its stop at 184, a spread of 90 395 q over its 92 columns, no wake; `deep`: neither scene at rest when its 60 ticks end (`deep:Water` with 2 257 particles moving, a gas count of 105 and 7 short cells, which no gate reads in a scene not at rest; `deep:Mercury` with none moving), H1 to H5 pass.
- **35, a minority particle nothing holds is weighed as the liquid it passes through.** K9 on its count in eight of the nine sink scenes (`sink:water_in_mercury` 267 substeps against its 266, within K9's 2 percent; the other seven equal), and `sink:oil_in_water` by K9's own clause for it, which asks no arrival within the 200 ticks (design 10.3): its first move at substep 61, 39 rows risen, the tracer whole; both two-liquid pours sorted 14 and 24 ticks after the stop (bound 30).
- **36, sediment rows level later.** `heap`: asleep at ticks 5, 13, 17 and 32 (mercury, water, acid, oil), hash for hash as on arm M1, the tree before the amendment's laws; `rows:mix:3:5:iron` (iron filings at 3 and 5 eighths under water) at rest from tick 72, where the amendment gives 71 for this row; the record's `rows` set holds no sand row.
- **27, the settle stage's grain.** The `rows` set's two records sleep as steps: `rows:rec:acid_water` at rest from tick 32, its interface row holding no acid in one column beside fifteen at 546 070 to 572 344 q; `rows:rec:water_oil` from tick 37, two columns with no water, two full, and twelve at 513 338 to 535 238 q. The dry columns of the re-laid width boxes are the same grain at a film's front.

### The scratch figures beside the record

Amendment 1's figures were measured on a scratch copy of the tree with the laws behind switches (Godot 4.6.2). `logs/record/scratch_against_record.md` sets them beside the record, scene by scene, by a script over the `ROW` lines (its own section says which fields). In short:

- Every set but `width` and `rows`: 119 of 121 scenes equal on every field compared, the end hash and the twin's own hash among them. The other two are the game scenes whose run length the amendment's C13 changed (their rest is read in scenario 2's own window) (`game:laid_scaled` 100 ticks to 130, the same end hash; `game:poured` 90 to 160), and their per-tick lines agree for every tick both ran.
- The vessel and the four boxes at half a cell: 5 of 5 equal, hash for hash.
- So no difference between the scratch laws and the built laws shows in any scene the two ran alike: 124 scenes end at the same hash on 4.6.2 (the scratch) and 4.8 (the record).
- The `rows` set equals its run on the built tree at the building of S25, 19 of 19, rest tick and end hash (`logs/traces/rows_built.log`); `heap` (4 of 4) and `trap` (1 of 1) end hash for hash as on arm M1.
- The sixteen re-laid boxes had no scratch run; they are above.

This summary was checked against the logs by a script of this report's own (`task-A7c-logs/scratch_check.py`: 119 of 121, 1 of 1, 4 of 4, the two differences as named).

### B4's margin, the size rule in motion, the watched tracer

- **B4's open margin.** B4 is the liquids design's bound on stage 9's face change and stage 11's Laplacian, which the settling design keeps open. Under S24 a liquid cell over a cell of gas meets their face at the gas cell's whole inverse density, so for that face the margin is about half as wide as before (the review of S24 as built). H2 is its gate, and it passes in all 18 sets with "passes closed by N5 in: none; script errors in the set's log: 0". Across the 161 rows: passes closed 0, the stage's books moved 0, rows whose books failed 0.
- **The size rule in motion** (the boundary's walk that mends, merges and splits particles at each tick's boundary; the probe's figures, per scene in the tables below):
  - wakes after the first sleep: 0 in every row; boundaries after the first sleep at which the live count changed: 0 in every row, so no sliver is re-made tick after tick once a pool sleeps;
  - the largest fall of the live count at one boundary: 54 particles (`deep:Water`, tick 1), 51 (`deep:Mercury`, tick 1), then 22 (`gen:2:11:11:4` and `gen:2:11:11:2`); the largest fall in one cell: 11 particles (27 to 16);
  - the fullest cell at the end of the tick of the largest mend: `deep:Mercury` 2 927 554 q with 48 cells over a cell, `deep:Water` 1 403 383 q with 33 (both columns still collapsing at tick 1); elsewhere at most 1 134 782 q (`pour2:wm`) with no cell over;
  - the momentum changed at mends, summed, against the largest momentum a boundary met: 3.2 percent (`deep:Water`), 2.7 (`deep:Mercury`), 1.3 (`gen:1:3:8:4`), under 1.1 in every other scene;
  - ticks with a cell over a cell: `deep:Water` 25, `deep:Mercury` 18, `width:vessel` 17, `pour2:mw` 5, `pour2:wm` 3, `gen:2:11:8:4` 1, `gen:2:11:13:4` 1; none at rest (H4);
  - candidates the settle stage took, over every row: SHARE 6 970 199, MOVE_AB 283 756, MOVE_BA 204 689, XSHARE 149 995, CHANGE 32 433, SWAP 11 723, EXCHANGE 1 681.
- **The watched tracer** (the probe follows one particle: the sink's tracer, or in a two-liquid pour a particle of the second pour; its four counts are the pair-phases its pair was valued in, those in which the pair was loud, and the cell changes it made by a paced and by an unpaced candidate): `pour2:mw` [2724, 536, 5, 131]; `pour2:wm` [8060, 2696, 0, 38]; in the sink scenes no loud pair-phase in any, 41 paced changes in each of the other seven (`cell_of_mercury_in_water` with 2 unpaced as well), 39 in `oil_in_water`, 6 in `sink:1`.
- **Pairs at the pass cap** (a pair that takes a candidate in all 32 passes of a phase waits for its next phase; work deferred, nothing refused): 1 312 pair-phases over every row, 1 295 of them in the `sliver` set (`sliver:8:1` 537, `sliver:16:1` 433, `sliver:16:7` 153); elsewhere `pour2:mw` 5, `odd:three` 4, `pour2:wm` 2, `rows:mix:1:7:half` 2, `rows:mix:0:8:half` 2, and `gen:2:6:8:2` 1 in the family and 1 in the flips.

### The engine

The record ran on Godot 4.8 (`v4.8.stable.official.6b1d9928d`, the first line of every log). Arms M1 to M3 above, the amendment's scratch arms and the logs under `diagnosis/controller/` ran on 4.6.2; the diagnoses under `diagnosis/a7/` on 4.8. When the machine's engine changed, the tree as it stood before amendment 1's laws were built was run on 4.8 on 2026-12-16 and held to its 4.6.2 results; those logs are copied to `logs/engine48/`. What they compare, in their own figures:

- the probe: twelve jobs of arm M1 (`eruption`, `trap`, `motion`, `heap`, `sliver`, `sink:1`, `outside`, `slack`, `flips`, `order`, `pours`, `game`; `logs/engine48/arm48/`): their 47 `ROW` lines equal arm M1's (`logs/m1/`, 4.6.2) in every field but the milliseconds, 33 end hashes among them, and their 73 `GATE` lines equal word for word;
- the unit suite: 967 run, the same 64 failing names as on 4.6.2, every failure line word for word but the timings printed by `tick_order_with_solver` (`logs/engine48/unit.log`, `failing48.txt`, `faillines.diff`); the integration runner, headless: 11 run, 1 passed, 10 skipped (`integration.log`).

This report re-read both comparisons from the logs (`task-A7c-logs/engine_cmp.py`). The record adds the 124 scenes of the scratch arms (4.6.2) that end at the record's hash (4.8), above.

### What the record does not show

- `deep` is not run to its rest: its runs end at 60 ticks, `deep:Water` with 2 257 particles moving. The amendment's scratch run of this package ran it on to rest at tick 127 (its risk 34); the record did not. (2026-12-22: run on, in the section "The risk probes (2026-12-22)" at the end of this file.)
- What the amendment's risk 37 lists as not run is still not run: three liquids in the cells of one row (`t3:1` stacks three liquids in whole layers and rests at tick 26; three slabs in a cell are held by unit tests alone), a density ratio above the registry's 13.5, and two-liquid pools wider than the game's 33 columns.
- The device is not measured: every figure here is the twin's, the solver's reference on the CPU.
- Ten rows end never asleep, each classed above ("The rows that end never asleep"): four by finding 1, two by finding 2, three cut by their set's cap, one in a set not run to its rest. (2026-12-22: the two of finding 2 and the two width rows cut by the cap are at rest when the boxes are run with the tick's boundary, `logs/record_width/`; what that closure does not show is listed in the section at the end of this file.)

### Seen in the unit scenes

Behaviour under these laws that the unit tests showed while they were brought to the laws, and that the record's sets do not hold. None is a gate and none stopped the work; the owner has seen none of it. Each is written as far as its diagnosis shows it.

- **A whole cell of gas trapped under a pool no longer rises as a bubble.** It drives its cell's water out, and once the cell holds no liquid the gas is its own medium and stage 13b gives it nothing; the projection carries it down, and stage 15 converts it at the bottom of the pocket, where its cell and the cell above read as empty of liquid. The cell world's gas pass then vents it through the pool, and the well keeps its capacity share of 52 427 q. An eighth of a cell of gas, which never empties its cell, rises and escapes by tick 3, as before. (`task-A7-diag1-report.md`, item 4.)
- **The same bubble under a deeper pool leaves 69 903 q in the well**, above the well's capacity of 52 427 q, and a build of the tick at every tick, the solver asleep from tick 20. Not explained. (The same item.)
- **A drop of water driven into mercury by a fast stream is thrown back up and out.** In the unit scene of water poured on mercury, one stream particle of 43 691 q, falling at up to 173 644 a tick (2.6 cells), was carried through the mercury by advection into the well's bottom cell; the pressure solve's gradient, carried to it by the grid-to-particle transfer, threw it up at up to 187 845 a tick, and it left the vessel by the sky row. No particle left on the trees before S25. (`task-A7-diag2-report.md`, note 7.)
- **Light powder that rolled into a cell under that cell's own water stays powder.** In the unit scene of a light pile under water, 64 512 q of ash rolled from a ledge into the well cell, and the lift asks only the cell above, whose water never counts. The cell then holds a cell and 64 512 q of room-taking matter to the end. The roll is core 6.1's and the powder staying powder is the powder pass's rule; a light powder lying under the liquid of its own cell the diagnosis could not trace to a clause. Seen on every tree since the settle stage was wired in, not before it. (`task-A7-diag2-report.md`, note 8.)
- **An edit of a cell's energy re-partitions a bubble's energy with the cell's liquid.** The edit overwrites every particle's energy in the cell by fine mass, so a bubble at a temperature other than the cell's would have energy moved into or out of it; the totals balance before and after. In the one case measured, scenario 4's bubble at the cell's own temperature, the edit moved no energy between the liquid and the bubble. (`task-A7d-report.md`, in the plan's workspace, "Fix round 2", item 5.)
- **A sealed box laid with particles of a whole cell goes still only when the size rule has split them all.** In the unit scenes of sealed cells the size rule splits three particles a tick, each split keeping the solver awake, until every particle is a quarter of a cell: the water box (laid as 31 particles of a whole cell and 6 of a half) is still from tick 33 with 136 particles, the dense one (33 particles) from tick 32 with 132. (`task-A7-diag1-report.md`, items 2 and 3.)

Not established by the diagnoses:

- which change of the package that wired the settle stage in (the correction removed, stage 13b on gas alone, the settle stage's fit test) stops the field carrying water across the water and mercury face (`task-A7-diag2-report.md`, item 1);
- which term of S25 adds the upward speed in the mercury (note 7);
- why a 16-column pool rests where 5, 6 and 9 do not, in the pressure solve's cycle (finding 1).

### What was run

- **The command.** `SETTLING_JOBS=8 tests/perf/liquids/settling/run_arm.sh record`: the probe as "The command" above gives it, no `-d`, `< /dev/null`, each job under its timeout; 47 jobs, eight at once. `pours2`, `sink` and `width` run a scene a job, every other set a set a job. The queue's own record, `logs/record/queue.txt`, lists every job with exit status 0, from 16:49:22 to 19:00:08.
- **The tree.** The working tree with amendment 1's laws built in (S19 to S22, S24, S25), as the amendment's building tasks left it; not committed. After the run nothing under `src/` changed but comments and the wording of two assert messages (`diagnosis/a7/src_since_record.txt`: the difference of the two trees, with every changed line that is not a comment).
- **The logs.** 47 job logs, each with the probe's closing line; no partial or cut file; no line of any log holds `SCRIPT ERROR`, `ERROR:`, `WARNING` or `Assertion`. 161 rows. The longest jobs: `width:vessel` 7 065 s, `width:90:Oil` 1 698 s, `width:90:Acid` 1 660 s, `pour2:wm` 1 623 s, `family` 1 522 s, `odd` 1 495 s.
- **The sets**, as this section names them: `pours` (the two playtest pours, mercury and water), `pours2` (the two-liquid pours, `pour2:wm` water onto mercury and `pour2:mw` mercury onto water), `family` (58 pours and fills at the unit suite's size), `outside` (eight laid scenes), `heap` (a heap of each of four liquids), `slack` (32 rows of water laid at rest), `sink` (a tracer sinking or rising through a still pool, nine), `game` (the six game scenes at 96 by 72), `motion` (a bubble and a wash), `eruption` (the eruption probe's two rows, H7), `trap` (gas in a corridor under a plate), `order` (four scenes run with the walk reversed, H6), `rows` (19 rows of mixed leaders, films and drops, K10), `width` (the sixteen re-laid boxes, the four at half a cell and the sandbox's vessel), `deep` (a 72-row column of water and one of mercury, 60 ticks), `odd` (a pocket, a sealed box, three liquids poured in turn, a sand pile), `flips` (four scenes for the type flips), `sliver` (the settle stage alone on a grain at an interface).
- **How this section was made.** Its tables come from the logs' own `TABLE`, `TALLY TABLE` and `ROWS TABLE` lines, joined set by set in the probe's order, and its other tables from the `ROW` and `GATE` lines, by scripts kept in the plan's workspace (`.superpowers/sdd/2026-11-23-liquid-settling/task-A7c-logs/`: `tables.py`, `build_section.py`, `awake_rows.py`, `figures.py`); its prose figures were read from the logs named beside them.

### The tables, set by set

Columns as in "The tables" of the run base; the second table of each set is the settle stage's counts and the size rule in motion, as in the arms' tables. The game set's judges' clauses are in its `SCENE` lines.

| set | logs | scenes | wall seconds (the probe's own, summed over its jobs) |
| --- | --- | --- | --- |
| pours | `logs/record/pours.log` | 2 | 809 |
| pours2 | `logs/record/pours2__*.log` (2) | 2 | 3004 |
| family | `logs/record/family.log` | 58 | 1521 |
| outside | `logs/record/outside.log` | 8 | 22 |
| heap | `logs/record/heap.log` | 4 | 26 |
| slack | `logs/record/slack.log` | 1 | 66 |
| sink | `logs/record/sink__*.log` (9) | 9 | 3639 |
| game | `logs/record/game.log` | 6 | 1258 |
| motion | `logs/record/motion.log` | 2 | 7 |
| eruption | `logs/record/eruption.log` | 2 | 0 |
| trap | `logs/record/trap.log` | 1 | 0 |
| order | `logs/record/order.log` | 4 | 121 |
| rows | `logs/record/rows.log` | 19 | 559 |
| width | `logs/record/width__*.log` (21) | 21 | 17007 |
| deep | `logs/record/deep.log` | 2 | 1410 |
| odd | `logs/record/odd.log` | 4 | 1493 |
| flips | `logs/record/flips.log` | 4 | 87 |
| sliver | `logs/record/sliver.log` | 12 | 41 |
| all | 47 job logs | 161 | 31070 |

**pours**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour:Mercury | 60 | 85 | 25 | 0 | 0 | 0 | 0 | 57334 | 33 | 0 | 0 (0) | 668 | 0 | 1 | 0 | 0 | 373 |
| pour:Water | 60 | 95 | 35 | 0 | 0 | 0 | 0 | 41706 | 33 | 0 | 0 (0) | 708 | 0 | 1 | 0 | 0 | 436 |

**pours**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour:Mercury | 0 | 205 | 0 | 0 | 0 | MOVE_AB 9035, MOVE_BA 2837, SHARE 13702 | - | 85 | 0 | -1 | 32 | 5 (63) | 65, 6579, 19, 16 | [1048576, 596296, 0] | 0 | -2 |
| pour:Water | 0 | 240 | 0 | 0 | 0 | MOVE_AB 11576, MOVE_BA 4091, SHARE 20661 | - | 95 | 0 | -1 | 12 | 5 (70) | 70, 6562, 18, 16 | [1052205, 41392, 0] | 0 | -2 |

**pours2**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour2:wm | 147 | 257 | 110 | 171 | 0 | 0 | 0 | 78884 | 45 | 0 | 0 (0) | 1177 | 0 | 1 | 0 | 0 | 1622 |
| pour2:mw | 181 | 223 | 42 | 195 | 0 | 0 | 0 | 43986 | 45 | 0 | 0 (0) | 1386 | 0 | 1 | 0 | 0 | 1382 |

**pours2**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour2:wm | 5853 | 5140 | 2 | 0 | 8243 | MOVE_AB 19719, MOVE_BA 9558, SWAP 1443, EXCHANGE 278, SHARE 104853, XSHARE 12821, CHANGE 3137 | [8060, 2696, 0, 38] | 257 | 0 | -1 | 90 | 15 (165) | 131, 6590, 16, 10 | [1134782, 30642, 0] | 0 | -1 |
| pour2:mw | 4750 | 1921 | 5 | 0 | 31514 | MOVE_AB 45907, MOVE_BA 20311, SWAP 2251, EXCHANGE 270, SHARE 122264, XSHARE 11546, CHANGE 1885 | [2724, 536, 5, 131] | 223 | 0 | -1 | 66 | 15 (177) | 176, 6665, 18, 10 | [1056989, 593020, 0] | 0 | 68 |

**family**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fill:6/16 | 10 | 28 | 18 | 0 | 0 | 0 | 0 | 2587 | 7 | 98304 | 0 (0) | 87 | 0 | 1 | 0 | 0 | 3 |
| fill:7/16 | 10 | 29 | 19 | 0 | 0 | 0 | 0 | 5146 | 7 | 0 | 0 (0) | 100 | 0 | 1 | 0 | 0 | 4 |
| fill:8/16 | 10 | 28 | 18 | 0 | 0 | 0 | 0 | 6712 | 7 | 43690 | 0 (0) | 99 | 0 | 1 | 0 | 0 | 4 |
| fill:9/16 | 10 | 28 | 18 | 0 | 0 | 0 | 0 | 10341 | 7 | 98304 | 0 (0) | 112 | 0 | 1 | 0 | 0 | 4 |
| fill:10/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 10725 | 7 | 242186 | 0 (0) | 116 | 0 | 1 | 0 | 0 | 4 |
| fill:11/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 3832 | 7 | 286118 | 0 (0) | 116 | 0 | 1 | 0 | 0 | 4 |
| fill:12/16 | 10 | 28 | 18 | 0 | 0 | 0 | 0 | 10237 | 7 | 312612 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 5 |
| fill:13/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 5508 | 7 | 329706 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 5 |
| fill:14/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 8654 | 7 | 291178 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 4 |
| fill:15/16 | 10 | 27 | 17 | 0 | 0 | 0 | 0 | 8726 | 7 | 342590 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 4 |
| fill:16/16 | 10 | 29 | 19 | 0 | 0 | 0 | 0 | 9767 | 7 | 258996 | 0 (0) | 119 | 0 | 1 | 0 | 0 | 4 |
| a1 | 13 | 40 | 27 | 30 | 0 | 0 | 0 | 14301 | 11 | 0 | 0 (0) | 158 | 0 | 1 | 0 | 0 | 14 |
| a3:0 | 13 | 31 | 18 | 23 | 0 | 0 | 0 | 13400 | 11 | 0 | 0 (0) | 146 | 0 | 1 | 0 | 0 | 11 |
| a3:1 | 43 | 62 | 19 | 51 | 0 | 0 | 0 | 14049 | 11 | 0 | 0 (0) | 134 | 0 | 1 | 0 | 0 | 17 |
| a3:2 | 43 | 51 | 8 | 43 | 0 | 0 | 0 | 6572 | 11 | 0 | 0 (0) | 99 | 0 | 1 | 0 | 0 | 11 |
| a3:3 | 19 | 44 | 25 | 36 | 0 | 0 | 0 | 18047 | 11 | 0 | 0 (0) | 210 | 0 | 1 | 0 | 0 | 24 |
| a3:4 | 25 | 57 | 32 | 50 | 0 | 0 | 0 | 19633 | 11 | 0 | 0 (0) | 223 | 0 | 1 | 0 | 0 | 45 |
| a3:5 | 13 | 50 | 37 | 43 | 0 | 0 | 0 | 12802 | 11 | 0 | 0 (0) | 133 | 0 | 1 | 0 | 0 | 26 |
| a5 | 19 | 41 | 22 | 34 | 0 | 0 | 0 | 15233 | 11 | 65985 | 0 (0) | 273 | 0 | 1 | 0 | 0 | 42 |
| a7 | 10 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 0 |
| a8 | 41 | 55 | 14 | 48 | 0 | 0 | 0 | 63266 | 11 | 0 | 0 (0) | 138 | 0 | 1 | 0 | 0 | 8 |
| a6 | 130 | 156 | 26 | 145 | 0 | 0 | 0 | 14449 | 11 | 0 | 0 (0) | 171 | 0 | 1 | 0 | 0 | 36 |
| gen:1:3:8:2 | 9 | 32 | 23 | 26 | 0 | 0 | 0 | 13574 | 11 | 0 | 0 (0) | 124 | 0 | 1 | 0 | 0 | 16 |
| gen:1:3:8:4 | 15 | 37 | 22 | 32 | 0 | 0 | 0 | 4594 | 11 | 0 | 0 (0) | 115 | 0 | 1 | 0 | 0 | 18 |
| gen:1:3:11:2 | 9 | 35 | 26 | 28 | 0 | 0 | 0 | 14425 | 11 | 0 | 0 (0) | 114 | 0 | 1 | 0 | 0 | 17 |
| gen:1:3:11:4 | 15 | 38 | 23 | 33 | 0 | 0 | 0 | 14733 | 11 | 0 | 0 (0) | 116 | 0 | 1 | 0 | 0 | 19 |
| gen:1:3:13:2 | 9 | 28 | 19 | 21 | 0 | 0 | 0 | 14695 | 11 | 0 | 0 (0) | 106 | 0 | 1 | 0 | 0 | 11 |
| gen:1:3:13:4 | 15 | 30 | 15 | 22 | 0 | 0 | 0 | 13904 | 11 | 0 | 0 (0) | 116 | 0 | 1 | 0 | 0 | 11 |
| gen:1:6:8:2 | 15 | 41 | 26 | 34 | 0 | 0 | 0 | 18214 | 11 | 0 | 0 (0) | 171 | 0 | 1 | 0 | 0 | 25 |
| gen:1:6:8:4 | 27 | 49 | 22 | 43 | 0 | 0 | 0 | 17887 | 11 | 0 | 0 (0) | 162 | 0 | 1 | 0 | 0 | 32 |
| gen:1:6:11:2 | 15 | 39 | 24 | 28 | 0 | 0 | 0 | 17961 | 11 | 0 | 0 (0) | 141 | 0 | 1 | 0 | 0 | 22 |
| gen:1:6:11:4 | 27 | 49 | 22 | 42 | 0 | 0 | 0 | 18270 | 11 | 131071 | 0 (0) | 152 | 0 | 1 | 0 | 0 | 31 |
| gen:1:6:13:2 | 15 | 36 | 21 | 27 | 0 | 0 | 0 | 18244 | 11 | 0 | 0 (0) | 152 | 0 | 1 | 0 | 0 | 20 |
| gen:1:6:13:4 | 27 | 41 | 14 | 34 | 0 | 0 | 0 | 17069 | 11 | 0 | 0 (0) | 161 | 0 | 1 | 0 | 0 | 25 |
| gen:1:11:8:2 | 25 | 57 | 32 | 50 | 0 | 0 | 0 | 19633 | 11 | 0 | 0 (0) | 223 | 0 | 1 | 0 | 0 | 46 |
| gen:1:11:8:4 | 47 | 68 | 21 | 60 | 0 | 0 | 0 | 16673 | 11 | 0 | 0 (0) | 220 | 0 | 1 | 0 | 0 | 45 |
| gen:1:11:11:2 | 25 | 46 | 21 | 40 | 0 | 0 | 0 | 24298 | 11 | 0 | 0 (0) | 223 | 0 | 1 | 0 | 0 | 30 |
| gen:1:11:11:4 | 47 | 75 | 28 | 62 | 0 | 0 | 0 | 18054 | 11 | 49152 | 0 (0) | 185 | 0 | 1 | 0 | 0 | 41 |
| gen:1:11:13:2 | 25 | 56 | 31 | 45 | 0 | 0 | 0 | 20279 | 11 | 0 | 0 (0) | 208 | 0 | 1 | 0 | 0 | 31 |
| gen:1:11:13:4 | 47 | 67 | 20 | 56 | 0 | 0 | 0 | 20366 | 11 | 0 | 0 (0) | 205 | 0 | 1 | 0 | 0 | 36 |
| gen:2:3:8:2 | 9 | 27 | 18 | 21 | 0 | 0 | 0 | 40389 | 11 | 0 | 0 (0) | 193 | 0 | 1 | 0 | 0 | 12 |
| gen:2:3:8:4 | 15 | 34 | 19 | 29 | 0 | 0 | 0 | 15391 | 11 | 0 | 0 (0) | 211 | 0 | 1 | 0 | 0 | 19 |
| gen:2:3:11:2 | 9 | 30 | 21 | 23 | 0 | 0 | 0 | 6752 | 11 | 43691 | 0 (0) | 186 | 0 | 1 | 0 | 0 | 13 |
| gen:2:3:11:4 | 15 | 34 | 19 | 31 | 0 | 0 | 0 | 12350 | 11 | 0 | 0 (0) | 188 | 0 | 1 | 0 | 0 | 18 |
| gen:2:3:13:2 | 9 | 36 | 27 | 26 | 0 | 0 | 0 | 18741 | 11 | 0 | 0 (0) | 171 | 0 | 1 | 0 | 0 | 13 |
| gen:2:3:13:4 | 15 | 40 | 25 | 30 | 0 | 0 | 0 | 18075 | 11 | 0 | 0 (0) | 189 | 0 | 1 | 0 | 0 | 19 |
| gen:2:6:8:2 | 15 | 42 | 27 | 34 | 0 | 0 | 0 | 18595 | 11 | 0 | 0 (0) | 226 | 0 | 1 | 0 | 0 | 33 |
| gen:2:6:8:4 | 27 | 49 | 22 | 39 | 0 | 0 | 0 | 18500 | 11 | 0 | 0 (0) | 241 | 0 | 1 | 0 | 0 | 44 |
| gen:2:6:11:2 | 15 | 38 | 23 | 32 | 0 | 0 | 0 | 16632 | 11 | 43691 | 0 (0) | 241 | 0 | 1 | 0 | 0 | 32 |
| gen:2:6:11:4 | 27 | 48 | 21 | 40 | 0 | 0 | 0 | 18779 | 11 | 106721 | 0 (0) | 231 | 0 | 1 | 0 | 0 | 29 |
| gen:2:6:13:2 | 15 | 40 | 25 | 32 | 0 | 0 | 0 | 17111 | 11 | 0 | 0 (0) | 218 | 0 | 1 | 0 | 0 | 21 |
| gen:2:6:13:4 | 27 | 47 | 20 | 38 | 0 | 0 | 0 | 9997 | 11 | 0 | 0 (0) | 233 | 0 | 1 | 0 | 0 | 29 |
| gen:2:11:8:2 | 25 | 51 | 26 | 41 | 0 | 0 | 0 | 17848 | 12 | 0 | 0 (0) | 301 | 0 | 1 | 0 | 0 | 43 |
| gen:2:11:8:4 | 47 | 72 | 25 | 65 | 0 | 0 | 0 | 17581 | 12 | 0 | 0 (0) | 334 | 0 | 1 | 0 | 0 | 93 |
| gen:2:11:11:2 | 25 | 59 | 34 | 45 | 0 | 0 | 0 | 24313 | 12 | 43691 | 0 (0) | 304 | 0 | 1 | 0 | 0 | 90 |
| gen:2:11:11:4 | 47 | 73 | 26 | 59 | 0 | 0 | 0 | 17323 | 12 | 0 | 0 (0) | 311 | 0 | 1 | 0 | 0 | 100 |
| gen:2:11:13:2 | 25 | 47 | 22 | 35 | 0 | 0 | 0 | 21685 | 12 | 0 | 0 (0) | 284 | 0 | 1 | 0 | 0 | 52 |
| gen:2:11:13:4 | 47 | 67 | 20 | 60 | 0 | 0 | 0 | 21291 | 12 | 0 | 0 (0) | 270 | 0 | 1 | 0 | 0 | 73 |

**family**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fill:6/16 | 0 | 61 | 0 | 0 | 0 | MOVE_AB 17, MOVE_BA 32, SHARE 130 | - | 28 | 0 | -1 | 11 | 6 (7) | 7, 168, 22, 16 | [1048576, 196576, 0] | 0 | -2 |
| fill:7/16 | 0 | 94 | 0 | 0 | 0 | MOVE_AB 9, MOVE_BA 41, SHARE 282 | - | 29 | 0 | -1 | 10 | 5 (7) | 7, 168, 21, 16 | [1032193, 196576, 0] | 0 | -2 |
| fill:8/16 | 0 | 73 | 0 | 0 | 0 | MOVE_AB 30, MOVE_BA 21, SHARE 159 | - | 28 | 0 | -1 | 8 | 5 (7) | 7, 168, 21, 16 | [917505, 180196, 0] | 0 | -2 |
| fill:9/16 | 0 | 95 | 0 | 0 | 0 | MOVE_AB 65, MOVE_BA 44, SHARE 310 | - | 28 | 0 | -1 | 5 | 4 (6) | 6, 168, 20, 16 | [1032192, 180196, 0] | 0 | -2 |
| fill:10/16 | 0 | 89 | 0 | 0 | 0 | MOVE_AB 125, MOVE_BA 54, SHARE 412 | - | 27 | 0 | -1 | 3 | 2 (7) | 7, 168, 18, 16 | [873816, 196576, 0] | 0 | -2 |
| fill:11/16 | 0 | 89 | 0 | 0 | 0 | MOVE_AB 185, MOVE_BA 69, SHARE 435 | - | 27 | 0 | -1 | 4 | 1 (6) | 6, 168, 17, 16 | [901122, 186748, 0] | 0 | -2 |
| fill:12/16 | 0 | 103 | 0 | 0 | 0 | MOVE_AB 172, MOVE_BA 59, SHARE 453 | - | 28 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:13/16 | 0 | 92 | 0 | 0 | 0 | MOVE_AB 129, MOVE_BA 84, SHARE 454 | - | 27 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:14/16 | 0 | 106 | 0 | 0 | 0 | MOVE_AB 107, MOVE_BA 55, SHARE 424 | - | 27 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:15/16 | 0 | 102 | 0 | 0 | 0 | MOVE_AB 125, MOVE_BA 67, SHARE 329 | - | 27 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| fill:16/16 | 0 | 110 | 0 | 0 | 0 | MOVE_AB 163, MOVE_BA 45, SHARE 570 | - | 29 | 0 | -1 | 1 | 1 (21) | 21, 150, 17, 16 | [1048031, 22816, 0] | 0 | -2 |
| a1 | 356 | 948 | 0 | 0 | 337 | MOVE_AB 303, MOVE_BA 237, SWAP 79, EXCHANGE 7, SHARE 2532, XSHARE 556, CHANGE 221 | - | 40 | 0 | -1 | 10 | 9 (24) | 22, 136, 19, 16 | [1048576, 44095, 0] | 0 | 8 |
| a3:0 | 298 | 746 | 0 | 0 | 541 | MOVE_AB 379, MOVE_BA 201, SWAP 64, EXCHANGE 20, SHARE 2547, XSHARE 485, CHANGE 156 | - | 31 | 0 | -1 | 11 | 6 (13) | 11, 138, 20, 16 | [1048576, 83842, 0] | 0 | -1 |
| a3:1 | 396 | 886 | 0 | 0 | 499 | MOVE_AB 548, MOVE_BA 394, SWAP 67, EXCHANGE 9, SHARE 5345, XSHARE 477, CHANGE 140 | - | 62 | 0 | -1 | 44 | 12 (36) | 4, 56, 7, 1 | [1048576, 173643, 0] | 0 | 8 |
| a3:2 | 12 | 253 | 0 | 0 | 213 | MOVE_AB 97, MOVE_BA 97, SWAP 11, EXCHANGE 3, SHARE 3351, XSHARE 113, CHANGE 22 | - | 51 | 0 | -1 | 41 | 12 (21) | 4, 120, 12, 1 | [1048576, 39312, 0] | 0 | 9 |
| a3:3 | 245 | 1012 | 0 | 0 | 871 | MOVE_AB 388, MOVE_BA 278, SWAP 90, EXCHANGE 15, SHARE 2075, XSHARE 420, CHANGE 148 | - | 44 | 0 | -1 | 17 | 11 (36) | 21, 122, 20, 16 | [1048576, 4309, 0] | 0 | -1 |
| a3:4 | 436 | 1168 | 0 | 0 | 1063 | MOVE_AB 636, MOVE_BA 427, SWAP 123, EXCHANGE 14, SHARE 3882, XSHARE 990, CHANGE 232 | - | 57 | 0 | -1 | 28 | 13 (40) | 39, 149, 15, 9 | [1048576, 19238, 0] | 0 | -1 |
| a3:5 | 175 | 1040 | 0 | 0 | 403 | MOVE_AB 441, MOVE_BA 201, SWAP 56, EXCHANGE 3, SHARE 2093, XSHARE 417, CHANGE 44 | - | 50 | 0 | -1 | 20 | 4 (10) | 10, 168, 20, 16 | [873814, 180196, 0] | 0 | 9 |
| a5 | 857 | 1400 | 0 | 0 | 911 | MOVE_AB 744, MOVE_BA 561, SWAP 147, EXCHANGE 25, SHARE 4345, XSHARE 1277, CHANGE 406 | - | 41 | 0 | -1 | 17 | 14 (30) | 30, 131, 15, 11 | [1048576, 44412, 0] | 0 | 7 |
| a7 | 0 | 11 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| a8 | 93 | 341 | 0 | 0 | 534 | MOVE_AB 125, MOVE_BA 130, SWAP 60, EXCHANGE 5, SHARE 1482, XSHARE 255, CHANGE 56 | - | 55 | 0 | -1 | 1 | 6 (49) | 49, 139, 10, 8 | [1048576, 2481, 0] | 0 | -1 |
| a6 | 263 | 1189 | 0 | 0 | 34 | MOVE_AB 550, MOVE_BA 278, SWAP 48, EXCHANGE 11, SHARE 3153, XSHARE 382, CHANGE 108 | - | 156 | 0 | -1 | 39 | 19 (143) | 7, 168, 22, 16 | [1048576, 29015, 0] | 0 | 8 |
| gen:1:3:8:2 | 321 | 3042 | 0 | 0 | 434 | MOVE_AB 236, MOVE_BA 190, SWAP 61, EXCHANGE 7, SHARE 2171, XSHARE 505, CHANGE 171 | - | 32 | 0 | -1 | 11 | 7 (25) | 15, 168, 18, 16 | [1048576, 4851, 0] | 0 | -1 |
| gen:1:3:8:4 | 441 | 822 | 0 | 0 | 672 | MOVE_AB 353, MOVE_BA 180, SWAP 63, EXCHANGE 11, SHARE 2613, XSHARE 552, CHANGE 195 | - | 37 | 0 | -1 | 19 | 8 (22) | 10, 168, 25, 16 | [1048576, 121936, 0] | 0 | -1 |
| gen:1:3:11:2 | 241 | 862 | 0 | 0 | 387 | MOVE_AB 197, MOVE_BA 194, SWAP 51, EXCHANGE 16, SHARE 2629, XSHARE 609, CHANGE 112 | - | 35 | 0 | -1 | 12 | 8 (15) | 15, 154, 23, 16 | [1048576, 72668, 0] | 0 | -1 |
| gen:1:3:11:4 | 391 | 1356 | 0 | 0 | 469 | MOVE_AB 323, MOVE_BA 265, SWAP 51, EXCHANGE 9, SHARE 2868, XSHARE 543, CHANGE 179 | - | 38 | 0 | -1 | 22 | 10 (31) | 13, 155, 24, 16 | [1048576, 7691, 0] | 0 | -1 |
| gen:1:3:13:2 | 178 | 524 | 0 | 0 | 996 | MOVE_AB 70, MOVE_BA 156, SWAP 45, EXCHANGE 12, SHARE 1618, XSHARE 367, CHANGE 88 | - | 28 | 0 | -1 | 6 | 3 (15) | 10, 155, 21, 16 | [1048576, 86951, 0] | 0 | -1 |
| gen:1:3:13:4 | 172 | 747 | 0 | 0 | 1349 | MOVE_AB 64, MOVE_BA 296, SWAP 40, EXCHANGE 11, SHARE 1603, XSHARE 423, CHANGE 144 | - | 30 | 0 | -1 | 13 | 10 (8) | 8, 141, 26, 16 | [1048576, 180196, 0] | 0 | -1 |
| gen:1:6:8:2 | 350 | 1280 | 0 | 0 | 537 | MOVE_AB 342, MOVE_BA 205, SWAP 98, EXCHANGE 11, SHARE 2501, XSHARE 580, CHANGE 176 | - | 41 | 0 | -1 | 14 | 17 (32) | 32, 154, 12, 9 | [1048576, 6036, 0] | 0 | -1 |
| gen:1:6:8:4 | 350 | 1314 | 0 | 0 | 402 | MOVE_AB 359, MOVE_BA 299, SWAP 74, EXCHANGE 15, SHARE 2978, XSHARE 509, CHANGE 209 | - | 49 | 0 | -1 | 32 | 13 (22) | 22, 152, 27, 16 | [1048576, 189982, 0] | 0 | -1 |
| gen:1:6:11:2 | 198 | 780 | 0 | 0 | 55 | MOVE_AB 157, MOVE_BA 224, SWAP 49, EXCHANGE 12, SHARE 2249, XSHARE 328, CHANGE 107 | - | 39 | 0 | -1 | 15 | 13 (28) | 15, 153, 24, 16 | [1048576, 5908, 0] | 0 | -1 |
| gen:1:6:11:4 | 477 | 1421 | 0 | 0 | 188 | MOVE_AB 642, MOVE_BA 360, SWAP 77, EXCHANGE 20, SHARE 3379, XSHARE 569, CHANGE 223 | - | 49 | 0 | -1 | 35 | 14 (30) | 23, 155, 25, 16 | [1048576, 143812, 0] | 0 | -1 |
| gen:1:6:13:2 | 226 | 610 | 0 | 0 | 265 | MOVE_AB 164, MOVE_BA 212, SWAP 62, SHARE 2175, XSHARE 422, CHANGE 142 | - | 36 | 0 | -1 | 13 | 6 (25) | 18, 139, 24, 16 | [1048576, 22664, 0] | 0 | -1 |
| gen:1:6:13:4 | 379 | 659 | 0 | 0 | 1794 | MOVE_AB 284, MOVE_BA 390, SWAP 151, EXCHANGE 22, SHARE 2600, XSHARE 749, CHANGE 308 | - | 41 | 0 | -1 | 24 | 13 (24) | 8, 141, 26, 16 | [1048576, 180196, 0] | 0 | -1 |
| gen:1:11:8:2 | 436 | 1168 | 0 | 0 | 1063 | MOVE_AB 636, MOVE_BA 427, SWAP 123, EXCHANGE 14, SHARE 3882, XSHARE 990, CHANGE 232 | - | 57 | 0 | -1 | 28 | 13 (40) | 39, 149, 15, 9 | [1048576, 19238, 0] | 0 | -1 |
| gen:1:11:8:4 | 503 | 1493 | 0 | 0 | 983 | MOVE_AB 1284, MOVE_BA 392, SWAP 139, EXCHANGE 10, SHARE 4239, XSHARE 740, CHANGE 214 | - | 68 | 0 | -1 | 55 | 18 (46) | 22, 152, 27, 16 | [1043866, 186748, 0] | 0 | -1 |
| gen:1:11:11:2 | 368 | 1484 | 0 | 0 | 287 | MOVE_AB 529, MOVE_BA 416, SWAP 98, EXCHANGE 14, SHARE 3056, XSHARE 743, CHANGE 262 | - | 46 | 0 | -1 | 25 | 10 (36) | 15, 153, 24, 16 | [1048576, 12639, 0] | 0 | -1 |
| gen:1:11:11:4 | 841 | 1460 | 0 | 0 | 474 | MOVE_AB 1535, MOVE_BA 701, SWAP 176, EXCHANGE 41, SHARE 6176, XSHARE 1180, CHANGE 364 | - | 75 | 0 | -1 | 60 | 15 (61) | 41, 153, 27, 16 | [1048576, 14804, 0] | 0 | 8 |
| gen:1:11:13:2 | 471 | 1203 | 0 | 0 | 852 | MOVE_AB 645, MOVE_BA 644, SWAP 164, EXCHANGE 22, SHARE 5526, XSHARE 1019, CHANGE 274 | - | 56 | 0 | -1 | 27 | 8 (37) | 18, 139, 24, 16 | [1048576, 42898, 0] | 0 | -1 |
| gen:1:11:13:4 | 726 | 1078 | 0 | 0 | 3121 | MOVE_AB 1451, MOVE_BA 1005, SWAP 230, EXCHANGE 31, SHARE 7141, XSHARE 1551, CHANGE 602 | - | 67 | 0 | -1 | 48 | 21 (48) | 8, 141, 26, 16 | [1048576, 180196, 0] | 0 | -1 |
| gen:2:3:8:2 | 504 | 946 | 0 | 0 | 454 | MOVE_AB 290, MOVE_BA 265, SWAP 78, EXCHANGE 17, SHARE 2466, XSHARE 640, CHANGE 230 | - | 27 | 0 | -1 | 7 | 5 (16) | 13, 155, 11, 7 | [1048576, 42794, 0] | 0 | -1 |
| gen:2:3:8:4 | 752 | 1264 | 0 | 0 | 429 | MOVE_AB 569, MOVE_BA 334, SWAP 61, EXCHANGE 18, SHARE 3288, XSHARE 778, CHANGE 321 | - | 34 | 0 | -1 | 13 | 17 (21) | 11, 168, 26, 16 | [1048576, 89385, 0] | 0 | -1 |
| gen:2:3:11:2 | 370 | 790 | 0 | 0 | 230 | MOVE_AB 233, MOVE_BA 204, SWAP 59, EXCHANGE 7, SHARE 2457, XSHARE 697, CHANGE 223 | - | 30 | 0 | -1 | 10 | 7 (15) | 12, 139, 20, 16 | [1048576, 106923, 0] | 0 | -1 |
| gen:2:3:11:4 | 581 | 921 | 0 | 0 | 603 | MOVE_AB 429, MOVE_BA 387, SWAP 90, EXCHANGE 16, SHARE 3518, XSHARE 837, CHANGE 298 | - | 34 | 0 | -1 | 17 | 14 (26) | 10, 155, 23, 16 | [1048576, 8125, 0] | 0 | -1 |
| gen:2:3:13:2 | 369 | 1020 | 0 | 0 | 277 | MOVE_AB 246, MOVE_BA 265, SWAP 59, EXCHANGE 5, SHARE 3420, XSHARE 535, CHANGE 194 | - | 36 | 0 | -1 | 11 | 8 (25) | 12, 140, 22, 16 | [1048576, 10469, 0] | 0 | 8 |
| gen:2:3:13:4 | 436 | 887 | 0 | 0 | 280 | MOVE_AB 344, MOVE_BA 325, SWAP 50, EXCHANGE 5, SHARE 4514, XSHARE 527, CHANGE 165 | - | 40 | 0 | -1 | 17 | 11 (18) | 9, 141, 25, 16 | [1048576, 114738, 0] | 0 | 7 |
| gen:2:6:8:2 | 882 | 1614 | 1 | 0 | 760 | MOVE_AB 681, MOVE_BA 563, SWAP 148, EXCHANGE 17, SHARE 4531, XSHARE 1127, CHANGE 455 | - | 42 | 0 | -1 | 19 | 9 (25) | 27, 140, 17, 12 | [1048576, 38443, 0] | 0 | -1 |
| gen:2:6:8:4 | 1391 | 1003 | 0 | 0 | 796 | MOVE_AB 1434, MOVE_BA 756, SWAP 132, EXCHANGE 21, SHARE 5685, XSHARE 1445, CHANGE 490 | - | 49 | 0 | -1 | 28 | 14 (30) | 11, 168, 26, 16 | [1048576, 84211, 0] | 0 | -1 |
| gen:2:6:11:2 | 706 | 808 | 0 | 0 | 841 | MOVE_AB 481, MOVE_BA 442, SWAP 148, EXCHANGE 25, SHARE 4660, XSHARE 1037, CHANGE 405 | - | 38 | 0 | -1 | 14 | 8 (29) | 24, 107, 20, 16 | [1048576, 23041, 0] | 0 | 7 |
| gen:2:6:11:4 | 976 | 1719 | 0 | 0 | 398 | MOVE_AB 858, MOVE_BA 466, SWAP 114, EXCHANGE 23, SHARE 5264, XSHARE 1177, CHANGE 519 | - | 48 | 0 | -1 | 27 | 15 (26) | 26, 139, 24, 16 | [1048576, 167092, 0] | 0 | -1 |
| gen:2:6:13:2 | 544 | 760 | 0 | 0 | 767 | MOVE_AB 394, MOVE_BA 393, SWAP 107, EXCHANGE 16, SHARE 4335, XSHARE 966, CHANGE 295 | - | 40 | 0 | -1 | 15 | 7 (12) | 12, 140, 21, 16 | [1048576, 167092, 0] | 0 | -1 |
| gen:2:6:13:4 | 882 | 1330 | 0 | 0 | 304 | MOVE_AB 660, MOVE_BA 555, SWAP 110, EXCHANGE 7, SHARE 5844, XSHARE 886, CHANGE 353 | - | 47 | 0 | -1 | 25 | 17 (25) | 20, 141, 26, 16 | [1048576, 150712, 0] | 0 | 7 |
| gen:2:11:8:2 | 1203 | 1975 | 0 | 0 | 913 | MOVE_AB 842, MOVE_BA 714, SWAP 196, EXCHANGE 30, SHARE 5881, XSHARE 1641, CHANGE 595 | - | 51 | 0 | -1 | 26 | 17 (38) | 38, 141, 15, 10 | [1048576, 26645, 0] | 0 | 7 |
| gen:2:11:8:4 | 2077 | 1275 | 0 | 0 | 1157 | MOVE_AB 3072, MOVE_BA 1345, SWAP 318, EXCHANGE 43, SHARE 9179, XSHARE 2187, CHANGE 781 | - | 72 | 0 | -1 | 53 | 18 (38) | 11, 168, 26, 16 | [1048576, 170368, 0] | 0 | -1 |
| gen:2:11:11:2 | 1027 | 1186 | 0 | 0 | 644 | MOVE_AB 1039, MOVE_BA 647, SWAP 159, EXCHANGE 30, SHARE 7471, XSHARE 1452, CHANGE 508 | - | 59 | 0 | -1 | 25 | 22 (39) | 39, 141, 14, 8 | [1048576, 40006, 0] | 0 | -1 |
| gen:2:11:11:4 | 1829 | 2363 | 0 | 0 | 547 | MOVE_AB 1812, MOVE_BA 879, SWAP 260, EXCHANGE 46, SHARE 9704, XSHARE 2020, CHANGE 868 | - | 73 | 0 | -1 | 49 | 22 (49) | 26, 139, 24, 16 | [1048576, 151967, 0] | 0 | 8 |
| gen:2:11:13:2 | 658 | 961 | 0 | 0 | 378 | MOVE_AB 697, MOVE_BA 474, SWAP 124, EXCHANGE 15, SHARE 5743, XSHARE 979, CHANGE 454 | - | 47 | 0 | -1 | 22 | 12 (34) | 26, 140, 22, 16 | [1048576, 6666, 0] | 0 | 7 |
| gen:2:11:13:4 | 1413 | 1163 | 0 | 0 | 470 | MOVE_AB 2007, MOVE_BA 917, SWAP 219, EXCHANGE 20, SHARE 9741, XSHARE 1966, CHANGE 681 | - | 67 | 0 | -1 | 46 | 17 (25) | 20, 141, 26, 16 | [1048576, 150712, 0] | 0 | 7 |

**outside**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| lay:2:m | 10 | 28 | 18 | 0 | 0 | 0 | 0 | 14301 | 11 | 0 | 0 (0) | 66 | 0 | 1 | 0 | 0 | 3 |
| lay:4:m | 10 | 26 | 16 | 0 | 0 | 0 | 0 | 18336 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 3 |
| lay:6:m | 10 | 24 | 14 | 0 | 0 | 0 | 0 | 18190 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 3 |
| t3:1 | 10 | 26 | 16 | 0 | 0 | 0 | 0 | 14621 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 3 |
| a1w | 13 | 31 | 18 | 0 | 0 | 0 | 0 | 3477 | 11 | 0 | 0 (0) | 170 | 0 | 1 | 0 | 0 | 7 |
| thin:2:m | 10 | 12 | 2 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 54 | 0 | 1 | 0 | 0 | 0 |
| thin:4:m | 10 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 0 |
| thin:6:m | 10 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 11 | 0 | 0 (0) | 76 | 0 | 1 | 0 | 0 | 0 |

**outside**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| lay:2:m | 0 | 17 | 0 | 0 | 0 | MOVE_AB 8, SHARE 1509 | - | 28 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| lay:4:m | 0 | 26 | 0 | 0 | 0 | MOVE_AB 7, MOVE_BA 1, SHARE 1563 | - | 26 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| lay:6:m | 0 | 17 | 0 | 0 | 0 | MOVE_AB 5, MOVE_BA 2, SHARE 1442 | - | 24 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| t3:1 | 0 | 17 | 0 | 0 | 0 | MOVE_AB 5, SHARE 1525 | - | 26 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| a1w | 0 | 93 | 0 | 0 | 0 | MOVE_AB 186, MOVE_BA 121, SHARE 1319 | - | 31 | 0 | -1 | 4 | 2 (12) | 12, 168, 21, 16 | [1048575, 180196, 0] | 0 | -2 |
| thin:2:m | 0 | 7 | 0 | 0 | 0 | - | - | 12 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| thin:4:m | 0 | 11 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |
| thin:6:m | 0 | 13 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 8 |

**heap**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| heap:Mercury | 0 | 5 | 5 | 0 | 0 | 0 | 0 | 15242 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 2 |
| heap:Water | 0 | 13 | 13 | 0 | 0 | 0 | 0 | 18078 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 4 |
| heap:Acid | 0 | 17 | 17 | 0 | 0 | 0 | 0 | 18588 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 6 |
| heap:Oil | 0 | 32 | 32 | 0 | 0 | 0 | 0 | 19398 | 11 | 0 | 0 (0) | 216 | 0 | 1 | 0 | 0 | 12 |

**heap**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| heap:Mercury | 0 | 33 | 0 | 0 | 0 | SHARE 439 | - | 5 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| heap:Water | 0 | 33 | 0 | 0 | 0 | SHARE 1268 | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| heap:Acid | 0 | 33 | 0 | 0 | 0 | SHARE 1813 | - | 17 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| heap:Oil | 0 | 33 | 0 | 0 | 0 | SHARE 3452 | - | 32 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |

**slack**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| slack | 0 | 15 | 15 | 0 | 0 | 0 | 0 | 20915 | 12 | 0 | 0 (0) | 2644 | 0 | 1 | 0 | 0 | 66 |

**slack**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| slack | 0 | 72 | 0 | 0 | 0 | MOVE_AB 444, MOVE_BA 710, SHARE 9076 | - | 15 | 0 | -1 | 4 | 2 (3) | 3, 117, 2, 1 | [1121385, 16746, 0] | 0 | -2 |

**sink**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sink:1 | 0 | -1 | - | 7 | 0 | 0 | 0 | 0 | 6 | 0 | 0 (0) | 336 | 0 | -1 | 0 | 0 | 2 |
| sink:mercury_in_water | 0 | -1 | - | 45 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 255 |
| sink:mercury_in_oil | 0 | -1 | - | 102 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 641 |
| sink:mercury_in_acid | 0 | -1 | - | 62 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 378 |
| sink:sand_in_water | 0 | -1 | - | 69 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 442 |
| sink:grain_in_water | 0 | -1 | - | 69 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1681 | 0 | -1 | 0 | 0 | 400 |
| sink:water_in_mercury | 0 | -1 | - | 23 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 119 |
| sink:oil_in_water | 0 | -1 | - | -1 | 0 | 0 | 0 | 0 | 5 | 0 | 2097152 (1) | 1680 | 0 | -1 | 0 | 0 | 1144 |
| sink:cell_of_mercury_in_water | 0 | -1 | - | 45 | 0 | 0 | 0 | 0 | 5 | 0 | 0 (0) | 1680 | 0 | -1 | 0 | 0 | 258 |

**sink**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sink:1 | 75 | 26 | 0 | 0 | 0 | SWAP 6 | [324, 0, 6, 0] | 8 | 0 | -1 | - | - | - | - | - | 10 |
| sink:mercury_in_water | 511 | 26 | 0 | 0 | 0 | SWAP 41 | [2332, 0, 41, 0] | -1 | 0 | -1 | - | - | - | - | - | 70 |
| sink:mercury_in_oil | 1200 | 26 | 0 | 0 | 0 | SWAP 41 | [5073, 0, 41, 0] | -1 | 0 | -1 | - | - | - | - | - | 70 |
| sink:mercury_in_acid | 712 | 26 | 0 | 0 | 0 | SWAP 41 | [3145, 0, 41, 0] | -1 | 0 | -1 | - | - | - | - | - | 70 |
| sink:sand_in_water | 800 | 26 | 0 | 0 | 0 | SWAP 41 | [3290, 0, 41, 0] | 70 | 0 | -1 | - | - | - | - | - | 70 |
| sink:grain_in_water | 800 | 30 | 0 | 0 | 0 | CHANGE 41 | [3287, 0, 41, 0] | 70 | 0 | -1 | - | - | - | - | - | 70 |
| sink:water_in_mercury | 246 | 26 | 0 | 0 | 0 | SWAP 41 | [1177, 0, 41, 0] | 26 | 0 | -1 | - | - | - | - | - | 29 |
| sink:oil_in_water | 2380 | 26 | 0 | 0 | 0 | SWAP 39 | [9539, 0, 39, 0] | -1 | 0 | -1 | - | - | - | - | - | -1 |
| sink:cell_of_mercury_in_water | 2554 | 197 | 0 | 0 | 1019 | SWAP 124, XSHARE 98, CHANGE 213 | [1733, 0, 41, 2] | -1 | 0 | -1 | - | - | - | - | - | 70 |

**game**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| game:fill | 30 | -1 | - | 0 | 0 | 0 | 0 | 35777 | 23 | 0 | 0 (0) | 284 | 0 | -1 | 0 | 0 | 220 |
| game:fill_10 | 10 | 45 | 35 | 0 | 0 | 0 | 0 | 19578 | 23 | 0 | 0 (0) | 120 | 0 | 1 | 0 | 0 | 197 |
| game:laid_scaled | 10 | 95 | 85 | 0 | 0 | 0 | 0 | 60968 | 33 | 0 | 0 (0) | 228 | 0 | 1 | 0 | 0 | 352 |
| game:poured | 40 | 117 | 77 | 69 | 0 | 0 | 0 | 52189 | 33 | 0 | 0 (0) | 427 | 0 | 1 | 0 | 0 | 480 |
| game:calm | 0 | -1 | - | 0 | 0 | 0 | 0 | 0 | 23 | 0 | 0 (0) | 192 | 0 | -1 | 0 | 0 | 2 |
| game:level | 10 | -1 | - | 0 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 228 | 0 | -1 | 0 | 0 | 5 |

**game**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| game:fill | 0 | 104 | 0 | 0 | 0 | MOVE_AB 331, MOVE_BA 361, SHARE 4063 | - | 68 | 0 | -1 | 23 | 10 (37) | 16, 6768, 22, 16 | [1004889, 543832, 0] | 0 | -2 |
| game:fill_10 | 0 | 95 | 0 | 0 | 0 | MOVE_AB 133, MOVE_BA 184, SHARE 3203 | - | 45 | 0 | -1 | 4 | 6 (16) | 16, 6768, 22, 16 | [1048574, 543832, 0] | 0 | -2 |
| game:laid_scaled | 0 | 34 | 0 | 0 | 0 | MOVE_AB 7, MOVE_BA 3, SHARE 28501 | - | 95 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 68 |
| game:poured | 1719 | 1158 | 0 | 0 | 3029 | MOVE_AB 1618, MOVE_BA 1168, SWAP 431, EXCHANGE 40, SHARE 30527, XSHARE 3414, CHANGE 1010 | - | 117 | 0 | -1 | 27 | 9 (51) | 45, 6576, 22, 16 | [1048576, 543832, 0] | 0 | -1 |
| game:calm | 0 | 2 | 0 | 0 | 0 | - | - | 2 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | -2 |
| game:level | 0 | 11 | 0 | 0 | 0 | - | - | 13 | 0 | -1 | 0 | 0 (-1) | - | - | 0 | 68 |

**motion**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| motion:bubble | 3 | 15 | 12 | 0 | 0 | 0 | 0 | 15554 | 11 | 0 | 0 (0) | 63 | 0 | 1 | 0 | 0 | 2 |
| motion:wash | 10 | 24 | 14 | 0 | 0 | 0 | 0 | 5822 | 5 | 115439 | 0 (0) | 78 | 0 | 1 | 0 | 0 | 4 |

**motion**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| motion:bubble | 0 | 37 | 0 | 0 | 0 | MOVE_AB 6, MOVE_BA 13, SHARE 287 | - | 15 | 0 | -1 | 2 | 1 (7) | 8, 149, 9, 8 | [1048576, 18178, 0] | 0 | -2 |
| motion:wash | 25 | 145 | 0 | 0 | 0 | MOVE_AB 66, MOVE_BA 29, SWAP 8, SHARE 247, CHANGE 1 | - | 24 | 0 | -1 | 11 | 10 (12) | 9, 151, 23, 16 | [1032403, 196576, 0] | 0 | -2 |

**eruption**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| eruption:water | 0 | -1 | - | -1 | - | - | - | - | - | - | - | - | - | -1 | 0 | 0 | 0 |
| eruption:mercury | 0 | -1 | - | -1 | - | - | - | - | - | - | - | - | - | -1 | 0 | 0 | 0 |

**trap**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| trap | 0 | 2 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 (0) | 8 | 0 | 1 | 0 | 0 | 0 |

**trap**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| trap | 0 | 6 | 0 | 0 | 0 | SHARE 1 | - | 2 | 0 | -1 | - | - | - | - | - | -2 |

**order**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| order:a1 | 13 | -1 | - | 30 | 0 | 0 | 0 | 14301 | 11 | 0 | 0 (0) | 158 | 0 | -1 | 0 | 0 | 31 |
| order:gen:2:6:13:2 | 15 | -1 | - | 32 | 0 | 0 | 0 | 17111 | 11 | 0 | 0 (0) | 218 | 0 | -1 | 0 | 0 | 44 |
| order:a3:5 | 13 | 50 | 37 | 43 | 0 | 0 | 0 | 12802 | 11 | 0 | 0 (0) | 133 | 0 | 1 | 0 | 0 | 34 |
| order:fill:11/16 | 10 | -1 | - | 0 | 0 | 0 | 0 | 3832 | 7 | 286118 | 0 (0) | 116 | 0 | -1 | 0 | 0 | 11 |

**order**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| order:a1 | 356 | 948 | 0 | 0 | 337 | MOVE_AB 303, MOVE_BA 237, SWAP 79, EXCHANGE 7, SHARE 2532, XSHARE 556, CHANGE 221 | - | 40 | 0 | -1 | 10 | 9 (24) | 22, 136, 19, 16 | [1048576, 44095, 0] | 0 | 8 |
| order:gen:2:6:13:2 | 544 | 760 | 0 | 0 | 767 | MOVE_AB 394, MOVE_BA 393, SWAP 107, EXCHANGE 16, SHARE 4335, XSHARE 966, CHANGE 295 | - | 40 | 0 | -1 | 15 | 7 (12) | 12, 140, 21, 16 | [1048576, 167092, 0] | 0 | -1 |
| order:a3:5 | 175 | 1040 | 0 | 0 | 403 | MOVE_AB 441, MOVE_BA 201, SWAP 56, EXCHANGE 3, SHARE 2093, XSHARE 417, CHANGE 44 | - | 50 | 0 | -1 | 20 | 4 (10) | 10, 168, 20, 16 | [873814, 180196, 0] | 0 | 9 |
| order:fill:11/16 | 0 | 89 | 0 | 0 | 0 | MOVE_AB 185, MOVE_BA 69, SHARE 435 | - | 27 | 0 | -1 | 4 | 1 (6) | 6, 168, 17, 16 | [901122, 186748, 0] | 0 | -2 |

**rows**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| rows:mix:3:5:half | 0 | 19 | 19 | 0 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 640 | 0 | 1 | 0 | 0 | 31 |
| rows:mix:3:5:alt | 0 | 9 | 9 | 0 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 640 | 0 | 1 | 0 | 0 | 13 |
| rows:mix:1:7:half | 0 | 24 | 24 | 10 | 0 | 0 | 0 | 37306 | 16 | 0 | 0 (0) | 640 | 0 | 1 | 0 | 0 | 47 |
| rows:mix:0:8:half | 0 | 32 | 32 | 14 | 0 | 0 | 0 | 35345 | 16 | 0 | 0 (0) | 640 | 0 | 1 | 0 | 0 | 70 |
| rows:mix:3:5:floor | 0 | 19 | 19 | 0 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 384 | 0 | 1 | 0 | 0 | 28 |
| rows:mix:3:5:surface | 0 | 19 | 19 | 0 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 384 | 0 | 1 | 0 | 0 | 19 |
| rows:mix:3:5:oil | 0 | 49 | 49 | 0 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 640 | 0 | 1 | 0 | 0 | 57 |
| rows:mix:3:5:iron | 0 | 72 | 72 | 0 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 640 | 0 | 1 | 0 | 0 | 98 |
| rows:film:1:3 | 0 | 19 | 19 | 0 | 0 | 0 | 0 | 27888 | 16 | 0 | 0 (0) | 288 | 0 | 1 | 0 | 0 | 13 |
| rows:film:0:3 | 0 | 7 | 7 | 0 | 0 | 0 | 0 | 356603 | 16 | 0 | 0 (0) | 280 | 0 | 1 | 0 | 0 | 5 |
| rows:film:0:1 | 0 | 2 | 2 | 0 | 0 | 0 | 0 | 131072 | 16 | 0 | 0 (0) | 264 | 0 | 1 | 0 | 0 | 1 |
| rows:film:0:4 | 0 | 10 | 10 | 0 | 0 | 0 | 0 | 427114 | 16 | 0 | 0 (0) | 288 | 0 | 1 | 0 | 0 | 7 |
| rows:film:0:4:oil | 0 | 24 | 24 | 0 | 0 | 0 | 0 | 428259 | 16 | 0 | 0 (0) | 288 | 0 | 1 | 0 | 0 | 16 |
| rows:drop:floor | 0 | 2 | 2 | 0 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 383 | 0 | 1 | 0 | 0 | 2 |
| rows:drop:layer | 0 | 5 | 5 | 0 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 639 | 0 | 1 | 0 | 0 | 8 |
| rows:drop:oil | 0 | 9 | 9 | 7 | 0 | 0 | 0 | 14720 | 16 | 0 | 0 (0) | 639 | 0 | 1 | 0 | 0 | 14 |
| rows:drop:eighth | 0 | 2 | 2 | 0 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 384 | 0 | 1 | 0 | 0 | 2 |
| rows:rec:acid_water | 0 | 32 | 32 | 0 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 640 | 0 | 1 | 0 | 0 | 62 |
| rows:rec:water_oil | 0 | 37 | 37 | 0 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 640 | 0 | 1 | 0 | 0 | 59 |

**rows**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| rows:mix:3:5:half | 0 | 181 | 0 | 0 | 0 | SWAP 1, XSHARE 2898 | - | 19 | 0 | -1 | - | - | - | - | - | 5 |
| rows:mix:3:5:alt | 0 | 179 | 0 | 0 | 0 | SWAP 7, XSHARE 1064 | - | 9 | 0 | -1 | - | - | - | - | - | 5 |
| rows:mix:1:7:half | 423 | 1366 | 2 | 0 | 855 | MOVE_AB 139, MOVE_BA 143, SWAP 52, EXCHANGE 14, SHARE 5855, XSHARE 3428, CHANGE 279 | - | 24 | 0 | -1 | - | - | - | - | - | 5 |
| rows:mix:0:8:half | 708 | 1501 | 2 | 0 | 2007 | MOVE_AB 237, MOVE_BA 241, SWAP 92, EXCHANGE 28, SHARE 7972, XSHARE 2700, CHANGE 406 | - | 32 | 0 | -1 | - | - | - | - | - | 5 |
| rows:mix:3:5:floor | 0 | 181 | 0 | 0 | 0 | SWAP 1, XSHARE 2898 | - | 19 | 0 | -1 | - | - | - | - | - | 7 |
| rows:mix:3:5:surface | 0 | 181 | 0 | 0 | 0 | SWAP 1, XSHARE 2898 | - | 19 | 0 | -1 | - | - | - | - | - | 5 |
| rows:mix:3:5:oil | 0 | 175 | 0 | 0 | 0 | SWAP 1, XSHARE 7838 | - | 49 | 0 | -1 | - | - | - | - | - | 5 |
| rows:mix:3:5:iron | 0 | 178 | 0 | 0 | 0 | SWAP 1, XSHARE 11567 | - | 72 | 0 | -1 | - | - | - | - | - | 5 |
| rows:film:1:3 | 0 | 13 | 0 | 0 | 0 | MOVE_BA 1, SHARE 2898 | - | 19 | 0 | -1 | - | - | - | - | - | 4 |
| rows:film:0:3 | 0 | 13 | 0 | 0 | 0 | MOVE_BA 1, SHARE 479 | - | 7 | 0 | -1 | - | - | - | - | - | 4 |
| rows:film:0:1 | 0 | 5 | 0 | 0 | 0 | - | - | 2 | 0 | -1 | - | - | - | - | - | 4 |
| rows:film:0:4 | 0 | 17 | 0 | 0 | 0 | MOVE_BA 5, SHARE 860 | - | 10 | 0 | -1 | - | - | - | - | - | 4 |
| rows:film:0:4:oil | 0 | 17 | 0 | 0 | 0 | MOVE_BA 5, SHARE 2283 | - | 24 | 0 | -1 | - | - | - | - | - | 4 |
| rows:drop:floor | 0 | 20 | 0 | 0 | 8 | - | - | 2 | 0 | -1 | - | - | - | - | - | 7 |
| rows:drop:layer | 0 | 20 | 0 | 0 | 80 | - | - | 5 | 0 | -1 | - | - | - | - | - | 5 |
| rows:drop:oil | 29 | 75 | 0 | 0 | 1227 | MOVE_AB 4, MOVE_BA 16, SWAP 1, SHARE 1013, CHANGE 1 | - | 9 | 0 | -1 | - | - | - | - | - | 5 |
| rows:drop:eighth | 0 | 20 | 0 | 0 | 0 | - | - | 2 | 0 | -1 | - | - | - | - | - | 7 |
| rows:rec:acid_water | 0 | 396 | 0 | 0 | 382 | SWAP 19, XSHARE 4729, CHANGE 142 | - | 32 | 0 | -1 | - | - | - | - | - | 5 |
| rows:rec:water_oil | 0 | 413 | 0 | 0 | 840 | SWAP 26, XSHARE 4351, CHANGE 106 | - | 37 | 0 | -1 | - | - | - | - | - | 5 |

**rows**, K10's readings (the `ROWS TABLE` of `logs/record/rows.log`)

| scene | asleep from | above the interface row q | interface row | record |
| --- | --- | --- | --- | --- |
| rows:mix:3:5:half | 19 | 0 | 5 | - |
| rows:mix:3:5:alt | 9 | 0 | 5 | - |
| rows:mix:1:7:half | 24 | 0 | 5 | - |
| rows:mix:0:8:half | 32 | 0 | 5 | - |
| rows:mix:3:5:floor | 19 | 0 | 7 | - |
| rows:mix:3:5:surface | 19 | 0 | 5 | - |
| rows:mix:3:5:oil | 49 | 0 | 5 | - |
| rows:mix:3:5:iron | 72 | 0 | 5 | - |
| rows:film:1:3 | 19 | 0 | 5 | - |
| rows:film:0:3 | 7 | 0 | 5 | - |
| rows:film:0:1 | 2 | 0 | 5 | - |
| rows:film:0:4 | 10 | 0 | 5 | - |
| rows:film:0:4:oil | 24 | 0 | 5 | - |
| rows:drop:floor | 2 | 0 | 7 | - |
| rows:drop:layer | 5 | 0 | 5 | - |
| rows:drop:oil | 9 | 0 | 5 | - |
| rows:drop:eighth | 2 | 0 | 7 | - |
| rows:rec:acid_water | 32 | 0 | 5 | yes |
| rows:rec:water_oil | 37 | 0 | 5 | yes |

**width**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:16:Water | 0 | 27 | 27 | 0 | 0 | 0 | 0 | 28763 | 16 | 0 | 0 (0) | 176 | 0 | 1 | 0 | 0 | 7 |
| width:16:Oil | 0 | 63 | 63 | 0 | 0 | 0 | 0 | 436984 | 16 | 0 | 0 (0) | 176 | 0 | 1 | 0 | 0 | 19 |
| width:16:Acid | 0 | 48 | 48 | 0 | 0 | 0 | 0 | 29710 | 16 | 0 | 0 (0) | 176 | 0 | 1 | 0 | 0 | 17 |
| width:16:Mercury | 0 | 13 | 13 | 0 | 0 | 0 | 0 | 22573 | 16 | 0 | 0 (0) | 176 | 0 | 1 | 0 | 0 | 5 |
| width:33:Water | 0 | 128 | 128 | 0 | 0 | 0 | 0 | 475338 | 33 | 0 | 0 (0) | 363 | 0 | 1 | 0 | 0 | 79 |
| width:33:Oil | 0 | -1 | - | 0 | 0 | 0 | 0 | 467797 | 33 | 0 | 0 (0) | 363 | 1 | -1 | 0 | 0 | 307 |
| width:33:Acid | 0 | 153 | 153 | 0 | 0 | 0 | 0 | 439400 | 33 | 0 | 0 (0) | 363 | 0 | 1 | 0 | 0 | 97 |
| width:33:Mercury | 0 | 37 | 37 | 0 | 0 | 0 | 0 | 56563 | 33 | 0 | 0 (0) | 363 | 0 | 1 | 0 | 0 | 25 |
| width:64:Water | 0 | 363 | 363 | 0 | 0 | 0 | 0 | 462742 | 64 | 0 | 0 (0) | 704 | 0 | 1 | 0 | 0 | 509 |
| width:64:Oil | 0 | -1 | - | 0 | 0 | 0 | 0 | 497232 | 64 | 0 | 0 (0) | 704 | 0 | -1 | 0 | 0 | 1195 |
| width:64:Acid | 0 | 502 | 502 | 0 | 0 | 0 | 0 | 463966 | 64 | 0 | 0 (0) | 704 | 0 | 1 | 0 | 0 | 766 |
| width:64:Mercury | 0 | 123 | 123 | 0 | 0 | 0 | 0 | 457756 | 64 | 0 | 0 (0) | 704 | 0 | 1 | 0 | 0 | 184 |
| width:90:Water | 0 | 580 | 580 | 0 | 0 | 0 | 0 | 499607 | 90 | 0 | 0 (0) | 990 | 0 | 1 | 0 | 0 | 1192 |
| width:90:Oil | 0 | -1 | - | 0 | 0 | 0 | 0 | 614455 | 90 | 0 | 0 (0) | 990 | 0 | -1 | 0 | 0 | 1697 |
| width:90:Acid | 0 | -1 | - | 0 | 0 | 0 | 0 | 507628 | 90 | 0 | 0 (0) | 990 | 0 | -1 | 0 | 0 | 1658 |
| width:90:Mercury | 0 | 157 | 157 | 0 | 0 | 0 | 0 | 558241 | 90 | 0 | 0 (0) | 990 | 0 | 1 | 0 | 0 | 312 |
| width:half:16 | 0 | 28 | 28 | 0 | 0 | 0 | 0 | 28481 | 16 | 0 | 0 (0) | 192 | 0 | 1 | 0 | 0 | 12 |
| width:half:33 | 0 | 99 | 99 | 0 | 0 | 0 | 0 | 62009 | 33 | 0 | 0 (0) | 396 | 0 | 1 | 0 | 0 | 99 |
| width:half:64 | 0 | 318 | 318 | 0 | 0 | 0 | 0 | 123477 | 64 | 0 | 0 (0) | 768 | 0 | 1 | 0 | 0 | 581 |
| width:half:90 | 0 | 537 | 537 | 0 | 0 | 0 | 0 | 174983 | 90 | 0 | 0 (0) | 1080 | 0 | 1 | 0 | 0 | 1182 |
| width:vessel | 184 | 263 | 79 | 0 | 0 | 0 | 0 | 90395 | 92 | 0 | 0 (0) | 19538 | 0 | 1 | 0 | 0 | 7064 |

**width**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:16:Water | 0 | 45 | 0 | 0 | 0 | MOVE_AB 68, MOVE_BA 56, SHARE 4519 | - | 27 | 0 | -1 | - | - | - | - | - | -2 |
| width:16:Oil | 0 | 50 | 0 | 0 | 0 | MOVE_AB 61, MOVE_BA 86, SHARE 9989 | - | 63 | 0 | -1 | - | - | - | - | - | -2 |
| width:16:Acid | 0 | 58 | 0 | 0 | 0 | MOVE_AB 67, MOVE_BA 54, SHARE 7587 | - | 48 | 0 | -1 | - | - | - | - | - | -2 |
| width:16:Mercury | 0 | 49 | 0 | 0 | 0 | MOVE_AB 40, MOVE_BA 81, SHARE 1667 | - | 13 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Water | 0 | 53 | 0 | 0 | 0 | MOVE_AB 78, MOVE_BA 786, SHARE 24040 | - | 128 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Oil | 0 | 62 | 0 | 0 | 0 | MOVE_AB 92, MOVE_BA 2552, SHARE 73206 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Acid | 0 | 70 | 0 | 0 | 0 | MOVE_AB 83, MOVE_BA 89, SHARE 47102 | - | 153 | 0 | -1 | - | - | - | - | - | -2 |
| width:33:Mercury | 0 | 49 | 0 | 0 | 0 | MOVE_AB 68, MOVE_BA 67, SHARE 11286 | - | 37 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Water | 0 | 53 | 0 | 0 | 0 | MOVE_AB 77, MOVE_BA 696, SHARE 201134 | - | 363 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Oil | 0 | 53 | 0 | 0 | 0 | MOVE_AB 114, MOVE_BA 401, SHARE 439617 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Acid | 0 | 58 | 0 | 0 | 0 | MOVE_AB 104, MOVE_BA 117, SHARE 280268 | - | 502 | 0 | -1 | - | - | - | - | - | -2 |
| width:64:Mercury | 0 | 52 | 0 | 0 | 0 | MOVE_AB 87, MOVE_BA 345, SHARE 68362 | - | 123 | 0 | -1 | - | - | - | - | - | -2 |
| width:90:Water | 0 | 62 | 0 | 0 | 0 | MOVE_AB 76, MOVE_BA 495, SHARE 431434 | - | 580 | 0 | -1 | - | - | - | - | - | -2 |
| width:90:Oil | 0 | 70 | 0 | 0 | 0 | MOVE_AB 79, MOVE_BA 1090, SHARE 547139 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:90:Acid | 0 | 55 | 0 | 0 | 0 | MOVE_AB 119, MOVE_BA 388, SHARE 593994 | - | -1 | 0 | -1 | - | - | - | - | - | -2 |
| width:90:Mercury | 0 | 57 | 0 | 0 | 0 | MOVE_AB 97, MOVE_BA 1003, SHARE 91190 | - | 157 | 0 | -1 | - | - | - | - | - | -2 |
| width:half:16 | 0 | 50 | 0 | 0 | 0 | MOVE_AB 65, MOVE_BA 36, SHARE 4628 | - | 28 | 0 | -1 | - | - | - | - | - | -2 |
| width:half:33 | 0 | 62 | 0 | 0 | 0 | MOVE_AB 74, MOVE_BA 216, SHARE 33577 | - | 99 | 0 | -1 | - | - | - | - | - | -2 |
| width:half:64 | 0 | 62 | 0 | 0 | 0 | MOVE_AB 74, MOVE_BA 421, SHARE 195291 | - | 318 | 0 | -1 | - | - | - | - | - | -2 |
| width:half:90 | 0 | 57 | 0 | 0 | 0 | MOVE_AB 100, MOVE_BA 1163, SHARE 453300 | - | 537 | 0 | -1 | - | - | - | - | - | -2 |
| width:vessel | 0 | 244 | 0 | 0 | 0 | MOVE_AB 123996, MOVE_BA 85374, SHARE 1971487 | - | 263 | 0 | -1 | 134 | 17 (162) | 97, 3888, 19, 16 | [1080933, 380032, 0] | 0 | -2 |

**deep**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| deep:Water | 0 | -1 | - | 0 | 0 | 0 | 7 | 1378026 | 12 | 157809 | 0 (0) | 5695 | 2260 | -1 | 0 | 0 | 832 |
| deep:Mercury | 0 | -1 | - | 0 | 0 | 0 | 0 | 97623 | 16 | 0 | 0 (0) | 5871 | 0 | -1 | 0 | 0 | 578 |

**deep**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| deep:Water | 0 | 244 | 0 | 0 | 0 | MOVE_AB 16830, MOVE_BA 22140, SHARE 645659 | - | -1 | 0 | -1 | 50 | 54 (1) | 17, 207, 9, 0 | [1403383, 59577, 33] | 0 | -2 |
| deep:Mercury | 0 | 607 | 0 | 0 | 0 | MOVE_AB 13977, MOVE_BA 21839, SHARE 146186 | - | 57 | 0 | -1 | 32 | 51 (1) | 1, 160, 8, 0 | [2927554, 58788, 48] | 0 | -2 |

**odd**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| odd:pocket | 0 | 16 | 16 | 0 | 0 | 0 | 0 | 259451 | 12 | 0 | 0 (0) | 300 | 0 | 1 | 0 | 0 | 13 |
| odd:sealed | 0 | 5 | 5 | 0 | 5 | 0 | 0 | 16772 | 6 | 0 | 0 (0) | 204 | 0 | 1 | 0 | 0 | 3 |
| odd:three | 60 | 251 | 191 | 121 | 0 | 0 | 0 | 63462 | 33 | 97070 | 0 (0) | 568 | 0 | 1 | 0 | 0 | 1444 |
| odd:pile | 0 | 36 | 36 | 12 | 0 | 0 | 0 | 18716 | 12 | 0 | 0 (0) | 448 | 0 | 1 | 0 | 0 | 32 |

**odd**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| odd:pocket | 0 | 50 | 0 | 0 | 0 | MOVE_AB 120, MOVE_BA 121, SHARE 2327 | - | 16 | 0 | -1 | - | - | - | - | - | -2 |
| odd:sealed | 0 | 43 | 0 | 0 | 0 | MOVE_AB 15, SHARE 542 | - | 5 | 0 | -1 | - | - | - | - | - | -2 |
| odd:three | 5798 | 6950 | 4 | 0 | 42735 | MOVE_AB 3537, MOVE_BA 2709, SWAP 1186, EXCHANGE 127, SHARE 91873, XSHARE 28243, CHANGE 8964 | - | 251 | 0 | -1 | 66 | 12 (74) | 41, 6666, 20, 16 | [1048576, 104842, 0] | 0 | -1 |
| odd:pile | 2586 | 904 | 0 | 0 | 1945 | MOVE_AB 176, MOVE_BA 289, SWAP 247, EXCHANGE 82, SHARE 3720, XSHARE 5574, CHANGE 939 | - | 36 | 0 | -1 | - | - | - | - | - | 8 |

**flips**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| gen:2:6:8:2 | 15 | 42 | 27 | 34 | 0 | 0 | 0 | 18595 | 11 | 0 | 0 (0) | 226 | 0 | 1 | 0 | 0 | 24 |
| gen:2:6:11:2 | 15 | 38 | 23 | 32 | 0 | 0 | 0 | 16632 | 11 | 43691 | 0 (0) | 241 | 0 | 1 | 0 | 0 | 25 |
| gen:2:6:11:4 | 27 | 48 | 21 | 40 | 0 | 0 | 0 | 18779 | 11 | 106721 | 0 (0) | 231 | 0 | 1 | 0 | 0 | 33 |
| fill:7/16 | 10 | 29 | 19 | 0 | 0 | 0 | 0 | 5146 | 7 | 0 | 0 (0) | 100 | 0 | 1 | 0 | 0 | 4 |

**flips**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| gen:2:6:8:2 | 882 | 1614 | 1 | 0 | 760 | MOVE_AB 681, MOVE_BA 563, SWAP 148, EXCHANGE 17, SHARE 4531, XSHARE 1127, CHANGE 455 | - | 42 | 0 | -1 | 19 | 9 (25) | 27, 140, 17, 12 | [1048576, 38443, 0] | 0 | -1 |
| gen:2:6:11:2 | 706 | 808 | 0 | 0 | 841 | MOVE_AB 481, MOVE_BA 442, SWAP 148, EXCHANGE 25, SHARE 4660, XSHARE 1037, CHANGE 405 | - | 38 | 0 | -1 | 14 | 8 (29) | 24, 107, 20, 16 | [1048576, 23041, 0] | 0 | 7 |
| gen:2:6:11:4 | 976 | 1719 | 0 | 0 | 398 | MOVE_AB 858, MOVE_BA 466, SWAP 114, EXCHANGE 23, SHARE 5264, XSHARE 1177, CHANGE 519 | - | 48 | 0 | -1 | 27 | 15 (26) | 26, 139, 24, 16 | [1048576, 167092, 0] | 0 | -1 |
| fill:7/16 | 0 | 94 | 0 | 0 | 0 | MOVE_AB 9, MOVE_BA 41, SHARE 282 | - | 29 | 0 | -1 | 10 | 5 (7) | 7, 168, 21, 16 | [1032193, 196576, 0] | 0 | -2 |

**sliver**

| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sliver:8:1 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 16 |
| sliver:8:7 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 0 |
| sliver:8:50 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 0 |
| sliver:8:313 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 8 | 0 | 0 (0) | 17 | 0 | 1 | 0 | 0 | 0 |
| sliver:16:1 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 13 |
| sliver:16:7 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 4 |
| sliver:16:50 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 0 |
| sliver:16:313 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 16 | 0 | 0 (0) | 33 | 0 | 1 | 0 | 0 | 0 |
| sliver:33:1 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 4 |
| sliver:33:7 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 1 |
| sliver:33:50 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 0 |
| sliver:33:313 | 0 | 0 | 0 | -1 | 0 | 0 | 0 | 0 | 33 | 0 | 0 (0) | 67 | 0 | 1 | 0 | 0 | 0 |

**sliver**, the stage's counts and the size rule in motion

| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced | first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to | after it: fill most, top speed, over | live moved asleep | interface |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sliver:8:1 | 0 | 673 | 537 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:8:7 | 0 | 673 | 16 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:8:50 | 0 | 672 | 1 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:8:313 | 0 | 147 | 0 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:1 | 0 | 673 | 433 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:7 | 0 | 673 | 153 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:50 | 0 | 672 | 1 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:16:313 | 0 | 147 | 0 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:1 | 0 | 673 | 112 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:7 | 0 | 673 | 41 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:50 | 0 | 672 | 1 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |
| sliver:33:313 | 0 | 147 | 0 | 0 | 0 | - | - | -1 | 0 | -1 | - | - | - | - | - | - |

## The width boxes as the game runs a tick: finding 2 closed (2026-12-22)

This section is the record of the twenty width boxes measured with the tick's boundary, as amendment 2 of the design has them measured (`docs/superpowers/specs/2026-12-21-liquid-settling-amendment-2-design.md`, approved by the owner on 2026-12-21; cited by its calls C24 to C29 and its risks 39 to 43). Its logs are in `logs/record_width/`. The text above stands as written on 2026-12-20 and 2026-12-21; where this section changes what is true of the tree, the text above carries a note dated 2026-12-22.

**What changed in the probe, and why.** No law changed (C24): no file under `src/` changed, the last commit to touch it being `4aee27a`. What changed is how the probe runs the width boxes. The game gives every tick its boundary: `src/cells/cell_tick.gd` calls `LiquidBridge.apply` every tick (`src/cells/liquid_bridge.gd`), which calls the twin's `apply`, whose walk divides a particle above `SIZE_MAX_Q` (a quarter of a cell) and one above an eighth in a cell that holds fewer than four (the design's 6.11). Until this day the probe ran the width boxes as bare twins, twelve substeps a tick and no boundary (ruling R193), and the pump of finding 2 was found in that form. From this day:

- **C25.** The twenty boxes (`width:<w>:<liquid>` and `width:half:<w>`) are run as the game runs a tick: twelve substeps, then the tick's boundary, the twin's `apply` with no edit, no spawn request and the spigot as the state holds it (off), at the tick's index. `SettlingScenes.takes_boundary` is the one place that says which scenes take it, and it names these twenty and no other scene. `width:vessel` is a FORM_TICK scene and has had its boundary all along; the other bare scenes (`sink`, `rows`, `trap`, `odd:pocket`, `odd:sealed`, `odd:pile`) keep their form.
- **C26.** The boxes of 90 columns run to 1 600 ticks; the caps are 400 ticks at 16 and 33 columns, 800 at 64 and 1 600 at 90.
- **`--boundary` has three values.** Unset, each set runs in its own form: the width boxes with the boundary, the sink set bare. `--boundary=on` gives the sink set the boundary as well (as it did before, for the settling plan's Task 14). `--boundary=off` gives no bare twin one: the form of the record of 2026-12-20, and the way to see the pump again. Any other value is refused with one line and exit status 2. A row run with the boundary carries `"boundary": 1`, `live_falls` (the boundaries at which the live count fell) and `live_rises` (those at which it rose: the division at work).

**The command.** On the commit `c5837b3` (the probe's change and the two unit tests below), on Godot 4.8 (`v4.8.stable.official.6b1d9928d`, the first line of every log), by the controller:

```sh
SETTLING_JOBS=7 SETTLING_TIMEOUT=5400 timeout 6000 tests/perf/liquids/settling/run_arm.sh record_width \
  width@width:90:Oil width@width:90:Acid width@width:90:Water width@width:half:90 \
  width@width:64:Oil width@width:64:Acid width@width:64:Water width@width:half:64 \
  width@width:90:Mercury width@width:64:Mercury \
  width@width:33:Oil width@width:33:Acid width@width:33:Water width@width:half:33 width@width:33:Mercury \
  width@width:16:Oil width@width:16:Acid width@width:16:Water width@width:half:16 width@width:16:Mercury < /dev/null
```

No `-d`, no `--boundary` (each set in its own form), seven jobs at once. The queue ran on 2026-12-22 from 19:39:57 to 20:05:41, 25 minutes 44 s (`logs/record_width/queue.txt`, which gives each job's end and its seconds: the first seven began at 19:39:57, the last ended at 20:05:41): twenty jobs, each ended with status 0. The longest: `width:90:Oil` 1 544 s, `width:90:Acid` 847 s, `width:64:Oil` 683 s, `width:half:90` 681 s, `width:90:Water` 611 s. Every log ends with the probe's closing line, and no line of any log holds `SCRIPT ERROR`, `ERROR:` or `WARNING`.

**The twenty boxes** (`logs/record_width/rows.md`, held here to each log's `ROW` line). The first tick asleep bare is the record's of 2026-12-20 (`logs/record/`, the caps then 400 and 800 ticks); every other column is the run with the boundary. "Spread" is the surface spread (the design's 10.2: the pool's top less the lowest column's height); "rises" the boundaries at which the live count rose:

| box | first tick asleep, bare (the record) | first tick asleep, with the boundary | at rest from | ticks run | columns of the film's row reached | above `SIZE_MAX_Q` | largest particle q | spread q | live | rises | end hash |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `width:16:Water` | 27 | 28 | 28 | 48 | 16 of 16 | 0 | 189 144 | 27 852 | 198 | 9 | -8013898460915263061 |
| `width:16:Oil` | 63 | 67 | 67 | 87 | 16 of 16 | 0 | 131 072 | 29 642 | 199 | 12 | 1433972325552695852 |
| `width:16:Acid` | 48 | 37 | 37 | 57 | 16 of 16 | 0 | 167 361 | 28 835 | 197 | 11 | 1634234025734822452 |
| `width:16:Mercury` | 13 | 12 | 12 | 32 | 16 of 16 | 0 | 196 882 | 22 039 | 204 | 7 | 5884030973319275146 |
| `width:33:Water` | 128 | 93 | 93 | 113 | 33 of 33 | 0 | 131 072 | 61 154 | 427 | 33 | -7616112270956244848 |
| `width:33:Oil` | not asleep (-1) | 246 | 246 | 266 | 33 of 33 | 0 | 131 072 | 63 419 | 422 | 42 | -9026395124073475609 |
| `width:33:Acid` | 153 | 131 | 131 | 151 | 33 of 33 | 0 | 131 072 | 62 101 | 425 | 32 | -6158632304417642533 |
| `width:33:Mercury` | 37 | 36 | 36 | 56 | 33 of 33 | 0 | 245 760 | 55 403 | 430 | 18 | 8458812614074521977 |
| `width:64:Water` | 363 | 275 | 275 | 295 | 64 of 64 | 0 | 188 588 | 122 957 | 833 | 71 | -1830456433303579422 |
| `width:64:Oil` | not asleep (-1) | 750 | 750 | 770 | 64 of 64 | 0 | 131 072 | 126 009 | 833 | 95 | 5358066742070296533 |
| `width:64:Acid` | 502 | 393 | 393 | 413 | 64 of 64 | 0 | 167 361 | 124 457 | 832 | 80 | -6724299862092267873 |
| `width:64:Mercury` | 123 | 99 | 99 | 119 | 64 of 64 | 0 | 245 280 | 115 706 | 838 | 52 | 3103017235840894166 |
| `width:90:Water` | 580 | 473 | 473 | 493 | 90 of 90 | 0 | 185 476 | 174 638 | 1 172 | 110 | -3397698697545674002 |
| `width:90:Oil` | not asleep (-1) | 1 291 | 1 291 | 1 311 | 90 of 90 | 0 | 131 072 | 178 533 | 1 168 | 140 | -9071139663642443665 |
| `width:90:Acid` | not asleep (-1) | 678 | 678 | 698 | 90 of 90 | 0 | 131 072 | 176 337 | 1 172 | 127 | 3781014904013799065 |
| `width:90:Mercury` | 157 | 164 | 164 | 184 | 90 of 90 | 0 | 229 376 | 167 977 | 1 176 | 82 | -8011843455593276464 |
| `width:half:16` | 28 | 27 | 27 | 47 | 16 of 16 | 0 | 189 456 | 28 345 | 210 | 7 | -588196077775712694 |
| `width:half:33` | 99 | 94 | 94 | 114 | 33 of 33 | 0 | 190 117 | 60 969 | 447 | 25 | 1953382744932374623 |
| `width:half:64` | 318 | 279 | 279 | 299 | 64 of 64 | 0 | 188 668 | 122 695 | 881 | 63 | 7202551322668432010 |
| `width:half:90` | 537 | 479 | 479 | 499 | 90 of 90 | 0 | 224 119 | 174 593 | 1 240 | 97 | -3688299678659817361 |

- **What was measured.** Every box is at rest from its first tick asleep, held 20 ticks with the boundary still run every tick, and no box wakes after its first sleep (`wakes` 0). In each the fixed point holds (`fixed` 1) and the books are kept (`books` 0). Every column of the film's row is reached in all twenty, and no particle is above `SIZE_MAX_Q` at the end. Bare, twelve of the twenty ended with a column the film never reached and eighteen with particles above `SIZE_MAX_Q` (1 to 38; all but `width:16:Acid` and `width:half:16`), the four of finding 2 and of the cap among them. The walk's division acted at 7 to 140 boundaries a box, and no boundary lowered a live count (`live_falls` 0 in every row). The spread is 22 039 to 178 533 q, in each box under (w - 1) * 2 047 q, the share's dead band a column.
- **The rehearsal.** The rows equal the rehearsal's, made on a copy of the commit `34bcd7e` with the same change (`diagnosis/pump/rehearsal/rows.md`), line for line: every first sleep, every rest and every end hash. The pin of the unit tests below, `width:16:Oil` at tick 67 on 1433972325552695852, is this record's row.

**The gates** (`logs/record_width/gates.log`, the probe's `--gates` over the directory, "the gates over 21 rows"):

```
GATE H1 width: PASS (scenes with a failed identity or books moved: none)
GATE H2 width: PASS (passes closed by N5 in: none; script errors in the set's log: 0)
GATE H3 width: PASS (21 at rest, fixed point broken in: none)
GATE H4 width: PASS (21 at rest, over in: none)
GATE H5 width: PASS (21 at rest, a hole or a short cell in: none)
```

The 21 rows are the twenty boxes and `width:vessel`. The vessel's log is a copy of its log in the record of the laws as committed (`diagnosis/a7/task-A7-remedy-logs/record_a/width__width_vessel.log`, byte for byte), put beside the twenty so that the gates read the set whole; it was not run again (C28): it takes about two hours, it is a FORM_TICK scene that has had its boundary all along, and no law changed since that run. Its row: at rest from tick 263, the end hash -3378582214554122074. H3 to H5 count 21 at rest where the record of 2026-12-20 counts 17. The acceptance is that count, not the PASS alone: H3 to H5 judge only the rows at rest, so they would pass over a box that never slept.

**Finding 2 closed, with its cause.** The pump needs a lump above a quarter of a cell at a film's front, which only a bare twin keeps; the boundary's division, which the game runs every tick, removes it. Each part is measured (amendment 2, section 2; the records under `diagnosis/pump/`, whose `README.md` says what each file is):

- **The pump's front is a lump the boundary would have divided** (amendment 2, section 2, item 2). In the bare 33 box of oil the film's front at tick 400 is one particle of 404 742 q, 0.38 of a cell, in cell (30, 3), with nothing beyond it (`diagnosis/a7/task-A7-diag3-logs/dcells_33oil_400.log`). The bare 16 box of oil ends with a particle of 410 258 q (0.39 of a cell), two particles above `SIZE_MAX_Q` and the film over 15 of its 16 columns (`logs/record/width__width_16_Oil.log`). At its first tick asleep (tick 63, the same hash) its front cell, (15, 3), is a lone particle of 406 517 q (0.39 of a cell), and the particle of 410 258 q stands alone in (13, 3), two columns back; these two are the particles above `SIZE_MAX_Q`, and (16, 3) is dry (`diagnosis/pump/pincheck/front_check.log`).
- **The game runs the boundary every tick; the width boxes ran none** (item 3): above, "What changed in the probe".
- **With the boundary the settle stage's relief does not act in the two oil boxes** (item 5). On the copy of approach 2 instrumented to print a line for every relief it takes (amendment 2, section 3; with the boundary it ends both boxes on the hashes of the laws as committed, -9026395124073475609 and -9071139663642443665, as here), both oil boxes run to their sleep at ticks 246 and 1 291 and no relief line is printed (`diagnosis/pump/controller/logs_ctl/c_v1_t_w33_Oil_e3_b1_trace.log`, `c_v1_t_w90_Oil_e3_b1_trace.log`). The reliefs offered against a flowing face are counted on the committed laws' trace copy (V0's), which refuses nothing and prints a `WOULD-REFUSE` line for every candidate that V2a's clause would drop: one that lowers the compression term and whose net runs against a face word of at least the rest speed (`diagnosis/pump/spike-pump-report.md`, "V2a" and "The variants' check"). Bare, the 33 box of oil, run to tick 1 262 with its first sleep at 1 260, prints 104 227 such lines (`diagnosis/pump/spike-pump-logs/logs/trace3_v0_t_w33.log.gz`, compressed; `gzip -dc <file> | grep -c 'WOULD-REFUSE'`). With the boundary the same copy prints none, in the 33 box (run to tick 248, first sleep 246) or in the 90 box (run to tick 1 293, first sleep 1 291), each on this record's end hash (`diagnosis/pump/controller/logs_ctl/c_v0_t_w33_Oil_e3_b1_trace.log`, `c_v0_t_w90_Oil_e3_b1_trace.log`).
- **It is the boundary's division, and the division above a quarter of a cell is enough** (item 8). Two mutants of the walk's split, on copies of the rehearsal's copy, the real probe with the boundary. With no division at all (the walk's mend, merge and compaction still run) the 16 box of oil ends on the bare run's own hash, 1915649483234027728, with its particle of 410 258 q and 15 of 16 columns, and the 33 box is awake at its cap of 400 ticks with the film over 30 of 33 columns (`diagnosis/pump/rehearsal/mutant_b/`). With only the size rule's division (a particle above `SIZE_MAX_Q`; the clause that divides above an eighth in a cell under four switched off) the oil boxes of 16, 33 and 90 columns reach the wall and sleep at ticks 72, 269 and 1 510 (here 67, 246 and 1 291), each held 20 ticks, the largest particle 195 179, 197 659 and 205 247 q (`rehearsal/mutant_a/`). So what the bare boxes lack is the design's own size rule (6.11), which runs only at a boundary.

Why a divided front runs on to the wall is read from the laws and not traced (amendment 2, section 2's last paragraph); the tests below pin the outcome and not the reading.

**Two unit tests hold the cause** (C27; `tests/unit/test_liquid_settle_scenes.gd`), a pair on `width:16:Oil` run as the probe runs it, twelve substeps a tick, to its first tick asleep: `width_box_bare_keeps_lump_at_front` (no boundary: tick 63, the record's hash, 15 of 16 columns, the largest particle 410 258 q, 2 above `SIZE_MAX_Q`, 176 live) and `width_box_with_boundary_levels_to_wall` (with the boundary: tick 67, this record's hash, 16 of 16 columns, the largest 131 072 q, none above, 199 live). Each was seen to fail first on the other's form, and the second fails on every pin on a copy with the walk's division switched off (the task's report, `task-B1-report.md`, in the plan's workspace). The unit suite is 1 033 run, 1 033 passed.

**What the closure does not show** (amendment 2's risks, as it words them):

- **39, twenty-four boxes are not a proof.** With the boundary any particle above a quarter of a cell is divided whatever its cell holds, which alone levelled the three boxes it was tried on, and a lone particle above an eighth is divided as well; the films of one eighth a column end as a lone particle just under an eighth and sleep there. Not measured: a film's front at a ledge, on sediment, or meeting a second liquid. If a pump is seen in the game's form, approach 2's diff (`diagnosis/pump/spike-pump-logs/diff_v1.diff`) is the first candidate.
- **40, a division needs a free slot in the pool** (R108). The pool holds 16 slots for every cell of the grid, and no scene measured comes near it; in a pool that full a lump would stand as in the bare form.
- **41, the device's boundary now carries the film's rest.** The closure rests on the boundary's walk, so on the device the walk must divide as the twin's does. The device tasks' parity runs take a width box with its boundaries.
- **42, a wide film is long awake.** With the boundary the 90 box of oil is awake 1 291 ticks and the 64 box 750. Nothing visible moves in the tail (the design's risk 2); the cost is frame time while awake, the performance plan's.
- **43, the other bare scenes can still meet the pump.** A new scene run as a bare twin, with a film's front and a long share tail, may pump as the boxes did. The probe's header says so, and says which switch shows it.

**What was not run again.** The other 141 rows of the record were not run again: no file under `src/` changed since the run of the laws as committed (`diagnosis/a7/task-A7-remedy-logs/record_a/`). The bare logs of 2026-12-20 stay in `logs/record/` as the dated record of the bare form. The count of gate lines stays 109: the width set's five are read over this arm, and the other 104 stand as the record gives them.

## The risk probes (2026-12-22)

This section is the record of the settling plan's Task 15: the design's risks 2, 4, 7, 8 and 9 (`docs/superpowers/specs/2026-11-23-liquid-settling-design.md`, section 12) and amendment 1's risk 25 (`2026-12-14-liquid-settling-amendment-1-design.md`), probed on the tree as committed. What the record above already holds is read from its logs (`logs/record/`, `logs/record_width/`); what it does not hold was run on 2026-12-22, and its logs are in `logs/risks/`. No law changed: no file under `src/` changed, the last commit to touch it being `4aee27a`. The text above stands as written; where this section adds to it, the text above carries a note dated 2026-12-22.

### What changed in the probe

- **The set `pockets`** (`SettlingScenes`, risk 9 and amendment 1's risk 25): ruling R152's fixtures, homed from the liquids plan's workspace (the source review of its Task 22s: `f10_fixture_pocket.gd` and `g6_cold_pools_split.gd` for the pools laid cold, `g7_pocket_pressure.gd` for the pockets made at rest). An 8-wide box with a wall ring, 6 or 10 rows of the cell fixture's mercury from row 3, eight particles of an eighth a cell laid at the fixtures' places, and one or two pockets of steam at the fixtures' cells (the deep cell `(height - 3) * 8 + 3`, and the second `deep - 8 + 2`). `pockets:cold:<depth>:<pockets>:<laying>` (24 scenes, layings 0 to 5) lays the pockets as steam; `pockets:rest:<depth>:<pockets>:<laying>` (16, layings 0 to 3) runs the pool of mercury alone `POCKET_REST_SUBSTEPS` (240) substeps with the solver's skip off, as g7 did, then turns every particle in the pocket cells to steam (`make_pockets`). Each scene is a bare twin (FORM_TWIN) run 20 ticks, the fixtures' 240 substeps, with no boundary: the fixtures ran the solver alone, and the boundary would make the run something the old count did not measure. The probe counts the script errors of each run on a logger and stops the run at the first (as the fixtures did), and prints a table of the steam laid or made, the largest pressure word and face velocity after any substep, and the substep at which an error stopped the run. A record, not a gate: H1 to H5 read the set as they read any set, and the count of runs stopped is this section's.
- **`--trace=flips|push|fills`.** `flips` and `push` act on the scenes run a tick at a time (FORM_TICK), whose substeps the probe already runs one at a time. `flips` counts, after every substep, the cells whose type changed between `AIR` and `FLUID` (`SettlingMeasure.type_flips`), and among them those of the top row (a cell in grid row 0, or one whose cell above is `FLUID` in neither the field before nor the one after); each tick prints a `FLIPS` line, and the row gains `flips` ([all flips, flips in the top row, top-row flips after the stop, top-row cells that flipped, the last tick with one]) and `flips_most` ([x, y, flips] of the top-row cell that flipped most). `push` reads, before every substep, each live particle that is not gas and has no velocity, and after the substep, where the particle's cell is `FLUID`, the velocity the G2P stage's blend gives it from the faces it read (`SettlingMeasure.rest_push`: the four samples, the rest rule's field test, and the blend from 0); each tick prints a `PUSH` line (particles read, the largest push on each axis, those set moving), and the row gains `push` ([largest x, largest y, set moving, the last tick one was, odd, read]), `push_kept` (the largest push on each axis that stayed under the rest speed) and `push_late` (the largest after tick 10 and the count set moving then). "Odd" counts the particles whose velocity at the substep's end is not the blend's; the advection zeroes an axis at a wall (`stage_advect.gd`) and the settle stage zeroes one at a move (`settle_pair.gd`), and these were not traced further. `fills` prints at a bare twin's end each interior row's fill by column (`END FILL`). Any other value is refused with one line and exit status 2. With no `--trace` the run is the probe's as before.
- **`run_arm.sh`**: the set `pockets` is not in the default job list and is run by name (`run_arm.sh <arm> pockets`; ruling R283, after the task's review): the design makes its rerun a record and not a gate, and in a whole run's gates it would print a failed H2 by construction while B4 is open (risk 9 below). Its header says so.
- **The unit tests** (`tests/unit/test_settling_measure.gd`): `scenes_sets_are_whole` counts 40 scenes in `pockets`; `scenes_pockets_are_r152s_fixtures` holds the names, the forms (a bare twin, 20 ticks, no stop, no boundary), the pocket cells, the 240 substeps of the rest phase, three built boxes against the fixtures' laying (size, ring, live count, every particle's substance, kind, amount and energy, the particles of steam by cell, the places of particles 0, 8 and 48, the skip, the fixture's mercury; particles 8 and 48, the first of the second cell of row 3 and the first of row 4, hold the laying's order across cells and rows, so a box laid column by column or from the floor up fails) and `make_pockets` on a built pool; `measure_type_flips` and `measure_rest_push` hold the two measures on hand-made states. They were written first and seen to fail through `tests/godot_safe.sh` (1 036 run, 1 032 passed, these four failed, no script error), then pass (1 036 of 1 036). The other particles' places, and the rest of the laying, were read against the fixtures' code (`_gas_pool` against `f10_fixture_pocket.gd`, `g6_cold_pools_split.gd` and `g7_pocket_pressure.gd`) and are not held by a test. After the task's review, `measure_type_flips` gained cells that change to and from a wall and `measure_rest_push` a field that is not uniform; a mutant run of the three tests is in the plan's workspace (`task-15-report.md`, fix round 1).
- **No existing row moved.** One scene of each form was run on the commit before this task (`f241285`, a copy of its tree) and on this tree, side by side: `eruption` (FORM_ROW), `trap` (FORM_TWIN), `sliver:8:50` (FORM_STATE) and `fill:7/16` (FORM_TICK). The `ROW` lines are the same, byte for byte but the milliseconds (`logs/risks/check/before/`, `logs/risks/check/after/`). The traced runs below give the record's rows in every field but the trace's own and the milliseconds: the four `flips` scenes (`--trace=flips`) against `logs/record/flips.log`, the three bare `odd` scenes (`--trace=fills`) against `logs/record/odd.log`, and `deep:Mercury` run 60 ticks under `--trace=push` (`logs/risks/deep_check/`) against `logs/record/deep.log`.

### The commands

On Godot 4.8 (`v4.8.stable.official.6b1d9928d`, the first line of every log), no `-d`, stdin from `/dev/null`, from `logs/risks/run_risks.sh` (kept beside the logs; after the task's review its paths were made the repository's and its outputs' directory and lock an environment's, as its header says, the commands unchanged), each arm a `run_arm.sh` queue with its switches, eight probe processes at most at once:

```sh
SETTLING_JOBS=1 SETTLING_TIMEOUT=1800 run_arm.sh risks/flips --trace=flips flips
SETTLING_JOBS=3 SETTLING_TIMEOUT=1800 run_arm.sh risks/odd --trace=fills odd@odd:pocket odd@odd:sealed odd@odd:pile
SETTLING_JOBS=1 SETTLING_TIMEOUT=3600 run_arm.sh risks/pockets pockets
SETTLING_JOBS=2 SETTLING_TIMEOUT=10800 run_arm.sh risks/deep --ticks=400 --trace=push deep@deep:Water deep@deep:Mercury
SETTLING_JOBS=1 SETTLING_TIMEOUT=3600 run_arm.sh risks/deep_check --ticks=60 --trace=push deep@deep:Mercury
```

The arms began at 21:11:44 (`queue.txt` of each arm gives each job's end, seconds and switches): `odd` 3, 7 and 42 s, `flips` 73 s, `pockets` 485 s, `deep:Mercury` 522 s (and 503 s for the check), `deep:Water` 1 283 s (ended 21:33:08). Every job ended with status 0 and every log ends with the probe's closing line. No log of this task's runs but `pockets.log` holds a line with `SCRIPT ERROR`, `ERROR:` or `WARNING`; `pockets.log` holds the two errors that stopped two of its runs (risk 9 below). The old count's logs copied under `pockets/r152/` hold the old stop's lines: three `SCRIPT ERROR` lines in `f10_fixture_pocket.log` and three in `g6_cold_pools_split.log` (the stopped run's substep, which fired the assert more than once), none in `g7_pocket_pressure.log`. The side-by-side runs of the forms are `logs/risks/check_forms.sh`.

**The gates over these logs** (the probe's `--gates` over each arm's directory, kept as its `gates.log`): `flips` passes H1 to H5 (four at rest); over `odd` the three rows given read PASS and each gate reads "incomplete" for `odd:three`, which was not run again (its record row passes with the set's, `logs/record/gates.log`); `pockets` passes H1, H3, H4 and H5 with none at rest (the pools laid cold that sleep do so after tick 15 and cannot hold 20 ticks of rest in 20 ticks; the pockets made at rest run with the skip off) and fails H2 on its two script errors (`script errors in the set's log: 2`); over `deep` (the two rows run on) H1 to H5 pass with two at rest.

### Risk 2: the diffusion tail on a wide pool (set `width`, read from the record)

Not run again: the twenty boxes as the game runs a tick are the record of 2026-12-22 (`logs/record_width/`, the section above), the bare boxes the record of 2026-12-20 (`logs/record/`). "Flat within a particle from" is the row's `flat_from`: the first tick from which the surface spread stays at or under the largest particle of the top rows to the run's end (design 10.1); -1 when it is not so at the end. No field of the row gives the first tick a box became flat if it did not stay so.

| box | with the boundary: first asleep | at rest from | flat within a particle from | spread at the end q | the top rows' largest particle q | bare: first asleep | bare: flat from |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `width:16:Water` | 28 | 28 | 14 | 27 852 | 130 783 | 27 | 10 |
| `width:33:Water` | 93 | 93 | 65 | 61 154 | 129 386 | 128 | -1 |
| `width:64:Water` | 275 | 275 | 261 | 122 957 | 130 795 | 363 | -1 |
| `width:90:Water` | 473 | 473 | -1 | 174 638 | 131 049 | 580 | -1 |
| `width:16:Oil` | 67 | 67 | 35 | 29 642 | 130 180 | 63 | -1 |
| `width:33:Oil` | 246 | 246 | 173 | 63 419 | 130 609 | not asleep (400) | -1 |
| `width:64:Oil` | 750 | 750 | 727 | 126 009 | 131 034 | not asleep (800) | -1 |
| `width:90:Oil` | 1 291 | 1 291 | -1 | 178 533 | 131 016 | not asleep (800) | -1 |
| `width:16:Acid` | 37 | 37 | 19 | 28 835 | 130 817 | 48 | 31 |
| `width:33:Acid` | 131 | 131 | 92 | 62 101 | 130 783 | 153 | -1 |
| `width:64:Acid` | 393 | 393 | 378 | 124 457 | 130 025 | 502 | -1 |
| `width:90:Acid` | 678 | 678 | -1 | 176 337 | 130 728 | not asleep (800) | -1 |
| `width:16:Mercury` | 12 | 12 | 5 | 22 039 | 129 351 | 13 | 7 |
| `width:33:Mercury` | 36 | 36 | 26 | 55 403 | 125 160 | 37 | 20 |
| `width:64:Mercury` | 99 | 99 | 91 | 115 706 | 129 786 | 123 | -1 |
| `width:90:Mercury` | 164 | 164 | -1 | 167 977 | 129 967 | 157 | -1 |

**The square law beside them.** The design's forecast is 30 ticks for water at 33 columns, about 220 at 90 (the width squared). Measured with the boundary, water is asleep at 93 at 33 columns, three times the forecast's start, and at 473 at 90, a little over twice its end. The tail grows more slowly than the square: from 33 to 90 columns the square law multiplies by 7.4, and the ticks asleep grow 5.1 times for water, 5.2 for oil, 5.2 for acid and 4.6 for mercury (an exponent of 1.62, 1.65, 1.64 and 1.51 over that span, and 1.64, 1.71, 1.68 and 1.51 from 16 to 90 columns). Each liquid's 90 box sleeps at 0.61 (mercury) to 0.71 (oil) of the tick the square law gives from its own 33 box. The thicker liquid takes longer by more than its fraction: oil is asleep 2.6 to 2.7 times later than water at every width from 33 columns on. Bare, the boxes sleep later still where they sleep at all (water 128, 363 and 580 at 33, 64 and 90), and oil sleeps only at 16 columns (finding 2, closed by the section above).

**Flat within a particle.** With the boundary, every box of 16, 33 and 64 columns is flat within a particle before it sleeps (from tick 5 to tick 727; each is asleep 7 to 73 ticks after it is flat), and no box of 90 columns is flat within a particle at its end: the spread at rest is 167 977 to 178 533 q, about 1.3 times the top rows' largest particle (129 967 to 131 049 q), and under the dead band's bound a column, (90 - 1) * 2 047 = 182 183 q. The spread at rest grows with the width, 1 469 to 2 006 q a column over the sixteen boxes (22 039 to 29 642 q at 16 columns, 167 977 to 178 533 q at 90), the share's dead band laid end to end; at 90 columns it passes a particle. This is a reading, not a gate figure: risk 2 asks for the ticks to flat within a particle, and at 90 columns there are none; no gate reads `flat_from` in the `width` set (it is K6's reading, of the heaps).

**The four boxes at half a cell, apart** (amendment 1, C16: water laid at exactly half a cell a column, the threshold's own probe):

| box | with the boundary: first asleep | flat from | spread at the end q | bare: first asleep | bare: flat from |
| --- | --- | --- | --- | --- | --- |
| `width:half:16` | 27 | 14 | 28 345 | 28 | 11 |
| `width:half:33` | 94 | 65 | 60 969 | 99 | 42 |
| `width:half:64` | 279 | 264 | 122 695 | 318 | 203 |
| `width:half:90` | 479 | -1 | 174 593 | 537 | 306 |

With the boundary the boxes at half a cell sleep within one to six ticks of the water boxes laid at three eighths (27, 94, 279 and 479 against 28, 93, 275 and 473) and are flat from nearly the same ticks: the threshold does not lengthen the tail in this form. Bare, they and mercury's 33 box are the only boxes of 33 columns and more that end flat within a particle, the 90 box at half a cell from tick 306.

**The vessel and the playtest.** The sandbox's vessel poured to its widest row (`width:vessel`, a FORM_TICK scene with the boundary throughout; `logs/record_width/width__width_vessel.log`, a byte copy of the record's): the pour stops at tick 184; the last particle with any velocity is in tick 218 (its `T` lines: 1 moving at 218, none from 219); the pool is asleep and at rest from tick 263; at rest its spread is 90 395 q over its 92 columns, against the top rows' largest particle of 41 701 q, so it is not flat within a particle (`flat_from` -1), and from tick 219 to its sleep the spread falls from 157 680 to 90 395 q with no velocity anywhere (the shares). At `TICK_HZ` 10 (`src/cells/fixed_math.gd`) that is 3.4 s of visible motion after the pour, then 4.5 s of levelling with no velocity, then a pool that rests 0.086 of a cell off level end to end. **The playtest item** (the owner, in the sandbox's wide vessel, after Task 20): pour the vessel to its widest row and watch the surface after the pour stops. What to look for: whether the four and a half seconds of levelling read as a still surface or as a creep; whether a tilt or step of about a tenth of a cell across the vessel is visible at rest; and, pouring oil, whether its longer tail (the boxes: 2.6 to 2.7 times water's) reads as a liquid still settling. Nothing visible moves in the tail by the design's reading; the cost is the time awake, the performance plan's.

**Whether the width set shows its risk** (ruling R194). It does. Risk 2 is a tail that grows with the width: water laid at three eighths of a cell a column is first asleep at ticks 28, 93, 275 and 473 at 16, 33, 64 and 90 columns, and each of the other liquids grows the same way (oil 67 to 1 291, acid 37 to 678, mercury 12 to 164). The square law the design forecast it by is beside it and does not hold: from 30 ticks at 33 columns it gives about 220 at 90, and the set measures 93 and 473; from 33 to 90 columns the square multiplies by 7.4 and water's ticks by 5.1. The set also shows what the risk calls flat within a particle not being reached at the widest: at 90 columns the spread at rest is 167 977 to 178 533 q against the top rows' largest particle of 129 967 to 131 049 q, so no 90 box has a tick to flat within a particle. The boxes at half a cell show the same tail (27, 94, 279 and 479) and the vessel the game's form of it. No box is to be re-laid.

### Risk 4: the half-cell `FLUID` threshold, traced (set `flips`)

The four scenes of the set run under `--trace=flips` (`logs/risks/flips/flips.log`), every substep compared with the one before. The rows are the record's in every other field.

| scene | stop | first asleep (= at rest) | flips, every cell | flips in the top row | top-row flips after the stop | top-row cells that flipped | last tick with a top-row flip | the top-row cell that flipped most (x, y): flips |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `gen:2:6:8:2` | 15 | 42 | 269 | 221 | 121 | 18 | 34 | (8, 7): 26 |
| `gen:2:6:11:2` | 15 | 38 | 235 | 189 | 125 | 23 | 32 | (8, 7): 17 |
| `gen:2:6:11:4` | 27 | 48 | 435 | 313 | 138 | 23 | 40 | (10, 7): 41 |
| `fill:7/16` | 10 | 29 | 63 | 58 | 47 | 9 | 25 | (8, 9): 19 |

The threshold acts as the risk says: a top-row cell is `FLUID` and `AIR` by turns, up to 41 times in one scene, and most of the flips are in the top row (189 to 313 of 235 to 435). The flips go on after the stop, 47 to 138 in the top row, and end four to eight ticks before the first sleep (the last at 34, 32, 40 and 25 against sleeps at 42, 38, 48 and 29); after the first sleep no scene wakes (`wakes` 0), so no flip comes back. The scenes rest 27, 23, 21 and 19 ticks after their stops; the design's risk 4 cites AX's late rests in this class at 60, 78 and 91 ticks. The tick-by-tick counts are the `FLIPS` lines of the log.

### Risk 7: the deep pool's slack (set `deep`, run on to rest)

Both scenes (72 rows in a 16 by 80 cauldron filled from row 8, water and mercury) run with the cap raised to 400 ticks (`--ticks=400`; a run stops once at rest, held 20 ticks) under `--trace=push` (`logs/risks/deep/`). K1's slack clause asks the slack probe to be asleep within 60 ticks.

| scene | first asleep | at rest from | ticks run | flat from | moving at the end | wakes | fixed | books | end hash |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `deep:Water` | 127 | 127 | 148 | 121 | 0 | 0 | 1 | 0 | 4123209849725836632 |
| `deep:Mercury` | 57 | 57 | 78 | 41 | 0 | 0 | 1 | 0 | 1754759519412794680 |

`deep:Water` is asleep from tick 127 and at rest from it, as amendment 1's risk 34 found in scratch (asleep from 127); it ends with no particle moving, no gas (105 at tick 60 in the record), no cell over, no hole and no short cell, the spread 38 441 q under the top rows' largest particle (100 799 q), and beads of 145 787 q. `deep:Mercury` is asleep from tick 57, as in the record, and at rest from it. Both keep the fixed point and the books, and neither wakes. The trace does not move a row: `deep:Mercury` run 60 ticks under it gives the record's row (`logs/risks/deep_check/`).

The pushes on particles at rest (the `PUSH` lines and the rows' `push` fields):

| scene | particles at rest read | largest push x, y | set moving (last tick) | largest push after tick 10 x, y (set moving) | largest kept under the rest speed | odd |
| --- | --- | --- | --- | --- | --- | --- |
| `deep:Water` | 5 082 754 | 65 563, 25 842 | 41 120 (120) | 65 563, 25 842 (25 960) | 654, 654 | 744 |
| `deep:Mercury` | 2 839 127 | 70 837, 50 179 | 19 961 (41) | 3 467, 2 337 (6 130) | 654, 654 | 1 611 |

The spike's figure, (593, 886) on 32 rows of water, was the largest push on a slow particle while awake (spike 3). Here a particle at rest is pushed past the rest speed (655 q) while the column is settling: in mercury until tick 41, the largest push from tick 43 on is 13 q, from tick 51 none, and it sleeps at 57 with no particle set moving in the 15 ticks before. In water the largest pushes are at ticks 49 (65 563 q across) and 29 (25 842 q down), while the column still flows; after K1's 60 ticks, from tick 61, the largest is 3 326 q across and 4 771 q down, 4 779 particles at rest are set moving, the last at tick 120; from tick 121 the largest is 540 and 263 q, from tick 122 30 q at most, and the pool sleeps at 127. "The largest kept under the rest speed" is 654 on both axes by construction (a push of 655 or more sets the particle moving), and says only that pushes just under the rest speed occur. When the pool is asleep no substep runs, so no push is read at rest in the strict sense; the push of the last ticks before the sleep is the reading.

**K1's clause and the known.** `deep:Water` is not asleep within 60 ticks: known (amendment 1's risk 34, approved by the owner, which runs it on to its sleep at tick 127 in scratch; this report's "The rows that end never asleep", class (d)). `deep:Mercury` is asleep from tick 57, within 60, and at rest from 57 when the run goes on past 60 (the record's 60 ticks could not hold the 20 ticks of rest; class (d) as well). The clause is K1's for the `slack` set, which the record passes (`GATE K1 slack: PASS`); the `deep` set is read by H1 to H5 alone. No new figure: both scenes rest, and the one figure risk 7 asks that is not met, `deep:Water` asleep within 60 ticks, is the known one, taken in amendment 1's risk 34.

### Risk 8: a ceiling, a closed region, three liquids, sediment (set `odd`)

The record's rows (`logs/record/odd.log`; its gates in `logs/record/gates.log`: H1 to H5 pass over `odd`, four at rest). The three bare scenes were run again under `--trace=fills` for where their liquid stands at rest (`logs/risks/odd/`); their rows are the record's.

| scene | stop | at rest from | flat from | sorted from | fixed | books | over | holes | short | spread q | the top rows' largest particle q | fullest cell q | beads q | unsorted q | live |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `odd:pocket` | 0 | 16 | -1 | 0 | 1 | 0 | 0 | 0 | 0 | 259 451 | 257 233 | 1 058 868 | 0 | 0 | 300 |
| `odd:sealed` | 0 | 5 | 2 | 0 | 1 | 0 | 5 | 0 | 0 | 16 772 | 147 641 | 1 184 045 | 0 | 0 | 204 |
| `odd:three` | 60 | 251 | 136 | 121 | 1 | 0 | 0 | 0 | 0 | 63 462 | 222 582 | 1 048 576 | 97 070 | 0 | 568 |
| `odd:pile` | 0 | 36 | 5 | 12 | 1 | 0 | 0 | 0 | 0 | 18 716 | 336 556 | 1 049 556 | 0 | 0 | 448 |

**`odd:sealed`, the box over its room.** The design's verdict (risk 8): it must rest, evenly over, with H1 and H3; amendment 1's C14 words it as at rest, H1, H3, no cell under a cell, and in each row the fills within `(n - 1) * 2 047` = 10 235 q over its six cells. It rests from tick 5, H1 and H3 hold, and the rows' spreads are 7 985, 8 011, 958 and 0 q (`sealed_spreads`), so the verdict holds. Where the excess is (`END FILL`, x 1 to 6):

```
y 1 | 1182773 1181092 1179376 1178185 1176469 1174788
y 2 | 1184045 1182359 1180637 1179442 1177721 1176034
y 3 | 1049352 1049094 1049179 1049534 1048576 1048576
y 4 | 1048576 1048576 1048576 1048576 1048576 1048576
```

The box's 24 open cells hold 26 738 688 q, 1 572 864 q (a cell and a half) over their room of 25 165 824 q. The two top rows hold 1 570 009 q of it (781 227 q in y 1, 788 782 q in y 2), every cell of them 126 212 to 135 469 q over a cell; the two bottom rows stand at a cell to within 958 q (y 3 holds the other 2 855 q, in four cells, and y 4 holds a cell exactly in each), as amendment 1's 8.3 reads it: the excess rests in the rows of weight 0. Sixteen cells hold more than a cell, the twelve of the top rows and four of y 3. The row's `over`, 5, counts the cells whose fill is above a cell, their own largest particle and `OVER_Q` (256 q), so its five are among the twelve of the top rows (a cell of y 3 is at most 958 q over). The fullest cell less the least full is 135 469 q: over the eighth laid (131 072 q) and under the box's largest particle (147 814 q, `largest_q`). Evenly over, row by row; between the top rows and the bottom ones the box is not even, and C14's verdict does not ask it to be.

**`odd:pocket`, the pocket under a plate.** It rests from tick 16, H1 and H3 hold, no cell is over, and no hole or short cell. Where the liquid stands (`END FILL`, x 1 to 12; the plate is the wall of row 3 over x 1 to 6):

```
y 3 | wall wall wall wall wall wall 260922 259042 257233 255551 253657 252417
y 4 | 1058868 1057722 1055427 1053470 1051543 1049499 1048028 1047929 1047733 1047914 1047708 1048058
y 5 | 1049342 1049428 1049237 1049352 1048576 1048576 1048576 1048576 1048576 1048576 1048576 1048576
y 6 | 1048576 1048576 ... (a cell in every column)
```

The pocket under the plate is full: its row (y 4, x 1 to 6) holds a cell and up to 10 292 q more, the most under the plate's far end, falling toward the open side. The excess goes sideways and up: the open columns (x 7 to 12) stand a quarter of a cell into row 3, the plate's own row, from 252 417 to 260 922 q, so the open surface is higher than the plate's underside by the head that holds the pocket full. `flat_from` is -1 because the spread reads a capped column with the open ones: the plate columns' top is their full row 4, and the open columns' quarter-cell above it is the whole spread (259 451 q, 2 218 q over the largest particle of the top rows). Across the open columns alone the top row differs by 8 505 q, under a particle.

**`odd:three`, three liquids.** Water, oil and mercury poured in turn, a tick each, for 60 ticks (ruling R195: the design's "poured together" laid as alternate ticks from one nozzle). At rest from tick 251, 191 ticks after the stop, flat from 136, sorted from 121 (no column with a heavier liquid over a lighter one at the end, `unsorted` 0), no cell over, no hole, no short cell; the beads are 97 070 q (liquid on a ledge at or above the pool's top). The interface reads -1: no single row separates the mercury from the two lighter liquids (design 10.1's interface reading). Not traced further.

**`odd:pile`, sediment into a resting pool.** Eight cells of sand laid as sediment over the four middle columns of a pool of water four rows deep. At rest from tick 36, flat from 5, sorted from 12, no cell over, no hole, no short cell, and the interface at row 8, the floor's row: no cell above it holds a 64th of sand (design 10.1's reading). `END FILL`: the rows from y 5 down hold a cell to within 1 016 q, and the top row (y 4) 692 001 to 710 814 q, the 56 cells laid over 12 columns.

**Whether each scene shows its risk** (rulings R194 and R195). The design's risk 8 names five gaps and four probes. A ceiling: `odd:pocket` holds a pocket under a plate, full to 10 292 q over and fed by the open side's head; it shows it. An over-full closed region: `odd:sealed` holds 1 572 864 q, a cell and a half, over its room of 24 cells, nearly all of it in its two top rows (126 212 to 135 469 q a cell over a cell), with five cells over a cell and their own largest particle (`over` 5); it shows it. A third liquid: `odd:three` pours three, in turn and not together, and sorts them; it shows three liquids in one pool, not three arriving at one place at once. Sediment in bulk: `odd:pile` lets a sand pile into a resting pool and sorts it in 12 ticks; it shows it. A mask change under a resting pool is the fifth gap, and the design names no probe for it; no scene measures it.

### Risk 9 and amendment 1's risk 25: gas pockets and B4 (set `pockets`)

The 40 scenes (`logs/risks/pockets/pockets.log`, its `POCKETS TABLE`), beside the old count. The old count's logs are copied byte for byte into `logs/risks/pockets/r152/` (from the liquids plan's workspace: `f10_fixture_pocket.log`, `g6_cold_pools_split.log`, `g7_pocket_pressure.log`; Godot 4.6.2, the laws before the settle stage).

| pools | runs | stopped by an error, now | stopped, the old count | largest pressure word, now | the old | largest face a substep left, now (of a word) | the old (of a word) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| laid cold, 6 deep, 1 pocket | 6 | 0 | 0 | 6 272 393 | 13 594 569 | 48 853 653 (2 %) | 263 505 348 (12 %) |
| laid cold, 10 deep, 1 pocket | 6 | 0 | 1 (laying 4, substep 43) | 7 125 765 | 14 323 198 | 30 499 122 (1 %) | 597 558 576 (27 %) |
| laid cold, 6 deep, 2 pockets | 6 | 0 | 0 | 6 626 273 | 14 123 262 | 50 720 132 (2 %) | 243 721 735 (11 %) |
| laid cold, 10 deep, 2 pockets | 6 | 0 | 0 | 9 914 974 | 14 189 977 | 312 835 493 (14 %) | 211 480 291 (9 %) |
| made at rest, 6 deep, 1 pocket | 4 | 0 | 0 | 6 310 306 | 11 943 723 | 35 440 044 (1 %) | 172 391 876 (8 %) |
| made at rest, 6 deep, 2 pockets | 4 | 0 | 0 | 7 502 837 | 14 989 815 | 343 756 929 (16 %) | 195 485 160 (9 %) |
| made at rest, 10 deep, 1 pocket | 4 | 0 | 0 | 7 406 823 | 11 260 819 | 34 985 478 (1 %) | 248 735 067 (11 %) |
| made at rest, 10 deep, 2 pockets | 4 | **2** (laying 0 at substep 30, laying 1 at substep 5) | 0 | 8 769 707 | 12 367 356 | 782 528 961 (36 %) | 388 398 058 (18 %) |

The percent of a word is the face times 100 over 2^31 - 1, the quotient's integer part, in both columns (the fixtures' own rule, which printed the old column).

**The count.** Of the 24 pools laid cold none stops the twin now; the old count stopped 1 (R152: 10 deep, one pocket, laying 4, substep 43). Of the 16 pockets made at rest 2 stop it now, both 10 deep with two pockets (`pockets:rest:10:2:0` at substep 30 and `pockets:rest:10:2:1` at substep 5); the old count stopped none. Each stop is the assert of the old stop: `Assertion failed: LiqViscosity: the Laplacian does not fit a signed word` (`stage_viscosity.gd:168`). So 2 of 40 now against 1 of 40, in the other kind of pool. The probe runs without the debugger, so each stopped run is recorded and the set goes on; the two `SCRIPT ERROR` lines are in the log. The set is run by name and is not in `run_arm.sh`'s default list (ruling R283): the committed line `GATE H2 pockets: FAIL (passes closed by N5 in: none; script errors in the set's log: 2)` of `logs/risks/pockets/gates.log` is `--gates` counting every `SCRIPT ERROR` line of a set's log, here the two viscosity asserts that B4 is about, not an assert of section 7.3, which H2 names. It is this record's count read by a gate, not a lost gate, and a whole default run does not print it.

**The pressure.** At the making the pool of mercury at rest holds its largest pressure word at 265 421 to 265 428 (6 deep) and 442 059 to 442 070 (10 deep), against the old 265 432 and 442 075: the rest phase is the same pool under the new laws. After the pocket the largest pressure is lower than the old in every shape, 0.46 to 0.71 of it (6 272 393 to 9 914 974 against 11 260 819 to 14 989 815). The largest face is lower than the old in five of the eight shapes and higher in three, the two runs that stop among them. Several pools laid cold fall asleep within the 20 ticks (first sleep 16 to 20 in 14 of the 24); the pockets made at rest run with the solver's skip off, as g7 ran them, and never sleep.

**B4 stays open** (design 7.4): the probe that would settle it is this one, and it is a record. A pocket of steam under mercury can still drive a face past what the viscosity's Laplacian fits, now in 2 of the 16 pockets made at rest.

### What this section does not show

- `deep:Water`'s slack was read a substep at a time only where a particle had no velocity before a substep; a slow particle that keeps a small velocity (the spike's "slow particle") is not read.
- The type flips are counted in the four `flips` scenes only; the other sets were not traced.
- `odd:three` pours its three liquids in turn; three liquids arriving at once, and a mask change under a resting pool, are not measured.
- The pockets are the fixtures' eight-wide boxes of mercury and steam only, on the twin with no boundary.

## Amendment 3 (2026-12-26): the flat law

This part is the record of the settling probe under the flat law, amendment 3 of the design (`docs/superpowers/specs/2026-12-26-liquid-settling-amendment-3-design.md`, approved by the owner on 2026-12-26). From Task F6's commit `2e12d47`, with its review's round `3ef76bf`, the settle stage of the twin is the flat law: a plan and an apply a phase, the lone particle divided at the boundary (S26 to S33), the first law's pass loop and candidates gone. The device runs the first law until the plan's Tasks F8 and F9, so nothing here is a device figure.

Every figure below is read from a file in the tree, named where it is used: the logs under `logs/amendment3/` above all; for the first law, the report's earlier parts, `logs/record/` and `logs/amendment3/first_law_fullest/`; for the known limits, spike 7's logs; for the lone film and the unit pins, the unit tests that pin them. None is carried from memory or from a report outside the tree. The text above this part stands as written: it is the record of the first law.

### What was run

| folder | what | made by, when | how |
| --- | --- | --- | --- |
| `h9/` | gate H9's record: every set of the probe and the 96 by 72 runner's 18 scenes on the wired tree (66 logs) | the controller, Task F6's Step 8, 2026-12-26 18:38 to 21:27 | `run_arm.sh h9` on a frozen copy of the tree as F6 committed it, five processes, headless, no `-d`, the probe's defaults (`--past=100`, `--shift=0`); its `README.md` |
| `reference/` | H9's other side: the spike's `ROW` and `CRSR` lines (200 rows over nineteen sets, 18 runner scenes) | Task F5, corrected by ruling R425 | its `README.md` |
| `probe_check/` | the tree's probe and runner held to spike 7's run of the first law before the law changed | Task F5, 2026-12-26 | its `README.md` |
| `window/` | the windowed runner while the device runs the first law (not read in this part) | Task F6, 2026-12-26 | its `README.md` |
| `sliver_check/` | the sliver set under the spike's flat law, to its fixed points | the controller, 2026-12-26 | its `README.md` |
| `law_check/` | Task F4's call-by-call check of the tree's classes against the spike's code; `four/` four liquids in one bowl | Task F4 and its review, 2026-12-26 | `law_check/README.md`, `law_check/four/README.md`, `law_check/four/controller/README.md` |
| `first_law_fullest/` | the first law's fullest cell at a tick's end on `deep` and `pour2:wm`, read with the flat law's key | the controller, 2026-12-27 02:22 to 02:48 (ruling R435), on the tree at `f59402d` | its `README.md` |
| `pockets100/` | the 40 gas-pocket fixtures to 100 ticks: a record, not a gate | Task F7, 2026-12-26 23:50 to 2026-12-27 00:07 (1 013 s, one process) | `run_arm.sh pockets100 --ticks=100 pockets` |
| `shuffled/` | H6's four scenes with the second walk reversed and shuffled | Task F7, 2026-12-26 23:54 to 23:55 (60 s) | `run_arm.sh shuffled --shuffled order` |
| `four/` | `w:four` and `w:four:15` as record scenes of the runner (rulings R413, R415) | Task F7, 2026-12-26 23:54 to 2026-12-27 00:28 (1 704 s and 2 061 s, two processes) | `run_arm.sh four w:four w:four:15` |
| `s33/` | S33's divisions and its refusals by the flight test, over the probe's sets | Task F7, 2026-12-27 00:05 to 02:14 (47 jobs, two to five processes) | a scratch copy of the tree (below) |
| `readings/` | the tables of this part, each with the tool that printed it (`*.py.txt`) | Task F7, 2026-12-27 | its `README.md` |

Every run of Task F7 was headless, without `-d`, under `timeout`, with `< /dev/null`, through `run_arm.sh` with `SETTLING_DIR` at `logs/amendment3`; no log holds a script error line but the one assertion of the pockets that B4 is about (below); no job was cut.

### H9: the law built is the law measured

`h9/compare.txt`: **`GATE H9: PASS (214 scenes, 0 differ, 0 missing)`**: 214 lines `EQUAL`, each scene of the reference ending under the tree's law on the reference's `stop`, `rest`, `first_sleep`, `ticks_run`, `hash` and `twin_hash`, where the reference has them. The whole-row comparison (`h9/rows_whole.txt`, ruling R416) compared every key both rows carry, the time aside, over 200 rows: no key differs in 188; in the twelve sliver rows the stage-alone walks' counts are printed under the two laws' names (`exchanges_made` 1 126 for the spike's `taken[7]` 1 126), and every other key is equal. The vessel, `w:bowl:96:72`, ends on the reference's line (`h9/run96__w_bowl_96_72.log`: `stop 184 | first_sleep 278 | ticks_run 324 | hash 1195740678890627274`), and the width set's twenty-first scene, `width:vessel`, on the same hash (`h9/width__width_vessel.log`: rest 278, 379 ticks).

### The gates, set by set

`h9/gates.txt`, the gates read back over the record's 201 rows: **114 gate lines, 114 PASS**. Where a line reads a sleep clause it reads it by C31 (8.1: still by the clause's tick, the picture and the velocity, each read to the run's end), and prints each scene's three times after its stop: the tick of the last drawn change, the first tick from which no particle has a velocity, and the first sleep.

| set | gate lines (all PASS) | at rest by the run's end (H3) | C31's three times, after the stop: still, no velocity, asleep |
| --- | --- | --- | --- |
| deep | H1 to H5 | 0 of 2 (a run of 60 ticks) | |
| eruption | H1 to H5, H7 (2 rows, a particle at the cap in none) | 0 of 2 (H7's form) | |
| family | H1 to H5, K1, K2 (the largest spread 10 656 q), K4 (sorted 58 of 58) | 58 of 58 | K1, within 50 ticks: 58 of 58; the gate names no scene. Over the 58 (`readings/c31_times.txt`): still median +7.5, latest +17; no velocity median +12, latest +20; asleep median +16, latest +26, each latest `gen:1:11:13:2` |
| flips | H1 to H5 | 4 of 4 | |
| game | H1 to H5, H8 (4 of 4 scenes, no clause unmet) | 3 of 6 (the judges' ticks) | |
| heap | H1 to H5, K2 (the largest spread 19 279 q), K6 | 4 of 4 | K6, within 50 ticks: `heap:Mercury` +3, +0, +5; `heap:Water` +7, +0, +12; `heap:Acid` +10, +0, +17; `heap:Oil` +20, +0, +32; the ticks to asleep [5, 12, 17, 32] and to flat within a particle [2, 4, 5, 10], mercury to oil |
| motion | H1 to H5, K7 (the bubble credited at tick 7, the first landing speed 85 248) | 2 of 2 | |
| odd | H1 to H5 | 4 of 4 | |
| order | H1 to H5, H6 (4 scenes, the hashes differ in none) | 3 of 4 (`order:fill:11/16` runs 40 ticks) | |
| outside | H1 to H5, K1, K4 (sorted 8 of 8) | 8 of 8 | K1, within 50 ticks: 8 of 8; the gate names no scene. Over the eight: still median +4.5, latest +12 (`lay:6:m`); no velocity median +4, latest +19 (`a1w`); asleep median +15, latest +20 (`a1w`) |
| pockets | H1 to H5 | 0 of 40 (20 ticks) | |
| pours | H1 to H5, K1, K2 (the largest spread 60 953 q), K5 | 2 of 2 | K1, within 50 ticks: `pour:Mercury` +22, +28, +29; `pour:Water` +15, +19, +54, **met by C31** (its sleep alone is 4 ticks past the clause) |
| pours2 | H1 to H5, K8 | 2 of 2 | K8, within 100 ticks: `pour2:mw` +22, +19, +26 (sorted +16, last velocity +18); `pour2:wm` +12, +18, +56 (sorted +15, last velocity +17); unsorted 0 q in both |
| rows | H1 to H5, K10 | 19 of 19 | K10, still by 100 with nothing above: the seventeen with a verdict and the two records all still by +20 at the latest (`rows:mix:0:8:half` +20, +19, +35); the latest sleep `rows:mix:3:5:iron` +72, with still +0 and no velocity +0 |
| sink | H1 to H5, K9 (every derived count met; `sink:water_in_mercury` 267 of 266) | 0 of 9 (each run ends six ticks after the tracer arrives) | |
| slack | H1 to H5, K1 | 1 of 1 | K1, within 60 ticks: `slack` +0, +14, +15 |
| sliver | H1 to H5 | 4 of 12 (the set's 600 substeps; below) | |
| trap | H1 to H5 | 1 of 1 | |
| width | H1 to H5 | 21 of 21 | |
| family+outside | K3 (under a sixteenth 66 of 66, within a 64th 36) | | |

One clause is met by C31 and not by its old letter: K1 on `pour:Water`, asleep 54 ticks after its stop for the clause's 50, its picture still from +15 and no velocity from +19. It is the case section 8.1 of the amendment was written for (the spike's first sample: +15, +19, +54).

### At rest by the run's end: records (C31, risk 49)

The counts at rest are records, not floors (8.1). They are the H3 column above, and `readings/rest_rows.txt` lists every row that is not at rest by its run's end with its times. **No scene ends its run still and not asleep in any set whose gate reads it**: every C31 line reads "still and not asleep: none; not still at the end: none" (K1 of the family, the outside, the pours and the slack probe; K6, K8, K10). The rows not at rest are all of sets whose runs are not made to reach a held rest:

- `deep` (60 ticks): `deep:Mercury` still from tick 45 with no velocity from 32, not asleep; `deep:Water` moving at its end (still from 59, velocity to the end). The column run on to rest is the amendment's limit 45 (below).
- `game` (the judges' ticks): `game:calm`, `game:fill`, `game:level` asleep (first sleep 2, 69, 13) and not held at rest 20 ticks before their runs end.
- `order:fill:11/16` (40 ticks): asleep from 26.
- `pockets` (20 ticks): 15 of 40 with a first sleep, none held; the set to 100 ticks is below. Nine of the 40 end their run still and not asleep (`ends_still True` in `readings/rest_rows.txt`): `pockets:cold:10:1:0`, `pockets:cold:10:1:1`, `pockets:cold:10:1:2`, `pockets:cold:10:1:4`, `pockets:cold:10:1:5`, `pockets:cold:10:2:2`, `pockets:cold:6:1:2` (each with a first sleep), `pockets:rest:10:1:0` and `pockets:rest:6:1:2` (with none).
- `sink` (six ticks after the arrival): eight with a first sleep (all but `sink:oil_in_water`), none held 20 ticks; eight end their run still and not asleep (`ends_still True`): `sink:cell_of_mercury_in_water`, `sink:grain_in_water`, `sink:mercury_in_acid`, `sink:mercury_in_oil`, `sink:mercury_in_water`, `sink:oil_in_water`, `sink:sand_in_water`, `sink:water_in_mercury` (all but `sink:1`); `sink:oil_in_water` runs the set's 200 ticks (K9: first move 61, risen 39 rows, whole), its `still_from` and `motion0_from` reading 0.
- `sliver`: the eight rows that reach no fixed point within the set's cap (below); `eruption`: H7's two rows, which carry no rest.

In all, 22 rows end their run still and not asleep, each marked `ends_still True` in `readings/rest_rows.txt`: `deep:Mercury`, `game:calm`, `game:fill`, `game:level`, `order:fill:11/16`, the nine pockets and the eight sink scenes named above; none is of a set whose gate reads C31.

The amendment's risk 49 names three hand-laid fixtures of three liquids (`f:three_uneven`, `f:three_keys`, `f:three`) right on screen and never asleep. They are spike 7's fixtures (`spk_fixtures2.gd`) and none is a scene of the probe's sets, so this record has no row of them.

### K5's pit and H4's fullest cell

- **K5, the pit under `FRAC_ONE + SHARE_MIN_Q` = 1 049 600 q (C32)** (`h9/gates.txt`): `pour:Water` 1 049 494 q (918 q over a cell), `pour:Mercury` 1 048 576 q (a cell exactly).
- **H4 at every tick's end in the pours, under `FRAC_ONE + SIZE_MAX_Q + 256` = 1 310 976 q (C33)**: the fullest cell at a tick's end `pour:Mercury` 1 053 495 q at tick 74, `pour:Water` 1 081 131 q at tick 75 (3.1 % over a cell, during the settling after the stop at 60).
- **The same reading in the other sets, a record** (`readings/fullest.txt`, the rows' `fill_most_tick`; H4 reads those sets at rest only): over the 95 rows that carry it, three are above C33's bound at some tick's end: `deep:Mercury` 3 315 788 q at tick 2 and `deep:Water` 1 526 531 q at tick 2 (the laid column let go, two ticks in), and `pour2:wm` 1 580 945 q at tick 128 (water pouring onto mercury; the pour stops at 151). The next are `gen:2:11:11:4` 1 288 543 q at tick 48 and `gen:2:3:11:4` 1 285 071 q at tick 20 (the family), and `width:vessel` 1 268 208 q at tick 82 of its pour. The key is new with C33 (Task F5) and the reference's rows do not carry it, so these are not held to the spike's figures. Beside the first law (`first_law_fullest/`, ruling R435: the controller's run of `deep` and `pour2:wm` on the tree at `f59402d`, the last commit under the first law, whose probe prints the same key; the figures of both laws by tick in `first_law_fullest/fullest_by_tick.txt`):
  - **The deep columns' cells are of both laws.** Each scene lays 72 rows full with the pressure from 0, and the column falls into itself in its first ticks. Under the flat law cells are over a cell at ticks 1 to 7 and 11 in `deep:Mercury` (54 cells at most, at tick 3) and at ticks 1 to 6 in `deep:Water` (29 at most, at tick 2). Under the first law the fullest cell is `deep:Mercury` 2 927 554 q at tick 2 and `deep:Water` 1 533 288 q at tick 1, and cells are over a cell at 18 ticks to tick 25 and at 25 ticks to tick 57. The report's earlier part "Run of record: amendment 1's laws as built (2026-12-20)" holds the first law's columns already: the fullest cell at the end of the tick of the largest mend `deep:Mercury` 2 927 554 q with 48 cells over a cell, `deep:Water` 1 403 383 q with 33 (both read at the end of the tick after the largest mend's boundary, which that part calls tick 1 and the course lines count as tick 2: the mercury's is the same cell and amount as the `fill_most_tick` above), and the ticks with a cell over a cell `deep:Water` 25, `deep:Mercury` 18, `width:vessel` 17, `pour2:mw` 5, `pour2:wm` 3. `logs/record/` holds the first law's per-tick lines (`T`, with `fill_most`) for `pours`, `pours2`, `game`, `odd` and `width:vessel`.
  - **The two-liquid pour's cell is the flat law's.** In `pour2:wm` (water poured onto mercury; the pour stops at 151) one cell is over a cell at 9 ticks of the run (111, 118, 128, 138, 139, 151 with two cells, 153, 156, 159). The fullest cell is above C33's bound at three ticks while the pour runs: 1 335 858 q at tick 111 (27.4 % over a cell), 1 580 945 q at tick 128 (50.8 %) and 1 409 944 q at tick 151 (34.5 %); it is more than 10 % over at 27 ticks. Under the first law the same scene's fullest cell is 1 209 894 q at tick 134 (15.4 %), never above the bound, more than 10 % over at 6 ticks, with a cell over a cell at 3 ticks (134, 148, 154). It is named among the known limits (51, below).
  - What stays unknown: which cell it is, and whether anything of it is drawn (a cell over a cell is drawn as a full cell; the books are exact in both runs, `first_law_fullest/README.md`).

### Sizes and the pool's slots under S33 (risk 57)

The sizes of the design's 10.2 (the live count, the least and largest live amount, the counts under `SIZE_MIN_Q` and above `SIZE_MAX_Q`) at the runs' ends, by set, with the most live particles at any tick's end of a scene and the pool's free slots then (the capacity is `w * h * POOL_SLOTS_PER_CELL`, 16 a cell; `readings/sizes.txt`, from the rows' end measure and the course lines):

| set | scenes | live at the end | least q | largest q | under SIZE_MIN_Q | above SIZE_MAX_Q | most live at a tick's end (scene, tick) | capacity, free slots then | least free slots of any scene (scene, of) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| deep | 2 | 10 186 | 14 | 262 144 | 63 | 0 | 6 168 (`deep:Water`, 0) | 20 480, 14 312 | 14 312 (`deep:Water`, 20 480) |
| eruption | 2 | 0 | | | 0 | 0 | no course | | |
| family | 58 | 10 264 | 1 393 | 262 144 | 368 | 0 | 373 (`gen:2:11:11:4`, 47) | 3 072, 2 699 | 2 699 (`gen:2:11:11:4`, 3 072) |
| game | 6 | 1 396 | 2 044 | 262 144 | 11 | 0 | 497 (`game:poured`, 38) | 110 592, 110 095 | 110 095 (`game:poured`, 110 592) |
| heap | 4 | 844 | 73 853 | 192 512 | 0 | 0 | 216 (`heap:Mercury`, 0) | 3 072, 2 856 | 2 856 (`heap:Mercury`, 3 072) |
| motion | 2 | 139 | 9 268 | 159 824 | 2 | 0 | 114 (`motion:wash`, 10) | 3 072, 2 958 | 2 958 (`motion:wash`, 3 072) |
| odd | 4 | 1 481 | 3 498 | 605 197 | 34 | 25 | 752 (`odd:three`, 60) | 110 592, 109 840 | 564 (`odd:sealed`, 768) |
| order | 4 | 605 | 6 018 | 262 144 | 15 | 0 | 254 (`order:gen:2:6:13:2`, 15) | 3 072, 2 818 | 2 818 (the same, 3 072) |
| outside | 8 | 657 | 11 597 | 262 144 | 3 | 0 | 180 (`a1w`, 13) | 3 072, 2 892 | 2 892 (`a1w`, 3 072) |
| pockets | 40 | 15 026 | 88 | 664 745 | 336 | 250 | 480 (`pockets:cold:10:1:0`, 0) | 1 792, 1 312 | 992 (`pockets:cold:6:1:0`, 1 280) |
| pours | 2 | 1 260 | 17 630 | 261 113 | 0 | 0 | 757 (`pour:Water`, 60) | 110 592, 109 835 | 109 835 (`pour:Water`, 110 592) |
| pours2 | 2 | 2 221 | 1 183 | 262 098 | 18 | 0 | 1 344 (`pour2:mw`, 174) | 110 592, 109 248 | 109 248 (`pour2:mw`, 110 592) |
| rows | 19 | 9 341 | 2 163 | 648 793 | 124 | 33 | 640 (`rows:mix:3:5:half`, 0) | 2 592, 1 952 | 1 952 (the same, 2 592) |
| sink | 9 | 13 777 | 16 573 | 230 419 | 0 | 0 | 1 681 (`sink:grain_in_water`, 0) | 110 592, 108 911 | 1 200 (`sink:1`, 1 536) |
| slack | 1 | 2 627 | 18 869 | 212 395 | 0 | 0 | 2 648 (`slack`, 0) | 10 240, 7 592 | 7 592 |
| sliver | 12 | 468 | 1 | 565 262 | 12 | 456 | no course | | |
| trap | 1 | 8 | 262 144 | 1 048 576 | 0 | 7 | 8 (`trap`, 0) | 432, 424 | 424 |
| width | 21 | 29 772 | 2 172 | 262 144 | 13 | 0 | 18 341 (`width:vessel`, 170) | 110 592, 92 251 | 1 525 (`width:half:16`, 1 728) |
| the runner's 18 scenes | 18 | 32 457 | | | | | 18 329 (`w:bowl:96:72`, 169) | 110 592, 92 263 | 2 440 (`b:rise:Acid`, 3 360) |

**Beside the spike's**: the same tool over H9's reference rows and the course lines of the spike's own logs (`spike-7/logs/controller/part4/ctl10/LZ`, `ctl15/WLZ`, `ctl14/VLZ0`; the second table of `readings/sizes.txt`, its command in its header) prints every set's line the same, figure for figure, but the width set's, which in the reference holds twenty boxes and not `width:vessel` (11 887 live at the end, the least 16 766 q, none under `SIZE_MIN_Q`; the most 1 136 in `width:half:90` at tick 64, of 8 832 with 7 696 free; the least free 1 525 in `width:half:16`, of 1 728, as in the tree's); the runner's line is the same (18 329 live at most, `w:bowl:96:72` at tick 169). That is H9's whole-row result read for the sizes: no size differs. **No scene came near its pool's end**: the fewest free slots at any tick's end are 564 of 768 (`odd:sealed`), and in the vessel 92 251 of 110 592 at the pour's height. The rows above `SIZE_MAX_Q` at the end are those of sets that lay their particles: the pockets' steam (250), `odd:pile`'s sand pile (25; the odd set's other three scenes have none, `h9/odd.log`), the rows (33), the slivers (456), the trap's gas (7). Under the first law (`readings/sizes_first_law.txt`, from `logs/record/`, which ran no pockets) the same scenes hold them but not the same counts: `odd:pile` 9, the rows set 24 in the same seven scenes (`logs/record/rows.log`, `h9/rows.log`), the slivers 456, the trap 7; and the width set 345 in 18 of its boxes (`logs/record/width__*.log`), where the flat law has none.

### S33's divisions and its refusals by the flight test (risk 56)

S33 divides a lone particle at the boundary (`LiqMergeSplit.run`) and refuses it while it is in flight (`LiqSettlePair.in_flight`, asked last); the tally counts both (`lone_splits`, `lone_flight`), summed over a run. The tree's probe does not print the two in its rows, so they were read in a scratch copy of the tree whose probe prints them, its diff kept (`s33/scratch_copy.diff.txt`; `s33/README.md`). Its 200 rows equal H9's record on every key (`s33/rows_whole.txt`: no key differs; `width:vessel` not run, 9 446 s in H9's run; the runner prints no row counts). By set (`s33/counts.txt`):

| set | rows with the counts | S33's divisions (rows with one) | refused by the flight test alone (rows with one) | the most in one scene |
| --- | --- | --- | --- | --- |
| deep | 2 | 226 (2) | 6 (2) | `deep:Water` 116 and 3 |
| family | 58 | 6 340 (57) | 1 324 (57) | divisions 347 in `gen:2:11:8:4`; refusals 235 in `a3:1` |
| flips | 4 | 345 (4) | 53 (4) | 131 in `gen:2:6:11:4`; 25 in `fill:7/16` |
| game | 6 | 605 (3) | 3 232 (3) | 468 in `game:poured`; 1 382 in `game:fill` |
| motion | 2 | 18 (2) | 2 (1) | `motion:wash` 11 and 2 |
| odd | 4 | 1 165 (1) | 4 013 (1) | `odd:three` alone |
| order | 4 | 291 (4) | 84 (4) | 114 in `order:gen:2:6:13:2`; 35 in `order:fill:11/16` |
| outside | 8 | 7 (2) | 11 (1) | `a1w` 6 and 11 |
| pours | 2 | 449 (2) | 7 831 (2) | 225 in `pour:Water`; 3 922 in `pour:Mercury` |
| pours2 | 2 | 2 428 (2) | 16 657 (2) | 1 489 in `pour2:wm`; 8 891 in `pour2:mw` |
| width | 20 | 963 (18) | 0 | 155 in `width:90:Oil` |
| heap, pockets (20 ticks), rows, sink, slack, trap | 74 | 0 | 0 | |
| eruption, sliver | 0 of 14 | | | no tally counts in their forms |
| all | 186 | 12 837 (97) | 33 213 (77) | |

The flight test refuses most in the pours (`pours`, `pours2`), where a stream falls through the air, then in `odd:three` and `game:fill`, and never in the width set; a refused particle is asked again at every boundary while it falls, so a refusal is a particle-boundary, not a particle. Under risk 56 the test's cost is that a lone particle over a full cell at a run's first apply reads as in flight and waits one boundary (the lone film below); these counts do not single that case out.

### The gas pockets to 100 ticks (risk 46; a record)

`pockets100/pockets.log`, the 40 fixtures of ruling R152 run 100 ticks on the tree (no job cut; one script error line, the viscosity's assertion that B4 is about). The totals by spike 7's own measures (`spike-7/tools/verdict.py`), printed by `pockets100/pockets_totals.py.txt`, which prints the controller's table of the spike (`spike-7/logs/controller/part4/ctl12/pockets100_totals.md`) again figure for figure from the spike's logs (`pockets100/totals.txt`):

| run | fixtures | stopped by the assertion (cut there) | bubbles left at the end (holes); fixtures with one | stranded drawn cells; fixtures with one | never drawn-quiet in the run | never without motion | median drawn-still from; motion 0 from | drawn changes after tick 50 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **the tree** (`pockets100/`) | 40 | **1** (`pockets:cold:6:2:2`, substep 268) | **23**; 17 | 22; 17 | **2** (`pockets:rest:6:1:0`, `pockets:rest:6:2:3`) | 2 (the same) | 14; 18 | 989 |
| spike 7, LZ (`ctl12/PLZ`) | 40 | 1 (`pockets:cold:6:2:2`, substep 268) | 23; 17 | 22; 17 | 2 (the same two) | 2 | 14; 18 | 989 |
| spike 7, the first law (`ctl12/PR0`) | 40 | 2 (`pockets:rest:10:2:0` at substep 30, `pockets:rest:10:2:1` at 5) | 19; 15 | 19; 15 | 0 | 0 | 13.0; 18.5 | 533 |

As the brief expected: 1 of 40 stopping on the open bound B4, 2 of 40 never drawn-quiet, 23 bubbles left. More than the totals, **the run is the spike's run** (`pockets100/against_spike_PLZ.txt`): the 40 rows equal the spike's `ctl12/PLZ` rows on every key both carry, and the 4 122 course lines (`CRSH`, `CRS`, `CRSW`, `CRSE`, `CRSR`) equal theirs line for line. The stopping fixture stops on `Assertion failed: LiqViscosity: the Laplacian does not fit a signed word` (`stage_viscosity.gd:168`), B4's assertion, as the fixtures of the first law did. The log's own gate lines read H1 to H4 PASS over 23 at rest and **H5 FAIL** (a hole or a short cell in `pockets:cold:6:1:1`, `pockets:cold:6:1:5`, ... : the bubbles counted above), at the 100 ticks of a set whose gates read its 20 (the set is run by name and is not in `run_arm.sh`'s list, ruling R283). The two that never go quiet are the amendment's limit 46: in each the mercury stands over its amount with the steam spread through it and keeps changing (the spike's pictures, `ctl12/pictures/`).

### H6 with the threads shuffled

`shuffled/order.log`: the order set with the second walk under `LiqSettle.REVERSED | LiqSettle.SHUFFLED` (the probe's new switch `--shuffled`; ruling R433, the plan's decision 4), its header "the second walk reversed and shuffled". Each scene's two walks end on one hash (`GATE H6 order: PASS (4 scenes, the hashes differ in: none)`), and **each row equals its `h9/` row on every key but the time** (`shuffled/rows_whole.txt`: 4 rows compared, no key differs, no key in one row and not the other): `order:a1` -3743540231492907538, `order:gen:2:6:13:2` 1760685358821167254, `order:a3:5` -3565475993174056539, `order:fill:11/16` 8972136812172910939, plain and shuffled alike.

### Four liquids in one bowl (rulings R413, R415; a record)

`w:four` and `w:four:15` are now scenes of the runner (`settling_run96.gd`; the sandbox, mercury, water, oil and acid poured in turn, 30 ticks each or 15, 600 ticks run), built as Task F4's scratch copy built them, with the end state's rows as `LAYER` lines; the unit suite holds the scene's name and its queued inputs (`run96_four_is_a_scene`, `run96_four_queues_four_liquids`). Run on the tree (`four/`, its `README.md`):

| scene | expected | read | |
| --- | --- | --- | --- |
| `w:four` | end hash 9031443206576751185, first asleep at tick 379 | 9031443206576751185, 379 (`four/run96__w_four.log`) | met |
| `w:four:15` | end hash -7425521557895614244, first asleep at 352 | -7425521557895614244, 352 (`four/run96__w_four_15.log`) | met |

Every `LAYER`, `CRSR` and `RUN96END` line of both scenes equals the scratch copy's (`law_check/four/w_four.txt`) line for line. Beside the first law (`law_check/four/controller/README.md`, its runs in the scratch copy under no switch): **the same drawn picture at rest, cell for cell** (oil's row drawn pale on top, then a row of water, a row of acid, the mercury below; `picture.txt`); **the flat law asleep 111 ticks later**, from 379 for 268 (the pour stops at 120); live 1 199 for 1 099 at the end; and the flat law's `unsorted 8911`: 8 911 q of mercury left a row high in one column (column 32, row 67, with lighter liquid below it), not drawn (the cell shows water), under the probe's sorted allowance of a 64th of a cell (16 384 q), where the first law ends with 0. Read by rows (`four/run96__w_four.log`, a cell 1 048 576 q): row 66 oil 15 430 780 q with 77 151 of water and 87 388 of acid; row 67 water 27 192 662 and oil 13 606 700, with 35 340 of mercury and 30 666 of acid; row 68 acid 28 919 426 with 3 910 780 of mercury and 1 767 667 of water; rows 69 and 70 mercury. `w:four:15` is too shallow for four rows and ends with `unsorted 0`. The later sleep is of the kind of limit 44 (a deep pool after a pour moves longer). **The law's, not cured in this plan.**

Amended 2026-12-27 (Task F10's review, fix round 1; rulings R415 and R449): told to the owner on 2026-12-26 and not yet decided by the owner. It is not among the limits 44 to 51 the owner accepted; amendment 3's section 11 lists it apart from them, with its follow-up (one traced round, as limit 44's). Amended 2026-12-28 (the owner's word of 2026-12-28, "accept"; the liquids ledger's ruling R480): accepted by the owner as a known limit of the flat law.

### The sliver set, a known limit (ruling R425)

The set runs the settle stage alone on a hand-laid row of full cells with a mercury staircase and a sand sliver. The spike never ran the flat law on it: its stage-alone walk called the first law directly, past the spike's switch, so the amendment's sentence on the set in 8.4 was unfounded and carries a dated correction, and H9's reference rows for the set were replaced by the spike's flat law's (commit `66870ad`; `sliver_check/README.md`). What the law does, from that record:

- **8 of the 12 scenes reach no fixed point within the set's 600 substeps**; the three slivers of 313 q and `sliver:8:50` rest (at 40, 80, 260 and 312 substeps). The sand sliver goes round the row of full cells by the crossing with change (S28), each lap lowering the staircase's two end steps a little.
- **With the cap raised to 6 000 ticks all twelve reach one**, the two walks equal, books exact, no cell over, no hole: after 15 992 substeps in `sliver:8:1` (the first law: 326), 2 272 in `sliver:8:7` (14), 31 984 in `sliver:16:1` (219), 4 544 in `sliver:16:7` (107), 624 in `sliver:16:50` (10), 67 287 in `sliver:33:1` (98), 9 570 in `sliver:33:7` (39) and 1 287 in `sliver:33:50` (18) (the README's table).
- **Nothing drawn changes**: 0 cell-substeps with a drawn change in each row within the 600 substeps (`sliver_check/seen_flat_600.txt`), and read over the whole length to each row's fixed point, 0 again, no cell drawn otherwise at the end, the greatest change of one cell's fill between two substeps 0 q (`sliver_check/seen_flat_long.txt`).
- The set's gate lines H1 to H5 PASS (`h9/gates.txt`), H3 to H5 reading "4 at rest" where the first law's read 12.

It is of risk 49's kind: right on screen and long awake. **The law's, not cured in this plan.**

Amended 2026-12-27 (Task F10's review, fix round 1; rulings R425 and R449): told to the owner on 2026-12-26 and not yet decided by the owner. It is not among the limits 44 to 51 the owner accepted; amendment 3's section 11 lists it apart from them. Amended 2026-12-28 (the owner's word of 2026-12-28, "accept"; the liquids ledger's ruling R480): accepted by the owner as a known limit of the flat law.

### The lone film (S33, risk 47, C40)

A resting film of one spawned particle a cell (131 072 q, two slivers or more, alone of its key) is divided at its next boundary by S33, which wakes the pool once; the halves spread along the open floor and the pool sleeps again within a few ticks; a light pile beside such a film stays dry. The unit tests hold it, each pinned by replay where it is not derived: `bridge_lone_film_divided_at_first_apply` (the division and the substep after it, derived by hand), `bridge_lone_film_spreads_and_sleeps` (`LONE_FILM_END`: asleep again with 393 216 q in the floor row) and `tick_lone_film_beside_pile_spreads_and_sleeps` (in the cell tick, beside a pile), with S33's conditions, its cap, its free slot and its counts in the ten `size_rule_lone_*` tests of `test_liquid_size_rule.gd`. Under risk 56: at a run's first apply stage 3's fields are not yet built, so a lone particle over a full cell reads as in flight and is refused once, then divided at the next boundary (the counts above show how often the flight test refuses).

### What the unit pins showed (ruling R428)

Task F6 re-pinned every replay figure downstream of the substep on the tree as committed; each figure below is read from the unit test that pins it, named in its line, whose comment gives the figure (and, for the first three groups, the first law's beside it). Read as the law's behaviour, not as defects:

- **Seen on screen in small scenes**: the held-on spigot hands nothing once the 8 by 8 cauldron is full to its nozzle's row (the pool over the nozzle by tick 29, 17.07 of the vessel's 20 cells, still from tick 35), where the first law kept a trickle at every one of 72 ticks; trapped air rises through the pool as a bubble over ticks 1 to 7 and escapes at the surface, where the first law let it out in tick 1; water coming down closes a pocket of air (30 075 q at tick 2), which rises and escapes at tick 7 (in order: `inputs_spigot_held_on_in_the_cauldron` in `test_liquid_inputs.gd`, `rest_trapped_gas_under_a_pool` in `test_liquid_bridge_rest.gd`, `tick_light_pile_under_water_rises` in `test_cell_tick.gd`).
- **Cells over a cell while a scene moves**: at a hash point 1 674 q in the fill, 15 910 q in the bubble's scene and 39 228 q (3.7 %) in the wash, inside C33's bound of a quarter cell (25 %); the first law had none at any hash point of those scenes (`scenario_figures` in `test_liquid_scenarios.gd`).
- **Full cells rest up to the dead band over a cell**: 529 q over in the trapped gas's well, up to 1 010 q in the held-on spigot's sixteen full cells (C32's reading holds for any full cell, not the pit alone; `rest_trapped_gas_under_a_pool`, `inputs_spigot_held_on_in_the_cauldron`).
- **The film at rest is a slope of steps**, each under 2 047 q (1 208 to 2 025 q a cell in the lone-film tests, `test_liquid_bridge.gd`), about 1 % of a cell from end to end.

Amended 2026-12-27 (ruling R427, Task F10): three tests whose names were the first law's, and whose assertions the flat law contradicts, carry new names; the records above this part keep the old ones. `settle_quarter_drop_sleeps_where_it_lies` is `settle_quarter_drop_levels_along_floor` (the lone quarter of mercury is divided and levels along the floor), `width_box_bare_keeps_lump_at_front` is `width_box_bare_reaches_wall` (the bare box's film reaches the far wall) and `twin_tracer_pool_solve_alternates_at_rest` is `twin_tracer_pool_solve_converged_at_rest` (the pool's solve at rest is converged), all in `tests/unit/` (`test_liquid_settle_scenes.gd`, `test_liquid_probes.gd`).

### The known limits of amendment 3 (its section 11), as the spike measured them

Each is the law's, accepted by the owner as a limit (C39), and measured by spike 7 (`tests/perf/liquids/settling_spikes/spike-7/logs/controller/README.md`, cited by its folder); none has a gate of its own, and H9 holds the tree to the law on the scenes that show them. Each: **the law's, not cured in this plan.**

| limit | as the spike measured it | the scene of `h9/` that shows it, as the tree ran it |
| --- | --- | --- |
| 44. A deep pool after a pour moves longer | the vessel, five samples a law (`ctl13/`): every particle's velocity 0 from 3.7 to 4.8 s after the stop (median 4.1) for the first law's 2.8 to 3.5 s (median 3.2); the pale top layer undrawn cell by cell until 7.2 to 13.9 s (median 11.3) for 3.1 to 17.3 s (median 6.1); while the stream pours, a trail of six to eight pale cells under it in every tick, where the first law draws under one (the two bowls only; not traced) | `run96__w_bowl_96_72.log` (stop 184, first asleep 278, 324 ticks, the reference's hash) and `width__width_vessel.log` (picture still from 256, no velocity from 221, at rest from 278); the deep bowl `run96__w_bowl_32_72.log` (stop 56, first asleep 96) |
| 45. The deep column is still later | `deep:Water` run 240 ticks (`ctl12/DLZ`): drawn-still from 142 (14.2 s) for the first law's 120 (12.0 s), at rest 148 for 127, with a cleaner end (no stranded drawn cell for one) | `deep.log`, `deep:Water` (the set's 60 ticks: still moving at its end) |
| 46. Gas pockets under mercury | in 100 ticks 2 of 40 never drawn-quiet (the first law: none), 23 bubbles left for 19, the twin stopped on B4 in 1 of 40 (the first law in 2) (`ctl12/pockets100_totals.md`) | `pockets.log` (20 ticks); the 100 ticks are `pockets100/` above, the spike's run course line for course line |
| 47. A drop on a ledge runs out along it | the fixture `h:bead_ledge` at rest at tick 15 for the first law's 3 (`ctl10/tables/judge_fixtures_LZ_R0.md`; 1.5 s for 0.3 s, and 8 drawn changes for 1 by the amendment's section 11): S33 dividing the drop (C40) | none: the fixture is spike 7's (`spk_fixtures2.gd`); in the tree's tests, the lone film above |
| 48. Two liquids in a sealed tube one cell wide trade places longer | `c:prefix`, `c:small` sorted from tick 18 for the first law's 5 (`ctl10/tables/judge_fixtures_LZ_R0.md`; the amendment's section 11 reads 18 and 17) | none: spike 7's fixtures |
| 49. Right on screen and never asleep | three liquids laid in a narrow vessel (`ctl10/tables/judge_fixtures_LZ_R0.md`): `f:three_keys` never at rest (the first law: from tick 2), `f:three` at rest from 217 (the first law: never) and sorted from 210 for 197, `f:three_uneven` at rest from 115 for 204; shares pass with no particle moving. And under LV a sliver of mercury that crossed one face for ever in one of five samples of `a3:5` (1 540 q; not re-read under LZ; the amendment's section 11) | `family.log`, `a3:5` (stop 13, at rest from 32, still from 26, no velocity from 30); the sliver set above (`sliver.log`) |
| 50. The pit rests up to the dead band over a cell | 918 and 812 q in `pour:Water`'s two samples (C32) | `pours.log`, `pour:Water`: 1 049 494 q, 918 q over |
| 51. A cell 14.5 % over a cell for one tick of a pour | tick 56 of `pour:Water`'s second sample, four ticks before the stop (`ctl10/LZs`; `ctl10/tables/gates_LZs.txt`: `GATE H4 pours: FAIL (2 at rest, over in: pour:Water)` under the gate's old clause), not drawn (C33) | `pours.log`: the first sample's fullest cell 1 081 131 q at tick 75 (3.1 %); the second sample is not a run of H9. The tree's largest in a pour is in `pours2`: `pour2:wm` 1 580 945 q at tick 128, 50.8 % over a cell, mid-pour, where the first law's largest in the same scene is 1 209 894 q at tick 134, 15.4 % (`readings/fullest.txt`, `first_law_fullest/fullest_by_tick.txt`). It is above the design's 14.5 % and above C33's 25 %, in a set the gate does not read: C33's gate (H4 while a pour runs) reads the `pours` set alone. **The 14.5 % cell is the law's, not cured in this plan. The `pour2:wm` cell is the law's as built (H9 holds the tree to the measured law on this scene), but it is not one of the limits spike 7 measured or the owner accepted (C39): no run read the fullest cell of a two-liquid pour before Task F7's record of 2026-12-27. It was told to the owner on that day, and whether it is a limit to accept is the owner's call.** Amended 2026-12-27 (ruling R444): the owner accepted it that day as a known limit of amendment 3, with a gate so that it cannot grow unnoticed: H4 reads the set `pours2` at every tick's end, `pour2:mw` against C33's 1 310 976 q and `pour2:wm` against its record figure, 1 580 945 q (`settling_gates.gd`, `H4_POUR2_WM_MOST_Q`; read over this record, `GATE H4 pours2: PASS`, `readings/gates_pours2.txt`); the amendment's 8.3 and limit 51 carry the dated clause. |

Amended 2026-12-27 (Task F10's review, fix round 1; ruling R449): limit 49's row names the sliver set as a scene of that limit's kind; the set itself is not among the limits the owner accepted (told on 2026-12-26, ruling R425, not yet decided: its part above). Nor is `w:four` (ruling R415).

### What this part does not show

- No device figure: the device runs the first law until Tasks F8 and F9 (the windowed runner's record in that window is `logs/amendment3/window/`).
- The figures of 8.1's pour table (two samples a pour, by the spike's judge) were not re-read on the tree: H9 holds the first sample's lines, and C31's three times above are the tree's of that sample.
- The limits measured on spike 7's fixtures alone (47, 48, the three of 49) have no scene in the probe's sets.
- The C33 reading at a tick's end outside the `pours` set is a record of this part; no gate reads it. (Amended 2026-12-27, ruling R444: gate H4 reads the set `pours2` at every tick's end as well, above.) The first law's is read beside it for the three scenes above the bound (`first_law_fullest/`) and is in `logs/record/`'s per-tick lines for the sets they cover; for the other scenes of the probe the first law's fullest cell at a tick's end over a whole run is not in the record.
