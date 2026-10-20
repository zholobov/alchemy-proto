class_name TestGasFieldF
extends RefCounted
## Unit tests for GasFieldF: per-cell gas caches, cell kinds, link permeability,
## touch bookkeeping and the bodies of free cells (gas design 4.1, 4.2).

const H := preload("res://tests/unit/cell_test_helpers_f.gd")


static func run_tests() -> Array:
	return [
		_test_kinds(),
		_test_numbers(),
		_test_perm(),
		_test_kinds_changed(),
		_test_bodies(),
		_test_touches_sky(),
		_test_touch_refresh(),
		_test_compacts_dust(),
	]


static func _f(v: float) -> String:
	## Float for a result message: six decimals, trailing zeros trimmed
	## (GDScript's % operator has no %g).
	return String.num(v, 6)


static func _add(world: CellWorldF, x: int, y: int, sub: int, amt: float, own: int) -> void:
	world.add_portion(world.idx(x, y), sub, amt, own)


static func _air_world(width: int, height: int) -> CellWorldF:
	## A world holding air 1.0 as gas in every cell.
	var w := CellWorldF.new(width, height)
	for cell in range(w.cell_count):
		w.add_portion(cell, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	return w


static func _test_kinds() -> Dictionary:
	## kind_of precedence (design 4.1) over a 7x1 row: (0,0) wall and (1,0) sky
	## by mask; (2,0) sand 0.875 + water LIQ_MIN has room 0 and liquid at the
	## threshold, so closed; (3,0) sand 0.5 reaches POWDER_SOLID exactly, so
	## pile; (4,0) sand 0.49 is free; (5,0) water 0.5 is half liquid with room
	## 0.5, so free (its gas sits above the surface); (6,0) empty is free. The
	## three free cells 4, 5, 6 are one body, 0, and no other cell is labelled.
	## The static kind_of agrees with every cached kind, and the codes are 0 to
	## 4 in the order free, pile, closed, wall, sky. Break: compare powder with
	## > POWDER_SOLID ((3,0) free), or class a half-liquid cell as closed ((5,0)
	## closed).
	var w := CellWorldF.new(7, 1)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorldF.MASK_WALL
	w.mask[w.idx(1, 0)] = CellWorldF.MASK_SKY
	_add(w, 2, 0, H.SAND, 0.875, CellWorldF.OWNER_POWDER)
	_add(w, 2, 0, H.WATER, CellWorldF.LIQ_MIN, CellWorldF.OWNER_LIQUID)
	_add(w, 3, 0, H.SAND, 0.5, CellWorldF.OWNER_POWDER)
	_add(w, 4, 0, H.SAND, 0.49, CellWorldF.OWNER_POWDER)
	_add(w, 5, 0, H.WATER, 0.5, CellWorldF.OWNER_LIQUID)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var expected_kind := PackedInt32Array([GasFieldF.KIND_WALL, GasFieldF.KIND_SKY, GasFieldF.KIND_CLOSED,
		GasFieldF.KIND_PILE, GasFieldF.KIND_FREE, GasFieldF.KIND_FREE, GasFieldF.KIND_FREE])
	var expected_body := PackedInt32Array([-1, -1, -1, -1, 0, 0, 0])
	var statics_agree := true
	for cell in range(w.cell_count):
		statics_agree = statics_agree and GasFieldF.kind_of(w, cell) == field.kind[cell]
	var codes_ok := (GasFieldF.KIND_FREE == 0 and GasFieldF.KIND_PILE == 1 and GasFieldF.KIND_CLOSED == 2
		and GasFieldF.KIND_WALL == 3 and GasFieldF.KIND_SKY == 4)
	var ok := field.kind == expected_kind and field.body_of == expected_body and statics_agree and codes_ok
	var msg := ("expected kinds %s (wall, sky, closed, pile, free, free, free), body_of %s, kind_of agreeing "
		+ "with the cache, codes free 0 pile 1 closed 2 wall 3 sky 4; got kinds %s, body_of %s, kind_of agrees "
		+ "%s, codes %d/%d/%d/%d/%d") % [
			str(expected_kind), str(expected_body), str(field.kind), str(field.body_of), str(statics_agree),
			GasFieldF.KIND_FREE, GasFieldF.KIND_PILE, GasFieldF.KIND_CLOSED, GasFieldF.KIND_WALL, GasFieldF.KIND_SKY]
	return H.result("gas_field_kinds", ok, msg)


static func _test_numbers() -> Dictionary:
	## The caches hold GasPassF's definitions. (0,0) air 1 + steam 1 at 60
	## degrees: tau = 293 / 333 = 0.879880; capacity = room 1 * tau = 0.879880;
	## quantity 2; density = mean reference density (0.0012 + 0.0006) / 2 =
	## 0.0009 times tau = 0.000791892; pressure = 2 / 0.879880 = 2.273038
	## (within 1e-5, the density within 1e-9). (1,0) sand 1.0 + air 0.1 at
	## ambient: room 0, so capacity = R_MIN * tau = 0.05; quantity 0.1 (the sand
	## is not gas); pressure 2. The caches agree with GasPassF.tau, capacity,
	## density_index and gas_quantity to float32 rounding. Break: drop tau from
	## capacity (capacity[0] 1, pressure 2), or sum non-gas portions into
	## quantity (quantity[1] 1.1, pressure 22).
	var w := CellWorldF.new(2, 1)
	var p := H.make_props()
	_add(w, 0, 0, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	_add(w, 0, 0, H.STEAM, 1.0, CellWorldF.OWNER_GAS)
	w.temperature[w.idx(0, 0)] = 60.0
	_add(w, 1, 0, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	_add(w, 1, 0, H.AIR, 0.1, CellWorldF.OWNER_GAS)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var hot_ok := (H.near(field.tau[0], 0.879880, 1e-5) and H.near(field.capacity[0], 0.879880, 1e-5)
		and H.near(field.quantity[0], 2.0, 1e-5) and H.near(field.density[0], 0.000791892, 1e-9)
		and H.near(field.pressure(0), 2.273038, 1e-5))
	var full_ok := (H.near(field.capacity[1], 0.05, 1e-5) and H.near(field.quantity[1], 0.1, 1e-5)
		and H.near(field.pressure(1), 2.0, 1e-5))
	var agree_ok := true
	for cell in range(w.cell_count):
		agree_ok = (agree_ok and H.near(field.tau[cell], GasPassF.tau(w, cell), 1e-7)
			and H.near(field.capacity[cell], GasPassF.capacity(w, cell), 1e-7)
			and H.near(field.density[cell], GasPassF.density_index(w, p, cell), 1e-9)
			and H.near(field.quantity[cell], w.gas_quantity(cell), 1e-7))
	var msg := ("expected (0,0) tau 0.879880, capacity 0.879880, quantity 2, density 0.000791892, pressure "
		+ "2.273038; (1,0) capacity 0.05, quantity 0.1, pressure 2; caches agreeing with GasPassF; got tau %s, "
		+ "capacity %s, quantity %s, density %s, pressure %s; capacity %s, quantity %s, pressure %s; agree %s") % [
			_f(field.tau[0]), _f(field.capacity[0]), _f(field.quantity[0]), String.num_scientific(field.density[0]),
			_f(field.pressure(0)), _f(field.capacity[1]), _f(field.quantity[1]), _f(field.pressure(1)), str(agree_ok)]
	return H.result("gas_field_numbers", hot_ok and full_ok and agree_ok, msg)


static func _test_perm() -> Dictionary:
	## perm_of (design 4.1) over an 8x1 row with permeability[SAND] 0.5 and
	## permeability[ASH] 1: free air 1; sky 1; wall 0; closed (sand 0.875 + water
	## LIQ_MIN) 0; pile sand 0.25 + ash 0.25: (0.25 * 0.5 + 0.25 * 1) / 0.5 =
	## 0.75; pile sand 0.3 + an iron body portion 0.3 (OWNER_BODY_BASE, in the
	## denominator at permeability 0): 0.15 / 0.6 = 0.25; pile sand 0.6 + ash
	## 0.2 (unequal amounts): (0.3 + 0.2) / 0.8 = 0.625; pile sand 0.5: 0.5, and
	## 0 once permeability[SAND] is set to 0 and the cell refreshed (within
	## 1e-6). The static perm_of agrees with every cached value. Break: weight
	## by count instead of amount (0.75 for sand 0.6 + ash 0.2), or leave the
	## body amount out of the denominator (0.5 for sand 0.3 + body 0.3).
	var w := CellWorldF.new(8, 1)
	var p := H.make_props()
	p.permeability[H.SAND] = 0.5
	p.permeability[H.ASH] = 1.0
	_add(w, 0, 0, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	w.mask[w.idx(1, 0)] = CellWorldF.MASK_SKY
	w.mask[w.idx(2, 0)] = CellWorldF.MASK_WALL
	_add(w, 3, 0, H.SAND, 0.875, CellWorldF.OWNER_POWDER)
	_add(w, 3, 0, H.WATER, CellWorldF.LIQ_MIN, CellWorldF.OWNER_LIQUID)
	_add(w, 4, 0, H.SAND, 0.25, CellWorldF.OWNER_POWDER)
	_add(w, 4, 0, H.ASH, 0.25, CellWorldF.OWNER_POWDER)
	_add(w, 5, 0, H.SAND, 0.3, CellWorldF.OWNER_POWDER)
	_add(w, 5, 0, H.IRON, 0.3, CellWorldF.OWNER_BODY_BASE)
	_add(w, 6, 0, H.SAND, 0.6, CellWorldF.OWNER_POWDER)
	_add(w, 6, 0, H.ASH, 0.2, CellWorldF.OWNER_POWDER)
	_add(w, 7, 0, H.SAND, 0.5, CellWorldF.OWNER_POWDER)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var expected := PackedFloat32Array([1.0, 1.0, 0.0, 0.0, 0.75, 0.25, 0.625, 0.5])
	var values_ok := true
	var statics_agree := true
	var got := PackedStringArray()
	for cell in range(w.cell_count):
		values_ok = values_ok and H.near(field.perm[cell], expected[cell], 1e-6)
		statics_agree = statics_agree and H.near(GasFieldF.perm_of(w, p, cell, field.kind[cell]), field.perm[cell], 1e-6)
		got.append(_f(field.perm[cell]))
	p.permeability[H.SAND] = 0.0
	field.refresh_cell(w, p, w.idx(7, 0))
	var sealed := field.perm[w.idx(7, 0)]
	var ok := values_ok and statics_agree and H.near(sealed, 0.0, 1e-6)
	var msg := ("expected perm [1, 1, 0, 0, 0.75, 0.25, 0.625, 0.5] within 1e-6 with perm_of agreeing, then 0 "
		+ "for the sand 0.5 pile at permeability 0; got [%s], perm_of agrees %s, sealed %s") % [
			", ".join(got), str(statics_agree), _f(sealed)]
	return H.result("gas_field_perm", ok, msg)


static func _test_kinds_changed() -> Dictionary:
	## kinds_changed is raised only by a refresh that changes a cell's kind. A
	## fresh field's kinds are -1, so refreshing one cell of a 3x1 air row raises
	## it; refresh_all ends with rebuild_bodies, which clears it (body_count 1).
	## Doubling (1,0)'s air and refreshing keeps it clear (free stays free);
	## adding sand 1.0 to (1,0) makes the cell a pile: raised; rebuild_bodies
	## clears it again and splits the row into bodies 0 and 1 with (1,0) in
	## neither: body_of [0, -1, 1]. Break: set kinds_changed on every refresh
	## (true after the air change), or never (false after the sand).
	var w := _air_world(3, 1)
	var p := H.make_props()
	var fresh := GasFieldF.new(w)
	var fresh_before := fresh.kinds_changed
	fresh.refresh_cell(w, p, 0)
	var fresh_after := fresh.kinds_changed
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var after_all := field.kinds_changed
	var count_all := field.body_count
	var mid := w.idx(1, 0)
	w.amount[mid * CellWorldF.SLOTS] = 2.0
	field.refresh_cell(w, p, mid)
	var after_air := field.kinds_changed
	w.add_portion(mid, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	field.refresh_cell(w, p, mid)
	var after_sand := field.kinds_changed
	field.rebuild_bodies(w)
	var after_rebuild := field.kinds_changed
	var expected_body := PackedInt32Array([0, -1, 1])
	var ok := (not fresh_before and fresh_after and not after_all and count_all == 1 and not after_air
		and after_sand and not after_rebuild and field.body_count == 2 and field.body_of == expected_body)
	var msg := ("expected kinds_changed false / true around a fresh field's first refresh, false after refresh_all "
		+ "(1 body), false after the air change, true after the sand, false after rebuild_bodies with 2 bodies "
		+ "and body_of [0, -1, 1]; got %s / %s, %s (%d), %s, %s, %s with %d bodies and body_of %s") % [
			str(fresh_before), str(fresh_after), str(after_all), count_all, str(after_air), str(after_sand),
			str(after_rebuild), field.body_count, str(field.body_of)]
	return H.result("gas_field_kinds_changed", ok, msg)


static func _test_bodies() -> Dictionary:
	## Bodies are 4-connected sets of free cells (design 4.2). A 5x3 row-major
	## grid of air with walls down x = 2 (cells 2, 7, 12; the mask wins over
	## the air they hold) has two bodies of six: the flood fill seeds in
	## ascending cell order, so the left half (cells 0, 1, 5, 6, 10, 11) is body
	## 0 and the right half (3, 4, 8, 9, 13, 14) body 1: body_start [0, 6],
	## body_size [6, 6], body_cells [0, 1, 5, 6, 10, 11, 3, 4, 8, 9, 13, 14].
	## Opening the wall at (2,1) (cell 7, free with its air) joins them: one
	## body of 13, cells ascending. Sand 1.0 in cell 7 makes it a pile: two
	## bodies again, body_of[7] -1. Sand 0.875 + water LIQ_MIN instead makes it
	## closed: two bodies. A 2x2 grid with walls at (0,0) and (1,1) leaves (1,0)
	## and (0,1) touching at a corner only: two bodies of one. Each change goes
	## through refresh_cell, which raises kinds_changed, then rebuild_bodies.
	## Break: use 8-connectivity (the corner pair is one body), or count pile
	## cells as members (13 cells with the sand).
	var w := _air_world(5, 3)
	var p := H.make_props()
	for y in range(3):
		w.mask[w.idx(2, y)] = CellWorldF.MASK_WALL
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var split_body := PackedInt32Array([0, 0, -1, 1, 1, 0, 0, -1, 1, 1, 0, 0, -1, 1, 1])
	var split_ok := (field.body_count == 2 and field.body_start == PackedInt32Array([0, 6])
		and field.body_size == PackedInt32Array([6, 6])
		and field.body_cells == PackedInt32Array([0, 1, 5, 6, 10, 11, 3, 4, 8, 9, 13, 14])
		and field.body_of == split_body)
	var split := "%d bodies, start %s, size %s, cells %s, body_of %s" % [
		field.body_count, str(field.body_start), str(field.body_size), str(field.body_cells), str(field.body_of)]
	var gap := w.idx(2, 1)
	w.mask[gap] = CellWorldF.MASK_OPEN
	field.refresh_cell(w, p, gap)
	var open_changed := field.kinds_changed
	field.rebuild_bodies(w)
	var joined_ok := (open_changed and field.body_count == 1 and field.body_size == PackedInt32Array([13])
		and field.body_cells == PackedInt32Array([0, 1, 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 14]))
	var joined := "changed %s, %d bodies, size %s, cells %s" % [
		str(open_changed), field.body_count, str(field.body_size), str(field.body_cells)]
	w.add_portion(gap, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	field.refresh_cell(w, p, gap)
	var pile_changed := field.kinds_changed
	field.rebuild_bodies(w)
	var pile_ok := (pile_changed and field.kind[gap] == GasFieldF.KIND_PILE and field.body_count == 2
		and field.body_of == split_body and field.body_cells.size() == 12)
	var pile := "changed %s, kind %d, %d bodies, body_of[7] %d, %d members" % [
		str(pile_changed), field.kind[gap], field.body_count, field.body_of[gap], field.body_cells.size()]
	w.amount[gap * CellWorldF.SLOTS + w.find_portion(gap, H.SAND, CellWorldF.OWNER_POWDER)] = 0.875
	w.add_portion(gap, H.WATER, CellWorldF.LIQ_MIN, CellWorldF.OWNER_LIQUID)
	field.refresh_cell(w, p, gap)
	var closed_changed := field.kinds_changed
	field.rebuild_bodies(w)
	var closed_ok := (closed_changed and field.kind[gap] == GasFieldF.KIND_CLOSED and field.body_count == 2
		and field.body_of == split_body)
	var closed := "changed %s, kind %d, %d bodies, body_of[7] %d" % [
		str(closed_changed), field.kind[gap], field.body_count, field.body_of[gap]]
	var corner_world := _air_world(2, 2)
	corner_world.mask[corner_world.idx(0, 0)] = CellWorldF.MASK_WALL
	corner_world.mask[corner_world.idx(1, 1)] = CellWorldF.MASK_WALL
	var corner_field := GasFieldF.new(corner_world)
	corner_field.refresh_all(corner_world, p)
	var corner_ok := (corner_field.body_count == 2 and corner_field.body_size == PackedInt32Array([1, 1])
		and corner_field.body_cells == PackedInt32Array([1, 2]) and corner_field.body_of == PackedInt32Array([-1, 0, 1, -1]))
	var corner := "%d bodies, size %s, cells %s, body_of %s" % [
		corner_field.body_count, str(corner_field.body_size), str(corner_field.body_cells), str(corner_field.body_of)]
	var ok := split_ok and joined_ok and pile_ok and closed_ok and corner_ok
	var msg := ("expected split: 2 bodies, start [0, 6], size [6, 6], cells [0, 1, 5, 6, 10, 11, 3, 4, 8, 9, 13, 14]; "
		+ "opened: kinds_changed, 1 body of 13 ascending; pile: kinds_changed, kind %d, 2 bodies, body_of[7] -1, 12 "
		+ "members; closed: kinds_changed, kind %d, 2 bodies, body_of[7] -1; corner: 2 bodies of one, cells [1, 2]; "
		+ "got split: %s; opened: %s; pile: %s; closed: %s; corner: %s") % [
			GasFieldF.KIND_PILE, GasFieldF.KIND_CLOSED, split, joined, pile, closed, corner]
	return H.result("gas_field_bodies", ok, msg)


static func _test_touches_sky() -> Dictionary:
	## A 1x16 column with (0,0) sky and air 1.0 below: the 15 free cells are one
	## body; member (0,1) has the sky as its up-neighbour, so sky_adjacent[1] is
	## 1, sky_adjacent[2] is 0 and body_touches_sky[0] is 1; the sky cell is the
	## boundary, not a member: body_of[0] -1, sky_adjacent[0] 0, body_size [15].
	## With (0,0) open instead (an empty free cell) the body has 16 members, the
	## cell is member 0 and nothing is sky-adjacent: body_touches_sky[0] 0.
	## Break: make the sky cell a member (size 16 in the first case), or test
	## adjacency against the cell's own mask (sky_adjacent[1] 0).
	var p := H.make_props()
	var w := CellWorldF.new(1, 16)
	w.mask[w.idx(0, 0)] = CellWorldF.MASK_SKY
	for y in range(1, 16):
		_add(w, 0, y, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var sky_ok := (field.body_count == 1 and field.body_touches_sky[0] == 1 and field.sky_adjacent[1] == 1
		and field.sky_adjacent[2] == 0 and field.body_of[0] == -1 and field.sky_adjacent[0] == 0
		and field.body_size == PackedInt32Array([15]))
	var sky := "%d bodies, touches_sky %s, sky_adjacent[0..2] %d %d %d, body_of[0] %d, size %s" % [
		field.body_count, str(field.body_touches_sky), field.sky_adjacent[0], field.sky_adjacent[1],
		field.sky_adjacent[2], field.body_of[0], str(field.body_size)]
	var w2 := CellWorldF.new(1, 16)
	for y in range(1, 16):
		_add(w2, 0, y, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	var field2 := GasFieldF.new(w2)
	field2.refresh_all(w2, p)
	var open_ok := (field2.body_count == 1 and field2.body_touches_sky[0] == 0 and field2.body_of[0] == 0
		and field2.sky_adjacent[1] == 0 and field2.body_size == PackedInt32Array([16]))
	var open := "%d bodies, touches_sky %s, body_of[0] %d, sky_adjacent[1] %d, size %s" % [
		field2.body_count, str(field2.body_touches_sky), field2.body_of[0], field2.sky_adjacent[1], str(field2.body_size)]
	var msg := ("expected with sky: 1 body, touches_sky [1], sky_adjacent[0..2] 0 1 0, body_of[0] -1, size [15]; "
		+ "with (0,0) open: 1 body, touches_sky [0], body_of[0] 0, sky_adjacent[1] 0, size [16]; got with sky: %s; "
		+ "open: %s") % [sky, open]
	return H.result("gas_field_touches_sky", sky_ok and open_ok, msg)


static func _test_touch_refresh() -> Dictionary:
	## touch lists a cell once between refreshes and refresh_touched refreshes
	## the list in touch order and empties it. 2x1 air, refresh_all, begin_tick;
	## (1,0)'s air set to 3.0 directly; touch(1), touch(1), touch(0): touched
	## [1, 0] and quantity[1] still the cached 1.0; refresh_touched: quantity[1]
	## 3.0, touched empty. A refreshed cell may be listed again in the same tick
	## (the pass refreshes between its steps): air 4.0, touch(1): [1];
	## refresh_touched: 4.0. begin_tick, touch(1): [1]. Break: append without
	## the stamp ([1, 1, 0]), or forget to clear ([1, 0] still listed after the
	## refresh).
	var w := _air_world(2, 1)
	var p := H.make_props()
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	field.begin_tick()
	var right := w.idx(1, 0)
	var slot := right * CellWorldF.SLOTS + w.find_portion(right, H.AIR, CellWorldF.OWNER_GAS)
	w.amount[slot] = 3.0
	field.touch(right)
	field.touch(right)
	field.touch(w.idx(0, 0))
	var listed := field.touched.duplicate()
	var stale := field.quantity[right]
	field.refresh_touched(w, p)
	var refreshed := field.quantity[right]
	var left_listed := field.touched.size()
	w.amount[slot] = 4.0
	field.touch(right)
	var relisted := field.touched.duplicate()
	field.refresh_touched(w, p)
	var again := field.quantity[right]
	field.begin_tick()
	field.touch(right)
	var next_tick := field.touched.duplicate()
	var ok := (listed == PackedInt32Array([1, 0]) and is_equal_approx(stale, 1.0) and is_equal_approx(refreshed, 3.0)
		and left_listed == 0 and relisted == PackedInt32Array([1]) and is_equal_approx(again, 4.0)
		and next_tick == PackedInt32Array([1]))
	var msg := ("expected touched [1, 0], quantity[1] 1 before and 3 after refresh_touched with 0 left listed, "
		+ "[1] when touched again after the refresh and 4 after refreshing, [1] in the next tick; got %s, %s / %s, "
		+ "%d left listed, %s, %s, %s") % [
			str(listed), _f(stale), _f(refreshed), left_listed, str(relisted), _f(again), str(next_tick)]
	return H.result("gas_field_touch_refresh", ok, msg)


static func _test_compacts_dust() -> Dictionary:
	## refresh_cell compacts dust first (plan decision 5): a cell holding steam
	## 1e-8 (at or below AMOUNT_EPS) and air 1.0 ends with count 1, the steam
	## gone and quantity 1.0. Break: skip the compact (count 2, steam slot 0).
	var w := CellWorldF.new(1, 1)
	var p := H.make_props()
	w.add_portion(0, H.STEAM, 1e-8, CellWorldF.OWNER_GAS)
	w.add_portion(0, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	var field := GasFieldF.new(w)
	field.refresh_cell(w, p, 0)
	var steam_slot := w.find_portion(0, H.STEAM, CellWorldF.OWNER_GAS)
	var ok := w.count[0] == 1 and steam_slot == -1 and is_equal_approx(field.quantity[0], 1.0)
	var msg := "expected count 1, no steam slot and quantity 1 after one refresh; got count %d, steam slot %d, quantity %s" % [
		w.count[0], steam_slot, _f(field.quantity[0])]
	return H.result("gas_field_compacts_dust", ok, msg)
