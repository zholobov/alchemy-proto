class_name TestLiquidSettleDeliver
extends RefCounted
## Unit tests for a delivery of the settle stage's flat law, stage 14b
## (settling amendment 3 of 2026-12-26, 5.4's S28, with what 5.2's S26,
## 5.5's S29, 5.6's S30 and 5.7's S31 ask of a delivery; its plan's Task
## F3, decision 2, ruling R399): LiqSettleDeliver.plan, one side of a
## transfer planned by one walk of the giving cell's list, one of the
## other cell's and at most one more of the giving cell's, and
## LiqSettleDeliver.write, which turns a planned delivery into order
## words (LiqSettleOrders). The substep reaches both through the stage
## (LiqSettle.run, since the plan's Task F6); these tests call them
## alone. Every expected value is an integer derived in its test's
## comment and compared by equality (exact T1).
##
## The law, the measured code (LiqSettleFlat._deliver and _write of
## spike 7 under the candidate's switches): of class k out of the
## giving cell, at most `target`.
##   - The prefix rule. The taking-part particles of the class, in the
##     list's order, cross whole while the amounts crossed before one,
##     plus its own, come to no more than target. The first that would
##     pass it is the stopper; the walk ends there.
##   - The giver is the stopper. In a paced side (due_only) only a
##     holder that is due (its stored credit plus the gain at POS_ONE =
##     65_536 or more) may cross whole or be the stopper; with no_whole
##     no particle may. In those the giver is the first taking-part
##     particle of the class that does not cross, unless a due holder
##     stops the prefix, which then gives.
##   - The share. With rest = target less what crossed whole, above 0:
##     the receiver is the smallest taking-part particle of the giver's
##     key in the other cell under SHARE_CEIL_Q = 1_048_576, the first
##     on a tie; the share is the least of rest, the giver's amount and
##     the receiver's room under the ceiling, held to a cap above 0 and
##     0 under a cap below 0.
##   - The crossing with change. No such receiver, a stopper, rest at
##     SIZE_MIN_Q = 16_384 or more: the stopper crosses whole and gives
##     its amount less rest to the smallest other taking-part particle
##     of its key that stays in its own cell and has the room under the
##     ceiling (the first on a tie; one more walk of the giving list).
##   - Who is passed over: a particle that holds an order of the phase
##     (CROSS, GIVE or RECV) in every walk when skip_ordered is set
##     (S29), and in the giving walk alone a particle moving against
##     the delivery's way at QUIET_SPEED_Q = 16_384 or more on the
##     pair's axis (S31, `against`).
##
## How a delivery is read. _delivered plans one over the fixture's pair
## as the state stands and returns its row, [whole, giver, receiver,
## share, change, due, the crossers, steps]; its options name the
## parameters a single transfer leaves at rest (due_only, gain, cap,
## no_whole, against, skip_ordered) and `change`, which a single
## transfer sets. steps counts the list entries the walks visited.
##
## The fixture is LiquidTestHelpers' (settle_pair, lay, settle_fields):
## a walled state whose only open cells are the pair's, a = width + 1
## and b beside it (horizontal: a = 5, b = 6, on a floor, where no
## particle is in flight) or below it (vertical: a = 4, b = 7). An
## eighth is 131_072 q, the spawned particle's amount. Water is one
## class (16_384) and mercury a denser one (221_184): in a pair of both,
## mercury is class 0 and water class 1.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const SOURCE := "res://src/liquids/twin/settle_deliver.gd"
const FRAC_ONE := FixedMath.FRAC_ONE
## An eighth of a cell, the spawned particle's amount, 131_072.
const EIGHTH := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SOLUTE_AMT_A := LiquidConstants.W_SOLUTE_AMT_A
const W_SOLUTE_B := LiquidConstants.W_SOLUTE_B
const W_SOLUTE_AMT_B := LiquidConstants.W_SOLUTE_AMT_B
const W_SINK_CREDIT := LiquidConstants.W_SINK_CREDIT
const CROSS := LiqSettleOrders.CROSS
const GIVE := LiqSettleOrders.GIVE
const RECV := LiqSettleOrders.RECV
const HOLDER := LiqSettleOrders.HOLDER
const UPPER := LiqSettleOrders.UPPER
const EVEN := LiqSettleOrders.EVEN
const PAY := LiqSettleOrders.PAY
const SEAT := LiqSettleOrders.SEAT
## The words of an order slot.
const SLOT := LiquidConstants.SETTLE_ORDER_WORDS
## S5's quiet speed, 16_384.
const QUIET := LiquidConstants.QUIET_SPEED_Q
## The mercury-in-water gain of the sink pace (LiqSettleSink's header).
const G := 5056


static func run_tests() -> Array:
	return [
		_test_prefix_on_both_sides_of_target(),
		_test_stopper_is_the_giver(),
		_test_giver_is_first_that_does_not_cross(),
		_test_receiver_is_smallest_of_the_key(),
		_test_crossing_with_change(),
		_test_change_floor_at_size_min(),
		_test_no_receiver_and_no_taker_passes_nothing(),
		_test_passes_over_an_ordered_particle(),
		_test_passes_over_a_particle_moving_against(),
		_test_cap_holds_the_share(),
		_test_out_particles_take_no_part(),
		_test_write_energy_and_solutes_in_proportion(),
		_test_write_marks_the_share_seated_and_the_change_not(),
	]


static func _a(s: LiquidState) -> int:
	## Cell a of the fixture's pair, width + 1.
	return s.width + 1


static func _b(s: LiquidState, horizontal: bool) -> int:
	## Cell b of the fixture's pair: a's right neighbour or its lower one.
	return _a(s) + (1 if horizontal else s.width)


static func _pair(s: LiquidState, horizontal: bool) -> LiqSettlePair:
	## The fixture's pair over the state as it stands (the lists current).
	return LiqSettlePair.new(s, _a(s), _b(s, horizontal), horizontal)


static func _lay_rows(s: LiquidState, horizontal: bool, rows_a: Array, rows_b: Array, words: Array) -> void:
	## Lays rows of [substance, kind, amounts] in the fixture's cell a and
	## then in its cell b, the particle indices in the order laid, and
	## stores each of words, [particle, word, value].
	var sides: Array = [rows_a, rows_b]
	for side in range(2):
		var cell := _a(s) if side == 0 else _b(s, horizontal)
		var rows: Array = sides[side]
		for row: Array in rows:
			var sub: int = row[0]
			var kind: int = row[1]
			var amounts: Array[int] = []
			amounts.assign(row[2])
			L.lay(s, cell, sub, kind, amounts)
	for row: Array in words:
		var i: int = row[0]
		var word: int = row[1]
		var value: int = row[2]
		s.set_particle(i, word, value)


static func _stand(horizontal: bool, rows_a: Array, rows_b: Array, words: Array = []) -> LiquidState:
	## The fixture laid from rows (_lay_rows) and this substep's stage 3
	## fields formed over the particles as they lie, the lists among them.
	var s := L.settle_pair(horizontal)
	_lay_rows(s, horizontal, rows_a, rows_b, words)
	L.settle_fields(s)
	return s


static func _water(amounts: Array) -> Array:
	## One row of _stand: liquid particles of water with the given amounts.
	return [H.WATER, LIQUID, amounts]


static func _mercury(amounts: Array) -> Array:
	## One row of _stand: liquid particles of mercury.
	return [H.MERCURY, LIQUID, amounts]


static func _row(d: LiqSettleDelivery) -> Array:
	## A delivery's row: [whole, giver, receiver, share, change, due, the
	## crossers, steps].
	return [d.whole, d.giver, d.receiver, d.share, d.change, d.due, Array(d.crossers), d.steps]


static func _delivered(s: LiquidState, horizontal: bool, from: int, k: int, target: int, opts: Dictionary = {}) -> Array:
	## The row of one delivery of at most target of class k out of the
	## side `from` (0: a gives, 1: b gives) of the fixture's pair as the
	## state stands. opts names what differs from a single transfer's
	## call: due_only (false), gain (0), cap (0), change (true), no_whole
	## (false), against (0), skip_ordered (false).
	var pair := _pair(s, horizontal)
	var mem: Array[PackedInt32Array] = [pair.members(0), pair.members(1)]
	var due_only: bool = opts.get("due_only", false)
	var gain: int = opts.get("gain", 0)
	var cap: int = opts.get("cap", 0)
	var change: bool = opts.get("change", true)
	var no_whole: bool = opts.get("no_whole", false)
	var against: int = opts.get("against", 0)
	var skip_ordered: bool = opts.get("skip_ordered", false)
	return _row(LiqSettleDeliver.plan(s, pair, mem[from], mem[1 - from], k, target, due_only, gain, cap, change, no_whole, against, skip_ordered))


static func _slot(s: LiquidState, i: int) -> Array:
	## The six order words of slot i, read from the array itself.
	return Array(s.settle_orders.slice(i * SLOT, (i + 1) * SLOT))


static func _slots(s: LiquidState) -> Array:
	## The six order words of every slot under live, in index order.
	var got: Array = []
	for i in range(s.live):
		got.append(_slot(s, i))
	return got


static func _lines(head: String, pattern: String) -> int:
	## The number of code lines of the function `head` of the delivery's
	## source that match the pattern, read with the static guards' scanner
	## (comments and messages left out).
	var text := FileAccess.get_file_as_string(SOURCE)
	return TestStaticGuards.findings(L.body_of(text, head), PackedStringArray([pattern]), head).size()


static func _test_prefix_on_both_sides_of_target() -> Dictionary:
	## S28's prefix rule: a particle crosses whole while the amounts
	## crossed before it, plus its own, come to no more than target; the
	## first that would pass it stops the walk and is the giver. Water, a
	## horizontal pair: a holds two eighths (indices 0, 1) and 1000 q (2),
	## b one eighth (3). Out of a:
	##   - target 131_071: the first eighth would pass it: nothing
	##     crosses, particle 0 stops the walk after one entry; rest =
	##     131_071, b's one particle receives min(131_071, 131_072,
	##     1_048_576 - 131_072) = 131_071; two entries visited.
	##   - target 131_072: 0 + 131_072 is no more than it: particle 0
	##     crosses; 131_072 + 131_072 would pass: particle 1 stops; rest 0:
	##     no walk of b, no share.
	##   - target 131_073: the same crossing, rest 1: a share of 1 q.
	##   - target 136_072: particle 1 stops the walk at 131_072 crossed;
	##     the 1000 q behind it would fit (132_072) and is not reached:
	##     rest 5000 passes as a share.
	##   - target 262_144: both eighths cross (262_144 is no more than
	##     it); 263_144 would pass: particle 2 stops, rest 0.
	##   - target 263_143: rest 999 of particle 2's 1000 q.
	##   - target 263_144: all three cross; no particle stopped the walk
	##     and none is left: no giver, due false.
	##   - target 300_000: all three cross, rest 36_856, and with no
	##     giver nothing more passes (no walk of b: three entries).
	## Out of b: target 131_072: its eighth crosses, no giver, one entry;
	## target 131_071: it stops, and the smallest of a, the 1000 q (2),
	## receives min(131_071, 131_072, 1_047_576) = 131_071 after a walk of
	## a's three.
	## Break: compare with < (a particle that completes the target
	## exactly would stay), walk on past the stopper (the 1000 q would
	## cross at 136_072), or name a giver when every particle crossed.
	var s := _stand(true, [_water([EIGHTH, EIGHTH, 1000])], [_water([EIGHTH])])
	var got: Array = []
	for target: int in [131_071, 131_072, 131_073, 136_072, 262_144, 263_143, 263_144, 300_000]:
		got.append(_delivered(s, true, 0, 0, target))
	got.append(_delivered(s, true, 1, 0, 131_072))
	got.append(_delivered(s, true, 1, 0, 131_071))
	var expected: Array = [
		[0, 0, 3, 131_071, false, true, [], 2],
		[131_072, 1, -1, 0, false, true, [0], 2],
		[131_072, 1, 3, 1, false, true, [0], 3],
		[131_072, 1, 3, 5000, false, true, [0], 3],
		[262_144, 2, -1, 0, false, true, [0, 1], 3],
		[262_144, 2, 3, 999, false, true, [0, 1], 4],
		[263_144, -1, -1, 0, false, false, [0, 1, 2], 3],
		[263_144, -1, -1, 0, false, false, [0, 1, 2], 3],
		[131_072, -1, -1, 0, false, false, [3], 1],
		[0, 3, 2, 131_071, false, true, [], 4],
	]
	var ok := got == expected
	var msg := "expected the deliveries [whole, giver, receiver, share, change, due, crossers, steps] out of a at the targets 131_071, 131_072, 131_073, 136_072, 262_144, 263_143, 263_144 and 300_000 and out of b at 131_072 and 131_071 %s; got %s" % [
		str(expected), str(got)]
	return H.result("deliver_prefix_on_both_sides_of_target", ok, msg)


static func _test_stopper_is_the_giver() -> Dictionary:
	## S28: the giver is the stopper; and in a paced side (S30; due_only)
	## only a holder that is due may be the stopper, and a due holder that
	## stops the prefix gives the share, not an earlier particle that
	## waits (the code's `paydue`). A holder is due when its stored credit
	## plus the pair's gain is POS_ONE = 65_536 or more. Water, a
	## horizontal pair (the delivery reads its parameters and the credit
	## word; the paced pair that hands them is the exchange's): a holds an
	## eighth (0), 200_000 q (1) and an eighth (2), b an eighth (3); the
	## gain is 5056; particle 0's credit is 0 and particle 2's 65_536.
	##   - Particle 1 at a credit of 60_480, 60_480 + 5056 = 65_536: due.
	##     Target 150_000: particle 0 is not due (5056) and waits;
	##     particle 1 is due and 200_000 would pass the target: it stops
	##     the walk after two entries and is the giver; b's eighth
	##     receives min(150_000, 200_000, 917_504) = 150_000; due true.
	##   - One quantum less, 60_479: 65_535, not due. Particles 0 and 1
	##     wait, the first of them is the giver; particle 2 is due
	##     (65_536 + 5056) and 131_072 is no more than the target: it
	##     crosses, behind two that wait; nothing stopped the walk (three
	##     entries); rest = 18_928 passes from particle 0: min(18_928,
	##     131_072, 917_504); due false.
	##   - Without due_only the credits are not read: particle 0 crosses,
	##     particle 1 stops (331_072) and gives 18_928.
	## Break: leave the share with the first particle that waits when a
	## due holder stops the prefix (131_072 q from particle 0), read the
	## credit without the gain, or due at > POS_ONE.
	var a_row: Array = [_water([EIGHTH, 200_000, EIGHTH])]
	var b_row: Array = [_water([EIGHTH])]
	var paced := {"due_only": true, "gain": G}
	var due := _stand(true, a_row, b_row, [[1, W_SINK_CREDIT, 60_480], [2, W_SINK_CREDIT, 65_536]])
	var short := _stand(true, a_row, b_row, [[1, W_SINK_CREDIT, 60_479], [2, W_SINK_CREDIT, 65_536]])
	var got: Array = [_delivered(due, true, 0, 0, 150_000, paced), _delivered(short, true, 0, 0, 150_000, paced), _delivered(due, true, 0, 0, 150_000)]
	var expected: Array = [
		[0, 1, 3, 150_000, false, true, [], 3],
		[131_072, 0, 3, 18_928, false, false, [2], 4],
		[131_072, 1, 3, 18_928, false, true, [0], 3],
	]
	var ok := got == expected
	var msg := "expected the deliveries [whole, giver, receiver, share, change, due, crossers, steps] of 150_000 q in a paced side with the second particle due at 60_480 + 5056, not due at 60_479 + 5056, and unpaced %s; got %s" % [
		str(expected), str(got)]
	return H.result("deliver_stopper_is_the_giver", ok, msg)


static func _test_giver_is_first_that_does_not_cross() -> Dictionary:
	## S28 with S30's two restrictions: in the paced side only a due
	## holder may cross whole or stop the prefix (due_only), and in the
	## lighter class's side without a passage no particle may (no_whole).
	## Where nothing stops the prefix the giver is the first taking-part
	## particle of the class that does not cross, the walk goes to the
	## list's end, and there is no stopper, so no crossing with change.
	## Water, a horizontal pair: a holds an eighth (0), 200_000 q (1) and
	## an eighth (2); b an eighth (3); every credit 0, the gain 0.
	##   - due_only, nobody due, target 150_000: nobody crosses though the
	##     first eighth would fit; the giver is particle 0 after a walk of
	##     all three; the share is min(150_000, its 131_072, 917_504) =
	##     131_072, the giver's amount; due false.
	##   - no_whole, target 150_000: the same row.
	##   - no_whole, target 400_000, which all three together would fit:
	##     the same row: nobody crosses.
	## With mercury in b in place of water (classes: mercury 0, water 1;
	## b's eighth of mercury is index 3), no particle of the key stands
	## in b:
	##   - no_whole, change allowed, target 150_000: the giver is particle
	##     0, no receiver, and with no stopper no crossing with change:
	##     nothing passes (three entries of a, one of b).
	##   - the same call without no_whole: particle 0 crosses, particle 1
	##     stops (331_072 would pass); rest = 18_928 is 16_384 or more and
	##     the stopper crosses with change: 200_000 - 18_928 = 181_072 q
	##     go to the smallest other water particle that stays, particle 2
	##     (131_072 + 181_072 = 312_144, under the ceiling; particle 0
	##     crosses): two entries, one of b, three more of a.
	## Break: end the walk at the first particle that may not cross, make
	## it the stopper (a crossing with change would form), or let it
	## cross.
	var a_row: Array = [_water([EIGHTH, 200_000, EIGHTH])]
	var s := _stand(true, a_row, [_water([EIGHTH])])
	var other := _stand(true, a_row, [_mercury([EIGHTH])])
	var got: Array = [
		_delivered(s, true, 0, 0, 150_000, {"due_only": true}), _delivered(s, true, 0, 0, 150_000, {"no_whole": true}),
		_delivered(s, true, 0, 0, 400_000, {"no_whole": true}), _delivered(other, true, 0, 1, 150_000, {"no_whole": true}),
		_delivered(other, true, 0, 1, 150_000),
	]
	var expected: Array = [
		[0, 0, 3, 131_072, false, false, [], 4],
		[0, 0, 3, 131_072, false, false, [], 4],
		[0, 0, 3, 131_072, false, false, [], 4],
		[0, 0, -1, 0, false, false, [], 4],
		[131_072, 1, 2, 18_928, true, true, [0], 6],
	]
	var ok := got == expected
	var msg := "expected the deliveries [whole, giver, receiver, share, change, due, crossers, steps] with nobody due, with no_whole at 150_000 and at 400_000, and beside a cell of another key with no_whole and without %s; got %s" % [
		str(expected), str(got)]
	return H.result("deliver_giver_is_first_that_does_not_cross", ok, msg)


static func _test_receiver_is_smallest_of_the_key() -> Dictionary:
	## S28's share: the receiver is the smallest taking-part particle of
	## the giver's key in the other cell under the share's ceiling,
	## SHARE_CEIL_Q = 1_048_576, the first on a tie; the share is the
	## least of rest, the giver's amount and the receiver's room under
	## the ceiling.
	## The key and the tie. A horizontal pair: a holds 500_000 q of water
	## (index 0); b water of 200_000 q (1), 100_000 q (2) and 100_000 q
	## (3), 50_000 q of mercury (4) and 60_000 q of water that names ash
	## as its first solute (5): another key of water's class. Classes:
	## mercury 0, water 1. Target 300_000 of water out of a: particle 0
	## stops the walk at once (500_000 would pass), rest 300_000; the walk
	## of b's five finds 200_000, then 100_000 at particle 2, which the
	## equal particle 3 does not replace; the mercury and the water of
	## another key are smaller and are no receivers. The share is
	## min(300_000, 500_000, 948_576) = 300_000.
	## The room. b holding one water particle of 1_000_000 q: the share
	## is min(300_000, 500_000, 48_576) = 48_576.
	## The ceiling. b holding a whole cell's particle, 1_048_576 q: it is
	## not under the ceiling and is no receiver (no change is allowed in
	## this call: nothing passes). One quantum under, 1_048_575 q: it
	## receives 1 q. Both in b (1 and 2): the second receives 1 q after a
	## walk of both.
	## Break: receive without the key test (the mercury's 50_000 q or the
	## other key's 60_000 q is smaller), take the last on a tie (3), the
	## largest, or a particle at the ceiling.
	var giver: Array = [_water([500_000])]
	var keys := _stand(true, giver, [_water([200_000, 100_000, 100_000]), _mercury([50_000]), _water([60_000])], [[5, W_SOLUTE_A, H.ASH]])
	var room := _stand(true, giver, [_water([1_000_000])])
	var full := _stand(true, giver, [_water([FRAC_ONE])])
	var under := _stand(true, giver, [_water([FRAC_ONE - 1])])
	var both := _stand(true, giver, [_water([FRAC_ONE, FRAC_ONE - 1])])
	var plain := {"change": false}
	var got: Array = [
		_delivered(keys, true, 0, 1, 300_000), _delivered(room, true, 0, 0, 300_000), _delivered(full, true, 0, 0, 300_000, plain),
		_delivered(under, true, 0, 0, 300_000, plain), _delivered(both, true, 0, 0, 300_000, plain), LiquidConstants.SHARE_CEIL_Q,
	]
	var expected: Array = [
		[0, 0, 2, 300_000, false, true, [], 6],
		[0, 0, 1, 48_576, false, true, [], 2],
		[0, 0, -1, 0, false, true, [], 2],
		[0, 0, 1, 1, false, true, [], 2],
		[0, 0, 2, 1, false, true, [], 3],
		1_048_576,
	]
	var ok := got == expected
	var msg := "expected the deliveries [whole, giver, receiver, share, change, due, crossers, steps] of 300_000 q beside three particles of the key, one of mercury and one of another key; beside 1_000_000 q; beside a particle at the ceiling, one quantum under it, and both; and SHARE_CEIL_Q %s; got %s" % [
		str(expected), str(got)]
	return H.result("deliver_receiver_is_smallest_of_the_key", ok, msg)


static func _test_crossing_with_change() -> Dictionary:
	## S28's crossing with change: when the other cell holds no receiver
	## of the key, a particle stopped the prefix and rest is at least
	## SIZE_MIN_Q, the stopper crosses whole and gives its amount less
	## rest to the smallest other taking-part particle of its key that
	## stays in its own cell and has the room under the ceiling, the
	## first on a tie. The delivery names the stopper as its giver, the
	## taker as its receiver and rest as its share; the stopper is not
	## among the crossers (the write marks it).
	## A horizontal pair: a holds water of an eighth (index 0), 300_000 q
	## (1), 200_000 q (2), 150_000 q (3) and 150_000 q (4), 100_000 q of
	## mercury (5) and 60_000 q of water that names ash as its first
	## solute (6): another key of water's class; b an eighth of mercury
	## (7). Classes: mercury 0, water 1. Target 231_072 of water out of a:
	## the eighth crosses, the 300_000 q would pass (431_072) and stops
	## the walk after two entries; rest = 100_000. The walk of b's one
	## entry finds no water. The change is 300_000 - 100_000 = 200_000 q;
	## the walk of a's seven: particle 0 crosses and is no taker though
	## it is smaller than those that stay; particle 1 is the stopper;
	## particle 2 has the room (400_000); particle 3 is smaller and has
	## it (350_000); particle 4 is equal and does not replace it; the
	## mercury and the water of another key are smaller still, have the
	## room, and are no takers. The taker is particle 3; ten entries.
	## With change not allowed the same call passes the eighth alone:
	## giver 1, no receiver, three entries.
	## The taker's room. a holding water of 1_000_000 q (0) and 148_577 q
	## (1) beside the eighth of mercury (2). Target 100_000: the change
	## would be 900_000 q and 148_577 + 900_000 = 1_048_577 is past the
	## ceiling: no taker, nothing passes (one entry, one of b, two of a).
	## Target 100_001: the change is 899_999 q, 1_048_576 with the
	## taker's: at the ceiling, it stands.
	## Break: form no change (the remainder never reaches a cell that
	## holds none of the key), take the largest that stays or the last
	## on a tie, a crosser, the stopper itself, another key of the class
	## or another class, or a taker past the ceiling.
	var s := _stand(true, [_water([EIGHTH, 300_000, 200_000, 150_000, 150_000]), _mercury([100_000]), _water([60_000])], [_mercury([EIGHTH])], [
		[6, W_SOLUTE_A, H.ASH],
	])
	var tight := _stand(true, [_water([1_000_000, 148_577])], [_mercury([EIGHTH])])
	var got: Array = [
		_delivered(s, true, 0, 1, 231_072), _delivered(s, true, 0, 1, 231_072, {"change": false}), _delivered(tight, true, 0, 1, 100_000),
		_delivered(tight, true, 0, 1, 100_001),
	]
	var expected: Array = [
		[131_072, 1, 3, 100_000, true, true, [0], 10],
		[131_072, 1, -1, 0, false, true, [0], 3],
		[0, 0, -1, 0, false, true, [], 4],
		[0, 0, 1, 100_001, true, true, [], 4],
	]
	var ok := got == expected
	var msg := "expected the deliveries [whole, giver, receiver, share, change, due, crossers, steps] of 231_072 q of water beside a cell of mercury with change and without, and of 100_000 and 100_001 q from a particle of 1_000_000 q beside one of 148_577 q %s; got %s" % [
		str(expected), str(got)]
	return H.result("deliver_crossing_with_change", ok, msg)


static func _test_change_floor_at_size_min() -> Dictionary:
	## S28: a crossing with change forms only when rest is at least
	## SIZE_MIN_Q = 16_384, so that what arrives across the face is no
	## sliver. A horizontal pair: a holds water of 300_000 q (index 0)
	## and 150_000 q (1), b an eighth of mercury (2); water is class 1.
	## Target 16_383: particle 0 stops the walk, rest 16_383, no receiver
	## in b, and under the floor no walk for a taker: nothing passes (one
	## entry of a, one of b). Target 16_384: the change is 300_000 -
	## 16_384 = 283_616 q and particle 1 has the room (433_616): two more
	## entries.
	## Break: floor at > SIZE_MIN_Q, or at the dead band's 1024 q (the
	## code's `change1`: 16_383 would cross with change).
	var s := _stand(true, [_water([300_000, 150_000])], [_mercury([EIGHTH])])
	var got: Array = [_delivered(s, true, 0, 1, 16_383), _delivered(s, true, 0, 1, 16_384), LiquidConstants.SIZE_MIN_Q]
	var expected: Array = [[0, 0, -1, 0, false, true, [], 2], [0, 0, 1, 16_384, true, true, [], 4], 16_384]
	var ok := got == expected
	var msg := "expected the deliveries [whole, giver, receiver, share, change, due, crossers, steps] at a remainder of 16_383 and of 16_384 q, and SIZE_MIN_Q %s; got %s" % [
		str(expected), str(got)]
	return H.result("deliver_change_floor_at_size_min", ok, msg)


static func _test_no_receiver_and_no_taker_passes_nothing() -> Dictionary:
	## S28: with no receiver in the other cell and no particle to take a
	## crossing's change, nothing passes for the remainder; what crossed
	## whole by the prefix still crosses, and the stopper stays (the flat
	## law makes no move past the optimum).
	## A horizontal pair: a holds water of an eighth (index 0) and
	## 300_000 q (1) and 100_000 q of mercury (2); b an eighth of mercury
	## (3); water is class 1. Target 231_072: the eighth crosses, the
	## 300_000 q stops the walk, rest 100_000; no water in b (one entry);
	## the walk of a's three finds a crosser, the stopper and another
	## key: no taker. The delivery is the eighth alone.
	## A lone particle beside an empty cell: a holds 300_000 q of water
	## (0), b nothing. Target 100_000: it stops the walk; b's list is
	## empty; the walk of a finds the stopper alone. Nothing passes (two
	## entries): S33's lone particle.
	## Break: cross the stopper whole for want of a taker (the code's
	## `near`), or give the remainder to a crosser (`ride`).
	var s := _stand(true, [_water([EIGHTH, 300_000]), _mercury([100_000])], [_mercury([EIGHTH])])
	var lone := _stand(true, [_water([300_000])], [])
	var got: Array = [_delivered(s, true, 0, 1, 231_072), _delivered(lone, true, 0, 0, 100_000)]
	var expected: Array = [[131_072, 1, -1, 0, false, true, [0], 6], [0, 0, -1, 0, false, true, [], 2]]
	var ok := got == expected
	var msg := "expected the deliveries [whole, giver, receiver, share, change, due, crossers, steps] of 231_072 q with no water in the other cell and no taker, and of 100_000 q from a lone particle beside an empty cell %s; got %s" % [
		str(expected), str(got)]
	return H.result("deliver_no_receiver_and_no_taker_passes_nothing", ok, msg)


static func _test_passes_over_an_ordered_particle() -> Dictionary:
	## S29 with S26: while a pair's exchanges are planned (skip_ordered),
	## a particle that already holds an order of the phase, CROSS, GIVE
	## or RECV, is passed over by every walk of a delivery: it neither
	## crosses nor stops the prefix nor gives, receives or takes a
	## change. The other bits (HOLDER, UPPER, EVEN, PAY, SEAT: 8 + 16 +
	## 32 + 64 + 128 = 248) are no order. A single transfer passes over
	## nobody (skip_ordered false).
	## Water, a horizontal pair: a holds four eighths (indices 0 to 3)
	## and 200_000 q (4), b 100_000 q (5) and 120_000 q (6). Orders:
	## particle 0 CROSS, 1 GIVE, 2 RECV, 3 the bits 248, 5 RECV. Target
	## 150_000 out of a.
	##   - skip_ordered: particles 0, 1 and 2 are passed over; particle 3
	##     crosses (131_072); the 200_000 q would pass (331_072) and stops
	##     the walk after five entries; rest 18_928; in b particle 5 is
	##     passed over and particle 6 receives though it is the larger:
	##     seven entries.
	##   - not: particle 0 crosses, particle 1 stops (262_144), b's
	##     smallest, particle 5, receives: four entries.
	## The taker. a holding 300_000 q (0), 150_000 q (1) and 160_000 q
	## (2), b nothing; particle 1 holds GIVE. Target 100_000: the change
	## is 200_000 q; with skip_ordered the taker is particle 2 (360_000),
	## without it the smaller particle 1 (one entry of a, three more).
	## passed itself: an order's bit with the switch, none without it,
	## and the bits that are no order never.
	## Break: pass over a crosser alone (a giver or a receiver of a
	## single transfer would be given a second share, S26's assert), pass
	## over a holder that has no order, or pass over nobody.
	var s := _stand(true, [_water([EIGHTH, EIGHTH, EIGHTH, EIGHTH, 200_000])], [_water([100_000, 120_000])])
	LiqSettleOrders.add(s, 0, CROSS)
	LiqSettleOrders.add(s, 1, GIVE)
	LiqSettleOrders.add(s, 2, RECV)
	LiqSettleOrders.add(s, 3, HOLDER | UPPER | EVEN | PAY | SEAT)
	LiqSettleOrders.add(s, 5, RECV)
	var takers := _stand(true, [_water([300_000, 150_000, 160_000])], [])
	LiqSettleOrders.add(takers, 1, GIVE)
	var skip := {"skip_ordered": true}
	var passed: Array = []
	for i in range(5):
		passed.append([LiqSettleDeliver.passed(s, i, true), LiqSettleDeliver.passed(s, i, false)])
	var got: Array = [
		_delivered(s, true, 0, 0, 150_000, skip), _delivered(s, true, 0, 0, 150_000), _delivered(takers, true, 0, 0, 100_000, skip),
		_delivered(takers, true, 0, 0, 100_000), passed,
	]
	var expected: Array = [
		[131_072, 4, 6, 18_928, false, true, [3], 7],
		[131_072, 1, 5, 18_928, false, true, [0], 4],
		[0, 0, 2, 100_000, true, true, [], 4],
		[0, 0, 1, 100_000, true, true, [], 4],
		[[true, false], [true, false], [true, false], [false, false], [false, false]],
	]
	var ok := got == expected
	var msg := "expected the deliveries [whole, giver, receiver, share, change, due, crossers, steps] of 150_000 q with the ordered particles passed over and not, of 100_000 q with an ordered taker passed over and not, and passed [with the switch, without] of particles holding CROSS, GIVE, RECV, the five other bits and nothing %s; got %s" % [
		str(expected), str(got)]
	return H.result("deliver_passes_over_an_ordered_particle", ok, msg)


static func _test_passes_over_a_particle_moving_against() -> Dictionary:
	## S31's second clause as a delivery reads it (`against`): the walk
	## of the giving cell passes over a particle moving against the way
	## the delivery would take it, at QUIET_SPEED_Q = 16_384 or more on
	## the pair's axis: for a delivery a to b (against -1) a velocity of
	## -16_384 or under; for b to a (against 1) 16_384 or over; 0: none.
	## Such a particle may still receive a share or take a change. A
	## single transfer passes 0.
	## Water, a horizontal pair (the axis x): a holds an eighth at vel_x
	## -16_384 (index 0), an eighth at vel_x -16_383 and vel_y -16_384
	## (1) and 200_000 q at vel_x 16_384 (2); b 100_000 q at vel_x 16_384
	## (3) and 120_000 q at vel_x 16_383 (4).
	##   - a to b, against -1, target 150_000: particle 0 is passed over;
	##     particle 1 is one quantum under the speed on x (its vel_y is
	##     not the pair's axis) and crosses; particle 2 moves with the
	##     delivery and stops the walk (331_072); rest 18_928 goes to b's
	##     smallest, particle 3, whatever its velocity: three entries of
	##     a, two of b.
	##   - a to b, against 0: particle 0 crosses, particle 1 stops: two
	##     entries of a, two of b.
	##   - b to a, against 1, target 110_000: particle 3 is passed over;
	##     particle 4, at 16_383, stops the walk (120_000 would pass);
	##     rest 110_000 goes to a's smallest, the first of its two
	##     eighths, particle 0, though it moves at -16_384: two entries
	##     of b, three of a.
	##   - b to a, against 0: particle 3 crosses, particle 4 stops
	##     (220_000), rest 10_000.
	##   - b to a, against -1 (the way of the other side): nobody in b
	##     moves at -16_384 or under: the row of against 0.
	## The taker. a holding 300_000 q (0) and 150_000 q at vel_x -16_384
	## (1), b nothing; a to b, against -1, target 100_000: particle 0
	## stops the walk and crosses with change, and particle 1 takes the
	## 200_000 q though the giving walk would pass it over.
	## A vertical pair reads vel_y: a holds two eighths, the first at
	## vel_y -16_384 (0, moving up), the second at vel_x -16_384 (1); b
	## five eighths (2 to 6). a to b, against -1, target 131_072:
	## particle 0 is passed over and particle 1 crosses; against 0:
	## particle 0 crosses and particle 1 stops with nothing left to give.
	## moves_against itself, on the horizontal scene's particles 0, 1 and
	## 2 for the ways -1, 0 and 1.
	## Break: pass over a particle moving with the delivery, read the
	## speed with < or > (the edge at 16_383), read the other axis, or
	## pass over a receiver or a taker.
	var s := _stand(true, [_water([EIGHTH, EIGHTH, 200_000])], [_water([100_000, 120_000])], [
		[0, W_VEL_X, -QUIET], [1, W_VEL_X, -QUIET + 1], [1, W_VEL_Y, -QUIET], [2, W_VEL_X, QUIET], [3, W_VEL_X, QUIET], [4, W_VEL_X, QUIET - 1],
	])
	var takers := _stand(true, [_water([300_000, 150_000])], [], [[1, W_VEL_X, -QUIET]])
	var upright := _stand(false, [_water([EIGHTH, EIGHTH])], [_water([EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH])], [
		[0, W_VEL_Y, -QUIET], [1, W_VEL_X, -QUIET],
	])
	var pair := _pair(s, true)
	var moving: Array = []
	for i in range(3):
		moving.append([LiqSettleDeliver.moves_against(s, pair, i, -1), LiqSettleDeliver.moves_against(s, pair, i, 0), LiqSettleDeliver.moves_against(s, pair, i, 1)])
	var got: Array = [
		_delivered(s, true, 0, 0, 150_000, {"against": -1}), _delivered(s, true, 0, 0, 150_000), _delivered(s, true, 1, 0, 110_000, {"against": 1}),
		_delivered(s, true, 1, 0, 110_000), _delivered(s, true, 1, 0, 110_000, {"against": -1}), _delivered(takers, true, 0, 0, 100_000, {"against": -1}),
		_delivered(upright, false, 0, 0, 131_072, {"against": -1}), _delivered(upright, false, 0, 0, 131_072), moving, QUIET,
	]
	var expected: Array = [
		[131_072, 2, 3, 18_928, false, true, [1], 5],
		[131_072, 1, 3, 18_928, false, true, [0], 4],
		[0, 4, 0, 110_000, false, true, [], 5],
		[100_000, 4, 0, 10_000, false, true, [3], 5],
		[100_000, 4, 0, 10_000, false, true, [3], 5],
		[0, 0, 1, 100_000, true, true, [], 3],
		[131_072, -1, -1, 0, false, false, [1], 2],
		[131_072, 1, -1, 0, false, true, [0], 2],
		[[true, false, false], [false, false, false], [false, false, true]],
		16_384,
	]
	var ok := got == expected
	var msg := "expected the deliveries [whole, giver, receiver, share, change, due, crossers, steps] a to b against -1 and 0, b to a against 1, 0 and -1, a change taken by a particle moving against, a vertical pair's against -1 and 0, moves_against [for -1, 0, 1] of the particles at -16_384, -16_383 and 16_384, and QUIET_SPEED_Q %s; got %s" % [
		str(expected), str(got)]
	return H.result("deliver_passes_over_a_particle_moving_against", ok, msg)


static func _test_cap_holds_the_share() -> Dictionary:
	## S28's share "and of S30's cap in a paced delivery" (`cap`): a cap
	## above 0 holds the share to it, a cap of 0 is no cap, and a cap
	## below 0 leaves no share; the remainder of a crossing with change
	## is not capped. Water, a horizontal pair: a holds 300_000 q (index
	## 0), b 100_000 q (1). Target 200_000: particle 0 stops the walk and
	## the share is min(200_000, 300_000, 948_576) = 200_000.
	##   - cap 0: 200_000. cap 80_896 (the cap of mercury through water):
	##     80_896. cap 200_001, above the share: 200_000.
	##   - cap -1: the receiver is named and the share is 0; with a
	##     receiver found no crossing with change forms.
	## With b empty and a holding 300_000 q (0) and 150_000 q (1), target
	## 100_000 under a cap of 80_896 and under a cap of -1: no receiver,
	## the stopper crosses with change and the remainder is the whole
	## 100_000 q in both.
	## Break: ignore the cap, cap the remainder of a crossing with change,
	## or read a negative cap as none.
	var s := _stand(true, [_water([300_000])], [_water([100_000])])
	var alone := _stand(true, [_water([300_000, 150_000])], [])
	var got: Array = []
	for cap: int in [0, 80_896, 200_001, -1]:
		got.append(_delivered(s, true, 0, 0, 200_000, {"cap": cap}))
	for cap: int in [80_896, -1]:
		got.append(_delivered(alone, true, 0, 0, 100_000, {"cap": cap}))
	var expected: Array = [
		[0, 0, 1, 200_000, false, true, [], 2],
		[0, 0, 1, 80_896, false, true, [], 2],
		[0, 0, 1, 200_000, false, true, [], 2],
		[0, 0, 1, 0, false, true, [], 2],
		[0, 0, 1, 100_000, true, true, [], 3],
		[0, 0, 1, 100_000, true, true, [], 3],
	]
	var ok := got == expected
	var msg := "expected the deliveries [whole, giver, receiver, share, change, due, crossers, steps] of 200_000 q under the caps 0, 80_896, 200_001 and -1, and a crossing with change under the caps 80_896 and -1 %s; got %s" % [
		str(expected), str(got)]
	return H.result("deliver_cap_holds_the_share", ok, msg)


static func _test_out_particles_take_no_part() -> Dictionary:
	## S4 in every walk of a delivery: a particle that takes no part (in
	## flight, or gas beside a liquid; LiqSettlePair.takes_part) neither
	## crosses nor stops the prefix, receives no share and takes no
	## change. The stage 3 fields are laid by hand here, as no state
	## forms them, so that one cell holds a particle in flight beside two
	## that are carried: a vertical pair, both cells typed AIR, b's
	## fill_all 900_000 and its majority water. A particle of a is then
	## carried by b when it does not fit it, 900_000 + its amount past
	## 1_048_576, and is in flight when it fits.
	## The prefix and the taker. a holds water of 100_000 q (index 0: it
	## fits, in flight), 300_000 q (1) and 200_000 q (2), both carried; b
	## an eighth of mercury (3), on the floor. Water is class 1. Target
	## 100_000 out of a: particle 0 is passed over though it would cross
	## exactly; the 300_000 q stops the walk after two entries; no water
	## in b; the change is 200_000 q, and of a's three the walk passes
	## over particle 0 (the smallest, with the room) and the stopper:
	## particle 2 takes it (400_000). Six entries.
	## The receiver. a holds water of 100_000 q (0, in flight) and
	## 300_000 q (1, carried); b 250_000 q of water (2). Target 50_000
	## out of b: particle 2 stops the walk; of a's two the smaller is in
	## flight: particle 1 receives min(50_000, 250_000, 748_576) = 50_000.
	## Break: let a particle in flight cross, receive or take a change.
	var s := L.settle_pair(false)
	_lay_rows(s, false, [_water([100_000, 300_000, 200_000])], [_mercury([EIGHTH])], [])
	var up := L.settle_pair(false)
	_lay_rows(up, false, [_water([100_000, 300_000])], [_water([250_000])], [])
	for state: LiquidState in [s, up]:
		LiqCellLists.run(state)
		state.type[_a(state)] = LiquidConstants.TYPE_AIR
		state.type[_b(state, false)] = LiquidConstants.TYPE_AIR
		state.fill_all[_b(state, false)] = 900_000
		state.dominant[_b(state, false)] = H.WATER
	var pair := _pair(s, false)
	var part: Array = []
	for i in range(s.live):
		part.append(pair.takes_part(i))
	var got: Array = [part, _delivered(s, false, 0, 1, 100_000), _delivered(up, false, 1, 0, 50_000)]
	var expected: Array = [[false, true, true, true], [0, 1, 2, 100_000, true, true, [], 6], [0, 2, 1, 50_000, false, true, [], 3]]
	var ok := got == expected
	var msg := "expected [who takes part, the delivery of 100_000 q out of a cell whose smallest particle is in flight, the delivery of 50_000 q into such a cell], each delivery [whole, giver, receiver, share, change, due, crossers, steps] %s; got %s" % [
		str(expected), str(got)]
	return H.result("deliver_out_particles_take_no_part", ok, msg)


static func _write_scene() -> LiquidState:
	## The writes' scene: water, a horizontal pair, a holding 200_000 q
	## (index 0), an eighth (1), 300_000 q (2) and 150_000 q (3), b
	## 100_000 q (4); every particle names ash and sand as its solutes.
	## Particle 0 holds an energy of 50_001 and solute amounts 1001 and
	## 503, particle 2 70_003, 2000 and 7; the others 0.
	var words: Array = []
	for i in range(5):
		words.append([i, W_SOLUTE_A, H.ASH])
		words.append([i, W_SOLUTE_B, H.SAND])
	for row: Array in [[0, 50_001, 1001, 503], [2, 70_003, 2000, 7]]:
		words.append([row[0], W_ENERGY, row[1]])
		words.append([row[0], W_SOLUTE_AMT_A, row[2]])
		words.append([row[0], W_SOLUTE_AMT_B, row[3]])
	return _stand(true, [_water([200_000, EIGHTH, 300_000, 150_000])], [_water([100_000])], words)


static func _delivery(crossers: Array, giver: int, receiver: int, share: int, change: bool) -> LiqSettleDelivery:
	## A delivery laid by hand for the writes: its crossers, giver,
	## receiver, share and whether it is a crossing with change.
	var d := LiqSettleDelivery.new()
	d.crossers = PackedInt32Array(crossers)
	d.giver = giver
	d.receiver = receiver
	d.share = share
	d.change = change
	return d


static func _after(s: LiquidState) -> Array:
	## Of every particle, in index order: [its cell, amount, energy, first
	## solute amount, second].
	var got: Array = []
	for i in range(s.live):
		got.append([s.cell_of_particle(i), s.particle(i, W_AMOUNT), s.particle(i, W_ENERGY), s.particle(i, W_SOLUTE_AMT_A), s.particle(i, W_SOLUTE_AMT_B)])
	return got


static func _test_write_energy_and_solutes_in_proportion() -> Dictionary:
	## S26's order words as the plan writes them, with S14's parts: the
	## crossers are marked CROSS, and a share's giver and receiver are
	## written the amount that passes with E * amount / A of the giver's
	## energy and of each of its two solute amounts, A the giver's amount,
	## floored (LiquidMath.mul_div_u). The share handed to write is the
	## plan's, after the dead band and the pace. The scene is
	## _write_scene's; a is cell 5 and b cell 6.
	## A share: particle 1 crosses, particle 0 (200_000 q) gives 37_856 q
	## to particle 4.
	##   - energy: 50_001 * 37_856 / 200_000 = 1_892_837_856 / 200_000 =
	##     9464 (.19);
	##   - solutes: 1001 * 37_856 / 200_000 = 37_893_856 / 200_000 = 189
	##     (.47); 503 * 37_856 / 200_000 = 19_041_568 / 200_000 = 95 (.21).
	##   The slots: particle 1 [CROSS = 1, 0, 0, 0, 0, 0]; particle 0
	##   [GIVE = 2, 37_856, 9464, 189, 95, 0]; particle 4 [RECV | SEAT =
	##   132, the same four, 0]. Carried out in phase 1 (the fixture's a
	##   is column 1): particle 0 holds 162_144 q, 40_537, 812 and 408;
	##   particle 4 137_856 q, 9464, 189 and 95; particle 1 stands in b.
	## A crossing with change: particle 1 crosses, particle 2 (300_000 q)
	## stops the prefix, the remainder is 100_000 q and the taker
	## particle 3. What passes to the taker is 300_000 - 100_000 =
	## 200_000 q, and the parts are taken on that amount:
	##   - energy: 70_003 * 200_000 / 300_000 = 14_000_600_000 / 300_000
	##     = 46_668 (.67); solutes: 2000 * 2 / 3 = 1333 (.33); 7 * 2 / 3 =
	##     4 (.67).
	##   The slots: particle 2 [CROSS | GIVE = 3, 200_000, 46_668, 1333,
	##   4, 0]; particle 3 [RECV = 4, the same four, 0]. Carried out:
	##   particle 2 stands in b with the remainder, 100_000 q, 23_335, 667
	##   and 3; particle 3 holds 350_000 q, 46_668, 1333 and 4 in a.
	## A share of 0 (dropped by the plan): the crossers alone are marked.
	## The sums of amount, energy and each solute over the five particles
	## stand in all three (881_072 q, 120_004, 3001 and 510).
	## Break: take a change's parts on the remainder (the energy would be
	## 23_334), scale by the receiver's amount, leave a solute part out,
	## or write a share when the plan dropped it.
	var shared := _write_scene()
	LiqSettleDeliver.write(shared, _delivery([1], 0, 4, 37_856, false), 37_856)
	var changed := _write_scene()
	LiqSettleDeliver.write(changed, _delivery([1], 2, 3, 100_000, true), 100_000)
	var dropped := _write_scene()
	LiqSettleDeliver.write(dropped, _delivery([1], 0, 4, 37_856, false), 0)
	var got: Array = []
	for s: LiquidState in [shared, changed, dropped]:
		var slots := _slots(s)
		LiqSettleApply.run(s, 1)
		var after := _after(s)
		var sums: Array = [0, 0, 0, 0]
		for row: Array in after:
			for w in range(4):
				sums[w] += row[w + 1]
		got.append([slots, after, sums])
	var none: Array = [0, 0, 0, 0, 0, 0]
	var cross: Array = [1, 0, 0, 0, 0, 0]
	var sums_expected: Array = [881_072, 120_004, 3001, 510]
	var expected: Array = [
		[
			[[2, 37_856, 9464, 189, 95, 0], cross, none, none, [132, 37_856, 9464, 189, 95, 0]],
			[[5, 162_144, 40_537, 812, 408], [6, 131_072, 0, 0, 0], [5, 300_000, 70_003, 2000, 7], [5, 150_000, 0, 0, 0], [6, 137_856, 9464, 189, 95]],
			sums_expected,
		],
		[
			[none, cross, [3, 200_000, 46_668, 1333, 4, 0], [4, 200_000, 46_668, 1333, 4, 0], none],
			[[5, 200_000, 50_001, 1001, 503], [6, 131_072, 0, 0, 0], [6, 100_000, 23_335, 667, 3], [5, 350_000, 46_668, 1333, 4], [6, 100_000, 0, 0, 0]],
			sums_expected,
		],
		[
			[none, cross, none, none, none],
			[[5, 200_000, 50_001, 1001, 503], [6, 131_072, 0, 0, 0], [5, 300_000, 70_003, 2000, 7], [5, 150_000, 0, 0, 0], [6, 100_000, 0, 0, 0]],
			sums_expected,
		],
	]
	var ok := got == expected
	var msg := "expected, for a share of 37_856 q, a crossing with change of remainder 100_000 q and a dropped share, [the five slots' order words, the particles [cell, amount, energy, solute a, solute b] once carried out, their sums] %s; got %s" % [
		str(expected), str(got)]
	return H.result("write_energy_and_solutes_in_proportion", ok, msg)


static func _test_write_marks_the_share_seated_and_the_change_not() -> Dictionary:
	## S26 and S32 as the plan writes them (ruling R399): a share that
	## crossed the pair's face seats its receiver (RECV | SEAT = 132) and
	## its giver gives (GIVE = 2); the change of a crossing stays in its
	## own cell: its taker receives without SEAT (RECV = 4) and its giver
	## crosses and gives (CROSS | GIVE = 3). A crosser is marked by an or
	## into its op word, so the bits it held stand: particle 1 holding
	## UPPER (16) reads 17. The giver of a change that is a holder of the
	## sink pace (HOLDER | UPPER = 24, its gain 5056 in word 5) reads 27
	## with its gain in place. The scene is _write_scene's.
	## Before it writes anything of a share, write asserts that the giver
	## and the receiver hold none of CROSS, GIVE and RECV
	## (LiqSettleOrders.is_free), and of a change that the amount passed
	## is above 0 and within the taker's room; both are read where they
	## stand, the first before the giver of a change is marked and before
	## the first share is set. The crossers are marked without an assert.
	## Break: seat the taker of a change (its velocity would be scaled
	## for an amount that never crossed), leave a crossed share unseated,
	## store the op word in place of oring it, or write a share over a
	## particle that holds an order.
	var shared := _write_scene()
	LiqSettleOrders.add(shared, 1, UPPER)
	LiqSettleDeliver.write(shared, _delivery([1], 0, 4, 37_856, false), 37_856)
	var changed := _write_scene()
	LiqSettleOrders.add(changed, 1, UPPER)
	LiqSettleOrders.add(changed, 2, HOLDER | UPPER)
	LiqSettleOrders.set_gain(changed, 2, G)
	LiqSettleDeliver.write(changed, _delivery([1], 2, 3, 100_000, true), 100_000)
	var ops: Array = []
	for s: LiquidState in [shared, changed]:
		var row: Array = []
		for i in range(s.live):
			row.append(LiqSettleOrders.op(s, i))
		ops.append(row)
	var body := L.body_of(FileAccess.get_file_as_string(SOURCE), "static func write(")
	var free_at := body.find("assert(LiqSettleOrders.is_free(s, d.giver) and LiqSettleOrders.is_free(s, d.receiver)")
	var mark_at := body.find("LiqSettleOrders.add(s, d.giver, LiqSettleOrders.CROSS)")
	var set_at := body.find("LiqSettleOrders.set_share(")
	var got: Array = [
		ops, LiqSettleOrders.word(changed, 2, LiqSettleOrders.GAIN),
		_lines("static func write(", "\\bassert\\(LiqSettleOrders\\.is_free\\(s, d\\.giver\\) and LiqSettleOrders\\.is_free\\(s, d\\.receiver\\)"),
		_lines("static func write(", "\\bassert\\(passes > 0 and s\\.particle\\(d\\.receiver, LiquidConstants\\.W_AMOUNT\\) \\+ passes <= LiquidConstants\\.SHARE_CEIL_Q"),
		_lines("static func write(", "\\bassert\\("), free_at >= 0 and free_at < mark_at and free_at < set_at,
	]
	var expected: Array = [[[2, 17, 0, 0, 132], [0, 17, 27, 4, 0]], 5056, 1, 1, 3, true]
	var ok := got == expected
	var msg := "expected [the five op words after a share and after a crossing with change, the holder's gain, the lines asserting the giver and the receiver free, the change's bound, the asserts of write (those two and N6's on the giver's words), the first before the giver's mark and the first share] %s; got %s" % [
		str(expected), str(got)]
	return H.result("write_marks_the_share_seated_and_the_change_not", ok, msg)
