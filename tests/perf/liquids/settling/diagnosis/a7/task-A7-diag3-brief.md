# Diagnosis 3 for task A7: boxes that hold still and never sleep

You diagnose. You change nothing in the repository. Every instrumented copy
of the tree lives under your scratch directory. Your product is a report of
facts, each with the run that shows it.

## Why

The run of record of the settling probe
(`tests/perf/liquids/settling/logs/record/`, one log a job, each scene's
result in a line that begins `ROW`) passed all its gates. But four scenes
of its `width` set end awake, three of them with no particle moving:

| scene | ticks run | moving | nonzero velocities | first sleep | at the end |
|---|---|---|---|---|---|
| `width:64:Oil` | 800 | 0 | 0 | never | 704 live, 27 above `SIZE_MAX_Q`, largest 422 752 q, spread 497 232 q, 62 of 64 columns reached; taken over the run: SHARE 439 617, MOVE_BA 401, MOVE_AB 114 |
| `width:90:Oil` | 800 | 0 | 0 | never | see its row |
| `width:90:Acid` | 800 | 0 | 0 | never | see its row |
| `width:33:Oil` | 400 | 1 | 1 | never | see its row |

These are boxes laid with three eighths of a cell a column, as whole cells
from the left on a full floor row (the design's amendment 1, C16). The same
boxes with water rest (ticks 27, 128, 363, 580), and so do twelve of the
sixteen. No gate reads sleep in these four, which is how the record passed.

A pool that holds still and never sleeps is either still converging, very
slowly, or caught in a cycle. One cycle is already known and is NOT yours:
the pressure solve's integer sweep can fall into an exact period-2
checkerboard that sets the changed flag with no particle word stored
(`task-A7-diag1-report.md`, item 1). The controller tried a remedy for that
on a copy, and these four scenes came out equal to the record field for
field, so their cause is another. I need to know which, before the owner
is asked anything.

Also one line of the `sink` set: `sink:oil_in_water` ends at its cap of 200
ticks with the oil tracer in row 31, two rows short of its target row 29,
having waited at 2380 pair-phases and crossed 39 rows; never asleep.

## Questions

For each of the four boxes:

1. **What sets the changed flag at the end of the run.** For the last
   ticks: per substep, which stage stores which particle words and how
   many (amounts by shares, positions, the sink credit, velocities), and
   whether the pressure solve stores any cell; per tick boundary, what the
   size rule does (splits, mends, merges, and on which cells). The twin
   sleeps when a substep sets nothing: `LiquidState.set_particle` on a
   motion word, `stage_jacobi.gd`'s sweep, `stage_spawn.gd`
   (`src/liquids/twin/`).
2. **Converging or cycling.** Run on well past the record's cap (to 1600
   ticks, or to the first sleep). Does it ever sleep? Does the state hash
   at the tick boundary repeat, and with what period? Print, every 25
   ticks or so: the hash, the live count, the count above `SIZE_MAX_Q`,
   the spread, the columns reached, the stores of that tick by stage.
   If quantities still fall, say at what rate and whether they would reach
   rest; if the same states come round again, show two visits.
3. **The clause.** Which statement makes the repeating or creeping store
   and which clause of which law it implements (the design
   `docs/superpowers/specs/2026-11-23-liquid-settling-design.md`, its
   amendment `2026-12-14-liquid-settling-amendment-1-design.md`). If two
   clauses undo each other (a split at the boundary and a share or a
   merge that rebuilds the large particle, say), show one full round.
4. **What in the scene it needs.** The cheapest variants that tell: the
   same box with the oil laid at half a cell a column as the record's
   `width:half:*` boxes lay water; the 64 box against the 33 and 16 (which
   rest for oil? the record says `width:16:Oil` rests); oil against water
   in the same box. Use the record's rows where they already answer.

For `sink:oil_in_water`: run it on past 200 ticks until the tracer arrives
and the pool sleeps, or until you can say why it will not. Is it simply
still rising at its pace (say the pace: substeps a row), or stopped?

## How to work

- Read `.superpowers/sdd/2026-11-23-liquid-settling/task-A-dispatch-common.md`
  for the rules of every seat (the engine is Godot 4.8, not the 4.6.2 it
  says). The parts on commits and failing names do not apply to you.
- Take your tree from the snapshot commit, not from the working directory
  (another seat is editing test files there):
  `git archive e0e41749becd5622eeb8295395282ce32ceae245 | tar -x -C <scratch>/<name>`,
  then `godot --headless --import --path <copy>` once. Its `src/` is the
  tree the record measured.
- Your scratch directory:
  `/private/tmp/claude-501/s/920716249564/scratchpad/a7diag3/`, removed at
  the end. Scripts, diffs and logs are kept under
  `.superpowers/sdd/2026-11-23-liquid-settling/task-A7-diag3-logs/`.
- The scenes are built by `tests/perf/liquids/settling/settling_scenes.gd`
  and run by `settling_probe.gd` (its header says how a scene of each form
  is ticked); `task-A7-diag1-logs/instrument.py` and
  `instrumentation_wt.diff` show one way to tag every store with its stage.
- These runs are long: the record took 1195 s for `width:64:Oil`'s 800
  ticks and about 1700 s for each 90 box, with eight processes on the
  machine. Plan for it: instrument once so that one run of a scene answers
  questions 1 and 2 together, test the instrumented script on the 16 box
  first, and run the long ones in the background with a time limit. Start
  with `width:64:Oil`; if the 90 boxes show the same mechanism in their
  first few hundred ticks past the cap, say so and do not run them out.
- At most two Godot processes at once. A run under `-d` goes through
  `tests/godot_safe.sh`; a probe-style run without `-d` needs no wrapper
  but still a `timeout`.
- State what you measured apart from what you infer. Where you did not
  find the cause, say so and say what you ruled out.

## Report

`.superpowers/sdd/2026-11-23-liquid-settling/task-A7-diag3-report.md`,
written with the Write or Edit tool from the start and updated as each
scene is done. For each: the answer in two or three sentences first, then
the runs, then what is inferred. Then reply with ONLY, in under 20 lines:
for each of the five scenes one line (converging, cycling or still rising;
the mechanism; whether and when it sleeps); anything you could not trace to
a clause; the report path; "Processes stopped:" with each exact command or
task, or "none".
