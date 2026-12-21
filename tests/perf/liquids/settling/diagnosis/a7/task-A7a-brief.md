# Task A7, part a: the hand derivations the laws moved, and the wording list

Task A7 of the amendment plan is done in three parts, one seat after another
(ruling R257). You are part a. Part b re-takes the replay pins and sets the
floors; part c writes the report. Nothing is committed by any part: the
controller commits once, after the review.

Your requirements are two files, in this order:

1. `.superpowers/sdd/2026-11-23-liquid-settling/task-A7-brief.md`, Step 3:
   the class "a hand derivation whose law changed (re-derived in its
   comment)". Only that class is yours. Steps 1, 2, 4's last sentence and 5
   are not yours.
2. `.superpowers/sdd/2026-11-23-liquid-settling/task-A7-carried.md`,
   **sections A and C, every item**. Section B (the replay pins and the
   reduced scenes' pins) is part b's and section D is part c's: change none
   of what they name.

## Scope, exactly

Yours:

- Carried A.1 to A.5: the five failing hand-derivation tests
  (`apply_states_run_on_the_twin`, `apply_merge_wakes_solver`,
  `particle_states_buoyancy_values`, `edge_states_stand_at_their_edges`,
  `edge_states_twin_values_particles`). Each is derived by hand in the test's
  comment from the laws as the source now writes them, and only then run. No
  expected value comes from a run. Where a derivation and a run disagree,
  find which is wrong before changing either; if the source is wrong, stop
  and hand back BLOCKED with the specifics.
- Carried A.6: the new hand test of the merge's partner search (seen red
  first: write it, run it against a mutant of the clause it pins, keep the
  log).
- Carried A.7: the derivation of 43 in `settle_eruption_rows_stay_under_the_cap`
  (the comment only; that scene's replay pins are part b's).
- Carried C: every item. Comments, names and messages only; no arithmetic
  under `src/` moves. After your work, a diff of `src/` with comments and
  blank lines stripped changes only assert messages and removes
  `still_column`'s unused argument wherever that helper lives; show that
  check in the report.

Not yours (leave failing or unset as you find them):

- Every replay pin: the tests carried B names, the other replay pins among
  the 62 failing names, the thirteen reduced scenes' pins, the two tests of
  C17 (`tick_light_bed_under_pool_comes_to_rest`,
  `tick_light_pile_under_water_rises`).
- `tests/perf/liquids/settling/settling_gates.gd` and its tests,
  `tests/perf/liquids/eruption_probe.gd`, both `REPORT.md` files,
  `tests/perf/liquids/settling/logs/`.
- `project.godot`, `tests/COVERAGE.md` except where a test you rename is
  named in it (follow the rename, add no row), the shaders, everything under
  `docs/`.

## What the brief cannot know

- **The engine is Godot 4.8** (since 2026-12-16; the common notes still say
  4.6.2).
- **The laws are measured and stand.** The run of record on this tree passed
  every gate (109 of 109). Nothing in this part changes a law. A test that
  cannot pass on the law as built is handed back, not adjusted.
- **State packs are shared.** `tests/integration/liquids/liquid_edge_states.gd`,
  `liquid_apply_states.gd`, `liquid_apply_pack.gd` and
  `liquid_particle_states.gd` feed the windowed parity tests as well as the
  unit tests. Where an item asks a state re-laid (A.4), add to the state; do
  not move a particle or a word that another stage's figures rest on. A5's
  fix round did exactly this for the dominant state: read
  `task-A5-fix1-report.md`, "The addition, and why it is the smallest", and
  `task-A5-fix1-brief.md` for the pattern, and `review-A5-fix1-report.md` for
  how it was checked.
- **Where each item came from**, if you need its reasoning:
  `task-14-report.md` (A.1, A.2: read it whole), `task-A1-report.md` and
  `review-A1-report.md` (A.1, A.6, R238's wording), `review-A3-report.md`
  (A.7, `still_column`), `review-A4-report.md` (the assert messages, the
  stale sentences), `review-A5-report.md` and `review-A5-fix1-report.md` (the
  renames, the re-wraps, `liquid_bridge.gd`). The amendment
  (`docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md`):
  section 5 is the laws (5.1 S19, 5.2 S20, 5.3 S21 and S22, 5.4 S24, 5.5
  S25), 6.2 the bounds.
- **The failing names today**: `task-A6-logs/step1_failing.txt` (62 names,
  from `task-A6-logs/step1_unit.log`: 1026 run, 964 passed, 62 failed, no
  script error, no warning). Their classes: `a6-step1-classes.md`.

## Your gate

- `godot --headless --import --path .` exits 0 with no error or warning line.
- `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd`:
  the wrapper says no script error; no analyzer warning; the failing names
  are exactly the 62 less the five of A.1 to A.5, with no new name. The count
  run rises by the tests you add (A.6) and nothing else; a renamed test
  (C) is one name out and one in, both passing.
- `tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd`:
  11 run, 1 passed, 10 skipped, no script error.
- For each of A.1 to A.6: a mutant (a copy of the tree outside the
  repository, per the common notes) in which the law the test now pins is
  broken, and the test's failure on it, by name and value.

## Report

`.superpowers/sdd/2026-11-23-liquid-settling/task-A7a-report.md`; logs under
`task-A7a-logs/`. Beyond the common notes' contract, the report has: for each
item of A and C, done (with file and the test's name) or not done with the
reason; for each of A.1 to A.5 the derivation's outline and where it stands
in the file; the failing names after, as a file of names (62 less five), and
the command that made it; what you changed in any shared state pack and
which other tests read that state.
