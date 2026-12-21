class_name LiqSettleWhole
extends RefCounted
## The whole-particle candidates of the settle stage, stage 14b (settling
## design 2026-11-23, 6.5's S7 and S8, 6.8's S17, 6.9's S18 and 6.10's
## S16; plan Tasks 4, 5, 8 and 9): static and without state. Each
## builder values its candidates on the pair as it stands
## (LiqSettlePair's fills, class sums and weights) by LiqSettlePotential
## and offers them to the pass's choice in S7's order; it applies
## nothing.
##
## moves is S7's candidates 1 and 2: each taking-part particle of a, in
## a's order (ascending index, S3), crosses to b with its whole amount,
## then each of b's to a. A particle of class k and amount m crossing is
## one transfer of t = m (a to b) or t = -m (b to a):
##   dcomp = comp_change of a from F_a to F_a - t under w_a
##         + comp_change of b from F_b to F_b + t under w_b      (N2)
##   dgrav = td(k, t) = LiqSettlePotential.transfer              (N5)
## Each compression change is under 2^60 (N2: |e' - e| is at most the
## particle, e' + e + w under 2^40) and their sum is asserted under 2^62
## where it is formed (_compression); td is asserted under 2^62 by
## transfer.
##
## What S16 then gives, with no rule written for it: the move down of a
## particle of m over a cell at F_b has dcomp = 0 exactly when F_b + m <=
## FRAC_ONE, and then dgrav = 2 * rho * m * (F_b + m - FRAC_ONE - F_a) for
## one class, negative since F_a >= m; so a particle moves down exactly
## when it fits, which is the support's fit test (LiqBuoyancy.
## carried_below). And in a horizontal pair of one class the change is 2 *
## rho * m * (F_b - F_a + m): a particle crosses from the fuller cell
## when m < F_a - F_b, and a change of 0 is not a descent.
##
## swaps is S7's candidate 3: a taking-part particle i of a for a
## taking-part particle j of b, of different classes, i in a's order and
## for each i, j in b's order. (A swap inside one class is a transfer of
## the difference, which the share finds exactly: it is no candidate
## here, whatever the two particles' keys.) With a_i and a_j their
## amounts, the swap is two transfers, a_i of i's class a to b and then
## a_j of j's class b to a:
##   dcomp = the compression change of the net, t = a_i - a_j      (N2)
##   dgrav = td(k_i, a_i) and then td(k_j, -a_j) on the class sums
##           as the first left them = transfer_pair               (N5)
## The net is under a particle, so N2 holds as for a move; each td is
## under 2^62 and their sum under 2^63, which is compared and never
## summed further.
##
## exchanges is S7's candidate 4, S8's exchange of one for many: only in
## a pair of more than one class, never in a loud pair, and never in a
## pass the guard of N5 closed (the builder forms none then, ruling
## R182: a try is a gravity candidate and its group's transfer is what
## N5 bounds). For
## the direction a to b and then b to a: for each taking-part particle
## i of the source cell in its order, of class k_i and amount a_i, and
## for each other class kc of the pair in class order, densest first:
## the walk of the taking-part particles of class kc in the other cell,
## in its order, sums their amounts to the first count m whose sum
## reaches a_i. The tries, in this order:
##   - the first m - 1 of them, when the sum at m passes a_i and m > 1;
##   - the first m;
##   - all of them, when every one falls short (the walk then ends at
##     the cell's last such particle, and that count is m).
## In a try particle i crosses one way and the group the other; with g
## the group's sum and the signs reversed for b to a:
##   dcomp = the compression change of the net, t = a_i - g        (N2)
##   dgrav = td(k_i, a_i) and then td(kc, -g) = transfer_pair      (N5)
## The sum before the walk's last particle is short of a_i (asserted),
## so g is under a_i and one particle more: the net is under a particle
## either way (asserted: N2's premise) and the group's transfer is at
## most twice the pair's largest amount, which is the transfer N5's
## guard was formed for. A try is valued as any candidate: it may lower
## compression, and one that raises it does not stand. A one-for-one
## try is a swap's two transfers and ties with it; the swap comes
## first. Why exchanges: paint lays particles of a quarter of a cell and
## the spigot twenty-fourths, and a one-for-one swap of unequal
## particles puts one cell over a cell, which compression refuses
## (spike 1, 4.5).
##
## The exchange with change is S17 (design 6.8; the controller's call
## C8, ruling R169), formed inside the exchanges' walk and under its
## gates: for particle i and class kc, after the tries of the same i and
## kc, when the walk's sum passes a_i at its m-th particle j_m (the sum
## at m is above a_i; m may be 1). With need = a_i less the sum of the
## first m - 1, so that 0 < need < amount[j_m] (asserted): particle i
## crosses whole one way, the first m - 1 of the group cross whole the
## other way, and j_m passes need to a receiver that is then in the
## source cell, by S14's law of a share. Exactly a_i crosses each way,
## so both fills stand:
##   dcomp = 0
##   dgrav = td(k_i, a_i) and then td(kc, -a_i) = transfer_pair    (N5)
## (signs reversed for b to a): two transfers of at most a particle
## each, inside what the guard was formed for (N6).
##   - The receiver (change_receiver) is the smallest particle of j_m's
##     key with amount + need <= SHARE_CEIL_Q = FRAC_ONE (R75: a
##     particle never holds more than a cell), among the source cell's
##     taking-part particles and the m - 1 that cross; ties to the first,
##     the source cell's particles before the m - 1 and each in its
##     order. Particle i is never one: it is of another class than kc
##     (asserted), so of another key than j_m. With no receiver there is
##     no candidate (design risk 16: with m = 1 and no particle of j_m's
##     key in the source cell that particle does not pass).
##   - It is formed only when the best so far leaves compression as it
##     is (S7: "taken only when no candidate of the pass lowers
##     compression"); it could not stand against a relief in any case,
##     so the gate changes no choice.
##   - It comes after the tries of its particle and class, and so after
##     every swap: a fitting swap or exchange of the same value was
##     offered first and keeps the tie.
##   - Why (spike 4, 4): a whole swap or exchange keeps both cells
##     exactly full only when the amounts crossing each way are equal,
##     and compression is compared first. A grain of 16_573 q over cells
##     of eighths has no group that equals it and no particle of its own
##     key below to share with: without this candidate it never left
##     the top row, and three quarters of a cell of mercury hung
##     mid-pool. With it the family sorts strictly in 58 of 58.
##   - A tally's no_receiver counts the passages refused for want of a
##     receiver: an exchange with change that found none and whose value
##     would have stood under the best so far. One that would not have
##     stood (the lighter particle going down, or a lesser descent than
##     the standing one) is no passage refused and is not counted. The
##     count feeds no law; the value is formed for it only when a tally
##     is handed in.
##
## The gates, read on the pair and on the pass:
##   - a particle that does not take part is no candidate (S4: in flight,
##     or gas beside anything but gas): it is no particle of a move or a
##     swap, no single particle of an exchange and no particle of a
##     group; it is not valued;
##   - in a loud pair (S5; a pair of gas alone is one, C11) a move or a
##     swap is a candidate only when dcomp < 0, and there is no exchange
##     and no exchange with change;
##   - gravity false is a pass the guard of N5 closed: no gravity change
##     is formed, dgrav reads 0 and, as in a loud pair, a move or a swap
##     is a candidate only when dcomp < 0, so the least dcomp is taken
##     and a tie stays with the first. (With dgrav 0 a candidate of
##     dcomp 0 or more could not stand under (0, 0) in any case: the
##     gate states N5's law and changes no choice.) There is then no
##     exchange and no exchange with change: each builder gates its own
##     closed pass (R182), and the stage asks every one whatever the
##     guard.
##
## Deduplication (the plan's decision 2; design 9.1's equivalent form). A
## later particle whose class and amount equal an earlier taking-part
## one's of the same builder, side and direction is the same transfer
## under the same gates: every candidate it makes has the value of the
## earlier one's and would lose the tie to it, so it is not valued. For
## the moves that is each side's particle; for the swaps the particle of
## a and, for each of them, the particle of b; for the exchanges the
## single particle of each direction (the group's walk depends on its
## class and amount alone, and so do the exchange with change's need,
## its j_m and its receiver, which is never the single particle). One
## exception: in a vertical pair of more than one class, the pair the
## pace of S18 acts in (pair.sink != null, the one predicate of it), the
## particle of the upper cell in a swap (the particle of a) or in an
## exchange or an exchange with change (the single particle a to b) is
## valued on its own, since the pace holds each such particle its own
## credit, so two equal ones are not one candidate there (a move is
## never paced). The lower cell's equal particles stay one candidate
## under the pace: a later one has the earlier one's value, classes and
## holder (the same particle of a against a swap's; the same walk of a,
## so the same first particle, against an exchange's from below), so the
## pace was asked the same question of the same holder and the answer
## stands. plain values every one; the two walks take the same
## candidate and leave the same credits. Two particles of different
## classes are never one figure, whatever their values.
##
## The pace (S18; LiqSettleSink, the pair's sink). In a vertical pair of
## more than one class a swap, a try of an exchange or an exchange with
## change that leaves compression as it is and descends, dcomp = 0 and
## dgrav < 0, is paced: once its value is formed and before it is
## offered, the pair's pace is asked whether its holder is due (_waits),
## and a candidate whose holder is not waits: it is not offered in this
## pass. The asking is itself the law's accrual: the first asking of a
## holder in the pair adds that candidate's gain to its credit
## (LiqSettleSink.due). So where it is asked is law (ruling R186, spike
## 4's order; S18's "the first time a paced candidate of a holder is
## valued" is read as valued as a contender): a paced candidate is
## asked only while the best so far of its pass leaves compression as
## it is (best.dcomp == 0), one rule for the swap, the try and the
## exchange with change (which is not formed at all behind a relief,
## S7). Behind a relief nothing is asked: the candidate could not stand
## there, its upper particle is no holder by it in that pass, gains
## nothing, and falls under the pair's reset unless another pass of the
## pair asks for it. Without the rule a particle that goes down by a
## relief in the phase of even rows would gain there and again in the
## phase of odd rows, twice in a substep, against S18's "gains g a
## substep". While the best so far leaves compression as it is the
## candidate is asked whether or not it could stand against that best
## (a swap behind its own particle's fitting move is asked, and the
## particle keeps the gain), in S7's order. The holder is the upper
## cell's particle in the candidate: the swap's particle of a; an
## exchange's or an exchange with change's single particle when it
## leaves a; the first particle of the group's walk when the single
## particle leaves b, which for an exchange with change whose walk
## passed at its first particle is j_m.
## A candidate that lowers compression is not paced and asks nothing; in
## a loud pair or a closed pass no candidate has dcomp = 0 and dgrav < 0
## (relief alone is offered; dgrav reads 0), so nothing is asked there.
## An exchange with change that finds no receiver is no candidate and
## asks nothing; a tally's no_receiver is read without the pace (asking
## would accrue), so it counts a refused passage whether or not its
## holder was due.
## The pace's premises are met where the candidates are built. The
## holder handed to LiqSettleSink.due is a live particle of the upper
## cell as the pair stands (asserted there): a swap's i is of a's order;
## an exchange's single particle that leaves a is of a's order; and
## when it leaves b the walk is over a's order, so its first particle
## is. And a paced candidate that stands was answered due at this
## valuation: it stands at dcomp = 0 only under a best so far that
## leaves compression as it is, which is when it is asked (one valued
## behind a relief is offered unasked and cannot stand). So when the
## stage takes it and its holder pays (LiqSettleSink.pay asserts a
## holder that is due), the holder the stage reads from the standing
## candidate (LiqSettleSink.holder_of) is that particle: the group it
## reads by group is the walk's first m, whose first is the walk's
## first, and with nothing crossing back the walk's first particle is
## the giver, j_m.
##
## Every candidate offered meets the premises the pair's appliers
## assert. A move's particle is live (members lists the live alone),
## takes part (read before it is valued) and stands on the side it
## crosses from; its mirror is in the pair's other cell (S9, asserted by
## LiqSettlePair.cross). A swap's two particles are live, take part and
## stand one in a and one in b (LiqSettlePair.swap asserts all three).
## An exchange's single particle and each particle of its group are
## live, take part and stand in opposite cells; the stage applies it as
## crossings, the group read by group on the pair as it stands before
## any of them, which is the pair the try was valued on. An exchange
## with change names its single particle, the side it leaves, the
## walk's class and the count that cross back whole, m - 1, which the
## stage reads by group as it reads an exchange's; and its giver j_m,
## its receiver and the remainder. For LiqSettlePair.pass_amount: giver
## and receiver are two particles (j_m is the walk's m-th, the receiver
## one of the source cell's or of the first m - 1), both live and taking
## part (the walk and change_receiver read both), of one key
## (change_receiver), the remainder 1 to under the giver's amount
## (asserted where it is formed), and the receiver's amount with it at
## most FRAC_ONE (the ceiling; R75, which set_particle asserts). The
## giver keeps amount - need > 0 and the receiver is of its key, so no
## class loses its last live particle in the pair (ruling R184:
## LiqSettlePair asserts it wherever it forms the sums). Once the
## crossings are made the giver stands in the cell the single particle
## crossed into and the receiver in the cell it left (the stage asserts
## both), and both fills stand (asserted).

const FRAC_ONE := FixedMath.FRAC_ONE
## The radix of a deduplication figure, class * AMOUNT_RADIX + amount: an
## amount is 1 to FRAC_ONE (R75).
const AMOUNT_RADIX := FRAC_ONE + 1


static func moves(pair: LiqSettlePair, best: LiqSettleChoice, gravity: bool, plain: bool) -> void:
	## S7's candidates 1 and 2, offered to best in order: the moves a to
	## b, each taking-part particle of a in a's order, then the moves b to
	## a likewise. gravity is the guard of N5 as read at the pass's start
	## (false: closed); plain values every particle, with no
	## deduplication.
	_moves_from(pair, best, 0, gravity, plain)
	_moves_from(pair, best, 1, gravity, plain)


static func swaps(pair: LiqSettlePair, best: LiqSettleChoice, gravity: bool, plain: bool) -> void:
	## S7's candidate 3, offered to best in order: each taking-part
	## particle i of a, in a's order, for each taking-part particle j of b
	## of another class, in b's order, valued as the net transfer's
	## compression change and the two transfers' gravity change (the
	## header). gravity and plain as for moves. A swap offered names i, in
	## a, and j, in b, both live and taking part: LiqSettlePair.swap's
	## premises. In a pair the pace acts in (pair.sink != null) each
	## particle of a is valued on its own, and a swap that leaves
	## compression and descends, valued while the best so far leaves
	## compression as it is, waits unless its holder, i, is due (_waits,
	## S18, ruling R186).
	var relief_only := pair.loud or not gravity
	var alone := pair.sink != null
	var lower := pair.members(1)
	var seen_a := {}
	for i in pair.members(0):
		if not pair.takes_part(i):
			continue
		var k_i := pair.class_at(i)
		var a_i := pair.amount_of(i)
		var figure_i := _figure(k_i, a_i)
		if not plain and not alone:
			if seen_a.has(figure_i):
				continue
			seen_a[figure_i] = true
		var seen_b := {}
		for j in lower:
			if not pair.takes_part(j):
				continue
			var k_j := pair.class_at(j)
			if k_j == k_i:
				continue
			var a_j := pair.amount_of(j)
			var figure_j := _figure(k_j, a_j)
			if not plain:
				if seen_b.has(figure_j):
					continue
				seen_b[figure_j] = true
			best.valued += 1
			var dcomp := _compression(pair, a_i - a_j)
			if relief_only and dcomp >= 0:
				continue
			var dgrav := 0
			if gravity:
				dgrav = LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, k_i, a_i, k_j, -a_j, pair.hh_a)
			if _waits(pair, best, dcomp, dgrav, i, k_i, k_j):
				continue
			if best.offer(LiqSettleChoice.SWAP, dcomp, dgrav):
				best.i = i
				best.j = j


static func exchanges(pair: LiqSettlePair, best: LiqSettleChoice, gravity: bool, plain: bool, tally: LiqSettleTally = null) -> void:
	## S7's candidate 4, S8's exchanges and S17's exchanges with change,
	## offered to best in order: the direction a to b and then b to a,
	## and in a direction each taking-part particle of the source cell in
	## its order, each other class in class order, that class's tries and
	## then its exchange with change (the header). None in a pair of one
	## class, none in a loud pair and none in a pass the guard of N5
	## closed (gravity false, as for moves: a try forms gravity, and the
	## builder gates its own closed pass, ruling R182). plain as for
	## moves. In a pair the pace acts in, a try or an exchange with
	## change that leaves compression and descends waits unless its
	## holder is due (S18; the header). With a tally, the passages refused for want of a receiver
	## are counted in its no_receiver (the header); it feeds no law.
	## "More than one class" is read on the pair as it stands (ruling
	## R183): the classes of rho, each of which holds a live amount in
	## one of the two cells at every pass (LiqSettlePair asserts it
	## wherever it forms the sums).
	if pair.loud or not gravity or pair.rho.size() < 2:
		return
	_exchanges_from(pair, best, 0, plain, tally)
	_exchanges_from(pair, best, 1, plain, tally)


static func change_receiver(pair: LiqSettlePair, side: int, giver: int, need: int, crossing: PackedInt32Array) -> int:
	## S17's receiver of the remainder `need` that the particle giver, j_m,
	## passes into the cell of `side` (0: a, 1: b), the source cell of the
	## exchange with change: the smallest particle of giver's key whose
	## amount with need is at most SHARE_CEIL_Q = FRAC_ONE (R75), among
	## the cell's taking-part particles in its order and then `crossing`,
	## the particles of the walk that cross into it, in the walk's order;
	## ties to the first. -1 when there is none.
	var key := pair.key_of(giver)
	var candidates := pair.members(side)
	candidates.append_array(crossing)
	var found := -1
	var least := 0
	for x in candidates:
		if not pair.takes_part(x) or pair.key_of(x) != key:
			continue
		var held := pair.amount_of(x)
		if held + need > LiquidConstants.SHARE_CEIL_Q:
			continue
		if found < 0 or held < least:
			found = x
			least = held
	return found


static func group(pair: LiqSettlePair, side: int, kc: int, m: int) -> PackedInt32Array:
	## The group of an exchange: the first m taking-part particles of
	## class kc in the cell of `side` (0: a, 1: b), in the cell's order, on
	## the pair as it stands. The cell holds that many (asserted): a try
	## names the count its walk reached on this pair.
	var found := PackedInt32Array()
	for j in pair.members(side):
		if found.size() == m:
			break
		if pair.takes_part(j) and pair.class_at(j) == kc:
			found.append(j)
	assert(found.size() == m, "LiqSettleWhole.group: the cell holds fewer taking-part particles of the class than the exchange's count")
	return found


static func _moves_from(pair: LiqSettlePair, best: LiqSettleChoice, side: int, gravity: bool, plain: bool) -> void:
	## The moves out of the cell of `side` (0: a to b, 1: b to a), each
	## valued on the pair as it stands, as the transfer t of its amount (a
	## to b positive), and offered to best. A particle offered is live,
	## takes part and stands on this side: cross's premises (the header).
	var relief_only := pair.loud or not gravity
	var kind := LiqSettleChoice.MOVE_AB if side == 0 else LiqSettleChoice.MOVE_BA
	var seen := {}
	for i in pair.members(side):
		if not pair.takes_part(i):
			continue
		var k := pair.class_at(i)
		var amount := pair.amount_of(i)
		var figure := _figure(k, amount)
		if not plain:
			if seen.has(figure):
				continue
			seen[figure] = true
		var t := amount if side == 0 else -amount
		best.valued += 1
		var dcomp := _compression(pair, t)
		if relief_only and dcomp >= 0:
			continue
		var dgrav := 0
		if gravity:
			dgrav = LiqSettlePotential.transfer(pair.rho, pair.sums_a, pair.sums_b, k, t, pair.hh_a)
		if best.offer(kind, dcomp, dgrav):
			best.i = i


static func _exchanges_from(pair: LiqSettlePair, best: LiqSettleChoice, side: int, plain: bool, tally: LiqSettleTally) -> void:
	## The exchanges whose single particle leaves the cell of `side` (0: a
	## to b, 1: b to a) and whose group leaves the other: for each
	## taking-part particle of the cell in its order and each other class
	## in class order, the walk of that class in the other cell, its
	## tries and, where the walk's sum passed the particle's amount, its
	## exchange with change (the header). The pair is quiet, holds more
	## than one class and its pass is open (exchanges). In a pair the
	## pace acts in (pair.sink != null) the particle of a is valued on its
	## own; every other single particle is deduplicated by its class and
	## amount. The holder of a try or of an exchange with change (S18) is
	## the upper cell's particle in it: the single particle when it
	## leaves a, the first particle of the walk when it leaves b.
	var alone := side == 0 and pair.sink != null
	var across := pair.members(1 - side)
	var seen := {}
	for i in pair.members(side):
		if not pair.takes_part(i):
			continue
		var k := pair.class_at(i)
		var amount := pair.amount_of(i)
		var figure := _figure(k, amount)
		if not plain and not alone:
			if seen.has(figure):
				continue
			seen[figure] = true
		for kc in range(pair.rho.size()):
			if kc == k:
				continue
			var reached := 0
			var before := 0
			var walked := PackedInt32Array()
			for j in across:
				if not pair.takes_part(j) or pair.class_at(j) != kc:
					continue
				before = reached
				reached += pair.amount_of(j)
				walked.append(j)
				if reached >= amount:
					break
			var m := walked.size()
			if m == 0:
				continue
			assert(before < amount, "LiqSettleWhole.exchanges: the walk went past the first count that reaches the particle's amount (N5: a group is under two particles)")
			var holder := i if side == 0 else walked[0]
			if reached > amount and m > 1:
				_try(pair, best, side, i, kc, m - 1, before, holder)
			_try(pair, best, side, i, kc, m, reached, holder)
			if reached > amount:
				_change(pair, best, side, i, kc, walked, before, holder, tally)


static func _try(pair: LiqSettlePair, best: LiqSettleChoice, side: int, i: int, kc: int, m: int, sum_group: int, holder: int) -> void:
	## One try of an exchange, valued and offered to best: particle i
	## crosses out of the cell of `side` and the first m taking-part
	## particles of class kc of the other cell, sum_group together, cross
	## into it. An exchange offered names i, the side it leaves (dir), kc
	## and m: the stage applies it as crossings (the header). holder is
	## the upper cell's particle in it, for the pace: a try that leaves
	## compression and descends, valued while the best so far leaves
	## compression as it is, waits unless it is due (_waits, S18, ruling
	## R186).
	var way := 1 if side == 0 else -1
	var amount := pair.amount_of(i)
	var net := way * (amount - sum_group)
	assert(LiqSettlePotential.net_fits(net), "LiqSettleWhole.exchanges: a try's net transfer is more than a particle (N2)")
	best.valued += 1
	var dcomp := _compression(pair, net)
	var dgrav := LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, pair.class_at(i), way * amount, kc, -way * sum_group, pair.hh_a)
	if _waits(pair, best, dcomp, dgrav, holder, pair.class_at(i), kc):
		return
	if best.offer(LiqSettleChoice.EXCHANGE, dcomp, dgrav):
		best.i = i
		best.dir = side
		best.klass = kc
		best.m = m


static func _change(pair: LiqSettlePair, best: LiqSettleChoice, side: int, i: int, kc: int, walked: PackedInt32Array, before: int, holder: int,
		tally: LiqSettleTally) -> void:
	## S17's exchange with change of particle i, which leaves the cell of
	## `side`, and class kc, whose walk in the other cell is `walked`, its
	## sum past i's amount at its last particle, j_m, and `before` short
	## of it one particle earlier: formed and offered to best when the
	## best so far leaves compression as it is and j_m's remainder has a
	## receiver (the header). An exchange with change offered names i,
	## the side it leaves (dir), kc, the count that cross back whole (m:
	## the walk's count less one), j_m (giver), the receiver and the
	## remainder (amount): the stage applies it as an exchange's
	## crossings and then one share of the remainder (the header's
	## premises). With no receiver nothing is offered and nothing is
	## counted as valued; a tally then counts the passage refused when
	## its value would have stood (the header). holder is the upper
	## cell's particle in it, for the pace: one that descends waits
	## unless it is due (_waits, S18; its dcomp is 0, and it is formed
	## only while the best so far leaves compression as it is, which is
	## the one rule of where the pace is asked, ruling R186).
	if best.dcomp != 0:
		return
	assert(pair.class_at(i) != kc, "LiqSettleWhole.exchanges: the single particle is of the walk's class, so it could be of j_m's key (S17: the receiver is another than i)")
	var crossing := walked.size() - 1
	var giver := walked[crossing]
	var need := pair.amount_of(i) - before
	assert(need > 0 and need < pair.amount_of(giver), "LiqSettleWhole.exchanges: the remainder is not 1 to under j_m's amount (S17; R184: j_m stays alive)")
	var receiver := change_receiver(pair, side, giver, need, walked.slice(0, crossing))
	if receiver < 0:
		if tally != null and LiqSettlePotential.less(0, _change_gravity(pair, side, i, kc), best.dcomp, best.dgrav):
			tally.no_receiver += 1
		return
	best.valued += 1
	var dgrav := _change_gravity(pair, side, i, kc)
	if _waits(pair, best, 0, dgrav, holder, pair.class_at(i), kc):
		return
	if best.offer(LiqSettleChoice.CHANGE, 0, dgrav):
		best.i = i
		best.dir = side
		best.klass = kc
		best.m = crossing
		best.giver = giver
		best.receiver = receiver
		best.amount = need


static func _change_gravity(pair: LiqSettlePair, side: int, i: int, kc: int) -> int:
	## The gravity change of the exchange with change of particle i,
	## which leaves the cell of `side`, and class kc: i's whole amount of
	## its class one way and then as much of class kc the other,
	## td(k_i, a_i) and then td(kc, -a_i) with the signs reversed for b to
	## a (S17). The other cell holds more than a_i of class kc (the walk's
	## sum passed it), so no class is drawn below 0; each transfer is at
	## most a particle, inside N5, which transfer_pair asserts.
	var way := 1 if side == 0 else -1
	var amount := pair.amount_of(i)
	return LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, pair.class_at(i), way * amount, kc, -way * amount, pair.hh_a)


static func _waits(pair: LiqSettlePair, best: LiqSettleChoice, dcomp: int, dgrav: int, holder: int, k1: int, k2: int) -> bool:
	## S18: whether a swap, a try or an exchange with change valued
	## (dcomp, dgrav), of the classes k1 and k2, waits for its pace, best
	## being the pass's choice so far. It is paced when the pace acts in
	## the pair (pair.sink != null: a vertical pair of more than one
	## class) and it leaves compression as it is and descends. The pace
	## is asked whether its holder, the upper cell's particle in it, is
	## due (LiqSettleSink.due, which accrues the holder's credit at its
	## first asking in the pair) only while the best so far leaves
	## compression as it is (ruling R186: the one rule for the three
	## kinds). A candidate that is not paced, and a paced one valued
	## behind a relief, never waits and asks nothing; the second cannot
	## stand against the relief.
	return pair.sink != null and best.dcomp == 0 and dcomp == 0 and dgrav < 0 and not pair.sink.due(holder, k1, k2)


static func _figure(k: int, amount: int) -> int:
	## The deduplication figure of a particle of class index k and the
	## given live amount, class * AMOUNT_RADIX + amount: one figure for one
	## class and amount, the amount asserted in its range (R75) so that no
	## two can share one.
	assert(amount > 0 and LiquidState.amount_in_range(amount), "LiqSettleWhole: a live amount is not 1 to FRAC_ONE (R75)")
	return k * AMOUNT_RADIX + amount


static func _compression(pair: LiqSettlePair, t: int) -> int:
	## The change of the pair's compression term when a net t passes from
	## a to b (negative: b to a), on the fills and the weights as they
	## stand: the two cells' changes, each under 2^60 (N2: comp_change
	## asserts its factors, the net at most a particle), their sum
	## asserted under 2^62.
	var dcomp := (LiqSettlePotential.comp_change(pair.fill_a, pair.fill_a - t, pair.w_a)
		+ LiqSettlePotential.comp_change(pair.fill_b, pair.fill_b + t, pair.w_b))
	assert(LiqSettlePotential.fits_62(dcomp), "LiqSettleWhole: dcomp is not under 2^62 (N2)")
	return dcomp
