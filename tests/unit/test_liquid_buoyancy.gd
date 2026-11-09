class_name TestLiquidBuoyancy
extends RefCounted
## Unit tests for stage 13b, the Archimedes law on the particle (liquids
## design 2026-11-02, 6.1 stage 13b and 6.6 as amended 2026-11-08 after
## probe 1; rulings R20 and R22 of the plan's ledger; plan Task 9b): every
## live particle in a TYPE_FLUID cell adds div_oriented_i64(GRAVITY_SUBSTEP_Q
## * (rho_self - rho_cell), max(rho_cell, rho_self)) to vel_y, then the cap,
## with rho_self its substance's density_q and rho_cell its cell's rho of
## this substep, unless the layer it would move into supports it (R22: the
## term is 0 and nothing is stored when the cell below a sinking particle
## or above a rising one is off the grid, an obstacle, or full and not
## lighter, or not heavier, than the particle). Every expected value is an
## integer derived by hand in its test's comment (exact T1) on a state of
## a few cells (design 9), stages 1 to 3 then the stage, and the range row
## of the ruling is driven at both ends (exact T3). The fixture's densities
## (CellTestHelpers): water 1_048_576, steam 629, mercury 14_155_776, each
## SPAWN_AMOUNT_Q = 131_072 per particle unless the test says otherwise. The
## law tests put their mixed cells between empty cells, where no support
## applies; the support test puts them against full layers and the ring.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const FRAC_ONE := FixedMath.FRAC_ONE
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const GRAVITY := LiquidConstants.GRAVITY_SUBSTEP_Q
const CAP := LiquidConstants.VEL_CAP_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y


static func run_tests() -> Array:
	return [
		_test_buoyancy_quantum(),
		_test_buoyancy_range_bound(),
		_test_buoyancy_supported_by_layer(),
	]


static func _to_normalise(s: LiquidState) -> void:
	## Stages 1 to 3: the scratch cleared, the lists, the sums and the
	## fields (rho, fill_all and type among them) that stage 13b reads.
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)


static func _centre(x: int, y: int) -> Array[int]:
	## The centre of cell (x, y), [x_q, y_q].
	return [x * POS_ONE + HALF, y * POS_ONE + HALF]


static func _add_n(s: LiquidState, x: int, y: int, n: int, sub: int, kind: int, amount: int, vy: int) -> int:
	## n particles of sub and kind at amount and vel_y vy at the centre of
	## cell (x, y), vel_x 0; returns the first one's index.
	var at := _centre(x, y)
	var first := -1
	for _k in range(n):
		var i := L.add(s, at[0], at[1], 0, vy, sub, kind, amount, 0)
		if first < 0:
			first = i
	return first


static func _mixed_cells(s: LiquidState, steam_vy: int, mercury_vy: int) -> Array[int]:
	## On a 5x5 state, cell A = (1, 2) = 11: seven waters and a steam
	## particle (vel_x 1234, vel_y steam_vy); cell B = (2, 2) = 12: seven
	## waters and a mercury particle (vel_y mercury_vy); every particle
	## SPAWN_AMOUNT_Q at its cell's centre, the waters at velocity 0; the
	## cells above and below both are empty, so no support applies. Returns
	## [the steam's index, the first water of A, the last, the mercury's,
	## the first water of B, the last].
	var a := _centre(1, 2)
	var b := _centre(2, 2)
	var out: Array[int] = []
	out.append(L.add(s, a[0], a[1], 1234, steam_vy, H.STEAM, GAS, SPAWN, 0))
	var first_a := _add_n(s, 1, 2, 7, H.WATER, LIQUID, SPAWN, 0)
	out.append_array([first_a, first_a + 6])
	out.append(L.add(s, b[0], b[1], 0, mercury_vy, H.MERCURY, LIQUID, SPAWN, 0))
	var first_b := _add_n(s, 2, 2, 7, H.WATER, LIQUID, SPAWN, 0)
	out.append_array([first_b, first_b + 6])
	return out


static func _plain_cells(s: LiquidState) -> Array[int]:
	## On a 5x5 state, cell (3, 1) = 8: eight waters at the centre, velocity
	## 0; cell (3, 3) = 18: one water at vel_y 500 and one steam particle at
	## vel_y -700, fill_all 262_144 under FLUID_FILL_Q, so the cell is
	## TYPE_AIR. Returns [the first water of cell 8, the last, cell 18's
	## water, its steam].
	var first := _add_n(s, 3, 1, 8, H.WATER, LIQUID, SPAWN, 0)
	var air_water := _add_n(s, 3, 3, 1, H.WATER, LIQUID, SPAWN, 500)
	var air_steam := _add_n(s, 3, 3, 1, H.STEAM, GAS, SPAWN, -700)
	return [first, first + 7, air_water, air_steam]


static func _test_buoyancy_quantum() -> Dictionary:
	## The law of stage 13b (design 6.6 as amended; ruling R20): a = g *
	## (rho_self - rho_cell) / max(rho_cell, rho_self), the quotient by
	## orientation, added to vel_y and capped, where no layer supports the
	## particle (the cells above and below the mixed cells are empty; R22's
	## support is buoyancy_supported_by_layer's). (a) A 5x5 state, stages 1
	## to 3 then the stage. Cell A = (1, 2) = 11 holds seven waters and a
	## steam particle of SPAWN_AMOUNT_Q each: the mass sum is 7 * 131_072 *
	## 1_048_576 + 131_072 * 629 = 962_072_674_304 + 82_444_288 =
	## 962_155_118_592, shifted once by 20 that is 917_582 (remainder
	## 32_768), fill_all is 8 * 131_072 = 1_048_576, so rho[11] = 917_582 *
	## 2^20 / 2^20 = 917_582 (normalise_two_fills_bubble pins the same
	## cell); the steam particle (629) gets div_oriented_i64(3276 * (629 -
	## 917_582), max(917_582, 629)) = -(3_003_938_028 / 917_582) =
	## -(3273.75) = -3273, upward (y grows downward), and each water
	## (1_048_576) div_oriented_i64(3276 * (1_048_576 - 917_582),
	## 1_048_576) = 429_136_344 / 1_048_576 = 409.25, floor 409, downward.
	## Cell B = (2, 2) = 12 holds seven waters and a mercury particle: the
	## mass sum is 962_072_674_304 + 131_072 * 14_155_776 = 962_072_674_304
	## + 1_855_425_871_872 = 2_817_498_546_176, shifted 917_504 + 1_769_472
	## = 2_686_976 (both terms exact multiples of 2^20, so the one floor
	## drops nothing), fill_all 1_048_576, rho[12] = 2_686_976; the mercury
	## particle gets div_oriented_i64(3276 * (14_155_776 - 2_686_976),
	## 14_155_776) = 37_571_788_800 / 14_155_776 = 2654.16, floor 2654,
	## downward, and each water div_oriented_i64(3276 * (1_048_576 -
	## 2_686_976), 2_686_976) = -(5_367_398_400 / 2_686_976) = -(1997.56) =
	## -1997, upward. Cell (3, 1) = 8 holds eight waters: rho[8] =
	## 1_048_576 = water's density_q, so the term is 3276 * 0 / 1_048_576 =
	## 0 and every vel_y stays 0. Cell (3, 3) = 18 holds one water at vel_y
	## 500 and one steam particle at vel_y -700: fill_all 262_144 is under
	## FLUID_FILL_Q = 524_288, the cell is TYPE_AIR and the stage leaves
	## both (a droplet in flight takes gravity from stage 14, design 6.2).
	## The steam's vel_x 1234 stays (a law on vel_y). The flag: stages 1
	## to 3 store scratch alone and leave changed[flag] 0 after LiqClear
	## (ruling R17); the stage stores a different vel_y through
	## set_particle, so it reads 1. (b) A state holding cells 8 and 18
	## alone: the term is 0 in the pure cell and the AIR cell is skipped,
	## so nothing is stored, the flag stays 0 and no vel_y moves: a pool of
	## one liquid gets a term of 0 and its fixed point stands (design 6.4).
	## (c) The cap: the two mixed cells again with the steam at vel_y
	## -654_000 and the mercury at 654_000: -654_000 - 3273 = -657_273 is
	## clamped to -VEL_CAP_Q = -655_360 and 654_000 + 2654 = 656_654 to
	## 655_360 (design 4's cap). Break: shift the product by 20 instead of
	## dividing by max(rho_cell, rho_self) (the steam reads -2865, or -2864
	## by orientation, the mercury 35_831; the waters of cell A read 409 by
	## coincidence, their divisor being 2^20); take the own-mass form g *
	## (1 - rho_cell / rho_self) of the design's first wording (the steam
	## reads 3276 - mul_div(3276, 917_582, 629) = 3276 - 4_779_012 =
	## -4_775_736, about 1458 g, or 3276 - 5_461_263 = -5_457_987, the
	## 1666 g of design 6.6, against pure water, which the cap clamps to
	## -655_360: a bubble at the speed cap in one substep); flip the sign
	## (the steam sinks at +3273); divide by rho_cell alone (the mercury
	## reads 3276 * 11_468_800 / 2_686_976 = 13_983, past g); drop the cap
	## ((c) stores -657_273 and 656_654); or apply the stage in an AIR cell
	## (cell 18's steam reads -700 + 3276 * (629 - rho) / ...).
	var s := L.state(5, 5)
	var mixed := _mixed_cells(s, 0, 0)
	var plain := _plain_cells(s)
	_to_normalise(s)
	var flag_before := s.changed[s.flag]
	LiqBuoyancy.run(s)
	var got: Array[int] = [
		s.rho[11], s.rho[12], s.rho[8], s.type[18],
		s.particle(mixed[0], W_VEL_Y), s.particle(mixed[0], W_VEL_X),
		s.particle(mixed[1], W_VEL_Y), s.particle(mixed[2], W_VEL_Y),
		s.particle(mixed[3], W_VEL_Y), s.particle(mixed[4], W_VEL_Y), s.particle(mixed[5], W_VEL_Y),
		s.particle(plain[0], W_VEL_Y), s.particle(plain[1], W_VEL_Y),
		s.particle(plain[2], W_VEL_Y), s.particle(plain[3], W_VEL_Y),
		flag_before, s.changed[s.flag],
	]
	var t := L.state(5, 5)
	var alone := _plain_cells(t)
	_to_normalise(t)
	LiqBuoyancy.run(t)
	got.append_array([t.changed[t.flag], t.particle(alone[0], W_VEL_Y), t.particle(alone[1], W_VEL_Y),
		t.particle(alone[2], W_VEL_Y), t.particle(alone[3], W_VEL_Y)])
	var u := L.state(5, 5)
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
	var msg := "expected [rho of cells 11, 12 and 8, the type of cell 18; the steam's vel_y and vel_x, two waters of cell A; the mercury's vel_y, two waters of cell B; two waters of cell 8; the AIR cell's water and steam; the flag before and after; the plain state's flag and four vel_y; the capped steam and mercury] = %s; got %s" % [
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
	## 4x5 state (the two cells in row 2, empty cells above and below them,
	## so no support applies), stages 1 to 3 then the stage. Cell (1, 2) =
	## 9: eight steam particles of SPAWN_AMOUNT_Q and a mercury particle of
	## amount 1: the mass sum 8 * 131_072 * 629 + 1 * 14_155_776 =
	## 659_554_304 + 14_155_776 = 673_710_080, shifted 642 (642.5), fill_all
	## 1_048_577, rho[9] = 642 * 2^20 / 1_048_577 = 641 (641.99); the
	## mercury particle gets div_oriented_i64(3276 * (14_155_776 - 641),
	## 14_155_776) = 46_372_222_260 / 14_155_776 = 3275.85, floor 3275, the
	## product 2_099_916 under the row's bound, and a steam particle 3276 *
	## (629 - 641) / 641 = -39_312 / 641 = -61.3, so -61. Cell (2, 2) = 10:
	## eight mercury particles and a steam particle of amount 1: the mass
	## sum 8 * 131_072 * 14_155_776 + 629 = 14_843_406_974_976 + 629,
	## shifted 14_155_776 (the 629 is lost to the floor), fill_all
	## 1_048_577, rho[10] = 14_155_776 * 2^20 / 1_048_577 = 14_155_762
	## (14_155_762.5); the steam particle gets div_oriented_i64(3276 * (629
	## - 14_155_762), 14_155_762) = -(46_372_215_708 / 14_155_762) =
	## -(3275.85) = -3275 and a mercury particle 3276 * 14 / 14_155_776 =
	## 45_864 / 14_155_776 = 0. Both magnitudes are under GRAVITY_SUBSTEP_Q
	## and every store passed set_particle's word guard. Break: divide by
	## rho_cell alone (the mercury in the steam cell reads 46_372_222_260 /
	## 641 = 72_343_560, past the cap, so 655_360), divide before
	## multiplying (3276 * (14_155_135 / 14_155_776) = 0 for it), or form
	## the product in a word (46_372_222_260 wraps).
	var s := L.state(4, 5)
	var hg_in_steam := _add_n(s, 1, 2, 1, H.MERCURY, LIQUID, 1, 0)
	var steam_first := _add_n(s, 1, 2, 8, H.STEAM, GAS, SPAWN, 0)
	var steam_in_hg := _add_n(s, 2, 2, 1, H.STEAM, GAS, 1, 0)
	var hg_first := _add_n(s, 2, 2, 8, H.MERCURY, LIQUID, SPAWN, 0)
	_to_normalise(s)
	LiqBuoyancy.run(s)
	var product_hg := GRAVITY * (s.substance_density[H.MERCURY] - s.rho[9])
	var product_steam := GRAVITY * (s.substance_density[H.STEAM] - s.rho[10])
	var got: Array[int] = [
		s.fill_all[9], s.mass[9], s.rho[9], s.type[9], s.fill_all[10], s.mass[10], s.rho[10], s.type[10],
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
	var msg := "expected [cell 9's fill_all, mass, rho and type, cell 10's; the mercury particle's vel_y in the steam cell and a steam's; the steam particle's in the mercury cell and a mercury's; the two products] = %s with the products under the row's bound 46_374_322_176 and the quotients under GRAVITY_SUBSTEP_Q; got %s, within %s" % [
		str(expected), str(got), str(within)]
	return H.result("buoyancy_range_bound", ok, msg)


static func _test_buoyancy_supported_by_layer() -> Dictionary:
	## The support rule (ruling R22, amending R20 after the first review of
	## the stage: a mixed cell never rested, since the term was re-added
	## every substep and, where the particle could not move, stored and
	## zeroed again by stage 14's wall test, keeping the flag set): the term
	## is the buoyant push toward dest, the cell below a sinking particle
	## (a positive term) or above a rising one, and a packed layer supports
	## it: the term is 0, and nothing is stored, when dest is off the grid
	## or an obstacle, or when dest is full (fill_all >= FRAC_ONE) and not
	## lighter than the particle for a sinking term (rho[dest] >= rho_self)
	## or not heavier for a rising one (rho[dest] <= rho_self); otherwise
	## the term applies. Two 6x5 states, stages 1 to 3 then the stage, every
	## particle SPAWN_AMOUNT_Q at velocity 0, a mixed cell M being seven
	## waters and one tracer. (a) The supported state, where no particle
	## stores: M_a = (1, 1) = 7 with a mercury tracer over P_a = (1, 2) =
	## 13, eight mercury particles (rho 14_155_776, exact: 8 * 131_072 *
	## 14_155_776 >> 20 = 8 * 1_769_472, a full cell): the tracer's term is
	## +2654 (rho[7] 2_686_976, as buoyancy_quantum derives) but dest is
	## full and not lighter, 0; M_a's waters would rise, dest the ring's
	## (1, 0), 0. W_c = (2, 1) = 8, eight waters, over M_c = (2, 2) = 14
	## with a mercury tracer over P_c = (2, 3) = 20, eight mercury: M_c's
	## waters' term is -1997 but dest is full water, not heavier (rho
	## 1_048_576 <= 1_048_576), 0; its mercury over full mercury, 0. W_e =
	## (3, 2) = 15, eight waters, over M_e = (3, 3) = 21 with a mercury
	## tracer in the bottom interior row: its dest (3, 4) = 27 is the ring,
	## 0; its waters under full water, 0. S_f = (4, 1) = 10, eight steam
	## particles (rho 629, exact: 8 * 131_072 * 629 = 629 * 2^20, a full
	## cell), over M_f = (4, 2) = 16 with a steam tracer over W_f = (4, 3) =
	## 22, eight waters: the steam's term is -3273 but dest is full and not
	## heavier (629 <= 629), 0; M_f's waters' +409 looks at full water,
	## not lighter, 0. The grid's edges: the ring cells (2, 0) = 2 and
	## (1, 4) = 25 are opened by hand (obstacle 0) and hold M_top, a steam
	## tracer with seven waters, and M_off, a mercury tracer with seven
	## waters, over W_1 = (1, 3) = 19, eight waters: M_top's steam would rise
	## off the grid, 0, its waters sink into full water W_c, 0; M_off's
	## mercury would sink off the grid (index 31 of 30 cells), 0, its waters
	## rise into full water, 0. Every pure cell's term is 0 (water's rho is
	## exact; mercury's for an even amount sum; a full steam cell's too).
	## So the particle buffer after the stage equals the buffer before it
	## and the flag stays 0 (104 particles in 13 cells, every one FLUID).
	## (b) The
	## applying state: M_b = (1, 1) = 7 with a mercury tracer over W_b =
	## (1, 2) = 13, eight waters: dest full but lighter (1_048_576 <
	## 14_155_776), +2654; its waters under the ring, 0. P_d = (2, 1) = 8,
	## eight mercury, over M_d = (2, 2) = 14 with a mercury tracer: M_d's
	## waters' dest is full and heavier (14_155_776 > 1_048_576), -1997; its
	## mercury's dest (2, 3) = 20 is empty, not full, +2654. M_g = (3, 1) =
	## 9 with a mercury tracer over Q_g = (3, 2) = 15, seven mercury
	## particles (fill_all 917_504, not full, rho 14_155_776 exact): the
	## tracer's dest is not full, so +2654 although dest is as dense as it;
	## Q_g's own term is 0. Q_h = (4, 1) = 10, seven steam particles, over
	## M_h = (4, 2) = 16 with a steam tracer over the empty (4, 3): the
	## tracer's dest is not full, -3273; M_h's waters' dest is empty, +409.
	## Q_h shows the floors of stage 3: its mass sum 7 * 131_072 * 629 =
	## 577_110_016 shifts to 550 (550.37), rho[10] = 550 * 2^20 / 917_504 =
	## 628 (628.57), so its steam particles read a sinking term of 3276 *
	## (629 - 628) / 629 = 5 (5.2), which dest M_h, full and not lighter
	## (917_582 >= 629), supports: 0. The flag reads 1. Break: drop the
	## support test (M_a's mercury reads 2654 and (a)'s flag 1; Q_h's steam
	## +5), test dest's fill with > instead of >= (a cell at exactly
	## FRAC_ONE supports nothing: M_a's mercury 2654), compare rho[dest]
	## with rho_cell instead of rho_self (M_b's mercury: 1_048_576 >=
	## 2_686_976 is false, still 2654, but M_f's steam: 629 <= 917_582
	## holds either way; M_c's waters: 1_048_576 <= 2_686_976 holds either
	## way; Q_g's... the directions swapped instead: dest above for a
	## sinking term, M_b's mercury reads the ring, 0), drop the obstacle
	## test (M_e's mercury reads 2654: the ring cell's fill_all is 0, not
	## full), or drop the off-grid test (M_off indexes cell 31 of 30).
	var a := L.state(6, 5)
	a.obstacle[2] = 0
	a.obstacle[25] = 0
	var a_hg := _add_n(a, 1, 1, 1, H.MERCURY, LIQUID, SPAWN, 0)
	var a_water := _add_n(a, 1, 1, 7, H.WATER, LIQUID, SPAWN, 0)
	_add_n(a, 1, 2, 8, H.MERCURY, LIQUID, SPAWN, 0)
	_add_n(a, 1, 3, 8, H.WATER, LIQUID, SPAWN, 0)
	var off_hg := _add_n(a, 1, 4, 1, H.MERCURY, LIQUID, SPAWN, 0)
	var off_water := _add_n(a, 1, 4, 7, H.WATER, LIQUID, SPAWN, 0)
	var top_steam := _add_n(a, 2, 0, 1, H.STEAM, GAS, SPAWN, 0)
	var top_water := _add_n(a, 2, 0, 7, H.WATER, LIQUID, SPAWN, 0)
	_add_n(a, 2, 1, 8, H.WATER, LIQUID, SPAWN, 0)
	var c_hg := _add_n(a, 2, 2, 1, H.MERCURY, LIQUID, SPAWN, 0)
	var c_water := _add_n(a, 2, 2, 7, H.WATER, LIQUID, SPAWN, 0)
	_add_n(a, 2, 3, 8, H.MERCURY, LIQUID, SPAWN, 0)
	_add_n(a, 3, 2, 8, H.WATER, LIQUID, SPAWN, 0)
	var e_hg := _add_n(a, 3, 3, 1, H.MERCURY, LIQUID, SPAWN, 0)
	var e_water := _add_n(a, 3, 3, 7, H.WATER, LIQUID, SPAWN, 0)
	var f_pure_steam := _add_n(a, 4, 1, 8, H.STEAM, GAS, SPAWN, 0)
	var f_steam := _add_n(a, 4, 2, 1, H.STEAM, GAS, SPAWN, 0)
	var f_water := _add_n(a, 4, 2, 7, H.WATER, LIQUID, SPAWN, 0)
	_add_n(a, 4, 3, 8, H.WATER, LIQUID, SPAWN, 0)
	_to_normalise(a)
	var before := a.particles.duplicate()
	var fluid_cells := 0
	for c in range(a.cell_count):
		if a.type[c] == LiquidConstants.TYPE_FLUID:
			fluid_cells += 1
	LiqBuoyancy.run(a)
	var got: Array[int] = [
		a.live, fluid_cells, a.rho[7], a.rho[13], a.fill_all[13], a.rho[10], a.fill_all[10], a.obstacle[2], a.obstacle[25],
		a.particle(a_hg, W_VEL_Y), a.particle(a_water, W_VEL_Y), a.particle(off_hg, W_VEL_Y), a.particle(off_water, W_VEL_Y),
		a.particle(top_steam, W_VEL_Y), a.particle(top_water, W_VEL_Y), a.particle(c_hg, W_VEL_Y), a.particle(c_water, W_VEL_Y),
		a.particle(e_hg, W_VEL_Y), a.particle(e_water, W_VEL_Y), a.particle(f_pure_steam, W_VEL_Y),
		a.particle(f_steam, W_VEL_Y), a.particle(f_water, W_VEL_Y), a.changed[a.flag],
	]
	var unchanged := a.particles == before
	var b := L.state(6, 5)
	var b_hg := _add_n(b, 1, 1, 1, H.MERCURY, LIQUID, SPAWN, 0)
	var b_water := _add_n(b, 1, 1, 7, H.WATER, LIQUID, SPAWN, 0)
	var b_pure_water := _add_n(b, 1, 2, 8, H.WATER, LIQUID, SPAWN, 0)
	var d_pure_hg := _add_n(b, 2, 1, 8, H.MERCURY, LIQUID, SPAWN, 0)
	var d_hg := _add_n(b, 2, 2, 1, H.MERCURY, LIQUID, SPAWN, 0)
	var d_water := _add_n(b, 2, 2, 7, H.WATER, LIQUID, SPAWN, 0)
	var g_hg := _add_n(b, 3, 1, 1, H.MERCURY, LIQUID, SPAWN, 0)
	_add_n(b, 3, 1, 7, H.WATER, LIQUID, SPAWN, 0)
	var g_seven_hg := _add_n(b, 3, 2, 7, H.MERCURY, LIQUID, SPAWN, 0)
	var h_seven_steam := _add_n(b, 4, 1, 7, H.STEAM, GAS, SPAWN, 0)
	var h_steam := _add_n(b, 4, 2, 1, H.STEAM, GAS, SPAWN, 0)
	var h_water := _add_n(b, 4, 2, 7, H.WATER, LIQUID, SPAWN, 0)
	_to_normalise(b)
	LiqBuoyancy.run(b)
	got.append_array([
		b.fill_all[15], b.rho[15], b.fill_all[10], b.rho[10],
		b.particle(b_hg, W_VEL_Y), b.particle(b_water, W_VEL_Y), b.particle(b_pure_water, W_VEL_Y),
		b.particle(d_water, W_VEL_Y), b.particle(d_hg, W_VEL_Y), b.particle(d_pure_hg, W_VEL_Y),
		b.particle(g_hg, W_VEL_Y), b.particle(g_seven_hg, W_VEL_Y),
		b.particle(h_steam, W_VEL_Y), b.particle(h_water, W_VEL_Y), b.particle(h_seven_steam, W_VEL_Y),
		b.changed[b.flag],
	])
	var expected: Array[int] = [
		104, 13, 2_686_976, 14_155_776, FRAC_ONE, 629, FRAC_ONE, 0, 0,
		0, 0, 0, 0,
		0, 0, 0, 0,
		0, 0, 0,
		0, 0, 0,
		917_504, 14_155_776, 917_504, 628,
		2654, 0, 0,
		-1997, 2654, 0,
		2654, 0,
		-3273, 409, 0,
		1,
	]
	var ok := got == expected and unchanged
	var msg := "expected [(a) live, FLUID cells, rho of M_a, rho and fill_all of P_a, rho and fill_all of S_f, the two opened ring cells; the vel_y of M_a's mercury and water, M_off's, M_top's, M_c's, M_e's, S_f's steam, M_f's steam and water; the flag; (b) fill_all and rho of Q_g and of Q_h; the vel_y of M_b's mercury, its water, W_b's water, M_d's water and mercury, P_d's mercury, M_g's mercury, Q_g's mercury, M_h's steam and water, Q_h's steam; the flag] = %s with (a)'s particle buffer unchanged; got %s, unchanged %s" % [
		str(expected), str(got), str(unchanged)]
	return H.result("buoyancy_supported_by_layer", ok, msg)
