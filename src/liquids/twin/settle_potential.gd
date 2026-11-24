class_name LiqSettlePotential
extends RefCounted
## The arithmetic of the settle stage, stage 14b (settling design
## 2026-11-23, 6.4's S6, 6.5's S13, 6.7's S15, the scales of 7.2 and the
## bounds of 7.3; plan Tasks 2 and 7): static and without state,
## functions of a few integers and of two cells' class sums. Every later
## class of the stage values its candidates by these and by nothing
## else.
##
## The potential (S6). A pair of neighbouring cells, a and b (a the left
## cell of a horizontal pair or the upper cell of a vertical one), has one
## potential of two terms, compared in this order:
##
##   compression  comp  = e * e + e * w,  e = max(0, F - FRAC_ONE),
##                                        w = SETTLE_PV_W * max(0, p)
##   gravity      grav2 = sum over k of rho_k * s_k * (2 * hh + 2 * b_k + s_k)
##
## summed over the two cells, with F a cell's fill (the exact sum of its
## live amounts), p this substep's stage 8 pressure at the cell, s_k the
## amount of class k in the cell, b_k the amount of the denser classes
## (the cell's classes stand stacked densest first) and hh the cell's
## height over the pair's lower cell, FRAC_ONE for cell a of a vertical
## pair and 0 otherwise. e * e spreads an excess evenly; e * w is
## pressure-volume work, so an excess passes toward the lower pressure
## with no direction written into the law; grav2 is twice the gravity
## potential with g left out. A class is density_q >> SETTLE_RHO_SHIFT
## (class_of), and class densities and class sums are PackedInt64Arrays
## indexed by class, densest first.
##
## The potential is compared by its change and never formed whole (6.4).
## A candidate is one or two transfers of one class's amount across the
## face. When class k's amount in a cell changes by x (negative: it
## leaves) the cell's grav2 changes by exactly
##
##   x * (D + rho_k * x),  D = rho_k * (2 * hh + 2 * b_k + 2 * s_k) + 2 * L_k
##
## with L_k the sum of rho_j * s_j over the lighter classes j > k (grav2
## is quadratic in s_k with second derivative 2 * rho_k, and raising s_k
## lifts every lighter class): slope is D and cell_change the change.
## transfer is td, the change of both cells for t of class k passing a to
## b (negative: b to a), and transfer_pair two transfers, the second
## valued on the sums as the first left them. A cell's compression
## changes by (e' - e) * (e' + e + w), e' its excess after the candidate
## (comp_change). A candidate's value is the pair (dcomp, dgrav), each an
## exact integer, and less is their strict lexicographic order.
##
## The optimum (S13) is the amount of one class a share would pass,
## signed, a to b positive: with A = F_a - FRAC_ONE and B = F_b -
## FRAC_ONE, compression first (when A + B <= 0 every t in [A, -B] leaves
## no cell over a cell, and that is the interval; else the term is least
## at t_c = (2 * (A - B) + w_a - w_b) / 4 held in [-B, A], and the
## interval is that point), gravity second (t_g = (D_a - D_b) / (4 *
## rho_k), held in the interval). Every division truncates toward 0, by
## orientation (liquids B5, LiquidMath.div_oriented_i64): less passes and
## the remainder stays with the giver.
##
## The exchange share (6.7's S15; plan Task 7). When t of class k1 passes
## a to b and t of another class k2 passes b to a, both fills stand and
## grav2 changes by g * t + h * t * t exactly. xshare_gh forms g and h
## from the exact changes at t = 1 and t = 2, as measured;
## xshare_gh_closed from the slopes as the pair stands, g = (D_b(k1) -
## D_a(k1)) - (D_b(k2) - D_a(k2)) and h = 2 * |rho(k1) - rho(k2)|, the
## form the device takes; a unit test holds the two equal. xshare_amount
## is the amount that leaves the change least, held to what the
## particles allow: 0 when g >= 0, else min(t_max, -g / (2 * h)),
## truncated.
##
## Bounds (7.3). The GPU forms every intermediate as one product of two
## words held in two words or as a 64-by-32 division, and the stage's
## values stay under 2^62 in magnitude so that a sum of two fits a signed
## two-word value. The twin's int would hide what two words cannot hold,
## so each bound is a named predicate here, asserted where its value is
## formed and driven at its edge by a range row
## (tests/unit/test_liquid_settle_potential.gd; the manner of
## LiqViscosity.weight_fits):
##   N2  comp_change: |e' - e| is at most a particle, 2^20 (net_fits), and
##       e' + e + w is under 2^40 (fits_40) for every fill and pressure a
##       word holds, so the product is under 2^60;
##   N3  optimum: the compression point's numerator is under 2^40
##       (fits_40); it is held between -4 * B and 4 * A before it is
##       divided by 4, which gives the number the design's "divided,
##       then held in [-B, A]" gives (the truncation is monotone and
##       exact at both ends) and keeps the quotient a word, as
##       div_oriented_i64 asserts and as the GPU's 64-by-32 division
##       needs, at any pressure: the numerator's quarter alone passes
##       2^37;
##   N4  slope: D is at most 2 * rho_k * (hh + F), under 2^53 for a word
##       fill (slope_fits), and t_g is under (hh + F) / 2, a word;
##   N5  cell_change: under the open guard (guard_open, formed at the
##       start of each pass by the stage) every gravity change is under
##       2^62; the product is checked before it is formed
##       (product_fits_62), since past 2^63 it would wrap and pass a
##       check of the result; a transfer's two cells change with opposite
##       signs, so td is under 2^62 (fits_62) and two transfers under
##       2^63. When the guard is closed the pass forms no gravity: the
##       stage reads every gravity change as 0 and optimum's t_g as 0
##       (its gravity argument false);
##   N8  class_of: a class density is 2 to 2^20 - 1 for every density_q
##       the table check admits (class_fits), so no division by one
##       needs a shield.
## And the predicates of the bounds whose values other classes of the
## stage form (the plan's decision 4: one statement a bound, here):
##   N1  fill_fits: a fill is a positive signed word; LiqSettlePair
##       asserts it of every fill it forms, and guard_open of the fill
##       it is handed (ruling R181);
##   N6  pace_product_fits: the share's pace forms |t| * SHARE_PACE_Q
##       under 2^39 (LiqSettleShare.paced_amount asserts it);
##   N7  the exchange share: E(1), E(2) and g are under 2^55 (fits_55)
##       and h is 1 to 2^21 - 1 (xshare_h_fits), asserted where each is
##       formed; the quotient -g / (2 * h) is compared with t_max as |g|
##       >= 2 * h * t_max, a product under 2^42, before it is formed, so
##       that what is divided has a quotient under t_max, a word.
## The fills, class sums and amounts handed in are those the stage forms
## over its lists and asserts as words (N1). Nothing here reads or writes
## a state, and nothing writes an argument but transfer_pair, which works
## its first transfer into the two arrays and takes it out again before
## it returns.

const FRAC_ONE := FixedMath.FRAC_ONE
## The ends of a class density (N8, design 7.2): density_q runs from 131
## to 67_108_863, so density_q >> 6 runs from 2 to 1_048_575.
const RHO_MIN := 2
const RHO_END := 1 << 20
## N2's and N3's bound on a sum of excesses and weights, N4's on a slope
## and the bound of every value of the stage (7.3).
const TWO_40 := 1 << 40
const TWO_53 := 1 << 53
const TWO_62 := 1 << 62
## N6's bound on the pace's product, N7's on an exchange share's h and on
## its gravity figures.
const TWO_39 := 1 << 39
const TWO_21 := 1 << 21
const TWO_55 := 1 << 55
## N5's guard: ((P >> GUARD_SHIFT) + 1) * m < GUARD_LIMIT. A gravity
## change is under 4 * P * m, and 4 * 2^20 * 2^40 = 2^62.
const GUARD_SHIFT := 20
const GUARD_LIMIT := 1 << 40


static func class_of(density_q: int) -> int:
	## A substance's class, density_q >> SETTLE_RHO_SHIFT (S3): mercury
	## 221_184, water 16_384, steam 9, the table's floor 131 gives 2. Two
	## substances whose density_q agree above their low 6 bits are one
	## class. The class is asserted in N8's range, 2 to 2^20 - 1.
	var rho := density_q >> LiquidConstants.SETTLE_RHO_SHIFT
	assert(class_fits(rho), "LiqSettlePotential.class_of: the class density is not 2 to 2^20 - 1 (N8)")
	return rho


static func class_fits(rho: int) -> bool:
	## The guard of a class density (N8): at least 2, so that it divides
	## without a shield, and under 2^20, so that its product with an
	## amount is under 2^40.
	return rho >= RHO_MIN and rho < RHO_END


static func excess(fill: int) -> int:
	## S6's e: what a cell holds over a cell, max(0, F - FRAC_ONE).
	return maxi(0, fill - FRAC_ONE)


static func weight(p: int) -> int:
	## S6's w for a cell's stage 8 pressure p, a signed word: SETTLE_PV_W *
	## max(0, p), at most 256 * (2^31 - 1), under 2^39 (design 7.2). A
	## negative pressure reads as 0.
	assert(LiquidMath.fits_i32(p), "LiqSettlePotential.weight: the pressure is not a signed word")
	return LiquidConstants.SETTLE_PV_W * maxi(0, p)


static func comp_change(fill: int, fill_after: int, w: int) -> int:
	## The change of one cell's compression term when its fill goes from
	## fill to fill_after under the weight w: (e' - e) * (e' + e + w),
	## which is (e' * e' + e' * w) - (e * e + e * w) in one product (N2).
	## The first factor is at most the net amount a candidate carries
	## across, a particle; the second is under 2^32 + 2^39 for word fills
	## and a word pressure; both are asserted before the product, which is
	## then under 2^60.
	assert(w >= 0, "LiqSettlePotential.comp_change: a negative weight")
	var e := excess(fill)
	var e_after := excess(fill_after)
	var net := e_after - e
	var span := e_after + e + w
	assert(net_fits(net), "LiqSettlePotential.comp_change: the excess changes by more than a particle, 2^20 (N2)")
	assert(fits_40(span), "LiqSettlePotential.comp_change: e' + e + w is not under 2^40 (N2)")
	return net * span


static func net_fits(net: int) -> bool:
	## The guard of N2's first factor: a candidate changes a cell's excess
	## by at most the net amount it carries across the face, and that is
	## at most a particle, FRAC_ONE (R75), either way.
	return net >= -FRAC_ONE and net <= FRAC_ONE


static func fits_40(v: int) -> bool:
	## The guard of N2's second factor and of N3's numerator: a magnitude
	## under 2^40.
	return v > -TWO_40 and v < TWO_40


static func slope(rho: PackedInt64Array, sums: PackedInt64Array, k: int, hh: int) -> int:
	## S6's D of class k in a cell holding sums at the height hh (0 or
	## FRAC_ONE): rho_k * (2 * hh + 2 * b_k + 2 * s_k) + 2 * L_k, with b_k
	## the amount of the denser classes, which class k stands on, and L_k
	## the sum of rho_j * s_j over the lighter classes, which class k
	## lifts. Every term is a product of a class density, under 2^20, by a
	## sum of the cell's amounts, at most twice a word fill and a cell,
	## and D, at most 2 * rho_k * (hh + F), is asserted under 2^53 (N4).
	assert(rho.size() == sums.size(), "LiqSettlePotential.slope: the densities and the sums are not of one length")
	assert(hh == 0 or hh == FRAC_ONE, "LiqSettlePotential.slope: the height is not 0 or FRAC_ONE")
	var below := 0
	for j in range(k):
		below += sums[j]
	var lifted := 0
	for j in range(k + 1, sums.size()):
		lifted += rho[j] * sums[j]
	var d := rho[k] * (2 * hh + 2 * below + 2 * sums[k]) + 2 * lifted
	assert(slope_fits(d), "LiqSettlePotential.slope: D is not 0 to 2^53 - 1 (N4)")
	return d


static func slope_fits(d: int) -> bool:
	## The guard of a slope (N4): never negative, and under 2^53.
	return d >= 0 and d < TWO_53


static func cell_change(rho: PackedInt64Array, sums: PackedInt64Array, k: int, x: int, hh: int) -> int:
	## The exact change of a cell's grav2 when its amount of class k
	## changes by x (negative: it leaves; never more than the cell holds):
	## x * (D + rho_k * x). D + rho_k * x is at least rho_k * s_k and so
	## never negative: the change has the sign of x. Its magnitude is at
	## most |x| * 2 * rho_k * (hh + F*), F* the larger of the cell's fill
	## before and after, which the open guard keeps under 2^62 (N5); the
	## factors are asserted to give such a product before it is formed.
	assert(sums[k] + x >= 0, "LiqSettlePotential.cell_change: more of a class leaves than the cell holds")
	var inner := slope(rho, sums, k, hh) + rho[k] * x
	assert(product_fits_62(x, inner), "LiqSettlePotential.cell_change: the gravity change is not under 2^62 (N5: was the guard open?)")
	return x * inner


static func product_fits_62(a: int, b: int) -> bool:
	## Whether a * b is under 2^62 in magnitude, answered without forming
	## it: |b| <= (2^62 - 1) / |a|. A product past 2^63 wraps in an int and
	## could pass fits_62.
	if a == 0:
		return true
	return absi(b) <= (TWO_62 - 1) / absi(a)


static func transfer(rho: PackedInt64Array, sums_a: PackedInt64Array, sums_b: PackedInt64Array, k: int, t: int, hh_a: int) -> int:
	## S6's td(k, t): the change of the pair's grav2 when t of class k
	## passes from cell a, at the height hh_a, to cell b, at the height 0
	## (negative t: from b to a). The two cells change with opposite
	## signs, so the sum is under 2^62 when each is (N5; asserted). The
	## arrays are read and not written.
	var td := cell_change(rho, sums_a, k, -t, hh_a) + cell_change(rho, sums_b, k, t, 0)
	assert(fits_62(td), "LiqSettlePotential.transfer: td is not under 2^62 (N5)")
	return td


static func transfer_pair(rho: PackedInt64Array, sums_a: PackedInt64Array, sums_b: PackedInt64Array, k1: int, t1: int, k2: int, t2: int,
		hh_a: int) -> int:
	## The value of a candidate of two transfers (a swap, an exchange, an
	## exchange with change, an exchange share): td(k1, t1) and then
	## td(k2, t2) on the class sums as the first left them, the sum of two
	## values under 2^62 and so under 2^63 (N5). The first transfer is
	## worked into the two arrays for the second's valuing and taken out
	## again before the return: they come back as they were handed in.
	var first := transfer(rho, sums_a, sums_b, k1, t1, hh_a)
	sums_a[k1] -= t1
	sums_b[k1] += t1
	var second := transfer(rho, sums_a, sums_b, k2, t2, hh_a)
	sums_a[k1] += t1
	sums_b[k1] -= t1
	return first + second


static func optimum(rho: PackedInt64Array, sums_a: PackedInt64Array, sums_b: PackedInt64Array, k: int, fill_a: int, fill_b: int,
		w_a: int, w_b: int, hh_a: int, gravity: bool) -> int:
	## S13's t*: the amount of class k whose passing a to b (negative: b
	## to a) leaves the pair's potential least, for cells at the fills
	## fill_a and fill_b under the weights w_a and w_b. Compression first:
	## with A + B <= 0 the interval is [A, -B], every t that leaves no cell
	## over a cell; else it is the one point t_c = (2 * (A - B) + w_a -
	## w_b) / 4 held in [-B, A]. The numerator is asserted under 2^40 (N3)
	## and held between -4 * B and 4 * A before the division: the same
	## point, and a quotient that is a word at any pressure (the header).
	## Gravity second: t_g = (D_a - D_b) / (4 * rho_k) held in the
	## interval, a word by N4. With gravity false, the closed guard of N5,
	## no slope is formed and t_g reads 0. Both divisions truncate toward
	## 0 (B5).
	var a := fill_a - FRAC_ONE
	var b := fill_b - FRAC_ONE
	var low := a
	var high := -b
	if a + b > 0:
		var numerator := 2 * (a - b) + w_a - w_b
		assert(fits_40(numerator), "LiqSettlePotential.optimum: 2 * (A - B) + w_a - w_b is not under 2^40 (N3)")
		low = LiquidMath.div_oriented_i64(clampi(numerator, -4 * b, 4 * a), 4)
		high = low
	if not gravity:
		return clampi(0, low, high)
	var t_g := LiquidMath.div_oriented_i64(slope(rho, sums_a, k, hh_a) - slope(rho, sums_b, k, 0), 4 * rho[k])
	return clampi(t_g, low, high)


static func guard_open(x_hi: int, rho_hi: int, f_hi: int) -> bool:
	## N5's gravity guard, formed by the stage at the start of each pass
	## from the largest live amount in the pair, x_hi, the pair's densest
	## class, rho_hi, and the larger of the two fills, f_hi: with P =
	## rho_hi * x_hi (one product, under 2^40) and m = FRAC_ONE + f_hi +
	## x_hi, the pass forms gravity only when ((P >> 20) + 1) * m < 2^40
	## (one more product, under 2^53). Then P * m is under 2^60, and a
	## transfer being at most 2 * x_hi into a fill of at most f_hi + x_hi,
	## every gravity change is under 4 * P * m, under 2^62. Where it
	## closes: a whole cell's particle of mercury from a fill of 2.74
	## cells, a quarter-cell one from 17.7.
	assert(x_hi >= 0 and x_hi <= FRAC_ONE, "LiqSettlePotential.guard_open: the largest amount is not 0 to FRAC_ONE")
	assert(class_fits(rho_hi), "LiqSettlePotential.guard_open: the class density is not 2 to 2^20 - 1 (N8)")
	assert(fill_fits(f_hi), "LiqSettlePotential.guard_open: the fill is not a positive signed word (N1)")
	var p := rho_hi * x_hi
	var m := FRAC_ONE + f_hi + x_hi
	return ((p >> GUARD_SHIFT) + 1) * m < GUARD_LIMIT


static func less(dcomp: int, dgrav: int, best_dcomp: int, best_dgrav: int) -> bool:
	## S6's order: whether the value (dcomp, dgrav) is strictly under
	## (best_dcomp, best_dgrav), compression first and gravity between
	## equal compressions. An equal pair is not less (S7: ties go to the
	## first candidate).
	return dcomp < best_dcomp or (dcomp == best_dcomp and dgrav < best_dgrav)


static func fits_62(v: int) -> bool:
	## The guard of a value of the stage (7.3): a magnitude under 2^62, so
	## that a sum of two fits a signed two-word value.
	return v > -TWO_62 and v < TWO_62


static func fill_fits(fill: int) -> bool:
	## The guard of a fill (N1): a positive signed word, 0 to 2^31 - 1.
	## N1's one statement (ruling R181): guard_open asserts it of the fill
	## it is handed, and LiqSettlePair of every fill it forms.
	return fill >= 0 and LiquidMath.fits_i32(fill)


static func pace_product_fits(product: int) -> bool:
	## The guard of the pace's product, |t| * SHARE_PACE_Q (N6): 0 to 2^39
	## - 1. LiqSettleShare.paced_amount asserts it where it forms the
	## product.
	return product >= 0 and product < TWO_39


static func xshare_gh(rho: PackedInt64Array, sums_a: PackedInt64Array, sums_b: PackedInt64Array, k1: int, k2: int,
		hh_a: int) -> PackedInt64Array:
	## S15's [g, h] as built: the change of the pair's grav2 when t of
	## class k1 passes a to b and t of class k2 passes b to a is g * t + h
	## * t * t exactly, and g and h are taken from its exact values at t =
	## 1 and t = 2, E(t) = transfer_pair(k1, t, k2, -t): h = (E(2) - 2 *
	## E(1)) / 2 and g = E(1) - h (E(2) - 2 * E(1) is 2 * h, so the
	## division is exact). The two classes differ (asserted), a holds two
	## quanta of class k1 and b two of class k2 (cell_change asserts that
	## no more leaves a cell than it holds: the caller's t_max is at least
	## 2), and the guard of N5 is open. Bounds (N7): g is a difference of
	## two differences of slopes (the closed form), and a slope is at most
	## 2 * rho * (hh + F) for a word fill F (N4, N1), under 2^52 + 2^41, so
	## |g| is under 2^54; E(1) = g + h and E(2) = 2 * g + 4 * h are then
	## under 2^55 (asserted, as g is), and h is positive and under 2^21
	## (asserted). The arrays come back as they were handed in.
	assert(k1 != k2, "LiqSettlePotential.xshare_gh: an exchange share of one class")
	var e1 := transfer_pair(rho, sums_a, sums_b, k1, 1, k2, -1, hh_a)
	var e2 := transfer_pair(rho, sums_a, sums_b, k1, 2, k2, -2, hh_a)
	assert(fits_55(e1) and fits_55(e2), "LiqSettlePotential.xshare_gh: E(1) or E(2) is not under 2^55 (N7)")
	var h := (e2 - 2 * e1) / 2
	var g := e1 - h
	assert(fits_55(g) and xshare_h_fits(h), "LiqSettlePotential.xshare_gh: g is not under 2^55 or h is not 1 to 2^21 - 1 (N7)")
	return PackedInt64Array([g, h])


static func xshare_gh_closed(rho: PackedInt64Array, sums_a: PackedInt64Array, sums_b: PackedInt64Array, k1: int, k2: int,
		hh_a: int) -> PackedInt64Array:
	## S15's [g, h] in closed form, the form the device takes (the plan's
	## decision 3; a unit test holds the two forms equal): with D the
	## slopes as the pair stands, g = (D_b(k1) - D_a(k1)) - (D_b(k2) -
	## D_a(k2)) and h = 2 * |rho(k1) - rho(k2)|, positive whenever the
	## classes differ (asserted). Why: td(k, t) = t * (D_b(k) - D_a(k)) + 2
	## * rho_k * t * t; the second transfer is valued on the sums the first
	## left, where D_b(k2) - D_a(k2) has grown by 4 * t times the lighter
	## of the two classes' densities (class k1 stands under k2 in both
	## cells, or is lifted by it), which leaves t * t times 2 * rho_k1 + 2
	## * rho_k2 - 4 * min(rho_k1, rho_k2). Each slope is 0 to 2^53 - 1
	## (N4), so g is under 2^55 (asserted with h's range, N7).
	assert(k1 != k2, "LiqSettlePotential.xshare_gh_closed: an exchange share of one class")
	var g := (slope(rho, sums_b, k1, 0) - slope(rho, sums_a, k1, hh_a)) - (slope(rho, sums_b, k2, 0) - slope(rho, sums_a, k2, hh_a))
	var h := 2 * absi(rho[k1] - rho[k2])
	assert(fits_55(g) and xshare_h_fits(h), "LiqSettlePotential.xshare_gh_closed: g is not under 2^55 or h is not 1 to 2^21 - 1 (N7)")
	return PackedInt64Array([g, h])


static func xshare_amount(g: int, h: int, t_max: int) -> int:
	## S15's amount for an exchange share of the given g and h whose
	## particles allow t_max at most: 0 when g >= 0 (the exchange lowers
	## nothing at any amount, h being positive), else min(t_max, -g / (2 *
	## h)), the amount that leaves g * t + h * t * t least, truncated (B5:
	## less passes). The quotient is compared with t_max as |g| >= 2 * h *
	## t_max before it is formed (N7): 2 * h is under 2^22 and t_max at
	## most a particle, 2^20, so the product is under 2^42, and the
	## quotient that is formed is under t_max, a word, whatever g is.
	assert(fits_55(g) and xshare_h_fits(h), "LiqSettlePotential.xshare_amount: g is not under 2^55 or h is not 1 to 2^21 - 1 (N7)")
	assert(t_max >= 0 and t_max <= FRAC_ONE, "LiqSettlePotential.xshare_amount: t_max is not 0 to FRAC_ONE")
	if g >= 0:
		return 0
	var twice := 2 * h
	if -g >= twice * t_max:
		return t_max
	return -g / twice


static func fits_55(v: int) -> bool:
	## The guard of an exchange share's gravity figures, E(1), E(2) and g
	## (N7): a magnitude under 2^55.
	return v > -TWO_55 and v < TWO_55


static func xshare_h_fits(h: int) -> bool:
	## The guard of an exchange share's h (N7): positive, so that 2 * h
	## divides, and under 2^21, so that 2 * h is under 2^22. The table's
	## classes give at most 2 * (2^20 - 1 - 2).
	return h > 0 and h < TWO_21
