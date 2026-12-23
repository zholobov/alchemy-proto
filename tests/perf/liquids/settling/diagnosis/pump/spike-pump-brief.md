# Spike: the film-front pump, three candidate laws and one control, measured

A throwaway spike on scratch copies. Nothing in the repository changes
(you write only your report and logs under the workspace directory named
at the end). The owner decides the law afterwards from what you measure,
so the report is facts: what was run, what came out, and for anything
you explain, whether it is measured or inferred.

## The finding (read the record first)

`.superpowers/sdd/2026-11-23-liquid-settling/task-A7-diag3-report.md`:
its Summary, the sections on `width:33:Oil` and `width:90:Oil`, "The
pump" under Question 4, and "What was not established". In short:

- The scenes are the probe's width boxes: a floor row of full cells of
  oil in a walled box, a block of oil laid on it from the left, which
  spreads into a film on the row above. The film's front stops short of
  the right wall as a lone particle (a lone particle beside an empty cell
  at its level gains nothing by crossing, the settling design's 6.10).
- Since amendment 1's S22 the film presses on the floor row
  (`stage_density.gd` `air_pressure`), so the floor row's pressure steps
  down at the film's front, and the projected field flows along the floor
  from under the film toward the columns with no film and wells up there.
- One floor particle next to the front face samples that flow at more
  than `REST_SPEED_Q` (655), stage 14 carries it over the face into a
  full floor cell, and the settle stage relieves the over-full cell by
  the first candidate that does it: in phase 0 or 1 (the horizontal
  pairs), the move of that particle back to its mirror (S9), seated in x.
  Next substep the same. The upwelling in the columns past the front is
  under the rest speed in every particle, and the rest rule zeroes it.
- `width:33:Oil`: the pumped particle creeps in y and the pump ends at
  tick 1260. `width:90:Oil`: from tick 1575 an exact cycle of 45
  substeps; never sleeps.

The laws you need, and only these parts: the settling design
`docs/superpowers/specs/2026-11-23-liquid-settling-design.md` sections
6.2 to 6.6 (phases, the potential, candidates, S9, the share) and 6.11
(the size rule at the tick boundary); amendment 1
`docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md`
sections 5.2 and 5.3 (S20, S21, S22). The code: `src/liquids/twin/`
`stage_settle.gd`, `settle_pair.gd`, `settle_whole.gd`, `stage_g2p.gd`,
`stage_gradient.gd`, `stage_density.gd`.

## Base and copies

Base tree: `/private/tmp/claude-501/s/920716249564/scratchpad/g1` (the
working tree with the pressure solve's flag judged over the whole solve,
which the owner has adopted; read-only for you: copy it, never run or
change anything in it). Do not copy from the repository: another seat is
editing it now.

Your directory: `/private/tmp/claude-501/s/920716249564/scratchpad/pump/`.
Make one copy of the base per variant (`v0`, `v1`, `v2a`, `v2b`), import
each once (`godot --headless --import --path <copy>`), and change only
what the variant says. Runs carry no `-d`, are under `timeout`, read
`< /dev/null`, and you check each log for "SCRIPT ERROR" and the exit
status. A run under `-d` (the unit suite) goes through the main
checkout's wrapper by absolute path:
`/Users/zholobov/src/gd-alchemy-proto/tests/godot_safe.sh --path <copy> --headless -d --script tests/unit/run_unit_tests.gd`.
At most six Godot processes of yours at once (another seat runs one).

The runner: `tests/perf/liquids/settling/diagnosis/a7/task-A7-diag3-logs/d3plain.gd`
in the repository (read it; it lays a width box as the probe does and
prints the hash, the live count and the nonzero velocities every so many
ticks, and the first tick asleep). Copy it into each variant's tree under
a directory of its own that holds a `.gdignore` (for instance
`<copy>/spike/`), and extend your copy as you need for the measures below
(it must keep its entry guard as the first statement). The diagnosis
directory itself is a record: copy from it, change nothing in it.

## Variants

- **V0, control.** The base as it is.
- **V1, vertical pairs first.** The settle stage runs its phases in the
  order 2, 3, 0, 1 (vertical pairs, then horizontal) where it runs
  0, 1, 2, 3. Nothing else.
- **V2a, no relief against a flowing face.** Define the pair's face
  flow: the face word between the pair's two cells in the field stage 13
  read this substep (`u` for a horizontal pair, `v` for a vertical one;
  find the index and sign convention in `stage_gradient.gd` and
  `stage_g2p.gd` and state them). The face flows from a to b when that
  word, taken positive toward b, is at least `REST_SPEED_Q`, and from b
  to a when it is at most `-REST_SPEED_Q`. A candidate with `dcomp < 0`
  whose net amount crosses the face against its flow is no candidate (the
  net amount of a candidate with two transfers is their signed sum; a net
  of 0 is not against anything). Everything else as in force.
- **V2b, nothing against a flowing face.** As V2a without the words
  "with `dcomp < 0`": no candidate of any kind carries a net amount
  against a flowing face.

Implement each in the smallest way that is correct in the twin (the
stage must still read only fields no phase writes, and a pair only its
own two cells and that one face word). Say exactly what you changed
(keep each variant's diff against the base as a file).

Check each variant does what it says before the long runs: for V2a and
V2b a short instrumented run of `width:33:Oil` around tick 300 that
prints, for the pair at the film's front, the face word, the candidates
refused by the new clause and the candidate taken. Print also the face
words seen at the front face over a few substeps: if the pumped
particle's own sample is over the rest speed while the face word is
under it, the clause does not see the pump, and that is a finding to
report, not to tune around.

## Scenes and measures

With `d3plain.gd`'s arguments (`--w`, `--liquid`, `--eighths`, `--ticks`):

| scene | arguments | run to tick | under V0 |
|---|---|---|---|
| `width:33:Oil` | w 33, Oil, 3 eighths | 1500 | asleep at 1260 |
| `width:90:Oil` | w 90, Oil, 3 eighths | 2600 | never (a cycle from 1575) |
| `width:16:Oil` | w 16, Oil, 3 eighths | 600 | rests (take the tick from your V0 run) |
| `width:33:Water` | w 33, Water, 3 eighths | 600 | rests |
| `width:64:Oil` | w 64, Oil, 3 eighths | 1200 | asleep at 968 |
| `width:90:Acid` | w 90, Acid, 3 eighths | 1200 | asleep at 851 |

First confirm V0 reproduces the two known figures (33 box asleep at 1260
with end hash 2112695692109813350; 90 box awake at 2600, and say whether
your run shows the cycle). If it does not, stop and report.

For every variant and scene: the first tick asleep (or "awake at N"),
the end hash, the live count, the total amount (it must equal the
start's), the count of nonzero velocities at each printed tick, and at
the end the fill of every cell of the film row (row 3) and of the floor
row (row 4), in eighths of a cell to two decimals or in quanta, so the
film's front and shape can be read: which column the film reaches, how
thick it is, the largest step between neighbours. For runs that never
sleep: whether the state repeats (the hash of each substep against
earlier ones over the last 400 ticks; a period if there is one) and what
is still moving (how many particles store a word a substep, in which
cells).

Then, for each of V1, V2a, V2b that puts both `width:33:Oil` and
`width:90:Oil` to sleep: the unit suite on that copy (import first). The
base's suite is 1027 run, 1026 passed, the one failing
`twin_lone_tracer_pool_rests` (its pins are being re-taken elsewhere;
ignore it). Report the counts, the wall time, the failing names, and for
each failing name one line classing it from its message: a replay pin
that moved (a hash or a rest substep), or a hand-derived claim that no
longer holds (quote the expected and the observed). Do not change any
test.

One more control, on V0 only, if it takes under an hour of your time
(otherwise say so and skip it): the same two boxes with the tick
boundary's merge and split walk run at every tick's end, as the game
runs it (the size rule of 6.11 divides a particle over `SIZE_MAX_Q`; the
probe's FORM_TWIN boxes run no boundary, and by the end of `width:33:Oil`
eight particles are over `SIZE_MAX_Q`, the front one 404 742 q). Find how
the probe or the unit tests run the boundary walk on a bare twin
(`LiqMergeSplit`, or a scene form in
`tests/perf/liquids/settling/settling_scenes.gd` that runs it) and do the
same in your runner. Measures as above, plus the largest particle at the
end. The question it answers: does the pump arise when no particle may
stay over a quarter of a cell.

## What to hand back

Report file:
`/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/spike-pump-report.md`
(write it with the Write tool, and write it as you go: after V0's
confirmation, after each variant). Logs, diffs and your runner:
`/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/spike-pump-logs/`.
Leave the copies under `pump/` in place.

The report: a table variant by scene (first tick asleep, end hash, where
the film's front ends and its largest step), then per variant what
happened at the front as far as you traced it (measured or inferred,
said each time), the unit suite's result per variant, the control with
the boundary walk, what you did not establish, every process you
stopped with its exact command or "none".

Reply with ONLY, in under 20 lines: Status (DONE | DONE_WITH_CONCERNS |
BLOCKED | NEEDS_CONTEXT); the table's essentials (per variant: do the two
boxes sleep, at which ticks; how many unit tests fail); concerns; the
report path.
