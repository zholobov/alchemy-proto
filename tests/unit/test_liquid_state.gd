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
## weighs as its medium there.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const CAP := LiquidConstants.VEL_CAP_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const SEDIMENT := LiquidConstants.KIND_SEDIMENT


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
		_test_mass_supported_loads_medium(),
		_test_mass_afloat_loads_medium(),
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
	## heat_capacity_q 1_048_576 and mercury's (id 8) 14_155_776, 157_286 and
	## 34_603, the quanta of CellTestHelpers.make_props; no particle, so
	## particles and cell_particles are empty and live is 0; the changed
	## flags are two zeros with flag 0; the per-substance amount scratch of
	## ruling R23 holds cell_count * sub_cap entries like the escaped sums
	## and the dominant substance one per cell; the boundary merge's eight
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
		s.fill_liquid, s.fill_all, s.mass, s.rho, s.inv_rho, s.type, s.obstacle, s.div, s.p, s.p_next, s.dominant]
	var escaped_arrays: Array[PackedInt32Array] = [s.escaped_amount, s.escaped_energy_lo, s.escaped_energy_hi,
		s.cell_sub_amount]
	var table_arrays: Array[PackedInt32Array] = [s.substance_density, s.substance_viscosity, s.substance_capacity]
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
	var msg := "expected [width, height, cell_count, sub_cap, u, v, cell_start, cell_particles, particles, live, changed size, changed sum, flag, water's three quanta, mercury's three, obstacle sum, obstacle[0], obstacle[7], u_index(2, 1), v_index(2, 1), merge_index(7, 4, 2)] = %s with the 5 u, 5 v, 20 cell, 4 per-substance, 3 table and 8 merge arrays sized 28, 30, 24, 216, 9 and 648 (the 20 cell arrays count the mass sum's two words, the viscosity sum's three and the dominant substance; the per-substance arrays are the three escaped sums and the amount scratch); got %s, sized %s" % [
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
	## mass sum is stage 3b's): after stages 3 and 3b they read 131_072 *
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
	## read (32, 0) before stage 3b), or clear the escaped sums in
	## LiqClear.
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
	got.append_array([s.cell_mass_hi[5], s.cell_mass_lo[5], L.sum_of(s.cell_mass_hi), L.sum_of(s.cell_mass_lo)])
	var expected: Array[int] = [36_864, 12_288, 12_288, 4096, 65_536,
		36_864_000, 12_288_000, 12_288_000, 4_096_000, 65_536_000, 0,
		4096, 12_288, 12_288, 36_864, 65_536, 0, 0,
		131_072, 131_072, 0, 0, 12_345, 0, 9, -1_718_091_776, 131_072,
		131_072, 131_072, 0, 0, 12_345, 0, 9, -1_718_091_776, 131_072,
		7, 0,
		32, 0, 32, 0]
	s.clear_escaped()
	var ok := got == expected and s.escaped_amount[3] == 0
	var msg := "expected [u weights 6, 7, 11, 12 and their sum, u products and their sums, v weights 4, 5, 8, 9 and the sums, cell 5's nine sum words, the nine cell totals, the kept escaped sum, the cleared flag] = %s and the escaped sum 0 after clear_escaped; got %s and %d" % [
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
	## TYPE_FLUID; the grain is a minority over the empty cell D, not
	## supported, so its own density counts: mass = 393_216 + ((131_072 *
	## 2_621_440) >> 20) = 393_216 + 327_680 = 720_896, rho = 720_896 * 2^20
	## / 524_288 = 1_441_792, inv_rho
	## = 2^36 / 1_441_792 = 47_662 (1_441_792 * 47_662 = 68_718_690_304,
	## 786_432 under 2^36); its viscosity sum is the water's alone, 3 *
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
	## in cell_visc_w (1_048_576 and 524_288), or load every minority with
	## the medium's density (cell A reads 1_048_576, cell E 524_288).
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
		524_288, 524_288, 720_896, 1_441_792, 47_662, LiquidConstants.TYPE_FLUID,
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
	## against. A 5x5 state (sub_cap 9), every particle at its cell's
	## centre, stages 1 to 3. Cell A = (1, 1) = 6: seven waters and a steam
	## bubble of SPAWN_AMOUNT_Q: cell_sub_amount[6 * 9 + 4 = 58] = 917_504
	## and [6 * 9 + 5 = 59] = 131_072, dominant WATER (4). Cell B = (2, 1) =
	## 7: four waters and four mercury particles, 524_288 each at [67] and
	## [71]: a tie, the lower id, WATER. Cell C = (1, 2) = 11: empty, every
	## entry 0 ([11 * 9 + 4 = 103] among them), dominant 0. Cell D = (2, 2)
	## = 12: three sand grains (KIND_SEDIMENT, id 2) and five steam bubbles
	## of SPAWN_AMOUNT_Q: [110] = 393_216 and [113] = 655_360, dominant
	## STEAM (5): every kind counts. Cell E = (3, 2) = 13: three sand grains
	## of 2 * SPAWN_AMOUNT_Q = 262_144 (786_432 in all, at [119]) and five
	## steam bubbles of SPAWN_AMOUNT_Q (655_360, at [122]): dominant SAND
	## (2), the amount deciding, not the count. A second stage 1 zeroes the
	## eight entries and leaves dominant as stage 3 set it (scratch the next
	## stage 3 recomputes, not state); the scratch has cell_count * sub_cap
	## = 225 entries and dominant 25. Break: tie to the higher id (B reads
	## MERCURY), count particles instead of amounts (E reads STEAM), sum
	## liquids alone (D reads 0), leave the scratch unzeroed (the second
	## stage 1 keeps 917_504), or take the first id for an empty cell (C
	## reads 1).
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
		H.WATER, H.WATER, 0, H.STEAM, H.SAND,
		0, 0, 0, 0,
		0, 0, 0, 0,
		H.WATER, 225, 25,
	]
	var ok := got == expected
	var msg := "expected [A's water and steam sums, B's water and mercury, C's water, D's sand and steam, E's sand and steam; dominant of A, B, C, D, E; the eight sums after a second stage 1, A's dominant then, the scratch's size, dominant's] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("normalise_dominant_substance", ok, msg)


static func _test_mass_supported_loads_medium() -> Dictionary:
	## Ruling R24 of 2026-11-09 (design 6.6 as amended; stages 3b and 3c of
	## 6.1): a particle loads its cell with its own density only while the
	## fluid carries its excess weight. A particle of its cell's majority
	## substance, or one the support rule of stage 13b holds (its push is
	## toward an obstacle, off the grid, or into a full layer whose
	## majority is not lighter than it for a sinking particle or not
	## heavier for a rising one), contributes amount * density_q[dominant];
	## an unsupported minority contributes amount * density_q[own]. The one
	## predicate serves both stages (LiqBuoyancy.rests_in_medium: majority
	## or supported), so a particle counted as its medium gets no push and
	## a pushed particle counts as itself. A 5x5 state, every particle
	## SPAWN_AMOUNT_Q at its cell's centre, stages 1 to 3c. Cell (1, 3) =
	## 16, the bottom interior row: seven waters and a mercury particle
	## over the ring: the mercury's push is toward the obstacle, supported,
	## so it counts as water: mass sum 8 * 131_072 * 1_048_576 = 2^40, the
	## words (256, 0), mass 1_048_576, rho 1_048_576, inv_rho 65_536, a
	## cell the projection reads as water. Cell (1, 1) = 6: the same eight
	## over cell (1, 2) = 11, eight waters: the full layer below is
	## lighter than the mercury, not supported, its own density: 7 * 131_072
	## * 1_048_576 + 131_072 * 14_155_776 = (224 + 432) * 2^32, the words
	## (656, 0), mass 2_686_976, rho 2_686_976, inv_rho 2^36 / 2_686_976 =
	## 25_575 (25_575.1). Cell (2, 3) = 17: eight mercury particles, the
	## majority its own: 8 * 131_072 * 14_155_776 = 3456 * 2^32, the words
	## (3456, 0), mass 14_155_776, rho 14_155_776, inv_rho 4854. Cell (2, 2)
	## = 12: one water and seven mercury particles under cell (2, 1) = 7,
	## eight waters: the water's push is upward into a full layer whose
	## majority is not heavier than it (1_048_576 <= 1_048_576), supported,
	## so it counts as mercury: the cell reads as the pure one, (3456, 0),
	## 14_155_776 and 4854. Cell (3, 2) = 13: one water and seven mercury
	## particles under cell (3, 1) = 8, four waters, fill_all 4 * 131_072 =
	## 524_288 = FLUID_FILL_Q, a FLUID cell that is not full: not supported
	## (the water rises into it; under an empty cell it would be afloat,
	## ruling R61 of 2026-11-10: mass_afloat_loads_medium; before that
	## ruling this cell lay under an empty one with the same figures), its
	## own density: 7 * 432 * 2^32 + 32 * 2^32 = 3056 * 2^32, the words (3056,
	## 0), mass 12_517_376, rho 12_517_376, inv_rho 2^36 / 12_517_376 =
	## 5489 (5489.9). The predicate reads true for the supported mercury of
	## cell 16, false for the unsupported one of cell 6 and true for a
	## water of cell 6 (the majority); stage 13b after 3c then stores +3033
	## for cell 6's mercury alone among the four tracers (cell 16's and
	## cell 12's water are supported, cell 13's water is unsupported and
	## rises at -3033): every mixed cell here is full and FLUID. Break: count
	## every particle at its own density (cells 16 and 12 read 2_686_976
	## and 12_517_376), count every minority at the medium's (cells 6 and
	## 13 read 1_048_576 and 14_155_776), test the support without the
	## direction (cell 6's mercury would look at the water above it,
	## supported), or give the two stages predicates of their own.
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
		256, 0, 1_048_576, 1_048_576, 65_536, LiquidConstants.TYPE_FLUID,
		656, 0, 2_686_976, 2_686_976, 25_575, LiquidConstants.TYPE_FLUID,
		3456, 0, 14_155_776, 14_155_776, 4854, LiquidConstants.TYPE_FLUID,
		3456, 0, 14_155_776, 14_155_776, 4854, LiquidConstants.TYPE_FLUID,
		3056, 0, 12_517_376, 12_517_376, 5489, LiquidConstants.TYPE_FLUID,
		1_048_576, 1_048_576, 524_288, LiquidConstants.TYPE_FLUID,
		0, 3033, 0, 0, -3033,
	]
	var expected_predicate: Array[bool] = [true, false, true, true, false]
	var ok := got == expected and predicate == expected_predicate
	var msg := "expected [cell 16's mass words, mass, rho, inv_rho, type; cell 6's; cell 17's; cell 12's; cell 13's; the mass of the pure water cells 11 and 7, the fill_all and type of cell 8 over cell 13; the vel_y after stage 13b of the floor mercury, the mercury over water, a water of cell 6, the supported water of cell 12, the free water of cell 13] = %s with the predicate %s for those five; got %s, predicate %s" % [
		str(expected), str(expected_predicate), str(got), str(predicate)]
	return H.result("mass_supported_loads_medium", ok, msg)


static func _test_mass_afloat_loads_medium() -> Dictionary:
	## Ruling R61 of 2026-11-10 on the mass side (R24: one predicate for
	## stages 3b and 13b): a rising particle that is not gas, under a cell
	## typed AIR, is afloat; it is supported, so it loads its cell with the
	## medium's density and takes no push. A 7x5 state, every particle
	## SPAWN_AMOUNT_Q = 131_072 at its cell's centre at velocity 0, stages
	## 1 to 3c. Five mixed cells in row 2, (x, 2) = 14 + x, each one tracer
	## and seven particles of its medium, under cell (x, 1) = 7 + x; row 3
	## is empty. Column 1: one water and seven mercury particles under the
	## empty cell: the water is afloat and counts as mercury, the cell
	## reads as the pure one, 8 * 131_072 * 14_155_776 = 3456 * 2^32, the
	## words (3456, 0), mass 14_155_776, rho 14_155_776, inv_rho 2^36 /
	## 14_155_776 = 4854 (4854.5). Column 2: the same cell under four
	## waters (fill_all 524_288 = FLUID_FILL_Q, FLUID and not full): the
	## water is pushed into that cell, not supported, its own density: 7 *
	## 432 * 2^32 + 32 * 2^32 = 3056 * 2^32, the words (3056, 0), mass
	## 12_517_376, rho 12_517_376, inv_rho 5489 (mass_supported_loads_medium
	## derives them). Column 3: one ash sediment (KIND_SEDIMENT, density_q
	## 524_288) and seven waters under the empty cell: afloat, counts as
	## water: 8 * 131_072 * 1_048_576 = 2^40, the words (256, 0), mass
	## 1_048_576, rho 1_048_576, inv_rho 65_536. Column 4: the same cell
	## under four waters: its own density: 7 * 131_072 * 1_048_576 + 131_072
	## * 524_288 = 14 * 2^36 + 2^36 = 15 * 2^36 = 240 * 2^32, the words
	## (240, 0), mass 15 * 2^36 >> 20 = 15 * 65_536 = 983_040, rho 983_040,
	## inv_rho 2^36 / 983_040 = 69_905 (983_040 * 69_905 = 68_719_411_200,
	## 65_536 under 2^36). Column 5: one steam bubble (KIND_GAS) and seven
	## waters under the empty cell: a gas particle is never afloat, its own
	## density: the words (224, 82_444_288), mass 917_582, rho 917_582,
	## inv_rho 74_891 (normalise_two_fills_bubble derives them). The
	## predicate reads true, false, true, false, false for the five
	## tracers, and stage 13b after 3c stores -3033, -1638 and -3274 for
	## the three it reads false for and nothing for the two afloat: a
	## particle counted as its medium gets no push and a pushed particle
	## counts as itself. The state is fresh, so its type array is all 0 =
	## TYPE_AIR when stage 3b runs and stage 3c stores the types after it:
	## a predicate that read the stored type would call columns 2 and 4
	## afloat in 3b (14_155_776 and 1_048_576) and push them in 13b. Break:
	## that; count an afloat particle at its own density (columns 1 and 3
	## read 12_517_376 and 983_040); hold the bubble (column 5 reads
	## 1_048_576); or hold under any cell that is not full (columns 2 and
	## 4 read 14_155_776 and 1_048_576).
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
		3456, 0, 14_155_776, 14_155_776, 4854, fluid, 0, air, 0,
		3056, 0, 12_517_376, 12_517_376, 5489, fluid, 524_288, fluid, -3033,
		256, 0, 1_048_576, 1_048_576, 65_536, fluid, 0, air, 0,
		240, 0, 983_040, 983_040, 69_905, fluid, 524_288, fluid, -1638,
		224, 82_444_288, 917_582, 917_582, 74_891, fluid, 0, air, -3274,
	]
	var expected_predicate: Array[bool] = [true, false, true, false, false]
	var ok := got == expected and predicate == expected_predicate and stale
	var msg := "expected, per column, [the mixed cell's mass words, mass, rho, inv_rho, type; the fill_all and type of the cell above it; the tracer's vel_y after stage 13b] = %s with the predicate %s and the type array still all TYPE_AIR after stage 3b; got %s, predicate %s, stale %s" % [
		str(expected), str(expected_predicate), str(got), str(predicate), str(stale)]
	return H.result("mass_afloat_loads_medium", ok, msg)
