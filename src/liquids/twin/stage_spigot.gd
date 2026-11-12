class_name LiqSpigot
extends RefCounted
## Stage 0 of the substep (liquids design 2026-11-02, 6.7, 7.2; exact R1,
## R2, R4, P2; bounds B1 and B5; rulings R7, R9, R13 and R17 of
## 2026-11-02): the spigot. While s.spigot.on, each substep spawns its
## share of the tick's rate: total = rate_q + carry, amount = total /
## SUBSTEPS_PER_TICK and carry = total - amount * SUBSTEPS_PER_TICK
## (non-negative operands, a floor; the remainder is kept, R1, so a tick's
## twelve substeps spawn exactly rate_q: FRAC_ONE gives 87_381, 87_381,
## 87_382 with the carries 4, 8, 0, four times), as n = amount /
## SPAWN_AMOUNT_Q particles of SPAWN_AMOUNT_Q plus one of amount - n *
## SPAWN_AMOUNT_Q when that is not 0, appended in that order (the k-th
## particle of the substep has k from 0, the full ones first). Each is
## appended at the nozzle (x_q, y_q), inside the grid (asserted), with
## kind KIND_LIQUID, the spigot's substance, carries and solutes 0, and
## the aim velocity (vel_x_q, vel_y_q) perturbed by the perpendicular
## (-vel_y_q, vel_x_q) scaled by f / FRAC_ONE per axis: vel_x = vel_x_q +
## div_oriented(-vel_y_q * f, FRAC_ONE), vel_y = vel_y_q +
## div_oriented(vel_x_q * f, FRAC_ONE), with f = (FixedMath.hash32(
## run_seed, tick, substep, k) % (2 * SPIGOT_SPREAD_Q + 1)) -
## SPIGOT_SPREAD_Q, a draw in [-SPIGOT_SPREAD_Q, SPIGOT_SPREAD_Q] (the
## hash is a non-negative word, so the remainder is non-negative and the
## shift centres it; P2: the one random source, stateless, so a replay
## spawns the same stream), then design 4's cap on each axis, clampi to
## [-VEL_CAP_Q, VEL_CAP_Q]. The perturbation is applied at the nozzle and
## grows into a cone by free flight alone (6.7). The energy is
## CellWorld.ambient_energy_of(amount, substance, props) (R2, the paint
## law), ported onto the substance table as the same chain: fine(a) = (a
## * density_q * heat_capacity_q) >> FINE_SHIFT, CellWorld.
## thermal_mass_fine_of for a particle (two products, under 2^62: an
## amount of at most a cell, 2^20, times a density-capacity product under
## 2^42, the data's bound of exact design 4.3, which LiquidTableRange
## holds where a solver takes its table; ruling R109);
## cap_full = (density_q * heat_capacity_q) >> FRAC_SHIFT, CellWorld
## .thermal_mass_of of a full cell, whose mass_of(FRAC_ONE) is density_q
## itself; e_full = (cap_full * T_AMBIENT_Q) >> AMBIENT_SHIFT, CellWorld.
## e_ambient (2^20 capacity times 2^16 temperature to 2^14 energy); e =
## FixedMath.mul_div(e_full, fine(amount), fine(FRAC_ONE)), 0 for a
## massless substance (fine(FRAC_ONE) 0, the cell world's branch). The
## shifts are on non-negative products (B5) and e_full times fine(amount)
## stays under 2^53 (e_full under 2^23, fine under 2^30 for an amount at
## most FRAC_ONE), one FixedMath.mul_div (R7). spigot_amount and
## spigot_energy take the amount and energy of every spawn, accumulating
## over the tick for the readback (7.2) and cleared with the escaped sums
## by LiquidState.clear_escaped (R9). A spawn is an append, not a changed
## word, so it sets no changed flag (R17): the driver runs every substep
## while the spigot is on, and a spawned particle that then moves sets
## the flag itself. When the spigot is off nothing is spawned and the
## carry is left as it is (P6: the carry is saved state).
##
## The pool's bound (ruling R108 of 2026-11-11, plan Task 21a): nothing
## appends past the particle pool (LiquidState.capacity), and this stage
## keeps its arithmetic. It is the tick that keeps the spigot inside the
## pool: just before the apply it cuts the rate it hands the solver to
## rate_within of the slots the pool is sure to have free
## (CellTick._spigot_of_tick), so the particles of a substep always find
## their slots. run asserts it before it appends one: a substep whose
## particles do not fit stops the twin, as the device's stage appends
## nothing it is not covered for and the GPU solver refuses the call.
##
## Bounds and the GLSL's road: a perpendicular component times f is one
## signed product (a velocity word times a spread under 2^17,
## imulExtended), divided by FRAC_ONE by orientation (LiquidMath.
## div_oriented_i64 here, R13; the GLSL's div_oriented64 on the two
## words); the sum with the aim is asserted to fit a signed word, as the
## GPU forms it, before the cap. The GPU appends through an atomic counter
## on live, so the k-th particle of a substep lands wherever the counter
## says and the twin's index order, k ascending, is the documented
## tie-break (P3). Every appended word is asserted to fit (B1) before it
## is packed, as LiquidTestHelpers.add does.

const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const SPREAD := LiquidConstants.SPIGOT_SPREAD_Q
## The shift of CellWorld.e_ambient: capacity at FRAC (2^20) times
## temperature at TEMP (2^16) to energy at ENERGY (2^14), 20 + 16 - 14 =
## 22.
const AMBIENT_SHIFT := FixedMath.FRAC_SHIFT + FixedMath.TEMP_SHIFT - FixedMath.ENERGY_SHIFT


static func run(s: LiquidState, tick: int, substep: int, run_seed: int) -> void:
	## Spawns the substep's share when the spigot is on; nothing, and no
	## change to the carry, when it is off.
	var on: bool = s.spigot["on"]
	if not on:
		return
	var rate: int = s.spigot["rate_q"]
	var carry: int = s.spigot["carry"]
	assert(rate >= 0 and carry >= 0 and carry < SUBSTEPS, "LiqSpigot: the rate or the carry is out of range")
	var total := rate + carry
	var amount := total / SUBSTEPS
	s.spigot["carry"] = total - amount * SUBSTEPS
	var full := amount / LiquidConstants.SPAWN_AMOUNT_Q
	var rest := amount - full * LiquidConstants.SPAWN_AMOUNT_Q
	assert(fits_pool(full, rest, s.free_slots()), "LiqSpigot: the substep's particles pass the particle pool; the tick cuts the rate to the pool's room (ruling R108)")
	for k in range(full):
		_spawn(s, LiquidConstants.SPAWN_AMOUNT_Q, tick, substep, k, run_seed)
	if rest > 0:
		_spawn(s, rest, tick, substep, full, run_seed)


static func fits_pool(full: int, rest: int, free: int) -> bool:
	## The guard of a substep's spawn (ruling R108): whether its particles,
	## `full` of the spawn amount and one more for a remainder `rest` above
	## 0, fit the pool's `free` slots. run asserts it before it appends
	## one, the loud net under the tick's cut of the rate
	## (CellTick._spigot_of_tick); a predicate of its own, as
	## LiqViscosity.viscosity_fits is, so that its edge is held by rows
	## (twelve into twelve, a remainder into the last slot) where a failed
	## assert could only stop a run.
	return full + (1 if rest > 0 else 0) <= free


static func rate_within(slots: int) -> int:
	## The largest rate, an amount per tick at FRAC_ONE, whose tick appends
	## at most `slots` particles whatever the carry: (slots / SUBSTEPS) *
	## SUBSTEPS * SPAWN_AMOUNT_Q (ruling R108 of 2026-11-11: the tick cuts
	## the rate it hands the solver to the pool's room,
	## CellTick._spigot_of_tick).
	## With r = slots / SUBSTEPS particles a substep and rate <= SUBSTEPS *
	## r * SPAWN_AMOUNT_Q, a substep's amount (rate + carry) / SUBSTEPS is
	## at most r * SPAWN_AMOUNT_Q for every carry under SUBSTEPS (the carry
	## adds less than one quantum to the quotient), so run appends at most
	## r, as r full particles or fewer and a remainder, and the tick's
	## twelve substeps at most SUBSTEPS * r <= slots. One quantum more at
	## the carry SUBSTEPS - 1 gives a substep r full particles and a
	## remainder: the bound is the law's own. Under SUBSTEPS slots the rate
	## is 0. `slots` is not negative.
	assert(slots >= 0, "LiqSpigot.rate_within: a negative count of slots")
	return (slots / SUBSTEPS) * SUBSTEPS * LiquidConstants.SPAWN_AMOUNT_Q


static func ambient_energy(s: LiquidState, amount: int, sub: int) -> int:
	## The ambient energy of amount of substance sub by the chain above on
	## the substance table: equal to CellWorld.ambient_energy_of(amount,
	## sub, props) for the same quanta.
	var density := s.substance_density[sub]
	var capacity := s.substance_capacity[sub]
	var fine_full := fine(FixedMath.FRAC_ONE, density, capacity)
	if fine_full == 0:
		return 0
	var cap_full := (density * capacity) >> FixedMath.FRAC_SHIFT
	var e_full := (cap_full * CellWorld.T_AMBIENT_Q) >> AMBIENT_SHIFT
	return FixedMath.mul_div(e_full, fine(amount, density, capacity), fine_full)


static func fine(amount: int, density: int, capacity: int) -> int:
	## CellWorld.thermal_mass_fine_of on the table's quanta: (amount *
	## density * capacity) >> FINE_SHIFT, two products in 64 bits, a floor
	## of a non-negative value.
	assert(amount >= 0 and density >= 0 and capacity >= 0, "LiqSpigot.fine: a negative operand")
	return (amount * density * capacity) >> CellWorld.FINE_SHIFT


static func _spawn(s: LiquidState, amount: int, tick: int, substep: int, k: int, run_seed: int) -> void:
	## Appends the k-th particle of the substep with the given amount: the
	## spread, the capped velocity, the ambient energy, and the sums.
	var f := (FixedMath.hash32(run_seed, tick, substep, k) % (2 * SPREAD + 1)) - SPREAD
	var aim_x: int = s.spigot["vel_x_q"]
	var aim_y: int = s.spigot["vel_y_q"]
	var vx := aim_x + LiquidMath.div_oriented_i64(-aim_y * f, FixedMath.FRAC_ONE)
	var vy := aim_y + LiquidMath.div_oriented_i64(aim_x * f, FixedMath.FRAC_ONE)
	assert(LiquidMath.fits_i32(vx) and LiquidMath.fits_i32(vy), "LiqSpigot: a spawned velocity does not fit a signed word")
	vx = clampi(vx, -LiquidConstants.VEL_CAP_Q, LiquidConstants.VEL_CAP_Q)
	vy = clampi(vy, -LiquidConstants.VEL_CAP_Q, LiquidConstants.VEL_CAP_Q)
	var x: int = s.spigot["x_q"]
	var y: int = s.spigot["y_q"]
	assert(x >= 0 and y >= 0 and x < s.width * FixedMath.POS_ONE and y < s.height * FixedMath.POS_ONE,
		"LiqSpigot: the nozzle is outside the grid")
	var sub: int = s.spigot["substance"]
	assert(sub > 0 and sub < s.sub_cap, "LiqSpigot: the substance id is not in the table")
	var energy := ambient_energy(s, amount, sub)
	var given: Array[int] = [x, y, vx, vy, sub, amount, energy]
	for value in given:
		assert(LiquidState.fits_word(value), "LiqSpigot: a spawned word does not fit int32")
	var words := PackedInt32Array()
	words.resize(LiquidConstants.PARTICLE_WORDS)
	words[LiquidConstants.W_POS_X] = x
	words[LiquidConstants.W_POS_Y] = y
	words[LiquidConstants.W_VEL_X] = vx
	words[LiquidConstants.W_VEL_Y] = vy
	words[LiquidConstants.W_SUBSTANCE] = sub
	words[LiquidConstants.W_KIND] = LiquidConstants.KIND_LIQUID
	words[LiquidConstants.W_AMOUNT] = amount
	words[LiquidConstants.W_ENERGY] = energy
	s.append_particle(words)
	s.spigot_amount += amount
	s.spigot_energy += energy
	assert(LiquidState.fits_word(s.spigot_amount) and LiquidState.fits_word(s.spigot_energy),
		"LiqSpigot: a spigot sum does not fit int32")
