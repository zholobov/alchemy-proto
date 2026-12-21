# Diagnosis 1 for task A7: four tests that ask for rest and do not get it

You diagnose. You change nothing in the repository: no file under `src/`,
`tests/` or `docs/` is edited, and nothing is fixed. Every instrumented or
older copy of the tree lives under your scratch directory. Your product is a
report of facts, each with the run that shows it.

## Why

The seat that re-took the replay pins (its report:
`.superpowers/sdd/2026-11-23-liquid-settling/task-A7b-report.md`, section 7)
found ten unit tests that still fail and are not pins: the tree does
something other than what the test's words claim. For four of them the
question is whether the laws have a defect, and the controller will not rule
on that without the mechanism. Those four are yours. The other six are a
later seat's.

The laws in play (the twin, `src/liquids/twin/`; documents under
`docs/superpowers/specs/`: `2026-11-23-liquid-settling-design.md` is "the
design", `2026-12-14-liquid-settling-amendment-1-design.md` "the amendment",
its section 5 the six new laws S19, S20, S21, S22, S24, S25):

- The solver sleeps when a substep changed nothing: `changed[flag]` is
  cleared by stage 0 (`stage_clear.gd`) and set in two places only:
  `LiquidState.set_particle` when a motion word is stored with a different
  value, and `stage_jacobi.gd` when an iteration's `out != cur` (its dead
  band is `P_SETTLE_Q`, 1; `JACOBI_ITERATIONS` is 40). `stage_spawn.gd` sets
  it on a spawn.
- The size rule (the design's 6.11; `stage_merge_split.gd`): at the tick's
  boundary a particle above `SIZE_MAX_Q` (262 144) is split, slivers under
  `SIZE_MIN_Q` (16 384) are mended, a crowded cell (more than `MERGE_ABOVE`,
  16) merges.

## The four, in this order (the first matters most)

### 1. `twin_lone_tracer_pool_rests` (`tests/unit/test_liquid_probes.gd`)

Claim: the pool with one mercury tracer rests after the tracer reaches the
floor. Found: it never rests within 6000 substeps; `changed` is 1 at every
substep while the state hash stays the same (substeps 600 to 606).

Find, with runs:

a. **What sets `changed`** at a substep after the state has stopped moving
   (say substeps 600 to 603). On an instrumented copy, record every place
   the flag goes from 0 to 1 in a substep: for a `set_particle`, the stage
   (which file's call), the particle, the word, the old and the new value;
   for the pressure solve, the iteration, the cell (x, y), `cur`, `out`,
   `p_new`. Say whether the particle words and `p` at the substep's end
   equal those at its start, and if so how a store changed and was undone
   inside the substep (which two stores), or how the solve's forty
   iterations end where they began (print `p` of the cells involved at each
   iteration of one substep).
b. **Since which law.** Run the same scene on each of these trees and say
   whether it rests and at which substep (an export of a snapshot commit:
   `git archive <hash> | tar -x -C <scratch>/<name>`; these are dangling
   commit objects, read-only to you):
   - `84ef44e` (HEAD): the laws before the settle stage was wired in (the
     test passes there on its old pin, rest at substep 138: confirm);
   - `65e9fc66a2b4a79852ab1107e11bec75a4741079`: the settle stage wired in,
     none of the amendment's laws;
   - `43c6e8747b00ab9250dd36ed2d6cb4fdd66336f5`: with S19 and S20;
   - `f2d2e905f1eb67237ccac1d2ab001aab8a4cdce5`: with S21, S22 and S24;
   - `1ef7c170e4bc9c1b31e11f03f04b78cf2caf1c73`: with S25;
   - the working tree.
c. **How wide it is.** It matters whether this is one scene or a class.
   With small scenes of your own on a copy of the working tree, find what
   is needed for a pool that is not moving to stay awake:
   - the same end state laid by hand (a full pool of the test's size, one
     eighth of mercury in a floor cell, every credit and velocity 0), not
     reached by a passage;
   - the same with the pool 2, 3, 4, 5 and 7 rows deep, and 5, 9 and 16
     columns wide;
   - a quarter of a cell of mercury in place of the eighth; a grain of sand
     as sediment; an eighth of oil at the surface.
   For each: asleep from which tick or substep, or awake to the end with
   what setting the flag. The probe's `rows` set has such scenes two rows
   deep that sleep (`tests/perf/liquids/settling/settling_scenes.gd`,
   `rows:drop:*`), which is why depth is asked.
d. If the solve is what sets the flag: the largest `|out - cur|` in the
   iterations of a still substep, in how many cells, and whether the same
   cells flip every iteration. If it is a store: which law's clause makes
   it.

### 2. `bound_sealed_cell_over_the_bound_keeps_the_books` and 3. `bound_dense_cell_shares_past_63_bits` (`tests/unit/test_liquid_portion_bound.gd`)

Claim: ticks 2 and 3 are still (no substep, one hash). Found: a substep runs
and the hash changes at every tick the test looks at; the size rule is said
to split the particles again at every apply.

Find: run each scene for 60 ticks and give per tick the hash, the live
count, the largest and least amount, whether a substep ran, and which
clauses of the size rule acted at that boundary (split, mend, merge: counts).
Does it go still, and from which tick? If it never does within 60 ticks: is
it a cycle (do hashes repeat, with what period), and which two clauses undo
each other? Are the books whole at every tick?

### 4. `rest_trapped_gas_under_a_pool` (`tests/unit/test_liquid_bridge_rest.gd`)

Claim: no gas is left in the well. Found: 52 427 q of gas stays, and nothing
is built from tick 13 on.

Find: where the gas is at the end (each gas particle: cell, the cell's type,
fill and leading substance, the particle's amount, velocity, position in the
cell, credit), whether the solver is asleep, and why the gas does not rise:
the push stage 13b gives it in a substep, what stage 13 and the rest rule do
with that, and which clause leaves it where it is. Then the same bisect as
1b: on which tree does gas first stay, and how much. And how wide: a whole
cell of gas in the same place; an eighth; the same under a deeper pool. The
probe's `motion` set has a bubble that does rise and is credited at tick 7
(`settling_scenes.gd`): say what differs.

## How to work

- Read `.superpowers/sdd/2026-11-23-liquid-settling/task-A-dispatch-common.md`
  for the rules of every seat (the engine is Godot 4.8, not the 4.6.2 it
  says). The parts on commits and failing names do not apply to you; the
  parts on the wrapper, on copies outside the repository, on processes and
  on wait loops do.
- Your scratch directory:
  `/private/tmp/claude-501/s/920716249564/scratchpad/a7diag1/`. A copy of
  the working tree: copy `src`, `tests`, `data`, `assets`, `project.godot`
  and whatever the import needs, not `.godot` and not `.git`; then
  `godot --headless --import --path <copy>` once. Run a copy's scripts with
  the main checkout's wrapper by absolute path
  (`/Users/zholobov/src/gd-alchemy-proto/tests/godot_safe.sh --path <copy> --headless -d --script ...`).
  A script of your own that extends SceneTree carries the entry guard as its
  first statement (`tests/unit/test_entry_guard.gd` says how).
- Older trees may lack things newer tests use: build each scene from the
  test's own builder as that tree has it, and say where a tree could not run
  a scene and why.
- At most two Godot processes at once. Every run under `timeout`.
- State what you measured apart from what you infer. Where you did not find
  the cause, say so and say what you ruled out. Do not propose a fix beyond
  one sentence per item on where a remedy would have to act; the remedy is
  not yours to design.
- Remove the scratch copies at the end; keep your scripts, diffs and logs
  under `.superpowers/sdd/2026-11-23-liquid-settling/task-A7-diag1-logs/`.

## Report

`.superpowers/sdd/2026-11-23-liquid-settling/task-A7-diag1-report.md`,
written with the Write or Edit tool from the start and updated as each item
is done (item 1 first, so that a reader has it even if you run out of room).
For each item: the answer in two or three sentences first, then the runs
that show it (command, log file, the decisive lines), then what is inferred.
Then reply with ONLY, in under 20 lines: for each of the four, one line with
the mechanism and the first tree that shows it; what you could not
establish; the report path; "Processes stopped:" with each exact command, or
"none".
