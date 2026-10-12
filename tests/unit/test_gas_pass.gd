class_name TestGasPass
extends RefCounted
## Unit tests for the atmosphere gas pass (spec 6.5).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const DT := CellWorld.TICK_DT
const NO_SKY: PackedInt32Array = []


static func run_tests() -> Array:
	return [
		_test_pressure_definition(),
		_test_pressure_flattens_and_conserves(),
		_test_light_gas_rises_through_heavy(),
		_test_hot_air_convects(),
		_test_diffusion_mixes_sideways(),
		_test_walls_block(),
		_test_trapped_gas_becomes_request(),
		_test_sky_relaxes(),
		_test_dust_is_compacted(),
		_test_sleeping_chunk_is_skipped(),
		_test_trapped_mixture(),
		_test_trace_diffuses(),
	]


static func _f(v: float) -> String:
	## Float for a result message: six decimals, trailing zeros trimmed
	## (GDScript's % operator has no %g).
	return String.num(v, 6)


static func _gas(world: CellWorld, x: int, y: int, sub: int, q: float) -> void:
	world.add_portion(world.idx(x, y), sub, q, CellWorld.OWNER_GAS)


static func _gas_of(world: CellWorld, x: int, y: int, sub: int) -> float:
	var c := world.idx(x, y)
	var s := world.find_portion(c, sub, CellWorld.OWNER_GAS)
	return 0.0 if s < 0 else world.amount[c * CellWorld.SLOTS + s]


static func _smallest_portion(world: CellWorld, sub: int) -> float:
	## Smallest surviving portion of sub over every cell's live slots; INF when none.
	var smallest := INF
	for cell in range(world.cell_count):
		for k in range(world.count[cell]):
			var i := cell * CellWorld.SLOTS + k
			if world.substance[i] == sub:
				smallest = minf(smallest, world.amount[i])
	return smallest


static func _test_pressure_definition() -> Dictionary:
	## pressure 1 at ambient; doubles at 313 or in half the room
	var w := CellWorld.new(2, 1)
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.AIR, 1.0)
	w.temperature[w.idx(1, 0)] = 313.0
	var p_ambient := GasPass.pressure(w, w.idx(0, 0))
	var p_hot := GasPass.pressure(w, w.idx(1, 0))
	var ok := is_equal_approx(GasPass.pressure(w, w.idx(0, 0)), 1.0)
	ok = ok and H.near(GasPass.pressure(w, w.idx(1, 0)), 2.0, 1e-5)
	w.add_portion(w.idx(0, 0), H.SAND, 0.5, CellWorld.OWNER_POWDER)
	var p_half := GasPass.pressure(w, w.idx(0, 0))
	ok = ok and H.near(GasPass.pressure(w, w.idx(0, 0)), 2.0, 1e-5)
	var msg := ("expected pressure 1 for one unit of ambient air, 2 at 313 degrees and 2 in half "
		+ "the room (within 1e-5); got %s / %s / %s") % [_f(p_ambient), _f(p_hot), _f(p_half)]
	return H.result("gas_pressure_definition", ok, msg)


static func _test_pressure_flattens_and_conserves() -> Dictionary:
	## a puff spreads to a uniform 0.125 per cell
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2.0)
	var s := H.all_active(w)
	var gp := GasPass.new()
	for _i in range(100):
		gp.run(w, p, NO_SKY, s, DT)
	var lo := 10.0
	var hi := 0.0
	for cell in range(w.cell_count):
		lo = minf(lo, w.gas_quantity(cell))
		hi = maxf(hi, w.gas_quantity(cell))
	var ok := H.near(H.total_amount(w, H.AIR), 2.0, 1e-5) and hi - lo < 0.02
	var msg := ("expected air total 2 within 1e-5 and a spread below 0.02 after 100 ticks; "
		+ "got total %s, min %s, max %s, spread %s") % [
			_f(H.total_amount(w, H.AIR)), _f(lo), _f(hi), _f(hi - lo)]
	return H.result("gas_pressure_flattens", ok, msg)


static func _test_light_gas_rises_through_heavy() -> Dictionary:
	## steam under air ends mostly on top, against diffusion
	var w := CellWorld.new(1, 2)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 1, H.STEAM, 1.0)
	var s := H.all_active(w)
	var gp := GasPass.new()
	for _i in range(100):
		gp.run(w, p, NO_SKY, s, DT)
	var ok := _gas_of(w, 0, 0, H.STEAM) > 0.6 and _gas_of(w, 0, 1, H.AIR) > 0.6
	ok = ok and H.near(H.total_amount(w, H.AIR) + H.total_amount(w, H.STEAM), 2.0, 1e-5)
	var msg := ("expected steam above 0.6 at (0,0) and air above 0.6 at (0,1) after 100 ticks, "
		+ "air plus steam 2 within 1e-5; got steam %s, air %s, total %s") % [
			_f(_gas_of(w, 0, 0, H.STEAM)), _f(_gas_of(w, 0, 1, H.AIR)),
			_f(H.total_amount(w, H.AIR) + H.total_amount(w, H.STEAM))]
	return H.result("gas_light_rises", ok, msg)


static func _test_hot_air_convects() -> Dictionary:
	## hot air below carries energy upward
	var w := CellWorld.new(1, 2)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 1, H.AIR, 1.0)
	w.temperature[w.idx(0, 1)] = 100.0
	var e0 := H.total_energy(w, p)
	GasPass.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var ok := (w.temperature[w.idx(0, 0)] > 20.0 and w.temperature[w.idx(0, 1)] < 100.0
		and H.near(H.total_energy(w, p), e0, 1e-6))
	var msg := ("expected (0,0) above 20 and (0,1) below 100 after one tick, energy %s within 1e-6; "
		+ "got %s / %s, energy %s") % [
			_f(e0), _f(w.temperature[w.idx(0, 0)]), _f(w.temperature[w.idx(0, 1)]),
			_f(H.total_energy(w, p))]
	return H.result("gas_convection", ok, msg)


static func _test_diffusion_mixes_sideways() -> Dictionary:
	## side by side gases mix to half and half
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.STEAM, 1.0)
	var s := H.all_active(w)
	var gp := GasPass.new()
	for _i in range(100):
		gp.run(w, p, NO_SKY, s, DT)
	var ok := H.near(_gas_of(w, 0, 0, H.AIR), 0.5, 0.05) and H.near(_gas_of(w, 1, 0, H.STEAM), 0.5, 0.05)
	ok = ok and H.near(H.total_amount(w, H.AIR), 1.0, 1e-5)
	var msg := ("expected air 0.5 at (0,0) and steam 0.5 at (1,0) within 0.05 after 100 ticks, "
		+ "air total 1 within 1e-5; got air %s, steam %s, air total %s") % [
			_f(_gas_of(w, 0, 0, H.AIR)), _f(_gas_of(w, 1, 0, H.STEAM)), _f(H.total_amount(w, H.AIR))]
	return H.result("gas_diffusion", ok, msg)


static func _test_walls_block() -> Dictionary:
	## no gas crosses or enters a wall
	var w := CellWorld.new(3, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2.0)
	w.mask[w.idx(1, 0)] = CellWorld.MASK_WALL
	var s := H.all_active(w)
	var gp := GasPass.new()
	for _i in range(10):
		gp.run(w, p, NO_SKY, s, DT)
	var ok := is_equal_approx(w.gas_quantity(w.idx(0, 0)), 2.0) and w.count[w.idx(1, 0)] == 0
	ok = ok and w.count[w.idx(2, 0)] == 0
	var msg := ("expected gas 2 at (0,0), nothing in the wall (1,0) and nothing at (2,0) after "
		+ "10 ticks; got %s, counts %d / %d") % [
			_f(w.gas_quantity(w.idx(0, 0))), w.count[w.idx(1, 0)], w.count[w.idx(2, 0)]]
	return H.result("gas_walls_block", ok, msg)


static func _test_trapped_gas_becomes_request() -> Dictionary:
	## gas in a full liquid cell becomes a gas spawn request
	var w := CellWorld.new(1, 1)
	var p := H.make_props()
	w.add_portion(0, H.WATER, 1.0, CellWorld.OWNER_LIQUID)
	_gas(w, 0, 0, H.AIR, 0.5)
	w.temperature[0] = 30.0
	GasPass.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var ok := w.spawn_requests.size() == 1 and is_equal_approx(w.gas_quantity(0), 0.0)
	if ok:
		var req: Dictionary = w.spawn_requests[0]
		ok = (int(req["kind"]) == CellWorld.KIND_GAS and int(req["substance"]) == H.AIR
			and is_equal_approx(float(req["amount"]), 0.5) and is_equal_approx(float(req["temperature"]), 30.0))
	var msg := ("expected one request {cell 0, substance %d, kind %d, amount 0.5, temperature 30} "
		+ "and gas 0 left; got %d request(s) %s, gas %s") % [
			H.AIR, CellWorld.KIND_GAS, w.spawn_requests.size(), str(w.spawn_requests),
			_f(w.gas_quantity(0))]
	return H.result("gas_trapped", ok, msg)


static func _test_sky_relaxes() -> Dictionary:
	## a sky cell moves halfway to ambient air per tick at SKY_RATE 5
	var w := CellWorld.new(1, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.STEAM, 1.0)
	w.temperature[0] = 100.0
	GasPass.new().run(w, p, PackedInt32Array([0]), H.all_active(w), DT)
	var ok := (H.near(_gas_of(w, 0, 0, H.STEAM), 0.5, 1e-6) and H.near(_gas_of(w, 0, 0, H.AIR), 0.5, 1e-6)
		and H.near(w.temperature[0], 60.0, 1e-6))
	var msg := ("expected steam 0.5, air 0.5 and 60 degrees within 1e-6 after one sky tick; "
		+ "got steam %s, air %s, %s degrees") % [
			_f(_gas_of(w, 0, 0, H.STEAM)), _f(_gas_of(w, 0, 0, H.AIR)), _f(w.temperature[0])]
	return H.result("gas_sky", ok, msg)


static func _test_dust_is_compacted() -> Dictionary:
	## a quantity below AMOUNT_EPS does not keep its slot
	var w := CellWorld.new(3, 3)
	var p := H.make_props()
	_gas(w, 1, 1, H.STEAM, 1e-8)
	GasPass.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var ok := w.count[w.idx(1, 1)] == 0
	var msg := "expected no portion left at (1,1) after one tick; got count %d, gas %s" % [
		w.count[w.idx(1, 1)], _f(w.gas_quantity(w.idx(1, 1)))]
	return H.result("gas_dust_compacted", ok, msg)


static func _test_sleeping_chunk_is_skipped() -> Dictionary:
	## an inactive chunk exchanges nothing
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2.0)
	var s := ChunkSleep.new(w)
	s.begin_tick()
	s.begin_tick()
	GasPass.new().run(w, p, NO_SKY, s, DT)
	var ok := is_equal_approx(w.gas_quantity(w.idx(0, 0)), 2.0)
	var msg := "expected gas 2 still at (0,0) with every chunk asleep; got %s, air total %s" % [
		_f(w.gas_quantity(w.idx(0, 0))), _f(H.total_amount(w, H.AIR))]
	return H.result("gas_sleeps", ok, msg)


static func _test_trapped_mixture() -> Dictionary:
	## a closed cell's gas mixture leaves as one request per substance, nothing relabelled
	var w := CellWorld.new(1, 1)
	var p := H.make_props()
	w.add_portion(0, H.WATER, 1.0, CellWorld.OWNER_LIQUID)
	_gas(w, 0, 0, H.AIR, 0.3)
	_gas(w, 0, 0, H.STEAM, 0.5)
	w.temperature[0] = 60.0
	GasPass.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var air_requests := 0
	var steam_requests := 0
	var other_requests := 0
	for req in w.spawn_requests:
		var gas_at_60 := int(req["kind"]) == CellWorld.KIND_GAS and is_equal_approx(float(req["temperature"]), 60.0)
		if gas_at_60 and int(req["substance"]) == H.AIR and is_equal_approx(float(req["amount"]), 0.3):
			air_requests += 1
		elif gas_at_60 and int(req["substance"]) == H.STEAM and is_equal_approx(float(req["amount"]), 0.5):
			steam_requests += 1
		else:
			other_requests += 1
	var ok := (w.spawn_requests.size() == 2 and air_requests == 1 and steam_requests == 1
		and other_requests == 0 and is_equal_approx(w.gas_quantity(0), 0.0)
		and is_equal_approx(H.total_amount(w, H.AIR), 0.0) and is_equal_approx(H.total_amount(w, H.STEAM), 0.0))
	var msg := ("expected exactly two gas requests at 60 degrees, air 0.3 and steam 0.5, gas 0 left "
		+ "and no air or steam in the world; got %d request(s) %s, gas %s, air total %s, steam total %s") % [
			w.spawn_requests.size(), str(w.spawn_requests), _f(w.gas_quantity(0)),
			_f(H.total_amount(w, H.AIR)), _f(H.total_amount(w, H.STEAM))]
	return H.result("gas_trapped_mixture", ok, msg)


static func _test_trace_diffuses() -> Dictionary:
	## a 1e-4 steam trace beside pure air still spreads: the churn threshold is relative
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 0, H.STEAM, 1e-4)
	_gas(w, 1, 0, H.AIR, 1.0)
	var s := H.all_active(w)
	var gp := GasPass.new()
	for _i in range(200):
		gp.run(w, p, NO_SKY, s, DT)
	var left := _gas_of(w, 0, 0, H.STEAM)
	var right := _gas_of(w, 1, 0, H.STEAM)
	var smallest := _smallest_portion(w, H.STEAM)
	var ok := (H.near(left, 5e-5, 1e-5) and H.near(right, 5e-5, 1e-5)
		and H.near(H.total_amount(w, H.STEAM), 1e-4, 1e-9) and smallest > CellWorld.AMOUNT_EPS)
	var msg := ("expected steam within 20 percent of 5e-5 on each side after 200 ticks, total 1e-4 "
		+ "within 1e-9 and no portion at or below AMOUNT_EPS; got %s / %s, total %s, smallest portion %s") % [
			String.num_scientific(left), String.num_scientific(right),
			String.num_scientific(H.total_amount(w, H.STEAM)), String.num_scientific(smallest)]
	return H.result("gas_trace_diffuses", ok, msg)
