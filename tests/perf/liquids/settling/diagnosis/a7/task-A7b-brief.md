# Task A7, part b: the floors, the replay pins, and both gates clean

Task A7 of the amendment plan is done in three parts, one seat after another
(ruling R257). Part a (done before you) re-derived the hand-derived tests the
laws moved and fixed a wording list. You are part b. Part c writes the
report. Nothing is committed by any part: the controller commits once, after
the review.

Your requirements are three files, in this order:

1. `.superpowers/sdd/2026-11-23-liquid-settling/task-A7-brief.md`: **Steps 1,
   3 and 4**. In Step 3 the class "a hand derivation whose law changed" was
   part a's and is done; the classes "a replay pin" and the sentences from
   "The reduced scenes of Task 14 ..." to the step's end are yours. Step 2
   (the report) is part c's. Step 5 (the commit) is the controller's.
2. `.superpowers/sdd/2026-11-23-liquid-settling/task-A7-carried.md`,
   **section B, every bullet**. Sections A and C were part a's; D is part c's.
3. The settling plan's Task 14, Step 8, for the method and the list of what
   is pinned by replay: `docs/superpowers/plans/2026-11-23-liquid-settling.md`,
   the line beginning "- [ ] **Step 8: Re-derive the pins". Read that one
   step, not the plan.

## Scope, exactly

Yours:

- **Step 1, the floors.** `tests/perf/liquids/settling/settling_gates.gd`'s
  counted floors take the record's counts where they are at or above the
  design's, each with the design's floor beside it in its comment; the tests
  in `tests/unit/test_settling_gates.gd` follow. The record's counts are in
  `tests/perf/liquids/settling/logs/record/gates.log` (read them there; the
  table in `task-A6-handover.md`, "The gates, by figure", lists them beside
  the design's floors). After the floors change, run the gate pass again over
  the record into a new file, leaving `gates.log` as the run's own:
  `timeout 600 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --gates=tests/perf/liquids/settling/logs/record < /dev/null > tests/perf/liquids/settling/logs/record/gates_floors.log 2>&1`.
  Every line of it must read PASS; a line that does not is a floor set above
  the record and is yours to find.
- **Step 3, the replay pins.** Every unit test still failing when you start
  is a replay pin or one of the two tests of C17; anything else is a defect
  to stop on (hand back BLOCKED with the name and the values). A replay pin
  is re-taken from the replay's own printed figure, with the replay run
  twice and with the skip on and off; none is typed by hand and none is
  copied from a report or from these notes. Where two runs of one replay
  disagree, or the skip moves a figure it should not, stop and hand back.
- **The reduced scenes' pins**, thirteen scenes, all unset today (carried B
  lists them). After your work no scene has an unset pin and no scene passes
  silently on an unset one; the report lists each scene's pins.
- **The two tests of C17**, in amendment 8.6's words
  (`docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md`,
  section 8.6): `tick_light_bed_under_pool_comes_to_rest` reads "every floor
  cell holds a cell to the dead band" (at least `FRAC_ONE - SHARE_MIN_Q + 1`);
  `tick_light_pile_under_water_rises` reads the end 8.6 describes, its
  figures by replay. If the tree's end is not the end 8.6 describes (the
  water in the well, ash on the dry ledges at rest as powder, what stays over
  water afloat), stop and hand back: do not word the test to whatever the
  run gives.
- **Scenario 2's unit scene reads C12's clause** (amendment 8.1) and the two
  game scenes' windows are C13's (8.2); `twin_mercury_sinks` and the other
  "claims that change" of the settling plan's Step 8 are read against the
  tree: each either already holds (say so, with the test's name) or is yours.
- **`tests/perf/liquids/eruption_probe.gd`, its recorded integers.** Its
  header states what the probe shows, in integers, as the laws stood before
  S19. Run it (`timeout 120 godot --path . --headless --script tests/perf/liquids/eruption_probe.gd < /dev/null`,
  twice) and bring the header to what it prints now, saying that S19 cured
  it (amendment 5.1); keep the account of the chain as history, marked as
  what the laws before S19 did. No line of the probe's code changes unless
  its printed row cannot be explained without it; then say why.
- **Step 4, both gates clean**: the import with no error or warning line;
  the unit suite all passing with the wrapper saying no script error and no
  analyzer warning; the integration runner headless 11 run, 1 passed, 10
  skipped. The suite's count and wall time (two whole runs) beside Task 14's
  Step 1 (955 tests; 184 and 199 s) and beside the tree before you (1026
  tests and the tests part a added; `task-A6-logs/step1_unit.log` has its
  time). **More than 30 s added to the whole suite goes to the controller**:
  say so in your hand-back with the slowest new tests and their times; do
  not drop a fact to save time on your own.

Not yours:

- Anything under `src/`. A replay pin moves a test, never the law. If you
  believe a law is wrong, hand back BLOCKED.
- The hand derivations part a finished (do not re-take them by a run).
- Both `REPORT.md` files, `tests/COVERAGE.md` (except following a rename),
  `project.godot`, the shaders, `docs/`, the logs under
  `tests/perf/liquids/settling/logs/` other than the new `gates_floors.log`.

## What the brief cannot know

- **The engine is Godot 4.8** (the common notes still say 4.6.2).
- **The common notes' sentence "do not ... re-take a replay pin" is lifted
  for this task**: re-taking them, by the method above, is the task.
- **The laws are measured and stand.** The run of record on this tree passed
  every gate (109 of 109; `task-A6-handover.md`). The replays you pin are of
  the same twin.
- **Which rule moved which group of pins** is wanted in the commit message
  (the controller writes it from your report): for each group of re-taken
  pins say which rule moved it. The groups known so far: Task 14's wire-in
  (the correction and the push on liquids gone; the settle stage in the
  substep; the size rule on), S20 (carried B's first bullet), S21 with S22
  and S24 (`LAID_HASH`), S19, S25. `task-14-report.md`, the reports of A1 to
  A5 (`task-A1-report.md` ... `task-A5-report.md`, `task-A5-fix1-report.md`)
  and `a6-step1-classes.md` say which test each task left failing and why.
- **How the suites print a replay's figure** differs by suite; the test
  files' own headers say (several print the figure in the failure message,
  some have a printing helper). `task-14-report.md` describes what Task 14
  found. Keep each suite's own way; add no new printing mechanism unless a
  suite has none, and then say so.
- **Part a's hand-back**: `task-A7a-report.md` (what it changed, the failing
  names it left, any state pack it added to). Your dispatch names the file
  of failing names you start from.

## Your gate

Step 4 above, whole: nothing failing, nothing skipped that ran before, no
warning, no script error, the integration runner as at the base, and
`gates_floors.log` all PASS.

## Report

`.superpowers/sdd/2026-11-23-liquid-settling/task-A7b-report.md`; logs under
`task-A7b-logs/`. Beyond the common notes' contract, the report has: the
floors, old and new, each beside the design's and the record's count; a
table of every re-taken pin (suite, test, constant or figure, old value, new
value, the rule that moved it, the two runs and the skip on and off that
gave it); each reduced scene's pins; the two tests of C17 with the end the
replay showed; the eruption probe's printed rows before (from its header)
and now; the suite's count and wall times; anything you found that is not
of the three classes.
