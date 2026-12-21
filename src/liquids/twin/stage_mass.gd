class_name LiqMass
extends RefCounted
## Stage 3b of the substep (liquids design 2026-11-02, 6.1 stage 3b and
## 6.6 as amended 2026-11-09; section 4's mass; bounds B1 and B3; rulings
## R10, R11 and R24 of the plan's ledger; the settling design's amendment
## 1 of 2026-12-14, 5.5's S25 with its call C23, which amends R24 for
## liquid and sediment): what each particle lays toward its cell's mass,
## a dispatch over particles whose only shared writes are its cell's two
## mass words and one entry of its cell's slab bank, integer atomic adds
## on the GPU (exact S4; here in index order). A dead particle (amount 0,
## R10) lays nothing.
##
## A live gas particle adds amount * rho_used to cell_mass_hi/lo of its
## cell, one signed product (LiquidMath.mul64, the GLSL's imulExtended)
## added to the two words through add64 (B3), as R24 has it: rho_used is
## the density_q of the cell's leading substance where the one predicate
## holds the particle (LiqBuoyancy.rests_in_medium: it is of the leading
## substance, or its push is toward an obstacle, off the grid, or into a
## layer it does not fit whose leader is not lighter than it for a
## sinking particle or not heavier for a rising one), and its own where
## nothing does. A bubble is not a layer of its cell: a held one loads
## the cell as the liquid it displaces and gets no push, a free one
## lightens it and is pushed (stage 13b reads the same predicate, so a
## particle counted as its medium gets no push and a pushed one counts as
## itself, by construction).
##
## A live liquid or sediment particle adds its amount to one entry of the
## cell's slab bank, cell_slab_amount[cell * sub_cap + key] (S25, step 1):
## key is its own substance where the same predicate holds it (it is of
## the leading substance; or the floor, a packed layer that is not
## lighter, or for a rising one a layer that is not heavier, carries it;
## or it rises under a cell that is AIR by its fill and is afloat, ruling
## R61), and the cell's leading substance where nothing holds it. A held
## particle lies where its density puts it and weighs as itself; one that
## nothing holds is on its way through the cell at the settle stage's
## pace and weighs as the liquid it is passing through. R24 had the two
## outcomes the other way about, a held particle hidden behind its
## cell's leader: a row whose cells led differently then had no rest
## state (a cell of 3 eighths of mercury under water read as water and
## one of 5 as mercury). The predicate is not changed and not copied; the
## bank's entry is stored through LiquidState.store (B1; a cell's entries
## sum to its fill_liquid, N15). This stage forms no product for such a
## particle: stage 3c (LiqDensity) gathers the cell's slabs, forms the
## density of the cell's liquid taken as stratified and adds fill_liquid
## times it to the two mass words, the exact sum of R11 that it then
## shifts once per cell, so after this stage the words hold the gas's
## products alone. It reads stage 3's dominant and fill_all and the mask,
## which is why the mass left stage 2 (where it was accumulated before
## R24) for a stage after stage 3; LiqClear zeroes the two words and the
## bank.


static func run(s: LiquidState) -> void:
	## Lays every live particle toward its cell's mass: a gas particle's
	## amount at the density R24 gives it into the cell's mass words, a
	## liquid or sediment particle's amount into its slab's entry of the
	## bank (S25).
	for i in range(s.live):
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		if amount == 0:
			continue
		var c := s.cell_of_particle(i)
		var own := s.particle(i, LiquidConstants.W_SUBSTANCE)
		var held := LiqBuoyancy.rests_in_medium(s, i)
		if s.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_GAS:
			var mass := LiquidMath.mul64(amount, s.substance_density[s.dominant[c] if held else own])
			var m := LiquidMath.add64(s.cell_mass_hi[c], s.cell_mass_lo[c], mass[0], mass[1])
			s.cell_mass_hi[c] = m[0]
			s.cell_mass_lo[c] = m[1]
			continue
		var at := c * s.sub_cap + (own if held else s.dominant[c])
		LiquidState.store(s.cell_slab_amount, at, s.cell_slab_amount[at] + amount)
