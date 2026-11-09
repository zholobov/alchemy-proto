class_name LiqExtrapolate
extends RefCounted
## Stage 10 of the substep (liquids design 2026-11-02, 6.1 stage 10, 6.2;
## bounds B1 and B5): the face field extrapolated into the air beside the
## fluid, twice, so that the viscosity of stage 11 sees a field a face or
## two past the last TYPE_FLUID cell instead of the zeros stage 4 left
## there (the particles do not sample it: stage 12 zeroes these faces
## again before stage 13, below). A face is
## valid when stage 4 kept it (LiqWallZero.u_kept, v_kept: a TYPE_FLUID
## side and no wall side) and, from the second pass on, when an earlier
## pass filled it; a face is a candidate when it is not kept and has no
## wall side, which leaves the faces between two TYPE_AIR cells (a
## wall-sided face, the border's included, is never written here, and
## stage 12 would zero it anyway). Stage 12, stage 4's full pass again,
## zeroes every face written here too, so the field reaches the viscosity
## of stage 11 and not the particles: the first review of Tasks 9c to 9e
## asked for a wall-only stage 12 (ruling R27, 2026-11-09) so that the
## surface and carried particles would sample this field, and under it
## no disturbed scene rested, since stage 5 saves these faces at 0 and
## the FLIP delta on them is then the whole extrapolated value
## (stage_wall_zero.gd, tests/perf/liquids/REPORT.md); the particles
## sample the kept faces mixed with zeros, design 6.2 as amended. PASSES passes, the design's
## "extrapolate twice", each a dispatch over faces that share no writes
## (exact S1): a candidate reads its four neighbour faces of the same
## orientation, left, right, above and below in the face lattice (u(x
## +- 1, y) and u(x, y +- 1) for u(x, y), likewise for v; a neighbour off
## the lattice is ignored), as they were at the pass's start, and where n
## >= 1 of them are valid takes div_oriented(their sum, n), the oriented
## floor of their mean (B5: the magnitude divided, the sign restored, so a
## mirrored scene mirrors exactly), and becomes valid for the next pass;
## a candidate with no valid neighbour waits, so the field grows by one
## face per pass and a face three steps from a kept face is never
## reached. Validity in a pass is what it was at the pass's start: a face
## filled during the pass is not read as valid by its neighbours until
## the next, so the result is order-free. The rule is the float shader
## pflip_extrapolate.glsl's with stage 4's kept set as the valid set and
## the wall-sided faces excluded.
##
## Bounds and the GLSL's road: the sum of up to four signed words goes in
## two words (add64) through div_oriented64 on the GPU; the twin sums
## natively (ruling R7 of 2026-11-02) and divides through
## LiquidMath.div_oriented_i64. The mean of words fits a word, which
## LiquidState.store asserts (B1). The two masks are functions of the
## types alone (a candidate is a face between two TYPE_AIR cells; a face
## filled by pass k is a candidate within k steps of a kept face), so the
## GLSL keeps them as scratch sized once or recomputes them (S5).

const PASSES := 2
const DX: Array[int] = [-1, 1, 0, 0]
const DY: Array[int] = [0, 0, -1, 1]


static func run(s: LiquidState) -> void:
	## PASSES passes over the u lattice (width + 1 by height), then PASSES
	## over the v lattice (width by height + 1).
	var w := s.width
	var h := s.height
	var u_valid := PackedInt32Array()
	var u_candidate := PackedInt32Array()
	u_valid.resize(s.u.size())
	u_candidate.resize(s.u.size())
	for y in range(h):
		for x in range(w + 1):
			var f := s.u_index(x, y)
			var left := LiqWallZero.side_type(s, x - 1, y)
			var right := LiqWallZero.side_type(s, x, y)
			u_valid[f] = 1 if LiqWallZero.kept(left, right) else 0
			u_candidate[f] = 1 if candidate(left, right) else 0
	var v_valid := PackedInt32Array()
	var v_candidate := PackedInt32Array()
	v_valid.resize(s.v.size())
	v_candidate.resize(s.v.size())
	for y in range(h + 1):
		for x in range(w):
			var f := s.v_index(x, y)
			var above := LiqWallZero.side_type(s, x, y - 1)
			var below := LiqWallZero.side_type(s, x, y)
			v_valid[f] = 1 if LiqWallZero.kept(above, below) else 0
			v_candidate[f] = 1 if candidate(above, below) else 0
	for _k in range(PASSES):
		_pass(s.u, u_valid, u_candidate, w + 1, h)
	for _k in range(PASSES):
		_pass(s.v, v_valid, v_candidate, w, h + 1)


static func candidate(a: int, b: int) -> bool:
	## Whether a face between cells of types a and b is one the passes may
	## fill: not kept by stage 4 and with no wall side, so both sides
	## TYPE_AIR.
	return (not LiqWallZero.kept(a, b)
		and a != LiquidConstants.TYPE_WALL and b != LiquidConstants.TYPE_WALL)


static func _pass(faces: PackedInt32Array, valid: PackedInt32Array, is_candidate: PackedInt32Array,
		cols: int, rows: int) -> void:
	## One pass over a lattice of cols by rows faces: every candidate that
	## is not yet valid and has a valid neighbour takes the oriented mean
	## of its valid neighbours, read from a copy of the faces and the
	## validity as they were at the pass's start, and is marked valid for
	## the next pass.
	var src := faces.duplicate()
	var was_valid := valid.duplicate()
	for y in range(rows):
		for x in range(cols):
			var f := y * cols + x
			if is_candidate[f] == 0 or was_valid[f] == 1:
				continue
			var total := 0
			var n := 0
			for k in range(4):
				var nx := x + DX[k]
				var ny := y + DY[k]
				if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
					continue
				var g := ny * cols + nx
				if was_valid[g] == 1:
					total += src[g]
					n += 1
			if n > 0:
				LiquidState.store(faces, f, LiquidMath.div_oriented_i64(total, n))
				valid[f] = 1
