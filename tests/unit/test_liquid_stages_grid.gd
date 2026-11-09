class_name TestLiquidStagesGrid
extends RefCounted
## Unit tests for the twin's grid stages 4 to 7 (liquids design 2026-11-02,
## 6.1 stages 4, 5, 6, 7 and 12): the wall zero, the saved faces for the
## FLIP delta, gravity on the grid and the divergence with its density
## correction. Each test types the cells by hand, as stage 3 would without
## its sums (the obstacle ring TYPE_WALL, the FLUID cells named, the rest
## TYPE_AIR), and sets the faces and fills it needs, so a stage is
## exercised on its own inputs; every expected value is an integer derived
## by hand in its test's comment (exact T1), on grids of a few cells
## (design 9).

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
		_test_divergence_density_correction(),
		_test_divergence_closes_interior_hole(),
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
	## FRAC_ONE, the target, so the correction adds nothing (a hand-typed
	## FLUID cell left at fill 0 under the ring would be pulled at 32_768
	## since ruling R26: divergence_closes_interior_hole). Break: swap the
	## sign of the v terms (cell 8 would read -5), or drop the type test
	## (cell 6 in (b) would read 1000).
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


static func _test_divergence_density_correction() -> Dictionary:
	## Stage 7's density correction (design 6.1 stage 7, section 5): a
	## FLUID cell whose fill_all is above FRAC_ONE has ((fill_all -
	## FRAC_ONE) * DENSITY_STIFFNESS_Q) >> 20 taken from its divergence,
	## the excess fed back at DENSITY_STIFFNESS_Q / FRAC_ONE = 2^15 / 2^20
	## = 1 / 32 per substep, so the pressure solve reads a crowded cell as
	## one with inflow and pushes it apart; the operands are non-negative,
	## so the shift is a floor (B5). A 3x3 state, its one interior cell
	## (1, 1) = 4 FLUID with every face 0 and its fill_all set by hand in
	## turn. Nine particles of SPAWN_AMOUNT_Q, 9 * 131_072 = 1_179_648, an
	## excess of 131_072 = 2^17, give -((2^17 * 2^15) >> 20) = -(2^32 >>
	## 20) = -2^12 = -4096; FRAC_ONE exactly, 1_048_576, gives 0 (no
	## correction at the target); FRAC_ONE + 1 gives -(32_768 >> 20) = 0 (an
	## excess under 32 quanta floors away) and FRAC_ONE + 32 gives -((32 *
	## 32_768) >> 20) = -(2^20 >> 20) = -1, the first quantum; sixteen
	## particles, 2_097_152, an excess of 2^20, give -(2^35 >> 20) =
	## -32_768; half a cell, 524_288, gives +16_384 since ruling R26 of
	## 2026-11-09 (the cell sits under the ring, an interior cell by the
	## ruling, and its deficit 2^19 is pulled: ((2^19 * 2^15) >> 20) = 2^14;
	## before R26 nothing below the target corrected, and a free-surface
	## cell still reads 0: divergence_closes_interior_hole).
	## With the nine-particle fill and the cell's right face u_index(2, 1)
	## = 1 * 4 + 2 = 6 at 1000, the cell reads 1000 - 4096 = -3096, the
	## correction taken from the face divergence, not put in its place. A
	## wall cell with the nine-particle fill, (0, 0) = 0, reads 0 (not
	## FLUID), and the div sum over the grid is then -3096, cell 4 alone.
	## Break: add the correction instead of subtracting it (4096), apply it
	## at fill_all >= FRAC_ONE (the same values here, since the excess 0
	## corrects by 0; the sign of the test is the > of the brief), or shift
	## before multiplying ((131_072 >> 20) * 32_768 = 0).
	var s := L.typed_state(3, 3)
	s.type[4] = FLUID
	var fills: Array[int] = [1_179_648, FRAC_ONE, FRAC_ONE + 1, FRAC_ONE + 32, 2_097_152, 524_288]
	var got: Array[int] = []
	for fill in fills:
		s.fill_all[4] = fill
		LiqDivergence.run(s)
		got.append(s.div[4])
	s.fill_all[4] = 1_179_648
	s.u[6] = 1000
	LiqDivergence.run(s)
	got.append(s.div[4])
	s.fill_all[0] = 1_179_648
	LiqDivergence.run(s)
	got.append(s.div[0])
	got.append(L.sum_of(s.div))
	var expected: Array[int] = [-4096, 0, 0, -1, -32_768, 16_384, -3096, 0, -3096]
	var ok := got == expected
	var msg := "expected [div at fills 1_179_648, FRAC_ONE, FRAC_ONE + 1, FRAC_ONE + 32, 2_097_152, 524_288; with the right face at 1000; the wall cell's; the div sum] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("divergence_density_correction", ok, msg)


static func _test_divergence_closes_interior_hole() -> Dictionary:
	## The correction's other side (ruling R26 of 2026-11-09; design 6.1
	## stage 7, 6.3): a FLUID cell that is not at a free surface, meaning
	## the cell directly above it is an obstacle or off the grid, or holds
	## liquid and sediment at or above CellWorld.LIQ_MIN_Q (fill_liquid
	## read, so a gas pocket above counts as open), with fill_all under
	## FRAC_ONE adds ((FRAC_ONE - fill_all) * DENSITY_STIFFNESS_Q) >> 20 to
	## its divergence: the deficit reads as outflow, so the solve lowers
	## its pressure and draws fluid in, closing the hole; a free-surface
	## cell is never pulled on, the over-full push stays as it is, and a
	## cell at the target reads 0 either way. A 5x5 state (cells y * 5 +
	## x, u_index(x, y) = y * 6 + x), every face 0, the ring cell (2, 0) =
	## 2 opened by hand (obstacle 0, FLUID), the fills set by hand: 2 at
	## 917_504 (seven particles) under the grid's top edge, open sky; (1, 1)
	## = 6 at 917_504 under the ring cell (1, 0); (2, 1) = 7 and (1, 2) = 11
	## full liquid cells (fill_all and fill_liquid FRAC_ONE); (2, 2) = 12 at
	## 917_504 under the full cell 7; (3, 2) = 13 at 917_504 of gas (fill_all
	## 917_504, fill_liquid 0) under the empty AIR cell (3, 1); (1, 3) = 16
	## at 1_179_648 (nine particles) under the full cell 11; (3, 3) = 18 at
	## 917_504 under the gas pocket 13. The deficit 131_072 = 2^17 gives
	## ((2^17 * 2^15) >> 20) = 2^12 = 4096, so div is +4096 at 6 (an
	## obstacle above) and 12 (liquid above), 0 at 2 (the grid's top edge is
	## open sky for every rule, ruling R28 of 2026-11-09, as it is for the
	## bubble's conversion of R19: a FLUID cell in row 0 is at a free
	## surface), 0 at 7 and
	## 11 (at the target), 0 at 13 (a surface cell under open air, its own
	## deficit never pulled on), -4096 at 16 (the excess 2^17 pushed as
	## before) and 0 at 18 (a gas pocket above is a free surface: its
	## fill_liquid 0 is under LIQ_MIN_Q whatever its fill_all), every other
	## cell 0. The threshold is inclusive: with fill_liquid[7] at exactly
	## LIQ_MIN_Q = 131_072, cell 12 still reads 4096; at LIQ_MIN_Q - 1 it
	## reads 0 (a film thinner than an eighth above does not seal it). The
	## pull is added to the face outflow: with fill_liquid[7] FRAC_ONE again
	## and cell 12's right face u_index(3, 2) = 15 at 1000, cell 12 reads
	## 1000 + 4096 = 5096 and cell 13, whose left face it is, -1000 + 0 (a
	## surface cell takes the face term alone). Break: subtract the deficit
	## term instead of adding it (12 reads -4096 and the hole is pushed
	## open), pull on every under-full FLUID cell (13 and 18 read 4096),
	## read fill_all of the cell above instead of fill_liquid (18 reads
	## 4096: the gas pocket would count as liquid), test the threshold with
	## > (fill_liquid at LIQ_MIN_Q reads 0), drop the obstacle clause (6
	## reads 0: the ring's fill_liquid is 0), or treat the top edge as a
	## wall (cell 2 reads 4096, the clause before R28).
	var s := L.typed_state(5, 5)
	s.obstacle[2] = 0
	for cell: int in [2, 6, 7, 11, 12, 13, 16, 18]:
		s.type[cell] = FLUID
	for cell: int in [2, 6, 12, 18]:
		s.fill_all[cell] = 917_504
		s.fill_liquid[cell] = 917_504
	for cell: int in [7, 11]:
		s.fill_all[cell] = FRAC_ONE
		s.fill_liquid[cell] = FRAC_ONE
	s.fill_all[13] = 917_504
	s.fill_liquid[13] = 0
	s.fill_all[16] = 1_179_648
	s.fill_liquid[16] = 1_179_648
	LiqDivergence.run(s)
	var base := s.div.duplicate()
	var expected_base := L.sparse(25, {6: 4096, 12: 4096, 16: -4096})
	var got: Array[int] = []
	s.fill_liquid[7] = CellWorld.LIQ_MIN_Q
	LiqDivergence.run(s)
	got.append(s.div[12])
	s.fill_liquid[7] = CellWorld.LIQ_MIN_Q - 1
	LiqDivergence.run(s)
	got.append(s.div[12])
	s.fill_liquid[7] = FRAC_ONE
	s.u[15] = 1000
	LiqDivergence.run(s)
	got.append_array([s.div[12], s.div[13]])
	var expected: Array[int] = [4096, 0, 5096, -1000]
	var ok := base == expected_base and got == expected
	var msg := "expected div %s, then [cell 12 with fill_liquid LIQ_MIN_Q above, with LIQ_MIN_Q - 1 above; cells 12 and 13 with the face between them at 1000] = %s; got %s and %s" % [
		str(expected_base), str(expected), str(base), str(got)]
	return H.result("divergence_closes_interior_hole", ok, msg)
