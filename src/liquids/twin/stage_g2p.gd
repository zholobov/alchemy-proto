class_name LiqG2p
extends RefCounted
## Stage 13 of the substep (liquids design 2026-11-02, 6.1 stage 13, 6.2
## and 6.4; bounds B1, B2 and B5; rulings R7, R12 and R13 of 2026-11-02):
## grid to particle. Every live particle whose cell is TYPE_FLUID, or
## TYPE_AIR with the cell below carrying it (blends, on
## LiqBuoyancy.carried_below; ruling R25 of 2026-11-09: the cell below is
## an obstacle, off the grid, or full with a majority not lighter than
## the particle), in index order (the GPU in any order: a particle writes
## its own words alone, exact S1), samples the new face field (u, v) and
## the saved one
## (u_old, v_old, stage 5's copies) bilinearly at the faces and with the
## weights of stage 2 (LiqP2g.stencil: the u lattice at (pos_x, pos_y -
## POS_ONE / 2), the v lattice at (pos_x - POS_ONE / 2, pos_y), each
## sample clamped to its lattice's span, the four weights each the
## product of two POS_ONE fractions floored once, B2) and blends per
## axis: pic the sample of the new field, old the sample of the saved
## one, delta = pic - old, and vel = vel + delta * FLIP_NUM / FLIP_DEN +
## (pic - vel) * (FLIP_DEN - FLIP_NUM) / FLIP_DEN, the PIC/FLIP blend at
## 19 / 20 (the float solver's 0.95; a numerical constant, the same for
## every liquid, not data), each quotient by orientation (B5: a mirrored
## scene blends to the mirrored velocity, where a floor would pull a
## leftward flow one quantum more than a rightward one). Where the four
## samples, pic and old on both axes, are all under REST_SPEED_Q in
## magnitude the field is at rest (field_at_rest; S20 of the settling
## design's amendment 1, 2026-12-14, 5.2) and the FLIP term is 0 in both
## axes: the blend reads the new sample for the saved one, so delta is 0
## and vel = vel + (pic - vel) * (FLIP_DEN - FLIP_NUM) / FLIP_DEN. Why: a
## field under the rest speed before and after the solve is a field at
## rest by the rest rule's own word, and the difference of two such
## fields is the solve's slack (a quantum a cell, summed over the
## column), not an acceleration. Without the rule a resting particle was
## shielded from the slack by the rest rule and a moving one was not, so
## one particle in one pool had two stable states, 0 and creeping at
## about 20 times the slack; with it a creeping particle closes a
## twentieth of its distance to the field a substep and comes to rest.
## Then the rest
## rule (6.4): a particle whose speed is under REST_SPEED_Q in both axes
## has both set to 0, a damping law on momentum stated as one, which
## deletes no matter and makes a resting pool's fixed point reachable;
## then the cap, each axis clamped to [-VEL_CAP_Q, VEL_CAP_Q] (design 4).
## A particle in an AIR cell the layer below does not carry, or in a WALL
## cell, is untouched by this stage (6.2: a droplet in flight keeps its
## own velocity, the float solver's skip, and takes gravity from stage
## 14; a particle inside a wall is stage 14's push-out case), and so is a
## dead one (amount 0; ruling R10 of 2026-11-02: absent to every stage
## until compaction). A carried AIR-cell particle, a film on a full cell
## or a drop on the floor, is a pool particle here and in stage 14 (R25,
## after probe 2b of tests/perf/liquids/REPORT.md: in free fall it fell
## straight back into the full cell under it, which the density
## correction then threw up again, a pump that kept a disturbed surface
## simmering for ever; carried, it samples the kept faces of the cell
## below it mixed with the zeros stage 12 leaves between AIR cells, the
## field actually sampled (6.2 as amended after ruling R27's fallback,
## stage_wall_zero.gd), and rests as a drop on the floor does).
##
## The sample (R12): the four weights sum to 65_534 in general and to
## WEIGHT_ONE = 65_536 only when fx * fy ≡ 0 mod 2^16 (the four products
## are congruent to r, -r, -r and r mod 2^16 with r = fx * fy mod 2^16,
## so their floors drop fractional parts summing to exactly 2 unless r is
## 0), so a sample is div_oriented(Σ w_i * u_i, Σ w_i) over the actual
## weight sum, never a shift by WEIGHT_SHIFT, which would read a uniform
## field short by 2 / 65_536 of itself and drag every velocity toward 0
## by that share per substep; 0 when the weight sum is 0, which no sample
## inside the grid produces (the face at the sample's floor always
## exists, so the sum is 65_534 or 65_536): the branch is the GLSL's
## division-by-zero shield.
##
## Bounds and the GLSL's road: w_i * u_i is a weight of at most
## WEIGHT_ONE times a face word, one signed product (imulExtended), and
## the four sum into two words (add64) which div_oriented64 divides by
## the weight sum, a word; the twin sums natively and divides through
## LiquidMath.div_oriented_i64 (R7, R13), whose quotient, a weighted mean
## of words, fits a word (asserted there). delta * FLIP_NUM and (pic -
## vel) * (FLIP_DEN - FLIP_NUM) are one signed product each, divided by
## FLIP_DEN the same way. delta and pic - vel are differences the GPU
## forms in one word, and the blended velocity a sum of three words it
## forms in one, so the twin asserts that each fits a signed word (a wrap
## there would be the GPU's, silent); the stored velocity goes through
## LiquidState.set_particle (B1), inside a word by the cap in any case.
## The still field's four comparisons are of words, and a sample may be
## any word, so a device that asks them compares with both ends (over
## -REST_SPEED_Q and under REST_SPEED_Q): the magnitude of -2^31 is no
## signed word, which the twin's 64 bits hide.

const HALF := FixedMath.POS_ONE / 2
## The PIC share of the blend, FLIP_DEN - FLIP_NUM = 1 of 20.
const PIC_NUM := LiquidConstants.FLIP_DEN - LiquidConstants.FLIP_NUM


static func run(s: LiquidState) -> void:
	## Blends, rests and caps every particle in a FLUID cell and every
	## carried particle in an AIR cell.
	var w := s.width
	var h := s.height
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) == 0 or not blends(s, i):
			continue
		var px := s.particle(i, LiquidConstants.W_POS_X)
		var py := s.particle(i, LiquidConstants.W_POS_Y)
		var pic_x := sample(s.u, px, py - HALF, w, h - 1, w + 1)
		var old_x := sample(s.u_old, px, py - HALF, w, h - 1, w + 1)
		var pic_y := sample(s.v, px - HALF, py, w - 1, h, w)
		var old_y := sample(s.v_old, px - HALF, py, w - 1, h, w)
		if field_at_rest(pic_x, old_x, pic_y, old_y):
			old_x = pic_x
			old_y = pic_y
		var vx := _blend(s.particle(i, LiquidConstants.W_VEL_X), pic_x, old_x)
		var vy := _blend(s.particle(i, LiquidConstants.W_VEL_Y), pic_y, old_y)
		if absi(vx) < LiquidConstants.REST_SPEED_Q and absi(vy) < LiquidConstants.REST_SPEED_Q:
			vx = 0
			vy = 0
		s.set_particle(i, LiquidConstants.W_VEL_X, clampi(vx, -LiquidConstants.VEL_CAP_Q, LiquidConstants.VEL_CAP_Q))
		s.set_particle(i, LiquidConstants.W_VEL_Y, clampi(vy, -LiquidConstants.VEL_CAP_Q, LiquidConstants.VEL_CAP_Q))


static func blends(s: LiquidState, i: int) -> bool:
	## Whether this stage blends live particle i: its cell is TYPE_FLUID, or
	## TYPE_AIR and the cell below carries it (R25). The one selector, which
	## the probe's knobbed solver (tests/perf/liquids/probe_twin_solver.gd)
	## reads too; a WALL cell's particle is never blended.
	var t := s.type[s.cell_of_particle(i)]
	return t == LiquidConstants.TYPE_FLUID or (t == LiquidConstants.TYPE_AIR and LiqBuoyancy.carried_below(s, i))


static func field_at_rest(pic_x: int, old_x: int, pic_y: int, old_y: int) -> bool:
	## S20: whether the field a particle samples is at rest, its samples of
	## the new field (pic) and of the saved one (old) all under REST_SPEED_Q
	## in magnitude on both axes. The stage then blends with no FLIP term,
	## the saved sample read as the new one; the probe's restated blend
	## (tests/perf/liquids/probe_twin_solver.gd) reads the same predicate.
	return (absi(pic_x) < LiquidConstants.REST_SPEED_Q and absi(old_x) < LiquidConstants.REST_SPEED_Q
		and absi(pic_y) < LiquidConstants.REST_SPEED_Q and absi(old_y) < LiquidConstants.REST_SPEED_Q)


static func sample(faces: PackedInt32Array, sx: int, sy: int, top_x: int, top_y: int, stride: int) -> int:
	## The bilinear sample of one lattice at (sx, sy): div_oriented(Σ w_i *
	## faces[f_i], Σ w_i) over the faces and weights of LiqP2g.stencil (the
	## lattice's faces indexed 0 to top_x by 0 to top_y with stride faces
	## per row, a face past the end skipped), the actual weight sum (R12);
	## 0 when that sum is 0.
	var st := LiqP2g.stencil(sx, sy, top_x, top_y, stride)
	var acc := 0
	var wsum := 0
	for k in range(4):
		if st[k] >= 0:
			acc += st[4 + k] * faces[st[k]]
			wsum += st[4 + k]
	if wsum == 0:
		return 0
	return LiquidMath.div_oriented_i64(acc, wsum)


static func _blend(vel: int, pic: int, old: int) -> int:
	## vel + (pic - old) * FLIP_NUM / FLIP_DEN + (pic - vel) * (FLIP_DEN -
	## FLIP_NUM) / FLIP_DEN, the quotients by orientation; the two
	## differences and the sum are asserted to fit a signed word, as the
	## GPU forms them.
	var delta := pic - old
	var pull := pic - vel
	assert(LiquidMath.fits_i32(delta) and LiquidMath.fits_i32(pull), "LiqG2p: a difference does not fit a signed word")
	var blended := (vel + LiquidMath.div_oriented_i64(delta * LiquidConstants.FLIP_NUM, LiquidConstants.FLIP_DEN)
		+ LiquidMath.div_oriented_i64(pull * PIC_NUM, LiquidConstants.FLIP_DEN))
	assert(LiquidMath.fits_i32(blended), "LiqG2p: the blended velocity does not fit a signed word")
	return blended
