# Spike 1: discrete pair settling on the twin (THROWAWAY, 2026-11-22/23) — full report

> Saved by the controller on 2026-11-23 at the owner's request, from the spike agent's hand-back (the harness refused the agent's own write of this file). The text is the agent's; section 11's table is copied from `logs/family_table.md`.

Tree: `1eb324e` in a detached worktree (`scratchpad/spike1`), nothing committed, left in place. Patch: `spike.diff` (one patch; every variant is a set of environment switches read by `src/liquids/liq_spike.gd`). Logs: `logs/`. Runners and the digest: `tools/`.

## Verdict (from the hand-back)

Discrete pair settling does make poured pools rest in a nearly right state, but not as briefed. V1 and V2 relieve every crowded cell and close every hole and still never sleep. The best variant, **V5**, needs six additions and does not pass the goal as written.

Concerns raised in the hand-back:

1. Two additions have the form of 16b's K laws: the fit test (K4) in V3 to V6, own weight (K13) in V6 only. K1 to K21 were ruled out as add-ons; whether these uses stand is the controller's call. V5 without the fit rule: 45 at rest, 38 passing strictly.
2. Two additions are invented terms: an excess that always passes upward (V4) and far pairs that move a particle up to 32 cells sideways (V5). The far pairs are a teleport and blind to viscosity. Without them the pool rests as a mound.
3. Stage 13b is off in everything that works. Bubbles and sediment were in no scene; the unit suite and the GPU were not run.
4. Feel changed in V5 and nobody looked at it: 274 of 720 particles moving under the stream at tick 60, against 623 in V0.
5. The flatness measure was replaced mid-run (per-column surface height, not one row's fills), after V3's mound read as 3 particles on the first one. All figures are on the final measure.

## 1. Summary table

| | V0 (tree) | V1 | V2 | V3 | V4 | **V5** | V6 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| playtest pours asleep (of 2), ticks after the stop | 0 | 0 | 0 | 2, 16 and 16 | 2, 16 and 17 | **2, 14 and 14** | not rerun (3.7) |
| pours: fullest cell at the end | 5.47, 5.54 | 1.08 | 1.08 | 1.08 | 1.00 | **1.00** | |
| pours: surface spread at the end, particles | 61, 68 | 2.0 (never still) | 2.0 (never still) | 8.8, 8.0 (a mound) | 7.0, 7.9 (a mound) | **1.8, 1.9** | |
| family: at rest, of 58 | 11 | 13 | 22 | 53 | 58 | **57** | 54 |
| family: at rest within 50 ticks of the stop | 7 | 8 | 12 | 52 | 56 | **56** | 39 |
| family: no cell over a cell and a particle | 22 | 58 | 58 | 58 | 58 | **58** | 58 |
| family: no hole, no cell a particle above would fit | 16 | 57 | 58 | 58 | 58 | **58** | 58 |
| family: surface flat within a particle | 2 | 29 | 32 | 37 | 49 | **56** | 50 |
| family: heavier under lighter in every column, strictly | 25 | 26 | 12 | 26 | 47 | **42** | 54 |
| family: the same to within one particle | 30 | 37 | 19 | 57 | 58 | **58** | 58 |
| family: every criterion of the goal, strict sorting | 2 | 6 | 6 | 18 | 36 | **38** | 32 |
| family: every criterion, sorting to within a particle | 2 | 6 | 7 | 33 | 47 | **54** | 34 |

No variant passes the goal as written (every scene, strict). What stands between V5 and the goal is in section 5: three things outside the stage (the half-cell FLUID threshold, ruling R24's majority weight, particles of a quarter of a cell) and one inside it (a stray particle on a full row).

## 2. What was run

- **The playtest pours**: `tests/probes/spike_pour.gd` (in the patch), which is `W/playtest-1/pour_probe.gd` with a line a tick and the goal's measures added; arguments `Mercury 60 200 20 0` and `Water 60 200 20 0`. It stops early once the solver has been asleep 20 ticks. Under V0 it reproduces the playtest log (tick 60: 623 moving, top speed 593_020, fullest cell 5.237; the pit at 5.467 from tick 68).
- **Task 16b's family of 58 scenes**: the probes' new files taken from `laws-and-probes.diff` run on `1eb324e` unchanged. `c3.gd` got three more lines a scene (the goal's measures, the motion series, the state hash). Under V0 the README's figures come back: `fill:8/16` rest 25, `fill:11/16` no rest with 4 moving at up to 2_433 at tick 300, `thin:4:m` rest 13, `lay:6:m` rest 38, A1 107 moving at up to 35_567. Over the whole family V0 rests 11 of 58 (9 fills, A7, one generated pour at tick 204).
- **Eight README scenes outside the family** (`lay:2:m`, `lay:4:m`, `lay:6:m`, `t3:1`, `a1w`, `thin:2/4/6:m`), V0 and V5 only: V0 passes 3 of 8, V5 8 of 8 (`logs/explore/extra/`).
- Rest is `c3.gd`'s: the first tick from which every tick's twelve substeps are skipped, held 20 ticks.

**The goal's measures as built** (`tests/probes/spike_measure.gd`), from the twin's particles:

- over: a cell's fill above a cell plus its own largest particle (plus 256 quanta: twelve spigot particles of 87_381 or 87_382 make a cell only to within a few quanta);
- hole: an open cell under a sixteenth with liquid above it in its column; short: a cell the smallest particle of the cell above would fit into;
- flat: surface spread at most one particle. Per column, the height its liquid reaches stacked from its floor; the pool's top is the highest among columns holding half a cell or more; the spread is that top less the lowest among the columns whose floor lies under the top; in particles of the largest particle in the top rows. The first measure (one top row's fills) is still printed as "level spread";
- sorted strictly: no particle in a row below a heavier one's row in its column; to within a particle: no particle with more lighter liquid in the rows below it than its own amount;
- beads: liquid in columns whose floor is above the pool's top. None at rest under V5.

## 3. The variants as built

### 3.1 The settle stage (`src/liquids/twin/stage_settle.gd`), common to V1 to V6

Run after `LiqAdvect`, before `LiqSurface`.

- **Phases**: 0 horizontal pairs (x even, x+1), 1 horizontal (x odd, x+1), 2 vertical (y even, y+1), 3 vertical (y odd, y+1), all four every substep, `LiqCellLists.run` before each. A pair with an obstacle cell or off the grid is skipped.
- **Potential of a cell** in row y, `h_base = height - 1 - y`: live particles' amounts summed per density class (`density_q >> 6`), each sum shifted to 2^12 a cell (`>> 8`), stacked densest first, layer k from `b_k` to `b_k + f_k`: `grav2 = Σ rho_k * (2 * h_base * 4096 * f_k + (b_k + f_k)^2 - b_k^2)` (twice the gravity term, g left out) and `comp = e^2`, `e = max(0, fill - 4096)`. A pair's potential is `(comp_a + comp_b, grav2_a + grav2_b)`, compared lexicographically.
- **Moves**: up to 32 a pair a pass, each the candidate of lowest potential strictly under the current one: a particle a to b, b to a, or a swap. Order: a's moves in list order, b's, then swaps a-major; ties to the first. Particles of one (class, amount) give one potential, so the first of each key stands for the rest (same choice, fewer evaluations). A moved particle lands at its mirror across the shared face (`2 * face - 1 - pos`); a swap exchanges the two positions. Velocity and carries kept (V1, V2).
- **Books**: per-substance amount totals before and after every run, compared; 0 mismatches in every run.
- **Order-free check**: `SPIKE_REVERSE=1` walks the pairs of every phase in the opposite order. State hashes equal on four scenes under V5 (`a1` 60 ticks, `gen:2:6:13:2` 60, `a3:5` 120, `fill:11/16` 40) and on `a1` under V1.

### 3.2 V1: `SPIKE_SETTLE=1 SPIKE_CORR=0`

The stage; stage 7's correction off on both sides; stage 13b on.

### 3.3 V2: V1 with `SPIKE_BUOY=0`

Stage 13b not run. (Stage 3b still asks `rests_in_medium`, ruling R24.)

### 3.4 V3: V2 with `SPIKE_FIT=1 SPIKE_ZERO=1 SPIKE_NOFLIGHT=1 SPIKE_XCH=1`

Four changes, each from a trace (section 4):

- **Fit** (`LiqBuoyancy._holds`): the cell below carries a particle, and the cell above supports a rising one, when the particle does not fit into it, `fill_all + amount > FRAC_ONE` (in force: `fill_all >= FRAC_ONE`). Same form as 16b's K4. The reason here is not K4's: the stage fills a cell until the next particle would not fit and no further, so its own rest state leaves most cells a fraction under a cell, and under the in-force test every film particle on such a cell is in free fall.
- **Zero**: a particle the stage moves or swaps has its velocity and carry zeroed on the axis across the face.
- **No flight**: a particle in an AIR cell that the cell below does not carry, over a cell that is not FLUID, is no candidate for any move (stage 14's own test of free flight, on this substep's stage 3 fields and the particle's cell after advection). It still counts in its cell's fill. A first form excluded every uncarried AIR-cell particle; that dropped film particles into the pool in free fall and was narrowed (`SPIKE_NOFLIGHT_ALL=1` keeps it).
- **Exchange**: one more candidate kind after the swaps. One particle of one cell for the first m particles, in list order, of one other density class of the other cell: m the least count whose amounts reach the particle's, also the count one under it when that sum passes it, and every one when all fall short. Each crosses by its own mirror.

### 3.5 V4: V3 with `SPIKE_DEPTH=1`

`comp = e^2 + e * 2^20 * (y + 1)` per cell. A cell over by about a particle or more under a full cell passes a particle up whatever the upper cell holds, so an excess climbs its column to the first cell with room; sideways and under a ceiling the `e^2` term still spreads it.

### 3.6 V5: V4 with `SPIKE_STRIDE=32`

Ten more phases a substep, after the four: for d = 2, 4, 8, 16, 32, horizontal pairs (x, x+d) in one row with `(x / d)` even, then odd. A pair is skipped unless every cell from x to x+d is open (only the mask is read between the two). Same potential, candidates and cap; a moved particle keeps its place inside its cell, d cells over. Lists rebuilt before each.

### 3.7 V6: V5 with `SPIKE_OWN=1`

Stage 3b weighs every particle as itself (R24's medium weight off). Same form as 16b's K13. Family only: in a one-liquid scene the two rules give the same density by construction, so the pours were not rerun (reasoned, not measured).

### 3.8 Tried on short lists or as side checks, not carried

- `SPIKE_LAT=1`: a u face between a FLUID cell and an AIR cell that rests on a wall or a FLUID cell takes no pressure. Meant for the half-cell threshold; it did not cure it (the pump is in the row below, 4.6) and made two scenes worse (`logs/explore/e3`, `e4`, `e5`).
- `SPIKE_STRIDE_CAP=1`: flat in 7 of 10 short-list scenes against 10 of 10 at 32 (`logs/explore/e4`).
- V5 with stage 13b on (family, `logs/side_V5_with_13b`): 48 at rest, 32 passing. V5 without the fit rule (`logs/side_V5_without_fit`): 45 at rest, 38 passing strictly, 42 to within a particle; it loses the full-row pours (3 of 12 rest).
- In the patch and never run: one phase a substep (`SPIKE_ROT`), the correction kept on one side (`SPIKE_CORR=2|3`). Not built: a minimum gain.

## 4. What failed, and the mechanism traced

Traces are `tests/probes/spike_trace.gd` (every crossing a substep: `A-cross` by advection; `S-move`, `S-swap`, `S-xch` by the stage), saved in `logs/traces/`.

**4.1 V1, V2: film particles in free fall on cells a fraction under a cell** (`V1_a1_tick200.log`). A1 at tick 200 under V1: about 145 of 157 particles moving, 15 to 23 advection crossings and about 30 stage moves every substep. Row 8 is typed AIR over row 9 at 23 or 24 twenty-fourths. Water in row 8 is not carried (the cell below is not full), takes gravity and plunges at up to 107_862; the projection answers the inflow by throwing mercury up out of row 9 (crossings at vy -5_176 to -13_503: 16b's vent); the stage puts both back.

**4.2 V1, V2: the stream is teleported** (`logs/V1/pour_Mercury.log`, map at tick 40). A particle in the air has a lower potential one cell down, so the stage moves it a row in each vertical phase: about 500 vertical moves a tick while pouring (29_712 over the 60 ticks), the stream drawn as one faint cell every other row, top speed 357_148 where V0 has 599_572.

**4.3 Velocity kept: a particle bounces at a face for ever** (`V2xch_fit_a3-5_tick150_velocity_kept.log`). With fit and exchange but velocities kept, A3:5 at tick 150: the same five particles cross a face by advection and are mirrored back by the stage every substep (p95 at vx about -8_000). The mirror keeps the distance to the face and FLIP keeps 19/20 of the velocity. Zeroing the axis ends it.

**4.4 Free flight excluded too widely** (`noflight_all_a3-5_tick150.log`). With every uncarried AIR-cell particle left to stage 14, a film particle that fits the cell below falls in at gravity and keeps going (vy 38_387 inside row 9); 80 particles keep moving.

**4.5 One-for-one swaps cannot sort unequal particles** (`V2_a1_rest_map_setE.log`). Painted mercury arrives as particles of a quarter and an eighth of a cell; spigot water at half a cell a tick as twenty-fourths. A1 at rest without the exchange: row 8 holds 3 to 9 twenty-fourths of mercury a cell over row 9 holding 5 to 11 twenty-fourths of water; each one-for-one swap would put the lower cell over a cell, and compression is compared first.

**4.6 The half-cell FLUID threshold** (`V1fit_fill-7-16_tick40.log`, `V3_gen-2-6-11-2_tick150.log`, `V6_gen-2-6-13-4_tick200.log`). A top row whose cells hold 11, 12 or 13 twenty-fourths is typed F and a by turns (`FFaFaFaFaFF`). A FLUID cell carries a whole cell's head and an AIR cell none, so the row below is at about twice the pressure under an F cell as under an a cell; it flows sideways and up into the a cell, which turns F. `fill:7/16` shows it in one liquid: one particle crosses, `aaaFaFa` becomes `aaFaaFa`, 16 to 20 particles keep moving at up to 6_433. This is the README's second cause, unchanged. The stage hides it more often than not and does not remove it: it is what is left in V3's four unrested pours of 6 cells on two mercury rows, in V5's one late scene (`gen:2:6:8:2`, 66 ticks) and in V6's four unrested scenes.

**4.7 Ruling R24's majority weight** (`V5_a3-5_tick200.log`). A3:5, the one scene V5 does not rest (44 moving at up to 12_702 at tick 300). Row 9 holds both liquids in every cell, mercury 9, 12 or 15 twenty-fourths (one particle's difference cell to cell, which is pair-stable). Under R24 a cell weighs as its majority: 15 water and 9 mercury weighs as water, its neighbour with 11 and 12 as mercury, a density step of 13.5 to 1 between cells one particle apart. The face between them is driven every substep (a particle zeroed by the stage is back at vx -1_438 two substeps later). With R24 off (V6) the scene rests 10 ticks after the stop and passes. V6 sorts more scenes strictly (54 against 42) and rests fewer in time (39 against 56 within 50 ticks).

**4.8 The mound** (`logs/V3/pour_*.log`, `logs/V4/pour_*.log`). V3 and V4 rest the pours 16 ticks after the stop as a heap: row 68 at 0.69 to 0.75 of a cell at its ends and full in the middle, with up to 3 particles a cell in row 67 over the middle; surface spread 7 to 8.8 particles (half a cell) over 16 cells. Each neighbouring pair differs by at most one particle, so no pair move lowers the potential: a staircase of one particle a cell is a minimum of pair descent. The projection does not level it either, since every surface cell at or over half a cell carries the same head. V5's far pairs remove it.

## 5. What V5 still gets wrong

- **5.1** One scene never rests (A3:5, 4.7) and one rests late (`gen:2:6:8:2`, 66 ticks, 4.6). Both causes are outside the stage.
- **5.2** Two scenes are not flat, at 1.33 particles (A8, `gen:1:11:13:4`), and both pours end at 1.8 to 1.9: a stray particle sits on a full cell while cells elsewhere in the row below have room for it. Moving it sideways gains nothing and it cannot go down where it stands, so no single pair move finds the two-step path. A diagonal pair would.
- **5.3** Sorting is to within one particle in all 58 scenes, strict in 42 (31 of the 47 two-liquid scenes). Where a mercury particle of a quarter of a cell lies over a cell holding two twenty-fourths of water, no whole-particle exchange fits. Painted liquid enters at a quarter of a cell.
- **5.4** Not run: bubbles, sediment, a third liquid, chemistry, a mask change, the unit suite (forbidden by the brief; golden hashes and most pinned figures would move), the GPU, and no one watched it.

## 6. What the design would have to add or decide

1. **The support test must be the stage's own acceptance test** (fit). Without it V5 loses 12 scenes' rest, the full-row pours first.
2. **A stage move seats the particle** (the crossed axis zeroed): a damping law that takes momentum out of every levelling move.
3. **Free flight is stage 14's.**
4. **Exchange of unequal particles**, or particles of one size. Capping a spawned particle at the spawn amount (16b's K3) would halve the sorting tolerance; not tried.
5. **Something that drains a crowded cell through full cells.** `e^2` alone leaves an excess of up to one particle a cell of depth: under V3, 32 of 58 scenes end with a cell above 1.000 (up to 1.25, never over a cell and a particle). V4's depth weight ends that (every scene's fullest cell 1.000) and brought 5 more scenes to rest and 21 more to strict sorting. It is a stand-in for pressure that says "up": right under an open surface, wrong under a ceiling, where only the `e^2` spread acts. The rule against situation rules applies to it; it is one term of the potential, not a case.
6. **Something that levels beyond neighbours.** The far pairs do it and are a teleport: 1_132 of the 3_365 horizontal moves in the 60 ticks of the mercury pour were far ones (vertical: 1_893). No rate, no viscosity: honey would level as fast as water. The rest rule (655 against gravity's 3_276 a substep) means the projection cannot level a slope under a fifth of a cell a cell even with a sub-cell head.
7. **Stage 7's correction and stage 13b go** (13b on costs V5 9 scenes' rest). Decide R24 with them: it was 13b's partner and alone is the cause in 4.7; off, it trades late rests for strict sorting.
8. **The half-cell threshold stays the open cause** (4.6). No pair law reaches it; it lives in stages 3c, 8 and 9. 16b's K15 is the measured candidate and was not retried.

## 7. Motion against V0

Moving particles / top speed, mercury pour (water within a few percent; line `T` of `logs/V*/pour_*.log`):

| tick | V0 | V1 | V3 | V4 | V5 |
| --- | --- | --- | --- | --- | --- |
| 10 (120 live) | 120 / 599k | 110 / 357k | 115 / 599k | 115 / 599k | 114 / 599k |
| 30 (360) | 314 / 596k | 275 / 353k | 280 / 593k | 274 / 596k | 179 / 593k |
| 60 (720) | 623 / 593k | 650 / 360k | 655 / 593k | 614 / 593k | 274 / 589k |
| 65 | 613 / 599k | 599 / 71k | 522 / 593k | 514 / 593k | 133 / 589k |
| 70 | 608 / 162k | 512 / 63k | 416 / 24k | 402 / 13k | 210 / 8k |
| 75 | 604 / 253k | 427 / 83k | 35 / under 1k | 48 / under 1k | 0 |
| 80 | 603 / 230k | 318 / 49k | 0 | 0 | 0 |
| 100 | 470 / 39k | 212 / 54k | asleep | asleep | asleep |
| 200 | 377 / 88k | 128 / 52k | asleep from 76 | asleep from 76 | asleep from 74 |

- V1 (V2 alike): the stream falls by the stage, not by its velocity (4.2). A changed feel and a wrong one.
- V3, V4: under the stream the pool is as busy as V0's; the last of the stream lands at tick 68 and the pool is still 8 ticks later.
- V5: under the stream fewer than half as many particles move as in V0. The far pairs level the landing pile as it forms and zero what they move. Calm or dead is for a playtest.
- Fullest cell while pouring: V0 climbs to 5.24 by tick 60; V3 1.08; V4 and V5 1.00.
- Family (line `SERIES`): A1 has 133, 119, 120 moving at ticks 20, 25, 30 under V0; 60, 0, 0 under V3; 47, 0, 0 under V5. Ticks from stop to rest, minimum, median, maximum over the scenes at rest: V0 3, 46, 195 (11 scenes); V3 3, 11, 267 (53); V4 3, 10, 175 (58); V5 3, 10, 66 (57); V6 3, 36, 174 (54).
- Cost on the twin: not measured cleanly (up to 26 Godot processes shared the machine). V5's mercury pour took 181 s for 95 ticks, 21 of them asleep; V0 took 510 s for 200.

## 8. Integer scales

- Fill: a class's amount sum `>> 8`, 2^12 a cell. A cell of 32 cells or more is an assert (never met).
- Density: `density_q >> 6` (mercury 221_184, water 16_384, steam 9; the table's floor 131 gives 2).
- `grav2` of a pair is asserted under 2^62 at every evaluation. The largest met: 213_837_831_733_248 (2^47.6, the mercury pour on the 96 by 72 grid); 60_533_269_069_824 on the family.
- `comp`: `e^2` under 2^34; with the depth weight under 2^44.
- The shifts drop the low 8 bits of a fill and 6 of a density. The potential is still a function of the state alone, so strict descent still ends and the choice is deterministic.

## 9. What a GLSL version would need

- **Lists after advection, and after every phase that moved anything.** V5 is 14 phases a substep. 14 rebuilds a substep (count, prefix sum, scatter, sort of each run) is the plain road. The alternative, fixed slots a cell edited in place by the pair's thread, needs a bound on particles a cell that the solver does not have mid-tick.
- **One thread a pair, serial inside**: up to 32 passes, each over the pair's candidates (distinct (class, amount) keys for moves, their products for swaps, keys times classes for exchanges), each one potential of two cells. Loops need caps on particles read a cell and on classes (4, as `MERGE_SLOTS`).
- **Two-word arithmetic** for `grav2` (48 bits met, 62 allowed) and its compare, and for `comp` with the depth weight. `LiquidMath`'s 64-bit helpers are the precedent.
- **Reads outside the pair**: the obstacle mask, and for fit and no-flight this substep's stage 3 fields (`type`, `fill_all`, `dominant`), which no phase writes. **Writes**: the pair's own particles' position, velocity and carry words, and the changed flag by atomic OR. That is why the reversed walk hashes the same.
- **The far pairs** read up to 33 mask cells a pair.
- **Sleep**: all phases run every substep, so one quiet substep is still a fixed point.

## 10. The family by class (V0, V5)

| class | n | at rest | within 50 ticks | not over | flat | sorted strictly | every criterion, strict | with sorting to a particle |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| one-liquid fills | 11 | 9, 11 | 6, 11 | 11, 11 | 1, 11 | 11, 11 | 1, 11 | 1, 11 |
| step 1's two-liquid scenes | 11 | 1, 10 | 1, 10 | 3, 11 | 1, 10 | 4, 6 | 1, 4 | 1, 9 |
| generated pours of 3 and 6 cells (partial top layer) | 24 | 1, 24 | 0, 23 | 7, 24 | 0, 24 | 4, 18 | 0, 17 | 0, 23 |
| generated pours of 11 cells | 12 | 0, 12 | 0, 12 | 1, 12 | 0, 11 | 6, 7 | 0, 6 | 0, 11 |

The partial-top-layer class under the other variants: V3 20 at rest and 6 passing strictly; V4 24 and 14. All variants by class: `logs/V*/family_digest.txt`.

## 11. Every scene

The 58-row table (ticks from stop to rest and the failed criteria, V0 to V6, with V5's surface spread and move counts), copied from `logs/family_table.md`. Codes: R no rest, L later than 50 ticks, O a cell over a cell and a particle, S a cell a particle above would fit, F not flat, U unsorted by more than a particle, u unsorted within a particle, ok every criterion strictly. (`a3:4` and `gen:1:11:8:2` are one scene by construction.)

| scene | stop | V0 | V1 | V2 | V3 | V4 | V5 | V6 | V5 surface spread (p) | V5 moves h/v/exchanges |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fill:6/16 | 10 | 41 F | 9 ok | 9 ok | 17 ok | 17 ok | 17 ok | 17 ok | 0.25 | 313/115/37 |
| fill:7/16 | 10 | 30 ok | none R | none R | 49 ok | 49 ok | 46 ok | 46 ok | 0.33 | 366/150/43 |
| fill:8/16 | 10 | 15 F | 8 ok | 8 ok | 15 ok | 15 ok | 15 ok | 15 ok | 0.33 | 283/110/39 |
| fill:9/16 | 10 | 46 F | 9 ok | 9 ok | 10 ok | 10 ok | 11 ok | 11 ok | 0.67 | 254/204/0 |
| fill:10/16 | 10 | 46 F | 9 ok | 9 ok | 10 ok | 10 ok | 10 ok | 10 ok | 0.50 | 213/139/13 |
| fill:11/16 | 10 | none RF | 9 ok | 9 ok | 9 ok | 9 ok | 9 ok | 9 ok | 0.73 | 218/155/18 |
| fill:12/16 | 10 | 79 LF | 7 F | 7 F | 7 F | 7 F | 7 ok | 7 ok | 0.90 | 209/104/938 |
| fill:13/16 | 10 | 47 F | none RF | none RF | 7 ok | 7 ok | 7 ok | 7 ok | 0.77 | 191/86/1063 |
| fill:14/16 | 10 | none RF | none RF | none RF | 7 ok | 7 ok | 6 ok | 6 ok | 0.83 | 196/98/1186 |
| fill:15/16 | 10 | 102 LF | none R | none R | 7 ok | 7 ok | 6 ok | 6 ok | 0.21 | 190/91/960 |
| fill:16/16 | 10 | 182 LF | none R | none R | 11 F | 11 F | 13 ok | 13 ok | 0.42 | 288/212/354 |
| a1 | 13 | none ROSF | none RFU | none RFU | 11 u | 12 ok | 11 u | 13 u | 0.17 | 1007/522/419 |
| a3:0 | 13 | none ROSF | none RU | none RFU | 9 ok | 9 u | 10 u | 80 L | 0.17 | 1021/510/410 |
| a3:1 | 43 | none ROFU | none RFU | none RFU | 9 ok | 10 u | 11 ok | 42 ok | 0.25 | 5264/2729/3136 |
| a3:2 | 43 | none ROSFU | none RFU | none RFU | 9 u | 12 ok | 9 u | 62 L | 0.12 | 3357/1652/1744 |
| a3:3 | 19 | none ROSFU | none R | 166 LU | 7 u | 7 ok | 7 ok | 49 ok | 0.17 | 1081/586/464 |
| a3:4 | 25 | none ROSFU | 119 L | 56 LU | 11 u | 10 ok | 10 ok | 157 L | 0.50 | 1252/703/504 |
| a3:5 | 13 | none RSFU | none R | none Ru | none RF | 175 L | none R | 10 ok | 0.33 | 9585/4526/2656 |
| a5 | 19 | none ROSFU | none RFu | none RU | 7 Fu | 7 u | 8 u | 44 ok | 0.17 | 1567/787/588 |
| a6 | 130 | none ROSFU | none RFU | none RU | 11 u | 25 ok | 10 u | 30 u | 0.33 | 1143/609/642 |
| a7 | 10 | 3 ok | 3 ok | 3 ok | 3 ok | 3 ok | 3 ok | 3 ok | 0.00 | 0/0/0 |
| a8 | 41 | none RSF | 15 F | 12 Fu | 10 F | 10 F | 10 F | 10 F | 1.33 | 113/60/33 |
| gen:1:3:8:2 | 9 | none RSFU | none RU | none RU | 11 ok | 11 ok | 11 ok | 54 L | 0.33 | 531/272/208 |
| gen:1:3:8:4 | 15 | none ROSFU | none RU | none RFU | 12 ok | 10 ok | 11 ok | 46 ok | 0.33 | 2009/1092/669 |
| gen:1:3:11:2 | 9 | none RFu | none RU | none RU | 14 ok | 14 ok | 11 ok | 36 ok | 0.33 | 477/234/196 |
| gen:1:3:11:4 | 15 | none RSFu | none RFU | none RU | 12 u | 11 ok | 12 ok | 33 ok | 0.33 | 1878/963/520 |
| gen:1:3:13:2 | 9 | 195 LFu | none RU | 10 FU | 7 F | 7 F | 9 ok | 52 L | 0.33 | 387/222/166 |
| gen:1:3:13:4 | 15 | none RF | none Ru | none RFU | 8 F | 8 F | 8 ok | 38 ok | 0.33 | 888/438/240 |
| gen:1:6:8:2 | 15 | none ROSFU | none R | none RU | 14 u | 10 u | 9 ok | 41 ok | 0.17 | 1029/550/467 |
| gen:1:6:8:4 | 27 | none ROSFU | 129 L | none RFU | 11 ok | 12 u | 10 u | 40 ok | 0.08 | 3889/1865/1393 |
| gen:1:6:11:2 | 15 | none ROSFU | none RF | none RU | 20 u | 20 u | 12 u | 39 ok | 0.17 | 1043/505/388 |
| gen:1:6:11:4 | 27 | none RSF | 220 L | none RFU | 12 u | 11 ok | 9 ok | 30 ok | 0.17 | 3544/1664/1165 |
| gen:1:6:13:2 | 15 | none ROSFU | none R | none RU | 23 ok | 15 ok | 11 u | 173 L | 0.17 | 847/323/273 |
| gen:1:6:13:4 | 27 | none ROSFU | none Ru | none RFU | 16 ok | 16 ok | 10 u | 174 L | 0.08 | 1342/536/373 |
| gen:1:11:8:2 | 25 | none ROSFU | 119 L | 56 LU | 11 u | 10 ok | 10 ok | 157 L | 0.50 | 1252/703/504 |
| gen:1:11:8:4 | 47 | none ROSFU | none RF | none RFu | 10 u | 10 u | 9 ok | 171 LF | 0.67 | 4221/2146/1465 |
| gen:1:11:11:2 | 25 | none ROSFU | 63 L | 40 U | 11 u | 10 ok | 9 ok | 25 F | 1.00 | 1197/649/419 |
| gen:1:11:11:4 | 47 | none ROSF | none RF | 101 Lu | 9 u | 9 F | 9 u | 8 F | 0.58 | 3913/1924/1249 |
| gen:1:11:13:2 | 25 | none ROSF | none R | 32 U | 12 u | 12 ok | 9 ok | 79 LF | 0.33 | 1050/469/315 |
| gen:1:11:13:4 | 47 | none ROSF | none Ru | 76 Lu | 12 F | 9 ok | 9 F | 128 LF | 1.33 | 1731/813/443 |
| gen:2:3:8:2 | 9 | none ROSFU | none RFU | none RU | 10 Fu | 10 ok | 10 ok | 77 L | 0.33 | 657/362/290 |
| gen:2:3:8:4 | 15 | none ROSFU | none RFU | none RFU | 9 u | 9 ok | 9 ok | 30 ok | 0.50 | 2171/1140/743 |
| gen:2:3:11:2 | 9 | none ROSFU | none RFU | none RFU | 11 Fu | 11 ok | 11 ok | 40 ok | 0.33 | 834/407/351 |
| gen:2:3:11:4 | 15 | none ROSFU | none RU | none RFU | 10 Fu | 10 ok | 10 ok | 103 L | 0.67 | 1972/1154/735 |
| gen:2:3:13:2 | 9 | none ROSFU | none RU | none RU | 12 F | 11 ok | 11 ok | 66 L | 0.33 | 620/368/313 |
| gen:2:3:13:4 | 15 | none ROSFu | none RFU | none RFU | 11 Fu | 11 F | 12 ok | 62 L | 0.33 | 1796/1059/713 |
| gen:2:6:8:2 | 15 | none ROSFU | none RFU | none RFU | 267 Lu | 33 u | 66 L | 36 ok | 0.17 | 1491/755/592 |
| gen:2:6:8:4 | 27 | none ROSF | none RFu | none RFU | none Ru | 14 u | 46 ok | none Ru | 0.08 | 3743/1836/1462 |
| gen:2:6:11:2 | 15 | none ROSFU | none RFU | none RFU | none RFu | 12 ok | 10 ok | 20 ok | 0.33 | 1336/694/594 |
| gen:2:6:11:4 | 27 | none RSFU | none RFU | none RFU | none RU | 23 u | 12 ok | none R | 0.17 | 3390/1805/1315 |
| gen:2:6:13:2 | 15 | none ROSF | none RFU | none RFU | none Ru | 71 L | 9 u | none Ru | 0.17 | 1091/670/529 |
| gen:2:6:13:4 | 27 | none ROSFu | none RFu | none RFU | 33 Fu | 42 ok | 34 u | none R | 0.08 | 2876/1635/1234 |
| gen:2:11:8:2 | 25 | none ROSFU | none RFu | 137 LU | 13 Fu | 15 u | 7 u | 25 ok | 0.50 | 1684/878/602 |
| gen:2:11:8:4 | 47 | none ROSFU | none RFu | 80 LU | 8 Fu | 8 ok | 8 ok | 39 ok | 0.33 | 4043/2123/1522 |
| gen:2:11:11:2 | 25 | none ROSF | none RSFu | 79 LFU | 10 Fu | 9 F | 10 u | 29 ok | 0.67 | 1672/913/647 |
| gen:2:11:11:4 | 47 | none ROSF | none RFu | 117 LU | 8 Fu | 8 ok | 12 ok | 9 F | 1.00 | 3691/2036/1347 |
| gen:2:11:13:2 | 25 | none RSFU | none RFU | 107 Lu | 11 Fu | 10 ok | 12 u | 25 ok | 0.33 | 1414/898/589 |
| gen:2:11:13:4 | 47 | none ROSF | none RFu | 44 u | 10 Fu | 10 F | 7 u | 8 F | 0.75 | 3147/1893/1297 |

## 12. The playtest pours at the end (mercury; water alike)

Rows from the surface down, each open cell's fill in sixteenths (`+` over 15 sixteenths, `%` over a cell and a particle).

V0, tick 200, never asleep, 377 moving, the pit at 5.47 cells:
```
67 #############################                  48+123137 2         1############################
68 ################################888989c98cdd+d8%%%dd+%ebd7db889b8###############################
69 #####################################++f++++f+%3 7+f+e+%+e++####################################
70 ################################################%###############################################
```
V1, tick 200, never asleep, 128 moving:
```
67 #############################12111211   11111     1  111       1121 ############################
68 ################################fffff+ffffffffffffffff+ffffffff++###############################
69 #####################################ff%f%+%fff%f%%%++%f++%f####################################
70 ################################################+###############################################
```
V4, asleep from tick 76, the mound:
```
67 #############################            1112223322321              ############################
68 ################################cbccdeeef+fffffff++++ffeededcbbbb###############################
69 #####################################+fff+ffffffffffffffffff####################################
70 ################################################f###############################################
```
V5, asleep from tick 74:
```
67 #############################                 1                     ############################
68 ################################efeeeefefeeffffffeffefeefeeeeeeee###############################
69 #####################################f++ffffffffff+ffffff+ff####################################
70 ################################################f###############################################
```

## 13. Files (all under `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver/spike-1/`)

- `spike.diff`: the worktree against `1eb324e` (the stage, the switches, edits to seven twin files, 16b's probes as taken from its patch, and `spike_pour.gd`, `spike_measure.gd`, `spike_trace.gd`, with `c3.gd` extended).
- `logs/V0` to `logs/V6`: `pour_Mercury.log`, `pour_Water.log` (V0 to V5), `family_0.log` to `family_9.log`, `family_digest.txt`. `logs/family_table.md`: section 11.
- `logs/explore/e1` to `e5`, `extra`: the short-list runs each addition was chosen from. `logs/side_V5_*`: the two side checks. `logs/traces/`: the traces of section 4.
- `tools/run_family.sh`, `run_pours.sh`, `explore.sh`, `digest.py`.
- To rerun V5: `tools/run_pours.sh V5 SPIKE_SETTLE=1 SPIKE_CORR=0 SPIKE_BUOY=0 SPIKE_FIT=1 SPIKE_ZERO=1 SPIKE_XCH=1 SPIKE_NOFLIGHT=1 SPIKE_DEPTH=1 SPIKE_STRIDE=32`, and `run_family.sh` with the same switches.
- Worktree, left in place: `/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1`. The main repository's working tree is clean.
