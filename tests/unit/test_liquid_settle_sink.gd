class_name TestLiquidSettleSink
extends RefCounted
## Unit tests for the sink pace's rate, S18 (settling design 2026-11-23,
## 6.9; LiqSettleSink.gain, the table of the registry's rates), for its
## medium (the call C9; LiqSettleSink's _init and gain_of, which the flat
## law's plan reads for a paced pair's gain and cap), for the range row
## of its products (7.3's N9) and for a pool with a passage pending
## staying awake (6.9 and 6.1: the credit is a motion word), each figure
## derived by hand in the test's comment (exact T1). The holders, the due
## passage, who pays and the stored range under the flat law are held in
## test_liquid_settle_pace.gd.
##
## The stage's first law (S7's pass loop over valued candidates: the
## whole moves, swaps, exchanges, shares, exchange shares and exchanges
## with change) left with settling amendment 3 (2026-12-26, Task F6), and
## its tests left this suite with it; the flat law that stands in its
## place is held in test_liquid_settle_plan.gd, _deliver, _exchange,
## _apply, _phase, _pace and _loud. The medium's test and the range row
## left with them and came back (Task F6's review): the code they hold
## stands and the flat law calls it. What each lost is what walked the
## first law: the medium's test its pair through a pass applied, the
## range row the accrued credit's predicate.
##
## The figures the suite leans on: mercury's class is 221_184, sand's
## 40_960 and water's 16_384; mercury's viscosity_q is 157_286 (not
## paced), water's 314_572 = 2 * 157_286 (half) and sand's 0. So mercury
## through water gains 10_922 * 204_800 / 221_184 = 10_112 (221_184 *
## 10_112 = 2_236_612_608, 212_992 short of 2_236_825_600) and then half,
## 5056, a substep; through mercury itself 10_112; sand through water in
## sand 10_922 * 24_576 / 40_960 = 6553 (40_960 * 6553 = 268_410_880,
## 8192 short of 268_419_072); mercury through sand 10_922 * 180_224 /
## 221_184 = 8899 (221_184 * 8899 = 1_968_316_416, 90_112 short of
## 1_968_406_528). An eighth of a cell is m = 131_072.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const SOURCE := "res://src/liquids/twin/settle_sink.gd"
const FRAC_ONE := FixedMath.FRAC_ONE
## An eighth of a cell, the spawned particle's amount, 131_072.
const EIGHTH := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const W_SINK_CREDIT := LiquidConstants.W_SINK_CREDIT
## The gains of the header: mercury through water, through mercury, sand
## through water in sand, mercury through sand.
const G_WATER := 5056
const G_MERCURY := 10_112
const G_SAND_WATER := 6553
const G_MERCURY_SAND := 8899


static func run_tests() -> Array:
	return [
		_test_gain_table(),
		_test_medium_by_amount_and_tie(),
		_test_waiting_pool_is_awake(),
		_test_range_products(),
	]


static func _a(s: LiquidState) -> int:
	## Cell a of the fixture's pair, width + 1.
	return s.width + 1


static func _b(s: LiquidState, horizontal: bool) -> int:
	## Cell b of the fixture's pair: a's right neighbour or its lower one.
	return _a(s) + (1 if horizontal else s.width)


static func _pair(s: LiquidState, horizontal: bool) -> LiqSettlePair:
	## The fixture's pair over the state as it stands (the lists current).
	return LiqSettlePair.new(s, _a(s), _b(s, horizontal), horizontal)


static func _eighths(n: int, last: int = EIGHTH) -> Array[int]:
	## n amounts of an eighth of a cell, the last of them `last`.
	var amounts: Array[int] = []
	for _k in range(n):
		amounts.append(EIGHTH)
	if n > 0:
		amounts[n - 1] = last
	return amounts


static func _liquid(sub: int, amounts: Array[int]) -> Array:
	## One row of _stand: liquid particles of sub with the given amounts.
	return [sub, LIQUID, amounts]


static func _sand(amounts: Array[int]) -> Array:
	## One row of _stand: sediment particles of the fixture's sand (class
	## 40_960, viscosity_q 0) with the given amounts.
	return [H.SAND, SEDIMENT, amounts]


static func _form(s: LiquidState) -> void:
	## This substep's stage 3 fields over the particles as they lie, the
	## lists among them, and both changed flags cleared, so that a flag
	## read after a run is the run's.
	L.settle_fields(s)
	s.changed.fill(0)


static func _laid(s: LiquidState, a: int, b: int, rows_a: Array, rows_b: Array, words: Array = []) -> LiquidState:
	## The given state with rows of [substance, kind, amounts] laid in its
	## cell a and then in its cell b, the particle indices in the order
	## laid, each of words, [particle, word, value], stored, the fields
	## formed and the changed flags cleared. No credit is laid but those
	## words names.
	var sides: Array = [rows_a, rows_b]
	for side in range(2):
		var rows: Array = sides[side]
		for row: Array in rows:
			var sub: int = row[0]
			var kind: int = row[1]
			var amounts: Array[int] = []
			amounts.assign(row[2])
			L.lay(s, a if side == 0 else b, sub, kind, amounts)
	for row: Array in words:
		var i: int = row[0]
		var word: int = row[1]
		var value: int = row[2]
		s.set_particle(i, word, value)
	_form(s)
	return s


static func _stand(horizontal: bool, rows_a: Array, rows_b: Array, words: Array = []) -> LiquidState:
	## The fixture (LiquidTestHelpers.settle_pair) laid from rows (_laid).
	var s := L.settle_pair(horizontal)
	return _laid(s, _a(s), _b(s, horizontal), rows_a, rows_b, words)


static func _cells(s: LiquidState) -> Array:
	## The cell of every particle, in index order.
	var got: Array = []
	for i in range(s.live):
		got.append(s.cell_of_particle(i))
	return got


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


static func _tracer_rows() -> Array:
	## Design 6.10's pair of a sinking tracer, as rows of _stand: a holds a
	## mercury eighth (index 0) and seven water eighths (1 to 7), b eight
	## water eighths (8 to 15). Both cells are exactly full.
	return [[_liquid(H.MERCURY, [EIGHTH]), _liquid(H.WATER, _eighths(7))], [_liquid(H.WATER, _eighths(8))]]


static func _test_gain_table() -> Dictionary:
	## S18's rate (design 6.9) on the registry's table, the design's own
	## rows. LiqSettleSink.gain(rho_h, rho_l, v) is SINK_Q * (rho_h -
	## rho_l) / rho_h, floored, then * SHARE_PACE_Q / v, floored, when v >
	## SHARE_PACE_Q, and at least 1; v is the medium's viscosity_q. The
	## classes (density_q >> 6): mercury 221_184, acid 22_937, water
	## 16_384, oil 13_107, and the fixture's sand 40_960; the viscosities:
	## mercury 157_286, water 314_572, acid 419_430, oil 734_003.
	##   mercury in water: 10_922 * 204_800 = 2_236_825_600, over 221_184
	##     is 10_112 (the header); 10_112 * 157_286 = 1_590_476_032 =
	##     314_572 * 5056 exactly: 5056.
	##   mercury in acid: 10_922 * 198_247 = 2_165_253_734, over 221_184
	##     is 9789 (221_184 * 9789 = 2_165_170_176, 83_558 short); 9789 *
	##     157_286 = 1_539_672_654, over 419_430 is 3670 (419_430 * 3670 =
	##     1_539_308_100, 364_554 short).
	##   mercury in oil: 10_922 * 208_077 = 2_272_616_994, over 221_184 is
	##     10_274 (221_184 * 10_274 = 2_272_444_416, 172_578 short); 10_274
	##     * 157_286 = 1_615_956_364, over 734_003 is 2201 (734_003 * 2201
	##     = 1_615_540_603, 415_761 short).
	##   sand in water: 6553 (the header); 6553 * 157_286 = 1_030_695_158,
	##     over 314_572 is 3276 (314_572 * 3276 = 1_030_537_872, 157_286
	##     short: a half floored).
	##   water rising in mercury: the medium is mercury, at SHARE_PACE_Q
	##     and so not paced: 10_112.
	##   oil rising in water: 10_922 * 3277 = 35_791_394, over 16_384 is
	##     2184 (16_384 * 2184 = 35_782_656, 8738 short); half, 1092.
	## The edges: gain(3, 2, 0) = 10_922 / 3 = 3640 (a viscosity of 0 is
	## not paced); gain(1_048_575, 1_048_574, 0) = 10_922 / 1_048_575 = 0,
	## held to the floor of 1, so the least contrast still passes; and a
	## medium one quantum past SHARE_PACE_Q is paced: 10_112 * 157_286 /
	## 157_287 = 10_111 (157_287 * 10_111 = 1_590_328_857, 147_175 short).
	## Break: divide by the lighter class, take the falling class's
	## viscosity for the medium's, or drop the floor of 1 (a pair of near
	## classes would never sort). (Pacing at >= is no break: at a medium
	## of SHARE_PACE_Q the paced gain is g * K / K = g, exactly.)
	var p := _registry_props()
	var fixture := L.props()
	var names: Array[String] = ["Mercury", "Acid", "Water", "Oil"]
	var rho: Array = []
	var v: Array = []
	for liquid in names:
		var id := p.id_of(liquid)
		rho.append(LiqSettlePotential.class_of(p.density_q[id]))
		v.append(p.viscosity_q[id])
	var sand := LiqSettlePotential.class_of(fixture.density_q[H.SAND])
	var mercury: int = rho[0]
	var acid: int = rho[1]
	var water: int = rho[2]
	var oil: int = rho[3]
	var v_mercury: int = v[0]
	var v_acid: int = v[1]
	var v_water: int = v[2]
	var v_oil: int = v[3]
	var table: Array = [
		LiqSettleSink.gain(mercury, water, v_water), LiqSettleSink.gain(mercury, acid, v_acid), LiqSettleSink.gain(mercury, oil, v_oil),
		LiqSettleSink.gain(sand, water, v_water), LiqSettleSink.gain(mercury, water, v_mercury), LiqSettleSink.gain(water, oil, v_water),
	]
	var edges: Array = [
		LiqSettleSink.gain(3, 2, 0), LiqSettleSink.gain(1_048_575, 1_048_574, 0), LiqSettleSink.gain(mercury, water, 157_287),
		LiqSettleSink.gain(mercury, water, 0), LiquidConstants.SINK_Q,
	]
	var read: Array = [rho, sand, v]
	var read_expected: Array = [[221_184, 22_937, 16_384, 13_107], 40_960, [157_286, 419_430, 314_572, 734_003]]
	var table_expected: Array = [5056, 3670, 2201, 3276, 10_112, 1092]
	var edges_expected: Array = [3640, 1, 10_111, 10_112, 10_922]
	var ok := read == read_expected and table == table_expected and edges == edges_expected
	var msg := "expected [the classes of the registry's mercury, acid, water and oil, the fixture's sand, the four viscosities] %s, the gains of [mercury in water, in acid, in oil, sand in water, water rising in mercury, oil rising in water] %s and [gain(3, 2, 0), gain(1_048_575, 1_048_574, 0), mercury in water at v = 157_287, at v = 0, SINK_Q] %s; got %s, %s, %s" % [
		str(read_expected), str(table_expected), str(edges_expected), str(read), str(table), str(edges)]
	return H.result("sink_gain_table", ok, msg)


static func _syrup_pair() -> LiquidState:
	## The vertical fixture's shape (3x4, walled, a = 4 over b = 7) over
	## the fixture's table and two substances more, both liquids of
	## viscosity 1_000_000 ppm, viscosity_q 1_048_576: Syrup (id 9), of
	## water's density, 1_000_000 ppm, so of water's class, 16_384; and
	## Tar (id 10), of density 2_000_000 ppm, density_q 2_097_152, class
	## 32_768. No particle.
	var p := L.props()
	p.add_ppm("Syrup", SubstanceDef.Phase.LIQUID, 1_000_000, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 1_000_000)
	p.add_ppm("Tar", SubstanceDef.Phase.LIQUID, 2_000_000, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 1_000_000)
	var s := LiquidState.new(3, 4, p.size())
	s.set_substance_table(p)
	for y in range(s.height):
		for x in range(s.width):
			if x == 0 or y == 0 or x == s.width - 1 or y == s.height - 1:
				s.obstacle[y * s.width + x] = 1
	return s


static func _gains(s: LiquidState, pairs: Array) -> Array:
	## gain_of of the vertical fixture's pair over the state, for each
	## [k1, k2] of pairs, asked of the pair's sink: the LiqSettleSink the
	## pair makes at its start (LiqSettleSink.new(pair, s)), which is the
	## one the flat law's plan asks (LiqSettlePlan: pair.sink.gain_of,
	## share_cap).
	var pair := _pair(s, false)
	var got: Array = []
	for row: Array in pairs:
		var k1: int = row[0]
		var k2: int = row[1]
		got.append(pair.sink.gain_of(k1, k2))
	return got


static func _test_medium_by_amount_and_tie() -> Dictionary:
	## S18's medium (design 6.9; the call C9): of the two classes of an
	## exchange the one with the larger amount in the pair's two cells, a
	## tie going to the more viscous, and v the largest viscosity_q among
	## the substances of the medium's live particles in the pair.
	## LiqSettleSink.gain_of(k1, k2) on vertical pairs, the classes named
	## by their index into the pair's, in either order:
	##   - a mercury eighth and seven of water over eight of water: water
	##     has 15 eighths to mercury's 1, so the medium is water: 5056;
	##   - a water eighth and seven of mercury over eight of mercury:
	##     mercury, which is not paced: 10_112;
	##   - a cell of mercury over a cell of water, equal amounts: the more
	##     viscous, water: 5056 (a tie never speeds a passage);
	##   - the same with the water one quantum short: mercury, 10_112;
	##     with the mercury one quantum short: water, 5056.
	## The medium's viscosity is its thickest live particle's: with Syrup,
	## a liquid of water's class and viscosity_q 1_048_576, for the last
	## of the upper cell's waters (eight particles of the class follow it
	## in the lower cell) or for the last of the lower cell's (the medium
	## is read over both cells, and here every other particle of the class
	## comes before it) the pair still holds two classes and the gain is
	## 10_112 * 157_286 / 1_048_576 = 1_590_476_032 / 1_048_576 = 1516
	## (1_048_576 * 1516 = 1_589_641_216, 834_816 short); with the Syrup
	## particle dead (amount 0) it is absent and the gain is 5056 again.
	## A tie goes to the more viscous whichever of the two it is: Tar
	## (class 32_768, viscosity_q 1_048_576) over water, a cell of each:
	## the denser is the thicker, and the gain is 10_922 * 16_384 / 32_768
	## = 5461, then 5461 * 157_286 / 1_048_576 = 858_938_846 / 1_048_576 =
	## 819 (1_048_576 * 819 = 858_783_744, 155_102 short); with the Tar
	## one quantum short water is the medium, 858_938_846 / 314_572 =
	## 2730 (314_572 * 2730 = 858_781_560, 157_286 short); with the water
	## one quantum short, Tar, 819.
	## Only the two classes asked are weighed: a mercury eighth and two of
	## water over a cell of sand, rho = [221_184, 40_960, 16_384]: mercury
	## through water reads water (two eighths to one), 5056, though the
	## sand outweighs both; mercury through sand reads sand, viscosity_q
	## 0, 8899; sand through water reads sand, 6553.
	## The amounts are read at the pair's start, which under the flat law
	## is the pair as it stands for the whole of its plan: the pair
	## applies nothing. (Under the first law this test also walked a pair
	## through a pass applied and read the gain again; that part left
	## with the law.)
	## Break: take the denser class or the upper cell's particle for the
	## medium, send a tie to the faster liquid, to the lighter or to the
	## denser, weigh a third class, read the viscosity of the medium's
	## first particle, of its last or of a dead one, or read the amounts
	## of one cell.
	var both: Array = [[0, 1], [1, 0]]
	var tracer := _tracer_rows()
	var short := _eighths(8, EIGHTH - 1)
	var two: Array = [
		_gains(_stand(false, tracer[0], tracer[1]), both),
		_gains(_stand(false, [_liquid(H.WATER, [EIGHTH]), _liquid(H.MERCURY, _eighths(7))], [_liquid(H.MERCURY, _eighths(8))]), both),
		_gains(_stand(false, [_liquid(H.MERCURY, _eighths(8))], [_liquid(H.WATER, _eighths(8))]), both),
		_gains(_stand(false, [_liquid(H.MERCURY, _eighths(8))], [_liquid(H.WATER, short)]), both),
		_gains(_stand(false, [_liquid(H.MERCURY, short)], [_liquid(H.WATER, _eighths(8))]), both),
	]
	var two_expected: Array = [[G_WATER, G_WATER], [G_MERCURY, G_MERCURY], [G_WATER, G_WATER], [G_MERCURY, G_MERCURY], [G_WATER, G_WATER]]
	var syrup := 9
	var above := _syrup_pair()
	_laid(above, 4, 7, [_liquid(H.MERCURY, [EIGHTH]), _liquid(H.WATER, _eighths(6)), _liquid(syrup, [EIGHTH])], [_liquid(H.WATER, _eighths(8))])
	var below := _syrup_pair()
	_laid(below, 4, 7, tracer[0], [_liquid(H.WATER, _eighths(7)), _liquid(syrup, [EIGHTH])])
	var dead := _syrup_pair()
	_laid(dead, 4, 7, [_liquid(H.MERCURY, [EIGHTH]), _liquid(H.WATER, _eighths(7)), _liquid(syrup, [0])], [_liquid(H.WATER, _eighths(8))])
	var tar := 10
	var tied := _syrup_pair()
	_laid(tied, 4, 7, [_liquid(tar, _eighths(8))], [_liquid(H.WATER, _eighths(8))])
	var tar_short := _syrup_pair()
	_laid(tar_short, 4, 7, [_liquid(tar, short)], [_liquid(H.WATER, _eighths(8))])
	var water_short := _syrup_pair()
	_laid(water_short, 4, 7, [_liquid(tar, _eighths(8))], [_liquid(H.WATER, short)])
	var thick: Array = [
		Array(_pair(above, false).rho), above.substance_viscosity[syrup], _gains(above, both), _gains(below, both), _gains(dead, both),
		Array(_pair(tied, false).rho), tied.substance_viscosity[tar], _gains(tied, both), _gains(tar_short, both), _gains(water_short, both),
	]
	var thick_expected: Array = [
		[221_184, 16_384], 1_048_576, [1516, 1516], [1516, 1516], [G_WATER, G_WATER], [32_768, 16_384], 1_048_576, [819, 819], [2730, 2730], [819, 819],
	]
	var three := _stand(false, [_liquid(H.MERCURY, [EIGHTH]), _liquid(H.WATER, _eighths(2))], [_sand(_eighths(8))])
	var third: Array = [Array(_pair(three, false).rho), _gains(three, [[0, 2], [2, 0], [0, 1], [1, 2]])]
	var third_expected: Array = [[221_184, 40_960, 16_384], [G_WATER, G_WATER, G_MERCURY_SAND, G_SAND_WATER]]
	var ok := two == two_expected and thick == thick_expected and third == third_expected
	var msg := "expected gain_of both ways for [a mercury eighth in water, a water eighth in mercury, a cell of mercury over a cell of water, the water a quantum short, the mercury a quantum short] %s, with Syrup [rho, its viscosity_q, the gains with it above, below, dead] and Tar over water [rho, its viscosity_q, the gains at a tie, with the Tar a quantum short, with the water a quantum short] %s, and over a cell of sand [rho, the gains of mercury and water both ways, mercury and sand, sand and water] %s; got %s, %s, %s" % [
		str(two_expected), str(thick_expected), str(third_expected), str(two), str(thick), str(third)]
	return H.result("sink_medium_by_amount_and_tie", ok, msg)


static func _test_range_products() -> Dictionary:
	## The range row of N9 (design 7.3; exact T3), each bound a named
	## predicate of LiqSettleSink asserted where its value is formed (the
	## plan's decision 4), called here at the edge and one past.
	##   - SINK_Q * (rho_h - rho_l) is under 2^34 = 17_179_869_184: a
	##     class is 2 to 1_048_575 (N8), so the difference is at most
	##     1_048_573 and the product 10_922 * 1_048_573 = 11_452_514_306
	##     (2^33.4); divided by a class density, the quotient is at most
	##     SINK_Q. contrast_fits: 0, that product and 2^34 - 1 fit, 2^34
	##     and -1 do not. At that edge gain(1_048_575, 2, 0) =
	##     11_452_514_306 / 1_048_575 = 10_921 (1_048_575 * 10_921 =
	##     11_451_487_575, 1_026_731 short).
	##   - g * SHARE_PACE_Q is under 2^32 = 4_294_967_296: g is at most
	##     10_922 and the product 10_922 * 157_286 = 1_717_877_692;
	##     divided by a positive word. rate_fits: 0, that product and
	##     2^32 - 1 fit, 2^32 and -1 do not. With the divisor at the
	##     word's top, gain(1_048_575, 2, 2^31 - 1) = 10_921 * 157_286 /
	##     2_147_483_647 = 0, held to 1.
	##   - FRAC_ONE * g is under 2^34: at most 1_048_576 * 10_922 =
	##     11_452_547_072. cap_fits: 0, that product and 2^34 - 1 fit,
	##     2^34 and -1 do not.
	## The stored credit's range is the state's predicate and is held in
	## test_liquid_settle_pace.gd; the accrued credit's (a stored credit
	## and one gain, under 2 * POS_ONE in magnitude) was the first law's
	## accrual in the pair and left with it (accrued_fits).
	## Break: let a predicate take its bound, form a product without its
	## assert, or divide by the viscosity before the product is formed.
	var edge_contrast := LiquidConstants.SINK_Q * 1_048_573
	var edge_rate := LiquidConstants.SINK_Q * LiquidConstants.SHARE_PACE_Q
	var edge_cap := FRAC_ONE * LiquidConstants.SINK_Q
	var fits: Array = [
		[
			LiqSettleSink.contrast_fits(0), LiqSettleSink.contrast_fits(edge_contrast), LiqSettleSink.contrast_fits((1 << 34) - 1),
			LiqSettleSink.contrast_fits(1 << 34), LiqSettleSink.contrast_fits(-1),
		],
		[
			LiqSettleSink.rate_fits(0), LiqSettleSink.rate_fits(edge_rate), LiqSettleSink.rate_fits((1 << 32) - 1), LiqSettleSink.rate_fits(1 << 32),
			LiqSettleSink.rate_fits(-1),
		],
		[
			LiqSettleSink.cap_fits(0), LiqSettleSink.cap_fits(edge_cap), LiqSettleSink.cap_fits((1 << 34) - 1), LiqSettleSink.cap_fits(1 << 34),
			LiqSettleSink.cap_fits(-1),
		],
	]
	var row: Array = [true, true, true, false, false]
	var fits_expected: Array = [row, row, row]
	var edges: Array = [
		edge_contrast, edge_rate, edge_cap, LiqSettleSink.gain(1_048_575, 2, 0), LiqSettleSink.gain(1_048_575, 2, 2_147_483_647),
	]
	var edges_expected: Array = [11_452_514_306, 1_717_877_692, 11_452_547_072, 10_921, 1]
	var asserting: Array = [
		_lines("static func gain(", "\\bassert\\(contrast_fits\\(contrast\\)"), _lines("static func gain(", "\\bassert\\(rate_fits\\(product\\)"),
		_lines("func share_cap(", "\\bassert\\(cap_fits\\(product\\)"),
		_lines("static func gain(", "\\bassert\\(LiqSettlePotential\\.class_fits\\(rho_h\\) and LiqSettlePotential\\.class_fits\\(rho_l\\) and rho_h > rho_l\\b"),
		_lines("static func gain(", "\\bassert\\(LiquidMath\\.fits_i32\\(viscosity_q\\) and viscosity_q >= 0\\b"),
	]
	var asserting_expected: Array = [1, 1, 1, 1, 1]
	var ok := fits == fits_expected and edges == edges_expected and asserting == asserting_expected
	var msg := "expected contrast_fits, rate_fits and cap_fits of [0, the edge's product, the bound less 1, the bound, -1] %s, [the three edges' products, gain(1_048_575, 2, 0), gain(1_048_575, 2, 2^31 - 1)] %s, and one line each asserting [the contrast's product, the rate's, the cap's, the two classes, the viscosity's word] %s; got %s, %s, %s" % [
		str(fits_expected), str(edges_expected), str(asserting_expected), str(fits), str(edges), str(asserting)]
	return H.result("sink_range_products", ok, msg)


static func _test_waiting_pool_is_awake() -> Dictionary:
	## Awake (design 6.9 and 6.1): a waiting holder's credit grows by at
	## least 1 and is stored; the credit is a motion word, so the store
	## sets the changed flag and a pool with a passage pending stays
	## awake until it has passed, with no flag written by hand. The
	## tracer's pair (_tracer_rows), every credit 0, one run of the whole
	## stage: nothing moves, the pair waited, the mercury holds 5056 and
	## the flag is set; a second run (the fields formed again, the flags
	## cleared) leaves 10_112 and the flag set again. A waiting pair's
	## count is the tally's waits and feeds nothing: the same run with no
	## tally leaves the same words.
	## With the tracer in the floor row (eight water eighths over the
	## mercury, laid with the credit -3904 a passage left it, and seven
	## water eighths) no candidate descends, no particle is a holder,
	## the upper waters' credits are 0 already: a run of the stage moves
	## no word and sets no flag, so the pool can sleep (exact P5), and
	## the mercury keeps its credit (design 6.9: left over).
	## Break: keep the credit in the pair alone (nothing stored: the pool
	## sleeps with the tracer hanging, and wakes never), set the flag by
	## hand in a pair that did not wait, or reset the floor row's credit.
	var tracer := _tracer_rows()
	var s := _stand(false, tracer[0], tracer[1])
	var before := _cells(s)
	var tally := LiqSettleTally.new()
	LiqSettle.run(s, 0, tally)
	var first: Array = [_cells(s) == before, tally.waits, s.particle(0, W_SINK_CREDIT), s.changed[s.flag]]
	_form(s)
	LiqSettle.run(s, 0, tally)
	var second: Array = [_cells(s) == before, tally.waits, s.particle(0, W_SINK_CREDIT), s.changed[s.flag]]
	var bare := _stand(false, tracer[0], tracer[1])
	LiqSettle.run(bare)
	_form(bare)
	LiqSettle.run(bare)
	var rested := _stand(false, [_liquid(H.WATER, _eighths(8))], [_liquid(H.MERCURY, [EIGHTH]), _liquid(H.WATER, _eighths(7))], [[8, W_SINK_CREDIT, -3904]])
	var words := rested.particles.duplicate()
	var rest_tally := LiqSettleTally.new()
	LiqSettle.run(rested, 0, rest_tally)
	var floor_row: Array = [rested.particles == words, rested.changed[rested.flag], rest_tally.waits, rested.particle(8, W_SINK_CREDIT)]
	var got: Array = [first, second, bare.particles == s.particles, floor_row]
	var expected: Array = [[true, 1, G_WATER, 1], [true, 2, 2 * G_WATER, 1], true, [true, 0, 0, -3904]]
	var ok := got == expected
	var msg := "expected [after one run of the stage [the cells kept, waits, the tracer's credit, the changed flag], after a second, the same words with no tally, with the tracer in the floor row [every word kept, the changed flag, waits, its credit]] %s; got %s" % [
		str(expected), str(got)]
	return H.result("sink_waiting_pool_is_awake", ok, msg)
