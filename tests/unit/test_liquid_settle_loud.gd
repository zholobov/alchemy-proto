class_name TestLiquidSettleLoud
extends RefCounted
## Unit tests for what a loud pair plans in the settle stage's flat
## law, stage 14b (settling amendment 3 of 2026-12-26, 5.7's S31; its
## plan's Task F4): a pair's plan (LiqSettlePlan) where a live particle
## of its two cells moves at QUIET_SPEED_Q = 16_384 or more on an axis,
## or where it holds gas alone. The substep calls the plan through the
## stage (LiqSettle.run, since the plan's Task F6); these tests call it
## pair by pair. Every expected value is an integer derived in
## its test's comment and compared by equality (exact T1).
##
## S31's three clauses (the measured code is LiqSettleFlat._plan,
## _exchanges and _deliver of spike 7 under the candidate's switches
## `loudx`, `loudway` and `liqfall`), each held here on both sides of
## each of its conditions:
##   1. A loud pair plans its exchanges as a quiet one does, where N5's
##      guard is open; a closed guard plans none, loud or quiet.
##   2. In a loud pair's exchange a delivery's giving walk, and the
##      amounts that can take part, pass over a particle that moves
##      against the delivery's way on the pair's axis at QUIET_SPEED_Q
##      or more: at -16_384 or under for the way a to b, at 16_384 or
##      over for b to a. Such a particle may still receive a share,
##      take a crossing's change and be a holder.
##   3. A loud vertical pair whose guard is open, whose upper cell is
##      typed FLUID and whose particles that are no gas (liquid or
##      sediment) are of two classes or more asks its single transfers
##      with gravity, as a quiet pair does. (The plan suite holds the
##      clause's other conditions: single_loud_fall_asks_gravity.)
## And S5 with S4: a pair of gas alone is loud, its gases take part and
## sort by the exchange and the pace.
##
## The figures the suite leans on are the exchange suite's and the
## pace suite's: in a pair of two classes, with s_a and s_b the denser
## class's amount in a and in b and hh a's height over b (1_048_576 in
## a vertical pair, 0 in a horizontal one), g = h * (s_b - s_a - hh)
## and the amount |s_b - s_a - hh| / 2; mercury's class is 221_184,
## sand's 40_960, water's 16_384; the gain of mercury through water is
## 5056 and of sand through water 3276. An eighth is 131_072 q. In two
## cells that stand exactly full every single transfer's interval is
## the point 0.
##
## How a plan is read. _planned runs the plan of the fixture's pair with
## a tally and returns [the orders, its steps, the tally's
## [exchanges_wanted, exchanges_made, way_skips, fall_pairs,
## passes_closed]]: the orders are [particle, op word, amount word, gain
## word] of every particle with a word that is not 0. The op words:
## CROSS 1, GIVE 2, RECV 4, HOLDER 8, UPPER 16, PAY 64, SEAT 128. steps
## counts the list entries the plan visited: the two lists' lengths for
## the gather, one a class asked and each single transfer's delivery;
## then the two lists' lengths for the amounts that can take part and,
## in a loud pair, the same again; one a class pair, the upper list's
## length where holders are made, and each round's two deliveries.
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
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const GAS := LiquidConstants.KIND_GAS
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_CREDIT := LiquidConstants.W_SINK_CREDIT
## S5's quiet speed, 16_384: a pair with a particle at it is loud.
const QUIET := LiquidConstants.QUIET_SPEED_Q
## The tenth substance of _heavy_stand's table.
const HEAVY := 9


static func run_tests() -> Array:
	return [
		_test_exchange_under_an_open_guard(),
		_test_passes_over_a_particle_against_the_way(),
		_test_against_the_way_is_still_a_holder(),
		_test_against_the_way_receives_and_takes_change(),
		_test_fall_counts_sediment_under_a_fluid_cell(),
		_test_gas_alone_two_gases_sort(),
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


static func _heavy_stand(rows_a: Array, rows_b: Array, words: Array) -> LiquidState:
	## The horizontal fixture's shape (4x3, walled) over the fixture's
	## table and a tenth substance, Heavy (id 9), a liquid near the top
	## of a carried density: authored at 63_999_999 ppm, density_q
	## floor(63_999_999 * 2^20 / 10^6) = 67_108_862, so its class is
	## 67_108_862 >> 6 = 1_048_575 = 2^20 - 1; unpaced. Laid from rows,
	## the lists alone built: on the floor of a horizontal pair no
	## particle is in flight whatever the fields read.
	var p := L.props()
	p.add_ppm("Heavy", SubstanceDef.Phase.LIQUID, 63_999_999, 33_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 150_000)
	var s := LiquidState.new(4, 3, p.size())
	s.set_substance_table(p)
	for y in range(3):
		for x in range(4):
			if x == 0 or y == 0 or x == 3 or y == 2:
				s.obstacle[y * 4 + x] = 1
	_lay_rows(s, 5, 6, rows_a, rows_b, words)
	LiqCellLists.run(s)
	return s


static func _liquid(sub: int, amounts: Array) -> Array:
	## One row of _lay_rows: liquid particles of the substance.
	return [sub, LIQUID, amounts]


static func _water(amounts: Array) -> Array:
	## One row of _lay_rows: liquid particles of water.
	return [H.WATER, LIQUID, amounts]


static func _mercury(amounts: Array) -> Array:
	## One row of _lay_rows: liquid particles of mercury.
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


static func _planned(s: LiquidState, horizontal: bool) -> Array:
	## The fixture's pair planned with a tally: [the orders, the plan's
	## steps, the tally's [exchanges_wanted, exchanges_made, way_skips,
	## fall_pairs, passes_closed]].
	var tally := LiqSettleTally.new()
	var plan := LiqSettlePlan.new(s, _a(s), _b(s, horizontal), horizontal, tally)
	plan.run()
	return [_orders(s), plan.steps, [tally.exchanges_wanted, tally.exchanges_made, tally.way_skips, tally.fall_pairs, tally.passes_closed]]


static func _marks(from: int, to: int, bits: int = 16) -> Array:
	## The orders [i, bits, 0, 0] of the particles from to to.
	var rows: Array = []
	for i in range(from, to + 1):
		rows.append([i, bits, 0, 0])
	return rows


static func _test_exchange_under_an_open_guard() -> Dictionary:
	## S31's first clause: a loud pair plans its exchanges as a quiet
	## one does, where N5's guard is open; a closed guard plans none.
	## Heavy (class 1_048_575) and water, a horizontal pair of full
	## cells: a holds four eighths of Heavy (indices 0 to 3) and four of
	## water (4 to 7); b's water is eight eighths (8 to 15: the guard
	## open) or four eighths and one particle of 524_288 q (8 to 12: the
	## guard closed); b's last particle moves at vel_y 16_384 (loud) or
	## 16_383 (quiet): off the pair's axis, so no particle moves against
	## a way.
	##   The guard, ((1_048_575 * x >> 20) + 1) * (1_048_576 + 1_048_576
	##   + x) under 2^40 = 1_099_511_627_776, x the largest amount: at
	##   131_072: 131_072 * 2_228_224 = 292_057_776_128: open; at
	##   524_288: 524_288 * 2_621_440 = 1_374_389_534_720: closed.
	##   - Open: g = h * (0 - 524_288) < 0, the amount 262_144: two
	##     eighths of Heavy cross (the third stops, nothing left) and
	##     two of water (8, 9). Quiet: steps 16 + 2; 16 + 1; 3 and 3.
	##     Loud: the same orders; the amounts that can take part are
	##     summed again: 16 more.
	##   - Closed, loud and quiet: no exchange is planned, and the single
	##     transfers ask the compression point alone (full cells: 0): no
	##     order. Steps: 13 + 2. The pair is counted closed.
	## Break: plan no exchange in a loud pair (the code before `loudx`:
	## what a pour stirs up is sorted only once the pool is quiet), or
	## plan one under a closed guard (g past its bound).
	var in_a: Array = [_liquid(HEAVY, _eighths(4)), _water(_eighths(4))]
	var open_b: Array = [_water(_eighths(8))]
	var closed_b: Array = [_water(_eighths(4) + [524_288])]
	var got: Array = [
		_planned(_heavy_stand(in_a, open_b, [[15, W_VEL_Y, QUIET - 1]]), true),
		_planned(_heavy_stand(in_a, open_b, [[15, W_VEL_Y, QUIET]]), true),
		_planned(_heavy_stand(in_a, closed_b, [[12, W_VEL_Y, QUIET]]), true),
		_planned(_heavy_stand(in_a, closed_b, [[12, W_VEL_Y, QUIET - 1]]), true),
	]
	var crossed: Array = [[0, 1, 0, 0], [1, 1, 0, 0], [8, 1, 0, 0], [9, 1, 0, 0]]
	var expected: Array = [
		[crossed, 41, [1, 1, 0, 0, 0]],
		[crossed, 57, [1, 1, 0, 0, 0]],
		[[], 15, [0, 0, 0, 0, 1]],
		[[], 15, [0, 0, 0, 0, 1]],
	]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], steps, [wanted, made, way_skips, fall_pairs, passes_closed]] of four eighths of Heavy beside water, quiet and loud under an open guard, loud and quiet under a closed one %s; got %s" % [
		str(expected), str(got)]
	return H.result("loud_exchange_under_an_open_guard", ok, msg)


static func _level(words: Array) -> LiquidState:
	## A horizontal pair of full cells, loud by b's last particle at
	## vel_y 16_384 (off the pair's axis), with the words given: a holds
	## four eighths of mercury (indices 0 to 3) and four of water (4 to
	## 7); b eight of water (8 to 15). Mercury passes a to b and water b
	## to a: g = 409_600 * (0 - 524_288) < 0, the amount 262_144.
	return _stand(true, [_mercury(_eighths(4)), _water(_eighths(4))], [_water(_eighths(8))], [[15, W_VEL_Y, QUIET]] + words)


static func _test_passes_over_a_particle_against_the_way() -> Dictionary:
	## S31's second clause: in a loud pair's exchange the giving walk
	## passes over a particle that moves against the delivery's way on
	## the pair's axis at QUIET_SPEED_Q or more, and its amount is no
	## part of what can take part. _level; the way a to b is +x.
	##   - Nobody on the axis: two eighths of mercury cross (0, 1; the
	##     third stops) and two of water (8, 9; the third stops). Steps:
	##     16 + 2; 16 + 16 + 1; 3 and 3.
	##   - a's first mercury at vel_x -16_383: under the speed: the
	##     same.
	##   - at -16_384: against the way a to b: passed over: particles 1
	##     and 2 cross and the fourth stops (4 entries): one skip
	##     counted. The amount stands: |g| / (2 * h) = 262_144, under the
	##     393_216 q of mercury that can take part.
	##   - at +16_384: with the way: it crosses as at rest.
	##   - b's first water at vel_x +16_383: the same as at rest.
	##   - at +16_384: against the way b to a: passed over: particles 9
	##     and 10 cross (4 entries): one skip.
	##   - at -16_384: with the way: it crosses.
	## Break: test the speed alone and not its direction (a particle
	## moving with the way would be passed over), read the other axis,
	## pass over one under the quiet speed, or pass over nothing (the
	## code before `loudway`: a particle thrown up is ordered back the
	## way it came from).
	var got: Array = [
		_planned(_level([]), true),
		_planned(_level([[0, W_VEL_X, -QUIET + 1]]), true), _planned(_level([[0, W_VEL_X, -QUIET]]), true),
		_planned(_level([[0, W_VEL_X, QUIET]]), true),
		_planned(_level([[8, W_VEL_X, QUIET - 1]]), true), _planned(_level([[8, W_VEL_X, QUIET]]), true),
		_planned(_level([[8, W_VEL_X, -QUIET]]), true),
	]
	var same: Array = [[[0, 1, 0, 0], [1, 1, 0, 0], [8, 1, 0, 0], [9, 1, 0, 0]], 57, [1, 1, 0, 0, 0]]
	var expected: Array = [
		same,
		same, [[[1, 1, 0, 0], [2, 1, 0, 0], [8, 1, 0, 0], [9, 1, 0, 0]], 58, [1, 1, 1, 0, 0]],
		same,
		same, [[[0, 1, 0, 0], [1, 1, 0, 0], [9, 1, 0, 0], [10, 1, 0, 0]], 58, [1, 1, 1, 0, 0]],
		same,
	]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], steps, [wanted, made, way_skips, fall_pairs, passes_closed]] of a loud level exchange with nobody moving on the axis, a's first mercury at -16_383, -16_384 and 16_384, b's first water at 16_383, 16_384 and -16_384 %s; got %s" % [
		str(expected), str(got)]
	return H.result("loud_passes_over_a_particle_against_the_way", ok, msg)


static func _rising(speed: int) -> LiquidState:
	## A loud vertical pair of full cells with two holders: a holds two
	## eighths of mercury (index 0 at vel_y `speed` and stored credit
	## 60_480: due; 1 at rest, credit 0) and six of water (2 to 7); b
	## eight of water (8 to 15), the last at vel_x 16_384 (off the
	## pair's axis). The way a to b is +y, down.
	return _stand(false, [_mercury(_eighths(2)), _water(_eighths(6))], [_water(_eighths(8))],
		[[0, W_VEL_Y, speed], [0, W_CREDIT, 60_480], [15, W_VEL_X, QUIET]])


static func _test_against_the_way_is_still_a_holder() -> Dictionary:
	## S31's second clause on the vertical axis, with S30: a particle
	## that moves against the way is passed over by the giving walk and
	## is a holder all the same (the holders' walk passes over nothing):
	## it gains while it rises. _rising. The pair is paced: a's eight
	## are marked UPPER (16); being loud, of two liquids and under a
	## FLUID cell it asks its single transfers with gravity (clause 3),
	## and its cells stand full: 0. g = 409_600 * (0 - 262_144 -
	## 1_048_576) < 0; |g| / (2 * h) = 655_360; the gain 5056.
	##   - Particle 0 at vel_y -16_383: under the speed. t = t_max =
	##     262_144. Holders: 0 (due) and 1 (not due). Round 1, v =
	##     262_144: particle 0 crosses whole; particle 1 gives, and b
	##     holds no mercury: 131_072 (8 entries of a, 8 of b); two
	##     eighths of water cross: 262_144 (3 entries). v = 131_072.
	##     Round 2: particle 0 crosses, nothing left (8); one eighth of
	##     water crosses (2). Equal: made. Particle 0 crosses and pays
	##     (16 + 8 + 1 + 64 = 89); particle 8 crosses. Steps: 16 + 2; 16
	##     + 16 + 1; 8; 19 and 10.
	##   - At -16_384: it rises against the way down. Its amount is no
	##     part of what can take part: t = t_max = 131_072. Holders: 0
	##     and 1 both (24). The round: particle 0 is passed over (one
	##     skip), particle 1 gives, no mercury in b: 0 (8 entries of a,
	##     8 of b); no water may cross whole: b's first would give to
	##     a's first water (8 of b, 8 of a). v = 0: no exchange. Steps:
	##     16 + 2; 16 + 16 + 1; 8; 16 and 16. Carried out (phase 3),
	##     particle 0 stores 60_480 + 5056 = 65_536.
	## Break: read the x axis in a vertical pair (particle 0 would
	## cross), or leave a particle that rises out of the holders (it
	## would read 16 and store 0, and wait thirteen substeps once it
	## came to rest).
	var slow := _rising(-QUIET + 1)
	var fast := _rising(-QUIET)
	var got: Array = [_planned(slow, false), _planned(fast, false)]
	LiqSettleApply.run(fast, 3)
	got.append([fast.cell_of_particle(0), fast.particle(0, W_CREDIT)])
	var expected: Array = [
		[[[0, 89, 0, 5056], [1, 24, 0, 5056]] + _marks(2, 7) + [[8, 1, 0, 0]], 88, [1, 1, 0, 1, 0]],
		[[[0, 24, 0, 5056], [1, 24, 0, 5056]] + _marks(2, 7), 91, [1, 0, 1, 1, 0]],
		[4, 65_536],
	]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], steps, [wanted, made, way_skips, fall_pairs, passes_closed]] of a due holder rising at 16_383 and at 16_384, and the second's [cell, stored credit] carried out %s; got %s" % [
		str(expected), str(got)]
	return H.result("loud_against_the_way_is_still_a_holder", ok, msg)


static func _test_against_the_way_receives_and_takes_change() -> Dictionary:
	## S31's second clause: a particle that moves against the way is
	## passed over as a giver alone: it may still receive a share and
	## take a crossing's change. A horizontal pair of full cells: a
	## holds three eighths of mercury (indices 0 to 2) and five of water
	## (3 to 7); b eight of water (8 to 15). Particles 2 (mercury) and 3
	## (water) move at vel_x -16_384, against the way a to b; the pair
	## is loud by them.
	##   g = 409_600 * (0 - 393_216) < 0, the amount 196_608, under the
	##   262_144 q of mercury that can take part (particle 2 left out).
	##   Mercury out of a: the first eighth crosses, the second stops
	##   (2 entries); rest 65_536; no mercury in b (8); the change's
	##   taker is the smallest other mercury that does not cross:
	##   particle 2, moving or not: the stopper crosses and gives it
	##   65_536 (8 of a). Water out of b: particle 8 crosses, particle 9
	##   stops (2) and gives 65_536 to a's smallest water, the first of
	##   five equal: particle 3, moving or not (8 of a). Equal: made.
	##   The walks met no particle against their way before they
	##   stopped: no skip counted.
	##   Steps: 16 + 2; 16 + 16 + 1; 18 and 10. The orders are the quiet
	##   pair's (exchange_g_and_h_closed_form).
	## In that scene particle 3 moves against the way a to b, the
	## mercury's, and with the way of the water's delivery, the one it
	## receives from (b to a). The second scene is the first with
	## particle 3 at vel_x +16_384: **against the way of the delivery
	## that gives to it** (the water's, b to a: a velocity of +16_384 or
	## over is against it) and with the mercury's.
	##   The pair is loud by particles 2 and 3 as before. The amounts
	##   that can give: a's mercury without particle 2, 262_144; b's
	##   water whole (particle 3 is a's water, which gives in no
	##   delivery of this pair): g, h and the amount as in the first
	##   scene. The mercury's walk over a meets no particle against a to
	##   b but particle 2, past its stop; the water's walk over b meets
	##   none moving. The water's share finds its receiver among a's
	##   water by the least amount, the first of five equal: particle 3,
	##   whatever its motion. The orders, the steps and the counts are
	##   the first scene's.
	## Break: pass a particle that moves against the way over as a
	## receiver or as a change's taker (no mercury left to take the
	## change: the mercury's total 131_072 and the exchange made at that
	## in a second round; the water's share to particle 4), or read the
	## receiving walk's particles against the giving delivery's own way
	## (the second scene's share to particle 4; the first scene's goes
	## to particle 3 either way).
	var with_way := _stand(true, [_mercury(_eighths(3)), _water(_eighths(5))], [_water(_eighths(8))], [[2, W_VEL_X, -QUIET], [3, W_VEL_X, -QUIET]])
	var against_way := _stand(true, [_mercury(_eighths(3)), _water(_eighths(5))], [_water(_eighths(8))], [[2, W_VEL_X, -QUIET], [3, W_VEL_X, QUIET]])
	var got: Array = [_planned(with_way, true), _planned(against_way, true)]
	var row: Array = [
		[[0, 1, 0, 0], [1, 3, 65_536, 0], [2, 4, 65_536, 0], [3, 132, 65_536, 0], [8, 1, 0, 0], [9, 2, 65_536, 0]],
		79, [1, 1, 0, 0, 0],
	]
	var expected: Array = [row, row]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], steps, [wanted, made, way_skips, fall_pairs, passes_closed]] of three eighths of mercury beside none, the third mercury moving against the way a to b, with a's first water moving against it and then moving against the way b to a %s; got %s" % [
		str(expected), str(got)]
	return H.result("loud_against_the_way_receives_and_takes_change", ok, msg)


static func _test_fall_counts_sediment_under_a_fluid_cell() -> Dictionary:
	## S31's third clause: the classes that count are those of the
	## pair's particles that are no gas, liquid and sediment alike, and
	## the upper cell must be typed FLUID. A vertical pair, loud by b's
	## last particle at vel_x 16_384: a holds an eighth of sand as
	## sediment (index 0) and four eighths of water (1 to 4), 655_360 q;
	## b five eighths of water (5 to 9). Classes: sand (0), water (1); a
	## paced pair: a's five are marked UPPER (16).
	##   - As it stands (a typed FLUID): two classes that are no gas:
	##     the transfers ask gravity. Sand: D_a = 40_960 * (2 *
	##     1_048_576 + 2 * 131_072) + 2 * 16_384 * 524_288, D_b = 2 *
	##     16_384 * 655_360; t_g = (40_960 * 2_359_296 - 32_768 *
	##     131_072) / 163_840 = 589_824 - 26_214 (.4) = 563_609, held to
	##     the interval's top, 393_216: the grain crosses (17) and no
	##     sand is left to give (1 + 5 steps). Water, on the sums that
	##     leaves: t_g = (2 * 1_048_576 + 2 * 524_288 - 2 * 131_072 - 2
	##     * 655_360) / 4 = 393_216, held to the top, 262_144: two
	##     eighths cross (17) and the third stops (1 + 4). Then the
	##     exchange step: 10 + 10 + 1: sand would pass down and a holds
	##     none without an order. Steps: 10; 6 and 5; 21. The pair is
	##     counted as one that asked gravity by the clause.
	##   - Quiet (the last particle at 16_383): the same orders by the
	##     quiet pair's own reading, and not counted. Steps: 10; 6 and
	##     5; 10 + 1.
	##   - a typed AIR (set by hand on the loud scene; its particles
	##     still take part: the cell below is FLUID): the clause fails:
	##     compression alone: nothing passes (10 + 2 steps). The
	##     exchange step: 10 + 10 + 1: sand would pass down, 131_072 q
	##     (t_max), the gain 3276: wanted; the grain is a holder (24),
	##     not due: it gives nothing (5 entries of a, 5 of b) and no
	##     water may cross whole (5 of b, 5 of a). Steps: 12; 21; 5; 10
	##     and 10.
	##   - One class and a gas (the plan suite's scene): a holds five
	##     eighths of water (0 to 4) and 1000 q of steam as gas (5); b
	##     five of water (6 to 10), the last at 16_384. One class that
	##     is no gas: the clause fails, nothing passes; a's six are
	##     marked. Steps: 11 + 2; 11 + 11 + 1.
	## Break: count liquids alone (sand thrown up by a pour would not
	## be brought down while the pool moves), count the gas, or ask
	## under an AIR cell (a stream's droplets would be sorted in
	## flight).
	var grain: Array = [[H.SAND, SEDIMENT, _eighths(1)], _water(_eighths(4))]
	var five: Array = [_water(_eighths(5))]
	var loud := _stand(false, grain, five, [[9, W_VEL_X, QUIET]])
	var quiet := _stand(false, grain, five, [[9, W_VEL_X, QUIET - 1]])
	var air := _stand(false, grain, five, [[9, W_VEL_X, QUIET]])
	air.type[_a(air)] = LiquidConstants.TYPE_AIR
	var gas := _stand(false, [_water(_eighths(5)), [H.STEAM, GAS, [1000]]], five, [[10, W_VEL_X, QUIET]])
	var got: Array = [_planned(loud, false), _planned(quiet, false), _planned(air, false), _planned(gas, false)]
	var fallen: Array = [[0, 17, 0, 0], [1, 17, 0, 0], [2, 17, 0, 0], [3, 16, 0, 0], [4, 16, 0, 0]]
	var expected: Array = [
		[fallen, 42, [0, 0, 0, 1, 0]],
		[fallen, 32, [0, 0, 0, 0, 0]],
		[[[0, 24, 0, 3276]] + _marks(1, 4), 58, [1, 0, 0, 0, 0]],
		[_marks(0, 5), 36, [0, 0, 0, 0, 0]],
	]
	var ok := got == expected
	var msg := "expected [orders [particle, op, amount, gain], steps, [wanted, made, way_skips, fall_pairs, passes_closed]] of a grain of sand and water over water, loud, quiet and under an AIR cell, and of water and a gas over water %s; got %s" % [
		str(expected), str(got)]
	return H.result("loud_fall_counts_sediment_under_a_fluid_cell", ok, msg)


static func _gases(credit: int) -> LiquidState:
	## A vertical pair of gas alone, the lighter below: a holds eight
	## eighths of air as gas (indices 0 to 7, each at the stored credit
	## given), b eight of steam as gas (8 to 15); both cells are full
	## and typed FLUID. Air's class is 1258 >> 6 = 19 and steam's 629 >>
	## 6 = 9: air is class 0.
	var words: Array = []
	for i in range(8):
		words.append([i, W_CREDIT, credit])
	return _stand(false, [[H.AIR, GAS, _eighths(8)]], [[H.STEAM, GAS, _eighths(8)]], words)


static func _test_gas_alone_two_gases_sort() -> Dictionary:
	## S5 with S4 and S31: a pair of gas alone is loud at any speed, its
	## gas takes part, and two gases sort by the exchange at the pace.
	## _gases. The pair is loud with every particle at rest; it holds no
	## particle that is no gas, so clause 3 fails and the single
	## transfers ask the compression point alone (full cells: 0). Paced:
	## a's eight are marked UPPER (16).
	##   h = 2 * (19 - 9) = 20; g = 20 * (0 - 1_048_576 - 1_048_576) < 0:
	##   air passes down; |g| / (2 * h) = 1_048_576 = t_max. The two
	##   classes hold the same amount, so the medium is the more viscous
	##   of the two, and both read 0: the gain is 10_922 * 10 / 19 =
	##   5748, unslowed.
	##   - Credit 0: a's eight are holders (24), none due: the first
	##     gives, and b holds no air (8 entries of a, 8 of b); b's first
	##     gives, and a holds no steam (8 and 8): 0 and 0: no exchange.
	##     Steps: 16 + 2; 16 + 16 + 1; 8; 16 and 16.
	##   - Credit 59_788, due (65_536): a's eight cross (8 entries) and
	##     b's eight (8): equal at 1_048_576: made. a's eight cross and
	##     pay (16 + 8 + 1 + 64 = 89), b's cross (1). Steps: 16 + 2; 16
	##     + 16 + 1; 8; 8 and 8.
	##   - From credit 0, 13 stage calls (LiqSettle.run, the stage
	##     3 fields formed before each): 5748 a call; after eleven
	##     63_228, under 65_536; in the twelfth 68_976: the gases change
	##     cells and the air stores 3440; in the thirteenth the air lies
	##     below (g = 20 * (1_048_576 - 0 - 1_048_576) = 0) and nothing
	##     is planned: the air, now in the lower cell, keeps its word.
	## Break: leave a pair of gas alone to compression (two gases would
	## never sort), take its gas for particles that take no part, or
	## read a quiet pair (the gate of S5 has no say over gas alone).
	var waiting := _gases(0)
	var due := _gases(59_788)
	var s := _gases(0)
	var run: Array = []
	for nth in range(1, 14):
		L.settle_fields(s)
		LiqSettle.run(s)
		if nth >= 11:
			run.append([nth, s.cell_of_particle(0), s.particle(0, W_CREDIT), s.cell_of_particle(7), s.cell_of_particle(8), s.cell_of_particle(15)])
	var got: Array = [waiting.type[4], waiting.type[7], _planned(waiting, false), _planned(due, false), run]
	var expected: Array = [
		LiquidConstants.TYPE_FLUID, LiquidConstants.TYPE_FLUID,
		[
			[[0, 24, 0, 5748], [1, 24, 0, 5748], [2, 24, 0, 5748], [3, 24, 0, 5748], [4, 24, 0, 5748], [5, 24, 0, 5748], [6, 24, 0, 5748],
				[7, 24, 0, 5748]],
			91, [1, 0, 0, 0, 0],
		],
		[
			[[0, 89, 0, 5748], [1, 89, 0, 5748], [2, 89, 0, 5748], [3, 89, 0, 5748], [4, 89, 0, 5748], [5, 89, 0, 5748], [6, 89, 0, 5748],
				[7, 89, 0, 5748]] + _marks(8, 15, 1),
			75, [1, 1, 0, 0, 0],
		],
		[[11, 4, 63_228, 4, 7, 7], [12, 7, 3440, 7, 4, 4], [13, 7, 3440, 7, 4, 4]],
	]
	var ok := got == expected
	var msg := "expected [the two cells' types, the plan [orders, steps, [wanted, made, way_skips, fall_pairs, passes_closed]] of air over steam waiting and due, [call, the first air's cell, its credit, the last air's cell, the first and last steam's cells] after the calls 11 to 13] %s; got %s" % [
		str(expected), str(got)]
	return H.result("loud_gas_alone_two_gases_sort", ok, msg)
