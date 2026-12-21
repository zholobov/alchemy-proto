# Task A8: the pressure solve judges its changed flag over the whole solve

Godot 4.8 (the common notes still say 4.6.2; 4.8 is right). You change one
source file, `src/liquids/twin/stage_jacobi.gd`, and two test files,
`tests/unit/test_liquid_pressure.gd` and `tests/unit/test_liquid_probes.gd`,
and add rows to `tests/COVERAGE.md`. No shader, no other source file, no
document under `docs/` (the controller amends the design text), no report
under `tests/perf/`. At the end the unit suite has no failing test.

## Why

The solver sleeps when a substep changed nothing: every store of a motion
value that differs from the one read sets `changed[flag]`, and the driver
skips substeps while the flag is clear (liquids design
`docs/superpowers/specs/2026-11-02-liquids-design.md`, 6.3 and 6.4). Stage 8
(`LiqJacobi`) sets the flag in each sweep where the cell's new pressure
differs from the one that sweep read.

The run of record of the settling redesign found pools that never sleep
though nothing in them moves: the integer relaxation falls into an exact
alternation between two pressure fields (in the measured pool 30 cells flip
between two values up to 11 quanta apart, every sweep). With the fixed even
count of sweeps (`JACOBI_ITERATIONS` 40) the solve ends on the field it
began with, no particle word is stored, the substep maps the state to
itself, and still the flag is set, by the sweeps alone, for ever. The note
with the trace: `.superpowers/sdd/2026-11-23-liquid-settling/task-A7-sleep-defect.md`
(read its sections "What happens" and "Remedy A"; skip the rest).

The owner decided on 2026-12-21: the flag is judged over the whole solve.
The rule, which is the law you build (the design's 6.4 will read so):

> Stage 8 sets the flag where a sweep, from the second on, stores a cell a
> pressure other than the one it overwrites, which is that cell's pressure
> two sweeps before; the first sweep overwrites the scratch buffer, reads
> nothing of it and sets nothing; on an odd count of sweeps the last sweep
> also sets the flag where it stores a pressure other than the one it read.
> With the flag clear the solve ended on the field it began with, whether
> every sweep reproduced the field or the sweeps alternated between two
> fields, and the substep mapped the state to itself; a solve that ends on
> another field sets it.

No pressure value changes: the sweep computes and stores exactly what it
did. Only which stores set the flag changes.

Why the rule is right (check it yourself; it is short). Call the field the
solve begins with p0 and the field sweep k (from 0) writes p(k+1). Sweep k
reads the buffer that holds p(k) and overwrites the buffer that holds
p(k-1) (for k = 0, the scratch buffer's old content). The flag stays clear
only if p(k+1) = p(k-1) for every k from 1. For an even count N that chain
gives p(N) = p(N-2) = ... = p0. For an odd count it gives p(N) = p1 and
p(N-1) = p0, and the last sweep's extra comparison p(N) = p(N-1) closes it:
p(N) = p0. So flag clear means the solve's result equals its start. The
other way round, a solve whose result differs from its start breaks one of
those equalities and sets the flag.

## The change to the source (the code is decided; do not redesign it)

In `LiqJacobi.run` the loop passes each sweep two more arguments, and
`_sweep` takes them and uses them in the one line that sets the flag:

```gdscript
	for k in range(iterations):
		_sweep(s, src, dst, k >= 1, k == iterations - 1 and iterations % 2 == 1)
```

```gdscript
static func _sweep(s: LiquidState, src: PackedInt32Array, dst: PackedInt32Array, against_over: bool, against_cur: bool) -> void:
```

```gdscript
			if (against_over and out != dst[c]) or (against_cur and out != cur):
				s.changed[s.flag] = 1
```

Nothing else in the code moves. This exact change was run on a copy of the
tree over the whole run of record (161 rows: 157 word for word as before,
the four that never slept now asleep, no end hash moved) and over the unit
suite (one test failing on its old pins, see below). Keep the code
byte-identical to those three hunks, so that run stands for the tree you
leave; comments are yours.

The comments that state the old rule must state the new one, as the law in
force and without history (no "before", "used to", "since the amendment"):
the header's passage from "The write is the one place besides
LiquidState.set_particle that sets the changed flag" to "which is what lets
a resting pool sleep", the sentence about the copy after an odd count if it
needs it, `run`'s and `_sweep`'s doc comments. Say what the two new
parameters mean at `_sweep`. Comment lines stay within the file's width
(the widest existing comment line is the measure; do not pass 80 columns).
The header's sentence about the stale pressure of a cell that is no longer
FLUID stays true under the new rule (sweep 0 writes its 0 and sets
nothing, sweep 1 writes 0 over the stale value and sets the flag; on a
count of 1 the last-sweep comparison sets it): say it as it now happens.

Grep `src/` and the two test files for other comments that state the old
per-sweep rule ("differs from the current", "the value it read", "a sweep
that writes") and bring any that describe stage 8's flag to the new rule.
List what you found and changed. Do not touch `src/shaders/`: the shader
takes the rule in the device tasks, with a parity test.

## The tests (write them first; see each fail or name the mutant that fails it)

A test in this project is a hand derivation: its comment says what the law
makes happen and why, its assertions are integer equalities, and its
"Break:" line names a change of the source the test catches. A value no
one can derive by hand (a hash, a substep of rest in a long run) is pinned
by replay and the comment says so in those words. Follow the conventions
of the file you add to (how tests are listed at the top, the result
dictionary, the message that prints every observed value).

In `tests/unit/test_liquid_pressure.gd`, three tests of the stage alone:

1. `jacobi_alternation_leaves_flag_clear`. Two FLUID cells of one
   substance side by side whose only contributing side is each other
   (a grid 2 wide and 1 high if the fixtures allow it, the grid's edge
   being a wall to `LiqWallZero.side_type`; otherwise two cells walled in),
   `div` 0, `p` two values more than `P_SETTLE_Q` apart, for instance 100
   and 40. By hand: each cell gathers one side, weight (inv + inv) / 2 =
   inv, so p_new = inv * p_other / inv = p_other, and the difference from
   its own value is outside the band, so every sweep swaps the two values.
   Assert, each from the same start: after `run(s, 1)` p is swapped and the
   flag is 1; after `run(s, 2)` p is the start and the flag is 0; after
   `run(s, 3)` p is swapped and the flag is 1; after
   `run(s, LiquidConstants.JACOBI_ITERATIONS)` p is the start and the flag
   is 0. Derive the gather's terms in the comment with the substance's
   real inv_rho. This test is RED on the present source (the even counts
   set the flag): show it.

2. `jacobi_change_in_first_sweep_sets_flag`. A field the first sweep
   changes and every later sweep holds: the simplest is a cell that is not
   FLUID and holds a stale pressure, beside a pool that is converged (or
   alone). By hand: sweep 0 writes that cell 0 and every other cell its own
   value; sweep 1 writes the same again over the start field, where the
   stale value still stands. Assert, each from the same start: after
   `run(s, 2)` the cell's p is 0 and the flag is 1; after `run(s, 40)` the
   same; and a second `run(s, 2)` on the result leaves the flag 0. This
   test passes on the present source too; its RED is a mutant (below).

3. `jacobi_first_sweep_reads_no_scratch`. A converged field (take one an
   existing test of the file already derives, so the derivation is cited
   and not repeated at length) with `p_next` set to other values in every
   cell before the run. Assert after `run(s, 2)` and after `run(s, 40)`:
   p as it was, flag 0. Passes on the present source; its RED is a mutant.

In `tests/unit/test_liquid_probes.gd`:

4. `twin_lone_tracer_pool_rests` is the one failing test of the suite, on
   its pins alone: with the change in place the suite printed "got rest
   80, hash 3189890036079805101, displaced 7, amount 44040192, live 336,
   above 0, row 10, counts [80, 12]; held hash 3189890036079805101, counts
   [92, 0]". Re-take its pins by replay on your tree (they must come out
   as those figures; if they do not, stop and hand back BLOCKED with what
   you got) and set the constants it reads (`TRACER_REST`, `TRACER_HASH`,
   `TRACER_ABOVE`; `TRACER_LIVE` stays 336). Rewrite its comment to the
   laws in force, without history: what the scene is, what happens in it
   as you see by replay (how far the tracer sinks, what is displaced, that
   the pool comes to rest at substep `TRACER_REST` with its solve
   alternating between two fields, see test 5), which figures are pinned
   by replay, and a "Break:" line that names the per-sweep comparison (the
   flag set where a sweep stores a pressure other than the one it read):
   under it the pool does not rest within `SCENE_LIMIT`. Check that Break
   line on a mutant. If other constants or comments in the file cite the
   old figures (138, the old hash, 2 particles above), bring them along
   and list them.

5. New, `twin_tracer_pool_solve_alternates_at_rest`: the same scene
   replayed to its rest, then stage 8 alone on the rest state. It pins
   that this pool is at rest on an alternating solve and not on a
   converged one, so test 4 exercises the rule. Assert: one sweep from the
   rest pressure gives a field that differs from it (pin by replay the
   count of cells that differ and the largest difference in quanta, and
   say so); two sweeps from the rest pressure give the rest pressure with
   the flag 0; `JACOBI_ITERATIONS` sweeps likewise. The stage needs its
   inputs as stage 8 had them in the last substep run (`div`, `inv_rho`,
   `type`, `p_air`): check that the state holds them after the substep
   (compare a sweep's result with the pressure the next whole substep's
   solve passes through, or read how the driver orders the stages); if it
   does not, bring the state to stage 8 by the driver's own stages and say
   in the report how. If the pool turns out to rest on a converged solve
   (one sweep reproduces the field), stop and hand back BLOCKED: then the
   controller's account of this test is wrong.

`tests/COVERAGE.md`: a row for each new test, in the place and form the
file uses for stage 8 and for the probe scenes; correct the tracer test's
row if it cites a figure you changed.

## Mutants (each on a copy of the tree outside the repository)

Your scratch directory: `/private/tmp/claude-501/s/920716249564/scratchpad/a8/`
(make it; remove the copies at the end, keep the logs in your log
directory). Run each mutant's focused tests through the main checkout's
`tests/godot_safe.sh` by absolute path. Each must fail the named test, and
you report the failing message:

- M1, the rule before: `out != cur` at every sweep. Fails 1 and 4 (4: no
  rest within the limit), and 5's two-sweep assertion.
- M2, the comparison starts a sweep late: `k >= 2`. Fails 2.
- M3, the comparison starts at the first sweep: `k >= 0`. Fails 3.
- M4, no last-sweep comparison on an odd count: pass `false`. Fails 1
  (`run(s, 1)` and `run(s, 3)` leave the flag clear on a swapped field).
- M5, the last-sweep comparison on every count: drop
  `and iterations % 2 == 1`. Fails 1 (the even counts set the flag).

If a mutant survives, the tests are short of the rule: add the assertion
that fails it, and say so.

## Gate

1. `godot --headless --import --path .` : exit 0, no error or warning line.
2. `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd`:
   the wrapper's last line says no script error; no warning line; 1031
   run, 1031 passed, 0 failed (1027 before, four new). Before your change
   the suite is 1027 run, 1026 passed, the one failing
   `twin_lone_tracer_pool_rests`.
3. `tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd`:
   11 run, 1 passed, 0 failed, 10 skipped, no script error.

Save the three logs. Give the unit suite's wall time.

Finally, show that the code of `stage_jacobi.gd` equals the copy the
record ran on, comments aside:
`/private/tmp/claude-501/s/920716249564/scratchpad/g1/src/liquids/twin/stage_jacobi.gd`
(read-only for you; do not run or change anything under `g1`). Strip
comment lines and blank lines from both and diff; the diff must be empty.
Put the command and its output in the report.

## Report

Report file: `.superpowers/sdd/2026-11-23-liquid-settling/task-A8-report.md`.
Logs: `.superpowers/sdd/2026-11-23-liquid-settling/task-A8-logs/`.
Contract and the rules for runs and processes: the common notes,
`.superpowers/sdd/2026-11-23-liquid-settling/task-A-dispatch-common.md`
(read it first, whole; its list of documents to read is replaced for you
by this brief: read the liquids design's 6.3 and 6.4 and nothing else of
the designs). You commit nothing.
