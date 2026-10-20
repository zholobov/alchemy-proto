class_name TestPowderPassF
extends RefCounted
## Unit tests for powder movement (spec 6.1).

const H := preload("res://tests/unit/cell_test_helpers_f.gd")
const DT := CellWorldF.TICK_DT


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
		_test_handoff_half_liquid(),
		_test_thin_liquid_takes_powder(),
		_test_slow_sink(),
		_test_blocked_carry_zero(),
		_test_edges_deterministic(),
		_test_scan_alternates(),
		_test_handoff_at_liq_min(),
		_test_gas_back_partial(),
		_test_gas_back_overflow(),
		_test_fill_keeps_pore_gas(),
		_test_partial_swap(),
		_test_swap_compacts(),
		_test_body_threshold(),
		_test_settled_clears_on_move(),
		_test_marks_changed_chunks(),
		_test_portions_independent(),
		_test_swap_full_target_no_leak(),
		_test_swapped_up_waits_a_tick(),
		_test_constants(),
	]


static func _f(v: float) -> String:
	## Float for a result message: six decimals, trailing zeros trimmed
	## (GDScript's % operator has no %g).
	return String.num(v, 6)


static func _column(world: CellWorldF, x: int) -> String:
	## Powder amounts down column x as "[a, b, ...]", top row first.
	var parts := PackedStringArray()
	for y in range(world.height):
		parts.append(_f(world.powder_amount(world.idx(x, y))))
	return "[" + ", ".join(parts) + "]"


static func _row(world: CellWorldF, y: int) -> String:
	## Powder amounts along row y as "[a, b, ...]", x = 0 first.
	var parts := PackedStringArray()
	for x in range(world.width):
		parts.append(_f(world.powder_amount(world.idx(x, y))))
	return "[" + ", ".join(parts) + "]"


static func _powder_portions(world: CellWorldF) -> int:
	## Number of powder portions found by scanning every cell's slots.
	var n := 0
	for cell in range(world.cell_count):
		for k in range(world.count[cell]):
			var i := cell * CellWorldF.SLOTS + k
			if world.owner[i] == CellWorldF.OWNER_POWDER and world.amount[i] > 0.0:
				n += 1
	return n


static func _powder_cells(world: CellWorldF) -> String:
	## "(x,y) amount" for every cell holding powder, for a result message.
	var parts := PackedStringArray()
	for cell in range(world.cell_count):
		var a := world.powder_amount(cell)
		if a > 0.0:
			parts.append("(%d,%d) %s" % [world.cell_x(cell), world.cell_y(cell), _f(a)])
	return "[" + ", ".join(parts) + "]"


static func _world(w: int, h: int) -> CellWorldF:
	return CellWorldF.new(w, h)


static func _sand(world: CellWorldF, x: int, y: int, amt: float = 1.0) -> void:
	world.add_portion(world.idx(x, y), H.SAND, amt, CellWorldF.OWNER_POWDER)


static func _ash(world: CellWorldF, x: int, y: int) -> void:
	world.add_portion(world.idx(x, y), H.ASH, 1.0, CellWorldF.OWNER_POWDER)


static func _pass() -> PowderPassF:
	var p := PowderPassF.new()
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
		and w.find_portion(w.idx(1, 3), H.SAND, CellWorldF.OWNER_POWDER) >= 0
		and w.find_portion(w.idx(1, 2), H.ASH, CellWorldF.OWNER_POWDER) >= 0
		and w.find_portion(w.idx(1, 1), H.ASH, CellWorldF.OWNER_POWDER) >= 0
		and H.near(H.total_amount(w, H.ASH), 7.0, 1e-6)
		and H.near(H.total_amount(w, H.SAND), 1.0, 1e-6))
	var msg := ("expected powder 1 at (1,3) holding sand, ash at (1,2) and (1,1), ash total 7, "
		+ "sand total 1; got %s at (1,3), sand slot %d, ash slots %d/%d, ash total %s, "
		+ "sand total %s") % [
			_f(w.powder_amount(w.idx(1, 3))),
			w.find_portion(w.idx(1, 3), H.SAND, CellWorldF.OWNER_POWDER),
			w.find_portion(w.idx(1, 2), H.ASH, CellWorldF.OWNER_POWDER),
			w.find_portion(w.idx(1, 1), H.ASH, CellWorldF.OWNER_POWDER),
			_f(H.total_amount(w, H.ASH)), _f(H.total_amount(w, H.SAND))]
	return H.result("powder_sinks_through_lighter", ok, msg)


static func _test_gas_moves_back() -> Dictionary:
	## air in the entered cell moves to the vacated one, but for the pore gas
	## the filled cell keeps (ruling R23: 0.05 of the 1.0, so 0.95 goes back;
	## plan 1 sent back all of it)
	var w := _world(4, 4)
	var p := H.make_props()
	w.add_portion(w.idx(1, 3), H.AIR, 1.0, CellWorldF.OWNER_GAS)
	_sand(w, 1, 2)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := (is_equal_approx(w.powder_amount(w.idx(1, 3)), 1.0)
		and H.near(w.gas_quantity(w.idx(1, 3)), 0.05, 1e-6)
		and H.near(w.gas_quantity(w.idx(1, 2)), 0.95, 1e-6))
	var msg := ("expected sand 1 and gas 0.05 at (1,3), gas 0.95 at (1,2); "
		+ "got sand %s, gas %s at (1,3), gas %s at (1,2)") % [
			_f(w.powder_amount(w.idx(1, 3))), _f(w.gas_quantity(w.idx(1, 3))),
			_f(w.gas_quantity(w.idx(1, 2)))]
	return H.result("powder_gas_back", ok, msg)


static func _test_liquid_handoff() -> Dictionary:
	## powder entering liquid becomes a sediment spawn request
	var w := _world(4, 4)
	var p := H.make_props()
	w.add_portion(w.idx(1, 3), H.WATER, 1.0, CellWorldF.OWNER_LIQUID)
	_sand(w, 1, 2)
	w.temperature[w.idx(1, 2)] = 50.0
	_pass().run(w, p, H.all_active(w), DT)
	var ok := w.spawn_requests.size() == 1
	if ok:
		var req: Dictionary = w.spawn_requests[0]
		ok = (int(req["cell"]) == w.idx(1, 3) and int(req["substance"]) == H.SAND
			and int(req["kind"]) == CellWorldF.KIND_SEDIMENT
			and is_equal_approx(float(req["amount"]), 1.0)
			and is_equal_approx(float(req["temperature"]), 50.0))
	ok = ok and H.near(H.total_amount(w, H.SAND), 0.0, 1e-6)
	ok = ok and is_equal_approx(w.liquid_amount(w.idx(1, 3)), 1.0)
	var msg := ("expected one request {cell %d, substance %d, kind %d, amount 1, temperature 50}, "
		+ "sand total 0, liquid 1 at (1,3); got %d request(s) %s, sand total %s, liquid %s") % [
			w.idx(1, 3), H.SAND, CellWorldF.KIND_SEDIMENT, w.spawn_requests.size(),
			str(w.spawn_requests), _f(H.total_amount(w, H.SAND)),
			_f(w.liquid_amount(w.idx(1, 3)))]
	return H.result("powder_liquid_handoff", ok, msg)


static func _test_bodies_and_walls_block() -> Dictionary:
	## body cells and walls below and diagonal keep powder put
	var w := _world(4, 4)
	var p := H.make_props()
	for x in range(3):
		w.add_portion(w.idx(x, 3), H.IRON, 1.0, CellWorldF.OWNER_BODY_BASE)
	_sand(w, 1, 2)
	_pass().run(w, p, H.all_active(w), DT)
	var body_ok := is_equal_approx(w.powder_amount(w.idx(1, 2)), 1.0) and w.settled[w.idx(1, 2)] == 1
	var w2 := _world(4, 4)
	for x in range(3):
		w2.mask[w2.idx(x, 3)] = CellWorldF.MASK_WALL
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
	var s := ChunkSleep.new(w.width, w.height)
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
	for i in range(w.cell_count * CellWorldF.SLOTS):
		ok = ok and w.amount[i] >= 0.0
		min_amount = minf(min_amount, w.amount[i])
	var msg := ("expected sand 9 and ash 6 within 1e-5 after ten ticks and no negative amount; "
		+ "got sand %s, ash %s, smallest amount %s") % [
			_f(H.total_amount(w, H.SAND)), _f(H.total_amount(w, H.ASH)), _f(min_amount)]
	return H.result("powder_conserves", ok, msg)


static func _test_handoff_half_liquid() -> Dictionary:
	## liquid at or above LIQ_MIN takes the whole grain as sediment even when the cell has room
	var w := _world(4, 4)
	var p := H.make_props()
	var target := w.idx(1, 3)
	w.add_portion(target, H.WATER, 0.5, CellWorldF.OWNER_LIQUID)
	_sand(w, 1, 2)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := w.spawn_requests.size() == 1
	if ok:
		var req: Dictionary = w.spawn_requests[0]
		ok = (int(req["cell"]) == target and int(req["substance"]) == H.SAND
			and int(req["kind"]) == CellWorldF.KIND_SEDIMENT
			and is_equal_approx(float(req["amount"]), 1.0))
	ok = ok and is_equal_approx(w.powder_amount(target), 0.0)
	ok = ok and is_equal_approx(w.liquid_amount(target), 0.5)
	ok = ok and w.count[w.idx(1, 2)] == 0
	ok = ok and H.near(H.total_amount(w, H.SAND), 0.0, 1e-6)
	var msg := ("expected one request {cell %d, substance %d, kind %d, amount 1} over water 0.5, "
		+ "powder 0 and liquid 0.5 at (1,3), (1,2) empty, sand total 0; got %d request(s) %s, "
		+ "powder %s, liquid %s, (1,2) count %d, sand total %s") % [
			target, H.SAND, CellWorldF.KIND_SEDIMENT, w.spawn_requests.size(),
			str(w.spawn_requests), _f(w.powder_amount(target)), _f(w.liquid_amount(target)),
			w.count[w.idx(1, 2)], _f(H.total_amount(w, H.SAND))]
	return H.result("powder_handoff_half_liquid", ok, msg)


static func _test_thin_liquid_takes_powder() -> Dictionary:
	## liquid below LIQ_MIN does not hand off: the room rule takes 0.9 of the grain as powder
	var w := _world(4, 4)
	var p := H.make_props()
	var target := w.idx(1, 3)
	w.add_portion(target, H.WATER, 0.1, CellWorldF.OWNER_LIQUID)
	_sand(w, 1, 2)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := (w.spawn_requests.size() == 0
		and is_equal_approx(w.powder_amount(target), 0.9)
		and is_equal_approx(w.powder_amount(w.idx(1, 2)), 0.1)
		and is_equal_approx(w.liquid_amount(target), 0.1)
		and H.near(H.total_amount(w, H.SAND), 1.0, 1e-6))
	var msg := ("expected no request over water 0.1, powder 0.9 and liquid 0.1 at (1,3), 0.1 left "
		+ "at (1,2), sand total 1; got %d request(s), powder %s, liquid %s, (1,2) %s, "
		+ "sand total %s") % [
			w.spawn_requests.size(), _f(w.powder_amount(target)), _f(w.liquid_amount(target)),
			_f(w.powder_amount(w.idx(1, 2))), _f(H.total_amount(w, H.SAND))]
	return H.result("powder_thin_liquid_takes_powder", ok, msg)


static func _slow_sink_waiting(w: CellWorldF) -> bool:
	## Sand still at (1,2), the gravel row untouched.
	return (w.find_portion(w.idx(1, 2), H.SAND, CellWorldF.OWNER_POWDER) >= 0
		and is_equal_approx(w.powder_amount(w.idx(1, 2)), 1.0)
		and w.find_portion(w.idx(1, 3), H.SAND, CellWorldF.OWNER_POWDER) < 0
		and is_equal_approx(w.powder_amount(w.idx(1, 3)), 1.0))


static func _test_slow_sink() -> Dictionary:
	## sand over gravel: f = 0.12, a step costs 8.33 cells, so one swap every three ticks
	var w := _world(4, 4)
	var p := H.make_props()
	for x in range(4):
		w.add_portion(w.idx(x, 3), H.GRAVEL, 1.0, CellWorldF.OWNER_POWDER)
	_sand(w, 1, 2)
	w.temperature[w.idx(1, 2)] = 100.0
	var e0 := H.total_energy(w, p)
	var s := H.all_active(w)
	var pp := _pass()
	pp.run(w, p, s, DT)
	var still1 := _slow_sink_waiting(w)
	var carry1 := w.fall_carry[w.idx(1, 2)]
	pp.run(w, p, s, DT)
	var still2 := _slow_sink_waiting(w)
	var carry2 := w.fall_carry[w.idx(1, 2)]
	pp.run(w, p, s, DT)
	var swapped := (w.find_portion(w.idx(1, 3), H.SAND, CellWorldF.OWNER_POWDER) >= 0
		and w.find_portion(w.idx(1, 3), H.GRAVEL, CellWorldF.OWNER_POWDER) < 0
		and w.find_portion(w.idx(1, 2), H.GRAVEL, CellWorldF.OWNER_POWDER) >= 0
		and w.find_portion(w.idx(1, 2), H.SAND, CellWorldF.OWNER_POWDER) < 0
		and is_equal_approx(w.powder_amount(w.idx(1, 3)), 1.0)
		and is_equal_approx(w.powder_amount(w.idx(1, 2)), 1.0))
	var carries := H.near(carry1, 0.36, 1e-3) and H.near(carry2, 0.72, 1e-3)
	var conserved := (H.near(H.total_amount(w, H.SAND), 1.0, 1e-6)
		and H.near(H.total_amount(w, H.GRAVEL), 4.0, 1e-6)
		and H.near(H.total_energy(w, p), e0, 1e-5 * e0))
	var ok := still1 and still2 and swapped and carries and conserved
	var msg := ("expected sand waiting at (1,2) after ticks 1 and 2 with carry 0.36 then 0.72 "
		+ "(within 1e-3), swapped below the gravel after tick 3, sand 1, gravel 4, energy %s "
		+ "within %s; got waiting %s/%s, carry %s/%s, swapped %s, sand %s, gravel %s, "
		+ "energy %s, powder %s") % [
			_f(e0), _f(1e-5 * e0), still1, still2, _f(carry1), _f(carry2), swapped,
			_f(H.total_amount(w, H.SAND)), _f(H.total_amount(w, H.GRAVEL)),
			_f(H.total_energy(w, p)), _powder_cells(w)]
	return H.result("powder_slow_sink", ok, msg)


static func _test_blocked_carry_zero() -> Dictionary:
	## a grain at rest carries nothing into the next tick
	var w := _world(4, 4)
	var p := H.make_props()
	for x in range(4):
		w.mask[w.idx(x, 3)] = CellWorldF.MASK_WALL
	_sand(w, 1, 2)
	var pp := _pass()
	pp.run(w, p, H.all_active(w), DT)
	var carry1 := w.fall_carry[w.idx(1, 2)]
	pp.run(w, p, H.all_active(w), DT)
	var carry2 := w.fall_carry[w.idx(1, 2)]
	var ok := (is_equal_approx(carry1, 0.0) and is_equal_approx(carry2, 0.0)
		and is_equal_approx(w.powder_amount(w.idx(1, 2)), 1.0) and w.settled[w.idx(1, 2)] == 1)
	var msg := ("expected fall_carry 0 after each of two ticks on a wall row, sand 1 at (1,2) "
		+ "settled; got carry %s then %s, sand %s, settled %d") % [
			_f(carry1), _f(carry2), _f(w.powder_amount(w.idx(1, 2))), w.settled[w.idx(1, 2)]]
	return H.result("powder_blocked_carry_zero", ok, msg)


static func _test_edges_deterministic() -> Dictionary:
	## off-grid diagonals are rejected whatever the rng draws: no in-grid candidate accepts
	var p := H.make_props()
	var w1 := _world(1, 4)
	w1.mask[w1.idx(0, 3)] = CellWorldF.MASK_WALL
	_sand(w1, 0, 0)
	_pass().run(w1, p, H.all_active(w1), DT)
	var narrow_ok := (is_equal_approx(w1.powder_amount(w1.idx(0, 2)), 1.0)
		and H.near(H.total_amount(w1, H.SAND), 1.0, 1e-6) and _powder_portions(w1) == 1)
	var w2 := _world(4, 4)
	w2.mask[w2.idx(0, 3)] = CellWorldF.MASK_WALL
	w2.add_portion(w2.idx(1, 3), H.IRON, 1.0, CellWorldF.OWNER_POWDER)
	_sand(w2, 0, 2)
	_pass().run(w2, p, H.all_active(w2), DT)
	var corner_ok := (is_equal_approx(w2.powder_amount(w2.idx(0, 2)), 1.0)
		and H.near(H.total_amount(w2, H.SAND), 1.0, 1e-6)
		and H.near(H.total_amount(w2, H.IRON), 1.0, 1e-6) and _powder_portions(w2) == 2)
	var w3 := _world(4, 4)
	for x in range(4):
		w3.mask[w3.idx(x, 2)] = CellWorldF.MASK_WALL
	w3.mask[w3.idx(0, 1)] = CellWorldF.MASK_WALL
	w3.mask[w3.idx(3, 1)] = CellWorldF.MASK_WALL
	w3.add_portion(w3.idx(1, 1), H.IRON, 1.0, CellWorldF.OWNER_POWDER)
	w3.add_portion(w3.idx(2, 1), H.IRON, 1.0, CellWorldF.OWNER_POWDER)
	_sand(w3, 0, 0)
	_sand(w3, 3, 0)
	_pass().run(w3, p, H.all_active(w3), DT)
	var sky_ok := (is_equal_approx(w3.powder_amount(w3.idx(0, 0)), 1.0)
		and is_equal_approx(w3.powder_amount(w3.idx(3, 0)), 1.0)
		and H.near(H.total_amount(w3, H.SAND), 2.0, 1e-6)
		and H.near(H.total_amount(w3, H.IRON), 2.0, 1e-6) and _powder_portions(w3) == 4)
	var msg := ("expected the 1x4 grain at (0,2) over its wall, the corner grain kept at (0,2) "
		+ "beside denser iron, the sky grains kept at (0,0) and (3,0), every total and portion "
		+ "count unchanged; got 1x4 %s, corner %s, sky %s") % [
			_powder_cells(w1), _powder_cells(w2), _powder_cells(w3)]
	return H.result("powder_edges_deterministic", narrow_ok and corner_ok and sky_ok, msg)


static func _scan_world() -> CellWorldF:
	## Row 3 walled except (1,3); ash at (0,2) and sand at (2,2) both want (1,3).
	## Whichever is scanned first takes it: scanned second, ash is blocked by the
	## denser sand, while sand swaps through ash.
	var w := _world(4, 4)
	for x: int in [0, 2, 3]:
		w.mask[w.idx(x, 3)] = CellWorldF.MASK_WALL
	_ash(w, 0, 2)
	_sand(w, 2, 2)
	return w


static func _test_scan_alternates() -> Dictionary:
	## The x direction alternates each tick: the first run scans x descending
	## (sand at (2,2) first; the ash stays at (0,2)), the second ascending (ash
	## first into (1,3), then the sand swaps through it and the ash ends at
	## (2,2)). Break: stop toggling flip, or scan ascending always.
	var p := H.make_props()
	var pp := _pass()
	var w1 := _scan_world()
	pp.run(w1, p, H.all_active(w1), DT)
	var first_desc := pp.flip
	var ash1 := w1.find_portion(w1.idx(0, 2), H.ASH, CellWorldF.OWNER_POWDER) >= 0
	var sand1 := w1.find_portion(w1.idx(1, 3), H.SAND, CellWorldF.OWNER_POWDER) >= 0
	var w2 := _scan_world()
	pp.run(w2, p, H.all_active(w2), DT)
	var second_asc := not pp.flip
	var ash2 := w2.find_portion(w2.idx(2, 2), H.ASH, CellWorldF.OWNER_POWDER) >= 0
	var sand2 := w2.find_portion(w2.idx(1, 3), H.SAND, CellWorldF.OWNER_POWDER) >= 0
	var ok := first_desc and ash1 and sand1 and second_asc and ash2 and sand2
	ok = ok and H.near(H.total_amount(w1, H.ASH) + H.total_amount(w2, H.ASH), 2.0, 1e-6)
	var msg := ("expected run 1 descending with ash at (0,2) and sand at (1,3), run 2 ascending with ash "
		+ "at (2,2) and sand at (1,3); got run 1 flip %s %s, run 2 flip %s %s") % [
			str(first_desc), _powder_cells(w1), str(not second_asc), _powder_cells(w2)]
	return H.result("powder_scan_alternates", ok, msg)


static func _test_handoff_at_liq_min() -> Dictionary:
	## Liquid at exactly LIQ_MIN (0.125) holds liquid: the whole grain becomes a
	## sediment request at the source temperature although the cell has room
	## 0.875, and a handoff stores carry 0 and leaves the source unsettled.
	## Break: use > LIQ_MIN in _can_enter and _move.
	var w := _world(4, 4)
	var p := H.make_props()
	var target := w.idx(1, 3)
	var src := w.idx(1, 2)
	w.add_portion(target, H.WATER, CellWorldF.LIQ_MIN, CellWorldF.OWNER_LIQUID)
	_sand(w, 1, 2)
	w.temperature[src] = 30.0
	_pass().run(w, p, H.all_active(w), DT)
	var ok := w.spawn_requests.size() == 1
	if ok:
		var req: Dictionary = w.spawn_requests[0]
		ok = (int(req["cell"]) == target and int(req["substance"]) == H.SAND
			and int(req["kind"]) == CellWorldF.KIND_SEDIMENT and is_equal_approx(float(req["amount"]), 1.0)
			and is_equal_approx(float(req["temperature"]), 30.0))
	ok = (ok and H.near(H.total_amount(w, H.SAND), 0.0, 1e-6) and w.count[src] == 0
		and is_equal_approx(w.fall_carry[src], 0.0) and w.settled[src] == 0
		and is_equal_approx(w.powder_amount(target), 0.0))
	var msg := ("expected one request {cell %d, sand, kind %d, amount 1, temperature 30} over water 0.125, "
		+ "sand total 0, source empty with carry 0 and settled 0; got %d request(s) %s, sand total %s, "
		+ "source count %d, carry %s, settled %d, powder at target %s") % [
			target, CellWorldF.KIND_SEDIMENT, w.spawn_requests.size(), str(w.spawn_requests),
			_f(H.total_amount(w, H.SAND)), w.count[src], _f(w.fall_carry[src]), w.settled[src],
			_f(w.powder_amount(target))]
	return H.result("powder_handoff_at_liq_min", ok, msg)


static func _test_gas_back_partial() -> Dictionary:
	## A quarter grain entering a half-full cell (sand 0.5, air 1.0, room 0.5)
	## takes 0.25 and sends back q = 1.0 * 0.25 / 0.5 = 0.5 of air, so the target
	## keeps 0.5 air in 0.25 room: density 2 per unit room before and after.
	## Break: send back the whole gas, or taken instead of taken / r.
	var w := _world(4, 4)
	var p := H.make_props()
	var target := w.idx(1, 3)
	var src := w.idx(1, 2)
	_sand(w, 1, 3, 0.5)
	w.add_portion(target, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	_sand(w, 1, 2, 0.25)
	var density_before := w.gas_quantity(target) / w.room(target)
	_pass().run(w, p, H.all_active(w), DT)
	var density_after := w.gas_quantity(target) / w.room(target)
	var ok := (H.near(w.powder_amount(target), 0.75, 1e-6) and H.near(w.gas_quantity(target), 0.5, 1e-6)
		and H.near(w.gas_quantity(src), 0.5, 1e-6) and is_equal_approx(w.powder_amount(src), 0.0)
		and H.near(density_before, density_after, 1e-5) and H.near(H.total_amount(w, H.AIR), 1.0, 1e-6))
	var msg := ("expected target sand 0.75 and air 0.5, source air 0.5 and no sand, gas density per room "
		+ "unchanged at 2, air total 1; got target sand %s air %s, source air %s sand %s, density %s then %s, "
		+ "air total %s") % [
			_f(w.powder_amount(target)), _f(w.gas_quantity(target)), _f(w.gas_quantity(src)),
			_f(w.powder_amount(src)), _f(density_before), _f(density_after), _f(H.total_amount(w, H.AIR))]
	return H.result("powder_gas_back_partial", ok, msg)


static func _test_gas_back_overflow() -> Dictionary:
	## When the source cannot take the displaced gas (its six slots hold the grain
	## and five other gases), the gas stays where it was, the overflow is counted
	## and nothing is lost: the grain still enters. Break: drop the gas, or skip
	## the move when the push-back fails.
	var w := _world(4, 4)
	var p := H.make_props()
	var src := w.idx(1, 2)
	var target := w.idx(1, 3)
	_sand(w, 1, 2)
	for sub: int in [H.ASH, H.WATER, H.STEAM, H.IRON, H.GRAVEL]:
		w.add_portion(src, sub, 0.1, CellWorldF.OWNER_GAS)
	w.add_portion(target, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := (w.overflow_count == 1 and H.near(w.powder_amount(target), 1.0, 1e-6)
		and H.near(w.gas_quantity(target), 1.0, 1e-6) and w.count[src] == 5
		and H.near(w.gas_quantity(src), 0.5, 1e-6) and H.near(H.total_amount(w, H.AIR), 1.0, 1e-6)
		and H.near(H.total_amount(w, H.SAND), 1.0, 1e-6) and w.find_portion(src, H.AIR, CellWorldF.OWNER_GAS) == -1)
	var msg := ("expected overflow 1, target sand 1 with its air 1 kept, source five gases 0.5 and no air, "
		+ "air total 1, sand total 1; got overflow %d, target sand %s air %s, source count %d gas %s "
		+ "air slot %d, air total %s, sand total %s") % [
			w.overflow_count, _f(w.powder_amount(target)), _f(w.gas_quantity(target)), w.count[src],
			_f(w.gas_quantity(src)), w.find_portion(src, H.AIR, CellWorldF.OWNER_GAS),
			_f(H.total_amount(w, H.AIR)), _f(H.total_amount(w, H.SAND))]
	return H.result("powder_gas_back_overflow", ok, msg)


static func _drop_into_air(amt: float) -> CellWorldF:
	## A 4x4 world with air 1.0 at (1,3) and a sand grain of amt at (1,2),
	## after one pass with every chunk active: the grain lands in the air cell.
	var w := _world(4, 4)
	w.add_portion(w.idx(1, 3), H.AIR, 1.0, CellWorldF.OWNER_GAS)
	_sand(w, 1, 2, amt)
	_pass().run(w, H.make_props(), H.all_active(w), DT)
	return w


static func _test_fill_keeps_pore_gas() -> Dictionary:
	## Ruling R23: a cell gives up gas in proportion to the capacity it loses,
	## 1 - C_after / C_before with C = max(room, R_MIN), so its pressure
	## (GasPassF.pressure: quantity over max(room, R_MIN), tau 1 at ambient) is
	## unchanged. A full grain landing in air 1.0 at pressure 1 sends back
	## 1 - 0.05 / 1 = 0.95 and keeps 0.05, pressure 0.05 / 0.05 = 1; a half
	## grain takes room 0.5 and sends back 1 - 0.5 / 1 = 0.5, plan 1's taken /
	## room, keeping 0.5 at pressure 0.5 / 0.5 = 1. Air total 1 in both.
	## Break: push back taken / room (the full cell ends with no gas).
	var full := _drop_into_air(1.0)
	var half := _drop_into_air(0.5)
	var target := full.idx(1, 3)
	var src := full.idx(1, 2)
	var full_ok := (H.near(full.powder_amount(target), 1.0, 1e-6) and H.near(full.gas_quantity(target), 0.05, 1e-6)
		and H.near(GasPassF.pressure(full, target), 1.0, 1e-5) and H.near(full.gas_quantity(src), 0.95, 1e-6)
		and is_equal_approx(full.powder_amount(src), 0.0) and H.near(H.total_amount(full, H.AIR), 1.0, 1e-6))
	var half_ok := (H.near(half.powder_amount(target), 0.5, 1e-6) and H.near(half.gas_quantity(target), 0.5, 1e-6)
		and H.near(GasPassF.pressure(half, target), 1.0, 1e-5) and H.near(half.gas_quantity(src), 0.5, 1e-6)
		and is_equal_approx(half.powder_amount(src), 0.0) and H.near(H.total_amount(half, H.AIR), 1.0, 1e-6))
	var msg := ("expected the full grain's cell with sand 1, air 0.05 at pressure 1 and 0.95 air back in the vacated "
		+ "cell, the half grain's with sand 0.5, air 0.5 at pressure 1 and 0.5 back, air total 1 in both; got full: "
		+ "sand %s, air %s, pressure %s, back %s, source sand %s, air total %s; half: sand %s, air %s, pressure %s, "
		+ "back %s, source sand %s, air total %s") % [
			_f(full.powder_amount(target)), _f(full.gas_quantity(target)), _f(GasPassF.pressure(full, target)),
			_f(full.gas_quantity(src)), _f(full.powder_amount(src)), _f(H.total_amount(full, H.AIR)),
			_f(half.powder_amount(target)), _f(half.gas_quantity(target)), _f(GasPassF.pressure(half, target)),
			_f(half.gas_quantity(src)), _f(half.powder_amount(src)), _f(H.total_amount(half, H.AIR))]
	return H.result("powder_fill_keeps_pore_gas", full_ok and half_ok, msg)


static func _test_partial_swap() -> Dictionary:
	## Sand 1.0 over a full cell of ash 0.6 and gravel 0.4 (density 0.5 * 0.6 +
	## 2.2 * 0.4 = 1.18 below 2.5, f = 0.528, one step costs 1.89): the swap is
	## min(m, a') = 0.6 with the lightest portion, the ash moves up, and the
	## remaining 0.4 of sand waits. Break: swap the whole grain, or pick the
	## first powder slot instead of the lightest.
	var w := _world(1, 2)
	var p := H.make_props()
	var top := w.idx(0, 0)
	var bottom := w.idx(0, 1)
	_sand(w, 0, 0)
	w.add_portion(bottom, H.ASH, 0.6, CellWorldF.OWNER_POWDER)
	w.add_portion(bottom, H.GRAVEL, 0.4, CellWorldF.OWNER_POWDER)
	_pass().run(w, p, H.all_active(w), DT)
	var sand_top := w.find_portion(top, H.SAND, CellWorldF.OWNER_POWDER)
	var ash_top := w.find_portion(top, H.ASH, CellWorldF.OWNER_POWDER)
	var sand_bottom := w.find_portion(bottom, H.SAND, CellWorldF.OWNER_POWDER)
	var gravel_bottom := w.find_portion(bottom, H.GRAVEL, CellWorldF.OWNER_POWDER)
	var ok := (sand_top >= 0 and ash_top >= 0 and sand_bottom >= 0 and gravel_bottom >= 0
		and w.count[top] == 2 and w.count[bottom] == 2
		and H.near(w.amount[top * CellWorldF.SLOTS + sand_top], 0.4, 1e-6)
		and H.near(w.amount[top * CellWorldF.SLOTS + ash_top], 0.6, 1e-6)
		and H.near(w.amount[bottom * CellWorldF.SLOTS + sand_bottom], 0.6, 1e-6)
		and H.near(w.amount[bottom * CellWorldF.SLOTS + gravel_bottom], 0.4, 1e-6)
		and w.find_portion(bottom, H.ASH, CellWorldF.OWNER_POWDER) == -1
		and H.near(H.total_amount(w, H.SAND), 1.0, 1e-6) and H.near(H.total_amount(w, H.ASH), 0.6, 1e-6)
		and H.near(H.total_amount(w, H.GRAVEL), 0.4, 1e-6))
	var msg := ("expected top sand 0.4 and ash 0.6 (count 2), bottom sand 0.6 and gravel 0.4 (count 2), "
		+ "no ash below, totals sand 1, ash 0.6, gravel 0.4; got top count %d [sand slot %d, ash slot %d], "
		+ "bottom count %d [sand slot %d, gravel slot %d, ash slot %d], top %s, bottom %s, totals %s / %s / %s") % [
			w.count[top], sand_top, ash_top, w.count[bottom], sand_bottom, gravel_bottom,
			w.find_portion(bottom, H.ASH, CellWorldF.OWNER_POWDER), _f(w.powder_amount(top)),
			_f(w.powder_amount(bottom)), _f(H.total_amount(w, H.SAND)), _f(H.total_amount(w, H.ASH)),
			_f(H.total_amount(w, H.GRAVEL))]
	return H.result("powder_partial_swap", ok, msg)


static func _test_swap_compacts() -> Dictionary:
	## A full swap leaves both cells compacted (one portion each, no empty slot),
	## with the sand's 100 degrees travelling down and the ash's 20 up, energy
	## conserved. Break: skip compact(dst) in the swap branch.
	var w := _world(1, 2)
	var p := H.make_props()
	var top := w.idx(0, 0)
	var bottom := w.idx(0, 1)
	_sand(w, 0, 0)
	w.temperature[top] = 100.0
	_ash(w, 0, 1)
	var e0 := H.total_energy(w, p)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := (w.count[top] == 1 and w.count[bottom] == 1
		and w.find_portion(top, H.ASH, CellWorldF.OWNER_POWDER) == 0
		and w.find_portion(bottom, H.SAND, CellWorldF.OWNER_POWDER) == 0
		and H.near(w.temperature[bottom], 100.0, 0.01) and H.near(w.temperature[top], 20.0, 0.01)
		and H.near(H.total_energy(w, p), e0, 1e-6))
	var msg := ("expected count 1 / 1 with ash on top at 20 and sand below at 100, energy %s; "
		+ "got count %d / %d, ash top slot %d, sand bottom slot %d, %s / %s, energy %s") % [
			_f(e0), w.count[top], w.count[bottom], w.find_portion(top, H.ASH, CellWorldF.OWNER_POWDER),
			w.find_portion(bottom, H.SAND, CellWorldF.OWNER_POWDER), _f(w.temperature[top]),
			_f(w.temperature[bottom]), _f(H.total_energy(w, p))]
	return H.result("powder_swap_compacts", ok, msg)


static func _test_body_threshold() -> Dictionary:
	## Body coverage at exactly BODY_SOLID (0.5) blocks although half the cell is
	## free; coverage 0.4 leaves room 0.6 and the grain takes it. Break: use >
	## BODY_SOLID in _can_enter.
	var p := H.make_props()
	var w := _world(1, 4)
	w.add_portion(w.idx(0, 3), H.IRON, 0.5, CellWorldF.OWNER_BODY_BASE)
	_sand(w, 0, 2)
	_pass().run(w, p, H.all_active(w), DT)
	var blocked := (is_equal_approx(w.powder_amount(w.idx(0, 2)), 1.0) and w.settled[w.idx(0, 2)] == 1
		and is_equal_approx(w.powder_amount(w.idx(0, 3)), 0.0))
	var w2 := _world(1, 4)
	w2.add_portion(w2.idx(0, 3), H.IRON, 0.4, CellWorldF.OWNER_BODY_BASE)
	_sand(w2, 0, 2)
	_pass().run(w2, p, H.all_active(w2), DT)
	var entered := (H.near(w2.powder_amount(w2.idx(0, 3)), 0.6, 1e-6)
		and H.near(w2.powder_amount(w2.idx(0, 2)), 0.4, 1e-6))
	var ok := blocked and entered and is_equal_approx(PowderPassF.BODY_SOLID, 0.5)
	var msg := ("expected the grain blocked and settled over body 0.5, and 0.6 entering over body 0.4 with "
		+ "0.4 left; got over 0.5 column %s settled %d, over 0.4 column %s, BODY_SOLID %s") % [
			_column(w, 0), w.settled[w.idx(0, 2)], _column(w2, 0), _f(PowderPassF.BODY_SOLID)]
	return H.result("powder_body_threshold", ok, msg)


static func _test_settled_clears_on_move() -> Dictionary:
	## settled is set on a grain that did not move, cleared for both cells when
	## it moves, and set again once it rests. Break: never clear settled in _mark.
	var p := H.make_props()
	var w := _world(1, 4)
	w.mask[w.idx(0, 3)] = CellWorldF.MASK_WALL
	_sand(w, 0, 2)
	var pp := _pass()
	pp.run(w, p, H.all_active(w), DT)
	var rested := w.settled[w.idx(0, 2)]
	w.mask[w.idx(0, 3)] = CellWorldF.MASK_OPEN
	pp.run(w, p, H.all_active(w), DT)
	var moved_src := w.settled[w.idx(0, 2)]
	var moved_dst := w.settled[w.idx(0, 3)]
	var fell := is_equal_approx(w.powder_amount(w.idx(0, 3)), 1.0)
	pp.run(w, p, H.all_active(w), DT)
	var rested_again := w.settled[w.idx(0, 3)]
	var ok := rested == 1 and moved_src == 0 and moved_dst == 0 and fell and rested_again == 1
	var msg := ("expected settled 1 over the wall, 0 at both cells the tick it falls (sand 1 at (0,3)), "
		+ "1 again a tick later; got %d, then %d / %d with sand %s at (0,3), then %d") % [
			rested, moved_src, moved_dst, _f(w.powder_amount(w.idx(0, 3))), rested_again]
	return H.result("powder_settled_clears_on_move", ok, msg)


static func _test_marks_changed_chunks() -> Dictionary:
	## Both cells of a step mark their chunks changed: a grain falling from (1,6)
	## to (1,9) in a 16x16 world marks chunks 0 and 2, not 1 and 3.
	## Break: drop the mark_cell calls in _mark.
	var p := H.make_props()
	var w := _world(16, 16)
	_sand(w, 1, 6)
	var s := ChunkSleep.new(w.width, w.height)
	s.begin_tick()
	_pass().run(w, p, s, DT)
	var ok := (s.changed[0] == 1 and s.changed[2] == 1 and s.changed[1] == 0 and s.changed[3] == 0
		and is_equal_approx(w.powder_amount(w.idx(1, 9)), 1.0))
	var msg := "expected changed [1, 0, 1, 0] and sand 1 at (1,9); got [%d, %d, %d, %d], column 1 %s" % [
		s.changed[0], s.changed[1], s.changed[2], s.changed[3], _column(w, 1)]
	return H.result("powder_marks_changed_chunks", ok, msg)


static func _test_portions_independent() -> Dictionary:
	## Each powder portion moves on its own: sand 0.5 and ash 0.5 sharing a cell
	## both fall three cells and land together. Break: process only slot 0.
	var p := H.make_props()
	var w := _world(1, 4)
	_sand(w, 0, 0, 0.5)
	w.add_portion(w.idx(0, 0), H.ASH, 0.5, CellWorldF.OWNER_POWDER)
	_pass().run(w, p, H.all_active(w), DT)
	var bottom := w.idx(0, 3)
	var ok := (w.count[w.idx(0, 0)] == 0 and w.count[bottom] == 2
		and w.find_portion(bottom, H.SAND, CellWorldF.OWNER_POWDER) >= 0
		and w.find_portion(bottom, H.ASH, CellWorldF.OWNER_POWDER) >= 0
		and is_equal_approx(w.powder_amount(bottom), 1.0)
		and H.near(H.total_amount(w, H.SAND), 0.5, 1e-6) and H.near(H.total_amount(w, H.ASH), 0.5, 1e-6))
	var msg := ("expected (0,0) empty and (0,3) holding sand 0.5 and ash 0.5 (count 2); got (0,0) count %d, "
		+ "(0,3) count %d powder %s, sand slot %d, ash slot %d, totals sand %s ash %s") % [
			w.count[w.idx(0, 0)], w.count[bottom], _f(w.powder_amount(bottom)),
			w.find_portion(bottom, H.SAND, CellWorldF.OWNER_POWDER),
			w.find_portion(bottom, H.ASH, CellWorldF.OWNER_POWDER), _f(H.total_amount(w, H.SAND)),
			_f(H.total_amount(w, H.ASH))]
	return H.result("powder_portions_independent", ok, msg)


static func _test_constants() -> Dictionary:
	## The 6.1 constants: FALL_SPEED 30 cells/s, POWDER_SOLID and BODY_SOLID 0.5,
	## LIQ_MIN 0.125 on the world. Break: change any value.
	var ok := (is_equal_approx(PowderPassF.FALL_SPEED, 30.0) and is_equal_approx(PowderPassF.POWDER_SOLID, 0.5)
		and is_equal_approx(PowderPassF.BODY_SOLID, 0.5) and is_equal_approx(CellWorldF.LIQ_MIN, 0.125))
	var msg := "expected FALL_SPEED 30, POWDER_SOLID 0.5, BODY_SOLID 0.5, LIQ_MIN 0.125; got %s, %s, %s, %s" % [
		_f(PowderPassF.FALL_SPEED), _f(PowderPassF.POWDER_SOLID), _f(PowderPassF.BODY_SOLID), _f(CellWorldF.LIQ_MIN)]
	return H.result("powder_constants", ok, msg)


static func _test_swap_full_target_no_leak() -> Dictionary:
	## A swap into a cell whose six slots hold no portion of the sinking
	## substance is refused before anything moves: sand 1.0 at 100 degrees over
	## ash 0.5 + gravel 0.5 (room 0, density 1.35, lighter than sand) with air,
	## water, steam and iron 0.1 as gas filling the other four slots. Nothing is
	## mutated: amounts, slot counts and temperatures unchanged, overflow 0,
	## total energy unchanged within 1e-6 relative. With the old rollback the
	## ash went up at 20, mixed with the sand left at 100 and came back at the
	## mixed temperature, as did the sand's in-flight energy: 55.40 to 52.07 in
	## one tick, with the overflow counted. Break: move first and check after.
	var w := _world(1, 2)
	var p := H.make_props()
	var top := w.idx(0, 0)
	var bottom := w.idx(0, 1)
	_sand(w, 0, 0)
	w.temperature[top] = 100.0
	w.add_portion(bottom, H.ASH, 0.5, CellWorldF.OWNER_POWDER)
	w.add_portion(bottom, H.GRAVEL, 0.5, CellWorldF.OWNER_POWDER)
	for sub: int in [H.AIR, H.WATER, H.STEAM, H.IRON]:
		w.add_portion(bottom, sub, 0.1, CellWorldF.OWNER_GAS)
	var e0 := H.total_energy(w, p)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := (w.count[bottom] == CellWorldF.SLOTS and w.count[top] == 1 and w.overflow_count == 0
		and w.find_portion(top, H.SAND, CellWorldF.OWNER_POWDER) == 0
		and H.near(w.powder_amount(top), 1.0, 1e-6) and H.near(w.powder_amount(bottom), 1.0, 1e-6)
		and w.find_portion(bottom, H.SAND, CellWorldF.OWNER_POWDER) == -1
		and w.find_portion(top, H.ASH, CellWorldF.OWNER_POWDER) == -1
		and H.near(w.temperature[top], 100.0, 1e-4) and H.near(w.temperature[bottom], 20.0, 1e-4)
		and H.near(H.total_energy(w, p), e0, 1e-6 * e0))
	var msg := ("expected sand 1 kept at (0,0) at 100 (count 1), the bottom's six slots and powder 1 kept at 20, "
		+ "no sand below and no ash above, overflow 0, energy %s within %s; got top count %d powder %s at %s "
		+ "(ash slot %d), bottom count %d powder %s at %s (sand slot %d), overflow %d, energy %s") % [
			_f(e0), String.num_scientific(1e-6 * e0), w.count[top], _f(w.powder_amount(top)), _f(w.temperature[top]),
			w.find_portion(top, H.ASH, CellWorldF.OWNER_POWDER), w.count[bottom], _f(w.powder_amount(bottom)),
			_f(w.temperature[bottom]), w.find_portion(bottom, H.SAND, CellWorldF.OWNER_POWDER), w.overflow_count,
			_f(H.total_energy(w, p))]
	return H.result("powder_swap_full_target_no_leak", ok, msg)


static func _test_swapped_up_waits_a_tick() -> Dictionary:
	## Only the slots a cell held when its processing began are stepped: the ash
	## swapped up into (1,1) by the sand sinking out of it gets no budget of its
	## own in the same tick although (2,2) is open below it; it falls there on
	## the next tick. Break: read world.count[cell] in the loop condition.
	var w := _world(3, 3)
	var p := H.make_props()
	_sand(w, 1, 1)
	_ash(w, 1, 2)
	_ash(w, 0, 2)
	var pp := _pass()
	pp.run(w, p, H.all_active(w), DT)
	var waited := (w.find_portion(w.idx(1, 1), H.ASH, CellWorldF.OWNER_POWDER) >= 0
		and is_equal_approx(w.powder_amount(w.idx(1, 1)), 1.0)
		and w.find_portion(w.idx(1, 2), H.SAND, CellWorldF.OWNER_POWDER) >= 0
		and w.count[w.idx(2, 2)] == 0)
	var after_first := _powder_cells(w)
	pp.run(w, p, H.all_active(w), DT)
	var fell := (w.count[w.idx(1, 1)] == 0 and is_equal_approx(w.powder_amount(w.idx(2, 2)), 1.0)
		and w.find_portion(w.idx(2, 2), H.ASH, CellWorldF.OWNER_POWDER) >= 0)
	var ok := waited and fell and H.near(H.total_amount(w, H.ASH), 2.0, 1e-6) and H.near(H.total_amount(w, H.SAND), 1.0, 1e-6)
	var msg := ("expected the ash swapped up to (1,1) to stay there this tick (sand at (1,2), (2,2) empty) and to "
		+ "fall to (2,2) on the next; got %s then %s") % [after_first, _powder_cells(w)]
	return H.result("powder_swapped_up_waits_a_tick", ok, msg)
