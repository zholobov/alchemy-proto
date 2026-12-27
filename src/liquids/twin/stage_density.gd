class_name LiqDensity
extends RefCounted
## Stage 3c of the substep (liquids design 2026-11-02, 6.1 stage 3c;
## section 4; bounds B1, B4 and B5; rulings R11 and R24 of the plan's
## ledger; the settling design's amendment 1 of 2026-12-14, 5.5's S25):
## the per-cell density fields from what stage 3b laid, a dispatch over
## cells that share no writes (exact S1), the part of the cell
## derivation that stage 3 (LiqNormalise) held before R24 moved the mass
## behind the dominant substance. Per cell: the mass sum is the two
## words stage 3b left, the products of the cell's gas particles (each
## amount at its own density_q or at the leading substance's, R24), and
## the thrust of the cell's liquid, which this stage adds to them before
## anything else: fill_liquid * rho_liquid, rho_liquid the density of
## the cell's liquid and sediment taken as stratified (S25; the
## paragraph after this one). mass is that two-word sum shifted down by
## FRAC_SHIFT once
## (ruling R11: design 4's "Σ amount × density_q >> 20" with the floor
## taken once per cell; the sum is non-negative, so the shift is a floor,
## B5; the GLSL shifts the two words, (hi << 12) | (lo >> 20), which
## keeps the low word of the shifted sum. The word leans on the cell's
## whole fill, every key together, and on no one portion (ruling R147 of
## 2026-11-12): rho_liquid lies between the lightest and the densest
## density_q among the cell's slabs (N15), and a gas particle is loaded
## at its own density_q or the leading substance's, each a substance of
## this cell's own particles, so the sum is at most the fill times the
## largest density_q among them. LiquidTableRange refuses, where a
## solver takes its table, a density that would not weigh inside a
## signed word at CellWorld.PORTION_MAX_Q (32 * density_q under 2^31),
## so a cell whose whole fill is at or under that bound has a sum under
## 2^51 and a mass that fits the word stored below, whatever its mix; a
## cell above it may not, with every portion under the bound (five
## registry portions at the bound in a mercury-dominant cell weigh
## 2_264_924_106; with the
## registry as it stands the word holds to 159_072_862 quanta of fill,
## 151.7 cells, and is passed from 159_072_863). The bridge's build
## measures each open cell's fill, every merge portion handed to it,
## at the tick's boundary and says so; between two boundaries nothing
## measures a cell: past the word the store's assert stands here and the
## device keeps the low word. The physical bound on a cell's fill is the
## settle stage's, on what a pool keeps: the settling design of
## 2026-11-23, 7.4); rho = (mass * FRAC_ONE) / fill_all (FRAC_ONE;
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
## sum (at least 1 for a non-zero rho) and d the mean density the cell
## is loaded with, the sum over the fill (the liquid at rho_liquid, which
## is never under its lightest slab's density_q, and each gas particle
## at a density_q of the cell's own particles, so d is at least the
## lightest density_q among them), the sum is under (m + 1) << 20, so
## rho is at least floor(m * d / (m + 1)), half the lightest density_q
## loaded at the least. The lightest a table may hold is 131
## (LiquidTableRange.DENSITY_MIN_Q, rulings R148 and R152 of 2026-11-12:
## the edge of this stage's word and of stage 8's divisor, the words one
## substance alone can pass, and not of what a light gas under a dense
## liquid asks of stages 9 and 11, LiquidTableRange's header): rho
## is at least 65 and inv_rho at most 1_057_222_719; a FLUID cell
## (fill_all >= 2^19) keeps rho >= d - 2, at least 129, an inv_rho of at
## most 532_709_121, which is what stage 8's weight sum asks; a full
## cell keeps d - 1. (With steam the figures are 314 and 218_851_836.) A
## floor per particle gave no such bound: 34 tiny
## steam particles read rho 19 and an inv_rho past 2^31 that way
## (normalise_mass_exact_sum_range in test_liquid_state.gd).
##
## The thrust of a cell's liquid (the settling design's amendment 1 of
## 2026-12-14, 5.5's S25, steps 2 to 4, with its calls C19, C21 and C23;
## bound N15). For a cell with fill_liquid above 0 the stage gathers the
## cell's slabs from the bank stage 3b laid (cell_slab_amount: a held
## liquid or sediment particle in its own substance's slab, one nothing
## holds in the leading substance's; their amounts sum to fill_liquid,
## asserted), walking the table's ids in LiquidState.slab_order, density
## falling and the lower id first on a tie, so the slabs come densest
## lowest; an id whose entry is 0 is no slab. With total the cell's
## liquid, below the amount under a slab and top = below + its own: hb =
## (below << FRAC_SHIFT) / total and ht = (top << FRAC_SHIFT) / total,
## the slab's bottom and top as fractions of the liquid; its weight w =
## ((ht * ht) >> FRAC_SHIFT) - ((hb * hb) >> FRAC_SHIFT); and rho_liquid
## = (Σ density_q * w) >> FRAC_SHIFT (rho_liquid). That is the thrust on
## the cell's side face of the liquid taken as lying in layers, over the
## thrust of a cell of density 1: a layer at the bottom of the cell
## presses on the side with its own weight through its own thin height
## alone, so a thin heavy layer under a light liquid counts by the
## square of its fraction (an eighth of mercury under water reads
## 1_048_576 + 13_107_200 / 64 = 1_253_376, a quarter 1_867_776), where
## the cell's mean density would press its whole side with the heavy
## layer's weight and push a lone drop on a floor sideways without end.
## No comparison of amounts enters it, so the density of a cell is
## continuous in its mix and a row whose cells lead differently has a
## rest state. One substance reads its density_q exactly, whatever the
## total: one slab, ht = 2^20, w = 2^20. The weight is the difference of
## the floored squares and not the floor of the difference (C19): the
## floored squares telescope from 0 to 2^20 across the slabs, so a
## cell's weights sum to FRAC_ONE exactly and rho_liquid is never under
## its lightest slab's density_q nor over its densest's, which is what
## the bound on rho above leans on (the other form's weights can fall
## some quanta short: 1 q of a density of 132 under 524_288 q of one of
## 131 would read 130). The order within a tie of densities changes no
## value, for the same reason, and fixes one walk for the device. Bounds
## (N15), each asserted where its value is formed: a slab's amount is
## above 0 and the total a positive word (slab_total_fits; in a cell it
## is fill_liquid); hb and ht are two-word values over a positive word
## (the 64-by-32 division in force) and at most 2^20 (slab_height_fits),
## so ht * ht is at most 2^40, one product in two words, and w is 0 to
## 2^20 (slab_weight_fits); a density_q is at most the densest a table
## may hold, DENSITY_MAX_Q = 67_108_863 (slab_density_fits), so
## density_q * w is under 2^26 * 2^20, and the sum over the slabs is at
## most the cell's densest slab's density_q times 2^20, one two-word sum
## (slab_sum_fits); rho_liquid lies between the lightest and the densest
## slab's density_q (rho_liquid_fits), so fill_liquid * rho_liquid is a
## product of the kind stage 3b formed before S25, an amount by a
## density. The bank and the order are derived, never state: neither
## the hash nor the save holds them.
##
## The pressure of a pressing AIR cell (settling design's amendment 1 of
## 2026-12-14, 5.3's S22; bounds N10 and N11): once every cell's type is
## written, a second walk over the cells stores p_air, the pressure an AIR
## cell stands at to stages 8 and 9 where every AIR cell stood at 0
## (air_pressure). An AIR cell a presses when it holds liquid at rest
## (rest_liquid[a] > 0, stage 2's sum of S21), has a density (inv_rho[a] >
## 0) and is borne: the cell below it is an obstacle, outside the grid or
## TYPE_FLUID. Liquid in free fall bears on nothing (an AIR cell over an
## AIR cell has no column under it to stand on), and liquid passing
## through a cell is no weight on the cell below (a stream's particles
## are over the quiet speed). Its pressure is p_a = ((rest_liquid[a] *
## GRAVITY_SUBSTEP_Q) << INV_RHO_SHIFT) / FLUID_FILL_Q / inv_rho[a],
## non-negative operands and floors: at rest_liquid = FLUID_FILL_Q it
## would be the (GRAVITY_SUBSTEP_Q << INV_RHO_SHIFT) / inv_rho a top
## FLUID cell at rest reads under nothing, so for liquid at rest the
## pressure on either side of half a cell differs by a quantum where it
## differed by a whole cell of head, and at rest_liquid = 0 it is the
## law before it. Every other cell reads 0. The AIR cell still has no
## equation and its p word stays 0: p_air is a fixed side of the solve,
## formed once a substep from this stage's fields and stage 2's sum (no
## stage between 2 and 8 writes a particle word, so the sum is the one
## stage 8 would take), written whole here and never state between
## substeps: neither the hash nor the save holds it. Bounds and the
## GLSL's road: rest_liquid is at most the cell's liquid fill, and in an
## AIR cell under FLUID_FILL_Q (N10; rest_fits, asserted once the cell is
## known to be AIR), so rest_liquid * GRAVITY_SUBSTEP_Q is at most
## 524_287 * 3276 = 1_717_564_212, a positive word; shifted up by 16 and
## divided by 2^19 it is that product shifted down by 3, exactly (while
## FLUID_FILL_Q is 2^19 and INV_RHO_SHIFT 16;
## air_pressure_two_roads_equal in test_liquid_pressure.gd holds the two
## forms equal; the GLSL, liq_normalise part 1 since the settling plan's
## Task 16b, takes rest_weight's road in two words with the three
## constants from the push block, so that no literal leans on their
## values), at most 214_695_526; divided by inv_rho, a positive word
## that is at least 1024 (no rho is above the densest density_q a table
## may hold, 67_108_863, LiquidTableRange), p_a is at most 209_663, under
## 2^18 and under one cell's head of the cell's own liquid (N11;
## air_pressure_fits, asserted where the quotient is formed).

## N11's bound on p_a: the weight of the most liquid an AIR cell holds at
## rest, 214_695_526, over the least inv_rho a cell reads, 2^36 /
## 67_108_863 = 1024: 209_663.
const INV_RHO_MIN := 1024
const AIR_PRESSURE_MAX := ((((LiquidConstants.FLUID_FILL_Q - 1) * LiquidConstants.GRAVITY_SUBSTEP_Q) << LiquidConstants.INV_RHO_SHIFT)
	/ LiquidConstants.FLUID_FILL_Q) / INV_RHO_MIN
## N15's bound on a slab's density: the densest density_q a table may
## hold, the largest that weighs inside a signed word at
## CellWorld.PORTION_MAX_Q (LiquidTableRange: 32 * density_q under 2^31):
## 2_147_483_647 / 32 = 67_108_863 = 2^26 - 1.
const DENSITY_MAX_Q := ((1 << 31) - 1) / (CellWorld.PORTION_MAX_Q >> FixedMath.FRAC_SHIFT)


static func run(s: LiquidState) -> void:
	## Adds the thrust of each cell's liquid to its mass sum (S25),
	## derives mass, rho, inv_rho and the type of every cell from the
	## sum, then p_air of every cell from the types written. The thrust is
	## added to the words stage 3b left, so the run is taken once a
	## substep, after stages 1 and 3b, and not twice: a second run would
	## add it again, which no assert here sees.
	for c in range(s.cell_count):
		var all := s.fill_all[c]
		var liquid := s.fill_liquid[c]
		if liquid > 0:
			var thrust := LiquidMath.mul64(liquid, slabs_density(s, c))
			var with_liquid := LiquidMath.add64(s.cell_mass_hi[c], s.cell_mass_lo[c], thrust[0], thrust[1])
			s.cell_mass_hi[c] = with_liquid[0]
			s.cell_mass_lo[c] = with_liquid[1]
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
	for c in range(s.cell_count):
		LiquidState.store(s.p_air, c, air_pressure(s, c))


static func slabs_density(s: LiquidState, c: int) -> int:
	## S25's rho_liquid for cell c, which holds liquid (fill_liquid[c]
	## above 0, the caller's test: a cell with none has no slab and no
	## total to divide by): the cell's slabs gathered from the bank stage
	## 3b laid, in slab_order (densest lowest, the lower id first on a
	## tie), an id whose entry is 0 left out, and their density
	## (rho_liquid). The slabs' amounts sum to the cell's liquid fill
	## (N15; asserted: a bank that stage 1 did not clear or that this
	## substep's stage 3b did not lay does not).
	var amounts := PackedInt32Array()
	var densities := PackedInt32Array()
	var total := 0
	for id in s.slab_order:
		var amount := s.cell_slab_amount[c * s.sub_cap + id]
		if amount > 0:
			amounts.append(amount)
			densities.append(s.substance_density[id])
			total += amount
	assert(total == s.fill_liquid[c], "LiqDensity.slabs_density: a cell's slabs do not sum to its liquid fill (N15: was the bank cleared by stage 1 and laid by this substep's stage 3b?)")
	return rho_liquid(amounts, densities)


static func rho_liquid(amounts: PackedInt32Array, densities: PackedInt32Array) -> int:
	## S25's step 3: the density of a cell's liquid taken as stratified,
	## from its slabs lowest first, slab k of amounts[k] (FRAC_ONE, above
	## 0) and of density densities[k] (a density_q). With total the sum of
	## the amounts, below the amount under a slab and top = below + its
	## own: hb = (below << FRAC_SHIFT) / total, ht = (top << FRAC_SHIFT) /
	## total, the weight w = ((ht * ht) >> FRAC_SHIFT) - ((hb * hb) >>
	## FRAC_SHIFT), the difference of the floored squares (C19: the
	## weights sum to FRAC_ONE exactly), and the density (Σ density * w)
	## >> FRAC_SHIFT. Non-negative operands and floors throughout. N15 is
	## asserted where each value is formed: the total, the two heights,
	## the weight, the density, the running sum against the densest slab
	## among them, and the result between the lightest and the densest.
	assert(amounts.size() > 0 and amounts.size() == densities.size(), "LiqDensity.rho_liquid: no slab, or the amounts and the densities differ in number")
	var total := 0
	var lightest := densities[0]
	var densest := densities[0]
	for k in range(amounts.size()):
		assert(amounts[k] > 0, "LiqDensity.rho_liquid: a slab's amount is not above 0")
		assert(slab_density_fits(densities[k]), "LiqDensity.rho_liquid: a slab's density is not 0 to DENSITY_MAX_Q (N15)")
		total += amounts[k]
		lightest = mini(lightest, densities[k])
		densest = maxi(densest, densities[k])
	assert(slab_total_fits(total), "LiqDensity.rho_liquid: the slabs' total is not a positive word (N15)")
	var sum := 0
	var below := 0
	for k in range(amounts.size()):
		var top := below + amounts[k]
		var hb := (below << FixedMath.FRAC_SHIFT) / total
		var ht := (top << FixedMath.FRAC_SHIFT) / total
		assert(slab_height_fits(hb) and slab_height_fits(ht) and hb <= ht, "LiqDensity.rho_liquid: a slab's bottom or top is not 0 to FRAC_ONE, or the top is under the bottom (N15)")
		var w := ((ht * ht) >> FixedMath.FRAC_SHIFT) - ((hb * hb) >> FixedMath.FRAC_SHIFT)
		assert(slab_weight_fits(w), "LiqDensity.rho_liquid: a slab's weight is not 0 to FRAC_ONE (N15)")
		sum += densities[k] * w
		assert(slab_sum_fits(sum, densest), "LiqDensity.rho_liquid: the slabs' sum is past the densest slab's density by FRAC_ONE (N15)")
		below = top
	var rho_slabs := sum >> FixedMath.FRAC_SHIFT
	assert(rho_liquid_fits(rho_slabs, lightest, densest), "LiqDensity.rho_liquid: the density is not between the lightest and the densest slab's (N15, C19: do the weights sum to FRAC_ONE?)")
	return rho_slabs


static func slab_total_fits(total: int) -> bool:
	## N15: the slabs' total, a cell's liquid fill, is a positive word, 1
	## to 2^31 - 1 (each slab's amount is above 0 and at most the total).
	return total > 0 and LiquidMath.fits_i32(total)


static func slab_height_fits(h: int) -> bool:
	## N15: a slab's bottom or top as a fraction of the cell's liquid, 0
	## to FRAC_ONE, so that its square is at most 2^40.
	return h >= 0 and h <= FixedMath.FRAC_ONE


static func slab_weight_fits(w: int) -> bool:
	## N15: a slab's weight, a difference of two floored squares of
	## heights, 0 to FRAC_ONE.
	return w >= 0 and w <= FixedMath.FRAC_ONE


static func slab_density_fits(density: int) -> bool:
	## N15: a slab's density, a density_q of the table, 0 to
	## DENSITY_MAX_Q, so that its product by a weight is under 2^46.
	return density >= 0 and density <= DENSITY_MAX_Q


static func slab_sum_fits(sum: int, densest: int) -> bool:
	## N15: the sum of the slabs' products so far, 0 to the densest
	## slab's density by FRAC_ONE (the weights sum to FRAC_ONE): at the
	## table's densest 70_368_743_129_088, under 2^46, one two-word sum.
	return sum >= 0 and sum <= densest << FixedMath.FRAC_SHIFT


static func rho_liquid_fits(rho_slabs: int, lightest: int, densest: int) -> bool:
	## N15 (C19): the slabs' density lies between the lightest and the
	## densest density among them, what stage 3c's bound on rho leans on.
	return rho_slabs >= lightest and rho_slabs <= densest


static func air_pressure(s: LiquidState, c: int) -> int:
	## S22's p_a for cell c, read from the fields of this substep (the
	## types of every cell written): 0 unless the cell is TYPE_AIR, holds
	## liquid at rest, has an inv_rho above 0 and is borne, the cell below
	## it an obstacle, outside the grid (the grid's last row: nothing is
	## indexed there) or TYPE_FLUID; else the weight of its liquid at rest
	## (rest_weight) over its own inv_rho. N10 is asserted of the sum once
	## the cell is known to be AIR, N11 of the quotient.
	if s.type[c] != LiquidConstants.TYPE_AIR:
		return 0
	var rest := s.rest_liquid[c]
	assert(rest_fits(rest), "LiqDensity.air_pressure: an AIR cell's liquid at rest is not 0 to FLUID_FILL_Q - 1 (N10)")
	var inv := s.inv_rho[c]
	if rest <= 0 or inv <= 0:
		return 0
	var below := c + s.width
	if below < s.cell_count and s.obstacle[below] != 1 and s.type[below] != LiquidConstants.TYPE_FLUID:
		return 0
	var p_a := rest_weight(rest) / inv
	assert(air_pressure_fits(p_a), "LiqDensity.air_pressure: p_a is not 0 to 209_663 (N11: is inv_rho under 1024?)")
	return p_a


static func rest_weight(rest: int) -> int:
	## The weight of an AIR cell's liquid at rest, p_a's dividend:
	## ((rest * GRAVITY_SUBSTEP_Q) << INV_RHO_SHIFT) / FLUID_FILL_Q, a
	## non-negative operand and a floor; the product shifted down by 3
	## while FLUID_FILL_Q is 2^19 and INV_RHO_SHIFT 16 (N11), at most
	## 214_695_526 for a rest_liquid N10 takes.
	return ((rest * LiquidConstants.GRAVITY_SUBSTEP_Q) << LiquidConstants.INV_RHO_SHIFT) / LiquidConstants.FLUID_FILL_Q


static func rest_fits(rest: int) -> bool:
	## The guard of N10: the liquid at rest of an AIR cell, 0 to
	## FLUID_FILL_Q - 1. It is at most the cell's liquid fill, and an AIR
	## cell's whole fill is under FLUID_FILL_Q.
	return rest >= 0 and rest < LiquidConstants.FLUID_FILL_Q


static func air_pressure_fits(p_a: int) -> bool:
	## The guard of N11: a pressing cell's pressure, 0 to AIR_PRESSURE_MAX
	## = 209_663, the largest weight over the least inv_rho, under 2^18.
	return p_a >= 0 and p_a <= AIR_PRESSURE_MAX
