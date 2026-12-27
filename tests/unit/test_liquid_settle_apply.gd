class_name TestLiquidSettleApply
extends RefCounted
## Unit tests for the order words of the settle stage's flat law and for
## its apply (settling amendment 3 of 2026-12-26, 5.2's S26, 5.8's S32,
## 6.1 and 6.2's N18; its plan's Task F2, decisions 1 and 4, ruling R406):
## LiqSettleOrders, the layout of a particle slot's six order words in
## LiquidState.settle_orders with their writes and the walk order of a
## pass's threads, and LiqSettleApply, one thread a particle that carries
## its own order out on its own words and clears it. The substep reaches
## both through the stage (LiqSettle.run, since the plan's Task F6);
## these tests call them alone. Every expected value is an integer
## derived in its test's comment and compared by equality (exact T1).
##
## The law of the apply, in this order, for a particle whose op word is
## not 0 (the measured code: LiqSettleFlat._apply of spike 7 under LZ,
## `hold` off, `paydue` and `seatshare` on):
##   1. the seat (SEAT and RECV): v on the phase's axis becomes sign(v) *
##      floor(|v| * a / (a + share)), a the amount before the share; a
##      velocity of 0 is left; the carry and the other axis stand;
##   2. the share (GIVE or RECV): the energy, the two solute amounts and
##      the amount, down by the order's words for a giver and up for a
##      receiver;
##   3. the credit (UPPER): a holder's is its stored credit plus the
##      gain, less POS_ONE = 65_536 when it crosses or holds PAY, less
##      the gain as well when it pays, crosses and is on an even row
##      (EVEN); an upper particle that is no holder stores 0; the store
##      is held to -POS_ONE and POS_ONE;
##   4. the crossing (CROSS): with c the particle's cell on the phase's
##      axis, face = ((c + 1) if (c & 1) == (phase & 1) else c) * POS_ONE,
##      the position becomes face + (face - 1 - pos), and the axis'
##      velocity and carry are zeroed.
## Then the slot's six words are cleared. Phases 0 and 1 are horizontal
## (the axis x), 2 and 3 vertical (y): LiqSettle.VERTICAL_FROM = 2.
##
## The fixture: an 8x8 walled state of LiquidTestHelpers (capacity 64 *
## 16 = 1024 slots), water particles laid by hand (_lay); the apply reads
## no cell field, so nothing is formed. The figures the suite leans on:
## X = 3 * 65_536 + 100 = 196_708, a position in cell 3, and O = 2 *
## 65_536 + 500 = 131_572, the other axis' position in cell 2.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const ORDERS_SOURCE := "res://src/liquids/twin/settle_orders.gd"
const APPLY_SOURCE := "res://src/liquids/twin/settle_apply.gd"
const POS_ONE := FixedMath.POS_ONE
const LIQUID := LiquidConstants.KIND_LIQUID
const W_POS_X := LiquidConstants.W_POS_X
const W_POS_Y := LiquidConstants.W_POS_Y
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SOLUTE_AMT_A := LiquidConstants.W_SOLUTE_AMT_A
const W_SOLUTE_B := LiquidConstants.W_SOLUTE_B
const W_SOLUTE_AMT_B := LiquidConstants.W_SOLUTE_AMT_B
const W_CARRY_X := LiquidConstants.W_CARRY_X
const W_CARRY_Y := LiquidConstants.W_CARRY_Y
const W_SINK_CREDIT := LiquidConstants.W_SINK_CREDIT
const CROSS := LiqSettleOrders.CROSS
const GIVE := LiqSettleOrders.GIVE
const RECV := LiqSettleOrders.RECV
const HOLDER := LiqSettleOrders.HOLDER
const UPPER := LiqSettleOrders.UPPER
const EVEN := LiqSettleOrders.EVEN
const PAY := LiqSettleOrders.PAY
const SEAT := LiqSettleOrders.SEAT
## The words of a slot.
const SLOT := LiquidConstants.SETTLE_ORDER_WORDS
## The header's two positions.
const X := 196_708
const O := 131_572
## The mercury-in-water gain of the sink pace, the figure the credit
## tests use (LiqSettleSink's header: 10_112 halved by water's viscosity).
const G := 5056


static func run_tests() -> Array:
	return [
		_test_orders_layout_and_bits(),
		_test_apply_cross_mirrors_by_cell_parity_and_phase(),
		_test_apply_share_moves_amount_energy_and_solutes(),
		_test_apply_seat_scales_the_axis_velocity(),
		_test_apply_change_is_not_seated(),
		_test_apply_credit_holder_gains_pays_and_clamps(),
		_test_apply_steps_in_order(),
		_test_orders_walk_order(),
		_test_apply_clears_its_orders(),
		_test_apply_threads_in_any_order(),
		_test_seat_range_row(),
	]


static func _state() -> LiquidState:
	## The fixture's state: 8x8, walled, the fixture's table, no particle.
	return L.state(8, 8)


static func _lay(s: LiquidState, x_q: int, y_q: int, vx: int, vy: int, amount: int, energy: int, extra: Dictionary = {}) -> int:
	## Appends a water particle (LiquidTestHelpers.add) and stores each
	## word -> value of extra on it (the solute words, the carries, the
	## credit); returns its index.
	var i := L.add(s, x_q, y_q, vx, vy, H.WATER, LIQUID, amount, energy)
	for word: int in extra:
		var value: int = extra[word]
		s.set_particle(i, word, value)
	return i


static func _read(s: LiquidState, i: int, words: Array) -> Array:
	## The given words of particle i, in the order given.
	var got: Array = []
	for word: int in words:
		got.append(s.particle(i, word))
	return got


static func _all(s: LiquidState, i: int) -> Array:
	## The sixteen words of particle i.
	return Array(s.particles.slice(i * LiquidConstants.PARTICLE_WORDS, (i + 1) * LiquidConstants.PARTICLE_WORDS))


static func _slot(s: LiquidState, i: int) -> Array:
	## The six order words of slot i, read from the array itself.
	return Array(s.settle_orders.slice(i * SLOT, (i + 1) * SLOT))


static func _nonzero(s: LiquidState) -> int:
	## The count of order words of the state that are not 0.
	var count := 0
	for word in s.settle_orders:
		if word != 0:
			count += 1
	return count


static func _lines(head: String, pattern: String, source: String) -> int:
	## The number of code lines of the function `head` of the source that
	## match the pattern, read with the static guards' scanner (comments
	## and messages left out).
	var text := FileAccess.get_file_as_string(source)
	return TestStaticGuards.findings(L.body_of(text, head), PackedStringArray([pattern]), head).size()


static func _test_orders_layout_and_bits() -> Dictionary:
	## S26's order words and the plan's decision 1: six words a particle
	## slot, laid as the device lays them, slot i at i * 6: the op bits at
	## 0, a share's amount at 1, its energy at 2, its two solute parts at
	## 3 and 4, the gain at 5; the op bits CROSS 1, GIVE 2, RECV 4, HOLDER
	## 8, UPPER 16, EVEN 32, PAY 64, SEAT 128 (the spike's OP_* values).
	## The constants of amendment 3's 6.1: SETTLE_ROUNDS 4, SETTLE_CLASSES
	## 24, SETTLE_ORDER_WORDS 6; the flag LiqSettle.SHUFFLED 4, a bit of
	## its own beside REVERSED 1 (decision 4; bit 2 was the first law's
	## PLAIN, which left with it in Task F6, and stays unused). The array: the
	## fixture's capacity is 64 * 16 = 1024 slots, so settle_orders holds
	## 6 * 1024 = 6144 words, all 0 in a fresh state, and LiquidState names
	## it as stage work (STAGE_WORK, ruling R406).
	##   - A share written and read back: set_share(3, RECV | SEAT, 25_000,
	##     700, 11, 13) leaves slot 3, words 18 to 23, [132, 25_000, 700,
	##     11, 13, 0] (4 + 128 = 132) and nothing else (5 words not 0);
	##     op reads 132 and word reads each. set_gain(3, 5056) fills word
	##     5 and leaves the op; add(3, UPPER | HOLDER) ors 24 in: 156;
	##     clear_slot(3) leaves the array all 0. The last slot, 1023, is
	##     words 6138 to 6143: a giver's share [2, 1, 2, 3, 4, 0].
	##   - is_free is "holds none of CROSS, GIVE, RECV" (the plan's `free`:
	##     GDScript takes no function of that name, Object.free's): a
	##     clear slot is free, a slot holding the other five bits (8 + 16
	##     + 32 + 64 + 128 = 248) is free, and each of the three bits
	##     makes it not free, alone (ops 1, 2, 4) and beside the five
	##     (249, 250, 252).
	##   - The giver of a crossing with change crosses and gives (S26):
	##     add(CROSS) then set_share(GIVE, ...) is taken, op 3. set_share
	##     asserts that the particle holds neither GIVE nor RECV (one
	##     line, read where it stands: a failed assert cannot be caught)
	##     and add asserts nothing (the spike marks a crosser, and that
	##     giver, without one).
	## Break: move an offset or a bit (the device's layout is this one),
	## write a share into the next slot, let set_gain or add disturb the
	## other words, let is_free pass a particle that crosses, gives or
	## receives or refuse one that is only an upper holder, or drop
	## set_share's assert (a particle given two shares in one phase would
	## apply the second alone).
	var s := _state()
	var layout: Array = [
		[LiqSettleOrders.OP, LiqSettleOrders.AMOUNT, LiqSettleOrders.ENERGY, LiqSettleOrders.SOLUTE_A, LiqSettleOrders.SOLUTE_B, LiqSettleOrders.GAIN],
		[CROSS, GIVE, RECV, HOLDER, UPPER, EVEN, PAY, SEAT],
		[LiquidConstants.SETTLE_ROUNDS, LiquidConstants.SETTLE_CLASSES, LiquidConstants.SETTLE_ORDER_WORDS],
		[LiqSettle.REVERSED, LiqSettle.SHUFFLED],
		[s.capacity, s.settle_orders.size(), _nonzero(s)], Array(LiquidState.STAGE_WORK),
	]
	var layout_expected: Array = [[0, 1, 2, 3, 4, 5], [1, 2, 4, 8, 16, 32, 64, 128], [4, 24, 6], [1, 4], [1024, 6144, 0], ["settle_orders"]]
	var written: Array = []
	LiqSettleOrders.set_share(s, 3, RECV | SEAT, 25_000, 700, 11, 13)
	var read: Array = []
	for w in range(SLOT):
		read.append(LiqSettleOrders.word(s, 3, w))
	written.append([_slot(s, 3), _nonzero(s), LiqSettleOrders.op(s, 3), read])
	LiqSettleOrders.set_gain(s, 3, G)
	written.append(_slot(s, 3))
	LiqSettleOrders.add(s, 3, UPPER | HOLDER)
	written.append([_slot(s, 3), _slot(s, 2), _slot(s, 4)])
	LiqSettleOrders.clear_slot(s, 3)
	written.append(_nonzero(s))
	LiqSettleOrders.set_share(s, 1023, GIVE, 1, 2, 3, 4)
	written.append([Array(s.settle_orders.slice(6138, 6144)), _nonzero(s)])
	LiqSettleOrders.clear_slot(s, 1023)
	var written_expected: Array = [
		[[132, 25_000, 700, 11, 13, 0], 5, 132, [132, 25_000, 700, 11, 13, 0]],
		[132, 25_000, 700, 11, 13, G],
		[[156, 25_000, 700, 11, 13, G], [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0]],
		0,
		[[2, 1, 2, 3, 4, 0], 5],
	]
	var others := HOLDER | UPPER | EVEN | PAY | SEAT
	var frees: Array = [others, LiqSettleOrders.is_free(s, 2)]
	LiqSettleOrders.add(s, 2, others)
	frees.append(LiqSettleOrders.is_free(s, 2))
	var bits: Array[int] = [CROSS, GIVE, RECV]
	for bit in bits:
		LiqSettleOrders.clear_slot(s, 2)
		LiqSettleOrders.add(s, 2, bit)
		var alone: Array = [LiqSettleOrders.op(s, 2), LiqSettleOrders.is_free(s, 2)]
		LiqSettleOrders.add(s, 2, others)
		frees.append([alone, [LiqSettleOrders.op(s, 2), LiqSettleOrders.is_free(s, 2)]])
	var frees_expected: Array = [248, true, true, [[1, false], [249, false]], [[2, false], [250, false]], [[4, false], [252, false]]]
	LiqSettleOrders.clear_slot(s, 2)
	LiqSettleOrders.add(s, 2, CROSS)
	LiqSettleOrders.set_share(s, 2, GIVE, 30_000, 3000, 20, 10)
	var change: Array = [
		_slot(s, 2), LiqSettleOrders.is_free(s, 2),
		_lines("static func set_share(", "\\bassert\\(\\(op\\(s, i\\) & \\(GIVE \\| RECV\\)\\) == 0", ORDERS_SOURCE),
		_lines("static func add(", "\\bassert\\(", ORDERS_SOURCE),
	]
	var change_expected: Array = [[3, 30_000, 3000, 20, 10, 0], false, 1, 0]
	var ok := layout == layout_expected and written == written_expected and frees == frees_expected and change == change_expected
	var msg := "expected [the six offsets, the eight bits, SETTLE_ROUNDS, SETTLE_CLASSES and SETTLE_ORDER_WORDS, REVERSED and SHUFFLED, [the capacity, the order words, those not 0], the stage work list] %s; a share written to slot 3 [[the slot, the words not 0, op, the six words read], the slot with its gain, [the slot with two more bits, slots 2 and 4], the words not 0 once cleared, [the last slot's share, the words not 0]] %s; is_free [the five other bits, a clear slot, a slot of the five, then for CROSS, GIVE and RECV [[op, free] alone, [op, free] beside the five]] %s; a crosser that gives [the slot, free, set_share's asserting line, the asserts of add] %s; got %s, %s, %s, %s" % [
		str(layout_expected), str(written_expected), str(frees_expected), str(change_expected), str(layout), str(written), str(frees), str(change)]
	return H.result("orders_layout_and_bits", ok, msg)


static func _test_apply_cross_mirrors_by_cell_parity_and_phase() -> Dictionary:
	## S26's crossing, step 4 (S9's seat of a crossing): a particle that
	## holds CROSS is mirrored across its pair's face on the phase's axis
	## and its velocity and carry on that axis are zeroed. The thread
	## finds the face from its own cell c and the phase: a phase pairs
	## the cells c and c + 1 with c of the phase's parity, so the face is
	## at c + 1 when (c & 1) == (phase & 1) (the particle is the pair's
	## first cell) and at c when not (it is the second); the position
	## becomes face + (face - 1 - pos), the mirror in whole quanta (the
	## quantum just under the face goes to the face itself).
	##   - X = 196_708 is cell 3 (3 * 65_536 = 196_608, + 100). Phase 1:
	##     (3 & 1) == (1 & 1), the face is 4 * 65_536 = 262_144 and the
	##     position 262_144 + (262_143 - 196_708) = 327_579, cell 4.
	##     Phase 0: the face is 196_608 and the position 196_608 +
	##     (196_607 - 196_708) = 196_507, cell 2. The same on y for the
	##     phases 3 and 2.
	##   - An even cell: 2 * 65_536 + 100 = 131_172 is cell 2. Phase 0:
	##     the face is 3 * 65_536 = 196_608 and the position 196_608 +
	##     (196_607 - 131_172) = 262_043, cell 3. Phase 1: the face is
	##     131_072 and the position 131_072 + (131_071 - 131_172) =
	##     130_971, cell 1.
	##   - The mirror undoes itself: 196_507 (cell 2) in phase 0 goes
	##     back to 196_608 + (196_607 - 196_507) = 196_708.
	## Each particle is laid with the velocity (7000, -9000), the carries
	## (5, -6), 100_000 q, the energy 5000 and a credit of 4321, at O =
	## 131_572 on the other axis. After: the axis' velocity and carry are
	## 0, the other axis' position, velocity and carry as laid, the
	## amount, the energy and the credit (no UPPER) as laid; the order is
	## cleared and the changed flag is set (a position is a motion word).
	## Break: take the face at c + 1 whatever the phase (the pair's
	## second cell would leave its pair), mirror as 2 * face - pos (one
	## quantum past: the face's own quantum would stay in its cell), zero
	## both axes or neither, or keep the carry (S9).
	var cases: Array = [
		[1, X, 327_579], [0, X, 196_507], [3, X, 327_579], [2, X, 196_507],
		[0, 131_172, 262_043], [1, 131_172, 130_971], [0, 196_507, X],
	]
	var words: Array = [W_POS_X, W_POS_Y, W_VEL_X, W_VEL_Y, W_CARRY_X, W_CARRY_Y, W_AMOUNT, W_ENERGY, W_SINK_CREDIT]
	var got: Array = []
	var expected: Array = []
	for row: Array in cases:
		var phase: int = row[0]
		var pos: int = row[1]
		var mirrored: int = row[2]
		var horizontal := phase < LiqSettle.VERTICAL_FROM
		var s := _state()
		var i := _lay(s, pos if horizontal else O, O if horizontal else pos, 7000, -9000, 100_000, 5000,
			{W_CARRY_X: 5, W_CARRY_Y: -6, W_SINK_CREDIT: 4321})
		LiqSettleOrders.add(s, i, CROSS)
		s.changed.fill(0)
		LiqSettleApply.run_particle(s, i, phase)
		got.append([_read(s, i, words), _nonzero(s), s.changed[s.flag]])
		if horizontal:
			expected.append([[mirrored, O, 0, -9000, 0, -6, 100_000, 5000, 4321], 0, 1])
		else:
			expected.append([[O, mirrored, 7000, 0, 5, 0, 100_000, 5000, 4321], 0, 1])
	var ok := got == expected
	var msg := "expected for [phase, position, mirror] %s each [[x, y, vx, vy, carry x, carry y, amount, energy, credit], the order words not 0, the changed flag] %s; got %s" % [
		str(cases), str(expected), str(got)]
	return H.result("apply_cross_mirrors_by_cell_parity_and_phase", ok, msg)


static func _test_apply_share_moves_amount_energy_and_solutes() -> Dictionary:
	## S26's share, step 2 (S14's parts): a giver's energy, two solute
	## amounts and amount fall by its order's words and a receiver's rise
	## by its own, so a share written to both with the same words moves
	## matter and makes or loses none. The order: 40_000 q, the energy
	## 9000, the solute parts 300 and 70.
	##   - The giver, 200_000 q, energy 50_000, solutes 1000 and 500:
	##     160_000, 41_000, 700, 430.
	##   - The receiver, 100_000 q, energy 20_000, solutes 400 and 30:
	##     140_000, 29_000, 700, 100.
	##   - The sums over the two, before and after: 300_000, 70_000, 1400
	##     and 530.
	##   - A giver of its whole amount, 40_000 q with exactly the order's
	##     energy and solutes, ends at 0 in all four: a dead particle,
	##     which holds its slot until the boundary's compaction.
	## The solute ids (ash 3 and sand 2), the positions and the
	## velocities (20_000, -3000; the receiver holds no SEAT) stand; the
	## orders are cleared; the flag is set (an amount is a motion word).
	## Break: add for a giver, move the amount and leave the energy or a
	## solute (the books by substance would drift), move a solute id, or
	## carry the share out twice.
	var s := _state()
	var ids := {W_SOLUTE_A: H.ASH, W_SOLUTE_B: H.SAND}
	var giver_words := {W_SOLUTE_AMT_A: 1000, W_SOLUTE_AMT_B: 500}
	var receiver_words := {W_SOLUTE_AMT_A: 400, W_SOLUTE_AMT_B: 30}
	var whole_words := {W_SOLUTE_AMT_A: 300, W_SOLUTE_AMT_B: 70}
	giver_words.merge(ids)
	receiver_words.merge(ids)
	whole_words.merge(ids)
	var giver := _lay(s, X, O, 20_000, -3000, 200_000, 50_000, giver_words)
	var receiver := _lay(s, X + POS_ONE, O, 20_000, -3000, 100_000, 20_000, receiver_words)
	var whole := _lay(s, X, O + POS_ONE, 20_000, -3000, 40_000, 9000, whole_words)
	LiqSettleOrders.set_share(s, giver, GIVE, 40_000, 9000, 300, 70)
	LiqSettleOrders.set_share(s, receiver, RECV, 40_000, 9000, 300, 70)
	LiqSettleOrders.set_share(s, whole, GIVE, 40_000, 9000, 300, 70)
	var moved: Array = [W_AMOUNT, W_ENERGY, W_SOLUTE_AMT_A, W_SOLUTE_AMT_B]
	var kept: Array = [W_SOLUTE_A, W_SOLUTE_B, W_POS_X, W_POS_Y, W_VEL_X, W_VEL_Y]
	var sums_before: Array = []
	for word: int in moved:
		sums_before.append(s.particle(giver, word) + s.particle(receiver, word))
	s.changed.fill(0)
	for i: int in [giver, receiver, whole]:
		LiqSettleApply.run_particle(s, i, 0)
	var sums_after: Array = []
	for word: int in moved:
		sums_after.append(s.particle(giver, word) + s.particle(receiver, word))
	var got: Array = [
		_read(s, giver, moved), _read(s, receiver, moved), _read(s, whole, moved), sums_before, sums_after,
		_read(s, giver, kept), _read(s, receiver, kept), _nonzero(s), s.changed[s.flag],
	]
	var expected: Array = [
		[160_000, 41_000, 700, 430], [140_000, 29_000, 700, 100], [0, 0, 0, 0], [300_000, 70_000, 1400, 530], [300_000, 70_000, 1400, 530],
		[H.ASH, H.SAND, X, O, 20_000, -3000], [H.ASH, H.SAND, X + POS_ONE, O, 20_000, -3000], 0, 1,
	]
	var ok := got == expected
	var msg := "expected [the giver's [amount, energy, solute a, solute b], the receiver's, a giver of its whole amount's, the two's sums before, after, the giver's [solute ids, position, velocity], the receiver's, the order words not 0, the changed flag] %s; got %s" % [
		str(expected), str(got)]
	return H.result("apply_share_moves_amount_energy_and_solutes", ok, msg)


static func _test_apply_seat_scales_the_axis_velocity() -> Dictionary:
	## S32, the apply's step 1: the receiver of a share that crossed the
	## pair's face (SEAT and RECV) has its velocity on the phase's axis
	## multiplied by its amount before the share over its amount after,
	## the magnitude floored: its own momentum on the axis stands and
	## what the passed amount would have carried is taken. The share is
	## added after (step 2).
	##   - Phase 0 (the axis x): 100_000 q receives 25_000 at vx 20_000:
	##     20_000 * 100_000 / 125_000 = 2_000_000_000 / 125_000 = 16_000
	##     exactly; vx -20_000 gives -16_000.
	##   - A quotient with a remainder, phase 1: 3 q receives 2 at vx 7:
	##     7 * 3 / 5 = 21 / 5 = 4 (remainder 1); vx -7 gives -4, the
	##     magnitude floored, not the floor of -4.2.
	##   - A velocity of 0 stays 0.
	##   - Phases 2 and 3 seat vy: 20_000 gives 16_000 and -7 gives -4,
	##     and vx stands.
	## The other axis' velocity, both carries (3, -4: S9 zeroes a
	## crosser's carry; the seat does not) and the position stand; the
	## amount ends at its sum, 125_000 or 5.
	## Break: scale by the amount after the share is added (16_666),
	## floor a negative velocity away from 0 (-5), seat the other axis or
	## both, zero the carry, or seat by the phase's parity and not its
	## axis.
	var cases: Array = [
		[0, 20_000, 5000, 100_000, 25_000], [0, -20_000, 5000, 100_000, 25_000], [1, 7, -9, 3, 2], [1, -7, -9, 3, 2],
		[0, 0, 5000, 100_000, 25_000], [2, 5000, 20_000, 100_000, 25_000], [3, 5000, -7, 3, 2],
	]
	var words: Array = [W_VEL_X, W_VEL_Y, W_AMOUNT, W_CARRY_X, W_CARRY_Y, W_POS_X, W_POS_Y]
	var got: Array = []
	for row: Array in cases:
		var phase: int = row[0]
		var vx: int = row[1]
		var vy: int = row[2]
		var amount: int = row[3]
		var share: int = row[4]
		var s := _state()
		var i := _lay(s, X, O, vx, vy, amount, 0, {W_CARRY_X: 3, W_CARRY_Y: -4})
		LiqSettleOrders.set_share(s, i, RECV | SEAT, share, 0, 0, 0)
		LiqSettleApply.run_particle(s, i, phase)
		got.append(_read(s, i, words))
	var expected: Array = [
		[16_000, 5000, 125_000, 3, -4, X, O], [-16_000, 5000, 125_000, 3, -4, X, O], [4, -9, 5, 3, -4, X, O], [-4, -9, 5, 3, -4, X, O],
		[0, 5000, 125_000, 3, -4, X, O], [5000, 16_000, 125_000, 3, -4, X, O], [5000, -4, 5, 3, -4, X, O],
	]
	var ok := got == expected
	var msg := "expected for [phase, vx, vy, amount, share] %s each [vx, vy, amount, carry x, carry y, x, y] %s; got %s" % [
		str(cases), str(expected), str(got)]
	return H.result("apply_seat_scales_the_axis_velocity", ok, msg)


static func _test_apply_change_is_not_seated() -> Dictionary:
	## S32's exception: the change of a crossing stays in its own cell
	## (the receiver stands in the giver's cell, S28), so it passes no
	## face and takes no motion out: the plan writes RECV without SEAT,
	## and the apply seats only a particle that holds both.
	##   - RECV alone, 100_000 q receiving 25_000 at (20_000, 20_000), in
	##     phase 0 and in phase 2: the velocity stands on both axes and
	##     the amount is 125_000 (the share was carried out).
	##   - SEAT with GIVE (no plan writes it): a giver is not seated: the
	##     velocity stands, the amount is 75_000.
	##   - SEAT alone, the amount word 25_000 beside it (no plan writes
	##     it): neither a share nor a seat: velocity and amount as laid.
	## Each order is cleared.
	## Break: seat every receiver (a crossing's change would brake its
	## cell), seat on SEAT alone, or seat a giver.
	var cases: Array = [[0, RECV], [2, RECV], [0, GIVE | SEAT], [2, GIVE | SEAT], [0, SEAT], [2, SEAT]]
	var got: Array = []
	for row: Array in cases:
		var phase: int = row[0]
		var bits: int = row[1]
		var s := _state()
		var i := _lay(s, X, O, 20_000, 20_000, 100_000, 0)
		LiqSettleOrders.set_share(s, i, bits, 25_000, 0, 0, 0)
		var op := LiqSettleOrders.op(s, i)
		LiqSettleApply.run_particle(s, i, phase)
		got.append([op, _read(s, i, [W_VEL_X, W_VEL_Y, W_AMOUNT]), _nonzero(s)])
	var expected: Array = [
		[4, [20_000, 20_000, 125_000], 0], [4, [20_000, 20_000, 125_000], 0],
		[130, [20_000, 20_000, 75_000], 0], [130, [20_000, 20_000, 75_000], 0],
		[128, [20_000, 20_000, 100_000], 0], [128, [20_000, 20_000, 100_000], 0],
	]
	var ok := got == expected
	var msg := "expected for [phase, bits] %s each [the op as written, [vx, vy, amount] after, the order words not 0] %s; got %s" % [
		str(cases), str(expected), str(got)]
	return H.result("apply_change_is_not_seated", ok, msg)


static func _test_apply_credit_holder_gains_pays_and_clamps() -> Dictionary:
	## S30's credit as the apply stores it, step 3 (the spike's branch
	## under `paydue`, `hold` off). For a particle that holds UPPER: a
	## holder's credit is its stored credit plus its gain; it pays POS_ONE
	## = 65_536 when it crosses or holds PAY; a paying holder that
	## crosses on an even row pays its gain as well (after a passage in
	## the phase of even rows it is an upper particle again in the phase
	## of odd rows of the same substep and would gain twice); an upper
	## particle that is no holder stores 0; the store is held to -65_536
	## and 65_536. A particle without UPPER keeps its word. The gain is
	## 5056 (mercury through water); the particles stand at y = X (cell
	## 3) and the phase is 3, so a crosser lands at 327_579 (the crossing
	## test's figure).
	##   - a holder that neither crosses nor pays, credit 60_000: 65_056;
	##   - with CROSS: 65_056 - 65_536 = -480;
	##   - with CROSS and EVEN: -480 - 5056 = -5536;
	##   - with PAY and no CROSS: -480;
	##   - with PAY and EVEN and no CROSS: -480 (the gain is paid by a
	##     crossing alone);
	##   - with CROSS and PAY: -480 (it pays once);
	##   - credit 65_000, no payment: 70_056, stored 65_536;
	##   - credit -65_000 with CROSS and EVEN: -65_000 + 5056 - 65_536 -
	##     5056 = -130_536, stored -65_536;
	##   - an upper particle that is no holder, credit 12_345 with a gain
	##     word of 5056 beside it: 0; credit -777: 0; one that crosses
	##     (UPPER and CROSS): 0, and it crosses;
	##   - no UPPER: a crosser with 4321 keeps 4321 (and crosses); HOLDER,
	##     PAY and EVEN without UPPER (no plan writes it) keep 4321.
	## Break: pay without a crossing or an order to pay, pay twice for
	## both, pay the gain on an odd row or without a crossing, store the
	## accrued credit unclamped (the device's word would feed a sum past
	## N9), keep a non-holder's credit (two equal particles would pass on
	## one another's), or reset a particle that is no upper one.
	var hold := UPPER | HOLDER
	var cases: Array = [
		[hold, 60_000, G], [hold | CROSS, 60_000, G], [hold | CROSS | EVEN, 60_000, G], [hold | PAY, 60_000, G],
		[hold | PAY | EVEN, 60_000, G], [hold | CROSS | PAY, 60_000, G], [hold, 65_000, G], [hold | CROSS | EVEN, -65_000, G],
		[UPPER, 12_345, G], [UPPER, -777, 0], [UPPER | CROSS, 12_345, 0], [CROSS, 4321, 0], [HOLDER | PAY | EVEN, 4321, G],
	]
	var got: Array = []
	for row: Array in cases:
		var bits: int = row[0]
		var credit: int = row[1]
		var gain: int = row[2]
		var s := _state()
		var i := _lay(s, O, X, 0, 0, 100_000, 0, {W_SINK_CREDIT: credit})
		LiqSettleOrders.add(s, i, bits)
		LiqSettleOrders.set_gain(s, i, gain)
		LiqSettleApply.run_particle(s, i, 3)
		got.append([s.particle(i, W_SINK_CREDIT), s.particle(i, W_POS_Y), _nonzero(s)])
	var expected: Array = [
		[65_056, X, 0], [-480, 327_579, 0], [-5536, 327_579, 0], [-480, X, 0],
		[-480, X, 0], [-480, 327_579, 0], [65_536, X, 0], [-65_536, 327_579, 0],
		[0, X, 0], [0, X, 0], [0, 327_579, 0], [4321, 327_579, 0], [4321, X, 0],
	]
	var ok := got == expected
	var msg := "expected for [bits, credit, gain] %s each [the credit stored, y, the order words not 0] %s; got %s" % [
		str(cases), str(expected), str(got)]
	return H.result("apply_credit_holder_gains_pays_and_clamps", ok, msg)


static func _test_apply_steps_in_order() -> Dictionary:
	## S26's order of the apply's four steps, on two particles that hold
	## more than one of them, every word pinned after. Both are water
	## (substance 4, kind 0) at (O, X) = (131_572, 196_708), row 3, the
	## upper row of its pair in phase 3, with vx 3000, the solute ids ash
	## 3 and sand 2, the carries (2, 5) and the gain 5056.
	##   - An upper holder that receives a seated share (a receiver never
	##     crosses, S26): 100_000 q, vy 20_000, energy 9000, solutes 40
	##     and 50, credit 60_000; the order RECV | SEAT | UPPER | HOLDER =
	##     4 + 128 + 16 + 8 = 156 with 25_000 q, energy 700, solute parts
	##     11 and 13. The seat reads the amount before the share is
	##     added: vy = 20_000 * 100_000 / 125_000 = 16_000, not 20_000 *
	##     125_000 / 150_000 = 16_666. Then the share: 125_000, 9700, 51,
	##     63. Then the credit: 60_000 + 5056 = 65_056. It does not move
	##     and its carries stand.
	##   - A holder that gives a crossing's change and crosses (S28: the
	##     giver crosses whole and gives its amount less the remainder to
	##     a particle of its own cell): 150_000 q, vy 8000, energy
	##     15_000, solutes 100 and 50, credit 65_000; the order CROSS |
	##     GIVE | UPPER | HOLDER = 1 + 2 + 16 + 8 = 27 with 30_000 q,
	##     energy 3000, solute parts 20 and 10. No seat. The share:
	##     120_000, 12_000, 80, 40. The credit pays for the crossing:
	##     65_000 + 5056 - 65_536 = 4520. The crossing: y = 262_144 +
	##     (262_143 - 196_708) = 327_579, vy 0 and the carry on y 0; vx
	##     and the carry on x stand.
	## Break: add the share before the seat reads the amount (16_666),
	## leave out the credit of a particle that also holds a share, leave
	## out the payment of a giver that crosses, keep the crosser's
	## velocity or its carry on the axis, or drop the share of a particle
	## that crosses.
	var s := _state()
	var common := {W_SOLUTE_A: H.ASH, W_SOLUTE_B: H.SAND, W_CARRY_X: 2, W_CARRY_Y: 5}
	var receiver_words := {W_SOLUTE_AMT_A: 40, W_SOLUTE_AMT_B: 50, W_SINK_CREDIT: 60_000}
	var giver_words := {W_SOLUTE_AMT_A: 100, W_SOLUTE_AMT_B: 50, W_SINK_CREDIT: 65_000}
	receiver_words.merge(common)
	giver_words.merge(common)
	var receiver := _lay(s, O, X, 3000, 20_000, 100_000, 9000, receiver_words)
	var giver := _lay(s, O, X, 3000, 8000, 150_000, 15_000, giver_words)
	LiqSettleOrders.set_share(s, receiver, RECV | SEAT, 25_000, 700, 11, 13)
	LiqSettleOrders.add(s, receiver, UPPER | HOLDER)
	LiqSettleOrders.set_gain(s, receiver, G)
	LiqSettleOrders.add(s, giver, CROSS)
	LiqSettleOrders.set_share(s, giver, GIVE, 30_000, 3000, 20, 10)
	LiqSettleOrders.add(s, giver, UPPER | HOLDER)
	LiqSettleOrders.set_gain(s, giver, G)
	var ops: Array = [_slot(s, receiver), _slot(s, giver)]
	LiqSettleApply.run_particle(s, receiver, 3)
	LiqSettleApply.run_particle(s, giver, 3)
	var got: Array = [ops, _all(s, receiver), _all(s, giver), _nonzero(s)]
	var expected: Array = [
		[[156, 25_000, 700, 11, 13, G], [27, 30_000, 3000, 20, 10, G]],
		[O, X, 3000, 16_000, H.WATER, LIQUID, 125_000, 9700, H.ASH, 51, H.SAND, 63, 2, 5, 65_056, 0],
		[O, 327_579, 3000, 0, H.WATER, LIQUID, 120_000, 12_000, H.ASH, 80, H.SAND, 40, 2, 0, 4520, 0],
		0,
	]
	var ok := got == expected
	var msg := "expected [the two slots as written, the receiver's sixteen words after, the giver's, the order words not 0] %s; got %s" % [
		str(expected), str(got)]
	return H.result("apply_steps_in_order", ok, msg)


static func _test_orders_walk_order() -> Dictionary:
	## The walk order of a pass's n threads (the plan's decision 4;
	## LiqSettleOrders.order_of is the spike's _order): ascending,
	## reversed, or shuffled by the spike's seeded permutation, so that a
	## shuffled run can be held to the spike's. The permutation: start
	## from the ascending order (the reversed one when reversed is
	## given), x = the seed, and for i from n - 1 down to 1: x = (x *
	## 1_103_515_245 + 12_345) & 0x7fffffff, j = x % (i + 1), exchange
	## entries i and j.
	## The expected lists were read once from the spike's _order as code
	## (settle_flat.gd of spike 7, lines 176 to 193) and worked outside
	## Godot for a count of 5 and the seed 104_729, the first step by hand
	## and the three later products by a calculator from the same line:
	##   i = 4: 104_729 * 1_103_515_245 + 12_345 = 115_570_048_105_950 =
	##     53_816 * 2^31 + 1_068_105_182, so x = 1_068_105_182, j = x % 5
	##     = 2;
	##   i = 3: x = 510_585_791, j = x % 4 = 3;
	##   i = 2: x = 365_478_540, j = x % 3 = 0;
	##   i = 1: x = 1_980_345_813, j = x % 2 = 1.
	## On [0, 1, 2, 3, 4]: exchange 4 and 2, [0, 1, 4, 3, 2]; 3 with
	## itself; 2 and 0, [4, 1, 0, 3, 2]; 1 with itself: [4, 1, 0, 3, 2].
	## On [4, 3, 2, 1, 0] (reversed and shuffled): exchange 4 and 2, [4,
	## 3, 0, 1, 2]; 3 with itself; 2 and 0, [0, 3, 4, 1, 2]; 1 with
	## itself: [0, 3, 4, 1, 2]; this one is pinned as the function's
	## value (ruling R406's note): the spike's own runs pass `reversed
	## and not shuffled` and so never ask for it. A count of 0 gives no
	## entry and a count of 1 the one thread, in every mode.
	## The apply's run walks order_of(live, reversed and not shuffled,
	## shuffled, 104_729 + phase), the spike's own call (its run_phase):
	## under SHUFFLED the ascending order is the one shuffled, with or
	## without REVERSED; REVERSED alone walks backward. The walk's order
	## leaves no trace in the state (apply_threads_in_any_order), so the
	## call is read where it stands, with its seed, and so is the assert
	## that run takes no other flag.
	## Break: shuffle from another seed or by another generator (a
	## shuffled run could no longer be held to the spike's), take j from
	## x % i, walk the exchanges upward, or give the reversed order under
	## SHUFFLED with REVERSED.
	var got: Array = [
		Array(LiqSettleOrders.order_of(5, false, false, 104_729)), Array(LiqSettleOrders.order_of(5, true, false, 104_729)),
		Array(LiqSettleOrders.order_of(5, false, true, 104_729)), Array(LiqSettleOrders.order_of(5, true, true, 104_729)),
		Array(LiqSettleOrders.order_of(0, false, true, 104_729)), Array(LiqSettleOrders.order_of(1, false, false, 104_729)),
		Array(LiqSettleOrders.order_of(1, true, true, 104_729)),
		LiqSettleApply.SEED,
		_lines("static func run(", "\\bin LiqSettleOrders\\.order_of\\(s\\.live, reversed and not shuffled, shuffled, SEED \\+ phase\\):", APPLY_SOURCE),
		_lines("static func run(", "\\bassert\\(\\(flags & ~\\(LiqSettle\\.REVERSED \\| LiqSettle\\.SHUFFLED\\)\\) == 0", APPLY_SOURCE),
	]
	var expected: Array = [[0, 1, 2, 3, 4], [4, 3, 2, 1, 0], [4, 1, 0, 3, 2], [0, 3, 4, 1, 2], [], [0], [0], 104_729, 1, 1]
	var ok := got == expected
	var msg := "expected order_of for [5 in order, 5 reversed, 5 shuffled, 5 reversed and shuffled, 0 shuffled, 1 in order, 1 reversed and shuffled] with the seed 104_729, the apply's seed, one line for the run's walk and one for its flags' assert %s; got %s" % [
		str(expected), str(got)]
	return H.result("orders_walk_order", ok, msg)


static func _test_apply_clears_its_orders() -> Dictionary:
	## Decision 1: the apply clears a slot's six words when it has
	## carried them out, so the array is all 0 outside a phase; run walks
	## every slot under live and no other. Four particles of 100_000 q:
	##   - slot 0: a seated share, [132, 25_000, 700, 11, 13, 0], 5 words;
	##   - slot 1: an upper holder with its gain, [24, 0, 0, 0, 0, 5056],
	##     2 words;
	##   - slot 2: no op, and two stale words laid into the array by hand
	##     (the amount word 77, the gain word 88): nothing is carried out
	##     and the slot is cleared all the same;
	##   - slot 3: a crosser, [1, 0, 0, 0, 0, 0], 1 word;
	##   - slot 5, past live (4) and under the capacity: two words laid
	##     by hand (1 and 9): run does not walk it (a slot past live holds
	##     no particle), and they stay.
	## 12 words are not 0 before the run; after run(s, 0) slots 0 to 3
	## read 0 and the 2 words of slot 5 are all that is left. The orders
	## were carried out, not dropped: particle 0 holds 125_000, particle
	## 1's credit is 5056, particle 2 is as laid, particle 3 crossed from
	## X to 196_507.
	## Break: clear the op word alone (a stale gain or amount would stay
	## for a later phase's holder or receiver), return at an op of 0
	## before the clearing, clear before the words are read, or walk the
	## capacity (a slot past live has no particle words).
	var s := _state()
	for _k in range(4):
		_lay(s, X, O, 0, 0, 100_000, 0)
	LiqSettleOrders.set_share(s, 0, RECV | SEAT, 25_000, 700, 11, 13)
	LiqSettleOrders.add(s, 1, UPPER | HOLDER)
	LiqSettleOrders.set_gain(s, 1, G)
	s.settle_orders[2 * SLOT + LiqSettleOrders.AMOUNT] = 77
	s.settle_orders[2 * SLOT + LiqSettleOrders.GAIN] = 88
	LiqSettleOrders.add(s, 3, CROSS)
	s.settle_orders[5 * SLOT + LiqSettleOrders.OP] = 1
	s.settle_orders[5 * SLOT + LiqSettleOrders.AMOUNT] = 9
	var before: Array = [_slot(s, 0), _slot(s, 1), _slot(s, 2), _slot(s, 3), _slot(s, 5), _nonzero(s)]
	LiqSettleApply.run(s, 0)
	var after: Array = [
		_slot(s, 0), _slot(s, 1), _slot(s, 2), _slot(s, 3), _slot(s, 5), _nonzero(s),
		s.particle(0, W_AMOUNT), s.particle(1, W_SINK_CREDIT), _read(s, 2, [W_AMOUNT, W_POS_X, W_SINK_CREDIT]), s.particle(3, W_POS_X),
	]
	var clear: Array = [0, 0, 0, 0, 0, 0]
	var before_expected: Array = [[132, 25_000, 700, 11, 13, 0], [24, 0, 0, 0, 0, G], [0, 77, 0, 0, 0, 88], [1, 0, 0, 0, 0, 0], [1, 9, 0, 0, 0, 0], 12]
	var after_expected: Array = [clear, clear, clear, clear, [1, 9, 0, 0, 0, 0], 2, 125_000, G, [100_000, X, 0], 196_507]
	var ok := before == before_expected and after == after_expected
	var msg := "expected [slots 0, 1, 2, 3 and 5, the order words not 0] before %s and after the run [the same, particle 0's amount, particle 1's credit, particle 2's [amount, x, credit], particle 3's x] %s; got %s, %s" % [
		str(before_expected), str(after_expected), str(before), str(after)]
	return H.result("apply_clears_its_orders", ok, msg)


static func _dozen() -> LiquidState:
	## The state of apply_threads_in_any_order: twelve particles with
	## their orders written, particle k at x = (1 + k % 6) * 65_536 + 100
	## and y = (1 + k / 6) * 65_536 + 500, each 100_000 q at vx 20_000,
	## vy 3000, energy 5000, solutes 40 and 50, carry on x 5, credit
	## 60_000; the order by k % 4: 0 a crosser; 1 a giver of 10_000 q,
	## energy 500, solute parts 4 and 5; 2 a seated receiver of 25_000
	## q, energy 700, solute parts 11 and 13; 3 an upper holder with the
	## gain 5056.
	var s := _state()
	for k in range(12):
		var i := _lay(s, (1 + k % 6) * POS_ONE + 100, (1 + k / 6) * POS_ONE + 500, 20_000, 3000, 100_000, 5000,
			{W_SOLUTE_AMT_A: 40, W_SOLUTE_AMT_B: 50, W_CARRY_X: 5, W_SINK_CREDIT: 60_000})
		match k % 4:
			0:
				LiqSettleOrders.add(s, i, CROSS)
			1:
				LiqSettleOrders.set_share(s, i, GIVE, 10_000, 500, 4, 5)
			2:
				LiqSettleOrders.set_share(s, i, RECV | SEAT, 25_000, 700, 11, 13)
			3:
				LiqSettleOrders.add(s, i, UPPER | HOLDER)
				LiqSettleOrders.set_gain(s, i, G)
	return s


static func _test_apply_threads_in_any_order() -> Dictionary:
	## S26: a particle's thread reads and writes its own words only, so
	## the apply's result does not depend on the order of its threads
	## (the gate H6's half for the apply). The dozen of _dozen run in
	## phase 1 four times from the same start: in order, under REVERSED,
	## under SHUFFLED and under both. The four leave one particle buffer,
	## word for word, and it is the one the law gives, per particle [x,
	## vx, carry x, amount, energy, solute a, solute b, credit] (vy, y
	## and the rest as laid):
	##   - the crossers 0, 4 and 8, in the odd cells 1, 5 and 3 (x =
	##     65_636, 327_780, 196_708): phase 1 puts the face at c + 1, so
	##     x = (c + 1) * 65_536 + ((c + 1) * 65_536 - 1 - c * 65_536 -
	##     100) = (c + 2) * 65_536 - 101: 196_507, 458_651, 327_579; vx 0
	##     and the carry 0;
	##   - the givers 1, 5 and 9: 90_000 q, energy 4500, solutes 36 and
	##     45;
	##   - the seated receivers 2, 6 and 10: vx 20_000 * 100_000 /
	##     125_000 = 16_000, then 125_000 q, energy 5700, solutes 51 and
	##     63;
	##   - the holders 3, 7 and 11: credit 60_000 + 5056 = 65_056.
	## The start holds 39 order words that are not 0 (a crosser 1, a giver
	## and a receiver 5 each, a holder 2: 3 * 13); every run leaves the
	## order words all 0 and sets the changed flag.
	## Break: read another particle's words in a thread, keep a word
	## across threads, or let a flag change what a thread does.
	var flags: Array[int] = [0, LiqSettle.REVERSED, LiqSettle.SHUFFLED, LiqSettle.REVERSED | LiqSettle.SHUFFLED]
	var words: Array = [W_POS_X, W_VEL_X, W_CARRY_X, W_AMOUNT, W_ENERGY, W_SOLUTE_AMT_A, W_SOLUTE_AMT_B, W_SINK_CREDIT]
	var buffers: Array = []
	var rows: Array = []
	var left: Array = []
	for flag in flags:
		var s := _dozen()
		s.changed.fill(0)
		LiqSettleApply.run(s, 1, flag)
		buffers.append(s.particles.duplicate())
		left.append([_nonzero(s), s.changed[s.flag]])
		if flag == 0:
			for i in range(s.live):
				rows.append(_read(s, i, words) + [s.particle(i, W_VEL_Y), s.particle(i, W_POS_Y)])
	var alike: bool = buffers.size() == 4 and buffers[1] == buffers[0] and buffers[2] == buffers[0] and buffers[3] == buffers[0]
	var start := _dozen()
	var written := _nonzero(start)
	var rows_expected: Array = [
		[196_507, 0, 0, 100_000, 5000, 40, 50, 60_000, 3000, 66_036],
		[131_172, 20_000, 5, 90_000, 4500, 36, 45, 60_000, 3000, 66_036],
		[196_708, 16_000, 5, 125_000, 5700, 51, 63, 60_000, 3000, 66_036],
		[262_244, 20_000, 5, 100_000, 5000, 40, 50, 65_056, 3000, 66_036],
		[458_651, 0, 0, 100_000, 5000, 40, 50, 60_000, 3000, 66_036],
		[393_316, 20_000, 5, 90_000, 4500, 36, 45, 60_000, 3000, 66_036],
		[65_636, 16_000, 5, 125_000, 5700, 51, 63, 60_000, 3000, 131_572],
		[131_172, 20_000, 5, 100_000, 5000, 40, 50, 65_056, 3000, 131_572],
		[327_579, 0, 0, 100_000, 5000, 40, 50, 60_000, 3000, 131_572],
		[262_244, 20_000, 5, 90_000, 4500, 36, 45, 60_000, 3000, 131_572],
		[327_780, 16_000, 5, 125_000, 5700, 51, 63, 60_000, 3000, 131_572],
		[393_316, 20_000, 5, 100_000, 5000, 40, 50, 65_056, 3000, 131_572],
	]
	var left_expected: Array = [[0, 1], [0, 1], [0, 1], [0, 1]]
	var ok := alike and rows == rows_expected and left == left_expected and written == 39
	var msg := "expected one particle buffer from the four runs (in order, reversed, shuffled, both), its rows [x, vx, carry x, amount, energy, solute a, solute b, credit, vy, y] %s, [the order words not 0, the changed flag] after each %s, and 39 order words written at the start; got alike %s, rows %s, %s, %d written" % [
		str(rows_expected), str(left_expected), str(alike), str(rows), str(left), written]
	return H.result("apply_threads_in_any_order", ok, msg)


static func _test_seat_range_row() -> Dictionary:
	## The range row of N18 (amendment 3, 6.2; exact T3): the seat's |v| *
	## a is a velocity word's magnitude, under 2^31, by an amount of at
	## most 2^20: one product in two words, divided by the amount after,
	## a positive word of at most SHARE_CEIL_Q = 1_048_576; the quotient
	## is at most |v|. The predicate is LiqSettleApply.seat_fits(amount
	## before, share): the amount before is 0 or more, the share above 0
	## and their sum at most SHARE_CEIL_Q, asserted where the quotient is
	## formed (one line), and the quotient is LiquidMath.mul_div_u's (one
	## line: the product as two words, the division of 64 bits by 32).
	##   - At the edge, |v| = 2^31 - 1 = 2_147_483_647 and the amounts at
	##     the ceiling, 1_048_575 before and a share of 1: the product is
	##     (2^31 - 1) * (2^20 - 1) = 2^51 - 2^31 - 2^20 + 1, in two words
	##     hi 2^19 - 1 = 524_287 and lo 2^32 - 2^31 - 2^20 + 1 =
	##     2_146_435_073 (LiquidMath.mul64's split); over 2^20 it is 2^31
	##     - 2^11 - 1 + 2^-20, floored 2_147_481_599, under |v|. The
	##     negative word -2_147_483_647 gives -2_147_481_599.
	##   - The other end of the amounts, 1 q before and a share of
	##     1_048_575: 2_147_483_647 / 1_048_576 = 2047 (2047 * 2^20 =
	##     2_146_435_072, 1_048_575 short).
	##   - seat_fits: (1_048_575, 1), (1, 1_048_575) and (0, 1) fit;
	##     (1_048_575, 2), one past the ceiling, (5, 0), no share, and
	##     (-1, 5) do not.
	## Break: form the product in one word (the device's 32 bits keep the
	## low word alone, and 2_146_435_073 / 1_048_576 = 2047, not
	## 2_147_481_599), divide by the amount before, let the predicate
	## take a sum past the ceiling or a share of 0 (a divisor that may be
	## 0), or drop its assert.
	var top := 2_147_483_647
	var ceil_q := LiquidConstants.SHARE_CEIL_Q
	var cases: Array = [[top, ceil_q - 1, 1], [-top, ceil_q - 1, 1], [top, 1, ceil_q - 1], [-top, 1, ceil_q - 1]]
	var seated: Array = []
	for row: Array in cases:
		var v: int = row[0]
		var amount: int = row[1]
		var share: int = row[2]
		var s := _state()
		var i := _lay(s, X, O, v, 0, amount, 0)
		LiqSettleOrders.set_share(s, i, RECV | SEAT, share, 0, 0, 0)
		LiqSettleApply.run_particle(s, i, 0)
		seated.append([s.particle(i, W_VEL_X), s.particle(i, W_AMOUNT)])
	var seated_expected: Array = [[2_147_481_599, ceil_q], [-2_147_481_599, ceil_q], [2047, ceil_q], [-2047, ceil_q]]
	var product: Array = [ceil_q, Array(LiquidMath.mul64(top, ceil_q - 1)), LiquidMath.mul_div_u(top, ceil_q - 1, ceil_q)]
	var product_expected: Array = [1_048_576, [524_287, 2_146_435_073], 2_147_481_599]
	var fits: Array = [
		LiqSettleApply.seat_fits(ceil_q - 1, 1), LiqSettleApply.seat_fits(1, ceil_q - 1), LiqSettleApply.seat_fits(0, 1),
		LiqSettleApply.seat_fits(ceil_q - 1, 2), LiqSettleApply.seat_fits(5, 0), LiqSettleApply.seat_fits(-1, 5),
	]
	var fits_expected: Array = [true, true, true, false, false, false]
	var asserting: Array = [
		_lines("static func run_particle(", "\\bassert\\(seat_fits\\(a_was, share\\)", APPLY_SOURCE),
		_lines("static func run_particle(", "\\bvar slowed := LiquidMath\\.mul_div_u\\(absi\\(v_was\\), a_was, a_was \\+ share\\)", APPLY_SOURCE),
	]
	var asserting_expected: Array = [1, 1]
	var ok := seated == seated_expected and product == product_expected and fits == fits_expected and asserting == asserting_expected
	var msg := "expected for [v, amount, share] %s each [vx, amount] after %s; [SHARE_CEIL_Q, the edge's product as [hi, lo], its quotient by the ceiling] %s; seat_fits of [(1_048_575, 1), (1, 1_048_575), (0, 1), (1_048_575, 2), (5, 0), (-1, 5)] %s; one line each for [the predicate's assert, the quotient by mul_div_u] %s; got %s, %s, %s, %s" % [
		str(cases), str(seated_expected), str(product_expected), str(fits_expected), str(asserting_expected),
		str(seated), str(product), str(fits), str(asserting)]
	return H.result("seat_range_row", ok, msg)
