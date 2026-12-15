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

So the pressure in the mercury row steps by 34850, 0.79 of a mercury cell's head, at every edge between a FLUID cap and an AIR cap, and it is lower under the deeper water. In one liquid the same edge steps by 3276 (one cell of water's head for one quantum of fill across half a cell: risk 4) with the right sign. Measured: `logs/lay4m_m1_t40.log`, tick 39, row 9: 8424, 9325, 9105, 11849 under FLUID caps, 29571, 40041, 42555 under AIR caps; `logs/pour2_wm_m1_tail.log`, a column wholly under FLUID caps: 3273..3278 in the water row and 9372..9378 in the mercury row, the figure above to the unit.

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

**Standing: proven by experiment on hand-built states (X1, X2, X3, X4, X5, X6); in the failing scenes themselves supported by their end states (`logs/a1_m1.log`, `logs/traces/game_laid_scaled_m1_end.log`, `logs/pour2_wm_m1_tail.log`).**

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
