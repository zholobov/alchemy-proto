class_name TestLiquidStagesGrid
extends RefCounted
## Unit tests for the twin's grid stages 4 to 7 (liquids design 2026-11-02,
## 6.1 stages 4, 5, 6, 7 and 12; settling design 2026-11-23, 6.1): the
## wall zero, the saved faces for the FLIP delta, gravity on the grid and
## the divergence, which is the faces' outflow alone since the settling
## plan's Task 14 removed its density correction (the tests of that
## correction's push and pull, divergence_density_correction and
## divergence_closes_interior_hole, went with the law). Each test types
## the cells by hand, as stage 3 would without its sums (the obstacle
## ring TYPE_WALL, the FLUID cells named, the rest TYPE_AIR), and sets
## the faces and fills it needs, so a stage is exercised on its own
## inputs; every expected value is an integer derived by hand in its
## test's comment (exact T1), on grids of a few cells (design 9).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const FLUID := LiquidConstants.TYPE_FLUID
const FRAC_ONE := FixedMath.FRAC_ONE


static func run_tests() -> Array:
	return [
		_test_wall_zero_faces(),
		_test_save_vel_copies(),
		_test_gravity_quantum(),
		_test_divergence_signs(),
		_test_divergence_is_the_outflow_alone(),
	]


static func _fill_faces(s: LiquidState) -> void:
	## Every u face set to 1 + its index and every v face likewise, so a
	## kept face is told from a zeroed one and from every other face.
	for f in range(s.u.size()):
		s.u[f] = 1 + f
	for f in range(s.v.size()):
		s.v[f] = 1 + f


static func _test_wall_zero_faces() -> Dictionary:
	## Stage 4's rule, run again as stage 12 (design 6.1): a face is kept
	## when at least one of its two cells is TYPE_FLUID and neither is
	## TYPE_WALL, and zeroed otherwise; a face on the grid's border has one
	## cell, and its missing side counts as a wall. (a) A 6x5 state, the
	## 4x3 interior inside the wall ring, every face set to 1 + its index
	## (35 u faces, 36 v), one FLUID cell at the interior's (1, 1), grid
	## cell (2, 2) = 2 * 6 + 2 = 14. Its four faces are the only ones with
	## a FLUID side: u_index(2, 2) = 2 * 7 + 2 = 16 (its left, the AIR
	## (1, 2) beyond), u_index(3, 2) = 17 (its right, the AIR (3, 2)),
	## v_index(2, 2) = 2 * 6 + 2 = 14 (its top, the AIR (2, 1)) and
	## v_index(2, 3) = 20 (its bottom, the AIR (2, 3)); they keep 17, 18,
	## 15 and 21, and every other face is zeroed: a face between two AIR
	## cells (u_index(4, 2) = 18, between (3, 2) and (4, 2)), one against
	## the ring (u_index(1, 2) = 15, between the wall (0, 2) and the AIR
	## (1, 2)) and the border's (u_index(0, 2) = 14 and u_index(6, 2) =
	## 20, v_index(2, 0) = 2 and v_index(2, 5) = 32, each with one cell).
	## (b) The same grid with FLUID at (1, 1) = 7, (2, 1) = 8, (4, 3) = 3 *
	## 6 + 4 = 22 and, typed by hand though it lies on the ring, (0, 1) =
	## 6, so that a border face has a FLUID cell (stage 4 reads the types
	## alone); the faces filled the same way. Kept: u_index(1, 1) = 8 and
	## u_index(2, 1) = 9 between FLUID cells (9, 10), u_index(3, 1) = 10
	## between (2, 1) FLUID and (3, 1) AIR (11), u_index(4, 3) = 3 * 7 + 4
	## = 25 between (3, 3) AIR and (4, 3) FLUID (26), v_index(1, 2) = 13
	## below (1, 1) with the AIR (1, 2) under it (14), v_index(2, 2) = 14
	## below (2, 1) (15) and v_index(4, 3) = 3 * 6 + 4 = 22 above (4, 3)
	## with the AIR (4, 2) over it (23). Zeroed even with a FLUID side: the
	## border face u_index(0, 1) = 7, left of (0, 1), whose missing side
	## counts as a wall; and the faces against the ring, u_index(5, 3) = 26
	## (the wall (5, 3) right of (4, 3)), v_index(0, 1) = 6 and v_index(0,
	## 2) = 12 (the walls above and below (0, 1)), v_index(1, 1) = 7 and
	## v_index(2, 1) = 8 (the wall row above (1, 1) and (2, 1)) and
	## v_index(4, 4) = 4 * 6 + 4 = 28 (the wall row below (4, 3)). Break:
	## keep every face with a FLUID side whatever its other side (the float
	## shader fluid_wall_zero.glsl's rule, which leaves u 7 and 26 and v 6,
	## 7, 8, 12 and 28 standing in (b)), count a border face's missing side
	## as open (u 7 would keep 8), or test one side only (u 17 and v 20 in
	## (a) would be zeroed).
	var a := L.typed_state(6, 5)
	a.type[14] = FLUID
	_fill_faces(a)
	LiqWallZero.run(a)
	var expected_u_a := L.sparse(35, {16: 17, 17: 18})
	var expected_v_a := L.sparse(36, {14: 15, 20: 21})
	var b := L.typed_state(6, 5)
	b.type[6] = FLUID
	b.type[7] = FLUID
	b.type[8] = FLUID
	b.type[22] = FLUID
	_fill_faces(b)
	LiqWallZero.run(b)
	var expected_u_b := L.sparse(35, {8: 9, 9: 10, 10: 11, 25: 26})
	var expected_v_b := L.sparse(36, {13: 14, 14: 15, 22: 23})
	var ok := (a.u == expected_u_a and a.v == expected_v_a
		and b.u == expected_u_b and b.v == expected_v_b)
	var msg := "expected (a) u kept at 16, 17 as [17, 18] and v at 14, 20 as [15, 21], every other face 0; (b) u kept at 8, 9, 10, 25 as [9, 10, 11, 26] and v at 13, 14, 22 as [14, 15, 23], every other face 0; got (a) u %s v %s, (b) u %s v %s" % [
		str(a.u), str(a.v), str(b.u), str(b.v)]
	return H.result("wall_zero_faces", ok, msg)


static func _test_save_vel_copies() -> Dictionary:
	## Stage 5 (design 6.1 stage 5): u_old and v_old become copies of u
	## and v, element by element, the faces stage 13's FLIP delta
	## subtracts from the projected ones. A 4x4 state has 20 u faces and
	## 20 v faces; every u face is set to 1 + its index (1 to 20), every v
	## face to -(1 + its index) (-1 to -20), and u_old[3] and v_old[3] are
	## dirtied to 999 first. After the run u_old equals u and v_old equals
	## v entry for entry: u_old[3] is 4, v_old[3] is -4 (a negative value
	## copies unchanged), the sums 20 * 21 / 2 = 210 and -210. The copy is
	## no alias: u[5] set to 777 after the run leaves u_old[5] at 6, and a
	## second run brings it to 777 (the save overwrites; it does not
	## accumulate). Break: assign the array (a PackedInt32Array is passed
	## by reference in Godot 4, so u_old would follow every later write to
	## u and read 777 before the second run), or copy u into v_old.
	var s := L.state(4, 4)
	for f in range(s.u.size()):
		s.u[f] = 1 + f
	for f in range(s.v.size()):
		s.v[f] = -(1 + f)
	s.u_old[3] = 999
	s.v_old[3] = 999
	LiqSaveVel.run(s)
	var u_copied := s.u_old == s.u
	var v_copied := s.v_old == s.v
	var first: Array[int] = [s.u_old[3], s.v_old[3], L.sum_of(s.u_old), L.sum_of(s.v_old)]
	var expected_first: Array[int] = [4, -4, 210, -210]
	s.u[5] = 777
	var before_second := s.u_old[5]
	LiqSaveVel.run(s)
	var after_second := s.u_old[5]
	var ok := (u_copied and v_copied and first == expected_first
		and before_second == 6 and after_second == 777)
	var msg := "expected u_old == u and v_old == v with [u_old[3], v_old[3], the u_old sum, the v_old sum] = %s, u_old[5] 6 after u[5] := 777 and 777 after a second run; got copied %s and %s, %s, %d and %d" % [
		str(expected_first), str(u_copied), str(v_copied), str(first), before_second, after_second]
	return H.result("save_vel_copies", ok, msg)


static func _test_gravity_quantum() -> Dictionary:
	## Stage 6 (design 6.1 stage 6; design 4's rate as an integer
	## rational, exact R4): every v face with a FLUID side and no wall side
	## gains GRAVITY_SUBSTEP_Q = 3276 per substep, (60 * 65_536) / (10 * 10
	## * 12) floored (test_liquid_constants pins the quantum). A 5x5 state,
	## the 3x3 interior inside the ring, FLUID at (2, 2) = 2 * 5 + 2 = 12
	## and at (3, 1) = 8, AIR elsewhere inside. Cell (2, 2)'s two v faces,
	## v_index(2, 2) = 2 * 5 + 2 = 12 (above it, the AIR (2, 1) beyond)
	## and v_index(2, 3) = 17 (below it, the AIR (2, 3)), each gain 3276;
	## the second starts at -100 and reads 3176, the quantum added to what
	## the face holds. The AIR cell (1, 2)'s faces, v_index(1, 2) = 11 and
	## v_index(1, 3) = 16, each between two AIR cells, gain nothing. Cell
	## (3, 1)'s top face v_index(3, 1) = 8 (the face, not the cell, which
	## has the same number) lies against the wall row's (3, 0) and gains
	## nothing despite its FLUID side; its bottom face v_index(3, 2) = 13,
	## with the AIR (3, 2) under it, gains 3276. So the v sum after one run
	## is 3 * 3276 - 100 = 9728, and the u faces, which gravity never
	## touches, sum to 0. After 12 runs, a tick's substeps, v_index(2, 2)
	## holds 12 * 3276 = 39_312, v_index(2, 3) -100 + 39_312 = 39_212 and
	## the v sum 3 * 39_312 - 100 = 117_836. Break: add gravity to a face
	## with a wall side (face 8 would gain), set the face to the quantum
	## instead of adding it (face 17 would read 3276), or add it to u.
	var s := L.typed_state(5, 5)
	s.type[12] = FLUID
	s.type[8] = FLUID
	s.v[17] = -100
	LiqGravity.run(s)
	var once: Array[int] = [s.v[12], s.v[17], s.v[11], s.v[16], s.v[8], s.v[13], L.sum_of(s.v), L.sum_of(s.u)]
	var expected_once: Array[int] = [3276, 3176, 0, 0, 0, 3276, 9728, 0]
	for _k in range(11):
		LiqGravity.run(s)
	var twelve: Array[int] = [s.v[12], s.v[17], L.sum_of(s.v), L.sum_of(s.u)]
	var expected_twelve: Array[int] = [39_312, 39_212, 117_836, 0]
	var ok := once == expected_once and twelve == expected_twelve
	var msg := "expected after one run [v 12, v 17, v 11, v 16, v 8, v 13, the v sum, the u sum] = %s and after twelve [v 12, v 17, the v sum, the u sum] = %s; got %s and %s" % [
		str(expected_once), str(expected_twelve), str(once), str(twelve)]
	return H.result("gravity_quantum", ok, msg)


static func _test_divergence_signs() -> Dictionary:
	## Stage 7's divergence (design 6.1 stage 7), the outflow of a FLUID
	## cell: div = u[right] - u[left] + v[below] - v[above], u positive
	## rightward and v positive downward; 0 for an AIR or a WALL cell. (a)
	## A 5x3 state, the 1x3 interior row (1, 1), (2, 1), (3, 1) = cells 6,
	## 7, 8, all FLUID, with the face between the row's first two cells,
	## u_index(2, 1) = 1 * 6 + 2 = 8, at 1000 and every other face 0: cell
	## 6 reads 1000 - 0 + 0 - 0 = 1000 (an outflow through its right face),
	## cell 7 reads 0 - 1000 = -1000 (the same face is its left one, an
	## inflow), cell 8 reads 0, and the ring's twelve wall cells read 0, so
	## div is [0 x 6, 1000, -1000, 0, 0 x 6] over the 15 cells. (b) The
	## same row with cell 6 typed AIR, the face at 1000 again, and cell 8's
	## two v faces set, v_index(3, 1) = 1 * 5 + 3 = 8 (above it) at 2 and
	## v_index(3, 2) = 13 (below it) at 7: cell 6 reads 0 whatever its
	## faces hold (not FLUID), cell 7 still -1000 (a FLUID cell reads a
	## face it shares with an AIR cell), cell 8 reads 0 - 0 + 7 - 2 = 5 (a
	## downward velocity on the face below is an outflow, on the face
	## above an inflow), every other cell 0. The FLUID cells hold fill_all
	## FRAC_ONE; the stage reads no fill (divergence_is_the_outflow_alone
	## holds that at other fills). Break: swap the sign of the v terms
	## (cell 8 would read -5), or drop the type test (cell 6 in (b) would
	## read 1000).
	var a := L.typed_state(5, 3)
	for cell: int in [6, 7, 8]:
		a.type[cell] = FLUID
		a.fill_all[cell] = FRAC_ONE
	a.u[8] = 1000
	LiqDivergence.run(a)
	var expected_a := L.sparse(15, {6: 1000, 7: -1000})
	var b := L.typed_state(5, 3)
	for cell: int in [7, 8]:
		b.type[cell] = FLUID
		b.fill_all[cell] = FRAC_ONE
	b.u[8] = 1000
	b.v[8] = 2
	b.v[13] = 7
	LiqDivergence.run(b)
	var expected_b := L.sparse(15, {7: -1000, 8: 5})
	var ok := a.div == expected_a and b.div == expected_b
	var msg := "expected (a) div %s and (b) div %s; got %s and %s" % [
		str(expected_a), str(expected_b), str(a.div), str(b.div)]
	return H.result("divergence_signs", ok, msg)


static func _test_divergence_is_the_outflow_alone() -> Dictionary:
	## Stage 7 is the divergence alone (settling design 2026-11-23, 6.1:
	## "Stage 7's density correction is removed, on both sides of the
	## target"): a FLUID cell's div is its outflow through its four faces
	## whatever its fill, so over-fill no longer enters the pressure (what
	## a crowded cell does about it is the settle stage's compression
	## term, S6) and no hole is pulled closed by the solve. A 3x3 state,
	## its one interior cell (1, 1) = 4 FLUID under the ring, every face
	## 0, its fill_all set by hand in turn: nine particles of
	## SPAWN_AMOUNT_Q, 1_179_648, over the target by an eighth (the
	## correction read -4096 there); sixteen, 2_097_152, a cell over
	## (-32_768); FRAC_ONE exactly; and half a cell, 524_288, an
	## under-full interior cell under an obstacle (the pull of ruling R26
	## read +16_384). Each reads 0: no face moves, so nothing flows out.
	## Then the over-full fill again with the cell's right face
	## u_index(2, 1) = 1 * 4 + 2 = 6 at 1000: the cell reads 1000, the
	## outflow and nothing beside it; and with its left face u_index(1,
	## 1) = 5 at 300 as well, 1000 - 300 = 700. Break: keep either side of
	## the correction (the first four read -4096, -32_768, 0 and 16_384,
	## the last two -3096 and -3396), or keep it for the over-full side
	## alone (the fourth reads 0 and the others as before).
	var s := L.typed_state(3, 3)
	s.type[4] = FLUID
	var fills: Array[int] = [1_179_648, 2_097_152, FRAC_ONE, 524_288]
	var got: Array[int] = []
	for fill in fills:
		s.fill_all[4] = fill
		s.fill_liquid[4] = fill
		LiqDivergence.run(s)
		got.append(s.div[4])
	s.fill_all[4] = 1_179_648
	s.fill_liquid[4] = 1_179_648
	s.u[6] = 1000
	LiqDivergence.run(s)
	got.append(s.div[4])
	s.u[5] = 300
	LiqDivergence.run(s)
	got.append(s.div[4])
	var expected: Array[int] = [0, 0, 0, 0, 1000, 700]
	var ok := got == expected
	var msg := "expected [div of the one FLUID cell at fills 1_179_648, 2_097_152, FRAC_ONE and 524_288 with every face 0; at 1_179_648 with its right face at 1000; with its left face at 300 as well] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("divergence_is_the_outflow_alone", ok, msg)
