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
		_test_density_index(),
		_test_r_min(),
		_test_pressure_flux_and_cap(),
		_test_pressure_carries_composition_and_energy(),
		_test_buoyancy_rate(),
		_test_diffusion_rate(),
		_test_closed_cell_takes_nothing(),
		_test_sky_rate_clamps(),
		_test_marking(),
		_test_cross_sleeping_pair(),
		_test_trace_loss_bounded(),
		_test_buoyancy_cap(),
		_test_diffusion_cap_and_min_q(),
		_test_full_cell_beside_air_settles(),
		_test_pressure_floor(),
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
	## A puff of air 2.0 at (0,0) of an empty 4x4 spreads by the pressure step
	## until every 4-neighbour pair differs by less than PRESSURE_EPS, the
	## settled state of 6.5: after 100 ticks the total is still 2, every pair is
	## under 0.005 apart, the spread is at most the six pair steps across the
	## grid times PRESSURE_EPS, 0.03 (measured 0.026 around the mean 0.125), and
	## one more tick marks no chunk. Break: drop the floor (the spread goes on
	## shrinking but the chunk is marked every tick), or create quantity in a move.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2.0)
	var s := H.all_active(w)
	var gp := GasPass.new()
	for _i in range(100):
		gp.run(w, p, NO_SKY, s, DT)
	var lo := 10.0
	var hi := 0.0
	var worst_pair := 0.0
	for cell in range(w.cell_count):
		lo = minf(lo, w.gas_quantity(cell))
		hi = maxf(hi, w.gas_quantity(cell))
		if w.cell_x(cell) + 1 < w.width:
			worst_pair = maxf(worst_pair, absf(GasPass.pressure(w, cell) - GasPass.pressure(w, cell + 1)))
		if w.cell_y(cell) + 1 < w.height:
			worst_pair = maxf(worst_pair, absf(GasPass.pressure(w, cell) - GasPass.pressure(w, cell + w.width)))
	s.begin_tick()
	gp.run(w, p, NO_SKY, s, DT)
	var marked := 0
	for c in s.changed:
		marked += c
	var ok := (H.near(H.total_amount(w, H.AIR), 2.0, 1e-5) and worst_pair < GasPass.PRESSURE_EPS
		and hi - lo <= 6.0 * GasPass.PRESSURE_EPS and marked == 0)
	var msg := ("expected air total 2 within 1e-5, every pair under PRESSURE_EPS apart, a spread at most 0.03 and no "
		+ "chunk marked by a further tick after 100 ticks; got total %s, min %s, max %s, spread %s, worst pair %s, "
		+ "%d chunk(s) marked") % [
			_f(H.total_amount(w, H.AIR)), _f(lo), _f(hi), _f(hi - lo), String.num_scientific(worst_pair), marked]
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


static func _test_density_index() -> Dictionary:
	## d = sum(Q_s rho_s) / Q * tau: air 1 + steam 1 at ambient gives (0.0012 +
	## 0.0006) / 2 = 0.0009, at 313 degrees (tau 293 / 586 = 0.5) 0.00045, and a
	## cell without gas 0. Break: drop the division by Q, or the tau factor.
	var w := CellWorld.new(3, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 0, H.STEAM, 1.0)
	_gas(w, 1, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.STEAM, 1.0)
	w.temperature[w.idx(1, 0)] = 313.0
	var d_ambient := GasPass.density_index(w, p, w.idx(0, 0))
	var d_hot := GasPass.density_index(w, p, w.idx(1, 0))
	var d_empty := GasPass.density_index(w, p, w.idx(2, 0))
	var ok := H.near(d_ambient, 0.0009, 1e-9) and H.near(d_hot, 0.00045, 1e-9) and d_empty == 0.0
	var msg := "expected density index 0.0009 at ambient, 0.00045 at 313 degrees, 0 for an empty cell; got %s, %s, %s" % [
		String.num_scientific(d_ambient), String.num_scientific(d_hot), String.num_scientific(d_empty)]
	return H.result("gas_density_index", ok, msg)


static func _test_r_min() -> Dictionary:
	## r = max(room, R_MIN) with R_MIN 0.05: air 0.1 in a cell with room 0.01 (sand
	## 0.99) has pressure 0.1 / 0.05 = 2, the same with room 0 (sand 1.0), while
	## room 0.1 (sand 0.9) gives 1. Break: drop the maxf, or set R_MIN to 0.
	var w := CellWorld.new(3, 1)
	for x: int in [0, 1, 2]:
		_gas(w, x, 0, H.AIR, 0.1)
	w.add_portion(w.idx(0, 0), H.SAND, 0.99, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(1, 0), H.SAND, 1.0, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(2, 0), H.SAND, 0.9, CellWorld.OWNER_POWDER)
	var p_near_full := GasPass.pressure(w, w.idx(0, 0))
	var p_full := GasPass.pressure(w, w.idx(1, 0))
	var p_open := GasPass.pressure(w, w.idx(2, 0))
	var ok := (H.near(p_near_full, 2.0, 1e-5) and H.near(p_full, 2.0, 1e-5) and H.near(p_open, 1.0, 1e-5)
		and is_equal_approx(GasPass.R_MIN, 0.05))
	var msg := "expected pressure 2 with room 0.01, 2 with room 0, 1 with room 0.1, R_MIN 0.05; got %s, %s, %s, %s" % [
		_f(p_near_full), _f(p_full), _f(p_open), _f(GasPass.R_MIN)]
	return H.result("gas_r_min", ok, msg)


static func _test_pressure_flux_and_cap() -> Dictionary:
	## F = PRESSURE_RATE (P_c - P_n) dt, and one exchange moves at most
	## EQUALISE_FRACTION of the transfer that would equalise the pair, q_eq =
	## (P_a - P_b) / (1 / C_a + 1 / C_b) with C = max(room, R_MIN) tau (spec
	## 6.5), and at most CAP of the source. Air 2.0 (pressure 2) beside an empty
	## cell: F = 2 * 2 * 0.1 = 0.4 and q_eq = 2 / (1 + 1) = 1, so its quarter,
	## 0.25, moves: 1.75 / 0.25. At dt 0.05 the flux is the smaller term, 2 * 2
	## * 0.05 = 0.2: 1.8 / 0.2. Squeezed into room 0.1 by sand 0.9 the pressure
	## is 20 and the flux 4.0; q_eq = 20 / (1 / 0.1 + 1) = 1.818182 and its
	## quarter, 0.454545, moves (CAP would allow 0.5): 1.545455 / 0.454545.
	## Break: change PRESSURE_RATE (the dt 0.05 case), drop the q_eq term of
	## _pressure_move (1.6 / 0.4 and 1.5 / 0.5 again), or change
	## EQUALISE_FRACTION.
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2.0)
	GasPass.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var free_ok := H.near(w.gas_quantity(w.idx(0, 0)), 1.75, 1e-5) and H.near(w.gas_quantity(w.idx(1, 0)), 0.25, 1e-5)
	var w1 := CellWorld.new(2, 1)
	_gas(w1, 0, 0, H.AIR, 2.0)
	GasPass.new().run(w1, p, NO_SKY, H.all_active(w1), 0.05)
	var flux_ok := H.near(w1.gas_quantity(w1.idx(0, 0)), 1.8, 1e-5) and H.near(w1.gas_quantity(w1.idx(1, 0)), 0.2, 1e-5)
	var w2 := CellWorld.new(2, 1)
	_gas(w2, 0, 0, H.AIR, 2.0)
	w2.add_portion(w2.idx(0, 0), H.SAND, 0.9, CellWorld.OWNER_POWDER)
	GasPass.new().run(w2, p, NO_SKY, H.all_active(w2), DT)
	var squeezed_ok := H.near(w2.gas_quantity(w2.idx(0, 0)), 1.545455, 1e-5) and H.near(w2.gas_quantity(w2.idx(1, 0)), 0.454545, 1e-5)
	var ok := (free_ok and flux_ok and squeezed_ok and is_equal_approx(GasPass.CAP, 0.25)
		and is_equal_approx(GasPass.EQUALISE_FRACTION, 0.25) and is_equal_approx(GasPass.PRESSURE_RATE, 2.0))
	var msg := ("expected 1.75 / 0.25 after one tick from an open cell (a quarter of q_eq 1), 1.8 / 0.2 at dt 0.05 "
		+ "(flux 0.2), 1.545455 / 0.454545 from a cell with room 0.1 (a quarter of q_eq 1.818182), CAP 0.25, "
		+ "EQUALISE_FRACTION 0.25, PRESSURE_RATE 2; got %s / %s, %s / %s and %s / %s, CAP %s, fraction %s, rate %s") % [
			_f(w.gas_quantity(w.idx(0, 0))), _f(w.gas_quantity(w.idx(1, 0))), _f(w1.gas_quantity(w1.idx(0, 0))),
			_f(w1.gas_quantity(w1.idx(1, 0))), _f(w2.gas_quantity(w2.idx(0, 0))), _f(w2.gas_quantity(w2.idx(1, 0))),
			_f(GasPass.CAP), _f(GasPass.EQUALISE_FRACTION), _f(GasPass.PRESSURE_RATE)]
	return H.result("gas_pressure_flux_and_cap", ok, msg)


static func _test_pressure_carries_composition_and_energy() -> Dictionary:
	## The flux carries the source composition and energy, and the pressure
	## carries the temperature factor: air 1 + steam 1 at 60 degrees has P = 2 *
	## (60 + 273) / (20 + 273) = 2.273038 and capacity tau = 0.879880; beside an
	## empty cell at 20 (capacity 1) F = 2 * 2.273038 * 0.1 = 0.454608, but the
	## equalising transfer q_eq = 2.273038 / (1 / 0.879880 + 1) = 1.063898 bounds
	## the move to its quarter, 0.265974, a fraction 0.132987 of each portion;
	## the empty cell takes the 60 degrees, and diffusion then finds equal mole
	## fractions and moves nothing. Break: move the flux from the first gas slot
	## only, or drop tau from capacity().
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 0, H.STEAM, 1.0)
	w.temperature[w.idx(0, 0)] = 60.0
	var e0 := H.total_energy(w, p)
	GasPass.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var moved := 0.132987
	var ok := (H.near(_gas_of(w, 0, 0, H.AIR), 1.0 - moved, 1e-5) and H.near(_gas_of(w, 0, 0, H.STEAM), 1.0 - moved, 1e-5)
		and H.near(_gas_of(w, 1, 0, H.AIR), moved, 1e-5) and H.near(_gas_of(w, 1, 0, H.STEAM), moved, 1e-5)
		and H.near(w.temperature[w.idx(1, 0)], 60.0, 0.01) and H.near(w.temperature[w.idx(0, 0)], 60.0, 0.01)
		and H.near(H.total_energy(w, p), e0, 1e-6 * e0))
	var msg := ("expected air 0.867013 steam 0.867013 left and air 0.132987 steam 0.132987 right (within 1e-5), "
		+ "both at 60, energy %s; got air %s steam %s at %s, air %s steam %s at %s, energy %s") % [
			_f(e0), _f(_gas_of(w, 0, 0, H.AIR)), _f(_gas_of(w, 0, 0, H.STEAM)), _f(w.temperature[w.idx(0, 0)]),
			_f(_gas_of(w, 1, 0, H.AIR)), _f(_gas_of(w, 1, 0, H.STEAM)), _f(w.temperature[w.idx(1, 0)]),
			_f(H.total_energy(w, p))]
	return H.result("gas_pressure_carries_composition_and_energy", ok, msg)


static func _test_buoyancy_rate() -> Dictionary:
	## One tick of the buoyancy formula at equal pressure, so no pressure flux and
	## (one substance) no diffusion. Upper air 1.0 at 20 over lower air Q_l =
	## tau_l = 293 / 373 = 0.785523 at 100: d_u = 0.0012, d_l = 0.0012 tau_l =
	## 0.000942627. Up out of the lower cell: lift = (d_u - 0.0012 tau_l) / d_u
	## = 0.214477, q = 2 * 0.1 * 0.214477 * 0.785523 = 0.033695. Down out of the
	## upper cell, now 1.033695 at (20 + 0.033695 * 100) / 1.033695 = 22.6078:
	## sink = (0.0012 - d_l) / d_l = 0.273038, q = 0.2 * 0.273038 * 1.033695 =
	## 0.056448. Final: upper 0.977248, lower 0.808275 at (0.751828 * 100 +
	## 0.056448 * 22.6078) / 0.808275 = 94.595; energy conserved. Hot above cold
	## at equal pressure is stable: both clamps are 0 and nothing moves.
	## Break: change BUOY_RATE, or drop tau from either clamp.
	var p := H.make_props()
	var tau_l := (CellWorld.T_AMBIENT + GasPass.T_ZERO) / (100.0 + GasPass.T_ZERO)
	var w := CellWorld.new(1, 2)
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 1, H.AIR, tau_l)
	w.temperature[w.idx(0, 1)] = 100.0
	var e0 := H.total_energy(w, p)
	GasPass.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var q_u := w.gas_quantity(w.idx(0, 0))
	var q_l := w.gas_quantity(w.idx(0, 1))
	var unstable_ok := (H.near(q_u, 0.977248, 1e-4) and H.near(q_l, 0.808275, 1e-4)
		and H.near(w.temperature[w.idx(0, 0)], 22.608, 0.02) and H.near(w.temperature[w.idx(0, 1)], 94.595, 0.02)
		and H.near(H.total_energy(w, p), e0, 1e-6 * e0))
	var w2 := CellWorld.new(1, 2)
	_gas(w2, 0, 0, H.AIR, tau_l)
	w2.temperature[w2.idx(0, 0)] = 100.0
	_gas(w2, 0, 1, H.AIR, 1.0)
	GasPass.new().run(w2, p, NO_SKY, H.all_active(w2), DT)
	var stable_ok := (H.near(w2.gas_quantity(w2.idx(0, 0)), tau_l, 1e-6) and H.near(w2.gas_quantity(w2.idx(0, 1)), 1.0, 1e-6)
		and is_equal_approx(w2.temperature[w2.idx(0, 0)], 100.0) and is_equal_approx(w2.temperature[w2.idx(1 - 1, 1)], 20.0))
	var ok := unstable_ok and stable_ok and is_equal_approx(GasPass.BUOY_RATE, 2.0)
	var msg := ("expected hot air below: upper 0.977248 at 22.608, lower 0.808275 at 94.595 (within 1e-4 / 0.02), "
		+ "energy %s; hot air above: %s / 1 unchanged at 100 / 20; BUOY_RATE 2; got upper %s at %s, lower %s "
		+ "at %s, energy %s; stable %s at %s / %s at %s; BUOY_RATE %s") % [
			_f(e0), _f(tau_l), _f(q_u), _f(w.temperature[w.idx(0, 0)]), _f(q_l), _f(w.temperature[w.idx(0, 1)]),
			_f(H.total_energy(w, p)), _f(w2.gas_quantity(w2.idx(0, 0))), _f(w2.temperature[w2.idx(0, 0)]),
			_f(w2.gas_quantity(w2.idx(0, 1))), _f(w2.temperature[w2.idx(0, 1)]), _f(GasPass.BUOY_RATE)]
	return H.result("gas_buoyancy_rate", ok, msg)


static func _test_diffusion_rate() -> Dictionary:
	## D = DIFF_RATE (x_c - x_n) dt min(Q_c, Q_n): pure air beside pure steam at
	## equal pressure exchanges 0.2 * 1 * 0.1 * 1 = 0.02 of each, composition only
	## (each cell keeps quantity 1). Break: change DIFF_RATE, or use max(Q).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.STEAM, 1.0)
	GasPass.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var ok := (H.near(_gas_of(w, 0, 0, H.AIR), 0.98, 1e-5) and H.near(_gas_of(w, 0, 0, H.STEAM), 0.02, 1e-5)
		and H.near(_gas_of(w, 1, 0, H.STEAM), 0.98, 1e-5) and H.near(_gas_of(w, 1, 0, H.AIR), 0.02, 1e-5)
		and H.near(w.gas_quantity(w.idx(0, 0)), 1.0, 1e-5) and H.near(w.gas_quantity(w.idx(1, 0)), 1.0, 1e-5)
		and is_equal_approx(GasPass.DIFF_RATE, 0.2))
	var msg := ("expected air 0.98 + steam 0.02 left and steam 0.98 + air 0.02 right, quantity 1 each, "
		+ "DIFF_RATE 0.2; got air %s steam %s (Q %s), steam %s air %s (Q %s), DIFF_RATE %s") % [
			_f(_gas_of(w, 0, 0, H.AIR)), _f(_gas_of(w, 0, 0, H.STEAM)), _f(w.gas_quantity(w.idx(0, 0))),
			_f(_gas_of(w, 1, 0, H.STEAM)), _f(_gas_of(w, 1, 0, H.AIR)), _f(w.gas_quantity(w.idx(1, 0))),
			_f(GasPass.DIFF_RATE)]
	return H.result("gas_diffusion_rate", ok, msg)


static func _test_closed_cell_takes_nothing() -> Dictionary:
	## No flux enters a cell with room 0 and liquid at or above LIQ_MIN (sand
	## 0.875 + water 0.125): air 2.0 beside it keeps all of it over five ticks and
	## no request appears. Room 0 with liquid below LIQ_MIN (sand 0.9 + water
	## 0.1) is not closed: its capacity is R_MIN 0.05, so q_eq = 2 / (1 + 1 /
	## 0.05) = 0.095238 and its quarter, 0.02381, enters in one tick: 1.97619 /
	## 0.02381. Break: compare liquid with > LIQ_MIN in _closed, or drop the
	## b_closed check.
	var p := H.make_props()
	var w := CellWorld.new(2, 1)
	_gas(w, 0, 0, H.AIR, 2.0)
	w.add_portion(w.idx(1, 0), H.SAND, 0.875, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(1, 0), H.WATER, CellWorld.LIQ_MIN, CellWorld.OWNER_LIQUID)
	var gp := GasPass.new()
	for _i in range(5):
		gp.run(w, p, NO_SKY, H.all_active(w), DT)
	var closed_ok := (is_equal_approx(w.gas_quantity(w.idx(0, 0)), 2.0) and is_equal_approx(w.gas_quantity(w.idx(1, 0)), 0.0)
		and w.spawn_requests.is_empty())
	var w2 := CellWorld.new(2, 1)
	_gas(w2, 0, 0, H.AIR, 2.0)
	w2.add_portion(w2.idx(1, 0), H.SAND, 0.9, CellWorld.OWNER_POWDER)
	w2.add_portion(w2.idx(1, 0), H.WATER, 0.1, CellWorld.OWNER_LIQUID)
	GasPass.new().run(w2, p, NO_SKY, H.all_active(w2), DT)
	var open_ok := H.near(w2.gas_quantity(w2.idx(0, 0)), 1.97619, 1e-5) and H.near(w2.gas_quantity(w2.idx(1, 0)), 0.02381, 1e-5)
	var msg := ("expected air 2 / 0 and no request beside sand 0.875 + water 0.125 after five ticks, and "
		+ "1.97619 / 0.02381 beside sand 0.9 + water 0.1 after one; got %s / %s with %d request(s), and %s / %s") % [
			_f(w.gas_quantity(w.idx(0, 0))), _f(w.gas_quantity(w.idx(1, 0))), w.spawn_requests.size(),
			_f(w2.gas_quantity(w2.idx(0, 0))), _f(w2.gas_quantity(w2.idx(1, 0)))]
	return H.result("gas_closed_cell_takes_nothing", closed_ok and open_ok, msg)


static func _test_sky_rate_clamps() -> Dictionary:
	## The sky rate is min(1, SKY_RATE dt): a 0.5 s tick (rate 2.5 clamped to 1)
	## relaxes a steam cell at 100 fully to air 1 at 20 with the steam gone, never
	## past it. Break: drop the minf.
	var w := CellWorld.new(1, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.STEAM, 1.0)
	w.temperature[0] = 100.0
	GasPass.new().run(w, p, PackedInt32Array([0]), H.all_active(w), 0.5)
	var ok := (w.count[0] == 1 and H.near(_gas_of(w, 0, 0, H.AIR), 1.0, 1e-6)
		and is_equal_approx(_gas_of(w, 0, 0, H.STEAM), 0.0) and H.near(w.temperature[0], 20.0, 1e-4)
		and is_equal_approx(GasPass.SKY_RATE, 5.0))
	var msg := "expected air 1, no steam (count 1) and 20 degrees after a 0.5 s sky tick, SKY_RATE 5; got air %s, steam %s, count %d, %s degrees, SKY_RATE %s" % [
		_f(_gas_of(w, 0, 0, H.AIR)), _f(_gas_of(w, 0, 0, H.STEAM)), w.count[0], _f(w.temperature[0]), _f(GasPass.SKY_RATE)]
	return H.result("gas_sky_rate_clamps", ok, msg)


static func _test_marking() -> Dictionary:
	## A quiet field (uniform air at ambient, sky cells at ambient air) marks no
	## chunk; a puff at (0,0) of a 16x16 world marks chunk 0 and not chunk 3.
	## Break: mark every visited cell, or never mark.
	var p := H.make_props()
	var w := CellWorld.new(16, 16)
	for cell in range(w.cell_count):
		w.add_portion(cell, H.AIR, 1.0, CellWorld.OWNER_GAS)
	var s := ChunkSleep.new(w)
	s.begin_tick()
	var gp := GasPass.new()
	gp.run(w, p, PackedInt32Array([w.idx(0, 0), w.idx(15, 0)]), s, DT)
	var quiet := s.changed[0] == 0 and s.changed[1] == 0 and s.changed[2] == 0 and s.changed[3] == 0
	w.add_portion(w.idx(0, 0), H.AIR, 1.0, CellWorld.OWNER_GAS)
	gp.run(w, p, NO_SKY, s, DT)
	var puffed := s.changed[0] == 1 and s.changed[3] == 0
	var msg := "expected changed [0, 0, 0, 0] for a quiet field, then chunk 0 marked and chunk 3 not after a puff; got quiet %s, after the puff [%d, %d, %d, %d]" % [
		str(quiet), s.changed[0], s.changed[1], s.changed[2], s.changed[3]]
	return H.result("gas_marking", quiet and puffed, msg)


static func _cross_case(active_left: int, active_right: int) -> PackedFloat32Array:
	## 16x1 world (two chunks); air 2.0 at (7,0) beside the empty (8,0) across
	## the chunk border, a wall at (6,0) so only the border pair can exchange,
	## with active set per chunk; one tick.
	var p := H.make_props()
	var w := CellWorld.new(16, 1)
	w.mask[w.idx(6, 0)] = CellWorld.MASK_WALL
	_gas(w, 7, 0, H.AIR, 2.0)
	var s := ChunkSleep.new(w)
	s.begin_tick()
	s.begin_tick()
	s.active[0] = active_left
	s.active[1] = active_right
	GasPass.new().run(w, p, NO_SKY, s, DT)
	return PackedFloat32Array([w.gas_quantity(w.idx(7, 0)), w.gas_quantity(w.idx(8, 0))])


static func _test_cross_sleeping_pair() -> Dictionary:
	## A pair across a chunk border is visited once from whichever side is active:
	## 1.75 / 0.25 with the left chunk active, with the right one, and with both
	## (never 1.5625 / 0.4375, a second exchange moving a quarter of the new
	## q_eq 0.75); nothing with neither.
	## Break: drop the "left neighbour asleep" pair, or visit it from both sides.
	var left := _cross_case(1, 0)
	var right := _cross_case(0, 1)
	var both := _cross_case(1, 1)
	var neither := _cross_case(0, 0)
	var ok := true
	for r: PackedFloat32Array in [left, right, both]:
		ok = ok and H.near(r[0], 1.75, 1e-5) and H.near(r[1], 0.25, 1e-5)
	ok = ok and is_equal_approx(neither[0], 2.0) and is_equal_approx(neither[1], 0.0)
	var msg := "expected 1.75 / 0.25 with the left chunk active, the right, and both, 2 / 0 with neither; got %s / %s, %s / %s, %s / %s, %s / %s" % [
		_f(left[0]), _f(left[1]), _f(right[0]), _f(right[1]), _f(both[0]), _f(both[1]), _f(neither[0]), _f(neither[1])]
	return H.result("gas_cross_sleeping_pair", ok, msg)


static func _test_trace_loss_bounded() -> Dictionary:
	## The dust rule against the 13.3 tolerance: a full cell of steam (1.0) at
	## (7,7) of a 16x16 field of air 1.0 spreads for 300 ticks; parcels under
	## AMOUNT_EPS at its front are compacted away, so some steam is lost
	## (measured 1.8e-3) and never created; the loss stays within an eighth of a
	## cell, the air (256) is conserved to float32 rounding (measured 3e-6,
	## asserted to one part in 1e6), and no amount goes negative or non-finite.
	## Break: create matter in a diffusion move (_move_substance), which lifts
	## the steam total above 1.
	var w := CellWorld.new(16, 16)
	var p := H.make_props()
	for cell in range(w.cell_count):
		w.add_portion(cell, H.AIR, 1.0, CellWorld.OWNER_GAS)
	_gas(w, 7, 7, H.STEAM, 1.0)
	var s := H.all_active(w)
	var gp := GasPass.new()
	var peak := 0.0
	for _i in range(300):
		gp.run(w, p, NO_SKY, s, DT)
		peak = maxf(peak, H.total_amount(w, H.STEAM))
	var steam := H.total_amount(w, H.STEAM)
	var air := H.total_amount(w, H.AIR)
	var loss := 1.0 - steam
	var lowest := 0.0
	var finite := true
	for i in range(w.cell_count * CellWorld.SLOTS):
		lowest = minf(lowest, w.amount[i])
		finite = finite and is_finite(w.amount[i])
	var ok := (peak <= 1.0 + 1e-6 and loss <= 0.125 and H.near(air, 256.0, 256.0 * 1e-6)
		and lowest >= 0.0 and finite)
	var msg := ("expected steam never above 1 (within 1e-6), loss at most 0.125, air 256 within %s, no "
		+ "negative or non-finite amount after 300 ticks; got steam %s (loss %s, peak %s), air %s, "
		+ "lowest amount %s, finite %s") % [
			String.num_scientific(256.0 * 1e-6), String.num(steam, 6), String.num_scientific(loss),
			String.num(peak, 7), String.num(air, 7), _f(lowest), str(finite)]
	return H.result("gas_trace_loss_bounded", ok, msg)


static func _test_buoyancy_cap() -> Dictionary:
	## The buoyancy exchange is capped at a quarter of the portion: steam 1.0
	## under air 1.0 at equal pressure, dt 1.0. Lift for the steam is (0.0012 -
	## 0.0006) / 0.0012 = 0.5, so BUOY_RATE * dt * lift = 1.0 would move it all;
	## the cap moves exactly 0.25 up. The air's sink is (0.0012 - 0.0006) /
	## 0.0006 = 1.0, capped to 0.25 down. Diffusion then acts on that state in
	## the same tick: mole fractions 0.75 / 0.25, D = 0.2 * 0.5 * 1.0 * 1 = 0.1
	## each way. Final: upper air 0.65, steam 0.35; lower air 0.35, steam 0.65
	## (uncapped buoyancy would swap the cells and end with upper steam 0.9,
	## air 0.1). Break: drop the minf against CAP in _buoyancy.
	var w := CellWorld.new(1, 2)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 1, H.STEAM, 1.0)
	GasPass.new().run(w, p, NO_SKY, H.all_active(w), 1.0)
	var ok := (H.near(_gas_of(w, 0, 0, H.STEAM), 0.35, 1e-5) and H.near(_gas_of(w, 0, 0, H.AIR), 0.65, 1e-5)
		and H.near(_gas_of(w, 0, 1, H.STEAM), 0.65, 1e-5) and H.near(_gas_of(w, 0, 1, H.AIR), 0.35, 1e-5)
		and H.near(H.total_amount(w, H.AIR) + H.total_amount(w, H.STEAM), 2.0, 1e-5))
	var msg := ("expected upper air 0.65 + steam 0.35 and lower air 0.35 + steam 0.65 (within 1e-5) after a "
		+ "1 s tick: a quarter of the steam up and of the air down, then 0.1 each by diffusion; got upper "
		+ "air %s steam %s, lower air %s steam %s, total %s") % [
			_f(_gas_of(w, 0, 0, H.AIR)), _f(_gas_of(w, 0, 0, H.STEAM)), _f(_gas_of(w, 0, 1, H.AIR)),
			_f(_gas_of(w, 0, 1, H.STEAM)), _f(H.total_amount(w, H.AIR) + H.total_amount(w, H.STEAM))]
	return H.result("gas_buoyancy_cap", ok, msg)


static func _test_diffusion_cap_and_min_q() -> Dictionary:
	## Diffusion is capped at a quarter of the substance's quantity and scales
	## with min(Q_c, Q_n). Cap: air 1.0 beside steam 1.0 at dt 10: D = 0.2 * 1 *
	## 10 * 1 = 2.0, capped to 0.25 of each: air 0.75 + steam 0.25 left, steam
	## 0.75 + air 0.25 right. min(Q): air 1.0 at 20 beside steam 0.5 at 313
	## degrees (tau 0.5, so both at pressure 1 and no pressure flux) at dt 0.1:
	## D_air = 0.2 * 1 * 0.1 * min(1, 0.5) = 0.01 (0.02 with max(Q)): air 0.99 +
	## steam 0.01 left, steam 0.49 + air 0.01 right. Break: drop the minf against
	## CAP * qa_s in _diffusion, or use maxf(qa, qb) for qmin.
	var p := H.make_props()
	var w := CellWorld.new(2, 1)
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.STEAM, 1.0)
	GasPass.new().run(w, p, NO_SKY, H.all_active(w), 10.0)
	var cap_ok := (H.near(_gas_of(w, 0, 0, H.AIR), 0.75, 1e-5) and H.near(_gas_of(w, 0, 0, H.STEAM), 0.25, 1e-5)
		and H.near(_gas_of(w, 1, 0, H.STEAM), 0.75, 1e-5) and H.near(_gas_of(w, 1, 0, H.AIR), 0.25, 1e-5))
	var w2 := CellWorld.new(2, 1)
	_gas(w2, 0, 0, H.AIR, 1.0)
	_gas(w2, 1, 0, H.STEAM, 0.5)
	w2.temperature[w2.idx(1, 0)] = 313.0
	GasPass.new().run(w2, p, NO_SKY, H.all_active(w2), DT)
	var min_ok := (H.near(_gas_of(w2, 0, 0, H.AIR), 0.99, 1e-5) and H.near(_gas_of(w2, 0, 0, H.STEAM), 0.01, 1e-5)
		and H.near(_gas_of(w2, 1, 0, H.STEAM), 0.49, 1e-5) and H.near(_gas_of(w2, 1, 0, H.AIR), 0.01, 1e-5))
	var msg := ("expected at dt 10: air 0.75 + steam 0.25 left, steam 0.75 + air 0.25 right (a quarter each); "
		+ "with Q 1 beside Q 0.5 at dt 0.1: air 0.99 + steam 0.01 left, steam 0.49 + air 0.01 right (within "
		+ "1e-5); got dt 10: air %s steam %s | steam %s air %s; min(Q): air %s steam %s | steam %s air %s") % [
			_f(_gas_of(w, 0, 0, H.AIR)), _f(_gas_of(w, 0, 0, H.STEAM)), _f(_gas_of(w, 1, 0, H.STEAM)),
			_f(_gas_of(w, 1, 0, H.AIR)), _f(_gas_of(w2, 0, 0, H.AIR)), _f(_gas_of(w2, 0, 0, H.STEAM)),
			_f(_gas_of(w2, 1, 0, H.STEAM)), _f(_gas_of(w2, 1, 0, H.AIR))]
	return H.result("gas_diffusion_cap_and_min_q", cap_ok and min_ok, msg)


static func _test_full_cell_beside_air_settles() -> Dictionary:
	## A full sand cell holding air 0.1 (capacity R_MIN 0.05, pressure 2) beside
	## air 1.0 (pressure 1), no sky. Each tick moves a quarter of the equalising
	## transfer out of the full cell, so the pressure difference falls by 0.75
	## per tick (1, 0.75, 0.5625, ...) toward Q 1.047619 / 0.052381 without ever
	## overshooting, until it is under PRESSURE_EPS: 0.75^18 = 0.005632 still
	## moves, 0.75^19 = 0.004228 does not, so after the move of tick 18 (0-based)
	## the pair is at rest with Q (1.1 + 0.004228) / 21 = 0.052582 in the full
	## cell and 1.047418 in the air cell, and the chunk, driven as CellTick
	## drives it (begin_tick before each run), is asleep from tick 20. Before
	## the clamp this pair was a limit cycle (Q 0.039 to 0.076, every tick
	## marking its chunk); without the floor it crept on to tick 36, where the
	## move fell under MOVE_EPS. Break: drop the q_eq term of _pressure_move, or
	## the PRESSURE_EPS check of _pair (asleep at tick 36, difference 4.2e-5).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	var air := w.idx(0, 0)
	var full := w.idx(1, 0)
	_gas(w, 0, 0, H.AIR, 1.0)
	w.add_portion(full, H.SAND, 1.0, CellWorld.OWNER_POWDER)
	_gas(w, 1, 0, H.AIR, 0.1)
	var s := ChunkSleep.new(w)
	var gp := GasPass.new()
	var diffs := PackedFloat32Array()
	var q_prev := w.gas_quantity(full)
	var last_sign := 0
	var flips := 0
	var grew := 0
	var first_asleep := -1
	for i in range(60):
		s.begin_tick()
		if first_asleep < 0 and s.active_count() == 0:
			first_asleep = i
		gp.run(w, p, NO_SKY, s, DT)
		var d := absf(GasPass.pressure(w, air) - GasPass.pressure(w, full))
		if i >= 5 and d > diffs[i - 1]:
			grew += 1
		diffs.append(d)
		var q := w.gas_quantity(full)
		var sgn := 0 if q == q_prev else (1 if q > q_prev else -1)
		if i >= 5 and sgn != 0 and last_sign != 0 and sgn != last_sign:
			flips += 1
		if sgn != 0:
			last_sign = sgn
		q_prev = q
	s.begin_tick()
	var asleep := s.active_count() == 0
	var rest_diff := pow(0.75, 19)
	var ok := (grew == 0 and flips == 0 and H.near(diffs[59], rest_diff, 1e-5) and diffs[59] < GasPass.PRESSURE_EPS
		and first_asleep == 20 and asleep
		and H.near(w.gas_quantity(air), 1.047418, 1e-5) and H.near(w.gas_quantity(full), 0.052582, 1e-5))
	var msg := ("expected the pressure difference never to grow after tick 5 and to end at 0.75^19 = %s (within 1e-5, "
		+ "below PRESSURE_EPS), the full cell's per-tick change never to flip sign after tick 5, air 1.047418 / 0.052582 "
		+ "within 1e-5, the chunk first asleep at tick 20 and asleep after a quiet tick; got %d growing ticks, final "
		+ "difference %s (tick 10 %s, tick 30 %s), %d sign flips, air %s / %s, first asleep at tick %d, asleep %s") % [
			_f(rest_diff), grew, String.num_scientific(diffs[59]), String.num_scientific(diffs[9]),
			String.num_scientific(diffs[29]), flips, _f(w.gas_quantity(air)), _f(w.gas_quantity(full)), first_asleep,
			str(asleep)]
	return H.result("gas_full_cell_beside_air_settles", ok, msg)


static func _test_pressure_floor() -> Dictionary:
	## Pressure differences below PRESSURE_EPS (0.005) drive no exchange and mark
	## nothing: air 1.0 beside air 1.004 keeps both quantities and leaves the
	## chunk unmarked, while air 1.0 beside air 1.006 moves a quarter of the
	## equalising transfer, 0.006 / 2 / 4 = 0.00075, to 1.00075 / 1.00525 and
	## marks the chunk. Break: change PRESSURE_EPS, or drop the check in _pair.
	var p := H.make_props()
	var w := CellWorld.new(2, 1)
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.AIR, 1.004)
	var s := ChunkSleep.new(w)
	s.begin_tick()
	GasPass.new().run(w, p, NO_SKY, s, DT)
	var still := (is_equal_approx(w.gas_quantity(w.idx(0, 0)), 1.0) and is_equal_approx(w.gas_quantity(w.idx(1, 0)), 1.004)
		and s.changed[0] == 0)
	var w2 := CellWorld.new(2, 1)
	_gas(w2, 0, 0, H.AIR, 1.0)
	_gas(w2, 1, 0, H.AIR, 1.006)
	var s2 := ChunkSleep.new(w2)
	s2.begin_tick()
	GasPass.new().run(w2, p, NO_SKY, s2, DT)
	var moved := (H.near(w2.gas_quantity(w2.idx(0, 0)), 1.00075, 1e-6) and H.near(w2.gas_quantity(w2.idx(1, 0)), 1.00525, 1e-6)
		and s2.changed[0] == 1)
	var ok := still and moved and is_equal_approx(GasPass.PRESSURE_EPS, 0.005)
	var msg := ("expected 1 / 1.004 kept with the chunk unmarked, 1.00075 / 1.00525 with it marked, PRESSURE_EPS 0.005; "
		+ "got %s / %s marked %d, %s / %s marked %d, PRESSURE_EPS %s") % [
			_f(w.gas_quantity(w.idx(0, 0))), _f(w.gas_quantity(w.idx(1, 0))), s.changed[0],
			_f(w2.gas_quantity(w2.idx(0, 0))), _f(w2.gas_quantity(w2.idx(1, 0))), s2.changed[0], _f(GasPass.PRESSURE_EPS)]
	return H.result("gas_pressure_floor", ok, msg)
