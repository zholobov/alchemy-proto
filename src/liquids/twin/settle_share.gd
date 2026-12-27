class_name LiqSettleShare
extends RefCounted
## The share's pace, S12 (settling design 2026-11-23, 6.6 and 7.3's N6;
## plan Task 6): static and without state. A liquid thicker than
## SHARE_PACE_Q shares a fraction of the amount it would pass, K / v of
## it, v = max(1, viscosity_q) and K = SHARE_PACE_Q (mercury's viscosity:
## mercury and anything thinner pass the whole of it), at least one
## quantum, so a thick liquid levels over several substeps and not in
## one. The flat law reads it where it forms a share: a single
## transfer's share by the giver's substance, an exchange's two shares
## by the more viscous of the two givers (LiqSettlePlan; amendment 3 of
## 2026-12-26, S27 and S29). The sink pace's rate reads the same
## predicate (LiqSettleSink.gain).
##
## The shares and the exchange shares of the stage's first law (S10 to
## S15: their builders shares and exchange_shares, their ways of
## applying take and take_exchange, the paced keys) left with that law
## (amendment 3, Task F6).


static func paces(viscosity_q: int) -> bool:
	## S12: whether a liquid of the given viscosity_q shares a fraction of
	## its optimum: v = max(1, viscosity_q) above SHARE_PACE_Q. Mercury,
	## at SHARE_PACE_Q, is not paced.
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
	assert(LiqSettlePotential.pace_product_fits(product), "LiqSettleShare.paced_amount: |t| * SHARE_PACE_Q is not under 2^39 (N6)")
	return signi(t) * maxi(1, product / maxi(1, viscosity_q))
