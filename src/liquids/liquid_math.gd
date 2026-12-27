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
## unit tests and the exactness probe hold the roads equal. The same holds
## for the spigot's routines (plan Task 20): umul64_low, hash_fold and
## hash32 are FixedMath.hash32, the one random source (exact P2), on
## 64-bit words held as two words each, where FixedMath folds them in one
## int; thermal_mass_fine and ambient_energy_of are the cell world's
## functions of those names (CellWorld, on its props; the twin's stage,
## LiqSpigot, on the substance table) on the words' road; and carry_of is
## the carry of add64 for a sum a stage keeps by atomic adds. less64,
## sub64 and mul64_32 are the settle stage's two-word compare, difference
## and product by a word (liquid settling plan, Task 18); their GLSL
## functions came to the include with the stage itself (Task 19), and
## sections (m), (n) and (o) of the exactness probe hold the two equal.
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
## The scale of the cell world's fine thermal mass (CellWorld.FINE_SHIFT:
## the triple product of three 2^20 values shifted to 2^30) and the shift
## of CellWorld.e_ambient, a capacity at FRAC (2^20) times a temperature
## at TEMP (2^16) to an energy at ENERGY (2^14), 20 + 16 - 14 = 22: the
## two ambient_energy_of reads beside FixedMath's FRAC_SHIFT, under the
## names the GLSL declares them by.
const FINE_SHIFT := CellWorld.FINE_SHIFT
const AMBIENT_SHIFT := FixedMath.FRAC_SHIFT + FixedMath.TEMP_SHIFT - FixedMath.ENERGY_SHIFT
## SplitMix64's constants as two words each, high then low (hash_fold):
## the golden gamma 0x9E3779B97F4A7C15 and the finaliser's two multipliers
## 0xBF58476D1CE4E5B9 and 0x94D049BB133111EB, FixedMath's three.
const GAMMA_HI := 0x9E3779B9
const GAMMA_LO := 0x7F4A7C15
const MIX_1_HI := 0xBF58476D
const MIX_1_LO := 0x1CE4E5B9
const MIX_2_HI := 0x94D049BB
const MIX_2_LO := 0x133111EB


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


static func less64(hi_a: int, lo_a: int, hi_b: int, lo_b: int) -> bool:
	## Whether the two-word signed value (hi_a, lo_a) is under (hi_b,
	## lo_b), the twin of the GLSL less64(int hi_a, uint lo_a, int hi_b,
	## uint lo_b): the high words compare signed, and where they are equal
	## the low words compare unsigned (a low word is the value's low 32
	## bits whatever its sign: -1 is (-1, 0xFFFFFFFF) and -2^32 is (-1,
	## 0), and 0xFFFFFFFF is above 0). Nothing is formed, so nothing can
	## wrap; the high words must be signed words (asserted), the low
	## words unsigned words in either reading. At the head no twin routine
	## calls this: the GDScript routine is the reference of the GLSL one,
	## which the flat law's plan stage reads (liquid_settle.glslinc: N5's
	## guard, the optimum's clamp and the exchange share's cap), held by
	## test_liquid_math.gd and section (m) of the exactness probe.
	assert(fits_i32(hi_a) and fits_i32(hi_b), "LiquidMath.less64: a high word is not a signed word")
	if hi_a != hi_b:
		return hi_a < hi_b
	return _uword(lo_a) < _uword(lo_b)


static func sub64(hi_a: int, lo_a: int, hi_b: int, lo_b: int) -> PackedInt32Array:
	## The two's complement 64-bit difference (hi_a, lo_a) - (hi_b, lo_b)
	## as [hi, lo], the twin of the GLSL sub64(int hi_a, uint lo_a, int
	## hi_b, uint lo_b, out int hi, out uint lo): the low words subtract
	## and wrap to a word, the borrow is the test that the first low word
	## is under the second, and the high words subtract with it. 2^32 - 1
	## is (1, 0) - (0, 1): the low difference wraps to 0xFFFFFFFF with a
	## borrow that takes the high word to 0. The high word must stay a
	## signed word (asserted: a wrap there is the one the GPU would
	## suffer), so a caller holds the difference inside 64 bits by its
	## own ranges.
	assert(fits_i32(hi_a) and fits_i32(hi_b), "LiquidMath.sub64: a high word is not a signed word")
	var la := _uword(lo_a)
	var lb := _uword(lo_b)
	var lo := (la - lb) & MASK32
	var borrow := 1 if la < lb else 0
	var hi := hi_a - hi_b - borrow
	assert(fits_i32(hi), "LiquidMath.sub64: the difference does not fit 64 bits")
	return PackedInt32Array([hi, lo])


static func mul64_32(hi: int, lo: int, b: int) -> PackedInt32Array:
	## The product of the two-word signed value v = hi * 2^32 + lo (hi a
	## signed word, lo an unsigned word in either reading) and the signed
	## word b as [hi, lo], which must fit 64 bits (asserted), the twin of
	## the GLSL mul64_32(int hi, uint lo, int b, out int r_hi, out uint
	## r_lo). From two word products of the magnitudes: |v| is formed by
	## negation across the words as div_oriented64 forms it (the low word
	## negated, the high word negated less the borrow a non-zero low word
	## costs), |b| is a word up to 2^31, and |v| * |b| = (mag_hi * |b|) *
	## 2^32 + mag_lo * |b|: umulExtended gives the low product's two
	## words, the high product must fit one word (its high word 0, which
	## the GLSL does not form: it takes the wrapping product mag_hi *
	## |b|), and the result's high word is that word plus the low
	## product's high word, which must not carry. The sign is restored by
	## the same negation: a negative product may reach -2^63, a positive
	## one 2^63 - 1. So -3 by 5 is |(-1, 0xFFFFFFFD)| = (0, 3), times 5
	## (0, 15), negated (-1, 0xFFFFFFF1). The settle stage forms an
	## amount by a slope through this (liquid settling design, S6, N2).
	assert(fits_i32(hi) and fits_i32(b), "LiquidMath.mul64_32: a factor's high word or the word is not a signed word")
	var lo_w := _uword(lo)
	var mag_lo := lo_w
	var mag_hi := hi
	if hi < 0:
		mag_lo = (TWO32 - lo_w) & MASK32
		mag_hi = -hi - (1 if lo_w != 0 else 0)
	var mag_b := -b if b < 0 else b
	var low := _umul_extended(mag_lo, mag_b)
	var high := _umul_extended(mag_hi, mag_b)
	assert(high[0] == 0, "LiquidMath.mul64_32: the product does not fit 64 bits")
	var top := high[1] + low[0]
	if (hi < 0) == (b < 0):
		assert(top <= I32_MAX, "LiquidMath.mul64_32: the product does not fit 64 bits")
		return PackedInt32Array([top, low[1]])
	assert(top < 0x80000000 or (top == 0x80000000 and low[1] == 0), "LiquidMath.mul64_32: the product does not fit 64 bits")
	var negated_lo := (TWO32 - low[1]) & MASK32
	return PackedInt32Array([-top - (1 if low[1] != 0 else 0), negated_lo])


static func carry_of(was: int, term: int) -> int:
	## The carry add64 takes from its low words, formed after the fact for
	## a sum a stage keeps by atomic adds (design B3), the twin of the GLSL
	## carry_of: `was` is the low word an atomic add found and `term` what
	## it added (unsigned words in either reading); the sum wrapped exactly
	## when the wrapped sum is smaller than the word found, add64's own
	## test, so the result is 1 then and 0 otherwise.
	var was_w := _uword(was)
	return 1 if ((was_w + _uword(term)) & MASK32) < was_w else 0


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
	## POS_ONE fractions, a product up to 2^32, shifted by WEIGHT_SHIFT)
	## goes through it on the GPU, as the density correction's term did (an
	## excess under 2^31 times the stiffness, shifted by FRAC_SHIFT) until
	## the settling plan's Task 16 removed the correction from stage 7.
	var p := _umul_extended(a, b)
	return shr64(p[0], p[1], s)


static func umul64_low(a_hi: int, a_lo: int, b_hi: int, b_lo: int) -> PackedInt64Array:
	## The low 64 bits of the product of the 64-bit words a = a_hi * 2^32 +
	## a_lo and b = b_hi * 2^32 + b_lo, as [hi, lo], each an unsigned word:
	## the product modulo 2^64, the wrapping multiply of FixedMath's 64-bit
	## ints, the twin of the GLSL umul64_low. a * b = a_lo * b_lo + (a_lo *
	## b_hi + a_hi * b_lo) * 2^32 + a_hi * b_hi * 2^64; the last term is gone
	## modulo 2^64, the first is two words (the twin of umulExtended), and of
	## the two cross products only the low words reach the high word, each a
	## wrapping product of two words: formed through the two-word product
	## here, since two words multiplied in one GDScript int would pass 2^63.
	var p := _umul_extended(a_lo, b_lo)
	var cross := _umul_extended(a_lo, b_hi)[1] + _umul_extended(a_hi, b_lo)[1]
	return PackedInt64Array([(p[0] + cross) & MASK32, p[1]])


static func hash_fold(h_hi: int, h_lo: int, v_hi: int, v_lo: int) -> PackedInt64Array:
	## One fold of FixedMath.hash32 on the 64-bit word h = (h_hi, h_lo) with
	## the value v = (v_hi, v_lo), as [hi, lo], the twin of the GLSL
	## hash_fold: h = (h ^ v) + the golden gamma, a 64-bit add whose low
	## words carry into the high (add64's test), then the SplitMix64
	## finaliser, h = (h ^ (h >>> 30)) * MIX_1, h = (h ^ (h >>> 27)) * MIX_2,
	## h = h ^ (h >>> 31), each multiply modulo 2^64 (umul64_low). A logical
	## right shift by s under 32 brings the high word's low s bits down
	## above the low word's bits that stay and shifts the high word by s;
	## the low word is formed first, from the high word as it was. Every
	## word is masked where the GLSL's uint wraps.
	var x_lo := _uword(h_lo) ^ _uword(v_lo)
	var s_lo := (x_lo + GAMMA_LO) & MASK32
	var s_hi := ((_uword(h_hi) ^ _uword(v_hi)) + GAMMA_HI + (1 if s_lo < x_lo else 0)) & MASK32
	s_lo = s_lo ^ ((s_lo >> 30) | ((s_hi << 2) & MASK32))
	s_hi = s_hi ^ (s_hi >> 30)
	var m := umul64_low(s_hi, s_lo, MIX_1_HI, MIX_1_LO)
	var m_lo := m[1] ^ ((m[1] >> 27) | ((m[0] << 5) & MASK32))
	var m_hi := m[0] ^ (m[0] >> 27)
	var f := umul64_low(m_hi, m_lo, MIX_2_HI, MIX_2_LO)
	return PackedInt64Array([f[0] ^ (f[0] >> 31), f[1] ^ ((f[1] >> 31) | ((f[0] << 1) & MASK32))])


static func hash32(a_hi: int, a_lo: int, b_hi: int, b_lo: int, c_hi: int, c_lo: int, d_hi: int, d_lo: int) -> int:
	## FixedMath.hash32(a, b, c, d), the stateless random source of design
	## P2, for four 64-bit values given as two words each (unsigned words in
	## either reading), the twin of the GLSL hash32: h starts at 0 and folds
	## a, b, c and d in turn (hash_fold); the result is the low word of h, a
	## non-negative 32-bit value. liquid_math_hash32_matches_fixed_math
	## holds it to FixedMath's on the same values.
	var h := hash_fold(0, 0, a_hi, a_lo)
	h = hash_fold(h[0], h[1], b_hi, b_lo)
	h = hash_fold(h[0], h[1], c_hi, c_lo)
	h = hash_fold(h[0], h[1], d_hi, d_lo)
	return h[1]


static func thermal_mass_fine(amount: int, density: int, capacity: int) -> int:
	## CellWorld.thermal_mass_fine_of on the substance table's quanta (the
	## twin stage's LiqSpigot.fine), the twin of the GLSL thermal_mass_fine:
	## (amount * density * capacity) >> FINE_SHIFT, the triple product of
	## three 2^20 values shifted to 2^30, a floor of a non-negative value
	## (B5), for an amount, a density_q and a heat_capacity_q that are
	## non-negative signed words (asserted). density * capacity is two
	## words; times amount it is the product of amount and its low word, two
	## words, with amount times its high word added to the high word. The
	## data's bounds (exact design 4.3: a density-capacity product under
	## 2^42, held where a solver takes its table by LiquidTableRange; a
	## particle's amount is at most a cell, 2^20) keep the triple product
	## under 2^62, so its high word is under 2^FINE_SHIFT and the shifted
	## value fits a word: asserted on the high word before it is masked,
	## since a wrap there is the one the GPU would suffer in silence.
	assert(amount >= 0 and amount <= I32_MAX and density >= 0 and density <= I32_MAX and capacity >= 0 and capacity <= I32_MAX,
		"LiquidMath.thermal_mass_fine: an operand is not a non-negative signed word")
	var dc := _umul_extended(density, capacity)
	var p := _umul_extended(amount, dc[1])
	var hi := p[0] + amount * dc[0]
	assert(hi >> FINE_SHIFT == 0, "LiquidMath.thermal_mass_fine: the fine thermal mass does not fit a word (amount * density * capacity >= 2^62)")
	return shr64(hi, p[1], FINE_SHIFT)


static func ambient_energy_of(amount: int, density: int, capacity: int, t_ambient_q: int) -> int:
	## CellWorld.ambient_energy_of on the substance table's quanta (the twin
	## stage's LiqSpigot.ambient_energy; exact R2, the paint law), the twin
	## of the GLSL ambient_energy_of: the energy `amount` of a substance of
	## density_q `density` and heat_capacity_q `capacity` carries when it
	## enters at the ambient temperature t_ambient_q (CellWorld.T_AMBIENT_Q),
	## the fine proportion of a full cell's figure:
	##   fine_full = thermal_mass_fine(FRAC_ONE, ..)       a full cell at 2^30
	##   cap_full  = (density * capacity) >> FRAC_SHIFT     CellWorld.thermal_mass_of a full cell
	##   e_full    = (cap_full * t_ambient_q) >> AMBIENT_SHIFT   CellWorld.e_ambient
	##   e         = e_full * thermal_mass_fine(amount, ..) / fine_full, a floor
	## and 0 for a massless substance (fine_full 0, the cell world's
	## branch). By the data's bounds cap_full is under 2^22 and e_full under
	## 2^25 (shr64 and mul_shr assert that each fits its word); the last
	## product is two words divided through mul_div_u, whose quotient, at
	## most e_full for an amount of at most a cell, is asserted to fit a
	## word there and a signed word here, since a particle's energy is one.
	assert(t_ambient_q >= 0 and t_ambient_q <= I32_MAX, "LiquidMath.ambient_energy_of: the temperature is not a non-negative signed word")
	var fine_full := thermal_mass_fine(FixedMath.FRAC_ONE, density, capacity)
	if fine_full == 0:
		return 0
	var dc := _umul_extended(density, capacity)
	var cap_full := shr64(dc[0], dc[1], FixedMath.FRAC_SHIFT)
	var e_full := mul_shr(cap_full, t_ambient_q, AMBIENT_SHIFT)
	var energy := mul_div_u(e_full, thermal_mass_fine(amount, density, capacity), fine_full)
	assert(fits_i32(energy), "LiquidMath.ambient_energy_of: the energy does not fit a signed word")
	return energy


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
