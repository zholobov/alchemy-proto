# Spike 3: level by sharing amount, with real flow (THROWAWAY)

You continue a throwaway experiment on the liquids solver of a Godot 4.6.2 / GDScript project
("Alchemy Prototype", repo `/Users/zholobov/src/gd-alchemy-proto`, branch `feature/liquids` at
`1eb324e`). Nothing you write is kept in the product: you report figures and reasons and hand back
your patch as a file.

W = `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver`.
Your files go in `W/spike-3/`.

## Start here

1. `W/spike-1/report.md` (sections 3, 4, 6) is spike 1's settle stage: discrete descent of one
   potential on disjoint pairs of cells, by whole-particle moves, swaps and exchanges. Spike 2's
   report is NOT on disk; its figures you need are below, and its patch, tools and logs are in
   `W/spike-2/` (`tools/variants.sh` holds its switch sets; `logs/family_table.md` every scene).
2. The worktree holds spikes 1 and 2's patch, every variant a set of environment switches read by
   `src/liquids/liq_spike.gd`:
   `/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1`.
   Copy `W/spike-2/tools/` to `W/spike-3/tools/` before changing it. Re-import after adding scripts.

## What spike 2 found (your starting point)

- **K15 mass form** (`SPIKE_K15=2`): the pressure's free surface over a FLUID cell under an AIR cell
  is placed by the liquid above the cell's centre plane, each part at its own weight
  (`M = mass[c] - rho[c]/2 + mass[above]`, weight `2^36 / M`, floor `SPIKE_K15_FLOOR`). 16b's K15
  weighed the film at the density below and churned two-liquid scenes.
- **D, real flow alone, cannot finish.** A surface of whole particles is level only to within one
  particle: some cells must hold one fewer. The pressure under that one-particle dip pushes the row
  below by 28 to 132 a substep; a particle creeps toward it, the stage moves it back, for ever. Any
  rest-rule bound that ignores the push leaves a slope of `bound / 3276` cells a cell. Five
  rest-rule forms tried; best D5 never sleeps on either playtest pour (200 ticks watched), ends 2.8
  and 3.8 particles off level, rests 53 of 58 family scenes. Films under half a cell and one-row
  pools have no pressure cell and do not flow at all. Under the 655 rest rule with K15, a lone
  particle under a steady push P settles at about 20 P, so pushes of 33 or more creep for good.
- **A, far relocations at a viscosity pace, works but is a teleport.** A2 with pressure-volume work
  (`SPIKE_PV=1`: `comp = e^2 + e * max(0, p_c)` in place of the depth weight): pours asleep 21 and 15
  ticks after the stop at 1.9 and 2.5 particles; family 58 at rest, 57 within 50 ticks, 53 flat,
  40 strict, 52 to a particle. The owner calls it a hack. It is the comparison, not to be extended.
- **Broken in every variant with the settle stage:**
  - sand no longer washes (scenario 5): the stage spreads landing water so thin that no floor cell
    is FLUID while the stream runs, so the readback speed is 0 and erosion never fires;
  - the bubble (scenario 4) rises in 1 tick where V0 takes 4: the stage's vertical pairs lift gas a
    row a phase;
  - the stage floors fills by 2^8 and so disagrees with the fit test: in `gen:1:11:11:4` one
    particle falls by the fit test and is lifted back every substep.
- Spike 2's probes you reuse: `spike_scn.gd` (scenarios 4 and 5), `spike_heap.gd` (the viscosity
  heap), `spike_deep.gd` (32 rows of water, the slack probe), the fixed-point check in `c3.gd`,
  `spike_pour.gd`, `spike_heap.gd`, and the frames.

## The law under test: sharing

The dip exists because particles are fixed lumps. Add to the settle stage a new candidate kind: a
**share**, part of one particle's amount passed to a particle of the same key in the paired cell.
The key is the merge's (design section 5): substance, kind and solute set. With amounts continuous
to the quantum, the surface can be level to the quantum, the pressure under it stops pushing, and
real flow (K15) can come to rest. Nothing jumps: a share only moves amount between neighbouring
cells, the way height-field water levels.

- **Where.** At least the horizontal phases. Vertical shares are yours to try, for an excess under
  a full cell and for films.
- **How much.** Strict descent of the pair's potential, as every candidate. For one key across one
  face, the optimum is a closed form: the transfer that minimises a convex quadratic. Take it
  floored, toward the giver, and say the exact rounding. A share is taken when it lowers the
  potential strictly, like any other candidate.
- **Pace.** First unpaced. Then paced by viscosity: the transfer per phase at most a fraction of
  the optimum, a function of the giver's `viscosity_ppm` (data in `data/substances/*.tres`: mercury
  150000, water 300000, acid 400000, oil 700000). Oil must level measurably slower than water, and
  water slower than mercury. Document the form and its constant.
- **What rides with it.** Energy and the solute amounts move in proportion: `floor(E * d / A)` of
  the giver's energy, solutes alike. Position, velocity and carry are unchanged. Books are exact,
  checked every run as now, energy included.
- **Sizes.** No particle may pass a cell (design section 4, R75). A giver that reaches 0 is dead
  and compacts at the boundary. The boundary's merge and split (design section 5:
  `MERGE_ABOVE` 16, `SPLIT_BELOW` 4, the spawn amount ceiling) stay as they are. Measure whether
  sizes drift: per scene at the end, the least and largest live amount, the count of particles under
  1/64 of a cell, and the live count against V5. If they drift, a rule for it is yours to build and
  to report.
- **Exact fills.** The stage's potential must agree with the fit test to the quantum. Remove the
  `>> 8` floor; keep products under 2^62 by computing the potential's change for a candidate rather
  than its absolute value if need be. Assert it, and record the scales.

## The base and the variants

**C** = spike 2's A2 + PV switches without the far pairs, the credit and the raised rest speed:
settle, stage 7's correction off, 13b off, fit, zero, no flight, exchange, PV in place of the depth
weight, K15 mass form, rest speed 655. Run C without shares first (the reference: expect V4's
mound), then:

- **S1** C + unpaced horizontal shares.
- **S2** S1 paced by viscosity.
- **S3, S4** yours, each with its reason from a trace. Examples: vertical shares, the rest rule
  (`SPIKE_REST`, D5's forms) if K15's creepers survive a level surface, shares on still liquid only.
  Stop early if one passes the goal.

Then, on the winner:

- **The stream and the sand.** First try: the stage's gravity candidates (moves, swaps, exchanges,
  shares) act only on particles at rest by stage 13's rest test or slower than a bound you choose.
  Compression candidates act on every particle. The landing stream then piles into FLUID cells that
  carry its speed, as V0's does. If that is not enough, the readback velocity of a non-FLUID cell
  from its particles' velocities. Scenario 5 must pass its conditions, and the playtest pours must
  still rest. Report both.
- **The bubble.** Scenario 4 must pass its conditions at a rise of a pace like V0's, not in one tick.
  First try: gas out of the stage's gravity candidates, with stage 13b's buoyancy kept for gas
  particles alone. Else a pace of your own. Report the rise in ticks against V0's 4.
- **R24** stays on (spikes 1 and 2: off trades timely rests for strict sorting). Do not rerun it.

## Scenes, measures and goal

As spike 2: both playtest pours (60 ticks on, run until asleep 20 ticks or 260), the 58-scene
family, the eight README scenes outside it, scenarios 4 and 5, the viscosity heap in mercury, water,
acid and oil, the slack probe. The same measures and goal, books with energy on every run, the
fixed-point check on every rested scene, and the reversed-order hash on two scenes for the winner.
Add the surface spread in quanta of a cell beside the spread in particles, since shares make the
particle measure loose. For the mercury pour, the frames every tick from the stop until asleep or
60 ticks, `W/spike-3/logs/frames_<variant>.txt`, and spike 1's section 7 series (moving count and
top speed by tick), against V0, V5 and A2 + PV from spike 2's logs.

## Rules

- Work only in the worktree above. Never edit, commit or check out anything in
  `/Users/zholobov/src/gd-alchemy-proto` itself (except writing under `W/spike-3/`) or in
  `/Users/zholobov/src/gd-alchemy-proto-manual`. No commits anywhere, push nothing. Leave the
  worktree in place.
- No subagents. No GLSL. Do not run the unit suite.
- Godot hazards: run probes without `-d`, always under `timeout` and with `< /dev/null`; a script run
  with `--script` cannot alias a global class with `const X := SomeClass`; quote globs in zsh. Other
  projects' Godot processes share this machine: kill only processes you started. Long runs go in the
  background (Bash `run_in_background`), waited on with bounded waits.
- Never use `@warning_ignore`. Substance data (`.tres`) unchanged.
- Aim to finish within about two hours of work.

## Deliverables

- `W/spike-3/report.md`. For each variant:
  - the law as built, exact enough to rebuild;
  - figures per scene class against V0, V5 and A2 + PV;
  - the size-drift figures and the motion series;
  - what failed, and the traced mechanism;
  - the integer scales;
  - what a GLSL version would need.

  End with your verdict: does sharing with real flow make pools rest flat and exactly asleep, at a
  viscosity pace, with sand and bubbles working, and what must the design say. Plain prose,
  figures as figures. If the harness refuses that write, put the full report in your reply instead
  and say so. Do not write it some other way.
- `W/spike-3/spike.diff`: `git -C <worktree> diff 1eb324e` of your final state, untracked files
  included. The raw logs go under `W/spike-3/logs/`.
- Your reply, at most 20 lines:
  - the winner and its key figures against A2 + PV and V0;
  - whether it sleeps exactly, and how flat;
  - size drift;
  - sand and bubble;
  - any concern.
