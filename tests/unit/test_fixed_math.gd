class_name TestFixedMath
extends RefCounted
## Unit tests for FixedMath, the scale constants and integer helpers of the
## exact arithmetic design (2026-10-20, sections 4 and 5, P2 and P7).


static func run_tests() -> Array:
	return [
		_test_mul_div(),
		_test_mul_div_wide(),
		_test_mul_div_wide_drawn(),
		_test_mul_div_long_guards(),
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


static func _test_mul_div_wide() -> Dictionary:
	## mul_div_wide(a, b, c) is floor(a * b / c) whatever the size of the
	## product (design D4 past 64 bits; rulings R65 and R135 of
	## 2026-11-12). Where a * b fits 63 bits it is mul_div's quotient: (7,
	## 5, 3) = 11; (2^40 + 1, 2^20, 2^20) = 2^40 + 1; a zero factor on
	## either side 0, and silently (the wrap test divides the product back
	## by b, so b = 0 is taken before it: the rows are asked under an
	## ErrorCounter, which keeps no line); (3, 3, 9) = 1; half a cell of
	## water's share of a cell's ambient energy, 4_800_512 * 2^29 / 2^30 =
	## 2_400_256. At the edge of 63 bits: 2^31 * (2^32 - 1) = 2^63 - 2^31
	## still fits and over 2^31 gives 2^32 - 1; 2^31 * 2^32 = 2^63 does not
	## (the wrapped product reads -2^63 and mul_div -2^32) and over 2^31
	## gives 2^32 = 4_294_967_296. Past it, by hand: 2^40 * 2^40 / 2^30 =
	## 2^50; (2^40 + 1) * (2^40 + 3) = 2^80 + 4 * 2^40 + 3, over 2^40 is
	## 2^40 + 4 (remainder 3); (10^18 + 7) * (10^18 + 9) = 10^36 + 16 *
	## 10^18 + 63 and (10^18 + 11) * (10^18 + 5) = 10^36 + 16 * 10^18 + 55,
	## so over 10^18 + 11 the quotient is 10^18 + 5 (remainder 8); a share
	## of the whole, b = c = 2^62 - 1, gives a back, 2^62 + 12_345; the
	## divisor's largest, 2^62, with a = 2^62 + 1 and b = 2^62 - 1: (2^62 +
	## 1) * (2^62 - 1) = 2^124 - 1, over 2^62 is 2^62 - 1 (remainder 2^62 -
	## 1); a multiplier with its top bit at the 62nd place, b = c = 2^62,
	## gives a back, 2^62 + 7 (the long road reads all 63 bits of b); and
	## an energy share at the portion's bound, 2^36 of a fine mass of 2^37
	## - 1 under an energy of 20_971_520_000: E * 2^36 / (2^37 - 1) = (E /
	## 2) * (1 + 1 / (2^37 - 1)) = 10_485_760_000 and less than one more,
	## floor 10_485_760_000. Every row is also put to the independent
	## big-number model (BigIntHelpers.floors_to: q * c <= a * b < q * c +
	## c in decimal limbs), which itself refuses a quotient one off on
	## either side. Each of the long road's three edges stands on a second
	## row of its own (the tests' review of the safety item, Minor 10): the
	## doubled remainder that equals the divisor, (3 * 2^61, 2^62 + 2,
	## 2^62): a = 2^62 + 2^61, so the rest is 2^61, half the divisor, and
	## after b's top bit the doubling gives exactly 2^62; the product is 3
	## * 2^123 + 3 * 2^62, over 2^62 it is 3 * 2^61 + 3; the sum that
	## equals the divisor, (2^62, 3, 3 * 2^60): the rest is 2^60, and b =
	## 3 doubles it and adds it, 3 * 2^60 exactly; 3 * 2^62 / (3 * 2^60) =
	## 4; and a multiplier with its bit 62 set over a small divisor, (2^40
	## + 1, 2^62 + 5, 2^50): 2^52 + 2^12 + floor(5 * (2^40 + 1) / 2^50) =
	## 4_503_599_627_374_592.
	## Break: return a * b / c (the row at 2^63 reads -4_294_967_296), take
	## the fast road whenever the wrapped product is not negative (2^40 *
	## 2^40 wraps to 0 and reads 0), drop the whole part a / c * b of the
	## long road, give c back to the quotient once a bit instead of twice,
	## or send b = 0 to the division back (a division by zero the run goes
	## on after, with a 0).
	var two62 := 1 << 62
	var big := 1_000_000_000_000_000_000
	var rows: Array[Array] = [
		[7, 5, 3, 11],
		[(1 << 40) + 1, 1 << 20, 1 << 20, (1 << 40) + 1],
		[0, 5, 3, 0],
		[5, 0, 3, 0],
		[3, 3, 9, 1],
		[4_800_512, 1 << 29, 1 << 30, 2_400_256],
		[1 << 31, (1 << 32) - 1, 1 << 31, (1 << 32) - 1],
		[1 << 31, 1 << 32, 1 << 31, 4_294_967_296],
		[1 << 40, 1 << 40, 1 << 30, 1 << 50],
		[(1 << 40) + 1, (1 << 40) + 3, 1 << 40, (1 << 40) + 4],
		[big + 7, big + 9, big + 11, big + 5],
		[two62 + 12_345, two62 - 1, two62 - 1, two62 + 12_345],
		[two62 + 1, two62 - 1, two62, two62 - 1],
		[two62 + 7, two62, two62, two62 + 7],
		[3 * (1 << 61), two62 + 2, two62, 3 * (1 << 61) + 3],
		[two62, 3, 3 * (1 << 60), 4],
		[(1 << 40) + 1, two62 + 5, 1 << 50, 4_503_599_627_374_592],
		[20_971_520_000, 1 << 36, (1 << 37) - 1, 10_485_760_000],
	]
	var wrong := PackedStringArray()
	var modelled := 0
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	for row in rows:
		var a: int = row[0]
		var b: int = row[1]
		var c: int = row[2]
		var want: int = row[3]
		var got := FixedMath.mul_div_wide(a, b, c)
		if got != want:
			wrong.append("(%d, %d, %d): expected %d, got %d" % [a, b, c, want, got])
		if not BigIntHelpers.floors_to([a, b], c, want):
			wrong.append("(%d, %d, %d): the model refuses the expected %d" % [a, b, c, want])
		else:
			modelled += 1
	OS.remove_logger(counter)
	var model_guard: Array[bool] = [
		BigIntHelpers.floors_to([7, 5], 3, 11), BigIntHelpers.floors_to([7, 5], 3, 12), BigIntHelpers.floors_to([7, 5], 3, 10),
		BigIntHelpers.floors_to([two62 + 1, two62 - 1], two62, two62 - 2), BigIntHelpers.floors_to([two62 + 1, two62 - 1], two62, two62),
	]
	var ok := wrong.is_empty() and counter.count() == 0 and model_guard == [true, false, false, false, false]
	var msg := "expected the %d rows [a, b, c, floor(a * b / c)] as written, each held by the big-number model and none logging an error, and the model to take [7, 5] / 3 = 11 and refuse 12, 10 and the 2^62 row one off either way; got %d wrong: %s; %d modelled; %d error(s) logged: %s; the model %s" % [
		rows.size(), wrong.size(), "; ".join(wrong), modelled, counter.count(), str(counter.logged()), str(model_guard)]
	return {"name": "fixed_math_mul_div_wide", "pass": ok, "msg": msg}


static func _test_mul_div_long_guards() -> Dictionary:
	## The long road's two asserts are predicates of their own with rows
	## at their edges and a reading of the asserting lines (ruling R149 of
	## 2026-11-12; the convention since R75: an assert no law-abiding run
	## trips is held by its predicate's rows, not by its presence).
	## FixedMath.long_operands_fit(a, b, c): a and b not negative and c
	## from 1 to 2^62 (the remainder's double and its sum with the rest
	## stay under 2 * c, inside 63 bits): (0, 0, 1) and (1, 1, 2^62) fit;
	## a = -1, b = -1, c = 0 and c = 2^62 + 1 each do not.
	## FixedMath.long_quotient_fits(whole, b, q): whether whole * b + q,
	## the quotient, is inside 63 bits, asked without forming it, whole <=
	## (2^63 - 1 - q) / b: (2^62 - 1, 2, 1) is 2^63 - 1 and fits, (2^62 -
	## 1, 2, 2) and (2^62, 2, 0) are 2^63 and do not; (1, 2^63 - 1, 0)
	## fits and (1, 2^63 - 1, 1) does not; b = 0 fits whatever the whole
	## (the quotient is q); and (2^62, 2^62, 0), the operands of
	## mul_div_wide(2^62, 2^62, 1), whose quotient 2^124 the long road
	## returned as 0 before this guard, does not. The road asserts each
	## once: _mul_div_long's body holds one line that asserts
	## long_operands_fit(a, b, c) and one that asserts
	## long_quotient_fits(whole, b, q). Break: admit a divisor past 2^62,
	## admit a negative operand, hold the quotient to 64 bits, or drop an
	## assert.
	var two62 := 1 << 62
	var top := 9_223_372_036_854_775_807
	var operands: Array[bool] = [FixedMath.long_operands_fit(0, 0, 1), FixedMath.long_operands_fit(1, 1, two62),
		FixedMath.long_operands_fit(-1, 1, 1), FixedMath.long_operands_fit(1, -1, 1), FixedMath.long_operands_fit(1, 1, 0),
		FixedMath.long_operands_fit(1, 1, two62 + 1)]
	var quotients: Array[bool] = [FixedMath.long_quotient_fits(two62 - 1, 2, 1), FixedMath.long_quotient_fits(two62 - 1, 2, 2),
		FixedMath.long_quotient_fits(two62, 2, 0), FixedMath.long_quotient_fits(1, top, 0), FixedMath.long_quotient_fits(1, top, 1),
		FixedMath.long_quotient_fits(two62, 0, 5), FixedMath.long_quotient_fits(two62, two62, 0)]
	var text := FileAccess.get_file_as_string("res://src/cells/fixed_math.gd")
	var body := LiquidTestHelpers.body_of(text, "static func _mul_div_long(")
	var asserting: Array[int] = [
		TestStaticGuards.findings(body, PackedStringArray(["\\bassert\\(long_operands_fit\\(a, b, c\\)"]), "_mul_div_long").size(),
		TestStaticGuards.findings(body, PackedStringArray(["\\bassert\\(long_quotient_fits\\(whole, b, q\\)"]), "_mul_div_long").size()]
	var ok := (operands == [true, true, false, false, false, false] and quotients == [true, false, false, true, false, true, false]
		and asserting == [1, 1] and (two62 - 1) * 2 + 1 == top)
	var msg := "expected long_operands_fit of (0, 0, 1), (1, 1, 2^62), (-1, 1, 1), (1, -1, 1), (1, 1, 0), (1, 1, 2^62 + 1) = [true, true, false, false, false, false], long_quotient_fits of (2^62 - 1, 2, 1), (2^62 - 1, 2, 2), (2^62, 2, 0), (1, 2^63 - 1, 0), (1, 2^63 - 1, 1), (2^62, 0, 5), (2^62, 2^62, 0) = [true, false, false, true, false, true, false] and one asserting line of each in _mul_div_long; got %s, %s and %s" % [
		str(operands), str(quotients), str(asserting)]
	return {"name": "fixed_math_mul_div_long_guards", "pass": ok, "msg": msg}


static func _test_mul_div_wide_drawn() -> Dictionary:
	## mul_div_wide against the independent big-number model on drawn
	## operands (design D4; BigIntHelpers.floors_to: q * c <= a * b < q * c
	## + c, no division). Sixty-four triples from FixedMath.hash32(22, k,
	## word, 0), two draws a number: a of up to 62 bits, a divisor c of up
	## to 62 bits made odd (never 0), and b = a third number modulo c + 1,
	## so that b is at most c and the quotient at most a, the shape of a
	## share. Eight widths, k % 8, narrow the three by 7 * (k % 8) bits, so
	## the rows run from products of 124 bits down to products inside 63:
	## both roads of the routine are walked, counted by the model (the
	## product at or above 2^63, or under it), and each count must be above
	## 0, the vacuity guard. Every quotient must be the floor.
	## Break: any change of the long road that moves one quotient by one.
	var wrong := PackedStringArray()
	var wide := 0
	var narrow := 0
	var two63 := BigIntHelpers.product(BigIntHelpers.of(1 << 62), BigIntHelpers.of(2))
	for k in range(64):
		var shift := 7 * (k % 8)
		var a := _drawn(k, 0) >> shift
		var c := (_drawn(k, 2) >> shift) | 1
		var b := (_drawn(k, 4) >> shift) % (c + 1)
		var got := FixedMath.mul_div_wide(a, b, c)
		if not BigIntHelpers.floors_to([a, b], c, got):
			wrong.append("(%d, %d, %d): got %d" % [a, b, c, got])
		if BigIntHelpers.compare(BigIntHelpers.product(BigIntHelpers.of(a), BigIntHelpers.of(b)), two63) >= 0:
			wide += 1
		else:
			narrow += 1
	var ok := wrong.is_empty() and wide > 0 and narrow > 0 and wide + narrow == 64
	var msg := "expected every one of the 64 drawn quotients to be the floor by the big-number model, with products on both sides of 2^63; got %d wrong: %s; %d at or above 2^63 and %d under it" % [
		wrong.size(), "; ".join(wrong), wide, narrow]
	return {"name": "fixed_math_mul_div_wide_drawn", "pass": ok, "msg": msg}


static func _drawn(k: int, word: int) -> int:
	## A drawn number of up to 62 bits: two hash draws of row k, the first
	## above the second's 31 low bits.
	return ((FixedMath.hash32(22, k, word, 0) & 0x7FFFFFFF) << 31) | (FixedMath.hash32(22, k, word + 1, 0) & 0x7FFFFFFF)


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
