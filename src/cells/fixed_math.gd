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


## The SplitMix64 finaliser over a 64-bit word, with wrapping multiplies.
static func _mix64(z: int) -> int:
	var h := (z ^ _shr(z, 30)) * _MIX_1
	h = (h ^ _shr(h, 27)) * _MIX_2
	return h ^ _shr(h, 31)


## Logical right shift of a 64-bit word by n, 1 to 63. GDScript's >> copies
## the sign bit into the vacated bits; the mask clears them.
static func _shr(x: int, n: int) -> int:
	return (x >> n) & ((1 << (64 - n)) - 1)
