class_name TestLiquidParticles
extends RefCounted
## Unit tests for the twin's particle stages 13 and 14 (liquids design
## 2026-11-02, 6.1 stages 13 and 14, 6.2, 6.4, 6.8): the grid-to-particle
## blend with the rest rule and the cap, and the advection with its
## carries, its wall test, its gravity on a particle in the air and its
## push-out. Each test types the cells by hand, as stage 3 would without
## its sums (the obstacle ring TYPE_WALL, the FLUID cells named, the rest
## TYPE_AIR), sets the faces it needs (every face of a lattice at one
## value, so a bilinear sample reads that value exactly whatever the
## weights) and reads the particle's six motion words after the stage;
## every expected value is an integer derived by hand in its test's
## comment (exact T1), on grids of a few cells (design 9).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const FLUID := LiquidConstants.TYPE_FLUID
const WALL := LiquidConstants.TYPE_WALL
const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const REST := LiquidConstants.REST_SPEED_Q
const CAP := LiquidConstants.VEL_CAP_Q
const GRAVITY := LiquidConstants.GRAVITY_SUBSTEP_Q


static func run_tests() -> Array:
	return [
		_test_g2p_flip_blend(),
		_test_g2p_rest_rule(),
		_test_g2p_cap(),
		_test_g2p_sample_weight_sum(),
		_test_advect_carry_exact(),
		_test_advect_wall_clamp(),
		_test_advect_air_gravity(),
		_test_advect_push_out_order(),
		_test_g2p_carried_air_particle_follows_grid(),
		_test_advect_carried_air_particle_no_gravity(),
	]


static func _words(s: LiquidState, i: int) -> Array[int]:
	## Particle i's six motion words: pos_x, pos_y, vel_x, vel_y, carry_x,
	## carry_y.
	return [
		s.particle(i, LiquidConstants.W_POS_X), s.particle(i, LiquidConstants.W_POS_Y),
		s.particle(i, LiquidConstants.W_VEL_X), s.particle(i, LiquidConstants.W_VEL_Y),
		s.particle(i, LiquidConstants.W_CARRY_X), s.particle(i, LiquidConstants.W_CARRY_Y),
	]


static func _g2p_centre(fluid: bool, u_val: int, u_old_val: int, v_val: int, v_old_val: int, vx: int, vy: int) -> Array[int]:
	## One water particle at the centre of cell (1, 1) = 5 of a 4x4 state,
	## (POS_ONE + HALF, POS_ONE + HALF) = (98_304, 98_304), with velocity
	## (vx, vy), the cell FLUID when fluid (else the AIR of typed_state),
	## every u face at u_val, every u_old at u_old_val, every v at v_val
	## and every v_old at v_old_val: its six motion words after
	## LiqG2p.run. The u sample (98_304, 98_304 - 32_768 = 65_536) has x0
	## = 1 with fx = 32_768 and y0 = 1 with fy = 0, so u(1, 1) and u(2,
	## 1) take 32_768 each (the two below take 0); the v sample (65_536,
	## 98_304) has fx = 0 and fy = 32_768, so v(1, 1) and v(1, 2) take
	## 32_768 each; both weight sums are 65_536 and a uniform lattice
	## samples to its value exactly.
	var s := L.typed_state(4, 4)
	if fluid:
		s.type[5] = FLUID
	s.u.fill(u_val)
	s.u_old.fill(u_old_val)
	s.v.fill(v_val)
	s.v_old.fill(v_old_val)
	var i := L.add(s, POS_ONE + HALF, POS_ONE + HALF, vx, vy, H.WATER, LIQUID, SPAWN, 0)
	LiqG2p.run(s)
	return _words(s, i)


static func _advect(s: LiquidState, n: int) -> void:
	## n substeps of stage 14 alone.
	for _k in range(n):
		LiqAdvect.run(s)


static func _test_g2p_flip_blend() -> Dictionary:
	## Stage 13 (design 6.1 stage 13): per axis, pic and old the bilinear
	## samples of the new and the saved faces, delta = pic - old, and vel
	## = vel + delta * FLIP_NUM / FLIP_DEN + (pic - vel) * (FLIP_DEN -
	## FLIP_NUM) / FLIP_DEN with 19 / 20, each quotient by orientation
	## (B5). A 4x4 state (u_index(x, y) = y * 5 + x, v_index(x, y) = y * 4
	## + x), cell (2, 1) = 6 FLUID, one particle exactly on the face u(2,
	## 1) = 7, at (2 * POS_ONE, POS_ONE + HALF) = (131_072, 98_304): its u
	## sample is (131_072, 65_536), x0 = 2 with fx = 0 and y0 = 1 with fy =
	## 0, so u 7 takes the whole weight 65_536 and u 8, u 12 and u 13 take
	## 0, and pic_x = u 7, old_x = u_old 7 whatever the other faces hold;
	## its v sample (98_304, 98_304) has fx = fy = 32_768, the four v
	## faces 5, 6, 9, 10 taking 16_384 each over a zero lattice, so pic_y
	## = old_y = 0. (a) u 7 = 1200, u_old 7 = 1100, vel (1000, 1000):
	## delta 100, 100 * 19 / 20 = 1900 / 20 = 95; (1200 - 1000) * 1 / 20 =
	## 10; vel_x = 1000 + 95 + 10 = 1105 (the brief's); vel_y = 1000 + 0 +
	## (0 - 1000) / 20 = 1000 - 50 = 950, the PIC share's pull toward a
	## still grid. (b) The mirror, -1200, -1100, (-1000, -1000): -1900 /
	## 20 = -95, -200 / 20 = -10, -1105; and 1000 / 20 = 50, -950. (c)
	## The inexact quotients: u 7 = 1203, u_old 7 = 1100, vel (1000, 0):
	## delta 103, 103 * 19 = 1957, 1957 / 20 = 97 (97.85 floored); 203 /
	## 20 = 10 (10.15); vel_x = 1107, vel_y = 0. (d) (c) mirrored: -1957 /
	## 20 = -97 and -203 / 20 = -10 by orientation (a floor would give -98
	## and -11), vel_x = -1107 (a floor -1109). No speed is under
	## REST_SPEED_Q or over the cap; positions and carries are untouched.
	## Break: take the new field alone (a pure PIC reads 1200), the delta
	## alone (a pure FLIP 1100), swap the new and the saved faces (1000 -
	## 95 + 10 = 915), floor the negative quotients ((d) -1109), or move
	## a particle here.
	var expected: Array[int] = []
	var got: Array[int] = []
	var cases: Array[Array] = [
		[1200, 1100, 1000, 1000, 1105, 950],
		[-1200, -1100, -1000, -1000, -1105, -950],
		[1203, 1100, 1000, 0, 1107, 0],
		[-1203, -1100, -1000, 0, -1107, 0],
	]
	for case: Array in cases:
		var u_val: int = case[0]
		var u_old_val: int = case[1]
		var vx: int = case[2]
		var vy: int = case[3]
		var ex: int = case[4]
		var ey: int = case[5]
		var s := L.typed_state(4, 4)
		s.type[6] = FLUID
		s.u[7] = u_val
		s.u_old[7] = u_old_val
		var i := L.add(s, 2 * POS_ONE, POS_ONE + HALF, vx, vy, H.WATER, LIQUID, SPAWN, 0)
		LiqG2p.run(s)
		got.append_array(_words(s, i))
		expected.append_array([2 * POS_ONE, POS_ONE + HALF, ex, ey, 0, 0])
	var ok := got == expected
	var msg := "expected the six motion words of (a) 1200/1100 at (1000, 1000), (b) the mirror, (c) 1203/1100 at (1000, 0), (d) its mirror = %s; got %s" % [
		str(expected), str(got)]
	return H.result("g2p_flip_blend", ok, msg)


static func _test_g2p_rest_rule() -> Dictionary:
	## The rest rule (design 6.4): after the blend, a particle in a FLUID
	## cell whose speed is under REST_SPEED_Q = 655 in both axes has both
	## set to 0; a particle in an AIR or a WALL cell is untouched by the
	## stage (6.2). Each case is one particle at the centre of cell (1, 1)
	## of a 4x4 state (_g2p_centre: a uniform lattice samples to its value
	## exactly). (a) A zero grid, vel (654, 654): the blend pulls each axis
	## by (0 - 654) / 20 = -32 (32.7 floored) to 622, both under 655, so
	## (0, 0) (the brief's). (b) The brief's (655, 0) kept: a grid holding
	## the velocity, every u and u_old at 655, v and v_old at 0, so delta
	## = 0 and pic - vel = 0 and the blend is the identity; 655 < 655 is
	## false, so (655, 0) stays (over a zero grid the pull would land 655
	## at 655 - 32 = 623, under the threshold, so a zero grid cannot pin
	## the threshold from above). (c) The threshold is sharp: the same
	## holding grid at 654, vel (654, 0): both under, (0, 0). (d) Both
	## axes must be under: u and u_old at 654, v and v_old at 655, vel
	## (654, 655): y is not under, so (654, 655) stays. (e) The rule sits
	## after the blend: a zero grid, vel (689, 0): 689 - 689 / 20 = 689 -
	## 34 = 655, kept; vel (688, 0): 688 - 34 = 654, under, so (0, 0). (f)
	## The cell test on one state with a zero grid, three particles at
	## (100, 100): A in the AIR cell (1, 1) = 5, over the open cell (1, 2)
	## (so not carried, ruling R25), stays (100, 100), with no blend; B in
	## the FLUID cell (2, 1) = 6 is pulled to 100 - 5 = 95 in each axis,
	## under, so (0, 0); C in cell (2, 2) = 10 typed WALL by hand (obstacle
	## 1 too: the mask changed under it, stage 14's push-out case) stays
	## (100, 100); C sits under B and not under A, since an obstacle under
	## A would carry A and blend it (g2p_carried_air_particle_follows_grid
	## pins that case). Break: drop the rest rule ((a) reads (622, 622)),
	## test one axis alone ((d) zeroes x), use <= ((b) zeroes), apply it
	## before the blend ((e)'s 689 would be kept at 655 - 34 = 621 and 688
	## too), or blend an uncarried AIR-cell particle (A would be pulled to
	## 95 and rested to (0, 0)).
	var got: Array[int] = []
	got.append_array(_g2p_centre(true, 0, 0, 0, 0, REST - 1, REST - 1))
	got.append_array(_g2p_centre(true, REST, REST, 0, 0, REST, 0))
	got.append_array(_g2p_centre(true, REST - 1, REST - 1, 0, 0, REST - 1, 0))
	got.append_array(_g2p_centre(true, REST - 1, REST - 1, REST, REST, REST - 1, REST))
	got.append_array(_g2p_centre(true, 0, 0, 0, 0, 689, 0))
	got.append_array(_g2p_centre(true, 0, 0, 0, 0, 688, 0))
	var s := L.typed_state(4, 4)
	s.type[6] = FLUID
	s.type[10] = WALL
	s.obstacle[10] = 1
	var a := L.add(s, POS_ONE + HALF, POS_ONE + HALF, 100, 100, H.WATER, LIQUID, SPAWN, 0)
	var b := L.add(s, 2 * POS_ONE + HALF, POS_ONE + HALF, 100, 100, H.WATER, LIQUID, SPAWN, 0)
	var c := L.add(s, 2 * POS_ONE + HALF, 2 * POS_ONE + HALF, 100, 100, H.WATER, LIQUID, SPAWN, 0)
	LiqG2p.run(s)
	got.append_array(_words(s, a))
	got.append_array(_words(s, b))
	got.append_array(_words(s, c))
	var centre := POS_ONE + HALF
	var expected: Array[int] = [
		centre, centre, 0, 0, 0, 0,
		centre, centre, REST, 0, 0, 0,
		centre, centre, 0, 0, 0, 0,
		centre, centre, REST - 1, REST, 0, 0,
		centre, centre, REST, 0, 0, 0,
		centre, centre, 0, 0, 0, 0,
		centre, centre, 100, 100, 0, 0,
		2 * POS_ONE + HALF, centre, 0, 0, 0, 0,
		2 * POS_ONE + HALF, 2 * POS_ONE + HALF, 100, 100, 0, 0,
	]
	var ok := got == expected
	var msg := "expected the six motion words of (a) (654, 654) over a zero grid, (b) (655, 0) held, (c) (654, 0) held, (d) (654, 655) held, (e) 689 and 688 over a zero grid, (f) the AIR, FLUID and WALL particles at (100, 100) = %s; got %s" % [
		str(expected), str(got)]
	return H.result("g2p_rest_rule", ok, msg)


static func _test_g2p_cap() -> Dictionary:
	## The cap (design 4, 6.1 stage 13): after the blend and the rest rule
	## each axis is clamped to [-VEL_CAP_Q, VEL_CAP_Q] = [-655_360,
	## 655_360]. One particle at the centre of cell (1, 1) of a 4x4 state
	## (_g2p_centre). (a) Every u at 1_000_000 and u_old at 0, vel (0, 0):
	## delta 1_000_000, 19_000_000 / 20 = 950_000; (1_000_000 - 0) / 20 =
	## 50_000; the blend reads 1_000_000, over the cap, so vel_x =
	## 655_360; vel_y 0. (b) The mirror, u at -1_000_000: -655_360. (c)
	## The v lattice at 1_000_000 with v_old 0: vel_y = 655_360, vel_x 0.
	## (d) The clamp is inclusive: u and u_old at 655_360 holding vel
	## (655_360, 0): the blend is the identity and 655_360 stays. Break:
	## drop the cap ((a) stores 1_000_000), clamp one axis ((c) stores
	## 1_000_000), or clamp exclusive of the cap ((d) 655_359).
	var got: Array[int] = []
	got.append_array(_g2p_centre(true, 1_000_000, 0, 0, 0, 0, 0))
	got.append_array(_g2p_centre(true, -1_000_000, 0, 0, 0, 0, 0))
	got.append_array(_g2p_centre(true, 0, 0, 1_000_000, 0, 0, 0))
	got.append_array(_g2p_centre(true, CAP, CAP, 0, 0, CAP, 0))
	var centre := POS_ONE + HALF
	var expected: Array[int] = [
		centre, centre, CAP, 0, 0, 0,
		centre, centre, -CAP, 0, 0, 0,
		centre, centre, 0, CAP, 0, 0,
		centre, centre, CAP, 0, 0, 0,
	]
	var ok := got == expected
	var msg := "expected the six motion words of (a) u at 1_000_000, (b) u at -1_000_000, (c) v at 1_000_000, (d) u holding 655_360 = %s; got %s" % [
		str(expected), str(got)]
	return H.result("g2p_cap", ok, msg)


static func _test_g2p_sample_weight_sum() -> Dictionary:
	## The sample over the actual weight sum (ruling R12 of 2026-11-02;
	## design B2): the four bilinear weights, each floored once, sum to
	## 65_534 in general and to WEIGHT_ONE = 65_536 only when fx * fy ≡ 0
	## mod 2^16 (the products (POS_ONE - fx) * (POS_ONE - fy), fx * (POS_ONE
	## - fy), (POS_ONE - fx) * fy and fx * fy are congruent to r, -r, -r
	## and r mod 2^16 with r = fx * fy mod 2^16, so the four floors drop
	## fractional parts summing to exactly 2 when r is not 0), and a sample
	## is div_oriented(Σ w_i * u_i, Σ w_i), never a shift by WEIGHT_SHIFT.
	## A 4x4 state, cell (1, 1) = 5 FLUID, one particle at (POS_ONE +
	## 30_000, POS_ONE + HALF + 30_000) = (95_536, 128_304), in cell (1,
	## 1) (128_304 < 131_072). Its u sample (95_536, 128_304 - 32_768 =
	## 95_536) has x0 = y0 = 1 and fx = fy = 30_000, the faces u(1, 1) =
	## 6, u(2, 1) = 7, u(1, 2) = 11, u(2, 2) = 12, and with the
	## complements 35_536: 35_536 * 35_536 = 1_262_807_296 >> 16 = 19_268
	## (65_536 * 19_268 = 1_262_747_648, the remainder 59_648); 30_000 *
	## 35_536 = 1_066_080_000 >> 16 = 16_267 (remainder 5888) twice; 30_000
	## * 30_000 = 900_000_000 >> 16 = 13_732 (remainder 59_648); the sum
	## 65_534 (r = 59_648, the remainders 59_648 + 5888 + 5888 + 59_648 =
	## 2 * 65_536). Its v sample (95_536 - 32_768 = 62_768, 128_304) has
	## x0 = 0, y0 = 1, fx = fy = 62_768 with the complements 2768, the
	## faces v(0, 1) = 4, v(1, 1) = 5, v(0, 2) = 8, v(1, 2) = 9 and the
	## weights 2768 * 2768 = 7_661_824 >> 16 = 116, 62_768 * 2768 =
	## 173_741_824 >> 16 = 2651 twice and 62_768 * 62_768 = 3_939_821_824
	## >> 16 = 60_116, the sum 65_534 again. LiqP2g.stencil returns both
	## (the faces, then the weights). (a) Every u, u_old, v and v_old at
	## 1000, vel (1000, 1000): LiqG2p.sample reads 65_534_000 / 65_534 =
	## 1000 on each lattice (a shift by 16 reads 65_534_000 >> 16 = 999),
	## delta 0, pic - vel 0, so (1000, 1000) exactly (the ruling's case;
	## the shifted sample's pull of -1 / 20 would orient to 0 here, so the
	## stored velocity cannot tell). (b) The same at the cap, every face
	## and vel at 655_360: the sample is 655_360 exactly and the velocity
	## stays (655_360, 655_360); a shift would read 65_534 * 655_360 >> 16
	## = 655_340, a pull of -20 / 20 = -1, and store 655_359, the drag the
	## ruling names. The weight sum of 65_536 is the case of the other
	## tests, whose samples have fx or fy 0. Break: shift the sum by
	## WEIGHT_SHIFT ((a)'s sample 999, (b) 655_359), or sum the weights
	## as WEIGHT_ONE by assumption.
	var px := POS_ONE + 30_000
	var py := POS_ONE + HALF + 30_000
	var s := L.typed_state(4, 4)
	s.type[5] = FLUID
	s.u.fill(1000)
	s.u_old.fill(1000)
	s.v.fill(1000)
	s.v_old.fill(1000)
	var stencil_u := LiqP2g.stencil(px, py - HALF, 4, 3, 5)
	var stencil_v := LiqP2g.stencil(px - HALF, py, 3, 4, 4)
	var sample_u := LiqG2p.sample(s.u, px, py - HALF, 4, 3, 5)
	var sample_v := LiqG2p.sample(s.v, px - HALF, py, 3, 4, 4)
	var a := L.add(s, px, py, 1000, 1000, H.WATER, LIQUID, SPAWN, 0)
	LiqG2p.run(s)
	var t := L.typed_state(4, 4)
	t.type[5] = FLUID
	t.u.fill(CAP)
	t.u_old.fill(CAP)
	t.v.fill(CAP)
	t.v_old.fill(CAP)
	var sample_cap := LiqG2p.sample(t.u, px, py - HALF, 4, 3, 5)
	var b := L.add(t, px, py, CAP, CAP, H.WATER, LIQUID, SPAWN, 0)
	LiqG2p.run(t)
	var got: Array[int] = []
	got.append_array(Array(stencil_u))
	got.append_array(Array(stencil_v))
	got.append_array([sample_u, sample_v, sample_cap])
	got.append_array(_words(s, a))
	got.append_array(_words(t, b))
	var expected: Array[int] = [
		6, 7, 11, 12, 19_268, 16_267, 16_267, 13_732,
		4, 5, 8, 9, 116, 2651, 2651, 60_116,
		1000, 1000, CAP,
		px, py, 1000, 1000, 0, 0,
		px, py, CAP, CAP, 0, 0,
	]
	var ok := got == expected
	var msg := "expected [the u stencil's faces and weights, the v stencil's, the u and v samples at 1000 and the u sample at the cap, (a)'s six motion words, (b)'s] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("g2p_sample_weight_sum", ok, msg)


static func _test_advect_carry_exact() -> Dictionary:
	## The step and the carry (design 6.1 stage 14, design 4; exact R1):
	## per axis total = vel + carry, step = div_oriented(total,
	## SUBSTEPS_PER_TICK) and carry = total - step * SUBSTEPS_PER_TICK, so
	## a velocity of v per tick moves exactly v over the tick's 12 substeps
	## and the carry returns to 0. A 5x3 state, cell (2, 1) = 7 FLUID (no
	## gravity here), one particle at (2 * POS_ONE + 1000, POS_ONE + HALF)
	## = (132_072, 98_304), stage 14 alone 12 times. (a) vel (100, 0):
	## total 100, step 8, carry 4; total 104, step 8, carry 8; total 108,
	## step 9, carry 0; three times more: the steps 8, 8, 9 repeated sum
	## to 100, the positions 132_080, 132_088, 132_097, 132_105, 132_113,
	## 132_122, 132_130, 132_138, 132_147, 132_155, 132_163, 132_172 and
	## the carries 4, 8, 0 repeated; the velocity, y and carry_y are
	## untouched. (b) vel (-100, 0): the mirror by orientation (B5), steps
	## -8, -8, -9 with carries -4, -8, 0, the positions 132_064, 132_056,
	## 132_047, 132_039, 132_031, 132_022, 132_014, 132_006, 131_997,
	## 131_989, 131_981, 131_972; a floor would step -9, -8, -8 with
	## carries 8, 4, 0 (floor(-100 / 12) = -9, carry -100 + 108 = 8, total
	## -92, floor -8, carry 4, total -96, step -8), the same -25 per three
	## substeps but the positions 132_063 and 132_055 after the first two.
	## (c) The y axis with its own carry: vel (0, 100): y reaches 98_304 +
	## 100 = 98_404 with carry_y 0 after 12, 98_312 with carry_y 4 after
	## the first; x and carry_x untouched. Break: drop the carry (8 per
	## substep, 96 per tick), floor the negative total ((b)'s 132_063),
	## or write x's carry into y's word.
	var got: Array[int] = []
	var expected: Array[int] = []
	var s := L.typed_state(5, 3)
	s.type[7] = FLUID
	var a := L.add(s, 2 * POS_ONE + 1000, POS_ONE + HALF, 100, 0, H.WATER, LIQUID, SPAWN, 0)
	var b := L.add(s, 2 * POS_ONE + 1000, POS_ONE + HALF, -100, 0, H.WATER, LIQUID, SPAWN, 0)
	var c := L.add(s, 2 * POS_ONE + 1000, POS_ONE + HALF, 0, 100, H.WATER, LIQUID, SPAWN, 0)
	var steps: Array[int] = [8, 16, 25, 33, 41, 50, 58, 66, 75, 83, 91, 100]
	var carries: Array[int] = [4, 8, 0, 4, 8, 0, 4, 8, 0, 4, 8, 0]
	for k in range(12):
		LiqAdvect.run(s)
		got.append_array([s.particle(a, LiquidConstants.W_POS_X), s.particle(a, LiquidConstants.W_CARRY_X),
			s.particle(b, LiquidConstants.W_POS_X), s.particle(b, LiquidConstants.W_CARRY_X)])
		expected.append_array([132_072 + steps[k], carries[k], 132_072 - steps[k], -carries[k]])
		if k == 0:
			got.append_array(_words(s, c))
			expected.append_array([132_072, 98_312, 0, 100, 0, 4])
	got.append_array(_words(s, a))
	got.append_array(_words(s, b))
	got.append_array(_words(s, c))
	expected.append_array([132_172, 98_304, 100, 0, 0, 0])
	expected.append_array([131_972, 98_304, -100, 0, 0, 0])
	expected.append_array([132_072, 98_404, 0, 100, 0, 0])
	var ok := got == expected
	var msg := "expected [per substep: (a)'s x and carry_x, (b)'s x and carry_x, with (c)'s six words after the first; then the six words of (a), (b), (c) after 12] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("advect_carry_exact", ok, msg)


static func _test_advect_wall_clamp() -> Dictionary:
	## The wall test (design 6.1 stage 14, 6.8; ruling R5 of 2026-11-02):
	## x moves first, and when the cell the new x lands in is an obstacle,
	## or the new x is off the grid, x is clamped to the current cell's
	## edge nearest the wall, (cell_x + 1) * POS_ONE - 1 for a step to the
	## right and cell_x * POS_ONE for one to the left, with vel_x and
	## carry_x zeroed; then y likewise with the updated x. The particle's
	## cell is typed FLUID in each case (no gravity). (a) A 5x3 state
	## (cells y * 5 + x), cell (3, 1) = 8 an obstacle (typed WALL), the
	## particle at (2 * POS_ONE + 60_000, POS_ONE + HALF) = (191_072,
	## 98_304) in cell (2, 1) = 7 with vel (200_000, 0): the step is
	## 200_000 / 12 = 16_666 (16_666.67) with a carry of 8, the new x
	## 207_738 is past column 3's left edge 196_608 and lands in the
	## obstacle, so x = 3 * POS_ONE - 1 = 196_607, vel_x 0, carry_x 0 (the
	## 8 discarded); y, vel_y and carry_y untouched (the brief's 20_000
	## would step 1666 to 192_738, short of the wall). (b) The mirror:
	## cell (1, 1) = 6 the obstacle, the particle at (2 * POS_ONE + 5536,
	## 98_304) = (136_608, 98_304) with vel (-200_000, 0): the step -16_666
	## lands at 119_942 in column 1, so x = 2 * POS_ONE = 131_072, vel_x
	## 0, carry_x 0. (c) The y axis: the particle at (132_072, POS_ONE +
	## 60_000 = 125_536) in cell (2, 1) with vel (0, 200_000): 142_202 is
	## in row 2, the ring, so y = 2 * POS_ONE - 1 = 131_071, vel_y 0,
	## carry_y 0, x untouched. (d) Off the grid: the ring cell (4, 1) = 9
	## opened by hand (obstacle 0, FLUID), the particle at (4 * POS_ONE +
	## 60_000, 98_304) = (322_144, 98_304) with vel (200_000, 0): 338_810
	## is past the grid's 5 * POS_ONE = 327_680, so x = 5 * POS_ONE - 1 =
	## 327_679, vel_x 0, carry_x 0. (e) An open move keeps its carry: the
	## particle at (132_072, 98_304) with vel (200_000, 0) lands at
	## 148_738 in column 2, so x = 148_738, vel_x 200_000, carry_x 8. (f)
	## y reads the updated x: a 5x4 state, cell (3, 2) = 13 an obstacle,
	## the particle at (3 * POS_ONE - 10_000, 2 * POS_ONE - 10_000) =
	## (186_608, 121_072) in cell (2, 1) = 7 with vel (200_000, 200_000):
	## x steps to 203_274 in the open column 3 (carry 8); y's 137_738 is
	## in row 2 and, with the updated x, in cell (3, 2), the obstacle, so
	## y = 2 * POS_ONE - 1 = 131_071, vel_y 0, carry_y 0 (with the old x
	## the landing cell (2, 2) = 12 is open and y would read 137_738).
	## Break: keep the carry when blocked ((a) carry_x 8), clamp to the
	## wall's own edge or leave x ((a) 207_738), floor the negative step
	## ((b) -16_667 lands at 119_941, the same cell, so the floor shows in
	## (e)'s kind of case only), skip the off-grid test ((d) indexes past
	## the mask), or test y against the old x ((f) 137_738).
	var got: Array[int] = []
	var a := L.typed_state(5, 3)
	a.type[7] = FLUID
	a.obstacle[8] = 1
	a.type[8] = WALL
	var pa := L.add(a, 2 * POS_ONE + 60_000, POS_ONE + HALF, 200_000, 0, H.WATER, LIQUID, SPAWN, 0)
	LiqAdvect.run(a)
	got.append_array(_words(a, pa))
	var b := L.typed_state(5, 3)
	b.type[7] = FLUID
	b.obstacle[6] = 1
	b.type[6] = WALL
	var pb := L.add(b, 2 * POS_ONE + 5536, POS_ONE + HALF, -200_000, 0, H.WATER, LIQUID, SPAWN, 0)
	LiqAdvect.run(b)
	got.append_array(_words(b, pb))
	var c := L.typed_state(5, 3)
	c.type[7] = FLUID
	var pc := L.add(c, 2 * POS_ONE + 1000, POS_ONE + 60_000, 0, 200_000, H.WATER, LIQUID, SPAWN, 0)
	LiqAdvect.run(c)
	got.append_array(_words(c, pc))
	var d := L.typed_state(5, 3)
	d.obstacle[9] = 0
	d.type[9] = FLUID
	var pd := L.add(d, 4 * POS_ONE + 60_000, POS_ONE + HALF, 200_000, 0, H.WATER, LIQUID, SPAWN, 0)
	LiqAdvect.run(d)
	got.append_array(_words(d, pd))
	var e := L.typed_state(5, 3)
	e.type[7] = FLUID
	var pe := L.add(e, 2 * POS_ONE + 1000, POS_ONE + HALF, 200_000, 0, H.WATER, LIQUID, SPAWN, 0)
	LiqAdvect.run(e)
	got.append_array(_words(e, pe))
	var f := L.typed_state(5, 4)
	f.type[7] = FLUID
	f.obstacle[13] = 1
	f.type[13] = WALL
	var pf := L.add(f, 3 * POS_ONE - 10_000, 2 * POS_ONE - 10_000, 200_000, 200_000, H.WATER, LIQUID, SPAWN, 0)
	LiqAdvect.run(f)
	got.append_array(_words(f, pf))
	var expected: Array[int] = [
		196_607, 98_304, 0, 0, 0, 0,
		131_072, 98_304, 0, 0, 0, 0,
		132_072, 131_071, 0, 0, 0, 0,
		327_679, 98_304, 0, 0, 0, 0,
		148_738, 98_304, 200_000, 0, 8, 0,
		203_274, 131_071, 200_000, 0, 8, 0,
	]
	var ok := got == expected
	var msg := "expected the six motion words of (a) the wall to the right, (b) to the left, (c) below, (d) off the grid, (e) an open move, (f) y against the updated x = %s; got %s" % [
		str(expected), str(got)]
	return H.result("advect_wall_clamp", ok, msg)


static func _test_advect_air_gravity() -> Dictionary:
	## Gravity on a particle in the air (design 6.2, 6.1 stage 14): a
	## particle in a TYPE_AIR cell gains GRAVITY_SUBSTEP_Q = 3276 of vel_y
	## per substep, the quantum stage 6 adds to the faces, then the cap;
	## a particle in a FLUID cell gains nothing here (it took the grid's
	## gravity through stage 13). One particle at the centre of cell (1,
	## 1) = 5 of a 4x4 state, (98_304, 98_304). (a) The cell AIR, vel (0,
	## 0): after one substep vel_y = 3276, the step 3276 / 12 = 273 with
	## carry 0 (3276 = 12 * 273), y = 98_577; after a second vel_y = 6552,
	## the step 546, carry 0, y = 99_123; x, vel_x and carry_x untouched.
	## (b) The cell FLUID: two substeps leave every word as it was. (c)
	## The cap: the cell AIR, vel (0, VEL_CAP_Q - 1000) = (0, 654_360):
	## 654_360 + 3276 = 657_636 is clamped to 655_360, the step 655_360 /
	## 12 = 54_613 (54_613.33) with carry 655_360 - 655_356 = 4, y =
	## 98_304 + 54_613 = 152_917, in the open cell (1, 2) = 9. Break: add
	## gravity to every particle ((b) reads 3276 twice), add it after the
	## step ((a) stays at 98_304 after the first substep), or skip the cap
	## ((c) stores 657_636 and steps 54_803).
	var got: Array[int] = []
	var a := L.typed_state(4, 4)
	var pa := L.add(a, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	LiqAdvect.run(a)
	got.append_array(_words(a, pa))
	LiqAdvect.run(a)
	got.append_array(_words(a, pa))
	var b := L.typed_state(4, 4)
	b.type[5] = FLUID
	var pb := L.add(b, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	_advect(b, 2)
	got.append_array(_words(b, pb))
	var c := L.typed_state(4, 4)
	var pc := L.add(c, POS_ONE + HALF, POS_ONE + HALF, 0, CAP - 1000, H.WATER, LIQUID, SPAWN, 0)
	LiqAdvect.run(c)
	got.append_array(_words(c, pc))
	var centre := POS_ONE + HALF
	var expected: Array[int] = [
		centre, 98_577, 0, GRAVITY, 0, 0,
		centre, 99_123, 0, 2 * GRAVITY, 0, 0,
		centre, centre, 0, 0, 0, 0,
		centre, 152_917, 0, CAP, 0, 4,
	]
	var ok := got == expected
	var msg := "expected the six motion words of (a) the AIR particle after one and two substeps, (b) the FLUID particle after two, (c) the AIR particle near the cap after one = %s; got %s" % [
		str(expected), str(got)]
	return H.result("advect_air_gravity", ok, msg)


static func _test_advect_push_out_order() -> Dictionary:
	## The push-out (design 6.1 stage 14, 6.8): a particle whose cell is
	## an obstacle after the moves (the mask changed under it) moves to
	## the centre, cell * POS_ONE + POS_ONE / 2 on both axes, of the first
	## open 4-neighbour in the order up, down, left, right, with velocity
	## 0 and carries 0; with no open neighbour it stays. A 5x4 state
	## (cells y * 5 + x; the interior (1, 1) = 6, (2, 1) = 7, (3, 1) = 8,
	## (1, 2) = 11, (2, 2) = 12, (3, 2) = 13), the obstacle cells typed
	## WALL as stage 3 types them. (a) Cell (2, 1) = 7 turned obstacle,
	## above it the ring cell (2, 0), below (2, 2) and left (1, 1) open:
	## the particle at (132_072, 67_536) with vel (300, 400) and carries
	## (3, 4) first tries x: total 303, step 25, the new x 132_097 in its
	## own cell, an obstacle, so x = 3 * POS_ONE - 1 = 196_607 with vel_x
	## and carry_x 0; then y: total 404, step 33, 67_569 in its own cell,
	## so y = 2 * POS_ONE - 1 = 131_071 with vel_y and carry_y 0; then
	## the push-out: up is an obstacle, down is open, so the centre of
	## (2, 2), (2 * POS_ONE + HALF, 2 * POS_ONE + HALF) = (163_840,
	## 163_840), and not the open left (the brief's). (b) Up first: cell
	## (2, 2) = 12 turned obstacle, the particle at its centre with vel
	## (5, -5) and carries (6, -6): the totals 11 and -11 step 0 (carries
	## 11 and -11, nothing moves), and the push-out takes the open (2, 1)
	## above: (163_840, 98_304) with the velocity and the carries zeroed
	## by the push-out itself. (c) Left third: cells 7 and 12 obstacles,
	## the particle at the centre of (2, 1) with vel 0: up the ring, down
	## 12, left (1, 1) = 6 open: (98_304, 98_304). (d) Right last: 6 an
	## obstacle too, right (3, 1) = 8 open: (3 * POS_ONE + HALF, 98_304) =
	## (229_376, 98_304). (e) No open neighbour: 8 an obstacle too: the
	## particle stays at (163_840, 98_304) with vel 0 and carries 0.
	## Break: search left before down ((a) lands at (98_304, 98_304)),
	## keep the velocity or the carries ((b) stores (5, -5) or (11,
	## -11)), choose the nearest neighbour by distance ((a)'s particle at
	## (196_607, 131_071) after the clamps is nearest the right (3, 1),
	## open, which the order never reaches before down), or move (e).
	var got: Array[int] = []
	var a := L.typed_state(5, 4)
	a.obstacle[7] = 1
	a.type[7] = WALL
	var pa := L.add(a, 2 * POS_ONE + 1000, POS_ONE + 2000, 300, 400, H.WATER, LIQUID, SPAWN, 0)
	a.set_particle(pa, LiquidConstants.W_CARRY_X, 3)
	a.set_particle(pa, LiquidConstants.W_CARRY_Y, 4)
	LiqAdvect.run(a)
	got.append_array(_words(a, pa))
	var b := L.typed_state(5, 4)
	b.obstacle[12] = 1
	b.type[12] = WALL
	var pb := L.add(b, 2 * POS_ONE + HALF, 2 * POS_ONE + HALF, 5, -5, H.WATER, LIQUID, SPAWN, 0)
	b.set_particle(pb, LiquidConstants.W_CARRY_X, 6)
	b.set_particle(pb, LiquidConstants.W_CARRY_Y, -6)
	LiqAdvect.run(b)
	got.append_array(_words(b, pb))
	for blocked: Array in [[7, 12], [7, 12, 6], [7, 12, 6, 8]]:
		var s := L.typed_state(5, 4)
		for cell: int in blocked:
			s.obstacle[cell] = 1
			s.type[cell] = WALL
		var p := L.add(s, 2 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
		LiqAdvect.run(s)
		got.append_array(_words(s, p))
	var expected: Array[int] = [
		163_840, 163_840, 0, 0, 0, 0,
		163_840, 98_304, 0, 0, 0, 0,
		98_304, 98_304, 0, 0, 0, 0,
		229_376, 98_304, 0, 0, 0, 0,
		163_840, 98_304, 0, 0, 0, 0,
	]
	var ok := got == expected
	var msg := "expected the six motion words of (a) down before left, (b) up first, (c) left third, (d) right last, (e) sealed in = %s; got %s" % [
		str(expected), str(got)]
	return H.result("advect_push_out_order", ok, msg)


static func _carried_fixture(vx: int, uncarried: bool) -> Dictionary:
	## The carried-below cases on a 7x6 typed state (cells y * 7 + x; the
	## interior columns 1 to 5 and rows 1 to 4; the ring TYPE_WALL with
	## obstacle 1), the layer cells typed and filled by hand as stage 3c
	## leaves a full cell (TYPE_FLUID, fill_all FRAC_ONE, dominant its
	## substance; the predicate reads fill_all, dominant and the mask): W =
	## (1, 3) = 22 full water, M = (3, 3) = 24 full mercury, W2 = (4, 3) =
	## 25 full water, S = (5, 3) = 26 full steam; (2, 3) = 23 stays empty
	## AIR. One particle of SPAWN_AMOUNT_Q at the centre of its cell with
	## velocity (vx, 0): "a" water in the AIR cell (1, 2) = 15 over W
	## (carried), "c" water in (3, 2) = 17 over M (carried, mercury not
	## lighter), "e" water inside W itself (a FLUID particle, the
	## reference), "f" water in the AIR cell (2, 4) = 30 over the ring cell
	## (2, 5) = 37 (carried by the floor), "h" water in the upper half of
	## cell (1, 2), at (1.5, 2.25) cells (carried over W like "a"), and,
	## with uncarried, "b" water in (2, 2) = 16 over the empty cell (not
	## carried: the cell below is not full), "d" mercury in (4, 2) = 18 over
	## W2 (not carried: water is lighter than mercury) and "g" water in (5,
	## 2) = 19 over S (not carried: steam is lighter than water). Returns
	## the state as "s" and each particle's index by its letter (-1 for one
	## not added).
	var s := L.typed_state(7, 6)
	for cell: int in [22, 25]:
		s.type[cell] = FLUID
		s.fill_all[cell] = FixedMath.FRAC_ONE
		s.dominant[cell] = H.WATER
	s.type[24] = FLUID
	s.fill_all[24] = FixedMath.FRAC_ONE
	s.dominant[24] = H.MERCURY
	s.type[26] = FLUID
	s.fill_all[26] = FixedMath.FRAC_ONE
	s.dominant[26] = H.STEAM
	var out := {"s": s, "b": -1, "d": -1, "g": -1}
	out["a"] = L.add(s, POS_ONE + HALF, 2 * POS_ONE + HALF, vx, 0, H.WATER, LIQUID, SPAWN, 0)
	out["c"] = L.add(s, 3 * POS_ONE + HALF, 2 * POS_ONE + HALF, vx, 0, H.WATER, LIQUID, SPAWN, 0)
	out["e"] = L.add(s, POS_ONE + HALF, 3 * POS_ONE + HALF, vx, 0, H.WATER, LIQUID, SPAWN, 0)
	out["f"] = L.add(s, 2 * POS_ONE + HALF, 4 * POS_ONE + HALF, vx, 0, H.WATER, LIQUID, SPAWN, 0)
	out["h"] = L.add(s, POS_ONE + HALF, 2 * POS_ONE + POS_ONE / 4, vx, 0, H.WATER, LIQUID, SPAWN, 0)
	if uncarried:
		out["b"] = L.add(s, 2 * POS_ONE + HALF, 2 * POS_ONE + HALF, vx, 0, H.WATER, LIQUID, SPAWN, 0)
		out["d"] = L.add(s, 4 * POS_ONE + HALF, 2 * POS_ONE + HALF, vx, 0, H.MERCURY, LIQUID, SPAWN, 0)
		out["g"] = L.add(s, 5 * POS_ONE + HALF, 2 * POS_ONE + HALF, vx, 0, H.WATER, LIQUID, SPAWN, 0)
	return out


static func _test_g2p_carried_air_particle_follows_grid() -> Dictionary:
	## The carried case of stage 13 (ruling R25 of 2026-11-09; design 6.1
	## stage 13, 6.2, 6.4 as amended): a particle in a TYPE_AIR cell whose
	## cell below carries it (LiqBuoyancy.carried_below: the cell below is
	## an obstacle or off the grid, or full with a majority not lighter than
	## the particle) goes through the grid sample, the blend, the rest rule
	## and the cap exactly like a FLUID cell's particle; an AIR-cell
	## particle the cell below does not carry keeps its own velocity (the
	## free flight of 6.2). The fixture of _carried_fixture with every u and
	## u_old at 1000, v and v_old 0, each particle at velocity (20_000, 0):
	## a uniform lattice samples to its value exactly, so pic_x = old_x =
	## 1000, delta 0, and the blend is vel + (1000 - 20_000) * 1 / 20 =
	## 20_000 + div_oriented(-19_000, 20) = 20_000 - 950 = 19_050, kept by
	## the rest rule (not under 655), on y 0 + 0 = 0: "a" (water over full
	## water), "c" (water over full mercury), "f" (water over the floor)
	## and "e" (the FLUID reference) read (19_050, 0), the same pull toward
	## the grid a pool particle takes, and so does "h" in the upper half of
	## a's cell; "b" (over an empty cell), "d" (mercury over full water,
	## which is lighter) and "g" (water over full steam, lighter) stay
	## (20_000, 0). The predicate itself reads true for a, c, f, h and false
	## for b, d, g (and false for e: the cell under W is empty, which stage
	## 13 never asks of a FLUID particle); positions and carries are
	## untouched and the flag reads 1 (five velocities stored changed). The
	## field a carried particle reads (stage 12's full pass zeroes the
	## faces between AIR cells before this stage, so the row over a carried
	## particle reads 0; ruling R27 of 2026-11-09, a wall-only stage 12
	## that would have handed it the extrapolated values, was tried and
	## fell back, stage_wall_zero.gd): h's u sample sits at (98_304,
	## 147_456 - 32_768 = 114_688), x0 = 1 with fx = 32_768 and y0 = 1 with
	## fy = 49_152, so it reads the row-1 faces u(1, 1) = 9 and u(2, 1) =
	## 10 at (32_768 * 16_384) >> 16 = 8192 each and the row-2 faces u(1,
	## 2) = 17 and u(2, 2) = 18 at (32_768 * 49_152) >> 16 = 24_576 each,
	## the sum 65_536: on the carried fixture alone with every u and u_old
	## at 1000 but the row-1 faces (indices 8 to 15) at 0, what stage 12's
	## full zeroing leaves on the AIR-AIR faces of the row above, h samples
	## (24_576 + 24_576) * 1000 / 65_536 = 750 and blends
	## to 20_000 + div_oriented(750 - 20_000, 20) = 20_000 - 962 = 19_038,
	## where a, at the centre of the cell (fy 0), reads its own row alone,
	## 1000, and 19_050 as before; with the row-1 faces at 1000, what a
	## wall-only stage 12 would hand it, h reads 1000 and 19_050 too.
	## Break: skip every AIR-cell particle as before R25 (a, c, f and h read
	## 20_000), carry over any full cell whatever its majority (g reads
	## 19_050), carry over any cell (b reads 19_050), compare the
	## majority's density with > instead of >= (a over water as dense as
	## itself reads 20_000), drop the obstacle clause (f reads 20_000: a
	## ring cell's fill_all is 0), or sample the particle's own row alone
	## (h reads 1000 over the zeroed row, 19_050).
	var fx := _carried_fixture(20_000, true)
	var s: LiquidState = fx["s"]
	s.u.fill(1000)
	s.u_old.fill(1000)
	var letters: Array[String] = ["a", "b", "c", "d", "e", "f", "g", "h"]
	var carried: Array[bool] = []
	for letter in letters:
		var i: int = fx[letter]
		carried.append(LiqBuoyancy.carried_below(s, i))
	LiqG2p.run(s)
	var got: Array[int] = []
	for letter in letters:
		var i: int = fx[letter]
		got.append_array(_words(s, i))
	got.append(s.changed[s.flag])
	var fx2 := _carried_fixture(20_000, false)
	var s2: LiquidState = fx2["s"]
	s2.u.fill(1000)
	s2.u_old.fill(1000)
	for x in range(8):
		s2.u[8 + x] = 0
		s2.u_old[8 + x] = 0
	var h2: int = fx2["h"]
	var a2: int = fx2["a"]
	var sample_h := LiqG2p.sample(s2.u, s2.particle(h2, LiquidConstants.W_POS_X), s2.particle(h2, LiquidConstants.W_POS_Y) - HALF, 7, 5, 8)
	LiqG2p.run(s2)
	got.append_array([sample_h, s2.particle(h2, LiquidConstants.W_VEL_X), s2.particle(h2, LiquidConstants.W_VEL_Y),
		s2.particle(a2, LiquidConstants.W_VEL_X)])
	var expected: Array[int] = [
		POS_ONE + HALF, 2 * POS_ONE + HALF, 19_050, 0, 0, 0,
		2 * POS_ONE + HALF, 2 * POS_ONE + HALF, 20_000, 0, 0, 0,
		3 * POS_ONE + HALF, 2 * POS_ONE + HALF, 19_050, 0, 0, 0,
		4 * POS_ONE + HALF, 2 * POS_ONE + HALF, 20_000, 0, 0, 0,
		POS_ONE + HALF, 3 * POS_ONE + HALF, 19_050, 0, 0, 0,
		2 * POS_ONE + HALF, 4 * POS_ONE + HALF, 19_050, 0, 0, 0,
		5 * POS_ONE + HALF, 2 * POS_ONE + HALF, 20_000, 0, 0, 0,
		POS_ONE + HALF, 2 * POS_ONE + POS_ONE / 4, 19_050, 0, 0, 0,
		1,
		750, 19_038, 0, 19_050,
	]
	var expected_carried: Array[bool] = [true, false, true, false, false, true, false, true]
	var ok := got == expected and carried == expected_carried
	var msg := "expected the six motion words of a (water over full water), b (over an empty cell), c (over full mercury), d (mercury over full water), e (a FLUID particle), f (over the floor), g (water over full steam), h (the upper half of a's cell) after stage 13 and the flag, then on the carried fixture with the row-1 u faces at 0 [h's u sample, h's vel_x and vel_y, a's vel_x] = %s with carried_below %s; got %s, %s" % [
		str(expected), str(expected_carried), str(got), str(carried)]
	return H.result("g2p_carried_air_particle_follows_grid", ok, msg)


static func _test_advect_carried_air_particle_no_gravity() -> Dictionary:
	## The carried case of stage 14 (ruling R25; design 6.1 stage 14, 6.2):
	## a particle in a TYPE_AIR cell takes the gravity quantum only when the
	## cell below does not carry it; a carried one, a film on a full layer
	## or a drop on the floor, takes none, as a FLUID cell's particle takes
	## none (it took the grid's through stage 13). (a) The fixture of
	## _carried_fixture at velocity (0, 0), stage 14 once: "b" (over an
	## empty cell), "d" (mercury over full water) and "g" (water over full
	## steam) gain vel_y 3276 and step 3276 / 12 = 273 with carry 0, y +
	## 273; "a" (over full water), "c" (over full mercury), "f" (over the
	## floor), "h" (over full water, the upper half of a's cell) and "e"
	## (FLUID) keep every word. (b) The fixture with the
	## carried particles alone at rest, the flag cleared by hand, stage 14
	## once: every word is stored as it was read, so the flag stays 0 and
	## the buffer is unchanged: a film at rest on a full cell, like a drop
	## on the floor, is a fixed point of the stage (6.4). Break: add
	## gravity to every AIR-cell particle as before R25 (a reads 3276 and
	## (b)'s flag 1), add it to none (b stays 0), carry over any full cell
	## whatever its majority (g stays 0), or read the particle's own cell
	## for the carrying test (every AIR-cell particle reads an empty cell
	## and falls).
	var fx := _carried_fixture(0, true)
	var s: LiquidState = fx["s"]
	LiqAdvect.run(s)
	var letters: Array[String] = ["a", "b", "c", "d", "e", "f", "g", "h"]
	var got: Array[int] = []
	for letter in letters:
		var i: int = fx[letter]
		got.append_array(_words(s, i))
	var rest := _carried_fixture(0, false)
	var r: LiquidState = rest["s"]
	var before := r.particles.duplicate()
	r.changed[r.flag] = 0
	LiqAdvect.run(r)
	got.append_array([r.changed[r.flag], 1 if r.particles == before else 0])
	var expected: Array[int] = [
		POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, 0, 0,
		2 * POS_ONE + HALF, 2 * POS_ONE + HALF + 273, 0, GRAVITY, 0, 0,
		3 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, 0, 0,
		4 * POS_ONE + HALF, 2 * POS_ONE + HALF + 273, 0, GRAVITY, 0, 0,
		POS_ONE + HALF, 3 * POS_ONE + HALF, 0, 0, 0, 0,
		2 * POS_ONE + HALF, 4 * POS_ONE + HALF, 0, 0, 0, 0,
		5 * POS_ONE + HALF, 2 * POS_ONE + HALF + 273, 0, GRAVITY, 0, 0,
		POS_ONE + HALF, 2 * POS_ONE + POS_ONE / 4, 0, 0, 0, 0,
		0, 1,
	]
	var ok := got == expected
	var msg := "expected the six motion words of a, b, c, d, e, f, g, h after stage 14 (b, d and g falling by 273 at 3276, the rest unmoved), then the resting fixture's flag and whether its buffer is unchanged = %s; got %s" % [
		str(expected), str(got)]
	return H.result("advect_carried_air_particle_no_gravity", ok, msg)
