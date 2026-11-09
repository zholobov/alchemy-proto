class_name LiqAdvect
extends RefCounted
## Stage 14 of the substep (liquids design 2026-11-02, 6.1 stage 14, 6.2
## and 6.8; design 4's carries; bounds B1 and B5; exact R1; rulings R5,
## R7, R10 and R13 of 2026-11-02): advection. Every live particle, in
## index order (the GPU in any order: a particle writes its own words
## alone and reads the mask, exact S1), moves by its velocity over the
## substep with the wall test against the obstacle mask on x, then y, and
## the push-out of a particle inside a wall; a dead particle (amount 0)
## is skipped and keeps its words (R10: absent to every stage until
## compaction). First, gravity on a particle in a
## TYPE_AIR cell that the cell below does not carry
## (LiqBuoyancy.carried_below; ruling R25 of 2026-11-09): vel_y +=
## GRAVITY_SUBSTEP_Q, the quantum stage 6 adds to the faces, then the cap
## on vel_y (6.2: free flight and the pool share one gravity; a FLUID
## cell's particle took the grid's through stage 13 and takes none here,
## and so does a carried AIR-cell particle, a film on a full layer or a
## drop on the floor, which stage 13 blended like a pool particle: the
## layer carries its weight as the floor carries a drop's, R25 after
## probe 2b of tests/perf/liquids/REPORT.md). Then per axis the step:
## total = vel + carry,
## step = div_oriented(total, SUBSTEPS_PER_TICK), carry = total - step *
## SUBSTEPS_PER_TICK, so the carry stays under SUBSTEPS_PER_TICK in
## magnitude with the sign of the total and a velocity of v per tick
## moves exactly v over the tick's 12 substeps (R1: the remainder is
## kept, as the powder and gas passes keep their carries), by
## orientation (B5): 100 steps 8, 8, 9 with the carries 4, 8, 0 and -100
## the mirror -8, -8, -9, where a floor would step -9, -8, -8. x moves
## first: new_x = pos_x + step_x; when new_x is off the grid or the cell
## (new_x >> POS_SHIFT, pos_y >> POS_SHIFT) is an obstacle, x is clamped
## to the current cell's edge nearest the wall, (cell_x + 1) * POS_ONE -
## 1 for a step to the right and cell_x * POS_ONE for one to the left,
## and vel_x and carry_x are zeroed (the wall takes the momentum: the
## float solver's SAFE_MARGIN clamp made exact, 6.6); else pos_x = new_x.
## A step of 0 lands in the particle's own cell and tests nothing. Then y
## likewise, its landing cell read with the updated x. The cap keeps a
## step under a cell (VEL_CAP_Q plus a carry, over 12, is at most 54_614
## < POS_ONE), so the landing cell is the current one or its neighbour
## and the edge nearest the wall is the edge against it. Then both
## positions are clamped to [0, width * POS_ONE - 1] and [0, height *
## POS_ONE - 1], design 4's invariant (a no-op after the wall test, which
## keeps a particle on the grid; the guard is stated so the GLSL carries
## it). Finally the push-out (6.8): a particle whose cell is an obstacle,
## the mask having changed under it at the tick boundary, moves to the
## centre, cell * POS_ONE + POS_ONE / 2 on both axes, of the first open
## 4-neighbour in the order up, down, left, right, with velocity 0 and
## carries 0; with no open neighbour it stays. The mask is read directly
## (the vessel's wall plus the settled powder, 6.8); stage 3 types every
## masked cell TYPE_WALL, so the type would read the same, and the
## gravity test alone reads the type.
##
## Bounds and the GLSL's road: every sum here is one the GPU forms in a
## word, a capped velocity plus a carry under 12 (asserted to fit, as the
## GPU's one-word sum), a position inside the grid plus a step under a
## cell; nothing needs two words, and the one division is by orientation
## (LiquidMath.div_oriented_i64 here, R13: the law of div_oriented, which
## the GLSL applies to its one word). The stored words go through
## LiquidState.set_particle (B1): a position inside the grid, a capped
## velocity, a carry under 12.

const HALF := FixedMath.POS_ONE / 2
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
## The push-out's search order: up, down, left, right (y grows downward).
const DX: Array[int] = [0, 0, -1, 1]
const DY: Array[int] = [-1, 1, 0, 0]


static func run(s: LiquidState) -> void:
	## Moves every particle: gravity in the air, the two axis steps with
	## their wall tests, the grid clamp, the push-out.
	var w := s.width
	var h := s.height
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) == 0:
			continue
		var px := s.particle(i, LiquidConstants.W_POS_X)
		var py := s.particle(i, LiquidConstants.W_POS_Y)
		var vx := s.particle(i, LiquidConstants.W_VEL_X)
		var vy := s.particle(i, LiquidConstants.W_VEL_Y)
		var carry_x := s.particle(i, LiquidConstants.W_CARRY_X)
		var carry_y := s.particle(i, LiquidConstants.W_CARRY_Y)
		var cx := px >> FixedMath.POS_SHIFT
		var cy := py >> FixedMath.POS_SHIFT
		if s.type[cy * w + cx] == LiquidConstants.TYPE_AIR and not LiqBuoyancy.carried_below(s, i):
			vy = clampi(vy + LiquidConstants.GRAVITY_SUBSTEP_Q, -LiquidConstants.VEL_CAP_Q, LiquidConstants.VEL_CAP_Q)
		var total_x := vx + carry_x
		assert(LiquidMath.fits_i32(total_x), "LiqAdvect: vel_x plus carry_x does not fit a signed word")
		var step_x := LiquidMath.div_oriented_i64(total_x, SUBSTEPS)
		carry_x = total_x - step_x * SUBSTEPS
		if step_x != 0:
			var new_x := px + step_x
			if _blocked(s, new_x, py):
				px = (cx + 1) * FixedMath.POS_ONE - 1 if step_x > 0 else cx * FixedMath.POS_ONE
				vx = 0
				carry_x = 0
			else:
				px = new_x
		var total_y := vy + carry_y
		assert(LiquidMath.fits_i32(total_y), "LiqAdvect: vel_y plus carry_y does not fit a signed word")
		var step_y := LiquidMath.div_oriented_i64(total_y, SUBSTEPS)
		carry_y = total_y - step_y * SUBSTEPS
		if step_y != 0:
			var new_y := py + step_y
			if _blocked(s, px, new_y):
				py = (cy + 1) * FixedMath.POS_ONE - 1 if step_y > 0 else cy * FixedMath.POS_ONE
				vy = 0
				carry_y = 0
			else:
				py = new_y
		px = clampi(px, 0, w * FixedMath.POS_ONE - 1)
		py = clampi(py, 0, h * FixedMath.POS_ONE - 1)
		cx = px >> FixedMath.POS_SHIFT
		cy = py >> FixedMath.POS_SHIFT
		if s.obstacle[cy * w + cx] == 1:
			for k in range(4):
				var nx := cx + DX[k]
				var ny := cy + DY[k]
				if nx < 0 or ny < 0 or nx >= w or ny >= h or s.obstacle[ny * w + nx] == 1:
					continue
				px = nx * FixedMath.POS_ONE + HALF
				py = ny * FixedMath.POS_ONE + HALF
				vx = 0
				vy = 0
				carry_x = 0
				carry_y = 0
				break
		s.set_particle(i, LiquidConstants.W_POS_X, px)
		s.set_particle(i, LiquidConstants.W_POS_Y, py)
		s.set_particle(i, LiquidConstants.W_VEL_X, vx)
		s.set_particle(i, LiquidConstants.W_VEL_Y, vy)
		s.set_particle(i, LiquidConstants.W_CARRY_X, carry_x)
		s.set_particle(i, LiquidConstants.W_CARRY_Y, carry_y)


static func _blocked(s: LiquidState, x: int, y: int) -> bool:
	## Whether the position (x, y) is off the grid or inside a cell the
	## obstacle mask marks.
	if x < 0 or y < 0 or x >= s.width * FixedMath.POS_ONE or y >= s.height * FixedMath.POS_ONE:
		return true
	return s.obstacle[(y >> FixedMath.POS_SHIFT) * s.width + (x >> FixedMath.POS_SHIFT)] == 1
