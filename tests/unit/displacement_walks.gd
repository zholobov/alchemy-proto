class_name DisplacementWalks
extends RefCounted
## A test helper, not a suite (no test_ prefix): the cases, the recorder of
## the cells asked and the readers of the witnesses of
## displacement_run_is_the_reference_run (tests/unit/test_gas_displacement.gd),
## the differential of form F1's first half (GasDisplacement.run by arrays,
## GasDisplacement._neighbours_into) against ReferenceGasDisplacement.run,
## the law's round's-start text. Each case is a world built twice alike
## (world()), a blob (blob()) and an is_target (target()) that writes each
## cell it is asked, with its answer, into a list of its own; run_case runs
## the product's run or the reference's on its own world with its own
## sleeper (CellTestHelpers.awake), and differs() compares the two runs of a
## case: the two worlds and the two sleepers' marks
## (PassSpeedHelpers.worlds_differ), then the two lists of asked cells,
## entry for entry.
##
## The cases, on a 12 by 12 open world of air ONE at ambient (no wall
## unless said) but for "oblong" (10 by 13). Cell 0 of every world but the
## edge case's holds sand ONE / 2 as powder, steam ONE / 4 and air ONE / 4
## (lay_zero), so that a slot read without its cell's term reads words no
## blob cell holds. Every cell a case lays is away from row 0 and column 0
## but the edge case's.
## "line": the blob (3, 5) to (7, 5), walled above (row 4) and below (row
## 6) from x 2 to 8 and on its left at (2, 5), so its one exit is (8, 5):
## distances 0 at (7, 5) to 4 at (3, 5); (5, 5) holds air ONE, sand ONE / 4
## as powder and steam ONE / 8 (two gas portions and a slot of another
## owner between them), (3, 5) air ONE and steam 3.
## "block": the blob (4, 4) to (6, 6), nine cells listed by rows, walled on
## its left (column 3, rows 4 to 6) and below (row 7, columns 4 to 6), its
## exits the row above it and the column to its right: distance 0 for the
## top row and the right column (five cells), 1 for (4, 5), (5, 5) and
## (5, 6), 2 for (4, 6). (6, 4), the corner, has two exits, (6, 3) above
## and (7, 4) to its right, and holds air ONE + 21 and steam 1: with
## keep_pore_gas false what leaves is the whole of each, ONE + 21 odd and 1
## under a quantum a target; with true, keep = mul_div(R_MIN_Q, tau, C) =
## mul_div(52_428, ONE, ONE) = 52_428 (tau ONE at ambient, C the room ONE),
## leaves = ONE - 52_428 = 996_148, and the air's out = ((ONE + 21) *
## 996_148) >> 20 = 996_167, odd. (5, 4) holds air ONE at twice its
## ambient energy: tau = mul_div(e_amb, ONE, 2 * e_amb) is under ONE, so the
## pore's keep is formed from a tau and a C that are not ONE. (4, 6) holds
## six portions: air ONE / 2, sand, ash and gravel ONE / 16 each as powder,
## iron ONE / 16 as a body's coverage and steam ONE / 8 in its last slot;
## (5, 6), the cell after it, at distance 1, gives after it.
## "walled": the blob (3, 9), open on every side, and (8, 9) and (9, 9),
## walled in on every side but the one they share ((7, 9), (10, 9), (8, 8),
## (9, 8), (8, 10), (9, 10) walls): no path reaches the two.
## "twice": the blob (3, 2), (4, 2) and (4, 2) again; (4, 2) walled above,
## below and on its right ((4, 1), (4, 3), (5, 2)), so it stands at distance
## 1 behind (3, 2), whose exits are (3, 1), (3, 3) and (2, 2). Outside
## the design: neither caller lists a cell twice (the paint appends a cell
## to its blob only when the blob does not hold it, and the build's list
## is marked by _listed), laid for the brief's row on the membership of a
## cell listed twice.
## "edge": the blob (0, 0), (1, 1), (10, 10), (11, 11), (0, 6), (11, 6),
## (6, 0) and (6, 11): a cell on each side and in two corners and the cell
## one inside each corner, so that each of _neighbours_into's four bounds
## is met at the cell on the edge (false) and at the cell one inside it
## (true); no wall.
## "empty": no blob.
## "refuse": the blob (6, 7), (7, 7), (6, 8) and (7, 8), is_target refusing
## every cell with x under 6 (the exits on its left); sky cells, each
## holding air ONE, on each side of the blob: (7, 6) above (7, 7), (7, 9)
## below (7, 8), (5, 8) left of (6, 8) and (8, 8) right of (7, 8).
## "full": the blob (9, 3), holding sand ONE - R_MIN_Q as powder and air ONE
## / 2: its room is R_MIN_Q, so with keep_pore_gas true C = (R_MIN_Q * ONE)
## >> 20 = R_MIN_Q, keep = mul_div(R_MIN_Q, ONE, R_MIN_Q) = ONE and leaves
## = 0: the cell keeps everything.
## "fickle": the blob (9, 2), walled above, on its left and on its right
## ((9, 1), (8, 2), (10, 2)), is_target accepting a cell the first time it
## is asked and refusing it after: the distances' seeding finds (9, 2)'s
## exit (9, 3), and the flow, asking again, finds no downhill target. No
## predicate of the build or the paint answers so (the paint accepts every
## cell; the build's, not LiquidBridge._closes, reads the room-taking
## amounts and the merge, which the displacement's moves of gas do not
## change): a state outside the design, laid for the flow's test of an
## empty target list.
## "oblong": a 10 by 13 world (width under height), the blob (1, 1),
## (4, 9) and (4, 10): a cell whose row is at the width's figure and one
## below it, and (1, 1), cell 11, whose row read off the height (11 / 13)
## would be 0, not 1.
## "refused move": the blob (7, 9), air ONE, walled above, below and on its
## left ((7, 8), (7, 10), (6, 9)); its one exit (8, 9) holds six portions,
## none of them air as gas (sand, ash and gravel as powder, steam as gas,
## iron as a body's coverage, mercury as powder, ONE / 8 each), so
## CellWorld.move_amount finds no slot for the air and moves nothing.
## "quantum": the blob (7, 2), air 1 alone, walled above, below and on its
## left ((7, 1), (7, 3), (6, 2)); its one exit (8, 2) stands in chunk 1,
## the cell in chunk 0. With keep_pore_gas false out = 1 moves; with true
## out = (1 * 996_148) >> 20 = 0, the share 0: nothing moves and no chunk
## is marked.
## "meet": the blob (7, 10), (8, 11) and (8, 10), listed so; (8, 10) holds
## sand ONE / 2 as powder alone, (7, 10) air ONE / 2 alone, (8, 11) steam
## ONE / 2 alone; walls (6, 10), (7, 9), (7, 11), (8, 9) and (9, 11), so
## (8, 10)'s one exit is (9, 10): distance 0 at (8, 10), 1 at the two
## others, whose one downhill target is (8, 10). The flow takes (7, 10)
## before (8, 11) (blob order), so (8, 10) gains the air into its slot 1
## and the steam into its slot 2; with keep_pore_gas true it keeps a part
## of each in that order. Taken in the other order, the slots would stand
## the other way round.
## "detour": the blob (6, 4), (5, 5) and (6, 5), is_target refusing every
## cell with x under 6 (as "refuse"); walls (7, 5) and (6, 6). (6, 4)'s
## exits are (6, 3) and (7, 4): distance 0; (6, 5) touches no cell
## outside the blob (two walls): distance 1; (5, 5)'s neighbours outside the
## blob, (5, 4), (5, 6) and (4, 5), are refused: distance 2. (5, 4), a
## refused cell, touches (6, 4) at distance 0 and (5, 5) at 2: a walk that
## gave a distance to a cell outside the blob would give it 1, one less
## than (5, 5)'s, and the flow would take it for a target.
## "stale": the blob (3, 9), (2, 10), (3, 10), (4, 10) and (3, 11), listed
## ascending, walls (4, 9), (4, 11) and (5, 10); every cell an exit.
## (3, 9), (2, 10) and (3, 11) touch exits ((3, 8) and (2, 9); (2, 9),
## (1, 10) and (2, 11); (2, 11)): distance 0; (3, 10), its four neighbours
## the blob's: 1; (4, 10), its one open neighbour (3, 10): 2. The last
## cell whose neighbours _neighbours_into finds four of, in the seeding's
## walk, is (3, 10), whose fourth is (4, 10); every later call finds three
## or fewer ((4, 10) one, (3, 11) on the world's last row two), so the
## array's slot 3 holds (4, 10) when the walk from the frontier takes its
## first cell, (3, 9), which has three: a read of slot 3 there reads
## (4, 10), not yet reached.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const P := preload("res://tests/unit/pass_speed_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const GAS := CellWorld.OWNER_GAS
const POWDER := CellWorld.OWNER_POWDER
const SIZE := 12
const CASES: PackedStringArray = ["line", "block", "walled", "twice", "edge", "empty", "refuse", "full", "fickle", "oblong",
	"refused move", "quantum", "meet", "detour", "stale"]


static func _at(x: int, y: int, width: int = SIZE) -> int:
	return y * width + x


static func lay(w: CellWorld, p: CellProps, cell: int, slots: Array) -> void:
	## The cell's portions replaced by `slots`, each [substance, amount,
	## owner], in that order, and the cell set at ambient for what it holds.
	for s in range(w.count[cell]):
		w.amount[cell * CellWorld.SLOTS + s] = 0
	w.compact(cell)
	for slot: Array in slots:
		w.add_portion(cell, int(slot[0]), int(slot[1]), int(slot[2]))
	w.set_ambient(cell, p)


static func lay_zero(w: CellWorld, p: CellProps) -> void:
	## Cell 0: sand ONE / 2 as powder, steam ONE / 4 and air ONE / 4.
	lay(w, p, 0, [[H.SAND, ONE / 2, POWDER], [H.STEAM, ONE / 4, GAS], [H.AIR, ONE / 4, GAS]])


static func walls(w: CellWorld, p: CellProps, cells: Array) -> void:
	## Iron walls in the given cells, emptied and set at ambient.
	for cell: int in cells:
		for s in range(w.count[cell]):
			w.amount[cell * CellWorld.SLOTS + s] = 0
		w.compact(cell)
		w.mask[cell] = CellWorld.MASK_WALL
		w.wall_substance[cell] = H.IRON
		w.set_ambient(cell, p)


static func world(case_name: String, p: CellProps) -> CellWorld:
	## The case's world (the header).
	var width := 10 if case_name == "oblong" else SIZE
	var height := 13 if case_name == "oblong" else SIZE
	var w := CellWorld.new(width, height)
	H.fill_air(w, p)
	if case_name != "edge":
		lay_zero(w, p)
	match case_name:
		"line":
			var cells: Array = [_at(2, 5)]
			for x in range(2, 9):
				cells.append_array([_at(x, 4), _at(x, 6)])
			walls(w, p, cells)
			lay(w, p, _at(5, 5), [[H.AIR, ONE, GAS], [H.SAND, ONE / 4, POWDER], [H.STEAM, ONE / 8, GAS]])
			lay(w, p, _at(3, 5), [[H.AIR, ONE, GAS], [H.STEAM, 3, GAS]])
		"block":
			walls(w, p, [_at(3, 4), _at(3, 5), _at(3, 6), _at(4, 7), _at(5, 7), _at(6, 7)])
			lay(w, p, _at(6, 4), [[H.AIR, ONE + 21, GAS], [H.STEAM, 1, GAS]])
			w.energy[_at(5, 4)] *= 2
			lay(w, p, _at(4, 6), [[H.AIR, ONE / 2, GAS], [H.SAND, ONE / 16, POWDER], [H.ASH, ONE / 16, POWDER],
				[H.GRAVEL, ONE / 16, POWDER], [H.IRON, ONE / 16, CellWorld.OWNER_BODY_BASE], [H.STEAM, ONE / 8, GAS]])
		"walled":
			walls(w, p, [_at(7, 9), _at(10, 9), _at(8, 8), _at(9, 8), _at(8, 10), _at(9, 10)])
		"twice":
			walls(w, p, [_at(4, 1), _at(4, 3), _at(5, 2)])
		"full":
			lay(w, p, _at(9, 3), [[H.SAND, ONE - CellWorld.R_MIN_Q, POWDER], [H.AIR, ONE / 2, GAS]])
		"fickle":
			walls(w, p, [_at(9, 1), _at(8, 2), _at(10, 2)])
		"refuse":
			for cell: int in [_at(7, 6), _at(7, 9), _at(5, 8), _at(8, 8)]:
				w.mask[cell] = CellWorld.MASK_SKY
		"refused move":
			walls(w, p, [_at(7, 8), _at(7, 10), _at(6, 9)])
			lay(w, p, _at(8, 9), [[H.SAND, ONE / 8, POWDER], [H.ASH, ONE / 8, POWDER], [H.GRAVEL, ONE / 8, POWDER],
				[H.STEAM, ONE / 8, GAS], [H.IRON, ONE / 8, CellWorld.OWNER_BODY_BASE], [H.MERCURY, ONE / 8, POWDER]])
		"quantum":
			walls(w, p, [_at(7, 1), _at(7, 3), _at(6, 2)])
			lay(w, p, _at(7, 2), [[H.AIR, 1, GAS]])
		"detour":
			walls(w, p, [_at(7, 5), _at(6, 6)])
		"stale":
			walls(w, p, [_at(4, 9), _at(4, 11), _at(5, 10)])
		"meet":
			walls(w, p, [_at(6, 10), _at(7, 9), _at(7, 11), _at(8, 9), _at(9, 11)])
			lay(w, p, _at(8, 10), [[H.SAND, ONE / 2, POWDER]])
			lay(w, p, _at(7, 10), [[H.AIR, ONE / 2, GAS]])
			lay(w, p, _at(8, 11), [[H.STEAM, ONE / 2, GAS]])
	return w


static func blob(case_name: String) -> PackedInt32Array:
	## The case's blob (the header).
	match case_name:
		"line":
			return PackedInt32Array([_at(3, 5), _at(4, 5), _at(5, 5), _at(6, 5), _at(7, 5)])
		"block":
			var cells := PackedInt32Array()
			for y in range(4, 7):
				for x in range(4, 7):
					cells.append(_at(x, y))
			return cells
		"walled":
			return PackedInt32Array([_at(3, 9), _at(8, 9), _at(9, 9)])
		"twice":
			return PackedInt32Array([_at(3, 2), _at(4, 2), _at(4, 2)])
		"edge":
			return PackedInt32Array([_at(0, 0), _at(1, 1), _at(10, 10), _at(11, 11), _at(0, 6), _at(11, 6), _at(6, 0), _at(6, 11)])
		"refuse":
			return PackedInt32Array([_at(6, 7), _at(7, 7), _at(6, 8), _at(7, 8)])
		"full":
			return PackedInt32Array([_at(9, 3)])
		"fickle":
			return PackedInt32Array([_at(9, 2)])
		"oblong":
			return PackedInt32Array([_at(1, 1, 10), _at(4, 9, 10), _at(4, 10, 10)])
		"refused move":
			return PackedInt32Array([_at(7, 9)])
		"quantum":
			return PackedInt32Array([_at(7, 2)])
		"meet":
			return PackedInt32Array([_at(7, 10), _at(8, 11), _at(8, 10)])
		"detour":
			return PackedInt32Array([_at(6, 4), _at(5, 5), _at(6, 5)])
		"stale":
			return PackedInt32Array([_at(3, 9), _at(2, 10), _at(3, 10), _at(4, 10), _at(3, 11)])
	return PackedInt32Array()


static func target(case_name: String, width: int, asked: Array[int], answers: Array[int]) -> Callable:
	## The case's is_target, writing each cell it is asked into `asked` and
	## its answer (1 or 0) into `answers`: "refuse" and "detour" refuse
	## every cell with x under 6, "fickle" accepts a cell the first time it is asked and
	## refuses it after, every other case accepts every cell.
	return func(cell: int) -> bool:
		var yes := true
		if case_name == "refuse" or case_name == "detour":
			yes = cell % width >= 6
		elif case_name == "fickle":
			yes = not asked.has(cell)
		asked.append(cell)
		answers.append(1 if yes else 0)
		return yes


static func run_case(case_name: String, keep: bool, ref: bool, listed: PackedInt32Array = PackedInt32Array()) -> Dictionary:
	## The case run once on its own world, props and sleeper: the
	## reference's run when `ref`, else the product's; the blob `listed`
	## when given, else the case's. Returns {world, sleep, asked, answers}.
	var p := H.make_props()
	var w := world(case_name, p)
	var sleep := H.awake(w)
	var asked: Array[int] = []
	var answers: Array[int] = []
	var cells := listed if not listed.is_empty() else blob(case_name)
	var is_target := target(case_name, w.width, asked, answers)
	if ref:
		ReferenceGasDisplacement.run(w, p, sleep, cells, keep, is_target)
	else:
		GasDisplacement.run(w, p, sleep, cells, keep, is_target)
	return {"world": w, "sleep": sleep, "asked": asked, "answers": answers}


static func differs(a: Dictionary, b: Dictionary) -> String:
	## "" when the two runs of a case left the same worlds, the same marks
	## and asked the same cells with the same answers, entry for entry;
	## else the first that differs.
	var what := P.worlds_differ(a["world"], b["world"], a["sleep"], b["sleep"])
	if what != "":
		return what
	if a["asked"] != b["asked"]:
		return "asked %s against %s" % [str(a["asked"]), str(b["asked"])]
	if a["answers"] != b["answers"]:
		return "answers %s against %s" % [str(a["answers"]), str(b["answers"])]
	return ""


static func gas(w: CellWorld, cell: int) -> int:
	return w.gas_quantity(cell)


static func distances(case_name: String, w: CellWorld) -> Dictionary:
	## The exit distance of each cell of the case's blob read off the world
	## before a run, by the law's words (an exit: a 4-neighbour in bounds,
	## no wall, outside the blob and accepted by the case's predicate as it
	## answers a first ask), -1 where no path reaches: {cell: distance}.
	var cells := blob(case_name)
	var dist := {}
	var frontier: Array[int] = []
	for cell in cells:
		for nb in _open(w, cell):
			if not cells.has(nb) and ((case_name != "refuse" and case_name != "detour") or nb % w.width >= 6):
				dist[cell] = 0
				frontier.append(cell)
				break
	var head := 0
	while head < frontier.size():
		var cell := frontier[head]
		head += 1
		for nb in _open(w, cell):
			if cells.has(nb) and not dist.has(nb):
				dist[nb] = int(dist[cell]) + 1
				frontier.append(nb)
	for cell in cells:
		if not dist.has(cell):
			dist[cell] = -1
	return dist


static func _open(w: CellWorld, cell: int) -> Array[int]:
	## The cell's in-bounds 4-neighbours that are no wall, up, down, left,
	## right.
	var out: Array[int] = []
	var x := w.cell_x(cell)
	var y := w.cell_y(cell)
	for d: Array in [[0, -1], [0, 1], [-1, 0], [1, 0]]:
		var nx: int = x + int(d[0])
		var ny: int = y + int(d[1])
		if w.in_bounds(nx, ny) and w.mask[w.idx(nx, ny)] != CellWorld.MASK_WALL:
			out.append(w.idx(nx, ny))
	return out


static func note(case_name: String, keep: bool, ran: Dictionary, seen: Dictionary) -> void:
	## The witnesses of the reference's run `ran` of the case, read off its
	## world against the case's world before the run (world()), by the law
	## functions (the header and WITNESSES in the suite).
	var p := H.make_props()
	var before := world(case_name, p)
	var w: CellWorld = ran["world"]
	var cells := blob(case_name)
	var dist := distances(case_name, before)
	var asked: Array[int] = ran["asked"]
	var answers: Array[int] = ran["answers"]
	match case_name:
		"line":
			for cell in cells:
				var d: int = dist[cell]
				if not keep and d >= 0 and gas(before, cell) > 0 and gas(w, cell) == 0:
					seen["line distance %d" % d] = true
		"block":
			var at_d := {}
			for cell in cells:
				var d: int = dist[cell]
				at_d[d] = int(at_d.get(d, 0)) + 1
			for d: int in at_d:
				if d >= 0 and int(at_d[d]) >= 2:
					seen["block several at a distance"] = true
			# (6, 4)'s two exits, (6, 3) above (the first) and (7, 4), each
			# fed by it alone; its air and its steam.
			var corner := _at(6, 4)
			var up_gain := gas(w, _at(6, 3)) - gas(before, _at(6, 3))
			var right_gain := gas(w, _at(7, 4)) - gas(before, _at(7, 4))
			var air := H.gas_of(before, 6, 4, H.AIR)
			if not keep and air % 2 == 1 and up_gain == right_gain + 1 + 1 and gas(w, corner) == 0:
				seen["block remainder with the first target"] = true
			var leaves := ONE - FixedMath.mul_div(CellWorld.R_MIN_Q, GasField.tau_of(before, corner, p), GasField.capacity_of(before, corner, p))
			var out := (air * leaves) >> FixedMath.FRAC_SHIFT
			if keep and out % 2 == 1 and up_gain == right_gain and H.gas_of(w, 6, 4, H.AIR) == air - out + 1:
				seen["block remainder with the giver"] = true
			var hot := _at(5, 4)
			if keep and GasField.tau_of(before, hot, p) != ONE and gas(w, hot) < gas(before, hot):
				seen["block hot cell"] = true
			var six := _at(4, 6)
			var last := six * CellWorld.SLOTS + CellWorld.SLOTS - 1
			if before.count[six] == CellWorld.SLOTS and before.owner[last] == GAS and gas(w, six) < gas(before, six):
				seen["block six slots"] = true
		"walled":
			for cell in cells:
				if int(dist[cell]) == -1 and gas(w, cell) == gas(before, cell) and gas(w, cell) > 0:
					seen["walled unreached"] = true
			for cell in cells:
				var x := before.cell_x(cell)
				var y := before.cell_y(cell)
				for side: Array in [["up", 0, -1], ["down", 0, 1], ["left", -1, 0], ["right", 1, 0]]:
					var nx: int = x + int(side[1])
					var ny: int = y + int(side[2])
					if before.in_bounds(nx, ny) and before.mask[before.idx(nx, ny)] == CellWorld.MASK_WALL:
						seen["wall %s" % side[0]] = true
		"twice":
			var once := run_case(case_name, keep, true, PackedInt32Array([_at(3, 2), _at(4, 2)]))
			var cell := _at(4, 2)
			if keep and int(dist[cell]) == 1 and gas(w, cell) < gas(once["world"], cell):
				seen["twice taken twice"] = true
		"edge":
			for cell in cells:
				var x := before.cell_x(cell)
				var y := before.cell_y(cell)
				if y == 0:
					seen["edge top row"] = true
				if y == 1:
					seen["edge second row"] = true
				if y == before.height - 1:
					seen["edge bottom row"] = true
				if y == before.height - 2:
					seen["edge row above the bottom"] = true
				if x == 0:
					seen["edge first column"] = true
				if x == 1:
					seen["edge second column"] = true
				if x == before.width - 1:
					seen["edge last column"] = true
				if x == before.width - 2:
					seen["edge column before the last"] = true
		"empty":
			if cells.is_empty() and asked.is_empty() and w.state_hash() == before.state_hash():
				seen["empty blob"] = true
		"refuse":
			if answers.has(0) and answers.has(1):
				seen["refused exit"] = true
			var all_sky := true
			for cell: int in [_at(7, 6), _at(7, 9), _at(5, 8), _at(8, 8)]:
				all_sky = all_sky and asked.has(cell) and before.mask[cell] == CellWorld.MASK_SKY
			if all_sky:
				seen["sky neighbour"] = true
		"full":
			var cell := _at(9, 3)
			if keep and before.room(cell) == CellWorld.R_MIN_Q and gas(w, cell) == gas(before, cell):
				seen["full keeps all"] = true
		"fickle":
			var cell := _at(9, 2)
			if int(dist[cell]) == 0 and gas(w, cell) == gas(before, cell) and asked.count(_at(9, 3)) == 2:
				seen["fickle no target"] = true
		"oblong":
			if w.width < w.height and asked.has(_at(4, 11, 10)):
				seen["oblong"] = true
			if asked.has(_at(1, 0, 10)):
				seen["oblong second row"] = true
		"refused move":
			var cell := _at(7, 9)
			if asked.has(_at(8, 9)) and before.count[_at(8, 9)] == CellWorld.SLOTS and gas(w, cell) == gas(before, cell):
				seen["refused move"] = true
		"quantum":
			var cell := _at(7, 2)
			var sleep: ChunkSleep = ran["sleep"]
			if keep and gas(w, cell) == 1 and sleep.changed.count(1) == 0:
				seen["quantum kept"] = true
		"meet":
			var i := _at(8, 10) * CellWorld.SLOTS
			if (keep and int(dist[_at(7, 10)]) == 1 and int(dist[_at(8, 11)]) == 1 and w.count[_at(8, 10)] == 3
					and w.substance[i + 1] == H.AIR and w.substance[i + 2] == H.STEAM):
				seen["meet slot order"] = true
		"detour":
			var at := asked.find(_at(5, 4))
			if (int(dist[_at(5, 5)]) == 2 and at >= 0 and answers[at] == 0
					and gas(w, _at(5, 4)) == gas(before, _at(5, 4)) and gas(w, _at(5, 5)) < gas(before, _at(5, 5))):
				seen["detour refused neighbour"] = true
		"stale":
			var deep := _at(4, 10)
			if not keep and int(dist[deep]) == 2 and gas(before, deep) > 0 and gas(w, deep) == 0:
				seen["stale deep cell"] = true
