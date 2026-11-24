# Spike 3: level by sharing amount, with real flow (THROWAWAY, 2026-11-23): full report

> Saved by the controller on 2026-11-23 under the owner's standing instruction ("always persist all results, reports etc"), from the spike agent's hand-back (the harness refused the agent's own write of this file). The text is the agent's: its hand-back summary first, then the full report.

## Hand-back summary

**Winner W** = C without K15, plus shares both ways, exchange shares, remainder rule, dead band 256 q, viscosity pace, a quiet-pair gate, gas out of the stage with 13b for gas alone. Logs are in `logs/WP`; `logs/W` is the same set before a pace fault of mine was mended (WU, unpaced in effect).

- `spike.diff`, `logs/` and `tools/` are in `W/spike-3/`. No commits, main tree clean.
- **Sleep is exact.** Every rested scene and pour passes the fixed-point check; at rest the largest push on a particle is (0, 1), against (156, 331) under A2 + PV. Books with energy and solutes closed in every run; 0 evaluations reached 2^62; reversed walk equal on two scenes.
- **Family of 58:** at rest 57 (A2 + PV 58, V0 11), within 50 ticks 50 (57, 7), median 32 ticks (10, 46). Surface within a 64th of a cell in 59 of 66 scenes; without shares (C) 6 of 66.
- **Mercury pour:** asleep 38 ticks after the stop (A2 + PV 21, V0 never), ending 14 163 q off level, 0.014 of a cell (A2 + PV 1.85 particles, about 0.15 of a cell).
- **Water pour, at its real half pace:** flat within a particle after 46 ticks, asleep only after 112 (A2 + PV 15), ending 15 200 q off.
- **Why so slow:** neighbour-only sharing is a diffusion, so the wait grows with width squared over the pace. Dead band 1024 q gives 20 and 30 ticks at a twentieth and a thirtieth of a cell.
- **Viscosity heap, flat / asleep in ticks:** mercury 2 / 7, water 4 / 17, acid 5 / 24, oil 10 / 44. No particle moves; it is shares alone.
- **Size drift:** live count 11 939 against V5's 11 382. Particles reach half a cell (26 of 66 scenes hold one over a quarter). 762 are under a 64th (6 %), down to 128 q, mostly slivers of film over full cells. No rule built for it.
- **Sorting:** strict in 21 of 58 (A2 + PV 46); the worst column's unsorted amount is within a 64th of a cell in 63 of 66.
- **Sand passes:** landing speed 85 248 (V0 84 508), eroded 40 590 q, all powder from tick 17 as V0. K15's mass form alone, on the tree with no settle stage, fails it (41 309), and with shares the pool rests without K15, so the winner drops it. The brief's first fix (still particles only) was not enough and stopped the stage sorting.
- **Bubble passes at V0's pace:** credited at tick 7 through V0's cells; gas had to leave the stage entirely, compression candidates included.

**Concerns**

1. The paced tail on wide pools is the owner's trade: flatness or pace against time to sleep.
2. W does not rest `a3:5` or `lay:4:m` (R24 scenes; WU rests both), and 7 family scenes rest late (57 to 216 ticks).
3. The splash is real again: 638 of 750 moving at tick 60 (V0 623 of 720), and 20 of 58 scenes end with drops on ledges.
4. S2 and the short-list S3 and S4 ran with the pace fault; the S3 and S4 full families were stopped, so only W has properly paced figures.
5. The 2^62 bound is counted, not proven.

---

Tree: `1eb324e` in the detached worktree spikes 1 and 2 left (`scratchpad/spike1`), nothing committed, left in place. Patch: `spike.diff` (every variant is a set of environment switches read by `src/liquids/liq_spike.gd`). Logs: `logs/`. Runners and digests: `tools/` (`variants.sh` holds the switch sets).

Names. **V0** the tree, **V5** spike 1's best, **A2 + PV** spike 2's comparison (all three from their logs, not rerun). **C** the brief's base. **S1** to **S4** the share variants. **W** the winner (log directory `logs/WP`). **WU** the winner as first run, with the pace inert by a fault of mine found late (log directory `logs/W`; section 4.6): it is the winner unpaced. Amounts are in quanta, q: 1 048 576 q a cell, 131 072 q the spawn amount, 16 384 q a 64th.

## 0. Verdict

Sharing does what the brief hoped, with two reservations and one surprise.

- **It rests flat and exactly asleep.** With shares in both directions the family rests in 57 (W) or 58 (WU) of 58 scenes. Every rested scene passes the fixed-point check (24 substeps with the skip off: no flag, hash equal). The surface ends within a 64th of a cell in 59 of 66 scenes (family and the eight outside), against 6 of 66 without shares (C). Both pours sleep under WU, 38 and 42 ticks after the stop, ending 14 163 q and 15 224 q off level (A2 + PV: 21 and 15 ticks, 1.85 and 2.54 particles, about 0.15 and 0.2 of a cell). Books closed in every run; no evaluation reached 2^62.
- **Reservation 1, the pace.** Neighbour-only sharing is a diffusion: the time to level grows with the square of the pool's width and inversely with the pace. A 33-cell pool with the share unpaced has a time constant of about 9.5 ticks (theory for pair averaging: 8.7). Level to the last quantum took 87 ticks after the stop. A dead band of 256 q cuts that to 19 to 42. With water at its real half pace (W) the water pour is flat within a particle 46 ticks after the stop and asleep 112 ticks after it. Small pools do not feel it (family median 32 ticks; the heap: 7, 17, 24, 44 ticks to asleep).
- **Reservation 2, strict sorting and sizes.** Shares make amounts irregular, so whole-particle swaps stop fitting: strict sorting falls from 50 scenes (C) to 15 (S1). Exchange shares bring the unsorted amount under a 64th of a cell in 63 of 66 scenes, but only 21 of 58 are strict. Sizes drift: particles up to half a cell, 762 under a 64th over the 66 scenes (6 %), down to 128 q.
- **The surprise: K15 is what stops the sand, and it is not needed.** K15's mass form alone, on the tree with no settle stage, fails scenario 5 (landing speed 41 309 against the 64 210 needed). With shares the pool rests without K15; without it the sand washes and the bubble rises at V0's pace, once the stage leaves a splashing pair alone and gas is out of the stage.

What the design would have to say is in section 9.

## 1. Summary

| | V0 | V5 | A2 + PV | C | S1 | S2 | WU | W |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| family: at rest, of 58 | 11 | 57 | 58 | 57 | 58 | 58 | 58 | 57 |
| family: at rest within 50 ticks of the stop | 7 | 56 | 57 | 47 | 53 | 49 | 51 | 50 |
| family: ticks from stop to rest, least, median, most | 3, 46, 195 | 3, 10, 66 | 3, 10, 278 | 3, 17, 103 | 3, 17, 92 | 3, 17, 105 | 3, 25, 121 | 3, 32, 216 |
| family: no cell over a cell and a particle | 22 | 58 | 58 | 58 | 58 | 58 | 58 | 58 |
| family: no hole, no cell a particle above would fit | 16 | 58 | 58 | 58 | 58 | 58 | 58 | 57 |
| family: surface flat within a particle | 2 | 56 | 53 | 50 | 51 | 53 | 57 | 56 |
| family: heavier under lighter in every column, strictly | 25 | 42 | 46 | 50 | 15 | 13 | 23 | 21 |
| family: the same to within one particle | 30 | 58 | 58 | 56 | 51 | 50 | 43 | 53 |
| family: every criterion, strict sorting | 2 | 38 | 40 | 36 | 14 | 13 | 22 | 19 |
| family: every criterion, sorting to within a particle | 2 | 54 | 52 | 42 | 42 | 40 | 39 | 46 |
| eight scenes outside: at rest / flat / every criterion | not run | 8 / 8 / 8 | 8 / 5 / 5 | 8 / 4 / 4 | 8 / 8 / 8 | 8 / 8 / 8 | 8 / 8 / 8 | 7 / 8 / 7 |

By class (at rest / within 50 ticks / flat / every criterion strict / with sorting to a particle):

| class | n | V0 | V5 | A2 + PV | C | S1 | S2 | WU | W |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| generated pours, 11 cells | 12 | 0/0/0/0/0 | 12/12/11/6/11 | 12/12/10/5/10 | 12/7/10/6/6 | 12/8/5/0/2 | 12/8/7/0/4 | 12/12/12/3/6 | 12/12/12/0/11 |
| generated pours, 3 and 6 cells | 24 | 1/0/0/0/0 | 24/23/24/17/23 | 24/24/22/19/22 | 24/24/22/19/22 | 24/24/24/2/20 | 24/20/24/1/16 | 24/18/24/4/14 | 24/19/24/5/18 |
| one-liquid fills | 11 | 9/6/1/1/1 | 11/11/11/11/11 | 11/11/11/11/11 | 11/7/8/5/5 | 11/11/11/11/11 | 11/11/11/11/11 | 11/11/11/11/11 | 11/11/11/11/11 |
| step 1's two-liquid scenes | 11 | 1/1/1/1/1 | 10/10/10/4/9 | 11/10/10/5/9 | 10/9/10/6/9 | 11/10/11/1/9 | 11/10/11/1/9 | 11/10/10/4/8 | 10/8/9/3/6 |

Measures in quanta, family and the eight outside together (66 scenes):

| | C | S1 | S2 | WU | W |
| --- | --- | --- | --- | --- | --- |
| surface spread at the end within 64 q | 5 | 15 | 19 | 4 | 4 |
| within 1024 q | 5 | 20 | 27 | 6 | 4 |
| within a 64th of a cell | 6 | 38 | 45 | 63 | 59 |
| within an eighth of a cell | 55 | 61 | 66 | 66 | 65 |
| largest surface spread, q | 1 048 576 | 204 243 | 102 394 | 79 099 | 1 068 305 (`a3:5`, awake) |
| unsorted amount of the worst column: none | 58 | 23 | 21 | 31 | 28 |
| within a 64th of a cell | 58 | 24 | 21 | 62 | 63 |
| within an eighth of a cell | 65 | 47 | 37 | 66 | 65 |
| largest unsorted amount, q | 262 144 | 1 116 571 | 1 475 819 | 25 000 | 333 020 (`a3:5`) |
| fixed-point check failed / evaluations past 2^62 / books bad | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |

Pours (60 ticks on):

| | V0 | V5 | A2 + PV | C | S1 | WU | W | W, dead band 1024 q |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| mercury: asleep, ticks after the stop | never (200 watched) | 14 | 21 | not in 61 watched | not in 62 watched | 38 | 38 | 20 |
| water: asleep, ticks after the stop | never | 14 | 15 | not in 62 | not in 63 | 42 | 112 | 30 |
| mercury: flat within a particle, ticks after the stop | never | at rest | never | never | never | 14 | 14 | 13 |
| water: flat within a particle, ticks after the stop | never | at rest | never | never | never | 14 | 46 | 19 |
| mercury: surface spread at the end | 61 p | 1.8 p | 1.85 p | 5.99 p (483 386 q) | 1.03 p (95 199 q), one particle creeping | 14 163 q | 14 163 q | 51 672 q |
| water: surface spread at the end | 68 p | 1.9 p | 2.54 p | 5.00 p (403 291 q) | 1.01 p (105 385 q) | 15 224 q | 15 200 q | 33 028 q |
| fixed point at rest, largest push on a particle | - | ok | ok (156, 331) | - | - | ok (0, 1), (2, 4) | ok (0, 1), (2, 5) | ok (0, 1), (2, 3) |
| mercury: moving at tick 60, of live | 623 of 720 | 274 of 720 | 209 of 720 | 383 of 720 | 371 of 588 | 638 of 750 | 638 of 750 | as W |

Mercury is never paced (fraction 1), so its pour is the same run under WU and W.

## 2. What was run

- **C**: `SPIKE_SETTLE=1 SPIKE_CORR=0 SPIKE_BUOY=0 SPIKE_FIT=1 SPIKE_ZERO=1 SPIKE_NOFLIGHT=1 SPIKE_XCH=1 SPIKE_PV=1 SPIKE_K15=2`, on the stage's exact fills (3.1). Family, extras, pours (pours stopped by hand at tick 121).
- **S1**: C with `SPIKE_SHARE=1` (horizontal shares, unpaced, no dead band, ceiling a cell). Family, extras, pours (stopped at tick 122).
- **S2**: S1 with `SPIKE_SHARE_VISC=157286`. Family, extras, pours. Run with the pace fault (4.6), so it is S1 with more passes, not a paced S1. The paced figures are W's.
- **S3**: C with `SPIKE_SHARE=2 SPIKE_SHARE_REM=1 SPIKE_SHARE_MIN=256 SPIKE_SHARE_VISC=157286` (vertical shares, the remainder rule, the dead band; reasons in 4.2 to 4.4). Short list of 11 scenes and the mercury pour only (`logs/explore/e1`, `e2`: S1v, R, Rm, Rmv, m, Rmo are its steps), pace fault in force.
- **S4**: S3 with `SPIKE_SHARE_X=1`, exchange shares (4.5). Short list only (`logs/explore/e3/S4.log`), pace fault in force. The full family runs of S3 and S4 were stopped when the fault was found; `logs/S3` and `logs/S4` hold partial logs and are not used.
- **W**: S4 without K15, with `SPIKE_QUIET=16384 SPIKE_GAS_OUT=2 SPIKE_BUOY=2`, the pace mended. Family, extras, both pours, scenarios 4 and 5, the heap in four liquids, the reversed walk. **WU**: the same switches before the mend: family, extras, both pours, the slack probe, the reversed walk.
- Short lists `logs/explore/e1` to `e4` (digests in `e2.out`, `e4.out`): 8 to 11 family scenes, with the mercury pour in e1 and e2.
- Scenes, rest and the goal's measures are spike 1's and 2's. Added:
  - the surface spread in quanta;
  - the unsorted amount of a column (over its particles, the lesser of the particle's amount and the lighter liquid in the rows strictly below it), worst column kept;
  - the least and largest live amount, and the count under a 64th of a cell.
- The particle measures are kept but are loose. "One particle" is now whatever the largest particle of the top rows holds, and "sorted to within a particle" fails on a 150 q sliver over a full cell.
- The machine was shared, often at a load of 30 to 50 on 18 cores. No timing here is a cost figure.

## 3. The laws as built

Phases, lists, the mirror landing, zeroing, the flight gate and the whole-particle candidates are spike 1's (its section 3) with spike 2's PV term. New:

### 3.1 Exact fills, and the potential as a change

Per cell, the live amounts summed per density class (`density_q >> 6`), not shifted: 2^20 a cell. Classes stacked densest first, class k from `b_k` to `b_k + s_k`. `hh` is the cell's height over the pair's lower cell: 0, or 2^20 for the upper cell of a vertical pair.

- `grav2 = sum_k rho_k * s_k * (2 * hh + 2 * b_k + s_k)`, never formed. When class k's amount in a cell changes by x, grav2 changes by exactly `x * (D + rho_k * x)`, with `D = rho_k * (2 * hh + 2 * b_k + 2 * s_k) + 2 * sum_{j > k} rho_j * s_j`. A candidate is a chain of such transfers across the face (a move one, a swap or an exchange two), applied in order to the class sums; its gravity value is the sum of the changes.
- `comp = e^2 + e * 256 * max(0, p_c)` per cell, `e = max(0, fill - 2^20)`, formed whole. The 256 keeps spike 2's ratio, e being 2^8 finer.
- A candidate is taken when `(comp, change of grav2)` is lexicographically under `(comp now, 0)` and is the least such. Ties go to the first in the order: moves a to b, moves b to a, swaps, exchanges, shares, exchange shares. Up to 32 a pair a phase. With shares on, a swap inside one class is left out (it is a transfer of the difference, which the share finds).
- So the stage's acceptance and the fit test agree to the quantum: a particle moves down exactly when `fill + amount <= 2^20`. `gen:1:11:11:4`, where spike 2 saw a particle fall and be lifted every substep, rests 23 ticks after the stop under WU and 30 under W.

### 3.2 The share

Key: substance, kind, solute_a, solute_b (the merge's). For each key held by particles of both cells that are not in flight:

- **Giver**: the giving cell's largest particle of the key. **Receiver**: the receiving cell's smallest particle of the key under the ceiling. Ties to the first in list order.
- **Ceiling**: a cell (2^20; design 4, R75). It was first the spawn amount. That left steps of an eighth wherever every receiver stood at the ceiling: `fill:7/16` ended 0.375 to 0.5 across its top row, and `gen:1:11:11:4` kept a stray eighth over a cell at 0.875.
- **The optimum**, signed, a to b positive, with `A = fill_a - 2^20`, `B = fill_b - 2^20`, `w = 256 * max(0, p)`:
  - compression first: if `A + B <= 0`, any t in `[A, -B]` leaves no cell over a cell; else `t_c = (2 * (A - B) + w_a - w_b) / 4` held in `[-B, A]`, and the interval is that point;
  - gravity second: `t_g = (D_a - D_b) / (4 * rho_k)`, held in the interval;
  - then held to what the particles allow: at most the giver's amount and the receiver's room under the ceiling, each way;
  - every division truncates toward 0: less passes, the remainder stays with the giver.
- **The remainder rule** (`SPIKE_SHARE_REM`): when the optimum, before the particles' limits, reaches the amount of the giving cell's smallest particle of the key that a whole move could take, there is no share. The whole move is among the candidates and lowers the potential.
- **The dead band** (`SPIKE_SHARE_MIN`, 256 q): an optimum under it is no share, whatever the pace, so every liquid has the same rest states.
- **The pace** (`SPIKE_SHARE_VISC` = K = 157 286, mercury's viscosity_q): when the key's `viscosity_q` is over K the share is `max(1, t * K / viscosity_q)`, and the key shares no more in this pair this phase. Fractions: mercury 1, water 1/2, acid 3/8, oil 3/14.
- The share is then valued like any candidate, exactly, and taken only when it is the least strictly under the current potential.
- **What moves**: `d = |t|` of the amount, and `E * d / A` of the giver's energy and of each solute amount (truncated; all of it when d is the whole amount). Position, velocity and carry are untouched.
- The amount is a motion word, so a share sets the changed flag. A giver at 0 is dead, absent to every stage (they all skip amount 0 already) and compacted at the boundary. No giver died in any run: a share of a whole particle ties with the whole move, which comes first.
- A share moves nothing between cells, so the lists would stand after a phase of shares alone. Not used: the lists are still rebuilt every phase.

### 3.3 The exchange share (`SPIKE_SHARE_X`)

For two keys of different classes, each held on both sides by particles neither in flight nor gated: t of key 1 passes a to b and t of key 2 passes b to a. The fills stand, so the compression term does.

- Giver the cell's largest of the key, receiver its smallest.
- `t_max` is the least of the two givers' amounts and the two receivers' room. Under 256 q, none.
- The change of grav2 is `g * t + h * t^2` exactly. g and h come from its exact values at t = 1 and t = 2: `h = (E(2) - 2 * E(1)) / 2`, `g = E(1) - h`.
- No candidate when `g >= 0`. `t = t_max` when `h <= 0`, else `min(t_max, -g / (2 * h))`. Under 256 q, none.
- Paced by the more viscous of the two; both keys then share no more in this pair this phase.
- Taken only when no candidate lowers compression.

### 3.4 The gates

- **Flight**: spike 1's, unchanged.
- **Quiet** (`SPIKE_QUIET` = 16 384, a quarter of a cell a substep): a pair holding any live particle at that speed or more on either axis takes only candidates that lower the compression term strictly. Reason in 5.2.
- **Gas** (`SPIKE_GAS_OUT=2`, `SPIKE_BUOY=2`): a gas particle is no candidate of the stage (it still counts in its cell's fill), and stage 13b runs for gas particles alone. Reason in 5.1.
- **Tried and dropped**: `SPIKE_STILL=655`, the brief's first try (a particle at the rest speed or more takes part only in compression candidates). It stops the stage sorting anything that creeps: `a3:5` and `gen:2:6:8:2` never rest (102 and 213 moving at tick 300) and `a1` rests 118 ticks after the stop (`logs/explore/e3/W1.log`).
- **Built and not carried**: the dust rule (`SPIKE_SHARE_DUST`; one scene, 13 slivers against 15, since the slivers are what a full cell cannot take, not a share's leftover); over-relaxation (`SPIKE_SHARE_OMEGA`, 4.4); more sweeps of the share alone (`SPIKE_SHARE_SWEEPS`, never run).

### 3.5 Books

Per substance, before and after every run of the stage: the amount, the energy, and the amount held as a solute in either slot. 0 mismatches in every run. The tick's own books (c3's identities) hold in every scene.

## 4. The variants: what each showed, and why the next was built

### 4.1 C: the mound, as expected

Family at rest 57, within 50 ticks 47, flat 50. Surface within a 64th of a cell in 6 of 66 scenes. Mercury pour: a mound of 5.99 particles (483 386 q) that stands from tick 80 while 14 particles creep at up to 3 197 for the 61 ticks watched. Water: 5.00 particles (403 291 q) at tick 122, still shrinking slowly, 13 creeping.

### 4.2 S1: horizontal shares level the row but cannot finish

Family at rest 58, within 50 ticks 53; surface within a 64th in 38 of 66. Both pours end at about one particle (95 199 q, 105 385 q) with one particle moving at 1 000 to 1 200 for the 62 ticks watched (`logs/S1/pour_*.log`, the T lines).

Mechanism: the row under the film is full only to within a particle (whole-particle fit), so K15's mass differs column to column and pushes the row below, as in spike 2's D. A horizontal share cannot top a cell up from the film above it. Hence vertical shares.

Two more things S1 showed, from the logs' SIZE lines:

- **Counts fall and sizes grow.** The mercury pour ends with 574 live particles of 720; `fill:6/16` with 56 of V5's 80. Under the stream the share drains the landing particles into the neighbours' particles. The particles stay, the landing cell passes 16 and the boundary merges them, while a neighbour's two or three particles take the amount and grow (to 953 119 q, 0.91 of a cell). Hence the remainder rule: the winner's runs hold 11 905 and 11 939 live particles over the 66 scenes (V5: 11 382).
- **Sorting is lost** (4.5).

### 4.3 Vertical shares: level to a few quanta, and the tail

`logs/explore/e1/S1v.log`: 10 of 11 scenes end within 32 q, typically 5 to 9 q; the full row under the film is exactly a cell. The mercury pour is flat from 9 ticks after the stop and still sharing at tick 140. With the remainder rule (`e2/R`) it sleeps 87 ticks after the stop at 31 q over 33 cells.

The spread falls by a constant factor a tick, time constant about 9 ticks. Pair averaging over even then odd pairs is red-black Gauss-Seidel on a row; its slowest mode in 33 cells decays by cos^2(pi / 33) a substep, 8.7 ticks. That is a law of neighbour-only levelling, not a fault: the time grows with the width squared.

### 4.4 The dead band, and what was tried against the tail

- **Dead band 256 q** (`e2/Rm`): the mercury pour sleeps 19 ticks after the stop at 9 732 q; the short list rests 11 of 11 within 50 ticks. The rest state is any surface whose neighbouring columns differ by under about 512 q: 14 000 to 15 000 q over 33 cells as met, a 64th of a cell.
- **W takes longer than Rm** (38 against 19) because the quiet gate leaves the mound to form under the stream. The stage starts on 491 466 q ten ticks after the stop, where Rm had kept the pool level while it poured.
- **Dead band 1024 q on W**: mercury asleep 20 ticks after the stop at 51 672 q, water 30 at 33 028 q.
- **Over-relaxation**, the gravity optimum taken 1.75 times over (`e2/Rmo`; still strict descent): no gain on the short list, about thirteen times the shares by tick 61 of the pour (247 643 against 18 275), sorting worse. Dropped.

### 4.5 Exchange shares: sorting

With irregular amounts no whole swap or exchange fits two exactly full cells: any unequal exchange puts one over a cell, and compression is compared first. S1 sorts 15 scenes strictly where C sorts 50, with up to 1 116 571 q of mercury out of place in a column.

With exchange shares (short list, `e3/S4.log` against `e2/Rmv.log`): the worst column's unsorted amount is within a 64th of a cell in 10 of 11 scenes (4 of 11 without), 5 strict. What is left is slivers of 130 to 260 q: the dead band's remainder, and the last of a film over a cell that is full to the quantum.

On the full runs: unsorted amount within a 64th in 62 (WU) and 63 (W) of 66, none in 31 and 28, strict by the row test in 23 and 21 of 58.

### 4.6 The pace fault

As first built, the pace took its fraction of the optimum and the pass loop then took the fraction of what was left, up to 32 times a pair a phase: the whole optimum, at more cost. S2's water pour had made 600 795 shares by tick 111, where S1's had made 63 529 by tick 123. Found from that line. Mended: a paced key shares once a pair a phase.

S2, the short lists and WU ran before the mend and are unpaced in effect. W, its scenarios, heap and reversed walk ran after.

## 5. The bubble, the stream and the sand

| | V0 | A2 + PV | shares both ways, K15, no gates (`S1v`) | W |
| --- | --- | --- | --- | --- |
| scenario 4: physical conditions | pass | pass | pass | pass |
| bubble credited at tick (painted at 3) | 7 | 4 | 4 | 7 |
| gas cells by tick | 168, 168, 168, 152 | 168 | 168 | 168, 168, 168, 152 |
| pool asleep from tick | 9 | 5 | 10 | 14 |
| scenario 5: physical conditions | pass | fail | fail | pass |
| first landing speed (needs over 64 210) | 84 508 | 0 | 0 | 85 248 |
| eroded, q | 47 518 | 0 | 0 | 40 590 |
| sediment peak / downstream sightings | 4 / 19 | 0 / 0 | 0 / 0 | 4 / 15 |
| all powder again from tick | 17 | - | - | 17 |
| pool asleep from tick | 25 | not read | 18 | 24 |

The pinned hashes differ under every variant, as they must.

### 5.1 The bubble

The brief's first try, gas out of the gravity candidates with 13b for gas alone, still rises in one tick (`logs/scn/T1_bubble.log`: painted at tick 3, credited at 4). The bubble's own cell is over a cell, so a compression candidate lifts the gas a row a phase.

With gas no candidate at all, compression moves the water out and 13b carries the gas: credited at tick 7 in the cell V0 credits, through the same cells on the same ticks.

### 5.2 The stream and the sand

Three findings, each from a run:

1. **The brief's first try is not enough, and costs rest.** With `SPIKE_STILL=655` the landing cell is FLUID at ticks 6 and 8 but reads 39 096 and 42 404 (`T1_wash.log`). A landed particle is at rest at once (the floor carries it, stage 13 zeroes it), so the stage still spreads the film as fast as it lands. And the gate stops sorting (3.4).
2. **A pair with a fast particle left alone makes the stage silent under the stream** (`T2_16384_wash.log`: 0 horizontal and 0 vertical moves in ticks 4 to 9), and the speed is still 38 984 to 41 015.
3. **It is K15.**
   - On the tree with nothing but `SPIKE_K15=2`: 41 309, 48 244, no erosion (`X_k15only_wash.log`).
   - With `SPIKE_CORR=0` alone: 85 248, passes.
   - With the winner's switches and no K15: 85 248, passes (`X_nok15`, `Wq0`, `WP`). With them and K15: fails (`Wq1`).

   Mechanism, as I read it (not traced face by face): the readback speed is the mean of the cell's faces, and for the landing cell it is mostly half the stream's inflow at the top face. K15 puts the free surface just above the centre of a cell a little over half full (the mass at its floor, a weight of eight). The solve then takes nearly all the cell's divergence out of that one face and halves the inflow the readback sees.

So the fix has two parts: the quiet gate, so the stream piles into a FLUID cell and flows by pressure as V0's does, and no K15. The brief's second option, a readback velocity for a non-FLUID cell, was not needed.

**Does the pool still rest without K15?** With the quiet gate, as section 1 shows. Without it, `S40` (S4 less K15, no gates) leaves `a3:5` awake on the short list (`e4`).

**A cost of the quiet gate.** The splash is real again: 638 of 750 particles moving at tick 60 of the mercury pour (V0 623 of 720, V5 274). Drops land on the vessel's ledges and stay: 20 of 58 family scenes end with liquid in columns whose floor is above the pool's top (0.04 to 0.28 of a cell; 25 under WU), against 1 under C and A2 + PV. A lone particle on a flat ledge has no particle of its key to share with and no lower cell in its row.

## 6. The heap: the pace

`tests/probes/spike_heap.gd`, 64 particles of an eighth stepped 8 down to 4 over eleven cells on a full pool, under W. No particle had a velocity at any tick printed: the levelling is shares alone. Fixed point ok in all four.

| | viscosity_q | fraction a phase | flat within a particle from tick | asleep from tick | spread at the end | A2 + PV: flat / asleep |
| --- | --- | --- | --- | --- | --- | --- |
| mercury | 157 286 | 1 | 2 | 7 | 3 740 q | never (2.00 p) / 3 |
| water | 314 572 | 1/2 | 4 | 17 | 4 558 q | 3 / 4 |
| acid | 419 430 | 3/8 | 5 | 24 | 4 615 q | 4 / 5 |
| oil | 734 003 | 3/14 | 10 | 44 | 4 845 q | 7 / 8 |

Series (`logs/visc/WP_*.log`), spread in particles: oil at ticks 0, 5, 10, 15, 20, 30: 4.00, 1.82, 0.94, 0.51, 0.28, 0.08; water at 0, 5, 10, 15: 4.00, 0.58, 0.11, 0.03.

## 7. Other checks

- **Fixed point**: 0 failures in the rested scenes of every variant, and every rested pour.
- **Reversed walk** (`a1` and `gen:2:6:13:2`, 60 ticks, the pairs of every phase walked both ways): hashes equal under WU and under W (`logs/reverse_W.out`, `reverse_WP.out`). A share writes only the pair's own particles.
- **The slack probe** (`spike_deep.gd 40 8 60`, 32 rows of water, WU): asleep from tick 37. While awake after tick 10 the largest push on a slow particle was (593, 886). Spike 2's variants did not sleep in the 60 ticks. The stage has nothing to do there; this is the solve converging. The 886 is over the rest speed, so one run is no proof that the slack cannot stir a deep pool.
- **Scenes W does not rest**: `a3:5` (114 moving at up to 45 923 at tick 300; spike 1's 4.7 scene, ruling R24's majority weight) and `lay:4:m` outside the family (87 moving). WU rests both, 36 and 35 ticks after the stop. Both hold two liquids in the cells of one row. My reading, not traced: the paced exchange share is slower than the flow R24's density step drives.
- **Late rests under W**: seven family scenes, 57 to 216 ticks after the stop. Five are `gen:2:6:*` (6 cells of mercury on two rows under water); the others are `a3:1` and `a6`.
- **`a8`** is the one scene not flat by the particle measure under W and WU (77 083 and 79 099 q, 0.07 of a cell). With no dead band it ended at 9 q (`e2/R`).

## 8. Integer scales

- Fill 2^20 a cell, exact. Density `density_q >> 6` (mercury 221 184).
- The compression term `e^2 + e * 256 * p`: largest met 146 706 050 635 169 (2^47.1).
- The change of grav2 for one transfer, `x * (D + rho * x)`, x up to a particle: largest met 468 506 832 228 515 840 (2^58.7, `a1`); pours 2^57.
- Each evaluation is checked against 2^62 by a counter: 0 in every run. The bound is not proven. x up to 2^20 times D up to `rho * (2^21 + 4 * fill)` reaches 2^62 at a fill of about 4 cells with a whole-cell particle of mercury. A design needs a bound on the product of a cell's fill and a particle's amount, or two-word arithmetic there.
- The optimum `(D_a - D_b) / (4 * rho)`: a 46-bit by 20-bit division. `t_c`'s numerator is under 2^35. The share's energy `E * d / A`: 31 by 20 bits over 20. The exchange share's g and h: differences of 2^46 values, then `-g / (2 * h)`.
- No new stored word. The pace keeps no credit; its once-a-phase mark lives for one pair in one phase.

## 9. What the design would have to say

1. **A particle's amount may pass in part to a particle of its merge key in a neighbouring cell**, by the stage's own strict descent, with energy and solutes in proportion and nothing else touched. Vertical as well as horizontal: the vertical share makes a row under a film exactly full, and that is what silences the pressure.
2. **The stage's fills are exact**, and the potential is compared by its change.
3. **A dead band**, or sleep waits for the last quantum (87 ticks on a 33-cell pool). 256 q leaves a 64th of a cell over 33 cells; 1024 q leaves a twentieth and halves the wait. This is the owner's trade: flatness for time to sleep.
4. **The pace is a fraction of the optimum, once a pair a phase**: K / viscosity_q, K mercury's. It orders the liquids as asked. But the wait for a wide pool is its width squared over the fraction. Decide whether a 33-cell water pool flat in 46 ticks and asleep in 112 is acceptable, or raise K (every liquid faster; mercury and water then alike), or widen the dead band (30 ticks at 1024 q).
5. **Exchange shares**, or strict sorting is given up for "within a 64th of a cell".
6. **Sizes need a rule at the boundary.** Not built. The slivers should merge into a particle of their key in the cell below or beside. The large ones come from a share into a cell that holds few particles, and the split's condition (fewer than 4 in the cell) does not reach a cell of four.
7. **K15 goes.** With shares it is not needed for rest, and it breaks the sand by itself.
8. **The stage leaves a pair with a fast particle to the flow** (compression apart), and **gas is not the stage's**: 13b stays for gas alone.
9. **R24 is still in the scenes that do not rest** (`a3:5`, `lay:4:m` under W). Not rerun, as told.
10. **Drops on ledges** come back with the splash. Decide whether a drop on a flat ledge is right.

## 10. What a GLSL version would need (beyond spike 1's section 9)

- The pair thread writes amount, energy and solute words of its own two cells' particles: still disjoint, still order-free (the reversed walk).
- Two-word arithmetic for `x * D` (59 bits met), its compare, and the divisions of 3.2 and 3.3 (two-word by one-word; `LiquidMath`'s helpers are the precedent).
- Per pair: a scan of each cell's list for the largest and smallest particle of each key (keys a cell capped as the merge's slots are), and one pass over the velocities for the quiet gate.
- The lists need no rebuild after a phase that only shared. Dead givers (none met) are already absent to every stage.
- The once-a-phase mark: a few bits a pair, local to the thread.
- No new stored word, no credit, no far read.

## 11. Size drift

Family and the eight outside scenes together (66):

| | C | S1 | S2 | WU | W |
| --- | --- | --- | --- | --- | --- |
| live particles, all scenes (V5: 11 382) | 11 185 | 10 780 | 12 259 | 11 905 | 11 939 |
| least live amount met, q | 10 922 | 3 | 7 824 | 5 | 128 |
| largest live amount met, q | 262 144 | 953 119 | 913 304 | 614 044 | 524 083 |
| scenes whose largest particle is over a quarter of a cell | 0 | 40 | 41 | 32 | 26 |
| scenes whose largest particle is over half a cell | 0 | 1 | 1 | 1 | 0 |
| particles under a 64th of a cell, all scenes | 162 | 577 | 219 | 1 067 | 762 |
| scenes holding a particle under a 64th | 2 | 43 | 13 | 46 | 43 |

- Per scene (live against V5, least, largest, under a 64th, spread and unsorted amount in q, shares): `logs/sizes_table.md`.
- W's pours: mercury 702 live of the 720 poured, least 23 829 q, largest 168 413 q, none under a 64th. Water 711 live, 45 696 to 136 684 q, none under a 64th.
- The count moves both ways. A cell left with fewer than 4 particles splits its large ones (the mercury pour holds 750 at tick 60), and a landing cell over 16 merges.

## 12. Motion: the mercury pour (moving / top speed, live)

| tick | V0 | V5 | A2 + PV | C | S1 | W |
| --- | --- | --- | --- | --- | --- | --- |
| 10 | 120 / 599k (120) | 114 / 599k (120) | 114 / 599k (120) | 116 / 599k (120) | 117 / 599k (120) | 118 / 599k (120) |
| 30 | 314 / 596k (360) | 179 / 593k (360) | 180 / 593k (360) | 142 / 593k (360) | 224 / 593k (331) | 359 / 593k (376) |
| 60 | 623 / 593k (720) | 274 / 589k (720) | 209 / 589k (720) | 383 / 589k (720) | 371 / 589k (588) | 638 / 593k (750) |
| 65 | 613 / 599k | 133 / 589k | 119 / 589k | 329 / 589k | 417 / 593k (561) | 576 / 593k (737) |
| 70 | 608 / 162k | 210 / 8k | 172 / 13k | 234 / 5k | 372 / 8k (557) | 367 / 18k (708) |
| 75 | 604 / 253k | asleep (from 74) | 21 / 2k | 122 / 5k | 147 / 3k (575) | 60 / 1k (703) |
| 80 | 603 / 230k | asleep | 1 / 1k | 78 / 4k | 50 / 2k (577) | 0 / 0 (702) |
| 90 | 581 / 61k | asleep | asleep (from 81) | 55 / 3k | 17 / 1k | 0 / 0, sharing |
| 100 | 470 / 39k | asleep | asleep | 31 / 2k | 3 / 1k | asleep (from 98) |
| 200 | 377 / 88k | asleep | asleep | stopped at 121 | stopped at 122 | asleep |

W's surface spread by tick from 70, in thousands of q: 491, 379, 292, 184, 169, 134, 120, 106, 94, 84, 75, 68, 61, 54, 49, 44, 40, 35, 32, 29, 26, 24, 22, 20, 18, 17, 15, 14.6, then 14.2 and still. Under the stream W is as busy as V0. No particle moves from tick 79, and the last 19 ticks before sleep are shares alone.

Frames, every tick from the stop until asleep or 60 ticks: `logs/frames_WP.txt` (W; the mercury pour is the same run as `frames_W.txt`), `logs/frames_C.txt`, `logs/frames_S1.txt`, `logs/frames_WP1024.txt`. Spike 2's `frames_V5.txt` and `frames_A_pv.txt` are the comparison. W at the stop, 14 ticks after, and asleep (rows 64 to 70, fills in sixteenths, `+` over 15):

```
tick 60: moving 638, top speed 593020, surface spread 38.78 p
  64                  1
  65                     1
  66                    2 2
  67 #                  273224 1          111
  68 ####666666787cccef+ffefe9e+ddccbbbbbc###
  69 #########+++f+++c89bedac+++f++++########
  70 ####################+###################
tick 74: moving 151, top speed 3205, surface spread 0.97 p
  67 #                          00000     111
  68 ####dddddeeeefeeeeeeeffffff+++++fffff###
  69 #########+++++++++++++++++++++++########
  70 ####################+###################
tick 98: moving 0, surface spread 0.08 p, asleep from here
  67 #                                    111
  68 ####fffffffffffffffffffffffffffffffff###
  69 #########+++++++++++++++++++++++########
  70 ####################+###################
```

The `111` at the right of row 67 is three drops on the ledge.

## 13. Every scene

`logs/family_table.md`: the 58 family scenes and the eight outside, one row each, V0, V5, A2 + PV, C, S1, S2, WU, W, in spike 1's codes (ticks from the stop to rest, then R no rest, L late, O over, S short or a hole, F not flat by the particle measure, U unsorted by more than a particle, u within a particle, ok). Three rows from it:

| scene | stop | V0 | V5 | A2 + PV | C | S1 | S2 | WU | W |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| a3:5 | 13 | none RSFU | none R | 278 L | none R | 23 u | 20 u | 36 ok | none RSFU |
| a8 | 41 | none RSF | 10 F | 10 F | 95 LF | 27 u | 19 U | 14 F | 19 F |
| gen:1:11:11:4 | 47 | none ROSF | 9 u | 26 F | 37 ok | 83 Lu | 12 Fu | 23 ok | 30 u |

## 14. Files (under `W/spike-3/`)

- `spike.diff`: the worktree against `1eb324e`, untracked files included (57 files; checked equal to the worktree's final state).
- `logs/C`, `S1`, `S2`, `W` (WU), `WP` (W), `WP1024` (pours only): `pour_*.log`, `family_*.log`, `extra.log`, digests. `logs/family_table.md`, `logs/sizes_table.md`.
- `logs/explore/e1` to `e4`: the short lists.
- `logs/scn`: scenarios 4 and 5 (`WP_*` the winner's; `X_*` the K15 isolation; `T1`, `T2_*` the first tries).
- `logs/visc`: the heap (`WP_*`). `logs/deep`, `logs/reverse`, `logs/frames_*.txt`.
- `tools/`: `variants.sh` (the switch sets; `WIN` is the winner), `run_all.sh`, `run_family.sh`, `run_pours.sh`, `run_scn.sh`, `run_visc.sh`, `run_reverse.sh`, `explore.sh`, `digest.py`, `table.py`, `sizes.py`, `series.py`.
- To rerun the winner: `source tools/variants.sh; tools/run_all.sh WP $WIN`.
- Worktree, left in place: `/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1`. No commits; the main repository's working tree is clean. No process of mine is left running.
