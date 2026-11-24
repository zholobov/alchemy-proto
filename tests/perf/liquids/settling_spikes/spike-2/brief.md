# Spike 2: how the last half cell levels, A against D (THROWAWAY)

You continue a throwaway experiment on the liquids solver of a Godot 4.6.2 / GDScript project
("Alchemy Prototype", repo `/Users/zholobov/src/gd-alchemy-proto`, branch `feature/liquids` at
`1eb324e`). Nothing you write is kept in the product: you report figures and reasons and hand back
your patch as a file.

W = `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver`.
Your files go in `W/spike-2/`.

## Start here

1. Read `W/spike-1/report.md`: all of it once, then sections 3, 4.6, 4.8, 5, 6 and 7 closely.
   Spike 1 built a "settle" stage on the CPU twin (discrete descent of one potential on disjoint
   pairs of cells). Its best variant V5 rests both playtest pours 14 ticks after the stop and 57 of
   58 family scenes; V4 (V5 without the far pairs) rests too, but as a mound: a staircase of one
   particle a cell is a minimum of pair descent (4.8).
2. The worktree is spike 1's, with its patch in place:
   `/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1`.
   Variants are environment switches read by `src/liquids/liq_spike.gd`; the runners and the
   digest are `W/spike-1/tools/` (copy them to `W/spike-2/tools/` before changing them). Re-import
   (`godot --headless --import --path <worktree>`) after adding scripts.
3. 16b's K15 (the pressure's free surface placed by the fill) is in
   `tests/perf/liquids/poured_pools/laws-and-probes.diff` (search `K15` and `air_weight`: stages 8
   and 9, against `d3df064`); port it by hand to the tree. The README beside it has its figures.

## The owner's question, and the owner's lean

The last half cell of unevenness cannot level today for two reasons: the pressure step sees whole
cells (FLUID from half a cell, a FLUID cell carries a whole cell's head), and the rest rule
(`src/liquids/twin/stage_g2p.gd` line 89: a particle under `REST_SPEED_Q` 655 in both axes is zeroed,
every substep) erases any push weaker than a slope of about a fifth of a cell a cell (gravity adds
3_276 a substep). Two ways out were put to the owner:

- **A**: the settle stage's far moves finish the levelling, made physical: only along connected
  liquid, at a pace set by viscosity.
- **D**: real flow finishes it: the pressure sees sub-cell surface heights, and the rest rule lets
  a small steady push act.

The owner: "test both. but im leaning to D as A is just teleporting and looks like a hack". So give
D a full and fair attempt (it gets the larger share of your tries, below); A is the comparison.
Do not argue for either in the figures; say plainly what each does.

## Common base

**B** = V4's switches (settle, stage 7's correction off, 13b off, fit, zero, no flight, exchange,
depth weight) **+ K15**. Run V5, B without K15 (= V4) and B on everything first. Questions B answers:
does K15 remove the half-cell flicker of 4.6 (`fill:7/16`, `gen:2:6:8:2`, V6's four unrested
scenes, V3's unrested 6-cell pours); does K15 alone level V4's mound (expected no, by the rest rule;
measure it). If K15 as 16b built it is wrong for this base, build the form that is right and say
what changed.

## Arm D: real flow levels (up to five variants)

B, no far pairs, and a rest rule that lets a small steady push act. The rest rule's second job is
to hide the pressure solve's stopping slack (`src/liquids/liquid_constants.gd` above `REST_SPEED_Q`:
an upward imbalance of up to 26 quanta a substep at rest over eleven rows, about 170 a face for a
72-row cauldron). Three risks, each to be measured, not argued:

1. **Hunting**: particles are 1/24 to 1/4 of a cell, so a surface is level only to within one
   particle; a push from a one-particle step that never reaches zero moves a particle back and forth
   for ever (16b's M1 in another form).
2. **Slack stirring**: a lower threshold lets the solve's own residual move a still pool.
3. **Sleep must stay exact**: asleep means a fixed point (no particle moves, the changed flag
   clear for the whole substep), never a decaying motion.

Forms, in this order, then your own:

- **D1** the naive one: `REST_SPEED_Q` lowered (try 164 and 131). It measures risks 1 and 2.
- **D2** slow and balanced: a particle is zeroed only when it is slow AND the push it took this
  substep (its velocity change across stages 10 to 13, or its faces' change from gravity and the
  pressure gradient) is under a bound at least the solve's slack; a steady push then builds over
  substeps while the slack does not.
- **D3** a one-particle dead band: a push across a surface face counts only when the surface
  heights on its two sides differ by more than the amount of one particle that would cross; this is
  the flow form of the settle stage's own strict-descent test.
- **D4, D5** yours, each with its reason from a trace.

Allowed inside D: tightening the pressure solve's stopping rule (`P_SETTLE_Q`, the iteration count)
if the slack is what stirs; and, once one form works, one variant with the settle stage's
horizontal gravity term off (compression and vertical moves kept) so the flow alone levels. If D
still does not sleep after five forms, stop and report the mechanism with substep traces.

## Arm A: far moves made physical (up to two variants)

B + V5's far pairs (strides 2 to 32) with two gates:

- **Connected**: a far pair (x, x+d) in row y moves anything only when every cell of row y+1 from x
  to x+d holds liquid (FLUID, or full by the fit test: your choice, say which), so the move stands
  for a chain of shifts through connected liquid.
- **Viscosity**: how often a far phase of stride d runs, or how many far moves a pair may make,
  is a function of the moved particle's `viscosity_ppm` (data in `data/substances/*.tres`:
  mercury 150000, water 300000, acid 400000, oil 700000). Pick the form, document it; oil must
  level measurably slower than water, water slower than mercury.

## Both arms' winners (the best variant of each)

- **Pressure-volume work in place of the depth weight**: `comp = e^2 + e * p_c` with `p_c` this
  substep's pressure at the cell (from stage 9, clamped at 0), so an excess goes where the pressure
  is lowest: up under an open surface, and the right way under a ceiling. One run per winner; keep
  the better and say why.
- **R24 on and off** (V6's switch), one run each.
- **Bubbles and sediment**: build the acceptance scenarios 4 and 5 as probes from
  `tests/unit/test_liquid_scenarios.gd` (`_test_scenario_4_bubble_to_atmosphere`, line 1225, and
  `_test_scenario_5_stream_washes_sand`, line 1391: lift their scene and their pass conditions; do
  NOT run the unit suite). Run them under V0, V5 and each winner. Stage 13b is off in both arms: if
  the bubble no longer rises or the sand no longer settles or washes, trace why and say what the
  settle stage would need.
- **Viscosity**: one scene, the same heap (V4's mound or a built one) in water, oil and mercury:
  ticks to flat and to asleep, under each winner.
- **Frames**: for the mercury pour, the pool's map every tick from the spigot stop until asleep (or
  60 ticks) under V5, A's winner and D's winner, in `W/spike-2/logs/frames_<variant>.txt`, so the
  owner can see how the heap levels under each. Also spike 1's section 7 series (moving count and
  top speed by tick) for each.

## Scenes, measures and goal

As spike 1 (its section 2): both playtest pours, the 58-scene family, the eight README scenes
outside it, plus scenarios 4 and 5 and the viscosity scene. Same measures, same goal, books checked
on every run, the reversed-order hash check on two scenes per winner.

## Rules

- Work only in the worktree above. Never edit, commit or check out anything in
  `/Users/zholobov/src/gd-alchemy-proto` itself (except writing under `W/spike-2/`) or in
  `/Users/zholobov/src/gd-alchemy-proto-manual`. No commits anywhere, push nothing. Leave the
  worktree in place.
- No subagents. No GLSL. Do not run the unit suite.
- Godot hazards: run probes without `-d`, always under `timeout` and with `< /dev/null`; a script run
  with `--script` cannot alias a global class with `const X := SomeClass`; quote globs in zsh. Other
  projects' Godot processes share this machine: kill only processes you started. Long runs go in the
  background (Bash `run_in_background`), waited on with bounded waits.
- Never use `@warning_ignore`. Substance data (`.tres`) unchanged.
- Aim to finish within about two and a half hours of work.

## Deliverables

- `W/spike-2/report.md`: per variant the law as built (exact enough to rebuild), figures per scene
  class against V0 and V5, the motion series, the frames' file names, what failed and the traced
  mechanism, the integer scales of anything new, what a GLSL version would need, and your verdict:
  does D rest pools in a right state and stay exactly asleep, how does A compare, and what would the
  design have to say. Plain prose, figures as figures. If the harness refuses that write, put the
  full report in your reply instead and say so; do not write it some other way.
- `W/spike-2/spike.diff`: `git -C <worktree> diff 1eb324e` of your final state including untracked
  files (e.g. `git -C <worktree> add -A -N` first), and the raw logs under `W/spike-2/logs/`.
- Your reply: at most 20 lines: per arm the winner and its key figures against V5 and V0, whether D
  sleeps exactly, bubbles and sand, and any concern.
