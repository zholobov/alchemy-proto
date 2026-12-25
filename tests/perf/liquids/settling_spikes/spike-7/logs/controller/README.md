# The controller's sample re-runs of spike 7 part 1

Run on an independent copy of the worktree (`scratchpad/chk7`: a worktree at `079f573` with `spike-7/spike.diff` applied, which gave the seat's worktree file for file), by `ctl7.sh` through the seat's own `tools/compare_arm.sh`.

Compared with the seat's logs in `logs/R0`, `logs/FX` and `logs/fixtures` on the `CRS`, `CRSE` and `CRSR` lines (the tick lines with the drawn grid, the end state, the row):

| run | R0 | FX |
| --- | --- | --- |
| family@fill:9/16 | the same hash and the same 135 tick lines | the same |
| b:rise:Oil | 301 tick lines, 0 differing | 301, 0 |
| b:dam:Oil | 301, 0 | 301, 0 |
| pours2@pour2:mw | 324, 0 (twin hash -3468778703066853129) | 331, 0 (twin hash 468324443544456268) |
| the 45 fixtures | not run | every FIX line equal |

`ctl7_vessel.sh` ran width:vessel under R0 and FX (part 1's two runs were cut by their job cap); see the section on the vessel below.

# The controller's sample re-runs of spike 7 part 2 (`part2/`)

Run on a second independent copy (`scratchpad/chk8`: a worktree at `079f573` with `spike-7/spike-2.diff` applied, which gave the seat's worktree file for file but for its gates output folder), by `part2/ctl8.sh`, 2026-12-25 00:10 to 00:17. Every run equal to the seat's lines.

| run | result | against the seat's |
| --- | --- | --- |
| a3:5 under R0, R0s, F9, F9s, FX, FXs, FC, FCs | sorted from 43, 34, 42, 35, 52, 128, 180, 61 | the same figures; the tick lines of R0, FX, FXs, FC, FCs equal (151, 159, 238, 286, 167 lines, 0 differing) |
| fill:9/16 under R0 and FX on part 2's law files | 129 tick lines each | equal to my part 1 re-runs: the switches off change nothing |
| fill:9/16 under C1g (`lone,ride`) | the two stranded cells FX draws are not drawn | 129 tick lines, 0 differing |
| pockets:rest:6:2:3 under FX, FX with `lone`, FX with `ride` | script errors 0, 0, and the failed assertion of `div_oriented_i64` | as reported |
| the 53 fixtures with the tick boundary under R0, FX, FC | | 53 FIXT and 53 DRAWN lines each, all equal |

# The full-width vessel under R0 and FX (`vessel/`)

`ctl7_vessel.sh` on `scratchpad/chk7`, 2026-12-24 22:08 to 2026-12-25 00:54 (R0 10 018 s, FX 7 885 s, two Godot processes, the machine loaded). width:vessel is one liquid: water poured into a bowl 92 columns wide until tick 184; each run goes 60 ticks past its held rest. `vessel/verdict_R0_FX.md` is `tools/verdict.py` over the two logs; `vessel/sheet_vessel.png` and `vessel/anim_vessel.gif` are `tools/pictures.py`'s.

FX is worse than the tree on it in A, B and C:

| | R0 | FX |
| --- | --- | --- |
| at rest, from the stop | +79 | +126 |
| drawn-still | +31 | +123 |
| drawn sorted (no air drawn under water) | +16 | +47 |
| motion 0 | +35 | +66 |
| particles moving at the stop, at ticks 196, 204, 216, 232 | 3 312, 2 827, 495, 12, 0 | 6 308, 8 191, 6 391, 3 636, 283 |
| drawn changes in ticks 185 to 214, 215 to 244, 245 to 309 | 368, 3, 0 | 741, 144, 13 |
| flicker (a drawn change later than quiet + 20) | 0 | 5 |
| the end state | flat: top row's largest cell 41 701 q, spread 90 395 q | a strip of 14 thin top cells drawn at the right wall: top row's largest cell 89 415 q, spread 161 977 q |
| live particles at the end | 19 538 | 16 245 |

The rest tick, the spread and the live count are spike 5's figures for F9 on this scene to the q (one liquid: `loudx` does not act). Books exact, no script error, fixed point 1 under both.

`ctl8_vessel.sh` runs the same scene under FX with `lone` and under C1g (`lone,ride`) on `scratchpad/chk8`; its logs are added here when it ends.
