class_name TestCellWorld
extends RefCounted
## Unit tests for CellWorld portions, room, thermal mass and moves (spec 4, 7.1).

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_arrays_sized(),
		_test_add_merges_same_key(),
		_test_room_and_queries(),
		_test_overflow_counted_not_crashing(),
		_test_compact_drops_empty_and_orphans(),
		_test_thermal_mass(),
		_test_move_carries_energy(),
		_test_move_mixes_temperatures(),
		_test_move_never_overdraws(),
		_test_subfloor_first_mass(),
		_test_subfloor_same_temperature(),
	]


static func _f(v: float) -> String:
	## Float for a result message: six decimals, trailing zeros trimmed
	## (GDScript's % operator has no %g).
	return String.num(v, 6)


static func _test_arrays_sized() -> Dictionary:
	## Arrays sized for 8x8, defaults set.
	var w := CellWorld.new(8, 8)
	var ok := (w.cell_count == 64 and w.substance.size() == 64 * CellWorld.SLOTS
		and w.count.size() == 64 and w.solvent[5] == -1
		and is_equal_approx(w.temperature[63], CellWorld.T_AMBIENT)
		and w.mask[0] == CellWorld.MASK_OPEN and w.idx(3, 2) == 19
		and w.cell_x(19) == 3 and w.cell_y(19) == 2 and not w.in_bounds(8, 0))
	var msg := ("expected cell_count 64, substance size %d, count size 64, solvent[5] -1, "
		+ "temperature[63] %s, mask[0] %d, idx(3,2) 19, cell_x(19) 3, cell_y(19) 2, "
		+ "in_bounds(8,0) false; got cell_count %d, substance size %d, count size %d, idx(3,2) %d, "
		+ "cell_x(19) %d, cell_y(19) %d, in_bounds(8,0) %s") % [
			64 * CellWorld.SLOTS, _f(CellWorld.T_AMBIENT), CellWorld.MASK_OPEN, w.cell_count,
			w.substance.size(), w.count.size(), w.idx(3, 2), w.cell_x(19), w.cell_y(19),
			str(w.in_bounds(8, 0))]
	if w.solvent.size() > 5 and w.temperature.size() > 63 and w.mask.size() > 0:
		msg += ", solvent[5] %d, temperature[63] %s, mask[0] %d" % [
			w.solvent[5], _f(w.temperature[63]), w.mask[0]]
	return H.result("world_arrays_sized", ok, msg)


static func _test_add_merges_same_key() -> Dictionary:
	## Same substance+owner merges, other owner is a new slot.
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	var s0 := w.add_portion(c, H.SAND, 0.3, CellWorld.OWNER_POWDER)
	var s1 := w.add_portion(c, H.SAND, 0.2, CellWorld.OWNER_POWDER)
	var s2 := w.add_portion(c, H.SAND, 0.1, CellWorld.OWNER_BODY_BASE)
	var ok := (s0 == 0 and s1 == 0 and s2 == 1 and w.count[c] == 2
		and is_equal_approx(w.amount[c * CellWorld.SLOTS], 0.5)
		and w.find_portion(c, H.SAND, CellWorld.OWNER_BODY_BASE) == 1
		and w.find_portion(c, H.ASH, CellWorld.OWNER_POWDER) == -1)
	var msg := ("expected slots 0, 0, 1, count 2, amount[0] 0.5, sand/body slot 1, ash/powder slot -1; "
		+ "got slots %d, %d, %d, count %d, amount[0] %s, sand/body slot %d, ash/powder slot %d") % [
			s0, s1, s2, w.count[c], _f(w.amount[c * CellWorld.SLOTS]),
			w.find_portion(c, H.SAND, CellWorld.OWNER_BODY_BASE),
			w.find_portion(c, H.ASH, CellWorld.OWNER_POWDER)]
	return H.result("world_add_merges_same_key", ok, msg)


static func _test_room_and_queries() -> Dictionary:
	## Gas and dissolved take no room; walls have none.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(1, 1)
	w.add_portion(c, H.SAND, 0.4, CellWorld.OWNER_POWDER)
	var water := w.add_portion(c, H.WATER, 0.3, CellWorld.OWNER_LIQUID)
	w.add_portion(c, H.AIR, 1.0, CellWorld.OWNER_GAS)
	w.add_portion(c, H.ASH, 0.05, CellWorld.OWNER_LIQUID, water)
	var ok := (H.near(w.room(c), 0.3, 1e-6) and is_equal_approx(w.gas_quantity(c), 1.0)
		and is_equal_approx(w.powder_amount(c), 0.4) and is_equal_approx(w.liquid_amount(c), 0.3)
		and is_equal_approx(w.body_coverage(c), 0.0)
		and H.near(w.room_taking_density(c, p), 0.4 * 2.5 + 0.3, 1e-6))
	var open_room := w.room(c)
	w.mask[c] = CellWorld.MASK_WALL
	ok = ok and is_equal_approx(w.room(c), 0.0)
	var msg := ("expected room 0.3, gas 1, powder 0.4, liquid 0.3, body 0, density %s, wall room 0; "
		+ "got room %s, gas %s, powder %s, liquid %s, body %s, density %s, wall room %s") % [
			_f(0.4 * 2.5 + 0.3), _f(open_room), _f(w.gas_quantity(c)), _f(w.powder_amount(c)),
			_f(w.liquid_amount(c)), _f(w.body_coverage(c)), _f(w.room_taking_density(c, p)),
			_f(w.room(c))]
	return H.result("world_room_and_queries", ok, msg)


static func _test_overflow_counted_not_crashing() -> Dictionary:
	## Seventh portion refused, counted, reset by begin_tick.
	var w := CellWorld.new(4, 4)
	var c := w.idx(0, 0)
	for sub in range(1, CellWorld.SLOTS + 1):
		w.add_portion(c, sub, 0.1, CellWorld.OWNER_POWDER)
	var extra := w.add_portion(c, 99, 0.1, CellWorld.OWNER_POWDER)
	var ok := extra == -1 and w.overflow_count == 1 and w.count[c] == CellWorld.SLOTS
	var overflow_before := w.overflow_count
	for s in range(CellWorld.SLOTS):
		ok = ok and w.amount[c * CellWorld.SLOTS + s] >= 0.0
	var amounts := PackedStringArray()
	for s in range(CellWorld.SLOTS):
		amounts.append(_f(w.amount[c * CellWorld.SLOTS + s]))
	w.begin_tick()
	ok = ok and w.overflow_count == 0
	var msg := ("expected extra -1, overflow 1, count %d, amounts >= 0, overflow after begin_tick 0; "
		+ "got extra %d, overflow %d, count %d, amounts [%s], overflow after begin_tick %d") % [
			CellWorld.SLOTS, extra, overflow_before, w.count[c], ", ".join(amounts), w.overflow_count]
	return H.result("world_overflow_counted", ok, msg)


static func _test_compact_drops_empty_and_orphans() -> Dictionary:
	## Empty solvent and its solute dropped, surviving solute re-pointed.
	var w := CellWorld.new(4, 4)
	var c := w.idx(0, 0)
	w.add_portion(c, H.SAND, 0.2, CellWorld.OWNER_POWDER)
	var water := w.add_portion(c, H.WATER, 0.0, CellWorld.OWNER_LIQUID)
	w.add_portion(c, H.ASH, 0.1, CellWorld.OWNER_LIQUID, water)
	var oil_like := w.add_portion(c, H.STEAM, 0.5, CellWorld.OWNER_GAS)
	w.add_portion(c, H.ASH, 0.1, CellWorld.OWNER_GAS, oil_like)
	w.compact(c)
	var ok := w.count[c] == 3
	ok = ok and w.find_portion(c, H.SAND, CellWorld.OWNER_POWDER) == 0
	var steam_slot := w.find_portion(c, H.STEAM, CellWorld.OWNER_GAS)
	ok = ok and steam_slot == 1
	ok = ok and w.find_portion(c, H.ASH, CellWorld.OWNER_GAS, steam_slot) == 2
	ok = ok and w.find_portion(c, H.WATER, CellWorld.OWNER_LIQUID) == -1
	var msg := ("expected count 3, sand slot 0, steam slot 1, ash-in-steam slot 2, water slot -1; "
		+ "got count %d, sand slot %d, steam slot %d, ash-in-steam slot %d, water slot %d") % [
			w.count[c], w.find_portion(c, H.SAND, CellWorld.OWNER_POWDER), steam_slot,
			w.find_portion(c, H.ASH, CellWorld.OWNER_GAS, steam_slot),
			w.find_portion(c, H.WATER, CellWorld.OWNER_LIQUID)]
	return H.result("world_compact", ok, msg)


static func _test_thermal_mass() -> Dictionary:
	## Mass × heat capacity per portion, walls count their material, floor M_MIN.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(0, 0)
	var empty_ok := is_equal_approx(w.thermal_mass(c, p), CellWorld.M_MIN)
	var empty_m := w.thermal_mass(c, p)
	w.add_portion(c, H.SAND, 1.0, CellWorld.OWNER_POWDER)
	w.add_portion(c, H.AIR, 1.0, CellWorld.OWNER_GAS)
	var mixed_ok := H.near(w.thermal_mass(c, p), 2.5 * 0.2 + 0.0012 * 0.24, 1e-7)
	var wall := w.idx(1, 0)
	w.mask[wall] = CellWorld.MASK_WALL
	w.wall_substance[wall] = H.IRON
	var wall_ok := H.near(w.thermal_mass(wall, p), 7.87 * 0.11, 1e-6)
	var cond_ok := H.near(w.conductivity_of(c, p), (1.0 * 0.3 + 1.0 * 0.02) / 2.0, 1e-7)
	cond_ok = cond_ok and is_equal_approx(w.conductivity_of(wall, p), 80.0)
	var msg := ("expected empty M %s, mixed M %s, wall M %s, mixed k %s, wall k 80; "
		+ "got empty M %s, mixed M %s, wall M %s, mixed k %s, wall k %s") % [
			_f(CellWorld.M_MIN), _f(2.5 * 0.2 + 0.0012 * 0.24), _f(7.87 * 0.11),
			_f((1.0 * 0.3 + 1.0 * 0.02) / 2.0), _f(empty_m), _f(w.thermal_mass(c, p)),
			_f(w.thermal_mass(wall, p)), _f(w.conductivity_of(c, p)), _f(w.conductivity_of(wall, p))]
	return H.result("world_thermal_mass", empty_ok and mixed_ok and wall_ok and cond_ok, msg)


static func _test_move_carries_energy() -> Dictionary:
	## Sand at 100 arriving in an empty cell makes it 100.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, 1.0, CellWorld.OWNER_POWDER)
	w.temperature[a] = 100.0
	var e_before := H.total_energy(w, p)
	var slot := w.move_amount(a, 0, b, 1.0, p)
	w.compact(a)
	var ok := (slot == 0 and w.count[a] == 0 and is_equal_approx(w.powder_amount(b), 1.0)
		and H.near(w.temperature[b], 100.0, 0.1)
		and H.near(H.total_energy(w, p), e_before, 1e-6))
	var msg := ("expected slot 0, count[a] 0, powder(b) 1, T_b 100, energy %s; "
		+ "got slot %d, count[a] %d, powder(b) %s, T_b %s, energy %s") % [
			_f(e_before), slot, w.count[a], _f(w.powder_amount(b)), _f(w.temperature[b]),
			_f(H.total_energy(w, p))]
	return H.result("world_move_carries_energy", ok, msg)


static func _test_move_mixes_temperatures() -> Dictionary:
	## Equal masses at 100 and 20 give 60.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, 1.0, CellWorld.OWNER_POWDER)
	w.temperature[a] = 100.0
	w.add_portion(b, H.SAND, 0.5, CellWorld.OWNER_POWDER)
	w.temperature[b] = 20.0
	w.move_amount(a, 0, b, 0.5, p)
	var ok := (H.near(w.temperature[b], 60.0, 0.01) and is_equal_approx(w.temperature[a], 100.0)
		and is_equal_approx(w.powder_amount(a), 0.5) and is_equal_approx(w.powder_amount(b), 1.0))
	var msg := ("expected T_b 60, T_a 100, powder(a) 0.5, powder(b) 1; "
		+ "got T_b %s, T_a %s, powder(a) %s, powder(b) %s") % [
			_f(w.temperature[b]), _f(w.temperature[a]), _f(w.powder_amount(a)), _f(w.powder_amount(b))]
	return H.result("world_move_mixes", ok, msg)


static func _test_move_never_overdraws() -> Dictionary:
	## Moving more than present moves what is there.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, 0.25, CellWorld.OWNER_POWDER)
	w.move_amount(a, 0, b, 5.0, p)
	var left := w.amount[a * CellWorld.SLOTS]
	var moved := w.powder_amount(b)
	var ok := (is_equal_approx(w.amount[a * CellWorld.SLOTS], 0.0)
		and is_equal_approx(w.powder_amount(b), 0.25)
		and w.move_amount(a, 0, b, 1.0, p) == -1)
	# Repeating the refused move is side-effect free once the source is empty.
	var again := w.move_amount(a, 0, b, 1.0, p)
	var msg := ("expected amount[a,0] 0, powder(b) 0.25, second move -1; "
		+ "got amount[a,0] %s, powder(b) %s, second move %d") % [_f(left), _f(moved), again]
	return H.result("world_move_never_overdraws", ok, msg)


static func _test_subfloor_first_mass() -> Dictionary:
	## Mass below the M_MIN floor still sets an empty cell's temperature and keeps energy.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, 1e-4, CellWorld.OWNER_POWDER)
	w.temperature[a] = 100.0
	var e0 := H.total_energy(w, p)
	w.move_amount(a, 0, b, w.amount[a * CellWorld.SLOTS], p)
	var ok := is_equal_approx(w.temperature[b], 100.0) and is_equal_approx(H.total_energy(w, p), e0)
	var msg := "expected T_b 100, energy %s; got T_b %s, energy %s" % [
		_f(e0), _f(w.temperature[b]), _f(H.total_energy(w, p))]
	return H.result("world_subfloor_first_mass", ok, msg)


static func _test_subfloor_same_temperature() -> Dictionary:
	## Air arriving at the cell's own temperature below the M_MIN floor leaves it unchanged.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(0, 0)
	w.add_portion(c, H.AIR, 0.2, CellWorld.OWNER_GAS)
	w.temperature[c] = 20.0
	w.add_with_energy(c, H.AIR, 0.05, CellWorld.OWNER_GAS, 20.0, p)
	var ok := is_equal_approx(w.temperature[c], 20.0) and H.near(w.gas_quantity(c), 0.25, 1e-6)
	var msg := "expected T 20, air 0.25; got T %s, air %s" % [
		_f(w.temperature[c]), _f(w.gas_quantity(c))]
	return H.result("world_subfloor_same_temperature", ok, msg)
