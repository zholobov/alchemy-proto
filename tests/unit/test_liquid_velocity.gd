class_name TestLiquidVelocity
extends RefCounted
## Unit tests for the twin's velocity stages 10 and 11 (liquids design
## 2026-11-02, 6.1 stages 10, 11 and 12, 6.5): the extrapolation of the
## face field into the air beside the fluid and the viscosity's diffusion
## of it; the wall zero that follows as stage 12 is LiqWallZero again,
## pinned in test_liquid_stages_grid.gd. Each test types the cells by
## hand, as stage 3 would without its sums (the obstacle ring TYPE_WALL,
## the FLUID cells named, the rest TYPE_AIR), and sets the faces and the
## per-cell viscosity sums it needs (or builds the sums from particles
## through stages 1 to 3), so a stage is exercised on its own inputs;
## every expected value is an integer derived by hand in its test's
## comment (exact T1), on grids of a few cells (design 9). And for stage
## 13's blend where the field itself is at rest (the settling design's
## amendment 1 of 2026-12-14, 5.2's S20: the g2p_still_field tests); the
## blend, the rest rule and the cap as such are test_liquid_particles.gd's.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const FLUID := LiquidConstants.TYPE_FLUID
const FRAC_ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
## Water's viscosity_q, 300_000 ppm, and mercury's, 150_000 ppm, the
## fixture's (CellTestHelpers.make_props).
const WATER_VISC := 314_572
const MERCURY_VISC := 157_286


static func run_tests() -> Array:
	return [
		_test_extrapolate_mean_of_valid(),
		_test_viscosity_laplacian_quanta(),
		_test_viscosity_amount_weighted(),
		_test_viscosity_weight_sum_range(),
		_test_g2p_still_field_drops_the_flip_term(),
		_test_g2p_still_field_edges(),
		_test_g2p_rest_rule_follows_the_still_field(),
		_test_g2p_still_field_in_fluid_and_carried(),
	]


static func _liquid(s: LiquidState, c: int, visc_q: int, amount: int) -> void:
	## Cell c holding amount of a liquid of viscosity visc_q, as stage 2
	## sums it: cell_visc the two words of amount * visc_q and cell_visc_w
	## the amount.
	var words := LiquidMath.from_i64(amount * visc_q)
	s.cell_visc_hi[c] = words[0]
	s.cell_visc_lo[c] = words[1]
	s.cell_visc_w[c] = amount


static func _test_extrapolate_mean_of_valid() -> Dictionary:
	## Stage 10 (design 6.1 stage 10): two passes; in a pass, a face that
	## stage 4 does not keep and that has no wall side (both its cells
	## TYPE_AIR) takes div_oriented(sum, n) over its n valid neighbour
	## faces of the same orientation (left, right, above, below in the
	## face lattice; a neighbour off the grid is ignored) when n > 0; valid
	## at the first pass means kept, a face filled in the first pass is
	## valid for the second, and a pass reads the faces as they were at its
	## start. A kept face and a wall-sided face are never written. (a) A
	## 5x7 state (the 3x5 interior inside the ring; u_index(x, y) = y * 6
	## + x, 42 u faces, 40 v), FLUID at (1, 1) = 6 and (1, 3) = 16. The
	## kept u faces: u(2, 1) = 8 (the FLUID (1, 1) and the AIR (2, 1)) at
	## 100 and u(2, 3) = 20 (the FLUID (1, 3) and the AIR (2, 3)) at -31;
	## the wall-sided u(1, 2) = 13 (the wall (0, 2) and the AIR (1, 2))
	## holds a stale 777. The candidates, both cells AIR: u(3, 1) = 9,
	## u(2, 2) = 14, u(3, 2) = 15, u(3, 3) = 21, u(2, 4) = 26, u(3, 4) =
	## 27, u(2, 5) = 32 and u(3, 5) = 33 (u(1, y) and u(4, y) are
	## wall-sided, the faces of rows 0 and 6 lie between wall cells). Pass
	## 1, the valid faces 8 and 20: 14 has the valid 8 (100) above and 20
	## (-31) below, and beside it the invalid 13 (777, excluded) and 15:
	## div_oriented(69, 2) = 34; 9 has the valid 8 alone (its others: 10
	## wall-sided, 3 between wall cells, 15 a candidate): 100 / 1 = 100; 21
	## has 20 alone: -31; 26 has 20 alone: -31; 15 (its neighbours 14, 9
	## and 21 candidates, 16 wall-sided), 27 (26, 21, 33, 28), 32 (26, 33,
	## 31, 38) and 33 (32, 27, 34, 39) have no valid neighbour and wait.
	## Pass 2, with 9, 14, 21 and 26 valid: 15 = (34 + 100 - 31) / 3 = 103
	## / 3 = 34; 27 = (-31 - 31) / 2 = -31 (26 and 21); 32 = -31 (26
	## alone); 33's neighbours 32 and 27 are filled in this pass and not
	## yet valid, so 33 stays 0: three steps from a kept face, which a
	## third pass would reach (-31). u is then {8: 100, 9: 100, 13: 777,
	## 14: 34, 15: 34, 20: -31, 21: -31, 26: -31, 27: -31, 32: -31}, every
	## other face 0, and v stays all 0 (every v face is wall-sided, or a
	## candidate whose valid neighbours hold 0). (b) The same scene negated
	## (8 at -100, 20 at 31, 13 at 777 again): 14 = div_oriented(-69, 2) =
	## -34 (a floor would give -35) and 15 = (-34 - 100 + 31) / 3 = -103 /
	## 3 = -34 (from a floored -35 the sum -104 would floor to -35 again),
	## the rest negated likewise. (c) The transpose on a 7x5 state
	## (v_index(x, y) = y * 7 + x, 42 v faces, 40 u), FLUID at (1, 1) = 8
	## and (3, 1) = 10: the kept v(1, 2) = 15 at 100 and v(3, 2) = 17 at
	## -31, the wall-sided v(2, 1) = 9 (the wall (2, 0) over the AIR (2,
	## 1)) at a stale 777; pass 1: v(2, 2) = 16 = 34 (15 and 17; 9
	## excluded, v(2, 3) = 23 a candidate), v(1, 3) = 22 = 100, v(3, 3) =
	## 24 = -31, v(4, 2) = 18 = -31; pass 2: 23 = (100 - 31 + 34) / 3 =
	## 34, v(4, 3) = 25 = (-31 - 31) / 2 = -31, v(5, 2) = 19 = -31 (18
	## alone), v(5, 3) = 26 stays 0; u stays all 0. Break: count a
	## wall-sided face as valid (14 would read (69 + 777) / 3 = 282), read
	## the faces in place (15 could fill in pass 1 from 14's fresh 34),
	## floor the mean ((b)'s -35), run one pass (15, 27 and 32 stay 0) or
	## three (33 reads -31), or write a wall-sided face (13 loses 777).
	var a := L.typed_state(5, 7)
	a.type[6] = FLUID
	a.type[16] = FLUID
	a.u[8] = 100
	a.u[20] = -31
	a.u[13] = 777
	LiqExtrapolate.run(a)
	var expected_a := L.sparse(42, {8: 100, 9: 100, 13: 777, 14: 34, 15: 34, 20: -31, 21: -31, 26: -31, 27: -31, 32: -31})
	var b := L.typed_state(5, 7)
	b.type[6] = FLUID
	b.type[16] = FLUID
	b.u[8] = -100
	b.u[20] = 31
	b.u[13] = 777
	LiqExtrapolate.run(b)
	var expected_b := L.sparse(42, {8: -100, 9: -100, 13: 777, 14: -34, 15: -34, 20: 31, 21: 31, 26: 31, 27: 31, 32: 31})
	var c := L.typed_state(7, 5)
	c.type[8] = FLUID
	c.type[10] = FLUID
	c.v[15] = 100
	c.v[17] = -31
	c.v[9] = 777
	LiqExtrapolate.run(c)
	var expected_c := L.sparse(42, {9: 777, 15: 100, 16: 34, 17: -31, 18: -31, 19: -31, 22: 100, 23: 34, 24: -31, 25: -31})
	var none := L.sparse(40, {})
	var ok := (a.u == expected_a and a.v == none and b.u == expected_b and b.v == none
		and c.v == expected_c and c.u == none)
	var msg := "expected (a) u %s with v all 0, (b) u %s with v all 0, (c) v %s with u all 0; got (a) u %s v %s, (b) u %s v %s, (c) v %s u %s" % [
		str(expected_a), str(expected_b), str(expected_c), str(a.u), str(a.v), str(b.u), str(b.v), str(c.v), str(c.u)]
	return H.result("extrapolate_mean_of_valid", ok, msg)


static func _test_viscosity_laplacian_quanta() -> Dictionary:
	## Stage 11 (design 6.1 stage 11, 6.5; ruling R15 of 2026-11-02): every
	## face stage 4 keeps gains div_oriented(visc_face * laplacian,
	## VISC_RATE_DEN * FRAC_ONE), visc_face the amount-weighted viscosity
	## of its two cells (viscosity_amount_weighted) and laplacian = left +
	## right + above + below - 4 * face over the neighbour faces of the
	## same orientation as they were when the stage began (a neighbour off
	## the grid 0); the denominator 12 * 2^20 = 12_582_912 (the float
	## solver's 10 per second over 120 substeps per second). (a) A 4x3
	## state (u_index(x, y) = y * 5 + x), the two interior cells (1, 1) = 5
	## and (2, 1) = 6 FLUID and full of water: cell_visc = 2^20 * 314_572 =
	## 329_852_649_472, the words (76, 3_435_134_976) (76 * 2^32 =
	## 326_417_514_496; the low word's pattern reads back as -859_832_320),
	## cell_visc_w = 2^20; the face between them u(2, 1) = 7 at 1000, the
	## only kept face (u(1, 1) = 6 and u(3, 1) = 8 are wall-sided, rows 0
	## and 2 lie on the ring, as does every v face). visc_face = (V + V) /
	## (W + W) = 659_705_298_944 / 2_097_152 = 314_572; laplacian = 0 + 0 +
	## 0 + 0 - 4000 = -4000; the product -1_258_288_000 divides by
	## orientation: 12_582_912 * 100 = 1_258_291_200 is past the magnitude
	## and 12_582_912 * 99 = 1_245_708_288 is not, so -99, and the face
	## reads 901 (a floor of the negative product would give -100 and 900).
	## (b) The order-free copy: a 5x3 state (u_index(x, y) = y * 6 + x),
	## the row (1, 1) = 6, (2, 1) = 7, (3, 1) = 8 FLUID and full of water,
	## the kept faces u(2, 1) = 8 and u(3, 1) = 9 both at 1000: 8 reads 7
	## (wall-sided, 0) + 9 (1000) + 2 + 14 (0) - 4000 = -3000, 314_572 *
	## 3000 = 943_716_000, 12_582_912 * 75 = 943_718_400 is past it, so -74
	## and 926; 9 reads 8 as it was, 1000, so -3000 and 926 too; updated in
	## place it would read 926, -3074, 314_572 * 3074 = 966_994_328, 76
	## (76.85), and 924. (c) (a) mirrored, u 7 at -1000: laplacian 4000,
	## the product 1_258_288_000, 99, and -901, the mirror of 901. (d) (a)
	## with the four wall-sided neighbours of u 7 holding stale values, u 6
	## = 100, u 8 = 200, u(2, 0) = 2 = 300 and u(2, 2) = 12 = 600 (a
	## neighbour is read as a word whatever its keeping; in the substep
	## those hold 0 or what stage 10 extrapolated): laplacian = 1200 - 4000
	## = -2800, 314_572 * 2800 = 880_801_600, 12_582_912 * 70 =
	## 880_803_840 is past it, so -69 and 931; the four are left as set.
	## (e) The v lattice and the off-grid read: a 3x4 state (v_index(x, y)
	## = y * 3 + x), the interior cells (1, 1) = 4 and (1, 2) = 7 FLUID
	## and full of water with the face between them v(1, 2) = 7 at 1000,
	## and the ring cells (0, 1) = 3 and (0, 2) = 6 typed FLUID by hand
	## with the same sums (stage 4 reads the types alone), so v(0, 2) = 6
	## is kept too: its neighbours v(-1, 2) off the grid (0), v(1, 2) = 7
	## (1000), v(0, 1) = 3 and v(0, 3) = 9 (wall-sided, 0): laplacian
	## 1000, 314_572_000, 12_582_912 * 25 = 314_572_800 is past it, so 24;
	## v 7 reads 6 as it was (0), 8 (v(2, 2), wall-sided, 0), 4 and 10
	## (0): -4000 and 901; u all 0. Break: shift the product by 20 in
	## place of the rate (the plan's 1199, a face flipped to -199), floor
	## the negative product ((a) 900 against (c) -901), update in place
	## ((b)'s 924), read the horizontal neighbours alone ((d) -3700, 92 and
	## 908), or index an off-grid neighbour ((e)'s v 6 reads out of range).
	var a := L.typed_state(4, 3)
	a.type[5] = FLUID
	a.type[6] = FLUID
	_liquid(a, 5, WATER_VISC, FRAC_ONE)
	_liquid(a, 6, WATER_VISC, FRAC_ONE)
	a.u[7] = 1000
	LiqViscosity.run(a)
	var b := L.typed_state(5, 3)
	for cell: int in [6, 7, 8]:
		b.type[cell] = FLUID
		_liquid(b, cell, WATER_VISC, FRAC_ONE)
	b.u[8] = 1000
	b.u[9] = 1000
	LiqViscosity.run(b)
	var c := L.typed_state(4, 3)
	c.type[5] = FLUID
	c.type[6] = FLUID
	_liquid(c, 5, WATER_VISC, FRAC_ONE)
	_liquid(c, 6, WATER_VISC, FRAC_ONE)
	c.u[7] = -1000
	LiqViscosity.run(c)
	var d := L.typed_state(4, 3)
	d.type[5] = FLUID
	d.type[6] = FLUID
	_liquid(d, 5, WATER_VISC, FRAC_ONE)
	_liquid(d, 6, WATER_VISC, FRAC_ONE)
	d.u[7] = 1000
	d.u[6] = 100
	d.u[8] = 200
	d.u[2] = 300
	d.u[12] = 600
	LiqViscosity.run(d)
	var e := L.typed_state(3, 4)
	for cell: int in [4, 7, 3, 6]:
		e.type[cell] = FLUID
		_liquid(e, cell, WATER_VISC, FRAC_ONE)
	e.v[7] = 1000
	LiqViscosity.run(e)
	var ok := (a.u == L.sparse(15, {7: 901}) and a.v == L.sparse(16, {})
		and b.u == L.sparse(18, {8: 926, 9: 926}) and b.v == L.sparse(20, {})
		and c.u == L.sparse(15, {7: -901}) and c.v == L.sparse(16, {})
		and d.u == L.sparse(15, {2: 300, 6: 100, 7: 931, 8: 200, 12: 600}) and d.v == L.sparse(16, {})
		and e.v == L.sparse(15, {6: 24, 7: 901}) and e.u == L.sparse(16, {}))
	var msg := "expected (a) u 7 = 901 alone, (b) u 8 = u 9 = 926 alone, (c) u 7 = -901 alone, (d) u 7 = 931 with the stale 300, 100, 200, 600 at 2, 6, 8, 12 kept, (e) v 6 = 24 and v 7 = 901 alone, the other lattice all 0 in each; got (a) u %s v %s, (b) u %s v %s, (c) u %s v %s, (d) u %s v %s, (e) v %s u %s" % [
		str(a.u), str(a.v), str(b.u), str(b.v), str(c.u), str(c.v), str(d.u), str(d.v), str(e.v), str(e.u)]
	return H.result("viscosity_laplacian_quanta", ok, msg)


static func _test_viscosity_amount_weighted() -> Dictionary:
	## The face viscosity (design 6.1 stage 11, 6.5; rulings R6 and R15 of
	## 2026-11-02): visc_face = (V_a + V_b) / (W_a + W_b) over the face's
	## two cells, V a cell's Σ amount * viscosity_q and W its Σ amount over
	## its KIND_LIQUID particles alone, the sums stage 2 writes (a bubble
	## or a sediment grain adds to neither, so it neither damps nor
	## dilutes); 0 where W_a + W_b is 0, with no division; a wall or an AIR
	## side contributes its own sums. (a) From particles: a 4x3 state, 8
	## water particles of SPAWN_AMOUNT_Q at the centre of (1, 1) = 5 and 8
	## of mercury at the centre of (2, 1) = 6, through stages 1 to 3: cell
	## 5's V = 8 * 131_072 * 314_572 = 2^20 * 314_572 = 329_852_649_472,
	## the words (76, 3_435_134_976), the low word reading back as
	## -859_832_320, W = 2^20; cell 6's V = 2^20 * 157_286 =
	## 164_926_324_736, the words (38, 1_717_567_488), W = 2^20; fill_all
	## 2^20 each, so both TYPE_FLUID; LiqViscosity.face_viscosity(s, 5, 6)
	## = 494_778_974_208 / 2_097_152 = 235_929 = (314_572 + 157_286) / 2,
	## the amounts being equal. The face between them, u(2, 1) = 7, set to
	## 1000 after stage 3 (which wrote 0 from the resting particles), with
	## neighbours 0: laplacian -4000, 235_929 * 4000 = 943_716_000,
	## 12_582_912 * 75 = 943_718_400 is past it, so -74 and 926. (b) The
	## kind rule: the same with a steam bubble (KIND_GAS, SPAWN_AMOUNT_Q)
	## in cell 5 and a sand grain (KIND_SEDIMENT, SPAWN_AMOUNT_Q) in cell
	## 6: fill_all 1_179_648 each, V and W unchanged, so 235_929 and 926
	## again; weighting by fill_all would give 494_778_974_208 / 2_359_296
	## = 209_714 (and 934), by fill_liquid (the water 2^20, the slurry
	## 1_179_648) 494_778_974_208 / 2_228_224 = 222_050 (and 930). (c) The
	## sums set by hand on a 4x3 state and read through face_viscosity:
	## full water (2^20 * 314_572, 2^20) beside an empty AIR cell (0, 0):
	## 314_572, the surface face damping at the liquid's own viscosity;
	## full mercury beside full mercury: 157_286; full water beside half
	## water (2^19 * 314_572 = 164_926_324_736, 2^19): 494_778_974_208 /
	## 1_572_864 = 314_572 (one viscosity, whatever the amounts); full
	## water beside half mercury (2^19 * 157_286 = 82_463_162_368, 2^19):
	## 412_315_811_840 / 1_572_864 = 262_143 ((2 * 314_572 + 157_286) / 3
	## = 786_430 / 3, 262_143.33 floored); a FLUID cell whose liquid
	## amount is 0 (sediment alone: V 0, W 0) beside an empty AIR cell: 0,
	## and the kept face between them, u 7 at 1000, stays 1000 when the
	## stage runs (a sediment damps nothing). Break: count a bubble or a
	## grain in W ((b) 934 or 930), divide each cell's V by its own W and
	## average the two (the half-mercury case would read (314_572 +
	## 157_286) / 2 = 235_929, not 262_143), or divide by a zero W sum.
	var a := L.state(4, 3)
	for _k in range(8):
		L.add(a, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	for _k in range(8):
		L.add(a, 2 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.MERCURY, LIQUID, SPAWN, 0)
	LiqClear.run(a)
	LiqCellLists.run(a)
	LiqP2g.run(a)
	LiqNormalise.run(a)
	LiqMass.run(a)
	LiqDensity.run(a)
	var visc_a := LiqViscosity.face_viscosity(a, 5, 6)
	a.u[7] = 1000
	LiqViscosity.run(a)
	var b := L.state(4, 3)
	for _k in range(8):
		L.add(b, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	for _k in range(8):
		L.add(b, 2 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.MERCURY, LIQUID, SPAWN, 0)
	L.add(b, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.STEAM, GAS, SPAWN, 0)
	L.add(b, 2 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.SAND, SEDIMENT, SPAWN, 0)
	LiqClear.run(b)
	LiqCellLists.run(b)
	LiqP2g.run(b)
	LiqNormalise.run(b)
	LiqMass.run(b)
	LiqDensity.run(b)
	var visc_b := LiqViscosity.face_viscosity(b, 5, 6)
	b.u[7] = 1000
	LiqViscosity.run(b)
	var t := L.typed_state(4, 3)
	_liquid(t, 5, WATER_VISC, FRAC_ONE)
	var water_air := LiqViscosity.face_viscosity(t, 5, 6)
	_liquid(t, 5, MERCURY_VISC, FRAC_ONE)
	_liquid(t, 6, MERCURY_VISC, FRAC_ONE)
	var mercury_pair := LiqViscosity.face_viscosity(t, 5, 6)
	_liquid(t, 5, WATER_VISC, FRAC_ONE)
	_liquid(t, 6, WATER_VISC, FRAC_ONE / 2)
	var water_half := LiqViscosity.face_viscosity(t, 5, 6)
	_liquid(t, 6, MERCURY_VISC, FRAC_ONE / 2)
	var water_mercury_half := LiqViscosity.face_viscosity(t, 5, 6)
	_liquid(t, 5, WATER_VISC, 0)
	_liquid(t, 6, WATER_VISC, 0)
	var no_liquid := LiqViscosity.face_viscosity(t, 5, 6)
	t.type[5] = FLUID
	t.u[7] = 1000
	LiqViscosity.run(t)
	var got: Array[int] = [
		a.cell_visc_hi[5], a.cell_visc_lo[5], a.cell_visc_w[5], a.cell_visc_hi[6], a.cell_visc_lo[6], a.cell_visc_w[6],
		a.type[5], a.type[6], visc_a, a.u[7], L.sum_of(a.u), L.sum_of(a.v),
		b.fill_all[5], b.fill_all[6], b.cell_visc_w[5], b.cell_visc_w[6], visc_b, b.u[7], L.sum_of(b.u), L.sum_of(b.v),
		water_air, mercury_pair, water_half, water_mercury_half, no_liquid, t.u[7], L.sum_of(t.u),
	]
	var expected: Array[int] = [
		76, -859_832_320, FRAC_ONE, 38, 1_717_567_488, FRAC_ONE,
		FLUID, FLUID, 235_929, 926, 926, 0,
		1_179_648, 1_179_648, FRAC_ONE, FRAC_ONE, 235_929, 926, 926, 0,
		314_572, 157_286, 314_572, 262_143, 0, 1000, 1000,
	]
	var ok := got == expected
	var msg := "expected [(a) cell 5's visc words and weight, cell 6's, the two types, visc_face, u 7, the u and v sums; (b) the two fill_all, the two weights, visc_face, u 7, the u and v sums; (c) water beside air, mercury pair, water beside half water, water beside half mercury, no liquid, u 7 after the run, the u sum] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("viscosity_amount_weighted", ok, msg)


static func _gpu_road(s: LiquidState, a: int, b: int) -> int:
	## visc_face of the cells a and b by the GLSL's road (liq_viscosity.glsl),
	## through the twins of its routines: the weight sum as an unsigned
	## word, the two cells' sums joined by LiquidMath.add64 and divided by
	## LiquidMath.udiv64_32.
	var weight := s.cell_visc_w[a] + s.cell_visc_w[b]
	var total := LiquidMath.add64(s.cell_visc_hi[a], s.cell_visc_lo[a], s.cell_visc_hi[b], s.cell_visc_lo[b])
	return LiquidMath.udiv64_32(total[0], total[1], weight)


static func _test_viscosity_weight_sum_range() -> Dictionary:
	## The range row of the face viscosity's divisor (design 4's B1 and B6,
	## exact T3; plan Task 19, closing Task 6's deferred minor): visc_face =
	## (V_a + V_b) / (W_a + W_b), and on the GPU the weight sum is the
	## divisor of udiv64_32, an unsigned word. A cell's weight W is its
	## liquid amount, a sum stage 2 stores under 2^31 (LiquidState.store),
	## so the sum of two reaches 2 * (2^31 - 1) = 4_294_967_294: under 2^32,
	## and from 2^31 on past every signed word. LiqViscosity.weight_fits is
	## the guard face_viscosity asserts where it forms the sum; a failed
	## assert cannot be caught, so the test checks the predicate in its
	## place (as particle_amount_range_guard does for an amount): true for
	## 0, 1, 2^31 - 1, 2^31 (the first sum no signed word holds),
	## 4_294_967_294 and 2^32 - 1; false for 2^32 and for -1 (a weight that
	## wrapped). And the assert stands in the function: the code of
	## face_viscosity in src/liquids/twin/stage_viscosity.gd holds one line
	## that asserts weight_fits, read with the static guards' scanner
	## (comments and messages left out). Driving the bound on a 4x3 state,
	## the sums set by hand (_liquid) in the cells (1, 1) = 5 and (2, 1) = 6:
	## (a) both at W = 2^31 - 1 = 2_147_483_647 of water, V = 2_147_483_647 *
	## 314_572 = 675_538_225_804_084 each, the words (157_285,
	## 4_294_652_724) (2^31 * 314_572 is 157_286 * 2^32, less 314_572; the
	## low word reads back as -314_572); the weights sum to 4_294_967_294
	## and the V's to 1_351_076_451_608_168, the words (314_571,
	## 4_294_338_152); visc_face = 314_572 exactly, and by the GPU's road
	## (_gpu_road: add64 of the two cells' words, udiv64_32 by the weight
	## sum) 314_572 again; with both cells FLUID the face between them,
	## u(2, 1) = 7, at 1000 with neighbours 0, reads 901 after the stage, as
	## it does between two full cells of water (viscosity_laplacian_quanta
	## (a): laplacian -4000, 314_572 * 4000 = 1_258_288_000, 12_582_912 *
	## 100 is past it, so -99). (b) W_a = 2^31 - 1 of water and W_b = 1 of
	## mercury (V_b = 157_286): the weight sum is 2^31 = 2_147_483_648, the
	## pattern of the most negative signed word; V_a + V_b =
	## 675_538_225_961_370, the words (157_285, 4_294_810_010); visc_face =
	## 675_538_225_961_370 / 2_147_483_648 = 314_571 (the sum is 2^31 *
	## 314_572 less 157_286, so the quotient is one under 314_572), natively
	## and by the GPU's road. The quotient has a guard of its own (Task
	## 19's fix round 1, ruling R103, the review's M1a): the GLSL hands the
	## sum and the weight to udiv64_32, whose quotient must fit a word, and
	## casts it to a signed word, which a later product takes as one; a
	## weighted mean of the table's viscosity_q words always is one, but
	## cell sums that are no stage 2's need not give one, and the twin's
	## native division took any. LiqViscosity.viscosity_fits is the guard
	## face_viscosity asserts where it forms the quotient: true for 0, for
	## water's 314_572 and for 2^31 - 1; false for 2^31, for -1, and for
	## the quotient of (c), the state of the review's M1: a cell whose
	## weight is 1 and whose sum's words are (2, 0), V = 2 * 2^32 =
	## 8_589_934_592 = 2^33, beside an empty one, on a 5x5 grid, the
	## quotient 2^33 / 1 = 8_589_934_592, past a signed word
	## (with a Laplacian of 1 the twin read 8_589_934_592 / 12_582_912 =
	## 682 on that face and the device, whose division took a high word
	## not under its divisor, 0). The assert stands in the function, one
	## line, read as the weight's is. Break: hold the weight sum to a signed
	## word (weight_fits(2^31) false: two cells stage 2 accepts are refused,
	## and read as a signed divisor (b)'s is -2^31), let the predicate take
	## 2^32 or -1, drop the assert from face_viscosity, hold the quotient to
	## an unsigned word (2^31 passes and the stage's cast reads it
	## negative), or drop its assert.
	var top := 2_147_483_647
	var a := L.typed_state(4, 3)
	a.type[5] = FLUID
	a.type[6] = FLUID
	_liquid(a, 5, WATER_VISC, top)
	_liquid(a, 6, WATER_VISC, top)
	var a_words: Array[int] = [a.cell_visc_hi[5], a.cell_visc_lo[5], a.cell_visc_w[5]]
	var a_total := LiquidMath.add64(a.cell_visc_hi[5], a.cell_visc_lo[5], a.cell_visc_hi[6], a.cell_visc_lo[6])
	var a_native := LiqViscosity.face_viscosity(a, 5, 6)
	var a_road := _gpu_road(a, 5, 6)
	a.u[7] = 1000
	LiqViscosity.run(a)
	var b := L.typed_state(4, 3)
	_liquid(b, 5, WATER_VISC, top)
	_liquid(b, 6, MERCURY_VISC, 1)
	var b_total := LiquidMath.add64(b.cell_visc_hi[5], b.cell_visc_lo[5], b.cell_visc_hi[6], b.cell_visc_lo[6])
	var b_native := LiqViscosity.face_viscosity(b, 5, 6)
	var b_road := _gpu_road(b, 5, 6)
	var text := FileAccess.get_file_as_string("res://src/liquids/twin/stage_viscosity.gd")
	var pattern: PackedStringArray = ["\\bassert\\(.*\\bweight_fits\\("]
	var asserted := TestStaticGuards.findings(L.body_of(text, "static func face_viscosity("), pattern, "face_viscosity").size()
	var quotient_pattern: PackedStringArray = ["\\bassert\\(.*\\bviscosity_fits\\("]
	var quotient_asserted := TestStaticGuards.findings(L.body_of(text, "static func face_viscosity("), quotient_pattern, "face_viscosity").size()
	var c := L.typed_state(5, 5)
	c.cell_visc_w[12] = 1
	c.cell_visc_hi[12] = 2
	var c_quotient := (LiquidMath.to_i64(c.cell_visc_hi[12], c.cell_visc_lo[12]) + LiquidMath.to_i64(c.cell_visc_hi[11], c.cell_visc_lo[11])) / (
		c.cell_visc_w[12] + c.cell_visc_w[11])
	var quotients: Array[bool] = [LiqViscosity.viscosity_fits(0), LiqViscosity.viscosity_fits(WATER_VISC), LiqViscosity.viscosity_fits(top),
		LiqViscosity.viscosity_fits(top + 1), LiqViscosity.viscosity_fits(-1), LiqViscosity.viscosity_fits(c_quotient)]
	var expected_quotients: Array[bool] = [true, true, true, false, false, false]
	var fits: Array[bool] = [LiqViscosity.weight_fits(0), LiqViscosity.weight_fits(1), LiqViscosity.weight_fits(top),
		LiqViscosity.weight_fits(top + 1), LiqViscosity.weight_fits(2 * top), LiqViscosity.weight_fits(4_294_967_295),
		LiqViscosity.weight_fits(4_294_967_296), LiqViscosity.weight_fits(-1)]
	var expected_fits: Array[bool] = [true, true, true, true, true, true, false, false]
	var got: Array[int] = [
		a_words[0], a_words[1], a_words[2], a.cell_visc_w[5] + a.cell_visc_w[6], a_total[0], a_total[1],
		a_native, a_road, a.u[7], L.sum_of(a.u), L.sum_of(a.v),
		b.cell_visc_w[5] + b.cell_visc_w[6], b_total[0], b_total[1], b_native, b_road,
	]
	var expected: Array[int] = [
		157_285, -314_572, 2_147_483_647, 4_294_967_294, 314_571, -629_144,
		314_572, 314_572, 901, 901, 0,
		2_147_483_648, 157_285, -157_286, 314_571, 314_571,
	]
	var ok := (got == expected and fits == expected_fits and asserted == 1 and quotients == expected_quotients and quotient_asserted == 1
		and c_quotient == 8_589_934_592 and c_quotient / LiqViscosity.RATE_DEN == 682)
	var msg := "expected weight_fits of [0, 1, 2^31 - 1, 2^31, 4294967294, 2^32 - 1, 2^32, -1] = %s, one line of face_viscosity asserting it, [(a) a cell's visc words and weight, the weight sum, the summed words, visc_face natively and by the GPU's road, u 7 after the stage, the u and v sums; (b) the weight sum, the summed words, visc_face natively and by the GPU's road] = %s, viscosity_fits of [0, 314572, 2^31 - 1, 2^31, -1, (c)'s quotient 8589934592] = %s and one line of face_viscosity asserting it; got %s, %d asserting line(s), %s, %s for the quotient %d, %d asserting line(s)" % [
		str(expected_fits), str(expected), str(expected_quotients), str(fits), asserted, str(got), str(quotients), c_quotient, quotient_asserted]
	return H.result("viscosity_weight_sum_range", ok, msg)


static func _blended(cell_y: int, fluid: bool, samples: Array[int], vx: int, vy: int) -> Array[int]:
	## [vel_x, vel_y] after LiqG2p.run of one water particle of
	## SPAWN_AMOUNT_Q at the centre of cell (1, cell_y) of a 4x4 state at
	## velocity (vx, vy), the cell FLUID when fluid, else the AIR of
	## typed_state: in row 1 over the open cell (1, 2), which holds nothing
	## and so does not carry it, in row 2 over the ring, which does (R25).
	## samples is [pic_x, old_x, pic_y, old_y]: every u face holds the
	## first, every u_old the second, every v the third, every v_old the
	## fourth, and at a cell's centre one fraction of each lattice's sample
	## is 0, so the weights sum to 65_536 and a uniform lattice samples to
	## its value exactly (R12).
	var s := L.typed_state(4, 4)
	if fluid:
		s.type[cell_y * 4 + 1] = FLUID
	s.u.fill(samples[0])
	s.u_old.fill(samples[1])
	s.v.fill(samples[2])
	s.v_old.fill(samples[3])
	var i := L.add(s, POS_ONE + HALF, cell_y * POS_ONE + HALF, vx, vy, H.WATER, LIQUID, SPAWN, 0)
	LiqG2p.run(s)
	return [s.particle(i, LiquidConstants.W_VEL_X), s.particle(i, LiquidConstants.W_VEL_Y)]


static func _test_g2p_still_field_drops_the_flip_term() -> Dictionary:
	## S20 (settling amendment 1, 5.2): where a particle's four samples, of
	## the new field and of the saved one on both axes, are all under
	## REST_SPEED_Q = 655 in magnitude, the field is at rest and its change
	## is the solve's slack: the blend's FLIP term is 0 in both axes and vel'
	## = vel + (pic - vel) / 20, by orientation. Each case is one particle
	## in a FLUID cell (_blended). (a) vel (1000, 0), new u 100, saved u 40,
	## v and v_old 0: 1000 + (100 - 1000) / 20 = 1000 - 45 = 955, kept by
	## the rest rule (not under 655), and vel_y 0. As built the change of 60
	## adds 60 * 19 / 20 = 57: 1012. (b) The mirror, -1000 in -100 over -40:
	## -955 (as built -1012). (c) The other axis, vel (0, 1000) in v 100
	## over 40: (0, 955). (d) The four samples are judged together: (a)
	## with every v and v_old at 655, the rest speed itself, and vel (1000,
	## 0): the field moves, so the FLIP term stands on x too, 1012, and
	## vel_y = 0 + 0 + 655 / 20 = 32. (d) reads the same as built. Break:
	## keep the term ((a) 1012), drop it on the axis at rest alone ((d)'s x
	## 955), or drop the PIC share with it ((a) 1000).
	var got: Array = [
		_blended(1, true, [100, 40, 0, 0], 1000, 0),
		_blended(1, true, [-100, -40, 0, 0], -1000, 0),
		_blended(1, true, [0, 0, 100, 40], 0, 1000),
		_blended(1, true, [100, 40, 655, 655], 1000, 0),
	]
	var expected: Array = [[955, 0], [-955, 0], [0, 955], [1012, 32]]
	var msg := "expected the velocities of (a) 1000 in a u of 100 over 40, (b) the mirror, (c) the same on y, (d) (a) with the v field at 655 = %s; got %s" % [
		str(expected), str(got)]
	return H.result("g2p_still_field_drops_the_flip_term", got == expected, msg)


static func _test_g2p_still_field_edges() -> Dictionary:
	## The edge of S20 on each of the four samples and on both signs
	## (settling amendment 1, 5.2: under REST_SPEED_Q = 655 in magnitude;
	## the plan's Review Focus: -654 is at rest and -655 is not). One
	## particle at (2000, 3000) in a FLUID cell (_blended), one sample at q
	## and the other three 0. Over a field of 0 the PIC share gives 2000 -
	## 100 = 1900 and 3000 - 150 = 2850; every quotient is by orientation.
	## 654 * 19 = 12_426, / 20 = 621; 655 * 19 = 12_445, / 20 = 622.
	##   the new u at q: vel_x = 2000 + (q - 2000) / 20 + the FLIP term of q
	##     654: -1346 / 20 = -67: 1933 (as built + 621: 2554)
	##     655: -1345 / 20 = -67, + 622: 2555
	##    -654: -2654 / 20 = -132: 1868 (as built - 621: 1247)
	##    -655: -2655 / 20 = -132, - 622: 1246
	##   the saved u at q: vel_x = 1900 + the FLIP term of -q
	##     654: 1900 (as built 1279); 655: 1278; -654: 1900 (as built
	##     2521); -655: 2522
	##   the new v at q: vel_y = 3000 + (q - 3000) / 20 + the term of q
	##     654: -2346 / 20 = -117: 2883 (as built 3504); 655: -2345 / 20 =
	##     -117, + 622: 3505; -654: -3654 / 20 = -182: 2818 (as built
	##     2197); -655: -3655 / 20 = -182, - 622: 2196
	##   the saved v at q: vel_y = 2850 + the term of -q
	##     654: 2850 (as built 2229); 655: 2228; -654: 2850 (as built
	##     3471); -655: 3472
	## and the axis whose samples are 0 reads 2850 or 1900 in every case.
	## Break: test three of the four samples (the fourth's two cases at 655
	## lose their term), compare with <= (the eight cases at 655 and -655
	## lose it: 1933, 1868, 1900, 1900 on x and 2883, 2818, 2850, 2850 on
	## y), or compare the signed sample (the four at -655 lose it).
	var got: Array = []
	for sample in range(4):
		for q: int in [654, 655, -654, -655]:
			var samples: Array[int] = [0, 0, 0, 0]
			samples[sample] = q
			got.append(_blended(1, true, samples, 2000, 3000))
	var expected: Array = [
		[1933, 2850], [2555, 2850], [1868, 2850], [1246, 2850],
		[1900, 2850], [1278, 2850], [1900, 2850], [2522, 2850],
		[1900, 2883], [1900, 3505], [1900, 2818], [1900, 2196],
		[1900, 2850], [1900, 2228], [1900, 2850], [1900, 3472],
	]
	var msg := "expected the velocities of a particle at (2000, 3000) with the new u, the saved u, the new v and the saved v in turn at 654, 655, -654 and -655 over 0 = %s; got %s" % [
		str(expected), str(got)]
	return H.result("g2p_still_field_edges", got == expected, msg)


static func _test_g2p_rest_rule_follows_the_still_field() -> Dictionary:
	## The rest rule reads the blend S20 leaves (settling amendment 1, 5.2:
	## "the rest rule and the cap follow as in force"): a creeping particle
	## comes to rest where the field is at rest. One particle in a FLUID
	## cell (_blended) over a new field of 0 saved at -600 on one axis, the
	## other axis all 0. (a) vel (680, 0): 680 - 680 / 20 = 680 - 34 = 646,
	## under REST_SPEED_Q = 655 on both axes: (0, 0). As built the change of
	## 600 adds 570: 1216, stored. (b) The mirror, -680 over a saved 600:
	## (0, 0) (as built -1216). (c) On y: (0, 0) (as built (0, 1216)). (d)
	## vel (689, 0): 689 - 34 = 655, not under: (655, 0), so it is the rest
	## rule that zeroes (a) and not the still field (as built 1225). Break:
	## keep the FLIP term (1216), rest whatever lies in a still field ((d)
	## reads 0), or rest before the blend ((a) reads 646).
	var got: Array = [
		_blended(1, true, [0, -600, 0, 0], 680, 0),
		_blended(1, true, [0, 600, 0, 0], -680, 0),
		_blended(1, true, [0, 0, 0, -600], 0, 680),
		_blended(1, true, [0, -600, 0, 0], 689, 0),
	]
	var expected: Array = [[0, 0], [0, 0], [0, 0], [655, 0]]
	var msg := "expected the velocities of (a) 680 in a u of 0 saved at -600, (b) the mirror, (c) the same on y, (d) 689 = %s; got %s" % [
		str(expected), str(got)]
	return H.result("g2p_rest_rule_follows_the_still_field", got == expected, msg)


static func _test_g2p_still_field_in_fluid_and_carried() -> Dictionary:
	## S20 is the blend's, so it holds for every particle the stage blends
	## (LiqG2p.blends; settling amendment 1, 5.2): vel (1000, 0) in a new u
	## of 100 saved at 40, v and v_old 0, reads 955
	## (g2p_still_field_drops_the_flip_term (a); as built 1012) in a FLUID
	## cell, in row 1 and in row 2, and for a particle in the AIR cell of
	## row 2, which the ring below carries (R25). In the AIR cell of row 1,
	## over the open empty cell, nothing carries it: in free flight the
	## stage leaves it, 1000. Break: ask the still field of a FLUID cell
	## alone (the carried one reads 1012), or blend a particle in flight
	## (955 for 1000).
	var samples: Array[int] = [100, 40, 0, 0]
	var got: Array = [_blended(1, true, samples, 1000, 0), _blended(2, true, samples, 1000, 0),
		_blended(2, false, samples, 1000, 0), _blended(1, false, samples, 1000, 0)]
	var expected: Array = [[955, 0], [955, 0], [955, 0], [1000, 0]]
	var msg := "expected the velocities at 1000 in a u of 100 over 40 of a particle in a FLUID cell of row 1, of row 2, in an AIR cell over the ring, in an AIR cell over an empty one = %s; got %s" % [
		str(expected), str(got)]
	return H.result("g2p_still_field_in_fluid_and_carried", got == expected, msg)
