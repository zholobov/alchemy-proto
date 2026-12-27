class_name TestLiquidSurface
extends RefCounted
## Unit tests for stage 15, the changed flag, the twin's substep driver and
## the spigot (liquids design 2026-11-02, 6.1 stage 15, 6.4, 6.7, 7.2, 7.5;
## rulings R9, R10 and R17 of 2026-11-02, R19 of 2026-11-08 and R21 of
## 2026-11-09): the free-surface conversion of bubbles into the escaped
## sums, with the clause that no liquid lies over the bubble (an open cell
## with under an eighth of liquid above, or an obstacle above a cell under
## half full), the absence of a dead
## particle to every
## stage, the flag that marks a substep which changed the particles or the
## pressure, the driver's exact skip and its wake on a mask change, and the
## spigot's schedule, its spread and its silence when off. Every expected
## value is an integer derived by hand in its test's comment (exact T1)
## except the spigot's per-particle spread, which FixedMath.hash32 fixes
## (P2) and the test derives through the same hash, on grids of a few
## cells (design 9). The driver tests build a LiquidTwinSolver over the
## fixture's substances with the wall ring uploaded as its mask and read
## its LiquidState directly.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const FLUID := LiquidConstants.TYPE_FLUID
const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const FRAC_ONE := FixedMath.FRAC_ONE
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const CAP := LiquidConstants.VEL_CAP_Q
const SPREAD := LiquidConstants.SPIGOT_SPREAD_Q
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_SUBSTANCE := LiquidConstants.W_SUBSTANCE
const W_KIND := LiquidConstants.W_KIND
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
## The nozzle of every spigot here, (2 * POS_ONE, 2 * POS_ONE), the corner
## of cell (2, 2) of a 4x4 grid, an interior cell inside the wall ring.
const NOZZLE := 2 * FixedMath.POS_ONE


static func run_tests() -> Array:
	return [
		_test_surface_converts_thin_liquid(),
		_test_surface_needs_no_liquid_above(),
		_test_dead_particle_absent(),
		_test_changed_flag_fixed_point(),
		_test_driver_skip_exact(),
		_test_driver_wakes_on_mask(),
		_test_driver_runs_settle_after_advect(),
		_test_spigot_schedule_one_cell_per_tick(),
		_test_spigot_spread_perpendicular(),
		_test_spigot_off_spawns_nothing(),
	]


static func _words(s: LiquidState, i: int) -> Array[int]:
	## Particle i's six motion words: pos_x, pos_y, vel_x, vel_y, carry_x,
	## carry_y.
	return [
		s.particle(i, LiquidConstants.W_POS_X), s.particle(i, LiquidConstants.W_POS_Y),
		s.particle(i, W_VEL_X), s.particle(i, W_VEL_Y),
		s.particle(i, LiquidConstants.W_CARRY_X), s.particle(i, LiquidConstants.W_CARRY_Y),
	]


static func _to_normalise(s: LiquidState) -> void:
	## Stages 1 to 3c: the scratch cleared, the lists, the sums, the
	## fields (fill_liquid among them) that stage 15 reads, the mass and
	## the type that stage 14 reads.
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)
	LiqMass.run(s)
	LiqDensity.run(s)


static func _solver(run_seed: int, height: int = 4) -> LiquidTwinSolver:
	## A 4 by height (4 by default) twin solver over the fixture's
	## substances with the wall ring (the obstacle mask of
	## LiquidTestHelpers.state) uploaded as its mask.
	var solver := LiquidTwinSolver.new()
	solver.setup(4, height, L.props(), run_seed)
	solver.set_obstacles(L.state(4, height).obstacle)
	return solver


static func _event(on: bool, vx: int, vy: int, rate: int) -> Dictionary:
	## A spigot event (design 6.7) of water at the nozzle, aimed (vx, vy)
	## at rate per tick.
	return {"on": on, "x_q": NOZZLE, "y_q": NOZZLE, "vel_x_q": vx, "vel_y_q": vy,
		"substance": H.WATER, "rate_q": rate}


static func _arm(s: LiquidState, vx: int, vy: int, rate: int) -> void:
	## Turns a state's own spigot on: water at the nozzle, aimed (vx, vy)
	## at rate per tick, the carry left as it is.
	s.spigot["on"] = true
	s.spigot["x_q"] = NOZZLE
	s.spigot["y_q"] = NOZZLE
	s.spigot["vel_x_q"] = vx
	s.spigot["vel_y_q"] = vy
	s.spigot["substance"] = H.WATER
	s.spigot["rate_q"] = rate


static func _spread(run_seed: int, tick: int, substep: int, k: int) -> int:
	## The hash's spread f for the k-th particle of a substep (design 6.7):
	## (hash32 % (2 * SPIGOT_SPREAD_Q + 1)) - SPIGOT_SPREAD_Q, in
	## [-SPIGOT_SPREAD_Q, SPIGOT_SPREAD_Q].
	return (FixedMath.hash32(run_seed, tick, substep, k) % (2 * SPREAD + 1)) - SPREAD


static func _counts(solver: LiquidTwinSolver) -> Array[int]:
	## [substeps run, substeps skipped].
	return [solver.substeps_run(), solver.substeps_skipped()]


static func _test_surface_converts_thin_liquid() -> Dictionary:
	## Stage 15 (design 6.1 stage 15, 7.2, 7.5; ruling R19 of 2026-11-08): a
	## KIND_GAS particle whose cell's fill_liquid, stage 3's sum of the
	## liquid and sediment amounts, is under CellWorld.LIQ_MIN_Q = FRAC_ONE
	## / 8 = 131_072, and over which no liquid lies (the cell above it open
	## and under LIQ_MIN_Q of liquid too; surface_needs_no_liquid_above pins
	## that clause), adds its amount to escaped_amount[cell * sub_cap +
	## substance] and its energy to the two escaped energy words and dies:
	## amount and energy 0, its kind, substance, position and velocity as
	## they were. A 5x4 state (sub_cap 9, the fixture's eight ids and the
	## empty id), stages 1 to 3 then stage 15; the three cells are in row
	## 2 with row 1 empty above them (open air at fill_liquid 0), so the
	## own cell's fill alone decides. Cell A = (1, 2) = 11: water of
	## SPAWN_AMOUNT_Q - 1 = 131_071 and a steam bubble of 131_072 at energy
	## 12_345 with velocity (1000, -2000): fill_liquid 131_071 < 131_072,
	## so the bubble converts: escaped_amount[11 * 9 + 5 = 104] = 131_072,
	## escaped_energy_lo[104] = 12_345, hi 0 (the brief's case). Cell B =
	## (2, 2) = 12: water of exactly 131_072 and a steam bubble at energy
	## 999: 131_072 < 131_072 is false, so it stays whole and
	## escaped_amount[12 * 9 + 5 = 113] is 0 (the threshold is sharp). Cell
	## C = (3, 2) = 13: water of 100, an air bubble (AIR, KIND_GAS) of
	## 50_000 at energy 100 and a steam bubble of 131_072 at 12_345: both
	## convert into their own substance's entry, escaped_amount[117 + 1 =
	## 118] = 50_000 with energy 100 and [117 + 5 = 122] = 131_072 with
	## 12_345; the escaped amounts sum to 312_144 and the low energy words
	## to 24_790. No water particle converts (a rule on kind), A's 131_071
	## among them. The flag: stages 1 to 3 store scratch alone and leave
	## changed[flag] 0 after LiqClear (ruling R17); the conversion stores a
	## different amount through set_particle, so it reads 1 after stage
	## 15. Break: test fill_all instead of fill_liquid (A's 262_143 is not
	## thin and its bubble would stay), use <= (B's bubble converts),
	## index the sums by substance * cell_count + cell (A's entry would
	## land at 5 * 20 + 11 = 111), convert liquid particles too (A's
	## water), or zero the kind with the amount.
	var s := L.state(5, 4)
	var a_water := L.add(s, POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN - 1, 0)
	var a_steam := L.add(s, POS_ONE + HALF, 2 * POS_ONE + HALF, 1000, -2000, H.STEAM, GAS, SPAWN, 12_345)
	var b_water := L.add(s, 2 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	var b_steam := L.add(s, 2 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.STEAM, GAS, SPAWN, 999)
	var c_water := L.add(s, 3 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.WATER, LIQUID, 100, 0)
	var c_air := L.add(s, 3 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.AIR, GAS, 50_000, 100)
	var c_steam := L.add(s, 3 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.STEAM, GAS, SPAWN, 12_345)
	_to_normalise(s)
	var flag_before := s.changed[s.flag]
	LiqSurface.run(s)
	var got: Array[int] = [
		s.fill_liquid[11], s.fill_liquid[12], s.fill_liquid[13],
		s.escaped_amount[104], s.escaped_energy_lo[104], s.escaped_energy_hi[104],
		s.escaped_amount[113], s.escaped_energy_lo[113],
		s.escaped_amount[118], s.escaped_energy_lo[118], s.escaped_amount[122], s.escaped_energy_lo[122],
		L.sum_of(s.escaped_amount), L.sum_of(s.escaped_energy_lo), L.sum_of(s.escaped_energy_hi),
		s.particle(a_steam, W_AMOUNT), s.particle(a_steam, W_ENERGY), s.particle(a_steam, W_KIND), s.particle(a_steam, W_SUBSTANCE),
		s.particle(b_steam, W_AMOUNT), s.particle(b_steam, W_ENERGY),
		s.particle(c_air, W_AMOUNT), s.particle(c_air, W_ENERGY), s.particle(c_steam, W_AMOUNT), s.particle(c_steam, W_ENERGY),
		s.particle(a_water, W_AMOUNT), s.particle(b_water, W_AMOUNT), s.particle(c_water, W_AMOUNT),
		flag_before, s.changed[s.flag],
	]
	got.append_array(_words(s, a_steam))
	var expected: Array[int] = [
		131_071, 131_072, 100,
		131_072, 12_345, 0,
		0, 0,
		50_000, 100, 131_072, 12_345,
		312_144, 24_790, 0,
		0, 0, GAS, H.STEAM,
		131_072, 999,
		0, 0, 0, 0,
		131_071, 131_072, 100,
		0, 1,
		POS_ONE + HALF, 2 * POS_ONE + HALF, 1000, -2000, 0, 0,
	]
	var ok := got == expected
	var msg := "expected [the three fills, A's escaped amount and energy words, B's, C's air and steam entries, the escaped totals, A's bubble's amount, energy, kind and substance, B's bubble's amount and energy, C's two bubbles', the three waters' amounts, the flag before and after, A's bubble's six motion words] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("surface_converts_thin_liquid", ok, msg)


static func _test_surface_needs_no_liquid_above() -> Dictionary:
	## Rulings R19 of 2026-11-08 and R21 of 2026-11-09 (design 7.5 as
	## amended; Task 9's probe found a cell of pure steam converting through
	## stage 15 wherever it was, its own fill_liquid being 0): a gas
	## particle converts only when, besides its own cell's fill_liquid
	## being under LIQ_MIN_Q, no liquid lies over it: the cell directly
	## above is open (not an obstacle: the mask of design 6.8, the vessel's
	## wall and the settled powder) and has fill_liquid under LIQ_MIN_Q too,
	## or it is an obstacle and the own cell holds under FLUID_FILL_Q of
	## matter in all (R21: thin air under an overhang is atmosphere, a
	## packed pocket under a plate, fill_all at or above FLUID_FILL_Q, stays
	## a pocket); a particle in the top row counts the cell above as open
	## air. A 7x4 state, stages 1 to 3 then stage 15, steam bubbles of
	## SPAWN_AMOUNT_Q at energies 111 to 704 alone or together in their
	## cells (fill_liquid 0, so the own-cell test holds for each and the
	## cell above decides): P = (1, 2) = 15 under Q = (1, 1) = 8 holding
	## eight waters of SPAWN_AMOUNT_Q (fill_liquid 1_048_576): stays, a
	## whole-cell bubble deep in the pool; R = (2, 1) = 9, a lone bubble
	## under the ring's (2, 0) = 2 (obstacle 1) with fill_all 131_072 under
	## FLUID_FILL_Q = 524_288: converts (R21; under R19 alone it stayed),
	## escaped_amount[9 * 9 + 5 = 86] = 131_072 with energy 222; S = (2, 2)
	## = 16 under R, whose fill_liquid is 0 (a bubble above is not liquid)
	## and which is no obstacle: converts, escaped_amount[16 * 9 + 5 = 149]
	## = 131_072 with energy 333; V = (3, 2) = 17 under W = (3, 1) = 10
	## holding water of exactly LIQ_MIN_Q = 131_072: stays (the threshold
	## above is as sharp as the own cell's); X = (4, 2) = 18 under Y = (4,
	## 1) = 11 holding water of 131_071: converts, escaped_amount[18 * 9 +
	## 5 = 167] = 131_072 with energy 555; U = (4, 0) = 4 in the top row,
	## its ring cell opened by hand (obstacle[4] = 0, a vessel open to the
	## sky): converts, escaped_amount[4 * 9 + 5 = 41] = 131_072 with energy
	## 666; Z = (5, 1) = 12, four bubbles at energies 701 to 704 under the
	## ring's (5, 0) = 5, fill_all 4 * 131_072 = 524_288, exactly
	## FLUID_FILL_Q: all four stay, a packed pocket under a plate (R21's
	## threshold is as sharp as the others). Four convert: the escaped
	## amounts sum to 524_288 and the low energy words to 222 + 333 + 555 +
	## 666 = 1776; the six that stay keep their amount and energy; the flag
	## reads 0 before stage 15 and 1 after. Break: read the own cell alone
	## (P, V and Z convert too: 1_310_720 escaped), test fill_all above
	## instead of fill_liquid (S stays under R's 131_072 of gas), use <=
	## above (V converts), drop the obstacle branch (R stays, R19's reading),
	## test fill_liquid under the obstacle instead of fill_all (Z's four
	## convert), use > on it (Z converts), or treat the top row as closed
	## (U stays).
	var s := L.state(7, 4)
	s.obstacle[4] = 0
	for _k in range(8):
		L.add(s, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	var p_bubble := L.add(s, POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.STEAM, GAS, SPAWN, 111)
	var r_bubble := L.add(s, 2 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.STEAM, GAS, SPAWN, 222)
	var s_bubble := L.add(s, 2 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.STEAM, GAS, SPAWN, 333)
	L.add(s, 3 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	var v_bubble := L.add(s, 3 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.STEAM, GAS, SPAWN, 444)
	L.add(s, 4 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN - 1, 0)
	var x_bubble := L.add(s, 4 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, H.STEAM, GAS, SPAWN, 555)
	var u_bubble := L.add(s, 4 * POS_ONE + HALF, HALF, 0, 0, H.STEAM, GAS, SPAWN, 666)
	var z_first := L.add(s, 5 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.STEAM, GAS, SPAWN, 701)
	for k in range(3):
		L.add(s, 5 * POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.STEAM, GAS, SPAWN, 702 + k)
	_to_normalise(s)
	var flag_before := s.changed[s.flag]
	LiqSurface.run(s)
	var got: Array[int] = [
		s.fill_liquid[8], s.fill_liquid[9], s.fill_liquid[10], s.fill_liquid[11], s.fill_liquid[12],
		s.fill_all[9], s.fill_all[12], s.obstacle[2], s.obstacle[5], s.obstacle[4],
		s.particle(p_bubble, W_AMOUNT), s.particle(r_bubble, W_AMOUNT), s.particle(s_bubble, W_AMOUNT),
		s.particle(v_bubble, W_AMOUNT), s.particle(x_bubble, W_AMOUNT), s.particle(u_bubble, W_AMOUNT),
		s.particle(z_first, W_AMOUNT) + s.particle(z_first + 1, W_AMOUNT) + s.particle(z_first + 2, W_AMOUNT) + s.particle(z_first + 3, W_AMOUNT),
		s.particle(p_bubble, W_ENERGY), s.particle(r_bubble, W_ENERGY), s.particle(s_bubble, W_ENERGY),
		s.particle(v_bubble, W_ENERGY), s.particle(x_bubble, W_ENERGY), s.particle(u_bubble, W_ENERGY),
		s.particle(z_first, W_ENERGY) + s.particle(z_first + 1, W_ENERGY) + s.particle(z_first + 2, W_ENERGY) + s.particle(z_first + 3, W_ENERGY),
		s.escaped_amount[140], s.escaped_amount[86], s.escaped_amount[149],
		s.escaped_amount[158], s.escaped_amount[167], s.escaped_amount[41], s.escaped_amount[113],
		s.escaped_energy_lo[86], s.escaped_energy_lo[149], s.escaped_energy_lo[167], s.escaped_energy_lo[41],
		L.sum_of(s.escaped_amount), L.sum_of(s.escaped_energy_lo), flag_before, s.changed[s.flag],
	]
	var expected: Array[int] = [
		FRAC_ONE, 0, SPAWN, SPAWN - 1, 0,
		SPAWN, 4 * SPAWN, 1, 1, 0,
		SPAWN, 0, 0,
		SPAWN, 0, 0,
		4 * SPAWN,
		111, 0, 0,
		444, 0, 0,
		2810,
		0, SPAWN, SPAWN,
		0, SPAWN, SPAWN, 0,
		222, 333, 555, 666,
		4 * SPAWN, 1776, 0, 1,
	]
	var ok := got == expected
	var msg := "expected [the fill_liquid of Q, R, W, Y, Z, the fill_all of R and Z, the mask at (2, 0), (5, 0) and (4, 0); the amounts of P, R, S, V, X, U and Z's four together; their energies; the escaped amounts at P, R, S, V, X, U, Z; the escaped energies at R, S, X, U; the escaped totals; the flag before and after] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("surface_needs_no_liquid_above", ok, msg)


static func _test_dead_particle_absent() -> Dictionary:
	## Ruling R10 of 2026-11-02 (exact R3: a zero amount is an empty slot):
	## a particle at amount 0 is absent to every stage until compaction.
	## (a) A 4x5 state S (a row taller than the suite's 4x4, so that the
	## open cell (1, 3) = 13 lies under cell 9 and the water is in free
	## flight: on the 4x4 the ring would lie under it and, since ruling R25,
	## the floor would carry the water and stage 14 add no gravity; every
	## index below is the same on both grids, cell 9, the u faces 11 and
	## 12, the escaped entry 86): cell (1, 2) = 9 holds water of 131_071 with
	## velocity (300, 400) at energy 777 and a steam bubble of 131_072 at
	## 12_345 with velocity (1000, -2000), both at the centre (98_304,
	## 163_840); stages 1 to 3 then 15 convert the bubble (fill_liquid
	## 131_071 under LIQ_MIN_Q, and the cell above, (1, 1) = 5, empty and
	## open: ruling R19). Stage 2 before the conversion summed both: each
	## particle's u sample (98_304, 131_072) has fx 32_768 and fy 0, so
	## its four weights sum to 65_536 and the u weight sum reads 131_072,
	## and cell_amount_all 262_143. Stage 2 after it, on S and on a state
	## T holding the water alone, gives equal accumulators, cell sums,
	## faces and fields: the u weight sum 65_536, cell_amount_all 131_071,
	## the energy 777, and the u faces 11 = u(1, 2) and 12 = u(2, 2) at
	## 300 * 32_768 = 9_830_400 each, where the bubble's 1000 would have
	## added 32_768_000. Stage 14 then leaves the dead bubble's six words
	## (98_304, 163_840, 1000, -2000, 0, 0) while the water, in a TYPE_AIR
	## cell (fill_all 131_071 < FLUID_FILL_Q), takes gravity: vel_y 400 +
	## 3276 = 3676, step_y 3676 / 12 = 306 (306.33) with carry 4, step_x
	## 300 / 12 = 25 with carry 0, so (98_329, 164_146, 300, 3676, 0, 4).
	## Stage 15 again (after a LiqClear, the fill still
	## 131_071) leaves the escaped sums at 131_072 and 12_345 and the flag
	## clear: nothing is stored for a dead particle. (b) Stage 13: cell
	## (1, 1) of a typed 4x4 state FLUID, every u and u_old at 20_000, v
	## and v_old 0: a live water particle at the centre with velocity (0,
	## 0) blends to the pull (20_000 - 0) * 1 / 20 = 1000 on x (delta 0),
	## kept by the rest rule (1000 is not under 655), so (1000, 0); a dead
	## one (amount 0) beside it keeps (0, 0). Break: drop the amount test
	## in stage 2 (the dead bubble lends its weight again: the sum reads
	## 131_072 and face 6 42_598_400), in stage 14 (the dead bubble falls:
	## vel_y -2000 + 3276 = 1276 and y moves by 1276 / 12 = 106), or in
	## stage 13 (the dead particle reads 1000).
	var s := L.state(4, 5)
	var water := L.add(s, POS_ONE + HALF, 2 * POS_ONE + HALF, 300, 400, H.WATER, LIQUID, SPAWN - 1, 777)
	var bubble := L.add(s, POS_ONE + HALF, 2 * POS_ONE + HALF, 1000, -2000, H.STEAM, GAS, SPAWN, 12_345)
	_to_normalise(s)
	var weight_before := L.sum_of(s.acc_u_w)
	var all_before := s.cell_amount_all[9]
	var face_before := s.acc_u_lo[11]
	LiqSurface.run(s)
	var t := L.state(4, 5)
	L.add(t, POS_ONE + HALF, 2 * POS_ONE + HALF, 300, 400, H.WATER, LIQUID, SPAWN - 1, 777)
	_to_normalise(s)
	_to_normalise(t)
	var same_sums := (s.acc_u_lo == t.acc_u_lo and s.acc_u_hi == t.acc_u_hi and s.acc_u_w == t.acc_u_w
		and s.acc_v_lo == t.acc_v_lo and s.acc_v_hi == t.acc_v_hi and s.acc_v_w == t.acc_v_w
		and s.cell_amount_all == t.cell_amount_all and s.cell_amount_liquid == t.cell_amount_liquid
		and s.cell_mass_lo == t.cell_mass_lo and s.cell_mass_hi == t.cell_mass_hi
		and s.cell_energy_lo == t.cell_energy_lo and s.cell_energy_hi == t.cell_energy_hi
		and s.cell_visc_lo == t.cell_visc_lo and s.cell_visc_hi == t.cell_visc_hi and s.cell_visc_w == t.cell_visc_w
		and s.u == t.u and s.v == t.v and s.fill_liquid == t.fill_liquid and s.fill_all == t.fill_all
		and s.mass == t.mass and s.rho == t.rho and s.inv_rho == t.inv_rho and s.type == t.type)
	var got: Array[int] = [weight_before, all_before, face_before,
		L.sum_of(s.acc_u_w), s.cell_amount_all[9], s.cell_energy_lo[9], s.acc_u_lo[11], s.acc_u_lo[12], s.u[11], s.u[12]]
	LiqAdvect.run(s)
	got.append_array(_words(s, bubble))
	got.append_array(_words(s, water))
	LiqClear.run(s)
	LiqSurface.run(s)
	got.append_array([s.escaped_amount[86], s.escaped_energy_lo[86], s.changed[s.flag]])
	var g := L.typed_state(4, 4)
	g.type[5] = FLUID
	g.u.fill(20_000)
	g.u_old.fill(20_000)
	var live := L.add(g, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	var dead := L.add(g, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, 0, 0)
	LiqG2p.run(g)
	got.append_array(_words(g, live))
	got.append_array(_words(g, dead))
	var expected: Array[int] = [131_072, 262_143, 42_598_400,
		65_536, 131_071, 777, 9_830_400, 9_830_400, 300, 300,
		POS_ONE + HALF, 2 * POS_ONE + HALF, 1000, -2000, 0, 0,
		98_329, 164_146, 300, 3676, 0, 4,
		131_072, 12_345, 0,
		POS_ONE + HALF, POS_ONE + HALF, 1000, 0, 0, 0,
		POS_ONE + HALF, POS_ONE + HALF, 0, 0, 0, 0,
	]
	var ok := got == expected and same_sums
	var msg := "expected [the u weight sum, cell 9's amount and face 11's product before the conversion; after it the u weight sum, the amount, the energy, faces 11 and 12's products and velocities; the dead bubble's six words and the water's after stage 14; the escaped amount and energy and the flag after a second stage 15; the live and the dead particle's words after stage 13] = %s with S and T's sums equal; got %s, equal %s" % [
		str(expected), str(got), str(same_sums)]
	return H.result("dead_particle_absent", ok, msg)


static func _test_changed_flag_fixed_point() -> Dictionary:
	## The changed flag (design 6.4; ruling R17 of 2026-11-02): a substep is
	## a pure function of the particles, the pressure p, the obstacle mask,
	## the substance table and the spigot state, so the flag is set exactly
	## where those change between substeps, by LiquidState.set_particle
	## when the new word differs from the stored one and by the Jacobi's
	## stores of p, judged over the whole solve (LiqJacobi's header: a
	## solve sets it when it ends on a field other than the one it began
	## with; each solve below is of one sweep, whose store is compared
	## with the value it read); the scratch arrays (faces, accumulators,
	## fills, types, div, p_next) are recomputed every substep and never
	## set it. (a) On a 4x4 state with
	## one particle: set_particle of the stored value (vel_x 0 over 0)
	## leaves changed[flag] 0; of 5 sets it; a store into u, into fill_all
	## and into p_next by hand sets nothing. (b) The Jacobi: a typed 4x4
	## state, cell (1, 1) = 5 FLUID with inv_rho 65_536 (water) and div
	## 100, p all 0: one sweep gathers the right (2, 1) and lower (1, 2)
	## AIR neighbours at the cell's own weight 65_536 each (the left and
	## upper neighbours are the wall ring, skipped), Σw = 131_072, Σwp =
	## 0, p_new = div_oriented(0 - 100 * 65_536, 131_072) = -6_553_600 /
	## 131_072 = -50, which differs from 0 by more than P_SETTLE_Q, so p[5]
	## = -50 and the flag is set; a second sweep from the cleared flag
	## reads p_new = -50 = p and keeps it, the flag staying clear (the
	## fixed point of 6.3); a stale pressure 7 on the AIR cell (2, 1) = 6
	## is written 0 by the next sweep, which sets the flag (p is state and
	## in the hash, so the write counts). (c) The driver: a 4x4 twin
	## solver with the wall ring and no particle, changed[0] set by hand
	## before the first substep: after run_substeps(0, 1) the substep ran
	## (1 run, 0 skipped), LiqClear cleared changed[0], the flag the
	## substep writes, at its start, no stage set it, and the driver
	## flipped flag to 1, so the verdict, changed[1 - flag] = changed[0],
	## is 0 (and changed[1] untouched at 0); the next run_substeps(1, 1)
	## is skipped (1 run, 1 skipped). With one water particle of
	## SPAWN_AMOUNT_Q at the centre of cell (1, 1), (98_304, 98_304), at
	## rest: the cell is TYPE_AIR (fill_all 131_072 < FLUID_FILL_Q), stage
	## 14 adds the gravity quantum, vel_y 3276, and steps 3276 / 12 = 273
	## to y 98_577, both stored through set_particle, so the verdict is 1
	## and the next run_substeps(1, 1) runs (2 run, 0 skipped). Break: set
	## the flag in LiquidState.store ((a)'s scratch stores set it and no
	## pool could sleep), drop the Jacobi's test-and-set ((b)'s first
	## sweep leaves 0), clear the next flag instead of the current in
	## LiqClear ((c)'s stale changed[0] stays 1 and reads as the
	## verdict), or skip a substep after a set verdict ((c)'s second call
	## on the falling particle).
	var s := L.state(4, 4)
	var i := L.add(s, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	s.set_particle(i, W_VEL_X, 0)
	var same := s.changed[s.flag]
	s.set_particle(i, W_VEL_X, 5)
	var differs := s.changed[s.flag]
	s.changed[s.flag] = 0
	LiquidState.store(s.u, 3, 999)
	s.fill_all[5] = 7
	LiquidState.store(s.p_next, 5, 3)
	var scratch := s.changed[s.flag]
	var j := L.typed_state(4, 4)
	j.type[5] = FLUID
	j.inv_rho[5] = 65_536
	j.div[5] = 100
	LiqJacobi.run(j, 1)
	var first: Array[int] = [j.p[5], j.changed[j.flag]]
	j.changed[j.flag] = 0
	LiqJacobi.run(j, 1)
	var second: Array[int] = [j.p[5], j.changed[j.flag]]
	j.p[6] = 7
	j.changed[j.flag] = 0
	LiqJacobi.run(j, 1)
	var stale: Array[int] = [j.p[6], j.changed[j.flag]]
	var empty := _solver(1)
	empty.state.changed[0] = 1
	empty.run_substeps(0, 1)
	var after_first: Array[int] = [empty.substeps_run(), empty.substeps_skipped(), empty.state.flag,
		empty.state.changed[0], empty.state.changed[1]]
	empty.run_substeps(1, 1)
	var after_second := _counts(empty)
	var falling := _solver(1)
	var p := L.add(falling.state, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	falling.run_substeps(0, 1)
	var fall_first: Array[int] = [falling.state.flag, falling.state.changed[1 - falling.state.flag]]
	fall_first.append_array(_words(falling.state, p))
	falling.run_substeps(1, 1)
	var fall_second := _counts(falling)
	var got: Array[int] = [same, differs, scratch]
	got.append_array(first)
	got.append_array(second)
	got.append_array(stale)
	got.append_array(after_first)
	got.append_array(after_second)
	got.append_array(fall_first)
	got.append_array(fall_second)
	var expected: Array[int] = [0, 1, 0,
		-50, 1, -50, 0, 0, 1,
		1, 0, 1, 0, 0, 1, 1,
		1, 1, POS_ONE + HALF, 98_577, 0, 3276, 0, 0, 2, 0]
	var ok := got == expected
	var msg := "expected [set_particle same, different, scratch stores; the Jacobi's p and flag after the first sweep, the second, the stale AIR cell; the empty driver's run, skipped, flag, changed[0], changed[1] after one substep and its counts after a second call; the falling particle's flag, verdict and six words after one substep and the counts after a second call] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("changed_flag_fixed_point", ok, msg)


static func _test_driver_skip_exact() -> Dictionary:
	## The exact skip (design 6.4, exact P5): a substep whose flag stays
	## clear mapped the state to itself, so the driver skips the following
	## substeps until something wakes it, and the skip changes no hash. (a)
	## Two 4x4 twin solvers with the wall ring and no particle, the skip on
	## and off (the test switch skip_enabled), run_substeps(0, 12) each:
	## the first substep runs on both (a fresh solver is awake); it stores
	## nothing, so the skip-on solver skips the rest of the call (1 run, 11
	## skipped), the skip-off one runs all 12 (12 run, 0 skipped), and the
	## two state hashes are equal (the brief's case). (b) The same with one
	## water particle of SPAWN_AMOUNT_Q resting on the floor of cell (1, 2)
	## = 9, at (98_304, 3 * POS_ONE - 1 = 196_607) with velocity 0: its
	## cell is TYPE_AIR (fill_all 131_072) over the ring, so the floor
	## carries it (ruling R25 of 2026-11-09): stage 13 blends it over a
	## zero field (0 stays 0) and stage 14 adds no gravity, so every word
	## is stored as it was read, the flag stays clear, and the particle is
	## a fixed point of the substep without being in a FLUID cell (before
	## R25 it took the gravity quantum each substep, stepped 273 into the
	## ring, was blocked and clamped back to 196_607 with vel_y and carry_y
	## 0, the same words by another road). Both solvers hold
	## (98_304, 196_607, 0, 0, 0, 0) after 12 substeps with equal hashes,
	## 1 run and 11 skipped against 12 and 0; the hash differs from (a)'s,
	## so the particle is in it (the hash covers the buffer the skip
	## preserved). Break: skip without the flag's verdict (a moving state
	## would freeze, which changed_flag_fixed_point's falling particle
	## shows), count one skipped substep per call instead of the rest of
	## the call (1 skipped), or fold the particle buffer from a stale live.
	var a := _solver(1)
	var b := _solver(1)
	b.skip_enabled = false
	a.run_substeps(0, SUBSTEPS)
	b.run_substeps(0, SUBSTEPS)
	var c := _solver(1)
	var d := _solver(1)
	d.skip_enabled = false
	var pc := L.add(c.state, POS_ONE + HALF, 3 * POS_ONE - 1, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	var pd := L.add(d.state, POS_ONE + HALF, 3 * POS_ONE - 1, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	c.run_substeps(0, SUBSTEPS)
	d.run_substeps(0, SUBSTEPS)
	var got: Array[int] = []
	got.append_array(_counts(a))
	got.append_array(_counts(b))
	got.append_array(_counts(c))
	got.append_array(_counts(d))
	got.append_array(_words(c.state, pc))
	got.append_array(_words(d.state, pd))
	var expected: Array[int] = [1, 11, 12, 0, 1, 11, 12, 0,
		POS_ONE + HALF, 196_607, 0, 0, 0, 0,
		POS_ONE + HALF, 196_607, 0, 0, 0, 0]
	var hashes_equal := a.state_hash() == b.state_hash() and c.state_hash() == d.state_hash()
	var particle_hashed := c.state_hash() != a.state_hash()
	var ok := got == expected and hashes_equal and particle_hashed
	var msg := "expected [the counts of (a) skip on, skip off, (b) skip on, skip off; the floor particle's six words on both] = %s with equal hashes within (a) and (b) and (b)'s hash different from (a)'s; got %s, equal %s, different %s" % [
		str(expected), str(got), str(hashes_equal), str(particle_hashed)]
	return H.result("driver_skip_exact", ok, msg)


static func _test_driver_wakes_on_mask() -> Dictionary:
	## The wake on a mask change (design 6.4, 6.8): set_obstacles copies
	## the mask and wakes the solver when any cell changed, so the next
	## substep runs whatever the last verdict was; the same mask again
	## wakes nothing. A 4x4 twin solver with the wall ring and no particle:
	## run_substeps(0, 1) runs (1 run, 0 skipped) and leaves the flag
	## clear; run_substeps(1, 1) is skipped (1, 1); set_obstacles with the
	## ring again, then run_substeps(2, 1): skipped (1, 2); set_obstacles
	## with the ring plus cell (1, 1) = 5, then run_substeps(3, 1): runs
	## (2, 2) and obstacle[5] reads 1; the new state being a fixed point
	## too (no particle), the flag is clear again, so run_substeps(4, 1)
	## is skipped (2, 3): the substep that ran consumed the wake. Break:
	## wake on every set_obstacles call (the third step reads (2, 1)),
	## never wake (the fourth reads (1, 3)), or keep the wake after the
	## substep (the fifth reads (3, 2)).
	var solver := _solver(1)
	var ring := L.state(4, 4).obstacle
	var got: Array[int] = []
	solver.run_substeps(0, 1)
	got.append_array(_counts(solver))
	solver.run_substeps(1, 1)
	got.append_array(_counts(solver))
	solver.set_obstacles(ring)
	solver.run_substeps(2, 1)
	got.append_array(_counts(solver))
	var changed_mask := ring.duplicate()
	changed_mask[5] = 1
	solver.set_obstacles(changed_mask)
	solver.run_substeps(3, 1)
	got.append_array(_counts(solver))
	got.append(solver.state.obstacle[5])
	solver.run_substeps(4, 1)
	got.append_array(_counts(solver))
	var expected: Array[int] = [1, 0, 1, 1, 1, 2, 2, 2, 1, 2, 3]
	var ok := got == expected
	var msg := "expected [run, skipped after the first substep; after the second; after the same mask and a third; after the changed mask and a fourth, then obstacle[5]; after a fifth] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("driver_wakes_on_mask", ok, msg)


static func _settle_scene(s: LiquidState) -> void:
	## The scene of driver_runs_settle_after_advect on a 9x6 state (cells
	## y * 9 + x) whose mask is the ring and the columns 2 and 5 in rows 1
	## to 4, three rooms that share no pair:
	##   - column 1: a water eighth (index 0) at (1.5 cells, 196_108), 500
	##     quanta above the floor of cell (1, 2), falling at vel_y 10_000,
	##     over the empty cell (1, 3) and seven water eighths in (1, 4) =
	##     37;
	##   - columns 3 and 4: nine water eighths in (3, 4) = 39, an eighth
	##     over a cell, beside five in (4, 4) = 40, on the floor;
	##   - columns 6 and 7, row 1 under the ring: two steam particles of
	##     three quarters of a cell, 786_432 each, in (6, 1) = 15, half a
	##     cell over, beside the empty (7, 1) = 16.
	for y in range(1, 5):
		s.obstacle[y * 9 + 2] = 1
		s.obstacle[y * 9 + 5] = 1
	L.add(s, POS_ONE + HALF, 3 * POS_ONE - 500, 0, 10_000, H.WATER, LIQUID, SPAWN, 0)
	var seven: Array[int] = []
	var nine: Array[int] = []
	var five: Array[int] = []
	for k in range(9):
		nine.append(SPAWN)
		if k < 7:
			seven.append(SPAWN)
		if k < 5:
			five.append(SPAWN)
	L.lay(s, 37, H.WATER, LIQUID, seven)
	L.lay(s, 39, H.WATER, LIQUID, nine)
	L.lay(s, 40, H.WATER, LIQUID, five)
	L.lay(s, 15, H.STEAM, GAS, [786_432, 786_432])


static func _substep_by_hand(s: LiquidState, settle_at: int) -> void:
	## One substep's stages in the driver's order with the spigot off
	## (LiquidTwinSolver._run_substep), written out, with the settle
	## stage where settle_at says: 0 nowhere, 1 before stage 14, 2
	## between stage 14 and stage 15 (the design's place, S1), 3 after
	## stage 15. The flag is not flipped: the verdict is changed[flag].
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)
	LiqMass.run(s)
	LiqDensity.run(s)
	LiqWallZero.run(s)
	LiqSaveVel.run(s)
	LiqGravity.run(s)
	LiqDivergence.run(s)
	LiqJacobi.run(s, LiquidConstants.JACOBI_ITERATIONS)
	LiqGradient.run(s)
	LiqExtrapolate.run(s)
	LiqViscosity.run(s)
	LiqWallZero.run(s)
	LiqG2p.run(s)
	LiqBuoyancy.run(s)
	if settle_at == 1:
		LiqSettle.run(s)
	LiqAdvect.run(s)
	if settle_at == 2:
		LiqSettle.run(s)
	LiqSurface.run(s)
	if settle_at == 3:
		LiqSettle.run(s)


static func _after(s: LiquidState, verdict: int) -> Array:
	## What a substep left of the state: the particle buffer's live
	## words, p, the escaped amounts and the verdict.
	return [s.particles.slice(0, s.live * LiquidConstants.PARTICLE_WORDS), s.p.duplicate(), s.escaped_amount.duplicate(), verdict]


static func _test_driver_runs_settle_after_advect() -> Dictionary:
	## Where the settle stage runs (settling design 2026-11-23, 6.1's S1):
	## stage 14b, after stage 14 (advection) and before stage 15 (the
	## free-surface conversion), in every substep that runs. One
	## run_substeps(0, 1) of a twin over the scene of _settle_scene
	## leaves the particle words, p, the escaped amounts and the verdict
	## that the stages sequenced by hand leave with LiqSettle.run between
	## LiqAdvect and LiqSurface (_substep_by_hand at 2), and not what they
	## leave with the stage nowhere, before stage 14 or after stage 15.
	## What the place decides, by hand:
	##   - After advection. The falling eighth is in the AIR cell (1, 2)
	##     over an empty cell: in free flight, so stage 14 adds the
	##     gravity quantum, 10_000 + 3276 = 13_276, and steps 13_276 / 12
	##     = 1106 (carry 4) to y = 196_108 + 1106 = 197_214, in cell (1,
	##     3). There the stage meets it, in the pair of (1, 3) and (1, 4)
	##     (the flat law of amendment 3; phase 3): the cell below is
	##     FLUID, so it is not in flight; 13_276 is under QUIET_SPEED_Q, a
	##     quiet pair, and the guard is open, so its single transfer reads
	##     gravity (S27): the compression interval is [131_072 - FRAC_ONE,
	##     FRAC_ONE - 917_504] = [-917_504, 131_072] and t_g = (2 *
	##     FRAC_ONE + 2 * 131_072 - 2 * 917_504) / 4 = 131_072, the whole
	##     eighth, which fits the seven eighths exactly (917_504 + 131_072
	##     = FRAC_ONE); the particle is within the target and crosses
	##     whole (S28) to its mirror across the face y = 4 * 65_536, 2 *
	##     262_144 - 1 - 197_214 = 327_073, in cell 37, its vel_y and
	##     carry_y zeroed (S9). Run before stage 14 the stage finds it in
	##     (1, 2) over an empty cell, in flight and out, and it ends the
	##     substep in (1, 3) at vel_y 13_276.
	##   - The pool part is the same wherever the stage runs: the cell an
	##     eighth over (phase 1) passes two eighths to its neighbour in
	##     one transfer, S13's optimum: the level, (9 - 5) / 2 eighths =
	##     262_144, inside the compression interval of one to three
	##     eighths; two particles are within it and cross whole: seven
	##     particles each. With the stage nowhere they stay nine and
	##     five.
	##   - Before stage 15. The pair of (6, 1) and (7, 1) (phase 0) holds
	##     gas alone (C11: its gas takes part and the pair runs as a loud
	##     one, so the transfer reads the compression point alone). The
	##     fills are 1_572_864 and 0: A = 524_288 over a cell and B =
	##     -FRAC_ONE, so every t from 524_288 to FRAC_ONE leaves no cell
	##     over, and with no gravity read t is the end of that interval
	##     nearest 0, 524_288: what relieves the cell half over and no
	##     more (the tree's law moved a whole particle, 786_432, past
	##     it). The delivery (S28): the first steam particle, 786_432,
	##     would pass 524_288, so it is the stopper and none crosses
	##     whole; (7, 1) holds no receiver for a share; so it is a
	##     crossing with change: the stopper crosses and gives its amount
	##     less the target, 786_432 - 524_288 = 262_144, to the other
	##     steam particle of its cell, which then holds 786_432 + 262_144
	##     = FRAC_ONE, exactly SHARE_CEIL_Q (allowed: the test is "more
	##     than"). Steam's viscosity in the fixture's table is 0 (none is
	##     authored), v = max(1, 0) = 1, not above SHARE_PACE_Q =
	##     157_286, so S12 does not pace the share, and 524_288 is above
	##     the dead band and SIZE_MIN_Q. The particle arrives in
	##     (7, 1) holding 524_288. The vertical pairs of the two cells
	##     with the empty cells under them (phase 3) plan nothing: no
	##     cell is over (A = 0 and A = -524_288) and 0 is in the
	##     interval. Stage 15 then reads this substep's stage 3 fills:
	##     (7, 1) lies under the ring with fill_all 0, under
	##     FLUID_FILL_Q, thin gas under an overhang (R21), so the particle
	##     that arrived converts: escaped_amount of cell 16's steam is
	##     524_288 and one steam particle is left alive, holding
	##     FRAC_ONE; it is in a packed pocket (fill_all 1_572_864) and
	##     stays. Run after stage 15 the stage moves the particle when
	##     the conversion has passed, and both are alive at the
	##     substep's end.
	## Break: leave the stage out of the substep, or run it before
	## advection or after the conversion; or move the gas by a whole
	## particle past the compression point (786_432 escapes and the one
	## alive holds 786_432), or pace the steam's share (the change is
	## then refused and nothing escapes).
	var solver := LiquidTwinSolver.new()
	solver.setup(9, 6, L.props(), 1)
	var mask := L.state(9, 6)
	_settle_scene(mask)
	solver.set_obstacles(mask.obstacle)
	_settle_scene(solver.state)
	solver.run_substeps(0, 1)
	var d := solver.state
	var driven := _after(d, d.changed[1 - d.flag])
	var by_hand: Array = []
	for settle_at in range(4):
		var s := L.state(9, 6)
		_settle_scene(s)
		_substep_by_hand(s, settle_at)
		by_hand.append(_after(s, s.changed[s.flag]))
	var equal: Array[bool] = []
	for settle_at in range(4):
		equal.append(driven == by_hand[settle_at])
	var counts: Array[int] = [0, 0]
	var gas_alive := 0
	var gas_held := 0
	for i in range(d.live):
		if d.particle(i, W_AMOUNT) == 0:
			continue
		var c := d.cell_of_particle(i)
		if c == 39:
			counts[0] += 1
		elif c == 40:
			counts[1] += 1
		if d.particle(i, W_KIND) == GAS:
			gas_alive += 1
			gas_held += d.particle(i, W_AMOUNT)
	var got: Array[int] = [solver.substeps_run(), d.cell_of_particle(0), d.particle(0, LiquidConstants.W_POS_Y), d.particle(0, W_VEL_Y),
		d.particle(0, LiquidConstants.W_CARRY_Y), counts[0], counts[1], gas_alive, d.escaped_amount[16 * d.sub_cap + H.STEAM], gas_held]
	var expected: Array[int] = [1, 37, 327_073, 0, 0, 7, 7, 1, 524_288, FixedMath.FRAC_ONE]
	var expected_equal: Array[bool] = [false, false, true, false]
	var ok := got == expected and equal == expected_equal
	var msg := "expected the driver's substep equal to the stages by hand with the settle stage [nowhere, before stage 14, between 14 and 15, after 15] %s, and [substeps run, the falling eighth's cell, pos_y, vel_y and carry_y, the live particles of cells 39 and 40, the steam alive, the steam escaped from cell 16, the amount the steam alive holds] = %s; got %s and %s" % [
		str(expected_equal), str(expected), str(equal), str(got)]
	return H.result("driver_runs_settle_after_advect", ok, msg)


static func _test_spigot_schedule_one_cell_per_tick() -> Dictionary:
	## The spigot's schedule (design 6.7; exact R1, R2, R4): per substep
	## total = rate_q + carry, amount = total / SUBSTEPS_PER_TICK, carry =
	## total % SUBSTEPS_PER_TICK, spawned as amount / SPAWN_AMOUNT_Q
	## particles of SPAWN_AMOUNT_Q plus one of the remainder, each of the
	## spigot's substance at KIND_LIQUID with the energy
	## CellWorld.ambient_energy_of gives its amount, ported onto the
	## substance table; spigot_amount and spigot_energy accumulate over the
	## tick. A 4x4 twin solver with the wall ring, the spigot on at rate_q
	## = FRAC_ONE = 1_048_576 aimed (0, 65_536) at (2 * POS_ONE, 2 *
	## POS_ONE), cell (2, 2), applied at tick 0 and run 12 substeps:
	## 1_048_576 / 12 = 87_381.33, so substep 0 spawns 87_381 with carry
	## 1_048_576 - 12 * 87_381 = 4, substep 1 (total 1_048_580) 87_381
	## with carry 8, substep 2 (total 1_048_584 = 12 * 87_382) 87_382 with
	## carry 0, and the three repeat four times: 12 particles of 87_381,
	## 87_381, 87_382, ..., each under SPAWN_AMOUNT_Q so one per substep,
	## summing to 4 * 262_144 = 1_048_576 = spigot_amount, the carry 0 at
	## the end. The energy of water (density_q and heat_capacity_q both
	## 2^20): fine(a) = (a * 2^20 * 2^20) >> 30 = a * 2^10, so
	## fine(FRAC_ONE) = 2^30; cap_full = (2^20 * 2^20) >> 20 = 2^20;
	## e_full = (2^20 * T_AMBIENT_Q) >> 22 = T_AMBIENT_Q / 4 = 293 *
	## 65_536 / 4 = 4_800_512 (the cell world's full cell of water);
	## e(87_381) = 4_800_512 * (87_381 * 2^10) / 2^30 = 4_800_512 * 87_381
	## / 2^20 = 419_473_539_072 / 1_048_576 = 400_041 (400_041.14);
	## e(87_382) = 419_478_339_584 / 1_048_576 = 400_045 (400_045.72);
	## each equals CellWorld.ambient_energy_of(amount, WATER, props), and
	## spigot_energy = 4 * (400_041 + 400_041 + 400_045) = 4_800_508, four
	## quanta under the full cell's 4_800_512 (the floors, R1). Every
	## particle is WATER, KIND_LIQUID, with solutes 0; live is 12. The
	## wiring of the hash's inputs: a fresh 4x5 solver (a row taller, so
	## that the open cell (2, 3) lies under the nozzle cell and the particle
	## is in free flight: on the 4x4 the ring lies under it and, since
	## ruling R25, the floor would carry the particle, stage 13 blending it
	## over a zero field to 19 / 20 of its velocity and stage 14 adding no
	## gravity) applied at tick 3 and
	## run for the one substep 5 spawns a particle whose spread f =
	## (hash32(run_seed 1, 3, 5, 0) % (2 * SPIGOT_SPREAD_Q + 1)) -
	## SPIGOT_SPREAD_Q gives vel_x = div_oriented(-65_536 * f, FRAC_ONE),
	## under 6554 in magnitude, which stage 14 leaves (its cell (2, 2) is
	## TYPE_AIR at a fill of 87_381 over open air, so stage 13 skips it,
	## and a step of at most 546 stays in the column); stage 14's gravity
	## puts vel_y at
	## 65_536 + 3276 = 68_812, the step 68_812 / 12 = 5734 (5734.33) with
	## carry 4, so y = 131_072 + 5734 = 136_806 and x = 131_072 +
	## div_oriented(vel_x, 12) with carry_x the remainder: the spigot runs
	## before stage 1, so the particle moves in the substep it is born,
	## and spigot_amount reads 87_381 after it. Break: floor the carry
	## away (12 * 87_381 = 1_048_572 per tick, 4 short), spawn one
	## SPAWN_AMOUNT_Q particle per substep (12 * 131_072 = 1_572_864),
	## take the energy of a full particle for every spawn, hash with the
	## tick and the substep swapped (the wiring particle's vel_x reads
	## another f), or run the spigot after stage 14 (y reads 131_072).
	var props := L.props()
	var world := CellWorld.new(4, 4)
	var no_spawns: Array[Dictionary] = []
	var solver := _solver(1)
	solver.apply(LiquidEdits.new(), no_spawns, _event(true, 0, POS_ONE, FRAC_ONE), 0)
	solver.run_substeps(0, SUBSTEPS)
	var s := solver.state
	var amounts: Array[int] = []
	var energies: Array[int] = []
	var cpu_energies: Array[int] = []
	var identity_ok := true
	for i in range(s.live):
		var amount := s.particle(i, W_AMOUNT)
		amounts.append(amount)
		energies.append(s.particle(i, W_ENERGY))
		cpu_energies.append(world.ambient_energy_of(amount, H.WATER, props))
		identity_ok = (identity_ok and s.particle(i, W_SUBSTANCE) == H.WATER and s.particle(i, W_KIND) == LIQUID
			and s.particle(i, LiquidConstants.W_SOLUTE_A) == 0 and s.particle(i, LiquidConstants.W_SOLUTE_AMT_A) == 0
			and s.particle(i, LiquidConstants.W_SOLUTE_B) == 0 and s.particle(i, LiquidConstants.W_SOLUTE_AMT_B) == 0)
	var carry: int = s.spigot["carry"]
	var totals: Array[int] = [s.live, s.spigot_amount, s.spigot_energy, carry]
	var expected_amounts: Array[int] = [87_381, 87_381, 87_382, 87_381, 87_381, 87_382,
		87_381, 87_381, 87_382, 87_381, 87_381, 87_382]
	var expected_energies: Array[int] = [400_041, 400_041, 400_045, 400_041, 400_041, 400_045,
		400_041, 400_041, 400_045, 400_041, 400_041, 400_045]
	var expected_totals: Array[int] = [12, 1_048_576, 4_800_508, 0]
	var wiring := _solver(1, 5)
	wiring.apply(LiquidEdits.new(), no_spawns, _event(true, 0, POS_ONE, FRAC_ONE), 3)
	wiring.run_substeps(5, 1)
	var f := _spread(1, 3, 5, 0)
	var vx := LiquidMath.div_oriented_i64(-POS_ONE * f, FRAC_ONE)
	var step_x := LiquidMath.div_oriented_i64(vx, SUBSTEPS)
	var wiring_got: Array[int] = [wiring.state.live, wiring.state.spigot_amount]
	if wiring.state.live == 1:
		wiring_got.append_array(_words(wiring.state, 0))
	var wiring_expected: Array[int] = [1, 87_381, NOZZLE + step_x, 136_806, vx, 68_812, vx - step_x * SUBSTEPS, 4]
	var ok := (amounts == expected_amounts and energies == expected_energies and energies == cpu_energies
		and totals == expected_totals and identity_ok and wiring_got == wiring_expected and absi(vx) <= 6553)
	var msg := "expected the amounts %s, the energies %s (equal to CellWorld.ambient_energy_of), [live, spigot_amount, spigot_energy, carry] = %s, every particle WATER, KIND_LIQUID with solutes 0, and the wiring run's [live, spigot_amount, six words] = %s; got %s, %s (CPU %s), %s, identity %s, wiring %s" % [
		str(expected_amounts), str(expected_energies), str(expected_totals), str(wiring_expected),
		str(amounts), str(energies), str(cpu_energies), str(totals), str(identity_ok), str(wiring_got)]
	return H.result("spigot_schedule_one_cell_per_tick", ok, msg)


static func _test_spigot_spread_perpendicular() -> Dictionary:
	## The spread (design 6.7, P2; the builder's SPIGOT_SPREAD_Q = 104_858
	## of LiquidConstants): the k-th particle of a substep takes the aim
	## velocity plus the perpendicular (-vel_y_q, vel_x_q) scaled by f /
	## FRAC_ONE per axis by orientation, f = (hash32(run_seed, tick,
	## substep, k) % (2 * SPIGOT_SPREAD_Q + 1)) - SPIGOT_SPREAD_Q, in
	## [-104_858, 104_858], then design 4's cap on each axis. LiqSpigot.run
	## alone on a 4x4 state, tick 7, run_seed 42, aimed (0, 65_536) at
	## rate_q = 4 * FRAC_ONE = 4_194_304, 12 substeps: 4_194_304 / 12 =
	## 349_525.33, so the substeps spawn 349_525 (carry 4), 349_525 (carry
	## 8), 349_526 (carry 0) in turn, each two full particles of 131_072
	## and a remainder of 87_381 or 87_382 at k = 0, 1, 2: 36 particles at
	## (131_072, 131_072), WATER, KIND_LIQUID, 4_194_304 in all. The
	## perpendicular of (0, 65_536) is (-65_536, 0), so vel_y = 65_536 + 0
	## for every particle and vel_x = div_oriented(-65_536 * f_k, 2^20) =
	## mul_div_oriented(-65_536, f_k, 2^20), within +-6553 (65_536 *
	## 104_858 / 2^20 = 6553.6, floored), each equal to the formula at its
	## own (substep, k); the hash spreads both ways (among the 36 some
	## vel_x is negative and some positive, pinned by replay). The cap: a
	## second state aimed (655_360, 655_360) at rate FRAC_ONE, one
	## particle per substep: the perpendicular (-655_360, 655_360) puts
	## vel_y = 655_360 + div_oriented(655_360 * f, 2^20) over the cap for f
	## > 0 and vel_x = 655_360 + div_oriented(-655_360 * f, 2^20) over it
	## for f < 0, and each axis reads clampi(the sum, -655_360, 655_360);
	## both signs of f occur among the 12 (pinned by replay), so both
	## clamps fire. Break: scale by f / SPIGOT_SPREAD_Q (vel_x up to
	## 65_536), rotate the aim the other way ((vel_y, -vel_x): every
	## vel_x's sign flips), hash k from 1 or reuse k = 0 for a substep's
	## particles (the second and third read the first's f), or drop the
	## cap.
	var s := L.state(4, 4)
	_arm(s, 0, POS_ONE, 4 * FRAC_ONE)
	for substep in range(SUBSTEPS):
		LiqSpigot.run(s, 7, substep, 42)
	var each_ok := true
	var negatives := 0
	var positives := 0
	var max_abs := 0
	var amounts: Array[int] = []
	for i in range(s.live):
		var f := _spread(42, 7, i / 3, i % 3)
		var vx := s.particle(i, W_VEL_X)
		each_ok = (each_ok and vx == LiquidMath.mul_div_oriented(-POS_ONE, f, FRAC_ONE)
			and s.particle(i, W_VEL_Y) == POS_ONE
			and s.particle(i, LiquidConstants.W_POS_X) == NOZZLE and s.particle(i, LiquidConstants.W_POS_Y) == NOZZLE
			and s.particle(i, W_SUBSTANCE) == H.WATER and s.particle(i, W_KIND) == LIQUID)
		max_abs = maxi(max_abs, absi(vx))
		if vx < 0:
			negatives += 1
		elif vx > 0:
			positives += 1
		amounts.append(s.particle(i, W_AMOUNT))
	var expected_amounts: Array[int] = []
	for _round in range(4):
		expected_amounts.append_array([SPAWN, SPAWN, 87_381, SPAWN, SPAWN, 87_381, SPAWN, SPAWN, 87_382])
	var carry: int = s.spigot["carry"]
	var totals: Array[int] = [s.live, s.spigot_amount, carry]
	var t := L.state(4, 4)
	_arm(t, CAP, CAP, FRAC_ONE)
	for substep in range(SUBSTEPS):
		LiqSpigot.run(t, 7, substep, 42)
	var cap_ok := t.live == SUBSTEPS
	var f_positive := 0
	var f_negative := 0
	for i in range(t.live):
		var f := _spread(42, 7, i, 0)
		if f > 0:
			f_positive += 1
		elif f < 0:
			f_negative += 1
		var ex := clampi(CAP + LiquidMath.div_oriented_i64(-CAP * f, FRAC_ONE), -CAP, CAP)
		var ey := clampi(CAP + LiquidMath.div_oriented_i64(CAP * f, FRAC_ONE), -CAP, CAP)
		cap_ok = cap_ok and t.particle(i, W_VEL_X) == ex and t.particle(i, W_VEL_Y) == ey
	var ok := (each_ok and amounts == expected_amounts and totals == [36, 4 * FRAC_ONE, 0]
		and max_abs <= 6553 and negatives > 0 and positives > 0
		and cap_ok and f_positive > 0 and f_negative > 0)
	var msg := "expected every vel_x the hash's mul_div_oriented(-65_536, f, 2^20) with vel_y 65_536 at the nozzle, the amounts %s, [live, spigot_amount, carry] = [36, 4_194_304, 0], |vel_x| at most 6553 with both signs present, and the capped aim's velocities clamped on both axes with both signs of f present; got each %s, amounts %s, totals %s, max |vel_x| %d, negatives %d, positives %d, cap %s (f > 0: %d, f < 0: %d)" % [
		str(expected_amounts), str(each_ok), str(amounts), str(totals), max_abs, negatives, positives, str(cap_ok), f_positive, f_negative]
	return H.result("spigot_spread_perpendicular", ok, msg)


static func _test_spigot_off_spawns_nothing() -> Dictionary:
	## An off spigot (design 6.7, 6.4): the stage spawns nothing and leaves
	## the carry; an apply carrying only an off spigot wakes nothing. (a)
	## LiqSpigot.run on a 4x4 state whose spigot has rate_q FRAC_ONE and a
	## carry of 5 but on false: live 0, carry 5, spigot_amount and
	## spigot_energy 0. (b) A 4x4 twin solver with the wall ring,
	## apply(no edits, no spawns, the spigot off at rate FRAC_ONE, tick 0),
	## run_substeps(0, 12): the first substep runs (a fresh solver is
	## awake) and spawns nothing, the other 11 are skipped (1 run, 11
	## skipped), live 0, the sums 0; a second apply with the spigot off
	## then run_substeps(0, 12) skips all 12 (1 run, 23 skipped): the off
	## spigot does not wake the solver, where an on spigot does: (c) the
	## same apply with on true, then run_substeps(0, 1): the substep runs
	## (2 run, 23 skipped) and spawns 87_381. Break: spawn while off ((a)
	## reads live 1), reset the carry when off ((a) reads 0), or wake on
	## any apply ((b)'s second call runs its first substep: (2, 22)).
	var s := L.state(4, 4)
	_arm(s, 0, POS_ONE, FRAC_ONE)
	s.spigot["on"] = false
	s.spigot["carry"] = 5
	LiqSpigot.run(s, 0, 0, 1)
	var carry: int = s.spigot["carry"]
	var got: Array[int] = [s.live, carry, s.spigot_amount, s.spigot_energy]
	var no_spawns: Array[Dictionary] = []
	var solver := _solver(1)
	solver.apply(LiquidEdits.new(), no_spawns, _event(false, 0, POS_ONE, FRAC_ONE), 0)
	solver.run_substeps(0, SUBSTEPS)
	got.append_array(_counts(solver))
	got.append_array([solver.state.live, solver.state.spigot_amount, solver.state.spigot_energy])
	solver.apply(LiquidEdits.new(), no_spawns, _event(false, 0, POS_ONE, FRAC_ONE), 1)
	solver.run_substeps(0, SUBSTEPS)
	got.append_array(_counts(solver))
	solver.apply(LiquidEdits.new(), no_spawns, _event(true, 0, POS_ONE, FRAC_ONE), 2)
	solver.run_substeps(0, 1)
	got.append_array(_counts(solver))
	got.append_array([solver.state.live, solver.state.spigot_amount])
	var expected: Array[int] = [0, 5, 0, 0, 1, 11, 0, 0, 0, 1, 23, 2, 23, 1, 87_381]
	var ok := got == expected
	var msg := "expected [(a) live, carry, spigot_amount, spigot_energy; (b) run, skipped, live, spigot_amount, spigot_energy after the first tick, run and skipped after the second; (c) run and skipped after the on spigot's substep, live, spigot_amount] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("spigot_off_spawns_nothing", ok, msg)
