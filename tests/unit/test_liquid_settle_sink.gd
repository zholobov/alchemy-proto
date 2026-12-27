class_name TestLiquidSettleSink
extends RefCounted
## Unit tests for the sink pace's rate, S18 (settling design 2026-11-23,
## 6.9; LiqSettleSink.gain, the table of the registry's rates), and for
## a pool with a passage pending staying awake (6.9 and 6.1: the credit
## is a motion word), each figure derived by hand in the test's comment
## (exact T1). The holders, the due passage, who pays and the stored
## range under the flat law are held in test_liquid_settle_pace.gd.
##
## The stage's first law (S7's pass loop over valued candidates: the
## whole moves, swaps, exchanges, shares, exchange shares and exchanges
## with change) left with settling amendment 3 (2026-12-26, Task F6), and
## its tests left this suite with it; the flat law that stands in its
## place is held in test_liquid_settle_plan.gd, _deliver, _exchange,
## _apply, _phase, _pace and _loud.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

## An eighth of a cell, the spawned particle's amount, 131_072.
const EIGHTH := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const W_SINK_CREDIT := LiquidConstants.W_SINK_CREDIT
## The gains of the header: mercury through water, through mercury, sand
## through water in sand, mercury through sand.
const G_WATER := 5056


static func run_tests() -> Array:
	return [
		_test_gain_table(),
		_test_waiting_pool_is_awake(),
	]


static func _a(s: LiquidState) -> int:
	## Cell a of the fixture's pair, width + 1.
	return s.width + 1


static func _b(s: LiquidState, horizontal: bool) -> int:
	## Cell b of the fixture's pair: a's right neighbour or its lower one.
	return _a(s) + (1 if horizontal else s.width)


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
	## viscosity for the medium's, pace at >= (mercury would lose a
	## quantum), or drop the floor of 1 (a pair of near classes would
	## never sort).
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
