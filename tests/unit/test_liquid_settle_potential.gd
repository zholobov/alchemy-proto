class_name TestLiquidSettlePotential
extends RefCounted
## Unit tests for LiqSettlePotential, the arithmetic of the settle stage
## (settling design 2026-11-23, 6.4's S6, 6.5's S13, the worked figures of
## 6.10, the scales of 7.2 and the bounds N2 to N5 and N8 of 7.3; plan
## Task 2): the potential valued by its change, the optimum of a share,
## the order of two values and the bounds' predicates. Nothing here runs a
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
const TWO_60 := 1_152_921_504_606_846_976
const TWO_62 := 4_611_686_018_427_387_904


static func run_tests() -> Array:
	return [
		_test_changes_match_whole_forms(),
		_test_three_classes_slope(),
		_test_worked_change(),
		_test_first_swap_value(),
		_test_optimum_level(),
		_test_optimum_film(),
		_test_optimum_compression_point(),
		_test_optimum_gravity_closed(),
		_test_pv_lower_pressure(),
		_test_weight_clamps(),
		_test_lexicographic(),
		_test_guard_edges(),
		_test_range_comp_change(),
		_test_range_compression_point(),
		_test_range_slope(),
		_test_range_gravity(),
		_test_range_class_density(),
	]


static func _comp_whole(fill: int, w: int) -> int:
	## S6's compression term of one cell formed whole, e * e + e * w: the
	## tests' own form, for small numbers only.
	var e := maxi(0, fill - FRAC_ONE)
	return e * e + e * w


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


static func _test_changes_match_whole_forms() -> Dictionary:
	## S6 is compared by its change and never formed whole (design 6.4): a
	## cell's compression changes by (e' - e) * (e' + e + w) and its gravity
	## term by x * (D + rho_k * x), D = rho_k * (2 * hh + 2 * b_k + 2 * s_k)
	## + 2 * L_k. Each is held here against the difference of the whole
	## form (_comp_whole, _grav2_whole) and against its hand figure.
	## Compression, w = 5, fills written as their excess over FRAC_ONE: 3 to
	## 7 is (7 - 3) * (7 + 3 + 5) = 60, the whole forms 9 + 15 = 24 and 49 +
	## 35 = 84; back, -60; from 2 under to 4 over (e = 0) 4 * (4 + 0 + 5) =
	## 36 = 16 + 20; from 2 under to 1 under 0; from 7 over to 2 under (0 -
	## 7) * (0 + 7 + 5) = -84. Gravity, one class of rho 3 holding 10: in
	## cell a of a vertical pair (hh = FRAC_ONE = 1_048_576) D = 3 *
	## (2_097_152 + 20) = 6_291_516 and a gain of 4 is 4 * (6_291_516 + 12)
	## = 25_166_112, the whole forms 3 * 10 * 2_097_162 = 62_914_860 and 3 *
	## 14 * 2_097_166 = 88_080_972; in cell b (hh = 0) D = 60 and a loss of
	## 4 is -4 * (60 - 12) = -192, the whole forms 300 and 3 * 6 * 6 = 108.
	## Two classes, rho [5, 2] holding [6, 9]. In b: whole 5 * 6 * 6 + 2 * 9
	## * (12 + 9) = 558; the denser gains 2: D_0 = 5 * 12 + 2 * (2 * 9) =
	## 96 (the 36 is the lighter class lifted), 2 * (96 + 10) = 212, whole
	## 320 + 2 * 9 * 25 = 770; the lighter loses 3: D_1 = 2 * (12 + 18) =
	## 60 (the 12 is the denser class under it), -3 * (60 - 6) = -162,
	## whole 180 + 2 * 6 * 18 = 396. In a: whole 30 * 2_097_158 + 18 *
	## 2_097_173 = 100_663_854; the denser loses 2: D_0 = 5 * 2_097_164 +
	## 36 = 10_485_856, -2 * (10_485_856 - 10) = -20_971_692, whole 20 *
	## 2_097_156 + 18 * 2_097_169 = 79_692_162; the lighter gains 3: D_1 =
	## 2 * (2_097_152 + 12 + 18) = 4_194_364, 3 * (4_194_364 + 6) =
	## 12_583_110, whole 62_914_740 + 24 * 2_097_176 = 113_246_964. excess
	## is max(0, F - FRAC_ONE): 0 at FRAC_ONE - 1 and at FRAC_ONE, 1 one
	## past. Break: leave the weight out of the change, form e' * e' - e *
	## e alone, drop the lift 2 * L_k of the lighter classes (212 reads
	## 140), count b_k once (-162 reads -126), leave hh out of D, or halve
	## rho_k * x.
	var over := FRAC_ONE
	var comp: Array[int] = [
		LiqSettlePotential.comp_change(over + 3, over + 7, 5), LiqSettlePotential.comp_change(over + 7, over + 3, 5),
		LiqSettlePotential.comp_change(over - 2, over + 4, 5),
		LiqSettlePotential.comp_change(over - 2, over - 1, 5), LiqSettlePotential.comp_change(over + 7, over - 2, 5),
		_comp_whole(over + 3, 5), _comp_whole(over + 7, 5), _comp_whole(over + 4, 5), _comp_whole(over - 1, 5),
		LiqSettlePotential.excess(over - 1), LiqSettlePotential.excess(over), LiqSettlePotential.excess(over + 1),
	]
	var comp_expected: Array[int] = [60, -60, 36, 0, -84, 24, 84, 36, 0, 0, 0, 1]
	var one := PackedInt64Array([3])
	var ten := PackedInt64Array([10])
	var two := PackedInt64Array([5, 2])
	var held := PackedInt64Array([6, 9])
	var grav: Array[int] = [
		LiqSettlePotential.slope(one, ten, 0, FRAC_ONE), LiqSettlePotential.cell_change(one, ten, 0, 4, FRAC_ONE),
		_grav2_whole(one, PackedInt64Array([14]), FRAC_ONE) - _grav2_whole(one, ten, FRAC_ONE),
		LiqSettlePotential.slope(one, ten, 0, 0), LiqSettlePotential.cell_change(one, ten, 0, -4, 0),
		_grav2_whole(one, PackedInt64Array([6]), 0) - _grav2_whole(one, ten, 0),
		LiqSettlePotential.slope(two, held, 0, 0), LiqSettlePotential.cell_change(two, held, 0, 2, 0),
		_grav2_whole(two, PackedInt64Array([8, 9]), 0) - _grav2_whole(two, held, 0),
		LiqSettlePotential.slope(two, held, 1, 0), LiqSettlePotential.cell_change(two, held, 1, -3, 0),
		_grav2_whole(two, PackedInt64Array([6, 6]), 0) - _grav2_whole(two, held, 0),
		LiqSettlePotential.slope(two, held, 0, FRAC_ONE), LiqSettlePotential.cell_change(two, held, 0, -2, FRAC_ONE),
		_grav2_whole(two, PackedInt64Array([4, 9]), FRAC_ONE) - _grav2_whole(two, held, FRAC_ONE),
		LiqSettlePotential.slope(two, held, 1, FRAC_ONE), LiqSettlePotential.cell_change(two, held, 1, 3, FRAC_ONE),
		_grav2_whole(two, PackedInt64Array([6, 12]), FRAC_ONE) - _grav2_whole(two, held, FRAC_ONE),
	]
	var grav_expected: Array[int] = [
		6_291_516, 25_166_112, 25_166_112, 60, -192, -192,
		96, 212, 212, 60, -162, -162,
		10_485_856, -20_971_692, -20_971_692, 4_194_364, 12_583_110, 12_583_110,
	]
	var wholes: Array[int] = [
		_grav2_whole(one, ten, FRAC_ONE), _grav2_whole(one, ten, 0), _grav2_whole(two, held, 0), _grav2_whole(two, held, FRAC_ONE),
	]
	var wholes_expected: Array[int] = [62_914_860, 300, 558, 100_663_854]
	var ok := comp == comp_expected and grav == grav_expected and wholes == wholes_expected
	var msg := "expected [comp_change 3 to 7, 7 to 3, -2 to 4, -2 to -1, 7 to -2 over a cell at w 5; the whole term at 3, 7, 4, -1; excess one under, at and one over a cell] = %s, [slope, cell_change, the whole form's difference] for [one class in a gaining 4, in b losing 4; two classes in b, the denser gaining 2, the lighter losing 3; in a, the denser losing 2, the lighter gaining 3] = %s, the whole forms before %s; got %s, %s, %s" % [
		str(comp_expected), str(grav_expected), str(wholes_expected), str(comp), str(grav), str(wholes)]
	return H.result("potential_changes_match_whole_forms", ok, msg)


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
	## below, nothing lifted). The arrays are read and not written. Break:
	## lift only the class next above (D_0 reads 60_620_800), count only
	## the class next below (D_2 reads 16_384_000), leave the lifted class
	## out (D_1 reads 24_576_000), or weigh the lifted class by rho_k.
	var rho := PackedInt64Array([MERCURY, SAND, WATER])
	var sums := PackedInt64Array([100, 200, 300])
	var after := PackedInt64Array([100, 210, 300])
	var got: Array[int] = [
		LiqSettlePotential.slope(rho, sums, 1, 0), LiqSettlePotential.cell_change(rho, sums, 1, 10, 0), _grav2_whole(rho, sums, 0), _grav2_whole(rho, after, 0),
		LiqSettlePotential.slope(rho, sums, 0, 0), LiqSettlePotential.slope(rho, sums, 2, 0),
	]
	var expected: Array[int] = [34_406_400, 348_160_000, 9_912_320_000, 10_260_480_000, 70_451_200, 19_660_800]
	var untouched := sums == PackedInt64Array([100, 200, 300]) and rho == PackedInt64Array([MERCURY, SAND, WATER])
	var ok := got == expected and got[3] - got[2] == got[1] and untouched
	var msg := "expected [the middle class's slope, its change for a gain of 10, the whole form before and after, the densest class's slope, the lightest's] = %s, the change equal to the whole forms' difference and the arrays as handed in; got %s, difference %d, untouched %s" % [
		str(expected), str(got), got[3] - got[2], str(untouched)]
	return H.result("potential_three_classes_slope", ok, msg)


static func _test_worked_change() -> Dictionary:
	## Design 6.10's worked change: water (class 16_384) in a horizontal
	## pair (hh_a = 0) at 600_000 and 400_000 q. D_a = 16_384 * 1_200_000 =
	## 19_660_800_000, D_b = 16_384 * 800_000 = 13_107_200_000, and since
	## neither cell is over a cell the interval is [600_000 - 1_048_576,
	## 1_048_576 - 400_000] and t* = t_g = 6_553_600_000 / (4 * 16_384) =
	## 6_553_600_000 / 65_536 = 100_000. The transfer of 100_000 a to b: in
	## a, -100_000 * (19_660_800_000 - 1_638_400_000) = -100_000 *
	## 18_022_400_000 = -1_802_240_000_000_000; in b, 100_000 *
	## (13_107_200_000 + 1_638_400_000) = 100_000 * 14_745_600_000 =
	## 1_474_560_000_000_000; td = -327_680_000_000_000. The other way (t
	## = -100_000, uphill): in a, 100_000 * (19_660_800_000 +
	## 1_638_400_000) = 2_129_920_000_000_000; in b, -100_000 *
	## (13_107_200_000 - 1_638_400_000) = -1_146_880_000_000_000; td =
	## 983_040_000_000_000, a rise. A transfer of 0 is 0, and transfer
	## leaves both arrays as they were. Break: value the receiver's change
	## with the giver's sign, leave rho_k * x out (td reads
	## -655_360_000_000_000), divide t_g by 2 * rho_k (200_000), or write
	## the sums in transfer.
	var rho := PackedInt64Array([WATER])
	var a := PackedInt64Array([600_000])
	var b := PackedInt64Array([400_000])
	var got: Array[int] = [
		LiqSettlePotential.slope(rho, a, 0, 0), LiqSettlePotential.slope(rho, b, 0, 0),
		LiqSettlePotential.optimum(rho, a, b, 0, 600_000, 400_000, 0, 0, 0, true),
		LiqSettlePotential.cell_change(rho, a, 0, -100_000, 0), LiqSettlePotential.cell_change(rho, b, 0, 100_000, 0),
		LiqSettlePotential.transfer(rho, a, b, 0, 100_000, 0),
		LiqSettlePotential.cell_change(rho, a, 0, 100_000, 0), LiqSettlePotential.cell_change(rho, b, 0, -100_000, 0),
		LiqSettlePotential.transfer(rho, a, b, 0, -100_000, 0), LiqSettlePotential.transfer(rho, a, b, 0, 0, 0),
	]
	var expected: Array[int] = [
		19_660_800_000, 13_107_200_000, 100_000,
		-1_802_240_000_000_000, 1_474_560_000_000_000, -327_680_000_000_000,
		2_129_920_000_000_000, -1_146_880_000_000_000, 983_040_000_000_000, 0,
	]
	var untouched := a == PackedInt64Array([600_000]) and b == PackedInt64Array([400_000])
	var ok := got == expected and untouched
	var msg := "expected [D_a, D_b, t*, the change in a and in b and td for 100000 a to b, the same for 100000 b to a, td of 0] = %s and the sums untouched; got %s, untouched %s" % [
		str(expected), str(got), str(untouched)]
	return H.result("potential_worked_change", ok, msg)


static func _test_first_swap_value() -> Dictionary:
	## Design 6.10's first swap of a sinking tracer and the grain's
	## exchange with change, each two transfers valued by transfer_pair,
	## the second on the sums as the first left them, in a vertical pair
	## (hh_a = FRAC_ONE = 1_048_576). (a) Cell a holds mercury 131_072 and
	## water 917_504 over cell b of water 1_048_576, rho [221_184, 16_384],
	## t = 131_072; rho * t is 28_991_029_248 for mercury and 2_147_483_648
	## for water. Mercury a to b: in a, D = 221_184 * (2 * 1_048_576 + 2 *
	## 131_072) + 2 * (16_384 * 917_504) = 521_838_526_464 + 30_064_771_072
	## = 551_903_297_536 and the change is -131_072 * (551_903_297_536 -
	## 28_991_029_248) = -68_539_156_829_044_736; in b, D = 2 * (16_384 *
	## 1_048_576) = 34_359_738_368 and the change is 131_072 *
	## (34_359_738_368 + 28_991_029_248) = 8_303_511_812_964_352. Water b to
	## a on the sums so left, a [0, 917_504] and b [131_072, 1_048_576]: in
	## a, D = 16_384 * (2_097_152 + 1_835_008) = 64_424_509_440 and the
	## change is 131_072 * (64_424_509_440 + 2_147_483_648) =
	## 8_725_724_278_030_336; in b, D = 16_384 * (2 * 131_072 + 2 *
	## 1_048_576) = 38_654_705_664 and the change is -131_072 *
	## (38_654_705_664 - 2_147_483_648) = -4_785_074_604_081_152. dgrav =
	## -56_294_995_342_131_200 = -2 * t * (221_184 - 16_384) * FRAC_ONE.
	## Both fills stand at 1_048_576, so comp_change is 0 in each cell at
	## any weight (here 25_600 and 76_800), while the mercury's move down
	## alone would put b 131_072 over: 131_072 * 131_072 = 17_179_869_184
	## at w = 0, a rise the pass refuses. (b) The grain: cell a holds sand
	## 16_573 (class 40_960) and water 1_032_003, a cell exactly, over b of
	## water 1_048_576; rho * t is 678_830_080 for sand and 271_532_032 for
	## water. Sand a to b: in a, D = 40_960 * (2_097_152 + 33_146) + 2 *
	## (16_384 * 1_032_003) = 121_073_680_384, the change -16_573 *
	## (121_073_680_384 - 678_830_080) = -1_995_303_854_088_192; in b, D =
	## 34_359_738_368, the change 16_573 * (34_359_738_368 + 678_830_080) =
	## 580_694_194_888_704. Water b to a on a [0, 1_032_003] and b [16_573,
	## 1_048_576]: in a, D = 16_384 * (2_097_152 + 2_064_006) =
	## 68_176_412_672, the change 16_573 * (68_176_412_672 + 271_532_032) =
	## 1_134_387_787_579_392; in b, D = 16_384 * (33_146 + 2_097_152) =
	## 34_902_802_432, the change -16_573 * (34_902_802_432 - 271_532_032)
	## = -573_944_044_339_200. dgrav = -854_165_915_959_296 = -2 * 16_573 *
	## (40_960 - 16_384) * FRAC_ONE. transfer_pair hands the arrays back as
	## it took them. Break: value the second transfer on the sums as the
	## pair stood (the swap reads -55_169_095_435_288_576: the water finds
	## the mercury still in a), leave a's height out, or leave the sums
	## moved after the call.
	var rho := PackedInt64Array([MERCURY, WATER])
	var a := PackedInt64Array([131_072, 917_504])
	var b := PackedInt64Array([0, 1_048_576])
	var a_left := PackedInt64Array([0, 917_504])
	var b_left := PackedInt64Array([131_072, 1_048_576])
	var swap: Array[int] = [
		LiqSettlePotential.slope(rho, a, 0, FRAC_ONE), LiqSettlePotential.cell_change(rho, a, 0, -131_072, FRAC_ONE),
		LiqSettlePotential.slope(rho, b, 0, 0), LiqSettlePotential.cell_change(rho, b, 0, 131_072, 0),
		LiqSettlePotential.slope(rho, a_left, 1, FRAC_ONE), LiqSettlePotential.cell_change(rho, a_left, 1, 131_072, FRAC_ONE),
		LiqSettlePotential.slope(rho, b_left, 1, 0), LiqSettlePotential.cell_change(rho, b_left, 1, -131_072, 0),
		LiqSettlePotential.transfer_pair(rho, a, b, 0, 131_072, 1, -131_072, FRAC_ONE),
		LiqSettlePotential.comp_change(1_048_576, 1_048_576, 25_600), LiqSettlePotential.comp_change(1_048_576, 1_048_576, 76_800),
		LiqSettlePotential.comp_change(1_048_576, 1_048_576 + 131_072, 0),
	]
	var swap_expected: Array[int] = [
		551_903_297_536, -68_539_156_829_044_736, 34_359_738_368, 8_303_511_812_964_352,
		64_424_509_440, 8_725_724_278_030_336, 38_654_705_664, -4_785_074_604_081_152,
		-56_294_995_342_131_200, 0, 0, 17_179_869_184,
	]
	var swap_restored := a == PackedInt64Array([131_072, 917_504]) and b == PackedInt64Array([0, 1_048_576])
	var grain_rho := PackedInt64Array([SAND, WATER])
	var g := PackedInt64Array([16_573, 1_032_003])
	var w := PackedInt64Array([0, 1_048_576])
	var g_left := PackedInt64Array([0, 1_032_003])
	var w_left := PackedInt64Array([16_573, 1_048_576])
	var grain: Array[int] = [
		LiqSettlePotential.slope(grain_rho, g, 0, FRAC_ONE), LiqSettlePotential.cell_change(grain_rho, g, 0, -16_573, FRAC_ONE),
		LiqSettlePotential.slope(grain_rho, w, 0, 0), LiqSettlePotential.cell_change(grain_rho, w, 0, 16_573, 0),
		LiqSettlePotential.slope(grain_rho, g_left, 1, FRAC_ONE), LiqSettlePotential.cell_change(grain_rho, g_left, 1, 16_573, FRAC_ONE),
		LiqSettlePotential.slope(grain_rho, w_left, 1, 0), LiqSettlePotential.cell_change(grain_rho, w_left, 1, -16_573, 0),
		LiqSettlePotential.transfer_pair(grain_rho, g, w, 0, 16_573, 1, -16_573, FRAC_ONE),
		LiqSettlePotential.comp_change(16_573 + 1_032_003, 1_048_576, 0),
	]
	var grain_expected: Array[int] = [
		121_073_680_384, -1_995_303_854_088_192, 34_359_738_368, 580_694_194_888_704,
		68_176_412_672, 1_134_387_787_579_392, 34_902_802_432, -573_944_044_339_200,
		-854_165_915_959_296, 0,
	]
	var grain_restored := g == PackedInt64Array([16_573, 1_032_003]) and w == PackedInt64Array([0, 1_048_576])
	var closed := (swap[8] == -2 * 131_072 * (MERCURY - WATER) * FRAC_ONE and swap[8] == swap[1] + swap[3] + swap[5] + swap[7]
		and grain[8] == -2 * 16_573 * (SAND - WATER) * FRAC_ONE and grain[8] == grain[1] + grain[3] + grain[5] + grain[7])
	var ok := swap == swap_expected and grain == grain_expected and swap_restored and grain_restored and closed
	var msg := "expected, for the tracer's swap and then the grain, [D and the change of the denser class leaving a, entering b, of the water entering a and leaving b on the sums so left, transfer_pair, comp_change of each standing fill (the swap: and of the mercury's move alone into b)] = %s and %s, each transfer_pair the sum of its four terms and -2 * t * (rho_h - rho_l) * FRAC_ONE, the arrays restored; got %s and %s, sums %s, restored %s and %s" % [
		str(swap_expected), str(grain_expected), str(swap), str(grain), str(closed), str(swap_restored), str(grain_restored)]
	return H.result("potential_first_swap_value", ok, msg)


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


static func _test_pv_lower_pressure() -> Dictionary:
	## The pressure-volume term of S6 (design 6.4): a cell over a cell by
	## one particle of 131_072 q beside a cell exactly full. Moving the
	## particle across leaves a at e = 0 and puts b at e = 131_072: in a
	## (0 - 131_072) * (0 + 131_072 + w_a), in b 131_072 * (131_072 + 0 +
	## w_b), together 131_072 * (w_b - w_a) = 131_072 * 256 * (p_b - p_a):
	## the squares cancel and the move is valued by the pressures alone.
	## With p_a = 100 and p_b = 40 (w 25_600 and 10_240): -131_072 *
	## 156_672 = -20_535_312_384 and 131_072 * 141_312 = 18_522_046_464,
	## dcomp = -2_013_265_920 = 131_072 * 256 * -60, a descent toward the
	## lower pressure. With the pressures exchanged, +2_013_265_920: no
	## candidate. At equal pressures 0: the excess gains nothing by
	## changing cells, and a negative pressure reads as 0 (p_a = -7 beside
	## p_b = 0 is 0 too). No direction stands in the law: under an open
	## surface the lower pressure is up. Break: weigh by p without
	## SETTLE_PV_W, by the receiver's pressure in both cells, or let a
	## negative pressure pull.
	var over := FRAC_ONE + 131_072
	var got: Array[int] = [
		LiqSettlePotential.comp_change(over, FRAC_ONE, LiqSettlePotential.weight(100)), LiqSettlePotential.comp_change(FRAC_ONE, over, LiqSettlePotential.weight(40)),
		LiqSettlePotential.comp_change(over, FRAC_ONE, LiqSettlePotential.weight(100)) + LiqSettlePotential.comp_change(FRAC_ONE, over, LiqSettlePotential.weight(40)),
		LiqSettlePotential.comp_change(over, FRAC_ONE, LiqSettlePotential.weight(40)) + LiqSettlePotential.comp_change(FRAC_ONE, over, LiqSettlePotential.weight(100)),
		LiqSettlePotential.comp_change(over, FRAC_ONE, LiqSettlePotential.weight(70)) + LiqSettlePotential.comp_change(FRAC_ONE, over, LiqSettlePotential.weight(70)),
		LiqSettlePotential.comp_change(over, FRAC_ONE, LiqSettlePotential.weight(-7)) + LiqSettlePotential.comp_change(FRAC_ONE, over, LiqSettlePotential.weight(0)),
	]
	var expected: Array[int] = [-20_535_312_384, 18_522_046_464, -2_013_265_920, 2_013_265_920, 0, 0]
	var ok := got == expected and got[2] == 131_072 * LiquidConstants.SETTLE_PV_W * (40 - 100)
	var msg := "expected [the change in a at p 100, in b at p 40, dcomp toward the lower pressure, toward the higher, at equal pressures, at -7 beside 0] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("potential_pv_lower_pressure", ok, msg)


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


static func _test_lexicographic() -> Dictionary:
	## S6's order of two values (dcomp, dgrav): compression first, gravity
	## only between equal compressions, strictly (S7: ties go to the first
	## candidate, so an equal pair is not less). (-1, +10^15) is less than
	## (0, -10^15): one quantum of relief outranks any gain of gravity; the
	## converse is not. (0, -1) is less than (0, 0) and (0, 0) is not less
	## than (0, -1); (0, 1) is not less than (0, 0); (1, -10^15) is not
	## less than (0, 0): a candidate that raises compression is never
	## under the pair as it stands. Equal pairs, (0, 0) with (0, 0) and
	## (-3, 7) with (-3, 7), are not less. Break: compare the sum of the
	## two terms, compare gravity first, or use <= on either term.
	var big := 1_000_000_000_000_000
	var got: Array[bool] = [
		LiqSettlePotential.less(-1, big, 0, -big), LiqSettlePotential.less(0, -big, -1, big), LiqSettlePotential.less(0, -1, 0, 0), LiqSettlePotential.less(0, 0, 0, -1),
		LiqSettlePotential.less(0, 1, 0, 0), LiqSettlePotential.less(1, -big, 0, 0), LiqSettlePotential.less(0, 0, 0, 0), LiqSettlePotential.less(-3, 7, -3, 7),
		LiqSettlePotential.less(-3, 6, -3, 7), LiqSettlePotential.less(-4, 8, -3, 7),
	]
	var expected: Array[bool] = [true, false, true, false, false, false, false, false, true, true]
	var ok := got == expected
	var msg := "expected less of [(-1, 10^15) under (0, -10^15), the converse, (0, -1) under (0, 0), the converse, (0, 1) under (0, 0), (1, -10^15) under (0, 0), (0, 0) under itself, (-3, 7) under itself, (-3, 6) under (-3, 7), (-4, 8) under (-3, 7)] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("potential_lexicographic", ok, msg)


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


static func _test_range_comp_change() -> Dictionary:
	## The range row of N2 (design 7.3; exact T3): the compression change
	## of a cell, (e' - e) * (e' + e + w), is one product of a net amount
	## of at most a particle, 2^20, by a sum under 2^40, so it is under
	## 2^60 and the pair's two under 2^61, for every fill and every
	## pressure a word holds. net_fits and fits_40 are the two factors'
	## predicates, asserted in comp_change where the product is formed.
	## (a) At the bound's own edge: a cell from exactly full to one cell
	## over (e = 0, e' = 1_048_576) with w = 2^40 - 1 - 2^20 =
	## 1_099_510_579_199, so that e' + e + w = 2^40 - 1: the change is 2^20
	## * (2^40 - 1) = 2^60 - 2^20 = 1_152_921_504_605_798_400, the product
	## of 1_048_576 and 1_099_511_627_775 by the big-number model, under
	## 2^60 = 1_152_921_504_606_846_976. (b) The widest a state can hand
	## in: a cell at the largest word fill less a cell, 2_146_435_071,
	## taking a whole cell's particle to 2_147_483_647 under the largest
	## pressure, w = 549_755_813_632: e = 2_145_386_495, e' =
	## 2_146_435_071, e' + e + w = 554_047_635_198, under 2^40 with room
	## (the stage needs no pressure bound), and the change is 1_048_576 *
	## 554_047_635_198 = 580_961_053_125_378_048; the particle leaving
	## again is the same figure negative. Formed whole the term at that
	## fill is e' * e' + e' * w, 2^62 and 2^70: past what two words hold,
	## which is why it is never formed. The predicates: net_fits holds
	## -2^20 to 2^20 (2^20 + 1 and -2^20 - 1 out), fits_40 holds magnitudes
	## under 2^40 (2^40 and -2^40 out). Break: let net_fits take two
	## particles, let fits_40 take 2^40, drop either assert from
	## comp_change, or form the two whole terms and subtract.
	var w_edge := TWO_40 - 1 - FRAC_ONE
	var at_edge := LiqSettlePotential.comp_change(FRAC_ONE, 2 * FRAC_ONE, w_edge)
	var w_top := LiqSettlePotential.weight(WORD_MAX)
	var widest := LiqSettlePotential.comp_change(WORD_MAX - FRAC_ONE, WORD_MAX, w_top)
	var widest_back := LiqSettlePotential.comp_change(WORD_MAX, WORD_MAX - FRAC_ONE, w_top)
	var span := LiqSettlePotential.excess(WORD_MAX) + LiqSettlePotential.excess(WORD_MAX - FRAC_ONE) + w_top
	var got: Array[int] = [w_edge, at_edge, LiqSettlePotential.excess(WORD_MAX - FRAC_ONE), LiqSettlePotential.excess(WORD_MAX), w_top, span, widest, widest_back]
	var expected: Array[int] = [
		1_099_510_579_199, 1_152_921_504_605_798_400, 2_145_386_495, 2_146_435_071, 549_755_813_632, 554_047_635_198,
		580_961_053_125_378_048, -580_961_053_125_378_048,
	]
	var true_values := (_same(at_edge, [1_048_576, 1_099_511_627_775]) and _same(widest, [1_048_576, 554_047_635_198])
		and BigIntHelpers.compare(BigIntHelpers.of(at_edge), BigIntHelpers.of(TWO_60)) < 0 and BigIntHelpers.compare(BigIntHelpers.of(span), BigIntHelpers.of(TWO_40)) < 0)
	var nets: Array[bool] = []
	for net: int in [0, FRAC_ONE, FRAC_ONE + 1, -FRAC_ONE, -FRAC_ONE - 1]:
		nets.append(LiqSettlePotential.net_fits(net))
	var nets_expected: Array[bool] = [true, true, false, true, false]
	var spans: Array[bool] = []
	for v: int in [0, TWO_40 - 1, TWO_40, -(TWO_40 - 1), -TWO_40]:
		spans.append(LiqSettlePotential.fits_40(v))
	var spans_expected: Array[bool] = [true, true, false, true, false]
	var asserted: Array[int] = [_asserting("comp_change", "net_fits"), _asserting("comp_change", "fits_40")]
	var ok := got == expected and true_values and nets == nets_expected and spans == spans_expected and asserted == [1, 1]
	var msg := "expected [the edge's weight, the change at the edge, e and e' and w and e' + e + w of the widest state, its change in and out] = %s, each product the big-number model's and under 2^60 or 2^40, net_fits of [0, 2^20, 2^20 + 1, -2^20, -2^20 - 1] = %s, fits_40 of [0, 2^40 - 1, 2^40, -(2^40 - 1), -2^40] = %s, one line of comp_change asserting each; got %s, true values %s, %s, %s, asserting lines %s" % [
		str(expected), str(nets_expected), str(spans_expected), str(got), str(true_values), str(nets), str(spans), str(asserted)]
	return H.result("potential_range_comp_change", ok, msg)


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


static func _test_range_gravity() -> Dictionary:
	## The range row of N5 (design 7.3; exact T3): under the open guard
	## every gravity change is under 4 * P * m, P = rho_hi * x_hi and m =
	## FRAC_ONE + f_hi + x_hi, and that is under 2^62 =
	## 4_611_686_018_427_387_904. At the guard's edge for a whole cell's
	## particle of mercury (potential_guard_edges: x_hi = 1_048_576, f_hi =
	## 2_873_852, open): P = 221_184 * 1_048_576 = 231_928_233_984, m =
	## 4_971_004, and 4 * P * m = 4_611_664_715_389_599_744, under 2^62 by
	## the big-number model. The largest change the bound covers there, in
	## the upper cell (hh = 2^20): an exchange's group of 2 * x_hi =
	## 2_097_152 entering a cell at f_hi - x_hi = 1_825_276 (its particle
	## having left; the fill after is f_hi + x_hi): D = 221_184 *
	## (2_097_152 + 3_650_552) = 1_271_300_161_536, rho * x =
	## 463_856_467_968, and the change is 2_097_152 * 1_735_156_629_504 =
	## 3_638_887_195_877_572_608 = 221_184 * 2_097_152 * 7_844_856; the
	## same group leaving a cell at f_hi + x_hi = 3_922_428: D =
	## 2_199_013_097_472 and the change is -3_638_887_195_877_572_608.
	## Both are cell_change's own figures, the big-number model's, under
	## 2^62. One past in the true value: the same shape at a fill of
	## 3_922_451 (3.74 cells) is 4 * 231_928_233_984 * 4_971_027 =
	## 4_611_686_052_787_126_272, past 2^62, and the guard has been closed
	## since 2_873_853. product_fits_62 is the predicate cell_change
	## asserts before it multiplies (a product past 2^63 wraps in the
	## twin's int and would pass a check of the result): 2^20 by 2^42 - 1 is
	## 2^62 - 2^20 and fits, 2^20 by 2^42 is 2^62 and does not, with either
	## sign, 0 by anything fits, and 2^32 by 2^32, which wraps to 0, does
	## not. fits_62, the predicate of a sum of two changes (transfer
	## asserts it), holds magnitudes to 2^62 - 1. Break: check the product
	## after forming it, let fits_62 take 2^62, or drop either assert.
	var rho := PackedInt64Array([MERCURY])
	var x_hi := 1_048_576
	var f_hi := 2_873_852
	var p := MERCURY * x_hi
	var m := FRAC_ONE + f_hi + x_hi
	var gain_at := PackedInt64Array([f_hi - x_hi])
	var loss_at := PackedInt64Array([f_hi + x_hi])
	var gain := LiqSettlePotential.cell_change(rho, gain_at, 0, 2 * x_hi, FRAC_ONE)
	var loss := LiqSettlePotential.cell_change(rho, loss_at, 0, -2 * x_hi, FRAC_ONE)
	var got: Array[int] = [p, m, LiqSettlePotential.slope(rho, gain_at, 0, FRAC_ONE), gain, LiqSettlePotential.slope(rho, loss_at, 0, FRAC_ONE), loss]
	var expected: Array[int] = [
		231_928_233_984, 4_971_004, 1_271_300_161_536, 3_638_887_195_877_572_608, 2_199_013_097_472, -3_638_887_195_877_572_608,
	]
	var two_62 := BigIntHelpers.of(TWO_62)
	var bound := BigIntHelpers.product(BigIntHelpers.product(BigIntHelpers.of(4), BigIntHelpers.of(p)), BigIntHelpers.of(m))
	var past := BigIntHelpers.product(BigIntHelpers.product(BigIntHelpers.of(4), BigIntHelpers.of(p)), BigIntHelpers.of(4_971_027))
	var true_values := (LiqSettlePotential.guard_open(x_hi, MERCURY, f_hi) and BigIntHelpers.compare(bound, two_62) < 0
		and BigIntHelpers.compare(bound, BigIntHelpers.of(4_611_664_715_389_599_744)) == 0
		and _same(gain, [221_184, 2_097_152, 7_844_856]) and _same(loss, [221_184, 2_097_152, 7_844_856])
		and _same(gain, [2_097_152, 1_735_156_629_504]) and BigIntHelpers.compare(BigIntHelpers.of(gain), bound) < 0
		and not LiqSettlePotential.guard_open(x_hi, MERCURY, 3_922_451) and BigIntHelpers.compare(past, two_62) > 0
		and BigIntHelpers.compare(past, BigIntHelpers.of(4_611_686_052_787_126_272)) == 0)
	var two_42 := 4_398_046_511_104
	var two_32 := 4_294_967_296
	var factors: Array[Array] = [
		[FRAC_ONE, two_42 - 1], [FRAC_ONE, two_42], [-FRAC_ONE, two_42 - 1], [-FRAC_ONE, two_42], [FRAC_ONE, -two_42], [0, TWO_62],
		[TWO_62, 0], [two_32, two_32], [2 * x_hi, 1_735_156_629_504],
	]
	var products: Array[bool] = []
	for pair: Array in factors:
		var a: int = pair[0]
		var b: int = pair[1]
		products.append(LiqSettlePotential.product_fits_62(a, b))
	var products_expected: Array[bool] = [true, false, true, false, false, true, true, false, true]
	var sums: Array[bool] = []
	for v: int in [0, TWO_62 - 1, TWO_62, -(TWO_62 - 1), -TWO_62, gain]:
		sums.append(LiqSettlePotential.fits_62(v))
	var sums_expected: Array[bool] = [true, true, false, true, false, true]
	var wrapped := two_32 * two_32
	var asserted: Array[int] = [_asserting("cell_change", "product_fits_62"), _asserting("transfer", "fits_62")]
	var ok := (got == expected and true_values and products == products_expected and sums == sums_expected and wrapped == 0
		and LiqSettlePotential.fits_62(wrapped) and asserted == [1, 1])
	var msg := "expected [P, m, D and the change of a group of 2 * x_hi entering at f_hi - x_hi, D and the change of it leaving at f_hi + x_hi] = %s, the guard open there, 4 * P * m and both changes under 2^62 by the big-number model and the same shape past it at a fill of 3922451 with the guard closed, product_fits_62 of [2^20 by 2^42 - 1, by 2^42, -2^20 by each, 2^20 by -2^42, 0 by 2^62, 2^62 by 0, 2^32 by 2^32, the gain's own factors] = %s, fits_62 of [0, 2^62 - 1, 2^62, -(2^62 - 1), -2^62, the gain] = %s, 2^32 * 2^32 wrapping to 0, one line of cell_change and one of transfer asserting; got %s, true values %s, %s, %s, wrapped %d, asserting lines %s" % [
		str(expected), str(products_expected), str(sums_expected), str(got), str(true_values), str(products), str(sums), wrapped, str(asserted)]
	return H.result("potential_range_gravity", ok, msg)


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
