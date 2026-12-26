class_name LiqSettleOrders
extends RefCounted
## The order words of the settle stage's flat law, stage 14b (settling
## amendment 3 of 2026-12-26, 5.2's S26; its plan's Task F2, decisions 1
## and 4, ruling R406): the layout of a particle slot's six words in
## LiquidState.settle_orders, the writes a pair's plan makes with the
## predicate of its assert, and the order a pass's threads are walked
## in. Static and without state: the words are the state's.
##
## A phase of the flat law is a plan and an apply (S26). The plan, one
## thread a pair of cells, writes order words of its own two cells'
## particles and nothing else; the apply (LiqSettleApply), one thread a
## particle, reads its own particle words and its own order words,
## writes its own particle words and clears its order. The order words
## are a stage's working memory (LiquidState.STAGE_WORK): live for one
## phase, all zero outside it, no part of the state, the hash or the
## save.
##
## The layout, the device's (decision 1): slot i is the SETTLE_ORDER_WORDS
## = 6 words from i * 6, at these offsets:
##   OP        the op bits, below;
##   AMOUNT    a share's amount (FRAC_ONE), given or received;
##   ENERGY    the share's energy (S14's part);
##   SOLUTE_A  the share's part of the first solute amount;
##   SOLUTE_B  the share's part of the second;
##   GAIN      a holder's gain of the sink pace (S30), POS_ONE quanta.
## The op bits (the spike's OP_* values):
##   CROSS   the particle crosses its pair's face (S9);
##   GIVE    it gives the share its words name;
##   RECV    it receives it;
##   HOLDER  it is a holder of the sink pace in its pair (S30);
##   UPPER   it is a particle of its pair's upper cell;
##   EVEN    its pair's upper row is even;
##   PAY     its credit pays though it does not cross;
##   SEAT    the share it receives crossed the pair's face and seats it
##           (S32), which the change of a crossing does not.
## A particle holds at most one of CROSS, GIVE and RECV in a phase, but
## for the giver of a crossing with change (S28), which crosses and
## gives. is_free is that predicate ("holds none of the three"; the
## plan's `free`, a name GDScript keeps for Object.free): the plan
## asserts it on a share's giver and on its receiver before it writes
## anything of that share, as the spike's _write does (pre-flight ruling
## R399). set_share itself asserts only that the particle holds neither
## GIVE nor RECV, so that the crossing giver's share is taken; add
## asserts nothing: the spike marks a crosser, and the giver of a
## crossing with change, without an assert.
##
## The words are stored through LiquidState.store, which asserts that
## each fits a signed word (B1): an amount is at most FRAC_ONE, a share's
## energy and solute parts are at most the giver's own words, and a gain
## at most SINK_Q. No store here sets the changed flag: the order words
## are no motion state (the apply's stores of particle words set it).
##
## The walk order (order_of; decision 4) is the spike's _order: the
## threads of a pass ascending, reversed, or in a seeded shuffle, the
## switch of the order test (gate H6) and nothing else, kept to the
## spike's permutation and seeds so that a shuffled run can be held to
## the spike's.

const WORDS := LiquidConstants.SETTLE_ORDER_WORDS
const OP := 0
const AMOUNT := 1
const ENERGY := 2
const SOLUTE_A := 3
const SOLUTE_B := 4
const GAIN := 5
const CROSS := 1
const GIVE := 2
const RECV := 4
const HOLDER := 8
const UPPER := 16
const EVEN := 32
const PAY := 64
const SEAT := 128
## The shuffle's generator (the spike's _order): x = (x * SHUFFLE_MUL +
## SHUFFLE_ADD) & SHUFFLE_MASK, a word of 31 bits. x is under 2^31 and
## the multiplier under 2^31, so the product is under 2^62 and one int
## holds it.
const SHUFFLE_MUL := 1_103_515_245
const SHUFFLE_ADD := 12_345
const SHUFFLE_MASK := 0x7fffffff


static func op(s: LiquidState, i: int) -> int:
	## The op bits of slot i.
	return s.settle_orders[i * WORDS + OP]


static func word(s: LiquidState, i: int, w: int) -> int:
	## The order word at offset w (OP to GAIN, asserted) of slot i.
	assert(w >= 0 and w < WORDS, "LiqSettleOrders.word: the offset is not one of a slot's six")
	return s.settle_orders[i * WORDS + w]


static func is_free(s: LiquidState, i: int) -> bool:
	## Whether particle i holds none of the three orders CROSS, GIVE and
	## RECV: the predicate the plan asserts on a share's giver and on its
	## receiver before it writes anything of that share (S26).
	return (op(s, i) & (CROSS | GIVE | RECV)) == 0


static func add(s: LiquidState, i: int, bits: int) -> void:
	## Ors the bits into slot i's op word; nothing is asserted (the
	## header) and no other word is touched.
	s.settle_orders[i * WORDS + OP] |= bits


static func set_share(s: LiquidState, i: int, bits: int, amount: int, energy: int, solute_a: int, solute_b: int) -> void:
	## Writes a share into slot i: the bits (GIVE for the giver; RECV for
	## the receiver, with SEAT when the share crossed the face) ored into
	## the op word, and the share's amount, energy and two solute parts.
	## The particle holds neither GIVE nor RECV yet (asserted): a second
	## share would overwrite the first one's words. Each word is asserted
	## to fit a signed word (LiquidState.store).
	assert((op(s, i) & (GIVE | RECV)) == 0, "LiqSettleOrders.set_share: the particle already gives or receives a share in this phase (S26)")
	var at := i * WORDS
	s.settle_orders[at + OP] |= bits
	LiquidState.store(s.settle_orders, at + AMOUNT, amount)
	LiquidState.store(s.settle_orders, at + ENERGY, energy)
	LiquidState.store(s.settle_orders, at + SOLUTE_A, solute_a)
	LiquidState.store(s.settle_orders, at + SOLUTE_B, solute_b)


static func set_gain(s: LiquidState, i: int, gain: int) -> void:
	## Writes a holder's gain into slot i (S30), asserted to fit a signed
	## word (LiquidState.store); the op word and the share's words are not
	## touched.
	LiquidState.store(s.settle_orders, i * WORDS + GAIN, gain)


static func clear_slot(s: LiquidState, i: int) -> void:
	## Zeroes slot i's six words.
	var at := i * WORDS
	for w in range(WORDS):
		s.settle_orders[at + w] = 0


static func order_of(n: int, reversed: bool, shuffled: bool, seed_value: int) -> PackedInt32Array:
	## The order a pass's n threads run in (the spike's _order): the
	## indices 0 to n - 1 ascending, or descending when reversed; and
	## when shuffled, that order permuted by the seeded generator: with x
	## the seed, for i from n - 1 down to 1, x = (x * SHUFFLE_MUL +
	## SHUFFLE_ADD) & SHUFFLE_MASK and the entries i and x % (i + 1) are
	## exchanged. The order test's alone: no law reads it.
	var order := PackedInt32Array()
	order.resize(n)
	for i in range(n):
		order[i] = (n - 1 - i) if reversed else i
	if shuffled:
		var x := seed_value
		for i in range(n - 1, 0, -1):
			x = (x * SHUFFLE_MUL + SHUFFLE_ADD) & SHUFFLE_MASK
			var j := x % (i + 1)
			var held := order[i]
			order[i] = order[j]
			order[j] = held
	return order
