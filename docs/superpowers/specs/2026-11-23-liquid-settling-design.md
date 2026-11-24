# Liquid settling: pair descent and shares inside the particle solver

Date: 2026-11-23. Status: builder-checked 2026-11-23 (section 15) and brought up to date with spike 4 and the owner's choice of the paced sink; for the owner's approval; nothing is built from it before that. Binding above this document: the liquids design (`2026-11-02-liquids-design.md`, "liquids" below), which it amends section by section (section 11), and through it the exact arithmetic design ("exact") and the coarse-grid core design ("core"). The evidence is four throwaway spikes on the twin at `1eb324e` ("spike 1" to "spike 4" below, cited by their report sections), plan Task 16b's study (`tests/perf/liquids/poured_pools/`, "16b" below) and the root cause of playtest report 1 (the plan's ledger, 2026-11-22). The records are in the repo at `tests/perf/liquids/settling_spikes/`: a `README.md` and the folders `playtest-1/`, `spike-1/`, `spike-2/`, `spike-3/` and `spike-4/`, each spike's with its `brief.md`, `report.md`, `spike.diff`, `logs/` and `tools/`; `spike-4/spike.diff` is cumulative over the four. Who decided what is said where it is decided: the owner (section 5), the controller (section 8, each call marked so the owner can correct it; three of them are rulings R169 to R171 of the plan's ledger), the author (section 14 lists every place where the evidence did not settle a law and the author chose). The plan's ledger numbers the rulings that follow from R172; this document names its own laws S1 to S18, its bounds N1 to N9, the controller's calls C1 to C11 and its gates H1 to H8 and K1 to K9.

## 1. Intent

A poured pool must come to rest, and in a right state. Under the laws in the tree it does neither. The owner's playtest of 2026-11-22: "first just with mercury - it never settles and there are empty cells near the bottom of pool". The twin reproduced it for mercury and for water alike (60 ticks of the spigot straight down in the sandbox's vessel, 55.456 cells, 720 particles): 24 seconds after the stop 305 and 248 particles still move, the vessel's one-cell pit holds 5.467 cells of mercury (5.544 of water) and the cell above it holds nothing. The cause, each link read: nothing bounds what a cell holds; the pit's 71 particles lie on the floor edge where the pressure solve's relief reaches no particle; stage 7's correction therefore reads the cell as a source at full strength for ever and stirs the pool. With the pit walled off the same pour sleeps, as 55.456 cells squeezed into 23: a rest in a wrong state. That is the bound on a cell's fill the liquids design left open (its section 4, R147), and it is not the only thing in the way: 16b had already found that a poured two-liquid pool rests under no set of 21 candidate laws added to stages 7, 13b and 14, and read the cause as those stages acting through fields that every particle in reach reads in the same substep, so a move the state calls for by one particle is made by two or three.

The owner's decision after the root cause: "option 3 followed by 1. this is important problem that we must root cause and fix", that is, the settling stages are redesigned with the design approved first, and no "liquids never sleep" fallback is taken; and "hold merge until redesign lands".

This design replaces the two laws that hunt (stage 7's density correction, stage 13b's push on liquids and sediment) by one stage that chooses which particle moves: after advection, disjoint pairs of neighbouring cells lower one integer potential by strict descent, moving whole particles and passing parts of their amounts. Where one liquid passes through another the same stage carries it, at a pace set by the two densities and the medium's viscosity (the owner's choice after spike 4). The pressure solve, the FLIP transfer, advection, the stream, the splash and the bridge stay as they are.

## 2. Goals, non-goals, anti-goals

Goals:

- G1 Rest. A poured pool of one liquid or two is asleep (exact P5: the changed flag clear, the substeps skipped) within a stated number of ticks of the stop, and the state it sleeps in is an exact fixed point (24 more substeps with the skip off set no flag and move no hash).
- G2 A right state at rest. No cell holds more than a cell and a particle; no cell under liquid is empty; the surface is flat, to the dead band's figure where the top layer reaches every column and to one particle where it is lone drops on a full row; heavier lies under lighter in every column (C3: strictly on the acceptance family); the owner's pit holds a cell.
- G3 Books. Per-substance amount, energy and solute amounts are unchanged by every run of the stage, to the quantum (exact G2, T2).
- G4 Replay. The stage is an integer function of the state; its result does not depend on the order its pairs are walked in (exact S1, S4), so the GPU matches the twin bit for bit.
- G5 The motion that worked stays. The stream, the splash, the bubble's rise and the washing of sand read as under the laws in force (spike 3, sections 5 and 12): scenarios 4 and 5 of liquids 9 keep their physical conditions.
- G6 Viscosity orders the liquids: a thicker liquid levels more slowly and lets a heavier one sink through it more slowly, by its data value and no other knob.

Non-goals, each named as out of scope (C7 gives the reasons):

- Performance. The G6 budget of liquids 2 is not re-argued here; it is its own plan after this one.
- Motion feel beyond what the measures of section 10 show.
- The console lines "holds a fifth substance, raise MERGE_SLOTS" and "portion overflows" of the owner's mixed play.
- A liquid more viscous than 3 `FRAC_ONE` (stage 11's implicit step).
- Surface tension. A splash drop left on a flat ledge stays where it lands (C6).
- A sub-cell free surface in the pressure solve (16b's K15). It is not adopted (section 6.1).
- The pressure bound of liquids B4 (section 7.4 keeps it open and says why).

Anti-goals, a failure even if it works:

- A relocation of matter farther than the neighbouring cell. The owner rejected it: "A is just teleporting and looks like a hack".
- A term keyed to a situation (the pit, a ledge, "the top row", "under a ceiling") where a generic law would do (the project's "emergent, not rules"; liquids 2).
- A rest reached by tolerating a wrong state (the walled-off control above; 16b's raised rest speeds).
- Matter deleted by a dust threshold (exact R3); a float anywhere in the stage; a tolerance inside a unit test (the gates of section 10 are counts and integer bounds, each an equality or an inequality on integers).
- A write whose value depends on thread order.

## 3. Constraints

- GDScript only; the twin is the reference and the GPU stage is integer GLSL that matches it bit for bit (liquids G5, exact S6, T8).
- Integer laws: every intermediate a product or a division the GPU can form in two words, signed quantities divided by orientation (liquids B1, B5).
- Behaviour from generic laws on fills, densities, pressures and viscosities; never a situation rule.
- Substances are data: no `.tres` changes. Every constant below is the solver's, not a substance's.
- Every law unit tested with integer equalities and a hand derivation in the test's comment (exact T1); multi-tick figures pinned by replay and said to be so (exact T4).
- Never `@warning_ignore`. No float in the stage: the static guards that walk the twin and the shaders take the new files.
- The tick boundary of liquids 3 and the mirror law of liquids 7.4 stand: nothing in this design moves matter between cells at the boundary.

## 4. The approaches

### 4.1 Three approaches

1. **Discrete pair settling inside the particle solver (chosen by the owner).** A stage that moves whole particles, and since spike 3 parts of their amounts, between paired neighbouring cells by strict descent of one potential. Cost: one more stage of four phases a substep, each with its own cell lists; stage 7's correction and stage 13b's push on liquids removed, so every multi-tick pin of the unit suite moves; a GPU stage with two-word arithmetic; and what spike 3 measured as the price of shares (section 4.2).
2. **Patch stages 7, 13b and 14 (not chosen).** Measured twice. 16b tried 21 laws as add-ons, seven sets of them on its family of 58 scenes: the best set by rest left 38 at rest with 4 meeting every criterion, the best by criteria 18 with 24 at rest; no set rests and sorts. Spike 1's V1 (the settle stage as first briefed, added with the correction off and stage 13b and every other law kept): 13 of 58 at rest, 6 passing, neither playtest pour asleep. It is the cheapest to build and it does not work.
3. **Rested liquid held as cell contents (not chosen).** A pool that has come to rest would leave the particles and be held by the cell world as portions, spawned back when disturbed. Not measured; its costs are by reading: a second representation with a handoff both ways and a wake rule of its own, the mirror law of liquids 7.4 and the save restated, and a levelling and sorting law still to be written, in the cell world instead of the solver.

### 4.2 Within approach 1: how the last half cell levels

Pair descent by whole particles alone rests the pours as a mound: each neighbouring pair differs by at most one particle, so no pair move lowers the potential (spike 1, 4.8: 7 to 8.8 particles of spread over 16 cells). Three ways to level it were measured.

- **A, far relocations at a viscosity pace.** Rejected by the owner as a teleport. It rests and sleeps (spike 2's A2 with pressure-volume work: pours asleep 21 and 15 ticks after the stop, family 58 at rest), but 577 of the 3 080 horizontal moves of the mercury pour were relocations of up to 32 cells, its stride grid leaves states two particles apart, and its pace constant was invented.
- **D, real flow alone.** Measured: it cannot sleep. A surface of whole particles always has a one-particle dip; the pressure under the dip pushes the row below by 28 to 132 quanta a substep for ever; a rest rule that ignores that push leaves a slope of its own size (spike 2, 4.4). D's best form never rests the pours in 200 ticks and leaves 5 of 58 family scenes awake.
- **Sharing, chosen** (the owner's "1" of 2026-11-23). A particle passes part of its amount to a particle of its merge key in the neighbouring cell, by the same strict descent. The one-particle dip is filled exactly, so the push that kept D awake is gone: at rest the largest push on a particle is (0, 1) quanta, against (156, 331) under A.

| | laws in force | 16b's best set | spike 1 V5 (far pairs) | D (spike 2 D5) | A (spike 2 A2 + PV) | sharing (spike 3 W, dead band 256 q) | the design (spike 4 AX, dead band 1024 q) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| pours asleep, ticks after the stop | never | not run | 14, 14 | never in 200 | 21, 15 | 38, 112 | 20, 30 |
| pours: off level at the end | 61, 68 particles | | 1.8, 1.9 particles | 2.8, 3.8 particles | 1.85, 2.54 particles | 0.014, 0.015 of a cell | 0.049, 0.031 of a cell |
| pours: fullest cell at the end | 5.47, 5.54 | | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| family of 58: at rest | 11 | 38 (or 24) | 57 | 53 | 58 | 57 | 58 |
| family: at rest within 50 ticks | 7 | | 56 | 41 | 57 | 50 | 53 |
| family: sorted strictly | 25 | | 42 | 46 | 46 | 21 | 58 |
| scenario 5, sand washes | yes | | no | no | no | yes | yes |
| scenario 4, bubble credited at tick | 7 | | 4 | 4 | 4 | 7 | 7 |

The last column's one-liquid figures are spike 4's arms B and A, on the evidence section 10.3 gives.

What sharing costs, from the figures of spikes 3 and 4:

- **A diffusion tail.** Neighbour-only levelling is a diffusion: the wait grows with the square of the pool's width over the pace. A 33-cell pool unpaced has a time constant of about 9.5 ticks (theory for pair averaging, 8.7). The water pour at water's half pace is flat within a particle 46 ticks after the stop and asleep at 112 with a dead band of 256 q; 19 and 30 at 1024 q (C1). No particle moves in the tail; it is shares alone (spike 3, 12).
- **Flatness, by the dead band that shortens the tail** (C1): the surface ends within a 64th of a cell in 40 of 66 scenes under AX at 1024 q, against 59 under W at 256 q.
- **Strict sorting was not a cost of shares.** Spike 3 lost it (21 of 58) and the first draft of this design gave it up for a tolerance. Spike 4 showed the loss was a missing candidate: an irregular amount cannot cross full cells by a whole swap. With the exchange with change (S17) the family sorts strictly in 58 of 58 (section 4.3; spike 4, 4 and 6 item 3).
- **Sizes drift.** Under AX particles reach 661 750 q (35 of 66 scenes end with one over a quarter of a cell, 3 with one over a half) and 626 of 11 694 are under a 64th. No spike built a rule for it (C4, section 6.11).
- **The splash is real again**, as under the laws in force: 638 of 750 particles moving at tick 60 of the mercury pour, and 20 of 58 scenes end with drops on ledges (spike 3; C6).

### 4.3 Within approach 1: how one liquid passes through another

The builder check read from the first draft's laws that a heavier particle in full cells of a lighter liquid takes one equal-amount swap in the phase of even rows and one in the phase of odd rows: two rows a substep, where stage 13b gives about a cell a tick today. No spike log showed it. The owner asked for the facts before choosing (section 5, item 9), and spike 4 gave them.

- **Before the choice: the exchange with change (the controller's call C8, ruling R169).** Spike 4's first phase confirmed the fast sink and found something larger: without one more candidate neither option moves an irregular amount through full cells. A sand grain of 16 573 q never left the top row in 200 ticks, the pool asleep. Of a cell of mercury, three quarters hung mid-pool asleep (284 623 q at row 32 and 501 809 q at row 39 of 70). Under the pace alone none of it arrived, and the family's strict sorting was 23 of 58 fast and 12 paced. With the candidate both arms sort the family strictly in 58 of 58, the grain sinks and the cell of mercury arrives whole. It is in the design whichever rate is chosen (S17).
- **B, fast (not chosen).** Spike 3's laws as they stood, with the change (arm BX). Everything that fits moves two rows a substep, whatever the substances: 24 cells a tick over the six rows of the test's pool, and 23.43 over 41 rows for mercury in water, in oil and in acid, for sand, for water rising in mercury and for oil rising in water alike, where the laws in force give 0.49 to 0.80 and let oil rise at 0.08. Nothing in the swap reads a density beyond its sign, or a viscosity. Before the change it was also nothing at all for what does not fit. Its figures: family 58 at rest, 51 within 50 ticks, median wait 24, the latest 271; water on mercury sorted 16 ticks after the stop and asleep at 109; mercury into water 22 and 71. Its cost is the look and not the state: a blob crosses 41 rows in under 2 ticks, the rate that was treated as a fault for gas, alike for every substance. It keeps no stored word and no pool waits for a passage.
- **A, paced (chosen by the owner: "a").** Arm AX: a passage waits for a credit that grows at a rate set by the two densities and the medium's viscosity (S18). The registry's pairs pass at 0.2 to 1.8 cells a tick, mercury in water at 0.92 against stage 13b's 0.80 today. Its figures: family 58 at rest, 53 within 50 ticks, median wait 25, the latest 113; water on mercury sorted 21 ticks after the stop and asleep at 91; mercury into water 22 and 62. Its costs: one particle word, which exists and now carries the credit; a pool is awake while anything passes (511 waiting pair-phases in the deep-column scene, 7 350 in the water-on-mercury pour); `lay:4:m` stays awake, where BX rests it at 91 ticks. One-liquid pools are untouched: the pours and the heap are equal line for line with the pace and without, the eleven one-liquid fills hash alike under all four arms, and scenarios 4 and 5 keep their figures.
- **In the sandbox's own pours the two look alike** (spike 4, 2: frames at 20, 44 and 62 ticks). The vessel holds three rows of water, and under the stream the flow carries the mercury down, not the stage. The pace is a choice about deep quiet liquid.
- **Three forms of the pace were built.** The credit, kept. A clock with no stored word: the same steady rates, but the first move depends on where the clock stands and on the row's parity (0.62 and 0.79 cells a tick over six rows against 0.92), and every tracer of one pair of substances steps in the same substep. The exchange share's cap alone: every whole tracer stays at two rows a substep. The credit is the only form that gives each particle the stated rate from the substep it starts (spike 4, 5).

| | BX, fast | AX, paced |
| --- | --- | --- |
| mercury through 41 rows of water, ticks | 1.75 | 44.33 |
| family at rest, of 58 / within 50 ticks / median wait | 58 / 51 / 24 | 58 / 53 / 25 |
| family sorted strictly | 58 | 58 |
| water on mercury: sorted / asleep, ticks after the stop | 16 / 109 | 21 / 91 |
| mercury into water: sorted / asleep | 22 / 71 | 22 / 62 |
| eight outside scenes at rest | 8 | 7 |
| stored state | none | one word a particle |

## 5. What the owner decided

In the owner's words, in order:

1. After the root cause: "option 3 followed by 1. this is important problem that we must root cause and fix". The settling stages are redesigned, the design approved first; no "liquids never sleep" fallback. And: "hold merge until redesign lands".
2. The playtest: "first just with mercury - it never settles and there are empty cells near the bottom of pool". This is the first acceptance scene (section 10.2).
3. "begin redesign".
4. On scope: "we will focus on other things later when we solve current issue". The design is held to pools coming to rest correctly; the motion is kept as it is.
5. "yes", to approach 1, discrete pair settling inside the particle solver, starting with a throwaway spike.
6. On the levelling question: "test both. but im leaning to D as A is just teleporting and looks like a hack". Both were tested (spike 2); A is rejected by these words and D by its measurement.
7. "1", choosing the third test: sharing amount between neighbours, no far relocations (spike 3).
8. "always persist all results, reports etc". The spikes' reports, patches, logs and tools are kept in the repo (`tests/perf/liquids/settling_spikes/`); the plan's probes persist their records the same way (section 10.2).
9. On the builder check's question 3, how fast a heavier liquid sinks through quiet liquid, before choosing: "first verify with exact tests and only then present me with choice based on exact facts". Spike 4 is that verification (section 4.3).
10. After spike 4's figures, choosing the paced option: "a".

The basis that follows from these is spike 4's arm AX as built (the switch set `AX` of `tests/perf/liquids/settling_spikes/spike-4/tools/variants.sh`): spike 3's winner W at a dead band of 1024 q, with the exchange with change and the sink pace in its credit form; with the controller's calls of section 8 and the author's choices of section 14.

## 6. The laws

### 6.1 Where the stage runs, and what else changes in the substep

- **S1 The settle stage is stage 14b**: after stage 14 (advection), before stage 15 (the free-surface conversion), in every substep that runs. It reads the particles as advection left them, this substep's stage 3 fields (`type`, `fill_all`, `dominant`, formed before advection and written by no phase of the stage), this substep's pressure `p` of stage 8, the obstacle mask and the substance table's `density_q` and `viscosity_q`. It writes particle words only.
- **Stage 7's density correction is removed**, on both sides of the target (rulings R26 and the push before it). Stage 7 is the divergence alone. `DENSITY_STIFFNESS_Q` and the free-surface predicate that served the pull leave the solver. Over-fill no longer enters the pressure; what a crowded cell does about it is S6's compression term.
- **Stage 13b runs for gas particles alone.** Its law for a gas particle is unchanged (R20, R22, R23, R61's exclusion of gas). A liquid or sediment particle takes no buoyant push: it sinks or rises through another liquid by the stage's descent (the gravity term of S6), at the pace of S18. With 13b on for every kind, spike 1's V5 loses 9 scenes' rest.
- **Gas is no candidate of the stage** (S4): a bubble rises by stage 13b and the projection as today. With gas a candidate the stage lifts it a row a phase and the bubble of scenario 4 reaches the atmosphere in one tick where it takes four (spike 2, 6.3; spike 3, 5.1). One case is excepted, by the controller's call C11: a pair that holds gas and nothing else (S4).
- **The fit test is the support test.** In `LiqBuoyancy.carried_below` and in the layer clause of `LiqBuoyancy.supported`, "the destination is full", `fill_all[dest] >= FRAC_ONE`, becomes "the particle does not fit the destination", `fill_all[dest] + amount > FRAC_ONE`. The other clauses stand (off the grid, an obstacle, the majority's density, R61's afloat clause). The reason is the stage's own rest state: the stage fills a cell until the next particle would not fit and no further, so a resting pool's cells lie a fraction under a cell, and under the test in force every film particle on such a cell is in free fall (spike 1, 4.1: 145 of 157 particles moving). With the fit test the stage's acceptance and the support agree to the quantum (S16). Its readers are those of today: stage 13 and stage 14 (R25), stage 3b (R24, see C5), stage 13b for gas, and the stage's flight gate (S4). Spike 1's V5 without it: 45 at rest against 57.
- **K15 is not adopted.** The sub-cell free surface in stages 8 and 9 (16b's K15, spike 2's mass form) is not needed for rest once shares level the surface, and spike 3 traced that it breaks erosion by itself: on the tree with nothing but K15 the stream's landing cell reads 41 309 against the 64 210 erosion needs (spike 3, 5.2). The pressure's free surface stays as in force, with the half-cell `FLUID` threshold (risk 4).
- **Exact P5 sleep is unchanged.** All four phases run in every substep that runs, so one substep that stored no motion word and no pressure mapped the state to itself (liquids 6.4). A move stores a position, a share an amount: both are motion words (`LiquidState.MOTION_WORD_MASK`) and set the changed flag through `set_particle`. The energy and solute words a share carries are not motion words and never move without an amount. The sink credit of S18 is a motion word, added to the mask: it crosses substeps and feeds the stage, which is R18's own test of one. So a pool with a passage waiting keeps its flag set, and the law of P5 stands as written.
- **Unchanged**: stages 1 to 6, 8 to 12, 13's blend, the rest rule at `REST_SPEED_Q` 655, `JACOBI_ITERATIONS` 40, stage 14, stage 15, the spigot, the bridge's form.

### 6.2 Phases and pairs

- **S2 Four phases a substep, in this order**, the per-cell lists rebuilt before each (`LiqCellLists`, since the phase before may have moved particles between cells):
  - phase 0: horizontal pairs, cell (x, y) with (x + 1, y), x even;
  - phase 1: the same, x odd;
  - phase 2: vertical pairs, cell (x, y) with (x, y + 1), y even;
  - phase 3: the same, y odd.
  In a pair, **a** is the left cell of a horizontal pair and the upper cell of a vertical one, **b** the other. x runs to `width - 2`, y to `height - 2`. A pair is skipped when either cell is an obstacle (the mask of liquids 6.8) or when neither holds a live particle.
- The pairs of a phase share no cell, and a pair reads and writes only its own two cells' particles and reads fields no phase writes, so a phase's result does not depend on the order its pairs are taken in (exact S1). This is a law of the design and a gate (H6).

### 6.3 The pair's particles

- **S3 Lists, classes, keys, order.**
  - The pair's particles are the live particles (amount above 0) of its two cells.
  - A particle's **class** is its substance's `density_q >> 6` (`SETTLE_RHO_SHIFT`; mercury 221 184, water 16 384, steam 9, the table's floor 131 gives 2). The pair's classes are the distinct values among its particles, **densest first**, written `rho_0 > rho_1 > ...`. Two substances whose `density_q` agree above their low 6 bits are one class and are not sorted against each other. Gas and sediment are classed as liquids are.
  - A particle's **key** is the merge's: (substance, kind, solute_a, solute_b) (liquids 5).
  - **A cell's order** is ascending particle index over the particles in the cell now. "First" below always means first in this order. (The author's choice, the one point where a law departs from the spike's code: section 14, item 1.)
- **S4 Who takes part.** A particle is **out** when it is in flight, or when it is gas (`KIND_GAS`) in a pair that holds anything but gas. An out particle is no candidate of any kind and is neither giver nor receiver; it still counts in its cell's fill and class sums.
  - **Gas alone (the controller's call C11, the builder check's question 5).** In a pair whose every live particle is gas, the gas particles take part and the pair is run as a loud pair (S5): only a candidate that lowers compression strictly is taken. The reason: with stage 7's correction gone and gas out of the stage, nothing would relieve a cell over-full by gas alone, which a trap request of more than a cell makes (R79), or a bubble's cell once the liquid has left it. In such a pair there is no liquid for buoyancy to act through, so this is not the one-tick rise that took gas out of the stage. "No liquid" is read on the stage's own lists: no live particle of `KIND_LIQUID` or `KIND_SEDIMENT` in either cell (the author's reading: section 14, item 10). Never run (risk 18).
  - **In flight**, read once at the pair's start: the particle's cell is typed `AIR` by this substep's stage 3c, the cell below does not carry it (`LiqBuoyancy.carried_below`, with the fit test, on this substep's stage 3 fills and the particle's cell as it is after stage 14), and the cell below is not typed `FLUID`. This is stage 14's own test of free flight narrowed by its last clause: free flight is stage 14's (with every flying particle a candidate the stage moves the stream a row a phase, spike 1, 4.2), and a film particle over a pool cell with room is seated by the stage and not dropped into it at gravity (spike 1, 4.4).
- **S5 The quiet gate.** A pair is **loud** when any live particle of its two cells, the out ones included, has `|vel_x| >= QUIET_SPEED_Q` or `|vel_y| >= QUIET_SPEED_Q`, read once at the pair's start. `QUIET_SPEED_Q` = 16 384, a quarter of a cell a tick (velocities are `POS_ONE` a tick; spike 3's report words it "a substep", the code reads the velocity word). In a loud pair only a candidate that lowers the compression term strictly is taken, and exchanges and exchange shares are no candidates. The reason is the stream: where it lands, the stage otherwise spreads the film as fast as it arrives, no landing cell is ever `FLUID`, the bridge's velocity readback is 0 and nothing erodes (spike 2, 6.3: landing speed 0 against V0's 84 508). With the gate the stream piles into a `FLUID` cell and flows by pressure as under the laws in force: landing speed 85 248, eroded 40 590 q (spike 3, 5.2). A gate on the single particle's speed (655) was tried and stops the stage sorting anything that creeps (spike 3, 3.4).

### 6.4 The potential

- **S6 One potential, two terms, compared in this order.** For a cell of the pair, with `F` its fill (the exact sum of its live particles' amounts, `FRAC_ONE` a cell) and `s_k` the sum of class k's amounts in it:
  - **Compression**: `comp = e * e + e * w`, `e = max(0, F - FRAC_ONE)`, `w = SETTLE_PV_W * max(0, p)` with `SETTLE_PV_W` = 256 and `p` this substep's stage 8 pressure at the cell. `e * e` spreads an excess evenly; `e * w` is pressure-volume work, so an excess passes toward the cell at the lower pressure, which under an open surface is up, with no direction written into the law (spike 2, 6.1: in place of spike 1's depth weight, which said "up" and was wrong under a ceiling). Under a ceiling the same term should send it sideways, by reading only: no scene has a ceiling (risk 8).
  - **Gravity**: the cell's classes stacked densest first, class k from `b_k` (the sum of the denser classes' amounts) to `b_k + s_k`, and `hh` the cell's height over the pair's lower cell (`FRAC_ONE` for cell a of a vertical pair, else 0): `grav2 = sum over k of rho_k * s_k * (2 * hh + 2 * b_k + s_k)`, twice the gravity potential with g left out.
  - The pair's potential is `(comp_a + comp_b, grav2_a + grav2_b)`, compared lexicographically: compression first.
- **The potential is compared by its change, never formed whole.** A candidate is one or two **transfers** of one class's amount across the face. When class k's amount in a cell changes by `x` (negative: it leaves), the cell's `grav2` changes by exactly `x * (D + rho_k * x)`, where `D = rho_k * (2 * hh + 2 * b_k + 2 * s_k) + 2 * L_k` and `L_k` is the sum of `rho_j * s_j` over the lighter classes j > k (`grav2` is quadratic in `s_k` with second derivative `2 * rho_k`, and raising `s_k` lifts every lighter class). A transfer of `t` of class k from a to b (negative: b to a) changes the pair's `grav2` by `td(k, t) = dg_a(k, -t) + dg_b(k, t)`; a second transfer is valued on the class sums as the first left them. The compression term changes by `(e' - e) * (e' + e + w)` in each cell, `e'` the excess after the candidate. The change of each term is an exact integer; a candidate's value is the pair `(dcomp, dgrav)`.

### 6.5 Candidates and the choice

- **S7 The pass.** A pair makes up to `SETTLE_PASS_CAP` = 32 passes in a phase. Each pass values every candidate below on the pair as it stands and takes the one whose `(dcomp, dgrav)` is least, provided it is strictly under `(0, 0)`; ties go to the first candidate in the order given. A pass that finds none ends the pair. (No pair reached the cap in any line of spike 3's winner logs.) The candidates, in order:
  1. **moves a to b**: each taking-part particle of a, in a's order, crosses with its whole amount;
  2. **moves b to a**, likewise;
  3. **swaps**: a taking-part particle i of a for a taking-part particle j of b, of different classes, i in a's order and for each i, j in b's order (a swap inside one class is a transfer of the difference, which the share finds exactly);
  4. **exchanges** (S8), and after the tries of each particle and class its **exchange with change** (S17);
  5. **shares** (S10);
  6. **exchange shares** (S15).
  In a loud pair (S5) a move, a swap or a share is a candidate only when `dcomp < 0`. An exchange share is taken only when no candidate of the pass lowers compression (the best so far has `dcomp = 0`), and so is an exchange with change. In a vertical pair of more than one class a swap, an exchange or an exchange with change that leaves compression as it is waits for its pace (S18).
- **S8 The exchange, one for many.** Only in a pair of more than one class, never in a loud pair. For the direction a to b, then b to a: for each taking-part particle i of the source cell in its order, of class `k_i` and amount `a_i`, and for each other class `kc` in class order: walk the taking-part particles of class `kc` in the other cell in its order, summing amounts, to the first count m whose sum reaches `a_i`. The tries are: the first m - 1 of them, when the sum at m passes `a_i` and m > 1; the first m; and, when every one falls short, all of them. In a try particle i crosses one way and the group the other; its value is `dcomp` of the net transfer and `td(k_i, a_i)` followed by `td(kc, -sum)` (signs reversed for b to a). The reason: paint lays particles of a quarter of a cell and the spigot twenty-fourths, and a one-for-one swap of unequal particles puts one cell over a cell, which compression refuses (spike 1, 4.5).
- **S9 Applying a whole move.** A particle that crosses lands at its mirror across the shared face: in a horizontal pair `pos_x = 2 * face - 1 - pos_x`, `face = x_b * POS_ONE`; in a vertical pair `pos_y = 2 * face - 1 - pos_y`, `face = y_b * POS_ONE`. The other position word stays. A swap exchanges the two particles' positions, both words. Every particle a move, a swap or an exchange carries across has its velocity and its carry zeroed on the axis across the face (x in a horizontal pair, y in a vertical one): the seat takes the momentum, as a wall takes it in stage 14's clamp. Without it a particle crosses a face by advection and is mirrored back every substep for ever, the mirror keeping its distance to the face and FLIP 19 of 20 of its velocity (spike 1, 4.3). The mirror of a place in one cell of the pair is a place in the other, so a crossing never leaves the pair; the twin asserts it.

### 6.6 The share

- **S10 The share.** In every pair, horizontal and vertical. For each key held by taking-part particles in both cells, in the order of the key's first particle in a, and not marked paced in this pair in this phase:
  - **Givers and receivers.** `g_a`: a's largest taking-part particle of the key. `r_a`: a's smallest taking-part particle of the key under the ceiling, `amount < SHARE_CEIL_Q`, `SHARE_CEIL_Q` = `FRAC_ONE` (liquids 4, R75: a particle never holds more than a cell). Likewise `g_b`, `r_b`. Ties to the first. The ceiling was first the spawn amount, which left steps of an eighth wherever every receiver stood at it (spike 3, 3.2).
  - **Limits.** `t_hi = min(amount[g_a], FRAC_ONE - amount[r_b])`, 0 when b has no receiver; `t_lo = -min(amount[g_b], FRAC_ONE - amount[r_a])`, 0 when a has none. Both 0: no share.
  - **The optimum** `t*` of the key's class by S13, signed, a to b positive.
  - **The remainder rule.** With `m_a` the least amount among a's taking-part particles of the key, and `m_b` b's (in a loud pair both read `FRAC_ONE + 1`): when `t* > 0 and t* >= m_a`, or `t* < 0 and -t* >= m_b`, there is no share. A share is for the remainder under one particle; where the optimum reaches a particle that could cross whole, the whole move is the candidate and lowers the potential. Without the rule shares drain particles into their neighbours' particles, counts fall and sizes grow to 0.91 of a cell (spike 3, 4.2).
  - **Held to the particles**: `t = clamp(t*, t_lo, t_hi)`.
  - **S11 The dead band.** `|t| < SHARE_MIN_Q`: no share, whatever the pace, so every liquid has the same rest states. `SHARE_MIN_Q` = 1024 (C1).
  - **S12 The pace.** With `v = max(1, viscosity_q)` of the key's substance: when `v > SHARE_PACE_Q` the share is `max(1, |t| * SHARE_PACE_Q / v)` with the sign of `t`, floored, and when the share is taken the key is marked paced: it shares no more in this pair in this phase (else the pass loop takes the fraction again and again, to the whole optimum: spike 3's pace fault, 4.6). When `v <= SHARE_PACE_Q` the share is the whole of `t`. `SHARE_PACE_Q` = 157 286 (C2). The fractions with the registry's liquids: mercury 1, water 1/2, acid 3/8, oil 3/14.
  - The share is then valued as any candidate, `dcomp` of the transfer and `td(class, t)`, and taken only by S7's rule.
- **S13 The optimum.** With `A = F_a - FRAC_ONE`, `B = F_b - FRAC_ONE`, `w_a`, `w_b` the weights of S6, and `D_a`, `D_b` the slopes `D` of the class in the two cells as they stand:
  - compression first: when `A + B <= 0` every `t` in `[A, -B]` leaves no cell over a cell, and that is the interval; else the term is least at `t_c = (2 * (A - B) + w_a - w_b) / 4`, held in `[-B, A]`, and the interval is that one point;
  - gravity second: `t_g = (D_a - D_b) / (4 * rho_k)`, held in the interval; that is `t*`;
  - every division truncates toward 0 (by orientation, B5): less passes, and the remainder stays with the giver.
- **S14 Applying a share.** `d = |t|` passes from the giver to the receiver: `d` of the amount, and `E * d / A` of the giver's energy and of each of its two solute amounts, `A` the giver's amount before (floors; all of it when `d` is the whole amount). Position, velocity and carries are untouched: a share moves no particle. A giver left at 0 is dead, absent to every stage and compacted at the boundary (none died in any run of spike 3: a share of a whole particle ties with the whole move, which comes first).

### 6.7 The exchange share

- **S15 The exchange share.** Only in a pair of more than one class, never in a loud pair. For two keys `k1`, `k2` of different classes, each held by taking-part particles in both cells and neither marked paced (`k1` in the order of its first particle in a, and for each `k1`, `k2` in the order of its first particle in b): `t` of `k1` passes a to b and `t` of `k2` passes b to a. The fills stand, so the compression term does.
  - Givers: a's largest taking-part particle of `k1`, b's largest of `k2`. Receivers: b's smallest of `k1`, a's smallest of `k2`. Ties to the first.
  - `t_max` is the least of the two givers' amounts and the two receivers' room under `FRAC_ONE`. `t_max < max(2, SHARE_MIN_Q)`: none.
  - The change of `grav2` is `g * t + h * t * t` exactly. As built, `g` and `h` come from its exact values at `t` = 1 and `t` = 2: `h = (E(2) - 2 * E(1)) / 2`, `g = E(1) - h`. In closed form, with `S` the slopes as the pair stands: `g = (S_b(k1) - S_a(k1)) - (S_b(k2) - S_a(k2))` and `h = 2 * |rho(k1) - rho(k2)|`, positive whenever the classes differ (the author's derivation; a unit test holds the two forms equal).
  - `g >= 0`: none. Else `t = min(t_max, -g / (2 * h))`, truncated. `t < SHARE_MIN_Q`: none.
  - Paced by the more viscous of the two substances, by S12's law; both keys are then marked.
  - Applied as two shares of `t` (S14). A vertical exchange share sorts (heavier down, lighter up); a horizontal one levels an interface.
  - The reason: with irregular amounts no whole swap or exchange fits two exactly full cells, and without exchange shares up to 1 116 571 q of mercury stays out of place in a column (spike 3, 4.5).

### 6.8 The exchange with change (the controller's call C8, ruling R169)

- **S17 The exchange with change.** Inside S8's walk, never in a loud pair, every particle in it taking part. For particle i of the source cell (class `k_i`, amount `a_i`) and another class `kc` of the other cell, after S8's tries for the same i and `kc`: when the walk's sum passes `a_i` at its m-th particle `j_m` (the sum at m is above `a_i`; m may be 1), let `need` be `a_i` less the sum of the first m - 1. Then `0 < need < amount[j_m]`.
  - **The receiver** is the smallest particle of `j_m`'s key with `amount + need <= FRAC_ONE`, among the source cell's taking-part particles other than i and the m - 1 particles that cross; ties to the first, the source cell's particles before the m - 1 and each in its order. With no receiver there is no candidate.
  - **What it does.** Particle i crosses whole one way, the first m - 1 of the group cross whole the other way, and `j_m` passes `need` to the receiver, which is then in the source cell. Exactly `a_i` crosses each way, so both fills stand and `dcomp = 0`.
  - **Its value** is `td(k_i, a_i)` followed by `td(kc, -a_i)` (signs reversed for b to a).
  - **When it is taken**: only when no candidate of the pass lowers compression, and only when its `dgrav` is strictly under the best so far. It comes after the tries of the same i and `kc`, so a fitting swap or exchange of the same value wins the tie.
  - **Applied**: i mirrors across the face and the m - 1 mirror back, each seated as S9 says; `j_m` passes `need` by S14's law of a share (the amount, with its energy and solutes in proportion), and neither `j_m` nor the receiver moves.
  - **The reason.** A whole swap or exchange keeps both cells exactly full only when the amounts crossing each way are equal, and compression is compared first. A grain of 16 573 q over cells of eighths would leave one cell 114 499 q over; it has no particle of its own key below to share with. A blob levelled by exchange shares is left in particles of 49 152, 38 912 and 389 916 q that no group of eighths equals. Under the pace every particle waits near the top long enough to be shared out. With the change the grain takes 41 exchanges with change for 41 rows, the cell of mercury arrives whole, the family sorts strictly in 58 of 58 (C3), and the exchange shares taken over the family fall from 73 800 to 19 210 (spike 4, 4).
  - **One limit, by reading and never met in a run**: with m = 1 and no particle of `j_m`'s key in the source cell there is no receiver, and that particle does not pass (risk 16).

### 6.9 The sink pace (the owner's choice; its three inner choices are the controller's call C9, ruling R171)

- **S18 The pace of one class's passage through another.**
  - **Where it acts.** In a vertical pair holding more than one class. A **paced candidate** is a swap, a try of an exchange or an exchange with change whose `dcomp = 0` and `dgrav < 0`. Horizontal pairs, moves, shares within a class and anything that lowers compression are not paced. The exchange share is capped (below).
  - **The rate** `g` of a candidate's two classes, h the denser and l the lighter, in `POS_ONE` quanta a substep (65 536 a cell):
    - `g = SINK_Q * (rho_h - rho_l) / rho_h`, floored, `rho` the class densities of S3;
    - the **medium** is the one of the two classes with the larger amount in the pair's two cells as they stand, and on a tie the more viscous (C9); `v` is the largest `viscosity_q` among the substances of the medium's live particles in the pair, read at the pair's start (on a tie, the larger of the two classes' such figures);
    - when `v > SHARE_PACE_Q`: `g = g * SHARE_PACE_Q / v`, floored (S12's fraction);
    - `g = max(1, g)`.
  - **The constant** (C9): `SINK_Q` = 10 922 = floor(2 * 65 536 / 12), two cells a tick at full density contrast through a liquid no thicker than `SHARE_PACE_Q`. It is aimed, with S12's fraction, at stage 13b's terminal figure for mercury in water, 20 * 3 033 = 60 660 quanta a tick: `g` = 10 922 * 204 800 / 221 184 = 10 112, then 10 112 * 157 286 / 314 572 = 5 056 a substep, 60 672 a tick.
  - **The credit** is the particle's word 14, `W_SINK_CREDIT` (`W_RESERVED_0` until now), in `POS_ONE` quanta, from `-POS_ONE` to `POS_ONE`.
    - **The holder** of a paced candidate is the upper cell's particle in it (C9): the swap's particle of a; the exchange's single particle when it goes a to b; the first particle of the group's walk when the single goes b to a (for an exchange with change with m = 1 that is `j_m` itself).
    - The first time in a pair in a phase that a paced candidate of a holder is valued, the holder's credit **as accrued** is its stored credit plus that candidate's `g`, and that `g` is the holder's gain for the phase. Later valuations in the same pair and phase, of any of its candidates, read the accrued figure.
    - A paced candidate is a candidate only when its holder's accrued credit is at least `POS_ONE`. Else it **waits**.
    - When a paced candidate is taken, its holder's accrued credit pays `POS_ONE`, and the holder's gain as well when the pair's upper row is even: after a passage in phase 2 the particle is an upper particle again in phase 3 of the same substep and would gain twice in it.
    - At the pair's end each holder's accrued credit is stored, held to `-POS_ONE` and `POS_ONE`; and every live particle that was in the upper cell at the pair's start and was no holder has its credit set to 0.
    - Every cell above the grid's last row is an upper cell in exactly one vertical phase a substep, so a waiting holder gains `g` a substep and passes a row every `POS_ONE / g` substeps, from the substep it starts.
    - Under the pace every upper particle is valued on its own: two equal particles hold different credits, so the shortcut of 9.1 does not hold for a paced candidate, and without this a blob passes one particle at a time.
  - **The exchange share's cap.** In such a pair an exchange share's amount, after S12's pace, is `t = max(1, min(t, FRAC_ONE * g / POS_ONE))`, `g` of its two classes: the amount a full cell passes in a substep at the pace. Both keys are then marked paced for the pair and phase.
  - **Awake.** A waiting holder's credit grows by at least 1 and is stored; the credit being a motion word (6.1), the store sets the changed flag, so a pool with a passage pending is awake until it has passed. (As built the word was no motion word and a waiting pair set the flag itself, while the reset to 0 set none; the author's choice: section 14, item 8.)
  - **The rates it gives** for the registry's pairs, measured over 41 rows of rested liquid (spike 4, 5), with the laws in force beside them:

| | `g` a substep | substeps a row | cells a tick, AX | cells a tick, laws in force |
| --- | --- | --- | --- | --- |
| mercury in water | 5 056 | 13.0 | 0.92 | 0.80 |
| mercury in acid | 3 670 | 17.9 | 0.67 | 0.76 |
| mercury in oil | 2 201 | 29.8 | 0.40 | 0.80 |
| sand in water | 3 276 | 20.0 | 0.60 | 0.49 to 0.53 |
| water rising in mercury | 10 112 | 6.5 | 1.84 | 0.74 |
| oil rising in water | 1 092 | 60.0 | 0.195 | 0.08 |

  The laws in force have no viscosity in their rate, and their oil hardly rises.

- **The credit, wherever a particle is touched.**
  - **Made**: a particle spawned at the boundary or by the spigot starts with a credit of 0.
  - **Split**: the half is a copy of its particle's words, the credit among them, as it copies the carries (the author's choice: section 14, item 9). Both halves are the same matter at the same place in its passage.
  - **Merged or mended**: the credit of the particle that remains is the amount-weighted mean of the two, by orientation, as its velocity is (the author's choice, item 9). The mend joins a sliver that shares left behind to a particle in mid-passage, and a mean leaves that particle's progress as it was, where "the lower index keeps its own" would hand it the sliver's.
  - **Shared**: a share, an exchange share and the remainder of an exchange with change leave the credits of giver and receiver as they are.
  - **Moved**: the credit goes with its particle through advection and through every crossing; only a holder's credit changes, by S18, and a non-holder's by its reset.
  - **Left over**: a particle no vertical pair of more than one class has as an upper particle (in the floor row, or in a pool of one class) keeps the credit it has, under `g` in magnitude after a passage. It feeds nothing until the particle is a holder again.
  - **Saved and hashed**: in the particle buffer, which the save and the hash already take whole (section 9.3).
  - **Across the bridge**: never. No readback field carries it, no edit touches it, the cell world does not know it (section 9.2).
  - **Compacted**: with its particle. A dead particle's word is dropped with it.

### 6.10 What the laws give, by derivation

Each line is a hand derivation the unit tests pin (section 10.4), with `rho` the class density.

- **S16 The stage and the fit test agree.** A particle of amount `m` in the upper cell a, over cell b: the move down has `dcomp = 0` exactly when `F_b + m <= FRAC_ONE`, and then, for one class, `dgrav = 2 * rho * m * (F_b + m - FRAC_ONE - F_a)`, negative since `F_a >= m`; with more classes the lighter liquid it lifts in b only bounds `dgrav` by the same expression with the amount at or under its class in a, still negative. So a particle moves down exactly when it fits, and a particle that does not fit is carried (6.1). Spikes 1 and 2 floored fills by 2^8 and one particle fell and was lifted every substep (spike 2, 5.3); on exact fills that scene rests.
- **Level, one liquid.** In a horizontal pair of one class with neither cell over, `t* = (F_a - F_b) / 2`, and a whole particle of amount `m` crosses from the fuller cell when `m < |F_a - F_b|`. So where both cells hold the liquid, at rest they differ by at most `2 * SHARE_MIN_Q - 1` = 2047 q, and a row of n such columns is level to `(n - 1) * 2047` q: 65 504 q, a sixteenth of a cell, over the playtest pool's 33 columns (met: 51 672 and 33 028 q). A cell that holds no particle of the key can only receive whole particles, and a lone particle beside an empty cell at its level gains nothing by crossing (the change is 0, not a descent): the last of a pool that fills its rows exactly rests as lone particles on a full row, flat to one particle and no finer. That is the drop on a ledge of C6 in its other place.
- **A film tops its cell up to the quantum.** A film particle of 80 000 q of mercury over a cell at 968 726 q: `A + B <= 0`, the interval's top is 79 850, `t_g` = 79 925, so `t*` = 79 850, under `m_a` = 80 000: the share passes 79 850 q (the lower cell's smallest particle having the room), the lower cell holds `FRAC_ONE` exactly and 150 q stay above as a film. For water the first share is 39 925 q (half), and the phases after bring the rest.
- **Worked change.** Water, a horizontal pair at 600 000 and 400 000 q: `D_a` = 16 384 * 1 200 000 = 19 660 800 000, `D_b` = 13 107 200 000, `t*` = 6 553 600 000 / 65 536 = 100 000, and `td` = -100 000 * 18 022 400 000 + 100 000 * 14 745 600 000 = -327 680 000 000 000. Paced, the share is 50 000.
- **The first swap of a sinking tracer** (spike 4, 3; the probe's line is equal). Pair a = (3, 4) over b = (3, 5) of the test's pool: a holds mercury 131 072 q and water 917 504 q, b water 1 048 576 q; `rho` 221 184 and 16 384; `t` = 131 072. Both fills stand, so `dcomp = 0`. Mercury a to b: in a, `D` = 221 184 * (2 * 1 048 576 + 2 * 131 072) + 2 * (16 384 * 917 504) = 551 903 297 536 and the change is -131 072 * (551 903 297 536 - 28 991 029 248) = -68 539 156 829 044 736; in b, `D` = 2 * (16 384 * 1 048 576) = 34 359 738 368 and the change is 131 072 * (34 359 738 368 + 28 991 029 248) = 8 303 511 812 964 352. Water b to a on the sums so left: in a, 131 072 * (64 424 509 440 + 2 147 483 648) = 8 725 724 278 030 336; in b, -131 072 * (38 654 705 664 - 2 147 483 648) = -4 785 074 604 081 152. `dgrav` = -56 294 995 342 131 200, which is `-2 * t * (rho_mercury - rho_water) * FRAC_ONE`. The moves are refused first (each puts a cell over a cell), and the one-for-one exchange ties with the swap, which is first.
- **The grain's exchange with change**: `dgrav` = -2 * 16 573 * (40 960 - 16 384) * 1 048 576 = -854 165 915 959 296, sand's class being 40 960.
- **The pace's count.** Mercury in water: `g` = 5 056, so the first passage is at substep 13 (13 * 5 056 = 65 728) and passage k at `ceil(k * 65 536 / 5 056)`: substeps 13, 26, 39, 52, 65 and 78 for the six rows of the test's pool, and 532 for 41 rows. Spike 4 met 13, 78 and 532.
- **Descent ends.** Every candidate taken lowers the pair's potential strictly, and the potential is a function of the state: where no cell is over a cell the compression term is 0 and each candidate lowers the pool's gravity potential, an integer bounded below, so the stage alone cannot cycle. Whether advection and the pressure hand it work for ever is what the gates measure (H3, K1).

### 6.11 Particle sizes at the tick boundary (C4)

Shares make sizes drift, and no spike built a rule. The rule below is the author's law under the controller's call C4; nothing of it was run.

- **The mend.** A **sliver** is a live particle under `SIZE_MIN_Q` = 16 384, a 64th of a cell. In the boundary's merge and split walk (liquids 5: cells in index order, a cell's list in ascending index order), before the merge that is there today and whatever the cell's count: while the cell holds a sliver that has a partner, the lowest-index such sliver joins its lowest-index partner, into the lower index of the two, by the merge's law of joining (amounts, energies and solute amounts summed; position and velocity the amount-weighted means by orientation; the higher index dead). A partner is another live particle of the sliver's key in the same cell whose amount with the sliver's is at most `SIZE_MAX_Q`.
- **The division.** `SIZE_MAX_Q` = 262 144, a quarter of a cell. In the walk's split pass a particle of the cell's list, each considered once in list order, splits in two by the split's law (halves, the odd quantum with the original; the half offset by `SPLIT_OFFSET_Q` on the hashed axis, forward or backward so that it stays in its cell, R91; only while the pool has a free slot, R108) when its amount is above `SIZE_MAX_Q`, whatever the cell's count, or when it is above `SPAWN_AMOUNT_Q` in a cell under `SPLIT_BELOW` (the clause in force). A cell splits at most `SPLIT_BELOW - 1` = 3 particles a boundary by the two clauses together, so the pool's reserve of liquids 6.7 (R123) and the GPU's cover stand as they are; what is left divides at a later boundary.
- **The merge in force is unchanged**: above `MERGE_ABOVE` particles, pairs within the spawn amount (R75, R78). A cell may now mend, merge and split at one boundary; a mended particle is at most `SIZE_MAX_Q`, so the size clause leaves it, though the clause in force may halve it in a cell under `SPLIT_BELOW`; a half is at least 65 536 q and is no sliver.
- **The bounds.** After a boundary's walk: a particle that stood above `SIZE_MAX_Q` holds half of what it held (pool room and the cap of three permitting), so from any amount a section 4 allows it is at most a quarter of a cell after two boundaries without a share into it; and a cell holds at most one sliver of a key, and that one only where it is alone of its key or every other particle of the key in the cell is within the sliver's amount of `SIZE_MAX_Q`. There is no bound from below: section 4 gives an amount the range 1 to `FRAC_ONE` and chemistry may shrink any particle to any amount; the mend bounds the count, not the size.
- **Why these figures.** A quarter of a cell is the size paint lays (the laid scenes' particles stand as they are); under AX 35 of 66 scenes end with a particle over a quarter and 3 with one over a half (the largest 661 750 q), so the division acts where the drift is and at most twice on what was measured; a whole move then shifts at most a quarter of a cell of fill (R78's concern); and at a quarter of a cell the guard of N5 stays open to a fill of 17.7 cells of mercury. A 64th of a cell is the sorting tolerance of C3 and the measure spike 3 counted slivers by; two slivers joined are under a 32nd, far under `SIZE_MAX_Q`, and no half is one, so the mend and the division cannot feed each other.
- **The rule moves nothing between cells** (the author's choice against the letter of C4, "or a neighbour": section 14, item 4). A merge into a neighbouring cell at the boundary would break the mirror law of liquids 7.4 at the hash point, as the split's half across a border did before R91; and a merge into the full cell below re-creates the sliver it mended every tick: the cell is then over by the sliver, the stage relieves it by passing its smallest particle up, and the share of S10 tops the cell up again and leaves the same remainder above, with the pool awake at every boundary. A sliver alone of its key in its cell stays: a film of 150 q over a full row is the pool's fractional top layer, not a fault.
- **The sink credit** is merged as a mean and split as a copy (6.9).
- **A mend or a division wakes the solver** as a merge or a split does today (R29). Neither changes a cell's fill or class sums, so neither changes the potential; they change which whole moves and which limits exist.
- **What must be measured** (the plan's measuring task, section 10.2): with the rule on and off over the 66 scenes and the pours, the live count, the particles under `SIZE_MIN_Q` and above `SIZE_MAX_Q` at the end, every gate of section 10.3, and the ticks from the first sleep to the last wake by the walk. If a scene loses a gate with the rule on, the rule goes back to the controller with the trace.

## 7. Numbers

### 7.1 Constants

All in `LiquidConstants`, each with its derivation in its comment and held by equality in `test_liquid_constants.gd`. The names are working names; the builder may rename them.

| constant | value | what it is | whose |
| --- | --- | --- | --- |
| `SETTLE_PASS_CAP` | 32 | candidates a pair takes in a phase | as built (spike 1) |
| `SETTLE_RHO_SHIFT` | 6 | a class is `density_q >> 6` | as built (spike 1) |
| `SETTLE_PV_W` | 256 | the pressure's weight in the compression term | as built (spike 2's ratio on exact fills) |
| `QUIET_SPEED_Q` | 16 384 | a quarter of a cell a tick: the quiet gate | as built (spike 3) |
| `SHARE_CEIL_Q` | `FRAC_ONE` | a share's receiver ceiling | as built (spike 3), R75 |
| `SHARE_MIN_Q` | 1024 | the dead band | controller's call C1 |
| `SHARE_PACE_Q` | 157 286 | the pace constant K, mercury's `viscosity_q` | controller's call C2 |
| `SINK_Q` | 10 922 | the sink pace at full density contrast, `POS_ONE` quanta a substep | controller's call C9 (R171) |
| `W_SINK_CREDIT` | word 14 | the particle's sink credit, `W_RESERVED_0` until now | the owner's choice of the pace; the credit form as built (spike 4) |
| `SIZE_MAX_Q` | 262 144 | a quarter of a cell: the division | author's figure under C4 |
| `SIZE_MIN_Q` | 16 384 | a 64th of a cell: a sliver | author's figure under C4 |
| `DENSITY_STIFFNESS_Q` | removed | | with stage 7's correction |

### 7.2 Scales

- Fills, class sums, amounts and shares: `FRAC_ONE` = 2^20 a cell, exact. A particle's amount is at most 2^20 (R75).
- Class density `rho`: `density_q >> 6`. The table check admits `density_q` from 131 to 67 108 863 (liquids 4, R135 and R148), so `rho` is 2 to 1 048 575, under 2^20.
- Pressure: the stage 8 word, clamped at 0 from below; `w` is at most 2^39.
- Heights: `hh` is 0 or 2^20.
- One stored word changes its meaning and none is added: the particle's word 14, `W_RESERVED_0` until now, is the sink credit of S18, in `POS_ONE` quanta, from `-POS_ONE` to `POS_ONE`. Word 15 stays reserved and zero. The share's pace (S12) keeps no credit; its paced mark lives for one pair in one phase.

### 7.3 Bounds

The GPU forms every intermediate as one 32-by-32 product in two words or a 64-by-32 division (liquids B1). The stage's values are kept under 2^62 in magnitude, so a sum of two fits a signed two-word value; the twin asserts each bound where the value is formed, since its 64 bits would hide what the GPU's two words cannot hold.

- **N1 Fills are words.** A cell's fill, summed by the stage over its list, fits a positive signed word. This is the premise stage 3's `fill_all` already has (liquids 4, R147: the twin stops on the store's assert); the stage asserts its own sums the same way.
- **N2 Compression, formed by its change.** `(e' - e) * (e' + e + w)` per cell: `|e' - e|` is at most the net amount a candidate carries across, at most 2^20 (a move, a share or a swap carries at most a particle; an exchange's net is under a particle); `e' + e + w` is under 2^32 + 2^39, under 2^40; the product is under 2^60 and the pair's two under 2^61. This holds for every fill a word holds and every pressure a word holds: the stage needs no pressure bound. (Formed whole, the term's four products stay under 2^62 together only while each is under 2^60: at a fill of 32 cells, a pressure under 2^27. Spike 3 formed it whole, the largest met being 146 706 050 635 169, 2^47.1.)
- **N3 The optimum's compression point.** `2 * (A - B) + w_a - w_b` is under 2^40 in magnitude; divided by 4 by orientation and held between two words.
- **N4 Slopes.** `D` is at most `2 * rho_k * (hh + F)`, the cell's fill `F` in place of `b_k + s_k` plus the lighter classes (each no denser than class k): under 2^53 for a word fill, formed as a product of a word by `rho` and a sum of such; `L_k` likewise. `(D_a - D_b) / (4 * rho_k)` is under `(hh + F) / 2` in magnitude, a word.
- **N5 The gravity guard** (the author's law: section 14, item 2). A gravity change is `x * (D + rho_k * x)`. It has the sign of `x` and its magnitude is at most `|x| * 2 * rho_k * (hh + F*)`, `F*` the larger of the cell's fill before and after the transfer. At the start of each pass let `x_hi` be the largest live amount in the pair, `rho_hi` the pair's densest class, `f_hi` the larger of the two fills, `P = rho_hi * x_hi` (one product, under 2^40) and `m = FRAC_ONE + f_hi + x_hi`. **The pass forms gravity only when `((P >> 20) + 1) * m < 2^40`** (one more product). Then, a transfer being at most `2 * x_hi` (an exchange's group) and `F*` at most `f_hi + x_hi`: every gravity change is under `4 * P * m`, under 2^62; a transfer's two cells change with opposite signs, so `td` is under 2^62; a candidate of two transfers is under 2^63. **When the guard is closed** the pass runs as a loud pair whose gravity changes read 0: only a candidate that lowers compression strictly is taken, least `dcomp` first, ties to the first; the share's `t_g` reads 0; there are no exchanges and no exchange shares. Relief is never guarded; sorting and levelling in that pair wait until the crowding has gone. Where it closes: a whole cell's particle of mercury from a fill of 2.74 cells; a quarter-cell particle of mercury (the size rule's bound) from 17.7 cells; a spawn-size one past the 32 cells of `PORTION_MAX_Q`; water with a whole-cell particle from 62 cells; the largest particle AX met, 661 750 q, were it mercury, from 5.88 cells.
- **N6 The share's words.** `|t| * SHARE_PACE_Q` is under 2^39, divided by a positive word. `E * d / A`: a word by at most 2^20, over at most 2^20; the same for each solute amount. A receiver's sums are stored through `set_particle` (B1) and the amount's range is asserted there (R75). The remainder an exchange with change passes is a share and has a share's bounds; its two transfers are of at most a particle each, inside N5.
- **N7 The exchange share.** `E(1)` and `E(2)` are gravity changes at `x` = 1 and 2, under 2^55; `2 * h` is under 2^22; the quotient is compared with `t_max` as `|g| >= 2 * h * t_max` before it is formed, so it is a word.
- **N8 The table.** `rho >= 2` for every carried substance (the check's edge 131), so no division by a class density needs a shield; `max(1, viscosity_q)` shields the pace.
- **N9 The sink pace.** `SINK_Q * (rho_h - rho_l)` is under 2^14 by 2^20, under 2^34, divided by a class density, and the quotient is at most `SINK_Q`. `g * SHARE_PACE_Q` is under 2^32, divided by a positive word. `FRAC_ONE * g` is under 2^34. A credit as accrued is under `2 * POS_ONE` in magnitude and is stored held to `POS_ONE`; the twin asserts the stored range. The merged credit's two products, a credit by an amount, are under 2^36 each and their sum under 2^37, divided by a word by orientation. Spike 4's own count for the pace as built: products under 2^35 and one-word divisions; the merge's mean is this design's.

**Where spike 3 only counted.** The spike checked each gravity change and each whole compression term against 2^62 with a counter and met none in any run: the largest gravity change in the winner's logs is 552 683 703 471 505 408 (2^58.9, family), 143 450 395 857 911 808 in the mercury pour. Spike 4 counted the same way over its four arms and met none. Neither proved a bound or built a guard; spike 3's own estimate is that a whole-cell particle of mercury at a fill of about 4 cells reaches 2^62 (spike 3, 8). N2 and N5 are this design's and were never run: the plan's measuring task counts the passes N5 closes over the acceptance sets, and the gate is 0 (H2), so that the laws measured are the laws built; a unit scene built to close it (whole-cell mercury particles crowded past 2.74 cells) holds what a closed pass does.

### 7.4 The three bounds the liquids design left to this redesign

- **The bound on a cell's fill: stated.** No law caps what stage 14 carries into a cell, and none is added: a cap on arrival would have to refuse or redirect matter in flight. The bound is on what a pool keeps. The law is S6's compression term, compared before gravity: a cell over a cell beside an open cell that can take its smallest taking-part particle without ending as far over gives it, and a remainder under a particle passes as a share. So at a fixed point of the stage a cell is over a cell only by less than its smallest taking-part particle, or by less than the dead band, or inside a region closed by obstacles that holds more than its room (matter is never deleted, R3; there the excess is spread evenly by `e * e` and toward the lower pressure by `e * w`). Measured under W and again under AX: no cell over a cell and a particle in 58 of 58 family scenes and 8 of 8 outside; in the pours the fullest cell at any tick's end, pouring or settling, is 1.089 cells (mercury) and 1.001 (water), and 1.000 at rest, where the laws in force reach 5.47 and 5.54. The arithmetic no longer leans on the bound: within N1's premise N2 holds for every fill and N5 guards the rest. `CellWorld.PORTION_MAX_Q` stays what it is, the amount to which the cell world's arithmetic on a portion is exact, and the build's lines about cells above it stand. One case the first draft left out, which the builder check found: a cell over-full by gas alone, where gas being out of the stage nothing relieved it. By C11 a pair that holds only gas takes compression candidates (S4), so a pocket of trapped gas over a cell spreads to its neighbours as liquid does. Never run: the trap scene of section 10.2 is its gate.
- **B4's pressure bound: kept open, with the reason.** B4's condition is on stage 9's face change and stage 11's Laplacian: the lightest carried gas against the densest liquid, the pool's depth and the cells' fill together. This design removes one source of it, the only term by which over-fill entered the pressure (stage 7's correction: 146 383 a tick through the pit's one face in the playtest), and the stage itself needs no pressure bound (N2). But no spike ran a gas pocket in a deep dense pool, a whole cell of gas still rises by the projection alone (liquids 6.6), and the solve's cold-start transient is as it was. Nothing here was measured that could state the bound, so the twin's assert and R152's record stand. The probe that would settle it is risk 9.
- **Viscosity past 3 `FRAC_ONE`: kept open, out of scope (C7).** The pace of S12 is defined for any `viscosity_q` a word holds and needs no edge. What is open is stage 11's explicit scheme, which this design does not touch; the table check's edge stands.

## 8. The controller's calls

Each is the controller's, made on the spikes' figures while the owner was asked only the questions of section 5. The owner can correct any of them; the document changes where the call is cited.

- **C1 The dead band is 1024 q, not spike 3's 256.** Reason: sleep otherwise waits for the diffusion tail. It is now measured on every set (spike 4). What it buys: the pours sleep 20 and 30 ticks after the stop against 38 and 112, and on the same laws but the band the family's median wait falls from 32 ticks to 23 (spike 4's arm B against W). What it costs is flatness: the surface ends within a 64th of a cell in 40 of 66 scenes under AX, against 59 at 256 q under W, and the pours are left 51 672 and 33 028 q off level, a twentieth of a cell, against 14 163 and 15 200. The layer draws a cell whole from a sixteenth (R168), and the spread is under a sixteenth in 64 of 66, so it does not show. AX's other figures at 1024 q: the family at rest in 58 of 58, 53 within 50 ticks, median wait 25; the surface flat within a particle in 57.
- **C2 The pace constant K is mercury's `viscosity_q`, 157 286**, so the fastest liquid of the registry shares its whole optimum and every thicker one a fraction in the ratio of the viscosities. It is a named constant with that reason in its comment, a number of the solver's and not read from the table (the author adds: a test holds it equal to the registry's mercury, so that a retuned mercury is seen). The heap under it at 1024 q is flat and asleep at ticks 2 and 5 (mercury), 4 and 13 (water), 5 and 17 (acid), 10 and 32 (oil) (spike 4; at 256 q the sleeps were 7, 17, 24 and 44). The sink pace reads the same constant (S18).
- **C3 Sorting is strict on the family, and within a 64th of a cell on the eight outside scenes (ruling R170).** Under AX no column of any of the 58 family scenes holds any unsorted amount, and the worst column of the eight outside holds 5 108 q (`lay:4:m`, which is awake). The first draft's call, "to within a 64th of a cell in place of strict", and the contingency that would have widened it to a sixteenth are dropped: spike 3's loss of strict sorting was the effect of the missing candidate of C8 and not of shares (spike 4, 6 item 3). The measure for the outside scenes and the two-liquid pours is the unsorted amount of a column (section 10.2), 16 384 q the tolerance.
- **C4 A size rule at the tick boundary**, alongside the merge and split of liquids 5: it mends slivers into a particle of their key and divides the large ones. The law, its figures and their reasons are section 6.11; the author narrowed "in the cell or a neighbour" to the cell (section 14, item 4).
- **C5 R24 (the majority weight of stage 3b) is decided by measurement in the plan, by a rule written here.** R24 weighs a cell as its majority, so two cells one particle apart can weigh 13.5 to 1 and the face between them is driven every substep (spike 1, 4.7, in `a3:5`). Under AX with R24 on, `a3:5` rests late, 113 ticks after the stop, and `lay:4:m` stays awake; both hold two liquids in the cells of one row. With R24 off, on the laws before shares, strict sorting rose and timely rests fell (spike 1: 54 sorted against 42, 39 at rest within 50 ticks against 56; spike 2 the same trade); it was never run off under shares. R24 was the partner of stage 13b's push on liquids ("a particle counted as its medium gets no push and a pushed particle counts as itself"), and that push is gone; on principle every particle should weigh as itself, as the stage's own potential weighs it. The eruption counts in the rule (the project's answer to the builder check's question 1): by `tests/perf/liquids/REPORT.md` it needs both R23's ranking with gas in it and R24's medium density for what `carried_below` holds. **The rule**: the measuring task runs the acceptance sets both ways. R24 goes (stage 3b weighs every particle at its own density) when with it off every hard gate holds, the eruption's H7 among them, and the counts of K1 are no lower than with it on. Otherwise it stays, and whatever it leaves unmet is a lost gate. If neither setting cures the eruption, that gate is lost and goes to the controller and the owner; no law on R23's ranking is invented in a task. Both tables are kept.
- **C6 Splash drops left on flat ledges are accepted**: 20 of 58 scenes, 0.04 to 0.28 of a cell. A lone particle on a flat ledge has no particle of its key to share with and no lower cell in its row; that is what a splash leaves, and no rule is made for it. Flagged for the owner's playtest: a drop of a sixteenth of a cell or more draws as a whole cell.
- **C7 Scope.** Out of scope, each named: performance (its own plan after this one; the G6 gates are not re-argued here); motion feel beyond what the measures show; the "fifth substance" and "portion overflows" console lines; viscosity past 3 `FRAC_ONE`.
- **C8 The exchange with change is in the design (ruling R169).** Reason: spike 4's first phase showed that without it neither rate moves an irregular amount through full cells. A 16 573 q grain never left the top row, three quarters of a cell of mercury hung mid-pool asleep, and strict sorting reached 23 of 58 fast and 12 under the pace alone. With it: 58 of 58 under both arms. The spike built it outside its brief's two options; the law is S17.
- **C9 The sink pace's three inner choices (ruling R171).** The pace itself is the owner's choice (section 5, item 10). Inside it:
  - **The medium is the pair's majority class of the two, a tie going to the more viscous.** Reason: what a particle passes through is what there is most of around it; this is stage 13b's own reading of a medium (R23's majority), taken over the pair's two cells. A tie goes to the slower liquid, so a tie never speeds a passage.
  - **The holder is the upper particle.** Reason: every cell is an upper cell in exactly one vertical phase a substep, so a holder gains once a substep whichever way the passage goes, and for a sinking particle the credit travels with it.
  - **`SINK_Q` = 10 922**, aimed with S12's fraction at stage 13b's terminal figure for mercury in water (60 660 quanta a tick; it gives 60 672). Reason: spike 4's brief made today's rate the reference, so what the owner watched in the playtest keeps its speed and the other pairs follow from their data.
  The reasons for the first two are worded by the author from the spike's construction; the choices are the controller's.
- **C10 How the measuring runs (the builder check's question 4).** On the tree's own code, not a copy. The plan builds the stage and its law tests standalone, not wired into the substep. One task then wires it in, measures on the wired tree, re-derives the pins and commits once with the measured figures, so every commit is green. What that task varies (R24 above all, and the size rule on and off; the two dead bands are measured, by spike 4, and need no knob) is varied in the uncommitted working tree by a temporary switch at the one line each law has, set by the settling probe. Before the commit the switch is removed and the chosen law stands alone; the acceptance sets are then run once more on the tree exactly as it is committed, and the tables recorded and the pins taken are that last run's. The review of the commit reads it for a leftover switch.
- **C11 A cell over-full by gas alone (the builder check's question 5).** Gas takes part in the stage's compression candidates only in a pair whose two cells hold no liquid (S4). The fill bound of section 7.4 names the case, and the acceptance sets gain a scene with a trap request of more than a cell.

## 9. The GPU, the bridge, the hash, the save

### 9.1 What the GPU formulation needs

From spikes 1 to 4 (sections 9, 8, 10 and 5) and the laws above. The formulation is the builder's; the twin is the reference.

- **Dispatches.** Per substep, after `liq_advect` and before `liq_surface`: four times, the cell lists (`liq_cell_lists`' four parts and `liq_cell_sort`, as the substep's start runs them) and one pair dispatch, one thread a pair, serial inside. `LiquidDispatchPlan` lists them; the within-tick skip covers them as every stage. A phase that only shared moved no particle, so its lists stand; eliding that rebuild is exact and is the builder's.
- **Reads**: the pair's two cells' particles; the obstacle mask; `type`, `fill_all`, `dominant` of stage 3; `p` of stage 8; the substance table's density and viscosity. **Writes**: the position, velocity, carry, amount, energy, solute amount and sink credit words of the pair's own particles, and the changed flag by atomic OR. Nothing shared between pairs: that is why the reversed walk hashes the same.
- **Order without storage.** S3's order, ascending index over the particles in the cell now, is a merge of the pair's two sorted lists filtered by each particle's present cell, which a thread reads from the position words it writes. No arrival log is kept.
- **Working state of a thread**: the class sums of two cells, the paced keys (at most two a pass, so 64), the best candidate so far. The class list and the sums may be held in fixed arrays or re-formed by scans; if the builder's storage needs a cap that changes a result when met (classes in a pair, particles read in a cell), the cap is a law: it goes into the twin first, the measuring task counts the pairs that meet it, and it comes back as a ruling.
- **Arithmetic**: N2 to N7 in two words through `liquid_math.glslinc` (the signed two-word add and compare, the product of two words, the 64-by-32 division by orientation). `imulExtended` and `udiv64_32` are the precedents; the exactness probe gains the stage's edge cases.
- **Equivalent forms the builder may take**: skipping a candidate whose class, amount and gates equal an earlier one's (it has the same value and loses the tie; the spike does this); forming `g` and `h` of S15 in closed form. The skip is not exact for a paced candidate (S18): each upper particle is valued on its own.
- **The exchange with change** (S17): the reads and writes of an exchange and of a share, nothing more.
- **The sink pace** (S18): one particle word that exists, read and written by the pair's own thread for its own two cells' particles, so order-free (the reversed walk is equal under spike 4's A and AX). No clock and no input beyond the state. The thread holds, for each holder it has valued, the credit as accrued and its gain: working state bounded by the upper cell's particles, laid out as the builder chooses, under the rule above for any cap. Arithmetic: N9, one-word divisions.
- **Parity**: `tests/integration/liquids/test_liquid_parity_stages.gd` gains the stage (every buffer compared after it, on scenes that take each candidate kind), and the tick parity is rerun on Metal and under Vulkan (liquids 10, risk 7).
- **The other stages**: `liq_divergence` loses the correction; `liq_g2p` part 1 (stage 13b) takes gas alone; the support predicate shared by `liq_p2g` part 1, `liq_g2p` and `liq_advect` takes the fit test; `liq_merge_split` takes the mend, the division's clause and the credit's mean and copy; `liq_spawn` and `liq_spigot` write a credit of 0; a store of word 14 that differs sets the flag as any motion word's does.

### 9.2 The bridge

Nothing in its form changes.

- The readback's buffers, the merge, the escaped and spigot sums and the velocity field are as today. Erosion reads the same field and passes (scenario 5).
- The mirror law of liquids 7.4 stands: the size rule moves nothing between cells, and the stage runs inside the substeps.
- The pool's reserve for the boundary's splits stands at `SPLIT_BELOW - 1` a cell (6.11).
- R29's wake covers the mend and the division. The boundary's walk is due at the first boundary after a substep ran; a rest path that makes no apply (plan Task 22b) may skip it only where it would be the identity.
- The sink credit never crosses the bridge. No readback field carries it; a remove, a `set_energy` and the solute edits leave it; a spawned particle starts at 0. The cell world does not know it exists and the mirror law does not read it.
- A share carries energy and solutes between cells with the matter, in proportion; the cell world sees it through the next merge, as it sees a particle that moved. The T2 identity is unchanged.

### 9.3 The hash and the save

The particle struct stays 16 words, and the state hash's fold and the save's fields are unchanged in form: both already take every word of the particle buffer. What changes is one word's meaning. Word 14 is the sink credit and is no longer always zero, so a save carries the credits and a hash folds them; a save and load in the middle of a passage reproduces the run, the credit being the passage's whole state. Word 15 stays reserved and zero. The twin's store asserts the credit's range, and T8's parity compares the word as it compares every other. Every hash value moves (section 10.5).

## 10. Acceptance and tests

### 10.1 The scenarios of liquids 9, restated

1. **The spigot fills the empty cauldron and stops.** Within 50 ticks of the stop every particle velocity is 0 and the solver is asleep; it holds no gas particle; no cell holds more than a cell and a particle; no cell under liquid is empty; and the surface is flat: its spread is at most the largest particle of the top rows, and at most `(n - 1) * (2 * SHARE_MIN_Q - 1)` over the pool's n columns where the top layer reaches every one of them. Met at every amount tried, where the laws in force met it at half a cell a tick alone: the eleven fills `fill:6/16` to `fill:16/16` all rest 16 to 20 ticks after the stop at 1024 q (16b's 11/16, which never rested, at 17). The old wording of flatness, the count of `FLUID` cells in the top row, is dropped: a top row under half a cell is flat and holds no `FLUID` cell.
2. **Water poured onto mercury: now to be met as poured.** After the stop the pool sorts, then sleeps. Within 30 ticks every column's unsorted amount is at most a 64th of a cell and stays so; within 100 ticks the solver sleeps; and at rest the interface is one row: there is a row r such that no cell above it holds a 64th of a cell or more of mercury and no cell below it a 64th or more of water. Measured under AX at the sandbox's size: mercury poured for 60 ticks and left to sleep, then water for 60, is sorted 21 ticks after the stop and asleep at 91 with nothing unsorted; mercury poured into a rested water pool, 22 and 62. At the unit suite's size, 16b's acceptance pour A1 (mercury in the well and the floor row, water at half a cell a tick for ticks 3 to 12) sleeps 51 ticks after the stop with nothing unsorted. The sleep is later than scenario 1's: after the sort comes the share tail (risk 2), and under the pace a pool is awake while anything passes (risk 15). The laid scenes stay as tests (`scenario_2_water_laid_on_mercury`, `layered_pool_at_rest_stays_at_rest`).
3. **A sealed pool at rest**: unchanged. A pool laid full and level offers the stage no candidate (16b's `a7` and the level laid layers: no move and no share in spike 3's runs), so the hash repeats and nothing is dispatched.
4. **A steam bubble released at the bottom**: unchanged conditions. It is credited at tick 7 in the cell the laws in force credit it, the pool asleep from tick 14, with one state hash under all four arms of spike 4.
5. **The stream washes sand off a pile**: unchanged conditions. The first landing speed is 85 248 against the 64 210 needed, 40 590 q erode, the sediment peaks at 4 particles and all the sand is powder again from tick 17: the same figures under all four arms of spike 4.

Scenarios 1 to 3 run on the twin at the unit suite's reduced size and at 96x72; 4 and 5 as today.

### 10.2 The scene sets, the measures and the settling probe

The gates are measured by a probe in the tree, `tests/perf/liquids/settling/` (the builder's layout), built from the spikes' probes (`c3.gd`, `scenes.gd`, `spike_pour.gd`, `spike_pour2.gd`, `spike_heap.gd`, `spike_deep.gd`, `spike_sink.gd`, `spike_measure.gd`, `spike_scn.gd` of `tests/perf/liquids/settling_spikes/spike-4/spike.diff`). It prints PASS or FAIL per gate per set and is not part of the unit suite (the twin at 96x72 takes seconds a tick). Its tables are persisted in the folder's record at every run the plan cites. It drives the tree's own solver (C10).

The sets:

- **The playtest pours**: the sandbox's 96x72 world and substance table, the spigot at the nozzle cell (48, 12) straight down, on for 60 ticks (55.456 cells), mercury and water each.
- **The two-liquid pours** at the same size (spike 4): water on mercury (mercury for 60 ticks, left until asleep, then water for 60), and mercury into water (water for 100 ticks, left until asleep, then mercury for 40).
- **The family of 58** (16b): 11 one-liquid fills, 11 two-liquid scenes of 16b's step 1, 36 generated two-liquid pours, on the 16x12 cauldron, 250 to 400 ticks each.
- **The eight outside**: `lay:2:m`, `lay:4:m`, `lay:6:m`, `t3:1`, `a1w`, `thin:2:m`, `thin:4:m`, `thin:6:m`.
- **The viscosity heap**: 64 particles of an eighth stepped 8 down to 4 over eleven cells on a full pool, in mercury, water, acid and oil.
- **The slack probe**: 32 rows of water laid at rest in a 16x40 vessel, the pressure from 0.
- **The sink scenes** (spike 4, phase 1). Scene 1 is the pool of `twin_mercury_sinks` (8 by 12, rows 4 to 10) with its mercury tracer. The others are a 96x72 grid with a well 5 cells wide and 42 rows deep (rows 29 to 70), laid full from the hydrostatic pressure and asleep, 41 rows to travel: one eighth of mercury at the top of water, of oil and of acid; one eighth of sand, and a grain of 16 573 q, at the top of water; one eighth of water at the floor of mercury; one eighth of oil at the floor of water; a cell of mercury (eight eighths) at the top of water. A tracer is a particle of the resting pool made into the tracer, so every fill stays exactly a cell; the grain is carved out of one water particle (114 499 q of water and 16 573 q of sand at one place).
- **The four scenes at the game's size** of `tests/integration/liquids/test_liquid_scenarios_gpu.gd`: `fill`, `fill_10`, `laid_scaled` and `poured`, run on the twin at 96x72 (the project's answer to the builder check's question 2).
- **The eruption** (`tests/perf/liquids/eruption_probe.gd`; the project's answer to question 1).
- **The trap scene** (C11): a cell holding more than a cell of gas and no liquid, as a trap request of more than a cell leaves it (R79), beside open cells.

The measures, as the spikes built them (`spike_measure.gd`), all integers:

- **stop**: the tick of the scene's last input. **At rest**: the first tick from which every tick's twelve substeps are skipped, held 20 ticks.
- **over**: a cell whose fill is above `FRAC_ONE` plus its own largest particle plus 256 q.
- **hole**: an open cell under a sixteenth of a cell with a cell of a sixteenth or more above it in its column. **short**: a cell into which the smallest particle of the cell above would fit.
- **surface spread**: per column, the height its liquid reaches stacked from its floor; the pool's top is the highest among columns holding half a cell or more; the spread is that top less the lowest among the columns whose floor lies under the top, in quanta. Liquid in columns whose floor is above the pool's top is **beads** and is reported, not gated (C6).
- **unsorted amount of a column**: over its particles, the lesser of the particle's amount and the lighter liquid in the rows strictly below it, summed; the worst column is kept. **Sorted from**: the first tick from which the worst column's unsorted amount is at most a 64th of a cell and stays so to the end.
- **a tracer**: its row at every substep, the substep of each crossing, and its particles and their amounts at the end.
- **waiting**: the pair-phases in which a paced candidate waited (S18), per scene.
- **sizes**: the live count, the least and largest live amount, the count under `SIZE_MIN_Q` and above `SIZE_MAX_Q`.
- **books**: per substance, the amount, the energy and the amount held as a solute, before and after every run of the stage.
- **fixed point**: a scene at rest runs 24 more substeps with the skip off; no substep sets the flag and the state hash does not move.
- **the reversed walk**: the pairs of every phase walked in the opposite order; the state hashes are equal.

**The measuring task** (C10) is the task that wires the stage in, and it measures before it pins. On the wired tree it runs every set with R24 on and off (C5) and with the size rule on and off (6.11), and counts the passes N5 closes. It fixes R24, confirms or returns C4, and replaces the floors of section 10.3 by the counts it finds on the tree as committed. A count under a floor, or a hard gate lost, goes to the controller and the owner before anything is pinned; no figure is loosened in the task.

### 10.3 The gates

Hard gates, in every scene of every set unless a set is named:

- **H1 Books**: no mismatch in any run of the stage; the tick's ledger identity holds at every tick.
- **H2 Bounds**: no assert of section 7.3 fires, and no pass is closed by N5.
- **H3 Fixed point**: every scene at rest passes the fixed-point check.
- **H4 Over**: at rest, no cell over a cell and a particle. In the pours, at every tick's end as well (met: none at any tick). In the trap scene, at rest, no cell over a cell and a particle of gas either.
- **H5 Holes**: at rest, no hole and no short cell.
- **H6 Order-free**: the reversed walk on `a1` and `gen:2:6:13:2` for 60 ticks, `a3:5` for 120 and `fill:11/16` for 40 (spike 1's four; spike 4 ran the first two under the pace, equal).
- **H7 The eruption**: in the eruption probe's two rows with a quarter of a cell of air, in water and in mercury, no particle is at `VEL_CAP_Q` on an axis after the substep. It counts in C5's rule. Lost under both settings of R24, it goes to the controller and the owner.
- **H8 The game's size**: on the twin at 96x72, every clause of the judges of `fill`, `fill_10`, `laid_scaled` and `poured` is met, the flat clause and the layering clause in section 10.1's wording (the judges' own, a top row of `FLUID` cells and "no cell holding both", are the old wording), before any pin. A scene left unmet is a lost gate; none is recorded again as UNMET, and the judges' `stale_unmet` guards are turned with the pins.

Counted gates. N = 50 ticks is the liquids design's own figure for scenario 1 and the window every spike counted by. The figures in brackets are spike 4's arm AX at a dead band of 1024 q unless said, each named by where it comes from; they are the floors until the measuring task replaces them by the wired tree's:

- **K1 Asleep.** The playtest pours: both within 50 ticks of the stop (20 and 30: arms B and A). The family: at rest by the run's end in 58 of 58, within 50 ticks of the stop in at least 53 (AX: 58 and 53; median wait 25, the latest 113, `a3:5`). The eight outside: at least 7 at rest (AX: 7, `lay:4:m` awake; 8 if C5 turns out as its rule expects). The slack probe: asleep within 60 ticks (from tick 37: spike 3, with the share unpaced, the one figure here not measured at 1024 q).
- **K2 Flat, one liquid.** The pours, the eleven fills and the heap: at rest the surface spread is at most `(n - 1) * (2 * SHARE_MIN_Q - 1)` over the pool's n columns. The pours: 51 672 and 33 028 q against 65 504 (B and A). The heap: 15 242 to 19 398 q against 20 470 (B and A). The fills: 684 to 10 589 q against 12 282 or more (AX). The bound is the law's where the top layer reaches every column (6.10); no scene of these sets ended as lone particles on a full row, and one that does fails the gate by a particle and is reported with its trace.
- **K3 Flat, every scene.** The surface spread is under a sixteenth of a cell, the amount from which the layer draws a cell, in at least 64 of the 66 (AX: all but `a8`, 75 225 q, and `lay:4:m`, awake). The count within a 64th is recorded beside it and not gated (AX: 40; C1's cost).
- **K4 Sorted (C3, R170).** The family: no column of any scene holds any unsorted amount, 58 of 58 (AX: 58). The eight outside: the worst column's unsorted amount is at most a 64th of a cell in 8 of 8 (AX: 8; the largest 5 108 q).
- **K5 The playtest's own words.** In both pours at rest: the pit cell (48, 70) holds at most a cell and the cell above it is not a hole.
- **K6 Viscosity.** Each of the heap's four liquids is asleep within 50 ticks (5, 13, 17 and 32: B and A), and neither the ticks to flat within a particle (2, 4, 5, 10) nor the ticks to asleep fall from mercury to water to acid to oil.
- **K7 Motion kept.** Scenario 4's bubble is credited no earlier than under the laws in force (tick 7, every arm), and scenario 5's first landing speed is above the critical 64 210 (85 248, every arm).
- **K8 The two-liquid pours (scenario 2 at the sandbox's size).** Each is sorted from at most 30 ticks after the stop (AX: 21, water on mercury; 22, mercury into water) and asleep within 100 (AX: 91 and 62), with nothing unsorted at the end (AX: 0 q in 0 columns, both) and H1 to H5.
- **K9 The sink scenes.** Each tracer reaches its target row whole: one particle, its amount what it was placed with (131 072 q, or the grain's 16 573). The cell of mercury arrives all of it: 1 048 576 q in the floor row. Each takes no fewer substeps than the pace's derived count, `ceil(R * POS_ONE / g)` for R rows, and at most 2 percent more. Derived and met (AX): mercury in water 532 and 532; in acid 733 and 733; in oil 1 221 and 1 230; sand, the eighth and the grain, 821 and 821; water rising in mercury 266 and 267; the cell of mercury 532 and 532; scene 1, 78 and 78 with the first move at substep 13. Oil rising in water does not arrive in the 200 ticks run: it first moves at substep 61 (derived 61) and has risen at least 39 rows at tick 200 (derived 39; met 39). The window is the author's: twice and more the largest excess met, 9 substeps in 1 221.

**On what evidence B's and A's figures stand for AX.** Spike 4 ran the one-liquid pours and the heap under B and A only, and they are equal line for line but the switch line. It ran the family's eleven one-liquid fills under all four arms, with equal state hashes, and scenarios 4 and 5 under all four, scenario 4 with one hash and scenario 5 with one set of figures (water and sediment are two classes there, so its hashes differ). The pace acts only in a vertical pair of more than one class, and the exchange with change needs two classes in a pair, so a pool of one liquid offers neither a candidate. The measuring task runs them all on the wired tree in any case.

### 10.4 Unit tests

Every law has a twin test with its quanta derived by hand in the comment, on pairs of a few particles (exact T1), and a row in `tests/COVERAGE.md`:

- S2: the four phases' pairings on a 4x4 grid; an obstacle cell and an empty pair skipped; the reversed walk equal on a scene that takes every candidate kind.
- S3 and S4: classes by `density_q >> 6`, two substances in one class; order by index after a crossing; a gas particle beside liquid and a flying one counted in the fill and never moved, never a giver or a receiver; each clause of the flight test; a pair of gas alone relieving an over-full cell and taking nothing else (C11).
- S5: a pair at 16 383 and at 16 384; a loud pair takes a compression candidate and refuses a gravity one.
- S6: `comp` and `grav2` changes against the whole forms on small numbers; the lexicographic order; pressure-volume work choosing the lower-pressure cell.
- S7: each candidate kind chosen where it is least; ties to the first; the cap of 32.
- S8: the exchange's three tries; one for many across unequal particles.
- S10 to S14: the worked values of 6.10; the remainder rule on both sides of its edge; the ceiling; the dead band at 1023 and 1024; the pace at each registry liquid's fraction, the floor of 1 and the paced mark; energy and solutes in proportion with the remainder to the giver; a share of the whole amount.
- S15: `g` and `h` by both forms; no candidate at `g >= 0`; the pace by the more viscous.
- S9: the mirror in both axes; the crossed axis zeroed and the other kept; a swap's positions.
- S16: a particle moves down exactly when it fits, on both sides of the quantum; `carried_below` and `supported` on the fit test.
- S17: the grain's value by hand (6.10); the receiver among the source cell's particles and among the m - 1 that cross, and its tie; the ceiling refusing a receiver; no receiver, no candidate; a fitting swap of the same value winning the tie; the remainder's energy and solutes; nothing in a loud pair.
- S18: `g` for each pair of the table (5 056, 3 670, 2 201, 3 276, 10 112, 1 092) and its floor of 1; the medium by the larger amount and by the tie; the holder of a swap, of an exchange each way and of an exchange with change with m = 1; the first swap's value by hand (6.10); the first passage at substep 13 and six rows by substep 78; the gain paid ahead on an even upper row; the reset of an upper particle that held no candidate; the stored range; the exchange share's cap (80 896 q for mercury in water); a horizontal pair, a move, a share within a class and a compression candidate not paced; a waiting pool awake and asleep once nothing waits; the credit through a spawn, a split, a merge, a mend, a share and a save and load in mid-passage.
- Section 6.11: the mend's partner and its ceiling; the division at 262 144 and 262 145; the cap of three; a mend, a merge and a split in one cell; no change to any cell's amounts.
- Section 7.3: a range row for each of N1 to N9 with a test driving the bound (exact T3); the guard closed by construction and what the pass then takes.
- Stage 7 without the correction; stage 13b on a gas particle and on none other.
- Small full-pipeline scenes, pinned by replay with their integer facts: scenario 1 at half a cell a tick and at 11/16; scenario 2 as poured (A1); the playtest's pit at the suite's size (a one-cell well under a stream: the well holds a cell and the cell above is not empty); a sliver's film; a pool that the size rule's walk wakes and that sleeps again; the trap scene at the suite's size.
- The static guard's walks take the new twin file and the new shader.

### 10.5 Pins that move, and how they are re-derived

Every figure "pinned by replay" downstream of the substep moves; a figure derived by hand moves only where its law changed.

- **Re-pinned by replay**: `test_liquid_scenarios.gd` (`GOLDEN_LIQUIDS`, the golden scene's shape, skip and save figures, `FILL_*`, `LAID_*`, `UNEVEN_*`, `CALM_*`, `BUBBLE_*`, `WASH_*`, `GUARD_ROWS`, the scenario figures); `test_liquid_probes.gd` (the eight hashes and the rest substeps of `twin_pool_rests`, `twin_bubble_rises`, `twin_mercury_sinks`, `twin_layered_pool_rests`, `twin_thin_light_layer_rests`, `twin_splash_rests`, `twin_pour_rests`, `twin_lone_tracer_pool_rests`); `test_liquid_portion_bound.gd` (the three sealed hashes); what `test_liquid_bridge_rest.gd`, `test_liquid_idle.gd`, `test_liquid_pool.gd` and `test_liquid_boundary.gd` pin by replay over a run with substeps; the windowed parity scenes' hashes; the pins of `tests/integration/liquids/test_liquid_scenarios_gpu.gd`, whose four UNMET judges turn met (H8).
- **Re-derived by hand**: `test_liquid_buoyancy.gd` (the support and afloat tests on the fit test; the liquid minority's quanta become "no term", the gas quanta stand); `test_liquid_stages_grid.gd` and `test_liquid_pressure.gd` where they hold the correction; `test_liquid_velocity.gd` where a carried particle leans on the full test; `test_liquid_constants.gd` (the new constants, word 14's name), `test_liquid_gpu_frame.gd` (the constants' words), `test_liquid_state.gd` (the motion-word mask, 0x307F gaining word 14: 0x707F), `test_liquid_dispatch_plan.gd` and `test_liquid_shaders.gd` (the stage lists).
- **Tests whose claim changes**: `twin_mercury_sinks`: the tracer sinks by the stage at the pace, not by 13b's push. Under AX it first moves at substep 13 and is in the floor row, six rows down, at substep 78, where the laws in force give 22 and 95; at the test's substep 60 it stands in row 8 by the pace's count (6.10), where the pin says row 7. Its pins and its comment are re-read to the pace. The tests of the correction's push and pull are removed with the law, their rows in `tests/COVERAGE.md` marked so. Scenario 2 gains the poured test.
- **How (C10).** The stage is built and tested on its own first, called by its law tests and not by the driver. One task then wires stage 14b into the substep, removes the correction, narrows 13b, takes the fit test and the size rule, measures on the wired tree (section 10.2), settles R24 and re-pins every replay figure, in one commit whose message says which rule moved each pin (exact T4). A pin is replayed twice and with the skip on and off before it is committed, on the tree as committed; no pin is edited by hand.

## 11. Amendments to the liquids design

The plan's documents task writes these into `2026-11-02-liquids-design.md`, each as a dated amendment in that document's manner, citing this one.

- **Section 2**, anti-goals: add the relocation farther than a neighbouring cell.
- **Section 3**, the twin: `LiqSettle` joins the stage classes.
- **Section 4**, the particle table: "two words reserved | | zero; the hash covers them" becomes a row for `sink_credit` (`POS_ONE`, from `-POS_ONE` to `POS_ONE`: the settle stage's credit of a passage, S18) and a row for one word reserved, zero.
- **Section 4**, the grid state's `mass`: if C5 removes R24, "`rho_used` ..." is replaced by "each particle at its own `density_q`".
- **Section 4, B4**: the last sentence, "It is the settling redesign's to state", is replaced by section 7.4's second item: kept open, with what the redesign removed and what was not measured.
- **Section 4, the portion's bound**: "It is no law of the physics, which is the settling laws' redesign to give" is replaced by a pointer to section 7.4's first item. "a liquid more viscous than the edge wants a law (an implicit step), which is the settling redesign's" becomes "which no design has yet taken up (the settling design, C7)". The closing sentence, "it is the settling redesign's to state, with the pressure's bound and the bound on a cell's fill", is replaced by: the fill's bound is stated in the settling design, the pressure's is kept open there.
- **Section 4, rate constants**: "the density correction stiffness" is struck; the constants of section 7.1 are added.
- **Section 5**: "Density correction (section 6.3) targets `fill_all` = `FRAC_ONE`" becomes "the settle stage (stage 14b) holds a cell to `FRAC_ONE`". In the merge paragraph, "its relief being the density correction's" becomes "the settle stage's", and the size rule of section 6.11 is added after the split, with what a merge and a split do to the sink credit (a mean and a copy).
- **Section 6.1**: stage 7 is the divergence alone (the correction's text is replaced by a note that R26's law is removed by this design); stage 13's and stage 14's "carried" read the fit test; stage 13b is for gas particles alone; stage 14b is added between 14 and 15 with a pointer here; stage 15's gas is unchanged. The closing paragraph's sentence on the Archimedes term speaks of gas.
- **Section 6.2**: "and the density correction's throw from a full surface cell has somewhere to land" is struck; "full" in the carried rule reads "does not fit".
- **Section 6.3**: the paragraph's sentences on the density correction entering the right-hand side are replaced by: the solve carries no correction; over-fill is the settle stage's.
- **Section 6.4**: a paragraph "Amended 2026-11-23" after R89's: what a poured pool does under the settle stage, with the gates of section 10.3 in place of "a poured pool's rest depends on the amounts"; the fallback stays not taken. The list of words that set the flag gains the sink credit, and with it the sentence that a pool with a passage waiting is awake.
- **Section 6.5**: after "It is the one knob for how a liquid damps": it also paces the settle stage's shares (S12) and the passage of one liquid through another (S18).
- **Section 6.6**: a paragraph "Amended 2026-11-23": stage 13b's push is for gas alone; a liquid or sediment minority sorts by the settle stage, at the sink pace, with the table of its rates beside stage 13b's; the support rule's "full" is the fit test; R24's standing by C5's outcome. The history above it stays as written.
- **Section 7.4**, step 2: "the solver's density correction spreads the crowding" becomes "the settle stage spreads the crowding". **Section 7.5**, overfill: "the solver's density correction pushes particles out of crowded cells ... recovers by the projection" becomes "the settle stage passes the excess out of crowded cells".
- **Section 7.3**, spawns: a spawned particle's sink credit is 0. **Section 7.4**: the mirror law does not read the credit.
- **Section 8**, P3: add that the settle stage's pairs are disjoint within a phase and its ties go to the lower particle index. P5: unchanged, the credit being a motion word. P6, P7: unchanged in form; word 14 is named and is no longer always zero.
- **Section 9**: the acceptance scenarios 1 and 2 as section 10.1 words them, scenario 2 met as poured; T6 gains the laws of section 10.4; T7 gains the settling probe.
- **Section 10**, risk 2: the outcome gains this design and its measured gates.
- **Section 12**, core 6.4: overfill is relieved by the settle stage. **Section 13**: `DENSITY_STIFFNESS_Q` leaves the builder's list.

Elsewhere: `tests/COVERAGE.md` (the rows of section 10.4, the correction's rows retired); `CLAUDE.md` (the settling probe's command); `tests/perf/liquids/poured_pools/README.md` gains a line that its "what holds under the laws in the tree" is of the laws before this design; `tests/perf/liquids/REPORT.md` records the measuring task.

## 12. Risks and probes

Each risk names the probe that would show it. Risks 1 to 8 and 15 to 19 are run by the measuring task or beside it; none is waited for by a later task.

1. **The dead band's price in flatness is larger than the first draft said** (C1). It is measured now: the surface within a 64th of a cell in 40 of 66 scenes at 1024 q against 59 at 256 q. Sorting, which the first draft feared for, is not its price once C8 is in. What is not known is whether a twentieth of a cell off level reads as flat to the owner. Probe: K2, K3 and the count within a 64th at every measuring run; the owner's playtest.
2. **The diffusion tail on a pool wider than any measured.** The wait grows with the width squared over the pace: 30 ticks for water at 33 columns scales to about 220 at 90, and a thicker liquid by its fraction more. The two-liquid pours already sleep at 91 and 62 ticks, the tail after the sort. Nothing moves in the tail, so it costs time awake and not a look. Probe: a flat-floored box at widths 16, 33, 64 and 90 in the four liquids, ticks to flat within a particle and to asleep; and the sandbox's vessel poured to its widest row.
3. **`lay:4:m` stays awake under AX and `a3:5` rests late, at 113 ticks; R24 was never measured off under the laws built** (C5). Without the pace both rest (BX: 91 and 271 ticks), so the pace has a part in it as well as R24. Probe: the measuring task's two tables; a trace of `lay:4:m` a substep at a time if neither setting rests it.
4. **The half-cell `FLUID` threshold is still there.** A top row whose cells straddle half a cell carries a whole cell's head or none by turns (spike 1, 4.6). Shares hide it more often than not. Three of AX's five late rests (60, 78 and 91 ticks) are pours of 6 cells on two mercury rows, the class in which spike 1 traced it; under AX they were not traced. Probe: those scenes and `fill:7/16`, traced a substep at a time for the type flips. The remedy would be the pressure's free surface, which spike 3 showed must not be K15.
5. **The size rule was never run** (6.11). It may keep a resting pool waking, or change which scenes pass; and it now carries the credit through a mend. Probe: the measuring task's on and off tables, and the count of boundary wakes after the first sleep.
6. **The guard N5 and the change form N2 were never run.** Probe: the count of closed passes (gate 0) and the unit scene that closes one.
7. **The deep pool's slack.** In one run of 32 rows of water the largest push on a slow particle while awake was (593, 886), over the rest speed; a 72-row cauldron of mercury was not run. Probe: the slack probe at 72 rows of water and of mercury, asleep within its gate and the largest push at rest.
8. **Under a ceiling, in a closed region and with three liquids nothing was measured.** No scene has a ceiling, an over-full closed region, a third liquid, a mask change under a resting pool or sediment in bulk. Probe: one scene each in the settling probe: a pocket under a plate; a sealed box holding more than its room (it must rest, evenly over, with H1 and H3); water, oil and mercury poured together; a pile settling into a resting pool.
9. **Gas pockets and B4** (section 7.4). Probe: R152's fixtures rerun under the new laws, the 24 pools laid cold with a steam pocket and the 16 pockets made in a resting pool of mercury; the count that stop the twin is recorded beside the old one. A record, not a gate.
10. **Drops on ledges** (C6). The owner's playtest; the probe reports the beads of every scene.
11. **The splash and the stream are as busy as under the laws in force** (638 of 750 moving at tick 60), and the mound forms under the stream and levels in the ten ticks after it. Whether that reads well is the owner's playtest; it is out of scope (C7) and named so it is not a surprise.
12. **The pair thread's work on the device.** A pass values moves, swaps and exchanges over two cells' particles, up to 32 passes, and under the pace every upper particle on its own; the laws in force met 93 particles of one key in a cell under a stream, and Metal gives a dispatch one second (liquids, the merge's search). Under W the fullest cell while pouring is 1.09 cells, so the lists are short. Probe: the twin counts candidate valuations per pair per phase over the sets and reports the most; the device stall probe of `tests/perf/liquids/device_stall` is rerun with the stage. Cost itself is the performance plan's.
13. **The suite's time.** The stage adds four list builds and the pair loops to every twin substep. Probe: the unit suite's wall time before and after, reported in the task that wires the stage in.
14. **Chemistry's edits.** A particle shrunk to any amount, or a key changed, between two ticks meets the stage with sizes it never saw. No chemistry exists yet. Probe: the unit tests of S10 and S17 with amounts of 1 q and of `FRAC_ONE` on each side.
15. **A pool stays awake while anything passes.** Spike 4 counted 511 waiting pair-phases while one eighth of mercury crossed 41 rows of water (44 ticks) and 7 350 in the water-on-mercury pour; oil rising through 41 rows of water takes over 200 ticks. An awake solver costs frame time, which is the performance plan's, and a waiting tracer creeps at about 6 000 quanta a tick by the flow (spike 4, 6 item 6). Probe: the waiting count and the ticks awake of every scene; K8 and K9.
16. **The exchange with change has no receiver** when the source cell holds no particle of the other class's key and m = 1: a grain in a cell of a third liquid over a cell of eighths, for one. By reading, never met in a run. That particle then does not pass, as the grain did not before C8. Probe: that unit scene, and the settling probe's count of exchanges with change refused for want of a receiver.
17. **The eruption and the fit test.** The builder check read that the fit test, which lets `carried_below` hold more, makes the eruption's condition easier to reach. Probe: H7 under both settings of R24, with the probe's printed integers kept.
18. **Gas alone (C11) was never run.** Probe: the trap scene and its unit twin; scenario 4 unchanged (K7), since its bubble is never in a pair of gas alone while liquid surrounds it.
19. **The credit's three choices of this design were never run**: the credit as a motion word, its mean at a merge and its copy at a split (section 14, items 8 and 9), and S3's order with them. They move no rate; they may move a sleep by a substep and a hash by the mend. Probe: the measuring task's tables beside spike 4's AX figures, scene for scene, with every difference traced to one of them.

## 13. Left to the builder

- The constants' names, the class layout of the twin's stage (one class per file; the potential's arithmetic may be a class of its own), and where the stage's working state lives.
- The GLSL formulation of section 9.1: the working storage, the scans, the workgroup sizes, the batching of the four phases, whether a share-only phase's list build is elided.
- Whether the candidates are deduplicated and whether S15's `g` and `h` are formed in closed form (both exact).
- The settling probe's layout, its scene encodings and its record's form; the reduced-size unit scenes and their names.
- The order of the plan's tasks within C10's frame: the stage and its law tests on the twin, standalone; the settling probe; the one task that wires the stage in, measures and re-pins; the GPU stage and parity; the documents; the coverage audit.
- The form of the twin's asserts for N1 to N9 and the range rows' tests.

Not left to the builder: any figure of section 7.1, the order of S7's candidates, S3's order, S18's holder, medium and credit, the gates of section 10.3, and what happens when a gate is lost (it goes to the controller and the owner; no figure is loosened in a task).

## 14. Where the evidence did not settle a law, and what became of the questions

The author's choices, each to be corrected by the controller or the owner:

1. **A cell's order (S3).** The spike's code walks a cell's particles in list order with the particles that crossed during the pair's passes appended in the order they crossed. The law here is ascending particle index over the particles in the cell now: it is the convention of exact P3, and a GPU thread can form it with no storage, where an arrival log needs a cap that would itself be a law. The two differ only when two or more particles cross into one cell within one pair's passes out of index order and a later tie turns on them. The measuring task runs the law as written, so its figures are the design's.
2. **The gravity guard (N5) and compression by its change (N2).** The spikes counted and proved nothing; the brief asked for bounds. N2 is exact arithmetic and changes no result. N5 is a law: it changes what a pair does where it closes, and it is held to never closing on the acceptance sets.
3. **R24 (C5)**: decided by a rule on a measurement not yet made, with "off" preferred on principle and the eruption counted in it.
4. **The size rule (6.11)**: the whole law is the author's. Against the letter of C4 it mends inside the cell only, for the two reasons given there (the mirror law, and the sliver that a merge downward re-creates every tick).
5. **The gates' figures (10.3).** N = 50 is the liquids design's; the floors are AX's counts, or B's and A's where 10.3 says so. The flatness bound of K2 is derived from the dead band and K3's sixteenth is the layer's draw threshold. K8's 30 and 100 ticks are chosen over AX's 21, 22, 91 and 62. K9's window of 2 percent is chosen over the largest excess met, 0.74 percent.
6. **Flatness and "one row" in scenario 2 (10.1)** are worded as integer facts by the author: the liquids design's wording had no tolerance. H8 words the judges of the four 96x72 scenes the same way.
7. **The quiet gate's unit**: stated as a quarter of a cell a tick, from the code, against spike 3's report, which says "a substep".
8. **The sink credit is a motion word (6.1, S18).** As built the word was not one: a waiting pair set the changed flag by hand, and the reset of a non-holder's credit to 0 set no flag, so a substep could change a credit and report nothing changed (the state it left was still a fixed point, and spike 4's fixed-point check passed). Here the word joins the mask, by R18's own test of a motion word. Every wait and every reset then sets the flag through the store, P5 stands as written, and a pool may be awake one substep longer than under the spike's code. No rate and no state changes.
9. **The credit at a merge and at a split (6.9).** Spike 4 did not settle them. A merge and a mend take the amount-weighted mean by orientation; a split copies. Both are functions of the two particles alone at the boundary's serial walk, so the stage stays order-free; both wake the solver as R29 already says, so rest stays an exact fixed point. The mean was chosen over "the lower index keeps its own" because the mend joins slivers to particles in mid-passage; the copy because it is what the split does to every word it does not halve.
10. **"No liquid" in C11 (S4)** is read as no live liquid or sediment particle in either cell of the pair, and such a pair is run as a loud pair, the mechanism S5 already has. The call's words are the controller's; this reading and this mechanism are the author's.
11. **`twin_mercury_sinks` (10.5).** The fold-in's "row 7 at substep 78" is read as the floor row, six rows down, at substep 78 (spike 4's table: 6 rows; its log: target row 10), with row 8 at the test's substep 60 by the pace's count. The pins are the replay's in any case.
12. **The reasons given in C9** for the medium and the holder are the author's wording, from the spike's construction; the record gives the choices without them.

Questions for the owner: none is left. The first draft listed five and the builder check added one; each is handled:

- **The tail** (how long a still pool may take to sleep, and flatness as its price): the controller's call C1, now measured, listed for the owner's correction.
- **Sorting to a 64th in place of strict**: gone. Sorting is strict on the family (C3, R170), and the contingency to a sixteenth is dropped.
- **Drops on ledges**: the controller's call C6, flagged for the owner's playtest.
- **R24's two scenes**: the lost-gate rule (C5, section 10.2): if neither setting rests them, the owner is asked then.
- **The scope's order**: answered by the owner's "we will focus on other things later when we solve current issue".
- **How fast a heavier liquid sinks through quiet liquid** (the builder check's question 3): answered by the owner, "a", on spike 4's figures (section 5).

## 15. The builder check (2026-11-23)

A fresh reader planned from the first draft and came back with five questions. It found the laws buildable as written and recomputed the worked figures (N5's closing fills, the film's top-up, the worked change, S15's closed form). The answers are in the sections named and recorded here with who decided.

1. **Is the eruption in scope, and does it weigh in C5's rule?** (Answered by the project.) Yes: ruling R133 called it a defect of the laws under redesign and homed its probe for this work. The probe is a hard gate (H7) and counts in C5's rule. If no setting of R24 and no law of this design cures it, the gate is lost and goes to the controller and the owner; no new law on R23's ranking is invented in a task.
2. **Must the 96x72 scenes recorded as UNMET turn met?** (Answered by the project.) Yes: R133 calls them the redesign's failing cases at the game's size. `fill`, `fill_10`, `laid_scaled` and `poured` are gates (H8), run on the twin at 96x72 before any pin. One left unmet is a lost gate; it is not recorded again as UNMET.
3. **Is the unpaced sink of liquid and sediment through quiet liquid intended?** (The owner's.) The owner asked for exact facts first; spike 4 measured 24 cells a tick and found the missing candidate; the owner chose the pace (sections 4.3 and 5; S17, S18).
4. **How does the measuring task run the laws before the wire-in commit?** (The controller's call C10.) On the tree's own code: the stage is built standalone, one task wires it in, measures on the wired tree and re-pins in one green commit, its temporary switches removed before it.
5. **What relieves a cell over-full by gas alone?** (The controller's call C11.) A pair that holds only gas takes compression candidates (S4); section 7.4 names the case and the sets gain the trap scene.
