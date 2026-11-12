class_name FixedMath
extends RefCounted
## Scale constants and integer helpers for the cell world's fixed-point
## arithmetic (exact arithmetic design 2026-10-20, sections 4 and 5). Every
## body here is integer-only over GDScript's 64-bit ints, which wrap silently;
## nothing in this file forms a non-integer value.

## Amounts, room, coverage and every dimensionless ratio: one full cell, or a
## ratio of one, is 2^20 (4.1).
const FRAC_SHIFT := 20
const FRAC_ONE := 1 << FRAC_SHIFT

## Energy: one cell of water warmed by one degree is 2^14 (4.1).
const ENERGY_SHIFT := 14
const ENERGY_ONE := 1 << ENERGY_SHIFT

## Temperature, derived from energy and thermal mass and never state: one
## degree absolute is 2^16 (4.1, 4.2).
const TEMP_SHIFT := 16
const TEMP_ONE := 1 << TEMP_SHIFT

## Position, length and velocity: one cell, or one cell per tick, is 2^16 (4.1).
const POS_SHIFT := 16
const POS_ONE := 1 << POS_SHIFT

## Angle: one full turn is 2^16, so angles wrap for free (4.1).
const TURN_ONE := 1 << 16

## Ticks per second; rates in data are per second and a law divides by this (4.1).
const TICK_HZ := 10

## Parts per million, the unit ratios are authored in (4.5).
const PPM := 1_000_000

## FNV-1a 64 (P7): the offset basis 14695981039346656037 as a signed 64-bit
## int, and the prime.
const FNV_OFFSET := -3750763034362895579
const FNV_PRIME := 1099511628211

## SplitMix64 constants as signed 64-bit ints, because a hex literal above
## 2^63 - 1 does not parse: the golden gamma 0x9E3779B97F4A7C15 and the
## finaliser's two multipliers 0xBF58476D1CE4E5B9 and 0x94D049BB133111EB.
const _GOLDEN_GAMMA := -7046029254386353131
const _MIX_1 := -4658895280553007687
const _MIX_2 := -7723592293110705685
const _LOW_32 := 0xFFFFFFFF


## floor(a * b / c) for non-negative a and b and positive c (D4). The product
## is formed in 64 bits, so callers keep a * b below 2^63.
static func mul_div(a: int, b: int, c: int) -> int:
	return a * b / c


## floor(a * b / c) for non-negative a and b and positive c whatever the
## size of the product (D4 past 64 bits; rulings R65 and R135 of the
## liquids plan's ledger, 2026-11-12: an energy times the fine thermal mass
## of a liquid portion at its bound passes 63 bits). Where a * b fits 64
## signed bits the result is mul_div's own, a * b / c, so no figure that
## was exact moves: the wrapped product tells whether it fits, since for b
## above 0 it divides back to a exactly when nothing wrapped (a product
## that wrapped differs from the true one by a multiple of 2^64, more than
## any b can make up). Past that the quotient is formed without the
## product (_mul_div_long), whose two asserts say what the caller keeps:
## c at most 2^62 (long_operands_fit) and the quotient inside 63 bits
## (long_quotient_fits; a share, b at most c, always is: the quotient is
## at most a). "Floor" is true on that domain, a and b not negative: for
## a negative a whose product fits, the 64-bit road truncates toward
## zero as mul_div does (-7 * 3 / 2 gives -10, the floor is -11), and
## one whose product does not fit is refused by the long road's assert.
static func mul_div_wide(a: int, b: int, c: int) -> int:
	var product := a * b
	if b <= 0 or product / b == a:
		return product / c
	return _mul_div_long(a, b, c)


## floor(a / b) for any sign of a and positive b (D2). GDScript's / truncates
## toward zero, which lands one above the floor when a negative a has a
## remainder.
static func div_floor(a: int, b: int) -> int:
	var q := a / b
	if q * b > a:
		q -= 1
	return q


## The floor square root of n >= 0 by integer Newton steps. The start is
## 2^ceil(bits / 2) with bits the bit length of n, which is at least the root;
## from any x at or above the root, (x + n / x) / 2 stays at or above the
## floor root and decreases until it stops there.
static func isqrt(n: int) -> int:
	if n <= 0:
		return 0
	var bits := 0
	var rest := n
	while rest > 0:
		rest >>= 1
		bits += 1
	var x := 1 << ((bits + 1) / 2)
	var y := (x + n / x) / 2
	while y < x:
		x = y
		y = (x + n / x) / 2
	return x


## A ratio authored in parts per million, at the FRAC scale:
## floor(ppm * FRAC_ONE / PPM) (4.5).
static func from_ppm(ppm: int) -> int:
	return mul_div(ppm, FRAC_ONE, PPM)


## The stateless random source of design P2: a 32-bit hash of four integers
## (run seed, tick, cell, draw), the same on every platform. The published
## algorithm, over 64-bit words with wrapping add and multiply, where >>> is
## the logical right shift:
##   h = 0
##   for v in a, b, c, d:
##       h = (h ^ v) + 0x9E3779B97F4A7C15
##       h = (h ^ (h >>> 30)) * 0xBF58476D1CE4E5B9
##       h = (h ^ (h >>> 27)) * 0x94D049BB133111EB
##       h = h ^ (h >>> 31)
##   return h & 0xFFFFFFFF
## The three lines after the add are the SplitMix64 finaliser, so the fold
## of the first value a (h starts at 0, so h ^ a is a) is SplitMix64's first
## output for seed a; each later fold mixes its value into the running word.
static func hash32(a: int, b: int, c: int, d: int) -> int:
	var h := 0
	h = _mix64((h ^ a) + _GOLDEN_GAMMA)
	h = _mix64((h ^ b) + _GOLDEN_GAMMA)
	h = _mix64((h ^ c) + _GOLDEN_GAMMA)
	h = _mix64((h ^ d) + _GOLDEN_GAMMA)
	return h & _LOW_32


## One FNV-1a 64 step over a whole 64-bit value rather than a byte:
## (h ^ v) * FNV_PRIME with a wrapping multiply (P7). A hash starts from
## FNV_OFFSET and folds each value in turn.
static func fnv1a64(h: int, v: int) -> int:
	return (h ^ v) * FNV_PRIME


## The guard of the long road's operands (mul_div_wide past 64 bits;
## ruling R149 of 2026-11-12): a and b not negative and c from 1 to 2^62,
## so that a remainder under c, its double and its sum with the rest
## stay under 2 * c, inside 63 bits. A predicate of its own, as
## LiqSpigot.fits_pool is, so that its edges are held by rows where a
## failed assert could only stop a run.
static func long_operands_fit(a: int, b: int, c: int) -> bool:
	return a >= 0 and b >= 0 and c > 0 and c <= (1 << 62)


## The guard of the long road's quotient (ruling R149; the source
## review's Minor 5: mul_div_wide(2^62, 2^62, 1) returned 0 in silence):
## whether whole * b + q, the quotient of a = whole * c + rest with q =
## floor(rest * b / c), is inside 63 bits, asked without forming the
## product: whole at most (2^63 - 1 - q) / b; with b = 0 the quotient is
## q. The operands are the long road's, none negative.
static func long_quotient_fits(whole: int, b: int, q: int) -> bool:
	return b == 0 or whole <= (9_223_372_036_854_775_807 - q) / b


## floor(a * b / c) without forming a * b, for non-negative a and b and c
## from 1 to 2^62 (mul_div_wide's road past 64 bits). With a = whole * c +
## rest, rest under c, the quotient is whole * b, exact, and floor(rest *
## b / c), which is built over the 63 bits of b from the top: the running
## value rest * (the bits of b read so far) is held as q * c + r with r
## under c; a bit read doubles it (q and r double, and r gives one c back
## to q when it reaches c) and, when the bit is 1, adds rest (r takes it
## and gives one c back again). r stays under c, so its double and its sum
## with rest stay under 2 * c, inside 63 bits; q never passes the quotient
## the caller keeps inside them, which the last assert holds
## (long_quotient_fits).
static func _mul_div_long(a: int, b: int, c: int) -> int:
	assert(long_operands_fit(a, b, c), "FixedMath.mul_div_wide: an operand is negative, or the divisor is not 1 to 2^62")
	var whole := a / c
	var rest := a - whole * c
	var q := 0
	var r := 0
	for bit in range(62, -1, -1):
		q += q
		r += r
		if r >= c:
			r -= c
			q += 1
		if (b >> bit) & 1 == 1:
			r += rest
			if r >= c:
				r -= c
				q += 1
	assert(long_quotient_fits(whole, b, q), "FixedMath.mul_div_wide: the quotient does not fit 63 bits")
	return whole * b + q


## The SplitMix64 finaliser over a 64-bit word, with wrapping multiplies.
static func _mix64(z: int) -> int:
	var h := (z ^ _shr(z, 30)) * _MIX_1
	h = (h ^ _shr(h, 27)) * _MIX_2
	return h ^ _shr(h, 31)


## Logical right shift of a 64-bit word by n, 1 to 63. GDScript's >> copies
## the sign bit into the vacated bits; the mask clears them.
static func _shr(x: int, n: int) -> int:
	return (x >> n) & ((1 << (64 - n)) - 1)
