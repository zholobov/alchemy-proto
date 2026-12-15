## 2. Which failures share a cause, and the ranking

**Shared.**

- `lay:4:m` and `game:poured` are one cause, C1, in one form: a top layer of the lighter liquid whose level stands at the type threshold (exactly, or within one bead of it).
- The interface row, `a1` and H8's layering clause are one cause, C2, fed by C1: C1 (and the pour's stream) lifts the dense liquid out of its row as beads and lets the lighter one in as pockets; C2 is why a bead and a pocket columns apart never meet.
- `pour2:mw`'s late unsorted tick (C3) is C2's bead once more: the lone particle is the mirror state for its own class, so the only thing that ever moves it sideways is a swap valued by a few q of the other liquid's fill.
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
