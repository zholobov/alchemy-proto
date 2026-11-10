class_name LiqMass
extends RefCounted
## Stage 3b of the substep (liquids design 2026-11-02, 6.1 stage 3b and
## 6.6 as amended 2026-11-09; section 4's mass; bounds B1 and B3; rulings
## R10, R11 and R24 of the plan's ledger): the cell mass sum, a dispatch
## over particles whose only shared writes are the cell's two mass words,
## integer atomic adds on the GPU (exact S4; here LiquidMath.add64 in
## index order). Every live particle (amount above 0, R10) adds amount *
## rho_used to cell_mass_hi/lo of its cell, one signed product
## (LiquidMath.mul64, the GLSL's imulExtended: a FRAC amount times a FRAC
## density, at most a 2^44 product for FRAC_ONE of mercury) added to the
## two words through add64 (B3), the exact sum of R11 that stage 3c
## shifts once per cell. rho_used is the density the particle loads the
## fluid with (R24): a particle loads its cell with its own density_q
## only while the fluid carries its excess weight. A particle of the
## cell's majority substance, or one the support rule of stage 13b holds
## (LiqBuoyancy.rests_in_medium: its buoyant push is toward an obstacle,
## off the grid, or into a full layer whose majority is not lighter than
## it for a sinking particle or not heavier for a rising one; or, by
## ruling R61, it rises, is not gas and the cell above it is AIR by its
## fill: it is afloat at the top of the liquid), contributes amount *
## density_q[dominant[cell]], the medium's density; an unsupported
## minority particle contributes amount * density_q[own]. The
## floor or the packed layer carries a supported particle's excess weight
## and the fluid feels only the displaced medium (Archimedes), so a
## resting pool with a mercury drop on its floor reads a uniform water
## column to the projection and rests, while a sinking blob's cells still
## read the blob's own weight and cell-scale buoyancy is unchanged. The
## one predicate serves this stage and stage 13b, so a particle counted
## as its medium gets no push and a pushed particle counts as itself, by
## construction. It reads stage 3's dominant and fill_all and the mask,
## which is why the mass left stage 2 (where it was accumulated before
## R24) for a stage after stage 3; LiqClear zeroes the two words.


static func run(s: LiquidState) -> void:
	## Adds every live particle's amount at the density R24 gives it to its
	## cell's mass words.
	for i in range(s.live):
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		if amount == 0:
			continue
		var c := s.cell_of_particle(i)
		var sub := s.dominant[c] if LiqBuoyancy.rests_in_medium(s, i) else s.particle(i, LiquidConstants.W_SUBSTANCE)
		var mass := LiquidMath.mul64(amount, s.substance_density[sub])
		var m := LiquidMath.add64(s.cell_mass_hi[c], s.cell_mass_lo[c], mass[0], mass[1])
		s.cell_mass_hi[c] = m[0]
		s.cell_mass_lo[c] = m[1]
