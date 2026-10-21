class_name TestGasPooling
extends RefCounted
## Unit tests for GasPooling over the integer CellWorld and GasField: levelling
## a body of free cells to one pressure in quanta with the floor-and-return
## rule (exact arithmetic design R1's pool rule), energy following thermal
## mass (R2), no dust (R3), the sky as source and sink booked in the integer
## ledger, the body-level chunk gate, the out-of-band trigger in quanta and
## the mark threshold (gas design 4.2 and 9.1 as amended). Every expected
## value is an integer derived in the test's comment from the chains; every
## assertion is exact. Facts of make_props used throughout: air ONE has mass
## 1258 and thermal mass 301 with e_ambient(301) = (301 * 19_202_048) >> 22 =
## 1378; air 2 ONE mass 2516, thermal mass 603, e_ambient 2760; steam ONE
## mass 629, thermal mass 314; thermal_mass_of(q, air) = (((q * 1258) >> 20)
## * 251_658) >> 20, which is 0 below 4168 quanta of air (mass 5 is the first
## with a thermal mass), so a share that small carries no energy (R2's floor).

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
		_test_energy_follows_mass(),
		_test_sky_entered_energy(),
		_test_sky_rest_after_floors(),
		_test_trigger_band_quanta(),
		_test_orientation(),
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
	## 2x1 sealed, air 2 ONE beside nothing, at ambient: (0,0) thermal mass 603,
	## energy 2760; both capacities ONE. p = mul_div(2 ONE, ONE, 2 ONE) = ONE,
	## targets ONE, deltas ONE and -ONE, beyond the band (5242 * ONE) >> 20 =
	## 5242. (0,0) gives (2 ONE * ONE) / 2 ONE = ONE with the energy share of
	## its thermal mass 301, mul_div(2760, 301, 603) = floor(1377.7) = 1377
	## (R2), and keeps 1383; (1,0) takes mul_div(ONE, ONE, ONE) = ONE, the
	## whole pool, with all its energy: ONE / ONE, energies 1383 / 1377, air
	## total 2 ONE, chunk 0 marked (ONE > 5242). A second tick (sleep and
	## field begin_tick, refresh_all) reads tau mul_div(1378, ONE, 1383) =
	## 1_044_785 and mul_div(1378, ONE, 1377) = 1_049_337 (e_ambient(301) =
	## 1378 over each cell's energy), capacities the same, p = mul_div(2 ONE,
	## ONE, 2_094_122) = 1_050_093, targets (1_050_093 * 1_044_785) >> 20 =
	## 1_046_296 and (1_050_093 * 1_049_337) >> 20 = 1_050_855, deltas 2280
	## and -2279 inside the bands 5223 and 5245: nothing moves and nothing is
	## marked. Break: skip the deficit side (2 ONE / 0), or mark unchanged
	## cells (changed[0] 1 after the second run).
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
	var ok := (a == ONE and b == ONE and e_a == 1383 and e_b == 1377 and total == 2 * ONE and marked == 1
		and field.tau[0] == 1_044_785 and field.tau[1] == 1_049_337 and p2 == 1_050_093
		and a2 == ONE and b2 == ONE and w.energy[0] == 1383 and w.energy[1] == 1377 and marked_again == 0)
	var msg := ("expected ONE / ONE with energies 1383 / 1377, air total 2 ONE and changed[0] 1 after one run, then "
		+ "taus 1_044_785 / 1_049_337, p 1_050_093, ONE / ONE unchanged and changed[0] 0 after a second tick; got "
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
	## = 1931), C ONE. ΣQ 1_468_006 = ΣC, so p = ONE, targets ONE and 419_430,
	## deltas 419_430 and -419_430. (0,0) gives 419_430 (mass 503, thermal
	## mass 120) with energy mul_div(1931, 120, 422) = 549 and keeps 1382; the
	## hot cell takes the whole pool: air 419_430, energy 960_096 + 549 =
	## 960_645, thermal mass 104_857 + 120 = 104_977, temperature_q (960_645
	## << 22) / 104_977 = 38_382_094 (585.66 degrees: the ambient air cooled it
	## a third of a degree). Refreshed, (0,0) has tau mul_div(1378, ONE, 1382)
	## = 1_045_541 and pressure mul_div(ONE, ONE, 1_045_541) = 1_051_619; the
	## hot cell has e_ambient(104_977) = 480_597, tau mul_div(480_597, ONE,
	## 960_645) = 524_587, C (838_861 * 524_587) >> 20 = 419_669 and pressure
	## mul_div(419_430, ONE, 419_669) = 1_047_978; both within PRESSURE_EPS_Q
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
	var ok := (e_hot_0 == 960_096 and c_hot == 419_430 and a == ONE and b == 419_430 and w.energy[0] == 1382
		and w.energy[hot] == 960_645 and t == 38_382_094 and pressure_a == 1_051_619 and pressure_b == 1_047_978
		and absi(pressure_a - ONE) <= EPS and absi(pressure_b - ONE) <= EPS)
	var msg := ("expected the hot cell at energy 960_096 with capacity 419_430 before the run, then ONE / 419_430 with "
		+ "energies 1382 / 960_645, the hot cell at temperature_q 38_382_094 and refreshed pressures 1_051_619 / "
		+ "1_047_978 within PRESSURE_EPS_Q of ONE; got energy %d capacity %d, then %d / %d, energies %d / %d, "
		+ "temperature_q %d, pressures %d / %d") % [
			e_hot_0, c_hot, a, b, w.energy[0], w.energy[hot], t, pressure_a, pressure_b]
	return H.result("pooling_hot_cell_holds_less", ok, msg)


static func _test_composition_and_pool_temperature() -> Dictionary:
	## The pool carries the surplus cell's composition and its energy by
	## thermal mass. 2x1 sealed: (0,0) air ONE + steam ONE at 333 degrees
	## absolute (thermal mass 615, energy energy_at(615, 333 << 16) = 3199,
	## tau mul_div(e_ambient(615) = 2815, ONE, 3199) = 922_707, C 922_707);
	## (1,0) empty (C ONE, energy 0). p = mul_div(2 ONE, ONE, 1_971_283) =
	## 1_115_528; targets (1_115_528 * 922_707) >> 20 = 981_622 and
	## 1_115_528; deltas 1_115_530 and -1_115_528 (two quanta of excess from
	## the floors). (0,0) gives (ONE * 1_115_530) / 2 ONE = 557_765 of each
	## portion, slot order air then steam: the air share has mass 669 and
	## thermal mass 160, energy mul_div(3199, 160, 615) = 832, after which
	## the cell holds 2367 over thermal mass 141 (air 490_811) + 314 = 455;
	## the steam share has mass 334 and thermal mass 167, energy mul_div(2367,
	## 167, 455) = 868; (0,0) keeps 1499. The pool holds air 557_765 + steam
	## 557_765 with energy 1700 and thermal mass 160 + 167 = 327; (1,0) takes
	## mul_div(1_115_528, 1_115_530, 1_115_528) = 1_115_530, all of it, with
	## all the energy. After: (0,0) air 490_811 + steam 490_811 at 1499
	## (thermal mass 141 + 147 = 288, temperature_q (1499 << 22) / 288 =
	## 21_830_769), (1,0) air 557_765 + steam 557_765 at 1700 (temperature_q
	## 21_805_250), energy total 3199 as before. A second run after
	## refresh_all (taus 921_963 and 923_363, p 1_191_671) moves 33_080 of
	## each back; pinned by replay: (0,0) 523_891 + 523_891 at 1591, (1,0)
	## 524_685 + 524_685 at 1608, totals ONE air, ONE steam, energy 3199.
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
	var second_ok := (H.gas_of(w, 0, 0, H.AIR) == 523_891 and H.gas_of(w, 0, 0, H.STEAM) == 523_891
		and w.energy[0] == 1591 and H.gas_of(w, 1, 0, H.AIR) == 524_685 and H.gas_of(w, 1, 0, H.STEAM) == 524_685
		and w.energy[1] == 1608 and H.total_amount(w, H.AIR) == ONE and H.total_amount(w, H.STEAM) == ONE
		and H.total_energy(w) == 3199)
	var ok := (e0 == 3199 and p1 == 1_115_528 and a_air == 490_811 and a_steam == 490_811 and b_air == 557_765
		and b_steam == 557_765 and e_a == 1499 and e_b == 1700 and t_a == 21_830_769 and t_b == 21_805_250
		and e1 == e0 and p2 == 1_191_671 and second_ok)
	var msg := ("expected energy 3199 and p 1_115_528, then (0,0) air 490_811 + steam 490_811 at 1499 (temperature_q "
		+ "21_830_769), (1,0) air 557_765 + steam 557_765 at 1700 (21_805_250), energy 3199 conserved, p 1_191_671 "
		+ "for the second run and the pinned second-run state; got energy %d p %d, then air %d + steam %d at %d "
		+ "(%d), air %d + steam %d at %d (%d), energy %d, p %d, second run ok %s: (0,0) %d + %d at %d, (1,0) %d + %d "
		+ "at %d, totals %d / %d / %d") % [
			e0, p1, a_air, a_steam, e_a, t_a, b_air, b_steam, e_b, t_b, e1, p2, str(second_ok),
			H.gas_of(w, 0, 0, H.AIR), H.gas_of(w, 0, 0, H.STEAM), w.energy[0], H.gas_of(w, 1, 0, H.AIR),
			H.gas_of(w, 1, 0, H.STEAM), w.energy[1], H.total_amount(w, H.AIR), H.total_amount(w, H.STEAM),
			H.total_energy(w)]
	return H.result("pooling_composition_and_pool_temperature", ok, msg)


static func _test_sealed_conserves() -> Dictionary:
	## Repeated pooling of a sealed 4x4 body creates and loses nothing: air
	## ONE in every cell, 2 ONE at (0,0), and the corner (3,3) holding steam
	## ONE / 2 alone at 353 degrees absolute (thermal mass 157, energy
	## energy_at(157, 353 << 16) = 865, tau mul_div(e_ambient(157) = 718,
	## ONE, 865) = 870_378, C 870_378); five runs with refresh_all after each.
	## Run 1: ΣQ 17_301_504 over ΣC 16_599_018 gives p 1_092_952; the air
	## cells' target is 1_092_952 and the corner's (1_092_952 * 870_378) >> 20
	## = 907_212; deltas 1_004_200 at (0,0), -44_376 in the fourteen air
	## cells, -382_924 at the corner (D 1_004_188, twelve under the surplus
	## by the floors). (0,0) gives 1_004_200 (mass 1204, thermal mass 288)
	## with energy mul_div(2760, 288, 603) = 1318; each air cell takes
	## mul_div(44_376, 1_004_200, 1_004_188) = 44_376 (thermal mass 12) with
	## the pool's share of its energy (54 to 58 each as the pool drains); the
	## corner takes mul_div(382_924, 1_004_200, 1_004_188) = 382_928 of the
	## pool's last 382_936, whose thermal mass 110 equals the pool's, so it
	## takes the remaining energy 536 and ends at 1401 (335.8 degrees); the
	## pool's 8 quanta return to (0,0): 1_092_960 at energy 1442. After every
	## run each cell is within its band of its target in the frame the run
	## read; after run 1 the worst offset is the 8 returned. Refreshed, the
	## cooler corner (tau 914_603) sits 41_932 under its target at p
	## 1_088_182, out of its band of 4572, so run 2 triggers although no
	## surplus is out of band: the fifteen air cells each give about 2800
	## quanta, shares whose thermal mass floors to 0 and so carry no energy
	## (R2's floor per giver), and the corner takes 41_944 of air at no
	## energy, cooling further; pinned by replay: p per run [1_092_952,
	## 1_088_182, 1_088_042, 1_088_290, 1_088_536], the corner's air after each
	## run [382_928, 424_872, 461_132, 496_872, 535_692], worst offsets [8, 12,
	## 10, 21, 9], refreshed corner deltas [-41_932, -36_250, -35_719, -38_811,
	## -37_682] (the body does not settle within five runs: the report names
	## the cause). Air 16 ONE, steam 524_288, energy 22_917 and no negative
	## amount after every run. Break: use a surplus-only trigger (runs 2 to 5
	## do nothing: the corner stays 41_932 under), or drop the return (air
	## 16 ONE - 8 after run 1).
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
	for run in range(5):
		var p_body := _body_pressure(field)
		GasPooling.new().run(w, p, field, H.awake(w), GasLedger.new())
		ps.append(p_body)
		corner_air.append(H.gas_of(w, 3, 3, H.AIR))
		worst.append(_worst_offset(w, field, p_body))
		in_band = in_band and _in_band(w, field, p_body)
		if run == 0:
			first_zero = w.gas_quantity(0)
			first_zero_energy = w.energy[0]
			first_corner_energy = w.energy[corner]
		field.refresh_all(w, p)
		refreshed.append(field.quantity[corner] - _target(field, _body_pressure(field), corner))
		conserved = (conserved and H.total_amount(w, H.AIR) == 16 * ONE and H.total_amount(w, H.STEAM) == ONE / 2
			and H.total_energy(w) == e0 and _no_negative(w))
	var ok := (e0 == 22_917 and c_corner == 870_378 and conserved and in_band and first_zero == 1_092_960
		and first_zero_energy == 1442 and first_corner_energy == 1401
		and ps == PackedInt64Array([1_092_952, 1_088_182, 1_088_042, 1_088_290, 1_088_536])
		and corner_air == PackedInt64Array([382_928, 424_872, 461_132, 496_872, 535_692])
		and worst == PackedInt64Array([8, 12, 10, 21, 9])
		and refreshed == PackedInt64Array([-41_932, -36_250, -35_719, -38_811, -37_682]))
	var msg := ("expected energy 22_917 and corner capacity 870_378, air 16 ONE, steam ONE / 2, energy and no negative "
		+ "amount after every run, every cell in band in each run's frame, (0,0) 1_092_960 at 1442 and the corner at "
		+ "1401 after run 1, p per run [1_092_952, 1_088_182, 1_088_042, 1_088_290, 1_088_536], corner air [382_928, "
		+ "424_872, 461_132, 496_872, 535_692], worst offsets [8, 12, 10, 21, 9], refreshed corner deltas [-41_932, "
		+ "-36_250, -35_719, -38_811, -37_682]; got energy %d capacity %d, conserved %s, in band %s, (0,0) %d at %d, "
		+ "corner %d, p %s, corner air %s, worst %s, refreshed %s") % [
			e0, c_corner, str(conserved), str(in_band), first_zero, first_zero_energy, first_corner_energy, str(ps),
			str(corner_air), str(worst), str(refreshed)]
	return H.result("pooling_sealed_conserves", ok, msg)


static func _test_sky_surplus_exits_through_top() -> Dictionary:
	## A sky body's surplus displaces the top layer. 1x4 column: (0,0) sky
	## holding air ONE (the boundary, not a member); (0,1), (0,2) air ONE at
	## 1378; (0,3) air ONE + steam ONE (thermal mass 615, energy 2815). p =
	## ONE: only (0,3) is above target, by ONE, so it gives (ONE * ONE) / 2
	## ONE = 524_288 of each portion: the air share (mass 629, thermal mass
	## 150) carries mul_div(2815, 150, 615) = 686, leaving 2129 over thermal
	## mass 150 + 314 = 464; the steam share (mass 314, thermal mass 157)
	## carries mul_div(2129, 157, 464) = 720; (0,3) keeps 1409 and the pool
	## holds 1406 over thermal mass 307. Nothing is below target, so the pool
	## goes out through the body's one sky-adjacent cell, (0,1), whose share
	## is mul_div(ONE, ONE, ONE) = ONE: it gives min(ONE, its quantity ONE) of
	## its own mix, air ONE with all its energy 1378 (thermal mass 301 is all
	## of it), to the sky (left[AIR] ONE, energy_left 1378) and takes the pool
	## whole, air 524_288 + steam 524_288 at 1406. (0,2) is untouched at air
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
		and w.energy[bottom] == 1409 and H.gas_of(w, 0, 2, H.AIR) == ONE and w.count[mid] == 1 and w.energy[mid] == 1378
		and H.gas_of(w, 0, 1, H.AIR) == 524_288 and H.gas_of(w, 0, 1, H.STEAM) == 524_288 and w.energy[top] == 1406
		and left_air == ONE and not ledger.left.has(H.STEAM) and ledger.energy_left == 1378
		and ledger.entered.is_empty() and ledger.energy_entered == 0 and steam_total == ONE
		and H.total_energy(w) + ledger.energy_left == e0)
	var msg := ("expected energy 6949 before, (0,3) air 524_288 + steam 524_288 at 1409, (0,2) air ONE count 1 at 1378, "
		+ "(0,1) air 524_288 + steam 524_288 at 1406, left[AIR] ONE with energy 1378 and no steam, nothing entered, "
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
	## (two fifths: mass 503, thermal mass 120, energy e_ambient(120) = 549).
	## p = ONE: no cell is above target and (0,2) is 629_146 below; the pool
	## has nothing, so it takes the whole rest as ambient air through
	## add_with_energy with energy_at(thermal_mass_of(629_146, air),
	## T_AMBIENT_Q): mass (629_146 * 1258) >> 20 = 754, thermal mass (754 *
	## 251_658) >> 20 = 180, energy (180 * 19_202_048) >> 22 = 824. (0,2)
	## ends at air ONE with energy 549 + 824 = 1373 (five quanta under
	## e_ambient(301) = 1378: the two floors), entered[AIR] 629_146 with
	## energy_entered 824, nothing left, chunk 0 marked. With (0,2) empty
	## instead it gains one air portion of ONE (count 1) at energy_at(301,
	## T_AMBIENT_Q) = 1378, entered[AIR] ONE with 1378. Break: fill deficits
	## from the pool only ((0,2) stays at 419_430).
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
	var ok := (e_low_0 == 549 and filled == ONE and e_low == 1373 and entered_air == 629_146
		and ledger.energy_entered == 824 and ledger.left.is_empty() and ledger.energy_left == 0 and sleep.changed[0] == 1
		and empty_filled == ONE and w2.count[low] == 1 and w2.energy[low] == 1378 and entered_air2 == ONE
		and ledger2.energy_entered == 1378)
	var msg := ("expected (0,2) from energy 549 to air ONE at 1373, entered[AIR] 629_146 with energy 824, nothing "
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
	## to 14 and air 2 ONE at (0,15) (energy 2760); chunk 0 (rows 0 to 7)
	## asleep, chunk 1 (rows 8 to 15) active. p = ONE: (0,15) gives ONE with
	## mul_div(2760, 301, 603) = 1377 into the pool and keeps 1383; nothing
	## is below target; the exit cell (0,1) gives its own air ONE with 1378
	## to the sky (left[AIR] ONE, energy_left 1378) and takes the pool's air
	## ONE with 1377. (0,15) ends at ONE, rows 2 to 14 stay ONE at 1378,
	## (0,1) is ONE again at 1377; chunk 1 is marked by the surplus cell and
	## chunk 0 by the exit cell, which swapped a full unit. Break: pool only
	## the cells of active chunks (P read from the active half is 9 / 8 and
	## (0,15) ends at 1_179_648, the ledger empty).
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
	var ok := (w.gas_quantity(bottom) == ONE and w.energy[bottom] == 1383 and left_air == ONE
		and ledger.energy_left == 1378 and middle_ok and w.gas_quantity(top) == ONE and w.energy[top] == 1377
		and sleep.changed[1] == 1 and sleep.changed[0] == 1)
	var msg := ("expected (0,15) ONE at 1383, left[AIR] ONE with energy 1378, rows 2..14 unchanged at ONE and 1378, "
		+ "(0,1) ONE at 1377, changed [1, 1]; got (0,15) %d at %d, left[AIR] %d energy %d, rows 2..14 unchanged %s, "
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
	## (mass 2201, thermal mass 528) with mul_div(2760, 528, 603) = 2416 and
	## keeps 344; each deficit cell takes mul_div(262_144, 1_835_008,
	## 1_835_008) = 262_144 (thermal mass 75) with the pool's share of its
	## energy, in order 343, 343, 344, 345, 345, 348 and the rest 348 (the
	## last share's thermal mass 75 is the pool's whole): cells 0 to 7 at
	## 262_144, energies [344, 343, 343, 344, 345, 345, 348, 348]. The right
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
	left_ok = left_ok and left_energy == PackedInt64Array([344, 343, 343, 344, 345, 345, 348, 348])
	var right_ok := w.gas_quantity(w.idx(9, 0)) == 2 * ONE and w.energy[w.idx(9, 0)] == 2760
	for x in range(10, 16):
		right_ok = right_ok and w.count[w.idx(x, 0)] == 0
	var msg := ("expected cells 0..7 at 262_144 with energies [344, 343, 343, 344, 345, 345, 348, 348] and (9,0) "
		+ "still 2 ONE at 2760 beside six empty cells; got (0,0) %d, (7,0) %d, energies %s, left level %s, (9,0) %d "
		+ "at %d, right untouched %s") % [
			w.gas_quantity(0), w.gas_quantity(7), str(left_energy), str(left_ok), w.gas_quantity(w.idx(9, 0)),
			w.energy[w.idx(9, 0)], str(right_ok)]
	return H.result("pooling_inactive_body_untouched", left_ok and right_ok, msg)


static func _test_floor_and_marks() -> Dictionary:
	## A body is levelled only when some cell has |Q - (p * C) >> 20| > (EPS *
	## C) >> 20; when levelled, every cell with a non-zero delta gives or
	## takes (no MOVE_EPS, R3); a cell is marked only when its change exceeds
	## its band (gas design 9.1 rule 2 in quanta). 2x1 sealed air ONE | ONE +
	## 8000: p = (2 ONE + 8000) / 2 = ONE + 4000, deltas -4000 and 4000 inside
	## the band of 5242, so nothing moves and chunk 0 is not marked. Air ONE
	## | ONE + 12_000 (the second cell: mass 1272, thermal mass 305, energy
	## 1396): p = ONE + 6000, deltas ∓6000, out of band: (1,0) gives 6000
	## (mass 7, thermal mass 1) with mul_div(1396, 1, 305) = 4, (0,0) takes
	## it all: both at 1_054_576, energies 1382 / 1392, chunk 0 marked. 16x1
	## sealed (two chunks): (0,0) air ONE + 20_976 (mass 1283, thermal mass
	## 307, energy 1405), the other fifteen ONE: p = ONE + 20_976 / 16 =
	## 1_049_887, (0,0) 19_665 above target (out of band) and every other
	## cell 1311 below (inside the band, but with a non-zero delta it takes
	## part): D 19_665 = the surplus. (0,0) gives 19_665 (mass 23, thermal
	## mass 5) with mul_div(1405, 5, 307) = 22; each deficit takes
	## mul_div(1311, 19_665, 19_665) = 1311, whose thermal mass is 0 (mass
	## 1), so no delivery carries energy and the pool's thermal mass falls to
	## 0 before its matter is gone; the 22 energy quanta the matter could not
	## carry return to (0,0) with the pool's remainder (R1's pool rule):
	## every cell at 1_049_887, energies 1405 at (0,0) and 1378 elsewhere,
	## total 16 ONE + 20_976, chunk 0 marked by the surplus cell (19_665 >
	## 5242) and chunk 1 (cells 8 to 15, each receiving 1311) not. Break:
	## level a body inside the band (the first case moves), let only the
	## cells out of band take part (the row: no deficit cell, nothing
	## moves), mark every changed cell (changed[1] 1), or drop the energy
	## return (energy total 22_053 instead of 22_075).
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
	var moved_ok := (w2.gas_quantity(0) == 1_054_576 and w2.gas_quantity(1) == 1_054_576 and w2.energy[0] == 1382
		and w2.energy[1] == 1392 and sleep2.changed[0] == 1)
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
	var level_ok := w3.energy[0] == 1405
	for cell in range(16):
		level_ok = level_ok and w3.gas_quantity(cell) == 1_049_887 and (cell == 0 or w3.energy[cell] == 1378)
	var total := H.total_amount(w3, H.AIR)
	var row_ok := (level_ok and total == 16 * ONE + 20_976 and H.total_energy(w3) == e3 and e3 == 22_075
		and sleep3.changed[0] == 1 and sleep3.changed[1] == 0)
	var row := "(0,0) %d at %d, (15,0) %d at %d, level %s, total %d, energy %d of %d, changed [%d, %d]" % [
		w3.gas_quantity(0), w3.energy[0], w3.gas_quantity(15), w3.energy[15], str(level_ok), total,
		H.total_energy(w3), e3, sleep3.changed[0], sleep3.changed[1]]
	var msg := ("expected ONE / ONE + 8000 unchanged with changed[0] 0; 1_054_576 / 1_054_576 with energies 1382 / "
		+ "1392 and changed[0] 1; the 16x1 row level at 1_049_887 with (0,0) at 1405 and the others at 1378, total "
		+ "16 ONE + 20_976, energy 22_075 conserved and changed [1, 0]; got %s; %s; %s") % [still, moved, row]
	return H.result("pooling_floor_and_marks", still_ok and moved_ok and row_ok, msg)


static func _test_full_cell_overflow() -> Dictionary:
	## A deficit cell with no slot for the pool's substances counts an
	## overflow and is skipped; the pool goes on to the next deficit cell.
	## 3x1 sealed: (0,0) air 3 ONE (mass 3774, thermal mass 905, energy 4143);
	## (1,0) six body portions of iron ONE / 100 = 10_485 (owners
	## OWNER_BODY_BASE + k), room ONE - 62_910 = 985_666, no gas, at ambient
	## (C 985_666); (2,0) empty (C ONE). p = mul_div(3 ONE, ONE, 3_082_818) =
	## 1_069_973; targets 1_069_973, (1_069_973 * 985_666) >> 20 = 1_005_779
	## and 1_069_973; deltas 2_075_755, -1_005_779 and -1_069_973. (1,0)
	## cannot take air (overflow 1) and is dropped, so D is (2,0)'s 1_069_973
	## alone; (0,0) gives 2_075_755 (mass 2490, thermal mass 597) with
	## mul_div(4143, 597, 905) = 2733 and keeps 1410; (2,0) takes
	## mul_div(1_069_973, 2_075_755, 1_069_973) = 2_075_755, the whole pool,
	## with 2733. After: (0,0) 1_069_973 at 1410, (1,0) six portions and no
	## gas, (2,0) 2_075_755 at 2733, overflow_count 1, air total 3 ONE.
	## Break: add to (1,0) anyway (the amount vanishes), or stop at the first
	## ineligible cell ((2,0) empty).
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
	## ONE + steam 10 quanta (energy 2760, thermal mass 603 + 0), the other
	## fifteen air ONE. ΣQ 17 ONE + 10 over 16 ONE gives p = 1_114_112 (the
	## ten quanta fall to the floor), (0,0) 983_050 above target and every
	## other cell 65_536 below (D 983_040). (0,0) gives air (2 ONE * 983_050)
	## / (2 ONE + 10) = 983_045 (mass 1179, thermal mass 282) with
	## mul_div(2760, 282, 603) = 1290 and steam (10 * 983_050) / (2 ONE + 10)
	## = 4 with thermal mass 0 and no energy; the pool holds air 983_045 +
	## steam 4, 983_049 in all. Each deficit cell takes mul_div(65_536,
	## 983_049, 983_040) = 65_536 of the pool mix, per substance mul_div(give,
	## held, pool_left): the steam share floors to 0 while the pool holds
	## more than 4 * 65_536, so cells 1 to 12 receive air 65_535 and no steam
	## (the first: 65_536 * 983_045 / 983_049); cell 13 finds air 196_625 +
	## steam 4 and takes steam 1 (1.33) and air 65_534; cell 14 (131_091 + 3)
	## steam 1 and air 65_534; cell 15 (65_557 + 2) steam 1 and air 65_534;
	## the pool's air 23 and steam 1 return to (0,0). After: steam [7, 0 x 12,
	## 1, 1, 1] (total 10), air (0,0) 1_114_130, cells 1 to 12 1_114_111, cells
	## 13 to 15 1_114_110 (total 17 ONE), energies pinned by replay [1470,
	## 1460, 1460, 1460, 1461, 1461, 1462, 1462, 1463, 1463, 1464, 1464, 1466,
	## 1468, 1470, 1476] (total 2760 + 15 * 1378 = 23_430), both chunks marked
	## (every deficit received 65_535 > 5242). Break: drop a share that
	## floors to zero (steam total 6), or hand the trace whole to the last
	## cell (cell 15 steam 4).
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
	var expected_energy := PackedInt64Array([1470, 1460, 1460, 1460, 1461, 1461, 1462, 1462, 1463, 1463, 1464, 1464,
		1466, 1468, 1470, 1476])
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
	## with air ONE; (0,1) air ONE (C ONE, 1378); (1,1) sand ONE / 4 (mass
	## 655_360, thermal mass 131_071) + air 786_432 (thermal mass 226): room
	## 786_432, C 786_432, energy e_ambient(131_297) = 601_094; (0,2) air 4 ONE
	## (thermal mass 1207, energy 5525); (1,2) air ONE. p = ONE: (0,2) gives 3
	## ONE (mass 3774, thermal mass 905) with mul_div(5525, 905, 1207) = 4142
	## and keeps 1383; nothing is in deficit; C_exit = 1_835_008. (0,1) takes
	## mul_div(3 ONE, ONE, 1_835_008) = 1_797_558 and first gives min(1_797_558,
	## ONE) = ONE, its whole air with 1378, to the sky; the delivered
	## 1_797_558 has thermal mass 517, so it carries mul_div(4142, 517, 905)
	## = 2366: air 1_797_558 at 2366, which is e_ambient(517) exactly, so
	## refreshed it has tau ONE and pressure 1_797_558. (1,1) takes
	## mul_div(3 ONE, 786_432, 1_835_008) = 1_348_169 of the pool's 1_348_170
	## and first gives its whole air 786_432 with mul_div(601_094, 226,
	## 131_297) = 1034; the delivery's thermal mass 388 is the pool's, so it
	## carries the remaining 1776: air 1_348_169 at 601_094 - 1034 + 1776 =
	## 601_836; refreshed, tau 1_048_574 and pressure mul_div(1_348_169, ONE,
	## 786_430) = 1_797_563. The pool's last quantum of air is booked as left
	## with no energy: left[AIR] 1_835_009 with energy_left 2412, nothing
	## entered, (0,2) ONE at 1383 and (1,2) ONE at 1378, energy before,
	## 612_131, equal to after plus left. A second run after refresh_all
	## pools the exits' surplus 748_982 + 561_739 and the 3791 that (0,2)'s
	## kept energy remainder reads as surplus (tau 1_044_785) and pushes it
	## out the same way; pinned by replay: (0,1) ONE at 1373, (1,1) air
	## 786_430 at 601_100, (0,2) 1_044_785 at 1383, left[AIR] 1_314_512 with
	## energy 1729, the air in the world plus both lefts 9_175_040 and the
	## energy likewise 612_131. Break: split the pool equally among the exits
	## ((0,1) at 1_572_864), or drop the cap at what an exit cell holds
	## ((0,1) gives 1_797_558 of ONE: a negative amount).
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
	var below_1 := (w.gas_quantity(w.idx(0, 2)) == ONE and w.energy[w.idx(0, 2)] == 1383
		and w.gas_quantity(w.idx(1, 2)) == ONE and w.energy[w.idx(1, 2)] == 1378)
	var books_1 := H.total_energy(w) + ledger.energy_left
	field.refresh_all(w, p)
	var p_a := field.pressure(top_left)
	var p_b := field.pressure(top_right)
	var ledger_2 := GasLedger.new()
	pooling.run(w, p, field, H.awake(w), ledger_2)
	var left_2: int = ledger_2.left.get(H.AIR, 0)
	var second_ok := (w.gas_quantity(top_left) == ONE and w.energy[top_left] == 1373
		and w.gas_quantity(top_right) == 786_430 and w.energy[top_right] == 601_100
		and w.gas_quantity(w.idx(0, 2)) == 1_044_785 and w.energy[w.idx(0, 2)] == 1383 and left_2 == 1_314_512
		and ledger_2.energy_left == 1729 and H.total_amount(w, H.AIR) + left_1 + left_2 == 9_175_040
		and H.total_energy(w) + energy_1 + ledger_2.energy_left == e0)
	var ok := (e0 == 612_131 and e_sand_0 == 601_094 and first_a == 1_797_558 and first_b == 1_348_169
		and first_e_a == 2366 and first_e_b == 601_836 and p_a == 1_797_558 and p_b == 1_797_563 and left_1 == 1_835_009
		and energy_1 == 2412 and entered_1 == 0 and below_1 and books_1 == e0 and second_ok)
	var msg := ("expected energy 612_131 with the sand cell at 601_094, then after run 1 (0,1) 1_797_558 at 2366 and "
		+ "(1,1) 1_348_169 at 601_836, pressures 1_797_558 / 1_797_563, left[AIR] 1_835_009 with energy 2412, nothing "
		+ "entered, the row below ONE at 1383 and ONE at 1378, energy after plus left equal to before, and the "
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
	## each, C_exit 2 ONE); (0,2) air 2 ONE + steam 3 (energy 2760); (1,2)
	## air ONE. p = ONE: (0,2) is 1_048_579 above target and gives air (2 ONE
	## * 1_048_579) / 2_097_155 = 1_048_577 (thermal mass 301) with
	## mul_div(2760, 301, 603) = 1377 and steam (3 * 1_048_579) / 2_097_155 =
	## 1 with no energy, keeping air 1_048_575 + steam 2 at 1383; the pool
	## holds 1_048_578. Each exit's share is mul_div(1_048_578, ONE, 2 ONE) =
	## 524_289. (0,1) gives 524_289 of its air (thermal mass 150) to the sky
	## with mul_div(1378, 150, 301) = 686 and takes air mul_div(524_289,
	## 1_048_577, 1_048_578) = 524_288 and steam mul_div(524_289, 1,
	## 1_048_578) = 0 with mul_div(1377, 150, 301) = 686: air 1_048_575 at
	## 1378, no steam. (1,1) gives 524_289 with 686 and takes air
	## mul_div(524_289, 524_289, 524_290) = 524_288 and steam 0; its thermal
	## mass 150 is the pool's, so it takes the remaining 691: air 1_048_575 at
	## 1383. The pool's air 1 and steam 1 (thermal mass 0, energy 0) are
	## booked as left: left[AIR] 1_048_579, left[STEAM] 1, energy_left 1372;
	## steam in the world 2 plus left 1 is 3, air in the world 6_291_453 plus
	## left is 7 ONE, energy before 9650 equals after plus left, (0,1) has
	## count 1. Break: hand the trace to the last exit cell ((1,1) steam 1,
	## no steam left), or skip the discard (a quantum of steam lost).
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
		and H.gas_of(w, 1, 1, H.AIR) == 1_048_575 and w.energy[last] == 1383 and H.gas_of(w, 0, 2, H.STEAM) == 2
		and H.gas_of(w, 0, 2, H.AIR) == 1_048_575 and w.energy[source] == 1383 and left_air == 1_048_579
		and left_steam == 1 and ledger.energy_left == 1372 and steam_world + left_steam == 3 and air_books == 7 * ONE
		and H.total_energy(w) + ledger.energy_left == e0)
	var msg := ("expected energy 9650 before, (0,1) air 1_048_575 at 1378 with no steam (count 1), (1,1) air 1_048_575 "
		+ "at 1383 with no steam, (0,2) air 1_048_575 + steam 2 at 1383, left[AIR] 1_048_579, left[STEAM] 1, "
		+ "energy_left 1372, steam in the world plus left 3, air books 7 ONE, energy after plus left equal to "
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
	## (steam mass 125, thermal mass 62; cell thermal mass 363, energy 1661).
	## p = ONE: (0,3) is 209_715 above target and gives air (ONE * 209_715) /
	## 1_258_291 = 174_762 (mass 209, thermal mass 50) with mul_div(1661, 50,
	## 363) = 228, then over 1433 and thermal mass 251 + 62 = 313 steam
	## (209_715 * 209_715) / 1_258_291 = 34_952 (mass 20, thermal mass 10)
	## with mul_div(1433, 10, 313) = 45, keeping 1388; the pool holds 209_714
	## with 273. (0,2) is 629_146 below and takes min(629_146, 209_714), the
	## whole pool, with 273, then the rest 629_146 - 209_714 = 419_432 as
	## ambient air (thermal mass 120, energy_at 549): air 419_430 + 174_762 +
	## 419_432 = 1_013_624 + steam 34_952, exactly ONE of gas, at 549 + 273 +
	## 549 = 1371; entered[AIR] 419_432 with energy_entered 549, nothing left,
	## (0,1) untouched at air ONE (count 1), (0,3) air 873_814 + steam 174_763
	## (one quantum over its target: the floors' remainder stays, R1) at
	## 1388, steam total 209_715, energy before, 4966, equal to after minus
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
		and w.gas_quantity(low) == ONE and w.energy[low] == 1371 and entered_air == 419_432
		and ledger.energy_entered == 549 and ledger.left.is_empty() and ledger.energy_left == 0
		and H.gas_of(w, 0, 1, H.AIR) == ONE and w.count[top] == 1 and H.gas_of(w, 0, 3, H.AIR) == 873_814
		and H.gas_of(w, 0, 3, H.STEAM) == 174_763 and w.energy[bottom] == 1388 and H.total_amount(w, H.STEAM) == ONE / 5
		and H.total_energy(w) - ledger.energy_entered == e0)
	var msg := ("expected energy 4966 before, (0,2) air 1_013_624 + steam 34_952 (ONE of gas) at 1371, entered[AIR] "
		+ "419_432 with energy 549, nothing left, (0,1) air ONE with count 1, (0,3) air 873_814 + steam 174_763 at "
		+ "1388, steam total ONE / 5, energy after minus entered equal to before; got %d, (0,2) air %d + steam %d "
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
	## each portion with 686 and 720 (as in the top-exit test): the pool holds
	## ONE with 1406 over thermal mass 307; C_exit = 996_151 + ONE =
	## 2_044_727. With the full cell first, (0,1): its share mul_div(ONE,
	## 996_151, 2_044_727) = 510_845 is refused (overflow 1) and carried;
	## (1,1), the other exit, takes min(mul_div(ONE, ONE, 2_044_727) = 537_730
	## + 510_845, ONE) = 1_048_575: it gives 1_048_575 of its air ONE to the
	## sky with all its energy 1378 (thermal mass 301 is the cell's), keeping
	## one quantum, and takes mul_div(1_048_575, 524_288, ONE) = 524_287 of
	## each with the whole 1406 (thermal mass 150 + 157 = 307); the pool's
	## air 1 and steam 1 are booked as left with no energy: the full cell
	## untouched at air 996_151 (count 6, no steam, 209_064), the open cell
	## air 524_288 + steam 524_287 at 1406, left[AIR] ONE, left[STEAM] 1,
	## energy_left 1378, steam in the world 1_048_575 plus left 1 is ONE. With
	## the full cell last, (1,1): (0,1) takes its share 537_730, giving
	## 537_730 of its air (thermal mass 154) to the sky with mul_div(1378,
	## 154, 301) = 705 and receiving mul_div(537_730, 524_288, ONE) = 268_865
	## of each (thermal mass 77 + 80 = 157) with mul_div(1406, 157, 307) =
	## 719: air 779_711 + steam 268_865 at 1392; the full cell refuses the
	## remainder 510_845 (overflow 1) and the pool's air 255_423 + steam
	## 255_423 are booked as left with the pool's 687 shared by thermal mass,
	## mul_div(687, 73, 149) = 336 for the air and the rest 351 for the
	## steam: left[AIR] 793_153, left[STEAM] 255_423, energy_left 1392, the
	## steam in the world 793_153 plus the steam left ONE; the energy before,
	## 217_391, equals after plus left in both cases. Break: skip the slot
	## check on the exit path (the first case's full cell gives 510_845 of
	## its air before the failed delivery), or drop the discard (the second
	## case's left[STEAM] 0: 255_423 of steam vanishes).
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
		and w1.energy[open_1] == 1406 and left_air_1 == ONE and left_steam_1 == 1 and l1.energy_left == 1378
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
		and w2.energy[open_2] == 1392 and left_air_2 == 793_153 and left_steam_2 == 255_423 and l2.energy_left == 1392
		and steam_world_2 == 793_153 and steam_world_2 + left_steam_2 == ONE
		and H.total_energy(w2) + l2.energy_left == 217_391)
	var second_text := ("overflow %d, full cell air %d count %d at %d, open cell air %d + steam %d at %d, left[AIR] %d, "
		+ "left[STEAM] %d, energy_left %d, steam in the world %d, energy books %d") % [
			w2.overflow_count, H.gas_of(w2, 1, 1, H.AIR), w2.count[full_2], w2.energy[full_2],
			H.gas_of(w2, 0, 1, H.AIR), H.gas_of(w2, 0, 1, H.STEAM), w2.energy[open_2], left_air_2, left_steam_2,
			l2.energy_left, steam_world_2, H.total_energy(w2) + l2.energy_left]
	var msg := ("expected full first: overflow 1, the full cell at air 996_151 with six slots, no steam and 209_064, "
		+ "the open cell air 524_288 + steam 524_287 at 1406, left[AIR] ONE, left[STEAM] 1, energy_left 1378, steam "
		+ "books ONE, energy 217_391 before and after plus left; full last: overflow 1, the full cell at 996_151, the "
		+ "open cell air 779_711 + steam 268_865 at 1392, left[AIR] 793_153, left[STEAM] 255_423, energy_left 1392, "
		+ "steam in the world 793_153; got full first: %s; full last: %s") % [first_text, second_text]
	return H.result("pooling_full_exit_cell_overflows", first_ok and second_ok, msg)


static func _test_sealed_conserves_exactly() -> Dictionary:
	## R1's pool rule with the floors: a sealed body of 5 cells with air
	## quantities (3_000_001, 1_000_000, 1_000_000, 1_000_000, 1_000_000) at
	## capacity ONE each (at ambient: (0,0) mass 3599, thermal mass 863,
	## energy 3950; the others mass 1199, thermal mass 287, energy 1313; total
	## 9202). p = mul_div(7_000_001, ONE, 5_242_880) = floor(1_400_000.2) =
	## 1_400_000; targets (1_400_000 * ONE) >> 20 = 1_400_000 each; the
	## surplus cell gives 1_600_001 (mass 1919, thermal mass 460) with
	## mul_div(3950, 460, 863) = 2105 and keeps 1845; the four deficits of
	## 400_000 sum to 1_600_000 and each deficit cell takes mul_div(400_000,
	## 1_600_001, 1_600_000) = floor(400_000.25) = 400_000 (thermal mass 114)
	## with the pool's share of its energy: mul_div(2105, 114, 460) = 521,
	## then mul_div(1584, 114, 345) = 523 (the pool's 1_200_001 has thermal
	## mass 345), mul_div(1061, 114, 230) = 525, and the last 536, its
	## thermal mass being the pool's; the pool's leftover 1 returns to the
	## surplus cell with no energy (thermal mass 0 and nothing left), which
	## ends at 1_400_001: quantities [1_400_001, 1_400_000 x 4], energies
	## [1845, 1834, 1836, 1838, 1849], total quantity 7_000_001 and energy
	## 9202 before and after, chunk 0 marked. Break: let the last deficit
	## cell take the rest ((4,0) at 1_400_001), or drop the leftover (total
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
	var expected_e := PackedInt64Array([1845, 1834, 1836, 1838, 1849])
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
	## + 10_000 (1_058_576: mass 1269, thermal mass 304, energy 1391), cell 9
	## + 10_001 (mass 1270, thermal mass 304, energy 1391), cells 5 and 12
	## - 10_000 (1_038_576: mass 1246, thermal mass 299, energy 1368); two
	## deficit cells, because a single deficit cell takes mul_div(c, moved,
	## c) = moved and leaves nothing (the brief's one-deficit anchor cannot
	## leave a remainder). ΣQ 16 ONE + 1 gives p = ONE; deltas 10_000,
	## 10_001, -10_000, -10_000 and 0 elsewhere; D 20_000 against 20_001
	## moved. Cell 3 gives 10_000 (mass 11, thermal mass 2) with
	## mul_div(1391, 2, 304) = 9 and cell 9 gives 10_001 (mass 12, thermal
	## mass 2) with 9: the pool holds 20_001 with 18 over thermal mass 5
	## (mass 23: more than the shares' 2 + 2, the floors). Cell 5 takes
	## mul_div(10_000, 20_001, 20_000) = floor(10_000.5) = 10_000 (thermal
	## mass 2) with mul_div(18, 2, 5) = 7; cell 12 takes 10_000 with the rest
	## 11 (its thermal mass 2 is the pool's); the leftover 1 lands in cell 3
	## with no energy: quantities ONE + 1 at cell 3 and ONE everywhere else,
	## energies 1382 at cells 3 and 9, 1375 at cell 5, 1379 at cell 12, 1378
	## elsewhere, total 16 ONE + 1, energy 22_054 before and after, both
	## chunks marked (10_000 > 5242 given and received in each). Break: give
	## the remainder to the last deficit cell (cell 12 at ONE + 1), or to
	## the highest-index giver (cell 9).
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
		if cell == 3 or cell == 9:
			e = 1382
		elif cell == 5:
			e = 1375
		elif cell == 12:
			e = 1379
		expected_e.append(e)
	var ok := (e0 == 22_054 and p_body == ONE and q == expected_q and w.energy == expected_e
		and H.total_amount(w, H.AIR) == 16 * ONE + 1 and H.total_energy(w) == e0 and sleep.changed[0] == 1
		and sleep.changed[1] == 1)
	var msg := ("expected energy 22_054, p ONE, quantities %s, energies %s, total 16 ONE + 1, energy conserved, "
		+ "changed [1, 1]; got energy %d, p %d, quantities %s, energies %s, total %d, energy %d, changed [%d, %d]") % [
			str(expected_q), str(expected_e), e0, p_body, str(q), str(w.energy), H.total_amount(w, H.AIR),
			H.total_energy(w), sleep.changed[0], sleep.changed[1]]
	return H.result("pooling_remainder_to_lowest_giver", ok, msg)


static func _test_energy_follows_mass() -> Dictionary:
	## Energy moves by energy_share, in proportion to thermal mass (R2). 3x1
	## sealed: (0,0) air 2 ONE at 303 degrees absolute (thermal mass 603,
	## energy energy_at(603, 303 << 16) = 2854, tau mul_div(2760, ONE, 2854)
	## = 1_014_039, C 1_014_039); (1,0) and (2,0) air ONE / 2 at ambient
	## (thermal mass 150, energy 686, C ONE). ΣQ 3 ONE over ΣC 3_111_191 gives
	## p 1_060_216; targets (1_060_216 * 1_014_039) >> 20 = 1_025_295 and
	## 1_060_216 twice; deltas 1_071_857, -535_928, -535_928 (D 1_071_856).
	## (0,0) gives 1_071_857 (mass 1285, thermal mass 308) with
	## energy_share mul_div(2854, 308, 603) = 1457 and keeps 1397, which over
	## the thermal mass 295 of its remaining 1_025_296 reads temperature_q
	## 19_862_517 (303.08 degrees: the giver keeps its temperature). (1,0)
	## takes mul_div(535_928, 1_071_857, 1_071_856) = 535_928 (thermal mass
	## 154) with mul_div(1457, 154, 308) = 728; (2,0) takes 535_928 with the
	## rest 729 (its thermal mass 154 is the pool's); the pool's quantum
	## returns to (0,0) with no energy. After: quantities [1_025_296,
	## 1_060_216, 1_060_216], energies [1397, 1414, 1415], the body's energy
	## 4226 unchanged to the quantum, the receivers at temperature_q
	## 19_445_068 and 19_458_820 (296.7 and 296.9 degrees: half their gas
	## came from the hot cell). Break: move energy by quantity (mul_div(2854,
	## 1_071_857, 2 ONE) = 1458 leaves (0,0)), or deliver the pool's energy
	## without the floor's order (728 / 728 and 1 returned).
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
	## Ambient air entering a sky body's deficit cell is booked with the
	## energy of its thermal mass at ambient. 1x3: (0,0) sky with air ONE;
	## (0,1) air ONE; (0,2) air ONE - 100_000 = 948_576 (mass 1138, thermal
	## mass 273, energy 1249). p = ONE: no surplus, (0,2) 100_000 below; the
	## pool is empty, so the whole deficit enters as ambient air with
	## energy_at(thermal_mass_of(100_000, air), T_AMBIENT_Q): mass (100_000 *
	## 1258) >> 20 = 119, thermal mass (119 * 251_658) >> 20 = 28, energy
	## (28 * 19_202_048) >> 22 = 128. After: (0,2) air ONE at 1249 + 128 =
	## 1377, entered[AIR] 100_000 with energy_entered 128, nothing left,
	## energy after minus entered equal to the 4005 before, chunk 0 marked
	## (100_000 > 5242). Break: book the energy as e_ambient of the filled
	## cell less the cell's (129).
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
	var ok := (e_low_0 == 1249 and e0 == 4005 and w.thermal_mass_of(100_000, H.AIR, p) == 28
		and w.mass_of(100_000, H.AIR, p) == 119 and H.gas_of(w, 0, 2, H.AIR) == ONE and w.energy[low] == 1377
		and entered_air == 100_000 and ledger.energy_entered == 128 and ledger.left.is_empty() and ledger.energy_left == 0
		and H.total_energy(w) - ledger.energy_entered == e0 and sleep.changed[0] == 1)
	var msg := ("expected (0,2) from 1249 (energy 4005 in all), mass 119 and thermal mass 28 for 100_000 of air, then "
		+ "(0,2) air ONE at 1377, entered[AIR] 100_000 with energy 128, nothing left, energy after minus entered equal "
		+ "to before, changed[0] 1; got %d (%d), mass %d thermal mass %d, then air %d at %d, entered[AIR] %d energy "
		+ "%d, left %s energy %d, energy books %d, changed[0] %d") % [
			e_low_0, e0, w.mass_of(100_000, H.AIR, p), w.thermal_mass_of(100_000, H.AIR, p), H.gas_of(w, 0, 2, H.AIR),
			w.energy[low], entered_air, ledger.energy_entered, str(ledger.left), ledger.energy_left,
			H.total_energy(w) - ledger.energy_entered, sleep.changed[0]]
	return H.result("pooling_sky_entered_energy", ok, msg)


static func _test_sky_rest_after_floors() -> Dictionary:
	## A sky deficit cell's ambient rest is its deficit less what the pool
	## delivered, so the floors of a mixed delivery do not leave it short of
	## its target. 1x4: (0,0) sky with air ONE; (0,1) air ONE; (0,2) air ONE -
	## 100_001 = 948_575 (mass 1138, thermal mass 273, energy 1249); (0,3) air
	## ONE + steam 300_000 (steam mass 179, thermal mass 89; cell thermal mass
	## 390, energy 1785; total 5790). p = ONE: (0,3) is 300_000 above target
	## and gives air mul_div(ONE, 300_000, 1_348_576) = 233_262 (mass 279,
	## thermal mass 66) with mul_div(1785, 66, 390) = 302, then over 1483 and
	## thermal mass 234 + 89 = 323 steam mul_div(300_000, 300_000, 1_348_576)
	## = 66_737 (mass 40, thermal mass 20) with mul_div(1483, 20, 323) = 91,
	## keeping air 815_314 + steam 233_263 at 1392; the pool holds 299_999
	## with 393 over thermal mass 86. (0,2) is 100_001 below and asks for
	## min(100_001, 299_999) = 100_001: it receives air mul_div(100_001,
	## 233_262, 299_999) = 77_755 and steam mul_div(100_001, 66_737, 299_999)
	## = 22_245, 100_000 in all (thermal mass 22 + 6 = 28) with mul_div(393,
	## 28, 86) = 127, and the rest 100_001 - 100_000 = 1 enters as ambient air
	## with energy_at(0, T_AMBIENT_Q) = 0: air 1_026_331 + steam 22_245,
	## exactly ONE of gas, at 1376; entered[AIR] 1 with energy_entered 0. The
	## exit (0,1) takes the pool's 199_999: it gives 199_999 of its air
	## (thermal mass 57) to the sky with mul_div(1378, 57, 301) = 260 and
	## takes air 155_507 + steam 44_492 with the remaining 266 (their thermal
	## mass 44 + 13 is the pool's): air 1_004_084 + steam 44_492 at 1384;
	## left[AIR] 199_999 with energy_left 260, no steam left, steam total
	## 300_000, the air in the world plus left less entered 4_094_303, the
	## energy likewise 5790, chunk 0 marked. Break: take the rest from the
	## asked-for give instead of what arrived (nothing enters and (0,2) ends
	## one quantum short of its target).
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
		and w.gas_quantity(low) == ONE and w.energy[low] == 1376 and entered_air == 1 and ledger.energy_entered == 0
		and H.gas_of(w, 0, 3, H.AIR) == 815_314 and H.gas_of(w, 0, 3, H.STEAM) == 233_263 and w.energy[bottom] == 1392
		and H.gas_of(w, 0, 1, H.AIR) == 1_004_084 and H.gas_of(w, 0, 1, H.STEAM) == 44_492 and w.energy[top] == 1384
		and left_air == 199_999 and not ledger.left.has(H.STEAM) and ledger.energy_left == 260
		and H.total_amount(w, H.STEAM) == 300_000 and air_books == 4 * ONE - 100_001 and energy_books == e0
		and sleep.changed[0] == 1)
	var msg := ("expected energy 5790 before, (0,2) air 1_026_331 + steam 22_245 (ONE of gas) at 1376, entered[AIR] 1 "
		+ "with energy 0, (0,3) air 815_314 + steam 233_263 at 1392, (0,1) air 1_004_084 + steam 44_492 at 1384, "
		+ "left[AIR] 199_999 with energy 260 and no steam, steam total 300_000, air books 4 ONE - 100_001, energy "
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
	## ONE + 3276 (band 5242) beside (1,0) air 655_360 - 3276 = 652_084: ΣQ =
	## ΣC, so p = ONE and the deltas are 3276 and -3276, the sand cell's
	## exactly at its band, the air cell's inside its own: nothing moves and
	## nothing is marked. With ONE + 3277 and 652_083 the deltas are 3277 and
	## -3277, one quantum past the sand cell's band: (0,0) gives 3277 (mass 3,
	## thermal mass 0, so no energy) and (1,0) takes it: ONE / 655_360 with
	## the energies unchanged (1382 and 900_947), chunk 0 marked by the taker
	## (3277 > its band 3276; the giver's 3277 is under its 5242). Break:
	## trigger at the band (the first case moves), or band every cell at
	## 5242 (the second case does not trigger).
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
		and p_body == ONE and w.gas_quantity(0) == ONE + 3276 and w.gas_quantity(1) == 652_084 and sleep.changed[0] == 0)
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
		and w2.energy[0] == 1382 and w2.energy[1] == 900_947 and sleep2.changed[0] == 1)
	var moved := "p %d, %d / %d, energies %d / %d, changed[0] %d" % [
		p_body2, w2.gas_quantity(0), w2.gas_quantity(1), w2.energy[0], w2.energy[1], sleep2.changed[0]]
	var msg := ("expected a free sand cell of capacity 655_360 and band 3276 at p ONE with ONE + 3276 / 652_084 "
		+ "unchanged and changed[0] 0; then p ONE, ONE / 655_360 with energies 1382 / 900_947 and changed[0] 1; "
		+ "got %s; %s") % [still, moved]
	return H.result("pooling_trigger_band_quanta", still_ok and moved_ok, msg)


static func _test_orientation() -> Dictionary:
	## A body with one surplus and one deficit cell swapped in index order
	## gives the mirrored result. 3x1 sealed at ambient: air (ONE + 40_000,
	## ONE + 20_000, ONE), the first with mass 1306, thermal mass 313 and
	## energy 1432, the middle 1405, the last 1378: p = ONE + 20_000, deltas
	## 20_000, 0, -20_000, so the middle cell takes no part. (0,0) gives
	## 20_000 (mass 23, thermal mass 5) with mul_div(1432, 5, 313) = 22 and
	## (2,0) takes it all with 22: quantities 1_068_576 each, energies [1410,
	## 1405, 1400], touched [0, 2]. Reversed, (ONE, ONE + 20_000, ONE +
	## 40_000): energies [1400, 1405, 1410], touched [2, 0]; chunk 0 marked
	## both ways. Break: let the delivery order or the return depend on the
	## cell index in a non-mirrored way (both are single cells here, so a
	## break would show as unequal energies).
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
	var ok := (p_body == ONE + 20_000 and q == level and e == PackedInt64Array([1410, 1405, 1400])
		and touched == PackedInt32Array([0, 2]) and q2 == level and e2 == PackedInt64Array([1400, 1405, 1410])
		and touched2 == PackedInt32Array([2, 0]) and sleep.changed[0] == 1 and sleep2.changed[0] == 1)
	var msg := ("expected p ONE + 20_000, quantities %s both ways, energies [1410, 1405, 1400] then [1400, 1405, 1410], "
		+ "touched [0, 2] then [2, 0], changed[0] 1 both ways; got p %d, quantities %s / %s, energies %s / %s, "
		+ "touched %s / %s, changed [%d, %d]") % [
			str(level), p_body, str(q), str(q2), str(e), str(e2), str(touched), str(touched2), sleep.changed[0],
			sleep2.changed[0]]
	return H.result("pooling_orientation", ok, msg)
