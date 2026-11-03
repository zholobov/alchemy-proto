class_name TestLiquidPressure
extends RefCounted
## Unit tests for the twin's pressure stages 8 and 9 (liquids design
## 2026-11-02, 6.1 stages 8 and 9, 6.3 and 6.4): the variable-density
## Jacobi with its ping-pong, its warm start and its stopping rule, and
## the gradient with the face weights of the solve. Each test types the
## cells by hand, as stage 3 would without its sums (the obstacle ring
## TYPE_WALL, the FLUID cells named with their inv_rho, the rest
## TYPE_AIR), and sets the faces and the divergence it needs (or runs
## stages 6 and 7 for them), so a stage is exercised on its own inputs;
## every expected value is an integer derived by hand in its test's
## comment (exact T1), on grids of a few cells (design 9).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const FLUID := LiquidConstants.TYPE_FLUID
## Water's inv_rho, 2^36 / 2^20, and mercury's, 2^36 / 14_155_776 = 4854
## (liquid_range_pressure_bound in test_liquid_constants.gd).
const WATER_INV := 65_536
const MERCURY_INV := 4854
const SCALE := 1 << LiquidConstants.INV_RHO_SHIFT
## The sweep count of the settle test, the brief's 40 (JACOBI_ITERATIONS'
## starting value, which the probe of plan Task 9 may re-pin; the test's
## law needs 23 sweeps and holds for any count at or above it).
const SWEEPS := 40


static func run_tests() -> Array:
	return [
		_test_jacobi_two_iterations_three_cells(),
		_test_jacobi_warm_start(),
		_test_jacobi_settle_fixed_point(),
		_test_jacobi_wall_skipped_air_zero(),
		_test_jacobi_mirror(),
		_test_gradient_three_cells(),
		_test_gradient_variable_density(),
	]


static func _three() -> LiquidState:
	## The brief's 3x1 scene on a 5x3 state: inside the ring the row (1, 1)
	## = 6, (2, 1) = 7, (3, 1) = 8 as c0, c1, c2; c0 and c1 water
	## (TYPE_FLUID, inv_rho 65_536), c2 TYPE_AIR; the face between c0 and
	## c1, u_index(2, 1) = 1 * 6 + 2 = 8, at 1000 and every other face 0;
	## div [1000, -1000, 0] over the row, as stage 7 reads it (c0's outflow
	## through that face, c1's inflow, the AIR cell 0); p all 0.
	var s := L.typed_state(5, 3)
	s.type[6] = FLUID
	s.type[7] = FLUID
	s.inv_rho[6] = WATER_INV
	s.inv_rho[7] = WATER_INV
	s.u[8] = 1000
	s.div[6] = 1000
	s.div[7] = -1000
	return s


static func _three_mirrored() -> LiquidState:
	## _three mirrored left to right: c0 at (3, 1) = 8, c1 at 7, the AIR c2
	## at 6; the face between c0 and c1 is u_index(3, 1) = 9, at -1000 (a
	## velocity mirrors with its sign); div [0, -1000, 1000] over cells 6,
	## 7, 8 (a divergence is a scalar: c0's outflow is 1000 either way,
	## u[u_index(4, 1)] - u[9] = 0 + 1000).
	var s := L.typed_state(5, 3)
	s.type[8] = FLUID
	s.type[7] = FLUID
	s.inv_rho[8] = WATER_INV
	s.inv_rho[7] = WATER_INV
	s.u[9] = -1000
	s.div[8] = 1000
	s.div[7] = -1000
	return s


static func _column() -> LiquidState:
	## A 2-cell water column under an AIR cell on a 3x5 state: (1, 1) = 4
	## AIR, (1, 2) = 7 and (1, 3) = 10 FLUID at inv_rho 65_536. Stage 6
	## (LiqGravity) adds GRAVITY_SUBSTEP_Q = 3276 to the kept v faces,
	## v_index(1, 2) = 2 * 3 + 1 = 7 (the surface, the AIR above the FLUID
	## cell 7) and v_index(1, 3) = 10 (between the two FLUID cells), and
	## not to v_index(1, 4) = 13 against the wall below nor v_index(1, 1) =
	## 4 against the wall above (gravity_quantum pins the rule); stage 7
	## (LiqDivergence) then reads v 10 - v 7 = 3276 - 3276 = 0 at cell 7
	## and v 13 - v 10 = 0 - 3276 = -3276 at cell 10 (divergence_signs pins
	## it), the fills 0 so no correction. The cell and face numbers
	## coincide (7 and 10) because v has the cells' stride.
	var s := L.typed_state(3, 5)
	s.type[7] = FLUID
	s.type[10] = FLUID
	s.inv_rho[7] = WATER_INV
	s.inv_rho[10] = WATER_INV
	LiqGravity.run(s)
	LiqDivergence.run(s)
	return s


static func _p_mirrored(m: LiquidState, o: LiquidState) -> bool:
	## Whether m's p is o's p mirrored left to right, p[x, y] against
	## p[width - 1 - x, y], every cell.
	for y in range(o.height):
		for x in range(o.width):
			if m.p[y * m.width + x] != o.p[y * o.width + (o.width - 1 - x)]:
				return false
	return true


static func _u_negated(m: LiquidState, o: LiquidState) -> bool:
	## Whether m's u is o's u mirrored and negated, u_index(x, y) against
	## -u_index(width - x, y), every face.
	for y in range(o.height):
		for x in range(o.width + 1):
			if m.u[m.u_index(x, y)] != -o.u[o.u_index(o.width - x, y)]:
				return false
	return true


static func _test_jacobi_two_iterations_three_cells() -> Dictionary:
	## Stage 8's rule on the 3x1 scene (design 6.3; ruling R14): per FLUID
	## cell p_new = (Σ w_n p_n - (div << 16)) / Σ w_n over the contributing
	## neighbours, a FLUID neighbour at the mean weight (inv_rho_c +
	## inv_rho_n) / 2 and its p, an AIR neighbour at the cell's own inv_rho
	## and p = 0, a wall skipped; the division by orientation; a sweep
	## reads one buffer and writes the other. From p = 0, iteration 1: c0
	## has one contributor, c1 (w = (65_536 + 65_536) / 2 = 65_536, p 0):
	## (0 - 1000 * 65_536) / 65_536 = -65_536_000 / 65_536 = -1000; c1 has
	## c0 (w 65_536, p 0) and the AIR c2 (w 65_536, p 0), Σ w = 131_072:
	## (0 + 1000 * 65_536) / 131_072 = 65_536_000 / 131_072 = 500; c2 is
	## AIR and writes 0: p = [-1000, 500, 0]. Iteration 2 reads those: c0:
	## (65_536 * 500 - 65_536_000) / 65_536 = (32_768_000 - 65_536_000) /
	## 65_536 = -32_768_000 / 65_536 = -500; c1: (65_536 * -1000 + 65_536 *
	## 0 + 65_536_000) / 131_072 = 0 / 131_072 = 0: p = [-500, 0, 0]. Each
	## write differs from the current value by more than P_SETTLE_Q = 1, so
	## none is held. run(s, 2) leaves p = [-500, 0, 0] over the row (every
	## other cell 0) and p_next, the buffer of the odd sweep, [-1000, 500,
	## 0]; run(t, 1) on a fresh scene leaves p = [-1000, 500, 0]. Break:
	## add div << 16 instead of subtracting it (c0 reads +1000), weight
	## the AIR neighbour by the mean with its inv_rho 0 (c1's Σ w 98_304, p
	## 666), or read the buffer being written (c1 would see c0's -1000 in
	## iteration 1 and give 0).
	var s := _three()
	LiqJacobi.run(s, 2)
	var expected_p := L.sparse(15, {6: -500})
	var expected_next := L.sparse(15, {6: -1000, 7: 500})
	var t := _three()
	LiqJacobi.run(t, 1)
	var ok := s.p == expected_p and s.p_next == expected_next and t.p == expected_next
	var msg := "expected p %s and p_next %s after run(s, 2), and p %s after run(t, 1); got %s, %s and %s" % [
		str(expected_p), str(expected_next), str(expected_next), str(s.p), str(s.p_next), str(t.p)]
	return H.result("jacobi_two_iterations_three_cells", ok, msg)


static func _test_jacobi_warm_start() -> Dictionary:
	## Design 6.3: the solve starts from the pressure the previous call
	## left, so run(s, 1) twice is run(s, 2) once and run(s, 3) is run(s,
	## 2) then run(s, 1); the ping-pong leaves the result in p after either
	## parity (an odd count ends in p_next and is copied back, so p equals
	## p_next then). On the 3x1 scene: a, run 2: [-500, 0, 0]; b, run 1:
	## [-1000, 500, 0] with p == p_next, then run 1: [-500, 0, 0]; c, run
	## 3: iteration 3 reads [-500, 0, 0], c0 = (65_536 * 0 - 65_536_000) /
	## 65_536 = -1000 and c1 = (65_536 * -500 + 65_536_000) / 131_072 =
	## 32_768_000 / 131_072 = 250, so [-1000, 250, 0]; d, run 2 then run
	## 1: the same. Break: start every call from p = 0 (b's second call
	## would give [-1000, 500, 0]), or skip the copy-back (b's p after one
	## call would still read 0).
	var a := _three()
	LiqJacobi.run(a, 2)
	var b := _three()
	LiqJacobi.run(b, 1)
	var b_once := b.p.duplicate()
	var b_copied := b.p == b.p_next
	LiqJacobi.run(b, 1)
	var c := _three()
	LiqJacobi.run(c, 3)
	var d := _three()
	LiqJacobi.run(d, 2)
	LiqJacobi.run(d, 1)
	var two := L.sparse(15, {6: -500})
	var one := L.sparse(15, {6: -1000, 7: 500})
	var three := L.sparse(15, {6: -1000, 7: 250})
	var ok := (a.p == two and b_once == one and b_copied and b.p == two
		and c.p == three and d.p == three)
	var msg := "expected run(2) %s, run(1) %s with p == p_next then run(1) %s, run(3) %s and run(2) + run(1) %s; got %s, %s (copied %s) then %s, %s and %s" % [
		str(two), str(one), str(two), str(three), str(three), str(a.p), str(b_once), str(b_copied), str(b.p), str(c.p), str(d.p)]
	return H.result("jacobi_warm_start", ok, msg)


static func _test_jacobi_settle_fixed_point() -> Dictionary:
	## The stopping rule of 6.3 and the fixed point of 6.4 on the 2-cell
	## water column (_column: an AIR cell over FLUID cells 7 and 10, the
	## surface face v 7 and the inner face v 10 at the gravity quantum
	## 3276, div 0 at cell 7 and -3276 at cell 10). The exact solution is
	## hydrostatic, [3276, 6552]: cell 7 has the AIR above (w 65_536, p 0)
	## and cell 10 (w 65_536) with div 0, so 2 p7 = p10; cell 10 has cell 7
	## alone and div -3276, so p10 = (65_536 p7 + 3276 * 65_536) / 65_536
	## = p7 + 3276. The Jacobi from p = 0 climbs by halves, each sweep
	## moving one cell: [0, 3276], [1638, 3276], [1638, 4914], [2457,
	## 4914], [2457, 5733], [2866, 5733] (5733 / 2 = 2866.5 floors), ...,
	## [3272, 6548], [3274, 6548] (6548 / 2), [3274, 6550] (3274 + 3276) at
	## sweep 23, and at the next sweep cell 7's p_new = 6550 / 2 = 3275
	## differs from 3274 by one quantum, within P_SETTLE_Q = 1, so the write
	## keeps 3274, while cell 10's 3274 + 3276 = 6550 is its current value:
	## [3274, 6550], two quanta under the exact solution, is the fixed point
	## run(s, 40) reaches, from sweep 23 on (after 22 sweeps p is [3274,
	## 6548]). A second run(s, 40) from it leaves p
	## identical, entry for entry, and the rule is what holds it: the
	## unsettled write at cell 7, (Σ w p - (div << 16)) / Σ w from the
	## terms [2, 131_072, 65_536 * 6550 = 429_260_800], is 429_260_800 /
	## 131_072 = 3275, not 3274 (cell 10's, from [1, 65_536, 65_536 * 3274
	## = 214_564_864], is (214_564_864 + 3276 * 65_536) / 65_536 = 6550,
	## held by itself). Break: write p_new whatever the difference (the
	## floors alone carry p on to [3275, 6551] by sweep 25, so the pinned
	## [3274, 6550] fails), or compare against P_SETTLE_Q as a strict bound
	## (3275 would be written).
	var s := _column()
	LiqJacobi.run(s, SWEEPS)
	var converged := L.sparse(15, {7: 3274, 10: 6550})
	var first := s.p.duplicate()
	var t7 := LiqJacobi.terms(s, s.p, 1, 2)
	var t10 := LiqJacobi.terms(s, s.p, 1, 3)
	var unsettled_7 := LiquidMath.div_oriented_i64(t7[2] - s.div[7] * SCALE, t7[1])
	var unsettled_10 := LiquidMath.div_oriented_i64(t10[2] - s.div[10] * SCALE, t10[1])
	LiqJacobi.run(s, SWEEPS)
	var second := s.p.duplicate()
	var early := _column()
	LiqJacobi.run(early, 22)
	var reached := _column()
	LiqJacobi.run(reached, 23)
	var terms_ok := (t7 == PackedInt64Array([2, 131_072, 429_260_800])
		and t10 == PackedInt64Array([1, 65_536, 214_564_864]))
	var ok := (first == converged and second == converged and terms_ok and unsettled_7 == 3275
		and unsettled_10 == 6550 and early.p == L.sparse(15, {7: 3274, 10: 6548}) and reached.p == converged)
	var msg := "expected p %s after run(40), the same after another run(40), the terms [2, 131_072, 429_260_800] and [1, 65_536, 214_564_864] with the unsettled writes 3275 and 6550, [3274, 6548] after 22 sweeps and the fixed point after 23; got %s, %s, terms %s and %s, unsettled %d and %d, after 22 %s, after 23 %s" % [
		str(converged), str(first), str(second), str(t7), str(t10), unsettled_7, unsettled_10, str(early.p), str(reached.p)]
	return H.result("jacobi_settle_fixed_point", ok, msg)


static func _test_jacobi_wall_skipped_air_zero() -> Dictionary:
	## The neighbour rule, read through LiqJacobi.terms (the sweep's
	## gather: [count, Σ w_n, Σ w_n p_n]). (a) On the 3x1 scene at p = 0,
	## c0 has 1 contributor (c1; the wall ring on its other three sides is
	## skipped) with Σ w 65_536, and c1 has 2 (c0 and the AIR c2) with Σ w
	## 131_072, both Σ w p 0; a stale p of 777 on the AIR cell changes
	## nothing (an AIR neighbour contributes p = 0 by its type, not its
	## word), and one sweep writes 0 over it and [-1000, 500] beside it;
	## after that sweep c0's terms are [1, 65_536, 65_536 * 500 =
	## 32_768_000] and c1's [2, 131_072, 65_536 * -1000 = -65_536_000]. (b)
	## A FLUID cell boxed by walls, the one interior cell (1, 1) = 4 of a
	## 3x3 state with inv_rho 65_536, p 5 and div 1000, has no contributor,
	## terms [0, 0, 0], and a sweep writes 0 with no division (no equation
	## holds it). Break: count a wall as an AIR neighbour (c0's count 4, Σ
	## w 262_144), weight the AIR neighbour by its own inv_rho (c1's Σ w
	## 65_536), or read the AIR cell's word (c1's Σ w p 777 * 65_536).
	var s := _three()
	s.p[8] = 777
	var c0_before := LiqJacobi.terms(s, s.p, 1, 1)
	var c1_before := LiqJacobi.terms(s, s.p, 2, 1)
	LiqJacobi.run(s, 1)
	var after := s.p.duplicate()
	var c0_after := LiqJacobi.terms(s, s.p, 1, 1)
	var c1_after := LiqJacobi.terms(s, s.p, 2, 1)
	var boxed := L.typed_state(3, 3)
	boxed.type[4] = FLUID
	boxed.inv_rho[4] = WATER_INV
	boxed.p[4] = 5
	boxed.div[4] = 1000
	var boxed_terms := LiqJacobi.terms(boxed, boxed.p, 1, 1)
	LiqJacobi.run(boxed, 1)
	var ok := (c0_before == PackedInt64Array([1, 65_536, 0]) and c1_before == PackedInt64Array([2, 131_072, 0])
		and after == L.sparse(15, {6: -1000, 7: 500})
		and c0_after == PackedInt64Array([1, 65_536, 32_768_000]) and c1_after == PackedInt64Array([2, 131_072, -65_536_000])
		and boxed_terms == PackedInt64Array([0, 0, 0]) and boxed.p == L.sparse(9, {}))
	var msg := "expected terms [1, 65_536, 0] and [2, 131_072, 0] with the AIR cell's p at 777, then one sweep writing [-1000, 500, 0] over the row and terms [1, 65_536, 32_768_000] and [2, 131_072, -65_536_000]; the boxed cell's terms [0, 0, 0] and its p 0 after a sweep; got %s and %s, p %s, then %s and %s; boxed %s and p %s" % [
		str(c0_before), str(c1_before), str(after), str(c0_after), str(c1_after), str(boxed_terms), str(boxed.p)]
	return H.result("jacobi_wall_skipped_air_zero", ok, msg)


static func _test_jacobi_mirror() -> Dictionary:
	## Exact D1 and design B5: the scene mirrored left to right gives the
	## mirrored p and the negated u, entry for entry. (a) _three and
	## _three_mirrored (c0 at (3, 1) = 8, c1 at 7, the AIR c2 at 6, the
	## face between c0 and c1 u_index(3, 1) = 9 at -1000, div [0, -1000,
	## 1000] over cells 6, 7, 8), run(s, 2) then the gradient: p [0, 0,
	## -500] against [-500, 0, 0]; u 9 = -1000 - ((-500 - 0) * 65_536) /
	## 65_536 = -1000 + 500 = -500 against u 8 = 500; over the whole grid
	## the mirrored p[x, y] equals p[4 - x, y] and the mirrored
	## u[u_index(x, y)] equals -u[u_index(5 - x, y)] (v, all 0, mirrors
	## trivially). Every division in (a) is exact, so (b) makes c0 mercury
	## (inv_rho 4854) in both scenes: the weight between c0 and c1 is
	## (4854 + 65_536) / 2 = 35_195 and c1's Σ w = 35_195 + 65_536 =
	## 100_731; iteration 1: c0 = (0 - 65_536_000) / 35_195 = -1862 (the
	## magnitude 1862.08 floored), c1 = 65_536_000 / 100_731 = 650 (650.6);
	## iteration 2: c0 = (35_195 * 650 - 65_536_000) / 35_195 =
	## (22_876_750 - 65_536_000) / 35_195 = -42_659_250 / 35_195 = -1212
	## (1212.08), c1 = (35_195 * -1862 + 65_536_000) / 100_731 =
	## (-65_533_090 + 65_536_000) / 100_731 = 2910 / 100_731 = 0: p [-1212,
	## 0, 0]; the gradient on u 8: (0 - (-1212)) * 35_195 = 42_656_340, /
	## 65_536 = 650 (650.9), so u 8 = 1000 - 650 = 350, and u 9 = 0 (both
	## sides at p 0). Mirrored: p [0, 0, -1212]; u 9: (-1212 - 0) * 35_195
	## = -42_656_340, by orientation -650, so u 9 = -1000 + 650 = -350.
	## Break: floor the quotient instead of orienting it (the mirrored u 9
	## would be -1000 + 651 = -349 against 350, and iteration 1's c0
	## -1863), or mirror the sign of div (c0 at -1000 would read p 1000).
	var o := _three()
	LiqJacobi.run(o, 2)
	LiqGradient.run(o)
	var m := _three_mirrored()
	LiqJacobi.run(m, 2)
	LiqGradient.run(m)
	var a_ok := (o.p == L.sparse(15, {6: -500}) and m.p == L.sparse(15, {8: -500})
		and o.u[8] == 500 and m.u[9] == -500 and _p_mirrored(m, o) and _u_negated(m, o)
		and L.sum_of(o.v) == 0 and L.sum_of(m.v) == 0)
	var ob := _three()
	ob.inv_rho[6] = MERCURY_INV
	LiqJacobi.run(ob, 1)
	var ob_one := ob.p.duplicate()
	LiqJacobi.run(ob, 1)
	LiqGradient.run(ob)
	var mb := _three_mirrored()
	mb.inv_rho[8] = MERCURY_INV
	LiqJacobi.run(mb, 2)
	LiqGradient.run(mb)
	var b_ok := (ob_one == L.sparse(15, {6: -1862, 7: 650}) and ob.p == L.sparse(15, {6: -1212})
		and mb.p == L.sparse(15, {8: -1212}) and ob.u[8] == 350 and ob.u[9] == 0 and mb.u[9] == -350
		and _p_mirrored(mb, ob) and _u_negated(mb, ob))
	var ok := a_ok and b_ok
	var msg := "expected (a) p [-500, 0, 0] and [0, 0, -500] over the row with u 8 = 500 and the mirrored u 9 = -500, the whole grid mirrored; (b) with mercury at c0: p [-1862, 650, 0] after one iteration, [-1212, 0, 0] after two and [0, 0, -1212] mirrored, u 8 = 350, u 9 = 0 and the mirrored u 9 = -350, the whole grid mirrored; got (a) p %s and %s, u %s and %s, (b) p %s then %s and %s, u %s and %s" % [
		str(o.p), str(m.p), str(o.u), str(m.u), str(ob_one), str(ob.p), str(mb.p), str(ob.u), str(mb.u)]
	return H.result("jacobi_mirror", ok, msg)


static func _test_gradient_three_cells() -> Dictionary:
	## Stage 9 on the 3x1 scene (design 6.1 stage 9; ruling R14): a kept u
	## face u_index(x, y), between (x - 1, y) "there" and (x, y) "here",
	## loses ((p_here - p_there) * inv_rho_face) / 2^16 by orientation. (a)
	## After the two iterations, p = [-500, 0, 0]: the face between c0 and
	## c1, u 8 (here c1 at 0, there c0 at -500, two FLUID cells so the mean
	## weight 65_536): 1000 - ((0 - (-500)) * 65_536) / 65_536 = 1000 - 500
	## = 500, the flow drawn back toward the cell with outflow; the face
	## between c1 and the AIR c2, u 9 (here the AIR at p 0, there c1 at 0):
	## 0 - 0 = 0; the face between the wall (0, 1) and c0, u 7, set to 777
	## beforehand, is left alone at 777 (a wall side; stage 12 zeroes it),
	## as are the v faces above and below the row (all against the ring),
	## which stay 0. (b) After one iteration, p = [-1000, 500, 0], with the
	## AIR cell given a stale inv_rho of 4854 and p of 777: u 8 = 1000 -
	## ((500 - (-1000)) * 65_536) / 65_536 = 1000 - 1500 = -500; u 9 = 0 -
	## ((0 - 500) * 65_536) / 65_536 = 0 + 500 = 500, the AIR side at p = 0
	## and the face's weight c1's own 65_536 (the mean with 4854 would be
	## 35_195 and give 268). (c) The 2-cell column at its fixed point
	## [3274, 6550] (jacobi_settle_fixed_point): the surface face v 7 (here
	## cell 7 at 3274, there the AIR at 0, weight 65_536) = 3276 - 3274 = 2
	## and the inner face v 10 (here cell 10 at 6550, there cell 7 at 3274)
	## = 3276 - 3276 = 0: the gradient cancels gravity to within the
	## stopping rule's quanta, which the rest rule of stage 13 absorbs; the
	## u faces, never kept, stay 0. Break: subtract (p_there - p_here)
	## instead (u 8 would read 1500 in (a) and v 10 6552 in (c), gravity
	## doubled), or read the AIR cell's p (u 9 in (b) would read -277).
	var a := _three()
	a.u[7] = 777
	LiqJacobi.run(a, 2)
	LiqGradient.run(a)
	var b := _three()
	LiqJacobi.run(b, 1)
	b.inv_rho[8] = MERCURY_INV
	b.p[8] = 777
	LiqGradient.run(b)
	var c := _column()
	LiqJacobi.run(c, SWEEPS)
	LiqGradient.run(c)
	var got: Array[int] = [a.u[8], a.u[9], a.u[7], L.sum_of(a.u), L.sum_of(a.v),
		b.u[8], b.u[9], L.sum_of(b.u), L.sum_of(b.v),
		c.v[7], c.v[10], L.sum_of(c.v), L.sum_of(c.u)]
	var expected: Array[int] = [500, 0, 777, 1277, 0,
		-500, 500, 0, 0,
		2, 0, 2, 0]
	var ok := got == expected
	var msg := "expected [(a) u 8, u 9, the stale wall face u 7, the u sum, the v sum; (b) u 8, u 9, the u sum, the v sum; (c) v 7, v 10, the v sum, the u sum] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("gradient_three_cells", ok, msg)


static func _test_gradient_variable_density() -> Dictionary:
	## Stage 9 between two FLUID cells of different density (design 6.3,
	## B4, B5): the face's weight is the mean of the two inv_rho and the
	## product divides by orientation. (a) A 4x3 state, water at (1, 1) = 5
	## (inv_rho 65_536, p 0) left of mercury at (2, 1) = 6 (inv_rho 4854, p
	## 10_000), the face between them u_index(2, 1) = 1 * 5 + 2 = 7 at 0:
	## the mean weight (65_536 + 4854) / 2 = 35_195; here is the mercury
	## cell, so the face loses (10_000 - 0) * 35_195 = 351_950_000, /
	## 65_536 = 5370 (5370.27), and reads -5370: the flow is pushed
	## leftward, away from the higher pressure. (b) The mirror, mercury at
	## 5 (p 10_000) left of water at 6 (p 0): the product (0 - 10_000) *
	## 35_195 = -351_950_000 divides by orientation to -5370 and the face
	## reads +5370 (rightward, away from the mercury); a floor would give
	## -5371 and a face at 5371. (c) The same pair stacked on a 3x4 state,
	## water at (1, 1) = 4 above mercury at (1, 2) = 7, the face between
	## them v_index(1, 2) = 1 * 3 + 1 = 7: here is the mercury cell below,
	## so the face loses 5370 and reads -5370 (upward, away from the
	## mercury). Every other face stays 0 (the faces against the ring are
	## not kept). Break: take the water cell's inv_rho alone (65_536: the
	## face would lose 10_000), the mercury's (4854: 740), or floor the
	## negative product ((b) 5371).
	var a := L.typed_state(4, 3)
	a.type[5] = FLUID
	a.type[6] = FLUID
	a.inv_rho[5] = WATER_INV
	a.inv_rho[6] = MERCURY_INV
	a.p[6] = 10_000
	LiqGradient.run(a)
	var b := L.typed_state(4, 3)
	b.type[5] = FLUID
	b.type[6] = FLUID
	b.inv_rho[5] = MERCURY_INV
	b.inv_rho[6] = WATER_INV
	b.p[5] = 10_000
	LiqGradient.run(b)
	var c := L.typed_state(3, 4)
	c.type[4] = FLUID
	c.type[7] = FLUID
	c.inv_rho[4] = WATER_INV
	c.inv_rho[7] = MERCURY_INV
	c.p[7] = 10_000
	LiqGradient.run(c)
	var ok := (a.u == L.sparse(15, {7: -5370}) and L.sum_of(a.v) == 0
		and b.u == L.sparse(15, {7: 5370}) and L.sum_of(b.v) == 0
		and c.v == L.sparse(15, {7: -5370}) and L.sum_of(c.u) == 0)
	var msg := "expected (a) u 7 = -5370 alone, (b) u 7 = 5370 alone, (c) v 7 = -5370 alone, every other face 0; got u %s, u %s, v %s with the other lattices summing %d, %d, %d" % [
		str(a.u), str(b.u), str(c.v), L.sum_of(a.v), L.sum_of(b.v), L.sum_of(c.u)]
	return H.result("gradient_variable_density", ok, msg)
