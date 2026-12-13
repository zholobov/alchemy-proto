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
- **FORM_TWIN** (sink, trap, width, odd) runs a bare twin a substep at a time. The escaped sums and the spigot's sum are read and cleared every substep (the books above). The well's sink scenes first run to their first sleep, then make the tracer and count substeps from it, the first 36 with the skip off (`spike_sink.gd`). A sink run ends six ticks after the tracer arrived, or at a tick that ran nothing after that. Whether the tracer is whole (still one particle of the amount it was placed with; for the cell of mercury, the whole cell in the floor row) is read at the end, apart from whether it arrived: oil rising in water is judged without arriving (K9, below).
- **FORM_STATE** (sliver) runs the settle stage alone, with the walk and with PLAIN (`SettlingMeasure.settle_alone`).
- **FORM_ROW** (eruption) is `EruptionScene.row`.
- The order set runs each scene twice, with the walk and reversed, and compares hashes (H6).

**The hand-off to Task 14.** Until the settling plan's Task 14, the twin's substep does not run the settle stage and takes no tally or walk flags (ruling R192). Every stage count therefore reads 0 for every set but the sliver, and the reversed run of the order set is the same run: H6 passes vacuously. The one place Task 14 hands them over is `_hand_off` in `settling_probe.gd`.

## The command

```sh
timeout 3600 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --set=<name> [--scene=<name>] [--ticks=<n>] < /dev/null > tests/perf/liquids/settling/logs/<run>/<set>.log
godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --gates=tests/perf/liquids/settling/logs/<run> < /dev/null
```

A run of record carries no `-d`. A set or scene that is not SettlingScenes' is refused with one line and exit status 2. `--ticks` cuts every scene (for smoke runs and traces; a run of record leaves it off). Under `-d` the probe refuses to run unless started through `tests/godot_safe.sh`.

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

**Checked by a second model.** The review of Task 8 wrote its own model of the stage. Run in the twin's phase order (the twin's first phase pairs the cells at even grid x, and the row's first cell sits at grid x 1), it agrees with the twin on every row it was run on: in the substeps with a take and in the takes counted, on eight of the twelve rows (8:1, 8:7, 8:50, 8:313, 16:1, 16:50, 33:1, 33:50). The other four (16:7, 16:313, 33:7 and 33:313) were not run in the model. In its own phase order the model runs one substep fewer in 8:50, 8:313, 16:50 and 33:1. All twelve scenes equal Task 12's table figure for figure. The grain's places and the mercury at the end were checked the same way: the re-review of fix round 1 replayed the walk on 8:1, 8:50 and 33:1 in a script of its own, and its grain trails, end spreads (8106, 11 084 and 61 530 q) and steps at the end equal the probe's record.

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
