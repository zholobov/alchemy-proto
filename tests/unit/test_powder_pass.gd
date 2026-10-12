class_name TestPowderPass
extends RefCounted
## Unit tests for powder movement (spec 6.1).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const DT := CellWorld.TICK_DT


static func run_tests() -> Array:
	return [
		_test_falls_three_cells_per_tick(),
		_test_carry_accumulates(),
		_test_piles_slide_to_the_sides(),
		_test_denser_sinks_through_lighter(),
		_test_gas_moves_back(),
		_test_liquid_handoff(),
		_test_bodies_and_walls_block(),
		_test_edges_and_bottom_row(),
		_test_energy_travels_with_powder(),
		_test_sleeping_chunk_is_skipped(),
		_test_conserves_amount(),
	]


static func _f(v: float) -> String:
	## Float for a result message: six decimals, trailing zeros trimmed
	## (GDScript's % operator has no %g).
	return String.num(v, 6)


static func _column(world: CellWorld, x: int) -> String:
	## Powder amounts down column x as "[a, b, ...]", top row first.
	var parts := PackedStringArray()
	for y in range(world.height):
		parts.append(_f(world.powder_amount(world.idx(x, y))))
	return "[" + ", ".join(parts) + "]"


static func _row(world: CellWorld, y: int) -> String:
	## Powder amounts along row y as "[a, b, ...]", x = 0 first.
	var parts := PackedStringArray()
	for x in range(world.width):
		parts.append(_f(world.powder_amount(world.idx(x, y))))
	return "[" + ", ".join(parts) + "]"


static func _world(w: int, h: int) -> CellWorld:
	return CellWorld.new(w, h)


static func _sand(world: CellWorld, x: int, y: int, amt: float = 1.0) -> void:
	world.add_portion(world.idx(x, y), H.SAND, amt, CellWorld.OWNER_POWDER)


static func _ash(world: CellWorld, x: int, y: int) -> void:
	world.add_portion(world.idx(x, y), H.ASH, 1.0, CellWorld.OWNER_POWDER)


static func _pass() -> PowderPass:
	var p := PowderPass.new()
	p.rng.seed = 7
	return p


static func _test_falls_three_cells_per_tick() -> Dictionary:
	## FALL_SPEED 30 at dt 0.1 is three cells
	var w := _world(4, 6)
	var p := H.make_props()
	_sand(w, 1, 0)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := (is_equal_approx(w.powder_amount(w.idx(1, 3)), 1.0) and w.count[w.idx(1, 0)] == 0
		and w.count[w.idx(1, 1)] == 0 and w.count[w.idx(1, 2)] == 0
		and w.settled[w.idx(1, 3)] == 0)
	var msg := ("expected sand 1 at (1,3), rows 0 to 2 of column 1 empty and (1,3) not settled; "
		+ "got column 1 %s, counts %d/%d/%d, settled %d") % [
			_column(w, 1), w.count[w.idx(1, 0)], w.count[w.idx(1, 1)], w.count[w.idx(1, 2)],
			w.settled[w.idx(1, 3)]]
	return H.result("powder_falls_three", ok, msg)


static func _test_carry_accumulates() -> Dictionary:
	## 1.5 cells per tick: one, then two
	var w := _world(4, 8)
	var p := H.make_props()
	_sand(w, 1, 0)
	var pp := _pass()
	pp.run(w, p, H.all_active(w), 0.05)
	var first := is_equal_approx(w.powder_amount(w.idx(1, 1)), 1.0)
	var after_first := _column(w, 1)
	pp.run(w, p, H.all_active(w), 0.05)
	var second := is_equal_approx(w.powder_amount(w.idx(1, 3)), 1.0)
	var msg := ("expected sand 1 at (1,1) after a 0.05 s tick and 1 at (1,3) after another; "
		+ "got column 1 %s then %s") % [after_first, _column(w, 1)]
	return H.result("powder_carry", first and second, msg)


static func _test_piles_slide_to_the_sides() -> Dictionary:
	## a column of three becomes a row of three
	var w := _world(4, 4)
	var p := H.make_props()
	_sand(w, 1, 3)
	_sand(w, 1, 2)
	_sand(w, 1, 1)
	_pass().run(w, p, H.all_active(w), DT)
	var corners := w.powder_amount(w.idx(0, 3)) + w.powder_amount(w.idx(2, 3))
	var ok := (is_equal_approx(w.powder_amount(w.idx(1, 3)), 1.0) and is_equal_approx(corners, 2.0)
		and w.count[w.idx(1, 1)] == 0 and w.count[w.idx(1, 2)] == 0
		and H.near(H.total_amount(w, H.SAND), 3.0, 1e-6))
	var msg := ("expected sand 1 at (1,3), 2 in the corners (0,3) + (2,3), (1,1) and (1,2) empty, "
		+ "sand total 3; got row 3 %s, corners %s, counts %d/%d, total %s") % [
			_row(w, 3), _f(corners), w.count[w.idx(1, 1)], w.count[w.idx(1, 2)],
			_f(H.total_amount(w, H.SAND))]
	return H.result("powder_piles", ok, msg)


static func _test_denser_sinks_through_lighter() -> Dictionary:
	## sand swaps down through two ash cells, ash rises
	var w := _world(4, 4)
	var p := H.make_props()
	for x in range(4):
		_ash(w, x, 3)
	for x in range(3):
		_ash(w, x, 2)
	_sand(w, 1, 1)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := (is_equal_approx(w.powder_amount(w.idx(1, 3)), 1.0)
		and w.find_portion(w.idx(1, 3), H.SAND, CellWorld.OWNER_POWDER) >= 0
		and w.find_portion(w.idx(1, 2), H.ASH, CellWorld.OWNER_POWDER) >= 0
		and w.find_portion(w.idx(1, 1), H.ASH, CellWorld.OWNER_POWDER) >= 0
		and H.near(H.total_amount(w, H.ASH), 7.0, 1e-6)
		and H.near(H.total_amount(w, H.SAND), 1.0, 1e-6))
	var msg := ("expected powder 1 at (1,3) holding sand, ash at (1,2) and (1,1), ash total 7, "
		+ "sand total 1; got %s at (1,3), sand slot %d, ash slots %d/%d, ash total %s, "
		+ "sand total %s") % [
			_f(w.powder_amount(w.idx(1, 3))),
			w.find_portion(w.idx(1, 3), H.SAND, CellWorld.OWNER_POWDER),
			w.find_portion(w.idx(1, 2), H.ASH, CellWorld.OWNER_POWDER),
			w.find_portion(w.idx(1, 1), H.ASH, CellWorld.OWNER_POWDER),
			_f(H.total_amount(w, H.ASH)), _f(H.total_amount(w, H.SAND))]
	return H.result("powder_sinks_through_lighter", ok, msg)


static func _test_gas_moves_back() -> Dictionary:
	## air in the entered cell moves to the vacated one
	var w := _world(4, 4)
	var p := H.make_props()
	w.add_portion(w.idx(1, 3), H.AIR, 1.0, CellWorld.OWNER_GAS)
	_sand(w, 1, 2)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := (is_equal_approx(w.powder_amount(w.idx(1, 3)), 1.0)
		and is_equal_approx(w.gas_quantity(w.idx(1, 3)), 0.0)
		and is_equal_approx(w.gas_quantity(w.idx(1, 2)), 1.0))
	var msg := ("expected sand 1 and gas 0 at (1,3), gas 1 at (1,2); "
		+ "got sand %s, gas %s at (1,3), gas %s at (1,2)") % [
			_f(w.powder_amount(w.idx(1, 3))), _f(w.gas_quantity(w.idx(1, 3))),
			_f(w.gas_quantity(w.idx(1, 2)))]
	return H.result("powder_gas_back", ok, msg)


static func _test_liquid_handoff() -> Dictionary:
	## powder entering liquid becomes a sediment spawn request
	var w := _world(4, 4)
	var p := H.make_props()
	w.add_portion(w.idx(1, 3), H.WATER, 1.0, CellWorld.OWNER_LIQUID)
	_sand(w, 1, 2)
	w.temperature[w.idx(1, 2)] = 50.0
	_pass().run(w, p, H.all_active(w), DT)
	var ok := w.spawn_requests.size() == 1
	if ok:
		var req: Dictionary = w.spawn_requests[0]
		ok = (int(req["cell"]) == w.idx(1, 3) and int(req["substance"]) == H.SAND
			and int(req["kind"]) == CellWorld.KIND_SEDIMENT
			and is_equal_approx(float(req["amount"]), 1.0)
			and is_equal_approx(float(req["temperature"]), 50.0))
	ok = ok and H.near(H.total_amount(w, H.SAND), 0.0, 1e-6)
	ok = ok and is_equal_approx(w.liquid_amount(w.idx(1, 3)), 1.0)
	var msg := ("expected one request {cell %d, substance %d, kind %d, amount 1, temperature 50}, "
		+ "sand total 0, liquid 1 at (1,3); got %d request(s) %s, sand total %s, liquid %s") % [
			w.idx(1, 3), H.SAND, CellWorld.KIND_SEDIMENT, w.spawn_requests.size(),
			str(w.spawn_requests), _f(H.total_amount(w, H.SAND)),
			_f(w.liquid_amount(w.idx(1, 3)))]
	return H.result("powder_liquid_handoff", ok, msg)


static func _test_bodies_and_walls_block() -> Dictionary:
	## body cells and walls below and diagonal keep powder put
	var w := _world(4, 4)
	var p := H.make_props()
	for x in range(3):
		w.add_portion(w.idx(x, 3), H.IRON, 1.0, CellWorld.OWNER_BODY_BASE)
	_sand(w, 1, 2)
	_pass().run(w, p, H.all_active(w), DT)
	var body_ok := is_equal_approx(w.powder_amount(w.idx(1, 2)), 1.0) and w.settled[w.idx(1, 2)] == 1
	var w2 := _world(4, 4)
	for x in range(3):
		w2.mask[w2.idx(x, 3)] = CellWorld.MASK_WALL
	_sand(w2, 1, 2)
	_pass().run(w2, p, H.all_active(w2), DT)
	var wall_ok := is_equal_approx(w2.powder_amount(w2.idx(1, 2)), 1.0) and w2.settled[w2.idx(1, 2)] == 1
	var msg := ("expected sand 1 at (1,2) and settled over a body row and over a wall row; "
		+ "got body %s settled %d, wall %s settled %d") % [
			_f(w.powder_amount(w.idx(1, 2))), w.settled[w.idx(1, 2)],
			_f(w2.powder_amount(w2.idx(1, 2))), w2.settled[w2.idx(1, 2)]]
	return H.result("powder_blocked", body_ok and wall_ok, msg)


static func _test_edges_and_bottom_row() -> Dictionary:
	## edge grains slide inward only, bottom row stays, nothing is lost
	var w := _world(4, 4)
	var p := H.make_props()
	_sand(w, 0, 3)
	_sand(w, 3, 3)
	_sand(w, 0, 2)
	_sand(w, 3, 2)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := H.near(H.total_amount(w, H.SAND), 4.0, 1e-6)
	ok = ok and is_equal_approx(w.powder_amount(w.idx(0, 3)), 1.0)
	ok = ok and is_equal_approx(w.powder_amount(w.idx(3, 3)), 1.0)
	ok = ok and is_equal_approx(w.powder_amount(w.idx(1, 3)), 1.0)
	ok = ok and is_equal_approx(w.powder_amount(w.idx(2, 3)), 1.0)
	var msg := ("expected sand total 4, row 3 [1, 1, 1, 1]; got total %s, row 3 %s, row 2 %s") % [
		_f(H.total_amount(w, H.SAND)), _row(w, 3), _row(w, 2)]
	return H.result("powder_edges", ok, msg)


static func _test_energy_travels_with_powder() -> Dictionary:
	## hot sand makes the cell it lands in hot
	var w := _world(4, 4)
	var p := H.make_props()
	_sand(w, 1, 2)
	w.temperature[w.idx(1, 2)] = 100.0
	var e0 := H.total_energy(w, p)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := H.near(w.temperature[w.idx(1, 3)], 100.0, 0.1) and H.near(H.total_energy(w, p), e0, 1e-6)
	var msg := ("expected (1,3) at 100 within 0.1 and total energy %s within 1e-6; "
		+ "got %s and %s") % [_f(e0), _f(w.temperature[w.idx(1, 3)]), _f(H.total_energy(w, p))]
	return H.result("powder_energy", ok, msg)


static func _test_sleeping_chunk_is_skipped() -> Dictionary:
	## an inactive chunk is not visited
	var w := _world(4, 4)
	var p := H.make_props()
	_sand(w, 1, 0)
	var s := ChunkSleep.new(w)
	s.begin_tick()
	s.begin_tick()
	_pass().run(w, p, s, DT)
	var ok := is_equal_approx(w.powder_amount(w.idx(1, 0)), 1.0)
	var msg := "expected sand 1 still at (1,0) with every chunk asleep; got column 1 %s" % [
		_column(w, 1)]
	return H.result("powder_sleeps", ok, msg)


static func _test_conserves_amount() -> Dictionary:
	## ten ticks of mixed powders keep every amount
	var w := _world(8, 8)
	var p := H.make_props()
	for x in range(1, 7):
		_sand(w, x, 0)
		_sand(w, x, 1, 0.5)
		_ash(w, x, 2)
	var s := H.all_active(w)
	var pp := _pass()
	for _i in range(10):
		pp.run(w, p, s, DT)
	var ok := (H.near(H.total_amount(w, H.SAND), 9.0, 1e-5)
		and H.near(H.total_amount(w, H.ASH), 6.0, 1e-5))
	var min_amount := 0.0
	for i in range(w.cell_count * CellWorld.SLOTS):
		ok = ok and w.amount[i] >= 0.0
		min_amount = minf(min_amount, w.amount[i])
	var msg := ("expected sand 9 and ash 6 within 1e-5 after ten ticks and no negative amount; "
		+ "got sand %s, ash %s, smallest amount %s") % [
			_f(H.total_amount(w, H.SAND)), _f(H.total_amount(w, H.ASH)), _f(min_amount)]
	return H.result("powder_conserves", ok, msg)
