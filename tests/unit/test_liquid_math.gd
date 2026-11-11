class_name TestLiquidMath
extends RefCounted
## Unit tests for LiquidMath, the liquid solver's shared integer routines
## (liquids design 2026-11-02, section 4 bounds B1, B5 and B6; exact
## arithmetic design 2026-10-20, 3.2 and D4): the 64-by-32 division on its
## edge set and on hashed pairs against an independent reference, the
## multiply-then-divide against FixedMath.mul_div, the oriented divisions'
## mirror law (the two-word form of ruling R8 of 2026-11-02 among its rows),
## the two-word add's carry and the two-word shift and multiply-shift
## against the native shift. Every expected value is an integer derived
## by hand in its test's comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")

const TWO32 := 0x100000000
const MASK32 := 0xFFFFFFFF


static func run_tests() -> Array:
	return [
		_test_udiv_edge_set(),
		_test_udiv_hashed_pairs(),
		_test_mul_div_matches_fixed_math(),
		_test_oriented_mirror(),
		_test_add64_carry(),
		_test_shr64_mul_shr(),
	]


static func ref_divmod(hi: int, lo: int, d: int) -> PackedInt64Array:
	## An independent reference for the unsigned 64-by-32 division, as
	## [q, r]: two schoolbook steps in base 2^16 on GDScript's native 64-bit
	## division, where the routine under test works in base 2 over 32
	## rounds. With lo = lo_hi * 2^16 + lo_lo the dividend is N = (hi * 2^16
	## + lo_hi) * 2^16 + lo_lo. Step one divides A = hi * 2^16 + lo_hi (under
	## 2^48, since hi < 2^32) into q1 and r1 < d; step two divides B = r1 *
	## 2^16 + lo_lo (under 2^48, since r1 < d < 2^32) into q2 and r2. Then
	## N = (q1 * d + r1) * 2^16 + lo_lo = q1 * 2^16 * d + B = (q1 * 2^16 +
	## q2) * d + r2, so the quotient is q1 * 2^16 + q2 and the remainder r2,
	## every intermediate under 2^48 whatever hi is, where N itself passes
	## 2^63 once hi reaches 2^31 and no longer fits one GDScript int.
	var a := hi * 0x10000 + (lo >> 16)
	var q1 := a / d
	var b := (a % d) * 0x10000 + (lo & 0xFFFF)
	return PackedInt64Array([q1 * 0x10000 + b / d, b % d])


static func _test_udiv_edge_set() -> Dictionary:
	## udiv64_32(hi, lo, d) is the quotient of the unsigned 64-bit value
	## hi * 2^32 + lo by d and umod64_32 its remainder (design B6), each row
	## of the edge set derived by hand: (0, 0, 1) is 0 / 1, quotient 0 and
	## remainder 0; (0, 1, 1) is 1 / 1, 1 and 0; (0, 0xFFFFFFFF, 1) is
	## (2^32 - 1) / 1, 2^32 - 1 and 0; (0, 0xFFFFFFFF, 0xFFFFFFFF) is 1 and
	## 0; (0x7FFFFFFF, 0xFFFFFFFF, 0x80000000) is (2^63 - 1) / 2^31, whose
	## quotient is 2^32 - 1 (2^63 / 2^31 = 2^32 less a fraction) and
	## remainder 2^63 - 1 - (2^32 - 1) * 2^31 = 2^31 - 1 = 0x7FFFFFFF; the
	## family (d - 1, 0xFFFFFFFF, d) is (d * 2^32 - 1) / d, quotient 2^32 - 1
	## and remainder d - 1, so d = 3 gives 2, d = 0x10000 gives 0xFFFF and
	## d = 0xFFFFFFFF gives 0xFFFFFFFE, the last the one row whose remainder
	## register has its top bit set before every shift, so the carry test
	## alone triggers its 32 subtractions; (1, 0, 2) is 2^32 / 2, 2^31 =
	## 0x80000000 and 0; the brief's last row (0xFFFF, 0xFFFFFFFF, 0x10000)
	## repeats the family's d = 0x10000 row and is kept as listed. Three
	## more rows are the routine's first use (LiquidConstants.INV_RHO_SHIFT,
	## design B4), 2^36 / rho formed as udiv64_32(16, 0, rho): water 2^36 /
	## 2^20 = 2^16 = 65_536 with remainder 0; mercury 2^36 / 14_155_776, where
	## 14_155_776 * 4854 = 68_712_136_704 and 2^36 = 68_719_476_736, so 4854
	## with remainder 7_340_032; steam 2^36 / 629, where 629 * 109_251_950 =
	## 68_719_476_550, so 109_251_950 with remainder 186. The independent
	## reference ref_divmod agrees on every row, which qualifies it for the
	## hashed pairs. Break: test r >= d without the carry (the 0xFFFFFFFF
	## family row then skips every subtraction), or start the remainder at
	## 0 instead of hi.
	var hi_in: Array[int] = [0, 0, 0, 0, 0x7FFFFFFF, 2, 0xFFFF, 0xFFFFFFFE, 1, 0xFFFF, 16, 16, 16]
	var lo_in: Array[int] = [0, 1, MASK32, MASK32, MASK32, MASK32, MASK32, MASK32, 0, MASK32, 0, 0, 0]
	var d_in: Array[int] = [1, 1, 1, MASK32, 0x80000000, 3, 0x10000, MASK32, 2, 0x10000, 1_048_576, 14_155_776, 629]
	var expected_q: Array[int] = [0, 1, MASK32, 1, MASK32, MASK32, MASK32, MASK32, 0x80000000, MASK32, 65_536, 4854, 109_251_950]
	var expected_r: Array[int] = [0, 0, 0, 0, 0x7FFFFFFF, 2, 0xFFFF, 0xFFFFFFFE, 0, 0xFFFF, 0, 7_340_032, 186]
	var got_q: Array[int] = []
	var got_r: Array[int] = []
	var ref_agrees := true
	for i in range(hi_in.size()):
		got_q.append(LiquidMath.udiv64_32(hi_in[i], lo_in[i], d_in[i]))
		got_r.append(LiquidMath.umod64_32(hi_in[i], lo_in[i], d_in[i]))
		var ref := ref_divmod(hi_in[i], lo_in[i], d_in[i])
		ref_agrees = ref_agrees and ref[0] == expected_q[i] and ref[1] == expected_r[i]
	var ok := got_q == expected_q and got_r == expected_r and ref_agrees
	var msg := "expected quotients %s and remainders %s over the %d edge rows, the reference agreeing; got %s, %s, reference agrees %s" % [
		str(expected_q), str(expected_r), hi_in.size(), str(got_q), str(got_r), str(ref_agrees)]
	return H.result("liquid_math_udiv_edge_set", ok, msg)


static func _test_udiv_hashed_pairs() -> Dictionary:
	## 4096 pairs drawn by the design's hash (exact P2): hi from
	## hash32(7, i, 0, 0) reduced below d, lo = hash32(7, i, 1, 0), d =
	## hash32(7, i, 2, 0) | 1 (odd, so never 0); the reduction makes the
	## quotient fit 32 bits, since hi < d gives hi * 2^32 + lo < d * 2^32.
	## The quotient and the remainder equal ref_divmod's, the base-2^16
	## reference qualified on the edge set. About a quarter of the draws have
	## hi at or above 2^31 (d above 2^31 and hi landing in its upper half),
	## where the dividend passes 2^63 and the first round's carry test
	## fires, and any d above 2^31 puts remainders above 2^31 into later
	## rounds; the test requires some such draws. Break: form hi * 2^32 + lo
	## in one GDScript int (it wraps past 2^63), or test r >= d without the
	## carry.
	var mismatches := 0
	var first := ""
	var past_2_31 := 0
	for i in range(4096):
		var d := FixedMath.hash32(7, i, 2, 0) | 1
		var hi := FixedMath.hash32(7, i, 0, 0) % d
		var lo := FixedMath.hash32(7, i, 1, 0)
		if hi >= 0x80000000:
			past_2_31 += 1
		var ref := ref_divmod(hi, lo, d)
		var q := LiquidMath.udiv64_32(hi, lo, d)
		var r := LiquidMath.umod64_32(hi, lo, d)
		if q != ref[0] or r != ref[1]:
			mismatches += 1
			if first.is_empty():
				first = " (first: pair %d, hi %d, lo %d, d %d: got %d rem %d, expected %d rem %d)" % [
					i, hi, lo, d, q, r, ref[0], ref[1]]
	var ok := mismatches == 0 and past_2_31 > 0
	var msg := "expected 4096 hashed pairs equal to the reference, some with hi >= 2^31; got %d mismatch(es)%s, %d pairs with hi >= 2^31" % [
		mismatches, first, past_2_31]
	return H.result("liquid_math_udiv_hashed_pairs", ok, msg)


static func _test_mul_div_matches_fixed_math() -> Dictionary:
	## mul_div_u(a, b, c) is floor(a * b / c) with the product in two words
	## and the quotient by the 64-by-32 division; it equals FixedMath.mul_div,
	## the CPU's one-int form of the same floor (exact D4), over 1024 hashed
	## triples with a and b under 2^31 (hash32(11, i, 0, 0) >> 1 and
	## hash32(11, i, 1, 0) >> 1), c at least 1 and the quotient under 2^32:
	## c is the larger of hash32(11, i, 2, 0) and (a * b) / 2^32 + 1, so
	## c > (a * b) / 2^32 and a * b / c < 2^32, and the second arm wins in
	## the draws whose hash is small, which puts those quotients near the
	## 32-bit ceiling. One row lies past FixedMath.mul_div's range, where the
	## one-int product would wrap, and is pinned by hand: (2^32 - 1)^2 =
	## 2^64 - 2^33 + 1, the words (0xFFFFFFFE, 1), divided by 2^32 - 1 is
	## exactly 2^32 - 1 = 0xFFFFFFFF. Break: divide a by c before
	## multiplying, or keep the product in one 32-bit word.
	var mismatches := 0
	var first := ""
	var ceiling_rows := 0
	for i in range(1024):
		var a := FixedMath.hash32(11, i, 0, 0) >> 1
		var b := FixedMath.hash32(11, i, 1, 0) >> 1
		var c_floor := (a * b) / TWO32 + 1
		var c := FixedMath.hash32(11, i, 2, 0)
		if c < c_floor:
			c = c_floor
			ceiling_rows += 1
		var expected := FixedMath.mul_div(a, b, c)
		var got := LiquidMath.mul_div_u(a, b, c)
		if got != expected:
			mismatches += 1
			if first.is_empty():
				first = " (first: triple %d, a %d, b %d, c %d: got %d, expected %d)" % [i, a, b, c, got, expected]
	var past := LiquidMath.mul_div_u(MASK32, MASK32, MASK32)
	var ok := mismatches == 0 and ceiling_rows > 0 and past == MASK32
	var msg := "expected 1024 hashed triples equal to FixedMath.mul_div, some at the quotient ceiling, and (2^32 - 1)^2 / (2^32 - 1) = 4294967295; got %d mismatch(es)%s, %d ceiling rows, %d" % [
		mismatches, first, ceiling_rows, past]
	return H.result("liquid_math_mul_div_matches_fixed_math", ok, msg)


static func _test_oriented_mirror() -> Dictionary:
	## div_oriented(num, den) divides the magnitude and restores the sign
	## (design B5), so a mirrored scene mirrors exactly: -7 / 2 gives -3 as
	## 7 / 2 gives 3, where a floor would give -4 and so would the shift
	## -7 >> 1; -1 / 2 gives 0 as 1 / 2 does, where a floor would give -1.
	## mul_div_oriented(-1000, 19, 20) is -(19_000 / 20) = -950 as (1000,
	## 19, 20) is 950; two negative factors make a positive quotient, (-7,
	## -19, 20) = 133 / 20 = 6 as (7, 19, 20), and one makes it negative,
	## (-7, 19, 20) = -6. The most negative word -2^31, whose magnitude 2^31
	## is past a signed word, divides like any other: (-2^31, 2) = -2^30 =
	## -1_073_741_824 and (-2^31, 1) = -2^31 = -2_147_483_648, its own value.
	## The two-word form div_oriented64(hi, lo, den) (ruling R8 of
	## 2026-11-02) orients a 64-bit sum the same way, the sign from the high
	## word and the magnitude by negation across the words: the normalise
	## stage's face at design B3's bound, (320, 0) = 32 * VEL_CAP_Q *
	## WEIGHT_ONE = 1_374_389_534_720, over the weight sum 32 * 65_536 =
	## 2_097_152 gives 655_360, the cap, and (-320, 0) gives -655_360; a
	## quantum under the next, (320, 2_097_151) = 320 * 2^32 + 2_097_151 =
	## 1_374_391_631_871, gives 655_360 with 2_097_151 over, and its
	## negative, whose words are (-321, 4_292_870_145) since
	## -1_374_391_631_871 = -321 * 2^32 + 4_292_870_145, gives -655_360 where
	## a floor would give -655_361; div_oriented_i64, the CPU-only native law
	## the twin's stages apply to a sum they hold in one int, gives the same
	## two from the values themselves; (-1, 0) is -2^32, whose negation has no
	## borrow (its low word is 0), and over 2 gives the most negative word
	## -2_147_483_648, over 3 -1_431_655_765 (2^32 / 3 = 1_431_655_765.33);
	## (0, 0xFFFFFFFF) is 2^32 - 1, over 2 the most positive word
	## 2_147_483_647, and the same low word read back signed from a
	## PackedInt32Array, -1, is accepted as the same pattern, so (0, -1, 2)
	## gives it too. Break: floor the negative value (FixedMath.div_floor
	## gives -4 for (-7, 2)) or shift it; negate the two words without the
	## borrow (then (-321, 4_292_870_145) reads as the magnitude (321,
	## 2_097_151) and gives -657_408).
	var expected: Array[int] = [-3, 3, 0, 0, -950, 950, 6, 6, -6, -1_073_741_824, -2_147_483_648,
		655_360, -655_360, 655_360, -655_360, 655_360, -655_360, -2_147_483_648, -1_431_655_765, 2_147_483_647, 2_147_483_647]
	var got: Array[int] = [
		LiquidMath.div_oriented(-7, 2),
		LiquidMath.div_oriented(7, 2),
		LiquidMath.div_oriented(-1, 2),
		LiquidMath.div_oriented(1, 2),
		LiquidMath.mul_div_oriented(-1000, 19, 20),
		LiquidMath.mul_div_oriented(1000, 19, 20),
		LiquidMath.mul_div_oriented(-7, -19, 20),
		LiquidMath.mul_div_oriented(7, 19, 20),
		LiquidMath.mul_div_oriented(-7, 19, 20),
		LiquidMath.div_oriented(-2_147_483_648, 2),
		LiquidMath.div_oriented(-2_147_483_648, 1),
		LiquidMath.div_oriented64(320, 0, 2_097_152),
		LiquidMath.div_oriented64(-320, 0, 2_097_152),
		LiquidMath.div_oriented64(320, 2_097_151, 2_097_152),
		LiquidMath.div_oriented64(-321, 4_292_870_145, 2_097_152),
		LiquidMath.div_oriented_i64(1_374_391_631_871, 2_097_152),
		LiquidMath.div_oriented_i64(-1_374_391_631_871, 2_097_152),
		LiquidMath.div_oriented64(-1, 0, 2),
		LiquidMath.div_oriented64(-1, 0, 3),
		LiquidMath.div_oriented64(0, 0xFFFFFFFF, 2),
		LiquidMath.div_oriented64(0, -1, 2),
	]
	var ok := got == expected
	var msg := "expected div_oriented of (-7, 2), (7, 2), (-1, 2), (1, 2), mul_div_oriented of (-1000, 19, 20), (1000, 19, 20), (-7, -19, 20), (7, 19, 20), (-7, 19, 20), div_oriented of (-2^31, 2), (-2^31, 1), div_oriented64 of (320, 0, 2_097_152), (-320, 0, 2_097_152), (320, 2_097_151, 2_097_152), (-321, 4_292_870_145, 2_097_152), div_oriented_i64 of (1_374_391_631_871, 2_097_152) and of its negative, div_oriented64 of (-1, 0, 2), (-1, 0, 3), (0, 0xFFFFFFFF, 2), (0, -1, 2) = %s; got %s" % [
		str(expected), str(got)]
	return H.result("liquid_math_oriented_mirror", ok, msg)


static func _test_add64_carry() -> Dictionary:
	## add64 adds two 64-bit values held as a signed high word and an
	## unsigned low word, the carry out of the low words going into the high
	## (two's complement across words, design B3): (0, 0xFFFFFFFF) + (0, 1)
	## is 2^32, (1, 0), the low sum wrapping to 0 with a carry; 5 + (-3) is
	## (0, 5) + (-1, 0xFFFFFFFD), since -3 is -2^32 + 4_294_967_293, and the
	## low sum 0x100000002 wraps to 2 with a carry that cancels the -1,
	## (0, 2); 1 + (-2) is (0, 1) + (-1, 0xFFFFFFFE), the low sum 0xFFFFFFFF
	## with no carry, (-1, 0xFFFFFFFF) = -1 (Review Focus 5, the negative
	## term's carry). mul64 is the signed product as two words
	## (imulExtended): VEL_CAP_Q * WEIGHT_ONE = 655_360 * 65_536 =
	## 42_949_672_960 = 10 * 2^32, (10, 0); its negative (-10, 0); -3 * 1 =
	## (-1, 0xFFFFFFFD); 65_536 * 65_536 = (1, 0); -1 * -1 = (0, 1).
	## Thirty-two of the capped products folded by add64 give (320, 0) =
	## from_i64(1_374_389_534_720), the face accumulator of design B3 at its
	## bound (the range row of Task 3's p2g_accumulator_32_at_cap), and
	## to_i64 reads the value back. from_i64 and to_i64 split and join at
	## the extremes: -1 is (-1, 0xFFFFFFFF), 2^63 - 1 is (0x7FFFFFFF,
	## 0xFFFFFFFF), -2^63 is (-2^31, 0); and a low word read back from a
	## PackedInt32Array, its pattern as a signed value (-3 for 0xFFFFFFFD),
	## is accepted as the same word, so mul64(-3, 1)'s words added to (0, 5)
	## give (0, 2) and to_i64 of them gives -3. Break: take the carry from
	## the sign of an unwrapped sum, or add the high words without it.
	var checks: Array[bool] = []
	checks.append(LiquidMath.add64(0, MASK32, 0, 1) == PackedInt32Array([1, 0]))
	checks.append(LiquidMath.add64(0, 5, -1, 0xFFFFFFFD) == PackedInt32Array([0, 2]))
	checks.append(LiquidMath.add64(0, 1, -1, 0xFFFFFFFE) == PackedInt32Array([-1, MASK32]))
	checks.append(LiquidMath.mul64(655_360, 65_536) == PackedInt32Array([10, 0]))
	checks.append(LiquidMath.mul64(-655_360, 65_536) == PackedInt32Array([-10, 0]))
	checks.append(LiquidMath.mul64(-3, 1) == PackedInt32Array([-1, 0xFFFFFFFD]))
	checks.append(LiquidMath.mul64(65_536, 65_536) == PackedInt32Array([1, 0]))
	checks.append(LiquidMath.mul64(-1, -1) == PackedInt32Array([0, 1]))
	var acc := PackedInt32Array([0, 0])
	for _k in range(32):
		var p := LiquidMath.mul64(655_360, 65_536)
		acc = LiquidMath.add64(acc[0], acc[1], p[0], p[1])
	checks.append(acc == PackedInt32Array([320, 0]))
	checks.append(acc == LiquidMath.from_i64(1_374_389_534_720))
	checks.append(LiquidMath.to_i64(acc[0], acc[1]) == 1_374_389_534_720)
	checks.append(LiquidMath.from_i64(-1) == PackedInt32Array([-1, MASK32]))
	checks.append(LiquidMath.from_i64(9_223_372_036_854_775_807) == PackedInt32Array([0x7FFFFFFF, MASK32]))
	checks.append(LiquidMath.from_i64(-9_223_372_036_854_775_807 - 1) == PackedInt32Array([-2_147_483_648, 0]))
	checks.append(LiquidMath.to_i64(-1, MASK32) == -1)
	checks.append(LiquidMath.to_i64(0x7FFFFFFF, MASK32) == 9_223_372_036_854_775_807)
	checks.append(LiquidMath.to_i64(-2_147_483_648, 0) == -9_223_372_036_854_775_807 - 1)
	var minus_three := LiquidMath.mul64(-3, 1)
	checks.append(minus_three[1] == -3)
	checks.append(LiquidMath.add64(0, 5, minus_three[0], minus_three[1]) == PackedInt32Array([0, 2]))
	checks.append(LiquidMath.to_i64(minus_three[0], minus_three[1]) == -3)
	var failed: Array[int] = []
	for k in range(checks.size()):
		if not checks[k]:
			failed.append(k)
	var ok := failed.is_empty()
	var msg := "expected the %d add64, mul64, from_i64 and to_i64 checks to hold (the three carry rows, five products, the 32-fold at the cap, the extremes, the pattern reading); got failing check indices %s" % [
		checks.size(), str(failed)]
	return H.result("liquid_math_add64_carry", ok, msg)


static func _bits(value: int) -> int:
	## The number of bits of a non-negative value: 0 for 0, 1 for 1, 3 for 4.
	var n := 0
	var v := value
	while v > 0:
		n += 1
		v = v >> 1
	return n


static func _test_shr64_mul_shr() -> Dictionary:
	## shr64(hi, lo, s) is the low word of the unsigned 64-bit value hi *
	## 2^32 + lo shifted right by s (0 < s < 32), the whole shifted value
	## when hi is under 2^s, and mul_shr(a, b, s) the product of two
	## unsigned words shifted the same way: the roads a GLSL stage takes
	## where the twin's stage shifts a 64-bit int natively (ruling R7; the
	## two moved from the stages into the shared routines with Task 18's fix
	## round 1). The shr64 rows, by hand: (1, 0, 16) is 2^32 >> 16 = 65_536;
	## (9887, 2_986_344_448, 20) is 42_467_328_000_000 >> 20 = 40_500_000,
	## the mass sum of three mercury particles of normalise_mass_exact_sum_
	## range, and (0, 34_469_200, 20) = 32 its steam cell's; (0x7FFFFFFF,
	## 0xFFFFFFFF, 31) is (2^63 - 1) >> 31 = 2^32 - 1 = 4_294_967_295, the
	## largest value the routine returns, from the largest hi it takes at
	## s = 31; (1, 0, 1) is 2^32 >> 1 = 2^31 = 2_147_483_648; (0, 5, 1) is 2;
	## (0, -1, 31), the low word 0xFFFFFFFF read back signed from a
	## PackedInt32Array, is 1; (16_375, 4_294_934_528, 20) is the density
	## correction's row below, 67_076_095. The mul_shr rows: (65_536,
	## 65_536, 16) is the bilinear weight of a particle on a lattice node,
	## both fractions 0, the product 2^32 = (1, 0) and the weight 65_536 =
	## WEIGHT_ONE; (32_768, 32_768, 16) is 2^30 >> 16 = 16_384, the weight
	## of a sample at a face cell's middle; (30_000, 35_536, 16) is
	## 1_066_080_000 >> 16 = 16_267 (16_267 * 65_536 = 1_066_074_112, 5888
	## over), a weight of ruling R12's particle; (2_146_435_071, 32_768,
	## 20) is the density correction of a cell whose fill_all is the
	## largest word, the excess 2^31 - 1 - 2^20 times DENSITY_STIFFNESS_Q =
	## 70_334_384_406_528 = (16_375, 4_294_934_528), a product of 2^15, so
	## the shift by 20 divides by 32: 67_076_095 (and 31 over 32);
	## (0xFFFFFFFF, 0x7FFFFFFF, 31) is (2^32 - 1) * (2^31 - 1) = 2^63 - 2^32
	## - 2^31 + 1, whose high word is 2^31 - 2, shifted by 31: 2^32 - 3 =
	## 4_294_967_293; (0, 12_345, 1) is 0. Then 1024 hashed rows each
	## against the native shift of the value in one int: for shr64, s = 1 +
	## hash32(29, i, 0, 0) % 31, hi = hash32(29, i, 1, 0) >> (32 - s) (under
	## 2^s) and lo = hash32(29, i, 2, 0), expected ((hi << 32) | lo) >> s;
	## for mul_shr, a and b the draws hash32(31, i, 0, 0) and hash32(31, i,
	## 1, 0) halved (the product under 2^62, one int), s drawn from the
	## bits of the product's high word (at least 1) up to 31, expected (a *
	## b) >> s. Some hashed rows of each fill the word to its top bit (the
	## result at or above 2^31), where a signed shift would differ. Break:
	## shift the high word by s in place of 32 - s, drop the low word's
	## bits, or form the product in one 32-bit word (the weight of 2^32
	## reads 0).
	var shr_hi: Array[int] = [1, 9887, 0, 0x7FFFFFFF, 1, 0, 0, 16_375]
	var shr_lo: Array[int] = [0, 2_986_344_448, 34_469_200, MASK32, 0, 5, -1, 4_294_934_528]
	var shr_s: Array[int] = [16, 20, 20, 31, 1, 1, 31, 20]
	var shr_expected: Array[int] = [65_536, 40_500_000, 32, 4_294_967_295, 2_147_483_648, 2, 1, 67_076_095]
	var shr_got: Array[int] = []
	for i in range(shr_hi.size()):
		shr_got.append(LiquidMath.shr64(shr_hi[i], shr_lo[i], shr_s[i]))
	var mul_a: Array[int] = [65_536, 32_768, 30_000, 2_146_435_071, MASK32, 0]
	var mul_b: Array[int] = [65_536, 32_768, 35_536, 32_768, 0x7FFFFFFF, 12_345]
	var mul_s: Array[int] = [16, 16, 16, 20, 31, 1]
	var mul_expected: Array[int] = [65_536, 16_384, 16_267, 67_076_095, 4_294_967_293, 0]
	var mul_got: Array[int] = []
	for i in range(mul_a.size()):
		mul_got.append(LiquidMath.mul_shr(mul_a[i], mul_b[i], mul_s[i]))
	var mismatches := 0
	var first := ""
	var top_bit_rows: Array[int] = [0, 0]
	for i in range(1024):
		var s := 1 + FixedMath.hash32(29, i, 0, 0) % 31
		var hi := FixedMath.hash32(29, i, 1, 0) >> (32 - s)
		var lo := FixedMath.hash32(29, i, 2, 0)
		var expected := ((hi << 32) | lo) >> s
		var got := LiquidMath.shr64(hi, lo, s)
		if expected >= 0x80000000:
			top_bit_rows[0] += 1
		if got != expected:
			mismatches += 1
			if first.is_empty():
				first = " (first: shr64 row %d, hi %d, lo %d, s %d: got %d, expected %d)" % [i, hi, lo, s, got, expected]
		var a := FixedMath.hash32(31, i, 0, 0) >> 1
		var b := FixedMath.hash32(31, i, 1, 0) >> 1
		var least := maxi(1, _bits((a * b) >> 32))
		var shift := least + FixedMath.hash32(31, i, 2, 0) % (32 - least)
		var product_expected := (a * b) >> shift
		var product_got := LiquidMath.mul_shr(a, b, shift)
		if product_expected >= 0x80000000:
			top_bit_rows[1] += 1
		if product_got != product_expected:
			mismatches += 1
			if first.is_empty():
				first = " (first: mul_shr row %d, a %d, b %d, s %d: got %d, expected %d)" % [i, a, b, shift, product_got, product_expected]
	var ok := (shr_got == shr_expected and mul_got == mul_expected and mismatches == 0 and top_bit_rows[0] > 0 and top_bit_rows[1] > 0
		and _bits(0) == 0 and _bits(1) == 1 and _bits(4) == 3)
	var msg := "expected shr64 of the eight rows = %s, mul_shr of the six = %s, and 1024 hashed rows of each equal to the native shift, some of each with the result's top bit set; got %s, %s, %d mismatch(es)%s, top-bit rows %s" % [
		str(shr_expected), str(mul_expected), str(shr_got), str(mul_got), mismatches, first, str(top_bit_rows)]
	return H.result("liquid_math_shr64_mul_shr", ok, msg)
