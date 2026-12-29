# The owner's answers of 2026-12-28 on round 2 of the pass-speed work

Asked by the controller on 2026-12-28 at about 19:40, with round 2's plan
(`docs/superpowers/plans/2026-12-28-pass-speed-round-2.md`, commit `b1e9039`).
Answered by the owner the same night; the clock read 23:32 when the answer was
taken up.

## The questions, as asked

1. Do you confirm round 2's plan, so that I start building it task by task with
   subagents on the branch `feature/pass-speed`, including the one new
   Conventions item in `CLAUDE.md` at its end?
2. Should I also add the final review's sentence for future writers of the world
   to `CLAUDE.md`? (Every write marks its cell; a property row is not changed
   while chunks sleep; `ChunkSleep.mark_all()` follows anything that breaks
   either.)
3. Should round 2 get one more task that makes the unit runner list a suite that
   fails to parse as failed, instead of leaving it out of `Total:`? I recommend
   yes.
4. Should I examine the painted sand block that never came to rest in my earlier
   scratch probe, and report before changing anything? I recommend yes, before
   the playtest.

## The answer, word for word

> yes to all four

## What each answer set in motion

1. Round 2's plan is confirmed. It is built task by task with subagents on
   `feature/pass-speed`; its Task 11 adds the one Conventions item whose text
   the plan carries. Nothing is pushed, and nothing is merged into
   `experiment/blocky-grid` without a further word: whether round 2 goes into
   the build of the playtest of 2027-01-03 is asked when its gates are green,
   with the measured figures.
2. The sentence was added to `CLAUDE.md` the same night, as an item of its
   Conventions behind the item on W1 to W4. The final review's wording was "a
   writer marks the chunk of each cell it writes, a props row is not assigned
   under a live sleeper, and `mark_all()` follows anything that breaks either"
   (round 1's `final-review.md`, Important 5, in the archive under
   `docs/superpowers/sdd-records/2026-12-28-pass-speed/`). The item as written
   also names what holds each half today: `ChunkSleep.mark_cell`, rule W4's
   strict reading, and the guard
   `guard_props_columns_written_by_cell_props_alone`.
3. The plan gained Task 12, "The unit runner lists a suite that does not load",
   placed last so that the totals the plan pins for Tasks 1 to 11 stand. The
   integration runner already lists such a script as failed
   (`tests/integration/run_integration_tests.gd:115-128`), so the task changes
   the unit runner alone.
4. The controller examines the sand block in a scratch copy and reports to the
   owner before anything is changed. It is not a task of the plan.

## What was not asked and stays open

- Whether round 2 goes into the playtest build (asked when its gates are green).
- The ideas that change a result (a band on the gas kind, a heat threshold,
  pooling's trigger, fewer advection substeps): the owner's, recommended for
  after the playtest.
