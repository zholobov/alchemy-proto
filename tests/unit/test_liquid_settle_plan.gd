class_name TestLiquidSettlePlan
extends RefCounted
## Unit tests for a pair's plan of the settle stage's flat law, stage
## 14b, as far as its single transfers (settling amendment 3 of
## 2026-12-26, 5.2's S26 with "What a plan reads once", 5.3's S27, 5.7's
## S31 as a single transfer reads it, 5.10's derivations; its plan's
## Task F3, decisions 2 and 5): LiqSettlePlan, one thread a pair, which
## gathers its two cells, reads the guard, the quiet gate and S31's
## third test once, marks the upper cell of a paced pair and plans one
## single transfer a class, the densest first, each on the class sums
## and fills the transfers before it left. It writes order words
## (LiqSettleOrders) and nothing else; the substep runs it through the
## stage (LiqSettle.run, since the plan's Task F6) and these tests pair
## by pair. Every expected value is an integer derived in its test's
## comment and compared by equality (exact T1). The plan's
## second step, the exchanges of a pair of two classes or more (S29,
## S30, S31's other clauses; the plan's Task F4), has its own suites
## (TestLiquidSettleExchange, TestLiquidSettlePace,
## TestLiquidSettleLoud); here it shows in the steps of such a pair
## alone, but for one holder the tests name.
##
## The single transfer of a class (S27; the measured code is
## LiqSettleFlat._plan of spike 7 under the candidate's switches):
##   - t is S13's optimum (LiqSettlePotential.optimum) on the sums and
##     fills as the plan stands, a to b positive, with gravity where the
##     pair is quiet and N5's guard open or S31's third clause holds,
##     else the compression point alone; 0: nothing for the class;
##   - the delivery (LiqSettleDeliver.plan) of |t| out of the giving
##     cell, change allowed;
##   - its share under the dead band, SHARE_MIN_Q = 1024, is dropped;
##     otherwise it is paced by the giver's substance (S12); the
##     remainder of a crossing with change is dropped as well when,
##     after the pace, it is under SIZE_MIN_Q = 16_384 or the taker
##     would pass SHARE_CEIL_Q = 1_048_576;
##   - what was delivered is written and the sums and fills move by it.
##
## The figures the suite leans on. In a pair of one class with no cell
## over a cell before or after, S13's gravity point is t_g = (hh + F_a -
## F_b) / 2, hh = FRAC_ONE = 1_048_576 for the upper cell of a vertical
## pair and 0 in a horizontal one, and the interval is [F_a - FRAC_ONE,
## FRAC_ONE - F_b]; the quotient is cut toward 0. Water's class is
## 16_384 and its viscosity_q 314_572 = 2 * SHARE_PACE_Q, so water
## shares half; mercury's class is 221_184 and its viscosity_q 157_286 =
## SHARE_PACE_Q: unpaced. An eighth is 131_072 q.
##
## How a plan is read. _planned runs the plan of a pair and returns
## [the orders, the plan's figures, its steps]: the orders are [particle,
## op word, amount word] of every particle whose op or amount word is
## not 0; the figures are [the class sums of a, of b, the fill of a, of
## b] as the plan left them; steps counts the list entries it visited:
## the gather's (the two lists' lengths), one a class asked, and each
## delivery's; and in a pair of two classes or more whose guard is
## open, the exchange step's: the two lists' lengths for the amounts
## that can take part (the same again in a loud pair), one for each two
## classes, the upper list's length where holders are made, and each
## round's two deliveries. The op words: CROSS 1, GIVE 2, RECV 4, HOLDER
## 8, UPPER 16, EVEN 32, SEAT 128; a seated receiver reads 132, the
## giver of a crossing with change 3. _carried carries the orders out
## (LiqSettleApply.run, phase 1 for the horizontal fixture, 3 for the
## vertical one) and returns [the cells, the amounts].
##
## The fixture is LiquidTestHelpers' (settle_pair, lay, settle_fields):
## a walled state whose only open cells are the pair's, a = width + 1
## and b beside it (horizontal: a = 5, b = 6, on a floor) or below it
## (vertical: a = 4, b = 7).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

## An eighth of a cell, the spawned particle's amount, 131_072.
const EIGHTH := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const AIR_TYPE := LiquidConstants.TYPE_AIR
const FLUID := LiquidConstants.TYPE_FLUID
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
## S5's quiet speed, 16_384: a pair with a particle at it is loud.
const QUIET := LiquidConstants.QUIET_SPEED_Q
## The tenth substance of _heavy_state's table.
const HEAVY := 9


static func run_tests() -> Array:
	return [
		_test_particle_moves_down_when_it_fits(),
		_test_worked_change(),
		_test_prefix_and_share(),
		_test_pit_rests_under_the_dead_band(),
		_test_dead_band_at_1023_and_1024(),
		_test_pace_by_each_registry_liquid(),
		_test_classes_densest_first(),
		_test_passes_up_the_denser_class_first(),
		_test_change_paced_floor_and_ceiling(),
		_test_compression_alone_in_a_loud_pair(),
		_test_compression_alone_under_a_closed_guard(),
		_test_loud_fall_asks_gravity(),
		_test_plan_reads_guard_and_loudness_once(),
		_test_plan_marks_the_upper_cell_of_a_paced_pair(),
		_test_plan_pair_that_does_not_run_plans_nothing(),
		_test_plan_tally_counts(),
	]


static func _a(s: LiquidState) -> int:
	## Cell a of the fixture's pair, width + 1.
	return s.width + 1


static func _b(s: LiquidState, horizontal: bool) -> int:
	## Cell b of the fixture's pair: a's right neighbour or its lower one.
	return _a(s) + (1 if horizontal else s.width)


static func _lay_rows(s: LiquidState, a: int, b: int, rows_a: Array, rows_b: Array, words: Array) -> void:
	## Lays rows of [substance, kind, amounts] in cell a and then in cell
	## b, the particle indices in the order laid, and stores each of
	## words, [particle, word, value].
	var sides: Array = [rows_a, rows_b]
	for side in range(2):
		var rows: Array = sides[side]
		for row: Array in rows:
			var sub: int = row[0]
			var kind: int = row[1]
			var amounts: Array[int] = []
			amounts.assign(row[2])
			L.lay(s, a if side == 0 else b, sub, kind, amounts)
	for row: Array in words:
		var i: int = row[0]
		var word: int = row[1]
		var value: int = row[2]
		s.set_particle(i, word, value)


static func _stand(horizontal: bool, rows_a: Array, rows_b: Array, words: Array = []) -> LiquidState:
	## The fixture laid from rows (_lay_rows) and this substep's stage 3
	## fields formed over the particles as they lie, the lists among them.
	var s := L.settle_pair(horizontal)
	_lay_rows(s, _a(s), _b(s, horizontal), rows_a, rows_b, words)
	L.settle_fields(s)
	return s


static func _liquid(sub: int, amounts: Array) -> Array:
	## One row of _stand: liquid particles of sub with the given amounts.
	return [sub, LIQUID, amounts]


static func _water(amounts: Array) -> Array:
	## One row of _stand: liquid particles of water.
	return [H.WATER, LIQUID, amounts]


static func _mercury(amounts: Array) -> Array:
	## One row of _stand: liquid particles of mercury.
	return [H.MERCURY, LIQUID, amounts]


static func _eighths(n: int) -> Array:
	## n amounts of an eighth of a cell.
	var amounts: Array = []
	for _k in range(n):
		amounts.append(EIGHTH)
	return amounts


static func _walled(w: int, h: int, p: CellProps) -> LiquidState:
	## A w by h state over the table p with obstacle 1 on its outer ring;
	## no particle, every field 0.
	var s := LiquidState.new(w, h, p.size())
	s.set_substance_table(p)
	for y in range(h):
		for x in range(w):
			if x == 0 or y == 0 or x == w - 1 or y == h - 1:
				s.obstacle[y * w + x] = 1
	return s


static func _heavy_state(horizontal: bool) -> LiquidState:
	## The fixture's shape (4x3 horizontal, 3x4 vertical) over the
	## fixture's table and a tenth substance, Heavy (id 9), a liquid near
	## the top of a carried density: authored at 63_999_999 ppm, density_q
	## floor(63_999_999 * 2^20 / 10^6) = 67_108_862, so its class is
	## 67_108_862 >> 6 = 1_048_575 = 2^20 - 1; its viscosity is mercury's,
	## 157_286: unpaced. No particle; a test of it builds the lists alone
	## and lays what fields it needs by hand.
	var p := L.props()
	p.add_ppm("Heavy", SubstanceDef.Phase.LIQUID, 63_999_999, 33_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 150_000)
	return _walled(4, 3, p) if horizontal else _walled(3, 4, p)


static func _heavy_stand(horizontal: bool, rows_a: Array, rows_b: Array, words: Array = []) -> LiquidState:
	## _heavy_state laid from rows, the lists alone built: on the floor
	## of a horizontal pair no particle is in flight whatever the fields
	## read; a vertical pair's test types its cells by hand.
	var s := _heavy_state(horizontal)
	_lay_rows(s, _a(s), _b(s, horizontal), rows_a, rows_b, words)
	LiqCellLists.run(s)
	return s


static func _orders(s: LiquidState) -> Array:
	## [particle, op word, amount word] of every particle whose op or
	## amount word is not 0, in index order.
	var got: Array = []
	for i in range(s.live):
		var op := LiqSettleOrders.op(s, i)
		var amount := LiqSettleOrders.word(s, i, LiqSettleOrders.AMOUNT)
		if op != 0 or amount != 0:
			got.append([i, op, amount])
	return got


static func _figures(plan: LiqSettlePlan) -> Array:
	## The plan's running figures as it left them: [the class sums of a,
	## of b, the fill of a, of b].
	return [Array(plan.sums_a), Array(plan.sums_b), plan.fill_a, plan.fill_b]


static func _plan(s: LiquidState, horizontal: bool, tally: LiqSettleTally = null) -> LiqSettlePlan:
	## The plan of the fixture's pair over the state as it stands, run.
	var plan := LiqSettlePlan.new(s, _a(s), _b(s, horizontal), horizontal, tally)
	plan.run()
	return plan


static func _planned(s: LiquidState, horizontal: bool) -> Array:
	## The fixture's pair planned: [the orders, the plan's figures, its
	## steps].
	var plan := _plan(s, horizontal)
	return [_orders(s), _figures(plan), plan.steps]


static func _carried(s: LiquidState, horizontal: bool) -> Array:
	## The orders carried out by the apply in the fixture's phase (1
	## horizontal, 3 vertical: the fixture's a is column 1, row 1): [the
	## cell of every particle, the amount of every particle].
	LiqSettleApply.run(s, 1 if horizontal else 3)
	var cells: Array = []
	var amounts: Array = []
	for i in range(s.live):
		cells.append(s.cell_of_particle(i))
		amounts.append(s.particle(i, W_AMOUNT))
	return [cells, amounts]


static func _test_particle_moves_down_when_it_fits() -> Dictionary:
	## 5.10's first line (the design's S16 for the flat law): a lone
	## particle of amount m in a over b, one class: t_g = (FRAC_ONE + m -
	## F_b) / 2 and the interval's top is FRAC_ONE - F_b; the particle
	## crosses whole by the prefix rule when m is at most both, which is
	## m <= FRAC_ONE - F_b: it fits. A vertical pair, b holding seven
	## eighths of water (indices 1 to 7), F_b = 917_504, room 131_072.
	##   - m = 131_072, the room exactly: t_g = (1_048_576 + 131_072 -
	##     917_504) / 2 = 131_072 = the top: t = 131_072 and 0 + 131_072
	##     is no more than it: the particle crosses. Steps: 8 gathered, 1
	##     class, 1 entry walked. Carried out, it stands in b, which is
	##     exactly full.
	##   - m = 131_073, one quantum past the room: t_g = 262_145 / 2 =
	##     131_072 (cut), the top 131_072: the particle would pass t and
	##     stops the walk; rest 131_072 goes to the smallest of b, the
	##     first of seven equal (1): min(131_072, 131_073, 917_504) =
	##     131_072, paced by water to 65_536. It does not cross. Steps:
	##     8 + 1 + 1 + 7. The sums: 65_537 over 983_040.
	##   - m = 131_073 of mercury over seven eighths of mercury: the same
	##     share unpaced, 131_072: the particle keeps 1 q above a full
	##     cell.
	##   - m = 100_000: t_g = (1_048_576 + 100_000 - 917_504) / 2 =
	##     115_536, under the top: the particle crosses.
	## Break: move a whole particle past the optimum (the tree's move:
	## 131_073 q would cross into a cell it does not fit), or refuse a
	## particle that exactly fits.
	var below: Array = _eighths(7)
	var fits := _stand(false, [_water([131_072])], [_water(below)])
	var over := _stand(false, [_water([131_073])], [_water(below)])
	var heavy := _stand(false, [_mercury([131_073])], [_mercury(below)])
	var small := _stand(false, [_water([100_000])], [_water(below)])
	var got: Array = []
	for s: LiquidState in [fits, over, heavy, small]:
		got.append([_planned(s, false), _carried(s, false)])
	var e := EIGHTH
	var expected: Array = [
		[[[[0, 1, 0]], [[0], [1_048_576], 0, 1_048_576], 10], [[7, 7, 7, 7, 7, 7, 7, 7], [e, e, e, e, e, e, e, e]]],
		[[[[0, 2, 65_536], [1, 132, 65_536]], [[65_537], [983_040], 65_537, 983_040], 17], [[4, 7, 7, 7, 7, 7, 7, 7], [65_537, 196_608, e, e, e, e, e, e]]],
		[[[[0, 2, 131_072], [1, 132, 131_072]], [[1], [1_048_576], 1, 1_048_576], 17], [[4, 7, 7, 7, 7, 7, 7, 7], [1, 262_144, e, e, e, e, e, e]]],
		[[[[0, 1, 0]], [[0], [1_017_504], 0, 1_017_504], 10], [[7, 7, 7, 7, 7, 7, 7, 7], [100_000, e, e, e, e, e, e, e]]],
	]
	var ok := got == expected
	var msg := "expected, for a lone particle of 131_072 q, of 131_073 q, of 131_073 q of mercury and of 100_000 q over seven eighths, [[the orders [particle, op, amount], the figures [sums of a, of b, fill of a, of b], the steps], [the cells, the amounts] once carried out] %s; got %s" % [
		str(expected), str(got)]
	return H.result("single_particle_moves_down_when_it_fits", ok, msg)


static func _test_worked_change() -> Dictionary:
	## 5.10's worked change (the design's 6.10): water, a horizontal pair
	## at 600_000 and 400_000 q. a holds four eighths and 75_712 q
	## (indices 0 to 4), b three eighths and 6784 q (5 to 8). t_g =
	## (600_000 - 400_000) / 2 = 100_000, inside [-448_576, 648_576]. The
	## first particle of a, 131_072 q, would pass 100_000 and stops the
	## prefix: nothing crosses whole. It gives to the smallest particle
	## of b, the 6784 q (8): min(100_000, 131_072, 1_041_792) = 100_000,
	## over the dead band, and water's pace halves it: 100_000 * 157_286
	## / 314_572 = 50_000, the tree's figure. Steps: 9 gathered, 1 class,
	## 1 entry of a and 4 of b. The sums: 550_000 beside 450_000. Carried
	## out: 81_072 q and 56_784 q, no particle moved.
	## The same amounts of mercury pass the whole 100_000 q and stand
	## level at 500_000.
	## Break: cross the eighth past the optimum, share the whole optimum
	## whatever the viscosity, give to b's first particle, or leave the
	## sums as they were.
	var in_a: Array = [EIGHTH, EIGHTH, EIGHTH, EIGHTH, 75_712]
	var in_b: Array = [EIGHTH, EIGHTH, EIGHTH, 6784]
	var water := _stand(true, [_water(in_a)], [_water(in_b)])
	var mercury := _stand(true, [_mercury(in_a)], [_mercury(in_b)])
	var got: Array = []
	for s: LiquidState in [water, mercury]:
		got.append([_planned(s, true), _carried(s, true)])
	var e := EIGHTH
	var cells: Array = [5, 5, 5, 5, 5, 6, 6, 6, 6]
	var expected: Array = [
		[[[[0, 2, 50_000], [8, 132, 50_000]], [[550_000], [450_000], 550_000, 450_000], 15], [cells, [81_072, e, e, e, 75_712, e, e, e, 56_784]]],
		[[[[0, 2, 100_000], [8, 132, 100_000]], [[500_000], [500_000], 500_000, 500_000], 15], [cells, [31_072, e, e, e, 75_712, e, e, e, 106_784]]],
	]
	var ok := got == expected
	var msg := "expected, for 600_000 q beside 400_000 q of water and of mercury, [[the orders [particle, op, amount], the figures [sums of a, of b, fill of a, of b], the steps], [the cells, the amounts] once carried out] %s; got %s" % [
		str(expected), str(got)]
	return H.result("single_worked_change", ok, msg)


static func _test_prefix_and_share() -> Dictionary:
	## 5.10's prefix: water, a horizontal pair at 900_000 and 300_000 q.
	## a holds three eighths and 506_784 q (indices 0 to 3), b two
	## eighths and 37_856 q (4 to 6). t_g = (900_000 - 300_000) / 2 =
	## 300_000, inside [-148_576, 748_576]. Two eighths cross (262_144 is
	## no more than 300_000); the third would pass (393_216) and stops
	## the prefix; rest = 37_856 goes to b's smallest, the 37_856 q (6):
	## min(37_856, 131_072, 1_010_720) = 37_856, paced to 37_856 *
	## 157_286 / 314_572 = 18_928. The transfer is 262_144 + 18_928 =
	## 281_072: the sums 618_928 beside 581_072. Steps: 7 gathered, 1
	## class, 3 entries of a and 3 of b. Carried out: particles 0 and 1
	## stand in b, particle 2 holds 112_144 q and particle 6 56_784 q.
	## Break: cross one particle a class, give the remainder from the
	## last particle, or move the sums by the unpaced remainder.
	var s := _stand(true, [_water([EIGHTH, EIGHTH, EIGHTH, 506_784])], [_water([EIGHTH, EIGHTH, 37_856])])
	var got: Array = [_planned(s, true), _carried(s, true)]
	var e := EIGHTH
	var expected: Array = [
		[[[0, 1, 0], [1, 1, 0], [2, 2, 18_928], [6, 132, 18_928]], [[618_928], [581_072], 618_928, 581_072], 14],
		[[6, 6, 5, 5, 6, 6, 6], [e, e, 112_144, 506_784, e, e, 56_784]],
	]
	var ok := got == expected
	var msg := "expected, for 900_000 q beside 300_000 q of water, [[the orders [particle, op, amount], the figures [sums of a, of b, fill of a, of b], the steps], [the cells, the amounts] once carried out] %s; got %s" % [
		str(expected), str(got)]
	return H.result("single_prefix_and_share", ok, msg)


static func _test_pit_rests_under_the_dead_band() -> Dictionary:
	## 5.10's pit (the call C32): a vertical pair whose lower cell is
	## over a cell by less than the dead band rests. Water: a holds an
	## eighth (index 0), room 917_504; b seven eighths (1 to 7) and one
	## more particle (8).
	##   - b 537 q over a cell (its last particle 131_609 q, F_b =
	##     1_049_113). The interval is [-917_504, -537]; t_g = (1_048_576
	##     + 131_072 - 1_049_113) / 2 = 65_267 asks a transfer down and is
	##     held to the interval's nearest point: t = -537. b's first
	##     particle, an eighth, would pass 537 and stops the walk; a's
	##     eighth would receive min(537, 131_072, 917_504) = 537, under
	##     SHARE_MIN_Q = 1024: dropped. No order; the sums stand. Steps: 9
	##     gathered, 1 class, 1 entry of b and 1 of a.
	##   - 1023 q over (the last particle 132_095 q): t = -1023, dropped.
	##   - 1024 q over (132_096 q): t = -1024, at the band: it passes,
	##     paced by water to 512: b's first particle gives and a's
	##     receives, seated. The sums: 131_584 over 1_049_088.
	##   - 1024 q over in mercury: the whole 1024 q pass and the pit
	##     stands exactly full.
	## Break: move a whole particle up past the optimum (the tree's move
	## past the optimum: an eighth leaves the pit), exempt the relief of
	## a cell over a cell from the dead band (the code's `relief`), or
	## test the band after the pace (water's 512 q would be dropped).
	var got: Array = []
	for last: int in [131_609, 132_095, 132_096]:
		got.append(_planned(_stand(false, [_water([EIGHTH])], [_water(_eighths(7) + [last])]), false))
	got.append(_planned(_stand(false, [_mercury([EIGHTH])], [_mercury(_eighths(7) + [132_096])]), false))
	var expected: Array = [
		[[], [[131_072], [1_049_113], 131_072, 1_049_113], 12],
		[[], [[131_072], [1_049_599], 131_072, 1_049_599], 12],
		[[[0, 132, 512], [1, 2, 512]], [[131_584], [1_049_088], 131_584, 1_049_088], 12],
		[[[0, 132, 1024], [1, 2, 1024]], [[132_096], [1_048_576], 132_096, 1_048_576], 12],
	]
	var ok := got == expected
	var msg := "expected, for a lower cell of water 537, 1023 and 1024 q over a cell and of mercury 1024 q over, each [the orders [particle, op, amount], the figures [sums of a, of b, fill of a, of b], the steps] %s; got %s" % [
		str(expected), str(got)]
	return H.result("single_pit_rests_under_the_dead_band", ok, msg)


static func _test_dead_band_at_1023_and_1024() -> Dictionary:
	## S27 with S11: a share under SHARE_MIN_Q = 1024 is dropped, whatever
	## the pace; the band is on the share before the pace. A horizontal
	## pair, one particle a cell (a's is index 0, b's 1), t_g = (F_a -
	## F_b) / 2; the particle of the fuller cell stops the prefix and the
	## other receives. Steps: 2 gathered, 1 class, 1 entry of each cell.
	##   - 202_047 beside 200_000: t = 2047 / 2 = 1023: dropped, in
	##     mercury and in water alike.
	##   - 202_048 beside 200_000: t = 1024: mercury passes 1024 q and
	##     stands level at 201_024; water passes its half, 512 q, which
	##     is under the band and passes all the same.
	##   - 200_000 beside 202_047 of mercury: t = -2047 / 2 = -1023 (cut
	##     toward 0; a floor would give -1024): dropped. Beside 202_048:
	##     1024 q pass from b to a.
	## Break: test the band with <=, test it after the pace (water would
	## rest up to 4095 q off level), or floor a negative optimum.
	var got: Array = []
	for row: Array in [
		[H.MERCURY, 202_047, 200_000], [H.WATER, 202_047, 200_000], [H.MERCURY, 202_048, 200_000], [H.WATER, 202_048, 200_000],
		[H.MERCURY, 200_000, 202_047], [H.MERCURY, 200_000, 202_048],
	]:
		var sub: int = row[0]
		got.append(_planned(_stand(true, [_liquid(sub, [row[1]])], [_liquid(sub, [row[2]])]), true))
	var expected: Array = [
		[[], [[202_047], [200_000], 202_047, 200_000], 5],
		[[], [[202_047], [200_000], 202_047, 200_000], 5],
		[[[0, 2, 1024], [1, 132, 1024]], [[201_024], [201_024], 201_024, 201_024], 5],
		[[[0, 2, 512], [1, 132, 512]], [[201_536], [200_512], 201_536, 200_512], 5],
		[[], [[200_000], [202_047], 200_000, 202_047], 5],
		[[[0, 132, 1024], [1, 2, 1024]], [[201_024], [201_024], 201_024, 201_024], 5],
	]
	var ok := got == expected
	var msg := "expected, for mercury and water 2047 q apart, mercury and water 2048 q apart, and mercury with b the fuller by 2047 and by 2048 q, each [the orders [particle, op, amount], the figures [sums of a, of b, fill of a, of b], the steps] %s; got %s" % [
		str(expected), str(got)]
	return H.result("single_dead_band_at_1023_and_1024", ok, msg)


static func _test_pace_by_each_registry_liquid() -> Dictionary:
	## S27 with S12: a share over the dead band is paced by the giver's
	## substance: the whole when v = max(1, viscosity_q) is at most
	## SHARE_PACE_Q = 157_286, else max(1, share * 157_286 / v), floored
	## (LiqSettleShare.paced_amount). Every liquid of the registry
	## (the substances of SubstanceRegistry.SUBSTANCE_PATHS whose phase
	## is LIQUID, in its order), a horizontal pair over the registry's
	## table, 300_000 q beside 100_000 q, one particle a cell: t = 100_000,
	## a's particle stops the prefix and gives min(100_000, 300_000,
	## 948_576) = 100_000 before the pace:
	##   water, v = 314_572 = 2 * 157_286: 50_000;
	##   hot water, v = floor(250_000 * 2^20 / 10^6) = 262_144:
	##     15_728_600_000 / 262_144 = 59_999 (.85);
	##   mercury, v = 157_286: the whole, 100_000;
	##   oil, v = floor(700_000 * 2^20 / 10^6) = 734_003: 15_728_600_000
	##     / 734_003 = 21_428 (.5);
	##   acid, v = floor(400_000 * 2^20 / 10^6) = 419_430: 15_728_600_000
	##     / 419_430 = 37_499 (.9).
	## And with b the fuller, 100_000 q beside 300_000 q: t = -100_000 and
	## the same amounts pass from b's particle to a's.
	## Break: pace by a fixed liquid's viscosity, pace every liquid, or
	## leave the pace out.
	var registry := load("res://src/substance/substance_registry.gd")
	var defs: Array = [null]
	for path: String in registry.SUBSTANCE_PATHS:
		defs.append(load(path) as SubstanceDef)
	var p := CellProps.from_substances(defs)
	var got: Array = []
	for id in range(1, defs.size()):
		var def: SubstanceDef = defs[id]
		if def.phase != SubstanceDef.Phase.LIQUID:
			continue
		var row: Array = [def.substance_name, p.viscosity_q[id]]
		for amounts: Array in [[300_000, 100_000], [100_000, 300_000]]:
			var s := _walled(4, 3, p)
			_lay_rows(s, _a(s), _b(s, true), [_liquid(id, [amounts[0]])], [_liquid(id, [amounts[1]])], [])
			L.settle_fields(s)
			_plan(s, true)
			row.append(_orders(s))
		got.append(row)
	var expected: Array = [
		["Water", 314_572, [[0, 2, 50_000], [1, 132, 50_000]], [[0, 132, 50_000], [1, 2, 50_000]]],
		["Hot Water", 262_144, [[0, 2, 59_999], [1, 132, 59_999]], [[0, 132, 59_999], [1, 2, 59_999]]],
		["Mercury", 157_286, [[0, 2, 100_000], [1, 132, 100_000]], [[0, 132, 100_000], [1, 2, 100_000]]],
		["Oil", 734_003, [[0, 2, 21_428], [1, 132, 21_428]], [[0, 132, 21_428], [1, 2, 21_428]]],
		["Acid", 419_430, [[0, 2, 37_499], [1, 132, 37_499]], [[0, 132, 37_499], [1, 2, 37_499]]],
	]
	var ok := got == expected
	var msg := "expected, for every liquid of the registry, [its name, its viscosity_q, the orders [particle, op, amount] of 300_000 q beside 100_000 q, those of 100_000 q beside 300_000 q] %s; got %s" % [
		str(expected), str(got)]
	return H.result("single_pace_by_each_registry_liquid", ok, msg)


static func _classes_scene(words: Array = []) -> LiquidState:
	## A horizontal pair of two classes: a holds two eighths of mercury
	## (indices 0, 1) and three of water (2 to 4), 655_360 q; b one eighth
	## of water (5). Mercury is class 0 and water class 1.
	return _stand(true, [_mercury(_eighths(2)), _water(_eighths(3))], [_water(_eighths(1))], words)


static func _test_classes_densest_first() -> Dictionary:
	## S27: the classes are planned densest first, each on the sums and
	## fills the transfers before it left. The scene is _classes_scene's.
	## Mercury first, on the pair as found. D_a = 221_184 * 2 * 262_144 +
	## 2 * 16_384 * 393_216 and D_b = 2 * 16_384 * 131_072, so D_a - D_b =
	## 221_184 * 524_288 + 32_768 * 262_144 and t_g = that / (4 *
	## 221_184) = 131_072 + 8_589_934_592 / 884_736 = 131_072 + 9709
	## (.03) = 140_781, inside [-393_216, 917_504]. The first eighth
	## crosses; the second would pass (262_144) and stops the walk; rest
	## = 9709: no mercury in b, and under SIZE_MIN_Q no crossing with
	## change: the transfer is 131_072. The sums: a mercury 131_072,
	## water 393_216 (524_288); b mercury 131_072, water 131_072
	## (262_144).
	## Water second, on those sums: D_a = 16_384 * (2 * 131_072 + 2 *
	## 393_216) = 16_384 * 1_048_576 and D_b = 16_384 * (2 * 131_072 + 2 *
	## 131_072) = 16_384 * 524_288: t_g = 524_288 / 4 = 131_072, inside
	## [-524_288, 786_432]. The first eighth of water (2) crosses and the
	## second stops the walk with nothing left. Both cells stand at
	## 393_216 q with one eighth of mercury each.
	## Steps: 6 gathered; mercury: 1, 2 entries of a, 1 of b; water: 1, 4
	## entries of a (the two of mercury are walked past): 15. Then the
	## exchange step, the pair being of two classes: 6 for the amounts
	## that can take part and 1 for the class pair, whose g is 0, the
	## mercury standing level at 131_072 q a cell: 22.
	## On the sums as found water would read D_a = 16_384 * (2 * 262_144 +
	## 2 * 393_216) and D_b = 16_384 * 262_144: t_g = 1_048_576 / 4 =
	## 262_144, and two eighths of water would cross.
	## Break: plan the lightest class first, plan every class on the sums
	## as the phase found them, or move the sums of the wrong class.
	var s := _classes_scene()
	var got: Array = [_planned(s, true), _carried(s, true)[0]]
	var expected: Array = [
		[[[0, 1, 0], [2, 1, 0]], [[131_072, 262_144], [131_072, 262_144], 393_216, 393_216], 22],
		[6, 5, 6, 5, 5, 6],
	]
	var ok := got == expected
	var msg := "expected, for two eighths of mercury and three of water beside one of water, [[the orders [particle, op, amount], the figures [sums of a, of b, fill of a, of b], the steps], the cells once carried out] %s; got %s" % [
		str(expected), str(got)]
	return H.result("single_classes_densest_first", ok, msg)


static func _test_passes_up_the_denser_class_first() -> Dictionary:
	## S27: the classes are asked densest first whatever the way: where
	## the lower cell of a vertical pair stands over a cell, the relief
	## passes up the densest class that can give (the code as measured;
	## its switch that asks the lightest first, `relieflight`, is off).
	## a holds six eighths of water (indices 0 to 5), 262_144 q under a
	## cell; b an eighth of mercury (6) and eight of water (7 to 14),
	## 131_072 q over. Mercury is class 0 and water class 1; the pair is
	## paced, so a's six are marked UPPER (16).
	##   - Mercury: the interval is [-262_144, -131_072]. D_a = 221_184 *
	##     2 * 1_048_576 + 2 * 16_384 * 786_432 and D_b = 221_184 * 2 *
	##     131_072 + 2 * 16_384 * 1_048_576: t_g = (221_184 * 1_835_008 -
	##     32_768 * 262_144) / 884_736 = 458_752 - 9709 (.03) = 449_042,
	##     held to the interval's top: 131_072 q b to a. b's eighth of
	##     mercury crosses whole (9 entries: no particle stops the
	##     walk), up into the cell of water. The sums: a mercury 131_072,
	##     water 786_432 (917_504); b water 1_048_576, exactly full.
	##   - Water, on those: the interval is [-131_072, 0]; D_a = 16_384 *
	##     (2 * 1_048_576 + 2 * 131_072 + 2 * 786_432) and D_b = 16_384 *
	##     2 * 1_048_576: t_g = 1_835_008 / 4 = 458_752, held to 0:
	##     nothing.
	##   Steps: 15 gathered; mercury 1 and 9; water 1: 26. The exchange
	##   step: 15 for the amounts that can take part and 1 for the class
	##   pair: mercury would pass down (g = 409_600 * (0 - 131_072 -
	##   1_048_576) < 0) and a's list holds none (the particle that
	##   crosses stands in b's list, with its order): nothing wanted: 42.
	##   Carried out, the mercury particle stands in a.
	## Break: ask the lightest class first for a relief up (the first
	## eighth of b's water, 7, would cross and the mercury stay), or ask
	## the classes on the sums as found (water would be asked 131_072 q
	## up as well: two particles cross and b stands under a cell).
	var s := _stand(false, [_water(_eighths(6))], [_mercury(_eighths(1)), _water(_eighths(8))])
	var got: Array = [_planned(s, false), _carried(s, false)[0]]
	var expected: Array = [
		[
			[[0, 16, 0], [1, 16, 0], [2, 16, 0], [3, 16, 0], [4, 16, 0], [5, 16, 0], [6, 1, 0]],
			[[131_072, 786_432], [0, 1_048_576], 917_504, 1_048_576], 42,
		],
		[4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7],
	]
	var ok := got == expected
	var msg := "expected, for six eighths of water over an eighth of mercury and eight of water, [[the orders [particle, op, amount], the figures [sums of a, of b, fill of a, of b], the steps], the cells once carried out] %s; got %s" % [
		str(expected), str(got)]
	return H.result("single_passes_up_the_denser_class_first", ok, msg)


static func _test_change_paced_floor_and_ceiling() -> Dictionary:
	## S27 on a crossing with change (S28): the remainder is paced by the
	## giver's substance like a share, and is dropped as well when, after
	## the pace, it is under SIZE_MIN_Q = 16_384 or the taker would pass
	## SHARE_CEIL_Q = 1_048_576. A horizontal pair; a holds two particles
	## of one key (indices 0, 1); b nothing, or one particle (2) of the
	## same substance that names ash as its first solute: another key of
	## the same class, so that b holds no receiver.
	##   - Water, 300_000 q and 150_000 q beside an empty cell: t_g =
	##     450_000 / 2 = 225_000. The first particle stops the prefix; no
	##     receiver; the change would be 300_000 - 225_000 = 75_000 q to
	##     particle 1 (225_000, under the ceiling). The remainder is paced
	##     to 112_500; the taker would hold 150_000 + 300_000 - 112_500 =
	##     337_500: the stopper crosses and gives 300_000 - 112_500 =
	##     187_500 q (op CROSS | GIVE = 3; the taker RECV = 4, unseated).
	##     The sums: 337_500 beside 112_500. Steps: 2 gathered, 1 class, 1
	##     entry, none of b, 2 more of a. Carried out: particle 0 stands
	##     in b with 112_500 q.
	##   - Mercury, the same: the remainder unpaced, 225_000: the stopper
	##     gives 75_000 q and both cells stand at 225_000.
	##   - The floor. Water beside 410_000 q of the other key: t_g =
	##     40_000 / 2 = 20_000, a remainder of 20_000, over SIZE_MIN_Q, so
	##     the delivery forms the change; paced it is 10_000, under it:
	##     dropped, no order. Beside 384_464 q: t_g = 65_536 / 2 = 32_768,
	##     paced 16_384, at the floor: the stopper gives 300_000 - 16_384
	##     = 283_616 q. Beside 384_465 q: t_g = 65_535 / 2 = 32_767, paced
	##     32_767 * 157_286 / 314_572 = 16_383 (.5): dropped. Mercury
	##     beside 410_000 q: 20_000 unpaced passes, the stopper giving
	##     280_000 q. Steps: 3 gathered, 1 class, 1 entry of a, 1 of b, 2
	##     more of a.
	##   - The ceiling. Water, 600_000 q and 548_576 q (a 100_000 q over
	##     a cell) beside 748_576 q of the other key: the interval is
	##     [100_000, 300_000] and t_g = 400_000 / 2 = 200_000. The change
	##     would be 400_000 q and the taker has the room for it (948_576),
	##     so the delivery forms it; paced, the remainder is 100_000 and
	##     the taker would hold 548_576 + 600_000 - 100_000 = 1_048_576:
	##     at the ceiling, it stands: the stopper gives 500_000 q. With
	##     548_577 q in its place (beside 748_577 q, t_g again 200_000):
	##     1_048_577, past the ceiling: dropped, no order.
	## Break: pass the remainder unpaced (water's stopper would give
	## 75_000 q), test the floor before the pace alone, test the taker's
	## room on the unpaced change alone, or cross the stopper when its
	## change is dropped.
	var two: Array = [300_000, 150_000]
	var ash: Array = [[2, W_SOLUTE_A, H.ASH]]
	var water_alone := _stand(true, [_water(two)], [])
	var mercury_alone := _stand(true, [_mercury(two)], [])
	var passes: Array = []
	for s: LiquidState in [water_alone, mercury_alone]:
		passes.append([_planned(s, true), _carried(s, true)])
	var floors: Array = []
	for row: Array in [[H.WATER, 410_000], [H.WATER, 384_464], [H.WATER, 384_465], [H.MERCURY, 410_000]]:
		var sub: int = row[0]
		floors.append(_planned(_stand(true, [_liquid(sub, two)], [_liquid(sub, [row[1]])], ash), true))
	var ceilings: Array = []
	for taker: int in [548_576, 548_577]:
		var s := _stand(true, [_water([600_000, taker])], [_water([taker + 200_000])], ash)
		ceilings.append([_planned(s, true), _carried(s, true)])
	var got: Array = [passes, floors, ceilings]
	var expected: Array = [
		[
			[[[[0, 3, 187_500], [1, 4, 187_500]], [[337_500], [112_500], 337_500, 112_500], 6], [[6, 5], [112_500, 337_500]]],
			[[[[0, 3, 75_000], [1, 4, 75_000]], [[225_000], [225_000], 225_000, 225_000], 6], [[6, 5], [225_000, 225_000]]],
		],
		[
			[[], [[450_000], [410_000], 450_000, 410_000], 8],
			[[[0, 3, 283_616], [1, 4, 283_616]], [[433_616], [400_848], 433_616, 400_848], 8],
			[[], [[450_000], [384_465], 450_000, 384_465], 8],
			[[[0, 3, 280_000], [1, 4, 280_000]], [[430_000], [430_000], 430_000, 430_000], 8],
		],
		[
			[[[[0, 3, 500_000], [1, 4, 500_000]], [[1_048_576], [848_576], 1_048_576, 848_576], 8], [[6, 5, 6], [100_000, 1_048_576, 748_576]]],
			[[[], [[1_148_577], [748_577], 1_148_577, 748_577], 8], [[5, 5, 6], [600_000, 548_577, 748_577]]],
		],
	]
	var ok := got == expected
	var msg := "expected [a crossing with change beside an empty cell in water and in mercury, each [[orders, figures, steps], [cells, amounts] carried out]; the floor: water beside 410_000, 384_464 and 384_465 q of another key and mercury beside 410_000 q, each [orders, figures, steps]; the ceiling: a taker of 548_576 and of 548_577 q, each [[orders, figures, steps], [cells, amounts]]] %s; got %s" % [
		str(expected), str(got)]
	return H.result("single_change_paced_floor_and_ceiling", ok, msg)


static func _test_compression_alone_in_a_loud_pair() -> Dictionary:
	## S27 with S5 and S31: in a loud pair (any live particle of the two
	## cells at QUIET_SPEED_Q = 16_384 or more on an axis) the single
	## transfers ask the compression point alone: t_g reads 0 and is held
	## to the interval, so nothing passes but what relieves a cell over a
	## cell. Water, a horizontal pair.
	##   - Level. a holds three eighths (indices 0 to 2), b one (3) at
	##     vel_x 16_384. The interval [-655_360, 917_504] holds 0: t = 0,
	##     no order. Steps: 4 gathered, 1 class. At vel_x 16_383 the pair
	##     is quiet: t_g = (393_216 - 131_072) / 2 = 131_072 and the first
	##     eighth crosses (the second stops the walk, nothing left): 4 +
	##     1 + 2 steps.
	##   - Relief. a holds nine eighths (0 to 8), 131_072 q over a cell; b
	##     one (9) at vel_y -16_384. The interval is [131_072, 917_504]
	##     and 0 is held to its lower end: t = 131_072, the excess and no
	##     more: one eighth crosses and a stands exactly full (10 + 1 + 2
	##     steps). At vel_y -16_383 the pair is quiet: t_g = (1_179_648 -
	##     131_072) / 2 = 524_288: four eighths cross and the cells stand
	##     level at 655_360 (10 + 1 + 5 steps).
	## Break: ask gravity in a loud pair (a pour would be levelled under
	## the stream), or pass nothing in one (a cell over a cell would stay
	## so while the pool moves).
	var level_a: Array = [_water(_eighths(3))]
	var over_a: Array = [_water(_eighths(9))]
	var one: Array = [_water(_eighths(1))]
	var got: Array = [
		_planned(_stand(true, level_a, one, [[3, W_VEL_X, QUIET]]), true), _planned(_stand(true, level_a, one, [[3, W_VEL_X, QUIET - 1]]), true),
		_planned(_stand(true, over_a, one, [[9, W_VEL_Y, -QUIET]]), true), _planned(_stand(true, over_a, one, [[9, W_VEL_Y, -QUIET + 1]]), true),
	]
	var expected: Array = [
		[[], [[393_216], [131_072], 393_216, 131_072], 5],
		[[[0, 1, 0]], [[262_144], [262_144], 262_144, 262_144], 7],
		[[[0, 1, 0]], [[1_048_576], [262_144], 1_048_576, 262_144], 13],
		[[[0, 1, 0], [1, 1, 0], [2, 1, 0], [3, 1, 0]], [[655_360], [655_360], 655_360, 655_360], 16],
	]
	var ok := got == expected
	var msg := "expected, for three eighths beside one that moves at 16_384 and at 16_383, and nine eighths beside one that moves at -16_384 and at -16_383 on y, each [the orders [particle, op, amount], the figures [sums of a, of b, fill of a, of b], the steps] %s; got %s" % [
		str(expected), str(got)]
	return H.result("single_compression_alone_in_a_loud_pair", ok, msg)


static func _test_compression_alone_under_a_closed_guard() -> Dictionary:
	## S27 with N5: where the gravity guard is closed the optimum's t_g
	## reads 0, as in a loud pair, and the transfer is held to the
	## interval that relieves the cell over a cell; the plan counts the
	## pair in the tally's passes_closed. Heavy (class 2^20 - 1 =
	## 1_048_575, unpaced; _heavy_state), a horizontal pair on a floor: a
	## holds 900_000 q (index 0) and 400_000 q (1), 251_424 q over a
	## cell; b 700_000 q (2), 348_576 q under. The guard: (1_048_575 *
	## 900_000 >> 20) + 1 = 900_000, times 1_048_576 + 1_300_000 +
	## 900_000 = 3_248_576: 2_923_718_400_000, past 2^40 =
	## 1_099_511_627_776: closed. The interval is [251_424, 348_576] and
	## 0 is held to its lower end: t = 251_424. The 900_000 q stops the
	## prefix and gives min(251_424, 900_000, 348_576) = 251_424 to b's
	## particle, unpaced: a stands exactly full, b at 951_424. Steps: 3
	## gathered, 1 class, 1 entry of each cell.
	## The same amounts of mercury are an open pair ((221_184 * 900_000
	## >> 20) + 1 = 189_844, times 3_248_576: 616_722_662_144, under
	## 2^40): t_g = (1_300_000 - 700_000) / 2 = 300_000, inside the
	## interval: 300_000 q pass and both cells stand at 1_000_000.
	## Break: form gravity under a closed guard (a product past 2^62), or
	## pass nothing where the guard is closed.
	var got: Array = []
	for sub: int in [HEAVY, H.MERCURY]:
		var s := _heavy_stand(true, [_liquid(sub, [900_000, 400_000])], [_liquid(sub, [700_000])])
		var tally := LiqSettleTally.new()
		var plan := _plan(s, true, tally)
		got.append([plan.gravity, _orders(s), _figures(plan), plan.steps, tally.passes_closed])
	var expected: Array = [
		[false, [[0, 2, 251_424], [2, 132, 251_424]], [[1_048_576], [951_424], 1_048_576, 951_424], 6, 1],
		[true, [[0, 2, 300_000], [2, 132, 300_000]], [[1_000_000], [1_000_000], 1_000_000, 1_000_000], 6, 0],
	]
	var ok := got == expected
	var msg := "expected, for 900_000 and 400_000 q beside 700_000 q of Heavy and of mercury, [the guard, the orders [particle, op, amount], the figures [sums of a, of b, fill of a, of b], the steps, the tally's passes_closed] %s; got %s" % [
		str(expected), str(got)]
	return H.result("single_compression_alone_under_a_closed_guard", ok, msg)


static func _fall_scene(speed: int) -> LiquidState:
	## A vertical pair of two liquids: a holds an eighth of mercury (index
	## 0) and four of water (1 to 4), 655_360 q, typed FLUID; b five
	## eighths of water (5 to 9), the last of them at vel_x `speed`.
	return _stand(false, [_mercury(_eighths(1)), _water(_eighths(4))], [_water(_eighths(5))], [[9, W_VEL_X, speed]])


static func _fall_row(s: LiquidState, horizontal: bool) -> Array:
	## [the type of the fixture's cell a, whether the plan asked gravity
	## by S31's third clause, the orders, the figures, the steps].
	var plan := _plan(s, horizontal)
	return [s.type[_a(s)], plan.falls, _orders(s), _figures(plan), plan.steps]


static func _test_loud_fall_asks_gravity() -> Dictionary:
	## S31's third clause as the single transfers read it (the code's
	## `liqfall`): a loud vertical pair whose guard N5 is open, whose
	## upper cell is typed FLUID and whose particles that are no gas are
	## of two classes or more asks its single transfers with gravity, as
	## a quiet pair does. The scene is _fall_scene's, loud by b's last
	## particle. Being vertical and of two classes it is a paced pair, so
	## a's five particles are marked UPPER (16; a's row, 1, is odd).
	##   - As it stands. Mercury: D_a = 221_184 * (2 * 1_048_576 + 2 *
	##     131_072) + 2 * 16_384 * 524_288, D_b = 2 * 16_384 * 655_360;
	##     t_g = (221_184 * 2_359_296 - 32_768 * 131_072) / 884_736 =
	##     589_824 - 4854 (.5) = 584_969, held to the interval's top,
	##     1_048_576 - 655_360 = 393_216. The eighth of mercury crosses
	##     (17) and no mercury is left to give. Water, on the sums that
	##     leaves (a: 0 and 524_288; b: 131_072 and 655_360): D_a =
	##     16_384 * (2 * 1_048_576 + 2 * 524_288), D_b = 16_384 * (2 *
	##     131_072 + 2 * 655_360): t_g = 1_572_864 / 4 = 393_216, held to
	##     the top, 1_048_576 - 786_432 = 262_144: two eighths cross (17)
	##     and the third stops the walk with nothing left. b stands
	##     exactly full. Steps: 10 gathered; 1 and 5 entries; 1 and 4:
	##     21. The exchange step (the guard is open): 10 for the amounts
	##     that can take part and, the pair being loud, 10 more; 1 for
	##     the class pair: mercury would pass down (g = 409_600 *
	##     (131_072 - 0 - 1_048_576) < 0) and a holds none without an
	##     order: nothing wanted: 42.
	##   - Quiet (the last particle at 16_383): the same orders by the
	##     quiet pair's own reading; the clause is not what asked. The
	##     exchange step: 10 + 1: 32.
	##   - The upper cell typed AIR (set by hand on the loud scene): the
	##     clause fails: compression alone, and with no cell over a cell
	##     nothing passes. Steps: 10 + 2. The exchange step, which a loud
	##     pair has as a quiet one (S31's first clause): 10 + 10 + 1;
	##     mercury would pass down, 131_072 q (t_max), the gain 5056:
	##     the exchange is wanted and the mercury particle made a holder
	##     (16 + 8 = 24; 5 entries); it is not due, gives nothing (5
	##     entries of a, 5 of b) and no water may cross whole (5 of b, 5
	##     of a): 0 against 131_072: no exchange: 58. (The pace suite
	##     derives such a round: pace_holders_and_gain.)
	##   - Horizontal: _classes_scene (a typed FLUID at 655_360 q) with
	##     b's particle at 16_384: nothing passes though a quiet pair
	##     would level (single_classes_densest_first). Steps: 6 + 2; no
	##     pace, no mark. The exchange step: 6 + 6 + 1: mercury would
	##     pass a to b against b's water, and b's one particle moves
	##     against the way b to a (S31's second clause): none can take
	##     part: 21.
	##   - One class and a gas. a holds five eighths of water (0 to 4) and
	##     1000 q of steam as gas (5), 656_360 q, FLUID; b five eighths of
	##     water (6 to 10), the last at 16_384. The pair's classes are two
	##     (water and steam, class 629 >> 6 = 9) and its particles that
	##     are no gas are of one: the clause fails, nothing passes; the
	##     six of a are marked. Steps: 11 + 2. (Counting the gas, three
	##     eighths of water would cross.) The exchange step: 11 + 11 + 1:
	##     water would pass down against steam, and a gas beside a liquid
	##     takes no part: 36.
	##   - The guard closed. Heavy, a vertical pair typed FLUID by hand: a
	##     holds 900_000 q of Heavy (0) and 100_000 q of water (1), b
	##     600_000 q of water (2) at 16_384. The guard: 900_000 *
	##     (1_048_576 + 1_000_000 + 900_000), past 2^40: closed, so the
	##     clause fails and nothing passes; the two of a are marked.
	##     Steps: 3 + 2; a closed guard plans no exchange.
	## Break: leave a loud pair of two liquids to compression alone (the
	## denser liquid thrown up by the substep's motion is never brought
	## down), count a pocket's gas as a second class, ask in a horizontal
	## pair or under an AIR cell, or ask under a closed guard.
	var loud := _fall_scene(QUIET)
	var quiet := _fall_scene(QUIET - 1)
	var air := _fall_scene(QUIET)
	air.type[_a(air)] = AIR_TYPE
	var flat := _classes_scene([[5, W_VEL_X, QUIET]])
	var gas := _stand(false, [_water(_eighths(5)), [H.STEAM, GAS, [1000]]], [_water(_eighths(5))], [[10, W_VEL_X, QUIET]])
	var closed := _heavy_stand(false, [_liquid(HEAVY, [900_000]), _water([100_000])], [_water([600_000])], [[2, W_VEL_X, QUIET]])
	closed.type[_a(closed)] = FLUID
	closed.type[_b(closed, false)] = FLUID
	var got: Array = [
		_fall_row(loud, false), _fall_row(quiet, false), _fall_row(air, false), _fall_row(flat, true), _fall_row(gas, false),
		_fall_row(closed, false),
	]
	var fallen: Array = [[0, 17, 0], [1, 17, 0], [2, 17, 0], [3, 16, 0], [4, 16, 0]]
	var marked: Array = [[0, 16, 0], [1, 16, 0], [2, 16, 0], [3, 16, 0], [4, 16, 0]]
	var held: Array = [[0, 24, 0], [1, 16, 0], [2, 16, 0], [3, 16, 0], [4, 16, 0]]
	var expected: Array = [
		[FLUID, true, fallen, [[0, 262_144], [131_072, 917_504], 262_144, 1_048_576], 42],
		[FLUID, false, fallen, [[0, 262_144], [131_072, 917_504], 262_144, 1_048_576], 32],
		[AIR_TYPE, false, held, [[131_072, 524_288], [0, 655_360], 655_360, 655_360], 58],
		[FLUID, false, [], [[262_144, 393_216], [0, 131_072], 655_360, 131_072], 21],
		[FLUID, false, marked + [[5, 16, 0]], [[655_360, 1000], [655_360, 0], 656_360, 655_360], 36],
		[FLUID, false, [[0, 16, 0], [1, 16, 0]], [[900_000, 100_000], [0, 600_000], 1_000_000, 600_000], 5],
	]
	var ok := got == expected
	var msg := "expected, for a loud vertical pair of two liquids, the same quiet, under an AIR cell, a loud horizontal pair, one liquid and a gas, and a closed guard, each [a's type, whether the clause asked gravity, the orders [particle, op, amount], the figures [sums of a, of b, fill of a, of b], the steps] %s; got %s" % [
		str(expected), str(got)]
	return H.result("single_loud_fall_asks_gravity", ok, msg)


static func _test_plan_reads_guard_and_loudness_once() -> Dictionary:
	## S26, "What a plan reads once": whether the pair is loud and whether
	## N5's guard is open are read on the pair as the phase found it and
	## serve every transfer of the pair; they are not formed again from
	## what the plan's own transfers leave.
	## The guard. Heavy (class 1_048_575) and water, a horizontal pair: a
	## holds Heavy of 400_000 q (index 0) and 450_000 q (1); b water of
	## four eighths and 75_712 q (2 to 6), 600_000 q. The largest amount
	## is 450_000: (1_048_575 * 450_000 >> 20) + 1 = 450_000, and the
	## guard is open while 450_000 * (1_048_576 + the larger fill +
	## 450_000) is under 2^40 = 1_099_511_627_776. As found the larger
	## fill is 850_000: 450_000 * 2_348_576 = 1_056_859_200_000: open.
	##   - Heavy: D_a = 1_048_575 * 1_700_000, D_b = 2 * 16_384 * 600_000;
	##     t_g = (1_782_577_500_000 - 19_660_800_000) / 4_194_300 =
	##     420_312 (.5), inside [-198_576, 448_576]. The 400_000 q
	##     crosses; the 450_000 q would pass (850_000) and stops the
	##     walk; rest = 20_312: no Heavy in b and none left in a to take
	##     a change: the transfer is 400_000. The fills: 450_000 beside
	##     1_000_000.
	##   - A guard formed anew there would read 450_000 * 2_498_576 =
	##     1_124_359_200_000: closed, and water would be asked the
	##     compression point alone, 0 inside [-598_576, 48_576]: nothing.
	##   - Water under the guard as found: D_a = 16_384 * 900_000, D_b =
	##     16_384 * 2_000_000: t_g = -1_100_000 / 4 = -275_000, inside the
	##     interval: b gives. Two eighths cross (2, 3: 262_144); the third
	##     would pass and stops the walk; rest = 12_856 finds no water in
	##     a and is under SIZE_MIN_Q: the transfer is 262_144. The sums:
	##     a Heavy 450_000, water 262_144; b Heavy 400_000, water 337_856.
	##   Steps: 7 gathered; Heavy: 1, 2 entries of a, 5 of b, 2 more of a;
	##   water: 1, 3 entries of b, 2 of a: 23.
	##   - The exchange step, under the guard as found: 7 for the
	##     amounts that can take part, 1 for the class pair. On the sums
	##     the transfers left, g = h * (400_000 - 450_000) < 0: Heavy
	##     would pass a to b, 50_000 / 2 = 25_000 q. Heavy out of a: the
	##     400_000 q is passed over for its order and the 450_000 q
	##     stops; b's list holds no Heavy and a no other without an
	##     order: 0 (2 entries of a, 5 of b, 2 of a). Water out of b: the
	##     two with an order are passed over and the third stops; a's
	##     list holds no water; a crossing with change is found (3 of b,
	##     2 of a, 5 of b). 0 against 25_000: no exchange: 50.
	## The quiet gate. Mercury and water, a horizontal pair: a holds an
	## eighth of mercury at vel_x 16_384 (0) and eight of water (1 to 8),
	## 131_072 q over a cell; b two eighths of water (9, 10). The pair is
	## loud. Mercury: 0 held to [131_072, 786_432]: t = 131_072 and the
	## eighth of mercury, the pair's one moving particle, crosses. Water,
	## on a exactly full: 0 inside [0, 655_360]: nothing, the pair being
	## loud as the phase found it. (Read again without the particle the
	## plan has just ordered across, which the apply seats, the pair
	## would be quiet and water's t_g = (2 * 1_048_576 - 2 * 131_072 - 2 *
	## 262_144) / 4 = 327_680 would cross two eighths and share.) Steps:
	## 11 gathered; mercury: 1 and 9 entries; water: 1: 22. The exchange
	## step: 11 for the amounts that can take part and, the pair being
	## loud as found, 11 more; 1 for the class pair: on the sums the
	## transfer left water would pass a to b against mercury (g = 409_600
	## * 131_072 > 0) and b's list holds no mercury: nothing wanted: 45.
	## Break: form the guard from the plan's running fills, or the quiet
	## gate from the particles that hold no order.
	var heavy := _heavy_stand(true, [_liquid(HEAVY, [400_000, 450_000])], [_water(_eighths(4) + [75_712])])
	var heavy_plan := _plan(heavy, true)
	var loud := _stand(true, [_mercury(_eighths(1)), _water(_eighths(8))], [_water(_eighths(2))], [[0, W_VEL_X, QUIET]])
	var loud_plan := _plan(loud, true)
	var got: Array = [
		[
			LiqSettlePotential.guard_open(450_000, 1_048_575, 850_000), LiqSettlePotential.guard_open(450_000, 1_048_575, 1_000_000),
			heavy_plan.gravity, _orders(heavy), _figures(heavy_plan), heavy_plan.steps,
		],
		[loud_plan.pair != null and loud_plan.pair.loud, _orders(loud), _figures(loud_plan), loud_plan.steps],
	]
	var expected: Array = [
		[true, false, true, [[0, 1, 0], [2, 1, 0], [3, 1, 0]], [[450_000, 262_144], [400_000, 337_856], 712_144, 737_856], 50],
		[true, [[0, 1, 0]], [[0, 1_048_576], [131_072, 262_144], 1_048_576, 393_216], 45],
	]
	var ok := got == expected
	var msg := "expected [[the guard on the fills as found, on the fills the first class leaves, the plan's guard, the orders [particle, op, amount], the figures [sums of a, of b, fill of a, of b], the steps] of Heavy beside water, [loud, the orders, the figures, the steps] of a pair whose one moving particle crosses] %s; got %s" % [
		str(expected), str(got)]
	return H.result("plan_reads_guard_and_loudness_once", ok, msg)


static func _upper_rows(s: LiquidState, a: int, b: int, horizontal: bool) -> Array:
	## The plan of the pair (a, b) run on s: [the orders, the steps].
	var plan := LiqSettlePlan.new(s, a, b, horizontal)
	plan.run()
	return [_orders(s), plan.steps]


static func _test_plan_marks_the_upper_cell_of_a_paced_pair() -> Dictionary:
	## S26's order words for the sink pace (S30), written at the plan's
	## start as the code writes them: in a vertical pair of more than one
	## class (the pair's sink) every live particle of the upper cell, the
	## ones that take no part among them, is marked UPPER (16), with EVEN
	## (32) when the upper cell's row is even. No other pair marks.
	## The pair at rest: a holds four eighths of water (indices 0 to 3)
	## and 1000 q of steam as gas (4), which takes no part beside a
	## liquid; b eight eighths of mercury (5 to 12), exactly full.
	## Classes: mercury, water, steam. With b full the interval's top is
	## 0 and each class's t_g is above it (mercury's (2 * 16_384 * 524_288
	## + 2 * 9 * 1000) / 884_736 = 19_418; water's and the steam's, on a
	## column standing over full mercury, larger): every t is 0. Steps:
	## 13 gathered, 3 classes; the exchange step: 13 for the amounts that
	## can take part and 3 class pairs, none wanted (mercury and water: g
	## = 0, the mercury filling b; with the steam, which takes no part,
	## no amount can pass): 32.
	##   - The fixture's pair, a in row 1: the five of a read 16.
	##   - The same particles in a 3 by 5 state, a = 7 in row 2 over b =
	##     10: the five read 48.
	##   - Water alone, four eighths over eight: one class, no mark (12 +
	##     1 steps; the interval's top is 0 and t_g above it).
	##   - A horizontal pair of two classes, an eighth of mercury and one
	##     of water in each cell: level (each class's slopes are equal: t
	##     = 0), no mark (4 + 2 steps; the exchange step 4 + 1, g = 0:
	##     11).
	## Break: mark in every pair, leave out the particles that take no
	## part, mark b's particles, or read the row's parity off b.
	var upper: Array = [_water(_eighths(4)), [H.STEAM, GAS, [1000]]]
	var full: Array = [_mercury(_eighths(8))]
	var odd := _stand(false, upper, full)
	var even := L.state(3, 5)
	_lay_rows(even, 7, 10, upper, full, [])
	L.settle_fields(even)
	var one := _stand(false, [_water(_eighths(4))], [_water(_eighths(8))])
	var level: Array = [_mercury(_eighths(1)), _water(_eighths(1))]
	var flat := _stand(true, level, level)
	var got: Array = [_upper_rows(odd, 4, 7, false), _upper_rows(even, 7, 10, false), _upper_rows(one, 4, 7, false), _upper_rows(flat, 5, 6, true)]
	var expected: Array = [
		[[[0, 16, 0], [1, 16, 0], [2, 16, 0], [3, 16, 0], [4, 16, 0]], 32],
		[[[0, 48, 0], [1, 48, 0], [2, 48, 0], [3, 48, 0], [4, 48, 0]], 32],
		[[], 13],
		[[], 11],
	]
	var ok := got == expected
	var msg := "expected [the orders [particle, op, amount], the steps] of water and a gas over full mercury with a in an odd row, in an even row, of water alone, and of a horizontal pair of two classes %s; got %s" % [
		str(expected), str(got)]
	return H.result("plan_marks_the_upper_cell_of_a_paced_pair", ok, msg)


static func _test_plan_pair_that_does_not_run_plans_nothing() -> Dictionary:
	## S2's skip, the plan's first test (LiqSettle.pair_runs): a pair
	## with an obstacle cell, or with no live particle in either cell,
	## plans nothing: no pair is formed, no step counted, no order
	## written, and a tally handed in is not touched. The horizontal
	## fixture with three eighths of water in a (5) and one in b (6):
	##   - the pair (6, 7), 7 being the wall: nothing;
	##   - the pair (5, 6): it runs (the first eighth crosses: 4 + 1 + 2
	##     steps), so the skip is the pair's and not the state's.
	## And the fixture holding one dead particle (amount 0) in a and
	## nothing else: the pair (5, 6) plans nothing.
	## Break: gather a pair across a wall (the pair's assert of its lists
	## aside, the wall's cell would be read as a cell of liquid), or
	## count the steps of a pair that did not run.
	var s := _stand(true, [_water(_eighths(3))], [_water(_eighths(1))])
	var tally := LiqSettleTally.new()
	var walled := LiqSettlePlan.new(s, 6, 7, true, tally)
	walled.run()
	var first: Array = [walled.pair == null, walled.steps, _orders(s), [tally.steps, tally.steps_most, tally.transfers, tally.passes_closed]]
	var runs := LiqSettlePlan.new(s, 5, 6, true, tally)
	runs.run()
	var second: Array = [runs.pair == null, runs.steps, _orders(s), [tally.steps, tally.steps_most, tally.transfers, tally.passes_closed]]
	var dead := _stand(true, [_water([0])], [])
	var empty := LiqSettlePlan.new(dead, 5, 6, true)
	empty.run()
	var got: Array = [first, second, [empty.pair == null, empty.steps, _orders(dead)]]
	var expected: Array = [[true, 0, [], [0, 0, 0, 0]], [false, 7, [[0, 1, 0]], [7, 7, 1, 0]], [true, 0, []]]
	var ok := got == expected
	var msg := "expected [whether no pair was formed, the steps, the orders, the tally's [steps, steps_most, transfers, passes_closed]] of a pair across a wall and of the pair beside it, and [no pair, steps, orders] of a pair of one dead particle %s; got %s" % [
		str(expected), str(got)]
	return H.result("plan_pair_that_does_not_run_plans_nothing", ok, msg)


static func _test_plan_tally_counts() -> Dictionary:
	## The plan's counts (the plan's decision 5, as far as the single
	## transfers feed them; LiqSettleTally): steps, the list entries the
	## plans visited, summed over the pairs; steps_most, the most one
	## pair's plan visited; transfers, the single transfers that passed
	## an amount; and passes_closed, the pairs whose guard N5 is closed.
	## One tally handed to four plans, each a scene of this suite with
	## its figures derived there:
	##   - single_prefix_and_share's: 14 steps, one transfer;
	##   - single_classes_densest_first's: 22 steps, two transfers;
	##   - the pit 537 q over: 12 steps, a transfer wanted and dropped
	##     under the dead band: none counted;
	##   - the closed guard's Heavy: 6 steps, one transfer, one pair
	##     closed.
	## Together: 54 steps, 22 the most (neither the first nor the last),
	## four transfers, one closed. The counts never feed the plan: the
	## orders of each scene planned with the tally are those of the same
	## scene planned without one.
	## Break: count a transfer wanted for a transfer made, keep the last
	## pair's steps as the most, or let a count steer a plan.
	var tally := LiqSettleTally.new()
	var same: Array = []
	var counts: Array = []
	for with_tally: bool in [true, false]:
		var scenes: Array = [
			[_stand(true, [_water([EIGHTH, EIGHTH, EIGHTH, 506_784])], [_water([EIGHTH, EIGHTH, 37_856])]), true],
			[_classes_scene(), true],
			[_stand(false, [_water([EIGHTH])], [_water(_eighths(7) + [131_609])]), false],
			[_heavy_stand(true, [_liquid(HEAVY, [900_000, 400_000])], [_liquid(HEAVY, [700_000])]), true],
		]
		var orders: Array = []
		for scene: Array in scenes:
			var s: LiquidState = scene[0]
			var horizontal: bool = scene[1]
			_plan(s, horizontal, tally if with_tally else null)
			orders.append(_orders(s))
			if with_tally:
				counts.append([tally.steps, tally.steps_most, tally.transfers, tally.passes_closed])
		same.append(orders)
	var got: Array = [counts, same[0] == same[1], same[0].size()]
	var expected: Array = [[[14, 14, 1, 0], [36, 22, 3, 0], [48, 22, 3, 0], [54, 22, 4, 1]], true, 4]
	var ok := got == expected
	var msg := "expected [the tally's [steps, steps_most, transfers, passes_closed] after each of four plans, whether the orders with a tally are those without, the scenes] %s; got %s" % [
		str(expected), str(got)]
	return H.result("plan_tally_counts", ok, msg)
