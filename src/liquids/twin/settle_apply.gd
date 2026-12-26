class_name LiqSettleApply
extends RefCounted
## The apply of the settle stage's flat law, stage 14b (settling
## amendment 3 of 2026-12-26, 5.2's S26, 5.6's S30 as the apply stores
## it, 5.8's S32, 6.2's N18; its plan's Task F2): one thread a particle.
## It reads its own particle words and its own order words
## (LiqSettleOrders), writes its own particle words through
## LiquidState.set_particle, so a changed motion word sets the changed
## flag and exact P5 stands, and clears its order. It has no loop and
## reads no cell field. Static and without state. It stands alone for
## now: its law tests call it and no substep does (the plan's Task F6
## wires the flat law in).
##
## The law is the measured code: LiqSettleFlat._apply of spike 7
## (tests/perf/liquids/settling_spikes/spike-7/spike-4.diff) under the
## candidate's switches (`hold` off, `paydue` and `seatshare` on), step
## for step. What a particle with an order does, in this order:
##   1. The seat (SEAT and RECV; S32). The receiver of a share that
##      crossed the pair's face has its velocity on the phase's axis
##      multiplied by its amount before the share over its amount after,
##      the magnitude floored: v becomes sign(v) * floor(|v| * a / (a +
##      share)). Its own momentum on the axis stands; what the passed
##      amount would have carried is taken, as S9 takes it from a
##      particle that crosses. A velocity of 0 is left; the carry and
##      the other axis are not touched. The change of a crossing stays
##      in its cell and is written without SEAT.
##   2. The share (GIVE or RECV; S14's parts): the energy, the two
##      solute amounts and the amount move by the order's words, down
##      for a giver and up for a receiver.
##   3. The credit (UPPER; S30). A holder's credit is its stored credit
##      plus its gain; it pays POS_ONE when it crosses or holds PAY; a
##      paying holder that crosses on an even upper row (EVEN) pays its
##      gain as well (after a passage in the phase of even rows it is an
##      upper particle again in the phase of odd rows of the same
##      substep and would gain twice). An upper particle that is no
##      holder stores 0. What is stored is held to -POS_ONE and POS_ONE.
##      A particle without UPPER keeps its word.
##   4. The crossing (CROSS; S9). With c the particle's cell on the
##      phase's axis, the pair's face is at c + 1 when c and the phase
##      have the same parity (the particle stands in the pair's first
##      cell) and at c when not: face = ((c + 1) if (c & 1) == (phase &
##      1) else c) * POS_ONE. The position becomes face + (face - 1 -
##      pos), its mirror in whole quanta, and the axis' velocity and
##      carry are zeroed.
## Then the slot's six order words are cleared, whatever they held, so
## that the array is all zero outside a phase (decision 1). The steps'
## order matters where a particle holds more than one: the seat reads
## the amount before the share is added, and the giver of a crossing
## with change gives, pays and then crosses.
##
## The phase's axis is x in the phases 0 and 1 and y in 2 and 3
## (LiqSettle.VERTICAL_FROM).
##
## Bounds. N18, the seat: |v| is a velocity word's magnitude and the
## amount before at most FRAC_ONE = 2^20, one product in two words,
## divided by the amount after, a positive word at most SHARE_CEIL_Q; the
## quotient is at most |v|. LiquidMath.mul_div_u forms the product as two
## words and the quotient by the 64-by-32 division, and seat_fits, N18's
## predicate, is asserted where the quotient is formed. N9, the credit:
## a stored credit is -POS_ONE to POS_ONE, asserted where it is read
## (LiquidState.credit_in_range; the twin's 64 bits would hide what the
## device's word wraps) and by set_particle where it is stored; the
## gain is the plan's, at most SINK_Q (LiqSettleSink.gain), so a credit
## as accrued, a stored credit and one gain less at most one payment of
## POS_ONE and that gain, is a word well inside its range before it is
## held to the stored range. The share's sums are held by set_particle's
## asserts: an amount 0 to FRAC_ONE, every word a signed word.
##
## The walk (run): every slot under the state's live count, in order, or
## in the order the flags name (LiqSettle.REVERSED, LiqSettle.SHUFFLED;
## the plan's decision 4), by the spike's own call: order_of(live,
## reversed and not shuffled, shuffled, SEED + phase), so that under
## SHUFFLED the ascending order is the one shuffled, with or without
## REVERSED. The threads share no word, so every order leaves the same
## state (S26; the gate H6).

const POS_ONE := FixedMath.POS_ONE
## The seed of the particles' walk in phase 0 (the spike's; a phase
## adds its number).
const SEED := 104_729


static func seat_fits(amount_was: int, share: int) -> bool:
	## The guard of the seat's quotient (N18): the amount before is 0 or
	## more, the share above 0 and their sum, the amount after and the
	## divisor, at most SHARE_CEIL_Q; the quotient is then at most |v|.
	return amount_was >= 0 and share > 0 and amount_was + share <= LiquidConstants.SHARE_CEIL_Q


static func run_particle(s: LiquidState, i: int, phase: int) -> void:
	## One particle's thread in the given phase (0 to 3, asserted): the
	## order of slot i carried out on particle i's own words in the
	## header's four steps, and the slot cleared. A slot whose op word is
	## 0 holds no order: nothing is carried out and it is cleared.
	assert(phase >= 0 and phase < LiqSettle.PHASES, "LiqSettleApply.run_particle: the phase is not 0 to 3")
	var op := LiqSettleOrders.op(s, i)
	var horizontal := phase < LiqSettle.VERTICAL_FROM
	var axis_word := LiquidConstants.W_VEL_X if horizontal else LiquidConstants.W_VEL_Y
	if (op & LiqSettleOrders.SEAT) != 0 and (op & LiqSettleOrders.RECV) != 0:
		var v_was := s.particle(i, axis_word)
		if v_was != 0:
			var a_was := s.particle(i, LiquidConstants.W_AMOUNT)
			var share := LiqSettleOrders.word(s, i, LiqSettleOrders.AMOUNT)
			assert(seat_fits(a_was, share), "LiqSettleApply.run_particle: a seated share is not 1 to the receiver's room (N18)")
			var slowed := LiquidMath.mul_div_u(absi(v_was), a_was, a_was + share)
			s.set_particle(i, axis_word, slowed if v_was > 0 else -slowed)
	if (op & (LiqSettleOrders.GIVE | LiqSettleOrders.RECV)) != 0:
		var way := -1 if (op & LiqSettleOrders.GIVE) != 0 else 1
		s.set_particle(i, LiquidConstants.W_ENERGY,
			s.particle(i, LiquidConstants.W_ENERGY) + way * LiqSettleOrders.word(s, i, LiqSettleOrders.ENERGY))
		s.set_particle(i, LiquidConstants.W_SOLUTE_AMT_A,
			s.particle(i, LiquidConstants.W_SOLUTE_AMT_A) + way * LiqSettleOrders.word(s, i, LiqSettleOrders.SOLUTE_A))
		s.set_particle(i, LiquidConstants.W_SOLUTE_AMT_B,
			s.particle(i, LiquidConstants.W_SOLUTE_AMT_B) + way * LiqSettleOrders.word(s, i, LiqSettleOrders.SOLUTE_B))
		s.set_particle(i, LiquidConstants.W_AMOUNT,
			s.particle(i, LiquidConstants.W_AMOUNT) + way * LiqSettleOrders.word(s, i, LiqSettleOrders.AMOUNT))
	if (op & LiqSettleOrders.UPPER) != 0:
		var credit := 0
		if (op & LiqSettleOrders.HOLDER) != 0:
			var stored := s.particle(i, LiquidConstants.W_SINK_CREDIT)
			assert(LiquidState.credit_in_range(stored), "LiqSettleApply.run_particle: a stored sink credit is outside -POS_ONE to POS_ONE (N9)")
			var gain := LiqSettleOrders.word(s, i, LiqSettleOrders.GAIN)
			credit = stored + gain
			if (op & LiqSettleOrders.CROSS) != 0 or (op & LiqSettleOrders.PAY) != 0:
				credit -= POS_ONE
				if (op & LiqSettleOrders.EVEN) != 0 and (op & LiqSettleOrders.CROSS) != 0:
					credit -= gain
		s.set_particle(i, LiquidConstants.W_SINK_CREDIT, clampi(credit, -POS_ONE, POS_ONE))
	if (op & LiqSettleOrders.CROSS) != 0:
		var pos_word := LiquidConstants.W_POS_X if horizontal else LiquidConstants.W_POS_Y
		var pos := s.particle(i, pos_word)
		var c := pos >> FixedMath.POS_SHIFT
		var face := ((c + 1) if (c & 1) == (phase & 1) else c) * POS_ONE
		s.set_particle(i, pos_word, face + (face - 1 - pos))
		s.set_particle(i, axis_word, 0)
		s.set_particle(i, LiquidConstants.W_CARRY_X if horizontal else LiquidConstants.W_CARRY_Y, 0)
	LiqSettleOrders.clear_slot(s, i)


static func run(s: LiquidState, phase: int, flags: int = 0) -> void:
	## The apply of one phase: every slot under s.live, each by its own
	## thread (run_particle), in the order the flags name: ascending,
	## descending under LiqSettle.REVERSED, and under LiqSettle.SHUFFLED
	## the ascending order shuffled by the seed SEED + phase, with or
	## without REVERSED (the spike's call). No other flag is taken
	## (asserted).
	assert((flags & ~(LiqSettle.REVERSED | LiqSettle.SHUFFLED)) == 0, "LiqSettleApply.run: a flag that is neither REVERSED nor SHUFFLED")
	var reversed := (flags & LiqSettle.REVERSED) != 0
	var shuffled := (flags & LiqSettle.SHUFFLED) != 0
	for i in LiqSettleOrders.order_of(s.live, reversed and not shuffled, shuffled, SEED + phase):
		run_particle(s, i, phase)
