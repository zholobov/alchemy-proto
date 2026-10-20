class_name TestGasPoolingF
extends RefCounted
## Unit tests for GasPoolingF and GasLedgerF: levelling a body of free cells to
## one pressure with pooled composition and energy, the sky as source and
## sink, the body-level chunk gate, the out-of-band trigger, the MOVE_EPS
## floor on the cells that take part and the mark threshold (gas design
## 4.2 and 9.1).

const H := preload("res://tests/unit/cell_test_helpers_f.gd")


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
		_test_sky_trace_lands_in_last_exit_cell(),
		_test_sky_deficit_takes_pool_first(),
		_test_full_exit_cell_overflows(),
	]


static func _f(v: float) -> String:
	## Float for a result message: six decimals, trailing zeros trimmed
	## (GDScript's % operator has no %g).
	return String.num(v, 6)


static func _gas(world: CellWorldF, x: int, y: int, sub: int, amt: float) -> void:
	## Adds amt of sub as gas at (x, y).
	world.add_portion(world.idx(x, y), sub, amt, CellWorldF.OWNER_GAS)


static func _gas_of(world: CellWorldF, cell: int, sub: int) -> float:
	## Quantity of one gas substance in cell, 0 when absent.
	var s := world.find_portion(cell, sub, CellWorldF.OWNER_GAS)
	return 0.0 if s < 0 else world.amount[cell * CellWorldF.SLOTS + s]


static func _no_negative(world: CellWorldF) -> bool:
	## Whether no slot holds a negative amount.
	for i in range(world.cell_count * CellWorldF.SLOTS):
		if world.amount[i] < 0.0:
			return false
	return true


static func _test_levels_two_cells() -> Dictionary:
	## 2x1 sealed, air 2.0 beside nothing, both at ambient (C 1 each): P = 2 /
	## 2 = 1, (0,0) is 1.0 above target and (1,0) 1.0 below; the whole surplus
	## pools and lands in (1,0): 1.0 / 1.0 (within 1e-6), air total 2, chunk 0
	## marked. A second tick (sleep and field begin_tick, refresh_all) finds
	## both cells at target: nothing moves and nothing is marked. Break: skip
	## the deficit side (2 / 0), or mark unchanged cells (changed[0] 1 after
	## the second run).
	var w := CellWorldF.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2.0)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var sleep := H.awake(w)
	var ledger := GasLedgerF.new()
	GasPoolingF.new().run(w, p, field, sleep, ledger)
	var a := w.gas_quantity(0)
	var b := w.gas_quantity(1)
	var total := H.total_amount(w, H.AIR)
	var marked := sleep.changed[0]
	sleep.begin_tick()
	field.begin_tick()
	field.refresh_all(w, p)
	GasPoolingF.new().run(w, p, field, sleep, ledger)
	var a2 := w.gas_quantity(0)
	var b2 := w.gas_quantity(1)
	var marked_again := sleep.changed[0]
	var ok := (H.near(a, 1.0, 1e-6) and H.near(b, 1.0, 1e-6) and H.near(total, 2.0, 1e-6) and marked == 1
		and H.near(a2, 1.0, 1e-6) and H.near(b2, 1.0, 1e-6) and marked_again == 0)
	var msg := ("expected 1 / 1 with air total 2 and changed[0] 1 after one run, then 1 / 1 and changed[0] 0 after "
		+ "a second tick; got %s / %s, total %s, changed[0] %d, then %s / %s, changed[0] %d") % [
			_f(a), _f(b), _f(total), marked, _f(a2), _f(b2), marked_again]
	return H.result("pooling_levels_two_cells", ok, msg)


static func _test_hot_cell_holds_less() -> Dictionary:
	## The target is P * C, not P * room. 2x1 sealed: (0,0) air 1.4 at ambient
	## (C 1); (1,0) sand 0.2 at 313 degrees: room 0.8, tau = 293 / 586 = 0.5, C
	## 0.4, thermal mass 0.2 * 2.5 * 0.2 = 0.1. P = 1.4 / 1.4 = 1, so (0,0)
	## keeps 1.0 and (1,0) takes 0.4 (within 1e-5). The air arrives at 20 with
	## thermal mass 0.4 * 0.0012 * 0.24 = 0.0001152: T = (0.1 * 313 + 0.0001152
	## * 20) / 0.1001152 = 312.6629 (within 0.01). Refreshed, the slightly
	## cooler cell has tau 0.500288 and C 0.400230, so its pressure is 0.999425
	## (within 1e-5), within PRESSURE_EPS of 1. Break: use room instead of
	## capacity for the target ((1,0) takes 0.667 and ends at pressure 1.67).
	var w := CellWorldF.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.4)
	var hot := w.idx(1, 0)
	w.add_portion(hot, H.SAND, 0.2, CellWorldF.OWNER_POWDER)
	w.temperature[hot] = 313.0
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	GasPoolingF.new().run(w, p, field, H.awake(w), GasLedgerF.new())
	var a := w.gas_quantity(0)
	var b := w.gas_quantity(hot)
	var t := w.temperature[hot]
	field.refresh_all(w, p)
	var pressure := field.pressure(hot)
	var ok := (H.near(a, 1.0, 1e-5) and H.near(b, 0.4, 1e-5) and H.near(t, 312.6629, 0.01)
		and H.near(pressure, 0.999425, 1e-5) and H.near(pressure, 1.0, GasPassF.PRESSURE_EPS))
	var msg := ("expected 1 / 0.4, the hot cell at 312.6629 and its refreshed pressure 0.999425 (within "
		+ "PRESSURE_EPS of 1); got %s / %s, %s degrees, pressure %s") % [_f(a), _f(b), _f(t), _f(pressure)]
	return H.result("pooling_hot_cell_holds_less", ok, msg)


static func _test_composition_and_pool_temperature() -> Dictionary:
	## The pool carries the surplus cells' composition and energy. 2x1 sealed:
	## (0,0) air 1.0 + steam 1.0 at 60 degrees (tau = 293 / 333 = 0.879880, C
	## 0.879880); (1,0) empty at 20 (C 1). P = 2 / 1.879880 = 1.063898; (0,0)'s
	## target is P * C = 2 - P = 0.936102, so it gives 1.063898 / 2 = 0.531949 of
	## each portion: (0,0) air 0.468051 + steam 0.468051, (1,0) air 0.531949 +
	## steam 0.531949 (within 1e-5). The pool's temperature is 60 (all its
	## energy came from (0,0)), so the empty cell ends at 60 (within 0.01) and
	## (0,0) stays at 60; energy is conserved within 1e-6. A second run after
	## refresh_all (both at 60, C 0.879880 each, P = 2 / 1.759760 = 1.136519,
	## targets 1.0 each) moves 0.063898 back: both cells at quantity 1.0 (within
	## 1e-5). Break: take the surplus from the first gas slot only ((1,0) all
	## air), or deliver at the receiving cell's own temperature ((1,0) at 20).
	var w := CellWorldF.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 0, H.STEAM, 1.0)
	w.temperature[0] = 60.0
	var e0 := H.total_energy(w, p)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	GasPoolingF.new().run(w, p, field, H.awake(w), GasLedgerF.new())
	var a_air := _gas_of(w, 0, H.AIR)
	var a_steam := _gas_of(w, 0, H.STEAM)
	var b_air := _gas_of(w, 1, H.AIR)
	var b_steam := _gas_of(w, 1, H.STEAM)
	var t_a := w.temperature[0]
	var t_b := w.temperature[1]
	var e1 := H.total_energy(w, p)
	field.refresh_all(w, p)
	GasPoolingF.new().run(w, p, field, H.awake(w), GasLedgerF.new())
	var a2 := w.gas_quantity(0)
	var b2 := w.gas_quantity(1)
	var ok := (H.near(a_air, 0.468051, 1e-5) and H.near(a_steam, 0.468051, 1e-5) and H.near(b_air, 0.531949, 1e-5)
		and H.near(b_steam, 0.531949, 1e-5) and H.near(t_b, 60.0, 0.01) and H.near(t_a, 60.0, 0.01)
		and H.near(e1, e0, 1e-6) and H.near(a2, 1.0, 1e-5) and H.near(b2, 1.0, 1e-5))
	var msg := ("expected (0,0) air 0.468051 + steam 0.468051 at 60, (1,0) air 0.531949 + steam 0.531949 at 60, "
		+ "energy %s conserved, then quantities 1 / 1 after a second run; got air %s + steam %s at %s, air %s + "
		+ "steam %s at %s, energy %s, then %s / %s") % [
			_f(e0), _f(a_air), _f(a_steam), _f(t_a), _f(b_air), _f(b_steam), _f(t_b), _f(e1), _f(a2), _f(b2)]
	return H.result("pooling_composition_and_pool_temperature", ok, msg)


static func _body_mean(field: GasFieldF) -> float:
	## The field's quantity over its capacity, summed over every cell: the
	## body pressure of a world that is one sealed body.
	var sum_q := 0.0
	var sum_c := 0.0
	for cell in range(field.cell_count):
		sum_q += field.quantity[cell]
		sum_c += field.capacity[cell]
	return sum_q / sum_c


static func _worst_offset(field: GasFieldF, mean: float) -> float:
	## The largest distance of a cell's cached pressure from mean.
	var worst := 0.0
	for cell in range(field.cell_count):
		worst = maxf(worst, absf(field.pressure(cell) - mean))
	return worst


static func _test_sealed_conserves() -> Dictionary:
	## Repeated pooling of a sealed 4x4 body creates and loses nothing and,
	## with the trigger rule, levels the body in the refreshed frame too: air
	## 2.0 at (0,0), steam 0.5 at 80 degrees at (3,3), air 1.0 in the other 14
	## cells; five runs, refresh_all after each. Air stays 16.0 to one part in
	## 1e6 (three runs rewrite its fifteen float32 amounts near 1.04, each
	## store rounding by at most 2^-24: a bound of 2.7e-6, measured 2e-6, the
	## float32 rounding gas_trace_loss_bounded also allows), steam 0.5 within
	## 1e-6, energy within 1e-6 of its start 16 * 0.00576 + 0.00015 * 80 =
	## 0.10416, no amount goes negative, and after every run each cell's
	## quantity over the capacity the run read is within PRESSURE_EPS of the P
	## it used (a body levelled in its own frame). Run 1 reads tau 293 / 353 =
	## 0.830028 at (3,3): P = 16.5 / 15.830028 = 1.042323; (0,0) gives
	## 0.957677, each air cell takes 0.042323 and the corner, the last deficit
	## cell, the pool's remainder 0.365157 of air at 20, cooling to (0.00015 *
	## 80 + 0.000105165 * 20) / 0.000255165 = 55.2713 degrees (within 0.01).
	## Refreshed, its capacity is 0.892555 and its pressure 0.969305 under the
	## body mean 1.038222: 0.068917 out (within 1e-4) while the fifteen air
	## cells sit 0.004101 over. That deficit is out of band, so run 2 triggers:
	## every air cell gives its 0.004101 (touched, under the mark threshold)
	## and the corner takes 0.061512 more air, cooling to 52.98; refreshed it
	## is 0.006833 under the mean 1.037813, still out of band, so run 3 moves
	## 0.006141 the same way (52.77 degrees), after which the corner is
	## 0.000638 under the mean 1.037774 and nothing triggers in runs 4 and 5.
	## After the fifth run and a refresh every cell's field.pressure is within
	## PRESSURE_EPS of the refreshed body mean. Break: use a surplus-only
	## trigger (the corner stays 7 percent under after five runs).
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	for cell in range(w.cell_count):
		w.add_portion(cell, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	_gas(w, 0, 0, H.AIR, 1.0)
	var corner := w.idx(3, 3)
	w.amount[corner * CellWorldF.SLOTS] = 0.0
	w.compact(corner)
	_gas(w, 3, 3, H.STEAM, 0.5)
	w.temperature[corner] = 80.0
	var e0 := H.total_energy(w, p)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var conserved := true
	var snapshot_worst := 0.0
	var refreshed := PackedFloat32Array()
	var p_first := 0.0
	var t_first := 0.0
	for run in range(5):
		var p_body := _body_mean(field)
		GasPoolingF.new().run(w, p, field, H.awake(w), GasLedgerF.new())
		for cell in range(w.cell_count):
			snapshot_worst = maxf(snapshot_worst, absf(w.gas_quantity(cell) / field.capacity[cell] - p_body))
		if run == 0:
			p_first = p_body
			t_first = w.temperature[corner]
		field.refresh_all(w, p)
		refreshed.append(_worst_offset(field, _body_mean(field)))
		conserved = (conserved and H.near(H.total_amount(w, H.AIR), 16.0, 16.0 * 1e-6)
			and H.near(H.total_amount(w, H.STEAM), 0.5, 1e-6) and H.near(H.total_energy(w, p), e0, 1e-6)
			and _no_negative(w))
	var ok := (conserved and snapshot_worst <= GasPassF.PRESSURE_EPS and H.near(p_first, 1.042323, 1e-5)
		and H.near(t_first, 55.2713, 0.01) and H.near(refreshed[0], 0.068917, 1e-4)
		and refreshed[4] <= GasPassF.PRESSURE_EPS)
	var offsets := PackedStringArray()
	for off in refreshed:
		offsets.append(_f(off))
	var air := H.total_amount(w, H.AIR)
	var msg := ("expected air 16 (to one part in 1e6), steam 0.5 and energy %s conserved over five runs with no "
		+ "negative amount, every cell within PRESSURE_EPS of the P each run used (first P 1.042323, corner 55.2713 "
		+ "degrees after it), the refreshed worst offset 0.068917 after run 1 and within PRESSURE_EPS after run 5; got "
		+ "air %s (drift %s), steam %s, energy %s, conserved %s, snapshot worst offset %s, first P %s, corner %s "
		+ "degrees, refreshed worst offsets [%s]") % [
			_f(e0), _f(air), String.num_scientific(air - 16.0), _f(H.total_amount(w, H.STEAM)),
			_f(H.total_energy(w, p)), str(conserved), _f(snapshot_worst), _f(p_first), _f(t_first), ", ".join(offsets)]
	return H.result("pooling_sealed_conserves", ok, msg)


static func _test_sky_surplus_exits_through_top() -> Dictionary:
	## A sky body's surplus displaces the top layer (plan decision 3). 1x4
	## column: (0,0) sky holding air 1.0 (the boundary, not a member); (0,1),
	## (0,2), (0,3) air 1.0 and steam 1.0 added at (0,3), pressure 2. P = 1:
	## only (0,3) is above target, by 1.0, so it gives half of each portion
	## (air 0.5 + steam 0.5 left) into the pool at 20; nothing is below target,
	## so the pool's 1.0 goes out through the body's one sky-adjacent cell,
	## (0,1): it gives min(1.0, its quantity 1.0) of its own mix, air 1.0, to
	## the sky (ledger.left[AIR] 1.0 with energy 1 * 0.0012 * 0.24 * 20 =
	## 0.00576, within 1e-9) and receives the pool mix, air 0.5 + steam 0.5 at
	## 20. (0,2) is untouched at air 1.0 (count 1), nothing entered, the steam
	## total stays 1.0 and no steam is in the ledger. Break: discard the pool
	## (steam total 0.5), or skip the removal from the exit cell ((0,1) at
	## quantity 2).
	var w := CellWorldF.new(1, 4)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorldF.MASK_SKY
	for y in range(4):
		_gas(w, 0, y, H.AIR, 1.0)
	_gas(w, 0, 3, H.STEAM, 1.0)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var ledger := GasLedgerF.new()
	GasPoolingF.new().run(w, p, field, H.awake(w), ledger)
	var top := w.idx(0, 1)
	var mid := w.idx(0, 2)
	var bottom := w.idx(0, 3)
	var left_air: float = ledger.left.get(H.AIR, 0.0)
	var steam_total := H.total_amount(w, H.STEAM)
	var ok := (H.near(_gas_of(w, bottom, H.AIR), 0.5, 1e-6) and H.near(_gas_of(w, bottom, H.STEAM), 0.5, 1e-6)
		and H.near(_gas_of(w, mid, H.AIR), 1.0, 1e-6) and w.count[mid] == 1
		and H.near(_gas_of(w, top, H.AIR), 0.5, 1e-6) and H.near(_gas_of(w, top, H.STEAM), 0.5, 1e-6)
		and H.near(left_air, 1.0, 1e-9) and not ledger.left.has(H.STEAM) and H.near(ledger.energy_left, 0.00576, 1e-9)
		and ledger.entered.is_empty() and H.near(ledger.energy_entered, 0.0, 1e-12) and H.near(steam_total, 1.0, 1e-6))
	var msg := ("expected (0,3) air 0.5 + steam 0.5, (0,2) air 1 with count 1, (0,1) air 0.5 + steam 0.5, left[AIR] 1 "
		+ "with energy 0.00576 and no steam, nothing entered, steam total 1; got (0,3) air %s + steam %s, (0,2) air %s "
		+ "count %d, (0,1) air %s + steam %s, left[AIR] %s energy %s steam listed %s, entered %s energy %s, steam "
		+ "total %s") % [
			_f(_gas_of(w, bottom, H.AIR)), _f(_gas_of(w, bottom, H.STEAM)), _f(_gas_of(w, mid, H.AIR)), w.count[mid],
			_f(_gas_of(w, top, H.AIR)), _f(_gas_of(w, top, H.STEAM)), _f(left_air), String.num_scientific(ledger.energy_left),
			str(ledger.left.has(H.STEAM)), str(ledger.entered), String.num_scientific(ledger.energy_entered),
			_f(steam_total)]
	return H.result("pooling_sky_surplus_exits_through_top", ok, msg)


static func _test_sky_deficit_draws_ambient() -> Dictionary:
	## A sky body fills what its pool cannot with ambient air from outside.
	## 1x3 column: (0,0) sky with air 1.0; (0,1) air 1.0; (0,2) air 0.4. P = 1:
	## no cell is above target and (0,2) is 0.6 below, so it takes 0.6 of air
	## at 20 through add_with_energy: air 1.0 at 20, ledger.entered[AIR] 0.6
	## (within 1e-6, the float32 0.4) with energy 0.6 * 0.0012 * 0.24 * 20 =
	## 0.003456 (within 1e-9), nothing left. With (0,2) empty instead it gains
	## one air portion of 1.0 at 20 (count 1). Break: fill deficits from the
	## pool only ((0,2) stays at 0.4).
	var w := CellWorldF.new(1, 3)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorldF.MASK_SKY
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 1, H.AIR, 1.0)
	_gas(w, 0, 2, H.AIR, 0.4)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var ledger := GasLedgerF.new()
	GasPoolingF.new().run(w, p, field, H.awake(w), ledger)
	var low := w.idx(0, 2)
	var filled := _gas_of(w, low, H.AIR)
	var t := w.temperature[low]
	var entered_air: float = ledger.entered.get(H.AIR, 0.0)
	var w2 := CellWorldF.new(1, 3)
	w2.mask[w2.idx(0, 0)] = CellWorldF.MASK_SKY
	_gas(w2, 0, 0, H.AIR, 1.0)
	_gas(w2, 0, 1, H.AIR, 1.0)
	var field2 := GasFieldF.new(w2)
	field2.refresh_all(w2, p)
	GasPoolingF.new().run(w2, p, field2, H.awake(w2), GasLedgerF.new())
	var empty_filled := _gas_of(w2, low, H.AIR)
	var ok := (H.near(filled, 1.0, 1e-6) and H.near(t, 20.0, 1e-4) and H.near(entered_air, 0.6, 1e-6)
		and H.near(ledger.energy_entered, 0.003456, 1e-9) and ledger.left.is_empty()
		and H.near(ledger.energy_left, 0.0, 1e-12) and H.near(empty_filled, 1.0, 1e-6) and w2.count[low] == 1
		and H.near(w2.temperature[low], 20.0, 1e-4))
	var msg := ("expected (0,2) air 1 at 20, entered[AIR] 0.6 with energy 0.003456, nothing left; an empty (0,2) "
		+ "gaining air 1 at 20 with count 1; got air %s at %s, entered[AIR] %s energy %s, left %s energy %s; empty "
		+ "case air %s count %d at %s") % [
			_f(filled), _f(t), _f(entered_air), String.num_scientific(ledger.energy_entered), str(ledger.left),
			String.num_scientific(ledger.energy_left), _f(empty_filled), w2.count[low], _f(w2.temperature[low])]
	return H.result("pooling_sky_deficit_draws_ambient", ok, msg)


static func _test_sky_pinned_through_sleeping_cells() -> Dictionary:
	## A body is pooled whole as soon as one of its cells sits in an active
	## chunk, so a surplus at a sleeping body's active end still sees the sky
	## through the sleeping cells. 1x16 column: (0,0) sky; air 1.0 in rows 1 to
	## 14 and air 2.0 at (0,15); chunk 0 (rows 0 to 7) asleep, chunk 1 (rows 8
	## to 15) active. P = 1: (0,15) gives 1.0 into the pool; nothing is below
	## target; the exit cell (0,1) gives its own air 1.0 to the sky
	## (ledger.left[AIR] 1.0) and takes the pool's air 1.0. (0,15) ends at 1.0,
	## rows 2 to 14 stay 1.0, (0,1) is 1.0 again; chunk 1 is marked by the
	## surplus cell and chunk 0 by the exit cell, which swapped a full unit.
	## Break: pool only the cells of active chunks (P read from the active half
	## is 9 / 8 and (0,15) ends at 1.125, the ledger empty).
	var w := CellWorldF.new(1, 16)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorldF.MASK_SKY
	for y in range(1, 16):
		_gas(w, 0, y, H.AIR, 1.0)
	_gas(w, 0, 15, H.AIR, 1.0)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var sleep := H.half_awake(w, 0, 1)
	var ledger := GasLedgerF.new()
	GasPoolingF.new().run(w, p, field, sleep, ledger)
	var bottom := w.gas_quantity(w.idx(0, 15))
	var left_air: float = ledger.left.get(H.AIR, 0.0)
	var middle_ok := true
	for y in range(2, 15):
		middle_ok = middle_ok and w.gas_quantity(w.idx(0, y)) == 1.0
	var top := w.gas_quantity(w.idx(0, 1))
	var ok := (H.near(bottom, 1.0, 1e-6) and H.near(left_air, 1.0, 1e-9) and middle_ok and H.near(top, 1.0, 1e-6)
		and sleep.changed[1] == 1 and sleep.changed[0] == 1)
	var msg := ("expected (0,15) 1, left[AIR] 1, rows 2..14 unchanged at 1, (0,1) 1, changed [1, 1]; got (0,15) %s, "
		+ "left[AIR] %s, rows 2..14 unchanged %s, (0,1) %s, changed [%d, %d]") % [
			_f(bottom), _f(left_air), str(middle_ok), _f(top), sleep.changed[0], sleep.changed[1]]
	return H.result("pooling_sky_pinned_through_sleeping_cells", ok, msg)


static func _test_inactive_body_untouched() -> Dictionary:
	## A body with no cell in an active chunk is left alone. 16x1 row, two
	## chunks, a wall at (8,0) splitting two sealed bodies: air 2.0 at (0,0)
	## and nothing in (1..7,0); air 2.0 at (9,0) and nothing in (10..15,0);
	## chunk 0 active, chunk 1 asleep. The left body levels to P = 2 / 8 =
	## 0.25 in every cell; the right body keeps 2.0 at (9,0) and its six empty
	## cells. Break: flag every body ((9,0) at 2 / 7 = 0.285714).
	var w := CellWorldF.new(16, 1)
	var p := H.make_props()
	w.mask[w.idx(8, 0)] = CellWorldF.MASK_WALL
	_gas(w, 0, 0, H.AIR, 2.0)
	_gas(w, 9, 0, H.AIR, 2.0)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	GasPoolingF.new().run(w, p, field, H.half_awake(w, 1, 0), GasLedgerF.new())
	var left_ok := true
	for x in range(8):
		left_ok = left_ok and H.near(w.gas_quantity(w.idx(x, 0)), 0.25, 1e-6)
	var right_ok := w.gas_quantity(w.idx(9, 0)) == 2.0
	for x in range(10, 16):
		right_ok = right_ok and w.count[w.idx(x, 0)] == 0
	var msg := ("expected cells 0..7 at 0.25 and (9,0) still 2.0 beside six empty cells; got (0,0) %s, (7,0) %s, "
		+ "left level %s, (9,0) %s, right untouched %s") % [
			_f(w.gas_quantity(0)), _f(w.gas_quantity(7)), str(left_ok), _f(w.gas_quantity(w.idx(9, 0))), str(right_ok)]
	return H.result("pooling_inactive_body_untouched", left_ok and right_ok, msg)


static func _test_floor_and_marks() -> Dictionary:
	## A body is levelled only when some cell has |Q - P * C| > PRESSURE_EPS *
	## C; when levelled, every cell beyond MOVE_EPS * C gives or takes; a cell
	## is marked only when its change exceeds PRESSURE_EPS * C (gas design 9.1
	## rule 2). 2x1 sealed air 1.0 | 1.004: P = 1.002, (1,0) is 0.002 above
	## target and (0,0) 0.002 below, both inside the band of 0.005, so the
	## body is not levelled: nothing moves and chunk 0 is not marked. Air 1.0
	## | 1.012: P = 1.006, (1,0) is 0.006 above, out of band, so it gives 0.006
	## and both end at 1.006 (within 1e-6), chunk 0 marked. 16x1 sealed (two
	## chunks): (0,0) air 1.02, the other 15 cells 1.0: P = 16.02 / 16 =
	## 1.00125; (0,0)'s 0.01875 is out of band and each deficit 0.00125 is
	## above MOVE_EPS but under the mark threshold, so every cell ends at
	## 1.00125 (within 1e-6) with the air total 16.02 (within 1e-6, sixteen
	## float32 roundings), chunk 0 marked by the surplus cell and chunk 1
	## (cells 8 to 15, deficit cells only) not. Break: level a body whose
	## cells are all inside the band, at MOVE_EPS say (the 1.004 case moves),
	## let only the cells out of band take part (the 16x1 surplus stays put:
	## no eligible deficit cell), or mark every changed cell (changed[1] 1).
	var p := H.make_props()
	var w := CellWorldF.new(2, 1)
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.AIR, 1.004)
	var before_a := w.gas_quantity(0)
	var before_b := w.gas_quantity(1)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var sleep := H.awake(w)
	GasPoolingF.new().run(w, p, field, sleep, GasLedgerF.new())
	var still_ok := w.gas_quantity(0) == before_a and w.gas_quantity(1) == before_b and sleep.changed[0] == 0
	var still := "%s / %s, changed[0] %d" % [_f(w.gas_quantity(0)), _f(w.gas_quantity(1)), sleep.changed[0]]
	var w2 := CellWorldF.new(2, 1)
	_gas(w2, 0, 0, H.AIR, 1.0)
	_gas(w2, 1, 0, H.AIR, 1.012)
	var field2 := GasFieldF.new(w2)
	field2.refresh_all(w2, p)
	var sleep2 := H.awake(w2)
	GasPoolingF.new().run(w2, p, field2, sleep2, GasLedgerF.new())
	var moved_ok := (H.near(w2.gas_quantity(0), 1.006, 1e-6) and H.near(w2.gas_quantity(1), 1.006, 1e-6)
		and sleep2.changed[0] == 1)
	var moved := "%s / %s, changed[0] %d" % [_f(w2.gas_quantity(0)), _f(w2.gas_quantity(1)), sleep2.changed[0]]
	var w3 := CellWorldF.new(16, 1)
	_gas(w3, 0, 0, H.AIR, 1.02)
	for x in range(1, 16):
		_gas(w3, x, 0, H.AIR, 1.0)
	var field3 := GasFieldF.new(w3)
	field3.refresh_all(w3, p)
	var sleep3 := H.awake(w3)
	GasPoolingF.new().run(w3, p, field3, sleep3, GasLedgerF.new())
	var level_ok := true
	for cell in range(16):
		level_ok = level_ok and H.near(w3.gas_quantity(cell), 1.00125, 1e-6)
	var total := H.total_amount(w3, H.AIR)
	var row_ok := level_ok and H.near(total, 16.02, 1e-6) and sleep3.changed[0] == 1 and sleep3.changed[1] == 0
	var row := "(0,0) %s, (15,0) %s, level %s, total %s, changed [%d, %d]" % [
		_f(w3.gas_quantity(0)), _f(w3.gas_quantity(15)), str(level_ok), _f(total), sleep3.changed[0], sleep3.changed[1]]
	var msg := ("expected 1 / 1.004 unchanged with changed[0] 0; 1.006 / 1.006 with changed[0] 1; the 16x1 row level "
		+ "at 1.00125 with total 16.02 and changed [1, 0]; got %s; %s; %s") % [still, moved, row]
	return H.result("pooling_floor_and_marks", still_ok and moved_ok and row_ok, msg)


static func _test_full_cell_overflow() -> Dictionary:
	## A deficit cell with no slot for the pool's substances counts an overflow
	## and is skipped; the pool goes on to the next deficit cell. 3x1 sealed:
	## (0,0) air 3.0; (1,0) six body portions of iron 0.01 (owners
	## OWNER_BODY_BASE + k), room 0.94, no gas; (2,0) empty. P = 3 / 2.94 =
	## 1.020408; (1,0)'s deficit 0.959184 is ineligible (overflow 1), so D is
	## (2,0)'s 1.020408 alone and (2,0), the last deficit cell, takes all of
	## (0,0)'s surplus 1.979592: (0,0) 1.020408, (2,0) 1.979592 (within 1e-5),
	## (1,0) still six portions and no gas, air total 3 (within 1e-6). Break:
	## add to (1,0) anyway (the amount vanishes, total 2.04), or stop at the
	## first ineligible cell ((2,0) empty).
	var w := CellWorldF.new(3, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 3.0)
	var full := w.idx(1, 0)
	for k in range(CellWorldF.SLOTS):
		w.add_portion(full, H.IRON, 0.01, CellWorldF.OWNER_BODY_BASE + k)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	GasPoolingF.new().run(w, p, field, H.awake(w), GasLedgerF.new())
	var a := w.gas_quantity(0)
	var c := w.gas_quantity(w.idx(2, 0))
	var total := H.total_amount(w, H.AIR)
	var ok := (w.overflow_count == 1 and w.count[full] == 6 and w.gas_quantity(full) == 0.0
		and H.near(a, 1.020408, 1e-5) and H.near(c, 1.979592, 1e-5) and H.near(total, 3.0, 1e-6))
	var msg := ("expected overflow_count 1, the full cell with count 6 and gas 0, (0,0) 1.020408, (2,0) 1.979592, "
		+ "air total 3; got overflow_count %d, count %d gas %s, %s, %s, total %s") % [
			w.overflow_count, w.count[full], _f(w.gas_quantity(full)), _f(a), _f(c), _f(total)]
	return H.result("pooling_full_cell_overflow", ok, msg)


static func _test_trace_is_not_smeared_to_dust() -> Dictionary:
	## A trace in a surplus cell is not smeared into dust-sized shares (ruling
	## R15). 16x1 sealed: (0,0) air 2.0 + steam 1e-5, the other 15 cells air
	## 1.0: P = 17.00001 / 16 = 1.0625006, so (0,0) gives 0.9375094 / 2.00001 =
	## 46.875 percent of each portion into the pool, air 0.9375047 and steam
	## 4.6875e-6, and each of the 15 deficit cells is 0.0625006 below target.
	## A cell's share of a pool substance is its give times the substance's
	## part of what the pool still holds, so the k-th deficit cell's steam
	## share is 4.6875e-6 / (16 - k): 3.125e-7 for the first, under
	## AMOUNT_EPS and kept in the pool, growing as the air drains to 9.375e-7
	## for the eleventh (still kept) and 1.171875e-6 for the twelfth, which
	## takes it; the thirteenth and fourteenth take 1.171875e-6 each and the
	## last deficit cell the remainder, 1.171875e-6, every portion above dust.
	## After one run and a refresh_all (which compacts dust): steam total 1e-5
	## within 1e-9, no steam in cells 1 to 11, steam 1.171875e-6 within 1e-9 in
	## each of cells 12 to 15, every cell within 1e-5 of P (the last carries
	## the 5.8e-6 the kept shares displaced) and the air total 17 within 1e-5.
	## Break: deliver dust-sized shares (every deficit cell gets 3.125e-7,
	## all dropped: steam total 5.3e-6, no steam below (0,0)).
	var w := CellWorldF.new(16, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2.0)
	_gas(w, 0, 0, H.STEAM, 1e-5)
	for x in range(1, 16):
		_gas(w, x, 0, H.AIR, 1.0)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	GasPoolingF.new().run(w, p, field, H.awake(w), GasLedgerF.new())
	field.refresh_all(w, p)
	var steam_total := H.total_amount(w, H.STEAM)
	var smeared := 0
	for cell in range(1, 12):
		if _gas_of(w, cell, H.STEAM) > 0.0:
			smeared += 1
	var carried := true
	var carried_text := PackedStringArray()
	for cell in range(12, 16):
		var q := _gas_of(w, cell, H.STEAM)
		carried = carried and H.near(q, 1.171875e-6, 1e-9)
		carried_text.append(String.num_scientific(q))
	var p_body := 17.00001 / 16.0
	var worst := 0.0
	for cell in range(16):
		worst = maxf(worst, absf(w.gas_quantity(cell) - p_body))
	var air_total := H.total_amount(w, H.AIR)
	var ok := (H.near(steam_total, 1e-5, 1e-9) and smeared == 0 and carried and worst <= 1e-5
		and H.near(air_total, 17.0, 1e-5))
	var msg := ("expected steam total 1e-5 within 1e-9, no steam in cells 1 to 11, steam 1.171875e-6 in each of cells "
		+ "12 to 15, every cell within 1e-5 of P %s and air 17 within 1e-5; got steam total %s, %d cell(s) of 1 to 11 "
		+ "with steam, cells 12 to 15 [%s], worst offset %s, air %s") % [
			_f(p_body), String.num_scientific(steam_total), smeared, ", ".join(carried_text),
			String.num_scientific(worst), _f(air_total)]
	return H.result("pooling_trace_is_not_smeared_to_dust", ok, msg)


static func _test_sky_exits_split_by_capacity() -> Dictionary:
	## A sky body's leftover surplus is shared among its sky-adjacent cells by
	## capacity, C_e / C_exit, each giving at most what it holds of its own
	## mix to the sky, so a surplus larger than the top layer's content stays
	## there at raised pressure and leaves over the following ticks (plan
	## decision 3). 2x3: row 0 two sky cells with air 1.0; (0,1) air 1.0 (C
	## 1); (1,1) sand 0.25 + air 0.75 (free, room 0.75, C 0.75, pressure 1);
	## (0,2) air 4.0; (1,2) air 1.0. P = 1: (0,2) gives 3.0 into the pool,
	## nothing is in deficit, C_exit = 1.75. (0,1) takes 3 / 1.75 = 1.714286
	## and first gives min(1.714286, 1.0) = 1.0, its whole air, to the sky;
	## (1,1), the last exit, takes the remainder 1.285714 and gives its whole
	## 0.75: both end at pressure 3 / 1.75 = 1.714286 (within 1e-5 once
	## refreshed), left[AIR] 1.75 with energy 1.75 * 0.0012 * 0.24 * 20
	## (within 1e-9 of the fixture's products), nothing entered, (0,2) and
	## (1,2) at 1.0. A second run after refresh_all pools the two exits'
	## surplus 0.714286 + 0.535714 = 1.25 and pushes it out the same way:
	## (0,1) 1.0 and (1,1) 0.75 (within 1e-6), left[AIR] 1.25, so the 3.0 has
	## left in two ticks. Break: split the pool equally among the exits
	## (shares 1.5 / 1.5: (0,1) at 1.5 and (1,1) at 1.5), or drop the cap at
	## what an exit cell holds (run 1 leaves (0,1) at 1.0 and books 3.0 as
	## left at once).
	var w := CellWorldF.new(2, 3)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorldF.MASK_SKY
	w.mask[w.idx(1, 0)] = CellWorldF.MASK_SKY
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.AIR, 1.0)
	_gas(w, 0, 1, H.AIR, 1.0)
	w.add_portion(w.idx(1, 1), H.SAND, 0.25, CellWorldF.OWNER_POWDER)
	_gas(w, 1, 1, H.AIR, 0.75)
	_gas(w, 0, 2, H.AIR, 4.0)
	_gas(w, 1, 2, H.AIR, 1.0)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var ledger := GasLedgerF.new()
	var pooling := GasPoolingF.new()
	pooling.run(w, p, field, H.awake(w), ledger)
	var top_left := w.idx(0, 1)
	var top_right := w.idx(1, 1)
	var first_a := w.gas_quantity(top_left)
	var first_b := w.gas_quantity(top_right)
	var left_1: float = ledger.left.get(H.AIR, 0.0)
	var energy_1 := ledger.energy_left
	var e_expected := 1.75 * p.density[H.AIR] * p.heat_capacity[H.AIR] * CellWorldF.T_AMBIENT
	var entered_1 := ledger.entered.size()
	field.refresh_all(w, p)
	var p_a := field.pressure(top_left)
	var p_b := field.pressure(top_right)
	var below_1 := H.near(w.gas_quantity(w.idx(0, 2)), 1.0, 1e-6) and H.near(w.gas_quantity(w.idx(1, 2)), 1.0, 1e-6)
	var ledger_2 := GasLedgerF.new()
	pooling.run(w, p, field, H.awake(w), ledger_2)
	var second_a := w.gas_quantity(top_left)
	var second_b := w.gas_quantity(top_right)
	var left_2: float = ledger_2.left.get(H.AIR, 0.0)
	var below_2 := H.near(w.gas_quantity(w.idx(0, 2)), 1.0, 1e-6) and H.near(w.gas_quantity(w.idx(1, 2)), 1.0, 1e-6)
	var ok := (H.near(first_a, 1.714286, 1e-6) and H.near(first_b, 1.285714, 1e-6) and H.near(p_a, 1.714286, 1e-5)
		and H.near(p_b, 1.714286, 1e-5) and H.near(left_1, 1.75, 1e-6) and H.near(energy_1, e_expected, 1e-9)
		and entered_1 == 0 and below_1 and H.near(second_a, 1.0, 1e-6) and H.near(second_b, 0.75, 1e-6)
		and H.near(left_2, 1.25, 1e-6) and below_2)
	var msg := ("expected after run 1 (0,1) 1.714286 and (1,1) 1.285714, both at pressure 1.714286, left[AIR] 1.75 "
		+ "with energy %s, nothing entered, the row below at 1 / 1; after run 2 (0,1) 1 and (1,1) 0.75, left[AIR] "
		+ "1.25, the row below still 1 / 1; got %s and %s at pressures %s / %s, left[AIR] %s energy %s, %d entered, "
		+ "below %s; then %s and %s, left[AIR] %s, below %s") % [
			String.num_scientific(e_expected), _f(first_a), _f(first_b), _f(p_a), _f(p_b), _f(left_1),
			String.num_scientific(energy_1), entered_1, str(below_1), _f(second_a), _f(second_b), _f(left_2),
			str(below_2)]
	return H.result("pooling_sky_exits_split_by_capacity", ok, msg)


static func _test_sealed_no_eligible_deficit_keeps_surplus() -> Dictionary:
	## A sealed body whose every deficit cell lacks a slot for the pool moves
	## nothing: the overflow is counted, the surplus stays in its cell and
	## nothing is marked, each run again (one count per ineligible deficit
	## cell per run). 2x1 sealed: (0,0) air 3.0; (1,0) six body portions of
	## iron 0.01 (owners OWNER_BODY_BASE + k), room 0.94, no gas and no free
	## slot. P = 3 / 1.94 = 1.546392 puts (0,0) 1.453608 above target and
	## (1,0) as far below, out of band, but (1,0) cannot take air: after two
	## runs with refresh_all between, (0,0) still holds 3.0 exactly, (1,0) its
	## six portions and no gas, overflow_count 1 then 2, air total 3 and chunk
	## 0 unmarked. Break: pour the surplus into the pool before the slot check
	## (the pool has no cell to land in: (0,0) 1.546392, air total 1.546).
	var w := CellWorldF.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 3.0)
	var full := w.idx(1, 0)
	for k in range(CellWorldF.SLOTS):
		w.add_portion(full, H.IRON, 0.01, CellWorldF.OWNER_BODY_BASE + k)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var sleep := H.awake(w)
	var pooling := GasPoolingF.new()
	pooling.run(w, p, field, sleep, GasLedgerF.new())
	var after_one := w.overflow_count
	field.refresh_all(w, p)
	pooling.run(w, p, field, sleep, GasLedgerF.new())
	var a := w.gas_quantity(0)
	var total := H.total_amount(w, H.AIR)
	var ok := (a == 3.0 and w.count[full] == CellWorldF.SLOTS and w.gas_quantity(full) == 0.0 and after_one == 1
		and w.overflow_count == 2 and H.near(total, 3.0, 1e-9) and sleep.changed[0] == 0)
	var msg := ("expected (0,0) at exactly 3.0, the full cell with six portions and no gas, overflow_count 1 then 2, "
		+ "air total 3 and changed[0] 0; got (0,0) %s, count %d gas %s, overflow %d then %d, total %s, changed[0] "
		+ "%d") % [_f(a), w.count[full], _f(w.gas_quantity(full)), after_one, w.overflow_count, _f(total), sleep.changed[0]]
	return H.result("pooling_sealed_no_eligible_deficit_keeps_surplus", ok, msg)


static func _test_sky_trace_lands_in_last_exit_cell() -> Dictionary:
	## A trace too small to deliver in proportion rides in the pool to the
	## last exit cell of a sky body, as it rides to the last deficit cell of a
	## sealed one (ruling R15). 2x3: row 0 two sky cells with air 1.0; (0,1)
	## and (1,1) air 1.0, the exits (C 1 each, C_exit 2); (0,2) air 2.0 + steam
	## 3e-6; (1,2) air 1.0. P = 1: (0,2) gives 1.000003 / 2.000003 of each
	## portion into the pool, air 1.000002 and steam 1.5e-6, keeping steam
	## 1.5e-6 (above dust). (0,1) takes half the pool, 0.500001: its steam
	## share 7.5e-7 is at or below AMOUNT_EPS and stays in the pool, so after
	## giving 0.500001 of its own air it receives air 0.500001 alone; (1,1),
	## the last exit, takes the rest whole: air 0.5 and the steam 1.5e-6.
	## After one run and a refresh: (0,1) air 0.9999995 with no steam (count
	## 1), (1,1) air 0.9999985 + steam 1.5e-6, (0,2) steam 1.5e-6 (the steam
	## within 1e-9, the air within 1e-6), steam total 3e-6 within 1e-9,
	## left[AIR] 1.000003 (within 2e-6: the float32 store of the puff's
	## quantity decides the last digit) and no steam left, the air in the
	## world plus the air left 7.0 (within 1e-6), every body cell within 1e-5
	## of quantity 1. Break: deliver dust-sized shares in proportion (7.5e-7
	## lands in each exit cell and the refresh drops both: steam total 1.5e-6,
	## none in (1,1)).
	var w := CellWorldF.new(2, 3)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorldF.MASK_SKY
	w.mask[w.idx(1, 0)] = CellWorldF.MASK_SKY
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.AIR, 1.0)
	_gas(w, 0, 1, H.AIR, 1.0)
	_gas(w, 1, 1, H.AIR, 1.0)
	_gas(w, 0, 2, H.AIR, 2.0)
	_gas(w, 0, 2, H.STEAM, 3e-6)
	_gas(w, 1, 2, H.AIR, 1.0)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var ledger := GasLedgerF.new()
	GasPoolingF.new().run(w, p, field, H.awake(w), ledger)
	field.refresh_all(w, p)
	var first := w.idx(0, 1)
	var last := w.idx(1, 1)
	var source := w.idx(0, 2)
	var steam_total := H.total_amount(w, H.STEAM)
	var left_air: float = ledger.left.get(H.AIR, 0.0)
	var air_books := H.total_amount(w, H.AIR) + left_air
	var level := true
	for cell: int in [first, last, source, w.idx(1, 2)]:
		level = level and H.near(w.gas_quantity(cell), 1.0, 1e-5)
	var ok := (_gas_of(w, first, H.STEAM) == 0.0 and w.count[first] == 1
		and H.near(_gas_of(w, first, H.AIR), 0.9999995, 1e-6) and H.near(_gas_of(w, last, H.STEAM), 1.5e-6, 1e-9)
		and H.near(_gas_of(w, last, H.AIR), 0.9999985, 1e-6) and H.near(_gas_of(w, source, H.STEAM), 1.5e-6, 1e-9)
		and H.near(steam_total, 3e-6, 1e-9) and H.near(left_air, 1.000003, 2e-6) and not ledger.left.has(H.STEAM)
		and H.near(air_books, 7.0, 1e-6) and level)
	var msg := ("expected (0,1) air 0.9999995 and no steam (count 1), (1,1) air 0.9999985 + steam 1.5e-6, (0,2) steam "
		+ "1.5e-6, steam total 3e-6, left[AIR] 1.000003 and no steam left, air in the world plus left 7, every body "
		+ "cell within 1e-5 of 1; got (0,1) air %s steam %s count %d, (1,1) air %s + steam %s, (0,2) steam %s, steam "
		+ "total %s, left[AIR] %s, steam left %s, air books %s, level %s") % [
			String.num(_gas_of(w, first, H.AIR), 8), String.num_scientific(_gas_of(w, first, H.STEAM)), w.count[first],
			String.num(_gas_of(w, last, H.AIR), 8), String.num_scientific(_gas_of(w, last, H.STEAM)),
			String.num_scientific(_gas_of(w, source, H.STEAM)), String.num_scientific(steam_total),
			String.num(left_air, 8), str(ledger.left.has(H.STEAM)), String.num(air_books, 8), str(level)]
	return H.result("pooling_sky_trace_lands_in_last_exit_cell", ok, msg)


static func _test_sky_deficit_takes_pool_first() -> Dictionary:
	## A sky body's deficit cell draws from the pool first and ambient air for
	## the rest (plan decision 3). 1x4: (0,0) sky with air 1.0; (0,1) air 1.0;
	## (0,2) air 0.4; (0,3) air 1.0 + steam 0.2. P = 1: (0,3) is 0.2 above
	## target and gives a sixth of each portion, air 0.166667 + steam 0.033333,
	## into the pool at 20; (0,2) is 0.6 below and takes min(0.6, 0.2) = 0.2,
	## the whole pool, then 0.4 of ambient air: air 0.966667 + steam 0.033333
	## at 20 (within 1e-6), entered[AIR] 0.4 (within 1e-6) with energy 0.4 *
	## 0.0012 * 0.24 * 20 (within 1e-8 of the fixture's products), nothing
	## left, (0,1) untouched at air 1.0 (count 1), (0,3) air 0.833333 + steam
	## 0.166667, steam total 0.2. Break: fill deficits with ambient air alone
	## (the pool's 0.2 leaves through the exit cell instead: (0,2) air 1.0 and
	## no steam, (0,1) holding steam 0.033333, entered[AIR] 0.6).
	var w := CellWorldF.new(1, 4)
	var p := H.make_props()
	w.mask[w.idx(0, 0)] = CellWorldF.MASK_SKY
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 1, H.AIR, 1.0)
	_gas(w, 0, 2, H.AIR, 0.4)
	_gas(w, 0, 3, H.AIR, 1.0)
	_gas(w, 0, 3, H.STEAM, 0.2)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var ledger := GasLedgerF.new()
	GasPoolingF.new().run(w, p, field, H.awake(w), ledger)
	var top := w.idx(0, 1)
	var low := w.idx(0, 2)
	var bottom := w.idx(0, 3)
	var entered_air: float = ledger.entered.get(H.AIR, 0.0)
	var e_expected := 0.4 * p.density[H.AIR] * p.heat_capacity[H.AIR] * CellWorldF.T_AMBIENT
	var ok := (H.near(_gas_of(w, low, H.AIR), 0.966667, 1e-6) and H.near(_gas_of(w, low, H.STEAM), 0.033333, 1e-6)
		and H.near(w.temperature[low], 20.0, 1e-4) and H.near(entered_air, 0.4, 1e-6)
		and H.near(ledger.energy_entered, e_expected, 1e-8) and ledger.left.is_empty() and ledger.energy_left == 0.0
		and _gas_of(w, top, H.AIR) == 1.0 and w.count[top] == 1
		and H.near(_gas_of(w, bottom, H.AIR), 0.833333, 1e-6) and H.near(_gas_of(w, bottom, H.STEAM), 0.166667, 1e-6)
		and H.near(H.total_amount(w, H.STEAM), 0.2, 1e-6))
	var msg := ("expected (0,2) air 0.966667 + steam 0.033333 at 20, entered[AIR] 0.4 with energy %s, nothing left, "
		+ "(0,1) air 1 with count 1, (0,3) air 0.833333 + steam 0.166667, steam total 0.2; got (0,2) air %s + steam "
		+ "%s at %s, entered[AIR] %s energy %s, left %s energy %s, (0,1) air %s count %d, (0,3) air %s + steam %s, "
		+ "steam total %s") % [
			String.num_scientific(e_expected), _f(_gas_of(w, low, H.AIR)), _f(_gas_of(w, low, H.STEAM)),
			_f(w.temperature[low]), _f(entered_air), String.num_scientific(ledger.energy_entered), str(ledger.left),
			String.num_scientific(ledger.energy_left), _f(_gas_of(w, top, H.AIR)), w.count[top],
			_f(_gas_of(w, bottom, H.AIR)), _f(_gas_of(w, bottom, H.STEAM)), _f(H.total_amount(w, H.STEAM))]
	return H.result("pooling_sky_deficit_takes_pool_first", ok, msg)


static func _exit_overflow_case(full_x: int) -> Dictionary:
	## 2x3: row 0 two sky cells with air 1.0; row 1 the exits, air 1.0 in one
	## and, at x = full_x, five body portions of iron 0.01 (OWNER_BODY_BASE +
	## k) plus air 0.95, a free cell at pressure 1 with its six slots full;
	## (0,2) air 1.0 + steam 1.0; (1,2) air 1.0. One run; returns the world,
	## the ledger and the indices of the full and the open exit cell.
	var w := CellWorldF.new(2, 3)
	var p := H.make_props()
	for x in range(2):
		w.mask[w.idx(x, 0)] = CellWorldF.MASK_SKY
		_gas(w, x, 0, H.AIR, 1.0)
	var full := w.idx(full_x, 1)
	for k in range(CellWorldF.SLOTS - 1):
		w.add_portion(full, H.IRON, 0.01, CellWorldF.OWNER_BODY_BASE + k)
	_gas(w, full_x, 1, H.AIR, 0.95)
	_gas(w, 1 - full_x, 1, H.AIR, 1.0)
	_gas(w, 0, 2, H.AIR, 1.0)
	_gas(w, 0, 2, H.STEAM, 1.0)
	_gas(w, 1, 2, H.AIR, 1.0)
	var field := GasFieldF.new(w)
	field.refresh_all(w, p)
	var ledger := GasLedgerF.new()
	GasPoolingF.new().run(w, p, field, H.awake(w), ledger)
	return {"world": w, "ledger": ledger, "full": full, "open": w.idx(1 - full_x, 1)}


static func _test_full_exit_cell_overflows() -> Dictionary:
	## An exit cell with no slot for a pool substance counts an overflow and
	## hands its share to the next exit cell; what no exit cell takes is
	## booked as left (design 4.2's overflow rule on the exit path). The
	## surplus cell (0,2) gives half of each portion, air 0.5 + steam 0.5,
	## into the pool; C_exit = 0.95 + 1 = 1.95. With the full cell first,
	## (0,1): its share 0.487179 is refused (overflow 1) and the cell is
	## untouched at air 0.95; (1,1), the last exit, takes the whole pool after
	## giving its own air 1.0 to the sky: air 0.5 + steam 0.5 (within 1e-6),
	## left[AIR] 1.0, no steam left, steam total 1. With the full cell last,
	## (1,1): (0,1) takes its share 0.512821 (air 0.256410 + steam 0.256410)
	## after giving 0.512821 of its air, the full cell refuses the remainder
	## 0.487179 (overflow 1) and the pool is booked as left at its
	## temperature: left[AIR] 0.512821 + 0.243590 = 0.756410, left[STEAM]
	## 0.243590 (within 1e-5), the steam in the world 0.756410, and the steam
	## in the world plus the steam left 1.0 (within 1e-6). Break: skip the
	## slot check on the exit path (the first case's full cell gives 0.487 of
	## its air to the sky before the failed delivery: air 0.706 instead of
	## 0.95), or drop the discard (the second case's left[STEAM] is 0: 0.2436
	## of steam vanishes).
	var first := _exit_overflow_case(0)
	var w1: CellWorldF = first["world"]
	var l1: GasLedgerF = first["ledger"]
	var full_1: int = first["full"]
	var open_1: int = first["open"]
	var left_air_1: float = l1.left.get(H.AIR, 0.0)
	var first_ok := (w1.overflow_count == 1 and H.near(_gas_of(w1, full_1, H.AIR), 0.95, 1e-6)
		and w1.count[full_1] == CellWorldF.SLOTS and _gas_of(w1, full_1, H.STEAM) == 0.0
		and H.near(_gas_of(w1, open_1, H.AIR), 0.5, 1e-6) and H.near(_gas_of(w1, open_1, H.STEAM), 0.5, 1e-6)
		and H.near(left_air_1, 1.0, 1e-6) and not l1.left.has(H.STEAM) and H.near(H.total_amount(w1, H.STEAM), 1.0, 1e-6))
	var first_text := "overflow %d, full cell air %s steam %s count %d, open cell air %s + steam %s, left[AIR] %s, steam left %s, steam total %s" % [
		w1.overflow_count, _f(_gas_of(w1, full_1, H.AIR)), _f(_gas_of(w1, full_1, H.STEAM)), w1.count[full_1],
		_f(_gas_of(w1, open_1, H.AIR)), _f(_gas_of(w1, open_1, H.STEAM)), _f(left_air_1), str(l1.left.has(H.STEAM)),
		_f(H.total_amount(w1, H.STEAM))]
	var second := _exit_overflow_case(1)
	var w2: CellWorldF = second["world"]
	var l2: GasLedgerF = second["ledger"]
	var full_2: int = second["full"]
	var open_2: int = second["open"]
	var left_air_2: float = l2.left.get(H.AIR, 0.0)
	var left_steam_2: float = l2.left.get(H.STEAM, 0.0)
	var steam_world_2 := H.total_amount(w2, H.STEAM)
	var second_ok := (w2.overflow_count == 1 and H.near(_gas_of(w2, full_2, H.AIR), 0.95, 1e-6)
		and w2.count[full_2] == CellWorldF.SLOTS and H.near(_gas_of(w2, open_2, H.AIR), 0.743590, 1e-5)
		and H.near(_gas_of(w2, open_2, H.STEAM), 0.256410, 1e-5) and H.near(left_air_2, 0.756410, 1e-5)
		and H.near(left_steam_2, 0.243590, 1e-5) and H.near(steam_world_2, 0.756410, 1e-5)
		and H.near(steam_world_2 + left_steam_2, 1.0, 1e-6))
	var second_text := "overflow %d, full cell air %s count %d, open cell air %s + steam %s, left[AIR] %s, left[STEAM] %s, steam in the world %s" % [
		w2.overflow_count, _f(_gas_of(w2, full_2, H.AIR)), w2.count[full_2], _f(_gas_of(w2, open_2, H.AIR)),
		_f(_gas_of(w2, open_2, H.STEAM)), _f(left_air_2), _f(left_steam_2), _f(steam_world_2)]
	var msg := ("expected full first: overflow 1, the full cell at air 0.95 with six slots and no steam, the open cell "
		+ "air 0.5 + steam 0.5, left[AIR] 1, no steam left, steam total 1; full last: overflow 1, the full cell at "
		+ "0.95, the open cell air 0.743590 + steam 0.256410, left[AIR] 0.756410, left[STEAM] 0.243590, steam in the "
		+ "world 0.756410; got full first: %s; full last: %s") % [first_text, second_text]
	return H.result("pooling_full_exit_cell_overflows", first_ok and second_ok, msg)
