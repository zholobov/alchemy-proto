# Spike 4: the sink rate through quiet liquid (THROWAWAY, 2026-11-23): report

> The controller saved this under the owner's standing instruction ("always persist all results, reports etc"). The harness refused the agent's own write of `report.md`, so the agent (afa362d19c906b29f, spike 3's Fable-high agent, resumed) sent the report by message. It is copied verbatim below, after the agent's summary. Controller's checks:
> - The hand derivation of section 3 was recomputed independently (python): the four terms and their sum, -56 294 995 342 131 200, are equal, and so are the closed form -2 × t × (rho_m - rho_w) × FRAC_ONE and the grain's -854 165 915 959 296.
> - The FIRSTTAKE line of `logs/sink/B/1_rested.log` prints that figure.
> - The RESULT lines of `logs/sink/*/` for scenes 2, 4 and 6 agree with the table of section 1.
> - The pace's g for mercury in water was recomputed: 10 922 × 204 800 / 221 184 = 10 112, then × 157 286 / 314 572 = 5 056.

## The agent's summary

Spike 4 is done: phase 1 confirms the fast sink, phase 2 ran, and neither option as put works until one missing candidate is added.

- Logs, tools and `spike.diff` are in `W/spike-4/`. No commits.
- **Phase 1, B (W at 1024 q):** every whole tracer moves 2 rows a substep, whatever the substances. Scene 1 reaches the floor at substep 3 (24 cells a tick); V0 at substep 95 (0.76), its pins reproduced with the hash equal. The 41-row column takes 21 substeps (23.43 cells a tick) for mercury in water, oil and acid, sand, water rising in mercury and oil rising in water; V0 takes 612 to 1000 substeps (0.80 to 0.49).
- **Hand derivation equals the probe:** the first swap is `(dcomp, dgrav) = (0, -56 294 995 342 131 200)`.
- **B does not sink irregular amounts.** A cell of mercury leaves three quarters hanging at rows 32 and 39 of 70, asleep. A 16 573 q sand grain never leaves the top row.
- **A (B plus the pace) is worse there:** none of the cell of mercury arrives, and the family's strict sorting falls from 23 to 12 of 58.
- **I built the missing candidate, the exchange with change** (outside the brief's two options): a particle crosses whole and the remainder of the last particle of the group comes back as a share. With it (arms BX and AX) strict sorting is 58 of 58 in both, where spike 3 had 21.
- **The pace kept: a per-particle credit in `W_RESERVED_0`.** One constant, `SINK_Q` = 10 922 (two cells a tick at full density contrast). Rates in cells a tick: mercury in water 0.92 (V0 0.80), in acid 0.67, in oil 0.40, sand 0.60, water in mercury 1.84, oil in water 0.195.
- **Costs with the change, fast (BX) against paced (AX):**

| | BX | AX |
| --- | --- | --- |
| family at rest, of 58 | 58 | 58 |
| within 50 ticks | 51 | 53 |
| median wait, ticks | 24 | 25 |
| water on mercury: sorted / asleep, ticks after the stop | 16 / 109 | 21 / 91 |
| mercury into water: sorted / asleep | 22 / 71 | 22 / 62 |

- **One-liquid runs are untouched by the pace:** pours and heap equal line for line, scenarios 4 and 5 equal in figures, reversed walk equal.
- **In the sandbox's own pours the two look alike** (three rows of water; the stream's flow carries the mercury, not the stage). The pace shows only in deep quiet liquid.

Decision for the owner: with the exchange with change in, the choice is a blob crossing 41 rows in under 2 ticks (BX) or in 44 (AX), at about the same cost. Without it there is no choice to put.

---

Worktree: spikes 1 to 3's (`scratchpad/spike1`, detached at `1eb324e`), nothing committed. Patch: `spike.diff` (cumulative). Logs `logs/`, tools `tools/` (`variants.sh` holds the arms).

**Arms.**
- **V0**: no switches, the tree's laws.
- **B**: spike 3's winner (`WIN`) with `SPIKE_SHARE_MIN=1024`.
- **A**: B with `SPIKE_SINK=1`, the pace kept (the credit form). A2 and A3 are the two other forms.
- **BX**, **AX**: B and A with `SPIKE_CHANGE=1`, the exchange with change. This is outside the brief's two options. I built it because phase 1 showed that neither option moves an irregular amount through full cells (section 4).

Amounts in q: 1 048 576 a cell, 131 072 an eighth, 16 384 a 64th.

## 1. Sink and rise through quiet liquid

Each cell: substeps from placement until the tracer is in the target row (ticks), and cells a tick. Scene 1 is the test's pool (8 by 12, rows 4 to 10). Scenes 2 to 6 are a 96 by 72 grid with a well 5 cells wide and 42 rows deep (rows 29 to 70), laid full, 41 rows to travel.

| scene | V0 | B | A | BX | AX |
| --- | --- | --- | --- | --- | --- |
| 1 `twin_mercury_sinks` as the test (from p = 0), 6 rows | first move 22; 95 (7.92), 0.76 | first move 1; 3 (0.25), 24.00 | first move 13; 78 (6.50), 0.92 | 3 (0.25), 24.00 | 78 (6.50), 0.92 |
| 1 the same pool rested first (asleep at substep 18) | first move 23; 99 (8.25), 0.73 | 3 (0.25), 24.00 | 78 (6.50), 0.92 | 3, 24.00 | 78, 0.92 |
| 2 mercury in water | 612 (51.00), 0.80 | 21 (1.75), 23.43 | 532 (44.33), 0.92 | 21, 23.43 | 532, 0.92 |
| 3 mercury in oil | 616 (51.33), 0.80 | 21, 23.43 | 1230 (102.50), 0.40 | 21 | 1230, 0.40 |
| 3 mercury in acid | 647 (53.92), 0.76 | 21, 23.43 | 733 (61.08), 0.67 | 21 | 733, 0.67 |
| 4 sand, one eighth, in water | 1000 (83.33), 0.49 | 21, 23.43 | 821 (68.42), 0.60 | 21 | 821, 0.60 |
| 4 sand grain of 16 573 q in water | 934 (77.83), 0.53 | **never**: top row at tick 200, asleep | **never** | 21, 23.43 | 821, 0.60 |
| 5 water rising in mercury | 667 (55.58), 0.74 | 21, 23.43 | 267 (22.25), 1.84 | 21 | 267, 1.84 |
| 5 oil rising in water | not in 200 ticks: 16 rows up (0.08) | 21, 23.43 | not in 200 ticks: 39 rows up (0.195) | 21 | as A |
| 6 a cell of mercury: first eighth / all of it | 618 (51.50) / 1283 (106.92) | 21 / **never** | **never** / never | 21 / 21 | 532 / 532 |

How the pool was rested and the tracer placed:
- Deep pools start from the hydrostatic pressure and are asleep at substep 1 or 2 under both arms.
- The tracer is a particle of the resting pool made into the tracer (substance, kind, energy), so every fill stays exactly a cell.
- The small grain is carved out of one water particle (131 072 q into 114 499 q of water and 16 573 q of sand at the same place).
- Scene 6 makes all eight particles of the top centre cell mercury.

The amount (scenes 1 to 5): whole in every arm, one particle of 131 072 q (or 16 573 q) from start to end.

Scene 6, where the mercury is at the end:
- **V0**: eight whole eighths in row 70.
- **B**: 262 144 q in row 70, reached at substep 21 by two particles that stayed whole. 284 623 q hangs at row 32 and 501 809 q at row 39. Particles are 83 022 to 168 149 q. The solver is asleep by tick 120.
- **A**: nothing below row 41 at tick 200: 49 030 q at row 29, 272 759 at 33, 447 668 at 40, 279 119 at 41.
- **BX**: all 1 048 576 q in row 70 at substep 21, particles 83 329 to 208 291 q.
- **AX**: the whole cell's worth goes down together one row at a time (row 38 at tick 10, 56 at tick 30, 70 at tick 45), particles 78 364 to 208 291 q.

The other two forms of the pace (no change):

| scene | A2 clock | A3 the exchange share's cap alone |
| --- | --- | --- |
| 1 as the test / rested | first move 20, 117 (9.75), 0.62 / first move 26, 91 (7.58), 0.79 | as B: 3, 24.00 |
| 2, 3 acid, 4 eighth | 532, 733, 821: as A | as B: 21 |
| 3 mercury in oil | 1221 (101.75), 0.40 | 21 |
| 5 water in mercury | 266 (22.17), 1.85 | 21 |
| 5 oil in water | as A (39 rows in 200 ticks) | 21 |
| 4 grain | never | never |
| 6 cell of mercury | never; rows 33 to 45 at tick 200 | two eighths at 21; the rest hangs at rows 30 to 42 |

Phase 1's stop rule (within a factor of two of V0 on scenes 1, 2 and 4) is not met: 24 against 0.76, 23.43 against 0.80, 23.43 against 0.49. Phase 2 ran.

## 2. The costs

Family of 58 (`run_family.sh`); "W 256" is spike 3's winner at 256 q, from its logs.

| | W 256 | B | A | BX | AX |
| --- | --- | --- | --- | --- | --- |
| at rest, of 58 | 57 | 57 | 57 | 58 | 58 |
| at rest within 50 ticks of the stop | 50 | 52 | 52 | 51 | 53 |
| ticks from stop to rest: least, median, most | 3, 32, 216 | 3, 23, 244 | 3, 27, 210 | 3, 24, 271 | 3, 25, 113 |
| sorted strictly | 21 | 23 | 12 | **58** | **58** |
| unsorted amount of the worst column within a 64th (C3) | 56 | 42 | 31 | 58 | 58 |
| the same: none at all | 21 | 23 | 12 | 58 | 58 |
| largest unsorted amount, q (66 scenes) | 333 020 | 72 298 | 1 143 339 | 0 | 5 108 |
| surface flat within a particle | 56 | 58 | 56 | 57 | 57 |
| every criterion, strict sorting | 19 | 22 | 12 | 50 | 52 |
| eight outside: at rest / every criterion | 7 / 7 | 7 / 7 | 7 / 7 | 8 / 7 | 7 / 7 |
| surface within a 64th of a cell, of 66 | 59 | 33 | 43 | 31 | 40 |
| live particles, 66 scenes (V5: 11 382) | 11 939 | 11 913 | 12 267 | 11 734 | 11 694 |
| particles under a 64th, 66 scenes | 762 | 662 | 2 155 | 217 | 626 |
| largest particle met, q | 524 083 | 1 043 857 | 1 039 672 | 532 902 | 661 750 |
| fixed point failed / past 2^62 / books bad | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |

Late or awake scenes:
- **B**: `a3:5` and `lay:4:m` awake; five late (61 to 244 ticks).
- **A**: the same two awake; five late.
- **BX**: none awake; eight late (55 to 271; `a3:5` 271, `lay:4:m` 91).
- **AX**: `lay:4:m` awake; five late (51 to 113; `a3:5` 113).

Two-liquid pours at the sandbox's size (`spike_pour2.gd`; the first liquid poured and left until asleep three ticks, then the second):

| | B | A | BX | AX |
| --- | --- | --- | --- | --- |
| water on mercury: sorted to a 64th, held, ticks after the stop | never | never | 16 | 21 |
| asleep, ticks after the stop | 57 | 53 | 109 | 91 |
| unsorted amount at the end, q / unsorted columns | 16 627 / 12 | 122 595 / 30 | 0 / 0 | 0 / 0 |
| unsorted amount at the stop, +10, +20, +30 | 957 240, 715 239, 74 223, 16 627 | 879 190, 764 180, 843 359, 122 595 | 999 038, 999 012, 0, 0 | 1 055 753, 1 086 512, 17 411, 0 |
| mercury into water: sorted to a 64th, ticks after the stop | never | never | 22 | 22 |
| asleep, ticks after the stop | 63 | 103 | 71 | 62 |
| unsorted amount at the end, q / columns | 22 891 / 10 | 22 393 / 25 | 0 / 0 | 0 / 0 |
| particles under a 64th at the end (water on mercury / mercury into water) | 51 / 15 | 299 / 49 | 5 / 9 | 5 / 13 |

- Water on mercury: mercury 60 ticks (asleep 20 ticks after its stop), then water 60 ticks.
- Mercury into water: water 100 ticks (asleep after 146), then mercury 40 ticks.
- Fixed point ok in all eight; books bad 0.

The sets the pace must leave alone, B against A:
- **One-liquid pours** (`run_pours.sh`): the logs are equal line for line but the switch line. Mercury asleep 20 ticks after the stop at 51 672 q; water 30 at 33 028 q.
- **The heap** (`run_visc.sh`): equal line for line. Asleep from tick 5 (mercury), 13 (water), 17 (acid), 32 (oil).
- **The family's eleven one-liquid fills**: state hashes equal across all four arms.
- **Scenario 4**: bubble credited at tick 7 in cell 136, pool asleep from 14, state hash equal in all four arms.
- **Scenario 5**: first landing speed 85 248, eroded 40 590 q, downstream 15, all powder from tick 17, pool asleep from 24: the same figures in all four arms (the hashes differ: water and sediment are two classes).
- **Reversed walk** (`a1`, `gen:2:6:13:2`, 60 ticks): equal under A and under AX.

Not run:
- V0 on the two-liquid pours.
- The one-liquid pours and heap under BX and AX. The change needs two classes in a pair, and the fills' hashes above are the evidence that one-liquid pools are untouched.

Frames, every tick of the second pour until asleep or 60 ticks after its stop: `logs/frames_mw_B.txt`, `_A`, `_BX`, `_AX` (mercury into water) and `logs/frames_wm_*.txt` (water on mercury). `M` or `m` is a cell at least three quarters mercury, `W` or `w` at most a quarter, `X` or `x` between; capital means full. Mercury into water, 22 ticks after the stop, BX then AX:

```
BX   66 WWWWWwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwWWW        AX   66 wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww
     67 #WWWWWWWWWWWWWwWWWWWWWWWWWWWWWWWWWWWWWWW             67 #WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW
     68 ####XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX###             68 ####XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX###
     69 #########MMMMMMMMMMMMMMMMMMMMMMM########             69 #########MMMMMMMMMMMMMMMMMMMMMMM########
     70 ####################M###################             70 ####################M###################
```

The two look alike at every tick I compared (20, 44, 62). The vessel holds three rows of water, and under the stream the mercury goes down by the flow (the quiet gate), not by the stage.

## 3. The mechanism, and the hand derivation

**V0.** The tracer crosses rows by advection alone (`A-cross` in the trace; 341 crossings in scene 2, sideways ones included, none by any other law). Its `vel_y` grows by stage 13b's term through FLIP: 4 108, 7 780, 11 067 after substeps 1 to 3 of the rested scene 1, 33 208 at substep 12, to a terminal 52 000 to 54 600 q a tick (0.80 to 0.83 cells a tick). Row crossings in scene 1 as the test: substeps 22, 39, 53, 67, 81, 95.

**B.** The settle stage's swap, twice a substep: `S-swap (3,4)>(3,5)` and `(3,5)>(3,6)` in substep 1, rows 6 to 8 in substep 2, 8 to 10 in substep 3. One swap in the phase of even rows and one in the phase of odd rows, as the builder check read. 41 swaps for 41 rows in scene 2 and no other law. The tracer's velocity is 0 throughout. Nothing in the swap reads a density beyond its sign or a viscosity, so every pair of substances gives the same 2 rows a substep.

**The first swap of scene 1 under B**, pair a = (3, 4) over b = (3, 5), by S6 and S7. Classes: mercury rho 221 184, water rho 16 384 (`density_q >> 6`). Cell a holds mercury 131 072 and water 917 504, hh = 1 048 576. Cell b holds water 1 048 576, hh = 0. t = 131 072.

- **dcomp**: both fills are 1 048 576 before and after, so e = e' = 0 in both cells and `(e' - e) * (e' + e + w) = 0` each. dcomp = 0.
- **Transfer 1**, mercury a to b:
  - cell a, x = -t: D = 221 184 × (2 × 1 048 576 + 0 + 2 × 131 072) + 2 × (16 384 × 917 504) = 551 903 297 536; x × (D + rho × x) = -131 072 × (551 903 297 536 - 28 991 029 248) = -68 539 156 829 044 736.
  - cell b, x = +t: D = 0 + 2 × (16 384 × 1 048 576) = 34 359 738 368; 131 072 × (34 359 738 368 + 28 991 029 248) = 8 303 511 812 964 352.
- **Transfer 2**, water b to a, on the sums transfer 1 left (a: mercury 0, water 917 504; b: mercury 131 072, water 1 048 576):
  - cell a, x = +t: D = 16 384 × (2 × 1 048 576 + 0 + 2 × 917 504) = 64 424 509 440; 131 072 × (64 424 509 440 + 2 147 483 648) = 8 725 724 278 030 336.
  - cell b, x = -t: D = 16 384 × (2 × 131 072 + 2 × 1 048 576) = 38 654 705 664; -131 072 × (38 654 705 664 - 2 147 483 648) = -4 785 074 604 081 152.
- **dgrav** = -68 539 156 829 044 736 + 8 303 511 812 964 352 + 8 725 724 278 030 336 - 4 785 074 604 081 152 = **-56 294 995 342 131 200**.
- The whole forms agree: grav2 before 131 871 026 588 942 336, after 75 576 031 246 811 136. It is also -2 × t × (rho_mercury - rho_water) × FRAC_ONE.
- **The probe prints** (`logs/sink/B/1_rested.log`, FIRSTTAKE): `S-take kind 3 dcomp 0 dgrav -56294995342131200 | pair (3,4)|(3,5) fill_a 1048576 fill_b 1048576 class sums a [131072, 917504] b [0, 1048576] rho [221184, 16384]`. Equal.
- The moves are refused first (each puts a cell over a cell, dcomp > 0). The exchange of one for one ties with the swap and the swap is first.
- Same check on the grain under BX: the probe prints dgrav -854 165 915 959 296 = -2 × 16 573 × (40 960 - 16 384) × 1 048 576.

## 4. What B does not do, and the exchange with change

**The hang.** A whole swap or exchange keeps both cells exactly full only when the amounts crossing each way are equal. Three cases break that.

- **The small grain.** A 16 573 q grain over cells of eighths: a swap with an eighth or an exchange for one would put 114 499 q too much in one cell. Compression is compared first, so both are refused. No share exists either: a share needs a particle of the grain's own key below. It stays for 200 ticks, the pool asleep.
- **The cell of mercury.** In substep 1 horizontal swaps spread it to the neighbour columns. From substep 2 horizontal exchange shares level the mercury between neighbouring cells and leave particles of 49 152, 38 912, ... then 389 916 q. No group of eighths equals those, and there is no mercury below for an exchange share. Two particles that stayed whole are at the floor in 21 substeps; the rest hangs.
- **Under the pace.** Every particle waits near the top long enough to be shared out, so none arrives. In the family the same thing lowers strict sorting from 23 to 12.

This is also why spike 3's strict sorting was 21 of 58.

**The exchange with change (`SPIKE_CHANGE=1`), as built.** Inside S8's walk, for particle i (amount `a_i`) of the source cell and another class `kc` of the other cell:
- When the walk's sum passes `a_i` at the m-th particle `j_m`, let `need = a_i` less the sum of the first m - 1.
- When `0 < need < amount[j_m]`: the receiver is the smallest particle of `j_m`'s key among the source cell's taking-part particles other than i and the m - 1 that cross, with `amount + need` within the ceiling. None: no candidate.
- Value: dcomp = 0 (the fills stand), dgrav = `td(k_i, a_i)` then `td(kc, -a_i)` (signs reversed for b to a).
- It is a candidate only when no compression-lowering candidate is the best so far, and comes after the tries of the same (i, kc), so a fitting swap or exchange wins the tie.
- Applied: i mirrors across the face, the m - 1 mirror back, and `j_m` passes `need` to the receiver by S14's share.
- Never in a loud pair; every particle in it takes part.

What it does: the grain sinks (41 exchanges with change for 41 rows), the cell of mercury arrives whole, and the family sorts strictly in 58 of 58 with no unsorted amount at all (BX; AX leaves 5 108 q in one outside scene). Exchange shares fall from 73 800 to 19 210 over the family. `a3:5`, awake in every earlier variant but WU, rests under BX and AX (late).

One limit by reading, not met in a run: a particle whose cell holds no particle of the other class's key, with m = 1, has no receiver.

## 5. The pace as built (`SPIKE_SINK=1`, the form kept)

**Where it acts.** In a vertical pair holding more than one class, on candidates that leave compression as it is and lower gravity:
- the swap, the exchange and the exchange with change wait;
- the exchange share is capped.

Horizontal pairs, moves, shares within a class and anything that lowers compression are untouched.

**The rate**, for the candidate's two classes h (denser) and l, in `POS_ONE` quanta (65 536 a cell) a substep:
- `g = SINK_Q * (rho_h - rho_l) / rho_h`, floored, rho the class densities (`density_q >> 6`).
- The medium is the one of the two classes with the larger amount in the pair's two cells (a tie: the more viscous). `v` is the largest `viscosity_q` among its particles in the pair.
- When `v > SHARE_PACE_Q` (157 286, S12's constant): `g = g * SHARE_PACE_Q / v`, floored.
- `g = max(1, g)`.

**The one constant.** `SINK_Q` = 10 922 = floor(2 × 65 536 / 12): two cells a tick at full contrast through a liquid no thicker than `SHARE_PACE_Q`. Reason: with S12's fraction for water (1/2) it gives mercury in water 5 056 a substep, 60 672 q a tick, where stage 13b's terminal figure is 20 × 3 033 = 60 660.

**The rates it gives**, g a substep, substeps a row, cells a tick measured:

| | g | substeps a row | measured | V0 |
| --- | --- | --- | --- | --- |
| mercury in water | 5 056 | 13.0 | 0.92 | 0.80 |
| mercury in acid | 3 670 | 17.9 | 0.67 | 0.76 |
| mercury in oil | 2 201 | 29.8 | 0.40 | 0.80 |
| sand in water | 3 276 | 20.0 | 0.60 | 0.49 to 0.53 |
| water in mercury | 10 112 | 6.5 | 1.84 | 0.74 |
| oil in water | 1 092 | 60.0 | 0.195 | 0.08 |

V0 has no viscosity in its rate, and its oil hardly rises: row 70, 68, 61, 54 at ticks 50, 100, 150, 200.

**The credit (form 1).**
- The holder is the upper cell's particle of the candidate: the swap's particle of a; the exchange's one particle when it goes a to b; the first particle of the group when the one goes b to a.
- The first time in a phase a paced candidate of a holder is valued, its credit is read from `W_RESERVED_0` and g is added.
- The candidate is admitted when the credit is at least `POS_ONE`. Else it is no candidate and the pair is marked waiting.
- When a paced candidate is taken its holder pays `POS_ONE`, and g more when the pair's upper row is even (after a passage in the phase of even rows the particle is an upper particle again in the odd phase of the same substep and would gain twice).
- At the pair's end every credit is stored, held within one cell either way. An upper particle that valued no paced candidate has its credit set to 0.
- A waiting pair sets the changed flag, so a pool with a passage pending is awake.
- With the credit every upper particle is valued on its own; the first-of-its-key shortcut would make a blob pass one particle at a time.

**The exchange share's cap (all three forms).** `t = max(1, min(t, FRAC_ONE * g / POS_ONE))`, the amount a full cell passes in a substep at the pace, and both keys are marked paced for the phase.

**Form 2, the clock.** No stored word. With n = tick × 12 + substep, a paced candidate is open in the substep where `floor((n + 1) * g / POS_ONE)` passes `floor(n * g / POS_ONE)`, in the vertical phase whose upper row has that count's parity (one row a firing). A waiting pair sets the flag.
- Same steady rates as the credit.
- The first move depends on where the clock stands and on the row's parity: substep 20 or 26 against 13 in scene 1, so 0.62 and 0.79 cells a tick over six rows.
- Every tracer of one pair of substances steps in the same substep.

**Form 3, the cap alone.** Paces only the exchange share. Every whole tracer stays at 2 rows a substep.

**Why the credit.** It is the only form that gives the stated rate to each particle from the substep it starts.

**On the GPU.**
- The credit: one particle word that exists (`W_RESERVED_0`; hashed and saved with the buffer), read and written by the pair's own thread for its own two cells, so order-free (the reversed walk is equal). The changed flag by the OR the stages already use. No clock.
- The clock: no word, but the tick and substep indices as inputs to the stage, and the same flag.
- Arithmetic for both: products under 2^35, one-word divisions.
- The exchange with change: the same writes as a share.

## 6. What surprised me

1. **B's sink is not "up to 24 cells a tick" for some things; it is 2 rows a substep for everything that fits, and nothing at all for what does not fit.** The second half is the larger fact.
2. **The pace alone makes sorting worse** (A against B: strict 23 to 12, a column with 1 143 339 q out of place, 2 155 slivers against 662). A is not a usable option without the exchange with change.
3. **With the exchange with change, strict sorting returns** (58 of 58 in both arms). Spike 3's conclusion that shares give strict sorting up, and with it C3's tolerance, was an effect of this missing candidate.
4. **The 1024 q band (C1) did break C3 on the family**, as the design's risk 1 feared: unsorted amount within a 64th in 42 of 58 at 1024 q against 56 at 256 q. With the change it is 58 of 58. The band's cost in flatness stays: surface within a 64th in 31 to 43 of 66 scenes at 1024 q against 59 at 256 q.
5. **In the sandbox's pours the pace changes little**: sorted 16 against 21 and 22 against 22 ticks after the stop; asleep is set by the share tail (109 against 91, 71 against 62). The pace is a choice about deep quiet liquid.
6. **Under the pace a waiting tracer creeps** at about 6 000 q a tick by the flow, and the pool is awake for the whole passage (511 waiting pair-phases in scene 2, 7 350 in the water-on-mercury pour).
7. **V0's oil in water**: two rows in the first 100 ticks. Oil's buoyancy term is 3276 × 0.2 = 655, the rest speed itself; that the rest rule is what holds it is my reading, not traced.
8. **`lay:4:m` stays awake under B, A and AX**; BX rests it 91 ticks after the stop.

## 7. What the owner is choosing between, on these facts

- **Without the exchange with change there is no choice.** B leaves irregular amounts hanging or stuck and A leaves more.
- **With it:**
  - BX: anything out of place crosses 41 rows in under 2 ticks, alike for every substance.
  - AX: it crosses at a speed set by the two densities and the medium's viscosity, 0.2 to 1.8 cells a tick for the registry's liquids, near stage 13b's for mercury in water.
- **Costs measured:** equal sorting (58 of 58), equal rest counts (58), median wait 24 against 25, one-liquid behaviour identical, a stored word and an awake pool while anything passes (AX).
- **If the pace is taken, three choices in it are mine and are the owner's to correct:** the medium as the pair's majority class, the holder as the upper particle, and `SINK_Q` aimed at 13b's mercury-in-water figure.

## 8. Files (under `W/spike-4/`)

- `spike.diff`: the worktree against `1eb324e` (62 files; checked equal to the worktree's final state).
- `logs/sink/<arm>/<scene>.log` for V0, B, A1 (= A), A2, A3, BX, AX: `SUB` lines (row, `pos_y`, `vel_y`, amount and the laws, every substep of the first 3 ticks), `TICK` lines (row and the tracer's amount by row, every tick), `CROSSINGS` (substep and law of every crossing), `FIRSTTAKE`, `RESULT`. Tables: `logs/sink_table.md`, `logs/sink_table_forms.md`.
- `logs/B`, `A`, `BX`, `AX`: `family_*.log`, `extra.log`, digests; `pour_*.log` for B and A. `logs/family_table.md` (every scene), `logs/sizes_table.md`.
- `logs/pour2/<arm>/water_on_mercury.log`, `mercury_into_water.log`; `logs/frames_mw_*.txt`, `frames_wm_*.txt`; `logs/frames_B.txt`, `frames_A.txt` (the one-liquid mercury pour).
- `logs/scn`, `logs/visc`, `logs/reverse`.
- `tools/`: `variants.sh` (B, A1, A2, A3, BX, AX), `run_sink.sh`, `run_pour2.sh`, `sink_table.py`, `status.sh`, and spike 3's runners repointed.
- New in the worktree: `tests/probes/spike_sink.gd`, `tests/probes/spike_pour2.gd`; in `src/liquids/twin/stage_settle.gd` the `S-take` trace line, the pace and the exchange with change; in `liq_spike.gd` `SPIKE_SINK`, `SPIKE_SINK_Q`, `SPIKE_CHANGE`; in the driver the clock's index.
- No process of mine is left running.
