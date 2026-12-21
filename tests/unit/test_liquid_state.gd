class_name TestLiquidState
extends RefCounted
## Unit tests for LiquidState and the twin's first stages (liquids design
## 2026-11-02, sections 4, 5, 6.1 and 6.2): the state's layout and its
## int32 guard (B1), the per-cell particle lists, the particle-to-grid
## scatter (the bilinear weights of B2, the two-word face accumulator at
## B3's bound, the two-word energy sum) and the normalise stage (the
## oriented face division of B5, the two fills, rho, inv_rho and the cell
## type). Every expected value is an integer derived by hand in its test's
## comment (exact T1), on grids of a few cells (design 9). Since ruling R23
## of 2026-11-09 stage 2 also sums each cell's amount per substance and
## stage 3 names the cell's dominant substance, the medium stage 13b
## measures buoyancy against; since ruling R24 the mass sum is stage 3b's
## (LiqMass), each particle loading its cell with its own density or, when
## it is the medium's substance or the layer it pushes toward supports it,
## the medium's, and stage 3c (LiqDensity) derives mass, rho, inv_rho and
## the type from it; since ruling R61 of 2026-11-10 a rising particle that
## is not gas is supported under a cell typed AIR as well (afloat), and
## weighs as its medium there. Since the settling design's amendment 1
## (2026-12-14, 5.1's S19) a cell's dominant substance is ranked among its
## liquid and sediment alone where it holds any, over a second amount sum
## of stage 2 (cell_sub_condensed); the tests normalise_gas_tying_liquid
## and after hold it on one fixture, _ranking_state. Since the same
## amendment's S21 (5.3) stage 2 also sums each cell's liquid at rest,
## rest_liquid, which S22 reads in a cell typed AIR (the pressure suite
## holds that): p2g_rest_liquid_quiet_edge and p2g_rest_liquid_kinds.
## Since the same amendment's S25 (5.5, with its calls C19, C21 and C23)
## a cell's liquid and sediment are weighed as slabs by substance, the
## densest lowest: stage 3b adds a gas particle's product to the mass
## words, as R24 has it, and a liquid or sediment particle's amount to
## its slab's entry of cell_slab_amount (its own substance's where the
## one predicate holds it, the leading substance's where nothing does:
## R24's test with its two outcomes exchanged), and stage 3c forms the
## slabs' density (LiqDensity.rho_liquid) and adds fill_liquid times it:
## the tests from density_one_substance_reads_its_density on.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const CAP := LiquidConstants.VEL_CAP_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
## The fixture of S19's tests (_ranking_state): the id of Oil, the ninth
## substance it adds, the grid's width and its first mixed cell, (1, 2).
const OIL := 9
const RANK_WIDTH := 12
const RANK_FIRST := 2 * RANK_WIDTH + 1


static func run_tests() -> Array:
	return [
		_test_state_layout_sizes(),
		_test_state_set_particle_rejects_wrap(),
		_test_state_motion_word_mask(),
		_test_state_credit_range(),
		_test_cell_lists_index_ordered(),
		_test_p2g_weights_exact(),
		_test_p2g_accumulator_32_at_cap(),
		_test_p2g_energy_two_words(),
		_test_normalise_face_division(),
		_test_normalise_two_fills_bubble(),
		_test_normalise_mass_exact_sum_range(),
		_test_normalise_dominant_substance(),
		_test_normalise_gas_tying_liquid_names_the_liquid(),
		_test_normalise_gas_passing_each_liquid(),
		_test_normalise_liquids_tie_under_gas_takes_lower_id(),
		_test_normalise_sediment_with_gas(),
		_test_normalise_gas_alone_as_in_force(),
		_test_normalise_empty_cell(),
		_test_normalise_condensed_sums_leave_sub_amount(),
		_test_p2g_rest_liquid_quiet_edge(),
		_test_p2g_rest_liquid_kinds(),
		_test_mass_support_rule_picks_the_slab(),
		_test_mass_afloat_lies_in_its_own_slab(),
		_test_density_one_substance_reads_its_density(),
		_test_density_mercury_under_water_by_eighths(),
		_test_density_three_slabs(),
		_test_rho_liquid_equal_slabs_either_order(),
		_test_rho_liquid_weights_sum_to_one_at_three_quanta(),
		_test_density_light_edge_two_slabs(),
		_test_mass_held_minority_lies_in_its_own_slab(),
		_test_mass_unheld_minority_joins_the_leader(),
		_test_mass_rising_minority_afloat(),
		_test_mass_gas_beside_two_slabs(),
		_test_mass_slab_bank_then_mass_words(),
		_test_density_dead_particles_lay_no_slab(),
		_test_density_one_quantum_slab(),
		_test_slab_order_density_falling_id_rising(),
		_test_derived_fields_rewritten_and_unhashed(),
	]


static func _all_sized(arrays: Array[PackedInt32Array], n: int) -> bool:
	## Whether every array has n entries.
	for a in arrays:
		if a.size() != n:
			return false
	return true


static func _failed(checks: Array[bool]) -> Array[int]:
	## The indices of the checks that are false.
	var failed: Array[int] = []
	for k in range(checks.size()):
		if not checks[k]:
			failed.append(k)
	return failed


static func _test_state_layout_sizes() -> Dictionary:
	## A 6x4 state (design 4): u holds (width + 1) * height = 7 * 4 = 28
	## faces and v width * (height + 1) = 6 * 5 = 30, each with its saved
	## copy and its three accumulators of the same size; cell_count is 24,
	## every per-cell array has 24 entries and cell_start 25; the escaped
	## sums hold cell_count * sub_cap = 24 * 9 = 216 (the fixture's nine
	## ids, the empty id 0 included); the substance table has 9 entries per
	## column, water's (id 4) density_q 1_048_576, viscosity_q 314_572 and
	## heat_capacity_q 1_048_576 and mercury's (id 8) 14_155_776, 157_286
	## and 34_603, the quanta of CellTestHelpers.make_props, and the order
	## of slabs (slab_order, amendment 1's S25) holds the 9 ids; no
	## particle, so particles and cell_particles are empty and live is 0;
	## the changed
	## flags are two zeros with flag 0; the two per-substance amount
	## scratches (ruling R23's over every kind, amendment 1's S19 over
	## liquid and sediment) and the slab bank (cell_slab_amount, amendment
	## 1's S25) hold cell_count * sub_cap entries like the escaped sums
	## and the dominant substance one per cell, as do the liquid at rest
	## and the pressure of a pressing AIR cell (rest_liquid
	## and p_air, amendment 1's S21 and S22); the boundary merge's eight
	## scratch arrays (plan Task 10) hold cell_count * sub_cap * MERGE_KINDS
	## = 24 * 9 * 3 = 648 entries each, merge_index(7, 4, 2) = (7 * 9 + 4) *
	## 3 + 2 = 203 among them; the wall border is the outer ring,
	## 24 - 4 * 2 = 16 cells at obstacle 1 (cell 0 among them) and the 4x2
	## interior at 0 (cell (1, 1) = 7 among them). The face indices follow
	## the layout: u_index(2, 1) = 1 * 7 + 2 = 9, the face left of cell
	## (2, 1), and v_index(2, 1) = 1 * 6 + 2 = 8, the face above it. Break:
	## size v as (width + 1) * height, stride u by width, or stride the
	## merge scratch by substance alone.
	var s := L.state(6, 4)
	var u_arrays: Array[PackedInt32Array] = [s.u, s.u_old, s.acc_u_lo, s.acc_u_hi, s.acc_u_w]
	var v_arrays: Array[PackedInt32Array] = [s.v, s.v_old, s.acc_v_lo, s.acc_v_hi, s.acc_v_w]
	var cell_arrays: Array[PackedInt32Array] = [s.cell_amount_liquid, s.cell_amount_all, s.cell_mass_lo,
		s.cell_mass_hi, s.cell_energy_lo, s.cell_energy_hi, s.cell_visc_lo, s.cell_visc_hi, s.cell_visc_w,
		s.fill_liquid, s.fill_all, s.mass, s.rho, s.inv_rho, s.type, s.obstacle, s.div, s.p, s.p_next, s.dominant,
		s.rest_liquid, s.p_air]
	var escaped_arrays: Array[PackedInt32Array] = [s.escaped_amount, s.escaped_energy_lo, s.escaped_energy_hi,
		s.cell_sub_amount, s.cell_sub_condensed, s.cell_slab_amount]
	var table_arrays: Array[PackedInt32Array] = [s.substance_density, s.substance_viscosity, s.substance_capacity, s.slab_order]
	var merge_arrays: Array[PackedInt32Array] = [s.merge_amount, s.merge_energy_lo, s.merge_energy_hi, s.merge_count,
		s.merge_solute_a, s.merge_solute_amt_a, s.merge_solute_b, s.merge_solute_amt_b]
	var expected: Array[int] = [6, 4, 24, 9, 28, 30, 25, 0, 0, 0, 2, 0, 0,
		1_048_576, 314_572, 1_048_576, 14_155_776, 157_286, 34_603, 16, 1, 0, 9, 8, 203]
	var got: Array[int] = [s.width, s.height, s.cell_count, s.sub_cap, s.u.size(), s.v.size(),
		s.cell_start.size(), s.cell_particles.size(), s.particles.size(), s.live, s.changed.size(),
		s.changed[0] + s.changed[1], s.flag,
		s.substance_density[H.WATER], s.substance_viscosity[H.WATER], s.substance_capacity[H.WATER],
		s.substance_density[H.MERCURY], s.substance_viscosity[H.MERCURY], s.substance_capacity[H.MERCURY],
		L.sum_of(s.obstacle), s.obstacle[0], s.obstacle[7], s.u_index(2, 1), s.v_index(2, 1), s.merge_index(7, 4, 2)]
	var sized := (_all_sized(u_arrays, 28) and _all_sized(v_arrays, 30) and _all_sized(cell_arrays, 24)
		and _all_sized(escaped_arrays, 216) and _all_sized(table_arrays, 9) and _all_sized(merge_arrays, 648))
	var ok := got == expected and sized
	var msg := "expected [width, height, cell_count, sub_cap, u, v, cell_start, cell_particles, particles, live, changed size, changed sum, flag, water's three quanta, mercury's three, obstacle sum, obstacle[0], obstacle[7], u_index(2, 1), v_index(2, 1), merge_index(7, 4, 2)] = %s with the 5 u, 5 v, 22 cell, 6 per-substance, 4 table and 8 merge arrays sized 28, 30, 24, 216, 9 and 648 (the 22 cell arrays count the mass sum's two words, the viscosity sum's three, the dominant substance, the liquid at rest and the pressing pressure; the per-substance arrays are the three escaped sums, the two amount scratches and the slab bank; the table arrays the three columns and the order of slabs); got %s, sized %s" % [
		str(expected), str(got), str(sized)]
	return H.result("state_layout_sizes", ok, msg)


static func _test_state_set_particle_rejects_wrap() -> Dictionary:
	## The guard of design B1. A PackedInt32Array keeps the low 32 bits of a
	## wider int and reads them back as another number: a raw store of 2^31
	## = 2_147_483_648 reads -2_147_483_648, the wrap the GPU would suffer
	## in silence. set_particle asserts LiquidState.fits_word before it
	## stores, and a failed assert cannot be caught, so the test checks the
	## predicate in its place: false for 2^31 and for -2^31 - 1, true for
	## the two extremes 2^31 - 1 and -2^31, which set_particle then stores
	## and particle reads back unchanged, as it does -1. append_particle
	## gives two particles the indices 0 and 1 (live 2, 32 words), their
	## words read back at the W_* offsets (the second's substance STEAM, 5,
	## kind gas, amount 77; the first's energy 1234, its solutes and carries
	## 0), and cell_of_particle of the first, at (2 * POS_ONE + 5, 3 *
	## POS_ONE + 7) on a 6x4 state, is 3 * 6 + 2 = 20, the shifts flooring
	## both positions; the second, at (POS_ONE, POS_ONE), is in cell 7.
	## Break: mask the value to 32 bits in set_particle instead of
	## asserting, or let fits_word accept 2^31.
	var raw := PackedInt32Array([0])
	raw[0] = 2_147_483_648
	var s := L.state(6, 4)
	var first := L.add(s, 2 * POS_ONE + 5, 3 * POS_ONE + 7, 10, -20, H.WATER, LIQUID, SPAWN, 1234)
	var second := L.add(s, POS_ONE, POS_ONE, 0, 0, H.STEAM, GAS, 77, 0)
	s.set_particle(0, LiquidConstants.W_VEL_X, 2_147_483_647)
	var top := s.particle(0, LiquidConstants.W_VEL_X)
	s.set_particle(0, LiquidConstants.W_VEL_X, -2_147_483_648)
	var bottom := s.particle(0, LiquidConstants.W_VEL_X)
	s.set_particle(0, LiquidConstants.W_VEL_Y, -1)
	var minus_one := s.particle(0, LiquidConstants.W_VEL_Y)
	var checks: Array[bool] = [
		raw[0] == -2_147_483_648,
		not LiquidState.fits_word(2_147_483_648),
		not LiquidState.fits_word(-2_147_483_649),
		LiquidState.fits_word(2_147_483_647),
		LiquidState.fits_word(-2_147_483_648),
		top == 2_147_483_647,
		bottom == -2_147_483_648,
		minus_one == -1,
		first == 0 and second == 1,
		s.live == 2 and s.particles.size() == 32,
		s.particle(1, LiquidConstants.W_SUBSTANCE) == H.STEAM,
		s.particle(1, LiquidConstants.W_KIND) == GAS,
		s.particle(1, LiquidConstants.W_AMOUNT) == 77,
		s.particle(0, LiquidConstants.W_ENERGY) == 1234,
		s.particle(0, LiquidConstants.W_SOLUTE_A) == 0 and s.particle(0, LiquidConstants.W_SOLUTE_AMT_B) == 0,
		s.particle(0, LiquidConstants.W_CARRY_X) == 0 and s.particle(0, LiquidConstants.W_CARRY_Y) == 0,
		s.cell_of_particle(0) == 20,
		s.cell_of_particle(1) == 7,
	]
	var failed := _failed(checks)
	var msg := "expected the %d checks to hold (the raw wrap, fits_word on 2^31, -2^31 - 1 and the two extremes, the round trips, the indices, the words, the cells); got failing check indices %s" % [
		checks.size(), str(failed)]
	return H.result("state_set_particle_rejects_wrap", failed.is_empty(), msg)


static func _test_state_motion_word_mask() -> Dictionary:
	## Ruling R18 of 2026-11-09 (amending R17; design 6.4), with the
	## settling design's sink credit (2026-11-23, 6.1 and 6.9): the changed
	## flag is a motion flag. set_particle sets changed[flag] when the
	## stored word differs and the word is one of the ten motion words, the
	## position (0, 1), the velocity (2, 3), the substance (4), the kind
	## (5), the amount (6), the carries (12, 13) and the sink credit (14,
	## W_SINK_CREDIT: it crosses substeps and feeds the settle stage, R18's
	## own test of a motion word); a differing energy (7), solute (8 to 11)
	## or reserved (15) word is stored and sets nothing, since energy and
	## solutes feed nothing in the motion, so the boundary's energy and
	## solute edits leave a resting pool asleep. One water particle on a
	## 4x4 state; for each of the sixteen offsets the flag is cleared, the
	## word set to a value it does not hold (its current value plus 1; the
	## credit 0 to 1, inside its range) and the flag read: [1, 1, 1, 1, 1,
	## 1, 1, 0, 0, 0, 0, 0, 1, 1, 1, 0], each word reading back the new
	## value; the mask LiquidState.MOTION_WORD_MASK is 0x307F | 1 << 14 =
	## 12_415 + 16_384 = 0x707F = 28_799. Break: set the flag on every
	## differing word (the energy reads 1), leave the amount out of the mask
	## (6 reads 0), or leave the credit out of it (14 reads 0, the mask
	## 12_415).
	var s := L.state(4, 4)
	L.add(s, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 1234)
	var flags: Array[int] = []
	var stored := true
	for word in range(LiquidConstants.PARTICLE_WORDS):
		s.changed[s.flag] = 0
		var value := s.particle(0, word) + 1
		s.set_particle(0, word, value)
		flags.append(s.changed[s.flag])
		stored = stored and s.particle(0, word) == value
	var expected: Array[int] = [1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 1, 1, 1, 0]
	var ok := flags == expected and stored and LiquidState.MOTION_WORD_MASK == 28_799 and 28_799 == 0x707F
	var msg := "expected the flag per word %s with every word stored and the mask 28799 (0x707F); got %s, stored %s, mask %d" % [
		str(expected), str(flags), str(stored), LiquidState.MOTION_WORD_MASK]
	return H.result("state_motion_word_mask", ok, msg)


static func _test_state_credit_range() -> Dictionary:
	## The sink credit's range (settling design 2026-11-23, 6.9 and N9;
	## ruling R174: one predicate, LiquidState.credit_in_range, which
	## set_particle asserts for word 14 as it asserts amount_in_range for
	## the amount): a credit is -POS_ONE to POS_ONE, both ends in, so
	## 65_536 and -65_536 are in, 0 is in, and 65_537 and -65_537, one past
	## each end, are out. A stored credit in the range is read back as
	## stored (the edges and 0 through set_particle on one water particle;
	## the assert's failing side stops a debug run and is not exercised
	## here, as amount_in_range's is not). Break: make the range
	## half-open (65_536 out), or check only the upper end (-65_537 in).
	var in_range: Array[bool] = [
		LiquidState.credit_in_range(FixedMath.POS_ONE), LiquidState.credit_in_range(-FixedMath.POS_ONE),
		LiquidState.credit_in_range(0),
		LiquidState.credit_in_range(65_536), LiquidState.credit_in_range(-65_536),
	]
	var out_of_range: Array[bool] = [
		LiquidState.credit_in_range(65_537), LiquidState.credit_in_range(-65_537),
	]
	var s := L.state(4, 4)
	L.add(s, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 1234)
	var read: Array[int] = []
	for value: int in [POS_ONE, -POS_ONE, 0]:
		s.set_particle(0, LiquidConstants.W_SINK_CREDIT, value)
		read.append(s.particle(0, LiquidConstants.W_SINK_CREDIT))
	var ok := (in_range == [true, true, true, true, true] and out_of_range == [false, false]
		and read == [65_536, -65_536, 0])
	var msg := "expected POS_ONE, -POS_ONE, 0, 65536 and -65536 in, 65537 and -65537 out, and the stored credits read back [65536, -65536, 0]; got in %s, out %s, read %s" % [
		str(in_range), str(out_of_range), str(read)]
	return H.result("state_credit_range", ok, msg)


static func _test_cell_lists_index_ordered() -> Dictionary:
	## LiqCellLists is a counting sort by cell with every run in ascending
	## particle-index order (design 5 and 13; exact P3). On a 4x4 state four
	## particles appended into cells 3, 1, 3, 1 (at (3 * POS_ONE + 100,
	## 100), (POS_ONE + 100, 100) and the same again, row 0) take the
	## indices 0 to 3, so cell 1 holds particles 1 and 3 and cell 3 holds 0
	## and 2: cell_start is [0, 0, 2, 2, 4, 4, ...] over its 17 entries, so
	## cell_start[1] = 0 and cell_start[2] = 2 bound cell 1's run,
	## cell_start[3] = 2 and cell_start[4] = 4 bound cell 3's, and the last
	## entry, cell_start[16], is live, 4; cell_particles is [1, 3, 0, 2]. A
	## second run gives the same lists (a pure function of the positions),
	## and a state without particles gives cell_start all 0 and an empty
	## cell_particles. Break: scatter the indices in descending order (runs
	## [3, 1] and [2, 0]), or start every cell's cursor at 0.
	var s := L.state(4, 4)
	L.add(s, 3 * POS_ONE + 100, 100, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	L.add(s, POS_ONE + 100, 100, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	L.add(s, 3 * POS_ONE + 100, 100, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	L.add(s, POS_ONE + 100, 100, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	LiqCellLists.run(s)
	var starts := PackedInt32Array([s.cell_start[0], s.cell_start[1], s.cell_start[2], s.cell_start[3], s.cell_start[4], s.cell_start[16]])
	var lists := s.cell_particles.duplicate()
	LiqCellLists.run(s)
	var starts_again := PackedInt32Array([s.cell_start[0], s.cell_start[1], s.cell_start[2], s.cell_start[3], s.cell_start[4], s.cell_start[16]])
	var empty := L.state(4, 4)
	LiqCellLists.run(empty)
	var ok := (starts == PackedInt32Array([0, 0, 2, 2, 4, 4]) and lists == PackedInt32Array([1, 3, 0, 2])
		and s.cell_start.size() == 17 and starts_again == starts and s.cell_particles == lists
		and L.sum_of(empty.cell_start) == 0 and empty.cell_particles.size() == 0)
	var msg := "expected cell_start[0, 1, 2, 3, 4, 16] = [0, 0, 2, 2, 4, 4] over 17 entries, cell_particles [1, 3, 0, 2], the same after a second run, and an empty state's lists all 0; got %s (size %d), %s, again %s and %s, empty sum %d with %d particles" % [
		str(starts), s.cell_start.size(), str(lists), str(starts_again), str(s.cell_particles), L.sum_of(empty.cell_start), empty.cell_particles.size()]
	return H.result("cell_lists_index_ordered", ok, msg)


static func _test_p2g_weights_exact() -> Dictionary:
	## One water particle at (1 * POS_ONE + 16_384, 1 * POS_ONE + 49_152) =
	## (81_920, 114_688), vx 1000, vy 0, amount SPAWN_AMOUNT_Q, energy
	## 12_345, on a 4x4 state (design 6.2, B2). The u lattice is staggered
	## half a cell down: the face u(x, y), left of cell (x, y), sits at
	## (x * POS_ONE, y * POS_ONE + 32_768), so the particle's u sample is
	## (81_920, 114_688 - 32_768 = 81_920): x0 = 1 with fx = 16_384, y0 = 1
	## with fy = 16_384, and the four faces are u(1, 1) at (65_536, 98_304),
	## u(2, 1), u(1, 2) and u(2, 2), the first a quarter cell away in each
	## axis. The weights are the products of the complementary fractions
	## shifted by WEIGHT_SHIFT: u(1, 1) = (65_536 - 16_384) * (65_536 -
	## 16_384) >> 16 = 49_152 * 49_152 >> 16 = 36_864; u(2, 1) = 16_384 *
	## 49_152 >> 16 = 12_288; u(1, 2) = 49_152 * 16_384 >> 16 = 12_288;
	## u(2, 2) = 16_384 * 16_384 >> 16 = 4096; sum 65_536 = WEIGHT_ONE (the
	## plan's four values, placed by the geometry: with the half-cell offset
	## forgotten u(1, 2) would take 36_864). The v lattice is staggered half
	## a cell right, v(x, y) above cell (x, y) at (x * POS_ONE + 32_768, y *
	## POS_ONE), so the v sample is (81_920 - 32_768 = 49_152, 114_688): x0
	## = 0 with fx = 49_152, y0 = 1 with fy = 49_152, and v(0, 1), v(1, 1),
	## v(0, 2), v(1, 2) take 16_384 * 16_384 >> 16 = 4096, 49_152 * 16_384
	## >> 16 = 12_288, 12_288 and 49_152 * 49_152 >> 16 = 36_864. The face
	## indices on a 4-wide grid: u(x, y) = y * 5 + x, so 6, 7, 11, 12; v(x,
	## y) = y * 4 + x, so 4, 5, 8, 9. Each u accumulator holds vel * w =
	## 1000 * w as two words with hi 0: 36_864_000, 12_288_000, 12_288_000,
	## 4_096_000; the v accumulators hold 0 (vy 0) under the same weights;
	## the sums over every face are 65_536 of weight on each lattice and
	## 65_536_000 of u product. The cell (1, 1) = 5 takes amount 131_072 to
	## both sums (a liquid particle), energy 12_345 in the low
	## word, 0 in the high, and the viscosity sum (ruling R6 of 2026-11-02:
	## the KIND_LIQUID particles alone) 131_072 * 314_572 = 41_231_581_184
	## = 9 * 2^32 + 2_576_875_520 as the words (9, 2_576_875_520), the low
	## word's pattern past 2^31 reading back as -1_718_091_776, over a
	## liquid amount cell_visc_w of 131_072; the sums over every cell equal
	## these. The mass words stay 0 through stage 2 since ruling R24 (the
	## mass sum is stage 3b's) and, for a liquid, through stage 3b since
	## S25 of the settling design's amendment 1 (2026-12-14, 5.5 and its
	## call C23): stage 3b adds the water particle's amount to its slab's
	## entry, cell_slab_amount[5 * 9 + 4 = 49] = 131_072 (the bank's only
	## entry), and its product to no word; stage 3c reads the one slab at
	## water's density_q and adds fill_liquid times it, 131_072 *
	## 1_048_576 = 137_438_953_472 = 32 * 2^32, the words (32, 0) (water's
	## density_q is 2^20; ruling R11 of 2026-11-02: the exact sum, which
	## stage 3c shifts once to the mass 131_072), and the sums over every
	## cell the same. LiqClear runs first on a state with a dirty
	## accumulator word, two dirty cell sums, the flag set and an escaped
	## sum of 7: the first four are zeroed, which the sums above show, and
	## the escaped sum stays, since it accumulates over the tick (design
	## 7.2, ruling R9), until clear_escaped zeroes it. Break: drop the
	## half-cell offset of the staggered axis, floor the fractions before
	## multiplying, leave a viscosity word out of LiqClear (the cell_visc_w
	## total would read 99 more), sum the mass in stage 2 still (the words
	## read (32, 0) before stage 3b), add a liquid's product in stage 3b
	## still (they read (32, 0) before stage 3c and (64, 0) after it), or
	## clear the escaped sums in LiqClear.
	var s := L.state(4, 4)
	L.add(s, POS_ONE + 16_384, POS_ONE + 49_152, 1000, 0, H.WATER, LIQUID, SPAWN, 12_345)
	s.acc_u_w[3] = 99
	s.cell_mass_lo[2] = 99
	s.cell_visc_w[2] = 99
	s.changed[s.flag] = 1
	s.escaped_amount[3] = 7
	LiqClear.run(s)
	var escaped_kept := s.escaped_amount[3]
	var flag_cleared := s.changed[s.flag]
	LiqCellLists.run(s)
	LiqP2g.run(s)
	var got: Array[int] = [s.acc_u_w[6], s.acc_u_w[7], s.acc_u_w[11], s.acc_u_w[12], L.sum_of(s.acc_u_w),
		s.acc_u_lo[6], s.acc_u_lo[7], s.acc_u_lo[11], s.acc_u_lo[12], L.sum_of(s.acc_u_lo), L.sum_of(s.acc_u_hi),
		s.acc_v_w[4], s.acc_v_w[5], s.acc_v_w[8], s.acc_v_w[9], L.sum_of(s.acc_v_w), L.sum_of(s.acc_v_lo), L.sum_of(s.acc_v_hi),
		s.cell_amount_all[5], s.cell_amount_liquid[5], s.cell_mass_hi[5], s.cell_mass_lo[5], s.cell_energy_lo[5], s.cell_energy_hi[5],
		s.cell_visc_hi[5], s.cell_visc_lo[5], s.cell_visc_w[5],
		L.sum_of(s.cell_amount_all), L.sum_of(s.cell_amount_liquid), L.sum_of(s.cell_mass_hi), L.sum_of(s.cell_mass_lo), L.sum_of(s.cell_energy_lo), L.sum_of(s.cell_energy_hi),
		L.sum_of(s.cell_visc_hi), L.sum_of(s.cell_visc_lo), L.sum_of(s.cell_visc_w),
		escaped_kept, flag_cleared]
	LiqNormalise.run(s)
	LiqMass.run(s)
	got.append_array([s.cell_mass_hi[5], s.cell_mass_lo[5], L.sum_of(s.cell_mass_hi), L.sum_of(s.cell_mass_lo),
		s.cell_slab_amount[49], L.sum_of(s.cell_slab_amount)])
	LiqDensity.run(s)
	got.append_array([s.cell_mass_hi[5], s.cell_mass_lo[5], L.sum_of(s.cell_mass_hi), L.sum_of(s.cell_mass_lo)])
	var expected: Array[int] = [36_864, 12_288, 12_288, 4096, 65_536,
		36_864_000, 12_288_000, 12_288_000, 4_096_000, 65_536_000, 0,
		4096, 12_288, 12_288, 36_864, 65_536, 0, 0,
		131_072, 131_072, 0, 0, 12_345, 0, 9, -1_718_091_776, 131_072,
		131_072, 131_072, 0, 0, 12_345, 0, 9, -1_718_091_776, 131_072,
		7, 0,
		0, 0, 0, 0, 131_072, 131_072,
		32, 0, 32, 0]
	s.clear_escaped()
	var ok := got == expected and s.escaped_amount[3] == 0
	var msg := "expected [u weights 6, 7, 11, 12 and their sum, u products and their sums, v weights 4, 5, 8, 9 and the sums, cell 5's nine sum words, the nine cell totals, the kept escaped sum, the cleared flag; after stage 3b cell 5's mass words, their totals, the slab bank's entry 49 and its total; after stage 3c cell 5's mass words and their totals] = %s and the escaped sum 0 after clear_escaped; got %s and %d" % [
		str(expected), str(got), s.escaped_amount[3]]
	return H.result("p2g_weights_exact", ok, msg)


static func _test_p2g_accumulator_32_at_cap() -> Dictionary:
	## Design B3, exact T3, risk 5 of design 10: 32 particles at vx =
	## VEL_CAP_Q = 655_360 placed exactly on one u face, so that face takes
	## the full weight from each. On a 6x6 state the face u(2, 2), index
	## 2 * 7 + 2 = 16, sits at (2 * POS_ONE, 2 * POS_ONE + 32_768) =
	## (131_072, 163_840); a particle there has the u sample (131_072,
	## 131_072), x0 = 2, y0 = 2, both fractions 0, so u(2, 2) takes (65_536
	## * 65_536) >> 16 = 65_536 and the other three faces 0. Each adds
	## vel * w = 655_360 * 65_536 = 42_949_672_960 = 10 * 2^32, the words
	## (10, 0); 32 of them sum to 1_374_389_534_720 = 320 * 2^32, past 2^31,
	## so the face's words are from_i64(1_374_389_534_720) = (320, 0), hi
	## 320 and lo 0, and to_i64 reads the sum back; the weight sum is 32 *
	## 65_536 = 2_097_152, the whole weight of the lattice. The same 32 at
	## -655_360 give (-320, 0), the mirror. Thirty-two at -600_000 carry
	## across the words with negative terms (the plan's Review Focus 5):
	## each product -600_000 * 65_536 = -39_321_600_000 is -10 * 2^32 +
	## 3_628_072_960, the words (-10, 3_628_072_960), whose low words sum to
	## 116_098_334_720 = 27 * 2^32 + 134_217_728, so 27 carries lift the
	## high word from -320 to -293 and the face reads (-293, 134_217_728) =
	## from_i64(-1_258_291_200_000). The v sample of the position, (131_072
	## - 32_768, 163_840) = (98_304, 163_840), has x0 = 1, y0 = 2 and both
	## fractions 32_768, so v(1, 2), v(2, 2), v(1, 3), v(2, 3) (indices 13,
	## 14, 19, 20 on a 6-wide grid) take (32_768 * 32_768) >> 16 = 16_384
	## each per particle, 524_288 after 32, their products 0 (vy 0); cell
	## (2, 2) = 14 holds 32 * 131_072 = 4_194_304 of amount, a tick's
	## overfill that fits a word. Break: hold the accumulator in one 32-bit
	## word (it wraps at 2^31), or add the product's words without the
	## carry.
	var s := L.state(6, 6)
	var m := L.state(6, 6)
	var c := L.state(6, 6)
	for _k in range(32):
		L.add(s, 2 * POS_ONE, 2 * POS_ONE + HALF, CAP, 0, H.WATER, LIQUID, SPAWN, 0)
		L.add(m, 2 * POS_ONE, 2 * POS_ONE + HALF, -CAP, 0, H.WATER, LIQUID, SPAWN, 0)
		L.add(c, 2 * POS_ONE, 2 * POS_ONE + HALF, -600_000, 0, H.WATER, LIQUID, SPAWN, 0)
	LiqClear.run(s)
	LiqP2g.run(s)
	LiqClear.run(m)
	LiqP2g.run(m)
	LiqClear.run(c)
	LiqP2g.run(c)
	var words := PackedInt32Array([s.acc_u_hi[16], s.acc_u_lo[16]])
	var mirror := PackedInt32Array([m.acc_u_hi[16], m.acc_u_lo[16]])
	var carried := PackedInt32Array([c.acc_u_hi[16], c.acc_u_lo[16]])
	var checks: Array[bool] = [
		words == LiquidMath.from_i64(1_374_389_534_720),
		words == PackedInt32Array([320, 0]),
		LiquidMath.to_i64(words[0], words[1]) == 1_374_389_534_720,
		mirror == PackedInt32Array([-320, 0]),
		carried == LiquidMath.from_i64(-1_258_291_200_000),
		carried == PackedInt32Array([-293, 134_217_728]),
		LiquidMath.to_i64(carried[0], carried[1]) == -1_258_291_200_000,
		s.acc_u_w[16] == 2_097_152 and L.sum_of(s.acc_u_w) == 2_097_152,
		s.acc_v_w[13] == 524_288 and s.acc_v_w[14] == 524_288 and s.acc_v_w[19] == 524_288 and s.acc_v_w[20] == 524_288,
		L.sum_of(s.acc_v_lo) == 0 and L.sum_of(s.acc_v_hi) == 0,
		s.cell_amount_all[14] == 4_194_304,
	]
	var failed := _failed(checks)
	var msg := "expected face 16's words (320, 0) = from_i64(1_374_389_534_720) reading back, the mirror (-320, 0), the carried (-293, 134_217_728) = from_i64(-1_258_291_200_000) reading back, weight 2_097_152 on that face alone, 524_288 on the four v faces with 0 products, and 4_194_304 of amount in cell 14; got words %s, mirror %s, carried %s, failing check indices %s" % [
		str(words), str(mirror), str(carried), str(failed)]
	return H.result("p2g_accumulator_32_at_cap", failed.is_empty(), msg)


static func _test_p2g_energy_two_words() -> Dictionary:
	## Design B3: the per-cell energy sum is two words, since a cell's
	## energy may pass 2^32 for a tick of overfill (exact 4.4's ceiling is
	## per cell, and a cell holds more than a cell of matter for a tick).
	## Sixteen water particles of energy 2^28 = 268_435_456 at (98_304,
	## 98_304), cell (1, 1) = 5 of a 4x4 state, sum to 16 * 2^28 = 2^32 =
	## 4_294_967_296: the low word 0 and the high word 1 (after fifteen the
	## low word's pattern is 15 * 2^28 = 4_026_531_840, which the
	## PackedInt32Array reads back as -268_435_456 and add64 accepts as the
	## same word); a seventeenth with energy 1 makes the words (1, 1),
	## to_i64 of them 4_294_967_297. The amount sum is 17 * 131_072 =
	## 2_228_224, two cells and an eighth, which fits a word as the
	## overfill of B3 allows. Break: keep the energy in one word (2^32 wraps
	## to 0 with no high word), or add the high words without the carry.
	var s := L.state(4, 4)
	for _k in range(16):
		L.add(s, 98_304, 98_304, 0, 0, H.WATER, LIQUID, SPAWN, 268_435_456)
	LiqClear.run(s)
	LiqP2g.run(s)
	var sixteen := PackedInt32Array([s.cell_energy_hi[5], s.cell_energy_lo[5]])
	L.add(s, 98_304, 98_304, 0, 0, H.WATER, LIQUID, SPAWN, 1)
	LiqClear.run(s)
	LiqP2g.run(s)
	var seventeen := PackedInt32Array([s.cell_energy_hi[5], s.cell_energy_lo[5]])
	var joined := LiquidMath.to_i64(seventeen[0], seventeen[1])
	var ok := (sixteen == PackedInt32Array([1, 0]) and seventeen == PackedInt32Array([1, 1])
		and joined == 4_294_967_297 and s.cell_amount_all[5] == 2_228_224)
	var msg := "expected cell 5's energy words (1, 0) after sixteen particles of 2^28 and (1, 1) after a seventeenth of 1, joining to 4_294_967_297, with amount 2_228_224; got %s, %s, %d, %d" % [
		str(sixteen), str(seventeen), joined, s.cell_amount_all[5]]
	return H.result("p2g_energy_two_words", ok, msg)


static func _test_normalise_face_division() -> Dictionary:
	## Stage 3's face rule (design 6.1 stage 3, B5): velocity = Σ vel * w /
	## Σ w, the two-word sum divided by orientation (div_oriented64: the
	## magnitude divided, the sign restored), 0 where Σ w is 0, every face
	## written. Three 4x4 states. (a) p2g_weights_exact's particle, vx 1000
	## split 36_864 : 12_288 : 12_288 : 4096 over u(1, 1), u(2, 1), u(1, 2),
	## u(2, 2), the indices 6, 7, 11, 12: each face reads 1000 * w / w =
	## 1000 exactly, every other u face and every v face 0, among them
	## u(3, 1) = 8, set to 777 beforehand as a stale value, which the stage
	## overwrites with 0 since its weight is 0. (b) a particle exactly on
	## the face u(2, 1) = 7, at (2 * POS_ONE, POS_ONE + 32_768): the u sample
	## (131_072, 65_536) has both fractions 0, so the face takes the full
	## weight 65_536 and reads 1000 for vx 1000; another on u(2, 2) = 12,
	## at (2 * POS_ONE, 2 * POS_ONE + 32_768), with vx -1000 reads -1000,
	## the mirror. (c) two particles on u(2, 1) at vx 1000 and 1001: the
	## sum 2001 * 65_536 = 131_137_536 over the weight sum 131_072 is
	## 1000.5, floor 1000; two on u(2, 2) at -1000 and -1001: the magnitude
	## floors the same way and the sign is restored, -1000, where a floor of
	## the negative sum would give -1001. Break: floor the sum (a shift, or
	## FixedMath.div_floor), or leave a face with no weight as it was.
	var a := L.state(4, 4)
	L.add(a, POS_ONE + 16_384, POS_ONE + 49_152, 1000, 0, H.WATER, LIQUID, SPAWN, 0)
	a.u[8] = 777
	LiqClear.run(a)
	LiqP2g.run(a)
	LiqNormalise.run(a)
	var b := L.state(4, 4)
	L.add(b, 2 * POS_ONE, POS_ONE + HALF, 1000, 0, H.WATER, LIQUID, SPAWN, 0)
	L.add(b, 2 * POS_ONE, 2 * POS_ONE + HALF, -1000, 0, H.WATER, LIQUID, SPAWN, 0)
	LiqClear.run(b)
	LiqP2g.run(b)
	LiqNormalise.run(b)
	var c := L.state(4, 4)
	L.add(c, 2 * POS_ONE, POS_ONE + HALF, 1000, 0, H.WATER, LIQUID, SPAWN, 0)
	L.add(c, 2 * POS_ONE, POS_ONE + HALF, 1001, 0, H.WATER, LIQUID, SPAWN, 0)
	L.add(c, 2 * POS_ONE, 2 * POS_ONE + HALF, -1000, 0, H.WATER, LIQUID, SPAWN, 0)
	L.add(c, 2 * POS_ONE, 2 * POS_ONE + HALF, -1001, 0, H.WATER, LIQUID, SPAWN, 0)
	LiqClear.run(c)
	LiqP2g.run(c)
	LiqNormalise.run(c)
	var got: Array[int] = [a.u[6], a.u[7], a.u[11], a.u[12], L.sum_of(a.u), a.u[8], L.sum_of(a.v),
		b.u[7], b.u[12], L.sum_of(b.u), b.acc_u_w[7],
		c.u[7], c.u[12], L.sum_of(c.u), c.acc_u_w[7]]
	var expected: Array[int] = [1000, 1000, 1000, 1000, 4000, 0, 0,
		1000, -1000, 0, 65_536,
		1000, -1000, 0, 131_072]
	var ok := got == expected
	var msg := "expected [(a) u at 6, 7, 11, 12, the u sum, the stale face 8, the v sum; (b) u at 7 and 12, the u sum, face 7's weight; (c) u at 7 and 12, the u sum, face 7's weight] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("normalise_face_division", ok, msg)


static func _test_normalise_two_fills_bubble() -> Dictionary:
	## Design question 2 (section 14) and the cell rules of stages 3, 3b
	## and 3c (6.1, 4, B4) on a 5x5 state, every particle at its cell's
	## centre. Cell A, (1, 2) = 11, under the empty cell (1, 1): 7 water
	## particles of SPAWN_AMOUNT_Q and one steam bubble (KIND_GAS) of the
	## same: fill_liquid = 7 * 131_072 = 917_504 (the bubble excluded),
	## fill_all = 8 * 131_072 = 1_048_576 (included); the bubble is a
	## minority the layer above does not support (that cell is empty, not
	## full, so its push is not carried, ruling R24; and a gas particle is
	## never afloat under an AIR cell, ruling R61), so stage 3b loads the
	## cell with its own density: mass = (7 * 131_072 * 1_048_576 + 131_072
	## * 629) >> 20 =
	## (962_072_674_304 + 82_444_288) >> 20 = 962_155_118_592 >> 20 =
	## 917_582 (917_582.6 floors: the exact sum of ruling R11 shifted once
	## by stage 3c, its words (224, 82_444_288), 224 * 2^32 the water part
	## exactly and the bubble's 82_444_288 under 2^32; per-particle floors
	## would give the same here, 917_504 + 78), rho = mul_div(917_582,
	## FRAC_ONE, 1_048_576) = 917_582, under water's 1_048_576, so the
	## projection lifts the bubble; inv_rho = 2^36 / 917_582 = 74_891
	## (917_582 * 74_891 = 68_718_633_562, 843_174 under 2^36); type
	## TYPE_FLUID since 1_048_576 >= FLUID_FILL_Q = 524_288; its viscosity
	## sum (ruling R6 of 2026-11-02: the KIND_LIQUID particles alone) is 7
	## * 131_072 * 314_572 = 288_621_068_288, the words (67, 858_259_456)
	## (67 * 2^32 = 287_762_808_832), over a liquid amount cell_visc_w of
	## 917_504, the bubble adding to neither (1_048_576 with it). Cell B, (3, 1)
	## = 8: 3 water particles, fill_liquid = fill_all = 393_216, mass
	## 393_216, rho = 393_216 * 2^20 / 393_216 = 1_048_576, inv_rho = 2^36 /
	## 2^20 = 65_536, type TYPE_AIR (393_216 < 524_288). Cell E, (2, 1) = 7:
	## 3 water and one sand sediment (KIND_SEDIMENT) of SPAWN_AMOUNT_Q:
	## sediment counts in both fills, 524_288 each, exactly FLUID_FILL_Q, so
	## TYPE_FLUID; the grain is a minority over the empty cell D, which
	## nothing holds, so it lies in the slab of the cell's leading
	## substance, the water it is passing through (S25 of the settling
	## design's amendment 1, 2026-12-14, 5.5: R24's test with its two
	## outcomes exchanged; mass_unheld_minority_joins_the_leader): one slab
	## of 524_288 q at water's density_q, mass = (524_288 * 1_048_576) >>
	## 20 = 524_288, rho = 524_288 * 2^20 / 524_288 = 1_048_576, inv_rho =
	## 2^36 / 2^20 = 65_536 (under R24 the grain's own density counted:
	## mass 393_216 + 327_680 = 720_896, rho 1_441_792, inv_rho 47_662);
	## its viscosity sum is the water's alone, 3 *
	## 131_072 * 314_572 = 123_694_743_552, the words (28, 3_435_659_264)
	## (28 * 2^32 = 120_259_084_288; the low word's pattern reads back as
	## -859_308_032), over cell_visc_w 393_216, the grain excluded (524_288
	## with it; sand's viscosity_q is 0 in the fixture, so the weight alone
	## tells). Cell C, (0, 2) = 10, on the wall ring: 8 water
	## particles make fill_all 1_048_576, yet type TYPE_WALL, the obstacle
	## ruling first. Cell D, (2, 2) = 12, empty: every field 0 and type
	## TYPE_AIR (rho 0 where fill_all is 0, inv_rho 0 where rho is 0). Break:
	## count the bubble in fill_liquid, type a wall cell by its fill, test
	## fill_all > FLUID_FILL_Q instead of >=, count the bubble or the grain
	## in cell_visc_w (1_048_576 and 524_288), load the bubble with the
	## medium's density (cell A reads 1_048_576), or weigh the falling
	## grain as itself (cell E reads mass 720_896, rho 1_441_792).
	var s := L.state(5, 5)
	for _k in range(7):
		L.add(s, POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	L.add(s, POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.STEAM, GAS, SPAWN, 0)
	for _k in range(3):
		L.add(s, 3 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	for _k in range(3):
		L.add(s, 2 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	L.add(s, 2 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.SAND, SEDIMENT, SPAWN, 0)
	for _k in range(8):
		L.add(s, HALF, 2 * POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)
	LiqMass.run(s)
	LiqDensity.run(s)
	var got: Array[int] = [
		s.fill_liquid[11], s.fill_all[11], s.mass[11], s.rho[11], s.inv_rho[11], s.type[11],
		s.cell_mass_hi[11], s.cell_mass_lo[11], s.cell_visc_hi[11], s.cell_visc_lo[11], s.cell_visc_w[11],
		s.fill_liquid[8], s.fill_all[8], s.mass[8], s.rho[8], s.inv_rho[8], s.type[8],
		s.fill_liquid[7], s.fill_all[7], s.mass[7], s.rho[7], s.inv_rho[7], s.type[7],
		s.cell_visc_hi[7], s.cell_visc_lo[7], s.cell_visc_w[7],
		s.fill_all[10], s.type[10],
		s.fill_liquid[12], s.fill_all[12], s.mass[12], s.rho[12], s.inv_rho[12], s.type[12],
	]
	var expected: Array[int] = [
		917_504, 1_048_576, 917_582, 917_582, 74_891, LiquidConstants.TYPE_FLUID,
		224, 82_444_288, 67, 858_259_456, 917_504,
		393_216, 393_216, 393_216, 1_048_576, 65_536, LiquidConstants.TYPE_AIR,
		524_288, 524_288, 524_288, 1_048_576, 65_536, LiquidConstants.TYPE_FLUID,
		28, -859_308_032, 393_216,
		1_048_576, LiquidConstants.TYPE_WALL,
		0, 0, 0, 0, 0, LiquidConstants.TYPE_AIR,
	]
	var ok := got == expected
	var msg := "expected [cell A's fill_liquid, fill_all, mass, rho, inv_rho, type, its mass sum's two words and its viscosity sum's two words and weight; cell B's six; cell E's six and its viscosity words and weight; the wall cell's fill_all and type; the empty cell's six] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("normalise_two_fills_bubble", ok, msg)


static func _test_normalise_mass_exact_sum_range() -> Dictionary:
	## Ruling R11 of 2026-11-02 as a range test (design 4, B1, B4; exact
	## T3): the per-cell mass is the exact two-word sum of amount *
	## density_q over the cell's particles (each at its own density: both
	## cells are of one substance, their medium's), shifted down by 20
	## once per cell in stage 3c, so a cell of tiny particles keeps its density and
	## inv_rho = 2^36 / rho fits a word. A 5x3 state. Cell A, (1, 1) = 6: 34
	## steam bubbles (KIND_GAS, density_q 629) at its centre, 33 of amount
	## 1600 and one of 2000, fill_all = 33 * 1600 + 2000 = 54_800.
	## Per-particle floors (the chain before the ruling, CellWorld.mass_of's
	## per particle) would give (1600 * 629) >> 20 = 1_006_400 >> 20 = 0 for
	## each of the 33 and (2000 * 629) >> 20 = 1_258_000 >> 20 = 1 for the
	## last: mass 1, rho = 2^20 / 54_800 = 19, inv_rho = 2^36 / 19 =
	## 3_616_814_565, past 2^31, where the twin's store fires and the GPU's
	## word wraps. The exact sum is 54_800 * 629 = 34_469_200, the words
	## (0, 34_469_200); mass = 34_469_200 >> 20 = 32 (32 * 1_048_576 =
	## 33_554_432, remainder 914_768); rho = (32 << 20) / 54_800 =
	## 33_554_432 / 54_800 = 612 (54_800 * 612 = 33_537_600, remainder
	## 16_832); inv_rho = 2^36 / 612 = 112_286_726 (612 * 112_286_726 =
	## 68_719_476_312, remainder 424), under 2^31; type TYPE_AIR (54_800 <
	## FLUID_FILL_Q). The bound behind it: with m the shifted sum at least
	## 1 and d the amount-weighted mean density_q, the sum is under (m + 1)
	## * 2^20, so fill_all is under (m + 1) * 2^20 / d and rho = (m << 20)
	## / fill_all is at least floor(m * d / (m + 1)), at the least d / 2
	## (314 for steam, inv_rho at most 218_851_836); a FLUID cell (fill_all
	## >= 2^19) keeps rho >= d - 2 and a full cell d - 1, the lightest
	## substance's density_q less one of the ruling. Cell B, (3, 1) = 8: 3
	## mercury particles (KIND_LIQUID, density_q 14_155_776) of amount
	## 1_000_000: the sum 3_000_000 * 14_155_776 = 42_467_328_000_000 =
	## 9887 * 2^32 + 2_986_344_448, the words (9887, 2_986_344_448), the
	## low word's pattern past 2^31, which the PackedInt32Array reads back
	## as -1_308_622_848 and to_i64 joins with the high word to the sum;
	## mass = 42_467_328_000_000 >> 20 = 40_500_000 (3_000_000 * 13.5
	## exactly), rho = 40_500_000 * 2^20 / 3_000_000 = 14_155_776,
	## mercury's density_q, inv_rho 2^36 / 14_155_776 = 4854, type
	## TYPE_FLUID (3_000_000 >= 524_288). Break: floor each particle's
	## product before summing (cell A's mass 1, rho 19, the store's
	## assert), or sum into one word (cell B's sum wraps at 2^31).
	var s := L.state(5, 3)
	for _k in range(33):
		L.add(s, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.STEAM, GAS, 1600, 0)
	L.add(s, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.STEAM, GAS, 2000, 0)
	for _k in range(3):
		L.add(s, 3 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.MERCURY, LIQUID, 1_000_000, 0)
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)
	LiqMass.run(s)
	LiqDensity.run(s)
	var got: Array[int] = [
		s.cell_mass_hi[6], s.cell_mass_lo[6], s.mass[6], s.fill_all[6], s.rho[6], s.inv_rho[6], s.type[6],
		s.cell_mass_hi[8], s.cell_mass_lo[8], LiquidMath.to_i64(s.cell_mass_hi[8], s.cell_mass_lo[8]),
		s.mass[8], s.fill_all[8], s.rho[8], s.inv_rho[8], s.type[8],
	]
	var expected: Array[int] = [
		0, 34_469_200, 32, 54_800, 612, 112_286_726, LiquidConstants.TYPE_AIR,
		9887, -1_308_622_848, 42_467_328_000_000,
		40_500_000, 3_000_000, 14_155_776, 4854, LiquidConstants.TYPE_FLUID,
	]
	var fits := s.inv_rho[6] < (1 << 31) and s.inv_rho[6] > 0
	var ok := got == expected and fits
	var msg := "expected [cell A's mass words, mass, fill_all, rho, inv_rho, type; cell B's mass words, their to_i64, mass, fill_all, rho, inv_rho, type] = %s with cell A's inv_rho under 2^31; got %s, fits %s" % [
		str(expected), str(got), str(fits)]
	return H.result("normalise_mass_exact_sum_range", ok, msg)


static func _test_normalise_dominant_substance() -> Dictionary:
	## Ruling R23 of 2026-11-09 (design 6.6 as amended): stage 2 sums every
	## live particle's amount, of every kind, into cell_sub_amount[cell *
	## sub_cap + substance] (the scratch the boundary's merge scatter reads
	## too), stage 1 zeroes it, and stage 3 sets dominant[cell] to the
	## substance id with the largest sum, the lower id on a tie (P3), 0 for
	## a cell with no amount: the medium stage 13b measures buoyancy
	## against. Since S19 of the settling design's amendment 1 (2026-12-14,
	## 5.1) the sums ranked are those of the liquid and the sediment alone
	## where the cell holds any, so cell D below, which read STEAM by R23's
	## ranking over every kind, reads SAND. A 5x5 state (sub_cap 9),
	## every particle at its cell's centre, stages 1 to 3. Cell A = (1,
	## 1) = 6: seven waters and a steam
	## bubble of SPAWN_AMOUNT_Q: cell_sub_amount[6 * 9 + 4 = 58] = 917_504
	## and [6 * 9 + 5 = 59] = 131_072, dominant WATER (4). Cell B = (2, 1) =
	## 7: four waters and four mercury particles, 524_288 each at [67] and
	## [71]: a tie, the lower id, WATER. Cell C = (1, 2) = 11: empty, every
	## entry 0 ([11 * 9 + 4 = 103] among them), dominant 0. Cell D = (2, 2)
	## = 12: three sand grains (KIND_SEDIMENT, id 2) and five steam bubbles
	## of SPAWN_AMOUNT_Q: [110] = 393_216 and [113] = 655_360, every kind
	## summed; dominant SAND (2), the one condensed substance, though the
	## steam holds more. Cell E = (3, 2) = 13: three sand grains
	## of 2 * SPAWN_AMOUNT_Q = 262_144 (786_432 in all, at [119]) and five
	## steam bubbles of SPAWN_AMOUNT_Q (655_360, at [122]): dominant SAND
	## by either ranking. A second stage 1 zeroes the
	## eight entries and leaves dominant as stage 3 set it (scratch the next
	## stage 3 recomputes, not state); the scratch has cell_count * sub_cap
	## = 225 entries and dominant 25. Break: tie to the higher id (B reads
	## MERCURY), rank every kind in a cell with sediment (D reads STEAM),
	## rank liquids alone (D and E read 0), leave the scratch unzeroed
	## (the second stage 1 keeps 917_504), or take the first id for an
	## empty cell (C reads 1).
	var s := L.state(5, 5)
	for _k in range(7):
		L.add(s, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	L.add(s, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.STEAM, GAS, SPAWN, 0)
	for _k in range(4):
		L.add(s, 2 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
		L.add(s, 2 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.MERCURY, LIQUID, SPAWN, 0)
	for _k in range(3):
		L.add(s, 2 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.SAND, SEDIMENT, SPAWN, 0)
		L.add(s, 3 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.SAND, SEDIMENT, 2 * SPAWN, 0)
	for _k in range(5):
		L.add(s, 2 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.STEAM, GAS, SPAWN, 0)
		L.add(s, 3 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.STEAM, GAS, SPAWN, 0)
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)
	var got: Array[int] = [
		s.cell_sub_amount[58], s.cell_sub_amount[59], s.cell_sub_amount[67], s.cell_sub_amount[71],
		s.cell_sub_amount[103], s.cell_sub_amount[110], s.cell_sub_amount[113],
		s.cell_sub_amount[119], s.cell_sub_amount[122],
		s.dominant[6], s.dominant[7], s.dominant[11], s.dominant[12], s.dominant[13],
	]
	LiqClear.run(s)
	got.append_array([
		s.cell_sub_amount[58], s.cell_sub_amount[59], s.cell_sub_amount[67], s.cell_sub_amount[71],
		s.cell_sub_amount[110], s.cell_sub_amount[113], s.cell_sub_amount[119], s.cell_sub_amount[122],
		s.dominant[6], s.cell_sub_amount.size(), s.dominant.size(),
	])
	var expected: Array[int] = [
		917_504, 131_072, 524_288, 524_288,
		0, 393_216, 655_360,
		786_432, 655_360,
		H.WATER, H.WATER, 0, H.SAND, H.SAND,
		0, 0, 0, 0,
		0, 0, 0, 0,
		H.WATER, 225, 25,
	]
	var ok := got == expected
	var msg := "expected [A's water and steam sums, B's water and mercury, C's water, D's sand and steam, E's sand and steam; dominant of A, B, C, D, E; the eight sums after a second stage 1, A's dominant then, the scratch's size, dominant's] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("normalise_dominant_substance", ok, msg)


static func _ranking_state() -> LiquidState:
	## The cells S19's tests rank (settling amendment 1, 5.1): a 12x4 state
	## in the ring over the fixture's nine ids and Oil (800_000 ppm,
	## density_q 838_860, id 9; sub_cap 10), each cell laid in row 2, the
	## floor under it and an empty cell over it, its particles at its
	## centre at rest, one particle an entry in the order written. Cell
	## (x, 2) is 24 + x:
	##   25  262_144 q of air and 262_144 of water: the gas ties the liquid
	##       (the eruption's cell, amendment 5.7);
	##   26  the same with mercury;
	##   27  400_000 of air, 200_000 of water, 100_000 of oil: the gas
	##       passes each liquid and the two together;
	##   28  400_000 of air, 100_000 of water, 200_000 of oil;
	##   29  300_000 of steam, 150_000 of mercury, 150_000 of water: two
	##       liquids tie, the higher id laid first;
	##   30  1_048_576 of air (a whole cell) and 1 q of sand as sediment;
	##   31  300_000 of air, 400_000 of steam: gas alone;
	##   32  200_000 of steam, 200_000 of air: gas alone, a tie, the higher
	##       id laid first;
	##   33  400_000 of steam and a dead water particle (amount 0);
	##   34  a dead water particle alone: no amount.
	var props := L.props()
	props.add_ppm("Oil", SubstanceDef.Phase.LIQUID, 800_000, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	var s := LiquidState.new(RANK_WIDTH, 4, props.size())
	s.set_substance_table(props)
	s.obstacle = L.state(RANK_WIDTH, 4).obstacle
	var cells: Array = [
		[[H.AIR, GAS, 262_144], [H.WATER, LIQUID, 262_144]],
		[[H.AIR, GAS, 262_144], [H.MERCURY, LIQUID, 262_144]],
		[[H.AIR, GAS, 400_000], [H.WATER, LIQUID, 200_000], [OIL, LIQUID, 100_000]],
		[[H.AIR, GAS, 400_000], [H.WATER, LIQUID, 100_000], [OIL, LIQUID, 200_000]],
		[[H.STEAM, GAS, 300_000], [H.MERCURY, LIQUID, 150_000], [H.WATER, LIQUID, 150_000]],
		[[H.AIR, GAS, FixedMath.FRAC_ONE], [H.SAND, SEDIMENT, 1]],
		[[H.AIR, GAS, 300_000], [H.STEAM, GAS, 400_000]],
		[[H.STEAM, GAS, 200_000], [H.AIR, GAS, 200_000]],
		[[H.STEAM, GAS, 400_000], [H.WATER, LIQUID, 0]],
		[[H.WATER, LIQUID, 0]],
	]
	for k in range(cells.size()):
		var entries: Array = cells[k]
		for entry: Array in entries:
			L.add(s, (k + 1) * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, entry[0], entry[1], entry[2], 0)
	return s


static func _to_ranked(s: LiquidState) -> void:
	## Stages 1 to 3: the leading substance named.
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)


static func _test_normalise_gas_tying_liquid_names_the_liquid() -> Dictionary:
	## S19 (settling amendment 1, 5.1): where a cell holds any liquid or
	## sediment (fill_liquid > 0), dominant is the largest amount among
	## those particles alone; a gas particle is a bubble inside the liquid
	## and names the medium of no such cell. The eruption's cell
	## (_ranking_state's 25), a quarter of a cell of air tying a quarter of
	## water on the floor under an empty cell, stages 1 to 3c: dominant is
	## WATER. The water is then the majority and loads the cell with its
	## own density; the air would rise into the empty cell over it, which
	## nothing holds (gas is never afloat, R61), so it loads its own (R24):
	## 262_144 * 1_048_576 + 262_144 * 1258 = 275_207_684_096 = 64 * 2^32 +
	## 329_777_152, the words (64, 329_777_152); mass = that >> 20 =
	## 262_144 + 314 (314.5 floored) = 262_458; over a fill of 524_288, half
	## a cell, rho = 262_458 * 2 = 524_916 and inv_rho = 2^36 / 524_916 =
	## 130_915 (524_916 * 130_915 = 68_719_378_140, remainder 98_596); the
	## cell is FLUID, fill_liquid 262_144. With mercury for the water (26):
	## 262_144 * 14_155_776 = 864 * 2^32, the words (864, 329_777_152);
	## mass 3_538_944 + 314 = 3_539_258, rho 7_078_516, inv_rho 9708
	## (7_078_516 * 9708 = 68_718_233_328, remainder 1_243_408). As built
	## (R23's ranking over every kind) the tie named AIR, the lower id, in
	## both: the liquid, a minority on the floor, was supported and loaded
	## the cell at air's density, 524_288 * 1258 = 659_554_304, the words
	## (0, 659_554_304), mass 629, rho 1258 and inv_rho 2^36 / 1258 =
	## 54_625_975, which the projection drove to the speed cap. Break: rank
	## over cell_sub_amount everywhere (those figures), or count gas in the
	## condensed sum (the same).
	var s := _ranking_state()
	_to_ranked(s)
	LiqMass.run(s)
	LiqDensity.run(s)
	var got: Array[int] = []
	for c: int in [RANK_FIRST, RANK_FIRST + 1]:
		got.append_array([s.dominant[c], s.cell_mass_hi[c], s.cell_mass_lo[c], s.mass[c], s.rho[c], s.inv_rho[c],
			s.fill_all[c], s.fill_liquid[c], s.type[c]])
	var expected: Array[int] = [
		H.WATER, 64, 329_777_152, 262_458, 524_916, 130_915, 524_288, 262_144, LiquidConstants.TYPE_FLUID,
		H.MERCURY, 864, 329_777_152, 3_539_258, 7_078_516, 9708, 524_288, 262_144, LiquidConstants.TYPE_FLUID,
	]
	var ok := got == expected
	var msg := "expected [dominant, the mass words, mass, rho, inv_rho, fill_all, fill_liquid, type] of a quarter of air tying a quarter of water, then of mercury = %s; got %s" % [
		str(expected), str(got)]
	return H.result("normalise_gas_tying_liquid_names_the_liquid", ok, msg)


static func _test_normalise_gas_passing_each_liquid() -> Dictionary:
	## S19 where the gas is most of the cell (_ranking_state's 27 and 28):
	## 400_000 q of air pass 200_000 of water, 100_000 of oil and the two
	## together, and the cell is the larger liquid's: WATER (4); with the
	## two liquids' amounts changed over, OIL (9), so it is the amount that
	## decides among the liquids and not the id, nor the count of particles
	## (one of each). As built both read AIR
	## (1). Break: rank every kind (AIR), or take the first condensed id
	## (the second reads WATER).
	var s := _ranking_state()
	_to_ranked(s)
	var got: Array[int] = [s.dominant[RANK_FIRST + 2], s.dominant[RANK_FIRST + 3]]
	var expected: Array[int] = [H.WATER, OIL]
	var msg := "expected the dominant substance of [400000 air, 200000 water, 100000 oil] and of [400000 air, 100000 water, 200000 oil] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("normalise_gas_passing_each_liquid", got == expected, msg)


static func _test_normalise_liquids_tie_under_gas_takes_lower_id() -> Dictionary:
	## S19's tie (_ranking_state's 29): 150_000 q of mercury (8) and
	## 150_000 of water (4) under 300_000 of steam (5): the lower id of the
	## two liquids, WATER, although the mercury is laid first (P3: the ids
	## are compared in order and a tie replaces nothing). As built STEAM,
	## which holds twice either. Break: let a tie replace the best
	## (MERCURY), or rank every kind (STEAM).
	var s := _ranking_state()
	_to_ranked(s)
	var got := s.dominant[RANK_FIRST + 4]
	var msg := "expected the dominant substance of 300000 steam, 150000 mercury and 150000 water = %d (water, the lower id of the two liquids); got %d" % [
		H.WATER, got]
	return H.result("normalise_liquids_tie_under_gas_takes_lower_id", got == H.WATER, msg)


static func _test_normalise_sediment_with_gas() -> Dictionary:
	## S19 counts sediment as condensed, to the quantum (amendment 1's risk
	## 25; _ranking_state's 30): 1 q of sand as sediment in a whole cell of
	## air, 1_048_576 q: the cell is SAND's (2), fill_liquid being 1, above
	## 0. As built AIR (1). Break: ask more than a quantum of the cell
	## (AIR), or sum the liquid kind alone (no condensed entry: 0).
	var s := _ranking_state()
	_to_ranked(s)
	var c := RANK_FIRST + 5
	var got: Array[int] = [s.dominant[c], s.fill_liquid[c], s.fill_all[c]]
	var expected: Array[int] = [H.SAND, 1, 1_048_577]
	var msg := "expected [dominant, fill_liquid, fill_all] of a cell of air with 1 q of sand = %s; got %s" % [str(expected), str(got)]
	return H.result("normalise_sediment_with_gas", got == expected, msg)


static func _test_normalise_gas_alone_as_in_force() -> Dictionary:
	## S19 leaves a cell of gas alone as R23 ranks it (_ranking_state's 31
	## to 33): 300_000 q of air and 400_000 of steam: STEAM (5), the
	## larger; 200_000 of each, the steam laid first: AIR (1), the lower
	## id; and 400_000 of steam with a dead water particle (amount 0,
	## absent to every stage: R10): STEAM, the cell holding no liquid. The
	## three read the same as built. Break: rank the condensed sums
	## everywhere (0 in each).
	var s := _ranking_state()
	_to_ranked(s)
	var got: Array[int] = [s.dominant[RANK_FIRST + 6], s.dominant[RANK_FIRST + 7], s.dominant[RANK_FIRST + 8], s.fill_liquid[RANK_FIRST + 8]]
	var expected: Array[int] = [H.STEAM, H.AIR, H.STEAM, 0]
	var msg := "expected the dominant substance of [300000 air, 400000 steam], of 200000 of each and of steam with a dead water particle, and the last cell's fill_liquid = %s; got %s" % [
		str(expected), str(got)]
	return H.result("normalise_gas_alone_as_in_force", got == expected, msg)


static func _test_normalise_empty_cell() -> Dictionary:
	## dominant is 0 for a cell with no amount (S19 as R23): the cell that
	## holds a dead water particle alone (_ranking_state's 34), an open cell
	## with no particle, (1, 1) = 13, and a ring cell, 0; each laid with a
	## stale word first, which the stage overwrites (a derived field is
	## written whole every substep). The same as built. Break: leave the
	## field of an empty cell as it was (the stale 7), or name the first id.
	var s := _ranking_state()
	for c: int in [RANK_FIRST + 9, 13, 0]:
		s.dominant[c] = 7
	_to_ranked(s)
	var got: Array[int] = [s.dominant[RANK_FIRST + 9], s.dominant[13], s.dominant[0], s.fill_all[RANK_FIRST + 9]]
	var expected: Array[int] = [0, 0, 0, 0]
	var msg := "expected the dominant substance of a cell with a dead particle alone, of an open cell with none and of a ring cell, and the first cell's fill_all = %s; got %s" % [
		str(expected), str(got)]
	return H.result("normalise_empty_cell", got == expected, msg)


static func _test_normalise_condensed_sums_leave_sub_amount() -> Dictionary:
	## Stage 2's two per-substance sums over _ranking_state, whole arrays:
	## cell_sub_amount is as it was before S19, every live particle of
	## every kind, the gas among them (the boundary's merge scatter reads
	## the same layout); cell_sub_condensed holds the liquid and the
	## sediment alone. The entry is cell * sub_cap + substance with sub_cap
	## 10, so cell 25's air is 251 and its water 254, and so on to cell 33's
	## steam, 335; the dead waters add to neither. The array has 12 * 4 *
	## 10 = 480 entries. Stage 1 zeroes both: a stale word laid in an entry
	## of each that no particle touches (7, the ring's cell 0) and in one
	## that water does (254) is gone after stages 1 to 3, and after a second
	## stage 1 both are 0 whole. Break: count the gas in the condensed sum
	## (251 reads 262_144), take the liquid kind alone (302, the sand, reads
	## 0), move the gas out of cell_sub_amount, or leave the new sum out of
	## stage 1 (7 reads 99 and 254 reads 99 over).
	var s := _ranking_state()
	for at: int in [7, 254]:
		s.cell_sub_amount[at] = 99
		s.cell_sub_condensed[at] = 99
	_to_ranked(s)
	var amounts := s.cell_sub_amount.duplicate()
	var condensed := s.cell_sub_condensed.duplicate()
	var expected_amounts := L.sparse(480, {
		251: 262_144, 254: 262_144, 261: 262_144, 268: 262_144,
		271: 400_000, 274: 200_000, 279: 100_000, 281: 400_000, 284: 100_000, 289: 200_000,
		295: 300_000, 298: 150_000, 294: 150_000, 301: 1_048_576, 302: 1,
		311: 300_000, 315: 400_000, 321: 200_000, 325: 200_000, 335: 400_000,
	})
	var expected_condensed := L.sparse(480, {
		254: 262_144, 268: 262_144, 274: 200_000, 279: 100_000, 284: 100_000, 289: 200_000,
		298: 150_000, 294: 150_000, 302: 1,
	})
	LiqClear.run(s)
	var none := L.sparse(480, {})
	var same_amounts := amounts == expected_amounts
	var same_condensed := condensed == expected_condensed
	var zeroed := s.cell_sub_amount == none and s.cell_sub_condensed == none
	var wrong := PackedStringArray()
	for at in range(mini(480, mini(amounts.size(), condensed.size()))):
		if amounts[at] != expected_amounts[at]:
			wrong.append("cell_sub_amount[%d] %d, expected %d" % [at, amounts[at], expected_amounts[at]])
		if condensed[at] != expected_condensed[at]:
			wrong.append("cell_sub_condensed[%d] %d, expected %d" % [at, condensed[at], expected_condensed[at]])
	var msg := "expected cell_sub_amount over every kind as before and cell_sub_condensed over liquid and sediment, 480 entries each, and both 0 after a second stage 1; got cell_sub_amount as expected %s, cell_sub_condensed as expected %s, zeroed %s; wrong: %s" % [
		str(same_amounts), str(same_condensed), str(zeroed), "; ".join(wrong)]
	return H.result("normalise_condensed_sums_leave_sub_amount", same_amounts and same_condensed and zeroed, msg)


static func _test_p2g_rest_liquid_quiet_edge() -> Dictionary:
	## S21's quiet edge (settling amendment 1, 5.3; the plan amendment's
	## Review Focus, "speeds below zero"): stage 2 adds a live liquid or
	## sediment particle's amount to rest_liquid of its cell when its
	## velocity is under QUIET_SPEED_Q = 16_384 in magnitude on both axes,
	## the speed from which the design's S5 calls a pair loud. A 10x3 state,
	## one water particle of SPAWN_AMOUNT_Q = 131_072 at the middle of each
	## of the eight open cells of row 1, cells 11 to 18, at the velocities
	## (16_383, 0), (16_384, 0), (-16_383, 0), (-16_384, 0), (0, 16_383),
	## (0, 16_384), (0, -16_383) and (0, -16_384): the magnitudes 16_383
	## are under the quiet speed and counted, of either sign and on either
	## axis, and the magnitudes 16_384 are not, so rest_liquid reads
	## 131_072 at cells 11, 13, 15 and 17 and 0 at 12, 14, 16 and 18, and
	## 0 in every other cell, while cell_amount_liquid reads 131_072 in all
	## eight (the sum over every liquid particle does not change). As built
	## nothing sums the field: all 0. Break: test one axis (the cells of the
	## other axis's 16_384 read 131_072: 16 and 18 without y, 12 and 14
	## without x), compare with <= (all eight read 131_072), or compare the
	## signed word (-16_384 is under 16_384: cells 14 and 18 read 131_072).
	var s := L.state(10, 3)
	var quiet := LiquidConstants.QUIET_SPEED_Q
	var velocities: Array[Vector2i] = [Vector2i(quiet - 1, 0), Vector2i(quiet, 0), Vector2i(1 - quiet, 0), Vector2i(-quiet, 0),
		Vector2i(0, quiet - 1), Vector2i(0, quiet), Vector2i(0, 1 - quiet), Vector2i(0, -quiet)]
	for k in range(velocities.size()):
		L.add(s, (1 + k) * POS_ONE + HALF, POS_ONE + HALF, velocities[k].x, velocities[k].y, H.WATER, LIQUID, SPAWN, 0)
	LiqClear.run(s)
	LiqP2g.run(s)
	var expected_rest := L.sparse(30, {11: SPAWN, 13: SPAWN, 15: SPAWN, 17: SPAWN})
	var expected_liquid := L.sparse(30, {11: SPAWN, 12: SPAWN, 13: SPAWN, 14: SPAWN, 15: SPAWN, 16: SPAWN, 17: SPAWN, 18: SPAWN})
	var ok := s.rest_liquid == expected_rest and s.cell_amount_liquid == expected_liquid and quiet == 16_384 and SPAWN == 131_072
	var msg := "expected rest_liquid %s (a particle at 16_383 or -16_383 on either axis counted, at 16_384 or -16_384 not) and cell_amount_liquid %s; got %s and %s" % [
		str(expected_rest), str(expected_liquid), str(s.rest_liquid), str(s.cell_amount_liquid)]
	return H.result("p2g_rest_liquid_quiet_edge", ok, msg)


static func _test_p2g_rest_liquid_kinds() -> Dictionary:
	## S21's kinds (settling amendment 1, 5.3): rest_liquid is the sum over
	## the cell's live liquid and sediment particles at rest, taken with
	## stage 2's other sums, and is at most cell_amount_liquid. A 6x3 state,
	## the open cells of row 1, 7 to 10, every particle at velocity (0, 0)
	## but one: cell 7 holds a steam bubble of 131_072 (KIND_GAS, not
	## counted: rest_liquid 0, cell_amount_liquid 0, cell_amount_all
	## 131_072); cell 8 a sand grain of 131_072 (KIND_SEDIMENT, counted:
	## 131_072 in both); cell 9 a dead water particle alone (amount 0: 0 in
	## all three); cell 10 water at rest 100_000, water moving at (20_000,
	## 0) 50_000, sand at rest 30_000, steam at rest 70_000 and a dead water
	## particle: rest_liquid 100_000 + 30_000 = 130_000, cell_amount_liquid
	## 100_000 + 50_000 + 30_000 = 180_000, cell_amount_all 250_000. In
	## every cell rest_liquid <= cell_amount_liquid (N10). Stage 1 zeroes
	## the field: a stale 99 laid in a ring cell (0) and in cell 10 before
	## the stages is gone after them, and after a second stage 1 the field
	## is 0 whole. As built nothing sums or zeroes the field: the stale 99s
	## stand and every other entry is 0. Break: count the gas (cell 7 reads
	## 131_072, cell 10 200_000, past cell_amount_liquid), take the liquid
	## kind alone (cell 8 reads 0, cell 10 100_000), count the moving
	## particle (cell 10 reads 180_000), or leave the field out of stage 1
	## (cell 0 reads 99 and cell 10 229).
	var s := L.state(6, 3)
	var y_q := POS_ONE + HALF
	L.add(s, POS_ONE + HALF, y_q, 0, 0, H.STEAM, GAS, SPAWN, 0)
	L.add(s, 2 * POS_ONE + HALF, y_q, 0, 0, H.SAND, SEDIMENT, SPAWN, 0)
	L.add(s, 3 * POS_ONE + HALF, y_q, 0, 0, H.WATER, LIQUID, 0, 0)
	L.add(s, 4 * POS_ONE + HALF, y_q, 0, 0, H.WATER, LIQUID, 100_000, 0)
	L.add(s, 4 * POS_ONE + HALF, y_q, 20_000, 0, H.WATER, LIQUID, 50_000, 0)
	L.add(s, 4 * POS_ONE + HALF, y_q, 0, 0, H.SAND, SEDIMENT, 30_000, 0)
	L.add(s, 4 * POS_ONE + HALF, y_q, 0, 0, H.STEAM, GAS, 70_000, 0)
	L.add(s, 4 * POS_ONE + HALF, y_q, 0, 0, H.WATER, LIQUID, 0, 0)
	s.rest_liquid[0] = 99
	s.rest_liquid[10] = 99
	LiqClear.run(s)
	LiqP2g.run(s)
	var rest := s.rest_liquid.duplicate()
	var liquid := s.cell_amount_liquid.duplicate()
	var all := s.cell_amount_all.duplicate()
	var expected_rest := L.sparse(18, {8: 131_072, 10: 130_000})
	var expected_liquid := L.sparse(18, {8: 131_072, 10: 180_000})
	var expected_all := L.sparse(18, {7: 131_072, 8: 131_072, 10: 250_000})
	var within := rest.size() == 18
	for c in range(mini(18, rest.size())):
		if rest[c] > liquid[c]:
			within = false
	LiqClear.run(s)
	var zeroed := s.rest_liquid == L.sparse(18, {})
	var ok := rest == expected_rest and liquid == expected_liquid and all == expected_all and s.live == 8 and within and zeroed
	var msg := "expected rest_liquid %s over cell_amount_liquid %s and cell_amount_all %s, rest_liquid at most cell_amount_liquid in every cell, the stale words gone and the field 0 after a second stage 1; got %s, %s and %s, within %s, zeroed %s" % [
		str(expected_rest), str(expected_liquid), str(expected_all), str(rest), str(liquid), str(all), str(within), str(zeroed)]
	return H.result("p2g_rest_liquid_kinds", ok, msg)


static func _test_mass_support_rule_picks_the_slab() -> Dictionary:
	## The one predicate of stages 3b and 13b on the mass side (ruling R24
	## of 2026-11-09, design 6.6 as amended, as S25 of the settling
	## design's amendment 1, 2026-12-14, 5.5, amends it for liquid and
	## sediment; named mass_supported_loads_medium until then). R24
	## loaded a particle the support rule holds
	## (LiqBuoyancy.rests_in_medium: of its cell's
	## leading substance, or its push toward an obstacle, off the grid, or
	## into a layer it does not fit whose leader is not lighter than it
	## for a sinking particle or not heavier for a rising one) with the
	## medium's density and an unheld minority with its own. S25 exchanges
	## the two outcomes for a liquid or a sediment particle: a held
	## particle lies in its own substance's slab, placed by density, and
	## one nothing holds in the leading substance's, and the cell's liquid
	## weighs fill_liquid times the slabs' density (LiqDensity.rho_liquid:
	## the sum of each slab's density by the difference of the floored
	## squares of its top and its bottom, as fractions of the cell's
	## liquid). A 5x5 state, every particle SPAWN_AMOUNT_Q at its cell's
	## centre, stages 1 to 3c; every mixed cell here holds 2^20 q, so its
	## mass and rho are the slabs' density and its mass sum that times
	## 2^20. Cell (1, 3) = 16, the bottom interior row: seven waters and a
	## mercury particle over the ring: the mercury's push is toward the
	## obstacle, held, so it is a slab of an eighth under the water: its
	## top 131_072, its weight (131_072 * 131_072) >> 20 = 16_384, the
	## water's 1_048_576 - 16_384 = 1_032_192, the density (14_155_776 *
	## 16_384 + 1_048_576 * 1_032_192) >> 20 = 221_184 + 1_032_192 =
	## 1_253_376, the words (306, 0) (1_253_376 * 2^20 = 306 * 2^32),
	## inv_rho 2^36 / 1_253_376 = 54_827 (54_827 * 1_253_376 =
	## 68_718_845_952, 630_784 under 2^36). Cell (1, 1) = 6: the same eight
	## over cell (1, 2) = 11, eight waters: the full layer below is
	## lighter than the mercury, which nothing holds (the settle stage's
	## pace carries it down), so it lies in the water's slab: one slab,
	## the words (256, 0), mass 1_048_576, rho 1_048_576, inv_rho 65_536,
	## a cell the projection reads as water. Cell (2, 3) = 17: eight
	## mercury particles, one slab: 8 * 131_072 * 14_155_776 = 3456 *
	## 2^32, the words (3456, 0), mass 14_155_776, rho 14_155_776, inv_rho
	## 4854. Cell (2, 2) = 12: one water and seven mercury particles under
	## cell (2, 1) = 7, eight waters: the water's push is upward into a
	## full layer whose leader is not heavier than it (1_048_576 <=
	## 1_048_576), held, a slab of an eighth over seven of mercury: the
	## mercury's weight (917_504 * 917_504) >> 20 = 802_816, the water's
	## 1_048_576 - 802_816 = 245_760, the density (14_155_776 * 802_816 +
	## 1_048_576 * 245_760) >> 20 = 10_838_016 + 245_760 = 11_083_776, the
	## words (2706, 0), inv_rho 2^36 / 11_083_776 = 6200 (6200 *
	## 11_083_776 = 68_719_411_200, 65_536 under 2^36). Cell (3, 2) = 13:
	## one water and seven mercury particles under cell (3, 1) = 8, four
	## waters, fill_all 4 * 131_072 = 524_288 = FLUID_FILL_Q, a FLUID cell
	## that is not full: the water rises into it and nothing holds it
	## (under an empty cell it would be afloat, ruling R61 of 2026-11-10:
	## mass_afloat_lies_in_its_own_slab), so it lies in the mercury's
	## slab: the cell reads as the pure one, (3456, 0), 14_155_776 and
	## 4854. The
	## predicate reads true for the held mercury of cell 16, false for the
	## unheld one of cell 6, true for a water of cell 6 (the leading
	## substance), true for the held water of cell 12 and false for the
	## free one of cell 13; stage 13b after 3c stores nothing for any of
	## the five, a liquid taking no term since the settling design's 6.1
	## (the terms of cell 6's mercury and cell 13's water were 3033 and
	## -3033). Under R24 the five cells read 1_048_576, 2_686_976,
	## 14_155_776, 14_155_776 and 12_517_376. Break: weigh a held particle
	## as its medium and an unheld one as itself, R24 (those figures); lay
	## every particle in its own slab (cells 6 and 13 read 1_253_376 and
	## 11_083_776); lay every minority in the leader's (cells 16 and 12
	## read 1_048_576 and 14_155_776); test the support without the
	## direction (cell 6's mercury would look at the water above it,
	## held); or give the two stages predicates of their own.
	var s := L.state(5, 5)
	var hg_floor := -1
	var hg_over_water := -1
	var water_6 := -1
	var water_supported := -1
	var water_free := -1
	for _k in range(7):
		water_6 = L.add(s, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
		L.add(s, POS_ONE + HALF, 3 * POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
		L.add(s, 2 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.MERCURY, LIQUID, SPAWN, 0)
		L.add(s, 3 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.MERCURY, LIQUID, SPAWN, 0)
	hg_over_water = L.add(s, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.MERCURY, LIQUID, SPAWN, 0)
	hg_floor = L.add(s, POS_ONE + HALF, 3 * POS_ONE + HALF, 0, 0, H.MERCURY, LIQUID, SPAWN, 0)
	water_supported = L.add(s, 2 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	water_free = L.add(s, 3 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	for _k in range(8):
		L.add(s, POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
		L.add(s, 2 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
		L.add(s, 2 * POS_ONE + HALF, 3 * POS_ONE + HALF, 0, 0, H.MERCURY, LIQUID, SPAWN, 0)
	for _k in range(4):
		L.add(s, 3 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)
	LiqMass.run(s)
	LiqDensity.run(s)
	var predicate: Array[bool] = [LiqBuoyancy.rests_in_medium(s, hg_floor), LiqBuoyancy.rests_in_medium(s, hg_over_water),
		LiqBuoyancy.rests_in_medium(s, water_6), LiqBuoyancy.rests_in_medium(s, water_supported),
		LiqBuoyancy.rests_in_medium(s, water_free)]
	LiqBuoyancy.run(s)
	var got: Array[int] = [
		s.cell_mass_hi[16], s.cell_mass_lo[16], s.mass[16], s.rho[16], s.inv_rho[16], s.type[16],
		s.cell_mass_hi[6], s.cell_mass_lo[6], s.mass[6], s.rho[6], s.inv_rho[6], s.type[6],
		s.cell_mass_hi[17], s.cell_mass_lo[17], s.mass[17], s.rho[17], s.inv_rho[17], s.type[17],
		s.cell_mass_hi[12], s.cell_mass_lo[12], s.mass[12], s.rho[12], s.inv_rho[12], s.type[12],
		s.cell_mass_hi[13], s.cell_mass_lo[13], s.mass[13], s.rho[13], s.inv_rho[13], s.type[13],
		s.mass[11], s.mass[7], s.fill_all[8], s.type[8],
		s.particle(hg_floor, LiquidConstants.W_VEL_Y), s.particle(hg_over_water, LiquidConstants.W_VEL_Y),
		s.particle(water_6, LiquidConstants.W_VEL_Y), s.particle(water_supported, LiquidConstants.W_VEL_Y),
		s.particle(water_free, LiquidConstants.W_VEL_Y),
	]
	var expected: Array[int] = [
		306, 0, 1_253_376, 1_253_376, 54_827, LiquidConstants.TYPE_FLUID,
		256, 0, 1_048_576, 1_048_576, 65_536, LiquidConstants.TYPE_FLUID,
		3456, 0, 14_155_776, 14_155_776, 4854, LiquidConstants.TYPE_FLUID,
		2706, 0, 11_083_776, 11_083_776, 6200, LiquidConstants.TYPE_FLUID,
		3456, 0, 14_155_776, 14_155_776, 4854, LiquidConstants.TYPE_FLUID,
		1_048_576, 1_048_576, 524_288, LiquidConstants.TYPE_FLUID,
		0, 0, 0, 0, 0,
	]
	var expected_predicate: Array[bool] = [true, false, true, true, false]
	var ok := got == expected and predicate == expected_predicate
	var msg := "expected [cell 16's mass words, mass, rho, inv_rho, type; cell 6's; cell 17's; cell 12's; cell 13's; the mass of the pure water cells 11 and 7, the fill_all and type of cell 8 over cell 13; the vel_y after stage 13b of the floor mercury, the mercury over water, a water of cell 6, the supported water of cell 12, the free water of cell 13] = %s with the predicate %s for those five; got %s, predicate %s" % [
		str(expected), str(expected_predicate), str(got), str(predicate)]
	return H.result("mass_support_rule_picks_the_slab", ok, msg)


static func _test_mass_afloat_lies_in_its_own_slab() -> Dictionary:
	## Ruling R61 of 2026-11-10 on the mass side (one predicate for stages
	## 3b and 13b), as S25 of the settling design's amendment 1
	## (2026-12-14, 5.5) reads it (named mass_afloat_loads_medium until
	## then): a rising particle that is not gas, under a cell typed AIR, is
	## afloat;
	## it is held, so it lies in its own substance's slab, the top one of
	## its cell, where under R24 it weighed as its medium, and it takes no
	## push. A 7x5 state, every particle SPAWN_AMOUNT_Q = 131_072 at its
	## cell's centre at velocity 0, stages 1 to 3c. Five mixed cells in
	## row 2, (x, 2) = 14 + x, each one tracer and seven particles of its
	## medium, under cell (x, 1) = 7 + x; row 3 is empty. Each holds 2^20
	## q, so its mass and rho are its density and its mass sum that times
	## 2^20. Column 1: one water and seven mercury particles under the
	## empty cell: the water is afloat, a slab of an eighth over seven of
	## mercury: the mercury's weight (917_504 * 917_504) >> 20 = 802_816,
	## the water's 1_048_576 - 802_816 = 245_760, the density (14_155_776
	## * 802_816 + 1_048_576 * 245_760) >> 20 = 10_838_016 + 245_760 =
	## 11_083_776, the words (2706, 0), inv_rho 2^36 / 11_083_776 = 6200
	## (mass_support_rule_picks_the_slab derives it). Column 2: the same
	## cell under four waters (fill_all 524_288 = FLUID_FILL_Q, FLUID and
	## not full): the water rises into that cell and nothing holds it, so it
	## lies in the mercury's slab: the cell reads as the pure one, 8 *
	## 131_072 * 14_155_776 = 3456 * 2^32, the words (3456, 0), mass
	## 14_155_776, rho 14_155_776, inv_rho 2^36 / 14_155_776 = 4854
	## (4854.5). Column 3: one ash sediment (KIND_SEDIMENT, density_q
	## 524_288) and seven waters under the empty cell: afloat, a slab of
	## an eighth over seven of water: the density (1_048_576 * 802_816 +
	## 524_288 * 245_760) >> 20 = 802_816 + 122_880 = 925_696, the words
	## (226, 0) (925_696 * 2^20 = 226 * 2^32), inv_rho 2^36 / 925_696 =
	## 74_235 (925_696 * 74_235 = 68_719_042_560, 434_176 under 2^36).
	## Column 4: the same cell under four waters: not held, the water's
	## slab: 2^40, the words (256, 0), mass 1_048_576, rho 1_048_576,
	## inv_rho 65_536. Column 5: one steam bubble (KIND_GAS) and seven
	## waters under the empty cell: a gas particle is never afloat and
	## lays no slab; R24 stands for it, so it loads its own density
	## beside the water's one slab: 7 * 131_072 * 1_048_576 + 131_072 *
	## 629, the words (224, 82_444_288), mass 917_582, rho 917_582,
	## inv_rho 74_891 (normalise_two_fills_bubble derives them). The
	## predicate reads true, false, true, false, false for the five
	## tracers, and stage 13b after 3c stores -3274 for the bubble alone:
	## a liquid or a sediment particle takes no term since the settling
	## design's 6.1 (the terms of columns 2 and 4 were -3033 and -1638).
	## Under R24 the five cells read 14_155_776, 12_517_376, 1_048_576,
	## 983_040 and 917_582. The state is fresh, so its type array is all 0
	## = TYPE_AIR when stage 3b runs and stage 3c stores the types after
	## it: a predicate that read the stored type would call columns 2 and
	## 4 afloat in 3b (11_083_776 and 925_696). Break: that; lay an afloat
	## particle in the leader's slab (columns 1 and 3 read 14_155_776 and
	## 1_048_576); weigh by R24 (the figures above); hold the bubble
	## (column 5 reads 1_048_576); or hold under any cell that is not
	## full (columns 2 and 4 read 11_083_776 and 925_696).
	var s := L.state(7, 5)
	var tracers: Array[int] = []
	var subs: Array[int] = [H.WATER, H.WATER, H.ASH, H.ASH, H.STEAM]
	var kinds: Array[int] = [LIQUID, LIQUID, SEDIMENT, SEDIMENT, GAS]
	var media: Array[int] = [H.MERCURY, H.MERCURY, H.WATER, H.WATER, H.WATER]
	for k in range(5):
		var x_q := (k + 1) * POS_ONE + HALF
		tracers.append(L.add(s, x_q, 2 * POS_ONE + HALF, 0, 0, subs[k], kinds[k], SPAWN, 0))
		for _n in range(7):
			L.add(s, x_q, 2 * POS_ONE + HALF, 0, 0, media[k], LIQUID, SPAWN, 0)
		if k == 1 or k == 3:
			for _n in range(4):
				L.add(s, x_q, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	var type_at_3b := s.type.duplicate()
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)
	LiqMass.run(s)
	var stale := s.type == type_at_3b and L.sum_of(s.type) == 0
	LiqDensity.run(s)
	var predicate: Array[bool] = []
	for k in range(5):
		predicate.append(LiqBuoyancy.rests_in_medium(s, tracers[k]))
	LiqBuoyancy.run(s)
	var got: Array[int] = []
	for k in range(5):
		var c := 15 + k
		got.append_array([s.cell_mass_hi[c], s.cell_mass_lo[c], s.mass[c], s.rho[c], s.inv_rho[c], s.type[c],
			s.fill_all[c - 7], s.type[c - 7], s.particle(tracers[k], LiquidConstants.W_VEL_Y)])
	var fluid := LiquidConstants.TYPE_FLUID
	var air := LiquidConstants.TYPE_AIR
	var expected: Array[int] = [
		2706, 0, 11_083_776, 11_083_776, 6200, fluid, 0, air, 0,
		3456, 0, 14_155_776, 14_155_776, 4854, fluid, 524_288, fluid, 0,
		226, 0, 925_696, 925_696, 74_235, fluid, 0, air, 0,
		256, 0, 1_048_576, 1_048_576, 65_536, fluid, 524_288, fluid, 0,
		224, 82_444_288, 917_582, 917_582, 74_891, fluid, 0, air, -3274,
	]
	var expected_predicate: Array[bool] = [true, false, true, false, false]
	var ok := got == expected and predicate == expected_predicate and stale
	var msg := "expected, per column, [the mixed cell's mass words, mass, rho, inv_rho, type; the fill_all and type of the cell above it; the tracer's vel_y after stage 13b] = %s with the predicate %s and the type array still all TYPE_AIR after stage 3b; got %s, predicate %s, stale %s" % [
		str(expected), str(expected_predicate), str(got), str(predicate), str(stale)]
	return H.result("mass_afloat_lies_in_its_own_slab", ok, msg)


static func _slab_state(w: int, h: int) -> LiquidState:
	## The fixture of S25's tests that lay oil: a w by h state in the ring
	## over the fixture's nine ids and Oil (800_000 ppm, density_q 838_860,
	## id OIL = 9; sub_cap 10), no particle.
	var props := L.props()
	props.add_ppm("Oil", SubstanceDef.Phase.LIQUID, 800_000, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	var s := LiquidState.new(w, h, props.size())
	s.set_substance_table(props)
	s.obstacle = L.state(w, h).obstacle
	return s


static func _put(s: LiquidState, c: int, sub: int, kind: int, n: int, amount: int = SPAWN) -> int:
	## n particles of the substance and the kind, each of `amount`
	## (SPAWN_AMOUNT_Q, an eighth of a cell, unless given), at rest at the
	## centre of cell c; returns the first one's index.
	var x_q := (c % s.width) * POS_ONE + HALF
	var y_q := (c / s.width) * POS_ONE + HALF
	var first := -1
	for _k in range(n):
		var i := L.add(s, x_q, y_q, 0, 0, sub, kind, amount, 0)
		if first < 0:
			first = i
	return first


static func _cell_words(s: LiquidState, c: int) -> Array[int]:
	## [the mass sum's two words, mass, rho, inv_rho] of cell c.
	return [s.cell_mass_hi[c], s.cell_mass_lo[c], s.mass[c], s.rho[c], s.inv_rho[c]]


static func _test_density_one_substance_reads_its_density() -> Dictionary:
	## S25 (settling amendment 1, 5.5) leaves a cell of one substance as
	## the law in force has it: its liquid is one slab, whose top is the
	## whole of the cell's liquid, ht = (total << 20) / total = 2^20, its
	## weight (2^20 * 2^20) >> 20 = 2^20 and the slabs' density (density_q
	## * 2^20) >> 20 = density_q exactly, whatever the total; the mass sum
	## is fill_liquid * density_q, the sum of the particles' products that
	## stage 3b formed before. A 7x4 state, the cells (x, 2) = 14 + x on
	## the ring's floor under the empty row 1, stages 1 to 3c. Cell 15:
	## eight eighths of water: 2^20 * 2^20 = 2^40, the words (256, 0), mass
	## 1_048_576, rho 1_048_576, inv_rho 2^36 / 2^20 = 65_536. Cell 16:
	## eight eighths of mercury: 1_048_576 * 14_155_776 = 3456 * 2^32, the
	## words (3456, 0), mass 14_155_776, rho 14_155_776, inv_rho 2^36 /
	## 14_155_776 = 4854 (4854.5). Cell 17, over full, nine eighths of
	## water, 1_179_648 q: 1_179_648 * 2^20 = 288 * 2^32, the words (288,
	## 0), mass 1_179_648, rho 1_179_648 * 2^20 / 1_179_648 = 1_048_576,
	## inv_rho 65_536. Cell 18, nine eighths of mercury: 1_179_648 *
	## 14_155_776 = 16_698_832_846_848 = 3888 * 2^32, the words (3888, 0),
	## mass 15_925_248, rho 15_925_248 * 2^20 / 1_179_648 = 14_155_776,
	## inv_rho 4854. Cell 19, one particle of 333_333 q of mercury, a
	## total that divides nothing evenly: the slab still reads 14_155_776
	## and the sum is 333_333 * 14_155_776 = 4_718_587_281_408 = 1098 *
	## 2^32 + 2_713_190_400, the words (1098, 2_713_190_400), the low
	## word's pattern past 2^31 reading back as -1_581_776_896; mass =
	## that >> 20 = 4_499_995 (.5 floored), rho = 4_499_995 * 2^20 /
	## 333_333 = 4_718_586_757_120 / 333_333 = 14_155_774 (stage 3c's own
	## floors, as in force: the remainder is 142_378), inv_rho 2^36 /
	## 14_155_774 = 4854. The test reads the same before the law and after
	## it: it holds what S25 must not move. Break: take the slab's top as
	## a fraction of the cell and not of the cell's liquid (cell 19 reads
	## a weight of (333_333 * 333_333) >> 20 = 105_963 and a tenth of its
	## density; cells 17 and 18 a weight past 2^20), or form the weight as
	## ht - 1 squared.
	var s := L.state(7, 4)
	_put(s, 15, H.WATER, LIQUID, 8)
	_put(s, 16, H.MERCURY, LIQUID, 8)
	_put(s, 17, H.WATER, LIQUID, 9)
	_put(s, 18, H.MERCURY, LIQUID, 9)
	_put(s, 19, H.MERCURY, LIQUID, 1, 333_333)
	L.settle_fields(s)
	var got: Array[int] = []
	for c in range(15, 20):
		got.append_array(_cell_words(s, c))
	var expected: Array[int] = [
		256, 0, 1_048_576, 1_048_576, 65_536,
		3456, 0, 14_155_776, 14_155_776, 4854,
		288, 0, 1_179_648, 1_048_576, 65_536,
		3888, 0, 15_925_248, 14_155_776, 4854,
		1098, -1_581_776_896, 4_499_995, 14_155_774, 4854,
	]
	var msg := "expected [the mass words, mass, rho, inv_rho] of a cell of water, of mercury, of nine eighths of water, of nine of mercury and of 333_333 q of mercury = %s; got %s" % [
		str(expected), str(got)]
	return H.result("density_one_substance_reads_its_density", got == expected, msg)


static func _test_density_mercury_under_water_by_eighths() -> Dictionary:
	## S25's density of two slabs (settling amendment 1, 5.5 and 5.7): k
	## eighths of mercury held under 8 - k of water read water's density
	## plus the difference by the square of the mercury's fraction. A 9x4
	## state, the cells (k, 2) = 18 + k for k = 1 to 7 on the ring's floor,
	## each k mercury particles and 8 - k waters of SPAWN_AMOUNT_Q, 2^20 q
	## a cell, under the empty row 1 (AIR cells), stages 1 to 3c. For k =
	## 1 to 4 water leads the cell (at 4 the tie is water's, the lower
	## id) and the mercury, pushed toward the floor, is held; for k = 5 to
	## 7 mercury leads and the water, a rising liquid under an AIR cell,
	## is afloat: either way each particle lies in its own substance's
	## slab, cell_slab_amount[c * 9 + 8] = k * 131_072 and [c * 9 + 4] =
	## (8 - k) * 131_072, the mercury the lower. Its top is ht = (k *
	## 131_072 << 20) / 2^20 = k * 131_072, its weight (ht * ht) >> 20 = k
	## * k * 16_384, the water's 2^20 less that, and the density
	## (14_155_776 * 16_384 k^2 + 1_048_576 * (1_048_576 - 16_384 k^2)) >>
	## 20 = 221_184 k^2 + 1_048_576 - 16_384 k^2 = 1_048_576 + 204_800
	## k^2: 1_253_376, 1_867_776, 2_891_776, 4_325_376, 6_168_576,
	## 8_421_376 and 11_083_776. The mass sum is 2^20 times that, the high
	## word the density over 4096 (306, 456, 706, 1056, 1506, 2056, 2706)
	## and the low 0; mass and rho are the density; inv_rho = 2^36 / rho =
	## 54_827, 36_792, 23_763, 15_887, 11_140, 8160 and 6200. As built
	## (R24) a held minority weighed as its cell's leader, so the cells
	## read 1_048_576 to 4 eighths and 14_155_776 from 5: a step of
	## thirteen waters between two neighbours that differ by a quarter of
	## a cell of mercury, the row of mixed leaders that never rests. Break:
	## R24 (those figures); the weight linear in the fraction, the cell's
	## mean density (2_686_976 at one eighth, 4_325_376 at two: the lone
	## drop that never rests); the slabs lightest lowest (4_120_576 at one
	## eighth); or the water of k = 5 to 7 in the mercury's slab
	## (14_155_776).
	var s := L.state(9, 4)
	for k in range(1, 8):
		_put(s, 18 + k, H.MERCURY, LIQUID, k)
		_put(s, 18 + k, H.WATER, LIQUID, 8 - k)
	L.settle_fields(s)
	var rho: Array[int] = []
	var inv: Array[int] = []
	var leaders: Array[int] = []
	var slabs: Array[int] = []
	var words: Array[int] = []
	var want_slabs: Array[int] = []
	for k in range(1, 8):
		var c := 18 + k
		rho.append(s.rho[c])
		inv.append(s.inv_rho[c])
		leaders.append(s.dominant[c])
		slabs.append_array([s.cell_slab_amount[c * 9 + H.MERCURY], s.cell_slab_amount[c * 9 + H.WATER]])
		want_slabs.append_array([k * 131_072, (8 - k) * 131_072])
		words.append_array([s.cell_mass_hi[c], s.cell_mass_lo[c], s.mass[c]])
	var want_rho: Array[int] = [1_253_376, 1_867_776, 2_891_776, 4_325_376, 6_168_576, 8_421_376, 11_083_776]
	var want_inv: Array[int] = [54_827, 36_792, 23_763, 15_887, 11_140, 8160, 6200]
	var want_leaders: Array[int] = [H.WATER, H.WATER, H.WATER, H.WATER, H.MERCURY, H.MERCURY, H.MERCURY]
	var want_words: Array[int] = [306, 0, 1_253_376, 456, 0, 1_867_776, 706, 0, 2_891_776, 1056, 0, 4_325_376,
		1506, 0, 6_168_576, 2056, 0, 8_421_376, 2706, 0, 11_083_776]
	var ok := (rho == want_rho and inv == want_inv and leaders == want_leaders and slabs == want_slabs and words == want_words
		and L.sum_of(s.cell_slab_amount) == 7 * FixedMath.FRAC_ONE)
	var msg := "expected rho of 1 to 7 eighths of mercury under water = %s, inv_rho %s, the leading substances %s, each cell's [mercury slab, water slab] %s and [mass words, mass] %s, the bank's total seven cells; got %s, %s, %s, %s, %s, total %d" % [
		str(want_rho), str(want_inv), str(want_leaders), str(want_slabs), str(want_words), str(rho), str(inv), str(leaders), str(slabs),
		str(words), L.sum_of(s.cell_slab_amount)]
	return H.result("density_mercury_under_water_by_eighths", ok, msg)


static func _test_density_three_slabs() -> Dictionary:
	## S25 over three slabs (settling amendment 1, 5.5 and 8.9): 2 eighths
	## of mercury, 3 of water and 3 of oil in one cell read 1_739_980. A
	## 3x4 state over the fixture's ids and Oil (_slab_state: id 9,
	## density_q 838_860, sub_cap 10), the cell (1, 2) = 7 on the ring's
	## floor under the empty cell (1, 1), the oil laid first and the
	## mercury last, stages 1 to 3c. Water and oil tie at 393_216 q and
	## the tie is water's, the lower id, so water leads; the mercury,
	## pushed toward the floor, is held, and the oil, a rising liquid
	## under an AIR cell, is afloat: three slabs, cell_slab_amount[7 * 10
	## + 8 = 78] = 262_144, [74] = 393_216 and [79] = 393_216, lying by
	## density and not as laid: mercury, water, oil. Their tops are
	## 262_144, 655_360 and 1_048_576 of a total of 2^20, the floored
	## squares 262_144^2 >> 20 = 65_536, 655_360^2 >> 20 = 409_600 and
	## 2^20, the weights 65_536, 409_600 - 65_536 = 344_064 and 1_048_576
	## - 409_600 = 638_976 (they sum to 2^20), and the density
	## (14_155_776 * 65_536 + 1_048_576 * 344_064 + 838_860 * 638_976) >>
	## 20 = (927_712_935_936 + 360_777_252_864 + 536_011_407_360) >> 20 =
	## 1_824_501_596_160 >> 20 = 1_739_980 (.3). The mass sum is 2^20 *
	## 1_739_980 = 1_824_501_268_480 = 424 * 2^32 + 3_435_134_976, the low
	## word's pattern reading back as -859_832_320; mass and rho 1_739_980,
	## inv_rho 2^36 / 1_739_980 = 39_494 (.4). The function on the three
	## slabs alone reads the same. As built each of the three weighed as
	## water: 1_048_576. Break: R24 (that); the slabs by id (water,
	## mercury, oil: 4_197_580); in the order laid, the lightest lowest
	## (6_753_484); or the oil in the water's slab (1_867_776, two slabs).
	var s := _slab_state(3, 4)
	_put(s, 7, OIL, LIQUID, 3)
	_put(s, 7, H.WATER, LIQUID, 3)
	_put(s, 7, H.MERCURY, LIQUID, 2)
	L.settle_fields(s)
	var got: Array[int] = [s.dominant[7], s.cell_slab_amount[78], s.cell_slab_amount[74], s.cell_slab_amount[79],
		L.sum_of(s.cell_slab_amount)]
	got.append_array(_cell_words(s, 7))
	got.append(LiqDensity.rho_liquid(PackedInt32Array([262_144, 393_216, 393_216]), PackedInt32Array([14_155_776, 1_048_576, 838_860])))
	var expected: Array[int] = [H.WATER, 262_144, 393_216, 393_216, 1_048_576, 424, -859_832_320, 1_739_980, 1_739_980, 39_494, 1_739_980]
	var msg := "expected [the leading substance, the slabs of mercury, water and oil, the bank's total, the mass words, mass, rho, inv_rho, rho_liquid of the three slabs] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("density_three_slabs", got == expected, msg)


static func _test_rho_liquid_equal_slabs_either_order() -> Dictionary:
	## The tie of S25's order (settling amendment 1, 5.5's step 2 and 8.9;
	## the call C19): two slabs of one density_q read that density in
	## either order, since the weights are differences of the floored
	## squares and telescope across the two; so the tie rule (the lower
	## id lower) fixes one order for the device's walk and changes no
	## value. Driven on LiqDensity.rho_liquid directly, the slabs lowest
	## first: stage 3b lays no two slabs of one density from the
	## registry (a minority as dense as its leader pushes nowhere, is
	## never held and joins the leader's slab). Amounts 300_000 and
	## 700_000 of oil's density, 838_860, a total of 1_000_000. The
	## smaller lower: its top (300_000 << 20) / 1_000_000 = 314_572 (.8),
	## 314_572^2 = 98_955_543_184, >> 20 = 94_371; the weights 94_371 and
	## 1_048_576 - 94_371 = 954_205. The larger lower: its top (700_000 <<
	## 20) / 1_000_000 = 734_003 (.2), 734_003^2 = 538_760_404_009, >> 20
	## = 513_801; the weights 513_801 and 534_775. Either pair sums to
	## 2^20, so the density is (838_860 * 2^20) >> 20 = 838_860; the same
	## at the table's light edge, 131. With the floor of the difference
	## in place of the difference of the floors the second weight is
	## (2^40 - 98_955_543_184) >> 20 = 954_204 or (2^40 - 538_760_404_009)
	## >> 20 = 534_774, each pair a quantum short of 2^20, and the two
	## slabs read 838_859 and 130, under their one density. At these
	## amounts neither order's square is exact, so that form reads the
	## same in both; the amendment's 8.9 says the order moves the value in
	## it, and the pair 1 q and 1024 q of 838_860 shows it (Task A5's fix
	## round 1, after the review's check 6a), a total of 1025. The 1 q
	## lower: its top (1 << 20) / 1025 = 1023 (.001), 1023^2 = 1_046_529, >>
	## 20 = 0; the weights 0 and 2^20, the density 838_860. The 1024 q
	## lower: its top (1024 << 20) / 1025 = 1_047_552 = 1023 * 1024 (.999),
	## whose square is 1_046_529 * 2^20, >> 20 = 1_046_529 exactly; the
	## weights 1_046_529 and 2047, the density 838_860. Under the law
	## both orders read 838_860. The floor of the difference would read
	## 838_859 with the 1 q slab lower (its second weight (2^40 -
	## 1_046_529) >> 20 = 1_048_575, a quantum short, and 838_860 *
	## 1_048_575 >> 20 = 838_859) and 838_860 the other way (both of its
	## weights exact). As built the function is a stub that reads 0.
	## Break: the floor of the difference (838_859 and 130 in both orders
	## at 300_000 and 700_000; 838_859 with the 1 q slab lower and 838_860
	## the other way at 1 and 1024), or a weight from the amounts and not
	## from the tops.
	var oil_q := 838_860
	var got: Array[int] = [
		LiqDensity.rho_liquid(PackedInt32Array([300_000, 700_000]), PackedInt32Array([oil_q, oil_q])),
		LiqDensity.rho_liquid(PackedInt32Array([700_000, 300_000]), PackedInt32Array([oil_q, oil_q])),
		LiqDensity.rho_liquid(PackedInt32Array([300_000, 700_000]), PackedInt32Array([131, 131])),
		LiqDensity.rho_liquid(PackedInt32Array([700_000, 300_000]), PackedInt32Array([131, 131])),
		LiqDensity.rho_liquid(PackedInt32Array([1, 1024]), PackedInt32Array([oil_q, oil_q])),
		LiqDensity.rho_liquid(PackedInt32Array([1024, 1]), PackedInt32Array([oil_q, oil_q])),
	]
	var expected: Array[int] = [838_860, 838_860, 131, 131, 838_860, 838_860]
	var by_hand := (314_572 * 314_572 == 98_955_543_184 and 98_955_543_184 >> 20 == 94_371 and 734_003 * 734_003 == 538_760_404_009
		and 538_760_404_009 >> 20 == 513_801 and 94_371 + 954_205 == 1 << 20 and 513_801 + 534_775 == 1 << 20
		and (1 << 20) / 1025 == 1023 and 1023 * 1023 == 1_046_529 and 1_046_529 >> 20 == 0 and (1024 << 20) / 1025 == 1_047_552
		and 1_047_552 == 1023 * 1024 and (1_047_552 * 1_047_552) >> 20 == 1_046_529 and 1_046_529 + 2047 == 1 << 20
		and ((1 << 40) - 1_046_529) >> 20 == 1_048_575 and (oil_q * 1_048_575) >> 20 == 838_859)
	var msg := ("expected rho_liquid of two slabs of density 838_860 at 300_000 under 700_000 and at 700_000 under 300_000, of density 131 "
		+ "the same two ways, and of density 838_860 at 1 under 1024 and at 1024 under 1 = %s; got %s, by hand %s") % [str(expected), str(got),
		str(by_hand)]
	return H.result("rho_liquid_equal_slabs_either_order", got == expected and by_hand, msg)


static func _test_rho_liquid_weights_sum_to_one_at_three_quanta() -> Dictionary:
	## The rounding of S25's weight (settling amendment 1, 5.5's step 3
	## and the call C19): a slab's weight is the difference of the floored
	## squares of its top and its bottom, so a cell's weights sum to
	## FRAC_ONE exactly, the floored squares telescoping from 0 to 2^20.
	## Driven on LiqDensity.rho_liquid at the least total that has three
	## slabs, one quantum each of mercury, water and oil (14_155_776,
	## 1_048_576 and 838_860), a total of 3. The tops are (1 << 20) / 3 =
	## 349_525 (.3), (2 << 20) / 3 = 699_050 (.7) and (3 << 20) / 3 = 2^20;
	## 349_525^2 = 122_167_725_625, >> 20 = 116_508; 699_050^2 =
	## 488_670_902_500, >> 20 = 466_032; the weights 116_508, 466_032 -
	## 116_508 = 349_524 and 1_048_576 - 466_032 = 582_544, which sum to
	## 1_048_576. The sum is 14_155_776 * 116_508 + 1_048_576 * 349_524 +
	## 838_860 * 582_544 = 1_649_261_150_208 + 366_502_477_824 +
	## 488_672_859_840 = 2_504_436_487_872, >> 20 = 2_388_416 (.4). With
	## the floor of the difference the last weight is (2^40 -
	## 488_670_902_500) >> 20 = 582_543, the three sum to 1_048_575, the
	## sum is 838_860 less, 2_504_435_649_012, and the cell reads
	## 2_388_415 (.6). As built the function is a stub that reads 0.
	## Break: the floor of the difference (2_388_415), or the tops from a
	## division rounded up (349_526 and 699_051: 2_388_417).
	var got := LiqDensity.rho_liquid(PackedInt32Array([1, 1, 1]), PackedInt32Array([14_155_776, 1_048_576, 838_860]))
	var by_hand := (349_525 * 349_525 == 122_167_725_625 and 122_167_725_625 >> 20 == 116_508 and 699_050 * 699_050 == 488_670_902_500
		and 488_670_902_500 >> 20 == 466_032 and 116_508 + 349_524 + 582_544 == 1 << 20
		and 14_155_776 * 116_508 + 1_048_576 * 349_524 + 838_860 * 582_544 == 2_504_436_487_872
		and 2_504_436_487_872 >> 20 == 2_388_416 and (2_504_436_487_872 - 838_860) >> 20 == 2_388_415)
	var msg := "expected rho_liquid of one quantum each of mercury, water and oil = 2_388_416 (the weights 116_508, 349_524 and 582_544 summing to 2^20; the floor of the difference reads 2_388_415); got %d, by hand %s" % [
		got, str(by_hand)]
	return H.result("rho_liquid_weights_sum_to_one_at_three_quanta", got == 2_388_416 and by_hand, msg)


static func _test_density_light_edge_two_slabs() -> Dictionary:
	## N15's edge (settling amendment 1, 6.2 and the call C19): the slabs'
	## density is never under the lightest slab's density_q, which is what
	## stage 3c's bound on inv_rho leans on. A table of its own: the
	## fixture's ids, Thin (id 9, 125 ppm, density_q 131, the least a table
	## may hold) and a liquid of 126 ppm (id 10, floor(126 * 1.048576) =
	## 132); sub_cap 11. Directly: 1 q of the 132 under 524_288 q of the
	## 131, a total of 524_289: the lower slab's top is (1 << 20) /
	## 524_289 = 1, its floored square 0 and its weight 0; the upper's top
	## is 2^20 and its weight 2^20 - 0, so the density is (132 * 0 + 131 *
	## 2^20) >> 20 = 131; under 532_352 q the same. With the floor of the
	## difference the upper weight is (2^40 - 1) >> 20 = 2^20 - 1 and the
	## two read (131 * 1_048_575) >> 20 = 130, under the lightest slab.
	## Through stages 1 to 3c on a 4x3 state, the cells (1, 1) = 5 and (2,
	## 1) = 6 on the ring's floor: the 131 leads each, and the one quantum
	## of the 132, pushed toward the floor, is held and lies in its own
	## slab (cell_slab_amount[5 * 11 + 10 = 65] = 1, [64] = 524_288, [76]
	## = 1, [75] = 532_352). Cell 5: the mass sum 524_289 * 131 =
	## 68_681_859, the words (0, 68_681_859), mass 65 (65 * 2^20 =
	## 68_157_440), rho 68_157_440 / 524_289 = 129 (130 * 524_289 =
	## 68_157_570 is past it), inv_rho 2^36 / 129 = 532_709_121, the
	## header's bound to the quantum: a FLUID cell (524_289 >= 524_288)
	## keeps rho at least 129. Cell 6: 532_353 * 131 = 69_738_243, the
	## words (0, 69_738_243), mass 66 (66 * 2^20 = 69_206_016), rho
	## 69_206_016 / 532_353 = 130 (130 * 532_353 = 69_205_890), inv_rho
	## 2^36 / 130 = 528_611_359. At cell 5 the two roundings store the
	## same words (130 gives mass 65 too); cell 6 is where the other
	## rounding shows through the stage: 532_353 * 130 = 69_205_890 is
	## under 66 * 2^20, mass 65, rho 68_157_440 / 532_353 = 128, inv_rho
	## 2^29 = 536_870_912, past the bound, four of which pass stage 8's
	## signed word by one. As built the stage stores these same words
	## (the held quantum weighed as its leader, 131, by R24) with no slab
	## bank, and the function is a stub that reads 0. Break: the floor of
	## the difference (130 twice, and cell 6's rho 128, inv_rho 2^29).
	var props := L.thin_props()
	var thin := props.id_of("Thin")
	var heavier := props.add_ppm("Thin132", SubstanceDef.Phase.LIQUID, 126, 1_000_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	var s := LiquidState.new(4, 3, props.size())
	s.set_substance_table(props)
	s.obstacle = L.state(4, 3).obstacle
	var held_5 := _put(s, 5, heavier, LIQUID, 1, 1)
	_put(s, 5, thin, LIQUID, 1, 524_288)
	var held_6 := _put(s, 6, heavier, LIQUID, 1, 1)
	_put(s, 6, thin, LIQUID, 1, 532_352)
	L.settle_fields(s)
	var got: Array[int] = [thin, heavier, s.sub_cap, s.substance_density[thin], s.substance_density[heavier],
		LiqDensity.rho_liquid(PackedInt32Array([1, 524_288]), PackedInt32Array([132, 131])),
		LiqDensity.rho_liquid(PackedInt32Array([1, 532_352]), PackedInt32Array([132, 131])),
		s.dominant[5], s.cell_slab_amount[65], s.cell_slab_amount[64], s.dominant[6], s.cell_slab_amount[76], s.cell_slab_amount[75]]
	got.append_array(_cell_words(s, 5))
	got.append(s.type[5])
	got.append_array(_cell_words(s, 6))
	got.append(s.type[6])
	var expected: Array[int] = [9, 10, 11, 131, 132,
		131, 131,
		9, 1, 524_288, 9, 1, 532_352,
		0, 68_681_859, 65, 129, 532_709_121, LiquidConstants.TYPE_FLUID,
		0, 69_738_243, 66, 130, 528_611_359, LiquidConstants.TYPE_FLUID]
	var held := LiqBuoyancy.rests_in_medium(s, held_5) and LiqBuoyancy.rests_in_medium(s, held_6)
	var within := s.inv_rho[5] <= 532_709_121 and s.inv_rho[6] <= 532_709_121 and s.inv_rho[5] > 0 and s.inv_rho[6] > 0
	var by_hand := (524_289 * 131 == 68_681_859 and 532_353 * 131 == 69_738_243 and (1 << 36) / 129 == 532_709_121
		and (131 * 1_048_575) >> 20 == 130 and ((69_205_890 >> 20) << 20) / 532_353 == 128 and (1 << 36) / 128 == 1 << 29)
	var ok := got == expected and held and within and by_hand
	var msg := "expected [the ids of the 131 and the 132, sub_cap, their density_q; rho_liquid of 1 q of 132 under 524_288 q of 131 and under 532_352 q; each cell's leading substance and its two slabs; each cell's mass words, mass, rho, inv_rho and type] = %s with the quantum held in both cells and inv_rho at most 532_709_121; got %s, held %s, within %s, by hand %s" % [
		str(expected), str(got), str(held), str(within), str(by_hand)]
	return H.result("density_light_edge_two_slabs", ok, msg)


static func _test_mass_held_minority_lies_in_its_own_slab() -> Dictionary:
	## S25's held clause (settling amendment 1, 5.5's step 1): a liquid or
	## sediment particle that is not of its cell's leading substance and
	## that the support rule holds (LiqBuoyancy.rests_in_medium, as in
	## force: here a sinking one pushed toward an obstacle, and one on a
	## packed layer whose leader is not lighter than it) lies in its own
	## substance's slab and weighs as itself, placed where it lies; R24
	## hid its weight behind its cell's leader. A 5x5 state, particles of
	## SPAWN_AMOUNT_Q, stages 1 to 3c. Cell (1, 3) = 16, on the ring's
	## floor: three waters and a sand grain (KIND_SEDIMENT, density_q
	## 2_621_440): cell E of normalise_two_fills_bubble set on a floor.
	## Water leads; the grain is held: cell_slab_amount[16 * 9 + 2 = 146]
	## = 131_072 and [148] = 393_216, a total of 524_288. The sand's top
	## is (131_072 << 20) / 524_288 = 262_144, a quarter; its weight
	## 262_144^2 >> 20 = 65_536, the water's 983_040; the density
	## (2_621_440 * 65_536 + 1_048_576 * 983_040) >> 20 = 163_840 + 983_040
	## = 1_146_880 (water's and a sixteenth of the difference). The mass
	## sum 524_288 * 1_146_880 = 140 * 2^32, the words (140, 0), mass
	## 573_440, rho 573_440 * 2^20 / 524_288 = 1_146_880, inv_rho 2^36 /
	## 1_146_880 = 59_918 (.6). Cell (3, 2) = 13: seven waters and a
	## mercury particle over cell (3, 3) = 18, eight mercury particles: the
	## mercury does not fit the cell below (1_048_576 > 1_048_576 -
	## 131_072) and that cell's leader is not lighter than it, so the
	## layer holds it: [13 * 9 + 8 = 125] = 131_072 and [121] = 917_504;
	## an eighth of mercury under water, 1_048_576 + 204_800 = 1_253_376
	## (density_mercury_under_water_by_eighths), the words (306, 0),
	## inv_rho 54_827. The predicate reads true for the grain and for the
	## mercury. As built (R24) both cells read as water: (128, 0), mass
	## 524_288, rho 1_048_576, and (256, 0), 1_048_576. Break: R24 (those
	## figures), or every minority in the leader's slab (the same).
	var s := L.state(5, 5)
	_put(s, 16, H.WATER, LIQUID, 3)
	var grain := _put(s, 16, H.SAND, SEDIMENT, 1)
	_put(s, 13, H.WATER, LIQUID, 7)
	var drop := _put(s, 13, H.MERCURY, LIQUID, 1)
	_put(s, 18, H.MERCURY, LIQUID, 8)
	L.settle_fields(s)
	var got: Array[int] = [s.dominant[16], s.cell_slab_amount[146], s.cell_slab_amount[148]]
	got.append_array(_cell_words(s, 16))
	got.append_array([s.dominant[13], s.cell_slab_amount[125], s.cell_slab_amount[121]])
	got.append_array(_cell_words(s, 13))
	var expected: Array[int] = [
		H.WATER, 131_072, 393_216, 140, 0, 573_440, 1_146_880, 59_918,
		H.WATER, 131_072, 917_504, 306, 0, 1_253_376, 1_253_376, 54_827,
	]
	var held: Array[bool] = [LiqBuoyancy.rests_in_medium(s, grain), LiqBuoyancy.rests_in_medium(s, drop)]
	var ok := got == expected and held == [true, true]
	var msg := "expected, for the grain on the floor and for the mercury on a layer of mercury, [the leading substance, the minority's slab, the water's, the mass words, mass, rho, inv_rho] = %s with both held; got %s, held %s" % [
		str(expected), str(got), str(held)]
	return H.result("mass_held_minority_lies_in_its_own_slab", ok, msg)


static func _test_mass_unheld_minority_joins_the_leader() -> Dictionary:
	## S25's unheld clause (settling amendment 1, 5.5's step 1 and risk
	## 35): a liquid or sediment particle that is not of its cell's
	## leading substance and that nothing holds lies in the leading
	## substance's slab: it is on its way through the cell at the settle
	## stage's pace and weighs as the liquid it is passing through, where
	## R24 weighed it as itself. A 5x5 state, particles of
	## SPAWN_AMOUNT_Q, stages 1 to 3c. Cell E of normalise_two_fills_bubble,
	## (2, 1) = 7, three waters and a sand grain over the empty cell (2,
	## 2): the grain fits the cell below, nothing holds it:
	## cell_slab_amount[7 * 9 + 4 = 67] = 524_288 and [65] = 0, one slab:
	## the density 1_048_576, the mass sum 524_288 * 2^20 = 2^39, the
	## words (128, 0), mass 524_288, rho 1_048_576, inv_rho 65_536 (R24:
	## mass 720_896, rho 1_441_792). Cell (3, 1) = 8: seven waters and a
	## mercury particle over cell (3, 2) = 13, eight waters: the mercury
	## does not fit the cell below, but that layer's leader is lighter
	## than it and does not hold it: [8 * 9 + 4 = 76] = 1_048_576 and [80]
	## = 0, the words (256, 0), mass 1_048_576, rho 1_048_576, inv_rho
	## 65_536 (R24: 2_686_976). Cell (1, 1) = 6: seven waters and a mercury
	## particle over cell (1, 2) = 11, seven mercury particles, fill_all
	## 917_504: the mercury fits it (917_504 <= 1_048_576 - 131_072), so
	## the layer is not packed to it and does not hold it, though its
	## leader is mercury: [6 * 9 + 4 = 58] = 1_048_576 and [62] = 0, the
	## words (256, 0) (R24: 2_686_976 as cell 8). The predicate reads
	## false for the three. Break:
	## R24 (the figures above); every particle in its own slab (cell 7
	## reads 1_146_880, cells 8 and 6 1_253_376); or the layer clause
	## without the fit (cell 6 reads 1_253_376).
	var s := L.state(5, 5)
	_put(s, 7, H.WATER, LIQUID, 3)
	var grain := _put(s, 7, H.SAND, SEDIMENT, 1)
	_put(s, 8, H.WATER, LIQUID, 7)
	var over_water := _put(s, 8, H.MERCURY, LIQUID, 1)
	_put(s, 13, H.WATER, LIQUID, 8)
	_put(s, 6, H.WATER, LIQUID, 7)
	var over_room := _put(s, 6, H.MERCURY, LIQUID, 1)
	_put(s, 11, H.MERCURY, LIQUID, 7)
	L.settle_fields(s)
	var got: Array[int] = [s.dominant[7], s.cell_slab_amount[65], s.cell_slab_amount[67]]
	got.append_array(_cell_words(s, 7))
	got.append_array([s.dominant[8], s.cell_slab_amount[80], s.cell_slab_amount[76]])
	got.append_array(_cell_words(s, 8))
	got.append_array([s.dominant[6], s.cell_slab_amount[62], s.cell_slab_amount[58], s.fill_all[11]])
	got.append_array(_cell_words(s, 6))
	var expected: Array[int] = [
		H.WATER, 0, 524_288, 128, 0, 524_288, 1_048_576, 65_536,
		H.WATER, 0, 1_048_576, 256, 0, 1_048_576, 1_048_576, 65_536,
		H.WATER, 0, 1_048_576, 917_504, 256, 0, 1_048_576, 1_048_576, 65_536,
	]
	var held: Array[bool] = [LiqBuoyancy.rests_in_medium(s, grain), LiqBuoyancy.rests_in_medium(s, over_water),
		LiqBuoyancy.rests_in_medium(s, over_room)]
	var ok := got == expected and held == [false, false, false]
	var msg := "expected, for the grain over an empty cell, the mercury over a full cell of water and the mercury over a cell with room (its fill_all read too), [the leading substance, the minority's slab, the water's, the mass words, mass, rho, inv_rho] = %s with none held; got %s, held %s" % [
		str(expected), str(got), str(held)]
	return H.result("mass_unheld_minority_joins_the_leader", ok, msg)


static func _test_mass_rising_minority_afloat() -> Dictionary:
	## S25 for a rising minority (settling amendment 1, 5.5's step 1; the
	## afloat clause of the support rule, ruling R61): a liquid or
	## sediment particle lighter than its cell's leader, under an AIR
	## cell, is afloat, held, and lies in its own slab, the top one. A 6x5
	## state over the fixture's ids and Oil (_slab_state: id 9, 838_860,
	## sub_cap 10), the cells (x, 2) = 12 + x under (x, 1) = 6 + x,
	## particles of SPAWN_AMOUNT_Q, stages 1 to 3c. Column 1, cell 13:
	## five waters and three oils under the empty cell: the oil is afloat:
	## cell_slab_amount[13 * 10 + 4 = 134] = 655_360 and [139] = 393_216;
	## the water's top 655_360, its weight 655_360^2 >> 20 = 409_600, the
	## oil's 638_976; the density (1_048_576 * 409_600 + 838_860 * 638_976)
	## >> 20 = (429_496_729_600 + 536_011_407_360) >> 20 = 920_780 (.3);
	## the mass sum 2^20 * 920_780 = 965_507_809_280 = 224 * 2^32 +
	## 3_435_134_976, the low word reading back as -859_832_320; mass and
	## rho 920_780, inv_rho 2^36 / 920_780 = 74_631 (.8). Column 2, cell 14:
	## the same eight under cell 8, four waters (fill_all 524_288, FLUID
	## with room): the oil rises into it, nothing holds it, and it lies in
	## the water's slab: [144] = 1_048_576, [149] = 0, the words (256, 0),
	## 1_048_576, inv_rho 65_536. Column 3, cell 15: seven waters and an
	## ash grain (KIND_SEDIMENT, 524_288) under the empty cell: afloat:
	## [154] = 917_504, [153] = 131_072; the water's weight 917_504^2 >> 20
	## = 802_816, the ash's 245_760; the density (1_048_576 * 802_816 +
	## 524_288 * 245_760) >> 20 = 802_816 + 122_880 = 925_696, the words
	## (226, 0), inv_rho 2^36 / 925_696 = 74_235. Column 4, cell 16: one
	## water and seven mercury particles under the empty cell: the water
	## afloat: [168] = 917_504, [164] = 131_072, seven eighths of mercury
	## under water, 11_083_776, the words (2706, 0), inv_rho 6200. The
	## predicate reads true, false, true, true for the four tracers. As
	## built (R24) the outcomes are the other way about: the afloat ones
	## weighed as their leader (1_048_576, 1_048_576 and 14_155_776) and
	## column 2's oil as itself (131_072 * (5 * 1_048_576 + 3 * 838_860) =
	## 1_017_047_941_120, mass and rho 969_932). Break: R24 (those
	## figures), or the afloat clause dropped (columns 1, 3 and 4 read
	## 1_048_576, 1_048_576 and 14_155_776).
	var s := _slab_state(6, 5)
	var tracers: Array[int] = []
	_put(s, 13, H.WATER, LIQUID, 5)
	tracers.append(_put(s, 13, OIL, LIQUID, 3))
	_put(s, 14, H.WATER, LIQUID, 5)
	tracers.append(_put(s, 14, OIL, LIQUID, 3))
	_put(s, 8, H.WATER, LIQUID, 4)
	_put(s, 15, H.WATER, LIQUID, 7)
	tracers.append(_put(s, 15, H.ASH, SEDIMENT, 1))
	tracers.append(_put(s, 16, H.WATER, LIQUID, 1))
	_put(s, 16, H.MERCURY, LIQUID, 7)
	L.settle_fields(s)
	var got: Array[int] = [s.dominant[13], s.cell_slab_amount[134], s.cell_slab_amount[139]]
	got.append_array(_cell_words(s, 13))
	got.append_array([s.dominant[14], s.cell_slab_amount[144], s.cell_slab_amount[149]])
	got.append_array(_cell_words(s, 14))
	got.append_array([s.dominant[15], s.cell_slab_amount[154], s.cell_slab_amount[153]])
	got.append_array(_cell_words(s, 15))
	got.append_array([s.dominant[16], s.cell_slab_amount[168], s.cell_slab_amount[164]])
	got.append_array(_cell_words(s, 16))
	var expected: Array[int] = [
		H.WATER, 655_360, 393_216, 224, -859_832_320, 920_780, 920_780, 74_631,
		H.WATER, 1_048_576, 0, 256, 0, 1_048_576, 1_048_576, 65_536,
		H.WATER, 917_504, 131_072, 226, 0, 925_696, 925_696, 74_235,
		H.MERCURY, 917_504, 131_072, 2706, 0, 11_083_776, 11_083_776, 6200,
	]
	var held: Array[bool] = []
	for i in tracers:
		held.append(LiqBuoyancy.rests_in_medium(s, i))
	var ok := got == expected and held == [true, false, true, true] and s.type[8] == LiquidConstants.TYPE_FLUID
	var msg := "expected, for oil afloat on water, oil under a FLUID cell with room, ash afloat on water and water afloat on mercury, [the leading substance, the leader's slab, the tracer's, the mass words, mass, rho, inv_rho] = %s with the predicate [true, false, true, true]; got %s, predicate %s" % [
		str(expected), str(got), str(held)]
	return H.result("mass_rising_minority_afloat", ok, msg)


static func _gas_beside_cell(s: LiquidState, c: int) -> int:
	## Lays 2 eighths of mercury, 5 of water and one steam particle (an
	## eighth, KIND_GAS) in cell c; returns the steam's index.
	_put(s, c, H.MERCURY, LIQUID, 2)
	_put(s, c, H.WATER, LIQUID, 5)
	return _put(s, c, H.STEAM, GAS, 1)


static func _test_mass_gas_beside_two_slabs() -> Dictionary:
	## S25's gas clause (settling amendment 1, 5.5's step 4): a bubble is
	## not a layer of its cell. A live gas particle lays no slab and adds
	## its amount times the density R24 gives it, the leading substance's
	## where the one predicate holds it and its own where not, beside
	## fill_liquid times the slabs' density. A 5x4 state, the cells (1, 2)
	## = 11 and (3, 2) = 13 on the ring's floor, each 2 eighths of mercury,
	## 5 of water and a steam particle of an eighth; the cell over 11 is
	## made an obstacle, a lid, and the cell over 13 is empty. In each:
	## fill_liquid 917_504, fill_all 1_048_576, water leads, the mercury is
	## held by the floor: cell_slab_amount[c * 9 + 8] = 262_144 and [c * 9
	## + 4] = 655_360 (107 and 103; 125 and 121) and nothing of the steam.
	## The mercury's top is (262_144 << 20) / 917_504 = 299_593 (two
	## sevenths, .1), 299_593^2 = 89_755_965_649, >> 20 = 85_597, the
	## water's weight 1_048_576 - 85_597 = 962_979; the density (14_155_776
	## * 85_597 + 1_048_576 * 962_979) >> 20 = (1_211_691_958_272 +
	## 1_009_756_667_904) >> 20 = 2_221_448_626_176 >> 20 = 2_118_538 (.4);
	## the liquid's product 917_504 * 2_118_538 = 1_943_767_089_152. Cell
	## 11: the steam's push is toward the lid, held, so it loads water's
	## density: 131_072 * 1_048_576 = 2^37, the words (32, 0) after stage
	## 3b; after 3c the sum 2_081_206_042_624 = 484 * 2^32 +
	## 2_441_871_360, the low word reading back as -1_853_095_936; mass
	## 1_984_792 (.7), rho the same over a fill of 2^20, inv_rho 2^36 /
	## 1_984_792 = 34_623. Cell 13: the steam rises into the empty cell,
	## nothing holds it (gas is never afloat), so it loads its own: 131_072
	## * 629 = 82_444_288, the words (0, 82_444_288) after 3b; after 3c
	## 1_943_849_533_440 = 452 * 2^32 + 2_524_315_648, reading back as
	## -1_770_651_648; mass 1_853_799 (.4), rho the same, inv_rho 2^36 /
	## 1_853_799 = 37_069. As built (R24 for every kind) the held mercury
	## weighed as water: cell 11 read (256, 0), 1_048_576, and cell 13
	## (224, 82_444_288), 917_582. Break: the gas laid in the bank as a
	## liquid is (cell 11: the held steam a third slab on top, the slabs
	## reading 1_622_163; cell 13: the free steam in the water's slab,
	## 1_867_776; no gas word in either); the gas's two outcomes exchanged
	## (cell 11 loads 629, cell 13 2^20); or the slabs' density times
	## fill_all (2_118_538 and the gas's product over it).
	var s := L.state(5, 4)
	s.obstacle[6] = 1
	var held_steam := _gas_beside_cell(s, 11)
	var free_steam := _gas_beside_cell(s, 13)
	_to_ranked(s)
	LiqMass.run(s)
	var got: Array[int] = []
	for c: int in [11, 13]:
		got.append_array([s.dominant[c], s.fill_liquid[c], s.fill_all[c], s.cell_slab_amount[c * 9 + H.MERCURY],
			s.cell_slab_amount[c * 9 + H.WATER], s.cell_slab_amount[c * 9 + H.STEAM], s.cell_mass_hi[c], s.cell_mass_lo[c]])
	var bank_total := L.sum_of(s.cell_slab_amount)
	LiqDensity.run(s)
	got.append_array(_cell_words(s, 11))
	got.append_array(_cell_words(s, 13))
	var expected: Array[int] = [
		H.WATER, 917_504, 1_048_576, 262_144, 655_360, 0, 32, 0,
		H.WATER, 917_504, 1_048_576, 262_144, 655_360, 0, 0, 82_444_288,
		484, -1_853_095_936, 1_984_792, 1_984_792, 34_623,
		452, -1_770_651_648, 1_853_799, 1_853_799, 37_069,
	]
	var held: Array[bool] = [LiqBuoyancy.rests_in_medium(s, held_steam), LiqBuoyancy.rests_in_medium(s, free_steam)]
	var by_hand := (299_593 * 299_593 == 89_755_965_649 and 89_755_965_649 >> 20 == 85_597
		and (14_155_776 * 85_597 + 1_048_576 * 962_979) >> 20 == 2_118_538 and 917_504 * 2_118_538 == 1_943_767_089_152)
	var ok := got == expected and held == [true, false] and bank_total == 2 * 917_504 and by_hand
	var msg := "expected, for the cell under a lid and the cell under an empty one, [the leading substance, fill_liquid, fill_all, the slabs of mercury, water and steam, the mass words after stage 3b] and then each cell's [mass words, mass, rho, inv_rho] after stage 3c = %s, the steam held under the lid and not under the empty cell, the bank's total 1_835_008; got %s, held %s, total %d, by hand %s" % [
		str(expected), str(got), str(held), bank_total, str(by_hand)]
	return H.result("mass_gas_beside_two_slabs", ok, msg)


static func _test_mass_slab_bank_then_mass_words() -> Dictionary:
	## Where S25's steps run (settling amendment 1, 5.5's call C23): stage
	## 3b (LiqMass) adds each gas particle's product to the cell's two
	## mass words and each liquid or sediment particle's amount to its
	## slab's entry of cell_slab_amount, cleared with stage 1; stage 3c
	## (LiqDensity) forms the slabs' density and adds fill_liquid times it
	## to the mass words: each twin class leaves the buffers its device
	## stage leaves. A 6x4 state, whole arrays read after each stage; the
	## bank's entry is cell * 9 + substance, 216 entries. Cell (1, 2) =
	## 13, on the ring's floor under an empty cell: 2 eighths of mercury,
	## 5 of water and a free steam particle (mass_gas_beside_two_slabs'
	## cell 13): the entries [125] = 262_144 and [121] = 655_360, the
	## words (0, 82_444_288) after 3b, the steam's product alone, and
	## (452, -1_770_651_648) after 3c. Cell (2, 2) = 14: eight steam
	## particles, a cell of gas alone: no entry; each is of the leading
	## substance and loads its own density, 1_048_576 * 629 = 659_554_304,
	## the words (0, 659_554_304) after 3b and after 3c, no liquid being
	## added. Cell (3, 2) = 15: eight waters: [139] = 1_048_576, the words
	## (0, 0) after 3b and 2^40, (256, 0), after 3c. Cell (4, 1) = 10,
	## over the empty cell (4, 2) = 16: three waters and a sand grain that
	## nothing holds: its amount in the leader's entry, [94] = 524_288 and
	## [92] = 0, the words (0, 0) after 3b and 2^39, (128, 0), after 3c.
	## Before stage 1 the bank holds stale words: 99 in an entry of the
	## ring's cell 0 ([3]), in one of the empty cell 16 ([148]) and in
	## one of the cell of gas ([131]), cells with no liquid, whose slabs
	## stage 3c does not gather; stage 1 zeroes them, so the bank after
	## 3b is the four entries above and nothing else, stage 3c leaves it
	## as it is, and a second stage 1 leaves it 0 whole. As built no bank
	## is laid or cleared (the three 99s stand alone) and stage 3b stores
	## the liquids' products itself: after it the high words read 224, 256
	## and 176 in cells 13, 15 and 10 (R24: the held mercury as water, the
	## falling grain as itself). Break: form the liquid's product in stage
	## 3b (the high words after 3b are not 0); leave the bank out of stage
	## 1 (the 99s stand; a stale word in a cell with liquid makes its
	## slabs pass its liquid fill, which stage 3c's assert stops:
	## derived_fields_rewritten_and_unhashed); lay the unheld grain in its
	## own entry ([92] reads 131_072 and cell 10's words (140, 0)); or lay
	## the gas in the bank ([14 * 9 + 5 = 131] reads 1_048_576).
	var s := L.state(6, 4)
	_gas_beside_cell(s, 13)
	_put(s, 14, H.STEAM, GAS, 8)
	_put(s, 15, H.WATER, LIQUID, 8)
	_put(s, 10, H.WATER, LIQUID, 3)
	_put(s, 10, H.SAND, SEDIMENT, 1)
	for at: int in [3, 148, 131]:
		s.cell_slab_amount[at] = 99
	_to_ranked(s)
	LiqMass.run(s)
	var bank := s.cell_slab_amount.duplicate()
	var hi_3b := s.cell_mass_hi.duplicate()
	var lo_3b := s.cell_mass_lo.duplicate()
	LiqDensity.run(s)
	var want_bank := L.sparse(216, {125: 262_144, 121: 655_360, 139: 1_048_576, 94: 524_288})
	var want_hi_3b := L.sparse(24, {})
	var want_lo_3b := L.sparse(24, {13: 82_444_288, 14: 659_554_304})
	var want_hi := L.sparse(24, {13: 452, 15: 256, 10: 128})
	var want_lo := L.sparse(24, {13: -1_770_651_648, 14: 659_554_304})
	var after_3c := s.cell_slab_amount == want_bank and s.cell_mass_hi == want_hi and s.cell_mass_lo == want_lo
	var got_hi := s.cell_mass_hi.duplicate()
	var got_lo := s.cell_mass_lo.duplicate()
	LiqClear.run(s)
	var zeroed := s.cell_slab_amount == L.sparse(216, {})
	var ok := bank == want_bank and hi_3b == want_hi_3b and lo_3b == want_lo_3b and after_3c and zeroed
	var wrong := PackedStringArray()
	for at in range(mini(216, bank.size())):
		if bank[at] != want_bank[at]:
			wrong.append("cell_slab_amount[%d] %d, expected %d" % [at, bank[at], want_bank[at]])
	var msg := "expected after stage 3b the bank %s (216 entries, by its non-zero ones: 121, 125, 139, 94) and the mass words hi %s, lo %s; after stage 3c the same bank and the mass words hi %s, lo %s; the bank 0 after a second stage 1; got after 3b hi %s, lo %s, after 3c hi %s, lo %s, the bank kept and the words right after 3c %s, zeroed %s; wrong in the bank: %s" % [
		str(want_bank.slice(90, 150)), str(want_hi_3b), str(want_lo_3b), str(want_hi), str(want_lo), str(hi_3b), str(lo_3b),
		str(got_hi), str(got_lo), str(after_3c), str(zeroed), "; ".join(wrong)]
	return H.result("mass_slab_bank_then_mass_words", ok, msg)


static func _test_density_dead_particles_lay_no_slab() -> Dictionary:
	## A dead particle is absent to S25 (the plan amendment's Review
	## Focus; ruling R10: amount 0, waiting for the boundary's
	## compaction): it lays no slab and joins no sum, and a cell whose
	## liquid is all dead particles has no liquid fill, no slab and no
	## division. A 5x4 state, the cells (1, 2) = 11, (2, 2) = 12 and (3,
	## 2) = 13 on the ring's floor, stages 1 to 3c; 180 bank entries. Cell
	## 11: a dead water and a dead mercury particle alone: fill_liquid 0,
	## fill_all 0, no leading substance, every word 0 and the type AIR;
	## two stale 7s laid in its bank entries ([11 * 9 + 4 = 103] and
	## [107]) before stage 1 are zeroed and nothing is laid there, and
	## stage 3c, which gathers the slabs of a cell with fill_liquid above
	## 0 alone, forms no total for it. Cell 12: a live water particle of
	## an eighth with a dead mercury and a dead sand particle: one slab,
	## [12 * 9 + 4 = 112] = 131_072, the mercury's entry [116] and the
	## sand's [110] 0; 131_072 * 2^20 = 2^37, the words (32, 0), mass
	## 131_072, rho 1_048_576, inv_rho 65_536, as a cell of water alone.
	## Cell 13: a live steam particle of an eighth and a dead water
	## particle: fill_liquid 0, so the cell is gas alone, led by steam: no
	## entry; 131_072 * 629 = 82_444_288, the words (0, 82_444_288), mass
	## 78, rho 78 * 2^20 / 131_072 = 624, inv_rho 2^36 / 624 = 110_127_366.
	## The bank is the one entry. As built no bank is laid or cleared:
	## the two 7s stand and [112] reads 0 (the cells' other words are the
	## same). Break: gather the slabs of every cell (cell 11's total is
	## 0: a division by zero), lay a slab for a particle by its presence
	## (cell 12 would hold three slabs), or leave the bank out of stage 1
	## (the 7s stand).
	var s := L.state(5, 4)
	_put(s, 11, H.WATER, LIQUID, 1, 0)
	_put(s, 11, H.MERCURY, LIQUID, 1, 0)
	_put(s, 12, H.MERCURY, LIQUID, 1, 0)
	_put(s, 12, H.WATER, LIQUID, 1)
	_put(s, 12, H.SAND, SEDIMENT, 1, 0)
	_put(s, 13, H.WATER, LIQUID, 1, 0)
	_put(s, 13, H.STEAM, GAS, 1)
	s.cell_slab_amount[103] = 7
	s.cell_slab_amount[107] = 7
	L.settle_fields(s)
	var got: Array[int] = [s.live, s.fill_liquid[11], s.fill_all[11], s.dominant[11], s.type[11]]
	got.append_array(_cell_words(s, 11))
	got.append_array([s.fill_liquid[12], s.dominant[12]])
	got.append_array(_cell_words(s, 12))
	got.append_array([s.fill_liquid[13], s.fill_all[13], s.dominant[13]])
	got.append_array(_cell_words(s, 13))
	var expected: Array[int] = [
		7, 0, 0, 0, LiquidConstants.TYPE_AIR, 0, 0, 0, 0, 0,
		131_072, H.WATER, 32, 0, 131_072, 1_048_576, 65_536,
		0, 131_072, H.STEAM, 0, 82_444_288, 78, 624, 110_127_366,
	]
	var want_bank := L.sparse(180, {112: 131_072})
	var ok := got == expected and s.cell_slab_amount == want_bank
	var msg := "expected [the particles held; the all-dead cell's fill_liquid, fill_all, leading substance, type, mass words, mass, rho, inv_rho; the cell of a live water and two dead particles: fill_liquid, leader and the five words; the cell of a live steam and a dead water: fill_liquid, fill_all, leader and the five words] = %s and the bank the one entry [112] = 131_072; got %s, the bank's non-zero total %d, [103] %d, [107] %d, [112] %d" % [
		str(expected), str(got), L.sum_of(s.cell_slab_amount), s.cell_slab_amount[103], s.cell_slab_amount[107], s.cell_slab_amount[112]]
	return H.result("density_dead_particles_lay_no_slab", ok, msg)


static func _test_density_one_quantum_slab() -> Dictionary:
	## The least liquid a cell can hold (the plan amendment's Review
	## Focus): one quantum of liquid has a slab total of 1 and S25
	## divides by it. A 5x5 state, stages 1 to 3c. Cell (1, 3) = 16, on
	## the ring's floor under cell (1, 2) = 11, a cell of gas (eight
	## steam particles of an eighth): one particle of 1 q of water: it
	## leads its cell, cell_slab_amount[16 * 9 + 4 = 148] = 1; the top is
	## (1 << 20) / 1 = 2^20, the weight 2^20 and the density 1_048_576;
	## the mass sum 1 * 1_048_576, the words (0, 1_048_576), mass 1, rho 1
	## * 2^20 / 1 = 1_048_576, inv_rho 65_536, the type AIR. Cell (2, 3) =
	## 17, on the floor under cell (2, 2) = 12, eight steam particles: 1 q
	## of mercury and 1 q of water: the tie is water's, the mercury is
	## held by the floor, two slabs of a quantum, [17 * 9 + 8 = 161] = 1
	## and [157] = 1, a total of 2: the mercury's top (1 << 20) / 2 =
	## 524_288, its weight 524_288^2 >> 20 = 262_144, the water's 786_432;
	## the density (14_155_776 * 262_144 + 1_048_576 * 786_432) >> 20 =
	## 3_538_944 + 786_432 = 4_325_376; the mass sum 2 * 4_325_376 =
	## 8_650_752, the words (0, 8_650_752), mass 8 (8.25), rho 8 * 2^20 /
	## 2 = 4_194_304, inv_rho 2^36 / 2^22 = 16_384. Cell (3, 2) = 13,
	## under the empty cell (3, 1): 1 q of mercury in eight steam
	## particles of an eighth: the liquid leads however little of it
	## there is (S19), [13 * 9 + 8 = 125] = 1, a slab total of 1 and the
	## density 14_155_776; the steam rises into the empty cell, nothing
	## holds it and it loads its own density: 1_048_576 * 629 + 1 *
	## 14_155_776 = 673_710_080, the words (0, 673_710_080), mass 642
	## (.5), rho 642 * 2^20 / 1_048_577 = 641, inv_rho 2^36 / 641 =
	## 107_206_671, the type FLUID. As built cell 17's mercury weighed as
	## water (2 * 1_048_576: mass 2, rho 1_048_576) and no bank is laid;
	## cells 16 and 13 store the same words. Break: R24 (that); divide by
	## fill_all in place of the liquid's total (cell 13: 14_155_776 << 20
	## over 1_048_577); or skip a total under some least amount (cell 16
	## reads 0).
	var s := L.state(5, 5)
	_put(s, 11, H.STEAM, GAS, 8)
	_put(s, 16, H.WATER, LIQUID, 1, 1)
	_put(s, 12, H.STEAM, GAS, 8)
	_put(s, 17, H.MERCURY, LIQUID, 1, 1)
	_put(s, 17, H.WATER, LIQUID, 1, 1)
	_put(s, 13, H.STEAM, GAS, 8)
	_put(s, 13, H.MERCURY, LIQUID, 1, 1)
	L.settle_fields(s)
	var got: Array[int] = [s.fill_liquid[16], s.dominant[16], s.type[16]]
	got.append_array(_cell_words(s, 16))
	got.append_array([s.fill_liquid[17], s.dominant[17]])
	got.append_array(_cell_words(s, 17))
	got.append_array([s.fill_liquid[13], s.fill_all[13], s.dominant[13], s.type[13]])
	got.append_array(_cell_words(s, 13))
	var expected: Array[int] = [
		1, H.WATER, LiquidConstants.TYPE_AIR, 0, 1_048_576, 1, 1_048_576, 65_536,
		2, H.WATER, 0, 8_650_752, 8, 4_194_304, 16_384,
		1, 1_048_577, H.MERCURY, LiquidConstants.TYPE_FLUID, 0, 673_710_080, 642, 641, 107_206_671,
	]
	var want_bank := L.sparse(225, {148: 1, 161: 1, 157: 1, 125: 1})
	var ok := got == expected and s.cell_slab_amount == want_bank
	var msg := "expected [one quantum of water: fill_liquid, leader, type, mass words, mass, rho, inv_rho; a quantum of mercury and one of water: fill_liquid, leader and the five words; a quantum of mercury in a cell of steam: fill_liquid, fill_all, leader, type and the five words] = %s and the bank the four entries of 1 q ([148], [161], [157], [125]); got %s, the bank's total %d" % [
		str(expected), str(got), L.sum_of(s.cell_slab_amount)]
	return H.result("density_one_quantum_slab", ok, msg)


static func _test_slab_order_density_falling_id_rising() -> Dictionary:
	## The order of slabs is the table's (settling amendment 1, 5.5's
	## step 2 and the call C21; the plan amendment's Review Focus, "a
	## table that is not the registry's"): LiquidState.slab_order holds
	## the sub_cap ids by density_q falling and the id rising on a tie,
	## formed once by set_substance_table, and stage 3c walks a cell's
	## bank in it, gathering the entries above 0, so an unused id
	## (density_q 0, at the order's end) is never a slab. A table of its
	## own: the fixture's nine ids (0 none 0, 1 air 1258, 2 sand
	## 2_621_440, 3 ash 524_288, 4 water 1_048_576, 5 steam 629, 6 iron
	## 8_252_293, 7 gravel 2_306_867, 8 mercury 14_155_776), 9 Oil
	## 838_860, 10 Void, a solid of density 0 that nothing carries, and 11
	## Twin, a liquid of water's 1_048_576; sub_cap 12. The order: 8, 6, 2,
	## 7, then water and Twin, one density, the lower id first, 4, 11,
	## then 9, 3, 1, 5, and the two of density 0, 0 before 10. Over the
	## fixture's nine alone it is 8, 6, 2, 7, 4, 3, 1, 5, 0. Setting the
	## table again forms the same twelve, no more. Through stages 1 to
	## 3c on a 4x4 state, the cells (1, 2) = 9 and (2, 2) = 10 on the
	## ring's floor under empty cells. Cell 9, the Twin laid first: 4
	## eighths of mercury, 2 of water and 2 of Twin: mercury leads and
	## both light liquids are afloat, three slabs, two of one density:
	## cell_slab_amount[9 * 12 + 8 = 116] = 524_288, [112] = 262_144 and
	## [119] = 262_144. The mercury's weight is 524_288^2 >> 20 = 262_144,
	## the water's 786_432^2 >> 20 - 262_144 = 589_824 - 262_144 = 327_680
	## and the Twin's 1_048_576 - 589_824 = 458_752; the density
	## (14_155_776 * 262_144 + 1_048_576 * (327_680 + 458_752)) >> 20 =
	## 3_538_944 + 786_432 = 4_325_376, as four eighths of mercury under
	## one liquid: the order within the tie changes no value. The words
	## (1056, 0), mass and rho 4_325_376, inv_rho 15_887. Cell 10: 5
	## eighths of Twin and 3 of water: Twin leads, and the water, as dense
	## as its leader, pushes nowhere, is not held and lies in the leader's
	## slab: [10 * 12 + 11 = 131] = 1_048_576 and [124] = 0, one slab, the
	## words (256, 0), 1_048_576, inv_rho 65_536. The bank is those four
	## entries of its 16 * 12 = 192. As built the order is not formed (the
	## field's twelve zeros) and R24 weighs cell 9's afloat liquids as
	## mercury (14_155_776). Break: walk the bank by id (cell 9: water
	## under mercury under Twin, 7_602_176); order by density rising (the
	## light pair under the mercury, 10_878_976); put the higher id first
	## on a tie (the order reads ..., 11, 4, ...); or sort by a quotient
	## of densities, which the unused ids' 0 would divide.
	var props := L.props()
	var oil := props.add_ppm("Oil", SubstanceDef.Phase.LIQUID, 800_000, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	var unused := props.add_ppm("Void", SubstanceDef.Phase.SOLID, 0, 0, 0, 0, Color.WHITE, 0)
	var twin := props.add_ppm("Twin", SubstanceDef.Phase.LIQUID, 1_000_000, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	var s := LiquidState.new(4, 4, props.size())
	s.set_substance_table(props)
	s.obstacle = L.state(4, 4).obstacle
	var first_order := s.slab_order.duplicate()
	s.set_substance_table(props)
	_put(s, 9, twin, LIQUID, 2)
	_put(s, 9, H.WATER, LIQUID, 2)
	_put(s, 9, H.MERCURY, LIQUID, 4)
	_put(s, 10, H.WATER, LIQUID, 3)
	_put(s, 10, twin, LIQUID, 5)
	L.settle_fields(s)
	var want_order := PackedInt32Array([8, 6, 2, 7, 4, 11, 9, 3, 1, 5, 0, 10])
	var want_fixture := PackedInt32Array([8, 6, 2, 7, 4, 3, 1, 5, 0])
	var densities: Array[int] = []
	for id in want_order:
		densities.append(s.substance_density[id])
	var want_densities: Array[int] = [14_155_776, 8_252_293, 2_621_440, 2_306_867, 1_048_576, 1_048_576, 838_860, 524_288, 1258, 629, 0, 0]
	var got: Array[int] = [oil, unused, twin, s.sub_cap, s.dominant[9], s.dominant[10]]
	got.append_array(_cell_words(s, 9))
	got.append_array(_cell_words(s, 10))
	var expected: Array[int] = [9, 10, 11, 12, H.MERCURY, 11,
		1056, 0, 4_325_376, 4_325_376, 15_887,
		256, 0, 1_048_576, 1_048_576, 65_536]
	var want_bank := L.sparse(192, {116: 524_288, 112: 262_144, 119: 262_144, 131: 1_048_576})
	var fixture_order := L.state(3, 3).slab_order
	var ok := (first_order == want_order and s.slab_order == want_order and fixture_order == want_fixture and densities == want_densities
		and got == expected and s.cell_slab_amount == want_bank)
	var msg := "expected slab_order %s over the table of twelve (the densities in that order %s), formed once and the same when the table is set again, and %s over the fixture's nine; [the ids of Oil, Void and Twin, sub_cap, the leading substances of the two cells, each cell's mass words, mass, rho, inv_rho] = %s and the bank's four entries [116], [112], [119], [131]; got the order %s then %s, the fixture's %s, densities %s, %s, the bank's total %d" % [
		str(want_order), str(want_densities), str(want_fixture), str(expected), str(first_order), str(s.slab_order), str(fixture_order),
		str(densities), str(got), L.sum_of(s.cell_slab_amount)]
	return H.result("slab_order_density_falling_id_rising", ok, msg)


static func _derived_twin(laid: bool) -> LiquidTwinSolver:
	## The scene of derived_fields_rewritten_and_unhashed: a 6x5 bare twin
	## (run seed 1, the skip off) over the fixture's substances with the
	## ring as its mask and, when laid, eighths at rest on the slots of
	## LiquidTestHelpers.lay, the lighter laid first. The floor row: cell
	## (1, 3) = 19 five of water and three of mercury, 20 three of water
	## and five of mercury, 21 eight of water, 22 a steam particle, five of
	## water and two of mercury. Over them: cell (1, 2) = 13 three of
	## water, 14 two of water and a sand grain, 15 two of water and one of
	## mercury; (4, 2) = 16 empty.
	var solver := LiquidTwinSolver.new()
	solver.setup(6, 5, L.props(), 1)
	solver.set_obstacles(L.state(6, 5).obstacle)
	solver.skip_enabled = false
	if not laid:
		return solver
	var s := solver.state
	L.lay(s, 19, H.WATER, LIQUID, L._eighths(5))
	L.lay(s, 19, H.MERCURY, LIQUID, L._eighths(3))
	L.lay(s, 20, H.WATER, LIQUID, L._eighths(3))
	L.lay(s, 20, H.MERCURY, LIQUID, L._eighths(5))
	L.lay(s, 21, H.WATER, LIQUID, L._eighths(8))
	L.lay(s, 22, H.STEAM, GAS, L._eighths(1))
	L.lay(s, 22, H.WATER, LIQUID, L._eighths(5))
	L.lay(s, 22, H.MERCURY, LIQUID, L._eighths(2))
	L.lay(s, 13, H.WATER, LIQUID, L._eighths(3))
	L.lay(s, 14, H.WATER, LIQUID, L._eighths(2))
	L.lay(s, 14, H.SAND, SEDIMENT, L._eighths(1))
	L.lay(s, 15, H.WATER, LIQUID, L._eighths(2))
	L.lay(s, 15, H.MERCURY, LIQUID, L._eighths(1))
	return solver


static func _fill_derived(s: LiquidState, value: int) -> void:
	## Every word of the four derived fields of amendment 1 set to value.
	s.rest_liquid.fill(value)
	s.p_air.fill(value)
	s.cell_sub_condensed.fill(value)
	s.cell_slab_amount.fill(value)


static func _derived_of(s: LiquidState) -> Array[PackedInt32Array]:
	## Copies of the four derived fields: rest_liquid, p_air,
	## cell_sub_condensed, cell_slab_amount.
	return [s.rest_liquid.duplicate(), s.p_air.duplicate(), s.cell_sub_condensed.duplicate(), s.cell_slab_amount.duplicate()]


static func _same_run(a: LiquidTwinSolver, b: LiquidTwinSolver) -> bool:
	## Whether two twins hold the same particles, the same pressure and
	## the same hash.
	var words := a.state.live * LiquidConstants.PARTICLE_WORDS
	return (a.state.live == b.state.live and a.state.particles.slice(0, words) == b.state.particles.slice(0, words)
		and a.state.p == b.state.p and a.state_hash() == b.state_hash())


static func _test_derived_fields_rewritten_and_unhashed() -> Dictionary:
	## The four derived fields of the settling design's amendment 1
	## (rest_liquid of S21, p_air of S22, cell_sub_condensed of S19 and
	## cell_slab_amount of S25; its section 7 and the plan amendment's
	## Review Focus, "a state loaded from a save, or edited between
	## substeps") are not state: the save does not hold them, they may
	## hold anything when a substep begins, every one is written before
	## it is read in the substep, and the hash does not see them. Three
	## twins of one scene (_derived_twin), the skip off. (a) Twin B has
	## the four fields filled with 7 before its first substep; twin A is
	## untouched. The fill does not move the hash, and after one substep
	## the two hold the same particles, the same pressure, the same hash
	## and the same four fields. (b) The fields after that substep are
	## those of the scene as laid (stages 1 to 3c run first and nothing
	## after them writes a derived field), by hand, the entries cell * 9
	## + substance over 30 cells:
	##   cell_sub_condensed: every liquid and sediment particle under its
	##   own substance: 19 water [175] 655_360, mercury [179] 393_216; 20
	##   [184] 393_216, [188] 655_360; 21 [193] 1_048_576; 22 [202]
	##   655_360, [206] 262_144 (its steam is in neither bank); 13 [121]
	##   393_216; 14 water [130] 262_144, sand [128] 131_072; 15 water
	##   [139] 262_144, mercury [143] 131_072.
	##   cell_slab_amount: the same but for cell 15, whose mercury lies
	##   over cell 21, a full layer of water, lighter than it: nothing
	##   holds it and its eighth is in the leader's entry, [139] 393_216
	##   and [143] 0. The others are held or lead: 19's and 22's mercury
	##   by the floor, 20's water afloat under cell 14 (393_216, an AIR
	##   cell), 14's sand on cell 20, which it does not fit and whose
	##   leader, mercury, is not lighter.
	##   rest_liquid: every liquid and sediment particle is laid at rest:
	##   1_048_576 in cells 19, 20 and 21, 917_504 in 22, 393_216 in 13,
	##   14 and 15.
	##   p_air: the AIR cells that hold liquid at rest over a FLUID cell,
	##   13, 14 and 15, each ((393_216 * 3276) << 16) / 524_288 =
	##   161_021_952 over its inv_rho. Cells 13 and 15 read as water
	##   (15's one slab), 65_536: 2457. Cell 14, a third of sand under
	##   water: the sand's top (131_072 << 20) / 393_216 = 349_525, its
	##   weight 349_525^2 >> 20 = 116_508, the water's 932_068, the
	##   density (2_621_440 * 116_508 + 1_048_576 * 932_068) >> 20 =
	##   1_282_762_866_688 >> 20 = 1_223_338; the mass sum 393_216 *
	##   1_223_338 = 481_036_075_008, mass 458_751, rho 458_751 * 2^20 /
	##   393_216 = 1_223_336, inv_rho 2^36 / 1_223_336 = 56_173; p_air
	##   161_021_952 / 56_173 = 2866. Every other cell 0.
	## (c) B is saved after its first substep (the save's keys are live,
	## p, particles, spawns_taken, spigot and tick: no derived field) and
	## loaded into a fresh twin C, whose four fields are then filled with
	## 7 too; A and C run the second substep and hold the same particles,
	## pressure, hash and four fields. The scene is not at rest: the hash
	## after the two substeps is not the hash as laid. As built the slab
	## bank is written and cleared by nothing: A's stays 0 and B's 7, so
	## (a) fails on that field and (b) on its values, and on p_air's,
	## where R24 weighs cell 14's held sand as water (2457) and cell 15's
	## falling mercury as itself (12_694). Break: leave a field
	## out of stage 1's zeroing or out of its stage's store (B's and C's
	## differ from A's, or a stage reads the stale words: the bank's 7s
	## make a cell's slabs pass its liquid fill); fold a derived field
	## into the hash (the fill moves it); or save one.
	var a := _derived_twin(true)
	var b := _derived_twin(true)
	var hash_laid := a.state_hash()
	var laid := a.state.live
	_fill_derived(b.state, 7)
	var unhashed := b.state_hash() == hash_laid
	a.run_substeps(0, 1)
	b.run_substeps(0, 1)
	var derived := _derived_of(a.state)
	var first_same := derived == _derived_of(b.state) and _same_run(a, b)
	var want_condensed := L.sparse(270, {175: 655_360, 179: 393_216, 184: 393_216, 188: 655_360, 193: 1_048_576, 202: 655_360,
		206: 262_144, 121: 393_216, 130: 262_144, 128: 131_072, 139: 262_144, 143: 131_072})
	var want_bank := L.sparse(270, {175: 655_360, 179: 393_216, 184: 393_216, 188: 655_360, 193: 1_048_576, 202: 655_360,
		206: 262_144, 121: 393_216, 130: 262_144, 128: 131_072, 139: 393_216})
	var want_rest := L.sparse(30, {19: 1_048_576, 20: 1_048_576, 21: 1_048_576, 22: 917_504, 13: 393_216, 14: 393_216, 15: 393_216})
	var want_p_air := L.sparse(30, {13: 2457, 14: 2866, 15: 2457})
	var want: Array[PackedInt32Array] = [want_rest, want_p_air, want_condensed, want_bank]
	var by_hand: Array[bool] = []
	for k in range(4):
		by_hand.append(derived[k] == want[k])
	var data := b.save()
	var keys := PackedStringArray()
	for key: String in data.keys():
		keys.append(key)
	keys.sort()
	var c := _derived_twin(false)
	c.load(data)
	_fill_derived(c.state, 7)
	a.run_substeps(1, 1)
	c.run_substeps(1, 1)
	var second_same := _derived_of(a.state) == _derived_of(c.state) and _same_run(a, c)
	var moved := a.state_hash() != hash_laid
	var want_keys := PackedStringArray(["live", "p", "particles", "spawns_taken", "spigot", "tick"])
	var ok := (unhashed and first_same and by_hand == [true, true, true, true] and keys == want_keys and second_same and moved
		and a.substeps_run() == 2 and c.substeps_run() == 1 and laid == 41)
	var msg := "expected the hash unmoved by filling the four derived fields with 7, the filled twin equal to the untouched one after a substep (particles, pressure, hash, the four fields), the fields then [rest_liquid, p_air, cell_sub_condensed, cell_slab_amount] as laid by hand, the save's keys %s, a twin loaded from the save and filled with 7 equal to the untouched one after the second substep, and the scene moved; got unhashed %s, first equal %s, by hand %s, keys %s, second equal %s, moved %s, particles laid %d (41); rest_liquid %s, p_air %s, the bank's entries 121 to 143 %s" % [
		str(want_keys), str(unhashed), str(first_same), str(by_hand), str(keys), str(second_same), str(moved), laid,
		str(derived[0]), str(derived[1]), str(derived[3].slice(121, 144))]
	return H.result("derived_fields_rewritten_and_unhashed", ok, msg)
