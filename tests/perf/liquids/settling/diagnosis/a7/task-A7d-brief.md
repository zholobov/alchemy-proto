# Task A7d: nine unit tests whose claims the new laws moved are derived again

You change test files only. Nothing under `src/` changes, and no other
test's expected value changes. At the end the unit suite has exactly one
failing test, `twin_lone_tracer_pool_rests`, which you do not touch: it
waits for a decision that is not yours or mine.

## Why

The liquid solver got a settle stage and a size rule, then six more laws
(the documents under `docs/superpowers/specs/`:
`2026-11-02-liquids-design.md` is "liquids",
`2026-11-23-liquid-settling-design.md` "the design",
`2026-12-14-liquid-settling-amendment-1-design.md` "the amendment"). Ten
unit tests still fail. They are not stale pins: each makes a claim, derived
by hand under the laws before, that the tree no longer meets. Two diagnosis
seats traced every one to the clause that moved it:

- `.superpowers/sdd/2026-11-23-liquid-settling/task-A7-diag1-report.md`
  (items 2, 3, 4: the two `bound_*` tests and the trapped gas);
- `.superpowers/sdd/2026-11-23-liquid-settling/task-A7-diag2-report.md`
  (items 1 to 6).

Read the item of each test before you touch it; the scripts that showed
each mechanism are in `task-A7-diag1-logs/` and `task-A7-diag2-logs/`
beside the reports, and you may reuse them on scratch copies.

A test in this project is a hand derivation: its comment says what the
laws make happen and why, its assertion is an integer equality, and its
"Break:" line names a change of the source that the test catches. A value
no one can derive by hand (a hash, a tick of rest in a long run) is pinned
by replay and the comment says so in those words. A test whose scene no
longer exercises the clause it was written for tests nothing, however
green; that is why four of these get their scene changed instead of their
numbers.

## The nine, and what is ruled for each

For every one: the test keeps its name and the subject its comment and
"Break:" line give it. Derive the new claim by hand in the comment, from
the clauses the diagnosis names; pin by replay only what cannot be
derived, and say which values those are.

`tests/unit/test_liquid_portion_bound.gd`

1. `bound_sealed_cell_over_the_bound_keeps_the_books`
2. `bound_dense_cell_shares_past_63_bits`

   Subjects: the books and the mirror law of a cell laid over the bound;
   shares past 63 bits. Both stay asserted at every tick the test runs.
   What moved: the claim that the cell is still at ticks 2 and 3. The size
   clause (design 6.11) splits a particle above `SIZE_MAX_Q`, at most
   `SPLIT_BELOW - 1` = 3 a cell a boundary, and every split wakes the
   solver. Derive by hand how many splits the laid cell needs and from
   which tick it is still; the diagnosis measured still from tick 33 with
   136 particles for water and from tick 32 with 132 for the dense
   substance, and your derivation has to give both figures and say why
   they differ. Then assert stillness from the derived tick. If running
   that many ticks adds more than a few seconds to the suite, assert at
   the ticks the test already runs the derived live count of each tick
   instead, and say in your report which form you chose and what the
   longer run would have cost.

`tests/unit/test_liquid_bridge_rest.gd`

3. `rest_trapped_gas_under_a_pool`

   Subject: the displacement (liquids 7.4 step 2): gas in a cell the merge
   closes, with no way out, is trapped as a bubble, and the three runs
   stay alike. Still exercised. What moved is what becomes of the bubble
   (diagnosis 1, item 4): it drives the well's water out, loses its medium,
   is carried back down into the emptied well and converts there by stage
   15's rule; the escape is credited to the well's cell, and the cell
   world's gas pass then leaves the well its gas capacity. Re-word the
   comment to that, each step with its clause. "No gas left in the well"
   becomes: the well's gas equals the cell's capacity as the cell world's
   own function gives it, with the figure derived by hand in the comment;
   the solver holds no gas particle at the end; the build of the escape's
   tick brings the escaped entry. The ticks stay pinned by replay.

4. `rest_water_laid_on_mercury_three_ways`

   Subject: the bridge's walks through a cell's second liquid portion.
   No cell holds two liquids any more, so the break is not exercised.
   Re-lay the scene with the floor row's mercury at 4 eighths, as
   diagnosis 2 ran it on a copy (7 cells with two liquids from tick 11).
   Derive what can be derived (which cells hold two liquids and why, why
   no build is made in the quiet ticks, which clause alone denies the
   tail); pin the rest of the row by replay.

5. `rest_refused_portion_is_built_at_every_tick`
6. `rest_carried_portion_is_built_until_it_enters`
7. `rest_fifth_substance_three_ways`

   Subjects: clause 3 alone, clause 2 alone, the fifth key's overflow
   entry. The level law (design 6.10) now moves part of the tested cell's
   liquid into the empty floor cells beside it, so the clause under test
   never acts alone (or, for the fifth key, the five keys part). Wall the
   cells beside the tested cell, as diagnosis 2 did on a copy; with the
   walls every figure of each claim stands as written. The comment gains
   the reason for the walls. Check the one figure diagnosis 2 did not read
   for the fifth key (the density and carrier mass in its message).

`tests/unit/test_liquid_pool.gd`

8. `pool_tail_waits_tick_after_tick`

   Subject: the canonical order of the waiting tail. The mend (design
   6.11) joins the scene's slivers at the first apply and frees the pool.
   Lay the particles at `SIZE_MIN_Q` and the paints at `SIZE_MIN_Q` and
   above, as diagnosis 2's second run did, so that the merge joins one
   pair of the crowded cell at each apply, which is what the test's words
   say frees one slot a tick. Derive the rows again by hand.

`tests/unit/test_liquid_scenarios.gd`

9. `scenario_4_bubble_to_atmosphere`

   Subject: the bubble's path and that it carries the trap's energy to the
   surface unchanged; all of that still holds. What moved is the derived
   "no SET_ENERGY edit in ticks 3 to 7": the bubble's volume now lifts
   water into the air row, and the bridge's own rule (liquids 7.4 step 1)
   sends an edit on each cell that holds liquid beside gas. Replace the
   claim by the rule: every SET_ENERGY edit of those ticks is on a cell
   that holds liquid beside gas and carries that cell's liquid energy
   share as the cell world's function gives it; none is on the bubble;
   the bubble's energy is unchanged. The count of edits is pinned by
   replay.

## Each break line still bites

For every test whose scene you change (4 to 8), and for 3, show that the
change of source its "Break:" line names still fails the test: make that
one change on a scratch copy of the tree, run the test there, and record
the failing line. A break line that no longer fails its test is a finding
to report, not something to re-word away.

## What you leave alone

- `twin_lone_tracer_pool_rests`: untouched, expected to fail.
- Every other test and every pin. If one of your scene changes moves
  another test's value, stop and report it.
- `src/`, `docs/`, `project.godot`, `tests/COVERAGE.md`.
- No commit, no stash, no checkout. The controller snapshots and commits.

## How to work

- Read
  `.superpowers/sdd/2026-11-23-liquid-settling/task-A-dispatch-common.md`
  for the rules of every seat (the engine is Godot 4.8, not the 4.6.2 it
  says).
- A scratch copy lives under
  `/private/tmp/claude-501/s/920716249564/scratchpad/a7d/` (copy `src`,
  `tests`, `data`, `tools`, `project.godot`, `export_presets.cfg`; then
  `godot --headless --import --path <copy>` once) and is removed at the
  end. Run a copy's scripts with the main checkout's wrapper by absolute
  path.
- At most two Godot processes at once. Every run under a time limit.
- Gate, on the main tree, when the nine are done:
  `godot --headless --import --path .`, then
  `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd`
  (expected: one failing test, the tracer pool; no script error; no
  warning), then
  `tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd`
  (expected as before: 11 run, 1 passed, 10 skipped).

## Report

`.superpowers/sdd/2026-11-23-liquid-settling/task-A7d-report.md`, written
with the Write or Edit tool and saved as each test is done; logs and
mutant diffs under `task-A7d-logs/` beside it. For each test: what the
claim is now, which of its values are derived and which pinned by replay,
the mutant and its failing line. Then the gate's three results with the
suite's totals and wall time.

Reply with ONLY, in under 20 lines: a status (DONE, DONE_WITH_CONCERNS,
BLOCKED or NEEDS_CONTEXT); the suite's totals and the names still failing;
any break line that no longer bites; any value of another test that moved;
concerns; the report path; "Processes stopped:" with each exact command or
task, or "none".
