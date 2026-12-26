class_name TestLiquidSettlePhase
extends RefCounted
## Unit tests for a phase of the settle stage's flat law whole, stage
## 14b (settling amendment 3 of 2026-12-26, 5.2's S26, 6.2's N16; its
## plan's Task F4, decisions 4 and 5, rulings R406 and R409):
## LiqSettlePhase, which clears the order words, plans every pair of
## the phase that runs (LiqSettlePlan) and then applies every particle
## (LiqSettleApply), four phases a stage call. Nothing of the substep
## calls it yet: these tests do. Every expected value is an integer
## derived in its test's comment, or a predicate over a scene with the
## count that shows it was not vacuous, and compared by equality (exact
## T1).
##
## The scenes.
##   - The trio (_trio): a 5x5 walled state whose open cells are x 1 to
##     3, y 1 to 3; row 1 is empty and the three columns of rows 2 and
##     3 hold three pairs of phase 2 (upper row even), cell a over cell
##     b, each a scene derived in another suite:
##       (11, 16) 5.10's tracer, due: an eighth of mercury (index 0,
##         stored credit 60_480) with seven of water (1 to 7) over
##         eight of water (8 to 15). On an even row the tracer crosses
##         and pays (16 + 32 + 8 + 1 + 64 = 121, gain 5056) and b's
##         first water crosses (pace_who_pays_even_and_odd_row): it
##         stores 60_480 + 5056 - 65_536 - 5056 = -5056.
##       (12, 17) one class, a share up: an eighth of mercury (16) over
##         seven eighths and 132_096 q of mercury (17 to 24), 1024 q
##         over a cell. The interval is [-917_504, -1024] and gravity
##         holds the transfer at its upper end: 1024 q b to a. b's
##         first eighth stops the prefix and gives 1024 q, at the dead
##         band and unpaced, to a's particle, seated (132).
##       (13, 18) one class, a crossing with change: water of 300_000 q
##         (25) and 150_000 q (26) over 823_576 q of water that names
##         ash as its first solute (27). The interval is [-598_576,
##         225_000]; t_g = (1_048_576 + 450_000 - 823_576) / 2 =
##         337_500, held to 225_000. The 300_000 q stops the prefix; b
##         holds no water of its key; the 150_000 q takes the change:
##         the remainder 225_000 is paced by water to 112_500, and the
##         giver crosses (3) and gives 300_000 - 112_500 = 187_500 to
##         the taker (4), which then holds 337_500.
##   - LiquidTestHelpers.every_kind_scene: nine rooms of mixed pools,
##     run for twelve stage calls with the stage 3 fields formed before
##     each, as its own tests run the tree's law.
##   - Single pairs of the fixture (LiquidTestHelpers.settle_pair), each
##     derived in the exchange, pace or loud suite, for the counts.
##
## The op words: CROSS 1, GIVE 2, RECV 4, HOLDER 8, UPPER 16, EVEN 32,
## PAY 64, SEAT 128. An eighth is 131_072 q.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

## An eighth of a cell, the spawned particle's amount, 131_072.
const EIGHTH := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
const W_CREDIT := LiquidConstants.W_SINK_CREDIT
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SOLUTE_AMT_A := LiquidConstants.W_SOLUTE_AMT_A
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const QUIET := LiquidConstants.QUIET_SPEED_Q
const REVERSED := LiqSettle.REVERSED
const SHUFFLED := LiqSettle.SHUFFLED
## The stage calls the every-kind scene is run for.
const RUNS := 12


static func run_tests() -> Array:
	return [
		_test_plans_then_applies(),
		_test_leaves_no_order(),
		_test_stale_orders_change_nothing(),
		_test_pair_walk_by_flags(),
		_test_threads_in_any_order(),
		_test_no_particle_holds_two_orders(),
		_test_keeps_the_books(),
		_test_steps_under_n16(),
		_test_tally_counts(),
	]


static func _eighths(n: int) -> Array[int]:
	## n amounts of an eighth of a cell.
	var amounts: Array[int] = []
	for _k in range(n):
		amounts.append(EIGHTH)
	return amounts


static func _trio(lone: bool = false) -> LiquidState:
	## The trio (the header), the stage 3 fields formed. With lone, one
	## more eighth of water (index 28) in cell 8, row 1 over the third
	## column: in phase 2 it is a particle of no pair that runs (the
	## cell above it is the wall).
	var s := L.state(5, 5)
	L.lay(s, 11, H.MERCURY, LIQUID, _eighths(1))
	L.lay(s, 11, H.WATER, LIQUID, _eighths(7))
	L.lay(s, 16, H.WATER, LIQUID, _eighths(8))
	L.lay(s, 12, H.MERCURY, LIQUID, _eighths(1))
	var over: Array[int] = _eighths(7)
	over.append(132_096)
	L.lay(s, 17, H.MERCURY, LIQUID, over)
	L.lay(s, 13, H.WATER, LIQUID, [300_000, 150_000])
	L.lay(s, 18, H.WATER, LIQUID, [823_576])
	s.set_particle(0, W_CREDIT, 60_480)
	s.set_particle(27, W_SOLUTE_A, H.ASH)
	if lone:
		L.lay(s, 8, H.WATER, LIQUID, _eighths(1))
	L.settle_fields(s)
	return s


static func _cells(s: LiquidState) -> Array:
	## The cell of every particle, in index order.
	var cells: Array = []
	for i in range(s.live):
		cells.append(s.cell_of_particle(i))
	return cells


static func _amounts(s: LiquidState) -> Array:
	## The amount of every particle, in index order.
	var amounts: Array = []
	for i in range(s.live):
		amounts.append(s.particle(i, W_AMOUNT))
	return amounts


static func _order_words(s: LiquidState) -> int:
	## The order words of the state that are not 0, counted over the
	## whole array.
	var count := 0
	for word in s.settle_orders:
		if word != 0:
			count += 1
	return count


static func _plan_phase(s: LiquidState, phase: int, tally: LiqSettleTally = null) -> Array[LiqSettlePlan]:
	## The first half of a phase by hand: the order words cleared and
	## every pair of the phase planned, in walk order; the plans are
	## returned for what they read.
	s.settle_orders.fill(0)
	var plans: Array[LiqSettlePlan] = []
	var pairs := LiqSettle.pairs_of(s, phase, false)
	for at in range(0, pairs.size(), 2):
		var plan := LiqSettlePlan.new(s, pairs[at], pairs[at + 1], phase < LiqSettle.VERTICAL_FROM, tally)
		plan.run()
		plans.append(plan)
	return plans


static func _trio_cells() -> Array:
	## The trio's cells once phase 2 is carried out: the tracer (0) in
	## 16 and b's first water (8) in 11; the giver of the crossing with
	## change (25) in 18; every other particle where it lay.
	return [16, 11, 11, 11, 11, 11, 11, 11, 11, 16, 16, 16, 16, 16, 16, 16, 12, 17, 17, 17, 17, 17, 17, 17, 17, 18, 13, 18]


static func _trio_amounts() -> Array:
	## The trio's amounts once phase 2 is carried out: particle 16 holds
	## 131_072 + 1024 = 132_096 and particle 17 131_072 - 1024 =
	## 130_048; particle 25 the paced remainder 112_500 and particle 26
	## 150_000 + 187_500 = 337_500; every other amount stands.
	var e := EIGHTH
	return [e, e, e, e, e, e, e, e, e, e, e, e, e, e, e, e, 132_096, 130_048, e, e, e, e, e, e, 132_096, 112_500, 337_500, 823_576]


static func _test_plans_then_applies() -> Dictionary:
	## S26: a phase is a plan of every pair of the phase that runs and
	## then an apply of every particle. The trio, phase 2 (run_phase):
	## its three pairs are planned and carried out as the header derives
	## them: the tracer stands in 16 with -5056 and particle 8 in 11;
	## 1024 q of mercury passed up from particle 17 to 16; particle 25
	## stands in 18 with 112_500 q and particle 26 holds 337_500 q. No
	## other pair is touched: phase 2 is the pairs of even upper rows,
	## and the pairs side by side (which would level the columns) and
	## those of rows 1 over 2 are other phases'.
	## And the same by hand: the order words cleared, the three plans
	## run, then LiqSettleApply.run, leaves the same particle buffer.
	## Break: apply without planning (nothing moves), plan the pairs of
	## another phase (the columns would exchange sideways), or leave a
	## pair of the phase unplanned.
	var s := _trio()
	LiqSettlePhase.run_phase(s, 2)
	var by_hand := _trio()
	var plans := _plan_phase(by_hand, 2)
	LiqSettleApply.run(by_hand, 2)
	var got: Array = [_cells(s), _amounts(s), s.particle(0, W_CREDIT), plans.size(), by_hand.particles == s.particles]
	var expected: Array = [_trio_cells(), _trio_amounts(), -5056, 3, true]
	var ok := got == expected
	var msg := "expected [the cells, the amounts, the tracer's stored credit, the pairs planned by hand, whether the plans and the apply by hand leave the same particles] of the trio's phase 2 %s; got %s" % [
		str(expected), str(got)]
	return H.result("phase_plans_then_applies", ok, msg)


static func _test_leaves_no_order() -> Dictionary:
	## Ruling R406 (decision 1): the order words are all zero outside a
	## phase: the apply clears every slot it reads. The trio: no word
	## before; once phase 2 is planned by hand, 18 words that are not 0
	## (the tracer's op and gain, a's seven water marks, b's crosser:
	## 10; the share's giver and receiver, op and amount each: 4; the
	## change's giver and taker, op and amount each: 4; the energies and
	## solutes parted are 0); none after the apply. And none after
	## run_phase of each of the four phases on a fresh trio, nor after a
	## whole stage call (run).
	## Break: an apply that leaves a slot it carried out, or a plan
	## whose marks (UPPER, HOLDER and the gain) outlive the phase.
	var s := _trio()
	var before := _order_words(s)
	_plan_phase(s, 2)
	var planned := _order_words(s)
	LiqSettleApply.run(s, 2)
	var got: Array = [before, planned, _order_words(s)]
	for phase in range(LiqSettle.PHASES):
		var each := _trio()
		LiqSettlePhase.run_phase(each, phase)
		got.append(_order_words(each))
	var whole := _trio()
	LiqSettlePhase.run(whole)
	got.append(_order_words(whole))
	var expected: Array = [0, 18, 0, 0, 0, 0, 0, 0]
	var ok := got == expected
	var msg := "expected the order words that are not 0: [before, once phase 2 is planned, once it is applied, after run_phase of each of the phases 0 to 3, after a stage call] %s; got %s" % [
		str(expected), str(got)]
	return H.result("phase_leaves_no_order", ok, msg)


static func _test_stale_orders_change_nothing() -> Dictionary:
	## Ruling R409: a phase clears every order word before it plans, so
	## words left from elsewhere (a state saved or copied in the middle
	## of a phase, a woken pool) plan and apply as a state whose words
	## are clear. The trio with the lone particle (28, in no pair of
	## phase 2), and stale words written by hand:
	##   - particle 3 (a's water in the tracer's pair): CROSS;
	##   - particle 20 (mercury in b of the second pair): UPPER, HOLDER
	##     and PAY with a gain of 9999;
	##   - particle 26 (the change's taker): GIVE of 5000 q;
	##   - particle 28 (in no pair): CROSS.
	## run_phase(2) leaves the particles of the same state run without
	## them, which are the trio's (plans_then_applies) with particle 28
	## where it lay (cell 8), and no order word.
	## Break: no clearing (particle 28 would be carried across a face of
	## no pair, particle 3 cross with the tracer's water, particle 26's
	## order meet the plan's assert), or a clearing of the pairs'
	## particles alone (particle 28).
	var clean := _trio(true)
	LiqSettlePhase.run_phase(clean, 2)
	var stale := _trio(true)
	LiqSettleOrders.add(stale, 3, LiqSettleOrders.CROSS)
	LiqSettleOrders.add(stale, 20, LiqSettleOrders.UPPER | LiqSettleOrders.HOLDER | LiqSettleOrders.PAY)
	LiqSettleOrders.set_gain(stale, 20, 9999)
	LiqSettleOrders.set_share(stale, 26, LiqSettleOrders.GIVE, 5000, 0, 0, 0)
	LiqSettleOrders.add(stale, 28, LiqSettleOrders.CROSS)
	var written := _order_words(stale)
	LiqSettlePhase.run_phase(stale, 2)
	var got: Array = [written, stale.particles == clean.particles, _cells(stale), _amounts(stale), _order_words(stale)]
	var expected: Array = [6, true, _trio_cells() + [8], _trio_amounts() + [EIGHTH], 0]
	var ok := got == expected
	var msg := "expected [the stale order words written, whether the phase leaves the particles of the clean state, the cells, the amounts, the order words left] %s; got %s" % [
		str(expected), str(got)]
	return H.result("phase_stale_orders_change_nothing", ok, msg)


static func _test_pair_walk_by_flags() -> Dictionary:
	## Decision 4 (the spike's run_phase): the order the plan's threads
	## take a phase's pairs in. No flag: the list in walk order.
	## REVERSED alone: the list reversed. SHUFFLED, with or without
	## REVERSED: the list in walk order, walked in the seeded shuffle of
	## the ascending order, the seed 7919 + the phase.
	##   The walk of five pairs (pair_walk). Ascending: 0 to 4, under no
	##   flag and under REVERSED (which reverses the list, not the
	##   walk). Shuffled, phase 3, seed 7922: x = (x * 1_103_515_245 +
	##   12_345) & 0x7fffffff reads 1_789_335_875, 1_605_000_128,
	##   1_509_802_233 and 460_142_654, and for i = 4, 3, 2, 1 the
	##   entries i and x % (i + 1) = 0, 0, 0, 0 are exchanged: [4, 1, 2,
	##   3, 0], [3, 1, 2, 4, 0], [2, 1, 3, 4, 0], [1, 2, 3, 4, 0]. Phase
	##   0, seed 7919: x reads 626_273_788, 398_625_925, 1_485_081_306
	##   and 1_364_835_083, x % (i + 1) = 3, 1, 0, 1: [0, 1, 2, 4, 3],
	##   [0, 4, 2, 1, 3], [2, 4, 0, 1, 3] and the last exchanges entry 1
	##   with itself: [2, 4, 0, 1, 3].
	##   The pairs (pairs_walked). A 7x4 walled state with an eighth of
	##   water in each cell of row 1 (cells 8 to 12): five vertical
	##   pairs of phase 3, (8, 15) to (12, 19). No flag: in x order.
	##   REVERSED: from (12, 19) back. SHUFFLED and REVERSED | SHUFFLED:
	##   the pairs 1, 2, 3, 4, 0 of the x order.
	## Break: shuffle the reversed list under both flags (the spike
	## shuffles the ascending one), reverse the walk as well as the
	## list (REVERSED would read in x order), or one seed for every
	## phase.
	var s := L.state(7, 4)
	for cell in range(8, 13):
		L.lay(s, cell, H.WATER, LIQUID, _eighths(1))
	L.settle_fields(s)
	var got: Array = [
		Array(LiqSettlePhase.pair_walk(5, 3, 0)), Array(LiqSettlePhase.pair_walk(5, 3, REVERSED)),
		Array(LiqSettlePhase.pair_walk(5, 3, SHUFFLED)), Array(LiqSettlePhase.pair_walk(5, 3, REVERSED | SHUFFLED)),
		Array(LiqSettlePhase.pair_walk(5, 0, SHUFFLED)),
		Array(LiqSettlePhase.pairs_walked(s, 3, 0)), Array(LiqSettlePhase.pairs_walked(s, 3, REVERSED)),
		Array(LiqSettlePhase.pairs_walked(s, 3, SHUFFLED)), Array(LiqSettlePhase.pairs_walked(s, 3, REVERSED | SHUFFLED)),
		Array(LiqSettlePhase.pairs_walked(s, 2, 0)),
	]
	var expected: Array = [
		[0, 1, 2, 3, 4], [0, 1, 2, 3, 4], [1, 2, 3, 4, 0], [1, 2, 3, 4, 0], [2, 4, 0, 1, 3],
		[8, 15, 9, 16, 10, 17, 11, 18, 12, 19], [12, 19, 11, 18, 10, 17, 9, 16, 8, 15],
		[9, 16, 10, 17, 11, 18, 12, 19, 8, 15], [9, 16, 10, 17, 11, 18, 12, 19, 8, 15],
		[],
	]
	var ok := got == expected
	var msg := "expected [the walk of five pairs in phase 3 under no flag, REVERSED, SHUFFLED and both, in phase 0 under SHUFFLED; the pairs of five columns in phase 3 under no flag, REVERSED, SHUFFLED and both; the pairs of phase 2] %s; got %s" % [
		str(expected), str(got)]
	return H.result("phase_pair_walk_by_flags", ok, msg)


static func _scene_run(flags: int, tally: LiqSettleTally = null) -> LiquidState:
	## The every-kind scene after RUNS stage calls under the flags, the
	## stage 3 fields formed before each.
	var s := L.every_kind_scene()
	for _run in range(RUNS):
		L.settle_fields(s)
		LiqSettlePhase.run(s, flags, tally)
	return s


static func _test_threads_in_any_order() -> Dictionary:
	## S26 (gate H6): the pairs of a phase share no cell and a plan
	## writes its own two cells' order words alone; the apply's threads
	## share no word: every order of the threads leaves the same state.
	## The every-kind scene, twelve stage calls, under no flag, under
	## REVERSED, under SHUFFLED and under both: one particle buffer. Not
	## vacuous: the run under no flag differs from the scene as laid,
	## and its tally counts transfers and exchanges made.
	## Break: a plan that reads a neighbour pair's order words or cell,
	## or state kept between two plans (a static of the spike's kind).
	var tally := LiqSettleTally.new()
	var plain := _scene_run(0, tally)
	var got: Array = [
		_scene_run(REVERSED).particles == plain.particles, _scene_run(SHUFFLED).particles == plain.particles,
		_scene_run(REVERSED | SHUFFLED).particles == plain.particles,
		plain.particles != L.every_kind_scene().particles, tally.transfers > 0, tally.exchanges_made > 0, tally.books_bad,
	]
	var expected: Array = [true, true, true, true, true, true, 0]
	var ok := got == expected
	var msg := "expected [whether the scene after twelve stage calls under REVERSED, under SHUFFLED and under both holds the particles it holds under no flag; whether those differ from the scene as laid; whether transfers and exchanges were made; the stage calls that did not keep the books] %s; got %s (transfers %d, exchanges made %d)" % [
		str(expected), str(got), tally.transfers, tally.exchanges_made]
	return H.result("phase_threads_in_any_order", ok, msg)


static func _test_no_particle_holds_two_orders() -> Dictionary:
	## S26: within a phase a particle holds at most one of CROSS, GIVE
	## and RECV, but for the giver of a crossing with change, which
	## holds CROSS and GIVE: an exchange's walks pass over a particle
	## the pair's transfers ordered (S29). The every-kind scene, twelve
	## stage calls with each phase done by hand: after the plans and
	## before the apply every particle's op word is read: its three
	## order bits are 0, 1 (CROSS), 2 (GIVE), 4 (RECV) or 3 (CROSS and
	## GIVE); 5, 6 and 7 are counted as two orders. None is; and each
	## of the four kinds was seen. The phases by hand leave the
	## particles LiqSettlePhase.run leaves.
	## (exchange_passes_over_an_ordered_particle derives one such pair
	## by hand.)
	## Break: an exchange that crosses a particle the single transfer
	## gave from (CROSS | GIVE on a share's giver reads as a crossing
	## with change: the write's assert stops that), or a receiver named
	## twice (RECV with CROSS: 5).
	var s := L.every_kind_scene()
	var seen := {0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0}
	for _run in range(RUNS):
		L.settle_fields(s)
		for phase in range(LiqSettle.PHASES):
			LiqCellLists.run(s)
			_plan_phase(s, phase)
			for i in range(s.live):
				var bits := LiqSettleOrders.op(s, i) & (LiqSettleOrders.CROSS | LiqSettleOrders.GIVE | LiqSettleOrders.RECV)
				seen[bits] += 1
			LiqSettleApply.run(s, phase)
	var two: int = seen[5] + seen[6] + seen[7]
	var got: Array = [two, seen[1] > 0, seen[2] > 0, seen[4] > 0, seen[3] > 0, s.particles == _scene_run(0).particles]
	var expected: Array = [0, true, true, true, true, true]
	var ok := got == expected
	var msg := "expected [the particles read with two orders in a phase, whether a crosser, a giver, a receiver and the giver of a crossing with change were seen, whether the phases by hand leave the stage calls' particles] %s; got %s (seen by order bits %s)" % [
		str(expected), str(got), str(seen)]
	return H.result("phase_no_particle_holds_two_orders", ok, msg)


static func _test_keeps_the_books() -> Dictionary:
	## S26 with S14: a phase moves amounts, energy and solute between
	## particles of one key and creates none: the books (LiqSettle.books:
	## amount and energy by substance, solute amount by solute) stand,
	## and a stage call that kept them leaves the tally's books_bad at
	## 0. The trio with words on the givers: particle 17 holds an energy
	## of 1_000_000; particles 25 and 26 name sand as their first solute
	## (one key still, and not b's), particle 25 with an energy of
	## 900_000 and 30_000 q of it.
	##   - The share: particle 17 gives 1024 of its 131_072 q: the
	##     energy's part is floor(1_000_000 * 1024 / 131_072) = 7812: it
	##     keeps 992_188 and particle 16 holds 7812.
	##   - The change: particle 25 gives 187_500 of its 300_000 q: the
	##     energy's part is 900_000 * 187_500 / 300_000 = 562_500 and
	##     the solute's 30_000 * 187_500 / 300_000 = 18_750: it keeps
	##     337_500 and 11_250; particle 26 holds 562_500 and 18_750.
	##   The books after phase 2 are the books before; and after a whole
	##   stage call on a fresh copy (in which the columns also exchange
	##   sideways) they are the books before, with books_bad 0.
	## Break: a part formed over the receiver's amount, a share's part
	## left with the giver, or a call's books not compared.
	var s := _booked_trio()
	var before := LiqSettle.books(s)
	LiqSettlePhase.run_phase(s, 2)
	var parts: Array = [
		s.particle(17, W_ENERGY), s.particle(16, W_ENERGY), s.particle(25, W_ENERGY), s.particle(26, W_ENERGY),
		s.particle(25, W_SOLUTE_AMT_A), s.particle(26, W_SOLUTE_AMT_A),
	]
	var whole := _booked_trio()
	var tally := LiqSettleTally.new()
	LiqSettlePhase.run(whole, 0, tally)
	var got: Array = [parts, LiqSettle.books(s) == before, LiqSettle.books(whole) == before, tally.books_bad, whole.particles != s.particles]
	var expected: Array = [[992_188, 7812, 337_500, 562_500, 11_250, 18_750], true, true, 0, true]
	var ok := got == expected
	var msg := "expected [[the energies of particles 17, 16, 25 and 26, the solute amounts of 25 and 26] after phase 2, whether its books stand, whether a stage call's stand, its books_bad, whether the stage call did more than phase 2] %s; got %s" % [
		str(expected), str(got)]
	return H.result("phase_keeps_the_books", ok, msg)


static func _booked_trio() -> LiquidState:
	## The trio with the energies and the solute of phase_keeps_the_books
	## on its givers.
	var s := _trio()
	s.set_particle(17, W_ENERGY, 1_000_000)
	s.set_particle(25, W_ENERGY, 900_000)
	s.set_particle(25, W_SOLUTE_A, H.SAND)
	s.set_particle(26, W_SOLUTE_A, H.SAND)
	s.set_particle(25, W_SOLUTE_AMT_A, 30_000)
	return s


static func _n16(in_a: int, in_b: int, classes: int, loud: bool) -> int:
	## N16's bound on the list entries one plan visits, as the plan
	## counts them, for a pair whose lists hold in_a and in_b particles
	## and whose classes are `classes`, with m the longer list: the
	## gather, in_a + in_b; a class's single transfer, 1 and at most
	## three walks, 3 * m; the amounts that can take part, in_a + in_b,
	## twice in a loud pair; and for each of the classes * (classes - 1)
	## / 2 class pairs 1, the holders' walk in_a, and SETTLE_ROUNDS
	## rounds of two deliveries of at most three walks: 24 * m.
	var m := maxi(in_a, in_b)
	var class_pairs := classes * (classes - 1) / 2
	return ((in_a + in_b) + classes * (1 + 3 * m) + (in_a + in_b) * (2 if loud else 1)
		+ class_pairs * (1 + in_a + LiquidConstants.SETTLE_ROUNDS * 6 * m))


static func _test_steps_under_n16() -> Dictionary:
	## N16: a pair's plan visits a number of list entries bounded by its
	## two lists' lengths and its classes alone (_n16), whatever its
	## transfers and rounds come to.
	##   The bound of the tracer's pair (8 and 8 particles, two classes,
	##   quiet): 16 + 2 * 25 + 16 + 1 * (1 + 8 + 192) = 283; its plan
	##   visits 75 while it waits (pace_holders_and_gain: the gather 16,
	##   the classes 2, the amounts 16, the class pair 1, the holders 8
	##   and one round of two deliveries of two whole walks each, 32).
	##   Loud: 299.
	##   Every plan of the every-kind scene's twelve stage calls, each
	##   phase done by hand: none visits more than its bound. Not
	##   vacuous: plans ran, plans of two classes or more among them,
	##   and steps were counted.
	## Break: a walk repeated while the totals differ with no cap on the
	## rounds, or a walk for each crosser.
	var s := L.every_kind_scene()
	var over := 0
	var plans := 0
	var mixed := 0
	var loud := 0
	var most := 0
	for _run in range(RUNS):
		L.settle_fields(s)
		for phase in range(LiqSettle.PHASES):
			LiqCellLists.run(s)
			for plan in _plan_phase(s, phase):
				plans += 1
				var bound := _n16(plan.members[0].size(), plan.members[1].size(), plan.pair.rho.size(), plan.pair.loud)
				if plan.steps > bound:
					over += 1
				if plan.pair.rho.size() >= 2:
					mixed += 1
				if plan.pair.loud:
					loud += 1
				most = maxi(most, plan.steps)
			LiqSettleApply.run(s, phase)
	var tracer := L.settle_pair(false)
	L.lay(tracer, 4, H.MERCURY, LIQUID, _eighths(1))
	L.lay(tracer, 4, H.WATER, LIQUID, _eighths(7))
	L.lay(tracer, 7, H.WATER, LIQUID, _eighths(8))
	L.settle_fields(tracer)
	var waiting := LiqSettlePlan.new(tracer, 4, 7, false)
	waiting.run()
	var got: Array = [_n16(8, 8, 2, false), _n16(8, 8, 2, true), waiting.steps, over, plans > 0, mixed > 0, most > 0]
	var expected: Array = [283, 299, 75, 0, true, true, true]
	var ok := got == expected
	var msg := "expected [N16's bound for the tracer's pair quiet and loud, the steps of its plan while it waits, the plans of the every-kind scene past their bound, whether plans ran, whether plans of two classes or more ran, whether a step was counted] %s; got %s (plans %d, of two classes or more %d, loud %d, the most steps %d)" % [
		str(expected), str(got), plans, mixed, loud, most]
	return H.result("phase_steps_under_n16", ok, msg)


static func _pair_scene(horizontal: bool, rows_a: Array, rows_b: Array, words: Array) -> LiquidState:
	## The fixture's pair (LiquidTestHelpers.settle_pair: a = 5 beside b
	## = 6, a pair of phase 1, or a = 4 over b = 7, a pair of phase 3)
	## laid from rows of [substance, kind, amounts], cell a's and then
	## cell b's, each of words, [particle, word, value], stored, and the
	## stage 3 fields formed.
	var s := L.settle_pair(horizontal)
	var a := s.width + 1
	var b := a + (1 if horizontal else s.width)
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
	L.settle_fields(s)
	return s


static func _counted_scenes() -> Array:
	## The six pairs of phase_tally_counts, [state, phase], each derived
	## in the suite its test names.
	var e := EIGHTH
	var water := H.WATER
	var mercury := H.MERCURY
	return [
		[_pair_scene(true, [[mercury, LIQUID, [60_000, 71_072, 15_000, 157_928]], [water, LIQUID, [744_576]]],
			[[water, LIQUID, [131_072, 10_000, 9000, 898_504]]], [[4, W_SOLUTE_A, H.ASH]]), 1],
		[_pair_scene(true, [[mercury, LIQUID, [60_000, 71_072, 15_000, 157_928]], [water, LIQUID, [744_576]]],
			[[water, LIQUID, [126_072, 15_000, 9000, 898_504]]], [[4, W_SOLUTE_A, H.ASH]]), 1],
		[_pair_scene(true, [[mercury, LIQUID, [900_000, 50_000]], [water, LIQUID, [198_576]]],
			[[mercury, LIQUID, [300_000]], [water, LIQUID, [648_576]]], []), 1],
		[_pair_scene(false, [[H.SAND, SEDIMENT, [e]], [water, LIQUID, [e, e, e, e]]], [[water, LIQUID, [e, e, e, e, e]]],
			[[9, W_VEL_X, QUIET]]), 3],
		[_pair_scene(false, [[mercury, LIQUID, [e, e]], [water, LIQUID, [e, e, e, e, e, e]]], [[water, LIQUID, [e, e, e, e, e, e, e, e]]],
			[[0, W_VEL_Y, -QUIET], [0, W_CREDIT, 60_480], [15, W_VEL_X, QUIET]]), 3],
		[_pair_scene(false, [[mercury, LIQUID, [300_000, 100_000]], [water, LIQUID, [e, e, e, e, 124_288]]],
			[[mercury, LIQUID, [798_576]], [water, LIQUID, [e, 118_928]]], [[0, W_CREDIT, 55_424], [7, W_SOLUTE_A, H.ASH]]), 3],
	]


static func _test_tally_counts() -> Dictionary:
	## The flat law's counts (the plan's decision 5; LiqSettleTally),
	## fed by the plans of a phase run with a tally (run_phase): steps
	## and steps_most; transfers; exchanges_wanted and exchanges_made;
	## round4, the exchanges made in the fourth round; seats, the
	## shares that crossed a face; fall_pairs, the pairs that asked
	## gravity by S31's third clause; way_skips, the particles passed
	## over for their motion; waits, the pairs with a holder that is not
	## due. One tally over six pairs, each the one pair of its phase:
	##   1. exchange_equal_in_four_rounds: 65 steps; wanted and made, in
	##      the fourth round; whole particles alone: no seat.
	##   2. exchange_unequal_after_four_is_dropped: 70 steps; wanted,
	##      not made.
	##   3. exchange_amounts_summed_once's first: 24 steps; one single
	##      transfer, a share across the face (a seat); one exchange
	##      wanted and made in the first round, a crosser against a
	##      share (a seat).
	##   4. loud_fall_counts_sediment_under_a_fluid_cell's first: 42
	##      steps; two single transfers of whole particles; the pair
	##      asked gravity by the clause.
	##   5. loud_against_the_way_is_still_a_holder's second: 91 steps;
	##      wanted, not made; one particle passed over for its motion;
	##      a holder that is not due; the pair asked gravity by the
	##      clause.
	##   6. pace_cap_holds_a_share_not_a_change's first: 44 steps;
	##      wanted and made in the first round; a crossing with change,
	##      which seats nobody; a holder that is not due.
	## The counts never feed the law: the particles of each scene run
	## with the tally are those of the same scene run without one.
	## Break: count an exchange wanted as made, every made exchange as
	## a fourth round, a change's taker as a seat, or let a count steer
	## a plan.
	var tally := LiqSettleTally.new()
	var counts: Array = []
	var same := 0
	var with_tally: Array = _counted_scenes()
	var without: Array = _counted_scenes()
	for at in range(with_tally.size()):
		var scene: Array = with_tally[at]
		var s: LiquidState = scene[0]
		var phase: int = scene[1]
		LiqSettlePhase.run_phase(s, phase, 0, tally)
		counts.append([
			tally.steps, tally.steps_most, tally.transfers, tally.exchanges_wanted, tally.exchanges_made, tally.round4, tally.seats,
			tally.fall_pairs, tally.way_skips, tally.waits,
		])
		var bare: Array = without[at]
		var plain: LiquidState = bare[0]
		LiqSettlePhase.run_phase(plain, phase)
		if plain.particles == s.particles:
			same += 1
	var got: Array = [counts, same]
	var expected: Array = [
		[
			[65, 65, 0, 1, 1, 1, 0, 0, 0, 0],
			[135, 70, 0, 2, 1, 1, 0, 0, 0, 0],
			[159, 70, 1, 3, 2, 1, 2, 0, 0, 0],
			[201, 70, 3, 3, 2, 1, 2, 1, 0, 0],
			[292, 91, 3, 4, 2, 1, 2, 2, 1, 1],
			[336, 91, 3, 5, 3, 1, 2, 2, 1, 2],
		],
		6,
	]
	var ok := got == expected
	var msg := "expected [the tally's [steps, steps_most, transfers, exchanges_wanted, exchanges_made, round4, seats, fall_pairs, way_skips, waits] after each of six pairs' phases, the scenes whose particles with a tally are those without] %s; got %s" % [
		str(expected), str(got)]
	return H.result("phase_tally_counts", ok, msg)
