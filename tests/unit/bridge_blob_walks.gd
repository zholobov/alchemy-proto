class_name BridgeBlobWalks
extends RefCounted
## A test helper, not a suite (no test_ prefix): the scenes and the
## readers of the witnesses of bridge_blob_is_the_reference_blob and
## bridge_blob_tested_count (tests/unit/test_bridge_walks.gd), the
## differential of form F1's first half in the build (LiquidBridge._displace:
## the blob's test written in one walk of a cell's slots and its merge
## slots) against ReferenceBridgeWalks, whose _displace is the round's-start
## text calling ReferenceGasDisplacement.run. Each scene is made twice, the
## second with PassSpeedHelpers.set_references, and the two are stepped
## alike.
##
## The blob bench: a world of 16 by 12 cells, open but for the walls laid
## below, full of air ONE at ambient, under a stub that hands three
## readbacks in turn (A, B and A again, each its own object, so that every
## build is made). Each step is a hand that lays the cells (lay_cells:
## every cell the readbacks name replaced by what the constants below say,
## liquid included, so that the state each build's step 2 meets is the one
## laid: step 1 drops no liquid from them) and then a boundary
## (BridgeWalks.boundary: the build, the sleeper's begin_tick, the apply;
## no pass runs). Cell 0 holds sand ONE / 2 as powder, steam ONE / 4 and
## air ONE / 4 (DisplacementWalks.lay_zero), words no cell of the list
## holds, so that a slot read without its cell's term reads other words;
## every cell laid is away from row 0 and column 0. Readback A lays the
## merge below and no overflow entry; readback B lays the same and one
## overflow entry, water ONE / 2 in C_OVER, so that its build hands every
## cell to LiquidBridge._closes (no_overflow false).
## The cells (x, y), what the hand lays, the merge A lays:
## C_CLOSED (3, 3) air ONE, water ONE: room ONE less the merge's ONE is 0,
##   its liquid ONE at or above LIQ_MIN_Q: closed, holding gas: in the blob.
## C_DRY (4, 3) sand ONE / 2, water ONE / 2: closed, no gas: not in the
##   blob, and refused as C_CLOSED's exit (it closes).
## C_OPEN (6, 3) air ONE, water ONE / 2: room ONE / 2 above 0: not closed.
## C_WALL (8, 3) a wall holding air ONE / 4, water ONE: no blob cell (a
##   wall); its slots' room-taking sum is 0, so a test that took it for an
##   open cell would find ONE less ONE, 0, and close it. A state outside
##   the design, the wall's air and the merge's water in it alike: the
##   walls are laid once (Vessel.build, the one writer of MASK_WALL under
##   src) and the setup fills the open cells alone (cells_sandbox), and no
##   writer of a tick puts a portion in a wall. The paint and the spigot
##   refuse a wall cell (CellTick); gas takes no way into a wall (GasField
##   gives KIND_WALL a perm of 0, the advection and the pooling test the
##   wall, GasDisplacement._neighbours_into leaves it out); the powder
##   pass gives a wall destination a speed of 0 (_speed_factor); and the
##   solver holds no particle in a wall: every wall is an obstacle
##   (LiquidBridge.is_obstacle), LiqAdvect's wall test keeps a particle
##   out of one, and a spawn sits inside its request's cell (LiqSpawn),
##   which is never a wall: the paint and the spigot refuse one, the gas
##   pass traps in a closed cell, and the powder pass's hand-off and the
##   erosion's taker are cells that hold liquid, which no wall does by the
##   same account; so no merge slot or escaped entry names one. On a tick's
##   states a wall of the list holds no portion and the walk's first term
##   (held == 0) leaves it out by itself. Laid for the walk's wall test: it
##   holds row 8-824 (the wall test always false), which tests C_WALL as
##   an open cell (blob_tested 24 against 23 behind step 0: C_WALL is the
##   one wall NAMED) and closes it.
## C_EMPTY (10, 3) nothing, water ONE / 2: no portion.
## C_SKY (12, 3) a sky cell, air ONE, water ONE: the merge would fill it,
##   but a sky cell is never closed.
## C_BODY (3, 5) iron ONE / 2 as a body's coverage (OWNER_BODY_BASE) and
##   air ONE / 2, water ONE / 2: room ONE / 2 less ONE / 2: closed, in the
##   blob; without the body's coverage the room would be ONE.
## C_DISSOLVED (5, 5) air ONE / 2 with sand ONE / 4 dissolved in it, water
##   3 * ONE / 4: room ONE (a dissolved portion takes none) less 3 * ONE /
##   4: not closed; counted, the dissolved sand would close it. No source
##   dissolves a portion (no writer under src gives a solvent word but -1):
##   a state outside the design, laid for the room's solvent test. It
##   holds rows 8-858, 8-859 and 8-869 (the solvent test read at k, read
##   at base, always true): each counts the dissolved sand as taking room,
##   so C_DISSOLVED closes and joins the blob (their logs name the solvent
##   words among the differences; no other cell of the list holds a word
##   other than -1).
## C_SIX (7, 5) six portions: sand, air, ash, steam, gravel, each ONE / 8,
##   and iron ONE / 8 as a body's coverage (its last slot), water ONE / 2:
##   room ONE less four eighths is ONE / 2, less ONE / 2: closed, gas ONE
##   / 4, in the blob.
## C_SIX_OPEN (8, 5) six portions: the same with the iron ONE / 8 - 1:
##   room ONE / 2 + 1 less ONE / 2 is 1: not closed. The slot before its
##   first is C_SIX's last (the iron), the slot after its last is (9, 5)'s
##   first, laid sand ONE / 4 as powder and air 3 * ONE / 4 (no cell of the
##   list).
## C_ROUTED (10, 7) air ONE, water ONE: closed, in the blob; its
##   neighbours are walls ((10, 6), (10, 8), (9, 7)) but C_ZERO.
## C_ZERO (11, 7) sand ONE / 2 and air of amount 0 in its slot 1 (a gas
##   slot of no amount, laid by CellWorld.add_portion, after a slot whose
##   amount is not 0), water ONE / 2: closed, its gas 0: no blob cell and
##   no exit, so C_ROUTED has no way out and keeps its
##   air; C_ZERO's neighbours are walls ((11, 6), (11, 8)) but C_ROUTED and
##   (12, 7), open. Step 1 of a build compacts a cell of the last build's
##   list, so the slot of no amount stands at the first build alone. A
##   state outside the design: every statement under src/cells that lowers
##   a portion's amount compacts the cell before its pass returns where the
##   amount reached 0, and none adds an amount of 0 that stays
##   (BridgeBuildWalks' header, [zero]), so no build meets a slot of no
##   amount. Laid for the gas sum's test: it holds rows 8-857 (the gas sum
##   read at the cell's first slot) and 8-867 (a slot of amount 0 counted
##   as 1), each of which finds C_ZERO's gas above 0, so C_ZERO joins the
##   blob and C_ROUTED gains a way out by it.
## C_LAST_ZERO (3, 9) air ONE / 2, sand ONE / 2, steam of amount 0 (its
##   last slot, at the first build alone), water ONE / 2: closed, gas ONE /
##   2, in the blob. Its slot of no amount is a state outside the design, as
##   C_ZERO's is. No row is named for it: its gas is above 0 by its air
##   whatever the walk makes of the steam, so 8-857 and 8-867 leave it in
##   the blob as the text does.
## C_BUBBLE (5, 9) air ONE, water ONE / 16 and a bubble of steam (KIND_GAS)
##   15 * ONE / 16: room ONE less ONE is 0, its liquid ONE / 16 under
##   LIQ_MIN_Q: not closed.
## C_FLOOR (7, 9) sand 7 * ONE / 8 and air ONE / 8, water ONE / 8: room ONE
##   / 8 less ONE / 8 is 0, its liquid LIQ_MIN_Q itself: closed, in the
##   blob.
## C_TWO (9, 9) air ONE, water ONE - ONE / 16 and mercury ONE / 16: room 0,
##   liquid ONE: closed, in the blob.
## C_FOUR (11, 9) air ONE, four merge slots of ONE / 4: sand, ash and
##   gravel as sediment, water as liquid (substance order): room 0, liquid
##   ONE: closed, in the blob.
## C_FOUR_OPEN (12, 9) air ONE, the same four with the gravel ONE / 4 - 1:
##   room 1: not closed. The merge slot before its first is C_FOUR's last
##   (the gravel), the one after its last is C_NEXT's first.
## C_NEXT (13, 9) air ONE, water ONE / 2: not closed.
## C_GIVE_AIR (3, 1) air ONE, water ONE, and C_GIVE_STEAM (5, 1) steam ONE,
##   water ONE: each closed, in the blob at distance 0, and each touches
##   C_TAKER (4, 1), which no readback names and the hand lays sand ONE / 2
##   alone (no gas, room ONE / 2: no cell of the list, an exit): the
##   build's blob, ascending, takes C_GIVE_AIR first, so C_TAKER gains the
##   air into its slot 1 and the steam into its slot 2.
## C_QUANTUM (3, 7) sand ONE / 2 and air 1, water ONE / 2: room ONE / 2
##   less ONE / 2: closed, its gas one quantum: in the blob under readback
##   A and under B (no overflow entry of its own: _closes finds the same).
## C_UNDER (5, 7) sand 7 * ONE / 8 and air ONE / 8, water ONE / 8 - 1 and a
##   bubble of steam 1: room ONE / 8 less ONE / 8 is 0, its liquid
##   LIQ_MIN_Q - 1: not closed.
## C_BUBBLE_FIRST (7, 7) air ONE, a bubble of air (KIND_GAS, substance 1,
##   so the merge's first slot) 15 * ONE / 16 and water ONE / 16: room 0,
##   its liquid ONE / 16: not closed; the liquid slot is not the first.
## C_OVER (14, 5) air ONE, water ONE / 2; in readback B an overflow entry
##   of water ONE / 2 as well: room ONE less ONE / 2 is ONE / 2 under A (not
##   closed) and 0 under B (closed: _closes adds the overflow entry to both
##   of the merge's sums).
## Walls: C_WALL, (10, 6), (10, 8), (9, 7), (11, 6), (11, 8).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const P := preload("res://tests/unit/pass_speed_helpers.gd")
const W := preload("res://tests/unit/bridge_walks.gd")
const D := preload("res://tests/unit/displacement_walks.gd")

const ONE := FixedMath.FRAC_ONE
const LIQUID := CellWorld.OWNER_LIQUID
const GAS := CellWorld.OWNER_GAS
const POWDER := CellWorld.OWNER_POWDER
const BODY := CellWorld.OWNER_BODY_BASE
const K_LIQUID := LiquidConstants.KIND_LIQUID
const K_GAS := LiquidConstants.KIND_GAS
const K_SEDIMENT := LiquidConstants.KIND_SEDIMENT

const BENCH_W := 16
const BENCH_H := 12
const C_CLOSED := 3 * BENCH_W + 3
const C_DRY := 3 * BENCH_W + 4
const C_OPEN := 3 * BENCH_W + 6
const C_WALL := 3 * BENCH_W + 8
const C_EMPTY := 3 * BENCH_W + 10
const C_SKY := 3 * BENCH_W + 12
const C_BODY := 5 * BENCH_W + 3
const C_DISSOLVED := 5 * BENCH_W + 5
const C_SIX := 5 * BENCH_W + 7
const C_SIX_OPEN := 5 * BENCH_W + 8
const C_AFTER_SIX := 5 * BENCH_W + 9
const C_OVER := 5 * BENCH_W + 14
const C_GIVE_AIR := 1 * BENCH_W + 3
const C_TAKER := 1 * BENCH_W + 4
const C_GIVE_STEAM := 1 * BENCH_W + 5
const C_QUANTUM := 7 * BENCH_W + 3
const C_UNDER := 7 * BENCH_W + 5
const C_BUBBLE_FIRST := 7 * BENCH_W + 7
const C_ROUTED := 7 * BENCH_W + 10
const C_ZERO := 7 * BENCH_W + 11
const C_LAST_ZERO := 9 * BENCH_W + 3
const C_BUBBLE := 9 * BENCH_W + 5
const C_FLOOR := 9 * BENCH_W + 7
const C_TWO := 9 * BENCH_W + 9
const C_FOUR := 9 * BENCH_W + 11
const C_FOUR_OPEN := 9 * BENCH_W + 12
const C_NEXT := 9 * BENCH_W + 13
const WALLS: Array[int] = [C_WALL, 6 * BENCH_W + 10, 8 * BENCH_W + 10, 7 * BENCH_W + 9, 6 * BENCH_W + 11, 8 * BENCH_W + 11]
## Every cell the readbacks name, ascending.
const NAMED: Array[int] = [C_GIVE_AIR, C_GIVE_STEAM, C_CLOSED, C_DRY, C_OPEN, C_WALL, C_EMPTY, C_SKY, C_BODY, C_DISSOLVED,
	C_SIX, C_SIX_OPEN, C_OVER, C_QUANTUM, C_UNDER, C_BUBBLE_FIRST, C_ROUTED, C_ZERO, C_LAST_ZERO, C_BUBBLE, C_FLOOR,
	C_TWO, C_FOUR, C_FOUR_OPEN, C_NEXT]
## The bench's steps: readback A, B, A.
const STEPS := 3


static func _merge(w: CellWorld, p: CellProps, r: BridgeReadback) -> void:
	## Readback A's merge (the header), each slot at its ambient energy.
	var lay := func(cell: int, sub: int, kind: int, amount: int) -> void:
		TestLiquidBridgeRest._lay(w, p, r, cell, sub, kind, amount)
	lay.call(C_CLOSED, H.WATER, K_LIQUID, ONE)
	lay.call(C_DRY, H.WATER, K_LIQUID, ONE / 2)
	lay.call(C_OPEN, H.WATER, K_LIQUID, ONE / 2)
	lay.call(C_WALL, H.WATER, K_LIQUID, ONE)
	lay.call(C_EMPTY, H.WATER, K_LIQUID, ONE / 2)
	lay.call(C_SKY, H.WATER, K_LIQUID, ONE)
	lay.call(C_BODY, H.WATER, K_LIQUID, ONE / 2)
	lay.call(C_DISSOLVED, H.WATER, K_LIQUID, 3 * ONE / 4)
	lay.call(C_SIX, H.WATER, K_LIQUID, ONE / 2)
	lay.call(C_SIX_OPEN, H.WATER, K_LIQUID, ONE / 2)
	lay.call(C_OVER, H.WATER, K_LIQUID, ONE / 2)
	lay.call(C_GIVE_AIR, H.WATER, K_LIQUID, ONE)
	lay.call(C_GIVE_STEAM, H.WATER, K_LIQUID, ONE)
	lay.call(C_QUANTUM, H.WATER, K_LIQUID, ONE / 2)
	lay.call(C_UNDER, H.WATER, K_LIQUID, CellWorld.LIQ_MIN_Q - 1)
	lay.call(C_UNDER, H.STEAM, K_GAS, 1)
	lay.call(C_BUBBLE_FIRST, H.AIR, K_GAS, 15 * ONE / 16)
	lay.call(C_BUBBLE_FIRST, H.WATER, K_LIQUID, ONE / 16)
	lay.call(C_ROUTED, H.WATER, K_LIQUID, ONE)
	lay.call(C_ZERO, H.WATER, K_LIQUID, ONE / 2)
	lay.call(C_LAST_ZERO, H.WATER, K_LIQUID, ONE / 2)
	lay.call(C_BUBBLE, H.WATER, K_LIQUID, ONE / 16)
	lay.call(C_BUBBLE, H.STEAM, K_GAS, 15 * ONE / 16)
	lay.call(C_FLOOR, H.WATER, K_LIQUID, ONE / 8)
	lay.call(C_TWO, H.WATER, K_LIQUID, ONE - ONE / 16)
	lay.call(C_TWO, H.MERCURY, K_LIQUID, ONE / 16)
	for cell: int in [C_FOUR, C_FOUR_OPEN]:
		lay.call(cell, H.SAND, K_SEDIMENT, ONE / 4)
		lay.call(cell, H.ASH, K_SEDIMENT, ONE / 4)
		lay.call(cell, H.WATER, K_LIQUID, ONE / 4)
		lay.call(cell, H.GRAVEL, K_SEDIMENT, ONE / 4 - (1 if cell == C_FOUR_OPEN else 0))
	lay.call(C_NEXT, H.WATER, K_LIQUID, ONE / 2)


static func bench(ref: bool) -> CellTick:
	## The blob bench (the header): the world, its walls (made as the rest
	## suite makes them, TestLiquidBridgeRest._wall_up) and C_SKY's mask, a
	## bare vessel, the stub with readbacks A, B and A laid, the sleeper
	## begun twice; with set_references when `ref`.
	var p := L.props()
	var w := CellWorld.new(BENCH_W, BENCH_H)
	H.fill_air(w, p)
	TestLiquidBridgeRest._wall_up(w, p, WALLS)
	w.mask[C_SKY] = CellWorld.MASK_SKY
	D.lay_zero(w, p)
	var t := CellTick.new(w, p, Vessel.new())
	var stub := StubLiquidSolver.new()
	for k in range(STEPS):
		var r := TestLiquidBridgeRest._blank(w)
		_merge(w, p, r)
		if k == 1:
			r.overflow = [{"cell": C_OVER, "substance": H.WATER, "kind": K_LIQUID, "amount": ONE / 2,
				"energy": w.ambient_energy_of(ONE / 2, H.WATER, p)}]
			r.live += 1
		stub.laid.append(r)
	t.solver = stub
	t.sleep.begin_tick()
	t.sleep.begin_tick()
	if ref:
		P.set_references(t)
	return t


static func lay_cells(t: CellTick) -> void:
	## Every cell the readbacks name replaced by the header's portions (the
	## wall's by hand: the cell keeps its mask), each at ambient for what it
	## holds and marked, (9, 5) laid sand ONE / 4 and air 3 * ONE / 4, and
	## C_TAKER sand ONE / 2 alone.
	var w := t.world
	var p := t.props
	var put := func(cell: int, slots: Array) -> void:
		W.put(t, cell, slots, 0)
		w.set_ambient(cell, p)
	put.call(C_CLOSED, [[H.AIR, ONE, GAS, -1]])
	put.call(C_DRY, [[H.SAND, ONE / 2, POWDER, -1]])
	put.call(C_OPEN, [[H.AIR, ONE, GAS, -1]])
	put.call(C_WALL, [[H.AIR, ONE / 4, GAS, -1]])
	put.call(C_EMPTY, [])
	put.call(C_SKY, [[H.AIR, ONE, GAS, -1]])
	put.call(C_BODY, [[H.IRON, ONE / 2, BODY, -1], [H.AIR, ONE / 2, GAS, -1]])
	put.call(C_DISSOLVED, [[H.AIR, ONE / 2, GAS, -1], [H.SAND, ONE / 4, POWDER, 0]])
	for cell: int in [C_SIX, C_SIX_OPEN]:
		put.call(cell, [[H.SAND, ONE / 8, POWDER, -1], [H.AIR, ONE / 8, GAS, -1], [H.ASH, ONE / 8, POWDER, -1],
			[H.STEAM, ONE / 8, GAS, -1], [H.GRAVEL, ONE / 8, POWDER, -1], [H.IRON, ONE / 8 - (1 if cell == C_SIX_OPEN else 0), BODY, -1]])
	put.call(C_AFTER_SIX, [[H.SAND, ONE / 4, POWDER, -1], [H.AIR, 3 * ONE / 4, GAS, -1]])
	put.call(C_OVER, [[H.AIR, ONE, GAS, -1]])
	put.call(C_ROUTED, [[H.AIR, ONE, GAS, -1]])
	put.call(C_GIVE_AIR, [[H.AIR, ONE, GAS, -1]])
	put.call(C_GIVE_STEAM, [[H.STEAM, ONE, GAS, -1]])
	put.call(C_TAKER, [[H.SAND, ONE / 2, POWDER, -1]])
	put.call(C_QUANTUM, [[H.SAND, ONE / 2, POWDER, -1], [H.AIR, 1, GAS, -1]])
	put.call(C_UNDER, [[H.SAND, 7 * ONE / 8, POWDER, -1], [H.AIR, ONE / 8, GAS, -1]])
	put.call(C_BUBBLE_FIRST, [[H.AIR, ONE, GAS, -1]])
	put.call(C_ZERO, [[H.SAND, ONE / 2, POWDER, -1], [H.AIR, 0, GAS, -1]])
	put.call(C_LAST_ZERO, [[H.AIR, ONE / 2, GAS, -1], [H.SAND, ONE / 2, POWDER, -1], [H.STEAM, 0, GAS, -1]])
	put.call(C_BUBBLE, [[H.AIR, ONE, GAS, -1]])
	put.call(C_FLOOR, [[H.SAND, 7 * ONE / 8, POWDER, -1], [H.AIR, ONE / 8, GAS, -1]])
	for cell: int in [C_TWO, C_FOUR, C_FOUR_OPEN, C_NEXT]:
		put.call(cell, [[H.AIR, ONE, GAS, -1]])


static func _overflow_sums(r: BridgeReadback, cell: int) -> Array[int]:
	## The cell's overflow entries: [all of them, those not of KIND_GAS].
	var all := 0
	var liquid := 0
	for e: Dictionary in r.overflow:
		if int(e["cell"]) == cell:
			all += int(e["amount"])
			if int(e["kind"]) != K_GAS:
				liquid += int(e["amount"])
	return [all, liquid]


static func merge_room(r: BridgeReadback, cell: int) -> int:
	## The merge's room-taking sum of the cell: its merge slots of every
	## kind and its overflow entries.
	var sum := _overflow_sums(r, cell)[0]
	for k in range(LiquidConstants.MERGE_SLOTS):
		var at := cell * LiquidConstants.MERGE_SLOTS + k
		if r.slot_substance[at] != 0:
			sum += r.slot_amount[at]
	return sum


static func merge_liquid(r: BridgeReadback, cell: int) -> int:
	## The merge's liquid and sediment of the cell (cell_fill_liquid and
	## the overflow entries not of KIND_GAS).
	return r.cell_fill_liquid(cell) + _overflow_sums(r, cell)[1]


static func closes(w: CellWorld, r: BridgeReadback, cell: int) -> bool:
	## The closed rule on the merged content, read by the law functions:
	## never a sky cell; CellWorld.room less the merge's room-taking sum at
	## 0 or less, and the merge's liquid at LIQ_MIN_Q or above.
	if w.mask[cell] == CellWorld.MASK_SKY:
		return false
	return w.room(cell) - merge_room(r, cell) <= 0 and merge_liquid(r, cell) >= CellWorld.LIQ_MIN_Q


static func observed(t: CellTick, r: BridgeReadback) -> int:
	## The cells whose blob test the build's walk makes in its loop, read
	## off the state before the build (which its step 2 meets for these
	## cells: lay_cells leaves none of them liquid): with no overflow entry
	## in the readback, the cells of the list (every cell NAMED; no cell
	## outside it holds liquid) that hold a portion and are no wall; 0 with
	## one.
	if not r.overflow.is_empty():
		return 0
	var n := 0
	for cell in NAMED:
		if t.world.count[cell] != 0 and t.world.mask[cell] != CellWorld.MASK_WALL:
			n += 1
	return n


static func note(t: CellTick, n: int, seen: Dictionary) -> void:
	## The witnesses of step n, read off the state before its build (the
	## state the build's step 2 meets for the cells laid) and the readback
	## the stub hands at it, by the law functions: "blob closed with gas" (no
	## overflow entry: a cell no wall, holding gas, that closes); "blob not
	## closed" (no wall, not sky, holding gas, does not close); "blob no
	## gas" (a portion, no wall, no gas, closes); "blob overflow" (a cell
	## with an overflow entry, holding gas, that closes); "blob sky" (a sky
	## cell holding gas whose room less the merge's room-taking sum is 0 or
	## less and whose merge liquid is at LIQ_MIN_Q or above); and "blob
	## wall" (a wall holding gas whose slots' room-taking sum less the
	## merge's is 0 or less), "blob empty" (a cell with no portion), "blob
	## body" (a cell that closes, and would not without its body's
	## coverage), "blob dissolved" (a cell that does not close, and would
	## with its dissolved amount taking room), "blob six slots" (six
	## portions, closed), "blob gas slot of no amount" (a gas slot of
	## amount 0), "blob bubble" (a merge slot of KIND_GAS), "blob liquid's
	## floor" (closed, its merge liquid LIQ_MIN_Q itself), "blob one quantum"
	## and "blob one quantum overflow" (closed, holding gas 1, with no
	## overflow entry in the readback and with one), "blob under the floor"
	## (holding gas, its room less the merge's room-taking sum 0 or less,
	## its merge liquid LIQ_MIN_Q - 1: not closed), "blob bubble first" (not
	## closed, holding gas, its first merge slot a bubble and a later one
	## liquid), "blob two givers one exit" (C_TAKER, holding no gas, beside
	## C_GIVE_AIR and C_GIVE_STEAM, closed, holding air and steam).
	var w := t.world
	var r: BridgeReadback = (t.solver as StubLiquidSolver).laid[n]
	var over := not r.overflow.is_empty()
	for cell in NAMED:
		var held := w.count[cell]
		var wall := w.mask[cell] == CellWorld.MASK_WALL
		var sky := w.mask[cell] == CellWorld.MASK_SKY
		var gas := w.gas_quantity(cell)
		var shut := closes(w, r, cell)
		if not over and not wall and gas > 0 and shut:
			seen["blob closed with gas"] = true
		if not wall and not sky and gas > 0 and not shut:
			seen["blob not closed"] = true
		if held > 0 and not wall and gas == 0 and shut:
			seen["blob no gas"] = true
		if over and _overflow_sums(r, cell)[0] > 0 and gas > 0 and shut:
			seen["blob overflow"] = true
		if sky and gas > 0 and w.room(cell) - merge_room(r, cell) <= 0 and merge_liquid(r, cell) >= CellWorld.LIQ_MIN_Q:
			seen["blob sky"] = true
		var taken := 0
		var dissolved := 0
		var zero := false
		for s in range(held):
			var i := cell * CellWorld.SLOTS + s
			if w.is_room_taking(i):
				taken += w.amount[i]
			elif w.owner[i] != GAS:
				dissolved += w.amount[i]
			if w.owner[i] == GAS and w.amount[i] == 0:
				zero = true
		if wall and gas > 0 and maxi(0, ONE - taken) - merge_room(r, cell) <= 0 and merge_liquid(r, cell) >= CellWorld.LIQ_MIN_Q:
			seen["blob wall"] = true
		if held == 0 and not wall:
			seen["blob empty"] = true
		if shut and w.body_coverage(cell) > 0 and w.room(cell) + w.body_coverage(cell) - merge_room(r, cell) > 0:
			seen["blob body"] = true
		if not shut and dissolved > 0 and w.room(cell) - dissolved - merge_room(r, cell) <= 0:
			seen["blob dissolved"] = true
		if shut and held == CellWorld.SLOTS:
			seen["blob six slots"] = true
		if zero:
			seen["blob gas slot of no amount"] = true
		var at := cell * LiquidConstants.MERGE_SLOTS
		for k in range(LiquidConstants.MERGE_SLOTS):
			if r.slot_substance[at + k] != 0 and r.slot_kind[at + k] == K_GAS:
				seen["blob bubble"] = true
		if shut and merge_liquid(r, cell) == CellWorld.LIQ_MIN_Q:
			seen["blob liquid's floor"] = true
		if shut and gas == 1:
			seen["blob one quantum overflow" if over else "blob one quantum"] = true
		if (not shut and gas > 0 and w.room(cell) - merge_room(r, cell) <= 0
				and merge_liquid(r, cell) == CellWorld.LIQ_MIN_Q - 1):
			seen["blob under the floor"] = true
		if (not shut and gas > 0 and r.slot_substance[at] != 0 and r.slot_kind[at] == K_GAS
				and r.slot_substance[at + 1] != 0 and r.slot_kind[at + 1] != K_GAS):
			seen["blob bubble first"] = true
	if (w.gas_quantity(C_TAKER) == 0 and closes(w, r, C_GIVE_AIR) and closes(w, r, C_GIVE_STEAM)
			and H.gas_of(w, 3, 1, H.AIR) > 0 and H.gas_of(w, 5, 1, H.STEAM) > 0):
		seen["blob two givers one exit"] = true


## bridge_blob_tested_count's cells on its 8 by 8 ring world (BridgeWalks'
## count scene's five and three of its own): water ONE / 2 over air ONE
## in (2, 2), (5, 3) and (3, 5); water ONE over air ONE in (5, 5); water ONE
## / 2 in (2, 4), which holds sand dissolved in its air; water ONE / 2 in
## the ring's wall (0, 3), which holds air ONE / 4 laid by hand (a wall
## holding a portion, a state outside the design as C_WALL is, the header;
## it holds row 8-824 in bridge_blob_tested_count); water ONE
## / 2 in (4, 2), emptied of its air; water ONE / 4 in (3, 3), whose air is
## replaced by sand ONE / 2.
const COUNT_WALL := 3 * 8 + 0
const COUNT_EMPTY := 2 * 8 + 4
const COUNT_DRY := 3 * 8 + 3


static func count_scene(ref: bool) -> CellTick:
	## The scene of bridge_blob_tested_count: BridgeWalks.count_scene's ring
	## world, its five cells and its readback, with three cells more laid
	## and named (the constants above), each set at ambient for what it
	## holds; a second readback, the first's merge and one overflow entry,
	## water ONE / 2 in COUNT_WHOLE, handed at the second tick; the bridge a
	## ReferenceBridgeWalks when `ref`.
	var t := W.count_scene(false)
	var w := t.world
	var p := t.props
	w.add_portion(COUNT_WALL, H.AIR, ONE / 4, GAS)
	w.set_ambient(COUNT_WALL, p)
	for s in range(w.count[COUNT_EMPTY]):
		w.amount[COUNT_EMPTY * CellWorld.SLOTS + s] = 0
	w.compact(COUNT_EMPTY)
	w.set_ambient(COUNT_EMPTY, p)
	for s in range(w.count[COUNT_DRY]):
		w.amount[COUNT_DRY * CellWorld.SLOTS + s] = 0
	w.compact(COUNT_DRY)
	w.add_portion(COUNT_DRY, H.SAND, ONE / 2, POWDER)
	w.set_ambient(COUNT_DRY, p)
	var stub := t.solver as StubLiquidSolver
	var r: BridgeReadback = stub.laid[0]
	TestLiquidBridgeRest._lay(w, p, r, COUNT_WALL, H.WATER, K_LIQUID, ONE / 2)
	TestLiquidBridgeRest._lay(w, p, r, COUNT_EMPTY, H.WATER, K_LIQUID, ONE / 2)
	TestLiquidBridgeRest._lay(w, p, r, COUNT_DRY, H.WATER, K_LIQUID, ONE / 4)
	var second := TestLiquidBridgeRest._blank(w)
	for k in range(r.slot_substance.size()):
		second.slot_substance[k] = r.slot_substance[k]
		second.slot_kind[k] = r.slot_kind[k]
		second.slot_count[k] = r.slot_count[k]
		second.slot_amount[k] = r.slot_amount[k]
		second.slot_energy[k] = r.slot_energy[k]
	second.live = r.live + 1
	second.overflow = [{"cell": W.COUNT_WHOLE, "substance": H.WATER, "kind": K_LIQUID, "amount": ONE / 2,
		"energy": w.ambient_energy_of(ONE / 2, H.WATER, p)}]
	stub.laid.append(second)
	if ref:
		t.bridge = ReferenceBridgeWalks.new(w, p)
	return t
