class_name LiqBuoyancy
extends RefCounted
## Stage 13b of the substep (liquids design 2026-11-02, 6.1 stage 13b and
## 6.6 as amended 2026-11-08 and 2026-11-09 after probe 1 and the stage's
## reviews and 2026-11-10 by ruling R61; settling design 2026-11-23, 6.1;
## bounds B1 and B5; rulings R7, R10, R13, R17, R18, R20, R22, R23 and R61
## of the liquids plan's ledger): the Archimedes law on a gas particle,
## run right after LiqG2p and before LiqAdvect. Every live KIND_GAS
## particle (amount above 0, R10) whose cell is TYPE_FLUID, in index
## order (the GPU in any order: a particle writes its own word alone and
## reads the grid, exact S1), forms the term
##
##   a = div_oriented_i64(GRAVITY_SUBSTEP_Q * (rho_self - rho_amb),
##                        max(rho_self, rho_amb))
##
## with rho_self = substance_density[substance], its substance's density_q,
## and rho_amb = substance_density[dominant[cell]], the density_q of its
## cell's leading substance (stage 3: the largest amount among the cell's
## liquid and sediment where it holds any, among its gas where it holds
## gas alone, the lower id on a tie; the medium the particle is immersed
## in, R23 as S19 of the settling design's amendment 1 amends it: a bubble
## in a cell with liquid has the liquid as its medium, also where the gas
## is most of the cell), and, unless the layer it would move into supports it
## (the rule below), adds it to vel_y, then the cap, each axis's clamp to
## [-VEL_CAP_Q, VEL_CAP_Q] (design 4), stored through
## LiquidState.set_particle (B1), which sets the changed flag when the word
## differs (R17; vel_y is a motion word, R18). y grows downward, so a
## bubble (rho_self under rho_amb) takes a negative term and rises, and a
## gas particle of the majority substance takes exactly 0 and is skipped
## before any store. A particle in an AIR or a WALL cell is untouched
## (6.2: a droplet in flight takes gravity from stage 14), and so is a
## dead one.
##
## Gas alone (settling design 6.1, the settling plan's Task 14). Until
## then the stage pushed every kind: a mercury particle in water took
## +3033 a substep and a water particle in mercury -3033, and a liquid
## passed through another by that push and the projection. A liquid or
## a sediment particle now takes no term here, whatever its cell holds:
## one liquid passes through another by the settle stage's descent
## (LiqSettle, stage 14b: a swap, an exchange or an exchange with
## change between the two cells of a vertical pair, at the sink pace of
## S18), which moves whole particles between seats and reaches a fixed
## point, where the push was re-added every substep against the
## projection and never settled a poured pool. A bubble keeps this
## stage: gas beside liquid is out of every pair of the settle stage
## (S4) and rises as before, by this term and the projection, to the
## surface where stage 15 converts it.
##
## Why this form (R20; design 6.6): the term is the net Archimedes force,
## g * (rho_self - rho_amb), per unit of the heavier phase's mass. For a
## particle heavier than its medium it is the own-mass form g * (1 -
## rho_amb / rho_self) exactly, Archimedes' law on the particle; for a
## lighter one the force is taken per unit of the displaced liquid's mass,
## which bounds a bubble's rise by g: |rho_self - rho_amb| never exceeds
## max(rho_self, rho_amb), so |a| <= GRAVITY_SUBSTEP_Q with no clamp
## constant (the float solver's -3 g clamp and cardinal rule are not
## carried), where the own-mass form on a bubble would give steam in water
## 3276 - mul_div(3276, 1_048_576, 629) = 3276 - 5_461_263 quanta per
## substep, 1666 g, and put it at the speed cap in one substep. A law on
## two densities only: no data beyond density_q, no threshold, no
## direction rule. The drag that gives a terminal relative speed is the
## PIC fraction of the FLIP blend already in stage 13, (FLIP_DEN -
## FLIP_NUM) / FLIP_DEN = 1 / 20 per substep: each substep pulls the
## particle's velocity a twentieth of the way toward its cell's field,
## which the particle's own P2G share hardly moves, so the relative
## velocity settles where a = v_rel / 20, near 20 a, about a cell per
## tick at a = g (20 * 3274 = 65_480 quanta per tick for steam in water,
## 20 * 3033 = 60_660 for mercury) and ten rows in some fifteen ticks from
## rest. Probe 1 (plan Task 9, tests/perf/liquids/REPORT.md) found the
## projection alone gives a one-in-eight steam particle's cell a lift of
## 29 to 86 quanta per substep, zeroed by the rest rule (0.01 cells per
## tick with the rule off), and sinks a one-in-eight mercury particle at
## 0.15 to 0.3 cells per tick: the particles of a cell sample one field,
## so a sub-cell density difference gets no separating force from the
## grid; this stage is that force.
##
## Why the medium is the majority and not the cell's mean rho (R23,
## amending R20 after the stage's second review): measured against the
## mean, the term never let a mixed cell rest. The mean inflated by one
## heavy particle gave the waters around it a term of their own (-1997 in
## a cell of seven waters and a mercury particle), which expelled them
## upward whenever the cell above was not full and pumped the pool into a
## churn that never cleared the flag (REPORT.md, the rerun of the support
## rule); and a cell of one gas read stage 3's floors (seven steam
## particles, rho 628 against 629, a term of 5). Against the majority the
## majority is at rest by construction, whatever the floors, and only
## what is foreign to a cell moves through it.
##
## The support rule (R22, amending R20 after the stage's first review: a
## mixed cell never rested, since the term was re-added every substep and,
## where the particle could not move, stored and zeroed again by stage
## 14's wall test, two stores that kept the changed flag set; the probe's
## mercury tracer on the floor read vy 0 with verdict 1 for the rest of
## the run; restated by R23 on the destination's majority). The term is
## the buoyant push toward dest, the cell the particle would move into:
## the cell below its own for a sinking term (positive) and the cell above
## for a rising one. A packed layer supports it: the term is 0, and
## nothing is stored, when dest is off the grid or an obstacle (the mask
## of 6.8, read as stage 14 reads it), or when the particle does not fit
## dest (fill_all[dest] + amount > FRAC_ONE, the fit test, below) and the
## density_q of dest's dominant substance is not lighter than the
## particle for a sinking one (substance_density[dominant[dest]] >=
## rho_self) or not heavier for a rising one (<= rho_self); otherwise
## the term applies. This is the integer counterpart of the normal force
## of an incompressible layer, a law on fills and densities only: a
## packed pocket of gas under a plate, or under a layer of its own gas
## it does not fit, reaches a fixed point, while a bubble under a full
## cell of liquid still rises, the cell it enters being mostly heavier
## than it. The rule is written for every kind and both directions, and
## it is read for every kind: the stage's push reads it for gas, and
## the mass of stage 3b and the sinking clause's other readers
## (carried_below) for liquid and sediment.
##
## The fit test is the support test (settling design 6.1 and S16 of
## 6.10; the settling plan's Task 14). Until then the layer clause read
## "dest is full", fill_all[dest] >= FRAC_ONE. The settle stage fills a
## cell until the next particle would not fit and no further, so a
## resting pool's cells lie a fraction under a cell, and under the full
## test every film particle on such a cell was in free fall (spike 1,
## 4.1); with the fit test the stage's acceptance (a particle moves
## down exactly when it fits) and the support agree to the quantum. The
## comparison is formed as fill_all[dest] > FRAC_ONE - amount, the same
## one with every value a word: an amount is 0 to FRAC_ONE (R75), so the
## difference is too, where the sum of a word fill and an amount could
## pass a signed word. A cell the particle does not fit holds some
## amount (the particle alone always fits), so its dominant substance is
## one a particle carries.
##
## Afloat at the top of the liquid (ruling R61 of 2026-11-10, amending
## R22 and R23 after Task 14's second fix round: a light minority at a
## free surface had no fixed point, since the cell above it is never
## full, so its term was added in every substep, it left its cell for
## the AIR cell above, fell back under stage 14's gravity and was pushed
## again, and a thin layer of ash on a pool, or of water on mercury,
## kept its pool awake for ever). A rising particle that is not gas
## (KIND_LIQUID or KIND_SEDIMENT) is supported when the cell above it is
## typed AIR: no obstacle, which the lid clause has read by then, and
## fill_all under FLUID_FILL_Q. The clause reads the fill and not the
## type array because stage 3b asks this predicate before stage 3c
## stores this substep's types; it is stage 3c's rule on the same words,
## so the two stages still read one predicate (R24). Buoyancy lifts a
## particle through liquid, and above the top FLUID cell of its column
## there is none: Archimedes at the free surface, where a floating
## body's net force is 0, a law on kinds, fills and densities for every
## condensed kind. Under a FLUID cell that is not full the push stands
## (the particle rises into that cell and is afloat there), and under a
## full one the layer clause above decides. A gas particle is never
## afloat: it leaves the liquid through the surface, where stage 15
## converts it (R21), so its push stands under an AIR cell as under any
## cell that does not hold it. With the clause a floating layer has its
## fixed point: the afloat particles weighed as their medium under R24,
## so the projection read the pool under them as one liquid; under S25
## (the settling design's amendment 1, 5.5) they lie in their own slab
## at the top of their cell and weigh as themselves there. Since the
## stage pushes gas alone the clause moves no particle (a gas particle is
## never afloat); what it still decides is the slab stage 3b lays a
## liquid or a sediment particle at the top of a heavier liquid in.
##
## The same predicate serves the mass (R24, after the stage's third
## review: the projection weighed a cell holding a lone heavy particle by
## a mean rho 2.5 times its neighbours', and a dense cell beside light
## ones at one level has no hydrostatic solution, so the pool never
## rested). rests_in_medium(s, i), a particle of its cell's majority or
## one the layer it pushes toward supports, is what stage 3b (LiqMass)
## asks. For a gas particle, as R24 has it: the cell is loaded with the
## medium's density instead of the particle's own, a held bubble weighing
## as the liquid it displaces. For a liquid or a sediment particle, as
## S25 of the settling design's amendment 1 (5.5) amends R24: a held one
## lays its amount in its own substance's slab and weighs as itself
## where it lies, one that nothing holds in its cell's leading
## substance's slab, weighing as the liquid it passes through, and stage
## 3c forms the thrust of the slabs taken as stratified (LiqDensity).
## One function for both stages, so a gas particle counted as its
## medium gets no push and a pushed one counts as itself, by
## construction. The support test is five reads and two comparisons on
## words; a particle as dense as its medium pushes nowhere and is not
## supported, which costs nothing: its term is 0 and its own density is
## the medium's.
##
## Worked values (test_liquid_buoyancy.gd; the fixture's water 1_048_576,
## steam 629, mercury 14_155_776, eight particles of SPAWN_AMOUNT_Q): in a
## cell of seven waters and a steam particle the medium is water, so the
## steam gets div_oriented_i64(3276 * (629 - 1_048_576), 1_048_576) =
## -(3_433_074_372 / 1_048_576) = -3274 (3274.03 floored by orientation,
## B5) and each water nothing; the mercury particle of a cell of seven
## waters, the water of a cell of seven mercury particles and an ash
## sediment particle in water take nothing, held or not (their terms
## were 3033, -3033 and -1638); a steam particle under a cell of its
## own gas that it does not fit, or under an obstacle, 0 by support, and
## under a cell of water, full or not, -3274 still.
##
## Bounds and the GLSL's road (the range row of R20): rho_self and
## rho_amb are words (a density_q is asserted a word by
## set_substance_table), so their difference is one signed word, and
## GRAVITY_SUBSTEP_Q * |diff| is at most 3276 * 14_155_776 =
## 46_374_322_176, under 2^63: one signed product of two words
## (imulExtended, two words) divided by the word max(rho_self, rho_amb)
## through div_oriented64 on the GPU, the native product through
## LiquidMath.div_oriented_i64 on the twin (R7, R13), the magnitude
## divided and the sign restored (B5), the quotient at most 3276. vel_y
## is any word an upload put there, not a capped one (ruling R111 of
## 2026-11-11), so the sum is formed in 64 bits and clamped to the cap,
## which keeps the stored word inside design 4's range; the GLSL compares
## before it adds and stores this clamp's word for every vel_y
## (liq_g2p.glsl).


static func run(s: LiquidState) -> void:
	## For every live gas particle in a FLUID cell that neither is its
	## cell's majority nor is supported, forms the term against the
	## cell's medium and, when it is not 0, adds it and caps vel_y. A
	## particle that is not gas is skipped before anything is read of its
	## cell.
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) == 0 or s.particle(i, LiquidConstants.W_KIND) != LiquidConstants.KIND_GAS:
			continue
		var c := s.cell_of_particle(i)
		if s.type[c] != LiquidConstants.TYPE_FLUID or rests_in_medium(s, i):
			continue
		var term := _quantum(s.substance_density[s.particle(i, LiquidConstants.W_SUBSTANCE)], s.substance_density[s.dominant[c]])
		if term == 0:
			continue
		var vy := s.particle(i, LiquidConstants.W_VEL_Y) + term
		s.set_particle(i, LiquidConstants.W_VEL_Y, clampi(vy, -LiquidConstants.VEL_CAP_Q, LiquidConstants.VEL_CAP_Q))


static func is_majority(s: LiquidState, i: int) -> bool:
	## Whether live particle i is of its cell's dominant substance (R23).
	return s.particle(i, LiquidConstants.W_SUBSTANCE) == s.dominant[s.cell_of_particle(i)]


static func supported(s: LiquidState, i: int) -> bool:
	## The support rule (R22 on R23's majority, with R61's afloat clause)
	## for live particle i: with rho_self its density_q and rho_amb its
	## cell's medium's, dest is the cell below its own when rho_self >
	## rho_amb (it would sink) and the cell above when rho_self < rho_amb
	## (it would rise); the particle is supported when dest is off the
	## grid or an obstacle, or when it does not fit dest (fill_all[dest]
	## > FRAC_ONE - amount, the fit test) and the density_q of dest's
	## dominant substance is not lighter than the particle for a sinking
	## one (>= rho_self, the carried_below clause, the one source of that
	## test) or not heavier for a rising one (<= rho_self);
	## and a rising particle that is not gas is supported, afloat, when
	## dest is typed AIR, read as stage 3c types it: no obstacle and
	## fill_all[dest] < FLUID_FILL_Q (R61; the fill is this substep's when
	## stage 3b asks, the type array is not). A particle as dense as its
	## medium pushes nowhere and is not supported (nor does it need to be:
	## its term is 0 and its own density is the medium's).
	var c := s.cell_of_particle(i)
	var rho_self := s.substance_density[s.particle(i, LiquidConstants.W_SUBSTANCE)]
	var rho_amb := s.substance_density[s.dominant[c]]
	if rho_self == rho_amb:
		return false
	if rho_self > rho_amb:
		return carried_below(s, i)
	var dest := c - s.width
	if dest < 0 or s.obstacle[dest] == 1:
		return true
	if s.particle(i, LiquidConstants.W_KIND) != LiquidConstants.KIND_GAS and s.fill_all[dest] < LiquidConstants.FLUID_FILL_Q:
		return true
	if s.fill_all[dest] <= FixedMath.FRAC_ONE - s.particle(i, LiquidConstants.W_AMOUNT):
		return false
	return s.substance_density[s.dominant[dest]] <= rho_self


static func carried_below(s: LiquidState, i: int) -> bool:
	## Whether the cell below live particle i's cell carries it (ruling R25
	## of 2026-11-09, the sinking clause of the support rule R22/R23
	## factored out as the one source; on the fit test since the settling
	## plan's Task 14, the header): the cell below is off the grid or an
	## obstacle (the mask of 6.8, read as stage 14 reads it), or the
	## particle does not fit it, fill_all[below] + amount > FRAC_ONE,
	## formed as fill_all[below] > FRAC_ONE - amount, and its majority is
	## not lighter than the particle (substance_density[dominant[below]]
	## >= its own density_q). A packed layer, or the floor, carries what
	## rests on it, and the predicate has four readers: the support rule
	## above (through rests_in_medium: stage 3b loads a carried gas
	## particle's cell with the medium's density, R24, and lays a carried
	## liquid or sediment particle in its own slab, S25), stage 13 (a
	## particle in an AIR cell the layer below carries samples the grid,
	## blends, rests and is capped like a pool particle), stage 14 (such a
	## particle takes no gravity) and the settle stage's flight gate
	## (LiqSettlePair.in_flight, S4: a carried particle is not in flight).
	## Why (design 6.4 as amended; tests/perf/liquids/REPORT.md, probe
	## 2b): a particle above a full cell had no seat, since in an AIR
	## cell it was in free fall whatever lay under it; carried, a film on
	## a cell it does not fit comes to rest as a drop on the floor does.
	## A droplet over open air, over a cell with room for it, or over a
	## layer lighter than itself, is not carried: it keeps the free
	## flight of 6.2, or the settle stage seats it (S16: it moves down
	## exactly when it fits).
	var below := s.cell_of_particle(i) + s.width
	if below >= s.cell_count or s.obstacle[below] == 1:
		return true
	if s.fill_all[below] <= FixedMath.FRAC_ONE - s.particle(i, LiquidConstants.W_AMOUNT):
		return false
	return s.substance_density[s.dominant[below]] >= s.substance_density[s.particle(i, LiquidConstants.W_SUBSTANCE)]


static func rests_in_medium(s: LiquidState, i: int) -> bool:
	## Whether live particle i is at rest in its medium (R24): of its
	## cell's majority substance, or supported by the layer it pushes
	## toward. Stage 3b loads such a gas particle's cell with the medium's
	## density (R24) and lays such a liquid or sediment particle in its own
	## substance's slab (S25); this stage gives such a gas particle no
	## push.
	return is_majority(s, i) or supported(s, i)


static func _quantum(rho_self: int, rho_amb: int) -> int:
	## div_oriented_i64(GRAVITY_SUBSTEP_Q * (rho_self - rho_amb),
	## max(rho_self, rho_amb)): the net Archimedes force per unit of the
	## heavier phase's mass, a signed product of two words divided by a
	## positive word by orientation, at most GRAVITY_SUBSTEP_Q in magnitude
	## and exactly 0 for a particle of the medium's substance. Both
	## densities are positive (the density_q of a substance a solver
	## carries is: LiquidTableRange refuses, where a solver takes its
	## table, a liquid, a powder or a gas at 0 or less, ruling R109; and a
	## FLUID cell's dominant substance is one its particles carry), the
	## divisor of a division the GPU performs without a shield.
	assert(rho_self > 0 and rho_amb > 0, "LiqBuoyancy: a density is not positive")
	var diff := rho_self - rho_amb
	assert(LiquidMath.fits_i32(diff), "LiqBuoyancy: the density difference does not fit a signed word")
	return LiquidMath.div_oriented_i64(LiquidConstants.GRAVITY_SUBSTEP_Q * diff, maxi(rho_self, rho_amb))

