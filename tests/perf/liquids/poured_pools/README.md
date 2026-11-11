# Poured pools: do they rest and sort? (plan Task 16b, 2026-11-11)

**The question.** Scenario 2 of the liquids design (section 9) asks that water poured onto mercury settle with every mercury particle under every water particle in its column, an interface of one row, and the solver asleep. On the twin a poured two-liquid pool did not come to rest. Why not, and is there a set of laws under which poured pools rest and sort?

**The answer.** Three pumps were traced. No set of laws was found under which poured pools both rest and sort. The twin's laws were left exactly as they were (ruling R89), scenario 2 is tested as water laid on mercury (`scenario_2_water_laid_on_mercury`), and what to do about the poured pool is the user's decision.

| file | what it holds |
| --- | --- |
| `step-1-mechanisms.md` | why a poured pool does not rest: the three pumps, each traced |
| `step-2-laws.md` | the candidate laws K1 to K18 against a family of 58 scenes: no set passes |
| `step-3-traces.md` | three traces to a mechanism each, and the family once more |
| `laws-and-probes.diff` | the candidate laws as switches and the probes' sources, a patch against `d3df064` |

## The three mechanisms

1. **The band against the particle (M1).** Stage 7's correction moves nothing while a cell is within 2 percent of a whole cell. A particle is 4 to 12 percent of a cell. An interior cell that no whole number of particles brings within the band is pushed when it is over and pulled when it is under, in turn. Scenario 1's fill rests at half a cell a tick, where 24 particles are one cell exactly, and does not at 11/16 of a cell a tick.
2. **The hole pump (M2).** The pull draws liquid into an under-full cell through its lightest face. A hole in the mercury layer under water is filled with water. Stage 13b's buoyant push sends the water back up, and the hole is open again.
3. **The vent (M3).** An over-full mercury cell under a thin water layer is relieved upward, through the lightest face. The particles at that face are mercury. They are thrown into the water row and fall back.

Step 3 traced what lies under them, substep by substep:
- The cell type is binary at half a cell, and a FLUID cell carries a whole cell's head. A layer whose cells straddle half a cell sheds sideways and swaps sides of the threshold: 128 of 150 sideways crossings in the traced window were of this kind.
- The push at an excess of one particle throws the two particles lying at the face, and the fit test admits two particles into room for one. Each move is right for one particle and is made by more than one.

## The result

The candidates, as switches K1 to K21: bands a particle wide on the pull and the push (K1, K6, strict in K17); particles of at most the spawn amount (K3); the fit test (K4); exchange of the two liquids through a full cell (K7, K9, K16); levelling of a held particle toward a lower place in five forms (K8, K18 to K21); a fill shared across faces and a correction kept out of the velocities (K10 to K12); every particle at its own weight (K13); a buoyant drift without momentum (K14); the free surface placed by the fill (K15). H1 is K1+K3+K4+K6.

The family of 58 scenes (11 one-liquid fills, 11 two-liquid scenes of step 1, 36 generated two-liquid pours), 250 to 400 ticks each:

| laws over those in force | at rest | every criterion met |
| --- | --- | --- |
| H1 | 32 | 12 |
| H1 + K7 + K8 + K9 | 24 | 18 |
| the same + K13 | 21 | 18 |
| H1 + K7 + K9 + K13 + K14 | 26 | 15 |
| the same + K17 | 27 | 15 |
| K3 + K11 + K15 | 38 | 4 |
| H1 + K7 + K9 + K15 + K17 | 30 | 12 |

What fails is narrow and repeatable: a top layer that fills between about a quarter and three quarters of its row after a pour. Under H1 + K7 + K8 + K9, none of the 24 generated pours of 3 and 6 cells of water rests, and all 8 pours of a full row beside the well rest sorted. Water laid on mercury (A7) rests under every set and under the laws in force.

## The conclusion

The three pumps are not three faults to be cured by three bands. They share one cause. Stages 7, 13b and 14 act through fields that every particle within reach reads in the same substep, so a move the state calls for by one particle is made by two or three, and the state after it calls for the reverse. A band as wide as a particle accepts the cell that is one particle off. It does not accept the cell that is two off, and the push still throws the pair at the face.

A cure needs each face to pass at most what the state calls for. That means choosing which particle moves, on the way out of a cell and on the way in: a gather over the cell's list, in the correction, the buoyant push and the advection alike. That is another design of those three stages, not a law added to them, and it was not built.

Until then:
- a pool that is laid rests;
- a pool poured as one liquid rests where the amounts fill whole cells;
- a full row of the light liquid poured beside the well rests sorted;
- a poured pool that leaves a partial top layer does not rest.

## How to rerun

In a scratch copy of `d3df064`, never in the working tree (the patch is against that commit and the tree has moved on):

```sh
git worktree add <scratch> d3df064
cd <scratch>
git apply <repository>/tests/perf/liquids/poured_pools/laws-and-probes.diff
godot --headless --import --path .
# the family's criteria for some scenes under a set of switches ("0": the laws in force)
godot --path . --headless --script tests/probes/c3.gd -- "1,3,4,6" fill:11/16=300 a8=300 a1=400
# one column of the smallest churning scene, substep by substep
KNOBS="1,3,4,6" godot --path . --headless --script tests/probes/d3.gd -- t3:1 100 40 6 8
```

- The first argument of `c3.gd` is the set of switches by number, then `scene=ticks`. The other probes take the set from `KNOBS`.
- The scenes are named in `tests/probes/scenes.gd` (`by_name`): `fill:k/16`, `a1`, `a3:0` to `a3:5`, `a5` to `a8`, `gen:depth:cells:nozzle:rate`, `lay:eighths`, `pw:nozzle:cells`, `t3:1` to `t3:3`, `a1w`.
- Each probe's header says what it prints. Where a header names `run16b.sh`, that was a shell wrapper of the commands above.
- The figures are deterministic: the first command prints `rest 24` for the fill, the second starts `0: up 0a Hg0 W0 | low 72F Hg56 W16 corr -4096`.

## What is not in the tree

- No switch and no probe. `src/liquids/liq_knobs.gd` and `tests/probes/` exist in the patch alone; no `.gd` file is in this folder.
- No law, constant or stage changed. The laws in force are those of `d3df064`.
- The raw logs (`task-16b-probe.log`, `task-16b-laws-probe.log`, `task-16b-traces-probe.log`). They were in the plan's workspace, deleted after the final review. The three reports carry their figures.
