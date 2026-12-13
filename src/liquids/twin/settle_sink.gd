class_name LiqSettleSink
extends RefCounted
## The sink pace of the settle stage, stage 14b (settling design
## 2026-11-23, 6.9's S18, the owner's choice; the controller's call C9,
## ruling R171; 7.3's N9; plan Task 9): the pace of one class's passage
## through another. Without it a particle of mercury passes down through
## water a row a phase, 24 cells a tick; with it a passage waits for a
## credit that grows at a rate set by the two densities and the medium's
## viscosity, and mercury passes through water at 0.92 cells a tick,
## stage 13b's terminal figure for it (the stage's descent is what sinks
## and raises a liquid now: design 6.1).
##
## Where it acts. In a vertical pair that holds more than one class,
## which is the one pair LiqSettlePair makes a LiqSettleSink for (its
## sink, null in every other pair: the one predicate of "a vertical pair
## of more than one class"; the pair's classes stand for its life,
## ruling R183). A paced candidate is a swap, a try of an exchange or an
## exchange with change that leaves compression as it is and descends,
## dcomp = 0 and dgrav < 0. Horizontal pairs, moves, shares within a
## class and anything that lowers compression are not paced; the
## exchange share is capped (share_cap).
##
## The rate g of a candidate's two classes, h the denser and l the
## lighter, in POS_ONE quanta a substep (65_536 a cell), by gain:
##   g = SINK_Q * (rho_h - rho_l) / rho_h, floored;
##   g = g * SHARE_PACE_Q / v, floored, when v > SHARE_PACE_Q (S12's
##       fraction, by S12's own predicate, LiqSettleShare.paces), v the
##       medium's viscosity_q;
##   g = max(1, g).
## SINK_Q = 10_922 is two cells a tick at full density contrast through
## a liquid no thicker than SHARE_PACE_Q. The registry's rates: mercury
## in water 5056, in acid 3670, in oil 2201, sand in water 3276, water
## rising in mercury 10_112, oil rising in water 1092.
##
## The medium (gain_of; the call C9) is the one of the two classes with
## the larger amount in the pair's two cells, and on a tie the more
## viscous, so that a tie never speeds a passage; v is the largest
## viscosity_q among the substances of the medium's live particles in
## the pair (on a tie, the larger of the two classes' such figures).
## Both are read once, at the pair's start, the out particles among the
## live (they stand in the fills). The design reads the amounts "as the
## pair stands"; they are the same figures: every way of applying passes
## an amount between the pair's two cells or between two particles of
## one key, so of one class, and a class's amount over the two cells
## does not change in a pair's life (LiqSettlePair asserts it wherever
## it forms the sums: totals_stand). A device that forms them anew by
## scans at any pass reads what was read here.
##
## The credit is the particle's word 14, W_SINK_CREDIT, in POS_ONE
## quanta, from -POS_ONE to POS_ONE.
##   - The holder of a paced candidate is the upper cell's particle in
##     it (C9): the swap's particle of a; the exchange's single particle
##     when it goes a to b; the first particle of the group's walk when
##     the single goes b to a, which for an exchange with change whose
##     walk passed at its first particle is that particle, j_m, itself.
##     The builders (LiqSettleWhole) name it where they value the
##     candidate; holder_of reads it again from the candidate that
##     stands, for the paying.
##   - due(holder, k1, k2): the first time in the pair that a paced
##     candidate of a holder is asked, which the builders do where it is
##     valued as a contender, while the best so far of its pass leaves
##     compression as it is (ruling R186, LiqSettleWhole._waits: behind
##     a relief nothing is asked), the holder's credit as accrued
##     is its stored credit plus that candidate's g, and that g is the
##     holder's gain for the pair; later valuations of any of its
##     candidates read the accrued figure. The candidate is one only
##     when the accrued credit is at least POS_ONE; else it waits, and
##     the pair is marked waited.
##   - pay(holder): when a paced candidate is taken its holder's accrued
##     credit pays POS_ONE, and the holder's gain as well when the
##     pair's upper row is even: after a passage in the phase of even
##     rows the particle is an upper particle again in the phase of odd
##     rows of the same substep and would gain twice in it.
##   - finish(): at the pair's end each holder's accrued credit is
##     stored, held to -POS_ONE and POS_ONE, and every particle that was
##     live in the upper cell at the pair's start and was no holder is
##     stored 0, wherever it stands and whatever it holds by then. (Two
##     equal particles hold different credits, so each upper particle is
##     valued on its own and a credit no candidate asked for is no
##     progress of a passage.) A particle that came up into the upper
##     cell during the pair and held no candidate keeps its word.
## Every cell above the grid's last row is an upper cell in exactly one
## vertical phase a substep, so a waiting holder gains g a substep and
## passes a row every POS_ONE / g substeps: mercury in water at substeps
## 13, 26, 39, 52, 65 and 78.
##
## Awake. A waiting holder's credit grows by at least 1 and is stored
## through LiquidState.set_particle; word 14 is a motion word (design
## 6.1), so the store sets the changed flag and a pool with a passage
## pending is awake until it has passed. Nothing sets the flag by hand.
##
## The exchange share's cap (share_cap): in such a pair an exchange
## share's amount, after S12's pace, is held to FRAC_ONE * g / POS_ONE, g
## of its two classes: the amount a full cell passes in a substep at the
## pace (80_896 q for mercury in water). LiqSettleShare applies it and
## marks both keys paced.
##
## Bounds (N9; each a named predicate, asserted where its value is
## formed: the plan's decision 4). SINK_Q * (rho_h - rho_l) is under
## 2^14 by 2^20, under 2^34 (contrast_fits), divided by a class density,
## at least 2 (N8), and the quotient is at most SINK_Q. g * SHARE_PACE_Q
## is under 2^32 (rate_fits), divided by a positive word. FRAC_ONE * g is
## under 2^34 (cap_fits). A stored credit is -POS_ONE to POS_ONE
## (credit_fits, the state's own predicate: ruling R174), asserted where
## one is read (_stored), since the twin's 64 bits would hide what the
## device's word wraps in a state from another build or an edited save;
## LiquidState.set_particle asserts it where one is stored. A credit as
## accrued is under 2 * POS_ONE in magnitude (accrued_fits): a stored
## credit and one gain, at most POS_ONE + SINK_Q, and after paying at
## least -SINK_Q. The credit's mean at the boundary is not the stage's
## but its bound is N9's, so its predicate stands here with the others
## (the plan's decision 4): each of the merged credit's two products, a
## credit by an amount, is under 2^36 in magnitude (merge_product_fits,
## asserted in LiqMergeSplit._join, where they are formed).

const FRAC_ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
## N9's bounds on the contrast's product and on the cap's, on the
## rate's product, and on a merged credit's product.
const TWO_34 := 1 << 34
const TWO_32 := 1 << 32
const TWO_36 := 1 << 36

## Whether a paced candidate waited in this pair (a probe's count,
## LiqSettleTally.waits; no law reads it).
var waited := false

var _s: LiquidState
## The pair's upper cell, and whether its row is even.
var _cell: int
var _even: bool
## The live particles of the upper cell at the pair's start.
var _upper := PackedInt32Array()
## The pair's class densities, densest first, and for each class its
## amount over the pair's two cells and the largest viscosity_q among
## the substances of its live particles, as read at the pair's start.
var _rho := PackedInt64Array()
var _total := PackedInt64Array()
var _viscosity := PackedInt64Array()
## The holders of this pair: each mapped to its credit as accrued, and
## to its gain.
var _accrued := {}
var _gain := {}


static func gain(rho_h: int, rho_l: int, viscosity_q: int) -> int:
	## S18's rate of two classes, rho_h the denser, through a medium of
	## the given viscosity_q, in POS_ONE quanta a substep: SINK_Q * (rho_h
	## - rho_l) / rho_h, floored; then * SHARE_PACE_Q / viscosity_q,
	## floored, when the medium is thicker than SHARE_PACE_Q (S12's
	## fraction; a viscosity past it is positive, so the division needs no
	## shield); at least 1. Both products are asserted (N9).
	assert(LiqSettlePotential.class_fits(rho_h) and LiqSettlePotential.class_fits(rho_l) and rho_h > rho_l,
		"LiqSettleSink.gain: the two classes are not class densities, the first the denser (N8)")
	assert(LiquidMath.fits_i32(viscosity_q) and viscosity_q >= 0, "LiqSettleSink.gain: the viscosity is not a non-negative word")
	var contrast := LiquidConstants.SINK_Q * (rho_h - rho_l)
	assert(contrast_fits(contrast), "LiqSettleSink.gain: SINK_Q * (rho_h - rho_l) is not under 2^34 (N9)")
	var g := contrast / rho_h
	if LiqSettleShare.paces(viscosity_q):
		var product := g * LiquidConstants.SHARE_PACE_Q
		assert(rate_fits(product), "LiqSettleSink.gain: g * SHARE_PACE_Q is not under 2^32 (N9)")
		g = product / viscosity_q
	return maxi(1, g)


static func credit_fits(v: int) -> bool:
	## The guard of a stored sink credit (N9): -POS_ONE to POS_ONE, the
	## state's own predicate (ruling R174: the range's one statement).
	return LiquidState.credit_in_range(v)


static func contrast_fits(product: int) -> bool:
	## The guard of SINK_Q * (rho_h - rho_l) (N9): 0 or more and under
	## 2^34.
	return product >= 0 and product < TWO_34


static func rate_fits(product: int) -> bool:
	## The guard of g * SHARE_PACE_Q (N9): 0 or more and under 2^32.
	return product >= 0 and product < TWO_32


static func cap_fits(product: int) -> bool:
	## The guard of FRAC_ONE * g (N9): 0 or more and under 2^34.
	return product >= 0 and product < TWO_34


static func accrued_fits(v: int) -> bool:
	## The guard of a credit as accrued (N9): under 2 * POS_ONE in
	## magnitude.
	return v > -2 * POS_ONE and v < 2 * POS_ONE


static func merge_product_fits(product: int) -> bool:
	## The guard of a merged credit's product, a credit by an amount, at
	## a merge or a mend of the boundary (N9; LiqMergeSplit._join): under
	## 2^36 in magnitude. The design counts a credit of POS_ONE by an
	## amount of a cell; a join's two amounts sum to at most SIZE_MAX_Q,
	## so a product is at most POS_ONE * (SIZE_MAX_Q - 1), under 2^34.
	return product > -TWO_36 and product < TWO_36


static func holder_of(pair: LiqSettlePair, best: LiqSettleChoice) -> int:
	## The holder of the candidate that stands in best on the pair as it
	## stands, before it is applied; -1 when the candidate is not paced:
	## the pair has no pace, the candidate lowers compression, or it is a
	## move, a share or an exchange share. A swap, an exchange or an
	## exchange with change that stands at dcomp = 0 descends, so it is
	## paced and was due. The holder is the upper cell's particle in it
	## (S18): the swap's particle of a; the single particle of an exchange
	## or of an exchange with change that leaves a; and when the single
	## particle leaves b, the first of the group that crosses back
	## (LiqSettleWhole.group, the walk's own order), or, when nothing
	## crosses back whole (an exchange with change whose walk passed at
	## its first particle: m is the count that crosses back, 0), the giver
	## j_m.
	if pair.sink == null or best.dcomp != 0:
		return -1
	if best.kind == LiqSettleChoice.SWAP:
		return best.i
	if best.kind != LiqSettleChoice.EXCHANGE and best.kind != LiqSettleChoice.CHANGE:
		return -1
	if best.dir == 0:
		return best.i
	if best.m >= 1:
		return LiqSettleWhole.group(pair, 0, best.klass, best.m)[0]
	assert(best.kind == LiqSettleChoice.CHANGE, "LiqSettleSink.holder_of: an exchange from below names no particle of its group")
	return best.giver


func _init(pair: LiqSettlePair, s: LiquidState) -> void:
	## Reads, at the start of a vertical pair of more than one class
	## (asserted) whose state is s: the upper cell and its row's parity,
	## the upper cell's live particles, the pair's classes, and for each
	## class its amount over the two cells and the largest viscosity_q
	## among the substances of its live particles. The pair has formed
	## its lists, classes and sums.
	assert(not pair.horizontal and pair.rho.size() > 1, "LiqSettleSink: the pace is of a vertical pair of more than one class (S18)")
	_s = s
	_cell = pair.a
	_even = (pair.a / s.width) % 2 == 0
	_upper = pair.members(0)
	_rho = pair.rho
	_total.resize(_rho.size())
	_viscosity.resize(_rho.size())
	for k in range(_rho.size()):
		_total[k] = pair.sums_a[k] + pair.sums_b[k]
	for side in range(2):
		for i in pair.members(side):
			var k := pair.class_at(i)
			_viscosity[k] = maxi(_viscosity[k], s.substance_viscosity[s.particle(i, LiquidConstants.W_SUBSTANCE)])


func gain_of(k1: int, k2: int) -> int:
	## S18's rate for a candidate of the two classes k1 and k2, named by
	## their index into the pair's classes, in either order: gain of the
	## denser and the lighter through the medium, the class of the two
	## with the larger amount in the pair's two cells, the more viscous on
	## a tie (the header).
	assert(k1 != k2 and k1 >= 0 and k2 >= 0 and k1 < _rho.size() and k2 < _rho.size(), "LiqSettleSink.gain_of: not two classes of the pair")
	var h := mini(k1, k2)
	var l := maxi(k1, k2)
	var v := _viscosity[h] if _total[h] > _total[l] else _viscosity[l]
	if _total[h] == _total[l]:
		v = maxi(_viscosity[h], _viscosity[l])
	return gain(_rho[h], _rho[l], v)


func due(holder: int, k1: int, k2: int) -> bool:
	## Whether the paced candidate of the classes k1 and k2 whose holder
	## is the given particle, live and in the upper cell (asserted), is a
	## candidate now. The first valuation of a holder in the pair adds
	## this candidate's gain to its stored credit and keeps both; every
	## later one reads the accrued figure. True when the accrued credit is
	## at least POS_ONE; false marks the pair waited.
	assert(_s.cell_of_particle(holder) == _cell and _s.particle(holder, LiquidConstants.W_AMOUNT) > 0,
		"LiqSettleSink.due: the holder is not a live particle of the pair's upper cell (S18)")
	if not _accrued.has(holder):
		var g := gain_of(k1, k2)
		var accrued := _stored(holder) + g
		assert(accrued_fits(accrued), "LiqSettleSink.due: a credit as accrued is not under 2 * POS_ONE (N9)")
		_accrued[holder] = accrued
		_gain[holder] = g
	var credit: int = _accrued[holder]
	if credit >= POS_ONE:
		return true
	waited = true
	return false


func pay(holder: int) -> void:
	## The holder of a paced candidate that is taken pays: POS_ONE, and
	## its gain as well when the pair's upper row is even. It held a paced
	## candidate in this pair and is due (both asserted).
	assert(_accrued.has(holder), "LiqSettleSink.pay: a particle pays that held no paced candidate in this pair")
	var credit: int = _accrued[holder]
	assert(credit >= POS_ONE, "LiqSettleSink.pay: a holder pays that is not due (S18)")
	credit -= POS_ONE
	if _even:
		var ahead: int = _gain[holder]
		credit -= ahead
	assert(accrued_fits(credit), "LiqSettleSink.pay: a credit as accrued is not under 2 * POS_ONE (N9)")
	_accrued[holder] = credit


func share_cap(k1: int, k2: int) -> int:
	## S18's cap on an exchange share of the classes k1 and k2 in this
	## pair: FRAC_ONE * g / POS_ONE, g their gain (gain_of): the amount a
	## full cell passes in a substep at the pace. The product is asserted
	## (N9).
	var product := FRAC_ONE * gain_of(k1, k2)
	assert(cap_fits(product), "LiqSettleSink.share_cap: FRAC_ONE * g is not under 2^34 (N9)")
	return product / POS_ONE


func finish() -> void:
	## The pair's end: each holder's accrued credit is stored, held to
	## -POS_ONE and POS_ONE, and every particle that was live in the upper
	## cell at the pair's start and was no holder is stored 0. The stores
	## go through LiquidState.set_particle, which asserts the range and
	## sets the changed flag where the word differs.
	for holder: int in _accrued:
		var credit: int = _accrued[holder]
		_s.set_particle(holder, LiquidConstants.W_SINK_CREDIT, clampi(credit, -POS_ONE, POS_ONE))
	for i in _upper:
		if not _accrued.has(i):
			_s.set_particle(i, LiquidConstants.W_SINK_CREDIT, 0)


func _stored(i: int) -> int:
	## Particle i's stored sink credit, asserted in its range where it is
	## read (N9; the plan's Review Focus).
	var credit := _s.particle(i, LiquidConstants.W_SINK_CREDIT)
	assert(credit_fits(credit), "LiqSettleSink: a stored sink credit is outside -POS_ONE to POS_ONE (N9)")
	return credit
