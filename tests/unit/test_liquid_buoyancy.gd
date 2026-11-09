class_name TestLiquidBuoyancy
extends RefCounted
## Unit tests for stage 13b, the Archimedes law on the particle (liquids
## design 2026-11-02, 6.1 stage 13b and 6.6 as amended 2026-11-08 after
## probe 1; ruling R20 of 2026-11-08; plan Task 9b): every live particle in
## a TYPE_FLUID cell adds div_oriented_i64(GRAVITY_SUBSTEP_Q * (rho_self -
## rho_cell), max(rho_cell, rho_self)) to vel_y, then the cap, with
## rho_self its substance's density_q and rho_cell its cell's rho of this
## substep. Every expected value is an integer derived by hand in its
## test's comment (exact T1) on a 4x4 state of a few cells (design 9),
## stages 1 to 3 then the stage, and the range row of the ruling is driven
## at both ends (exact T3). The fixture's densities (CellTestHelpers):
## water 1_048_576, steam 629, mercury 14_155_776, each SPAWN_AMOUNT_Q =
## 131_072 per particle unless the test says otherwise.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const GRAVITY := LiquidConstants.GRAVITY_SUBSTEP_Q
const CAP := LiquidConstants.VEL_CAP_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
## The centres of the four interior cells of the 4x4 state.
const C11 := POS_ONE + HALF
const C22 := 2 * POS_ONE + HALF


static func run_tests() -> Array:
	return [
		_test_buoyancy_quantum(),
		_test_buoyancy_range_bound(),
	]


static func _to_normalise(s: LiquidState) -> void:
	## Stages 1 to 3: the scratch cleared, the lists, the sums and the
	## fields (rho and type among them) that stage 13b reads.
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)


static func _mixed_cells(s: LiquidState, steam_vy: int, mercury_vy: int) -> Array[int]:
	## Cell (1, 1) = 5: seven waters and a steam particle (vel_x 1234,
	## vel_y steam_vy); cell (2, 1) = 6: seven waters and a mercury
	## particle (vel_y mercury_vy); every particle SPAWN_AMOUNT_Q at its
	## cell's centre, the waters at velocity 0. Returns [the steam's index,
	## the first water of cell 5, the last, the mercury's, the first water
	## of cell 6, the last].
	var out: Array[int] = []
	out.append(L.add(s, C11, C11, 1234, steam_vy, H.STEAM, GAS, SPAWN, 0))
	var first_5 := -1
	var last_5 := -1
	for _k in range(7):
		last_5 = L.add(s, C11, C11, 0, 0, H.WATER, LIQUID, SPAWN, 0)
		if first_5 < 0:
			first_5 = last_5
	out.append_array([first_5, last_5])
	out.append(L.add(s, C22, C11, 0, mercury_vy, H.MERCURY, LIQUID, SPAWN, 0))
	var first_6 := -1
	var last_6 := -1
	for _k in range(7):
		last_6 = L.add(s, C22, C11, 0, 0, H.WATER, LIQUID, SPAWN, 0)
		if first_6 < 0:
			first_6 = last_6
	out.append_array([first_6, last_6])
	return out


static func _plain_cells(s: LiquidState) -> Array[int]:
	## Cell (1, 2) = 9: eight waters at the centre, velocity 0; cell (2, 2)
	## = 10: one water at vel_y 500 and one steam particle at vel_y -700,
	## fill_all 262_144 under FLUID_FILL_Q, so the cell is TYPE_AIR. Returns
	## [the first water of cell 9, the last, cell 10's water, its steam].
	var first_9 := -1
	var last_9 := -1
	for _k in range(8):
		last_9 = L.add(s, C11, C22, 0, 0, H.WATER, LIQUID, SPAWN, 0)
		if first_9 < 0:
			first_9 = last_9
	var air_water := L.add(s, C22, C22, 0, 500, H.WATER, LIQUID, SPAWN, 0)
	var air_steam := L.add(s, C22, C22, 0, -700, H.STEAM, GAS, SPAWN, 0)
	return [first_9, last_9, air_water, air_steam]


static func _test_buoyancy_quantum() -> Dictionary:
	## The law of stage 13b (design 6.6 as amended; ruling R20): a = g *
	## (rho_self - rho_cell) / max(rho_cell, rho_self), the quotient by
	## orientation, added to vel_y and capped. (a) A 4x4 state, stages 1
	## to 3 then the stage. Cell (1, 1) = 5 holds seven waters and a steam
	## particle of SPAWN_AMOUNT_Q each: the mass sum is 7 * 131_072 *
	## 1_048_576 + 131_072 * 629 = 962_072_674_304 + 82_444_288 =
	## 962_155_118_592, shifted once by 20 that is 917_582 (remainder
	## 32_768), fill_all is 8 * 131_072 = 1_048_576, so rho[5] = 917_582 *
	## 2^20 / 2^20 = 917_582 (normalise_two_fills_bubble pins the same
	## cell); the steam particle (629) gets div_oriented_i64(3276 * (629 -
	## 917_582), max(917_582, 629)) = -(3_003_938_028 / 917_582) =
	## -(3273.75) = -3273, upward (y grows downward), and each water
	## (1_048_576) div_oriented_i64(3276 * (1_048_576 - 917_582),
	## 1_048_576) = 429_136_344 / 1_048_576 = 409.25, floor 409, downward.
	## Cell (2, 1) = 6 holds seven waters and a mercury particle: the mass
	## sum is 962_072_674_304 + 131_072 * 14_155_776 = 962_072_674_304 +
	## 1_855_425_871_872 = 2_817_498_546_176, shifted 917_504 + 1_769_472 =
	## 2_686_976 (both terms exact multiples of 2^20, so the one floor
	## drops nothing), fill_all 1_048_576, rho[6] = 2_686_976; the mercury
	## particle gets div_oriented_i64(3276 * (14_155_776 - 2_686_976),
	## 14_155_776) = 37_571_788_800 / 14_155_776 = 2654.16, floor 2654,
	## downward, and each water div_oriented_i64(3276 * (1_048_576 -
	## 2_686_976), 2_686_976) = -(5_367_398_400 / 2_686_976) = -(1997.56) =
	## -1997, upward. Cell (1, 2) = 9 holds eight waters: rho[9] =
	## 1_048_576 = water's density_q, so the term is 3276 * 0 / 1_048_576 =
	## 0 and every vel_y stays 0. Cell (2, 2) = 10 holds one water at vel_y
	## 500 and one steam particle at vel_y -700: fill_all 262_144 is under
	## FLUID_FILL_Q = 524_288, the cell is TYPE_AIR and the stage leaves
	## both (a droplet in flight takes gravity from stage 14, design 6.2).
	## The steam's vel_x 1234 stays (a law on vel_y). The flag: stages 1
	## to 3 store scratch alone and leave changed[flag] 0 after LiqClear
	## (ruling R17); the stage stores a different vel_y through
	## set_particle, so it reads 1. (b) A state holding cells 9 and 10
	## alone: every store is of the word already there (0 + 0, and the AIR
	## cell is skipped), so the flag stays 0 and no vel_y moves: a pool of
	## one liquid gets a term of 0 and its fixed point stands (design 6.4).
	## (c) The cap: the two mixed cells again with the steam at vel_y
	## -654_000 and the mercury at 654_000: -654_000 - 3273 = -657_273 is
	## clamped to -VEL_CAP_Q = -655_360 and 654_000 + 2654 = 656_654 to
	## 655_360 (design 4's cap). Break: shift the product by 20 instead of
	## dividing by max(rho_cell, rho_self) (the steam reads -2865, or -2864
	## by orientation, the mercury 35_831; the waters of cell 5 read 409 by
	## coincidence, their divisor being 2^20); take the own-mass form g *
	## (1 - rho_cell / rho_self) of the design's first wording (the steam
	## reads 3276 - mul_div(3276, 917_582, 629) = 3276 - 4_779_012 =
	## -4_775_736, about 1458 g, or 3276 - 5_461_263 = -5_457_987, the
	## 1666 g of design 6.6, against pure water, which the cap clamps to
	## -655_360: a bubble at the speed cap in one substep); flip the sign
	## (the steam sinks at +3273); divide by rho_cell alone (the mercury
	## reads 3276 * 11_468_800 / 2_686_976 = 13_983, past g); drop the cap
	## ((c) stores -657_273 and 656_654); or apply the stage in an AIR cell
	## (cell 10's steam reads -700 + 3276 * (629 - rho) / ...).
	var s := L.state(4, 4)
	var mixed := _mixed_cells(s, 0, 0)
	var plain := _plain_cells(s)
	_to_normalise(s)
	var flag_before := s.changed[s.flag]
	LiqBuoyancy.run(s)
	var got: Array[int] = [
		s.rho[5], s.rho[6], s.rho[9], s.type[10],
		s.particle(mixed[0], W_VEL_Y), s.particle(mixed[0], W_VEL_X),
		s.particle(mixed[1], W_VEL_Y), s.particle(mixed[2], W_VEL_Y),
		s.particle(mixed[3], W_VEL_Y), s.particle(mixed[4], W_VEL_Y), s.particle(mixed[5], W_VEL_Y),
		s.particle(plain[0], W_VEL_Y), s.particle(plain[1], W_VEL_Y),
		s.particle(plain[2], W_VEL_Y), s.particle(plain[3], W_VEL_Y),
		flag_before, s.changed[s.flag],
	]
	var t := L.state(4, 4)
	var alone := _plain_cells(t)
	_to_normalise(t)
	LiqBuoyancy.run(t)
	got.append_array([t.changed[t.flag], t.particle(alone[0], W_VEL_Y), t.particle(alone[1], W_VEL_Y),
		t.particle(alone[2], W_VEL_Y), t.particle(alone[3], W_VEL_Y)])
	var u := L.state(4, 4)
	var capped := _mixed_cells(u, -654_000, 654_000)
	_to_normalise(u)
	LiqBuoyancy.run(u)
	got.append_array([u.particle(capped[0], W_VEL_Y), u.particle(capped[3], W_VEL_Y)])
	var expected: Array[int] = [
		917_582, 2_686_976, 1_048_576, LiquidConstants.TYPE_AIR,
		-3273, 1234,
		409, 409,
		2654, -1997, -1997,
		0, 0,
		500, -700,
		0, 1,
		0, 0, 0, 500, -700,
		-CAP, CAP,
	]
	var ok := got == expected
	var msg := "expected [rho of cells 5, 6 and 9, the type of cell 10; the steam's vel_y and vel_x, two waters of cell 5; the mercury's vel_y, two waters of cell 6; two waters of cell 9; the AIR cell's water and steam; the flag before and after; the plain state's flag and four vel_y; the capped steam and mercury] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("buoyancy_quantum", ok, msg)


static func _test_buoyancy_range_bound() -> Dictionary:
	## The range row of ruling R20 (exact T3): the product GRAVITY_SUBSTEP_Q
	## * |rho_self - rho_cell| is at most 3276 * 14_155_776 =
	## 46_374_322_176 (the densest substance against a cell of nothing, which
	## no FLUID cell reaches), under 2^63 (one imulExtended product on the
	## GPU, native on the twin, R7), and the quotient at most 3276 since
	## |rho_self - rho_cell| never exceeds max(rho_cell, rho_self), so vel_y
	## plus the term fits a word before the cap. Driven at both ends on a
	## 4x4 state, stages 1 to 3 then the stage. Cell (1, 1) = 5: eight steam
	## particles of SPAWN_AMOUNT_Q and a mercury particle of amount 1: the
	## mass sum 8 * 131_072 * 629 + 1 * 14_155_776 = 659_554_304 +
	## 14_155_776 = 673_710_080, shifted 642 (642.5), fill_all 1_048_577,
	## rho[5] = 642 * 2^20 / 1_048_577 = 641 (641.99); the mercury particle
	## gets div_oriented_i64(3276 * (14_155_776 - 641), 14_155_776) =
	## 46_372_222_260 / 14_155_776 = 3275.85, floor 3275, the product
	## 2_099_916 under the row's bound, and a steam particle 3276 * (629 - 641) / 641 =
	## -39_312 / 641 = -61.3, so -61. Cell (2, 1) = 6: eight mercury
	## particles and a steam particle of amount 1: the mass sum 8 * 131_072 *
	## 14_155_776 + 629 = 14_843_406_974_976 + 629, shifted 14_155_776 (the
	## 629 is lost to the floor), fill_all 1_048_577, rho[6] = 14_155_776 *
	## 2^20 / 1_048_577 = 14_155_762 (14_155_762.5); the steam particle gets
	## div_oriented_i64(3276 * (629 - 14_155_762), 14_155_762) =
	## -(46_372_215_708 / 14_155_762) = -(3275.85) = -3275 and a mercury
	## particle 3276 * 14 / 14_155_776 = 45_864 / 14_155_776 = 0. Both
	## magnitudes are under GRAVITY_SUBSTEP_Q and every store passed
	## set_particle's word guard. Break: divide by rho_cell alone (the
	## mercury in the steam cell reads 46_372_222_260 / 641 = 72_343_560,
	## past the cap, so 655_360), divide before multiplying (3276 *
	## (14_155_135 / 14_155_776) = 0 for it), or form the product in a word
	## (46_372_222_260 wraps).
	var s := L.state(4, 4)
	var hg_in_steam := L.add(s, C11, C11, 0, 0, H.MERCURY, LIQUID, 1, 0)
	var steam_first := -1
	for _k in range(8):
		var i := L.add(s, C11, C11, 0, 0, H.STEAM, GAS, SPAWN, 0)
		if steam_first < 0:
			steam_first = i
	var steam_in_hg := L.add(s, C22, C11, 0, 0, H.STEAM, GAS, 1, 0)
	var hg_first := -1
	for _k in range(8):
		var i := L.add(s, C22, C11, 0, 0, H.MERCURY, LIQUID, SPAWN, 0)
		if hg_first < 0:
			hg_first = i
	_to_normalise(s)
	LiqBuoyancy.run(s)
	var product_hg := GRAVITY * (s.substance_density[H.MERCURY] - s.rho[5])
	var product_steam := GRAVITY * (s.substance_density[H.STEAM] - s.rho[6])
	var got: Array[int] = [
		s.fill_all[5], s.mass[5], s.rho[5], s.type[5], s.fill_all[6], s.mass[6], s.rho[6], s.type[6],
		s.particle(hg_in_steam, W_VEL_Y), s.particle(steam_first, W_VEL_Y),
		s.particle(steam_in_hg, W_VEL_Y), s.particle(hg_first, W_VEL_Y),
		product_hg, product_steam,
	]
	var expected: Array[int] = [
		1_048_577, 642, 641, LiquidConstants.TYPE_FLUID, 1_048_577, 14_155_776, 14_155_762, LiquidConstants.TYPE_FLUID,
		3275, -61,
		-3275, 0,
		46_372_222_260, -46_372_215_708,
	]
	var bound := GRAVITY * s.substance_density[H.MERCURY]
	var within := (bound == 46_374_322_176 and absi(product_hg) <= bound and absi(product_steam) <= bound
		and absi(s.particle(hg_in_steam, W_VEL_Y)) <= GRAVITY and absi(s.particle(steam_in_hg, W_VEL_Y)) <= GRAVITY)
	var ok := got == expected and within
	var msg := "expected [cell 5's fill_all, mass, rho and type, cell 6's; the mercury particle's vel_y in the steam cell and a steam's; the steam particle's in the mercury cell and a mercury's; the two products] = %s with the products under the row's bound 46_374_322_176 and the quotients under GRAVITY_SUBSTEP_Q; got %s, within %s" % [
		str(expected), str(got), str(within)]
	return H.result("buoyancy_range_bound", ok, msg)
