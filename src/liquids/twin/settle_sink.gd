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
## ruling R183). This class holds the rate of two classes and the cap
## it sets on a share; who holds a credit, when a passage is due, who
## pays and what is stored are the flat law's (settling amendment 3 of
## 2026-12-26, S30: LiqSettlePlan marks the holders and writes their
## gain, LiqSettleDeliver reads who is due, LiqSettleApply accrues,
## pays and stores). The first law's holders and its accrual in the
## pair (holder_of, due, pay, finish) left with that law (amendment 3,
## Task F6).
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
## quanta, from -POS_ONE to POS_ONE. Every cell above the grid's last
## row is an upper cell in exactly one vertical phase a substep, so a
## waiting holder gains g a substep and passes a row every POS_ONE / g
## substeps: mercury in water at substeps 13, 26, 39, 52, 65 and 78.
##
## Awake. A waiting holder's credit grows by at least 1 and is stored
## through LiquidState.set_particle; word 14 is a motion word (design
## 6.1), so the store sets the changed flag and a pool with a passage
## pending is awake until it has passed. Nothing sets the flag by hand.
##
## The share's cap (share_cap): in such a pair a share of an exchange,
## after S12's pace, is held to FRAC_ONE * g / POS_ONE, g of its two
## classes: the amount a full cell passes in a substep at the pace
## (80_896 q for mercury in water). LiqSettlePlan applies it.
##
## Bounds (N9; each a named predicate, asserted where its value is
## formed: the plan's decision 4). SINK_Q * (rho_h - rho_l) is under
## 2^14 by 2^20, under 2^34 (contrast_fits), divided by a class density,
## at least 2 (N8), and the quotient is at most SINK_Q. g * SHARE_PACE_Q
## is under 2^32 (rate_fits), divided by a positive word. FRAC_ONE * g is
## under 2^34 (cap_fits). A stored credit is -POS_ONE to POS_ONE
## (credit_fits, the state's own predicate: ruling R174), asserted where
## one is read (LiqSettleApply.run_particle), since the twin's 64 bits
## would hide what the device's word wraps in a state from another build
## or an edited save; LiquidState.set_particle asserts it where one is
## stored. The credit's mean at the boundary is not the stage's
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

## The pair's class densities, densest first, and for each class its
## amount over the pair's two cells and the largest viscosity_q among
## the substances of its live particles, as read at the pair's start.
var _rho := PackedInt64Array()
var _total := PackedInt64Array()
var _viscosity := PackedInt64Array()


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


static func merge_product_fits(product: int) -> bool:
	## The guard of a merged credit's product, a credit by an amount, at
	## a merge or a mend of the boundary (N9; LiqMergeSplit._join): under
	## 2^36 in magnitude. The design counts a credit of POS_ONE by an
	## amount of a cell; a join's two amounts sum to at most SIZE_MAX_Q,
	## so a product is at most POS_ONE * (SIZE_MAX_Q - 1), under 2^34.
	return product > -TWO_36 and product < TWO_36


func _init(pair: LiqSettlePair, s: LiquidState) -> void:
	## Reads, at the start of a vertical pair of more than one class
	## (asserted) whose state is s: the pair's classes, and for each
	## class its amount over the two cells and the largest viscosity_q
	## among the substances of its live particles. The pair has formed
	## its lists, classes and sums.
	assert(not pair.horizontal and pair.rho.size() > 1, "LiqSettleSink: the pace is of a vertical pair of more than one class (S18)")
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


func share_cap(k1: int, k2: int) -> int:
	## S18's cap on an exchange share of the classes k1 and k2 in this
	## pair: FRAC_ONE * g / POS_ONE, g their gain (gain_of): the amount a
	## full cell passes in a substep at the pace. The product is asserted
	## (N9).
	var product := FRAC_ONE * gain_of(k1, k2)
	assert(cap_fits(product), "LiqSettleSink.share_cap: FRAC_ONE * g is not under 2^34 (N9)")
	return product / POS_ONE
