class_name TestCellWorldF
extends RefCounted
## Unit tests for CellWorldF portions, room, thermal mass and moves (spec 4, 7.1).

const H := preload("res://tests/unit/cell_test_helpers_f.gd")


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
		_test_constants(),
		_test_array_sizes(),
		_test_in_bounds_edges(),
		_test_merge_key_includes_solvent(),
		_test_room_rules(),
		_test_overflow_keeps_amounts(),
		_test_compact_clears_vacated(),
		_test_move_into_full_destination(),
		_test_begin_tick_resets(),
		_test_add_with_energy_mixes(),
		_test_thermal_mass_raw(),
		_test_conductivity_amount_weighted(),
		_test_can_take(),
	]


static func _f(v: float) -> String:
	## Float for a result message: six decimals, trailing zeros trimmed
	## (GDScript's % operator has no %g).
	return String.num(v, 6)


static func _test_arrays_sized() -> Dictionary:
	## Arrays sized for 8x8, defaults set.
	var w := CellWorldF.new(8, 8)
	var ok := (w.cell_count == 64 and w.substance.size() == 64 * CellWorldF.SLOTS
		and w.count.size() == 64 and w.solvent[5] == -1
		and is_equal_approx(w.temperature[63], CellWorldF.T_AMBIENT)
		and w.mask[0] == CellWorldF.MASK_OPEN and w.idx(3, 2) == 19
		and w.cell_x(19) == 3 and w.cell_y(19) == 2 and not w.in_bounds(8, 0))
	var msg := ("expected cell_count 64, substance size %d, count size 64, solvent[5] -1, "
		+ "temperature[63] %s, mask[0] %d, idx(3,2) 19, cell_x(19) 3, cell_y(19) 2, "
		+ "in_bounds(8,0) false; got cell_count %d, substance size %d, count size %d, idx(3,2) %d, "
		+ "cell_x(19) %d, cell_y(19) %d, in_bounds(8,0) %s") % [
			64 * CellWorldF.SLOTS, _f(CellWorldF.T_AMBIENT), CellWorldF.MASK_OPEN, w.cell_count,
			w.substance.size(), w.count.size(), w.idx(3, 2), w.cell_x(19), w.cell_y(19),
			str(w.in_bounds(8, 0))]
	if w.solvent.size() > 5 and w.temperature.size() > 63 and w.mask.size() > 0:
		msg += ", solvent[5] %d, temperature[63] %s, mask[0] %d" % [
			w.solvent[5], _f(w.temperature[63]), w.mask[0]]
	return H.result("world_arrays_sized", ok, msg)


static func _test_add_merges_same_key() -> Dictionary:
	## Same substance+owner merges, other owner is a new slot.
	var w := CellWorldF.new(4, 4)
	var c := w.idx(1, 1)
	var s0 := w.add_portion(c, H.SAND, 0.3, CellWorldF.OWNER_POWDER)
	var s1 := w.add_portion(c, H.SAND, 0.2, CellWorldF.OWNER_POWDER)
	var s2 := w.add_portion(c, H.SAND, 0.1, CellWorldF.OWNER_BODY_BASE)
	var ok := (s0 == 0 and s1 == 0 and s2 == 1 and w.count[c] == 2
		and is_equal_approx(w.amount[c * CellWorldF.SLOTS], 0.5)
		and w.find_portion(c, H.SAND, CellWorldF.OWNER_BODY_BASE) == 1
		and w.find_portion(c, H.ASH, CellWorldF.OWNER_POWDER) == -1)
	var msg := ("expected slots 0, 0, 1, count 2, amount[0] 0.5, sand/body slot 1, ash/powder slot -1; "
		+ "got slots %d, %d, %d, count %d, amount[0] %s, sand/body slot %d, ash/powder slot %d") % [
			s0, s1, s2, w.count[c], _f(w.amount[c * CellWorldF.SLOTS]),
			w.find_portion(c, H.SAND, CellWorldF.OWNER_BODY_BASE),
			w.find_portion(c, H.ASH, CellWorldF.OWNER_POWDER)]
	return H.result("world_add_merges_same_key", ok, msg)


static func _test_room_and_queries() -> Dictionary:
	## Gas and dissolved take no room; walls have none.
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var c := w.idx(1, 1)
	w.add_portion(c, H.SAND, 0.4, CellWorldF.OWNER_POWDER)
	var water := w.add_portion(c, H.WATER, 0.3, CellWorldF.OWNER_LIQUID)
	w.add_portion(c, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	w.add_portion(c, H.ASH, 0.05, CellWorldF.OWNER_LIQUID, water)
	var ok := (H.near(w.room(c), 0.3, 1e-6) and is_equal_approx(w.gas_quantity(c), 1.0)
		and is_equal_approx(w.powder_amount(c), 0.4) and is_equal_approx(w.liquid_amount(c), 0.3)
		and is_equal_approx(w.body_coverage(c), 0.0)
		and H.near(w.room_taking_density(c, p), 0.4 * 2.5 + 0.3, 1e-6))
	var open_room := w.room(c)
	w.mask[c] = CellWorldF.MASK_WALL
	ok = ok and is_equal_approx(w.room(c), 0.0)
	var msg := ("expected room 0.3, gas 1, powder 0.4, liquid 0.3, body 0, density %s, wall room 0; "
		+ "got room %s, gas %s, powder %s, liquid %s, body %s, density %s, wall room %s") % [
			_f(0.4 * 2.5 + 0.3), _f(open_room), _f(w.gas_quantity(c)), _f(w.powder_amount(c)),
			_f(w.liquid_amount(c)), _f(w.body_coverage(c)), _f(w.room_taking_density(c, p)),
			_f(w.room(c))]
	return H.result("world_room_and_queries", ok, msg)


static func _test_overflow_counted_not_crashing() -> Dictionary:
	## Seventh portion refused, counted, reset by begin_tick.
	var w := CellWorldF.new(4, 4)
	var c := w.idx(0, 0)
	for sub in range(1, CellWorldF.SLOTS + 1):
		w.add_portion(c, sub, 0.1, CellWorldF.OWNER_POWDER)
	var extra := w.add_portion(c, 99, 0.1, CellWorldF.OWNER_POWDER)
	var ok := extra == -1 and w.overflow_count == 1 and w.count[c] == CellWorldF.SLOTS
	var overflow_before := w.overflow_count
	for s in range(CellWorldF.SLOTS):
		ok = ok and w.amount[c * CellWorldF.SLOTS + s] >= 0.0
	var amounts := PackedStringArray()
	for s in range(CellWorldF.SLOTS):
		amounts.append(_f(w.amount[c * CellWorldF.SLOTS + s]))
	w.begin_tick()
	ok = ok and w.overflow_count == 0
	var msg := ("expected extra -1, overflow 1, count %d, amounts >= 0, overflow after begin_tick 0; "
		+ "got extra %d, overflow %d, count %d, amounts [%s], overflow after begin_tick %d") % [
			CellWorldF.SLOTS, extra, overflow_before, w.count[c], ", ".join(amounts), w.overflow_count]
	return H.result("world_overflow_counted", ok, msg)


static func _test_compact_drops_empty_and_orphans() -> Dictionary:
	## Empty solvent and its solute dropped, surviving solute re-pointed.
	var w := CellWorldF.new(4, 4)
	var c := w.idx(0, 0)
	w.add_portion(c, H.SAND, 0.2, CellWorldF.OWNER_POWDER)
	var water := w.add_portion(c, H.WATER, 0.0, CellWorldF.OWNER_LIQUID)
	w.add_portion(c, H.ASH, 0.1, CellWorldF.OWNER_LIQUID, water)
	var oil_like := w.add_portion(c, H.STEAM, 0.5, CellWorldF.OWNER_GAS)
	w.add_portion(c, H.ASH, 0.1, CellWorldF.OWNER_GAS, oil_like)
	w.compact(c)
	var ok := w.count[c] == 3
	ok = ok and w.find_portion(c, H.SAND, CellWorldF.OWNER_POWDER) == 0
	var steam_slot := w.find_portion(c, H.STEAM, CellWorldF.OWNER_GAS)
	ok = ok and steam_slot == 1
	ok = ok and w.find_portion(c, H.ASH, CellWorldF.OWNER_GAS, steam_slot) == 2
	ok = ok and w.find_portion(c, H.WATER, CellWorldF.OWNER_LIQUID) == -1
	var msg := ("expected count 3, sand slot 0, steam slot 1, ash-in-steam slot 2, water slot -1; "
		+ "got count %d, sand slot %d, steam slot %d, ash-in-steam slot %d, water slot %d") % [
			w.count[c], w.find_portion(c, H.SAND, CellWorldF.OWNER_POWDER), steam_slot,
			w.find_portion(c, H.ASH, CellWorldF.OWNER_GAS, steam_slot),
			w.find_portion(c, H.WATER, CellWorldF.OWNER_LIQUID)]
	return H.result("world_compact", ok, msg)


static func _test_thermal_mass() -> Dictionary:
	## Mass × heat capacity per portion, walls count their material, floor M_MIN.
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var c := w.idx(0, 0)
	var empty_ok := is_equal_approx(w.thermal_mass(c, p), CellWorldF.M_MIN)
	var empty_m := w.thermal_mass(c, p)
	w.add_portion(c, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	w.add_portion(c, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	var mixed_ok := H.near(w.thermal_mass(c, p), 2.5 * 0.2 + 0.0012 * 0.24, 1e-7)
	var wall := w.idx(1, 0)
	w.mask[wall] = CellWorldF.MASK_WALL
	w.wall_substance[wall] = H.IRON
	var wall_ok := H.near(w.thermal_mass(wall, p), 7.87 * 0.11, 1e-6)
	var cond_ok := H.near(w.conductivity_of(c, p), (1.0 * 0.3 + 1.0 * 0.02) / 2.0, 1e-7)
	cond_ok = cond_ok and is_equal_approx(w.conductivity_of(wall, p), 80.0)
	var msg := ("expected empty M %s, mixed M %s, wall M %s, mixed k %s, wall k 80; "
		+ "got empty M %s, mixed M %s, wall M %s, mixed k %s, wall k %s") % [
			_f(CellWorldF.M_MIN), _f(2.5 * 0.2 + 0.0012 * 0.24), _f(7.87 * 0.11),
			_f((1.0 * 0.3 + 1.0 * 0.02) / 2.0), _f(empty_m), _f(w.thermal_mass(c, p)),
			_f(w.thermal_mass(wall, p)), _f(w.conductivity_of(c, p)), _f(w.conductivity_of(wall, p))]
	return H.result("world_thermal_mass", empty_ok and mixed_ok and wall_ok and cond_ok, msg)


static func _test_move_carries_energy() -> Dictionary:
	## Sand at 100 arriving in an empty cell makes it 100.
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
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
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	w.temperature[a] = 100.0
	w.add_portion(b, H.SAND, 0.5, CellWorldF.OWNER_POWDER)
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
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, 0.25, CellWorldF.OWNER_POWDER)
	w.move_amount(a, 0, b, 5.0, p)
	var left := w.amount[a * CellWorldF.SLOTS]
	var moved := w.powder_amount(b)
	var ok := (is_equal_approx(w.amount[a * CellWorldF.SLOTS], 0.0)
		and is_equal_approx(w.powder_amount(b), 0.25)
		and w.move_amount(a, 0, b, 1.0, p) == -1)
	# Repeating the refused move is side-effect free once the source is empty.
	var again := w.move_amount(a, 0, b, 1.0, p)
	var msg := ("expected amount[a,0] 0, powder(b) 0.25, second move -1; "
		+ "got amount[a,0] %s, powder(b) %s, second move %d") % [_f(left), _f(moved), again]
	return H.result("world_move_never_overdraws", ok, msg)


static func _test_subfloor_first_mass() -> Dictionary:
	## Mass below the M_MIN floor still sets an empty cell's temperature and keeps energy.
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, 1e-4, CellWorldF.OWNER_POWDER)
	w.temperature[a] = 100.0
	var e0 := H.total_energy(w, p)
	w.move_amount(a, 0, b, w.amount[a * CellWorldF.SLOTS], p)
	var ok := is_equal_approx(w.temperature[b], 100.0) and is_equal_approx(H.total_energy(w, p), e0)
	var msg := "expected T_b 100, energy %s; got T_b %s, energy %s" % [
		_f(e0), _f(w.temperature[b]), _f(H.total_energy(w, p))]
	return H.result("world_subfloor_first_mass", ok, msg)


static func _test_subfloor_same_temperature() -> Dictionary:
	## Air arriving at the cell's own temperature below the M_MIN floor leaves it unchanged.
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var c := w.idx(0, 0)
	w.add_portion(c, H.AIR, 0.2, CellWorldF.OWNER_GAS)
	w.temperature[c] = 20.0
	w.add_with_energy(c, H.AIR, 0.05, CellWorldF.OWNER_GAS, 20.0, p)
	var ok := is_equal_approx(w.temperature[c], 20.0) and H.near(w.gas_quantity(c), 0.25, 1e-6)
	var msg := "expected T 20, air 0.25; got T %s, air %s" % [
		_f(w.temperature[c]), _f(w.gas_quantity(c))]
	return H.result("world_subfloor_same_temperature", ok, msg)


static func _test_constants() -> Dictionary:
	## The 4.1 table, the owner, mask and spawn-kind codes, and the thresholds the
	## world owns; a default world is W x H. Break: change any value (SLOTS 5).
	var w := CellWorldF.new()
	var ok := (CellWorldF.W == 96 and CellWorldF.H == 72 and CellWorldF.CELL_PX == 8
		and CellWorldF.SLOTS == 6 and CellWorldF.STAMP_SLOTS == 8 and CellWorldF.CHUNK == 8
		and is_equal_approx(CellWorldF.TICK_DT, 0.1) and CellWorldF.PARTICLES_PER_CELL == 8
		and w.width == 96 and w.height == 72 and w.cell_count == 6912
		and CellWorldF.OWNER_NONE == 0 and CellWorldF.OWNER_POWDER == 1 and CellWorldF.OWNER_GAS == 2
		and CellWorldF.OWNER_LIQUID == 3 and CellWorldF.OWNER_BODY_BASE == 4
		and CellWorldF.MASK_OPEN == 0 and CellWorldF.MASK_WALL == 1 and CellWorldF.MASK_SKY == 2
		and CellWorldF.KIND_LIQUID == 0 and CellWorldF.KIND_GAS == 1 and CellWorldF.KIND_SEDIMENT == 2
		and is_equal_approx(CellWorldF.M_MIN, 0.0001) and is_equal_approx(CellWorldF.T_AMBIENT, 20.0)
		and is_equal_approx(CellWorldF.AMOUNT_EPS, 1e-6) and is_equal_approx(CellWorldF.LIQ_MIN, 0.125))
	var msg := ("expected W 96, H 72, CELL_PX 8, SLOTS 6, STAMP_SLOTS 8, CHUNK 8, TICK_DT 0.1, "
		+ "PARTICLES_PER_CELL 8, default world 96x72 = 6912, owners 0/1/2/3/4, masks 0/1/2, "
		+ "kinds 0/1/2, M_MIN 0.0001, T_AMBIENT 20, AMOUNT_EPS 1e-6, LIQ_MIN 0.125; got W %d, H %d, "
		+ "CELL_PX %d, SLOTS %d, STAMP_SLOTS %d, CHUNK %d, TICK_DT %s, PARTICLES_PER_CELL %d, "
		+ "world %dx%d = %d, owners %d/%d/%d/%d/%d, masks %d/%d/%d, kinds %d/%d/%d, M_MIN %s, "
		+ "T_AMBIENT %s, AMOUNT_EPS %s, LIQ_MIN %s") % [
			CellWorldF.W, CellWorldF.H, CellWorldF.CELL_PX, CellWorldF.SLOTS, CellWorldF.STAMP_SLOTS,
			CellWorldF.CHUNK, _f(CellWorldF.TICK_DT), CellWorldF.PARTICLES_PER_CELL, w.width, w.height,
			w.cell_count, CellWorldF.OWNER_NONE, CellWorldF.OWNER_POWDER, CellWorldF.OWNER_GAS,
			CellWorldF.OWNER_LIQUID, CellWorldF.OWNER_BODY_BASE, CellWorldF.MASK_OPEN, CellWorldF.MASK_WALL,
			CellWorldF.MASK_SKY, CellWorldF.KIND_LIQUID, CellWorldF.KIND_GAS, CellWorldF.KIND_SEDIMENT,
			_f(CellWorldF.M_MIN), _f(CellWorldF.T_AMBIENT), String.num_scientific(CellWorldF.AMOUNT_EPS),
			_f(CellWorldF.LIQ_MIN)]
	return H.result("world_constants", ok, msg)


static func _test_array_sizes() -> Dictionary:
	## Every per-slot array is cell_count * SLOTS, every per-cell array cell_count,
	## the stamp records cell_count * STAMP_SLOTS, and the defaults of 4.2 hold.
	## Break: drop one resize in _init or fill solvent with 0.
	var w := CellWorldF.new(5, 3)
	var n := 15
	var ns := n * CellWorldF.SLOTS
	var nst := n * CellWorldF.STAMP_SLOTS
	var sizes_ok := (w.cell_count == n and w.substance.size() == ns and w.amount.size() == ns
		and w.owner.size() == ns and w.solvent.size() == ns and w.count.size() == n
		and w.temperature.size() == n and w.mask.size() == n and w.wall_substance.size() == n
		and w.fall_carry.size() == n and w.settled.size() == n and w.stamp_count.size() == n
		and w.stamp_body.size() == nst and w.stamp_cell.size() == nst and w.stamp_cov.size() == nst)
	var defaults_ok := sizes_ok
	var bad := "none"
	if sizes_ok:
		for i in range(ns):
			if w.substance[i] != 0 or w.amount[i] != 0.0 or w.owner[i] != CellWorldF.OWNER_NONE or w.solvent[i] != -1:
				defaults_ok = false
				bad = "slot %d: substance %d amount %s owner %d solvent %d" % [
					i, w.substance[i], _f(w.amount[i]), w.owner[i], w.solvent[i]]
				break
		for c in range(n):
			if (w.count[c] != 0 or not is_equal_approx(w.temperature[c], CellWorldF.T_AMBIENT)
					or w.mask[c] != CellWorldF.MASK_OPEN or w.wall_substance[c] != 0
					or w.fall_carry[c] != 0.0 or w.settled[c] != 0 or w.stamp_count[c] != 0):
				defaults_ok = false
				bad = "cell %d: count %d T %s mask %d wall %d carry %s settled %d stamps %d" % [
					c, w.count[c], _f(w.temperature[c]), w.mask[c], w.wall_substance[c],
					_f(w.fall_carry[c]), w.settled[c], w.stamp_count[c]]
				break
	defaults_ok = defaults_ok and w.overflow_count == 0 and w.spawn_requests.is_empty() and w.remainders.is_empty()
	var msg := ("expected 5x3: slot arrays %d, cell arrays 15, stamp arrays %d, every slot 0/0/none/-1, "
		+ "every cell count 0, T 20, open, wall 0, carry 0, settled 0, stamps 0, overflow 0, no spawn "
		+ "requests, no remainders; got cell_count %d, substance %d, amount %d, owner %d, solvent %d, "
		+ "count %d, temperature %d, mask %d, wall_substance %d, fall_carry %d, settled %d, "
		+ "stamp_count %d, stamp_body %d, stamp_cell %d, stamp_cov %d, first bad default %s, "
		+ "overflow %d, spawn requests %d, remainders %d") % [
			ns, nst, w.cell_count, w.substance.size(), w.amount.size(), w.owner.size(), w.solvent.size(),
			w.count.size(), w.temperature.size(), w.mask.size(), w.wall_substance.size(),
			w.fall_carry.size(), w.settled.size(), w.stamp_count.size(), w.stamp_body.size(),
			w.stamp_cell.size(), w.stamp_cov.size(), bad, w.overflow_count, w.spawn_requests.size(),
			w.remainders.size()]
	return H.result("world_array_sizes", sizes_ok and defaults_ok, msg)


static func _test_in_bounds_edges() -> Dictionary:
	## The four corners are inside, one past each edge is outside, and the last
	## cell round-trips through idx / cell_x / cell_y. Break: make in_bounds use
	## x > 0 or x <= width.
	var w := CellWorldF.new(5, 3)
	var inside := w.in_bounds(0, 0) and w.in_bounds(4, 0) and w.in_bounds(0, 2) and w.in_bounds(4, 2)
	var outside := (not w.in_bounds(-1, 0) and not w.in_bounds(0, -1) and not w.in_bounds(5, 0)
		and not w.in_bounds(0, 3) and not w.in_bounds(5, 3))
	var last := w.idx(4, 2)
	var round_trip := last == 14 and w.cell_x(14) == 4 and w.cell_y(14) == 2 and w.idx(0, 1) == 5
	var msg := ("expected corners (0,0) (4,0) (0,2) (4,2) inside, (-1,0) (0,-1) (5,0) (0,3) (5,3) outside, "
		+ "idx(4,2) 14, cell_x(14) 4, cell_y(14) 2, idx(0,1) 5; got corners %s %s %s %s, outside %s %s %s "
		+ "%s %s, idx(4,2) %d, cell_x(14) %d, cell_y(14) %d, idx(0,1) %d") % [
			str(w.in_bounds(0, 0)), str(w.in_bounds(4, 0)), str(w.in_bounds(0, 2)), str(w.in_bounds(4, 2)),
			str(w.in_bounds(-1, 0)), str(w.in_bounds(0, -1)), str(w.in_bounds(5, 0)), str(w.in_bounds(0, 3)),
			str(w.in_bounds(5, 3)), last, w.cell_x(14), w.cell_y(14), w.idx(0, 1)]
	return H.result("world_in_bounds_edges", inside and outside and round_trip, msg)


static func _test_merge_key_includes_solvent() -> Dictionary:
	## The merge key is (substance, owner, solvent): ash dissolved in water and free
	## ash of the same owner are two portions; a second dissolved add merges.
	## Break: drop the solvent comparison from find_portion.
	var w := CellWorldF.new(4, 4)
	var c := w.idx(1, 1)
	var water := w.add_portion(c, H.WATER, 0.5, CellWorldF.OWNER_LIQUID)
	var free_ash := w.add_portion(c, H.ASH, 0.1, CellWorldF.OWNER_LIQUID)
	var dissolved := w.add_portion(c, H.ASH, 0.1, CellWorldF.OWNER_LIQUID, water)
	var again := w.add_portion(c, H.ASH, 0.05, CellWorldF.OWNER_LIQUID, water)
	var base := c * CellWorldF.SLOTS
	var ok := (water == 0 and free_ash == 1 and dissolved == 2 and again == 2 and w.count[c] == 3
		and H.near(w.amount[base + 1], 0.1, 1e-6) and H.near(w.amount[base + 2], 0.15, 1e-6)
		and w.find_portion(c, H.ASH, CellWorldF.OWNER_LIQUID) == 1
		and w.find_portion(c, H.ASH, CellWorldF.OWNER_LIQUID, water) == 2
		and w.solvent[base + 2] == water and w.solvent[base + 1] == -1)
	var msg := ("expected slots water 0, free ash 1, dissolved ash 2, second dissolved add 2, count 3, "
		+ "amounts [1] 0.1 [2] 0.15, find free ash 1, find dissolved ash 2, solvent[2] 0, solvent[1] -1; "
		+ "got slots %d, %d, %d, %d, count %d, amounts [1] %s [2] %s, find free %d, find dissolved %d, "
		+ "solvent[2] %d, solvent[1] %d") % [
			water, free_ash, dissolved, again, w.count[c], _f(w.amount[base + 1]), _f(w.amount[base + 2]),
			w.find_portion(c, H.ASH, CellWorldF.OWNER_LIQUID),
			w.find_portion(c, H.ASH, CellWorldF.OWNER_LIQUID, water), w.solvent[base + 2], w.solvent[base + 1]]
	return H.result("world_merge_key_includes_solvent", ok, msg)


static func _test_room_rules() -> Dictionary:
	## A body portion takes room (0.25 leaves 0.75); an overfilled cell (powder
	## 0.8 plus liquid 0.5) has room 0, not -0.3, and keeps both amounts.
	## Break: skip body owners in is_room_taking, or drop the maxf clamp in room().
	var w := CellWorldF.new(4, 4)
	var a := w.idx(0, 0)
	w.add_portion(a, H.IRON, 0.25, CellWorldF.OWNER_BODY_BASE + 2)
	var body_ok := H.near(w.room(a), 0.75, 1e-6) and H.near(w.body_coverage(a), 0.25, 1e-6)
	var b := w.idx(1, 0)
	w.add_portion(b, H.SAND, 0.8, CellWorldF.OWNER_POWDER)
	w.add_portion(b, H.WATER, 0.5, CellWorldF.OWNER_LIQUID)
	var over_ok := (is_equal_approx(w.room(b), 0.0) and H.near(w.powder_amount(b), 0.8, 1e-6)
		and H.near(w.liquid_amount(b), 0.5, 1e-6) and w.count[b] == 2)
	var msg := ("expected room 0.75 and body 0.25 with an iron body portion of 0.25; room 0 (clamped), "
		+ "powder 0.8, liquid 0.5, count 2 when overfilled; got room %s, body %s; room %s, powder %s, "
		+ "liquid %s, count %d") % [
			_f(w.room(a)), _f(w.body_coverage(a)), _f(w.room(b)), _f(w.powder_amount(b)),
			_f(w.liquid_amount(b)), w.count[b]]
	return H.result("world_room_rules", body_ok and over_ok, msg)


static func _test_overflow_keeps_amounts() -> Dictionary:
	## Six distinct portions of 0.1 to 0.6; a seventh substance is refused with its
	## substance absent, the six amounts intact, and a second refusal (another
	## owner) counted too. Break: write the seventh over slot 5 before returning.
	var w := CellWorldF.new(4, 4)
	var c := w.idx(0, 0)
	var base := c * CellWorldF.SLOTS
	for k in range(1, CellWorldF.SLOTS + 1):
		w.add_portion(c, k, 0.1 * k, CellWorldF.OWNER_POWDER)
	var refused := w.add_portion(c, H.GRAVEL, 0.5, CellWorldF.OWNER_POWDER)
	var refused_gas := w.add_portion(c, H.GRAVEL, 0.5, CellWorldF.OWNER_GAS)
	var ok := refused == -1 and refused_gas == -1 and w.overflow_count == 2 and w.count[c] == CellWorldF.SLOTS
	var amounts := PackedStringArray()
	for s in range(CellWorldF.SLOTS):
		ok = ok and w.substance[base + s] == s + 1 and H.near(w.amount[base + s], 0.1 * (s + 1), 1e-6)
		amounts.append("%d:%s" % [w.substance[base + s], _f(w.amount[base + s])])
	ok = ok and w.find_portion(c, H.GRAVEL, CellWorldF.OWNER_POWDER) == -1
	ok = ok and w.find_portion(c, H.GRAVEL, CellWorldF.OWNER_GAS) == -1
	var msg := ("expected both adds -1, overflow 2, count %d, slots 1:0.1 2:0.2 3:0.3 4:0.4 5:0.5 6:0.6, "
		+ "gravel absent as powder and as gas; got adds %d / %d, overflow %d, count %d, slots [%s], "
		+ "gravel powder slot %d, gas slot %d") % [
			CellWorldF.SLOTS, refused, refused_gas, w.overflow_count, w.count[c], ", ".join(amounts),
			w.find_portion(c, H.GRAVEL, CellWorldF.OWNER_POWDER), w.find_portion(c, H.GRAVEL, CellWorldF.OWNER_GAS)]
	return H.result("world_overflow_keeps_amounts", ok, msg)


static func _test_compact_clears_vacated() -> Dictionary:
	## compact drops a portion stored as 1e-6 (float32 keeps it just below
	## AMOUNT_EPS, so the boundary itself is unobservable) and one at 0, keeps
	## 2e-6, writes the survivors densely and clears every vacated slot to
	## substance 0, amount 0, owner none, solvent -1; a second compact changes
	## nothing. Break: skip the else branch that clears vacated slots, or drop
	## at 3e-6.
	var w := CellWorldF.new(4, 4)
	var c := w.idx(2, 2)
	var base := c * CellWorldF.SLOTS
	w.add_portion(c, H.SAND, 0.3, CellWorldF.OWNER_POWDER)
	w.add_portion(c, H.ASH, CellWorldF.AMOUNT_EPS, CellWorldF.OWNER_POWDER)
	w.add_portion(c, H.GRAVEL, 2e-6, CellWorldF.OWNER_POWDER)
	w.add_portion(c, H.STEAM, 0.0, CellWorldF.OWNER_GAS)
	w.compact(c)
	var ok := (w.count[c] == 2 and w.substance[base] == H.SAND and H.near(w.amount[base], 0.3, 1e-6)
		and w.substance[base + 1] == H.GRAVEL and H.near(w.amount[base + 1], 2e-6, 1e-9)
		and w.owner[base + 1] == CellWorldF.OWNER_POWDER)
	var vacated := PackedStringArray()
	for s in range(2, CellWorldF.SLOTS):
		var i := base + s
		ok = ok and w.substance[i] == 0 and w.amount[i] == 0.0 and w.owner[i] == CellWorldF.OWNER_NONE and w.solvent[i] == -1
		vacated.append("%d/%s/%d/%d" % [w.substance[i], _f(w.amount[i]), w.owner[i], w.solvent[i]])
	var sub0: PackedInt32Array = w.substance.duplicate()
	var amt0: PackedFloat32Array = w.amount.duplicate()
	var own0: PackedInt32Array = w.owner.duplicate()
	var solv0: PackedInt32Array = w.solvent.duplicate()
	var count0: PackedInt32Array = w.count.duplicate()
	w.compact(c)
	var noop := (w.substance == sub0 and w.amount == amt0 and w.owner == own0
		and w.solvent == solv0 and w.count == count0)
	var msg := ("expected count 2 with sand 0.3 then gravel 2e-6 (powder), slots 2 to 5 each 0/0/0/-1, "
		+ "second compact a no-op; got count %d, slot 0 %d %s, slot 1 %d %s owner %d, vacated [%s], "
		+ "no-op %s") % [
			w.count[c], w.substance[base], _f(w.amount[base]), w.substance[base + 1],
			String.num_scientific(w.amount[base + 1]), w.owner[base + 1], ", ".join(vacated), str(noop)]
	return H.result("world_compact_clears_vacated", ok and noop, msg)


static func _test_move_into_full_destination() -> Dictionary:
	## Moving into a cell whose six slots hold other keys returns -1, moves nothing,
	## leaves the destination amounts and temperature untouched and counts one
	## overflow. Break: subtract from the source before checking the destination slot.
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, 0.5, CellWorldF.OWNER_POWDER)
	w.temperature[a] = 100.0
	for k in range(CellWorldF.SLOTS):
		w.add_portion(b, H.IRON, 0.1, CellWorldF.OWNER_BODY_BASE + k)
	var e0 := H.total_energy(w, p)
	var slot := w.move_amount(a, 0, b, 0.5, p)
	var ok := (slot == -1 and H.near(w.amount[a * CellWorldF.SLOTS], 0.5, 1e-6) and w.count[b] == CellWorldF.SLOTS
		and is_equal_approx(w.temperature[b], 20.0) and is_equal_approx(w.temperature[a], 100.0)
		and w.overflow_count == 1 and H.near(w.body_coverage(b), 0.6, 1e-6)
		and w.find_portion(b, H.SAND, CellWorldF.OWNER_POWDER) == -1
		and H.near(H.total_energy(w, p), e0, 1e-6))
	var msg := ("expected -1, source sand 0.5 at 100, destination count 6 with body 0.6 at 20 and no sand, "
		+ "overflow 1, energy %s; got %d, source %s at %s, count %d, body %s at %s, sand slot %d, "
		+ "overflow %d, energy %s") % [
			_f(e0), slot, _f(w.amount[a * CellWorldF.SLOTS]), _f(w.temperature[a]), w.count[b],
			_f(w.body_coverage(b)), _f(w.temperature[b]), w.find_portion(b, H.SAND, CellWorldF.OWNER_POWDER),
			w.overflow_count, _f(H.total_energy(w, p))]
	return H.result("world_move_into_full_destination", ok, msg)


static func _test_begin_tick_resets() -> Dictionary:
	## begin_tick clears the spawn requests and the overflow count and nothing else:
	## portions, temperature, carry and settled survive. Break: clear count or
	## temperature in begin_tick, or forget spawn_requests.
	var w := CellWorldF.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.SAND, 0.4, CellWorldF.OWNER_POWDER)
	w.temperature[c] = 55.0
	w.fall_carry[c] = 0.3
	w.settled[c] = 1
	w.spawn_requests.append({"cell": c, "substance": H.SAND, "kind": CellWorldF.KIND_SEDIMENT, "amount": 0.1, "temperature": 55.0})
	w.overflow_count = 3
	w.begin_tick()
	var ok := (w.spawn_requests.is_empty() and w.overflow_count == 0 and w.count[c] == 1
		and H.near(w.powder_amount(c), 0.4, 1e-6) and is_equal_approx(w.temperature[c], 55.0)
		and H.near(w.fall_carry[c], 0.3, 1e-6) and w.settled[c] == 1)
	var msg := ("expected no spawn requests, overflow 0, sand 0.4 kept at 55 with carry 0.3 and settled 1; "
		+ "got %d request(s), overflow %d, count %d, sand %s at %s, carry %s, settled %d") % [
			w.spawn_requests.size(), w.overflow_count, w.count[c], _f(w.powder_amount(c)),
			_f(w.temperature[c]), _f(w.fall_carry[c]), w.settled[c]]
	return H.result("world_begin_tick_resets", ok, msg)


static func _test_add_with_energy_mixes() -> Dictionary:
	## A direct add_with_energy weights by thermal mass: water 0.5 (M 0.5) at 20
	## plus sand 1.0 (M 1.0 * 2.5 * 0.2 = 0.5) at 100 gives (0.5*20 + 0.5*100) / 1
	## = 60, not the amount-weighted (0.5*20 + 1.0*100) / 1.5 = 73.3. A refused
	## add (no free slot) returns -1 and leaves the temperature at 20.
	## Break: weight by amount instead of density * heat_capacity.
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var c := w.idx(0, 0)
	w.add_portion(c, H.WATER, 0.5, CellWorldF.OWNER_LIQUID)
	w.temperature[c] = 20.0
	var slot := w.add_with_energy(c, H.SAND, 1.0, CellWorldF.OWNER_POWDER, 100.0, p)
	var mixed_ok := slot == 1 and H.near(w.temperature[c], 60.0, 1e-3) and H.near(w.powder_amount(c), 1.0, 1e-6)
	var d := w.idx(1, 0)
	for k in range(CellWorldF.SLOTS):
		w.add_portion(d, H.IRON, 0.1, CellWorldF.OWNER_BODY_BASE + k)
	var refused := w.add_with_energy(d, H.SAND, 1.0, CellWorldF.OWNER_POWDER, 100.0, p)
	var refused_ok := refused == -1 and is_equal_approx(w.temperature[d], 20.0) and w.overflow_count == 1
	var msg := ("expected slot 1 and 60 degrees within 1e-3 with sand 1 (not 73.3), refused add -1 at 20 "
		+ "with overflow 1; got slot %d, %s degrees, sand %s, refused %d at %s, overflow %d") % [
			slot, _f(w.temperature[c]), _f(w.powder_amount(c)), refused, _f(w.temperature[d]), w.overflow_count]
	return H.result("world_add_with_energy_mixes", mixed_ok and refused_ok, msg)


static func _test_thermal_mass_raw() -> Dictionary:
	## thermal_mass_raw is 0 for an empty open cell and 5e-6 for sand 1e-5 (1e-5 *
	## 2.5 * 0.2), both floored to M_MIN by thermal_mass; a wall's raw mass equals
	## its floored mass. Break: floor inside thermal_mass_raw.
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var empty := w.idx(0, 0)
	var tiny := w.idx(1, 0)
	w.add_portion(tiny, H.SAND, 1e-5, CellWorldF.OWNER_POWDER)
	var wall := w.idx(2, 0)
	w.mask[wall] = CellWorldF.MASK_WALL
	w.wall_substance[wall] = H.IRON
	var ok := (w.thermal_mass_raw(empty, p) == 0.0 and is_equal_approx(w.thermal_mass(empty, p), CellWorldF.M_MIN)
		and H.near(w.thermal_mass_raw(tiny, p), 5e-6, 1e-12) and is_equal_approx(w.thermal_mass(tiny, p), CellWorldF.M_MIN)
		and H.near(w.thermal_mass_raw(wall, p), 7.87 * 0.11, 1e-6)
		and is_equal_approx(w.thermal_mass(wall, p), w.thermal_mass_raw(wall, p)))
	var msg := ("expected raw 0 and floored %s for an empty cell, raw 5e-6 and floored %s for sand 1e-5, "
		+ "wall raw %s equal to floored; got empty %s / %s, tiny %s / %s, wall %s / %s") % [
			_f(CellWorldF.M_MIN), _f(CellWorldF.M_MIN), _f(7.87 * 0.11), String.num_scientific(w.thermal_mass_raw(empty, p)),
			_f(w.thermal_mass(empty, p)), String.num_scientific(w.thermal_mass_raw(tiny, p)), _f(w.thermal_mass(tiny, p)),
			_f(w.thermal_mass_raw(wall, p)), _f(w.thermal_mass(wall, p))]
	return H.result("world_thermal_mass_raw", ok, msg)


static func _test_conductivity_amount_weighted() -> Dictionary:
	## conductivity_of weights by amount: sand 0.5 (k 0.3) with air 1.0 (k 0.02)
	## gives (0.5 * 0.3 + 1.0 * 0.02) / 1.5 = 0.11333, not the plain mean 0.16
	## (the equal amounts of world_thermal_mass cannot tell the two apart).
	## Break: divide by count[cell] instead of the amount total.
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var c := w.idx(1, 1)
	w.add_portion(c, H.SAND, 0.5, CellWorldF.OWNER_POWDER)
	w.add_portion(c, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	var k := w.conductivity_of(c, p)
	var ok := H.near(k, 0.17 / 1.5, 1e-4) and not H.near(k, 0.16, 1e-4)
	var msg := "expected conductivity %s within 1e-4 (not the plain mean 0.16); got %s" % [_f(0.17 / 1.5), _f(k)]
	return H.result("world_conductivity_amount_weighted", ok, msg)


static func _test_can_take() -> Dictionary:
	## can_take(cell, subs, own) is true when every listed substance is already
	## held under that owner (key sub, own, solvent -1) or fits in one of the
	## SLOTS - count free slots. A cell with air (gas) and sand (powder): [AIR]
	## as gas true (held), [STEAM] as gas true (four free slots). A cell full of
	## six body portions (OWNER_BODY_BASE + k, 0.01 each; iron but for k = 0,
	## which is sand): [AIR] as gas false (missing, no slot); [SAND] as powder
	## false (the sand is a body portion, another key); [SAND] as
	## OWNER_BODY_BASE true. A cell with five iron body portions: [AIR, STEAM]
	## as gas false (two missing, one slot), [AIR] as gas true. Break: ignore the
	## owner in the lookup ([SAND] as powder true), or count missing substances
	## against SLOTS instead of free slots ([AIR] in the full cell true).
	var w := CellWorldF.new(4, 4)
	var mixed := w.idx(0, 0)
	w.add_portion(mixed, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	w.add_portion(mixed, H.SAND, 0.5, CellWorldF.OWNER_POWDER)
	var held := w.can_take(mixed, PackedInt32Array([H.AIR]), CellWorldF.OWNER_GAS)
	var fits := w.can_take(mixed, PackedInt32Array([H.STEAM]), CellWorldF.OWNER_GAS)
	var full := w.idx(1, 0)
	for k in range(CellWorldF.SLOTS):
		w.add_portion(full, H.SAND if k == 0 else H.IRON, 0.01, CellWorldF.OWNER_BODY_BASE + k)
	var full_air := w.can_take(full, PackedInt32Array([H.AIR]), CellWorldF.OWNER_GAS)
	var full_sand_powder := w.can_take(full, PackedInt32Array([H.SAND]), CellWorldF.OWNER_POWDER)
	var full_sand_body := w.can_take(full, PackedInt32Array([H.SAND]), CellWorldF.OWNER_BODY_BASE)
	var five := w.idx(2, 0)
	for k in range(CellWorldF.SLOTS - 1):
		w.add_portion(five, H.IRON, 0.01, CellWorldF.OWNER_BODY_BASE + k)
	var two_missing := w.can_take(five, PackedInt32Array([H.AIR, H.STEAM]), CellWorldF.OWNER_GAS)
	var one_missing := w.can_take(five, PackedInt32Array([H.AIR]), CellWorldF.OWNER_GAS)
	var ok := (held and fits and not full_air and not full_sand_powder and full_sand_body
		and not two_missing and one_missing and w.count[full] == CellWorldF.SLOTS
		and w.count[five] == CellWorldF.SLOTS - 1)
	var msg := ("expected true / true for air and steam as gas in a cell with air and sand, false / false / true "
		+ "for air as gas, sand as powder and sand as body in a cell of six body portions, false / true for "
		+ "[air, steam] and [air] as gas in a cell of five; got %s / %s, %s / %s / %s, %s / %s (counts %d, %d)") % [
			str(held), str(fits), str(full_air), str(full_sand_powder), str(full_sand_body), str(two_missing),
			str(one_missing), w.count[full], w.count[five]]
	return H.result("world_can_take", ok, msg)
