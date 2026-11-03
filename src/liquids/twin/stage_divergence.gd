class_name LiqDivergence
extends RefCounted
## Stage 7 of the substep (liquids design 2026-11-02, 6.1 stage 7; section
## 5; bounds B1 and B5): the divergence of every TYPE_FLUID cell, with the
## density correction. The divergence is the cell's outflow through its
## four faces, u[u_index(x + 1, y)] - u[u_index(x, y)] + v[v_index(x, y +
## 1)] - v[v_index(x, y)] (u positive rightward, v positive downward), in
## POS_ONE per tick as the faces are; the solve of stage 8 reads it as its
## right-hand side. Then, where fill_all is above FRAC_ONE, ((fill_all -
## FRAC_ONE) * DENSITY_STIFFNESS_Q) >> 20 is taken from it: the crowded
## cell is read as one with that much inflow, so the solve pushes it
## apart, by DENSITY_STIFFNESS_Q / FRAC_ONE of its excess per substep (the
## float solver's stiffness as an integer rational; the fill counts every
## particle, bubbles included, design 4 and the builder check's question
## 2). Every other cell's divergence is 0: an AIR cell has no equation and
## a WALL cell no flow, whatever their faces or fills hold. A dispatch
## over cells that share no writes (exact S1), each reading its four faces
## and its own fill.
##
## Bounds: at this stage a face is a mean of capped velocities plus the
## gravity quantum, under VEL_CAP_Q + GRAVITY_SUBSTEP_Q in magnitude, so
## the four-term sum is under 2^22; the excess is non-negative and under
## 2^31, its product with the stiffness under 2^46, one unsigned product
## (the GLSL's umulExtended, its two words shifted by 20 as stage 2's mass
## chain) that the twin forms natively (ruling R7 of 2026-11-02); the
## shift is on a non-negative product (B5), and the correction, under
## 2^26, leaves the difference inside a word, which LiquidState.store
## asserts (B1).


static func run(s: LiquidState) -> void:
	## Writes div for every cell by the rule above.
	var w := s.width
	for y in range(s.height):
		for x in range(w):
			var c := y * w + x
			var d := 0
			if s.type[c] == LiquidConstants.TYPE_FLUID:
				d = (s.u[s.u_index(x + 1, y)] - s.u[s.u_index(x, y)]
					+ s.v[s.v_index(x, y + 1)] - s.v[s.v_index(x, y)])
				var excess := s.fill_all[c] - FixedMath.FRAC_ONE
				if excess > 0:
					d -= (excess * LiquidConstants.DENSITY_STIFFNESS_Q) >> FixedMath.FRAC_SHIFT
			LiquidState.store(s.div, c, d)
