class_name TestFixedMath
extends RefCounted
## Unit tests for FixedMath, the scale constants and integer helpers of the
## exact arithmetic design (2026-10-20, sections 4 and 5, P2 and P7).


static func run_tests() -> Array:
	return [
		_test_mul_div(),
		_test_div_floor(),
		_test_isqrt(),
		_test_from_ppm(),
		_test_hash32(),
		_test_fnv1a64(),
		_test_hash32_golden(),
		_test_scales(),
	]


static func _test_mul_div() -> Dictionary:
	## mul_div(a, b, c) is floor(a * b / c) with the product kept in 64 bits
	## (design D4): 7 * 5 / 3 = 35 / 3 floors to 11; (2^40 + 1) * 2^20 / 2^20
	## gives back 2^40 + 1 exactly, where a float product would lose the +1
	## above 2^53; a zero factor gives 0; 3 * 3 / 9 is exactly 1.
	## Break: form the product as a float, or divide before multiplying.
	var big := (1 << 40) + 1
	var expected: Array[int] = [11, big, 0, 1]
	var got: Array[int] = [
		FixedMath.mul_div(7, 5, 3),
		FixedMath.mul_div(big, 1 << 20, 1 << 20),
		FixedMath.mul_div(0, 5, 3),
		FixedMath.mul_div(3, 3, 9),
	]
	var ok := got == expected
	var msg := "expected mul_div of (7, 5, 3), (2^40 + 1, 2^20, 2^20), (0, 5, 3), (3, 3, 9) = %s; got %s" % [
		str(expected), str(got)]
	return {"name": "fixed_math_mul_div", "pass": ok, "msg": msg}


static func _test_div_floor() -> Dictionary:
	## div_floor(a, b) rounds toward negative infinity for any sign of a and
	## positive b (design D2), where GDScript's / truncates toward zero:
	## -7 / 2 floors to -4, 7 / 2 to 3, and the exact -8 / 4 stays -2.
	## Break: return a / b, which gives -3 for (-7, 2).
	var expected: Array[int] = [-4, 3, -2]
	var got: Array[int] = [FixedMath.div_floor(-7, 2), FixedMath.div_floor(7, 2), FixedMath.div_floor(-8, 4)]
	var ok := got == expected
	var msg := "expected div_floor of (-7, 2), (7, 2), (-8, 4) = %s; got %s" % [str(expected), str(got)]
	return {"name": "fixed_math_div_floor", "pass": ok, "msg": msg}


static func _test_isqrt() -> Dictionary:
	## isqrt(n) is the floor square root by integer Newton steps: an exact
	## square gives its root, the value below a square gives one less, and the
	## top of the range holds (2^62 -> 2^31, 2^62 - 1 -> 2^31 - 1), where a
	## float square root rounds 2^62 - 1 up to 2^31.
	## Break: start Newton below the root, or take sqrt() and truncate.
	var inputs: Array[int] = [0, 1, 3, 4, 15, 16, 1 << 62, (1 << 62) - 1]
	var expected: Array[int] = [0, 1, 1, 2, 3, 4, 1 << 31, (1 << 31) - 1]
	var got: Array[int] = []
	for n in inputs:
		got.append(FixedMath.isqrt(n))
	var ok := got == expected
	var msg := "expected isqrt of %s = %s; got %s" % [str(inputs), str(expected), str(got)]
	return {"name": "fixed_math_isqrt", "pass": ok, "msg": msg}


static func _test_from_ppm() -> Dictionary:
	## from_ppm(ppm) converts a ratio authored in parts per million to the FRAC
	## scale as floor(ppm * FRAC_ONE / PPM) (design 4.5): a million is
	## FRAC_ONE = 1,048,576; 1200 ppm is floor(1258.29) = 1258; 240,000 ppm is
	## floor(251,658.24) = 251,658; zero stays zero.
	## Break: divide ppm by PPM before multiplying (everything below a million
	## reads 0).
	var inputs: Array[int] = [1_000_000, 1200, 240_000, 0]
	var expected: Array[int] = [1_048_576, 1258, 251_658, 0]
	var got: Array[int] = []
	for ppm in inputs:
		got.append(FixedMath.from_ppm(ppm))
	var ok := got == expected
	var msg := "expected from_ppm of %s = %s; got %s" % [str(inputs), str(expected), str(got)]
	return {"name": "fixed_math_from_ppm", "pass": ok, "msg": msg}


static func _test_hash32() -> Dictionary:
	## hash32 is the stateless draw of design P2: the same four inputs give the
	## same value, the order of the inputs matters, every result is a
	## non-negative 32-bit value whatever the sign or size of the inputs, and
	## all zeros does not hash to zero.
	## Break: drop the gamma add (all zeros hashes to zero), or return the
	## 64-bit word (results go negative).
	var first := FixedMath.hash32(1, 2, 3, 4)
	var again := FixedMath.hash32(1, 2, 3, 4)
	var swapped := FixedMath.hash32(1, 2, 4, 3)
	var zeros := FixedMath.hash32(0, 0, 0, 0)
	var int_max := (1 << 62) - 1 + (1 << 62)
	var int_min := -int_max - 1
	# Ten draws of four inputs each, flat: small, negative, extreme and seed-like values.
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
	var draws: Array[int] = []
	var out_of_range: Array[int] = []
	for i in range(0, inputs.size(), 4):
		var v := FixedMath.hash32(inputs[i], inputs[i + 1], inputs[i + 2], inputs[i + 3])
		draws.append(v)
		if v < 0 or v >= (1 << 32):
			out_of_range.append(v)
	var ok := first == again and first != swapped and zeros != 0 and out_of_range.is_empty()
	var msg := ("expected hash32(1, 2, 3, 4) stable and != hash32(1, 2, 4, 3), hash32(0, 0, 0, 0) != 0, "
		+ "ten mixed draws in [0, 2^32); got %d, %d, swapped %d, zeros %d, draws %s, out of range %s") % [
			first, again, swapped, zeros, str(draws), str(out_of_range)]
	return {"name": "fixed_math_hash32", "pass": ok, "msg": msg}


static func _test_fnv1a64() -> Dictionary:
	## fnv1a64(h, v) is one FNV-1a step over whole 64-bit values, (h ^ v) *
	## FNV_PRIME with a wrapping multiply (design P7): folding 0 into the offset
	## basis gives the basis times the prime, computed here with the same
	## wrapping multiply, and folding 1 then 2 differs from folding 2 then 1.
	## Break: drop the multiply, or use the 32-bit prime 16777619.
	var offset := FixedMath.FNV_OFFSET
	var prime := FixedMath.FNV_PRIME
	var expected_zero := offset * prime
	var got_zero := FixedMath.fnv1a64(offset, 0)
	var one_two := FixedMath.fnv1a64(FixedMath.fnv1a64(offset, 1), 2)
	var two_one := FixedMath.fnv1a64(FixedMath.fnv1a64(offset, 2), 1)
	var ok := got_zero == expected_zero and one_two != two_one
	var msg := "expected fnv1a64(FNV_OFFSET, 0) = %d and [1, 2] != [2, 1]; got %d, [1, 2] %d, [2, 1] %d" % [
		expected_zero, got_zero, one_two, two_one]
	return {"name": "fixed_math_fnv1a64", "pass": ok, "msg": msg}


static func _test_hash32_golden() -> Dictionary:
	## The published algorithms of P2 and P7 are pinned by golden values, so
	## a replay hash computed elsewhere (another machine, another language,
	## the GPU) can be checked against them: hash32(1, 2, 3, 4) ==
	## 3946629883 and hash32(0, 0, 0, 0) == 2865234536 (the four folds of the
	## code comment, each an add of the golden gamma and the SplitMix64
	## finaliser over a wrapping 64-bit word, the low 32 bits returned);
	## fnv1a64(FNV_OFFSET, 0) == -5808590958014384161 (the offset basis times
	## the prime, wrapping), and the chains that fold FNV_OFFSET over the
	## values in order give 589729691727335466 for [1, 2] and
	## 592596118541513868 for [2, 1]. The five values were computed by an
	## independent model of the two algorithms (the Task 1 review, 2026-10-20).
	## Break: change a SplitMix64 constant, swap the two shifts of the
	## finaliser, or multiply before the xor in fnv1a64.
	var expected: Array[int] = [3946629883, 2865234536, -5808590958014384161, 589729691727335466, 592596118541513868]
	var offset := FixedMath.FNV_OFFSET
	var got: Array[int] = [
		FixedMath.hash32(1, 2, 3, 4),
		FixedMath.hash32(0, 0, 0, 0),
		FixedMath.fnv1a64(offset, 0),
		FixedMath.fnv1a64(FixedMath.fnv1a64(offset, 1), 2),
		FixedMath.fnv1a64(FixedMath.fnv1a64(offset, 2), 1),
	]
	var ok := got == expected
	var msg := "expected hash32(1, 2, 3, 4), hash32(0, 0, 0, 0), fnv1a64(FNV_OFFSET, 0), the chains over [1, 2] and [2, 1] = %s; got %s" % [
		str(expected), str(got)]
	return {"name": "fixed_math_hash32_golden", "pass": ok, "msg": msg}


static func _test_scales() -> Dictionary:
	## The scales of design 4.1 are the powers of two the laws shift by, and the
	## tick rate is ten per second: FRAC_ONE 2^20, ENERGY_ONE 2^14, TEMP_ONE
	## 2^16, POS_ONE 2^16, TURN_ONE 2^16, TICK_HZ 10.
	## Break: change a shift constant.
	var expected: Array[int] = [1_048_576, 16_384, 65_536, 65_536, 65_536, 10]
	var got: Array[int] = [
		FixedMath.FRAC_ONE, FixedMath.ENERGY_ONE, FixedMath.TEMP_ONE,
		FixedMath.POS_ONE, FixedMath.TURN_ONE, FixedMath.TICK_HZ,
	]
	var ok := got == expected
	var msg := "expected FRAC_ONE, ENERGY_ONE, TEMP_ONE, POS_ONE, TURN_ONE, TICK_HZ = %s; got %s" % [
		str(expected), str(got)]
	return {"name": "fixed_math_scales", "pass": ok, "msg": msg}
