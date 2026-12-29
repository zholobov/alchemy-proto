class_name TestGasPooling
extends RefCounted
## Unit tests for GasPooling over the integer CellWorld and GasField: levelling
## a body of free cells to one pressure in quanta with the floor-and-return
## rule (exact arithmetic design R1's pool rule), energy following thermal
## mass (R2) through the fine chain, no dust (R3), the sky as source and sink
## booked in the integer ledger, the body-level chunk gate, the out-of-band
## trigger in quanta and the marks (gas design 4.2 and 9.1 as
## amended). Every expected value is an integer derived in the test's comment
## from the chains; every assertion is exact. Facts of make_props used
## throughout: air ONE has mass 1258, coarse thermal mass 301 with
## e_ambient(301) = (301 * 19_202_048) >> 22 = 1378, and fine thermal mass
## (ONE * 1258 * 251_658) >> 30 = 309_165; air 2 ONE coarse 603 (e_ambient
## 2760), fine 618_331; steam ONE coarse 314, fine 322_048. Capacity, tau and
## temperature read the coarse chain; energy moves with matter by the fine
## one, thermal_mass_fine_of(q, air) = (q * 1258 * 251_658) >> 30, which is 0
## only below four quanta of air, so every share here carries its energy.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const ONE := FixedMath.FRAC_ONE
const GAS := CellWorld.OWNER_GAS
const POWDER := CellWorld.OWNER_POWDER
const BODY := CellWorld.OWNER_BODY_BASE
const EPS := GasField.PRESSURE_EPS_Q


static func run_tests() -> Array:
	return [
		_test_levels_two_cells(),
		_test_hot_cell_holds_less(),
		_test_composition_and_pool_temperature(),
		_test_sealed_conserves(),
		_test_sky_surplus_exits_through_top(),
		_test_sky_deficit_draws_ambient(),
		_test_sky_pinned_through_sleeping_cells(),
		_test_inactive_body_untouched(),
		_test_floor_and_marks(),
		_test_full_cell_overflow(),
		_test_trace_is_not_smeared_to_dust(),
		_test_sky_exits_split_by_capacity(),
		_test_sealed_no_eligible_deficit_keeps_surplus(),
		_test_sky_trace_leaves_in_remainder(),
		_test_sky_deficit_takes_pool_first(),
		_test_full_exit_cell_overflows(),
		_test_sealed_conserves_exactly(),
		_test_remainder_to_lowest_giver(),
		_test_take_all_without_mass_returns_energy(),
		_test_return_fallback_chain(),
		_test_energy_follows_mass(),
		_test_sky_entered_energy(),
		_test_sky_rest_after_floors(),
		_test_trigger_band_quanta(),
		_test_orientation(),
		_test_walks_are_the_reference_walks(),
		_test_fast_deliveries_count(),
	]


static func _gas(w: CellWorld, x: int, y: int, sub: int, amt: int) -> void:
	## Adds amt of sub as gas at (x, y).
	w.add_portion(w.idx(x, y), sub, amt, GAS)


static func _field(w: CellWorld, p: CellProps) -> GasField:
	## Every cell's energy at ambient for what it holds, then a refreshed field.
	w.reset_energy_ambient(p)
	return _refreshed(w, p)


static func _refreshed(w: CellWorld, p: CellProps) -> GasField:
	## A refreshed field over the world as it is.
	var f := GasField.new(w)
	f.refresh_all(w, p)
	return f


static func _body_pressure(field: GasField) -> int:
	## The field's quantity over its capacity summed over every cell, formed as
	## the pooling forms a sealed body's p: for a world that is one sealed body.
	var sum_q := 0
	var sum_c := 0
	for cell in range(field.cell_count):
		sum_q += field.quantity[cell]
		sum_c += field.capacity[cell]
	return FixedMath.mul_div(sum_q, ONE, sum_c)


static func _target(field: GasField, p: int, cell: int) -> int:
	## The cell's target quantity at body pressure p.
	return (p * field.capacity[cell]) >> FixedMath.FRAC_SHIFT


static func _worst_offset(w: CellWorld, field: GasField, p: int) -> int:
	## The largest distance of a cell's live gas quantity from its target in
	## the frame of the field's capacities at body pressure p.
	var worst := 0
	for cell in range(w.cell_count):
		worst = maxi(worst, absi(w.gas_quantity(cell) - _target(field, p, cell)))
	return worst


static func _in_band(w: CellWorld, field: GasField, p: int) -> bool:
	## Whether every cell's live gas quantity is within (EPS * C) >> 20 of its
	## target at body pressure p.
	for cell in range(w.cell_count):
		if absi(w.gas_quantity(cell) - _target(field, p, cell)) > (EPS * field.capacity[cell]) >> FixedMath.FRAC_SHIFT:
			return false
	return true


static func _quantities(w: CellWorld) -> PackedInt64Array:
	## Live gas quantity per cell.
	var q := PackedInt64Array()
	for cell in range(w.cell_count):
		q.append(w.gas_quantity(cell))
	return q


static func _no_negative(w: CellWorld) -> bool:
	## Whether no slot holds a negative amount.
	for i in range(w.cell_count * CellWorld.SLOTS):
		if w.amount[i] < 0:
			return false
	return true


static func _test_levels_two_cells() -> Dictionary:
	## 2x1 sealed, air 2 ONE beside nothing, at ambient: (0,0) energy 2760,
	## fine thermal mass 618_331; both capacities ONE. p = mul_div(2 ONE, ONE,
	## 2 ONE) = ONE, targets ONE, deltas ONE and -ONE, beyond the band (5242 *
	## ONE) >> 20 = 5242. (0,0) gives (2 ONE * ONE) / 2 ONE = ONE with the
	## energy share of its fine thermal mass 309_165, mul_div(2760, 309_165,
	## 618_331) = floor(1379.99) = 1379 (R2), and keeps 1381; (1,0) takes
	## mul_div(ONE, ONE, ONE) = ONE, the whole pool, with all its energy: ONE /
	## ONE, energies 1381 / 1379, air total 2 ONE, chunk 0 marked (ONE >
	## 5242). A second tick (sleep and field begin_tick, refresh_all) reads tau
	## mul_div(1378, ONE, 1381) = 1_046_298 and mul_div(1378, ONE, 1379) =
	## 1_047_815 (e_ambient(301) = 1378 over each cell's energy), capacities
	## the same, p = mul_div(2 ONE, ONE, 2_094_113) = 1_050_097, targets
	## (1_050_097 * 1_046_298) >> 20 = 1_047_815 and (1_050_097 * 1_047_815) >>
	## 20 = 1_049_334, deltas 761 and -758 inside the bands 5230 and 5238:
	## nothing moves and nothing is marked. Break: skip the deficit side (2
	## ONE / 0), or mark unchanged cells (changed[0] 1 after the second run).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2 * ONE)
	var field := _field(w, p)
	var sleep := H.awake(w)
	var ledger := GasLedger.new()
	GasPooling.new().run(w, p, field, sleep, ledger)
	var a := w.gas_quantity(0)
	var b := w.gas_quantity(1)
	var e_a := w.energy[0]
	var e_b := w.energy[1]
	var total := H.total_amount(w, H.AIR)
	var marked := sleep.changed[0]
	sleep.begin_tick()
	field.begin_tick()
	field.refresh_all(w, p)
	var p2 := _body_pressure(field)
	GasPooling.new().run(w, p, field, sleep, ledger)
	var a2 := w.gas_quantity(0)
	var b2 := w.gas_quantity(1)
	var marked_again := sleep.changed[0]
	var ok := (a == ONE and b == ONE and e_a == 1381 and e_b == 1379 and total == 2 * ONE and marked == 1
		and field.tau[0] == 1_046_298 and field.tau[1] == 1_047_815 and p2 == 1_050_097
		and a2 == ONE and b2 == ONE and w.energy[0] == 1381 and w.energy[1] == 1379 and marked_again == 0)
	var msg := ("expected ONE / ONE with energies 1381 / 1379, air total 2 ONE and changed[0] 1 after one run, then "
		+ "taus 1_046_298 / 1_047_815, p 1_050_097, ONE / ONE unchanged and changed[0] 0 after a second tick; got "
		+ "%d / %d, energies %d / %d, total %d, changed[0] %d, then taus %d / %d, p %d, %d / %d, energies %d / %d, "
		+ "changed[0] %d") % [a, b, e_a, e_b, total, marked, field.tau[0], field.tau[1], p2, a2, b2, w.energy[0],
			w.energy[1], marked_again]
	return H.result("pooling_levels_two_cells", ok, msg)


static func _test_hot_cell_holds_less() -> Dictionary:
	## The target is (p * C) >> 20, not p times the room. 2x1 sealed: (1,0)
	## sand ONE / 5 = 209_715 as powder (mass (209_715 * 2_621_440) >> 20 =
	## 524_287, thermal mass (524_287 * 209_715) >> 20 = 104_857) at 586
	## degrees absolute (313 Celsius): energy energy_at(104_857, 586 << 16) =
	## (104_857 * 38_404_096) >> 22 = 960_096, twice e_ambient(104_857) =
	## 480_048, so tau = mul_div(480_048, ONE, 960_096) = 524_288 exactly and
	## C = (room 838_861 * 524_288) >> 20 = 419_430; (0,0) air ONE + 419_430 =
	## 1_468_006 at ambient (mass 1761, thermal mass 422, energy e_ambient(422)
	## = 1931, fine thermal mass 432_831), C ONE. ΣQ 1_468_006 = ΣC, so p =
	## ONE, targets ONE and 419_430, deltas 419_430 and -419_430. (0,0) gives
	## 419_430 (fine thermal mass 123_666) with energy mul_div(1931, 123_666,
	## 432_831) = 551 and keeps 1380; the hot cell takes the whole pool: air
	## 419_430, energy 960_096 + 551 = 960_647, coarse thermal mass 104_857 +
	## 120 = 104_977, temperature_q (960_647 << 22) / 104_977 = 38_382_174
	## (585.67 degrees: the ambient air cooled it a third of a degree).
	## Refreshed, (0,0) has tau mul_div(1378, ONE, 1380) = 1_047_056 and
	## pressure mul_div(ONE, ONE, 1_047_056) = 1_050_098; the hot cell has
	## e_ambient(104_977) = 480_597, tau mul_div(480_597, ONE, 960_647) =
	## 524_586, C (838_861 * 524_586) >> 20 = 419_668 and pressure
	## mul_div(419_430, ONE, 419_668) = 1_047_981; both within PRESSURE_EPS_Q
	## of ONE. Break: use the room in the target (the hot cell takes 652_446).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	var hot := w.idx(1, 0)
	w.add_portion(hot, H.SAND, ONE / 5, POWDER)
	_gas(w, 0, 0, H.AIR, ONE + 419_430)
	w.reset_energy_ambient(p)
	w.energy[hot] = w.energy_at(w.thermal_mass(hot, p), 586 * FixedMath.TEMP_ONE)
	var e_hot_0 := w.energy[hot]
	var field := _refreshed(w, p)
	var c_hot := field.capacity[hot]
	GasPooling.new().run(w, p, field, H.awake(w), GasLedger.new())
	var a := w.gas_quantity(0)
	var b := w.gas_quantity(hot)
	var t := w.temperature_q(hot, p)
	field.refresh_all(w, p)
	var pressure_a := field.pressure(0)
	var pressure_b := field.pressure(hot)
	var ok := (e_hot_0 == 960_096 and c_hot == 419_430 and a == ONE and b == 419_430 and w.energy[0] == 1380
		and w.energy[hot] == 960_647 and t == 38_382_174 and pressure_a == 1_050_098 and pressure_b == 1_047_981
		and absi(pressure_a - ONE) <= EPS and absi(pressure_b - ONE) <= EPS)
	var msg := ("expected the hot cell at energy 960_096 with capacity 419_430 before the run, then ONE / 419_430 with "
		+ "energies 1380 / 960_647, the hot cell at temperature_q 38_382_174 and refreshed pressures 1_050_098 / "
		+ "1_047_981 within PRESSURE_EPS_Q of ONE; got energy %d capacity %d, then %d / %d, energies %d / %d, "
		+ "temperature_q %d, pressures %d / %d") % [
			e_hot_0, c_hot, a, b, w.energy[0], w.energy[hot], t, pressure_a, pressure_b]
	return H.result("pooling_hot_cell_holds_less", ok, msg)


static func _test_composition_and_pool_temperature() -> Dictionary:
	## The pool carries the surplus cell's composition and its energy by
	## thermal mass. 2x1 sealed: (0,0) air ONE + steam ONE at 333 degrees
	## absolute (coarse thermal mass 615, energy energy_at(615, 333 << 16) =
	## 3199, tau mul_div(e_ambient(615) = 2815, ONE, 3199) = 922_707, C
	## 922_707; fine thermal mass 309_165 + 322_048 = 631_213); (1,0) empty (C
	## ONE, energy 0). p = mul_div(2 ONE, ONE, 1_971_283) = 1_115_528; targets
	## (1_115_528 * 922_707) >> 20 = 981_622 and 1_115_528; deltas 1_115_530
	## and -1_115_528 (two quanta of excess from the floors). (0,0) gives (ONE
	## * 1_115_530) / 2 ONE = 557_765 of each portion, slot order air then
	## steam: the air share has fine thermal mass 164_453, energy
	## mul_div(3199, 164_453, 631_213) = 833, after which the cell holds 2366
	## over 144_712 (air 490_811) + 322_048 = 466_760; the steam share has fine
	## thermal mass 171_305, energy mul_div(2366, 171_305, 466_760) = 868;
	## (0,0) keeps 1498. The pool holds air 557_765 + steam 557_765 with
	## energy 1701 and fine thermal mass 164_453 + 171_305 = 335_758; (1,0)
	## takes mul_div(1_115_528, 1_115_530, 1_115_528) = 1_115_530, all of it,
	## with all the energy. After: (0,0) air 490_811 + steam 490_811 at 1498
	## (coarse thermal mass 141 + 147 = 288, temperature_q (1498 << 22) / 288
	## = 21_816_206), (1,0) air 557_765 + steam 557_765 at 1701 (coarse 327,
	## temperature_q 21_818_076), energy total 3199 as before. A second run
	## after refresh_all (taus 922_578 and 922_820, p 1_191_625) moves 33_408
	## of each back; pinned by replay: (0,0) 524_219 + 524_219 at 1599, (1,0)
	## 524_357 + 524_357 at 1600, totals ONE air, ONE steam, energy 3199.
	## Break: take the surplus from the first gas slot only ((1,0) all air),
	## or deliver the pool's matter without its energy ((1,0) at 0).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 0, 0, H.STEAM, ONE)
	w.energy[0] = w.energy_at(w.thermal_mass(0, p), 333 * FixedMath.TEMP_ONE)
	var e0 := H.total_energy(w)
	var field := _refreshed(w, p)
	var p1 := _body_pressure(field)
	GasPooling.new().run(w, p, field, H.awake(w), GasLedger.new())
	var a_air := H.gas_of(w, 0, 0, H.AIR)
	var a_steam := H.gas_of(w, 0, 0, H.STEAM)
	var b_air := H.gas_of(w, 1, 0, H.AIR)
	var b_steam := H.gas_of(w, 1, 0, H.STEAM)
	var e_a := w.energy[0]
	var e_b := w.energy[1]
	var t_a := w.temperature_q(0, p)
	var t_b := w.temperature_q(1, p)
	var e1 := H.total_energy(w)
	field.refresh_all(w, p)
	var p2 := _body_pressure(field)
	GasPooling.new().run(w, p, field, H.awake(w), GasLedger.new())
	var second_ok := (H.gas_of(w, 0, 0, H.AIR) == 524_219 and H.gas_of(w, 0, 0, H.STEAM) == 524_219
		and w.energy[0] == 1599 and H.gas_of(w, 1, 0, H.AIR) == 524_357 and H.gas_of(w, 1, 0, H.STEAM) == 524_357
		and w.energy[1] == 1600 and H.total_amount(w, H.AIR) == ONE and H.total_amount(w, H.STEAM) == ONE
		and H.total_energy(w) == 3199)
	var ok := (e0 == 3199 and p1 == 1_115_528 and a_air == 490_811 and a_steam == 490_811 and b_air == 557_765
		and b_steam == 557_765 and e_a == 1498 and e_b == 1701 and t_a == 21_816_206 and t_b == 21_818_076
		and e1 == e0 and p2 == 1_191_625 and second_ok)
	var msg := ("expected energy 3199 and p 1_115_528, then (0,0) air 490_811 + steam 490_811 at 1498 (temperature_q "
		+ "21_816_206), (1,0) air 557_765 + steam 557_765 at 1701 (21_818_076), energy 3199 conserved, p 1_191_625 "
		+ "for the second run and the pinned second-run state; got energy %d p %d, then air %d + steam %d at %d "
		+ "(%d), air %d + steam %d at %d (%d), energy %d, p %d, second run ok %s: (0,0) %d + %d at %d, (1,0) %d + %d "
		+ "at %d, totals %d / %d / %d") % [
			e0, p1, a_air, a_steam, e_a, t_a, b_air, b_steam, e_b, t_b, e1, p2, str(second_ok),
			H.gas_of(w, 0, 0, H.AIR), H.gas_of(w, 0, 0, H.STEAM), w.energy[0], H.gas_of(w, 1, 0, H.AIR),
			H.gas_of(w, 1, 0, H.STEAM), w.energy[1], H.total_amount(w, H.AIR), H.total_amount(w, H.STEAM),
			H.total_energy(w)]
	return H.result("pooling_composition_and_pool_temperature", ok, msg)


static func _test_sealed_conserves() -> Dictionary:
	## Repeated pooling of a sealed 4x4 body creates and loses nothing and
	## settles: air ONE in every cell, 2 ONE at (0,0), and the corner (3,3)
	## holding steam ONE / 2 alone at 353 degrees absolute (coarse thermal
	## mass 157, energy energy_at(157, 353 << 16) = 865, temperature_q (865 <<
	## 22) / 157 = 23_108_744, tau mul_div(e_ambient(157) = 718, ONE, 865) =
	## 870_378, C 870_378, fine thermal mass 161_024); sixty runs with
	## refresh_all after each. Run 1: ΣQ 17_301_504 over ΣC 16_599_018 gives p
	## 1_092_952; the air cells' target is 1_092_952 and the corner's
	## (1_092_952 * 870_378) >> 20 = 907_212; deltas 1_004_200 at (0,0),
	## -44_376 in the fourteen air cells, -382_924 at the corner (D 1_004_188,
	## twelve under the surplus by the floors). (0,0) gives 1_004_200 (fine
	## thermal mass 296_081 of its 618_331) with mul_div(2760, 296_081,
	## 618_331) = 1321; each air cell takes mul_div(44_376, 1_004_200,
	## 1_004_188) = 44_376 (fine 13_083) with mul_div(pool energy, 13_083, pool
	## thermal mass) = 58, fourteen times; the corner takes mul_div(382_924,
	## 1_004_200, 1_004_188) = 382_928 of the pool's last 382_936, fine 112_903
	## of 112_906, with mul_div(509, 112_903, 112_906) = 508 and ends at 1373
	## (temperature_q 21_568_462, 329.1 degrees: half a cell of steam at 353
	## mixed with air at 293); the pool's 8 quanta return to (0,0) with its
	## last energy quantum: 1_092_960 at 1440. After every run each cell is
	## within its band of its target in the frame the run read; after run 1
	## the worst offset is the 8 returned. Refreshed, the cooler corner has
	## tau 933_255 and sits 61_396 under its target at p 1_088_303, out of its
	## band of 4665, so run 2 triggers although no surplus is out of band: it
	## draws more air, at the givers' energy now, and converges; pinned by
	## replay: p per run [1_092_952, 1_088_303, 1_087_940, 1_087_516,
	## 1_087_092], the corner's air after each run [382_928, 444_341, 449_772,
	## 456_131, 462_504], worst offsets [8, 17, 10, 8, 25], refreshed corner
	## deltas [-61_396, -5421, -6351, -6348, -3504]. After run 5 the corner is
	## 3504 under its target, inside its band of 4776, at energy 1452 and
	## temperature_q 21_073_112 (321.55 degrees): run 6 moves nothing and
	## marks nothing, and fifty-five further runs leave the corner's
	## temperature_q within 65_536 (one degree) of its run-5 reading, equal to
	## the quantum (the fine chain carries every share's energy; the coarse
	## chain cooled it to 188 degrees over the same runs). Air 16 ONE, steam
	## 524_288, energy 22_917 and no negative amount after every run. Break:
	## use a surplus-only trigger (runs 2 to 5 do nothing: the corner stays
	## 61_396 under), drop the return (air 16 ONE - 8 after run 1), or carry
	## energy by the coarse thermal mass (the corner cools by 148 degrees).
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	for cell in range(w.cell_count):
		w.add_portion(cell, H.AIR, ONE, GAS)
	_gas(w, 0, 0, H.AIR, ONE)
	var corner := w.idx(3, 3)
	w.amount[corner * CellWorld.SLOTS] = 0
	w.compact(corner)
	_gas(w, 3, 3, H.STEAM, ONE / 2)
	w.reset_energy_ambient(p)
	w.energy[corner] = w.energy_at(w.thermal_mass(corner, p), 353 * FixedMath.TEMP_ONE)
	var e0 := H.total_energy(w)
	var t_start := w.temperature_q(corner, p)
	var field := _refreshed(w, p)
	var c_corner := field.capacity[corner]
	var conserved := true
	var in_band := true
	var ps := PackedInt64Array()
	var corner_air := PackedInt64Array()
	var worst := PackedInt64Array()
	var refreshed := PackedInt64Array()
	var first_zero := 0
	var first_zero_energy := 0
	var first_corner_energy := 0
	var first_corner_t := 0
	var first_sleep := 0
	var t_five := 0
	var e_five := 0
	for run in range(60):
		var p_body := _body_pressure(field)
		var sleep := H.awake(w)
		GasPooling.new().run(w, p, field, sleep, GasLedger.new())
		in_band = in_band and _in_band(w, field, p_body)
		if run < 5:
			ps.append(p_body)
			corner_air.append(H.gas_of(w, 3, 3, H.AIR))
			worst.append(_worst_offset(w, field, p_body))
		if run == 0:
			first_zero = w.gas_quantity(0)
			first_zero_energy = w.energy[0]
			first_corner_energy = w.energy[corner]
			first_corner_t = w.temperature_q(corner, p)
		if run == 4:
			t_five = w.temperature_q(corner, p)
			e_five = w.energy[corner]
		if first_sleep == 0 and sleep.changed[0] == 0:
			first_sleep = run + 1
		field.refresh_all(w, p)
		if run < 5:
			refreshed.append(field.quantity[corner] - _target(field, _body_pressure(field), corner))
		conserved = (conserved and H.total_amount(w, H.AIR) == 16 * ONE and H.total_amount(w, H.STEAM) == ONE / 2
			and H.total_energy(w) == e0 and _no_negative(w))
	var t_end := w.temperature_q(corner, p)
	var ok := (e0 == 22_917 and t_start == 23_108_744 and c_corner == 870_378 and conserved and in_band
		and first_zero == 1_092_960 and first_zero_energy == 1440 and first_corner_energy == 1373
		and first_corner_t == 21_568_462
		and ps == PackedInt64Array([1_092_952, 1_088_303, 1_087_940, 1_087_516, 1_087_092])
		and corner_air == PackedInt64Array([382_928, 444_341, 449_772, 456_131, 462_504])
		and worst == PackedInt64Array([8, 17, 10, 8, 25])
		and refreshed == PackedInt64Array([-61_396, -5421, -6351, -6348, -3504])
		and first_sleep == 6 and e_five == 1452 and t_five == 21_073_112 and t_end == 21_073_112
		and absi(t_end - t_five) <= 65_536 and H.gas_of(w, 3, 3, H.AIR) == 462_504)
	var msg := ("expected energy 22_917, the corner at temperature_q 23_108_744 with capacity 870_378, air 16 ONE, "
		+ "steam ONE / 2, energy and no negative amount after every run, every cell in band in each run's frame, "
		+ "(0,0) 1_092_960 at 1440 and the corner at 1373 (temperature_q 21_568_462) after run 1, p per run "
		+ "[1_092_952, 1_088_303, 1_087_940, 1_087_516, 1_087_092], corner air [382_928, 444_341, 449_772, 456_131, "
		+ "462_504], worst offsets [8, 17, 10, 8, 25], refreshed corner deltas [-61_396, -5421, -6351, -6348, "
		+ "-3504], the first run marking nothing 6, the corner at 1452 and temperature_q 21_073_112 after run 5 and "
		+ "21_073_112 after run 60, within 65_536, its air 462_504; got energy %d, corner %d with capacity %d, "
		+ "conserved %s, in band %s, (0,0) %d at %d, corner %d (%d), p %s, corner air %s, worst %s, refreshed %s, "
		+ "first sleep %d, corner %d and %d after run 5, %d after run 60, air %d") % [
			e0, t_start, c_corner, str(conserved), str(in_band), first_zero, first_zero_energy, first_corner_energy,
			first_corner_t, str(ps), str(corner_air), str(worst), str(refreshed), first_sleep, e_five, t_five, t_end,
			H.gas_of(w, 3, 3, H.AIR)]
	return H.result("pooling_sealed_conserves", ok, msg)


static func _test_sky_surplus_exits_through_top() -> Dictionary:
	## A sky body's surplus displaces the top layer. 1x4 column: (0,0) sky
	## holding air ONE (the boundary, not a member); (0,1), (0,2) air ONE at
	## 1378; (0,3) air ONE + steam ONE (coarse thermal mass 615, energy 2815,
	## fine 631_213). p = ONE: only (0,3) is above target, by ONE, so it gives
	## (ONE * ONE) / 2 ONE = 524_288 of each portion: the air share (fine
	## 154_582) carries mul_div(2815, 154_582, 631_213) = 689, leaving 2126
	## over 154_582 + 322_048 = 476_630; the steam share (fine 161_024)
	## carries mul_div(2126, 161_024, 476_630) = 718; (0,3) keeps 1408 and the
	## pool holds 1407 over 315_606. Nothing is below target, so the pool goes
	## out through the body's one sky-adjacent cell, (0,1), whose share is
	## mul_div(ONE, ONE, ONE) = ONE: it gives min(ONE, its quantity ONE) of
	## its own mix, air ONE with all its energy 1378 (fine 309_165 is all of
	## it), to the sky (left[AIR] ONE, energy_left 1378) and takes the pool
	## whole, air 524_288 + steam 524_288 at 1407. (0,2) is untouched at air
	## ONE (count 1, 1378), nothing entered, the steam total stays ONE, no
	## steam is in the ledger, and the energy before, 6949, equals the energy
	## after plus the energy left. Break: discard the pool (steam total
	## 524_288), or skip the removal from the exit cell ((0,1) at 2 ONE).
	var w := CellWorld.new(1, 4)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorld.MASK_SKY
	for y in range(4):
		_gas(w, 0, y, H.AIR, ONE)
	_gas(w, 0, 3, H.STEAM, ONE)
	var field := _field(w, p)
	var e0 := H.total_energy(w)
	var ledger := GasLedger.new()
	GasPooling.new().run(w, p, field, H.awake(w), ledger)
	var top := w.idx(0, 1)
	var mid := w.idx(0, 2)
	var bottom := w.idx(0, 3)
	var left_air: int = ledger.left.get(H.AIR, 0)
	var steam_total := H.total_amount(w, H.STEAM)
	var ok := (e0 == 6949 and H.gas_of(w, 0, 3, H.AIR) == 524_288 and H.gas_of(w, 0, 3, H.STEAM) == 524_288
		and w.energy[bottom] == 1408 and H.gas_of(w, 0, 2, H.AIR) == ONE and w.count[mid] == 1 and w.energy[mid] == 1378
		and H.gas_of(w, 0, 1, H.AIR) == 524_288 and H.gas_of(w, 0, 1, H.STEAM) == 524_288 and w.energy[top] == 1407
		and left_air == ONE and not ledger.left.has(H.STEAM) and ledger.energy_left == 1378
		and ledger.entered.is_empty() and ledger.energy_entered == 0 and steam_total == ONE
		and H.total_energy(w) + ledger.energy_left == e0)
	var msg := ("expected energy 6949 before, (0,3) air 524_288 + steam 524_288 at 1408, (0,2) air ONE count 1 at 1378, "
		+ "(0,1) air 524_288 + steam 524_288 at 1407, left[AIR] ONE with energy 1378 and no steam, nothing entered, "
		+ "steam total ONE, energy after plus left equal to before; got %d, (0,3) air %d + steam %d at %d, (0,2) air "
		+ "%d count %d at %d, (0,1) air %d + steam %d at %d, left[AIR] %d energy %d steam listed %s, entered %s "
		+ "energy %d, steam total %d, energy after plus left %d") % [
			e0, H.gas_of(w, 0, 3, H.AIR), H.gas_of(w, 0, 3, H.STEAM), w.energy[bottom], H.gas_of(w, 0, 2, H.AIR),
			w.count[mid], w.energy[mid], H.gas_of(w, 0, 1, H.AIR), H.gas_of(w, 0, 1, H.STEAM), w.energy[top], left_air,
			ledger.energy_left, str(ledger.left.has(H.STEAM)), str(ledger.entered), ledger.energy_entered, steam_total,
			H.total_energy(w) + ledger.energy_left]
	return H.result("pooling_sky_surplus_exits_through_top", ok, msg)


static func _test_sky_deficit_draws_ambient() -> Dictionary:
	## A sky body fills what its pool cannot with ambient air from outside.
	## 1x3 column: (0,0) sky with air ONE; (0,1) air ONE; (0,2) air 419_430
	## (two fifths: coarse thermal mass 120, energy e_ambient(120) = 549). p =
	## ONE: no cell is above target and (0,2) is 629_146 below; the pool has
	## nothing, so it takes the whole rest as ambient air through
	## add_with_energy with ambient_energy_of(629_146, air), the fine
	## proportion of a full cell's creation energy: fine thermal mass (629_146
	## * 1258 * 251_658) >> 30 = 185_499, energy mul_div(1378, 185_499,
	## 309_165) = 826. (0,2) ends at air ONE with energy 549 + 826 = 1375
	## (three quanta under e_ambient(301): the two floors), entered[AIR]
	## 629_146 with energy_entered 826, nothing left, chunk 0 marked. With
	## (0,2) empty instead it gains one air portion of ONE (count 1) at
	## ambient_energy_of(ONE, air) = 1378, exactly a cell created at ambient,
	## entered[AIR] ONE with 1378. Break: fill deficits from the pool only
	## ((0,2) stays at 419_430), or book the entering energy from the fine
	## mass and the temperature directly (829 and 1382).
	var w := CellWorld.new(1, 3)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorld.MASK_SKY
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 0, 1, H.AIR, ONE)
	_gas(w, 0, 2, H.AIR, 419_430)
	var field := _field(w, p)
	var low := w.idx(0, 2)
	var e_low_0 := w.energy[low]
	var ledger := GasLedger.new()
	var sleep := H.awake(w)
	GasPooling.new().run(w, p, field, sleep, ledger)
	var filled := H.gas_of(w, 0, 2, H.AIR)
	var e_low := w.energy[low]
	var entered_air: int = ledger.entered.get(H.AIR, 0)
	var w2 := CellWorld.new(1, 3)
	w2.mask[w2.idx(0, 0)] = CellWorld.MASK_SKY
	_gas(w2, 0, 0, H.AIR, ONE)
	_gas(w2, 0, 1, H.AIR, ONE)
	var field2 := _field(w2, p)
	var ledger2 := GasLedger.new()
	GasPooling.new().run(w2, p, field2, H.awake(w2), ledger2)
	var empty_filled := H.gas_of(w2, 0, 2, H.AIR)
	var entered_air2: int = ledger2.entered.get(H.AIR, 0)
	var ok := (e_low_0 == 549 and filled == ONE and e_low == 1375 and entered_air == 629_146
		and ledger.energy_entered == 826 and ledger.left.is_empty() and ledger.energy_left == 0 and sleep.changed[0] == 1
		and empty_filled == ONE and w2.count[low] == 1 and w2.energy[low] == 1378 and entered_air2 == ONE
		and ledger2.energy_entered == 1378)
	var msg := ("expected (0,2) from energy 549 to air ONE at 1375, entered[AIR] 629_146 with energy 826, nothing "
		+ "left, chunk 0 marked; an empty (0,2) gaining air ONE (count 1) at 1378 with entered[AIR] ONE and energy "
		+ "1378; got energy %d then air %d at %d, entered[AIR] %d energy %d, left %s energy %d, changed[0] %d; empty "
		+ "case air %d count %d at %d, entered[AIR] %d energy %d") % [
			e_low_0, filled, e_low, entered_air, ledger.energy_entered, str(ledger.left), ledger.energy_left,
			sleep.changed[0], empty_filled, w2.count[low], w2.energy[low], entered_air2, ledger2.energy_entered]
	return H.result("pooling_sky_deficit_draws_ambient", ok, msg)


static func _test_sky_pinned_through_sleeping_cells() -> Dictionary:
	## A body is pooled whole as soon as one of its cells sits in an active
	## chunk, so a surplus at a sleeping body's active end still sees the sky
	## through the sleeping cells. 1x16 column: (0,0) sky; air ONE in rows 1
	## to 14 and air 2 ONE at (0,15) (energy 2760, fine thermal mass 618_331);
	## chunk 0 (rows 0 to 7) asleep, chunk 1 (rows 8 to 15) active. p = ONE:
	## (0,15) gives ONE with mul_div(2760, 309_165, 618_331) = 1379 into the
	## pool and keeps 1381; nothing is below target; the exit cell (0,1) gives
	## its own air ONE with 1378 to the sky (left[AIR] ONE, energy_left 1378)
	## and takes the pool's air ONE with 1379. (0,15) ends at ONE, rows 2 to
	## 14 stay ONE at 1378, (0,1) is ONE again at 1379; chunk 1 is marked by
	## the surplus cell and chunk 0 by the exit cell, which swapped a full
	## unit. Break: pool only the cells of active chunks (P read from the
	## active half is 9 / 8 and (0,15) ends at 1_179_648, the ledger empty).
	var w := CellWorld.new(1, 16)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorld.MASK_SKY
	for y in range(1, 16):
		_gas(w, 0, y, H.AIR, ONE)
	_gas(w, 0, 15, H.AIR, ONE)
	var field := _field(w, p)
	var sleep := H.half_awake(w, 0, 1)
	var ledger := GasLedger.new()
	GasPooling.new().run(w, p, field, sleep, ledger)
	var bottom := w.idx(0, 15)
	var top := w.idx(0, 1)
	var left_air: int = ledger.left.get(H.AIR, 0)
	var middle_ok := true
	for y in range(2, 15):
		var cell := w.idx(0, y)
		middle_ok = middle_ok and w.gas_quantity(cell) == ONE and w.energy[cell] == 1378
	var ok := (w.gas_quantity(bottom) == ONE and w.energy[bottom] == 1381 and left_air == ONE
		and ledger.energy_left == 1378 and middle_ok and w.gas_quantity(top) == ONE and w.energy[top] == 1379
		and sleep.changed[1] == 1 and sleep.changed[0] == 1)
	var msg := ("expected (0,15) ONE at 1381, left[AIR] ONE with energy 1378, rows 2..14 unchanged at ONE and 1378, "
		+ "(0,1) ONE at 1379, changed [1, 1]; got (0,15) %d at %d, left[AIR] %d energy %d, rows 2..14 unchanged %s, "
		+ "(0,1) %d at %d, changed [%d, %d]") % [
			w.gas_quantity(bottom), w.energy[bottom], left_air, ledger.energy_left, str(middle_ok),
			w.gas_quantity(top), w.energy[top], sleep.changed[0], sleep.changed[1]]
	return H.result("pooling_sky_pinned_through_sleeping_cells", ok, msg)


static func _test_inactive_body_untouched() -> Dictionary:
	## A body with no cell in an active chunk is left alone. 16x1 row, two
	## chunks, a wall at (8,0) splitting two sealed bodies: air 2 ONE at (0,0)
	## and nothing in (1..7,0); air 2 ONE at (9,0) and nothing in (10..15,0);
	## chunk 0 active, chunk 1 asleep. The left body: p = mul_div(2 ONE, ONE,
	## 8 ONE) = 262_144, (0,0) 1_835_008 above target and the seven others
	## 262_144 below (D 1_835_008, the surplus exactly); (0,0) gives 1_835_008
	## (fine thermal mass 541_040 of its 618_331) with mul_div(2760, 541_040,
	## 618_331) = 2415 and keeps 345; each deficit cell takes mul_div(262_144,
	## 1_835_008, 1_835_008) = 262_144 (fine 77_291) with the pool's share of
	## its energy, in order 344, 345, 345, 345, 345, 345 and the rest 346 (the
	## last share's thermal mass is the pool's whole): cells 0 to 7 at
	## 262_144, energies [345, 344, 345, 345, 345, 345, 345, 346]. The right
	## body keeps 2 ONE at (9,0) at 2760 and its six empty cells. Break: flag
	## every body ((9,0) at mul_div(2 ONE, ONE, 7 ONE) = 299_593).
	var w := CellWorld.new(16, 1)
	var p := H.make_props()
	w.mask[w.idx(8, 0)] = CellWorld.MASK_WALL
	_gas(w, 0, 0, H.AIR, 2 * ONE)
	_gas(w, 9, 0, H.AIR, 2 * ONE)
	var field := _field(w, p)
	GasPooling.new().run(w, p, field, H.half_awake(w, 1, 0), GasLedger.new())
	var left_ok := true
	var left_energy := PackedInt64Array()
	for x in range(8):
		left_ok = left_ok and w.gas_quantity(w.idx(x, 0)) == 262_144
		left_energy.append(w.energy[w.idx(x, 0)])
	left_ok = left_ok and left_energy == PackedInt64Array([345, 344, 345, 345, 345, 345, 345, 346])
	var right_ok := w.gas_quantity(w.idx(9, 0)) == 2 * ONE and w.energy[w.idx(9, 0)] == 2760
	for x in range(10, 16):
		right_ok = right_ok and w.count[w.idx(x, 0)] == 0
	var msg := ("expected cells 0..7 at 262_144 with energies [345, 344, 345, 345, 345, 345, 345, 346] and (9,0) "
		+ "still 2 ONE at 2760 beside six empty cells; got (0,0) %d, (7,0) %d, energies %s, left level %s, (9,0) %d "
		+ "at %d, right untouched %s") % [
			w.gas_quantity(0), w.gas_quantity(7), str(left_energy), str(left_ok), w.gas_quantity(w.idx(9, 0)),
			w.energy[w.idx(9, 0)], str(right_ok)]
	return H.result("pooling_inactive_body_untouched", left_ok and right_ok, msg)


static func _test_floor_and_marks() -> Dictionary:
	## A body is levelled only when some cell has |Q - (p * C) >> 20| > (EPS *
	## C) >> 20; when levelled, every cell with a non-zero delta gives or
	## takes (no MOVE_EPS, R3); every cell whose quantity or energy changed
	## is marked, whatever its band (the Task 10 ruling of 2026-10-27, so a
	## trace delivered into a sleeping chunk wakes it, P5; the band stays the
	## trigger, gas design 9.1 rule 2 in quanta). 2x1 sealed air ONE | ONE +
	## 8000: p = (2 ONE + 8000) / 2 = ONE + 4000, deltas -4000 and 4000 inside
	## the band of 5242, so nothing moves and chunk 0 is not marked. Air ONE
	## | ONE + 12_000 (the second cell: coarse thermal mass 305, energy 1396,
	## fine 312_703): p = ONE + 6000, deltas ∓6000, out of band: (1,0) gives
	## 6000 (fine 1769) with mul_div(1396, 1769, 312_703) = 7, (0,0) takes it
	## all: both at 1_054_576, energies 1385 / 1389, chunk 0 marked. 16x1
	## sealed (two chunks): (0,0) air ONE + 20_976 (coarse 307, energy 1405,
	## fine 315_350), the other fifteen ONE: p = ONE + 20_976 / 16 =
	## 1_049_887, (0,0) 19_665 above target (out of band) and every other
	## cell 1311 below (inside the band, but with a non-zero delta it takes
	## part): D 19_665 = the surplus. (0,0) gives 19_665 (fine 5798) with
	## mul_div(1405, 5798, 315_350) = 25; each deficit takes mul_div(1311,
	## 19_665, 19_665) = 1311 (fine 386) with its floored share of what the
	## pool still holds, 1 for cells 1 to 6, 2 for cells 7 to 14 and the last
	## 3 for cell 15 (the coarse chain floored every share to no energy and
	## returned the 25 to (0,0)): every cell at 1_049_887, energies 1380 at
	## (0,0), 1379 in cells 1 to 6, 1380 in cells 7 to 14 and 1381 in cell 15,
	## total 16 ONE + 20_976 and energy 22_075, both chunks marked: chunk 0 by
	## the surplus cell and chunk 1 (cells 8 to 15) by its deficits, each
	## receiving 1311, under the band. Break: level a body inside the band
	## (the first case moves), let only the cells out of band take part (the
	## row: no deficit cell, nothing moves), mark only above the band
	## (changed[1] 0), or deliver energy by quantity (cell 1 gets 1 and cell
	## 15 1 as well).
	var p := H.make_props()
	var w := CellWorld.new(2, 1)
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 1, 0, H.AIR, ONE + 8000)
	var field := _field(w, p)
	var sleep := H.awake(w)
	GasPooling.new().run(w, p, field, sleep, GasLedger.new())
	var still_ok := w.gas_quantity(0) == ONE and w.gas_quantity(1) == ONE + 8000 and sleep.changed[0] == 0
	var still := "%d / %d, changed[0] %d" % [w.gas_quantity(0), w.gas_quantity(1), sleep.changed[0]]
	var w2 := CellWorld.new(2, 1)
	_gas(w2, 0, 0, H.AIR, ONE)
	_gas(w2, 1, 0, H.AIR, ONE + 12_000)
	var field2 := _field(w2, p)
	var sleep2 := H.awake(w2)
	GasPooling.new().run(w2, p, field2, sleep2, GasLedger.new())
	var moved_ok := (w2.gas_quantity(0) == 1_054_576 and w2.gas_quantity(1) == 1_054_576 and w2.energy[0] == 1385
		and w2.energy[1] == 1389 and sleep2.changed[0] == 1)
	var moved := "%d / %d, energies %d / %d, changed[0] %d" % [
		w2.gas_quantity(0), w2.gas_quantity(1), w2.energy[0], w2.energy[1], sleep2.changed[0]]
	var w3 := CellWorld.new(16, 1)
	_gas(w3, 0, 0, H.AIR, ONE + 20_976)
	for x in range(1, 16):
		_gas(w3, x, 0, H.AIR, ONE)
	var field3 := _field(w3, p)
	var e3 := H.total_energy(w3)
	var sleep3 := H.awake(w3)
	GasPooling.new().run(w3, p, field3, sleep3, GasLedger.new())
	var expected_e := PackedInt64Array([1380, 1379, 1379, 1379, 1379, 1379, 1379, 1380, 1380, 1380, 1380, 1380, 1380,
		1380, 1380, 1381])
	var level_ok := w3.energy == expected_e
	for cell in range(16):
		level_ok = level_ok and w3.gas_quantity(cell) == 1_049_887
	var total := H.total_amount(w3, H.AIR)
	var row_ok := (level_ok and total == 16 * ONE + 20_976 and H.total_energy(w3) == e3 and e3 == 22_075
		and sleep3.changed[0] == 1 and sleep3.changed[1] == 1)
	var row := "(0,0) %d, (15,0) %d, energies %s, level %s, total %d, energy %d of %d, changed [%d, %d]" % [
		w3.gas_quantity(0), w3.gas_quantity(15), str(w3.energy), str(level_ok), total, H.total_energy(w3), e3,
		sleep3.changed[0], sleep3.changed[1]]
	var msg := ("expected ONE / ONE + 8000 unchanged with changed[0] 0; 1_054_576 / 1_054_576 with energies 1385 / "
		+ "1389 and changed[0] 1; the 16x1 row level at 1_049_887 with energies %s, total 16 ONE + 20_976, energy "
		+ "22_075 conserved and changed [1, 1]; got %s; %s; %s") % [str(expected_e), still, moved, row]
	return H.result("pooling_floor_and_marks", still_ok and moved_ok and row_ok, msg)


static func _test_full_cell_overflow() -> Dictionary:
	## A deficit cell with no slot for the pool's substances counts an
	## overflow and is skipped; the pool goes on to the next deficit cell.
	## 3x1 sealed: (0,0) air 3 ONE (coarse thermal mass 905, energy 4143, fine
	## 927_497); (1,0) six body portions of iron ONE / 100 = 10_485 (owners
	## OWNER_BODY_BASE + k), room ONE - 62_910 = 985_666, no gas, at ambient
	## (C 985_666); (2,0) empty (C ONE). p = mul_div(3 ONE, ONE, 3_082_818) =
	## 1_069_973; targets 1_069_973, (1_069_973 * 985_666) >> 20 = 1_005_779
	## and 1_069_973; deltas 2_075_755, -1_005_779 and -1_069_973. (1,0)
	## cannot take air (overflow 1) and is dropped, so D is (2,0)'s 1_069_973
	## alone; (0,0) gives 2_075_755 (fine 612_022) with mul_div(4143, 612_022,
	## 927_497) = 2733 and keeps 1410; (2,0) takes mul_div(1_069_973,
	## 2_075_755, 1_069_973) = 2_075_755, the whole pool, with 2733. After:
	## (0,0) 1_069_973 at 1410, (1,0) six portions and no gas, (2,0) 2_075_755
	## at 2733, overflow_count 1, air total 3 ONE. Break: add to (1,0) anyway
	## (the amount vanishes), or stop at the first ineligible cell ((2,0)
	## empty).
	var w := CellWorld.new(3, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 3 * ONE)
	var full := w.idx(1, 0)
	for k in range(CellWorld.SLOTS):
		w.add_portion(full, H.IRON, ONE / 100, BODY + k)
	var field := _field(w, p)
	var p_body := _body_pressure(field)
	GasPooling.new().run(w, p, field, H.awake(w), GasLedger.new())
	var a := w.gas_quantity(0)
	var c := w.gas_quantity(w.idx(2, 0))
	var total := H.total_amount(w, H.AIR)
	var ok := (p_body == 1_069_973 and w.overflow_count == 1 and w.count[full] == 6 and w.gas_quantity(full) == 0
		and a == 1_069_973 and w.energy[0] == 1410 and c == 2_075_755 and w.energy[w.idx(2, 0)] == 2733
		and total == 3 * ONE)
	var msg := ("expected p 1_069_973, overflow_count 1, the full cell with count 6 and gas 0, (0,0) 1_069_973 at "
		+ "1410, (2,0) 2_075_755 at 2733, air total 3 ONE; got p %d, overflow_count %d, count %d gas %d, %d at %d, "
		+ "%d at %d, total %d") % [
			p_body, w.overflow_count, w.count[full], w.gas_quantity(full), a, w.energy[0], c, w.energy[w.idx(2, 0)],
			total]
	return H.result("pooling_full_cell_overflow", ok, msg)


static func _test_trace_is_not_smeared_to_dust() -> Dictionary:
	## There is no dust (R3): a trace moves in whole quanta when its floored
	## share reaches one and is conserved exactly. 16x1 sealed: (0,0) air 2
	## ONE + steam 10 quanta (energy 2760, fine thermal mass 618_331 + 3 =
	## 618_334), the other fifteen air ONE. ΣQ 17 ONE + 10 over 16 ONE gives
	## p = 1_114_112 (the ten quanta fall to the floor), (0,0) 983_050 above
	## target and every other cell 65_536 below (D 983_040). (0,0) gives air
	## (2 ONE * 983_050) / (2 ONE + 10) = 983_045 (fine 289_844) with
	## mul_div(2760, 289_844, 618_334) = 1293 and steam (10 * 983_050) / (2 ONE
	## + 10) = 4 (fine 1) with mul_div(1467, 1, 328_490) = 0; the pool holds
	## air 983_045 + steam 4, 983_049 in all, with 1293 over 289_845. Each
	## deficit cell takes mul_div(65_536, 983_049, 983_040) = 65_536 of the
	## pool mix, per substance mul_div(give, held, pool_left): the steam share
	## floors to 0 while the pool holds more than 4 * 65_536, so cells 1 to 12
	## receive air 65_535 and no steam (the first: 65_536 * 983_045 /
	## 983_049); cell 13 finds air 196_625 + steam 4 and takes steam 1 (1.33)
	## and air 65_534; cell 14 (131_091 + 3) steam 1 and air 65_534; cell 15
	## (65_557 + 2) steam 1 and air 65_534; each delivery's fine thermal mass
	## 19_322 carries 86 for cells 1 to 13 and 87 for 14 and 15; the pool's
	## air 23 (fine 6) and steam 1 return to (0,0) with its last energy
	## quantum. After: steam [7, 0 x 12, 1, 1, 1] (total 10), air (0,0)
	## 1_114_130, cells 1 to 12 1_114_111, cells 13 to 15 1_114_110 (total 17
	## ONE), energies [1468, 1464 x 13, 1465, 1465] (total 2760 + 15 * 1378 =
	## 23_430), both chunks marked (every deficit received 65_535 > 5242).
	## Break: drop a share that floors to zero (steam total 6), or hand the
	## trace whole to the last cell (cell 15 steam 4).
	var w := CellWorld.new(16, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2 * ONE)
	_gas(w, 0, 0, H.STEAM, 10)
	for x in range(1, 16):
		_gas(w, x, 0, H.AIR, ONE)
	var field := _field(w, p)
	var p_body := _body_pressure(field)
	var sleep := H.awake(w)
	GasPooling.new().run(w, p, field, sleep, GasLedger.new())
	var steam := PackedInt64Array()
	var air := PackedInt64Array()
	for cell in range(16):
		steam.append(H.gas_of(w, cell, 0, H.STEAM))
		air.append(H.gas_of(w, cell, 0, H.AIR))
	var expected_steam := PackedInt64Array([7, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1])
	var expected_air := PackedInt64Array([1_114_130, 1_114_111, 1_114_111, 1_114_111, 1_114_111, 1_114_111, 1_114_111,
		1_114_111, 1_114_111, 1_114_111, 1_114_111, 1_114_111, 1_114_111, 1_114_110, 1_114_110, 1_114_110])
	var expected_energy := PackedInt64Array([1468, 1464, 1464, 1464, 1464, 1464, 1464, 1464, 1464, 1464, 1464, 1464,
		1464, 1464, 1465, 1465])
	var ok := (p_body == 1_114_112 and steam == expected_steam and air == expected_air and w.energy == expected_energy
		and H.total_amount(w, H.STEAM) == 10 and H.total_amount(w, H.AIR) == 17 * ONE and H.total_energy(w) == 23_430
		and sleep.changed[0] == 1 and sleep.changed[1] == 1)
	var msg := ("expected p 1_114_112, steam %s, air %s, energies %s, steam total 10, air 17 ONE, energy 23_430, "
		+ "changed [1, 1]; got p %d, steam %s, air %s, energies %s, steam total %d, air %d, energy %d, changed "
		+ "[%d, %d]") % [
			str(expected_steam), str(expected_air), str(expected_energy), p_body, str(steam), str(air), str(w.energy),
			H.total_amount(w, H.STEAM), H.total_amount(w, H.AIR), H.total_energy(w), sleep.changed[0],
			sleep.changed[1]]
	return H.result("pooling_trace_is_not_smeared_to_dust", ok, msg)


static func _test_sky_exits_split_by_capacity() -> Dictionary:
	## A sky body's leftover surplus is shared among its sky-adjacent cells by
	## capacity, mul_div(leftover, C_e, C_exit) each with no "last takes the
	## rest", each giving at most what it holds of its own mix to the sky,
	## so a surplus larger than the top layer's content stays there at raised
	## pressure and leaves over the following ticks. 2x3: row 0 two sky cells
	## with air ONE; (0,1) air ONE (C ONE, 1378); (1,1) sand ONE / 4 (coarse
	## thermal mass 131_071, fine 134_217_600) + air 786_432 (coarse 226, fine
	## 231_874): room 786_432, C 786_432, energy e_ambient(131_297) = 601_094;
	## (0,2) air 4 ONE (coarse 1207, energy 5525, fine 1_236_663); (1,2) air
	## ONE. p = ONE: (0,2) gives 3 ONE (fine 927_497) with mul_div(5525,
	## 927_497, 1_236_663) = 4143 and keeps 1382; nothing is in deficit;
	## C_exit = 1_835_008. (0,1) takes mul_div(3 ONE, ONE, 1_835_008) =
	## 1_797_558 and first gives min(1_797_558, ONE) = ONE, its whole air with
	## 1378, to the sky; the delivered 1_797_558 has fine thermal mass
	## 529_998, so it carries mul_div(4143, 529_998, 927_497) = 2367: air
	## 1_797_558 at 2367, one quantum over e_ambient(517) = 2366, so refreshed
	## it has tau 1_048_133 and pressure 1_798_317. (1,1) takes mul_div(3 ONE,
	## 786_432, 1_835_008) = 1_348_169 of the pool's 1_348_170 and first gives
	## its whole air 786_432 with mul_div(601_094, 231_874, 134_449_474) =
	## 1036; the delivery's fine thermal mass 397_498 of the pool's 397_499
	## carries mul_div(1776, 397_498, 397_499) = 1775: air 1_348_169 at
	## 601_094 - 1036 + 1775 = 601_833; refreshed, tau 1_048_579, C 786_434
	## and pressure mul_div(1_348_169, ONE, 786_434) = 1_797_554. The pool's
	## last quantum of air is booked as left with its last energy quantum:
	## left[AIR] 1_835_009 with energy_left 1378 + 1036 + 1 = 2415, nothing
	## entered, (0,2) ONE at 1382 and (1,2) ONE at 1378, energy before,
	## 612_131, equal to after plus left. A second run after refresh_all pools
	## the exits' surplus 749_425 + 561_735 and the 3035 that (0,2)'s kept
	## energy reads as surplus (tau 1_045_541) and pushes it out the same way;
	## pinned by replay: (0,1) 1_048_133 at 1379, (1,1) air 786_434 at
	## 601_092, (0,2) 1_045_541 at 1379, left[AIR] 1_314_195 with energy 1732,
	## the air in the world plus both lefts 9_175_040 and the energy likewise
	## 612_131. Break: split the pool equally among the exits ((0,1) at
	## 1_572_864), or drop the cap at what an exit cell holds ((0,1) gives
	## 1_797_558 of ONE: a negative amount).
	var w := CellWorld.new(2, 3)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorld.MASK_SKY
	w.mask[w.idx(1, 0)] = CellWorld.MASK_SKY
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 1, 0, H.AIR, ONE)
	_gas(w, 0, 1, H.AIR, ONE)
	w.add_portion(w.idx(1, 1), H.SAND, ONE / 4, POWDER)
	_gas(w, 1, 1, H.AIR, 3 * ONE / 4)
	_gas(w, 0, 2, H.AIR, 4 * ONE)
	_gas(w, 1, 2, H.AIR, ONE)
	var field := _field(w, p)
	var e0 := H.total_energy(w)
	var top_left := w.idx(0, 1)
	var top_right := w.idx(1, 1)
	var e_sand_0 := w.energy[top_right]
	var ledger := GasLedger.new()
	var pooling := GasPooling.new()
	pooling.run(w, p, field, H.awake(w), ledger)
	var first_a := w.gas_quantity(top_left)
	var first_b := w.gas_quantity(top_right)
	var first_e_a := w.energy[top_left]
	var first_e_b := w.energy[top_right]
	var left_1: int = ledger.left.get(H.AIR, 0)
	var energy_1 := ledger.energy_left
	var entered_1 := ledger.entered.size()
	var below_1 := (w.gas_quantity(w.idx(0, 2)) == ONE and w.energy[w.idx(0, 2)] == 1382
		and w.gas_quantity(w.idx(1, 2)) == ONE and w.energy[w.idx(1, 2)] == 1378)
	var books_1 := H.total_energy(w) + ledger.energy_left
	field.refresh_all(w, p)
	var p_a := field.pressure(top_left)
	var p_b := field.pressure(top_right)
	var ledger_2 := GasLedger.new()
	pooling.run(w, p, field, H.awake(w), ledger_2)
	var left_2: int = ledger_2.left.get(H.AIR, 0)
	var second_ok := (w.gas_quantity(top_left) == 1_048_133 and w.energy[top_left] == 1379
		and w.gas_quantity(top_right) == 786_434 and w.energy[top_right] == 601_092
		and w.gas_quantity(w.idx(0, 2)) == 1_045_541 and w.energy[w.idx(0, 2)] == 1379 and left_2 == 1_314_195
		and ledger_2.energy_left == 1732 and H.total_amount(w, H.AIR) + left_1 + left_2 == 9_175_040
		and H.total_energy(w) + energy_1 + ledger_2.energy_left == e0)
	var ok := (e0 == 612_131 and e_sand_0 == 601_094 and first_a == 1_797_558 and first_b == 1_348_169
		and first_e_a == 2367 and first_e_b == 601_833 and p_a == 1_798_317 and p_b == 1_797_554 and left_1 == 1_835_009
		and energy_1 == 2415 and entered_1 == 0 and below_1 and books_1 == e0 and second_ok)
	var msg := ("expected energy 612_131 with the sand cell at 601_094, then after run 1 (0,1) 1_797_558 at 2367 and "
		+ "(1,1) 1_348_169 at 601_833, pressures 1_798_317 / 1_797_554, left[AIR] 1_835_009 with energy 2415, nothing "
		+ "entered, the row below ONE at 1382 and ONE at 1378, energy after plus left equal to before, and the "
		+ "pinned second run; got energy %d sand cell %d, then %d at %d and %d at %d, pressures %d / %d, left[AIR] "
		+ "%d energy %d, %d entered, below %s, books %d, second run ok %s: (0,1) %d at %d, (1,1) %d at %d, (0,2) %d "
		+ "at %d, left[AIR] %d energy %d, air books %d, energy books %d") % [
			e0, e_sand_0, first_a, first_e_a, first_b, first_e_b, p_a, p_b, left_1, energy_1, entered_1, str(below_1),
			books_1, str(second_ok), w.gas_quantity(top_left), w.energy[top_left], w.gas_quantity(top_right),
			w.energy[top_right], w.gas_quantity(w.idx(0, 2)), w.energy[w.idx(0, 2)], left_2, ledger_2.energy_left,
			H.total_amount(w, H.AIR) + left_1 + left_2, H.total_energy(w) + energy_1 + ledger_2.energy_left]
	return H.result("pooling_sky_exits_split_by_capacity", ok, msg)


static func _test_sealed_no_eligible_deficit_keeps_surplus() -> Dictionary:
	## A sealed body whose every deficit cell lacks a slot for the pool moves
	## nothing: the overflow is counted, the surplus stays in its cell and
	## nothing is marked, each run again (one count per ineligible deficit
	## cell per run). 2x1 sealed: (0,0) air 3 ONE at 4143; (1,0) six body
	## portions of iron ONE / 100 (owners OWNER_BODY_BASE + k), room 985_666,
	## no gas and no free slot. p = mul_div(3 ONE, ONE, 2_034_242) =
	## 1_621_505 puts (0,0) far above target and (1,0) as far below, out of
	## band, but (1,0) cannot take air: after two runs with refresh_all
	## between, (0,0) still holds 3 ONE at 4143, (1,0) its six portions and
	## no gas, overflow_count 1 then 2, air total 3 ONE and chunk 0 unmarked.
	## Break: pour the surplus into the pool before the slot check (the pool
	## has no cell to land in).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 3 * ONE)
	var full := w.idx(1, 0)
	for k in range(CellWorld.SLOTS):
		w.add_portion(full, H.IRON, ONE / 100, BODY + k)
	var field := _field(w, p)
	var p_body := _body_pressure(field)
	var sleep := H.awake(w)
	var pooling := GasPooling.new()
	pooling.run(w, p, field, sleep, GasLedger.new())
	var after_one := w.overflow_count
	field.refresh_all(w, p)
	pooling.run(w, p, field, sleep, GasLedger.new())
	var a := w.gas_quantity(0)
	var total := H.total_amount(w, H.AIR)
	var ok := (p_body == 1_621_505 and a == 3 * ONE and w.energy[0] == 4143 and w.count[full] == CellWorld.SLOTS
		and w.gas_quantity(full) == 0 and after_one == 1 and w.overflow_count == 2 and total == 3 * ONE
		and sleep.changed[0] == 0)
	var msg := ("expected p 1_621_505, (0,0) at exactly 3 ONE and 4143, the full cell with six portions and no gas, "
		+ "overflow_count 1 then 2, air total 3 ONE and changed[0] 0; got p %d, (0,0) %d at %d, count %d gas %d, "
		+ "overflow %d then %d, total %d, changed[0] %d") % [
			p_body, a, w.energy[0], w.count[full], w.gas_quantity(full), after_one, w.overflow_count, total,
			sleep.changed[0]]
	return H.result("pooling_sealed_no_eligible_deficit_keeps_surplus", ok, msg)


static func _test_sky_trace_leaves_in_remainder() -> Dictionary:
	## A trace whose floored share is 0 for every exit cell stays in the pool
	## and leaves the world with the pool's remainder, booked as left: the
	## integer rule in place of the float's "the last exit cell takes the
	## rest" (R1's pool rule, _discard_pool for a sky body). 2x3: row 0 two
	## sky cells with air ONE; (0,1) and (1,1) air ONE, the exits (C ONE
	## each, C_exit 2 ONE); (0,2) air 2 ONE + steam 3 (energy 2760, fine
	## thermal mass 618_331: three quanta of steam have none); (1,2) air ONE.
	## p = ONE: (0,2) is 1_048_579 above target and gives air (2 ONE *
	## 1_048_579) / 2_097_155 = 1_048_577 (fine 309_166) with mul_div(2760,
	## 309_166, 618_331) = 1380 and steam (3 * 1_048_579) / 2_097_155 = 1
	## (fine 0) with no energy, keeping air 1_048_575 + steam 2 at 1380; the
	## pool holds 1_048_578 with 1380 over 309_166. Each exit's share is
	## mul_div(1_048_578, ONE, 2 ONE) = 524_289. (0,1) gives 524_289 of its
	## air (fine 154_583) to the sky with mul_div(1378, 154_583, 309_165) =
	## 689 and takes air mul_div(524_289, 1_048_577, 1_048_578) = 524_288 and
	## steam mul_div(524_289, 1, 1_048_578) = 0, fine 154_582, with
	## mul_div(1380, 154_582, 309_166) = 689: air 1_048_575 at 1378, no
	## steam. (1,1) gives 524_289 with 689 and takes air mul_div(524_289,
	## 524_289, 524_290) = 524_288 and steam 0, fine 154_582 of the pool's
	## 154_583, with mul_div(691, 154_582, 154_583) = 690: air 1_048_575 at
	## 1379. The pool's air 1 and steam 1 (fine thermal mass 0) are booked as
	## left with its last energy quantum: left[AIR] 1_048_579, left[STEAM] 1,
	## energy_left 689 + 689 + 1 = 1379; steam in the world 2 plus left 1 is
	## 3, air in the world 6_291_453 plus left is 7 ONE, energy before 9650
	## equals after plus left, (0,1) has count 1. Break: hand the trace to
	## the last exit cell ((1,1) steam 1, no steam left), or skip the discard
	## (a quantum of steam lost).
	var w := CellWorld.new(2, 3)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorld.MASK_SKY
	w.mask[w.idx(1, 0)] = CellWorld.MASK_SKY
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 1, 0, H.AIR, ONE)
	_gas(w, 0, 1, H.AIR, ONE)
	_gas(w, 1, 1, H.AIR, ONE)
	_gas(w, 0, 2, H.AIR, 2 * ONE)
	_gas(w, 0, 2, H.STEAM, 3)
	_gas(w, 1, 2, H.AIR, ONE)
	var field := _field(w, p)
	var e0 := H.total_energy(w)
	var ledger := GasLedger.new()
	GasPooling.new().run(w, p, field, H.awake(w), ledger)
	var first := w.idx(0, 1)
	var last := w.idx(1, 1)
	var source := w.idx(0, 2)
	var left_air: int = ledger.left.get(H.AIR, 0)
	var left_steam: int = ledger.left.get(H.STEAM, 0)
	var steam_world := H.total_amount(w, H.STEAM)
	var air_books := H.total_amount(w, H.AIR) + left_air
	var ok := (e0 == 9650 and H.gas_of(w, 0, 1, H.STEAM) == 0 and w.count[first] == 1
		and H.gas_of(w, 0, 1, H.AIR) == 1_048_575 and w.energy[first] == 1378 and H.gas_of(w, 1, 1, H.STEAM) == 0
		and H.gas_of(w, 1, 1, H.AIR) == 1_048_575 and w.energy[last] == 1379 and H.gas_of(w, 0, 2, H.STEAM) == 2
		and H.gas_of(w, 0, 2, H.AIR) == 1_048_575 and w.energy[source] == 1380 and left_air == 1_048_579
		and left_steam == 1 and ledger.energy_left == 1379 and steam_world + left_steam == 3 and air_books == 7 * ONE
		and H.total_energy(w) + ledger.energy_left == e0)
	var msg := ("expected energy 9650 before, (0,1) air 1_048_575 at 1378 with no steam (count 1), (1,1) air 1_048_575 "
		+ "at 1379 with no steam, (0,2) air 1_048_575 + steam 2 at 1380, left[AIR] 1_048_579, left[STEAM] 1, "
		+ "energy_left 1379, steam in the world plus left 3, air books 7 ONE, energy after plus left equal to "
		+ "before; got %d, (0,1) air %d steam %d count %d at %d, (1,1) air %d steam %d at %d, (0,2) air %d steam %d "
		+ "at %d, left[AIR] %d, left[STEAM] %d, energy_left %d, steam books %d, air books %d, energy books %d") % [
			e0, H.gas_of(w, 0, 1, H.AIR), H.gas_of(w, 0, 1, H.STEAM), w.count[first], w.energy[first],
			H.gas_of(w, 1, 1, H.AIR), H.gas_of(w, 1, 1, H.STEAM), w.energy[last], H.gas_of(w, 0, 2, H.AIR),
			H.gas_of(w, 0, 2, H.STEAM), w.energy[source], left_air, left_steam, ledger.energy_left,
			steam_world + left_steam, air_books, H.total_energy(w) + ledger.energy_left]
	return H.result("pooling_sky_trace_leaves_in_remainder", ok, msg)


static func _test_sky_deficit_takes_pool_first() -> Dictionary:
	## A sky body's deficit cell draws from the pool first and ambient air for
	## the rest of its deficit. 1x4: (0,0) sky with air ONE; (0,1) air ONE;
	## (0,2) air 419_430 (energy 549); (0,3) air ONE + steam ONE / 5 = 209_715
	## (coarse thermal mass 363, energy 1661; fine 309_165 + 64_409 =
	## 373_574). p = ONE: (0,3) is 209_715 above target and gives air (ONE *
	## 209_715) / 1_258_291 = 174_762 (fine 51_527) with mul_div(1661, 51_527,
	## 373_574) = 229, then over 1432 and 322_047 steam (209_715 * 209_715) /
	## 1_258_291 = 34_952 (fine 10_734) with mul_div(1432, 10_734, 322_047) =
	## 47, keeping 1385; the pool holds 209_714 with 276 over 62_261. (0,2) is
	## 629_146 below and takes min(629_146, 209_714), the whole pool, with
	## 276, then the rest 629_146 - 209_714 = 419_432 as ambient air (fine
	## thermal mass 123_666, ambient_energy_of mul_div(1378, 123_666, 309_165)
	## = 551): air 419_430 + 174_762 + 419_432 = 1_013_624 + steam 34_952,
	## exactly ONE of gas, at 549 + 276 + 551 = 1376; entered[AIR] 419_432
	## with energy_entered 551, nothing left,
	## (0,1) untouched at air ONE (count 1), (0,3) air 873_814 + steam 174_763
	## (one quantum over its target: the floors' remainder stays, R1) at
	## 1385, steam total 209_715, energy before, 4966, equal to after minus
	## entered. Break: fill deficits with ambient air alone ((0,2) air ONE
	## and no steam, (0,1) holding steam, entered[AIR] 629_146).
	var w := CellWorld.new(1, 4)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorld.MASK_SKY
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 0, 1, H.AIR, ONE)
	_gas(w, 0, 2, H.AIR, 419_430)
	_gas(w, 0, 3, H.AIR, ONE)
	_gas(w, 0, 3, H.STEAM, ONE / 5)
	var field := _field(w, p)
	var e0 := H.total_energy(w)
	var ledger := GasLedger.new()
	GasPooling.new().run(w, p, field, H.awake(w), ledger)
	var top := w.idx(0, 1)
	var low := w.idx(0, 2)
	var bottom := w.idx(0, 3)
	var entered_air: int = ledger.entered.get(H.AIR, 0)
	var ok := (e0 == 4966 and H.gas_of(w, 0, 2, H.AIR) == 1_013_624 and H.gas_of(w, 0, 2, H.STEAM) == 34_952
		and w.gas_quantity(low) == ONE and w.energy[low] == 1376 and entered_air == 419_432
		and ledger.energy_entered == 551 and ledger.left.is_empty() and ledger.energy_left == 0
		and H.gas_of(w, 0, 1, H.AIR) == ONE and w.count[top] == 1 and H.gas_of(w, 0, 3, H.AIR) == 873_814
		and H.gas_of(w, 0, 3, H.STEAM) == 174_763 and w.energy[bottom] == 1385 and H.total_amount(w, H.STEAM) == ONE / 5
		and H.total_energy(w) - ledger.energy_entered == e0)
	var msg := ("expected energy 4966 before, (0,2) air 1_013_624 + steam 34_952 (ONE of gas) at 1376, entered[AIR] "
		+ "419_432 with energy 551, nothing left, (0,1) air ONE with count 1, (0,3) air 873_814 + steam 174_763 at "
		+ "1385, steam total ONE / 5, energy after minus entered equal to before; got %d, (0,2) air %d + steam %d "
		+ "(%d) at %d, entered[AIR] %d energy %d, left %s energy %d, (0,1) air %d count %d, (0,3) air %d + steam %d "
		+ "at %d, steam total %d, energy books %d") % [
			e0, H.gas_of(w, 0, 2, H.AIR), H.gas_of(w, 0, 2, H.STEAM), w.gas_quantity(low), w.energy[low], entered_air,
			ledger.energy_entered, str(ledger.left), ledger.energy_left, H.gas_of(w, 0, 1, H.AIR), w.count[top],
			H.gas_of(w, 0, 3, H.AIR), H.gas_of(w, 0, 3, H.STEAM), w.energy[bottom], H.total_amount(w, H.STEAM),
			H.total_energy(w) - ledger.energy_entered]
	return H.result("pooling_sky_deficit_takes_pool_first", ok, msg)


static func _exit_overflow_case(full_x: int) -> Dictionary:
	## 2x3: row 0 two sky cells with air ONE; row 1 the exits, air ONE in one
	## and, at x = full_x, five body portions of iron ONE / 100 = 10_485
	## (OWNER_BODY_BASE + k) plus air 996_151, its room, a free cell at
	## pressure exactly ONE with its six slots full (energy 209_064); (0,2)
	## air ONE + steam ONE (energy 2815); (1,2) air ONE. One run; returns the
	## world, the ledger, the energy before and the indices of the full and
	## the open exit cell.
	var w := CellWorld.new(2, 3)
	var p := H.make_props()
	for x in range(2):
		w.mask[w.idx(x, 0)] = CellWorld.MASK_SKY
		_gas(w, x, 0, H.AIR, ONE)
	var full := w.idx(full_x, 1)
	for k in range(CellWorld.SLOTS - 1):
		w.add_portion(full, H.IRON, ONE / 100, BODY + k)
	_gas(w, full_x, 1, H.AIR, w.room(full))
	_gas(w, 1 - full_x, 1, H.AIR, ONE)
	_gas(w, 0, 2, H.AIR, ONE)
	_gas(w, 0, 2, H.STEAM, ONE)
	_gas(w, 1, 2, H.AIR, ONE)
	var field := _field(w, p)
	var e0 := H.total_energy(w)
	var ledger := GasLedger.new()
	GasPooling.new().run(w, p, field, H.awake(w), ledger)
	return {"world": w, "ledger": ledger, "energy": e0, "full": full, "open": w.idx(1 - full_x, 1)}


static func _test_full_exit_cell_overflows() -> Dictionary:
	## An exit cell with no slot for a pool substance counts an overflow and
	## hands its share to the next exit cell; what no exit cell takes is
	## booked as left with its energy. The surplus cell (0,2) gives 524_288 of
	## each portion with 689 and 718 (as in the top-exit test): the pool holds
	## ONE with 1407 over fine thermal mass 315_606; C_exit = 996_151 + ONE =
	## 2_044_727. With the full cell first, (0,1): its share mul_div(ONE,
	## 996_151, 2_044_727) = 510_845 is refused (overflow 1) and carried;
	## (1,1), the other exit, takes min(mul_div(ONE, ONE, 2_044_727) = 537_730
	## + 510_845, ONE) = 1_048_575: it gives 1_048_575 of its air ONE to the
	## sky with all its energy 1378 (fine thermal mass 309_165 is the cell's),
	## keeping one quantum, and takes mul_div(1_048_575, 524_288, ONE) =
	## 524_287 of each, fine 315_605 of the pool's 315_606, with
	## mul_div(1407, 315_605, 315_606) = 1406; the pool's air 1 and steam 1
	## (fine thermal mass 0) are booked as left with its last energy quantum:
	## the full cell untouched at air 996_151 (count 6, no steam, 209_064),
	## the open cell air 524_288 + steam 524_287 at 1406, left[AIR] ONE,
	## left[STEAM] 1, energy_left 1379, steam in the world 1_048_575 plus left
	## 1 is ONE. With the full cell last, (1,1): (0,1) takes its share
	## 537_730, giving 537_730 of its air (fine 158_546) to the sky with
	## mul_div(1378, 158_546, 309_165) = 706 and receiving mul_div(537_730,
	## 524_288, ONE) = 268_865 of each (fine 79_275 + 82_574 = 161_849) with
	## mul_div(1407, 161_849, 315_606) = 721: air 779_711 + steam 268_865 at
	## 1393; the full cell refuses the remainder 510_845 (overflow 1) and the
	## pool's air 255_423 (fine 75_311) + steam 255_423 (fine 78_450) are
	## booked as left with the pool's 686 shared by thermal mass,
	## mul_div(686, 75_311, 153_761) = 335 for the air and the rest 351 for
	## the steam: left[AIR] 793_153, left[STEAM] 255_423, energy_left 706 +
	## 335 + 351 = 1392, the steam in the world 793_153 plus the steam left
	## ONE; the energy before, 217_391, equals after plus left in both cases.
	## Break: skip the slot check on the exit path (the first case's full
	## cell gives 510_845 of its air before the failed delivery), or drop the
	## discard (the second case's left[STEAM] 0: 255_423 of steam vanishes).
	var first := _exit_overflow_case(0)
	var w1: CellWorld = first["world"]
	var l1: GasLedger = first["ledger"]
	var full_1: int = first["full"]
	var open_1: int = first["open"]
	var left_air_1: int = l1.left.get(H.AIR, 0)
	var left_steam_1: int = l1.left.get(H.STEAM, 0)
	var first_ok := (w1.overflow_count == 1 and H.gas_of(w1, 0, 1, H.AIR) == 996_151
		and w1.count[full_1] == CellWorld.SLOTS and H.gas_of(w1, 0, 1, H.STEAM) == 0 and w1.energy[full_1] == 209_064
		and H.gas_of(w1, 1, 1, H.AIR) == 524_288 and H.gas_of(w1, 1, 1, H.STEAM) == 524_287
		and w1.energy[open_1] == 1406 and left_air_1 == ONE and left_steam_1 == 1 and l1.energy_left == 1379
		and H.total_amount(w1, H.STEAM) + left_steam_1 == ONE
		and int(first["energy"]) == 217_391 and H.total_energy(w1) + l1.energy_left == 217_391)
	var first_text := ("overflow %d, full cell air %d steam %d count %d at %d, open cell air %d + steam %d at %d, "
		+ "left[AIR] %d, left[STEAM] %d, energy_left %d, steam books %d, energy before %d books %d") % [
			w1.overflow_count, H.gas_of(w1, 0, 1, H.AIR), H.gas_of(w1, 0, 1, H.STEAM), w1.count[full_1],
			w1.energy[full_1], H.gas_of(w1, 1, 1, H.AIR), H.gas_of(w1, 1, 1, H.STEAM), w1.energy[open_1], left_air_1,
			left_steam_1, l1.energy_left, H.total_amount(w1, H.STEAM) + left_steam_1, int(first["energy"]),
			H.total_energy(w1) + l1.energy_left]
	var second := _exit_overflow_case(1)
	var w2: CellWorld = second["world"]
	var l2: GasLedger = second["ledger"]
	var full_2: int = second["full"]
	var open_2: int = second["open"]
	var left_air_2: int = l2.left.get(H.AIR, 0)
	var left_steam_2: int = l2.left.get(H.STEAM, 0)
	var steam_world_2 := H.total_amount(w2, H.STEAM)
	var second_ok := (w2.overflow_count == 1 and H.gas_of(w2, 1, 1, H.AIR) == 996_151
		and w2.count[full_2] == CellWorld.SLOTS and w2.energy[full_2] == 209_064
		and H.gas_of(w2, 0, 1, H.AIR) == 779_711 and H.gas_of(w2, 0, 1, H.STEAM) == 268_865
		and w2.energy[open_2] == 1393 and left_air_2 == 793_153 and left_steam_2 == 255_423 and l2.energy_left == 1392
		and steam_world_2 == 793_153 and steam_world_2 + left_steam_2 == ONE
		and H.total_energy(w2) + l2.energy_left == 217_391)
	var second_text := ("overflow %d, full cell air %d count %d at %d, open cell air %d + steam %d at %d, left[AIR] %d, "
		+ "left[STEAM] %d, energy_left %d, steam in the world %d, energy books %d") % [
			w2.overflow_count, H.gas_of(w2, 1, 1, H.AIR), w2.count[full_2], w2.energy[full_2],
			H.gas_of(w2, 0, 1, H.AIR), H.gas_of(w2, 0, 1, H.STEAM), w2.energy[open_2], left_air_2, left_steam_2,
			l2.energy_left, steam_world_2, H.total_energy(w2) + l2.energy_left]
	var msg := ("expected full first: overflow 1, the full cell at air 996_151 with six slots, no steam and 209_064, "
		+ "the open cell air 524_288 + steam 524_287 at 1406, left[AIR] ONE, left[STEAM] 1, energy_left 1379, steam "
		+ "books ONE, energy 217_391 before and after plus left; full last: overflow 1, the full cell at 996_151, the "
		+ "open cell air 779_711 + steam 268_865 at 1393, left[AIR] 793_153, left[STEAM] 255_423, energy_left 1392, "
		+ "steam in the world 793_153; got full first: %s; full last: %s") % [first_text, second_text]
	return H.result("pooling_full_exit_cell_overflows", first_ok and second_ok, msg)


static func _test_sealed_conserves_exactly() -> Dictionary:
	## R1's pool rule with the floors: a sealed body of 5 cells with air
	## quantities (3_000_001, 1_000_000, 1_000_000, 1_000_000, 1_000_000) at
	## capacity ONE each (at ambient: (0,0) coarse thermal mass 863, energy
	## 3950, fine 884_530; the others coarse 287, energy 1313, fine 294_843;
	## total 9202). p = mul_div(7_000_001, ONE, 5_242_880) = floor(1_400_000.2)
	## = 1_400_000; targets (1_400_000 * ONE) >> 20 = 1_400_000 each; the
	## surplus cell gives 1_600_001 (fine 471_749) with mul_div(3950, 471_749,
	## 884_530) = 2106 and keeps 1844; the four deficits of 400_000 sum to
	## 1_600_000 and each deficit cell takes mul_div(400_000, 1_600_001,
	## 1_600_000) = floor(400_000.25) = 400_000 (fine 117_937) with the pool's
	## share of its energy: mul_div(2106, 117_937, 471_749) = 526, then
	## mul_div(1580, 117_937, 353_812) = 526 (the pool's 1_200_001 has fine
	## thermal mass 353_812), mul_div(1054, 117_937, 235_875) = 526, and the
	## last 528, its thermal mass being the pool's; the pool's leftover 1
	## returns to the surplus cell with no energy (none is left), which ends
	## at 1_400_001: quantities [1_400_001, 1_400_000 x 4], energies [1844,
	## 1839, 1839, 1839, 1841], total quantity 7_000_001 and energy 9202
	## before and after, chunk 0 marked. Break: let the last deficit cell
	## take the rest ((4,0) at 1_400_001), or drop the leftover (total
	## 7_000_000).
	var w := CellWorld.new(5, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 3_000_001)
	for x in range(1, 5):
		_gas(w, x, 0, H.AIR, 1_000_000)
	var field := _field(w, p)
	var e0 := H.total_energy(w)
	var p_body := _body_pressure(field)
	var target := _target(field, p_body, 0)
	var sleep := H.awake(w)
	GasPooling.new().run(w, p, field, sleep, GasLedger.new())
	var q := _quantities(w)
	var expected_q := PackedInt64Array([1_400_001, 1_400_000, 1_400_000, 1_400_000, 1_400_000])
	var expected_e := PackedInt64Array([1844, 1839, 1839, 1839, 1841])
	var ok := (e0 == 9202 and p_body == 1_400_000 and target == 1_400_000 and q == expected_q and w.energy == expected_e
		and H.total_amount(w, H.AIR) == 7_000_001 and H.total_energy(w) == e0 and sleep.changed[0] == 1)
	var msg := ("expected energy 9202, p 1_400_000, target 1_400_000, quantities %s, energies %s, total 7_000_001, "
		+ "energy conserved, changed[0] 1; got energy %d, p %d, target %d, quantities %s, energies %s, total %d, "
		+ "energy %d, changed[0] %d") % [
			str(expected_q), str(expected_e), e0, p_body, target, str(q), str(w.energy), H.total_amount(w, H.AIR),
			H.total_energy(w), sleep.changed[0]]
	return H.result("pooling_sealed_conserves_exactly", ok, msg)


static func _test_remainder_to_lowest_giver() -> Dictionary:
	## The pool's remainder returns to the lowest-index surplus cell (R1's
	## pool rule). 16x1 sealed, air ONE in every cell at ambient, then cell 3
	## + 10_000 (1_058_576: coarse thermal mass 304, energy 1391, fine
	## 312_114), cell 9 + 10_001 (the same readings), cells 5 and 12 - 10_000
	## (1_038_576: coarse 299, energy 1368); two deficit cells, because a
	## single deficit cell takes mul_div(c, moved, c) = moved and leaves
	## nothing (the brief's one-deficit anchor cannot leave a remainder). ΣQ
	## 16 ONE + 1 gives p = ONE; deltas 10_000, 10_001, -10_000, -10_000 and 0
	## elsewhere; D 20_000 against 20_001 moved. Cell 3 gives 10_000 (fine
	## 2948) with mul_div(1391, 2948, 312_114) = 13 and cell 9 gives 10_001
	## (fine 2948) with 13: the pool holds 20_001 with 26 over fine thermal
	## mass 5897. Cell 5 takes mul_div(10_000, 20_001, 20_000) =
	## floor(10_000.5) = 10_000 (fine 2948) with mul_div(26, 2948, 5897) = 12;
	## cell 12 takes 10_000 with the rest 14 (its fine thermal mass 2948 is
	## the pool's); the leftover 1 lands in cell 3 with no energy (none is
	## left): quantities ONE + 1 at cell 3 and ONE everywhere else, energies
	## 1378 at cells 3 and 9, 1380 at cell 5, 1382 at cell 12, 1378 elsewhere,
	## total 16 ONE + 1, energy 22_054 before and after, both chunks marked
	## (10_000 > 5242 given and received in each). Break: give the remainder
	## to the last deficit cell (cell 12 at ONE + 1), or to the highest-index
	## giver (cell 9).
	var w := CellWorld.new(16, 1)
	var p := H.make_props()
	for x in range(16):
		_gas(w, x, 0, H.AIR, ONE)
	_gas(w, 3, 0, H.AIR, 10_000)
	_gas(w, 9, 0, H.AIR, 10_001)
	w.amount[5 * CellWorld.SLOTS] -= 10_000
	w.amount[12 * CellWorld.SLOTS] -= 10_000
	var field := _field(w, p)
	var e0 := H.total_energy(w)
	var p_body := _body_pressure(field)
	var sleep := H.awake(w)
	GasPooling.new().run(w, p, field, sleep, GasLedger.new())
	var q := _quantities(w)
	var expected_q := PackedInt64Array()
	var expected_e := PackedInt64Array()
	for cell in range(16):
		expected_q.append(ONE + 1 if cell == 3 else ONE)
		var e := 1378
		if cell == 5:
			e = 1380
		elif cell == 12:
			e = 1382
		expected_e.append(e)
	var ok := (e0 == 22_054 and p_body == ONE and q == expected_q and w.energy == expected_e
		and H.total_amount(w, H.AIR) == 16 * ONE + 1 and H.total_energy(w) == e0 and sleep.changed[0] == 1
		and sleep.changed[1] == 1)
	var msg := ("expected energy 22_054, p ONE, quantities %s, energies %s, total 16 ONE + 1, energy conserved, "
		+ "changed [1, 1]; got energy %d, p %d, quantities %s, energies %s, total %d, energy %d, changed [%d, %d]") % [
			str(expected_q), str(expected_e), e0, p_body, str(q), str(w.energy), H.total_amount(w, H.AIR),
			H.total_energy(w), sleep.changed[0], sleep.changed[1]]
	return H.result("pooling_remainder_to_lowest_giver", ok, msg)


static func _test_take_all_without_mass_returns_energy() -> Dictionary:
	## The energy guard of _return_remainder is reached (the final review's
	## fixture, 2026-11-01): a take-all delivery that finds the pool's fine
	## thermal mass 0 carries no energy, and the quantum left goes to the
	## lowest-index giver. 3x1 sealed, air at ambient: cell 0 ONE + 50_003
	## (1_098_579: mass 1317, coarse 316, energy e_ambient(316) =
	## floor(316 * 293 / 64) = 1446, fine (1_098_579 * 316_585_764) >> 30 =
	## 323_908), cell 1 ONE - 50_000 (998_576: mass 1198, coarse 287,
	## energy 1313), cell 2 ONE - 3 (1_048_573: mass 1257, coarse 301,
	## energy 1378); every tau and capacity ONE, ΣQ 3 ONE, p = ONE, deltas
	## 50_003, -50_000, -3, the first past the band 5242. Cell 0 gives
	## mul_div(1_098_579, 50_003, 1_098_579) = 50_003 with fine 14_743 and
	## energy mul_div(1446, 14_743, 323_908) = 65, keeping 1381; D = 50_003
	## = moved. Cell 1 takes mul_div(50_000, 50_003, 50_003) = 50_000, fine
	## 14_742, with mul_div(65, 14_742, 14_743) = 64: 1377. Cell 2 takes the
	## 3 left (mul_div(3, 50_003, 50_003) = 3, the pool's whole holding):
	## the pool's fine thermal mass is (3 * 316_585_764) >> 30 = 0, so the
	## share carries nothing and cell 2 stays at 1378 while the pool keeps
	## the quantum with no matter; the return loop finds the pool empty and
	## the guard books the quantum to cell 0: 1382. Quantities ONE each,
	## energies 1382, 1377, 1378, total 4137 before and after, air 3 ONE,
	## the chunk marked. Break: drop the guard (total 4136), or give the
	## leftover energy to the last deficit cell (cell 2 at 1379).
	var w := CellWorld.new(3, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, ONE + 50_003)
	_gas(w, 1, 0, H.AIR, ONE - 50_000)
	_gas(w, 2, 0, H.AIR, ONE - 3)
	var field := _field(w, p)
	var e_before := w.energy.duplicate()
	var e0 := H.total_energy(w)
	var p_body := _body_pressure(field)
	var sleep := H.awake(w)
	GasPooling.new().run(w, p, field, sleep, GasLedger.new())
	var q := _quantities(w)
	var ok := (e_before == PackedInt64Array([1446, 1313, 1378]) and e0 == 4137 and p_body == ONE
		and q == PackedInt64Array([ONE, ONE, ONE]) and w.energy == PackedInt64Array([1382, 1377, 1378])
		and H.total_amount(w, H.AIR) == 3 * ONE and H.total_energy(w) == 4137 and sleep.changed[0] == 1)
	var msg := ("expected energies 1446, 1313, 1378 before (4137), p ONE, quantities ONE each after with energies "
		+ "1382, 1377, 1378, air 3 ONE, energy 4137, chunk marked; got %s before (%d), p %d, quantities %s, energies "
		+ "%s, air %d, energy %d, changed[0] %d") % [
			str(e_before), e0, p_body, str(q), str(w.energy), H.total_amount(w, H.AIR), H.total_energy(w),
			sleep.changed[0]]
	return H.result("pooling_take_all_without_mass_returns_energy", ok, msg)


static func _test_return_fallback_chain() -> Dictionary:
	## R1's pool rule when the lowest-index giver has no slot for a pool
	## substance: that substance goes on to the next giver, nothing is
	## dropped and the pool ends empty of matter and energy. 16x1 sealed, air
	## ONE in every cell at ambient, then cell 0 holding five body portions of
	## iron ONE / 100 = 10_485 (owners OWNER_BODY_BASE + k, room 996_151) and
	## air 996_151 + 30_000, its six slots full (energy 209_105, fine thermal
	## mass 46_775_953); cell 9 air ONE + 20_000 + steam 40_000 (energy 1455,
	## fine 327_347); cells 4 and 12 air ONE - 45_000 (energy 1318, fine
	## 295_897). ΣQ = ΣC, so p = ONE; deltas 30_000 at cell 0 (beyond its band
	## (5242 * 996_151) >> 20 = 4979), 60_000 at cell 9, -45_000 at cells 4
	## and 12, 0 elsewhere; the pool's substances are air then steam. Cell 0
	## gives 30_000 (fine 8845) with mul_div(209_105, 8845, 46_775_953) = 39;
	## cell 9 gives air mul_div(1_068_576, 60_000, 1_108_576) = 57_835 (fine
	## 17_052) with mul_div(1455, 17_052, 327_347) = 75 and steam
	## mul_div(40_000, 60_000, 1_108_576) = 2164 (fine 664) with mul_div(1380,
	## 664, 310_295) = 2, keeping air 1_010_741 + steam 37_836 at 1378 (R1: a
	## quantum of its 60_000 stays); the pool holds air 87_835 + steam 2164,
	## 89_999 against D 90_000, with 116 over fine thermal mass 26_561. Cell
	## 4 takes mul_div(45_000, 89_999, 90_000) = 44_999: air mul_div(44_999,
	## 87_835, 89_999) = 43_917 and steam mul_div(44_999, 2164, 89_999) =
	## 1081, 44_998 in all (fine 13_280) with mul_div(116, 13_280, 26_561) =
	## 57; cell 12 takes 44_999 of the pool's 45_001 (air 43_918 + steam
	## 1083): air mul_div(44_999, 43_918, 45_001) = 43_916 and steam
	## mul_div(44_999, 1083, 45_001) = 1082, 44_998 (fine 13_280, the pool's)
	## with the remaining 59. The pool's remainder is air 2 + steam 1 with no
	## energy: cell 0, the lowest-index giver, takes the air (it holds air)
	## but has no slot for the steam (overflow 1), which goes on to cell 9,
	## the next giver, which holds steam. After: cell 0 air 996_153, count 6,
	## no steam, energy 209_066; cell 9 air 1_010_741 + steam 37_837 at 1378;
	## cell 4 air 1_047_493 + steam 1081 at 1375; cell 12 air 1_047_492 +
	## steam 1082 at 1377; air 16_684_791, steam 40_000 and energy 229_732
	## before and after; the pool's matter and energy 0; both chunks marked;
	## touched [0, 9, 4, 12]. Break: drop a refused substance (steam total
	## 39_999), stop the return at the lowest-index giver (the same), or add
	## the refused steam to cell 0 regardless (a seventh portion).
	var w := CellWorld.new(16, 1)
	var p := H.make_props()
	for x in range(16):
		_gas(w, x, 0, H.AIR, ONE)
	w.amount[0] = 0
	w.compact(0)
	for k in range(CellWorld.SLOTS - 1):
		w.add_portion(0, H.IRON, ONE / 100, BODY + k)
	var room0 := w.room(0)
	_gas(w, 0, 0, H.AIR, room0 + 30_000)
	_gas(w, 9, 0, H.AIR, 20_000)
	_gas(w, 9, 0, H.STEAM, 40_000)
	w.amount[4 * CellWorld.SLOTS] -= 45_000
	w.amount[12 * CellWorld.SLOTS] -= 45_000
	var field := _field(w, p)
	var e0 := H.total_energy(w)
	var air0 := H.total_amount(w, H.AIR)
	var e_zero_0 := w.energy[0]
	var e_nine_0 := w.energy[9]
	var p_body := _body_pressure(field)
	var sleep := H.awake(w)
	var pooling := GasPooling.new()
	pooling.run(w, p, field, sleep, GasLedger.new())
	var ok := (room0 == 996_151 and field.capacity[0] == 996_151 and e0 == 229_732 and air0 == 16_684_791
		and e_zero_0 == 209_105 and e_nine_0 == 1455 and p_body == ONE
		and H.gas_of(w, 0, 0, H.AIR) == 996_153 and w.count[0] == CellWorld.SLOTS and H.gas_of(w, 0, 0, H.STEAM) == 0
		and w.energy[0] == 209_066 and H.gas_of(w, 9, 0, H.AIR) == 1_010_741 and H.gas_of(w, 9, 0, H.STEAM) == 37_837
		and w.energy[9] == 1378 and H.gas_of(w, 4, 0, H.AIR) == 1_047_493 and H.gas_of(w, 4, 0, H.STEAM) == 1081
		and w.energy[4] == 1375 and H.gas_of(w, 12, 0, H.AIR) == 1_047_492 and H.gas_of(w, 12, 0, H.STEAM) == 1082
		and w.energy[12] == 1377 and H.total_amount(w, H.AIR) == air0 and H.total_amount(w, H.STEAM) == 40_000
		and H.total_energy(w) == e0 and w.overflow_count == 1 and pooling._pool_energy == 0
		and pooling._pool_total() == 0 and sleep.changed[0] == 1 and sleep.changed[1] == 1
		and field.touched == PackedInt32Array([0, 9, 4, 12]))
	var msg := ("expected room 996_151 and capacity 996_151 for cell 0 at 209_105, cell 9 at 1455, energy 229_732, air "
		+ "16_684_791, p ONE; after: cell 0 air 996_153 (count 6, no steam) at 209_066, cell 9 air 1_010_741 + steam "
		+ "37_837 at 1378, cell 4 air 1_047_493 + steam 1081 at 1375, cell 12 air 1_047_492 + steam 1082 at 1377, air "
		+ "and energy conserved, steam 40_000, overflow 1, the pool empty with energy 0, changed [1, 1], touched "
		+ "[0, 9, 4, 12]; got room %d capacity %d, %d, %d, energy %d, air %d, p %d; after: cell 0 air %d (count %d, "
		+ "steam %d) at %d, cell 9 air %d + steam %d at %d, cell 4 air %d + steam %d at %d, cell 12 air %d + steam "
		+ "%d at %d, air %d, steam %d, energy %d, overflow %d, pool %d with energy %d, changed [%d, %d], touched "
		+ "%s") % [
			room0, field.capacity[0], e_zero_0, e_nine_0, e0, air0, p_body, H.gas_of(w, 0, 0, H.AIR), w.count[0],
			H.gas_of(w, 0, 0, H.STEAM), w.energy[0], H.gas_of(w, 9, 0, H.AIR), H.gas_of(w, 9, 0, H.STEAM), w.energy[9],
			H.gas_of(w, 4, 0, H.AIR), H.gas_of(w, 4, 0, H.STEAM), w.energy[4], H.gas_of(w, 12, 0, H.AIR),
			H.gas_of(w, 12, 0, H.STEAM), w.energy[12], H.total_amount(w, H.AIR), H.total_amount(w, H.STEAM),
			H.total_energy(w), w.overflow_count, pooling._pool_total(), pooling._pool_energy, sleep.changed[0],
			sleep.changed[1], str(field.touched)]
	return H.result("pooling_return_fallback_chain", ok, msg)


static func _test_energy_follows_mass() -> Dictionary:
	## Energy moves by energy_share, in proportion to the fine thermal mass
	## (R2). 3x1 sealed: (0,0) air 2 ONE at 303 degrees absolute (coarse
	## thermal mass 603, energy energy_at(603, 303 << 16) = 2854, tau
	## mul_div(2760, ONE, 2854) = 1_014_039, C 1_014_039, fine 618_331); (1,0)
	## and (2,0) air ONE / 2 at ambient (coarse 150, energy 686, C ONE, fine
	## 154_582). ΣQ 3 ONE over ΣC 3_111_191 gives p 1_060_216; targets
	## (1_060_216 * 1_014_039) >> 20 = 1_025_295 and 1_060_216 twice; deltas
	## 1_071_857, -535_928, -535_928 (D 1_071_856). (0,0) gives 1_071_857 (fine
	## 316_030) with energy_share mul_div(2854, 316_030, 618_331) = 1458 and
	## keeps 1396. (1,0) takes mul_div(535_928, 1_071_857, 1_071_856) =
	## 535_928 (fine 158_014) with mul_div(1458, 158_014, 316_030) = 728;
	## (2,0) takes 535_928 with mul_div(730, 158_014, 158_015) = 729 (the
	## pool's 535_929 has fine thermal mass 158_015); the pool's quantum
	## returns to (0,0) with the pool's last energy quantum, so (0,0) ends at
	## 1397, which over the coarse thermal mass 295 of its 1_025_296 reads
	## temperature_q 19_862_517 (303.08 degrees: the giver keeps its
	## temperature). After: quantities [1_025_296, 1_060_216, 1_060_216],
	## energies [1397, 1414, 1415], the body's energy 4226 unchanged to the
	## quantum, the receivers at temperature_q 19_445_068 and 19_458_820
	## (296.7 and 296.9 degrees: half their gas came from the hot cell).
	## Break: move energy by quantity (mul_div(2854, 1_071_857, 2 ONE) = 1458
	## leaves (0,0) but the deliveries split 729 / 729), or deliver the
	## pool's energy without the floor's order (728 / 728 and 2 returned).
	var w := CellWorld.new(3, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2 * ONE)
	_gas(w, 1, 0, H.AIR, ONE / 2)
	_gas(w, 2, 0, H.AIR, ONE / 2)
	w.reset_energy_ambient(p)
	w.energy[0] = w.energy_at(w.thermal_mass(0, p), 303 * FixedMath.TEMP_ONE)
	var e_hot := w.energy[0]
	var field := _refreshed(w, p)
	var e0 := H.total_energy(w)
	var p_body := _body_pressure(field)
	GasPooling.new().run(w, p, field, H.awake(w), GasLedger.new())
	var q := _quantities(w)
	var expected_q := PackedInt64Array([1_025_296, 1_060_216, 1_060_216])
	var expected_e := PackedInt64Array([1397, 1414, 1415])
	var t := PackedInt64Array([w.temperature_q(0, p), w.temperature_q(1, p), w.temperature_q(2, p)])
	var expected_t := PackedInt64Array([19_862_517, 19_445_068, 19_458_820])
	var ok := (e_hot == 2854 and field.capacity[0] == 1_014_039 and e0 == 4226 and p_body == 1_060_216 and q == expected_q
		and w.energy == expected_e and t == expected_t and H.total_energy(w) == e0 and H.total_amount(w, H.AIR) == 3 * ONE)
	var msg := ("expected the hot cell at 2854 with capacity 1_014_039, energy 4226, p 1_060_216, quantities %s, "
		+ "energies %s, temperatures %s, energy and air conserved; got %d with capacity %d, energy %d, p %d, "
		+ "quantities %s, energies %s, temperatures %s, energy %d, air %d") % [
			str(expected_q), str(expected_e), str(expected_t), e_hot, field.capacity[0], e0, p_body, str(q),
			str(w.energy), str(t), H.total_energy(w), H.total_amount(w, H.AIR)]
	return H.result("pooling_energy_follows_mass", ok, msg)


static func _test_sky_entered_energy() -> Dictionary:
	## Ambient air entering a sky body's deficit cell is booked with the fine
	## proportion of a full cell's creation energy. 1x3: (0,0) sky with air
	## ONE; (0,1) air ONE; (0,2) air ONE - 100_000 = 948_576 (coarse thermal
	## mass 273, energy 1249). p = ONE: no surplus, (0,2) 100_000 below; the
	## pool is empty, so the whole deficit enters as ambient air with
	## ambient_energy_of(100_000, air): fine thermal mass (100_000 * 1258 *
	## 251_658) >> 30 = 29_484 of a full cell's 309_165, energy mul_div(1378,
	## 29_484, 309_165) = 131 (the coarse chain read mass 119, thermal mass
	## 28 and 128). After: (0,2) air ONE at 1249 + 131 = 1380, entered[AIR]
	## 100_000 with energy_entered 131, nothing left, energy after minus
	## entered equal to the 4005 before, chunk 0 marked (100_000 > 5242).
	## Break: book the energy by the coarse chain (128).
	var w := CellWorld.new(1, 3)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorld.MASK_SKY
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 0, 1, H.AIR, ONE)
	_gas(w, 0, 2, H.AIR, ONE - 100_000)
	var field := _field(w, p)
	var low := w.idx(0, 2)
	var e_low_0 := w.energy[low]
	var e0 := H.total_energy(w)
	var ledger := GasLedger.new()
	var sleep := H.awake(w)
	GasPooling.new().run(w, p, field, sleep, ledger)
	var entered_air: int = ledger.entered.get(H.AIR, 0)
	var ok := (e_low_0 == 1249 and e0 == 4005 and w.thermal_mass_fine_of(100_000, H.AIR, p) == 29_484
		and w.ambient_energy_of(100_000, H.AIR, p) == 131 and H.gas_of(w, 0, 2, H.AIR) == ONE
		and w.energy[low] == 1380 and entered_air == 100_000 and ledger.energy_entered == 131
		and ledger.left.is_empty() and ledger.energy_left == 0
		and H.total_energy(w) - ledger.energy_entered == e0 and sleep.changed[0] == 1)
	var msg := ("expected (0,2) from 1249 (energy 4005 in all), fine thermal mass 29_484 and energy 131 for 100_000 of "
		+ "air, then (0,2) air ONE at 1380, entered[AIR] 100_000 with energy 131, nothing left, energy after minus "
		+ "entered equal to before, changed[0] 1; got %d (%d), fine %d energy %d, then air %d at %d, entered[AIR] "
		+ "%d energy %d, left %s energy %d, energy books %d, changed[0] %d") % [
			e_low_0, e0, w.thermal_mass_fine_of(100_000, H.AIR, p), w.ambient_energy_of(100_000, H.AIR, p),
			H.gas_of(w, 0, 2, H.AIR), w.energy[low], entered_air, ledger.energy_entered, str(ledger.left),
			ledger.energy_left, H.total_energy(w) - ledger.energy_entered, sleep.changed[0]]
	return H.result("pooling_sky_entered_energy", ok, msg)


static func _test_sky_rest_after_floors() -> Dictionary:
	## A sky deficit cell's ambient rest is its deficit less what the pool
	## delivered, so the floors of a mixed delivery do not leave it short of
	## its target. 1x4: (0,0) sky with air ONE; (0,1) air ONE; (0,2) air ONE -
	## 100_001 = 948_575 (coarse thermal mass 273, energy 1249); (0,3) air
	## ONE + steam 300_000 (coarse 390, energy 1785; fine 309_165 + 92_138 =
	## 401_303; total 5790). p = ONE: (0,3) is 300_000 above target and gives
	## air mul_div(ONE, 300_000, 1_348_576) = 233_262 (fine 68_775) with
	## mul_div(1785, 68_775, 401_303) = 305, then over 1480 and 332_528 steam
	## mul_div(300_000, 300_000, 1_348_576) = 66_737 (fine 20_496) with
	## mul_div(1480, 20_496, 332_528) = 91, keeping air 815_314 + steam
	## 233_263 at 1389; the pool holds 299_999 with 396 over 89_271. (0,2) is
	## 100_001 below and asks for min(100_001, 299_999) = 100_001: it receives
	## air mul_div(100_001, 233_262, 299_999) = 77_755 and steam
	## mul_div(100_001, 66_737, 299_999) = 22_245, 100_000 in all (fine
	## 29_757) with mul_div(396, 29_757, 89_271) = 132, and the rest 100_001 -
	## 100_000 = 1 enters as ambient air with ambient_energy_of(1, air) = 0
	## (fine thermal mass 0): air 1_026_331 + steam 22_245, exactly ONE of gas,
	## at 1381;
	## entered[AIR] 1 with energy_entered 0. The exit (0,1) takes the pool's
	## 199_999: it gives 199_999 of its air (fine 58_968) to the sky with
	## mul_div(1378, 58_968, 309_165) = 262 and takes air 155_507 + steam
	## 44_492 with the remaining 264 (their fine thermal mass 59_514 is the
	## pool's): air 1_004_084 + steam 44_492 at 1380; left[AIR] 199_999 with
	## energy_left 262, no steam left, steam total 300_000, the air in the
	## world plus left less entered 4_094_303, the energy likewise 5790, chunk
	## 0 marked. Break: take the rest from the asked-for give instead of what
	## arrived (nothing enters and (0,2) ends one quantum short of its
	## target).
	var w := CellWorld.new(1, 4)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorld.MASK_SKY
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 0, 1, H.AIR, ONE)
	_gas(w, 0, 2, H.AIR, ONE - 100_001)
	_gas(w, 0, 3, H.AIR, ONE)
	_gas(w, 0, 3, H.STEAM, 300_000)
	var field := _field(w, p)
	var e0 := H.total_energy(w)
	var low := w.idx(0, 2)
	var top := w.idx(0, 1)
	var bottom := w.idx(0, 3)
	var ledger := GasLedger.new()
	var sleep := H.awake(w)
	GasPooling.new().run(w, p, field, sleep, ledger)
	var entered_air: int = ledger.entered.get(H.AIR, 0)
	var left_air: int = ledger.left.get(H.AIR, 0)
	var air_books := H.total_amount(w, H.AIR) + left_air - entered_air
	var energy_books := H.total_energy(w) + ledger.energy_left - ledger.energy_entered
	var ok := (e0 == 5790 and H.gas_of(w, 0, 2, H.AIR) == 1_026_331 and H.gas_of(w, 0, 2, H.STEAM) == 22_245
		and w.gas_quantity(low) == ONE and w.energy[low] == 1381 and entered_air == 1 and ledger.energy_entered == 0
		and H.gas_of(w, 0, 3, H.AIR) == 815_314 and H.gas_of(w, 0, 3, H.STEAM) == 233_263 and w.energy[bottom] == 1389
		and H.gas_of(w, 0, 1, H.AIR) == 1_004_084 and H.gas_of(w, 0, 1, H.STEAM) == 44_492 and w.energy[top] == 1380
		and left_air == 199_999 and not ledger.left.has(H.STEAM) and ledger.energy_left == 262
		and H.total_amount(w, H.STEAM) == 300_000 and air_books == 4 * ONE - 100_001 and energy_books == e0
		and sleep.changed[0] == 1)
	var msg := ("expected energy 5790 before, (0,2) air 1_026_331 + steam 22_245 (ONE of gas) at 1381, entered[AIR] 1 "
		+ "with energy 0, (0,3) air 815_314 + steam 233_263 at 1389, (0,1) air 1_004_084 + steam 44_492 at 1380, "
		+ "left[AIR] 199_999 with energy 262 and no steam, steam total 300_000, air books 4 ONE - 100_001, energy "
		+ "books 5790, changed[0] 1; got %d, (0,2) air %d + steam %d (%d) at %d, entered[AIR] %d energy %d, (0,3) "
		+ "air %d + steam %d at %d, (0,1) air %d + steam %d at %d, left[AIR] %d energy %d steam listed %s, steam "
		+ "total %d, air books %d, energy books %d, changed[0] %d") % [
			e0, H.gas_of(w, 0, 2, H.AIR), H.gas_of(w, 0, 2, H.STEAM), w.gas_quantity(low), w.energy[low], entered_air,
			ledger.energy_entered, H.gas_of(w, 0, 3, H.AIR), H.gas_of(w, 0, 3, H.STEAM), w.energy[bottom],
			H.gas_of(w, 0, 1, H.AIR), H.gas_of(w, 0, 1, H.STEAM), w.energy[top], left_air, ledger.energy_left,
			str(ledger.left.has(H.STEAM)), H.total_amount(w, H.STEAM), air_books, energy_books, sleep.changed[0]]
	return H.result("pooling_sky_rest_after_floors", ok, msg)


static func _test_trigger_band_quanta() -> Dictionary:
	## The trigger band is (PRESSURE_EPS_Q * C) >> 20 per cell: a body whose
	## largest |delta| is exactly its cell's band is not triggered, one
	## quantum more is. 2x1 sealed: (1,0) sand 3 ONE / 8 = 393_216 as powder
	## (below POWDER_SOLID_Q, so the cell is free) with room 655_360 and, at
	## ambient, C 655_360 and band (5242 * 655_360) >> 20 = 3276; (0,0) air
	## ONE + 3276 (band 5242, energy 1382, fine thermal mass 310_131) beside
	## (1,0) air 655_360 - 3276 = 652_084: ΣQ = ΣC, so p = ONE and the deltas
	## are 3276 and -3276, the sand cell's exactly at its band, the air
	## cell's inside its own: nothing moves and nothing is marked. With ONE +
	## 3277 and 652_083 the deltas are 3277 and -3277, one quantum past the
	## sand cell's band: (0,0) gives 3277 (fine 966) with mul_div(1382, 966,
	## 310_131) = 4 and (1,0) takes it: ONE / 655_360 with energies 1378 and
	## 900_951, chunk 0 marked (both cells changed). Break: trigger at the
	## band (the first case
	## moves), or band every cell at 5242 (the second case does not trigger).
	var p := H.make_props()
	var w := CellWorld.new(2, 1)
	_gas(w, 0, 0, H.AIR, ONE + 3276)
	w.add_portion(w.idx(1, 0), H.SAND, 3 * ONE / 8, POWDER)
	_gas(w, 1, 0, H.AIR, 655_360 - 3276)
	var field := _field(w, p)
	var sleep := H.awake(w)
	var p_body := _body_pressure(field)
	var band := (EPS * field.capacity[1]) >> FixedMath.FRAC_SHIFT
	GasPooling.new().run(w, p, field, sleep, GasLedger.new())
	var still_ok := (field.kind[1] == GasField.KIND_FREE and field.capacity[1] == 655_360 and band == 3276
		and p_body == ONE and w.gas_quantity(0) == ONE + 3276 and w.gas_quantity(1) == 652_084
		and sleep.changed[0] == 0)
	var still := "kind %d capacity %d band %d p %d, %d / %d, changed[0] %d" % [
		field.kind[1], field.capacity[1], band, p_body, w.gas_quantity(0), w.gas_quantity(1), sleep.changed[0]]
	var w2 := CellWorld.new(2, 1)
	_gas(w2, 0, 0, H.AIR, ONE + 3277)
	w2.add_portion(w2.idx(1, 0), H.SAND, 3 * ONE / 8, POWDER)
	_gas(w2, 1, 0, H.AIR, 655_360 - 3277)
	var field2 := _field(w2, p)
	var sleep2 := H.awake(w2)
	var p_body2 := _body_pressure(field2)
	GasPooling.new().run(w2, p, field2, sleep2, GasLedger.new())
	var moved_ok := (p_body2 == ONE and w2.gas_quantity(0) == ONE and w2.gas_quantity(1) == 655_360
		and w2.energy[0] == 1378 and w2.energy[1] == 900_951 and sleep2.changed[0] == 1)
	var moved := "p %d, %d / %d, energies %d / %d, changed[0] %d" % [
		p_body2, w2.gas_quantity(0), w2.gas_quantity(1), w2.energy[0], w2.energy[1], sleep2.changed[0]]
	var msg := ("expected a free sand cell of capacity 655_360 and band 3276 at p ONE with ONE + 3276 / 652_084 "
		+ "unchanged and changed[0] 0; then p ONE, ONE / 655_360 with energies 1378 / 900_951 and changed[0] 1; "
		+ "got %s; %s") % [still, moved]
	return H.result("pooling_trigger_band_quanta", still_ok and moved_ok, msg)


static func _test_orientation() -> Dictionary:
	## A body with one surplus and one deficit cell swapped in index order
	## gives the mirrored result. 3x1 sealed at ambient: air (ONE + 40_000,
	## ONE + 20_000, ONE), the first with energy 1432 and fine thermal mass
	## 320_959, the middle 1405, the last 1378: p = ONE + 20_000, deltas
	## 20_000, 0, -20_000, so the middle cell takes no part. (0,0) gives
	## 20_000 (fine 5896) with mul_div(1432, 5896, 320_959) = 26 and (2,0)
	## takes it all with 26: quantities 1_068_576 each, energies [1406, 1405,
	## 1404], touched [0, 2]. Reversed, (ONE, ONE + 20_000, ONE + 40_000):
	## energies [1404, 1405, 1406], touched [2, 0]; chunk 0 marked both ways.
	## Break: let the delivery order or the return depend on the cell index
	## in a non-mirrored way (both are single cells here, so a break would
	## show as unequal energies).
	var p := H.make_props()
	var w := CellWorld.new(3, 1)
	_gas(w, 0, 0, H.AIR, ONE + 40_000)
	_gas(w, 1, 0, H.AIR, ONE + 20_000)
	_gas(w, 2, 0, H.AIR, ONE)
	var field := _field(w, p)
	var p_body := _body_pressure(field)
	var sleep := H.awake(w)
	GasPooling.new().run(w, p, field, sleep, GasLedger.new())
	var q := _quantities(w)
	var e := w.energy.duplicate()
	var touched := field.touched.duplicate()
	var w2 := CellWorld.new(3, 1)
	_gas(w2, 0, 0, H.AIR, ONE)
	_gas(w2, 1, 0, H.AIR, ONE + 20_000)
	_gas(w2, 2, 0, H.AIR, ONE + 40_000)
	var field2 := _field(w2, p)
	var sleep2 := H.awake(w2)
	GasPooling.new().run(w2, p, field2, sleep2, GasLedger.new())
	var q2 := _quantities(w2)
	var e2 := w2.energy.duplicate()
	var touched2 := field2.touched.duplicate()
	var level := PackedInt64Array([1_068_576, 1_068_576, 1_068_576])
	var ok := (p_body == ONE + 20_000 and q == level and e == PackedInt64Array([1406, 1405, 1404])
		and touched == PackedInt32Array([0, 2]) and q2 == level and e2 == PackedInt64Array([1404, 1405, 1406])
		and touched2 == PackedInt32Array([2, 0]) and sleep.changed[0] == 1 and sleep2.changed[0] == 1)
	var msg := ("expected p ONE + 20_000, quantities %s both ways, energies [1406, 1405, 1404] then [1404, 1405, 1406], "
		+ "touched [0, 2] then [2, 0], changed[0] 1 both ways; got p %d, quantities %s / %s, energies %s / %s, "
		+ "touched %s / %s, changed [%d, %d]") % [
			str(level), p_body, str(q), str(q2), str(e), str(e2), str(touched), str(touched2), sleep.changed[0],
			sleep2.changed[0]]
	return H.result("pooling_orientation", ok, msg)


static func _test_walks_are_the_reference_walks() -> Dictionary:
	## Form F4's pooling against its reference (round 2: _classify_and_collect,
	## the two walks of a body as one; _remove_surplus with the energy share,
	## the fine thermal masses, the pool's index, the compaction and the note
	## in place; _distribute with the pool's total and the note in place and
	## its deliveries by _deliver_fast). GasPoolingWalks.differential runs a
	## GasPass, a ReferenceGasPass (whose pooling is a ReferenceGasPooling:
	## the round's-start _pool_body, _classify, _collect_sides,
	## _remove_surplus and _distribute, delivering by _deliver) and a second
	## ReferenceGasPass whose pooling is an ObservedGasPooling, each on its
	## own copy of the scene, 5 ticks, then 2 ticks on a second world; after
	## each of the 7 runs the three are compared (GasPoolingWalks.compare:
	## the worlds, sleepers, fields, ledgers, overflow_count, spawn requests,
	## the deltas and the pool the poolings leave, and the product's
	## fast_deliveries against the deliveries the observer derived from the
	## state its pooling met). The observer reads each witness below from
	## that state by the law functions; the test asserts every one seen (an
	## exact list of ones) and prints where each was first seen.
	##
	## The scene, GasPoolingWalks.MAIN_MAP, 24 by 24 (nine chunks, c = cy * 3
	## + cx), walls but for bodies of one row each, no two rows adjacent, so
	## no column holds two open cells and nothing rises; no cell holds
	## powder at POWDER_SOLID_Q, so there is no pile and no link; and no
	## pair of adjacent cells holds two mixes (beside a cell of two gases
	## stands an empty cell, whose quantity 0 makes the diffusion's scale
	## 0), so at tick 0 the pooling meets the world as laid (as_laid: the
	## hash the observer's first read met is the laid world's), and the
	## figures below are the laid world's. Facts used: an empty cell and a
	## cell of air or steam at ambient have capacity ONE and band (5242 *
	## ONE) >> 20 = 5242; a cell whose non-gas portions leave it the room
	## R_MIN_Q = 52_428 has capacity 52_428 at ambient and band (5242 *
	## 52_428) >> 20 = 262. Chunk 2 is set asleep at tick 0.
	##
	## The bodies, in the field's order (rows top-down), each with its path
	## (in brackets the witnesses the body shows; the test's message says
	## where each was first seen):
	## (7,3) | (8,3), air 2 ONE | empty, across the border of chunks 0 and
	## 1: pooling_levels_two_cells' body: p ONE, deltas ONE and -ONE; (7,3)
	## gives ONE (its one gas slot, to the pool's entry 0 [pool_first], a
	## part of its energy [part_share], no slot emptied [plain_keeps]);
	## (8,3) takes mul_div(ONE, ONE, ONE) = ONE, the whole pool with all its
	## energy [takes_all], a new slot in an empty cell [new_in_empty]; the
	## pool is then empty of matter and energy, so the return adds nothing
	## and no other statement notes either cell: the removal's note alone
	## touches (7,3) and marks chunk 0, which holds no other open cell
	## [touch_giver_alone, mark_giver_alone], and the distribution's alone
	## touches (8,3) [touch_taker_alone].
	## (17,5) to (19,5), air ONE - 6000 | ONE + 3000 | ONE + 3000, in chunk 2:
	## p ONE, deltas -6000, 3000, 3000, the first out of band; not pooled at
	## tick 0, no cell of it being active [asleep]; chunk 1's mark wakes
	## chunk 2 for tick 1, when it pools.
	## (14,7) to (16,7), the same three amounts, across the border of
	## chunks 1 and 2, pooled (two of its cells are active): only the first
	## cell, a deficit, is out of band [first_only, by_deficit]; (15,7) and
	## (16,7) give 3000 each, the second into the entry that holds the
	## first's [pool_adds]; (14,7) takes mul_div(6000, 6000, 6000) = 6000
	## into its air slot 0 [merge_first]. (16,7), not the body's first
	## surplus cell, is the one noted cell of chunk 2, which only its
	## removal's mark reaches [mark_later_giver_alone].
	## (1,9) to (22,9): (1,9) air 150 | water 996_148 as liquid | steam 120;
	## (3,9) water 996_148 | air 40; (5,9) air 30 | water 400_000 | mercury
	## 296_148 | three body portions of iron 100_000, six slots; the other 19
	## cells empty. Capacities 52_428 for the three (room 52_428), ONE for
	## the rest: sum Q 340, sum C 19 ONE + 157_284 = 20_080_228, p =
	## mul_div(340, ONE, 20_080_228) = 17; targets (17 * 52_428) >> 20 = 0
	## for the three and 17 for the empty cells; deltas 270, 40, 30 and -17
	## nineteen times. Only (1,9) is out of band (270 > 262), of a capacity
	## below ONE and a delta inside a full cell's band [by_surplus,
	## small_band; before_start and past_end: the entries of body_cells
	## before and behind its segment, cells of the bodies of rows 7 and
	## 11, have deltas other than 0 at p 17]. D = 323. (1,9) gives 150 * 270 / 270 = 150 and 120, both gas slots
	## whole, the steam's share behind the water and formed with slot 0 at
	## 0 [gas_behind_other, two_emptied; pool_first for the air, pool_later
	## for the steam]; no slot of it is dissolved, and the water moves from
	## slot 1 to slot 0 [plain_moves]. (3,9) gives 40 into the air entry
	## that holds 150 [pool_adds]; its emptied slot is the last
	## [plain_tail]. (5,9) gives 30; five slots move down in a cell of
	## SLOTS slots [plain_full]. moved 340, the pool air 220 and steam 120.
	## Each empty cell: give = mul_div(17, 340, 323) = 17; the first, (2,9),
	## takes air 17 * 220 / 340 = 11 and steam 17 * 120 / 340 = 6, two
	## entries, the steam a new slot behind the air's [two_entries,
	## new_behind]; the next, (4,9), with the pool's total 323 formed anew
	## [later_delivery].
	## (1,11) to (22,11): (1,11) water 1000 | ash 500 as liquid dissolved in
	## slot 0 | air 100; (3,11) air 280 | water 996_148 | ash 20_000
	## dissolved in slot 1 | steam 3; the other 20 cells empty. Capacities
	## ONE - 1000 = 1_047_576 and 52_428: sum Q 383, sum C 20 ONE +
	## 1_100_004 = 22_071_524, p = 18; targets (18 * 1_047_576) >> 20 = 17
	## and (18 * 52_428) >> 20 = 0; deltas 83, 283 (out of band) and -18
	## twenty times, D 360. (1,11) gives 100 * 83 / 100 = 83 and keeps 17:
	## it holds a dissolved slot, and CellWorld.compact finds nothing to
	## drop [general_keeps]. (3,11), the body's second surplus cell, gives
	## 280 and 3, both slots whole: CellWorld.compact, which re-points the
	## ash to slot 0 [general_acts]. moved 366, the pool air 363 and steam
	## 3; give = mul_div(18, 366, 360) = 18: air 18 * 363 / 366 = 17 and
	## steam 18 * 3 / 366 = 0, for which the empty cell gets no slot
	## [zero_q_absent].
	## (1,13) | (2,13): pooling_hot_cell_holds_less's body, air ONE +
	## 419_430 beside sand ONE / 5 at 586 degrees absolute: p ONE, deltas
	## 419_430 and -419_430.
	## (4,13) | (5,13): pooling_composition_and_pool_temperature's body,
	## air ONE + steam ONE at 333 degrees absolute beside an empty cell: p
	## 1_115_528, (4,13) gives 557_765 of each; the air's share carries
	## mul_div(3199, 164_453, 631_213) = 833 and the steam's mul_div(2366,
	## 171_305, 466_760) = 868, the fine thermal mass 466_760 formed behind
	## the air's share (with the first, 631_213, it would carry 642)
	## [second_share_afresh].
	## (7,13) to (9,13): pooling_full_cell_overflow's body, air 3 ONE | six
	## body portions | empty: (8,13) cannot take air and is dropped
	## (overflow_count 1), (9,13) behind it is eligible [ineligible].
	## (11,13) | (12,13), air ONE + 1000 | ONE - 1000: p ONE, deltas 1000
	## and -1000 inside 5242: lists formed, no trigger [quiet].
	## (14,13) | (15,13), air ONE + 5242 | ONE - 5242: deltas at the band,
	## not beyond it: no trigger [at_band].
	## (17,13) | (18,13), air ONE + 5243 | ONE - 5243: both a quantum beyond
	## the band [over_by_one]; (18,13) takes into its air slot 0
	## [merge_first].
	## (20,13) to (22,13), air ONE + 6000 | ONE - 3000 | ONE - 3000: only the
	## surplus out of band [first_only]; give = mul_div(3000, 6000, 6000) =
	## 3000 each, the first taking half the pool's thermal mass and so a
	## part of its energy [takes_part].
	## (1,15) to (3,15), air ONE + 3000 | ONE + 3000 | ONE - 6000: only the
	## last cell, a deficit, out of band [last_only, by_deficit].
	## (5,15) to (7,15), air 600_000 + steam 448_577 | empty | air 524_287:
	## sum Q 1_572_864, sum C 3 ONE, p = 524_288; deltas 524_289, -524_288
	## and -1, D 524_289. (5,15) gives 600_000 * 524_289 / 1_048_577 =
	## 300_000 and 448_577 * 524_289 / 1_048_577 = 224_288 (two floors):
	## moved 524_288, below D. (6,15): give = mul_div(524_288, 524_288,
	## 524_289) = 524_287; (7,15): give = mul_div(1, 524_288, 524_289) = 0,
	## the delivery's first return with the pool not empty, and no note
	## [give_zero_sealed, nothing_received].
	## (9,15) | (10,15), steam 1 + air 2 ONE | empty: sum Q 2 ONE + 1, p =
	## mul_div(2 ONE + 1, ONE, 2 ONE) = ONE, deltas ONE + 1 and -ONE; the
	## steam's share is 1 * (ONE + 1) / (2 ONE + 1) = 0 and the air's behind
	## it 2 ONE * (ONE + 1) / (2 ONE + 1) = ONE [zero_share]; the pool's
	## entry 0, steam, holds 0 before its entry 1 [empty_entry].
	## (12,15) to (14,15): (12,15) water 1000 | air 500 under OWNER_LIQUID |
	## air 400_000 as gas; (13,15) air 2 ONE; (14,15) water 1000 | air 300
	## under OWNER_LIQUID. Capacities 1_047_076, ONE, 1_047_276: sum Q
	## 2_497_152, sum C 3_142_928, p = 833_125; deltas -431_933, 1_264_027,
	## -832_092. (12,15) takes into its gas slot 2, past the air of slot 1
	## under another owner [merge_later, other_owner_passed]; (14,15) gets a
	## new slot behind its two.
	## (2,17) | (3,17) beside the sky cell (1,17), empty | air 3 ONE: a sky
	## body, p ONE, deltas -ONE and 2 ONE; (2,17): give = min(ONE, 2 ONE) =
	## ONE, received ONE, nothing left to enter [sky_gives_deficit,
	## sky_covered].
	## (6,17) to (8,17) beside the sky cell (5,17), empty | empty | air ONE +
	## 300_000: deltas -ONE, -ONE, 300_000; (6,17): give = min(ONE, 300_000),
	## the pool whole, and 748_576 of ambient air [sky_gives_pool,
	## sky_rest_part]; (7,17): the pool empty, the delivery's first return,
	## and ONE of ambient air [pool_empty_sky, sky_rest_all].
	## (2,19) | (3,19) beside the sky cell (1,19), empty | air ONE: deltas
	## -ONE and 0, a cell of gas taking no part [zero_delta_gas].
	## (6,19) to (8,19) beside the sky cell (5,19), air 300_001 | empty | air
	## ONE + steam ONE + 1: deltas -748_575, -ONE, ONE + 1.
	## (14,21) to (16,21), air ONE - 3000 | ONE + 6000 | ONE - 3000, across
	## the border of chunks 7 and 8: p ONE, deltas -3000, 6000, -3000;
	## (15,21) gives 6000; give = mul_div(3000, 6000, 6000) = 3000 each.
	## (16,21), not the body's first deficit cell, is the one noted cell of
	## chunk 8, which only its delivery's mark reaches [mark_taker_alone,
	## mark_later_taker_alone].
	##
	## The product's fast_deliveries behind tick 0 is the number of eligible
	## deficit cells of the bodies that reach their distribution, by the
	## list above: 1 + 0 (asleep) + 1 + 19 + 20 + 1 + 1 + 1 (the full cell
	## dropped) + 0 + 0 + 1 + 2 + 1 + 2 + 1 + 2 + 1 + 2 + 1 + 2 + 2 = 61.
	##
	## The second world, GasPoolingWalks.SECOND_MAP, 20 by 17 (3 by 3
	## chunks, the last column 4 wide and the last row 1 high): a room of
	## two rows, 34 cells, more than the 22 of the scene's largest body, so
	## that the two side lists grow under the walk that fills them
	## [second_larger], with air in its upper row alone; two levelling
	## pairs, one in the last chunk row; the composition body. Its first
	## run is compared as well with a fresh GasPass's on a copy and changes
	## the world [second_world].
	##
	## GasPoolingWalks.direct holds what no run reaches (and, at its end,
	## three small worlds run whole, given last), each on a state laid by
	## hand, the product beside the reference (_classify_and_collect
	## beside _classify and then _collect_sides; _remove_surplus;
	## _distribute) or _deliver_fast beside _deliver, on two copies; before
	## each call the pool's arrays hold stale figures behind their counts
	## and the side lists stale cells behind theirs. Why no run reaches
	## each, and its figures:
	## c_all_surplus, c_all_deficit, c_sides: the classification of one
	## segment, entries 2 to 6 of body_cells (cells 3 to 7 of an 11 by 1
	## world: air 300_000 | air 1 | air ONE | air 2 ONE | air 500_000, each
	## of capacity ONE, a body of two cells before the segment and one
	## behind it), at a pressure handed, every delta 77 before the call. At
	## p 0 every cell is a surplus (at tick 0 every pooled body of the
	## scene holds, by the deltas above, a cell on each side or a cell of
	## delta 0, so no list is filled to its segment's size there): deltas
	## 300_000, 1, ONE, 2 ONE, 500_000, the surplus list [3, 4, 5, 6, 7]
	## from an empty array, the cell of delta 1 in it.
	## At p 3 ONE every cell is a deficit: deltas 300_000 - 3 ONE, 1 - 3
	## ONE, -2 ONE, -ONE, 500_000 - 3 ONE. At p ONE, over lists that hold
	## seven stale cells: deltas 300_000 - ONE, 1 - ONE, 0, ONE, 500_000 -
	## ONE, the surplus [6], the deficit [3, 4, 7], cell 5 with its gas in
	## neither, and the deltas of the cells outside the segment still 77.
	## x_missing_index: a substance of a surplus cell missing from the
	## pool's index (_collect_pool_subs lists every gas of every surplus
	## cell, so a run never meets it): air 600_000 + steam 400_000 with
	## delta 500_000 of Q 1_000_000 and the pool's substances steam, sand:
	## shares 300_000 and 200_000; the air's goes to index -1, the amounts'
	## last entry, 7 + 300_000, two entries behind the count 2: [200_000,
	## 0, 7, 300_007]; moved 500_000, cell 0 touched, chunk 0 marked. The
	## cell is free and its wall_substance word holds iron (no writer
	## leaves one): no wall term is added.
	## x_stale_surplus_entry: cell 2, in the list behind its count with
	## delta 1000, keeps air ONE at the energy it was laid with, a cell of
	## air ONE at ambient: mass (ONE * 1258) >> 20 = 1258, coarse thermal
	## mass (1258 * 251_658) >> 20 = 301, e_ambient(301) = (301 *
	## 19_202_048) >> 22 = 1378 (the helper asserts 301 and 1378 as
	## CellWorld.thermal_mass's and e_ambient's results too).
	## x_wall_cell: a wall cell that holds gas (a body's cells are of kind
	## free, never walls): air ONE + steam ONE in an iron wall at energy
	## 2^50 (so large that a quantum of the fine thermal mass shows in a
	## share), delta ONE of 2 ONE: the fine thermal mass counts the wall,
	## 309_165 + 322_048 + 929_535_382 = 930_166_595 (631_213 without it);
	## the air's share ONE / 2 carries mul_div_wide(2^50, 154_582,
	## 930_166_595) = 187_110_416_924, the steam's mul_div_wide(2^50 -
	## 187_110_416_924, 161_024, 154_582 + 322_048 + 929_535_382 =
	## 930_012_012) = 194_907_995_803.
	## x_gives_nothing: every share 0 (air 3 + steam 3, delta 1 of 6: 3 * 1 /
	## 6 = 0): moved 0, no touch, no mark, the world as it was. A run meets
	## it only in a body whose other notes hide it.
	## x_junk_kept, x_junk_cleared: a solvent word of 3 in slot 5, behind
	## the count 2, of air | sand 100_000 as powder (no writer of the world
	## leaves one): with air ONE and delta ONE / 2 nothing is emptied and
	## the word stays; with air 1000 and delta 1000 the sand moves to slot
	## 0, the count is 1 and slots 1 to 5 are cleared, solvent -1.
	## x_junk_substance: the same cell with a substance word (steam) in
	## slot 4 behind the count, air ONE and delta ONE / 2: nothing is
	## emptied and the word stays.
	## x_no_mass: air 3 at energy 5, delta 3: the fine thermal mass (3 *
	## 316_585_764) >> 30 is 0, so the share carries no energy: the cell
	## keeps 5, the pool's energy 0 (a cell that small is emptied only at a
	## target of 0, which a capacity of ONE has at p 0 alone, below any
	## trigger).
	## x_whole_mass: air ONE + steam ONE at ambient (2815), delta 2 ONE:
	## the steam's share is the cell's whole fine thermal mass and carries
	## all it then holds: the cell at 0, the pool's energy 2815 (a cell of
	## gas alone is emptied only at capacity 0 or p 0).
	## x_small_mass: air 10 + steam 7 at energy 1000, delta 10 of Q 17 (fine
	## thermal masses of a few quanta, where one quantum of the cell's
	## changes a share): the air's share 10 * 10 / 17 = 5 of fine mass (5 *
	## 316_585_764) >> 30 = 1 out of 2 + 2 = 4 carries 250; the steam's 7 *
	## 10 / 17 = 4 of fine mass (4 * 329_777_152) >> 30 = 1 out of 1 + 2 = 3
	## carries 750 / 3 = 250: moved 9, the cell air 5 | steam 3 at 500, the
	## pool's energy 500.
	## x_solute_first: ash 500 dissolved in slot 2 | air 1000 | water 1000,
	## delta 1000: the dissolved slot is slot 0; compact leaves ash with
	## solvent 1 | water. x_solute_last: air 1000 | water 1000 | ash 500
	## dissolved in slot 1: water | ash with solvent 0.
	## x_all_dissolved: air 1000 as gas with a solvent word of 1 | water
	## 1000 with a solvent word of 0 (no slot of the cell at -1; no writer
	## leaves one), delta 1000: CellWorld.compact drops the water with the
	## air it names: count 0, both slots cleared.
	## x_heavy_gas: a gas portion whose substance's product is above 2^30
	## (the scene's gases are air and steam, products 316_585_764 and
	## 329_777_152, whose high term is 0): iron 300_000 under OWNER_GAS |
	## air 500_000 | water 100_000 at ambient, delta 400_000 of Q 800_000.
	## The cell's energy is e_ambient of its coarse thermal mass: iron
	## 300_000 has mass (300_000 * 8_252_293) >> 20 = 2_360_999 and coarse
	## thermal mass (2_360_999 * 115_343) >> 20 = 259_709; air 500_000 mass
	## (500_000 * 1258) >> 20 = 599 and (599 * 251_658) >> 20 = 143; water
	## 100_000 mass 100_000 and (100_000 * 1_048_576) >> 20 = 100_000: in
	## all 359_852, and (359_852 * 19_202_048) >> 22 = 1_647_447 (the
	## helper asserts each of the three thermal masses, their sum and the
	## energy as the law functions' results on the state; the masses
	## 2_360_999 and 599 are the chain's steps and are not asserted).
	## Iron's product 951_844_231_499 = 886 * 2^30 + 508_975_435. The
	## iron's share 150_000 of fine mass 150_000 * 886 +
	## ((150_000 * 508_975_435) >> 30) = 132_971_103 out of 265_942_206 +
	## 147_421 + 102_400_000 = 368_489_627 carries 594_488; the air's
	## 250_000 of fine mass 73_710 out of 132_971_103 + 147_421 +
	## 102_400_000 = 235_518_524 carries mul_div_wide(1_647_447 - 594_488 =
	## 1_052_959, 73_710, 235_518_524) = 329.
	## x_one_quantum: air 3, delta 1: a share of 1, moved 1, the cell
	## touched and marked.
	## x_second_cell: every other removal laid by hand has cell 0 as its
	## surplus cell, where a slot's index has a cell term of 0, and on the
	## runs' two worlds alone a clearing that wrote a slot's solvent word
	## without the cell's term was not seen: measured, not derived (the
	## suite passed under it before this case was laid, the task's log
	## mutation-5-387-fix2-explore0.log; cell 0 of both maps is a wall,
	## laid with every solvent word -1). Here the surplus cell is cell 1,
	## air 1000 | sand 100_000 as powder with a solvent word of 3 in its
	## slot 5, behind the count 2, beside cell 0 of water 1000 | ash 500
	## dissolved in slot 0; delta 1000 of Q 1000. The air's share is 1000
	## * 1000 / 1000 = 1000: its slot is emptied, no slot of the cell's
	## two is dissolved, the sand moves to slot 0 and slots 1 to 5 of cell
	## 1 are cleared, the word of 3 to -1; count 1, moved 1000, the pool's
	## air entry 1000, cell 1 touched and chunk 0 marked. Cell 0 is as it
	## was laid: water | ash 500 with solvent 0. A clearing that wrote the
	## solvent words of slots 1 to 5 without the cell's term would write
	## cell 0's: the ash's word 0 would read -1 and the word of 3 in cell
	## 1 would stay.
	## y_take_and_note: one deficit cell, delta -1000, pool air 600 + steam
	## 300 with energy 50, moved 900, D 1000: give 900, the whole pool, fine
	## 176 + 92 of the pool's 268, energy 50; the cell touched, chunk 0
	## marked, by this note alone; the stale cell 2 untouched; one delivery.
	## y_two_cells_total: two cells of delta -400, moved 900, D 800: give
	## 450 each; the first takes 300 + 150; the pool's total is then 450
	## (not 457 with the stale 7), so the second takes 300 + 150.
	## y_nothing_received: delta -1, moved 5, D 10: give 0: no touch, no
	## mark, the pool's energy still 50, one delivery counted.
	## y_moved_not_total: moved 900 over a pool of air 600 + steam 200 (a
	## run's pool holds moved before its first delivery), delta -450, D
	## 900: give 450, air 450 * 600 / 900 = 300 and steam 450 * 200 / 900 =
	## 100.
	## y_sky_rest: sky, delta -1000, pool air 300: give 300, then 700 of
	## ambient air entered. y_sky_covered: sky, delta -300, pool air 300:
	## the deficit covered, no ambient air, nothing booked as entered (in a
	## run another cell of the tick books air). y_no_air: as y_sky_rest
	## with props that hold no "Air" (air_id 0): 300 of the fume and
	## nothing entered.
	## y_one_quantum: delta -1, pool air 1, moved 1, D 1: give 1, a q of 1
	## from an entry of 1 at pool_left 1; the cell touched and marked.
	## v_guard: give 5 of a pool_left 0 with 5 held: returns 0 (_distribute
	## hands a pool_left of 0 only with a give of 0).
	## v_guard_below: give 5 of a pool_left -1 with 5 held (a pool's total
	## is a sum of amounts and never below 0): the guard's pool_left test
	## returns 0, nothing is written, the pool's entry stays 5 and its
	## energy 9. Without that test, or with the guard's two tests joined by
	## "and", the give is min(5, -1) = -1 and q = -1 * 5 / -1 = 5: the
	## cell would receive 5, with no division by 0 on the way.
	## v_clamp: give 12 of a pool_left 6 (air 4 + steam 2): capped at 6
	## (_distribute's give is at most the pool's total): received 6.
	## v_refused: the pool steam 300 + air 600 (energy 268, fine 92 + 176)
	## to a cell of six slots that holds air 100: the steam is refused
	## (overflow_count 1) and stays; the air merges: 700, received 600,
	## energy mul_div(268, 176, 268) = 176, the pool keeps 92 (the slot
	## check drops such a cell before the distribution).
	## v_last_slot: the pool air 300 to a cell of five body portions: the
	## air gets slot 5, the count SLOTS, no overflow.
	## v_new_slot_junk: a solvent word of 0 in the free slot 1: the new
	## slot's solvent is -1.
	## v_other_owner_and_dissolved: air 500 under OWNER_LIQUID | water 1000
	## | air 200 as gas dissolved in slot 1 | steam 50, the pool air 300 +
	## steam 30, give 330: the air passes slots 0 and 2 and gets slot 4;
	## the steam merges into slot 3: 80.
	## v_entry_beyond_count: the pool's count 1 with air 300 (energy 1000)
	## and a stale steam 40 behind it: received 300 with all 1000, no steam.
	## v_zero_q_absent: the pool air 1000 + steam 2, give 300 of 1002: air
	## 299, steam 300 * 2 / 1002 = 0 and no slot for it.
	## v_no_mass: the pool air 3 with energy 9: fine thermal mass 0: the
	## cell takes 3 and no energy.
	## v_second_cell: every other delivery laid by hand is made to cell 0,
	## whose slot indexes have a cell term of 0, and the two worlds of the
	## runs are laid with no dissolved portion under OWNER_GAS and no
	## solvent word behind a count (_lay), while their cell 0 is a wall
	## whose solvent words are all -1: a run does not tell the solvent
	## words of a cell from those of cell 0. Here the delivery is made to
	## cell 1, air 100 with a solvent word of 0 in its free slot 1, beside
	## cell 0 of ash 500 dissolved in slot 1 | water 1000; the pool air 300
	## + steam 30, give 330 of 330.
	## The air (q = 330 * 300 / 330 = 300) is found in slot 0 of cell 1
	## (air, gas, solvent -1; slot 0 of cell 0 holds ash under OWNER_LIQUID
	## with solvent 1, so a search that read any of its three words there
	## would find nothing) and merges: 400. The steam (q = 30) gets slot 1
	## of cell 1: steam | 30 | gas | solvent -1 over the word of 0, while
	## slot 1 of cell 0 keeps water | 1000 | OWNER_LIQUID | -1. Received
	## 330; cell 0 as it was.
	## v_heavy_gas: the pool iron 300 + air 600 with energy 1000, give 450
	## of 900: iron 150 and air 300, of fine mass 150 * 886 + ((150 *
	## 508_975_435) >> 30) + 88 = 132_971 + 88 = 133_059 out of 265_942 +
	## 176 = 266_118: energy mul_div(1000, 133_059, 266_118) = 500.
	##
	## Three small worlds are run whole, GasPooling.run beside
	## ReferenceGasPooling.run on two copies, each at ambient with every
	## chunk awake: bodies a run does reach, which tell apart statements of
	## _pool_body that the scene's bodies do not.
	## b_sealed_no_air: 2 by 1 sealed, steam 2 ONE | five body portions of
	## iron ONE / 100 = 10_485 (room ONE - 52_425 = 996_151, one free
	## slot). Sum Q 2 ONE, sum C ONE + 996_151 = 2_044_727, p = mul_div(2
	## ONE, ONE, 2_044_727) = 1_075_460; targets 1_075_460 and (1_075_460 *
	## 996_151) >> 20 = 1_021_690; deltas 1_021_692 and -1_021_690. A
	## sealed body's pool lists the surplus cells' gases alone, steam, so
	## the second cell is eligible (one substance for its one free slot;
	## with air listed too it would be dropped, the body left as it is and
	## an overflow counted): D 1_021_690; the first gives 2 ONE * 1_021_692
	## / 2 ONE = 1_021_692 and keeps 1_075_460; the second takes
	## mul_div(1_021_690, 1_021_692, 1_021_690) = 1_021_692, the whole
	## pool, into slot 5; overflow_count 0. On the runs' two worlds alone
	## a sealed body's pool that listed air as well was not seen:
	## measured, not derived (the suite passed under it before this world
	## was laid, the task's log mutation-5-682-fix1-explore0.log).
	## b_sky_lists_air: 1 by 3, a sky cell over steam 2 ONE over five body
	## portions of iron: a sky body, p ONE, deltas ONE and -996_151. Its
	## pool lists steam and air (the air a sky body's deficit cells are
	## filled with), two substances the last cell has one free slot for:
	## it is dropped, overflow_count 1, and takes nothing (with steam alone
	## listed it would be eligible and take 996_151 of steam). No deficit
	## cell is left; the middle cell gives ONE to the pool; the pool's ONE
	## is pushed out through the middle cell, the body's one exit: its
	## share min(mul_div(ONE, ONE, ONE), ONE) = ONE, it gives its own ONE
	## of steam to the sky (left[steam] ONE) and takes the pool's ONE:
	## steam ONE, count 1; nothing entered. On the runs' two worlds alone
	## a sky body's pool that listed no air was not seen: measured, not
	## derived (the suite passed under it before this world was laid, the
	## task's log mutation-5-683-fix1-explore0.log).
	## b_last_cell_exits: 2 by 2, two sky cells over air 3 ONE | air ONE:
	## the body is cells 2 and 3, both beside the sky, p ONE, deltas 2 ONE
	## and 0. Cell 2 gives 2 ONE; no deficit cell; the pool's 2 ONE leaves
	## through the exits 2 and 3, capacities ONE + ONE: cell 2's share
	## min(mul_div(2 ONE, ONE, 2 ONE), 2 ONE) = ONE: it gives its ONE to
	## the sky and takes ONE of the pool; cell 3's share min(mul_div(2 ONE,
	## ONE, 2 ONE), ONE) = ONE: the same. Both end at air ONE, left[air] 2
	## ONE, cell 3 touched. With the body's last cell left out of the
	## exits, cell 2's share would be mul_div(2 ONE, ONE, ONE) = 2 ONE and
	## it would end at 2 ONE with left[air] ONE. In the scene's sky bodies
	## the last cell does not touch the sky (the sky cell is at the row's
	## other end).
	## Break: GasPooling._remove_surplus forming the cell's fine thermal
	## mass once a cell, before its slots, not afresh a share: the first
	## difference at tick 0, by state_hash.
	var d := GasPoolingWalks.differential()
	var x := GasPoolingWalks.direct()
	var rec: Dictionary = d["rec"]
	var seen := GasPoolingWalks.flags(rec, GasPoolingWalks.NAMES)
	var ones := PackedInt32Array()
	ones.resize(GasPoolingWalks.NAMES.size())
	ones.fill(1)
	var x_seen := GasPoolingWalks.flags(x, GasPoolingWalks.X_NAMES)
	var x_ones := PackedInt32Array()
	x_ones.resize(GasPoolingWalks.X_NAMES.size())
	x_ones.fill(1)
	var deliveries: PackedInt32Array = d["deliveries"]
	var compared: int = d["compared"]
	var ok := (str(d["first"]) == "none" and compared == GasPoolingWalks.TICKS + GasPoolingWalks.SECOND_TICKS
		and compared == 7 and bool(d["made_ok"]) and bool(d["primed_ok"]) and bool(d["as_laid"]) and seen == ones
		and deliveries.size() == 7 and deliveries[0] == 61 and str(x["first"]) == "" and x_seen == x_ones)
	var where: Dictionary = rec["where"]
	var msg := ("expected no difference over 7 runs, the poolings made as said, the world of tick 0 as laid, every "
		+ "witness seen, 61 deliveries behind tick 0 and no difference in a state laid by hand, each reached; got "
		+ "first %s, %d runs, made %s, primed %s, as laid %s, not seen [%s], deliveries %s, by hand first [%s], not "
		+ "reached [%s]; first seen: %s") % [d["first"], compared, str(d["made_ok"]), str(d["primed_ok"]),
			str(d["as_laid"]), GasPoolingWalks.missing(rec, GasPoolingWalks.NAMES), str(deliveries), x["first"],
			GasPoolingWalks.missing(x, GasPoolingWalks.X_NAMES), str(where)]
	return H.result("pooling_walks_are_the_reference_walks", ok, msg)


static func _deliveries_of(pooling: GasPooling, w: CellWorld, p: CellProps, sleep: ChunkSleep) -> int:
	## The pooling's fast_deliveries behind one run on w with a field
	## refreshed whole and a ledger of its own.
	pooling.run(w, p, _refreshed(w, p), sleep, GasLedger.new())
	return pooling.fast_deliveries


static func _count_world(scene: int, p: CellProps) -> CellWorld:
	## The worlds of pooling_fast_deliveries_count, each at ambient: 0, the
	## world of pooling_levels_two_cells; 1, of
	## pooling_inactive_body_untouched; 2, the second world of
	## pooling_sky_deficit_draws_ambient (a sky cell over air ONE over an
	## empty cell); 3, of pooling_sky_surplus_exits_through_top.
	var w: CellWorld
	if scene == 0:
		w = CellWorld.new(2, 1)
		_gas(w, 0, 0, H.AIR, 2 * ONE)
	elif scene == 1:
		w = CellWorld.new(16, 1)
		w.mask[w.idx(8, 0)] = CellWorld.MASK_WALL
		_gas(w, 0, 0, H.AIR, 2 * ONE)
		_gas(w, 9, 0, H.AIR, 2 * ONE)
	elif scene == 2:
		w = CellWorld.new(1, 3)
		w.mask[w.idx(0, 0)] = CellWorld.MASK_SKY
		_gas(w, 0, 0, H.AIR, ONE)
		_gas(w, 0, 1, H.AIR, ONE)
	else:
		w = CellWorld.new(1, 4)
		w.mask[w.idx(0, 0)] = CellWorld.MASK_SKY
		for y in range(4):
			_gas(w, 0, y, H.AIR, ONE)
		_gas(w, 0, 3, H.STEAM, ONE)
	w.reset_energy_ambient(p)
	return w


static func _test_fast_deliveries_count() -> Dictionary:
	## GasPooling.fast_deliveries is the calls of _deliver_fast the last
	## run's distributions made: _distribute calls it once for each cell of
	## the deficit list as the slot check left it, and nothing else calls
	## it; run sets it to 0 at its head. Derived for four worlds, each run
	## by a GasPooling of its own with a field refreshed whole:
	## The world of pooling_levels_two_cells (air 2 ONE beside an empty
	## cell, sealed, all awake): one body, deltas ONE and -ONE, the empty
	## cell eligible: the loop runs once: 1. The same pooling's second run,
	## a tick later (the sleeper's begin_tick, a field refreshed whole): the
	## deltas are 761 and -758 inside the bands 5230 and 5238 (that test's
	## comment), the body does not trigger and _distribute is not reached:
	## 0, the first run's 1 set back by run's head.
	## The world of pooling_inactive_body_untouched (16 by 1, a wall at
	## (8,0), air 2 ONE at (0,0) and at (9,0), chunk 0 active and chunk 1
	## asleep): the left body's p is 262_144, (0,0) the one surplus cell and
	## its seven empty cells below target by 262_144 each, all eligible: the
	## loop runs seven times; the right body holds no active cell and is not
	## pooled: 7 (the brief's 0 counts the right body alone).
	## A sky cell over air ONE over an empty cell (1 by 3): p ONE, (0,1) at
	## its target, (0,2) below it by ONE, no surplus, the pool's substances
	## air alone, which the empty cell can take: the loop runs once with
	## moved 0, and _deliver_fast returns at its head (give min(ONE, 0) = 0):
	## 1, a call counted though it delivers nothing.
	## The world of pooling_sky_surplus_exits_through_top (a sky cell over
	## air ONE, air ONE, air ONE + steam ONE): (0,3) above target by ONE,
	## the two others at theirs: no deficit cell, the loop does not run: 0;
	## the pool leaves through the exit cell by _exit_leftover's _deliver,
	## which counts nothing.
	## A ReferenceGasPooling reads 0 behind each of the five runs (its
	## _distribute delivers by _deliver). And through the gas pass: a
	## GasPass on the levelling world, awake, reads pooling.fast_deliveries
	## 1 (two cells in one row, one gas: no link, no rise, no exchange, so
	## the pooling meets the world as laid), a ReferenceGasPass 0 with a
	## ReferenceGasPooling.
	## Break: fast_deliveries += 1 in GasPooling._deliver as well: the five
	## runs read [1, 0, 7, 1, 1], the fourth world's 1 for 0, and the
	## reference's the same; or the increment behind _deliver_fast's
	## first return: [1, 0, 7, 0, 0], the third world's 0 for 1; or run
	## without its reset: [1, 1, 7, 1, 0], the first world's second run 1
	## for 0.
	var p := H.make_props()
	var got := PackedInt32Array()
	var ref_got := PackedInt32Array()
	for as_reference: bool in [false, true]:
		var counts := PackedInt32Array()
		var pooling: GasPooling = ReferenceGasPooling.new() if as_reference else GasPooling.new()
		var w := _count_world(0, p)
		var sleep: ChunkSleep = H.awake(w)
		counts.append(_deliveries_of(pooling, w, p, sleep))
		sleep.begin_tick()
		counts.append(_deliveries_of(pooling, w, p, sleep))
		pooling = ReferenceGasPooling.new() if as_reference else GasPooling.new()
		w = _count_world(1, p)
		counts.append(_deliveries_of(pooling, w, p, H.half_awake(w, 1, 0)))
		for scene in range(2, 4):
			pooling = ReferenceGasPooling.new() if as_reference else GasPooling.new()
			w = _count_world(scene, p)
			counts.append(_deliveries_of(pooling, w, p, H.awake(w)))
		if as_reference:
			ref_got = counts
		else:
			got = counts
	var gp := GasPass.new()
	var rp := ReferenceGasPass.new()
	var wg := _count_world(0, p)
	var wr := _count_world(0, p)
	gp.run(wg, p, PackedInt32Array(), H.awake(wg))
	rp.run(wr, p, PackedInt32Array(), H.awake(wr))
	var pass_count: int = gp.pooling.fast_deliveries
	var ref_pass_count: int = rp.pooling.fast_deliveries
	var ref_made := rp.pooling is ReferenceGasPooling and not (gp.pooling is ReferenceGasPooling)
	var ok: bool = (got == PackedInt32Array([1, 0, 7, 1, 0]) and ref_got == PackedInt32Array([0, 0, 0, 0, 0])
		and pass_count == 1 and ref_pass_count == 0 and ref_made and wg.gas_quantity(1) == ONE
		and wr.gas_quantity(1) == ONE)
	var msg := ("expected fast_deliveries [1, 0, 7, 1, 0] over the five runs and [0, 0, 0, 0, 0] for the reference, 1 "
		+ "and 0 through the gas passes with the reference's pooling a ReferenceGasPooling and both worlds levelled; "
		+ "got %s and %s, %d and %d, made %s, (1,0) at %d and %d") % [str(got), str(ref_got), pass_count,
			ref_pass_count, str(ref_made), wg.gas_quantity(1), wr.gas_quantity(1)]
	return H.result("pooling_fast_deliveries_count", ok, msg)
