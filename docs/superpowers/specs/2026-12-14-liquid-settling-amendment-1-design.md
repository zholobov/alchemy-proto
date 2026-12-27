# Liquid settling, amendment 1: the leading substance, a field at rest, resting liquid under half a cell, and the weight of two liquids

Date: 2026-12-14. Revision 2. Status: **approved by the owner on 2026-12-15** (builder-checked, section 13; the owner's answers to section 12's two questions are in section 4, item 5). Its plan is `docs/superpowers/plans/2026-12-15-liquid-settling-amendment-1.md`. The first draft was not approved: the owner asked for checks before deciding, the checks found its law S23 to be a regression, and the owner then chose one more bounded round on the one rule left open (section 4). This revision is the outcome of that round. It keeps S19 to S22 as drafted, withdraws S23, and adds two laws, S24 and S25. Under them every state laid by hand comes to rest and every gate is met but one clause of K8 in one pour, which is over its bound by the share tail (8.8, risk 32). The first draft is kept as a record at `tests/perf/liquids/settling/diagnosis/amendment-1-draft-1.md`. Nothing was built from this document before its approval.

It amends the settling design (`2026-11-23-liquid-settling-design.md`, "the design" below, cited by section) and through it the liquids design ("liquids"). Where the design and this document differ, this document stands once approved, and the plan's documents task writes it into both (section 10). The evidence is the measured arm of the wired tree (the plan's Task 14, arm M1: `tests/perf/liquids/settling/logs/m1/`), the diagnosis round, the owner's five checks and the round on the two-liquid pressure. The records are kept at `tests/perf/liquids/settling/diagnosis/`: `controller/notes.md` (the running record, every figure below and its log), `controller/scratch_tree2_all.diff` and `controller/candidate3q_mass_tree3.diff` (the scratch changes), `controller/*.log`, `controller/arm_*/` and `controller/*.gd` (the runs and their scripts), `report-to-owner.md`, `two-liquid-report.md`.

**Every figure marked "scratch" was measured on a copy of Task 14's working tree with the laws behind switches (ruling R206), not on the tree; "as built" is the wired tree, arm M1, or the scratch copy with every switch off.** This document names its laws S19 to S25 (S23 is withdrawn and its number is not reused), its bounds N10 to N15 (N12 went with S23), the controller's calls C12 to C23 and its risks 20 to 38, continuing the design's numbers; the gates keep their names and K10 is added.

## 1. Intent

The wired tree fails six of the settling probe's 103 gate lines (arm M1: R24 on, the size rule on). The owner chose to have the causes traced before the GPU port, then asked for this amendment. Traced, the six are five things:

| lost gate line | cause | standing | what this amendment does |
| --- | --- | --- | --- |
| H7, the eruption: 17 mercury particles at the speed cap | a `FLUID` cell in which a gas ties or passes each liquid names the gas its leading substance (R23's ranking), and the liquid it carries is then weighed as that gas (R24): `rho` 1 258, `inv_rho` 54 625 975 against water's 65 536 | proven (liquids' record, and two counterfactuals) | S19 |
| K1, the slack probe: the still column never sleeps | the solve stops within one quantum and leaves 67 to 205 q of gravity standing on each face of a deep column; a particle already moving takes that through the FLIP share every substep and is held at 800 to 1 350 q | proven (every velocity set to 0 once: the pool sleeps for good) | S20 |
| K1, the eight outside: `lay:4:m` awake | two things. A cell is `FLUID` from half a cell and `AIR` under it, and an `AIR` cell is empty space to stages 8 and 9 (the design's risk 4). And a dense cell reads its weight through the mean of its own and its upper neighbour's inverse densities, so mercury under a `FLUID` water cell reads 9 376 and the same mercury under a film just under half a cell reads 44 226 | proven (the 16-wide box; the mercury-under-water layer; the cell dumps of section 5.7) | S21, S22 and S24 |
| K8, both two-liquid pours: sorted and asleep late | the same two | supported by traces; in scratch both pours sort in time and one is asleep 10 ticks late, by the share tail (8.8) | S21, S22, S24, S25; K8's sleep clause is read apart from its sort clause (C22, which the owner took) |
| H8, the game's size: `game:poured` never rests; the layering clause in two scenes | the same two keep the pour churning (run on to tick 260: 70 to 111 particles moving throughout); the layering clause asks for a 64th of a cell where the laws level a dense liquid's surface to one particle | proven for the churn; the grain proven on hand-built states | S21, S22, S24, S25; the clause and the scene's window re-worded (C12, C13) |
| H4, the sealed box | 25.5 cells of water laid in a sealed box of 24: no law can hold a cell to "a cell and a particle" there | proven | the scene's verdict re-worded (C14) |

The round on the two-liquid pressure found a sixth thing, which no gate scene holds and which the laws as built never bring to rest:

- **A row at the interface of two liquids whose cells lead differently has no rest state as built.** R24 weighs a held minority particle as its cell's leading substance, so a cell with 3 eighths of mercury under water reads as a cell of water and one with 5 eighths as a cell of mercury: a step of 12.5 cells of water's weight between two neighbours whose contents differ by a quarter of a cell. Laid so (3 and 5 eighths in the two halves of a row, or in alternate columns, or 1 and 7), the row is still churning after 150 ticks with 267 to 367 particles holding a velocity and 233 370 to 614 532 q of mercury thrown above its row. The same holds of iron filings under water and of mercury under oil; acid under water and water under oil rest, their densities being close.

Five laws change, all outside the settle stage: stage 3's choice of a cell's leading substance (S19), stage 13's blend where the field itself is at rest (S20), what a partly filled top cell is to the pressure in stages 8 and 9 (S21, S22), the weight of a vertical face between two `FLUID` cells (S24), and the density a cell holding two liquids presses with (S25, which amends R24 for liquid and sediment). The settle stage's own laws S1 to S18 stand as written, and so does the size rule.

## 2. Goals, non-goals, anti-goals

Goals, added to the design's G1 to G6:

- G7 Each of the six lost gate lines is met, or re-worded with what the laws give and why the old words asked for something else (section 8), and no line the wired tree passes is lost.
- G8 For liquid at rest the head a column passes down is continuous in the fill of its top cell: no step at half a cell.
- G9 The pressure of two liquids at rest has a rest state for every arrangement of them in the cells of a row, and it is the level one: no step in a cell's weight as its mix passes a half.
- G10 What R24 was written for is kept: a lone drop of a dense liquid that a floor or a layer holds sleeps where it lies, at any size a particle can have.
- G5 stands: the stream, the splash, the bubble's rise, the paced sinking of a minority particle (K9) and the washing of sand as under the laws as built.

Non-goals, each named:

- An exact sub-cell head. S22's head rises twice as fast as the fill under half a cell and not at all above it (5.7).
- The true weight of a mixed cell on the cells under it. Under S25 a cell passes down the density it presses sideways with, which is under its mean density where the denser liquid is the smaller part and over it where it is the larger (5.7, risk 33). Rest states are the level ones either way.
- An interface between two liquids finer than one particle, or a hand-laid step between two liquids of nearly one density levelled at all. Both are the settle stage's grain, the same under every pressure law tried (8.1, risk 27).
- The share tail on a wide pool (risk 2). Unchanged, and it now carries more of a two-liquid pour's last levelling (risk 32).
- Performance, as in the design.

Anti-goals:

- K15, or any law that changes the head of a `FLUID` cell of one liquid. A top `FLUID` cell keeps its whole cell of head: that is what the stream's landing cell and the washing of sand lean on (the design's 6.1).
- A term keyed to a situation ("the top row", "under a stream", "over mercury", "on the floor") where a statement about fills, kinds, densities and speeds would do. Candidate 2 of the round told a floor from a layer and failed for it (3.5).
- A weight that turns on which substance leads a cell. That is the cause this revision removes.
- A gate passed by loosening its figure. A re-worded verdict says what the laws give by derivation and is measured before it is written.

## 3. The approaches, as measured

### 3.1 The packages

All scratch, each over the probe's sets, with no script error in any run, against arm M1. The gate passes of the second and third columns form 93 of the 103 lines (the `sliver` set's five were run on their own and pass; the `width` set's five were not run); this document's forms 98 (every set but `width`, whose sixteen boxes were run and compared apart, 3.6).

| | as built | S19 + S20 | the first draft: S19 to S23 | this document: S19 to S22, S24, S25 |
| --- | --- | --- | --- | --- |
| gate lines that fail | 6 | 4 | 2 | 3 |
| which | H7; K1 slack; K1 outside; K8 both pours; H8 two scenes; H4 sealed | K1 family; K8 one pour; H8 `game:poured`; H4 sealed | H8 (the layering clause in two scenes, `game:poured` not asleep by its run's end); H4 sealed | H8 (`game:poured`: the layering clause, and not asleep by its run's end); H4 sealed; K8's sleep clause in `pour2:wm` |
| the eruption, particles at the cap | 17 | 0 | 0 | 0 |
| the slack probe, at rest (bound 60) | never | tick 21 | tick 15 | tick 15 |
| `lay:4:m` | awake | at rest at 197, sorted from 174 | at rest at 26, never unsorted | at rest at 26, never unsorted |
| `pour2:wm`: sorted, asleep after the stop (bounds 30, 100) | +29, +126 | +22, +53 | +21, +77 | +24, **+110** |
| `pour2:mw` | +59, +72 | +40, +58 | +25, +63 | +14, +42 |
| `game:poured` (the spigot off from tick 40) | never rests: 70 to 111 moving to tick 260 | still 67 moving at tick 260 | last motion tick 93, asleep from 104 | last motion tick 72, asleep from 117 |
| its interface at rest | | | a step: 64 094 to 71 662 q of mercury a cell above the row over eleven columns | at most 25 391 q of mercury a cell above the row, over ten columns |
| `game:laid_scaled`'s interface at rest | a bead of 105 352 q over a full cell, pockets of water to 131 341 q | | 95 320 q of mercury above the row, 58 407 q of water in it | one row to the quantum |
| the family, at rest within 50 ticks (floor 53) | 54 of 58 | 52 | 58 | 58 |
| K3, the surface under a sixteenth (floor 64 of 66) | 64 | 64 | 66 | 66 |
| the plain pours, at rest after the stop (bound 50) | +36, +47 | +24, +32 | +25, +35 | +25, +35 |
| the sandbox vessel, at rest after its stop (no bound) | +194 | +71 | +60 | +79 |
| the deep column of water, run past the probe's 60 ticks | not run on (5 317 of 5 657 particles moving at tick 60) | | asleep from tick 102 | asleep from tick 127 |
| K7, the first landing speed (needs 64 210) | 85 248 | 85 248 | 85 248 | 85 248 |
| K9, the sink scenes on their counts | all | all | all | all |
| the heap, the trap | | hash for hash as built | hash for hash as built | hash for hash as built |
| a water film with a dry edge on a mercury pool (by hand) | asleep from tick 1 to 18 | not run | **never rests** | asleep from tick 1 to 18, the mercury still |
| a row of mixed leaders, mercury 3\|5 eighths under water (by hand) | **never rests** | not run | not run | asleep from tick 18 |
| a lone quarter-cell drop of mercury on the floor under water (by hand) | asleep from tick 1 | not run | not run | asleep from tick 1 |

Of the three lines this document's package fails, two are the ones it re-words (C12 to C14), and under the re-worded verdicts both are met in scratch (section 8). The third is K8's sleep clause in one pour: sorted 24 ticks after the stop, the last particle still at 30, asleep at 110 against a bound of 100 (8.8, risk 32).

### 3.2 Within S19: which line of the eruption's cause to cut

- **The ranking (chosen).** Gas is left out of the ranking in a cell that holds liquid or sediment. Scratch: no particle at the cap; the fastest particles 3 272 and 3 275 q, the bubble's own buoyant term and nothing else; `rho` 524 916 (the water row) and 7 078 516 (the mercury row).
- **The loading (not chosen).** R24 does not weigh a liquid or sediment particle as a medium that is a gas. Scratch: no particle at the cap either, but the cell's leading substance is still air, so the bubble takes no buoyant push and does not move in that substep.
- Under either, `motion`, `trap`, `heap` and the six game scenes end hash for hash as built.

### 3.3 Within S20: how wide the still-field rule is

- **Any change of the field under the rest speed is no change (not chosen).** It rests the slack (tick 18) and `lay:4:m` (tick 39), and it disturbs a live pour: slow flow loses the solve's small corrections, and the water pour then rests late and holds a cell over for a tick.
- **A field that is itself at rest (chosen).** The change is dropped only where the field the particle samples is under the rest speed before and after the solve. The plain pours pass 8 of 8.

### 3.4 Within S21 and S22: which liquid presses

Scratch, measured with the first draft's S23 beside them and not run again under S24 and S25; each with S19 and S20 but the first row, which was run without them:

| what presses in an `AIR` cell | the plain pours | `game:poured` | the family within 50 ticks |
| --- | --- | --- | --- |
| all its liquid, borne or in flight | **H4 lost**: the mercury pour holds a cell at 1 321 257 q at a tick's end | no motion from tick 70, sorted from 66 | three asserts in one scene, which were the eruption's cell and not this (section 14) |
| all its liquid, where borne | **H4 lost**: the mercury pour holds a cell 302 239 q past "a cell and a particle" at a tick's end, the pit under the stream; K5 lost in the water pour | no motion at tick 90, sorted from 64 | 54 |
| borne, unless it falls faster than a tick of free fall (39 312) | **H4 and K1 lost** in the water pour (a cell at 1 160 855 q at tick 56; at rest +54) | no motion at tick 90, sorted from 65 | 57 |
| borne, unless it falls faster than the quiet speed | no tick ends over, one substep is, by 71 321 q; **K1 lost** (the water pour at rest +55) | 1 moving at tick 90, sorted from 85 | not run |
| borne and at rest: under the quiet speed in both axes (**chosen**: S21, S22) | 8 of 8; no cell over at any of the 732 substeps of either pour (the nearest 12 213 q under the line; as built 9 175) | last motion tick 93, sorted from 87, asleep from 104 | 58 |

"At rest" is there for measured failures: without it the stream's own column presses on the pit under it. The plain pours hold one liquid, where S24 and S25 change nothing (3.6), so the rows' first column stands for this package too.

### 3.5 The pressure of two liquids: the round

Every form below has S19, S20, S21 and S22 beside it. "The lower cell's weight" is S24. Each was run over every set but `width` (98 gate lines) and over scenes laid by hand; `controller/notes.md` has each run.

| the two-liquid pressure | gate lines that fail | K8: `pour2:mw`; `pour2:wm` | K9 | rows of mixed leaders | films with a dry edge | a lone drop on the floor |
| --- | --- | --- | --- | --- | --- | --- |
| as built: the mean at every face; a held minority weighs as its cell's leader (R24) | 5 | +24, +80; +27, +54 | met | not run (never, with every switch off) | rest | sleeps from 1 |
| the first draft's S23 | 2 of 93 | +25, +63; +21, +77 | met | not run | **never rest** | not run |
| the lower cell's weight; R24 | 4 | `pour2:wm` asleep +128: **lost** | **lost**: mercury through oil 1 991 substeps of 1 221 | **never rest** | rest | not run |
| candidate 1: the lower cell's weight only between cells that lead differently; R24 | 2 | +22, +69; +26, +56 | met | **never rest** | rest | sleeps from 1 |
| candidate 2: the lower cell's weight; a particle held by a layer weighs as itself, by the floor or by nothing as the leader | 5 | `pour2:mw` never sorted: **lost**; K1 and K4 lost | met | rest | rest | a bead of an eighth on a layer sleeps from 35 |
| candidate 3: the lower cell's weight; held by anything, itself; by nothing, the leader | 2 | +16, +52; +21, +44 | met | rest | rest | an eighth from 24; **a quarter never rests** |
| S25 in the scratch's first rounding (5.5 with the floor of the difference in step 3) | 2 | +15, +47; +23, +96 | met | rest | rest | sleeps from 1 at any size |
| **S25 as this document writes it** | 3 | +14, +42; +24, **+110: lost** | met | rest | rest | sleeps from 1 at any size |

In each row with 2, the two lines are the ones C12 to C14 re-word; the last row's third is K8. The first row is S19 + S20 + S22 with the two-liquid pressure as built (5 of 98: K1 and K4 in the family, K3, H8, H4). The last two rows are one law in two roundings of a slab's weight, which differ by a few parts in a million: `pour2:wm` is asleep 96 ticks after its stop in one and 110 in the other, so the law does not hold K8's 100.

What the candidates showed, each the reason for a clause of 5.4 or 5.5:

- The lower cell's weight alone ends the step between a column under a `FLUID` cap and one under a film, and with R24 it pushes a sinking minority particle again (K9).
- Candidate 1 kept the mean inside one medium to spare K9. It passed 96 of 98 lines and would have been proposed on its gates. A row of mixed leaders, laid by hand because reading `stage_mass.gd` suggested it, never rests under it: the cause is R24, not the face.
- Candidate 2 weighed a particle held by a layer as itself and one held by the floor as its leader, to keep the drop on the floor asleep. A floor cell that water leads by a hundredth then reads 1 048 576 beside mercury-led cells at about 7 600 000, and `a3:5` never rests. A law that tells the floor from a layer is the first draft's kind of mistake.
- Candidate 3 dropped that exception. Every gate and every row passed, with the best pour times of any form, and a lone quarter-cell drop on the floor never rests: the bottom pressure of a cell holding a thin heavy layer, pressing its whole side face.
- S25 is candidate 3 with the cell's density read as its thrust (5.5). The drop sleeps and every row still rests; a thin heavy layer is levelled less hard by the flow, more is left to the shares, and one pour's sleep goes past K8's bound.

The scenes laid by hand, under the laws as built and under S25 (first tick of the last sleep in a run of 150; "never" is 150 ticks awake):

| scene (the lower liquid in eighths of a cell) | as built | S25 |
| --- | --- | --- |
| mercury under water, 3\|5 in the two halves of a row; in alternate columns; 1\|7; 0\|8 | never; never; never; never | 18; 8; 23; 31 |
| the same 3\|5 with the row on the floor; at the free surface; both | 18; never; never | 18; 18; 18 |
| 1\|3 and 5\|7 (the leaders agree); 4\|4; 4\|5 alternate | 18; 18; 1; 2 | 18; 18; 1; 2 |
| mercury under oil 3\|5; 0\|8 | never; never | 48; 65 |
| water under oil 3\|5; acid under water 3\|5 | 48; 25 | 48; 25 |
| iron filings, as sediment, under water 3\|5; sand | never; 39 | 71; 71 |
| a water film with a dry edge on mercury, 1\|3, 0\|3, 0\|1, 0\|4 eighths | 18; 6; 1; 9 | 18; 6; 1; 9, the mercury still |
| an oil film 0\|4 on water; on mercury; a water film on acid | 23; 63; 9 | 23; 23; 9 |
| one particle of a quarter of a cell of mercury under water: on the floor; on a full layer of mercury; under oil on a layer | 1; 1; 1 | 1; 4; 8 |
| 5 and 7 eighths of mercury in one cell on a full layer (they slump) | 1; 2 | 3; 3 |
| a water dimple of one and of two eighths in a full row of mercury; a water bead held under a lid in mercury | 1; 1; 1 | 1; 1; 1 |
| a quarter-cell grain of sand, of iron filings, on the floor | 1; 1 | 1; 1 |
| acid under water 0\|8; water under oil 0\|8 (a step between liquids of nearly one density) | asleep from 31 and 36 with the step standing | the same end rows, number for number (risk 27) |

### 3.6 What the package changes where there is one liquid

Against S19 to S22 alone (the same scratch copy, the two new switches off), scene for scene by the final hash: `pours`, `slack`, `heap`, `sliver`, `trap`, `eruption` and the sixteen `width` boxes end the same; so do `game:fill`, `game:fill_10`, `game:calm`, `odd:pocket`, `odd:sealed`, `fill:7/16`, `fill:11/16`, `a1w` and `thin:2:m` (a film under half a cell stacks no two `FLUID` cells). `deep` and `motion` end differently, and K7's figures do not: both hold gas particles in cells over liquid, and the face between such a cell and the liquid under it is one of S24's (risk 34). In `deep:Water` this is measured: no gas is laid there, but air enters the settling column as gas from tick 8 (3 particles at tick 8, 140 at tick 30, 104 at tick 60), the two packages give the same particles tick for tick through tick 7 and part in tick 8, and the only vertical faces of two `inv_rho` in the scene are those of the cells that hold the gas (`face_probe_deep_water_*_62.log`, `gas_origin_deep_water_v0_p.log`). Every scene with two liquids or sediment under liquid ends differently, as intended.

## 4. What the owner decided

1. At the pause after Task 14, offered "trace the causes first" or "accept the six as unmet and go on to the GPU port": "a". The causes are traced; Task 14 stays uncommitted meanwhile.
2. After the round's report, offered (1) the design amendment for the full package and the re-wordings, for approval before any code, (2) the amendment for S19 and S20 alone, (3) no change: "1. for 8 processes instead of 4 - yes". The measuring runs may use eight probe processes.
3. On the first draft: the owner asked for its worst consequences, then declined to decide while so much of it was unrun, and took the controller's recommendation of five checks on the scratch copy. They found S23 a regression (section 14).
4. Offered (1) one more bounded round on the one open rule, at most three candidates, each judged on the film scenes and every gate set, falling back to (2) if none passed; (2) build S19 and S20 alone; (3) stop: "option 1".

What the owner should know of how the round went. Its three candidates were measured and none passed whole: the third met every gate and every hand-built scene but one, a lone large drop on the floor, which is R24's own case. The controller then ran one more arm, an amendment of the third candidate for that one state (ruling R223), beyond the three the owner was told of, and the same law once more in the rounding this document writes (ruling R224). The law of section 5.5 is that fourth form. It does not pass whole either: in the rounding written here one pour is asleep 110 ticks after its stop where K8 asks 100. By the terms on which the round was offered and taken (item 4) it falls back to S19 and S20 alone. This document is written for the other course, which the controller recommends, and section 12 puts the choice. The overrun was reported to the owner with the round's result.

5. Offered the four ways of section 12's first question (this document's laws with C22; candidate 1; the agreed fallback, S19 and S20 alone; the share tail's design first), with the controller's recommendation of the first: "item 1 - your recommended option way 1". And on section 12's second question, whether a step between two liquids of nearly one density is accepted as the settle stage's grain and looked at in the playtest after Task 20: "item 2 - accept". Both on 2026-12-14, after the round's report and before the builder check of this revision. Neither is the approval of this document.

## 5. The laws

### 5.1 S19 The leading substance of a cell that holds condensed matter is condensed (stage 3)

`dominant[c]` is the substance with the largest amount among the cell's liquid and sediment particles where the cell holds any (`fill_liquid[c] > 0`), the lower id on a tie. In a cell that holds gas alone it is as in force: the largest amount over the cell's particles, the lower id on a tie; 0 where the cell is empty. This amends R23's ranking. `cell_sub_amount`, which the merge scatter also reads, is not changed.

The reason is what a gas particle is in this solver: a bubble inside liquid. The atmosphere is not particles. So in a cell with any liquid the medium is the liquid, however much of the cell the bubble takes. What follows for the field's readers:

- Stage 3b: a liquid or sediment particle is never weighed as a gas (S25 reads the field for its unheld clause). A gas particle in a cell with liquid is a minority particle: unsupported it loads the cell with its own density, supported with the liquid's (R24, which stands for gas).
- Stage 13b: a gas particle in a `FLUID` cell that holds liquid has the liquid as its medium, also where the gas is most of the cell, and takes its buoyant push unless the support rule holds it (under an obstacle, or under a layer it does not fit). Stage 13b's own clauses are unchanged.
- `carried_below`, `supported` and the settle stage's flight gate read "the destination's majority" as its liquid wherever it holds any.
- The cell's `type`, `fill_all`, `fill_liquid`, and the layer's own choice of what to draw (formed from the readback's slots, not from this field) do not change.

### 5.2 S20 A field at rest changes no particle by its change (stage 13)

For a particle the stage blends, let `pic_x`, `pic_y` be its samples of the new field and `old_x`, `old_y` its samples of the saved field (stage 5's copies). Where all four are under `REST_SPEED_Q` in magnitude, the blend's FLIP term is 0 in both axes: `vel' = vel + (pic - vel) * (FLIP_DEN - FLIP_NUM) / FLIP_DEN`, by orientation. Otherwise the blend is as in force. The rest rule and the cap follow as in force.

The reason: the rest rule already says a speed under `REST_SPEED_Q` is rest, and it was sized to the solve's slack (the constant's comment: one quantum a cell, summed over the column). A field under the rest speed before and after the solve is a field at rest, and the difference of two fields at rest is that slack, not an acceleration. As built a resting particle is shielded from it by the rest rule and a moving one is not: one particle in one pool has two stable states, 0 and creeping at about 20 times the slack (the slack stands in the new field, so the speed settles at the field's own speed plus 19 times the field's change). Under S20 the creeping particle loses a twentieth of its speed over the field's a substep and is zeroed by the rest rule.

### 5.3 S21, S22 Liquid at rest in a top cell under half full presses (stages 2, 8 and 9)

- **S21 The resting amount.** `rest_liquid[c]` is the sum of the amounts of the cell's live liquid and sediment particles whose velocity is under `QUIET_SPEED_Q` in magnitude in both axes, taken in stage 2 with the cell's other sums. It is at most `fill_liquid[c]`. No stage between 2 and 8 writes a particle word, so it is the sum stage 8 would take.
- **S22 A borne `AIR` cell with liquid at rest is not empty space.** An `AIR` cell `a` presses when `rest_liquid[a] > 0`, `inv_rho[a] > 0`, and it is borne: the cell below it is an obstacle, outside the grid, or `FLUID`. To stages 8 and 9 its pressure is then `p_a = ((rest_liquid[a] * GRAVITY_SUBSTEP_Q) << INV_RHO_SHIFT) / FLUID_FILL_Q / inv_rho[a]`, non-negative operands and floors, in place of 0. Every other `AIR` cell reads 0, as in force. The face between a `FLUID` cell and any `AIR` cell weighs the `FLUID` cell's `inv_rho`, as in force.

The `AIR` cell still has no equation and its `p` word stays 0: `p_a` is a fixed side of the solve, formed once a substep from stage 3's fields and S21's sum, and read by stage 8's sweeps and stage 9. It is not state between substeps. `inv_rho[a]` is the cell's own, by S25 where it holds two liquids.

Why the two clauses, each a statement about any liquid: liquid in free fall bears on nothing (an `AIR` cell over an `AIR` cell has no column under it to stand on), and liquid passing through a cell is not a weight on the cell below (a stream's particles are over the quiet speed, the speed at which the design's S5 already calls a pair loud). "At rest" has its measured failures (3.4). "Borne" stands on that argument alone: the failure the first draft gave for it was the eruption's cell, which S19 cures (section 14).

### 5.4 S24 A vertical face between two `FLUID` cells weighs by the lower cell (stages 8 and 9)

The weight of the face between a `FLUID` cell and the `FLUID` cell under it is the lower cell's `inv_rho`, in place of the mean of the two: in stage 8's two sums and in stage 9's loss, the same value in both. A face between two `FLUID` cells of one row weighs the mean of the two, as in force. Faces to `AIR` cells and obstacles are as in force and as S22 has them.

The reason is the solver's own convention, written into its free surface. A `FLUID` cell under an `AIR` cell meets it across a face that weighs the `FLUID` cell's own `inv_rho`, against a pressure of 0: at rest it reads `(GRAVITY_SUBSTEP_Q << INV_RHO_SHIFT) / inv_rho`, a whole cell of its own weight. A cell's pressure is the pressure at its bottom. The face between a cell and the cell under it therefore spans the lower cell and nothing else, and the liquid that face moves is the lower cell's. With the mean, a cell read its weight through its own inverse density and its upper neighbour's together: mercury under a `FLUID` cell of water read 6 100 for its own cell where under an `AIR` cell it read 44 230, so the pressure at the foot of a column turned on what the cells' upper neighbours were, and a column under a `FLUID` cap and one under a film or under nothing did not balance (`lay:4:m`, `game:poured`, both two-liquid pours). Under S24 every `FLUID` cell at rest reads the pressure of the cell above it plus a whole cell of its own weight, whatever is above.

It is not confined to liquids: a cell of gas particles is `FLUID` by its fill, and the face between it and the liquid under it is one of these. In one liquid with no gas the two `inv_rho` are equal and nothing changes (3.6).

### 5.5 S25 A cell presses with the thrust of its liquid taken as stratified (stages 3b and 3c; amends R24 for liquid and sediment)

For a cell with `fill_liquid[c] > 0`:

1. **The slabs.** Each live liquid or sediment particle of the cell lies in a slab: its own substance's where it is of the cell's leading substance or the support rule holds it (`LiqBuoyancy.rests_in_medium`, as in force: toward an obstacle or the grid's edge, on a packed layer whose leader is not lighter for a sinking particle or not heavier for a rising one, or afloat under an `AIR` cell; the predicate as it stands is the law, "packed" being "the particle does not fit" and "an `AIR` cell" a cell with `fill_all` under `FLUID_FILL_Q` and no obstacle), and the leading substance's where nothing holds it. A slab's amount is the sum of its particles' amounts; the slabs' amounts sum to `fill_liquid[c]`.
2. **Their order.** The slabs lie by `density_q`, the densest lowest, the lower id lower on a tie.
3. **The density.** With `total = fill_liquid[c]`, `below` the amount of the slabs under a slab and `top = below + its amount`: `hb = (below << FRAC_SHIFT) / total`, `ht = (top << FRAC_SHIFT) / total`, the slab's weight `w = ((ht * ht) >> FRAC_SHIFT) - ((hb * hb) >> FRAC_SHIFT)`, and `rho_liquid = (sum over the slabs of density_q * w) >> FRAC_SHIFT`. Non-negative operands and floors. The weights of a cell sum to `FRAC_ONE` exactly (the floored squares telescope from 0 to `FRAC_ONE`).
4. **The mass.** The cell's mass sum (the two words stage 3c shifts) is `total * rho_liquid` plus, for each live gas particle of the cell, its amount times the density R24 gives it: the leading substance's where `rests_in_medium` holds, its own where not. Stage 3c forms `mass`, `rho`, `inv_rho` and the type from the sum as in force.

**C23 Where the steps run on the twin.** Stage 3b (`LiqMass`) adds each gas particle's product to the cell's two mass words, as in force, and each liquid or sediment particle's amount to its slab's entry of a per-cell, per-substance slab bank of `LiquidState` (cleared with stage 1, derived each substep and out of the hash, like `fill_all`). Stage 3c (`LiqDensity`) orders each cell's slabs, forms `rho_liquid`, adds `total * rho_liquid` to the mass words and goes on as in force. This is section 7's split, taken on the twin from the start, so that each twin class leaves the buffers its device stage leaves and Task 16's stage-alone parity needs no twin code moved. The scratch formed all of it in stage 3b; the integers are the same. Membership is read by calling `LiqBuoyancy.rests_in_medium` itself: the scratch's own copy of the rule (`held`) is that predicate clause for clause for a liquid or sediment particle (the builder check, part 3), and one predicate is C21's point.

What it is, in the continuum. Let the denser of two liquids fill the lower fraction `a` of a cell's liquid and the lighter the rest. The pressure in the cell, measured from its top, rises with the lighter liquid's density down to the interface and the denser's below it; its mean over the cell's height is half of `rho_light + (rho_heavy - rho_light) * a * a` (in units of gravity times the cell). That mean is what the cell pushes its side faces with. The solver reads a cell's pressure at its bottom and lets the whole of it act on the side faces, which for a cell of one liquid is twice the mean. So the density a mixed cell must read, for its side faces to be pushed as its contents push them, is twice its mean head: `rho_light + (rho_heavy - rho_light) * a * a`, and for any number of slabs the sum of `rho_i * (t_i^2 - b_i^2)`. A cell of one substance reads its `density_q` exactly, the law in force bit for bit.

Why each part:

- **Held particles as themselves, and no leader in the weight.** R24 hid a held particle's weight behind its cell's leader. That made the lone drop sleep and gave the row with mixed leaders no rest state (section 1). Under S25 the weight of a held particle is its own, placed where it lies, and no comparison of amounts enters it, so the density of a cell is continuous in its mix: 3 eighths of mercury under water reads 2 891 776 and 5 eighths 6 168 576 where as built they read 1 048 576 and 14 155 776.
- **The square.** With held particles weighed as themselves and each cell reading its true mean density (candidate 3 of the round), a lone quarter-cell drop of mercury on the floor under water reads 4 325 376 beside water's 1 048 576 and is pushed sideways without end (never at rest in 150 ticks, faces to 6 360 q a substep): the bottom pressure of a cell with a thin heavy layer, acting on the whole side face, over-reads that layer's sideways push by `2 / a` (against the layer's true push; against the solver's own convention, a cell of one liquid pressed with twice its mean head, by `1 / a`: four times for a quarter). Under S25 the same cell reads 1 867 776, the largest face is 359 q, under the rest speed, and the drop sleeps from the first tick.
- **Unheld particles as the leader.** A minority particle that nothing holds is on its way through the cell at the settle stage's pace (the design's 6.1 took the pressure's push off a dense minority, and K9 counts the pace's substeps). Weighed as itself under S24 it is pushed by the pressure again: mercury through oil took 1 991 substeps where the pace derives 1 221, and its tracer wandered a column. Weighed as the liquid it is passing through, every sink scene is on its count. This is R24's test with its two outcomes exchanged: R24 gave the held particle the medium's weight and the unheld its own.
- **Gas as in force.** A bubble is not a layer of its cell, and stage 13b's push and R24's loading are one predicate by construction; nothing in the round asked for a change.

### 5.6 What stays

The `FLUID` threshold at half a cell and the type; a `FLUID` cell's equation; the weight of a face between two `FLUID` cells of one row, and of every face to an `AIR` cell; a top `FLUID` cell's whole cell of head (K15 stays not adopted); stage 6's gravity and the faces stages 4 and 12 keep; `p` as state and the stopping rule; stage 7; stage 13b and R24 for gas; `LiqBuoyancy.supported` and `carried_below` and their four readers; S1 to S18; the size rule; exact P5 (a pool at rest has constant slabs and a constant `rest_liquid`, so the solve's fixed point is a fixed point as before; H3 holds in every scratch run).

### 5.7 What the laws give, by derivation

- **Continuity at the threshold.** A top `FLUID` cell at rest with nothing above it reads `GRAVITY_SUBSTEP_Q << INV_RHO_SHIFT` over its `inv_rho`. At `rest_liquid = FLUID_FILL_Q`, S22 gives exactly that value for a cell of the same density. At `rest_liquid = 0` it is the law in force. So for liquid at rest the pressure on either side of half a cell differs by a quantum where it differed by a whole cell of head.
- **The head of a column of water**, n full cells under a top cell of fill f, read at the bottom cell in units of `GRAVITY_SUBSTEP_Q`: as built n for f under a half and n + 1 from a half; under S22 n + 2f for f under a half and n + 1 from a half. Continuous and never falling, and not the true n + f: the non-goal of section 2.
- **Two columns at 0.49 and 0.51 on a full row** (water): as built their bottom cells differ by 3 276, five times the rest speed, and the face between the two top cells is driven as hard toward the emptier one, whose cell then turns `FLUID` and the other `AIR`: about 800 type flips in 20 ticks in the 16-wide box, which never sleeps. Under S22 they differ by 0.02 of that, 66 q, under the rest speed; shares level the rest. Scratch: the same box has 2 type flips in its whole run and sleeps at tick 27.
- **Mercury under water, the film growing** (S22 with S24; mercury's `inv_rho` 4 854, water's 65 536). A mercury cell under nothing reads 214 695 936 / 4 854 = 44 230. Under a water film of a quarter of a cell it reads the film's 1 638 more, 45 868 (scratch, read from the cells of `thin:2:m` at rest: 45 865). Under a `FLUID` cell of water it reads the water's 3 276 more, 47 506 (read under `thin:6:m`: 47 499, the water over it at 3 271). As built the last is 3 276 + 214 695 936 / 35 195 = 9 376 (read: 9 378): the mercury's pressure fell by 34 854 as the film over it passed half a cell. Under these laws it rises with the film and is continuous. The first draft's non-goal, the wrong sign of a light film's head, is gone.
- **A row of mercury under water with 3 and 5 eighths in neighbouring cells.** By S25 the cells read 2 891 776 and 6 168 576: they differ by 3 276 800, 3.125 cells of water's weight, which is the difference of their true weights (the squares of fractions that sum to one differ as the fractions do). Shares and the pressure level the row; scratch: asleep from tick 18, no particle of mercury above its row, the columns level to 27 888 q.
- **A lone drop.** One particle of a quarter of a cell (the largest the size rule leaves at a tick's boundary) of mercury in a cell of water reads 1 048 576 + 13 107 200 / 16 = 1 867 776: its excess over a cell of water is a sixteenth of the excess of a cell of mercury. An eighth reads 1 253 376.
- **Under a lid the square is not needed, and does no harm.** A density difference in the row under a lid is balanced by the lid's reaction on each column, where a floor gives none to the row above it (a cell reads its bottom pressure). A water bead of one or two eighths held under a lid inside mercury is asleep from tick 1 as built and under these laws, the largest face 3 q.
- **The still column.** With a slack of 67 q standing in the new field the creeping speed as built is about 20 * 67 = 1 340 q (read: 800 to 1 350 q). Under S20 a particle at 1 350 q closes a twentieth of its distance to the field a substep and is under 655 after 16 substeps at a slack of 67 q, 19 at 205 q; the rest rule then zeroes it.
- **The eruption's cell.** A quarter of a cell of air tying a quarter of water names air as built (the lower id) and water under S19.

Amended 2026-12-27 (the settling plan's Task 21; the plan amendment's Task A3, ruling R244): 8.9's "a column deep enough to hold a particle creeping as built (about fourteen rows by the round's arithmetic; the builder finds the depth)" was an estimate, and the tree as built does not bear it out. The builder's search of column shapes at 60 ticks (`tests/perf/liquids/settling/diagnosis/task-A3-report.md`, its search table; a copy of the plan's report `.superpowers/sdd/2026-11-23-liquid-settling/task-A3-report.md`, which is not in the repository) found no creeping column at 14 rows; the creep is sporadic in size, not monotone in depth or width, and the columns awake at tick 60 were 8 by 44 (2 particles moving, the faster at 914 q), 8 by 48, 8 by 56, 9 by 50 and 9 by 52. The scene built is the one of the fewest cells among them, 8 wide by 44 high: 116 cells in the 35 rows 8 to 42, awake at every one of its 60 ticks as built and asleep under S20 (the unit test `settle_deep_column_creep_sleeps`, `tests/unit/test_liquid_settle_scenes.gd`, whose comment derives the count by hand). Ruling R244 raised the reduced scenes' budget for it ("the creep needs a column of 35 rows").

## 6. Numbers

### 6.1 Constants

None is added. S20 reads `REST_SPEED_Q` (655), S21 `QUIET_SPEED_Q` (16 384), S22 `GRAVITY_SUBSTEP_Q` (3 276), `INV_RHO_SHIFT` (16) and `FLUID_FILL_Q` (524 288), S25 `FRAC_SHIFT` (20), all as they are. The first draft's `AIR_WEIGHT_MAX_Q` was S23's and is not added. No stored word is added or changes its meaning.

### 6.2 Bounds

In the design's manner: every intermediate one 32-by-32 product in two words or a 64-by-32 division, the twin asserting each bound where the value is formed.

- **N10 The resting amount is a word.** `rest_liquid[c]` is at most `fill_liquid[c]`, a word by N1's premise; in an `AIR` cell, the only place it is read, it is under `FLUID_FILL_Q`.
- **N11 The pressing cell's pressure.** `rest_liquid * GRAVITY_SUBSTEP_Q` is at most 524 287 * 3 276 = 1 717 564 212, a positive word. Shifted up by 16 and divided by 2^19 it is that product shifted down by 3, exactly (the GPU's road while `FLUID_FILL_Q` is 2^19 and `INV_RHO_SHIFT` 16; a test holds the two forms equal): at most 214 695 526. Divided by `inv_rho`, a positive word that is at least 1 024 (no `rho` is above the table's densest, 67 108 863): `p_a` is at most 209 663, under 2^18, and under one cell's head of the cell's own liquid.
- **N13 Stages 8 and 9 with a pressing cell.** In stage 8 a pressing neighbour's product is a weight under 2^29 by `p_a` under 2^18, inside the chain's 2^62 as in force. In stage 9 the difference of a pressure word and `p_a` is formed where the difference of a pressure word and 0 was: the bound in force (liquids B4) covers it, the twin asserts the fit, and H2 gates it over every set.
- **N14 The vertical face's weight.** It is the `inv_rho` of a `FLUID` cell, at most 532 709 121 by stage 3c's bound in force, where the mean of two such was: four weights sum to at most 2 130 836 484, and stage 8's divisor is a positive signed word as in force. A face over a cell of gas now weighs that cell's `inv_rho` whole where it weighed about half of it; the bound is the same one.
- **N15 The slabs.** A slab's amount and `total` are at most `fill_liquid[c]`, a word. `below << 20` and `top << 20` are two-word values divided by a positive word (the 64-by-32 division in force), the quotients at most 2^20 since `top <= total`. `ht * ht` is at most 2^40, one product in two words; shifted down it is at most 2^20, and `w` is a difference of two such, non-negative since `ht >= hb`. `density_q * w` is under 2^26 * 2^20; the sum over the slabs is at most the densest slab's `density_q` times 2^20, the weights summing to 2^20: one two-word sum. So `rho_liquid` lies between the lightest and the densest `density_q` among the cell's slabs, each a substance of the cell's own particles, and `total * rho_liquid` is the product stage 3b forms in force (an amount by a density). Stage 3c's bounds, which lean on "the sum is at most the fill times the largest density among the cell's particles, and the mean of the densities loaded is at least the lightest", hold word for word: `rho` at least 129 in a `FLUID` cell, `inv_rho` at most 532 709 121. This is why the weight is the difference of the floored squares and not the floor of the difference (C19): the second form's weights can fall some quanta short of `FRAC_ONE`, and a cell of two slabs at the table's light edge then reads under its lightest slab (1 q of a substance of density 132 under 524 288 q of one of 131 reads 130 in that form and 131 in this one; a cell of one slab reads its `density_q` in both); stage 3c's own floors take 130 to 128, whose `inv_rho` is 2^29, and four such weights pass stage 8's signed word by one.
- **B4 stays open**, as the design's 7.4 leaves it. S22 adds no pressure above one cell's head of the pressing cell's own liquid; S24 and S25 give a column the sum of its cells' own weights, which for a column of the densest liquid is what it read under an `AIR` cell in force. No assert fired in any run of this package.

Amended 2026-12-27 (the settling plan's Task 21; rulings R249 and R250, after the review of the plan amendment's Task A5): N15's example of the floor of the difference names its fill too loosely. At the fill it gives, 524 289 q (1 q of density 132 under 524 288 q of density 131), both roundings store `rho` 129 at stage 3c; the 130 that stage 3c's floors take to 128 appears for fills from 528 353 to 532 353 q (and in later bands), by the controller's model and the reviewer's of the built formula (ruling R250). The reason for C19 stands as written. Nothing of 8.9 is corrected: its sentence that in the floor of the difference the order of two equal-density slabs moves the value holds (two slabs of density 838 860 at 1 q under 1024 q read 838 859 one way up and 838 860 the other; ruling R250, which withdraws R249's first half).

## 7. The GPU, the hash, the save

- **`liq_p2g`** (stage 2): one more per-cell atomic sum, `rest_liquid`; and what S19's ranking needs, the per-substance sums over liquid and sediment particles alone (a second bank beside `cell_sub_amount`, which stays as it is for the merge scatter).
- **`liq_normalise`** (stage 3): the ranking reads the condensed sums where `fill_liquid > 0`.
- **`liq_mass`** (stage 3b), a dispatch over particles as in force. A gas particle adds its product to the cell's two mass words as in force. A liquid or sediment particle adds its amount, an integer atomic add, to its slab's entry of a per-cell, per-substance bank. The formulation is the builder's: a bank of its own cleared with stage 1's, or the condensed bank of stage 2 moved in place (an unheld minority particle takes its amount from its own entry and adds it to the leader's). The twin is the reference.
- **`liq_density`** (stage 3c), a dispatch over cells as in force: the cell walks the table's substances in the table's density order (a buffer formed once with the table: `density_q` falling, the id rising on a tie), forms `rho_liquid` by N15's steps through `liquid_math.glslinc` as it stands (the product in two words, the 64-by-32 division), adds `total * rho_liquid` to the mass words, and goes on as in force.
- **The pressing cell's value.** `p_a` needs the type of the cell below, which stage 3c writes, so it is formed after it: once a substep (a part of 3c's dispatch or a small one of its own) or inside the sweeps; both are exact and the choice is the builder's. On the twin it is a derived field of `LiquidState`; the scratch kept it in statics, which `guard_liquids_hold_no_static_state` forbids.
- **`liq_jacobi`, `liq_gradient`** (stages 8, 9): an `AIR` side reads `p_a` in place of 0; a vertical face between two `FLUID` cells reads the lower cell's `inv_rho`.
- **`liq_g2p`** (stage 13): four comparisons and the FLIP term's zero.
- **Parity**: `test_liquid_parity_stages.gd` gains scenes that take each law (a pressing cell above, beside and under a `FLUID` cell; a cell not borne; a gas tie; a particle moving in a field at rest; a vertical face between two densities, both ways up; a cell of two and of three slabs, with a held and an unheld minority particle and a gas particle), and the tick parity is rerun on Metal and under Vulkan as for any stage change.
- **The plan's GPU phase** has not begun. Its Task 16, which already changes stages 7, 13b, 3b and the support predicate on the device, takes these laws with them.
- **The hash and the save**: unchanged in form. `rest_liquid`, `p_a` and the slab sums are derived each substep like `fill_all`; nothing new is stored between substeps. Every replay figure moves; Task 14 has not pinned any yet, so they are pinned once.

## 8. Acceptance

### 8.1 C12 The layering clause reads the laws' grain (the design's 10.1 scenario 2 and H8)

**What was measured for this revision** (scratch, this document's package; `controller/layer_laid_v0_p.log`, `controller/layer_poured_v0_p.log`). At rest no column of either game-size scene holds any unsorted amount.

- `game:laid_scaled` (at rest from tick 95, the last particle moving at tick 15): the interface is one row to the quantum. Every cell of row 69 over the pool's floor is a full cell of mercury, no mercury lies above it and no water in or under it. The clause as the design words it is met. (Under the first draft's package 95 320 q of mercury stood above the row and 58 407 q of water lay in it.)
- `game:poured` (at rest from tick 117, the last particle moving at tick 72; the run taken on to 160): row 68 holds 187 589 q of mercury, at most 25 391 q a cell over ten cells, and row 69 holds 144 476 q of water, at most 17 860 q a cell. (In the scratch's first rounding 364 290 q at most 34 768, and 357 487 q at most 41 874: a pour's details move with a part in a million.) Under the first draft's package the mercury's surface slept in a step: 807 544 q in row 68 at 64 094 to 71 662 q a cell over eleven columns, a neighbour 130 108 q lower. The clause's 64th of a cell (16 384 q) is still passed in this scene.

**Why a grain remains** (the two-liquid seat's cause, proven on hand-built states and by the owner's fifth check): the settle stage levels by shares, a share needs a particle of its key in the receiving cell (S10, S15), and a whole particle's move to the side at one level is worth nothing (S7). So a cell may hold up to one particle of a liquid that its neighbours' shares cannot reach, and a layer levels no finer than the dead band's slope. The design's own word for the stage is "flat to one particle and no finer" (6.10), and its section 14, item 6, records that this clause was worded by the author and never measured.

**The clause, re-worded.** In scenario 2 and in H8's judges of `laid_scaled` and `poured`, "the interface is one row" reads:

1. no column holds an unsorted amount above a 64th of a cell (C3's measure and tolerance; measured 0 q in both scenes, under every package);
2. there is a row r such that no cell above it holds more of the denser liquid than that liquid's largest live particle, and no cell below it more of the lighter than the lighter's largest live particle.

Met in scratch, the fullest cells against the largest particles: `laid_scaled` 0 q and 0 q against 262 144 and 204 405; `poured` 25 391 q against 227 605, and 17 860 q against 141 951. A particle is at most `SIZE_MAX_Q`, a quarter of a cell, at a tick's boundary, so the clause never allows more than that. What the laws give in these scenes is well inside it; the clause is worded by the grain, not by the scenes.

**What it leaves, flagged for the owner's playtest after Task 20**: a dense liquid's surface under a lighter one is level to a fortieth of a cell in the game-size pour (a thirtieth in the first rounding), not to a 64th. And a step laid by hand between two liquids of nearly one density sleeps as a step (risk 27).

### 8.2 C13 The two scenes' rest reads scenario 2's own window (H8)

The rest clause of `laid_scaled` and `poured` reads "the run ends at rest" on runs that end 90 and 50 ticks after the scene's last input (the lay at tick 10, the spigot's stop at tick 40); scenario 2's words are "within 100 ticks the solver sleeps". The clause becomes scenario 2's: at rest from at most 100 ticks after the last input, and the runs are lengthened from 100 and 90 ticks to 130 and 160, so that the rest is read held for 20. Scratch: `laid_scaled` at rest from tick 95, 85 after the lay (94 as built); `poured` from tick 117, 77 after the stop (105 and 65 in the first rounding). The sort's own window, 30 ticks, is K8's and is not read by H8; in scratch `game:poured` is sorted from 29 ticks after its stop (24 in the first rounding).

Where the two are written: the clauses in `LiquidScenarios96.rest_clauses`, which holds no pin and which the probe reads on the twin; the run lengths in the probe's own table for the two scenes until the plan's Task 20, when the shared table of `test_liquid_scenarios_gpu.gd` and the windowed judges take both with the device's pins. Until then the device runs the laws before the settle stage and its windowed pins stand as they are.

### 8.3 C14 A closed region laid with more than its room has its own verdict (H4)

The design's 7.4 already says that at a fixed point a cell is over a cell and a particle only "inside a region closed by obstacles that holds more than its room", where the excess is spread by `e * e` and toward the lower pressure by `e * w`. H4 did not except it, and the sealed box (25.5 cells in 24) is that case: with no free surface the pressure stands symmetric about 0, S6 weighs the excess by `max(0, p)`, and the excess rests in the rows of weight 0, level to the dead band. H4 gains the exception in 7.4's words, and `odd:sealed`'s verdict is: at rest; H1; H3; no cell under a cell; and in each row the fills differ by at most `(n - 1) * (2 * SHARE_MIN_Q - 1)` over its n cells. As built and in scratch under this package, hash for hash (nothing of these laws acts in a sealed full box of one liquid): at rest, the rows' spreads 7 985, 8 011, 958 and 0 q against 10 235.

### 8.4 C15 The trap's check reads a cell

H4's trap clause reads "no cell over a cell and a particle of gas", and the request's particles are 786 432 q: the mutant without C11 (a bunched cell of 1 572 864 q) passes it. The clause becomes: at rest the fullest corridor cell holds at most a cell. With C11 it holds 1 048 576 q exactly (as built; hash for hash under this package); the mutant fails.

### 8.5 C16 The width boxes are re-laid; the boxes at half a cell become S22's probe

Risk 2's sixteen boxes were laid at exactly half a cell a column, on the type threshold, and so measured risk 4: none slept as built. They are re-laid at three eighths of a cell a column (as built they then sleep at ticks 21, 42, 95 and 224 for water at 16, 33, 64 and 90 columns, as risk 2 forecast). The boxes at exactly half a cell are kept, in water, as the threshold's own probe (one liquid is enough for the threshold, and the set's time is the wide boxes'). Scratch, this package: at rest at ticks 28, 99, 318 and 537. Both are records (H1 to H5 only), as the design has them. Amended 2026-12-21 (amendment 2, `2026-12-21-liquid-settling-amendment-2-design.md`, C25 and C26): the boxes are measured with the tick boundary after every twelfth substep and the 90 boxes run to 1 600 ticks; the figures above, as built and in scratch, are a bare twin's. With the boundary (the run of 2026-12-22, `tests/perf/liquids/settling/logs/record_width/rows.md`) the boxes at half a cell are at rest at ticks 27, 94, 279 and 479.

### 8.6 C17 Two tests of sediment under water are re-derived with their words changed

Both changed with the removal of stage 13b's push on sediment (the design's 6.1), not with this amendment; Task 14 raised them and they are ruled here. Both were read again on the scratch copy under this package (`controller/unit_suite_v0_p.log`) and end as worded below.

- `tick_light_bed_under_pool_comes_to_rest`: the bed lifts and all the ash ends afloat. "Every floor cell holds exactly a cell of water" becomes "every floor cell holds a cell to the dead band" (at least `FRAC_ONE - SHARE_MIN_Q + 1`), S11's own rest state.
- `tick_light_pile_under_water_rises`: the old end, a one-cell column of ash standing at ledge height, was what the old laws left. Under the settle stage the water goes down into the well, ash level with dry ledges is spread onto them as any liquid is and rests there as powder, and what stays over water is afloat (in scratch 913 791 q at rest as powder and 134 785 q afloat). The test's words become that, and its figures are taken by replay on the tree as committed. A tidier end needs the vertical phases before the horizontal ones, a change of S2 for every scene; it is not proposed on one scene.

### 8.7 C20 A set of the states no gate scene held, and K10

The first draft passed its gates and failed a scene nobody had laid; the laws as built pass theirs and never rest a row of mixed leaders. The probe gains the set `rows`, laid by hand on a bare twin in a 16-wide box (as `controller/mix_trace.gd` and `controller/film_trace.gd` lay them), and the gate K10 over it:

- rows of mixed leaders (`mix_trace.gd`: two full rows of the lower substance, the interface row, two full rows of the upper liquid, open rows over them). The interface row holds the lower substance in eighths of a cell, `a|b` in the two halves (`a` in columns 1 to 8, `b` in 9 to 16) or in alternate columns, the rest of each cell the upper liquid: mercury under water at 3|5 in the halves, 3|5 alternate, 1|7 in the halves and 0|8 in the halves; 3|5 in the halves with the interface row on the floor (no full row under it); 3|5 in the halves with it at the free surface (no full row over it); mercury under oil at 3|5 in the halves; iron filings, laid as sediment, under water at 3|5 in the halves;
- films with a dry edge (`film_trace.gd`: two full rows of the lower liquid, the film in the row over them), the film in eighths over the two halves: water on mercury at 1|3, 0|3, 0|1 and 0|4; oil on mercury at 0|4;
- lone drops (`mix_trace.gd`, column 8 alone): one particle of a quarter of a cell of mercury under water on the floor, on two full rows of mercury, and under oil on two full rows; an eighth of a cell of mercury under water on the floor;
- as records, with no verdict of K10's: acid under water and water under oil at 0|8 in the halves, their end rows printed (risk 27).

The arguments each was run with are `controller/round7.sh`'s.

**K10**: each scene runs 150 ticks whole (the run does not end at the first sleep). Every scene of the set but the two records (a) is asleep from a tick at or before 100 (scenario 2's window) through the run's end, every substep of every tick from that tick on skipped, so that a scene which sleeps and wakes again inside the run does not pass; and (b) at the run's end holds not one quantum of the denser substance above its interface row, which is the highest row laid with any of the denser substance (the mixed row itself; for a film the pool's top row; for a drop the drop's own row). H1 to H5 are read over every scene of the set, the two records among them. Scratch, this package: the latest is asleep from tick 71 (the iron filings), mercury under water from 8 to 31, under oil 48, the films from 1 to 23, the drops from 1 to 8. As built seven of the eight rows never sleep (the failing-first run).

### 8.8 The gates

- H1 to H3, H5, H6, K2 to K7 and K9: as the design words them.
- H4: with C14's exception and C15's trap clause. H8: with C12's clause and C13's window.
- H7: stands; met in scratch (S19).
- K1: stands. The floors are the design's until the measuring task replaces them by the tree's counts (the design's 10.2). Scratch: the pours +25 and +35; the family 58 of 58 within 50 ticks; the eight outside 8 of 8; the slack at rest at tick 15.
- K8: its sort clause stands and is met (sorted 14 and 24 ticks after the stop; bound 30). Its sleep clause is **not met in `pour2:wm`** in scratch: asleep 110 ticks after the stop against 100 (96 in the first rounding; `pour2:mw` 42 and 47). C22 says how it is taken; the owner took C22 with this document's course (section 4, item 5).
- K10: added (8.7).
- **C22 K8's sleep clause is read apart from its sort clause.** In `pour2:wm` the last particle with a velocity stops 25 to 30 ticks after the stop under every form the round ran; from there no particle moves and the surface is levelled by shares alone, about 4 000 q of spread a tick falling to about 1 100 (the design's risk 2), from a spread of 275 352 q under S25 where candidate 1 left 165 361 and candidate 3 89 794. K8 under C22 is four readings of each two-liquid pour, the stop being the second pour's: (a) sorted within 30 ticks of the stop, a gate, as in force; (b) no particle with a velocity from 50 ticks after the stop, a gate K8 did not have: the probe's `nonzero` count (the live particles with any velocity word not 0) is 0 at the end of every tick from the stop + 50 to the run's end (in scratch the last tick with any is 30 ticks after the stop in `pour2:wm` and 17 in `pour2:mw`, the `moving` and `nonzero` counts ending on one tick; 25 to 30 and 17 to 28 over the round's forms); (c) the pour is asleep by its run's end, a gate, as the gate's code asks in force (a rest tick exists inside the set's cap), so that "nothing unsorted at the end" and H3 to H5 are read on a pour at rest; (d) the ticks from the stop to the sleep, read and reported against the design's 100 at the run of record, with no verdict: a pour over 100 with (b) and (c) met is risk 2's measure and not a stop. This takes a clause out of a gate, which section 2's anti-goal forbids the author to do alone; the owner took it on 2026-12-14 (section 4, item 5).
- A gate lost at the run of record goes to the controller and the owner before anything is pinned, as the design says.

Amended 2026-12-26 (amendment 3, `2026-12-26-liquid-settling-amendment-3-design.md`, 8.1, C31): C22 is absorbed by C31, under which K8's readings (c) and (d) are clauses that name a sleep and are met by a pour still by the stop + 100 (its picture and its velocities, each read to the run's end), the sleep and "asleep by the run's end" kept as records and a pour that ends its run not still failing (ruling R418), while (a) and (b) stand as written.

### 8.9 Unit tests

Each law has twin tests with the quanta derived by hand in the comment, written and seen to fail before the law is built, and a row in `tests/COVERAGE.md`:

- S19: a gas tying a liquid, and passing each of two liquids; two liquids and a gas (the larger liquid; the lower id on their tie); sediment with gas; gas alone (as in force); an empty cell; `cell_sub_amount` unchanged; the eruption's cell with its `rho` and `inv_rho` by hand; a gas particle in a `FLUID` cell of mostly gas with liquid, not held by the support rule, takes stage 13b's push.
- S20: the blend's quanta by hand with and without the FLIP term (velocity 1 000, new sample 100, saved sample 40: 1 012 as in force, 955 under S20); each of the four samples at 654 and at 655; the rest rule after it; a particle in a `FLUID` cell and a carried one in an `AIR` cell.
- S21: a particle at 16 383 and at 16 384 on each axis; gas not counted, sediment counted, a dead particle not counted.
- S22: water at a quarter of a cell reads 1 638 and at `FLUID_FILL_Q - 1` 3 275; no resting liquid, 0; over an `AIR` cell, 0; borne by an obstacle, by the grid's floor and by a `FLUID` cell; `inv_rho` 0, 0; the face to it weighs the `FLUID` cell's `inv_rho`; the solve's fixed point for a `FLUID` cell of water under a quarter cell at rest (4 914).
- S24: water over mercury and mercury over water, the face's weight 4 854 and 65 536, the same value in stage 8's sums and stage 9's loss; a face between two cells of one row keeps the mean; a column of water on mercury with the pressure laid at 3 276 and 47 506 is a fixed point of the sweep (a solve from 0 stops inside the stopping band under it: the builder check's own solve read 3 274 and 47 504, and the test's builder derives the pair it asserts); mercury under a quarter-cell film at 45 868; a cell of gas over water and under it.
- S25: one substance reads its `density_q` (and a cell over full does); mercury under water at each eighth (1 253 376, 1 867 776, 2 891 776, 4 325 376, 6 168 576, 8 421 376, 11 083 776); three slabs (2 eighths of mercury, 3 of water and 3 of oil read 1 739 980); two slabs of one density read one `rho_liquid` in either order (the floored squares telescope across them; in the floor of the difference the order moves the value), driven on the slab arithmetic directly, since stage 3b lays no two slabs of one density from the registry (a minority as dense as its leader is never held and joins the leader's slab, and the registry's one equal pair has a solid in it): the tie rule fixes one order for the device's walk and changes no value; the weights summing to `FRAC_ONE` at a total of 3 q (one quantum each of the three reads 2 388 416, where the floor of the difference gives 2 388 415); a held minority particle in its own slab and an unheld one in the leader's (cell E of `normalise_two_fills_bubble`: 131 072 q of sand unheld in 393 216 q of water reads 1 048 576); a rising minority afloat; a gas particle beside two slabs, held and unheld (R24 as in force); the slab bank after stage 3b and the mass words after stage 3c by hand (C23). `stage_density.gd`'s header, whose premise speaks of a per-particle `rho_used`, is restated by this law's task; its bounds stand (N15).
- The pair across the threshold: two columns at `FLUID_FILL_Q - 1` and `FLUID_FILL_Q` drive the face between them under the rest speed.
- N10, N11, N13 to N15: a range row and a test driving each bound (exact T3), N15's at the table's density edge with two slabs laid (1 q of a density of 132 under 524 288 q of one of 131 reads 131; a cell of one slab cannot show the fault C19 avoids).
- Small full-pipeline scenes pinned by replay: a row at exactly half a cell on a full row sleeps (as built it does not); mercury at 3 and 5 eighths under water in the halves of a row sleeps with none of it above the row (as built it does not); a quarter-cell drop of mercury on the floor under water sleeps where it lies; a water film with a dry edge on a mercury pool sleeps with the mercury still; a column deep enough to hold a particle creeping as built (about fourteen rows by the round's arithmetic; the builder finds the depth) sleeps; the eruption's two rows leave no particle at the cap.

### 8.10 Pins

Hand-derived tests that move with these laws: `test_liquid_stages_grid.gd` and `test_liquid_pressure.gd` where an `AIR` neighbour holds liquid at rest or two densities are stacked; the tests of stage 3's ranking where gas ties or leads a liquid; the tests of stage 3b's loading; `test_liquid_velocity.gd` where a blend's four samples are under the rest speed; `test_liquid_buoyancy.gd` where a medium was a gas over liquid. On the scratch copy the package moves nine tests beyond the 64 that Task 14 has yet to pin (`controller/unit_suite_v0_p.log` against `unit_suite_asbuilt_tree3.log`): `gradient_variable_density`, `normalise_dominant_substance`, `normalise_two_fills_bubble`, `buoyancy_range_bound`, `twin_pool_rests`, `twin_layered_pool_rests`, `twin_thin_light_layer_rests`, `layered_pool_at_rest_stays_at_rest` and `tick_ash_onto_pool_lies_as_powder`; each of the five that watches a pool still finds it at rest and sorted, by a different substep or hash. `tests/perf/liquids/probe_twin_solver.gd` restates stage 13's blend for its bit-for-bit check against the solver and takes S20 with it. Every replay figure is taken once, by Task 14's own steps, after these laws are in the tree.

## 9. How it is built and measured

In the design's frame C10, on the tree's own code. Task 14's working tree is wired and measured but not pinned or committed. The plan gains the tasks for S19, S20, S21 with S22, S24, S25 and the `rows` set with K10 on the twin before Task 14 resumes: each with its failing tests first and its hand derivations, each run under `-d` through `tests/godot_safe.sh`, the law tasks built at the high tier and read by one source reviewer. Task 14 then removes its temporary switches, runs the acceptance sets once more on the tree as it is to be committed (the run of record: every set, `width`, the re-laid boxes and `rows` among them, eight probe processes), replaces the floors, takes the pins and commits. Whether the new laws are their own green commits under Task 14's or part of its one commit is the plan's to say; no commit is red.

**C18 What the run of record is checked against.** The plan's Step 7 asks that the tree as committed equal the chosen arm line for line, so that a leftover switch is found. No arm ran these laws on the tree, so the check is split. The switches are removed first, and the tree without the new laws is run against arm M1 on the sets that take minutes (the plan's amendment names them), line for line. The laws are then built. The run of record is the first measurement of the built laws: its gates decide; its differences from the scratch figures are listed and traced (risk 29) and are not a stop; a lost gate is. The plan's amendment is written after this document is approved, and the plan's Tasks 15 to 22 follow as planned, Task 16 with the device's forms (section 7).

Rough cost: about 1.3 million tokens (the plan's amendment, the law builders and one reviewer at the high tier, Task 14's remaining steps) and three to four hours of machine time for the run of record at eight processes (`width:vessel` alone took about three hours in one process under arm M1).

## 10. Amendments to the design and to liquids

The plan's documents task (Task 21) writes these, each as a dated amendment citing this document.

The design:

- The status line and section 1: the laws S19 to S25 and this document.
- Section 2, non-goals: "A sub-cell free surface in the pressure solve (16b's K15). It is not adopted" becomes: K15 is not adopted; liquid at rest in an `AIR` cell presses by S21 and S22.
- Section 6.1: S1's `dominant` is S19's; "K15 is not adopted ... The pressure's free surface stays as in force, with the half-cell `FLUID` threshold (risk 4)" gains S21, S22 and what stays (5.6); "Unchanged: stages 1 to 6, 8 to 12, 13's blend ..." becomes: stage 3's ranking (S19), stage 2's sums (S21), stages 3b and 3c (S25), stages 8 and 9 beside an `AIR` cell (S22) and across a vertical face (S24), and stage 13's blend (S20) are amended; the rest is unchanged. Where 6.1 says the pressure's push was taken off a dense minority particle, S25's unheld clause is cited as what keeps it off.
- Sections 7.1 and 7.3: N10, N11, N13 to N15.
- Section 8, C5: "no law on R23's ranking is invented in a task" stands; S19 is the owner's, by this document. The calls C12 to C23.
- Section 9.1: the device's changes of section 7.
- Section 10.1, scenario 2: C12's clause. Section 10.2: the re-laid boxes and the boxes at half a cell (C16); the two scenes' runs and where they are written (C13); the `rows` set (C20). Section 10.3: H4 (C14, C15), H8 (C12, C13), K8 (C22's four readings), K10. Section 10.4: the rows of 8.9. Section 10.5: 8.10.
- Section 12: risk 4's outcome (this document, with what remains: 5.7, risk 21); the risks 20 to 38.
- Section 14, item 6: the clause as re-worded and measured.

Liquids:

- Section 4, the grid state: `rest_liquid` beside `fill_liquid`; the mass as S25 forms it.
- Section 6.1: stage 2 (the two sums); stage 3 (R23's ranking as S19 amends it); stage 3b (R24 for gas; S25's slabs for liquid and sediment) and stage 3c (`rho_liquid`); stages 8 and 9 (an `AIR` side is p = 0 except a pressing cell, S22; a vertical face between two `FLUID` cells weighs the lower cell's `inv_rho`, S24); stage 13 (S20 before the rest rule).
- Section 6.3: the free surface: an `AIR` cell with borne liquid at rest is a fixed side at `p_a`, not at 0; a cell's pressure is the pressure at its bottom, and S24 follows.
- Section 6.4: the rest rule's paragraph gains S20 and its reason.
- Section 6.6: the medium of a cell with liquid is its liquid (S19); R24's history stays above a dated note that S25 replaces it for liquid and sediment, with the two states that decided it (the row of mixed leaders, the lone drop).
- Section 9, T6 and T7: the tests of 8.9; the probe's sets as amended.

Elsewhere: `tests/COVERAGE.md`; `tests/perf/liquids/REPORT.md` (the eruption's entry: cured by S19); `tests/perf/liquids/settling/REPORT.md` (the run of record).

## 11. Risks and probes

Each names its probe. Those read from the probe's sets are read at the run of record, before Task 14's commit, and only a gate of section 8.8 stops it. The unit scenes are built with their laws, as tests of what the law does there: integer facts, with no pass line beyond the law's own. 27 is the owner's to judge; 30 is the performance plan's. None waits for a later task. The numbers continue the first draft's; those it closed are kept with their outcome.

20. **Closed for one liquid.** The width set under the first draft's package (S19 to S23; S23 changes nothing where one liquid lies with no gas, both sides of its face holding one `inv_rho`): H1 to H5 pass, 15 of 17 scenes at rest (1 as built), the vessel asleep 60 ticks after its stop (194 as built); the 64 and 90 boxes of oil are not at rest when their runs end (the design's risk 2). Under this package the sixteen boxes end hash for hash the same. The vessel under this package (S19, S20, S22, S24 and S25 as written; 103 minutes in one process, no script error): at rest at tick 263, 79 ticks after its stop at 184, a spread of 90 395 q over its 92 columns (131 414 as built, 102 501 under the first draft), a fixed point, no wake after the first sleep. The vessel was then run under the three forms it had not been run under (R226; each a fixed point with no wake after the first sleep and no script error, the rows of H1 to H5 passing): under S19 and S20 alone it is at rest 71 ticks after its stop (spread 147 321 q), under S19, S20 and S22 with the pressure as built 83 (152 213 q), under candidate 1 73 (96 945 q). So the 19 ticks between the first draft and this package are S23's leaving (60 to 83), and S24 with S25 take 4 of them back; this package leaves the vessel's flattest surface of the six runs. In every one of the five the last particle stops 22 to 35 ticks after the stop and the rest is the share tail (risk 2). All six runs end at different hashes, so S22 and the face rule both act in the vessel; by the deep column's finding (section 3.6) that is gas the pour draws in, which these logs do not count.
21. **The head is continuous, not exact**: under half a cell it rises at twice the fill, above it not at all. The cells under a sloping film are driven at up to twice the true difference. No scratch set shows harm. Probe: K1 and K3 at the run of record; the boxes at half a cell; the count of type flips.
22. **Closed by S24.** The first draft left a light film's head over a denser liquid with the wrong sign; under S24 the denser cell's pressure rises with the film (5.7, read from cells at rest).
23. **Churning liquid has no head until it slows** (S21's price). In `game:poured` the last particle stops at tick 72 (93 under the first draft). Probe: `game:poured`'s last tick of motion and its sorted-from tick at the run of record; the owner's playtest of water poured onto mercury.
24. **Gas in a pressing cell.** S22 reads the liquid at rest, the type reads `fill_all`: where gas takes part of a top cell the step at the threshold remains by the gas's share. No scratch scene turns on it (the bubble is credited at tick 7 as built). Probe: that unit scene.
25. **One quantum of liquid outranks a cell of gas** (S19), and `carried_below` then reads that cell's majority as the liquid. Under S19 alone `motion`, `trap`, `heap` and the game scenes end hash for hash as built, so only the eruption turns on it in the sets. Probe: unit scenes at 1 q; R152's fixtures (the design's risk 9) rerun.
26. **Closed.** The three asserts of stage 11 that the first draft laid to liquid in flight were the eruption's cell, which S19 cures (section 14). No assert fired in any run of this package. H2 gates it over every set at the run of record.
27. **The settle stage's grain is still there, and the pressure no longer hides any of it.** A share cannot found its receiver, and a whole particle's move to the side at one level is worth nothing. In the game-size pour the interface is level to a fortieth of a cell (a thirtieth in the first rounding). A step laid by hand between two liquids of nearly one density sleeps as a step: acid under water at 0|8 ends with one column holding none beside fifteen at a half, water under oil with two columns empty and two full; the end rows are the same number for number as built and under every candidate of the round, since the pressure there is under the rest speed and never moves a particle. With mercury the pressure's flow carries the liquid into every column first and the row levels. The remedy, if the owner's playtest finds it shows, is a share that may found its receiver: a new particle made inside the settle stage's pair thread, with a slot rule of its own on the device. Not designed, not run. Probe: the playtest; the `rows` set's records.
28. **S20 without the rest costs the family a counted gate by one scene**: 52 within 50 ticks against 54 as built (floor 53), alone and with S19 beside it. Under this package the count is 58 of 58. It matters only if the laws are split. Probe: K1 at the run of record.
29. **The scratch laws and the built laws may differ in a detail**: S21's sum is taken in stage 2 where the scratch took it at stage 8 (equal by reading); S25 was run in two roundings, the scratch's first and this document's (3.5), and the tree's will be a third piece of code. Probe: the run of record's figures beside the scratch figures, set for set, each difference traced.
30. **The device's cost**: one more atomic sum a particle in stage 2, two more banks of per-substance sums, a walk of the table's substances a cell in stage 3c, and one read a face. Cost is the performance plan's; named so it is not a surprise.
31. **`game:poured` sorts just inside K8's window.** It sorted 47 ticks after its stop under the first draft against K8's 30; under this package 29 (24 in the first rounding). H8 does not read it.
32. **K8's sleep clause is not held, and the share tail carries more of the last levelling.** `pour2:wm` is asleep 110 ticks after its stop in this document's rounding and 96 in the scratch's first, against a bound of 100 (56 under candidate 1, 44 under candidate 3, 128 under S24 with R24, 126 as built). Measured: in each the last particle stops 25 to 30 ticks after the stop and the rest is shares levelling the surface, from a rougher surface under S25. By reading, not isolated by a run: the thrust of a thin heavy layer is the square of its depth, so the flow levels a thin layer less hard than candidate 3's over-reading did, which is also why the lone drop sleeps. The other two-liquid pours are inside their bounds (`pour2:mw` asleep at 42; `game:poured` at 77 after its stop). C22, which the owner took (section 4, item 5), reads the sleep clause as risk 2's record; the remedy for the tail itself is risk 2's, a change of the settle stage's share law, not designed here. Probe: both clauses at the run of record.
33. **A mixed cell passes down the density it presses sideways with, not its weight.** A cell of 3 eighths of mercury under water weighs 5 963 776 and reads 2 891 776; the cells under it read that much less. Between neighbours this is right where their fractions sum to one and off elsewhere (1 and 3 eighths differ by half their true difference, 5 and 7 by half as much again); every such row run rests level (1|3, 5|7, 3|5, 1|7, 0|8). The other way is two words a cell, its weight for the face under it and its thrust for the faces beside it; not designed, not run. Probe: the `rows` set; K3 and K4 at the run of record.
34. **S24 acts at every stacked pair of densities, gas over liquid among them.** A cell of gas particles is `FLUID` by its fill; the liquid under it now reads its whole weight as it does under an `AIR` cell, and a face over a cell of gas is twice as free. `deep` and `motion` end at other hashes than under S19 to S22 alone; K7's figures are the same to the quantum (credited at tick 7, landing speed 85 248), H7 passes, `trap`, `heap`, `eruption` and `sliver` end hash for hash the same. `deep:Water` is still moving when the probe's 60 ticks end under every package. Run on, it rests under both that were run on: under the first draft's package the last particle stops at tick 97 and it is asleep from tick 102; under this package the last particle stops at tick 124 and it is asleep from tick 127, and stays so to the run's end at tick 220 (no script error, the books whole). The gas in it is air that enters the settling column from tick 8; it was not laid (section 3). Probe: H1 to H7 and K7 at the run of record; the vessel.
35. **A minority particle that nothing holds is weighed as the liquid it is passing through** (S25's unheld clause). Dense liquid raining through a lighter one as scattered particles presses nothing down until its particles lead a cell or are held; the pace alone carries them. K9 is on its count in every scene and both pours sort inside K8's 30 ticks. Probe: K8 and K9 at the run of record; the owner's playtest of mercury poured into water.
36. **Sediment rows level later.** Sand at 3 and 5 eighths under water is asleep from tick 71 where as built it is from 39 (iron filings: 71 against never). A grain a floor or its own layer holds sleeps at once either way. Probe: the `rows` set; the two tests of C17; `heap`.
37. **What was not run.** Three liquids in the cells of one row (`t3:1` stacks three liquids in whole layers and rests at tick 26; three slabs in a cell are held by unit test alone); a density ratio above the registry's 13.5; two-liquid pools wider than the game's 33 columns; the device. Probe: the `rows` set takes scenes as they are thought of; the plan's GPU phase.
38. **Every figure of this package is scratch.** It was measured on a copy of the tree with the laws behind switches, written by the controller and read by no reviewer. The first draft's package passed the same gates and was wrong. What is different this time is the set of hand-built states and that each candidate was written down before its results; what is the same is that the run of record on the tree is the first measurement of the built laws. Probe: the run of record, every set, before anything is pinned.

## 12. The author's choices, and what is not explained

The author's choices, each to be corrected by the owner; the approval of this document takes them as written:

1. **C19 The rounding of S25's weight**, the difference of the floored squares, so that a cell's weights sum to `FRAC_ONE` and `rho_liquid` is never under its lightest slab (N15). The scratch first ran the floor of the difference; both forms were run over the gate sets (3.5).
2. **C21 A slab is a substance**, the slabs ordered by `density_q` and then by id, and membership read from `rests_in_medium` as it stands, so that stage 3b, stage 13b and the settle stage's flight gate still share one predicate.
3. S24 as the lower cell's `inv_rho` at every vertical face between two `FLUID` cells, gas cells among them (risk 34); a form for liquid pairs alone was not run.
4. S21's sum in stage 2, and `rest_liquid` in place of the scratch's `min(resting, fill_liquid)` (equal). S20's condition jointly over the four samples, as run. S19's reach, any condensed amount in the cell, as run.
5. C12's wording and its grain (the liquid's largest live particle), kept from the first draft though the scenes now sit well inside it; C13's window and where it is written until Task 20; C14's row bound; C16's three eighths; C17's words; C18's split of the plan's Step 7; C20's set and K10's window; C22's motion clause and its 50 ticks.
6. That these laws are built before Task 14 pins, so every replay figure moves once.
7. After the builder check (section 13): **C23**, where S25's steps run on the twin (5.5); and one reading for each place of the acceptance it found to have two: the `rows` set's patterns as the scratch ran them, K10 on a run of 150 ticks with no wake allowed, K10's interface row as the highest row laid with the denser substance, the two records inside H1 to H5, C22's count as the probe's `nonzero`, and K8 still asking the pour asleep by its run's end (8.7, 8.8).

Not explained, and not needed by any law above: why `pour2:wm`'s surface is rougher when its last particle stops under S25 than under candidate 3 (risk 32 gives the reading, no run isolates it); why sand levels later (risk 36); why `rest_gas_painted_into_a_resting_cell`, one of the 64 tests Task 14 has yet to pin, passes on the scratch copy under this package; why arm M3 (the size rule off) meets `game:laid_scaled`'s old layering clause; why a pool freezes in the slope it does; the design's risk 19 (50 of 66 scenes differ from spike 4's AX).

Questions for the owner: two, both answered on 2026-12-14 (section 4, item 5): the first way of question 1, this document's; and question 2 accepted as proposed. They are kept here as they were put.

1. **Which way, now that no form passes whole** (section 4, C22, risk 32). The choices, each as measured in section 3:
   - **This document: S19 to S22, S24 and S25, with C22.** Every state laid by hand comes to rest, nine of them states that never rest as built (3.5; the two steps between liquids of nearly one density rest as steps, as built: question 2). Every gate is met but K8's sleep clause in one pour, asleep 110 ticks after its stop against 100 (126 as built), the last 80 of them with no particle moving and the surface levelling by shares. The controller's recommendation: the miss lies in a part of the design already named as a risk (the share tail), no particle moves during it, and this is the one form under which no laid state fails to rest.
   - **Candidate 1: S19 to S22, the lower cell's weight between cells that lead differently, R24 kept.** Every gate (the two pours asleep 69 and 56 ticks after the stop against 100, sorted 22 and 26 against 30), and the lone drop asleep. A row whose cells lead differently still never rests, as built: an interface row that levels near half full of the dense liquid churns without end. Its face rule turns on leaders, which section 2 names as the cause to remove.
   - **The agreed fallback: S19 and S20 alone.** Four gate lines stay lost, the game-size pour's rest among them.
   - **The share tail first** (risk 2): a change of the settle stage's share law, designed and measured before this is decided.
2. **The grain of the settle stage** (risk 27, section 8.1). Under these laws the game-size pour's interface is level to a fortieth of a cell and the laid one to the quantum, but a step laid by hand between two liquids of nearly one density sleeps as a step, as it does as built. This document proposes to accept that as the settle stage's grain (C12) and to look at it in the playtest after Task 20. The other way is risk 27's law, designed and measured before the GPU port.

## 13. The builder check

Revision 2 was builder-checked on 2026-12-14, after the owner's answers (one read-only seat, ruling R227; the report is `tests/perf/liquids/settling/diagnosis/builder-check-amendment-1-rev2.md`, its brief `builder-check-rev2-brief.md` beside it). What it found, and where each finding went:

- **The laws against the scratch code.** No difference in behaviour between sections 5.3 to 5.5 and what ran under the package's switches: S24 in stages 8 and 9, S25 step for step, S22's last sentence, gas loaded as R24. The scratch's `held()` is `rests_in_medium` clause for clause for a liquid or sediment particle. Three differences of form: where `rho_liquid` is formed (now C23), the scratch's own copy of the predicate (C23: the built law calls the predicate), and the scratch's statics (section 7, owned before the check).
- **The figures.** Every figure and bound of S24, S25, N14 and N15 was recomputed from the code's constants and found right but one: 5.7's fall of the mercury's pressure read 34 850 and is 34 854 by the bullet's own figures (corrected). Two hold in a stated sense and now say so: 47 506 is a fixed point of the sweep and not where a solve from 0 stops (8.9), and `2 / a` is measured against the layer's true push (5.5).
- **Text the code or the records did not support**, each corrected: N15's example of the first rounding's fault, which needs two slabs (6.2, 8.9); the test of two substances of one density, which could not tell the two orders apart (8.9); 8.8 and risk 32, which still put C22 as open after the owner had taken it; this section's own sentence that nothing but S22's last sentence had changed since the first check (5.7's film bullet was replaced and N12 is gone; the new bullet's figures are among those recomputed); `stage_density.gd`'s header, which the S25 task restates (8.9).
- **Six places where the acceptance could be coded two ways**, each given one reading by the author (section 12, item 7): the patterns of the `rows` set's scenes; K10's measure of sleep and its run's length; K10's interface row; whether the two records are read by H1 to H5; which count C22's new clause reads; whether a pour must still be asleep by its run's end.
- **Its two questions.** Where `rho_liquid` is formed on the twin: the author's, settled as C23. Whether C22 is in force: the owner's, answered before the check (section 4, item 5).

Not checked by it: the vessel's and the deep column's figures, the game-size interface figures, the unit-suite counts. The first draft's check (`builder-check-amendment-1.md`) read S19 to S22, the bounds N10, N11 and N13 and the figures that belong to them, and found them buildable and right; of that text S22's last sentence has changed, and the first draft's S23 bullet and N12 are gone with S23.

## 14. How this revision came about

The first draft (kept beside the records as `amendment-1-draft-1.md`) proposed S19 to S23: S23 gave the face between a `FLUID` cell and a pressing `AIR` cell a weight between the `FLUID` cell's own and the mean of the two. It was builder-checked and found buildable. The owner declined to decide while so much of it was unrun, and five checks were made on the scratch copy (`controller/notes.md`, the sections from "The owner's five checks").

What the checks found:

1. **S23 was a regression and is withdrawn.** A flat mercury pool under a water film that has a dry edge (a film of 1, 3 or 4 eighths of a cell over half the pool) never came to rest under S19 to S23: after 120 ticks 74 to 237 particles were moving and up to 2 932 260 q of mercury was out of its rows; as built the same scenes are asleep from tick 1 to 9 (under the film of exactly half a cell the mercury is stirred first, a particle to 3 356 q, and then sleeps; under the thinner films it never moves). The cause was the weight S23 carried into the film, the mean of the two `inv_rho`. No gate scene holds a film with a dry edge, so the draft's package passed its gates.
2. **The borne clause's measured reason was a misattribution.** The three asserts of stage 11 were the eruption's own cell: a pit led by air at `rho` 1 258, on a face between two `FLUID` cells that S22 does not form. With S19 and no borne clause the scene runs clean. The clause stands on its argument alone (5.3).
3. **S22 holds in one liquid** (risk 20).
4. **The deep column rests.** `deep:Water` is at rest from tick 102 under the first draft's package (from tick 127 under the package written here, risk 34); the probe's run is 60 ticks.
5. **The step of the first draft's 8.1 is the settle stage's grain, in two forms**, each shown by a counterfactual on the resting pool: a share cannot found its receiver, and a whole particle's sideways move is valued without the fall that would follow it (risk 27).

And in S23's place: S19 + S20 + S22 with nothing else fails 5 of 98 gate lines, K4 among them, worse than S19 + S20; S22 cannot stand without a change of the two-liquid pressure. That left one rule open, and the owner chose a bounded round on it (section 4).

The round (`controller/notes.md`, from "The round on the two-liquid face"; rulings R218 to R225 of the plan's ledger). Each candidate was written into the ledger before its results, and each was judged on the gate sets and on scenes built by hand for the states no gate scene holds. It found three things, each with a scene that isolates it: the mean at a vertical face (S24's cause); R24's leader in a held particle's weight (the row of mixed leaders); and the bottom pressure of a cell acting on its whole side face (the lone drop). Section 3.5 has the candidates side by side. The law written here is the fourth form tried, one more than the owner was told of, and it is the one form under which every laid state rests; it misses K8's sleep clause in one pour by the share tail.
