class_name LiqNormalise
extends RefCounted
## Stage 3 of the substep (liquids design 2026-11-02, 6.1 stage 3; section
## 4; bounds B4 and B5): the faces and the cells from stage 2's sums, a
## dispatch over faces then over cells that share no writes (exact S1). A
## face's velocity is Σ vel * weight over Σ weight, the two-word sum
## divided by orientation through LiquidMath.div_oriented64 (the magnitude
## divided, the sign restored, B5, so a mirrored scene mirrors exactly),
## and 0 where the weight sum is 0 (no particle near the face; stage 10
## extrapolates into it); every face is written. A cell's fill_liquid and
## fill_all are its two amount sums (FRAC_ONE) and its mass the two-word
## mass sum Σ amount * density_q shifted down by FRAC_SHIFT once (ruling
## R11 of 2026-11-02: design 4's "Σ amount × density_q >> 20" with the
## floor taken once per cell; the sum is non-negative, so the shift is a
## floor, B5; the GLSL shifts the two words, (hi << 12) | (lo >> 20), hi
## staying under 2^17 for a tick of overfill, 32 full particles of
## mercury summing under 2^49); rho = (mass * FRAC_ONE) / fill_all
## (FRAC_ONE; FixedMath.mul_div on the twin, the GLSL's mul_div_u, equal
## wherever the quotient fits a word, which it does, rho being at most
## the densest substance's density_q), 0 for an empty cell, so a cell
## holding a bubble is lighter than its neighbours (6.6); inv_rho =
## (FRAC_ONE << INV_RHO_SHIFT) / rho = 2^36 / rho, the Jacobi's weight
## (B4; the GLSL's udiv64_32(16, 0, rho)), 0 where rho is 0; the type is
## TYPE_WALL where the obstacle mask is 1, else TYPE_FLUID where fill_all
## >= FLUID_FILL_Q, else TYPE_AIR; dominant is the substance id with the
## largest of the cell's sub_cap entries of cell_sub_amount, the lower id
## on a tie (the entries are compared in id order and only a strictly
## larger one replaces the best, P3), 0 where every entry is 0 (ruling R23
## of 2026-11-09: the cell's majority substance by amount, the medium
## stage 13b measures a particle's buoyancy against, so that the majority
## is at rest by construction and no floor of this stage's rho can move
## it). Every store asserts the int32 fit (B1)
## through LiquidState.store: a velocity is a mean of capped velocities
## and fits; inv_rho fits for any rho above 32 (2^36 / 32 is 2^31), and
## the single floor keeps rho there: with m the shifted sum (at least 1
## for a non-zero rho) and d the cell's amount-weighted mean density_q,
## the sum is under (m + 1) << 20, so rho is at least floor(m * d / (m +
## 1)), half the lightest substance's density_q at the least (steam's 629
## gives 314 and an inv_rho of at most 218_851_836); a FLUID cell
## (fill_all >= 2^19) keeps rho >= d - 2 (steam 627, four Jacobi weights
## of 109_600_441 summing under 2^31) and a full cell d - 1. A floor per
## particle gave no such bound: 34 tiny steam particles read rho 19 and
## an inv_rho past 2^31 that way (normalise_mass_exact_sum_range in
## test_liquid_state.gd).


static func run(s: LiquidState) -> void:
	_faces(s.u, s.acc_u_hi, s.acc_u_lo, s.acc_u_w)
	_faces(s.v, s.acc_v_hi, s.acc_v_lo, s.acc_v_w)
	for c in range(s.cell_count):
		var liquid := s.cell_amount_liquid[c]
		var all := s.cell_amount_all[c]
		var mass_sum := LiquidMath.to_i64(s.cell_mass_hi[c], s.cell_mass_lo[c])
		assert(mass_sum >= 0, "LiqNormalise: a cell's mass sum is negative")
		var m := mass_sum >> FixedMath.FRAC_SHIFT
		LiquidState.store(s.fill_liquid, c, liquid)
		LiquidState.store(s.fill_all, c, all)
		LiquidState.store(s.mass, c, m)
		var r := 0
		if all > 0:
			r = FixedMath.mul_div(m, FixedMath.FRAC_ONE, all)
		LiquidState.store(s.rho, c, r)
		var inv := 0
		if r > 0:
			inv = (FixedMath.FRAC_ONE << LiquidConstants.INV_RHO_SHIFT) / r
		LiquidState.store(s.inv_rho, c, inv)
		var t := LiquidConstants.TYPE_AIR
		if s.obstacle[c] == 1:
			t = LiquidConstants.TYPE_WALL
		elif all >= LiquidConstants.FLUID_FILL_Q:
			t = LiquidConstants.TYPE_FLUID
		LiquidState.store(s.type, c, t)
		var best := 0
		var best_amount := 0
		for sub in range(s.sub_cap):
			var a := s.cell_sub_amount[c * s.sub_cap + sub]
			if a > best_amount:
				best = sub
				best_amount = a
		LiquidState.store(s.dominant, c, best)


static func _faces(vel: PackedInt32Array, hi: PackedInt32Array, lo: PackedInt32Array, wsum: PackedInt32Array) -> void:
	## One lattice's faces: the oriented quotient of the two words by the
	## weight sum, 0 where the sum is 0, every face written.
	for f in range(vel.size()):
		var w := wsum[f]
		var value := 0
		if w != 0:
			value = LiquidMath.div_oriented64(hi[f], lo[f], w)
		LiquidState.store(vel, f, value)
