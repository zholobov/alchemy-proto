# Spike 7, part 4: the seat's hand-back message, as delivered to the controller on 2026-12-25 at 05:53

Saved by the controller. `report-4.md`'s section 8 is a pointer to this message: the command that was to write that section was refused by the shell hook at 05:07 and the seat did not send it again. The text below is the seat's, word for word.

---

STATUS: part 4 is done except item 6 (dropped as the brief allows) and section 8's text in the report (the hook refused the command that wrote it; its content is at the end of this message); no new Godot crash report (the same two as before my first run: `Godot-2026-12-25-024611.ips`, `gtimeout-2026-12-25-024610.ips`).

**The candidate**: LV = `flat,change,both,paceup,paydue,loudx,liqfall,lone,loudway` (part 3's LU with `loudfall` kept to liquids). Two more switches were built, off by default and not part of LV: `seatshare` (item 2d) and `rounds4` (item 4).

**By R354's letter LV has blocking findings; none was bent.** They are rows 1 and 4 below and the tool's bead (last line of the list). Counted steps 6 802 (limit 7 761), order set one hash plain, reversed and shuffled, books exact in every run, no script error in any log of this part.

**Drawn differences from the tree, worst first**
1. A deep pool of one liquid keeps moving after the pour stops. Vessel (your FX+`lone` run, which is LV in one liquid): picture still 11.8 s after the stop for the tree's 3.1 s, 754 drawn changes for 371, end flat. Deep bowl `w:bowl:32:72`: last drawn change +49 for +26, 529 changes for 273. Seen in 2 of 2 deep pours, in none of three shallow bowls.
2. Fixture h:bead_ledge: a drop on a ledge runs out along it, at rest 15 for 3, 8 drawn changes for 1 (1 of 53 fixtures).
3. Fixtures c:prefix, c:small: two liquids in a sealed one-wide tube sorted from 18 and 17 for 5.
4. b:dam:Oil with the boundary: flicker 10 for 9.
5. In one sample of two each: g:fill's drop still in the air at tick 43 (row 46 for 65, limit 14 rows); g:wash's left edge 8 columns further left at tick 37.
- By the tool's letter only: gen:2:11:11:2 "end state worse, beads 1 for 0" in both samples. It is a cell of 12 674 q, under the drawn threshold; both laws draw the same 30 cells.

**Item 1 (`loudfall` kept to liquids)**
- `liqfall` counts a pair's classes among its particles that are no gas. Pockets: 40 of 40 on FX's end hashes, no stop (LU stopped in 4, the tree in 2).
- The brief's premise is wrong, and so was mine. 7 and 8 family scenes hold a bubble for 3 to 7 ticks, and pours hold bubbles that live less than a tick and show in no course line. LU's logs do not stand for LV where a pour runs: pour:Mercury, pour2:mw, pour2:wm, w:pour2:Oil:Water end on other hashes.
- So LV got its own runs: family in two samples (against LU no finding), every pour's first sample, second samples of the four probe pours. Cost 6 802 steps, LU's to the step.

**Item 2 (the wide pool)**
- 2a: the cheap scene is `w:bowl:32:72` (146 ticks). 2b: the two laws level the same amounts; the difference is damping. The tree's stage passes two to three times as many whole particles through faces, each seated at velocity 0, and lowers the pool's momentum about four times as much a substep; the flat stage moves liquid as shares, which take no motion out. Particle size and film levelling are not the cause. The jolt at ticks 177 to 180 and the growth of the swing after the stop are untraced.
- 2c: the strip is cured by `lone`; the late changes are row-38 cells going undrawn one by one toward a wall.
- 2d: `seatshare` (a received share arrives at rest on the pair's axis). Deep bowl: last drawn change +30 for the tree's +26. Vessel, one run, ended 05:51: no particle moving from +37 (tree +35, LV +60), asleep +94 (+79, +139), 348 drawn changes (371, 754), picture still 7.2 s after the stop (3.1 s, 11.8 s), end flat. That 7.2 s is still later than the tree by the rule. Family in two samples: nothing later or worse than the tree, 6 scenes sooner, the bead gone; the oil dam's flicker 0. Not judged over the whole ring.

**Item 3 (sets not run before, under LV)**
- Outside, heap, flips, order, sink, game, odd, deep, g:wash, g:laid, both w:second, w:idle, seven bare scenes: nothing later than the tree or FX and nothing drawn worse. One end state is worse in q (w:idle, spread 61 093 q for 41 706). The tree had never run the sinks in this spike; I ran its reference (`logs/R0k`).
- Gates: first sample 81 lines, 79 PASS; second 30 lines, 29 PASS; K3 complete and passing in both. Failing: K1 for pour:Water in the first sample (at rest 63 for the gate's 50; the tree and FX pass) and K5 for pour:Water in both (FX fails it too).
- D: the family as FX's (24 different, 34 unremarkable); g:wash and g:fill are row 5. E: the bare scenes are FX's to the bit.

**Item 4 (the lone cell of oil)**
- Trace: the exchange is given up as unequal after three rounds with the holders' credits at their ceiling, so nothing changes and the pool sleeps.
- `rounds4` (four rounds): b:rise:Oil asleep at 114 (tree 114), @17 at 59 (58), r:oil sorted from 27 (26). Family 58 of 58 and pockets 40 of 40 end hashes unchanged, cost unchanged at 6 802, bound 20 walks for 17.
- Not run on second samples, pours or the new sets. On screen the cell is not drawn as oil from tick 7 under any law (`pictures/part4/sheet_rise_oil.png`). Both switches together: fixtures and three bare scenes only, nothing worse than the tree.

**Not done**
- Item 6 (the candidate on the device) and item 2a's windowed runs: nothing windowed ran, no shader touched.
- LV's second samples of w:three and w:pour2:Oil:Water (taken out of the queue for time, never started).
- `seatshare` on rows, second pours, w:three, game scenes, the new sets, and with threads shuffled; `rounds4` beyond family, pockets, fixtures, three bare scenes.
- Second samples of the tree for the new sets (the rule ran on one there); no course yardstick outside the family and game scenes.
- The jolt and the swing's growth: not traced. Under `seatshare` the vessel's net x momentum stays between -261 and -576 through the last 16 ticks of the pour (tree -32 to +69): not looked into.
- Helper scripts `tools/p4_union.sh` and `tools/tables4.sh`: not written (hook time-out, below).

**Records** (all in `/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7/`)
- `report-4.md` (sections 1 to 7; section 8 is a pointer)
- `spike-4.diff` (made 05:15, "nothing staged", no worktree file changed after)
- `logs/tables4/` (start with `judge_own_LV_R0.md`, `gates_LV.txt`, `gates_LVs.txt`, `bowls.md`, `commands_taken.txt`)
- `pictures/part4/` (README inside)
- `logs/running-log.md` (part 4 entries)
- new tools `tools/p4_*`, `tools/make_diff4.sh`
- log folders `logs/LV`, `LVs`, `LX`, `LXs`, `LZb`, `VLS`, `R0k`, `B*`, `fixtures4/`

**Stopped, refused, timed out, left running**
- Stopped: nothing. I signalled no process.
- Refused: one command, 05:07, by the signal-guard hook. It was a Python patch putting section 8's text into the report; the text held the name of a signalling command inside a sentence saying none was run. It ran nothing. I did not resend it or write that text with another tool; section 8 is a pointer to this message.
- Timed out: the hook, twice (03:59, 04:01), on one command writing the two helper scripts; left unwritten. No Godot run reached its time limit.
- Left running: nothing. Workers w1 to w5 ended at 05:49 on the stop file, w6 at 05:51 after the vessel run.

**Section 8's content (for the report)**
- Every Godot run went through one queue of six workers (pids 56345 to 56350), so never more than six at once. The only runs outside it were two parse checks at 03:15.
- 115 queue lines taken, all exit 0: 94 `compare_arm.sh`, 6 `p4_fixture.sh`, 7 `p4_check.sh` (10 checks), 2 `cost_arm.sh` (five Godot runs each), 6 `gates7.sh` (4 ran Godot; the first two wrote nothing, their out path was relative).
- All headless, under `timeout`, `< /dev/null`, no `-d`; `GODOT_SAFE` never set.
- Largest log folder 7.5 MB (`logs/LV`, all sets); no file over 5 MB.
- Hash check with every switch off: before the first change FX 3 of 3 and R0 3 of 3; after the last change (`logs/FXz4`, `logs/R0z4`) 3 of 3 each.
- `project.godot` shows as modified in the main repo; I did not touch it. Nothing committed, staged or pushed.
