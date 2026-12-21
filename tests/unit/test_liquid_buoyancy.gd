class_name TestLiquidBuoyancy
extends RefCounted
## Unit tests for stage 13b, the Archimedes law on a gas particle, and
## for the support rule (liquids design 2026-11-02, 6.1 stage 13b and 6.6
## as amended 2026-11-08 and 2026-11-09 after probe 1 and the stage's
## reviews and 2026-11-10 by ruling R61; settling design 2026-11-23, 6.1;
## rulings R20, R22, R23 and R61 of the liquids plan's ledger; plan Task
## 9b, Task 14's fix round 3, and the settling plan's Task 14): every
## live KIND_GAS particle in a TYPE_FLUID cell adds
## div_oriented_i64(GRAVITY_SUBSTEP_Q * (rho_self - rho_amb),
## max(rho_self, rho_amb)) to vel_y, then the cap, with rho_self its
## substance's density_q and rho_amb the density_q of its cell's
## dominant substance (stage 3: the largest amount among its liquid and
## sediment where it holds any, the settling design's amendment 1, S19;
## among its gas where it holds gas alone; the lower id on a tie), so
## that a gas particle of a cell of its own gas gets 0 and no store
## (R23); unless the layer it would move into supports it (R22 on
## the destination's majority, on the fit test since the settling
## design: the term is 0 and nothing is stored when the cell above a
## rising particle is off the grid, an obstacle, or one the particle
## does not fit whose majority is not heavier than it). A liquid or a
## sediment particle takes no term (buoyancy_gas_alone); the support
## rule is still read for every kind, by the mass of stage 3b and by
## carried_below's readers, so its tests hold the predicate for liquid
## tracers too: the layer clause on both sides of the quantum, and, R61,
## a rising particle that is not gas afloat under a cell typed AIR.
## Every expected value is an integer derived by hand in its test's
## comment (exact T1) on a state of a few cells (design 9), stages 1 to
## 3 then the stage, and the range row of the ruling is driven at the
## end the stage reaches (exact T3). The fixture's densities
## (CellTestHelpers): water 1_048_576, steam 629, mercury 14_155_776,
## ids 4, 5 and 8, each SPAWN_AMOUNT_Q = 131_072 per particle unless the
## test says otherwise. The law tests put their mixed cells where no
## support applies, between empty cells; the support test puts them
## against layers and the ring, and the afloat test under AIR cells and
## under FLUID ones.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const FRAC_ONE := FixedMath.FRAC_ONE
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const GRAVITY := LiquidConstants.GRAVITY_SUBSTEP_Q
const CAP := LiquidConstants.VEL_CAP_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const FLUID := LiquidConstants.TYPE_FLUID
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y


static func run_tests() -> Array:
	return [
		_test_buoyancy_quantum(),
		_test_buoyancy_range_bound(),
		_test_buoyancy_gas_alone(),
		_test_buoyancy_gas_in_gas_led_cell_with_liquid_is_pushed(),
		_test_buoyancy_supported_by_layer(),
		_test_buoyancy_afloat_at_surface(),
	]


static func _to_normalise(s: LiquidState) -> void:
	## Stages 1 to 3c: the scratch cleared, the lists, the sums and the
	## fields (dominant, fill_all and type among them) that stage 13b reads.
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)
	LiqMass.run(s)
	LiqDensity.run(s)


static func _centre(x: int, y: int) -> Array[int]:
	## The centre of cell (x, y), [x_q, y_q].
	return [x * POS_ONE + HALF, y * POS_ONE + HALF]


static func _add_n(s: LiquidState, x: int, y: int, n: int, sub: int, kind: int, amount: int, vy: int) -> int:
	## n particles of sub and kind at amount and vel_y vy at the centre of
	## cell (x, y), vel_x 0; returns the first one's index.
	var at := _centre(x, y)
	var first := -1
	for _k in range(n):
		var i := L.add(s, at[0], at[1], 0, vy, sub, kind, amount, 0)
		if first < 0:
			first = i
	return first


static func _mixed_cells(s: LiquidState, steam_vy: int, mercury_vy: int) -> Array[int]:
	## On a 6x5 state, cell A = (1, 2) = 13: seven waters and a steam
	## particle (vel_x 1234, vel_y steam_vy); cell B = (2, 2) = 14: seven
	## waters and a mercury particle (vel_y mercury_vy); cell C = (3, 2) =
	## 15: one water and seven mercury particles; every particle
	## SPAWN_AMOUNT_Q at its cell's centre, the rest at velocity 0. The
	## cells above and below A and B are empty and so is the cell below C;
	## the cell above C, (3, 1) = 9, holds four waters, fill_all 524_288 =
	## FLUID_FILL_Q, a FLUID cell that is not full, so no support applies to
	## any of the three tracers: the steam is gas and never afloat, the
	## mercury sinks toward an empty cell, and C's water rises toward a
	## FLUID cell that is not full (under an empty cell it would be afloat,
	## ruling R61: buoyancy_afloat_at_surface).
	## Returns [the steam's index, A's first water, its last, the mercury's,
	## B's first water, its last, C's water, C's first mercury, its last].
	var a := _centre(1, 2)
	var b := _centre(2, 2)
	var out: Array[int] = []
	out.append(L.add(s, a[0], a[1], 1234, steam_vy, H.STEAM, GAS, SPAWN, 0))
	var first_a := _add_n(s, 1, 2, 7, H.WATER, LIQUID, SPAWN, 0)
	out.append_array([first_a, first_a + 6])
	out.append(L.add(s, b[0], b[1], 0, mercury_vy, H.MERCURY, LIQUID, SPAWN, 0))
	var first_b := _add_n(s, 2, 2, 7, H.WATER, LIQUID, SPAWN, 0)
	out.append_array([first_b, first_b + 6])
	out.append(_add_n(s, 3, 2, 1, H.WATER, LIQUID, SPAWN, 0))
	var first_c := _add_n(s, 3, 2, 7, H.MERCURY, LIQUID, SPAWN, 0)
	out.append_array([first_c, first_c + 6])
	_add_n(s, 3, 1, 4, H.WATER, LIQUID, SPAWN, 0)
	return out


static func _plain_cells(s: LiquidState) -> Array[int]:
	## On a 6x5 state, cell (4, 1) = 10: eight waters at the centre,
	## velocity 0; cell (4, 2) = 16: seven steam particles, velocity 0, a
	## FLUID cell of one gas; cell (4, 3) = 22: one water at vel_y 500 and
	## one steam particle at vel_y -700, fill_all 262_144 under
	## FLUID_FILL_Q, so the cell is TYPE_AIR. Returns [the first water of
	## cell 10, the last, the first steam of cell 16, the last, cell 22's
	## water, its steam].
	var first_w := _add_n(s, 4, 1, 8, H.WATER, LIQUID, SPAWN, 0)
	var first_s := _add_n(s, 4, 2, 7, H.STEAM, GAS, SPAWN, 0)
	var air_water := _add_n(s, 4, 3, 1, H.WATER, LIQUID, SPAWN, 500)
	var air_steam := _add_n(s, 4, 3, 1, H.STEAM, GAS, SPAWN, -700)
	return [first_w, first_w + 7, first_s, first_s + 6, air_water, air_steam]


static func _test_buoyancy_quantum() -> Dictionary:
	## The law of stage 13b (design 6.6 as amended; rulings R20 and R23;
	## on gas particles alone since the settling design 2026-11-23, 6.1):
	## a = g * (rho_self - rho_amb) / max(rho_self, rho_amb), rho_amb the
	## density_q of the cell's dominant substance, the quotient by
	## orientation, added to a gas particle's vel_y and capped, where no
	## layer supports the particle (the cells above and below A and B and
	## the cell below C are empty, and the cell above C holds four waters,
	## FLUID with room; the support is buoyancy_supported_by_layer's).
	## (a) A 6x5 state, stages 1 to 3 then the stage. Cell A = (1, 2) =
	## 13 holds seven waters and a steam particle of SPAWN_AMOUNT_Q each:
	## water's 917_504 outweighs the steam's 131_072, so dominant[13] =
	## WATER and rho_amb = 1_048_576; the steam particle (629) gets
	## div_oriented_i64(3276 * (629 - 1_048_576), max(629, 1_048_576)) =
	## -(3276 * 1_047_947 / 1_048_576) = -(3_433_074_372 / 1_048_576) =
	## -(3274.03) = -3274, upward (y grows downward), and each water
	## nothing: the stage skips a particle that is not gas before any
	## store. Cell B = (2, 2) = 14 holds seven waters and a mercury
	## particle: dominant WATER; the mercury, a liquid, takes no term
	## (until the settling design its term was div_oriented_i64(3276 *
	## (14_155_776 - 1_048_576), 14_155_776) = 42_939_187_200 /
	## 14_155_776 = 3033, downward; the quotient's form is still read on
	## a liquid density through the range row, buoyancy_range_bound's
	## steam in mercury); each water nothing. Cell C = (3, 2) = 15 holds
	## one water and seven mercury particles: dominant MERCURY; the water
	## takes no term (it was -3033, upward, into cell (3, 1) = 9 above
	## it, whose four waters make fill_all 4 * 131_072 = 524_288); each
	## mercury particle nothing. Cell (4, 1) = 10 holds eight waters:
	## nothing stored. Cell (4, 2) = 16 holds seven steam particles, a
	## FLUID cell of one gas (fill_all 917_504 >= FLUID_FILL_Q): dominant
	## STEAM, each a gas particle of its cell's majority, the term
	## exactly 0 although stage 3's floor reads its rho as 628 (R23: the
	## medium rule has no floor artefact). Cell (4, 3) = 22 holds one
	## water at vel_y 500 and one steam particle at vel_y -700: fill_all
	## 262_144 is under FLUID_FILL_Q = 524_288, the cell is TYPE_AIR and
	## the stage leaves both (a droplet in flight takes gravity from
	## stage 14, design 6.2). The steam's vel_x 1234 stays (a law on
	## vel_y). The flag: stages 1 to 3 store scratch alone and leave
	## changed[flag] 0 after LiqClear (ruling R17); the stage stores a
	## different vel_y through set_particle, so it reads 1. (b) A state
	## holding cells 10, 16 and 22 alone: the majority gets 0, the AIR cell
	## is skipped, nothing is stored, the flag stays 0 and no vel_y moves: a
	## pool of one liquid, or one gas, gets no term and its fixed point
	## stands (design 6.4). (c) The cap: the mixed cells again with the
	## steam at vel_y -654_000 and the mercury at 654_000: -654_000 - 3274 =
	## -657_274 is clamped to -VEL_CAP_Q = -655_360 (design 4's cap); the
	## mercury, which takes no term, keeps 654_000 unstored (the cap is
	## this stage's on what it stores, and stage 13's on every particle).
	## Break: measure against the cell's mean rho, the stage's first form
	## (the steam reads -3273 and cell 16's steam +5: the floors); take
	## the own-mass form g * (1 - rho_amb / rho_self) of the design's
	## first wording (the steam reads 3276 - mul_div(3276, 1_048_576,
	## 629) = 3276 - 5_461_263 = -5_457_987, the 1666 g of design 6.6,
	## which the cap clamps to -655_360: a bubble at the speed cap in one
	## substep); flip the sign (the steam sinks at +3274); drop the cap
	## ((c) stores -657_274); push a liquid (B's mercury reads 3033, C's
	## water -3033, and (c)'s mercury is clamped to 655_360); or apply
	## the stage in an AIR cell (cell 22's steam reads -700 - 3274).
	var s := L.state(6, 5)
	var mixed := _mixed_cells(s, 0, 0)
	var plain := _plain_cells(s)
	_to_normalise(s)
	var flag_before := s.changed[s.flag]
	LiqBuoyancy.run(s)
	var got: Array[int] = [
		s.dominant[13], s.dominant[14], s.dominant[15], s.dominant[10], s.dominant[16], s.type[22], s.fill_all[16],
		s.type[9], s.fill_all[9],
		s.particle(mixed[0], W_VEL_Y), s.particle(mixed[0], W_VEL_X),
		s.particle(mixed[1], W_VEL_Y), s.particle(mixed[2], W_VEL_Y),
		s.particle(mixed[3], W_VEL_Y), s.particle(mixed[4], W_VEL_Y), s.particle(mixed[5], W_VEL_Y),
		s.particle(mixed[6], W_VEL_Y), s.particle(mixed[7], W_VEL_Y), s.particle(mixed[8], W_VEL_Y),
		s.particle(plain[0], W_VEL_Y), s.particle(plain[1], W_VEL_Y),
		s.particle(plain[2], W_VEL_Y), s.particle(plain[3], W_VEL_Y),
		s.particle(plain[4], W_VEL_Y), s.particle(plain[5], W_VEL_Y),
		flag_before, s.changed[s.flag],
	]
	var t := L.state(6, 5)
	var alone := _plain_cells(t)
	_to_normalise(t)
	LiqBuoyancy.run(t)
	got.append_array([t.changed[t.flag], t.particle(alone[0], W_VEL_Y), t.particle(alone[2], W_VEL_Y),
		t.particle(alone[4], W_VEL_Y), t.particle(alone[5], W_VEL_Y)])
	var u := L.state(6, 5)
	var capped := _mixed_cells(u, -654_000, 654_000)
	_to_normalise(u)
	LiqBuoyancy.run(u)
	got.append_array([u.particle(capped[0], W_VEL_Y), u.particle(capped[3], W_VEL_Y)])
	var expected: Array[int] = [
		H.WATER, H.WATER, H.MERCURY, H.WATER, H.STEAM, LiquidConstants.TYPE_AIR, 917_504,
		FLUID, 524_288,
		-3274, 1234,
		0, 0,
		0, 0, 0,
		0, 0, 0,
		0, 0,
		0, 0,
		500, -700,
		0, 1,
		0, 0, 0, 500, -700,
		-CAP, 654_000,
	]
	var ok := got == expected
	var msg := "expected [dominant of cells 13, 14, 15, 10 and 16, the type of cell 22, cell 16's fill_all; the type and fill_all of cell 9 above C; the steam's vel_y and vel_x, two waters of A; the mercury's vel_y, two waters of B; C's water and two of its mercury; two waters of cell 10; two steam of cell 16; the AIR cell's water and steam; the flag before and after; the plain state's flag and four vel_y; the capped steam and mercury] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("buoyancy_quantum", ok, msg)


static func _test_buoyancy_range_bound() -> Dictionary:
	## The range row of ruling R20 (exact T3), on R23's ambient: the product
	## GRAVITY_SUBSTEP_Q * |rho_self - rho_amb| is at most 3276 * 14_155_776
	## = 46_374_322_176 (the densest substance against a medium of nothing,
	## which no FLUID cell has), under 2^63 (one imulExtended product on the
	## GPU, native on the twin, R7), and the quotient at most 3276 since
	## |rho_self - rho_amb| never exceeds max(rho_self, rho_amb), so vel_y
	## plus the term fits a word before the cap. Since the settling design
	## the stage forms the term for a gas particle alone, so the row's
	## largest product in use is a gas against the densest medium, driven
	## here: a 4x5 state (the two cells in row 2, empty cells above and
	## below them, so no support applies: the rising particle is steam, a
	## gas, which is never afloat, ruling R61), stages 1 to 3 then the
	## stage. Cell (2, 2) = 10: eight mercury particles of SPAWN_AMOUNT_Q
	## and a steam particle of amount 1: dominant MERCURY (1_048_576
	## against 1), rho_amb 14_155_776, fill_all 1_048_577, a FLUID cell;
	## the steam particle gets div_oriented_i64(3276 * (629 -
	## 14_155_776), 14_155_776) = -(46_372_261_572 / 14_155_776) =
	## -(3275.85) = -3275, the product's magnitude 2_060_604 under the
	## row's bound, and each mercury particle nothing. Cell (1, 2) = 9,
	## the mirror: eight steam particles and a mercury particle of amount
	## 1: since S19 (the settling design's amendment 1, 5.1) the liquid
	## names the medium however little of it there is, dominant MERCURY,
	## rho_amb 14_155_776, so each steam particle, under the empty cell (1,
	## 1), takes -3275 as the one of cell 10 does (by R23's ranking over
	## every kind the steam led the cell and took 0), and the mercury, a
	## liquid, nothing. The product of the other sign, a mercury particle's
	## against steam, 3276 * (14_155_776 - 629) = 46_372_261_572, is the
	## same magnitude and is formed here beside the stage, which has no
	## particle that takes it. The magnitude is under GRAVITY_SUBSTEP_Q and
	## the store passed set_particle's word guard. Break: divide by
	## rho_self for a gas (the steam in the mercury cell reads
	## -46_372_261_572 / 629 = -73_723_786, past the cap, so -655_360),
	## divide before multiplying (3276 * (14_155_147 / 14_155_776) = 0 for
	## it), form the product in a word (46_372_261_572 wraps), measure
	## against the mean rho (the steam particles of cell 9 read -61), or
	## rank the gas with the liquid (they read 0).
	var s := L.state(4, 5)
	var hg_in_steam := _add_n(s, 1, 2, 1, H.MERCURY, LIQUID, 1, 0)
	var steam_first := _add_n(s, 1, 2, 8, H.STEAM, GAS, SPAWN, 0)
	var steam_in_hg := _add_n(s, 2, 2, 1, H.STEAM, GAS, 1, 0)
	var hg_first := _add_n(s, 2, 2, 8, H.MERCURY, LIQUID, SPAWN, 0)
	_to_normalise(s)
	LiqBuoyancy.run(s)
	var product_hg := GRAVITY * (s.substance_density[H.MERCURY] - s.substance_density[H.STEAM])
	var product_steam := GRAVITY * (s.substance_density[H.STEAM] - s.substance_density[s.dominant[10]])
	var got: Array[int] = [
		s.dominant[9], s.fill_all[9], s.type[9], s.dominant[10], s.fill_all[10], s.type[10],
		s.particle(hg_in_steam, W_VEL_Y), s.particle(steam_first, W_VEL_Y),
		s.particle(steam_in_hg, W_VEL_Y), s.particle(hg_first, W_VEL_Y),
		product_hg, product_steam,
	]
	var expected: Array[int] = [
		H.MERCURY, 1_048_577, FLUID, H.MERCURY, 1_048_577, FLUID,
		0, -3275,
		-3275, 0,
		46_372_261_572, -46_372_261_572,
	]
	var bound := GRAVITY * s.substance_density[H.MERCURY]
	var within := (bound == 46_374_322_176 and absi(product_hg) <= bound and absi(product_steam) <= bound
		and absi(s.particle(hg_in_steam, W_VEL_Y)) <= GRAVITY and absi(s.particle(steam_in_hg, W_VEL_Y)) <= GRAVITY)
	var ok := got == expected and within
	var msg := "expected [cell 9's dominant, fill_all and type, cell 10's; the mercury particle's vel_y in the steam cell and a steam's; the steam particle's in the mercury cell and a mercury's; mercury's product against steam and the steam's in the mercury cell] = %s with the products under the row's bound 46_374_322_176 and the quotients under GRAVITY_SUBSTEP_Q; got %s, within %s" % [
		str(expected), str(got), str(within)]
	return H.result("buoyancy_range_bound", ok, msg)


static func _test_buoyancy_gas_alone() -> Dictionary:
	## Stage 13b runs for gas particles alone (settling design 2026-11-23,
	## 6.1): its law for a gas particle is unchanged (R20, R22, R23, R61's
	## exclusion of gas), and a liquid or a sediment particle takes no
	## buoyant push; it sinks or rises through another liquid by the
	## settle stage's descent, at the pace of S18. (a) The mixed cells of
	## buoyancy_quantum (_mixed_cells, a 6x5 state, stages 1 to 3c then
	## the stage), every particle SPAWN_AMOUNT_Q at velocity 0 but the
	## steam's vel_x 1234. Cell A = (1, 2) = 13, seven waters and a steam
	## particle between empty cells: the medium is water (917_504 q
	## against 131_072), and the steam takes div_oriented_i64(3276 * (629
	## - 1_048_576), max(629, 1_048_576)) = -(3276 * 1_047_947 /
	## 1_048_576) = -(3_433_074_372 / 1_048_576) = -(3274.03) = -3274, as
	## before; its vel_x stays. Cell B = (2, 2) = 14, seven waters and a
	## mercury particle over an empty cell: the mercury, an unsupported
	## minority whose term was +3033, takes nothing. Cell C = (3, 2) = 15,
	## one water and seven mercury under four waters (FLUID and not
	## full): the water, whose term was -3033, takes nothing. The stage
	## stores one word of the particle buffer, the steam's vel_y, and the
	## flag goes from 0 to 1. (b) The same state without the steam
	## particle (its place a water, so cell A is eight waters): the
	## buffer after the stage equals the buffer before it and the flag
	## stays 0, the liquid minorities of B and C among it. (c) The cap
	## stands for gas: with the steam at vel_y -654_000, -654_000 - 3274 =
	## -657_274 is clamped to -VEL_CAP_Q = -655_360; the mercury laid at
	## 654_000 keeps 654_000 (no term, so no store and no clamp). (d) An
	## ash sediment particle in water under four waters, whose term was
	## -1638: nothing. Break: push every kind as before (B's mercury
	## reads 3033, C's water -3033, the ash -1638, and (b) stores), push
	## no kind (the steam reads 0), or test the kind of the medium
	## instead of the particle's (the steam in water reads 0).
	var s := L.state(6, 5)
	var mixed := _mixed_cells(s, 0, 0)
	_to_normalise(s)
	var before := s.particles.duplicate()
	var flag_before := s.changed[s.flag]
	LiqBuoyancy.run(s)
	var stores := 0
	for w in range(before.size()):
		if s.particles[w] != before[w]:
			stores += 1
	var got: Array[int] = [
		s.dominant[13], s.dominant[14], s.dominant[15], s.type[9], s.fill_all[9],
		s.particle(mixed[0], W_VEL_Y), s.particle(mixed[0], W_VEL_X), s.particle(mixed[1], W_VEL_Y),
		s.particle(mixed[3], W_VEL_Y), s.particle(mixed[4], W_VEL_Y),
		s.particle(mixed[6], W_VEL_Y), s.particle(mixed[7], W_VEL_Y),
		stores, flag_before, s.changed[s.flag],
	]
	var t := L.state(6, 5)
	var liquid_only := _mixed_cells(t, 0, 0)
	t.set_particle(liquid_only[0], LiquidConstants.W_SUBSTANCE, H.WATER)
	t.set_particle(liquid_only[0], LiquidConstants.W_KIND, LIQUID)
	_to_normalise(t)
	var t_before := t.particles.duplicate()
	LiqBuoyancy.run(t)
	got.append_array([1 if t.particles == t_before else 0, t.changed[t.flag]])
	var u := L.state(6, 5)
	var capped := _mixed_cells(u, -654_000, 654_000)
	_to_normalise(u)
	LiqBuoyancy.run(u)
	got.append_array([u.particle(capped[0], W_VEL_Y), u.particle(capped[3], W_VEL_Y)])
	var v := L.state(6, 5)
	var ash := _add_n(v, 2, 2, 1, H.ASH, SEDIMENT, SPAWN, 0)
	_add_n(v, 2, 2, 7, H.WATER, LIQUID, SPAWN, 0)
	_add_n(v, 2, 1, 4, H.WATER, LIQUID, SPAWN, 0)
	_to_normalise(v)
	LiqBuoyancy.run(v)
	got.append_array([v.type[8], v.particle(ash, W_VEL_Y), v.changed[v.flag]])
	var expected: Array[int] = [
		H.WATER, H.WATER, H.MERCURY, FLUID, 524_288,
		-3274, 1234, 0,
		0, 0,
		0, 0,
		1, 0, 1,
		1, 0,
		-CAP, 654_000,
		FLUID, 0, 0,
	]
	var ok := got == expected
	var msg := "expected [dominant of cells 13, 14 and 15, the type and fill_all of cell 9; the steam's vel_y and vel_x and a water of A; B's mercury and a water; C's water and a mercury; the words stored, the flag before and after; without the steam: 1 for a buffer left as it was, the flag; the capped steam and the mercury laid at 654_000; the type of the cell over the ash, the ash's vel_y, the flag] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("buoyancy_gas_alone", ok, msg)


static func _test_buoyancy_gas_in_gas_led_cell_with_liquid_is_pushed() -> Dictionary:
	## S19 at stage 13b (settling amendment 1 of 2026-12-14, 5.1): in a
	## FLUID cell that holds any liquid a gas particle's medium is the
	## liquid, also where the gas is most of the cell, and the particle
	## takes its push unless the support rule holds it. A 5x5 state,
	## stages 1 to 3c then the stage. Cell (2, 2) = 12 holds one steam
	## particle of 600_000 q and one water particle of 100_000, fill_all
	## 700_000, over FLUID_FILL_Q = 524_288: FLUID; dominant WATER. The cell
	## over it is empty and gas is never afloat (R61), so nothing holds the
	## steam: div_oriented_i64(3276 * (629 - 1_048_576), 1_048_576) =
	## -(3_433_074_372 / 1_048_576) = -3274, toward the top (y grows
	## downward). The water takes nothing. Cell (1, 1) = 6 holds the same
	## two under the ring: the obstacle holds the steam, 0. Cell (3, 3) =
	## 18 holds 600_000 q of steam and no liquid: gas alone in the cell is
	## its own medium, 0 as in force. The stage stores one word. As built
	## (R23's ranking over every kind) the steam led cell 12 and was its
	## own medium: dominant STEAM and no term. Break: rank every kind (the
	## steam of cell 12 reads 0), push whatever is held (cell 6's reads
	## -3274), or rank the condensed sums in a cell of gas alone (cell 18's
	## dominant reads 0).
	var s := L.state(5, 5)
	var free := _add_n(s, 2, 2, 1, H.STEAM, GAS, 600_000, 0)
	var water := _add_n(s, 2, 2, 1, H.WATER, LIQUID, 100_000, 0)
	var held := _add_n(s, 1, 1, 1, H.STEAM, GAS, 600_000, 0)
	_add_n(s, 1, 1, 1, H.WATER, LIQUID, 100_000, 0)
	var alone := _add_n(s, 3, 3, 1, H.STEAM, GAS, 600_000, 0)
	_to_normalise(s)
	var before := s.particles.duplicate()
	LiqBuoyancy.run(s)
	var stores := 0
	for w in range(before.size()):
		if s.particles[w] != before[w]:
			stores += 1
	var got: Array[int] = [
		s.dominant[12], s.type[12], s.fill_all[12], s.particle(free, W_VEL_Y), s.particle(water, W_VEL_Y),
		s.dominant[6], s.particle(held, W_VEL_Y), s.dominant[18], s.particle(alone, W_VEL_Y), stores,
	]
	var expected: Array[int] = [
		H.WATER, FLUID, 700_000, -3274, 0,
		H.WATER, 0, H.STEAM, 0, 1,
	]
	var ok := got == expected
	var msg := "expected [cell 12's dominant, type and fill_all, its steam's vel_y and its water's; the dominant of the cell under the ring and its steam's vel_y; the dominant of the cell of steam alone and its vel_y; the words stored] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("buoyancy_gas_in_gas_led_cell_with_liquid_is_pushed", ok, msg)


static func _support_case(row: Array) -> Array[int]:
	## One state of buoyancy_supported_by_layer, laid from its row [the
	## tracer's substance, its kind, the medium, the mixed cell's row, 1
	## when the cell it would move into is the one below (else the one
	## above), that cell's substance, its kind, how many particles of
	## SPAWN_AMOUNT_Q it holds, and the amount of one more (0: none)]. A
	## 5x6 walled state (cells y * 5 + x): the mixed cell (2, row) holds
	## the tracer (index 0) and seven particles of the medium
	## (KIND_LIQUID), every one SPAWN_AMOUNT_Q at its cell's centre at
	## velocity 0, so it is full and FLUID; in row 0 the ring's cell is
	## opened by hand (obstacle 0), so the cell above is off the grid. The
	## destination is laid when it holds any particle. Stages 1 to 3c,
	## then the stage. Returns [1 when LiqBuoyancy.supported reads true of
	## the tracer, the tracer's vel_y after the stage, the words of the
	## particle buffer the stage changed, the first medium particle's
	## vel_y].
	var s := L.state(5, 6)
	var tracer_sub: int = row[0]
	var tracer_kind: int = row[1]
	var medium_sub: int = row[2]
	var y: int = row[3]
	var below: int = row[4]
	var dest_sub: int = row[5]
	var dest_kind: int = row[6]
	var dest_count: int = row[7]
	var dest_last: int = row[8]
	if y == 0:
		s.obstacle[2] = 0
	var tracer := _add_n(s, 2, y, 1, tracer_sub, tracer_kind, SPAWN, 0)
	var medium := _add_n(s, 2, y, 7, medium_sub, LIQUID, SPAWN, 0)
	var dest_y := y + 1 if below == 1 else y - 1
	if dest_count > 0:
		_add_n(s, 2, dest_y, dest_count, dest_sub, dest_kind, SPAWN, 0)
	if dest_last > 0:
		_add_n(s, 2, dest_y, 1, dest_sub, dest_kind, dest_last, 0)
	_to_normalise(s)
	var held := 1 if LiqBuoyancy.supported(s, tracer) else 0
	var before := s.particles.duplicate()
	LiqBuoyancy.run(s)
	var stores := 0
	for w in range(before.size()):
		if s.particles[w] != before[w]:
			stores += 1
	return [held, s.particle(tracer, W_VEL_Y), stores, s.particle(medium, W_VEL_Y)]


static func _test_buoyancy_supported_by_layer() -> Dictionary:
	## The support rule on the fit test (settling design 2026-11-23, 6.1,
	## "the fit test is the support test", and S16; rulings R22, R23 and
	## R61 of the liquids ledger for the clauses that stand): a minority
	## particle is supported when the cell it would move into, the cell
	## below a particle heavier than its medium or above a lighter one,
	## is off the grid or an obstacle, or when the particle DOES NOT FIT
	## it, fill_all[dest] + amount > FRAC_ONE (until the settling design:
	## when it was full, fill_all[dest] >= FRAC_ONE), and its majority is
	## not lighter than a sinking particle or not heavier than a rising
	## one; and a rising particle that is not gas is afloat under an AIR
	## cell (R61). Since the same design stage 13b pushes gas alone, so
	## the rule is read here two ways: LiqBuoyancy.supported of the
	## tracer, for every kind (stage 3b's mass and the settle stage's
	## flight gate read the sinking clause, carried_below), and what the
	## stage stores, which is the gas tracer's term and nothing else.
	## Sixteen states (_support_case), the tracer an eighth, m = 131_072,
	## in a full cell of seven eighths of its medium; "an eighth short"
	## is seven eighths, 917_504 = FRAC_ONE - m, the tracer fits exactly;
	## "a quantum past" is six eighths and one of 131_073, 917_505, it
	## does not fit by one quantum. Each reads [supported, the tracer's
	## vel_y, the words stored, a medium particle's vel_y]:
	##   a mercury tracer in water, the cell below it
	##   0  mercury an eighth short: it fits, not supported;
	##   1  mercury a quantum past: supported (the full test read it
	##      unsupported: the stage's own rest state, a cell a fraction
	##      under a cell, carried nothing);
	##   2  mercury, full: supported;
	##   3  water a quantum past: a lighter majority carries nothing;
	##   4  the mixed cell in the last open row, the floor below:
	##      supported;
	##   a water tracer in mercury, the cell above it
	##   5  empty, an AIR cell: afloat, supported;
	##   6  water an eighth short: it fits, not supported;
	##   7  water a quantum past: supported (not heavier than the
	##      tracer);
	##   8  mercury a quantum past: a heavier majority holds nothing
	##      down;
	##   9  the mixed cell in row 1 under the ring: supported;
	##   a steam tracer (gas) in water, the cell above it
	##   10 empty: gas is never afloat (R61), not supported, and the
	##      stage stores its term, div_oriented_i64(3276 * (629 -
	##      1_048_576), 1_048_576) = -3274 (buoyancy_gas_alone derives
	##      it): one word;
	##   11 steam an eighth short: it fits, -3274;
	##   12 steam a quantum past: supported (629 <= 629), nothing
	##      stored;
	##   13 water a quantum past: a heavier majority, -3274;
	##   14 under the ring: supported; 15, in row 0 with the ring's
	##      cell opened, the cell above off the grid: supported.
	## No liquid tracer takes a term in any state, supported or not, and
	## no medium particle does. Break: test the fit with >= (cases 0, 6
	## and 11 read supported, and 11 stores nothing), keep the full test
	## (cases 1, 7 and 12 read unsupported, and 12 stores -3274), drop the
	## density clause (3, 8 and 13), drop the afloat clause (5) or the gas
	## exception to it (10 reads supported), drop the obstacle or the
	## off-grid clause (4, 9, 14, 15), or push a liquid (0, 3, 6 and 8
	## store 3033 or -3033).
	var past := SPAWN + 1
	var rows: Array = [
		[H.MERCURY, LIQUID, H.WATER, 2, 1, H.MERCURY, LIQUID, 7, 0],
		[H.MERCURY, LIQUID, H.WATER, 2, 1, H.MERCURY, LIQUID, 6, past],
		[H.MERCURY, LIQUID, H.WATER, 2, 1, H.MERCURY, LIQUID, 8, 0],
		[H.MERCURY, LIQUID, H.WATER, 2, 1, H.WATER, LIQUID, 6, past],
		[H.MERCURY, LIQUID, H.WATER, 4, 1, H.WATER, LIQUID, 0, 0],
		[H.WATER, LIQUID, H.MERCURY, 2, 0, H.WATER, LIQUID, 0, 0],
		[H.WATER, LIQUID, H.MERCURY, 2, 0, H.WATER, LIQUID, 7, 0],
		[H.WATER, LIQUID, H.MERCURY, 2, 0, H.WATER, LIQUID, 6, past],
		[H.WATER, LIQUID, H.MERCURY, 2, 0, H.MERCURY, LIQUID, 6, past],
		[H.WATER, LIQUID, H.MERCURY, 1, 0, H.WATER, LIQUID, 0, 0],
		[H.STEAM, GAS, H.WATER, 2, 0, H.STEAM, GAS, 0, 0],
		[H.STEAM, GAS, H.WATER, 2, 0, H.STEAM, GAS, 7, 0],
		[H.STEAM, GAS, H.WATER, 2, 0, H.STEAM, GAS, 6, past],
		[H.STEAM, GAS, H.WATER, 2, 0, H.WATER, LIQUID, 6, past],
		[H.STEAM, GAS, H.WATER, 1, 0, H.STEAM, GAS, 0, 0],
		[H.STEAM, GAS, H.WATER, 0, 0, H.STEAM, GAS, 0, 0],
	]
	var got: Array = []
	for row: Array in rows:
		got.append(_support_case(row))
	var expected: Array = [
		[0, 0, 0, 0], [1, 0, 0, 0], [1, 0, 0, 0], [0, 0, 0, 0], [1, 0, 0, 0],
		[1, 0, 0, 0], [0, 0, 0, 0], [1, 0, 0, 0], [0, 0, 0, 0], [1, 0, 0, 0],
		[0, -3274, 1, 0], [0, -3274, 1, 0], [1, 0, 0, 0], [0, -3274, 1, 0], [1, 0, 0, 0], [1, 0, 0, 0],
	]
	var ok := got == expected
	var msg := "expected [supported, the tracer's vel_y, the words stored, a medium particle's vel_y] of the sixteen states (mercury in water over mercury an eighth short, a quantum past, full, over water a quantum past, on the floor; water in mercury under an empty cell, water an eighth short, a quantum past, mercury a quantum past, the ring; steam in water under an empty cell, steam an eighth short, a quantum past, water a quantum past, the ring, the grid's edge) %s; got %s" % [
		str(expected), str(got)]
	return H.result("buoyancy_supported_by_layer", ok, msg)


static func _afloat_column(s: LiquidState, x: int, medium: int, tracer_sub: int, tracer_kind: int, above: int) -> Array[int]:
	## Column x of the afloat fixture, every particle at its cell's centre
	## at velocity 0: the mixed cell (x, 2) holds one tracer of tracer_sub
	## and tracer_kind and seven particles of medium (KIND_LIQUID), all of
	## SPAWN_AMOUNT_Q, and the cell (x, 1) above it is laid by above: 0
	## empty; 1 three waters and one water of SPAWN_AMOUNT_Q - 1, fill_all
	## 524_287, one quantum under FLUID_FILL_Q; 2 four waters, 524_288,
	## FLUID_FILL_Q exactly; 3 eight waters, a full cell; 4 four steam
	## particles (KIND_GAS), fill_all 524_288 with no fill_liquid. Returns
	## [the tracer's index, the mixed cell's first medium particle].
	var tracer := _add_n(s, x, 2, 1, tracer_sub, tracer_kind, SPAWN, 0)
	var first := _add_n(s, x, 2, 7, medium, LIQUID, SPAWN, 0)
	match above:
		1:
			_add_n(s, x, 1, 3, H.WATER, LIQUID, SPAWN, 0)
			_add_n(s, x, 1, 1, H.WATER, LIQUID, SPAWN - 1, 0)
		2:
			_add_n(s, x, 1, 4, H.WATER, LIQUID, SPAWN, 0)
		3:
			_add_n(s, x, 1, 8, H.WATER, LIQUID, SPAWN, 0)
		4:
			_add_n(s, x, 1, 4, H.STEAM, GAS, SPAWN, 0)
	return [tracer, first]


static func _test_buoyancy_afloat_at_surface() -> Dictionary:
	## The afloat clause of the support rule (ruling R61 of 2026-11-10,
	## amending R22 and R23): a rising particle that is not gas is supported
	## when the cell above it is typed AIR, which is no obstacle and
	## fill_all under FLUID_FILL_Q (stage 3c's rule, read from the fill:
	## stage 3b asks the same predicate before 3c stores the type). It is
	## afloat at the top of its column's liquid. A gas particle is never
	## afloat (it leaves through the surface), so its push stands. Under a
	## FLUID cell the layer clause decides, on the fit test since the
	## settling design (2026-11-23, 6.1; buoyancy_supported_by_layer holds
	## its two sides of the quantum). Since that design the stage pushes
	## gas alone, so the clause is read here as the predicate
	## (rests_in_medium, which stage 3b's mass asks) for every tracer and
	## as the stage's stores for the gas ones: a liquid or a sediment
	## tracer takes no term, held or not. (a) A 15x5
	## state, stages 1 to 3 then the stage, every particle SPAWN_AMOUNT_Q =
	## 131_072 at its cell's centre at velocity 0. Thirteen mixed cells in
	## row 2, (x, 2) = 30 + x, each one tracer and seven particles of its
	## medium, under cell (x, 1) = 15 + x; row 3 is empty. Three tracers:
	## water in mercury (N, KIND_LIQUID: the term is -3033,
	## buoyancy_quantum derives it); ash sediment in water (A,
	## KIND_SEDIMENT, ash's density_q 524_288: div_oriented_i64(3276 *
	## (524_288 - 1_048_576), 1_048_576) = -(3276 * 524_288 / 1_048_576) =
	## -1638 exactly); steam in water (S, KIND_GAS: -3274). Five cells
	## above: empty, fill_all 0, AIR; three waters and one of 131_071,
	## fill_all 3 * 131_072 + 131_071 = 524_287, one quantum under
	## FLUID_FILL_Q = 524_288, AIR; four waters, 524_288, FLUID and not
	## full; eight waters, 1_048_576, full; four steam particles, fill_all
	## 524_288 and fill_liquid 0, FLUID (the type reads fill_all). Columns
	## 1 to 5, N: under the empty cell and under 524_287 the water is
	## afloat, held; under four waters it is not held (it fits that cell:
	## 524_288 + 131_072 is under a cell); under the full water cell it
	## is held (it does not fit, and the majority is not heavier than the
	## particle, R22); under the four steam particles it is not held
	## (FLUID, and it fits). Columns 6 to 9, A: held under the empty cell
	## and under 524_287; not held under four waters; not held under the
	## full water cell (it does not fit, but the majority is heavier: a
	## light tracer still rises through a full column, now by the settle
	## stage). Columns 10 to 13, S: not held in any of the four places
	## (never afloat; it fits the cell of four waters; the full water
	## cell's majority is heavier), and the stage stores -3274 in each.
	## Every N and every A reads vel_y 0 after the stage, held or not.
	## rests_in_medium reads true for the five tracers held (columns 1, 2,
	## 4, 6 and 7) and false for the other eight, and true for the first
	## particle of every mixed cell's majority, which stores nothing. The
	## stage stores the four steam tracers' vel_y and nothing else: four
	## words of the particle buffer differ, and the flag goes from 0 to 1.
	## (b) A state holding columns 1, 2, 4, 6 and 7 alone stores nothing,
	## the buffer after the stage equals the buffer before it and the
	## flag stays 0. Break: drop the clause (rests_in_medium of columns 1,
	## 2, 6 and 7 reads false); drop the gas exception (columns 10 and 11
	## read true and store nothing); hold under any cell that is not full
	## (columns 3, 5 and 8 read true); compare the fill with <= (the cells
	## above columns 3, 5 and 8 hold exactly FLUID_FILL_Q: true there);
	## read fill_liquid for the fill (column 5 reads true); or push a
	## liquid or a sediment (columns 3, 5, 8 and 9 store -3033 or -1638).
	var s := L.state(15, 5)
	var above: Array[int] = [0, 1, 2, 3, 4, 0, 1, 2, 3, 0, 1, 2, 3]
	var tracers: Array[int] = []
	var firsts: Array[int] = []
	for k in range(13):
		var pair: Array[int]
		if k < 5:
			pair = _afloat_column(s, k + 1, H.MERCURY, H.WATER, LIQUID, above[k])
		elif k < 9:
			pair = _afloat_column(s, k + 1, H.WATER, H.ASH, SEDIMENT, above[k])
		else:
			pair = _afloat_column(s, k + 1, H.WATER, H.STEAM, GAS, above[k])
		tracers.append(pair[0])
		firsts.append(pair[1])
	_to_normalise(s)
	var predicate: Array[bool] = []
	var majority: Array[bool] = []
	for k in range(13):
		predicate.append(LiqBuoyancy.rests_in_medium(s, tracers[k]))
		majority.append(LiqBuoyancy.rests_in_medium(s, firsts[k]))
	var got: Array[int] = [s.dominant[31], s.dominant[36], s.dominant[40], s.fill_liquid[20]]
	for k in range(13):
		got.append_array([s.type[16 + k], s.fill_all[16 + k]])
	var before := s.particles.duplicate()
	var flag_before := s.changed[s.flag]
	LiqBuoyancy.run(s)
	for k in range(13):
		got.append_array([s.particle(tracers[k], W_VEL_Y), s.particle(firsts[k], W_VEL_Y)])
	var stores := 0
	for w in range(before.size()):
		if s.particles[w] != before[w]:
			stores += 1
	got.append_array([stores, flag_before, s.changed[s.flag]])
	var t := L.state(15, 5)
	_afloat_column(t, 1, H.MERCURY, H.WATER, LIQUID, 0)
	_afloat_column(t, 2, H.MERCURY, H.WATER, LIQUID, 1)
	_afloat_column(t, 4, H.MERCURY, H.WATER, LIQUID, 3)
	_afloat_column(t, 6, H.WATER, H.ASH, SEDIMENT, 0)
	_afloat_column(t, 7, H.WATER, H.ASH, SEDIMENT, 1)
	_to_normalise(t)
	var t_before := t.particles.duplicate()
	LiqBuoyancy.run(t)
	var fixed := t.particles == t_before and t.changed[t.flag] == 0
	var air := LiquidConstants.TYPE_AIR
	var expected: Array[int] = [
		H.MERCURY, H.WATER, H.WATER, 0,
		air, 0, air, 524_287, FLUID, 524_288, FLUID, 1_048_576, FLUID, 524_288,
		air, 0, air, 524_287, FLUID, 524_288, FLUID, 1_048_576,
		air, 0, air, 524_287, FLUID, 524_288, FLUID, 1_048_576,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0,
		-3274, 0, -3274, 0, -3274, 0, -3274, 0,
		4, 0, 1,
	]
	var expected_predicate: Array[bool] = [true, true, false, true, false, true, true, false, false, false, false, false, false]
	var all_true: Array[bool] = []
	all_true.resize(13)
	all_true.fill(true)
	var ok := got == expected and predicate == expected_predicate and majority == all_true and fixed
	var msg := "expected [dominant of the mixed cells of columns 1, 6 and 10, the fill_liquid of the steam cell over column 5; the type and fill_all of the cell above each of the 13 columns; each column's tracer's vel_y and a majority particle's; the words stored, the flag before and after] = %s, rests_in_medium of the tracers %s and of the majority particles all true, and the afloat state a fixed point; got %s, the tracers %s, the majority %s, fixed %s" % [
		str(expected), str(expected_predicate), str(got), str(predicate), str(majority), str(fixed)]
	return H.result("buoyancy_afloat_at_surface", ok, msg)
