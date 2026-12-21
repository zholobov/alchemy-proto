# A pool that holds still and never sleeps: the pressure solve's cycle

Found 2026-12-20 in task A7 (the unit test `twin_lone_tracer_pool_rests`),
traced by diagnosis 1 (`task-A7-diag1-report.md`, item 1), and tried
against a remedy by the controller on scratch copies
(`task-A7-remedy-logs/`). Nothing here is in the repository's source; the
test stays failing until the owner decides.

## What happens

A pool of water, six columns by seven rows, with one eighth of a cell of
mercury sunk to the floor. From substep 77 no particle word is stored: no
position, no velocity, no amount, no credit. Yet the solver never sleeps
in 6000 substeps.

The changed flag is set by stage 8 alone. The integer Jacobi sweep
(`src/liquids/twin/stage_jacobi.gd`) is in an exact cycle of period 2: at
every one of the 40 sweeps of every substep the same 30 cells (rows 6 to
10) flip between the same two pressures, a checkerboard, up to 11 quanta
apart. Forty is even, so `p` ends each substep exactly where it began; the
state hash stands (3189890036079805101) while the flag reads "changed".

Why the sweep cannot leave it: the checkerboard is the slowest mode of the
Jacobi relaxation (its factor a sweep is -0.987 for this pool, a decay of
1.3 percent), and on a swing of 5 quanta that decay is 0.07 of a quantum,
under the one quantum the integer division drops. The stopping rule's dead
band (`P_SETTLE_Q` = 1, liquids design 6.3) holds a cell only within one
quantum of its value and cannot hold a swing of 3 to 22. The integer sweep
has true fixed points right beside the cycle (the mean of the two states is
one); the cycle is a state the run's history left `p` in.

## Since when

| tree | the same scene |
|---|---|
| `84ef44e` (HEAD, before the settle stage) | rests at substep 138 |
| `65e9fc6` (settle stage wired) | rests at 81 |
| `43c6e87` (+ S19, S20) | rests at 81 |
| `f2d2e90` (+ S21, S22, S24) | rests at 124 |
| `1ef7c17` (+ S25) | never (6000 substeps) |
| working tree | never |

S25 is the trigger and not the cause. Before S25 a lone eighth of mercury
in a cell of water weighed as water (R24), so the solve never saw a heavy
cell. With S25 the floor cell's `inv_rho` steps from 65 536 to 54 827 on a
field that was exactly converged, and the next substep's sweeps fall into
the cycle.

The lock itself is older than the amendment: on HEAD and on `65e9fc6` a
whole cell of mercury on the floor of the same pool, from the same
hydrostatic field, is awake to the end in the same way (1680 flips a
substep, no particle store).

## How wide

Hand-laid pools at rest, 2400 substeps each, on the tree as it is
(`task-A7-remedy-logs/w1_compare_three.txt`):

- never rest: 6x7, 6x5, 5x7 and 9x7 with an eighth of mercury on the
  floor; 6x7 and 24x10 with a quarter; 9x12 with a whole cell; 6x7 started
  from the cycle's own field;
- rest: pools 2, 3 and 4 rows deep; 16x7 and 16x12 with an eighth (why
  these rest where 9 columns do not is not explained); a grain of sand; an
  eighth of oil at the surface; the same pool from a zero field.

So it is a class: a pool about five rows deep or more whose converged
pressure meets a step in one cell's density about the size of an eighth of
mercury.

## In the run of record

The record holds it. Four of its sink scenes end six ticks after the
tracer arrives with no particle moving, no velocity other than 0, and never
asleep: `sink:mercury_in_water`, `sink:cell_of_mercury_in_water`,
`sink:mercury_in_acid`, `sink:mercury_in_oil`. No gate reads sleep in the
sink set (K9 reads the passage), which is how all 109 gate lines passed.

## The remedy tried

The liquids design's 6.4 gives the principle: "a substep is a pure function
of the state, and a state the substep mapped to itself is mapped to itself
again". The flag as built is stricter than that for the pressure: it is set
by any sweep that stores a cell a value other than the one it read, though
the pressure between substeps is only what the last sweep leaves.

- **Remedy A.** From the second sweep on, a sweep sets the flag where it
  stores a value other than the one it overwrites (the value of two sweeps
  before); on an odd count the last sweep also sets it where the value
  differs from the one it read. Clear flag means: `p` after the solve is
  `p` before it, the solve being in a cycle of period 1 or 2.
  (`task-A7-remedy-logs/remedy_a.diff`, three changed lines.)
- **Remedy B.** The flag is set where `p` after the solve differs from `p`
  before it. This is 6.4's sentence read literally, and covers any period
  that divides the sweep count. (`remedy_b.diff`.)

Neither changes any value the solver computes. Each only lets a state that
the substep maps to itself count as one.

What was run, on scratch copies of the working tree with that one file
changed:

| run | the tree as it is | remedy A | remedy B |
|---|---|---|---|
| unit suite (before the fix round), 1027 tests | 1017 pass | 1017 pass, the same ten names failing | the same |
| `twin_lone_tracer_pool_rests` | never rests | rests at substep 80 on the same hash; fails on its old pin alone | the same |
| unit suite as it now stands (after the nine re-derivations), 1027 tests | 1026 pass; the one failing is `twin_lone_tracer_pool_rests` (never rests) | 1026 pass; the same test fails on its old pins alone (rests at substep 80, hash 3189890036079805101) | not run |
| the 18 hand-laid pools | 8 never rest | all 18 rest, the 8 at substeps 1 to 23; every end hash equal to the tree's | the same substeps and hashes as A |
| the whole run of record (47 jobs: 38 in one queue, 9 run before it) | 161 rows | 157 rows equal, 4 now sleep, no end hash differs, 109 of 109 gates | not run |

The whole record on remedy A (`task-A7-remedy-logs/record_a/`: the
record's 47 jobs, 38 in one queue and the nine never-asleep jobs run
before it on the same copy, their logs kept; every one ended with status
0, no script error; compared in `record_a_compare.txt`): all 161 rows
came back. 157 are the record's
rows word for word but for the time field. The other four are the mercury
sink scenes, which differ in three fields only: they now sleep (first
sleep at ticks 46, 46, 63 and 103 where the record has -1), so they run 4
ticks fewer and the tracer is watched in fewer pair phases (the first
figure of the row's "watch"). No end hash differs in any
row, no table line differs in any job log, and the gates read on the
remedy run are 109 lines, all passing, each word for word the record's
line under the same floors.

Remedy A does not explain everything that is awake in the record: the
boxes `width:64:Oil`, `width:90:Oil`, `width:90:Acid` and `width:33:Oil`
and the tracer `sink:oil_in_water` come out equal to the record under it.
Diagnosis 3 traced those (`task-A7-diag3-report.md`): three only ran out
of their set's cap (asleep at ticks 968, 851 and 208 when run on), and two
show a second, separate cause, a floor particle pumped over a cell face
and back at a film's front, which ends after a thousand ticks in
`width:33:Oil` and never in `width:90:Oil`. The remedy here does not touch
that one and nothing was tried against it.

## What adopting it would take

- The twin: the three lines of remedy A (or B's four), with unit tests of
  the flag written first: a solve in a period-2 cycle leaves it clear, a
  solve that ends on another field sets it, an odd count behaves as now.
  `twin_lone_tracer_pool_rests` gets its pin (rest at substep 80).
- The design: one amended sentence in liquids 6.4 (what "stored a pressure
  different from the one it read" means for stage 8) and a line in 6.3.
- The device (Tasks 15 on): for A, the sweep's shader already binds both
  pressure buffers read-write, so it reads the word it is about to
  overwrite: one more read a cell, no new buffer, no new dispatch. For B, a
  third pressure buffer and one copy dispatch a substep.
- The record: the run on the remedy copy stands as the record for the
  remedy tree, since it ran the tree's source with that one file changed;
  four rows change, in their sleep fields alone.

## Draft of the amended wording (remedy A), for the owner to accept or change

Liquids design 6.4, after the sentence that lists what sets the flag ("...
a position, a carry, a velocity, a face, a pressure, a fill, a kind or an
amount"):

> For the pressure, the value read is the one the solve began with. Stage 8
> sets the flag where a sweep, from the second on, stores a cell a pressure
> other than the one it overwrites, which is that cell's pressure two
> sweeps before; on an odd count of sweeps the last sweep also sets it
> where it stores a pressure other than the one it read. A solve that ends
> on the field it began with leaves the flag clear, whether every sweep
> reproduced the field or the sweeps alternated between two fields: the
> substep mapped the state to itself.

Liquids design 6.3, after "a converged solve therefore reproduces itself
exactly and is a fixed point":

> The integer sweep can also hold an exact alternation between two fields
> a few quanta apart: the checkerboard is the relaxation's slowest mode,
> and where its decay in one sweep is less than the quantum the division
> drops, the dead band does not end it. With an even count of sweeps such a
> solve ends on the field it began with, and section 6.4 counts it as
> unchanged.

For remedy B the first passage reads instead: "For the pressure, stage 8
sets the flag where the solve leaves a cell a pressure other than the one
the solve began with."

## Not established

- Why a 16-column pool rests where 5, 6 and 9 columns do not.
- Whether a cycle of a period other than 2 can arise (none was seen; A and
  B agreed on every run made of both).
