class_name LiqBuoyancy
extends RefCounted
## Stage 13b of the substep (liquids design 2026-11-02, 6.1 stage 13b and
## 6.6 as amended 2026-11-08 and 2026-11-09 after probe 1 and the stage's
## reviews and 2026-11-10 by ruling R61; bounds B1 and B5; rulings R7,
## R10, R13, R17, R18, R20, R22, R23 and R61 of the plan's ledger): the
## Archimedes law on the particle, run right
## after LiqG2p and before LiqAdvect. Every live particle (amount above 0,
## R10) whose cell is TYPE_FLUID, in index order (the GPU in any order: a
## particle writes its own word alone and reads the grid, exact S1), forms
## the term
##
##   a = div_oriented_i64(GRAVITY_SUBSTEP_Q * (rho_self - rho_amb),
##                        max(rho_self, rho_amb))
##
## with rho_self = substance_density[substance], its substance's density_q,
## and rho_amb = substance_density[dominant[cell]], the density_q of its
## cell's majority substance by amount (stage 3: the largest entry of
## cell_sub_amount, the lower id on a tie; the medium the particle is
## immersed in, R23), and, unless the layer it would move into supports it
## (the rule below), adds it to vel_y, then the cap, each axis's clamp to
## [-VEL_CAP_Q, VEL_CAP_Q] (design 4), stored through
## LiquidState.set_particle (B1), which sets the changed flag when the word
## differs (R17; vel_y is a motion word, R18). y grows downward, so a
## lighter particle (rho_self under rho_amb) takes a negative term and
## rises, a heavier one sinks, and a particle of the majority substance
## takes exactly 0 and is skipped before any store: a cell of one
## substance, at any fill, stores nothing, and in a mixed cell only the
## minority phase moves (a mercury or steam tracer in water, the water in
## a cell that is mostly mercury). A particle in an AIR or a WALL cell is
## untouched (6.2: a droplet in flight takes gravity from stage 14), and
## so is a dead one.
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
## of 6.8, read as stage 14 reads it), or when dest is full
## (fill_all[dest] >= FRAC_ONE) and the density_q of its dominant
## substance is not lighter than the particle for a sinking term
## (substance_density[dominant[dest]] >= rho_self) or not heavier for a
## rising one (<= rho_self); otherwise the term applies. This is the
## integer counterpart of the normal force of an incompressible layer, a
## law on fills and densities only: the interface cell of a layered pool
## (its minority mercury over full mercury), mercury on the floor and a
## packed pocket under a plate reach a fixed point, while a tracer through
## a full column of a lighter (or heavier) liquid still sinks (or rises),
## the full cell it enters being mostly lighter (or heavier) than it. So a
## resting pool's fixed point (design 6.4) stands: every majority particle
## stores nothing, and a minority particle at rest is supported.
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
## fixed point: the afloat particles store nothing and weigh as their
## medium, so the projection reads the pool under them as one liquid
## (twin_thin_light_layer_rests: a mercury pool with two waters in each
## surface cell rests at substep 23 where it never rested).
##
## The same predicate serves the mass (R24, after the stage's third
## review: the projection weighed a cell holding a lone heavy particle by
## a mean rho 2.5 times its neighbours', and a dense cell beside light
## ones at one level has no hydrostatic solution, so the pool never
## rested). rests_in_medium(s, i), a particle of its cell's majority or
## one the layer it pushes toward supports, is what stage 3b (LiqMass)
## asks to load the cell with the medium's density instead of the
## particle's own: the floor or the packed layer carries a supported
## particle's excess weight and the fluid feels only the displaced
## medium. One function for both stages, so a particle counted as its
## medium gets no push and a pushed particle counts as itself, by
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
## B5) and each water 0; in a cell of seven waters and a mercury particle
## the mercury gets div_oriented_i64(3276 * (14_155_776 - 1_048_576),
## 14_155_776) = 42_939_187_200 / 14_155_776 = 3033 (3033.33) and each
## water 0; in a cell of one water and seven mercury particles the water
## gets -3033 and each mercury particle 0; in a cell of four waters and
## four mercury particles the tie names water the medium (the lower id),
## so the mercury particles get 3033 and the waters 0; in a cell of one
## substance, at seven particles or eight, every particle 0; the mercury
## of the first cell over a full cell of mercury, or on the floor, 0 by
## support, and over a full cell of water 3033 still; the water of the
## third cell under an AIR cell 0, afloat (R61), and under a FLUID cell
## that is not full -3033; an ash sediment particle (524_288) in a cell
## of seven waters div_oriented_i64(3276 * (524_288 - 1_048_576),
## 1_048_576) = -1638 under a FLUID cell and 0 under an AIR one; the
## steam of the first cell -3274 under either.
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
## plus the quotient is a capped velocity plus at most 3276, one word; the
## cap keeps the stored word inside design 4's range.


static func run(s: LiquidState) -> void:
	## For every live particle in a FLUID cell that neither is its cell's
	## majority nor is supported, forms the term against the cell's medium
	## and, when it is not 0, adds it and caps vel_y.
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) == 0:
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
	## grid or an obstacle, or full (fill_all >= FRAC_ONE) and the
	## density_q of its dominant substance not lighter than the particle
	## for a sinking one (>= rho_self, the carried_below clause, the one
	## source of that test) or not heavier for a rising one (<= rho_self);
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
	if s.fill_all[dest] < FixedMath.FRAC_ONE:
		return false
	return s.substance_density[s.dominant[dest]] <= rho_self


static func carried_below(s: LiquidState, i: int) -> bool:
	## Whether the cell below live particle i's cell carries it (ruling R25
	## of 2026-11-09, the sinking clause of the support rule R22/R23
	## factored out as the one source): the cell below is off the grid or
	## an obstacle (the mask of 6.8, read as stage 14 reads it), or full
	## (fill_all >= FRAC_ONE) with a majority not lighter than the particle
	## (substance_density[dominant[below]] >= its own density_q). A packed
	## layer, or the floor, carries what rests on it, and the predicate has
	## three readers: the support rule above (a sinking minority particle's
	## push is 0 and, through rests_in_medium, stage 3b loads its cell with
	## the medium's density), stage 13 (a particle in an AIR cell the layer
	## below carries samples the grid, blends, rests and is capped like a
	## pool particle) and stage 14 (such a particle takes no gravity). Why
	## (design 6.4 as amended; tests/perf/liquids/REPORT.md, probe 2b): a
	## particle above a full cell had no seat, since in an AIR cell it was
	## in free fall whatever lay under it, and a ninth particle pushed out
	## of a full surface cell by the density correction fell straight back
	## in, a pump that kept a disturbed pool simmering for ever; carried, a
	## film on a full cell comes to rest as a drop on the floor does. A
	## droplet over open air, or over a layer lighter than itself, is not
	## carried and keeps the free flight of 6.2.
	var below := s.cell_of_particle(i) + s.width
	if below >= s.cell_count or s.obstacle[below] == 1:
		return true
	if s.fill_all[below] < FixedMath.FRAC_ONE:
		return false
	return s.substance_density[s.dominant[below]] >= s.substance_density[s.particle(i, LiquidConstants.W_SUBSTANCE)]


static func carried_fit(s: LiquidState, i: int) -> bool:
	## carried_below on the fit test (settling design 2026-11-23, 6.1, "the
	## fit test is the support test", and S16 of 6.10): whether the cell
	## below live particle i's cell carries it, with "the particle does not
	## fit the cell below", fill_all[below] + amount > FRAC_ONE, in place of
	## "the cell below is full", fill_all[below] >= FRAC_ONE; the other
	## clauses as they stand in carried_below (off the grid, an obstacle,
	## a majority not lighter than the particle). Why: the settle stage
	## fills a cell until the next particle would not fit and no further,
	## so a resting pool's cells lie a fraction under a cell, and under the
	## full test every film particle on such a cell is in free fall (spike
	## 1, 4.1); with the fit test the stage's acceptance (a particle moves
	## down exactly when it fits) and the support agree to the quantum.
	## The comparison is formed as fill_all[below] > FRAC_ONE - amount, the
	## same one with every value a word: an amount is 0 to FRAC_ONE (R75),
	## so the difference is too, where the sum of a word fill and an amount
	## could pass a signed word. A cell the particle does not fit holds
	## some amount (the particle alone always fits), so its dominant
	## substance is one a particle carries. Its one reader until the
	## settling plan's wire-in is the settle stage's flight gate
	## (LiqSettlePair.in_flight, S4); that task (Task 14) folds the two
	## predicates into one, and carried_below is untouched until then.
	var below := s.cell_of_particle(i) + s.width
	if below >= s.cell_count or s.obstacle[below] == 1:
		return true
	if s.fill_all[below] <= FixedMath.FRAC_ONE - s.particle(i, LiquidConstants.W_AMOUNT):
		return false
	return s.substance_density[s.dominant[below]] >= s.substance_density[s.particle(i, LiquidConstants.W_SUBSTANCE)]


static func rests_in_medium(s: LiquidState, i: int) -> bool:
	## Whether live particle i is at rest in its medium (R24): of its
	## cell's majority substance, or supported by the layer it pushes
	## toward. Stage 3b loads such a particle's cell with the medium's
	## density; this stage gives it no push.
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

