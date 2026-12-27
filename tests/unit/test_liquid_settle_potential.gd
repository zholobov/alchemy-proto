class_name TestLiquidSettlePotential
extends RefCounted
## Unit tests for LiqSettlePotential, the arithmetic of the settle stage
## (settling design 2026-11-23, 6.4's S6, 6.5's S13, 6.7's S15, the
## worked figures of 6.10, the scales of 7.2 and the bounds N2 to N5, N7
## and N8 of 7.3; plan Tasks 2 and 7): the slope of a class, the optimum
## of a share, the pressure's weight, the guard, the exchange's closed
## form and its amount, and the bounds' predicates. The valuation of a
## candidate by its change (comp_change, cell_change, transfer,
## transfer_pair, the order of two values, less) left with the stage's
## first law (settling amendment 3 of 2026-12-26, Task F6: the flat law
## reads the slope through the optimum and the exchange's closed form)
## and its tests with it. Two tests of the exchange's arithmetic left
## with them and came back (Task F6's review), since the closed form and
## its bounds stand and the flat law calls them: xshare_gh_two_forms,
## which held the closed form to the first law's measured form and holds
## it now to the change of the potential formed whole in the test, and
## the range row of N7, less its lines on the measured form. Nothing here
## runs a
## state: every function under test is a function of a few integers and of
## two cells' class sums, PackedInt64Arrays indexed by class, densest
## first, so each test hands in the numbers of one pair and holds what
## comes back by equality, every figure derived by hand in its comment
## (exact T1). The range rows (exact T3) drive each bound's predicate at
## its edge and one past it, hold the value formed at the edge against the
## independent big-number model (BigIntHelpers), which cannot wrap, and
## read the asserting line in the function that forms the value, since a
## failed assert cannot be caught (the manner of
## viscosity_weight_sum_range).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const SOURCE := "res://src/liquids/twin/settle_potential.gd"
const FRAC_ONE := FixedMath.FRAC_ONE
## The class densities of the fixture's mercury, sand and water, their
## density_q >> 6 (settling design 6.3 and 6.10).
const MERCURY := 221_184
const SAND := 40_960
const WATER := 16_384
## The largest positive signed word, a fill's and a pressure's top (N1).
const WORD_MAX := 2_147_483_647
const TWO_40 := 1_099_511_627_776
const TWO_53 := 9_007_199_254_740_992


static func run_tests() -> Array:
	return [
		_test_three_classes_slope(),
		_test_xshare_gh_two_forms(),
		_test_optimum_level(),
		_test_optimum_film(),
		_test_optimum_compression_point(),
		_test_optimum_gravity_closed(),
		_test_weight_clamps(),
		_test_guard_edges(),
		_test_range_compression_point(),
		_test_range_slope(),
		_test_range_class_density(),
		_test_xshare_range_quotient(),
	]


static func _grav2_whole(rho: PackedInt64Array, sums: PackedInt64Array, hh: int) -> int:
	## S6's gravity term of one cell formed whole, the sum over its classes
	## of rho_k * s_k * (2 * hh + 2 * b_k + s_k) with b_k the amount of the
	## denser classes: the tests' own form, for small numbers only.
	var total := 0
	var below := 0
	for k in range(sums.size()):
		total += rho[k] * sums[k] * (2 * hh + 2 * below + sums[k])
		below += sums[k]
	return total


static func _grav2_big(rho: PackedInt64Array, sums: PackedInt64Array, hh: int) -> PackedInt64Array:
	## _grav2_whole by the big-number model (BigIntHelpers), which cannot
	## wrap: a term rho_k * s_k * (2 * hh + 2 * b_k + s_k) passes one int
	## for a class density near 2^20 over sums of millions of quanta
	## (2^20 * 2^21.5 * 2^24.5 is 2^66). Every factor is 0 or more.
	var total := BigIntHelpers.of(0)
	var below := 0
	for k in range(sums.size()):
		var term := BigIntHelpers.product(BigIntHelpers.of(rho[k]), BigIntHelpers.of(sums[k]))
		total = BigIntHelpers.sum(total, BigIntHelpers.product(term, BigIntHelpers.of(2 * hh + 2 * below + sums[k])))
		below += sums[k]
	return total


static func _exchanged(sums: PackedInt64Array, gone: int, come: int, t: int) -> PackedInt64Array:
	## A cell's class sums once t of class `gone` has left it and t of
	## class `come` has entered it.
	var after := sums.duplicate()
	after[gone] -= t
	after[come] += t
	return after


static func _whole_change(rho: Array, of_a: Array, of_b: Array, k1: int, k2: int, hh: int, t: int) -> int:
	## The change of a pair's grav2 when t of class k1 passes a to b and t
	## of class k2 b to a, by the whole form (_grav2_whole): both cells
	## formed whole after, less both formed whole before. For small pairs
	## only (each whole form in one int).
	var densities := PackedInt64Array(rho)
	var sums_a := PackedInt64Array(of_a)
	var sums_b := PackedInt64Array(of_b)
	var before := _grav2_whole(densities, sums_a, hh) + _grav2_whole(densities, sums_b, 0)
	var after := _grav2_whole(densities, _exchanged(sums_a, k1, k2, t), hh) + _grav2_whole(densities, _exchanged(sums_b, k2, k1, t), 0)
	return after - before


static func _whole_change_is(rho: PackedInt64Array, sums_a: PackedInt64Array, sums_b: PackedInt64Array, k1: int, k2: int, hh: int, t: int,
		change: int) -> bool:
	## Whether the pair's grav2, formed whole before and after t of class
	## k1 passed a to b and t of class k2 b to a, changed by exactly
	## `change`, by the big-number model (_grav2_big). The model holds no
	## negative number, so a fall is added to the side after: before =
	## after + |change|.
	var before := BigIntHelpers.sum(_grav2_big(rho, sums_a, hh), _grav2_big(rho, sums_b, 0))
	var after := BigIntHelpers.sum(_grav2_big(rho, _exchanged(sums_a, k1, k2, t), hh), _grav2_big(rho, _exchanged(sums_b, k2, k1, t), 0))
	if change >= 0:
		return BigIntHelpers.compare(BigIntHelpers.sum(before, BigIntHelpers.of(change)), after) == 0
	return BigIntHelpers.compare(BigIntHelpers.sum(after, BigIntHelpers.of(-change)), before) == 0


static func _closed_and_whole(rho: Array, of_a: Array, of_b: Array, k1: int, k2: int, hh: int) -> Array:
	## S15's g and h for one pair of classes in closed form beside the
	## whole form's changes: [[g, h] by xshare_gh_closed, E(1), E(2)],
	## E(t) the change of grav2 when t of class k1 passes a to b and t of
	## class k2 b to a, by _whole_change.
	var gh := LiqSettlePotential.xshare_gh_closed(PackedInt64Array(rho), PackedInt64Array(of_a), PackedInt64Array(of_b), k1, k2, hh)
	return [Array(gh), _whole_change(rho, of_a, of_b, k1, k2, hh, 1), _whole_change(rho, of_a, of_b, k1, k2, hh, 2)]


static func _lines(head: String, pattern: String) -> int:
	## The number of code lines of the function `head` of the source that
	## match the pattern, read with the static guards' scanner (comments
	## and messages left out).
	var text := FileAccess.get_file_as_string(SOURCE)
	return TestStaticGuards.findings(L.body_of(text, head), PackedStringArray([pattern]), head).size()


static func _asserting(head: String, predicate: String) -> int:
	## The number of code lines of the function `head` of the source that
	## assert `predicate`, read with the static guards' scanner (comments
	## and messages left out).
	var text := FileAccess.get_file_as_string(SOURCE)
	var pattern: PackedStringArray = ["\\bassert\\(.*\\b" + predicate + "\\("]
	return TestStaticGuards.findings(L.body_of(text, "static func " + head + "("), pattern, head).size()


static func _same(value: int, factors: Array[int]) -> bool:
	## Whether |value| is the product of the non-negative factors, by the
	## big-number model: the true value of a product the twin formed in one
	## int.
	var whole := BigIntHelpers.of(1)
	for factor in factors:
		whole = BigIntHelpers.product(whole, BigIntHelpers.of(factor))
	return BigIntHelpers.compare(BigIntHelpers.of(absi(value)), whole) == 0


static func _test_three_classes_slope() -> Dictionary:
	## Three classes in one cell (plan Review Focus; no scene of the
	## evidence has a third liquid): mercury 221_184, sand 40_960 and water
	## 16_384 holding [100, 200, 300] in a lower cell (hh = 0). The slope of
	## the middle class counts the denser class below it and lifts the
	## lighter class above it: D_1 = rho_1 * (2 * b_1 + 2 * s_1) + 2 * L_1 =
	## 40_960 * (200 + 400) + 2 * (16_384 * 300) = 24_576_000 + 9_830_400 =
	## 34_406_400. A gain of 10 changes the cell by 10 * (34_406_400 +
	## 40_960 * 10) = 10 * 34_816_000 = 348_160_000, which is the whole
	## form's difference: before, 221_184 * 100 * 100 + 40_960 * 200 * (200
	## + 200) + 16_384 * 300 * (600 + 300) = 2_211_840_000 + 3_276_800_000
	## + 4_423_680_000 = 9_912_320_000; after, the sand at 210 and the
	## water 10 higher, 2_211_840_000 + 40_960 * 210 * 410 + 16_384 * 300 *
	## 920 = 2_211_840_000 + 3_526_656_000 + 4_521_984_000 =
	## 10_260_480_000. The ends, for the same cell: D_0 = 221_184 * 200 + 2
	## * (40_960 * 200 + 16_384 * 300) = 44_236_800 + 26_214_400 =
	## 70_451_200 (both lighter classes lifted, nothing below), D_2 =
	## 16_384 * (2 * 300 + 2 * 300) = 19_660_800 (both denser classes
	## below, nothing lifted). The change itself is no figure of the row
	## (LiqSettlePotential.cell_change formed it until it left with the
	## first law): the slope is held by value and the whole form's
	## difference is held to x * (D + rho_k * x) on the slope the function
	## gave. The arrays are read and not written. Break:
	## lift only the class next above (D_0 reads 60_620_800), count only
	## the class next below (D_2 reads 16_384_000), leave the lifted class
	## out (D_1 reads 24_576_000), or weigh the lifted class by rho_k.
	var rho := PackedInt64Array([MERCURY, SAND, WATER])
	var sums := PackedInt64Array([100, 200, 300])
	var after := PackedInt64Array([100, 210, 300])
	var got: Array[int] = [
		LiqSettlePotential.slope(rho, sums, 1, 0), _grav2_whole(rho, sums, 0), _grav2_whole(rho, after, 0),
		LiqSettlePotential.slope(rho, sums, 0, 0), LiqSettlePotential.slope(rho, sums, 2, 0),
	]
	var expected: Array[int] = [34_406_400, 9_912_320_000, 10_260_480_000, 70_451_200, 19_660_800]
	var untouched := sums == PackedInt64Array([100, 200, 300]) and rho == PackedInt64Array([MERCURY, SAND, WATER])
	var ok := got == expected and got[2] - got[1] == 10 * (got[0] + SAND * 10) and untouched
	var msg := "expected [the middle class's slope, the whole form before and after a gain of 10, the densest class's slope, the lightest's] = %s, the whole forms' difference equal to 10 * (the slope + 40_960 * 10) and the arrays as handed in; got %s, difference %d, untouched %s" % [
		str(expected), str(got), got[2] - got[1], str(untouched)]
	return H.result("potential_three_classes_slope", ok, msg)


static func _test_xshare_gh_two_forms() -> Dictionary:
	## S15's g and h (design 6.7 and 6.10; the plan's decision 3): the
	## change of grav2 when t of class k1 passes a to b and t of class k2
	## b to a is g * t + h * t * t exactly, with, on the slopes as the
	## pair stands, g = (D_b(k1) - D_a(k1)) - (D_b(k2) - D_a(k2)) and h = 2
	## * |rho(k1) - rho(k2)| (xshare_gh_closed, the form the device takes
	## and the one the flat law's exchange reads). The second form is the
	## test's own: the potential's gravity term formed whole, both cells,
	## before and after the two amounts changed cells (_grav2_whole, and
	## _grav2_big for the drawn pairs, whose terms pass one int), with no
	## slope in it. (Until the first law left the second form was that
	## law's measured one, xshare_gh from transfer_pair at t = 1 and 2.)
	## Five pairs by hand, each [[g, h] in closed form, E(1) = g + h, E(2)
	## = 2 * g + 4 * h], E(t) by the whole form.
	## Mercury down through water, a vertical pair (hh = FRAC_ONE): rho =
	## [221_184, 16_384], a holds [300_000, 748_576] and b [500_000,
	## 548_576], k1 the mercury. D_a(m) = 221_184 * (2_097_152 + 600_000) +
	## 2 * 16_384 * 748_576 = 596_566_867_968 + 24_529_338_368 =
	## 621_096_206_336; D_b(m) = 221_184 * 1_000_000 + 2 * 16_384 * 548_576
	## = 221_184_000_000 + 17_975_738_368 = 239_159_738_368; D_a(w) = 16_384
	## * (2_097_152 + 2 * 1_048_576) = 68_719_476_736; D_b(w) = 16_384 * 2 *
	## 1_048_576 = 34_359_738_368. g = (239_159_738_368 - 621_096_206_336) -
	## (34_359_738_368 - 68_719_476_736) = -381_936_467_968 + 34_359_738_368
	## = -347_576_729_600 = -2 * 204_800 * (1_048_576 + 300_000 - 500_000);
	## h = 2 * 204_800 = 409_600. E(1) by its four changes: the
	## mercury, -(621_096_206_336 - 221_184) in a and 239_159_738_368 +
	## 221_184 in b; then the water on the sums so left (a's mercury
	## 299_999, b's 500_001), 16_384 * (2_097_152 + 599_998 + 1_497_152) +
	## 16_384 = 68_719_460_352 in a and -(16_384 * (1_000_002 + 1_097_152) -
	## 16_384) = -34_359_754_752 in b; together -347_576_320_000 = g + h.
	## E(2) = 2 * g + 4 * h = -695_151_820_800.
	## The same pair with k1 the water: the water down and the mercury up
	## raises the potential: g = 347_576_729_600, the other's negative, and
	## h the same, since it is the magnitude of the difference.
	## The lighter class as k1, a horizontal pair (hh = 0): a holds
	## [400_000, 648_576] and b [600_000, 448_576], k1 the water. The
	## water's slopes are equal, 16_384 * 2 * 1_048_576 in both cells;
	## D_a(m) = 221_184 * 800_000 + 2 * 16_384 * 648_576 = 198_199_738_368
	## and D_b(m) = 221_184 * 1_200_000 + 2 * 16_384 * 448_576 =
	## 280_119_738_368; g = 0 - 81_920_000_000 = -81_920_000_000 = -2 *
	## 204_800 * (600_000 - 400_000); h = 409_600.
	## Three classes, the middle one not exchanged, a vertical pair: rho =
	## [221_184, 40_960, 16_384], a holds [100_000, 200_000, 300_000] and b
	## [50_000, 400_000, 250_000], k1 the mercury and k2 the water. D_a(m)
	## = 221_184 * (2_097_152 + 200_000) + 2 * (40_960 * 200_000 + 16_384 *
	## 300_000) = 508_093_267_968 + 26_214_400_000 = 534_307_667_968;
	## D_b(m) = 221_184 * 100_000 + 2 * (40_960 * 400_000 + 16_384 *
	## 250_000) = 63_078_400_000; D_a(w) = 16_384 * (2_097_152 + 2 * 300_000
	## + 2 * 300_000) = 54_020_538_368; D_b(w) = 16_384 * (2 * 450_000 + 2 *
	## 250_000) = 22_937_600_000. g = -471_229_267_968 + 31_082_938_368 =
	## -440_146_329_600; h = 409_600 still: the sand between them stands in
	## the slopes and not in h.
	## Two neighbouring classes under a third, the lighter as k1, the same
	## cells side by side (hh = 0): k1 the water, k2 the sand. D_a(w) =
	## 16_384 * 1_200_000 = 19_660_800_000, D_b(w) = 22_937_600_000;
	## D_a(s) = 40_960 * (200_000 + 400_000) + 2 * 16_384 * 300_000 =
	## 34_406_400_000, D_b(s) = 40_960 * (100_000 + 800_000) + 2 * 16_384 *
	## 250_000 = 45_056_000_000. g = 3_276_800_000 - 10_649_600_000 =
	## -7_372_800_000; h = 2 * (40_960 - 16_384) = 49_152.
	## And 256 pairs drawn by FixedMath.hash32 (2 to 4 classes, densest
	## first, the lightest 2 to 1_000_001 and each denser one 1 to 15_000
	## more; class sums 1000 to 3_000_999 q; k1 and k2 two different
	## classes; either height): in every one h is positive and 2 *
	## |rho(k1) - rho(k2)|, and the whole form's change at a drawn t, 1 to
	## 1000, is g * t + h * t * t of the closed form, by the big-number
	## model. The draws are held not to be of one sort: both heights, k1
	## the denser and k1 the lighter, g of both signs. Break: form h from
	## the classes' sum or without the magnitude, leave a slope's lift or
	## its height out of the closed g, or take the slopes of a for b's.
	var water_mercury: Array = [221_184, 16_384]
	var three: Array = [221_184, 40_960, 16_384]
	var hand: Array = [
		_closed_and_whole(water_mercury, [300_000, 748_576], [500_000, 548_576], 0, 1, FRAC_ONE),
		_closed_and_whole(water_mercury, [300_000, 748_576], [500_000, 548_576], 1, 0, FRAC_ONE),
		_closed_and_whole(water_mercury, [400_000, 648_576], [600_000, 448_576], 1, 0, 0),
		_closed_and_whole(three, [100_000, 200_000, 300_000], [50_000, 400_000, 250_000], 0, 2, FRAC_ONE),
		_closed_and_whole(three, [100_000, 200_000, 300_000], [50_000, 400_000, 250_000], 2, 1, 0),
	]
	var hand_expected: Array = [
		[[-347_576_729_600, 409_600], -347_576_320_000, -695_151_820_800],
		[[347_576_729_600, 409_600], 347_577_139_200, 695_155_097_600],
		[[-81_920_000_000, 409_600], -81_919_590_400, -163_838_361_600],
		[[-440_146_329_600, 409_600], -440_145_920_000, -880_291_020_800],
		[[-7_372_800_000, 49_152], -7_372_750_848, -14_745_403_392],
	]
	var positive := 0
	var exact := 0
	var sorts := {}
	for n in range(256):
		var count := 2 + FixedMath.hash32(7, n, 0, 0) % 3
		var rho := PackedInt64Array()
		var sums_a := PackedInt64Array()
		var sums_b := PackedInt64Array()
		rho.resize(count)
		var density := 2 + FixedMath.hash32(7, n, 1, 0) % 1_000_000
		for k in range(count - 1, -1, -1):
			rho[k] = density
			density += 1 + FixedMath.hash32(7, n, 2, k) % 15_000
			sums_a.append(1000 + FixedMath.hash32(7, n, 3, k) % 3_000_000)
			sums_b.append(1000 + FixedMath.hash32(7, n, 4, k) % 3_000_000)
		var k1 := FixedMath.hash32(7, n, 5, 0) % count
		var k2 := (k1 + 1 + FixedMath.hash32(7, n, 6, 0) % (count - 1)) % count
		var hh := FRAC_ONE if FixedMath.hash32(7, n, 7, 0) % 2 == 1 else 0
		var t := 1 + FixedMath.hash32(7, n, 8, 0) % 1000
		var closed := LiqSettlePotential.xshare_gh_closed(rho, sums_a, sums_b, k1, k2, hh)
		if closed[1] > 0 and closed[1] == 2 * absi(rho[k1] - rho[k2]):
			positive += 1
		if _whole_change_is(rho, sums_a, sums_b, k1, k2, hh, t, closed[0] * t + closed[1] * t * t):
			exact += 1
		sorts["upper" if hh > 0 else "level"] = true
		sorts["denser" if k1 < k2 else "lighter"] = true
		sorts["down" if closed[0] < 0 else "up"] = true
	var drawn: Array = [positive, exact, sorts.size()]
	var drawn_expected: Array = [256, 256, 6]
	var ok := hand == hand_expected and drawn == drawn_expected
	var msg := "expected [[g, h] in closed form, E(1) and E(2) by the whole form] for mercury down through water in a vertical pair, the same with the water as k1, the water as k1 in a horizontal pair, mercury and water over a class between them, and water and sand under mercury %s, and of 256 drawn pairs [h positive and twice the classes' difference, the whole form's change at a drawn t equal to g * t + h * t * t, the sorts met (both heights, k1 denser and lighter, g of both signs)] %s; got %s, %s" % [
		str(hand_expected), str(drawn_expected), str(hand), str(drawn)]
	return H.result("xshare_gh_two_forms", ok, msg)


static func _test_optimum_level() -> Dictionary:
	## S13 for one class with neither cell over a cell (design 6.10, "level,
	## one liquid"): the interval is [F_a - FRAC_ONE, FRAC_ONE - F_b], wide,
	## and in a horizontal pair D_a - D_b = rho * 2 * (F_a - F_b), so t* =
	## t_g = 2 * rho * (F_a - F_b) / (4 * rho) = (F_a - F_b) / 2, truncated
	## toward 0 (B5): the remainder stays with the giver. Water at 500_005
	## beside 500_000: 163_840 / 65_536 is 2.5, so 2; mirrored, 500_000
	## beside 500_005: -163_840 / 65_536, so -2, where a floor gives -3 and
	## a pool would level one way and not the other. A difference of 4
	## gives 2 and -2 exactly, of 1 gives 0 both ways. The weights are not
	## read where no cell is over: the same with w_a = 25_600 and w_b = 0.
	## Mercury, another class density, gives the same 2: rho cancels.
	## Break: floor the quotient (-5 gives -3), shift it, or let a weight
	## into the interval of two cells with room.
	var water := PackedInt64Array([WATER])
	var mercury := PackedInt64Array([MERCURY])
	var got: Array[int] = []
	var fills: Array[Array] = [[500_005, 500_000], [500_000, 500_005], [500_004, 500_000], [500_000, 500_004], [500_001, 500_000], [500_000, 500_001]]
	for pair: Array in fills:
		var f_a: int = pair[0]
		var f_b: int = pair[1]
		got.append(LiqSettlePotential.optimum(water, PackedInt64Array([f_a]), PackedInt64Array([f_b]), 0, f_a, f_b, 0, 0, 0, true))
	got.append(LiqSettlePotential.optimum(water, PackedInt64Array([500_005]), PackedInt64Array([500_000]), 0, 500_005, 500_000, 25_600, 0, 0, true))
	got.append(LiqSettlePotential.optimum(water, PackedInt64Array([500_000]), PackedInt64Array([500_005]), 0, 500_000, 500_005, 25_600, 0, 0, true))
	got.append(LiqSettlePotential.optimum(mercury, PackedInt64Array([500_005]), PackedInt64Array([500_000]), 0, 500_005, 500_000, 0, 0, 0, true))
	got.append(LiqSettlePotential.optimum(mercury, PackedInt64Array([500_000]), PackedInt64Array([500_005]), 0, 500_000, 500_005, 0, 0, 0, true))
	var expected: Array[int] = [2, -2, 2, -2, 0, 0, 2, -2, 2, -2]
	var ok := got == expected
	var msg := "expected t* of water at fills differing by [5, -5, 4, -4, 1, -1], by 5 and -5 under a weight on a, and of mercury by 5 and -5 = %s; got %s" % [
		str(expected), str(got)]
	return H.result("potential_optimum_level", ok, msg)


static func _test_optimum_film() -> Dictionary:
	## S13 where the interval holds the gravity optimum (design 6.10, "a
	## film tops its cell up to the quantum"): a film particle of 80_000 q
	## of mercury in the upper cell a of a vertical pair over a cell b at
	## 968_726 q of mercury. A = 80_000 - 1_048_576 = -968_576, B = 968_726
	## - 1_048_576 = -79_850, A + B <= 0: the interval is [A, -B] =
	## [-968_576, 79_850], its top the room b has. D_a = 221_184 * (2 *
	## 1_048_576 + 2 * 80_000) = 221_184 * 2_257_152 = 499_245_907_968, D_b
	## = 221_184 * 1_937_452 = 428_533_383_168, D_a - D_b = 70_712_524_800
	## = 221_184 * 319_700, and t_g = 70_712_524_800 / 884_736 = 79_925,
	## past the top: t* = 79_850, which fills b to FRAC_ONE exactly and
	## leaves 150 q above. With b at 968_576 (room 80_000) the top is
	## 80_000 and t_g = (2_097_152 + 160_000 - 1_937_152) / 4 = 80_000: the
	## whole film. With b at 900_000 the top is 148_576 and t_g =
	## (2_257_152 - 1_800_000) / 4 = 114_288, more than the film holds: S13
	## is the optimum alone, and holding it to the particles is the
	## share's (S10). Break: hold t_g to nothing (79_925 puts b 75 q over a
	## cell), take the interval's top as FRAC_ONE - F_a, or leave hh out of
	## D_a (t_g reads -444_363 and the film never seats).
	var rho := PackedInt64Array([MERCURY])
	var film := PackedInt64Array([80_000])
	var below := PackedInt64Array([968_726])
	var d_a := LiqSettlePotential.slope(rho, film, 0, FRAC_ONE)
	var d_b := LiqSettlePotential.slope(rho, below, 0, 0)
	var got: Array[int] = [
		d_a, d_b, LiquidMath.div_oriented_i64(d_a - d_b, 4 * MERCURY), FRAC_ONE - 968_726,
		LiqSettlePotential.optimum(rho, film, below, 0, 80_000, 968_726, 0, 0, FRAC_ONE, true),
		LiqSettlePotential.optimum(rho, film, PackedInt64Array([968_576]), 0, 80_000, 968_576, 0, 0, FRAC_ONE, true),
		LiqSettlePotential.optimum(rho, film, PackedInt64Array([900_000]), 0, 80_000, 900_000, 0, 0, FRAC_ONE, true),
	]
	var expected: Array[int] = [499_245_907_968, 428_533_383_168, 79_925, 79_850, 79_850, 80_000, 114_288]
	var ok := got == expected
	var msg := "expected [D_a, D_b, t_g, the interval's top, t* over a cell at 968726, at 968576, at 900000] = %s; got %s" % [str(expected), str(got)]
	return H.result("potential_optimum_film", ok, msg)


static func _test_optimum_compression_point() -> Dictionary:
	## S13 where a cell must stay over a cell (A + B > 0): the compression
	## term is least at t_c = (2 * (A - B) + w_a - w_b) / 4, truncated
	## toward 0 and held in [-B, A], and the interval is that one point,
	## whatever gravity would have. Water in a vertical pair, F_a =
	## FRAC_ONE + 100_000 over F_b = FRAC_ONE - 20_000 (A = 100_000, B =
	## -20_000, the interval [20_000, 100_000]): at weights 0, t_c = 2 *
	## 120_000 / 4 = 60_000, and both cells end 40_000 over; gravity's t_g
	## there is (2 * 1_048_576 + 2 * 120_000) / 4 = 584_288 and does not
	## move the point. With p_a = 100 and p_b = 0 (w_a = 25_600): (240_000 +
	## 25_600) / 4 = 66_400, more passes toward the lower pressure. With
	## p_b = 10_000 (w_b = 2_560_000): (240_000 - 2_560_000) / 4 = -580_000,
	## held at -B = 20_000: b is filled to a cell exactly and takes no
	## excess. With p_a = 10_000: (240_000 + 2_560_000) / 4 = 700_000, held
	## at A = 100_000: a's whole excess. Truncation: F_a one more (A =
	## 100_001) gives 240_002 / 4 = 60_000; both cells over, A = 31 and B =
	## 10, gives 42 / 4 = 10, and mirrored, A = 10 and B = 31, -42 / 4 =
	## -10 (a floor gives -11), the interval [-31, 10]; with w_b = 256
	## there, (-42 - 256) / 4 = -74, held at -B = -31, and with w_a = 256,
	## (-42 + 256) / 4 = 53, held at A = 10. The twin holds the numerator
	## between -4 * B and 4 * A and then divides, which is the same number
	## (the truncation is monotone and exact at both ends) and keeps the
	## quotient a word at any pressure (N3, the range row
	## potential_range_compression_point). Break: floor the quotient, drop
	## the weights, hold the point in [A, -B], or let t_g move it.
	var rho := PackedInt64Array([WATER])
	var got: Array[int] = []
	var cases: Array[Array] = [
		[100_000, -20_000, 0, 0], [100_000, -20_000, 100, 0], [100_000, -20_000, 0, 10_000], [100_000, -20_000, 10_000, 0],
		[100_001, -20_000, 0, 0], [31, 10, 0, 0], [10, 31, 0, 0], [10, 31, 0, 1], [10, 31, 1, 0],
	]
	for c: Array in cases:
		var f_a: int = FRAC_ONE + c[0]
		var f_b: int = FRAC_ONE + c[1]
		var p_a: int = c[2]
		var p_b: int = c[3]
		var w_a := LiqSettlePotential.weight(p_a)
		var w_b := LiqSettlePotential.weight(p_b)
		got.append(LiqSettlePotential.optimum(rho, PackedInt64Array([f_a]), PackedInt64Array([f_b]), 0, f_a, f_b, w_a, w_b, FRAC_ONE, true))
	var expected: Array[int] = [60_000, 66_400, 20_000, 100_000, 60_000, 10, -10, -31, 10]
	var a_over := FRAC_ONE + 100_000
	var b_under := FRAC_ONE - 20_000
	var t_g := LiquidMath.div_oriented_i64(
		LiqSettlePotential.slope(rho, PackedInt64Array([a_over]), 0, FRAC_ONE) - LiqSettlePotential.slope(rho, PackedInt64Array([b_under]), 0, 0), 4 * WATER)
	var ok := got == expected and t_g == 584_288
	var msg := "expected t* for [A, B, p_a, p_b] of %s = %s, with gravity's own optimum in the first at 584288; got %s and %d" % [
		str(cases), str(expected), str(got), t_g]
	return H.result("potential_optimum_compression_point", ok, msg)


static func _test_optimum_gravity_closed() -> Dictionary:
	## N5's closed pass: with gravity false the share's t_g reads 0 and no
	## slope is formed, so t* is 0 held in compression's interval. The film
	## of potential_optimum_film (the interval [-968_576, 79_850]): 0,
	## where the open guard gives 79_850; sorting and levelling wait. A
	## cell 30_000 over beside a cell with room for 50_000 (A = 30_000, B =
	## -50_000, the interval [30_000, 50_000]): 0 held at 30_000, a's
	## whole excess and no more, so relief is not guarded. Mirrored (A =
	## -50_000, B = 30_000, the interval [-50_000, -30_000]): -30_000. A
	## compression point stands as it is: A = 100_000, B = -20_000 at
	## weights 0 gives 60_000, as with the guard open. The sums handed in
	## are not read: the same answers with class sums that would give
	## another t_g (all of the fill in class 0, or none). Break: form t_g
	## with the guard closed, or return 0 without holding it in the
	## interval (the over-full cell keeps its excess).
	var rho := PackedInt64Array([MERCURY, WATER])
	var none := PackedInt64Array([0, 0])
	var got: Array[int] = [
		LiqSettlePotential.optimum(rho, PackedInt64Array([80_000, 0]), PackedInt64Array([968_726, 0]), 0, 80_000, 968_726, 0, 0, FRAC_ONE, false),
		LiqSettlePotential.optimum(rho, PackedInt64Array([80_000, 0]), PackedInt64Array([968_726, 0]), 0, 80_000, 968_726, 0, 0, FRAC_ONE, true),
		LiqSettlePotential.optimum(rho, PackedInt64Array([FRAC_ONE + 30_000, 0]), PackedInt64Array([FRAC_ONE - 50_000, 0]), 0,
			FRAC_ONE + 30_000, FRAC_ONE - 50_000, 0, 0, 0, false),
		LiqSettlePotential.optimum(rho, none, none, 0, FRAC_ONE + 30_000, FRAC_ONE - 50_000, 0, 0, 0, false),
		LiqSettlePotential.optimum(rho, none, none, 0, FRAC_ONE - 50_000, FRAC_ONE + 30_000, 0, 0, 0, false),
		LiqSettlePotential.optimum(rho, none, none, 0, FRAC_ONE + 100_000, FRAC_ONE - 20_000, 0, 0, FRAC_ONE, false),
		LiqSettlePotential.optimum(rho, none, none, 0, 500_005, 500_000, 0, 0, 0, false),
	]
	var expected: Array[int] = [0, 79_850, 30_000, 30_000, -30_000, 60_000, 0]
	var ok := got == expected
	var msg := "expected [the film's t* with the guard closed and open, a cell 30000 over beside room for 50000 with its sums and with none, mirrored, the compression point of 100000 over beside 20000 under, two level cells] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("potential_optimum_gravity_closed", ok, msg)


static func _test_weight_clamps() -> Dictionary:
	## S6's weight, w = SETTLE_PV_W * max(0, p): the stage 8 pressure
	## clamped at 0 from below (design 7.2), so a suction never pulls an
	## excess. weight(-5) = 0, weight(0) = 0, weight(1) = 256, weight(100)
	## = 25_600, and at the largest pressure a word holds, 2_147_483_647,
	## 256 * 2_147_483_647 = 549_755_813_632 = 2^39 - 256: w is under 2^39
	## for every pressure, which N2 and N3 lean on. The most negative word
	## reads 0. Break: drop the clamp (weight(-5) reads -1280), or scale by
	## another constant.
	var got: Array[int] = []
	for p: int in [-5, 0, 1, 100, WORD_MAX, -WORD_MAX - 1]:
		got.append(LiqSettlePotential.weight(p))
	var expected: Array[int] = [0, 0, 256, 25_600, 549_755_813_632, 0]
	var ok := got == expected and got[4] == TWO_40 / 2 - 256
	var msg := "expected weight of [-5, 0, 1, 100, 2^31 - 1, -2^31] = %s; got %s" % [str(expected), str(got)]
	return H.result("potential_weight_clamps", ok, msg)


static func _test_guard_edges() -> Dictionary:
	## N5's gravity guard: a pass forms gravity only when ((rho_hi * x_hi
	## >> 20) + 1) * (FRAC_ONE + f_hi + x_hi) < 2^40 = 1_099_511_627_776.
	## A whole cell's particle of mercury, x_hi = 1_048_576 and rho_hi =
	## 221_184: the first factor is 221_184 + 1 = 221_185 and m = 2_097_152
	## + f_hi; 221_185 * 4_971_004 = 1_099_511_519_740 is under 2^40 and
	## 221_185 * 4_971_005 = 1_099_511_740_925 is not, so the guard is open
	## at f_hi = 4_971_004 - 2_097_152 = 2_873_852 and closed at 2_873_853,
	## 2.74 cells. A quarter-cell particle (the size rule's bound, 262_144):
	## rho_hi * x_hi = 57_982_058_496, >> 20 is 55_296, the factor 55_297,
	## m = 1_310_720 + f_hi; 55_297 * 19_883_748 = 1_099_511_613_156 is
	## under and 55_297 * 19_883_749 = 1_099_511_668_453 is not: open at
	## f_hi = 18_573_028 and closed one past, 17.7 cells. The design's two
	## other figures the same way: a spawn-size particle of mercury
	## (131_072; factor 27_649, m up to 39_766_777) open at 38_587_129 and
	## closed one past, 36.8 cells, past PORTION_MAX_Q's 32; water with a
	## whole-cell particle (factor 16_385, m up to 67_104_768) open at
	## 65_007_616 and closed one past, 62 cells. The comparison is strict:
	## a class of 16_383 with a whole-cell particle has the factor 16_383 +
	## 1 = 2^14, and at f_hi = 65_011_712 m is 67_108_864 = 2^26 and the
	## product 2^40 exactly, closed, where at 65_011_711 it is 2^40 -
	## 16_384, open. A resting pair is far inside: two full cells of
	## mercury in spawn-size particles, open. Break: leave the + 1 out (the
	## first edge moves to 2_873_874), leave x_hi out of m, or compare with
	## <=.
	var got: Array[bool] = [
		LiqSettlePotential.guard_open(1_048_576, MERCURY, 2_873_852), LiqSettlePotential.guard_open(1_048_576, MERCURY, 2_873_853),
		LiqSettlePotential.guard_open(262_144, MERCURY, 18_573_028), LiqSettlePotential.guard_open(262_144, MERCURY, 18_573_029),
		LiqSettlePotential.guard_open(131_072, MERCURY, 38_587_129), LiqSettlePotential.guard_open(131_072, MERCURY, 38_587_130),
		LiqSettlePotential.guard_open(1_048_576, WATER, 65_007_616), LiqSettlePotential.guard_open(1_048_576, WATER, 65_007_617),
		LiqSettlePotential.guard_open(1_048_576, 16_383, 65_011_711), LiqSettlePotential.guard_open(1_048_576, 16_383, 65_011_712),
		LiqSettlePotential.guard_open(131_072, MERCURY, 1_048_576), LiqSettlePotential.guard_open(1_048_576, MERCURY, 2_873_874),
	]
	var expected: Array[bool] = [true, false, true, false, true, false, true, false, true, false, true, false]
	var products: Array[int] = [221_185 * 4_971_004, 221_185 * 4_971_005, 55_297 * 19_883_748, 55_297 * 19_883_749, 16_384 * 67_108_864]
	var products_expected: Array[int] = [1_099_511_519_740, 1_099_511_740_925, 1_099_511_613_156, 1_099_511_668_453, 1_099_511_627_776]
	var ok := got == expected and products == products_expected and products[0] < TWO_40 and products[1] >= TWO_40 and products[4] == TWO_40
	var msg := "expected guard_open at each edge and one past for [a whole-cell particle of mercury at 2873852, a quarter-cell one at 18573028, a spawn-size one at 38587129, water's whole-cell particle at 65007616, a class of 16383 at 65011711, where one past is 2^40 exactly], two full cells of mercury, and the whole-cell particle at 2873874 = %s, the products at the first two edges and the exact one %s; got %s, %s" % [
		str(expected), str(products_expected), str(got), str(products)]
	return H.result("potential_guard_edges", ok, msg)


static func _test_range_compression_point() -> Dictionary:
	## The range row of N3 (design 7.3; exact T3): the numerator of S13's
	## compression point, 2 * (A - B) + w_a - w_b, is under 2^40 in
	## magnitude for every fill and pressure a word holds, and the point
	## is held between two words. fits_40 is its predicate, asserted in
	## optimum where the numerator is formed (its edges: 2^40 - 1 in, 2^40
	## out, either sign). The widest a state can hand in: F_a at the
	## largest word, 2_147_483_647 (A = 2_146_435_071), beside an empty
	## cell (B = -1_048_576), under the largest pressure in a and none in
	## b, w_a = 549_755_813_632: the numerator is 2 * 2_147_483_647 +
	## 549_755_813_632 = 554_050_780_926, under 2^40 = 1_099_511_627_776 by
	## the big-number model. Its quarter, 138_512_695_231, is past every
	## word (2^37), and held in [-B, A] it is A = 2_146_435_071: the
	## excess of a whole. LiquidMath.div_oriented_i64 asserts a quotient
	## that is a signed word, so the twin holds the numerator between -4 *
	## B = 4_194_304 and 4 * A = 8_585_740_284 before it divides, the same
	## number by another road (potential_optimum_compression_point), and
	## the quotient is a word at any pressure. Mirrored (F_a = 0, F_b =
	## 2_147_483_647, the pressure in b): -554_050_780_926, held at -B =
	## -2_146_435_071. With the guard closed as it is at such fills
	## (gravity false) the point is t*. Break: divide before holding (the
	## helper's assert stops the twin at a pressure difference past 2^25),
	## drop the assert on the numerator, or let fits_40 take 2^40.
	var rho := PackedInt64Array([WATER])
	var none := PackedInt64Array([0])
	var w_top := LiqSettlePotential.weight(WORD_MAX)
	var numerator := 2 * ((WORD_MAX - FRAC_ONE) - (0 - FRAC_ONE)) + w_top
	var got: Array[int] = [
		WORD_MAX - FRAC_ONE, numerator, numerator / 4,
		LiqSettlePotential.optimum(rho, none, none, 0, WORD_MAX, 0, w_top, 0, FRAC_ONE, false),
		LiqSettlePotential.optimum(rho, none, none, 0, 0, WORD_MAX, 0, w_top, FRAC_ONE, false),
		LiqSettlePotential.optimum(rho, none, none, 0, WORD_MAX, 0, 0, w_top, FRAC_ONE, false),
	]
	var expected: Array[int] = [2_146_435_071, 554_050_780_926, 138_512_695_231, 2_146_435_071, -2_146_435_071, 1_048_576]
	var modelled := BigIntHelpers.sum(BigIntHelpers.product(BigIntHelpers.of(2), BigIntHelpers.of(WORD_MAX)), BigIntHelpers.of(549_755_813_632))
	var true_value := (BigIntHelpers.compare(modelled, BigIntHelpers.of(numerator)) == 0
		and BigIntHelpers.compare(BigIntHelpers.of(numerator), BigIntHelpers.of(TWO_40)) < 0 and not LiquidMath.fits_i32(numerator / 4))
	var fits: Array[bool] = []
	for v: int in [numerator, -numerator, TWO_40 - 1, TWO_40, -TWO_40]:
		fits.append(LiqSettlePotential.fits_40(v))
	var fits_expected: Array[bool] = [true, true, true, false, false]
	var asserted := _asserting("optimum", "fits_40")
	var ok := got == expected and true_value and fits == fits_expected and asserted == 1
	var msg := "expected [A, the numerator, its quarter, t* of the widest state, mirrored, and with the pressure in the emptier cell (held at -B)] = %s, the numerator the big-number model's and under 2^40 with a quarter past a word, fits_40 of [it, its negative, 2^40 - 1, 2^40, -2^40] = %s, one line of optimum asserting it; got %s, true value %s, %s, %d asserting line(s)" % [
		str(expected), str(fits_expected), str(got), str(true_value), str(fits), asserted]
	return H.result("potential_range_compression_point", ok, msg)


static func _test_range_slope() -> Dictionary:
	## The range row of N4 (design 7.3; exact T3): a slope D is at most 2 *
	## rho_k * (hh + F), under 2^53 for a word fill, and the gravity
	## optimum (D_a - D_b) / (4 * rho_k) is under (hh + F) / 2, a word.
	## slope_fits is its predicate, 0 to 2^53 - 1, asserted in slope where
	## D is formed. (a) The top: the densest class the table admits, rho =
	## 67_108_863 >> 6 = 1_048_575, alone in the upper cell (hh = 2^20) at
	## the largest word fill, 2_147_483_647: D = 1_048_575 * (2_097_152 +
	## 4_294_967_294) = 1_048_575 * 4_297_064_446 =
	## 4_505_794_351_464_450, the big-number model's product, under 2^53 =
	## 9_007_199_254_740_992 (2^52.0). (b) The same fill with a lighter
	## class above: rho [1_048_575, 1_048_574] holding [1, 2_147_483_646]:
	## D_0 = 1_048_575 * (2_097_152 + 2) + 2 * (1_048_574 * 2_147_483_646)
	## = 2_199_023_255_550 + 4_503_591_033_241_608 =
	## 4_505_790_056_497_158, under (a)'s figure, which is the bound 2 *
	## rho_k * (hh + F): the lifted classes are no denser than class k. (c)
	## The optimum's quotient against an empty lower cell (D_b = 0): (a)'s
	## D over 4 * 1_048_575 is 4_297_064_446 / 4 = 1_074_266_111, a word,
	## which div_oriented_i64 asserts. Break: let slope_fits take 2^53 or
	## a negative slope, drop its assert, or weigh a lifted class twice
	## over.
	var top := PackedInt64Array([1_048_575])
	var full := PackedInt64Array([WORD_MAX])
	var d_top := LiqSettlePotential.slope(top, full, 0, FRAC_ONE)
	var two := PackedInt64Array([1_048_575, 1_048_574])
	var d_two := LiqSettlePotential.slope(two, PackedInt64Array([1, WORD_MAX - 1]), 0, FRAC_ONE)
	var d_empty := LiqSettlePotential.slope(top, PackedInt64Array([0]), 0, 0)
	var got: Array[int] = [d_top, d_two, d_empty, LiquidMath.div_oriented_i64(d_top - d_empty, 4 * 1_048_575), (FRAC_ONE + WORD_MAX) / 2]
	var expected: Array[int] = [4_505_794_351_464_450, 4_505_790_056_497_158, 0, 1_074_266_111, 1_074_266_111]
	var modelled := BigIntHelpers.sum(
		BigIntHelpers.product(BigIntHelpers.of(1_048_575), BigIntHelpers.of(2_097_154)), BigIntHelpers.product(BigIntHelpers.of(2_097_148), BigIntHelpers.of(2_147_483_646)))
	var true_values := (_same(d_top, [1_048_575, 4_297_064_446]) and BigIntHelpers.compare(BigIntHelpers.of(d_top), BigIntHelpers.of(TWO_53)) < 0
		and BigIntHelpers.compare(BigIntHelpers.of(d_two), modelled) == 0
		and BigIntHelpers.compare(BigIntHelpers.of(d_two), BigIntHelpers.of(d_top)) < 0)
	var fits: Array[bool] = []
	for d: int in [0, d_top, TWO_53 - 1, TWO_53, -1]:
		fits.append(LiqSettlePotential.slope_fits(d))
	var fits_expected: Array[bool] = [true, true, true, false, false]
	var asserted := _asserting("slope", "slope_fits")
	var ok := got == expected and true_values and fits == fits_expected and asserted == 1
	var msg := "expected [D of the densest class alone at the largest word fill in the upper cell, D_0 with a lighter class above at the same fill, D of an empty lower cell, the optimum's quotient, (hh + F) / 2] = %s, each the big-number model's and under 2^53, slope_fits of [0, the top D, 2^53 - 1, 2^53, -1] = %s, one line of slope asserting it; got %s, true values %s, %s, %d asserting line(s)" % [
		str(expected), str(fits_expected), str(got), str(true_values), str(fits), asserted]
	return H.result("potential_range_slope", ok, msg)


static func _test_range_class_density() -> Dictionary:
	## The range row of N8 (design 7.2 and 7.3; exact T3): a class is
	## density_q >> SETTLE_RHO_SHIFT (6), and the table check admits
	## density_q from 131 to 67_108_863, so a class density is 2 to
	## 1_048_575: at least 2, so that no division by one needs a shield,
	## and under 2^20, so that rho_k times an amount is under 2^40.
	## class_fits is the predicate, asserted in class_of where the class
	## is formed. class_of(131) = 2 (131 = 2 * 64 + 3), as is class_of(128)
	## and class_of(191); class_of(67_108_863) = 1_048_575 (2^26 - 1 over
	## 64). One past each end is read off the shift itself, since class_of
	## would stop: 127 >> 6 = 1 and 67_108_864 >> 6 = 1_048_576, and
	## class_fits refuses both, with 0 and a negative value. The
	## registry's classes (design 6.3): mercury 14_155_776 gives 221_184,
	## sand 2_621_440 gives 40_960, water 1_048_576 gives 16_384, steam 629
	## gives 9. Two substances whose density_q agree above their low 6
	## bits are one class: 1_048_639 is water's 16_384 still, 1_048_640 is
	## 16_385. Break: shift by 5 or 7, let class_fits take 1 or 2^20, or
	## drop the assert.
	var got: Array[int] = [
		LiqSettlePotential.class_of(131), LiqSettlePotential.class_of(128), LiqSettlePotential.class_of(191), LiqSettlePotential.class_of(67_108_863),
		127 >> LiquidConstants.SETTLE_RHO_SHIFT, 67_108_864 >> LiquidConstants.SETTLE_RHO_SHIFT,
		LiqSettlePotential.class_of(14_155_776), LiqSettlePotential.class_of(2_621_440), LiqSettlePotential.class_of(1_048_576), LiqSettlePotential.class_of(629),
		LiqSettlePotential.class_of(1_048_639), LiqSettlePotential.class_of(1_048_640),
	]
	var expected: Array[int] = [2, 2, 2, 1_048_575, 1, 1_048_576, MERCURY, SAND, WATER, 9, 16_384, 16_385]
	var fits: Array[bool] = []
	for rho: int in [2, 1, 1_048_575, 1_048_576, 0, -1, MERCURY, 9]:
		fits.append(LiqSettlePotential.class_fits(rho))
	var fits_expected: Array[bool] = [true, false, true, false, false, false, true, true]
	var asserted := _asserting("class_of", "class_fits")
	var ok := got == expected and fits == fits_expected and asserted == 1
	var msg := "expected [class_of 131, 128, 191, 67108863, the shift of 127 and of 67108864, class_of mercury's, sand's, water's and steam's density_q, of 1048639 and 1048640] = %s, class_fits of [2, 1, 1048575, 1048576, 0, -1, mercury's, steam's] = %s, one line of class_of asserting it; got %s, %s, %d asserting line(s)" % [
		str(expected), str(fits_expected), str(got), str(fits), asserted]
	return H.result("potential_range_class_density", ok, msg)


static func _test_xshare_range_quotient() -> Dictionary:
	## The range row of N7 (design 7.3; exact T3): the exchange's words.
	## g is a difference of four slopes, each 0 to 2^53 - 1 (N4), so it is
	## under 2^55 = 36_028_797_018_963_968 in magnitude (fits_55: 2^55 - 1
	## fits either way, 2^55 does not). h = 2 * |rho(k1) - rho(k2)| is
	## positive and under 2^21 = 2_097_152 (xshare_h_fits: 1 and 2^21 - 1
	## fit; 0, 2^21 and -2 do not), so 2 * h is under 2^22: the largest a
	## table gives is 2 * (1_048_575 - 2) = 2_097_146, the two ends of
	## N8's range.
	## At the top of the stage's words: a vertical pair of the two end
	## classes, rho = [1_048_575, 2], a holding 2_147_483_645 q of the
	## denser and 2 q of the lighter, the largest fill a word holds, over
	## b's 2 q of the lighter. The slope of the denser in a is 1_048_575 *
	## (2_097_152 + 4_294_967_290) + 2 * 2 * 2 = 4_505_794_347_270_158,
	## under 2^53 (N4), and by the two-class figure g = h * (s_b - s_a -
	## hh) = -2 * 1_048_573 * (1_048_576 + 2_147_483_645) =
	## -4_505_785_753_141_266 (2^52.0), h = 2_097_146. The whole form
	## agrees there (the big-number model, _whole_change_is: a term of it
	## is near 2^83): the change at t = 1 is g + h =
	## -4_505_785_751_044_120 and at t = 2 it is 2 * g + 4 * h =
	## -9_011_571_497_893_948, past 2^53 and under 2^55.
	## The quotient -g / (2 * h) is compared with t_max as |g| >= 2 * h *
	## t_max before it is formed, so that what is divided has a quotient
	## under t_max, at most 2^20: a word (the product is under 2^22 *
	## 2^20). At the top pair the quotient would be 1_074_266_110 and the
	## amount is t_max. With h = 2_097_146 and t_max = FRAC_ONE the product
	## is 4_398_033_928_192: g = -4_398_033_928_192 gives t_max, 1_048_576,
	## and one quantum less of |g| gives 1_048_575, the quotient. With g =
	## -(2^55 - 1) and h = 1 the quotient, 2^54 - 1, is no word and is
	## never formed: the amount is t_max, 1_048_576, or 0 for a t_max of
	## 0. At the low end g = -2 * h gives 1 and one quantum less of |g|
	## gives 0. (The first law's measured form, xshare_gh, stood in this
	## row with its two lines on E(1) and E(2); it left with that law.)
	## Break: divide before the comparison, compare with > (the quotient
	## at the edge is t_max either way, but one past the range the
	## division would be formed), let fits_55 take 2^55, or let
	## xshare_h_fits take 0 (a division by 0) or 2^21.
	var two_55 := 1 << 55
	var two_21 := 1 << 21
	var fits: Array = [
		LiqSettlePotential.fits_55(two_55 - 1), LiqSettlePotential.fits_55(two_55), LiqSettlePotential.fits_55(1 - two_55),
		LiqSettlePotential.fits_55(-two_55), LiqSettlePotential.xshare_h_fits(1), LiqSettlePotential.xshare_h_fits(2_097_146),
		LiqSettlePotential.xshare_h_fits(two_21 - 1), LiqSettlePotential.xshare_h_fits(two_21), LiqSettlePotential.xshare_h_fits(0),
		LiqSettlePotential.xshare_h_fits(-2),
	]
	var fits_expected: Array = [true, false, true, false, true, true, true, false, false, false]
	var rho := PackedInt64Array([1_048_575, 2])
	var of_a := PackedInt64Array([WORD_MAX - 2, 2])
	var of_b := PackedInt64Array([0, 2])
	var gh := LiqSettlePotential.xshare_gh_closed(rho, of_a, of_b, 0, 1, FRAC_ONE)
	var top: Array = [
		Array(gh), _whole_change_is(rho, of_a, of_b, 0, 1, FRAC_ONE, 1, -4_505_785_751_044_120),
		_whole_change_is(rho, of_a, of_b, 0, 1, FRAC_ONE, 2, -9_011_571_497_893_948), _whole_change_is(rho, of_a, of_b, 0, 1, FRAC_ONE, 2, -9_011_571_497_893_947),
		gh[0] + gh[1], 2 * gh[0] + 4 * gh[1], LiqSettlePotential.slope(rho, of_a, 0, FRAC_ONE),
	]
	var top_expected: Array = [
		[-4_505_785_753_141_266, 2_097_146], true, true, false, -4_505_785_751_044_120, -9_011_571_497_893_948, 4_505_794_347_270_158,
	]
	var edge := 2 * 2_097_146 * FRAC_ONE
	var amounts: Array = [
		edge, LiqSettlePotential.xshare_amount(-4_505_785_753_141_266, 2_097_146, FRAC_ONE), LiqSettlePotential.xshare_amount(-edge, 2_097_146, FRAC_ONE),
		LiqSettlePotential.xshare_amount(1 - edge, 2_097_146, FRAC_ONE), LiqSettlePotential.xshare_amount(1 - two_55, 1, FRAC_ONE),
		LiqSettlePotential.xshare_amount(1 - two_55, 1, 0), LiqSettlePotential.xshare_amount(-4_194_292, 2_097_146, FRAC_ONE),
		LiqSettlePotential.xshare_amount(-4_194_291, 2_097_146, FRAC_ONE),
	]
	var amounts_expected: Array = [4_398_033_928_192, 1_048_576, 1_048_576, 1_048_575, 1_048_576, 0, 1, 0]
	var asserting: Array = [
		_lines("static func xshare_gh_closed(", "\\bassert\\(fits_55\\(g\\) and xshare_h_fits\\(h\\)"),
		_lines("static func xshare_amount(", "\\bassert\\(fits_55\\(g\\) and xshare_h_fits\\(h\\)"),
		_lines("static func xshare_amount(", "\\bassert\\(t_max >= 0 and t_max <= FRAC_ONE\\b"),
		_lines("static func xshare_amount(", "\\bif -g >= twice \\* t_max:"),
		_lines("static func xshare_gh_closed(", "\\bassert\\(k1 != k2\\b"),
	]
	var asserting_expected: Array = [1, 1, 1, 1, 1]
	var ok := fits == fits_expected and top == top_expected and amounts == amounts_expected and asserting == asserting_expected
	var msg := "expected fits_55 of [2^55 - 1, 2^55, 1 - 2^55, -2^55] and xshare_h_fits of [1, 2_097_146, 2^21 - 1, 2^21, 0, -2] = %s, at the top pair [[g, h] in closed form, the whole form's change at t = 1 equal to -4_505_785_751_044_120, at t = 2 to -9_011_571_497_893_948, to one quantum more, g + h, 2 * g + 4 * h, the denser class's slope in a] %s, [2 * h * t_max at the top, xshare_amount at the top pair's g, at -2 * h * t_max, one quantum short of it, at g = 1 - 2^55 with h = 1 for t_max 2^20 and for t_max 0, at g = -2 * h and one quantum short of it] %s, and one line each for [the bound of g and h in closed form and where the amount is formed, t_max's range, the comparison before the division, two different classes] %s; got %s, %s, %s, %s" % [
		str(fits_expected), str(top_expected), str(amounts_expected), str(asserting_expected), str(fits), str(top), str(amounts), str(asserting)]
	return H.result("xshare_range_quotient", ok, msg)
