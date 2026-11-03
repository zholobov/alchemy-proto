class_name LiqGravity
extends RefCounted
## Stage 6 of the substep (liquids design 2026-11-02, 6.1 stage 6; design
## 4's rate as an integer rational, exact R4): gravity on the grid. Every
## v face with a TYPE_FLUID cell on either side and no TYPE_WALL side adds
## GRAVITY_SUBSTEP_Q, the per-substep quantum of 60 cells per second
## squared, (60 * POS_ONE) / (TICK_HZ * TICK_HZ * SUBSTEPS_PER_TICK) =
## 3276, floored once in LiquidConstants; v is positive downward, so the
## quantum is added. The faces are exactly the v faces stage 4 kept, read
## by stage 4's own predicate (LiqWallZero.v_kept) on the types stage 3
## wrote, so no face the wall zero cleared takes gravity, and a face
## between a FLUID cell and an AIR cell, the free surface's, does. Gravity
## is on the grid, not on the particles, so a resting pool's projection
## sees it and cancels it in the same solve; a particle in an AIR cell
## takes the same quantum from stage 14 (6.2). A dispatch over v faces
## that share no writes (exact S1); a face is a mean of capped velocities
## plus the quanta of the substeps since, far inside a word, and every
## store asserts the fit (B1) through LiquidState.store.


static func run(s: LiquidState) -> void:
	## Adds the gravity quantum to every v face stage 4 keeps.
	var w := s.width
	var h := s.height
	for y in range(h + 1):
		for x in range(w):
			if LiqWallZero.v_kept(s, x, y):
				var f := s.v_index(x, y)
				LiquidState.store(s.v, f, s.v[f] + LiquidConstants.GRAVITY_SUBSTEP_Q)
