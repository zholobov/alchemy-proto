class_name TestLiquidMath
extends RefCounted
## Unit tests for LiquidMath, the liquid solver's shared integer routines
## (liquids design 2026-11-02, section 4 bounds B1, B5 and B6; exact
## arithmetic design 2026-10-20, 3.2 and D4): the 64-by-32 division on its
## edge set and on hashed pairs against an independent reference, the
## multiply-then-divide against FixedMath.mul_div, the oriented divisions'
## mirror law (the two-word form of ruling R8 of 2026-11-02 among its rows),
## the two-word add's carry and the two-word shift and multiply-shift
## against the native shift, and the spigot's three (plan Task 20): the
## hash on two-word values against FixedMath.hash32, the ambient energy
## against the cell world's, and the carry of an atomic two-word add
## against add64's; and the settle stage's three (the settling plan's Task
## 18): the signed two-word compare and difference and the product of a
## two-word value by a word, on their edge rows and on drawn rows against
## GDScript's own 64 bits. Every expected value is an integer derived by
## hand in its test's comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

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
		_test_hash32_matches_fixed_math(),
		_test_ambient_energy_matches_cell_world(),
		_test_carry_of_matches_add64(),
		_test_less64_sub64(),
		_test_mul64_32_edges(),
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
	## 20) is the term the density correction formed (until the settling
	## plan's Task 16 removed it) for a cell whose fill_all is the largest
	## word, the excess 2^31 - 1 - 2^20 times its stiffness (then
	## DENSITY_STIFFNESS_Q, 32_768) = 70_334_384_406_528 = (16_375,
	## 4_294_934_528), a product of 2^15, so the shift by 20 divides by
	## 32: 67_076_095 (and 31 over 32);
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


static func _hi(value: int) -> int:
	## The high word of a 64-bit value, as its pattern in [0, 2^32).
	return (value >> 32) & MASK32


static func _lo(value: int) -> int:
	## The low word of a 64-bit value, in [0, 2^32).
	return value & MASK32


static func _hash_words(a: int, b: int, c: int, d: int) -> int:
	## LiquidMath.hash32 of four 64-bit values, each given as its two words.
	return LiquidMath.hash32(_hi(a), _lo(a), _hi(b), _lo(b), _hi(c), _lo(c), _hi(d), _lo(d))


static func _test_hash32_matches_fixed_math() -> Dictionary:
	## LiquidMath.hash32 is FixedMath.hash32, the one random source (exact
	## P2), on 64-bit values held as two words each, the road the GLSL takes
	## (plan Task 20: SplitMix64 as two-word arithmetic with umulExtended),
	## so that the spigot's draw on the device is the twin's. Its parts by
	## hand. umul64_low(a, b) is the low 64 bits of a product of two 64-bit
	## words, the wrapping multiply: (0, 3) * (0, 5) = 15, (0, 15); (0,
	## 2^32 - 1) squared is 2^64 - 2^33 + 1, (0xFFFFFFFE, 1); (1, 0) * (1, 0)
	## is 2^64, which is 0, (0, 0); (1, 0) * (0, 2) is 2^33, (2, 0); 2^64 - 1
	## squared is (-1) * (-1) = 1, (0, 1); (2^31, 0) * (0, 2) is 2^64 again,
	## (0, 0); and the golden gamma 0x9E3779B97F4A7C15 times 3: the low word
	## 0x7F4A7C15 * 3 = 0x17DDF743F leaves 0x7DDF743F and carries 1, the
	## high word 0x9E3779B9 * 3 + 1 = 0x1DAA66D2C leaves 0xDAA66D2C:
	## (3_668_340_012, 2_111_796_287). hash_fold(h, v) is one fold, h = (h ^
	## v) + gamma and then the SplitMix64 finaliser: from h = 0 the fold of
	## v is SplitMix64's first output for the seed v, whose published values
	## are 0xE220A8397B1DCDAF for the seed 0, the words (3_793_791_033,
	## 2_065_550_767), and 0x910A2DEC89025CC1 for the seed 1,
	## (2_433_363_436, 2_298_633_409). hash32 folds four values from 0 and
	## returns the low word: (1, 2, 3, 4) gives 3_946_629_883 and four zeros
	## 2_865_234_536, the golden values fixed_math_hash32_golden pins for
	## FixedMath's. Then against FixedMath.hash32 itself: the ten draws of
	## fixed_math_hash32 (small, negative, the extremes of a 64-bit int and
	## seed-like values) and 1024 rows of four full 64-bit values, each
	## built of two draws of the hash, hash32(37, i, 2 * n, 0) << 32 |
	## hash32(37, i, 2 * n + 1, 0), about half of them negative, so that the
	## high words, the carry of the gamma's add and the cross products of
	## the multiplies are all exercised; some rows must have a value with
	## its top bit set. Break: drop the carry of the gamma's add, leave a
	## cross product out of the high word, shift the high word's bits into
	## the low word from the wrong end, swap the finaliser's two multipliers,
	## or return the high word.
	var products: Array[PackedInt64Array] = [
		LiquidMath.umul64_low(0, 3, 0, 5), LiquidMath.umul64_low(0, MASK32, 0, MASK32), LiquidMath.umul64_low(1, 0, 1, 0),
		LiquidMath.umul64_low(1, 0, 0, 2), LiquidMath.umul64_low(MASK32, MASK32, MASK32, MASK32), LiquidMath.umul64_low(0x80000000, 0, 0, 2),
		LiquidMath.umul64_low(0x9E3779B9, 0x7F4A7C15, 0, 3),
	]
	var expected_products: Array[PackedInt64Array] = [
		PackedInt64Array([0, 15]), PackedInt64Array([0xFFFFFFFE, 1]), PackedInt64Array([0, 0]), PackedInt64Array([2, 0]),
		PackedInt64Array([0, 1]), PackedInt64Array([0, 0]), PackedInt64Array([3_668_340_012, 2_111_796_287]),
	]
	var folds: Array[PackedInt64Array] = [LiquidMath.hash_fold(0, 0, 0, 0), LiquidMath.hash_fold(0, 0, 0, 1)]
	var expected_folds: Array[PackedInt64Array] = [PackedInt64Array([3_793_791_033, 2_065_550_767]), PackedInt64Array([2_433_363_436, 2_298_633_409])]
	var golden: Array[int] = [_hash_words(1, 2, 3, 4), _hash_words(0, 0, 0, 0)]
	var int_max := (1 << 62) - 1 + (1 << 62)
	var int_min := -int_max - 1
	var inputs: Array[int] = [
		1, 2, 3, 4,
		-1, 2, 3, 4,
		1, -2, 3, 4,
		0, 0, 0, 0,
		int_min, int_max, -1, 0,
		42, 0, 0, 0,
		42, 1, 0, 0,
		42, 1, 6911, 0,
		42, 1, 6911, 1,
		-7, -8, -9, -10,
	]
	var mismatches := 0
	var first := ""
	for i in range(0, inputs.size(), 4):
		var want := FixedMath.hash32(inputs[i], inputs[i + 1], inputs[i + 2], inputs[i + 3])
		var got := _hash_words(inputs[i], inputs[i + 1], inputs[i + 2], inputs[i + 3])
		if got != want:
			mismatches += 1
			if first.is_empty():
				first = " (first: the draw of %s: got %d, expected %d)" % [str(inputs.slice(i, i + 4)), got, want]
	var negative_rows := 0
	for i in range(1024):
		var values: Array[int] = []
		for n in range(4):
			values.append((FixedMath.hash32(37, i, 2 * n, 0) << 32) | FixedMath.hash32(37, i, 2 * n + 1, 0))
		if values[0] < 0 or values[1] < 0 or values[2] < 0 or values[3] < 0:
			negative_rows += 1
		var want := FixedMath.hash32(values[0], values[1], values[2], values[3])
		var got := _hash_words(values[0], values[1], values[2], values[3])
		if got != want:
			mismatches += 1
			if first.is_empty():
				first = " (first: hashed row %d, %s: got %d, expected %d)" % [i, str(values), got, want]
	var ok := (products == expected_products and folds == expected_folds and golden == [3_946_629_883, 2_865_234_536]
		and mismatches == 0 and negative_rows > 0)
	var msg := "expected the seven low products %s, the folds of 0 and of 1 from 0 = %s (SplitMix64's first outputs for those seeds), hash32 of (1, 2, 3, 4) and of four zeros = [3946629883, 2865234536], and the ten mixed draws and 1024 hashed rows of four 64-bit values equal to FixedMath.hash32, some rows with a negative value; got %s, %s, %s, %d mismatch(es)%s, %d rows with a negative value" % [
		str(expected_products), str(expected_folds), str(products), str(folds), str(golden), mismatches, first, negative_rows]
	return H.result("liquid_math_hash32_matches_fixed_math", ok, msg)


static func _test_ambient_energy_matches_cell_world() -> Dictionary:
	## LiquidMath.ambient_energy_of(amount, density_q, heat_capacity_q,
	## T_AMBIENT_Q) is CellWorld.ambient_energy_of, the paint law (exact R2),
	## on the substance table's quanta and on words, the road the GLSL takes
	## for the energy the spigot's water arrives with (design 6.7; plan Task
	## 20); thermal_mass_fine is CellWorld.thermal_mass_fine_of the same
	## way. By hand, with T_AMBIENT_Q = 293 * 2^16 = 19_202_048. Water
	## (density 2^20, capacity 2^20): the product is 2^40, a full cell's
	## fine mass (2^20 * 2^40) >> 30 = 2^30 = 1_073_741_824, cap_full 2^40 >>
	## 20 = 2^20, e_full (2^20 * 19_202_048) >> 22 = 4_800_512, which a full
	## cell carries; an eighth, 131_072, carries 4_800_512 / 8 = 600_064; the
	## golden scene's 43_690 has the fine mass 43_690 * 2^10 and carries
	## 293 * 43_690 / 64 = 12_801_170 / 64 = 200_018 (and 18 over), 43_691
	## 12_801_463 / 64 = 200_022. Air (1258, 251_658): the product
	## 316_585_764, fine mass of a full cell 316_585_764 >> 10 = 309_165,
	## cap_full 316_585_764 >> 20 = 301, e_full (301 * 19_202_048) >> 22 =
	## 5_779_816_448 >> 22 = 1378; 100_000 quanta have the fine mass
	## 31_658_576_400_000 >> 30 = 29_484 and carry 1378 * 29_484 / 309_165 =
	## 40_628_952 / 309_165 = 131 (the cell world's own figures). Mercury
	## (14_155_776, 34_603): the product 489_832_316_928, fine mass
	## 478_351_872, cap_full 467_140, e_full (467_140 * 19_202_048) >> 22 =
	## 2_138_625, an eighth 2_138_625 / 8 = 267_328 (and an eighth over).
	## Steam (629, 524_288): the product 329_777_152, fine mass 322_048,
	## cap_full 314, e_full 1437, an eighth 1437 * 40_256 / 322_048 = 179. A
	## massless substance, density 0 or capacity 0, and the empty id carry
	## 0. The range row (design B1; core 4.3: a density-capacity product
	## under 2^42): density 2^22 - 1 = 4_194_303 and capacity 2^20 - 1 =
	## 1_048_575, the product 4_398_041_268_225 under 2^42 = 4_398_046_511_104:
	## a full cell's fine mass is 4_398_041_268_225 >> 10 = 4_294_962_176,
	## above 2^31 and under 2^32, an unsigned word; cap_full 4_194_299,
	## e_full (4_194_299 * 19_202_048) >> 22 = 19_202_025; a full cell
	## carries that, and one quantum, fine mass 4_398_041_268_225 >> 30 =
	## 4095, carries 19_202_025 * 4095 / 4_294_962_176 = 18. Then against
	## the two the twin has: for every substance of the fixture and the
	## amounts 0, 1, 43_690, 43_691, 100_000, 131_072 and 2^20 and 256
	## hashed amounts up to a cell, the value equals CellWorld.
	## ambient_energy_of and LiqSpigot.ambient_energy, the twin stage's, and
	## the fine mass CellWorld.thermal_mass_fine_of. The shift is the
	## spigot's (LiqSpigot.AMBIENT_SHIFT) and the fine scale the cell
	## world's. Break: shift the triple product by 20, take e_full from the
	## fine mass, floor the density-capacity product before the amount
	## multiplies it, or divide before multiplying.
	var t_ambient := CellWorld.T_AMBIENT_Q
	var by_hand: Array[int] = [
		LiquidMath.thermal_mass_fine(FixedMath.FRAC_ONE, 1_048_576, 1_048_576), LiquidMath.ambient_energy_of(FixedMath.FRAC_ONE, 1_048_576, 1_048_576, t_ambient),
		LiquidMath.ambient_energy_of(131_072, 1_048_576, 1_048_576, t_ambient), LiquidMath.ambient_energy_of(43_690, 1_048_576, 1_048_576, t_ambient),
		LiquidMath.ambient_energy_of(43_691, 1_048_576, 1_048_576, t_ambient),
		LiquidMath.thermal_mass_fine(FixedMath.FRAC_ONE, 1258, 251_658), LiquidMath.thermal_mass_fine(100_000, 1258, 251_658),
		LiquidMath.ambient_energy_of(FixedMath.FRAC_ONE, 1258, 251_658, t_ambient), LiquidMath.ambient_energy_of(100_000, 1258, 251_658, t_ambient),
		LiquidMath.thermal_mass_fine(FixedMath.FRAC_ONE, 14_155_776, 34_603), LiquidMath.ambient_energy_of(FixedMath.FRAC_ONE, 14_155_776, 34_603, t_ambient),
		LiquidMath.ambient_energy_of(131_072, 14_155_776, 34_603, t_ambient),
		LiquidMath.thermal_mass_fine(FixedMath.FRAC_ONE, 629, 524_288), LiquidMath.ambient_energy_of(FixedMath.FRAC_ONE, 629, 524_288, t_ambient),
		LiquidMath.ambient_energy_of(131_072, 629, 524_288, t_ambient),
		LiquidMath.ambient_energy_of(131_072, 0, 1_048_576, t_ambient), LiquidMath.ambient_energy_of(131_072, 1_048_576, 0, t_ambient),
		LiquidMath.ambient_energy_of(131_072, 0, 0, t_ambient),
		LiquidMath.thermal_mass_fine(FixedMath.FRAC_ONE, 4_194_303, 1_048_575), LiquidMath.thermal_mass_fine(1, 4_194_303, 1_048_575),
		LiquidMath.ambient_energy_of(FixedMath.FRAC_ONE, 4_194_303, 1_048_575, t_ambient), LiquidMath.ambient_energy_of(1, 4_194_303, 1_048_575, t_ambient),
	]
	var expected: Array[int] = [
		1_073_741_824, 4_800_512, 600_064, 200_018, 200_022,
		309_165, 29_484, 1378, 131,
		478_351_872, 2_138_625, 267_328,
		322_048, 1437, 179,
		0, 0, 0,
		4_294_962_176, 4095, 19_202_025, 18,
	]
	var props := L.props()
	var world := CellWorld.new(2, 2)
	var state := L.state(3, 3)
	var amounts: Array[int] = [0, 1, 43_690, 43_691, 100_000, LiquidConstants.SPAWN_AMOUNT_Q, FixedMath.FRAC_ONE]
	for i in range(256):
		amounts.append(FixedMath.hash32(41, i, 0, 0) % (FixedMath.FRAC_ONE + 1))
	var mismatches := 0
	var first := ""
	var compared := 0
	for sub in range(props.size()):
		var density: int = props.density_q[sub]
		var capacity: int = props.heat_capacity_q[sub]
		for amount in amounts:
			compared += 1
			var got := LiquidMath.ambient_energy_of(amount, density, capacity, t_ambient)
			var fine := LiquidMath.thermal_mass_fine(amount, density, capacity)
			if (got != world.ambient_energy_of(amount, sub, props) or got != LiqSpigot.ambient_energy(state, amount, sub)
					or fine != world.thermal_mass_fine_of(amount, sub, props)):
				mismatches += 1
				if first.is_empty():
					first = " (first: %d of substance %d: got %d with the fine mass %d, the cell world %d with %d, the twin's stage %d)" % [
						amount, sub, got, fine, world.ambient_energy_of(amount, sub, props), world.thermal_mass_fine_of(amount, sub, props),
						LiqSpigot.ambient_energy(state, amount, sub)]
	var ok := (by_hand == expected and mismatches == 0 and compared == 9 * 263 and props.size() == 9
		and LiquidMath.AMBIENT_SHIFT == LiqSpigot.AMBIENT_SHIFT and LiquidMath.AMBIENT_SHIFT == 22 and LiquidMath.FINE_SHIFT == CellWorld.FINE_SHIFT
		and t_ambient == 19_202_048)
	var msg := "expected the fine masses and ambient energies by hand %s (water, air, mercury, steam, three massless rows and the range row at a density-capacity product of 4_398_041_268_225), the %d rows of the fixture's nine ids and 263 amounts equal to CellWorld.ambient_energy_of, LiqSpigot.ambient_energy and CellWorld.thermal_mass_fine_of, the shift 22 the spigot's and the fine scale the cell world's; got %s, %d mismatch(es) in %d rows%s, shifts %d and %d" % [
		str(expected), 9 * 263, str(by_hand), mismatches, compared, first, LiquidMath.AMBIENT_SHIFT, LiquidMath.FINE_SHIFT]
	return H.result("liquid_math_ambient_energy_matches_cell_world", ok, msg)


static func _test_carry_of_matches_add64() -> Dictionary:
	## carry_of(was, term) is the carry add64 takes from its low words,
	## formed after the fact (design B3): a stage that keeps a two-word sum
	## by atomic adds adds the term to the low word, is handed the word the
	## add found, and adds this carry to the high word; the sum wrapped
	## exactly when it is smaller than the word found. (The routine was
	## liq_p2g's own until plan Task 20, whose stage 15 keeps the escaped
	## energy the same way.) By hand: 2^32 - 1 found and 1 added wraps to 0,
	## carry 1; 2^32 - 2 and 1 gives 2^32 - 1, carry 0; 0 and 0, carry 0;
	## 2^31 and 2^31 wrap to 0, carry 1; 5 and 2^32 - 3 give 2^32 + 2, carry
	## 1; 1 and 2^32 - 2 give 2^32 - 1, carry 0; and a word read back signed
	## from a PackedInt32Array is the same pattern, so -1 found (2^32 - 1)
	## and 1 added carries 1 and -2 and 1 does not. Then 1024 hashed pairs
	## of words: the carry is the high word of add64(0, was, 0, term), 1
	## where the low sum passes 2^32 and 0 elsewhere, and both occur. Break:
	## compare the sum with the term's sign, test with <= (a term of 0
	## carries), or read the carry of the unwrapped sum.
	var was: Array[int] = [MASK32, 0xFFFFFFFE, 0, 0x80000000, 5, 1, -1, -2]
	var term: Array[int] = [1, 1, 0, 0x80000000, 0xFFFFFFFD, 0xFFFFFFFE, 1, 1]
	var expected: Array[int] = [1, 0, 0, 1, 1, 0, 1, 0]
	var got: Array[int] = []
	for i in range(was.size()):
		got.append(LiquidMath.carry_of(was[i], term[i]))
	var mismatches := 0
	var carries := 0
	for i in range(1024):
		var a := FixedMath.hash32(43, i, 0, 0)
		var b := FixedMath.hash32(43, i, 1, 0)
		var carry := LiquidMath.carry_of(a, b)
		carries += carry
		if carry != LiquidMath.add64(0, a, 0, b)[0] or carry != (1 if a + b > MASK32 else 0):
			mismatches += 1
	var ok := got == expected and mismatches == 0 and carries > 0 and carries < 1024
	var msg := "expected the carries %s of the eight rows by hand and 1024 hashed pairs equal to the high word of add64 and to the test of the unwrapped sum, some carrying and some not; got %s, %d mismatch(es), %d of 1024 carrying" % [
		str(expected), str(got), mismatches, carries]
	return H.result("liquid_math_carry_of_matches_add64", ok, msg)


static func _wide(v: int) -> PackedInt32Array:
	## The words [hi, lo] of a 64-bit value, as a PackedInt32Array holds
	## them (the low word read back signed): LiquidMath.from_i64.
	return LiquidMath.from_i64(v)


static func _draw64(row_seed: int, i: int, k: int, bits: int) -> int:
	## A signed value of up to `bits` bits (bits at most 62) drawn by
	## FixedMath.hash32: two hashed words joined and cut to bits, the
	## sign a third draw.
	var mag := ((FixedMath.hash32(row_seed, i, k, 0) << 31) | FixedMath.hash32(row_seed, i, k, 1)) & ((1 << bits) - 1)
	return -mag if FixedMath.hash32(row_seed, i, k, 2) % 2 == 1 else mag


static func _test_less64_sub64() -> Dictionary:
	## less64(hi_a, lo_a, hi_b, lo_b) is whether the signed two-word value
	## a = hi_a * 2^32 + lo_a is under b (hi a signed word, lo an unsigned
	## one): the high words compare signed and, where they are equal, the
	## low words compare unsigned. sub64 is the two's complement difference
	## a - b as [hi, lo]: the low words subtract and wrap, the borrow is the
	## test that a's low word is under b's, and the high words subtract
	## with it. They are the settle stage's compare of two values and its
	## differences of slopes (settling design 7.3, 9.1; the settling
	## plan's Task 18), the twins of the GLSL routines Task 19 adds under
	## the same names. The rows of less64, by hand, as [a, b] in 64 bits:
	##   - the ends of two words: -2^63 is under 2^63 - 1 and not the
	##     converse; neither end is under itself;
	##   - equal values are not less: 0 and 0, -1 and -1;
	##   - the high words decide: 2^32 - 1 = (0, 0xFFFFFFFF) is under 2^32
	##     = (1, 0), though its low word is the larger; -1 = (-1,
	##     0xFFFFFFFF) is under 0 = (0, 0);
	##   - the low words compare unsigned: 2^31 - 1 = (0, 0x7FFFFFFF) is
	##     under 2^31 = (0, 0x80000000), whose low word a PackedInt32Array
	##     hands back as -2^31 (a signed compare of the low words would
	##     turn the row); -2^31 - 1 = (-1, 0x7FFFFFFF) is under -2^31 =
	##     (-1, 0x80000000) the same way;
	##   - a negative beside a positive of the same low word: -2^32 + 5 =
	##     (-1, 5) is under 5 = (0, 5).
	## The rows of sub64, by hand, as a - b:
	##   - 0 - 1 = -1 = (-1, 0xFFFFFFFF): the low word wraps and borrows;
	##   - 2^32 - 1 = (1, 0) - (0, 1) = (0, 0xFFFFFFFF): the borrow comes
	##     out of the high word;
	##   - a carry across the words with a negative term: 5 - (-3) = (0,
	##     5) - (-1, 0xFFFFFFFD): the low words give 5 - 0xFFFFFFFD, which
	##     wraps to 8 with a borrow, and the high words 0 - (-1) - 1 = 0:
	##     (0, 8); and -3 - 5 = (-1, 0xFFFFFFFD) - (0, 5) = (-1,
	##     0xFFFFFFF8) = -8, no borrow;
	##   - the ends: (2^63 - 1) - 0 and -2^63 - 0 stand as they are; (2^63
	##     - 1) - (2^63 - 1) = 0; -1 - (2^63 - 1) = -2^63 = (-2^31, 0); and
	##     0 - (-(2^63 - 1)) = 2^63 - 1;
	##   - the stage's own: a slope of 2^53 - 1 less one of 2^53 - 1 + 2^41
	##     is -2^41 = (-512, 0).
	## Then 1024 drawn rows of two values of up to 62 bits each, of either
	## sign (a draw in four takes b's high word for a's, so the low words
	## decide; a draw in sixteen takes b whole): less64 is GDScript's own
	## a < b and sub64's words are those of a - b; both answers of less64
	## occur, and so do rows that borrow and rows that do not. Break:
	## compare the low words signed, compare with <=, drop the borrow, or
	## take the borrow from the wrapped difference.
	var top := 0x7FFFFFFFFFFFFFFF
	var bottom := -top - 1
	var less_rows: Array = [
		[bottom, top], [top, bottom], [top, top], [bottom, bottom], [0, 0], [-1, -1], [MASK32, TWO32], [TWO32, MASK32], [-1, 0], [0, -1],
		[0x7FFFFFFF, 0x80000000], [0x80000000, 0x7FFFFFFF], [-0x80000001, -0x80000000], [-0x80000000, -0x80000001], [-TWO32 + 5, 5],
		[5, -TWO32 + 5],
	]
	var less_expected: Array[bool] = [true, false, false, false, false, false, true, false, true, false, true, false, true, false, true, false]
	var less_got: Array[bool] = []
	for row: Array in less_rows:
		var a := _wide(row[0])
		var b := _wide(row[1])
		less_got.append(LiquidMath.less64(a[0], a[1], b[0], b[1]))
	var sub_rows: Array = [
		[0, 1], [TWO32, 1], [5, -3], [-3, 5], [top, 0], [bottom, 0], [top, top], [-1, top], [0, -top],
		[(1 << 53) - 1, (1 << 53) - 1 + (1 << 41)],
	]
	var sub_expected: Array = [
		[-1, MASK32], [0, MASK32], [0, 8], [-1, 0xFFFFFFF8], [0x7FFFFFFF, MASK32], [-0x80000000, 0], [0, 0], [-0x80000000, 0],
		[0x7FFFFFFF, MASK32], [-512, 0],
	]
	var sub_got: Array = []
	for row: Array in sub_rows:
		var a := _wide(row[0])
		var b := _wide(row[1])
		var d := LiquidMath.sub64(a[0], a[1], b[0], b[1])
		sub_got.append([d[0], d[1] & MASK32])
	var mismatches := 0
	var lesser := 0
	var borrowed := 0
	var first := ""
	for i in range(1024):
		var b_value := _draw64(47, i, 1, 62)
		var a_value := _draw64(47, i, 0, 62)
		var sort := FixedMath.hash32(47, i, 2, 0) % 16
		if sort == 0:
			a_value = b_value
		elif sort < 5:
			a_value = (b_value - (b_value & MASK32)) + (a_value & MASK32)
		var a := _wide(a_value)
		var b := _wide(b_value)
		var less := LiquidMath.less64(a[0], a[1], b[0], b[1])
		var d := LiquidMath.sub64(a[0], a[1], b[0], b[1])
		if less:
			lesser += 1
		if (a_value & MASK32) < (b_value & MASK32):
			borrowed += 1
		if less != (a_value < b_value) or d != _wide(a_value - b_value):
			mismatches += 1
			if first.is_empty():
				first = " (first: %d and %d: less %s, difference %s)" % [a_value, b_value, str(less), str(d)]
	var ok := (less_got == less_expected and sub_got == sub_expected and mismatches == 0 and lesser > 0 and lesser < 1024 and borrowed > 0
		and borrowed < 1024)
	var msg := "expected less64 of the sixteen rows %s, sub64's words of the ten rows %s, and 1024 drawn rows equal to GDScript's own compare and difference, both answers and both borrows among them; got %s, %s, %d mismatch(es)%s, %d less, %d borrowing" % [
		str(less_expected), str(sub_expected), str(less_got), str(sub_got), mismatches, first, lesser, borrowed]
	return H.result("liquid_math_less64_sub64", ok, msg)


static func _test_mul64_32_edges() -> Dictionary:
	## mul64_32(hi, lo, b) is the product, as [hi, lo], of the signed
	## two-word value v = hi * 2^32 + lo by the signed word b, from two
	## word products: the magnitudes are formed by negation across the
	## words, the low word of |v| times |b| is two words (umulExtended),
	## the high word of |v| times |b| joins its high word, and the sign of
	## the product is restored by negation across the words. The result
	## fits 64 bits, its magnitude under 2^63 or, for a negative product,
	## 2^63 itself (asserted: the wrap the GPU would suffer). It is the
	## settle stage's one wide product (settling design
	## 7.3: N2's excess change by a span under 2^40, N4's class density by
	## a sum of amounts past a signed word, N5's amount by a slope; the
	## settling plan's Task 18), the twin of the GLSL routine Task 19 adds
	## under the same name. The rows, by hand, as v by b:
	##   - (2^31 - 1) by (2^31 - 1) = 2^62 - 2^32 + 1 = (2^30 - 1, 1):
	##     the largest product of two positive words, mul64's own;
	##   - a carry across the words: (2^32 - 1) by 2 = 2^33 - 2 = (1,
	##     0xFFFFFFFE): the low product's high word is the whole of it;
	##   - with a negative term: -1 by 3 = -3 = (-1, 0xFFFFFFFD); 2^32 by
	##     -1 = (-1, 0); (2^32 + 1) by -1 = -2^32 - 1 = (-2, 0xFFFFFFFF),
	##     the negation borrowing from the high word; 5 by -2^31 = -5 *
	##     2^31 = -10_737_418_240 = (-3, 0x80000000), the most negative
	##     word, whose magnitude 2^31 no signed word holds;
	##   - a negative value by a positive word: -(2^53 - 1) by 512 = -2^62
	##     + 512 = (-2^30, 512);
	##   - the ends of two words: (2^63 - 1) by 1 stands; by -1 it is
	##     -(2^63 - 1) = (-2^31, 1); and -(2^63 - 1) by -1 is 2^63 - 1 =
	##     (2^31 - 1, 0xFFFFFFFF); the most negative value, -2^63 = (-2^31,
	##     0), whose magnitude is one past the largest positive value: by
	##     1 it stands, and 2^62 = (2^30, 0) by -2 reaches it;
	##   - 0 by -5 = 0, the negation of nothing;
	##   - the stage's own figures: N4's factor at a word fill, hh + F =
	##     2^20 + 2^31 - 1 = 2_148_532_223 = (0, 0x800FFFFF), past a
	##     signed word, by the top class 1_048_575: 2_148_532_223 * 2^20 -
	##     2_148_532_223 = 2_252_897_175_732_225 = (524_543, 0x7FE00001);
	##     a span past N2's, 2^40 + 2^39 + 2^32 - 256 = 1_653_562_408_704
	##     = (384, 0xFFFFFF00), by an excess change of -2^20, a shift of
	##     the words by 20 bits with the sign turned:
	##     -1_733_885_856_269_205_504 = (-403_701_760, 0x10000000); and
	##     an inner term past N5's slope, 2^53 + 2^41 = (2_097_664, 0), by
	##     an amount of 512: 2^62 + 2^50 = 4_612_811_918_334_230_528 =
	##     (1_074_003_968, 0).
	## Then 1024 drawn rows, v of up to 62 - k bits and b of up to k bits,
	## k drawn from 1 to 31, each of either sign, so that the product is
	## under 2^62: the words are those of GDScript's own v * b, and
	## products of both signs occur. Break: multiply the low word as a
	## signed word, drop the high word's product, negate the low word
	## alone, or borrow from the high word when the low word is 0.
	var top := 0x7FFFFFFFFFFFFFFF
	var rows: Array = [
		[0x7FFFFFFF, 0x7FFFFFFF], [MASK32, 2], [-1, 3], [TWO32, -1], [TWO32 + 1, -1], [5, -0x80000000], [-((1 << 53) - 1), 512], [top, 1],
		[top, -1], [-top, -1], [-top - 1, 1], [1 << 62, -2], [0, -5], [2_148_532_223, 1_048_575], [1_653_562_408_704, -1_048_576],
		[(1 << 53) + (1 << 41), 512],
	]
	var expected: Array = [
		[0x3FFFFFFF, 1], [1, 0xFFFFFFFE], [-1, 0xFFFFFFFD], [-1, 0], [-2, MASK32], [-3, 0x80000000], [-0x40000000, 512], [0x7FFFFFFF, MASK32],
		[-0x80000000, 1], [0x7FFFFFFF, MASK32], [-0x80000000, 0], [-0x80000000, 0], [0, 0], [524_543, 0x7FE00001],
		[-403_701_760, 0x10000000], [1_074_003_968, 0],
	]
	var got: Array = []
	for row: Array in rows:
		var v := _wide(row[0])
		var b: int = row[1]
		var product := LiquidMath.mul64_32(v[0], v[1], b)
		got.append([product[0], product[1] & MASK32])
	var mismatches := 0
	var negative := 0
	var first := ""
	for i in range(1024):
		var bits := 1 + FixedMath.hash32(53, i, 3, 0) % 31
		var v_value := _draw64(53, i, 0, 62 - bits)
		var b_value := _draw64(53, i, 1, bits)
		var v := _wide(v_value)
		var product := LiquidMath.mul64_32(v[0], v[1], b_value)
		if v_value * b_value < 0:
			negative += 1
		if product != _wide(v_value * b_value):
			mismatches += 1
			if first.is_empty():
				first = " (first: %d by %d: %s for %s)" % [v_value, b_value, str(product), str(_wide(v_value * b_value))]
	var ok := got == expected and mismatches == 0 and negative > 0 and negative < 1024
	var msg := "expected mul64_32's words of the sixteen rows %s and 1024 drawn rows equal to GDScript's own product, of both signs; got %s, %d mismatch(es)%s, %d negative" % [
		str(expected), str(got), mismatches, first, negative]
	return H.result("liquid_math_mul64_32_edges", ok, msg)
