class_name TestGasAdvectionF
extends RefCounted
## Unit tests for GasAdvectionF: whole-cell buoyant steps with a per-parcel
## carry, the pressure-keeping exchange, the split at a cell with less gas,
## pile pores, the stops (wall, closed, sealed pile, sky, no target, a full
## cell), the one top-down sweep, the parcel rule (a parcel moves its own
## amount), the per-cell carry and the marks (gas design 4.4, plan decision
## 1, rulings R13 and R14).

const H := preload("res://tests/unit/cell_test_helpers_f.gd")
const DT := CellWorldF.TICK_DT


static func run_tests() -> Array:
	return [
		_test_steam_crosses_fifty_cells(),
		_test_sweeps_top_down(),
		_test_exchange_keeps_pressure_and_energy(),
		_test_hot_air_convects(),
		_test_stops_at_wall_closed_and_sealed_pile(),
		_test_splits_at_a_cell_with_less_gas(),
		_test_pile_pore_per_step(),
		_test_carry_accumulates(),
		_test_heavy_gas_sinks(),
		_test_enters_sky_and_stops(),
		_test_crosses_into_sleeping_chunk(),
		_test_refused_by_full_cell(),
		_test_parcel_keeps_its_own_amount(),
		_test_carry_erased_when_substance_gone(),
		_test_whole_mix_leaves_no_residue(),
		_test_split_leaves_no_dust_remainder(),
		_test_trace_in_mix_is_not_smeared(),
	]


static func _f(v: float) -> String:
	## Float for a result message: six decimals, trailing zeros trimmed
	## (GDScript's % operator has no %g).
	return String.num(v, 6)


static func _gas(world: CellWorldF, x: int, y: int, sub: int, amt: float) -> void:
	## Adds amt of sub as gas at (x, y).
	world.add_portion(world.idx(x, y), sub, amt, CellWorldF.OWNER_GAS)


static func _air_column(world: CellWorldF, rows: int) -> void:
	## Air 1.0 in rows 0 to rows - 1 of a one-cell-wide world.
	for y in range(rows):
		_gas(world, 0, y, H.AIR, 1.0)


static func _rows_with(world: CellWorldF, sub: int) -> PackedInt32Array:
	## Rows of a one-cell-wide world holding sub as gas, ascending.
	var rows := PackedInt32Array()
	for y in range(world.height):
		if H.gas_of(world, 0, y, sub) > 0.0:
			rows.append(y)
	return rows


static func _field(world: CellWorldF, props: CellProps) -> GasFieldF:
	## A field refreshed for the whole world.
	var field := GasFieldF.new(world)
	field.refresh_all(world, props)
	return field


static func _test_steam_crosses_fifty_cells() -> Dictionary:
	## 1x72 column of air 1.0 with steam 1.0 alone at (0,71). The lift is f =
	## (0.0012 - 0.0006) / 0.0012 = 0.5, exactly in float32 too (0.0006 is half
	## of 0.0012 bit for bit), so a step costs 2 of the budget RISE_SPEED * DT
	## = 10: five whole cells a tick, 50 cells/s. Every step swaps the parcel
	## with the air above it whole (q_step = min(1, 1) * 1 and the mix
	## fraction 1), so every cell keeps quantity 1.0. After 10 runs the steam
	## is at (0,21) and nowhere else, the five steps spent the budget exactly
	## (0 left, no carry entry); after 15 runs it is at (0,0), stopped for
	## want of a target with no carry. Break: a second (mirror) sweep, or a
	## revisit of a risen parcel (the steam lands higher than row 21 after 10
	## runs).
	var w := CellWorldF.new(1, 72)
	var p := H.make_props()
	_air_column(w, 71)
	_gas(w, 0, 71, H.STEAM, 1.0)
	var field := _field(w, p)
	var sleep := H.all_active(w)
	var adv := GasAdvectionF.new()
	for _i in range(10):
		adv.run(w, p, field, sleep, DT)
	var rows_10 := _rows_with(w, H.STEAM)
	var steam_10 := H.gas_of(w, 0, 21, H.STEAM)
	var level := true
	for cell in range(w.cell_count):
		level = level and H.near(w.gas_quantity(cell), 1.0, 1e-6)
	var carry_10 := adv.carry_count()
	for _i in range(5):
		adv.run(w, p, field, sleep, DT)
	var rows_15 := _rows_with(w, H.STEAM)
	var steam_15 := H.gas_of(w, 0, 0, H.STEAM)
	var ok := (rows_10 == PackedInt32Array([21]) and H.near(steam_10, 1.0, 1e-6) and level and carry_10 == 0
		and rows_15 == PackedInt32Array([0]) and H.near(steam_15, 1.0, 1e-6) and adv.carry_count() == 0)
	var msg := ("expected steam 1 at row 21 only, every cell at quantity 1 and no carry after 10 runs, then steam 1 "
		+ "at row 0 and no carry after 15; got rows %s with steam %s, level %s, carry count %d, then rows %s with "
		+ "steam %s, carry count %d") % [
			str(rows_10), _f(steam_10), str(level), carry_10, str(rows_15), _f(steam_15), adv.carry_count()]
	return H.result("advection_steam_crosses_fifty_cells", ok, msg)


static func _test_sweeps_top_down() -> Dictionary:
	## 1x12, air 1.0 in rows 0 to 9, steam 1.0 alone at (0,10) and (0,11). The
	## sweep reaches row 10 first: its steam climbs five cells of air (lift
	## 0.5, cost 2, budget 10) to row 5 and the air comes down each step, so
	## row 10 holds air when row 11 is visited and its steam climbs five cells
	## to row 6. One run: steam 1.0 at (0,5) and (0,6), none at 10 or 11.
	## Break: sweep bottom-up (the lower parcel sees steam above it, lift 0,
	## and stays at row 11).
	var w := CellWorldF.new(1, 12)
	var p := H.make_props()
	_air_column(w, 10)
	_gas(w, 0, 10, H.STEAM, 1.0)
	_gas(w, 0, 11, H.STEAM, 1.0)
	GasAdvectionF.new().run(w, p, _field(w, p), H.all_active(w), DT)
	var rows := _rows_with(w, H.STEAM)
	var upper := H.gas_of(w, 0, 5, H.STEAM)
	var lower := H.gas_of(w, 0, 6, H.STEAM)
	var ok := rows == PackedInt32Array([5, 6]) and H.near(upper, 1.0, 1e-6) and H.near(lower, 1.0, 1e-6)
	var msg := "expected steam 1 at rows 5 and 6 only; got rows %s, (0,5) %s, (0,6) %s" % [
		str(rows), _f(upper), _f(lower)]
	return H.result("advection_sweeps_top_down", ok, msg)


static func _test_exchange_keeps_pressure_and_energy() -> Dictionary:
	## 1x3: air 1.0 at 20 in rows 0 and 1, steam 1.0 at 80 degrees at (0,2).
	## The steam's tau is 293 / 353 = 0.830028 and the air above has density
	## index 0.0012: f = (0.0012 - 0.0006 * 0.830028) / 0.0012 = 0.584986, a
	## step costs 1.709443, two steps fit the budget and two targets exist.
	## Each step swaps the parcel with the air whole; the parcel arrives at
	## 80 and the air at 20, each into a cell just emptied of thermal mass,
	## so steam 1.0 at 80 ends at (0,0) and air 1.0 at 20 in rows 1 and 2.
	## Refreshed by the walk, the field reads (0,0) at capacity 0.830028 and
	## pressure 1.204778, rows 1 and 2 at 1.0: the parcel carries its
	## pressure, no imbalance is created. Energy e0 = 2 * 0.00576 + 0.0003 *
	## 80 = 0.03552 is conserved within 1e-9 (every amount and temperature
	## stays exact). Break: move the parcel without the mix (row 2 ends empty,
	## row 0 at quantity 2).
	var w := CellWorldF.new(1, 3)
	var p := H.make_props()
	_air_column(w, 2)
	_gas(w, 0, 2, H.STEAM, 1.0)
	w.temperature[w.idx(0, 2)] = 80.0
	var e0 := H.total_energy(w, p)
	var field := _field(w, p)
	GasAdvectionF.new().run(w, p, field, H.all_active(w), DT)
	var top_steam := H.gas_of(w, 0, 0, H.STEAM)
	var mid_air := H.gas_of(w, 0, 1, H.AIR)
	var low_air := H.gas_of(w, 0, 2, H.AIR)
	var p0 := field.pressure(0)
	var p1 := field.pressure(1)
	var p2 := field.pressure(2)
	var e1 := H.total_energy(w, p)
	var ok := (H.near(top_steam, 1.0, 1e-6) and H.near(w.temperature[0], 80.0, 1e-4) and w.count[0] == 1
		and H.near(mid_air, 1.0, 1e-6) and H.near(w.temperature[1], 20.0, 1e-4) and w.count[1] == 1
		and H.near(low_air, 1.0, 1e-6) and H.near(w.temperature[2], 20.0, 1e-4) and w.count[2] == 1
		and H.near(p0, 1.204778, 1e-5) and H.near(p1, 1.0, 1e-5) and H.near(p2, 1.0, 1e-5)
		and H.near(e1, e0, 1e-9))
	var msg := ("expected (0,0) steam 1 at 80 alone, air 1 at 20 alone in rows 1 and 2, field pressures 1.204778 / "
		+ "1 / 1, energy %s conserved; got (0,0) steam %s at %s count %d, (0,1) air %s at %s count %d, (0,2) air %s "
		+ "at %s count %d, pressures %s / %s / %s, energy %s") % [
			_f(e0), _f(top_steam), _f(w.temperature[0]), w.count[0], _f(mid_air), _f(w.temperature[1]), w.count[1],
			_f(low_air), _f(w.temperature[2]), w.count[2], _f(p0), _f(p1), _f(p2), _f(e1)]
	return H.result("advection_exchange_keeps_pressure_and_energy", ok, msg)


static func _test_hot_air_convects() -> Dictionary:
	## 1x2 of air 1.0, the lower cell at 100 degrees: its tau 293 / 373 =
	## 0.785523 against the upper density index 0.0012 gives f = (0.0012 -
	## 0.0012 * 0.785523) / 0.0012 = 0.214477, a step costs 4.6625, two steps
	## fit the budget 10 and one target exists. The exchange swaps the two
	## units whole: upper 100 degrees, lower 20, quantities 1.0, carry empty,
	## the chunk marked. A 1x2 of air at equal temperature has f = 0: it marks
	## nothing and moves nothing. Break: compare rho against d_u without tau
	## (f = 0, no convection).
	var w := CellWorldF.new(1, 2)
	var p := H.make_props()
	_air_column(w, 2)
	w.temperature[w.idx(0, 1)] = 100.0
	var sleep := H.awake(w)
	var adv := GasAdvectionF.new()
	adv.run(w, p, _field(w, p), sleep, DT)
	var t_upper := w.temperature[0]
	var t_lower := w.temperature[1]
	var q_upper := w.gas_quantity(0)
	var q_lower := w.gas_quantity(1)
	var w2 := CellWorldF.new(1, 2)
	_air_column(w2, 2)
	var sleep2 := H.awake(w2)
	GasAdvectionF.new().run(w2, p, _field(w2, p), sleep2, DT)
	var still := (H.gas_of(w2, 0, 0, H.AIR) == 1.0 and H.gas_of(w2, 0, 1, H.AIR) == 1.0
		and w2.temperature[0] == 20.0 and w2.temperature[1] == 20.0)
	var ok := (H.near(t_upper, 100.0, 1e-4) and H.near(t_lower, 20.0, 1e-4) and H.near(q_upper, 1.0, 1e-6)
		and H.near(q_lower, 1.0, 1e-6) and adv.carry_count() == 0 and sleep.changed[0] == 1
		and still and sleep2.changed[0] == 0)
	var msg := ("expected upper 100 and lower 20 degrees at quantities 1 / 1, carry empty, changed[0] 1; equal "
		+ "temperatures unchanged with changed[0] 0; got %s / %s degrees, %s / %s, carry count %d, changed[0] %d; "
		+ "equal case unchanged %s, changed[0] %d") % [
			_f(t_upper), _f(t_lower), _f(q_upper), _f(q_lower), adv.carry_count(), sleep.changed[0], str(still),
			sleep2.changed[0]]
	return H.result("advection_hot_air_convects", ok, msg)


static func _test_stops_at_wall_closed_and_sealed_pile() -> Dictionary:
	## Three 1x3 columns with air 1.0 at (0,1) and steam 1.0 at (0,2), whose
	## steam climbs one cell (lift 0.5, cost 2, budget 8 left) and then meets
	## (0,0): (a) a wall; (b) sand 0.875 + water LIQ_MIN, room 0 with liquid,
	## a closed cell; (c) sand 1.0 + air 0.05 with permeability[SAND] 0, a
	## pile at pressure 1 whose pair permeability is 0, so q_step = min(1,
	## 0.05) * 0 = 0 and the step is refused. After one run each: steam 1.0
	## at (0,1), air 1.0 at (0,2), no steam at (0,0) (the pile keeps its air
	## 0.05), the carry empty: a stop for anything but budget carries
	## nothing, however much budget is left. Break: let the parcel enter a
	## closed cell, or drop perm from q_step (c: steam 0.05 in the pile).
	var p := H.make_props()
	var sealed := H.make_props()
	sealed.permeability[H.SAND] = 0.0
	var ok := true
	var outcomes := PackedStringArray()
	for k in range(3):
		var w := CellWorldF.new(1, 3)
		var top := w.idx(0, 0)
		if k == 0:
			w.mask[top] = CellWorldF.MASK_WALL
		elif k == 1:
			w.add_portion(top, H.SAND, 0.875, CellWorldF.OWNER_POWDER)
			w.add_portion(top, H.WATER, CellWorldF.LIQ_MIN, CellWorldF.OWNER_LIQUID)
		else:
			w.add_portion(top, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
			_gas(w, 0, 0, H.AIR, 0.05)
		_gas(w, 0, 1, H.AIR, 1.0)
		_gas(w, 0, 2, H.STEAM, 1.0)
		var props := sealed if k == 2 else p
		var adv := GasAdvectionF.new()
		adv.run(w, props, _field(w, props), H.all_active(w), DT)
		var mid := H.gas_of(w, 0, 1, H.STEAM)
		var low := H.gas_of(w, 0, 2, H.AIR)
		var top_steam := H.gas_of(w, 0, 0, H.STEAM)
		var top_air := H.gas_of(w, 0, 0, H.AIR)
		ok = ok and H.near(mid, 1.0, 1e-6) and H.near(low, 1.0, 1e-6) and top_steam == 0.0 and adv.carry_count() == 0
		if k == 2:
			ok = ok and H.near(top_air, 0.05, 1e-6)
		outcomes.append("(0,1) steam %s, (0,2) air %s, (0,0) steam %s air %s, carry count %d" % [
			_f(mid), _f(low), _f(top_steam), _f(top_air), adv.carry_count()])
	var msg := ("expected in each column steam 1 at (0,1), air 1 at (0,2), no steam at (0,0) and no carry (the sealed "
		+ "pile keeping air 0.05); got wall: %s; closed: %s; sealed pile: %s") % [outcomes[0], outcomes[1], outcomes[2]]
	return H.result("advection_stops_at_wall_closed_and_sealed_pile", ok, msg)


static func _test_splits_at_a_cell_with_less_gas() -> Dictionary:
	## 1x2: steam 1.0 at 20 at (0,1); air 0.785523 (293 / 373, pressure 1) at
	## 100 degrees at (0,0), whose tau is 0.785523 and density index 0.0012 *
	## 0.785523 = 0.000942627: f = (0.000942627 - 0.0006) / 0.000942627 =
	## 0.363481, cost 2.7512, three steps in the budget, one target. The
	## parcel splits at the upper cell's quantity: q_step = min(1.0,
	## 0.785523) = 0.785523 goes up at 20, and the upper cell's air, the whole
	## mix (fraction 1), comes down at 100. One run: (0,0) steam 0.785523 at
	## 20 with the air gone; (0,1) steam 0.214477 + air 0.785523 at (0.214477
	## * 0.0003 * 20 + 0.785523 * 0.000288 * 100) / (0.214477 * 0.0003 +
	## 0.785523 * 0.000288) = 82.2852; energy e0 = 0.006 + 0.0226231 =
	## 0.0286231 conserved within 1e-9 (the float32 store of 82.2852 costs
	## 1.4e-11); the carry empty: the moved part stopped for want of a target
	## and the remainder carries nothing. Break: cap the step at spare room
	## (nothing moves at pressure 1), or deposit the mix at the parcel's
	## temperature ((0,1) at 20).
	var w := CellWorldF.new(1, 2)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 0.785523)
	w.temperature[0] = 100.0
	_gas(w, 0, 1, H.STEAM, 1.0)
	var e0 := H.total_energy(w, p)
	var adv := GasAdvectionF.new()
	adv.run(w, p, _field(w, p), H.all_active(w), DT)
	var top_steam := H.gas_of(w, 0, 0, H.STEAM)
	var top_air := H.gas_of(w, 0, 0, H.AIR)
	var low_steam := H.gas_of(w, 0, 1, H.STEAM)
	var low_air := H.gas_of(w, 0, 1, H.AIR)
	var e1 := H.total_energy(w, p)
	var ok := (H.near(top_steam, 0.785523, 1e-5) and top_air == 0.0 and H.near(w.temperature[0], 20.0, 0.01)
		and H.near(low_steam, 0.214477, 1e-5) and H.near(low_air, 0.785523, 1e-5)
		and H.near(w.temperature[1], 82.2852, 0.01) and H.near(e1, e0, 1e-9) and adv.carry_count() == 0)
	var msg := ("expected (0,0) steam 0.785523 and no air at 20, (0,1) steam 0.214477 + air 0.785523 at 82.2852, "
		+ "energy %s conserved, carry empty; got (0,0) steam %s air %s at %s, (0,1) steam %s + air %s at %s, "
		+ "energy %s, carry count %d") % [
			_f(e0), _f(top_steam), _f(top_air), _f(w.temperature[0]), _f(low_steam), _f(low_air),
			_f(w.temperature[1]), _f(e1), adv.carry_count()]
	return H.result("advection_splits_at_a_cell_with_less_gas", ok, msg)


static func _pile_column() -> CellWorldF:
	## 1x5: (0,0) air 1.0; (0,1), (0,2), (0,3) sand 1.0 + air 0.05 each; (0,4)
	## steam 1.0.
	var w := CellWorldF.new(1, 5)
	_gas(w, 0, 0, H.AIR, 1.0)
	for y in range(1, 4):
		w.add_portion(w.idx(0, y), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
		_gas(w, 0, y, H.AIR, 0.05)
	_gas(w, 0, 4, H.STEAM, 1.0)
	return w


static func _test_pile_pore_per_step() -> Dictionary:
	## 1x5: (0,0) air 1.0; (0,1), (0,2), (0,3) sand 1.0 + air 0.05 each (room
	## 0, capacity R_MIN = 0.05, pressure 1, permeability 1); (0,4) steam 1.0.
	## Every pore's air has density index 0.0012, so f = 0.5 and a step costs
	## 2: four steps fit the budget 10 and reach (0,0). The first step moves
	## one pore's worth, q_step = min(1.0, 0.05) * 1 = 0.05, and the pore's
	## whole air 0.05 (fraction 1) comes down; the parcel of 0.05 then takes
	## each next pore's air down with it, and at (0,0) the fraction is 0.05 of
	## air 1.0. One run: (0,0) air 0.95 + steam 0.05, the pores air 0.05 each
	## and no steam, (0,4) steam 0.95 + air 0.05 (within 1e-6), steam total
	## 1.0. Every later run takes another 0.05 out of (0,4). A parcel
	## entering (0,0) pushes 0.05 of its mix, steam included, down into the
	## first pore, and that steam climbs back in later runs as small parcels
	## of their own, each moving only its own amount (a parcel entering a
	## pore that holds steam leaves that steam to the pore's own visit), so
	## the steam above the pile is shared between (0,0) and the pores, and a
	## little of it, pushed down pore by pore, is what (0,4) gets back in
	## place of pure air. A float32 replay of the walk gives, after 10 runs,
	## (0,0) steam 0.465987 and (0,4) steam 0.500031 + air 0.499968 (within
	## 1e-5 each; the plan's 0.5 / 0.5 ignores the displaced share), the
	## pores at quantity 0.05 each (within 1e-6: every exchange keeps the
	## pair's quantities) and the steam total 1.0 (within 1e-6). With
	## permeability[SAND] 0.5
	## the first run moves q_step = 0.05 * 0.5 = 0.025 out of (0,4) (steam
	## 0.975 + air 0.025) and the parcel halves at every later pile face,
	## 0.0125 and 0.00625 at the pores and 0.003125 into (0,0) (within 1e-6).
	## Break: use spare room (a pore at pressure 1 has none), or forget to
	## continue the parcel after the split (steam stops in (0,3)).
	var p := H.make_props()
	var w := _pile_column()
	var field := _field(w, p)
	var sleep := H.all_active(w)
	var adv := GasAdvectionF.new()
	adv.run(w, p, field, sleep, DT)
	var top_air := H.gas_of(w, 0, 0, H.AIR)
	var top_steam := H.gas_of(w, 0, 0, H.STEAM)
	var pores_clean := true
	for y in range(1, 4):
		pores_clean = (pores_clean and H.near(H.gas_of(w, 0, y, H.AIR), 0.05, 1e-6)
			and H.gas_of(w, 0, y, H.STEAM) == 0.0)
	var low_steam := H.gas_of(w, 0, 4, H.STEAM)
	var low_air := H.gas_of(w, 0, 4, H.AIR)
	var total_1 := H.total_amount(w, H.STEAM)
	var first_ok := (H.near(top_air, 0.95, 1e-6) and H.near(top_steam, 0.05, 1e-6) and pores_clean
		and H.near(low_steam, 0.95, 1e-6) and H.near(low_air, 0.05, 1e-6) and H.near(total_1, 1.0, 1e-6))
	var first := "(0,0) air %s + steam %s, pores clean %s, (0,4) steam %s + air %s, total %s" % [
		_f(top_air), _f(top_steam), str(pores_clean), _f(low_steam), _f(low_air), _f(total_1)]
	for _i in range(9):
		adv.run(w, p, field, sleep, DT)
	var top_10 := H.gas_of(w, 0, 0, H.STEAM)
	var low_steam_10 := H.gas_of(w, 0, 4, H.STEAM)
	var low_air_10 := H.gas_of(w, 0, 4, H.AIR)
	var pores_level := true
	for y in range(1, 4):
		pores_level = pores_level and H.near(w.gas_quantity(w.idx(0, y)), 0.05, 1e-6)
	var total_10 := H.total_amount(w, H.STEAM)
	var tenth_ok := (H.near(top_10, 0.465987, 1e-5) and H.near(low_steam_10, 0.500031, 1e-5)
		and H.near(low_air_10, 0.499968, 1e-5) and pores_level and H.near(total_10, 1.0, 1e-6))
	var tenth := "(0,0) steam %s, (0,4) steam %s + air %s, pores at 0.05 %s, total %s" % [
		_f(top_10), _f(low_steam_10), _f(low_air_10), str(pores_level), _f(total_10)]
	var half := H.make_props()
	half.permeability[H.SAND] = 0.5
	var w2 := _pile_column()
	GasAdvectionF.new().run(w2, half, _field(w2, half), H.all_active(w2), DT)
	var moved := H.gas_of(w2, 0, 4, H.STEAM)
	var came := H.gas_of(w2, 0, 4, H.AIR)
	var top_half := H.gas_of(w2, 0, 0, H.STEAM)
	var half_ok := (H.near(moved, 0.975, 1e-6) and H.near(came, 0.025, 1e-6)
		and H.near(H.gas_of(w2, 0, 3, H.STEAM), 0.0125, 1e-6) and H.near(H.gas_of(w2, 0, 2, H.STEAM), 0.00625, 1e-6)
		and H.near(H.gas_of(w2, 0, 1, H.STEAM), 0.003125, 1e-6) and H.near(top_half, 0.003125, 1e-6))
	var halved := "(0,4) steam %s + air %s, pores steam %s / %s / %s, (0,0) steam %s" % [
		_f(moved), _f(came), _f(H.gas_of(w2, 0, 3, H.STEAM)), _f(H.gas_of(w2, 0, 2, H.STEAM)),
		_f(H.gas_of(w2, 0, 1, H.STEAM)), _f(top_half)]
	var msg := ("expected after one run (0,0) air 0.95 + steam 0.05, clean pores at air 0.05, (0,4) steam 0.95 + air "
		+ "0.05, total 1; after 10 runs (0,0) steam 0.465987, (0,4) steam 0.500031 + air 0.499968, pores at 0.05, "
		+ "total 1; at "
		+ "permeability 0.5 (0,4) steam 0.975 + air 0.025 and the parcel halved to 0.0125 / 0.00625 / 0.003125 with "
		+ "0.003125 in (0,0); got %s; %s; %s") % [first, tenth, halved]
	return H.result("advection_pile_pore_per_step", first_ok and tenth_ok and half_ok, msg)


static func _test_carry_accumulates() -> Dictionary:
	## Custom props: Heavy (gas, density 1.0, heat capacity 0.5) id 1 and
	## Light (gas, density 0.875) id 2, both exact in float32. 1x6: heavy 1.0
	## in rows 0 to 4, light 1.0 at (0,5). f = (1.0 - 0.875) / 1.0 = 0.125,
	## cost 8, budget 10: run 1 takes one step and has 2 left, 2 / 8 = 0.25
	## of the next step, stored at the parcel's cell; run 2 starts at 10 +
	## 0.25 * 8 = 12 and takes one step (carry 0.5); run 3 one step (carry
	## 0.75); run 4 starts at 16 and takes two, reaching row 0 with nothing
	## to carry. The design's 1.5 cells per tick is not exact in float32
	## density arithmetic; 1.25 is, and shows the same accumulation. The
	## light gas's row after runs 1 to 4: 4, 3, 2, 0; the carry after runs 1
	## to 3: one cell holds one (carry_count 1), the parcel's (rows 4, 3, 2),
	## with carry_sub 2 and carry_left 0.25, 0.5, 0.75 (within 1e-9), and the
	## origin's carry_sub is -1; after run 4 no cell holds a carry. Break:
	## keep the carry at the origin cell, or drop it (one step every run, row
	## 1 after run 4).
	var p := CellProps.new()
	var heavy := p.add("Heavy", SubstanceDef.Phase.GAS, 1.0, 0.5, 0.02)
	var light := p.add("Light", SubstanceDef.Phase.GAS, 0.875, 0.5, 0.02)
	var w := CellWorldF.new(1, 6)
	for y in range(5):
		_gas(w, 0, y, heavy, 1.0)
	_gas(w, 0, 5, light, 1.0)
	var field := _field(w, p)
	var sleep := H.all_active(w)
	var adv := GasAdvectionF.new()
	var expected_rows := PackedInt32Array([4, 3, 2, 0])
	var expected_carry := PackedFloat64Array([0.25, 0.5, 0.75])
	var ok := heavy == 1 and light == 2
	var origin := 5
	var seen := PackedStringArray()
	for run in range(4):
		adv.run(w, p, field, sleep, DT)
		var rows := _rows_with(w, light)
		var row := expected_rows[run]
		ok = ok and rows == PackedInt32Array([row])
		if run < 3:
			ok = (ok and adv.carry_count() == 1 and adv.carry_sub[row] == light
				and H.near(adv.carry_left[row], expected_carry[run], 1e-9) and adv.carry_sub[origin] == -1)
		else:
			ok = ok and adv.carry_count() == 0
		seen.append("rows %s, carry_sub[%d] %d with carry_left %s, carry_sub[%d] %d, carry count %d" % [
			str(rows), row, adv.carry_sub[row], _f(adv.carry_left[row]), origin, adv.carry_sub[origin],
			adv.carry_count()])
		origin = row
	var msg := ("expected the light gas at rows 4, 3, 2, 0 after runs 1 to 4, after runs 1 to 3 one carry, at the "
		+ "parcel's cell for substance 2 of 0.25, 0.5, 0.75 with -1 at the origin, and none after run 4; got %s") % [
			", ".join(seen)]
	return H.result("advection_carry_accumulates", ok, msg)


static func _test_heavy_gas_sinks() -> Dictionary:
	## H.make_props() plus Fume (gas, density 0.0024, twice air's and exact in
	## float32, heat capacity 0.5) id 8. 1x2: fume 1.0 at (0,0) over air 1.0
	## at (0,1): the air rises at lift (0.0024 - 0.0012) / 0.0024 = 0.5 (cost
	## 2) and the fume comes down as the mix, whole: one run, air 1.0 at
	## (0,0), fume 1.0 at (0,1). Fume 1.0 at (0,0) over an empty (0,1): no
	## parcel below it rises, so nothing moves (plan decision 1: no downward
	## sweep). Break: drop the lift for a lighter gas under a heavier one
	## (the fume stays on top).
	var p := H.make_props()
	var fume := p.add("Fume", SubstanceDef.Phase.GAS, 0.0024, 0.5, 0.02)
	var w := CellWorldF.new(1, 2)
	_gas(w, 0, 0, fume, 1.0)
	_gas(w, 0, 1, H.AIR, 1.0)
	GasAdvectionF.new().run(w, p, _field(w, p), H.all_active(w), DT)
	var top_air := H.gas_of(w, 0, 0, H.AIR)
	var top_fume := H.gas_of(w, 0, 0, fume)
	var low_fume := H.gas_of(w, 0, 1, fume)
	var low_air := H.gas_of(w, 0, 1, H.AIR)
	var w2 := CellWorldF.new(1, 2)
	_gas(w2, 0, 0, fume, 1.0)
	GasAdvectionF.new().run(w2, p, _field(w2, p), H.all_active(w2), DT)
	var alone := H.gas_of(w2, 0, 0, fume)
	var ok := (fume == 8 and H.near(top_air, 1.0, 1e-6) and top_fume == 0.0 and H.near(low_fume, 1.0, 1e-6)
		and low_air == 0.0 and alone == 1.0 and w2.count[1] == 0)
	var msg := ("expected fume id 8, air 1 over fume 1 after one run, and fume 1 over an empty cell unchanged; got "
		+ "id %d, (0,0) air %s fume %s, (0,1) fume %s air %s; alone case fume %s with count %d below") % [
			fume, _f(top_air), _f(top_fume), _f(low_fume), _f(low_air), _f(alone), w2.count[1]]
	return H.result("advection_heavy_gas_sinks", ok, msg)


static func _test_enters_sky_and_stops() -> Dictionary:
	## 1x3: (0,0) mask SKY holding air 1.0; air 1.0 at (0,1); steam 1.0 at
	## (0,2). The sky cell is no origin (its air is not walked); the steam
	## climbs into (0,1) (lift 0.5, cost 2) and then, the sky cell being
	## neither wall nor closed and holding air (density index 0.0012, perm
	## 1), into the sky cell, whose air comes down; entering the sky ends the
	## walk with budget 6 left and no carry. One run: steam 1.0 in (0,0), air
	## 1.0 in rows 1 and 2, carry empty. Break: treat sky as a wall (steam
	## stops at (0,1)).
	var w := CellWorldF.new(1, 3)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorldF.MASK_SKY
	_air_column(w, 2)
	_gas(w, 0, 2, H.STEAM, 1.0)
	var adv := GasAdvectionF.new()
	adv.run(w, p, _field(w, p), H.all_active(w), DT)
	var sky_steam := H.gas_of(w, 0, 0, H.STEAM)
	var mid_air := H.gas_of(w, 0, 1, H.AIR)
	var low_air := H.gas_of(w, 0, 2, H.AIR)
	var ok := (H.near(sky_steam, 1.0, 1e-6) and w.count[0] == 1 and H.near(mid_air, 1.0, 1e-6) and w.count[1] == 1
		and H.near(low_air, 1.0, 1e-6) and w.count[2] == 1 and adv.carry_count() == 0)
	var msg := ("expected steam 1 alone in the sky cell, air 1 alone in rows 1 and 2, carry empty; got sky steam %s "
		+ "count %d, (0,1) air %s count %d, (0,2) air %s count %d, carry count %d") % [
			_f(sky_steam), w.count[0], _f(mid_air), w.count[1], _f(low_air), w.count[2], adv.carry_count()]
	return H.result("advection_enters_sky_and_stops", ok, msg)


static func _test_crosses_into_sleeping_chunk() -> Dictionary:
	## 1x16 of air 1.0 with steam 1.0 alone at (0,9); two chunks of eight
	## rows, chunk 0 (rows 0 to 7) asleep and chunk 1 active, nothing changed
	## yet. Rows 0 to 7 are no origins, but a target's chunk is never
	## checked: the steam climbs five cells (lift 0.5, cost 2) from row 9 to
	## row 4, the last four exchanges inside the sleeping chunk, which the
	## marks wake. One run: steam at (0,4), changed[0] == 1 and changed[1] ==
	## 1. Break: refuse targets whose chunk sleeps (steam stops at row 8).
	var w := CellWorldF.new(1, 16)
	var p := H.make_props()
	_air_column(w, 9)
	_gas(w, 0, 9, H.STEAM, 1.0)
	for y in range(10, 16):
		_gas(w, 0, y, H.AIR, 1.0)
	var sleep := H.half_awake(w, 0, 1)
	GasAdvectionF.new().run(w, p, _field(w, p), sleep, DT)
	var rows := _rows_with(w, H.STEAM)
	var ok := rows == PackedInt32Array([4]) and sleep.changed[0] == 1 and sleep.changed[1] == 1
	var msg := "expected steam at row 4 only with changed [1, 1]; got rows %s, changed [%d, %d]" % [
		str(rows), sleep.changed[0], sleep.changed[1]]
	return H.result("advection_crosses_into_sleeping_chunk", ok, msg)


static func _test_refused_by_full_cell() -> Dictionary:
	## (a) 1x2: (0,0) air 1.0 plus five body portions of iron 0.01 (owners
	## OWNER_BODY_BASE + k; coverage 0.05, a free cell with its six slots
	## full); (0,1) steam 1.0: lift 0.5 and q_step 1.0, but the parcel's
	## substance has no slot above, so the exchange is refused before anything
	## moves: amounts unchanged, carry empty, nothing marked. (b) (0,0) air
	## 1.0; (0,1) steam 1.0 plus the five body portions: the upper cell can
	## take the steam, but its mix, air, has no slot below: refused the same
	## way, the air total still 1.0. Break: skip the second check (case b
	## removes the air from (0,0) and fails to add it below: air total 0).
	var p := H.make_props()
	var w := CellWorldF.new(1, 2)
	_gas(w, 0, 0, H.AIR, 1.0)
	for k in range(5):
		w.add_portion(0, H.IRON, 0.01, CellWorldF.OWNER_BODY_BASE + k)
	_gas(w, 0, 1, H.STEAM, 1.0)
	var sleep := H.awake(w)
	var adv := GasAdvectionF.new()
	adv.run(w, p, _field(w, p), sleep, DT)
	var a_ok := (H.gas_of(w, 0, 0, H.AIR) == 1.0 and w.count[0] == 6 and H.gas_of(w, 0, 1, H.STEAM) == 1.0
		and w.count[1] == 1 and adv.carry_count() == 0 and sleep.changed[0] == 0)
	var a := "(0,0) air %s count %d, (0,1) steam %s count %d, carry count %d, changed[0] %d" % [
		_f(H.gas_of(w, 0, 0, H.AIR)), w.count[0], _f(H.gas_of(w, 0, 1, H.STEAM)), w.count[1], adv.carry_count(),
		sleep.changed[0]]
	var w2 := CellWorldF.new(1, 2)
	_gas(w2, 0, 0, H.AIR, 1.0)
	_gas(w2, 0, 1, H.STEAM, 1.0)
	for k in range(5):
		w2.add_portion(1, H.IRON, 0.01, CellWorldF.OWNER_BODY_BASE + k)
	var sleep2 := H.awake(w2)
	var adv2 := GasAdvectionF.new()
	adv2.run(w2, p, _field(w2, p), sleep2, DT)
	var air_total := H.total_amount(w2, H.AIR)
	var b_ok := (H.gas_of(w2, 0, 0, H.AIR) == 1.0 and w2.count[0] == 1 and H.gas_of(w2, 0, 1, H.STEAM) == 1.0
		and w2.count[1] == 6 and H.near(air_total, 1.0, 1e-9) and adv2.carry_count() == 0 and sleep2.changed[0] == 0)
	var b := "(0,0) air %s count %d, (0,1) steam %s count %d, air total %s, carry count %d, changed[0] %d" % [
		_f(H.gas_of(w2, 0, 0, H.AIR)), w2.count[0], _f(H.gas_of(w2, 0, 1, H.STEAM)), w2.count[1], _f(air_total),
		adv2.carry_count(), sleep2.changed[0]]
	var msg := ("expected both cases unchanged with no carry and no mark (a: a full cell above, b: a full cell below, "
		+ "air total 1); got a: %s; b: %s") % [a, b]
	return H.result("advection_refused_by_full_cell", a_ok and b_ok, msg)


static func _holds(world: CellWorldF, y: int, air: float, steam: float) -> bool:
	## Whether (0, y) holds these quantities of air and steam, within 1e-6.
	return H.near(H.gas_of(world, 0, y, H.AIR), air, 1e-6) and H.near(H.gas_of(world, 0, y, H.STEAM), steam, 1e-6)


static func _column_text(world: CellWorldF, y0: int, y1: int) -> String:
	## The air and steam of rows y0 to y1 of a one-cell-wide world, for a message.
	var parts := PackedStringArray()
	for y in range(y0, y1 + 1):
		parts.append("%d: air %s + steam %s" % [y, _f(H.gas_of(world, 0, y, H.AIR)), _f(H.gas_of(world, 0, y, H.STEAM))])
	return ", ".join(parts)


static func _test_parcel_keeps_its_own_amount() -> Dictionary:
	## A parcel moves its own amount and nothing it meets on the way (ruling
	## R13). 1x16: rows 0 to 6 air 1.0; (0,7) air 0.9 + steam 0.1; (0,8)
	## steam 0.2 + air 0.8; rows 9 to 15 air 1.0; chunk 0 (rows 0 to 7)
	## asleep, so (0,7) is never an origin. The (0,8) steam parcel sees (0,7)
	## at density index 0.9 * 0.0012 + 0.1 * 0.0006 = 0.00114: f = (0.00114
	## - 0.0006) / 0.00114 = 0.473684, cost 2.11111, q_step = min(0.2, 1.0) =
	## 0.2; the exchange brings 0.2 of (0,7)'s mix down (air 0.18 + steam
	## 0.02) and puts steam 0.2 up: (0,7) air 0.72 + steam 0.28, (0,8) air
	## 0.98 + steam 0.02. The parcel goes on with 0.2, not the merged slot's
	## 0.28: the steps 7 to 6, 6 to 5 and 5 to 4 (air above, cost 2 each)
	## each move 0.2 up and 0.2 of air down; at the next target the budget
	## 10 - 8.11111 = 1.88889 is short of 2, so (0,4) stores a steam carry of
	## 0.944444. After the run (within 1e-6): (0,4) steam 0.2 + air 0.8,
	## (0,5) and (0,6) air 1.0, (0,7) air 0.92 + steam 0.08, (0,8) air 0.98 +
	## steam 0.02, steam total 0.3; the (0,8) air parcel, walked after the
	## steam, sees (0,7) at 0.92 * 0.0012 + 0.08 * 0.0006 = 0.001152, below
	## its own 0.0012, and stays; carry_sub[(0,4)] is STEAM with carry_left
	## 0.944444 (within 1e-6) and carry_count 1; changed[0] == 1 and
	## changed[1] == 1. Break: continue with the merged slot's amount ((0,7)
	## ends with no steam and (0,4) holds 0.28).
	var w := CellWorldF.new(1, 16)
	var p := H.make_props()
	_air_column(w, 7)
	_gas(w, 0, 7, H.AIR, 0.9)
	_gas(w, 0, 7, H.STEAM, 0.1)
	_gas(w, 0, 8, H.STEAM, 0.2)
	_gas(w, 0, 8, H.AIR, 0.8)
	for y in range(9, 16):
		_gas(w, 0, y, H.AIR, 1.0)
	var sleep := H.half_awake(w, 0, 1)
	var adv := GasAdvectionF.new()
	adv.run(w, p, _field(w, p), sleep, DT)
	var landed := w.idx(0, 4)
	var rows_ok := (_holds(w, 4, 0.8, 0.2) and _holds(w, 5, 1.0, 0.0) and _holds(w, 6, 1.0, 0.0)
		and _holds(w, 7, 0.92, 0.08) and _holds(w, 8, 0.98, 0.02))
	var total := H.total_amount(w, H.STEAM)
	var ok := (rows_ok and H.near(total, 0.3, 1e-6) and adv.carry_sub[landed] == H.STEAM
		and H.near(adv.carry_left[landed], 0.944444, 1e-6) and adv.carry_count() == 1
		and sleep.changed[0] == 1 and sleep.changed[1] == 1)
	var msg := ("expected 4: air 0.8 + steam 0.2, 5 and 6: air 1, 7: air 0.92 + steam 0.08, 8: air 0.98 + steam 0.02, "
		+ "steam total 0.3, a steam carry of 0.944444 at (0,4) as the only one, changed [1, 1]; got %s, total %s, "
		+ "carry_sub[(0,4)] %d with carry_left %s, carry count %d, changed [%d, %d]") % [
			_column_text(w, 4, 8), _f(total), adv.carry_sub[landed], _f(adv.carry_left[landed]), adv.carry_count(),
			sleep.changed[0], sleep.changed[1]]
	return H.result("advection_parcel_keeps_its_own_amount", ok, msg)


static func _test_carry_erased_when_substance_gone() -> Dictionary:
	## A carry whose substance has left its cell is erased when the cell is
	## next visited (ruling R14), so it never gives a later parcel a head
	## start. The heavy/light 1x6 column of advection_carry_accumulates, run
	## once: the light parcel is at (0,4) with a carry of 0.25. Then the
	## light portion is removed from (0,4) directly (amount 0 and compact, as
	## pooling might) and the cell refreshed; a second run visits the empty
	## (0,4), finds no light there and erases the carry: carry_count 0, and
	## nothing moves (heavy under an empty cell has no lift, heavy under
	## heavy none): heavy 1.0 alone in rows 0 to 3 and 5, (0,4) empty, no
	## light anywhere. Break: skip the erase on visit (carry_count 1).
	var p := CellProps.new()
	var heavy := p.add("Heavy", SubstanceDef.Phase.GAS, 1.0, 0.5, 0.02)
	var light := p.add("Light", SubstanceDef.Phase.GAS, 0.875, 0.5, 0.02)
	var w := CellWorldF.new(1, 6)
	for y in range(5):
		_gas(w, 0, y, heavy, 1.0)
	_gas(w, 0, 5, light, 1.0)
	var field := _field(w, p)
	var sleep := H.all_active(w)
	var adv := GasAdvectionF.new()
	adv.run(w, p, field, sleep, DT)
	var landed := w.idx(0, 4)
	var stored := adv.carry_sub[landed] == light and H.near(adv.carry_left[landed], 0.25, 1e-9)
	var slot := w.find_portion(landed, light, CellWorldF.OWNER_GAS)
	w.amount[landed * CellWorldF.SLOTS + slot] = 0.0
	w.compact(landed)
	field.refresh_cell(w, p, landed)
	adv.run(w, p, field, sleep, DT)
	var heavy_ok := true
	for y in range(6):
		if y != 4:
			heavy_ok = heavy_ok and H.gas_of(w, 0, y, heavy) == 1.0 and w.count[w.idx(0, y)] == 1
	var light_total := H.total_amount(w, light)
	var ok := stored and adv.carry_count() == 0 and heavy_ok and w.count[landed] == 0 and light_total == 0.0
	var msg := ("expected a light carry of 0.25 at (0,4) after the first run, then no carry and nothing moved once "
		+ "the light is gone; got stored %s, carry count %d, carry_sub[(0,4)] %d, heavy unchanged %s, (0,4) count "
		+ "%d, light total %s") % [
			str(stored), adv.carry_count(), adv.carry_sub[landed], str(heavy_ok), w.count[landed], _f(light_total)]
	return H.result("advection_carry_erased_when_substance_gone", ok, msg)


static func _test_whole_mix_leaves_no_residue() -> Dictionary:
	## A parcel at least as large as the upper cell's gas takes its mix whole,
	## with no float32 residue (ruling R15). 1x2: (0,0) air 0.7 + steam 0.6 at
	## 20, whose float32 portions sum to 21810381 * 2^-24 = 1.30000001192 in
	## float64, a float32 tie that the field cache rounds (to even) down to
	## 1.29999995232; (0,1) steam 1.5. d_u = (0.7 * 0.0012 + 0.6 * 0.0006) /
	## 1.3 = 0.000923077, f = (0.000923077 - 0.0006) / 0.000923077 = 0.35,
	## cost 2.857 within the budget 10, one target. The exchange caps the step
	## at the exact sum, q_step = min(1.5, Q_u) = Q_u, so the mix fraction is
	## exactly 1 and both upper portions go to exactly 0; the parcel keeps 1.5
	## - Q_u = 0.199999988 (exact in float32) and takes the mix back whole,
	## air 0.7f and steam 0.6f exactly. After one run: (0,0) holds steam alone
	## (count 1) at 1.3 within 1e-7 (the float32 store of 1.30000001192 is
	## 1.29999995232); (0,1) holds air 0.7 + steam 0.8 within 1e-7, both
	## exact; the air total is unchanged within 1e-9 and the steam total
	## within 1e-7 (that one store, 5.96e-8); no carry. Break: take the cap
	## and the fraction from the float32 field quantity (the fraction is
	## 0.99999995, the air residue 3.2e-8 is dropped as dust and the air that
	## came down rounds to 0.69999993: the air total loses 5.96e-8).
	var w := CellWorldF.new(1, 2)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 0.7)
	_gas(w, 0, 0, H.STEAM, 0.6)
	_gas(w, 0, 1, H.STEAM, 1.5)
	var air_0 := H.total_amount(w, H.AIR)
	var steam_0 := H.total_amount(w, H.STEAM)
	var adv := GasAdvectionF.new()
	adv.run(w, p, _field(w, p), H.all_active(w), DT)
	var top_steam := H.gas_of(w, 0, 0, H.STEAM)
	var top_air := H.gas_of(w, 0, 0, H.AIR)
	var low_air := H.gas_of(w, 0, 1, H.AIR)
	var low_steam := H.gas_of(w, 0, 1, H.STEAM)
	var air_1 := H.total_amount(w, H.AIR)
	var steam_1 := H.total_amount(w, H.STEAM)
	var ok := (w.count[0] == 1 and H.near(top_steam, 1.3, 1e-7) and top_air == 0.0
		and H.near(low_air, 0.7, 1e-7) and H.near(low_steam, 0.8, 1e-7)
		and H.near(air_1, air_0, 1e-9) and H.near(steam_1, steam_0, 1e-7) and adv.carry_count() == 0)
	var msg := ("expected (0,0) steam 1.3 alone (count 1), (0,1) air 0.7 + steam 0.8, air total %s unchanged within "
		+ "1e-9, steam total %s within 1e-7, no carry; got (0,0) steam %s air %s count %d, (0,1) air %s + steam %s, "
		+ "air total %s (drift %s), steam total %s (drift %s), carry count %d") % [
			String.num(air_0, 10), String.num(steam_0, 10), String.num(top_steam, 10), String.num_scientific(top_air),
			w.count[0], String.num(low_air, 10), String.num(low_steam, 10), String.num(air_1, 10),
			String.num_scientific(air_1 - air_0), String.num(steam_1, 10), String.num_scientific(steam_1 - steam_0),
			adv.carry_count()]
	return H.result("advection_whole_mix_leaves_no_residue", ok, msg)



static func _test_split_leaves_no_dust_remainder() -> Dictionary:
	## A split never leaves a dust-sized rest in the parcel's slot (ruling
	## R15). 1x2: (0,0) sand 1.0 + air 0.05, a pore whose gas is the float32
	## 0.05 (0.0500000007); (0,1) steam 0.0500005, larger than the pore's gas
	## by 5.03e-7, under AMOUNT_EPS. The lift under air is 0.5 (cost 2 of the
	## budget 10). The step is capped at the pore's gas, which would leave
	## 5.03e-7 of steam behind for the refresh to drop as dust; instead the
	## whole slot goes up, the pore's whole air (its gas, 0.05) comes down,
	## and the pair's quantities now differ by the 5.03e-7, far under the
	## PRESSURE_EPS band. After one run: (0,0) sand plus steam 0.0500005 (count
	## 2, no air), (0,1) air 0.05 alone (count 1), steam and air totals
	## unchanged within 1e-9, no carry. Break: cap the parcel at the pore's
	## gas even when the rest would be dust (the rest is dropped at the
	## refresh: steam total 0.05, a loss of 5e-7).
	var w := CellWorldF.new(1, 2)
	var p := H.make_props()
	w.add_portion(w.idx(0, 0), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	_gas(w, 0, 0, H.AIR, 0.05)
	_gas(w, 0, 1, H.STEAM, 0.0500005)
	var steam_0 := H.total_amount(w, H.STEAM)
	var air_0 := H.total_amount(w, H.AIR)
	var adv := GasAdvectionF.new()
	adv.run(w, p, _field(w, p), H.all_active(w), DT)
	var top_steam := H.gas_of(w, 0, 0, H.STEAM)
	var top_air := H.gas_of(w, 0, 0, H.AIR)
	var low_air := H.gas_of(w, 0, 1, H.AIR)
	var low_steam := H.gas_of(w, 0, 1, H.STEAM)
	var steam_1 := H.total_amount(w, H.STEAM)
	var air_1 := H.total_amount(w, H.AIR)
	var ok := (H.near(top_steam, steam_0, 1e-9) and top_air == 0.0 and w.count[0] == 2
		and H.near(low_air, air_0, 1e-9) and low_steam == 0.0 and w.count[1] == 1
		and H.near(steam_1, steam_0, 1e-9) and H.near(air_1, air_0, 1e-9) and adv.carry_count() == 0)
	var msg := ("expected (0,0) sand plus steam %s and no air (count 2), (0,1) air %s alone (count 1), steam and air "
		+ "totals unchanged within 1e-9, no carry; got (0,0) steam %s air %s count %d, (0,1) air %s steam %s count %d, "
		+ "steam total %s (drift %s), air total %s (drift %s), carry count %d") % [
			String.num(steam_0, 10), String.num(air_0, 10), String.num(top_steam, 10), String.num_scientific(top_air),
			w.count[0], String.num(low_air, 10), String.num_scientific(low_steam), w.count[1], String.num(steam_1, 10),
			String.num_scientific(steam_1 - steam_0), String.num(air_1, 10), String.num_scientific(air_1 - air_0),
			adv.carry_count()]
	return H.result("advection_split_leaves_no_dust_remainder", ok, msg)



static func _test_trace_in_mix_is_not_smeared() -> Dictionary:
	## A mix share at or below AMOUNT_EPS stays in the upper cell instead of
	## coming down as dust (ruling R15). 1x2: (0,0) air 1.0 + a steam trace of
	## 2^-16 = 1.5259e-5 (exact in float32); (0,1) steam 0.0625. The lift
	## under the near-pure air is 0.5 (cost 2 of the budget 10). The parcel
	## leaves its slot whole, up = 0.0625, and the mix fraction is 0.0625 /
	## 1.0000153 = 0.0624990: the air share 0.0624990 comes down, but the
	## steam share 2^-16 * 0.0624990 = 9.5e-7 would land in the parcel's
	## emptied slot as dust for the refresh to drop, so it stays in (0,0),
	## which ends with steam 2^-16 + 0.0625 = 0.0625152587890625, exact in
	## float32, and air 0.9375010; (0,1) holds air 0.0624990 alone (count 1).
	## After one run: steam total unchanged within 1e-9 (exact), (0,1) without
	## steam, the air total 1.0 within 1e-7 (two float32 stores of the air
	## share), no carry. Break: bring every mix share down (the 9.5e-7 lands
	## as dust and the steam total loses it).
	var w := CellWorldF.new(1, 2)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 0, H.STEAM, pow(2.0, -16))
	_gas(w, 0, 1, H.STEAM, 0.0625)
	var steam_0 := H.total_amount(w, H.STEAM)
	var air_0 := H.total_amount(w, H.AIR)
	var adv := GasAdvectionF.new()
	adv.run(w, p, _field(w, p), H.all_active(w), DT)
	var top_steam := H.gas_of(w, 0, 0, H.STEAM)
	var low_steam := H.gas_of(w, 0, 1, H.STEAM)
	var low_air := H.gas_of(w, 0, 1, H.AIR)
	var steam_1 := H.total_amount(w, H.STEAM)
	var air_1 := H.total_amount(w, H.AIR)
	var ok := (H.near(top_steam, 0.0625152587890625, 1e-9) and low_steam == 0.0 and w.count[1] == 1
		and H.near(low_air, 0.0624990, 1e-6) and H.near(steam_1, steam_0, 1e-9) and H.near(air_1, air_0, 1e-7)
		and adv.carry_count() == 0)
	var msg := ("expected (0,0) steam 0.0625152587890625, (0,1) air 0.0624990 alone (count 1), steam total %s unchanged "
		+ "within 1e-9, air total 1 within 1e-7, no carry; got (0,0) steam %s, (0,1) air %s steam %s count %d, steam "
		+ "total %s (drift %s), air total %s (drift %s), carry count %d") % [
			String.num(steam_0, 10), String.num(top_steam, 10), String.num(low_air, 10), String.num_scientific(low_steam),
			w.count[1], String.num(steam_1, 10), String.num_scientific(steam_1 - steam_0), String.num(air_1, 10),
			String.num_scientific(air_1 - air_0), adv.carry_count()]
	return H.result("advection_trace_in_mix_is_not_smeared", ok, msg)
