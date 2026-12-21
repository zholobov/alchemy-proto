# Diagnosis 2 for task A7: six tests whose sequence of events the laws moved

You diagnose. You change nothing in the repository: no file under `src/`,
`tests/` or `docs/` is edited, and nothing is fixed. Every instrumented or
older copy of the tree lives under your scratch directory. Your product is a
report of facts, each with the run that shows it.

## Why

The seat that re-took the replay pins (its report:
`.superpowers/sdd/2026-11-23-liquid-settling/task-A7b-report.md`, section 7)
found ten unit tests that still fail and are not pins: the tree does
something other than what the test's words claim. Four went to an earlier
diagnosis (`task-A7-diag1-report.md`: read its answers before you start;
they may explain part of yours). The other six are yours. For each the
controller must decide between two things: the test's claim was a hand
derivation from laws that have since changed, and is to be derived again
(with the scene re-laid where the law it was written for would otherwise
lose its test); or the tree does something the laws do not intend. It will
not decide that from a replay's figures. It needs, for each, what happens
and which clause of which law does it.

The laws in play (the twin, `src/liquids/twin/`; the bridge between the
cell world and the solver, `src/cells/liquid_bridge.gd` and the files it
names; documents under `docs/superpowers/specs/`:
`2026-11-02-liquids-design.md` is "liquids",
`2026-11-23-liquid-settling-design.md` "the design",
`2026-12-14-liquid-settling-amendment-1-design.md` "the amendment"):

- Since the settle stage was wired in (the design's section 6): a settle
  stage runs in every substep and moves amounts between neighbouring cells
  by whole moves, swaps, exchanges and shares; the density correction and
  the buoyancy push on liquids and sediment are gone (stage 13b pushes gas
  alone); and the size rule acts at every tick's boundary
  (`stage_merge_split.gd`: a particle above `SIZE_MAX_Q`, 262 144, is split;
  slivers under `SIZE_MIN_Q`, 16 384, are mended; a cell above `MERGE_ABOVE`,
  16, merges).
- Since the amendment (its section 5): S19, S20, S21, S22, S24, S25.

## The six

For each: (a) what the tree does, tick by tick, in the terms the test
speaks (the rows, the clauses, the counts); (b) the mechanism: which
statement produces the difference and which clause of which law that
statement implements, shown by an instrumented run or by a run with that
one clause switched off on a copy; (c) the first tree that shows it, from
the list below; (d) what the test was written to pin (read its comment and
its "Break:" line), whether the tree still does that thing, and if the
scene no longer exercises it, the smallest change of the scene that would
(described, not made).

1. `rest_water_laid_on_mercury_three_ways`
   (`tests/unit/test_liquid_bridge_rest.gd`). Claim: no build from tick 4 to
   tick 10 and one at every other tick; from tick 38 on, builds denied by
   clause 5 alone; at most 3 cells holding two liquids at one hash point.
   Found: no cell with two liquids; the clauses denied tick by tick are
   [1, 9, 25, 16, 0 x 7, 1, 25 x 15, 16 x 9, 0 x 6]; 29 builds run, 13 not
   made.
2. `rest_refused_portion_is_built_at_every_tick`. Claim: denied by clause 3
   alone from tick 2, with water handed 262 144. Found: denied 29 from tick
   2; handed 131 072, the walk having split the portion.
3. `rest_carried_portion_is_built_until_it_enters`. Claim: denied by clauses
   2 and 3 alone from tick 2 to 6, neither denying tick 7. Found: denied 31
   for ticks 2 to 6, then 25.
4. `rest_fifth_substance_three_ways`. Claim: five keys stay in one cell
   (portions 2, 3, 4, 7 and 8 at 65 536 each) and the fifth key's message
   appears. Found: only mercury's portion stays; the settle stage disperses
   the other four; no message.
5. `pool_tail_waits_tick_after_tick` (`tests/unit/test_liquid_pool.gd`).
   Claim: the tail of spawns that found no slot waits tick after tick, one
   entry taken a tick, through tick 6. Found: it waits one tick; the walk's
   mend frees slots at tick 1 and every entry is taken. The earlier seat
   proposed laying the particles at `SIZE_MIN_Q` or above so the mend does
   not free the pool: say whether that scene would make the tail wait as
   the test's words have it, by a run on a copy.
6. `scenario_4_bubble_to_atmosphere` (`tests/unit/test_liquid_scenarios.gd`).
   Claim: no SET_ENERGY edit in ticks 3 to 7, a hand-derived none. Found:
   23 SET_ENERGY edits; everything else of the scenario holds. Say which
   particles' energies are set, by which stage's doing (a mend, a split, a
   share), and whether each edit is one the bridge's rule requires (name the
   rule) or one it should not make.

And three notes of the same seat, each a short answer with its run:

7. Scenario 2's unit scene as poured (`scenario_2_water_poured_on_mercury`,
   `tests/unit/test_liquid_settle_scenes.gd`): one stream particle of
   43 691 q leaves through the open top at tick 17. Which tree first shows
   a particle leaving, and what throws it (its velocity and cell in the
   ticks before)?
8. `tick_light_pile_under_water_rises` (`tests/unit/test_cell_tick.gd`):
   64 512 q of ash ends as powder in the well's cell under its water, having
   come off the left ledge after its rests. By which stage's move, and is a
   powder under water in that cell at rest by the laws (the design's S11 and
   the sediment's rest rule)?
9. `inputs_spigot_held_on_in_the_cauldron`
   (`tests/unit/test_liquid_inputs.gd`): the spigot was cut to nothing at
   tick 25 and now never is within the run. What cut it before (which
   clause), and why not now?

## The trees to compare

An export of a snapshot commit:
`git archive <hash> | tar -x -C <scratch>/<name>` (dangling commit objects,
read-only to you):

- `84ef44e` (HEAD): the laws before the settle stage was wired in (these
  tests pass there on their old words: confirm for each);
- `65e9fc66a2b4a79852ab1107e11bec75a4741079`: the settle stage wired in,
  none of the amendment's laws;
- `43c6e8747b00ab9250dd36ed2d6cb4fdd66336f5`: with S19 and S20;
- `f2d2e905f1eb67237ccac1d2ab001aab8a4cdce5`: with S21, S22 and S24;
- `1ef7c170e4bc9c1b31e11f03f04b78cf2caf1c73`: with S25;
- the working tree (the tests as they stand, the ten still failing).

## How to work

- Read `.superpowers/sdd/2026-11-23-liquid-settling/task-A-dispatch-common.md`
  for the rules of every seat (the engine is Godot 4.8, not the 4.6.2 it
  says). The parts on commits and failing names do not apply to you; the
  parts on the wrapper, on copies outside the repository, on processes and
  on wait loops do.
- Your scratch directory:
  `/private/tmp/claude-501/s/920716249564/scratchpad/a7diag2/`. A copy of
  the working tree: copy `src`, `tests`, `data`, `assets`, `project.godot`
  and whatever the import needs, not `.godot` and not `.git`; then
  `godot --headless --import --path <copy>` once. Run a copy's scripts with
  the main checkout's wrapper by absolute path. A script of your own that
  extends SceneTree carries the entry guard as its first statement
  (`tests/unit/test_entry_guard.gd` says how).
- At most two Godot processes at once. Every run under `timeout`.
- State what you measured apart from what you infer. Where you did not find
  the cause, say so and say what you ruled out. Do not re-word any test and
  do not propose new expected values: the claims are derived later, by hand,
  from what you establish.
- Remove the scratch copies at the end; keep your scripts, diffs and logs
  under `.superpowers/sdd/2026-11-23-liquid-settling/task-A7-diag2-logs/`.

## Report

`.superpowers/sdd/2026-11-23-liquid-settling/task-A7-diag2-report.md`,
written with the Write or Edit tool from the start and updated as each item
is done. For each item: the answer in two or three sentences first, then
the runs that show it, then what is inferred, then (d). Then reply with
ONLY, in under 25 lines: for each of the nine, one line with the mechanism
and the first tree that shows it; any item where the tree does something
you could not trace to a law's clause; the report path; "Processes
stopped:" with each exact command, or "none".
