class_name BridgeWalks
extends RefCounted
## A test helper, not a suite (no test_ prefix): the scenes, the readers of
## the witnesses and the comparisons of bridge_apply_walks_are_the_reference_walks
## and bridge_shares_in_place_count (tests/unit/test_bridge_walks.gd), the
## differential of form F5 (LiquidBridge._form_set_energy and the walk of
## LiquidBridge._form_mask over the chunks written) against
## ReferenceBridgeWalks. Each scene is made twice, the second with
## PassSpeedHelpers.set_references (its bridge a ReferenceBridgeWalks), and
## the two are stepped alike and compared behind every step by
## TestLiquidBridgeRest._differ (everything a tick leaves, the edits sent,
## the obstacle mask and the refused energies among the rest), by the stub
## solvers' lists of calls (an upload of the mask made or not made), and by
## the count LiquidBridge.shares_in_place against the number observed() reads
## off the state, the reference's reading 0.
##
## The scenes. The crowd: TestLiquidBridgeRest._crowd, the rest suite's
## room of laid readbacks (16 by 16, two chunks by two), unchanged, stepped
## by run_tick. The bench: a world of 28 by 12 cells (four chunks by two,
## its last chunk row four cells high) with no wall but one, full of air at
## ambient, under a stub that hands two readbacks of the same matter in
## turn (so that every build is made), stepped by boundaries made by hand
## (boundary(): the build, a hand, the sleeper's begin_tick, a hand, the
## apply; no pass runs), so that a state no tick reaches stands at the
## apply: a dissolved portion (no source dissolves one), a cell of the
## build's list emptied of its liquid, amount edits and a SET_ENERGY edit
## queued by hand, a write behind the sleeper's begin_tick in a chunk
## asleep, a write no mark covers, an apply handed a sleeper other than
## the build's. The cells the readbacks name stand in chunk 3 (columns 24
## to 27), which every boundary's hand marks, so that at every apply from
## the second on chunks 2, 3, 6 and 7 are active and chunks 0, 1, 4 and 5
## are asleep unless a step writes in or beside them. Every cell the bench
## lays is away from cell 0, row 0 and column 0.
##
## Two of the bench's states are outside the design, laid for forms of the
## walks that no state a tick reaches can tell from the text. The cells
## written with no mark (U_BELOW, U_LEFT, U_ABOVE, U_RIGHT: a write
## against the project's marking rule) hold the chunk walk's chunk test
## never true (every chunk walked), its rows from y0 - 1 and to y0 + CHUNK
## + 1 and its columns from x0 - 1 and to x0 + CHUNK + 1 (rows 7-234,
## 7-245, 7-247, 7-253 and 7-255 of the task's accounting). C_STRAY (liquid
## outside the build's list, which no writer makes between a build and its
## apply) holds the SET_ENERGY walk over every cell of the world in place
## of the list (row 7-39). Each of those forms is equivalent to the text on
## every state a tick can reach: an entry in a chunk with no flag already
## holds is_obstacle's figure (every write marks its chunk), and a cell
## off the build's list holds no liquid (only a build enters liquid), so a
## walk that takes more cells writes nothing new there. The comparison on
## those states is of results, so it holds the walks to the reference's on
## them as well. The chunk origins' factor CHUNK - 1 for x0 and for y0
## (rows 7-239 and 7-242, `x0 := (chunk % sleep.chunks_x) * (CellWorld.CHUNK
## - 1)` and the same of y0) is no such form: it is no superset of the
## text's walk but moves it, chunk column (row) k's walk starting k
## columns (rows) before the chunk's first and so leaving out the chunk's
## own last k columns (rows), which only a flagged neighbour's walk then
## takes; on the bench every chunk so left has one (chunks 2 and 3 are
## flagged at every apply, and the bench is two chunk rows high), so the
## corner scene (below) holds them on a state a tick reaches.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const P := preload("res://tests/unit/pass_speed_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const LIQUID := CellWorld.OWNER_LIQUID
const GAS := CellWorld.OWNER_GAS
const POWDER := CellWorld.OWNER_POWDER
const SOLID := PowderPass.POWDER_SOLID_Q

## The bench's size: 28 by 12, chunks_x 4 and chunks_y 2.
const BENCH_W := 28
const BENCH_H := 12
## The bench's cells the readbacks name, all in chunk 3, and what the hand
## lays in each behind every build (lay_cells): (24, 2) water, air and sand
## dissolved in the air; (25, 2) water with mercury dissolved in it and
## air; (26, 2) a bubble of steam (two quanta, liquid-owned) with water
## dissolved in it; (27, 2) the bubble alone; (24, 3) water and air of two
## quanta; (25, 3) the bubble and air of two quanta; (26, 3) water, mercury
## and air; (27, 3) air alone (a cell of the build's list that lost its
## liquid); (24, 4) water alone, its energy the merge's, an amount edit
## queued for it; (25, 4) water alone, its energy the merge's, a SET_ENERGY
## edit queued for it; (26, 4) sand, ash, water and gravel, liquid-owned
## alone, its energy the merge's, no edit queued; (27, 4) water alone, its
## energy the merge's, an amount edit queued at the first boundary alone.
## The readbacks lay water ONE / 2 in each, but in C_STILL four merge
## slots of ONE / 16 each (sand, ash and gravel as sediment, water as
## liquid; at their ambient energy and 0, 1, 2 and 3 sixteenths more), so
## that its four slot energies are each above 0 and no two alike.
const C_OTHER_DISSOLVED := 2 * BENCH_W + 24
const C_LIQUID_DISSOLVED := 2 * BENCH_W + 25
const C_IN_BUBBLE := 2 * BENCH_W + 26
const C_LIGHT := 2 * BENCH_W + 27
const C_EQUAL := 3 * BENCH_W + 24
const C_ZERO := 3 * BENCH_W + 25
const C_TWO := 3 * BENCH_W + 26
const C_DRY := 3 * BENCH_W + 27
const C_MARKED := 4 * BENCH_W + 24
const C_QUEUED := 4 * BENCH_W + 25
const C_STILL := 4 * BENCH_W + 26
const C_ONCE := 4 * BENCH_W + 27
const BENCH_WATER: Array[int] = [C_OTHER_DISSOLVED, C_LIQUID_DISSOLVED, C_IN_BUBBLE, C_LIGHT, C_EQUAL, C_ZERO, C_TWO,
	C_DRY, C_MARKED, C_QUEUED, C_STILL, C_ONCE]
## The cells of a refused energy, (24, 5), (25, 5) and (26, 5) in chunk 3,
## one for each of the three ways the walk adds to the refused energy:
## each readback lays water ONE / 8 and then mercury ONE / 16 in each (two
## merge slots at their ambient energy), and before every build the hand
## fills each with five portions of other owners (refuse_ready: air ONE / 4
## and steam 2 as gas, sand, ash and gravel 1000 each as powder, none
## dissolved), so that the build enters the water into the sixth slot and
## refuses the mercury (CellWorld.add_with_energy finds no slot), whose
## energy, above 0, stands in the bridge's refused energy of the cell.
## The merge closes none of the three, so its gas stays for step 3: each
## holds gas (the air and the steam) and its room is ONE less the 3000 of
## its powder (gas takes none), while the merge's room-taking sum is ONE /
## 8 + ONE / 16 = 3 * ONE / 16, far under it; the build's step 2 then
## moves none of its gas, and its five portions stand when step 3 enters
## the merge (were it closed, the displacement could move its gas out and
## free a slot for the mercury).
## Behind the begin_tick the hand lays each as its way wants (lay_cells):
## R_PLAIN water ONE / 8 and air ONE / 4 (the loop's share), R_GENERAL the
## same with sand 1000 dissolved in the air (a solvent word: the general
## function), R_ALONE water ONE / 8 alone (the energy); each at 40_000.
## R_GENERAL's dissolved sand is a state outside the design, as the
## header's dissolved portion is: no writer under src gives a solvent word
## but -1 (BridgeBuildWalks' header, a solvent word other than -1), so no
## tick brings the apply a cell with one; it is laid so that the apply's
## walk takes its general function for a cell of the list.
const R_PLAIN := 5 * BENCH_W + 24
const R_GENERAL := 5 * BENCH_W + 25
const R_ALONE := 5 * BENCH_W + 26
const REFUSED: Array[int] = [R_PLAIN, R_GENERAL, R_ALONE]
## C_STILL's four merge slots: substance, kind.
const STILL_SLOTS: Array = [[H.SAND, LiquidConstants.KIND_SEDIMENT], [H.ASH, LiquidConstants.KIND_SEDIMENT],
	[H.WATER, LiquidConstants.KIND_LIQUID], [H.GRAVEL, LiquidConstants.KIND_SEDIMENT]]
## The bench's one wall, (5, 9), in chunk 4, asleep at the first apply.
const B_WALL := 9 * BENCH_W + 5
## The bench's powder cells, each settled sand SOLID (settle) unless said.
## Laid before the begin_tick of step 1 (lay_powder): (20, 5) in chunk 2;
## (12, 5), settled sand SOLID - 1; (13, 5), sand ONE, not settled; (14, 5),
## settled sand SOLID - 1 and sand 1 dissolved in its air; (15, 5), settled
## sand SOLID / 2 and ash SOLID / 2 (two powder portions, their sum SOLID);
## (5, 7), in chunk 0, its row the chunk's last; (17, 6), six portions, the
## slots full (put: air ONE / 4 and steam 2 as gas, gravel SOLID - 3, ash
## 1, sand 1 dissolved in the air and sand 1, their undissolved powder
## SOLID - 1, its last slot sand); (18, 6), the cell after it, sand SOLID -
## 1 in its first slot and air ONE / 2, settled. Laid behind the begin_tick
## of step 2: (27, 11), the last column and the last row; (8, 1), chunk
## 1's first column; (3, 8), chunk 4's first row. Laid before the
## begin_tick of step 4: (21, 6), in chunk 2. Laid behind the begin_tick of
## step 5: (3, 4), in chunk 0. Laid between the two begin_ticks of the gap
## of step 6: (10, 9). Laid behind the begin_tick of step 7, whose apply is
## handed another sleeper: (11, 10).
const B_BOUND := 5 * BENCH_W + 20
const B_UNDER := 5 * BENCH_W + 12
const B_UNSETTLED := 5 * BENCH_W + 13
const B_DISSOLVED := 5 * BENCH_W + 14
const B_TWO := 5 * BENCH_W + 15
const B_FIRST := 7 * BENCH_W + 5
const B_FULL := 6 * BENCH_W + 17
const B_AFTER := 6 * BENCH_W + 18
const B_CORNER := 11 * BENCH_W + 27
const B_LATE := 1 * BENCH_W + 8
const B_LOW := 8 * BENCH_W + 3
const B_ACTIVE := 6 * BENCH_W + 21
const B_ZERO := 4 * BENCH_W + 3
const B_GAP := 9 * BENCH_W + 10
const B_OTHER := 10 * BENCH_W + 11
## The cells written with no mark (settle_unmarked), settled sand SOLID:
## behind the begin_tick of step 2, (10, 8) in chunk 5, (7, 3) and (3, 7) in
## chunk 0; behind the begin_tick of step 5, (8, 4) in chunk 1. Each stands
## beside a chunk the step's walk takes (chunk 1 at step 2 for the first
## two, chunk 4 for the third, chunk 0 at step 5), in a chunk it does not.
const U_BELOW := 8 * BENCH_W + 10
const U_LEFT := 3 * BENCH_W + 7
const U_ABOVE := 7 * BENCH_W + 3
const U_RIGHT := 4 * BENCH_W + 8
## A cell no readback names, (23, 5) in chunk 2, laid water ONE / 2 and air
## ONE / 2 as liquid-owned and gas-owned portions behind the begin_tick of
## step 8 (stray) and cleared to air ONE before the build of step 9:
## liquid the build did not enter, which a test alone lays (the class
## header of LiquidBridge: a world that holds liquid the bridge did not
## enter is a loaded one or a test's), outside the build's list.
const C_STRAY := 5 * BENCH_W + 23

static func crowd(ref: bool) -> CellTick:
	## The rest suite's crowd (TestLiquidBridgeRest._crowd, its FAST run:
	## the tick as it is), with set_references when `ref`.
	var t: CellTick = TestLiquidBridgeRest._crowd(TestLiquidBridgeRest.FAST)
	if ref:
		P.set_references(t)
	return t


static func bench(ref: bool) -> CellTick:
	## The bench (the header): CellWorld 28 by 12 full of air at ambient,
	## the wall B_WALL (TestLiquidBridgeRest._wall_up), a bare vessel, a
	## stub that hands two readbacks in turn, each laying water ONE / 2 in
	## each cell of BENCH_WATER but C_STILL and C_STILL's four slots
	## (STILL_SLOTS, ONE / 16 each, k sixteenths above ambient in slot k),
	## and water ONE / 8 and mercury ONE / 16 in each cell of REFUSED, and
	## the sleeper begun twice (every chunk then neither active nor
	## marked, as behind ticks in which nothing moved); with set_references
	## when `ref`.
	var p := L.props()
	var w := CellWorld.new(BENCH_W, BENCH_H)
	H.fill_air(w, p)
	var walls: Array[int] = [B_WALL]
	TestLiquidBridgeRest._wall_up(w, p, walls)
	var t := CellTick.new(w, p, Vessel.new())
	var stub := StubLiquidSolver.new()
	for _k in range(2):
		var r := TestLiquidBridgeRest._blank(w)
		for cell in BENCH_WATER:
			if cell != C_STILL:
				TestLiquidBridgeRest._lay(w, p, r, cell, H.WATER, LiquidConstants.KIND_LIQUID, ONE / 2)
		for k in range(STILL_SLOTS.size()):
			TestLiquidBridgeRest._lay(w, p, r, C_STILL, int(STILL_SLOTS[k][0]), int(STILL_SLOTS[k][1]), ONE / 16, k)
		for cell in REFUSED:
			TestLiquidBridgeRest._lay(w, p, r, cell, H.WATER, LiquidConstants.KIND_LIQUID, ONE / 8)
			TestLiquidBridgeRest._lay(w, p, r, cell, H.MERCURY, LiquidConstants.KIND_LIQUID, ONE / 16)
		stub.laid.append(r)
	t.solver = stub
	t.sleep.begin_tick()
	t.sleep.begin_tick()
	if ref:
		P.set_references(t)
	return t


static func refuse_ready(t: CellTick) -> void:
	## Each cell of REFUSED replaced by five portions of other owners (air
	## ONE / 4 and steam 2 as gas; sand, ash and gravel 1000 each as powder;
	## none dissolved), its energy kept: one slot is left for the build.
	## The merge does not close the cell (room ONE - 3000 against the
	## merge's 3 * ONE / 16: the constants' comment), so the build's step 2
	## leaves the five portions in place for step 3, which refuses the
	## mercury.
	for cell in REFUSED:
		put(t, cell, [[H.AIR, ONE / 4, GAS, -1], [H.STEAM, 2, GAS, -1], [H.SAND, 1000, POWDER, -1], [H.ASH, 1000, POWDER, -1],
			[H.GRAVEL, 1000, POWDER, -1]], t.world.energy[cell])


static func boundary(t: CellTick, before: Callable, after: Callable, other: ChunkSleep = null) -> void:
	## One boundary by hand: the readback taken, the world's begin, the
	## ledger's clear and the build (LiquidTestHelpers.build), `before`
	## called on the tick, the sleeper's begin_tick, `after` called, then
	## the apply, handed the spigot off and the tick's sleeper (or `other`).
	## No pass runs.
	L.build(t)
	if before.is_valid():
		before.call(t)
	t.sleep.begin_tick()
	if after.is_valid():
		after.call(t)
	t.bridge.apply(t.solver, t.tick_index, CellTick.spigot_off(), t.sleep if other == null else other)
	t.tick_index += 1


static func put(t: CellTick, cell: int, slots: Array, energy: int) -> void:
	## The cell's portions replaced by `slots`, each [substance, amount,
	## owner, solvent slot or -1], in that order, the cell's energy set to
	## `energy`, the cell marked.
	var w := t.world
	for s in range(w.count[cell]):
		w.amount[cell * CellWorld.SLOTS + s] = 0
	w.compact(cell)
	for slot: Array in slots:
		w.add_portion(cell, int(slot[0]), int(slot[1]), int(slot[2]), int(slot[3]))
	w.energy[cell] = energy
	t.sleep.mark_cell(cell)


static func merge_energy(t: CellTick, cell: int) -> int:
	## The merge's energy of the cell, its four slots summed.
	return t.bridge.readback.cell_energy(cell)


static func lay_cells(t: CellTick) -> void:
	## The hand of every bench boundary behind the sleeper's begin_tick: the
	## cells of BENCH_WATER laid as the header says (energies: 40_000 for a
	## cell of water, 5_000 for the bubble's cells, the merge's for the four
	## liquid-owned alone), the cells of REFUSED as the constants' comment
	## says (R_GENERAL's dissolved sand a state outside the design, laid for
	## the general function: the constants' comment), and the edits queued
	## by hand: at the first
	## boundary (tick_index 0) the amount edit of C_MARKED, the SET_ENERGY
	## of C_QUEUED (1234) and the amount edit of C_ONCE, so that the first
	## edit and the last are amount edits; at every later boundary the
	## SET_ENERGY of C_QUEUED and then the amount edit of C_MARKED, so that
	## the first edit is a SET_ENERGY and the last an amount edit.
	put(t, C_OTHER_DISSOLVED, [[H.WATER, ONE / 2, LIQUID, -1], [H.AIR, ONE / 2, GAS, -1], [H.SAND, 1000, POWDER, 1]], 40_000)
	put(t, C_LIQUID_DISSOLVED, [[H.WATER, ONE / 2, LIQUID, -1], [H.MERCURY, ONE / 8, LIQUID, 0], [H.AIR, ONE / 4, GAS, -1]], 40_000)
	put(t, C_IN_BUBBLE, [[H.STEAM, 2, LIQUID, -1], [H.WATER, ONE / 2, LIQUID, 0]], 40_000)
	put(t, C_LIGHT, [[H.STEAM, 2, LIQUID, -1]], 5_000)
	put(t, C_EQUAL, [[H.WATER, ONE / 2, LIQUID, -1], [H.AIR, 2, GAS, -1]], 40_000)
	put(t, C_ZERO, [[H.STEAM, 2, LIQUID, -1], [H.AIR, 2, GAS, -1]], 5_000)
	put(t, C_TWO, [[H.WATER, ONE / 2, LIQUID, -1], [H.MERCURY, ONE / 4, LIQUID, -1], [H.AIR, ONE / 4, GAS, -1]], 40_000)
	put(t, C_DRY, [[H.AIR, ONE, GAS, -1]], 40_000)
	put(t, C_MARKED, [[H.WATER, ONE / 2, LIQUID, -1]], merge_energy(t, C_MARKED))
	put(t, C_QUEUED, [[H.WATER, ONE / 2, LIQUID, -1]], merge_energy(t, C_QUEUED))
	var still: Array = []
	for slot: Array in STILL_SLOTS:
		still.append([slot[0], ONE / 16, LIQUID, -1])
	put(t, C_STILL, still, merge_energy(t, C_STILL))
	put(t, C_ONCE, [[H.WATER, ONE / 2, LIQUID, -1]], merge_energy(t, C_ONCE))
	put(t, R_PLAIN, [[H.WATER, ONE / 8, LIQUID, -1], [H.AIR, ONE / 4, GAS, -1]], 40_000)
	put(t, R_GENERAL, [[H.WATER, ONE / 8, LIQUID, -1], [H.AIR, ONE / 4, GAS, -1], [H.SAND, 1000, POWDER, 1]], 40_000)
	put(t, R_ALONE, [[H.WATER, ONE / 8, LIQUID, -1]], 40_000)
	if t.tick_index == 0:
		t.bridge.edits.add_remove(C_MARKED, H.WATER, LiquidConstants.KIND_LIQUID, 0, ONE / 2)
		t.bridge.edits.add_set_energy(C_QUEUED, 1234)
		t.bridge.edits.add_remove(C_ONCE, H.WATER, LiquidConstants.KIND_LIQUID, 0, ONE / 2)
	else:
		t.bridge.edits.add_set_energy(C_QUEUED, 1234)
		t.bridge.edits.add_remove(C_MARKED, H.WATER, LiquidConstants.KIND_LIQUID, 0, ONE / 2)


static func settle(t: CellTick, cell: int, slots: Array) -> void:
	## Powder laid as the powder pass would leave it: the cell's portions
	## replaced by air ONE / 2 and `slots` (put, the cell's energy kept),
	## the settled flag 1.
	var all: Array = [[H.AIR, ONE / 2, GAS, -1]]
	all.append_array(slots)
	put(t, cell, all, t.world.energy[cell])
	t.world.settled[cell] = 1


static func settle_unmarked(t: CellTick, cell: int) -> void:
	## Settled sand SOLID written as settle writes it (air ONE / 2 and the
	## sand, the settled flag 1, the cell's energy kept) and no chunk
	## marked: a write the sleeper's flags do not cover.
	var w := t.world
	for s in range(w.count[cell]):
		w.amount[cell * CellWorld.SLOTS + s] = 0
	w.compact(cell)
	w.add_portion(cell, H.AIR, ONE / 2, GAS, -1)
	w.add_portion(cell, H.SAND, SOLID, POWDER, -1)
	w.settled[cell] = 1


static func lay_powder(t: CellTick) -> void:
	## The powder of step 1, before its begin_tick (the constants' comment:
	## B_BOUND, B_UNDER, B_UNSETTLED, B_DISSOLVED, B_TWO, B_FIRST, B_FULL,
	## B_AFTER).
	settle(t, B_BOUND, [[H.SAND, SOLID, POWDER, -1]])
	settle(t, B_UNDER, [[H.SAND, SOLID - 1, POWDER, -1]])
	settle(t, B_UNSETTLED, [[H.SAND, ONE, POWDER, -1]])
	t.world.settled[B_UNSETTLED] = 0
	settle(t, B_DISSOLVED, [[H.SAND, SOLID - 1, POWDER, -1], [H.SAND, 1, POWDER, 0]])
	settle(t, B_TWO, [[H.SAND, SOLID / 2, POWDER, -1], [H.ASH, SOLID / 2, POWDER, -1]])
	settle(t, B_FIRST, [[H.SAND, SOLID, POWDER, -1]])
	put(t, B_FULL, [[H.AIR, ONE / 4, GAS, -1], [H.STEAM, 2, GAS, -1], [H.GRAVEL, SOLID - 3, POWDER, -1], [H.ASH, 1, POWDER, -1],
		[H.SAND, 1, POWDER, 0], [H.SAND, 1, POWDER, -1]], t.world.energy[B_FULL])
	t.world.settled[B_FULL] = 1
	put(t, B_AFTER, [[H.SAND, SOLID - 1, POWDER, -1], [H.AIR, ONE / 2, GAS, -1]], t.world.energy[B_AFTER])
	t.world.settled[B_AFTER] = 1


## The bench's steps (bench_step).
const BENCH_STEPS := 10


static func bench_step(t: CellTick, n: int) -> void:
	## Step n of the bench's script; at its head the cells of REFUSED made
	## ready to refuse (refuse_ready), and every boundary lays the cells
	## (lay_cells) behind its begin_tick. 0: boundary 0, the first apply. 1:
	## a boundary with the powder laid before its begin_tick (lay_powder). 2:
	## a boundary with B_CORNER, B_LATE and B_LOW laid behind its begin_tick
	## and U_BELOW, U_LEFT and U_ABOVE written with no mark. 3: a boundary.
	## 4: a boundary with B_ACTIVE laid before its begin_tick. 5: a boundary
	## with B_ZERO laid behind its begin_tick and U_RIGHT written with no
	## mark. 6: the gap (two of the sleeper's begin_ticks with no build,
	## B_GAP laid between them), then a boundary. 7: a boundary with B_OTHER
	## laid behind its begin_tick and its apply handed another sleeper
	## (TestLiquidBridgeRest._aged_like: begun as often, no flag). 8: a
	## boundary with C_STRAY laid behind its begin_tick. 9: C_STRAY's
	## portions replaced by air ONE (the build asserts that every cell
	## holding a liquid-owned portion is one it dropped), the gap with
	## nothing else laid, then a boundary.
	var cells := func(tick: CellTick) -> void: lay_cells(tick)
	var powder := func(tick: CellTick) -> void: lay_powder(tick)
	var late := func(tick: CellTick) -> void:
		lay_cells(tick)
		settle(tick, B_CORNER, [[H.SAND, SOLID, POWDER, -1]])
		settle(tick, B_LATE, [[H.SAND, SOLID, POWDER, -1]])
		settle(tick, B_LOW, [[H.SAND, SOLID, POWDER, -1]])
		settle_unmarked(tick, U_BELOW)
		settle_unmarked(tick, U_LEFT)
		settle_unmarked(tick, U_ABOVE)
	var active := func(tick: CellTick) -> void: settle(tick, B_ACTIVE, [[H.SAND, SOLID, POWDER, -1]])
	var zero := func(tick: CellTick) -> void:
		lay_cells(tick)
		settle(tick, B_ZERO, [[H.SAND, SOLID, POWDER, -1]])
		settle_unmarked(tick, U_RIGHT)
	var other := func(tick: CellTick) -> void:
		lay_cells(tick)
		settle(tick, B_OTHER, [[H.SAND, SOLID, POWDER, -1]])
	var stray := func(tick: CellTick) -> void:
		lay_cells(tick)
		put(tick, C_STRAY, [[H.WATER, ONE / 2, LIQUID, -1], [H.AIR, ONE / 2, GAS, -1]], 40_000)
	refuse_ready(t)
	match n:
		0, 3:
			boundary(t, Callable(), cells)
		8:
			boundary(t, Callable(), stray)
		1:
			boundary(t, powder, cells)
		2:
			boundary(t, Callable(), late)
		4:
			boundary(t, active, cells)
		5:
			boundary(t, Callable(), zero)
		6:
			t.sleep.begin_tick()
			settle(t, B_GAP, [[H.SAND, SOLID, POWDER, -1]])
			t.sleep.begin_tick()
			boundary(t, Callable(), cells)
		7:
			boundary(t, Callable(), other, TestLiquidBridgeRest._aged_like(t.sleep, t.world))
		9:
			put(t, C_STRAY, [[H.AIR, ONE, GAS, -1]], 40_000)
			t.sleep.begin_tick()
			t.sleep.begin_tick()
			boundary(t, Callable(), cells)


## The corner scene: CellWorld 24 by 24 (three chunks by three) full of
## air at ambient and no liquid, a stub that hands a blank readback. Its
## one cell CORNER, (15, 15), is the last column and the last row of
## chunk 4, the middle chunk, whose neighbours chunk 5 (to its right) and
## chunk 7 (below it) hold nothing that moves; on the bench (four chunks
## by two, chunks 2, 3, 6 and 7 flagged at every apply) no chunk has a
## flagged chunk to its left with no flag of its own, nor a chunk row
## below the second.
const CORNER_W := 24
const CORNER := 15 * CORNER_W + 15


static func corner(ref: bool) -> CellTick:
	## The corner scene (above), the sleeper begun twice (no chunk active or
	## marked); with set_references when `ref`.
	var p := L.props()
	var w := CellWorld.new(CORNER_W, CORNER_W)
	H.fill_air(w, p)
	var t := CellTick.new(w, p, Vessel.new())
	var stub := StubLiquidSolver.new()
	stub.laid.append(TestLiquidBridgeRest._blank(w))
	t.solver = stub
	t.sleep.begin_tick()
	t.sleep.begin_tick()
	if ref:
		P.set_references(t)
	return t


static func corner_step(t: CellTick, n: int) -> void:
	## Step n of the corner scene. 0: a boundary with nothing laid, the
	## first apply (every cell walked). 1: a boundary with settled sand
	## SOLID laid in CORNER behind its begin_tick (settle, its chunk 4
	## marked), so that at the apply chunk 4 alone is flagged (changed, no
	## chunk active): a write as a pass makes it, the chunk walk's to find.
	var sand := func(tick: CellTick) -> void: settle(tick, CORNER, [[H.SAND, SOLID, POWDER, -1]])
	boundary(t, Callable(), sand if n == 1 else Callable())


static func corner_seen(t: CellTick) -> bool:
	## The corner scene's witness behind its step 1: CORNER's entry 1, its
	## chunk 4 changed and not active, chunks 5 and 7 neither.
	var s := t.sleep
	return (t.bridge.obstacle_mask[CORNER] == 1 and s.changed[4] == 1 and s.active[4] == 0 and s.active[5] == 0
		and s.changed[5] == 0 and s.active[7] == 0 and s.changed[7] == 0)


static func raise_heat_capacity(t: CellTick) -> void:
	## The hand behind the bench's step 7: the tick's own props' heat
	## capacity of water doubled (2^20 to 2^21; water's density-capacity
	## product 2^41, under the bound of 2^42), a column of the props written
	## between two applies. The write is outside the project's rule for the
	## columns of CellProps (a row in use changed while a sleeper is live,
	## with no ChunkSleep.mark_all()): it is laid to hold the tables being
	## formed at every apply (_fine_tables, R2-L9), and it is harmless here,
	## since no pass runs in the bench and both ticks of the pair take it.
	t.props.heat_capacity_q[H.WATER] *= 2


static func kind_of(t: CellTick, cell: int) -> String:
	## The path the apply's walk takes for a cell of the build's list, read
	## off the state at the apply by the law functions: "no liquid" (no
	## liquid-owned portion), "wall", "dissolved" (a portion with a solvent
	## word), "alone" (liquid-owned portions alone, CellWorld.liquid_fine_mass
	## above 0), "alone light" (the same, 0), and for a cell that holds a
	## portion of another owner: "plain zero" (CellWorld.thermal_mass_fine
	## 0), "plain equal" (liquid_fine_mass equal to thermal_mass_fine) or
	## "plain share" (below it).
	var w := t.world
	var base := cell * CellWorld.SLOTS
	var holds := false
	var other := false
	var dissolved := false
	for s in range(w.count[cell]):
		var i := base + s
		if w.owner[i] == LIQUID:
			holds = true
		else:
			other = true
		if w.solvent[i] != -1:
			dissolved = true
	if not holds:
		return "no liquid"
	if w.mask[cell] == CellWorld.MASK_WALL:
		return "wall"
	if dissolved:
		return "dissolved"
	var liquid := w.liquid_fine_mass(cell, t.props)
	if not other:
		return "alone" if liquid > 0 else "alone light"
	var whole := w.thermal_mass_fine(cell, t.props)
	if whole == 0:
		return "plain zero"
	return "plain equal" if liquid == whole else "plain share"


static func listed(t: CellTick) -> PackedInt32Array:
	## The cells of the bridge's list (_liquid_cells): the cells of the
	## apply's walk.
	var cells: PackedInt32Array = t.bridge.get("_liquid_cells")
	return cells


static func observed(t: CellTick) -> int:
	## The cells whose share the apply's walk forms in its loop, read off the
	## state (kind_of): the cells of the list of kind "plain zero", "plain
	## equal" or "plain share".
	var n := 0
	for cell in listed(t):
		if kind_of(t, cell).begins_with("plain"):
			n += 1
	return n


static func liquid_portions(t: CellTick, cell: int) -> int:
	## The cell's liquid-owned portions.
	var n := 0
	for s in range(t.world.count[cell]):
		if t.world.owner[cell * CellWorld.SLOTS + s] == LIQUID:
			n += 1
	return n


static func sent_kinds(t: CellTick, cell: int) -> Array[int]:
	## The kinds of the edits the last apply sent for the cell, in order.
	var kinds: Array[int] = []
	var sent := t.bridge.sent
	for i in range(sent.size()):
		if sent.cell[i] == cell:
			kinds.append(sent.kind[i])
	return kinds


static func note_crowd(t: CellTick, seen: Dictionary) -> void:
	## The crowd's witnesses behind a tick, read off the state at its apply
	## (the cells of the build's list): "wall", "alone" and "share" by
	## kind_of; "two liquids", a cell of kind "plain share" with two
	## liquid-owned portions or more; "refused", a cell holding liquid whose
	## refused energy is above 0; "four slots", a cell holding liquid whose
	## four merge slots all carry energy; "amount edit", a cell holding
	## liquid the batch sent an amount edit for; "no edit", a cell holding
	## liquid the batch sent no edit for.
	var refused: PackedInt64Array = t.bridge.get("_refused_energy")
	var r_e := t.bridge.readback.slot_energy
	for cell in listed(t):
		var kind := kind_of(t, cell)
		if kind == "no liquid":
			continue
		if kind == "wall" or kind == "alone" or kind == "plain share":
			seen["crowd " + kind] = true
		if kind == "plain share" and liquid_portions(t, cell) >= 2:
			seen["crowd two liquids"] = true
		if refused[cell] > 0:
			seen["crowd refused"] = true
		var at := cell * LiquidConstants.MERGE_SLOTS
		if r_e[at] > 0 and r_e[at + 1] > 0 and r_e[at + 2] > 0 and r_e[at + 3] > 0:
			seen["crowd four slots"] = true
		var kinds := sent_kinds(t, cell)
		if kinds.is_empty():
			seen["crowd no edit"] = true
		elif kinds[0] != LiquidEdits.SET_ENERGY:
			seen["crowd amount edit"] = true


static func entry_seen(t: CellTick, cell: int, entry: int, settled: int, powder: int, active: int, changed: int) -> bool:
	## Whether the cell's mask entry, its settled flag, its powder
	## (CellWorld.powder_amount) and its chunk's two flags on the tick's
	## sleeper (the apply's) are the given ones.
	var chunk := t.sleep.chunk_of(cell)
	return (t.bridge.obstacle_mask[cell] == entry and t.world.settled[cell] == settled and t.world.powder_amount(cell) == powder
		and t.sleep.active[chunk] == active and t.sleep.changed[chunk] == changed)


static func uploads(t: CellTick) -> int:
	## The uploads of the mask the tick's stub has taken (its calls of
	## set_obstacles).
	return (t.solver as StubLiquidSolver).calls.count("set_obstacles")


## The bench's witnesses of the kinds of the cells the readbacks name:
## cell, witness, the kind lay_cells lays it as (kind_of).
const BENCH_KINDS: Array = [[C_OTHER_DISSOLVED, "bench other's portion dissolved", "dissolved"],
	[C_LIQUID_DISSOLVED, "bench liquid's portion dissolved", "dissolved"], [C_IN_BUBBLE, "bench dissolved in a bubble", "dissolved"],
	[C_LIGHT, "bench alone light", "alone light"], [C_EQUAL, "bench plain equal", "plain equal"],
	[C_ZERO, "bench plain zero", "plain zero"], [C_TWO, "bench plain share", "plain share"], [C_DRY, "bench no liquid", "no liquid"],
	[C_MARKED, "bench alone marked", "alone"], [C_QUEUED, "bench alone queued", "alone"], [C_STILL, "bench alone still", "alone"],
	[C_ONCE, "bench alone once", "alone"]]
## The cells of a refused energy: cell, witness, kind.
const REFUSED_KINDS: Array = [[R_PLAIN, "bench refused plain", "plain share"], [R_GENERAL, "bench refused general", "dissolved"],
	[R_ALONE, "bench refused alone", "alone"]]


static func note_bench(t: CellTick, n: int, before: int, seen: Dictionary) -> void:
	## The bench's witnesses behind its step n, read off the state at the
	## apply (`before`: uploads(t) before the step). Every step: each cell
	## of BENCH_KINDS in the build's list and of its kind; each cell of
	## REFUSED_KINDS in the list, of its kind and its refused energy above
	## 0; C_MARKED sent
	## its amount edit and then its SET_ENERGY, its figure the merge's;
	## C_QUEUED sent the SET_ENERGY queued by hand alone; C_STILL sent no
	## edit, its energy the merge's, its four slot energies each above 0
	## and no two alike. C_ONCE: at step 0 its amount edit and then its
	## SET_ENERGY sent ("bench once marked"), at every later step no edit
	## ("bench once after"). Step 0: B_WALL's entry 1, its chunk neither
	## active nor marked. Step 1: the entries of B_BOUND (1), B_UNDER (0),
	## B_UNSETTLED (0), B_DISSOLVED (0, a dissolved portion of sand beside
	## its SOLID - 1), B_TWO (1), B_FIRST (1), B_FULL (0: six portions, its
	## last slot undissolved sand) and B_AFTER (0: its first slot
	## undissolved sand), each chunk active and not marked. Step 2:
	## B_CORNER's entry 1 (its chunk active and marked), B_LATE's 1 and
	## B_LOW's 1 (each chunk marked and not active, chunk 0 neither), and
	## U_BELOW's, U_LEFT's and U_ABOVE's 0 with their sand SOLID settled,
	## each chunk neither active nor marked ("bench unmarked"). Step 4:
	## B_ACTIVE's entry 1, its chunk active and not marked, chunk 0
	## neither. Step 5: B_ZERO's entry 1, its chunk marked and not active,
	## and U_RIGHT's 0 with its sand SOLID settled, its chunk neither
	## ("bench unmarked right"). Step 6: B_GAP's entry 1, its chunk neither
	## active nor marked, the build's _gapped set. Step 7: B_OTHER's entry
	## 1, its chunk marked on the tick's sleeper. Step 8: C_STRAY holding
	## liquid outside the build's list, no edit sent for it. Step 9: the
	## build's _gapped set and no upload at the apply (uploads equal to
	## `before`: the walk over every cell found no entry changed).
	var cells := listed(t)
	for row: Array in BENCH_KINDS:
		var cell: int = row[0]
		if cells.has(cell) and kind_of(t, cell) == String(row[2]):
			seen[String(row[1])] = true
	var refused: PackedInt64Array = t.bridge.get("_refused_energy")
	for row: Array in REFUSED_KINDS:
		var cell: int = row[0]
		if cells.has(cell) and kind_of(t, cell) == String(row[2]) and refused[cell] > 0:
			seen[String(row[1])] = true
	if t.world.energy[C_MARKED] == merge_energy(t, C_MARKED) and sent_kinds(t, C_MARKED) == [LiquidEdits.REMOVE, LiquidEdits.SET_ENERGY]:
		seen["bench marked"] = true
	if t.world.energy[C_QUEUED] == merge_energy(t, C_QUEUED) and sent_kinds(t, C_QUEUED) == [LiquidEdits.SET_ENERGY]:
		seen["bench queued"] = true
	var r_e := t.bridge.readback.slot_energy
	var at := C_STILL * LiquidConstants.MERGE_SLOTS
	var four := [r_e[at], r_e[at + 1], r_e[at + 2], r_e[at + 3]]
	var apart := true
	for k in range(4):
		for j in range(k + 1, 4):
			if four[k] == four[j]:
				apart = false
	if t.world.energy[C_STILL] == merge_energy(t, C_STILL) and sent_kinds(t, C_STILL).is_empty() and four.min() > 0 and apart:
		seen["bench still"] = true
	var once := sent_kinds(t, C_ONCE)
	if n == 0 and once == [LiquidEdits.REMOVE, LiquidEdits.SET_ENERGY]:
		seen["bench once marked"] = true
	if n > 0 and once.is_empty() and t.world.energy[C_ONCE] == merge_energy(t, C_ONCE):
		seen["bench once after"] = true
	var gapped: bool = t.bridge.get("_gapped")
	var quiet := 0
	var c0 := t.sleep.chunk_of(0)
	if t.sleep.active[c0] == 0 and t.sleep.changed[c0] == 0:
		quiet = 1
	match n:
		0:
			if entry_seen(t, B_WALL, 1, 0, 0, 0, 0) and t.world.mask[B_WALL] == CellWorld.MASK_WALL:
				seen["bench wall asleep"] = true
		1:
			if entry_seen(t, B_BOUND, 1, 1, SOLID, 1, 0):
				seen["bench bound"] = true
			if entry_seen(t, B_UNDER, 0, 1, SOLID - 1, 1, 0):
				seen["bench under"] = true
			if entry_seen(t, B_UNSETTLED, 0, 0, ONE, 1, 0):
				seen["bench unsettled"] = true
			if entry_seen(t, B_DISSOLVED, 0, 1, SOLID - 1, 1, 0) and t.world.count[B_DISSOLVED] == 3 and t.world.solvent[B_DISSOLVED * CellWorld.SLOTS + 2] == 0:
				seen["bench dissolved powder"] = true
			if entry_seen(t, B_TWO, 1, 1, SOLID, 1, 0) and t.world.count[B_TWO] == 3:
				seen["bench two powders"] = true
			if entry_seen(t, B_FIRST, 1, 1, SOLID, 1, 0):
				seen["bench first chunk"] = true
			var last := B_FULL * CellWorld.SLOTS + CellWorld.SLOTS - 1
			if (entry_seen(t, B_FULL, 0, 1, SOLID - 1, 1, 0) and t.world.count[B_FULL] == CellWorld.SLOTS and t.world.owner[last] == POWDER
					and t.world.solvent[last] == -1 and t.world.amount[last] > 0):
				seen["bench slots full"] = true
			var first := B_AFTER * CellWorld.SLOTS
			if entry_seen(t, B_AFTER, 0, 1, SOLID - 1, 1, 0) and t.world.owner[first] == POWDER and t.world.solvent[first] == -1:
				seen["bench after full"] = true
		2:
			if entry_seen(t, B_CORNER, 1, 1, SOLID, 1, 1):
				seen["bench corner"] = true
			if entry_seen(t, B_LATE, 1, 1, SOLID, 0, 1) and quiet == 1:
				seen["bench late"] = true
			if entry_seen(t, B_LOW, 1, 1, SOLID, 0, 1) and quiet == 1:
				seen["bench low"] = true
			if entry_seen(t, U_BELOW, 0, 1, SOLID, 0, 0) and entry_seen(t, U_LEFT, 0, 1, SOLID, 0, 0) and entry_seen(t, U_ABOVE, 0, 1, SOLID, 0, 0):
				seen["bench unmarked"] = true
		4:
			if entry_seen(t, B_ACTIVE, 1, 1, SOLID, 1, 0) and quiet == 1:
				seen["bench active"] = true
		5:
			if entry_seen(t, B_ZERO, 1, 1, SOLID, 0, 1):
				seen["bench zero chunk"] = true
			if entry_seen(t, U_RIGHT, 0, 1, SOLID, 0, 0):
				seen["bench unmarked right"] = true
		6:
			if entry_seen(t, B_GAP, 1, 1, SOLID, 0, 0) and gapped:
				seen["bench gap"] = true
		7:
			if entry_seen(t, B_OTHER, 1, 1, SOLID, t.sleep.active[t.sleep.chunk_of(B_OTHER)], 1):
				seen["bench other sleeper"] = true
		8:
			if liquid_portions(t, C_STRAY) == 1 and not cells.has(C_STRAY) and sent_kinds(t, C_STRAY).is_empty():
				seen["bench stray"] = true
		9:
			if gapped and uploads(t) == before:
				seen["bench gap still"] = true


static func pair_differs(a: CellTick, b: CellTick, step: String, counted: bool = true) -> PackedStringArray:
	## What the product tick `a` and the reference tick `b` hold differently
	## behind a step: TestLiquidBridgeRest._differ's names, "the solver's
	## calls" when the two stubs' lists of calls differ, and the counts:
	## the product's shares_in_place against observed(a) (a step whose
	## apply made no walk, the bridge rested, is named: every apply of these
	## scenes makes its walk), and the reference's against 0, its bridge a
	## ReferenceBridgeWalks; the counts only when `counted` (a step of
	## ticks run with no solver makes no apply, and the count then holds an
	## earlier apply's figure on a world the passes have moved since); each
	## line led by the step.
	var lines := PackedStringArray()
	var names := TestLiquidBridgeRest._differ(a, b)
	var sa := a.solver as StubLiquidSolver
	var sb := b.solver as StubLiquidSolver
	if sa != null and sb != null and sa.calls != sb.calls:
		names.append("the solver's calls")
	var seen := observed(a)
	if counted and (a.bridge.rested or a.bridge.shares_in_place != seen):
		names.append("shares_in_place %d against %d observed (rested %s)" % [a.bridge.shares_in_place, seen, str(a.bridge.rested)])
	if counted and (b.bridge.shares_in_place != 0 or not (b.bridge is ReferenceBridgeWalks)):
		names.append("the reference's shares_in_place %d (a ReferenceBridgeWalks: %s)" % [b.bridge.shares_in_place,
			str(b.bridge is ReferenceBridgeWalks)])
	if not names.is_empty():
		lines.append("%s: %s" % [step, ", ".join(names)])
	return lines


## bridge_shares_in_place_count's cells on its 8 by 8 ring world: water
## ONE / 2 in (2, 2), (5, 3) and (3, 5), water ONE in (5, 5), water ONE / 2
## in (2, 4), which holds sand dissolved in its air.
const COUNT_HALF: Array[int] = [2 * 8 + 2, 3 * 8 + 5, 5 * 8 + 3]
const COUNT_WHOLE := 5 * 8 + 5
const COUNT_DISSOLVED := 4 * 8 + 2


static func count_scene(ref: bool) -> CellTick:
	## The scene of bridge_shares_in_place_count: an 8 by 8 ring world
	## (LiquidTestHelpers.ring_world: iron on the ring, air ONE at ambient
	## inside), sand ONE / 16 dissolved in the air of COUNT_DISSOLVED (its
	## slot 0) and the cell set at ambient, a bare vessel, a stub with one
	## readback laid: water ONE / 2 in each cell of COUNT_HALF and in
	## COUNT_DISSOLVED, water ONE in COUNT_WHOLE, at ambient; the bridge a
	## ReferenceBridgeWalks when `ref`.
	var p := L.props()
	var w := L.ring_world(8, 8, p)
	w.add_portion(COUNT_DISSOLVED, H.SAND, ONE / 16, POWDER, 0)
	w.set_ambient(COUNT_DISSOLVED, p)
	var t := CellTick.new(w, p, Vessel.new())
	var r := TestLiquidBridgeRest._blank(w)
	for cell in COUNT_HALF:
		TestLiquidBridgeRest._lay(w, p, r, cell, H.WATER, LiquidConstants.KIND_LIQUID, ONE / 2)
	TestLiquidBridgeRest._lay(w, p, r, COUNT_DISSOLVED, H.WATER, LiquidConstants.KIND_LIQUID, ONE / 2)
	TestLiquidBridgeRest._lay(w, p, r, COUNT_WHOLE, H.WATER, LiquidConstants.KIND_LIQUID, ONE)
	var stub := StubLiquidSolver.new()
	stub.laid.append(r)
	t.solver = stub
	if ref:
		t.bridge = ReferenceBridgeWalks.new(w, p)
	return t
