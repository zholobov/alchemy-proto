# Review of task A7 (parts a, b and d): the tests and comments brought to the laws in force

You review. You change nothing in the repository. You give two verdicts,
spec compliance and quality, and a list of findings, each with a severity
(Critical, Important, Minor), a file and line, and what you ran or read
that shows it.

## What was done, and by whom

The liquid solver got a settle stage, a size rule and six more laws
(amendment 1). Task A7 brings the test suite and the comments to them.
It was done by three seats, one after another:

- **A7a** (hand derivations and wording): brief `task-A7a-brief.md`, report
  `task-A7a-report.md`.
- **A7b** (replay pins, the gates' floors, thirteen scene pins, two
  re-worded tests): brief `task-A7b-brief.md`, report `task-A7b-report.md`.
  It handed back blocked on ten tests whose claims the tree contradicts
  (its section 7).
- Two diagnosis seats traced those ten (`task-A7-diag1-report.md`,
  `task-A7-diag2-report.md`), the controller ruled on each, and **A7d**
  carried the rulings out for nine: brief `task-A7d-brief.md`, report
  `task-A7d-report.md` (with a "Fix round 2" section).

All under `.superpowers/sdd/2026-11-23-liquid-settling/`. The task's own
text is `task-A7-brief.md` with `task-A7-carried.md` (what earlier reviews
left for A7). The design documents are under `docs/superpowers/specs/`
(`2026-11-02-liquids-design.md`, `2026-11-23-liquid-settling-design.md`,
`2026-12-14-liquid-settling-amendment-1-design.md`).

## The diff

`.superpowers/sdd/2026-11-23-liquid-settling/review-A7-package.txt`: the
commit list, the stat and the full diff with context, from the snapshot
before A7 to the one after A7d's second round (32 files, about 6500
lines; read it in parts). The working tree is that end state.

## What is settled and is not a finding

- `twin_lone_tracer_pool_rests` fails, alone in the suite. It shows a
  defect of the pressure solve's sleep verdict that the owner will decide
  on; no seat was to touch it. Do not review it and do not propose its
  fix.
- `tests/COVERAGE.md` has no row for six of the re-derived tests; they
  never had one, and a later task owns new rows.
- The written report of the measurements (`REPORT.md`) is a later part and
  is not in this diff.
- `project.godot` is not in this diff and is the owner's.

## What to check

**Spec compliance.** Against `task-A7-brief.md`, `task-A7-carried.md` and
the three seats' briefs: is each thing asked for done, and is anything
done that was not asked for? In particular:

1. Under `src/` the diff may hold comment changes and two assert messages
   in `stage_jacobi.gd`, nothing else. Check every hunk.
2. No expected value changed without a stated reason. For a pin re-taken
   by replay, the seat's report names the law that moved it; for a hand
   derivation, the comment derives the new value. Sample at least eight
   changed values across different files and check each against its
   stated reason; report any value that changed with no reason you can
   find.
3. The gates' floors in `tests/perf/liquids/settling/settling_gates.gd`
   and their test: against what A7b's brief asks, and against
   `tests/perf/liquids/settling/logs/record/gates.log` (the record) and
   `gates_floors.log` (the record read again under the new floors).
4. The nine re-derived or re-laid tests of A7d: does each still test the
   subject its comment and "Break:" line give it? The report lists the
   mutant run for each; judge whether the mutant is the change the line
   names.

**Derivations, by your own hand.** A test here is a hand derivation with
an integer equality. Re-derive, from the source and the design and without
leaning on the test's comment:

5. One WHOLE row of `apply_states_run_on_the_twin`
   (`tests/integration/liquids/liquid_apply_states.gd`, its unit test in
   `tests/unit/`): choose a row A7a changed.
6. Three of these four: the tick from which the sealed water cell is still
   and its final particle count (`bound_sealed_cell_over_the_bound_keeps_the_books`);
   the well's gas capacity in `rest_trapped_gas_under_a_pool`; the
   bubble's energy after the edit of tick 6 in
   `scenario_4_bubble_to_atmosphere`; the rows of
   `pool_tail_waits_tick_after_tick`.

Say for each what you got and whether it equals the test's figure.

**Quality.** Comments that say what the code or the test does now, with no
history of how it got there; no `@warning_ignore`; names that fit what the
test now holds; nothing left half-renamed; a test's message that says what
it expected. Wording that claims more than the test shows is a finding.

## How to work

- Read `.superpowers/sdd/2026-11-23-liquid-settling/task-A-dispatch-common.md`
  for the rules of every seat (the engine is Godot 4.8). The parts on
  commits do not apply to you.
- You may run tests. The whole unit suite takes about 260 seconds and was
  run by the controller on this tree (1027 run, 1026 passed, the one
  named above failing; integration 11 run, 1 passed, 10 skipped); run
  single suites or a focused runner where a check needs it
  (`task-A7b-logs/focused.gd.txt` is an example). A mutant or any other
  change lives on a scratch copy under
  `/private/tmp/claude-501/s/920716249564/scratchpad/a7review/`, removed
  at the end.
- At most two Godot processes at once; every run under `-d` through
  `tests/godot_safe.sh`, with a time limit.

## Report

`.superpowers/sdd/2026-11-23-liquid-settling/review-A7-report.md`, written
with the Write or Edit tool as you go: the two verdicts first, then the
findings (most severe first), then for each check above what you did and
what you found, the derivations in full.

Reply with ONLY, in under 25 lines: spec compliance (compliant, or not
with the count of findings by severity); quality (approved, or not);
each Critical and Important finding in one line with its file and line;
the count of Minors; which derivations you made and whether each agreed;
the report path; "Processes stopped:" with each exact command or task, or
"none".
