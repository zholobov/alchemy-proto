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

`ctl7_vessel.sh` runs width:vessel under R0 and FX (part 1's two runs were cut by their job cap); its logs are added here when it ends.

# The controller's sample re-runs of spike 7 part 2 (`part2/`)

Run on a second independent copy (`scratchpad/chk8`: a worktree at `079f573` with `spike-7/spike-2.diff` applied, which gave the seat's worktree file for file but for its gates output folder), by `part2/ctl8.sh`, 2026-12-25 00:10 to 00:17. Every run equal to the seat's lines.

| run | result | against the seat's |
| --- | --- | --- |
| a3:5 under R0, R0s, F9, F9s, FX, FXs, FC, FCs | sorted from 43, 34, 42, 35, 52, 128, 180, 61 | the same figures; the tick lines of R0, FX, FXs, FC, FCs equal (151, 159, 238, 286, 167 lines, 0 differing) |
| fill:9/16 under R0 and FX on part 2's law files | 129 tick lines each | equal to my part 1 re-runs: the switches off change nothing |
| fill:9/16 under C1g (`lone,ride`) | the two stranded cells FX draws are not drawn | 129 tick lines, 0 differing |
| pockets:rest:6:2:3 under FX, FX with `lone`, FX with `ride` | script errors 0, 0, and the failed assertion of `div_oriented_i64` | as reported |
| the 53 fixtures with the tick boundary under R0, FX, FC | | 53 FIXT and 53 DRAWN lines each, all equal |
