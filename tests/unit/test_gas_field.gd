class_name TestGasField
extends RefCounted
## Unit tests for GasField and GasLedger over the integer CellWorld: the
## per-cell gas caches (tau as the ambient energy ratio of exact arithmetic
## design 4.3, capacity, quantity, density index, link permeability), cell
## kinds, touch bookkeeping, the bodies of free cells (gas design 4.1, 4.2)
## and the integer ledger. Every expected value is an integer derived in the
## test's comment from the chains of the field and the world; every assertion
## is an exact equality. Masses and thermal masses of make_props at one full
## cell: air 1258 and 301, steam 629 and 314, sand 2_621_440 and 524_287;
## e_ambient(cap) = (cap * 293 << 16) >> 22 = floor(cap * 293 / 64): air ONE
## 1378, sand ONE 2_400_251 (the chains are in test_heat_pass.gd).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const ONE := FixedMath.FRAC_ONE
const GAS := CellWorld.OWNER_GAS
const POWDER := CellWorld.OWNER_POWDER
const LIQUID := CellWorld.OWNER_LIQUID
const BODY := CellWorld.OWNER_BODY_BASE


static func run_tests() -> Array:
	return [
		_test_kinds(),
		_test_numbers(),
		_test_perm(),
		_test_kinds_changed(),
		_test_bodies(),
		_test_touches_sky(),
		_test_touch_refresh(),
		_test_keeps_trace(),
		_test_tau_ambient_exact(),
		_test_tau_hot(),
		_test_capacity_floor(),
		_test_density_index(),
		_test_tau_range(),
		_test_ledger_integers(),
		_test_sole_is_sole_gas(),
		_test_refresh_list_is_refresh_cell(),
	]


static func _add(world: CellWorld, x: int, y: int, sub: int, amt: int, own: int) -> void:
	world.add_portion(world.idx(x, y), sub, amt, own)


static func _air_world(width: int, height: int) -> CellWorld:
	## A world holding air ONE as gas in every cell, every cell at ambient.
	var w := CellWorld.new(width, height)
	H.fill_air(w, H.make_props())
	return w


static func _test_kinds() -> Dictionary:
	## kind_of precedence (design 4.1) over a 7x1 row: (0,0) wall and (1,0) sky
	## by mask; (2,0) sand 917_504 (7 ONE / 8) + water LIQ_MIN_Q 131_072 takes
	## exactly ONE, so room 0 with the liquid at the threshold: closed; (3,0)
	## sand 524_288 reaches POWDER_SOLID_Q exactly: pile; (4,0) sand 524_287,
	## one quantum short, is free; (5,0) water 524_288 is half liquid with room
	## 524_288, so free (its gas sits above the surface); (6,0) empty is free.
	## The closed rule counts no bubbles (liquids design 7.4, builder check
	## 2), in both of its readings, kind_of through liquid_amount and the
	## cache's inline sum in refresh_cell: (7,0) water 917_504 (7 ONE / 8)
	## plus a steam bubble 131_072 (ONE / 8, OWNER_LIQUID) takes exactly ONE,
	## room 0, and its liquid figure is the water's 917_504 >= LIQ_MIN_Q:
	## closed; (8,0) water 65_536 (ONE / 16) plus a steam bubble 983_040
	## (15 ONE / 16) takes ONE too, room 0, but its liquid figure 65_536 is
	## under LIQ_MIN_Q 131_072: free, the bubble counting for nothing. The
	## three free cells 4, 5, 6 are one body, 0, cell 8 behind the closed
	## cell 7 is body 1, and no other cell is labelled. The static kind_of
	## agrees with every cached kind, and the codes are 0 to 4 in the order
	## free, pile, closed, wall, sky. Break: compare powder with >
	## POWDER_SOLID_Q ((3,0) free), class a half-liquid cell as closed ((5,0)
	## closed), or count every OWNER_LIQUID portion in refresh_cell's inline
	## liquid branch ((8,0) cached closed, disagreeing with kind_of).
	var w := CellWorld.new(9, 1)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorld.MASK_WALL
	w.mask[w.idx(1, 0)] = CellWorld.MASK_SKY
	_add(w, 2, 0, H.SAND, 7 * ONE / 8, POWDER)
	_add(w, 2, 0, H.WATER, CellWorld.LIQ_MIN_Q, LIQUID)
	_add(w, 3, 0, H.SAND, PowderPass.POWDER_SOLID_Q, POWDER)
	_add(w, 4, 0, H.SAND, PowderPass.POWDER_SOLID_Q - 1, POWDER)
	_add(w, 5, 0, H.WATER, ONE / 2, LIQUID)
	_add(w, 7, 0, H.WATER, 7 * ONE / 8, LIQUID)
	_add(w, 7, 0, H.STEAM, ONE / 8, LIQUID)
	_add(w, 8, 0, H.WATER, ONE / 16, LIQUID)
	_add(w, 8, 0, H.STEAM, 15 * ONE / 16, LIQUID)
	w.reset_energy_ambient(p)
	var field := GasField.new(w)
	field.refresh_all(w, p)
	var expected_kind := PackedInt32Array([GasField.KIND_WALL, GasField.KIND_SKY, GasField.KIND_CLOSED,
		GasField.KIND_PILE, GasField.KIND_FREE, GasField.KIND_FREE, GasField.KIND_FREE, GasField.KIND_CLOSED,
		GasField.KIND_FREE])
	var expected_body := PackedInt32Array([-1, -1, -1, -1, 0, 0, 0, -1, 1])
	var statics_agree := true
	for cell in range(w.cell_count):
		statics_agree = statics_agree and GasField.kind_of(w, p, cell) == field.kind[cell]
	var codes_ok := (GasField.KIND_FREE == 0 and GasField.KIND_PILE == 1 and GasField.KIND_CLOSED == 2
		and GasField.KIND_WALL == 3 and GasField.KIND_SKY == 4)
	var ok := field.kind == expected_kind and field.body_of == expected_body and statics_agree and codes_ok
	var msg := ("expected kinds %s (wall, sky, closed, pile, free, free, free, closed, free), body_of %s, kind_of "
		+ "agreeing with the cache, codes free 0 pile 1 closed 2 wall 3 sky 4; got kinds %s, body_of %s, kind_of "
		+ "agrees %s, codes %d/%d/%d/%d/%d") % [
			str(expected_kind), str(expected_body), str(field.kind), str(field.body_of), str(statics_agree),
			GasField.KIND_FREE, GasField.KIND_PILE, GasField.KIND_CLOSED, GasField.KIND_WALL, GasField.KIND_SKY]
	return H.result("gas_field_kinds", ok, msg)


static func _test_numbers() -> Dictionary:
	## The caches hold the field's static definitions. (0,0) air ONE + steam
	## ONE at 333 degrees absolute (60 Celsius): thermal mass 301 + 314 = 615;
	## e_ambient(615) = floor(615 * 293 / 64) = floor(2815.55) = 2815;
	## energy_at(615, 333 << 16) = floor(615 * 333 / 64) = floor(3199.92) =
	## 3199; tau = mul_div(2815, ONE, 3199) = floor(2_951_741_440 / 3199) =
	## floor(922_707.55) = 922_707, below ONE because the cell is hot;
	## capacity = (room ONE * 922_707) >> 20 = 922_707; quantity 2 ONE =
	## 2_097_152; density: masses 1258 + 629 = 1887, mean = mul_div(1887, ONE,
	## 2_097_152) = floor(943.5) = 943, index = (943 * 922_707) >> 20 =
	## floor(870_112_701 / 1_048_576) = floor(829.80) = 829; pressure =
	## mul_div(2_097_152, ONE, 922_707) = floor(2^41 / 922_707) =
	## floor(2_383_230.27) = 2_383_230. (1,0) sand ONE + air 104_856 (twice
	## R_MIN_Q) at ambient: air mass (104_856 * 1258) >> 20 = floor(125.80) =
	## 125, thermal mass 524_287 + (125 * 251_658) >> 20 = 524_287 + floor(29.99)
	## = 524_316, e_ambient = floor(524_316 * 293 / 64) = floor(2_400_384.19) =
	## 2_400_384, tau ONE; room 0, so capacity = (R_MIN_Q 52_428 * ONE) >> 20 =
	## 52_428; quantity 104_856 (the sand is not gas); pressure =
	## mul_div(104_856, ONE, 52_428) = 2 ONE = 2_097_152 exactly; density: mean
	## = mul_div(125, ONE, 104_856) = floor(1250.02) = 1250, index 1250 at tau
	## ONE. Every cache equals tau_of, capacity_of, density_index_of and
	## gas_quantity. Break: drop tau from capacity (capacity[0] ONE, pressure 2
	## ONE), or sum non-gas portions into quantity (quantity[1] 1_153_432).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_add(w, 0, 0, H.AIR, ONE, GAS)
	_add(w, 0, 0, H.STEAM, ONE, GAS)
	_add(w, 1, 0, H.SAND, ONE, POWDER)
	_add(w, 1, 0, H.AIR, 2 * CellWorld.R_MIN_Q, GAS)
	w.reset_energy_ambient(p)
	var cap_hot := w.thermal_mass(0, p)
	var e_hot := w.energy_at(cap_hot, 333 << FixedMath.TEMP_SHIFT)
	w.energy[0] = e_hot
	var field := GasField.new(w)
	field.refresh_all(w, p)
	var premise_ok := cap_hot == 615 and e_hot == 3199 and w.energy[1] == 2_400_384
	var hot_ok := (field.tau[0] == 922_707 and field.capacity[0] == 922_707 and field.quantity[0] == 2 * ONE
		and field.density[0] == 829 and field.pressure(0) == 2_383_230)
	var full_ok := (field.tau[1] == ONE and field.capacity[1] == 52_428 and field.quantity[1] == 104_856
		and field.pressure(1) == 2 * ONE and field.density[1] == 1250)
	var agree_ok := true
	for cell in range(w.cell_count):
		agree_ok = (agree_ok and field.tau[cell] == GasField.tau_of(w, cell, p)
			and field.capacity[cell] == GasField.capacity_of(w, cell, p)
			and field.density[cell] == GasField.density_index_of(w, p, cell)
			and field.quantity[cell] == w.gas_quantity(cell))
	var msg := ("expected thermal mass 615 and energy 3199 at (0,0), energy 2_400_384 at (1,0); (0,0) tau 922_707, "
		+ "capacity 922_707, quantity 2_097_152, density 829, pressure 2_383_230; (1,0) tau ONE, capacity 52_428, "
		+ "quantity 104_856, pressure 2_097_152, density 1250; caches equal to the statics; got %d and %d, %d; "
		+ "tau %d, capacity %d, quantity %d, density %d, pressure %d; tau %d, capacity %d, quantity %d, pressure "
		+ "%d, density %d; agree %s") % [
			cap_hot, e_hot, w.energy[1], field.tau[0], field.capacity[0], field.quantity[0], field.density[0],
			field.pressure(0), field.tau[1], field.capacity[1], field.quantity[1], field.pressure(1), field.density[1],
			str(agree_ok)]
	return H.result("gas_field_numbers", premise_ok and hot_ok and full_ok and agree_ok, msg)


static func _test_perm() -> Dictionary:
	## perm_of (design 4.1) over an 8x1 row with permeability_q[SAND] ONE / 2 =
	## 524_288 and permeability_q[ASH] ONE: free air ONE; sky ONE; wall 0;
	## closed (sand 917_504 + water LIQ_MIN_Q) 0; pile sand 262_144 + ash
	## 262_144: weighted (262_144 * 524_288) >> 20 + (262_144 * ONE) >> 20 =
	## 131_072 + 262_144 = 393_216 over solid 524_288: mul_div(393_216, ONE,
	## 524_288) = 786_432 (3 ONE / 4); pile sand 314_572 + an iron body portion
	## 314_572 (OWNER_BODY_BASE, in the denominator at permeability 0):
	## weighted 157_286 over 629_144 = 262_144 (ONE / 4) exactly; pile sand
	## 786_432 + ash 262_144 (unequal amounts): weighted 393_216 + 262_144 =
	## 655_360 over ONE = 655_360 (5 ONE / 8); pile sand 524_288: weighted
	## 262_144 over 524_288 = 524_288, and 0 once permeability_q[SAND] is set
	## to 0 and the cell refreshed. The static perm_of agrees with every cached
	## value. Break: weight by count instead of amount (786_432 for sand
	## 786_432 + ash 262_144), or leave the body amount out of the denominator
	## (524_288 for sand 314_572 + body 314_572).
	var w := CellWorld.new(8, 1)
	var p := H.make_props()
	p.permeability_q[H.SAND] = ONE / 2
	p.permeability_q[H.ASH] = ONE
	_add(w, 0, 0, H.AIR, ONE, GAS)
	w.mask[w.idx(1, 0)] = CellWorld.MASK_SKY
	w.mask[w.idx(2, 0)] = CellWorld.MASK_WALL
	_add(w, 3, 0, H.SAND, 7 * ONE / 8, POWDER)
	_add(w, 3, 0, H.WATER, CellWorld.LIQ_MIN_Q, LIQUID)
	_add(w, 4, 0, H.SAND, ONE / 4, POWDER)
	_add(w, 4, 0, H.ASH, ONE / 4, POWDER)
	_add(w, 5, 0, H.SAND, 314_572, POWDER)
	_add(w, 5, 0, H.IRON, 314_572, BODY)
	_add(w, 6, 0, H.SAND, 3 * ONE / 4, POWDER)
	_add(w, 6, 0, H.ASH, ONE / 4, POWDER)
	_add(w, 7, 0, H.SAND, ONE / 2, POWDER)
	w.reset_energy_ambient(p)
	var field := GasField.new(w)
	field.refresh_all(w, p)
	var expected := PackedInt64Array([ONE, ONE, 0, 0, 786_432, 262_144, 655_360, 524_288])
	var statics_agree := true
	for cell in range(w.cell_count):
		statics_agree = statics_agree and GasField.perm_of(w, p, cell, field.kind[cell]) == field.perm[cell]
	var cached := field.perm.duplicate()
	p.permeability_q[H.SAND] = 0
	field.refresh_cell(w, p, w.idx(7, 0))
	var sealed := field.perm[w.idx(7, 0)]
	var ok := cached == expected and statics_agree and sealed == 0
	var msg := ("expected perm %s with perm_of agreeing, then 0 for the sand 524_288 pile at permeability 0; "
		+ "got %s, perm_of agrees %s, sealed %d") % [str(expected), str(cached), str(statics_agree), sealed]
	return H.result("gas_field_perm", ok, msg)


static func _test_kinds_changed() -> Dictionary:
	## kinds_changed is raised only by a refresh that changes a cell's kind. A
	## fresh field's kinds are -1, so refreshing one cell of a 3x1 air row
	## raises it; refresh_all ends with rebuild_bodies, which clears it
	## (body_count 1). Doubling (1,0)'s air to 2 ONE and refreshing keeps it
	## clear (free stays free); adding sand ONE to (1,0) makes the cell a pile:
	## raised; rebuild_bodies clears it again and splits the row into bodies 0
	## and 1 with (1,0) in neither: body_of [0, -1, 1]. Break: set
	## kinds_changed on every refresh (true after the air change), or never
	## (false after the sand).
	var w := _air_world(3, 1)
	var p := H.make_props()
	var fresh := GasField.new(w)
	var fresh_before := fresh.kinds_changed
	fresh.refresh_cell(w, p, 0)
	var fresh_after := fresh.kinds_changed
	var field := GasField.new(w)
	field.refresh_all(w, p)
	var after_all := field.kinds_changed
	var count_all := field.body_count
	var mid := w.idx(1, 0)
	w.amount[mid * CellWorld.SLOTS] = 2 * ONE
	field.refresh_cell(w, p, mid)
	var after_air := field.kinds_changed
	w.add_portion(mid, H.SAND, ONE, POWDER)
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
	## ascending cell order, so the left half (cells 0, 1, 5, 6, 10, 11) is
	## body 0 and the right half (3, 4, 8, 9, 13, 14) body 1: body_start
	## [0, 6], body_size [6, 6], body_cells [0, 1, 5, 6, 10, 11, 3, 4, 8, 9,
	## 13, 14]. Opening the wall at (2,1) (cell 7, free with its air) joins
	## them: one body of 13, cells ascending. Sand ONE in cell 7 makes it a
	## pile: two bodies again, body_of[7] -1. Sand 917_504 + water LIQ_MIN_Q
	## instead makes it closed: two bodies. A 2x2 grid with walls at (0,0) and
	## (1,1) leaves (1,0) and (0,1) touching at a corner only: two bodies of
	## one. Each change goes through refresh_cell, which raises kinds_changed,
	## then rebuild_bodies. Break: use 8-connectivity (the corner pair is one
	## body), or count pile cells as members (13 cells with the sand).
	var w := _air_world(5, 3)
	var p := H.make_props()
	for y in range(3):
		w.mask[w.idx(2, y)] = CellWorld.MASK_WALL
	var field := GasField.new(w)
	field.refresh_all(w, p)
	var split_body := PackedInt32Array([0, 0, -1, 1, 1, 0, 0, -1, 1, 1, 0, 0, -1, 1, 1])
	var split_ok := (field.body_count == 2 and field.body_start == PackedInt32Array([0, 6])
		and field.body_size == PackedInt32Array([6, 6])
		and field.body_cells == PackedInt32Array([0, 1, 5, 6, 10, 11, 3, 4, 8, 9, 13, 14])
		and field.body_of == split_body)
	var split := "%d bodies, start %s, size %s, cells %s, body_of %s" % [
		field.body_count, str(field.body_start), str(field.body_size), str(field.body_cells), str(field.body_of)]
	var gap := w.idx(2, 1)
	w.mask[gap] = CellWorld.MASK_OPEN
	field.refresh_cell(w, p, gap)
	var open_changed := field.kinds_changed
	field.rebuild_bodies(w)
	var joined_ok := (open_changed and field.body_count == 1 and field.body_size == PackedInt32Array([13])
		and field.body_cells == PackedInt32Array([0, 1, 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 14]))
	var joined := "changed %s, %d bodies, size %s, cells %s" % [
		str(open_changed), field.body_count, str(field.body_size), str(field.body_cells)]
	w.add_portion(gap, H.SAND, ONE, POWDER)
	field.refresh_cell(w, p, gap)
	var pile_changed := field.kinds_changed
	field.rebuild_bodies(w)
	var pile_ok := (pile_changed and field.kind[gap] == GasField.KIND_PILE and field.body_count == 2
		and field.body_of == split_body and field.body_cells.size() == 12)
	var pile := "changed %s, kind %d, %d bodies, body_of[7] %d, %d members" % [
		str(pile_changed), field.kind[gap], field.body_count, field.body_of[gap], field.body_cells.size()]
	w.amount[gap * CellWorld.SLOTS + w.find_portion(gap, H.SAND, POWDER)] = 7 * ONE / 8
	w.add_portion(gap, H.WATER, CellWorld.LIQ_MIN_Q, LIQUID)
	field.refresh_cell(w, p, gap)
	var closed_changed := field.kinds_changed
	field.rebuild_bodies(w)
	var closed_ok := (closed_changed and field.kind[gap] == GasField.KIND_CLOSED and field.body_count == 2
		and field.body_of == split_body)
	var closed := "changed %s, kind %d, %d bodies, body_of[7] %d" % [
		str(closed_changed), field.kind[gap], field.body_count, field.body_of[gap]]
	var corner_world := _air_world(2, 2)
	corner_world.mask[corner_world.idx(0, 0)] = CellWorld.MASK_WALL
	corner_world.mask[corner_world.idx(1, 1)] = CellWorld.MASK_WALL
	var corner_field := GasField.new(corner_world)
	corner_field.refresh_all(corner_world, p)
	var corner_ok := (corner_field.body_count == 2 and corner_field.body_size == PackedInt32Array([1, 1])
		and corner_field.body_cells == PackedInt32Array([1, 2])
		and corner_field.body_of == PackedInt32Array([-1, 0, 1, -1]))
	var corner := "%d bodies, size %s, cells %s, body_of %s" % [
		corner_field.body_count, str(corner_field.body_size), str(corner_field.body_cells), str(corner_field.body_of)]
	var ok := split_ok and joined_ok and pile_ok and closed_ok and corner_ok
	var msg := ("expected split: 2 bodies, start [0, 6], size [6, 6], cells [0, 1, 5, 6, 10, 11, 3, 4, 8, 9, 13, 14]; "
		+ "opened: kinds_changed, 1 body of 13 ascending; pile: kinds_changed, kind %d, 2 bodies, body_of[7] -1, 12 "
		+ "members; closed: kinds_changed, kind %d, 2 bodies, body_of[7] -1; corner: 2 bodies of one, cells [1, 2]; "
		+ "got split: %s; opened: %s; pile: %s; closed: %s; corner: %s") % [
			GasField.KIND_PILE, GasField.KIND_CLOSED, split, joined, pile, closed, corner]
	return H.result("gas_field_bodies", ok, msg)


static func _test_touches_sky() -> Dictionary:
	## A 1x16 column with (0,0) sky and air ONE below: the 15 free cells are
	## one body; member (0,1) has the sky as its up-neighbour, so
	## sky_adjacent[1] is 1, sky_adjacent[2] is 0 and body_touches_sky[0] is 1;
	## the sky cell is the boundary, not a member: body_of[0] -1,
	## sky_adjacent[0] 0, body_size [15]. With (0,0) open instead (an empty
	## free cell) the body has 16 members, the cell is member 0 and nothing is
	## sky-adjacent: body_touches_sky[0] 0. Break: make the sky cell a member
	## (size 16 in the first case), or test adjacency against the cell's own
	## mask (sky_adjacent[1] 0).
	var p := H.make_props()
	var w := CellWorld.new(1, 16)
	w.mask[w.idx(0, 0)] = CellWorld.MASK_SKY
	for y in range(1, 16):
		_add(w, 0, y, H.AIR, ONE, GAS)
	w.reset_energy_ambient(p)
	var field := GasField.new(w)
	field.refresh_all(w, p)
	var sky_ok := (field.body_count == 1 and field.body_touches_sky[0] == 1 and field.sky_adjacent[1] == 1
		and field.sky_adjacent[2] == 0 and field.body_of[0] == -1 and field.sky_adjacent[0] == 0
		and field.body_size == PackedInt32Array([15]))
	var sky := "%d bodies, touches_sky %s, sky_adjacent[0..2] %d %d %d, body_of[0] %d, size %s" % [
		field.body_count, str(field.body_touches_sky), field.sky_adjacent[0], field.sky_adjacent[1],
		field.sky_adjacent[2], field.body_of[0], str(field.body_size)]
	var w2 := CellWorld.new(1, 16)
	for y in range(1, 16):
		_add(w2, 0, y, H.AIR, ONE, GAS)
	w2.reset_energy_ambient(p)
	var field2 := GasField.new(w2)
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
	## the list in touch order and empties it. 2x1 air, refresh_all,
	## begin_tick; (1,0)'s air set to 3 ONE directly; touch(1), touch(1),
	## touch(0): touched [1, 0] and quantity[1] still the cached ONE;
	## refresh_touched: quantity[1] 3 ONE, touched empty. A refreshed cell may
	## be listed again in the same tick (the pass refreshes between its
	## steps): air 4 ONE, touch(1): [1]; refresh_touched: 4 ONE. begin_tick,
	## touch(1): [1]. Break: append without the stamp ([1, 1, 0]), or forget
	## to clear ([1, 0] still listed after the refresh).
	var w := _air_world(2, 1)
	var p := H.make_props()
	var field := GasField.new(w)
	field.refresh_all(w, p)
	field.begin_tick()
	var right := w.idx(1, 0)
	var slot := right * CellWorld.SLOTS + w.find_portion(right, H.AIR, GAS)
	w.amount[slot] = 3 * ONE
	field.touch(right)
	field.touch(right)
	field.touch(w.idx(0, 0))
	var listed := field.touched.duplicate()
	var stale := field.quantity[right]
	field.refresh_touched(w, p)
	var refreshed := field.quantity[right]
	var left_listed := field.touched.size()
	w.amount[slot] = 4 * ONE
	field.touch(right)
	var relisted := field.touched.duplicate()
	field.refresh_touched(w, p)
	var again := field.quantity[right]
	field.begin_tick()
	field.touch(right)
	var next_tick := field.touched.duplicate()
	var ok := (listed == PackedInt32Array([1, 0]) and stale == ONE and refreshed == 3 * ONE
		and left_listed == 0 and relisted == PackedInt32Array([1]) and again == 4 * ONE
		and next_tick == PackedInt32Array([1]))
	var msg := ("expected touched [1, 0], quantity[1] %d before and %d after refresh_touched with 0 left listed, "
		+ "[1] when touched again after the refresh and %d after refreshing, [1] in the next tick; got %s, %d / %d, "
		+ "%d left listed, %s, %d, %s") % [
			ONE, 3 * ONE, 4 * ONE, str(listed), stale, refreshed, left_listed, str(relisted), again, str(next_tick)]
	return H.result("gas_field_touch_refresh", ok, msg)


static func _test_keeps_trace() -> Dictionary:
	## There is no dust (R3), so refresh_cell compacts nothing and never writes
	## the world: cell 0 holding steam 1 quantum (the smallest trace) and air
	## ONE at ambient keeps count 2 and its steam slot after a refresh, with
	## quantity ONE + 1 = 1_048_577 and density: masses (1 * 629) >> 20 = 0 and
	## 1258, mean = mul_div(1258, ONE, 1_048_577) = floor(1257.9988) = 1257
	## (one quantum of steam costs the mean a whole unit by the floor), index
	## 1257 at tau ONE (thermal mass 301 + 0, energy e_ambient(301)). Cell 1
	## holding air ONE and a zero-amount steam slot planted by the test (a
	## slot some pass emptied and owes a compact) keeps count 2 too, with
	## quantity ONE, and the world's state_hash is the same before and after
	## refresh_all. Replaces the float field's gas_field_compacts_dust, whose
	## rule is gone. Break: compact in refresh_cell (the hash changes, cell 1
	## at count 1), or treat a one-quantum portion as dust (cell 0 at count 1,
	## quantity ONE).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	w.add_portion(0, H.STEAM, 1, GAS)
	w.add_portion(0, H.AIR, ONE, GAS)
	w.add_portion(1, H.AIR, ONE, GAS)
	w.add_portion(1, H.STEAM, 0, GAS)
	w.reset_energy_ambient(p)
	var before := w.state_hash()
	var field := GasField.new(w)
	field.refresh_all(w, p)
	var after := w.state_hash()
	var steam_slot := w.find_portion(0, H.STEAM, GAS)
	var ok := (w.count[0] == 2 and steam_slot == 0 and field.quantity[0] == ONE + 1 and field.tau[0] == ONE
		and field.density[0] == 1257 and w.count[1] == 2 and field.quantity[1] == ONE and before == after)
	var msg := ("expected cell 0 count 2 with the steam in slot 0, quantity %d, tau ONE, density 1257; cell 1 "
		+ "count 2, quantity %d; the state hash unchanged; got count %d, steam slot %d, quantity %d, tau %d, "
		+ "density %d; count %d, quantity %d; hash unchanged %s") % [
			ONE + 1, ONE, w.count[0], steam_slot, field.quantity[0], field.tau[0], field.density[0], w.count[1],
			field.quantity[1], str(before == after)]
	return H.result("gas_field_keeps_trace", ok, msg)


static func _test_tau_ambient_exact() -> Dictionary:
	## A cell of ONE air created at ambient has tau exactly ONE and capacity
	## ONE (exact arithmetic design 4.3's second worked example, tau as the
	## ambient energy ratio). mass = (ONE * 1258) >> 20 = 1258; thermal mass =
	## (1258 * 251_658) >> 20 = floor(301.92) = 301; set_ambient writes energy
	## e_ambient(301) = (301 * 293 << 16) >> 22 = floor(301 * 293 / 64) =
	## floor(1378.03) = 1378; tau = mul_div(1378, ONE, 1378) = ONE whatever
	## the floor took, where a temperature ratio would read temperature_q =
	## (1378 << 22) / 301 = floor(19_201_830.27) = 19_201_830 (292.9967
	## degrees) against T_AMBIENT_Q 19_202_048 and put the cell at
	## mul_div(19_202_048, ONE, 19_201_830) = floor(1_048_587.9) = 1_048_587, a
	## hair above ONE; capacity = (room ONE * ONE) >> 20 = ONE; pressure =
	## mul_div(ONE, ONE, ONE) = ONE: one unit of ambient air in an empty cell
	## has pressure one. The static tau_of and capacity_of give the same.
	## Break: define tau as the temperature ratio (1_048_587), or shift the
	## capacity product twice (capacity 1).
	var w := CellWorld.new(1, 1)
	var p := H.make_props()
	w.add_portion(0, H.AIR, ONE, GAS)
	w.set_ambient(0, p)
	var field := GasField.new(w)
	field.refresh_all(w, p)
	var tau_static := GasField.tau_of(w, 0, p)
	var capacity_static := GasField.capacity_of(w, 0, p)
	var ok := (w.thermal_mass(0, p) == 301 and w.energy[0] == 1378 and field.tau[0] == ONE
		and field.capacity[0] == ONE and field.pressure(0) == ONE and tau_static == ONE and capacity_static == ONE)
	var msg := ("expected thermal mass 301, energy 1378, tau %d, capacity %d, pressure %d, tau_of %d, capacity_of "
		+ "%d; got %d, %d, %d, %d, %d, %d, %d") % [
			ONE, ONE, ONE, ONE, ONE, w.thermal_mass(0, p), w.energy[0], field.tau[0], field.capacity[0],
			field.pressure(0), tau_static, capacity_static]
	return H.result("field_tau_ambient_exact", ok, msg)


static func _test_tau_hot() -> Dictionary:
	## The same cell of ONE air at energy 2756, twice ambient (1378): tau =
	## mul_div(1378, ONE, 2756) = ONE / 2 = 524_288 exactly, below ONE because
	## the cell is hot; capacity = (ONE * 524_288) >> 20 = 524_288, so the cell
	## holds half the gas at pressure one: pressure = mul_div(ONE, ONE,
	## 524_288) = 2 ONE = 2_097_152. At energy 4134, three times ambient: tau =
	## mul_div(1378, ONE, 4134) = floor(ONE / 3) = floor(349_525.33) = 349_525,
	## capacity 349_525. Break: put actual over ambient (tau 2 ONE at 2756),
	## or leave the shift out of capacity (549_755_813_888).
	var w := CellWorld.new(1, 1)
	var p := H.make_props()
	w.add_portion(0, H.AIR, ONE, GAS)
	w.energy[0] = 2756
	var field := GasField.new(w)
	field.refresh_all(w, p)
	var twice_ok := (field.tau[0] == 524_288 and field.capacity[0] == 524_288 and field.pressure(0) == 2 * ONE
		and GasField.tau_of(w, 0, p) == 524_288 and GasField.capacity_of(w, 0, p) == 524_288)
	var twice := "tau %d, capacity %d, pressure %d, tau_of %d, capacity_of %d" % [
		field.tau[0], field.capacity[0], field.pressure(0), GasField.tau_of(w, 0, p), GasField.capacity_of(w, 0, p)]
	w.energy[0] = 4134
	field.refresh_cell(w, p, 0)
	var thrice_ok := field.tau[0] == 349_525 and field.capacity[0] == 349_525
	var msg := ("expected at 2756: tau 524_288, capacity 524_288, pressure %d, tau_of 524_288, capacity_of 524_288; "
		+ "at 4134: tau 349_525, capacity 349_525; got at 2756: %s; at 4134: tau %d, capacity %d") % [
			2 * ONE, twice, field.tau[0], field.capacity[0]]
	return H.result("field_tau_hot", twice_ok and thrice_ok, msg)


static func _test_capacity_floor() -> Dictionary:
	## A full sand cell with one gas quantum of air, created at ambient: room
	## = max(0, ONE - ONE) = 0, so capacity_of floors the room to R_MIN_Q =
	## floor(ONE / 20) = 52_428: capacity = (52_428 * tau) >> 20 with tau ONE
	## (sand thermal mass 524_287, the air quantum's mass (1 * 1258) >> 20 = 0;
	## e_ambient(524_287) = floor(524_287 * 293 / 64) = 2_400_251 is the
	## energy set_ambient wrote, so tau = mul_div(2_400_251, ONE, 2_400_251) =
	## ONE): capacity 52_428, quantity 1, pressure = mul_div(1, ONE, 52_428) =
	## floor(20.0003) = 20. Break: leave the floor out (capacity 0 and a
	## division by zero in pressure), or floor the room before the max with
	## the wall (a wall's capacity 0).
	var w := CellWorld.new(1, 1)
	var p := H.make_props()
	w.add_portion(0, H.SAND, ONE, POWDER)
	w.add_portion(0, H.AIR, 1, GAS)
	w.set_ambient(0, p)
	var field := GasField.new(w)
	field.refresh_all(w, p)
	var ok := (w.room(0) == 0 and w.energy[0] == 2_400_251 and field.tau[0] == ONE and field.capacity[0] == 52_428
		and GasField.capacity_of(w, 0, p) == 52_428 and field.quantity[0] == 1 and field.pressure(0) == 20
		and CellWorld.R_MIN_Q == 52_428)
	var msg := ("expected room 0, energy 2_400_251, tau %d, capacity 52_428 (capacity_of too), quantity 1, pressure "
		+ "20, R_MIN_Q 52_428; got %d, %d, %d, %d (%d), %d, %d, %d") % [
			ONE, w.room(0), w.energy[0], field.tau[0], field.capacity[0], GasField.capacity_of(w, 0, p),
			field.quantity[0], field.pressure(0), CellWorld.R_MIN_Q]
	return H.result("field_capacity_floor", ok, msg)


static func _test_density_index() -> Dictionary:
	## density_index_of (design 4.1): half air half steam by quantity, 524_288
	## each, at ambient: per-portion masses (524_288 * 1258) >> 20 = 629 and
	## (524_288 * 629) >> 20 = floor(314.5) = 314, mass_sum 943 (one shift
	## over the summed products, (524_288 * 1258 + 524_288 * 629) >> 20 =
	## 989_331_456 >> 20 = floor(943.5), is 943 as well); mean = mul_div(943,
	## ONE, 1_048_576) = 943; index = (943 * tau) >> 20 = 943 with tau ONE
	## (the cell was created at ambient). The masses are floored per portion,
	## as thermal_mass floors them: cell 1 with air 786_432 + steam 524_288
	## (quantity 1_310_720) has masses floor(943.5) = 943 and 314, sum 1257,
	## mean = mul_div(1257, ONE, 1_310_720) = floor(1005.6) = 1005, where one
	## shift over the summed products would give floor(1258) = 1258 and a mean
	## of floor(1006.4) = 1006. Cell 2, empty, has index 0, and cell 3 with
	## sand ONE and no gas has index 0 (quantity 0). Break: shift once over
	## the summed products (1006 for cell 1), or divide by the room-taking
	## amount instead of the gas quantity (cell 1 by zero).
	var w := CellWorld.new(4, 1)
	var p := H.make_props()
	w.add_portion(0, H.AIR, ONE / 2, GAS)
	w.add_portion(0, H.STEAM, ONE / 2, GAS)
	w.add_portion(1, H.AIR, 3 * ONE / 4, GAS)
	w.add_portion(1, H.STEAM, ONE / 2, GAS)
	w.add_portion(3, H.SAND, ONE, POWDER)
	w.reset_energy_ambient(p)
	var field := GasField.new(w)
	field.refresh_all(w, p)
	var statics_agree := true
	for cell in range(w.cell_count):
		statics_agree = statics_agree and GasField.density_index_of(w, p, cell) == field.density[cell]
	var ok := (field.tau[0] == ONE and field.density[0] == 943 and field.quantity[1] == 1_310_720
		and field.tau[1] == ONE and field.density[1] == 1005 and field.density[2] == 0 and field.density[3] == 0
		and statics_agree)
	var msg := ("expected density 943 at tau ONE for cell 0, 1005 at tau ONE for cell 1 (quantity 1_310_720), 0 for "
		+ "cells 2 and 3, density_index_of agreeing; got %d at tau %d, %d at tau %d (quantity %d), %d and %d, "
		+ "agrees %s") % [
			field.density[0], field.tau[0], field.density[1], field.tau[1], field.quantity[1], field.density[2],
			field.density[3], str(statics_agree)]
	return H.result("field_density_index", ok, msg)


static func _test_tau_range() -> Dictionary:
	## The tau row of the range table (exact arithmetic design 4.4): tau =
	## mul_div(e_ambient(cap), ONE, energy) grows as a cell cools, and the
	## two products that take it, the capacity (max(room, R_MIN_Q) * tau, at
	## most ONE * tau) and the density index (mean * tau, the mean at most
	## ONE for a gas no denser than water), stay under 2^63 while tau is
	## under 2^43, which holds down to an energy of e_ambient / 2^23: with
	## energy e_ambient * T / 293 at T degrees absolute, that is T under
	## 293 / 2^23 = 3.5e-5 degrees, which no law reaches (the boundary and the
	## sky reset relax toward ambient, exchanges carry energy in proportion
	## to thermal mass, and nothing cools a cell below ambient beyond
	## rounding, so tau stays near ONE). Driven to that extreme anyway: cell
	## 0, water ONE as liquid (coarse thermal mass ONE, e_ambient 4_800_512,
	## room 0) at energy 1 quantum, has tau = mul_div(4_800_512, ONE, 1) =
	## 4_800_512 << 20 = 5_033_701_670_912, positive and exact (4_800_512 is
	## under 2^23, so the product is under 2^43); capacity = (R_MIN_Q * tau)
	## >> 20 = (52_428 * 5_033_701_670_912) >> 20 = 263_906_911_202_574_336 >>
	## 20 = 251_681_243_136, the product under 2^63; density index 0 (no gas).
	## Cell 1, the same water with air ONE as gas, at energy 1: thermal mass
	## ONE + 301 = 1_048_877, e_ambient (1_048_877 * 19_202_048) >> 22 =
	## 4_801_890, tau 4_801_890 << 20 = 5_035_146_608_640, capacity (52_428 *
	## tau) >> 20 = 251_753_488_920, mean mul_div(1258, ONE, ONE) = 1258,
	## density index (1258 * 5_035_146_608_640) >> 20 = 6_334_214_433_669_120
	## >> 20 = 6_040_777_620, the product under 2^63, and pressure
	## mul_div(ONE, ONE, 251_753_488_920) = 4. The statics agree with the
	## caches. Break: form tau from the temperature (a cell this cold reads
	## temperature_q 0 and divides by zero), or shift the capacity product
	## before multiplying (tau >> 20 * R_MIN_Q differs).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	w.add_portion(0, H.WATER, ONE, LIQUID)
	w.energy[0] = 1
	w.add_portion(1, H.WATER, ONE, LIQUID)
	w.add_portion(1, H.AIR, ONE, GAS)
	w.energy[1] = 1
	var field := GasField.new(w)
	field.refresh_all(w, p)
	var expected: Array[int] = [5_033_701_670_912, 251_681_243_136, 0, 5_035_146_608_640, 251_753_488_920, 6_040_777_620, 4]
	var got: Array[int] = [field.tau[0], field.capacity[0], field.density[0], field.tau[1], field.capacity[1],
		field.density[1], field.pressure(1)]
	var statics: Array[int] = [GasField.tau_of(w, 0, p), GasField.capacity_of(w, 0, p), GasField.density_index_of(w, p, 0),
		GasField.tau_of(w, 1, p), GasField.capacity_of(w, 1, p), GasField.density_index_of(w, p, 1), field.pressure(1)]
	var under := field.tau[0] > 0 and field.tau[0] < (1 << 43) and field.tau[1] > 0 and field.tau[1] < (1 << 43)
	var ok := got == expected and statics == expected and under and w.thermal_mass(1, p) == 1_048_877
	var msg := ("expected [tau, capacity, density] of the water cell then of the water-and-air cell and its pressure %s "
		+ "(the statics the same, both taus positive and under 2^43, cell 1 thermal mass 1_048_877); got %s, "
		+ "statics %s, under %s, thermal mass %d") % [
			str(expected), str(got), str(statics), str(under), w.thermal_mass(1, p)]
	return H.result("field_tau_range", ok, msg)


static func _test_ledger_integers() -> Dictionary:
	## GasLedger holds ints: add_left(5, 7, 3) twice gives left[5] 14,
	## energy_left 6, net(5) 14, energy_net() 6; add_entered(5, 4, 1) brings
	## net(5) to 14 - 4 = 10 and energy_net() to 6 - 1 = 5 with entered[5] 4
	## and energy_entered 1; net(1) of a substance never recorded is 0 - 0 =
	## 0; clear empties both dictionaries and zeroes both energies, so net(5)
	## is 0 again. Every stored value is TYPE_INT. Break: store floats (14.0
	## is TYPE_FLOAT), or net as entered minus left (-10).
	var ledger := GasLedger.new()
	ledger.add_left(5, 7, 3)
	ledger.add_left(5, 7, 3)
	var left_ok := (ledger.left[5] == 14 and ledger.energy_left == 6 and ledger.net(5) == 14
		and ledger.energy_net() == 6 and typeof(ledger.left[5]) == TYPE_INT and typeof(ledger.energy_left) == TYPE_INT)
	var left := "left[5] %s, energy_left %s, net(5) %d, energy_net %d" % [
		str(ledger.left[5]), str(ledger.energy_left), ledger.net(5), ledger.energy_net()]
	ledger.add_entered(5, 4, 1)
	var entered_ok := (ledger.entered[5] == 4 and ledger.energy_entered == 1 and ledger.net(5) == 10
		and ledger.energy_net() == 5 and ledger.net(1) == 0 and typeof(ledger.entered[5]) == TYPE_INT)
	var entered := "entered[5] %s, energy_entered %s, net(5) %d, energy_net %d, net(1) %d" % [
		str(ledger.entered[5]), str(ledger.energy_entered), ledger.net(5), ledger.energy_net(), ledger.net(1)]
	ledger.clear()
	var cleared_ok := (ledger.left.is_empty() and ledger.entered.is_empty() and ledger.energy_left == 0
		and ledger.energy_entered == 0 and ledger.net(5) == 0 and ledger.energy_net() == 0)
	var cleared := "left %s, entered %s, energy_left %d, energy_entered %d, net(5) %d" % [
		str(ledger.left), str(ledger.entered), ledger.energy_left, ledger.energy_entered, ledger.net(5)]
	var msg := ("expected after two add_left(5, 7, 3): left[5] 14, energy_left 6, net(5) 14, energy_net 6, ints; "
		+ "after add_entered(5, 4, 1): entered[5] 4, energy_entered 1, net(5) 10, energy_net 5, net(1) 0; after "
		+ "clear: empty, 0, 0, net(5) 0; got %s; %s; %s") % [left, entered, cleared]
	return H.result("ledger_integers", left_ok and entered_ok and cleared_ok, msg)


static func _test_sole_is_sole_gas() -> Dictionary:
	## The cache sole holds GasPass._sole_gas's figure, the substance of the
	## cell's one gas-owned slot, -1 for none or several, the slot counted
	## whatever its amount. A 7x1 row, each case in a cell of its own:
	## (0,0) nothing: -1; (1,0) air ONE: AIR (1); (2,0) air ONE and steam
	## ONE: two gas slots, -1; (3,0) air ONE and a steam gas slot of amount 0
	## left in place (emptied, not yet compacted, Review Focus 4: count stays
	## 2): two gas-owned slots, -1; (4,0) water ONE as liquid and no gas: -1;
	## (5,0) sand ONE as powder with air 2 * R_MIN_Q = 104_856 in its pores:
	## the air is its one gas slot, AIR (1); (6,0) a wall holding nothing: -1.
	## After refresh_all every cached value equals _sole_gas, and the row is
	## pinned at [-1, 1, -1, -1, -1, 1, -1]. Break: refresh_cell counts a gas
	## slot only when its amount is above 0 ((3,0) cached AIR, _sole_gas -1).
	var w := CellWorld.new(7, 1)
	var p := H.make_props()
	_add(w, 1, 0, H.AIR, ONE, GAS)
	_add(w, 2, 0, H.AIR, ONE, GAS)
	_add(w, 2, 0, H.STEAM, ONE, GAS)
	_add(w, 3, 0, H.AIR, ONE, GAS)
	_add(w, 3, 0, H.STEAM, 0, GAS)
	_add(w, 4, 0, H.WATER, ONE, LIQUID)
	_add(w, 5, 0, H.SAND, ONE, POWDER)
	_add(w, 5, 0, H.AIR, 2 * CellWorld.R_MIN_Q, GAS)
	w.mask[w.idx(6, 0)] = CellWorld.MASK_WALL
	w.reset_energy_ambient(p)
	var f := GasField.new(w)
	f.refresh_all(w, p)
	var agree := true
	var laws := PackedInt32Array()
	for cell in range(w.cell_count):
		agree = agree and f.sole[cell] == GasPass._sole_gas(w, cell)
		laws.append(GasPass._sole_gas(w, cell))
	var expected := PackedInt32Array([-1, H.AIR, -1, -1, -1, H.AIR, -1])
	var ok := agree and f.sole == expected and w.count[w.idx(3, 0)] == 2
	var msg := ("expected sole %s (nothing, air, air and steam, air and a zero steam slot, water, sand with air, "
		+ "wall), equal to _sole_gas cell for cell, the zero slot kept (count 2); got sole %s, _sole_gas %s, "
		+ "agree %s, count %d") % [str(expected), str(f.sole), str(laws), str(agree), w.count[w.idx(3, 0)]]
	return H.result("gas_field_sole_is_sole_gas", ok, msg)


static func _fields_equal(a: GasField, b: GasField) -> bool:
	## Whether two fields hold the same per-cell caches, sole and kinds_changed.
	return (a.kind == b.kind and a.tau == b.tau and a.capacity == b.capacity and a.quantity == b.quantity
		and a.density == b.density and a.perm == b.perm and a.sole == b.sole and a.kinds_changed == b.kinds_changed)


static func _cell_equal(a: GasField, b: GasField, cell: int) -> bool:
	## Whether two fields hold the same caches and sole at one cell.
	return (a.kind[cell] == b.kind[cell] and a.tau[cell] == b.tau[cell] and a.capacity[cell] == b.capacity[cell]
		and a.quantity[cell] == b.quantity[cell] and a.density[cell] == b.density[cell]
		and a.perm[cell] == b.perm[cell] and a.sole[cell] == b.sole[cell])


static func _test_refresh_list_is_refresh_cell() -> Dictionary:
	## refresh_list is refresh_cell's law written a second time in one loop;
	## this test holds the two texts together over a 15x1 row reaching every
	## branch of the law, with permeability_q[SAND] ONE / 2 = 524_288:
	##   (0,0)  wall of iron holding nothing: WALL by mask; thermal mass the
	##          wall term (8_252_293 * 115_343) >> 20 = 907_749, e_ambient =
	##          floor(907_749 * 293 / 64) = 4_155_788, its energy set to twice
	##          that, 8_311_576: tau = mul_div(4_155_788, ONE, 8_311_576) =
	##          524_288 (ONE / 2; without the wall term tau would be ONE)
	##   (1,0)  sky holding air ONE: SKY by mask
	##   (2,0)  sand 917_504 + water LIQ_MIN_Q 131_072: taken ONE, room 0,
	##          liquid exactly LIQ_MIN_Q: CLOSED
	##   (3,0)  sand 917_505 + water LIQ_MIN_Q - 1 = 131_071: room 0, liquid
	##          short by one: not closed; solid 917_505 >= POWDER_SOLID_Q: PILE
	##   (4,0)  water ONE - 1: room 1, liquid above LIQ_MIN_Q: not closed
	##          (room is not 0), solid 0: FREE
	##   (5,0)  sand POWDER_SOLID_Q 524_288 + air ONE / 2 in its pores: PILE
	##   (6,0)  sand 524_287, one quantum short: FREE
	##   (7,0)  sand 314_572 + an iron body slot 314_572: solid 629_144: PILE,
	##          perm = mul_div((314_572 * 524_288) >> 20 = 157_286, ONE,
	##          629_144) = 262_144, the body counting 0 in the numerator
	##   (8,0)  water ONE / 2 (slot 0) + ash ONE / 16 dissolved in it (liquid-
	##          owned, solvent slot 0) + air ONE / 2: the ash takes no room and
	##          is no liquid: room 524_288: FREE
	##   (9,0)  air ONE + steam ONE at 333 K, gas only and hot: thermal mass
	##          301 + 314 = 615, energy floor(615 * 333 / 64) = 3199, tau =
	##          mul_div(floor(615 * 293 / 64) = 2815, ONE, 3199) = 922_707: FREE
	##   (10,0) air ONE with energy 0: tau ONE by the zero-energy rule: FREE
	##   (11,0) empty: thermal mass 0, tau ONE, density 0: FREE
	##   (12,0) water ONE / 16 = 65_536 + a steam bubble 983_040 (liquid-owned,
	##          gas-phase): room 0, the liquid figure 65_536 under LIQ_MIN_Q
	##          (the bubble is not liquid): FREE
	##   (13,0) air ONE + a steam gas slot of amount 0 left in place (emptied,
	##          not yet compacted, Review Focus 4: count stays 2): two gas-owned
	##          slots, so sole is -1, as _sole_gas says (it reads no amount);
	##          room ONE, solid 0: FREE
	##   (14,0) empty (no slot, open mask: thermal mass 0) with energy 1378
	##          written straight into the energy array, as this suite's other
	##          tests write energy (set_ambient would give an empty cell 0):
	##          the tau guard's cap == 0 half gives tau ONE; a guard on the
	##          energy alone would give mul_div(e_ambient(0) = (0 * T_AMBIENT_Q)
	##          >> 22 = 0, ONE, 1378) = 0: FREE
	## so the kinds are pinned at [wall, sky, closed, pile, free, pile, free,
	## pile, free, free, free, free, free, free, free] = [3, 4, 2, 1, 0, 1, 0,
	## 1, 0, 0, 0, 0, 0, 0, 0]. Field A is refreshed cell by cell with
	## refresh_cell, field B by one refresh_list over [0, 1, ..., 14]: every
	## array and kinds_changed (true in both: a fresh field's kinds are -1)
	## are equal, and B equals the static laws and _sole_gas at every cell;
	## tau[0] 524_288, tau[9] 922_707, tau[10] ONE, perm[7] 262_144, sole[13]
	## -1 with count[13] 2, tau[14] ONE with energy[14] 1378. The list's
	## length: field C, refresh_list over the first 3 cells, equals A at cells
	## 0 to 2 and a fresh GasField at every later cell, kinds_changed raised;
	## field D, refresh_list over 0 cells, equals a fresh field whole. Break:
	## the closed rule's >= written > in refresh_list ((2,0) PILE in B, CLOSED
	## in A and kind_of); refresh_list's gas branch counting a slot toward sole
	## only when its amount is above 0 ((13,0) AIR in B, -1 in A); its tau
	## guard without the cap == 0 half ((14,0) tau 0 in B, ONE in A).
	var w := CellWorld.new(15, 1)
	var p := H.make_props()
	p.permeability_q[H.SAND] = ONE / 2
	w.mask[w.idx(0, 0)] = CellWorld.MASK_WALL
	w.wall_substance[w.idx(0, 0)] = H.IRON
	w.mask[w.idx(1, 0)] = CellWorld.MASK_SKY
	_add(w, 1, 0, H.AIR, ONE, GAS)
	_add(w, 2, 0, H.SAND, 7 * ONE / 8, POWDER)
	_add(w, 2, 0, H.WATER, CellWorld.LIQ_MIN_Q, LIQUID)
	_add(w, 3, 0, H.SAND, ONE - CellWorld.LIQ_MIN_Q + 1, POWDER)
	_add(w, 3, 0, H.WATER, CellWorld.LIQ_MIN_Q - 1, LIQUID)
	_add(w, 4, 0, H.WATER, ONE - 1, LIQUID)
	_add(w, 5, 0, H.SAND, PowderPass.POWDER_SOLID_Q, POWDER)
	_add(w, 5, 0, H.AIR, ONE / 2, GAS)
	_add(w, 6, 0, H.SAND, PowderPass.POWDER_SOLID_Q - 1, POWDER)
	_add(w, 7, 0, H.SAND, 314_572, POWDER)
	_add(w, 7, 0, H.IRON, 314_572, BODY)
	var water_slot := w.add_portion(w.idx(8, 0), H.WATER, ONE / 2, LIQUID)
	w.add_portion(w.idx(8, 0), H.ASH, ONE / 16, LIQUID, water_slot)
	_add(w, 8, 0, H.AIR, ONE / 2, GAS)
	_add(w, 9, 0, H.AIR, ONE, GAS)
	_add(w, 9, 0, H.STEAM, ONE, GAS)
	_add(w, 10, 0, H.AIR, ONE, GAS)
	_add(w, 12, 0, H.WATER, ONE / 16, LIQUID)
	_add(w, 12, 0, H.STEAM, 15 * ONE / 16, LIQUID)
	_add(w, 13, 0, H.AIR, ONE, GAS)
	_add(w, 13, 0, H.STEAM, 0, GAS)
	w.reset_energy_ambient(p)
	w.energy[0] = 2 * w.energy[0]
	w.energy[9] = w.energy_at(w.thermal_mass(9, p), 333 << FixedMath.TEMP_SHIFT)
	w.energy[10] = 0
	w.energy[14] = 1378
	var cells := PackedInt32Array()
	for cell in range(w.cell_count):
		cells.append(cell)
	var a := GasField.new(w)
	for cell in range(w.cell_count):
		a.refresh_cell(w, p, cell)
	var b := GasField.new(w)
	b.refresh_list(w, p, cells, w.cell_count)
	var ok := _fields_equal(a, b)
	var laws := true
	for cell in range(w.cell_count):
		laws = (laws and b.kind[cell] == GasField.kind_of(w, p, cell) and b.tau[cell] == GasField.tau_of(w, cell, p)
			and b.capacity[cell] == GasField.capacity_of(w, cell, p) and b.quantity[cell] == w.gas_quantity(cell)
			and b.density[cell] == GasField.density_index_of(w, p, cell)
			and b.perm[cell] == GasField.perm_of(w, p, cell, b.kind[cell])
			and b.sole[cell] == GasPass._sole_gas(w, cell))
	var expected_kind := PackedInt32Array([GasField.KIND_WALL, GasField.KIND_SKY, GasField.KIND_CLOSED,
		GasField.KIND_PILE, GasField.KIND_FREE, GasField.KIND_PILE, GasField.KIND_FREE, GasField.KIND_PILE,
		GasField.KIND_FREE, GasField.KIND_FREE, GasField.KIND_FREE, GasField.KIND_FREE, GasField.KIND_FREE,
		GasField.KIND_FREE, GasField.KIND_FREE])
	var pinned := (b.kind == expected_kind and b.tau[0] == 524_288 and b.tau[9] == 922_707 and b.tau[10] == ONE
		and b.perm[7] == 262_144 and b.kinds_changed and b.sole[13] == -1 and w.count[13] == 2
		and b.tau[14] == ONE and w.energy[14] == 1378 and w.thermal_mass(14, p) == 0)
	var fresh := GasField.new(w)
	var c := GasField.new(w)
	c.refresh_list(w, p, cells, 3)
	var first_three := c.kinds_changed
	for cell in range(w.cell_count):
		first_three = first_three and _cell_equal(c, a if cell < 3 else fresh, cell)
	var d := GasField.new(w)
	d.refresh_list(w, p, cells, 0)
	var none := _fields_equal(d, fresh)
	ok = ok and laws and pinned and first_three and none
	var msg := ("expected kinds %s (wall, sky, closed, pile, free, pile, free, pile, free, free, free, free, free, "
		+ "free, free), field B by refresh_list equal to field A by refresh_cell and to the laws, tau[0] 524_288, "
		+ "tau[9] 922_707, tau[10] %d, perm[7] 262_144, kinds_changed, the zero steam slot's cell (13,0) at sole -1 "
		+ "with count 2, the empty cell holding energy (14,0) at tau %d with energy 1378 and thermal mass 0; the "
		+ "first 3 cells listed alone equal to A there and fresh elsewhere; 0 cells leaving a fresh field; got kinds "
		+ "A %s B %s, A equals B %s, laws %s, tau %d / %d / %d, perm[7] %d, kinds_changed %s, sole[13] %d count %d, "
		+ "tau[14] %d energy %d thermal mass %d; first three %s; none %s") % [
			str(expected_kind), ONE, ONE, str(a.kind), str(b.kind), str(_fields_equal(a, b)), str(laws), b.tau[0],
			b.tau[9], b.tau[10], b.perm[7], str(b.kinds_changed), b.sole[13], w.count[13], b.tau[14], w.energy[14],
			w.thermal_mass(14, p), str(first_three), str(none)]
	return H.result("gas_field_refresh_list_is_refresh_cell", ok, msg)
