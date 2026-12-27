# Poured pools: do they rest and sort? (plan Task 16b, 2026-11-11)

**The question.** Scenario 2 of the liquids design (section 9) asks that water poured onto mercury settle with every mercury particle under every water particle in its column, an interface of one row, and the solver asleep. On the twin a poured two-liquid pool did not come to rest. Why not, and is there a set of laws under which poured pools rest and sort?

**The answer.** Three pumps were found. No set of laws was found under which poured pools both rest and sort. No law was built from this work (ruling R89): scenario 2 is tested as water laid on mercury (`scenario_2_water_laid_on_mercury`), and what to do about the poured pool is the user's decision.

The three reports and the patch are of the laws at `d3df064`. One law changed after them: since ruling R91 a split's half stays in its particle's cell. The first section below is read under the laws now in the tree. Everything after it is the reports', under the laws of `d3df064` and under candidate laws that were not built.

| file | what it holds |
| --- | --- |
| `step-1-mechanisms.md` | why a poured pool does not rest: three pumps, the third traced in outline |
| `step-2-laws.md` | the candidate laws K1 to K18 against a family of 58 scenes: no set passes |
| `step-3-traces.md` | three traces to a mechanism each, and the family once more |
| `laws-and-probes.diff` | the candidate laws as switches and the probes' sources, a patch against `d3df064` |

## What holds under the laws in the tree

Note of 2026-12-27 (the settling plan's Task 21): "the laws in the tree" in this section are the laws before the settling design (`docs/superpowers/specs/2026-11-23-liquid-settling-design.md`), whose settle stage was committed to the twin on 2026-12-21 (`4aee27a`) and which runs the flat law of its amendment 3 on the twin since 2026-12-26 (`2e12d47`) and on the device since 2026-12-27 (`969507b`). What holds under the settling design's laws is the settling probe's record, `tests/perf/liquids/settling/REPORT.md`: on its run of 2026-12-26 both two-liquid pours sort and come to rest (gate K8) and the family of 58 is at rest in 58 of 58 (`tests/perf/liquids/settling/logs/amendment3/h9/gates.txt`).

Read with the record's probe on the laws in force with ruling R91's split (the last lines of "How to rerun"), over 300 ticks unless said.

- **A level laid layer rests, and no particle in it ever moves.** A full row of water over the full mercury row is asleep from tick 13 (the suite's `layered_pool_at_rest_stays_at_rest`), and level layers of 2, 4 and 6 eighths of a cell from ticks 12, 13 and 13. Before ruling R91 the level layers of 4 and 6 eighths did not rest within 200 ticks (87 particles moving at up to 33_239, and 49 at up to 8_998, in step 2's control): what stirred them went with the split's half that crossed a border.
- **Laid unevenly, the layer of 6 eighths settles and rests; those of 2 and 4 eighths do not.** Laid as whole cells from the left ledge (`lay:6:m`), 6 eighths of the row runs out and is asleep from tick 38, sorted; it is the suite's `scenario_2_water_laid_on_mercury`. The layers of 2 and 4 eighths laid the same way (`lay:2:m`, `lay:4:m`) do not rest in 300 ticks (54 particles moving at up to 44_668, and 80 at up to 51_709), nor does water at 6 eighths on six cells beside five empty (`t3:1`: 93 moving at up to 23_941).
- **No poured two-liquid scene tried rests**, 13 of 13: the acceptance pour A1 (107 particles moving at up to 35_567), A3:4, A5, two generated pours of 3 and 6 cells, and the eight pours of a full row of water beside the well (0 of 8 at rest; 94 to 219 particles moving, largest speeds 5_897 to 51_440). The laid full row disturbed by one tick of the stream (A8) does not rest either (94 moving at up to 7_498).
- **A pool poured as one liquid rests where its particles fill the interior cells to within the band, and need not otherwise.** The fill at half a cell a tick is asleep from tick 25. At 11/16 of a cell a tick it does not rest within 300 ticks (4 particles moving at up to 2_433).

## What the candidate laws did (none of them is built)

The candidates, as switches K1 to K21 in the patch: bands a particle wide on the pull and the push (K1, K6, strict in K17); particles of at most the spawn amount (K3); the fit test (K4); two afloat clauses of step 1 (K2, rejected there, and K5); exchange of the two liquids through a full cell (K7, K9, K16); levelling of a held particle toward a lower place in five forms (K8, K18 to K21); a fill shared across faces and a correction kept out of the velocities (K10 to K12); every particle at its own weight (K13); a buoyant drift without momentum (K14); the free surface placed by the fill (K15). H1 is K1+K3+K4+K6.

Single laws ran on a short list of three scenes. Seven sets ran on a family of 58 scenes (11 one-liquid fills, 11 two-liquid scenes of step 1, 36 generated two-liquid pours), 250 to 400 ticks each:

| candidate laws, over those of `d3df064` | at rest | every criterion met |
| --- | --- | --- |
| H1 | 32 | 12 |
| H1 + K7 + K8 + K9 | 24 | 18 |
| the same + K13 | 21 | 18 |
| H1 + K7 + K9 + K13 + K14 | 26 | 15 |
| the same + K17 | 27 | 15 |
| K3 + K11 + K15 | 38 | 4 |
| H1 + K7 + K9 + K15 + K17 | 30 | 12 |

The class no set cured is the pour that leaves a top layer between about a quarter and three quarters of its row. Under H1 + K7 + K8 + K9 none of the 24 generated pours of 3 and 6 cells of water rests, and all 8 pours of a full row beside the well rest sorted; under H1 alone 7 of those 8 do. None of these sets is in the tree, where those 8 pours do not rest.

## The three mechanisms (step 1)

1. **The band against the particle (M1).** Stage 7's correction moves nothing while a cell is within 2 percent of a whole cell. A particle is 4 to 12 percent of a cell. An interior cell that no whole number of particles brings within the band is pushed when it is over and pulled when it is under, in turn. Scenario 1's fill rests at half a cell a tick, where 24 particles are one cell exactly, and does not at 11/16 of a cell a tick. A cell outside the band can still rest where its push reaches no particle: step 1 has two such fills.
2. **The hole pump (M2).** The pull draws liquid into an under-full cell. A hole in the mercury layer under water is filled with water. Stage 13b's buoyant push sends the water back up, and the hole is open again.
3. **The vent (M3).** An over-full mercury cell under a thin water layer is relieved upward. The particles at that face are mercury. They are thrown into the water row and fall back. Step 1 traced this one in outline.

That the flux of M2 and M3 goes by the lightest face is step 1's reading of the pressure solve, not a measurement.

Step 3 traced two things under them, substep by substep:
- The cell type is binary at half a cell, and a FLUID cell carries a whole cell's head. A one-liquid layer whose cells straddle half a cell sheds sideways and swaps sides of the threshold: 128 of 150 sideways crossings in the traced window were of this kind.
- The push at an excess of one particle throws the two particles lying at the face, and the fit test admits two particles into room for one. Each move is right for one particle and is made by more than one. This is from one column of the smallest churning scene, under two sets.

## The conclusion

Step 3 reads the pumps as sharing a cause: stages 7, 13b and 14 act through fields that every particle within reach reads in the same substep, so a move the state calls for by one particle is made by two or three, and the state after it calls for the reverse. A band as wide as a particle accepts the cell that is one particle off. It does not accept the cell that is two off, and the push still throws the pair at the face.

That reading has three reservations, which the reports carry. The many-particle cycle was traced in one column of one scene; the pours' churn is taken to be the same cycle and was not traced again. The half-cell threshold is a second cause, traced in one liquid. And two outcomes of step 2 are marked not understood there: why a two-liquid partial layer never rests once exchange is on, and why pours over the well differ from those beside it.

If the reading is right, a cure needs each face to pass at most what the state calls for. That means choosing which particle moves, on the way out of a cell and on the way in: a gather over the cell's list, in the correction, the buoyant push and the advection alike. That is another design of those three stages, not a law added to them, and it was not built.

## How to rerun

In a scratch copy of `d3df064`, never in the working tree (the patch is against that commit and the tree has moved on). `d3df064` is a commit of this branch's history, so the patch's base stays reachable while the history is kept.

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
- The scenes are named in `tests/probes/scenes.gd` (`by_name`): `fill:k/16`, `a1`, `a3:0` to `a3:5`, `a5` to `a8`, `gen:depth:cells:nozzle:rate`, `thin:eighths:m` and `thin:eighths:w` (a layer laid over mercury or over water), `lay:eighths`, `pw:nozzle:cells`, `t3:1` to `t3:3`, `a1w`.
- Each probe's header says what it prints. Where a header names `run16b.sh`, that was a shell wrapper of the commands above.
- The figures are deterministic: the first command prints `rest 24` for the fill, the second starts `0: up 0a Hg0 W0 | low 72F Hg56 W16 corr -4096`.
- The scratch copy has the split of before ruling R91. To read a scene under the laws now in the tree, copy the tree's `src/liquids/twin/stage_merge_split.gd` and `src/liquids/liquid_constants.gd` over the scratch copy's and pass `"0"` as the set: `thin:4:m=200` then prints `rest 13`, where the scratch copy as patched prints no rest, and `lay:6:m=300` prints `rest 38`.

## What is not in the tree

- No switch and no probe. `src/liquids/liq_knobs.gd` and `tests/probes/` exist in the patch alone; no `.gd` file is in this folder.
- No candidate law. The one law that changed since `d3df064` is ruling R91's, the split's half staying in its particle's cell, which the review of this work raised; the others in force are those of `d3df064`.
- The raw logs (`task-16b-probe.log`, `task-16b-laws-probe.log`, `task-16b-traces-probe.log`). They were in the plan's workspace, deleted after the final review. The three reports carry their figures.
