class_name LiquidMath
extends RefCounted
## The liquid solver's shared integer routines (liquids design 2026-11-02,
## section 4 bounds B1, B5 and B6; exact arithmetic design 2026-10-20, 3.2
## and D4), the twin of src/shaders/liquids/liquid_math.glslinc: every function
## here has the GLSL function of the same name, written round for round and
## carry test for carry test, so a divergence between the GPU and this file
## is a transcription error and nothing else. The exceptions, to_i64 and
## from_i64, join and split a 64-bit value for the twin's asserts and tests
## and have no GLSL form, since no 64-bit type is used on the GPU; fits_i32
## is the asserts' predicate for a signed word; div_oriented_i64 is the
## native law of div_oriented on a 64-bit value, which the twin's stages
## apply to the sums they hold in one int where the GLSL goes through
## div_oriented64 (ruling R8 of 2026-11-02), the one pair whose two sides
## take different roads to the same quotient. shr64 and mul_shr are the
## twins of the GLSL's two-word shift and multiply-shift (in the include
## since Task 18's fix round 1): a twin stage shifts a value it holds in
## one int natively (ruling R7), the GLSL stage goes through these, and
## the two here take the words' road with the range asserted, so that the
## unit tests and the exactness probe hold the roads equal.
##
## Words: a GDScript int is 64 bits, so a 32-bit word is a convention this
## file holds and asserts (B1): an unsigned word is in [0, 2^32) and a
## signed word in [-2^31, 2^31). A 64-bit value is two words, hi signed and
## lo unsigned, returned as a PackedInt32Array [hi, lo]; a PackedInt32Array
## keeps the low 32 bits of a stored int and reads them back signed, so an
## unsigned word read from one (a lo word, an accumulator) comes back as the
## signed reading of its pattern. Every unsigned-word parameter therefore
## accepts either reading, any int in [-2^31, 2^32), and masks it to its
## pattern, the twin of reading a uint from a buffer; a signed-word
## parameter must be in [-2^31, 2^31); and every result is asserted to fit
## its word, so a wrap the GPU would suffer fails here instead of hiding in
## GDScript's 64 bits. The only shifts are on non-negative patterns; a
## signed quantity is never shifted or floored (B5).

const MASK32 := 0xFFFFFFFF
const TWO32 := 0x100000000
const I32_MIN := -0x80000000
const I32_MAX := 0x7FFFFFFF


static func fits_i32(v: int) -> bool:
	## Whether v is a signed word, in [-2^31, 2^31).
	return v >= I32_MIN and v <= I32_MAX


static func udivmod64_32(hi: int, lo: int, d: int) -> PackedInt64Array:
	## The quotient and remainder, as [q, r], of the unsigned 64-bit value
	## hi * 2^32 + lo by d, by 32 rounds of restoring shift-subtract long
	## division on 32-bit words, the loop of the GLSL udivmod64_32 with each
	## wrapping uint operation masked to its word. The caller guarantees
	## hi < d, so the quotient fits 32 bits (asserted; it also rules out
	## d = 0). The remainder register starts at hi, under d; each round
	## shifts it left by one and brings in the next bit of lo from the top,
	## so the true shifted remainder is under 2 * d, and subtracts d when it
	## reaches d: a remainder whose top bit was set before the shift has
	## crossed 2^32, which is above any d, whatever its wrapped word reads
	## (the carry test), and the wrapped difference is exact because the
	## true difference is under d, so under 2^32. The quotient takes a 1 bit
	## for every subtraction.
	var r := _uword(hi)
	var lo_w := _uword(lo)
	var d_w := _uword(d)
	assert(r < d_w, "LiquidMath.udivmod64_32: the quotient does not fit a word (hi >= d)")
	var q := 0
	for _i in range(32):
		var carry := r >> 31
		r = ((r << 1) | (lo_w >> 31)) & MASK32
		lo_w = (lo_w << 1) & MASK32
		q = q << 1
		if carry != 0 or r >= d_w:
			r = (r - d_w) & MASK32
			q = q | 1
	return PackedInt64Array([q, r])


static func udiv64_32(hi: int, lo: int, d: int) -> int:
	## The quotient of the unsigned 64-bit value hi * 2^32 + lo by d (design
	## B6); the caller keeps hi < d so it fits a word.
	return udivmod64_32(hi, lo, d)[0]


static func umod64_32(hi: int, lo: int, d: int) -> int:
	## The remainder of the unsigned 64-bit value hi * 2^32 + lo by d.
	return udivmod64_32(hi, lo, d)[1]


static func mul_div_u(a: int, b: int, c: int) -> int:
	## floor(a * b / c) for unsigned words: the product as two words, the
	## twin of umulExtended, and the quotient by udiv64_32, which asserts
	## that it fits a word (exact D4, design B6). FixedMath.mul_div is the
	## CPU's one-int form of the same floor where a * b stays under 2^63;
	## this one reaches the full product of two words.
	var p := _umul_extended(a, b)
	return udiv64_32(p[0], p[1], c)


static func div_oriented(num: int, den: int) -> int:
	## sign(num) * (|num| / den) for a signed word num and a positive den
	## (design B5): the magnitude is divided with non-negative operands
	## (exact D1) and the sign restored, so a mirrored value divides to the
	## mirrored quotient where a floor or a shift of a negative value would
	## not. The GLSL forms the magnitude and the negation by unsigned
	## subtraction from zero and so reaches the most negative word's
	## magnitude 2^31 without a signed overflow; GDScript's 64-bit negation
	## lands on the same values.
	assert(fits_i32(num), "LiquidMath.div_oriented: num is not a signed word")
	assert(den > 0 and den <= I32_MAX, "LiquidMath.div_oriented: den is not a positive signed word")
	var mag := -num if num < 0 else num
	var q := mag / den
	var result := -q if num < 0 else q
	assert(fits_i32(result), "LiquidMath.div_oriented: the quotient does not fit a signed word")
	return result


static func mul_div_oriented(a: int, b: int, c: int) -> int:
	## sign(a * b) * (|a| * |b| / c) for signed words a and b and a positive
	## c: the magnitudes multiply into two words and divide through
	## mul_div_u, and the sign of the product is restored (design B5, exact
	## D4). The quotient must fit a signed word (asserted).
	assert(fits_i32(a) and fits_i32(b), "LiquidMath.mul_div_oriented: a factor is not a signed word")
	assert(c > 0 and c <= I32_MAX, "LiquidMath.mul_div_oriented: c is not a positive signed word")
	var mag_a := -a if a < 0 else a
	var mag_b := -b if b < 0 else b
	var q := mul_div_u(mag_a, mag_b, c)
	var negative := (a < 0) != (b < 0)
	var result := -q if negative else q
	assert(fits_i32(result), "LiquidMath.mul_div_oriented: the quotient does not fit a signed word")
	return result


static func div_oriented_i64(num: int, den: int) -> int:
	## sign(num) * (|num| / den) for a 64-bit signed num and a positive word
	## den (design B5; ruling R8 of 2026-11-02): the native law of
	## div_oriented on a value a twin stage holds in one int (a two-word
	## accumulator joined by to_i64, or a product chain under 2^63 by the
	## design's bounds), CPU-only like to_i64 and from_i64, with no GLSL
	## form: the GLSL divides a two-word value through div_oriented64, which
	## is this law on the words. |num| stays under 2^63 (every sum of
	## design 4 and 6 does) and the quotient must fit a signed word
	## (asserted).
	assert(den > 0 and den <= I32_MAX, "LiquidMath.div_oriented_i64: den is not a positive signed word")
	var mag := -num if num < 0 else num
	var q := mag / den
	var result := -q if num < 0 else q
	assert(fits_i32(result), "LiquidMath.div_oriented_i64: the quotient does not fit a signed word")
	return result


static func div_oriented64(hi: int, lo: int, den: int) -> int:
	## sign(v) * (|v| / den) for the two-word signed value v = hi * 2^32 + lo
	## (hi a signed word, lo an unsigned word in either reading) and a
	## positive word den (design B5; ruling R8): the GLSL takes the sign
	## from the high word, forms the magnitude by negation across the words
	## (the low word negated, the high word negated less the borrow a
	## non-zero low word costs), divides it through udiv64_32 and restores
	## the sign; the twin joins the words with to_i64 and applies the same
	## law natively through div_oriented_i64, reaching the same quotient,
	## floor(|v| / den) with the sign of v, which must fit a signed word
	## (asserted there; the GLSL caller keeps it so, as it keeps udiv64_32's
	## hi under d). The normalise stage divides a face accumulator by its
	## weight sum through this.
	return div_oriented_i64(to_i64(hi, lo), den)


static func add64(hi_a: int, lo_a: int, hi_b: int, lo_b: int) -> PackedInt32Array:
	## The two's complement 64-bit sum of (hi_a, lo_a) and (hi_b, lo_b) as
	## [hi, lo]: the low words add and wrap to a word, the carry is the test
	## that the wrapped sum is under an addend (a sum that wrapped is
	## smaller than either term, one that did not is at least each), and the
	## high words add with it. A negative term is a high word of -1 above
	## the two's complement of its magnitude, so 5 + (-3) = (0, 5) + (-1,
	## 0xFFFFFFFD): the low sum 0x100000002 wraps to 2 with a carry that
	## cancels the -1, (0, 2) (design B3, Review Focus 5). The high word
	## must stay a signed word (asserted: a wrap there is the one the GPU
	## would suffer).
	assert(fits_i32(hi_a) and fits_i32(hi_b), "LiquidMath.add64: a high word is not a signed word")
	var la := _uword(lo_a)
	var lo := (la + _uword(lo_b)) & MASK32
	var carry := 1 if lo < la else 0
	var hi := hi_a + hi_b + carry
	assert(fits_i32(hi), "LiquidMath.add64: the sum does not fit 64 bits")
	return PackedInt32Array([hi, lo])


static func mul64(a: int, b: int) -> PackedInt32Array:
	## The signed 64-bit product of two signed words as [hi, lo], the twin
	## of imulExtended: the product of two words under 2^31 in magnitude is
	## under 2^62, so one GDScript int holds it exactly and from_i64 splits
	## it.
	assert(fits_i32(a) and fits_i32(b), "LiquidMath.mul64: a factor is not a signed word")
	return from_i64(a * b)


static func shr64(hi: int, lo: int, s: int) -> int:
	## The low word of the unsigned 64-bit value hi * 2^32 + lo shifted
	## right by s, for 0 < s < 32 (asserted), the twin of the GLSL shr64:
	## the bits of hi that the shift brings down into the low word, masked
	## to the word as the GLSL's uint shift wraps, above the bits of lo
	## that stay. The value must be under 2^(32 + s), which is hi under 2^s
	## (asserted: the bits lost above are the wrap the GPU would suffer),
	## so that the word is the whole shifted value, the floor a twin stage
	## takes by a native shift of a non-negative value (B5).
	assert(s > 0 and s < 32, "LiquidMath.shr64: the shift is not 1 to 31")
	var hi_w := _uword(hi)
	var lo_w := _uword(lo)
	assert(hi_w >> s == 0, "LiquidMath.shr64: the shifted value does not fit a word (hi >= 2^s)")
	return ((hi_w << (32 - s)) & MASK32) | (lo_w >> s)


static func mul_shr(a: int, b: int, s: int) -> int:
	## (a * b) >> s for unsigned words whose product shifted fits a word
	## (shr64 asserts it): the product as two words, the twin of
	## umulExtended, shifted by shr64. A stage's bilinear weight (two
	## POS_ONE fractions, a product up to 2^32, shifted by WEIGHT_SHIFT) and
	## the density correction's term (an excess under 2^31 times the
	## stiffness, shifted by FRAC_SHIFT) go through it on the GPU.
	var p := _umul_extended(a, b)
	return shr64(p[0], p[1], s)


static func to_i64(hi: int, lo: int) -> int:
	## The 64-bit value of a signed high word and an unsigned low word,
	## hi * 2^32 + lo, for the twin's asserts and tests: hi * 2^32 is in
	## [-2^63, 2^63 - 2^32] and lo under 2^32, so the sum never wraps.
	assert(fits_i32(hi), "LiquidMath.to_i64: hi is not a signed word")
	return hi * TWO32 + _uword(lo)


static func from_i64(v: int) -> PackedInt32Array:
	## The words [hi, lo] of a 64-bit value, lo its low 32 bits and hi the
	## rest divided down exactly (v - lo is a multiple of 2^32, so the
	## division rounds nothing and no negative value is shifted), for the
	## twin's asserts and tests; any v gives a signed hi word.
	var lo := v & MASK32
	return PackedInt32Array([(v - lo) / TWO32, lo])


static func _uword(v: int) -> int:
	## The pattern of an unsigned word given as either reading, an int in
	## [-2^31, 2^32), masked to [0, 2^32): the twin of a uint read from a
	## buffer, which a PackedInt32Array returns signed.
	assert(v >= I32_MIN and v <= MASK32, "LiquidMath: not a 32-bit word")
	return v & MASK32


static func _umul_extended(a: int, b: int) -> PackedInt64Array:
	## The 64-bit product of two unsigned words as [hi, lo], the twin of
	## umulExtended, by the schoolbook product of 16-bit limbs so that no
	## intermediate passes 2^34 and nothing wraps: with a = ah * 2^16 + al
	## and b = bh * 2^16 + bl, a * b = ah * bh * 2^32 + (al * bh + ah * bl)
	## * 2^16 + al * bl; the low limb product's top half joins the middle
	## sum, whose low 16 bits complete the low word and whose rest carries
	## into the high word.
	var a_w := _uword(a)
	var b_w := _uword(b)
	var al := a_w & 0xFFFF
	var ah := a_w >> 16
	var bl := b_w & 0xFFFF
	var bh := b_w >> 16
	var ll := al * bl
	var mid := al * bh + ah * bl + (ll >> 16)
	var lo := ((mid & 0xFFFF) << 16) | (ll & 0xFFFF)
	var hi := ah * bh + (mid >> 16)
	return PackedInt64Array([hi, lo])
