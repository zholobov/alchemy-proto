class_name LiqGradient
extends RefCounted
## Stage 9 of the substep (liquids design 2026-11-02, 6.1 stage 9, 6.3;
## bounds B1, B4 and B5): the pressure gradient on the faces. Every face
## stage 4 keeps (LiqWallZero.u_kept, v_kept: a TYPE_FLUID side and no
## wall side) loses ((p_here - p_there) * inv_rho_face) / 2^INV_RHO_SHIFT,
## "here" the cell the face is left of or above, the (x, y) of u_index(x,
## y) and of v_index(x, y), and "there" the cell on its other side, (x -
## 1, y) or (x, y - 1) (ruling R14 of 2026-11-02): u[u_index(x, y)] -=
## ((p[x, y] - p[x - 1, y]) * inv_rho_face) >> 16 and v[v_index(x, y)] -=
## ((p[x, y] - p[x, y - 1]) * inv_rho_face) >> 16, so a face flows away
## from the higher pressure, u rightward out of a pressurised left cell
## and v downward out of a pressurised cell above (v positive downward),
## and the hydrostatic step of a row cancels the gravity quantum stage 6
## added. inv_rho_face is the face's weight in the solve of stage 8: the
## mean (inv_rho_a + inv_rho_b) / 2 of two FLUID cells (of one row; the
## lower cell's inv_rho for two of one column, S24, the note under this
## header), and for a FLUID cell beside a TYPE_AIR cell the FLUID cell's
## own inv_rho, the AIR side contributing p = 0 whatever its p and
## inv_rho words hold (the free surface of 6.3; its p_air since S22, the
## same note); with the weights the Jacobi's, the gradient of the
## solved pressure removes the divergence the solve was given, to the
## quanta of the stopping rule. A face with a wall side is left alone
## (stage 12's wall zero clears it anyway). A dispatch over faces that
## share no writes (exact S1), each reading its two cells.
##
## Bounds and the GLSL's road: the difference of two pressures is a
## signed word (B4's bound), the weight a positive word, their product
## one signed product (imulExtended; natively on the twin, ruling R7,
## under 2^32 * 2^29 for any two pressure words: a face's weight is at
## most 532_709_121, a FLUID cell at rho 129, the least the table's
## check leaves, LiquidTableRange.DENSITY_MIN_Q), and the shift is the
## oriented division by 65_536 (B5: LiquidMath.div_oriented_i64 here,
## the GLSL's div_oriented64 on the two words), since a shift would
## floor a negative product and a mirrored scene would not mirror; the
## quotient is asserted to fit a signed word there and the new face
## value through LiquidState.store (B1). That quotient is a word only
## while the two pressures differ by less than 2^47 over the weight:
## 1_284_096 at steam's weight (109_600_441, a FLUID cell of steam at
## rho 627), 264_192 at the weight the check's edge leaves. No check
## holds a pool to that (ruling R152 of 2026-11-12): it is a condition
## on the lightest weight carried and the pool's pressure together, the
## densest liquid's over the pool's depth, which no term of one
## substance states. With the fixture's steam in the fixture's mercury
## the faces this stage left stood at 18 percent of a word from pools at
## rest, 6 and 10 rows deep, and stopped the twin in 1 of 24 pools laid
## cold, on stage 11's Laplacian; a gas at the check's edge, 131,
## stopped 6 of 16 from rest. Past the word the twin stops on an assert
## and the device goes on with a wrong word in silence
## (LiquidTableRange's header has the rows; the condition is B4's,
## which the settling design of 2026-11-23 keeps open, 7.4).
##
## Since the settling design's amendment 1 (2026-12-14, 5.3 and 5.4;
## bound N13) the loss reads what stage 8's gather reads (LiqJacobi's
## header has the reasons). S22: an AIR side stands at its p_air, the
## pressure a borne AIR cell that holds liquid at rest presses with and
## 0 for every other cell (LiqDensity.air_pressure), where it stood at
## 0; the face's weight is still the FLUID side's inv_rho. S24: the face
## between two FLUID cells of one column, a v face, weighs the lower
## cell's inv_rho, the "here" cell's, where it weighed the mean of the
## two; a u face between two FLUID cells keeps the mean. The difference
## of a pressure word and p_air is formed where the difference of a
## pressure word and 0 was (N13): with p_air at most 209_663 (N11) it is
## at most 2^31 + 209_663 in magnitude, inside the 2^32 - 1 by which two
## pressure words may differ, so the product is the one above, formed
## natively here and as two signed products in the GLSL, and the fit the
## twin asserts is the one above too, the quotient a signed word
## (LiquidMath.div_oriented_i64) and the face a word (LiquidState.store):
## B4's bound covers a pool as before, p_air adding no pressure above
## one cell's head of the pressing cell's own liquid.

const SCALE := 1 << LiquidConstants.INV_RHO_SHIFT


static func run(s: LiquidState) -> void:
	## Subtracts the loss from every kept u face, then every kept v face.
	var w := s.width
	var h := s.height
	for y in range(h):
		for x in range(w + 1):
			if LiqWallZero.u_kept(s, x, y):
				var f := s.u_index(x, y)
				LiquidState.store(s.u, f, s.u[f] - _loss(s, x - 1, y, x, y))
	for y in range(h + 1):
		for x in range(w):
			if LiqWallZero.v_kept(s, x, y):
				var f := s.v_index(x, y)
				LiquidState.store(s.v, f, s.v[f] - _loss(s, x, y - 1, x, y))


static func _loss(s: LiquidState, tx: int, ty: int, hx: int, hy: int) -> int:
	## What a kept face between the "there" cell (tx, ty) and the "here"
	## cell (hx, hy) loses: ((p_here - p_there) * inv_rho_face) / 2^16 by
	## orientation, an AIR side at its p_air (S22: 0 unless the cell
	## presses) and the face's weight the FLUID side's inv_rho; for two
	## FLUID sides the mean of the two in one row and, in one column, the
	## lower cell's, the "here" cell's (S24: "there" is the cell above a v
	## face). A kept face has a FLUID side and no wall side, so both cells
	## are inside the grid: a face with a side outside the grid is never
	## kept, loses nothing and indexes nothing here.
	var there := ty * s.width + tx
	var here := hy * s.width + hx
	var there_fluid := s.type[there] == LiquidConstants.TYPE_FLUID
	var here_fluid := s.type[here] == LiquidConstants.TYPE_FLUID
	var p_there := s.p[there] if there_fluid else s.p_air[there]
	var p_here := s.p[here] if here_fluid else s.p_air[here]
	var weight := s.inv_rho[here]
	if there_fluid and here_fluid:
		if ty == hy:
			weight = (s.inv_rho[there] + s.inv_rho[here]) / 2
	elif there_fluid:
		weight = s.inv_rho[there]
	return LiquidMath.div_oriented_i64((p_here - p_there) * weight, SCALE)
