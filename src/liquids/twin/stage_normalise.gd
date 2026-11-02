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
## fill_all are its two amount sums (FRAC_ONE) and its mass the mass sum;
## rho = (mass * FRAC_ONE) / fill_all (FRAC_ONE; FixedMath.mul_div on the
## twin, the GLSL's mul_div_u, equal wherever the quotient fits a word,
## which it does, rho being at most the densest substance's density_q), 0
## for an empty cell, so a cell holding a bubble is lighter than its
## neighbours (6.6); inv_rho = (FRAC_ONE << INV_RHO_SHIFT) / rho = 2^36 /
## rho, the Jacobi's weight (B4; the GLSL's udiv64_32(16, 0, rho)), 0
## where rho is 0; the type is TYPE_WALL where the obstacle mask is 1,
## else TYPE_FLUID where fill_all >= FLUID_FILL_Q, else TYPE_AIR. Every
## store asserts the int32 fit (B1) through LiquidState.store: a velocity
## is a mean of capped velocities and fits; inv_rho fits for any rho above
## 32 (2^36 / 32 is 2^31), which the data's densities keep it above.


static func run(s: LiquidState) -> void:
	_faces(s.u, s.acc_u_hi, s.acc_u_lo, s.acc_u_w)
	_faces(s.v, s.acc_v_hi, s.acc_v_lo, s.acc_v_w)
	for c in range(s.cell_count):
		var liquid := s.cell_amount_liquid[c]
		var all := s.cell_amount_all[c]
		var m := s.cell_mass[c]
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


static func _faces(vel: PackedInt32Array, hi: PackedInt32Array, lo: PackedInt32Array, wsum: PackedInt32Array) -> void:
	## One lattice's faces: the oriented quotient of the two words by the
	## weight sum, 0 where the sum is 0, every face written.
	for f in range(vel.size()):
		var w := wsum[f]
		var value := 0
		if w != 0:
			value = LiquidMath.div_oriented64(hi[f], lo[f], w)
		LiquidState.store(vel, f, value)
