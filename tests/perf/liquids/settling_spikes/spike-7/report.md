# Spike 7, part 1: is the flat settle law's behaviour as good as today's, everywhere a player could see?

2026-12-24, 19:29 to 21:46. A spike in the scratch worktree `/private/tmp/claude-501/s/920716249564/scratchpad/spike5` (detached at `079f573`, spikes 5 and 6's change in it); no commit, nothing staged. The law (`settle_flat.gd`, `liq_spike.gd`, the shaders) is byte for byte as it was (section 11). The brief is `brief.md`. Every table below is made from the logs by a script (`tools/tables.sh` remakes them all into `logs/tables/`); the running log is `logs/running-log.md`.

Arms: **R0** the tree's law (no `LIQ_SPIKE`); **FX** `flat,change,both,paceup,paydue,loudx` (the candidate); **F12** FX + `relief1`; **R0s** R0 with every input a tick later (the yardstick of D); **F9** FX without `loudx` (run only on four bare scenes, to attribute a defect); **FXshuf** FX with the threads shuffled (G4).

## 1. The answer

**On what the player sees, FX is as good as the tree almost everywhere and better in several places, but it is not "nothing worse": five things are worse in what is drawn (stranded film cells on ledges, two settles 11 and 20 ticks later, five sealed one-wide wells that never rest, a drop that lingers in the air), and four only in amounts no drawn cell shows (a lone oil cell that never rises, three later or incomplete sorts).** At rest the candidate never draws a denser liquid over a lighter one, a floating cell, a hole or speckle, flickers nowhere the tree does not (no drawn change at all in 600 idle ticks), keeps the books exact on every tick of every run, gives the same order result plain, reversed and shuffled, and its pours, dam breaks, sinking passages and viscosity order follow the tree's (D: 40 of 68 courses within the yardstick's scatter; the 28 others are read in section 4). Where it differs in the course of motion it is mostly more physical: poured water stays on the mercury where the tree drives the stream through the mercury into the well (mercury drawn over water for up to 18 ticks in the family's pours; over all ticks of all runs a denser liquid is drawn over a lighter one on 1 550 scene-ticks in 59 scenes under R0 and 716 in 50 under FX).

| | scenes compared | FX better | the same | FX worse, a drawn cell shows it | FX worse only in q |
| --- | --- | --- | --- | --- | --- |
| A, the end state | 126 | 4 (+4 better only in q) | 105 | 9 (8 at rest, 1 a mid-motion cut) | 4 |
| B, stillness | 126 | 1 | 125 | 0 | 0 |
| C, times | 126 | 13 (+3 only in q) | 103 | 2 | 5 |
| D, the course (68 scenes with a yardstick) | 68 | see section 4 | 40 unremarkable | 28 "different", of which 1 is a visible worsening (a lingering drop in g:fill) and most are the more physical course above | - |
| E, physical sense (sections 5 and 8) | 14 scenes, 45 fixtures | 2 (w:three settles 81 ticks sooner; f:three and the three layered fixtures sort) | 7 | 2 (oil dam levels 20 ticks later; 5 sealed one-wide wells never rest; in one the two liquids go on trading places) | 3 (a lone cell of oil never rises; w:three keeps 23 384 q unsorted; the oil-under-water pour sorts 13 ticks later) |

(The counts of A to C are `logs/tables/verdict_R0_FX.md`'s; E's scenes are counted inside them as well and once more here by their own question. Counted at 21:25 over 126 scenes; width:vessel did not finish, section 10.)

**Every "worse", by name and size:**

1. **Stranded film on the ledges (A, visible)**: in 8 family scenes FX leaves 1 to 4 drawn cells of liquid detached from the pool, each just over a sixteenth of a cell, drawn in the partial tone on the cauldron's steps: fill:8/16 1 cell (85 237 q), fill:9/16 2 (137 548 q, at (3,8) and (4,8)), fill:10/16 2 (174 616 q), fill:14/16 4 (388 622 q; R0 2, 162 906 q), fill:16/16 4 (310 524 q; R0 2, 143 465 q), gen:2:6:8:4 1 (68 991 q), gen:2:11:11:4 1 (78 349 q), gen:2:11:13:4 1 (68 759 q). In 3 other family scenes and odd:three it is the tree that leaves one and FX none (gen:1:6:11:4 131 071 q, gen:2:6:11:4 106 721 q, gen:2:11:8:2 76 184 q, odd:three 80 660 q). Net over the family: FX 16 stranded cells, R0 7. Picture: `pictures/sheet_fill_9_16.png`, `sheet_fill_14_16.png`.
2. **pour2:mw is drawn-still 11 ticks later (C, visible)**: +52 against +41 from each arm's own stop (at rest +53 against +42).
3. **The oil dam levels 20 ticks later (C, visible)**: b:dam:Oil drawn-still +130 against +110 (motion 0 +89 against +51); the viscosity order is kept (E4).
4. **Sealed one-wide wells never come to rest (E, visible by the cells' states; not drawn by the harness, which the fixture tool does not carry)**: c:prefix, c:small, d:ceil, d:one, d:one_two (spike 5's fixtures): R0 and F9 rest them in 5 to 16 ticks; FX and F12 do not rest within 300 ticks. d:one (a whole cell of mercury over a whole cell of water) is unsorted on tick 298 and sorted on tick 299, with 89 moves and 90 crossings with change in the stage's tally over the 300 ticks and a particle still moving at the end: the two liquids go on trading places; d:one_two ends unsorted by a whole cell. The cause is `loudx` (F9 rests all five). In the drawn picture this is a one-wide pocket whose two cells swap colour every few ticks for ever.
5. **A drop lingers in the air after a pour stops (D, visible, small)**: g:fill, tick 41: FX's highest drawn liquid is row 46 where R0's is row 61 (yardstick scatter 7 rows, limit 14); one or two drops fall from about tick 39 to 47 where R0's have landed (7 airborne cells against 2 at tick 41; `logs/tables/verdict_R0_FX.md`, D, g:fill).
6. **A lone cell of a lighter liquid inside a heavier one never rises (A and C, only in q)**: b:rise:Oil (one cell of oil at the floor of a 23-deep water column) and b:rise:Oil@17 (the same cell mid-column): R0 rises it at about 0.2 rows a tick and sorts at 112 and 56; FX, F9 and F12 spread it sideways into a film of a fifth of a cell in its row and sleep at tick 7 with 23 068 672 q and 11 534 336 q unsorted. It is not drawn (each cell of the film is water-dominant), so no drawn cell shows it; a whole row of oil (b:riserow:Oil) rises under FX exactly as under R0 (there from tick 258 under both), and oil poured first and water poured on it (w:pour2:Oil:Water) sorts under FX (13 ticks later, item 8).
7. **w:three keeps 23 384 q unsorted at the end (A, only in q)**: three liquids poured in turn into the sandbox vessel; never sorted to the q in 440 ticks under FX, sorted +28 under R0. No drawn cell shows it, and FX is drawn-still at +37 against R0's +118.
8. **Sorted later, not visibly**: b:sinkrow:Mercury (a row of mercury through 23 rows of water) sorted +142 against +95 (drawn sorted +23 against +20); w:pour2:Oil:Water +42 against +29; rows:drop:oil at rest +20 against +9.
9. **The pit (gate K5)**: pour:Water's pit cell rests 537 q over a cell (spike 5's known case), not visible.
10. **deep:Water at its 60-tick cut (A, visible, but not an end state)**: an 80-high column of water with air in it, still moving under both arms when the probe's 60 ticks end; at the cut FX draws 4 air cells under water (R0 2), 3 surface steps (R0 0), 1 bead and 5 speckled cells (R0 2), 4.91 cells drawn over the amount (R0 1.93), spread 1 641 813 q (R0 1 378 026). Over ticks 48 to 59 the air cells under water number 1 to 4 under both arms: they are air bubbles rising through the column (`pictures/sheet_deep_Water.png`). deep:Mercury: spread 127 246 q against 97 623 at the cut, nothing drawn differs.

## 2. The harness

### What runs where

- `tests/perf/liquids/settling/spk_course.gd` (worktree, new): a line a tick of the drawn picture and of the course, behind `SPK_COURSE` (off by default). `SPK_PAST=n` lets the probe run `n` ticks past the held rest (0 by default: the probe stops at the rest as before). `SPK_SHIFT=1` delays every queued input of a world scene by one tick (the yardstick).
- `tests/perf/liquids/settling/settling_probe.gd` (worktree, already spike-modified): five hooks, each a no-op unless `SPK_COURSE` is set; the break at the rest reads `tick >= rest + Course.past()`, which with `SPK_PAST` unset is the old condition. With the switches on, the solver's end hashes still equal the records: R0 80 of 80 scenes against spike 5's R0, FX 109 of 116 against spike 5's F9 + loudx (`P2_Q3L`, where it ran the scene) or else F9 (the 7 that differ are two-liquid scenes that only F9 ran: game:poured, odd:pile, odd:three, rows:mix:0:8:half and the three two-liquid order scenes, where `loudx` acts), F12 60 of 60 against spike 5's F12 (`logs/tables/hashcheck.txt`). The world's own hash goes on changing while the solver sleeps (the air's energy and the tick), so the check reads the ROW's `twin_hash`.
- `tests/perf/liquids/settling/spk_run96.gd` (worktree, new): the scenes the probe does not have: the 96x72 game scenes (`g:poured`, `g:fill`, `g:wash`, `g:laid`, through `LiquidScenarios96.advance`, the scenario path the device pins come from), the brief's E scenes on the sandbox world (`w:second:<liquid>`, `w:pour2:<first>:<second>`, `w:three`, `w:idle`) and on bare twins (`b:column`, `b:sink:*`, `b:rise:*`, `b:fall:*`, `b:sinkrow:*`, `b:riserow:*`, `b:dam:*`, `:m` mirrored). All on the twin, headless: the twin was fast enough under today's load (g:poured under R0 in about 10 minutes), so the device was not used and no device hash check was needed.
- `tools/compare_arm.sh <arm> <LIQ_SPIKE or -> [job ...]`: one command an arm (probe sets through the probe's queue `run_arm.sh`, runner scenes through `spk_run96.gd`), logs to `logs/<arm>/`.
- `tools/verdict.py <A logs> <B logs> [--yard <Y logs>] [--json f] [--only s,...]`: every table of A to D and the verdict lines, from the logs alone. `tools/escenes.py`: E. `tools/fixtures.py`: the 45 fixtures side by side. `tools/by_set.py`: the verdicts counted by set. `tools/pictures.py`: sheets and animations. `tools/hashcheck.py`: end hashes against spike 5. `tools/gates7.sh`: the probe's gates over an arm's logs. `tools/selftest.py`: the failure seen once. `tools/tables.sh`: all of the tables at once. `tools/make_diff.sh`: `spike.diff`.

### The lines (spk_course.gd)

- `CRSH`: the grid's size and the palette (full and partial tone by substance id: `CellProps.colors`, darkened by `CellRenderer.PARTIAL_DARKEN`).
- `CRS` a tick: live, the probe's unsorted q, spread q, over, holes, nonzero (particles with a velocity), momentum (sum of amount * v by axis), per substance its amount and the sums of amount * position (the centre of mass), and the drawn grid, run-length coded.
- `CRSW`: the support at the end: 1 wall (the world's mask, or the bare twin's obstacle), 2 an open cell holding powder or a body (the wash's sand).
- `CRSE`: the end state's cells (fill, number of substances) and the amounts by substance. `CRSR`: the probe's row in short.

### The drawn state (the renderer's rule, spk_seen.gd's)

A cell is drawn when its fill (the sum of its live particles' amounts, every substance) is at least FRAC_ONE/16; in its dominant substance's colour (the largest summed amount, the lower id on a tie), in the partial tone when min(255, fill*255/FRAC_ONE) <= 191. Gas and sediment are not read by the compose shader and not drawn here.

### The measures, each with its exact rule (and the choices I made)

A, at the run's last tick (each arm's held rest + 100 ticks, or its run's end):
1. books: the probe's count of ticks whose identity failed (runner scenes: ticks whose amounts by substance differ from the start; the bare twins have no input).
2. order: drawn cells over a drawn cell of their column whose dominant is lighter by the data's density (mercury 13.5, acid 1.4, water 1.0, hot water 0.95, oil 0.8, recognised by palette colour); beside it the probe's unsorted q.
3. floating: drawn cells whose cell below is neither drawn nor support (wall, powder, body); the grid's bottom row counts as supported.
4. level: the probe's spread q; in the largest 4-connected drawn component (the main pool) the surface is each column's top cell; mottle = a surface cell whose tone differs from both neighbours' surface cells, both on its row; steps = neighbouring surface columns whose top rows differ.
5. the probe's over and holes; drawn cells less the amount in cells.
6. stranded: drawn cells in 4-connected components of fewer than 4 cells, and their fill; beads: cells holding two or more substances with a left or right neighbour open and not drawn.
7. speckle: drawn cells with two or more drawn 4-neighbours, every one of another dominant (no interface row is excluded: an interface cell has its own liquid beside it, so it is not counted).

B: changes(t) = cells whose drawn state differs from tick t-1. quiet from = the first tick at or after the stop that starts 10 ticks without a drawn change (my reading of "the scene's stop-of-motion": it does not lean on the solver's sleep, which the brief records and does not judge). flicker = drawn changes later than quiet + 20. churn = a cell A, B, A within 10 ticks, among the flicker (and apart, anywhere after the stop). drawn-still from = the last tick with a drawn change.

C, from each arm's own stop (pours2's stop is the second pour's end, which differs by arm because the second pour starts when the first pool sleeps; a time before the stop reads 0): sorted (the probe's; amounts, not visible as such), drawn sorted (the first tick from which no drawn order fault stands to the end), drawn-still, at rest (the probe's held rest; n/a for runner scenes), motion 0 (the first tick from which no particle has a velocity). Later / sooner: by more than 10 ticks.

D, a value a tick: the centre of mass by liquid (cells; "sub1" is the test fixture's air and "sub17" a gas of the registry, as particles of the twin), the highest drawn row, the leftmost and rightmost drawn columns, airborne cells (floating, during the run), drawn cells, |momentum|, speckle. The yardstick is R0 run again with every input a tick later and read a tick later (so that it measures the divergence of two courses and not the lag); in the two-liquid pours the courses are aligned on each run's own second start; a bare scene laid by hand is set against its mirror (`b:dam:Water:m`, read mirrored back). scatter = the greatest |R0(t) - Y(t+1)|; gap = the greatest |FX(t) - R0(t)|; each run is read as frozen after its last tick. **different** = gap > 2 * max(scatter, floor). The floors are my choice, so that a zero scatter does not call a one-cell difference different: 0.5 cell for a centre of mass, 1 for a row, a column or a count, 2 % of R0's largest momentum. A different measure is not by itself worse; section 4 says which are.

The judging per scene (B against A):
- A: worse when a visible check (order, floating, mottle, steps, holes, stranded, beads, speckle) counts more, or drawn-less-amount is worse by 2 cells or more (chosen: one cell either way is the partial top row's rounding); better the reverse; else worse in q when books, unsorted q or over are more, or the spread is worse by more than 1/64 cell (16 384 q, chosen: the spreads of the same scene in two arms scatter by a few thousand q), and none is better; better in q the reverse.
- B: worse when flicker or late churn is more, or B is never quiet where A is.
- C: worse when drawn sorted or drawn-still is later by more than 10 ticks; worse in q when only sorted (q), at rest or motion 0 is later.

What the harness can get wrong: the stranded rule counts a pool of 3 cells in a pocket as stranded (none such was found in the worse list: all are cells on ledges); the mottle rule needs both neighbours on the same row, so a pool one cell wide never mottles; quiet needs 10 still ticks, so a viscous creep that pauses (the oil dam) reads as flicker under both arms (9 and 8 changes); the density table covers the five liquids above only.

### The failure seen once

`tools/selftest.py` writes two arms' logs by hand (a 6x5 box): the clean arm a still pool of water; the faulty arm the same with mercury drawn over water, a water cell over an emptied cell, and one cell empty for ticks 40 to 42. verdict.py's own measures count the order fault (1), the floating cell (1) and the flicker (2 changes, 1 churn), the clean arm none; A and B are judged worse. 8 of 8 checks PASS (`logs/selftest.txt`). The GDScript side (the drawn state, the hooks) was checked against spike 5's rows (fill:11/16: rest 27, spread 3 832 q, as the record) and by the end hashes above.

### Commands

```
tools/compare_arm.sh R0 - pours@pour:Water pours2@pour2:mw ... family b:column ... g:poured ... w:idle
tools/compare_arm.sh FX flat,change,both,paceup,paydue,loudx <the same jobs>
SPK_SHIFT=1 tools/compare_arm.sh R0s - <the pours, pours2, family, g:* and w:three>
tools/verdict.py logs/R0 logs/FX --yard logs/R0s
tools/tables.sh
```

## 3. A, B, C by set

The full tables (every scene, both arms, every measure) are `logs/tables/verdict_R0_FX.md`. By set (`logs/tables/by_set_R0_FX.md`):

| set | A | B | C | D |
| --- | --- | --- | --- | --- |
| 96x72 game (g:poured, fill, wash, laid) | same 4 | same 4 | same 4 | different 1, unremarkable 3 |
| game (probe form, 6) | same 6 | same 6 | better in q 1, same 5 | - |
| bare twins (E) | same 10, worse in q 2 | better 1, same 11 | same 8, worse 1, worse in q 3 | different 1 |
| family (58) | better 3, same 47, worse 8 | same 58 | better 9, same 49 | different 25, unremarkable 33 |
| heap (4) | same 4 | same 4 | same 4 | - |
| odd (4) | better 1, better in q 2, same 1 | same 4 | better 1, better in q 1, same 2 | - |
| outside (8) | same 8 | same 8 | same 8 | - |
| pours (2) | same 2 | same 2 | same 2 | unremarkable 2 |
| pours2 (2) | better in q 1, same 1 | same 2 | better 1, worse 1 | unremarkable 2 |
| rows (19) | better in q 1, same 18 | same 19 | better 1, better in q 1, same 16, worse in q 1 | - |
| sandbox (E) | same 4, worse in q 1 | same 5 | better 1, same 3, worse in q 1 | different 1 |

A in short: no arm draws an order fault, a floating cell, a hole, mottle, a step or speckle at its end in any scene; books are kept everywhere; the only visible end-state difference is the stranded ledge film of item 1 (FX 16 cells over 8 scenes, R0 7 over 5 scenes).

B in short: no scene flickers under FX that does not under R0. The only late changes in any run are the viscous oil dam's (R0 9, FX 8). w:idle (pour:Water left 600 ticks): 0 drawn changes after the quiet under both.

C, the distribution of FX less R0 in ticks over the scenes in both (`+1e6`: FX never where R0 does):

| time | scenes | FX later by > 10 | within 10 | FX sooner by > 10 | median | least | greatest |
| --- | --- | --- | --- | --- | --- | --- | --- |
| sorted (q) | 124 | 5 | 116 | 3 | 0 | -39 | 1e6 |
| drawn sorted | 124 | 0 | 114 | 10 | 0 | -14 | 7 |
| drawn-still | 124 | 2 | 118 | 4 | 0 | -81 | 20 |
| at rest | 103 | 2 | 94 | 7 | 0 | -120 | 11 |
| motion 0 | 124 | 3 | 119 | 2 | 0 | -45 | 38 |

The later scenes: pour2:mw (drawn-still +11), b:dam:Oil (+20), and in q only b:rise:Oil and b:rise:Oil@17 (never sorted), b:sinkrow:Mercury (+47 sorted), w:pour2:Oil:Water (+13 sorted, +12 motion 0), w:three (never sorted to the q), rows:drop:oil (+11 at rest). The sooner ones: nine family scenes drawn sorted 11 to 15 ticks sooner (R0 draws mercury over the plunging water there, section 4), pour2:wm drawn sorted +6 for +18 and at rest +26 for +110, odd:three drawn-still +35 for +79, w:three drawn-still +37 for +118, rows:rec:acid_water drawn-still +2 for +21.

## 4. D: the courses

The yardstick ran on the pours, pours2, the family, the four 96x72 game scenes and w:three; the oil dam's mirror on b:dam:Water. 68 scenes; 40 unremarkable; 28 with a measure different. Every row is in `logs/tables/verdict_R0_FX.md` section D.

- **The family's poured water stays on the mercury (25 scenes, the more physical course).** In the 16x12 cauldron the tree lets the stream of water punch through the mercury floor into the well: in a5, mercury is drawn over water on ticks 9 to 26 under R0 (10 to 31 under R0s) and on no tick under FX; in gen:2:6:8:2 ticks 9 to 26 against none; and the drawn order fault stands until 11 to 15 ticks after the stop in nine family scenes. Over every tick of every scene in both arms, a denser liquid is drawn over a lighter one on 1 550 scene-ticks in 59 scenes under R0 and 716 in 50 under FX (`logs/tables/order_ticks_R0_FX.md`; FX has more such ticks than R0 in 5 scenes: gen:1:3:13:4 4 for 2, gen:1:6:13:4 14 for 5, gen:1:11:13:4 22 for 15, pour:Mercury 2 for 0, b:sinkrow:Mercury 23 for 20). Under FX the water spreads on the mercury. In the measures: the water's centre of mass is 1.0 to 1.9 cells higher at ticks 11 to 32 (15 scenes, scatter 0.1 to 0.7), its x centre 1.1 to 2.9 cells further left in 5 gen scenes with the nozzle right of centre (it spreads from the nozzle instead of going down the well), the top row 3 to 7 rows lower or higher in 4, speckle less in 2 (R0's water cells inside the mercury), momentum higher in fill:6/16 and lower in a3:3. Picture: `pictures/sheet_a5.png` (R0, R0s, FX side by side).
- **g:fill**: a drop lingers in the air (item 5 of section 1): the only different course that is a visible worsening.
- **w:three**: the water's centre 2.85 cells further right at tick 96 (scatter 1.03): the water's spread over the mercury follows a different path; at rest both are layered alike.
- **b:dam:Water**: momentum 17.2 against 13.2 at tick 13, the limit 3.95: just over, the front's columns are within one of R0's at every tick (E3).
- **The pours and pours2, g:poured, g:wash, g:laid**: unremarkable in every measure (pour2:mw's and pour2:wm's courses aligned on their second start).

## 5. E: each scene, each arm (`logs/tables/escenes.md`)

1. **Left and right (b:column**, water 3 wide and 11 high let go in a 15-wide box): the greatest offset of the centre of mass from the centre is 0.23 cell at tick 5 under R0, 0.11 under FX (0.12 F12); at the end the halves differ by 9 271 q under R0 and 95 097 q under FX (under a tenth of a cell), and no drawn cell differs from its mirror at the end under either; during the fall 9 (R0) and 10 (FX) ticks have some drawn cell unlike its mirror. No centred pour was built (the sandbox's nozzle is not on the vessel's axis).
2. **Sinking and rising.** Mercury cell through 22 rows of water: there from tick 24 under both (free fall over the same height: tick 9 under both), so nothing passes through the pool faster than it falls through air, `loudx` included. A row of mercury: 20 (R0) and 31 (FX) ticks. A cell of oil from the floor or mid-column: R0 rises it (there from 111 and 56), FX, F9 and F12 never (item 6). A row of oil from the floor: 258 under both. A cell of acid at the floor stays under both (denser than water).
3. **The dam (b:dam:<liquid>, 6 columns of 8 rows let go in a 30-wide box)**: the front's column tick by tick within 1 to 2 columns of R0's at every tick for all four liquids; to level (drawn-still): water 61 / 59, acid 73 / 75, mercury 35 / 36, oil 110 / 130 (R0 / FX).
4. **Viscosity (G6)**: under both arms the drawn-still order is mercury < water < acid < oil, the data's viscosity order (0.15, 0.30, 0.40, 0.70).
5. **A second pour into a pool at rest** (the sandbox's pour:Water, then 30 ticks of the second liquid from tick 130): it wakes (about 3 000 drawn changes after tick 130 under both) and comes back to a right state with every end check clean. water into water: drawn-still +16 (R0) / +20 (FX); mercury into water: drawn-still +38 / +31, sorted +23 / +16; oil first, water poured on it (w:pour2:Oil:Water): drawn-still +12 / +19, sorted +29 / +42.
6. **Three liquids in turn into the vessel (w:three**, mercury, water, oil, 30 ticks each): both end layered and clean in every drawn check; FX drawn-still at +37, R0 at +118 (R0's three-liquid pool goes on rearranging cells for 80 ticks more); FX keeps 23 384 q unsorted (not drawn).
7. **A long idle (w:idle**, pour:Water left 660 ticks): no drawn change after the quiet under either (R0 quiet from 74, FX from 76).

## 6. The pictures (`pictures/`, under 1 MB)

Each sheet has one row a tick (a quarter, half and three quarters of the way to the stop, the stop, +5, +10, +20, +40, each arm's end), one column an arm, every cell by the renderer's rule, cropped to the cells any arm ever draws.
- `sheet_pour_Water.png`: the pour and the pool: alike.
- `sheet_pour2_mw.png`, `sheet_pour2_wm.png`: alike; the second pour starts a few ticks apart (each arm's first pool sleeps at its own tick), so a row's tick shows the arms at slightly different moments.
- `sheet_g_poured.png`, `sheet_g_fill.png`, `sheet_g_wash.png`, `sheet_g_laid.png`: the 96x72 game scenes: alike.
- `sheet_w_three.png`: the three-liquid pour: the tree's pool is still rearranging at tick 170, FX's is still from +37.
- `sheet_fill_9_16.png`, `sheet_fill_14_16.png`, `sheet_gen_2_11_13_4.png`: the stranded ledge cells (item 1).
- `sheet_a5.png`: R0, R0s and FX: the tree's water plunging into the well under the mercury, FX's water on the mercury.
- `anim_g_poured.gif`, `anim_pour2_mw.gif`: the whole run side by side (R0 left, FX right), a frame a tick.
- `sheet_w_second_Water.png`, `sheet_w_second_Mercury.png`: the second pour into a pool at rest: it wakes and settles alike.

## 7. G4 and the gates

G4 under FX: the order set's four scenes give the same hash plain, reversed and shuffled (`order:a1` 676570109030584744, `order:gen:2:6:13:2` -3487233060986115143, `order:a3:5` -8614050899870744005, `order:fill:11/16` -1528019768351112152; logs `FX/order.log`, `FXshuf/order.log`).

The gates (`tools/gates7.sh`, the probe's `--gates` over the sets each arm ran here; `logs/tables/gates_*.txt`): R0 64 of 64 lines over its sets (pours, pours2, family, outside, heap, flips, rows, odd, game, deep); FX 80 of 81 over pours, pours2, family, order, outside, heap, flips, rows, odd, game, the nine sink scenes, deep and pockets: the one not passing is K5 (pour:Water's pit, 537 q over a cell, spike 5's known case). K8 (two liquids sorted within 30 ticks of the stop) passes under FX, K9 (the sink passages) passes and all nine passages equal the record's (arrival substep, first move, rows risen: 9 of 9; oil_in_water does not arrive in the record either). pockets: none of the 40 fixtures stops the twin under FX (the record: 2 of 40). deep: neither column at rest within its 60 ticks, as in the record (FX's deep:Water spread 1 641 813 q at the cut, the record's 1 378 026 q: a column still settling). F12: 15 of 17 over its family and pours (H4 for pour:Water's pit tick, spike 5's known case; K3 incomplete: its outside set was not run).

## 8. F12 against FX

F12's hashes equal spike 5's F12 in 60 of 60 scenes. On the family and pour:Water (`logs/tables/verdict_FX_F12.md`): A better 3, worse 3 (a8 two surface steps; gen:2:11:8:2 and gen:2:11:11:2 one stranded cell each), C worse 3 (drawn sorted 11 to 15 ticks later in a3:3, gen:1:11:8:4, gen:1:11:11:2), pour:Water's spread 59 557 q for 29 704 and at rest +46 for +32. The fixtures: F12 is FX's in all 45. The lone oil cell: F12 does not rise it either. relief1 meets K5 (spike 5); on the drawn measures it buys nothing visible and costs the three late drawn sorts above.

## 9. Under both: what looks wrong under R0 as well

- A detached film cell on a cauldron step at rest (R0 in 5 family scenes and odd:three, FX in 8).
- A cell of one liquid sinking or rising through another is invisible: it spreads into cells where it is not dominant (the mercury cell in b:sink is drawn on tick 0 only, under either; the renderer's dominant rule, not the law).
- The dam's front leaps 6 columns in the first tick and stands for 3 ticks before it advances a column a tick (all liquids, both arms).
- A symmetric column loses its mirror symmetry in the drawn picture for 9 to 10 ticks while it falls (both arms).
- The viscous oil dam pauses and creeps again: 8 to 9 drawn changes after a 10-tick quiet.
- A poured pool draws 1.5 to 18 cells more than its amount at rest (a partial top row drawn as cells: g:poured 57 cells for 39 cells' worth), alike.
- Air bubbles drawn as light cells rising slowly through the deep water column for the whole 60 ticks (deep:Water, both arms).
- The tree's own: water driven under mercury in the cauldron's well during a pour (R0 only; FX does not do it).

## 10. What was not done

- width:vessel (item 4's "bigger scenes"): not measured. Under both arms it ran at about 2 ticks a minute on the loaded machine (another project's thirteen Godot runs) and had reached tick 138 (R0) and 198 (FX) of about 460 after an hour; its job cap (5400 s) cut it at 21:42 (R0 at tick 190, FX at tick 280, both past the pour's stop at 184 and short of rest); the partial logs (`logs/<arm>/width__width_vessel.cut.txt`) were not read. Its record rows (spike 5: stop 184, at rest 263 under R0, 310 under F9) are the only figures.
- The device: not used (the twin sufficed); no device hash check was needed for that reason.
- Item 6 not run: the width boxes other than width:vessel, the sink set under R0 (the record's rows were read), pockets under R0. deep was run under both arms (item 10 of section 1). The game set's probe form (fill, fill_10, laid_scaled, poured, calm, level) was run under both arms: the same in A, B and C in all six (game:poured at rest +53 for +77, only in q). The 45 fixtures under R0 and F9 were read from spike 5's logs (the same tool on the same tree), not run again.
- The fixtures carry no drawn measure (the tool is spike 5's); their "visible" in item 4 is read from the cells' states.
- The centred pour of E1; a mirrored yardstick for the bare scenes other than b:dam:Water; a yardstick for w:second, w:idle and w:pour2.
- F12 on the outside, heap, rows, odd sets (item 8 asked for the pours, the one-liquid family scenes and the fixtures: done but pour:Mercury).

## 11. Every command that ran Godot, and what was stopped, refused or left running

All in the worktree, headless, `< /dev/null`, each under `timeout`, none under `-d`, none windowed. `SETTLING_DIR` was this folder's `logs/`, never the record.

- 19:30 `timeout 300 godot --headless --import --path .`; parse checks `timeout 120 godot --headless --path . --check-only --script <file>` of the three edited scripts (and of spk_run96.gd after each edit).
- 19:31 smoke: `SPK_COURSE=1 SPK_PAST=100 timeout 300 godot ... settling_probe.gd -- --set=family --scene=fill:11/16` and `LIQ_SPIKE=<FX> timeout 300 godot ... spk_run96.gd -- twin b:column` (two at once).
- Queues (background, `nohup timeout <cap> tools/compare_arm.sh ...`, each job `timeout 5400 godot --path . --headless --script <probe or runner> ...`): 19:35 R0 (pid 14101), FX (14102), R0s (14103); 19:51 extra_b (18186: R0, FX, F9, F12 bare scenes); 19:55 FX6 (19289: order, outside, heap, flips, rows, odd); 19:59 R06 (20889: the same less order); 20:07 extra_w (22410: w:pour2:Oil:Water FX and R0, R0's b:riserow again); 20:10 extra_fix (23089: FXshuf order, then `LIQ_SPIKE=<FX|F12> timeout 1500 godot --path . --headless --script <spike-5>/tools/spk_fixtures.gd`); 20:11 FXw (23142: width:vessel); 20:14 R0w (23341: width:vessel); 20:20 FXsink (24197); 20:26 F12 (25506: pour:Water, family, pour:Mercury); 20:35 R0idle (26785: w:idle); 20:39 FXdp (27365: deep, pockets, cap 2400 s); 20:46 FXgame (28937: the game set) and R0game (28938: the game set, then deep).
- 20:48 `tools/gates7.sh` three times (each `timeout 300 godot ... settling_probe.gd -- --gates=spk_gates/s7_<arm>`), and again at 20:58 (FX, F12), 21:05 (R0, FX) and at the end (R0, with deep).

**A slip against the brief's limit of eight Godot processes**: at 20:26 I read a list of eight of my running processes as seven and started the F12 queue, so nine ran at once from 20:26 until about 20:31, when two ended by themselves (logged in the running log). Nothing was signalled.

**A slip in a scene**: the first b:riserow:Oil under R0 laid an extra oil cell at (3,6) (a slip in the runner); the runner was mended at 19:58, that log kept as `R0/run96__b_riserow_Oil.wrongscene.txt` and the scene run again under R0; FX's ran after the mend.

Stopped: nothing; no process was signalled, mine or another's. Refused: nothing. Left running: nothing of mine (21:44: no process of this session's worktree, no queue); the two width:vessel jobs ended by their own cap. Crash reports in `~/Library/Logs/DiagnosticReports/`: 0 Godot reports (1 file in all) before the first run at 19:29 and after the last at 21:44. `project.godot` in the main repo shows a change ("4.6" to "4.8") dated Dec 16, from before this session; it was not touched. The records: about 1.1 MB of pictures, 26 MB of logs (the course lines a tick). The law files: `settle_flat.gd`, `liq_spike.gd` and every shader in `src/shaders/liquids/` hash as they did at 19:29 (33 files, shasum).
