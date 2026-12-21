class_name LiqP2g
extends RefCounted
## Stage 2 of the substep (liquids design 2026-11-02, 6.1 and 6.2; bounds
## B2 and B3): particle to grid. Every live particle, in index order (the
## GPU in any order: the sums are integer atomic adds, so the order is
## free, exact S4), adds vel * weight and weight to the four u faces and
## the four v faces around it, and its amount, energy and, for a liquid,
## its viscosity to its cell (the mass is stage 3b's since ruling R24 of
## 2026-11-09: the density a particle loads its cell with depends on
## stage 3's dominant substance). A particle in an AIR or a WALL cell
## contributes like any other (6.2: a droplet in flight has a velocity to
## sample; stage 4 zeroes the wall faces); a dead one (amount 0: converted
## or consumed and not yet compacted) contributes nothing, neither weight
## nor velocity (ruling R10 of 2026-11-02; exact R3: a zero amount is an
## empty slot), so a converted bubble stops shaping the faces at once.
##
## The staggered lattices: the u face u(x, y), left of cell (x, y), sits
## at (x * POS_ONE, y * POS_ONE + POS_ONE / 2), x from 0 to width and y
## from 0 to height - 1; the v face v(x, y), above cell (x, y), at (x *
## POS_ONE + POS_ONE / 2, y * POS_ONE), x to width - 1 and y to height. A
## particle's sample on a lattice is its position less the lattice's half
## offset, clamped to the lattice's span [0, top * POS_ONE] on each axis
## (top the last face index on that axis), as the float solver clamped its
## position to half a cell inside the grid: the floors i0 = sample >>
## POS_SHIFT and the fractions f = sample & (POS_ONE - 1) name the faces
## (i0, j0), (i0 + 1, j0), (i0, j0 + 1), (i0 + 1, j0 + 1) with the weights
## ((POS_ONE - fx) * (POS_ONE - fy)) >> WEIGHT_SHIFT, (fx * (POS_ONE - fy))
## >> WEIGHT_SHIFT, ((POS_ONE - fx) * fy) >> WEIGHT_SHIFT and (fx * fy) >>
## WEIGHT_SHIFT, each the exact product of two POS_ONE fractions floored
## once to WEIGHT_ONE (B2; the four sum to 65_534 in general and to
## WEIGHT_ONE only when fx * fy ≡ 0 mod 2^16, ruling R12 of 2026-11-02:
## the four products are congruent to r, -r, -r and r mod 2^16 with r =
## fx * fy mod 2^16, so their floors drop fractional parts summing to
## exactly 2 unless r is 0, which is why stage 13 divides its samples by
## the actual weight sum). The stencil is one function, stencil, which
## stage 13 shares (LiqG2p.sample), so the gather reads exactly the faces
## and weights the scatter wrote. A far index top + 1 lies outside the
## lattice only at the clamp's end, where its fraction and so its two
## weights are 0, and those faces are skipped: a particle in the
## outermost half-cell band gives everything to the nearest face row and
## nothing to a face outside the grid. The weight product reaches 2^32
## when both fractions are 0, so the GLSL forms it through umulExtended;
## the twin forms it natively.
##
## The face accumulators: vel * w, at most VEL_CAP_Q * WEIGHT_ONE = 10 *
## 2^32, is one signed product (LiquidMath.mul64, the GLSL's imulExtended)
## added to the face's two words through LiquidMath.add64 (B3; the GPU's
## atomic adds with the carry taken from the low word's old value), and
## the weight goes to the weight sum. The cell sums: the amount to
## cell_amount_all, and to cell_amount_liquid unless the particle is a
## bubble (KIND_GAS; design 4: fill_liquid counts liquid and sediment); the
## energy, non-negative, as the
## two-word sum add64(hi, lo, 0, energy), since a cell's energy may pass
## 2^32 for a tick of overfill (B3); the viscosity sum (design 6.5;
## ruling R6 of 2026-11-02): a KIND_LIQUID particle adds amount *
## viscosity_q, a FRAC amount times a viscosity word (the column holds
## what the resource authors, from_ppm of its ppm), one signed product
## (mul64, imulExtended) added to the cell's two words cell_visc_lo/hi
## through add64, and its amount to the one-word weight cell_visc_w; a
## bubble or a sediment grain adds to neither, so it neither damps nor
## dilutes in stage 11, and a non-liquid's viscosity_q, whatever its
## resource authors, damps nothing; and, for every kind, the amount to
## cell_sub_amount[cell * sub_cap + substance] (ruling R23 of 2026-11-09),
## the per-substance sum the boundary's merge scatter of plan Task 10
## reads too; one word, at most the cell's amount sum; and, for every
## particle that is not a bubble, the amount to cell_sub_condensed at the
## same entry (S19 of the settling design's amendment 1, 2026-12-14, 5.1),
## one word, at most cell_sub_amount's. Stage 3 ranks the second in a cell
## that holds any liquid or sediment, and the first in a cell of gas
## alone, for the cell's dominant substance, the medium stage 13b measures
## buoyancy against. And, for a particle that is not a bubble and whose
## velocity is under QUIET_SPEED_Q in magnitude on both axes (-16_383 to
## 16_383: the speed from which the settling design's S5 calls a pair
## loud), the amount to rest_liquid of its cell (S21 of the same
## amendment, 5.3): the cell's liquid at rest, one word, at most
## cell_amount_liquid (N10), which stage 3c reads in a cell typed AIR for
## the pressure the cell presses with (LiqDensity.air_pressure, S22); no
## stage between this one and stage 8 writes a particle word, so the sum
## is the one stage 8 would take. The magnitudes are compared, so a
## velocity of either sign is held to the one bound (the GLSL compares
## both ends: the magnitude of -2^31 is no signed word). Every derived
## store asserts the int32 fit (B1)
## through LiquidState.store; the low words, which add64 returns as words,
## are stored as their patterns.

const HALF := FixedMath.POS_ONE / 2
const FRAC_MASK := FixedMath.POS_ONE - 1


static func run(s: LiquidState) -> void:
	var w := s.width
	var h := s.height
	for i in range(s.live):
		var base := i * LiquidConstants.PARTICLE_WORDS
		var px := s.particles[base + LiquidConstants.W_POS_X]
		var py := s.particles[base + LiquidConstants.W_POS_Y]
		var vx := s.particles[base + LiquidConstants.W_VEL_X]
		var vy := s.particles[base + LiquidConstants.W_VEL_Y]
		var sub := s.particles[base + LiquidConstants.W_SUBSTANCE]
		var kind := s.particles[base + LiquidConstants.W_KIND]
		var amount := s.particles[base + LiquidConstants.W_AMOUNT]
		var energy := s.particles[base + LiquidConstants.W_ENERGY]
		if amount == 0:
			continue
		_scatter(s.acc_u_lo, s.acc_u_hi, s.acc_u_w, vx, px, py - HALF, w, h - 1, w + 1)
		_scatter(s.acc_v_lo, s.acc_v_hi, s.acc_v_w, vy, px - HALF, py, w - 1, h, w)
		var c := s.cell_of_particle(i)
		LiquidState.store(s.cell_amount_all, c, s.cell_amount_all[c] + amount)
		var at := c * s.sub_cap + sub
		LiquidState.store(s.cell_sub_amount, at, s.cell_sub_amount[at] + amount)
		if kind != LiquidConstants.KIND_GAS:
			LiquidState.store(s.cell_amount_liquid, c, s.cell_amount_liquid[c] + amount)
			LiquidState.store(s.cell_sub_condensed, at, s.cell_sub_condensed[at] + amount)
			if absi(vx) < LiquidConstants.QUIET_SPEED_Q and absi(vy) < LiquidConstants.QUIET_SPEED_Q:
				LiquidState.store(s.rest_liquid, c, s.rest_liquid[c] + amount)
		assert(energy >= 0, "LiqP2g: a particle's energy is negative")
		var e := LiquidMath.add64(s.cell_energy_hi[c], s.cell_energy_lo[c], 0, energy)
		s.cell_energy_hi[c] = e[0]
		s.cell_energy_lo[c] = e[1]
		if kind == LiquidConstants.KIND_LIQUID:
			var visc := LiquidMath.mul64(amount, s.substance_viscosity[sub])
			var vs := LiquidMath.add64(s.cell_visc_hi[c], s.cell_visc_lo[c], visc[0], visc[1])
			s.cell_visc_hi[c] = vs[0]
			s.cell_visc_lo[c] = vs[1]
			LiquidState.store(s.cell_visc_w, c, s.cell_visc_w[c] + amount)


static func stencil(sx: int, sy: int, top_x: int, top_y: int, stride: int) -> PackedInt32Array:
	## The bilinear stencil of the sample (sx, sy) on one lattice, its
	## faces indexed 0 to top_x by 0 to top_y with stride faces per row,
	## shared by this stage's scatter and stage 13's gather (LiqG2p.sample)
	## so that the two read one set of faces and weights: the sample
	## clamped to the span, the floors x0, y0 and the fractions fx, fy, and
	## [f0, f1, f2, f3, w0, w1, w2, w3], the faces (x0, y0), (x0 + 1, y0),
	## (x0, y0 + 1), (x0 + 1, y0 + 1) and their weights ((POS_ONE - fx) *
	## (POS_ONE - fy)) >> WEIGHT_SHIFT, (fx * (POS_ONE - fy)) >>
	## WEIGHT_SHIFT, ((POS_ONE - fx) * fy) >> WEIGHT_SHIFT and (fx * fy) >>
	## WEIGHT_SHIFT. A face past the lattice's end (x0 + 1 > top_x or y0 +
	## 1 > top_y, which the clamp reaches only with a fraction of 0 and so
	## a weight of 0) has the index -1 and is skipped by both stages. The
	## weights are non-negative words and the indices fit a word, so the
	## array holds them as they are.
	var gx := clampi(sx, 0, top_x * FixedMath.POS_ONE)
	var gy := clampi(sy, 0, top_y * FixedMath.POS_ONE)
	var x0 := gx >> FixedMath.POS_SHIFT
	var y0 := gy >> FixedMath.POS_SHIFT
	var fx := gx & FRAC_MASK
	var fy := gy & FRAC_MASK
	var cx := FixedMath.POS_ONE - fx
	var cy := FixedMath.POS_ONE - fy
	var right := x0 + 1 <= top_x
	var below := y0 + 1 <= top_y
	var f0 := y0 * stride + x0
	var f1 := f0 + 1 if right else -1
	var f2 := f0 + stride if below else -1
	var f3 := f0 + stride + 1 if right and below else -1
	return PackedInt32Array([f0, f1, f2, f3,
		(cx * cy) >> LiquidConstants.WEIGHT_SHIFT, (fx * cy) >> LiquidConstants.WEIGHT_SHIFT,
		(cx * fy) >> LiquidConstants.WEIGHT_SHIFT, (fx * fy) >> LiquidConstants.WEIGHT_SHIFT])


static func _scatter(lo: PackedInt32Array, hi: PackedInt32Array, wsum: PackedInt32Array,
		vel: int, sx: int, sy: int, top_x: int, top_y: int, stride: int) -> void:
	## The bilinear scatter of vel onto one lattice from the sample (sx,
	## sy): every face of the stencil that exists takes vel * weight and
	## the weight.
	var st := stencil(sx, sy, top_x, top_y, stride)
	for k in range(4):
		if st[k] >= 0:
			_add(lo, hi, wsum, st[k], vel, st[4 + k])


static func _add(lo: PackedInt32Array, hi: PackedInt32Array, wsum: PackedInt32Array, f: int, vel: int, weight: int) -> void:
	## Adds vel * weight to face f's two words and weight to its weight sum.
	var prod := LiquidMath.mul64(vel, weight)
	var sum := LiquidMath.add64(hi[f], lo[f], prod[0], prod[1])
	hi[f] = sum[0]
	lo[f] = sum[1]
	LiquidState.store(wsum, f, wsum[f] + weight)
