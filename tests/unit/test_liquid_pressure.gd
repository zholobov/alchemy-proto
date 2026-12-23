class_name TestLiquidPressure
extends RefCounted
## Unit tests for the twin's pressure stages 8 and 9 (liquids design
## 2026-11-02, 6.1 stages 8 and 9, 6.3 and 6.4): the variable-density
## Jacobi with its ping-pong, its warm start, its stopping rule and its
## changed flag, judged over the whole solve, and the gradient with the
## face weights of the solve. Each test types the
## cells by hand, as stage 3 would without its sums (the obstacle ring
## TYPE_WALL, the FLUID cells named with their inv_rho, the rest
## TYPE_AIR), and sets the faces and the divergence it needs (or runs
## stages 6 and 7 for them), so a stage is exercised on its own inputs;
## every expected value is an integer derived by hand in its test's
## comment (exact T1), on grids of a few cells (design 9). Since the
## settling design's amendment 1 (2026-12-14, 5.3 and 5.4) a borne AIR
## cell that holds liquid at rest presses (S22: its pressure p_air, formed
## at the end of stage 3c by LiqDensity.air_pressure, is the fixed side
## stages 8 and 9 read where they read 0) and the face between two FLUID
## cells of one column weighs the lower cell's inv_rho (S24); the tests
## from air_pressure_quanta on hold the two. Those that go through stages
## 1 to 3c lay particles (LiquidTestHelpers.lay and settle_fields); the
## others type their cells by hand and form p_air with _press, the second
## walk of stage 3c alone.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const FLUID := LiquidConstants.TYPE_FLUID
const AIR_TYPE := LiquidConstants.TYPE_AIR
const WALL := LiquidConstants.TYPE_WALL
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const POS_ONE := FixedMath.POS_ONE
## The gravity quantum of a substep, GRAVITY_SUBSTEP_Q = 3276.
const G := LiquidConstants.GRAVITY_SUBSTEP_Q
## A quarter of a cell, 262_144, and the largest fill of an AIR cell,
## FLUID_FILL_Q - 1 = 524_287.
const QUARTER := FixedMath.FRAC_ONE / 4
const UNDER_HALF := LiquidConstants.FLUID_FILL_Q - 1
## Water's inv_rho, 2^36 / 2^20, and mercury's, 2^36 / 14_155_776 = 4854
## (liquid_range_pressure_bound in test_liquid_constants.gd).
const WATER_INV := 65_536
const MERCURY_INV := 4854
## A full cell of steam's inv_rho: its rho is steam's density_q, 629, and
## 2^36 / 629 = 68_719_476_736 / 629 = 109_251_950 (629 * 109_251_950 =
## 68_719_476_550, the remainder 186).
const STEAM_INV := 109_251_950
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
		_test_jacobi_alternation_leaves_flag_clear(),
		_test_jacobi_change_in_first_sweep_sets_flag(),
		_test_jacobi_first_sweep_reads_no_scratch(),
		_test_gradient_three_cells(),
		_test_gradient_variable_density(),
		_test_air_pressure_quanta(),
		_test_air_pressure_two_roads_equal(),
		_test_air_pressure_open_grid_edges(),
		_test_air_pressure_with_gas_in_the_cell(),
		_test_jacobi_pressing_air_side(),
		_test_gradient_pressing_air_side(),
		_test_threshold_pair_drives_face_under_rest_speed(),
		_test_vertical_face_weighs_the_lower_cell(),
		_test_horizontal_face_keeps_the_mean(),
		_test_water_on_mercury_is_a_fixed_point(),
		_test_mercury_under_a_quarter_film(),
		_test_gas_cell_over_and_under_water(),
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


static func _pair(p_left: int, p_right: int) -> LiquidState:
	## Two water cells walled in on a 4x3 state: (1, 1) = 5 and (2, 1) = 6
	## TYPE_FLUID at inv_rho 65_536, the ring on every other side of each,
	## div 0, p p_left at cell 5 and p_right at cell 6, every other p 0.
	var s := L.typed_state(4, 3)
	s.type[5] = FLUID
	s.type[6] = FLUID
	s.inv_rho[5] = WATER_INV
	s.inv_rho[6] = WATER_INV
	s.p[5] = p_left
	s.p[6] = p_right
	return s


static func _column_at_rest() -> LiquidState:
	## The 2-cell water column (_column) with p at its fixed point, [3274,
	## 6550] at cells 7 and 10 (jacobi_settle_fixed_point derives it).
	var s := _column()
	s.p[7] = 3274
	s.p[10] = 6550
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
	## neighbours, a FLUID neighbour in the cell's row at the mean weight
	## (inv_rho_c + inv_rho_n) / 2 and its p (a FLUID neighbour under the
	## cell weighs its own inv_rho, S24), an AIR neighbour at the cell's
	## own inv_rho and its p_air (S22), 0 here (the scene, typed by hand,
	## lays none), a wall skipped; the division by orientation; a sweep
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
	## nothing (an AIR neighbour contributes its p_air, 0 here, by its
	## type, not its p word), and one sweep writes 0 over it and [-1000,
	## 500] beside it;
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


static func _test_jacobi_alternation_leaves_flag_clear() -> Dictionary:
	## Stage 8's changed flag is judged over the whole solve (design 6.4):
	## a sweep from the second on sets it where it stores a cell a pressure
	## other than the one it overwrites, the cell's pressure two sweeps
	## before; the first sweep compares nothing; on an odd count the last
	## sweep also sets it where it stores a pressure other than the one it
	## read. A solve that alternates between two fields and ends on the one
	## it began with leaves the flag clear. Two water cells walled in
	## (_pair: (1, 1) = 5 and (2, 1) = 6 on a 4x3 state), div 0, p 100 at
	## cell 5 and 40 at cell 6. Each cell gathers one side, the other cell,
	## a FLUID side of its row at the mean weight (65_536 + 65_536) / 2 =
	## 65_536: cell 5's terms [1, 65_536, 65_536 * 40 = 2_621_440] and p_new
	## = 2_621_440 / 65_536 = 40, cell 6's [1, 65_536, 65_536 * 100 =
	## 6_553_600] and p_new = 100. Each differs from the cell's own value by
	## 60, outside P_SETTLE_Q = 1, so the sweep writes it: every sweep swaps
	## the two values (the ring writes 0 over 0). From the same start each
	## time: run(s, 1) swaps them, and its one sweep is the last of an odd
	## count and stores 40 where it read 100: flag 1. run(s, 2): sweep 0
	## compares nothing, sweep 1 stores [100, 40] over the start field,
	## [100, 40]: nothing differs, flag 0, p the start. run(s, 3): sweep 2
	## stores [40, 100] over sweep 0's [40, 100], but as the last of an odd
	## count it stores 40 where it read 100: flag 1, p swapped. run(s,
	## JACOBI_ITERATIONS), 40 sweeps: every store from sweep 1 on is the
	## value two sweeps before, flag 0, p the start. Break: set the flag
	## where any sweep stores a pressure other than the one it read (the
	## even counts set it), drop the last sweep's comparison on an odd
	## count (run(s, 1) and run(s, 3) leave it clear on a swapped field), or
	## make that comparison at every count (the even counts set it).
	var start := L.sparse(12, {5: 100, 6: 40})
	var swapped := L.sparse(12, {5: 40, 6: 100})
	var t0 := LiqJacobi.terms(_pair(100, 40), start, 1, 1)
	var t1 := LiqJacobi.terms(_pair(100, 40), start, 2, 1)
	var counts: Array[int] = [1, 2, 3, LiquidConstants.JACOBI_ITERATIONS]
	var want_p: Array[PackedInt32Array] = [swapped, start, swapped, start]
	var want_flag: Array[int] = [1, 0, 1, 0]
	var got := PackedStringArray()
	var ok := (t0 == PackedInt64Array([1, 65_536, 2_621_440]) and t1 == PackedInt64Array([1, 65_536, 6_553_600])
		and LiquidConstants.JACOBI_ITERATIONS == 40)
	for k in range(counts.size()):
		var s := _pair(100, 40)
		s.changed[s.flag] = 0
		LiqJacobi.run(s, counts[k])
		got.append("run(s, %d): p %s, flag %d" % [counts[k], str(s.p), s.changed[s.flag]])
		ok = ok and s.p == want_p[k] and s.changed[s.flag] == want_flag[k]
	var msg := "expected the terms [1, 65_536, 2_621_440] and [1, 65_536, 6_553_600]; run(s, 1): p %s, flag 1; run(s, 2): p %s, flag 0; run(s, 3): p %s, flag 1; run(s, 40): p %s, flag 0; got the terms %s and %s; %s" % [
		str(swapped), str(start), str(swapped), str(start), str(t0), str(t1), "; ".join(got)]
	return H.result("jacobi_alternation_leaves_flag_clear", ok, msg)


static func _test_jacobi_change_in_first_sweep_sets_flag() -> Dictionary:
	## A solve whose first sweep changes the field and whose later sweeps
	## hold it sets the flag (design 6.4): sweep 1 overwrites the buffer
	## that holds the start field and compares with it. The 2-cell water
	## column at its fixed point [3274, 6550] (_column_at_rest; every sweep
	## reproduces it, jacobi_settle_fixed_point), and a stale pressure 777
	## on the AIR cell 4 above it, a cell that is no longer FLUID. An AIR
	## side contributes its p_air, 0 here, and not its p word
	## (jacobi_wall_skipped_air_zero), so the 777 feeds nothing. Sweep 0
	## writes cell 4 its 0 (no equation) and cells 7 and 10 their own
	## values into p_next and compares nothing; sweep 1 writes the same
	## field into p, over the start, where cell 4 still holds 777: 0 over
	## 777 sets the flag. Every later sweep stores what its buffer held.
	## From the same start each time: run(s, 2) leaves p 0 at cell 4 with
	## [3274, 6550] beside it and the flag 1; run(s, 40) the same; a second
	## run(s, 2) on either result, which every sweep reproduces, leaves the
	## flag 0.
	## Break: start the comparison a sweep late, at the third (sweep 2
	## overwrites sweep 0's field, which holds the 0: the flag stays clear
	## on a solve that changed cell 4).
	var after := L.sparse(15, {7: 3274, 10: 6550})
	var got := PackedStringArray()
	var ok := true
	for sweeps: int in [2, SWEEPS]:
		var s := _column_at_rest()
		s.p[4] = 777
		s.changed[s.flag] = 0
		LiqJacobi.run(s, sweeps)
		var first_p := s.p.duplicate()
		var first_flag := s.changed[s.flag]
		s.changed[s.flag] = 0
		LiqJacobi.run(s, 2)
		got.append("run(s, %d): p %s, flag %d; then run(s, 2): p %s, flag %d" % [
			sweeps, str(first_p), first_flag, str(s.p), s.changed[s.flag]])
		ok = ok and first_p == after and first_flag == 1 and s.p == after and s.changed[s.flag] == 0
	var msg := "expected after run(s, 2) and after run(s, 40) p %s (0 at cell 4) with the flag 1, and after a second run(s, 2) on it the same p with the flag 0; got %s" % [
		str(after), "; ".join(got)]
	return H.result("jacobi_change_in_first_sweep_sets_flag", ok, msg)


static func _test_jacobi_first_sweep_reads_no_scratch() -> Dictionary:
	## The first sweep of a solve compares nothing with the scratch buffer
	## it overwrites (design 6.4): p_next holds what an earlier solve left
	## or nothing, and is not state between substeps. The 2-cell water
	## column at its fixed point [3274, 6550] (_column_at_rest, from
	## jacobi_settle_fixed_point: every sweep reproduces it), every cell of
	## p_next set beforehand to 1000 + the cell's index (1007 at cell 7,
	## 1010 at cell 10, 1000 to 1014 over the grid), none of them the
	## field's. Sweep 0 writes the field over p_next and sets nothing;
	## sweep 1 writes it over p, which holds it: nothing differs. After
	## run(s, 2) and after run(s, 40): p as it was, the flag 0. Break:
	## compare at the first sweep too (cell 7's 3274 stored over 1007 sets
	## the flag).
	var at_rest := L.sparse(15, {7: 3274, 10: 6550})
	var got := PackedStringArray()
	var ok := true
	for sweeps: int in [2, SWEEPS]:
		var s := _column_at_rest()
		for c in range(s.cell_count):
			s.p_next[c] = 1000 + c
		var scratch := s.p_next.duplicate()
		s.changed[s.flag] = 0
		LiqJacobi.run(s, sweeps)
		got.append("run(s, %d) over p_next %s: p %s, flag %d" % [sweeps, str(scratch), str(s.p), s.changed[s.flag]])
		ok = ok and scratch[7] == 1007 and s.p == at_rest and s.changed[s.flag] == 0
	var msg := "expected after run(s, 2) and after run(s, 40), with p_next 1000 + the index beforehand, p %s and the flag 0; got %s" % [
		str(at_rest), "; ".join(got)]
	return H.result("jacobi_first_sweep_reads_no_scratch", ok, msg)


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
	## ((0 - 500) * 65_536) / 65_536 = 0 + 500 = 500, the AIR side at its
	## p_air, 0 here, and the face's weight c1's own 65_536 (the mean with
	## 4854 would be 35_195 and give 268). (c) The 2-cell column at its
	## fixed point [3274, 6550] (jacobi_settle_fixed_point): the surface
	## face v 7 (here cell 7 at 3274, there the AIR at 0, weight 65_536) =
	## 3276 - 3274 = 2 and the inner face v 10 (here cell 10 at 6550, there
	## cell 7 at 3274) = 3276 - 3276 = 0: the gradient cancels gravity to
	## within the stopping rule's quanta, which the rest rule of stage 13
	## absorbs; the u faces, never kept, stay 0. Break: subtract (p_there -
	## p_here) instead (u 8 would read 1500 in (a) and v 10 6552 in (c),
	## gravity doubled), or read the AIR cell's p (u 9 in (b) would read
	## -277).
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
	## B4, B5; the settling design's amendment 1, 5.4's S24): the weight
	## of a face between two cells of one row is the mean of the two
	## inv_rho, that of a face between two cells of one column the lower
	## cell's, and the product divides by orientation. (a) A 4x3 state, water at (1, 1) = 5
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
	## them v_index(1, 2) = 2 * 3 + 1 = 7: here is the mercury cell below,
	## the lower cell, whose inv_rho alone is the face's weight under S24
	## (re-derived for amendment 1; the mean in force before it lost 5370
	## here): the face loses (10_000 - 0) * 4854 = 48_540_000, / 65_536 =
	## 740 (740.66), and reads -740 (upward, away from the mercury). (d)
	## The stack the other way up, mercury at 4 (p 0) above water at 7 (p
	## 10_000): the lower cell is the water, the weight 65_536, the face
	## loses 10_000 exactly and reads -10_000. Every other face stays 0
	## (the faces against the ring are not kept). Break: in a row, take the
	## water cell's inv_rho alone (65_536: the face of (a) would lose
	## 10_000) or the mercury's (4854: 740); in a column, keep the mean
	## ((c) and (d) read -5370) or take the upper cell's ((c) reads
	## -10_000 and (d) -740); or floor the negative product ((b) 5371).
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
	var d := L.typed_state(3, 4)
	d.type[4] = FLUID
	d.type[7] = FLUID
	d.inv_rho[4] = MERCURY_INV
	d.inv_rho[7] = WATER_INV
	d.p[7] = 10_000
	LiqGradient.run(d)
	var ok := (a.u == L.sparse(15, {7: -5370}) and L.sum_of(a.v) == 0
		and b.u == L.sparse(15, {7: 5370}) and L.sum_of(b.v) == 0
		and c.v == L.sparse(15, {7: -740}) and L.sum_of(c.u) == 0
		and d.v == L.sparse(15, {7: -10_000}) and L.sum_of(d.u) == 0)
	var msg := "expected (a) u 7 = -5370 alone, (b) u 7 = 5370 alone, (c) v 7 = -740 alone, (d) v 7 = -10_000 alone, every other face 0; got u %s, u %s, v %s, v %s with the other lattices summing %d, %d, %d, %d" % [
		str(a.u), str(b.u), str(c.v), str(d.v), L.sum_of(a.v), L.sum_of(b.v), L.sum_of(c.u), L.sum_of(d.u)]
	return H.result("gradient_variable_density", ok, msg)


static func _press(s: LiquidState) -> void:
	## The second walk of stage 3c alone (LiqDensity.run's last loop), on
	## cells typed by hand: every cell's p_air from LiqDensity.air_pressure.
	for c in range(s.cell_count):
		s.p_air[c] = LiqDensity.air_pressure(s, c)


static func _film_column(rest: int, film_inv: int, fluid_inv: int) -> LiquidState:
	## A film on a FLUID cell, on a 3x4 state typed by hand: (1, 1) = 4 an
	## AIR cell holding `rest` of liquid at rest with the inv_rho film_inv,
	## (1, 2) = 7 a FLUID cell of inv_rho fluid_inv on the ring's floor,
	## p_air formed (_press). The face between them is v_index(1, 2) = 2 * 3
	## + 1 = 7; the faces to the ring are not kept.
	var s := L.typed_state(3, 4)
	s.rest_liquid[4] = rest
	s.inv_rho[4] = film_inv
	s.type[7] = FLUID
	s.inv_rho[7] = fluid_inv
	_press(s)
	return s


static func _test_air_pressure_quanta() -> Dictionary:
	## S22's pressure (settling amendment 1, 5.3): an AIR cell presses when
	## rest_liquid > 0, inv_rho > 0 and the cell below it is an obstacle,
	## outside the grid or FLUID, with p_a = ((rest_liquid * 3276) << 16) /
	## 524_288 / inv_rho; every other cell reads 0. Through stages 1 to 3c
	## on a 9x5 state with its ring, every particle at rest but one, each
	## cell of water at inv_rho 2^36 / 2^20 = 65_536 (its rho is water's
	## whatever its fill: the mass sum is amount * 2^20):
	## - (1, 3) = 28, a quarter of a cell, 262_144, over the ring's floor:
	##   262_144 * 3276 = 858_783_744, << 16 and / 524_288 is / 8 =
	##   107_347_968, / 65_536 = 1638, half the gravity quantum for half of
	##   the threshold's fill;
	## - (2, 3) = 29, FLUID_FILL_Q - 1 = 524_287 (262_144 and 262_143):
	##   524_287 * 3276 = 1_717_564_212, / 8 = 214_695_526 (the half
	##   floored), / 65_536 = 3275 (3275.99): one quantum under the 3276 a
	##   FLUID cell reads under nothing (5.7's continuity);
	## - (3, 3) = 30, a quarter moving at (16_384, 0): no liquid at rest
	##   (rest_liquid 0), so 0;
	## - (4, 2) = 22, a quarter at rest over the empty AIR cell 31: in free
	##   fall, borne by nothing, 0;
	## - (5, 2) = 23, a quarter at rest over the full cell 32 (eight
	##   eighths, FLUID): 1638; and 32 itself, FLUID, 0 (its rest_liquid is
	##   a whole cell);
	## - (6, 4) = 42, a quarter at rest in a ring cell, typed WALL, whose
	##   cell below is outside the grid: 0 by its type;
	## - (7, 3) = 34, one quantum of ash at rest on the floor: its mass sum
	##   1 * 524_288 shifts to 0, so rho and inv_rho are 0 and the cell
	##   reads 0 with no division.
	## The field is written for every cell: a stale 7 laid in each before
	## the stages is gone, p_air reads 1638 at 28 and 23, 3275 at 29 and 0
	## elsewhere, and LiqDensity.air_pressure gives the stored word for
	## every cell. Borne by the grid's last row: a 3x2 state with no ring,
	## a quarter at rest in (1, 1) = 4, the last row, reads 1638 (the cell
	## below is outside the grid and indexes nothing), and a quarter in
	## (1, 0) = 1 over it, the AIR cell 4 under it, reads 0. As built no
	## cell presses and nothing writes the field: the stale 7s stand.
	## Break: drop the borne clause (22 reads 1638, and 1 of the open
	## grid), read the liquid fill in place of the liquid at rest (30 reads
	## 1638), leave out the type (42 reads 1638), or divide by an inv_rho
	## of 0 (34: a division by zero).
	var s := L.state(9, 5)
	L.lay(s, 28, H.WATER, LIQUID, [QUARTER])
	L.lay(s, 29, H.WATER, LIQUID, [QUARTER, QUARTER - 1])
	L.add(s, 3 * POS_ONE + POS_ONE / 2, 3 * POS_ONE + POS_ONE / 2, LiquidConstants.QUIET_SPEED_Q, 0, H.WATER, LIQUID, QUARTER, 0)
	L.lay(s, 22, H.WATER, LIQUID, [QUARTER])
	L.lay(s, 23, H.WATER, LIQUID, [QUARTER])
	L.lay(s, 32, H.WATER, LIQUID, [QUARTER, QUARTER, QUARTER, QUARTER])
	L.lay(s, 42, H.WATER, LIQUID, [QUARTER])
	L.lay(s, 34, H.ASH, SEDIMENT, [1])
	s.p_air.fill(7)
	L.settle_fields(s)
	var cells: Array[int] = [28, 29, 30, 22, 23, 32, 42, 34]
	var rests: Array[int] = []
	var types: Array[int] = []
	var invs: Array[int] = []
	for c in cells:
		rests.append(s.rest_liquid[c])
		types.append(s.type[c])
		invs.append(s.inv_rho[c])
	var by_function := true
	for c in range(s.cell_count):
		if LiqDensity.air_pressure(s, c) != s.p_air[c]:
			by_function = false
	var o := LiquidState.new(3, 2, L.props().size())
	o.set_substance_table(L.props())
	L.lay(o, 4, H.WATER, LIQUID, [QUARTER])
	L.lay(o, 1, H.WATER, LIQUID, [QUARTER])
	o.p_air.fill(7)
	L.settle_fields(o)
	var expected_rests: Array[int] = [262_144, 524_287, 0, 262_144, 262_144, 1_048_576, 262_144, 1]
	var expected_types: Array[int] = [AIR_TYPE, AIR_TYPE, AIR_TYPE, AIR_TYPE, AIR_TYPE, FLUID, WALL, AIR_TYPE]
	var expected_invs: Array[int] = [65_536, 65_536, 65_536, 65_536, 65_536, 65_536, 65_536, 0]
	var expected_air := L.sparse(45, {28: 1638, 29: 3275, 23: 1638})
	var expected_open := L.sparse(6, {4: 1638})
	var ok := (rests == expected_rests and types == expected_types and invs == expected_invs and s.p_air == expected_air
		and by_function and o.p_air == expected_open and o.rest_liquid == L.sparse(6, {1: QUARTER, 4: QUARTER}))
	var msg := "expected over the cells %s rest_liquid %s, types %s and inv_rho %s, p_air %s with air_pressure giving every cell's stored word, and on the open 3x2 grid p_air %s; got %s, %s, %s, p_air %s (by the function %s), open %s" % [
		str(cells), str(expected_rests), str(expected_types), str(expected_invs), str(expected_air), str(expected_open),
		str(rests), str(types), str(invs), str(s.p_air), str(by_function), str(o.p_air)]
	return H.result("air_pressure_quanta", ok, msg)


static func _test_air_pressure_two_roads_equal() -> Dictionary:
	## N11's two roads (settling amendment 1, 6.2): the pressing cell's
	## weight, (rest_liquid * GRAVITY_SUBSTEP_Q) << INV_RHO_SHIFT divided by
	## FLUID_FILL_Q, is the product shifted down by 3 exactly, since 2^16 /
	## 2^19 is 2^-3 and the product is non-negative (while FLUID_FILL_Q is
	## 2^19 and INV_RHO_SHIFT 16). LiqDensity.rest_weight is the twin's
	## road, and the GPU's since the settling plan's Task 16b (liq_normalise
	## part 1 forms it in two words from the push block's constants). At r =
	## 1: 3276, / 8 = 409 (409.5); at r = 262_144: 858_783_744, / 8 =
	## 107_347_968; at r = 524_287, the most an AIR cell holds:
	## 1_717_564_212, / 8 = 214_695_526 (.5 floored), the bound N11 states.
	## Each product is a positive word (the last is under 2^31 =
	## 2_147_483_648). As built the function is not there (a stub that reads
	## 0). Break: shift the weight down by 4 (107_347_968 reads 53_673_984),
	## or divide before the shift up (r = 1 reads 0).
	var rests: Array[int] = [1, 262_144, 524_287]
	var by_division: Array[int] = []
	var by_shift: Array[int] = []
	var products: Array[int] = []
	for r in rests:
		by_division.append(LiqDensity.rest_weight(r))
		by_shift.append((r * G) >> 3)
		products.append(r * G)
	var expected: Array[int] = [409, 107_347_968, 214_695_526]
	var expected_products: Array[int] = [3276, 858_783_744, 1_717_564_212]
	var ok := (by_division == expected and by_shift == expected and products == expected_products
		and LiquidMath.fits_i32(products[2]) and UNDER_HALF == 524_287 and G == 3276
		and LiquidConstants.FLUID_FILL_Q == 1 << 19 and LiquidConstants.INV_RHO_SHIFT == 16)
	var msg := "expected the weight of %s by the division and by the shift = %s, the products %s; got %s, %s and %s" % [
		str(rests), str(expected), str(expected_products), str(by_division), str(by_shift), str(products)]
	return H.result("air_pressure_two_roads_equal", ok, msg)


static func _open_grid() -> LiquidState:
	## A 3x3 grid with no wall ring (the sandbox's world has none), typed
	## by hand, every cell of water (inv_rho 65_536), cell = y * 3 + x:
	##   row 0:  F0  A1  F2
	##   row 1:  A3  F4  A5
	##   row 2:  A6  F7  F8
	## The AIR cells hold liquid at rest: 1 a quarter (262_144), 3 a
	## quarter, 5 an eighth (131_072), 6 three eighths (393_216). The FLUID
	## cells' p words are 10, 20, 30, 40 and 50 in cell order. p_air is
	## formed (_press). Every face on the grid's border, a face with one
	## cell, holds a stale 777.
	var s := LiquidState.new(3, 3, L.props().size())
	s.set_substance_table(L.props())
	var p_of := {0: 10, 2: 20, 4: 30, 7: 40, 8: 50}
	for c: int in p_of:
		var value: int = p_of[c]
		s.type[c] = FLUID
		s.p[c] = value
	var rest_of := {1: 262_144, 3: 262_144, 5: 131_072, 6: 393_216}
	for c: int in rest_of:
		var value: int = rest_of[c]
		s.rest_liquid[c] = value
	s.inv_rho.fill(WATER_INV)
	_press(s)
	for y in range(3):
		s.u[s.u_index(0, y)] = 777
		s.u[s.u_index(3, y)] = 777
	for x in range(3):
		s.v[s.v_index(x, 0)] = 777
		s.v[s.v_index(x, 3)] = 777
	return s


static func _test_air_pressure_open_grid_edges() -> Dictionary:
	## The plan amendment's Review Focus, "a side that is not a cell": on a
	## grid with no wall ring a side outside the grid reads a pressure of 0
	## and indexes no field. The 3x3 grid of _open_grid, all water.
	## S22 (LiqDensity.air_pressure), the cell below at c + 3: cell 1, a
	## quarter over the FLUID cell 4, presses with 1638; cell 5, an eighth
	## in the last column over the FLUID cell 8, with 131_072 * 3276 / 8 /
	## 65_536 = 819; cell 6, three eighths in the last row, borne by the
	## grid's floor (the cell below, index 9, is outside the grid: nothing
	## is read there), with 393_216 * 3276 / 8 / 65_536 = 2457; cell 3, a
	## quarter over the AIR cell 6, is borne by nothing and reads 0, and
	## every FLUID cell 0: p_air [0, 1638, 0, 0, 0, 819, 2457, 0, 0].
	## Stage 8's gather (LiqJacobi.terms: [count, sum of w, sum of w * p]),
	## every weight 65_536 = W (the lower cell's, the mean, or the cell's
	## own, all one), a side outside the grid skipped as the missing side
	## of a border face is:
	## - F0 at (0, 0): left and above outside; right A1 (1638), below A3
	##   (0): [2, 2 W, 1638 W = 107_347_968];
	## - F2 at (2, 0): right and above outside; left A1 (1638), below A5
	##   (819): [2, 2 W, 2457 W = 161_021_952];
	## - F4 at (1, 1): A3 (0), A5 (819), A1 (1638), F7 below (40): [4, 4 W,
	##   2497 W = 163_643_392];
	## - F7 at (1, 2): below outside; A6 (2457), F8 (50), F4 above (30):
	##   [3, 3 W, 2537 W = 166_264_832];
	## - F8 at (2, 2): right and below outside; F7 (40), A5 above (819):
	##   [2, 2 W, 859 W = 56_295_424].
	## An index formed from a side outside the grid would land on another
	## cell or past the array: (-1, 0) and (2, -1) on cell 8, (0, -1) on
	## the pressing cell 6, (3, 0) on cell 3, (3, 2) and (1, 3) past the
	## nine cells; each would change a count above or log an error. One
	## sweep with no divergence writes the quotients 1638 / 2 = 819, 2457 /
	## 2 = 1228, 2497 / 4 = 624, 2537 / 3 = 845 and 859 / 2 = 429 to the
	## FLUID cells and 0 to the AIR cells.
	## Stage 9 on the first p (10, 20, 30, 40, 50), every weight W, so a
	## kept face loses p_here - p_there, an AIR side at its p_air; "here"
	## is the cell right of or below the face. u_index(x, y) = y * 4 + x:
	## u 1 (F0 | A1) loses 1638 - 10 = 1628 and reads -1628; u 2 (A1 | F2)
	## loses 20 - 1638 and reads 1618; u 5 (A3 | F4) loses 30 - 0: -30; u 6
	## (F4 | A5) loses 819 - 30: -789; u 9 (A6 | F7) loses 40 - 2457: 2417;
	## u 10 (F7 | F8) loses 50 - 40: -10. v_index(x, y) = y * 3 + x: v 3
	## (F0 over A3) loses 0 - 10: 10; v 4 (A1 over F4) loses 30 - 1638:
	## 1608; v 5 (F2 over A5) loses 819 - 20: -799; v 6 (A3 over A6, no
	## FLUID side) is not kept: 0; v 7 (F4 over F7) loses 40 - 30: -10; v 8
	## (A5 over F8) loses 50 - 819: 769. The twelve border faces, each with
	## a side outside the grid, are not kept and lose nothing: their stale
	## 777 stands. The engine logs nothing while the three stages are asked
	## (ErrorCounter): a read past an array is an error the run goes on
	## after. As built no AIR cell presses: p_air is 0 whole, F0's terms
	## read [2, 2 W, 0] and u 1 reads -(0 - 10) = 10. Break: form a cell
	## index before the side is known to be inside the grid, in
	## air_pressure (cell 6 reads past the mask), in terms (F0's count 4)
	## or in the loss; or read the last row's floor as open air (cell 6
	## reads 0 and u 9 reads -40).
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var s := _open_grid()
	var air := s.p_air.duplicate()
	var terms: Array = []
	for at: Vector2i in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)]:
		terms.append(LiqJacobi.terms(s, s.p, at.x, at.y))
	LiqJacobi.run(s, 1)
	var swept := s.p.duplicate()
	var g := _open_grid()
	LiqGradient.run(g)
	OS.remove_logger(counter)
	var w := WATER_INV
	var expected_air := PackedInt32Array([0, 1638, 0, 0, 0, 819, 2457, 0, 0])
	var expected_terms: Array = [
		PackedInt64Array([2, 2 * w, 107_347_968]), PackedInt64Array([2, 2 * w, 161_021_952]),
		PackedInt64Array([4, 4 * w, 163_643_392]), PackedInt64Array([3, 3 * w, 166_264_832]),
		PackedInt64Array([2, 2 * w, 56_295_424]),
	]
	var expected_swept := PackedInt32Array([819, 0, 1228, 0, 624, 0, 0, 845, 429])
	var expected_u := PackedInt32Array([777, -1628, 1618, 777, 777, -30, -789, 777, 777, 2417, -10, 777])
	var expected_v := PackedInt32Array([777, 777, 777, 10, 1608, -799, 0, -10, 769, 777, 777, 777])
	var ok := (air == expected_air and terms == expected_terms and swept == expected_swept
		and g.u == expected_u and g.v == expected_v and counter.count() == 0
		and 1638 * w == 107_347_968 and 2457 * w == 161_021_952 and 2497 * w == 163_643_392
		and 2537 * w == 166_264_832 and 859 * w == 56_295_424)
	var msg := "expected p_air %s, the terms of F0, F2, F4, F7 and F8 %s, p after one sweep %s, u %s and v %s after stage 9, and no line logged; got %s, %s, %s, %s, %s, %d line(s) logged %s" % [
		str(expected_air), str(expected_terms), str(expected_swept), str(expected_u), str(expected_v),
		str(air), str(terms), str(swept), str(g.u), str(g.v), counter.count(), str(counter.logged())]
	return H.result("air_pressure_open_grid_edges", ok, msg)


static func _gas_cell(steam: int) -> Array[int]:
	## A top cell with gas in it, through stages 1 to 3c: a 3x4 state with
	## its ring, 200_000 q of water at rest in (1, 2) = 7, on the floor,
	## and `steam` q of steam at rest in it as one bubble (none for 0); the
	## cell above, (1, 1) = 4, is open and empty. Returns the cell's [type,
	## fill_all, rest_liquid, rho, inv_rho, p_air].
	var s := L.state(3, 4)
	L.lay(s, 7, H.WATER, LIQUID, [200_000])
	if steam > 0:
		L.lay(s, 7, H.STEAM, GAS, [steam])
	L.settle_fields(s)
	return [s.type[7], s.fill_all[7], s.rest_liquid[7], s.rho[7], s.inv_rho[7], s.p_air[7]]


static func _test_air_pressure_with_gas_in_the_cell() -> Dictionary:
	## Risk 24 of the settling design's amendment 1 (gas in a pressing
	## cell): S22 reads the liquid at rest and the cell's own inv_rho, the
	## type reads fill_all. A top cell on the floor with 200_000 q of water
	## at rest (_gas_cell); the steam is a minority under an open, empty
	## cell with room for it, so the support rule does not hold it and it
	## weighs as itself (stage 3b, R24), 629.
	## (a) With 400_000 q of steam: fill_all 600_000, at least FLUID_FILL_Q
	## = 524_288, so the cell is FLUID by its fill and presses nothing by
	## S22: p_air 0 (its rest_liquid is 200_000 all the same; mass sum
	## 200_000 * 1_048_576 + 400_000 * 629 = 209_966_800_000, >> 20 =
	## 200_239, rho = 200_239 * 1_048_576 / 600_000 = 349_943, inv_rho
	## 2^36 / 349_943 = 196_373).
	## (b) With 200_000 q of steam: fill_all 400_000, AIR; rest_liquid
	## 200_000, the water alone (the gas at rest is not counted); the mass
	## sum 209_715_200_000 + 200_000 * 629 = 209_841_000_000, >> 20 =
	## 200_119 (.97), rho = 200_119 * 1_048_576 / 400_000 =
	## 209_839_980_544 / 400_000 = 524_599 (.95), inv_rho = 2^36 / 524_599
	## = 130_994 (130_994 * 524_599 = 68_719_321_406, the remainder
	## 155_330); p_a = (200_000 * 3276 = 655_200_000) / 8 = 81_900_000, /
	## 130_994 = 625 (625 * 130_994 = 81_871_250, the remainder 28_750).
	## (c) The water alone: AIR, rho 1_048_576, inv_rho 65_536, p_a =
	## 81_900_000 / 65_536 = 1249 (1249.69). So the gas halves what the
	## water presses with, through the cell's mean density, and past half
	## a cell of fill the cell is FLUID: the step at the threshold remains
	## by the gas's share, as the risk says. As built p_air is 0 in all
	## three. Break: count the gas at rest in rest_liquid ((b) reads
	## 400_000 and 1250), type the cell by its liquid fill ((a) is AIR and
	## presses), or read water's inv_rho for the cell's ((b) reads 1249).
	var got: Array = [_gas_cell(400_000), _gas_cell(200_000), _gas_cell(0)]
	var expected: Array = [
		[FLUID, 600_000, 200_000, 349_943, 196_373, 0],
		[AIR_TYPE, 400_000, 200_000, 524_599, 130_994, 625],
		[AIR_TYPE, 200_000, 200_000, 1_048_576, 65_536, 1249],
	]
	var ok := got == expected
	var msg := "expected [type, fill_all, rest_liquid, rho, inv_rho, p_air] of the cell with 400_000 q of steam, with 200_000 q and with none = %s; got %s" % [
		str(expected), str(got)]
	return H.result("air_pressure_with_gas_in_the_cell", ok, msg)


static func _test_jacobi_pressing_air_side() -> Dictionary:
	## Stage 8 beside a pressing AIR cell (settling amendment 1, 5.3's S22;
	## 8.9): the AIR side contributes the FLUID cell's own inv_rho as its
	## weight, as in force, and its p_air where it contributed 0. (a) A
	## FLUID cell of water under a quarter of a cell of water at rest
	## (_film_column: the AIR cell 4 over the FLUID cell 7 on the floor):
	## p_air[4] = 262_144 * 3276 / 8 / 65_536 = 1638. The divergence, laid
	## by hand: stage 6 puts the gravity quantum on the one kept face of
	## the column, the surface face v 7 (the face to the floor is not
	## kept), so stage 7 reads 0 - 3276 = -3276 at cell 7. Cell 7 has one
	## contributor, the AIR cell (the ring on its other sides is skipped):
	## terms [1, 65_536, 65_536 * 1638 = 107_347_968], and p_new =
	## (107_347_968 + 3276 * 65_536) / 65_536 = 1638 + 3276 = 4914, the
	## film's weight and a whole cell of the cell's own. One sweep from 0
	## writes it (and 0 over a stale 777 in the AIR cell's p word: the AIR
	## cell has no equation and its p stays 0), setting the changed flag;
	## 40 more sweeps change nothing and leave the flag clear: 4914 is the
	## solve's fixed point. (b) The film of mercury (the AIR cell's inv_rho
	## 4854): p_air = 107_347_968 / 4854 = 22_115 (22_115 * 4854 =
	## 107_346_210, the remainder 1758); the face still weighs the FLUID
	## cell's 65_536: terms [1, 65_536, 65_536 * 22_115 = 1_449_328_640]
	## and the fixed point 22_115 + 3276 = 25_391. As built the AIR side
	## reads 0: terms [1, 65_536, 0] and p 3276 in both. Break: weigh the
	## face by the AIR cell's inv_rho ((b)'s terms [1, 4854, ...] and p
	## 22_115 + 214_695_936 / 4854 = 66_345), by the mean ((b)'s weight
	## 35_195), or read the AIR cell's p word ((a) reads 777 + 3276 after
	## one sweep).
	var a := _film_column(QUARTER, WATER_INV, WATER_INV)
	a.div[7] = -G
	a.p[4] = 777
	var a_terms := LiqJacobi.terms(a, a.p, 1, 2)
	LiqJacobi.run(a, 1)
	var a_one := a.p.duplicate()
	var a_flag := a.changed[a.flag]
	a.changed[a.flag] = 0
	LiqJacobi.run(a, SWEEPS)
	var a_held := a.p == a_one and a.changed[a.flag] == 0
	var b := _film_column(QUARTER, MERCURY_INV, WATER_INV)
	b.div[7] = -G
	var b_terms := LiqJacobi.terms(b, b.p, 1, 2)
	LiqJacobi.run(b, 1)
	var b_one := b.p.duplicate()
	b.changed[b.flag] = 0
	LiqJacobi.run(b, SWEEPS)
	var b_held := b.p == b_one and b.changed[b.flag] == 0
	var ok := (a.p_air == L.sparse(12, {4: 1638}) and a_terms == PackedInt64Array([1, 65_536, 107_347_968])
		and a_one == L.sparse(12, {7: 4914}) and a_flag == 1 and a_held
		and b.p_air == L.sparse(12, {4: 22_115}) and b_terms == PackedInt64Array([1, 65_536, 1_449_328_640])
		and b_one == L.sparse(12, {7: 25_391}) and b_held)
	var msg := "expected (a) p_air 1638 at cell 4, cell 7's terms [1, 65_536, 107_347_968], p 4914 at cell 7 alone after one sweep with the flag set, held by 40 more with the flag clear; (b) p_air 22_115, terms [1, 65_536, 1_449_328_640], p 25_391, held; got (a) %s, %s, %s, flag %d, held %s; (b) %s, %s, %s, held %s" % [
		str(a.p_air), str(a_terms), str(a_one), a_flag, str(a_held), str(b.p_air), str(b_terms), str(b_one), str(b_held)]
	return H.result("jacobi_pressing_air_side", ok, msg)


static func _test_gradient_pressing_air_side() -> Dictionary:
	## Stage 9 beside a pressing AIR cell (settling amendment 1, 5.3's
	## S22): the AIR side stands at its p_air where it stood at 0, and the
	## face weighs the FLUID cell's inv_rho, as in force and as stage 8
	## weighs it. (a) The film of jacobi_pressing_air_side at its fixed
	## point, p 4914 at cell 7 under p_air 1638, the surface face v 7 at
	## the gravity quantum 3276: it loses ((4914 - 1638) * 65_536) / 65_536
	## = 3276 and reads 0: the gradient cancels gravity exactly and the
	## film's cell is at rest. (b) The mercury film on water, p 25_391
	## under p_air 22_115: the face loses (25_391 - 22_115) * 65_536 /
	## 65_536 = 3276 at the FLUID cell's weight and reads 0. (c) A face of
	## a row, on a 4x4 state: the AIR cell (1, 2) = 9 on the floor with a
	## quarter of water at rest, p_air 1638, left of the FLUID cell (2, 2)
	## = 10 of water at p 1000; the face between them, u_index(2, 2) = 2 *
	## 5 + 2 = 12, has the FLUID cell "here": it loses (1000 - 1638) *
	## 65_536 / 65_536 = -638 and reads 638, rightward, out of the film
	## toward the lower pressure; the face above cell 10, v_index(2, 2) = 2
	## * 4 + 2 = 10, between the empty AIR cell 6 and cell 10, loses 1000 -
	## 0 and reads -1000. (d) The row mirrored, the FLUID cell at 9 and the
	## film at 10 ("here" the AIR cell): u 12 loses 1638 - 1000 = 638 and
	## reads -638; v_index(1, 2) = 9 reads -1000. As built an AIR side
	## stands at 0: (a) v 7 reads 3276 - 4914 = -1638, (b) 3276 - 25_391 =
	## -22_115, (c) u 12 reads -1000 and (d) 1000. Break: read p_air on one
	## side of the face alone ((c) or (d) as built), weigh (b)'s face by
	## the AIR cell's 4854 (it loses 3276 * 4854 / 65_536 = 242 and reads
	## 3034) or by the mean 35_195 (it loses 1759 and reads 1517).
	var a := _film_column(QUARTER, WATER_INV, WATER_INV)
	a.p[7] = 4914
	a.v[7] = G
	LiqGradient.run(a)
	var b := _film_column(QUARTER, MERCURY_INV, WATER_INV)
	b.p[7] = 25_391
	b.v[7] = G
	LiqGradient.run(b)
	var c := L.typed_state(4, 4)
	c.rest_liquid[9] = QUARTER
	c.inv_rho[9] = WATER_INV
	c.type[10] = FLUID
	c.inv_rho[10] = WATER_INV
	c.p[10] = 1000
	_press(c)
	LiqGradient.run(c)
	var d := L.typed_state(4, 4)
	d.rest_liquid[10] = QUARTER
	d.inv_rho[10] = WATER_INV
	d.type[9] = FLUID
	d.inv_rho[9] = WATER_INV
	d.p[9] = 1000
	_press(d)
	LiqGradient.run(d)
	var none_15 := L.sparse(15, {})
	var ok := (a.v == none_15 and L.sum_of(a.u) == 0 and b.v == none_15 and L.sum_of(b.u) == 0
		and c.p_air == L.sparse(16, {9: 1638}) and c.u == L.sparse(20, {12: 638}) and c.v == L.sparse(20, {10: -1000})
		and d.p_air == L.sparse(16, {10: 1638}) and d.u == L.sparse(20, {12: -638}) and d.v == L.sparse(20, {9: -1000}))
	var msg := "expected (a) and (b) every v face 0 (v 7 at rest), (c) p_air 1638 at cell 9, u 12 = 638 alone and v 10 = -1000 alone, (d) p_air 1638 at cell 10, u 12 = -638 alone and v 9 = -1000 alone; got (a) v %s, (b) v %s, (c) %s, u %s, v %s, (d) %s, u %s, v %s" % [
		str(a.v), str(b.v), str(c.p_air), str(c.u), str(c.v), str(d.p_air), str(d.u), str(d.v)]
	return H.result("gradient_pressing_air_side", ok, msg)


static func _threshold_pair() -> LiquidState:
	## Two columns on a full row whose top cells stand a quantum apart
	## across the FLUID threshold, on a 4x5 state typed by hand, all water:
	## row 1 (cells 5, 6) empty AIR; row 2 the top cells, (1, 2) = 9 an AIR
	## cell with FLUID_FILL_Q - 1 = 524_287 at rest and (2, 2) = 10 a FLUID
	## cell (FLUID_FILL_Q); row 3 the full row, cells 13 and 14, FLUID, on
	## the floor. p_air formed (_press), then stages 6 and 7 for the faces
	## and the divergence, then the pressure laid hydrostatic by columns
	## (the test's comment derives it).
	var s := L.typed_state(4, 5)
	s.rest_liquid[9] = UNDER_HALF
	s.inv_rho[9] = WATER_INV
	for c: int in [10, 13, 14]:
		s.type[c] = FLUID
		s.inv_rho[c] = WATER_INV
	_press(s)
	LiqGravity.run(s)
	LiqDivergence.run(s)
	s.p[10] = 3276
	s.p[13] = 6551
	s.p[14] = 6552
	return s


static func _test_threshold_pair_drives_face_under_rest_speed() -> Dictionary:
	## The pair across the threshold (settling amendment 1, 5.7 and 8.9):
	## two columns on a full row whose top cells hold FLUID_FILL_Q - 1 and
	## FLUID_FILL_Q of water at rest (_threshold_pair). As built the AIR
	## top cell reads 0 and the FLUID one a whole cell of head, so the
	## cells under them stand 3276 apart at rest (3276 under the AIR cell,
	## 6552 under the FLUID one), five times the rest speed, and the face
	## between the two top cells is driven as hard toward the emptier one.
	## Under S22 the AIR top cell presses with 524_287 * 3276 / 8 / 65_536
	## = 3275, one quantum under the FLUID cell's 3276. Stage 6 puts the
	## gravity quantum on the kept v faces, v_index(x, y) = y * 4 + x: v 10
	## (the empty AIR cell 6 over the FLUID cell 10), v 13 (the AIR cell 9
	## over 13) and v 14 (10 over 14); v 9, between two AIR cells, and the
	## faces to the floor are not kept. Stage 7: div 0 at cell 10 (v 14 - v
	## 10), -3276 at 13 and at 14. The hydrostatic start, by columns: cell
	## 10 3276, cell 14 3276 + 3276 = 6552, cell 13 3275 + 3276 = 6551.
	## One sweep of stage 8 from it, every weight 65_536 = W (S24's lower
	## cell among them: all water):
	## - cell 10: the AIR cell 9 (p_air 3275), the empty AIR cell 6 above
	##   (0), cell 14 below (6552), the ring on the right skipped: (3275 +
	##   0 + 6552) W / 3 W = 9827 / 3 = 3275 (.67), within P_SETTLE_Q of
	##   3276: held;
	## - cell 13: the AIR cell 9 above (3275), cell 14 (6552): (9827 +
	##   3276) / 2 = 13_103 / 2 = 6551 (.5): its own value;
	## - cell 14: cell 13 (6551), cell 10 above (3276): (9827 + 3276) / 2
	##   = 6551, within a quantum of 6552: held.
	## So the start is a fixed point of the sweep, after 1 sweep and after
	## JACOBI_ITERATIONS, the changed flag clear. Stage 9, every weight W,
	## u_index(x, y) = y * 5 + x: the face between the two top cells, u 12
	## (the AIR cell 9 "there" at 3275, the FLUID cell 10 "here" at 3276),
	## loses 1 and reads -1; the face between the bottom cells, u 17, loses
	## 6552 - 6551 = 1 and reads -1; v 10 loses 3276 - 0, v 13 loses 6551 -
	## 3275 and v 14 loses 6552 - 3276, each its gravity quantum: 0. So
	## the face between the top cells moves at 1 q, under REST_SPEED_Q =
	## 655, and the rest rule holds the row still. As built (the AIR side
	## at 0), one sweep from the same start writes cell 10 (0 + 0 + 6552) /
	## 3 = 2184 and cell 13 (0 + 6552 + 3276) / 2 = 4914, cell 14 held, and
	## stage 9 leaves u 12 = -2184 and u 17 = -(6552 - 4914) = -1638; after
	## 40 sweeps it nears the as-built solve's own solution, 7 p14 =
	## 29_484: p 1404, 3744 and 4212, u 12 about -1404; over the rest speed
	## either way. Break: no pressure from the AIR top cell (as built), or
	## the AIR cell's weight for the face's (nothing here tells: all water;
	## gradient_pressing_air_side's (b) does).
	var wrong := PackedStringArray()
	var faces: Array[int] = []
	for sweeps: int in [1, LiquidConstants.JACOBI_ITERATIONS]:
		var s := _threshold_pair()
		var laid := (s.p_air == L.sparse(20, {9: 3275}) and s.v == L.sparse(24, {10: G, 13: G, 14: G})
			and s.div == L.sparse(20, {13: -G, 14: -G}))
		s.changed[s.flag] = 0
		LiqJacobi.run(s, sweeps)
		var held := s.p == L.sparse(20, {10: 3276, 13: 6551, 14: 6552}) and s.changed[s.flag] == 0
		LiqGradient.run(s)
		var rested := s.u == L.sparse(25, {12: -1, 17: -1}) and s.v == L.sparse(24, {})
		faces.append(s.u[12])
		if not (laid and held and rested and absi(s.u[12]) < LiquidConstants.REST_SPEED_Q):
			wrong.append("after %d sweep(s): laid as derived %s (p_air %s), p %s (flag %d), u %s, v %s" % [
				sweeps, str(laid), str(s.p_air), str(s.p), s.changed[s.flag], str(s.u), str(s.v)])
	var ok := wrong.is_empty() and faces == [-1, -1] and LiquidConstants.REST_SPEED_Q == 655 and LiquidConstants.JACOBI_ITERATIONS == 40
	var msg := "expected, after 1 sweep and after 40 from the hydrostatic start, p_air 3275 at cell 9, p [3276, 6551, 6552] at cells 10, 13 and 14 unchanged with the flag clear, then u 12 = -1 and u 17 = -1 alone and every v face 0: the face between the top cells under the rest speed, 655; got the face at %s; wrong: %s" % [
		str(faces), "; ".join(wrong)]
	return H.result("threshold_pair_drives_face_under_rest_speed", ok, msg)


static func _stack(upper_inv: int, lower_inv: int) -> Array:
	## Two FLUID cells of one column on a 3x4 state, (1, 1) = 4 over (1, 2)
	## = 7, with the inv_rho given, the lower at p 65_536 = 2^16 and the
	## upper at 0, so that the face between them, v_index(1, 2) = 7, loses
	## its weight exactly in stage 9 ((65_536 * weight) / 65_536). Each
	## cell's one contributor is the other (the ring is skipped). Returns
	## [the upper cell's terms, the lower cell's, v after stage 9].
	var s := L.typed_state(3, 4)
	s.type[4] = FLUID
	s.type[7] = FLUID
	s.inv_rho[4] = upper_inv
	s.inv_rho[7] = lower_inv
	s.p[7] = SCALE
	var upper := LiqJacobi.terms(s, s.p, 1, 1)
	var lower := LiqJacobi.terms(s, s.p, 1, 2)
	LiqGradient.run(s)
	return [upper, lower, s.v, L.sum_of(s.u)]


static func _stack_expected(weight: int) -> Array:
	## What _stack reads when the face between the two cells weighs
	## `weight`: the upper cell's terms [1, weight, weight * 2^16], the
	## lower's [1, weight, 0], v 7 at -weight alone, no u face.
	return [PackedInt64Array([1, weight, weight * SCALE]), PackedInt64Array([1, weight, 0]), L.sparse(15, {7: -weight}), 0]


static func _test_vertical_face_weighs_the_lower_cell() -> Dictionary:
	## S24 (settling amendment 1, 5.4): the face between a FLUID cell and
	## the FLUID cell under it weighs the lower cell's inv_rho, in stage
	## 8's two sums and in stage 9's loss, the same value in both, where it
	## weighed the mean of the two. On _stack, the lower cell at p 2^16 and
	## the upper at 0: water (65_536) over mercury (4854): the weight is
	## 4854, the upper cell's terms [1, 4854, 4854 * 65_536 = 318_111_744],
	## the lower's [1, 4854, 0], and stage 9 takes (65_536 * 4854) / 65_536
	## = 4854 from the face, which reads -4854. Mercury over water: the
	## weight is 65_536, the terms [1, 65_536, 65_536 * 65_536 =
	## 4_294_967_296] and [1, 65_536, 0], the face -65_536. As built the
	## weight is the mean (65_536 + 4854) / 2 = 35_195 both ways: terms [1,
	## 35_195, 2_306_539_520] and [1, 35_195, 0], the face -35_195. Break:
	## the upper cell's inv_rho (the two rows swapped), the mean kept in
	## either stage (that stage's readings at 35_195 while the other's
	## move: the two stages must agree, and each row reads both), or the
	## lower cell's weight in one cell's sums and not the other's.
	var got: Array = [_stack(WATER_INV, MERCURY_INV), _stack(MERCURY_INV, WATER_INV)]
	var expected: Array = [_stack_expected(4854), _stack_expected(65_536)]
	var ok := got == expected and 4854 * SCALE == 318_111_744 and 65_536 * SCALE == 4_294_967_296
	var msg := "expected [the upper cell's terms, the lower cell's, v after stage 9, the u sum] for water over mercury and for mercury over water = %s; got %s" % [
		str(expected), str(got)]
	return H.result("vertical_face_weighs_the_lower_cell", ok, msg)


static func _test_horizontal_face_keeps_the_mean() -> Dictionary:
	## S24 leaves the faces of a row (settling amendment 1, 5.4 and 5.6): a
	## face between two FLUID cells of one row weighs the mean of the two
	## inv_rho, as in force. Water beside mercury on a 4x3 state, (1, 1) =
	## 5 and (2, 1) = 6, the right cell at p 2^16 and the left at 0, the
	## face between them u_index(2, 1) = 1 * 5 + 2 = 7: the weight is
	## (65_536 + 4854) / 2 = 35_195 whichever cell holds the mercury, the
	## left cell's terms [1, 35_195, 35_195 * 65_536 = 2_306_539_520], the
	## right's [1, 35_195, 0], and stage 9 takes 35_195 from the face,
	## which reads -35_195; no v face is kept. The law in force already
	## holds this: the test guards the row against S24's column rule.
	## Break: the right cell's inv_rho for the face, as the lower cell's of
	## a column (4854 with the mercury right, 65_536 with it left).
	var got: Array = []
	for pair: Array in [[WATER_INV, MERCURY_INV], [MERCURY_INV, WATER_INV]]:
		var s := L.typed_state(4, 3)
		s.type[5] = FLUID
		s.type[6] = FLUID
		s.inv_rho[5] = pair[0]
		s.inv_rho[6] = pair[1]
		s.p[6] = SCALE
		var left := LiqJacobi.terms(s, s.p, 1, 1)
		var right := LiqJacobi.terms(s, s.p, 2, 1)
		LiqGradient.run(s)
		got.append([left, right, s.u, L.sum_of(s.v)])
	var row: Array = [PackedInt64Array([1, 35_195, 2_306_539_520]), PackedInt64Array([1, 35_195, 0]), L.sparse(15, {7: -35_195}), 0]
	var expected: Array = [row, row]
	var ok := got == expected and 35_195 * SCALE == 2_306_539_520
	var msg := "expected [the left cell's terms, the right cell's, u after stage 9, the v sum] for water beside mercury and for mercury beside water = %s; got %s" % [
		str(expected), str(got)]
	return H.result("horizontal_face_keeps_the_mean", ok, msg)


static func _water_on_mercury() -> LiquidState:
	## A column of one FLUID cell of water, (1, 2) = 7, on one of mercury,
	## (1, 3) = 10, under the empty AIR cell (1, 1) = 4, on a 3x5 state
	## typed by hand, at rest: the faces as stage 6 leaves them, the
	## gravity quantum on the surface face v 7 and on the inner face v 10,
	## and the divergence as stage 7 reads them, 0 at cell 7 (v 10 - v 7)
	## and -3276 at cell 10 (the face to the floor is not kept), laid by
	## hand; p 0.
	var s := L.typed_state(3, 5)
	s.type[7] = FLUID
	s.type[10] = FLUID
	s.inv_rho[7] = WATER_INV
	s.inv_rho[10] = MERCURY_INV
	s.v[7] = G
	s.v[10] = G
	s.div[10] = -G
	return s


static func _test_water_on_mercury_is_a_fixed_point() -> Dictionary:
	## S24's column (settling amendment 1, 5.4 and 5.7): under S24 every
	## FLUID cell at rest reads the pressure of the cell above it and a
	## whole cell of its own weight. _water_on_mercury: the water cell 7
	## has the empty AIR cell above (weight 65_536, p 0) and the mercury
	## below (the lower cell's 4854): p7 = 4854 p10 / 70_390. The mercury
	## cell 10 has the water above, across the same face (its own 4854):
	## p10 = (4854 p7 + 3276 * 65_536) / 4854 = p7 + 214_695_936 / 4854 =
	## p7 + 44_230.72. The exact solution is p7 = 214_695_936 / 65_536 =
	## 3276, a cell of water's weight, and p10 = 3276 + 44_230.72 =
	## 47_506.72. The pair laid at 3276 and 47_506 is a fixed point of the
	## sweep: cell 7's terms are [2, 70_390, 4854 * 47_506 = 230_594_124]
	## and its unsettled write 230_594_124 / 70_390 = 3275 (70_390 * 3275 =
	## 230_527_250, the remainder 66_874), within P_SETTLE_Q of 3276: held;
	## cell 10's terms are [1, 4854, 4854 * 3276 = 15_901_704] and its
	## write (15_901_704 + 214_695_936) / 4854 = 230_597_640 / 4854 =
	## 47_506 (.72), its own value. One sweep changes neither and leaves
	## the changed flag clear. Stage 9 at the pair: the surface face v 7
	## loses 3276 at the water's weight and reads 0; the inner face v 10
	## loses (47_506 - 3276 = 44_230) * 4854 / 65_536 = 214_692_420 /
	## 65_536 = 3275 (.95) at the mercury's weight and reads 1: the column
	## is at rest to a quantum. A solve from 0 stops inside the stopping
	## band under the pair: the sweeps read [p7, p10] = [0, 44_230], [3050,
	## 44_230] (4854 * 44_230 / 70_390 = 3050.04), [3050, 47_280] (3050 +
	## 44_230), [3260, 47_280] (229_497_120 / 70_390 = 3260.37), [3260,
	## 47_490], [3274, 47_490] (230_516_460 / 70_390 = 3274.85), [3274,
	## 47_504], and there cell 7's write, 4854 * 47_504 / 70_390 =
	## 230_584_416 / 70_390 = 3275 (.81), is within a quantum of 3274 and
	## cell 10's is its own: [3274, 47_504] from the seventh sweep on,
	## whatever the count after it. As built the face weighed the mean,
	## 35_195: from the laid pair one sweep writes cell 7 (35_195 * 47_506
	## = 1_671_973_670) / (65_536 + 35_195 = 100_731) = 16_598 and cell 10
	## 3276 + 214_695_936 / 35_195 = 9376, the mercury reading 6100 for its
	## own cell (amendment 5.4). Break: the mean in stage 8, or the upper
	## cell's inv_rho (cell 10 reads 3276 + 3276 = 6552 and the column
	## weighs as water).
	var s := _water_on_mercury()
	s.p[7] = 3276
	s.p[10] = 47_506
	var t7 := LiqJacobi.terms(s, s.p, 1, 2)
	var t10 := LiqJacobi.terms(s, s.p, 1, 3)
	var unsettled_7 := LiquidMath.div_oriented_i64(t7[2] - s.div[7] * SCALE, t7[1])
	var unsettled_10 := LiquidMath.div_oriented_i64(t10[2] - s.div[10] * SCALE, t10[1])
	LiqJacobi.run(s, 1)
	var after := s.p.duplicate()
	var flag := s.changed[s.flag]
	LiqGradient.run(s)
	var cold := _water_on_mercury()
	LiqJacobi.run(cold, 7)
	var cold_seven := cold.p.duplicate()
	LiqJacobi.run(cold, SWEEPS)
	var pair := L.sparse(15, {7: 3276, 10: 47_506})
	var stopped := L.sparse(15, {7: 3274, 10: 47_504})
	var ok := (t7 == PackedInt64Array([2, 70_390, 230_594_124]) and t10 == PackedInt64Array([1, 4854, 15_901_704])
		and unsettled_7 == 3275 and unsettled_10 == 47_506 and after == pair and flag == 0
		and s.v == L.sparse(18, {10: 1}) and L.sum_of(s.u) == 0
		and cold_seven == stopped and cold.p == stopped)
	var msg := "expected the terms [2, 70_390, 230_594_124] and [1, 4854, 15_901_704] with the unsettled writes 3275 and 47_506, p %s after one sweep with the flag clear, v 10 = 1 alone after stage 9, and from 0 p %s after 7 sweeps and after 40 more; got %s and %s, %d and %d, %s (flag %d), v %s, from 0 %s then %s" % [
		str(pair), str(stopped), str(t7), str(t10), unsettled_7, unsettled_10, str(after), flag, str(s.v), str(cold_seven), str(cold.p)]
	return H.result("water_on_mercury_is_a_fixed_point", ok, msg)


static func _test_mercury_under_a_quarter_film() -> Dictionary:
	## Mercury under a film of water (settling amendment 1, 5.7: S22 with
	## S24, the mercury's pressure rising with the film over it). A FLUID
	## cell of mercury on the floor (_film_column, cell 7), the divergence
	## laid by hand as jacobi_pressing_air_side derives it, -3276. (a)
	## Under nothing (an empty AIR cell): the AIR side at 0 with the
	## mercury's own weight, terms [1, 4854, 0], p = 3276 * 65_536 / 4854 =
	## 214_695_936 / 4854 = 44_230 (.72). (b) Under an AIR cell holding a
	## quarter of a cell of water at rest (its inv_rho water's, 65_536):
	## p_air = 1638, the face still at the mercury's 4854: terms [1, 4854,
	## 4854 * 1638 = 7_950_852], p = (7_950_852 + 214_695_936) / 4854 =
	## 222_646_788 / 4854 = 45_868 (.72): the film's 1638 over (a). Each is
	## a fixed point: 40 more sweeps change nothing. Stage 9 on the surface
	## face v 7 at the gravity quantum, in both: it loses ((p - p_air) =
	## 44_230) * 4854 / 65_536 = 214_692_420 / 65_536 = 3275 and reads 1.
	## Under a FLUID cell of water the mercury reads the water's 3276 more
	## than (a), 47_506 (water_on_mercury_is_a_fixed_point): the three rise
	## with the film, where as built the film pressed nothing: (b) read
	## (a)'s terms and 44_230, and past half a cell the mean took the
	## mercury to 9376 (amendment 5.7). Break: no pressure from the film
	## (as built), or the film's own inv_rho for the face's weight ((b)'s
	## terms [1, 65_536, 107_347_968] and p 1638 + 3276 = 4914).
	var got: Array = []
	for rest: int in [0, QUARTER]:
		var s := _film_column(rest, WATER_INV if rest > 0 else 0, MERCURY_INV)
		s.div[7] = -G
		s.v[7] = G
		var terms := LiqJacobi.terms(s, s.p, 1, 2)
		LiqJacobi.run(s, 1)
		var one := s.p[7]
		LiqJacobi.run(s, SWEEPS)
		LiqGradient.run(s)
		got.append([s.p_air[4], terms, one, s.p, s.v])
	var expected: Array = [
		[0, PackedInt64Array([1, 4854, 0]), 44_230, L.sparse(12, {7: 44_230}), L.sparse(15, {7: 1})],
		[1638, PackedInt64Array([1, 4854, 7_950_852]), 45_868, L.sparse(12, {7: 45_868}), L.sparse(15, {7: 1})],
	]
	var ok := got == expected and 4854 * 1638 == 7_950_852 and G * SCALE == 214_695_936
	var msg := "expected [p_air of the cell above, the mercury cell's terms, its p after one sweep, p after 40 more, v after stage 9] under nothing and under a quarter of water at rest = %s; got %s" % [
		str(expected), str(got)]
	return H.result("mercury_under_a_quarter_film", ok, msg)


static func _test_gas_cell_over_and_under_water() -> Dictionary:
	## S24 is not confined to liquids (settling amendment 1, 5.4 and risk
	## 34): a cell of gas particles is FLUID by its fill, and the face
	## between it and the FLUID cell in its column weighs the lower cell's
	## inv_rho like any other. On _stack: a full cell of steam (inv_rho
	## 109_251_950) over a cell of water: the weight is the water's 65_536,
	## the terms [1, 65_536, 4_294_967_296] and [1, 65_536, 0], the face
	## -65_536 (the liquid under the gas reads its whole weight, as it
	## does under an AIR cell). Water over steam: the weight is the steam
	## cell's 109_251_950, the terms [1, 109_251_950, 109_251_950 * 65_536
	## = 7_159_935_795_200] and [1, 109_251_950, 0], the face
	## -109_251_950: a face over a cell of gas is twice as free as the mean
	## made it. As built both ways weigh (65_536 + 109_251_950) / 2 =
	## 54_658_743. Break: the mean for a face with a gas cell on one side,
	## or the denser cell's inv_rho whichever is lower.
	var got: Array = [_stack(STEAM_INV, WATER_INV), _stack(WATER_INV, STEAM_INV)]
	var expected: Array = [_stack_expected(65_536), _stack_expected(109_251_950)]
	var ok := (got == expected and STEAM_INV == (1 << 36) / 629 and 109_251_950 * SCALE == 7_159_935_795_200
		and L.props().density_q[H.STEAM] == 629)
	var msg := "expected [the upper cell's terms, the lower cell's, v after stage 9, the u sum] for steam over water and for water over steam = %s; got %s" % [
		str(expected), str(got)]
	return H.result("gas_cell_over_and_under_water", ok, msg)
