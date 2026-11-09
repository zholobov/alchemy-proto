class_name LiqBuoyancy
extends RefCounted
## Stage 13b of the substep (liquids design 2026-11-02, 6.1 stage 13b and
## 6.6 as amended 2026-11-08 after probe 1; bounds B1 and B5; rulings R7,
## R10, R13, R17, R18, R20 and R22 of the plan's ledger): the Archimedes law
## on the particle, run right after LiqG2p and before LiqAdvect. Every live
## particle (amount above 0, R10) whose cell is TYPE_FLUID, in index order
## (the GPU in any order: a particle writes its own word alone and reads
## the grid, exact S1), forms the term
##
##   a = div_oriented_i64(GRAVITY_SUBSTEP_Q * (rho_self - rho_cell),
##                        max(rho_cell, rho_self))
##
## with rho_self = substance_density[substance], its substance's density_q,
## and rho_cell = rho[cell], the cell's mean density of this substep (stage
## 3: mass over fill_all), and, unless the layer it would move into
## supports it (the rule below), adds it to vel_y, then the cap, each
## axis's clamp to [-VEL_CAP_Q, VEL_CAP_Q] (design 4), stored through
## LiquidState.set_particle (B1), which sets the changed flag when the word
## differs (R17; vel_y is a motion word, R18). y grows downward, so a
## lighter particle (rho_self under rho_cell) takes a negative term and
## rises, a heavier one sinks. A particle in an AIR or a WALL cell is
## untouched (6.2: a droplet in flight takes gravity from stage 14), and
## so is a dead one.
##
## Why this form (R20; design 6.6): the term is the net Archimedes force,
## g * (rho_self - rho_cell), per unit of the heavier phase's mass. For a
## particle heavier than its cell it is the own-mass form g * (1 - rho_cell
## / rho_self) exactly, Archimedes' law on the particle; for a lighter one
## the force is taken per unit of the displaced liquid's mass, which bounds
## a bubble's rise by g: |rho_self - rho_cell| never exceeds max(rho_cell,
## rho_self), so |a| <= GRAVITY_SUBSTEP_Q with no clamp constant (the float
## solver's -3 g clamp and cardinal rule are not carried), where the
## own-mass form on a bubble would give steam in a cell of water 3276 -
## mul_div(3276, 1_048_576, 629) = 3276 - 5_461_263 quanta per substep,
## 1666 g, and put it at the speed cap in one substep. A law on the two
## densities only: no data beyond density_q, no threshold, no direction
## rule. The drag that gives a terminal relative speed is the PIC fraction
## of the FLIP blend already in stage 13, (FLIP_DEN - FLIP_NUM) / FLIP_DEN
## = 1 / 20 per substep: each substep pulls the particle's velocity a
## twentieth of the way toward its cell's field, which the particle's own
## P2G share hardly moves, so the relative velocity settles where a =
## v_rel / 20, near 20 a, about a cell per tick at a = g (20 * 3273 =
## 65_460 quanta per tick for steam in water, 20 * 2654 = 53_080 for
## mercury) and ten rows in some fifteen ticks from rest. Probe 1 (plan
## Task 9, tests/perf/liquids/REPORT.md) found the projection alone gives
## a one-in-eight steam particle's cell a lift of 29 to 86 quanta per
## substep, zeroed by the rest rule (0.01 cells per tick with the rule
## off), and sinks a one-in-eight mercury particle at 0.15 to 0.3 cells
## per tick: the particles of a cell sample one field, so a sub-cell
## density difference gets no separating force from the grid; this stage
## is that force.
##
## The support rule (R22, amending R20 after the stage's first review: a
## mixed cell never rested, since the term was re-added every substep and,
## where the particle could not move, stored and zeroed again by stage
## 14's wall test, two stores that kept the changed flag set; the probe's
## mercury tracer on the floor read vy 0 with verdict 1 for the rest of
## the run). The term is the buoyant push toward dest, the cell the
## particle would move into: the cell below its own for a sinking term
## (positive) and the cell above for a rising one. A packed layer
## supports it: the term is 0, and nothing is stored, when dest is off the
## grid or an obstacle (the mask of 6.8, read as stage 14 reads it), or
## when dest is full (fill_all[dest] >= FRAC_ONE) and not lighter than the
## particle for a sinking term (rho[dest] >= rho_self) or not heavier for
## a rising one (rho[dest] <= rho_self); otherwise the term applies. This
## is the integer counterpart of the normal force of an incompressible
## layer, a law on fills and densities only: the interface cell of a
## layered pool (its waters under full water, its mercury over full
## mercury), mercury on the floor and a packed pocket under a plate reach
## a fixed point, while a tracer through a full column of a lighter (or
## heavier) liquid still sinks (or rises), the full cell it enters being
## lighter (or heavier) than it. A cell of one liquid gets a term of 0:
## water's rho is its density_q exactly (its mass sum takes no floor),
## and stage 3's single floor leaves a FLUID cell's rho under its
## substance's density_q by at most 2 quanta, under a quantum of the term
## for any density_q above 2 * GRAVITY_SUBSTEP_Q = 6552, every liquid's;
## a cell of one gas may read a few quanta (seven steam particles, rho
## 628 against 629, read a sinking term of 5), which the support rule
## zeroes over a full layer and the drag holds under 100 quanta per tick
## elsewhere. So under the rule a resting pool's fixed point (design 6.4)
## stands: a cell of one liquid stores nothing, and a mixed cell at rest
## is supported.
##
## Worked values (test_liquid_buoyancy.gd; the fixture's water 1_048_576,
## steam 629, mercury 14_155_776, eight particles of SPAWN_AMOUNT_Q): in a
## cell of seven waters and a steam particle, rho_cell 917_582 (the mass
## sum 962_155_118_592 shifted once by 20, over fill_all 2^20), the steam
## gets div_oriented_i64(3276 * (629 - 917_582), 917_582) =
## -(3_003_938_028 / 917_582) = -3273 (3273.75 floored by orientation,
## B5) and each water div_oriented_i64(3276 * (1_048_576 - 917_582),
## 1_048_576) = 429_136_344 / 1_048_576 = 409; in a cell of seven waters
## and a mercury particle, rho_cell 2_686_976 (917_504 + 1_769_472), the
## mercury gets div_oriented_i64(3276 * (14_155_776 - 2_686_976),
## 14_155_776) = 37_571_788_800 / 14_155_776 = 2654 and each water
## div_oriented_i64(3276 * (1_048_576 - 2_686_976), 2_686_976) =
## -(5_367_398_400 / 2_686_976) = -1997; in a cell of pure water 0; the
## mercury of the first cell over a full cell of mercury, or on the floor,
## 0 by support, and over a full cell of water 2654 still.
##
## Bounds and the GLSL's road (the range row of R20): rho_self and
## rho_cell are words (a density_q is asserted a word by
## set_substance_table; rho is at most the densest substance's, stage 3),
## so their difference is one signed word, and GRAVITY_SUBSTEP_Q * |diff|
## is at most 3276 * 14_155_776 = 46_374_322_176, under 2^63: one signed
## product of two words (imulExtended, two words) divided by the word
## max(rho_cell, rho_self) through div_oriented64 on the GPU, the native
## product through LiquidMath.div_oriented_i64 on the twin (R7, R13), the
## magnitude divided and the sign restored (B5), the quotient at most
## 3276. vel_y plus the quotient is a capped velocity plus at most 3276,
## one word; the cap keeps the stored word inside design 4's range. The
## support test is three reads and two comparisons on words.


static func run(s: LiquidState) -> void:
	## Forms the term, tests the layer it pushes toward, and where the
	## layer does not support the particle adds the term and caps vel_y,
	## for every live particle in a FLUID cell.
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) == 0:
			continue
		var c := s.cell_of_particle(i)
		if s.type[c] != LiquidConstants.TYPE_FLUID:
			continue
		var rho_self := s.substance_density[s.particle(i, LiquidConstants.W_SUBSTANCE)]
		var term := _quantum(rho_self, s.rho[c])
		if term == 0 or _supported(s, c, term, rho_self):
			continue
		var vy := s.particle(i, LiquidConstants.W_VEL_Y) + term
		s.set_particle(i, LiquidConstants.W_VEL_Y, clampi(vy, -LiquidConstants.VEL_CAP_Q, LiquidConstants.VEL_CAP_Q))


static func _quantum(rho_self: int, rho_cell: int) -> int:
	## div_oriented_i64(GRAVITY_SUBSTEP_Q * (rho_self - rho_cell),
	## max(rho_cell, rho_self)): the net Archimedes force per unit of the
	## heavier phase's mass, a signed product of two words divided by a
	## positive word by orientation, at most GRAVITY_SUBSTEP_Q in magnitude.
	## Both densities are positive in a FLUID cell (a substance's density_q
	## is, and rho is at least half the lightest substance's, stage 3), the
	## divisor of a division the GPU performs without a shield.
	assert(rho_self > 0 and rho_cell > 0, "LiqBuoyancy: a density is not positive")
	var diff := rho_self - rho_cell
	assert(LiquidMath.fits_i32(diff), "LiqBuoyancy: the density difference does not fit a signed word")
	return LiquidMath.div_oriented_i64(LiquidConstants.GRAVITY_SUBSTEP_Q * diff, maxi(rho_cell, rho_self))


static func _supported(s: LiquidState, c: int, term: int, rho_self: int) -> bool:
	## The support rule (R22) for a particle in cell c with a non-zero
	## term: dest is the cell below c for a sinking term (positive) and the
	## cell above for a rising one; the particle is supported when dest is
	## off the grid or an obstacle, or full (fill_all >= FRAC_ONE) and not
	## lighter than the particle for a sinking term (rho[dest] >= rho_self)
	## or not heavier for a rising one (rho[dest] <= rho_self).
	var dest := c + s.width if term > 0 else c - s.width
	if dest < 0 or dest >= s.cell_count or s.obstacle[dest] == 1:
		return true
	if s.fill_all[dest] < FixedMath.FRAC_ONE:
		return false
	return s.rho[dest] >= rho_self if term > 0 else s.rho[dest] <= rho_self
