// liquid_math.glsl: the liquid solver's shared integer routines (liquids
// design 2026-11-02, section 4 bounds B1, B5 and B6; exact arithmetic design
// 2026-10-20, sections 3.2 and 5). Every function here is the twin of the
// LiquidMath function of the same name in src/liquids/liquid_math.gd, written
// round for round and carry test for carry test, so a divergence between the
// GPU and the twin is a transcription error and nothing else; the one
// exception is div_oriented64, whose twin takes another road, the native law
// on the joined 64-bit value (ruling R8 of 2026-11-02), to the same quotient,
// which section (h) of the probe holds equal.
//
// This file has no #[compute] header and no #version line: a stage's source
// names it as `#include "liquid_math.glsl"` and the loader (LiquidShaders,
// plan Task 17) splices this text in its place; the probe
// tests/perf/exact_arith/gpu_liquid_math.gd does the same by hand. Words are
// uint for unsigned quantities and int for signed ones; a 64-bit value is two
// words, a signed hi and an unsigned lo, and no 64-bit type appears (exact
// 3.2: the extension is optional and emulated). No division here divides by
// zero or has a negative operand (exact D1): the 64-by-32 routine subtracts
// and never divides, and a signed quantity is oriented first (B5), so the
// cases the language leaves unspecified never occur. The magnitudes and
// negations of the oriented functions are formed by unsigned subtraction
// from zero, which is the wrap the language defines, so the most negative
// word (-2^31, magnitude 2^31) is covered without a signed overflow.

// The quotient q and remainder r of the unsigned 64-bit value hi * 2^32 + lo
// by d, by 32 rounds of restoring shift-subtract long division on 32-bit
// words. The caller guarantees hi < d, so the quotient fits 32 bits (the
// twin asserts it; it also rules out d = 0). The remainder register starts
// at hi, under d; each round shifts it left by one and brings in the next
// bit of lo from the top, so the true shifted remainder is under 2 * d, and
// subtracts d when it reaches d: a remainder whose top bit was set before
// the shift has crossed 2^32, which is above any d, whatever its wrapped
// word reads (the carry test), and the wrapped difference is exact because
// the true difference is under d, so under 2^32. The quotient takes a 1 bit
// for every subtraction.
void udivmod64_32(uint hi, uint lo, uint d, out uint q, out uint r) {
    r = hi;
    q = 0u;
    for (uint i = 0u; i < 32u; i++) {
        uint carry = r >> 31;
        r = (r << 1) | (lo >> 31);
        lo = lo << 1;
        q = q << 1;
        if (carry != 0u || r >= d) {
            r = r - d;
            q = q | 1u;
        }
    }
}

// The quotient of the unsigned 64-bit value hi * 2^32 + lo by d (design
// B6); the caller keeps hi < d so it fits a word.
uint udiv64_32(uint hi, uint lo, uint d) {
    uint q;
    uint r;
    udivmod64_32(hi, lo, d, q, r);
    return q;
}

// The remainder of the unsigned 64-bit value hi * 2^32 + lo by d.
uint umod64_32(uint hi, uint lo, uint d) {
    uint q;
    uint r;
    udivmod64_32(hi, lo, d, q, r);
    return r;
}

// floor(a * b / c) for unsigned words: the product as two words by
// umulExtended and the quotient by udiv64_32, which needs it under 2^32
// (exact D4, design B6).
uint mul_div_u(uint a, uint b, uint c) {
    uint hi;
    uint lo;
    umulExtended(a, b, hi, lo);
    return udiv64_32(hi, lo, c);
}

// sign(num) * (|num| / den) for a signed word num and a positive den (design
// B5): the magnitude is divided as an unsigned word, with non-negative
// operands, and the sign restored, so a mirrored value divides to the
// mirrored quotient where a floor or a shift of a negative value would not.
int div_oriented(int num, int den) {
    uint mag = (num < 0) ? (0u - uint(num)) : uint(num);
    uint q = mag / uint(den);
    return (num < 0) ? int(0u - q) : int(q);
}

// sign(a * b) * (|a| * |b| / c) for signed words a and b and a positive c:
// the magnitudes multiply into two words and divide through mul_div_u, and
// the sign of the product is restored (design B5, exact D4). The quotient
// must fit a signed word.
int mul_div_oriented(int a, int b, int c) {
    uint mag_a = (a < 0) ? (0u - uint(a)) : uint(a);
    uint mag_b = (b < 0) ? (0u - uint(b)) : uint(b);
    uint q = mul_div_u(mag_a, mag_b, uint(c));
    bool negative = (a < 0) != (b < 0);
    return negative ? int(0u - q) : int(q);
}

// sign(v) * (|v| / den) for the two-word signed value v = hi * 2^32 + lo and
// a positive den (design B5; ruling R8 of 2026-11-02), the form for a face
// accumulator or any two-word sum: the sign is the high word's; the magnitude
// is the two's complement negation across the words, the low word negated
// (0u - lo) and the high word negated less the borrow a non-zero low word
// costs, since -(hi * 2^32 + lo) = (-hi - 1) * 2^32 + (2^32 - lo) when lo is
// not 0 and (-hi) * 2^32 when it is; the magnitude divides through udiv64_32,
// whose caller keeps the quotient under 2^32 (here under 2^31, a signed word,
// as the twin asserts), and the sign is restored. The twin joins the words and
// applies the same law natively (div_oriented_i64): the same quotient.
int div_oriented64(int hi, uint lo, int den) {
    bool negative = hi < 0;
    uint mag_hi = uint(hi);
    uint mag_lo = lo;
    if (negative) {
        mag_lo = 0u - lo;
        mag_hi = (0u - uint(hi)) - ((lo != 0u) ? 1u : 0u);
    }
    uint q = udiv64_32(mag_hi, mag_lo, uint(den));
    return negative ? int(0u - q) : int(q);
}

// The two's complement 64-bit sum of (hi_a, lo_a) and (hi_b, lo_b) as (hi,
// lo): the low words add and wrap to a word, the carry is the test that the
// wrapped sum is under an addend (a sum that wrapped is smaller than either
// term, one that did not is at least each), and the high words add with it.
// A negative term is a high word of -1 above the two's complement of its
// magnitude, so 5 + (-3) = (0, 5) + (-1, 0xFFFFFFFD): the low sum
// 0x100000002 wraps to 2 with a carry that cancels the -1, (0, 2) (design
// B3, Review Focus 5). The high word must stay a signed word, which the twin
// asserts: a wrap there is the one the GPU would suffer.
void add64(int hi_a, uint lo_a, int hi_b, uint lo_b, out int hi, out uint lo) {
    lo = lo_a + lo_b;
    uint carry = (lo < lo_a) ? 1u : 0u;
    hi = hi_a + hi_b + int(carry);
}

// The signed 64-bit product of two signed words as (hi, lo), by
// imulExtended, whose low word is read as unsigned.
void mul64(int a, int b, out int hi, out uint lo) {
    int lo_signed;
    imulExtended(a, b, hi, lo_signed);
    lo = uint(lo_signed);
}
