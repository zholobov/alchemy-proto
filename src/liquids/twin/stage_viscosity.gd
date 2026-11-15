class_name LiqViscosity
extends RefCounted
## Stage 11 of the substep (liquids design 2026-11-02, 6.1 stage 11, 6.5;
## bounds B1 and B5; rulings R6 and R15 of 2026-11-02): the viscosity, an
## explicit diffusion of the face field by the five-point Laplacian at
## the rate the liquid's data sets. Every face stage 4 keeps
## (LiqWallZero.u_kept, v_kept: a TYPE_FLUID side and no wall side) gains
## div_oriented(visc_face * laplacian, VISC_RATE_DEN * FRAC_ONE), where
## laplacian = left + right + above + below - 4 * face over the neighbour
## faces of the same orientation in the face lattice (u(x +- 1, y) and
## u(x, y +- 1) for u(x, y), likewise for v), read as they were when the
## stage began (a copy of each lattice, so the update is order-free: a
## dispatch over faces that share no writes, exact S1) and as words
## whatever their keeping (a wall-sided neighbour holds 0 from stage 4,
## an air-sided one what stage 10 extrapolated; a neighbour off the
## lattice counts as 0); and visc_face = (V_a + V_b) / (W_a + W_b) over
## the face's two cells, V a cell's sum of amount * viscosity_q and W its
## sum of amount, both over its KIND_LIQUID particles alone, the sums
## stage 2 wrote (cell_visc_lo/hi, cell_visc_w): the amount-weighted
## mean viscosity_q of the liquid on both sides, 0 where W_a + W_b is 0
## (no liquid on either side, and no division). A kept face has no wall
## side, so both cells are in the grid; an AIR side contributes its own,
## usually zero, sums, so a surface face damps at the liquid's own
## viscosity; and a bubble or a sediment grain, which adds to neither
## sum, neither damps nor dilutes (R6: a non-liquid's viscosity_q,
## whatever its resource authors, damps nothing). The rate (R15):
## visc_face / FRAC_ONE is the data's coefficient per second over 10, the
## float solver's visc * 10 * dt (pflip_viscosity.glsl), and
## VISC_RATE_DEN = 12 is its share per substep (LiquidConstants: 10 per
## second over 120 substeps per second); the explicit scheme is stable
## while the coefficient per substep is at most 1 / 4 (no face then
## leaves the range of the faces around it), which admits visc_face up to
## 3 * FRAC_ONE, the edge itself among them: at a quarter a face's new
## value is the mean of its four neighbours and the most contrary mode,
## a face of u among four of -u, turns over at its own size, where a
## quantum past the edge that mode grows. LiquidTableRange
## holds every liquid's viscosity_q to that edge where a solver takes its
## table (VISCOSITY_MAX_Q, ruling R152 of 2026-11-12), and visc_face, a
## weighted mean of them, with it. Past the edge the quotient below
## passes its word: at or under 12 * FRAC_ONE it is at most the
## Laplacian, a word, whatever the faces are, and past that it passes a
## word from a Laplacian of 12 * 2^31 / v (v the viscosity in FRAC_ONE),
## which the faces beside a steam pocket reach. On the twin, pools with a
## steam pocket stopped on that assert in 1 of 24 runs at 100 FRAC_ONE
## (the earliest in substep 17) and in 16 of 24 at 700 (substep 2), in
## none at 3 or at 12 (LiquidTableRange's header has the rows; the fix
## round before this one read no assert there, from a pool of water
## alone). Sums that no table set up (a state made by hand, or written
## up) the check does not hold. A face with a wall side is left alone,
## and stage 12, LiqWallZero.run again (the driver's, plan Task 8), zeroes
## it after this stage, with every face stage 10 wrote between two AIR
## cells: the extrapolation serves this stage alone (ruling R27's
## wall-only stage 12 was tried and fell back, stage_wall_zero.gd). The
## viscosity runs after the gradient and before that wall zero
## so that its change lies inside the FLIP delta of stage 13 (the saved
## faces of stage 5 against the new ones).
##
## Bounds and the GLSL's road: V_a + V_b is a two-word sum (add64) of
## non-negative values (asserted) and W_a + W_b an unsigned word
## (asserted, weight_fits: each weight is a word stage 2 stores under
## 2^31, so the sum is under 2^32 and, from 2^31 on, past a signed word:
## the GLSL forms it and divides by it unsigned), and the quotient is a
## signed word that is not negative (asserted, viscosity_fits, since
## ruling R103 of 2026-11-11: the GPU takes it through udiv64_32, which
## needs the sum's high word under the weight, and casts it to a signed
## word; a weighted mean of the table's viscosity_q words, which stage
## 2's sums give, always is one, and sums no stage 2 wrote stop here
## where the GPU would go wrong in silence); the twin joins the words
## with to_i64 and divides natively (ruling R7). The Laplacian is a sum
## of five words the GPU forms in one, so the twin asserts that it fits
## a signed word (the faces are velocities the gradient's guard kept
## inside a word);
## visc_face * laplacian is then one signed product (imulExtended,
## natively on the twin), and the division by VISC_RATE_DEN * FRAC_ONE =
## 12_582_912, a positive word, is by orientation (B5:
## LiquidMath.div_oriented_i64 here, the GLSL's div_oriented64 on the two
## words), since a shift or a floor of a negative product would damp a
## leftward flow by one quantum more than a rightward one; the quotient
## is asserted to fit a signed word there and the new face through
## LiquidState.store (B1). For a table a solver took by setup visc_face
## is at most 3 * FRAC_ONE, a quarter of the divisor, so the quotient is
## at most a quarter of the Laplacian and the new face lies within the
## range of the five faces read: of this stage's asserts the Laplacian's
## alone can then trip, on faces the gradient left too large
## (LiquidTableRange's header: what the density's edge does not hold).

const RATE_DEN := LiquidConstants.VISC_RATE_DEN * FixedMath.FRAC_ONE
const DX: Array[int] = [-1, 1, 0, 0]
const DY: Array[int] = [0, 0, -1, 1]


static func run(s: LiquidState) -> void:
	## Updates every kept u face, then every kept v face, from copies of
	## both lattices taken before any write.
	var w := s.width
	var h := s.height
	var u_src := s.u.duplicate()
	var v_src := s.v.duplicate()
	for y in range(h):
		for x in range(w + 1):
			if LiqWallZero.u_kept(s, x, y):
				var f := s.u_index(x, y)
				var visc := face_viscosity(s, y * w + x - 1, y * w + x)
				var lap := _laplacian(u_src, x, y, w + 1, h)
				LiquidState.store(s.u, f, u_src[f] + LiquidMath.div_oriented_i64(visc * lap, RATE_DEN))
	for y in range(h + 1):
		for x in range(w):
			if LiqWallZero.v_kept(s, x, y):
				var f := s.v_index(x, y)
				var visc := face_viscosity(s, (y - 1) * w + x, y * w + x)
				var lap := _laplacian(v_src, x, y, w, h + 1)
				LiquidState.store(s.v, f, v_src[f] + LiquidMath.div_oriented_i64(visc * lap, RATE_DEN))


static func weight_fits(weight: int) -> bool:
	## The guard of a face's weight sum W_a + W_b (design B1; plan Task
	## 19): whether it is an unsigned word, 0 to 2^32 - 1, the divisor the
	## GLSL hands udiv64_32. Each weight is a cell's liquid amount, a word
	## stage 2 stores under 2^31, so two of them sum to at most 2^32 - 2:
	## past a signed word from 2^31 on, which is why the GLSL forms the sum
	## and divides by it unsigned. A negative sum is a weight that wrapped.
	return weight >= 0 and weight <= LiquidMath.MASK32


static func viscosity_fits(viscosity: int) -> bool:
	## The guard of a face's viscosity, the quotient (V_a + V_b) / (W_a +
	## W_b) (design B1; ruling R103 of 2026-11-11, Task 19's fix round 1):
	## whether it is a signed word that is not negative, 0 to 2^31 - 1. The
	## GLSL forms it through udiv64_32, whose quotient must fit a word (the
	## sum's high word under the weight), casts it to a signed word and
	## multiplies the Laplacian by it in one signed product, so a larger
	## quotient is one the GPU cannot hold, where this class divided
	## natively and took any. A weighted mean of the table's viscosity_q
	## words, which is what stage 2's sums give, always fits; sums no stage
	## 2 wrote need not.
	return viscosity >= 0 and viscosity <= LiquidMath.I32_MAX


static func face_viscosity(s: LiquidState, a: int, b: int) -> int:
	## The viscosity of the face between the cells with indices a and b:
	## (V_a + V_b) / (W_a + W_b) from stage 2's sums, the two-word sums
	## joined, 0 where the weight sum is 0; the weight sum and the quotient
	## are asserted to fit the words the GPU holds them in (weight_fits,
	## viscosity_fits).
	var weight := s.cell_visc_w[a] + s.cell_visc_w[b]
	assert(weight_fits(weight), "LiqViscosity: the weight sum W_a + W_b is not an unsigned word")
	if weight == 0:
		return 0
	var total := (LiquidMath.to_i64(s.cell_visc_hi[a], s.cell_visc_lo[a])
		+ LiquidMath.to_i64(s.cell_visc_hi[b], s.cell_visc_lo[b]))
	assert(total >= 0, "LiqViscosity: a cell's viscosity sum is negative")
	var viscosity := total / weight
	assert(viscosity_fits(viscosity), "LiqViscosity: the face viscosity (V_a + V_b) / (W_a + W_b) is not a signed word")
	return viscosity


static func _laplacian(src: PackedInt32Array, x: int, y: int, cols: int, rows: int) -> int:
	## left + right + above + below - 4 * face at (x, y) of the lattice src
	## (cols by rows) as it was when the stage began, a neighbour off the
	## lattice 0; asserted to fit a signed word.
	var lap := -4 * src[y * cols + x]
	for k in range(4):
		var nx := x + DX[k]
		var ny := y + DY[k]
		if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
			continue
		lap += src[ny * cols + nx]
	assert(LiquidMath.fits_i32(lap), "LiqViscosity: the Laplacian does not fit a signed word")
	return lap
