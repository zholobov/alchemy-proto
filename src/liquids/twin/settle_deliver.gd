class_name LiqSettleDeliver
extends RefCounted
## A delivery of the settle stage's flat law, stage 14b (settling
## amendment 3 of 2026-12-26, 5.4's S28, with what 5.2's S26, 5.5's S29,
## 5.6's S30 and 5.7's S31 ask of one; its plan's Task F3, decision 2,
## ruling R399): one side of a transfer, at most `target` of one class
## out of one cell of a pair into the other, planned (plan) and written
## as order words (write). Static and without state: what the spike kept
## in statics (the crossers, the walk's switches, the pair's axis) is a
## field of the delivery or a parameter. It stands alone for now: a
## pair's plan (LiqSettlePlan) calls it and no substep does.
##
## The law is the measured code: LiqSettleFlat._deliver, _write, _passed
## and _moving_against of spike 7 (tests/perf/liquids/settling_spikes/
## spike-7/spike-4.diff) under the candidate's switches. The branches of
## the switches the candidate leaves off (`biggiver`, `greedy`, `small`,
## `loudlow`, `loudpart`, `changeroom`, `change1`, `nodead`, `ride`,
## `near` with its `limit` and `relief`) are not built.
##
## plan, in the spike's order:
##   1. The prefix walk, over the giving cell's list (src) in S3's
##      order. A particle is passed over when it takes no part (S4:
##      LiqSettlePair.takes_part), is not of class k, holds an order of
##      the phase while skip_ordered is set (passed; S29), or moves
##      against the delivery's way (moves_against; S31; the delivery
##      counts those in way_skips, for the tally). Of the others,
##      one that may cross whole crosses while the amounts crossed
##      before it, plus its own, come to no more than target; the first
##      that would pass target is the stopper, and the walk ends there.
##      Who may cross whole: every particle, but in a paced side
##      (due_only; S30) only a holder that is due, its stored sink
##      credit plus the pair's gain at POS_ONE or more, and with
##      no_whole (S30: the lighter class's side without a passage) none.
##      The giver is the first particle walked that does not cross; a
##      due holder that stops the prefix of a paced side is the giver in
##      its place (the code's `paydue`). Unrestricted, the first that
##      does not cross is the stopper, so the giver is the stopper.
##   2. The share. With rest = target less what crossed whole, above 0,
##      and a giver: one walk of the other cell's list (dst) for the
##      smallest taking-part particle of the giver's key under
##      SHARE_CEIL_Q that is not passed over, the first on a tie. The
##      share is the least of rest, the giver's amount and the
##      receiver's room under the ceiling; a cap above 0 holds it to the
##      cap (S30) and a cap below 0 leaves no share.
##   3. The crossing with change. With no such receiver, change allowed,
##      a stopper, and rest at SIZE_MIN_Q or more: one more walk of src
##      for the smallest other taking-part particle of the stopper's key
##      that does not cross, is not passed over (by an order: a particle
##      moving against may take a change), and holds the stopper's
##      amount less rest under the ceiling, the first on a tie. With
##      one, the stopper crosses whole and gives that particle its
##      amount less rest: the delivery names the stopper as giver, the
##      taker as receiver and rest as its share, with change set. The
##      cap does not hold a change.
## The delivery's total is what crossed whole plus the share (or the
## remainder of a crossing with change) as the caller holds it: the
## dead band, the pace and the change's two tests after the pace are the
## caller's (S27; LiqSettlePlan).
##
## write, the pair's thread writing the order words of its own two
## cells' particles (LiqSettleOrders): every crosser is marked CROSS,
## and for a share above 0 the giver and the receiver are written the
## amount that passes with S14's parts of the giver's energy and two
## solute amounts, each word * amount / the giver's amount, floored
## (LiquidMath.mul_div_u). A share that crossed the face seats its
## receiver (RECV | SEAT; S32). In a crossing with change the giver is
## marked CROSS as well, what passes is the giver's amount less the
## share handed in (the remainder, which arrives across the face with
## the giver), and the taker, which stands in the giver's own cell,
## receives unseated (RECV). Before anything of a share is written the
## giver and the receiver are asserted free of CROSS, GIVE and RECV
## (S26: a particle holds at most one of the three orders in a phase,
## but for the giver of a crossing with change; ruling R399); the
## crossers are marked without an assert, as the spike marks them.
##
## Bounds. A share's parts are a word by an amount at most 2^20 over an
## amount at most 2^20 (N6), the giver's words asserted 0 or more as
## LiqSettlePair.pass_amount asserts them; a change's amount is asserted
## above 0 and within the taker's room; every order word is stored
## through LiquidState.store (LiqSettleOrders.set_share).

const POS_ONE := FixedMath.POS_ONE


static func passed(s: LiquidState, i: int, skip_ordered: bool) -> bool:
	## Whether a walk passes particle i over for the order it holds (the
	## spike's _passed under the candidate): with skip_ordered set, which
	## a pair's plan sets while it plans its exchanges (S29), a particle
	## that already holds CROSS, GIVE or RECV in this phase.
	return skip_ordered and not LiqSettleOrders.is_free(s, i)


static func moves_against(s: LiquidState, pair: LiqSettlePair, i: int, against: int) -> bool:
	## S31's second clause (the spike's _moving_against): whether
	## particle i moves, on the pair's axis and at QUIET_SPEED_Q or more,
	## against the way a delivery would take it. against is -1 for a
	## delivery a to b (a velocity of -QUIET_SPEED_Q or under is against
	## it), 1 for b to a (QUIET_SPEED_Q or over), and 0 where no particle
	## is passed over for its motion: a quiet pair's deliveries and every
	## single transfer.
	assert(against >= -1 and against <= 1, "LiqSettleDeliver.moves_against: the way is not -1, 0 or 1")
	if against == 0:
		return false
	var v := s.particle(i, LiquidConstants.W_VEL_X if pair.horizontal else LiquidConstants.W_VEL_Y)
	return (against < 0 and v <= -LiquidConstants.QUIET_SPEED_Q) or (against > 0 and v >= LiquidConstants.QUIET_SPEED_Q)


static func plan(s: LiquidState, pair: LiqSettlePair, src: PackedInt32Array, dst: PackedInt32Array, k: int, target: int, due_only: bool,
		gain: int, cap: int, change: bool, no_whole: bool, against: int, skip_ordered: bool) -> LiqSettleDelivery:
	## One delivery of at most target of class k (an index into the
	## pair's classes, asserted) out of the cell whose list is src into
	## the cell whose list is dst, by the header's three steps. The
	## parameters, the spike's and its statics:
	##   src, dst      the giving cell's list and the other cell's, as
	##                 the pair's plan gathered them;
	##   k, target     the class and the most that may pass;
	##   due_only      a paced side: only a due holder may cross whole
	##                 or stop the prefix (S30);
	##   gain          the pair's gain a holder's credit is read with;
	##   cap           above 0 the most a share may be (S30), 0 no cap,
	##                 below 0 no share;
	##   change        whether a crossing with change may form;
	##   no_whole      no particle may cross whole (S30);
	##   against       the way read by moves_against, 0 for none;
	##   skip_ordered  whether a particle holding an order is passed
	##                 over (passed).
	## A single transfer hands false, 0, 0, true, false, 0, false. steps
	## counts every list entry visited.
	assert(k >= 0 and k < pair.rho.size(), "LiqSettleDeliver.plan: the class is not one of the pair's")
	var d := LiqSettleDelivery.new()
	var crossers := PackedInt32Array()
	var stopper := -1
	for i in src:
		d.steps += 1
		if not pair.takes_part(i) or pair.class_at(i) != k or passed(s, i, skip_ordered):
			continue
		if moves_against(s, pair, i, against):
			d.way_skips += 1
			continue
		var amount := pair.amount_of(i)
		var eligible := not no_whole and (not due_only or s.particle(i, LiquidConstants.W_SINK_CREDIT) + gain >= POS_ONE)
		if eligible:
			if d.whole + amount <= target:
				crossers.append(i)
				d.whole += amount
				continue
			stopper = i
			if due_only:
				d.giver = i
		if d.giver < 0:
			d.giver = i
		if stopper >= 0:
			break
	d.crossers = crossers
	var rest := target - d.whole
	if rest > 0 and d.giver >= 0:
		var key := pair.key_of(d.giver)
		var under := LiquidConstants.SHARE_CEIL_Q
		for j in dst:
			d.steps += 1
			if not pair.takes_part(j) or pair.key_of(j) != key or passed(s, j, skip_ordered):
				continue
			var held := pair.amount_of(j)
			if held < under:
				under = held
				d.receiver = j
		if d.receiver >= 0:
			d.share = mini(mini(rest, pair.amount_of(d.giver)), LiquidConstants.SHARE_CEIL_Q - under)
			if cap > 0:
				d.share = mini(d.share, cap)
			elif cap < 0:
				d.share = 0
		elif change and stopper >= 0 and rest >= LiquidConstants.SIZE_MIN_Q:
			var key_s := pair.key_of(stopper)
			var back := pair.amount_of(stopper) - rest
			var least := LiquidConstants.SHARE_CEIL_Q
			var taker := -1
			for j in src:
				d.steps += 1
				if j == stopper or not pair.takes_part(j) or pair.key_of(j) != key_s or crossers.has(j) or passed(s, j, skip_ordered):
					continue
				var held := pair.amount_of(j)
				if held < least and held + back <= LiquidConstants.SHARE_CEIL_Q:
					least = held
					taker = j
			if taker >= 0:
				d.giver = stopper
				d.receiver = taker
				d.share = rest
				d.change = true
	d.due = stopper >= 0 and d.giver == stopper
	return d


static func write(s: LiquidState, d: LiqSettleDelivery, share: int) -> void:
	## Writes the order words of delivery d (the header): its crossers,
	## and for a share above 0 its giver and its receiver. share is the
	## delivery's share as the caller held it (the dead band, the pace);
	## 0 or under writes the crossers alone. In a crossing with change
	## share is the remainder and the amount written is the giver's
	## amount less it.
	for i in d.crossers:
		LiqSettleOrders.add(s, i, LiqSettleOrders.CROSS)
	if share <= 0:
		return
	var held := s.particle(d.giver, LiquidConstants.W_AMOUNT)
	assert(LiqSettleOrders.is_free(s, d.giver) and LiqSettleOrders.is_free(s, d.receiver), "LiqSettleDeliver.write: a particle is given two orders in one phase (S26)")
	var passes := share
	var received := LiqSettleOrders.RECV | LiqSettleOrders.SEAT
	if d.change:
		LiqSettleOrders.add(s, d.giver, LiqSettleOrders.CROSS)
		passes = held - share
		received = LiqSettleOrders.RECV
		assert(passes > 0 and s.particle(d.receiver, LiquidConstants.W_AMOUNT) + passes <= LiquidConstants.SHARE_CEIL_Q, "LiqSettleDeliver.write: a crossing's change is not 1 to the taker's room")
	var parts := PackedInt64Array()
	for word in LiqSettlePair.SHARE_WORDS:
		var whole := s.particle(d.giver, word)
		assert(whole >= 0, "LiqSettleDeliver.write: a shared word of the giver is negative (N6)")
		parts.append(LiquidMath.mul_div_u(whole, passes, held))
	LiqSettleOrders.set_share(s, d.giver, LiqSettleOrders.GIVE, passes, parts[0], parts[1], parts[2])
	LiqSettleOrders.set_share(s, d.receiver, received, passes, parts[0], parts[1], parts[2])
