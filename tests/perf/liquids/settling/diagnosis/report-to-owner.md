# The six lost gates of Task 14: causes, remedies tried, and the decisions that are yours

Date: 2026-12-14. Round: the owner's "a" at the pause after Task 14 (trace the causes first; Task 14 stays uncommitted; the GPU port waits).
Nothing in the repository changed in this round: HEAD 58e9400, the same 30 status entries and the same diff stat as at the hand-back (21 files, 3505 insertions, 657 deletions). Every remedy below was tried on a scratch copy outside the repository (ruling R206) and measured with the settling probe against the arm of record M1 (`tests/perf/liquids/settling/logs/m1`).
Records: `diagnosis/controller/notes.md` (the running record, every figure below), `diagnosis/controller/variants_all.diff` (the scratch changes), `diagnosis/controller/*.log` (the runs), `diagnosis/two-liquid-report.md` (the two-liquid seat's report).

## The outcome in one table

The probe's whole-arm gates pass, laws as built against the three packages measured in full (no script error in any run; the candidates' passes lack the `width` set, see "Not run"):

| package | gate lines that FAIL | which |
| --- | --- | --- |
| laws as built (M1) | 6 | H7 eruption; K1 slack; K1 outside; K8 pours2 (both pours); H8 game (two scenes); H4 odd (the sealed box) |
| small package: A + B | 4 | K1 family (52 scenes within 50 ticks, floor 53; M1 54); K8 pours2 (one pour, sorted +40 against 30); H8 game (one scene); H4 odd |
| full package: A + B + C | 2 | H8 game (two scenes); H4 odd |

- A: in a cell that holds liquid, the cell's leading substance is chosen among its liquids and sediments, not its gas (stage 3).
- B: a particle takes no change from a velocity field that is itself at rest before and after the solve (stage 13).
- C: a top cell under half full is not empty space to the pressure solve: the liquid resting in it, where it is borne from below, presses with its fill's share of a cell's head, and its face weighs by the same share (stages 8 and 9).

With the full package nothing that passes under the laws as built is lost, and beside the four gates cleared: the family has all 58 scenes at rest within 50 ticks (54), K3 reads 66 of 66 pools flat under a sixteenth (64, the floor), the plain pours hold no cell over at any of their 732 substeps, sand erosion is unchanged (first landing speed 85 248, bound 64 210), the sink timings are on their derived ticks, and the 72-row columns pass.

## Per failure

### 1. H7, the mercury jet (`eruption:mercury`, 17 particles thrown to the cap)

- Cause (proven; already in the liquids record with counterfactuals, reproduced here): a FLUID cell where a gas's amount ties or passes each liquid's names the gas its leading substance (R23's ranking; air has the lowest id). The liquid the cell below carries is then weighed as that gas (R24), the cell's inverse density reads 54 625 975 against 65 536 for water, and the solve throws the liquid around the cell.
- Remedy A (tried): the ranking leaves gas out of a cell that holds liquid or sediment. Result: no particle at the cap, the bubble moves by its own buoyant term (3272 and 3275 q). Side effects measured: none; `motion`, `trap`, `heap` and the six game scenes end hash for hash as M1 under A alone.
- Yours to decide: A amends R23's ranking (a design sentence and stage 3; on the device, two banks of the per-substance sum in stage 2 and the choice of bank in stage 3).

### 2. K1 slack (the still column never sleeps)

- Cause (proven by a counterfactual): the pressure solve stops within one quantum (P_SETTLE_Q) and leaves 67 to 205 q of gravity standing on each face of a deep column. A particle at rest is zeroed by the rest rule; a particle already above the rest speed takes that push every substep through the FLIP share and is held at 800 to 1350 q. Set every velocity to zero once and the same pool sleeps for good.
- Remedy B (tried): where the sampled field is under the rest speed in both axes before and after the solve, the particle takes no change from it. Result: the column is at rest at tick 21 under the small package and at tick 15 under the full one (bound 60).
- A wider form (any change under the rest speed is no change) was rejected: it disturbs live flow (the water pour then rests late and overfills a cell for a tick).
- Side effects of B measured with A (the small package): plain pours 8 of 8 (rest at 84 and 92), motion, heap, trap, order, flips, sink, deep unchanged in their gates; the family loses K1 by one scene (52 within 50 ticks, floor 53).

### 3. K1 outside (`lay:4:m`), H8 `game:poured`, and the boxes that never sleep: one cause

- Cause (proven for the 16-wide box and the mercury-under-water layer; the design's own risk 4): a cell is FLUID from half full and AIR below, and stages 8 and 9 give an AIR cell pressure 0 and no weight. So a top cell counts as a whole cell's head once it is half full and as nothing just under. A top row that levels to about half a cell flips type cell by cell (about 800 flips in 20 ticks in the 16-wide box) and the head step drives a churn that feeds itself. Over mercury the step is 44 226 under an AIR cap against 9 376 under a FLUID one, which lifts 385 284 q of mercury out of a flat row in four ticks.
- How bad as built: `game:poured` run on to tick 260 never rests: 70 to 110 particles keep moving for more than 200 ticks after the pour stops, the pool's spread between a fifth and more than half a cell.
- Remedy C (tried, four parts): an AIR cell that holds liquid (6) presses with fill / half-a-cell of a resting cell's pressure, so the head is continuous at the type threshold; (7) its face with a FLUID cell weighs by the same share; (8) only where the liquid is borne (wall, floor or FLUID below); (9) only the liquid at rest presses (particles under the quiet speed, the constant S5 already uses).
- Result: `lay:4:m` at rest at tick 26 and never unsorted (M1: not at rest in its run); the half-cell boxes sleep (water 27 / 98 / 317 / 536 ticks at 16 / 33 / 64 / 90 columns; 2 type flips in the whole run of the 16-wide box) where none slept in 400 or 800 ticks; `game:poured` stops moving at tick 93 and is asleep from 104 with a spread of 31 715 q.
- Why parts 8 and 9 are there (each from a measured failure): without 8, liquid in flight pressed sideways and one family scene blew up (three script errors); without 9, the stream's own column pressed on the pit under it and a cell stood at 1.4 cells for a tick's end (H4 lost in the mercury pour).
- Two other forms of part 9 were measured and lose a hard gate: "a particle presses unless it falls faster than a tick of free fall" and "unless it falls faster than the quiet speed" both overfill the cell under the water stream for one or two substeps (16 694 q and 71 321 q past the line). The quiet form stays under the line at every substep (nearest 12 213 q; laws as built 9 175 q).
- Cost: C changes the pressure's free surface in stages 8 and 9. It needs a design amendment, hand-derived unit tests, a proof that its products fit the word bounds, one more per-cell quantity for the device (the fill at rest), and a run of record. The GPU port of these stages has not started, so this is the cheapest moment for it.

### 4. K8 (two-liquid pours: sorted within 30 ticks, asleep within 100)

- Causes: (a) the same head step (cause 3) delays the sort; (b) one ledge bead carried off by a single whole swap at tick 227 is the whole of `pour2:mw`'s "sorted +59" (the pool itself was sorted from +28); (c) after motion ends the pool levels by shares alone, a diffusion whose time grows with the width squared (the design's risk 2): `pour2:wm` has no velocity from tick 193 and sleeps at 284.
- Measured: laws as built +29 / +126 and +59 / +72 (neither meets). Small package: +22 / +53 (met) and +40 / +58 (sorted clause not met). Full package: +21 / +77 and +25 / +63 (both met).

### 5. H8, the game-size set (still fails under every package)

Three clauses, three different things:
- `game:poured`, "the run ends at rest": under the full package the pool is asleep at tick 104; the run ends at tick 90. As built it never rests (cause 3). Missed by 14 ticks of the levelling tail (risk 2), with nothing moving after 93.
- The layering clause in both scenes ("a 64th of water in row 69 under a 64th of mercury in row 68"): the interface is one particle grainy. A lone bead's passage across the interface is a mirror state of value 0 to the settle potential, and no candidate move carries a part of a particle (the two-liquid seat's cause C2). The clause asks for a 64th of a cell; a particle is an eighth to a twelfth.
- Proposal: re-word the layering clause at the laws' grain (one particle), and read `game:poured`'s rest against the stop plus a bound from the wired tree (as the design's sentence on floors allows) or lengthen the run. A new law that lets a share found its receiver would be the other way; it is the largest change on the table and was not run.

### 6. H4, the sealed box (`odd:sealed`)

- Cause (proven; no fault of the stage): 25.5 cells of water laid in a sealed 24-cell box. With no free surface the pressure stands symmetric about zero, and S6 weighs an excess by `max(0, p)`: the excess stands in the upper rows, level to the dead band, one particle a cell, and the dead band's unevenness puts five cells 3 000 to 4 400 q past "a cell and a particle". No law can meet H4 in a closed region laid with more than its room.
- Proposal: re-word the scene's verdict (at rest, H1, H3, the over level to the dead band within the rows that hold it). No law changes.

## Found beside the six (no gate, your call)

- The gas trap's check cannot tell the law C11 from its absence (the mutant passes: the particles are 786 432 q, so the bunched cell is under "a cell and a particle"). Proposal: read the fullest corridor cell against one cell.
- The sixteen width boxes were laid exactly on the half-cell threshold, so they measured cause 3, not the levelling tail they were made for. Proposal: re-lay at three eighths a column and keep one at exactly half as the threshold's own probe. Re-laid and under the laws as built they sleep at 21 / 42 / 95 / 224 ticks (water, 16 / 33 / 64 / 90 columns).
- The two ash tests: the bed test fails only on "every floor cell holds exactly a cell of water" (the cells hold 1 047 598 to 1 048 538 q, inside the share's dead band). The pile test ends untidy under the built phase order (ash under water in the well, water left on a ledge); with the vertical phases first it ends tidy, but that changes S2's order for every scene and I do not propose it on one scene. A behaviour question: floating ash level with dry ledges is spread onto them like any liquid. Proposal: re-derive both ends by replay with the words changed.
- The size rule stays on (the builder's evidence) and R24 stays (C5): nothing in this round argues against either.

## Not explained, not run

- Not explained: why arm M3 meets `game:laid_scaled`'s layering clause; why the count of two-liquid family scenes with an interface row differs as it does (8 of 47 as built; 10 under the small package; 15 under C without part 9; 11 under the full package; 23 under the tick-of-free-fall form); why a pool freezes in the slope it does; risk 19 (50 of 66 scenes differ from spike 4's AX); why `deep:Water` is still moving at its end (1 300 particles under the full package, 5 317 as built; the set has no rest gate).
- Not run under any candidate: the probe's `width` set (17 scenes, H1 to H5 only; 5.8 hours of process time, three of them the vessel). Nine of its boxes were run by a trace script that reads first sleep and script errors, not the gates.
- Every figure is from a scratch copy with the remedies behind switches. Before anything is adopted it is built on the real tree by the plan's rules (design text, failing tests first, hand derivations) and measured by a run of record.

## Corrections I made to my own statements during the round

- "The tail is about three times slower with the size rule on": wrong as a general claim; arm M2 has the size rule on and no tail. The tail's length follows the slope the pool froze in.
- A first patch for parts 6 and 7 did not apply, so two runs tested nothing; re-applied and re-run.
- My substep trace of the pours counted "overfull" against the wrong line, and my first correction of it was wrong too. The exact measure (the probe's own rule at each substep) replaced both: the quiet form is clean at every substep.
- My "hash-equal" counts for `heap` and `trap` came from a miscounting pairing; checked field by field, the statements hold.
- Three launches of mine failed on my own script or shell errors (a parse error, a word split, a wrong field); none under `-d`, no crash report (the count of Godot reports is unchanged: four of Dec 13, one of Dec 11), each re-run.

## My recommendation

Adopt the full package (A, B and C in its quiet form) as an amendment to the settling design, built and measured properly, together with the re-wordings of items 5 and 6 and the three "beside the six" proposals. Reason: one proven cause (the head step at the half-cell threshold) stands behind three of the six failures and behind a game-size pour that never rests, the full package is the only one measured that loses nothing, and the device port of stages 8 and 9 has not begun.
The small package alone is the cheap alternative: two local changes, three gates cleared, but the game-size pour still churns for good and the family loses a counted gate by one scene.

Rough cost of the full package: a design amendment and a plan task (controller), one law implementer and one source reviewer (both at the high tier by your model rules), about a million tokens in all, and one run of record (about a night of machine time at four processes, the `width` set being most of it).
