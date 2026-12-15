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
