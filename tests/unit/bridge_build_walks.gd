class_name BridgeBuildWalks
extends RefCounted
## A test helper, not a suite (no test_ prefix): the scenes, the observer's
## readers, the witnesses and the comparisons of
## bridge_build_walks_are_the_reference_walks and bridge_build_paths_count
## (tests/unit/test_bridge_walks.gd), the differential of form F1's second
## half (LiquidBridge.build's two direct entries in step 3's loop and the
## drop written in the walk of LiquidBridge._drop_and_list over the
## bridge's list) against ReferenceBridgeWalks. Each scene is made twice,
## the second with observe() (PassSpeedHelpers.set_references and its
## bridge an ObservedBridgeBuild, a ReferenceBridgeWalks that reads the
## state at three places of its build), and the two are stepped alike and
## compared behind every step by pair_differs: TestLiquidBridgeRest._differ
## (everything a tick leaves, its messages among it), the stubs' calls,
## the bridge's own scratch, its measures and the words its build's head
## writes (bridges_differ), the two objects the head keeps, each against
## its own tick's, the product's three counts against what the observer
## read off the state at that build (alone, opened, dropped), the
## reference's reading 0, and the observer's word for the first path
## against what the reference's _enter_alone answered for every cell.
##
## The observer's reading. For every cell of the bridge's list as step 1
## meets it (read_drops, drop_kind): "wall" and "dissolved" (a portion
## with a solvent word) go to LiquidBridge._drop_liquid; every other cell
## is dropped in the walk and counted: "alone" (liquid-owned portions
## alone, CellWorld.liquid_fine_mass above 0), "alone light" (the same,
## 0), "no portion", "no liquid" (none liquid-owned, every amount above
## 0), "no liquid, a slot of no amount", and for a cell holding liquid and
## a portion of another owner "share of no mass" (CellWorld.thermal_mass_fine
## 0), "share equal" (liquid_fine_mass equal to it) or "share". For every
## cell of steps 2 and 3 as step 3 reaches it, behind its carried rows
## (read_entry, reasons): the reasons that send it to the general
## functions, "wall", "sky", "escaped" (an escaped entry names it),
## "overflow" (an overflow entry names it), "no amount" (a merge slot in
## use at 0 or under) and "no room" (its portions and its merge slots in
## use together above CellWorld.SLOTS); a cell with no reason is "alone"
## (it holds no portion and its merge slots' sum is at or under
## CellWorld.PORTION_MAX_Q: the first path) or "open" (the second).
##
## The scenes. The crowd (BridgeWalks.crowd) and seven rooms (ROOMS,
## room()): six of the rest suite's, each by its maker
## (TestLiquidBridgeRest._five_keys, _nil_room, _sky_drop, _full_cell
## without and with escaped steam, _hand_room), and the hand room again
## with a second readback laid, so that its stub hands a built readback
## at every tick; all stepped by ticks. Four scenes stepped by
## boundaries made by hand (boundary(): the build, the build's messages
## and the sleeper's marks noted, the sleeper's begin_tick, the apply).
## The lone cell (lone(): one cell of a world of 8 by 8 named by two
## readbacks in turn). The trio (trio(): three cells of a world of 24 by
## 8, one a chunk, and a gap before one build). The scene apart
## (apart(): four cells of a world of 16 by 8, every one a state no tick
## can reach). And the bench: a world of 64 by 32 cells (eight chunks by
## four) with no ring, no air and no pass, whose table of substances is
## the fixture's and two more (chalk, a powder, id CHALK: with it a cell
## can hold six portions of no liquid, two gases and four powders, each
## under the owner its phase gives; and a light liquid, id LIGHT, for
## the spigot's sums), under a stub that hands the two readbacks A and B
## in turn (so that every build is made: the readback is another object
## at each), with a hand before each build (bench_step). Six steps: A at
## the even ones, B at the odd. B has six overflow entries (C_OVER, C_OVER_ONLY, C_HEX's two,
## Q_OVER_FULL, Q_SKY_FIVE) and no escaped entry; A has six escaped
## entries and no overflow entry. Every cell (x, 9), (x, 11) and (x, 13)
## with x even holds gravel 5 as powder at energy 3 (FILLER: the cell
## behind each bench cell, which a write one cell too far spoils and a
## read one cell too far meets), but (2, 13), (6, 13) and (30, 13).
## A cell whose state no tick can reach says so by the name of its class
## in brackets ([twice], [zero], ...): the classes, why no tick reaches
## each, and the rows of the task's mutation table each holds stand
## behind the cells.
## The cells, each with what the world holds at the start (its energy 100
## for each portion it holds unless said), what the hand does before a
## build, and its merge slots [substance kind amount] in slot order (the
## energies in merge()). MAX is CellWorld.PORTION_MAX_Q.
##
## C_FIRST (0, 0), the world's first cell, alone in its chunk: air 2 at
##   energy 0 and water ONE / 8 liquid-owned from the start (liquid the
##   bridge did not enter: the first build finds it by its walk of every
##   cell); water ONE / 4 at 30_000 in A and in B: the second path at
##   every step, the first fill a build sums, and no mark from step 2 on
##   (the share at every drop is the cell's whole energy, the air's fine
##   thermal mass being 0). A read that loses its cell term reads this
##   cell's words: air 2 alone while step 1 walks behind its drop, and
##   behind its entry water ONE / 4 liquid-owned in its second slot; its
##   scratch holds water ONE / 4 from step 1 on.
##
## Chunk row 1 (the cells written by hand or by several rules; no mark is
## read there). Row 9:
## C_ALONE (1, 9) nothing; water ONE / 2, mercury ONE / 4: the first path,
##   two portions; dropped alone from step 1 on. Before step 1 the hand
##   writes the solvent word 2 into its fifth slot, behind its portions.
##   No tick can reach it: [stale] (the word the hand writes before
##   step 1).
## C_BESIDE (2, 9) its filler's gravel; no slot; before steps 2 and 3 a
##   carried row of steam 50: the second path with no slot in use, beside
##   a cell that holds liquid (C_ALONE, entered before it).
## C_TWICE (3, 9) nothing; water ONE / 8, mercury ONE / 16, mercury
##   ONE / 32, water ONE / 64: the first path with a substance met twice
##   (the third slot joins the second portion, the fourth the first).
##   No tick can reach it: [twice] and [order].
## C_AFTER_FOUR (4, 9) its filler's gravel; water ONE / 8: the second
##   path between a cell whose four merge slots are in use (C_TWICE) and
##   a cell the merge names (C_BOUND).
## C_BOUND (5, 9) nothing; water MAX - ONE, mercury ONE: a fill at the
##   bound, the first path.
## C_ABOVE (7, 9) nothing; water MAX - ONE, mercury ONE + 1: a fill one
##   quantum above the bound in a cell that holds no portion: the second
##   path, and the fill's measure counts it.
## C_AT (9, 9) sand 1000 as powder; water MAX: the second path, a fill at
##   the bound (not counted).
## C_STEP (11, 9) sand 1000 as powder; water MAX, gravel 1, mercury 1: the
##   fill crosses the bound at its second slot from MAX itself, and its
##   third slot starts above it (counted once).
## C_MORE (13, 9) ash 1000 as powder; water 1, gravel MAX + 5 (sediment):
##   the first met of the largest portion (in its second slot, of another
##   kind than its first) and, under A, of the largest fill (MAX + 6).
## C_EQUAL (15, 9) ash 1000 as powder; water MAX + 5, mercury 1: equal to
##   both, and behind them.
## C_LESS (17, 9) ash 1000 as powder; water MAX + 3: under both.
## C_JOIN (19, 9) ash 1000 as powder; in A sand ONE / 16; in B sand
##   MAX + 1, mercury 1, sand 40: the third slot joins the first's portion
##   (MAX + 41, the build's largest, not counted again) in a cell that
##   holds a portion; the build's largest fill (MAX + 42).
##   No tick can reach it: [twice] (under B).
## C_GAS (21, 9) air ONE / 4; water ONE / 4: the second path; a plain
##   share from step 1 on. Before step 1 the hand writes the solvent word
##   1 into its fourth slot, behind its portions.
##   No tick can reach it: [stale] (the word the hand writes before
##   step 1).
## C_SLOTS (23, 9) air ONE / 8, sand 1000 and ash 1000 as powder; water
##   ONE / 8, gravel ONE / 16, mercury ONE / 16: three portions and three
##   slots, CellWorld.SLOTS exactly: the second path; six portions at the
##   drop, three of them liquid, with the filler's gravel behind its last.
## C_FULL (25, 9) air ONE / 8, sand 1000 and ash 1000 as powder; sand
##   ONE / 16, ash ONE / 16, water ONE / 8, mercury ONE / 16: three
##   portions and four slots, one above CellWorld.SLOTS: the general
##   functions, which refuse the mercury at every step.
## C_ESC_FIRST (27, 9) nothing; no slot; in A the escaped list's first
##   entry (steam 20): a cell the build lists by that entry alone.
## C_NIL_LATER (29, 9) nothing; water ONE / 8, mercury 0: a slot of no
##   amount behind one that has some: the general functions.
##   No tick can reach it: [nil].
## C_SKY (31, 9) a sky cell; water ONE / 8: the general functions (the
##   portion leaves by the sky).
## C_WALL (33, 9) an iron wall; water ONE / 8: the general functions; a
##   wall of the list from step 1 on, dropped by _drop_liquid.
## C_ESC (35, 9) nothing; water ONE / 4, and in A an escaped entry of
##   steam 1000: the general functions at the even steps (at step 0 a cell
##   the first path would take but for the entry), the second path at the
##   odd ones.
## C_ESC_ONLY (37, 9) nothing; no slot; in A two escaped entries (air 500,
##   steam 300): listed by them alone.
## C_BETWEEN (39, 9) nothing; water ONE / 8: the first path between two
##   cells with escaped entries.
## C_ESC_LAST (41, 9) sand 1000 as powder; water ONE / 8, and in A an
##   escaped entry (steam 700): a cell the second path would take but for
##   the entry.
## C_OVER (43, 9) nothing; sand ONE / 16, ash ONE / 16, water ONE / 16,
##   gravel ONE / 16, and in B an overflow entry of mercury ONE / 16: the
##   first path with four slots at the even steps, the general functions
##   at the odd ones.
## C_AFTER_OVER (45, 9) nothing; water ONE / 8: the first path in a build
##   whose readback has an overflow entry for another cell.
## C_CARRIED (47, 9) nothing; water ONE / 8; before steps 2 and 3 a
##   carried row of steam 200: the first path at steps 0 and 1, the second
##   from step 2 on (the row's steam stands in the cell as step 3 reaches
##   it).
## C_CARRIED_ONLY (49, 9) nothing; no slot; before step 2 two carried
##   rows (steam 100, laid before C_CARRIED's and C_BESIDE's, so the rows
##   stand out of their cells' order, and steam 150), before step 3 one:
##   the second path with no slot in use.
## C_GONE (51, 9) nothing; in A water ONE / 8, in B no slot: a cell of the
##   list that the merge no longer names: dropped alone and entered by the
##   first path with no slot in use.
## C_LIGHT (53, 9) nothing; a bubble of steam 2 (fine thermal mass 0): the
##   first path; dropped alone with its energy kept, so the first path
##   starts from an energy above 0.
## C_LIGHT_FIRST (55, 9) nothing; a bubble of steam 2, mercury ONE / 16:
##   liquid alone whose second portion alone has a fine thermal mass.
## C_HEAVY_FIRST (57, 9) nothing; water ONE / 8, a bubble of steam 2: the
##   same with the first.
## C_ZERO_MASS (59, 9) air 2; a bubble of steam 2: a share in a cell whose
##   whole fine thermal mass is 0.
## C_PEAK (61, 9) ash 1000 as powder; water MAX + 2 in A, MAX + 30 in B:
##   under B the largest portion and the largest fill among the cells
##   whose slots a merge can lay (C_JOIN's joined portion alone is
##   larger), and under A a portion and a fill under the largest of the
##   build before.
## Row 11:
## D_DISS (1, 11) air ONE / 4; water ONE / 8. Before every build from
##   step 1 on the hand lays water ONE / 8 liquid-owned, air ONE / 4 and
##   sand 1000 dissolved in the air (slot 1): the drop by _drop_liquid,
##   and the second path into a cell that holds a dissolved portion.
##   No tick can reach it: [dissolved].
## D_DISS_FIRST (3, 11) nothing; water ONE / 8. Before every build from
##   step 1 on the hand lays sand 1000 dissolved in slot 1 and water
##   ONE / 8 liquid-owned in slot 1: the solvent word in the first slot.
##   No tick can reach it: [dissolved].
## C_OWN_LATER (5, 11) gravel 1000 as powder; sand ONE / 16 and gravel
##   ONE / 16 (both sediment, in id order): the second path; its second
##   slot's substance stands in the cell's first slot under another
##   owner, behind the portion its first slot made.
## D_POWDER (7, 11) ash 1000 as powder; sand ONE / 16 (sediment). Before
##   every build from step 1 on the hand re-owns the cell's liquid-owned
##   sand as powder (CellWorld.move_owner, the handoff pass's rest): a
##   cell of the list with two portions, no liquid and no slot emptied,
##   and the second path beside its own substance under another owner. Before step 1 the hand writes
##   the solvent word 1 into its fourth slot, behind its portions.
##   No tick can reach it: [stale] (the word the hand writes before
##   step 1; the cell without it is a state of a tick).
## D_MOVES (9, 11) air ONE / 8; water ONE / 8, gravel ONE / 16, mercury
##   ONE / 16. Before every build from step 1 on the hand re-owns the
##   liquid-owned gravel as powder: at step 1 the cell is air, water,
##   gravel (powder), mercury, so the drop moves the gravel down a slot.
## D_ZERO_KEPT (11, 11) sand, ash and gravel 1000 each as powder; water
##   ONE / 8, gravel ONE / 16, mercury ONE / 16. Before every build from
##   step 1 on the hand lays air 0, sand 1000, ash 1000 and gravel 1000
##   (no liquid, four slots, the first of no amount).
##   No tick can reach it: [zero].
## D_ZERO_BEHIND (27, 11) nothing; water ONE / 8. Before every build from
##   step 1 on the hand lays sand 1000 as powder and air 0 (no liquid, two
##   slots, the second of no amount): the drop's compaction takes the
##   second slot out where its first holds an amount.
##   No tick can reach it: [zero].
## D_ZERO_SIX (29, 11) air ONE / 8, steam 1000 (gas), sand, ash and gravel
##   1000 each as powder; water ONE / 8: five portions and one slot. Before
##   every build from step 1 on the hand lays the five and chalk 0 as
##   powder: six slots, no liquid, the last of no amount: the drop's
##   compaction takes the sixth slot out, so that the water has a slot.
##   No tick can reach it: [zero].
## D_GONE_BEFORE (31, 11) nothing; in A water ONE / 4, in B no slot.
##   Before step 1 the hand adds sand 1000 as powder (CellWorld.
##   add_with_energy, as a pass that brought it would: behind the water):
##   at step 1 the drop takes the water out of the first slot, moves the
##   sand down and clears the slot the sand stood in, and no slot enters
##   the cell behind it.
## C_ZERO_SLOT (13, 11) nothing; in A water ONE / 8, in B no slot. Before
##   every even step the hand lays air 0 and sand 1000 as powder: the
##   second path into a cell holding a slot of no amount (its first),
##   which the compaction then drops.
##   No tick can reach it: [zero].
## C_ZERO_LAST (15, 11) nothing; no slot. Before steps 2 and 4 the hand
##   lays air ONE / 8 and sand 0 as powder and a carried row of air 100:
##   the second path with no slot in use and a slot of no amount last.
##   No tick can reach it: [zero].
## C_ALL_ZERO (17, 11) nothing; no slot. Before steps 2 and 4 the hand
##   lays air 0 and a carried row of air 0: every slot of the cell at 0.
##   No tick can reach it: [zero] (the slot, and its carried row of
##   amount 0).
## C_DANGLING (19, 11) nothing; in A water ONE / 8, in B no slot. Before
##   every even step the hand lays air ONE / 8 and sand 1000 whose solvent
##   word is 4, a slot the cell does not have: the compaction drops it.
##   No tick can reach it: [dangling].
## D_STRAY (23, 11) water ONE / 8 liquid-owned and air ONE / 8 from the
##   start, never named: liquid the bridge did not enter (a loaded
##   world's), found and dropped by the first build's walk of every cell.
## D_STRAY_NAMED (25, 11) water ONE / 8 liquid-owned from the start;
##   water ONE / 8: the same in a cell the readback names.
## Row 13:
## C_SIX_A (2, 13) and C_SIX_B (6, 13), in their fillers' place: six
##   portions of no liquid from the start (air ONE / 8 and steam 1000 as
##   gas; sand, ash, gravel and chalk 1000 each as powder), never named:
##   the slot before the first of the cell behind each is in use.
## C_AFTER_A (3, 13) nothing; water ONE / 8: the first path, dropped alone
##   from step 1 on, behind C_SIX_A.
## C_AFTER_B (7, 13) air ONE / 8; water ONE / 8: the second path, a share
##   from step 1 on, behind C_SIX_B.
## C_OPEN_FOUR (13, 13) air ONE / 8; sand, ash, water and mercury ONE / 16
##   each: the second path with four slots in use.
## C_FIVE (11, 13) air ONE / 8, steam 1000 (gas), sand, ash and gravel
##   1000 each as powder; water ONE / 8: five portions and one slot,
##   CellWorld.SLOTS exactly: at the drop five portions kept and one
##   liquid, with the filler's gravel behind its last slot.
## C_STALE (15, 13) nothing; water ONE / 8, mercury ONE / 16; at the start
##   the solvent word 2 in its second slot, behind its portions (it holds
##   none): the first path writes that slot at step 0.
##   No tick can reach it: [stale].
## C_STALE_OPEN (17, 13) sand 1000 as powder; water ONE / 8; at the start
##   the solvent word 3 in its second slot, behind its one portion: the
##   second path writes that slot at step 0.
##   No tick can reach it: [stale].
## C_JOIN_FIRST (19, 13) nothing; in A sand ONE / 16; in B sand MAX + 1,
##   mercury 1, sand 40: the second path into a cell that holds no portion
##   (the fill is above the bound), whose third slot joins the portion in
##   the cell's first slot.
##   No tick can reach it: [twice] (under B).
## C_JOIN_DISS (21, 13) sand 1000 as powder dissolved in slot 1 and air
##   ONE / 8 in slot 1, from the start; in A gravel ONE / 16; in B gravel
##   100, mercury 1, gravel 8: the second path's third slot joins a
##   portion in a cell whose first slot holds a solvent word.
##   No tick can reach it: [dissolved], and [twice] under B.
## C_OVER_ONLY (23, 13) nothing; no slot; in B an overflow entry of
##   mercury ONE / 16; before step 3 a carried row of steam 60: a cell
##   listed by its overflow entry alone, and by it before its carried row.
##   No tick can reach it: [over-only].
## C_HEX (27, 13) nothing; in A no slot; in B sand, ash and water
##   ONE / 16 each and a bubble of steam 2, and two overflow entries
##   (gravel ONE / 16 as sediment, mercury ONE / 16): six keys in id
##   order, the fifth and the sixth in the overflow list, as the merge
##   lays them. The general functions at the odd steps, which leave six
##   liquid-owned portions; at the even steps from 2 on a cell of liquid
##   alone with six portions, dropped whole, with its filler's gravel
##   behind its last slot.
## C_QUAD (30, 13), in its filler's place, nothing; sand, ash, water and
##   gravel ONE / 16 each: the first path with four portions, before a
##   cell the merge names.
## C_QUAD_NEXT (31, 13) nothing; water MAX - ONE, mercury ONE: the first
##   path at the bound, behind a cell whose four merge slots are in use.
## C_JOIN_LAST (33, 13) ash 1000 as powder; in A sand ONE / 16; in B
##   mercury 1, sand 100, sand 8: the second path's third slot joins the
##   portion its second slot made, the cell's last.
##   No tick can reach it: [twice] and [order] (under B).
## C_WORDS (37, 13) nothing; no slot. Before step 2 the hand lays six
##   portions (air ONE / 8 and steam 1000 as gas; sand, ash, gravel and
##   chalk 1000 each as powder), each with the solvent word 7, a slot no
##   cell has, and a carried row of steam 10, which the full cell
##   refuses: the second path with no slot in use into a cell whose every
##   slot holds an amount and a solvent word; the compaction drops all
##   six.
##   No tick can reach it: [dangling].
##
## Chunk rows 0, 2 and 3: one cell a chunk (two where said), never
## written by hand, so that a mark in its chunk behind a build is that
## cell's (bench_step notes the sleeper's marks behind the build, before
## the begin_tick clears them).
## Q_SAME (11, 3) water ONE / 2 at 100_000 in A and in B: entered by the
##   first path as it was dropped: no mark from step 1 on.
## Q_ENERGY (19, 3) water ONE / 2 at 100_000 in A, at 100_016 in B: the
##   energy alone differs: marked.
## Q_COUNT (27, 3) in A water ONE / 4 at 60_000 and mercury ONE / 8 at
##   40_000, in B water ONE / 4 at 100_000: the number of portions alone
##   differs (and its first portion and its energy stand): marked.
## Q_SUBSTANCE (35, 3) in A water ONE / 4, in B mercury ONE / 4, both at
##   70_000: the substance alone differs: marked.
## Q_AMOUNT (43, 3) water ONE / 4 in A, ONE / 4 + 1 in B, both at 70_000:
##   the amount alone differs: marked.
## Q_ORDER (51, 3) in A water ONE / 4 at 60_000 then mercury ONE / 8 at
##   40_000, in B the same two slots in the other order: the portions
##   stand in another order than they were dropped in and are the same
##   set: no mark from step 1 on (LiquidBridge._changed decides).
##   No tick can reach it: [order] (under B).
## Q_SLOT (59, 3) water ONE / 8 and mercury ONE / 8 in A, ONE / 8 + 1 in
##   B, the energies alike: the second portion's amount alone differs,
##   and in A the two amounts are one figure.
## Q_SLOT_SUB (3, 19) water ONE / 4 and in A mercury ONE / 8, in B gravel
##   ONE / 8, the energies alike: the second portion's substance alone.
## Q_OPEN_SAME (11, 19) air 2 at energy 0; water ONE / 2 at 100_000 in A
##   and in B: the second path, the share at every drop the cell's whole
##   energy (the air's fine thermal mass is 0), so the cell stands as it
##   was: no mark from step 1 on.
## Q_OPEN_AMOUNT (19, 19) air 2 at energy 0; water ONE / 2 in A, ONE / 2
##   + 1 in B, both at 100_000: the second path, the energy as it was and
##   the amount another: marked by LiquidBridge._changed alone.
## Q_SKY (27, 19) a sky cell holding sand 1000 as powder at energy 500;
##   water ONE / 8: the general functions; a cell named and not dropped
##   whose energy above 0 stands: no mark at any step.
## Q_NIL (35, 19) nothing; water 0 at energy 7: the general functions,
##   marked at every step (the energy stays in the cell).
##   No tick can reach it: [nil].
## Q_GONE (43, 19) nothing; in A water ONE / 8 at energy 0, in B no slot:
##   at an even step from 2 on a cell named and not dropped that takes
##   the portion the build before the last dropped from it, at the
##   energy it has: marked (it held no portion).
## C_LAST (63, 31) the world's last cell, alone in its chunk: sand 1000
##   as powder and water ONE / 8 liquid-owned from the start; in A water
##   MAX, in B no slot: the second path, at the even steps a fill at the
##   bound, the last fill a build sums; at the even steps from 2 on a
##   cell the list of the cells that hold liquid does not hold, found by
##   the walk of the readback's first slots at its last cell.
## Q_CARRIED (51, 19) nothing; no slot; before steps 2 and 3 a carried
##   row of steam 30 at energy 0: the cell's energy stands and it holds
##   no liquid, so the mark behind the build is the carried row's own
##   (LiquidBridge._add_gas marks the cell it adds to).
## Q_CLOSED (13, 19), in Q_OPEN_SAME's chunk, nothing; water ONE at
##   200_000 in A and in B (the merge closes the cell); before step 2 a
##   carried row of steam 2 at energy 0, which step 3 of that build
##   enters beside the water. At step 3 the drop leaves the steam alone
##   in the cell, the displacement moves it to the cell above (13, 18), in
##   the same chunk, and the first path enters the water as it was
##   dropped: the chunk's mark behind that build is the displacement's
##   own (LiquidBridge._displace hands GasDisplacement.run the sleeper).
## Q_ESCAPED (53, 19), in Q_CARRIED's chunk, nothing; no slot; in A the
##   escaped list's last entry, steam 40 at energy 0: at step 4, where
##   Q_CARRIED has no carried row, the chunk's mark behind the build is
##   the escaped entry's own (LiquidBridge._enter_escaped hands
##   _add_gas the sleeper).
## Q_FULL (3, 27) air ONE / 8, steam 1000 (gas), sand, ash and gravel
##   1000 each as powder; water ONE / 4 in A, ONE / 2 in B, and mercury
##   ONE / 16: five portions and two slots, one above CellWorld.SLOTS: the
##   general functions, which enter the water and refuse the mercury at
##   every step; the water's amount is another at every step, so the
##   chunk's mark behind every build from step 1 on is the general
##   functions' own (build's `if _changed(cell)` behind them).
## Q_OVER_FULL (11, 27) air ONE / 8 and steam 1000 (gas); in A no slot;
##   in B sand, ash, water and gravel ONE / 16 each and an overflow entry
##   of mercury ONE / 16: two portions and four slots fill the cell, and
##   the overflow entry is refused (LiquidBridge._enter_overflow's
##   refusal, booked as handed).
## Q_SKY_FIVE (19, 27) a sky cell, nothing; in A no slot; in B sand, ash,
##   water and gravel ONE / 16 each and an overflow entry of mercury
##   ONE / 16: all five leave by the sky, so the cell holds no liquid
##   behind the build and the next build's list does not hold it: a cell
##   an overflow entry named at the build before and nothing names now.
## The spigot's figures: A says five quanta of the light liquid at
## energy 0, their ambient energy (LiqSpigot.ambient_energy floors it to
## 0, which bench() asserts); B an energy of 7 with no amount. No tick
## can reach B's: [spigot].
## Before step 4 the hand doubles water's heat capacity in the tick's own
## props (BridgeWalks.raise_heat_capacity), so the drop of step 4 reads
## the column as it stands at that build (LiquidBridge._fine_tables at the
## head of the walk, R2-L9).
##
## States outside the design. No tick can reach the states below; they
## are laid so that the build's words are held to the general functions'
## on every state the types admit. Why none is a state of a tick, from
## the texts of both sides of the bridge:
## - A solvent word other than -1 ([dissolved], [stale], [dangling]):
##   CellWorld._init fills the words with -1, and the statements that
##   write one under src write -1 (CellWorld.add_portion from every
##   caller, CellWorld.compact, GasPooling's two walks, the bridge's
##   three) or move a word that is already there (CellWorld.move_owner,
##   CellWorld.compact); no statement queues a solute to the solver
##   (LiquidEdits.add_add_solute and add_scale_solute have no caller).
## - [zero]: every statement under src/cells that lowers a portion's
##   amount is followed, before its pass returns, by the compaction of
##   the cell where it reached 0, and no statement adds an amount of 0
##   that stays.
## - [nil], [twice], [order], [over-only], [over-order]: the merge
##   (src/liquids/twin/stage_merge.gd) passes a particle of amount 0 by,
##   lays a cell's keys once each, in the order of their ids, from the
##   cell's first slot on, and makes an overflow entry for the fifth key
##   of a cell and later ones alone, cell by cell; two slots of one
##   substance would be two kinds of it, and build asserts the one kind
##   its phase gives (kind_agrees).
## - [spigot]: LiqSpigot._spawn adds a spawned particle's amount, above
##   0, with its energy.
## - [held]: a solver that was handed spawn entries builds its readback
##   anew (LiquidTwinSolver and the device's solver wake on such an
##   apply).
## The classes, the cells of each, and the rows of the task's mutation
## table (logs/task-9 of the round's ledger) that the differential sees
## on that class's states and on no state a tick can reach (a row under
## two classes is seen on either alone). The task's report proves each
## of these rows equivalent on every state a tick can reach, from its own
## mutated text:
## - [dissolved] a portion whose solvent word names a slot of its
##   cell. Cells: D_DISS, D_DISS_FIRST, C_JOIN_DISS. Rows: 9-578.
## - [stale] a solvent word other than -1 in a slot behind its cell's
##   portions. Cells: C_ALONE, C_GAS and D_POWDER before step 1;
##   C_STALE, C_STALE_OPEN. Rows: 9-220, 9-457, 9-459, 9-578, 9-580,
##   9-811, 9-914, 9-1010, 9-1123, 9-1125, 9-1127, 9-1203, 9-1233,
##   9-1238, 9-1413, 9-1430, 9-1513, 9-1529, 9-1564.
## - [dangling] a solvent word naming a slot its cell does not hold.
##   Cells: C_DANGLING, C_WORDS. Rows: 9-5, 9-640, 9-642, 9-644,
##   9-645, 9-647, 9-649, 9-650, 9-667, 9-1434.
## - [zero] a portion of amount 0 held in a cell at a build. Cells:
##   D_ZERO_KEPT, D_ZERO_BEHIND, D_ZERO_SIX, C_ZERO_SLOT, C_ZERO_LAST,
##   C_ALL_ZERO. Rows: 9-5, 9-633, 9-635, 9-637, 9-639, 9-643, 9-645,
##   9-647, 9-649, 9-650, 9-667, 9-1124, 9-1126, 9-1433.
## - [nil] a merge slot in use whose amount is 0. Cells: C_NIL_LATER,
##   Q_NIL; the room "no amount" (TestLiquidBridgeRest._nil_room).
##   Rows: 9-366, 9-367, 9-369, 9-370, 9-402, 9-512, 9-720, 9-721.
## - [twice] a substance named twice among a cell's merge slots and
##   overflow entries. Cells: C_TWICE, C_JOIN, C_JOIN_FIRST,
##   C_JOIN_DISS and C_JOIN_LAST under B; the crowd's CROWD_TWICE and
##   the second overflow entry of its cells of five keys. Rows: 9-1,
##   9-433, 9-439, 9-441, 9-443, 9-446, 9-447, 9-448, 9-468, 9-540,
##   9-547, 9-550, 9-553, 9-554, 9-555, 9-556, 9-558, 9-562, 9-566,
##   9-567, 9-568, 9-569, 9-570, 9-597, 9-626, 9-627, 9-1407, 9-1408,
##   9-1425, 9-1426.
## - [order] a cell's merge slots out of the order of their
##   substances' ids. Cells: Q_ORDER under B (C_TWICE and C_JOIN_LAST
##   under B, cells of [twice], are out of order too and are laid with
##   that class). Rows: 9-496, 9-504.
## - [over-only] an overflow entry for a cell with a free merge slot.
##   Cells: C_OVER_ONLY; the crowd's CROWD_LONE. Rows: 9-1329, 9-1332,
##   9-1333, 9-1370, 9-1373.
## - [over-order] the overflow list out of cell order. Cells: the
##   crowd's readback of an odd turn (its list reversed). Rows: none.
## - [spigot] the spigot's energy with no amount. Cells: readback B's
##   sums. Rows: 9-136.
## - [dissolved] with [twice] in one cell. Cells: C_JOIN_DISS under B
##   (the rows that neither class shows alone). Rows: 9-559.
## - [apart] the scene apart: [stale] in the world's first cell at the
##   slot where a cell of [twice] joins, and [over-only] at the first
##   and at the last cell of the overflow's index. Cells: A_FIRST with
##   A_JOIN; A_OVER_FIRST, A_OVER_LAST (apart()). Rows: 9-547, 9-550,
##   9-553, 9-554, 9-555, 9-556, 9-558, 9-566, 9-567, 9-568, 9-914,
##   9-1010, 9-1329, 9-1332, 9-1333, 9-1360, 9-1361, 9-1370, 9-1373,
##   9-1424, 9-1425, 9-1430, 9-1529.
## - [held] a held readback behind an apply that handed the solver
##   spawn entries. Cells: the room "hand room" from its tick 7 on
##   (its stub takes no spawn and hands the readback it holds;
##   TestLiquidBridgeRest._hand_room says so). Rows: none.
## Laid by hand, and states a tick can reach: a liquid-owned portion
## re-owned as powder (HandoffPass._rest); liquid in the world at a
## bridge's first build, its list not known (a world loaded with its
## bridge: LiquidBridge.load leaves the list unknown); a carried row (an
## escaped portion a full cell refused); a wall that holds liquid (the
## twin's push-out leaves a particle in an obstacle cell that has no open
## neighbour, src/liquids/twin/stage_advect.gd); a cell of six portions;
## a merge slot at energy 0 (Q_GONE: the apply hands the solver a cell's
## share of its energy, which CellWorld.energy_share floors, to 0 for few
## quanta of liquid beside much of another owner; the build reads a
## slot's energy and never its temperature); a portion or a fill above
## the portion's bound (the solver's pool has no such bound: rulings R65,
## R135 and R147 give the build its two messages for them); a tick the
## sleeper began with no build (gap(): CellTick runs one while no solver
## is attached); and a column of the props written between two builds
## (BridgeWalks.raise_heat_capacity).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const P := preload("res://tests/unit/pass_speed_helpers.gd")
const W := preload("res://tests/unit/bridge_walks.gd")

const ONE := FixedMath.FRAC_ONE
const MAX := CellWorld.PORTION_MAX_Q
const LIQUID := CellWorld.OWNER_LIQUID
const GAS := CellWorld.OWNER_GAS
const POWDER := CellWorld.OWNER_POWDER
const K_LIQUID := LiquidConstants.KIND_LIQUID
const K_GAS := LiquidConstants.KIND_GAS
const K_SEDIMENT := LiquidConstants.KIND_SEDIMENT
const MERGE_SLOTS := LiquidConstants.MERGE_SLOTS

const BENCH_W := 64
const BENCH_H := 32
const BENCH_STEPS := 6
const C_FIRST := 0
const C_ALONE := 9 * BENCH_W + 1
const C_BESIDE := 9 * BENCH_W + 2
const C_TWICE := 9 * BENCH_W + 3
const C_AFTER_FOUR := 9 * BENCH_W + 4
const C_BOUND := 9 * BENCH_W + 5
const C_ABOVE := 9 * BENCH_W + 7
const C_AT := 9 * BENCH_W + 9
const C_STEP := 9 * BENCH_W + 11
const C_MORE := 9 * BENCH_W + 13
const C_EQUAL := 9 * BENCH_W + 15
const C_LESS := 9 * BENCH_W + 17
const C_JOIN := 9 * BENCH_W + 19
const C_GAS := 9 * BENCH_W + 21
const C_SLOTS := 9 * BENCH_W + 23
const C_FULL := 9 * BENCH_W + 25
const C_ESC_FIRST := 9 * BENCH_W + 27
const C_NIL_LATER := 9 * BENCH_W + 29
const C_SKY := 9 * BENCH_W + 31
const C_WALL := 9 * BENCH_W + 33
const C_ESC := 9 * BENCH_W + 35
const C_ESC_ONLY := 9 * BENCH_W + 37
const C_BETWEEN := 9 * BENCH_W + 39
const C_ESC_LAST := 9 * BENCH_W + 41
const C_OVER := 9 * BENCH_W + 43
const C_AFTER_OVER := 9 * BENCH_W + 45
const C_CARRIED := 9 * BENCH_W + 47
const C_CARRIED_ONLY := 9 * BENCH_W + 49
const C_GONE := 9 * BENCH_W + 51
const C_LIGHT := 9 * BENCH_W + 53
const C_LIGHT_FIRST := 9 * BENCH_W + 55
const C_HEAVY_FIRST := 9 * BENCH_W + 57
const C_ZERO_MASS := 9 * BENCH_W + 59
const C_PEAK := 9 * BENCH_W + 61
const D_DISS := 11 * BENCH_W + 1
const D_DISS_FIRST := 11 * BENCH_W + 3
const D_POWDER := 11 * BENCH_W + 7
const D_MOVES := 11 * BENCH_W + 9
const D_ZERO_KEPT := 11 * BENCH_W + 11
const D_ZERO_BEHIND := 11 * BENCH_W + 27
const D_ZERO_SIX := 11 * BENCH_W + 29
const C_ZERO_SLOT := 11 * BENCH_W + 13
const C_ZERO_LAST := 11 * BENCH_W + 15
const C_ALL_ZERO := 11 * BENCH_W + 17
const C_DANGLING := 11 * BENCH_W + 19
const D_STRAY := 11 * BENCH_W + 23
const D_STRAY_NAMED := 11 * BENCH_W + 25
const C_SIX_A := 13 * BENCH_W + 2
const C_AFTER_A := 13 * BENCH_W + 3
const C_SIX_B := 13 * BENCH_W + 6
const C_AFTER_B := 13 * BENCH_W + 7
const C_FIVE := 13 * BENCH_W + 11
const C_OPEN_FOUR := 13 * BENCH_W + 13
const C_STALE := 13 * BENCH_W + 15
const C_STALE_OPEN := 13 * BENCH_W + 17
const C_JOIN_FIRST := 13 * BENCH_W + 19
const C_JOIN_DISS := 13 * BENCH_W + 21
const C_OVER_ONLY := 13 * BENCH_W + 23
const C_HEX := 13 * BENCH_W + 27
const C_QUAD := 13 * BENCH_W + 30
const C_QUAD_NEXT := 13 * BENCH_W + 31
const C_JOIN_LAST := 13 * BENCH_W + 33
const C_WORDS := 13 * BENCH_W + 37
const Q_SAME := 3 * BENCH_W + 11
const Q_ENERGY := 3 * BENCH_W + 19
const Q_COUNT := 3 * BENCH_W + 27
const Q_SUBSTANCE := 3 * BENCH_W + 35
const Q_AMOUNT := 3 * BENCH_W + 43
const Q_ORDER := 3 * BENCH_W + 51
const Q_SLOT := 3 * BENCH_W + 59
const Q_SLOT_SUB := 19 * BENCH_W + 3
const Q_OPEN_SAME := 19 * BENCH_W + 11
const Q_OPEN_AMOUNT := 19 * BENCH_W + 19
const Q_SKY := 19 * BENCH_W + 27
const Q_NIL := 19 * BENCH_W + 35
const Q_GONE := 19 * BENCH_W + 43
const Q_CARRIED := 19 * BENCH_W + 51
const Q_ESCAPED := 19 * BENCH_W + 53
const C_OWN_LATER := 11 * BENCH_W + 5
const D_GONE_BEFORE := 11 * BENCH_W + 31
const Q_FULL := 27 * BENCH_W + 3
const Q_OVER_FULL := 27 * BENCH_W + 11
const Q_SKY_FIVE := 27 * BENCH_W + 19
const Q_CLOSED := 19 * BENCH_W + 13
const C_LAST := BENCH_W * BENCH_H - 1
## The rows whose even columns hold the gravel behind each bench cell
## (FILLER), but where a cell of six portions stands (C_SIX_A, C_SIX_B)
## and at C_QUAD.
const FILLED_ROWS: Array[int] = [9, 11, 13]
## The id of the powder the bench's table holds beyond the fixture's eight
## substances.
const CHALK := 9
## The bench's light liquid (bench() adds it to the tick's props and
## asserts the id): the density and the heat capacity of the fixture's
## steam, so that five quanta of it have an ambient energy of 0, which
## the spigot's sums of readback A say.
const LIGHT := 10
## The step before which water's heat capacity is doubled.
const RAISE_STEP := 4
## The lone scene's cell, the first of its 8 by 8 world, the amount its
## readbacks name and the steps it is stepped.
const LONE_CELL := 0
const LONE_AMOUNT := MAX / 2 + 1
const LONE_STEPS := 4
## The cells of the scene apart (apart()) and its steps.
const A_FIRST := 0
const A_OVER_FIRST := 3
const A_JOIN := 3 * 16 + 9
const A_OVER_LAST := 7 * 16 + 14
const APART_STEPS := 4
## The trio's cells (trio()), its steps and the step a gap stands before.
const T_FIRST := 0
const T_SUB := 3 * 24 + 11
const T_AMT := 3 * 24 + 19
const TRIO_STEPS := 4
const TRIO_GAP := 2
## The rest suite's rooms of the paths' edges, by name, and the ticks each
## pair is stepped (the length of the rest suite's own row for the room).
const ROOMS: PackedStringArray = ["five keys", "no amount", "sky", "full cell", "full cell with steam", "hand room", "hand room anew"]
const ROOM_TICKS: Array[int] = [6, 6, 6, 6, 6, 10, 10]


static func new_record() -> Dictionary:
	## An observer's record of one build: whether the build was made (not
	## the identity), whether the bridge knew its list, the kind of every
	## cell of the list at the drop (drop_kind) and of every cell of steps
	## 2 and 3 as step 3 reached it ("alone", "open" or "general"), the
	## reasons of each ("why", reasons()), what the reference's
	## _enter_alone answered for each ("answers"), the witnesses' names,
	## and the cells where the reader's word for the first path and that
	## answer part.
	return {"made": false, "known": false, "drops": {}, "entries": {}, "why": {}, "answers": {}, "notes": {}, "disagree": PackedInt32Array()}


static func drop_kind(w: CellWorld, p: CellProps, cell: int) -> String:
	## The kind of a cell of the bridge's list as step 1 meets it (the
	## header), read by the world's law functions.
	if w.mask[cell] == CellWorld.MASK_WALL:
		return "wall"
	var base := cell * CellWorld.SLOTS
	var liquid := 0
	var nil := false
	for s in range(w.count[cell]):
		if w.solvent[base + s] != -1:
			return "dissolved"
		if w.owner[base + s] == LIQUID:
			liquid += 1
		elif w.amount[base + s] == 0:
			nil = true
	if w.count[cell] == 0:
		return "no portion"
	if liquid == w.count[cell]:
		return "alone" if w.liquid_fine_mass(cell, p) > 0 else "alone light"
	if liquid == 0:
		return "no liquid, a slot of no amount" if nil else "no liquid"
	var whole := w.thermal_mass_fine(cell, p)
	if whole == 0:
		return "share of no mass"
	return "share equal" if w.liquid_fine_mass(cell, p) == whole else "share"


static func word_behind(w: CellWorld, cell: int) -> bool:
	## Whether a slot behind the cell's portions holds a solvent word (a
	## state laid by hand: a slot the cell does not count holds -1).
	for s in range(w.count[cell], CellWorld.SLOTS):
		if w.solvent[cell * CellWorld.SLOTS + s] != -1:
			return true
	return false


static func read_drops(w: CellWorld, p: CellProps, known: bool, cells: PackedInt32Array, rec: Dictionary) -> void:
	## The observer's reader at the head of _drop_and_list: the kind of
	## every cell of the bridge's list, when the bridge knows it, and the
	## witnesses: "drop: <kind>" for each kind met, and for a cell dropped
	## in the walk "drop: a liquid portion before another's" (the
	## compaction moves a portion down), "drop: six portions", "drop: five
	## portions kept beside one liquid" (a cell of six), "drop: alone, six
	## portions", "drop: behind a
	## cell of six portions" for a cell of liquid alone and for one with a
	## portion of another owner, and "drop: a solvent word behind the
	## portions" for each of the kinds alone, share and no liquid; "the
	## list not known" for a build that walks every cell.
	rec["known"] = known
	var notes: Dictionary = rec["notes"]
	if not known:
		notes["the list not known"] = true
		return
	var drops: Dictionary = rec["drops"]
	for cell in cells:
		var kind := drop_kind(w, p, cell)
		drops[cell] = kind
		notes["drop: " + kind] = true
		if kind == "wall" or kind == "dissolved":
			continue
		var base := cell * CellWorld.SLOTS
		var liquid_met := false
		var liquid := 0
		for s in range(w.count[cell]):
			if w.owner[base + s] == LIQUID:
				liquid_met = true
				liquid += 1
			elif liquid_met and w.amount[base + s] != 0:
				notes["drop: a liquid portion before another's"] = true
		if w.count[cell] == CellWorld.SLOTS:
			notes["drop: six portions"] = true
			if liquid == 1:
				notes["drop: five portions kept beside one liquid"] = true
			if liquid == CellWorld.SLOTS:
				notes["drop: alone, six portions"] = true
		if cell > 0 and w.count[cell - 1] == CellWorld.SLOTS and w.count[cell] > 0:
			notes["drop: behind a cell of six portions, " + ("liquid alone" if liquid == w.count[cell] else "a share")] = true
		if word_behind(w, cell):
			notes["drop: a solvent word behind the portions, " + kind] = true


static func reasons(w: CellWorld, r: BridgeReadback, cell: int) -> PackedStringArray:
	## The reasons that send a cell of steps 2 and 3 to the general
	## functions as step 3 reaches it (the header), none for a cell one of
	## the two paths takes.
	var why := PackedStringArray()
	if w.mask[cell] == CellWorld.MASK_WALL:
		why.append("wall")
	if w.mask[cell] == CellWorld.MASK_SKY:
		why.append("sky")
	if r.escaped_cell.has(cell):
		why.append("escaped")
	for e in r.overflow:
		if int(e["cell"]) == cell:
			why.append("overflow")
			break
	var used := 0
	var nil := false
	for k in range(MERGE_SLOTS):
		var at := cell * MERGE_SLOTS + k
		if r.slot_substance[at] != 0:
			used += 1
			if r.slot_amount[at] <= 0:
				nil = true
	if nil:
		why.append("no amount")
	if w.count[cell] + used > CellWorld.SLOTS:
		why.append("no room")
	return why


static func read_entry(w: CellWorld, r: BridgeReadback, cell: int, rec: Dictionary) -> void:
	## The observer's reader at the head of _enter_alone, for one cell as
	## step 3 reaches it: its kind ("general" with a reason, else "alone"
	## or "open") and the witnesses the state shows (the names of
	## TestBridgeWalks.BUILD_WITNESSES without their scene).
	var notes: Dictionary = rec["notes"]
	var entries: Dictionary = rec["entries"]
	var why := reasons(w, r, cell)
	var whys: Dictionary = rec["why"]
	whys[cell] = why
	var base := cell * CellWorld.SLOTS
	var held := w.count[cell]
	var used := 0
	var fill := 0
	var twice := false
	var running := false
	var over := false
	var later_nil := false
	var beside := false
	var subs: Array[int] = []
	for k in range(MERGE_SLOTS):
		var at := cell * MERGE_SLOTS + k
		var sub := r.slot_substance[at]
		if sub == 0:
			continue
		used += 1
		fill += r.slot_amount[at]
		if r.slot_amount[at] > MAX:
			over = true
		if r.slot_amount[at] <= 0 and k > 0:
			later_nil = true
		if subs.has(sub):
			twice = true
			if subs[subs.size() - 1] == sub:
				running = true
		subs.append(sub)
		for s in range(held):
			if w.substance[base + s] == sub and w.owner[base + s] != LIQUID:
				beside = true
	if not why.is_empty():
		entries[cell] = "general"
		if why.size() == 1:
			notes["general: " + why[0]] = true
			if why[0] == "no room" and held + used == CellWorld.SLOTS + 1:
				notes["general: one slot short"] = true
			if why[0] == "no amount" and later_nil:
				notes["general: no amount in a later slot"] = true
			if why[0] == "escaped":
				notes["general: escaped, else " + ("alone" if held == 0 and fill <= MAX else "open")] = true
			if why[0] == "overflow" and used == 0:
				notes["general: an overflow entry and no slot"] = true
		return
	var behind_four := cell > 0 and r.slot_substance[cell * MERGE_SLOTS - 1] != 0
	var before_named := cell + 1 < w.cell_count and r.slot_substance[(cell + 1) * MERGE_SLOTS] != 0
	if held == 0 and fill <= MAX:
		entries[cell] = "alone"
		notes["alone"] = true
		if behind_four:
			notes["alone, behind a cell of four merge slots"] = true
			if fill == MAX:
				notes["alone at the bound, behind a cell of four merge slots"] = true
		if before_named:
			notes["alone, before a cell the merge names"] = true
		if running:
			notes["alone, a substance twice in two slots running"] = true
		if used == 0:
			notes["alone, no slot in use"] = true
		if used == MERGE_SLOTS and not twice:
			notes["alone, four portions"] = true
		if twice:
			notes["alone, a substance twice"] = true
		if fill == MAX:
			notes["alone at the bound"] = true
		if w.energy[cell] != 0:
			notes["alone, an energy in the cell"] = true
		if used > 1 and w.solvent[base + 1] != -1:
			notes["alone, a solvent word in a slot it writes"] = true
		return
	entries[cell] = "open"
	notes["open"] = true
	if behind_four:
		notes["open, behind a cell of four merge slots"] = true
	if before_named:
		notes["open, before a cell the merge names"] = true
	if running:
		notes["open, a substance twice in two slots running"] = true
	var worded := held > 0
	for s in range(held):
		if w.amount[base + s] == 0 or w.solvent[base + s] == -1:
			worded = false
	if worded and used == 0:
		notes["open, no slot in use and every portion with a solvent word"] = true
	if held == 0:
		notes["open, no portion and a fill above the bound"] = true
		if twice:
			notes["open, no portion and a substance twice"] = true
	if used == 0:
		notes["open, no slot in use"] = true
		if cell > 0 and w.owner.slice((cell - 1) * CellWorld.SLOTS, cell * CellWorld.SLOTS).has(LIQUID):
			notes["open, no slot in use, behind a cell that holds liquid"] = true
	if held + used == CellWorld.SLOTS:
		notes["open, the last free slot taken"] = true
	if twice:
		notes["open, a substance twice"] = true
		if held > 0 and w.solvent[base] != -1:
			notes["open, a substance twice behind a solvent word in the first slot"] = true
	if beside:
		notes["open beside its own substance under another owner"] = true
	if held > 0 and fill == MAX:
		notes["open at the bound"] = true
	if over:
		notes["open, a portion above the bound"] = true
	if used > 0 and held < CellWorld.SLOTS and w.solvent[base + held] != -1:
		notes["open, a solvent word in the slot it writes"] = true
	for s in range(held):
		if w.amount[base + s] == 0:
			notes["open, then the compaction"] = true
			if s == held - 1:
				notes["open, the last slot of no amount"] = true
			if held == 1:
				notes["open, its one slot of no amount"] = true
		if w.solvent[base + s] != -1:
			notes["open, a solvent word held"] = true


static func read_entered(cell: int, entered: int, rec: Dictionary) -> void:
	## The observer's reader behind _enter_alone: the function's answer
	## is kept, and the cell is noted where the reader's word (read_entry:
	## "alone" or not) and the answer (0 or more, or -1) part.
	var entries: Dictionary = rec["entries"]
	var answers: Dictionary = rec["answers"]
	answers[cell] = entered
	if (String(entries[cell]) == "alone") != (entered >= 0):
		var disagree: PackedInt32Array = rec["disagree"]
		disagree.append(cell)
		rec["disagree"] = disagree


static func alone(rec: Dictionary) -> int:
	## The cells the first path takes, by the record.
	return _count(rec["entries"], ["alone"])


static func opened(rec: Dictionary) -> int:
	## The cells the second path takes, by the record.
	return _count(rec["entries"], ["open"])


static func dropped(rec: Dictionary) -> int:
	## The cells of the list dropped in the walk, by the record: every one
	## that is no wall and holds no portion with a solvent word.
	var drops: Dictionary = rec["drops"]
	return drops.size() - _count(drops, ["wall", "dissolved"])


static func _count(kinds: Dictionary, among: Array) -> int:
	var n := 0
	for cell: int in kinds:
		if among.has(String(kinds[cell])):
			n += 1
	return n


static func observe(t: CellTick) -> CellTick:
	## The tick, before its first run, made the reference member of a
	## pair: PassSpeedHelpers.set_references and its bridge an
	## ObservedBridgeBuild on the tick's world and props.
	P.set_references(t)
	t.bridge = ObservedBridgeBuild.new(t.world, t.props)
	return t


static func room(k: int) -> CellTick:
	## Room k of ROOMS by the rest suite's maker, its FAST run (the tick as
	## it is): _five_keys (a fifth substance: an overflow entry), _nil_room
	## (a slot of no amount), _sky_drop (a sky cell), _full_cell without and
	## with escaped steam (no free slot), _hand_room near the pool's bound
	## (water ONE in one cell of a ring world full of air), and that room
	## again with a second readback laid, the first's equal and another
	## object (a second _hand_room's), so that its stub hands a built
	## readback at every tick, as a solver that ran hands one: every build
	## is made, and from tick 7 on each hands again the spawn entries the
	## full pool refused.
	match k:
		0:
			return TestLiquidBridgeRest._five_keys(TestLiquidBridgeRest.FAST)
		1:
			return TestLiquidBridgeRest._nil_room(TestLiquidBridgeRest.FAST)
		2:
			return TestLiquidBridgeRest._sky_drop(TestLiquidBridgeRest.FAST)
		3:
			return TestLiquidBridgeRest._full_cell(TestLiquidBridgeRest.FAST, false)
		4:
			return TestLiquidBridgeRest._full_cell(TestLiquidBridgeRest.FAST, true)
		5:
			return TestLiquidBridgeRest._hand_room(TestLiquidBridgeRest.FAST, true)
	var t := TestLiquidBridgeRest._hand_room(TestLiquidBridgeRest.FAST, true)
	var other := TestLiquidBridgeRest._hand_room(TestLiquidBridgeRest.FAST, true)
	(t.solver as StubLiquidSolver).laid.append((other.solver as StubLiquidSolver).laid[0])
	return t


static func record(t: CellTick) -> Dictionary:
	## The observer's record of the tick's last build.
	return (t.bridge as ObservedBridgeBuild).rec


static func note(t: CellTick, scene: String, seen: Dictionary) -> void:
	## The witnesses of the observer's last build into `seen`, each led by
	## its scene's name.
	var notes: Dictionary = record(t)["notes"]
	for name: String in notes:
		seen["%s: %s" % [scene, name]] = true


static func bridges_differ(a: LiquidBridge, b: LiquidBridge) -> PackedStringArray:
	## The names of what two bridges hold differently among what a build
	## leaves and no tick's comparison reads: the list, the marking's
	## scratch, the cells listed, the two measures, the counts of the
	## builds and the words the build's head writes for the apply and for
	## the next build (_taken, _built, _gapped, _built_ticks,
	## _chunks_known). Not the fill's running sum and its cell (_fill,
	## _fill_cell): they carry nothing from one build to the next, so what
	## they hold behind a build is no part of the bridge's state. The head
	## of every build made sets _fill_cell to -1 (LiquidBridge.build, and
	## ReferenceBridgeWalks' build alike), so the first cell that build
	## sums (in _note_fill, or in the second path's copy of it) sets _fill
	## to 0 before adding to it; nothing else reads either, and a build not
	## made (rested) sums nothing. The two objects the head keeps
	## (_built_sleep, _built_on) are compared by pair_differs, each with
	## its own tick's.
	var names := PackedStringArray()
	for member: String in ["_liquid_cells", "_liquid_known", "_energy_before", "_dropped_sub", "_dropped_amt", "_dropped_n", "_listed",
			"_build_number", "_over_count", "_over_cell", "_over_substance", "_over_kind", "_over_amount", "_fill_count",
			"_fill_largest", "_fill_largest_cell", "_slots_handed", "_said", "denied", "rested", "builds_run", "builds_skipped",
			"_taken", "_built", "_gapped", "_built_ticks", "_chunks_known"]:
		if a.get(member) != b.get(member):
			names.append(member)
	return names


static func pair_differs(a: CellTick, b: CellTick, step: String) -> PackedStringArray:
	## What the product tick `a` and the observed reference tick `b` hold
	## differently behind a step: TestLiquidBridgeRest._differ's names, "the
	## solver's calls" when two stubs' lists of calls differ, bridges_differ's
	## names, whether each bridge's _built_sleep is its tick's sleeper and
	## its _built_on its readback, the product's three counts against the observer's record of
	## that build, the reference's against 0 with its bridge a
	## ReferenceBridgeWalks, and the cells where the observer's word for the
	## first path parts from _enter_alone's answer; one line led by the
	## step, none when nothing differs.
	var lines := PackedStringArray()
	var names := TestLiquidBridgeRest._differ(a, b)
	var sa := a.solver as StubLiquidSolver
	var sb := b.solver as StubLiquidSolver
	if sa != null and sb != null and sa.calls != sb.calls:
		names.append("the solver's calls")
	names.append_array(bridges_differ(a.bridge, b.bridge))
	if (a.bridge.get("_built_sleep") == a.sleep) != (b.bridge.get("_built_sleep") == b.sleep):
		names.append("_built_sleep (the tick's own sleeper: %s against %s)" % [str(a.bridge.get("_built_sleep") == a.sleep),
			str(b.bridge.get("_built_sleep") == b.sleep)])
	if (a.bridge.get("_built_on") == a.bridge.readback) != (b.bridge.get("_built_on") == b.bridge.readback):
		names.append("_built_on (the readback just built on: %s against %s)" % [str(a.bridge.get("_built_on") == a.bridge.readback),
			str(b.bridge.get("_built_on") == b.bridge.readback)])
	var rec := record(b)
	var counts: Array[int] = [a.bridge.entered_alone, a.bridge.entered_open, a.bridge.dropped_in_place]
	var read: Array[int] = [alone(rec), opened(rec), dropped(rec)]
	if counts != read:
		names.append("the counts [entered_alone, entered_open, dropped_in_place] %s against the observer's %s" % [str(counts), str(read)])
	if b.bridge.entered_alone != 0 or b.bridge.entered_open != 0 or b.bridge.dropped_in_place != 0 or not b.bridge is ReferenceBridgeWalks:
		names.append("the reference's counts [%d, %d, %d] against 0, or its bridge" % [b.bridge.entered_alone, b.bridge.entered_open,
			b.bridge.dropped_in_place])
	if not (rec["disagree"] as PackedInt32Array).is_empty():
		names.append("the observer's first path against _enter_alone at %s" % str(rec["disagree"]))
	if not names.is_empty():
		lines.append("%s: %s" % [step, ", ".join(names)])
	return lines


static func slot(r: BridgeReadback, cell: int, sub: int, kind: int, amount: int, energy: int) -> void:
	## One more merge slot of the cell on a readback laid by hand, the
	## cell's next free one: one particle of `amount` of the substance at
	## `energy`.
	var at := cell * MERGE_SLOTS
	while r.slot_substance[at] != 0:
		at += 1
	r.slot_substance[at] = sub
	r.slot_kind[at] = kind
	r.slot_count[at] = 1
	r.slot_amount[at] = amount
	r.slot_energy[at] = energy
	r.live += 1


static func merge(turn: int) -> Array:
	## The bench's merge of readback A (turn 0) or B (turn 1): rows [cell,
	## its slots in slot order, each [substance, kind, amount, energy]].
	var b := turn == 1
	var water := H.WATER
	var mercury := H.MERCURY
	var eighth: Array = [[water, K_LIQUID, ONE / 8, 15_000]]
	var twice: Array = [[H.SAND, K_SEDIMENT, MAX + 1, 800_000], [mercury, K_LIQUID, 1, 17], [H.SAND, K_SEDIMENT, 40, 19]]
	var four: Array = [[H.SAND, K_SEDIMENT, ONE / 16, 5_000], [H.ASH, K_SEDIMENT, ONE / 16, 3_000], [water, K_LIQUID, ONE / 16, 8_000],
		[H.GRAVEL, K_SEDIMENT, ONE / 16, 6_000]]
	var rows: Array = [
		[C_FIRST, [[water, K_LIQUID, ONE / 4, 30_000]]],
		[C_ALONE, [[water, K_LIQUID, ONE / 2, 60_000], [mercury, K_LIQUID, ONE / 4, 30_000]]],
		[C_TWICE, [[water, K_LIQUID, ONE / 8, 11_000], [mercury, K_LIQUID, ONE / 16, 7_000], [mercury, K_LIQUID, ONE / 32, 5_000],
			[water, K_LIQUID, ONE / 64, 3_000]]],
		[C_AFTER_FOUR, eighth],
		[C_BOUND, [[water, K_LIQUID, MAX - ONE, 900_000], [mercury, K_LIQUID, ONE, 50_000]]],
		[C_ABOVE, [[water, K_LIQUID, MAX - ONE, 900_000], [mercury, K_LIQUID, ONE + 1, 50_000]]],
		[C_AT, [[water, K_LIQUID, MAX, 900_000]]],
		[C_STEP, [[water, K_LIQUID, MAX, 900_000], [H.GRAVEL, K_SEDIMENT, 1, 13], [mercury, K_LIQUID, 1, 17]]],
		[C_MORE, [[water, K_LIQUID, 1, 13], [H.GRAVEL, K_SEDIMENT, MAX + 5, 800_000]]],
		[C_EQUAL, [[water, K_LIQUID, MAX + 5, 900_000], [mercury, K_LIQUID, 1, 17]]],
		[C_LESS, [[water, K_LIQUID, MAX + 3, 900_000]]],
		[C_JOIN, twice if b else [[H.SAND, K_SEDIMENT, ONE / 16, 9_000]]],
		[C_GAS, [[water, K_LIQUID, ONE / 4, 30_000]]],
		[C_SLOTS, [[water, K_LIQUID, ONE / 8, 15_000], [H.GRAVEL, K_SEDIMENT, ONE / 16, 6_000], [mercury, K_LIQUID, ONE / 16, 4_000]]],
		[C_FULL, [[H.SAND, K_SEDIMENT, ONE / 16, 5_000], [H.ASH, K_SEDIMENT, ONE / 16, 3_000], [water, K_LIQUID, ONE / 8, 15_000],
			[mercury, K_LIQUID, ONE / 16, 4_000]]],
		[C_NIL_LATER, [[water, K_LIQUID, ONE / 8, 15_000], [mercury, K_LIQUID, 0, 5]]],
		[C_SKY, eighth],
		[C_WALL, eighth],
		[C_ESC, [[water, K_LIQUID, ONE / 4, 30_000]]],
		[C_BETWEEN, eighth],
		[C_ESC_LAST, eighth],
		[C_OVER, [[H.SAND, K_SEDIMENT, ONE / 16, 5_000], [H.ASH, K_SEDIMENT, ONE / 16, 3_000], [water, K_LIQUID, ONE / 16, 8_000],
			[H.GRAVEL, K_SEDIMENT, ONE / 16, 6_000]]],
		[C_AFTER_OVER, eighth],
		[C_CARRIED, eighth],
		[C_GONE, [] if b else eighth],
		[C_LIGHT, [[H.STEAM, K_GAS, 2, 5_000]]],
		[C_LIGHT_FIRST, [[H.STEAM, K_GAS, 2, 5_000], [mercury, K_LIQUID, ONE / 16, 9_000]]],
		[C_HEAVY_FIRST, [[water, K_LIQUID, ONE / 8, 20_000], [H.STEAM, K_GAS, 2, 5_000]]],
		[C_ZERO_MASS, [[H.STEAM, K_GAS, 2, 5_000]]],
		[D_DISS, eighth],
		[D_DISS_FIRST, eighth],
		[D_POWDER, [[H.SAND, K_SEDIMENT, ONE / 16, 5_000]]],
		[D_ZERO_BEHIND, eighth],
		[D_ZERO_SIX, eighth],
		[D_MOVES, [[water, K_LIQUID, ONE / 8, 15_000], [H.GRAVEL, K_SEDIMENT, ONE / 16, 6_000], [mercury, K_LIQUID, ONE / 16, 4_000]]],
		[D_ZERO_KEPT, [[water, K_LIQUID, ONE / 8, 15_000], [H.GRAVEL, K_SEDIMENT, ONE / 16, 6_000], [mercury, K_LIQUID, ONE / 16, 4_000]]],
		[C_ZERO_SLOT, [] if b else eighth],
		[C_DANGLING, [] if b else eighth],
		[D_STRAY_NAMED, eighth],
		[C_AFTER_A, eighth],
		[C_AFTER_B, eighth],
		[C_FIVE, eighth],
		[C_OPEN_FOUR, [[H.SAND, K_SEDIMENT, ONE / 16, 5_000], [H.ASH, K_SEDIMENT, ONE / 16, 5_000], [water, K_LIQUID, ONE / 16, 8_000],
			[mercury, K_LIQUID, ONE / 16, 4_000]]],
		[C_PEAK, [[water, K_LIQUID, MAX + 30 if b else MAX + 2, 900_000]]],
		[C_STALE, [[water, K_LIQUID, ONE / 8, 15_000], [mercury, K_LIQUID, ONE / 16, 4_000]]],
		[C_STALE_OPEN, eighth],
		[C_JOIN_FIRST, twice if b else [[H.SAND, K_SEDIMENT, ONE / 16, 9_000]]],
		[C_JOIN_DISS, [[H.GRAVEL, K_SEDIMENT, 100, 31], [mercury, K_LIQUID, 1, 17], [H.GRAVEL, K_SEDIMENT, 8, 19]] if b
			else [[H.GRAVEL, K_SEDIMENT, ONE / 16, 6_000]]],
		[C_HEX, [[H.SAND, K_SEDIMENT, ONE / 16, 5_000], [H.ASH, K_SEDIMENT, ONE / 16, 3_000], [water, K_LIQUID, ONE / 16, 8_000],
			[H.STEAM, K_GAS, 2, 5_000]] if b else []],
		[C_QUAD, [[H.SAND, K_SEDIMENT, ONE / 16, 5_000], [H.ASH, K_SEDIMENT, ONE / 16, 3_000], [water, K_LIQUID, ONE / 16, 8_000],
			[H.GRAVEL, K_SEDIMENT, ONE / 16, 6_000]]],
		[C_QUAD_NEXT, [[water, K_LIQUID, MAX - ONE, 900_000], [mercury, K_LIQUID, ONE, 50_000]]],
		[C_JOIN_LAST, [[mercury, K_LIQUID, 1, 17], [H.SAND, K_SEDIMENT, 100, 31], [H.SAND, K_SEDIMENT, 8, 19]] if b
			else [[H.SAND, K_SEDIMENT, ONE / 16, 9_000]]],
		[Q_SAME, [[water, K_LIQUID, ONE / 2, 100_000]]],
		[Q_ENERGY, [[water, K_LIQUID, ONE / 2, 100_016 if b else 100_000]]],
		[Q_COUNT, [[water, K_LIQUID, ONE / 4, 100_000]] if b
			else [[water, K_LIQUID, ONE / 4, 60_000], [mercury, K_LIQUID, ONE / 8, 40_000]]],
		[Q_SUBSTANCE, [[mercury if b else water, K_LIQUID, ONE / 4, 70_000]]],
		[Q_AMOUNT, [[water, K_LIQUID, ONE / 4 + (1 if b else 0), 70_000]]],
		[Q_ORDER, [[mercury, K_LIQUID, ONE / 8, 40_000], [water, K_LIQUID, ONE / 4, 60_000]] if b
			else [[water, K_LIQUID, ONE / 4, 60_000], [mercury, K_LIQUID, ONE / 8, 40_000]]],
		[Q_SLOT, [[water, K_LIQUID, ONE / 8, 60_000], [mercury, K_LIQUID, ONE / 8 + (1 if b else 0), 40_000]]],
		[Q_SLOT_SUB, [[water, K_LIQUID, ONE / 4, 60_000], [H.GRAVEL, K_SEDIMENT, ONE / 8, 40_000] if b
			else [mercury, K_LIQUID, ONE / 8, 40_000]]],
		[Q_OPEN_SAME, [[water, K_LIQUID, ONE / 2, 100_000]]],
		[Q_CLOSED, [[water, K_LIQUID, ONE, 200_000]]],
		[Q_OPEN_AMOUNT, [[water, K_LIQUID, ONE / 2 + (1 if b else 0), 100_000]]],
		[Q_SKY, [[water, K_LIQUID, ONE / 8, 10_000]]],
		[Q_NIL, [[water, K_LIQUID, 0, 7]]],
		[Q_GONE, [] if b else [[water, K_LIQUID, ONE / 8, 0]]],
		[C_LAST, [] if b else [[water, K_LIQUID, MAX, 900_000]]],
		[C_OWN_LATER, [[H.SAND, K_SEDIMENT, ONE / 16, 5_000], [H.GRAVEL, K_SEDIMENT, ONE / 16, 6_000]]],
		[D_GONE_BEFORE, [] if b else [[water, K_LIQUID, ONE / 4, 30_000]]],
		[Q_FULL, [[water, K_LIQUID, ONE / 2 if b else ONE / 4, 60_000], [mercury, K_LIQUID, ONE / 16, 4_000]]],
		[Q_OVER_FULL, four if b else []],
		[Q_SKY_FIVE, four if b else []],
	]
	return rows


static func bench_readback(w: CellWorld, turn: int) -> BridgeReadback:
	## Readback A (turn 0) or B (turn 1) of the bench: merge(turn) laid,
	## and in A the six escaped entries (cell ascending, then substance
	## ascending) and the spigot's sums of a light liquid (LIGHT 5 at
	## energy 0), in B the six overflow entries (cell ascending) and the
	## spigot's energy with no amount.
	var r := TestLiquidBridgeRest._blank(w)
	for row: Array in merge(turn):
		for s: Array in row[1]:
			slot(r, int(row[0]), int(s[0]), int(s[1]), int(s[2]), int(s[3]))
	r.spigot_substance = H.WATER
	if turn == 0:
		r.spigot_substance = LIGHT
		r.spigot_amount = 5
		r.escaped_cell = PackedInt32Array([C_ESC_FIRST, C_ESC, C_ESC_ONLY, C_ESC_ONLY, C_ESC_LAST, Q_ESCAPED])
		r.escaped_substance = PackedInt32Array([H.STEAM, H.STEAM, H.AIR, H.STEAM, H.STEAM, H.STEAM])
		r.escaped_amount = PackedInt64Array([20, 1000, 500, 300, 700, 40])
		r.escaped_energy = PackedInt64Array([1, 50, 30, 20, 40, 0])
	else:
		r.overflow = [
			{"cell": C_OVER, "substance": H.MERCURY, "kind": K_LIQUID, "amount": ONE / 16, "energy": 4_000},
			{"cell": C_OVER_ONLY, "substance": H.MERCURY, "kind": K_LIQUID, "amount": ONE / 16, "energy": 4_000},
			{"cell": C_HEX, "substance": H.GRAVEL, "kind": K_SEDIMENT, "amount": ONE / 16, "energy": 6_000},
			{"cell": C_HEX, "substance": H.MERCURY, "kind": K_LIQUID, "amount": ONE / 16, "energy": 4_000},
			{"cell": Q_OVER_FULL, "substance": H.MERCURY, "kind": K_LIQUID, "amount": ONE / 16, "energy": 4_000},
			{"cell": Q_SKY_FIVE, "substance": H.MERCURY, "kind": K_LIQUID, "amount": ONE / 16, "energy": 4_000},
		]
		r.live += r.overflow.size()
		r.spigot_energy = 7
	return r


static func bench(ref: bool) -> CellTick:
	## The bench (the header): CellWorld 64 by 32 with nothing in it but
	## what the header lays at the start, the sky cells and the wall
	## (TestLiquidBridgeRest._wall_up), a bare vessel, the stub with
	## readbacks A and B laid, the sleeper begun twice; observed when `ref`.
	var p := L.props()
	var chalk := p.add_ppm("Chalk", SubstanceDef.Phase.POWDER, 1_500_000, 200_000, 300_000, 10_000_000, Color(0.9, 0.9, 0.85), 1_000_000)
	assert(chalk == CHALK, "BridgeBuildWalks.bench: the fixture's table has another size than the helper reads")
	var light := p.add_ppm("Spirit", SubstanceDef.Phase.LIQUID, 600, 500_000, 20_000, 1_000_000, Color(0.8, 0.9, 0.9), 1_000_000, 100_000)
	assert(light == LIGHT, "BridgeBuildWalks.bench: the fixture's table has another size than the helper reads")
	var w := CellWorld.new(BENCH_W, BENCH_H)
	assert(w.ambient_energy_of(5, LIGHT, p) == 0, "BridgeBuildWalks.bench: five quanta of the light liquid have an ambient energy")
	var lay := func(cell: int, slots: Array, energy: int) -> void:
		for s: Array in slots:
			w.add_portion(cell, int(s[0]), int(s[1]), int(s[2]), int(s[3]) if s.size() > 3 else -1)
		w.energy[cell] = energy
	var six: Array = [[H.AIR, ONE / 8, GAS], [H.STEAM, 1000, GAS], [H.SAND, 1000, POWDER], [H.ASH, 1000, POWDER],
		[H.GRAVEL, 1000, POWDER], [CHALK, 1000, POWDER]]
	lay.call(C_FIRST, [[H.AIR, 2, GAS], [H.WATER, ONE / 8, LIQUID]], 0)
	for y in FILLED_ROWS:
		for x in range(0, BENCH_W, 2):
			var cell := y * BENCH_W + x
			if cell == C_SIX_A or cell == C_SIX_B:
				lay.call(cell, six, 600)
			elif cell != C_QUAD:
				lay.call(cell, [[H.GRAVEL, 5, POWDER]], 3)
	for cell: int in [C_AT, C_STEP, C_ESC_LAST, C_STALE_OPEN]:
		lay.call(cell, [[H.SAND, 1000, POWDER]], 100)
	for cell: int in [C_MORE, C_EQUAL, C_LESS, C_JOIN, C_JOIN_LAST]:
		lay.call(cell, [[H.ASH, 1000, POWDER]], 100)
	lay.call(C_GAS, [[H.AIR, ONE / 4, GAS]], 100)
	for cell: int in [C_SLOTS, C_FULL]:
		lay.call(cell, [[H.AIR, ONE / 8, GAS], [H.SAND, 1000, POWDER], [H.ASH, 1000, POWDER]], 300)
	lay.call(C_ZERO_MASS, [[H.AIR, 2, GAS]], 100)
	lay.call(D_DISS, [[H.AIR, ONE / 4, GAS]], 100)
	lay.call(D_MOVES, [[H.AIR, ONE / 8, GAS]], 100)
	lay.call(D_ZERO_KEPT, [[H.SAND, 1000, POWDER], [H.ASH, 1000, POWDER], [H.GRAVEL, 1000, POWDER]], 300)
	lay.call(D_STRAY, [[H.WATER, ONE / 8, LIQUID], [H.AIR, ONE / 8, GAS]], 200)
	lay.call(D_STRAY_NAMED, [[H.WATER, ONE / 8, LIQUID]], 100)
	lay.call(D_POWDER, [[H.ASH, 1000, POWDER]], 100)
	lay.call(C_AFTER_B, [[H.AIR, ONE / 8, GAS]], 100)
	lay.call(C_FIVE, six.slice(0, 5), 500)
	lay.call(C_OPEN_FOUR, [[H.AIR, ONE / 8, GAS]], 100)
	lay.call(C_PEAK, [[H.ASH, 1000, POWDER]], 100)
	lay.call(C_OWN_LATER, [[H.GRAVEL, 1000, POWDER]], 100)
	lay.call(Q_FULL, six.slice(0, 5), 500)
	lay.call(Q_OVER_FULL, six.slice(0, 2), 200)
	lay.call(D_ZERO_SIX, six.slice(0, 5), 500)
	lay.call(C_JOIN_DISS, [[H.SAND, 1000, POWDER, 1], [H.AIR, ONE / 8, GAS]], 200)
	w.solvent[C_STALE * CellWorld.SLOTS + 1] = 2
	w.solvent[C_STALE_OPEN * CellWorld.SLOTS + 1] = 3
	for cell: int in [Q_OPEN_SAME, Q_OPEN_AMOUNT]:
		lay.call(cell, [[H.AIR, 2, GAS]], 0)
	lay.call(C_LAST, [[H.SAND, 1000, POWDER], [H.WATER, ONE / 8, LIQUID]], 200)
	var walls: Array[int] = [C_WALL]
	TestLiquidBridgeRest._wall_up(w, p, walls)
	w.mask[C_SKY] = CellWorld.MASK_SKY
	w.mask[Q_SKY] = CellWorld.MASK_SKY
	w.mask[Q_SKY_FIVE] = CellWorld.MASK_SKY
	lay.call(Q_SKY, [[H.SAND, 1000, POWDER]], 500)
	var t := CellTick.new(w, p, Vessel.new())
	var stub := StubLiquidSolver.new()
	stub.laid.append(bench_readback(w, 0))
	stub.laid.append(bench_readback(w, 1))
	t.solver = stub
	t.sleep.begin_tick()
	t.sleep.begin_tick()
	if ref:
		observe(t)
	return t


static func lone(ref: bool) -> CellTick:
	## The lone cell: a world of 8 by 8 open cells, empty but for sand
	## 1000 as powder in LONE_CELL, the world's first cell; a bare vessel,
	## and a stub that hands two readbacks in turn, each naming that cell
	## alone: water LONE_AMOUNT (half the portion's bound and one quantum)
	## at 500_000. Every build enters the one cell by the second path (it
	## holds the sand), and that cell, cell 0, is the one fill the build
	## sums and the one the build before summed: twice LONE_AMOUNT is two
	## quanta above the bound, so a sum that a build does not start again
	## says so in the build's message. Observed when `ref`.
	var p := L.props()
	var w := CellWorld.new(8, 8)
	w.add_portion(LONE_CELL, H.SAND, 1000, POWDER)
	var t := CellTick.new(w, p, Vessel.new())
	var stub := StubLiquidSolver.new()
	for turn in range(2):
		var r := TestLiquidBridgeRest._blank(w)
		slot(r, LONE_CELL, H.WATER, K_LIQUID, LONE_AMOUNT, 500_000)
		stub.laid.append(r)
	t.solver = stub
	t.sleep.begin_tick()
	t.sleep.begin_tick()
	if ref:
		observe(t)
	return t


static func trio(ref: bool) -> CellTick:
	## The trio: a world of 24 by 8 open cells (three chunks in a row) with
	## nothing in it, a bare vessel and a stub that hands two readbacks in
	## turn. T_FIRST, the world's first cell: water ONE / 4 at 70_000 in
	## both. T_SUB (11, 3): water ONE / 4 at 70_000 in the first, mercury
	## ONE / 4 at 70_000 in the second. T_AMT (19, 3): water ONE / 4 at
	## 70_000 in the first, ONE / 4 + 1 in the second. Every build enters
	## the three by the first path. At an odd step T_SUB's portion is
	## another substance than the one dropped, which is the substance of
	## the world's first slot, and T_AMT's another amount than the one
	## dropped, which is the amount of the world's first slot: a read of
	## the first path's positional walk that loses its cell term compares
	## with that slot and finds no difference. Observed when `ref`.
	var p := L.props()
	var w := CellWorld.new(24, 8)
	var t := CellTick.new(w, p, Vessel.new())
	var stub := StubLiquidSolver.new()
	for turn in range(2):
		var r := TestLiquidBridgeRest._blank(w)
		slot(r, T_FIRST, H.WATER, K_LIQUID, ONE / 4, 70_000)
		slot(r, T_SUB, H.MERCURY if turn == 1 else H.WATER, K_LIQUID, ONE / 4, 70_000)
		slot(r, T_AMT, H.WATER, K_LIQUID, ONE / 4 + turn, 70_000)
		stub.laid.append(r)
	t.solver = stub
	t.sleep.begin_tick()
	t.sleep.begin_tick()
	if ref:
		observe(t)
	return t


static func apart(ref: bool) -> CellTick:
	## The scene apart: states no tick can reach that the bench cannot
	## hold, on a world of 16 by 8 open cells (two chunks) with a bare
	## vessel and a stub that hands two readbacks in turn. A_FIRST, the
	## world's first cell: nothing; water ONE / 4 in both readbacks (the
	## first path at every build), and at the start a solvent word of 1 in
	## its third slot, which nothing writes again (the drop of a cell of
	## liquid alone leaves the words, and the first path writes its one
	## portion's): [stale]. A_JOIN (9, 3): air ONE / 8 as gas and ash 1000
	## as powder; sand ONE / 16, mercury ONE / 16 and sand ONE / 8 in both
	## readbacks: [twice]; the second path joins its third slot to the
	## portion its first made, the cell's third, the slot whose word in
	## the world's first cell is not -1. A_OVER_FIRST (3, 0) and
	## A_OVER_LAST (14, 7): nothing, no slot, and in the first readback an
	## overflow entry of mercury ONE / 16 each, the list's two entries:
	## [over-only] at the first and at the last cell the overflow's index
	## holds; the second readback has no entry, so that each is empty and
	## out of the list when the first readback comes again. Observed when
	## `ref`.
	var p := L.props()
	var w := CellWorld.new(16, 8)
	w.add_with_energy(A_JOIN, H.AIR, ONE / 8, GAS, 100)
	w.add_with_energy(A_JOIN, H.ASH, 1000, POWDER, 100)
	w.solvent[A_FIRST * CellWorld.SLOTS + 2] = 1
	var t := CellTick.new(w, p, Vessel.new())
	var stub := StubLiquidSolver.new()
	for turn in range(2):
		var r := TestLiquidBridgeRest._blank(w)
		slot(r, A_FIRST, H.WATER, K_LIQUID, ONE / 4, 70_000)
		slot(r, A_JOIN, H.SAND, K_SEDIMENT, ONE / 16, 5_000)
		slot(r, A_JOIN, H.MERCURY, K_LIQUID, ONE / 16, 4_000)
		slot(r, A_JOIN, H.SAND, K_SEDIMENT, ONE / 8, 9_000)
		if turn == 0:
			r.overflow = [
				{"cell": A_OVER_FIRST, "substance": H.MERCURY, "kind": K_LIQUID, "amount": ONE / 16, "energy": 4_000},
				{"cell": A_OVER_LAST, "substance": H.MERCURY, "kind": K_LIQUID, "amount": ONE / 16, "energy": 4_000},
			]
			r.live += r.overflow.size()
		stub.laid.append(r)
	t.solver = stub
	t.sleep.begin_tick()
	t.sleep.begin_tick()
	if ref:
		observe(t)
	return t


static func note_apart(n: int, t: CellTick, seen: Dictionary) -> void:
	## The witnesses of the scene apart behind the build of step n:
	## "apart: a join at a slot whose word in the first cell is not -1"
	## where A_JOIN holds four portions (its two, the joined sand and the
	## mercury) and the first cell's third word is not -1; and at an even
	## step from the third on, where the cell held nothing before the
	## build, "apart: listed by an overflow entry alone, the first cell of
	## the index" and "... the last cell of the index" where A_OVER_FIRST
	## and A_OVER_LAST hold their portion.
	var w := t.world
	if w.count[A_JOIN] == 4 and w.solvent[A_FIRST * CellWorld.SLOTS + 2] != -1:
		seen["apart: a join at a slot whose word in the first cell is not -1"] = true
	if n >= 2 and n % 2 == 0 and w.count[A_OVER_FIRST] == 1:
		seen["apart: listed by an overflow entry alone, the first cell of the index"] = true
	if n >= 2 and n % 2 == 0 and w.count[A_OVER_LAST] == 1:
		seen["apart: listed by an overflow entry alone, the last cell of the index"] = true


static func gap(t: CellTick) -> void:
	## A tick the sleeper began with no build of the bridge, as CellTick
	## runs one while no solver is attached: the sleeper's begin_tick alone.
	t.sleep.begin_tick()


static func note_trio(noted: Dictionary, n: int, t: CellTick, seen: Dictionary) -> void:
	## The trio's witnesses behind the build of step n: at an odd step
	## "trio: marked, T_SUB" and "trio: marked, T_AMT" where the chunk of
	## each holds a mark (each is the one cell of its chunk); from step 1
	## on "trio: no mark, T_FIRST" where the first chunk holds none; and
	## "trio: a gap before the build" at step TRIO_GAP where the bridge
	## says its sixth clause denied the rest (LiquidBridge.denied & 32).
	var marks: PackedInt32Array = noted["marks"]
	if n % 2 == 1 and marks[1] == 1:
		seen["trio: marked, T_SUB"] = true
	if n % 2 == 1 and marks[2] == 1:
		seen["trio: marked, T_AMT"] = true
	if n >= 1 and marks[0] == 0:
		seen["trio: no mark, T_FIRST"] = true
	if n == TRIO_GAP and (t.bridge.denied & 32) != 0:
		seen["trio: a gap before the build"] = true


static func lone_fill(t: CellTick) -> bool:
	## Whether the observer's last build entered one cell alone, by the
	## second path, with a merge slot in use: the one fill that build sums.
	var entries: Dictionary = record(t)["entries"]
	return entries.size() == 1 and String(entries.get(LONE_CELL, "")) == "open" and t.bridge.readback.slot_substance[LONE_CELL * MERGE_SLOTS] != 0


static func reown(t: CellTick, cell: int, sub: int) -> void:
	## The cell's liquid-owned portion of the substance re-owned as powder,
	## as the handoff pass's rest re-owns sediment (CellWorld.move_owner),
	## the cell marked; nothing when the cell holds none.
	var s := t.world.find_portion(cell, sub, LIQUID)
	if s < 0:
		return
	t.world.move_owner(cell, s, POWDER)
	t.sleep.mark_cell(cell)


static func carry(t: CellTick, cell: int, sub: int, amount: int, energy: int) -> void:
	## One carried row laid by hand on the tick's bridge, as an escaped
	## portion a full cell refused stands for the next build.
	t.bridge.carried_over.append({"cell": cell, "substance": sub, "kind": K_GAS, "amount": amount, "energy": energy})


static func word(t: CellTick, cell: int, at: int, solvent: int) -> void:
	## A solvent word written by hand into slot `at` of the cell, a slot
	## behind its portions, the cell marked (a state outside the design:
	## the header).
	t.world.solvent[cell * CellWorld.SLOTS + at] = solvent
	t.sleep.mark_cell(cell)


static func bench_hand(t: CellTick, n: int) -> void:
	## The hand before the build of step n (the header says, cell by cell,
	## what it lays and at which steps).
	if n >= 1:
		W.put(t, D_DISS, [[H.WATER, ONE / 8, LIQUID, -1], [H.AIR, ONE / 4, GAS, -1], [H.SAND, 1000, POWDER, 1]], 40_000)
		W.put(t, D_DISS_FIRST, [[H.SAND, 1000, POWDER, 1], [H.WATER, ONE / 8, LIQUID, -1]], 40_000)
		reown(t, D_POWDER, H.SAND)
		reown(t, D_MOVES, H.GRAVEL)
		W.put(t, D_ZERO_KEPT, [[H.AIR, 0, GAS, -1], [H.SAND, 1000, POWDER, -1], [H.ASH, 1000, POWDER, -1], [H.GRAVEL, 1000, POWDER, -1]], 500)
		W.put(t, D_ZERO_BEHIND, [[H.SAND, 1000, POWDER, -1], [H.AIR, 0, GAS, -1]], 300)
		W.put(t, D_ZERO_SIX, [[H.AIR, ONE / 8, GAS, -1], [H.STEAM, 1000, GAS, -1], [H.SAND, 1000, POWDER, -1], [H.ASH, 1000, POWDER, -1],
			[H.GRAVEL, 1000, POWDER, -1], [CHALK, 0, POWDER, -1]], 500)
	if n == 1:
		word(t, C_ALONE, 4, 2)
		word(t, C_GAS, 3, 1)
		word(t, D_POWDER, 3, 1)
	if n == 1:
		t.world.add_with_energy(D_GONE_BEFORE, H.SAND, 1000, POWDER, 100)
		t.sleep.mark_cell(D_GONE_BEFORE)
	if n % 2 == 0:
		W.put(t, C_ZERO_SLOT, [[H.AIR, 0, GAS, -1], [H.SAND, 1000, POWDER, -1]], 300)
		W.put(t, C_DANGLING, [[H.AIR, ONE / 8, GAS, -1], [H.SAND, 1000, POWDER, 4]], 300)
	if n == 2 or n == 3:
		carry(t, C_CARRIED_ONLY, H.STEAM, 100, 10)
		carry(t, C_CARRIED, H.STEAM, 200, 20)
		carry(t, C_BESIDE, H.STEAM, 50, 5)
		carry(t, Q_CARRIED, H.STEAM, 30, 0)
	if n == 2:
		carry(t, C_CARRIED_ONLY, H.STEAM, 150, 15)
		carry(t, Q_CLOSED, H.STEAM, 2, 0)
		W.put(t, C_WORDS, [[H.AIR, ONE / 8, GAS, 7], [H.STEAM, 1000, GAS, 7], [H.SAND, 1000, POWDER, 7], [H.ASH, 1000, POWDER, 7],
			[H.GRAVEL, 1000, POWDER, 7], [CHALK, 1000, POWDER, 7]], 600)
		carry(t, C_WORDS, H.STEAM, 10, 1)
	if n == 3:
		carry(t, C_OVER_ONLY, H.STEAM, 60, 6)
	if n == 2 or n == 4:
		W.put(t, C_ZERO_LAST, [[H.AIR, ONE / 8, GAS, -1], [H.SAND, 0, POWDER, -1]], 300)
		carry(t, C_ZERO_LAST, H.AIR, 100, 10)
		W.put(t, C_ALL_ZERO, [[H.AIR, 0, GAS, -1]], 0)
		carry(t, C_ALL_ZERO, H.AIR, 0, 0)
	if n == RAISE_STEP:
		W.raise_heat_capacity(t)


static func bench_step(t: CellTick, n: int) -> Dictionary:
	## One boundary of the bench by hand: the hand (bench_hand), then the
	## boundary (boundary()), whose answer it returns.
	bench_hand(t, n)
	return boundary(t)


static func boundary(t: CellTick) -> Dictionary:
	## One boundary by hand: the readback taken, the world's begin, the
	## ledger's clear and the build (LiquidTestHelpers.build), then the
	## sleeper's begin_tick and the apply, handed the spigot off and the
	## tick's sleeper. No pass runs. Returns what the build said and
	## marked: {"messages", "marks" (the sleeper's changed flags behind
	## the build, before the begin_tick clears them)}.
	var messages := L.build(t)
	var noted := {"messages": messages, "marks": t.sleep.changed.duplicate()}
	t.sleep.begin_tick()
	t.bridge.apply(t.solver, t.tick_index, CellTick.spigot_off(), t.sleep)
	t.tick_index += 1
	return noted


static func chunk_of(cell: int) -> int:
	## The bench's chunk of a cell (CellWorld.CHUNK square, eight a row).
	return (cell / BENCH_W / CellWorld.CHUNK) * (BENCH_W / CellWorld.CHUNK) + (cell % BENCH_W) / CellWorld.CHUNK


static func note_marks(noted: Dictionary, n: int, seen: Dictionary) -> void:
	## The bench's witnesses of the marking behind the build of step n
	## (from step 2 on, where every cell of chunk rows 0 and 2 is entered
	## for the third time): "bench: no mark, <cell>" where the chunk of a
	## cell the header says stands as it was holds no mark, "bench: marked,
	## <cell>" where the chunk of a cell the header says changed holds one
	## (Q_CARRIED's at step 3 and Q_ESCAPED's at step 4, the steps where
	## the other cell of their chunk has no row and no entry; Q_CLOSED's
	## at step 3, where neither it nor Q_OPEN_SAME is entered otherwise
	## than it was dropped; Q_FULL's at each of those steps, the one cell
	## of its chunk, entered by the general functions).
	if n < 2:
		return
	var marks: PackedInt32Array = noted["marks"]
	var still := {"C_FIRST": C_FIRST, "Q_SAME": Q_SAME, "Q_ORDER": Q_ORDER, "Q_OPEN_SAME": Q_OPEN_SAME, "Q_SKY": Q_SKY}
	var moved := {"Q_ENERGY": Q_ENERGY, "Q_COUNT": Q_COUNT, "Q_SUBSTANCE": Q_SUBSTANCE, "Q_AMOUNT": Q_AMOUNT, "Q_SLOT": Q_SLOT,
		"Q_SLOT_SUB": Q_SLOT_SUB, "Q_OPEN_AMOUNT": Q_OPEN_AMOUNT, "Q_NIL": Q_NIL, "Q_GONE": Q_GONE}
	for name: String in still:
		if marks[chunk_of(int(still[name]))] == 0:
			seen["bench: no mark, %s" % name] = true
	for name: String in moved:
		if marks[chunk_of(int(moved[name]))] == 1:
			seen["bench: marked, %s" % name] = true
	if n == 3 and marks[chunk_of(Q_CLOSED)] == 1:
		seen["bench: marked, Q_CLOSED, by the displacement alone"] = true
	if n == 3 and marks[chunk_of(Q_CARRIED)] == 1:
		seen["bench: marked, Q_CARRIED, by its carried row alone"] = true
	if n == 4 and marks[chunk_of(Q_ESCAPED)] == 1:
		seen["bench: marked, Q_ESCAPED, by its escaped entry alone"] = true
	if marks[chunk_of(Q_FULL)] == 1:
		seen["bench: marked, Q_FULL, by the general functions' mark alone"] = true


static func noted_differ(a: Dictionary, b: Dictionary, step: String) -> PackedStringArray:
	## What two ticks' builds of one bench step said and marked
	## differently (bench_step's two answers), one line led by the step.
	var names := PackedStringArray()
	if a["messages"] != b["messages"]:
		names.append("the build's messages")
	if a["marks"] != b["marks"]:
		names.append("the marks behind the build %s against %s" % [str(a["marks"]), str(b["marks"])])
	var lines := PackedStringArray()
	if not names.is_empty():
		lines.append("%s: %s" % [step, ", ".join(names)])
	return lines
