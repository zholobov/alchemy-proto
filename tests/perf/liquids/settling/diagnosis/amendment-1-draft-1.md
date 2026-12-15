# Liquid settling, amendment 1: the leading substance, a field at rest, and resting liquid under half a cell

Date: 2026-12-14. Status: **NOT FOR APPROVAL AS IT STANDS.** Builder-checked 2026-12-14 (section 13); then checked by five runs the owner asked for (section 14), which found its law S23 to be a regression and three of its statements wrong. Sections 1 to 13 are kept as drafted, as the record of what was checked; section 14 says what stands and what does not. Nothing is built from this document. It amends the settling design (`2026-11-23-liquid-settling-design.md`, "the design" below, cited by section) and through it the liquids design ("liquids"). Where the design and this document differ, this document stands once approved, and the plan's documents task writes it into both (section 10). The evidence is the measured arm of the wired tree (the plan's Task 14, arm M1: `tests/perf/liquids/settling/logs/m1/`) and the diagnosis round the owner asked for at the pause after that task. The round's records are kept with this document at `tests/perf/liquids/settling/diagnosis/`: `report-to-owner.md`, `controller/notes.md` (the running record, every figure below), `controller/variants_all.diff` (the scratch changes), `controller/*.log` and `controller/*.gd` (the runs and their scripts), `two-liquid-report.md` and `two-liquid/` (the two-liquid seat's own round). **Every figure marked "scratch" was measured on a copy of Task 14's working tree with the remedies behind switches (ruling R206), not on the tree; "as built" is the wired tree, arm M1.** This document names its laws S19 to S23, its bounds N10 to N13, the controller's calls C12 to C18 and its risks 20 to 31, continuing the design's numbers; the gates keep their names.

## 1. Intent

The wired tree fails six of the settling probe's 103 gate lines (arm M1: R24 on, the size rule on). The owner chose to have the causes traced before the GPU port, then asked for this amendment. Traced, the six are five things:

| lost gate line | cause | standing | what this amendment does |
| --- | --- | --- | --- |
| H7, the eruption: 17 mercury particles at the speed cap | a `FLUID` cell in which a gas ties or passes each liquid names the gas its leading substance (R23's ranking), and the liquid it carries is then weighed as that gas (R24): `rho` 1 258, `inv_rho` 54 625 975 against water's 65 536 | proven (liquids' record, and two counterfactuals here) | S19 |
| K1, the slack probe: the still column never sleeps | the solve stops within one quantum and leaves 67 to 205 q of gravity standing on each face of a deep column; a particle already moving takes that through the FLIP share every substep and is held at 800 to 1 350 q | proven (every velocity set to 0 once: the pool sleeps for good) | S20 |
| K1, the eight outside: `lay:4:m` awake | a cell is `FLUID` from half a cell and `AIR` under it, and an `AIR` cell is empty space to stages 8 and 9: a top cell counts a whole cell of head from half full and none just under (the design's risk 4) | proven (the 16-wide box and the mercury-under-water layer) | S21 to S23 |
| K8, both two-liquid pours: sorted and asleep late | the same step delays the sort; one ledge bead and the share tail (risk 2) are the rest | supported by traces | S21 to S23; met in scratch |
| H8, the game's size: `game:poured` never rests; the layering clause in two scenes | the same step keeps the pour churning (run on to tick 260: 70 to 111 particles moving throughout); the layering clause asks for a 64th of a cell where the laws level a dense liquid's surface to one particle | proven for the churn; the grain proven on hand-built states | S21 to S23; the clause and the scene's window re-worded (C12, C13) |
| H4, the sealed box | 25.5 cells of water laid in a sealed box of 24: no law can hold a cell to "a cell and a particle" there | proven | the scene's verdict re-worded (C14) |

Three laws change, all outside the settle stage: stage 3's choice of a cell's leading substance (S19), stage 13's blend where the field itself is at rest (S20), and what a partly filled top cell is to the pressure in stages 8 and 9 (S21 to S23). The settle stage's own laws S1 to S18 stand as written, and so do R24 and the size rule, which Task 14's arms kept.

## 2. Goals, non-goals, anti-goals

Goals, added to the design's G1 to G6:

- G7 Each of the six lost gate lines is met, or re-worded with what the laws give and why the old words asked for something else (section 8), and no line the wired tree passes is lost.
- G8 For liquid at rest the head a column passes down is continuous in the fill of its top cell: no step at half a cell.
- G5 stands: the stream, the splash, the bubble's rise and the washing of sand as under the laws as built.

Non-goals, each named:

- An exact sub-cell head. S22's head rises twice as fast as the fill under half a cell and not at all above it (5.5).
- The right sign of a light film's head over a denser liquid. It stays as liquids' free surface gives it; S22 and S23 make it continuous (5.5, risk 22).
- An interface between two liquids finer than one particle. That would take a share that founds its receiver; it is not in this amendment (C12, risk 27).
- The share tail on a wide pool (risk 2). Unchanged.
- Performance, as in the design.

Anti-goals:

- K15, or any law that changes the head of a `FLUID` cell. A top `FLUID` cell keeps its whole cell of head: that is what the stream's landing cell and the washing of sand lean on (the design's 6.1).
- A term keyed to a situation ("the top row", "under a stream", "over mercury") where a statement about fills, kinds and speeds would do.
- A gate passed by loosening its figure. A re-worded verdict says what the laws give by derivation and is measured before it is written.

## 3. The approaches, as measured

### 3.1 Three packages

All scratch, each over the probe's sets but `width` (risk 20), with no script error in any run, against arm M1 (the candidates' gates pass forms 93 of the 103 lines; the `sliver` set's five were run on their own and pass; the `width` set's five were not run):

| | as built | S19 + S20 | S19 + S20 + S21 to S23 |
| --- | --- | --- | --- |
| gate lines that fail | 6 | 4 | 2 |
| which | H7; K1 slack; K1 outside; K8 both pours; H8 two scenes; H4 sealed | K1 family; K8 one pour; H8 `game:poured`; H4 sealed | H8 (the layering clause in two scenes, `game:poured` not asleep by its run's end); H4 sealed |
| the eruption, particles at the cap | 17 | 0 | 0 |
| the slack probe, at rest (bound 60) | never | tick 21 | tick 15 |
| `lay:4:m` | awake | at rest at 197, sorted from 174 | at rest at 26, never unsorted |
| the two-liquid pours: sorted, asleep after the stop (bounds 30, 100) | +29, +126; +59, +72 | +22, +53; +40, +58 | +21, +77; +25, +63 |
| `game:poured` (the spigot off from tick 40) | never rests: 70 to 111 moving to tick 260 | still 67 moving at tick 260 | last motion tick 93, asleep from 104 |
| the family, at rest within 50 ticks (floor 53) | 54 of 58 | 52 | 58 |
| K3, the surface under a sixteenth (floor 64 of 66) | 64 | 64 | 66 |
| the plain pours, at rest after the stop (bound 50) | +36, +47 | +24, +32 | +25, +35 |
| K7, the first landing speed (needs 64 210) | 85 248 | 85 248 | 85 248 |
| the heap, the trap | | hash for hash as built | hash for hash as built |

The two lines the full package still fails are the two this amendment re-words (C12 to C14); under the re-worded verdicts both are met in scratch (section 8). The owner chose the full package.

### 3.2 Within S19: which line of the eruption's cause to cut

- **The ranking (chosen).** Gas is left out of the ranking in a cell that holds liquid or sediment. Scratch: no particle at the cap; the fastest particles 3 272 and 3 275 q, the bubble's own buoyant term and nothing else; `rho` 524 916 (the water row) and 7 078 516 (the mercury row).
- **The loading (not chosen).** R24 does not weigh a liquid or sediment particle as a medium that is a gas. Scratch: no particle at the cap either, but the cell's leading substance is still air, so the bubble takes no buoyant push and does not move in that substep.
- Under either, `motion`, `trap`, `heap` and the six game scenes end hash for hash as built.

### 3.3 Within S20: how wide the still-field rule is

- **Any change of the field under the rest speed is no change (not chosen).** It rests the slack (tick 18) and `lay:4:m` (tick 39), and it disturbs a live pour: slow flow loses the solve's small corrections, and the water pour then rests late and holds a cell over for a tick.
- **A field that is itself at rest (chosen).** The change is dropped only where the field the particle samples is under the rest speed before and after the solve. The plain pours pass 8 of 8.

### 3.4 Within S21 to S23: which liquid presses

Scratch, each with S19 and S20 but the first row, which was run without them:

| what presses in an `AIR` cell | the plain pours | `game:poured` | the family within 50 ticks |
| --- | --- | --- | --- |
| all its liquid, borne or in flight | **H4 lost**: the mercury pour holds a cell at 1 321 257 q at a tick's end | no motion from tick 70, sorted from 66 | **three asserts in one scene** ("the Laplacian does not fit a signed word", `gen:2:6:8:2`, which then never rests): K1 and K4 lost |
| all its liquid, where borne | **H4 lost**: the mercury pour holds a cell 302 239 q past "a cell and a particle" at a tick's end, the pit under the stream; K5 lost in the water pour | no motion at tick 90, sorted from 64 | 54 |
| borne, unless it falls faster than a tick of free fall (39 312) | **H4 and K1 lost** in the water pour (a cell at 1 160 855 q at tick 56; at rest +54) | no motion at tick 90, sorted from 65 | 57 |
| borne, unless it falls faster than the quiet speed | no tick ends over, one substep is, by 71 321 q; **K1 lost** (the water pour at rest +55) | 1 moving at tick 90, sorted from 85 | not run |
| borne and at rest: under the quiet speed in both axes (**chosen**: S21, S22) | 8 of 8; no cell over at any of the 732 substeps of either pour (the nearest 12 213 q under the line; as built 9 175) | last motion tick 93, sorted from 87, asleep from 104 | 58 |

Each clause is there for a measured failure: without "borne", liquid in flight presses sideways and a word of stage 11 is passed; without "at rest", the stream's own column presses on the pit under it. The chosen form is the only one that loses no hard gate; its price is in `game:poured`, where liquid that is still churning has no head until it slows, so the motion ends at tick 93 where the second row's form ends it by about tick 70 (risk 23).

## 4. What the owner decided

1. At the pause after Task 14, offered "trace the causes first" or "accept the six as unmet and go on to the GPU port": "a". The causes are traced; Task 14 stays uncommitted meanwhile.
2. After the round's report, offered (1) the design amendment for the full package and the re-wordings, for approval before any code, (2) the amendment for S19 and S20 alone, (3) no change: "1. for 8 processes instead of 4 - yes". This document is that amendment; the measuring runs may use eight probe processes.

The owner has not yet seen what section 8.1 reports of `game:poured`'s interface at rest; it was measured for this document, after the report.

## 5. The laws

### 5.1 S19 The leading substance of a cell that holds condensed matter is condensed (stage 3)

`dominant[c]` is the substance with the largest amount among the cell's liquid and sediment particles where the cell holds any (`fill_liquid[c] > 0`), the lower id on a tie. In a cell that holds gas alone it is as in force: the largest amount over the cell's particles, the lower id on a tie; 0 where the cell is empty. This amends R23's ranking. `cell_sub_amount`, which the merge scatter also reads, is not changed.

The reason is what a gas particle is in this solver: a bubble inside liquid. The atmosphere is not particles. So in a cell with any liquid the medium is the liquid, however much of the cell the bubble takes. What follows for the field's readers:

- Stage 3b (R24): a liquid or sediment particle is never loaded with a gas's density. A gas particle in a cell with liquid is a minority particle: unsupported it loads the cell with its own density, supported with the liquid's.
- Stage 13b: a gas particle in a `FLUID` cell that holds liquid has the liquid as its medium, also where the gas is most of the cell, and takes its buoyant push unless the support rule holds it (under an obstacle, or under a layer it does not fit). Stage 13b's own clauses are unchanged.
- `carried_below`, `supported` and the settle stage's flight gate read "the destination's majority" as its liquid wherever it holds any.
- The cell's `type`, `fill_all`, `fill_liquid`, `mass`, and the layer's own choice of what to draw (formed from the readback's slots, not from this field) do not change.

### 5.2 S20 A field at rest changes no particle by its change (stage 13)

For a particle the stage blends, let `pic_x`, `pic_y` be its samples of the new field and `old_x`, `old_y` its samples of the saved field (stage 5's copies). Where all four are under `REST_SPEED_Q` in magnitude, the blend's FLIP term is 0 in both axes: `vel' = vel + (pic - vel) * (FLIP_DEN - FLIP_NUM) / FLIP_DEN`, by orientation. Otherwise the blend is as in force. The rest rule and the cap follow as in force.

The reason: the rest rule already says a speed under `REST_SPEED_Q` is rest, and it was sized to the solve's slack (the constant's comment: one quantum a cell, summed over the column). A field under the rest speed before and after the solve is a field at rest, and the difference of two fields at rest is that slack, not an acceleration. As built a resting particle is shielded from it by the rest rule and a moving one is not: one particle in one pool has two stable states, 0 and creeping at about 20 times the slack (the slack stands in the new field, so the speed settles at the field's own speed plus 19 times the field's change). Under S20 the creeping particle loses a twentieth of its speed over the field's a substep and is zeroed by the rest rule.

### 5.3 S21 to S23 Liquid at rest in a top cell under half full presses (stages 2, 8 and 9)

- **S21 The resting amount.** `rest_liquid[c]` is the sum of the amounts of the cell's live liquid and sediment particles whose velocity is under `QUIET_SPEED_Q` in magnitude in both axes, taken in stage 2 with the cell's other sums. It is at most `fill_liquid[c]`. No stage between 2 and 8 writes a particle word, so it is the sum stage 8 would take.
- **S22 A borne `AIR` cell with liquid at rest is not empty space.** An `AIR` cell `a` presses when `rest_liquid[a] > 0`, `inv_rho[a] > 0`, and it is borne: the cell below it is an obstacle, outside the grid, or `FLUID`. To stages 8 and 9 its pressure is then `p_a = ((rest_liquid[a] * GRAVITY_SUBSTEP_Q) << INV_RHO_SHIFT) / FLUID_FILL_Q / inv_rho[a]`, non-negative operands and floors, in place of 0. Every other `AIR` cell reads 0, as in force.
- **S23 Its faces weigh by the same share.** The face between a `FLUID` cell `f` and a pressing `AIR` cell `a` has the weight `inv_rho[f] + ((min(inv_rho[a], AIR_WEIGHT_MAX_Q) - inv_rho[f]) * rest_liquid[a]) / (2 * FLUID_FILL_Q)`, the quotient by orientation, in place of `inv_rho[f]`: in stage 8's two sums and in stage 9's loss, the same value in both. The face to any other `AIR` cell weighs `inv_rho[f]`, as in force.

The `AIR` cell still has no equation and its `p` word stays 0: `p_a` and the weight are fixed sides of the solve, formed once a substep from stage 3's fields and S21's sum, and read by stage 8's sweeps and stage 9. They are not state between substeps.

Why the two clauses, each a statement about any liquid: liquid in free fall bears on nothing (an `AIR` cell over an `AIR` cell has no column under it to stand on), and liquid passing through a cell is not a weight on the cell below (a stream's particles are over the quiet speed, the speed at which the design's S5 already calls a pair loud).

### 5.4 What stays

The `FLUID` threshold at half a cell and the type; a `FLUID` cell's equation and the weight between two `FLUID` cells; a top `FLUID` cell's whole cell of head (K15 stays not adopted: no `FLUID` cell's head changes); stage 6's gravity and the faces stages 4 and 12 keep; `p` as state and the stopping rule; stage 7; stage 13b; S1 to S18; R24; the size rule; exact P5 (a pool at rest has a constant `rest_liquid`, so the solve's fixed point is a fixed point as before; H3 holds in every scratch run).

### 5.5 What the laws give, by derivation

- **Continuity at the threshold.** A top `FLUID` cell at rest with nothing above it reads `GRAVITY_SUBSTEP_Q << INV_RHO_SHIFT` over its `inv_rho`: the pressure that cancels gravity on its upper face. At `rest_liquid = FLUID_FILL_Q`, S22 gives exactly that value for a cell of the same density, and S23 gives the weight between two `FLUID` cells, the mean of the two `inv_rho`, or one above it (an oriented quotient against the mean's floor). At `rest_liquid = 0` both are the laws in force. So for a cell of liquid at rest the pressure and the weight on either side of half a cell differ by a quantum where they differed by a whole cell of head.
- **The head of a column of water**, n full cells under a top cell of fill f, read at the bottom cell in units of `GRAVITY_SUBSTEP_Q`: as built n for f under a half and n + 1 from a half; under S22 n + 2f for f under a half and n + 1 from a half. Continuous and never falling, and not the true n + f: the non-goal of section 2.
- **Two columns at 0.49 and 0.51 on a full row** (water): as built their bottom cells differ by 3 276, five times the rest speed, and the face between the two top cells is driven as hard toward the emptier one, whose cell then turns `FLUID` and the other `AIR`: about 800 type flips in 20 ticks in the 16-wide box, which never sleeps. Under S22 they differ by 0.02 of that, 66 q, under the rest speed; shares level the rest. Scratch: the same box has 2 type flips in its whole run and sleeps at tick 27.
- **Over a denser liquid.** A mercury cell under a `FLUID` water cell reads 3 276 + 214 695 936 / 35 195 = 9 376; under an empty `AIR` cell 214 695 936 / 4 854 = 44 230 (as built, read: 9 376 and 44 226). As built a water film just under half a cell is the second case and one just over is the first, a step of 34 850 that drives the mercury sideways (385 284 q lifted out of a flat row in four ticks) and keeps `lay:4:m` and `game:poured` awake. Under S22 and S23 a film of 0.4 of a cell gives 2 620 + 214 695 936 / 29 126 = 9 991 and one of 0.1 gives 655 + 214 695 936 / 10 922 = 20 312: continuous in the film. **The sign is not mended**: the mercury's pressure still falls as the film over it grows, because liquids' free surface counts a top cell as a whole cell of its own density. Between two mercury cells under films of 0.1 and 0.4 the face is driven 764 q a substep toward the thicker film (by this arithmetic; not run). Films level by shares within ticks and the scenes that hold one pass in scratch (`thin:*`, `lay:*`, both two-liquid pours); it is named as risk 22.
- **The still column.** With a slack of 67 q standing in the new field the creeping speed as built is about 20 * 67 = 1 340 q (read: 800 to 1 350 q). Under S20 a particle at 1 350 q closes a twentieth of its distance to the field a substep and is under 655 after 16 substeps at a slack of 67 q, 19 at 205 q; the rest rule then zeroes it.
- **The eruption's cell.** A quarter of a cell of air tying a quarter of water names air as built (the lower id) and water under S19.

## 6. Numbers

### 6.1 Constants

One is added to `LiquidConstants`, with its derivation in its comment and held by equality in `test_liquid_constants.gd`: `AIR_WEIGHT_MAX_Q` = 532 709 121, the largest `inv_rho` a `FLUID` cell can read (2^36 / 129, the bound stage 8's weight sum already leans on). S20 reads `REST_SPEED_Q` (655), S21 `QUIET_SPEED_Q` (16 384), S22 and S23 `GRAVITY_SUBSTEP_Q` (3 276), `INV_RHO_SHIFT` (16) and `FLUID_FILL_Q` (524 288), all as they are. No stored word is added or changes its meaning.

### 6.2 Bounds

In the design's manner: every intermediate one 32-by-32 product in two words or a 64-by-32 division, the twin asserting each bound where the value is formed.

- **N10 The resting amount is a word.** `rest_liquid[c]` is at most `fill_liquid[c]`, a word by N1's premise; in an `AIR` cell, the only place it is read, it is under `FLUID_FILL_Q`.
- **N11 The pressing cell's pressure.** `rest_liquid * GRAVITY_SUBSTEP_Q` is at most 524 287 * 3 276 = 1 717 564 212, a positive word. Shifted up by 16 and divided by 2^19 it is that product shifted down by 3, exactly (the GPU's road while `FLUID_FILL_Q` is 2^19 and `INV_RHO_SHIFT` 16; a test holds the two forms equal): at most 214 695 526. Divided by `inv_rho`, a positive word that is at least 1 024 (no `rho` is above the table's densest, 67 108 863): `p_a` is at most 209 663, under 2^18, and under one cell's head of the cell's own density.
- **N12 The face's weight.** `min(inv_rho[a], AIR_WEIGHT_MAX_Q) - inv_rho[f]` is under 2^29 in magnitude and `rest_liquid` under 2^19: one signed product under 2^48, divided by 2^20 by orientation. The weight lies between `inv_rho[f]` and the mean of the two terms, so it is a positive word of at most `AIR_WEIGHT_MAX_Q`, and four weights sum to at most 2 130 836 484: stage 8's divisor is a positive signed word, as in force. Without the `min` it would not be at the table's edge: an `AIR` cell may read an `inv_rho` up to 1 057 222 719 (`rho` 65), the mean with a `FLUID` cell's largest is 794 965 920, and two such faces with two `FLUID` ones pass 2^31. With the registry as it stands the `min` never acts (an `AIR` cell's `inv_rho` is at most 218 851 836, steam's); it acts only for a table that carries a density under about 258.
- **N13 Stages 8 and 9 with them.** In stage 8 a pressing neighbour's product is a weight under 2^29 by `p_a` under 2^18, inside the chain's 2^62 as in force. In stage 9 the difference of a pressure word and `p_a` is formed where the difference of a pressure word and 0 was: the bound in force (liquids B4) covers it, the twin asserts the fit, and H2 gates it over every set.
- **B4 stays open**, as the design's 7.4 leaves it. S22 adds no pressure above one cell's head of the pressing cell's own liquid. What the round saw: with all of an `AIR` cell's liquid pressing, in flight too, stage 11's assert fired three times in one family scene; with the borne clause no assert fired in any run. Why it fired was not traced (risk 26).

## 7. The GPU, the hash, the save

- **`liq_p2g`** (stage 2): one more per-cell atomic sum, `rest_liquid`; and what S19's ranking needs, the per-substance sums over liquid and sediment particles alone. The formulation is the builder's (a second bank beside `cell_sub_amount`, which stays as it is for the merge scatter); the twin is the reference.
- **`liq_normalise`** (stage 3): the ranking reads the condensed sums where `fill_liquid > 0`.
- **The pressing cell's two values.** `p_a` and the face's weight need the type of the cell below, which stage 3c writes, so they are formed after it: once a substep (a part of 3c's dispatch or a small one of its own) or inside the sweeps; both are exact and the choice is the builder's. Stage 8's forty sweeps read them unchanged. On the twin they are derived fields of `LiquidState`; the scratch kept them in statics, which `guard_liquids_hold_no_static_state` forbids.
- **`liq_jacobi`, `liq_gradient`** (stages 8, 9): an `AIR` side reads `p_a` and S23's weight in place of 0 and the `FLUID` side's `inv_rho`.
- **`liq_g2p`** (stage 13): four comparisons and the FLIP term's zero.
- **Arithmetic**: N11 and N12 through `liquid_math.glslinc` as it stands (one product in two words, the oriented division).
- **Parity**: `test_liquid_parity_stages.gd` gains scenes that take each law (a pressing cell above, beside and under a `FLUID` cell; a cell not borne; a gas tie; a particle moving in a field at rest), and the tick parity is rerun on Metal and under Vulkan as for any stage change.
- **The plan's GPU phase** has not begun. Its Task 16, which already changes stages 7, 13b, 3b and the support predicate on the device, takes S19 to S23 with them.
- **The hash and the save**: unchanged in form. `rest_liquid`, `p_a` and the weights are derived each substep like `fill_all`; nothing new is stored between substeps. Every replay figure moves; Task 14 has not pinned any yet, so they are pinned once.

## 8. Acceptance

### 8.1 C12 The layering clause reads the laws' grain (the design's 10.1 scenario 2 and H8)

**What was measured for this document** (scratch, the full package; `controller/layer_*.log`). At rest no column of either game-size scene holds any unsorted amount. The interface is not one row to a 64th:

- `game:laid_scaled` (at rest from tick 95): 95 320 q of mercury stands in row 68, all of it on the five ledge cells whose floor is the top of row 69 (16 152 to 22 214 q a cell), and 58 407 q of water lies in four pockets of row 69 (21 927 q the largest). As built: one bead of 105 352 q over a full mercury cell and pockets to 131 341 q.
- `game:poured` (last motion tick 93, at rest from 104): **the mercury's surface sleeps in a step**. Row 68 holds 807 544 q of mercury, 64 094 to 71 662 q a cell over eleven columns on one side; row 69 holds 996 260 q of water, 64 532 to 86 679 q a cell over thirteen columns on the other. Between two neighbouring columns the mercury stands 130 108 q apart, an eighth of a cell. The layer draws each of those cells by its majority (mercury in row 69, water in row 68), so it shows as one row. The owner has not seen this figure before this document.

**Why** (the two-liquid seat's cause C2, proven on hand-built states; its width in `game:poured` is by reading, not isolated by a run): under a lighter liquid a dense liquid's layer one particle thick cannot advance its edge. The edge cell's one particle can only pass whole, to the mirror state, value 0, which S7 refuses; a share needs a particle of its key in the receiving cell (S10, S15). Where the edge cell holds two particles one of them moves at a strict descent, so an edge stands no higher than one particle, and the layer behind it levels to the edge by shares. The design's own word for the stage is "flat to one particle and no finer" (6.10), and its section 14, item 6, records that this clause was worded by the author and never measured.

**The clause, re-worded.** In scenario 2 and in H8's judges of `laid_scaled` and `poured`, "the interface is one row" reads:

1. no column holds an unsorted amount above a 64th of a cell (C3's measure and tolerance; measured 0 q in both scenes, under every package);
2. there is a row r such that no cell above it holds more of the denser liquid than that liquid's largest live particle, and no cell below it more of the lighter than the lighter's largest live particle.

Met in scratch under the full package, the fullest cells against the largest particles: `laid_scaled` 22 214 q of mercury above the mercury's full row against 262 144, and 21 927 q of water in that row against 249 790; `poured` 71 662 q (and 99 532 q in a splash drop on a dry ledge, C6) against 195 206, and 86 679 q against 145 998. A particle is at most `SIZE_MAX_Q`, a quarter of a cell, at a tick's boundary, so the clause never allows more than that.

**What it leaves, flagged for the owner's playtest after Task 20**: a dense liquid's surface under a lighter one may sleep in a step of up to one particle, as wide as the pool. The other way, a share that founds its receiver, is risk 27.

### 8.2 C13 The two scenes' rest reads scenario 2's own window (H8)

The rest clause of `laid_scaled` and `poured` reads "the run ends at rest" on runs that end 90 and 50 ticks after the scene's last input (the lay at tick 10, the spigot's stop at tick 40); scenario 2's words are "within 100 ticks the solver sleeps". The clause becomes scenario 2's: at rest from at most 100 ticks after the last input, and the runs are lengthened from 100 and 90 ticks to 130 and 160, so that the rest is read held for 20. Scratch: `laid_scaled` at rest from tick 95, 85 after the lay (94 as built), which the present run passes by five ticks; `poured` from tick 104, 64 after the stop. For `laid_scaled` this moves a figure by ten ticks, to the design's own. The sort's own window, 30 ticks, is K8's and is not read by H8; in scratch `game:poured` is sorted from 47 ticks after its stop, later than K8's two pours (21 and 25): risk 31.

Where the two are written (the builder check's question 5): the clauses in `LiquidScenarios96.rest_clauses`, which holds no pin and which the probe reads on the twin; the run lengths in the probe's own table for the two scenes until the plan's Task 20, when the shared table of `test_liquid_scenarios_gpu.gd` and the windowed judges take both with the device's pins. Until then the device runs the laws before the settle stage and its windowed pins stand as they are.

### 8.3 C14 A closed region laid with more than its room has its own verdict (H4)

The design's 7.4 already says that at a fixed point a cell is over a cell and a particle only "inside a region closed by obstacles that holds more than its room", where the excess is spread by `e * e` and toward the lower pressure by `e * w`. H4 did not except it, and the sealed box (25.5 cells in 24) is that case: with no free surface the pressure stands symmetric about 0, S6 weighs the excess by `max(0, p)`, and the excess rests in the rows of weight 0, level to the dead band. H4 gains the exception in 7.4's words, and `odd:sealed`'s verdict is: at rest; H1; H3; no cell under a cell; and in each row the fills differ by at most `(n - 1) * (2 * SHARE_MIN_Q - 1)` over its n cells. As built and in scratch under the full package (one set of figures: nothing of S19 to S23 acts in a sealed full box): at rest from tick 3, the rows' spreads 7 985, 8 011, 958 and 0 q against 10 235.

### 8.4 C15 The trap's check reads a cell

H4's trap clause reads "no cell over a cell and a particle of gas", and the request's particles are 786 432 q: the mutant without C11 (a bunched cell of 1 572 864 q) passes it. The clause becomes: at rest the fullest corridor cell holds at most a cell. With C11 it holds 1 048 576 q exactly (as built; hash for hash under the full package); the mutant fails.

### 8.5 C16 The width boxes are re-laid; the boxes at half a cell become S22's probe

Risk 2's sixteen boxes were laid at exactly half a cell a column, on the type threshold, and so measured risk 4: none slept as built. They are re-laid at three eighths of a cell a column (as built they then sleep at ticks 21, 42, 95 and 224 for water at 16, 33, 64 and 90 columns, as risk 2 forecast). The boxes at exactly half a cell are kept, in water, as the threshold's own probe (one liquid is enough for the threshold, and the set's time is the wide boxes'). Scratch, full package: asleep at 27, 98, 317 and 536. Both are records (H1 to H5 only), as the design has them.

### 8.6 C17 Two tests of sediment under water are re-derived with their words changed

Both changed with the removal of stage 13b's push on sediment (the design's 6.1), not with this amendment; Task 14 raised them and they are ruled here.

- `tick_light_bed_under_pool_comes_to_rest`: the bed lifts and all the ash ends afloat. "Every floor cell holds exactly a cell of water" becomes "every floor cell holds a cell to the dead band" (at least `FRAC_ONE - SHARE_MIN_Q + 1`; read: 1 047 598 to 1 048 538 q), S11's own rest state.
- `tick_light_pile_under_water_rises`: the old end, a one-cell column of ash standing at ledge height, was what the old laws left. Under the settle stage the water goes down into the well, ash level with dry ledges is spread onto them as any liquid is and rests there as powder, and what stays over water is afloat; as built the end is untidy (64 512 q of ash under the water in the well, 22 632 q of water left on a ledge). The test's words become that, and its figures are taken by replay on the tree as committed. A tidier end needs the vertical phases before the horizontal ones, a change of S2 for every scene; it is not proposed on one scene.

### 8.7 The gates

- H1 to H3, H5, H6, K2 to K7 and K9: as the design words them.
- H4: with C14's exception and C15's trap clause. H8: with C12's clause and C13's window.
- H7: stands; met in scratch (S19).
- K1: stands. The floors are the design's until the measuring task replaces them by the tree's counts (the design's 10.2). Scratch: the pours +25 and +35; the family 58 of 58 within 50 ticks; the eight outside 8 of 8; the slack at rest at tick 15.
- K8: stands; met in scratch in both pours.
- A gate lost at the run of record goes to the controller and the owner before anything is pinned, as the design says.

### 8.8 Unit tests

Each law has twin tests with the quanta derived by hand in the comment, written and seen to fail before the law is built, and a row in `tests/COVERAGE.md`:

- S19: a gas tying a liquid, and passing each of two liquids; two liquids and a gas (the larger liquid; the lower id on their tie); sediment with gas; gas alone (as in force); an empty cell; `cell_sub_amount` unchanged; the eruption's cell with its `rho` and `inv_rho` by hand; a gas particle in a `FLUID` cell of mostly gas with liquid, not held by the support rule, takes stage 13b's push.
- S20: the blend's quanta by hand with and without the FLIP term (velocity 1 000, new sample 100, saved sample 40: 1 012 as in force, 955 under S20); each of the four samples at 654 and at 655; the rest rule after it; a particle in a `FLUID` cell and a carried one in an `AIR` cell.
- S21: a particle at 16 383 and at 16 384 on each axis; gas not counted, sediment counted, a dead particle not counted.
- S22: water at a quarter of a cell reads 1 638 and at `FLUID_FILL_Q - 1` 3 275; no resting liquid, 0; over an `AIR` cell, 0; borne by an obstacle, by the grid's floor and by a `FLUID` cell; `inv_rho` 0, 0; the solve's fixed point for a `FLUID` cell of water under a quarter cell at rest (4 914).
- S23: water on water (65 536 at any share); a lighter and a denser pressing cell, both signs through the oriented quotient; the `min` at a table on the density edge; stages 8 and 9 on one weight (a two-liquid column at rest is a fixed point).
- The pair across the threshold: two columns at `FLUID_FILL_Q - 1` and `FLUID_FILL_Q` drive the face between them under the rest speed.
- N10 to N13: a range row and a test driving each bound (exact T3).
- Small full-pipeline scenes pinned by replay: a row at exactly half a cell on a full row sleeps (as built it does not: the failing-first run); mercury under water in the cells of one row rests; a column deep enough to hold a particle creeping as built (about fourteen rows by the round's arithmetic; the builder finds the depth) sleeps; the eruption's two rows leave no particle at the cap.

### 8.9 Pins

Hand-derived tests that move with these laws: `test_liquid_stages_grid.gd` and `test_liquid_pressure.gd` where an `AIR` neighbour holds liquid at rest; the tests of stage 3's ranking where gas ties or leads a liquid; `test_liquid_velocity.gd` where a blend's four samples are under the rest speed; `test_liquid_buoyancy.gd` where a medium was a gas over liquid. `tests/perf/liquids/probe_twin_solver.gd` restates stage 13's blend for its bit-for-bit check against the solver and takes S20 with it. Every replay figure is taken once, by Task 14's own steps, after these laws are in the tree.

## 9. How it is built and measured

In the design's frame C10, on the tree's own code. Task 14's working tree is wired and measured but not pinned or committed. The plan gains the tasks for S19, S20 and S21 to S23 on the twin before Task 14 resumes: each with its failing tests first and its hand derivations, each run under `-d` through `tests/godot_safe.sh`, the law tasks built at the high tier and read by one source reviewer. Task 14 then removes its temporary switches, runs the acceptance sets once more on the tree as it is to be committed (the run of record: every set, `width` and the re-laid boxes among them, eight probe processes), replaces the floors, takes the pins and commits. Whether the new laws are their own green commits under Task 14's or part of its one commit is the plan's to say; no commit is red.

**C18 What the run of record is checked against** (the builder check's question 3). The plan's Step 7 asks that the tree as committed equal the chosen arm line for line, so that a leftover switch is found. No arm ran these laws, so the check is split. The switches are removed first, and the tree without the new laws is run against arm M1 on the sets that take minutes (the plan's amendment names them), line for line. The laws are then built. The run of record is the first measurement of the built laws: its gates decide; its differences from the scratch figures are listed and traced (risk 29) and are not a stop; a lost gate is. The plan's amendment is written after this document is approved, and the plan's Tasks 15 to 22 follow as planned, Task 16 with the device's forms (section 7).

Rough cost: about a million tokens (the plan's amendment, one law builder and one reviewer at the high tier, Task 14's remaining steps) and three to four hours of machine time for the run of record at eight processes (`width:vessel` alone took about three hours in one process under arm M1).

## 10. Amendments to the design and to liquids

The plan's documents task (Task 21) writes these, each as a dated amendment citing this document.

The design:

- The status line and section 1: the laws S19 to S23 and this document.
- Section 2, non-goals: "A sub-cell free surface in the pressure solve (16b's K15). It is not adopted" becomes: K15 is not adopted; liquid at rest in an `AIR` cell presses by S21 to S23.
- Section 6.1: S1's `dominant` is S19's; "K15 is not adopted ... The pressure's free surface stays as in force, with the half-cell `FLUID` threshold (risk 4)" gains S21 to S23 and what stays (5.4); "Unchanged: stages 1 to 6, 8 to 12, 13's blend ..." becomes: stage 3's ranking (S19), stage 2's sums (S21), stages 8 and 9 beside an `AIR` cell (S22, S23) and stage 13's blend (S20) are amended; the rest is unchanged.
- Sections 7.1 and 7.3: `AIR_WEIGHT_MAX_Q`; N10 to N13.
- Section 8, C5: "no law on R23's ranking is invented in a task" stands; S19 is the owner's, by this document. The calls C12 to C18.
- Section 9.1: the device's changes of section 7.
- Section 10.1, scenario 2: C12's clause. Section 10.2: the re-laid boxes and the boxes at half a cell (C16); the two scenes' runs and where they are written (C13). Section 10.3: H4 (C14, C15), H8 (C12, C13). Section 10.4: the rows of 8.8. Section 10.5: 8.9.
- Section 12: risk 4's outcome (this document, with what remains: 5.5, risks 21 and 22); the risks 20 to 31.
- Section 14, item 6: the clause as re-worded and measured.

Liquids:

- Section 4, the grid state: `rest_liquid` beside `fill_liquid`.
- Section 6.1: stage 2 (the two sums); stage 3 (R23's ranking as S19 amends it); stages 8 and 9 (an `AIR` side is p = 0 and the `FLUID` side's weight except a pressing cell, S22 and S23); stage 13 (S20 before the rest rule).
- Section 6.3: the free surface: an `AIR` cell with borne liquid at rest is a fixed side at `p_a`, not at 0.
- Section 6.4: the rest rule's paragraph gains S20 and its reason.
- Section 6.6: the medium of a cell with liquid is its liquid (S19); the history above it stays.
- Section 9, T6 and T7: the tests of 8.8; the probe's sets as amended.

Elsewhere: `tests/COVERAGE.md`; `tests/perf/liquids/REPORT.md` (the eruption's entry: cured by S19); `tests/perf/liquids/settling/REPORT.md` (the run of record).

## 11. Risks and probes

Each names its probe. Those read from the probe's sets (20, 21, 23, 26, 28, 29 and 31's figure) are read at the run of record, before Task 14's commit, and only a gate of section 8.7 stops it. The unit scenes of 22, 24 and 25 are built with their laws, as tests of what the law does there: integer facts, with no pass line beyond the law's own. 27 and 31 are the owner's to judge; 30 is the performance plan's. None waits for a later task (the builder check's question 4).

20. **The wide boxes and the vessel were never run under S19 to S23** (ruling R207: the `width` set is 5.8 hours of process time). Nine boxes at half a cell were run by a trace that reads first sleep and script errors, not the gates. Probe: the run of record's `width` set.
21. **The head is continuous, not exact**: under half a cell it rises at twice the fill, above it not at all. The cells under a sloping film are driven at up to twice the true difference. No scratch set shows harm. Probe: K1 and K3 at the run of record; the boxes at half a cell; the count of type flips.
22. **Over a denser liquid the head of a light film has the wrong sign** (5.5): continuous now, 764 q a substep between films of 0.1 and 0.4 by arithmetic, not run. Probe: a unit scene of an uneven water film on mercury, traced a substep at a time; `thin:*` and `lay:*` at the run of record.
23. **Churning liquid has no head until it slows** (S21's price): `game:poured`'s motion ends at tick 93 where the form without S21's clause ends it by about tick 70 and loses H4. Probe: `game:poured`'s last tick of motion and its sorted-from tick at the run of record; the owner's playtest of water poured onto mercury.
24. **Gas in a pressing cell.** S22 reads the liquid at rest, the type reads `fill_all`: where gas takes part of a top cell the step at the threshold remains by the gas's share. No scratch scene turns on it (the bubble is credited at tick 7 as built). Probe: that unit scene.
25. **One quantum of liquid outranks a cell of gas** (S19), and `carried_below` then reads that cell's majority as the liquid. Under S19 alone `motion`, `trap`, `heap` and the game scenes end hash for hash as built, so only the eruption turns on it in the sets. Probe: unit scenes at 1 q; R152's fixtures (the design's risk 9) rerun.
26. **Stage 11's word with liquid in flight pressing**: three asserts in one family scene without the borne clause, none with it, the mechanism not traced. Probe: H2 over every set at the run of record; a trace of `gen:2:6:8:2` without the clause if the count is not 0.
27. **The re-worded layering clause allows a step of one particle** (8.1). If the owner's playtest finds it shows, the remedy is a share that may found its receiver: a new particle made inside the settle stage's pair thread, the largest change this round met, with a slot rule of its own on the device. Not designed, not run. Probe: the playtest; the interface's per-cell figures in the probe's record.
28. **S20 without S21 to S23 costs the family a counted gate by one scene**: 52 within 50 ticks against 54 as built (floor 53), alone and with S19 beside it; the two-liquid rest times scatter by tens of ticks either way between the candidates (the mean 27.3 ticks against 26.1). Under the full package the count is 58. Probe: K1 at the run of record.
29. **The scratch laws and the built laws may differ in a detail**: S21's sum is taken in stage 2 where the scratch took it at stage 8 (equal by reading), and S23's `min` was never run (it never acts on the registry). Probe: the run of record's figures beside the scratch figures, set for set, each difference traced.
30. **The device's cost**: one more atomic sum a particle in stage 2, one more bank of per-substance sums, and two words a face beside a pressing cell. Cost is the performance plan's; named so it is not a surprise.
31. **`game:poured` sorts later than the sandbox pours** (47 ticks after its stop in scratch against K8's 30). H8 does not read it; if the owner wants the game-size pour held to K8's window it is a gate this document does not add.

## 12. The author's choices, and what is not explained

The author's choices, each to be corrected by the owner; the approval of this document takes them as written (the builder check's question 2):

1. `AIR_WEIGHT_MAX_Q` and the `min` of S23 (N12): the law as run has none; it is added so that stage 8's divisor is a word for every table the check admits. The other way is to raise the table's density edge to about 258, which refuses data.
2. S21's sum in stage 2, and `rest_liquid` in place of the scratch's `min(resting, fill_liquid)` (equal).
3. S20's condition jointly over the four samples, as run (a form an axis at a time was not run).
4. S19's reach, any condensed amount in the cell, as run.
5. C12's wording and its grain (the liquid's largest live particle); C13's window and where it is written until Task 20; C14's row bound; C16's three eighths; C17's words; C18's split of the plan's Step 7.
6. That S19 to S23 are built before Task 14 pins, so every replay figure moves once.

Not explained, and not needed by any law above: why arm M3 (the size rule off) meets `game:laid_scaled`'s old layering clause; why the count of the family's two-liquid scenes that meet the old interface clause differs as it does between packages (8 of 47 as built, 10, 11, 15 and 23 under the candidates); why a pool freezes in the slope it does; the design's risk 19 (50 of 66 scenes differ from spike 4's AX); why `deep:Water` is still moving at its run's end (1 300 particles in scratch under the full package, 5 317 as built; the set has no rest gate).

Questions for the owner: one. Section 8.1 reports a state the owner had not seen when choosing: under the full package the game-size pour sleeps with the mercury's surface in a step of an eighth of a cell across the pool, drawn as one row. This document proposes to accept it as the laws' grain (C12) and to look at it in the playtest after Task 20. The other way is risk 27's law, designed and measured before the GPU port.

## 13. The builder check (2026-12-14)

A fresh reader planned from the first draft, recomputed its figures and bounds from the code, and read the laws of section 5 against the scratch code term for term (`diagnosis/builder-check-amendment-1.md`). It found the laws buildable as written.

What it corrected, now in the text: the creeping speed is about 20 times the slack, not 19, and the decay under S20 takes 16 to 19 substeps, not 15 (5.2, 5.5); the two columns of 5.5 differ by 66 q, not 65; S23 at the full share is the mean or one above it; section 5.1's sentence on stage 13b said "always" where the push is for a gas particle in a `FLUID` cell that the support rule does not hold. Everything else held: 9 376, 44 230, 9 991, 20 312 and 764; N10 to N13, the four weights inside a signed word and the `min` never acting on the registry among them; 1 012, 955, 1 638, 3 275 and 4 914. S19, S20, S21 (but for its place in stage 2), S22 and S23 (but for the `min`) match the scratch code. Two build notes are in sections 7 and 8.9 (no statics; the probe's own copy of the blend).

Its five questions:

1. **Did the owner accept the stepped interface (C12), or ask for risk 27's law?** (The owner's.) It is this document's one question, at the end of section 12. Risk 27's law would be designed and measured before Task 14 can pin.
2. **Are section 12's choices approved as written?** (The owner's, by the approval.) Section 12 says so.
3. **What is the run of record checked against?** (The controller's call C18, section 9.)
4. **Do the risks gate Task 14's commit?** (Answered in section 11's head.) The gates of section 8.7 do; the risks' probes are read at the run of record or built as tests, and none waits for a later task.
5. **Do C12 and C13 change the table the windowed device test shares?** (The controller's call, section 8.2.) Not until Task 20.

## 14. The owner's checks after the draft (2026-12-14)

The owner declined to decide on the draft while so much of it was unrun, and five checks were made on the scratch copy (`tests/perf/liquids/settling/diagnosis/controller/notes.md`, the sections from "The owner's five checks"; every figure and its log is there).

What the checks found:

1. **S23 is a regression and is withdrawn.** A flat mercury pool under a water film that has a dry edge (a film of 1, 3 or 4 eighths of a cell over half the pool) never comes to rest under S19 to S23: after 120 ticks 74 to 237 particles are moving and up to 2 932 260 q of mercury is out of its rows; as built the same scenes are asleep from tick 1 to 9 with the mercury still. It is S23 and not S22 (S22 alone rests them as the laws as built do). The cause is the weight S23 carries into the film, the mean of the two inv_rho that a face between two FLUID cells has in force: under a lighter liquid it reads the denser cell at about twice the lighter's weight where the same cell under nothing reads a whole cell of its own (9 376 against 44 230 for mercury under water). No gate scene holds a film with a dry edge, which is why 3.1's table shows two lost lines and not this. Section 5.5's "the scenes that hold one pass in scratch" was true and not enough, and its 764 q overstates a film that covers the pool (the largest face read is 360 q at films of 1 and 3 eighths).
2. **The borne clause's measured reason was a misattribution.** The three asserts of stage 11 (3.4's first row, 6.2's note on B4, risk 26) were the eruption's own cell: a pit led by air at rho 1 258 and inv_rho 54 625 975, on a FLUID|FLUID face that S22 and S23 do not form. With S19 and no borne clause the scene runs clean. So S19 is the cure, "each clause is there for a measured failure" does not hold of "borne", and with and without the clause the gates differ only in which clause of K8 is lost. The clause stands on its argument alone.
3. **S22 holds in one liquid.** The width set under S19 + S20 + S22 (S23 changes nothing in one liquid): H1 to H5 PASS, 15 of 17 scenes at rest (1 as built), the vessel asleep 60 ticks after its stop (194 as built); the 64 and 90 boxes of oil are not at rest when their runs end (the design's risk 2). Risk 20 is closed.
4. **The deep column rests.** `deep:Water` is at rest from tick 102 under the package; the probe's run is 60 ticks. Section 12's "still moving at its end" was the run's length.
5. **The step of 8.1 is the settle stage's grain, in two forms**, each shown by a counterfactual on the resting pool: a share cannot found its receiver (one seeded particle in the layer's one empty cell, and thirteen columns level), and a whole particle's sideways move is valued without the fall that would follow it (a particle seeded past the edge sinks at once; the edge stands). Part of what 8.1 calls a plateau is mercury lying on the vessel's two ledges; the free surface's step is 0.115 to 0.15 of a cell. It is the same under any pressure law tried. C12's question to the owner stands as asked.

What was measured in S23's place, and is not proposed:

- **S19 + S20 + S22 alone**: 5 of 98 gate lines fail, K4 among them (two family scenes end unsorted). Worse than S19 + S20 (4, none of them K4). S22 cannot stand without a change of the two-liquid face.
- **S22 with "a vertical face between two FLUID cells weighs by the lower cell's inv_rho"** (every cell reads the pressure above it plus a whole cell of its own weight; nothing changes in one liquid): the film scenes rest as built and 94 of 98 gate lines pass, but K9 is lost in one scene (mercury through oil takes 1 991 substeps where the pace derives 1 221: the pressure pushes on a dense minority again, which the design's 6.1 took away) and K8 in one pour (asleep 128 ticks after its stop).

What stands: S19 and S20, as written and as measured. C14, C15, C16 and C17 do not turn on S21 to S23. What does not: S23; S21 and S22 until the two-liquid face has a law that keeps both the film with a dry edge and the pace; C12 and C13, which re-word H8 for a package that no longer exists; N12 and the constant of 6.1, which were S23's.

What is left open is one rule, the weight of a vertical face between two FLUID cells of different density, and it is the owner's whether a further round is spent on it.
