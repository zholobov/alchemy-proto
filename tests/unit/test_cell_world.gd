class_name TestCellWorld
extends RefCounted
## Unit tests for the integer CellWorld: portions, room, thermal mass, energy
## shares and the state hash (exact arithmetic design sections 4 and 5, R2,
## R3, P7). Every expected value is an integer derived in the test's comment
## from the chain the world states above its function; every assertion is an
## exact equality.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const ONE := FixedMath.FRAC_ONE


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
		_test_ambient_air(),
		_test_ambient_water(),
		_test_empty_cell_no_temperature(),
		_test_wall_thermal_mass(),
		_test_move_carries_energy_share(),
		_test_move_all_carries_all(),
		_test_move_remainder_stays(),
		_test_add_with_energy_sums(),
		_test_compact_drops_zero_only(),
		_test_state_hash(),
		_test_state_hash_all_arrays(),
		_test_range_amount(),
		_test_energy_share_zero_mass(),
		_test_thermal_mass_fine(),
		_test_portion_bound(),
		_test_thermal_mass_fine_wide(),
		_test_energy_share_wide(),
		_test_range_liquid_portion(),
		_test_ambient_energy_of(),
		_test_liquid_amount_excludes_bubbles(),
		_test_liquid_energy_share(),
		_test_move_owner(),
		_test_liquid_density(),
		_test_carrier_amount(),
		_test_carrier_mass(),
		_test_liquid_density_is_the_quotient(),
		_test_is_powder(),
	]


static func _test_arrays_sized() -> Dictionary:
	## Arrays sized for 8x8, defaults set: no temperature array, energy 0 and
	## no advection carry in a fresh cell. Break: forget a resize, or fill
	## rise_carry_sub with 0.
	var w := CellWorld.new(8, 8)
	var ok := (w.cell_count == 64 and w.substance.size() == 64 * CellWorld.SLOTS
		and w.count.size() == 64 and w.solvent[5] == -1 and w.energy[63] == 0
		and w.rise_carry_sub[63] == -1
		and w.mask[0] == CellWorld.MASK_OPEN and w.idx(3, 2) == 19
		and w.cell_x(19) == 3 and w.cell_y(19) == 2 and not w.in_bounds(8, 0))
	var msg := ("expected cell_count 64, substance size %d, count size 64, solvent[5] -1, "
		+ "energy[63] 0, rise_carry_sub[63] -1, mask[0] %d, idx(3,2) 19, cell_x(19) 3, cell_y(19) 2, "
		+ "in_bounds(8,0) false; got cell_count %d, substance size %d, count size %d, idx(3,2) %d, "
		+ "cell_x(19) %d, cell_y(19) %d, in_bounds(8,0) %s") % [
			64 * CellWorld.SLOTS, CellWorld.MASK_OPEN, w.cell_count,
			w.substance.size(), w.count.size(), w.idx(3, 2), w.cell_x(19), w.cell_y(19),
			str(w.in_bounds(8, 0))]
	if w.solvent.size() > 5 and w.energy.size() > 63 and w.rise_carry_sub.size() > 63 and w.mask.size() > 0:
		msg += ", solvent[5] %d, energy[63] %d, rise_carry_sub[63] %d, mask[0] %d" % [
			w.solvent[5], w.energy[63], w.rise_carry_sub[63], w.mask[0]]
	return H.result("world_arrays_sized", ok, msg)


static func _test_add_merges_same_key() -> Dictionary:
	## Same substance+owner merges (300_000 + 200_000 = 500_000 quanta in slot
	## 0), another owner is a new slot. Break: compare only the substance in
	## find_portion.
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	var s0 := w.add_portion(c, H.SAND, 300_000, CellWorld.OWNER_POWDER)
	var s1 := w.add_portion(c, H.SAND, 200_000, CellWorld.OWNER_POWDER)
	var s2 := w.add_portion(c, H.SAND, 100_000, CellWorld.OWNER_BODY_BASE)
	var ok := (s0 == 0 and s1 == 0 and s2 == 1 and w.count[c] == 2
		and w.amount[c * CellWorld.SLOTS] == 500_000
		and w.find_portion(c, H.SAND, CellWorld.OWNER_BODY_BASE) == 1
		and w.find_portion(c, H.ASH, CellWorld.OWNER_POWDER) == -1)
	var msg := ("expected slots 0, 0, 1, count 2, amount[0] 500000, sand/body slot 1, ash/powder slot -1; "
		+ "got slots %d, %d, %d, count %d, amount[0] %d, sand/body slot %d, ash/powder slot %d") % [
			s0, s1, s2, w.count[c], w.amount[c * CellWorld.SLOTS],
			w.find_portion(c, H.SAND, CellWorld.OWNER_BODY_BASE),
			w.find_portion(c, H.ASH, CellWorld.OWNER_POWDER)]
	return H.result("world_add_merges_same_key", ok, msg)


static func _test_room_and_queries() -> Dictionary:
	## Gas and dissolved portions take no room; walls have none. Sand ONE/2
	## (524_288) powder, water ONE/4 (262_144) liquid, air ONE gas, ash ONE/16
	## dissolved in the water: room = ONE - 524_288 - 262_144 = 262_144;
	## room_taking_density = mass_of(524_288, sand) + mass_of(262_144, water)
	## = ((524_288 * 2_621_440) >> 20) + ((262_144 * 1_048_576) >> 20)
	## = 1_310_720 + 262_144 = 1_572_864 (the air and the dissolved ash count
	## for nothing). Break: count gas in room, or skip the >> 20 in mass_of.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(1, 1)
	w.add_portion(c, H.SAND, ONE / 2, CellWorld.OWNER_POWDER)
	var water := w.add_portion(c, H.WATER, ONE / 4, CellWorld.OWNER_LIQUID)
	w.add_portion(c, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.add_portion(c, H.ASH, ONE / 16, CellWorld.OWNER_LIQUID, water)
	var open_room := w.room(c)
	var density := w.room_taking_density(c, p)
	var ok := (open_room == 262_144 and w.gas_quantity(c) == ONE
		and w.powder_amount(c) == 524_288 and w.liquid_amount(c, p) == 262_144
		and w.body_coverage(c) == 0 and density == 1_572_864)
	w.mask[c] = CellWorld.MASK_WALL
	ok = ok and w.room(c) == 0
	var msg := ("expected room 262144, gas %d, powder 524288, liquid 262144, body 0, density 1572864, "
		+ "wall room 0; got room %d, gas %d, powder %d, liquid %d, body %d, density %d, wall room %d") % [
			ONE, open_room, w.gas_quantity(c), w.powder_amount(c), w.liquid_amount(c, p),
			w.body_coverage(c), density, w.room(c)]
	return H.result("world_room_and_queries", ok, msg)


static func _test_overflow_counted_not_crashing() -> Dictionary:
	## Seventh portion refused, counted, reset by begin_tick. Break: write the
	## seventh over slot 5, or forget overflow_count in begin_tick.
	var w := CellWorld.new(4, 4)
	var c := w.idx(0, 0)
	for sub in range(1, CellWorld.SLOTS + 1):
		w.add_portion(c, sub, 100_000, CellWorld.OWNER_POWDER)
	var extra := w.add_portion(c, 99, 100_000, CellWorld.OWNER_POWDER)
	var ok := extra == -1 and w.overflow_count == 1 and w.count[c] == CellWorld.SLOTS
	var overflow_before := w.overflow_count
	var amounts := PackedStringArray()
	for s in range(CellWorld.SLOTS):
		ok = ok and w.amount[c * CellWorld.SLOTS + s] == 100_000
		amounts.append(str(w.amount[c * CellWorld.SLOTS + s]))
	w.begin_tick()
	ok = ok and w.overflow_count == 0
	var msg := ("expected extra -1, overflow 1, count %d, every amount 100000, overflow after begin_tick 0; "
		+ "got extra %d, overflow %d, count %d, amounts [%s], overflow after begin_tick %d") % [
			CellWorld.SLOTS, extra, overflow_before, w.count[c], ", ".join(amounts), w.overflow_count]
	return H.result("world_overflow_counted", ok, msg)


static func _test_compact_drops_empty_and_orphans() -> Dictionary:
	## A solvent at amount 0 and its solute are dropped, a surviving solute is
	## re-pointed to its solvent's new slot. Break: keep the solute whose
	## solvent is dropped, or skip the solvent re-pointing.
	var w := CellWorld.new(4, 4)
	var c := w.idx(0, 0)
	w.add_portion(c, H.SAND, 200_000, CellWorld.OWNER_POWDER)
	var water := w.add_portion(c, H.WATER, 0, CellWorld.OWNER_LIQUID)
	w.add_portion(c, H.ASH, 100_000, CellWorld.OWNER_LIQUID, water)
	var steam := w.add_portion(c, H.STEAM, 500_000, CellWorld.OWNER_GAS)
	w.add_portion(c, H.ASH, 100_000, CellWorld.OWNER_GAS, steam)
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
	## Thermal mass is the sum over portions of (mass_of * heat_capacity_q)
	## >> 20, each portion floored, walls count their material, and an empty
	## open cell has 0 (no M_MIN floor). Sand ONE: mass (ONE * 2_621_440) >> 20
	## = 2_621_440; (2_621_440 * 209_715) >> 20 = 549_755_289_600 >> 20 =
	## 524_287 (the exact 524_287.5 floors). Air ONE: mass 1258; (1258 *
	## 251_658) >> 20 = 316_585_764 >> 20 = 301. Mixed cell 524_287 + 301 =
	## 524_588. Iron wall (8_252_293 * 115_343) >> 20 = 951_844_231_499 >> 20 =
	## 907_749. Conductivity of the mixed cell: k = ((ONE * 314_572) >> 20) +
	## ((ONE * 20_971) >> 20) = 335_543 over the amount total 2_097_152:
	## mul_div(335_543, ONE, 2_097_152) = 335_543 / 2 = 167_771 (floor of
	## 167_771.5); the wall reads iron's 83_886_080. Break: floor the empty
	## cell to a minimum, or shift the sum once instead of each portion.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(0, 0)
	var empty_m := w.thermal_mass(c, p)
	w.add_portion(c, H.SAND, ONE, CellWorld.OWNER_POWDER)
	w.add_portion(c, H.AIR, ONE, CellWorld.OWNER_GAS)
	var wall := w.idx(1, 0)
	w.mask[wall] = CellWorld.MASK_WALL
	w.wall_substance[wall] = H.IRON
	var ok := (empty_m == 0 and w.thermal_mass(c, p) == 524_588 and w.thermal_mass(wall, p) == 907_749
		and w.conductivity_of(c, p) == 167_771 and w.conductivity_of(wall, p) == 83_886_080)
	var msg := ("expected empty M 0, mixed M 524588, wall M 907749, mixed k 167771, wall k 83886080; "
		+ "got empty M %d, mixed M %d, wall M %d, mixed k %d, wall k %d") % [
			empty_m, w.thermal_mass(c, p), w.thermal_mass(wall, p), w.conductivity_of(c, p),
			w.conductivity_of(wall, p)]
	return H.result("world_thermal_mass", ok, msg)


static func _test_move_carries_energy() -> Dictionary:
	## Sand at 373 degrees arriving in an empty cell brings every energy
	## quantum, so the destination reads the source's temperature. Sand ONE
	## has thermal mass 524_287; energy_at(524_287, 373 << 16 = 24_444_928) =
	## (524_287 * 24_444_928) >> 22 = 12_816_157_966_336 >> 22 = 3_055_610
	## (floor of 3_055_610.17). Its temperature_q = (3_055_610 << 22) /
	## 524_287 = 12_816_157_245_440 / 524_287 = 24_444_926, two quanta under
	## 373 degrees by that floor. Moving the whole portion: its fine thermal
	## mass (ONE * 2_621_440 * 209_715) >> 30 = 536_870_400 is the cell's, so
	## all 3_055_610 move and the source keeps 0; the destination reads
	## 24_444_926 and the energy sum is unchanged. Break:
	## take mul_div for the whole portion only when s_moved > C, or leave the
	## carried energy in the source.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, ONE, CellWorld.OWNER_POWDER)
	w.energy[a] = w.energy_at(w.thermal_mass(a, p), 373 << FixedMath.TEMP_SHIFT)
	var e_before := H.total_energy(w)
	var t_before := w.temperature_q(a, p)
	var slot := w.move_amount(a, 0, b, ONE, p)
	w.compact(a)
	var ok := (slot == 0 and w.count[a] == 0 and w.powder_amount(b) == ONE
		and e_before == 3_055_610 and t_before == 24_444_926
		and w.energy[b] == 3_055_610 and w.energy[a] == 0
		and w.temperature_q(b, p) == 24_444_926 and H.total_energy(w) == e_before)
	var msg := ("expected slot 0, count[a] 0, powder(b) %d, energy before 3055610 at 24444926, "
		+ "energy[b] 3055610, energy[a] 0, T_b 24444926, total unchanged; got slot %d, count[a] %d, "
		+ "powder(b) %d, energy before %d at %d, energy[b] %d, energy[a] %d, T_b %d, total %d") % [
			ONE, slot, w.count[a], w.powder_amount(b), e_before, t_before, w.energy[b], w.energy[a],
			w.temperature_q(b, p), H.total_energy(w)]
	return H.result("world_move_carries_energy", ok, msg)


static func _test_move_mixes_temperatures() -> Dictionary:
	## Equal thermal masses at 373 and 293 degrees mix to 333. Water, so the
	## thermal masses are powers of two and nothing floors: water ONE at a,
	## energy_at(1_048_576, 373 << 16 = 24_444_928) = 24_444_928 >> 2 =
	## 6_111_232; water ONE/2 at b at ambient, e_ambient(524_288) =
	## (524_288 * 19_202_048) >> 22 = 19_202_048 >> 3 = 2_400_256. Moving
	## ONE/2 (fine thermal mass 2^29 = 536_870_912 of the cell's 2^30) carries
	## mul_div(6_111_232, 536_870_912, 1_073_741_824) = 3_055_616: b holds
	## 5_455_872 over the coarse 1_048_576, so
	## temperature_q = 5_455_872 << 2 = 21_823_488 = 333 << 16; a keeps
	## 3_055_616 over 524_288, temperature_q = 3_055_616 << 3 = 24_444_928 =
	## 373 << 16. Break: carry energy by amount instead of thermal mass (the
	## same here), or forget to subtract it from the source (a reads 746).
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.WATER, ONE, CellWorld.OWNER_LIQUID)
	w.energy[a] = w.energy_at(w.thermal_mass(a, p), 373 << FixedMath.TEMP_SHIFT)
	w.add_portion(b, H.WATER, ONE / 2, CellWorld.OWNER_LIQUID)
	w.set_ambient(b, p)
	var e_a := w.energy[a]
	var e_b := w.energy[b]
	w.move_amount(a, 0, b, ONE / 2, p)
	var ok := (e_a == 6_111_232 and e_b == 2_400_256
		and w.energy[b] == 5_455_872 and w.energy[a] == 3_055_616
		and w.temperature_q(b, p) == 333 << FixedMath.TEMP_SHIFT
		and w.temperature_q(a, p) == 373 << FixedMath.TEMP_SHIFT
		and w.liquid_amount(a, p) == ONE / 2 and w.liquid_amount(b, p) == ONE)
	var msg := ("expected energies 6111232 and 2400256 before, 3055616 and 5455872 after, T_b %d, T_a %d, "
		+ "water(a) %d, water(b) %d; got energies %d and %d before, %d and %d after, T_b %d, T_a %d, "
		+ "water(a) %d, water(b) %d") % [
			333 << FixedMath.TEMP_SHIFT, 373 << FixedMath.TEMP_SHIFT, ONE / 2, ONE, e_a, e_b,
			w.energy[a], w.energy[b], w.temperature_q(b, p), w.temperature_q(a, p),
			w.liquid_amount(a, p), w.liquid_amount(b, p)]
	return H.result("world_move_mixes", ok, msg)


static func _test_move_never_overdraws() -> Dictionary:
	## Moving more than present moves what is there, and a move from an empty
	## slot returns -1 and changes nothing. Break: skip the clamp of m to the
	## slot's amount.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, ONE / 4, CellWorld.OWNER_POWDER)
	var first := w.move_amount(a, 0, b, 5 * ONE, p)
	var left := w.amount[a * CellWorld.SLOTS]
	var moved := w.powder_amount(b)
	var second := w.move_amount(a, 0, b, ONE, p)
	var ok := (first == 0 and left == 0 and moved == ONE / 4 and second == -1
		and w.powder_amount(b) == ONE / 4 and w.amount[a * CellWorld.SLOTS] == 0)
	var msg := ("expected first move slot 0, amount[a,0] 0, powder(b) %d, second move -1 leaving both; "
		+ "got first %d, amount[a,0] %d, powder(b) %d, second %d, then powder(b) %d, amount[a,0] %d") % [
			ONE / 4, first, left, moved, second, w.powder_amount(b), w.amount[a * CellWorld.SLOTS]]
	return H.result("world_move_never_overdraws", ok, msg)


static func _test_subfloor_first_mass() -> Dictionary:
	## A trace far below the float era's M_MIN floor (0.0001 of a cell, 104
	## quanta) has an exact thermal mass and carries its whole energy into an
	## empty cell. Sand 100 quanta: mass (100 * 2_621_440) >> 20 = 250;
	## thermal mass (250 * 209_715) >> 20 = 52_428_750 >> 20 = 49. With energy
	## 1000 the source reads (1000 << 22) / 49 = 4_194_304_000 / 49 =
	## 85_598_040 (a trace reads hot, R6). Moving all 100: the fine thermal
	## mass (100 * 2_621_440 * 209_715) >> 30 = 51_199 is the cell's and
	## carries all 1000; the destination reads 85_598_040 and the sum is 1000.
	## Break: floor thermal_mass at a minimum (the source reads a cold trace),
	## or carry mul_div(1000, 49, 49) through a float.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, 100, CellWorld.OWNER_POWDER)
	w.energy[a] = 1000
	var m_a := w.thermal_mass(a, p)
	var t_a := w.temperature_q(a, p)
	w.move_amount(a, 0, b, w.amount[a * CellWorld.SLOTS], p)
	var ok := (m_a == 49 and t_a == 85_598_040 and w.energy[b] == 1000 and w.energy[a] == 0
		and w.temperature_q(b, p) == 85_598_040 and H.total_energy(w) == 1000)
	var msg := "expected M_a 49, T_a 85598040, energy[b] 1000, energy[a] 0, T_b 85598040, total 1000; got M_a %d, T_a %d, energy[b] %d, energy[a] %d, T_b %d, total %d" % [
		m_a, t_a, w.energy[b], w.energy[a], w.temperature_q(b, p), H.total_energy(w)]
	return H.result("world_subfloor_first_mass", ok, msg)


static func _test_subfloor_same_temperature() -> Dictionary:
	## Air arriving at ambient into a cell of air at ambient, both below the
	## float era's M_MIN: the energies sum exactly and the derived temperature
	## is the chain's floor, with no floor on the thermal mass. Air 3 * ONE /
	## 16 = 196_608: mass (196_608 * 1258) >> 20 = 247_332_864 >> 20 = 235;
	## thermal mass (235 * 251_658) >> 20 = 59_139_630 >> 20 = 56; e_ambient
	## (56 * 19_202_048) >> 22 = 1_075_314_688 >> 22 = 256. Air ONE / 16 =
	## 65_536: mass 82_444_288 >> 20 = 78; thermal mass 19_629_324 >> 20 = 18;
	## e_ambient 345_636_864 >> 22 = 82. After the add the merged portion is
	## 262_144 with energy 256 + 82 = 338; its mass is 329_777_152 >> 20 = 314
	## and thermal mass 79_020_612 >> 20 = 75 (more than 56 + 18: the floors
	## fell differently), so temperature_q = (338 << 22) / 75 = 1_417_674_752 /
	## 75 = 18_902_330, below ambient because each e_ambient floored and the
	## merged thermal mass gained a quantum. Break: recompute the energy from a
	## temperature in add_with_energy, or floor the thermal mass.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(0, 0)
	w.add_portion(c, H.AIR, 3 * ONE / 16, CellWorld.OWNER_GAS)
	w.set_ambient(c, p)
	var e_before := w.energy[c]
	var s_in := w.thermal_mass_of(ONE / 16, H.AIR, p)
	var e_in := w.e_ambient(s_in)
	w.add_with_energy(c, H.AIR, ONE / 16, CellWorld.OWNER_GAS, e_in)
	var ok := (e_before == 256 and s_in == 18 and e_in == 82 and w.energy[c] == 338
		and w.thermal_mass(c, p) == 75 and w.temperature_q(c, p) == 18_902_330
		and w.gas_quantity(c) == ONE / 4)
	var msg := ("expected energy 256 before, arriving thermal mass 18 with energy 82, energy 338 after, "
		+ "thermal mass 75, T 18902330, air %d; got %d before, arriving %d with %d, %d after, "
		+ "thermal mass %d, T %d, air %d") % [
			ONE / 4, e_before, s_in, e_in, w.energy[c], w.thermal_mass(c, p), w.temperature_q(c, p),
			w.gas_quantity(c)]
	return H.result("world_subfloor_same_temperature", ok, msg)


static func _test_constants() -> Dictionary:
	## The 4.1 table, the owner, mask and spawn-kind codes, and the thresholds
	## the world owns as quanta: T_AMBIENT_Q = 293 * 65_536 = 19_202_048,
	## LIQ_MIN_Q = ONE / 8 = 131_072, R_MIN_Q = ONE / 20 = 52_428 (floor of
	## 52_428.8); a default world is W x H. Break: change any value (SLOTS 5,
	## R_MIN_Q rounded to 52_429).
	var w := CellWorld.new()
	var ok := (CellWorld.W == 96 and CellWorld.H == 72 and CellWorld.CELL_PX == 8
		and CellWorld.SLOTS == 6 and CellWorld.STAMP_SLOTS == 8 and CellWorld.CHUNK == 8
		and CellWorld.PARTICLES_PER_CELL == 8
		and w.width == 96 and w.height == 72 and w.cell_count == 6912
		and CellWorld.OWNER_NONE == 0 and CellWorld.OWNER_POWDER == 1 and CellWorld.OWNER_GAS == 2
		and CellWorld.OWNER_LIQUID == 3 and CellWorld.OWNER_BODY_BASE == 4
		and CellWorld.MASK_OPEN == 0 and CellWorld.MASK_WALL == 1 and CellWorld.MASK_SKY == 2
		and CellWorld.KIND_LIQUID == 0 and CellWorld.KIND_GAS == 1 and CellWorld.KIND_SEDIMENT == 2
		and CellWorld.T_AMBIENT_Q == 19_202_048 and CellWorld.LIQ_MIN_Q == 131_072
		and CellWorld.R_MIN_Q == 52_428)
	var msg := ("expected W 96, H 72, CELL_PX 8, SLOTS 6, STAMP_SLOTS 8, CHUNK 8, PARTICLES_PER_CELL 8, "
		+ "default world 96x72 = 6912, owners 0/1/2/3/4, masks 0/1/2, kinds 0/1/2, T_AMBIENT_Q 19202048, "
		+ "LIQ_MIN_Q 131072, R_MIN_Q 52428; got W %d, H %d, CELL_PX %d, SLOTS %d, STAMP_SLOTS %d, CHUNK %d, "
		+ "PARTICLES_PER_CELL %d, world %dx%d = %d, owners %d/%d/%d/%d/%d, masks %d/%d/%d, kinds %d/%d/%d, "
		+ "T_AMBIENT_Q %d, LIQ_MIN_Q %d, R_MIN_Q %d") % [
			CellWorld.W, CellWorld.H, CellWorld.CELL_PX, CellWorld.SLOTS, CellWorld.STAMP_SLOTS,
			CellWorld.CHUNK, CellWorld.PARTICLES_PER_CELL, w.width, w.height, w.cell_count,
			CellWorld.OWNER_NONE, CellWorld.OWNER_POWDER, CellWorld.OWNER_GAS, CellWorld.OWNER_LIQUID,
			CellWorld.OWNER_BODY_BASE, CellWorld.MASK_OPEN, CellWorld.MASK_WALL, CellWorld.MASK_SKY,
			CellWorld.KIND_LIQUID, CellWorld.KIND_GAS, CellWorld.KIND_SEDIMENT, CellWorld.T_AMBIENT_Q,
			CellWorld.LIQ_MIN_Q, CellWorld.R_MIN_Q]
	return H.result("world_constants", ok, msg)


static func _test_array_sizes() -> Dictionary:
	## Every per-slot array is cell_count * SLOTS, every per-cell array
	## cell_count (energy and the two advection carries included), the stamp
	## records cell_count * STAMP_SLOTS, and the defaults hold: slots 0/0/none/
	## -1, cells count 0, energy 0, open, wall 0, carries 0, rise_carry_sub -1,
	## settled 0, stamps 0. Break: drop one resize in _init or fill
	## rise_carry_sub with 0.
	var w := CellWorld.new(5, 3)
	var n := 15
	var ns := n * CellWorld.SLOTS
	var nst := n * CellWorld.STAMP_SLOTS
	var sizes_ok := (w.cell_count == n and w.substance.size() == ns and w.amount.size() == ns
		and w.owner.size() == ns and w.solvent.size() == ns and w.count.size() == n
		and w.energy.size() == n and w.mask.size() == n and w.wall_substance.size() == n
		and w.fall_carry.size() == n and w.rise_carry_sub.size() == n and w.rise_carry.size() == n
		and w.settled.size() == n and w.stamp_count.size() == n
		and w.stamp_body.size() == nst and w.stamp_cell.size() == nst and w.stamp_cov.size() == nst)
	var defaults_ok := sizes_ok
	var bad := "none"
	if sizes_ok:
		for i in range(ns):
			if w.substance[i] != 0 or w.amount[i] != 0 or w.owner[i] != CellWorld.OWNER_NONE or w.solvent[i] != -1:
				defaults_ok = false
				bad = "slot %d: substance %d amount %d owner %d solvent %d" % [
					i, w.substance[i], w.amount[i], w.owner[i], w.solvent[i]]
				break
		for c in range(n):
			if (w.count[c] != 0 or w.energy[c] != 0 or w.mask[c] != CellWorld.MASK_OPEN
					or w.wall_substance[c] != 0 or w.fall_carry[c] != 0 or w.rise_carry_sub[c] != -1
					or w.rise_carry[c] != 0 or w.settled[c] != 0 or w.stamp_count[c] != 0):
				defaults_ok = false
				bad = "cell %d: count %d energy %d mask %d wall %d carry %d rise_sub %d rise %d settled %d stamps %d" % [
					c, w.count[c], w.energy[c], w.mask[c], w.wall_substance[c], w.fall_carry[c],
					w.rise_carry_sub[c], w.rise_carry[c], w.settled[c], w.stamp_count[c]]
				break
	defaults_ok = defaults_ok and w.overflow_count == 0 and w.spawn_requests.is_empty()
	var msg := ("expected 5x3: slot arrays %d, cell arrays 15, stamp arrays %d, every slot 0/0/none/-1, "
		+ "every cell count 0, energy 0, open, wall 0, carries 0, rise_carry_sub -1, settled 0, stamps 0, "
		+ "overflow 0, no spawn requests; got cell_count %d, substance %d, amount %d, owner %d, solvent %d, "
		+ "count %d, energy %d, mask %d, wall_substance %d, fall_carry %d, rise_carry_sub %d, rise_carry %d, "
		+ "settled %d, stamp_count %d, stamp_body %d, stamp_cell %d, stamp_cov %d, first bad default %s, "
		+ "overflow %d, spawn requests %d") % [
			ns, nst, w.cell_count, w.substance.size(), w.amount.size(), w.owner.size(), w.solvent.size(),
			w.count.size(), w.energy.size(), w.mask.size(), w.wall_substance.size(),
			w.fall_carry.size(), w.rise_carry_sub.size(), w.rise_carry.size(), w.settled.size(),
			w.stamp_count.size(), w.stamp_body.size(), w.stamp_cell.size(), w.stamp_cov.size(), bad,
			w.overflow_count, w.spawn_requests.size()]
	return H.result("world_array_sizes", sizes_ok and defaults_ok, msg)


static func _test_in_bounds_edges() -> Dictionary:
	## The four corners are inside, one past each edge is outside, and the last
	## cell round-trips through idx / cell_x / cell_y. Break: make in_bounds use
	## x > 0 or x <= width.
	var w := CellWorld.new(5, 3)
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
	## The merge key is (substance, owner, solvent): ash dissolved in water and
	## free ash of the same owner are two portions; a second dissolved add
	## merges (100_000 + 50_000 = 150_000). Break: drop the solvent comparison
	## from find_portion.
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	var water := w.add_portion(c, H.WATER, ONE / 2, CellWorld.OWNER_LIQUID)
	var free_ash := w.add_portion(c, H.ASH, 100_000, CellWorld.OWNER_LIQUID)
	var dissolved := w.add_portion(c, H.ASH, 100_000, CellWorld.OWNER_LIQUID, water)
	var again := w.add_portion(c, H.ASH, 50_000, CellWorld.OWNER_LIQUID, water)
	var base := c * CellWorld.SLOTS
	var ok := (water == 0 and free_ash == 1 and dissolved == 2 and again == 2 and w.count[c] == 3
		and w.amount[base + 1] == 100_000 and w.amount[base + 2] == 150_000
		and w.find_portion(c, H.ASH, CellWorld.OWNER_LIQUID) == 1
		and w.find_portion(c, H.ASH, CellWorld.OWNER_LIQUID, water) == 2
		and w.solvent[base + 2] == water and w.solvent[base + 1] == -1)
	var msg := ("expected slots water 0, free ash 1, dissolved ash 2, second dissolved add 2, count 3, "
		+ "amounts [1] 100000 [2] 150000, find free ash 1, find dissolved ash 2, solvent[2] 0, solvent[1] -1; "
		+ "got slots %d, %d, %d, %d, count %d, amounts [1] %d [2] %d, find free %d, find dissolved %d, "
		+ "solvent[2] %d, solvent[1] %d") % [
			water, free_ash, dissolved, again, w.count[c], w.amount[base + 1], w.amount[base + 2],
			w.find_portion(c, H.ASH, CellWorld.OWNER_LIQUID),
			w.find_portion(c, H.ASH, CellWorld.OWNER_LIQUID, water), w.solvent[base + 2], w.solvent[base + 1]]
	return H.result("world_merge_key_includes_solvent", ok, msg)


static func _test_room_rules() -> Dictionary:
	## A body portion takes room (ONE/4 leaves 786_432); an overfilled cell
	## (powder 3 * ONE / 4 plus liquid ONE / 2, taken 1_310_720) has room 0,
	## not -262_144, and keeps both amounts. Break: skip body owners in
	## is_room_taking, or drop the clamp in room().
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	w.add_portion(a, H.IRON, ONE / 4, CellWorld.OWNER_BODY_BASE + 2)
	var body_ok := w.room(a) == 786_432 and w.body_coverage(a) == ONE / 4
	var b := w.idx(1, 0)
	w.add_portion(b, H.SAND, 3 * ONE / 4, CellWorld.OWNER_POWDER)
	w.add_portion(b, H.WATER, ONE / 2, CellWorld.OWNER_LIQUID)
	var over_ok := (w.room(b) == 0 and w.powder_amount(b) == 3 * ONE / 4
		and w.liquid_amount(b, p) == ONE / 2 and w.count[b] == 2)
	var msg := ("expected room 786432 and body %d with an iron body portion of ONE/4; room 0 (clamped), "
		+ "powder %d, liquid %d, count 2 when overfilled; got room %d, body %d; room %d, powder %d, "
		+ "liquid %d, count %d") % [
			ONE / 4, 3 * ONE / 4, ONE / 2, w.room(a), w.body_coverage(a), w.room(b), w.powder_amount(b),
			w.liquid_amount(b, p), w.count[b]]
	return H.result("world_room_rules", body_ok and over_ok, msg)


static func _test_overflow_keeps_amounts() -> Dictionary:
	## Six distinct portions of 100_000 to 600_000; a seventh substance is
	## refused with its substance absent, the six amounts intact, and a second
	## refusal (another owner) counted too. Break: write the seventh over slot
	## 5 before returning.
	var w := CellWorld.new(4, 4)
	var c := w.idx(0, 0)
	var base := c * CellWorld.SLOTS
	for k in range(1, CellWorld.SLOTS + 1):
		w.add_portion(c, k, 100_000 * k, CellWorld.OWNER_POWDER)
	var refused := w.add_portion(c, H.GRAVEL, 500_000, CellWorld.OWNER_POWDER)
	var refused_gas := w.add_portion(c, H.GRAVEL, 500_000, CellWorld.OWNER_GAS)
	var ok := refused == -1 and refused_gas == -1 and w.overflow_count == 2 and w.count[c] == CellWorld.SLOTS
	var amounts := PackedStringArray()
	for s in range(CellWorld.SLOTS):
		ok = ok and w.substance[base + s] == s + 1 and w.amount[base + s] == 100_000 * (s + 1)
		amounts.append("%d:%d" % [w.substance[base + s], w.amount[base + s]])
	ok = ok and w.find_portion(c, H.GRAVEL, CellWorld.OWNER_POWDER) == -1
	ok = ok and w.find_portion(c, H.GRAVEL, CellWorld.OWNER_GAS) == -1
	var msg := ("expected both adds -1, overflow 2, count %d, slots 1:100000 2:200000 3:300000 4:400000 "
		+ "5:500000 6:600000, gravel absent as powder and as gas; got adds %d / %d, overflow %d, count %d, "
		+ "slots [%s], gravel powder slot %d, gas slot %d") % [
			CellWorld.SLOTS, refused, refused_gas, w.overflow_count, w.count[c], ", ".join(amounts),
			w.find_portion(c, H.GRAVEL, CellWorld.OWNER_POWDER), w.find_portion(c, H.GRAVEL, CellWorld.OWNER_GAS)]
	return H.result("world_overflow_keeps_amounts", ok, msg)


static func _test_compact_clears_vacated() -> Dictionary:
	## There is no dust threshold (R3): compact keeps a portion of one quantum
	## and one of two, drops only the one at 0, writes the survivors densely
	## and clears every vacated slot to substance 0, amount 0, owner none,
	## solvent -1; a second compact changes nothing. Break: drop amounts at
	## or below some epsilon, or skip the else branch that clears vacated
	## slots.
	var w := CellWorld.new(4, 4)
	var c := w.idx(2, 2)
	var base := c * CellWorld.SLOTS
	w.add_portion(c, H.SAND, 300_000, CellWorld.OWNER_POWDER)
	w.add_portion(c, H.ASH, 1, CellWorld.OWNER_POWDER)
	w.add_portion(c, H.STEAM, 0, CellWorld.OWNER_GAS)
	w.add_portion(c, H.GRAVEL, 2, CellWorld.OWNER_POWDER)
	w.compact(c)
	var ok := (w.count[c] == 3 and w.substance[base] == H.SAND and w.amount[base] == 300_000
		and w.substance[base + 1] == H.ASH and w.amount[base + 1] == 1
		and w.substance[base + 2] == H.GRAVEL and w.amount[base + 2] == 2
		and w.owner[base + 2] == CellWorld.OWNER_POWDER)
	var vacated := PackedStringArray()
	for s in range(3, CellWorld.SLOTS):
		var i := base + s
		ok = ok and w.substance[i] == 0 and w.amount[i] == 0 and w.owner[i] == CellWorld.OWNER_NONE and w.solvent[i] == -1
		vacated.append("%d/%d/%d/%d" % [w.substance[i], w.amount[i], w.owner[i], w.solvent[i]])
	var hash_before := w.state_hash()
	w.compact(c)
	var noop := w.state_hash() == hash_before
	var msg := ("expected count 3 with sand 300000, ash 1, gravel 2 (powder), slots 3 to 5 each 0/0/0/-1, "
		+ "second compact a no-op; got count %d, slot 0 %d %d, slot 1 %d %d, slot 2 %d %d owner %d, "
		+ "vacated [%s], no-op %s") % [
			w.count[c], w.substance[base], w.amount[base], w.substance[base + 1], w.amount[base + 1],
			w.substance[base + 2], w.amount[base + 2], w.owner[base + 2], ", ".join(vacated), str(noop)]
	return H.result("world_compact_clears_vacated", ok and noop, msg)


static func _test_move_into_full_destination() -> Dictionary:
	## Moving into a cell whose six slots hold other keys returns -1, moves
	## nothing, leaves both cells' amounts and energies untouched and counts
	## one overflow. Break: subtract the amount or the energy from the source
	## before checking the destination slot.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, ONE / 2, CellWorld.OWNER_POWDER)
	w.energy[a] = 1000
	for k in range(CellWorld.SLOTS):
		w.add_portion(b, H.IRON, 100_000, CellWorld.OWNER_BODY_BASE + k)
	w.energy[b] = 777
	var slot := w.move_amount(a, 0, b, ONE / 2, p)
	var ok := (slot == -1 and w.amount[a * CellWorld.SLOTS] == ONE / 2 and w.count[b] == CellWorld.SLOTS
		and w.energy[a] == 1000 and w.energy[b] == 777 and w.overflow_count == 1
		and w.body_coverage(b) == 600_000 and w.find_portion(b, H.SAND, CellWorld.OWNER_POWDER) == -1
		and H.total_energy(w) == 1777)
	var msg := ("expected -1, source sand %d at energy 1000, destination count 6 with body 600000 at energy "
		+ "777 and no sand, overflow 1, total 1777; got %d, source %d at %d, count %d, body %d at %d, "
		+ "sand slot %d, overflow %d, total %d") % [
			ONE / 2, slot, w.amount[a * CellWorld.SLOTS], w.energy[a], w.count[b], w.body_coverage(b),
			w.energy[b], w.find_portion(b, H.SAND, CellWorld.OWNER_POWDER), w.overflow_count,
			H.total_energy(w)]
	return H.result("world_move_into_full_destination", ok, msg)


static func _test_begin_tick_resets() -> Dictionary:
	## begin_tick clears the spawn requests and the overflow count and nothing
	## else: portions, energy, both carries and settled survive. Break: clear
	## count, energy or a carry in begin_tick, or forget spawn_requests.
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.SAND, 400_000, CellWorld.OWNER_POWDER)
	w.energy[c] = 5555
	w.fall_carry[c] = 30_000
	w.rise_carry_sub[c] = H.STEAM
	w.rise_carry[c] = 40_000
	w.settled[c] = 1
	w.spawn_requests.append({"cell": c, "substance": H.SAND, "kind": CellWorld.KIND_SEDIMENT, "amount": 100_000, "energy": 55})
	w.overflow_count = 3
	w.begin_tick()
	var ok := (w.spawn_requests.is_empty() and w.overflow_count == 0 and w.count[c] == 1
		and w.powder_amount(c) == 400_000 and w.energy[c] == 5555 and w.fall_carry[c] == 30_000
		and w.rise_carry_sub[c] == H.STEAM and w.rise_carry[c] == 40_000 and w.settled[c] == 1)
	var msg := ("expected no spawn requests, overflow 0, sand 400000 kept at energy 5555 with fall carry 30000, "
		+ "rise carry 40000 of substance %d and settled 1; got %d request(s), overflow %d, count %d, sand %d "
		+ "at %d, fall carry %d, rise carry %d of %d, settled %d") % [
			H.STEAM, w.spawn_requests.size(), w.overflow_count, w.count[c], w.powder_amount(c),
			w.energy[c], w.fall_carry[c], w.rise_carry[c], w.rise_carry_sub[c], w.settled[c]]
	return H.result("world_begin_tick_resets", ok, msg)


static func _test_add_with_energy_mixes() -> Dictionary:
	## add_with_energy adds the arriving energy as a quantity, and the cell's
	## temperature is then derived over the thermal masses, never over the
	## amounts: water ONE/2 at ambient (thermal mass 524_288, e_ambient =
	## (524_288 * 19_202_048) >> 22 = 2_400_256) plus sand ONE (thermal mass
	## 524_287) arriving with energy_at(524_287, 373 << 16) = 3_055_610 gives
	## energy 5_455_866 over thermal mass 1_048_575: temperature_q =
	## (5_455_866 << 22) / 1_048_575 = 22_883_560_587_264 / 1_048_575 =
	## 21_823_484, four quanta under 333 degrees (the mean of equal thermal
	## masses at 293 and 373), where an amount-weighted mean of a half and a
	## whole cell would sit near 346. A refused add (no free slot) returns -1
	## and leaves the energy and amounts. Break: add the energy before the slot
	## check, or divide the energy by the amount total.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(0, 0)
	w.add_portion(c, H.WATER, ONE / 2, CellWorld.OWNER_LIQUID)
	w.set_ambient(c, p)
	var e_water := w.energy[c]
	var e_sand := w.energy_at(w.thermal_mass_of(ONE, H.SAND, p), 373 << FixedMath.TEMP_SHIFT)
	var slot := w.add_with_energy(c, H.SAND, ONE, CellWorld.OWNER_POWDER, e_sand)
	var mixed_ok := (slot == 1 and e_water == 2_400_256 and e_sand == 3_055_610
		and w.energy[c] == 5_455_866 and w.thermal_mass(c, p) == 1_048_575
		and w.temperature_q(c, p) == 21_823_484 and w.powder_amount(c) == ONE)
	var d := w.idx(1, 0)
	for k in range(CellWorld.SLOTS):
		w.add_portion(d, H.IRON, 100_000, CellWorld.OWNER_BODY_BASE + k)
	w.energy[d] = 777
	var refused := w.add_with_energy(d, H.SAND, ONE, CellWorld.OWNER_POWDER, e_sand)
	var refused_ok := refused == -1 and w.energy[d] == 777 and w.count[d] == CellWorld.SLOTS and w.overflow_count == 1
	var msg := ("expected slot 1, energies 2400256 + 3055610 = 5455866 over thermal mass 1048575, T 21823484, "
		+ "sand %d; refused add -1 leaving energy 777, count 6, overflow 1; got slot %d, energies %d + %d = %d "
		+ "over %d, T %d, sand %d; refused %d leaving %d, count %d, overflow %d") % [
			ONE, slot, e_water, e_sand, w.energy[c], w.thermal_mass(c, p), w.temperature_q(c, p),
			w.powder_amount(c), refused, w.energy[d], w.count[d], w.overflow_count]
	return H.result("world_add_with_energy_mixes", mixed_ok and refused_ok, msg)


static func _test_thermal_mass_raw() -> Dictionary:
	## There is no raw and floored pair any more: thermal_mass is the exact
	## chain, 0 for an empty open cell and for a trace whose chain floors to
	## nothing. Sand 10 quanta: mass (10 * 2_621_440) >> 20 = 26_214_400 >> 20
	## = 25; (25 * 209_715) >> 20 = 5_242_875 >> 20 = 4. Sand 1 quantum: mass
	## 2_621_440 >> 20 = 2; (2 * 209_715) >> 20 = 419_430 >> 20 = 0. A wall of
	## iron: 907_749, and thermal_mass_of agrees with thermal_mass for a lone
	## portion. Break: floor at a minimum, or shift the product once instead
	## of after the mass.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var empty := w.idx(0, 0)
	var ten := w.idx(1, 0)
	w.add_portion(ten, H.SAND, 10, CellWorld.OWNER_POWDER)
	var one := w.idx(2, 0)
	w.add_portion(one, H.SAND, 1, CellWorld.OWNER_POWDER)
	var wall := w.idx(3, 0)
	w.mask[wall] = CellWorld.MASK_WALL
	w.wall_substance[wall] = H.IRON
	var ok := (w.thermal_mass(empty, p) == 0 and w.thermal_mass(ten, p) == 4
		and w.thermal_mass_of(10, H.SAND, p) == 4 and w.mass_of(10, H.SAND, p) == 25
		and w.thermal_mass(one, p) == 0 and w.mass_of(1, H.SAND, p) == 2
		and w.thermal_mass(wall, p) == 907_749)
	var msg := ("expected empty 0, sand 10 quanta mass 25 and thermal mass 4 (both ways), sand 1 quantum mass 2 "
		+ "and thermal mass 0, iron wall 907749; got empty %d, ten %d / %d with mass %d, one %d with mass %d, "
		+ "wall %d") % [
			w.thermal_mass(empty, p), w.thermal_mass(ten, p), w.thermal_mass_of(10, H.SAND, p),
			w.mass_of(10, H.SAND, p), w.thermal_mass(one, p), w.mass_of(1, H.SAND, p), w.thermal_mass(wall, p)]
	return H.result("world_thermal_mass_raw", ok, msg)


static func _test_conductivity_amount_weighted() -> Dictionary:
	## conductivity_of weights by amount: sand ONE/2 (k 314_572) with air ONE
	## (k 20_971): k = ((524_288 * 314_572) >> 20) + ((1_048_576 * 20_971) >>
	## 20) = 157_286 + 20_971 = 178_257 over the amount total 1_572_864:
	## mul_div(178_257, ONE, 1_572_864) = 186_916_012_032 / 1_572_864 =
	## 118_838, not the plain mean 167_771 (the equal amounts of
	## world_thermal_mass cannot tell the two apart). Break: divide by
	## count[cell] instead of the amount total.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(1, 1)
	w.add_portion(c, H.SAND, ONE / 2, CellWorld.OWNER_POWDER)
	w.add_portion(c, H.AIR, ONE, CellWorld.OWNER_GAS)
	var k := w.conductivity_of(c, p)
	var empty_k := w.conductivity_of(w.idx(0, 0), p)
	var ok := k == 118_838 and empty_k == 0
	var msg := "expected conductivity 118838 (not the plain mean 167771) and 0 for an empty cell; got %d and %d" % [k, empty_k]
	return H.result("world_conductivity_amount_weighted", ok, msg)


static func _test_can_take() -> Dictionary:
	## can_take(cell, subs, own) is true when every listed substance is already
	## held under that owner (key sub, own, solvent -1) or fits in one of the
	## SLOTS - count free slots. A cell with air (gas) and sand (powder): [AIR]
	## as gas true (held), [STEAM] as gas true (four free slots). A cell full of
	## six body portions (OWNER_BODY_BASE + k, 10_000 each; iron but for k = 0,
	## which is sand): [AIR] as gas false (missing, no slot); [SAND] as powder
	## false (the sand is a body portion, another key); [SAND] as
	## OWNER_BODY_BASE true. A cell with five iron body portions: [AIR, STEAM]
	## as gas false (two missing, one slot), [AIR] as gas true. Break: ignore the
	## owner in the lookup ([SAND] as powder true), or count missing substances
	## against SLOTS instead of free slots ([AIR] in the full cell true).
	var w := CellWorld.new(4, 4)
	var mixed := w.idx(0, 0)
	w.add_portion(mixed, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.add_portion(mixed, H.SAND, ONE / 2, CellWorld.OWNER_POWDER)
	var held := w.can_take(mixed, PackedInt32Array([H.AIR]), CellWorld.OWNER_GAS)
	var fits := w.can_take(mixed, PackedInt32Array([H.STEAM]), CellWorld.OWNER_GAS)
	var full := w.idx(1, 0)
	for k in range(CellWorld.SLOTS):
		w.add_portion(full, H.SAND if k == 0 else H.IRON, 10_000, CellWorld.OWNER_BODY_BASE + k)
	var full_air := w.can_take(full, PackedInt32Array([H.AIR]), CellWorld.OWNER_GAS)
	var full_sand_powder := w.can_take(full, PackedInt32Array([H.SAND]), CellWorld.OWNER_POWDER)
	var full_sand_body := w.can_take(full, PackedInt32Array([H.SAND]), CellWorld.OWNER_BODY_BASE)
	var five := w.idx(2, 0)
	for k in range(CellWorld.SLOTS - 1):
		w.add_portion(five, H.IRON, 10_000, CellWorld.OWNER_BODY_BASE + k)
	var two_missing := w.can_take(five, PackedInt32Array([H.AIR, H.STEAM]), CellWorld.OWNER_GAS)
	var one_missing := w.can_take(five, PackedInt32Array([H.AIR]), CellWorld.OWNER_GAS)
	var ok := (held and fits and not full_air and not full_sand_powder and full_sand_body
		and not two_missing and one_missing and w.count[full] == CellWorld.SLOTS
		and w.count[five] == CellWorld.SLOTS - 1)
	var msg := ("expected true / true for air and steam as gas in a cell with air and sand, false / false / true "
		+ "for air as gas, sand as powder and sand as body in a cell of six body portions, false / true for "
		+ "[air, steam] and [air] as gas in a cell of five; got %s / %s, %s / %s / %s, %s / %s (counts %d, %d)") % [
			str(held), str(fits), str(full_air), str(full_sand_powder), str(full_sand_body), str(two_missing),
			str(one_missing), w.count[full], w.count[five]]
	return H.result("world_can_take", ok, msg)


static func _test_ambient_air() -> Dictionary:
	## One ONE of air at ambient (design 4.3's worked example): mass (ONE *
	## 1258) >> 20 = 1258; thermal mass (1258 * 251_658) >> 20 = 316_585_764 >>
	## 20 = 301; e_ambient(301) = (301 * 19_202_048) >> 22 = 5_779_816_448 >>
	## 22 = 1378; temperature_q = (1378 << 22) / 301 = 5_779_750_912 / 301 =
	## 19_201_830, which is 292.9967 degrees, below 293 by the floor. Break:
	## round instead of floor anywhere in the chain (1379, or 19_202_048).
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(1, 1)
	w.add_portion(c, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.set_ambient(c, p)
	var ok := (w.mass_of(ONE, H.AIR, p) == 1258 and w.thermal_mass(c, p) == 301
		and w.energy[c] == 1378 and w.temperature_q(c, p) == 19_201_830)
	var msg := "expected mass 1258, thermal mass 301, energy 1378, temperature_q 19201830; got mass %d, thermal mass %d, energy %d, temperature_q %d" % [
		w.mass_of(ONE, H.AIR, p), w.thermal_mass(c, p), w.energy[c], w.temperature_q(c, p)]
	return H.result("world_ambient_air", ok, msg)


static func _test_ambient_water() -> Dictionary:
	## One ONE of water at ambient: thermal mass (ONE * ONE >> 20) * ONE >> 20
	## = 1_048_576; e_ambient = (1_048_576 * 19_202_048) >> 22 = 19_202_048 >>
	## 2 = 4_800_512; temperature_q = (4_800_512 << 22) / 1_048_576 =
	## 4_800_512 << 2 = 19_202_048 exactly, 293 degrees: water's unit density
	## and heat capacity make every shift exact. Break: use >> 20 instead of
	## >> 22 in e_ambient.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(1, 1)
	w.add_portion(c, H.WATER, ONE, CellWorld.OWNER_LIQUID)
	w.set_ambient(c, p)
	var ok := (w.thermal_mass(c, p) == 1_048_576 and w.energy[c] == 4_800_512
		and w.temperature_q(c, p) == 19_202_048)
	var msg := "expected thermal mass 1048576, energy 4800512, temperature_q 19202048; got %d, %d, %d" % [
		w.thermal_mass(c, p), w.energy[c], w.temperature_q(c, p)]
	return H.result("world_ambient_water", ok, msg)


static func _test_empty_cell_no_temperature() -> Dictionary:
	## An open cell with no portions has thermal mass 0 and temperature_q 0
	## whatever its energy reads (design 4.3: it holds no energy and no
	## temperature), and reset_energy_ambient writes it energy 0. Break: divide
	## by the thermal mass without the zero guard, or floor it at 1.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(2, 2)
	w.energy[c] = 5
	var m := w.thermal_mass(c, p)
	var t := w.temperature_q(c, p)
	w.reset_energy_ambient(p)
	var ok := m == 0 and t == 0 and w.energy[c] == 0 and H.total_energy(w) == 0
	var msg := "expected thermal mass 0, temperature_q 0 with energy 5, energy 0 and total 0 after reset; got %d, %d, %d, %d" % [
		m, t, w.energy[c], H.total_energy(w)]
	return H.result("world_empty_cell_no_temperature", ok, msg)


static func _test_wall_thermal_mass() -> Dictionary:
	## A wall cell of iron (density_q 8_252_293, heat_capacity_q 115_343) has
	## thermal mass (8_252_293 * 115_343) >> 20 = 951_844_231_499 >> 20 =
	## 907_749 and e_ambient(907_749) = (907_749 * 19_202_048) >> 22 =
	## 17_430_639_869_952 >> 22 = 4_155_788; set_ambient writes that, and the
	## wall then reads (4_155_788 << 22) / 907_749 = 17_430_638_231_552 /
	## 907_749 = 19_202_046, two quanta under 293 degrees. Break: count the
	## wall only when it also holds portions, or multiply by ONE before the
	## shift (the mass_of chain gives the same, so that one passes).
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(0, 3)
	w.mask[c] = CellWorld.MASK_WALL
	w.wall_substance[c] = H.IRON
	w.set_ambient(c, p)
	var ok := (w.thermal_mass(c, p) == 907_749 and w.e_ambient(907_749) == 4_155_788
		and w.energy[c] == 4_155_788 and w.temperature_q(c, p) == 19_202_046)
	var msg := "expected thermal mass 907749, e_ambient 4155788, energy 4155788, temperature_q 19202046; got %d, %d, %d, %d" % [
		w.thermal_mass(c, p), w.e_ambient(907_749), w.energy[c], w.temperature_q(c, p)]
	return H.result("world_wall_thermal_mass", ok, msg)


static func _test_move_carries_energy_share() -> Dictionary:
	## R2: a move carries floor(E * s / C) with s and C fine thermal masses
	## (2^30). Water ONE at 303 degrees: energy_at(1_048_576, 303 << 16 =
	## 19_857_408) = 19_857_408 >> 2 = 4_964_352. Moving half (524_288): s_moved
	## = thermal_mass_fine_of(524_288, water) = (524_288 * ONE * ONE) >> 30 =
	## 536_870_912 of the cell's 1_073_741_824; carried = mul_div(4_964_352,
	## 536_870_912, 1_073_741_824) = 2_482_176 and the source keeps 2_482_176;
	## both cells read (2_482_176 << 22) / 524_288 = 2_482_176 << 3 =
	## 19_857_408, 303 degrees, and the sum of energies is unchanged. Break:
	## carry by amount over ONE (the same here), pass the coarse thermal mass
	## 524_288 (the share floors to 2424), or compute the share after
	## subtracting the amount (C halves: all moves).
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.WATER, ONE, CellWorld.OWNER_LIQUID)
	w.energy[a] = w.energy_at(ONE, 303 << FixedMath.TEMP_SHIFT)
	var e0 := w.energy[a]
	var s_moved := w.thermal_mass_fine_of(524_288, H.WATER, p)
	var share := w.energy_share(a, s_moved, p)
	w.move_amount(a, 0, b, 524_288, p)
	var ok := (e0 == 4_964_352 and s_moved == 536_870_912 and share == 2_482_176
		and w.energy[b] == 2_482_176 and w.energy[a] == 2_482_176
		and w.temperature_q(a, p) == 19_857_408 and w.temperature_q(b, p) == 19_857_408
		and H.total_energy(w) == 4_964_352)
	var msg := ("expected energy 4964352, s_moved 536870912, share 2482176, energies 2482176 / 2482176, both at "
		+ "19857408, total 4964352; got energy %d, s_moved %d, share %d, energies %d / %d, at %d / %d, "
		+ "total %d") % [
			e0, s_moved, share, w.energy[a], w.energy[b], w.temperature_q(a, p), w.temperature_q(b, p),
			H.total_energy(w)]
	return H.result("world_move_carries_energy_share", ok, msg)


static func _test_move_all_carries_all() -> Dictionary:
	## Moving the whole amount of the only portion carries all the energy and
	## 0 stays (R2's whole-cell rule): sand ONE/2 has thermal mass ((524_288 *
	## 2_621_440) >> 20 = 1_310_720; (1_310_720 * 209_715) >> 20 = 262_143; fine
	## (524_288 * 2_621_440 * 209_715) >> 30 = 268_435_200, the cell's whole),
	## energy 12_345; asking for 3 * ONE moves the 524_288 with 12_345, the
	## source reads 0 and the destination 12_345. Break: carry by the amount
	## ratio against ONE (half of 12_345 moves).
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, ONE / 2, CellWorld.OWNER_POWDER)
	w.energy[a] = 12_345
	var m := w.thermal_mass(a, p)
	w.move_amount(a, 0, b, 3 * ONE, p)
	var ok := (m == 262_143 and w.energy[b] == 12_345 and w.energy[a] == 0
		and w.powder_amount(b) == ONE / 2 and w.amount[a * CellWorld.SLOTS] == 0)
	var msg := "expected thermal mass 262143, energy[b] 12345, energy[a] 0, powder(b) %d, source amount 0; got %d, %d, %d, %d, %d" % [
		ONE / 2, m, w.energy[b], w.energy[a], w.powder_amount(b), w.amount[a * CellWorld.SLOTS]]
	return H.result("world_move_all_carries_all", ok, msg)


static func _test_move_remainder_stays() -> Dictionary:
	## R1 and R2: the giver keeps the remainder. A water portion of 3 quanta
	## (mass (3 * ONE) >> 20 = 3, thermal mass 3; fine (3 * ONE * ONE) >> 30 =
	## 3072) with energy set to 7; moving 1 quantum (fine thermal mass 1024)
	## carries mul_div(7, 1024, 3072) = 2 and the source keeps 5; nothing is
	## lost. Break: round the share to nearest (3 moves).
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.WATER, 3, CellWorld.OWNER_LIQUID)
	w.energy[a] = 7
	var m := w.thermal_mass(a, p)
	w.move_amount(a, 0, b, 1, p)
	var ok := (m == 3 and w.energy[b] == 2 and w.energy[a] == 5 and H.total_energy(w) == 7
		and w.amount[a * CellWorld.SLOTS] == 2 and w.liquid_amount(b, p) == 1)
	var msg := "expected thermal mass 3, carried 2, source keeps 5, total 7, amounts 2 and 1; got %d, %d, %d, %d, %d and %d" % [
		m, w.energy[b], w.energy[a], H.total_energy(w), w.amount[a * CellWorld.SLOTS], w.liquid_amount(b, p)]
	return H.result("world_move_remainder_stays", ok, msg)


static func _test_add_with_energy_sums() -> Dictionary:
	## add_with_energy adds e exactly to the cell's energy (water ONE/2 at
	## energy 1000 plus ONE/4 with energy 345 holds 1345 over 786_432); a
	## refused add (a full cell) returns -1 and leaves energy and amounts.
	## Break: add the energy before the slot check.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(0, 0)
	w.add_portion(c, H.WATER, ONE / 2, CellWorld.OWNER_LIQUID)
	w.energy[c] = 1000
	var slot := w.add_with_energy(c, H.WATER, ONE / 4, CellWorld.OWNER_LIQUID, 345)
	var d := w.idx(1, 0)
	for k in range(CellWorld.SLOTS):
		w.add_portion(d, H.IRON, 100_000, CellWorld.OWNER_BODY_BASE + k)
	w.energy[d] = 777
	var refused := w.add_with_energy(d, H.WATER, ONE / 4, CellWorld.OWNER_LIQUID, 345)
	var ok := (slot == 0 and w.energy[c] == 1345 and w.liquid_amount(c, p) == 786_432
		and refused == -1 and w.energy[d] == 777 and w.body_coverage(d) == 600_000
		and w.count[d] == CellWorld.SLOTS and w.overflow_count == 1)
	var msg := ("expected slot 0, energy 1345, water 786432; refused -1 with energy 777, body 600000, count 6, "
		+ "overflow 1; got slot %d, energy %d, water %d; refused %d with energy %d, body %d, count %d, "
		+ "overflow %d") % [
			slot, w.energy[c], w.liquid_amount(c, p), refused, w.energy[d], w.body_coverage(d), w.count[d],
			w.overflow_count]
	return H.result("world_add_with_energy_sums", ok, msg)


static func _test_compact_drops_zero_only() -> Dictionary:
	## R3: amount 1 survives compact; amount 0 is dropped (no dust threshold).
	## Sand 1, ash 0, gravel ONE: count 2 with sand in slot 0 at 1 and gravel
	## in slot 1, ash absent. Break: drop amounts below a threshold.
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	var base := c * CellWorld.SLOTS
	w.add_portion(c, H.SAND, 1, CellWorld.OWNER_POWDER)
	w.add_portion(c, H.ASH, 0, CellWorld.OWNER_POWDER)
	w.add_portion(c, H.GRAVEL, ONE, CellWorld.OWNER_POWDER)
	w.compact(c)
	var ok := (w.count[c] == 2 and w.substance[base] == H.SAND and w.amount[base] == 1
		and w.substance[base + 1] == H.GRAVEL and w.amount[base + 1] == ONE
		and w.find_portion(c, H.ASH, CellWorld.OWNER_POWDER) == -1)
	var msg := "expected count 2, slot 0 sand 1, slot 1 gravel %d, ash absent; got count %d, slot 0 %d %d, slot 1 %d %d, ash slot %d" % [
		ONE, w.count[c], w.substance[base], w.amount[base], w.substance[base + 1], w.amount[base + 1],
		w.find_portion(c, H.ASH, CellWorld.OWNER_POWDER)]
	return H.result("world_compact_drops_zero_only", ok, msg)


static func _build_hash_world(p: CellProps) -> CellWorld:
	## A 4x4 world of air at ambient with a wall, a sand portion and both
	## carries set, so every hashed array holds something.
	var w := CellWorld.new(4, 4)
	w.mask[w.idx(0, 3)] = CellWorld.MASK_WALL
	w.wall_substance[w.idx(0, 3)] = H.IRON
	H.fill_air(w, p)
	var c := w.idx(1, 1)
	w.add_with_energy(c, H.SAND, ONE / 2, CellWorld.OWNER_POWDER, 3_055_610)
	w.fall_carry[c] = 30_000
	w.rise_carry_sub[c] = H.AIR
	w.rise_carry[c] = 40_000
	w.settled[c] = 1
	w.stamp_body[c * CellWorld.STAMP_SLOTS] = 7
	w.stamp_cell[c * CellWorld.STAMP_SLOTS] = 3
	w.stamp_cov[c * CellWorld.STAMP_SLOTS] = ONE / 4
	w.stamp_count[c] = 1
	return w


static func _test_state_hash() -> Dictionary:
	## P7: equal worlds hash equal; changing one amount by 1 changes the hash;
	## copy_from gives an equal hash; and two empty worlds of the same cell
	## count but different shape (2x8 and 4x4) hash differently, since width
	## and height are folded last. Break: hash only the per-slot arrays, or
	## forget width and height.
	var p := H.make_props()
	var a := _build_hash_world(p)
	var b := _build_hash_world(p)
	var equal := a.state_hash() == b.state_hash()
	var c := a.idx(1, 1)
	b.amount[c * CellWorld.SLOTS] += 1
	var differs := a.state_hash() != b.state_hash()
	var copy := CellWorld.new(2, 2)
	copy.copy_from(b)
	var copied := copy.state_hash() == b.state_hash() and copy.amount[c * CellWorld.SLOTS] == b.amount[c * CellWorld.SLOTS]
	copy.amount[c * CellWorld.SLOTS] -= 1
	var detached := copy.state_hash() == a.state_hash() and b.state_hash() != a.state_hash()
	var shape := CellWorld.new(2, 8).state_hash() != CellWorld.new(4, 4).state_hash()
	var ok := equal and differs and copied and detached and shape
	var msg := "expected equal worlds equal, one quantum differs, copy equal and detached, 2x8 differs from 4x4; got %s, %s, %s, %s, %s" % [
		str(equal), str(differs), str(copied), str(detached), str(shape)]
	return H.result("world_state_hash", ok, msg)


static func _test_state_hash_all_arrays() -> Dictionary:
	## P7: every one of the sixteen hashed arrays enters the hash. From the
	## hash world, perturbing element 0 of each array in turn (by one, or to
	## another value where 0 holds a flag) changes state_hash(); the arrays
	## whose perturbation left the hash unchanged are named. Break: drop a
	## fold from state_hash.
	var p := H.make_props()
	var base := _build_hash_world(p)
	var h0 := base.state_hash()
	var names := PackedStringArray(["substance", "amount", "owner", "solvent", "count", "energy", "mask",
		"wall_substance", "fall_carry", "rise_carry_sub", "rise_carry", "settled", "stamp_body", "stamp_cell",
		"stamp_cov", "stamp_count"])
	var unchanged := PackedStringArray()
	for name in names:
		var w := CellWorld.new(4, 4)
		w.copy_from(base)
		match name:
			"substance":
				w.substance[0] += 1
			"amount":
				w.amount[0] += 1
			"owner":
				w.owner[0] += 1
			"solvent":
				w.solvent[0] += 1
			"count":
				w.count[0] += 1
			"energy":
				w.energy[0] += 1
			"mask":
				w.mask[0] += 1
			"wall_substance":
				w.wall_substance[0] += 1
			"fall_carry":
				w.fall_carry[0] += 1
			"rise_carry_sub":
				w.rise_carry_sub[0] += 1
			"rise_carry":
				w.rise_carry[0] += 1
			"settled":
				w.settled[0] += 1
			"stamp_body":
				w.stamp_body[0] += 1
			"stamp_cell":
				w.stamp_cell[0] += 1
			"stamp_cov":
				w.stamp_cov[0] += 1
			"stamp_count":
				w.stamp_count[0] += 1
		if w.state_hash() == h0:
			unchanged.append(name)
	var ok := unchanged.is_empty() and base.state_hash() == h0
	var msg := "expected every one of the 16 arrays to change the hash when perturbed and the base world unchanged; got %d unchanged [%s], base %s" % [
		unchanged.size(), ", ".join(unchanged), "kept" if base.state_hash() == h0 else "moved"]
	return H.result("world_state_hash_all_arrays", ok, msg)


static func _test_range_amount() -> Dictionary:
	## The 4.4 ceiling: a gas portion at 2047 * ONE plus a second add of ONE
	## (the same key merges) sums to 2048 * ONE = 2_147_483_648 in
	## gas_quantity. Its thermal mass follows the chain's order, mass first,
	## then capacity: mass (2048 * ONE * 1258) >> 20 = 2_576_384; (2_576_384 *
	## 251_658) >> 20 = 648_367_644_672 >> 20 = 618_331, not 2048 * 301 =
	## 616_448; e_ambient(618_331) = (618_331 * 19_202_048) >> 22 =
	## 11_873_221_541_888 >> 22 = 2_830_796, well inside the energy range.
	## Break: shift the mass per cell of amount (616_448), or hold the amount
	## in 32 bits.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(1, 1)
	w.add_portion(c, H.AIR, 2047 * ONE, CellWorld.OWNER_GAS)
	w.add_portion(c, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.set_ambient(c, p)
	var ok := (w.count[c] == 1 and w.gas_quantity(c) == 2048 * ONE and w.gas_quantity(c) == 2_147_483_648
		and w.mass_of(2048 * ONE, H.AIR, p) == 2_576_384 and w.thermal_mass(c, p) == 618_331
		and w.energy[c] == 2_830_796)
	var msg := "expected count 1, gas 2147483648, mass 2576384, thermal mass 618331, energy 2830796; got count %d, gas %d, mass %d, thermal mass %d, energy %d" % [
		w.count[c], w.gas_quantity(c), w.mass_of(2048 * ONE, H.AIR, p), w.thermal_mass(c, p), w.energy[c]]
	return H.result("world_range_amount", ok, msg)


static func _test_energy_share_zero_mass() -> Dictionary:
	## energy_share on a cell with fine thermal mass 0 returns 0 (an empty
	## cell), whatever the energy reads and whatever s_moved asks. A trace
	## whose coarse chain floors to 0 (sand 1 quantum, coarse thermal mass 0,
	## temperature_q 0) still has the fine thermal mass (1 * 2_621_440 *
	## 209_715) >> 30 = 511, so a share is a floor over it: s_moved 1 carries
	## mul_div(9, 1, 511) = 0, 57 carries mul_div(9, 57, 511) = 1 and 511 all
	## 9. Break: take the s_moved >= C branch before the zero guard (the empty
	## cell returns 9), or form the share over the coarse thermal mass (a
	## division by zero).
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var empty := w.idx(0, 0)
	w.energy[empty] = 9
	var trace := w.idx(1, 0)
	w.add_portion(trace, H.SAND, 1, CellWorld.OWNER_POWDER)
	w.energy[trace] = 9
	var ok := (w.energy_share(empty, 0, p) == 0 and w.energy_share(empty, 5, p) == 0
		and w.thermal_mass(trace, p) == 0 and w.thermal_mass_fine(trace, p) == 511
		and w.energy_share(trace, 1, p) == 0 and w.energy_share(trace, 57, p) == 1
		and w.energy_share(trace, 511, p) == 9 and w.temperature_q(trace, p) == 0)
	var msg := ("expected shares 0 / 0 for the empty cell, trace coarse thermal mass 0 and fine 511 with shares 0 / 1 "
		+ "/ 9 for 1 / 57 / 511 and temperature_q 0; got %d / %d, %d and %d with %d / %d / %d and %d") % [
			w.energy_share(empty, 0, p), w.energy_share(empty, 5, p), w.thermal_mass(trace, p),
			w.thermal_mass_fine(trace, p), w.energy_share(trace, 1, p), w.energy_share(trace, 57, p),
			w.energy_share(trace, 511, p), w.temperature_q(trace, p)]
	return H.result("world_energy_share_zero_mass", ok, msg)


static func _test_thermal_mass_fine() -> Dictionary:
	## The fine chain of energy transport (2^30): thermal_mass_fine_of(amt,
	## sub) = (amt * density_q * heat_capacity_q) >> 30. Water ONE: 2^60 >> 30
	## = 1_073_741_824; air ONE: (ONE * 1258 * 251_658) >> 30 = 316_585_764 >>
	## 10 = 309_165 (the coarse chain reads 301); sand ONE: (ONE * 2_621_440 *
	## 209_715) >> 30 = 536_870_400; an iron wall: thermal_mass_fine_of(ONE,
	## iron) = (ONE * 8_252_293 * 115_343) >> 30 = 929_535_382; a cell of air
	## ONE and sand ONE / 2 sums its portions, 309_165 + 268_435_200 =
	## 268_744_365; 100_000 quanta of air have fine mass 29_484. A cell of air
	## ONE at 1378 moving half (fine 154_582) carries mul_div(1378, 154_582,
	## 309_165) = 688. Break: shift the triple product by 20 or 40, or sum the
	## wall term at the coarse scale.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var mixed := w.idx(1, 0)
	w.add_portion(mixed, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.add_portion(mixed, H.SAND, ONE / 2, CellWorld.OWNER_POWDER)
	var wall := w.idx(2, 0)
	w.mask[wall] = CellWorld.MASK_WALL
	w.wall_substance[wall] = H.IRON
	var air := w.idx(3, 0)
	w.add_portion(air, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.set_ambient(air, p)
	var ok := (w.thermal_mass_fine_of(ONE, H.WATER, p) == 1_073_741_824 and w.thermal_mass_fine_of(ONE, H.AIR, p) == 309_165
		and w.thermal_mass_fine_of(ONE, H.SAND, p) == 536_870_400 and w.thermal_mass_fine(wall, p) == 929_535_382
		and w.thermal_mass_fine(mixed, p) == 268_744_365 and w.thermal_mass_fine(w.idx(0, 0), p) == 0
		and w.thermal_mass_fine_of(100_000, H.AIR, p) == 29_484 and w.energy[air] == 1378
		and w.energy_share(air, w.thermal_mass_fine_of(ONE / 2, H.AIR, p), p) == 688)
	var msg := ("expected fine water ONE 1073741824, air ONE 309165, sand ONE 536870400, iron wall 929535382, mixed "
		+ "268744365, empty 0, air 100000 fine 29484, half of a cell of air at 1378 carrying 688; got %d, %d, %d, "
		+ "%d, %d, %d, %d, a cell at %d carrying %d") % [
			w.thermal_mass_fine_of(ONE, H.WATER, p), w.thermal_mass_fine_of(ONE, H.AIR, p),
			w.thermal_mass_fine_of(ONE, H.SAND, p), w.thermal_mass_fine(wall, p), w.thermal_mass_fine(mixed, p),
			w.thermal_mass_fine(w.idx(0, 0), p), w.thermal_mass_fine_of(100_000, H.AIR, p), w.energy[air],
			w.energy_share(air, w.thermal_mass_fine_of(ONE / 2, H.AIR, p), p)]
	return H.result("world_thermal_mass_fine", ok, msg)


static func _dense_props() -> CellProps:
	## The fixture's substances and a ninth, Dense (id 9), a liquid at the
	## registry's ceiling: the pair substance_energy_ceiling writes as the
	## one that still fits, density 1_999_999 ppm by heat capacity
	## 2_000_000 ppm. Quanta: density_q floor(1_999_999 * 2^20 / 10^6) =
	## floor(2_097_150.95) = 2_097_150, heat_capacity_q 2_097_152 = 2^21,
	## their product 2_097_150 * 2^21 = 4_398_042_316_800, under 2^42 =
	## 4_398_046_511_104; conductivity 600_000 ppm, 629_145, water's.
	var p := H.make_props()
	p.add_ppm("Dense", SubstanceDef.Phase.LIQUID, 1_999_999, 2_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	return p


static func _test_portion_bound() -> Dictionary:
	## The bound on a liquid portion is stated once (rulings R65 and R135 of
	## 2026-11-12): CellWorld.PORTION_MAX_Q = 32 * FRAC_ONE = 2^25 =
	## 33_554_432 quanta, 32 cells of one substance in one cell, what
	## LiquidState's merge sums were written against. The largest portion a
	## run has shown is 8_126_465 (7.75 cells, the G6 probe's fill), a
	## quarter of it. Break: any other value.
	var ok := CellWorld.PORTION_MAX_Q == 33_554_432 and CellWorld.PORTION_MAX_Q == 32 * ONE and CellWorld.PORTION_MAX_Q == 1 << 25
	var msg := "expected PORTION_MAX_Q 33554432 = 32 * FRAC_ONE = 2^25; got %d" % CellWorld.PORTION_MAX_Q
	return H.result("world_portion_bound", ok, msg)


static func _test_thermal_mass_fine_wide() -> Dictionary:
	## The fine chain holds to the portion's bound and to the word (rulings
	## R65 and R135 of 2026-11-12): thermal_mass_fine_of(amt, sub) is
	## floor(amt * density_q * heat_capacity_q / 2^30) for every amount a
	## word holds, where the triple product formed in 64 bits wrapped from
	## 2^63: water (the product P = density_q * heat_capacity_q = 2^40)
	## from 2^23 quanta, eight cells; mercury (P = 14_155_776 * 34_603 =
	## 489_832_316_928) from 18_829_652; sand (2_621_440 * 209_715 =
	## 549_755_289_600) from 16_777_233; Dense, the registry's ceiling (P =
	## 4_398_042_316_800), from 2_097_155, two cells and three quanta.
	## Each substance is read at the last amount the 64-bit product held
	## (the same figure before and after), one quantum past it and at the
	## bound, 2^25:
	##   water    8_388_607 * 2^40 >> 30 = 8_388_607 * 1024 = 8_589_933_568;
	##            2^23: 2^33 = 8_589_934_592; 2^25: 2^35 = 34_359_738_368;
	##            the word's 2^31 - 1: 2_147_483_647 * 1024 = 2_199_023_254_528
	##   mercury  P = 456 * 2^30 + 206_045_184, so the figure is 456 * amt +
	##            floor(amt * 206_045_184 / 2^30): at 2^25, 15_300_820_992 +
	##            206_045_184 / 32 = 6_438_912, 15_307_259_904; at
	##            18_829_651, 8_586_320_856 + 3_613_307 = 8_589_934_163; one
	##            more quantum adds 456: 8_589_934_619
	##   sand     at 2^25, P / 32 = 17_179_852_800; 16_777_232 and
	##            16_777_233 give 8_589_934_591 and 8_589_935_103
	##   Dense    at 2^25, P / 32 = 137_438_822_400; 2_097_154 and
	##            2_097_155 give 8_589_934_591 and 8_589_938_687
	## and 2048 cells of air, 2^31 quanta, the gas row of the range table,
	## is 2 * 316_585_764 = 633_171_528, as it was. Each expected figure is
	## also put to the independent big-number model
	## (BigIntHelpers.floors_to over [amt, density_q, heat_capacity_q] and
	## 2^30). Break: form amt * density_q * heat_capacity_q in one 64-bit
	## product (water at 2^23 reads -8_589_934_592 and at the bound 0), or
	## drop the low half of P (mercury at the bound reads 15_300_820_992).
	var w := CellWorld.new(4, 4)
	var p := _dense_props()
	var dense := p.id_of("Dense")
	var rows: Array[Array] = [
		[H.WATER, 8_388_607, 8_589_933_568], [H.WATER, 8_388_608, 8_589_934_592],
		[H.WATER, CellWorld.PORTION_MAX_Q, 34_359_738_368], [H.WATER, 2_147_483_647, 2_199_023_254_528],
		[H.MERCURY, 18_829_651, 8_589_934_163], [H.MERCURY, 18_829_652, 8_589_934_619],
		[H.MERCURY, CellWorld.PORTION_MAX_Q, 15_307_259_904],
		[H.SAND, 16_777_232, 8_589_934_591], [H.SAND, 16_777_233, 8_589_935_103],
		[H.SAND, CellWorld.PORTION_MAX_Q, 17_179_852_800],
		[dense, 2_097_154, 8_589_934_591], [dense, 2_097_155, 8_589_938_687],
		[dense, CellWorld.PORTION_MAX_Q, 137_438_822_400],
		[H.AIR, 2_147_483_648, 633_171_528],
	]
	var wrong := PackedStringArray()
	for row in rows:
		var sub: int = row[0]
		var amt: int = row[1]
		var want: int = row[2]
		var got := w.thermal_mass_fine_of(amt, sub, p)
		if got != want:
			wrong.append("%s %d: expected %d, got %d" % [p.names[sub], amt, want, got])
		if not BigIntHelpers.floors_to([amt, p.density_q[sub], p.heat_capacity_q[sub]], 1 << 30, want):
			wrong.append("%s %d: the model refuses the expected %d" % [p.names[sub], amt, want])
	var products: Array[int] = [p.density_q[H.MERCURY] * p.heat_capacity_q[H.MERCURY], p.density_q[H.SAND] * p.heat_capacity_q[H.SAND],
		p.density_q[dense] * p.heat_capacity_q[dense]]
	var ok := dense == 9 and products == [489_832_316_928, 549_755_289_600, 4_398_042_316_800] and wrong.is_empty()
	var msg := "expected Dense as id 9, the products [mercury, sand, Dense] [489832316928, 549755289600, 4398042316800] and the %d rows [substance, amount, fine thermal mass] as written, each held by the big-number model; got id %d, %s and %d wrong: %s" % [
		rows.size(), dense, str(products), wrong.size(), "; ".join(wrong)]
	return H.result("world_thermal_mass_fine_wide", ok, msg)


static func _test_energy_share_wide() -> Dictionary:
	## energy_share holds where the energy times the fine mass passes 63
	## bits (R2; rulings R65 and R135 of 2026-11-12). A cell of air ONE (a
	## gas portion) and Dense at the portion's bound, 2^25, liquid-owned.
	## Thermal mass: Dense's mass (2^25 * 2_097_150) >> 20 = 67_108_800,
	## times 2^21 >> 20 = 134_217_600, and the air's 301: 134_217_901. Fine:
	## Dense's P / 32 = 137_438_822_400 and the air's 309_165:
	## 137_439_131_565. At the 10_000-degree ceiling (655_360_000 at TEMP,
	## and 655_360_000 / 2^22 = 156.25) the cell holds 134_217_901 * 156.25
	## = 20_971_547_031.25, floor 20_971_547_031, 35 bits. Shares of it:
	##   the air's, s = 309_165: the product has 53 bits, the figure of
	##     mul_div before and after, 47_174 (E * 309_165 / C is 47_174.6)
	##   the liquid's, s = 137_438_822_400: 72 bits; E less the air's part
	##     rounded up, 20_971_547_031 - 47_175 = 20_971_499_856
	##   half the liquid, s = fine(2^24) = P / 64 = 68_719_411_200: 71
	##     bits; 10_485_749_928
	## and at the edge of 63 bits, with the cell's energy set to 2^26: s =
	## 2^37 - 1 gives a product of 2^63 - 2^26, which fits, and s = 2^37 a
	## product of 2^63, which does not; both shares are floor(2^63 /
	## 137_439_131_565) = 67_108_777 (the first is under it by less than a
	## quantum's part). Every figure is put to the independent big-number
	## model (BigIntHelpers.floors_to over [energy, s] and the cell's fine
	## mass), and the liquid's share and the air's leave one quantum of the
	## energy with the cell (R1). Break: mul_div's 64-bit product (the
	## liquid's share reads 33_561_419, half of it 16_780_709, the row at
	## 2^63 -67_108_777).
	var w := CellWorld.new(4, 4)
	var p := _dense_props()
	var dense := p.id_of("Dense")
	var c := w.idx(1, 1)
	w.add_portion(c, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.add_portion(c, dense, CellWorld.PORTION_MAX_Q, CellWorld.OWNER_LIQUID)
	var cap := w.thermal_mass(c, p)
	var fine := w.thermal_mass_fine(c, p)
	var hot := w.energy_at(cap, 10_000 * FixedMath.TEMP_ONE)
	var s_liquid := w.thermal_mass_fine_of(CellWorld.PORTION_MAX_Q, dense, p)
	var s_half := w.thermal_mass_fine_of(CellWorld.PORTION_MAX_Q / 2, dense, p)
	var rows: Array[Array] = [
		[hot, 309_165, 47_174], [hot, s_liquid, 20_971_499_856], [hot, s_half, 10_485_749_928],
		[1 << 26, (1 << 37) - 1, 67_108_777], [1 << 26, 1 << 37, 67_108_777],
	]
	var wrong := PackedStringArray()
	for row in rows:
		var energy: int = row[0]
		var s_moved: int = row[1]
		var want: int = row[2]
		w.energy[c] = energy
		var got := w.energy_share(c, s_moved, p)
		if got != want:
			wrong.append("energy %d, s %d: expected %d, got %d" % [energy, s_moved, want, got])
		if not BigIntHelpers.floors_to([energy, s_moved], fine, want):
			wrong.append("energy %d, s %d: the model refuses the expected %d" % [energy, s_moved, want])
	w.energy[c] = hot
	var liquid_share := w.liquid_energy_share(c, p)
	var figures: Array[int] = [cap, fine, hot, s_liquid, s_half, liquid_share]
	var want_figures: Array[int] = [134_217_901, 137_439_131_565, 20_971_547_031, 137_438_822_400, 68_719_411_200, 20_971_499_856]
	var ok := figures == want_figures and wrong.is_empty() and hot - 20_971_499_856 - 47_174 == 1
	var msg := "expected [thermal mass, fine mass, the energy at 10000 degrees, the liquid's fine mass, half of it, liquid_energy_share] = %s and the five rows [energy, s, share] as written, each held by the big-number model, one quantum staying with the cell; got %s and %d wrong: %s" % [
		str(want_figures), str(figures), wrong.size(), "; ".join(wrong)]
	return H.result("world_energy_share_wide", ok, msg)


static func _test_range_liquid_portion() -> Dictionary:
	## The range row of a liquid portion (exact design 4.4, T3; rulings R65
	## and R135 of 2026-11-12): a cell driven to the portion's bound, 2^25
	## quanta, reads every chain without a wrap. Water alone at the bound,
	## set to ambient: mass (2^25 * 2^20) >> 20 = 2^25 = 33_554_432, thermal
	## mass the same, fine 2^35 = 34_359_738_368, energy (2^25 * 19_202_048)
	## >> 22 = 8 * 19_202_048 = 153_616_384, which is 32 cells of 4_800_512,
	## and the temperature (153_616_384 << 22) / 2^25 = 19_202_048, ambient
	## to the quantum; conductivity mul_div((2^25 * 629_145) >> 20 =
	## 20_132_640, 2^20, 2^25) = 629_145, water's; liquid_amount and
	## carrier_amount 2^25, carrier_mass 2^25 * 2^20 = 2^45 =
	## 35_184_372_088_832, liquid_density 2^20; room 0. Dense alone at the
	## bound at the 10_000-degree ceiling: thermal mass 134_217_600
	## (world_energy_share_wide), energy 134_217_600 * 156.25 =
	## 20_971_500_000 exactly, 35 bits, the largest energy one portion of
	## an admitted substance holds, and its temperature (20_971_500_000 <<
	## 22) / 134_217_600 = 655_360_000, the ceiling to the quantum (the
	## shifted energy is 2^56.3; six such portions in a cell would read
	## 2^58.9, inside 63 bits). Mercury at the bound: mass (2^25 *
	## 14_155_776) >> 20 = 452_984_832, thermal mass (452_984_832 * 34_603)
	## >> 20 = 15_674_634_141_696 >> 20 = 14_948_496. One quantum past the
	## bound nothing changes its form: water at 2^25 + 1 has mass 2^25 + 1
	## and fine 2^35 + 1024.
	## Break: shift the energy by 22 in 32 bits, or hold an amount in a word
	## of fewer than 26 bits.
	var w := CellWorld.new(4, 4)
	var p := _dense_props()
	var dense := p.id_of("Dense")
	var bound := CellWorld.PORTION_MAX_Q
	var wet := w.idx(1, 1)
	w.add_portion(wet, H.WATER, bound, CellWorld.OWNER_LIQUID)
	w.set_ambient(wet, p)
	var water: Array[int] = [w.mass_of(bound, H.WATER, p), w.thermal_mass(wet, p), w.thermal_mass_fine(wet, p), w.energy[wet],
		w.temperature_q(wet, p), w.conductivity_of(wet, p), w.liquid_amount(wet, p), w.carrier_amount(wet, p),
		w.carrier_mass(wet, p), w.liquid_density(wet, p), w.room(wet), w.liquid_energy_share(wet, p)]
	var want_water: Array[int] = [33_554_432, 33_554_432, 34_359_738_368, 153_616_384, 19_202_048, 629_145, 33_554_432, 33_554_432,
		35_184_372_088_832, 1_048_576, 0, 153_616_384]
	var hot := w.idx(2, 1)
	w.add_portion(hot, dense, bound, CellWorld.OWNER_LIQUID)
	w.energy[hot] = w.energy_at(w.thermal_mass(hot, p), 10_000 * FixedMath.TEMP_ONE)
	var heavy: Array[int] = [w.thermal_mass(hot, p), w.energy[hot], w.temperature_q(hot, p)]
	var want_heavy: Array[int] = [134_217_600, 20_971_500_000, 655_360_000]
	var mercury: Array[int] = [w.mass_of(bound, H.MERCURY, p), w.thermal_mass_of(bound, H.MERCURY, p)]
	var past: Array[int] = [w.mass_of(bound + 1, H.WATER, p), w.thermal_mass_fine_of(bound + 1, H.WATER, p)]
	var ok := water == want_water and heavy == want_heavy and mercury == [452_984_832, 14_948_496] and past == [33_554_433, 34_359_739_392]
	var msg := ("expected water at the bound [mass, thermal mass, fine, energy, temperature_q, conductivity, liquid_amount, carrier_amount, "
		+ "carrier_mass, liquid_density, room, liquid_energy_share] = %s, Dense at the bound at the ceiling [thermal mass, energy, "
		+ "temperature_q] = %s, mercury [mass, thermal mass] = [452984832, 14948496] and water one quantum past [mass, fine] = "
		+ "[33554433, 34359739392]; got %s, %s, %s, %s") % [str(want_water), str(want_heavy), str(water), str(heavy), str(mercury), str(past)]
	return H.result("world_range_liquid_portion", ok, msg)


static func _test_ambient_energy_of() -> Dictionary:
	## Matter entering at ambient carries the fine proportion of the creation
	## figure, so an injection agrees with set_ambient: ambient_energy_of(amt,
	## sub) = mul_div(e_ambient(thermal_mass_of(FRAC_ONE, sub)),
	## thermal_mass_fine_of(amt, sub), thermal_mass_fine_of(FRAC_ONE, sub)).
	## Air: a full cell gives mul_div(1378, 309_165, 309_165) = 1378 =
	## e_ambient(301) exactly (the fine chain's own (309_165 * 19_202_048) >>
	## 32 would read 1382); 100_000 quanta (fine 29_484) give mul_div(1378,
	## 29_484, 309_165) = 131; 629_146 (fine 185_499) give 826; one quantum
	## (fine 0) gives 0. Water: a full cell gives e_ambient(1_048_576) =
	## 19_202_048 >> 2 = 4_800_512 and half a cell 2_400_256, its set_ambient
	## figure. The empty id 0 (density_q 0, a full cell's fine mass 0) gives 0
	## rather than dividing by zero. Break: form the energy from the fine mass
	## and the temperature directly (1382 for a full cell of air), from the
	## parcel's coarse thermal mass (100_000 quanta would give 128), or
	## without the zero guard (the empty id divides by zero).
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var half := w.idx(0, 0)
	w.add_portion(half, H.WATER, ONE / 2, CellWorld.OWNER_LIQUID)
	w.set_ambient(half, p)
	var ok := (w.ambient_energy_of(ONE, H.AIR, p) == 1378 and w.e_ambient(301) == 1378
		and w.ambient_energy_of(100_000, H.AIR, p) == 131 and w.ambient_energy_of(629_146, H.AIR, p) == 826
		and w.ambient_energy_of(1, H.AIR, p) == 0 and w.ambient_energy_of(ONE, H.WATER, p) == 4_800_512
		and w.ambient_energy_of(ONE / 2, H.WATER, p) == 2_400_256 and w.energy[half] == 2_400_256
		and w.thermal_mass_fine_of(ONE, 0, p) == 0 and w.ambient_energy_of(ONE, 0, p) == 0)
	var msg := ("expected air ONE 1378 (e_ambient(301) 1378), air 100000 131, air 629146 826, air 1 quantum 0, water "
		+ "ONE 4800512, water ONE/2 2400256 equal to its set_ambient energy, the empty id 0; got %d (%d), %d, %d, "
		+ "%d, %d, %d against %d, empty id %d") % [
			w.ambient_energy_of(ONE, H.AIR, p), w.e_ambient(301), w.ambient_energy_of(100_000, H.AIR, p),
			w.ambient_energy_of(629_146, H.AIR, p), w.ambient_energy_of(1, H.AIR, p),
			w.ambient_energy_of(ONE, H.WATER, p), w.ambient_energy_of(ONE / 2, H.WATER, p), w.energy[half],
			w.ambient_energy_of(ONE, 0, p)]
	return H.result("world_ambient_energy_of", ok, msg)


static func _test_liquid_amount_excludes_bubbles() -> Dictionary:
	## liquids design 7.4 (builder check 2): liquid_amount is the cell
	## world's reading of the solver's fill_liquid, the room-taking
	## OWNER_LIQUID portions of the substances that are not gas-phase, so the
	## gas pass's closed rule and the powder pass's handoff read against
	## LIQ_MIN_Q what the solver's free-surface rule reads. Water ONE / 2 and
	## steam ONE / 4 both OWNER_LIQUID (a bubble): liquid_amount 524_288;
	## the bubble takes room, ONE - 524_288 - 262_144 = 262_144;
	## liquid_fine_mass counts both, water (524_288 * ONE * ONE) >> 30 = 2^29
	## = 536_870_912 plus steam (262_144 * 629 * 524_288) >> 30 = 629 * 2^37
	## >> 30 = 629 * 128 = 80_512, 536_951_424. Sand ONE / 8 as sediment
	## (OWNER_LIQUID) beside a steam bubble ONE / 8 in a second cell reads
	## liquid_amount 131_072 (the sediment counts, the bubble does not), room
	## 786_432, fine mass 536_870_400 / 8 + 629 * 64 = 67_108_800 + 40_256 =
	## 67_149_056. Break: count every OWNER_LIQUID portion (786_432 and
	## 262_144), or count the LIQUID phase alone (the sediment cell 0).
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(1, 1)
	w.add_portion(c, H.WATER, ONE / 2, CellWorld.OWNER_LIQUID)
	w.add_portion(c, H.STEAM, ONE / 4, CellWorld.OWNER_LIQUID)
	var d := w.idx(2, 1)
	w.add_portion(d, H.SAND, ONE / 8, CellWorld.OWNER_LIQUID)
	w.add_portion(d, H.STEAM, ONE / 8, CellWorld.OWNER_LIQUID)
	var ok := (w.liquid_amount(c, p) == 524_288 and w.room(c) == 262_144
		and w.liquid_fine_mass(c, p) == 536_951_424
		and w.liquid_amount(d, p) == 131_072 and w.room(d) == 786_432
		and w.liquid_fine_mass(d, p) == 67_149_056)
	var msg := ("expected liquid 524288, room 262144, fine 536951424 with the bubble; sediment cell liquid 131072, "
		+ "room 786432, fine 67149056; got liquid %d, room %d, fine %d; liquid %d, room %d, fine %d") % [
			w.liquid_amount(c, p), w.room(c), w.liquid_fine_mass(c, p),
			w.liquid_amount(d, p), w.room(d), w.liquid_fine_mass(d, p)]
	return H.result("world_liquid_amount_excludes_bubbles", ok, msg)


static func _test_liquid_energy_share() -> Dictionary:
	## liquids design 7.4 step 1: liquid_energy_share is energy_share of the
	## fine thermal mass of every OWNER_LIQUID portion, what leaves the cell
	## for the solver at the build. Air ONE (gas) and water ONE / 2 (liquid)
	## at ambient: coarse thermal mass 301 + 524_288 = 524_589, energy
	## e_ambient(524_589) = (524_589 * 19_202_048) >> 22 =
	## 10_073_183_158_272 >> 22 = 2_401_634 (remainder 65_536); fine masses
	## water 2^29 = 536_870_912 and air 309_165, 537_180_077 for the cell;
	## share = mul_div(2_401_634, 536_870_912, 537_180_077) =
	## floor(1_289_367_435_870_208 / 537_180_077) = 2_400_251 (remainder
	## 418_870_881), which is energy_share(cell, thermal_mass_fine_of(ONE / 2,
	## water)); the cell keeps 1383. A cell of air alone shares 0. Break:
	## share by the coarse masses (floor(2_401_634 * 524_288 / 524_589) =
	## 2_400_255), or count the air as liquid (all 2_401_634).
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(1, 1)
	w.add_portion(c, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.add_portion(c, H.WATER, ONE / 2, CellWorld.OWNER_LIQUID)
	w.set_ambient(c, p)
	var a := w.idx(0, 0)
	w.add_portion(a, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.set_ambient(a, p)
	var share := w.liquid_energy_share(c, p)
	var ok := (w.energy[c] == 2_401_634 and w.liquid_fine_mass(c, p) == 536_870_912
		and w.thermal_mass_fine(c, p) == 537_180_077 and share == 2_400_251
		and share == w.energy_share(c, w.thermal_mass_fine_of(ONE / 2, H.WATER, p), p)
		and w.energy[c] - share == 1383 and w.liquid_energy_share(a, p) == 0)
	var msg := ("expected energy 2401634, liquid fine 536870912 of 537180077, share 2400251 equal to the water's "
		+ "energy_share, 1383 kept, an air cell sharing 0; got energy %d, fine %d of %d, share %d (energy_share "
		+ "%d), %d kept, air cell %d") % [
			w.energy[c], w.liquid_fine_mass(c, p), w.thermal_mass_fine(c, p), share,
			w.energy_share(c, w.thermal_mass_fine_of(ONE / 2, H.WATER, p), p), w.energy[c] - share,
			w.liquid_energy_share(a, p)]
	return H.result("world_liquid_energy_share", ok, msg)


static func _test_move_owner() -> Dictionary:
	## move_owner re-owns one slot and never refuses (liquids design 7.5: a
	## resting sediment becomes powder; ruling R53). With a portion of the
	## slot's substance and solvent under the new owner in the cell, it
	## merges: water ONE / 2 (liquid), sand ONE / 8 (powder) and sand ONE / 4
	## (sediment, OWNER_LIQUID) at energy 5000; slot 2 to OWNER_POWDER joins
	## the sand powder, 131_072 + 262_144 = 393_216, the old slot is zeroed
	## and the cell compacted to two slots, water first, at energy 5000 (the
	## energy is the cell's and does not move), liquid_amount ONE / 2. A slot
	## already under the owner is left as it is (the water at slot 0 moved
	## to OWNER_LIQUID: the same two slots). The merge re-points the solutes
	## of the old slot: water ONE / 4 (powder-owned, slot 0), water ONE / 2
	## (liquid, slot 1) and ash ONE / 16 dissolved in slot 1; slot 1 to
	## OWNER_POWDER leaves water 262_144 + 524_288 = 786_432 at slot 0 and
	## the ash at slot 1 dissolved in slot 0 (R3: nothing is dropped). The
	## portion it joins holds the slot's solvent as well: water ONE / 2
	## (slot 0), sand ONE / 8 as powder (slot 1) and sand ONE / 16 dissolved
	## in slot 0 (slot 2); slot 2 to OWNER_POWDER finds no powder-owned sand
	## dissolved in slot 0 and stays where it is, powder-owned and still
	## dissolved in slot 0, beside the room-taking sand powder of 131_072.
	## Without such a portion it re-owns in place: sand ONE / 4 as sediment
	## alone becomes powder in slot 0; water ONE / 2 with ash ONE / 16
	## dissolved in it keeps both slots where they are, the water powder-
	## owned at slot 0 and the ash still dissolved in slot 0. In place needs
	## no free slot: a cell whose six slots are air (gas), sand and ash
	## (powder), water ONE / 4 (liquid, slot 3), iron (body) and ash ONE /
	## 16 dissolved in slot 3, at energy 777; slot 3 to OWNER_POWDER flips
	## the owner there and nothing else moves: six slots, overflow_count 0,
	## the solute still dissolved in slot 3 (a compaction finds nothing to
	## drop: the link is valid), powder_amount ONE / 8 + ONE / 8 + ONE / 4 =
	## 524_288, liquid_amount 0, energy 777. Break: go through add_portion
	## (the full cell counts an overflow and keeps the water liquid; the
	## lone water moves to slot 1 with the ash at slot 0), skip the merge's
	## compaction (three slots), skip its re-pointing (the compaction drops
	## the ash as an orphan), drop the same-owner guard (the water merges
	## into itself and is zeroed), merge across solvents (the dissolved sand
	## joins the room-taking powder: two slots, 131_072 + 65_536 = 196_608),
	## or move an energy share.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var liquid := CellWorld.OWNER_LIQUID
	var powder := CellWorld.OWNER_POWDER
	var a := w.idx(0, 0)
	w.add_portion(a, H.WATER, ONE / 2, liquid)
	w.add_portion(a, H.SAND, ONE / 8, powder)
	w.add_portion(a, H.SAND, ONE / 4, liquid)
	w.energy[a] = 5000
	w.move_owner(a, 2, powder)
	var merged := _rows(w, a)
	var merged_ok := (merged == [[H.WATER, 524_288, liquid, -1], [H.SAND, 393_216, powder, -1]]
		and w.energy[a] == 5000 and w.liquid_amount(a, p) == ONE / 2)
	w.move_owner(a, 0, liquid)
	var same := _rows(w, a)
	var f := w.idx(1, 0)
	w.add_portion(f, H.WATER, ONE / 4, powder)
	var slot_f := w.add_portion(f, H.WATER, ONE / 2, liquid)
	w.add_portion(f, H.ASH, ONE / 16, liquid, slot_f)
	w.move_owner(f, slot_f, powder)
	var followed := _rows(w, f)
	var b := w.idx(2, 0)
	w.add_portion(b, H.SAND, ONE / 4, liquid)
	w.move_owner(b, 0, powder)
	var lone := _rows(w, b)
	var e := w.idx(3, 0)
	var slot_e := w.add_portion(e, H.WATER, ONE / 2, liquid)
	w.add_portion(e, H.ASH, ONE / 16, liquid, slot_e)
	w.move_owner(e, slot_e, powder)
	var kept := _rows(w, e)
	var g := w.idx(1, 1)
	var slot_g := w.add_portion(g, H.WATER, ONE / 2, liquid)
	w.add_portion(g, H.SAND, ONE / 8, powder)
	w.add_portion(g, H.SAND, ONE / 16, liquid, slot_g)
	w.move_owner(g, 2, powder)
	var apart := _rows(w, g)
	var c := w.idx(0, 1)
	w.add_portion(c, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.add_portion(c, H.SAND, ONE / 8, powder)
	w.add_portion(c, H.ASH, ONE / 8, powder)
	w.add_portion(c, H.WATER, ONE / 4, liquid)
	w.add_portion(c, H.IRON, ONE / 8, CellWorld.OWNER_BODY_BASE)
	w.add_portion(c, H.ASH, ONE / 16, liquid, 3)
	w.energy[c] = 777
	w.move_owner(c, 3, powder)
	var full := _rows(w, c)
	var overflow := w.overflow_count
	w.compact(c)
	var full_ok := (full == [[H.AIR, ONE, CellWorld.OWNER_GAS, -1], [H.SAND, 131_072, powder, -1],
			[H.ASH, 131_072, powder, -1], [H.WATER, 262_144, powder, -1],
			[H.IRON, 131_072, CellWorld.OWNER_BODY_BASE, -1], [H.ASH, 65_536, liquid, 3]]
		and _rows(w, c) == full and overflow == 0 and w.energy[c] == 777 and w.powder_amount(c) == 524_288
		and w.liquid_amount(c, p) == 0)
	var ok := (merged_ok and same == merged
		and followed == [[H.WATER, 786_432, powder, -1], [H.ASH, 65_536, liquid, 0]]
		and lone == [[H.SAND, 262_144, powder, -1]] and w.liquid_amount(b, p) == 0
		and kept == [[H.WATER, 524_288, powder, -1], [H.ASH, 65_536, liquid, 0]]
		and apart == [[H.WATER, 524_288, liquid, -1], [H.SAND, 131_072, powder, -1], [H.SAND, 65_536, powder, 0]]
		and full_ok)
	var msg := ("expected rows of [substance, amount, owner, solvent]: merged [[4, 524288, 3, -1], [2, 393216, 1, "
		+ "-1]] at energy 5000 with liquid 524288, the same owner leaving them, the solute following the merge "
		+ "[[4, 786432, 1, -1], [3, 65536, 3, 0]], the lone sediment in place [[2, 262144, 1, -1]], the solvent in "
		+ "place [[4, 524288, 1, -1], [3, 65536, 3, 0]], the solute of another solvent apart [[4, 524288, 3, -1], "
		+ "[2, 131072, 1, -1], [2, 65536, 1, 0]], the full cell in place [[1, 1048576, 2, -1], [2, 131072, "
		+ "1, -1], [3, 131072, 1, -1], [4, 262144, 1, -1], [6, 131072, 4, -1], [3, 65536, 3, 3]] with overflow 0, "
		+ "energy 777, powder 524288, liquid 0 and the same rows after a compaction; got merged %s at %d with "
		+ "liquid %d, same %s, followed %s, lone %s, in place %s, apart %s, full %s with overflow %d, energy %d, "
		+ "powder %d, liquid %d, compacted %s") % [
			str(merged), w.energy[a], w.liquid_amount(a, p), str(same), str(followed), str(lone), str(kept),
			str(apart), str(full), overflow, w.energy[c], w.powder_amount(c), w.liquid_amount(c, p), str(_rows(w, c))]
	return H.result("world_move_owner", ok, msg)


static func _rows(w: CellWorld, cell: int) -> Array:
	## The cell's slots as [substance, amount, owner, solvent] rows, in slot
	## order.
	var rows := []
	for s in range(w.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		rows.append([w.substance[i], w.amount[i], w.owner[i], w.solvent[i]])
	return rows


static func _liquid_density_of(rows: Array) -> int:
	## The liquid_density of a fresh cell holding rows of [substance, amount,
	## owner, solvent slot or -1], added in order.
	var w := CellWorld.new(2, 2)
	var c := w.idx(1, 0)
	for row: Array in rows:
		w.add_portion(c, int(row[0]), int(row[1]), int(row[2]), int(row[3]))
	return w.liquid_density(c, H.make_props())


static func _test_liquid_density() -> Dictionary:
	## liquid_density is core 6.3's rho_l (ruling R50 a): the density of the
	## cell's liquid, (Σ amount * density_q) / Σ amount over the room-taking
	## OWNER_LIQUID portions of LIQUID-phase substances, one floored
	## division, 0 without such a portion; it does not depend on the fill.
	## Clear water at ONE / 8, ONE / 2, ONE and 333_333 quanta: amount *
	## 1_048_576 / amount = 1_048_576 each time. Water ONE / 2 with mercury
	## ONE / 4: (524_288 * 1_048_576 + 262_144 * 14_155_776) / 786_432 = (2 *
	## 1_048_576 + 14_155_776) / 3 = 16_252_928 / 3 = 5_417_642 (remainder
	## 2). Water 2 quanta with mercury 3 quanta: (2 * 1_048_576 + 3 *
	## 14_155_776) / 5 = (2_097_152 + 42_467_328) / 5 = 44_564_480 / 5 =
	## 8_912_896 exactly, where a floor per portion gives 419_430 +
	## 8_493_465 = 8_912_895. Water ONE / 2 reads 1_048_576 beside each of:
	## sand sediment ONE / 8 (OWNER_LIQUID, powder phase), a steam bubble
	## ONE / 8 (OWNER_LIQUID, gas phase), sand powder ONE / 4 (OWNER_POWDER),
	## air ONE (OWNER_GAS), ash ONE / 16 dissolved in the water (solvent
	## set) and, for the owner and the solvent clauses on a liquid-phase
	## substance, mercury ONE / 8 gas-owned, powder-owned and dissolved in
	## the water. Sediment alone, a bubble alone and an empty cell read 0.
	## Break: sum the masses as room_taking_density does (water ONE / 8
	## reads 131_072); count the sediment ((4 * 1_048_576 + 2_621_440) / 5 =
	## 1_363_148, and 2_621_440 alone) or the bubble ((4 * 1_048_576 + 629)
	## / 5 = 838_986, and 629 alone); count any owner or a dissolved portion
	## ((4 * 1_048_576 + 14_155_776) / 5 = 3_670_016 for the mercury); or
	## floor per portion (8_912_895).
	var liquid := CellWorld.OWNER_LIQUID
	var half := [H.WATER, ONE / 2, liquid, -1]
	var got := [
		_liquid_density_of([[H.WATER, ONE / 8, liquid, -1]]),
		_liquid_density_of([half]),
		_liquid_density_of([[H.WATER, ONE, liquid, -1]]),
		_liquid_density_of([[H.WATER, 333_333, liquid, -1]]),
		_liquid_density_of([half, [H.MERCURY, ONE / 4, liquid, -1]]),
		_liquid_density_of([[H.WATER, 2, liquid, -1], [H.MERCURY, 3, liquid, -1]]),
		_liquid_density_of([half, [H.SAND, ONE / 8, liquid, -1]]),
		_liquid_density_of([half, [H.STEAM, ONE / 8, liquid, -1]]),
		_liquid_density_of([half, [H.SAND, ONE / 4, CellWorld.OWNER_POWDER, -1]]),
		_liquid_density_of([half, [H.AIR, ONE, CellWorld.OWNER_GAS, -1]]),
		_liquid_density_of([half, [H.ASH, ONE / 16, liquid, 0]]),
		_liquid_density_of([half, [H.MERCURY, ONE / 8, CellWorld.OWNER_GAS, -1]]),
		_liquid_density_of([half, [H.MERCURY, ONE / 8, CellWorld.OWNER_POWDER, -1]]),
		_liquid_density_of([half, [H.MERCURY, ONE / 8, liquid, 0]]),
		_liquid_density_of([[H.SAND, ONE / 2, liquid, -1]]),
		_liquid_density_of([[H.STEAM, ONE / 2, liquid, -1]]),
		_liquid_density_of([]),
	]
	var want := [1_048_576, 1_048_576, 1_048_576, 1_048_576, 5_417_642, 8_912_896, 1_048_576, 1_048_576,
		1_048_576, 1_048_576, 1_048_576, 1_048_576, 1_048_576, 1_048_576, 0, 0, 0]
	var msg := ("expected, for clear water at four fills, water with mercury (ONE / 2 and ONE / 4, then 2 and 3 "
		+ "quanta), water beside sediment, a bubble, powder, gas, a solute and mercury of another owner or "
		+ "dissolved, then sediment alone, a bubble alone and nothing: %s; got %s") % [str(want), str(got)]
	return H.result("world_liquid_density", got == want, msg)


static func _carrier_cells() -> Array:
	## The cells the carrier sums and liquid_density are pinned on (rulings
	## R57 and R63; until R63 the powder pass's liquid-owned mean was pinned
	## on them as well), each a list of [substance, amount, owner, solvent
	## slot or -1] rows added in order:
	##  0  the mixed cell, six slots: water ONE / 2, mercury ONE / 4, sand
	##     sediment ONE / 8, a steam bubble ONE / 16, ash ONE / 16 dissolved
	##     in the water (slot 0) and gravel powder ONE / 8;
	##  1  the empty cell;
	##  2  clear water ONE / 8;
	##  3  water 2 quanta with mercury 3 quanta;
	##  4  sand sediment ONE / 2 alone;
	##  5  a steam bubble ONE / 2 alone;
	##  6  water ONE / 2 with ash sediment ONE / 4 and sand sediment ONE / 4;
	##  7, 8, 9  water ONE / 2 beside mercury ONE / 8 gas-owned, powder-owned
	##     and dissolved in the water (the owner and the solvent clauses on
	##     a liquid-phase substance);
	##  10  water ONE / 2 beside sand powder ONE / 4 (the owner clause on a
	##     powder-phase substance);
	##  11  water ONE / 2 beside ash ONE / 16 dissolved in it (the solvent
	##     clause on a powder-phase substance);
	##  12  water ONE / 2 beside a steam bubble ONE / 8 (the phase clause);
	##  13  water ONE / 2 beside air ONE, gas-owned.
	var liquid := CellWorld.OWNER_LIQUID
	var half := [H.WATER, ONE / 2, liquid, -1]
	return [
		[half, [H.MERCURY, ONE / 4, liquid, -1], [H.SAND, ONE / 8, liquid, -1], [H.STEAM, ONE / 16, liquid, -1],
			[H.ASH, ONE / 16, liquid, 0], [H.GRAVEL, ONE / 8, CellWorld.OWNER_POWDER, -1]],
		[],
		[[H.WATER, ONE / 8, liquid, -1]],
		[[H.WATER, 2, liquid, -1], [H.MERCURY, 3, liquid, -1]],
		[[H.SAND, ONE / 2, liquid, -1]],
		[[H.STEAM, ONE / 2, liquid, -1]],
		[half, [H.ASH, ONE / 4, liquid, -1], [H.SAND, ONE / 4, liquid, -1]],
		[half, [H.MERCURY, ONE / 8, CellWorld.OWNER_GAS, -1]],
		[half, [H.MERCURY, ONE / 8, CellWorld.OWNER_POWDER, -1]],
		[half, [H.MERCURY, ONE / 8, liquid, 0]],
		[half, [H.SAND, ONE / 4, CellWorld.OWNER_POWDER, -1]],
		[half, [H.ASH, ONE / 16, liquid, 0]],
		[half, [H.STEAM, ONE / 8, liquid, -1]],
		[half, [H.AIR, ONE, CellWorld.OWNER_GAS, -1]],
	]


static func _carrier_column(column: int) -> Array:
	## One column of [carrier_amount, carrier_mass, liquid_density] over
	## _carrier_cells, each cell built fresh from its rows.
	var p := H.make_props()
	var out := []
	for rows: Array in _carrier_cells():
		var w := CellWorld.new(2, 2)
		var c := w.idx(1, 0)
		for row: Array in rows:
			w.add_portion(c, int(row[0]), int(row[1]), int(row[2]), int(row[3]))
		var all := [w.carrier_amount(c, p), w.carrier_mass(c, p), w.liquid_density(c, p)]
		out.append(all[column])
	return out


static func _test_carrier_amount() -> Dictionary:
	## carrier_amount is the amount of a cell's liquid, liquid_density's
	## divisor and erosion's gate (ruling R57): Σ amount over the room-taking
	## OWNER_LIQUID portions of LIQUID-phase substances. Over _carrier_cells:
	## the mixed cell ONE / 2 + ONE / 4 = 524_288 + 262_144 = 786_432 (the
	## sediment, the bubble, the solute and the powder no part of it); the
	## empty cell 0; water ONE / 8 131_072; 2 + 3 = 5 quanta; sediment alone
	## and a bubble alone 0; the water's 524_288 beside two sediments, beside
	## mercury of another owner or dissolved, beside sand powder, a solute, a
	## bubble and air.
	## Break: count the sediment as liquid_amount does (the mixed cell
	## 786_432 + 131_072 = 917_504, sediment alone 524_288, cell 6 ONE);
	## count the bubble (786_432 + 65_536 = 851_968, alone 524_288, cell 12
	## 655_360); drop the owner clause (cells 7 and 8 read 655_360) or the
	## solvent clause (cell 9 reads 655_360).
	var got := _carrier_column(0)
	var want := [786_432, 0, 131_072, 5, 0, 0, 524_288, 524_288, 524_288, 524_288, 524_288, 524_288, 524_288,
		524_288]
	return H.result("world_carrier_amount", got == want,
		"expected the liquid's amount over the fourteen carrier cells %s, got %s" % [str(want), str(got)])


static func _test_carrier_mass() -> Dictionary:
	## carrier_mass is the mass of a cell's liquid in raw amount * density_q
	## products, liquid_density's dividend and the draft law's carrier
	## (rulings R56, R57): Σ amount * density_q over the portions
	## carrier_amount sums. Over _carrier_cells: the mixed cell 524_288 *
	## 1_048_576 + 262_144 * 14_155_776 = 2^39 + 27 * 2^37 = 31 * 2^37 = 31 *
	## 137_438_953_472 = 4_260_607_557_632 (mercury's 14_155_776 is 27 *
	## 2^19); the empty cell 0; water ONE / 8 2^17 * 2^20 = 2^37 =
	## 137_438_953_472; 2 * 1_048_576 + 3 * 14_155_776 = 2_097_152 +
	## 42_467_328 = 44_564_480; sediment alone and a bubble alone 0; the
	## water's 2^39 = 549_755_813_888 in every other cell.
	## Break: count the sediment (the mixed cell 31 * 2^37 + 131_072 *
	## 2_621_440 = 31 * 2^37 + 5 * 2^36 = 67 * 2^36 = 4_604_204_941_312,
	## sediment alone 524_288 * 2_621_440 = 5 * 2^38 = 1_374_389_534_720);
	## count the bubble (alone 524_288 * 629 = 329_777_152); drop the owner
	## or the solvent clause (cells 7, 8, 9 read 2^39 + 131_072 * 14_155_776
	## = 2^39 + 27 * 2^36 = 35 * 2^36 = 2_405_181_685_760); sum the amounts
	## (786_432) or the densities.
	var got := _carrier_column(1)
	var water := 549_755_813_888
	var want := [4_260_607_557_632, 0, 137_438_953_472, 44_564_480, 0, 0, water, water, water, water, water,
		water, water, water]
	return H.result("world_carrier_mass", got == want,
		"expected the liquid's raw mass over the fourteen carrier cells %s, got %s" % [str(want), str(got)])


static func _test_liquid_density_is_the_quotient() -> Dictionary:
	## liquid_density is carrier_mass / carrier_amount, floor, and 0 where
	## the amount is 0 (ruling R57: the gate and the measure read the same
	## portions; ruling R63: it is the powder pass's measure for sinking as
	## well, the mean over the liquid-owned portions, sediment included, is
	## no function of the world any more). Over _carrier_cells the quotients
	## are: the mixed cell 31 * 2^37 / (3 * 2^18) = 31 * 2^19 / 3 =
	## 16_252_928 / 3 = 5_417_642 (remainder 2); the empty cell 0; 2^37 / 2^17 = 1_048_576; 44_564_480 /
	## 5 = 8_912_896; sediment alone and a bubble alone 0 (no division); and
	## 2^39 / 2^19 = 1_048_576 in every other cell.
	## Break: divide by liquid_amount (the mixed cell reads 31 * 2^37 / (7 *
	## 2^17) = 31 * 2^20 / 7 = 4_643_693, cell 6 2^39 / 2^20 = 524_288);
	## sum the sediment's products into the dividend (the mixed cell (31 *
	## 2^37 + 131_072 * 2_621_440 = 67 * 2^36) / (3 * 2^18) = 67 * 2^18 / 3 =
	## 5_854_549); or weigh the sediment in both, the mean R55 measured by
	## (the mixed cell 67 * 2^36 / (7 * 2^17) = 5_018_185, sand sediment
	## alone 2_621_440, cell 6 1_310_720).
	var amounts := _carrier_column(0)
	var masses := _carrier_column(1)
	var got := _carrier_column(2)
	var quotients := []
	for k in range(amounts.size()):
		var a: int = amounts[k]
		var m: int = masses[k]
		quotients.append(0 if a == 0 else m / a)
	var want := [5_417_642, 0, 1_048_576, 8_912_896, 0, 0, 1_048_576, 1_048_576, 1_048_576, 1_048_576, 1_048_576,
		1_048_576, 1_048_576, 1_048_576]
	return H.result("world_liquid_density_is_the_quotient", got == want and quotients == want,
		"expected liquid_density %s over the fourteen carrier cells, got %s beside carrier_mass / carrier_amount %s" % [
			str(want), str(got), str(quotients)])


static func _test_is_powder() -> Dictionary:
	## is_powder is the one reading of a powder portion the powder pass and
	## erosion share (ruling R54): powder-owned, room-taking (solvent -1)
	## and with amount (R3: a zero amount is an empty slot awaiting
	## compaction). One cell, slot by slot: water ONE / 4 (liquid: false),
	## sand ONE / 8 (powder: true), ash ONE / 16 powder-owned and dissolved
	## in the water (false), gravel powder emptied by hand to 0 (false),
	## sand sediment ONE / 8 (OWNER_LIQUID: false), air ONE (gas: false);
	## then the first slot of an empty cell (no owner, no amount: false).
	## Break: read the owner alone (the dissolved and the emptied slots turn
	## true), drop the amount (the emptied slot) or the solvent (the
	## dissolved one), or read the amount alone (every filled slot).
	var w := CellWorld.new(2, 2)
	var c := w.idx(0, 0)
	var base := c * CellWorld.SLOTS
	var water := w.add_portion(c, H.WATER, ONE / 4, CellWorld.OWNER_LIQUID)
	w.add_portion(c, H.SAND, ONE / 8, CellWorld.OWNER_POWDER)
	w.add_portion(c, H.ASH, ONE / 16, CellWorld.OWNER_POWDER, water)
	var emptied := w.add_portion(c, H.GRAVEL, ONE / 8, CellWorld.OWNER_POWDER)
	w.amount[base + emptied] = 0
	w.add_portion(c, H.SAND, ONE / 8, CellWorld.OWNER_LIQUID)
	w.add_portion(c, H.AIR, ONE, CellWorld.OWNER_GAS)
	var got := []
	for s in range(CellWorld.SLOTS):
		got.append(w.is_powder(base + s))
	got.append(w.is_powder(w.idx(1, 1) * CellWorld.SLOTS))
	var want := [false, true, false, false, false, false, false]
	var msg := ("expected, for water, sand powder, a powder-owned solute, an emptied powder slot, sediment, gas "
		+ "and an empty cell's slot: %s; got %s (%d slots filled)") % [str(want), str(got), w.count[c]]
	return H.result("world_is_powder", got == want and w.count[c] == CellWorld.SLOTS, msg)
