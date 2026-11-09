class_name LiqNormalise
extends RefCounted
## Stage 3 of the substep (liquids design 2026-11-02, 6.1 stage 3; section
## 4; bounds B4 and B5; rulings R23 and R24 of the plan's ledger): the
## faces and the fills from stage 2's sums, a dispatch over faces then
## over cells that share no writes (exact S1). A face's velocity is Σ vel
## * weight over Σ weight, the two-word sum divided by orientation through
## LiquidMath.div_oriented64 (the magnitude divided, the sign restored,
## B5, so a mirrored scene mirrors exactly), and 0 where the weight sum is
## 0 (no particle near the face; stage 10 extrapolates into it); every
## face is written. A cell's fill_liquid and fill_all are its two amount
## sums (FRAC_ONE), and dominant is the substance id with the largest of
## the cell's sub_cap entries of cell_sub_amount, the lower id on a tie
## (the entries are compared in id order and only a strictly larger one
## replaces the best, P3), 0 where every entry is 0 (ruling R23 of
## 2026-11-09: the cell's majority substance by amount, the medium stage
## 13b measures a particle's buoyancy against and stage 3b loads a
## supported particle with, so that the majority is at rest by
## construction). What moved out (ruling R24, 2026-11-09): the mass sum,
## which was stage 2's, is stage 3b's (LiqMass), since the density a
## particle loads its cell with depends on this stage's dominant and
## fill_all and on the mask; and mass, rho, inv_rho and the type, which
## this stage derived, are stage 3c's (LiqDensity), derived from that sum
## exactly as before, with the bound on rho and inv_rho stated there.
## Every store asserts the int32 fit (B1) through LiquidState.store: a
## velocity is a mean of capped velocities and fits, a fill is a sum of
## amounts under the per-cell ceiling, dominant an id.


static func run(s: LiquidState) -> void:
	_faces(s.u, s.acc_u_hi, s.acc_u_lo, s.acc_u_w)
	_faces(s.v, s.acc_v_hi, s.acc_v_lo, s.acc_v_w)
	for c in range(s.cell_count):
		LiquidState.store(s.fill_liquid, c, s.cell_amount_liquid[c])
		LiquidState.store(s.fill_all, c, s.cell_amount_all[c])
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
