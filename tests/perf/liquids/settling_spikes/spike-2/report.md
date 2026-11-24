# Spike 2: how the last half cell levels, A against D (THROWAWAY, 2026-11-23) — full report

> Saved by the controller on 2026-11-23 at the owner's instruction ("always persist all results, reports etc"), from the spike agent's hand-back (the harness refused the agent's own write of this file). The text is the agent's: its hand-back summary first, then the full report.

## Hand-back summary

`spike.diff` (57 files against `1eb324e`, nothing committed or pushed) and all logs are under `W/spike-2/`.

1. **Base (K15).** K15 as 16b built it is wrong on two liquids: it weighs the film above as the cell below, and two family scenes churn at 16k to 19k. I built a mass form and used it in both arms. Under the 655 rest rule either form leaves lone particles creeping at 20 times their push: family median rest 39 ticks (V4: 10). Alone it takes the playtest mound from 7.0 to 4.0 particles, no further, and the pours do not sleep in 200 ticks.
2. **Arm D winner, D5** (K15 mass form, push bound 64 on the horizontal axis, one-particle dead band, hysteresis 64/32). Pours: never asleep in 200 ticks after the stop, spread 2.8 and 3.8 particles (V5: asleep at 14, 1.8 and 1.9; V4: 7.0 and 7.9; V0: 61 and 68). Family: 53 of 58 at rest, 41 within 50 ticks, 47 flat, 28 passing strictly, 33 to a particle (V5: 57, 56, 56, 38, 54; V0: 11, 7, 2, 2, 2).
3. **Does D sleep exactly?** Where it sleeps, yes: 177 of 177 rested scenes over D's three runs held a fixed point for 24 substeps with the skip off. It does not always get there: 5 family scenes, both pours, and the built heap (flat in 15 to 201 ticks, never asleep in 400).
4. **Why D cannot have both.** A one-particle hole in a level surface pushes the row below by 28 to 132 a substep; liquid creeps toward it and the stage puts it back, for ever. A bound high enough to ignore that push leaves a slope. Films under half a cell and one-row pools do not flow at all. All five D forms are used, so I stopped as the brief says.
5. **Arm A winner, A2** (far pairs through connected liquid, paced by a viscosity credit, rest speed 1311). Pours asleep 46 and 70 ticks after the stop at 1.6 and 2.5 particles. Family: 56 at rest, 54 within 50, 51 flat, 35 strict, 47 to a particle. Sleep exact in 195 of 195. Heap asleep in 3, 4, 5, 8 ticks for mercury, water, acid, oil (12, 23, 30, 51 at an eighth of the pace); mercury stops at 2 particles at the faster pace.
6. **PV in place of the depth weight.** Better for A: family 58, 57, 53, 40, 52, pours asleep at 21 and 15 ticks. Mixed for D: family 53, 44, 47, 31, 35, but the pours end at 3.7 and 3.7.
7. **Bubbles.** They reach the atmosphere with amount and energy in every variant, but in one tick (V0: four): the stage lifts the gas a row a phase.
8. **Sand.** Fails in V4, V5, A and D alike; nothing erodes. The stage spreads the landing water so thin that no floor cell is FLUID while the stream runs, so the readback speed is 0 (V0: 84,508; critical: 64,210).
9. **Concerns.**
   - A1 as briefed (row below only) fails on the playtest vessel's stepped floor; A2's own-row gate, rest speed and pace constant are mine.
   - The stage floors fills by 2^8 and disagrees with the fit test: one particle falls and is lifted every substep (A's second unrested scene).
   - R24 on and off was run on the depth-weight forms only.
   - The machine was heavily loaded by other projects, so there are no timings. The unit suite and the GPU were not run.

---

Tree: `1eb324e` in spike 1's worktree (`scratchpad/spike1`), spike 1's patch in place, nothing committed, left in place. Every variant is a set of environment switches read by `src/liquids/liq_spike.gd`. With all switches off the laws in force are unchanged: the scenario probes reproduce the pinned hashes of scenarios 4 and 5, and V4 and V5 reproduce spike 1's figures.

## Verdict

**D.** Real flow does move the last half cell: the playtest mound falls from 7.0 particles (V4) to 2.8. It does not make it flat, and the form that sleeps on most scenes does not sleep on all.

- Where D reports asleep, it is a fixed point.
- It never rests the playtest pours (200 ticks watched), the built heap (400 ticks) or 5 of 58 family scenes.
- The cause is one mechanism (4.4): the surface is level only to within one particle, and the pressure under a one-particle hole pushes the row below for ever.
- Any bound that ignores that push leaves a slope of that size. Lowering the bound levels flatter and sleeps less: D1 at 131 reaches 0.93 particles with 59 particles moving for good.
- Films under half a cell and one-row pools have no pressure cell and do not flow under D.

**A.** Far moves through connected liquid at a viscosity pace rest the pools exactly asleep and near flat (1.6 and 2.5 particles in the pours; 51 to 53 of 58 family scenes flat).

- It is still a relocation of a particle by up to 32 cells, now waited for.
- The gate as briefed fails on a stepped floor.
- The stride grid leaves pair-stable states two particles apart.
- The pace constant is invented.

**Both.** Both keep stage 13b off, and both lose erosion entirely.

## 1. Summary

Particles in the pours are a twelfth of a cell; in the heap an eighth.

| | V0 | V4 | V5 | B2 | A | A + PV | D | D + PV |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pours asleep (of 2), ticks after the stop | 0 | 2: 16, 17 | 2: 14, 14 | 0 in 200 | 2: 46, 70 | 2: 21, 15 | 0 in 260 | 0 in 170 |
| pours: surface spread at the end, particles | 61, 68 | 7.0, 7.9 | 1.8, 1.9 | 4.0, 5.0 | 1.6, 2.5 | 1.9, 2.5 | 2.8, 3.8 | 3.7, 3.7 |
| pours: fullest cell | 5.47, 5.54 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| family: at rest, of 58 | 11 | 58 | 57 | 57 | 56 | 58 | 53 | 53 |
| family: at rest within 50 ticks | 7 | 56 | 56 | 34 | 54 | 57 | 41 | 44 |
| family: ticks to rest, least, median, most | 3, 46, 195 | 3, 10, 175 | 3, 10, 66 | 3, 39, 163 | 3, 10, 69 | 3, 10, 278 | 3, 17, 91 | 3, 17, 171 |
| family: no cell over a cell and a particle | 22 | 58 | 58 | 58 | 58 | 58 | 58 | 58 |
| family: no hole, no short cell | 16 | 58 | 58 | 58 | 58 | 58 | 57 | 56 |
| family: flat within a particle | 2 | 49 | 56 | 47 | 51 | 53 | 47 | 47 |
| family: sorted strictly | 25 | 47 | 42 | 51 | 45 | 46 | 46 | 50 |
| family: sorted to a particle | 30 | 58 | 58 | 58 | 58 | 58 | 57 | 57 |
| family: every criterion, strict | 2 | 36 | 38 | 27 | 35 | 40 | 28 | 31 |
| family: every criterion, sorting to a particle | 2 | 47 | 54 | 29 | 47 | 52 | 33 | 35 |
| eight outside scenes: at rest / flat / passing | 3 pass (spike 1) | 8 / 5 / 5 | 8 / 8 / 8 | 8 / 4 / 4 | 8 / 5 / 5 | 8 / 5 / 5 | 8 / 4 / 4 | 8 / 5 / 4 |
| fixed-point check on rested scenes | not run | not run | not run | 57 of 57 | 64 of 64 | 66 of 66 | 61 of 61 | 61 of 61 |
| bubble reaches the atmosphere | yes, 4 ticks | yes, 1 tick | yes, 1 tick | not run | yes, 1 tick | yes, 1 tick | yes, 1 tick | yes, 1 tick |
| sand washes | yes | no | no | not run | no | no | no | no |

B as 16b built K15: family 55 at rest, 39 within 50, 49 flat, 30 strict, 36 to a particle; mercury pour never asleep in 200 ticks at 3.8 particles, water asleep 132 ticks after the stop at 4.0. Books: 0 mismatches in every run.

## 2. What was run

- **Scenes as spike 1:** both playtest pours (60 ticks on, up to 260 run), the 58-scene family, the eight README scenes outside it, with the same measures and the same goal.
- **Fixed-point check (new).** Every scene at rest is run 24 more substeps with the skip off. It passes when no substep sets the changed flag and the state hash does not move. It is in `c3.gd`, `spike_pour.gd` and `spike_heap.gd`.
- **Scenarios 4 and 5** (`tests/probes/spike_scn.gd`): the scene and conditions lifted from `test_liquid_scenarios.gd`. The pinned replay figures are printed beside the run's, and the physical conditions are judged on their own. Under V0 both give the pinned hashes.
- **Viscosity scene** (`tests/probes/spike_heap.gd`). A 16 by 12 vessel with the registry's substances. The well, the floor row and row 8 are laid full at rest, eight particles of an eighth a cell. On row 7 sits a built heap of 8, 8, 7, 7, 6, 6, 5, 5, 4, 4, 4 particles: a staircase of one particle every two cells, spread 4 particles, every cell FLUID. Under V4 and B2 it is a fixed point at tick 2. The brief's other option, V4's own mound handed over at rest, is built into `spike_pour.gd` (`THEN=`) but was dropped: the 96 by 72 runs were too slow on the loaded machine.
- **Slack probe** (`tests/probes/spike_deep.gd`): a 16 by 40 vessel, 32 rows of water laid at rest, pressure from 0.
- **Reversed-order check:** `a1` and `gen:2:6:13:2`, 60 ticks each. Hashes are equal for A, A + PV, D and D + PV.
- **Stopped by hand,** each noted in its log: the pours of D5b, D5c, D5d, D5e, D5f, D5g and A2a; the scene lists of D5e, D5f, D5g and the no-horizontal-gravity variant; two K15 side runs. The no-horizontal-gravity pour was stopped at tick 11 by my mistake.

## 3. The base: K15

### 3.1 K15 as ported (`SPIKE_K15=1`)

The old hunks would not apply; I ported them by hand.

- **Stage 8** (`LiqJacobi.terms`): for a FLUID cell c whose neighbour above is an AIR cell inside the grid, the face's weight is `inv_rho[c] * 2^20 / theta` in place of `inv_rho[c]`.
- `theta = clamp(fill_all[c] - 2^19 + fill_all[above], 2^20 / 8, 2^20)`.
- **Stage 9** (`LiqGradient._loss`): the v face between that AIR cell and c uses the same weight.

### 3.2 What is wrong with it here

The film in the AIR cell above is counted at the density of the cell below. Half a cell of water over mercury loads the mercury row as half a cell of mercury, 13.5 times too much. Under an AIR water cell the mercury row is then at a far higher pressure than under a FLUID water cell beside it.

- Family under B: `gen:2:6:8:4` never rests (119 moving at 15,971) and `gen:2:6:11:4` never rests (126 at 18,837).
- V6 with this K15: `gen:2:6:8:2` never rests (149 moving at 25,159).

### 3.3 The mass form (`SPIKE_K15=2`, used in both arms)

- `M = mass[c] - rho[c] / 2 + mass[above]`, from stage 3c's words. This is the liquid above c's centre plane in density-cells, each part at its own weight.
- M is held at `rho[c] / floor` or more.
- The weight is `2^36 / M`. No upper cap.
- For one liquid it equals K15 to rounding.

Under B2 `gen:2:6:8:4` rests 22 ticks after the stop and passes; `gen:2:6:11:4` rests at 10.

### 3.4 What B answers

**Does K15 remove the half-cell flicker of 4.6? Mostly, and late.**

| scene set | before | with the mass form |
| --- | --- | --- |
| `fill:7/16` | V4 49 | 37 |
| `gen:2:6:8:2` | V4 33, V5 66 | B2 115 (B as built: 12) |
| V6's four unrested scenes | none | all rest, at 92, 57, 86 and 159 ticks |
| V3's four unrested six-cell pours | none | two rest (108, 129), two still do not; none of the six is flat (1.2 to 2.5 particles) |

**Does K15 alone level V4's mound? Part of the way.**

- Mercury: 7.0 to 4.0 particles (3.8 under B).
- Water: 7.9 to 5.0 (4.0 under B).
- The pours do not sleep in 200 ticks under B2. Under B, water sleeps at 132.
- The built heap (slope a sixteenth of a cell a cell, push 205) does not move at all.

### 3.5 The price: creepers

A lone particle under a steady push P settles at a speed of 20 P. The PIC share of the blend drags it toward a still grid by a twentieth a substep.

- A push of 33 or more, once the particle is over the rest speed, keeps it over 655 for good.
- Traced: `logs/traces/D3_gen-2-6-8-4_tick100.log`, particle 234 at 827 to 850 under a push of 46.
- B2's `fill:12/16`: one particle at 704 to 935 from tick 30 past tick 70.
- This is why B2's median rest is 39 ticks and only 34 scenes rest within 50.

## 4. Arm D

### 4.1 The forms, on a short list of nine scenes and the mercury pour

The nine scenes: `gen:2:6:8:4`, `fill:7/16`, `gen:2:6:8:2`, `fill:12/16`, `a1`, `a8`, `gen:2:3:13:4`, `fill:16/16`, `gen:1:11:13:4`. Every form is B2 plus the switches named. The pour column is at tick 160 unless said.

| form | law | at rest, of 9 | pour: moving / non-zero velocity | pour: spread |
| --- | --- | --- | --- | --- |
| B2 | none | 9 (4 late) | 5 / 5 | 4.03 |
| D1, 164 | rest speed 164 | 8 (6 late) | 35 / 46 | 1.69 |
| D1, 131 | rest speed 131 | 5 | 59 / 121 | 0.93 |
| D2 | push bound 64, both axes | 5 | 19 / 103 | 1.33 |
| D2, floor 1/64 | the same, K15's floor 1/64 | 6 | 46 / 175 | 1.23 |
| D3 | D2 at floor 1/64 plus the dead band | 6 | 0 / 16 | 2.01 |
| D4 | D3 with the bound read on x alone | 8 | 0 / 4 at about 130 (also at tick 200) | 2.78 |
| **D5** | D4 plus hysteresis 64 / 32 | **9** | 15 / 19; at tick 260: 6 / 8 | 2.77 |
| D5, rest 1311 | | 8 | stopped at tick 135 | 5.05 |
| D5, rest 1311, pressure x16, floor 1/128 | | 8 | stopped at tick 135 | 5.01 |
| D5, rest 1311, floor 1/32 | | 7 | stopped at tick 133 | 5.05 |
| D5, bound 32 | | first scene never rests | not run to the stop | |
| D5, bound 32, pressure x16 | | first two scenes never rest | not run to the stop | |
| D5, bound 16, pressure x16 | | 4 of 5 run | not run to the stop | |
| D5, no horizontal gravity in the stage | | 0 of 2 run | not run | |

No pour in this table is asleep. The fixed-point check held on every rested scene of D4 and D5.

### 4.2 The laws as built

**D1** (`SPIKE_REST=n`): stage 13's rest speed is n.

**D2** (`SPIKE_PUSH=b`):
- In stage 13 the push of a particle is, per axis, the sample of the new face field less the sample of stage 5's saved field. That is what gravity, the gradient and the viscosity did at its place.
- A particle slow in both axes (under 655) is zeroed only when both pushes are under b.

**D3** (`SPIKE_BAND=1`):
- A surface cell of row y is either a FLUID cell under an AIR cell (height: its fill plus the fill above) or an AIR cell seated on a wall, the floor or a FLUID cell (height: its fill).
- A u face between two surface cells of one row is closed when the heights differ by at most the least particle of the higher column's top. That is the least particle in the AIR cell above it when that holds one, else in the cell.
- Stage 8 skips a closed face as it skips a wall. Stage 9 gives it no loss. Its velocity is kept.
- The least particle of a cell is built once a substep after stage 2.
- D3 onward uses K15's floor at 1/64. At 1/8 the floor is itself a step of 409 at the threshold.

**D4** (`SPIKE_PUSH_X=1`):
- Only the horizontal push is read.
- A slow particle whose horizontal push is under the bound is zeroed in both axes.
- One whose push reaches the bound keeps its horizontal velocity and has its vertical one zeroed.
- Reason, from `D3_gen-2-6-8-4_tick100.log`: at rest the vertical pushes are 64 to 80 in cells holding both liquids and at K15's top faces. D3 keeps those particles moving for ever (14 moving at 144, never asleep).

**D5** (`SPIKE_HYST=1`):
- A particle whose stored horizontal velocity is 0 is started by a push of 64 or more.
- One already moving is kept by 32 or more.
- Reason, from `D3_gen-1-11-13-4_tick250.log`: a push of exactly 64 on two particles is kept one substep (velocity 63, pressure 1665 to 1667) and falls to 63 the next. A two-substep cycle with nothing moving and the flag set for ever.

**Winner, D5, to rerun:**
`SPIKE_SETTLE=1 SPIKE_CORR=0 SPIKE_BUOY=0 SPIKE_FIT=1 SPIKE_ZERO=1 SPIKE_XCH=1 SPIKE_NOFLIGHT=1 SPIKE_DEPTH=1 SPIKE_K15=2 SPIKE_K15_FLOOR=64 SPIKE_BAND=1 SPIKE_PUSH=64 SPIKE_PUSH_X=1 SPIKE_HYST=1`

### 4.3 The three risks, measured

**1. Hunting.**
- D1 at 131: four of nine scenes never rest, with 1 to 13 particles at 184 to 665 (and one churn). The pour holds 59 moving and 121 with a velocity at tick 160.
- D5 on the built heap (4.4).
- D5's pours: mercury 15 moving at tick 162 and 6 at tick 260; water 1 particle at about 760 from tick 185 to 260.

**2. Slack.** The slack probe, 32 rows of water, at ticks 29 to 59:

| | horizontal push on a resting particle | vertical |
| --- | --- | --- |
| K15 off | 26 | 111 to 114 |
| D5 | 42 to 59 | 233 to 249 |

- D5's horizontal slack is against a bound of 64. Scaled to a 72-row cauldron it would pass the bound.
- The pressure word at 16 times the scale (`SPIKE_PSCALE=16`, the stopping rule's quantum a sixteenth) is in the patch.
- A bound of 32 or 16 with the finer pressure did not rest the two-liquid scenes. In cells holding both liquids the horizontal pushes at rest are 37 to 40 and are not slack.
- Neither V4 nor D5 was asleep 60 ticks after the cold start: two particles stayed above the rest speed.
- In the family at rest, D's largest horizontal push on a particle is 61 to 63.

**3. Sleep exact.** Every scene D calls asleep is a fixed point: 61 of 61 for D, 61 of 61 with PV, 55 of 55 with R24 off.

### 4.4 Why D5 does not sleep (the mechanism, with substep traces)

**The built heap in water, `logs/traces/D_heap_Water_tick100.log`.** At tick 100 row 7 is level to within a particle. Cells hold 6 eighths except two at 5: the holes any 64 particles over 11 cells must leave.

- Under a hole the pressure is lower by one particle's head.
- In the full row below, four lone particles feel steady pushes of 28 to 53 sideways toward the hole columns and 60 to 65 upward under them. They creep at 850 to 1,340.
- At tick 101 substep 0, particle 58 crosses from (12,8) into (13,8), the full cell under a hole. The stage moves it back and zeroes it.
- Its push at rest is now 132. It is started again, crosses at substep 4, and is moved back again. Particles 138 and 143 do the same every two to four substeps.

The hole cannot be filled. The push it makes is above any bound low enough to level a slope: an eighth-cell hole is 409 at the surface and 28 to 132 a row down.

**One-substep cycles.** `logs/traces/D_gen-1-6-11-4_tick250.log`: one particle under a push of 148 crosses a face and is returned by the stage every substep. Three family scenes end this way.

**Half-cell churn.** `logs/traces/D_gen-2-6-13-4_tick150.log`: with the rest rule relaxed, the half-cell alternation of spike 1's 4.6 churns again in two of the six-cell pours on two mercury rows (130 moving at 11,077). B2 rests both.

**Without the band.** `logs/traces/D2f_gen-2-6-8-4_tick100.log`: full churn, 114 to 143 moving at up to 9,444.

**The trade.**
- A bound b leaves a slope of b / 3276 cells a cell: 2 percent at 64, 1 percent at the keeping bound of 32. Over the playtest pool's 16-cell half width that is 1.9 to 3.75 particles. D5 ends at 2.77.
- A bound high enough to ignore a one-particle hole scales with the particle and leaves a slope of about that size.

### 4.5 What D does not move at all

- **Films.** An AIR cell has no pressure. A film under half a cell on a floor or on a heavier liquid is levelled only by the stage's neighbour pairs. Examples: `gen:2:3:13:2` rests at 6.0 particles and `gen:1:3:13:2` at 5.0 (V4: flat and 1 scene not).
- **One-row pools.** Every lateral face is a surface face and is closed within a particle, so the staircase stays: `fill:12/16` 1.78, `fill:16/16` 1.89.
- **With the stage's horizontal gravity term off** (flow alone levels): neither scene run comes to rest. `gen:2:6:8:4` has 150 moving at 10,407 and 3.2 particles; `fill:7/16` has 12 moving and 2.7 particles.

## 5. Arm A

### 5.1 The laws as built

**Connected** (`SPIKE_CONN=1`, as briefed). A far pair (x, x + d) of row y is run only when every cell of row y + 1 from x to x + d is FLUID by stage 3c's type of this substep. My choice between the two the brief allowed: the type, not the fit test.

**`SPIKE_CONN=2`.** The pair also runs when every cell strictly between the two in row y itself is FLUID.

**Viscosity credit** (`SPIKE_VISC=n`):
- When a far pair of stride d has chosen its best candidate, the chosen particle earns `max(1, 2^16 * n / (d * viscosity_q))` in its word `W_RESERVED_0`.
- Under 2^16 the pair makes no move this phase. The word is stored and the changed flag is set by hand, so a pool with a move pending is awake.
- At 2^16 the credit is spent and the move is made.
- n is 104,858, a tenth of FRAC_ONE.
- Mercury at stride 2 earns 21,845 a phase. Oil at stride 32 earns 292.

### 5.2 The two variants and their sub-runs (same nine scenes and pour)

| variant | at rest, of 9 | flat | pour |
| --- | --- | --- | --- |
| **A1**: row below only, plus credit | 9 (3 late) | 6 | not asleep at tick 160, 3.69 particles |
| A1, gate only | 9 (3 late) | 7 | not asleep, 3.54 |
| A1, credit only | 9 (5 late) | 7 | asleep 83 ticks after the stop, 2.53 |
| A2, both rows, plus credit | 9 (3 late) | 8 | 2 creepers at tick 126, 2.60 |
| **A2**: the same plus rest speed 1311 | 9 (1 late) | 7 | asleep 46 ticks after the stop, 1.62 |

- **Why A1 fails on the pour.** The playtest vessel's row 68 is 33 cells wide over a row 69 of 23. The five cells at each end stand on a ledge, so no far pair reaches them through the row below.
- **Why the rest speed.** K15's creepers (3.5). 1311 is 20 times a push of 65.

**Winner, A2, to rerun:**
`SPIKE_SETTLE=1 SPIKE_CORR=0 SPIKE_BUOY=0 SPIKE_FIT=1 SPIKE_ZERO=1 SPIKE_XCH=1 SPIKE_NOFLIGHT=1 SPIKE_DEPTH=1 SPIKE_K15=2 SPIKE_STRIDE=32 SPIKE_CONN=2 SPIKE_VISC=104858 SPIKE_REST=1311`

### 5.3 What A still gets wrong

- **Flat in 51 of 58** (V5: 56). The gates keep the far pairs off films over a row that is not FLUID. Not flat: `gen:1:3:13:2` and `gen:1:3:13:4` at 2.0; `fill:16/16` 1.71; `a8` 1.33; three full-row pours at 1.17 to 1.33; the water pour at 2.54.
- **Two scenes never rest.**
  - `a3:5` is R24's majority weight, as under V5.
  - `gen:1:11:11:4` is a base flaw, traced in `logs/traces/A_gen-1-11-11-4_tick250.log` and `..._cell.log`. A cell holds 1,026,730 and the particle above holds 21,846, a cell exactly. By the fit test the particle fits, so it falls. The stage floors each fill by 2^8 before its potential: 4096 becomes 4010 + 85, one unit lost, which reads as a descent. So the stage lifts the particle back, every substep.
- **A pair-stable state two particles apart.** The mercury heap rests at tick 3 with 7 eighths at x = 3 and 5 eighths at x = 8, 9 and 13. None of those is a power of two away on the stride grid.
- **The teleport is still there:** 577 of the 3,080 horizontal moves in the mercury pour's 60 ticks were far ones (V5: 1,132 of 3,365).

## 6. Both winners

### 6.1 Pressure-volume work in place of the depth weight (`SPIKE_PV=1`)

`comp = e^2 + e * max(0, p_c)`, p_c being stage 8's pressure at the cell.

**A: PV is better, keep it.**
- Family: 58 at rest (56), 57 within 50 (54), 53 flat (51), 40 strict (35), 52 to a particle (47).
- Pours asleep 21 and 15 ticks after the stop (46 and 70), at 1.85 and 2.54 particles (1.62 and 2.54).
- Both of A's unrested scenes rest; `a3:5` late, at 278 ticks.

**D: mixed.**
- Family slightly better: 44 within 50 (41), 31 strict (28), 35 to a particle (33).
- All five unrested scenes are now churns in the six-cell pours on two mercury rows.
- Pours end at 3.70 and 3.69 particles (2.77 and 3.79), not asleep at tick 170.
- The heap does sleep in three of four liquids (6.4).

I did not trace why it is better beyond the figures. Under a ceiling it is untested: no scene has one.

### 6.2 R24 on and off (`SPIKE_OWN=1`)

Run on the depth-weight forms; family only.

| | at rest | within 50 | flat | sorted strictly | strict pass | pass to a particle |
| --- | --- | --- | --- | --- | --- | --- |
| A, R24 on | 56 | 54 | 51 | 45 | 35 | 47 |
| A, R24 off | 57 | 48 | 51 | 54 | 40 | 42 |
| D, R24 on | 53 | 41 | 47 | 46 | 28 | 33 |
| D, R24 off | 47 | 27 | 46 | 53 | 19 | 22 |

As in spike 1, off trades late rests for strict sorting. For D it also costs six scenes' rest.

### 6.3 Bubbles and sediment (stage 13b off in both arms)

**Bubble.** The physical conditions hold under V4, V5, A and D: credited once in the air row over the pool with 131,072 and 179, no gas left, books closed.

- It is seen in the well at tick 3 and credited at tick 4. V0 shows it in the well for three ticks, then the floor cell, credited at tick 7.
- The stage's vertical pairs pass the gas up a row a phase, because the well is over a cell and gas is the cheapest particle to raise.
- With PV it leaves one or two columns to the side: (9,8) under D, (10,8) under A.
- To rise at a pace, the stage would need gas kept out of its moves, or a credit as A's.

**Sand.** Fails under V4, V5, A and D: no erosion request at all, sand untouched, eroded 0 (V0: 47,518).

- Traced in `logs/traces/*_wash_landing_row.log`. The erosion law reads the readback's velocity, the mean of a cell's face velocities, and faces carry velocity only beside a FLUID cell.
- Under V0 the landing cell (9,9) reaches half a cell at tick 6 and reads 84,508. The critical speed is 64,210.
- Under V5 and D the stage spreads the water along the floor row as it lands (0 to 11 twenty-fourths a cell), so no floor cell is FLUID until the stream stops at tick 10.
- Landing speeds: 0 through the pour under V5, 25,605 at tick 10 under D, 63,624 under V4, 1,084 under A.
- The stage would need the bridge's velocity of a cell that is not FLUID to come from its particles, or to hand over the flow it carries. Neither was built.

### 6.4 Viscosity (the built heap; ticks to flat, ticks to asleep)

| liquid (viscosity) | V4, B2 | V5 | A | A at an eighth of the pace | A + PV | D | D + PV |
| --- | --- | --- | --- | --- | --- | --- | --- |
| mercury (0.15) | never, 2 | 1, 2 | never (2.00 particles), 3 | 11, 12 | never (2.00), 3 | 15, never in 400 | 33, never in 300 |
| water (0.30) | never, 2 | 1, 2 | 3, 4 | 22, 23 | 3, 4 | 38, never | 25, 148 |
| acid (0.40) | never, 2 | 1, 2 | 4, 5 | 29, 30 | 4, 5 | 201, never | 68, 238 |
| oil (0.70) | never, 2 | 1, 2 | 7, 8 | 50, 51 | 7, 8 | never (2.00), never | 66, 88 |

- **A** orders the liquids by its credit. At an eighth of the pace (`SPIKE_VISC=13107`) the times are in the ratio of the viscosities.
- **D** orders them by stage 11's own viscosity and takes 15 to over 400 ticks.
- **V5** is blind to viscosity.

### 6.5 Frames

The pool's rows 64 to 70 every tick from the stop, mercury pour.

| file | frames | covers |
| --- | --- | --- |
| `logs/frames_V5.txt` | 17 | asleep at 14 |
| `logs/frames_A.txt` | 49 | asleep at 46 |
| `logs/frames_D.txt` | 61 | 60 ticks, not asleep |
| `logs/frames_A_pv.txt` | 24 | |
| `logs/frames_D_pv.txt` | 61 | |

### 6.6 Motion, mercury pour (moving particles / top speed / surface spread in particles)

| tick | V0 | V4 | V5 | B2 | A | D |
| --- | --- | --- | --- | --- | --- | --- |
| 10 | 120 / 600k / 33 | 115 / 600k / 37 | 114 / 600k / 37 | 115 / 600k / 37 | 114 / 600k / 37 | 115 / 600k / 37 |
| 30 | 314 / 596k / 94 | 274 / 596k / 48 | 179 / 593k / 43 | 254 / 596k / 47 | 180 / 593k / 44 | 252 / 596k / 48 |
| 60 | 623 / 593k / 126 | 614 / 593k / 43 | 274 / 590k / 38 | 473 / 593k / 44 | 196 / 590k / 38 | 583 / 590k / 43 |
| 65 | 613 / 600k / 95 | 514 / 593k / 20 | 133 / 590k / 11 | 468 / 593k / 22 | 115 / 590k / 13 | 575 / 593k / 19 |
| 70 | 608 / 163k / 85 | 402 / 14k / 7.0 | 210 / 8.9k / 1.8 | 388 / 19k / 8.0 | 174 / 13k / 2.5 | 472 / 17k / 6.0 |
| 75 | 604 / 254k / 68 | 48 / 930 / 7.0 | 0 / 0 / 1.8 | 220 / 4.2k / 6.0 | 9 / 3.5k / 1.6 | 358 / 4.7k / 4.0 |
| 80 | 603 / 231k / 87 | asleep from 76 | asleep from 74 | 150 / 2.7k / 5.6 | 2 / 1.8k / 1.6 | 257 / 4.4k / 3.9 |
| 100 | 470 / 40k / 67 | | | 39 / 2.1k / 4.0 | 1 / 1.5k / 1.6 | 52 / 3.8k / 3.6 |
| 130 | 377 / 82k / 64 | | | 14 / 1.5k / 4.0 | asleep from 106 | 31 / 1.9k / 2.8 |
| 160 | 394 / 137k / 63 | | | 5 / 1.3k / 4.0 | | 15 / 1.4k / 2.8 |
| 200 | 377 / 88k / 61 | | | 1 / 825 / 4.0 | | 10 / 1.1k / 2.8 |
| 260 | | | | | | 6 / 1.2k / 2.8 |

- **Under the stream:** D is as busy as V0 and V4 (583 moving at tick 60). A is calmer than V5 (196 against 274).
- **After the stop:** D shows a pool creeping for the whole of the 200 ticks watched. A shows one or two particles drifting for 30 ticks, then stillness.
- Timings were not taken. The machine ran at a load of 20 to 130 from other projects throughout.

## 7. Integer scales of what is new

- **K15, mass form.** M is in density_q times cells, a word: at most about 2^20 for water, 14.2 million for mercury. The weight is 2^36 / M, at most the floor's divisor times inv_rho.
  - At a floor of 1/64: water 4,194,304, mercury 310,656.
  - A steam-majority cell would pass a word at 1/64 (7.0e9) and holds at 1/8 (874 million).
  - Stage 8's bound on the sum of four weights has to be restated.
- **Push bound.** Velocity quanta. 64 is gravity over 51, a slope of one cell in 51. Keeping bound 32. Rest speed 1311 is POS_ONE / 50.
- **Dead band.** Heights and particle amounts, both in FRAC_ONE; a compare.
- **Credit.** 2^16 in `W_RESERVED_0`, a word the hash covers. Increments from 292 to 21,845 with the registry's liquids.
- **Pressure-volume term.** e is under 2^17 (2^12 a cell). p is a word clamped at 0. The product is under 2^48, asserted under 2^62. The largest pressure met is 103,044 (32 rows of water).
- **Pressure at 16 times the scale.** 72 rows of mercury would be 51 million, inside a word.
- **Largest gravity potential met:** 213,837,831,733,248, as in spike 1.

## 8. What a GLSL version would need

- **K15.** One two-word division a FLUID cell under an AIR cell, once a substep after stage 3c, kept as a field that stages 8 and 9 read. `udiv64_32` is the precedent.
- **D's rest rule.** Stage 13 already holds both samples and the stored velocity. Three compares, no new buffer.
- **Dead band.**
  - A per-cell least particle amount: one more accumulator in stage 2's pass, or an atomic minimum.
  - A face mask built once a substep from four cells' fill and type. Stage 8 would otherwise evaluate the predicate in each of its 40 sweeps.
- **A's gates.**
  - The types do not change during the stage, so a per-row prefix count of FLUID cells built once a substep turns the scan of up to 66 cells a pair into two reads.
  - The credit is a word of the pair's own particle, so writes stay disjoint and the reversed walk still hashes the same (checked).
  - The flag is set by atomic OR.
- **Pressure-volume term.** Two reads of stage 8's field, which no phase writes.
- **Sleep.** Unchanged in both arms: one quiet substep is a fixed point.

## 9. What the design would have to say

1. **K15 in the mass form,** with its floor and the weight bound; and that under it the rest rule must zero below 20 times the largest push it ignores, or lone particles creep.
2. **If D:**
   - Pools level to a slope, not flat, and the bound that sets the slope.
   - Sleep is not promised while a surface holds particles as large as an eighth of a cell: either the bound grows with the particle and the slope with it, or such pools never sleep.
   - Films and one-row pools need a pressure of their own.
3. **If A:**
   - The strides, the gate by either row, the credit law with its constant and its word, the rest speed.
   - The stride grid leaves states two particles apart.
   - It is a relocation at a pace, not a flow. The frames show what that looks like.
4. **Either way:** the stage's fill must be exact or share the fit test's arithmetic. The 2^8 floor makes a cycle.
5. **Either way:** erosion and bubbles need their own answer with stage 13b off.
6. **Pressure-volume work** in place of the depth weight for A. For D the family and the pours disagree.

## 10. The family by class

Each cell is: at rest / within 50 ticks / flat / every criterion strict / every criterion with sorting to a particle.

| class | n | V0 | V5 | A | A + PV | D | D + PV |
| --- | --- | --- | --- | --- | --- | --- | --- |
| one-liquid fills | 11 | 9 / 6 / 1 / 1 / 1 | 11 / 11 / 11 / 11 / 11 | 11 / 11 / 10 / 10 / 10 | 11 / 11 / 11 / 11 / 11 | 11 / 11 / 8 / 8 / 8 | 11 / 11 / 8 / 8 / 8 |
| step 1's two-liquid scenes | 11 | 1 / 1 / 1 / 1 / 1 | 10 / 10 / 10 / 4 / 9 | 10 / 8 / 10 / 4 / 7 | 11 / 10 / 10 / 5 / 9 | 11 / 10 / 11 / 8 / 10 | 11 / 10 / 11 / 8 / 10 |
| generated pours of 3 and 6 cells | 24 | 1 / 0 / 0 / 0 / 0 | 24 / 23 / 24 / 17 / 23 | 24 / 24 / 22 / 18 / 22 | 24 / 24 / 22 / 19 / 22 | 21 / 14 / 17 / 9 / 10 | 19 / 15 / 16 / 10 / 10 |
| generated pours of 11 cells | 12 | 0 / 0 / 0 / 0 / 0 | 12 / 12 / 11 / 6 / 11 | 11 / 11 / 9 / 3 / 8 | 12 / 12 / 10 / 5 / 10 | 10 / 6 / 11 / 3 / 5 | 12 / 8 / 12 / 5 / 7 |

Every scene, for V0, V4, V5, B, B2, A, A + PV, A with R24 off, D, D + PV and D with R24 off, is in `logs/family_table.md`.

## 11. Files

All under `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver/spike-2/`.

- `spike.diff`: the worktree against `1eb324e`, untracked files included. It is spike 1's patch plus:
  - the K15 port and its mass form;
  - the rest-rule switches, the dead band, the pressure scale;
  - the far pairs' gates and credit, the pressure-volume term;
  - the probes `spike_scn.gd`, `spike_heap.gd`, `spike_deep.gd`, `spike_cell.gd`;
  - the frames, the fixed-point check and the traces' additions.
- `logs/`:
  - `V4`, `V5`, `B`, `B2`, `A`, `A_pv`, `A_own`, `D`, `D_pv`, `D_own`: pours, family, the eight outside scenes, digests.
  - `explore/x1` to `x4`, `a1`, `a2`, `k15`: the short-list runs.
  - `traces/`, `deep/`, `scn/`, `visc/`, `reverse/`.
  - `frames_*.txt`, `family_table.md`.
- `tools/`: `run_all.sh`, `run_family.sh`, `run_pours.sh`, `run_scn.sh`, `run_visc.sh`, `run_reverse.sh`, `explore.sh`, `digest.py`, `table.py`, `variants.sh` (the switch sets).
- Worktree, left in place: `/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1`. Its index holds intent-to-add entries from making the patch; there is no commit.
- The main repository is clean at `1eb324e`.
