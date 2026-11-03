class_name LiqWallZero
extends RefCounted
## Stage 4 of the substep, run again as stage 12 (liquids design
## 2026-11-02, 6.1 stages 4 and 12): zeroes every face that has no
## TYPE_FLUID cell on either side or a TYPE_WALL cell on either side, so
## the faces the solve, the extrapolation and the particles read carry
## velocity only between fluid and the open air beside it, never into or
## along a wall, and a face a cell left behind in turning to air holds no
## stale value. A face's two sides are the cells it separates: the u face
## u_index(x, y) separates (x - 1, y) from (x, y) and the v face
## v_index(x, y) separates (x, y - 1) from (x, y); a face on the grid's
## border (x = 0 or width for u, y = 0 or height for v) has one cell, and
## its missing side counts as a wall, so every border face is zeroed. The
## rule is the float shader fluid_wall_zero.glsl's "at least one FLUID
## side" made stricter by the wall test, which keeps the solve's boundary
## impermeable from stage 4 on. The types are the ones stage 3 wrote; the
## second run, after the viscosity, reads the same ones. The predicate is
## public (kept, side_type, u_kept, v_kept) because the later stages that
## act on "a face with a fluid side" (gravity, the gradient, the viscosity)
## act on exactly the faces this stage keeps, and read the rule here. A
## dispatch over faces that share no writes (exact S1): a kept face is not
## written, a zeroed one takes 0, which fits every word, so no store here
## needs the guard of B1.


static func run(s: LiquidState) -> void:
	## Zeroes the u faces, then the v faces, that the rule does not keep.
	var w := s.width
	var h := s.height
	for y in range(h):
		for x in range(w + 1):
			if not u_kept(s, x, y):
				s.u[s.u_index(x, y)] = 0
	for y in range(h + 1):
		for x in range(w):
			if not v_kept(s, x, y):
				s.v[s.v_index(x, y)] = 0


static func kept(a: int, b: int) -> bool:
	## The rule: whether a face between cells of types a and b keeps its
	## velocity, at least one side TYPE_FLUID and neither side TYPE_WALL.
	return ((a == LiquidConstants.TYPE_FLUID or b == LiquidConstants.TYPE_FLUID)
		and a != LiquidConstants.TYPE_WALL and b != LiquidConstants.TYPE_WALL)


static func side_type(s: LiquidState, x: int, y: int) -> int:
	## The type of cell (x, y) as a face's side: TYPE_WALL for a cell
	## outside the grid, the missing side of a border face.
	if x < 0 or y < 0 or x >= s.width or y >= s.height:
		return LiquidConstants.TYPE_WALL
	return s.type[y * s.width + x]


static func u_kept(s: LiquidState, x: int, y: int) -> bool:
	## Whether the u face u_index(x, y), between (x - 1, y) and (x, y), is
	## kept; x runs 0 to width.
	return kept(side_type(s, x - 1, y), side_type(s, x, y))


static func v_kept(s: LiquidState, x: int, y: int) -> bool:
	## Whether the v face v_index(x, y), between (x, y - 1) and (x, y), is
	## kept; y runs 0 to height.
	return kept(side_type(s, x, y - 1), side_type(s, x, y))
