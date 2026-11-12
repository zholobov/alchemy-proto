class_name LiqDensity
extends RefCounted
## Stage 3c of the substep (liquids design 2026-11-02, 6.1 stage 3c;
## section 4; bounds B1, B4 and B5; rulings R11 and R24 of the plan's
## ledger): the per-cell density fields from stage 3b's mass sum, a
## dispatch over cells that share no writes (exact S1), the part of the
## cell derivation that stage 3 (LiqNormalise) held before R24 moved the
## mass behind the dominant substance. Per cell: mass is the two-word
## mass sum Σ amount * rho_used (stage 3b) shifted down by FRAC_SHIFT once
## (ruling R11: design 4's "Σ amount × density_q >> 20" with the floor
## taken once per cell; the sum is non-negative, so the shift is a floor,
## B5; the GLSL shifts the two words, (hi << 12) | (lo >> 20), hi staying
## under 2^17 for a liquid portion at its bound of mercury, 32 full
## particles, CellWorld.PORTION_MAX_Q, summing under 2^49, and under 2^19
## for one of the densest substance a table may hold: LiquidTableRange
## refuses, where a solver takes its table, a density whose portion at
## the bound would not weigh inside a signed word, 32 * density_q under
## 2^31, so one portion's sum is under 2^51 and its mass fits the word
## stored below. A cell's fill is no portion: portions of several
## substances at the bound add up, and no check holds a table to their
## sum (the registry's carried substances at the bound together weigh
## inside the word, the figure table_range_fixture_and_registry_fit
## prints); past the word the store's assert stands here and the device
## keeps the low word; rulings R65 and R135 of 2026-11-12); rho = (mass
## * FRAC_ONE) / fill_all (FRAC_ONE;
## FixedMath.mul_div on the twin, the GLSL's mul_div_u, equal wherever the
## quotient fits a word, which it does, rho being at most the densest
## substance's density_q), 0 for an empty cell, so a cell holding an
## unsupported bubble is lighter than its neighbours (6.6); inv_rho =
## (FRAC_ONE << INV_RHO_SHIFT) / rho = 2^36 / rho, the Jacobi's weight
## (B4; the GLSL's udiv64_32(16, 0, rho)), 0 where rho is 0; the type is
## TYPE_WALL where the obstacle mask is 1, else TYPE_FLUID where fill_all
## >= FLUID_FILL_Q, else TYPE_AIR. Every store asserts the int32 fit (B1)
## through LiquidState.store: inv_rho fits for any rho above 32 (2^36 /
## 32 is 2^31), and the single floor keeps rho there: with m the shifted
## sum (at least 1 for a non-zero rho) and d the cell's amount-weighted
## mean of the densities loaded, the sum is under (m + 1) << 20, so rho
## is at least floor(m * d / (m + 1)), half the lightest substance's
## density_q at the least (steam's 629 gives 314 and an inv_rho of at
## most 218_851_836); a FLUID cell (fill_all >= 2^19) keeps rho >= d - 2
## and a full cell d - 1. A floor per particle gave no such bound: 34 tiny
## steam particles read rho 19 and an inv_rho past 2^31 that way
## (normalise_mass_exact_sum_range in test_liquid_state.gd).


static func run(s: LiquidState) -> void:
	## Derives mass, rho, inv_rho and the type of every cell.
	for c in range(s.cell_count):
		var all := s.fill_all[c]
		var mass_sum := LiquidMath.to_i64(s.cell_mass_hi[c], s.cell_mass_lo[c])
		assert(mass_sum >= 0, "LiqDensity: a cell's mass sum is negative")
		var m := mass_sum >> FixedMath.FRAC_SHIFT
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
