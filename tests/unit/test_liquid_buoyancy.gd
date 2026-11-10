class_name TestLiquidBuoyancy
extends RefCounted
## Unit tests for stage 13b, the Archimedes law on the particle (liquids
## design 2026-11-02, 6.1 stage 13b and 6.6 as amended 2026-11-08 and
## 2026-11-09 after probe 1 and the stage's reviews and 2026-11-10 by
## ruling R61; rulings R20, R22, R23 and R61 of the plan's ledger; plan
## Task 9b and Task 14's fix round 3): every live particle in a
## TYPE_FLUID cell adds div_oriented_i64(GRAVITY_SUBSTEP_Q * (rho_self -
## rho_amb), max(rho_self, rho_amb)) to vel_y, then the cap, with rho_self
## its substance's density_q and rho_amb the density_q of its cell's
## dominant substance (stage 3: the largest amount, the lower id on a
## tie), so that a particle of the majority substance gets 0 and no store
## and only a minority phase moves (R23); unless the layer it would move
## into supports it (R22 on the destination's majority: the term is 0 and
## nothing is stored when the cell below a sinking particle or above a
## rising one is off the grid, an obstacle, or full and its majority not
## lighter, or not heavier, than the particle; and, R61, when the cell
## above a rising particle that is not gas is typed AIR: it is afloat at
## the top of its column's liquid). Every expected value is an
## integer derived by hand in its test's comment (exact T1) on a state of
## a few cells (design 9), stages 1 to 3 then the stage, and the range row
## of the ruling is driven at both ends (exact T3). The fixture's
## densities (CellTestHelpers): water 1_048_576, steam 629, mercury
## 14_155_776, ids 4, 5 and 8, each SPAWN_AMOUNT_Q = 131_072 per particle
## unless the test says otherwise. The law tests put their mixed cells
## where no support applies: between empty cells, and the one whose
## minority is a rising liquid under a FLUID cell that is not full (under
## an empty cell that liquid is afloat, R61); the support test puts them
## against full layers and the ring, and the afloat test under AIR cells
## and under FLUID ones.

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
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const FLUID := LiquidConstants.TYPE_FLUID
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y


static func run_tests() -> Array:
	return [
		_test_buoyancy_quantum(),
		_test_buoyancy_range_bound(),
		_test_buoyancy_supported_by_layer(),
		_test_buoyancy_afloat_at_surface(),
	]


static func _to_normalise(s: LiquidState) -> void:
	## Stages 1 to 3c: the scratch cleared, the lists, the sums and the
	## fields (dominant, fill_all and type among them) that stage 13b reads.
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)
	LiqMass.run(s)
	LiqDensity.run(s)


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
	## On a 6x5 state, cell A = (1, 2) = 13: seven waters and a steam
	## particle (vel_x 1234, vel_y steam_vy); cell B = (2, 2) = 14: seven
	## waters and a mercury particle (vel_y mercury_vy); cell C = (3, 2) =
	## 15: one water and seven mercury particles; every particle
	## SPAWN_AMOUNT_Q at its cell's centre, the rest at velocity 0. The
	## cells above and below A and B are empty and so is the cell below C;
	## the cell above C, (3, 1) = 9, holds four waters, fill_all 524_288 =
	## FLUID_FILL_Q, a FLUID cell that is not full, so no support applies to
	## any of the three tracers: the steam is gas and never afloat, the
	## mercury sinks toward an empty cell, and C's water rises toward a
	## FLUID cell that is not full (under an empty cell it would be afloat,
	## ruling R61: buoyancy_afloat_at_surface).
	## Returns [the steam's index, A's first water, its last, the mercury's,
	## B's first water, its last, C's water, C's first mercury, its last].
	var a := _centre(1, 2)
	var b := _centre(2, 2)
	var out: Array[int] = []
	out.append(L.add(s, a[0], a[1], 1234, steam_vy, H.STEAM, GAS, SPAWN, 0))
	var first_a := _add_n(s, 1, 2, 7, H.WATER, LIQUID, SPAWN, 0)
	out.append_array([first_a, first_a + 6])
	out.append(L.add(s, b[0], b[1], 0, mercury_vy, H.MERCURY, LIQUID, SPAWN, 0))
	var first_b := _add_n(s, 2, 2, 7, H.WATER, LIQUID, SPAWN, 0)
	out.append_array([first_b, first_b + 6])
	out.append(_add_n(s, 3, 2, 1, H.WATER, LIQUID, SPAWN, 0))
	var first_c := _add_n(s, 3, 2, 7, H.MERCURY, LIQUID, SPAWN, 0)
	out.append_array([first_c, first_c + 6])
	_add_n(s, 3, 1, 4, H.WATER, LIQUID, SPAWN, 0)
	return out


static func _plain_cells(s: LiquidState) -> Array[int]:
	## On a 6x5 state, cell (4, 1) = 10: eight waters at the centre,
	## velocity 0; cell (4, 2) = 16: seven steam particles, velocity 0, a
	## FLUID cell of one gas; cell (4, 3) = 22: one water at vel_y 500 and
	## one steam particle at vel_y -700, fill_all 262_144 under
	## FLUID_FILL_Q, so the cell is TYPE_AIR. Returns [the first water of
	## cell 10, the last, the first steam of cell 16, the last, cell 22's
	## water, its steam].
	var first_w := _add_n(s, 4, 1, 8, H.WATER, LIQUID, SPAWN, 0)
	var first_s := _add_n(s, 4, 2, 7, H.STEAM, GAS, SPAWN, 0)
	var air_water := _add_n(s, 4, 3, 1, H.WATER, LIQUID, SPAWN, 500)
	var air_steam := _add_n(s, 4, 3, 1, H.STEAM, GAS, SPAWN, -700)
	return [first_w, first_w + 7, first_s, first_s + 6, air_water, air_steam]


static func _test_buoyancy_quantum() -> Dictionary:
	## The law of stage 13b (design 6.6 as amended; rulings R20 and R23): a
	## = g * (rho_self - rho_amb) / max(rho_self, rho_amb), rho_amb the
	## density_q of the cell's dominant substance, the quotient by
	## orientation, added to vel_y and capped, where no layer supports the
	## particle (the cells above and below A and B and the cell below C are
	## empty, and the cell above C holds four waters, FLUID and not full;
	## the support is buoyancy_supported_by_layer's and, for a rising
	## particle under an AIR cell, buoyancy_afloat_at_surface's: before
	## ruling R61 C lay under an empty cell and read the same -3033, which
	## R61 takes away there and keeps here). (a) A 6x5 state, stages 1
	## to 3 then the stage. Cell A = (1, 2) = 13 holds seven waters and a
	## steam particle of SPAWN_AMOUNT_Q each: water's 917_504 outweighs the
	## steam's 131_072, so dominant[13] = WATER and rho_amb = 1_048_576;
	## the steam particle (629) gets div_oriented_i64(3276 * (629 -
	## 1_048_576), max(629, 1_048_576)) = -(3276 * 1_047_947 / 1_048_576) =
	## -(3_433_074_372 / 1_048_576) = -(3274.03) = -3274, upward (y grows
	## downward), and each water, its density its cell's medium, 0: the
	## stage skips it before any store. Cell B = (2, 2) = 14 holds seven
	## waters and a mercury particle: dominant WATER; the mercury
	## (14_155_776) gets div_oriented_i64(3276 * (14_155_776 - 1_048_576),
	## 14_155_776) = 3276 * 13_107_200 / 14_155_776 = 42_939_187_200 /
	## 14_155_776 = 3033.33, floor 3033, downward; each water 0. Cell C =
	## (3, 2) = 15 holds one water and seven mercury particles: dominant
	## MERCURY, rho_amb 14_155_776; the water gets div_oriented_i64(3276 *
	## (1_048_576 - 14_155_776), 14_155_776) = -(42_939_187_200 /
	## 14_155_776) = -3033, upward, into cell (3, 1) = 9 above it, whose
	## four waters make fill_all 4 * 131_072 = 524_288, FLUID and under
	## FRAC_ONE; each mercury particle 0. Cell (4, 1) =
	## 10 holds eight waters: dominant WATER, rho_amb its own, the term 0
	## and nothing stored. Cell (4, 2) = 16 holds seven steam particles, a
	## FLUID cell of one gas (fill_all 917_504 >= FLUID_FILL_Q): dominant
	## STEAM, the term exactly 0 although stage 3's floor reads its rho as
	## 628 (R23: the medium rule has no floor artefact). Cell (4, 3) = 22
	## holds one water at vel_y 500 and one steam particle at vel_y -700:
	## fill_all 262_144 is under FLUID_FILL_Q = 524_288, the cell is
	## TYPE_AIR and the stage leaves both (a droplet in flight takes gravity
	## from stage 14, design 6.2). The steam's vel_x 1234 stays (a law on
	## vel_y). The flag: stages 1 to 3 store scratch alone and leave
	## changed[flag] 0 after LiqClear (ruling R17); the stage stores a
	## different vel_y through set_particle, so it reads 1. (b) A state
	## holding cells 10, 16 and 22 alone: the majority gets 0, the AIR cell
	## is skipped, nothing is stored, the flag stays 0 and no vel_y moves: a
	## pool of one liquid, or one gas, gets no term and its fixed point
	## stands (design 6.4). (c) The cap: the mixed cells again with the
	## steam at vel_y -654_000 and the mercury at 654_000: -654_000 - 3274 =
	## -657_274 is clamped to -VEL_CAP_Q = -655_360 and 654_000 + 3033 =
	## 657_033 to 655_360 (design 4's cap). Break: measure against the
	## cell's mean rho, the stage's first form (the steam reads -3273, A's
	## waters +409, B's -1997 and cell 16's steam +5: the first review's
	## churn and the floors); shift the product by 20 instead of dividing
	## by max(rho_self, rho_amb) (the mercury reads 42_939_187_200 >> 20 =
	## 40_950; the steam reads -3274 either way, its divisor being water's
	## 2^20); take the own-mass form g * (1 - rho_amb / rho_self) of the
	## design's first wording (the steam reads 3276 - mul_div(3276,
	## 1_048_576, 629) = 3276 - 5_461_263 = -5_457_987, the 1666 g of design
	## 6.6, which the cap clamps to -655_360: a bubble at the speed cap in
	## one substep); flip the sign (the steam sinks at +3274); drop the cap
	## ((c) stores -657_274 and 657_033); or apply the stage in an AIR cell
	## (cell 22's steam reads -700 - 3274).
	var s := L.state(6, 5)
	var mixed := _mixed_cells(s, 0, 0)
	var plain := _plain_cells(s)
	_to_normalise(s)
	var flag_before := s.changed[s.flag]
	LiqBuoyancy.run(s)
	var got: Array[int] = [
		s.dominant[13], s.dominant[14], s.dominant[15], s.dominant[10], s.dominant[16], s.type[22], s.fill_all[16],
		s.type[9], s.fill_all[9],
		s.particle(mixed[0], W_VEL_Y), s.particle(mixed[0], W_VEL_X),
		s.particle(mixed[1], W_VEL_Y), s.particle(mixed[2], W_VEL_Y),
		s.particle(mixed[3], W_VEL_Y), s.particle(mixed[4], W_VEL_Y), s.particle(mixed[5], W_VEL_Y),
		s.particle(mixed[6], W_VEL_Y), s.particle(mixed[7], W_VEL_Y), s.particle(mixed[8], W_VEL_Y),
		s.particle(plain[0], W_VEL_Y), s.particle(plain[1], W_VEL_Y),
		s.particle(plain[2], W_VEL_Y), s.particle(plain[3], W_VEL_Y),
		s.particle(plain[4], W_VEL_Y), s.particle(plain[5], W_VEL_Y),
		flag_before, s.changed[s.flag],
	]
	var t := L.state(6, 5)
	var alone := _plain_cells(t)
	_to_normalise(t)
	LiqBuoyancy.run(t)
	got.append_array([t.changed[t.flag], t.particle(alone[0], W_VEL_Y), t.particle(alone[2], W_VEL_Y),
		t.particle(alone[4], W_VEL_Y), t.particle(alone[5], W_VEL_Y)])
	var u := L.state(6, 5)
	var capped := _mixed_cells(u, -654_000, 654_000)
	_to_normalise(u)
	LiqBuoyancy.run(u)
	got.append_array([u.particle(capped[0], W_VEL_Y), u.particle(capped[3], W_VEL_Y)])
	var expected: Array[int] = [
		H.WATER, H.WATER, H.MERCURY, H.WATER, H.STEAM, LiquidConstants.TYPE_AIR, 917_504,
		FLUID, 524_288,
		-3274, 1234,
		0, 0,
		3033, 0, 0,
		-3033, 0, 0,
		0, 0,
		0, 0,
		500, -700,
		0, 1,
		0, 0, 0, 500, -700,
		-CAP, CAP,
	]
	var ok := got == expected
	var msg := "expected [dominant of cells 13, 14, 15, 10 and 16, the type of cell 22, cell 16's fill_all; the type and fill_all of cell 9 above C; the steam's vel_y and vel_x, two waters of A; the mercury's vel_y, two waters of B; C's water and two of its mercury; two waters of cell 10; two steam of cell 16; the AIR cell's water and steam; the flag before and after; the plain state's flag and four vel_y; the capped steam and mercury] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("buoyancy_quantum", ok, msg)


static func _test_buoyancy_range_bound() -> Dictionary:
	## The range row of ruling R20 (exact T3), on R23's ambient: the product
	## GRAVITY_SUBSTEP_Q * |rho_self - rho_amb| is at most 3276 * 14_155_776
	## = 46_374_322_176 (the densest substance against a medium of nothing,
	## which no FLUID cell has), under 2^63 (one imulExtended product on the
	## GPU, native on the twin, R7), and the quotient at most 3276 since
	## |rho_self - rho_amb| never exceeds max(rho_self, rho_amb), so vel_y
	## plus the term fits a word before the cap. Driven at both ends on a
	## 4x5 state (the two cells in row 2, empty cells above and below them,
	## so no support applies: the sinking mercury's destination is empty,
	## and the rising particle is steam, a gas, which is never afloat,
	## ruling R61), stages 1 to 3 then the stage. Cell (1, 2) =
	## 9: eight steam particles of SPAWN_AMOUNT_Q and a mercury particle of
	## amount 1: dominant STEAM (1_048_576 against 1), rho_amb 629,
	## fill_all 1_048_577, a FLUID cell; the mercury particle gets
	## div_oriented_i64(3276 * (14_155_776 - 629), 14_155_776) =
	## 46_372_261_572 / 14_155_776 = 3275.85, floor 3275, the product
	## 2_060_604 under the row's bound, and each steam particle, the medium,
	## 0. Cell (2, 2) = 10: eight mercury particles and a steam particle of
	## amount 1: dominant MERCURY, rho_amb 14_155_776; the steam particle
	## gets div_oriented_i64(3276 * (629 - 14_155_776), 14_155_776) =
	## -(46_372_261_572 / 14_155_776) = -3275 and each mercury particle 0.
	## Both magnitudes are under GRAVITY_SUBSTEP_Q and every store passed
	## set_particle's word guard. Break: divide by rho_amb alone (the
	## mercury in the steam cell reads 46_372_261_572 / 629 = 73_723_786,
	## past the cap, so 655_360), divide before multiplying (3276 *
	## (14_155_147 / 14_155_776) = 0 for it), form the product in a word
	## (46_372_261_572 wraps), or measure against the mean rho (the steam
	## particles of cell 9 read -61, cell 10's mercury 0 still).
	var s := L.state(4, 5)
	var hg_in_steam := _add_n(s, 1, 2, 1, H.MERCURY, LIQUID, 1, 0)
	var steam_first := _add_n(s, 1, 2, 8, H.STEAM, GAS, SPAWN, 0)
	var steam_in_hg := _add_n(s, 2, 2, 1, H.STEAM, GAS, 1, 0)
	var hg_first := _add_n(s, 2, 2, 8, H.MERCURY, LIQUID, SPAWN, 0)
	_to_normalise(s)
	LiqBuoyancy.run(s)
	var product_hg := GRAVITY * (s.substance_density[H.MERCURY] - s.substance_density[s.dominant[9]])
	var product_steam := GRAVITY * (s.substance_density[H.STEAM] - s.substance_density[s.dominant[10]])
	var got: Array[int] = [
		s.dominant[9], s.fill_all[9], s.type[9], s.dominant[10], s.fill_all[10], s.type[10],
		s.particle(hg_in_steam, W_VEL_Y), s.particle(steam_first, W_VEL_Y),
		s.particle(steam_in_hg, W_VEL_Y), s.particle(hg_first, W_VEL_Y),
		product_hg, product_steam,
	]
	var expected: Array[int] = [
		H.STEAM, 1_048_577, FLUID, H.MERCURY, 1_048_577, FLUID,
		3275, 0,
		-3275, 0,
		46_372_261_572, -46_372_261_572,
	]
	var bound := GRAVITY * s.substance_density[H.MERCURY]
	var within := (bound == 46_374_322_176 and absi(product_hg) <= bound and absi(product_steam) <= bound
		and absi(s.particle(hg_in_steam, W_VEL_Y)) <= GRAVITY and absi(s.particle(steam_in_hg, W_VEL_Y)) <= GRAVITY)
	var ok := got == expected and within
	var msg := "expected [cell 9's dominant, fill_all and type, cell 10's; the mercury particle's vel_y in the steam cell and a steam's; the steam particle's in the mercury cell and a mercury's; the two products] = %s with the products under the row's bound 46_374_322_176 and the quotients under GRAVITY_SUBSTEP_Q; got %s, within %s" % [
		str(expected), str(got), str(within)]
	return H.result("buoyancy_range_bound", ok, msg)


static func _test_buoyancy_supported_by_layer() -> Dictionary:
	## The support rule (ruling R22, amending R20 after the stage's first
	## review, restated by R23 on the destination's majority): the term is
	## the buoyant push toward dest, the cell below a sinking particle (a
	## positive term) or above a rising one, and a packed layer supports it:
	## the term is 0, and nothing is stored, when dest is off the grid or an
	## obstacle, or when dest is full (fill_all >= FRAC_ONE) and the
	## density_q of its dominant substance is not lighter than the particle
	## for a sinking term (>= rho_self) or not heavier for a rising one (<=
	## rho_self); otherwise the term applies. A majority particle gets 0
	## before any support test (R23), so the cases are on minority
	## particles: M is seven waters and one tracer, N one water and seven
	## mercury particles. Every particle SPAWN_AMOUNT_Q at velocity 0,
	## stages 1 to 3 then the stage. (a) The supported state, a 6x5 state
	## where no particle stores: M_a = (1, 1) = 7 with a mercury tracer over
	## P_a = (1, 2) = 13, eight mercury particles (dominant MERCURY, a full
	## cell): the tracer's term is +3033 (buoyancy_quantum derives it) but
	## dest is full and its majority not lighter, 0. W_c = (2, 1) = 8, eight
	## waters, over N_c = (2, 2) = 14 over P_c = (2, 3) = 20, eight mercury:
	## N_c's water's term is -3033 but dest W_c is full and its majority
	## not heavier (1_048_576 <= 1_048_576), 0; N_c's mercury are the
	## majority, 0. W_e = (3, 2) = 15, eight waters, over M_e = (3, 3) = 21
	## with a mercury tracer in the bottom interior row: its dest (3, 4) =
	## 27 is the ring, 0. S_f = (4, 1) = 10, eight steam particles (a full
	## cell, dominant STEAM), over M_f = (4, 2) = 16 with a steam tracer over
	## W_f = (4, 3) = 22, eight waters: the steam's term is -3274 but dest is
	## full and its majority not heavier (629 <= 629), 0. The grid's edges:
	## the ring cells (2, 0) = 2 and (1, 4) = 25 are opened by hand (obstacle
	## 0) and hold M_top, a steam tracer with seven waters, and M_off, a
	## mercury tracer with seven waters, over W_1 = (1, 3) = 19, eight
	## waters: M_top's steam would rise off the grid, 0; M_off's mercury
	## would sink off the grid (index 31 of 30 cells), 0. Every water of the
	## M cells and every pure cell's particle is its cell's majority, 0. So
	## the particle buffer after the stage equals the buffer before it and
	## the flag stays 0 (104 particles in 13 cells, every one FLUID). (b)
	## The applying state, a 7x5 state: M_b = (1, 1) = 8 with a mercury
	## tracer over W_b = (1, 2) = 15, eight waters: dest full but its
	## majority lighter (1_048_576 < 14_155_776), +3033. P_d = (2, 1) = 9,
	## eight mercury, over N_d = (2, 2) = 16: N_d's water's dest is full and
	## its majority heavier (14_155_776 > 1_048_576), -3033; N_d's mercury
	## 0. M_g = (3, 1) = 10 with a mercury tracer over Q_g = (3, 2) = 17,
	## seven mercury particles (fill_all 917_504, not full): the tracer's
	## dest is not full, so +3033 although its majority is as dense as it;
	## Q_g's own particles 0. Q_h = (4, 1) = 11, seven steam particles
	## (dominant STEAM, 0 for its own: no floor artefact at seven), over M_h
	## = (4, 2) = 18 with a steam tracer: dest not full, -3274; M_h's waters
	## 0. T = (5, 2) = 19, four waters and four mercury particles between
	## empty cells: the tie goes to the lower id, dominant WATER, so the
	## four mercury particles are the minority, +3033 toward the empty cell
	## below, and the four waters 0. The flag reads 1. Break: drop the
	## support test (M_a's mercury reads 3033, N_c's water -3033, M_f's
	## steam -3274, and (a)'s flag 1), test dest's fill with > instead of
	## >= (a cell at exactly FRAC_ONE supports nothing: M_a's mercury
	## 3033), swap the directions (dest above for a sinking term: M_b's
	## mercury reads the ring, 0), drop the obstacle test (M_e's mercury
	## reads 3033: a ring cell's fill_all is 0, not full), drop the off-grid
	## test (M_off indexes cell 31 of 30), or tie stage 3 to the higher id
	## (T's waters read -3033 and its mercury 0).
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
	var c_water := _add_n(a, 2, 2, 1, H.WATER, LIQUID, SPAWN, 0)
	var c_hg := _add_n(a, 2, 2, 7, H.MERCURY, LIQUID, SPAWN, 0)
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
		if a.type[c] == FLUID:
			fluid_cells += 1
	LiqBuoyancy.run(a)
	var got: Array[int] = [
		a.live, fluid_cells, a.dominant[7], a.dominant[13], a.fill_all[13], a.dominant[14], a.dominant[10], a.fill_all[10],
		a.obstacle[2], a.obstacle[25],
		a.particle(a_hg, W_VEL_Y), a.particle(a_water, W_VEL_Y), a.particle(off_hg, W_VEL_Y), a.particle(off_water, W_VEL_Y),
		a.particle(top_steam, W_VEL_Y), a.particle(top_water, W_VEL_Y), a.particle(c_water, W_VEL_Y), a.particle(c_hg, W_VEL_Y),
		a.particle(e_hg, W_VEL_Y), a.particle(e_water, W_VEL_Y), a.particle(f_pure_steam, W_VEL_Y),
		a.particle(f_steam, W_VEL_Y), a.particle(f_water, W_VEL_Y), a.changed[a.flag],
	]
	var unchanged := a.particles == before
	var b := L.state(7, 5)
	var b_hg := _add_n(b, 1, 1, 1, H.MERCURY, LIQUID, SPAWN, 0)
	var b_water := _add_n(b, 1, 1, 7, H.WATER, LIQUID, SPAWN, 0)
	var b_pure_water := _add_n(b, 1, 2, 8, H.WATER, LIQUID, SPAWN, 0)
	var d_pure_hg := _add_n(b, 2, 1, 8, H.MERCURY, LIQUID, SPAWN, 0)
	var d_water := _add_n(b, 2, 2, 1, H.WATER, LIQUID, SPAWN, 0)
	var d_hg := _add_n(b, 2, 2, 7, H.MERCURY, LIQUID, SPAWN, 0)
	var g_hg := _add_n(b, 3, 1, 1, H.MERCURY, LIQUID, SPAWN, 0)
	_add_n(b, 3, 1, 7, H.WATER, LIQUID, SPAWN, 0)
	var g_seven_hg := _add_n(b, 3, 2, 7, H.MERCURY, LIQUID, SPAWN, 0)
	var h_seven_steam := _add_n(b, 4, 1, 7, H.STEAM, GAS, SPAWN, 0)
	var h_steam := _add_n(b, 4, 2, 1, H.STEAM, GAS, SPAWN, 0)
	var h_water := _add_n(b, 4, 2, 7, H.WATER, LIQUID, SPAWN, 0)
	var t_water := _add_n(b, 5, 2, 4, H.WATER, LIQUID, SPAWN, 0)
	var t_hg := _add_n(b, 5, 2, 4, H.MERCURY, LIQUID, SPAWN, 0)
	_to_normalise(b)
	LiqBuoyancy.run(b)
	got.append_array([
		b.fill_all[17], b.dominant[17], b.fill_all[11], b.dominant[11], b.dominant[19],
		b.particle(b_hg, W_VEL_Y), b.particle(b_water, W_VEL_Y), b.particle(b_pure_water, W_VEL_Y),
		b.particle(d_water, W_VEL_Y), b.particle(d_hg, W_VEL_Y), b.particle(d_pure_hg, W_VEL_Y),
		b.particle(g_hg, W_VEL_Y), b.particle(g_seven_hg, W_VEL_Y),
		b.particle(h_steam, W_VEL_Y), b.particle(h_water, W_VEL_Y), b.particle(h_seven_steam, W_VEL_Y),
		b.particle(t_hg, W_VEL_Y), b.particle(t_hg + 3, W_VEL_Y), b.particle(t_water, W_VEL_Y), b.particle(t_water + 3, W_VEL_Y),
		b.changed[b.flag],
	])
	var expected: Array[int] = [
		104, 13, H.WATER, H.MERCURY, FRAC_ONE, H.MERCURY, H.STEAM, FRAC_ONE,
		0, 0,
		0, 0, 0, 0,
		0, 0, 0, 0,
		0, 0, 0,
		0, 0, 0,
		917_504, H.MERCURY, 917_504, H.STEAM, H.WATER,
		3033, 0, 0,
		-3033, 0, 0,
		3033, 0,
		-3274, 0, 0,
		3033, 3033, 0, 0,
		1,
	]
	var ok := got == expected and unchanged
	var msg := "expected [(a) live, FLUID cells, dominant of M_a, dominant and fill_all of P_a, dominant of N_c, dominant and fill_all of S_f, the two opened ring cells; the vel_y of M_a's mercury and water, M_off's, M_top's, N_c's water and mercury, M_e's, S_f's steam, M_f's steam and water; the flag; (b) fill_all and dominant of Q_g, of Q_h, dominant of T; the vel_y of M_b's mercury, its water, W_b's water, N_d's water and mercury, P_d's mercury, M_g's mercury, Q_g's mercury, M_h's steam and water, Q_h's steam, two of T's mercury and two of its waters; the flag] = %s with (a)'s particle buffer unchanged; got %s, unchanged %s" % [
		str(expected), str(got), str(unchanged)]
	return H.result("buoyancy_supported_by_layer", ok, msg)


static func _afloat_column(s: LiquidState, x: int, medium: int, tracer_sub: int, tracer_kind: int, above: int) -> Array[int]:
	## Column x of the afloat fixture, every particle at its cell's centre
	## at velocity 0: the mixed cell (x, 2) holds one tracer of tracer_sub
	## and tracer_kind and seven particles of medium (KIND_LIQUID), all of
	## SPAWN_AMOUNT_Q, and the cell (x, 1) above it is laid by above: 0
	## empty; 1 three waters and one water of SPAWN_AMOUNT_Q - 1, fill_all
	## 524_287, one quantum under FLUID_FILL_Q; 2 four waters, 524_288,
	## FLUID_FILL_Q exactly; 3 eight waters, a full cell; 4 four steam
	## particles (KIND_GAS), fill_all 524_288 with no fill_liquid. Returns
	## [the tracer's index, the mixed cell's first medium particle].
	var tracer := _add_n(s, x, 2, 1, tracer_sub, tracer_kind, SPAWN, 0)
	var first := _add_n(s, x, 2, 7, medium, LIQUID, SPAWN, 0)
	match above:
		1:
			_add_n(s, x, 1, 3, H.WATER, LIQUID, SPAWN, 0)
			_add_n(s, x, 1, 1, H.WATER, LIQUID, SPAWN - 1, 0)
		2:
			_add_n(s, x, 1, 4, H.WATER, LIQUID, SPAWN, 0)
		3:
			_add_n(s, x, 1, 8, H.WATER, LIQUID, SPAWN, 0)
		4:
			_add_n(s, x, 1, 4, H.STEAM, GAS, SPAWN, 0)
	return [tracer, first]


static func _test_buoyancy_afloat_at_surface() -> Dictionary:
	## The afloat clause of the support rule (ruling R61 of 2026-11-10,
	## amending R22 and R23): a rising particle that is not gas is supported
	## when the cell above it is typed AIR, which is no obstacle and
	## fill_all under FLUID_FILL_Q (stage 3c's rule, read from the fill:
	## stage 3b asks the same predicate before 3c stores the type). It is
	## afloat at the top of its column's liquid: buoyancy lifts a particle
	## through liquid, and above the top FLUID cell there is none. It takes
	## no push and, through rests_in_medium, weighs as its medium (R24). A
	## gas particle is never afloat (it leaves through the surface), so its
	## push stands. Under a FLUID cell that is not full the push stands for
	## every kind (the particle rises into that cell and is afloat there),
	## and under a full cell R22's clause decides as before. (a) A 15x5
	## state, stages 1 to 3 then the stage, every particle SPAWN_AMOUNT_Q =
	## 131_072 at its cell's centre at velocity 0. Thirteen mixed cells in
	## row 2, (x, 2) = 30 + x, each one tracer and seven particles of its
	## medium, under cell (x, 1) = 15 + x; row 3 is empty. Three tracers:
	## water in mercury (N, KIND_LIQUID: the term is -3033,
	## buoyancy_quantum derives it); ash sediment in water (A,
	## KIND_SEDIMENT, ash's density_q 524_288: div_oriented_i64(3276 *
	## (524_288 - 1_048_576), 1_048_576) = -(3276 * 524_288 / 1_048_576) =
	## -1638 exactly); steam in water (S, KIND_GAS: -3274). Five cells
	## above: empty, fill_all 0, AIR; three waters and one of 131_071,
	## fill_all 3 * 131_072 + 131_071 = 524_287, one quantum under
	## FLUID_FILL_Q = 524_288, AIR; four waters, 524_288, FLUID and not
	## full; eight waters, 1_048_576, full; four steam particles, fill_all
	## 524_288 and fill_liquid 0, FLUID (the type reads fill_all). Columns
	## 1 to 5, N: under the empty cell and under 524_287 the water is
	## afloat, 0; under four waters it is pushed, -3033; under the full
	## water cell 0 as before the ruling (full, and its majority not
	## heavier than the particle, R22); under the four steam particles
	## -3033 (FLUID, not full). Columns 6 to 9, A: 0 under the empty cell
	## and under 524_287; -1638 under four waters; -1638 under the full
	## water cell (full, and its majority heavier: a light tracer still
	## rises through a full column). Columns 10 to 13, S: -3274 in all four
	## places, as before the ruling. rests_in_medium reads true for the
	## five tracers held (columns 1, 2, 4, 6 and 7) and false for the eight
	## pushed, and true for the first particle of every mixed cell's
	## majority, which stores nothing. The stage stores the eight pushed
	## tracers' vel_y and nothing else: eight words of the particle buffer
	## differ, and the flag goes from 0 to 1. (b) The floating layer's
	## fixed point: a state holding columns 1, 2, 4, 6 and 7 alone stores
	## nothing, the buffer after the stage equals the buffer before it and
	## the flag stays 0. Break: drop the clause (columns 1, 2, 6 and 7
	## read -3033, -3033, -1638 and -1638, and (b) stores); drop the gas
	## exception (columns 10 and 11 read 0); hold under any cell that is
	## not full, the diagnostic S2 of Task 14's fix round 2 (columns 3, 5
	## and 8 read 0); compare the fill with <= (the cells above columns 3,
	## 5 and 8 hold exactly FLUID_FILL_Q: 0 there); or read fill_liquid
	## for the fill (column 5 reads 0).
	var s := L.state(15, 5)
	var above: Array[int] = [0, 1, 2, 3, 4, 0, 1, 2, 3, 0, 1, 2, 3]
	var tracers: Array[int] = []
	var firsts: Array[int] = []
	for k in range(13):
		var pair: Array[int]
		if k < 5:
			pair = _afloat_column(s, k + 1, H.MERCURY, H.WATER, LIQUID, above[k])
		elif k < 9:
			pair = _afloat_column(s, k + 1, H.WATER, H.ASH, SEDIMENT, above[k])
		else:
			pair = _afloat_column(s, k + 1, H.WATER, H.STEAM, GAS, above[k])
		tracers.append(pair[0])
		firsts.append(pair[1])
	_to_normalise(s)
	var predicate: Array[bool] = []
	var majority: Array[bool] = []
	for k in range(13):
		predicate.append(LiqBuoyancy.rests_in_medium(s, tracers[k]))
		majority.append(LiqBuoyancy.rests_in_medium(s, firsts[k]))
	var got: Array[int] = [s.dominant[31], s.dominant[36], s.dominant[40], s.fill_liquid[20]]
	for k in range(13):
		got.append_array([s.type[16 + k], s.fill_all[16 + k]])
	var before := s.particles.duplicate()
	var flag_before := s.changed[s.flag]
	LiqBuoyancy.run(s)
	for k in range(13):
		got.append_array([s.particle(tracers[k], W_VEL_Y), s.particle(firsts[k], W_VEL_Y)])
	var stores := 0
	for w in range(before.size()):
		if s.particles[w] != before[w]:
			stores += 1
	got.append_array([stores, flag_before, s.changed[s.flag]])
	var t := L.state(15, 5)
	_afloat_column(t, 1, H.MERCURY, H.WATER, LIQUID, 0)
	_afloat_column(t, 2, H.MERCURY, H.WATER, LIQUID, 1)
	_afloat_column(t, 4, H.MERCURY, H.WATER, LIQUID, 3)
	_afloat_column(t, 6, H.WATER, H.ASH, SEDIMENT, 0)
	_afloat_column(t, 7, H.WATER, H.ASH, SEDIMENT, 1)
	_to_normalise(t)
	var t_before := t.particles.duplicate()
	LiqBuoyancy.run(t)
	var fixed := t.particles == t_before and t.changed[t.flag] == 0
	var air := LiquidConstants.TYPE_AIR
	var expected: Array[int] = [
		H.MERCURY, H.WATER, H.WATER, 0,
		air, 0, air, 524_287, FLUID, 524_288, FLUID, 1_048_576, FLUID, 524_288,
		air, 0, air, 524_287, FLUID, 524_288, FLUID, 1_048_576,
		air, 0, air, 524_287, FLUID, 524_288, FLUID, 1_048_576,
		0, 0, 0, 0, -3033, 0, 0, 0, -3033, 0,
		0, 0, 0, 0, -1638, 0, -1638, 0,
		-3274, 0, -3274, 0, -3274, 0, -3274, 0,
		8, 0, 1,
	]
	var expected_predicate: Array[bool] = [true, true, false, true, false, true, true, false, false, false, false, false, false]
	var all_true: Array[bool] = []
	all_true.resize(13)
	all_true.fill(true)
	var ok := got == expected and predicate == expected_predicate and majority == all_true and fixed
	var msg := "expected [dominant of the mixed cells of columns 1, 6 and 10, the fill_liquid of the steam cell over column 5; the type and fill_all of the cell above each of the 13 columns; each column's tracer's vel_y and a majority particle's; the words stored, the flag before and after] = %s, rests_in_medium of the tracers %s and of the majority particles all true, and the afloat state a fixed point; got %s, the tracers %s, the majority %s, fixed %s" % [
		str(expected), str(expected_predicate), str(got), str(predicate), str(majority), str(fixed)]
	return H.result("buoyancy_afloat_at_surface", ok, msg)
