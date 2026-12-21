# Task A7, diagnosis 1: four tests that ask for rest and do not get it

Seat: diagnosis only. No file under `src/`, `tests/` or `docs/` was
edited; no git command that writes was run. Every copy and instrumented
tree lived under `/private/tmp/claude-501/s/920716249564/scratchpad/a7diag1/`.
Scripts, diffs and logs are kept in `task-A7-diag1-logs/` beside this
report (named below as `logs/...`).

Trees: `wt` is a copy of the working tree; `wti` the same with passive
instrumentation (`logs/instrumentation_wt.diff`: `set_particle` logs every
store of a motion word that differs, with the stage that made it; the
Jacobi sweep logs every `out != cur` with its iteration, cell, `cur`,
`out`, `p_new`; neither changes a value). The snapshot trees are
`git archive <hash>` exports, instrumented the same way by
`logs/instrument.py`.

## 1. `twin_lone_tracer_pool_rests`

**Answer.** Nothing in the particles moves; the flag is set by the
pressure solve alone. After the mercury reaches the floor the Jacobi
sweep (`stage_jacobi.gd`, `_sweep`, the store rule `out = p_new` when
`|p_new - cur| > P_SETTLE_Q`, then `if out != cur: s.changed[s.flag] = 1`)
is in an exact period-2 cycle: every one of the 40 iterations of every
substep rewrites the same 30 cells (rows 6 to 10, all six columns) between
two values in a checkerboard pattern, up to 11 quanta apart; 40 being even,
`p` ends each substep where it began, so the hash stands and the verdict
is "changed" forever. It is the Jacobi relaxation's checkerboard mode
(eigenvalue -0.987 for this 6x7 pool) held up by integer truncation: in
exact arithmetic the same start moves off at once and converges, and the
mean of the two cycle states is itself an integer fixed point of the sweep.
The first tree that shows it in this scene is `1ef7c17` (S25: the floor
cell's lone mercury now weighs in its own slab, so its arrival is a step
in one cell's weight on an exactly converged field); the lock itself is
older (HEAD keeps a whole cell of mercury awake the same way), and it
reaches any pool about five rows deep or more given such a step (1c).

Where a remedy would have to act: in stage 8's sweep and its stopping
rule (the integer Jacobi has to be unable to hold a period-2 cycle whose
swing passes `P_SETTLE_Q`), not in S25 or the settle stage.

Processes: two early bisect runs (HEAD and `65e9fc6`) met script errors
from a fault in my instrumentation (`s` in a function without it), and
four early 1c runs met a script error from my argument passing; all six
are INVALID and none is used; each was stopped by stopping its own
background task (TaskStop), and a listing afterwards showed none left.

### 1a. What sets `changed` (measured)

Run (instrumented working tree, skip off, the test's own `_scene` and
`_drive`, substeps 0 to 599 untraced, then 600 to 603 traced):

```
tests/godot_safe.sh --path <scratch>/wti --headless -d --script res://diag/d1a.gd -- 600 4
```

Log `logs/d1a_600.log` (script `logs/d1a.gd`), wrapper: no script error.
Decisive lines (each of the four substeps alike):

```
SUBSTEP 600 tick 50 sub 0: hash 3189890036079805101 -> 3189890036079805101, verdict changed=1, live 336,
  particle words differing start/end 0 (sizes 5376/5376), p cells differing 0, tracer row 10 credit 1152
  ["jac", 0, 1, 6, 9815, 9818, 9818, 1, 0]      <- iteration 0, cell (1,6), cur 9815, out 9818, p_new 9818
  ...
  trace entries: 1200
```

- **No `set_particle` store differs** in substeps 600 to 603 (0 "sp"
  entries; the stage tag would name the stage). The apply at the start of
  tick 50 (substep 600) stores nothing either.
- **The 1200 entries are all Jacobi:** 40 iterations x 30 cells. The
  first one (iteration 0, cell (1, 6)) is what turns the flag from 0 to 1
  (its last field is the flag before it: 0); every later one finds it set.
- **Start equals end:** the particle words (5376 = 336 x 16) and `p`
  (every cell) at the substep's end equal those at its start; the hash is
  the same before and after.

The cycle, from the Jacobi inputs dumped at substep 600 (`logs/jdump600.json`)
and replayed in an exact Python transcription of `_sweep` and `terms`
(`logs/jemu.py`, `logs/jemu2.py`; the transcription reproduces the
traced values cell for cell). `p` of every pool cell at the even
iterations / the odd iterations of the substep (x 1 to 6 across, rows 4
to 10 down):

```
 3274/ 3274  3274/ 3274  3274/ 3274  3274/ 3274  3274/ 3274  3274/ 3274
 6545/ 6545  6545/ 6545  6544/ 6544  6544/ 6544  6546/ 6546  6546/ 6546
 9815/ 9818  9816/ 9813  9811/ 9814  9816/ 9813  9816/ 9819  9820/ 9818
13093/13087 13082/13088 13082/13076 13082/13088 13094/13089 13092/13097
16365/16373 16361/16353 16330/16338 16361/16353 16366/16373 16378/16371
19666/19656 19637/19647 19548/19538 19635/19645 19662/19653 19656/19664
22967/22978 23014/23003 23142/23153 23009/22999 22957/22966 22953/22944
40 sweeps: same flipping cell set every sweep: True
even states all equal: True odd states all equal: True
```

The swing alternates in sign along a row and down a column (a
checkerboard) and grows with depth: about 3 in row 6, 6 in row 7, 8 in
row 8, 10 in row 9, 11 in row 10. Rows 4 and 5 hold (their swing is
within the dead band, 1).

The inputs of the solve at that substep (`logs/jemu.py` output): every
pool cell FLUID, rows 1 to 3 AIR, `inv_rho` 65 536 everywhere except the
tracer's cell (3, 10) at 54 827, `div` 0 except -3276 in each bottom-row
cell (gravity's quantum against the floor), `p_air` 0 everywhere.

### 1d. The solve, measured and inferred

- Largest `|out - cur|`: 11 (row 10). Cells: 30, the same 30 in every
  iteration, the same two values each (above).
- The same start under the same sweep in floating point (no truncation,
  no dead band) leaves the start at once (max change 11.1 after one sweep,
  13.4 after 40) and converges (unchanged from 400 to 4000 sweeps) to a
  state 2 to 29 quanta above the start (the start sits below the exact
  solution in every cell, the more the deeper).
- The Jacobi iteration matrix of this pool has eigenvalues -0.98708 and
  +0.98708 at its two ends (bipartite grid: the spectrum is symmetric), so
  in exact arithmetic the checkerboard mode loses about 1.3 % of its
  amplitude per sweep: on a swing of 5 that is 0.07 of a quantum, under
  the up-to-one-quantum truncation of `div_oriented_i64` (truncation toward
  zero). Inferred: the integer sweep maps the two states onto each other
  exactly because the mode's decay per sweep is smaller than the rounding;
  the dead band (`P_SETTLE_Q` = 1) cannot hold a cell whose two values are
  3 to 22 apart.
- The integer sweep has fixed points right beside the cycle: from the
  exact solution rounded, and from the mean of the two cycle states, the
  integer sweep is still at once (0 flips: "fixed point after 0 sweeps").
  So the cycle is not forced by the inputs; it is a state the run's
  history left `p` in, and nothing in the substep removes it once the
  particles stop.
- The flag is set by the solve, not by a store: no law's clause on the
  particles is involved at rest.

### 1b. Since which law (measured)

The same scene (each tree's own `_scene(SCENE_SINK, true)` and `_drive`,
skip on as the test runs it) to rest or 6000 substeps, on each tree
instrumented alike (`logs/d1b.gd`, `logs/instrument.py`; logs
`logs/d1b_<tree>.log`; every run: "no script error"):

| tree | laws | rest (test's reading) | hash at the end | last particle store | last Jacobi flip |
|---|---|---|---|---|---|
| `84ef44e` (HEAD) | before the settle stage was wired | **138** (confirmed) | 7411580745302388603 (the pin) | 135 | 136 |
| `65e9fc6` | settle stage wired, no amendment law | 81 | 3666381113456895891 | 77 | 79 |
| `43c6e87` | + S19, S20 | 81 | -5898073435978370673 | 77 | 79 |
| `f2d2e90` | + S21, S22, S24 | 124 | 2637777652865016725 | 121 | 122 |
| `1ef7c17` | + S25 | **never** (6000) | 3189890036079805101 | 77 | 5999 |
| working tree | all | **never** (6000) | 3189890036079805101 | 77 | 5999 |

So the first tree that shows it is `1ef7c17`, the one that adds S25
(`stage_mass.gd`, `stage_density.gd`: the cell's liquid density taken as
stratified, a held particle laid in its own substance's slab). The working
tree reaches the same hash and the same cycle (the A6/A7 changes after
`1ef7c17` do not touch it).

What S25 changes in this scene (measured, `logs/d1b_wti_110.log`,
`logs/dump_*.log`, `logs/jdump_t_*.json`):

- On `1ef7c17` and the working tree the pool never moves during the
  passage: from substep 0 to 77 every substep has exactly the settle
  stage's stores (1 a substep, 3 or 4 when the tracer changes cell), no
  Jacobi flip, every velocity 0. `p` stays the hand-set hydrostatic field
  (3276 per row, exact for water) the whole way down. On `f2d2e90` the
  pool moves (velocities to about 5000, hundreds of Jacobi flips a
  substep) during the passage.
- The mercury enters its floor cell (3, 10) at substep 77. At substep 78
  the solve meets that cell's `inv_rho` at **54 827** where it was 65 536
  (one mercury in its own slab under seven waters), on a `p` that is still
  the exact hydrostatic field: that substep makes 1137 flips (largest
  200), and from substep 79 on every substep makes the 1200 flips of the
  cycle above, largest 11, with the hash fixed at 3189890036079805101.
- On `f2d2e90` (S24, no S25) the same floor cell at rest reads `inv_rho`
  65 536: the lone mercury weighs as water there (R24's mass rule loads a
  minority with the medium's density), so the solve never sees a heavy
  cell, and `p` at rest is a fixed point (dump at substep 130: 0 flips).

Inferred: S25 is the trigger, not the cause. It gives the solve a step
change of one cell's weight on a field that was exactly converged, and the
40 integer sweeps of that substep and the next fall into the checkerboard
2-cycle of 1a, which the sweep's rounding then holds. The defect that
keeps it is in the solve (stage 8's integer Jacobi with its dead band
cannot leave a 2-cycle whose swing exceeds `P_SETTLE_Q`), and S25 is the
first law under which this scene's history leads into it.

### 1c. How wide (measured)

Scenes laid by hand on the instrumented working tree (`logs/d1c.gd`,
`logs/run_1c.sh`; logs `logs/d1c_first_*.log`, `logs/d1c_second_*.log`):
the test's pool shape (wall ring, air rows 1 to 3, the pool from row 4 to
the floor, eight particles of SPAWN_AMOUNT_Q per cell on the 2x4
sub-lattice, every velocity and credit 0), driven exactly as the test
drives its scenes (an apply with no edits at each tick's first substep,
skip on), 2400 substeps (200 ticks). The special particle is in the
floor cell of the centre column (x = (cols + 1) / 2), in the lower-left
sub-slot (slot 6), or slots 6 and 7 for the quarter; the oil in slot 0 of
the surface cell of that column. `p` is the test's hand-set hydrostatic
field (3276 per row) unless named. Every run: "no script error".

| scene (cols x rows) | variant | p at start | result |
|---|---|---|---|
| 6 x 7 | none (all water) | hydrostatic | rests at substep 1 |
| 6 x 7 | eighth of mercury | hydrostatic | **awake to the end**: 1200 flips a substep, 30 cells, rows 6 to 10, largest 11; no store |
| 6 x 7 | eighth of mercury | 0 (cold) | rests at substep 19 |
| 6 x 7 | eighth of mercury | the cycle's `p` (`jdump600.json`) | **awake to the end**, the same 30 cells, largest 11 |
| 6 x 2 | eighth | hydrostatic | rests at 2 |
| 6 x 3 | eighth | hydrostatic | rests at 2 |
| 6 x 4 | eighth | hydrostatic | rests at 2 |
| 6 x 5 | eighth | hydrostatic | **awake**: 1120 flips, 28 cells, rows 4 to 8, largest 8 |
| 5 x 7 | eighth | hydrostatic | **awake**: 1200 flips, 30 cells, rows 5 to 10, largest 12 |
| 9 x 7 | eighth | hydrostatic | **awake**: 1440 flips, 36 cells, rows 7 to 10, largest 8 |
| 16 x 7 | eighth | hydrostatic | rests at 2 |
| 6 x 7 | quarter of mercury | hydrostatic | **awake**: 1520 flips, 38 cells, rows 4 to 10, largest 13 |
| 6 x 7 | grain of sand (sediment) in the floor cell | hydrostatic | rests at 2 |
| 6 x 7 | eighth of oil at the surface | hydrostatic | rests at 2 |

In every awake scene the last substep stored no particle word; the flag
is the solve's alone, in a 2-cycle as in 1a. No scene that rested was
woken again (the walk at each apply reshaped nothing).

The first substep's `inv_rho` of the special cell (dumps
`logs/jdump_1c_*.json`): an eighth of mercury makes the floor cell
54 827 (16 % under water's 65 536), a quarter heavier still, a grain of
sand 64 035 (2.3 %), an eighth of oil at the surface 68 759 (5 % over);
at 16 columns the cell reads 54 827 as at 6.

What the table says, measured: the end state alone keeps the pool awake;
no passage is needed. It needs the exact hydrostatic `p` of a water pool
(or the cycle itself) as the start, a pool five rows deep or more (two to
four rows rest), and a step in one floor cell's weight the size of an
eighth of mercury (a grain of sand or an eighth of oil at the surface is
not enough); it holds at 5, 6 and 9 columns and not at 16. The same end
state from `p` = 0 rests.

**The cycle is older than the amendment.** A whole floor cell of mercury
(eight particles in place of the waters of the centre column's floor
cell), the same hand-set hydrostatic `p`, 1200 substeps, on four trees
(`logs/one_1c.sh`, logs `logs/d1c_tree_*.log`):

| tree | whole cell of mercury, hydrostatic p | eighth, hydrostatic p |
|---|---|---|
| `84ef44e` (HEAD) | **awake to the end**: 1680 flips (40 x 42 cells, rows 4 to 10), largest 17, no store | (the floor cell weighs as water: not run) |
| `65e9fc6` | **awake to the end**: 1680 flips, 42 cells, largest 9, no store | |
| `f2d2e90` (S24) | rests at substep 28 | rests at substep 1 |
| working tree | rests at substep 29 | awake (above) |

and on HEAD the whole cell from `p` = 0 rests at substep 205. So under
the laws before the amendment the same lock is there for a heavier step
(a whole cell of mercury); S24's vertical weights happen to let that
scene out, and S25 makes a single eighth a step of the size that falls
in. Inferred from the constant count of 40 x 42 flips with no store that
those runs are the same 2-cycle; their `p` was not printed.

Inferred: it is a class, not one scene: any pool about five rows deep or
more whose converged pressure meets a sudden change of one cell's density
of this size can fall into the 2-cycle; whether it does depends on the
start `p` and on the sizes in a way these runs do not map out (16
columns rest where 9 do not). The `rows:drop:*` scenes of the probe are
two rows deep, which is why they sleep: at two to four rows the
checkerboard mode decays fast enough (a shallower pool's Jacobi spectrum
ends further from -1) that the rounding cannot hold it. The spectrum's
negative end for a uniform water pool by shape (`logs/eig.py`):
6x2 -0.872, 6x3 -0.937, 6x4 -0.963, 6x5 -0.976, 6x7 -0.987; 5x7 -0.987,
9x7 -0.988, 16x7 -0.988. Depth sets it; width hardly does, so why 16
columns rest is not explained by the spectrum (perhaps the same step's
disturbance is spread thinner over more cells; not measured).

## 2 and 3. `bound_sealed_cell_over_the_bound_keeps_the_books` and `bound_dense_cell_shares_past_63_bits`

**Answer.** Not a cycle and not two clauses undoing each other: it is
the size clause of the size rule (design 6.11, `stage_merge_split.gd`,
`_split`: a particle above `SIZE_MAX_Q` splits "whatever the cell's
count", at most `SPLIT_BELOW - 1` = 3 a cell a boundary) working down a
cell laid with 33 particles of FRAC_ONE, each of which needs three
halvings (2^20 to 2^18). Three splits a tick for 99 to 102 splits is 33
or 34 ticks; each split wakes the solver (ruling R29), so a substep runs
and the hash moves at every tick until then. Both scenes go still and
stay still: the water cell from tick 33 (hash fixed from tick 33, no
substep from tick 35), the Dense cell from tick 32 (no substep from tick
34). The books and the mirror law hold at every one of the 60 ticks.
First tree: `65e9fc6`, the size rule at every apply (Task 14's wire-in);
on HEAD both scenes are still from tick 1 (water) and tick 0 (Dense) at
the tests' pinned hashes.

### Runs (measured)

Script `logs/d23.gd` on a copy of the working tree with the size rule's
clauses counted (`logs/instrumentation_wtb.diff`: a counter beside each
join of the mend, each join of the merge, each `_halve`; nothing else
changes), the test's own builders (`_lay`, `L.tick_over`,
`L.ring_world`, `L.dense_props`) and the test's tick sequence
(`run_substeps` then `L.tick_booked` with the T2 identity chained from
`L.scene_point`), 60 ticks:

```
tests/godot_safe.sh --path <scratch>/wtb --headless -d --script res://diag/d23.gd -- water 60
tests/godot_safe.sh --path <scratch>/wtb --headless -d --script res://diag/d23.gd -- dense 60
```

Logs `logs/d23_water.log`, `logs/d23_dense.log` (no script error;
capacity 144 slots, never the limit). Decisive lines, water (the
amounts as count x amount; the bubble's air is one of the FRAC_ONE
particles at tick 0 and is split with them):

```
tick 0: hash 2891375174846638845, live 37, [6x524288 31x1048576], substeps run before 0, mend 0 merge 0 split 3, books ok true
tick 1: hash -1870113315962028453, live 40, [6x262144 3x524288 31x1048576], substeps run before 1, mend 0 merge 0 split 3, books ok true
tick 2: hash -172782857133725462, live 43, ..., substeps run before 1, mend 0 merge 0 split 3
tick 3: hash 1455989007488535239, live 46, ..., substeps run before 1, mend 0 merge 0 split 3
 ... the same, three splits and one substep a tick ...
tick 32: hash -2396617688268212774, live 133, [130x262144 3x524288], split 3
tick 33: hash -1816818545034277218, live 136, [136x262144], split 3
tick 34: hash -1816818545034277218 (seen at tick 33), substeps run before 1, split 0
tick 35..59: the same hash, substeps run before 0, split 0, books ok true
failed identities: []
```

Dense: ticks 0 to 3 at -6227362414573587459, -9059637935524049095,
6333307026858193449, 8221818452283642843 (ticks 0 to 2 are the hashes
the A7b seat saw), three splits a tick, 33 Dense particles to 132 of
262 144 at tick 32 (hash 2181208001863832037), then still: hash fixed
from tick 32, one substep before tick 33, none from tick 34. Every tick:
mend 0, merge 0; books ok; mirror law holds (`mirror ''` at all 60
ticks of both).

The hash sequence before stillness has no repeat (each tick's hash is
new until tick 33 / 32): no cycle.

Older trees, the same scenes 8 ticks (`logs/d23b.gd`, the counts left
out since those trees have no counter; logs `logs/d23b_*.log`):

- HEAD `84ef44e`: water 34 particles of 1 048 576 throughout, hash
  -7175875447796853580 at tick 0 and -4429343906956730691 from tick 1, no
  substep from tick 2; Dense 33 particles, hash 1231594378442429361 from
  tick 0. These are the tests' pins (`SEALED_WATER_HASH_0`,
  `SEALED_WATER_HASH`, `SEALED_DENSE_HASH`). The walk in force there
  splits only while the cell holds fewer than SPLIT_BELOW (4), so a cell
  of 33 never splits.
- `65e9fc6`: the same sequence as the working tree, hash for hash at
  ticks 0 to 7 (water) and 0 to 3 (Dense).

### Inferred

- Which clauses: the size clause alone (split). The mend has nothing to
  join (no sliver; a half of a quarter-cell particle is never made, the
  clause stops at 262 144), and the merge has no pair (two quarters sum
  to twice the spawn amount, over its ceiling), so nothing undoes a
  split and the walk converges in ceil(splits needed / 3) ticks.
- How wide: any cell laid or brought to hold n particles above
  `SIZE_MAX_Q` stays awake for about (halvings needed) / 3 ticks; a state
  laid over the bound (these tests' purpose) is the extreme case.

Where a remedy would act: in the tests' claims (the stillness from tick
2 is the walk before the size rule; under it the cell goes still at tick
33 / 32 with 136 / 132 particles) or, if the controller wants a laid
cell still at once, in the size clause's per-boundary cap; no clause is
in conflict with another.

## 4. `rest_trapped_gas_under_a_pool`

**Answer.** At the end there is no gas particle at all: the 52 427 q is
the cell world's gas in the well, not a bubble in the twin, and the
solver is asleep from tick 13. The bubble is trapped at tick 0 (one
request of a whole cell of air, split at the apply into two halves of
524 288), drives the well's water out (the well holds two cells of matter
in one), and once its cell holds no liquid its medium is itself and stage
13b gives it nothing; at tick 1, substep 8, the halves stand alone in
(8, 9) over the emptied well, the projection carries them down into the
well (G2P stores vel_y +298 557 and +338 362), and stage 15
(`stage_surface.gd`) converts them there, at the bottom of the pool,
because the well's own `fill_liquid` and the cell above it read under
`LIQ_MIN_Q` in that substep. The escaped air is credited to the well
cell; the world's gas pass then drains it through the pool to the
atmosphere down to the well's gas capacity, `max(room, R_MIN_Q) * tau`
= 52 427 for a cell full of water, which no clause traps. First tree
where gas stays: `65e9fc6` (the settle stage and the size rule wired in),
by another road (four quarter-cell gas particles stuck in the well for
good); from `43c6e87` (S19, S20) on, the road above.

### Where the gas is (measured)

`logs/d4.gd` (the test's own `_trapped(FAST)` and `_tick`, 24 ticks;
then two substeps run with the skip off and traced), on a copy of the
working tree; log `logs/d4_base_wtb.log`:

```
tick 0: well gas 0, ... gas particles 2   (2 x 524_288 of air in (8, 10); spawn request [168, air, KIND_GAS, 1_048_576])
tick 1: well gas 1045541, ... gas particles 0   world well [[air, OWNER_GAS, 1045541]]
tick 2: well gas 517019 ...                     world well [[air, gas, 517019], [water, liquid, 531555]], capacity 517019
tick 3: well gas 52427 ...                      world well [[air, gas, 52427], [water, liquid, 1048150]], capacity 52427
tick 12: substeps run 2 (skipped 10); tick 13 to 23: substeps run 0, denied 0, gas particles 0
TRACED substep 0 (skip off): verdict 0, jacobi flips 0, stores on gas particles: [], other stores 0
```

So: no gas particle from tick 1 on; the solver asleep from tick 13 (and
a substep forced with the skip off stores nothing and flips nothing); the
well's 52 427 is a world gas portion (owner gas) beside the water, equal
to the well's gas capacity as `GasField.capacity_of` gives it at every
tick from 3; no spawn request after tick 0.

### Why the bubble does not rise (measured, `logs/d4b.gd`, `logs/d4b_base.log`)

Tick 1, substep by substep, the two halves (index 64 shown; 65 alike),
with every store made on them and the cell fields of that substep:

| sub | cell after 14 | well fill_all / fill_liquid / leading | stores (stage: word old -> new) |
|---|---|---|---|
| 0 | (8, 10) | 2 097 152 / 1 048 576 / water | 13b: vel_y 0 -> -3272; 14: pos_y up |
| 1 to 4 | (8, 10) | the water leaving: 1 454 880 / 406 304 ... 1 111 231 / 62 655 / water | 13: vel_y blended; 13b: -3272 each substep; 14: up |
| 5, 6 | (8, 10) | 1 048 576 / 0 / **air** | 13 only (vel_y -64 277, -117 421); **no 13b store** |
| 7 | (8, 9) | (the gas has moved up; (8, 9) holds 1 038 141 of water) | 13: vel_y -173 548; 14 into (8, 9) |
| 8 | **(8, 10)** | this substep's stage 3: the well **0 / 0** (AIR), (8, 9) 1 048 576 of gas, **fill_liquid 0**, leading air | 13: vel_y **+298 557**; 14: down into the well; **15: amount 524 288 -> 0** |

- Stage 13b (`stage_buoyancy.gd`): the term is
  `GRAVITY * (rho_self - rho_amb) / max(...)` with `rho_amb` the density
  of the cell's leading substance (S19: the liquid where the cell holds
  any). It pushes -3272 a substep while the well holds water (subs 0 to
  4). From sub 5 the well holds no liquid, its leading substance is the
  air itself, the term is exactly 0 and nothing is stored (the
  majority's clause), so from there the gas moves with the grid alone.
- Stage 13 (G2P) and 14: the projection carries the gas up into (8, 9)
  at sub 7, and at sub 8, with the gas alone in (8, 9) (a FLUID cell by
  its fill) over a well that is now empty and AIR, the field falls into
  the well and the gas with it (+298 557).
- Stage 15 (`stage_surface.gd`, `run`): a gas particle converts when its
  cell's `fill_liquid` is under `LIQ_MIN_Q` and it is not `_covered`
  (the cell above open with `fill_liquid` under `LIQ_MIN_Q`). Both read
  this substep's stage 3, where the well is empty and (8, 9) holds gas
  only, so both halves convert in the well: escaped in cell (8, 10). That
  is the clause that leaves the gas there: the readback credits the
  escape to the well (tick 1: the world's well holds 1 045 541 of air).
- The rest is the cell world's: the well, full of water again, holds
  gas up to its capacity, `(max(room, R_MIN_Q) * tau) >> 20` (52 427 at
  the well's temperature), and the gas pass moves out only what is above
  it (517 019 at tick 2, 52 427 from tick 3).

### Since which tree (measured, `logs/d4_base_<tree>.log`)

| tree | well gas at tick 23 | gas particles at the end | solver |
|---|---|---|---|
| `84ef44e` (HEAD) | 0 | 0 (the bubble, one particle, rises and escapes by tick 3) | asleep from tick 14 |
| `65e9fc6` | **52 282** | **4** (4 x 262 144 of air in the well, leading substance air, fill_liquid 0, velocity 0) | substeps every tick to tick 22 |
| `43c6e87` | **52 428** | 0 | asleep from tick 14 |
| `f2d2e90` | **52 427** | 0 | asleep from tick 13 |
| `1ef7c17` | **52 427** | 0 | asleep from tick 13 |
| working tree | **52 427** | 0 | asleep from tick 13 |

On `65e9fc6` the well turns into a pocket of gas alone (the size rule
has split the whole-cell bubble into four quarters) whose leading
substance is the gas itself: 13b's term is 0 for each quarter, the
settle stage leaves gas out of its pairs (S4), and the full cell above
cannot fall into a full well, so the pocket stays for good (the trace of
two forced substeps: no store, no flip). From `43c6e87` (S19: the
liquid is the medium where the cell holds any) the gas is pushed while
water is in its cell, and the road is the one traced above.

### How wide (measured, the same script, variants on `calm_pool(16)`)

| scene | working tree | HEAD |
|---|---|---|
| a whole cell of air in the well (the test) | 52 427 stays | 0 |
| an eighth of air in the well | 0 from tick 3: the bubble (one particle, 131 072) is in (8, 9) at tick 1; the world's well shows 131 072 of air at tick 2 (not followed) and 0 from tick 3, no gas particle from tick 3 | 0 (escapes by tick 3) |
| a whole cell under a deeper pool (rows 5 to 9 laid full too) | **69 903 stays** from tick 12 (above the well's capacity of 52 427; not explained), no gas particle from tick 15, the solver asleep from tick 20, a build still made at every tick (denied 25) | 0 in the well, but 2 gas particles alive and a substep every tick at tick 23 (not followed) |

The probe's `motion:bubble` (scenario 4) is an eighth of steam
(131 072), painted at tick 3 into a pool already at rest: one particle
under `SIZE_MAX_Q`, which never empties the well of its water, so its
cell always has a liquid medium, 13b pushes it at every substep and it
rises and is credited at the surface. What differs in the failing test
is the size: a whole cell of gas in a one-cell well holds two cells of
matter, the water is expelled, and the gas loses its medium.

Inferred: the class is a bubble big enough to empty its cell of liquid
(a whole cell here) in a pocket under the pool; the surface conversion's
test, read on the substep's stage 3 fields while the particle's cell is
the one after stage 14, then lets it escape at the bottom, and the world
keeps the capacity share. Whether the conversion at the bottom is a
defect is the controller's to rule: stage 15's own words ("the
conversion happens in the cell the particle is in at the end of stage
14") are followed to the letter.

Where a remedy would have to act: in stage 15's surfaced test (an
empty pocket under liquid read as atmosphere) or in 13b's medium for a
gas-only cell under liquid; the world's capacity share of 52 427 is the
cell world's law and would remain unless the test's claim changes.

## What was not established

- Item 1: why the 16-column pool rests where 5, 6 and 9 columns do not
  (the Jacobi spectrum hardly depends on the width); and a map of which
  steps and starts fall into the cycle (only the cases in 1c were run).
  The HEAD and `65e9fc6` whole-cell runs are inferred to be the same
  2-cycle from their constant flip count; their `p` was not printed.
- Item 4: why the deeper pool leaves 69 903 in the well, above the
  well's capacity of 52 427, and why HEAD's deeper pool keeps two gas
  particles and a substep every tick at tick 23; the transient 131 072 of
  air in the well at tick 2 of the eighth's run. Not followed. The cell
  world's gas pass and the bridge's trap were read only as far as the
  capacity share; the reason no trap is made of the gas above capacity
  at ticks 1 and 2 was not traced (the gas pass drained it instead).
- Items 2 and 3 are fully accounted for in the runs; nothing open.

## Scratch, logs and processes

- Logs and scripts: `task-A7-diag1-logs/` (the driver scripts
  `d1a.gd`, `d1b.gd`, `d1c.gd`, `d1dump.gd`, `d23.gd`, `d23b.gd`,
  `d4.gd`, `d4b.gd`; the instrumenter `instrument.py`; the diffs
  `instrumentation_wt.diff`, `instrumentation_wtb.diff`; the Python
  replays `jemu.py`, `jemu2.py`, `eig.py`; the runners `run_1c.sh`,
  `one_1c.sh`; every log and dump named above).
- INVALID runs, not used: the first two bisect runs (my instrumentation
  named `s` in a function without it: a parse error), the first four
  tree runs of 1c (my runner passed the scene's arguments as one word: a
  script error at line 21 of `d1c.gd`), and the first `run_1c.sh` draft
  was never run. The first Python emulation in exact fractions was
  stopped (too slow) and redone in floating point.
- Processes stopped: four of my own background tasks, by TaskStop on
  their task ids (no shell signal command): `brtjbgr87` (the Python
  emulation), `bqv9njkts` (the two invalid bisect runs), `bxmul0i5s` and
  `btkylaqw7` (the invalid 1c tree runs). After each, a read-only listing
  filtered on the scratch path showed none of mine left. No `kill`,
  `pkill` or `killall` was run.
- No file under `src/`, `tests/` or `docs/` was edited; no git command
  that writes was run (only `git archive`, `git diff --stat`, `git log`,
  `git status`). No Godot crash report from this session in
  `~/Library/Logs/DiagnosticReports`.
- Scratch: `/private/tmp/claude-501/s/920716249564/scratchpad/a7diag1/`
  removed at the end (the working-tree copies `wt`, `wti`, `wtb` and the
  five exported trees).
