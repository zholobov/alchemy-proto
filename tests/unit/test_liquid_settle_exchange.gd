class_name TestLiquidSettleExchange
extends RefCounted
## Unit tests for the exchange of the settle stage's flat law, stage 14b
## (settling amendment 3 of 2026-12-26, 5.5's S29 with what 5.2's S26
## says of the plan's second step, 5.10's derivations; its plan's Task
## F4): the second step of a pair's plan (LiqSettlePlan), which passes
## an amount of one class a to b against the same amount of another b to
## a. The substep runs the plan through the stage (LiqSettle.run, since
## the plan's Task F6); these tests run it pair by pair. Every expected
## value is an integer derived in its test's comment and compared by
## equality (exact T1).
##
## The exchange (S29; the measured code is LiqSettleFlat._exchanges of
## spike 7 under the candidate's switches), in a pair of two classes or
## more whose guard N5 is open, after the pair's single transfers and on
## the class sums they left:
##   - the amounts that can take part, by class and by cell, are summed
##     once: the taking-part particles that hold no order of the phase;
##   - for each two classes k1 < k2 (k1 the denser), in class order,
##     neither in an exchange of the pair yet: (g, h) is S15's closed
##     form; g = 0: none; the class that passes a to b (down) is k1 when
##     g < 0 and k2 when not, the other (up) passes b to a; the amount is
##     t = min(t_max, |g| / (2 * h)), truncated, t_max the least of
##     down's amount that can take part in a, up's in b and FRAC_ONE;
##   - the rounds: with v = t, the delivery (S28) of v of down out of a
##     and of v of up out of b, every walk passing over a particle that
##     holds an order; equal totals: made at that amount; unequal: v
##     becomes the lesser total and both are planned again, SETTLE_ROUNDS
##     = 4 times in all; unequal after that, or 0: no exchange;
##   - an exchange of two shares is dropped under SHARE_MIN_Q = 1024,
##     paced by the more viscous of the two givers' substances, and in a
##     paced pair held to S30's cap; one in which a particle crosses is
##     made as delivered;
##   - a class is in one exchange of a pair at the most; the fills
##     stand and the sums move by the amount each way.
##
## The figures the suite leans on. In a pair of two classes, with s_a
## and s_b the denser class's amount in a and in b and hh a's height
## over b (FRAC_ONE = 1_048_576 in a vertical pair, 0 in a horizontal
## one), S15's closed form is g = h * (s_b - s_a - hh) and h = 2 * (the
## denser class's density less the lighter's): the lighter class's
## terms cancel. So |g| / (2 * h) = |s_b - s_a - hh| / 2: a horizontal
## pair levels its denser class. With a class between the two (three
## classes, i < l < j): g = 2 * (rho_i - rho_j) * (the sum over the
## classes up to i of s_b - s_a, less hh) + 2 * (rho_l - rho_j) * (s_b -
## s_a of class l). The classes: mercury 221_184, sand 40_960, water
## 16_384, ash 8192, steam 9; h of mercury and water 409_600, of mercury
## and sand 360_448, of sand and water 49_152, of sand and ash 65_536. Water's viscosity_q is 314_572 = 2
## * SHARE_PACE_Q, so water shares half; mercury's is SHARE_PACE_Q and
## sand's 0: unpaced. An eighth is 131_072 q. In two cells that stand
## exactly full every single transfer's interval is the point 0, so the
## plan's first step orders nothing and the exchange is read alone.
##
## How a plan is read. _planned runs the plan of the fixture's pair with
## a tally and returns [the orders, the plan's figures, its steps, the
## tally's [exchanges_wanted, exchanges_made, round4]]: the orders are
## [particle, op word, amount word, gain word] of every particle with a
## word that is not 0; the figures are [the class sums of a, of b, the
## fill of a, of b] as the plan left them. The op words: CROSS 1, GIVE
## 2, RECV 4, HOLDER 8, UPPER 16, SEAT 128; a seated receiver reads 132,
## the giver of a crossing with change 3, its taker 4. steps counts the
## list entries the plan visited: the two lists' lengths for the gather,
## one a class asked and each single transfer's delivery; then the two
## lists' lengths for the amounts that can take part, one a class pair,
## the upper list's length where holders are made, and each round's two
## deliveries (a delivery: the entries of the giving list walked to the
## stopper, the other list's length when a remainder seeks a receiver,
## the giving list's length when it seeks a change's taker). _carried
## carries the orders out (LiqSettleApply.run, phase 1 for the
## horizontal fixture, 3 for the vertical one) and returns [the cells,
## the amounts].
##
## The fixture is LiquidTestHelpers' (settle_pair, lay, settle_fields):
## a walled state whose only open cells are the pair's, a = width + 1
## and b beside it (horizontal: a = 5, b = 6, on a floor) or below it
## (vertical: a = 4, b = 7).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

## An eighth of a cell, the spawned particle's amount, 131_072.
const EIGHTH := LiquidConstants.SPAWN_AMOUNT_Q
const FRAC_ONE := FixedMath.FRAC_ONE
const LIQUID := LiquidConstants.KIND_LIQUID
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const GAS := LiquidConstants.KIND_GAS
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_CREDIT := LiquidConstants.W_SINK_CREDIT


static func run_tests() -> Array:
	return [
		_test_g_and_h_closed_form(),
		_test_direction_by_the_sign_of_g(),
		_test_equal_in_one_round(),
		_test_equal_in_two_rounds(),
		_test_equal_in_four_rounds(),
		_test_unequal_after_four_is_dropped(),
		_test_two_shares_under_the_dead_band(),
		_test_two_shares_paced_by_the_more_viscous(),
		_test_two_shares_capped(),
		_test_passes_over_an_ordered_particle(),
		_test_a_class_in_one_exchange_only(),
		_test_amounts_summed_once(),
		_test_two_made_in_one_pair(),
	]


static func _a(s: LiquidState) -> int:
	## Cell a of the fixture's pair, width + 1.
	return s.width + 1


static func _b(s: LiquidState, horizontal: bool) -> int:
	## Cell b of the fixture's pair: a's right neighbour or its lower one.
	return _a(s) + (1 if horizontal else s.width)


static func _stand(horizontal: bool, rows_a: Array, rows_b: Array, words: Array = []) -> LiquidState:
	## The fixture laid from rows of [substance, kind, amounts], cell a's
	## and then cell b's, the particle indices in the order laid; each of
	## words, [particle, word, value], stored; and this substep's stage 3
	## fields formed over the particles as they lie, the lists among them.
	var s := L.settle_pair(horizontal)
	var sides: Array = [rows_a, rows_b]
	for side in range(2):
		var rows: Array = sides[side]
		for row: Array in rows:
			var sub: int = row[0]
			var kind: int = row[1]
			var amounts: Array[int] = []
			amounts.assign(row[2])
			L.lay(s, _a(s) if side == 0 else _b(s, horizontal), sub, kind, amounts)
	for row: Array in words:
		var i: int = row[0]
		var word: int = row[1]
		var value: int = row[2]
		s.set_particle(i, word, value)
	L.settle_fields(s)
	return s


static func _water(amounts: Array) -> Array:
	## One row of _stand: liquid particles of water.
	return [H.WATER, LIQUID, amounts]


static func _mercury(amounts: Array) -> Array:
	## One row of _stand: liquid particles of mercury.
	return [H.MERCURY, LIQUID, amounts]


static func _sand(amounts: Array) -> Array:
	## One row of _stand: sediment particles of sand.
	return [H.SAND, SEDIMENT, amounts]


static func _ash(amounts: Array) -> Array:
	## One row of _stand: sediment particles of ash (the fixture's powder
	## of half water's density: the class 8192, viscosity 0).
	return [H.ASH, SEDIMENT, amounts]


static func _eighths(n: int) -> Array:
	## n amounts of an eighth of a cell.
	var amounts: Array = []
	for _k in range(n):
		amounts.append(EIGHTH)
	return amounts


static func _orders(s: LiquidState) -> Array:
	## [particle, op word, amount word, gain word] of every particle with
	## one of the three not 0, in index order.
	var got: Array = []
	for i in range(s.live):
		var op := LiqSettleOrders.op(s, i)
		var amount := LiqSettleOrders.word(s, i, LiqSettleOrders.AMOUNT)
		var gain := LiqSettleOrders.word(s, i, LiqSettleOrders.GAIN)
		if op != 0 or amount != 0 or gain != 0:
			got.append([i, op, amount, gain])
	return got


static func _planned(s: LiquidState, horizontal: bool) -> Array:
	## The fixture's pair planned with a tally: [the orders, the plan's
	## figures [sums of a, of b, fill of a, of b], its steps, the tally's
	## [exchanges_wanted, exchanges_made, round4]].
	var tally := LiqSettleTally.new()
	var plan := LiqSettlePlan.new(s, _a(s), _b(s, horizontal), horizontal, tally)
	plan.run()
	return [
		_orders(s), [Array(plan.sums_a), Array(plan.sums_b), plan.fill_a, plan.fill_b], plan.steps,
		[tally.exchanges_wanted, tally.exchanges_made, tally.round4],
	]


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


static func _test_g_and_h_closed_form() -> Dictionary:
	## S29: (g, h) is S15's closed form on the class sums, and the amount
	## is |g| / (2 * h), truncated.
	## 5.10's tracer, the form itself: mercury 131_072 q and water
	## 917_504 q over water 1_048_576 q. g = h * (s_b - s_a - hh) =
	## 409_600 * (0 - 131_072 - 1_048_576) = -483_183_820_800 and h = 2 *
	## (221_184 - 16_384) = 409_600. The exchange's value at t = 131_072
	## is g * t + h * t * t = 131_072 * (-483_183_820_800 + 409_600 *
	## 131_072) = 131_072 * -429_496_729_600 = -56_294_995_342_131_200,
	## the figure the first law's swap of the two particles had
	## (LiqSettlePotential.transfer_pair of the two transfers, which
	## stood here beside it until it left with that law: Task F6).
	## The plan's reading, a horizontal pair of full cells. a holds three
	## eighths of mercury (indices 0 to 2) and five of water (3 to 7); b
	## eight of water (8 to 15). g = 409_600 * (0 - 393_216) < 0: mercury
	## passes a to b and water b to a; |g| / (2 * h) = 393_216 / 2 =
	## 196_608, under t_max = min(393_216, 1_048_576, FRAC_ONE).
	##   - Mercury out of a, 196_608: the first eighth crosses; the
	##     second would pass (262_144) and stops the prefix; rest =
	##     65_536; b holds no mercury, the rest is at least SIZE_MIN_Q
	##     and the third eighth takes the change (131_072 + 65_536 is
	##     under the ceiling): the stopper crosses and gives 131_072 -
	##     65_536 = 65_536 to particle 2. Total 196_608. Walks: 2
	##     entries of a, 8 of b, 8 of a.
	##   - Water out of b, 196_608: the first eighth (8) crosses, the
	##     second (9) stops; rest = 65_536 to a's smallest water, the
	##     first of five equal (3): min(65_536, 131_072, 917_504) =
	##     65_536. Total 196_608. Walks: 2 entries of b, 8 of a.
	##   Equal in the first round, and a particle crosses: made as
	##   delivered. The denser class stands level: 196_608 q a cell.
	##   Steps: 16 gathered, 2 classes; 16 for the amounts, 1 class
	##   pair, 18 and 10.
	##   Carried out: particles 0 and 1 stand in b (1 with 65_536 q),
	##   particle 2 holds 196_608 q; particle 8 stands in a, particle 9
	##   holds 65_536 q and particle 3 196_608 q; both cells exactly
	##   full.
	## Truncated: the same with the third mercury particle 131_073 q and
	## the last water particle of a 131_071 q (a still exactly full):
	## |g| / (2 * h) = 393_217 / 2 = 196_608 (cut; rounded up, the rest
	## would be 65_537). The change goes to particle 2 again; water's
	## rest goes to a's smallest water, now the 131_071 q (7). The sums:
	## a mercury 393_217 - 196_608 = 196_609.
	## Break: form g on the fills, take t_max for the amount, round the
	## quotient up, or pass the classes the other way.
	var rho := PackedInt64Array([221_184, 16_384])
	var of_a := PackedInt64Array([131_072, 917_504])
	var of_b := PackedInt64Array([0, 1_048_576])
	var gh := LiqSettlePotential.xshare_gh_closed(rho, of_a, of_b, 0, 1, FRAC_ONE)
	var form: Array = [
		gh[0], gh[1], gh[0] * 131_072 + gh[1] * 131_072 * 131_072,
	]
	var even := _stand(true, [_mercury(_eighths(3)), _water(_eighths(5))], [_water(_eighths(8))])
	var odd := _stand(true, [_mercury([EIGHTH, EIGHTH, 131_073]), _water(_eighths(4) + [131_071])], [_water(_eighths(8))])
	var got: Array = [form, _planned(even, true), _carried(even, true), _planned(odd, true)]
	var e := EIGHTH
	var expected: Array = [
		[-483_183_820_800, 409_600, -56_294_995_342_131_200],
		[
			[[0, 1, 0, 0], [1, 3, 65_536, 0], [2, 4, 65_536, 0], [3, 132, 65_536, 0], [8, 1, 0, 0], [9, 2, 65_536, 0]],
			[[196_608, 851_968], [196_608, 851_968], 1_048_576, 1_048_576], 63, [1, 1, 0],
		],
		[[6, 6, 5, 5, 5, 5, 5, 5, 5, 6, 6, 6, 6, 6, 6, 6], [e, 65_536, 196_608, 196_608, e, e, e, e, e, 65_536, e, e, e, e, e, e]],
		[
			[[0, 1, 0, 0], [1, 3, 65_536, 0], [2, 4, 65_536, 0], [7, 132, 65_536, 0], [8, 1, 0, 0], [9, 2, 65_536, 0]],
			[[196_609, 851_967], [196_608, 851_968], 1_048_576, 1_048_576], 63, [1, 1, 0],
		],
	]
	var ok := got == expected
	var msg := "expected [[g, h, g * t + h * t * t] of 5.10's tracer at t = 131_072, [orders [particle, op, amount, gain], figures [sums of a, of b, fill of a, of b], steps, [wanted, made, round4]] of three eighths of mercury beside none, its [cells, amounts] carried out, the same planned with 393_217 q of mercury] %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_g_and_h_closed_form", ok, msg)


static func _test_direction_by_the_sign_of_g() -> Dictionary:
	## S29: the exchange passes one class a to b, k1 (the denser) when g
	## < 0 and k2 when not, and the other b to a; g = 0: none. A
	## horizontal pair of full cells.
	##   - g > 0. a holds eight eighths of water (indices 0 to 7); b
	##     three of mercury (8 to 10) and five of water (11 to 15). g =
	##     409_600 * (393_216 - 0) > 0: water passes a to b and mercury b
	##     to a; the amount is 393_216 / 2 = 196_608. Water out of a: the
	##     first eighth crosses, the second (1) stops; rest = 65_536 to
	##     b's first water (11). Mercury out of b: the first eighth (8)
	##     crosses, the second (9) stops, a holds no mercury and the
	##     third (10) takes the change: 9 crosses and gives 65_536.
	##     Equal, 196_608; the sums: mercury 196_608 q a cell. Steps: 16
	##     + 2; 16 + 1; 10 (2 of a, 8 of b) and 18 (2 of b, 8 of a, 8 of
	##     b). (g < 0 is the same pair turned round:
	##     exchange_g_and_h_closed_form.)
	##   - g = 0. Each cell holds two eighths of mercury and six of
	##     water: the denser class is level and no exchange is wanted:
	##     no order. Steps: 16 + 2; 16 + 1.
	## Break: pass the denser class a to b whatever the sign (mercury
	## would be asked out of a cell that holds none), or plan at g = 0.
	var up := _stand(true, [_water(_eighths(8))], [_mercury(_eighths(3)), _water(_eighths(5))])
	var level_row: Array = [_mercury(_eighths(2)), _water(_eighths(6))]
	var level := _stand(true, level_row, level_row)
	var got: Array = [_planned(up, true), _planned(level, true)]
	var expected: Array = [
		[
			[[0, 1, 0, 0], [1, 2, 65_536, 0], [8, 1, 0, 0], [9, 3, 65_536, 0], [10, 4, 65_536, 0], [11, 132, 65_536, 0]],
			[[196_608, 851_968], [196_608, 851_968], 1_048_576, 1_048_576], 63, [1, 1, 0],
		],
		[[], [[262_144, 786_432], [262_144, 786_432], 1_048_576, 1_048_576], 35, [0, 0, 0]],
	]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], figures [sums of a, of b, fill of a, of b], steps, [wanted, made, round4]] of water beside three eighths of mercury (g > 0) and of a level pair (g = 0) %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_direction_by_the_sign_of_g", ok, msg)


static func _test_equal_in_one_round() -> Dictionary:
	## S29's rounds: equal totals in the first round make the exchange
	## at that amount. A horizontal pair of full cells: a holds four
	## eighths of mercury (indices 0 to 3) and four of water (4 to 7); b
	## eight of water (8 to 15). The amount is 524_288 / 2 = 262_144.
	## Mercury out of a: two eighths cross (262_144 is no more than
	## 262_144) and the third stops the prefix with nothing left. Water
	## out of b: two eighths cross (8, 9), the third stops. Equal,
	## 262_144: four whole particles cross and no share is formed. Steps:
	## 16 + 2; 16 + 1; 3 and 3. Carried out, each cell holds two eighths
	## of mercury and six of water.
	## Break: cross one particle a side, or ask a remainder of 0 a
	## receiver.
	var s := _stand(true, [_mercury(_eighths(4)), _water(_eighths(4))], [_water(_eighths(8))])
	var got: Array = [_planned(s, true), _carried(s, true)]
	var e := EIGHTH
	var expected: Array = [
		[[[0, 1, 0, 0], [1, 1, 0, 0], [8, 1, 0, 0], [9, 1, 0, 0]], [[262_144, 786_432], [262_144, 786_432], 1_048_576, 1_048_576], 41, [1, 1, 0]],
		[[6, 6, 5, 5, 5, 5, 5, 5, 5, 5, 6, 6, 6, 6, 6, 6], [e, e, e, e, e, e, e, e, e, e, e, e, e, e, e, e]],
	]
	var ok := got == expected
	var msg := "expected [[orders [particle, op, amount, gain], figures [sums of a, of b, fill of a, of b], steps, [wanted, made, round4]], [cells, amounts] carried out] of four eighths of mercury beside none %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_equal_in_one_round", ok, msg)


static func _test_equal_in_two_rounds() -> Dictionary:
	## S29's rounds: unequal totals lower v to the lesser and the two
	## deliveries are planned again. A horizontal pair of full cells: a
	## holds mercury of 131_072 q (index 0) and 200_000 q (1) and water
	## of five eighths and 62_144 q (2 to 7); b eight eighths of water (8
	## to 15). The amount is 331_072 / 2 = 165_536.
	##   Round 1, v = 165_536. Mercury: the eighth crosses; the 200_000
	##   q would pass (331_072) and stops; rest = 34_464; b holds no
	##   mercury and no other mercury stays in a to take a change: the
	##   total is 131_072 (2 entries of a, 8 of b, 8 of a). Water: one
	##   eighth crosses (8), the second stops, rest = 34_464 to a's
	##   smallest water, the 62_144 q (7): the total is 165_536 (2 of b,
	##   8 of a). Unequal: v = 131_072.
	##   Round 2, v = 131_072. Mercury: the eighth crosses, nothing left
	##   (2 entries). Water: one eighth crosses, nothing left (2). Equal:
	##   made at 131_072: particles 0 and 8 cross.
	## Steps: 16 + 2; 16 + 1; 18 and 10; 2 and 2. The sums: a mercury
	## 200_000, water 848_576.
	## Break: give up after one round (no exchange), or make the
	## exchange of the first round's unequal deliveries (the water's
	## share of 34_464 q would be written and a would stand over a cell).
	var s := _stand(true, [_mercury([EIGHTH, 200_000]), _water(_eighths(5) + [62_144])], [_water(_eighths(8))])
	var got: Array = _planned(s, true)
	var expected: Array = [[[0, 1, 0, 0], [8, 1, 0, 0]], [[200_000, 848_576], [131_072, 917_504], 1_048_576, 1_048_576], 67, [1, 1, 0]]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], figures [sums of a, of b, fill of a, of b], steps, [wanted, made, round4]] of mercury of 131_072 and 200_000 q beside none %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_equal_in_two_rounds", ok, msg)


static func _ladder(first: int, second: int) -> LiquidState:
	## A horizontal pair of full cells whose deliveries are whole
	## particles alone: a holds mercury of 60_000, 71_072, 15_000 and
	## 157_928 q (indices 0 to 3; 304_000 q; prefix sums 60_000, 131_072,
	## 146_072) and 744_576 q of water that names ash as its first solute
	## (4: water's class, another key, so that b's water finds no
	## receiver in a); b holds water of `first`, `second`, 9000 and
	## 898_504 q (5 to 8), first + second = 141_072 (prefix sums first,
	## 141_072, 150_072). b holds no mercury, so no remainder of either
	## class finds a receiver, and every remainder below is under
	## SIZE_MIN_Q = 16_384, so none passes as a crossing with change.
	return _stand(true, [_mercury([60_000, 71_072, 15_000, 157_928]), _water([744_576])], [_water([first, second, 9000, 898_504])],
		[[4, W_SOLUTE_A, H.ASH]])


static func _test_equal_in_four_rounds() -> Dictionary:
	## S29's rounds: SETTLE_ROUNDS = 4 in all; an exchange whose totals
	## come equal in the fourth round is made. The pair is _ladder's
	## with b's water 131_072 and 10_000 q first. The amount is 304_000
	## / 2 = 152_000 (t_max = 304_000).
	##   Round 1, v = 152_000. Mercury: three cross (146_072), the fourth
	##   stops, rest 5928 undelivered: 146_072 (4 entries of a, 4 of b).
	##   Water: three cross (150_072), the fourth stops, rest 1928
	##   undelivered: 150_072 (4 of b, 5 of a). v = 146_072.
	##   Round 2, v = 146_072. Mercury: three cross, nothing left:
	##   146_072 (4). Water: two cross (141_072), the third would pass
	##   (150_072), rest 5000 undelivered: 141_072 (3 of b, 5 of a). v =
	##   141_072.
	##   Round 3, v = 141_072. Mercury: two cross (131_072), the third
	##   would pass (146_072), rest 10_000 undelivered: 131_072 (3 of a,
	##   4 of b). Water: two cross, nothing left: 141_072 (3). v =
	##   131_072.
	##   Round 4, v = 131_072. Mercury: two cross, nothing left: 131_072
	##   (3). Water: the first crosses (131_072), nothing left (2).
	##   Equal: made at 131_072: particles 0, 1 and 5 cross.
	## Steps: 9 + 2; 9 + 1; 17, 12, 10 and 5. The sums: a mercury
	## 172_928, water 875_648. The tally counts the fourth round.
	## Break: stop at three rounds (spike 5's count: the exchange is
	## lost), or count a round the exchange did not need.
	var s := _ladder(131_072, 10_000)
	var got: Array = _planned(s, true)
	var expected: Array = [[[0, 1, 0, 0], [1, 1, 0, 0], [5, 1, 0, 0]], [[172_928, 875_648], [131_072, 917_504], 1_048_576, 1_048_576], 65, [1, 1, 1]]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], figures [sums of a, of b, fill of a, of b], steps, [wanted, made, round4]] of the ladder whose fourth round is equal %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_equal_in_four_rounds", ok, msg)


static func _test_unequal_after_four_is_dropped() -> Dictionary:
	## S29's rounds: unequal after the fourth, or 0, and there is no
	## exchange of the two classes: no order, the sums stand.
	##   - Unequal after four. _ladder with b's water 126_072 and 15_000
	##     q first (prefix sums 126_072, 141_072, 150_072): the first
	##     three rounds are exchange_equal_in_four_rounds' (the same
	##     counts cross: v = 146_072, 141_072, 131_072). Round 4, v =
	##     131_072: mercury 131_072 (3 entries); water: the first crosses
	##     (126_072), the second would pass (141_072), rest 5000
	##     undelivered: 126_072 (2 of b, 5 of a). Unequal, and no fifth
	##     round. Steps: 9 + 2; 9 + 1; 17, 12, 10 and 10. Wanted and not
	##     made.
	##   - 0. a holds 200_000 q of mercury (index 0) and 848_576 q of
	##     water (1); b one particle of water, a whole cell (2). The
	##     amount is 200_000 / 2 = 100_000. Mercury: the particle would
	##     pass and stops; no mercury in b; no other mercury in a to
	##     take a change: 0 (1 entry of a, 1 of b, 2 of a). Water: b's
	##     particle stops and gives min(100_000, 1_048_576, 200_000) =
	##     100_000 to a's (1 of b, 2 of a). v = min(0, 100_000) = 0: the
	##     rounds end. Steps: 3 + 2; 3 + 1; 4 and 3.
	## Break: make the exchange at the lesser total after the last round
	## (unequal amounts would be written), or go on past four rounds
	## (the first would settle at 126_072 in a fifth).
	var uneven := _ladder(126_072, 15_000)
	var nothing := _stand(true, [_mercury([200_000]), _water([848_576])], [_water([1_048_576])])
	var got: Array = [_planned(uneven, true), _planned(nothing, true)]
	var expected: Array = [
		[[], [[304_000, 744_576], [0, 1_048_576], 1_048_576, 1_048_576], 70, [1, 0, 0]],
		[[], [[200_000, 848_576], [0, 1_048_576], 1_048_576, 1_048_576], 16, [1, 0, 0]],
	]
	var ok := got == expected
	var msg := "expected [orders, figures [sums of a, of b, fill of a, of b], steps, [wanted, made, round4]] of the ladder still unequal in its fourth round and of a pair whose mercury cannot be delivered %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_unequal_after_four_is_dropped", ok, msg)


static func _two_shares(horizontal: bool, light: Array, in_a: Array, in_b: Array) -> LiquidState:
	## A pair of full cells with one particle of mercury and one of the
	## lighter substance (`light`: its id and kind) a cell: a holds
	## in_a's [mercury, lighter] (indices 0, 1) and b in_b's (2, 3). No
	## particle can cross whole within the amount, so the exchange is of
	## two shares: a's mercury gives to b's and b's lighter to a's.
	return _stand(horizontal, [_mercury([in_a[0]]), [light[0], light[1], [in_a[1]]]], [_mercury([in_b[0]]), [light[0], light[1], [in_b[1]]]])


static func _test_two_shares_under_the_dead_band() -> Dictionary:
	## S29: an exchange of two shares (no particle crosses on either
	## side) is dropped under max(2, SHARE_MIN_Q) = 1024, on the amount
	## before the pace. _two_shares, horizontal; the amount is (s_a -
	## s_b) / 2 of mercury, each side's one particle stops the prefix
	## and gives it to the other cell's. Steps: 4 + 2; 4 + 1; 3 (1 entry
	## of a, 2 of b) and 4 (2 of b, 2 of a).
	##   - Mercury 302_046 beside 300_000 q, in water: 2046 / 2 = 1023:
	##     dropped, wanted and not made.
	##   - 302_048 beside 300_000 q, in water: 1024, at the band: made,
	##     paced by water to 1024 * 157_286 / 314_572 = 512: mercury's
	##     giver (0) and receiver (2), water's giver (3) and receiver
	##     (1), each receiver seated. The sums: a mercury 301_536.
	##   - 302_048 beside 300_000 q, in sand: unpaced, 1024: the mercury
	##     stands level at 301_024.
	## Break: test the band after the pace (water's 512 q would be
	## dropped), or drop nothing (an exchange of a few quanta keeps a
	## sorted pool awake).
	var water: Array = [H.WATER, LIQUID]
	var sand: Array = [H.SAND, SEDIMENT]
	var got: Array = [
		_planned(_two_shares(true, water, [302_046, 746_530], [300_000, 748_576]), true),
		_planned(_two_shares(true, water, [302_048, 746_528], [300_000, 748_576]), true),
		_planned(_two_shares(true, sand, [302_048, 746_528], [300_000, 748_576]), true),
	]
	var expected: Array = [
		[[], [[302_046, 746_530], [300_000, 748_576], 1_048_576, 1_048_576], 18, [1, 0, 0]],
		[
			[[0, 2, 512, 0], [1, 132, 512, 0], [2, 132, 512, 0], [3, 2, 512, 0]],
			[[301_536, 747_040], [300_512, 748_064], 1_048_576, 1_048_576], 18, [1, 1, 0],
		],
		[
			[[0, 2, 1024, 0], [1, 132, 1024, 0], [2, 132, 1024, 0], [3, 2, 1024, 0]],
			[[301_024, 747_552], [301_024, 747_552], 1_048_576, 1_048_576], 18, [1, 1, 0],
		],
	]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], figures [sums of a, of b, fill of a, of b], steps, [wanted, made, round4]] of two shares of 1023 q, of 1024 q in water and of 1024 q in sand %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_of_two_shares_under_the_dead_band", ok, msg)


static func _test_two_shares_paced_by_the_more_viscous() -> Dictionary:
	## S29 with S12: an exchange of two shares is paced by the more
	## viscous of the two givers' substances, both shares alike.
	## _two_shares, horizontal: mercury 300_001 beside 100_000 q: the
	## amount is 200_001 / 2 = 100_000 (cut). a's mercury gives
	## min(100_000, 300_001, 948_576) and b's lighter particle gives
	## min(100_000, 948_576, 300_001): equal, 100_000, in the first
	## round.
	##   - In water: mercury is unpaced (157_286) and water paced
	##     (314_572): the more viscous paces both: 100_000 * 157_286 /
	##     314_572 = 50_000 each way. The sums: a mercury 250_001.
	##   - In sand (viscosity 0): neither is paced: 100_000 each way.
	## Steps 18, as exchange_of_two_shares_under_the_dead_band's.
	## Break: pace each share by its own giver (mercury's 100_000 q
	## against water's 50_000 q: the fills would move), pace by the less
	## viscous, or leave the pace out.
	var got: Array = [
		_planned(_two_shares(true, [H.WATER, LIQUID], [300_001, 748_575], [100_000, 948_576]), true),
		_planned(_two_shares(true, [H.SAND, SEDIMENT], [300_001, 748_575], [100_000, 948_576]), true),
	]
	var expected: Array = [
		[
			[[0, 2, 50_000, 0], [1, 132, 50_000, 0], [2, 132, 50_000, 0], [3, 2, 50_000, 0]],
			[[250_001, 798_575], [150_000, 898_576], 1_048_576, 1_048_576], 18, [1, 1, 0],
		],
		[
			[[0, 2, 100_000, 0], [1, 132, 100_000, 0], [2, 132, 100_000, 0], [3, 2, 100_000, 0]],
			[[200_001, 848_575], [200_000, 848_576], 1_048_576, 1_048_576], 18, [1, 1, 0],
		],
	]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], figures [sums of a, of b, fill of a, of b], steps, [wanted, made, round4]] of two shares of 100_000 q in water and in sand %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_of_two_shares_paced_by_the_more_viscous", ok, msg)


static func _test_two_shares_capped() -> Dictionary:
	## S29 with S30: in a paced pair (vertical, more than one class) the
	## down side's share is at most S18's cap, FRAC_ONE * g / POS_ONE =
	## 16 * g, and an exchange of two shares is held to it after the
	## pace. _two_shares, vertical: a holds mercury 500_000 q (index 0,
	## credit 0) over b's 200_000 q (2). g = h * (200_000 - 500_000 -
	## 1_048_576) < 0: mercury passes down; |g| / (2 * h) = 674_288,
	## over t_max = 500_000: t = 500_000. a's two particles are upper
	## (16) and its mercury a holder (8) with the gain; it is not due.
	##   - In water (the medium, the class with the larger amount:
	##     1_397_152 q against 700_000): the gain is 10_112 * 157_286 /
	##     314_572 = 5056 and the cap 80_896.
	##     Round 1, v = 500_000: mercury, a paced side: the holder is
	##     not due, so it gives: min(500_000, 500_000, 848_576) =
	##     500_000, held to the cap: 80_896. Nothing crossed whole and
	##     no due holder gave, so no water may cross whole: b's water
	##     gives min(500_000, 848_576, 500_000) = 500_000. v = 80_896.
	##     Round 2: 80_896 each way. Two shares, over the band: paced by
	##     water to 40_448, under the cap: 40_448 each way. The holder
	##     gives (16 + 8 + 2 = 26) and does not pay; a's water receives
	##     seated (16 + 4 + 128 = 148).
	##   - In sand (the medium, viscosity 0): the gain is 10_922 *
	##     180_224 / 221_184 = 8899 and the cap 142_384. Round 1: 142_384
	##     against 500_000; round 2: 142_384 each way; unpaced: the cap
	##     itself passes.
	## Steps: 4 + 2; 4 + 1; 2 for the holders; 4 and 4, twice.
	## Break: leave the cap out (500_000 q of mercury would pass in a
	## phase: 40 times the pace), or hold the up side alone.
	var got: Array = [
		_planned(_two_shares(false, [H.WATER, LIQUID], [500_000, 548_576], [200_000, 848_576]), false),
		_planned(_two_shares(false, [H.SAND, SEDIMENT], [500_000, 548_576], [200_000, 848_576]), false),
	]
	var expected: Array = [
		[
			[[0, 26, 40_448, 5056], [1, 148, 40_448, 0], [2, 132, 40_448, 0], [3, 2, 40_448, 0]],
			[[459_552, 589_024], [240_448, 808_128], 1_048_576, 1_048_576], 29, [1, 1, 0],
		],
		[
			[[0, 26, 142_384, 8899], [1, 148, 142_384, 0], [2, 132, 142_384, 0], [3, 2, 142_384, 0]],
			[[357_616, 690_960], [342_384, 706_192], 1_048_576, 1_048_576], 29, [1, 1, 0],
		],
	]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], figures [sums of a, of b, fill of a, of b], steps, [wanted, made, round4]] of a paced pair's two shares in water and in sand %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_of_two_shares_capped", ok, msg)


static func _test_passes_over_an_ordered_particle() -> Dictionary:
	## S29: every delivery's walk in the exchange step, and the sums of
	## the amounts that can take part, pass over a particle that already
	## holds an order of this phase; the exchange is planned on the
	## class sums as the single transfers left them, also for a class
	## that moved. A horizontal pair: a holds five eighths of mercury
	## (indices 0 to 4) and four of water (5 to 8), 131_072 q over a
	## cell; b seven eighths of water (9 to 15), 131_072 q under.
	##   The single transfers. Mercury: the interval is the point
	##   131_072 (a's excess and b's room): the first eighth (0) crosses
	##   and the second stops with nothing left (1 + 2 steps). Both
	##   cells stand exactly full; water: 0 (1 step). The sums: a
	##   mercury 524_288, b 131_072.
	##   The exchange, on those sums: g = 409_600 * (131_072 - 524_288)
	##   < 0, the amount 393_216 / 2 = 196_608 (on the sums as found:
	##   655_360 / 2 = 327_680), under t_max = 524_288 (the four eighths
	##   of mercury without an order).
	##   - Mercury out of a: particle 0 is passed over; particle 1
	##     crosses; particle 2 stops (262_144); rest = 65_536; b's list
	##     holds no mercury (particle 0 has not moved yet); the change
	##     goes to the first of particles 3 and 4 (0 is passed over
	##     again): particle 2 crosses and gives 65_536 to particle 3.
	##     Total 196_608 (3 entries of a, 7 of b, 9 of a).
	##   - Water out of b: particle 9 crosses, particle 10 stops and
	##     gives 65_536 to a's first water (5). Total 196_608 (2 of b, 9
	##     of a).
	##   Equal: made. The sums: mercury 327_680 q a cell, level.
	## Steps: 16; 3 and 1; 16 + 1; 19 and 11. Carried out: particles 0,
	## 1 and 2 stand in b and particle 9 in a; both cells exactly full.
	##
	## The other cell's walk (the class that passes b to a). a holds
	## four eighths of mercury (indices 0 to 3) and three of water (4 to
	## 6), 131_072 q under a cell; b nine eighths of water (7 to 15),
	## 131_072 q over. The guard is open on the fills as found: ((221_184
	## * 131_072 >> 20) + 1) * (1_048_576 + 1_179_648 + 131_072) = 27_649
	## * 2_359_296 = 65_232_175_104, under 2^40.
	##   The single transfers. Mercury: the interval is the point
	##   -131_072 (b's excess and a's room), b to a, and b holds no
	##   mercury: the walk of b's nine finds no giver and nothing passes
	##   (1 + 9 steps). Water, on the same fills: the point -131_072:
	##   b's first eighth (7) crosses and the second stops with nothing
	##   left (1 + 2). Both cells stand exactly full. The sums: a
	##   mercury 524_288, water 524_288; b water 1_048_576.
	##   The exchange: g = 409_600 * (0 - 524_288) < 0: mercury passes a
	##   to b and water b to a; the amount 524_288 / 2 = 262_144, under
	##   t_max = 524_288 (a's mercury; b's water without an order is
	##   eight eighths, 1_048_576).
	##   - Mercury out of a: particles 0 and 1 cross, particle 2 stops
	##     with nothing left: 262_144 (3 entries).
	##   - Water out of b: particle 7 is passed over; particles 8 and 9
	##     cross; particle 10 stops with nothing left: 262_144 (4
	##     entries).
	##   Equal: made; five whole particles cross and no share is formed.
	##   The sums: mercury 262_144 q a cell, water 786_432.
	## Steps: 16; 10 and 3; 16 + 1; 3 and 4: 53. Carried out: particles
	## 0 and 1 stand in b and particles 7, 8 and 9 in a.
	## Break: let the exchange cross particle 0 (or particle 7) again (a
	## particle with two orders; the assert of S26: the second scene's
	## water would cross as 7 and 8 and leave particle 9 without an
	## order), leave a class that moved out of the exchanges (the
	## code's first form: the denser class stays 393_216 q apart), or
	## plan on the sums as the phase found them.
	var s := _stand(true, [_mercury(_eighths(5)), _water(_eighths(4))], [_water(_eighths(7))])
	var other := _stand(true, [_mercury(_eighths(4)), _water(_eighths(3))], [_water(_eighths(9))])
	var got: Array = [_planned(s, true), _carried(s, true), _planned(other, true), _carried(other, true)]
	var e := EIGHTH
	var expected: Array = [
		[
			[[0, 1, 0, 0], [1, 1, 0, 0], [2, 3, 65_536, 0], [3, 4, 65_536, 0], [5, 132, 65_536, 0], [9, 1, 0, 0], [10, 2, 65_536, 0]],
			[[327_680, 720_896], [327_680, 720_896], 1_048_576, 1_048_576], 67, [1, 1, 0],
		],
		[[6, 6, 6, 5, 5, 5, 5, 5, 5, 5, 6, 6, 6, 6, 6, 6], [e, e, 65_536, 196_608, e, 196_608, e, e, e, e, 65_536, e, e, e, e, e]],
		[
			[[0, 1, 0, 0], [1, 1, 0, 0], [7, 1, 0, 0], [8, 1, 0, 0], [9, 1, 0, 0]],
			[[262_144, 786_432], [262_144, 786_432], 1_048_576, 1_048_576], 53, [1, 1, 0],
		],
		[[6, 6, 5, 5, 5, 5, 5, 5, 5, 5, 6, 6, 6, 6, 6, 6], [e, e, e, e, e, e, e, e, e, e, e, e, e, e, e, e]],
	]
	var ok := got == expected
	var msg := "expected [[orders [particle, op, amount, gain], figures [sums of a, of b, fill of a, of b], steps, [wanted, made, round4]], [cells, amounts] carried out] of five eighths of mercury in a cell 131_072 q over, and the same of nine eighths of water in a cell 131_072 q over beside four of mercury %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_passes_over_an_ordered_particle", ok, msg)


static func _test_a_class_in_one_exchange_only() -> Dictionary:
	## S29: a class takes part in at most one exchange of a pair in a
	## phase: once two classes exchange, no later class pair holding
	## either is asked; a class pair that was wanted and not made leaves
	## its classes free (in a pair without the pace). Three classes,
	## mercury (0), sand (1) and water (2), a horizontal pair of full
	## cells; the class pairs are asked in the order (0, 1), (0, 2), (1,
	## 2). a holds four eighths of mercury (indices 0 to 3) and four of
	## water (4 to 7).
	##   - b holds six eighths of sand (8 to 13) and two of water (14,
	##     15). Mercury and sand: g = 360_448 * (0 - 524_288) < 0, the
	##     amount 262_144: two eighths of mercury cross (the third
	##     stops) and two of sand (8, 9; the third stops): equal, made.
	##     The sums: a 262_144, 262_144 and 524_288; b 262_144, 524_288
	##     and 262_144. Mercury and water, sand and water: not asked. On
	##     those sums sand and water would exchange: g = 2 * 24_576 *
	##     ((262_144 - 262_144) + (524_288 - 262_144)) > 0, the amount
	##     131_072: an eighth of water out of a (4) against one of sand
	##     out of b (10, the first without an order). Neither holds an
	##     order. Steps: 16 + 3; 16 + 3; 3 and 3.
	##   - b holds 600_000 q of sand (8) and water of three eighths and
	##     55_360 q (9 to 12). Mercury and sand: the amount 262_144; two
	##     eighths of mercury would cross (3 entries); the sand's one
	##     particle would pass and stops, a holds no sand and no other
	##     sand stays in b: 0 (1 entry of b, 8 of a, 5 of b): not made,
	##     and both classes stay free. Mercury and water: g = 2 *
	##     204_800 * (0 - 524_288) + 2 * 24_576 * 600_000 =
	##     -185_257_164_800, the amount 185_257_164_800 / 819_200 =
	##     226_144. Mercury: one eighth crosses, the second stops, rest
	##     95_072, no mercury in b: the stopper crosses and gives 131_072
	##     - 95_072 = 36_000 to particle 2 (2 of a, 5 of b, 8 of a).
	##     Water: particle 9 crosses, particle 10 stops and gives 95_072
	##     to a's first water (4) (3 of b, the sand's among them, 8 of
	##     a). Equal, 226_144: made. Sand and water: not asked. Steps: 13
	##     + 3; 13 + 3; 3 and 14; 15 and 11. Two wanted, one made.
	## Break: ask every class pair (water and sand would exchange behind
	## the mercury's exchange: particles 4 and 10), or bar a class from
	## a later exchange for one that was not made (mercury and water
	## would not sort beside the sand).
	var in_a: Array = [_mercury(_eighths(4)), _water(_eighths(4))]
	var first := _stand(true, in_a, [_sand(_eighths(6)), _water(_eighths(2))])
	var second := _stand(true, in_a, [_sand([600_000]), _water(_eighths(3) + [55_360])])
	var got: Array = [_planned(first, true), _planned(second, true)]
	var expected: Array = [
		[
			[[0, 1, 0, 0], [1, 1, 0, 0], [8, 1, 0, 0], [9, 1, 0, 0]],
			[[262_144, 262_144, 524_288], [262_144, 524_288, 262_144], 1_048_576, 1_048_576], 44, [1, 1, 0],
		],
		[
			[[0, 1, 0, 0], [1, 3, 36_000, 0], [2, 4, 36_000, 0], [4, 132, 95_072, 0], [9, 1, 0, 0], [10, 2, 95_072, 0]],
			[[298_144, 0, 750_432], [226_144, 600_000, 222_432], 1_048_576, 1_048_576], 75, [2, 1, 0],
		],
	]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], figures [sums of a, of b, fill of a, of b], steps, [wanted, made, round4]] of mercury and water beside sand and water, the sand in eighths and in one particle %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_a_class_in_one_exchange_only", ok, msg)


static func _test_amounts_summed_once() -> Dictionary:
	## S29: the amounts that can take part, by class and by cell, are
	## summed once before the first class pair, over the taking-part
	## particles without an order; t_max is the least of the two
	## classes' amounts on their giving sides. Horizontal pairs.
	##   - A particle with an order is left out. a holds mercury of
	##     900_000 q (index 0) and 50_000 q (1) and 198_576 q of water
	##     (2), 100_000 q over a cell; b 300_000 q of mercury (3) and
	##     648_576 q of water (4), 100_000 q under. The single transfer
	##     of mercury is the point 100_000: particle 0 stops and gives
	##     100_000 to particle 3, unpaced (1 + 1 + 2 steps); water: 0 (1
	##     step). The sums: a mercury 850_000, b 400_000; water 198_576
	##     and 648_576; both fills 1_048_576. The exchange: |g| / (2 *
	##     h) = (850_000 - 400_000) / 2 = 225_000, but the mercury that
	##     can take part in a is particle 1 alone: t = t_max = 50_000.
	##     Mercury: particle 0 is passed over, particle 1 crosses
	##     (50_000), nothing left (3 entries). Water: b's particle stops
	##     and gives 50_000 to a's (2 of b, 3 of a). Equal in the first
	##     round: made as delivered. Steps: 5; 4 and 1; 5 + 1; 3 and 5.
	##     (With the running sum for the amount, t = 225_000 and the
	##     same exchange is found in a second round, 8 steps more.)
	##   - A particle that takes no part is left out. a holds eight
	##     eighths of water; b four of water and four of steam, a gas,
	##     which takes no part beside a liquid. Classes: water (0) and
	##     steam (1). g = 2 * 16_375 * (524_288 - 1_048_576) < 0: water
	##     would pass a to b against steam; the steam that can take part
	##     in b is 0: t = 0, not wanted. Steps: 16 + 2; 16 + 1.
	##   - One walk of each list, whatever the class pairs. Each cell
	##     holds an eighth of mercury, of sand and of water: three class
	##     pairs, every g = 0. Steps: 6 + 3; 6 + 3.
	## Break: sum the amounts from the class sums (the first pair's
	## second round), count a gas beside a liquid (an exchange wanted
	## that no walk can deliver), or sum again for every class pair (the
	## third pair's steps: 30).
	var ordered := _stand(true, [_mercury([900_000, 50_000]), _water([198_576])], [_mercury([300_000]), _water([648_576])])
	var gas := _stand(true, [_water(_eighths(8))], [_water(_eighths(4)), [H.STEAM, GAS, _eighths(4)]])
	var level_row: Array = [_mercury(_eighths(1)), _sand(_eighths(1)), _water(_eighths(1))]
	var level := _stand(true, level_row, level_row)
	var got: Array = [_planned(ordered, true), _planned(gas, true), _planned(level, true)]
	var e := EIGHTH
	var expected: Array = [
		[
			[[0, 2, 100_000, 0], [1, 1, 0, 0], [2, 132, 50_000, 0], [3, 132, 100_000, 0], [4, 2, 50_000, 0]],
			[[800_000, 248_576], [450_000, 598_576], 1_048_576, 1_048_576], 24, [1, 1, 0],
		],
		[[], [[1_048_576, 0], [524_288, 524_288], 1_048_576, 1_048_576], 35, [0, 0, 0]],
		[[], [[e, e, e], [e, e, e], 393_216, 393_216], 18, [0, 0, 0]],
	]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], figures [sums of a, of b, fill of a, of b], steps, [wanted, made, round4]] of a pair whose large mercury particle gave in the single transfer, of water beside water and a gas, and of a level pair of three classes %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_amounts_summed_once", ok, msg)


static func _test_two_made_in_one_pair() -> Dictionary:
	## S29: two exchanges made in one pair, which takes four classes (a
	## class is in one exchange at the most), the second planned on the
	## class sums the first left. The classes, densest first: mercury
	## (0) 221_184, sand (1) 40_960, water (2) 16_384, ash (3) 8192; the
	## class pairs are asked in the order (0, 1), (0, 2), (0, 3), (1, 2),
	## (1, 3), (2, 3). With d_j = class j's amount in b less its amount in
	## a, and hh a's height over b, S15's closed form on four classes is
	##   g(0, 1) = 2 * 180_224 * (d_0 - hh)
	##   g(0, 2) = 2 * 204_800 * (d_0 - hh) + 2 * 24_576 * d_1
	##   g(1, 3) = 2 * 32_768 * (d_0 + d_1 - hh) + 2 * 8192 * d_2
	## (the header's form: the denser class's slope over the classes up
	## to it, and each class between the two by its density over the
	## lighter's), and h is twice the two densities' difference: 360_448,
	## 409_600 and 65_536. An eighth is e = 131_072 q.
	##
	## The first pair, horizontal (hh = 0), both cells exactly full, so no
	## single transfer. a holds three eighths of mercury (indices 0 to 2),
	## sand of e, e and 65_536 q (3 to 5), an eighth of water (6) and ash
	## of e and 65_536 q (7, 8); b an eighth of water (9) and seven of ash
	## (10 to 16). The sums: a [393_216, 327_680, 131_072, 196_608], b
	## [0, 0, 131_072, 917_504]. Nothing holds an order, so the amounts
	## that can take part are the sums.
	##   - (0, 1): g = 360_448 * (0 - 393_216) < 0: mercury would pass a
	##     to b against sand out of b, and b holds no sand: t_max = 0, no
	##     exchange wanted.
	##   - (0, 2), **the first exchange**: g = 409_600 * -393_216 + 49_152
	##     * -327_680 = -161_061_273_600 - 16_106_127_360 =
	##     -177_167_400_960 < 0: mercury passes a to b and water b to a.
	##     |g| / (2 * h) = 177_167_400_960 / 819_200 = 216_268, over t_max
	##     = min(393_216, b's water 131_072, FRAC_ONE) = 131_072: t =
	##     131_072. Round 1: mercury out of a: the first eighth (0)
	##     crosses, the second stops the prefix, nothing is left (2
	##     entries of a); water out of b: its one eighth (9) crosses and
	##     the walk ends with the list (8 entries). 131_072 each way:
	##     made in the first round, as delivered. **The sums it leaves**:
	##     a [262_144, 327_680, 262_144, 196_608], b [131_072, 0, 0,
	##     917_504].
	##   - (0, 3) and (1, 2): mercury and water are taken; not asked.
	##   - (1, 3), **the second exchange, on those sums**: d_0 = 131_072
	##     - 262_144 = -131_072, d_1 = -327_680, d_2 = 0 - 262_144 =
	##     -262_144: g = 65_536 * -458_752 + 16_384 * -262_144 =
	##     -30_064_771_072 - 4_294_967_296 = -34_359_738_368 < 0: sand
	##     passes a to b and ash b to a. |g| / (2 * h) = 34_359_738_368
	##     / 131_072 = 262_144, under t_max = min(a's sand 327_680, b's
	##     ash 917_504, FRAC_ONE): t = 262_144, the form's own amount.
	##     Round 1: sand out of a: the walk passes the three mercury,
	##     two eighths of sand (3, 4) cross, the 65_536 q would pass the
	##     amount and stops, nothing is left (6 entries); ash out of b:
	##     the walk passes the water, two eighths (10, 11) cross, the
	##     third stops (4 entries). 262_144 each way: made in the first
	##     round. The sums: a [262_144, 65_536, 262_144, 458_752], b
	##     [131_072, 262_144, 0, 655_360]; both fills stand.
	##   - (2, 3): taken.
	##   Nobody holds and nobody pays: a horizontal pair has no pace. Six
	##   crossers (1), no share. Steps: 17 gathered, 4 classes; 17 for
	##   the amounts, 6 class pairs, 2 and 8, 6 and 4: 64. Carried out:
	##   particles 0, 3 and 4 stand in b (cell 6), particles 9, 10 and
	##   11 in a (cell 5), every amount as it was.
	##   On the sums as the pair was found (d_0 = -393_216, d_2 = 0) the
	##   second exchange would read g = 65_536 * -720_896 =
	##   -47_244_640_256, |g| / (2 * h) = 360_448, held to t_max =
	##   327_680: all three sand cross, and of the ash two eighths cross
	##   and the third gives 65_536 q to a's smaller ash (8): 327_680
	##   each way.
	##
	## The second pair, vertical (hh = FRAC_ONE; a in an odd row: no
	## EVEN), both cells full, the pace's: who holds and who pays. a
	## holds an eighth of mercury (0) and one of sand (1), each with a
	## stored credit of 60_480, and six of water (2 to 7); b four eighths
	## of water (8 to 11) and four of ash (12 to 15). The sums: a
	## [131_072, 131_072, 786_432, 0], b [0, 0, 524_288, 524_288]. Every
	## particle of a is upper (16).
	##   - (0, 1): g < 0, mercury down against sand up, and b holds no
	##     sand: t_max = 0, not wanted, no holder made, both classes free.
	##   - (0, 2), the first exchange: g = 409_600 * (-131_072 -
	##     1_048_576) + 49_152 * -131_072 = -483_183_820_800 -
	##     6_442_450_944 = -489_626_271_744 < 0: mercury passes down.
	##     |g| / (2 * h) = 597_688, over t_max = min(131_072, 524_288,
	##     FRAC_ONE): t = 131_072. The gain: water is the medium (the
	##     larger amount, 1_310_720 q against 131_072): 10_922 * 204_800
	##     / 221_184 = 10_112, times 157_286 / 314_572 = 5056. The
	##     mercury is a holder (8) with the gain 5056 and is due: 60_480
	##     + 5056 = 65_536 (8 entries, the upper list). Round 1: mercury
	##     out of a: the due holder crosses, the walk ends with the list
	##     (8 entries); a whole particle crossed, so water may cross
	##     whole: b's first eighth (8) crosses, the second stops (2
	##     entries). 131_072 each way: made. The holder crosses and pays:
	##     16 + 8 + 1 + 64 = 89. The sums: a [0, 131_072, 917_504, 0], b
	##     [131_072, 0, 393_216, 524_288].
	##   - (0, 3) and (1, 2): taken.
	##   - (1, 3), the second exchange, on those sums: d_0 = 131_072,
	##     d_1 = -131_072, d_2 = 393_216 - 917_504 = -524_288: g = 65_536
	##     * (0 - 1_048_576) + 16_384 * -524_288 = -68_719_476_736 -
	##     8_589_934_592 = -77_309_411_328 < 0: sand passes down. |g| /
	##     (2 * h) = 589_824, over t_max = min(131_072, 524_288,
	##     FRAC_ONE): t = 131_072. The gain: ash is the medium (524_288 q
	##     against 131_072), viscosity 0, unpaced: 10_922 * 32_768 /
	##     40_960 = 357_892_096 / 40_960 = 8737. The sand is a holder
	##     with the gain 8737 and is due: 60_480 + 8737 = 69_217 (8
	##     entries). Round 1: sand out of a: the due holder crosses (8
	##     entries); ash out of b: the walk passes the four water, the
	##     first ash (12) crosses, the second stops (6 entries). 131_072
	##     each way: made. The holder crosses and pays: 89. The sums: a
	##     [0, 0, 917_504, 131_072], b [131_072, 131_072, 393_216,
	##     393_216].
	##   - (2, 3): taken.
	##   Steps: 16 gathered, 4 classes; 16 for the amounts, 6 class
	##   pairs; 8 for the holders, 8 and 2; 8 for the holders, 8 and 6:
	##   82. Carried out (phase 3): particles 0 and 1 stand in b (cell
	##   7), particles 8 and 12 in a (cell 4).
	##   On the sums as found (d_0 = -131_072, d_2 = -262_144) the
	##   second exchange would read g = 65_536 * -1_310_720 + 16_384 *
	##   -262_144 = -90_194_313_216, |g| / (2 * h) = 688_128, held to
	##   the same t_max: the same exchange. Gravity asks far more than
	##   the particles allow in a full vertical pair, so this pair pins
	##   who holds and pays in two exchanges of one pair, and the first
	##   pair the second exchange's amount.
	## Break: the plan's running sums not moved after an exchange (the
	## second exchange of the first pair planned on the sums as found:
	## 327_680 q each way, particle 5 crossing and particle 12 giving a
	## share to particle 8; the figures of both pairs), or the second
	## exchange's g and h taken from the pair's sums as found, or a pair
	## that stops asking after its first made exchange.
	var e := EIGHTH
	var level := _stand(true,
		[_mercury(_eighths(3)), _sand([e, e, 65_536]), _water(_eighths(1)), _ash([e, 65_536])],
		[_water(_eighths(1)), _ash(_eighths(7))])
	var paced := _stand(false,
		[_mercury(_eighths(1)), _sand(_eighths(1)), _water(_eighths(6))],
		[_water(_eighths(4)), _ash(_eighths(4))],
		[[0, W_CREDIT, 60_480], [1, W_CREDIT, 60_480]])
	var got: Array = [_planned(level, true), _carried(level, true), _planned(paced, false), _carried(paced, false)]
	var expected: Array = [
		[
			[[0, 1, 0, 0], [3, 1, 0, 0], [4, 1, 0, 0], [9, 1, 0, 0], [10, 1, 0, 0], [11, 1, 0, 0]],
			[[262_144, 65_536, 262_144, 458_752], [131_072, 262_144, 0, 655_360], 1_048_576, 1_048_576], 64, [2, 2, 0],
		],
		[
			[6, 5, 5, 6, 6, 5, 5, 5, 5, 5, 5, 5, 6, 6, 6, 6, 6],
			[e, e, e, e, e, 65_536, e, e, 65_536, e, e, e, e, e, e, e, e],
		],
		[
			[
				[0, 89, 0, 5056], [1, 89, 0, 8737], [2, 16, 0, 0], [3, 16, 0, 0], [4, 16, 0, 0], [5, 16, 0, 0], [6, 16, 0, 0],
				[7, 16, 0, 0], [8, 1, 0, 0], [12, 1, 0, 0],
			],
			[[0, 0, 917_504, 131_072], [131_072, 131_072, 393_216, 393_216], 1_048_576, 1_048_576], 82, [2, 2, 0],
		],
		[
			[7, 7, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 4, 7, 7, 7],
			[e, e, e, e, e, e, e, e, e, e, e, e, e, e, e, e],
		],
	]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], figures [sums of a, of b, fill of a, of b], steps, [wanted, made, round4]] and then [cells, amounts] once carried out, of a level pair of four classes in which mercury and water exchange and then sand and ash, and the same of a paced pair %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_two_made_in_one_pair", ok, msg)
