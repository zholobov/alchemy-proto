class_name TestLiquidSettlePace
extends RefCounted
## Unit tests for the sink pace of the settle stage's flat law, stage
## 14b (settling amendment 3 of 2026-12-26, 5.6's S30, 5.10's
## derivations; its plan's Task F4): what a pair's plan (LiqSettlePlan)
## and the apply (LiqSettleApply) do in a vertical pair of more than one
## class, a paced pair. Nothing of the substep calls them yet: these
## tests do, and the two runs over many substeps call the phase whole
## (LiqSettlePhase.run). Every expected value is an integer derived in
## its test's comment and compared by equality (exact T1).
##
## The pace (S30; the measured code is LiqSettleFlat._exchanges, _deliver
## and _apply of spike 7 under the candidate's switches):
##   - every live particle of the upper cell is marked UPPER (16), with
##     EVEN (32) when the upper cell's row is even;
##   - an exchange is planned only where the denser class passes down;
##   - when one is wanted, the upper cell's taking-part particles of the
##     denser class are holders (HOLDER, 8), each written the gain of
##     the two classes (S18's rate: SINK_Q * (rho_h - rho_l) / rho_h,
##     slowed by SHARE_PACE_Q over the medium's viscosity where that is
##     larger, the medium the class of the two with the larger amount in
##     the pair), a particle that already holds an order among them;
##   - a holder is due when its stored credit plus the gain is POS_ONE
##     = 65_536 or more; only a due holder crosses whole or stops the
##     prefix; the down side's share is at most the cap, 16 * the gain;
##     a crossing with change is not held to it;
##   - no particle of the lighter class crosses whole unless the down
##     side moved a whole particle or a crossing with change, or a due
##     holder that stopped the prefix gave the share;
##   - who pays (PAY, 64): every holder that crosses whole, the giver of
##     a crossing with change, and a due holder that gave the share when
##     the lighter side moved a whole particle by the prefix rule;
##   - the apply stores, of an upper particle: a holder's stored credit
##     plus its gain, less POS_ONE when it crosses or pays, less its
##     gain as well when it crosses on an even row; 0 for one that is no
##     holder; held to -POS_ONE and POS_ONE.
##
## The figures the suite leans on. In a vertical pair of two classes,
## with s_a and s_b the denser class's amount above and below, g = h *
## (s_b - s_a - 1_048_576): the denser class passes down while the lower
## cell is not full of it, and |g| / (2 * h) = (1_048_576 + s_a - s_b) /
## 2. The gains: mercury (221_184) through water (16_384), water the
## medium: 10_922 * 204_800 / 221_184 = 10_112, slowed by water's
## viscosity 314_572 = 2 * SHARE_PACE_Q: 5056, the cap 80_896; mercury
## the medium (157_286, not over SHARE_PACE_Q): 10_112, the cap 161_792;
## sand (40_960) through water: 10_922 * 24_576 / 40_960 = 6553, slowed:
## 3276, the cap 52_416. Water shares half (S12), mercury and sand whole.
## An eighth is 131_072 q. Every cell of these scenes stands exactly
## full unless its test says otherwise, so the plan's single transfers
## order nothing (their interval is the point 0) and count one step a
## class.
##
## How a plan is read. _planned runs the plan of the fixture's pair with
## a tally and returns [the orders, the plan's figures, its steps, the
## tally's [exchanges_wanted, exchanges_made, waits]]: the orders are
## [particle, op word, amount word, gain word] of every particle with a
## word that is not 0; the figures [the class sums of a, of b, the fill
## of a, of b] as the plan left them. The op words: CROSS 1, GIVE 2,
## RECV 4, HOLDER 8, UPPER 16, EVEN 32, PAY 64, SEAT 128. steps counts
## the list entries the plan visited: the two lists' lengths for the
## gather, one a class asked; then the two lists' lengths for the
## amounts that can take part, one a class pair, the upper list's length
## where holders are made, and each round's two deliveries (a delivery:
## the entries of the giving list walked, the whole list on a side where
## nothing stops the prefix; the other list's length when a remainder
## seeks a receiver; the giving list's length when it seeks a change's
## taker). _applied carries the orders out (LiqSettleApply.run in the
## fixture's phase) and returns [cell, stored credit, amount] of the
## particles named.
##
## The fixtures: the odd one is LiquidTestHelpers' vertical pair (a 3x4
## walled state, a = 4 in row 1, b = 7 below it, phase 3); the even one
## a 3x5 walled state with a = 7 in row 2 and b = 10 below it (phase 2;
## the cell above a stays empty).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

## An eighth of a cell, the spawned particle's amount, 131_072.
const EIGHTH := LiquidConstants.SPAWN_AMOUNT_Q
const FRAC_ONE := FixedMath.FRAC_ONE
const LIQUID := LiquidConstants.KIND_LIQUID
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_CREDIT := LiquidConstants.W_SINK_CREDIT
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A


static func run_tests() -> Array:
	return [
		_test_holders_and_gain(),
		_test_holder_with_an_order_is_still_a_holder(),
		_test_due_on_both_sides_of_pos_one(),
		_test_lighter_whole_particle_needs_a_passage(),
		_test_due_holders_share_is_the_passage(),
		_test_cap_holds_a_share_not_a_change(),
		_test_who_pays_even_and_odd_row(),
		_test_giver_pays_only_against_a_whole_crosser(),
		_test_upper_non_holder_resets(),
		_test_stored_range(),
		_test_tracer_first_passage_at_substep_13(),
		_test_tracer_six_rows_by_substep_78(),
		_test_grain_passes_whole_and_water_rises_as_a_share(),
	]


static func _a(even: bool) -> int:
	## Cell a of the fixture's pair: (1, 2) = 7 of the even fixture, (1,
	## 1) = 4 of the odd one.
	return 7 if even else 4


static func _b(even: bool) -> int:
	## Cell b of the fixture's pair, the cell below a (the fixtures are
	## three cells wide).
	return _a(even) + 3


static func _stand(even: bool, rows_a: Array, rows_b: Array, words: Array = []) -> LiquidState:
	## The fixture (the header) laid from rows of [substance, kind,
	## amounts], cell a's and then cell b's, the particle indices in the
	## order laid; each of words, [particle, word, value], stored; and
	## this substep's stage 3 fields formed over the particles as they
	## lie, the lists among them.
	var s := L.state(3, 5) if even else L.settle_pair(false)
	_lay_rows(s, _a(even), rows_a)
	_lay_rows(s, _b(even), rows_b)
	for row: Array in words:
		var i: int = row[0]
		var word: int = row[1]
		var value: int = row[2]
		s.set_particle(i, word, value)
	L.settle_fields(s)
	return s


static func _lay_rows(s: LiquidState, cell: int, rows: Array) -> void:
	## Lays rows of [substance, kind, amounts] in the cell, in order.
	for row: Array in rows:
		var sub: int = row[0]
		var kind: int = row[1]
		var amounts: Array[int] = []
		amounts.assign(row[2])
		L.lay(s, cell, sub, kind, amounts)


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


static func _planned(s: LiquidState, even: bool) -> Array:
	## The fixture's pair planned with a tally: [the orders, the plan's
	## figures [sums of a, of b, fill of a, of b], its steps, the tally's
	## [exchanges_wanted, exchanges_made, waits]].
	var tally := LiqSettleTally.new()
	var plan := LiqSettlePlan.new(s, _a(even), _b(even), false, tally)
	plan.run()
	return [
		_orders(s), [Array(plan.sums_a), Array(plan.sums_b), plan.fill_a, plan.fill_b], plan.steps,
		[tally.exchanges_wanted, tally.exchanges_made, tally.waits],
	]


static func _applied(s: LiquidState, even: bool, who: Array) -> Array:
	## The orders carried out by the apply in the fixture's phase (2 for
	## the even fixture, 3 for the odd one): [cell, stored credit,
	## amount] of each particle of who.
	LiqSettleApply.run(s, 2 if even else 3)
	var got: Array = []
	for i: int in who:
		got.append([s.cell_of_particle(i), s.particle(i, W_CREDIT), s.particle(i, W_AMOUNT)])
	return got


static func _upper(from: int, to: int, bits: int = 16) -> Array:
	## The orders [i, bits, 0, 0] of the particles from to to, the upper
	## cell's particles that are marked and hold nothing else.
	var rows: Array = []
	for i in range(from, to + 1):
		rows.append([i, bits, 0, 0])
	return rows


static func _tracer(even: bool, credit: int) -> LiquidState:
	## 5.10's tracer: an eighth of mercury (index 0, its stored credit as
	## given) with seven of water (1 to 7) over eight eighths of water (8
	## to 15), both cells exactly full.
	return _stand(even, [_mercury(_eighths(1)), _water(_eighths(7))], [_water(_eighths(8))], [[0, W_CREDIT, credit]])


static func _test_holders_and_gain() -> Dictionary:
	## S30: an exchange that is wanted makes the upper cell's taking-part
	## particles of the denser class holders, each written the gain of
	## the two classes; one that is not due passes nothing; and an
	## exchange in which the denser class would not pass down is not
	## planned at all (no holder, not wanted).
	##   - The tracer, credit 0. g = 409_600 * (0 - 131_072 - 1_048_576)
	##     < 0: mercury passes down; |g| / (2 * h) = 589_824, over t_max
	##     = min(131_072, 1_048_576, FRAC_ONE): t = 131_072. Water is the
	##     medium (1_966_080 q against 131_072): the gain is 5056. The
	##     mercury particle is a holder (16 + 8 = 24), not due (5056 is
	##     under 65_536): the pair waits. The round: mercury out of a, a
	##     paced side: the holder may neither cross nor stop the prefix:
	##     it is the giver, and b holds no mercury to receive: 0 (8
	##     entries of a, 8 of b). Nothing passed down, so no water may
	##     cross whole: b's first eighth would give 131_072 to a's first
	##     water (8 of b, 8 of a). Totals 0 and 131_072: v = 0, no
	##     exchange. Steps: 16 + 2; 16 + 1; 8 for the holders; 16 and 16.
	##   - Mercury the medium. a holds eight eighths of mercury (0 to
	##     7); b four of mercury (8 to 11) and four of water (12 to 15):
	##     mercury 1_572_864 q against 524_288. g = 409_600 * (524_288 -
	##     1_048_576 - 1_048_576) < 0; |g| / (2 * h) = 786_432, over
	##     t_max = min(1_048_576, 524_288, FRAC_ONE) = 524_288. The gain
	##     is 10_112, written on each of a's eight (24). The round:
	##     mercury: the first holder is the giver and b's first mercury
	##     receives min(524_288, 131_072, 917_504) = 131_072, under the
	##     cap 161_792 (8 entries of a, 8 of b); water: no whole
	##     particle, and a holds no water to receive: 0 (8 of b, 8 of
	##     a). v = 0. Steps as the tracer's: 75.
	##   - The denser class would pass up. a holds seven eighths of
	##     water (0 to 6), 131_072 q under a cell; b seven eighths of
	##     mercury and 130_972 q (7 to 14) and 1100 q of sand, sediment
	##     (15): 1000 q over a cell. Classes: mercury (0), sand (1),
	##     water (2). The single transfers: the interval is [-131_072,
	##     -1000], and gravity holds each class at its upper end: 1000 q
	##     b to a. Mercury: the first eighth stops the prefix, a holds no
	##     mercury, and 1000 is under SIZE_MIN_Q: nothing (1 + 1 + 7
	##     steps). Sand: its one particle stops, a holds no sand, 1000
	##     is under SIZE_MIN_Q: nothing (1 + 9 + 7). Water: b holds none
	##     (1 + 9). The exchanges: mercury and sand: g = 2 * 180_224 *
	##     (1_048_476 - 1_048_576) = -36_044_800 < 0: mercury would pass
	##     down, and a holds none: t = 0. Mercury and water: g = 2 * 204_800 * (-100)
	##     + 2 * 24_576 * 1100 = 13_107_200 > 0: water would pass down
	##     and mercury up, 13_107_200 / 819_200 = 16 q: not planned. Sand
	##     and water: g = 2 * 24_576 * (1_049_576 - 1_048_576) > 0: not
	##     planned (S15's form with a class between the two: g = 2 *
	##     (rho_i - rho_j) * (b's amount less a's of the classes down to
	##     i, less 1_048_576) + 2 * (rho_l - rho_j) * (b's less a's of
	##     the class l between). a's water is marked upper and nothing
	##     else. Steps:
	##     16; 9, 17 and 10; 16 + 3.
	## Break: write the gain of the wrong medium, make holders of the
	## water, or plan the exchange that passes the lighter class down
	## (a's water would be holders, 24, and one exchange wanted).
	var waiting := _tracer(false, 0)
	var medium := _stand(false, [_mercury(_eighths(8))], [_mercury(_eighths(4)), _water(_eighths(4))])
	var upward := _stand(false, [_water(_eighths(7))], [_mercury(_eighths(7) + [130_972]), [H.SAND, SEDIMENT, [1100]]])
	var got: Array = [_planned(waiting, false), _planned(medium, false), _planned(upward, false)]
	var e := EIGHTH
	var expected: Array = [
		[[[0, 24, 0, 5056]] + _upper(1, 7), [[e, 7 * e], [0, 8 * e], 1_048_576, 1_048_576], 75, [1, 0, 1]],
		[
			[[0, 24, 0, 10_112], [1, 24, 0, 10_112], [2, 24, 0, 10_112], [3, 24, 0, 10_112], [4, 24, 0, 10_112], [5, 24, 0, 10_112],
				[6, 24, 0, 10_112], [7, 24, 0, 10_112]],
			[[8 * e, 0], [4 * e, 4 * e], 1_048_576, 1_048_576], 75, [1, 0, 1],
		],
		[_upper(0, 6), [[0, 0, 7 * e], [1_048_476, 1100, 0], 917_504, 1_049_576], 71, [0, 0, 0]],
	]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], figures [sums of a, of b, fill of a, of b], steps, [wanted, made, waits]] of the tracer waiting, of mercury over mercury and water, and of water over a cell 1000 q over with mercury and sand %s; got %s" % [
		str(expected), str(got)]
	return H.result("pace_holders_and_gain", ok, msg)


static func _ordered_holder(even: bool, credit: int) -> LiquidState:
	## A pair whose single transfer orders one of two holders: a holds
	## two eighths of mercury (indices 0 and 1, index 0's stored credit
	## as given) and six of water (2 to 7), exactly full; b seven eighths
	## of water (8 to 14), 131_072 q under a cell.
	return _stand(even, [_mercury(_eighths(2)), _water(_eighths(6))], [_water(_eighths(7))], [[0, W_CREDIT, credit]])


static func _test_holder_with_an_order_is_still_a_holder() -> Dictionary:
	## S30: the holders' walk passes over nothing: a particle that
	## already holds an order of this phase is made a holder with the
	## others. _ordered_holder, odd, credit 0.
	##   The single transfers. Mercury: the interval is [0, 131_072] (b's
	##   room) and gravity holds it at its upper end: the first eighth
	##   (0) crosses and the second stops with nothing left (1 + 2
	##   steps). Water: the interval is [-131_072, 0] and gravity asks
	##   water down: 0 (1 step). The sums: mercury 131_072 q a cell.
	##   The exchange: g = 409_600 * (131_072 - 131_072 - 1_048_576) < 0;
	##   |g| / (2 * h) = 524_288, over t_max = 131_072 (particle 1 alone
	##   can take part). The gain is 5056 (water the medium). Holders:
	##   particle 1, and particle 0, which holds its crossing: 16 + 8 + 1
	##   = 25 and 24. The round: mercury: particle 0 is passed over (its
	##   order), particle 1 is not due and gives; b's list holds no
	##   mercury: 0 (8 entries of a, 7 of b). Water: no whole particle;
	##   b's first would give to a's first (7 of b, 8 of a). v = 0.
	##   Steps: 15; 3 and 1; 15 + 1; 8; 15 and 15.
	##   Carried out: particle 0 crosses and, a holder, pays POS_ONE for
	##   it: 0 + 5056 - 65_536 = -60_480 (the code's: a holder that
	##   crosses by the pair's single transfer pays as one that crosses
	##   by the exchange); particle 1 stores 5056.
	## Break: pass the holders' walk over a particle with an order
	## (particle 0 would read 17 and store 0).
	var s := _ordered_holder(false, 0)
	var got: Array = [_planned(s, false), _applied(s, false, [0, 1])]
	var e := EIGHTH
	var expected: Array = [
		[[[0, 25, 0, 5056], [1, 24, 0, 5056]] + _upper(2, 7), [[e, 6 * e], [e, 7 * e], 917_504, 1_048_576], 73, [1, 0, 1]],
		[[7, -60_480, e], [4, 5056, e]],
	]
	var ok := got == expected
	var msg := "expected [[orders [particle, op, amount, gain], figures [sums of a, of b, fill of a, of b], steps, [wanted, made, waits]], [cell, credit, amount] of the two mercury particles carried out] of two holders, the first crossing by the single transfer %s; got %s" % [
		str(expected), str(got)]
	return H.result("pace_holder_with_an_order_is_still_a_holder", ok, msg)


static func _test_due_on_both_sides_of_pos_one() -> Dictionary:
	## S30: a holder is due when its stored credit plus the gain is
	## POS_ONE = 65_536 or more. The tracer, gain 5056.
	##   - Stored 60_479: 65_535: not due: holders_and_gain's waiting
	##     plan (75 steps); carried out, the holder stores 65_535 and
	##     stays.
	##   - Stored 60_480: 65_536: due. Mercury out of a: the holder
	##     crosses whole (131_072 is no more than 131_072), nothing left
	##     (8 entries: the walk meets no stopper). A particle passed
	##     down, so water may cross whole: b's first eighth (8) crosses
	##     and the second stops with nothing left (2 entries). Equal in
	##     the first round: made. The holder pays: 16 + 8 + 1 + 64 = 89.
	##     Steps: 16 + 2; 16 + 1; 8; 8 and 2. Carried out: the holder
	##     stands in b with 60_480 + 5056 - 65_536 = 0 and particle 8 in
	##     a.
	## Break: test the stored credit alone (60_480 is under POS_ONE: the
	## second waits), or ask more than POS_ONE (65_536 itself waits).
	var under := _tracer(false, 60_479)
	var at := _tracer(false, 60_480)
	var got: Array = [_planned(under, false), _applied(under, false, [0, 8]), _planned(at, false), _applied(at, false, [0, 8])]
	var e := EIGHTH
	var expected: Array = [
		[[[0, 24, 0, 5056]] + _upper(1, 7), [[e, 7 * e], [0, 8 * e], 1_048_576, 1_048_576], 75, [1, 0, 1]],
		[[4, 65_535, e], [7, 0, e]],
		[[[0, 89, 0, 5056]] + _upper(1, 7) + [[8, 1, 0, 0]], [[0, 8 * e], [e, 7 * e], 1_048_576, 1_048_576], 53, [1, 1, 0]],
		[[7, 0, e], [4, 0, e]],
	]
	var ok := got == expected
	var msg := "expected [the plan [orders, figures, steps, [wanted, made, waits]] and [cell, credit, amount] of particles 0 and 8 carried out] of the tracer at a stored credit of 60_479 and of 60_480 %s; got %s" % [
		str(expected), str(got)]
	return H.result("pace_due_on_both_sides_of_pos_one", ok, msg)


static func _test_lighter_whole_particle_needs_a_passage() -> Dictionary:
	## S30: no particle of the lighter class crosses whole unless the
	## down side moved a whole particle (or a crossing with change, or a
	## due holder's share): against a waiting holder's share the lighter
	## class rises as a share. a holds an eighth of mercury (index 0,
	## credit 0) and seven of water (1 to 7); b an eighth of mercury (8)
	## and water of 80_896 q (9), six eighths (10 to 15) and 50_176 q
	## (16). g = 409_600 * (131_072 - 131_072 - 1_048_576) < 0; t = t_max
	## = 131_072. Water the medium: the gain 5056, the cap 80_896. The
	## holder is not due.
	##   The round, v = 131_072. Mercury: the holder gives b's mercury
	##   min(131_072, 131_072, 917_504), held to the cap: 80_896 (8
	##   entries of a, 9 of b). No passage: no water may cross whole,
	##   though the first water of b, 80_896 q, would fit the amount:
	##   it gives min(131_072, 80_896, 917_504) = 80_896 to a's first
	##   water (9 of b, 8 of a). Equal in the first round: two shares,
	##   paced by water to 40_448, under the cap. The holder gives (16 +
	##   8 + 2 = 26) and does not pay; a's water receives seated (16 + 4
	##   + 128 = 148).
	## Steps: 17 + 2; 17 + 1; 8; 17 and 17.
	## Break: let the lighter class cross whole against a share (the
	## 80_896 q particle would cross, and the exchange be made unpaced
	## at 80_896 in a second round).
	var s := _stand(false, [_mercury(_eighths(1)), _water(_eighths(7))], [_mercury(_eighths(1)), _water([80_896] + _eighths(6) + [50_176])])
	var got: Array = _planned(s, false)
	var expected: Array = [
		[[0, 26, 40_448, 5056], [1, 148, 40_448, 0]] + _upper(2, 7) + [[8, 132, 40_448, 0], [9, 2, 40_448, 0]],
		[[90_624, 957_952], [171_520, 877_056], 1_048_576, 1_048_576], 79, [1, 1, 1],
	]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], figures [sums of a, of b, fill of a, of b], steps, [wanted, made, waits]] of a waiting holder's share against water whose first particle is 80_896 q %s; got %s" % [
		str(expected), str(got)]
	return H.result("pace_lighter_whole_particle_needs_a_passage", ok, msg)


static func _passage(even: bool, credit: int) -> LiquidState:
	## A due holder too large to cross, against one whole particle of
	## water: a holds 200_000 q of mercury (index 0, its stored credit as
	## given) and water of six eighths (1 to 6) and 62_144 q (7); b seven
	## eighths of mercury (8 to 14) and one of water (15). Mercury is the
	## medium (1_117_504 q against 979_648): the gain 10_112, the cap
	## 161_792. g = 409_600 * (917_504 - 200_000 - 1_048_576) < 0; |g| /
	## (2 * h) = 165_536, over t_max = min(200_000, 131_072, FRAC_ONE): t
	## = 131_072.
	return _stand(even, [_mercury([200_000]), _water(_eighths(6) + [62_144])], [_mercury(_eighths(7)), _water(_eighths(1))],
		[[0, W_CREDIT, credit]])


static func _test_due_holders_share_is_the_passage() -> Dictionary:
	## S30 (the code's `paceup` with `paydue`): a due holder that stops
	## the prefix and gives the share is the passage: against it the
	## lighter class may cross whole, and the holder pays. _passage, odd.
	##   - Stored 55_424, due (65_536). Mercury: the holder would pass
	##     the amount (200_000 over 131_072) and stops the prefix (1
	##     entry); it gives b's first mercury min(131_072, 200_000,
	##     917_504) = 131_072, under the cap (8 of b). A due holder gave:
	##     water may cross whole: b's eighth (15) crosses (8 entries, the
	##     list's end). Equal in the first round, and a particle crosses:
	##     made as delivered, unpaced. The holder gives and pays: 16 + 8
	##     + 2 + 64 = 90; b's mercury receives seated (132). Steps: 16 +
	##     2; 16 + 1; 8; 9 and 8. Carried out: the holder stores 55_424 +
	##     10_112 - 65_536 = 0 and holds 68_928 q; particle 15 stands in
	##     a.
	##   - Stored 55_423, not due. Mercury: the holder gives 131_072
	##     (the whole list walked: 8 of a, 8 of b). No passage: b's water
	##     gives 131_072 to a's smallest water, the 62_144 q (8 of b, 8
	##     of a). Equal: two shares, paced by water (the more viscous):
	##     65_536, under the cap. The holder gives (26) and does not pay:
	##     it stores 65_535. Steps: 16 + 2; 16 + 1; 8; 16 and 16.
	## Break: keep the lighter class to a share against a due holder's
	## share (the first is paced to 65_536 and nobody pays: the credit
	## stays at POS_ONE and the tracer's pace is lost), or let it cross
	## against one that is not due.
	var due := _passage(false, 55_424)
	var waiting := _passage(false, 55_423)
	var got: Array = [_planned(due, false), _applied(due, false, [0, 15]), _planned(waiting, false), _applied(waiting, false, [0, 15])]
	var e := EIGHTH
	var expected: Array = [
		[
			[[0, 90, 131_072, 10_112]] + _upper(1, 7) + [[8, 132, 131_072, 0], [15, 1, 0, 0]],
			[[68_928, 979_648], [1_048_576, 0], 1_048_576, 1_048_576], 60, [1, 1, 0],
		],
		[[4, 0, 68_928], [4, 0, e]],
		[
			[[0, 26, 65_536, 10_112]] + _upper(1, 6) + [[7, 148, 65_536, 0], [8, 132, 65_536, 0], [15, 2, 65_536, 0]],
			[[134_464, 914_112], [983_040, 65_536], 1_048_576, 1_048_576], 75, [1, 1, 1],
		],
		[[4, 65_535, 134_464], [7, 0, 65_536]],
	]
	var ok := got == expected
	var msg := "expected [the plan [orders, figures, steps, [wanted, made, waits]] and [cell, credit, amount] of particles 0 and 15 carried out] of a holder of 200_000 q due and not due %s; got %s" % [
		str(expected), str(got)]
	return H.result("pace_due_holders_share_is_the_passage", ok, msg)


static func _change(even: bool, ash: bool) -> LiquidState:
	## A due holder whose remainder finds a receiver across the face or
	## none: a holds mercury of 300_000 q (index 0, stored credit
	## 55_424: due) and 100_000 q (1, credit 0) and water of four eighths
	## (2 to 5) and 124_288 q (6); b 798_576 q of mercury (7), which
	## names ash as its first solute when `ash` (mercury's class, another
	## key), and water of an eighth (8) and 118_928 q (9). Mercury is the
	## medium (1_198_576 q against 898_576): the gain 10_112, the cap
	## 161_792. g = 409_600 * (798_576 - 400_000 - 1_048_576) < 0; |g| /
	## (2 * h) = 325_000, over t_max = min(400_000, 250_000, FRAC_ONE): t
	## = 250_000.
	var words: Array = [[0, W_CREDIT, 55_424]]
	if ash:
		words.append([7, W_SOLUTE_A, H.ASH])
	return _stand(even, [_mercury([300_000, 100_000]), _water(_eighths(4) + [124_288])], [_mercury([798_576]), _water([EIGHTH, 118_928])], words)


static func _test_cap_holds_a_share_not_a_change() -> Dictionary:
	## S30: the cap holds the down side's share; a crossing with change
	## is not held to it. _change, odd. Particle 0 is a due holder and
	## particle 1 a holder that is not: the pair waits.
	##   - No receiver across the face (b's mercury is of another key).
	##     Mercury, v = 250_000: the due holder would pass it (300_000)
	##     and stops the prefix (1 entry); b holds no mercury of its key
	##     (3 of b); the rest is over SIZE_MIN_Q and particle 1 can take
	##     the change (100_000 + 50_000): the holder crosses and gives
	##     300_000 - 250_000 = 50_000 to particle 1 (7 of a): 250_000,
	##     past the cap of 161_792. A crossing with change passed: water
	##     may cross whole: both of b's cross, 131_072 + 118_928 =
	##     250_000 (3 entries). Equal in the first round. The holder
	##     crosses, gives and pays: 16 + 8 + 1 + 2 + 64 = 91; particle 1
	##     is a holder that receives unseated: 16 + 8 + 4 = 28. Steps: 10
	##     + 2; 10 + 1; 7; 11 and 3. Carried out: the holder stands in b
	##     with 250_000 q and 55_424 + 10_112 - 65_536 = 0; particle 1
	##     holds 150_000 q and 10_112.
	##   - A receiver across the face (b's mercury plain). Round 1: the
	##     due holder stops and gives b's mercury min(250_000, 300_000,
	##     250_000 of room), held to the cap: 161_792 (1 of a, 3 of b);
	##     water: both cross, 250_000 (3). v = 161_792. Round 2: mercury
	##     161_792 (4); water: the eighth crosses, the second stops, rest
	##     30_720 to a's smallest water, the 124_288 q (3 of b, 7 of a):
	##     161_792. Equal; a particle crosses: made as delivered. The
	##     holder gives and pays (90); b's mercury receives seated.
	##     Steps: 10 + 2; 10 + 1; 7; 7 and 14.
	## Break: hold a change's remainder to the cap (the first pair would
	## pass 161_792 as the second does), or leave the cap off the share
	## (the second would pass 250_000 in one round).
	var change := _change(false, true)
	var share := _change(false, false)
	var got: Array = [_planned(change, false), _applied(change, false, [0, 1]), _planned(share, false)]
	var expected: Array = [
		[
			[[0, 91, 50_000, 10_112], [1, 28, 50_000, 10_112]] + _upper(2, 6) + [[8, 1, 0, 0], [9, 1, 0, 0]],
			[[150_000, 898_576], [1_048_576, 0], 1_048_576, 1_048_576], 44, [1, 1, 1],
		],
		[[7, 0, 250_000], [4, 10_112, 150_000]],
		[
			[[0, 90, 161_792, 10_112], [1, 24, 0, 10_112]] + _upper(2, 5) + [[6, 148, 30_720, 0], [7, 132, 161_792, 0], [8, 1, 0, 0], [9, 2, 30_720, 0]],
			[[238_208, 810_368], [960_368, 88_208], 1_048_576, 1_048_576], 51, [1, 1, 1],
		],
	]
	var ok := got == expected
	var msg := "expected [the plan [orders, figures, steps, [wanted, made, waits]] of a due holder's crossing with change, [cell, credit, amount] of the two mercury particles carried out, the plan of its capped share] %s; got %s" % [
		str(expected), str(got)]
	return H.result("pace_cap_holds_a_share_not_a_change", ok, msg)


static func _test_who_pays_even_and_odd_row() -> Dictionary:
	## S30 as the apply stores it: a holder that crosses or pays stores
	## its credit plus its gain less POS_ONE; one that crosses on an even
	## upper row less its gain as well (after a passage in the phase of
	## even rows it is an upper particle again in the phase of odd rows
	## of the same substep and would gain twice); a giver that pays
	## without crossing pays POS_ONE on either row. Each scene on the
	## odd fixture and on the even one, whose marks hold EVEN (32):
	##   - the tracer, due (stored 60_480, gain 5056): it crosses and
	##     pays: 89, and 121 on the even row. Stored: 60_480 + 5056 -
	##     65_536 = 0, and on the even row 5056 less: -5056.
	##   - _passage, due (stored 55_424, gain 10_112): it gives and
	##     pays, and does not cross: 90 and 122. Stored: 55_424 + 10_112
	##     - 65_536 = 0 on both rows.
	##   - _change's crossing with change (stored 55_424, gain 10_112):
	##     it crosses, gives and pays: 91 and 123. Stored: 0, and on the
	##     even row 10_112 less: -10_112.
	## Break: take the gain from every payer of an even row (the share's
	## giver would store -10_112), or from none (the tracer would gain
	## twice in a substep: six rows in under 78).
	var got: Array = []
	for even: bool in [false, true]:
		var tracer := _tracer(even, 60_480)
		var passage := _passage(even, 55_424)
		var change := _change(even, true)
		var row: Array = []
		for s: LiquidState in [tracer, passage, change]:
			var orders: Array = _planned(s, even)[0]
			var first: Array = orders[0]
			var applied: Array = _applied(s, even, [0])
			var stored: Array = applied[0]
			row.append([first[1], stored[0], stored[1]])
		got.append(row)
	var expected: Array = [
		[[89, 7, 0], [90, 4, 0], [91, 7, 0]],
		[[121, 10, -5056], [122, 7, 0], [123, 10, -10_112]],
	]
	var ok := got == expected
	var msg := "expected [the holder's op word, its cell and its stored credit carried out] of the tracer, of the share's giver and of the giver of a crossing with change, on an odd upper row and on an even one %s; got %s" % [
		str(expected), str(got)]
	return H.result("pace_who_pays_even_and_odd_row", ok, msg)


static func _test_giver_pays_only_against_a_whole_crosser() -> Dictionary:
	## S30: a due holder that gave the share pays when the lighter side
	## moved at least one whole particle by the prefix rule; against a
	## share, or against a crossing with change (whose stopper is no
	## crosser of the prefix), it does not pay and keeps its credit. Odd
	## fixture; in each pair mercury is the medium (gain 10_112, cap
	## 161_792) and a's one mercury particle (index 0) is stored 55_424:
	## due.
	##   - Against a whole crosser: _passage: the holder pays (90) and
	##     stores 0 (due_holders_share_is_the_passage).
	##   - Against a share. a holds 300_000 q of mercury and water of
	##     five eighths (1 to 5) and 93_216 q (6); b mercury of six
	##     eighths (7 to 12) and 62_144 q (13) and 200_000 q of water
	##     (14). g = 409_600 * (848_576 - 300_000 - 1_048_576) < 0; |g| /
	##     (2 * h) = 250_000, over t_max = min(300_000, 200_000,
	##     FRAC_ONE): t = 200_000. Round 1: the holder stops (1 entry)
	##     and gives b's smallest mercury, the 62_144 q, min(200_000,
	##     300_000, 986_432), held to the cap: 161_792 (8 of b); water
	##     may cross whole: b's particle crosses, 200_000 (8 entries). v
	##     = 161_792. Round 2: mercury 161_792 (9); water: the particle
	##     would pass (200_000) and stops (8); it gives 161_792 to a's
	##     smallest water, the 93_216 q (7 of a). Equal: two shares,
	##     paced by water: 80_896, under the cap. The holder gives (26)
	##     and does not pay. Steps: 15 + 2; 15 + 1; 7; 17 and 24. Stored:
	##     55_424 + 10_112 = 65_536.
	##   - Against a crossing with change. a holds 300_000 q of mercury
	##     and 748_576 q of water that names ash as its first solute (1);
	##     b mercury of six eighths (2 to 7) and 12_144 q (8) and water
	##     of 200_000 q (9) and 50_000 q (10). g = 409_600 * (798_576 -
	##     300_000 - 1_048_576) < 0; |g| / (2 * h) = 275_000, over t_max
	##     = min(300_000, 250_000, FRAC_ONE): t = 250_000. Round 1: the
	##     holder stops and gives b's smallest mercury, held to the cap:
	##     161_792 (1 of a, 9 of b); water: both cross, 250_000 (9). v =
	##     161_792. Round 2: mercury 161_792 (10); water: the first
	##     would pass and stops (8 entries); a holds no water of its key
	##     (2 of a); the rest is over SIZE_MIN_Q and the 50_000 q can
	##     take the change: the stopper crosses and gives 200_000 -
	##     161_792 = 38_208 to it (9 of b): 161_792. Equal; not two
	##     shares: made as delivered, unpaced. The water's giver crosses
	##     and gives (3), its taker receives unseated (4); the holder
	##     gives (26) and does not pay. Steps: 11 + 2; 11 + 1; 2; 19 and
	##     29. Stored: 65_536.
	## Break: make every due giver pay (the two last would store 0), or
	## count the stopper of a crossing with change as a crosser (the
	## last alone would).
	var whole := _passage(false, 55_424)
	var share := _stand(false, [_mercury([300_000]), _water(_eighths(5) + [93_216])], [_mercury(_eighths(6) + [62_144]), _water([200_000])],
		[[0, W_CREDIT, 55_424]])
	var change := _stand(false, [_mercury([300_000]), _water([748_576])], [_mercury(_eighths(6) + [12_144]), _water([200_000, 50_000])],
		[[0, W_CREDIT, 55_424], [1, W_SOLUTE_A, H.ASH]])
	var whole_plan: Array = _planned(whole, false)
	var whole_orders: Array = whole_plan[0]
	var got: Array = [
		whole_orders[0], _applied(whole, false, [0]),
		_planned(share, false), _applied(share, false, [0]),
		_planned(change, false), _applied(change, false, [0]),
	]
	var expected: Array = [
		[0, 90, 131_072, 10_112], [[4, 0, 68_928]],
		[
			[[0, 26, 80_896, 10_112]] + _upper(1, 5) + [[6, 148, 80_896, 0], [13, 132, 80_896, 0], [14, 2, 80_896, 0]],
			[[219_104, 829_472], [929_472, 119_104], 1_048_576, 1_048_576], 81, [1, 1, 0],
		],
		[[4, 65_536, 219_104]],
		[
			[[0, 26, 161_792, 10_112], [1, 16, 0, 0], [8, 132, 161_792, 0], [9, 3, 38_208, 0], [10, 4, 38_208, 0]],
			[[138_208, 910_368], [960_368, 88_208], 1_048_576, 1_048_576], 75, [1, 1, 0],
		],
		[[4, 65_536, 138_208]],
	]
	var ok := got == expected
	var msg := "expected [the holder's order and its [cell, credit, amount] carried out against a whole crosser; the plan [orders, figures, steps, [wanted, made, waits]] and the holder carried out against a share; the same against a crossing with change] %s; got %s" % [
		str(expected), str(got)]
	return H.result("pace_giver_pays_only_against_a_whole_crosser", ok, msg)


static func _test_upper_non_holder_resets() -> Dictionary:
	## S30: an upper particle that is no holder stores 0; a holder its
	## credit; a particle of the lower cell, and every particle of a pair
	## without the pace (horizontal, or of one class), keeps its word.
	## Each scene is laid with the stored credit 1000 + its index on
	## every particle, planned and carried out; the credits are read.
	##   - The tracer (odd fixture): the holder (0) waits: 1000 + 5056 =
	##     6056; a's water (1 to 7) stores 0; b's water (8 to 15) keeps
	##     1008 to 1015.
	##   - The tracer's particles side by side (the horizontal fixture,
	##     a = 5, b = 6, phase 1): no pace: mercury levels: g = 409_600
	##     * (0 - 131_072), the amount 65_536: the mercury particle
	##     would pass it and stops; b holds no mercury and a no other
	##     mercury: 0; no exchange, no mark: all sixteen keep their
	##     words.
	##   - One class (odd fixture): four eighths of water over eight:
	##     nothing moves (the interval is [-524_288, 0] and gravity asks
	##     water down) and, the pair being of one class, no particle is
	##     marked: all twelve keep their words.
	## Break: store 0 on every particle of a pair's upper cell whatever
	## the pair (a pool's top row would lose the credits of the cells
	## beside it), or keep a non-holder's credit (a particle that rose
	## past the tracer would arrive due).
	var got: Array = []
	var scenes: Array = [
		[false, [_mercury(_eighths(1)), _water(_eighths(7))], [_water(_eighths(8))]],
		[true, [_mercury(_eighths(1)), _water(_eighths(7))], [_water(_eighths(8))]],
		[false, [_water(_eighths(4))], [_water(_eighths(8))]],
	]
	for scene: Array in scenes:
		var horizontal: bool = scene[0]
		var s := L.settle_pair(horizontal)
		var a := s.width + 1
		var b := a + (1 if horizontal else s.width)
		var rows_a: Array = scene[1]
		var rows_b: Array = scene[2]
		_lay_rows(s, a, rows_a)
		_lay_rows(s, b, rows_b)
		for i in range(s.live):
			s.set_particle(i, W_CREDIT, 1000 + i)
		L.settle_fields(s)
		LiqSettlePlan.new(s, a, b, horizontal).run()
		LiqSettleApply.run(s, 1 if horizontal else 3)
		var credits: Array = []
		for i in range(s.live):
			credits.append(s.particle(i, W_CREDIT))
		got.append(credits)
	var expected: Array = [
		[6056, 0, 0, 0, 0, 0, 0, 0, 1008, 1009, 1010, 1011, 1012, 1013, 1014, 1015],
		[1000, 1001, 1002, 1003, 1004, 1005, 1006, 1007, 1008, 1009, 1010, 1011, 1012, 1013, 1014, 1015],
		[1000, 1001, 1002, 1003, 1004, 1005, 1006, 1007, 1008, 1009, 1010, 1011],
	]
	var ok := got == expected
	var msg := "expected the stored credits, each laid 1000 + its index, after a plan and its apply of the tracer, of its particles side by side and of water over water %s; got %s" % [
		str(expected), str(got)]
	return H.result("pace_upper_non_holder_resets", ok, msg)


static func _test_stored_range() -> Dictionary:
	## S30 with N9: what the apply stores is held to -POS_ONE and
	## POS_ONE.
	##   - The top. a holds an eighth of mercury (index 0, stored
	##     65_000) and 917_504 q of water that names ash as its first
	##     solute (1); b one particle of water, a whole cell (2). g < 0,
	##     t = 131_072, the gain 5056: the holder is due and crosses in
	##     the plan (131_072; 2 entries of a); b's particle would pass
	##     and stops (1), a holds no water of its key (2 of a) and b no
	##     other particle to take a change (1 of b): 0. v = 0: no
	##     exchange, and the holder keeps its mark (24) and does not
	##     pay. Accrued: 65_000 + 5056 = 70_056; stored: 65_536. Steps: 3
	##     + 2; 3 + 1; 2; 2 and 4.
	##   - The bottom. _ordered_holder on the even fixture, stored -100:
	##     the first holder crosses by the single transfer on an even
	##     row (16 + 32 + 8 + 1 = 57; the other 56, a's water 48):
	##     accrued -100 + 5056 - 65_536 - 5056 = -65_636; stored:
	##     -65_536.
	## Break: store the accrued figure (set_particle's assert stops the
	## run: a failure that is no test's), or hold it to a narrower range.
	var top := _stand(false, [_mercury(_eighths(1)), _water([917_504])], [_water([1_048_576])], [[0, W_CREDIT, 65_000], [1, W_SOLUTE_A, H.ASH]])
	var bottom := _ordered_holder(true, -100)
	var got: Array = [_planned(top, false), _applied(top, false, [0]), _planned(bottom, true)[0], _applied(bottom, true, [0])]
	var e := EIGHTH
	var expected: Array = [
		[[[0, 24, 0, 5056], [1, 16, 0, 0]], [[e, 917_504], [0, 1_048_576], 1_048_576, 1_048_576], 17, [1, 0, 0]],
		[[4, 65_536, e]],
		[[0, 57, 0, 5056], [1, 56, 0, 5056]] + _upper(2, 7, 48),
		[[10, -65_536, e]],
	]
	var ok := got == expected
	var msg := "expected [the plan [orders, figures, steps, [wanted, made, waits]] and the holder's [cell, credit, amount] of a due holder at 65_000 whose exchange is not made; the orders and the holder carried out of a holder at -100 crossing on an even row] %s; got %s" % [
		str(expected), str(got)]
	return H.result("pace_stored_range", ok, msg)


static func _test_tracer_first_passage_at_substep_13() -> Dictionary:
	## 5.10's tracer: an eighth of mercury in a cell of water over a
	## cell of water passes down in the thirteenth substep, as the
	## tree's does.
	##   The figures: h = 2 * (221_184 - 16_384) = 409_600; g = 409_600
	##   * (0 - 131_072 - 1_048_576) = -483_183_820_800; the exchange's
	##   value at 131_072 q, g * t + h * t * t = -56_294_995_342_131_200
	##   (the tree's swap's); the amount min(131_072, 589_824) = 131_072
	##   (LiqSettlePotential.xshare_amount); the gain 10_922 * 204_800 /
	##   221_184 = 10_112, by 157_286 / 314_572: 5056
	##   (LiqSettleSink.gain).
	##   The run: fourteen stage calls (LiqSettlePhase.run), the stage 3
	##   fields formed before each as a substep forms them. The pair is
	##   the fixture's one (phase 3). The holder stores 5056 more a
	##   call: 60_672 after twelve; in the thirteenth 60_672 + 5056 =
	##   65_728 is at least 65_536: it crosses, pays and stores 192, in
	##   the lower cell (7). In the fourteenth it is no upper particle
	##   and keeps 192: the mercury lies under the water and no exchange
	##   is wanted (a holds none).
	## Break: a gain of the unslowed 10_112 (the passage in substep 7),
	## or a holder that gains before it is wanted.
	var rho := PackedInt64Array([221_184, 16_384])
	var gh := LiqSettlePotential.xshare_gh_closed(rho, PackedInt64Array([131_072, 917_504]), PackedInt64Array([0, 1_048_576]), 0, 1, FRAC_ONE)
	var figures: Array = [
		gh[1], gh[0], gh[0] * 131_072 + gh[1] * 131_072 * 131_072, LiqSettlePotential.xshare_amount(gh[0], gh[1], 131_072),
		LiqSettleSink.gain(221_184, 16_384, 314_572),
	]
	var s := _tracer(false, 0)
	var run: Array = []
	for _call in range(14):
		L.settle_fields(s)
		LiqSettlePhase.run(s)
		run.append([s.cell_of_particle(0), s.particle(0, W_CREDIT)])
	var got: Array = [figures, run]
	var expected: Array = [
		[409_600, -483_183_820_800, -56_294_995_342_131_200, 131_072, 5056],
		[
			[4, 5056], [4, 10_112], [4, 15_168], [4, 20_224], [4, 25_280], [4, 30_336], [4, 35_392], [4, 40_448], [4, 45_504], [4, 50_560],
			[4, 55_616], [4, 60_672], [7, 192], [7, 192],
		],
	]
	var ok := got == expected
	var msg := "expected [[h, g, the exchange's value at 131_072 q, its amount, the gain], the tracer's [cell, stored credit] after each of fourteen stage calls] %s; got %s" % [
		str(expected), str(got)]
	return H.result("pace_tracer_first_passage_at_substep_13", ok, msg)


static func _test_tracer_six_rows_by_substep_78() -> Dictionary:
	## 5.10's tracer through a column: six rows in 78 substeps, thirteen
	## a row, on even rows and odd alike. A 3x9 walled state: one column
	## of seven cells (rows 1 to 7: cells 4, 7, 10, 13, 16, 19, 22),
	## each exactly full: the top one an eighth of mercury (index 0)
	## with seven of water, the others eight of water. 80 stage calls
	## (LiqSettlePhase.run), the stage 3 fields formed before each; the
	## call in which the tracer's cell changes is read with its cell and
	## its stored credit after the call.
	##   A stage call runs the pairs of even upper rows (phase 2) and
	##   then those of odd upper rows (phase 3). The gain is 5056 in
	##   every pair (water the medium).
	##   - Row 1 (odd): 5056 a call; call 13: 65_728: it passes, stores
	##     192, stands in row 2.
	##   - Row 2 (even): twelve calls: 192 + 60_672 = 60_864; call 26,
	##     phase 2: 65_920: it passes and, on an even row, pays its gain
	##     as well: 65_920 - 65_536 - 5056 = -4672; in phase 3 of the
	##     same call it is an upper particle of row 3 and a holder
	##     again: -4672 + 5056 = 384.
	##   - Row 3: call 39: 384 + 60_672 + 5056 = 66_112: 576.
	##   - Row 4: call 52: 576 + 60_672 + 5056 - 65_536 - 5056 = -4288,
	##     then 768.
	##   - Row 5: call 65: 768 + 65_728 - 65_536 = 960.
	##   - Row 6: call 78: 960 + 65_728 - 65_536 - 5056 = -3904; row 7
	##     stands on the floor: no pair under it, and its word stands.
	## Break: no gain paid on an even row (the tracer gains twice in the
	## call of such a passage and the later passages come early: 13, 26,
	## 38, 51, 63, 76), or a credit carried by the water that rose.
	var s := L.state(3, 9)
	L.lay(s, 4, H.MERCURY, LIQUID, [EIGHTH])
	var seven: Array[int] = []
	seven.assign(_eighths(7))
	var eight: Array[int] = []
	eight.assign(_eighths(8))
	L.lay(s, 4, H.WATER, LIQUID, seven)
	for row in range(2, 8):
		L.lay(s, row * 3 + 1, H.WATER, LIQUID, eight)
	var got: Array = []
	var cell := s.cell_of_particle(0)
	for nth in range(1, 81):
		L.settle_fields(s)
		LiqSettlePhase.run(s)
		if s.cell_of_particle(0) != cell:
			cell = s.cell_of_particle(0)
			got.append([nth, cell, s.particle(0, W_CREDIT)])
	var expected: Array = [[13, 7, 192], [26, 10, 384], [39, 13, 576], [52, 16, 768], [65, 19, 960], [78, 22, -3904]]
	var ok := got == expected
	var msg := "expected [the stage call, the tracer's cell, its stored credit] at each passage of 80 stage calls down a column of seven cells %s; got %s" % [
		str(expected), str(got)]
	return H.result("pace_tracer_six_rows_by_substep_78", ok, msg)


static func _test_grain_passes_whole_and_water_rises_as_a_share() -> Dictionary:
	## 5.10's grain: a sediment particle of 16_573 q of sand (index 0)
	## in a cell of water (seven eighths, 1 to 7, and 114_499 q, 8) over
	## eight eighths of water (9 to 16). Classes: sand (0) and water
	## (1); h = 2 * (40_960 - 16_384) = 49_152; g = 49_152 * (0 - 16_573
	## - 1_048_576) < 0; the amount is t_max = 16_573. The gain: 10_922
	## * 24_576 / 40_960 = 6553, by 157_286 / 314_572: 3276.
	##   - Due (stored 62_260: 65_536). The grain crosses whole (9
	##     entries of a). A particle passed down, and b's first eighth
	##     (9) would pass the amount: it stops the prefix (1 entry) and
	##     gives 16_573 q to a's smallest water, the 114_499 q (9 of a).
	##     Equal; a particle crosses: made as delivered, the water's
	##     share unpaced. The grain pays (89); particle 8 receives seated
	##     (16 + 4 + 128 = 148). Steps: 17 + 2; 17 + 1; 9; 9 and 10.
	##     Carried out: the grain stands in b at credit 0; particle 8
	##     holds 131_072 q and particle 9 114_499 q.
	##   - From credit 0, 22 stage calls (LiqSettlePhase.run, the fields
	##     formed before each): 3276 a call; after twenty 65_520, under
	##     65_536; in the twenty-first 68_796: it passes and stores
	##     3260.
	## Break: pace the water's share against a whole crosser (8286 q
	## would rise against 16_573 q and the cells' fills move), or pass
	## the grain as a share.
	var due := _stand(false, [[H.SAND, SEDIMENT, [16_573]], _water(_eighths(7) + [114_499])], [_water(_eighths(8))], [[0, W_CREDIT, 62_260]])
	var planned: Array = _planned(due, false)
	var carried: Array = _applied(due, false, [0, 8, 9])
	var s := _stand(false, [[H.SAND, SEDIMENT, [16_573]], _water(_eighths(7) + [114_499])], [_water(_eighths(8))])
	var run: Array = []
	for nth in range(1, 23):
		L.settle_fields(s)
		LiqSettlePhase.run(s)
		if nth >= 20:
			run.append([nth, s.cell_of_particle(0), s.particle(0, W_CREDIT), s.particle(8, W_AMOUNT), s.particle(9, W_AMOUNT)])
	var got: Array = [LiqSettleSink.gain(40_960, 16_384, 314_572), planned, carried, run]
	var e := EIGHTH
	var expected: Array = [
		3276,
		[
			[[0, 89, 0, 3276]] + _upper(1, 7) + [[8, 148, 16_573, 0], [9, 2, 16_573, 0]],
			[[0, 1_048_576], [16_573, 1_032_003], 1_048_576, 1_048_576], 65, [1, 1, 0],
		],
		[[7, 0, 16_573], [4, 0, e], [7, 0, 114_499]],
		[[20, 4, 65_520, 114_499, e], [21, 7, 3260, e, 114_499], [22, 7, 3260, e, 114_499]],
	]
	var ok := got == expected
	var msg := "expected [the gain, the due grain's plan [orders, figures, steps, [wanted, made, waits]], [cell, credit, amount] of the grain and the two water particles carried out, [call, the grain's cell, its credit, the two water amounts] after the calls 20 to 22 from credit 0] %s; got %s" % [
		str(expected), str(got)]
	return H.result("pace_grain_passes_whole_and_water_rises_as_a_share", ok, msg)
