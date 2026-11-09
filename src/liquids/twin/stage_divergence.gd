class_name LiqDivergence
extends RefCounted
## Stage 7 of the substep (liquids design 2026-11-02, 6.1 stage 7; section
## 5; bounds B1 and B5; ruling R26 of 2026-11-09): the divergence of every
## TYPE_FLUID cell, with the density correction on both sides of the
## target. The divergence is the cell's outflow through its four faces,
## u[u_index(x + 1, y)] - u[u_index(x, y)] + v[v_index(x, y + 1)] -
## v[v_index(x, y)] (u positive rightward, v positive downward), in
## POS_ONE per tick as the faces are; the solve of stage 8 reads it as its
## right-hand side. Then the correction (correction, one function for the
## stage and for the probe's knobbed solver, which re-forms it at a
## candidate stiffness): where fill_all is above FRAC_ONE, ((fill_all -
## FRAC_ONE) * DENSITY_STIFFNESS_Q) >> 20 is taken from it: the crowded
## cell is read as one with that much inflow, so the solve pushes it
## apart, by DENSITY_STIFFNESS_Q / FRAC_ONE of its excess per substep (the
## float solver's stiffness as an integer rational; the fill counts every
## particle, bubbles included, design 4 and the builder check's question
## 2); and where fill_all is under FRAC_ONE and the cell is not at a free
## surface, ((FRAC_ONE - fill_all) * DENSITY_STIFFNESS_Q) >> 20 is added:
## the hole is read as one with that much outflow, so the solve lowers
## its pressure and draws fluid in, closing it (R26, after probe 2b and
## the carried law of R25, tests/perf/liquids/REPORT.md: the one-sided
## correction left a disturbed pool a cell taller with the holes a
## passage had opened, and the particles those holes displaced onto the
## surface kept it simmering; incompressibility under the surface means a
## cell of liquid is a cell, the design's target FRAC_ONE read in both
## directions, at the one stiffness). A cell is at a free surface
## (at_free_surface) when the cell directly above it is not an obstacle
## (the mask of 6.8) and holds liquid and sediment under
## CellWorld.LIQ_MIN_Q (this substep's fill_liquid of stage 3: open air,
## or a gas pocket, above it), or when it lies in the top row (ruling R28
## of 2026-11-09: the grid's top edge is open sky for every rule, as it
## is for the conversion of R19); such a cell is never pulled on, since
## the surface may be partial, which is where a pool's fractional height
## lives. A cell under an obstacle is interior. Every other cell's divergence is 0: an AIR cell has no
## equation and a WALL cell no flow, whatever their faces or fills hold. A
## dispatch over cells that share no writes (exact S1), each reading its
## four faces, its own fill and the cell above's fill_liquid and mask.
##
## Bounds: at this stage a face is a mean of capped velocities plus the
## gravity quantum, under VEL_CAP_Q + GRAVITY_SUBSTEP_Q in magnitude, so
## the four-term sum is under 2^22; the excess is non-negative and under
## 2^31, its product with the stiffness under 2^46, one unsigned product
## (the GLSL's umulExtended, its two words shifted by 20 as stage 2's mass
## chain) that the twin forms natively (ruling R7 of 2026-11-02), and the
## deficit, under FRAC_ONE / 2 for a FLUID cell (fill_all is at least
## FLUID_FILL_Q), under 2^34 with the stiffness, the same product and
## shift; each shift is on a non-negative product (B5), and the
## correction, under 2^26, leaves the sum inside a word, which
## LiquidState.store asserts (B1).


static func run(s: LiquidState) -> void:
	## Writes div for every cell by the rule above.
	var w := s.width
	for y in range(s.height):
		for x in range(w):
			var c := y * w + x
			var d := 0
			if s.type[c] == LiquidConstants.TYPE_FLUID:
				d = (s.u[s.u_index(x + 1, y)] - s.u[s.u_index(x, y)]
					+ s.v[s.v_index(x, y + 1)] - s.v[s.v_index(x, y)]
					+ correction(s, c, LiquidConstants.DENSITY_STIFFNESS_Q))
			LiquidState.store(s.div, c, d)


static func correction(s: LiquidState, c: int, stiffness: int) -> int:
	## The correction's term for FLUID cell c at the given stiffness (the
	## constant here; a candidate in the probe), added to the outflow:
	## -((fill_all - FRAC_ONE) * stiffness) >> 20 for an over-full cell,
	## ((FRAC_ONE - fill_all) * stiffness) >> 20 for an under-full cell not
	## at a free surface, 0 for a cell at the target and for a free-surface
	## cell under it. Both products are of non-negative words and the
	## shifts floors (B5).
	var excess := s.fill_all[c] - FixedMath.FRAC_ONE
	if excess > 0:
		return -((excess * stiffness) >> FixedMath.FRAC_SHIFT)
	if excess < 0 and not at_free_surface(s, c):
		return ((-excess) * stiffness) >> FixedMath.FRAC_SHIFT
	return 0


static func at_free_surface(s: LiquidState, c: int) -> bool:
	## Whether cell c is at a free surface (R26, R28): it lies in the top
	## row (the grid's top edge is open sky), or the cell directly above it
	## is not an obstacle and holds liquid and sediment under
	## CellWorld.LIQ_MIN_Q (open air or a gas pocket). A cell under an
	## obstacle is interior.
	var above := c - s.width
	if above < 0:
		return true
	if s.obstacle[above] == 1:
		return false
	return s.fill_liquid[above] < CellWorld.LIQ_MIN_Q
