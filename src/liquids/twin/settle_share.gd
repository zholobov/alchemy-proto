class_name LiqSettleShare
extends RefCounted
## The shares of the settle stage, stage 14b (settling design 2026-11-23,
## 6.6's S10 to S14, 6.10's worked figures and 7.3's N6; plan Task 6):
## static and without state. A share passes part of a particle's amount
## to a particle of the same key in the pair's other cell and moves no
## particle; it is the candidate for the remainder under one particle,
## which no whole move can carry, so that one liquid's surface levels to
## the dead band and a film tops its cell up to the quantum. The builder
## values its candidates on the pair as it stands (LiqSettlePair's fills,
## class sums and weights) by LiqSettlePotential and offers them to the
## pass's choice, S7's fifth candidates, after the exchanges; it applies
## nothing.
##
## shares is S10, in every pair, horizontal and vertical. For each key
## that taking-part particles hold in both cells, in the order of the
## key's first particle in a (a's order is ascending index over its live
## particles, S3; the first particle of a key is read there whether it
## takes part or not, as an out particle stands in its cell's order), and
## not marked paced in this pair (LiqSettlePair.paced):
##   - Givers and receivers. g_a is a's largest taking-part particle of
##     the key and r_a a's smallest taking-part particle of the key under
##     the ceiling, amount < SHARE_CEIL_Q = FRAC_ONE (a particle never
##     holds more than a cell, R75); likewise g_b and r_b; ties to the
##     first in the cell's order. A dead particle is in no cell's order
##     and an out one is neither (S4): neither gives nor receives, and
##     neither is the cell's least.
##   - The limits. t_hi = min(amount[g_a], SHARE_CEIL_Q - amount[r_b]), 0
##     when b has no receiver; t_lo = -min(amount[g_b], SHARE_CEIL_Q -
##     amount[r_a]), 0 when a has none. Both 0: no share.
##   - The optimum t* of the key's class by S13 (LiqSettlePotential.
##     optimum), signed, a to b positive: the amount whose passing leaves
##     the pair's potential least, compression first.
##   - The remainder rule. With m_a the least amount among a's
##     taking-part particles of the key and m_b b's: when t* > 0 and t*
##     >= m_a, or t* < 0 and -t* >= m_b, there is no share. Where the
##     optimum reaches a particle that could cross whole, the whole move
##     is the candidate; without the rule shares drain particles into
##     their neighbours' and sizes grow to 0.91 of a cell (spike 3, 4.2).
##     In a loud pair both least amounts read FRAC_ONE + 1, past any
##     optimum the limits leave: there a whole move is a candidate only
##     as relief, and the rule does not wait for it.
##   - Held to the particles: t = clamp(t*, t_lo, t_hi).
##   - S11, the dead band: |t| < SHARE_MIN_Q = 1024 is no share, whatever
##     the pace, so every liquid has the same rest states.
##   - S12, the pace (paced_amount): with v = max(1, viscosity_q) of the
##     key's substance, the whole of t when v <= SHARE_PACE_Q, else max(1,
##     |t| * SHARE_PACE_Q / v) with the sign of t, floored. The registry's
##     fractions: mercury 1, water 1/2, acid 3/8, oil 3/14.
##   - Its value, as any candidate's: dcomp, the compression change of
##     the transfer of t (N2), and dgrav = td(class, t) (LiqSettlePotential.
##     transfer, N5). It stands only by S7's rule, strictly under the
##     best so far.
##
## The gates, read on the pair and on the pass (S5, S7, N5; ruling R182:
## a builder gates its own closed pass):
##   - in a loud pair (a pair of gas alone is one, C11) a share is a
##     candidate only when dcomp < 0;
##   - gravity false is a pass the guard of N5 closed, which runs as a
##     loud pair whose gravity reads 0: the optimum's gravity point reads
##     0 (no slope is formed), the least amounts read FRAC_ONE + 1, a
##     share is a candidate only when dcomp < 0 and its dgrav reads 0.
##
## What a share never does. In a quiet pair t* is under the key's least
## particle of the giving cell, so the giver keeps a remainder. In a
## loud pair or a closed pass a share may be formed of a giver's whole
## amount; it is then the transfer of that particle's whole move, valued
## alike, and the move is offered first (S7), so the share does not stand
## (design 6.6: "a share of a whole particle ties with the whole move,
## which comes first"). A paced share is a fraction. So no share the
## stage takes leaves a giver dead; LiqSettlePair.pass_amount holds the
## law of a whole amount all the same.
##
## take is S14 with S12's mark: the share that stands in a choice is
## applied by LiqSettlePair.pass_amount, d of the amount and E * d / A of
## the giver's energy and of each solute amount, floored, with no other
## word of either particle touched (both sink credits among them), and
## when the key's substance is paced (paces) the key is marked in the
## pair, so that it shares no more in this pair in this phase; else the
## pass loop would take the fraction again and again, to the whole
## optimum (spike 3's pace fault, 4.6).
##
## Every share offered meets the premises the pair's applier asserts:
## giver and receiver are live (members lists the live alone), take part
## (read before either is named), are of one key and stand in different
## cells, the giver in the cell the amount leaves; the amount is 1 to the
## giver's amount (|t| is at most the limit, at least the band, and its
## paced part at least 1); and the receiver's amount after is at most
## FRAC_ONE (the limit is its room under the ceiling), which the store
## asserts (R75).
##
## Bounds (7.3's N6). |t| is at most a particle, 2^20 (LiqSettlePotential.
## net_fits), so |t| * SHARE_PACE_Q is under 2^39 (product_fits, asserted
## where the product is formed) and is divided by a positive word.
## dcomp is two changes under 2^60 (N2), their sum asserted under 2^62.
## E * d / A is the pair's (pass_amount: a word by at most 2^20 over at
## most 2^20, through two words). A valuation is counted in the choice's
## valued where a share's value is formed: a key the limits, the
## remainder rule or the band leaves without a share is no candidate and
## counts none.

const FRAC_ONE := FixedMath.FRAC_ONE
## N6's bound on the pace's product, |t| * SHARE_PACE_Q.
const TWO_39 := 1 << 39
## What _read returns of one cell for one key: the giver, the receiver
## and the least amount.
const GIVER := 0
const RECEIVER := 1
const LEAST := 2


static func paces(viscosity_q: int) -> bool:
	## S12: whether a liquid of the given viscosity_q shares a fraction of
	## its optimum and has its key marked paced: v = max(1, viscosity_q)
	## above SHARE_PACE_Q. Mercury, at SHARE_PACE_Q, is not paced.
	return maxi(1, viscosity_q) > LiquidConstants.SHARE_PACE_Q


static func paced_amount(t: int, viscosity_q: int) -> int:
	## S12's share of the held optimum t (signed; a to b positive) for a
	## liquid of the given viscosity_q, a non-negative word: the whole of
	## t when it is not paced, else max(1, |t| * SHARE_PACE_Q / v) with
	## the sign of t, v = max(1, viscosity_q) (N8: the shield of a
	## viscosity of 0), the magnitude floored (B5). |t| is at most a
	## particle, so the product is under 2^39 (N6; both asserted), and v
	## is a positive word.
	assert(LiquidMath.fits_i32(viscosity_q) and viscosity_q >= 0, "LiqSettleShare.paced_amount: the viscosity is not a non-negative word")
	if not paces(viscosity_q):
		return t
	assert(LiqSettlePotential.net_fits(t), "LiqSettleShare.paced_amount: a share is more than a particle, 2^20 (N6)")
	var product := absi(t) * LiquidConstants.SHARE_PACE_Q
	assert(product_fits(product), "LiqSettleShare.paced_amount: |t| * SHARE_PACE_Q is not under 2^39 (N6)")
	return signi(t) * maxi(1, product / maxi(1, viscosity_q))


static func product_fits(product: int) -> bool:
	## The guard of the pace's product (N6): 0 to 2^39 - 1.
	return product >= 0 and product < TWO_39


static func shares(pair: LiqSettlePair, s: LiquidState, best: LiqSettleChoice, gravity: bool) -> void:
	## S10's candidates, offered to best in order: one share at most for
	## each key that taking-part particles hold in both cells and that is
	## not paced in the pair, the keys in the order of their first
	## particle in a (the header). s is the pair's state: the key's
	## viscosity is read from its table. gravity is the guard of N5 as
	## read at the pass's start (false: closed; the builder then forms no
	## gravity and offers relief alone, as in a loud pair). A share
	## offered names its giver, its receiver and the amount that passes,
	## 1 or more: LiqSettlePair.pass_amount's premises (the header).
	var relief_only := pair.loud or not gravity
	var in_a := pair.members(0)
	var in_b := pair.members(1)
	var seen := {}
	for first in in_a:
		var key := pair.key_of(first)
		if seen.has(key):
			continue
		seen[key] = true
		if pair.paced.has(key):
			continue
		var of_a := _read(pair, in_a, key)
		var of_b := _read(pair, in_b, key)
		if of_a[GIVER] < 0 or of_b[GIVER] < 0:
			continue
		var t_hi := _limit(pair, of_a[GIVER], of_b[RECEIVER])
		var t_lo := -_limit(pair, of_b[GIVER], of_a[RECEIVER])
		if t_hi == 0 and t_lo == 0:
			continue
		var k := pair.class_at(first)
		var optimum := LiqSettlePotential.optimum(pair.rho, pair.sums_a, pair.sums_b, k, pair.fill_a, pair.fill_b, pair.w_a, pair.w_b,
			pair.hh_a, gravity)
		var least_a := FRAC_ONE + 1 if relief_only else of_a[LEAST]
		var least_b := FRAC_ONE + 1 if relief_only else of_b[LEAST]
		if (optimum > 0 and optimum >= least_a) or (optimum < 0 and -optimum >= least_b):
			continue
		var held := clampi(optimum, t_lo, t_hi)
		if absi(held) < LiquidConstants.SHARE_MIN_Q:
			continue
		var t := paced_amount(held, s.substance_viscosity[s.particle(first, LiquidConstants.W_SUBSTANCE)])
		best.valued += 1
		var dcomp := _compression(pair, t)
		if relief_only and dcomp >= 0:
			continue
		var dgrav := 0
		if gravity:
			dgrav = LiqSettlePotential.transfer(pair.rho, pair.sums_a, pair.sums_b, k, t, pair.hh_a)
		if best.offer(LiqSettleChoice.SHARE, dcomp, dgrav):
			best.giver = of_a[GIVER] if t > 0 else of_b[GIVER]
			best.receiver = of_b[RECEIVER] if t > 0 else of_a[RECEIVER]
			best.amount = absi(t)


static func take(pair: LiqSettlePair, s: LiquidState, best: LiqSettleChoice) -> void:
	## Applies the share that stands in best to the pair, whose state is
	## s (S14), and marks its key paced when its substance is (S12): the
	## amount passes from the giver to the receiver, in the pair's other
	## cell (asserted), by LiqSettlePair.pass_amount, which asserts that
	## both take part, are of one key, that the receiver is live and that
	## the amount is 1 to the giver's. A paced key is offered no share,
	## so the key is not marked yet (asserted).
	assert(best.kind == LiqSettleChoice.SHARE, "LiqSettleShare.take: no share stands in the choice")
	assert(pair.side_of(best.giver) != pair.side_of(best.receiver), "LiqSettleShare.take: a share's giver and receiver stand in one cell")
	var key := pair.key_of(best.giver)
	assert(not pair.paced.has(key), "LiqSettleShare.take: a paced key shares again in its pair (S12)")
	var viscosity := s.substance_viscosity[s.particle(best.giver, LiquidConstants.W_SUBSTANCE)]
	pair.pass_amount(best.giver, best.receiver, best.amount)
	if paces(viscosity):
		pair.paced[key] = true


static func _read(pair: LiqSettlePair, cell: PackedInt32Array, key: int) -> PackedInt32Array:
	## One cell's reading for one key, over the cell's order (its live
	## particles, ascending index) and the taking-part particles of the
	## key among them: [the giver, the largest, -1 when the cell holds
	## none; the receiver, the smallest under the ceiling SHARE_CEIL_Q, -1
	## when none is under it; the least amount, FRAC_ONE + 1 when the cell
	## holds none]. Ties stay with the first.
	var giver := -1
	var receiver := -1
	var most := 0
	var under := LiquidConstants.SHARE_CEIL_Q
	var least := FRAC_ONE + 1
	for i in cell:
		if not pair.takes_part(i) or pair.key_of(i) != key:
			continue
		var amount := pair.amount_of(i)
		if amount > most:
			most = amount
			giver = i
		if amount < under:
			under = amount
			receiver = i
		least = mini(least, amount)
	return PackedInt32Array([giver, receiver, least])


static func _limit(pair: LiqSettlePair, giver: int, receiver: int) -> int:
	## The most a giver may pass to a receiver of the other cell (S10's
	## limits): the giver's amount, held to the receiver's room under the
	## ceiling, SHARE_CEIL_Q less its amount; 0 when there is no receiver.
	## The giver is a particle of the pair (the key is held in both cells).
	if receiver < 0:
		return 0
	return mini(pair.amount_of(giver), LiquidConstants.SHARE_CEIL_Q - pair.amount_of(receiver))


static func _compression(pair: LiqSettlePair, t: int) -> int:
	## The change of the pair's compression term when t passes from a to
	## b (negative: b to a), on the fills and the weights as they stand:
	## the two cells' changes, each under 2^60 (N2: comp_change asserts
	## its factors, a share being at most a particle), their sum asserted
	## under 2^62.
	var dcomp := (LiqSettlePotential.comp_change(pair.fill_a, pair.fill_a - t, pair.w_a)
		+ LiqSettlePotential.comp_change(pair.fill_b, pair.fill_b + t, pair.w_b))
	assert(LiqSettlePotential.fits_62(dcomp), "LiqSettleShare: dcomp is not under 2^62 (N2)")
	return dcomp
