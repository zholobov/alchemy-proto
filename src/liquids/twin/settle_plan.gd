class_name LiqSettlePlan
extends RefCounted
## One pair's plan in the settle stage's flat law, stage 14b (settling
## amendment 3 of 2026-12-26, 5.2's S26, 5.3's S27, 5.5's S29, 5.6's S30,
## 5.7's S31, 6.2's N16; its plan's Tasks F3 and F4, decisions 2 and 5):
## one thread a pair of cells, an object as LiqSettlePair is. It reads
## its two cells' lists and particle words as the phase found them, stage
## 3's fields, the pressure and the table, and writes order words of its
## own two cells' particles (LiqSettleOrders) and nothing else: no
## particle word changes until the apply (LiqSettleApply). It plans the
## pair's single transfers and then its exchanges, each on the class
## sums and fills as the transfers planned before it leave them. It
## stands alone for now: its law tests and the phase (LiqSettlePhase)
## run it and no substep does.
##
## The law is the measured code: LiqSettleFlat._plan and _exchanges of
## spike 7 (tests/perf/liquids/settling_spikes/spike-7/spike-4.diff)
## under the candidate's switches (`flat`, `change`, `both`, `paceup`,
## `paydue`, `loudx`, `liqfall`, `loudway`, `rounds4` on); the branches
## of the switches the candidate leaves off (`relief`, `relief1`,
## `relieflight`, `uplight`, `loudsink`, `loudfall`, `loudlevel`,
## `loudlow`, `loudpart`, `loudroom`, `loudroomh`, `loudfluid`, `over`,
## `over1`, `greedy`, `near`, `nopace`, `quietchange`, `hold`, `twice`,
## `xchange`, `nox`, `swap`) are not built.
##
## run, in the spike's order:
##   1. S2's skip (LiqSettle.pair_runs): a pair with an obstacle cell or
##      with no live particle plans nothing: no pair is formed and no
##      step counted.
##   2. The gather. The pair's view (LiqSettlePair: the classes densest
##      first, the keys, who takes part, the class sums and the fills,
##      the weights, the quiet gate) and the two cells' lists in S3's
##      order (members); the running figures start as the pair's sums
##      and fills.
##   3. What is read once, on the pair as the phase found it, and serves
##      every transfer and every exchange of the pair (S26): whether the
##      pair is loud (pair.loud), whether N5's guard is open (gravity:
##      LiqSettle.gravity_open, from the fills and the largest amount as
##      found), and S31's third test (falls): a loud vertical pair whose
##      guard is open, whose upper cell is typed FLUID and whose
##      particles that are no gas are of two classes or more
##      (classes_no_gas) asks its single transfers with gravity, as a
##      quiet pair does. None is formed again from what the plan's own
##      transfers leave.
##   4. The upper marks. In a vertical pair of more than one class (the
##      pair's sink, where S30's pace acts: a paced pair) every live
##      particle of the upper cell, those that take no part among them,
##      is marked UPPER, with EVEN when the upper cell's row is even:
##      the apply stores an upper particle's credit by them.
##   5. The single transfers (S27), one a class, the densest first:
##      - t is S13's optimum of the class (LiqSettlePotential.optimum)
##        on the running sums and fills, a to b positive, with gravity
##        where the pair is quiet and the guard open or where falls
##        holds, and otherwise the compression point alone (t_g reads
##        0); t = 0: nothing for the class.
##      - The delivery (LiqSettleDeliver.plan) of |t| of the class out
##        of the giving cell: no paced side, no cap, change allowed, no
##        particle passed over for an order or for its motion (those are
##        the exchanges').
##      - The share: under the dead band, SHARE_MIN_Q, it is dropped;
##        otherwise it is paced by the giver's substance (S12:
##        LiqSettleShare.paced_amount). The remainder of a crossing with
##        change is dropped as well when, after the pace, it is under
##        SIZE_MIN_Q or the taker would hold more than SHARE_CEIL_Q.
##      - With anything delivered, the orders are written
##        (LiqSettleDeliver.write) and the running sums and fills move
##        by what crossed whole plus the share.
##   6. The exchanges (S29), in a pair of two classes or more whose
##      guard is open, quiet or loud (S31's first clause: the code's
##      `loudx`; a closed guard plans none). Every delivery's walk in
##      this step passes over a particle that already holds an order of
##      the phase (CROSS, GIVE or RECV: skip_ordered), and in a loud
##      pair the giving cell's walk passes over a particle moving
##      against the delivery's way (S31's second clause: against).
##      - The amounts that can take part, by class and by cell, are
##        summed once before the first class pair: the taking-part
##        particles without an order; in a loud pair they are summed
##        again, less those moving against the way out of their own
##        cell (a to b for cell a's, b to a for cell b's).
##      - For each two classes k1 < k2 (k1 the denser), in class order,
##        neither of which is in an exchange of the pair yet: (g, h) is
##        S15's closed form (LiqSettlePotential.xshare_gh_closed) on the
##        running sums. g = 0: none. The class that passes a to b is k1
##        when g < 0 and k2 when not (down), the other passes b to a
##        (up). In a paced pair an exchange is planned only where down
##        is k1 (S30: the denser class passes down). The amount is t =
##        min(t_max, |g| / (2 * h)), truncated
##        (LiqSettlePotential.xshare_amount), t_max the least of down's
##        amount that can take part in a, up's in b and FRAC_ONE. t = 0:
##        none.
##      - In a paced pair (S30) the exchange is now wanted: the upper
##        cell's taking-part particles of the class down become holders
##        (HOLDER, each with the gain of the two classes,
##        LiqSettleSink.gain_of), a particle that already holds an order
##        among them: the holders' walk passes over nothing. Both
##        classes are in an exchange of the pair from here, whether or
##        not this one is made, so a class's holders are made once a
##        pair a phase. The down side's share is capped
##        (LiqSettleSink.share_cap).
##      - The rounds. With v = t: the delivery of v of down out of a (a
##        paced side in a paced pair: only a holder that is due may
##        cross whole or stop the prefix; the cap holds its share) and
##        of v of up out of b. In a paced pair no particle of up crosses
##        whole (no_whole) unless the down side moved a whole particle
##        or a crossing with change, or a due holder that stopped the
##        prefix gave the share (the code's `paceup` and `paydue`: that
##        share is the passage). Equal totals (what crossed whole plus
##        the share, or the remainder of a crossing with change): the
##        exchange is made at that amount. Unequal: v becomes the lesser
##        total and the two deliveries are planned again, SETTLE_ROUNDS
##        = 4 times in all at most. Unequal after that, or 0: no
##        exchange of these two classes.
##      - An exchange of two shares (no particle crosses on either
##        side, no crossing with change) is dropped under max(2,
##        SHARE_MIN_Q), is paced by the more viscous of the two givers'
##        substances (S12) and in a paced pair is held to the cap, at
##        least 1. An exchange in which a particle crosses is made as
##        delivered.
##      - The orders of both deliveries are written. In a paced pair
##        these particles of the down side are marked PAY: every one
##        that crosses whole, the giver of a crossing with change, and a
##        due holder that gave the share when the up side moved at least
##        one whole particle by the prefix rule (the stopper of a
##        crossing with change on that side does not count).
##      - The running sums move by v each way and the fills stand; both
##        classes are in an exchange of the pair.
## What the flat law does not do is the tree's move past the optimum: a
## whole particle crosses only while the prefix stays within t.
##
## The running figures (sums_a, sums_b, fill_a, fill_b) are the plan's
## and not the pair's: the pair's own sums stay as the phase found them
## (no particle word changes while a plan runs). They are asserted
## non-negative class sums that total a word fill where a transfer or an
## exchange moves them (N1: LiqSettlePair.sums_fit), which is the
## premise of the optimum's slopes (N4), of S15's closed form (N7) and
## of the guard as found (N5). An exchange's amount is at most each
## class's amount that can take part on its giving side, which is at
## most that side's running sum of the class (a particle a single
## transfer ordered is left out of the one and its delivered amount out
## of the other), so no sum passes under 0.
##
## The counts (LiqSettleTally; decision 5), fed only when a tally is
## handed in and never read:
##   passes_closed     a pair whose guard is closed;
##   fall_pairs        a pair that asks gravity by S31's third clause;
##   transfers         each single transfer that passed an amount;
##   seats             each order with SEAT the plan writes (a share
##                     that crossed the face, of a single transfer or of
##                     an exchange);
##   way_skips         the particles the deliveries' giving walks passed
##                     over for their motion (LiqSettleDelivery.
##                     way_skips), every delivery of every round;
##   exchanges_wanted  each class pair whose amount t is above 0 (in a
##                     paced pair: whose holders were made);
##   exchanges_made    each exchange whose orders were written;
##   round4            those of them whose totals came equal in the
##                     fourth round;
##   waits             a pair in which a holder that is not due was made
##                     (the spike's count, once a pair);
##   steps, steps_most at the plan's end.
## steps is the plan's own count (N16): the two lists' lengths for the
## gather; one a class asked and each delivery's walks; in the exchange
## step the two lists' lengths for the amounts that can take part, the
## same again in a loud pair, one a class pair, the upper list's length
## where holders are made, and each round's two deliveries. The walk
## that counts S31's third clause's classes is not counted (the code
## counts it with the gather).

const FRAC_ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const UPPER := LiqSettleOrders.UPPER
const EVEN := LiqSettleOrders.EVEN
const HOLDER := LiqSettleOrders.HOLDER
const PAY := LiqSettleOrders.PAY

## The list entries the plan visited (N16), 0 for a pair that did not
## run.
var steps: int = 0
## The pair's view, null until run has gathered a pair that runs.
var pair: LiqSettlePair = null
## The two cells' lists as the phase found them: cell a's, cell b's.
var members: Array[PackedInt32Array] = []
## N5's guard as the phase found it, read once.
var gravity: bool = false
## S31's third test, read once: a loud pair that asks its single
## transfers with gravity.
var falls: bool = false
## The amount of each class in cell a and in cell b and the two fills,
## as the transfers and exchanges planned so far leave them.
var sums_a: PackedInt64Array = PackedInt64Array()
var sums_b: PackedInt64Array = PackedInt64Array()
var fill_a: int = 0
var fill_b: int = 0

var _s: LiquidState
var _a: int
var _b: int
var _horizontal: bool
var _tally: LiqSettleTally


func _init(s: LiquidState, a: int, b: int, horizontal: bool, tally: LiqSettleTally = null) -> void:
	## The plan of the pair (a, b) of state s, a the left cell of a
	## horizontal pair or the upper cell of a vertical one. Nothing is
	## read until run. tally, when given, takes the plan's counts.
	_s = s
	_a = a
	_b = b
	_horizontal = horizontal
	_tally = tally


func run() -> void:
	## Plans the pair (the header): the skip, the gather with what is
	## read once and the upper marks, the single transfers, then, in a
	## pair of two classes or more whose guard is open, the exchanges;
	## the counts of steps go to the tally at the end. The per-cell lists
	## must be current (LiqCellLists.run before the phase) and the pair's
	## order words clear (LiqSettlePhase.run_phase clears them).
	if not LiqSettle.pair_runs(_s, _a, _b):
		return
	_gather()
	_single_transfers()
	if gravity and pair.rho.size() >= 2:
		_exchanges()
	if _tally != null:
		_tally.steps += steps
		_tally.steps_most = maxi(_tally.steps_most, steps)


func classes_no_gas() -> int:
	## The pair's classes that a live particle of a kind other than gas
	## holds (liquid or sediment), counted over both lists, the particles
	## that take no part among them (S31's third clause: a pocket's gas
	## is no second class).
	var seen := PackedInt32Array()
	for side in range(2):
		for i in members[side]:
			if _s.particle(i, LiquidConstants.W_KIND) != LiquidConstants.KIND_GAS and not seen.has(pair.class_at(i)):
				seen.append(pair.class_at(i))
	return seen.size()


func _gather() -> void:
	## Steps 2 to 4 of the header: the pair's view and lists, the guard
	## and S31's third test read once, the running figures, and the
	## upper marks of a paced pair.
	pair = LiqSettlePair.new(_s, _a, _b, _horizontal)
	members = [pair.members(0), pair.members(1)]
	steps = members[0].size() + members[1].size()
	gravity = LiqSettle.gravity_open(pair)
	if _tally != null and not gravity:
		_tally.passes_closed += 1
	falls = pair.loud and gravity and not _horizontal and _s.type[_a] == LiquidConstants.TYPE_FLUID and classes_no_gas() >= 2
	if _tally != null and falls:
		_tally.fall_pairs += 1
	sums_a = pair.sums_a.duplicate()
	sums_b = pair.sums_b.duplicate()
	fill_a = pair.fill_a
	fill_b = pair.fill_b
	if pair.sink != null:
		var bits := UPPER | (EVEN if (_a / _s.width) % 2 == 0 else 0)
		for i in members[0]:
			LiqSettleOrders.add(_s, i, bits)


func _single_transfers() -> void:
	## Step 5 of the header: one single transfer a class, the densest
	## first, each on the running sums and fills.
	var with_gravity := (not pair.loud and gravity) or falls
	for k in range(pair.rho.size()):
		steps += 1
		var t := LiqSettlePotential.optimum(pair.rho, sums_a, sums_b, k, fill_a, fill_b, pair.w_a, pair.w_b, pair.hh_a, with_gravity)
		if t == 0:
			continue
		var from := 0 if t > 0 else 1
		var d := LiqSettleDeliver.plan(_s, pair, members[from], members[1 - from], k, absi(t), false, 0, 0, true, false, 0, false)
		steps += d.steps
		var share := d.share
		if share < LiquidConstants.SHARE_MIN_Q:
			share = 0
		else:
			share = LiqSettleShare.paced_amount(share, _viscosity_of(d.giver))
		if d.change and (share < LiquidConstants.SIZE_MIN_Q
				or _s.particle(d.receiver, LiquidConstants.W_AMOUNT) + _s.particle(d.giver, LiquidConstants.W_AMOUNT) - share > LiquidConstants.SHARE_CEIL_Q):
			share = 0
		var moved := d.whole + share
		if moved == 0:
			continue
		_write(d, share)
		if _tally != null:
			_tally.transfers += 1
		var to_b := moved if from == 0 else -moved
		sums_a[k] -= to_b
		sums_b[k] += to_b
		fill_a -= to_b
		fill_b += to_b
		assert(LiqSettlePair.sums_fit(sums_a, fill_a) and LiqSettlePair.sums_fit(sums_b, fill_b), "LiqSettlePlan: a cell's class sums are not non-negative words that total a word fill after a transfer (N1)")


func _exchanges() -> void:
	## Step 6 of the header: the pair's exchanges, one at most for each
	## two classes and each class in one at most, on the running sums.
	var n := pair.rho.size()
	var way := pair.loud
	var free := _free_amounts(way)
	var paced := pair.sink != null
	var waited := false
	var used := PackedInt32Array()
	used.resize(n)
	for k1 in range(n):
		for k2 in range(k1 + 1, n):
			steps += 1
			if used[k1] == 1 or used[k2] == 1:
				continue
			var gh := LiqSettlePotential.xshare_gh_closed(pair.rho, sums_a, sums_b, k1, k2, pair.hh_a)
			if gh[0] == 0:
				continue
			var down := k1 if gh[0] < 0 else k2
			var up := k2 if gh[0] < 0 else k1
			if paced and down != k1:
				continue
			var t_max := mini(mini(free[0][down], free[1][up]), FRAC_ONE)
			var t := LiqSettlePotential.xshare_amount(-absi(gh[0]), gh[1], t_max)
			if t <= 0:
				continue
			var gain := 0
			var cap := 0
			if paced:
				gain = pair.sink.gain_of(k1, k2)
				cap = pair.sink.share_cap(k1, k2)
				if _hold(down, gain):
					waited = true
				used[k1] = 1
				used[k2] = 1
			if _tally != null:
				_tally.exchanges_wanted += 1
			var v := t
			var d1: LiqSettleDelivery = null
			var d2: LiqSettleDelivery = null
			var even := false
			var rounds := 0
			for turn in range(LiquidConstants.SETTLE_ROUNDS):
				rounds = turn + 1
				d1 = LiqSettleDeliver.plan(_s, pair, members[0], members[1], down, v, paced, gain, cap, true, false, -1 if way else 0, true)
				var no_whole := paced and d1.whole == 0 and not d1.change
				if no_whole and d1.due and d1.share > 0:
					no_whole = false
				d2 = LiqSettleDeliver.plan(_s, pair, members[1], members[0], up, v, false, 0, 0, true, no_whole, 1 if way else 0, true)
				steps += d1.steps + d2.steps
				if _tally != null:
					_tally.way_skips += d1.way_skips + d2.way_skips
				var x1 := d1.whole + d1.share
				var x2 := d2.whole + d2.share
				if x1 == x2:
					even = true
					v = x1
					break
				v = mini(x1, x2)
				if v == 0:
					break
			if not even or v == 0:
				continue
			var share_1 := d1.share
			var share_2 := d2.share
			if d1.crossers.is_empty() and d2.crossers.is_empty() and not d1.change and not d2.change:
				if v < maxi(2, LiquidConstants.SHARE_MIN_Q):
					continue
				v = LiqSettleShare.paced_amount(v, maxi(_viscosity_of(d1.giver), _viscosity_of(d2.giver)))
				if paced:
					v = maxi(1, mini(v, cap))
				share_1 = v
				share_2 = v
			_write(d1, share_1)
			if paced:
				for i in d1.crossers:
					LiqSettleOrders.add(_s, i, PAY)
				if d1.change:
					LiqSettleOrders.add(_s, d1.giver, PAY)
				if d1.due and share_1 > 0 and not d2.crossers.is_empty():
					LiqSettleOrders.add(_s, d1.giver, PAY)
			_write(d2, share_2)
			sums_a[down] -= v
			sums_b[down] += v
			sums_a[up] += v
			sums_b[up] -= v
			assert(LiqSettlePair.sums_fit(sums_a, fill_a) and LiqSettlePair.sums_fit(sums_b, fill_b), "LiqSettlePlan: a cell's class sums are not non-negative words that total a word fill after an exchange (N1)")
			used[k1] = 1
			used[k2] = 1
			if _tally != null:
				_tally.exchanges_made += 1
				if rounds == LiquidConstants.SETTLE_ROUNDS:
					_tally.round4 += 1
	if _tally != null and waited:
		_tally.waits += 1


func _free_amounts(way: bool) -> Array[PackedInt64Array]:
	## The amounts that can take part in the pair's exchanges, by cell
	## (0: a, 1: b) and by class: the taking-part particles that hold no
	## order of the phase, one walk of each list; with way (a loud
	## pair), summed again less the particles moving against the way out
	## of their own cell (S31's second clause), one more walk of each.
	var n := pair.rho.size()
	var free: Array[PackedInt64Array] = [PackedInt64Array(), PackedInt64Array()]
	steps += members[0].size() + members[1].size()
	for side in range(2):
		free[side].resize(n)
		for i in members[side]:
			if pair.takes_part(i) and not LiqSettleDeliver.passed(_s, i, true):
				free[side][pair.class_at(i)] += pair.amount_of(i)
	if way:
		steps += members[0].size() + members[1].size()
		for side in range(2):
			free[side].fill(0)
			var against := -1 if side == 0 else 1
			for i in members[side]:
				if pair.takes_part(i) and not LiqSettleDeliver.passed(_s, i, true) and not LiqSettleDeliver.moves_against(_s, pair, i, against):
					free[side][pair.class_at(i)] += pair.amount_of(i)
	return free


func _hold(down: int, gain: int) -> bool:
	## S30's holders of a wanted exchange: every taking-part particle of
	## the class down in the upper cell is marked HOLDER and written the
	## gain, a particle that holds an order of the phase among them (one
	## walk of the upper list, which passes over nothing). Returns
	## whether one of them is not due (its stored credit plus the gain
	## under POS_ONE): the pair then waits (the tally's count).
	var waits := false
	steps += members[0].size()
	for i in members[0]:
		if pair.takes_part(i) and pair.class_at(i) == down:
			LiqSettleOrders.add(_s, i, HOLDER)
			LiqSettleOrders.set_gain(_s, i, gain)
			if _s.particle(i, LiquidConstants.W_SINK_CREDIT) + gain < POS_ONE:
				waits = true
	return waits


func _write(d: LiqSettleDelivery, share: int) -> void:
	## Writes delivery d's orders with the share as held
	## (LiqSettleDeliver.write) and counts the seat a share that crosses
	## the face orders: a share above 0 that is no crossing's change.
	LiqSettleDeliver.write(_s, d, share)
	if _tally != null and share > 0 and not d.change:
		_tally.seats += 1


func _viscosity_of(i: int) -> int:
	## The viscosity_q of particle i's substance, a share's pace (S12).
	return _s.substance_viscosity[_s.particle(i, LiquidConstants.W_SUBSTANCE)]
