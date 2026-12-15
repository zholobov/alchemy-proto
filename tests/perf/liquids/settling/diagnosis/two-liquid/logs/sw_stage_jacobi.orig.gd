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
## operands, a floor) and w_n * p_n; a TYPE_AIR neighbour contributes w_n
## = inv_rho_c with p = 0 (the free surface, the fixed side of the solve);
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
## (design 6.4; ruling R17 of 2026-11-02): p is state between substeps,
## so a sweep that writes a cell a value other than the current one (the
## FLUID cell's new pressure, or the 0 of a cell that is no longer FLUID
## and held a stale pressure) sets changed[flag]; a converged solve
## writes every cell as it is and leaves the flag clear, which is what
## lets a resting pool sleep. The copy after an odd count moves the
## result into p and sets nothing.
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

const SCALE := 1 << LiquidConstants.INV_RHO_SHIFT
const DX: Array[int] = [-1, 1, 0, 0]
const DY: Array[int] = [0, 0, -1, 1]


static func run(s: LiquidState, iterations: int) -> void:
	## iterations sweeps from p, alternating the two buffers; p holds the
	## result.
	var src := s.p
	var dst := s.p_next
	for _k in range(iterations):
		_sweep(s, src, dst)
		var held := src
		src = dst
		dst = held
	if iterations % 2 == 1:
		for c in range(s.cell_count):
			s.p[c] = s.p_next[c]


static func terms(s: LiquidState, src: PackedInt32Array, x: int, y: int) -> PackedInt64Array:
	## The contributing neighbours of cell (x, y) in a sweep reading src, as
	## [count, Σ w_n, Σ w_n p_n]: the gather of the rule above, the weight
	## sum a word and the weighted sum a 64-bit value.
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
		if t == LiquidConstants.TYPE_FLUID:
			var n := ny * s.width + nx
			var w := (inv_c + s.inv_rho[n]) / 2
			wsum += w
			wp += w * src[n]
		else:
			wsum += inv_c
		count += 1
	return PackedInt64Array([count, wsum, wp])


static func _sweep(s: LiquidState, src: PackedInt32Array, dst: PackedInt32Array) -> void:
	## One sweep: every cell of dst written from src by the rule above; a
	## write that differs from the current value sets the changed flag.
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
			if out != cur:
				s.changed[s.flag] = 1
			LiquidState.store(dst, c, out)
