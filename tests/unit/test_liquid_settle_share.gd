class_name TestLiquidSettleShare
extends RefCounted
## Unit tests for the share's pace, S12 (settling design 2026-11-23,
## 6.6; LiqSettleShare.paces and paced_amount), which the flat law's
## shares read (LiqSettlePlan): the fractions by viscosity, and the
## range row of the pace's words (7.3's N6), every figure derived by
## hand in the test's comment (exact T1).
##
## The stage's first law (S7's pass loop over valued candidates: the
## whole moves, swaps, exchanges, shares, exchange shares and exchanges
## with change) left with settling amendment 3 (2026-12-26, Task F6), and
## its tests left this suite with it; the flat law that stands in its
## place is held in test_liquid_settle_plan.gd, _deliver, _exchange,
## _apply, _phase, _pace and _loud. The range row left with them and
## came back (Task F6's review): the pace it holds stands and the flat
## law calls it. Its clause on a share's parts walked the first law's
## way of applying a share (LiqSettlePair.pass_amount) and is asked of
## the flat law's writer now (LiqSettleDeliver.write).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const SOURCE := "res://src/liquids/twin/settle_share.gd"
const FRAC_ONE := FixedMath.FRAC_ONE
const LIQUID := LiquidConstants.KIND_LIQUID
const W_ENERGY := LiquidConstants.W_ENERGY
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SOLUTE_AMT_A := LiquidConstants.W_SOLUTE_AMT_A
## The largest positive signed word: a viscosity's top, and an energy's.
const WORD_MAX := 2_147_483_647


static func run_tests() -> Array:
	return [
		_test_pace_fractions(),
		_test_range_words(),
	]


static func _registry_props() -> CellProps:
	## The registry's substances as the autoload builds them (the list of
	## SUBSTANCE_PATHS loaded in order behind the empty id).
	var registry := load("res://src/substance/substance_registry.gd")
	var defs: Array = [null]
	for path: String in registry.SUBSTANCE_PATHS:
		defs.append(load(path) as SubstanceDef)
	return CellProps.from_substances(defs)


static func _lines(head: String, pattern: String) -> int:
	## The number of code lines of the function `head` of the pace's
	## source that match the pattern, read with the static guards' scanner
	## (comments and messages left out).
	var text := FileAccess.get_file_as_string(SOURCE)
	return TestStaticGuards.findings(L.body_of(text, head), PackedStringArray([pattern]), head).size()


static func _test_pace_fractions() -> Dictionary:
	## S12 (design 6.6; the call C2): with v = max(1, viscosity_q), the
	## share is the whole of t when v <= SHARE_PACE_Q = 157_286, else max(1,
	## |t| * SHARE_PACE_Q / v) with the sign of t, floored. On the
	## registry's liquids, paced_amount(100_000, v):
	##   mercury, v = 157_286: the whole, 100_000;
	##   water, v = 314_572 = 2 * 157_286: 50_000;
	##   acid, v = floor(400_000 * 2^20 / 10^6) = 419_430: 15_728_600_000 /
	##     419_430 = 37_499.9, floored 37_499 (the design's three eighths,
	##     37_500, less the floors);
	##   oil, v = 734_003: 15_728_600_000 / 734_003 = 21_428.5, floored
	##     21_428 (three fourteenths).
	## The sign is t's and the floor is of the magnitude (B5): -100_000
	## gives -37_499 and -21_428 (a floor of the signed quotient would give
	## -37_500 and -21_429). The edge: v = 157_287 is paced, 15_728_600_000
	## / 157_287 = 99_999.4, 99_999, and paces(157_286) is false, paces
	## (157_287) true. The floor of 1: paced_amount(1024, 200_000_000) =
	## max(1, 161_060_864 / 200_000_000 = 0) = 1, and -1 for -1024. A
	## viscosity of 0 (the table's default for a substance that names
	## none) is shielded to 1 and shares the whole (N8). Break: pace at >=
	## (mercury would lose a quantum to nothing, and be marked paced), drop
	## the floor of 1 (a thick liquid would never level), divide the signed
	## product by a floor, or divide by an unshielded 0.
	var p := _registry_props()
	var liquids: Array[String] = ["Mercury", "Water", "Acid", "Oil"]
	var viscosities: Array = []
	var forward: Array = []
	var backward: Array = []
	var marked: Array = []
	for liquid in liquids:
		var v := p.viscosity_q[p.id_of(liquid)]
		viscosities.append(v)
		forward.append(LiqSettleShare.paced_amount(100_000, v))
		backward.append(LiqSettleShare.paced_amount(-100_000, v))
		marked.append(LiqSettleShare.paces(v))
	var edges: Array = [
		LiqSettleShare.paced_amount(100_000, 157_287), LiqSettleShare.paces(157_286), LiqSettleShare.paces(157_287),
		LiqSettleShare.paced_amount(1024, 200_000_000), LiqSettleShare.paced_amount(-1024, 200_000_000), LiqSettleShare.paced_amount(100_000, 0),
		LiqSettleShare.paced_amount(-100_000, 0), LiqSettleShare.paces(0), LiquidConstants.SHARE_PACE_Q,
	]
	var got: Array = [viscosities, forward, backward, marked, edges]
	var expected: Array = [
		[157_286, 314_572, 419_430, 734_003], [100_000, 50_000, 37_499, 21_428], [-100_000, -50_000, -37_499, -21_428], [false, true, true, true],
		[99_999, false, true, 1, -1, 100_000, -100_000, false, 157_286],
	]
	var ok := got == expected
	var msg := "expected, for the registry's mercury, water, acid and oil, [their viscosity_q, paced_amount(100_000, v), paced_amount(-100_000, v), paces(v)] and [paced_amount(100_000, 157_287), paces(157_286), paces(157_287), paced_amount(1024, 200_000_000), paced_amount(-1024, 200_000_000), paced_amount(100_000, 0), paced_amount(-100_000, 0), paces(0), SHARE_PACE_Q] %s; got %s" % [
		str(expected), str(got)]
	return H.result("share_pace_fractions", ok, msg)


static func _test_range_words() -> Dictionary:
	## The range row of N6 (design 7.3; exact T3): the pace's words.
	## |t| * SHARE_PACE_Q is under 2^39 = 549_755_813_888 and is divided by
	## a positive word: a share is at most a particle, |t| <= 2^20
	## (LiqSettlePotential.net_fits, asserted before the product), and at
	## that edge the product is 1_048_576 * 157_286 = 164_926_324_736
	## (2^37.3). LiqSettlePotential.pace_product_fits is the predicate (it
	## stands with the stage's other bounds since the plan's Task 7),
	## asserted where the product is formed: 0, the edge's product and
	## 2^39 - 1 fit, 2^39 and -1 do not; net_fits takes 2^20 either way
	## and not one more. At the edge: paced_amount(2^20, 734_003) =
	## 164_926_324_736 / 734_003 = 224_694 (734_003 * 224_694 =
	## 164_926_070_082, 254_654 short), -224_694 for -2^20, and with the
	## divisor at the word's top, 2^31 - 1 = 2_147_483_647, 76
	## (2_147_483_647 * 76 = 163_208_757_172, * 77 is past the product).
	## E * d / A is a word by at most 2^20 over at most 2^20, the same for
	## each solute amount, formed through two words (LiquidMath.mul_div_u
	## in LiqSettleDeliver.write, where the flat law forms a share's
	## parts; the first law formed them in LiqSettlePair.pass_amount,
	## which this row called until it left). At its top: a giver of
	## FRAC_ONE with energy and ash both 2^31 - 1, written a share of d =
	## 2^20 - 1 to a receiver of 1 q in the other cell: (2^31 - 1) * (2^20
	## - 1) / 2^20 = 2^31 - 2^11 - 1 + 2^-20, floored 2_147_481_599; the
	## product, 2^51, is past one word. The giver's slot reads [GIVE = 2,
	## 1_048_575, 2_147_481_599, 2_147_481_599] and the receiver's [RECV |
	## SEAT = 132, the same three], each stored as a word.
	## Break: let pace_product_fits take 2^39, let net_fits take one
	## quantum more than a particle, form the product without the assert
	## of the particle, or form E * d in a word that wraps.
	var edge := FRAC_ONE * LiquidConstants.SHARE_PACE_Q
	var fits: Array = [
		LiqSettlePotential.pace_product_fits(0), LiqSettlePotential.pace_product_fits(edge), LiqSettlePotential.pace_product_fits((1 << 39) - 1),
		LiqSettlePotential.pace_product_fits(1 << 39), LiqSettlePotential.pace_product_fits(-1), LiqSettlePotential.net_fits(FRAC_ONE),
		LiqSettlePotential.net_fits(FRAC_ONE + 1), LiqSettlePotential.net_fits(-FRAC_ONE), LiqSettlePotential.net_fits(-FRAC_ONE - 1),
	]
	var fits_expected: Array = [true, true, true, false, false, true, false, true, false]
	var paced: Array = [
		edge, LiqSettleShare.paced_amount(FRAC_ONE, 734_003), LiqSettleShare.paced_amount(-FRAC_ONE, 734_003),
		LiqSettleShare.paced_amount(FRAC_ONE, WORD_MAX),
	]
	var paced_expected: Array = [164_926_324_736, 224_694, -224_694, 76]
	var s := L.settle_pair(true)
	var a := s.width + 1
	L.lay(s, a, H.WATER, LIQUID, [FRAC_ONE])
	L.lay(s, a + 1, H.WATER, LIQUID, [1])
	for row: Array in [[0, W_ENERGY, WORD_MAX], [0, W_SOLUTE_A, H.ASH], [0, W_SOLUTE_AMT_A, WORD_MAX], [1, W_SOLUTE_A, H.ASH]]:
		var i: int = row[0]
		var word: int = row[1]
		var value: int = row[2]
		s.set_particle(i, word, value)
	L.settle_fields(s)
	var d := LiqSettleDelivery.new()
	d.giver = 0
	d.receiver = 1
	d.share = FRAC_ONE - 1
	LiqSettleDeliver.write(s, d, FRAC_ONE - 1)
	var written: Array = []
	for i in range(2):
		written.append([
			LiqSettleOrders.op(s, i), LiqSettleOrders.word(s, i, LiqSettleOrders.AMOUNT), LiqSettleOrders.word(s, i, LiqSettleOrders.ENERGY),
			LiqSettleOrders.word(s, i, LiqSettleOrders.SOLUTE_A),
		])
	var written_expected: Array = [[2, 1_048_575, 2_147_481_599, 2_147_481_599], [132, 1_048_575, 2_147_481_599, 2_147_481_599]]
	var asserting: Array = [
		_lines("static func paced_amount(", "\\bassert\\(LiqSettlePotential\\.net_fits\\(t\\)"),
		_lines("static func paced_amount(", "\\bassert\\(LiqSettlePotential\\.pace_product_fits\\(product\\)"),
		_lines("static func paced_amount(", "\\bassert\\(LiquidMath\\.fits_i32\\(viscosity_q\\)"),
	]
	var asserting_expected: Array = [1, 1, 1]
	var ok := fits == fits_expected and paced == paced_expected and written == written_expected and asserting == asserting_expected
	var msg := "expected pace_product_fits of [0, 2^20 * SHARE_PACE_Q, 2^39 - 1, 2^39, -1] and net_fits of [2^20, 2^20 + 1, -2^20, -2^20 - 1] = %s, [the edge's product, paced_amount(2^20, 734_003), (-2^20, 734_003), (2^20, 2^31 - 1)] = %s, the giver's and the receiver's order words [op, amount, energy, ash] for 2^20 - 1 of 2^20 written with both words at 2^31 - 1 = %s, and one line each of paced_amount asserting [the particle, the product, the divisor's word] %s; got %s, %s, %s, %s" % [
		str(fits_expected), str(paced_expected), str(written_expected), str(asserting_expected), str(fits), str(paced), str(written), str(asserting)]
	return H.result("share_range_words", ok, msg)
