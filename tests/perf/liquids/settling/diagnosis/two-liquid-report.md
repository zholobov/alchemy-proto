# Two-liquid settling failures: diagnosis

Diagnosis seat's report, 2026-12-14. Task: the settling plan's Task 14 failures in two-liquid scenes (brief: `.superpowers/sdd/2026-11-23-liquid-settling/diagnosis/two-liquid-brief.md`). Tree: `feature/liquids` at 58e9400 with the working tree's uncommitted work, as found. **Nothing in the repository was changed**: no tracked or untracked project file edited, no git command that writes. My scripts, logs and notes are under `.superpowers/sdd/2026-11-23-liquid-settling/diagnosis/two-liquid/`; every changed law was tried only on the copy at `/private/tmp/claude-501/s/920716249564/scratchpad/diag2/tree/`.

**Status: DONE for the causes; four things are not explained (section 4).**

Paths of logs below are relative to `.superpowers/sdd/2026-11-23-liquid-settling/diagnosis/two-liquid/` unless they begin with `tests/`. Arms: M1 = R24 on, size rule on (the law in force); M2 = R24 off; M3 = size rule off. All my runs are under M1 unless an arm is named.

## 0. Each failure, its cause and its standing

| failure | cause | what kind | standing |
| --- | --- | --- | --- |
| K1 outside, `lay:4:m` awake at 300 (all arms) | C1: the head steps where the top row's cells change type at half a cell; the scene's rest level is half a cell exactly | design defect in laws the settling design kept (risk 4, in a two-liquid form the design does not name) | **proven by experiment** (E1, E2, E3a) |
| H8 `game:poured` not at rest at 90 nor 240 (all arms) | C1: water alone is 0.4545 of a cell in row 68; a bead of mercury lifts a cell over half, and a FLUID cap draws more mercury up | the same | **proven by experiment** (E3b; X7 for the lifting) |
| Interface row missing in 39 / 16 / 25 of 47 (M1 / M2 / M3); `a1` | C2 keeps a bead and a pocket apart for good; C1 and the pour's stream make them | the gate asks for something the laws never gave (a 64th under a grain of one particle); C1's part is the design defect above | C2 **proven by experiment** on hand-built states (X1..X6), supported by end states in the scenes; C1's part in `a1` **proven by experiment** (P1's trial: 139815 q to 37821 q) |
| H8 layering clause, `game:laid_scaled` under M1 | C2 | the gate asks for something the laws never gave | **supported by traces only** for this scene; why M3 meets it is **not explained** |
| K8 `pour2:mw` sorted +59 under M1 | C3: one bead on a ledge carried off it by a whole swap, one tick of 67988 q unsorted at +58 | the gate asks for something the laws never gave (C6's drop, and a clock that one particle resets) | **supported by traces only** (the event itself, a substep at a time) |
| K8 `pour2:wm` asleep +126 under M1 | C4: the top row is under half a cell, has no head, and levels by shares alone; M1's pool froze in a one-way slope of 45 columns | design defect (the same type rule as C1) against a floor that does not grow with the vessel | **supported by traces only** |
| K8 `pour2:wm` sorted +36 under M2 | single particle-sized amounts late (118751 q at +35), as C3 | as C3 | **a guess** (read from the arm's log; not traced) |

No code defect was found in any of the five: in every decision traced, the stage did what its S-clauses say.

## 1. The causes

Four causes carry the five failures. Two of them (C1, C2) carry four of the five and feed each other; the other two (C3, C4) are each one clause of K8.

Figures used throughout: gravity a substep g = `GRAVITY_SUBSTEP_Q` = 3276; mercury and water are 14155776 and 1048576 in density_q, classes (density_q >> 6) 221184 and 16384, ratio 13.5; a cell = `FRAC_ONE` = 1048576 q; a 64th = `SIZE_MIN_Q` = 16384 q; half a cell = `FLUID_FILL_Q` = 524288 q.

### C1. The head steps where the top row's cells change type, and over a dense liquid the step is thirteen times a cell of water and has the wrong sign

**Standing: proven by experiment (X7, E1, E2, E3a, E3b).**

**Failures it carries:** K1 outside `lay:4:m` (awake at 300, all arms); H8 `game:poured` (not at rest at 90 nor 240, all arms). It also makes the beads and pockets that C2 then keeps (interface row, H8's layering clause).

**The deciding law.**

- `src/liquids/twin/stage_density.gd:78`: a cell is `TYPE_FLUID` when `fill_all >= FLUID_FILL_Q`, else AIR (liquids design 6.1, stage 3c; the settling design keeps it and names its one-liquid consequence as risk 4: "a top row whose cells straddle half a cell carries a whole cell's head or none by turns").
- `src/liquids/twin/stage_gradient.gd:82-86` (`_loss`, stage 9) and `src/liquids/twin/stage_jacobi.gd:98-102` (`terms`, stage 8): a face between two FLUID cells weighs the mean of their `inv_rho`; a face between a FLUID cell and an AIR cell weighs the FLUID side's `inv_rho` alone, with p = 0 on the AIR side, whatever the AIR cell holds.

**The integers.** Take a full row of mercury under a thin layer of water. At rest a vertical face loses g, so:

- under an AIR cap (water under half a cell): p(mercury cell) = g x 13.5 = **44226**: the face weighs mercury for the whole cell-to-cell distance, as if the cap's water were not there;
- under a FLUID cap (water at half a cell or more): p(water cell) = 3276 and p(mercury cell) = 3276 + 2g / (1 + 1/13.5) = **9376**.

So the pressure in the mercury row steps by 34850, 0.79 of a mercury cell's head, at every edge between a FLUID cap and an AIR cap, and it is lower under the deeper water. In one liquid the same edge steps by 3276 (one cell of water's head for one quantum of fill across half a cell: risk 4) with the right sign. Measured: `logs/lay4m_m1_t40.log`, tick 39, row 9: 8424, 9325, 9105, 11849 under FLUID caps, 29571, 40041, 42555 under AIR caps; `logs/pour2_wm_m1_tail.log`, a mercury row under a FLUID row of water: 3273..3278 in the water row and 9372..9378 in the mercury row, the figure above to the unit.

**The smallest state (X7, `hand.gd --waters`, `logs/x7_pump_sign_m1.log`, `logs/x7_pump_sign_m2.log`).** A bare twin 14 x 7, ring-walled; a row of 12 cells full of mercury, flat, no bead, no pocket, no velocity; above it water, 576716 q (0.55 of a cell) in the left six columns and 471859 q (0.45) in the right six. First tick: caps `FFFFFF......`, p in the mercury row `9334 9295 9183 8919 8504 10629 | 29285 36479 41178 43054 43757 43992`. After one tick 55287 q and 58185 q of mercury stand in the water row at the two columns of the edge; after four ticks 385284 q of mercury are in the water row under FLUID caps (96327, 91687, 197270) and 206900 q of water are in the mercury row under AIR caps (77978, 80944, 47978), and the interface row is gone. With R24 off the start is the same and the amounts smaller (133304 q of mercury up at tick 4). Nothing but stages 3c, 8 and 9 acts on this state: the stream is not needed to dig beads out of a flat interface.

**Why it does not end in the two failing scenes.** A cap flips type when its `fill_all` crosses half a cell, and a bead of mercury counts in `fill_all`:

- `lay:4:m` lays 5.5 cells of water over 11 columns: the rest level is 524288 q, the threshold itself. E1 (`logs/e1_wl{6,7,8,9,10}m_m1.log`): the same lay with 11 x N/16 cells of water rests at tick 26, 26, 24, 25 for N = 6, 7, 9, 10 and is awake at 300 only for N = 8 (59 moving). E2 (`logs/e2_wl8w_m1.log`): the same lay over a floor of **water** (one liquid, level half a cell) is awake at 300 as well (76 moving, 50 type flips in the last tick): the standing churn is the threshold's, not a two-liquid law's; what the mercury adds is the size and sign of the step, the unsorted amount and the beads.
- `game:poured` holds 15 cells of water over row 68's 33 cells: 476625 q a cell, 47663 q under the threshold. A bead of 47663 q or more makes its cap FLUID, a FLUID cap draws more mercury up under it (X7's sign), and the caps of row 68 never agree: `logs/game_poured_m1_rows.log`, ticks 63..149: 9..22 of row 68's 33 cells FLUID, 0..24 type flips a tick, 55..276 particles moving, and the mercury in row 68 between 645386 q and 2284402 q, rising again and again (734545 q at tick 96, 1674365 q at tick 128).

**The confirming experiments (scratch copy only; `logs/e3a_fluid_3_8.diff`, `logs/e3b_fluid_5_8.diff`).** The churn moves with the threshold and with nothing else:

| scratch `FLUID_FILL_Q` | scene | level | result | log |
| --- | --- | --- | --- | --- |
| 524288 (the law) | `lay:4:m` | 1/2 | awake at 300, 59 moving | `logs/e1_wl8m_m1.log` |
| 393216 (3/8) | `lay:4:m` | 1/2 | **asleep at 25**, interface row 8 | `logs/e3a_fluid_3_8_lay_4_m.log` |
| 524288 (the law) | `wl:6:m` | 3/8 | asleep at 26 | `logs/e1_wl6m_m1.log` |
| 393216 (3/8) | `wl:6:m` | 3/8 | **awake at 300**, 74 moving | `logs/e3a_fluid_3_8_wl_6_m.log` |
| 655360 (5/8) | `lay:4:m` | 1/2 | asleep at 25 | `logs/e3b_fluid_5_8_lay_4_m.log` |
| 524288 (the law) | `game:poured` | 0.4545 | 55..276 moving over ticks 63..149 (99 at tick 90, 75 at 149) | `logs/game_poured_m1_rows.log` |
| 655360 (5/8) | `game:poured` | 0.4545 | no FLUID cap in row 68 from tick 78, **no particle moving from tick 84**, asleep at 113 | `logs/e3b_fluid_5_8_game_poured.log` |

Moving the constant is the experiment, not a remedy: it moves the bad level and removes nothing (the 3/8 row above).

**What it is.** A design defect, in laws the settling design left as they were (stages 3c, 8, 9). Risk 4 names the one-liquid form and accepts it; the two-liquid form (the step multiplied by the density ratio, reversed in sign, and a bead that flips its own cap) is not in the design. For `lay:4:m` alone it can also be read as a gate asking what the laws never gave: the scene's rest level is the threshold exactly, and REPORT.md records it awake under spike 4's AX as well.

### C2. Under a lighter liquid the dense liquid's surface is level to one particle and no finer, and the interface clause reads a 64th

**Standing: proven by experiment on hand-built states (X1, X2, X3, X4, X5, X6); in the failing scenes themselves supported by their end states (`logs/a1_m1.log`, `tests/perf/liquids/settling/logs/traces/game_laid_scaled_m1_end.log`, `logs/pour2_wm_m1_tail.log`).**

**Failures it carries:** the interface row (design 10.1 scenario 2; no row in 39 / 16 / 25 of the family's 47 two-liquid scenes); H8's layering clause in `game:laid_scaled` under M1. C1 and the pour's stream make the beads; C2 is why they stay.

**The deciding law.** Three clauses of stage 14b together:

- S7, `src/liquids/twin/settle_choice.gd:93` with `src/liquids/twin/settle_potential.gd:326-331` (`less`): a candidate stands only when its value is strictly under (0, 0); a tie is not taken.
- S10 and S15, `src/liquids/twin/settle_share.gd:242` (a share needs the key held in both cells: `of_a[GIVER] < 0 or of_b[GIVER] < 0` skips it) and the same reading in `exchange_shares` (`settle_share.gd:290`): part of a particle passes only to a particle of its key already in the other cell.
- S17, `src/liquids/twin/settle_whole.gd:484-510` (`_change`): the exchange with change crosses particle i whole; the change is made in the other class.

**The arithmetic.** In a horizontal pair whose fills stand, with h the dense liquid's amounts, the potential is (rho_H - rho_W)(h_a^2 + h_b^2) + rho_W(F_a^2 + F_b^2). Passing t of mercury a to b with t of water back changes it by 2 (rho_H - rho_W) t (t - (h_a - h_b)): a descent for 0 < t < h_a - h_b and exactly 0 at t = h_a - h_b. A lone particle on a level row has h_b = 0 and can only pass whole, t = h_a: the mirror state, value 0, refused by S7. Half of it would descend, and no candidate carries half: there is no receiver in the other cell.

**The smallest state (X1, `hand.gd`, `logs/x1_lone_bead_fluid_m1.log`).** The 14 x 7 twin, the mercury row full but for one pocket of 40000 q of water at (9,5), one particle of 40000 q of mercury at (3,4) in the water row, water 786432 q a cell. The stage's own first choice (`LiqSettle.choose`) and the potential's values, printed before the run:

- the bead's pair to either side: fills 826432 and 786432, class sums [40000, 786432] and [0, 786432]; the choice is a SHARE of water, dgrav -9830400000000;
- the bead's whole move: dgrav **0**; the bead with 40000 q of water back: dgrav **0**; half of it with as much back would be **-163840000000000**, and no candidate is formed for it;
- the bead's pair down: no candidate (the whole move's gravity is -1030792151040000, refused on compression: the cell below is full);
- the pocket's pairs: no candidate.

The pool is asleep at tick 1 with bead and pocket where they were, no interface row. The variants: two particles of 20000 q (X2, `logs/x2_two_particles_m1.log`): one crosses, then two lone beads rest; four of 10000 q (X3, `logs/x3_four_slivers_size_on.log`, `logs/x3_four_slivers_size_off.log`, one hash): they spread to four cells and rest, and the clause is then met only because each is under 16384 q; the bead in the column next to the pocket's (X4, `logs/x4_bead_beside_pocket.log`): it rests there; R24 off (X5, `logs/x5_lone_bead_r24_off.log`): the same; the cap AIR instead of FLUID (X6, `logs/x6_lone_bead_air_cap.log`): the same.

**The same state at a full cell's wall (`logs/pour2_wm_m1_tail.log`, dump at tick 205).** Row 68 is full of mercury at x 33 with a bead of 51897 q above it in row 67; at x 34 row 68 holds 924443 q of mercury and 124133 q of water. The mercury stands 176030 q higher on the left and nothing moves: the full cell holds no water (no exchange share), each of its mercury particles is larger than the step (no whole exchange descends), and the bead above is the mirror state.

**In the failing scenes.** `a1` under M1 (`logs/a1_m1.log`) is asleep at 37 with 139815 q of mercury in row 8, in beads of 42784, 40955, 9739, 11249, 17063 and 18025 q, and 137198 q of water in row 9 in two pockets of 68060 and 68580 q: bead and pocket columns apart. `game:laid_scaled` under M1 ends with a bead of 105352 q at (52,68) and pockets of 131341, 25300 and 7446 q in row 69. The measure (`tests/perf/liquids/settling/settling_measure.gd`, `interface_row`) fails exactly on this pair of facts: a cell with a 64th of the dense liquid in a row above a cell with a 64th of the lighter.

**The arms.** All three arms leave the residue; the clause turns on its grain. `a1` by arm (`logs/a1_m1.log`, `logs/a1_m2.log`, `logs/a1_m3.log`):

| arm | asleep | mercury left in row 8 | cells of it at a 64th or more | water left in row 9 | interface row |
| --- | --- | --- | --- | --- | --- |
| M1 | 37 | 139815 q | 4 | 137198 q | none |
| M2 (R24 off) | 31 | 48238 q | 0 | 47619 q | 9 |
| M3 (size rule off) | 56 | 80317 q | 3 | 69913 q | none |
| size rule without the mend (scratch) | 64 | 87355 q | 2 | 83649 q | none |
| size rule without the division (scratch) | 42 | 31021 q | 0 | 27506 q | 9 |

M2 "has an interface row" in `a1` with 48238 q of mercury above a row holding 47619 q of water, because no single bead reaches 16384 q.

**What it is.** The gate asks for something the laws never gave. The design's own statement of the stage is "flat to one particle and no finer" (6.10) and C6 accepts a lone drop; a particle may hold up to `SIZE_MAX_Q` = 262144 q, sixteen times the clause's 16384 q; and section 14 item 6 of the design records that the clause was "worded as integer facts by the author" and never measured under AX. No code defect was found: X1's choice is the stage doing what S7, S10 and S17 say.

### C3. A lone bead of the dense liquid is carried sideways by a whole swap with a light particle of nearly its own amount; off a ledge it falls a row and reads unsorted on the way

**Standing: supported by traces only** (the event itself, a substep at a time, in the failing arm's own run; not rebuilt as a separate state).

**Failure it carries:** K8 `pour2:mw`, "sorted within 30 ticks of the stop": +59 under M1 (+26, +25 under M2, M3).

**The state and the decision (`logs/pour2_mw_m1_t227.log`; in the sandbox's registry water is substance 5 and mercury 7).** The pool is sorted from tick 197 (+28) and has no velocity from tick 200; only shares run, 20..28 a substep. Row 66 is the top row (x 26..70, water 0.72..0.79 of a cell); rows 67 and 68 span x 29..67 and x 32..64, so (68,66), (69,66), (70,66) are ledge cells over wall. Two lone beads of mercury stand on that ledge inside the water: 67988 q at (68,66) and 66483 q at (69,66): C6's drops.

Tick 227, substep 5: one SWAP (S8, `src/liquids/twin/settle_whole.gd:260`) in the horizontal pair (67,66) | (68,66): the mercury particle p1359, 67988 q, goes to (67,66) and the water particle p398, 67975 q, comes back. The amounts differ by 13 q. The fills before: (67,66) 820427 q; (68,66) 753656 + 67988 = 821644 q, the bead's cell 1217 q the fuller. The mercury's own part of the swap is C2's mirror state, value 0; the whole value of the swap is 13 q of fill passed to the emptier cell, a strict descent by S7, so it is taken. (The swap needs a water particle whose amount lies within the fills' difference under the bead's: here in 66771..67988 q. The water's particles there are all near 68000 q and the shares of the tail change them by hundreds of q a substep, so such a particle turns up by chance.)

At (67,66) the bead stands over water and not over wall: R24 no longer counts it as supported, its cell reads its own weight, the cell's particles gain speed (740 at substep 6 to 3111 at substep 11: the arm's "10 moving, top 3111"), it swaps back and forth between the two cells (substeps 7, 8, 9) and sinks one row. At the end of tick 228 it is 67988 q at (67,67), the ledge cell of the next step down. While it stood over water its column read unsorted 67988 q: one tick, +58, which alone makes the arm's "sorted from 228 (+59)".

**The same kind of event in the other pour.** `pour2:wm`'s late unsorted ticks in the arms' own logs are single amounts of a particle's size out of a pool that is otherwise sorted: under M1 100800 q at +25 and 32004 q at +28 (sorted +29); under M2 32083 q at +33 and 118751 q at +35 with 39 particles moving (sorted +36, over the floor). These were not traced a substep at a time.

**What it is.** The gate asks for something the laws never gave. C6 accepts the drop on the ledge; no law holds it there; S8 with S7 moves it for any strict descent, however small, and K8's clock reads a bead in passage as the pool unsorted. Under M2 and M3 no such passage falls after +30 in `pour2:mw`; nothing in the laws forbids one.

### C4. A top row under half a cell carries no head, so a slope in it is levelled by shares alone: a diffusion whose time goes with the square of the slope's length

**Standing: supported by traces only** (two arms' dumps and the rates between them; no changed-law experiment was run on the pour).

**Failure it carries:** K8 `pour2:wm`, "asleep within 100 ticks of the stop": +126 under M1 (+95, +57 under M2, M3). The same tail is in `game:poured` once C1 is taken out of it (`logs/e3b_fluid_5_8_game_poured.log`: no particle moving from tick 84, spread 175840 q falling to 51264 q by shares, asleep at 113).

**The deciding law.** The other side of C1's type rule (`stage_density.gd:78`; `stage_gradient.gd:82-86` with p = 0 on an AIR side): an AIR cell has no pressure, so the solve cannot see how much a top-row cell under half a cell holds. What is left to level such a row is S10's share (`src/liquids/twin/settle_share.gd:219`), pair by pair, to S11's dead band (`SHARE_MIN_Q` 1024, line 256) at S12's pace (water passes half of t a share, one paced share a pair a phase).

**The state (`logs/pour2_wm_m1_tail.log`, ticks 204..206, dump at 205).** No particle has velocity (none since +36). Row 66 is the top row, 45 cells (x 26..70), every one AIR: water 194657 q at x 26 rising one way to 489615 q at x 70, under half a cell everywhere. p is 0 in row 66 and 3273..3278 in every cell of row 67: no gradient. The surface is a one-way slope of 294958 q end to end, about 6500 q a column, standing still. A tick takes 503..505 SHAREs and the spread falls about 5000 q a tick (294209, 289533, 284315). In a straight slope each cell gives on one side what it gets on the other, so only the ends change: with a quarter of the difference passed a pair a substep the time constant of 45 columns is about 45^2 / (pi^2 / 4) = 820 substeps, 68 ticks; the arm's log shows about 56 (315514 q at tick 200, 263900 q at 210).

**Why M3 is sooner (`logs/pour2_wm_m3_tail.log`, dump at 177).** The same row, the same laws at work (509..510 SHAREs a tick, row 66 all AIR), but the pool froze in another shape: a valley, 402688 q at x 26, 263216 q at x 46, 449181 q at x 70: two slopes of about 22 columns. Its spread falls 12000 q a tick. Half the length, a quarter of the time: M3 +24..+57, M1 +36..+126. The arms' difference in this clause is the shape the pool stopped in, not a law that differs between them.

**What it is.** A design defect of the same law as C1 (the half-cell type gives "a whole cell's head or none", risk 4), read against a gate whose floor (100 ticks) does not grow with the vessel: the family's 11 columns level in about 25 ticks by the same shares (`logs/base_wl6w.log`: asleep at 24), the sandbox's 45 columns need sixteen times as long for a slope of the whole width.

## 2. Which failures share a cause, and the ranking

**Shared.**

- `lay:4:m` and `game:poured` are one cause, C1, in one form: a top layer of the lighter liquid whose level stands at the type threshold (exactly, or within one bead of it).
- The interface row, `a1` and H8's layering clause are one cause, C2, fed by C1: C1 (and the pour's stream) lifts the dense liquid out of its row as beads and lets the lighter one in as pockets; C2 is why a bead and a pocket columns apart never meet.
- `pour2:mw`'s late unsorted tick (C3) is C2's bead once more: the lone particle is the mirror state for its own class, so what moves it sideways is a candidate valued by the other liquid's fill alone (there a swap worth 13 q).
- `pour2:wm`'s long tail (C4) is the other face of C1's law: at half a cell the head is whole, under it there is none.

So one law of the liquids design (the cell's type at half a cell, and the FLUID|AIR face that reads one side only) is under four of the five failures, and one property of stage 14b (level to one particle) is under three.

**Ranked, with the measurement.**

1. **C1** decides the two failures of rest outright: with the threshold moved off the level `lay:4:m` is asleep at 25 (awake at 300) and `game:poured` has no particle moving from tick 84 (55..276 moving over ticks 63..149 under the law in force). It is also the larger maker of the interface residue where both makers act: in `a1`, 139815 q of mercury is left above the row under the law in force and 37821 q with C1's step taken out (P1's trial), so about 73 % of that residue is C1's and the rest the stream's.
2. **C2** decides whether what is left counts: with the lone particle allowed to halve (P3's trial at 32768 q) `a1`'s 139815 q becomes 48955 q in no cell at a 64th. Without C2 the clause would be met whatever made the beads; without C1 it is met in `a1` and still unmet in `game:laid_scaled` (252404 q in 7 cells under P1) and `game:poured` (389716 q in 12 cells under P1).
3. **C4** is 90 ticks of one clause in one scene (and about 25 ticks of `game:poured`'s way to sleep once C1 is out).
4. **C3** is one tick of one clause in one arm.

**The arms.** What the two switches do to the counts is only partly explained (section 4). What the experiments show:

- R24 on lets C1 lift more: X7 lifts 385284 q by tick 4 under M1 and 133304 q under M2. R24 counts a bead that is "supported" as its medium (`src/liquids/twin/stage_mass.gd:51`, `LiqBuoyancy.rests_in_medium`), so a bead over the full mercury row weighs as water and nothing but stage 14b brings it down. This agrees in direction with M2's 16 scenes against M1's 39, and with `a1` (48238 q under M2, 139815 q under M1). Standing: supported by X7 and `a1` only.
- Neither half of the size rule orders the outcome. `a1`: both halves 139815 q (no row), mend only 31021 q (row), division only 87355 q (no row), neither 80317 q (no row). `game:laid_scaled`:

| variant | asleep | mercury in row 68 | cells of it at a 64th | water in row 69 | cells of it at a 64th | layering / interface |
| --- | --- | --- | --- | --- | --- | --- |
| M1 (`tests/perf/liquids/settling/logs/traces/game_laid_scaled_m1_end.log`) | 94 | 209914 q | 1 (105352) | 164087 q | 2 (131341, 25300) | unmet |
| M3 (`.../game_laid_scaled_m3_end.log`) | not read | 104317 q | 4 (largest 21495) | 41260 q | 0 (largest 9645) | met |
| size rule without the mend (`logs/sw_nomend_game_laid_scaled.log`) | 94 | 176324 q | 5 | 96867 q | 2 | no row |
| size rule without the division (`logs/sw_nodivide_game_laid_scaled.log`) | 96 | 173041 q | 1 | 78445 q | 3 | no row |
| P1 (`logs/p1_face_game_laid_scaled.log`) | 92 | 252404 q | 7 | 97365 q | 2 | no row |

Every variant keeps 100..250 k q of mercury above the row. M3 meets the clause because all its water below happens to lie in amounts under a 64th, not because it has no residue.

## 3. Proposals

**Everything in this section is a proposal. Nothing here is built in the repository.** Each trial below was run on the scratch copy only (`/private/tmp/claude-501/s/920716249564/scratchpad/diag2/tree/`), behind a switch read from the environment (`scratch_switches.py`, the copy's diff in `logs/scratch_switches.diff`); with no switch set the patched copy gives the repository's `a1` to the hash (`logs/sw_control_a1.log`, -448086488805750379). A trial is a handful of scenes under my tracer, never an arm: no gate of the probe was re-measured under any proposal, and no proposal was tried against the eruption, the sealed box, the still column, the sinks, the vessel or the GPU.

### P1. The face law: a face reads the matter on both of its sides (for C1): run

**The law.** A face between a FLUID cell and an AIR cell that holds matter weighs the mean of the two cells' `inv_rho`, as a face between two FLUID cells already does; only a face onto an empty AIR cell weighs the FLUID side's alone. Two places: stage 9's `_loss` (`stage_gradient.gd:82-86`) and stage 8's `terms` (`stage_jacobi.gd:98-102`). It is keyed to nothing: no substance, row or scene; integers only.

**What it does to the figures.** Under an AIR cap of water the mercury cell reads 2g / (1 + 1/13.5) = 6100, and under a FLUID cap 9376: the step falls from 34850 to 3276, the one-liquid step, with the one-liquid sign. In one liquid both sides hold the same `inv_rho` but for the floor in stage 3c's rho (none for water, whose density is a whole cell; at most a unit of rho for mercury), so the mean is the side's own: a one-liquid pool of water is the same state to the bit.

**Its effect (scratch, `DIAG_FACE=1`).**

| scene | the law in force | under P1 | log |
| --- | --- | --- | --- |
| X7, the flat interface under split caps | step 34600 in the mercury row; 385284 q of mercury lifted by tick 4 | step about 3200 (`9325 ... 6099`); nothing lifted in ticks 0..4; then 40..65 k q once the water has levelled to the threshold itself (the scene's mean is half a cell) | `logs/p1_face_x7.log` |
| `a1` (failing: no interface row) | asleep at 37; 139815 q of mercury in row 8, 4 cells at a 64th or more; no row | asleep at 37; 37821 q, no cell at a 64th; **interface row 8** | `logs/p1_face_a1.log` |
| `lay:4:m` (failing: awake at 300) | 59 moving at 300 | **asleep at 107**; no interface row (180298 q in 2 cells) | `logs/p1_face_lay4m.log` |
| `game:poured` (failing: not at rest at 90, 240) | 55..276 moving over ticks 63..149 | **no particle moving from tick 85**, asleep at 105; residue 389716 q in 12 cells, no interface row | `logs/p1_face_game_poured.log` |
| `game:laid_scaled` (failing: layering) | asleep at 94, layering unmet | asleep at 92; residue 252404 q in 7 cells of row 68, 97365 q of water in row 69: **layering still unmet** | `logs/p1_face_game_laid_scaled.log` |
| `wl:6:w`, one liquid, passing | asleep at 24, hash -4724373754082223814 | the same hash | `logs/base_wl6w.log`, `logs/p1_face_wl6w.log` |
| `wl:8:w`, one liquid at the threshold | awake at 300, hash -1279606487758873630 | the same hash | `logs/e2_wl8w_m1.log`, `logs/p1_face_wl8w.log` |
| `pour:Water`, the one-liquid pour, passing | asleep at 107, hash 5142325462733846033 | the same hash, the same line every tick | `logs/base_pour_water.log`, `logs/p1_face_pour_water.log` |

So P1 ends C1's two-liquid churn and takes most of `a1`'s residue with it; it does not touch C2 (the residue that is left stays) and does nothing for one liquid at the threshold (risk 4 stands as accepted).

**What it risks.**

- Gas. An AIR cell that holds a gas particle has a very large `inv_rho`; the mean with it makes the face nearly weightless. The trial's scenes hold no gas. The law may have to read liquid matter only, or the eruption, the trap and the sealed box must be measured under it.
- The word bound of stage 8. `stage_density.gd`'s header bounds a FLUID cell's `inv_rho` by 532709121 "which is what stage 8's weight sum asks"; an AIR cell's may reach 1057222719, and four faces' means can then pass a signed word. The bound has to be re-derived or the AIR side's term held to the FLUID bound.
- The GPU. The pressure and gradient shaders carry the same two rules; parity tests pin them.
- `lay:4:m` rests at 107, not within 50; K4's and K3's figures for it were not read.
- Not measured: every gate of the probe; the two-liquid pours (`pour2:*`: about 15 minutes a run, not spent).

### P2. Moving `FLUID_FILL_Q`: run, and not a remedy

E3 is the trial: at 3/8 `lay:4:m` rests and `wl:6:m` (level 3/8) no longer does; at 5/8 `lay:4:m`, `a1` and `game:poured` rest and a level of 5/8 would not. Any constant has its level. Named here so that it is not tried again as a fix.

### P3. The lone split: a particle alone of its key in its cell divides at the boundary (for C2): run, mixed

**The law.** In the sized walk of the boundary, a particle that is the only one of its key in its cell and holds at least q also halves (beside the division above `SIZE_MAX_Q`). Two halves in one cell are no longer the mirror state: one crosses (X2), and a bead thins until its parts are under q.

**Its effect (scratch, `DIAG_LONE_SPLIT=q`).**

| q | scene | the law in force | under P3 | log |
| --- | --- | --- | --- | --- |
| 16384 | X1, the lone bead | asleep at 1, bead 40000 q in place, no row | bead and pocket each become 4 x 10000 q over four cells, asleep at 3, interface row | `logs/p3_lone_x1.log` |
| 16384 | `a1` | asleep at 37, no row | **never asleep in 200 ticks** (no particle moving, but a boundary reshapes every tick: halves under a 64th are slivers, the mend joins them, the split halves them again); no row (73093 q in 2 cells) | `logs/p3_lone_a1.log` |
| 16384 | `wl:6:w`, one liquid, passing | asleep at 24, 87 particles | asleep at 23, 89 particles, another hash | `logs/p3_lone_wl6w.log` |
| 16384 | `pour:Water`, the one-liquid pour, passing | asleep at 107, 702 particles | asleep at **134**, 807 particles, another hash | `logs/base_pour_water.log`, `logs/p3_lone_pour_water.log` |
| 32768 | `a1` | asleep at 37, no row | asleep at **69**; 48955 q in row 8, no cell at a 64th; **interface row 8** | `logs/p3_lone32_a1.log` |

q = 16384 is refuted as it stands: it fights the mend. q = 32768 (halves are not slivers) meets the clause in `a1` at the price of 32 ticks, and by its own arithmetic leaves beads of up to 32767 q, so it cannot meet a clause of 16384 q in general; `a1` passed because its beads happened to end smaller.

**What it risks.** It changes one-liquid states (C6's lone drop on a ledge becomes a film; `wl:6:w` differs; the one-liquid pour sleeps 27 ticks later with 105 more particles at q = 16384); it adds particles and boundary work; "no boundary after a first sleep moves a live count" (REPORT.md) held under the law in force and was not checked; the sliver set's gates and K1's counts were not measured. I do not recommend it on this evidence.

### P4. The clauses read at the laws' grain (for C2, C3, C4): not run (a ruling, no law)

Where the finding is "the gate asks what the laws never gave", the cheapest remedy is the controller's wording, not a law:

- the interface clause (design 10.1 scenario 2; H8's layering): 16384 q is under the particle's grain. Either the clause reads the stage's own promise (a row above which no cell holds a particle's worth of the dense liquid: one particle, or `SIZE_MAX_Q`), or it stays and a law is asked for (P5);
- K8's "sorted from": a single particle in passage (67988 q for one tick) resets the clock. The clock could read the pool (an unsorted amount above one particle's), or C3 could be closed by a law (P6);
- K8's "asleep within 100 ticks": the share tail's time goes with the square of the top row's width (C4); a floor measured on 11 columns does not carry to 45.

Risk: a loosened clause can hide a real regression of sorting; each rewording needs its own measured floor.

### P5. A share may found its receiver (for C2): not run

**The law.** Where the potential strictly descends for part of a particle and the other cell holds no particle of its key, the part passes all the same and stands there as a new particle (S10 and S15 without the receiver's condition; the dead band and the pace as they are). X1's figure for it: half the bead with as much water back is -163840000000000 where the whole is 0. It levels a bead as shares level one liquid, to the dead band, and lets a full cell shed into a short neighbour (the wall of C2).

**What it risks.** It makes particles inside stage 14b: a slot of the pool in the middle of a substep (the boundary alone does that today, R108), a GPU stage that allocates, slivers by the thousand unless the mend follows, and C6's drop on a ledge turning into a film, which changes one-liquid states and the sliver set. It is the largest change on this list. Not tried: it is not cheap.

### P6. The dead band for whole candidates between classes (for C3): not run

**The law.** A swap or exchange of two classes stands only when its descent is at least what a share of `SHARE_MIN_Q` between the same two cells would be (S11 read for whole candidates). C3's swap descended by 13 q of fill.

**What it risks.** A sorting that proceeds by small strict descents would stop short: K4 and the sink set would have to be measured. It also leaves the bead on its ledge for good, which is C6 and not a fault. Not tried.

### P7. A head for a top row under half a cell (for C4, and the one-liquid half of C1): not run

The sub-cell free surface (the AIR side's p = 0 placed at the surface and not at the cell's centre) gives a part-filled top row its own head: the slope of C4 would level by pressure and the step of risk 4 would shrink with it. The design already weighed it and did not adopt it (K15: the erosion's landing cell reads 41309 against 64210 needed). Named for completeness; nothing here changes that finding.

### What I would rule on first

P1 is the only law on this list with a measured effect on three of the failing scenes and none on one liquid, and its risks are bounded and nameable (gas, the word bound, the shaders). It does not close the interface clause by itself: with C1 gone the residue is smaller but C2 still keeps what the pour's stream leaves (`game:poured`, `game:laid_scaled` under P1). The clause then needs P4's wording or P5's law; that choice is a design decision and I have run neither.

## 4. What could not be explained

1. **Why M3 meets `game:laid_scaled`'s layering clause and M1 does not.** Both leave the residue (table in section 2); M3's pockets are all under a 64th. Taking either half of the size rule out alone does not give M3's outcome, so the difference is not one half's doing. I have no decision of the stage that separates the two runs.
2. **The arms' counts of the interface row over the family (39 / 16 / 25).** I did not re-measure the arms scene by scene (the brief rules it out). The direction of R24 is supported by X7 and `a1`; the size rule's 39 against 25 is not explained: in `a1` its two halves pull opposite ways and in X3 the rule on and off give one state to the hash.
3. **Why a poured pool freezes in the shape it does** (`pour2:wm`: a one-way slope under M1, a valley under M3). C4 explains the tail's length from the shape; the shape itself comes out of the pour's last moving ticks and was not traced.
4. **`pour2:wm`'s late unsorted ticks** (M1 +25 and +28, inside the floor; M2 +33 and +35, outside it). They look like C3 (single particle-sized amounts in a pool otherwise sorted) but were read from the arms' logs only.

Two limits of the evidence, so that nothing is taken for more than it is: C3 was observed, not rebuilt as a hand state; and C4's rate was checked against a diffusion estimate and between two arms, not by a changed-law run on the pour (a run of the pour is about 15 minutes).

## 5. Scripts, logs and notes, by name

All under `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/diagnosis/two-liquid/`.

**Notes:** `notes.md` (a line per finding and per experiment, in the order made).

**Scripts.**

- `trace.gd`: the tracer, the probe's own tick loop on a scene of `SettlingScenes` (or `wl:<sixteenths>:<m|w>`, water laid from the left over a mercury or a water floor in the 16 x 12 cauldron). A line a tick (substeps run, moving, top speed, type flips, FLUID cells, candidates taken by kind, waits, no receiver, capped, interface row); `--byrow` per-row amounts; `--sub=on` a line a substep with the particles that changed cell; `--dump` per-cell amounts, types and p; `--mend=on` the boundary's changes. Carries the entry guard.
- `hand.gd`: a hand-built interface on a bare twin 14 x 7 (mercury row, water row, optional bead, pocket, per-column water); prints the stage's own first choice for the bead's and the pocket's pairs and the potential's value of the bead's whole move, whole exchange and half exchange, then a line a tick. Carries the entry guard.
- `scratch_switches.py`: patches the scratch copy only (it asserts the path), putting the trials behind environment switches: `DIAG_FACE`, `DIAG_LONE_SPLIT`, `DIAG_NO_MEND`, `DIAG_NO_DIVIDE`.
- `queue1.sh`, `queue2.sh`: the run queues (one Godot at a time, each under `timeout`, `< /dev/null`, `nice -n 5`); their records `logs/queue1.txt`, `logs/queue2.txt`, `logs/e1_queue.txt`.

**Diffs of the scratch copy.** `logs/e3a_fluid_3_8.diff`, `logs/e3b_fluid_5_8.diff` (the constant, with `logs/e3_liquid_constants.orig.gd`; restored after E3, checked equal to the repository's); `logs/scratch_switches.diff` (the switches, with `logs/sw_stage_merge_split.orig.gd`, `logs/sw_stage_gradient.orig.gd`, `logs/sw_stage_jacobi.orig.gd`); `logs/e3_import.log` (the copy's import).

**Logs, by experiment.**

| experiment | logs |
| --- | --- |
| `lay:4:m` traced, 40 ticks | `logs/lay4m_m1_t40.log` |
| E1, the level swept over mercury | `logs/e1_wl6m_m1.log`, `logs/e1_wl7m_m1.log`, `logs/e1_wl8m_m1.log`, `logs/e1_wl9m_m1.log`, `logs/e1_wl10m_m1.log` |
| E2, the threshold level in one liquid | `logs/e2_wl8w_m1.log` |
| E3a, threshold 3/8 (scratch) | `logs/e3a_fluid_3_8_lay_4_m.log`, `logs/e3a_fluid_3_8_wl_6_m.log` |
| E3b, threshold 5/8 (scratch) | `logs/e3b_fluid_5_8_lay_4_m.log`, `logs/e3b_fluid_5_8_a1.log`, `logs/e3b_fluid_5_8_game_poured.log` |
| `a1` by arm | `logs/a1_m1.log`, `logs/a1_m2.log`, `logs/a1_m3.log` |
| `game:poured` traced, 150 ticks | `logs/game_poured_m1_rows.log` |
| X1..X6, the lone bead | `logs/x1_lone_bead_fluid_m1.log`, `logs/x2_two_particles_m1.log`, `logs/x3_four_slivers_size_on.log`, `logs/x3_four_slivers_size_off.log`, `logs/x4_bead_beside_pocket.log`, `logs/x5_lone_bead_r24_off.log`, `logs/x6_lone_bead_air_cap.log` |
| X7, the flat interface under split caps | `logs/x7_pump_sign_m1.log`, `logs/x7_pump_sign_m2.log` |
| `pour2:mw`, ticks 225..228 a substep at a time | `logs/pour2_mw_m1_t227.log` |
| `pour2:wm`, the tail in two arms | `logs/pour2_wm_m1_tail.log`, `logs/pour2_wm_m3_tail.log` |
| the patched copy's control | `logs/sw_control_a1.log` |
| P1, the face law (scratch) | `logs/p1_face_x7.log`, `logs/p1_face_a1.log`, `logs/p1_face_lay4m.log`, `logs/p1_face_wl8w.log`, `logs/p1_face_wl6w.log`, `logs/p1_face_game_poured.log`, `logs/p1_face_game_laid_scaled.log`, `logs/p1_face_pour_water.log`; baselines `logs/base_wl6w.log`, `logs/base_pour_water.log` |
| P3, the lone split (scratch) | `logs/p3_lone_x1.log`, `logs/p3_lone_a1.log`, `logs/p3_lone32_a1.log`, `logs/p3_lone_wl6w.log`, `logs/p3_lone_pour_water.log` |
| the size rule's halves (scratch) | `logs/sw_nomend_a1.log`, `logs/sw_nodivide_a1.log`, `logs/sw_nomend_game_laid_scaled.log`, `logs/sw_nodivide_game_laid_scaled.log` |

**Read, not mine:** `tests/perf/liquids/settling/logs/{m1,m2,m3}/pours2__pour2_mw.log`, `.../pours2__pour2_wm.log`, `tests/perf/liquids/settling/logs/traces/game_laid_scaled_m1_end.log`, `.../game_laid_scaled_m3_end.log`, `.../lay4m_m1_substeps.log`, `tests/perf/liquids/settling/REPORT.md`.

No log of mine holds a script error (each checked for `SCRIPT ERROR` and `ERROR`). No run of mine was under `-d`. No Godot process of mine is running at hand-back.
