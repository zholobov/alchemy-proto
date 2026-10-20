class_name TestGasPassF
extends RefCounted
## Unit tests for the gas pass (gas design 4): the run order, pile links,
## diffusion, trapping, the sky reset with its ledger, and the definitions
## kept from plan 1 (pressure, density index, R_MIN, the diffusion rate).

const H := preload("res://tests/unit/cell_test_helpers_f.gd")
const DT := CellWorldF.TICK_DT
const NO_SKY: PackedInt32Array = []


static func run_tests() -> Array:
	return [
		_test_pressure_definition(),
		_test_light_gas_rises_through_heavy(),
		_test_hot_air_convects(),
		_test_diffusion_mixes_sideways(),
		_test_walls_block(),
		_test_trapped_gas_becomes_request(),
		_test_dust_is_compacted(),
		_test_sleeping_chunk_is_skipped(),
		_test_trapped_mixture(),
		_test_trace_diffuses(),
		_test_density_index(),
		_test_r_min(),
		_test_diffusion_rate(),
		_test_closed_cell_takes_nothing(),
		_test_marking(),
		_test_trace_loss_bounded(),
		_test_full_cell_beside_air_settles(),
		_test_pooling_levels_in_one_tick(),
		_test_link_rates(),
		_test_link_carries_composition_and_energy(),
		_test_link_floor(),
		_test_link_cross_sleeping_pair(),
		_test_sealed_pile_holds_pressure(),
		_test_sealed_pile_blocks_all_three_transports(),
		_test_steam_emerges_through_pile(),
		_test_sky_reset_and_ledger(),
		_test_sky_takes_parcel(),
		_test_bodies_rebuilt_on_kind_change(),
		_test_diffusion_min_q(),
		_test_no_cap_at_tick_dt(),
		_test_snapshot_refreshes_changed_chunk(),
		_test_field_exact_at_tick_end(),
		_test_diffusion_scales_with_permeability(),
		_test_diffusion_cross_sleeping_pair(),
		_test_link_pile_pair_cross_sleeping(),
		_test_sky_reset_books_cooling(),
		_test_new_world_rebuilds_state(),
	]


static func _f(v: float) -> String:
	## Float for a result message: six decimals, trailing zeros trimmed
	## (GDScript's % operator has no %g).
	return String.num(v, 6)


static func _gas(world: CellWorldF, x: int, y: int, sub: int, q: float) -> void:
	world.add_portion(world.idx(x, y), sub, q, CellWorldF.OWNER_GAS)


static func _left(gp: GasPassF, sub: int) -> float:
	## What the pass's ledger counted as left of sub this tick, 0 when nothing.
	return float(gp.ledger.left.get(sub, 0.0))


static func _entered(gp: GasPassF, sub: int) -> float:
	## What the pass's ledger counted as entered of sub this tick, 0 when nothing.
	return float(gp.ledger.entered.get(sub, 0.0))


static func _smallest_portion(world: CellWorldF, sub: int) -> float:
	## Smallest surviving portion of sub over every cell's live slots; INF when none.
	var smallest := INF
	for cell in range(world.cell_count):
		for k in range(world.count[cell]):
			var i := cell * CellWorldF.SLOTS + k
			if world.substance[i] == sub:
				smallest = minf(smallest, world.amount[i])
	return smallest


static func _test_pressure_definition() -> Dictionary:
	## pressure 1 at ambient; doubles at 313 or in half the room
	var w := CellWorldF.new(2, 1)
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.AIR, 1.0)
	w.temperature[w.idx(1, 0)] = 313.0
	var p_ambient := GasPassF.pressure(w, w.idx(0, 0))
	var p_hot := GasPassF.pressure(w, w.idx(1, 0))
	var ok := is_equal_approx(GasPassF.pressure(w, w.idx(0, 0)), 1.0)
	ok = ok and H.near(GasPassF.pressure(w, w.idx(1, 0)), 2.0, 1e-5)
	w.add_portion(w.idx(0, 0), H.SAND, 0.5, CellWorldF.OWNER_POWDER)
	var p_half := GasPassF.pressure(w, w.idx(0, 0))
	ok = ok and H.near(GasPassF.pressure(w, w.idx(0, 0)), 2.0, 1e-5)
	var msg := ("expected pressure 1 for one unit of ambient air, 2 at 313 degrees and 2 in half "
		+ "the room (within 1e-5); got %s / %s / %s") % [_f(p_ambient), _f(p_hot), _f(p_half)]
	return H.result("gas_pressure_definition", ok, msg)


static func _test_light_gas_rises_through_heavy() -> Dictionary:
	## steam under air ends mostly on top, against diffusion
	var w := CellWorldF.new(1, 2)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 1, H.STEAM, 1.0)
	var s := H.all_active(w)
	var gp := GasPassF.new()
	for _i in range(100):
		gp.run(w, p, NO_SKY, s, DT)
	var ok := H.gas_of(w, 0, 0, H.STEAM) > 0.6 and H.gas_of(w, 0, 1, H.AIR) > 0.6
	ok = ok and H.near(H.total_amount(w, H.AIR) + H.total_amount(w, H.STEAM), 2.0, 1e-5)
	var msg := ("expected steam above 0.6 at (0,0) and air above 0.6 at (0,1) after 100 ticks, "
		+ "air plus steam 2 within 1e-5; got steam %s, air %s, total %s") % [
			_f(H.gas_of(w, 0, 0, H.STEAM)), _f(H.gas_of(w, 0, 1, H.AIR)),
			_f(H.total_amount(w, H.AIR) + H.total_amount(w, H.STEAM))]
	return H.result("gas_light_rises", ok, msg)


static func _test_hot_air_convects() -> Dictionary:
	## hot air below carries energy upward
	var w := CellWorldF.new(1, 2)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 1, H.AIR, 1.0)
	w.temperature[w.idx(0, 1)] = 100.0
	var e0 := H.total_energy(w, p)
	GasPassF.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var ok := (w.temperature[w.idx(0, 0)] > 20.0 and w.temperature[w.idx(0, 1)] < 100.0
		and H.near(H.total_energy(w, p), e0, 1e-6))
	var msg := ("expected (0,0) above 20 and (0,1) below 100 after one tick, energy %s within 1e-6; "
		+ "got %s / %s, energy %s") % [
			_f(e0), _f(w.temperature[w.idx(0, 0)]), _f(w.temperature[w.idx(0, 1)]),
			_f(H.total_energy(w, p))]
	return H.result("gas_convection", ok, msg)


static func _test_diffusion_mixes_sideways() -> Dictionary:
	## side by side gases mix to half and half
	var w := CellWorldF.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.STEAM, 1.0)
	var s := H.all_active(w)
	var gp := GasPassF.new()
	for _i in range(100):
		gp.run(w, p, NO_SKY, s, DT)
	var ok := H.near(H.gas_of(w, 0, 0, H.AIR), 0.5, 0.05) and H.near(H.gas_of(w, 1, 0, H.STEAM), 0.5, 0.05)
	ok = ok and H.near(H.total_amount(w, H.AIR), 1.0, 1e-5)
	var msg := ("expected air 0.5 at (0,0) and steam 0.5 at (1,0) within 0.05 after 100 ticks, "
		+ "air total 1 within 1e-5; got air %s, steam %s, air total %s") % [
			_f(H.gas_of(w, 0, 0, H.AIR)), _f(H.gas_of(w, 1, 0, H.STEAM)), _f(H.total_amount(w, H.AIR))]
	return H.result("gas_diffusion", ok, msg)


static func _test_walls_block() -> Dictionary:
	## no gas crosses or enters a wall
	var w := CellWorldF.new(3, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2.0)
	w.mask[w.idx(1, 0)] = CellWorldF.MASK_WALL
	var s := H.all_active(w)
	var gp := GasPassF.new()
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
	var w := CellWorldF.new(1, 1)
	var p := H.make_props()
	w.add_portion(0, H.WATER, 1.0, CellWorldF.OWNER_LIQUID)
	_gas(w, 0, 0, H.AIR, 0.5)
	w.temperature[0] = 30.0
	GasPassF.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var ok := w.spawn_requests.size() == 1 and is_equal_approx(w.gas_quantity(0), 0.0)
	if ok:
		var req: Dictionary = w.spawn_requests[0]
		ok = (int(req["kind"]) == CellWorldF.KIND_GAS and int(req["substance"]) == H.AIR
			and is_equal_approx(float(req["amount"]), 0.5) and is_equal_approx(float(req["temperature"]), 30.0))
	var msg := ("expected one request {cell 0, substance %d, kind %d, amount 0.5, temperature 30} "
		+ "and gas 0 left; got %d request(s) %s, gas %s") % [
			H.AIR, CellWorldF.KIND_GAS, w.spawn_requests.size(), str(w.spawn_requests),
			_f(w.gas_quantity(0))]
	return H.result("gas_trapped", ok, msg)


static func _test_dust_is_compacted() -> Dictionary:
	## a quantity below AMOUNT_EPS does not keep its slot
	var w := CellWorldF.new(3, 3)
	var p := H.make_props()
	_gas(w, 1, 1, H.STEAM, 1e-8)
	GasPassF.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var ok := w.count[w.idx(1, 1)] == 0
	var msg := "expected no portion left at (1,1) after one tick; got count %d, gas %s" % [
		w.count[w.idx(1, 1)], _f(w.gas_quantity(w.idx(1, 1)))]
	return H.result("gas_dust_compacted", ok, msg)


static func _test_sleeping_chunk_is_skipped() -> Dictionary:
	## an inactive chunk exchanges nothing
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2.0)
	var s := ChunkSleep.new(w.width, w.height)
	s.begin_tick()
	s.begin_tick()
	GasPassF.new().run(w, p, NO_SKY, s, DT)
	var ok := is_equal_approx(w.gas_quantity(w.idx(0, 0)), 2.0)
	var msg := "expected gas 2 still at (0,0) with every chunk asleep; got %s, air total %s" % [
		_f(w.gas_quantity(w.idx(0, 0))), _f(H.total_amount(w, H.AIR))]
	return H.result("gas_sleeps", ok, msg)


static func _test_trapped_mixture() -> Dictionary:
	## a closed cell's gas mixture leaves as one request per substance, nothing relabelled
	var w := CellWorldF.new(1, 1)
	var p := H.make_props()
	w.add_portion(0, H.WATER, 1.0, CellWorldF.OWNER_LIQUID)
	_gas(w, 0, 0, H.AIR, 0.3)
	_gas(w, 0, 0, H.STEAM, 0.5)
	w.temperature[0] = 60.0
	GasPassF.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var air_requests := 0
	var steam_requests := 0
	var other_requests := 0
	for req in w.spawn_requests:
		var gas_at_60 := int(req["kind"]) == CellWorldF.KIND_GAS and is_equal_approx(float(req["temperature"]), 60.0)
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
	var w := CellWorldF.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 0, H.STEAM, 1e-4)
	_gas(w, 1, 0, H.AIR, 1.0)
	var s := H.all_active(w)
	var gp := GasPassF.new()
	for _i in range(200):
		gp.run(w, p, NO_SKY, s, DT)
	var left := H.gas_of(w, 0, 0, H.STEAM)
	var right := H.gas_of(w, 1, 0, H.STEAM)
	var smallest := _smallest_portion(w, H.STEAM)
	var ok := (H.near(left, 5e-5, 1e-5) and H.near(right, 5e-5, 1e-5)
		and H.near(H.total_amount(w, H.STEAM), 1e-4, 1e-9) and smallest > CellWorldF.AMOUNT_EPS)
	var msg := ("expected steam within 20 percent of 5e-5 on each side after 200 ticks, total 1e-4 "
		+ "within 1e-9 and no portion at or below AMOUNT_EPS; got %s / %s, total %s, smallest portion %s") % [
			String.num_scientific(left), String.num_scientific(right),
			String.num_scientific(H.total_amount(w, H.STEAM)), String.num_scientific(smallest)]
	return H.result("gas_trace_diffuses", ok, msg)


static func _test_density_index() -> Dictionary:
	## d = sum(Q_s rho_s) / Q * tau: air 1 + steam 1 at ambient gives (0.0012 +
	## 0.0006) / 2 = 0.0009, at 313 degrees (tau 293 / 586 = 0.5) 0.00045, and a
	## cell without gas 0. Break: drop the division by Q, or the tau factor.
	var w := CellWorldF.new(3, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 0, H.STEAM, 1.0)
	_gas(w, 1, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.STEAM, 1.0)
	w.temperature[w.idx(1, 0)] = 313.0
	var d_ambient := GasPassF.density_index(w, p, w.idx(0, 0))
	var d_hot := GasPassF.density_index(w, p, w.idx(1, 0))
	var d_empty := GasPassF.density_index(w, p, w.idx(2, 0))
	var ok := H.near(d_ambient, 0.0009, 1e-9) and H.near(d_hot, 0.00045, 1e-9) and d_empty == 0.0
	var msg := "expected density index 0.0009 at ambient, 0.00045 at 313 degrees, 0 for an empty cell; got %s, %s, %s" % [
		String.num_scientific(d_ambient), String.num_scientific(d_hot), String.num_scientific(d_empty)]
	return H.result("gas_density_index", ok, msg)


static func _test_r_min() -> Dictionary:
	## r = max(room, R_MIN) with R_MIN 0.05: air 0.1 in a cell with room 0.01 (sand
	## 0.99) has pressure 0.1 / 0.05 = 2, the same with room 0 (sand 1.0), while
	## room 0.1 (sand 0.9) gives 1. Break: drop the maxf, or set R_MIN to 0.
	var w := CellWorldF.new(3, 1)
	for x: int in [0, 1, 2]:
		_gas(w, x, 0, H.AIR, 0.1)
	w.add_portion(w.idx(0, 0), H.SAND, 0.99, CellWorldF.OWNER_POWDER)
	w.add_portion(w.idx(1, 0), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	w.add_portion(w.idx(2, 0), H.SAND, 0.9, CellWorldF.OWNER_POWDER)
	var p_near_full := GasPassF.pressure(w, w.idx(0, 0))
	var p_full := GasPassF.pressure(w, w.idx(1, 0))
	var p_open := GasPassF.pressure(w, w.idx(2, 0))
	var ok := (H.near(p_near_full, 2.0, 1e-5) and H.near(p_full, 2.0, 1e-5) and H.near(p_open, 1.0, 1e-5)
		and is_equal_approx(GasPassF.R_MIN, 0.05))
	var msg := "expected pressure 2 with room 0.01, 2 with room 0, 1 with room 0.1, R_MIN 0.05; got %s, %s, %s, %s" % [
		_f(p_near_full), _f(p_full), _f(p_open), _f(GasPassF.R_MIN)]
	return H.result("gas_r_min", ok, msg)


static func _test_diffusion_rate() -> Dictionary:
	## D = DIFF_RATE (x_c - x_n) dt min(Q_c, Q_n): pure air beside pure steam at
	## equal pressure exchanges 0.2 * 1 * 0.1 * 1 = 0.02 of each, composition only
	## (each cell keeps quantity 1). Break: change DIFF_RATE, or use max(Q).
	var w := CellWorldF.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.STEAM, 1.0)
	GasPassF.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var ok := (H.near(H.gas_of(w, 0, 0, H.AIR), 0.98, 1e-5) and H.near(H.gas_of(w, 0, 0, H.STEAM), 0.02, 1e-5)
		and H.near(H.gas_of(w, 1, 0, H.STEAM), 0.98, 1e-5) and H.near(H.gas_of(w, 1, 0, H.AIR), 0.02, 1e-5)
		and H.near(w.gas_quantity(w.idx(0, 0)), 1.0, 1e-5) and H.near(w.gas_quantity(w.idx(1, 0)), 1.0, 1e-5)
		and is_equal_approx(GasPassF.DIFF_RATE, 0.2))
	var msg := ("expected air 0.98 + steam 0.02 left and steam 0.98 + air 0.02 right, quantity 1 each, "
		+ "DIFF_RATE 0.2; got air %s steam %s (Q %s), steam %s air %s (Q %s), DIFF_RATE %s") % [
			_f(H.gas_of(w, 0, 0, H.AIR)), _f(H.gas_of(w, 0, 0, H.STEAM)), _f(w.gas_quantity(w.idx(0, 0))),
			_f(H.gas_of(w, 1, 0, H.STEAM)), _f(H.gas_of(w, 1, 0, H.AIR)), _f(w.gas_quantity(w.idx(1, 0))),
			_f(GasPassF.DIFF_RATE)]
	return H.result("gas_diffusion_rate", ok, msg)


static func _test_closed_cell_takes_nothing() -> Dictionary:
	## A closed cell (room 0 and liquid at or above LIQ_MIN: sand 0.875 + water
	## 0.125) is neither free nor pile, so no link pairs with it and no
	## diffusion reaches it: air 2.0 beside it keeps all of it over five ticks
	## and, holding no gas, it raises no request. Room 0 with liquid below
	## LIQ_MIN (sand 0.9 + water 0.1) is a pile, not closed: its capacity is
	## R_MIN 0.05, so the link's q_eq = 2 / (1 + 1 / 0.05) = 0.095238 and its
	## quarter, 0.02381, enters in one tick: 1.97619 / 0.02381. Break: compare
	## liquid with > LIQ_MIN in the kind rule, or let a closed cell pair in the
	## link sweep.
	var p := H.make_props()
	var w := CellWorldF.new(2, 1)
	_gas(w, 0, 0, H.AIR, 2.0)
	w.add_portion(w.idx(1, 0), H.SAND, 0.875, CellWorldF.OWNER_POWDER)
	w.add_portion(w.idx(1, 0), H.WATER, CellWorldF.LIQ_MIN, CellWorldF.OWNER_LIQUID)
	var gp := GasPassF.new()
	for _i in range(5):
		gp.run(w, p, NO_SKY, H.all_active(w), DT)
	var closed_ok := (is_equal_approx(w.gas_quantity(w.idx(0, 0)), 2.0) and is_equal_approx(w.gas_quantity(w.idx(1, 0)), 0.0)
		and w.spawn_requests.is_empty())
	var w2 := CellWorldF.new(2, 1)
	_gas(w2, 0, 0, H.AIR, 2.0)
	w2.add_portion(w2.idx(1, 0), H.SAND, 0.9, CellWorldF.OWNER_POWDER)
	w2.add_portion(w2.idx(1, 0), H.WATER, 0.1, CellWorldF.OWNER_LIQUID)
	GasPassF.new().run(w2, p, NO_SKY, H.all_active(w2), DT)
	var open_ok := H.near(w2.gas_quantity(w2.idx(0, 0)), 1.97619, 1e-5) and H.near(w2.gas_quantity(w2.idx(1, 0)), 0.02381, 1e-5)
	var msg := ("expected air 2 / 0 and no request beside sand 0.875 + water 0.125 after five ticks, and "
		+ "1.97619 / 0.02381 beside sand 0.9 + water 0.1 after one; got %s / %s with %d request(s), and %s / %s") % [
			_f(w.gas_quantity(w.idx(0, 0))), _f(w.gas_quantity(w.idx(1, 0))), w.spawn_requests.size(),
			_f(w2.gas_quantity(w2.idx(0, 0))), _f(w2.gas_quantity(w2.idx(1, 0)))]
	return H.result("gas_closed_cell_takes_nothing", closed_ok and open_ok, msg)


static func _test_marking() -> Dictionary:
	## A quiet field (uniform air at ambient, sky cells at ambient air) marks no
	## chunk; a puff at (0,0) of a 16x16 world marks chunk 0 and not chunk 3:
	## pooling spreads the puff's surplus 1 / 256 per cell, under the mark
	## threshold, so only the puff's own chunk is marked.
	## Break: mark every visited cell, or never mark.
	var p := H.make_props()
	var w := CellWorldF.new(16, 16)
	for cell in range(w.cell_count):
		w.add_portion(cell, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	var s := ChunkSleep.new(w.width, w.height)
	s.begin_tick()
	var gp := GasPassF.new()
	gp.run(w, p, PackedInt32Array([w.idx(0, 0), w.idx(15, 0)]), s, DT)
	var quiet := s.changed[0] == 0 and s.changed[1] == 0 and s.changed[2] == 0 and s.changed[3] == 0
	w.add_portion(w.idx(0, 0), H.AIR, 1.0, CellWorldF.OWNER_GAS)
	gp.run(w, p, NO_SKY, s, DT)
	var puffed := s.changed[0] == 1 and s.changed[3] == 0
	var msg := "expected changed [0, 0, 0, 0] for a quiet field, then chunk 0 marked and chunk 3 not after a puff; got quiet %s, after the puff [%d, %d, %d, %d]" % [
		str(quiet), s.changed[0], s.changed[1], s.changed[2], s.changed[3]]
	return H.result("gas_marking", quiet and puffed, msg)


static func _test_trace_loss_bounded() -> Dictionary:
	## The dust rule against the 13.3 tolerance: a full cell of steam (1.0) at
	## (7,7) of a 16x16 field of air 1.0 spreads for 300 ticks; parcels under
	## AMOUNT_EPS at its front are compacted away, so some steam is lost
	## (measured 1.8e-3) and never created; the loss stays within an eighth of a
	## cell, the air (256) is conserved to float32 rounding (measured 3e-6,
	## asserted to one part in 1e6), and no amount goes negative or non-finite.
	## Break: create matter in a diffusion move (_move_substance), which lifts
	## the steam total above 1.
	var w := CellWorldF.new(16, 16)
	var p := H.make_props()
	for cell in range(w.cell_count):
		w.add_portion(cell, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	_gas(w, 7, 7, H.STEAM, 1.0)
	var s := H.all_active(w)
	var gp := GasPassF.new()
	var peak := 0.0
	for _i in range(300):
		gp.run(w, p, NO_SKY, s, DT)
		peak = maxf(peak, H.total_amount(w, H.STEAM))
	var steam := H.total_amount(w, H.STEAM)
	var air := H.total_amount(w, H.AIR)
	var loss := 1.0 - steam
	var lowest := 0.0
	var finite := true
	for i in range(w.cell_count * CellWorldF.SLOTS):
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


static func _test_full_cell_beside_air_settles() -> Dictionary:
	## A full sand cell holding air 0.1 (capacity R_MIN 0.05, pressure 2) beside
	## air 1.0 (pressure 1), no sky. Each tick the link moves a quarter of the
	## equalising transfer out of the full cell, so the pressure difference
	## falls by 0.75 per tick (1, 0.75, 0.5625, ...) toward Q 1.047619 /
	## 0.052381 without ever overshooting, until it is under PRESSURE_EPS:
	## 0.75^18 = 0.005632 still moves, 0.75^19 = 0.004228 does not, so after the
	## move of tick 18 (0-based) the pair is at rest with Q (1.1 + 0.004228) /
	## 21 = 0.052582 in the full cell and 1.047418 in the air cell, and the
	## chunk, driven as CellTickF drives it (begin_tick before each run), is
	## asleep from tick 20. The air cell is a body of one, so pooling never
	## moves it. Before the clamp this pair was a limit cycle (Q 0.039 to
	## 0.076, every tick marking its chunk); without the floor it crept on to
	## tick 36, where the move fell under MOVE_EPS. Break: drop the
	## EQUALISE_FRACTION clamp of the link flux, or the PRESSURE_EPS check of
	## the link (asleep at tick 36, difference 4.2e-5).
	var w := CellWorldF.new(2, 1)
	var p := H.make_props()
	var air := w.idx(0, 0)
	var full := w.idx(1, 0)
	_gas(w, 0, 0, H.AIR, 1.0)
	w.add_portion(full, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	_gas(w, 1, 0, H.AIR, 0.1)
	var s := ChunkSleep.new(w.width, w.height)
	var gp := GasPassF.new()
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
		var d := absf(GasPassF.pressure(w, air) - GasPassF.pressure(w, full))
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
	var ok := (grew == 0 and flips == 0 and H.near(diffs[59], rest_diff, 1e-5) and diffs[59] < GasPassF.PRESSURE_EPS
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


static func _test_pooling_levels_in_one_tick() -> Dictionary:
	## A puff of air 2.0 at (0,0) of an empty sealed 4x4 is one body of 16
	## cells (C 1 each): no link, parcel or diffusion flux applies to it, and
	## pooling levels it in the first tick to P = 2 / 16 = 0.125 in every cell
	## (within 1e-6), the air total still 2, so every 4-neighbour pair is
	## within PRESSURE_EPS; after begin_tick a second tick finds every cell at
	## its target and marks no chunk. Break: skip pooling (2 / 0 after one
	## tick, the first pair 2 apart, and the second tick marks nothing only
	## because nothing else moves air in this world).
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2.0)
	var s := H.awake(w)
	var gp := GasPassF.new()
	gp.run(w, p, NO_SKY, s, DT)
	var lo := 10.0
	var hi := 0.0
	var worst_pair := 0.0
	for cell in range(w.cell_count):
		lo = minf(lo, w.gas_quantity(cell))
		hi = maxf(hi, w.gas_quantity(cell))
		if w.cell_x(cell) + 1 < w.width:
			worst_pair = maxf(worst_pair, absf(GasPassF.pressure(w, cell) - GasPassF.pressure(w, cell + 1)))
		if w.cell_y(cell) + 1 < w.height:
			worst_pair = maxf(worst_pair, absf(GasPassF.pressure(w, cell) - GasPassF.pressure(w, cell + w.width)))
	var total := H.total_amount(w, H.AIR)
	s.begin_tick()
	gp.run(w, p, NO_SKY, s, DT)
	var marked := 0
	for c in s.changed:
		marked += c
	var ok := (H.near(lo, 0.125, 1e-6) and H.near(hi, 0.125, 1e-6) and H.near(total, 2.0, 1e-6)
		and worst_pair < GasPassF.PRESSURE_EPS and marked == 0)
	var msg := ("expected every cell at 0.125 within 1e-6 after one tick, air total 2, every pair under PRESSURE_EPS "
		+ "apart and no chunk marked by a second tick; got min %s, max %s, total %s, worst pair %s, %d chunk(s) "
		+ "marked") % [_f(lo), _f(hi), _f(total), String.num_scientific(worst_pair), marked]
	return H.result("gas_pooling_levels_in_one_tick", ok, msg)


static func _link_rate_case(permeability: float, dt: float) -> PackedFloat32Array:
	## 2x1: (0,0) sand 1.0 + air 0.1 (a pile, capacity R_MIN 0.05, pressure 2)
	## beside (1,0) air 1.0; sand at the given permeability; one tick at dt.
	## Returns the two gas quantities.
	var p := H.make_props()
	p.permeability[H.SAND] = permeability
	var w := CellWorldF.new(2, 1)
	w.add_portion(w.idx(0, 0), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	_gas(w, 0, 0, H.AIR, 0.1)
	_gas(w, 1, 0, H.AIR, 1.0)
	GasPassF.new().run(w, p, NO_SKY, H.all_active(w), dt)
	return PackedFloat32Array([w.gas_quantity(w.idx(0, 0)), w.gas_quantity(w.idx(1, 0))])


static func _test_link_rates() -> Dictionary:
	## The pile link moves q = min(perm * PORE_RATE * dt, EQUALISE_FRACTION) *
	## q_eq (design 4.3). A full sand cell with air 0.1 (pressure 2) beside air
	## 1.0 (pressure 1): q_eq = 1 / (1 / 0.05 + 1) = 1 / 21 = 0.047619. At
	## permeability 1 the rate term 2.5 * 0.1 = 0.25 meets the clamp, so a
	## quarter moves, 0.011905: 0.088095 / 1.011905. At 0.5 the rate term is
	## 0.125: 0.005952 moves, 0.094048 / 1.005952. At 0 the pair is skipped:
	## 0.1 / 1.0. At dt 1.0 and permeability 1 the rate term 2.5 is clamped to
	## the quarter again: 0.088095 (each within 1e-6). The free cell is a body
	## of one, so pooling leaves what the link delivered; the two cells hold
	## one air portion each, so diffusion skips the pair. Break: drop perm from
	## the rate (the 0.5 case moves a quarter), or the min against
	## EQUALISE_FRACTION (the dt 1 case moves 2.5 q_eq).
	var full := _link_rate_case(1.0, DT)
	var half := _link_rate_case(0.5, DT)
	var sealed := _link_rate_case(0.0, DT)
	var slow := _link_rate_case(1.0, 1.0)
	var ok := (H.near(full[0], 0.088095, 1e-6) and H.near(full[1], 1.011905, 1e-6)
		and H.near(half[0], 0.094048, 1e-6) and H.near(half[1], 1.005952, 1e-6)
		and H.near(sealed[0], 0.1, 1e-6) and H.near(sealed[1], 1.0, 1e-6)
		and H.near(slow[0], 0.088095, 1e-6) and H.near(slow[1], 1.011905, 1e-6)
		and is_equal_approx(GasPassF.PORE_RATE, 2.5) and is_equal_approx(GasPassF.EQUALISE_FRACTION, 0.25))
	var msg := ("expected 0.088095 / 1.011905 at permeability 1, 0.094048 / 1.005952 at 0.5, 0.1 / 1 at 0 and "
		+ "0.088095 / 1.011905 at dt 1 (within 1e-6), PORE_RATE 2.5, EQUALISE_FRACTION 0.25; got %s / %s, %s / %s, "
		+ "%s / %s, %s / %s, PORE_RATE %s, EQUALISE_FRACTION %s") % [
			_f(full[0]), _f(full[1]), _f(half[0]), _f(half[1]), _f(sealed[0]), _f(sealed[1]), _f(slow[0]), _f(slow[1]),
			_f(GasPassF.PORE_RATE), _f(GasPassF.EQUALISE_FRACTION)]
	return H.result("gas_link_rates", ok, msg)


static func _test_link_carries_composition_and_energy() -> Dictionary:
	## The link moves the source's whole mix with its energy. 2x1: (0,0) sand
	## 1.0 + air 0.05 + steam 0.05 at 60 degrees (tau 293 / 333 = 0.879880,
	## capacity 0.05 * 0.879880 = 0.043994, pressure 0.1 / 0.043994 =
	## 2.273038); (1,0) air 0.5 + steam 0.5 at 20 (pressure 1). q_eq =
	## 1.273038 / (1 / 0.043994 + 1) = 0.053646, its quarter 0.013411 is a
	## fraction 0.134115 of the pile's 0.1: each pile portion loses 0.006706,
	## so the pile holds air 0.043294 + steam 0.043294, still at 60, and the
	## free cell air 0.506706 + steam 0.506706 (within 1e-5). The free cell's
	## thermal mass 0.5 * 0.000288 + 0.5 * 0.0003 = 0.000294 at 20 takes
	## 0.006706 * (0.000288 + 0.0003) = 3.943e-6 at 60: (0.00588 + 2.366e-4) /
	## 2.97943e-4 = 20.5294 degrees (within 0.01); energy e0 = 30.007644 is
	## conserved within 1e-6. The two mixes have equal mole fractions, so
	## diffusion moves nothing. Break: move the flux from the first gas slot
	## only (the pile keeps its steam), or carry no energy (the free cell stays
	## at 20).
	var w := CellWorldF.new(2, 1)
	var p := H.make_props()
	var pile := w.idx(0, 0)
	w.add_portion(pile, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	_gas(w, 0, 0, H.AIR, 0.05)
	_gas(w, 0, 0, H.STEAM, 0.05)
	w.temperature[pile] = 60.0
	_gas(w, 1, 0, H.AIR, 0.5)
	_gas(w, 1, 0, H.STEAM, 0.5)
	var e0 := H.total_energy(w, p)
	GasPassF.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var ok := (H.near(H.gas_of(w, 0, 0, H.AIR), 0.043294, 1e-5) and H.near(H.gas_of(w, 0, 0, H.STEAM), 0.043294, 1e-5)
		and H.near(H.gas_of(w, 1, 0, H.AIR), 0.506706, 1e-5) and H.near(H.gas_of(w, 1, 0, H.STEAM), 0.506706, 1e-5)
		and H.near(w.temperature[pile], 60.0, 0.01) and H.near(w.temperature[w.idx(1, 0)], 20.5294, 0.01)
		and H.near(H.total_energy(w, p), e0, 1e-6))
	var msg := ("expected the pile at air 0.043294 + steam 0.043294 at 60 and the free cell at air 0.506706 + steam "
		+ "0.506706 at 20.5294 (within 1e-5, 0.01), energy %s within 1e-6; got air %s + steam %s at %s, air %s + "
		+ "steam %s at %s, energy %s") % [
			_f(e0), _f(H.gas_of(w, 0, 0, H.AIR)), _f(H.gas_of(w, 0, 0, H.STEAM)), _f(w.temperature[pile]),
			_f(H.gas_of(w, 1, 0, H.AIR)), _f(H.gas_of(w, 1, 0, H.STEAM)), _f(w.temperature[w.idx(1, 0)]),
			_f(H.total_energy(w, p))]
	return H.result("gas_link_carries_composition_and_energy", ok, msg)


static func _test_link_floor() -> Dictionary:
	## A link whose pressure difference is under PRESSURE_EPS (0.005) moves
	## nothing and marks nothing: a full sand cell with air 0.0502 (pressure
	## 1.004) beside air 1.0 keeps both quantities with the chunk unmarked. At
	## air 0.0503 (pressure 1.006) q_eq = 0.006 / 21 = 0.000285714 and its
	## quarter, 7.142857e-5, moves: 0.0502286 / 1.0000714 (within 1e-7) and the
	## chunk is marked. Break: change PRESSURE_EPS, or drop the check (the
	## 1.004 case moves 4.76e-5 and marks).
	var p := H.make_props()
	var w := CellWorldF.new(2, 1)
	w.add_portion(w.idx(0, 0), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	_gas(w, 0, 0, H.AIR, 0.0502)
	_gas(w, 1, 0, H.AIR, 1.0)
	var before_pile := w.gas_quantity(w.idx(0, 0))
	var before_free := w.gas_quantity(w.idx(1, 0))
	var s := H.awake(w)
	GasPassF.new().run(w, p, NO_SKY, s, DT)
	var still := (w.gas_quantity(w.idx(0, 0)) == before_pile and w.gas_quantity(w.idx(1, 0)) == before_free
		and s.changed[0] == 0)
	var w2 := CellWorldF.new(2, 1)
	w2.add_portion(w2.idx(0, 0), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	_gas(w2, 0, 0, H.AIR, 0.0503)
	_gas(w2, 1, 0, H.AIR, 1.0)
	var s2 := H.awake(w2)
	GasPassF.new().run(w2, p, NO_SKY, s2, DT)
	var moved := (H.near(w2.gas_quantity(w2.idx(0, 0)), 0.0502286, 1e-7)
		and H.near(w2.gas_quantity(w2.idx(1, 0)), 1.0000714, 1e-7) and s2.changed[0] == 1)
	var ok := still and moved and is_equal_approx(GasPassF.PRESSURE_EPS, 0.005)
	var msg := ("expected 0.0502 / 1 kept with the chunk unmarked, 0.0502286 / 1.0000714 (within 1e-7) with it marked, "
		+ "PRESSURE_EPS 0.005; got %s / %s marked %d, %s / %s marked %d, PRESSURE_EPS %s") % [
			String.num(w.gas_quantity(w.idx(0, 0)), 7), String.num(w.gas_quantity(w.idx(1, 0)), 7), s.changed[0],
			String.num(w2.gas_quantity(w2.idx(0, 0)), 7), String.num(w2.gas_quantity(w2.idx(1, 0)), 7), s2.changed[0],
			_f(GasPassF.PRESSURE_EPS)]
	return H.result("gas_link_floor", ok, msg)


static func _cross_case(active_left: int, active_right: int) -> PackedFloat32Array:
	## 16x1 world (two chunks); (7,0) sand 1.0 + air 0.1 (a pile at pressure 2)
	## beside (8,0) air 1.0 across the chunk border, walls at (6,0) and (9,0)
	## so the border pair is the pile's only link and the free cell a body of
	## one that pooling leaves alone; active set per chunk; one tick. Returns
	## the two gas quantities.
	var p := H.make_props()
	var w := CellWorldF.new(16, 1)
	w.mask[w.idx(6, 0)] = CellWorldF.MASK_WALL
	w.mask[w.idx(9, 0)] = CellWorldF.MASK_WALL
	w.add_portion(w.idx(7, 0), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	_gas(w, 7, 0, H.AIR, 0.1)
	_gas(w, 8, 0, H.AIR, 1.0)
	GasPassF.new().run(w, p, NO_SKY, H.half_awake(w, active_left, active_right), DT)
	return PackedFloat32Array([w.gas_quantity(w.idx(7, 0)), w.gas_quantity(w.idx(8, 0))])


static func _test_link_cross_sleeping_pair() -> Dictionary:
	## A pile-free pair across a chunk border is listed once: from the pile
	## when its chunk is active, from the free cell only when the pile's chunk
	## sleeps. With the left chunk active, the right one, or both, the quarter
	## of q_eq = 1 / 21 moves once: 0.088095 / 1.011905 (within 1e-6), never a
	## second exchange on top of the first; with neither active the pass
	## returns at once: 0.1 / 1.0. Break: list the pair from both sides when
	## both chunks are active (two moves), or never from the free side (the
	## right-only case moves nothing).
	var left := _cross_case(1, 0)
	var right := _cross_case(0, 1)
	var both := _cross_case(1, 1)
	var neither := _cross_case(0, 0)
	var ok := true
	for r: PackedFloat32Array in [left, right, both]:
		ok = ok and H.near(r[0], 0.088095, 1e-6) and H.near(r[1], 1.011905, 1e-6)
	ok = ok and H.near(neither[0], 0.1, 1e-6) and H.near(neither[1], 1.0, 1e-6)
	var msg := ("expected 0.088095 / 1.011905 with the left chunk active, the right, and both, 0.1 / 1 with neither; "
		+ "got %s / %s, %s / %s, %s / %s, %s / %s") % [
			_f(left[0]), _f(left[1]), _f(right[0]), _f(right[1]), _f(both[0]), _f(both[1]), _f(neither[0]),
			_f(neither[1])]
	return H.result("gas_link_cross_sleeping_pair", ok, msg)


static func _pile_row(air_mid: float) -> CellWorldF:
	## 3x1 of full sand cells (piles, capacity R_MIN 0.05 each) holding air
	## 0.05, air_mid and 0.05.
	var w := CellWorldF.new(3, 1)
	for x in range(3):
		w.add_portion(w.idx(x, 0), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	_gas(w, 0, 0, H.AIR, 0.05)
	_gas(w, 1, 0, H.AIR, air_mid)
	_gas(w, 2, 0, H.AIR, 0.05)
	return w


static func _test_sealed_pile_holds_pressure() -> Dictionary:
	## Pile-pile links obey the pair permeability. 3x1 of full sand cells with
	## air 0.05 / 0.2 / 0.05 (pressures 1 / 4 / 1): at permeability[SAND] 0
	## every pair is skipped, so ten ticks change nothing and mark nothing. At
	## permeability 1 each pair moves a quarter of its q_eq = 3 / (20 + 20) =
	## 0.075 in the first tick, 0.01875 out of the middle cell each way, each
	## flux moving its own quantity: 0.06875 / 0.1625 / 0.06875 (within 1e-6).
	## Break: skip pile-pile pairs (the permeable row keeps 0.05 / 0.2 / 0.05),
	## or apply the second flux as a fraction of the snapshot quantity (the
	## middle keeps 0.164258).
	var sealed := H.make_props()
	sealed.permeability[H.SAND] = 0.0
	var w := _pile_row(0.2)
	var before := PackedFloat32Array([w.gas_quantity(0), w.gas_quantity(1), w.gas_quantity(2)])
	var s := H.awake(w)
	var gp := GasPassF.new()
	for _i in range(10):
		gp.run(w, sealed, NO_SKY, s, DT)
	var held := (w.gas_quantity(0) == before[0] and w.gas_quantity(1) == before[1] and w.gas_quantity(2) == before[2]
		and s.changed[0] == 0)
	var w2 := _pile_row(0.2)
	GasPassF.new().run(w2, H.make_props(), NO_SKY, H.all_active(w2), DT)
	var spread := (H.near(w2.gas_quantity(w2.idx(0, 0)), 0.06875, 1e-6) and H.near(w2.gas_quantity(w2.idx(1, 0)), 0.1625, 1e-6)
		and H.near(w2.gas_quantity(w2.idx(2, 0)), 0.06875, 1e-6))
	var msg := ("expected 0.05 / 0.2 / 0.05 kept and the chunk unmarked after ten ticks at permeability 0, then "
		+ "0.06875 / 0.1625 / 0.06875 (within 1e-6) after one tick at permeability 1; got %s / %s / %s marked %d, "
		+ "then %s / %s / %s") % [
			_f(w.gas_quantity(w.idx(0, 0))), _f(w.gas_quantity(w.idx(1, 0))), _f(w.gas_quantity(w.idx(2, 0))),
			s.changed[0], _f(w2.gas_quantity(w2.idx(0, 0))), _f(w2.gas_quantity(w2.idx(1, 0))),
			_f(w2.gas_quantity(w2.idx(2, 0)))]
	return H.result("gas_sealed_pile_holds_pressure", held and spread, msg)


static func _test_sealed_pile_blocks_all_three_transports() -> Dictionary:
	## A permeability-0 pile seals the link, the advection step and diffusion
	## alike (design 4.1). 1x3: (0,0) air 1.0; (0,1) sand 1.0 + air 0.05 with
	## permeability[SAND] 0 (a pile at pressure 1 whose pair permeability is
	## 0); (0,2) steam 1.0 + air 1.0 (pressure 2). The link (0,1)-(0,2) has
	## perm_pair 0 and is skipped; the steam parcel's step into the pore is
	## q_step = min(1, 0.05) * 0 and stops; both diffusion pairs are skipped
	## at perm_pair 0. Twenty ticks: (0,0) air 1.0 and no steam, (0,1) air
	## 0.05 and no steam, (0,2) steam 1.0 + air 1.0. Break: gate only the link
	## by perm (steam enters the pore and climbs out).
	var p := H.make_props()
	p.permeability[H.SAND] = 0.0
	var w := CellWorldF.new(1, 3)
	_gas(w, 0, 0, H.AIR, 1.0)
	w.add_portion(w.idx(0, 1), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	_gas(w, 0, 1, H.AIR, 0.05)
	_gas(w, 0, 2, H.STEAM, 1.0)
	_gas(w, 0, 2, H.AIR, 1.0)
	var s := H.all_active(w)
	var gp := GasPassF.new()
	for _i in range(20):
		gp.run(w, p, NO_SKY, s, DT)
	var ok := (H.gas_of(w, 0, 0, H.AIR) == 1.0 and H.gas_of(w, 0, 0, H.STEAM) == 0.0
		and H.near(H.gas_of(w, 0, 1, H.AIR), 0.05, 1e-9) and H.gas_of(w, 0, 1, H.STEAM) == 0.0
		and H.gas_of(w, 0, 2, H.STEAM) == 1.0 and H.gas_of(w, 0, 2, H.AIR) == 1.0)
	var msg := ("expected after 20 ticks (0,0) air 1 and no steam, (0,1) air 0.05 and no steam, (0,2) steam 1 + air 1; "
		+ "got (0,0) air %s steam %s, (0,1) air %s steam %s, (0,2) steam %s air %s") % [
			_f(H.gas_of(w, 0, 0, H.AIR)), _f(H.gas_of(w, 0, 0, H.STEAM)), _f(H.gas_of(w, 0, 1, H.AIR)),
			_f(H.gas_of(w, 0, 1, H.STEAM)), _f(H.gas_of(w, 0, 2, H.STEAM)), _f(H.gas_of(w, 0, 2, H.AIR))]
	return H.result("gas_sealed_pile_blocks_all_three_transports", ok, msg)


static func _pile_column() -> CellWorldF:
	## 1x8: (0,0) sky with air 1.0; (0,1), (0,2), (0,3) air 1.0; (0,4), (0,5),
	## (0,6) sand 1.0 + air 0.05 (piles at pressure 1); (0,7) steam 1.0 + air
	## 1.0 (pressure 2).
	var w := CellWorldF.new(1, 8)
	w.mask[w.idx(0, 0)] = CellWorldF.MASK_SKY
	for y in range(4):
		_gas(w, 0, y, H.AIR, 1.0)
	for y in range(4, 7):
		w.add_portion(w.idx(0, y), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
		_gas(w, 0, y, H.AIR, 0.05)
	_gas(w, 0, 7, H.STEAM, 1.0)
	_gas(w, 0, 7, H.AIR, 1.0)
	return w


static func _pore_steam(world: CellWorldF) -> float:
	## The most steam held by any of the three pore cells of _pile_column.
	var most := 0.0
	for y in range(4, 7):
		most = maxf(most, H.gas_of(world, 0, y, H.STEAM))
	return most


static func _test_steam_emerges_through_pile() -> Dictionary:
	## Steam under a three-cell pile reaches the sky through the pores (design
	## 4.3, 4.4). The _pile_column world, sky list [(0,0)]. Tick 1, in run
	## order: the link (0,7)-(0,6) moves a quarter of q_eq = 1 / 21 of the
	## (0,7) mix into the pore (steam 0.005952 + air 0.005952, pore Q 0.061905,
	## (0,7) Q 1.988095); advection walks that pore's steam five cells up to
	## (0,1) (lift 0.5 under air, cost 2, budget 10), then splits the (0,7)
	## steam parcel at the pore, q_step = min(0.994048, 0.061905) = 0.061905,
	## of which min(0.061905, 0.05) = 0.05 climbs on, pore by pore, five steps
	## to (0,2) with 0.011905 left in (0,6); every step keeps the pair's Q, so
	## (0,7) stays at 1.988095 (pressure 1.988, below 2 by the link's loss
	## alone). Diffusion then takes 0.2 * 0.05 * 0.1 = 0.001 of (0,2)'s steam
	## down and 0.000881 up: after tick 1 steam at (0,2) is within [0.04,
	## 0.06], no pore holds steam above 0.02 and (0,7) is below pressure 2.
	## Each later tick the parcel at (0,2) climbs into the sky cell (two
	## steps) and the reset counts it as left while a new one arrives, so over
	## 30 ticks at least 0.8 of the steam leaves (the sum of ledger.left[STEAM]
	## per tick), every pore holds under 0.1 steam after every tick (a pore
	## below pressure 2 holds under 0.1 of gas) and (0,7)'s pressure falls
	## every tick (only the link changes its Q). With permeability[SAND] 0 the
	## same 30 ticks move nothing above (0,7): no steam in rows 0 to 6, (0,7)
	## at pressure 2 (within 1e-6), nothing left through the sky. Break: cap
	## the advection step at spare room (a pore at pressure 1 has none, so no
	## steam emerges), or gate advection by perm but not the link (the sealed
	## column's (0,7) still loses pressure).
	var p := H.make_props()
	var sky := PackedInt32Array([0])
	var w := _pile_column()
	var s := H.all_active(w)
	var gp := GasPassF.new()
	gp.run(w, p, sky, s, DT)
	var top := H.gas_of(w, 0, 2, H.STEAM)
	var pores_1 := _pore_steam(w)
	var p7_1 := GasPassF.pressure(w, w.idx(0, 7))
	var left_sum := _left(gp, H.STEAM)
	var pores_most := pores_1
	var p_prev := p7_1
	var falling := true
	for _i in range(29):
		gp.run(w, p, sky, s, DT)
		left_sum += _left(gp, H.STEAM)
		pores_most = maxf(pores_most, _pore_steam(w))
		var p7 := GasPassF.pressure(w, w.idx(0, 7))
		falling = falling and p7 < p_prev
		p_prev = p7
	var open_ok := (top >= 0.04 and top <= 0.06 and pores_1 <= 0.02 and p7_1 < 2.0 and left_sum >= 0.8
		and pores_most < 0.1 and falling)
	var sealed := H.make_props()
	sealed.permeability[H.SAND] = 0.0
	var w2 := _pile_column()
	var s2 := H.all_active(w2)
	var gp2 := GasPassF.new()
	var left_sealed := 0.0
	for _i in range(30):
		gp2.run(w2, sealed, sky, s2, DT)
		left_sealed += _left(gp2, H.STEAM)
	var above := 0.0
	for y in range(7):
		above += H.gas_of(w2, 0, y, H.STEAM)
	var p7_sealed := GasPassF.pressure(w2, w2.idx(0, 7))
	var sealed_ok := above == 0.0 and H.near(p7_sealed, 2.0, 1e-6) and left_sealed == 0.0
	var msg := ("expected after tick 1 steam within [0.04, 0.06] at (0,2), no pore above 0.02 and (0,7) below pressure 2, "
		+ "over 30 ticks at least 0.8 left through the sky, every pore under 0.1 and (0,7) falling every tick; sealed: no "
		+ "steam above (0,7), pressure 2, nothing left; got (0,2) %s, pores %s, (0,7) %s; left %s, pores at most %s, "
		+ "falling %s, (0,7) %s after 30; sealed: steam above %s, (0,7) %s, left %s") % [
			_f(top), _f(pores_1), _f(p7_1), _f(left_sum), _f(pores_most), str(falling), _f(p_prev), _f(above),
			_f(p7_sealed), _f(left_sealed)]
	return H.result("gas_steam_emerges_through_pile", open_ok and sealed_ok, msg)


static func _test_sky_reset_and_ledger() -> Dictionary:
	## The sky reset rewrites a listed cell to air 1.0 at ambient and books the
	## difference. A 1x1 sky cell holding steam 1.0 at 100: the steam's net is
	## its whole 1.0, left with its energy 1 * 0.0006 * 0.5 * 100 = 0.03; the
	## missing air counts 1.0 entered at ambient with 1 * 0.0012 * 0.24 * 20 =
	## 0.00576; the cell ends with air 1.0 alone (count 1) at 20 and its chunk
	## marked. The props store densities as float32 (0.0006 is 6.0000003e-4),
	## which puts the booked steam energy at 0.0300000014, so both energies are
	## asserted within 1e-9 of the fixture's own products, which the pass must
	## reproduce to the bit. A sky cell already at air 1.0 and 20 has a zero
	## net in amount and energy: the ledger stays empty and the chunk
	## unmarked. Break: book the full content as left and the full air as
	## entered on a quiet cell (ledger non-empty), or forget the temperature
	## (the steam cell's energy left is 0.006, booked at 20).
	var p := H.make_props()
	var e_steam := 1.0 * p.density[H.STEAM] * p.heat_capacity[H.STEAM] * 100.0
	var e_air := 1.0 * p.density[H.AIR] * p.heat_capacity[H.AIR] * CellWorldF.T_AMBIENT
	var w := CellWorldF.new(1, 1)
	w.mask[0] = CellWorldF.MASK_SKY
	_gas(w, 0, 0, H.STEAM, 1.0)
	w.temperature[0] = 100.0
	var s := H.awake(w)
	var gp := GasPassF.new()
	gp.run(w, p, PackedInt32Array([0]), s, DT)
	var reset_ok := (H.near(H.gas_of(w, 0, 0, H.AIR), 1.0, 1e-6) and H.gas_of(w, 0, 0, H.STEAM) == 0.0 and w.count[0] == 1
		and H.near(w.temperature[0], 20.0, 1e-4) and H.near(_left(gp, H.STEAM), 1.0, 1e-9)
		and H.near(_entered(gp, H.AIR), 1.0, 1e-9) and H.near(gp.ledger.energy_left, e_steam, 1e-9)
		and H.near(gp.ledger.energy_entered, e_air, 1e-9) and s.changed[0] == 1)
	var reset := "air %s, steam %s, count %d, %s degrees, left[STEAM] %s, entered[AIR] %s, energy left %s entered %s, changed[0] %d" % [
		_f(H.gas_of(w, 0, 0, H.AIR)), _f(H.gas_of(w, 0, 0, H.STEAM)), w.count[0], _f(w.temperature[0]),
		_f(_left(gp, H.STEAM)), _f(_entered(gp, H.AIR)), String.num_scientific(gp.ledger.energy_left),
		String.num_scientific(gp.ledger.energy_entered), s.changed[0]]
	var w2 := CellWorldF.new(1, 1)
	w2.mask[0] = CellWorldF.MASK_SKY
	_gas(w2, 0, 0, H.AIR, 1.0)
	var s2 := H.awake(w2)
	var gp2 := GasPassF.new()
	gp2.run(w2, p, PackedInt32Array([0]), s2, DT)
	var quiet_ok := (gp2.ledger.left.is_empty() and gp2.ledger.entered.is_empty() and gp2.ledger.energy_left == 0.0
		and gp2.ledger.energy_entered == 0.0 and s2.changed[0] == 0 and H.gas_of(w2, 0, 0, H.AIR) == 1.0
		and w2.count[0] == 1 and w2.temperature[0] == 20.0)
	var quiet := "left %s, entered %s, energy left %s entered %s, changed[0] %d, air %s, count %d, %s degrees" % [
		str(gp2.ledger.left), str(gp2.ledger.entered), String.num_scientific(gp2.ledger.energy_left),
		String.num_scientific(gp2.ledger.energy_entered), s2.changed[0], _f(H.gas_of(w2, 0, 0, H.AIR)), w2.count[0],
		_f(w2.temperature[0])]
	var msg := ("expected the steam cell reset to air 1 alone at 20 with left[STEAM] 1, entered[AIR] 1, energy left 0.03 "
		+ "(%s from the float32 props) and entered 0.00576 (%s) within 1e-9 and its chunk marked, and the quiet cell "
		+ "with an empty ledger and no mark; got %s; quiet: %s") % [
			String.num_scientific(e_steam), String.num_scientific(e_air), reset, quiet]
	return H.result("gas_sky_reset_and_ledger", reset_ok and quiet_ok, msg)


static func _test_sky_takes_parcel() -> Dictionary:
	## A parcel may enter a sky cell on the top row and the reset books it
	## (review focus 5). 1x3: (0,0) mask SKY listed as sky, air 1.0; (0,1) air
	## 1.0; (0,2) steam 1.0 + air 1.0 at 20. One tick, in run order: no pile,
	## so no link; advection walks the steam two cells up (lift 0.5, cost 2,
	## budget 10), each step whole (q_step = min(1, Q_u) = 1 and the mix
	## fraction 1): the sky cell holds steam 1.0, (0,1) air 1.0 and (0,2) air
	## 2.0, and entering the sky ends the walk; diffusion between the sky cell
	## and (0,1) then moves 0.2 * 1 * 0.1 * min(1, 1) = 0.02 steam down and
	## 0.02 air up; pooling of the sky body {(0,1), (0,2)} at P 1 takes (0,2)'s
	## surplus air 1.0 into the pool, has no deficit and pushes it into the
	## exit cell (0,1), whose own mix, air 0.98 + steam 0.02, leaves; the reset
	## then returns the sky cell's steam 0.98 and counts its missing air 0.98
	## as entered. After the tick: no steam in the world, left[STEAM] 1.0 (0.02
	## through the exit cell and 0.98 through the reset), left[AIR] 0.98,
	## entered[AIR] 0.98 (each within 1e-6), (0,2) at pressure 1, and no index
	## error on the top row. Break: refuse sky as an advection target (steam
	## stays at (0,1) and leaves only by diffusion), or skip diffusion with a
	## sky cell (left[AIR] 1, entered[AIR] 1).
	var w := CellWorldF.new(1, 3)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorldF.MASK_SKY
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 1, H.AIR, 1.0)
	_gas(w, 0, 2, H.STEAM, 1.0)
	_gas(w, 0, 2, H.AIR, 1.0)
	var gp := GasPassF.new()
	gp.run(w, p, PackedInt32Array([0]), H.all_active(w), DT)
	var steam := H.total_amount(w, H.STEAM)
	var p2 := GasPassF.pressure(w, w.idx(0, 2))
	var ok := (steam == 0.0 and H.near(_left(gp, H.STEAM), 1.0, 1e-6) and H.near(_left(gp, H.AIR), 0.98, 1e-6)
		and H.near(_entered(gp, H.AIR), 0.98, 1e-6) and H.near(p2, 1.0, 1e-6) and not gp.ledger.entered.has(H.STEAM))
	var msg := ("expected no steam left in the world, left[STEAM] 1, left[AIR] 0.98, entered[AIR] 0.98 (within 1e-6), "
		+ "no steam entered and (0,2) at pressure 1; got steam %s, left[STEAM] %s, left[AIR] %s, entered[AIR] %s, "
		+ "entered %s, (0,2) pressure %s") % [
			_f(steam), _f(_left(gp, H.STEAM)), _f(_left(gp, H.AIR)), _f(_entered(gp, H.AIR)), str(gp.ledger.entered),
			_f(p2)]
	return H.result("gas_sky_takes_parcel", ok, msg)


static func _test_bodies_rebuilt_on_kind_change() -> Dictionary:
	## Body labels are rebuilt only after a snapshot changed a kind (design
	## 4.2). 3x1 of air 1.0: the first tick builds one body, labels [0, 0, 0].
	## Then (1,0) loses its air and gains sand 1.0 (a pile) and is marked: the
	## next tick's snapshot raises kinds_changed and rebuilds, two bodies with
	## labels [0, -1, 1], while the pile's links draw air from both sides. A
	## third tick, awake through a mark on (0,0), moves gas only: kinds are
	## unchanged, kinds_changed stays false after the tick and the labels are
	## the previous tick's exactly, still two bodies. Break: rebuild every tick
	## (the arrays stay equal, so the test also pins kinds_changed false after
	## the third tick and the labels differing between ticks 1 and 2).
	var w := CellWorldF.new(3, 1)
	var p := H.make_props()
	for x in range(3):
		_gas(w, x, 0, H.AIR, 1.0)
	var s := H.awake(w)
	var gp := GasPassF.new()
	gp.run(w, p, NO_SKY, s, DT)
	var count_1 := gp.field.body_count
	var labels_1 := gp.field.body_of.duplicate()
	var mid := w.idx(1, 0)
	var slot := w.find_portion(mid, H.AIR, CellWorldF.OWNER_GAS)
	w.amount[mid * CellWorldF.SLOTS + slot] = 0.0
	w.compact(mid)
	w.add_portion(mid, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	s.mark_cell(mid)
	s.begin_tick()
	gp.run(w, p, NO_SKY, s, DT)
	var count_2 := gp.field.body_count
	var labels_2 := gp.field.body_of.duplicate()
	var pile_air_2 := w.gas_quantity(mid)
	s.mark_cell(w.idx(0, 0))
	s.begin_tick()
	gp.run(w, p, NO_SKY, s, DT)
	var moved := w.gas_quantity(mid) > pile_air_2
	var ok := (count_1 == 1 and labels_1 == PackedInt32Array([0, 0, 0]) and count_2 == 2
		and labels_2 == PackedInt32Array([0, -1, 1]) and labels_1 != labels_2 and gp.field.body_of == labels_2
		and gp.field.body_count == 2 and not gp.field.kinds_changed and moved)
	var msg := ("expected 1 body with labels [0, 0, 0], then 2 bodies with labels [0, -1, 1] after the sand, then the "
		+ "same labels, 2 bodies and kinds_changed false after a gas-only tick that moved gas; got %d body(ies) %s, "
		+ "then %d %s, then %s with %d body(ies), kinds_changed %s, moved %s") % [
			count_1, str(labels_1), count_2, str(labels_2), str(gp.field.body_of), gp.field.body_count,
			str(gp.field.kinds_changed), str(moved)]
	return H.result("gas_bodies_rebuilt_on_kind_change", ok, msg)


static func _test_diffusion_min_q() -> Dictionary:
	## Diffusion scales with min(Q_a, Q_b) and crosses a pile face at its
	## permeability. 2x1: (0,0) air 1.0; (1,0) sand 0.5 + steam 0.5, a pile
	## (powder at POWDER_SOLID) with room 0.5, so pressure 1 like its
	## neighbour, perm 1, both at ambient: no link moves and pooling leaves
	## the free body of one. D_air = 0.2 * (1 - 0) * 0.1 * min(1, 0.5) * 1 =
	## 0.01 (0.02 with max(Q)): air 0.99 + steam 0.01 left, steam 0.49 + air
	## 0.01 right (within 1e-5), quantities 1.0 and 0.5 unchanged. Break: use
	## max(Q).
	var w := CellWorldF.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	w.add_portion(w.idx(1, 0), H.SAND, 0.5, CellWorldF.OWNER_POWDER)
	_gas(w, 1, 0, H.STEAM, 0.5)
	GasPassF.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var ok := (H.near(H.gas_of(w, 0, 0, H.AIR), 0.99, 1e-5) and H.near(H.gas_of(w, 0, 0, H.STEAM), 0.01, 1e-5)
		and H.near(H.gas_of(w, 1, 0, H.STEAM), 0.49, 1e-5) and H.near(H.gas_of(w, 1, 0, H.AIR), 0.01, 1e-5)
		and H.near(w.gas_quantity(w.idx(0, 0)), 1.0, 1e-5) and H.near(w.gas_quantity(w.idx(1, 0)), 0.5, 1e-5))
	var msg := ("expected air 0.99 + steam 0.01 left and steam 0.49 + air 0.01 right (within 1e-5), quantities 1 and "
		+ "0.5; got air %s steam %s (Q %s), steam %s air %s (Q %s)") % [
			_f(H.gas_of(w, 0, 0, H.AIR)), _f(H.gas_of(w, 0, 0, H.STEAM)), _f(w.gas_quantity(w.idx(0, 0))),
			_f(H.gas_of(w, 1, 0, H.STEAM)), _f(H.gas_of(w, 1, 0, H.AIR)), _f(w.gas_quantity(w.idx(1, 0)))]
	return H.result("gas_diffusion_min_q", ok, msg)


static func _test_no_cap_at_tick_dt() -> Dictionary:
	## The per-move CAP is gone with the other plan-1 rate constants: at
	## TICK_DT pure air beside pure steam still exchanges 0.02 each way (as in
	## gas_diffusion_rate), and the script's constant map holds no CAP,
	## PRESSURE_RATE, BUOY_RATE or SKY_RATE while keeping DIFF_RATE, PORE_RATE,
	## RISE_SPEED and EQUALISE_FRACTION. Break: leave a removed constant in
	## place.
	var w := CellWorldF.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.STEAM, 1.0)
	GasPassF.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var script: GDScript = GasPassF.new().get_script()
	var constants := script.get_script_constant_map()
	var removed := PackedStringArray(["CAP", "PRESSURE_RATE", "BUOY_RATE", "SKY_RATE"])
	var kept := PackedStringArray(["DIFF_RATE", "PORE_RATE", "RISE_SPEED", "EQUALISE_FRACTION"])
	var leftover := PackedStringArray()
	for name in removed:
		if constants.has(name):
			leftover.append(name)
	var missing := PackedStringArray()
	for name in kept:
		if not constants.has(name):
			missing.append(name)
	var ok := (H.near(H.gas_of(w, 0, 0, H.STEAM), 0.02, 1e-5) and H.near(H.gas_of(w, 1, 0, H.AIR), 0.02, 1e-5)
		and leftover.is_empty() and missing.is_empty())
	var msg := ("expected steam 0.02 left and air 0.02 right after one tick, none of %s in the constant map and all "
		+ "of %s; got steam %s, air %s, leftover %s, missing %s") % [
			str(removed), str(kept), _f(H.gas_of(w, 0, 0, H.STEAM)), _f(H.gas_of(w, 1, 0, H.AIR)), str(leftover),
			str(missing)]
	return H.result("gas_no_cap_at_tick_dt", ok, msg)


static func _test_snapshot_refreshes_changed_chunk() -> Dictionary:
	## The snapshot refreshes the cells of every chunk that is active or that
	## an earlier pass of the tick changed, so a temperature the heat pass set
	## in a sleeping chunk reaches pooling the same tick (design 4.1). 24x1
	## sealed air 1.0 (three chunks), one body; a first tick with every chunk
	## active builds the field and moves nothing. Then (0,0) is marked and the
	## tick begun: chunks 0 and 1 active, chunk 2 asleep; as the heat pass
	## would, (23,0) is set to 313 degrees (tau 0.5, capacity 0.5) and marked
	## changed without being active. The second tick's pooling reads the
	## refreshed capacity: P = 24 / 23.5 = 1.021277, the hot cell's target is
	## 0.510638, so it gives 0.489362 and each of the other 23 cells takes
	## 0.021277 (within 1e-5), the air total staying 24. Break: refresh only
	## the active chunks' cells in the snapshot (the hot cell's cached
	## capacity stays 1, nothing is out of band and every cell keeps 1.0).
	var w := CellWorldF.new(24, 1)
	var p := H.make_props()
	for x in range(24):
		_gas(w, x, 0, H.AIR, 1.0)
	var s := H.awake(w)
	var gp := GasPassF.new()
	gp.run(w, p, NO_SKY, s, DT)
	s.mark_cell(w.idx(0, 0))
	s.begin_tick()
	var hot := w.idx(23, 0)
	w.temperature[hot] = 313.0
	s.mark_cell(hot)
	var staged := s.active[0] == 1 and s.active[1] == 1 and s.active[2] == 0 and s.changed[2] == 1
	gp.run(w, p, NO_SKY, s, DT)
	var hot_q := w.gas_quantity(hot)
	var level := true
	for x in range(23):
		level = level and H.near(w.gas_quantity(w.idx(x, 0)), 1.021277, 1e-5)
	var total := H.total_amount(w, H.AIR)
	var ok := staged and H.near(hot_q, 0.510638, 1e-5) and level and H.near(total, 24.0, 1e-5)
	var msg := ("expected chunks [1, 1, 0] active with chunk 2 changed, then the hot cell at 0.510638 and the other "
		+ "23 cells at 1.021277 (within 1e-5), air total 24; got staged %s, hot cell %s, (0,0) %s, (22,0) %s, level "
		+ "%s, total %s") % [
			str(staged), _f(hot_q), _f(w.gas_quantity(0)), _f(w.gas_quantity(w.idx(22, 0))), str(level), _f(total)]
	return H.result("gas_snapshot_refreshes_changed_chunk", ok, msg)


static func _test_field_exact_at_tick_end() -> Dictionary:
	## Every cell a step changes is touched and the run ends with the touched
	## cells refreshed, so the field is exact when the tick ends, in sleeping
	## chunks too (design 4.1). 24x1 sealed air 1.0 (three chunks), one body,
	## built by a first tick with every chunk active. Then (0,0) is marked, the
	## tick begun (chunks 0 and 1 active, chunk 2 asleep) and air 0.1 added at
	## (0,0): pooling levels the body to P = 24.1 / 24 = 1.004167, the puff
	## cell giving 0.095833 (marked) and each other cell taking 0.004167,
	## under the mark threshold PRESSURE_EPS * C = 0.005, so chunk 2 is not
	## marked. After the tick the touched list is empty and every cell's cached
	## quantity and capacity equal the world's (within 1e-6): (23,0), asleep
	## and unmarked, is cached at 1.004167. Break: drop the run's final
	## refresh_touched ((23,0) stays cached at 1.0 and 23 cells stay listed).
	var w := CellWorldF.new(24, 1)
	var p := H.make_props()
	for x in range(24):
		_gas(w, x, 0, H.AIR, 1.0)
	var s := H.awake(w)
	var gp := GasPassF.new()
	gp.run(w, p, NO_SKY, s, DT)
	s.mark_cell(w.idx(0, 0))
	s.begin_tick()
	_gas(w, 0, 0, H.AIR, 0.1)
	gp.run(w, p, NO_SKY, s, DT)
	var last := w.idx(23, 0)
	var exact := true
	for cell in range(w.cell_count):
		exact = (exact and H.near(gp.field.quantity[cell], w.gas_quantity(cell), 1e-6)
			and H.near(gp.field.capacity[cell], GasPassF.capacity(w, cell), 1e-6))
	var ok := (gp.field.touched.is_empty() and exact and H.near(gp.field.quantity[last], 1.004167, 1e-6)
		and H.near(w.gas_quantity(last), 1.004167, 1e-6) and s.changed[0] == 1 and s.changed[2] == 0)
	var msg := ("expected an empty touched list, every cached quantity and capacity equal to the world's, (23,0) at "
		+ "1.004167 in the cache and the world, changed[0] 1 and changed[2] 0; got %d touched, exact %s, (23,0) "
		+ "cached %s / world %s, changed [%d, %d, %d]") % [
			gp.field.touched.size(), str(exact), _f(gp.field.quantity[last]), _f(w.gas_quantity(last)), s.changed[0],
			s.changed[1], s.changed[2]]
	return H.result("gas_field_exact_at_tick_end", ok, msg)


static func _test_diffusion_scales_with_permeability() -> Dictionary:
	## The pair permeability scales the diffusion flux (design 4.1, 4.4). 2x1:
	## (0,0) air 1.0; (1,0) sand 0.5 + steam 0.5 with permeability[SAND] 0.5,
	## a pile with room 0.5 at pressure 1 like its neighbour, so no link moves
	## and pooling leaves the free body of one. D_air = 0.2 * (1 - 0) * 0.1 *
	## min(1, 0.5) * 0.5 = 0.005 (0.01 at permeability 1, as
	## gas_diffusion_min_q has it): air 0.995 + steam 0.005 left, steam 0.495 +
	## air 0.005 right (within 1e-6), quantities 1.0 and 0.5 unchanged. Break:
	## drop perm_pair from the diffusion scale (0.01 each way).
	var w := CellWorldF.new(2, 1)
	var p := H.make_props()
	p.permeability[H.SAND] = 0.5
	_gas(w, 0, 0, H.AIR, 1.0)
	w.add_portion(w.idx(1, 0), H.SAND, 0.5, CellWorldF.OWNER_POWDER)
	_gas(w, 1, 0, H.STEAM, 0.5)
	GasPassF.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var ok := (H.near(H.gas_of(w, 0, 0, H.AIR), 0.995, 1e-6) and H.near(H.gas_of(w, 0, 0, H.STEAM), 0.005, 1e-6)
		and H.near(H.gas_of(w, 1, 0, H.STEAM), 0.495, 1e-6) and H.near(H.gas_of(w, 1, 0, H.AIR), 0.005, 1e-6)
		and H.near(w.gas_quantity(w.idx(0, 0)), 1.0, 1e-6) and H.near(w.gas_quantity(w.idx(1, 0)), 0.5, 1e-6))
	var msg := ("expected air 0.995 + steam 0.005 left and steam 0.495 + air 0.005 right (within 1e-6), quantities 1 "
		+ "and 0.5; got air %s steam %s (Q %s), steam %s air %s (Q %s)") % [
			_f(H.gas_of(w, 0, 0, H.AIR)), _f(H.gas_of(w, 0, 0, H.STEAM)), _f(w.gas_quantity(w.idx(0, 0))),
			_f(H.gas_of(w, 1, 0, H.STEAM)), _f(H.gas_of(w, 1, 0, H.AIR)), _f(w.gas_quantity(w.idx(1, 0)))]
	return H.result("gas_diffusion_scales_with_permeability", ok, msg)


static func _diffusion_cross_case(active_left: int, active_right: int) -> PackedFloat32Array:
	## 16x1 world (two chunks); (7,0) air 1.0 beside (8,0) steam 1.0 across the
	## chunk border, walls at (6,0) and (9,0), so the pair is a sealed body of
	## two at pressure 1 that pooling leaves alone; active set per chunk; one
	## tick. Returns the air and steam at (7,0), then at (8,0).
	var p := H.make_props()
	var w := CellWorldF.new(16, 1)
	w.mask[w.idx(6, 0)] = CellWorldF.MASK_WALL
	w.mask[w.idx(9, 0)] = CellWorldF.MASK_WALL
	_gas(w, 7, 0, H.AIR, 1.0)
	_gas(w, 8, 0, H.STEAM, 1.0)
	GasPassF.new().run(w, p, NO_SKY, H.half_awake(w, active_left, active_right), DT)
	return PackedFloat32Array([H.gas_of(w, 7, 0, H.AIR), H.gas_of(w, 7, 0, H.STEAM),
		H.gas_of(w, 8, 0, H.AIR), H.gas_of(w, 8, 0, H.STEAM)])


static func _test_diffusion_cross_sleeping_pair() -> Dictionary:
	## A diffusion pair across a chunk border is listed once: right and down
	## from an active cell, left and up only when that neighbour's chunk
	## sleeps (design 4.4, as plan 1 listed it). Pure air beside pure steam
	## exchanges 0.2 * 1 * 0.1 * min(1, 1) = 0.02 each way when the left chunk
	## is active, the right one, or both: air 0.98 + steam 0.02 / steam 0.98 +
	## air 0.02 (within 1e-6), never twice; with neither active the pass
	## returns at once: 1 / 1. Break: list the pair from both sides when both
	## chunks are active (0.04 each way), or never from the side whose
	## neighbour sleeps (the right-only case moves nothing).
	var left := _diffusion_cross_case(1, 0)
	var right := _diffusion_cross_case(0, 1)
	var both := _diffusion_cross_case(1, 1)
	var neither := _diffusion_cross_case(0, 0)
	var ok := true
	for r: PackedFloat32Array in [left, right, both]:
		ok = (ok and H.near(r[0], 0.98, 1e-6) and H.near(r[1], 0.02, 1e-6) and H.near(r[2], 0.02, 1e-6)
			and H.near(r[3], 0.98, 1e-6))
	ok = ok and neither[0] == 1.0 and neither[1] == 0.0 and neither[2] == 0.0 and neither[3] == 1.0
	var msg := ("expected air 0.98 + steam 0.02 at (7,0) and air 0.02 + steam 0.98 at (8,0) with the left chunk "
		+ "active, the right, and both, and air 1 + steam 0 / air 0 + steam 1 with neither; got %s + %s / %s + %s, "
		+ "%s + %s / %s + %s, %s + %s / %s + %s, %s + %s / %s + %s") % [
			_f(left[0]), _f(left[1]), _f(left[2]), _f(left[3]), _f(right[0]), _f(right[1]), _f(right[2]), _f(right[3]),
			_f(both[0]), _f(both[1]), _f(both[2]), _f(both[3]), _f(neither[0]), _f(neither[1]), _f(neither[2]),
			_f(neither[3])]
	return H.result("gas_diffusion_cross_sleeping_pair", ok, msg)


static func _pile_cross_case(active_left: int, active_right: int) -> PackedFloat32Array:
	## 16x1 world (two chunks); (7,0) sand 1.0 + air 0.2 (a pile at pressure 4)
	## beside (8,0) sand 1.0 + air 0.05 (a pile at pressure 1) across the chunk
	## border, walls at (6,0) and (9,0); active set per chunk; one tick.
	## Returns the two gas quantities.
	var p := H.make_props()
	var w := CellWorldF.new(16, 1)
	w.mask[w.idx(6, 0)] = CellWorldF.MASK_WALL
	w.mask[w.idx(9, 0)] = CellWorldF.MASK_WALL
	w.add_portion(w.idx(7, 0), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	_gas(w, 7, 0, H.AIR, 0.2)
	w.add_portion(w.idx(8, 0), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	_gas(w, 8, 0, H.AIR, 0.05)
	GasPassF.new().run(w, p, NO_SKY, H.half_awake(w, active_left, active_right), DT)
	return PackedFloat32Array([w.gas_quantity(w.idx(7, 0)), w.gas_quantity(w.idx(8, 0))])


static func _test_link_pile_pair_cross_sleeping() -> Dictionary:
	## A pile-pile pair is listed from the left or upper pile when both chunks
	## are active, and from the pile whose neighbour's chunk sleeps otherwise,
	## so a pair across a chunk border moves once whichever side sleeps
	## (design 4.3, the heat pass's cross-sleep rule). Pressures 4 and 1 at
	## capacity R_MIN each: q_eq = 3 / (20 + 20) = 0.075 and its quarter,
	## 0.01875, moves once: 0.18125 / 0.06875 (within 1e-6) with the left
	## chunk active, the right, or both; with neither the pass returns at
	## once: 0.2 / 0.05. Break: list a pile-pile pair from both sides when
	## both chunks are active (two moves: 0.1625 / 0.0875), or right and down
	## only (the right-only case moves nothing).
	var left := _pile_cross_case(1, 0)
	var right := _pile_cross_case(0, 1)
	var both := _pile_cross_case(1, 1)
	var neither := _pile_cross_case(0, 0)
	var ok := true
	for r: PackedFloat32Array in [left, right, both]:
		ok = ok and H.near(r[0], 0.18125, 1e-6) and H.near(r[1], 0.06875, 1e-6)
	ok = ok and H.near(neither[0], 0.2, 1e-6) and H.near(neither[1], 0.05, 1e-6)
	var msg := ("expected 0.18125 / 0.06875 with the left chunk active, the right, and both, 0.2 / 0.05 with neither; "
		+ "got %s / %s, %s / %s, %s / %s, %s / %s") % [
			_f(left[0]), _f(left[1]), _f(right[0]), _f(right[1]), _f(both[0]), _f(both[1]), _f(neither[0]),
			_f(neither[1])]
	return H.result("gas_link_pile_pair_cross_sleeping", ok, msg)


static func _sky_cell_case(air: float, t: float) -> Dictionary:
	## A 1x1 sky cell holding the given air at temperature t, reset by one
	## tick: the energy before and after, the ledger, the mark, and the air and
	## temperature left in the cell.
	var p := H.make_props()
	var w := CellWorldF.new(1, 1)
	w.mask[0] = CellWorldF.MASK_SKY
	_gas(w, 0, 0, H.AIR, air)
	w.temperature[0] = t
	var e_before := H.total_energy(w, p)
	var s := H.awake(w)
	var gp := GasPassF.new()
	gp.run(w, p, PackedInt32Array([0]), s, DT)
	return {"e_before": e_before, "e_after": H.total_energy(w, p), "ledger": gp.ledger, "marked": s.changed[0],
		"air": H.gas_of(w, 0, 0, H.AIR), "t": w.temperature[0]}


static func _test_sky_reset_books_cooling() -> Dictionary:
	## The sky reset books the retained matter's change to ambient as energy
	## alone, so energy_net() is the cell's energy before minus after (design
	## 4.2). Air 1.0 at 50 degrees: no amount net, so nothing is listed as
	## left or entered, while the air's cooling, 1 * 0.0012 * 0.24 * 30 =
	## 0.00864, is energy left; the cell is marked for its temperature change
	## alone. Air 1.0 at 10 degrees warms to ambient: 0.00288 is energy
	## entered. Air 1.2 at 50 degrees: 0.2 is left with its energy at 50 and
	## the retained unit's cooling joins it as energy, so left[AIR] is 0.2
	## (within 1e-6) and the energy left is again the energy before minus
	## after. The products are taken from the fixture's float32 props and
	## every energy is asserted within 1e-12; the cell ends with air 1.0 at
	## 20 in each case. Break: book only the amount nets (energy_net 0 at 50
	## degrees), or forget the mark on a temperature-only change (changed[0]
	## 0 at 50 degrees).
	var p := H.make_props()
	var cp := p.density[H.AIR] * p.heat_capacity[H.AIR]
	var cool := _sky_cell_case(1.0, 50.0)
	var warm := _sky_cell_case(1.0, 10.0)
	var mixed := _sky_cell_case(1.2, 50.0)
	var cool_ledger: GasLedgerF = cool["ledger"]
	var warm_ledger: GasLedgerF = warm["ledger"]
	var mixed_ledger: GasLedgerF = mixed["ledger"]
	var cool_net := float(cool["e_before"]) - float(cool["e_after"])
	var warm_net := float(warm["e_before"]) - float(warm["e_after"])
	var mixed_net := float(mixed["e_before"]) - float(mixed["e_after"])
	var cool_ok := (cool_ledger.left.is_empty() and cool_ledger.entered.is_empty()
		and H.near(cool_ledger.energy_left, cp * 30.0, 1e-12) and cool_ledger.energy_entered == 0.0
		and H.near(cool_ledger.energy_net(), cool_net, 1e-12) and int(cool["marked"]) == 1
		and float(cool["air"]) == 1.0 and float(cool["t"]) == 20.0)
	var warm_ok := (warm_ledger.left.is_empty() and warm_ledger.entered.is_empty() and warm_ledger.energy_left == 0.0
		and H.near(warm_ledger.energy_entered, cp * 10.0, 1e-12) and H.near(warm_ledger.energy_net(), warm_net, 1e-12)
		and int(warm["marked"]) == 1 and float(warm["air"]) == 1.0 and float(warm["t"]) == 20.0)
	var mixed_left: float = mixed_ledger.left.get(H.AIR, 0.0)
	var mixed_ok := (H.near(mixed_left, 0.2, 1e-6) and mixed_ledger.entered.is_empty()
		and mixed_ledger.energy_entered == 0.0 and H.near(mixed_ledger.energy_left, mixed_net, 1e-12)
		and int(mixed["marked"]) == 1 and float(mixed["air"]) == 1.0 and float(mixed["t"]) == 20.0)
	var msg := ("expected at 50 degrees nothing listed, energy left %s (cp * 30) equal to the net %s, marked; at 10 "
		+ "degrees nothing listed, energy entered %s (cp * 10) equal to minus the net %s, marked; at air 1.2 and 50 "
		+ "degrees left[AIR] 0.2 and energy left equal to the net %s, marked; air 1 at 20 in each; got 50: left %s "
		+ "entered %s, energy left %s entered %s, marked %d, air %s at %s; 10: left %s entered %s, energy left %s "
		+ "entered %s, marked %d, air %s at %s; 1.2: left[AIR] %s, entered %s, energy left %s entered %s, marked %d, "
		+ "air %s at %s") % [
			String.num_scientific(cp * 30.0), String.num_scientific(cool_net), String.num_scientific(cp * 10.0),
			String.num_scientific(warm_net), String.num_scientific(mixed_net), str(cool_ledger.left),
			str(cool_ledger.entered), String.num_scientific(cool_ledger.energy_left),
			String.num_scientific(cool_ledger.energy_entered), int(cool["marked"]), _f(float(cool["air"])),
			_f(float(cool["t"])), str(warm_ledger.left), str(warm_ledger.entered),
			String.num_scientific(warm_ledger.energy_left), String.num_scientific(warm_ledger.energy_entered),
			int(warm["marked"]), _f(float(warm["air"])), _f(float(warm["t"])), _f(mixed_left), str(mixed_ledger.entered),
			String.num_scientific(mixed_ledger.energy_left), String.num_scientific(mixed_ledger.energy_entered),
			int(mixed["marked"]), _f(float(mixed["air"])), _f(float(mixed["t"]))]
	return H.result("gas_sky_reset_books_cooling", cool_ok and warm_ok and mixed_ok, msg)


static func _test_new_world_rebuilds_state() -> Dictionary:
	## A run on another world, told apart by identity and not by size, builds
	## the field, the advection and the pooling afresh (main spec 6.5.1: the
	## whole grid is refreshed once, at the first tick on a world). 2x1 of air
	## 1.0 | 1.0, every chunk active: one body of two cells. Then a second 2x1
	## world with a wall at (1,0) and air 1.0 at (0,0): after its run the field
	## is the new world's, one body of one cell with kind[1] wall (3), the
	## advection's carries are sized to it (carry_sub 2 entries) and all three
	## objects differ from the first run's. Running the first world again
	## builds back: body_size[0] 2 and a fresh field once more. Break: compare
	## cell_count instead of identity: the second run keeps the first world's
	## field, advection and pooling (the snapshot then refreshes the kept
	## field's kinds in place, so the fresh-object checks are what catch it).
	var p := H.make_props()
	var w1 := CellWorldF.new(2, 1)
	_gas(w1, 0, 0, H.AIR, 1.0)
	_gas(w1, 1, 0, H.AIR, 1.0)
	var gp := GasPassF.new()
	gp.run(w1, p, NO_SKY, H.all_active(w1), DT)
	var field_1 := gp.field
	var advection_1 := gp.advection
	var pooling_1 := gp.pooling
	var size_1 := gp.field.body_size[0]
	var w2 := CellWorldF.new(2, 1)
	w2.mask[w2.idx(1, 0)] = CellWorldF.MASK_WALL
	_gas(w2, 0, 0, H.AIR, 1.0)
	gp.run(w2, p, NO_SKY, H.all_active(w2), DT)
	var count_2 := gp.field.body_count
	var size_2 := gp.field.body_size[0]
	var kind_2 := gp.field.kind[1]
	var carries_2 := gp.advection.carry_sub.size()
	var fresh_2 := gp.field != field_1 and gp.advection != advection_1 and gp.pooling != pooling_1
	var field_2 := gp.field
	gp.run(w1, p, NO_SKY, H.all_active(w1), DT)
	var size_3 := gp.field.body_size[0]
	var fresh_3 := gp.field != field_2
	var ok := (size_1 == 2 and count_2 == 1 and size_2 == 1 and kind_2 == GasFieldF.KIND_WALL and carries_2 == 2
		and fresh_2 and size_3 == 2 and fresh_3)
	var msg := ("expected a body of 2 on the first world; then on the walled world 1 body of 1, kind[1] %d, 2 "
		+ "carries and a fresh field, advection and pooling; then a body of 2 and a fresh field on the first world "
		+ "again; got a body of %d; then %d body(ies) of %d, kind[1] %d, %d carries, fresh %s; then a body of %d, "
		+ "fresh %s") % [
			GasFieldF.KIND_WALL, size_1, count_2, size_2, kind_2, carries_2, str(fresh_2), size_3, str(fresh_3)]
	return H.result("gas_new_world_rebuilds_state", ok, msg)
