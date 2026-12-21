class_name TestLiquidSettleSink
extends RefCounted
## Unit tests for the sink pace of the settle stage, stage 14b (settling
## design 2026-11-23, 6.9's S18, the owner's choice, with the controller's
## call C9, ruling R171, and 7.3's N9; plan Task 9): LiqSettleSink's rate,
## its medium, its holder, the credit a particle holds in word 14, the
## waiting, the paying, the store and the reset at the pair's end, the
## exchange share's cap, and what the pace leaves alone. Each law stands
## on a pair of a few particles laid by hand with every figure derived
## in its comment (exact T1); the fixture is LiquidTestHelpers'
## (settle_pair, lay, settle_fields): a walled state whose only open
## cells are the pair's, a = 4 over b = 7 on a floor (vertical) or a = 5
## beside b = 6 (horizontal). The stage is called here and by no substep.
##
## The law. In a vertical pair of more than one class a swap, a try of
## an exchange or an exchange with change that leaves compression as it
## is and descends (dcomp = 0, dgrav < 0) is paced: it is a candidate
## only when its holder, the upper cell's particle in it, holds a credit
## of a cell, POS_ONE = 65_536. The first time a paced candidate of a
## holder is valued as a contender in a pair, which is while the best
## so far of its pass leaves compression as it is (ruling R186: behind
## a relief nothing is asked), the holder's credit as accrued is its
## stored credit, word 14, plus that candidate's gain g; a candidate
## taken pays POS_ONE, and g as well when the pair's upper row is even;
## at the pair's end each holder's accrued credit is stored, held to
## -POS_ONE and POS_ONE, and every other particle that was in the upper
## cell at the pair's start is stored 0.
##
## The rate, in POS_ONE quanta a substep, of two classes, h the denser:
##   g = SINK_Q * (rho_h - rho_l) / rho_h, floored, SINK_Q = 10_922;
##   g = g * SHARE_PACE_Q / v, floored, when v > SHARE_PACE_Q = 157_286,
##       v the largest viscosity_q of the medium's live particles, the
##       medium the class of the two with the larger amount in the pair,
##       the more viscous on a tie;
##   g = max(1, g).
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
##
## How a scene is read. Credits are laid by hand: _stand lays no credit
## of its own, so a particle holds 0 unless a row of words names it.
## _ran is one run of the fixture's pair with a tally: [the cells, the
## candidates taken by kind (NONE, the move a to b, the move b to a, the
## swap, the exchange, the share, the exchange share, the exchange with
## change), the pairs that waited, the credit of every particle]. _held
## is the first pass of a fresh pair, valued and not applied: [kind,
## dir, m, the holder LiqSettleSink.holder_of names].

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const SOURCE := "res://src/liquids/twin/settle_sink.gd"
const WHOLE_SOURCE := "res://src/liquids/twin/settle_whole.gd"
const SHARE_SOURCE := "res://src/liquids/twin/settle_share.gd"
const PAIR_SOURCE := "res://src/liquids/twin/settle_pair.gd"
const STAGE_SOURCE := "res://src/liquids/twin/stage_settle.gd"
const FRAC_ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
## An eighth of a cell, the spawned particle's amount, 131_072.
const EIGHTH := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SINK_CREDIT := LiquidConstants.W_SINK_CREDIT
const NONE := LiqSettleChoice.NONE
const MOVE_AB := LiqSettleChoice.MOVE_AB
const SWAP := LiqSettleChoice.SWAP
const EXCHANGE := LiqSettleChoice.EXCHANGE
const SHARE := LiqSettleChoice.SHARE
const XSHARE := LiqSettleChoice.XSHARE
const CHANGE := LiqSettleChoice.CHANGE
## The candidates taken by kind when nothing was, and when one of a kind
## was and nothing else.
const NONE_TAKEN: Array = [0, 0, 0, 0, 0, 0, 0, 0]
const ONE_MOVE: Array = [0, 1, 0, 0, 0, 0, 0, 0]
const ONE_SWAP: Array = [0, 0, 0, 1, 0, 0, 0, 0]
const ONE_EXCHANGE: Array = [0, 0, 0, 0, 1, 0, 0, 0]
const ONE_SHARE: Array = [0, 0, 0, 0, 0, 1, 0, 0]
const ONE_XSHARE: Array = [0, 0, 0, 0, 0, 0, 1, 0]
const ONE_CHANGE: Array = [0, 0, 0, 0, 0, 0, 0, 1]
## The gains of the header: mercury through water, through mercury, sand
## through water in sand, mercury through sand.
const G_WATER := 5056
const G_MERCURY := 10_112
const G_SAND_WATER := 6553
const G_MERCURY_SAND := 8899
## The runs at which the column's tracer changes row (design 6.10: the
## pace's count), and the runs a column is watched for.
const PASSAGES: Array = [13, 26, 39, 52, 65, 78]
const COLUMN_RUNS := 84


static func run_tests() -> Array:
	return [
		_test_gain_table(),
		_test_medium_by_amount_and_tie(),
		_test_holders(),
		_test_gain_of_the_first_valuation(),
		_test_not_asked_behind_a_relief(),
		_test_column_passages(),
		_test_tally_watch(),
		_test_reset_of_a_non_holder(),
		_test_stored_range(),
		_test_credit_read_in_range(),
		_test_exchange_share_cap(),
		_test_not_paced(),
		_test_waiting_pool_is_awake(),
		_test_shares_leave_credits(),
		_test_range_products(),
		_test_asserting_lines(),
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


static func _low(rows_a: Array, rows_b: Array, words: Array = []) -> LiquidState:
	## A vertical pair whose upper row is even: a 3x5 walled state with
	## the cell (1, 1) = 4 walled too, so that its only open cells are a =
	## 7 at (1, 2) over b = 10 at (1, 3), on a floor; laid from rows
	## (_laid).
	var s := L.state(3, 5)
	s.obstacle[4] = 1
	return _laid(s, 7, 10, rows_a, rows_b, words)


static func _credits_at(first: int, values: Array) -> Array:
	## Rows of words that lay the given credits on the particles first,
	## first + 1 and so on.
	var words: Array = []
	for k in range(values.size()):
		words.append([first + k, W_SINK_CREDIT, values[k]])
	return words


static func _cells(s: LiquidState) -> Array:
	## The cell of every particle, in index order.
	var got: Array = []
	for i in range(s.live):
		got.append(s.cell_of_particle(i))
	return got


static func _amounts(s: LiquidState) -> Array:
	## The amount of every particle, in index order.
	var got: Array = []
	for i in range(s.live):
		got.append(s.particle(i, W_AMOUNT))
	return got


static func _credits(s: LiquidState) -> Array:
	## The sink credit, word 14, of every particle, in index order.
	var got: Array = []
	for i in range(s.live):
		got.append(s.particle(i, W_SINK_CREDIT))
	return got


static func _ran_pair(s: LiquidState, a: int, b: int, horizontal: bool, flags: int = 0) -> Array:
	## Runs the pair a, b of the state once with a tally: [the cells, the
	## candidates taken by kind, the pairs that waited, the credits].
	var tally := LiqSettleTally.new()
	LiqSettle.run_pair(s, a, b, horizontal, flags, tally)
	return [_cells(s), Array(tally.taken), tally.waits, _credits(s)]


static func _ran(s: LiquidState, horizontal: bool, flags: int = 0) -> Array:
	## _ran_pair over the fixture's pair.
	return _ran_pair(s, _a(s), _b(s, horizontal), horizontal, flags)


static func _held_on(s: LiquidState, a: int, b: int) -> Array:
	## The first pass of a fresh vertical pair a over b, valued and not
	## applied: [kind, dir, m, the holder LiqSettleSink.holder_of names].
	var pair := LiqSettlePair.new(s, a, b, false)
	var best := LiqSettle.choose(pair, s, false)
	return [best.kind, best.dir, best.m, LiqSettleSink.holder_of(pair, best)]


static func _held(s: LiquidState) -> Array:
	## _held_on over the vertical fixture's pair.
	return _held_on(s, _a(s), _b(s, false))


static func _registry_props() -> CellProps:
	## The registry's substances as the autoload builds them (the list of
	## SUBSTANCE_PATHS loaded in order behind the empty id).
	var registry := load("res://src/substance/substance_registry.gd")
	var defs: Array = [null]
	for path: String in registry.SUBSTANCE_PATHS:
		defs.append(load(path) as SubstanceDef)
	return CellProps.from_substances(defs)


static func _lines(head: String, pattern: String, source: String = SOURCE) -> int:
	## The number of code lines of the function `head` of the source (the
	## pace's, unless another is named) that match the pattern, read with
	## the static guards' scanner (comments and messages left out).
	var text := FileAccess.get_file_as_string(source)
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
	## [k1, k2] of pairs.
	var pair := _pair(s, false)
	var got: Array = []
	for row: Array in pairs:
		var k1: int = row[0]
		var k2: int = row[1]
		got.append(pair.sink.gain_of(k1, k2))
	return got


static func _test_medium_by_amount_and_tie() -> Dictionary:
	## S18's medium (design 6.9; the call C9): of a candidate's two
	## classes the one with the larger amount in the pair's two cells, a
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
	## a liquid of water's class and viscosity_q 1_048_576, for one of the
	## upper cell's waters (or of the lower cell's: the medium is read
	## over both cells) the pair still holds two classes and the gain is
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
	## Only the candidate's two classes are weighed: a mercury eighth and
	## two of water over a cell of sand, rho = [221_184, 40_960, 16_384]:
	## mercury through water reads water (two eighths to one), 5056,
	## though the sand outweighs both; mercury through sand reads sand,
	## viscosity_q 0, 8899; sand through water reads sand, 6553.
	## The amounts are read at the pair's start and are the amounts as
	## the pair stands (design 6.9 reads them "as they stand"): a class's
	## amount over the two cells does not change in a pair's life, which
	## LiqSettlePair asserts wherever it forms the sums (totals_stand: [3,
	## 0] with [0, 2] stand at [3, 2] and not at [3, 3]; one line of
	## _hold). On the pair of an exchange with change from below
	## (_change_below_rows), water 1_279_648 q to mercury's 817_504: the
	## gain is 5056 before the first pass, on the standing pair after it
	## is applied (131_072 q of each class having changed cells) and on a
	## pair formed anew.
	## Break: take the denser class or the candidate's upper particle for
	## the medium, send a tie to the faster liquid, to the lighter or to
	## the denser, weigh a third class,
	## read the viscosity of the medium's first particle or of a dead one,
	## or read the amounts of one cell.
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
	var rows := _change_below_rows()
	var standing_state := _stand(false, rows[0], rows[1], [[2, W_SOLUTE_A, H.ASH], [0, W_SINK_CREDIT, POS_ONE]])
	var standing_pair := _pair(standing_state, false)
	var before := standing_pair.sink.gain_of(0, 1)
	var first := LiqSettle.choose(standing_pair, standing_state, false)
	LiqSettle.apply(standing_pair, standing_state, first)
	var standing_gain := standing_pair.sink.gain_of(0, 1)
	LiqCellLists.run(standing_state)
	var stands: Array = [
		before, first.kind, Array(standing_pair.sums_a), Array(standing_pair.sums_b), standing_gain,
		_pair(standing_state, false).sink.gain_of(0, 1),
		LiqSettlePair.totals_stand(PackedInt64Array([3, 0]), PackedInt64Array([0, 2]), PackedInt64Array([3, 2])),
		LiqSettlePair.totals_stand(PackedInt64Array([3, 0]), PackedInt64Array([0, 2]), PackedInt64Array([3, 3])),
		_lines("func _hold(", "\\bassert\\(totals_stand\\(sums_a, sums_b, _total\\)", PAIR_SOURCE),
	]
	var stands_expected: Array = [G_WATER, CHANGE, [268_928, 779_648], [548_576, 500_000], G_WATER, G_WATER, true, false, 1]
	var ok := two == two_expected and thick == thick_expected and third == third_expected and stands == stands_expected
	var msg := "expected gain_of both ways for [a mercury eighth in water, a water eighth in mercury, a cell of mercury over a cell of water, the water a quantum short, the mercury a quantum short] %s, with Syrup [rho, its viscosity_q, the gains with it above, below, dead] and Tar over water [rho, its viscosity_q, the gains at a tie, with the Tar a quantum short, with the water a quantum short] %s, and over a cell of sand [rho, the gains of mercury and water both ways, mercury and sand, sand and water] %s, and on a pair through its first pass [the gain before, the kind applied, sums_a, sums_b, the gain on the standing pair, on a pair formed anew, totals_stand of [3, 0] and [0, 2] at [3, 2], at [3, 3], its one asserting line in _hold] %s; got %s, %s, %s, %s" % [
		str(two_expected), str(thick_expected), str(third_expected), str(stands_expected), str(two), str(thick), str(third), str(stands)]
	return H.result("sink_medium_by_amount_and_tie", ok, msg)


static func _below_rows() -> Array:
	## Rows for an exchange from below: a holds two mercury eighths
	## (indices 0, 1) and six water eighths (2 to 7), b four water
	## particles of a quarter of a cell, 262_144 q (8 to 11). Both cells
	## are exactly full.
	var quarters: Array[int] = [2 * EIGHTH, 2 * EIGHTH, 2 * EIGHTH, 2 * EIGHTH]
	return [[_liquid(H.MERCURY, _eighths(2)), _liquid(H.WATER, _eighths(6))], [_liquid(H.WATER, quarters)]]


static func _change_below_rows() -> Array:
	## Rows for an exchange with change from below whose walk passes at
	## its first particle (m = 1): a holds mercury of 400_000 q (index 0)
	## and plain water of 648_576 q (1); b water of 500_000 q that carries
	## ash (2; its solute id is laid by the test's words), plain water of
	## 131_072 q (3) and mercury of 417_504 q (4). Both cells are exactly
	## full: 400_000 + 648_576 = 500_000 + 131_072 + 417_504 = 1_048_576.
	return [[_liquid(H.MERCURY, [400_000]), _liquid(H.WATER, [648_576])], [_liquid(H.WATER, [500_000, EIGHTH]), _liquid(H.MERCURY, [417_504])]]


static func _test_holders() -> Dictionary:
	## S18's holder (design 6.9; the call C9): the upper cell's particle
	## in the paced candidate: the swap's particle of a; the exchange's
	## single particle when it goes a to b; the first particle of the
	## group's walk when the single goes b to a, which for an exchange
	## with change of m = 1 is j_m itself. The holder is the one particle
	## whose credit pays. Each scene is a vertical pair of two exactly
	## full cells, every particle of a laid with a credit of POS_ONE, so
	## the first pass's best is due at once; the pair's upper row, 1, is
	## odd, so a passage pays POS_ONE and no more.
	##   - The swap: the tracer's pair (_tracer_rows); the mercury, 0, for
	##     b's first eighth, 8. The holder is 0: it accrues 65_536 + 5056
	##     (water is the medium), pays 65_536 and is stored 5056. The
	##     other seven of a held no candidate and are stored 0; particle
	##     8, which was in b at the pair's start, keeps the 777 laid on it
	##     though it ends in a.
	##   - The same pair with an even upper row (_low: a = 7 at row 2):
	##     the passage pays the gain as well: 65_536 + 5056 - 65_536 - 5056
	##     = 0.
	##   - The exchange a to b: a holds mercury of a quarter of a cell,
	##     262_144 q (0), and six water eighths (1 to 6), b eight water
	##     eighths (7 to 14). The swap for one eighth puts b an eighth
	##     over; the exchange for the first two leaves both fills. Its
	##     single particle, 0, is the holder: stored 5056.
	##   - The exchange b to a (_below_rows): a swap of a mercury eighth
	##     for a quarter of water puts a cell over; each mercury's
	##     exchange with change (an eighth down, an eighth of b's first
	##     quarter shared into a) leaves the fills and is worth -2 * m *
	##     204_800 * (8 * m + 2 * m - m) = -18 * m * m * 204_800 (the
	##     change suite's figure); b's first quarter, 8, for a's two
	##     mercury eighths, m = 2, carries both down, worth -2 * 2 * m *
	##     204_800 * (8 * m + 2 * m - 2 * m) = -32 * m * m * 204_800, and
	##     stands. Its single particle is in b; the holder is the first of
	##     its group, particle 0, which pays: 5056. Particle 1, the
	##     group's second, held its own exchange with change, accrued
	##     65_536 + 5056, paid nothing and is stored at the range's end,
	##     65_536; the water that came up keeps its 0.
	##   - The exchange with change from below with m = 1
	##     (_change_below_rows). Every swap and try carries a net and is
	##     refused. From above, the mercury's walk passes at b's first
	##     water, which carries ash, and a holds no water of that key: no
	##     receiver. From below, b's plain eighth, 3, walks a's mercury,
	##     which passes it at once: j_m is particle 0, need = 131_072, and
	##     the receiver b's mercury, 4 (417_504 + 131_072 = 548_576). It is
	##     worth -2 * 131_072 * 204_800 * (1_048_576 + 400_000 - 417_504 -
	##     131_072) = -48_318_382_080_000_000 and stands (the exchange
	##     share of mercury for plain water passes 65_536 q, half of the
	##     eighth b's water can give, and is worth less). Nothing crosses
	##     back (m 0), so the holder is j_m, particle 0, the giver, which
	##     stays in a with 268_928 q and the credit 5056; particle 1 is
	##     stored 0; particle 3, now in a, keeps its 333 and the receiver
	##     its 444.
	##   - The exchange with change from above with m = 1: design 6.8's
	##     grain, 16_573 q of sand (0) and water of 114_499 q (1) with
	##     seven eighths over eight eighths. The holder is the grain; sand
	##     through water in water gains 3276 (sink_gain_table), which is
	##     what it is stored after paying.
	## Break: let the lower particle of a swap hold, hold an exchange from
	## below by its single particle, by the group's last or by the
	## receiver, pay the gain on an odd row or not on an even one, or pay
	## every particle that crossed.
	var top: Array = [POS_ONE, POS_ONE, POS_ONE, POS_ONE, POS_ONE, POS_ONE, POS_ONE, POS_ONE, POS_ONE]
	var tracer := _tracer_rows()
	var swap_words := _credits_at(0, top.slice(0, 8)) + [[8, W_SINK_CREDIT, 777]]
	var swapped := _stand(false, tracer[0], tracer[1], swap_words)
	var swap: Array = [_held(swapped), _ran(swapped, false)]
	var swap_cells: Array = [7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7]
	var swap_expected: Array = [[SWAP, 0, 0, 0], [swap_cells, ONE_SWAP, 0, [G_WATER, 0, 0, 0, 0, 0, 0, 0, 777, 0, 0, 0, 0, 0, 0, 0]]]
	var lowered := _low(tracer[0], tracer[1], swap_words)
	var low: Array = [_held_on(lowered, 7, 10), _ran_pair(lowered, 7, 10, false)]
	var low_cells: Array = [10, 7, 7, 7, 7, 7, 7, 7, 7, 10, 10, 10, 10, 10, 10, 10]
	var low_expected: Array = [[SWAP, 0, 0, 0], [low_cells, ONE_SWAP, 0, [0, 0, 0, 0, 0, 0, 0, 0, 777, 0, 0, 0, 0, 0, 0, 0]]]
	var down := _stand(false, [_liquid(H.MERCURY, [2 * EIGHTH]), _liquid(H.WATER, _eighths(6))], [_liquid(H.WATER, _eighths(8))], _credits_at(0, top.slice(0, 7)))
	var above: Array = [_held(down), _ran(down, false)]
	var above_expected: Array = [
		[EXCHANGE, 0, 2, 0], [[7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7], ONE_EXCHANGE, 0, [G_WATER, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	]
	var below_rows := _below_rows()
	var up := _stand(false, below_rows[0], below_rows[1], _credits_at(0, top.slice(0, 8)))
	var below: Array = [_held(up), _ran(up, false)]
	var below_expected: Array = [
		[EXCHANGE, 1, 2, 0], [[7, 7, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7], ONE_EXCHANGE, 0, [G_WATER, POS_ONE, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	]
	var change_rows := _change_below_rows()
	var change_words: Array = [[2, W_SOLUTE_A, H.ASH], [0, W_SINK_CREDIT, POS_ONE], [1, W_SINK_CREDIT, POS_ONE], [3, W_SINK_CREDIT, 333], [4, W_SINK_CREDIT, 444]]
	var changed := _stand(false, change_rows[0], change_rows[1], change_words)
	var first := LiqSettle.choose(_pair(changed, false), changed, false)
	var change: Array = [
		_held(changed), [first.i, first.klass, first.giver, first.receiver, first.amount, first.dcomp, first.dgrav], _ran(changed, false), _amounts(changed),
	]
	var change_expected: Array = [
		[CHANGE, 1, 0, 0], [3, 0, 0, 4, EIGHTH, 0, -48_318_382_080_000_000], [[4, 4, 7, 4, 7], ONE_CHANGE, 0, [G_WATER, 0, 0, 333, 444]],
		[268_928, 648_576, 500_000, EIGHTH, 548_576],
	]
	var grain_a: Array = [_sand([16_573]), _liquid(H.WATER, [114_499]), _liquid(H.WATER, _eighths(7))]
	var grained := _stand(false, grain_a, [_liquid(H.WATER, _eighths(8))], _credits_at(0, top))
	var grain: Array = [_held(grained), _ran(grained, false)]
	var grain_expected: Array = [
		[CHANGE, 0, 0, 0], [[7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7], ONE_CHANGE, 0, [3276, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	]
	var ok := (swap == swap_expected and low == low_expected and above == above_expected and below == below_expected and change == change_expected
		and grain == grain_expected)
	var msg := "expected [the first pass [kind, dir, m, holder], the run [cells, taken by kind, waits, credits]] for the tracer's swap %s, the same on an even upper row %s, an exchange a to b %s, an exchange b to a %s, an exchange with change from below with m = 1 [the first pass, its [i, klass, giver, receiver, amount, dcomp, dgrav], the run, the amounts] %s and the grain's from above %s; got %s, %s, %s, %s, %s, %s" % [
		str(swap_expected), str(low_expected), str(above_expected), str(below_expected), str(change_expected), str(grain_expected), str(swap), str(low),
		str(above), str(below), str(change), str(grain)]
	return H.result("sink_holders", ok, msg)


static func _test_gain_of_the_first_valuation() -> Dictionary:
	## S18's accrual (design 6.9): the first time in a pair that a paced
	## candidate of a holder is valued, the holder's credit as accrued is
	## its stored credit plus that candidate's gain, and later valuations
	## of any of its candidates read the accrued figure: a holder gains
	## once a pair, by the candidate S7's order values first. A vertical
	## pair of three classes, both cells exactly full and every credit 0:
	## a holds a mercury eighth (index 0) and seven sand eighths (1 to
	## 7); b a water eighth and seven sand eighths. Each of a's particles
	## is valued on its own. The mercury's swaps descend for either class
	## of b; each sand of a descends for the water. Nobody holds a cell
	## of credit, so every one waits and the pair takes nothing.
	##   - b's water first (index 8; the sands 9 to 15): the mercury's
	##     first candidate is its swap for the water; of the two classes
	##     each has an eighth in the pair, a tie, so the medium is the
	##     more viscous, water: 5056. Its swap for the sand, its
	##     exchanges and the tries from below read that figure and add
	##     nothing.
	##   - b's sands first (8 to 14; the water 15): the mercury's first
	##     candidate is its swap for a sand; sand has fourteen eighths to
	##     the mercury's one and viscosity_q 0: 8899.
	## Each sand of a gains by sand through water in sand (fourteen
	## eighths to one), 6553, in both. Were the gain added at every
	## valuation the mercury would hold 5056 + 8899 or more.
	## Each upper particle holds its own credit by whichever candidate is
	## its first: two mercury particles of a quarter of a cell (indices 0,
	## 1) and four water eighths over eight water eighths. A quarter's
	## swap for an eighth puts b over and is not paced; its exchange for
	## b's first two eighths leaves the fills and descends, and is each
	## quarter's first paced candidate: both gain 5056 (water is the
	## medium) and wait.
	## A paced candidate is asked wherever it is valued as a contender,
	## which is while the best so far leaves compression as it is (ruling
	## R186), whether or not it could stand against that best: a swap that
	## is its holder's only paced candidate and is valued behind that
	## particle's own move. a, exactly full: a mercury quarter
	## (0), a mercury eighth (1) and five water eighths; b, an eighth
	## short of full: a water quarter that carries ash (7) and five plain
	## water eighths (8 to 12). The eighth's move down fits and is the
	## pass's best (the quarter's would put b over). Its swap for a plain
	## eighth leaves the fills and descends less (the water rises a
	## cell), so it could not stand; it is valued all the same, and the
	## eighth gains 5056. Nothing else asks for it: its walk of b's water
	## passes at the quarter (a net into the full a; and no water of that
	## key in a for the remainder), and from below b's waters meet a's
	## quarter first. The eighth moves down and keeps the 5056. The
	## quarter gained 5056 by its swap for b's quarter and waits; in the
	## second pass plain mercury and plain water are held in both cells
	## and the exchange share passes 65_536 q (half of the eighth b's
	## water can give, under the cap of 80_896), from the quarter to the
	## eighth below and from b's first plain eighth to a's; then every
	## candidate is the quarter's and waits. One move, one exchange
	## share, and both mercuries hold 5056.
	## Break: add the gain at each valuation, take the largest or the
	## last candidate's gain, deduplicate the upper cell's equal sands in
	## the swaps (one would hold 6553 and six 0) or its equal quarters in
	## the exchanges (one would hold 5056 and one 0), or ask the pace
	## only of a candidate that would stand (the eighth that moves down
	## by its own move would hold 0).
	var a_rows: Array = [_liquid(H.MERCURY, [EIGHTH]), _sand(_eighths(7))]
	var water_first := _stand(false, a_rows, [_liquid(H.WATER, [EIGHTH]), _sand(_eighths(7))])
	var sand_first := _stand(false, a_rows, [_sand(_eighths(7)), _liquid(H.WATER, [EIGHTH])])
	var rho: Array = Array(_pair(water_first, false).rho)
	var quarters := _stand(false, [_liquid(H.MERCURY, [2 * EIGHTH, 2 * EIGHTH]), _liquid(H.WATER, _eighths(4))], [_liquid(H.WATER, _eighths(8))])
	var own_b: Array = [_liquid(H.WATER, [2 * EIGHTH]), _liquid(H.WATER, _eighths(5))]
	var own := _stand(false, [_liquid(H.MERCURY, [2 * EIGHTH, EIGHTH]), _liquid(H.WATER, _eighths(5))], own_b, [[7, W_SOLUTE_A, H.ASH]])
	var got: Array = [
		rho, _ran(water_first, false), water_first.changed[water_first.flag], _ran(sand_first, false), _ran(quarters, false), _ran(own, false),
		_amounts(own),
	]
	var cells: Array = [4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7]
	var sands: Array = [G_SAND_WATER, G_SAND_WATER, G_SAND_WATER, G_SAND_WATER, G_SAND_WATER, G_SAND_WATER, G_SAND_WATER, 0, 0, 0, 0, 0, 0, 0, 0]
	var expected: Array = [
		[221_184, 40_960, 16_384], [cells, NONE_TAKEN, 1, [G_WATER] + sands], 1, [cells, NONE_TAKEN, 1, [G_MERCURY_SAND] + sands],
		[[4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7], NONE_TAKEN, 1, [G_WATER, G_WATER, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
		[[4, 7, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7], [0, 1, 0, 0, 0, 0, 1, 0], 1, [G_WATER, G_WATER, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
		[196_608, 196_608, 196_608, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 2 * EIGHTH, 65_536, EIGHTH, EIGHTH, EIGHTH, EIGHTH],
	]
	var ok := got == expected
	var msg := "expected [rho, the run [cells, taken by kind, waits, credits] with b's water first, its changed flag, the run with b's sands first, the run of two equal mercury quarters, the run of an eighth that moves down behind its own swap, the amounts after it] %s; got %s" % [
		str(expected), str(got)]
	return H.result("sink_gain_of_the_first_valuation", ok, msg)


static func _test_not_asked_behind_a_relief() -> Dictionary:
	## Where the pace is asked (ruling R186, on design 6.9's "the first
	## time a paced candidate of a holder is valued", read as valued as a
	## contender; spike 4's order): a swap, a try of an exchange and an
	## exchange with change are asked only while the best so far of the
	## pass leaves compression as it is. Behind a relief none is asked:
	## its upper particle is no holder in that pass, gains nothing, and,
	## if no later pass of the pair asks for it, is stored 0 at the pair's
	## end. One rule for the three kinds, and no gain twice in a substep.
	## Each tracer below is laid with a credit of 40_000.
	##   - A swap. A mercury eighth (index 0) and eight water eighths, a
	##     an eighth over, above seven water eighths. The mercury's move
	##     down relieves a, dcomp = -m * m = -17_179_869_184, and stands;
	##     its swap for an eighth of b leaves the fills (a stays an
	##     eighth over) and descends, but is valued behind that relief
	##     and asks nothing. The mercury moves down; no pair waited; it
	##     was an upper particle and no holder: 0 (asked whatever stood
	##     it would hold 40_000 + 5056 = 45_056).
	##   - A try. A mercury quarter (0) and seven water eighths, a an
	##     eighth over, above seven water eighths. The swap of the
	##     quarter for one eighth carries a net eighth down and relieves
	##     a; the quarter's exchange for b's first two eighths leaves
	##     compression and descends, behind the relief: not asked. The
	##     swap is taken, unpaced, and the quarter is stored 0.
	##   - An exchange with change. Design 6.8's grain, 16_573 q of sand
	##     (0), with water of 114_499 q, seven eighths and a sliver of
	##     16_573 q, a 16_573 q over, above water of 114_499 q and seven
	##     eighths, b 16_573 q short. The grain's move relieves a, dcomp
	##     = -16_573 * 16_573 = -274_664_329; its only paced candidate is
	##     its exchange with change, which is not formed behind a relief
	##     (S7). The grain moves down and is stored 0.
	##     With no relief (the grain's pair of sink_holders, both cells
	##     exactly full) the exchange with change is asked: the grain
	##     gains 3276 on its 40_000, 43_276, under a cell, and waits.
	##   - Asked in a later pass of the pair. A mercury quarter (0) and a
	##     mercury eighth (1), both laid at 40_000, and six water
	##     eighths, a an eighth over, above a water quarter and a water
	##     eighth. First pass: the quarter's move relieves a and stands;
	##     nothing is asked. Second pass: a is an eighth short, the
	##     eighth's own move fits and leaves compression as it is, and
	##     its swap for b's water quarter (a net eighth into a's room)
	##     is valued behind that move: asked, 40_000 + 5056 = 45_056, not
	##     due. The eighth goes down by its move and keeps the 45_056 (a
	##     particle that falls by a fitting move after it was asked keeps
	##     its gain); two water eighths follow. The quarter held no
	##     candidate while it was above: 0. Four moves; the pair waited.
	##   - No gain twice in a substep. The first scene with its upper
	##     cell in the even row 2 and a full cell of water under b, one
	##     run of the whole stage. Even phase: the mercury goes down by
	##     its relieving move, unasked, and is stored 0. Odd phase: it is
	##     the upper particle of the pair of rows 3 and 4, both full; its
	##     swap is asked and it gains once: 5056 (asked whatever stood it
	##     would hold 40_000 + 2 * 5056 = 50_112 after one substep, a row
	##     down and unpaid).
	## Break: ask a swap or a try whatever stands (the first, second and
	## last rows), form or ask the exchange with change behind a relief,
	## never ask again once a relief was taken in the pair (the eighth
	## beside the quarter would hold 0), or reset a holder that left by
	## a move.
	var laid := 40_000
	var swap := _stand(false, [_liquid(H.MERCURY, [EIGHTH]), _liquid(H.WATER, _eighths(8))], [_liquid(H.WATER, _eighths(7))], _credits_at(0, [laid]))
	var swap_first := LiqSettle.choose(_pair(swap, false), swap, false)
	var swapped: Array = [swap_first.kind, swap_first.i, swap_first.dcomp, _ran(swap, false)]
	var swapped_expected: Array = [
		MOVE_AB, 0, -17_179_869_184, [[7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7], ONE_MOVE, 0, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	]
	var tried := _ran(_stand(false, [_liquid(H.MERCURY, [2 * EIGHTH]), _liquid(H.WATER, _eighths(7))], [_liquid(H.WATER, _eighths(7))], _credits_at(0, [laid])), false)
	var tried_expected: Array = [[7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7], ONE_SWAP, 0, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]]
	var over_a: Array = [_sand([16_573]), _liquid(H.WATER, [114_499]), _liquid(H.WATER, _eighths(7)), _liquid(H.WATER, [16_573])]
	var grain := _stand(false, over_a, [_liquid(H.WATER, [114_499]), _liquid(H.WATER, _eighths(7))], _credits_at(0, [laid]))
	var grain_first := LiqSettle.choose(_pair(grain, false), grain, false)
	var full_a: Array = [_sand([16_573]), _liquid(H.WATER, [114_499]), _liquid(H.WATER, _eighths(7))]
	var waiting := _stand(false, full_a, [_liquid(H.WATER, _eighths(8))], _credits_at(0, [laid]))
	var changed: Array = [grain_first.kind, grain_first.i, grain_first.dcomp, _ran(grain, false), _ran(waiting, false)]
	var changed_expected: Array = [
		MOVE_AB, 0, -274_664_329,
		[[7, 4, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7], ONE_MOVE, 0, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
		[[4, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7], NONE_TAKEN, 1, [laid + 3276, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	]
	var beside := _stand(false, [_liquid(H.MERCURY, [2 * EIGHTH, EIGHTH]), _liquid(H.WATER, _eighths(6))], [_liquid(H.WATER, [2 * EIGHTH, EIGHTH])],
		_credits_at(0, [laid, laid]))
	var later := _ran(beside, false)
	var later_expected: Array = [[7, 7, 7, 7, 4, 4, 4, 4, 7, 7], [0, 4, 0, 0, 0, 0, 0, 0], 1, [0, laid + G_WATER, 0, 0, 0, 0, 0, 0, 0, 0]]
	var column := L.state(3, 6)
	column.obstacle[4] = 1
	L.lay(column, 7, H.MERCURY, LIQUID, [EIGHTH])
	L.lay(column, 7, H.WATER, LIQUID, _eighths(8))
	L.lay(column, 10, H.WATER, LIQUID, _eighths(7))
	L.lay(column, 13, H.WATER, LIQUID, _eighths(8))
	column.set_particle(0, W_SINK_CREDIT, laid)
	_form(column)
	var tally := LiqSettleTally.new()
	LiqSettle.run(column, 0, tally)
	var others := 0
	for i in range(1, column.live):
		others += absi(column.particle(i, W_SINK_CREDIT))
	var substep: Array = [column.cell_of_particle(0), Array(tally.taken), tally.waits, column.particle(0, W_SINK_CREDIT), others]
	var substep_expected: Array = [10, ONE_MOVE, 1, G_WATER, 0]
	var ok := (swapped == swapped_expected and tried == tried_expected and changed == changed_expected and later == later_expected
		and substep == substep_expected)
	var msg := "expected, each tracer laid at 40_000, a swap behind its particle's relieving move [the first pass's kind, particle and dcomp, the run [cells, taken by kind, waits, credits]] %s, a try behind a relieving swap [the run] %s, the grain's exchange with change behind its relieving move [the first pass's kind, particle and dcomp, the run, the run of the grain's pair with no relief] %s, a quarter and an eighth of mercury relieved by a move [the run] %s, and the first scene on an even upper row after one run of the stage [the mercury's cell, taken by kind, waits, its credit, the other credits summed] %s; got %s, %s, %s, %s, %s" % [
		str(swapped_expected), str(tried_expected), str(changed_expected), str(later_expected), str(substep_expected), str(swapped), str(tried),
		str(changed), str(later), str(substep)]
	return H.result("sink_not_asked_behind_a_relief", ok, msg)


static func _column(top: int) -> LiquidState:
	## A walled column of seven full cells whose top cell is in row `top`:
	## a 3-wide state of top + 8 rows, every cell an obstacle but (1, top)
	## to (1, top + 6), the row below them the floor. The top cell holds a
	## mercury eighth (index 0) and seven water eighths, each of the six
	## under it eight water eighths; every credit 0, p 0. No field is
	## formed.
	var s := L.state(3, top + 8)
	for y in range(1, top):
		s.obstacle[y * s.width + 1] = 1
	L.lay(s, top * s.width + 1, H.MERCURY, LIQUID, [EIGHTH])
	L.lay(s, top * s.width + 1, H.WATER, LIQUID, _eighths(7))
	for y in range(top + 1, top + 7):
		L.lay(s, y * s.width + 1, H.WATER, LIQUID, _eighths(8))
	return s


static func _descent(top: int) -> Array:
	## The column of _column(top) run for COLUMN_RUNS substeps of the stage
	## alone (the fields formed, then LiqSettle.run): [the runs, counted
	## from 1, at which the tracer's row changed, the rows it fell at each,
	## its credit after each of those runs, the candidates taken by kind
	## over the whole, the sum of the other particles' credits at the
	## end].
	var s := _column(top)
	var tally := LiqSettleTally.new()
	var runs: Array = []
	var fell: Array = []
	var credits: Array = []
	var row := s.cell_of_particle(0) / s.width
	for run in range(1, COLUMN_RUNS + 1):
		L.settle_fields(s)
		LiqSettle.run(s, 0, tally)
		var now := s.cell_of_particle(0) / s.width
		if now != row:
			runs.append(run)
			fell.append(now - row)
			credits.append(s.particle(0, W_SINK_CREDIT))
			row = now
	var others := 0
	for i in range(1, s.live):
		others += absi(s.particle(i, W_SINK_CREDIT))
	return [runs, fell, credits, Array(tally.taken), others]


static func _test_column_passages() -> Dictionary:
	## The pace's count (design 6.10; spike 4 met 13 and 78): a walled
	## column of seven full cells, six of water under one whose first
	## eighth is mercury, p 0, every credit 0, the stage alone run a
	## substep at a time (the fields formed, then LiqSettle.run). The
	## tracer's cell is the upper cell of one vertical pair a substep, so
	## it gains 5056 a substep (the swap for the first eighth below is
	## its first candidate and water the medium) and passes a row when it
	## holds 65_536: 12 * 5056 = 60_672 is short and 13 * 5056 = 65_728 is
	## not, so the first passage is at run 13 and passage k at ceil(k *
	## 65_536 / 5056): 13, 26, 39, 52, 65 and 78, one row each, and at no
	## other run of 84. Each passage is one swap and nothing else is
	## taken: six swaps.
	## The credit, with the top cell in row 1. Run 13: the pair of rows 1
	## and 2 is of the odd phase; 65_728 pays 65_536: 192 (13 * 5056 -
	## 65_536). The tracer is then in row 2, an upper cell of the even
	## phase: runs 14 to 26 add 13 * 5056 to 65_920; an even upper row
	## pays the gain as well, 65_920 - 65_536 - 5056 = -4672, and in the
	## odd phase of the same run the tracer, now in row 3, is an upper
	## particle again and gains 5056: 384. So the gain paid ahead is the
	## gain of that second phase, and every passage leaves 192 more than
	## the last: 192, 384, 576, 768 and 960. The sixth, run 78, is from
	## row 6, even: 960 + 65_728 - 70_592 = -3904, and the tracer is in
	## the floor row, an upper particle of no pair: it keeps -3904, under
	## the gain in magnitude.
	## With the column one row lower (top row 2) the phases exchange and
	## the count is the same. Run 13 pays ahead, 65_728 - 70_592 = -4864,
	## and the odd phase of that run gains: 192, as before. Then 384, 576
	## (through -4480), 768, 960 (through -4096), and the sixth passage,
	## from row 7, odd, pays 65_536 alone: 960 + 65_728 - 65_536 = 1152.
	## No other particle holds a credit at the end: each water that was
	## an upper particle of a pair of two classes held no candidate
	## (water for mercury below it rises) and was stored 0.
	## Pinned by derivation; the run replays it (T4).
	## Break: gain in both vertical phases of a substep, pay the gain on
	## every passage or on none (the lower column, or the upper, would
	## pass at run 12 or keep another credit), let the passage wait for a
	## credit above a cell, or drop the credit at a passage.
	var upper := _descent(1)
	var lower := _descent(2)
	var one_each: Array = [1, 1, 1, 1, 1, 1]
	var six_swaps: Array = [0, 0, 0, 6, 0, 0, 0, 0]
	var upper_expected: Array = [PASSAGES, one_each, [192, 384, 576, 768, 960, -3904], six_swaps, 0]
	var lower_expected: Array = [PASSAGES, one_each, [192, 384, 576, 768, 960, 1152], six_swaps, 0]
	var ok := upper == upper_expected and lower == lower_expected
	var msg := "expected [the runs at which the tracer changed row, the rows it fell at each, its credit after each, the candidates taken by kind, the other particles' credits summed at the end] with the top cell in row 1 %s and in row 2 %s; got %s and %s" % [
		str(upper_expected), str(lower_expected), str(upper), str(lower)]
	return H.result("sink_column_passages", ok, msg)


static func _watch_row(t: LiqSettleTally) -> Array:
	## The watch's counts of a tally: [watch_pairs, watch_loud,
	## watch_paced, watch_unpaced].
	return [t.watch_pairs, t.watch_loud, t.watch_paced, t.watch_unpaced]


static func _watched_column(runs: int, watched: int, loud_at: int = -1) -> Array:
	## The column of _column(1) run for `runs` substeps of the stage alone
	## (the fields formed, then LiqSettle.run) with a tally watching
	## particle `watched`; with loud_at 0 or more, that particle's vel_x
	## is laid at QUIET_SPEED_Q before the first run. Returns [the watch's
	## counts, the tracer's row at the end, the particle buffer].
	var s := _column(1)
	if loud_at >= 0:
		s.set_particle(loud_at, LiquidConstants.W_VEL_X, LiquidConstants.QUIET_SPEED_Q)
	var tally := LiqSettleTally.new()
	tally.watched = watched
	for _run in range(runs):
		L.settle_fields(s)
		LiqSettle.run(s, 0, tally)
	return [_watch_row(tally), s.cell_of_particle(0) / s.width, s.particles.duplicate()]


static func _test_tally_watch() -> Dictionary:
	## The tally's watch (rulings R187, R192 and R201b; LiqSettleTally's
	## header): for one watched particle, the pair-phases its pair ran
	## in, those of them in which the pair was loud, and those in which
	## the particle changed cell by a paced candidate and by one that is
	## not paced. It feeds nothing: the stage leaves the same words with
	## no tally, with a tally and with a tally that watches.
	## (a) The column of sink_column_passages with its top cell in row 1
	## (_column(1): seven full cells in a 3-wide walled state, the tracer,
	## particle 0, a mercury eighth in the top cell), the stage alone.
	## Every horizontal pair of the column holds an obstacle and is
	## skipped (S2), and so is the vertical pair of rows 0 and 1 (the
	## ring). While the tracer is in row 1 its cell is in one pair that
	## runs a substep, rows 1 and 2, of the odd phase. Thirteen runs: 13
	## pair-phases, none loud (every velocity 0), and at run 13 the swap
	## (13 * 5056 = 65_728 pays a cell): one paced passage, none unpaced;
	## the tracer is in row 2. From run 14 the tracer's cell is in two
	## pairs a substep: rows 2 and 3 (even phase, the tracer above) and
	## rows 1 and 2 (odd, the tracer below). Run 26 passes it in the even
	## phase, and the odd phase of that run finds it in row 3, in the
	## pair of rows 3 and 4: two again. So 26 runs count 13 + 13 * 2 = 39
	## pair-phases and two paced passages; the tracer is in row 3.
	## (b) The same column with the first water eighth of the tracer's
	## cell, particle 1, laid at vel_x = QUIET_SPEED_Q = 16_384, 13 runs:
	## the pair of rows 1 and 2 is loud at every run (the stage alone
	## changes no velocity of a particle it does not move), a loud pair
	## takes no gravity candidate (S5) and its pace is not asked: 13
	## pair-phases, 13 loud, no passage, the tracer still in row 1.
	## (c) Watching particle 8, the first water eighth of row 2's cell,
	## 13 runs: its cell is in two pairs a substep, rows 2 and 3 (even)
	## and rows 1 and 2 (odd), 26 pair-phases; at run 13 the swap lifts
	## it into row 1, and the swap is paced (the holder is the tracer,
	## but the watched particle changed cell by it): one paced passage.
	## (d) A move is not paced: the vertical pair fixture (a 3x4 state, a
	## = 4 over b = 7), a water eighth (particle 0) in a over seven in b,
	## the pair run once: it fits exactly and moves down (S16), one
	## pair-phase, one unpaced passage. Run again (the pair still runs,
	## b holding the eight): two pair-phases, nothing more moves.
	## (e) No watch (watched -1, a fresh tally's) counts nothing over the
	## 13 runs of (a), and a watched particle that is dead (the fixture
	## of (d) with particle 0 laid at amount 0) counts nothing: [0, 0, 0,
	## 0] each.
	## (f) The words: the 13 runs of (a) with no tally, with a tally and
	## with the watch leave one particle buffer.
	## Break: count a pair that S2 skips (the horizontal pairs and the
	## ring's: (a) reads 13 * 4 or more), count the particle once a
	## substep and not once a pair-phase ((a) at 26 runs reads 26), read
	## loud from the watched particle's own speed ((b) reads 0 loud),
	## count a passage by the taker's kind and not the watched particle's
	## cell ((c) reads 0 paced), count every candidate taken as a passage
	## ((d)'s second run), count a paced passage as unpaced, or let the
	## watch store a word ((f)).
	var first := _watched_column(13, 0)
	var second := _watched_column(26, 0)
	var loud := _watched_column(13, 0, 1)
	var other := _watched_column(13, 8)
	var none := _watched_column(13, -1)
	var moved := L.settle_pair(false)
	L.lay(moved, 4, H.WATER, LIQUID, [EIGHTH])
	L.lay(moved, 7, H.WATER, LIQUID, _eighths(7))
	var moved_tally := LiqSettleTally.new()
	moved_tally.watched = 0
	var moved_rows: Array = []
	for _run in range(2):
		L.settle_fields(moved)
		LiqSettle.run_pair(moved, 4, 7, false, 0, moved_tally)
		moved_rows.append([_watch_row(moved_tally), moved.cell_of_particle(0)])
	var dead := L.settle_pair(false)
	L.lay(dead, 4, H.WATER, LIQUID, [0])
	L.lay(dead, 7, H.WATER, LIQUID, _eighths(7))
	var dead_tally := LiqSettleTally.new()
	dead_tally.watched = 0
	L.settle_fields(dead)
	LiqSettle.run_pair(dead, 4, 7, false, 0, dead_tally)
	var bare := _column(1)
	var counted := _column(1)
	var counted_tally := LiqSettleTally.new()
	for _run in range(13):
		L.settle_fields(bare)
		LiqSettle.run(bare)
		L.settle_fields(counted)
		LiqSettle.run(counted, 0, counted_tally)
	var first_words: PackedInt32Array = first[2]
	var got: Array = [
		[first[0], first[1]], [second[0], second[1]], [loud[0], loud[1]], [other[0], other[1]], moved_rows,
		none[0], _watch_row(dead_tally), _watch_row(LiqSettleTally.new()), LiqSettleTally.new().watched,
		bare.particles == counted.particles, bare.particles == first_words,
	]
	var expected: Array = [
		[[13, 0, 1, 0], 2], [[39, 0, 2, 0], 3], [[13, 13, 0, 0], 1], [[26, 0, 1, 0], 2],
		[[[1, 0, 0, 1], 7], [[2, 0, 0, 1], 7]],
		[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0], -1,
		true, true,
	]
	var ok := got == expected
	var msg := "expected [[the watch's pairs, loud, paced, unpaced], the tracer's row] of the column after 13 and 26 runs, with a loud neighbour, and watching the first water eighth of the cell below; the falling eighth's two runs [[counts], its cell]; no watch, a dead watched particle, a fresh tally's counts and its watched; the words equal with no tally and a tally, and with the watch: %s; got %s" % [
		str(expected), str(got)]
	return H.result("settle_tally_watch", ok, msg)


static func _kept(s: LiquidState, horizontal: bool) -> Array:
	## One run of the fixture's pair read for what it left: [the run
	## (_ran), every particle word as before it, the changed flag].
	var before := s.particles.duplicate()
	var ran := _ran(s, horizontal)
	return [ran, s.particles == before, s.changed[s.flag]]


static func _test_reset_of_a_non_holder() -> Dictionary:
	## S18's reset (design 6.9): at the pair's end every particle that was
	## in the upper cell at the pair's start and held no paced candidate
	## has its credit set to 0; a holder's is stored as accrued; a
	## particle of the lower cell, and a particle of any pair the pace
	## does not act in, keeps the credit it has.
	##   - The tracer's pair (_tracer_rows), the mercury at 0 and a's
	##     seven waters laid with 1000, -2000, 65_536, -65_536, 5, 6 and 7,
	##     b's first eighth with 4321 and its last with -4321. The mercury
	##     waits and is stored 5056; the seven waters, upper particles
	##     with no candidate of their own, are stored 0; b's keep theirs.
	##     Nothing is taken, the pair waited, and the flag is set.
	##   - Sorted, eight water eighths (credits 9 to 2) over eight of
	##     mercury (the first laid with 11): no candidate descends, so
	##     there is no holder; every water is stored 0 and the flag is
	##     set by those stores; the mercury keeps 11; the pair did not
	##     wait.
	##   - A particle that passes down by a whole move is no holder: a
	##     mercury eighth (credit 300) and a water eighth (400) over six
	##     mercury eighths; both move down (two moves, no wait) and both
	##     were upper particles at the pair's start: 0.
	##   - One class: eight water eighths with those credits over eight
	##     more. The pace does not act (the pair has no LiqSettleSink):
	##     no word changes and no flag is set.
	##   - A horizontal pair of two classes at rest, four mercury eighths
	##     and four of water in each cell, a's laid with credits: the
	##     same, no word changes.
	##   - A particle that gave everything in the pair is stored like the
	##     rest (the pair's end writes by what a particle was at its
	##     start; the buffer's hash takes a dead particle's words until
	##     the boundary compacts it). A holder: mercury of 100_000 q
	##     (index 0, credit 300) and sand of 948_576 q (1, credit 55) over
	##     mercury of 500_000 q and sand of 548_576 q. The mercury's
	##     exchange with change is paced; it gains 8899 (sand is the
	##     medium), 9199 in all, and waits; the exchange share of its
	##     whole amount, under the cap of 142_384 q, stands and leaves it
	##     dead (xshare_dead_giver_absent). At the pair's end the dead
	##     holder is stored its 9199 and the sand 0; the pair waited. A
	##     non-holder: the cap's scene over sand (_cap_rows) with a's
	##     plain mercury at 100_000 q (index 1, credit 4242; a's sand
	##     then 748_576 q): no candidate is paced, the exchange share
	##     passes the 100_000 q whole (t_max; the quotient is (1_048_576
	##     + 300_000 - 358_576) / 2 = 495_000) and the giver is dead; it
	##     and a's other two are stored 0.
	## Break: reset the lower cell's particles or a holder, keep a
	## non-holder's credit (two equal particles would pass on one
	## another's), reset in a pair of one class or in a horizontal pair,
	## reset only the particles still in the upper cell at the end, or
	## pass a dead particle by.
	var tracer := _tracer_rows()
	var waiting_words := _credits_at(1, [1000, -2000, POS_ONE, -POS_ONE, 5, 6, 7]) + [[8, W_SINK_CREDIT, 4321], [15, W_SINK_CREDIT, -4321]]
	var waiting := _stand(false, tracer[0], tracer[1], waiting_words)
	var cells: Array = [4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7]
	var nine_down: Array = [9, 8, 7, 6, 5, 4, 3, 2]
	var sorted := _stand(false, [_liquid(H.WATER, _eighths(8))], [_liquid(H.MERCURY, _eighths(8))], _credits_at(0, nine_down) + [[8, W_SINK_CREDIT, 11]])
	var moved := _stand(false, [_liquid(H.MERCURY, [EIGHTH]), _liquid(H.WATER, [EIGHTH])], [_liquid(H.MERCURY, _eighths(6))], _credits_at(0, [300, 400]))
	var one_class := _stand(false, [_liquid(H.WATER, _eighths(8))], [_liquid(H.WATER, _eighths(8))], _credits_at(0, nine_down))
	var level_rows: Array = [_liquid(H.MERCURY, _eighths(4)), _liquid(H.WATER, _eighths(4))]
	var level := _stand(true, level_rows, level_rows, _credits_at(0, nine_down))
	var dead_holder := _stand(false, [_liquid(H.MERCURY, [100_000]), _sand([948_576])], [_liquid(H.MERCURY, [500_000]), _sand([548_576])],
		_credits_at(0, [300, 55]))
	var a_sand: Array[int] = [748_576]
	var b_sand: Array[int] = [500_000, 190_000]
	var dead_other := _stand(false, [_liquid(H.MERCURY, [200_000, 100_000]), _sand(a_sand)], [_sand(b_sand), _liquid(H.MERCURY, [358_576])],
		[[0, W_SOLUTE_A, H.ASH], [3, W_SOLUTE_A, H.ASH]] + _credits_at(0, [11, 4242, 22]))
	var dead: Array = [_ran(dead_holder, false), _amounts(dead_holder), _ran(dead_other, false), _amounts(dead_other)]
	var dead_expected: Array = [
		[[4, 4, 7, 7], ONE_XSHARE, 1, [9199, 0, 0, 0]], [0, FRAC_ONE, 600_000, 448_576],
		[[4, 4, 4, 7, 7, 7], ONE_XSHARE, 0, [0, 0, 0, 0, 0, 0]], [200_000, 0, 848_576, 500_000, 90_000, 458_576],
	]
	var got: Array = [
		_ran(waiting, false), waiting.changed[waiting.flag], _ran(sorted, false), sorted.changed[sorted.flag], _ran(moved, false),
		_pair(one_class, false).sink == null, _kept(one_class, false), _pair(level, true).sink == null, _kept(level, true),
	]
	var level_cells: Array = [5, 5, 5, 5, 5, 5, 5, 5, 6, 6, 6, 6, 6, 6, 6, 6]
	var expected: Array = [
		[cells, NONE_TAKEN, 1, [G_WATER, 0, 0, 0, 0, 0, 0, 0, 4321, 0, 0, 0, 0, 0, 0, -4321]], 1,
		[cells, NONE_TAKEN, 0, [0, 0, 0, 0, 0, 0, 0, 0, 11, 0, 0, 0, 0, 0, 0, 0]], 1,
		[[7, 7, 7, 7, 7, 7, 7, 7], [0, 2, 0, 0, 0, 0, 0, 0], 0, [0, 0, 0, 0, 0, 0, 0, 0]],
		true, [[cells, NONE_TAKEN, 0, nine_down + [0, 0, 0, 0, 0, 0, 0, 0]], true, 0],
		true, [[level_cells, NONE_TAKEN, 0, nine_down + [0, 0, 0, 0, 0, 0, 0, 0]], true, 0],
	]
	var ok := got == expected and dead == dead_expected
	var msg := "expected [the run [cells, taken by kind, waits, credits] of the tracer's pair with credits laid, its changed flag, the run of water over mercury, its flag, the run of two eighths that move down, no pace in a pair of one class, its [run, every word kept, flag], no pace in a horizontal pair, its [run, every word kept, flag]] %s, and for a holder and a non-holder that end the pair dead [the run, the amounts] each %s; got %s, %s" % [
		str(expected), str(dead_expected), str(got), str(dead)]
	return H.result("sink_reset_of_a_non_holder", ok, msg)


static func _test_stored_range() -> Dictionary:
	## N9's stored range (design 6.9, 7.3): at the pair's end a holder's
	## accrued credit is stored held to -POS_ONE and POS_ONE. A credit as
	## accrued passes POS_ONE whenever a due holder is not taken; it never
	## falls to -POS_ONE (a stored credit is at least -65_536 and gains at
	## least 1, and only a credit of 65_536 or more pays, at most 65_536 +
	## 10_922), so the lower end holds nothing a right pair forms.
	## A vertical pair, both cells exactly full: a holds two mercury
	## eighths (indices 0, 1; the first laid with 65_536, the second with
	## 60_000) and six water eighths (2 to 7, each laid with 65_536), b
	## seven mercury eighths (8 to 14) and one water eighth (15). Mercury
	## has nine eighths in the pair to water's seven, so it is the medium
	## and the gain 10_112. Each mercury of a is valued on its own against
	## b's one water: both swaps leave the fills and descend alike (-2 * m
	## * 204_800 * (8 * m + 2 * m - 7 * m - m) = -4 * m * m * 204_800 by
	## the change suite's figure); the first accrues 65_536 + 10_112 =
	## 75_648 and the second 60_000 + 10_112 = 70_112, both are due, and
	## the first stands. (The exchange share of mercury for water, half an
	## eighth, is worth -2.5 * m * m * 204_800 and loses.) Particle 0
	## swaps with 15 and pays 65_536: 10_112. The second pass finds b all
	## mercury: nothing. Particle 1 ends the pair with 70_112 accrued, a
	## holder that was due and did not pass, and is stored 65_536; the six
	## waters of a are stored 0 and particle 15 keeps its 0.
	## Break: store the accrued credit as it is (the device's word would
	## hold what the next pair's sum wraps), leave a due holder's word as
	## it was (60_000), or let the second mercury pass in the same pair
	## without a lighter particle below.
	var eight: Array = [POS_ONE, 60_000, POS_ONE, POS_ONE, POS_ONE, POS_ONE, POS_ONE, POS_ONE]
	var rows_a: Array = [_liquid(H.MERCURY, _eighths(2)), _liquid(H.WATER, _eighths(6))]
	var rows_b: Array = [_liquid(H.MERCURY, _eighths(7)), _liquid(H.WATER, [EIGHTH])]
	var s := _stand(false, rows_a, rows_b, _credits_at(0, eight))
	var pair := _pair(s, false)
	var read: Array = [pair.sink.gain_of(0, 1), _held(s), LiqSettleSink.accrued_fits(POS_ONE + G_MERCURY), s.particle(1, W_SINK_CREDIT)]
	var ran := _ran(s, false)
	var got: Array = [read, ran]
	var expected: Array = [
		[G_MERCURY, [SWAP, 0, 0, 0], true, 60_000],
		[[7, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 4], ONE_SWAP, 0, [G_MERCURY, POS_ONE, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	]
	var ok := got == expected
	var msg := "expected [[the gain, the first pass [kind, dir, m, holder], accrued_fits of 65_536 + 10_112, the second mercury's credit as laid], the run [cells, taken by kind, waits, credits]] %s; got %s" % [
		str(expected), str(got)]
	return H.result("sink_stored_range", ok, msg)


static func _test_credit_read_in_range() -> Dictionary:
	## The plan's Review Focus: a state whose sink credit lies outside
	## -POS_ONE to POS_ONE (a save from another build, an edited save).
	## The twin's 64 bits would hide what the device's word wraps, so the
	## twin asserts the range of a credit where it reads one, as
	## LiquidState.set_particle does where it stores one. LiqSettleSink.
	## credit_fits is the range, the state's own predicate (credit_in_range,
	## ruling R174: one statement): 65_536 and -65_536 fit, one past
	## either does not. It is asserted in _stored, the one line that reads
	## a stored credit, which due calls for a holder's first valuation; a
	## failed assert cannot be caught, so the lines are read where they
	## stand. A credit at either end is read and accrued: the tracer laid
	## with -65_536 waits and is stored -65_536 + 5056 = -60_480; laid
	## with 65_536 it passes. And the edge of due is a cell exactly: laid
	## with 60_480 the tracer accrues 65_536, is due, passes and holds 0;
	## laid with 60_479 it accrues 65_535, waits and is stored that.
	## Break: read the word without the assert, state the range a second
	## time, read a credit past _stored, or wait at a credit of a cell.
	var fits: Array = [
		LiqSettleSink.credit_fits(POS_ONE), LiqSettleSink.credit_fits(POS_ONE + 1), LiqSettleSink.credit_fits(-POS_ONE),
		LiqSettleSink.credit_fits(-POS_ONE - 1), LiqSettleSink.credit_fits(0),
	]
	var fits_expected: Array = [true, false, true, false, true]
	var text := FileAccess.get_file_as_string(SOURCE)
	var asserting: Array = [
		_lines("func _stored(", "\\bassert\\(credit_fits\\(credit\\)"), _lines("func due(", "\\b_stored\\(holder\\) \\+ g\\b"),
		_lines("static func credit_fits(", "\\breturn LiquidState\\.credit_in_range\\(v\\)"),
		TestStaticGuards.findings(text, PackedStringArray(["\\bW_SINK_CREDIT\\)"]), "settle_sink.gd").size(),
	]
	var asserting_expected: Array = [1, 1, 1, 1]
	var tracer := _tracer_rows()
	var low := _stand(false, tracer[0], tracer[1], [[0, W_SINK_CREDIT, -POS_ONE]])
	var high := _stand(false, tracer[0], tracer[1], [[0, W_SINK_CREDIT, POS_ONE]])
	var low_ran := _ran(low, false)
	var high_ran := _ran(high, false)
	var at := _stand(false, tracer[0], tracer[1], [[0, W_SINK_CREDIT, POS_ONE - G_WATER]])
	var under := _stand(false, tracer[0], tracer[1], [[0, W_SINK_CREDIT, POS_ONE - G_WATER - 1]])
	var at_ran := _ran(at, false)
	var under_ran := _ran(under, false)
	var ends: Array = [
		low_ran[1], low_ran[2], low.particle(0, W_SINK_CREDIT), high_ran[1], high_ran[2], high.particle(0, W_SINK_CREDIT), at_ran[1], at_ran[2],
		at.particle(0, W_SINK_CREDIT), under_ran[1], under_ran[2], under.particle(0, W_SINK_CREDIT),
	]
	var ends_expected: Array = [NONE_TAKEN, 1, -60_480, ONE_SWAP, 0, G_WATER, ONE_SWAP, 0, 0, NONE_TAKEN, 1, POS_ONE - 1]
	var ok := fits == fits_expected and asserting == asserting_expected and ends == ends_expected
	var msg := "expected credit_fits of [65_536, 65_537, -65_536, -65_537, 0] %s, one line each [_stored's assert, due's reading through it, credit_fits by the state's predicate, the one read of word 14 in the source] %s, and the tracer laid at -65_536, at 65_536, at 60_480 and at 60_479 [taken by kind, waits, its credit] each %s; got %s, %s, %s" % [
		str(fits_expected), str(asserting_expected), str(ends_expected), str(fits), str(asserting), str(ends)]
	return H.result("sink_credit_read_in_range", ok, msg)


static func _cap_rows(light: Array) -> Array:
	## Rows of a vertical pair in which the stage's pass takes an exchange
	## share: no swap and no try fits, and no exchange with change has a
	## receiver. a holds mercury of 200_000 q that carries ash (index 0;
	## the solute id is laid by the test's words), plain mercury of
	## 180_000 q (1) and 668_576 q of the lighter row's substance (2); b
	## 500_000 q of it that carries ash (3), 190_000 q of it plain (4) and
	## plain mercury of 358_576 q (5). Both cells are exactly full.
	## light is [substance, kind].
	var a_light: Array[int] = [668_576]
	var b_light: Array[int] = [500_000, 190_000]
	return [
		[_liquid(H.MERCURY, [200_000, 180_000]), [light[0], light[1], a_light]], [[light[0], light[1], b_light], _liquid(H.MERCURY, [358_576])],
	]


static func _capped(light: Array) -> Array:
	## The scene of _cap_rows over the given lighter substance: [the cap
	## of mercury and the lighter class, the exchange shares' builder's
	## [kind, giver, receiver, giver_back, receiver_back, amount, dcomp,
	## dgrav], the first pass's kind, the run [cells, taken by kind,
	## waits, credits], the amounts after it].
	var rows := _cap_rows(light)
	var words: Array = [[0, W_SOLUTE_A, H.ASH], [3, W_SOLUTE_A, H.ASH]]
	var s := _stand(false, rows[0], rows[1], words)
	var pair := _pair(s, false)
	var best := LiqSettleChoice.new()
	LiqSettleShare.exchange_shares(pair, s, best, LiqSettle.gravity_open(pair))
	var built: Array = [best.kind, best.giver, best.receiver, best.giver_back, best.receiver_back, best.amount, best.dcomp, best.dgrav]
	var first := LiqSettle.choose(_pair(s, false), s, false).kind
	return [pair.sink.share_cap(0, 1), built, first, _ran(s, false), _amounts(s)]


static func _test_exchange_share_cap() -> Dictionary:
	## S18's cap on the exchange share (design 6.9): in a vertical pair of
	## more than one class an exchange share's amount, after S12's pace,
	## is max(1, min(t, FRAC_ONE * g / POS_ONE)), g of its two classes:
	## what a full cell passes in a substep at the pace; and both keys
	## are then marked paced, whatever S12 says of the two liquids. For
	## mercury in water the cap is 1_048_576 * 5056 / 65_536 = 80_896 q.
	## The scene (_cap_rows): a vertical pair of two exactly full cells
	## in which the stage's own pass takes the exchange share. Every swap
	## and every try carries a net (no two amounts of different classes
	## are equal across the face: 200_000, 180_000 and 668_576 against
	## 500_000, 190_000 and 358_576) and is refused. No exchange with
	## change has a receiver: from above, each mercury's walk of b's
	## lighter class passes at its first particle, 500_000 q that carry
	## ash, and a holds none of that key; from below, the 500_000 q walk
	## a's mercury, 380_000 q in all, and fall short, and the plain
	## 190_000 q pass at a's first mercury, which carries ash, and b
	## holds none of that key. (The passages of the lighter class down
	## rise.) Plain mercury and the plain lighter key are held in both
	## cells: mercury passes from 1 to 5 and the lighter from 4 to 2.
	## t_max = min(180_000, FRAC_ONE - 358_576, 190_000, FRAC_ONE -
	## 668_576) = 180_000; a holds 380_000 q of mercury and b 358_576, so
	## by the share suite's exchange figure the quotient is (1_048_576 +
	## 380_000 - 358_576) / 2 = 535_000 and the amount before the pace
	## 180_000 q.
	##   - Over water: S12 halves it, 90_000 q (water paces); water has
	##     1_358_576 q in the pair to mercury's 738_576, so g = 5056 and
	##     the cap 80_896 q holds it. Worth 80_896 * 409_600 * (80_896 -
	##     1_070_000) = 33_135_001_600 * -989_104 =
	##     -32_773_962_622_566_400. The stage takes it, once:
	##     both keys are marked. Particle 1 ends with 99_104 q, 5 with
	##     439_472, 4 with 109_104 and 2 with 749_472.
	##   - Over sand (class 40_960, viscosity_q 0): S12 leaves the 180_000
	##     q whole; sand is the medium, so g = 8899 and the cap is
	##     1_048_576 * 8899 / 65_536 = 142_384 q. Worth 142_384 * 360_448 *
	##     (142_384 - 1_070_000) = 51_322_028_032 * -927_616 =
	##     -47_607_134_354_931_712. Neither liquid
	##     is paced by S12, and the keys are marked all the same: the
	##     pair takes one exchange share, where unmarked it would take
	##     the 37_616 q left in a second pass. Particle 1 ends with
	##     37_616 q, 5 with 500_960, 4 with 47_616 and 2 with 810_960.
	## No particle held a paced candidate, so the pair did not wait and
	## every credit is 0.
	## Break: cap before S12's pace or not at all, cap by POS_ONE * g /
	## FRAC_ONE, read the gain of the falling class alone, or mark the
	## keys only when S12 paces (the sand's pair would take two).
	var water := _capped([H.WATER, LIQUID])
	var sand := _capped([H.SAND, SEDIMENT])
	var cells: Array = [4, 4, 4, 7, 7, 7]
	var zeros: Array = [0, 0, 0, 0, 0, 0]
	var water_expected: Array = [
		80_896, [XSHARE, 1, 5, 4, 2, 80_896, 0, -32_773_962_622_566_400], XSHARE, [cells, ONE_XSHARE, 0, zeros],
		[200_000, 99_104, 749_472, 500_000, 109_104, 439_472],
	]
	var sand_expected: Array = [
		142_384, [XSHARE, 1, 5, 4, 2, 142_384, 0, -47_607_134_354_931_712], XSHARE, [cells, ONE_XSHARE, 0, zeros],
		[200_000, 37_616, 810_960, 500_000, 47_616, 500_960],
	]
	var ok := water == water_expected and sand == sand_expected
	var msg := "expected [the cap, the builder's exchange share [kind, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav], the first pass's kind, the run [cells, taken by kind, waits, credits], the amounts after] over water %s and over sand %s; got %s and %s" % [
		str(water_expected), str(sand_expected), str(water), str(sand)]
	return H.result("sink_exchange_share_cap", ok, msg)


static func _unpaced(s: LiquidState, horizontal: bool) -> Array:
	## A scene the pace leaves alone: [the first pass's kind, the holder
	## LiqSettleSink.holder_of names for it, the run [cells, taken by
	## kind, waits, credits]].
	var pair := _pair(s, horizontal)
	var best := LiqSettle.choose(pair, s, false)
	return [best.kind, LiqSettleSink.holder_of(pair, best), _ran(s, horizontal)]


static func _test_not_paced() -> Dictionary:
	## Where S18 does not act (design 6.9): horizontal pairs, moves,
	## shares within a class and anything that lowers compression are not
	## paced. Each is taken at once with every credit 0, names no holder,
	## and leaves every credit 0 and no pair waiting.
	##   - A horizontal pair: four mercury eighths (indices 0 to 3) beside
	##     four water eighths (4 to 7), both cells half full. The swap of
	##     a mercury for a water leaves the fills and descends, by the
	##     change suite's figure -2 * m * 204_800 * (4 * m - m) =
	##     -1_228_800 * m * m, under the mercury's own move into b (-6 *
	##     221_184 + 8 * 16_384 = -1_196_032, times m * m); the pair has
	##     no LiqSettleSink and takes it at once. (What the pair takes
	##     after is its own; this swap is its first.)
	##   - A move: a vertical pair, a mercury eighth (0) and a water
	##     eighth (1) over six mercury eighths. Each fits below (S16); no
	##     swap descends (the water for a mercury of b rises). The
	##     mercury moves down, then the water: two moves.
	##   - A share within a class: mercury of 80_000 q (0) and a water
	##     eighth (1) over mercury of 968_726 q (2). No whole candidate
	##     fits (b has room for 79_850 q). The mercury's share: S13's
	##     interval ends at 79_850, the room; its gravity point is
	##     (221_184 * 319_700 + 2 * 16_384 * 131_072) / 884_736 = 84_779,
	##     past it; 79_850 is under the particle, so the share passes
	##     79_850 q and b is exactly full (design 6.10's film, with a
	##     second class above).
	##   - What lowers compression: mercury of a quarter of a cell (0) and
	##     seven water eighths (1 to 7), a an eighth over, above a water
	##     eighth (8) and water of 786_431 q (9), b one quantum under
	##     seven eighths. The swap of the mercury for b's eighth carries
	##     a net eighth down and relieves a as the move of a water eighth
	##     does, dcomp = -m * m either way, and descends further: it
	##     stands, with a credit of 0, since a candidate that lowers
	##     compression is not paced. No candidate of the pair leaves
	##     compression and descends (the mercury meets no equal amount
	##     and no group that sums to it), so nothing is asked of the
	##     pace: no wait, and the mercury's credit is 0 after.
	##   - What leaves the potential as it is: a candidate valued (0, 0)
	##     cannot stand and is not paced, so it asks nothing and its
	##     upper particle gains nothing. Two mercury eighths (0, 1) and
	##     six water eighths over nine mercury eighths and one water
	##     eighth (17), b two eighths over. The swap of a mercury of a
	##     for b's water leaves the fills, and by the change suite's
	##     figure its dgrav is -2 * m * 204_800 * (8 * m + 2 * m - 9 * m -
	##     m) = 0; the one-for-one tries are the same transfers. No other
	##     candidate leaves compression and descends, so after the first
	##     pass is valued the pair has not waited (the pass takes b's
	##     water up, a relief: dcomp = m * m - 3 * m * m = -2 * m * m =
	##     -34_359_738_368).
	## Break: pace a horizontal pair, a move or a share, or ask the pace
	## of a candidate whose dcomp is under 0 or whose dgrav is 0.
	var level := _stand(true, [_liquid(H.MERCURY, _eighths(4))], [_liquid(H.WATER, _eighths(4))])
	var level_pair := _pair(level, true)
	var level_first := LiqSettle.choose(level_pair, level, false)
	var level_tally := LiqSettleTally.new()
	LiqSettle.run_pair(level, _a(level), _b(level, true), true, 0, level_tally)
	var beside: Array = [
		level_pair.sink == null, level_first.kind, LiqSettleSink.holder_of(level_pair, level_first), level_tally.taken[SWAP] > 0, level_tally.waits,
		_credits(level),
	]
	var beside_expected: Array = [true, SWAP, -1, true, 0, [0, 0, 0, 0, 0, 0, 0, 0]]
	var moved := _unpaced(_stand(false, [_liquid(H.MERCURY, [EIGHTH]), _liquid(H.WATER, [EIGHTH])], [_liquid(H.MERCURY, _eighths(6))]), false)
	var moved_expected: Array = [MOVE_AB, -1, [[7, 7, 7, 7, 7, 7, 7, 7], [0, 2, 0, 0, 0, 0, 0, 0], 0, [0, 0, 0, 0, 0, 0, 0, 0]]]
	var film := _stand(false, [_liquid(H.MERCURY, [80_000]), _liquid(H.WATER, [EIGHTH])], [_liquid(H.MERCURY, [968_726])])
	var shared: Array = [_unpaced(film, false), _amounts(film)]
	var shared_expected: Array = [[SHARE, -1, [[4, 4, 7], ONE_SHARE, 0, [0, 0, 0]]], [150, EIGHTH, FRAC_ONE]]
	var crowded := _stand(false, [_liquid(H.MERCURY, [2 * EIGHTH]), _liquid(H.WATER, _eighths(7))], [_liquid(H.WATER, [EIGHTH, 786_431])])
	var crowded_first := LiqSettle.choose(_pair(crowded, false), crowded, false)
	var relief: Array = [crowded_first.dcomp, crowded_first.dgrav < 0, _unpaced(crowded, false)]
	var relief_expected: Array = [
		-17_179_869_184, true,
		[SWAP, -1, [[7, 4, 4, 4, 4, 4, 4, 4, 4, 7], ONE_SWAP, 0, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]]],
	]
	var idle := _stand(false, [_liquid(H.MERCURY, _eighths(2)), _liquid(H.WATER, _eighths(6))], [_liquid(H.MERCURY, _eighths(9)), _liquid(H.WATER, [EIGHTH])])
	var idle_pair := _pair(idle, false)
	var idle_worth := LiqSettlePotential.transfer_pair(idle_pair.rho, idle_pair.sums_a, idle_pair.sums_b, 0, EIGHTH, 1, -EIGHTH, idle_pair.hh_a)
	var idle_first := LiqSettle.choose(idle_pair, idle, false)
	var level_worth: Array = [idle_worth, idle_first.kind, idle_first.i, idle_first.dcomp, idle_pair.sink.waited]
	var level_worth_expected: Array = [0, LiqSettleChoice.MOVE_BA, 17, -34_359_738_368, false]
	var ok := (beside == beside_expected and moved == moved_expected and shared == shared_expected and relief == relief_expected
		and level_worth == level_worth_expected)
	var msg := "expected, with every credit 0, a horizontal pair [no pace, the first pass's kind, its holder, a swap taken, waits, the credits] %s, two moves down [the first pass's kind, its holder, the run [cells, taken by kind, waits, credits]] %s, a share within a class [that, the amounts] %s, a swap that lowers compression [its dcomp, its dgrav under 0, that] %s and a swap worth nothing [its dgrav, the first pass's kind, particle and dcomp, the pair waited] %s; got %s, %s, %s, %s, %s" % [
		str(beside_expected), str(moved_expected), str(shared_expected), str(relief_expected), str(level_worth_expected), str(beside), str(moved),
		str(shared), str(relief), str(level_worth)]
	return H.result("sink_not_paced", ok, msg)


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
	var first: Array = [_cells(s) == before, Array(tally.taken), tally.waits, s.particle(0, W_SINK_CREDIT), s.changed[s.flag]]
	_form(s)
	LiqSettle.run(s, 0, tally)
	var second: Array = [_cells(s) == before, Array(tally.taken), tally.waits, s.particle(0, W_SINK_CREDIT), s.changed[s.flag]]
	var bare := _stand(false, tracer[0], tracer[1])
	LiqSettle.run(bare)
	_form(bare)
	LiqSettle.run(bare)
	var rested := _stand(false, [_liquid(H.WATER, _eighths(8))], [_liquid(H.MERCURY, [EIGHTH]), _liquid(H.WATER, _eighths(7))], [[8, W_SINK_CREDIT, -3904]])
	var words := rested.particles.duplicate()
	var rest_tally := LiqSettleTally.new()
	LiqSettle.run(rested, 0, rest_tally)
	var floor_row: Array = [rested.particles == words, rested.changed[rested.flag], Array(rest_tally.taken), rest_tally.waits, rested.particle(8, W_SINK_CREDIT)]
	var got: Array = [first, second, bare.particles == s.particles, floor_row]
	var expected: Array = [[true, NONE_TAKEN, 1, G_WATER, 1], [true, NONE_TAKEN, 2, 2 * G_WATER, 1], true, [true, 0, NONE_TAKEN, 0, -3904]]
	var ok := got == expected
	var msg := "expected [after one run of the stage [the cells kept, taken by kind, waits, the tracer's credit, the changed flag], after a second, the same words with no tally, with the tracer in the floor row [every word kept, the changed flag, taken by kind, waits, its credit]] %s; got %s" % [
		str(expected), str(got)]
	return H.result("sink_waiting_pool_is_awake", ok, msg)


static func _applied(s: LiquidState) -> Array:
	## The first pass of the vertical fixture's pair, its choice applied
	## by LiqSettle.apply and the pair not ended: [the kind, the credits
	## after it]. What a way of applying does to word 14, without the
	## pair's end.
	var pair := _pair(s, false)
	var best := LiqSettle.choose(pair, s, false)
	if best.kind != NONE:
		LiqSettle.apply(pair, s, best)
	return [best.kind, _credits(s)]


static func _test_shares_leave_credits() -> Dictionary:
	## The credit where an amount is shared (design 6.9: "a share, an
	## exchange share and the remainder of an exchange with change leave
	## the credits of giver and receiver as they are"): a share moves no
	## particle and no credit; only S18's own store and reset at a paced
	## pair's end write word 14.
	## In horizontal pairs, where the pace does not act, a whole run of
	## the pair, every particle laid with a credit of its own:
	##   - a share: water of 600_000 q beside 400_000 q (design 6.10's
	##     worked change) passes 50_000 q;
	##   - an exchange share: mercury of 600_000 q and sand of 448_576 q
	##     beside 400_000 q and 648_576 q (the share suite's interface)
	##     passes 100_000 q each way;
	##   - an exchange with change: two mercury particles of 300_000 q
	##     and water of 448_576 q beside eight water eighths (the change
	##     suite's interface): particle 5 passes 37_856 q to particle 3,
	##     and the three particles that cross carry their credits with
	##     them.
	## Every credit is as laid.
	## In vertical pairs of two classes, the first pass applied and the
	## pair not ended (_applied), so that what is read is the applying
	## and not the pair's end:
	##   - the film's share (sink_not_paced): giver 0 and receiver 2
	##     keep 1234 and -777;
	##   - the capped exchange share (sink_exchange_share_cap, over
	##     water): the four particles keep theirs;
	##   - the exchange with change from below (sink_holders): the giver,
	##     which is the holder, still holds the 65_536 laid (paying is
	##     the pair's, at the taking) and the receiver its 444.
	## And the film's pair run whole: at its end the two upper particles,
	## no holders, are stored 0 by S18's reset, and the receiver, in the
	## lower cell, keeps -777.
	## Break: pass a part of the credit with the amount, zero a giver's
	## credit when it gives, or reset in the applying.
	var one: Array = [1111, -2222]
	var share := _stand(true, [_liquid(H.WATER, [600_000])], [_liquid(H.WATER, [400_000])], _credits_at(0, one))
	var four: Array = [101, -202, 303, -404]
	var xshare := _stand(true, [_liquid(H.MERCURY, [600_000]), _sand([448_576])], [_liquid(H.MERCURY, [400_000]), _sand([648_576])], _credits_at(0, four))
	var eleven: Array = [11, -12, 13, -14, 15, -16, 17, -18, 19, -20, 21]
	var change := _stand(true, [_liquid(H.MERCURY, [300_000, 300_000]), _liquid(H.WATER, [448_576])], [_liquid(H.WATER, _eighths(8))], _credits_at(0, eleven))
	var beside: Array = [_ran(share, true), _amounts(share), _ran(xshare, true), _amounts(xshare), _ran(change, true), _amounts(change)]
	var beside_expected: Array = [
		[[5, 6], ONE_SHARE, 0, one], [550_000, 450_000], [[5, 5, 6, 6], ONE_XSHARE, 0, four], [500_000, 548_576, 500_000, 548_576],
		[[6, 5, 5, 5, 5, 6, 6, 6, 6, 6, 6], ONE_CHANGE, 0, eleven],
		[300_000, 300_000, 448_576, 168_928, EIGHTH, 93_216, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH],
	]
	var film_rows: Array = [[_liquid(H.MERCURY, [80_000]), _liquid(H.WATER, [EIGHTH])], [_liquid(H.MERCURY, [968_726])]]
	var film_words := _credits_at(0, [1234, 99, -777])
	var cap_rows := _cap_rows([H.WATER, LIQUID])
	var cap_words: Array = [[0, W_SOLUTE_A, H.ASH], [3, W_SOLUTE_A, H.ASH]] + _credits_at(0, [1, 22, 333, 4444, -55, -666])
	var below_rows := _change_below_rows()
	var below_words: Array = [[2, W_SOLUTE_A, H.ASH]] + _credits_at(0, [POS_ONE, POS_ONE, 7, 333, 444])
	var above: Array = [
		_applied(_stand(false, film_rows[0], film_rows[1], film_words)), _applied(_stand(false, cap_rows[0], cap_rows[1], cap_words)),
		_applied(_stand(false, below_rows[0], below_rows[1], below_words)), _ran(_stand(false, film_rows[0], film_rows[1], film_words), false),
	]
	var above_expected: Array = [
		[SHARE, [1234, 99, -777]], [XSHARE, [1, 22, 333, 4444, -55, -666]], [CHANGE, [POS_ONE, POS_ONE, 7, 333, 444]],
		[[4, 4, 7], ONE_SHARE, 0, [0, 0, -777]],
	]
	var ok := beside == beside_expected and above == above_expected
	var msg := "expected, in horizontal pairs, [the run [cells, taken by kind, waits, credits], the amounts] of a share, of an exchange share and of an exchange with change %s, and in vertical pairs [the first pass's kind, the credits after its applying] of a share, of an exchange share and of an exchange with change, and the share's pair run whole %s; got %s, %s" % [
		str(beside_expected), str(above_expected), str(beside), str(above)]
	return H.result("sink_shares_leave_credits", ok, msg)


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
	##   - A credit as accrued is under 2 * POS_ONE = 131_072 in
	##     magnitude: at most 65_536 + 10_922 = 76_458 (a stored credit
	##     and one gain) and above -65_536. accrued_fits: 76_458, 131_071
	##     and -131_071 fit, 131_072 and -131_072 do not.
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
		[
			LiqSettleSink.accrued_fits(POS_ONE + LiquidConstants.SINK_Q), LiqSettleSink.accrued_fits(2 * POS_ONE - 1),
			LiqSettleSink.accrued_fits(1 - 2 * POS_ONE), LiqSettleSink.accrued_fits(2 * POS_ONE), LiqSettleSink.accrued_fits(-2 * POS_ONE),
		],
	]
	var row: Array = [true, true, true, false, false]
	var fits_expected: Array = [row, row, row, row]
	var edges: Array = [
		edge_contrast, edge_rate, edge_cap, LiqSettleSink.gain(1_048_575, 2, 0), LiqSettleSink.gain(1_048_575, 2, 2_147_483_647),
	]
	var edges_expected: Array = [11_452_514_306, 1_717_877_692, 11_452_547_072, 10_921, 1]
	var asserting: Array = [
		_lines("static func gain(", "\\bassert\\(contrast_fits\\(contrast\\)"), _lines("static func gain(", "\\bassert\\(rate_fits\\(product\\)"),
		_lines("func share_cap(", "\\bassert\\(cap_fits\\(product\\)"), _lines("func due(", "\\bassert\\(accrued_fits\\(accrued\\)"),
		_lines("func pay(", "\\bassert\\(accrued_fits\\(credit\\)"),
		_lines("static func gain(", "\\bassert\\(LiqSettlePotential\\.class_fits\\(rho_h\\) and LiqSettlePotential\\.class_fits\\(rho_l\\) and rho_h > rho_l\\b"),
		_lines("static func gain(", "\\bassert\\(LiquidMath\\.fits_i32\\(viscosity_q\\) and viscosity_q >= 0\\b"),
	]
	var asserting_expected: Array = [1, 1, 1, 1, 1, 1, 1]
	var ok := fits == fits_expected and edges == edges_expected and asserting == asserting_expected
	var msg := "expected contrast_fits, rate_fits and cap_fits of [0, the edge's product, the bound less 1, the bound, -1] and accrued_fits of [76_458, 131_071, -131_071, 131_072, -131_072] %s, [the three edges' products, gain(1_048_575, 2, 0), gain(1_048_575, 2, 2^31 - 1)] %s, and one line each asserting [the contrast's product, the rate's, the cap's, the accrued credit in due, in pay, the two classes, the viscosity's word] %s; got %s, %s, %s" % [
		str(fits_expected), str(edges_expected), str(asserting_expected), str(fits), str(edges), str(asserting)]
	return H.result("sink_range_products", ok, msg)


static func _test_asserting_lines() -> Dictionary:
	## The pace's asserts that no run of a right stage can trip, and the
	## lines that hold the builders and the stage to S18, each read where
	## it stands (a failed assert cannot be caught; the manner of
	## settle_asserting_lines). In LiqSettleSink: _init asserts a vertical
	## pair of more than one class; due that the holder is a live
	## particle of the upper cell; pay that the holder held a paced
	## candidate and is due; gain_of two classes of the pair; holder_of
	## that a candidate from below with nothing crossing back is an
	## exchange with change. In LiqSettlePair: the pace is made in one
	## line, for a vertical pair of more than one class. In
	## LiqSettleWhole: the swaps, a try and an exchange with change each
	## ask the one line of the pace, _waits, with their holder (the
	## swap's particle of a; the single particle a to b or the walk's
	## first b to a); _waits asks due only of a candidate that leaves
	## compression and descends, and only while the best so far leaves
	## compression as it is (ruling R186); the upper particle is valued
	## on its own by the pair's pace (pair.sink != null), and the
	## predicate of the plan's Task 5, upper_alone, is gone (one predicate
	## for "a vertical pair of more than one class"). In LiqSettleShare:
	## the exchange share's amount is capped in one line and
	## take_exchange marks both keys in a paced pair. In
	## LiqSettle.run_pair: the holder is read
	## before the candidate is applied and pays, the pace is finished at
	## the pair's end and a pair that waited is counted. Break: drop any
	## of them, pay after the crossings (the group is then read on a pair
	## that has moved), or state the predicate twice.
	var whole_text := FileAccess.get_file_as_string(WHOLE_SOURCE)
	var run_text := L.body_of(FileAccess.get_file_as_string(STAGE_SOURCE), "static func run_pair(")
	var got: Array = [
		_lines("func _init(", "\\bassert\\(not pair\\.horizontal and pair\\.rho\\.size\\(\\) > 1\\b"),
		_lines("func due(", "\\bassert\\(_s\\.cell_of_particle\\(holder\\) == _cell and _s\\.particle\\(holder, LiquidConstants\\.W_AMOUNT\\) > 0\\b"),
		_lines("func pay(", "\\bassert\\(_accrued\\.has\\(holder\\)"), _lines("func pay(", "\\bassert\\(credit >= POS_ONE\\b"),
		_lines("func gain_of(", "\\bassert\\(k1 != k2 and k1 >= 0 and k2 >= 0 and k1 < _rho\\.size\\(\\) and k2 < _rho\\.size\\(\\)"),
		_lines("static func holder_of(", "\\bassert\\(best\\.kind == LiqSettleChoice\\.CHANGE\\b"),
		_lines("func _init(", "\\bsink = LiqSettleSink\\.new\\(self, s\\)", PAIR_SOURCE),
		_lines("func _init(", "\\bif not horizontal and rho\\.size\\(\\) > 1:", PAIR_SOURCE),
		_lines("static func swaps(", "\\bif _waits\\(pair, best, dcomp, dgrav, i, k_i, k_j\\):", WHOLE_SOURCE),
		_lines("static func _try(", "\\bif _waits\\(pair, best, dcomp, dgrav, holder, pair\\.class_at\\(i\\), kc\\):", WHOLE_SOURCE),
		_lines("static func _change(", "\\bif _waits\\(pair, best, 0, dgrav, holder, pair\\.class_at\\(i\\), kc\\):", WHOLE_SOURCE),
		_lines("static func _exchanges_from(", "\\bvar holder := i if side == 0 else walked\\[0\\]", WHOLE_SOURCE),
		_lines("static func _waits(",
			"\\breturn pair\\.sink != null and best\\.dcomp == 0 and dcomp == 0 and dgrav < 0 and not pair\\.sink\\.due\\(holder, k1, k2\\)", WHOLE_SOURCE),
		whole_text.find("upper_alone") < 0,
		_lines("static func exchange_shares(", "\\bt = maxi\\(1, mini\\(t, pair\\.sink\\.share_cap\\(k_1, k_2\\)\\)\\)", SHARE_SOURCE),
		_lines("static func take_exchange(", "\\bif paces\\(viscosity\\) or pair\\.sink != null:", SHARE_SOURCE),
		_lines("static func run_pair(", "\\bvar holder := LiqSettleSink\\.holder_of\\(pair, best\\)", STAGE_SOURCE),
		_lines("static func run_pair(", "\\bpair\\.sink\\.pay\\(holder\\)", STAGE_SOURCE),
		_lines("static func run_pair(", "\\bpair\\.sink\\.finish\\(\\)", STAGE_SOURCE),
		_lines("static func run_pair(", "\\btally\\.waits \\+= 1", STAGE_SOURCE),
		run_text.find("LiqSettleSink.holder_of(pair, best)") >= 0 and run_text.find("LiqSettleSink.holder_of(pair, best)") < run_text.find("apply(pair, s, best)"),
	]
	var expected: Array = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, true, 1, 1, 1, 1, 1, 1, true]
	var ok := got == expected
	var msg := "expected one line each for [the pace's pair, due's holder, pay's holder, pay's due credit, gain_of's classes, holder_of's exchange with change, the pair's making of the pace, its one predicate, the swaps' asking, a try's, an exchange with change's, the holder of an exchange, _waits' law], no upper_alone in LiqSettleWhole, one line each for [the exchange share's cap, take_exchange's mark, run_pair's holder, its paying, its finishing, its count of waits] and the holder read before the applying %s; got %s" % [
		str(expected), str(got)]
	return H.result("sink_asserting_lines", ok, msg)
