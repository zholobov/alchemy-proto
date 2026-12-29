class_name GasFieldWalks
extends RefCounted
## A test helper, not a suite (no test_ prefix): the scenes, the observer,
## the witness readers and the comparisons of the two differentials of the
## gas field's walks (round 2: form F6, GasField.rebuild_bodies, and form
## F7, GasField.refresh_touched, each against ReferenceGasField's
## round's-start text), gas_field_rebuild_is_the_reference_rebuild and
## gas_field_refresh_touched_is_the_reference in
## tests/unit/test_gas_field.gd, whose comments say what each scene lays
## and why.
##
## rebuild_differential() lays WORLD_1 and gives it to three fields: the
## product GasField and a ReferenceGasField, each by refresh_all, and an
## observer's GasField, refreshed cell by cell with refresh_cell and
## rebuilt by observed_rebuild, which repeats ReferenceGasField's
## rebuild_bodies statement for statement (its _scan_neighbour written out
## at each of the four calls) and flags, on the state each step meets, the
## witnesses below. Then WORLD_1's cells WALLED are made walls, each
## field refreshes them with refresh_cell and rebuilds again; then WORLD_2
## is laid with its cell 0 a wall and given to three new fields as WORLD_1
## was, and its cell 0 is laid back as the map has it (free), each field
## refreshes it with refresh_cell and rebuilds again (the first body's
## first cell, body_cells[0], then 2 and then 0: a write of it that
## passed cell 0 by would leave the 2, where a new field's 0 would hide
## it). After every
## rebuild (_compare): the product against the reference and the reference
## against its observer by PassSpeedHelpers.fields_differ (every per-cell
## cache and every body array: body_of, sky_adjacent, body_cells,
## body_start, body_size, body_touches_sky, body_count), kinds_changed
## false in all three, and the product's flood_cells against the cells the
## observer took from its stack.
##
## refresh_differential() lays refresh_world (the world of
## gas_field_refresh_list_is_refresh_cell) for a GasField and a
## ReferenceGasField, each refreshed whole, changes seven cells of it,
## touches the same cells in the same order on both and runs
## refresh_touched on both; see the function.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const P := preload("res://tests/unit/pass_speed_helpers.gd")
const ONE := FixedMath.FRAC_ONE

## The sides in the scans' order; a witness of a side is its base plus the
## side.
const RIGHT := 0
const DOWN := 1
const LEFT := 2
const UP := 3
const SIDE_NAMES: PackedStringArray = ["right", "down", "left", "up"]

## The rebuild's witnesses (COUNT of them).
## A popped cell whose one in-grid sky neighbour is on the side, so that
## its scan there alone flags it sky-adjacent.
const SKY_ALONE := 0
## The same for the cell that the side's bound tightened by one passes
## by: right, x = width - 2; down, the cell cell_count - 1 - width; left,
## x = 1; up, the cell width.
const SKY_ALONE_IN := 4
## A popped cell on the side's edge whose read under the side's bound
## loosened by one changes a result: right, x = width - 1, the cell + 1;
## left, x = 0, the cell - 1; up, the cell width - 1, the cell - width
## (-1, which GDScript reads as the last cell): the read cell sky while the
## popped cell has no sky neighbour, or free, unlabelled at the pop and of
## another body in the result. Down, the cell cell_count - width, whose
## cell + width is cell_count, past the arrays.
const OUT := 8
## A popped cell of row 0 whose read under the up bound dropped (cell -
## width + cell_count) changes a result as OUT's do; a popped cell of the
## last row, whose read under the down bound dropped is past the arrays.
const DROP_UP := 12
const DROP_DOWN := 13
## A scan on the side that joins a free unlabelled neighbour to the body
## and the stack.
const JOIN := 14
## A scan on the side that meets a free neighbour already of this body.
const ALREADY := 18
## A scan on the side that meets a wall (+0), a pile (+1) or a closed cell
## (+2): KIND + 3 * side + that.
const KIND := 22
## A push that leaves the stack holding two cells or more.
const DEEP := 34
## The seed loop passing a cell by for its kind; for its label.
const SEED_NOT_FREE := 35
const SEED_LABELLED := 36
## Cell 0 the seed of a body of one cell; the last cell a seed.
const SEED_ZERO_ALONE := 37
const SEED_LAST := 38
## A body of index above 0 that touches the sky; a body that does not
## touch it; a body of one cell.
const LATER_SKY := 39
const SEALED := 40
const SINGLE := 41
## A rebuild after which a cell sky-adjacent before it is not; a body
## index whose body touched the sky before it and does not after it.
const STALE_SKY := 42
const STALE_TOUCH := 43
const COUNT := 44

## The refresh's witnesses (R_COUNT of them).
## A listed cell of each kind, the kind's code added: free, pile, closed,
## wall, sky.
const R_KIND := 0
## A cell touched twice and listed once.
const R_TWICE := 5
## A listed cell whose kind the refresh changed (kinds_changed raised).
const R_KIND_CHANGE := 6
## Every listed cell's caches moved by the refresh (at least one of kind,
## tau, capacity, quantity, density, perm, sole), the last one's included.
const R_STALE := 7
## A cell changed in the world and not touched, its caches unmoved.
const R_UNTOUCHED := 8
## The same cells touched again in the same tick, listed again.
const R_RELIST := 9
const R_COUNT := 10

## The rebuild's first world, 20 by 13 (legend: ~ sky holding air ONE, .
## air ONE, # an iron wall, p sand ONE, a pile, c water ONE, a closed
## cell). Body 0 (A) is rows 1 to 4 below the sky row, body 1 (B) rows 7
## to 12, body 2 (C) the cell (19, 11) alone.
const WORLD_1: PackedStringArray = [
	"~~~~~~~~~~~~~~~~~~~~",
	"....................",
	"###.p.....c...#....~",
	"##.....~............",
	"~...................",
	"~###################",
	"###################~",
	"..#......p.........#",
	"#.#.###########.##.#",
	"#...#.....c.....#..#",
	"###.#.####.#.#..#.##",
	"#...#...#..#.#....#.",
	"......p...........#~",
]
## The cells of WORLD_1 made walls for its second rebuild: (15..19, 2),
## (14, 3) and (14, 4).
const WALLED: PackedInt32Array = [55, 56, 57, 58, 59, 74, 94]
## The rebuild's second world, 11 by 5: body 0 the cell (0, 0) alone, body
## 1 the cells between, body 2 the last cell (10, 4) alone.
const WORLD_2: PackedStringArray = [
	".#.........",
	"#..c..p...#",
	"#.###.#..##",
	"#...#....##",
	"##########.",
]
## The refresh's touches, in order, and the list they make.
const TOUCHES: PackedInt32Array = [9, 1, 11, 9, 0, 3, 2, 1, 6]
const LISTED: PackedInt32Array = [9, 1, 11, 0, 3, 2, 6]
## The refresh's cell changed in the world and never touched.
const UNTOUCHED := 12


static func map_world(rows: PackedStringArray, p: CellProps) -> CellWorld:
	## The world a map lays (the legend at WORLD_1), every cell's energy then
	## set to ambient for what it holds.
	var w := CellWorld.new(rows[0].length(), rows.size())
	for y in range(w.height):
		for x in range(w.width):
			var c := w.idx(x, y)
			var ch := rows[y][x]
			if ch == "#":
				w.mask[c] = CellWorld.MASK_WALL
				w.wall_substance[c] = H.IRON
			elif ch == "~":
				w.mask[c] = CellWorld.MASK_SKY
				w.add_portion(c, H.AIR, ONE, CellWorld.OWNER_GAS)
			elif ch == ".":
				w.add_portion(c, H.AIR, ONE, CellWorld.OWNER_GAS)
			elif ch == "p":
				w.add_portion(c, H.SAND, ONE, CellWorld.OWNER_POWDER)
			else:
				w.add_portion(c, H.WATER, ONE, CellWorld.OWNER_LIQUID)
	w.reset_energy_ambient(p)
	return w


static func new_record(count: int) -> Dictionary:
	## A record of witnesses: one flag each, where each was first seen.
	var seen := PackedInt32Array()
	seen.resize(count)
	seen.fill(0)
	var where := PackedStringArray()
	where.resize(count)
	return {"seen": seen, "where": where, "at": ""}


static func _see(rec: Dictionary, k: int, w: CellWorld, c: int) -> void:
	## Flags witness k seen, noting where first.
	var seen: PackedInt32Array = rec["seen"]
	if seen[k] == 0:
		seen[k] = 1
		var where: PackedStringArray = rec["where"]
		where[k] = "%s (%d, %d)" % [rec["at"], w.cell_x(c), w.cell_y(c)]


static func ones(count: int) -> PackedInt32Array:
	## count flags of 1, the list every witness record is asserted equal to.
	var out := PackedInt32Array()
	out.resize(count)
	out.fill(1)
	return out


static func _neighbour(w: CellWorld, c: int, side: int) -> int:
	## The in-bounds 4-neighbour of c on the side, -1 when it is off the
	## grid.
	var x := c % w.width
	if side == RIGHT:
		return c + 1 if x + 1 < w.width else -1
	if side == DOWN:
		return c + w.width if c + w.width < w.cell_count else -1
	if side == LEFT:
		return c - 1 if x > 0 else -1
	return c - w.width if c >= w.width else -1


static func _sky_sides(f: GasField, w: CellWorld, c: int) -> PackedInt32Array:
	## The sides of c whose in-grid neighbour is of kind sky.
	var out := PackedInt32Array()
	for side in range(4):
		var n := _neighbour(w, c, side)
		if n >= 0 and f.kind[n] == GasField.KIND_SKY:
			out.append(side)
	return out


static func _alone(f: GasField, w: CellWorld, c: int) -> bool:
	## Whether no in-grid neighbour of c is of kind free.
	for side in range(4):
		var n := _neighbour(w, c, side)
		if n >= 0 and f.kind[n] == GasField.KIND_FREE:
			return false
	return true


static func _pop_witnesses(f: GasField, w: CellWorld, cell: int, rec: Dictionary, outs: Array) -> void:
	## The witnesses a popped cell shows before its scans: SKY_ALONE and
	## SKY_ALONE_IN, OUT, DROP_UP and DROP_DOWN (a free read is put in outs
	## as [witness, cell, read], to be flagged behind the flood when the
	## read cell is then of another body).
	var n := f.cell_count
	var width := w.width
	var x := cell % width
	var skies := _sky_sides(f, w, cell)
	if skies.size() == 1:
		var side := skies[0]
		_see(rec, SKY_ALONE + side, w, cell)
		if ((side == RIGHT and x == width - 2) or (side == DOWN and cell == n - 1 - width)
				or (side == LEFT and x == 1) or (side == UP and cell == width)):
			_see(rec, SKY_ALONE_IN + side, w, cell)
	var reads: Array = []
	if x == width - 1 and cell + 1 < n:
		reads.append([OUT + RIGHT, cell + 1])
	if x == 0:
		reads.append([OUT + LEFT, cell - 1 + n if cell == 0 else cell - 1])
	if cell == width - 1:
		reads.append([OUT + UP, cell - width + n])
	if cell < width:
		reads.append([DROP_UP, cell - width + n])
	for read: Array in reads:
		var k: int = read[0]
		var r: int = read[1]
		if f.kind[r] == GasField.KIND_SKY and skies.size() == 0:
			_see(rec, k, w, cell)
		elif f.kind[r] == GasField.KIND_FREE and f.body_of[r] == -1:
			outs.append([k, cell, r])
	if cell == n - width:
		_see(rec, OUT + DOWN, w, cell)
	if cell >= n - width:
		_see(rec, DROP_DOWN, w, cell)


static func _scan(f: GasField, w: CellWorld, cell: int, n: int, b: int, stack: PackedInt32Array, side: int,
		rec: Dictionary) -> void:
	## ReferenceGasField._scan_neighbour's statements, the witnesses of the
	## scan flagged on the state it meets (KIND, JOIN, ALREADY, DEEP).
	var k := f.kind[n]
	if k == GasField.KIND_WALL:
		_see(rec, KIND + 3 * side, w, cell)
	elif k == GasField.KIND_PILE:
		_see(rec, KIND + 3 * side + 1, w, cell)
	elif k == GasField.KIND_CLOSED:
		_see(rec, KIND + 3 * side + 2, w, cell)
	elif k == GasField.KIND_FREE and f.body_of[n] != -1:
		_see(rec, ALREADY + side, w, cell)
	if k == GasField.KIND_SKY:
		f.sky_adjacent[cell] = 1
	elif k == GasField.KIND_FREE and f.body_of[n] == -1:
		f.body_of[n] = b
		stack.push_back(n)
		_see(rec, JOIN + side, w, cell)
		if stack.size() >= 2:
			_see(rec, DEEP, w, cell)


static func observed_rebuild(f: GasField, w: CellWorld, rec: Dictionary) -> int:
	## ReferenceGasField.rebuild_bodies' statements on f, with
	## _scan_neighbour's written out (_scan) and the witnesses flagged on
	## the state each step meets (_pop_witnesses before a popped cell's
	## scans; the seeds' in the seed loop; behind the flood the free reads
	## of OUT and DROP_UP whose cell is then of another body; behind the
	## counting pass LATER_SKY, SEALED, SINGLE, and STALE_SKY and
	## STALE_TOUCH against the arrays f held before). Returns the cells
	## taken from the stack.
	var old_sky := f.sky_adjacent.duplicate()
	var old_touch := f.body_touches_sky.duplicate()
	var old_count := f.body_count
	var width := w.width
	var outs: Array = []
	var pops := 0
	f.body_of.fill(-1)
	f.sky_adjacent.fill(0)
	f.body_count = 0
	var stack := PackedInt32Array()
	for origin in range(f.cell_count):
		if f.kind[origin] != GasField.KIND_FREE or f.body_of[origin] != -1:
			_see(rec, SEED_NOT_FREE if f.kind[origin] != GasField.KIND_FREE else SEED_LABELLED, w, origin)
			continue
		if origin == 0 and _alone(f, w, origin):
			_see(rec, SEED_ZERO_ALONE, w, origin)
		if origin == f.cell_count - 1:
			_see(rec, SEED_LAST, w, origin)
		var b := f.body_count
		f.body_count += 1
		f.body_of[origin] = b
		stack.push_back(origin)
		while not stack.is_empty():
			var cell: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			pops += 1
			_pop_witnesses(f, w, cell, rec, outs)
			var x := cell % width
			if x + 1 < width:
				_scan(f, w, cell, cell + 1, b, stack, RIGHT, rec)
			if cell + width < f.cell_count:
				_scan(f, w, cell, cell + width, b, stack, DOWN, rec)
			if x > 0:
				_scan(f, w, cell, cell - 1, b, stack, LEFT, rec)
			if cell >= width:
				_scan(f, w, cell, cell - width, b, stack, UP, rec)
	for o: Array in outs:
		var o_k: int = o[0]
		var o_cell: int = o[1]
		var o_read: int = o[2]
		if f.body_of[o_read] != f.body_of[o_cell]:
			_see(rec, o_k, w, o_cell)
	f.body_start.resize(f.body_count)
	f.body_size.resize(f.body_count)
	f.body_size.fill(0)
	f.body_touches_sky.resize(f.body_count)
	f.body_touches_sky.fill(0)
	for cell in range(f.cell_count):
		var b := f.body_of[cell]
		if b < 0:
			continue
		f.body_size[b] += 1
		if f.sky_adjacent[cell] == 1:
			f.body_touches_sky[b] = 1
	var offset := 0
	for b in range(f.body_count):
		f.body_start[b] = offset
		offset += f.body_size[b]
	f.body_cells.resize(offset)
	var cursor := f.body_start.duplicate()
	for cell in range(f.cell_count):
		var b := f.body_of[cell]
		if b >= 0:
			f.body_cells[cursor[b]] = cell
			cursor[b] += 1
	f.kinds_changed = false
	for b in range(f.body_count):
		var first := f.body_cells[f.body_start[b]]
		if f.body_touches_sky[b] == 1 and b > 0:
			_see(rec, LATER_SKY, w, first)
		if f.body_touches_sky[b] == 0:
			_see(rec, SEALED, w, first)
		if f.body_size[b] == 1:
			_see(rec, SINGLE, w, first)
		if b < old_count and old_touch[b] == 1 and f.body_touches_sky[b] == 0:
			_see(rec, STALE_TOUCH, w, first)
	for cell in range(old_sky.size()):
		if old_sky[cell] == 1 and f.sky_adjacent[cell] == 0:
			_see(rec, STALE_SKY, w, cell)
	return pops


static func _three(w: CellWorld, p: CellProps, rec: Dictionary) -> Array:
	## The product GasField and a ReferenceGasField, each refreshed whole by
	## refresh_all, and the observer's GasField, refreshed cell by cell and
	## rebuilt by observed_rebuild: [product, reference, observer, the
	## observer's cells taken from its stack].
	var fp := GasField.new(w)
	fp.refresh_all(w, p)
	var fr := ReferenceGasField.new(w)
	fr.refresh_all(w, p)
	var fo := GasField.new(w)
	for cell in range(w.cell_count):
		fo.refresh_cell(w, p, cell)
	var pops := observed_rebuild(fo, w, rec)
	return [fp, fr, fo, pops]


static func _compare(out: Dictionary, three: Array, at: String) -> void:
	## Behind a rebuild of the three fields: the product against the
	## reference and the reference against its observer (fields_differ),
	## kinds_changed false in each, and the product's flood_cells against
	## the observer's cells taken from its stack; the first difference into
	## out["diff"], and the observer's count and the product's and the
	## reference's flood_cells appended to out's lists.
	var fp: GasField = three[0]
	var fr: GasField = three[1]
	var fo: GasField = three[2]
	var pops: int = three[3]
	var what := P.fields_differ(fp, fr)
	if what != "":
		what = "the product against the reference: " + what
	elif P.fields_differ(fr, fo) != "":
		what = "the reference against its observer: " + P.fields_differ(fr, fo)
	elif fp.kinds_changed or fr.kinds_changed or fo.kinds_changed:
		what = "kinds_changed %s / %s / %s" % [str(fp.kinds_changed), str(fr.kinds_changed), str(fo.kinds_changed)]
	elif fp.flood_cells != pops:
		what = "the product's flood_cells %d against the observer's %d" % [fp.flood_cells, pops]
	if what != "" and out["diff"] == "":
		out["diff"] = "%s: %s" % [at, what]
	var pops_list: Array = out["pops"]
	pops_list.append(pops)
	var flood: Array = out["flood"]
	flood.append(fp.flood_cells)
	var ref_flood: Array = out["ref_flood"]
	ref_flood.append(fr.flood_cells)


static func rebuild_differential() -> Dictionary:
	## The rebuild's differential (the class's comment): WORLD_1, WORLD_1
	## with WALLED made walls, WORLD_2 with its cell 0 a wall, WORLD_2.
	## Returns {diff ("" when none), pops (the observer's cells taken from
	## its stack, a rebuild each), flood and ref_flood (the product's and
	## the reference's flood_cells, a rebuild each), changed (kinds_changed
	## of the three fields behind the refresh of the cells changed, before
	## their rebuild: the walls' of WORLD_1, then the cell 0's of WORLD_2),
	## rec (the witnesses)}.
	var p := H.make_props()
	var rec := new_record(COUNT)
	var out := {"diff": "", "pops": [], "flood": [], "ref_flood": [], "changed": [], "rec": rec}
	rec["at"] = "world 1"
	var w1 := map_world(WORLD_1, p)
	var three := _three(w1, p, rec)
	_compare(out, three, "world 1")
	rec["at"] = "world 1 walled"
	for cell in WALLED:
		w1.mask[cell] = CellWorld.MASK_WALL
		w1.wall_substance[cell] = H.IRON
	var changed: Array = out["changed"]
	for k in range(3):
		var f: GasField = three[k]
		for cell in WALLED:
			f.refresh_cell(w1, p, cell)
		changed.append(f.kinds_changed)
	(three[0] as GasField).rebuild_bodies(w1)
	(three[1] as GasField).rebuild_bodies(w1)
	var observer: GasField = three[2]
	three[3] = observed_rebuild(observer, w1, rec)
	_compare(out, three, "world 1 walled")
	rec["at"] = "world 2 walled at 0"
	var w2 := map_world(WORLD_2, p)
	var mask_0 := w2.mask[0]
	var wall_0 := w2.wall_substance[0]
	w2.mask[0] = CellWorld.MASK_WALL
	w2.wall_substance[0] = H.IRON
	var three_2 := _three(w2, p, rec)
	_compare(out, three_2, "world 2 walled at 0")
	rec["at"] = "world 2"
	w2.mask[0] = mask_0
	w2.wall_substance[0] = wall_0
	for k in range(3):
		var f: GasField = three_2[k]
		f.refresh_cell(w2, p, 0)
		changed.append(f.kinds_changed)
	(three_2[0] as GasField).rebuild_bodies(w2)
	(three_2[1] as GasField).rebuild_bodies(w2)
	var observer_2: GasField = three_2[2]
	three_2[3] = observed_rebuild(observer_2, w2, rec)
	_compare(out, three_2, "world 2")
	return out


static func refresh_world(p: CellProps) -> CellWorld:
	## The world of gas_field_refresh_list_is_refresh_cell
	## (tests/unit/test_gas_field.gd), laid by the same statements: a 15 by
	## 1 row whose kinds are [wall, sky, closed, pile, free, pile, free,
	## pile, free, free, free, free, free, free, free]; p's permeability of
	## sand is set to ONE / 2 as there.
	var w := CellWorld.new(15, 1)
	p.permeability_q[H.SAND] = ONE / 2
	w.mask[w.idx(0, 0)] = CellWorld.MASK_WALL
	w.wall_substance[w.idx(0, 0)] = H.IRON
	w.mask[w.idx(1, 0)] = CellWorld.MASK_SKY
	w.add_portion(1, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.add_portion(2, H.SAND, 7 * ONE / 8, CellWorld.OWNER_POWDER)
	w.add_portion(2, H.WATER, CellWorld.LIQ_MIN_Q, CellWorld.OWNER_LIQUID)
	w.add_portion(3, H.SAND, ONE - CellWorld.LIQ_MIN_Q + 1, CellWorld.OWNER_POWDER)
	w.add_portion(3, H.WATER, CellWorld.LIQ_MIN_Q - 1, CellWorld.OWNER_LIQUID)
	w.add_portion(4, H.WATER, ONE - 1, CellWorld.OWNER_LIQUID)
	w.add_portion(5, H.SAND, PowderPass.POWDER_SOLID_Q, CellWorld.OWNER_POWDER)
	w.add_portion(5, H.AIR, ONE / 2, CellWorld.OWNER_GAS)
	w.add_portion(6, H.SAND, PowderPass.POWDER_SOLID_Q - 1, CellWorld.OWNER_POWDER)
	w.add_portion(7, H.SAND, 314_572, CellWorld.OWNER_POWDER)
	w.add_portion(7, H.IRON, 314_572, CellWorld.OWNER_BODY_BASE)
	var water_slot := w.add_portion(8, H.WATER, ONE / 2, CellWorld.OWNER_LIQUID)
	w.add_portion(8, H.ASH, ONE / 16, CellWorld.OWNER_LIQUID, water_slot)
	w.add_portion(8, H.AIR, ONE / 2, CellWorld.OWNER_GAS)
	w.add_portion(9, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.add_portion(9, H.STEAM, ONE, CellWorld.OWNER_GAS)
	w.add_portion(10, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.add_portion(12, H.WATER, ONE / 16, CellWorld.OWNER_LIQUID)
	w.add_portion(12, H.STEAM, 15 * ONE / 16, CellWorld.OWNER_LIQUID)
	w.add_portion(13, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.add_portion(13, H.STEAM, 0, CellWorld.OWNER_GAS)
	w.reset_energy_ambient(p)
	w.energy[0] = 2 * w.energy[0]
	w.energy[9] = w.energy_at(w.thermal_mass(9, p), 333 << FixedMath.TEMP_SHIFT)
	w.energy[10] = 0
	w.energy[14] = 1378
	return w


static func _caches(f: GasField, cell: int) -> Array:
	## The field's caches at the cell: kind, tau, capacity, quantity,
	## density, perm, sole.
	return [f.kind[cell], f.tau[cell], f.capacity[cell], f.quantity[cell], f.density[cell], f.perm[cell], f.sole[cell]]


static func _change(w: CellWorld) -> void:
	## The refresh's changes to refresh_world: air ONE / 2 into the hot
	## mix (9,0) and into the sky (1,0); air ONE into the empty (11,0); the
	## wall's (0,0) energy one and a half times what it holds; air ONE / 4
	## into the pile (3,0); steam ONE / 8 as gas into the closed cell (2,0);
	## sand 1 into (6,0), whose sand POWDER_SOLID_Q - 1 then reaches
	## POWDER_SOLID_Q (free to pile); air ONE into (12,0), which is never
	## touched.
	w.add_portion(9, H.AIR, ONE / 2, CellWorld.OWNER_GAS)
	w.add_portion(1, H.AIR, ONE / 2, CellWorld.OWNER_GAS)
	w.add_portion(11, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.energy[0] = w.energy[0] * 3 / 2
	w.add_portion(3, H.AIR, ONE / 4, CellWorld.OWNER_GAS)
	w.add_portion(2, H.STEAM, ONE / 8, CellWorld.OWNER_GAS)
	w.add_portion(6, H.SAND, 1, CellWorld.OWNER_POWDER)
	w.add_portion(UNTOUCHED, H.AIR, ONE, CellWorld.OWNER_GAS)


static func _touched_differ(a: GasField, b: GasField) -> String:
	## "" when the two fields hold the same caches, bodies, kinds_changed,
	## touched list and stamps, else the first that differs.
	var what := P.fields_differ(a, b)
	if what != "":
		return what
	if a.kinds_changed != b.kinds_changed:
		return "kinds_changed %s against %s" % [str(a.kinds_changed), str(b.kinds_changed)]
	if a.touched != b.touched:
		return "touched %s against %s" % [str(a.touched), str(b.touched)]
	if a._stamp != b._stamp:
		return "_stamp"
	return ""


static func refresh_differential() -> Dictionary:
	## The refresh's differential: refresh_world for a GasField (the
	## product) and a ReferenceGasField, each refreshed whole by
	## refresh_all; _change; begin_tick on both; TOUCHES on both (LISTED is
	## the list they make); refresh_touched on both; then TOUCHES again in
	## the same tick on both and refresh_touched again. Compared behind
	## each refresh_touched and behind the second touches (_touched_differ):
	## caches, bodies, kinds_changed, touched and stamps; the touched list
	## behind each refresh_touched and the stamps of every cell then are
	## returned too. The witnesses are read on the reference's state.
	## Returns {diff, rec, listed (the lists before each refresh_touched,
	## the product's), left (the product's touched behind each), stamps
	## (the product's stamps behind the first refresh_touched), changed
	## (the product's and the reference's kinds_changed behind the first),
	## counts (the product's and the reference's list_refreshed behind
	## each refresh_touched, in that order)}.
	var p := H.make_props()
	var w := refresh_world(p)
	var fp := GasField.new(w)
	var fr := ReferenceGasField.new(w)
	fp.refresh_all(w, p)
	fr.refresh_all(w, p)
	var rec := new_record(R_COUNT)
	rec["at"] = "refresh"
	var out := {"diff": "", "rec": rec, "listed": [], "left": [], "stamps": PackedInt32Array(), "changed": [],
		"counts": []}
	var before: Array = []
	for cell in range(w.cell_count):
		before.append(_caches(fr, cell))
	_change(w)
	for f: GasField in [fp, fr]:
		f.begin_tick()
		for cell in TOUCHES:
			f.touch(cell)
	var listed: Array = out["listed"]
	var left: Array = out["left"]
	for round_index in range(2):
		listed.append(fp.touched.duplicate())
		if fr.touched == LISTED:
			if round_index == 0:
				_see(rec, R_TWICE, w, 9)
			else:
				_see(rec, R_RELIST, w, LISTED[0])
		var kinds_before := fr.kinds_changed
		var what := _touched_differ(fp, fr)
		fp.refresh_touched(w, p)
		fr.refresh_touched(w, p)
		left.append(fp.touched.duplicate())
		var counts: Array = out["counts"]
		counts.append(fp.list_refreshed)
		counts.append(fr.list_refreshed)
		if what == "":
			what = _touched_differ(fp, fr)
		if what != "" and out["diff"] == "":
			out["diff"] = "refresh_touched %d: %s" % [round_index, what]
		if round_index == 0:
			out["stamps"] = fp._stamp.duplicate()
			var changed: Array = out["changed"]
			changed.append(fp.kinds_changed)
			changed.append(fr.kinds_changed)
			var moved := true
			for cell in LISTED:
				var cached: Array = before[cell]
				var kind_code: int = cached[0]
				_see(rec, R_KIND + kind_code, w, cell)
				if _caches(fr, cell) == cached:
					moved = false
			if moved:
				_see(rec, R_STALE, w, LISTED[LISTED.size() - 1])
			var cached_6: Array = before[6]
			var kind_6: int = cached_6[0]
			if not kinds_before and fr.kinds_changed and kind_6 != fr.kind[6]:
				_see(rec, R_KIND_CHANGE, w, 6)
			if _caches(fr, UNTOUCHED) == before[UNTOUCHED]:
				_see(rec, R_UNTOUCHED, w, UNTOUCHED)
			for f: GasField in [fp, fr]:
				for cell in TOUCHES:
					f.touch(cell)
	return out
