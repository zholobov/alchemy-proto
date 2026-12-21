class_name LiqJacobi
extends RefCounted
## Stage 8 of the substep (liquids design 2026-11-02, 6.1 stage 8, 6.3 and
## 6.4; bounds B1, B4 and B5): the pressure, by a fixed count of sweeps of
## the variable-density Jacobi relaxation (exact S2), ping-pong between p
## and p_next, starting from the pressure the previous call left (p is
## state between substeps and ticks, so a pool at rest converges across
## substeps to its hydrostatic solution). One sweep reads one buffer and
## writes every cell of the other, a dispatch over cells that share no
## writes (exact S1); run(s, n) makes n sweeps and, after an odd count,
## copies p_next back into p, so p holds the result. Per TYPE_FLUID cell c
## with inv_rho_c, over its four neighbours (left, right, above, below;
## the sums are exact, so the order is free): a TYPE_FLUID neighbour n
## contributes the weight w_n = (inv_rho_c + inv_rho_n) / 2 (non-negative
## operands, a floor; the lower cell's inv_rho for a neighbour above or
## below, S24, the note under this header) and w_n * p_n; a TYPE_AIR
## neighbour contributes w_n = inv_rho_c with p = 0 (the free surface, the
## fixed side of the solve; p = p_air since S22, the same note);
## a TYPE_WALL neighbour, or a cell outside the grid (LiqWallZero's
## side_type), is skipped. Then p_new = (Σ w_n p_n - div * 2^INV_RHO_SHIFT)
## / Σ w_n, div the outflow of stage 7 (positive out) and the scale the
## design's PRESS_SCALE (pressure is in water-velocity quanta, the
## INV_RHO_SHIFT of LiquidConstants): a cell with outflow takes a lower
## pressure than its neighbours and the gradient of stage 9 draws the
## flow back, a crowded cell (its correction read as inflow) a higher one
## and is pushed apart (ruling R14 of 2026-11-02). The write is the
## stopping rule of 6.3: the sweep writes p_new unless it is within
## P_SETTLE_Q of the current value, in which case it writes the current
## value, so a converged solve reproduces itself exactly and is a fixed
## point of the substep (6.4). A FLUID cell with no contributing neighbour
## (walls on all four sides) has Σ w_n = 0 and no equation: it writes 0,
## as every non-FLUID cell does, with no division. The weights are the
## ones stage 9 puts on the same faces, so the gradient of the solved
## pressure removes the divergence the sweep solved for. The write is the
## one place besides LiquidState.set_particle that sets the changed flag
## (design 6.4; ruling R17 of 2026-11-02), and the flag is judged over
## the whole solve, since p is state between substeps and the fields of
## the sweeps between are not: a sweep from the second on sets
## changed[flag] where it stores a cell a pressure other than the one it
## overwrites, which is that cell's pressure two sweeps before; the first
## sweep overwrites the scratch buffer p_next and compares nothing with
## it; on an odd count the last sweep also sets the flag where it stores
## a pressure other than the one it read. With p0 the field the solve
## begins with and p(k + 1) the field sweep k writes, the flag stays
## clear only if p(k + 1) = p(k - 1) for every k from 1: for an even
## count n that gives p(n) = p0, for an odd one p(n) = p1 and
## p(n - 1) = p0, which the last sweep's comparison closes to p(n) = p0.
## So a clear flag means the solve ended on the field it began with,
## whether every sweep reproduced the field (a converged solve) or the
## sweeps alternated between two fields (an exact alternation wider than
## the stopping rule's band, which the band does not end), and the
## substep mapped the state to itself, which is what lets a resting pool
## sleep; a solve that ends on another field sets it. So the count is
## even where a pool is to sleep on an alternating solve: on an odd
## count such a solve ends on its other field and sets the flag
## (LiquidConstants.JACOBI_ITERATIONS). A cell that is no longer FLUID and
## held a stale pressure is written 0 by every sweep: sweep 0 sets
## nothing, sweep 1 stores the 0 over the stale value in p and sets the
## flag, and on a count of 1 the last sweep's comparison sets it. The
## copy after an odd count moves the result into p and sets nothing.
##
## Bounds and the GLSL's road: a weight is a positive word, the inv_rho
## of a FLUID cell or the mean of two, at most 532_709_121: a FLUID
## cell's rho is at least 129, since LiquidTableRange refuses a carried
## substance under density_q 131 where a solver takes its table (ruling
## R148 of 2026-11-12; the edge is this stage's, and with today's
## lightest substance, steam's 629, an inv_rho is at most 109_600_441,
## ruling R11). Four weights sum to at most 2_130_836_484, a positive
## signed word, which the division below asks of its divisor (at rho 128
## four are 2^31). p is a signed word, so w_n * p_n is one signed
## product (imulExtended) and the four products with div * 65_536 (one
## more) sum in two words through add64, inside 64 signed bits for any
## pressure word (4 * 2^29 * 2^31 is 2^62); the twin forms the chain
## natively (ruling R7), every term under 5.4e8 * 1.3e7 at B4's pressure
## bound and the sum under 2^55. The division is by orientation (B5):
## LiquidMath.div_oriented_i64 here, the GLSL's div_oriented64 on the two
## words; the quotient is asserted to fit a signed word there and the
## store through LiquidState.store (B1). The difference p_new - p_cur is
## compared, never shifted, so no signed value is shifted or floored.
##
## Since the settling design's amendment 1 (2026-12-14, 5.3 and 5.4;
## bounds N13 and N14) two of the gather's terms read otherwise. S22: a
## TYPE_AIR neighbour contributes its p_air where it contributed 0, with
## the same weight, inv_rho_c: p_air is the pressure a borne AIR cell
## that holds liquid at rest presses with, formed at the end of stage 3c
## (LiqDensity.air_pressure) and 0 for every other cell, so a top cell
## under half full is no longer empty space to the cell under or beside
## it. The AIR cell itself still has no equation and writes 0. S24: the
## weight of the face to a TYPE_FLUID neighbour in the cell's own column
## is the inv_rho of the lower of the two cells (the neighbour's when it
## is the cell below, inv_rho_c when it is the cell above) where it was
## their mean; a FLUID neighbour of the cell's row keeps the mean. The
## reason is the solver's own convention at the free surface: a FLUID
## cell under an AIR cell meets it across a face that weighs the FLUID
## cell's own inv_rho against 0, so a cell's pressure is the pressure at
## its bottom, and the face between a cell and the cell under it spans
## the lower cell and nothing else. With the mean a cell read its weight
## through its own inverse density and its upper neighbour's together
## (mercury under a FLUID cell of water read 6100 for its own cell where
## under an AIR cell it read 44_230); with the lower cell's every FLUID
## cell at rest reads the pressure of the cell above it and a whole cell
## of its own weight. A cell of gas particles is FLUID by its fill and
## its faces follow the same rule. Stage 9 puts the same weights on the
## same faces and reads the same p_air. A side outside the grid is a
## wall to side_type and is skipped before any index is formed from it.
## Bounds: a pressing side's product is the cell's weight, under 2^29, by
## p_air, under 2^18 (N11), inside the chain's 2^62 as before (N13;
## pressing_fits, asserted where the product is formed). A vertical
## face's weight is the inv_rho of a FLUID cell where the mean of two
## such was, at most 532_709_121, so four weights still sum to at most
## 2_130_836_484 and the divisor is a positive signed word (N14;
## weight_sum_fits, asserted where the sum is formed); a face over a
## cell of gas weighs that cell's inv_rho whole where it weighed about
## half of it, under the same bound.

const SCALE := 1 << LiquidConstants.INV_RHO_SHIFT
const DX: Array[int] = [-1, 1, 0, 0]
const DY: Array[int] = [0, 0, -1, 1]
## N13's ends: a weight is under 2^29 and a pressing cell's pressure under
## 2^18.
const WEIGHT_END := 1 << 29
const AIR_PRESSURE_END := 1 << 18


static func run(s: LiquidState, iterations: int) -> void:
	## iterations sweeps from p, alternating the two buffers; p holds the
	## result. Sweep k compares its stores with the buffer it overwrites
	## from k = 1 on, and the last sweep of an odd count with the buffer
	## it reads (the flag's rule above).
	var src := s.p
	var dst := s.p_next
	for k in range(iterations):
		_sweep(s, src, dst, k >= 1, k == iterations - 1 and iterations % 2 == 1)
		var held := src
		src = dst
		dst = held
	if iterations % 2 == 1:
		for c in range(s.cell_count):
			s.p[c] = s.p_next[c]


static func terms(s: LiquidState, src: PackedInt32Array, x: int, y: int) -> PackedInt64Array:
	## The contributing neighbours of cell (x, y) in a sweep reading src, as
	## [count, Σ w_n, Σ w_n p_n]: the gather of the rule above, the weight
	## sum a word and the weighted sum a 64-bit value. A side outside the
	## grid is a wall to side_type and is skipped before its index is
	## formed. A FLUID side of the cell's row weighs the mean, one above or
	## below the lower cell's inv_rho (S24), each with its p of src; an AIR
	## side weighs inv_c with its p_air (S22).
	var c := y * s.width + x
	var inv_c := s.inv_rho[c]
	var count := 0
	var wsum := 0
	var wp := 0
	for k in range(4):
		var nx := x + DX[k]
		var ny := y + DY[k]
		var t := LiqWallZero.side_type(s, nx, ny)
		if t == LiquidConstants.TYPE_WALL:
			continue
		var n := ny * s.width + nx
		var w := inv_c
		var p_n := s.p_air[n]
		if t == LiquidConstants.TYPE_FLUID:
			if ny > y:
				w = s.inv_rho[n]
			elif ny == y:
				w = (inv_c + s.inv_rho[n]) / 2
			p_n = src[n]
		else:
			assert(pressing_fits(w, p_n), "LiqJacobi.terms: an AIR side's weight is not under 2^29 or its p_air not 0 to 2^18 - 1 (N13, asserted at every AIR side, pressing or not)")
		wsum += w
		wp += w * p_n
		count += 1
	assert(weight_sum_fits(wsum), "LiqJacobi.terms: the weight sum is not a signed word of 0 or more (N14)")
	return PackedInt64Array([count, wsum, wp])


static func pressing_fits(weight: int, p_a: int) -> bool:
	## The guard of N13 in stage 8: the two factors of a pressing side's
	## product, the FLUID cell's weight 0 to 2^29 - 1 and the AIR cell's
	## p_air 0 to 2^18 - 1, so the product is under 2^47 and four of them
	## with the divergence's term stay inside the chain's 2^62.
	return weight >= 0 and weight < WEIGHT_END and p_a >= 0 and p_a < AIR_PRESSURE_END


static func weight_sum_fits(wsum: int) -> bool:
	## The guard of N14: stage 8's divisor, the sum of a cell's weights, a
	## signed word that is not negative, 0 to 2^31 - 1 (0 for a cell with
	## no contributing side, which divides nothing). Four weights of the
	## largest inv_rho a FLUID cell reads, 532_709_121, sum to
	## 2_130_836_484; at rho 128 four would be 2^31.
	return wsum >= 0 and LiquidMath.fits_i32(wsum)


static func _sweep(s: LiquidState, src: PackedInt32Array, dst: PackedInt32Array, against_over: bool, against_cur: bool) -> void:
	## One sweep: every cell of dst written from src by the rule above.
	## against_over: a store that differs from the value dst held, the
	## cell's pressure two sweeps before, sets the changed flag (false for
	## the first sweep, whose dst is scratch). against_cur: a store that
	## differs from the value read from src sets it (the last sweep of an
	## odd count).
	for y in range(s.height):
		for x in range(s.width):
			var c := y * s.width + x
			var cur := src[c]
			var out := 0
			if s.type[c] == LiquidConstants.TYPE_FLUID:
				var t := terms(s, src, x, y)
				var wsum := t[1]
				if wsum != 0:
					var p_new := LiquidMath.div_oriented_i64(t[2] - s.div[c] * SCALE, wsum)
					var delta := p_new - cur
					if delta >= -LiquidConstants.P_SETTLE_Q and delta <= LiquidConstants.P_SETTLE_Q:
						out = cur
					else:
						out = p_new
			if (against_over and out != dst[c]) or (against_cur and out != cur):
				s.changed[s.flag] = 1
			LiquidState.store(dst, c, out)
