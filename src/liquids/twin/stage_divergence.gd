class_name LiqDivergence
extends RefCounted
## Stage 7 of the substep (liquids design 2026-11-02, 6.1 stage 7; section
## 5; bound B1; settling design 2026-11-23, 6.1): the divergence of every
## TYPE_FLUID cell, and nothing else. The divergence is the cell's
## outflow through its four faces, u[u_index(x + 1, y)] - u[u_index(x,
## y)] + v[v_index(x, y + 1)] - v[v_index(x, y)] (u positive rightward, v
## positive downward), in POS_ONE per tick as the faces are; the solve of
## stage 8 reads it as its right-hand side. Every other cell's divergence
## is 0: an AIR cell has no equation and a WALL cell no flow, whatever
## their faces hold. A dispatch over cells that share no writes (exact
## S1), each reading its four faces.
##
## The density correction is gone (settling design 6.1: "Stage 7's
## density correction is removed, on both sides of the target"). Until
## the settling plan's Task 14 the stage took ((fill_all - FRAC_ONE) *
## DENSITY_STIFFNESS_Q) >> 20 from an over-full cell's divergence and
## added the mirrored term to an under-full interior cell's (rulings R26
## and R28 of 2026-11-09), so that the solve pushed a crowded cell apart
## and drew a hole closed. That was the one term by which a cell's fill
## entered the pressure, and with a particle far larger than the term's
## rest band a poured pool hunted on it and did not rest (the settling
## design's section 1 and 7.4). A cell's fill is now the settle stage's
## business alone: stage 14b's compression term relieves an over-full
## cell and its moves and shares fill a hole (LiqSettle), each by whole
## quanta that reach a fixed point. The pressure is then the pressure of
## an incompressible flow under gravity and holds no fill. The device's
## stage (liq_divergence.glsl) dropped the correction at the settling
## plan's Task 16, and DENSITY_STIFFNESS_Q left LiquidConstants with it,
## the push block's word that carried it reserved and 0.
##
## Bounds: at this stage a face is a mean of capped velocities plus the
## gravity quantum, under VEL_CAP_Q + GRAVITY_SUBSTEP_Q in magnitude, so
## the four-term sum is under 2^22 and inside a word, which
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
					+ s.v[s.v_index(x, y + 1)] - s.v[s.v_index(x, y)])
			LiquidState.store(s.div, c, d)
