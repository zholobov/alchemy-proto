class_name TestLiquidSettleShare
extends RefCounted
## Unit tests for the shares of the settle stage, stage 14b (settling
## design 2026-11-23, 6.6's S10 to S14, 6.10's worked figures and 7.3's
## N6; plan Task 6): LiqSettleShare's builder and pace, the stage's
## taking of a share and the paced mark. Each law stands on a pair of a
## few particles laid by hand with every figure derived in its comment
## (exact T1); the fixture is LiquidTestHelpers' (settle_pair, lay,
## settle_fields): a walled state whose only open cells are the pair's, a
## = width + 1 and b beside or below it, on a floor. The stage is called
## here and by no substep.
##
## How a scene is read. _shares is the builder alone, over the pair as
## the state stands, with the guard as the stage reads it: [kind, giver,
## receiver, amount, dcomp, dgrav, the shares valued]. _chosen is a
## pass's whole choice (LiqSettle.choose): [kind, i, giver, receiver,
## amount, dcomp, dgrav]. _ran is one run of the pair with a tally:
## [the cells, the amounts, [moves, swaps and exchanges, shares], the
## pairs capped].
##
## The figures the suite leans on. In a pair of one class, with F_a and
## F_b the two fills and no cell over a cell before or after, the slopes
## are D_a = rho * (2 * hh + 2 * F_a) and D_b = rho * 2 * F_b, so S13's
## gravity point is t_g = (hh + F_a - F_b) / 2 (hh = FRAC_ONE for the
## upper cell of a vertical pair, 0 in a horizontal one), and a transfer
## of t from a to b changes grav2 by -t * (D_a - rho * t) + t * (D_b +
## rho * t) = 2 * rho * t * (F_b - F_a - hh + t)             (the figure)
## which is least at t_g and 0 again at twice it. Water's class is
## 16_384, mercury's 221_184; water's viscosity_q is 314_572, twice
## SHARE_PACE_Q = 157_286, so water shares half its optimum, and
## mercury's is 157_286, so mercury shares the whole.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const SOURCE := "res://src/liquids/twin/settle_share.gd"
const STAGE_SOURCE := "res://src/liquids/twin/stage_settle.gd"
const PAIR_SOURCE := "res://src/liquids/twin/settle_pair.gd"
const FRAC_ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
## An eighth of a cell, the spawned particle's amount, 131_072.
const EIGHTH := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const FLUID := LiquidConstants.TYPE_FLUID
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SOLUTE_AMT_A := LiquidConstants.W_SOLUTE_AMT_A
const W_SOLUTE_B := LiquidConstants.W_SOLUTE_B
const W_SOLUTE_AMT_B := LiquidConstants.W_SOLUTE_AMT_B
const W_CARRY_X := LiquidConstants.W_CARRY_X
const W_CARRY_Y := LiquidConstants.W_CARRY_Y
const W_SINK_CREDIT := LiquidConstants.W_SINK_CREDIT
const NONE := LiqSettleChoice.NONE
const MOVE_AB := LiqSettleChoice.MOVE_AB
const MOVE_BA := LiqSettleChoice.MOVE_BA
const SWAP := LiqSettleChoice.SWAP
const EXCHANGE := LiqSettleChoice.EXCHANGE
const SHARE := LiqSettleChoice.SHARE
## S5's quiet speed, 16_384: a pair with a particle at it is loud.
const QUIET := LiquidConstants.QUIET_SPEED_Q
## The largest positive signed word.
const WORD_MAX := 2_147_483_647
## The builder's row when no share stands and none was valued.
const NO_SHARE: Array = [NONE, -1, -1, 0, 0, 0, 0]
## A pass's row when no candidate stands.
const NO_CHOICE: Array = [NONE, -1, -1, -1, 0, 0, 0]
## The words a share leaves as they are in giver and receiver: every
## word but the amount, the energy and the two solute amounts.
const KEPT: Array[int] = [
	LiquidConstants.W_POS_X, LiquidConstants.W_POS_Y, W_VEL_X, W_VEL_Y, LiquidConstants.W_SUBSTANCE, LiquidConstants.W_KIND, W_SOLUTE_A,
	W_SOLUTE_B, W_CARRY_X, W_CARRY_Y, W_SINK_CREDIT, LiquidConstants.W_RESERVED_1,
]


static func run_tests() -> Array:
	return [
		_test_worked_change(),
		_test_film_tops_up(),
		_test_remainder_rule_edge(),
		_test_ceiling(),
		_test_dead_band_edge(),
		_test_pace_fractions(),
		_test_vertical_and_horizontal(),
		_test_books_hold(),
		_test_dead_particle_is_no_receiver(),
		_test_two_keys_one_class(),
		_test_amounts_at_the_ends(),
		_test_range_words(),
		_test_two_classes_sums(),
		_test_loud_and_closed_take_only_relief(),
		_test_out_particles_absent(),
		_test_whole_amount_ties_and_classes_stand(),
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


static func _form(s: LiquidState) -> void:
	## This substep's stage 3 fields over the particles as they lie, the
	## lists among them, and both changed flags cleared, so that a flag
	## read after a run is the run's.
	L.settle_fields(s)
	s.changed.fill(0)


static func _lay_rows(s: LiquidState, horizontal: bool, rows_a: Array, rows_b: Array, words: Array) -> void:
	## Lays rows of [substance, kind, amounts] in the fixture's cell a and
	## then in its cell b, the particle indices in the order laid, and
	## stores each of words, [particle, word, value].
	var sides: Array = [rows_a, rows_b]
	for side in range(2):
		var cell := _a(s) if side == 0 else _b(s, horizontal)
		var rows: Array = sides[side]
		for row: Array in rows:
			var sub: int = row[0]
			var kind: int = row[1]
			var amounts: Array[int] = []
			amounts.assign(row[2])
			L.lay(s, cell, sub, kind, amounts)
	for row: Array in words:
		var i: int = row[0]
		var word: int = row[1]
		var value: int = row[2]
		s.set_particle(i, word, value)


static func _stand(horizontal: bool, rows_a: Array, rows_b: Array, words: Array = []) -> LiquidState:
	## The fixture laid from rows (_lay_rows), the fields formed and the
	## changed flags cleared.
	var s := L.settle_pair(horizontal)
	_lay_rows(s, horizontal, rows_a, rows_b, words)
	_form(s)
	return s


static func _liquid(sub: int, amounts: Array[int]) -> Array:
	## One row of _stand: liquid particles of sub with the given amounts.
	return [sub, LIQUID, amounts]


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


static func _words(s: LiquidState, i: int, words: Array[int]) -> Array:
	## The given words of particle i.
	var got: Array = []
	for word in words:
		got.append(s.particle(i, word))
	return got


static func _fills(s: LiquidState, horizontal: bool) -> Array:
	## The sum of the particles' amounts in the fixture's cell a and in
	## its cell b, as the state stands.
	var fills: Array = [0, 0]
	for i in range(s.live):
		var cell := s.cell_of_particle(i)
		if cell == _a(s):
			fills[0] += s.particle(i, W_AMOUNT)
		elif cell == _b(s, horizontal):
			fills[1] += s.particle(i, W_AMOUNT)
	return fills


static func _optimum(s: LiquidState, horizontal: bool, k: int = 0) -> int:
	## S13's optimum of class k over the fixture's pair as the state
	## stands, with gravity formed.
	var pair := _pair(s, horizontal)
	return LiqSettlePotential.optimum(pair.rho, pair.sums_a, pair.sums_b, k, pair.fill_a, pair.fill_b, pair.w_a, pair.w_b, pair.hh_a, true)


static func _moves(s: LiquidState, horizontal: bool) -> Array:
	## The best whole move over the fixture's pair as the state stands:
	## [kind, i, dcomp, dgrav, the moves valued].
	var pair := _pair(s, horizontal)
	var best := LiqSettleChoice.new()
	LiqSettleWhole.moves(pair, best, LiqSettle.gravity_open(pair), false)
	return [best.kind, best.i, best.dcomp, best.dgrav, best.valued]


static func _built(pair: LiqSettlePair, s: LiquidState) -> Array:
	## The shares' builder alone over the pair as it stands, with the guard
	## as the stage reads it: [kind, giver, receiver, amount, dcomp, dgrav,
	## the shares valued].
	var best := LiqSettleChoice.new()
	LiqSettleShare.shares(pair, s, best, LiqSettle.gravity_open(pair))
	return [best.kind, best.giver, best.receiver, best.amount, best.dcomp, best.dgrav, best.valued]


static func _shares(s: LiquidState, horizontal: bool) -> Array:
	## _built over a fresh pair of the fixture as the state stands.
	return _built(_pair(s, horizontal), s)


static func _chosen(best: LiqSettleChoice) -> Array:
	## A pass's choice: [kind, i, giver, receiver, amount, dcomp, dgrav].
	return [best.kind, best.i, best.giver, best.receiver, best.amount, best.dcomp, best.dgrav]


static func _pass(pair: LiqSettlePair, s: LiquidState) -> Array:
	## One pass of the pair as the stage makes it: the choice, applied
	## when one stands. Returns [the choice (_chosen), the candidates the
	## pass valued].
	var best := LiqSettle.choose(pair, s, false)
	var row: Array = [_chosen(best), best.valued]
	if best.kind != NONE:
		LiqSettle.apply(pair, s, best)
	return row


static func _ran(s: LiquidState, horizontal: bool) -> Array:
	## Runs the fixture's pair once with a tally: [the cells, the amounts,
	## [the moves taken (both ways), the swaps and exchanges, the shares],
	## the pairs capped].
	var tally := LiqSettleTally.new()
	LiqSettle.run_pair(s, _a(s), _b(s, horizontal), horizontal, 0, tally)
	var taken: Array = [tally.taken[MOVE_AB] + tally.taken[MOVE_BA], tally.taken[SWAP] + tally.taken[EXCHANGE], tally.taken[SHARE]]
	return [_cells(s), _amounts(s), taken, tally.pairs_capped]


static func _registry_props() -> CellProps:
	## The registry's substances as the autoload builds them (the list of
	## SUBSTANCE_PATHS loaded in order behind the empty id).
	var registry := load("res://src/substance/substance_registry.gd")
	var defs: Array = [null]
	for path: String in registry.SUBSTANCE_PATHS:
		defs.append(load(path) as SubstanceDef)
	return CellProps.from_substances(defs)


static func _registry_pair(p: CellProps) -> LiquidState:
	## The horizontal fixture's shape (4x3, walled, a = 5 beside b = 6 on a
	## floor) over the registry's table. No particle.
	var s := LiquidState.new(4, 3, p.size())
	s.set_substance_table(p)
	for y in range(s.height):
		for x in range(s.width):
			if x == 0 or y == 0 or x == s.width - 1 or y == s.height - 1:
				s.obstacle[y * s.width + x] = 1
	return s


static func _heavy_pair() -> LiquidState:
	## The horizontal fixture's shape (4x3, walled, a = 5 beside b = 6 on a
	## floor) over the fixture's table and a tenth substance, Heavy (id 9),
	## a liquid near the top of a carried density: authored at 63_999_999
	## ppm, density_q floor(63_999_999 * 2^20 / 10^6) = floor(67_108_862.9)
	## = 67_108_862, one under the table check's ceiling, so its class is
	## 67_108_862 >> 6 = 1_048_575 = 2^20 - 1, the top of N8's range; its
	## viscosity is mercury's, 150_000 ppm, 157_286: unpaced. No particle.
	var p := L.props()
	p.add_ppm("Heavy", SubstanceDef.Phase.LIQUID, 63_999_999, 33_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 150_000)
	var s := LiquidState.new(4, 3, p.size())
	s.set_substance_table(p)
	for y in range(s.height):
		for x in range(s.width):
			if x == 0 or y == 0 or x == s.width - 1 or y == s.height - 1:
				s.obstacle[y * s.width + x] = 1
	return s


static func _lines(head: String, pattern: String, source: String = SOURCE) -> int:
	## The number of code lines of the function `head` of the source (the
	## shares', unless another is named) that match the pattern, read with
	## the static guards' scanner (comments and messages left out).
	var text := FileAccess.get_file_as_string(source)
	return TestStaticGuards.findings(L.body_of(text, head), PackedStringArray([pattern]), head).size()


static func _worked(sub: int) -> Array:
	## The horizontal fixture with three particles of 200_000 q of sub in
	## a (indices 0 to 2) beside two in b (3, 4). Returns [the optimum, the
	## best move, the builder's share, then two passes of one pair, each
	## [the pass (_pass), the amounts after, the keys marked paced], then
	## the builder's share over a new pair and the next run of the pair
	## (_ran)].
	var three: Array[int] = [200_000, 200_000, 200_000]
	var two: Array[int] = [200_000, 200_000]
	var s := _stand(true, [_liquid(sub, three)], [_liquid(sub, two)])
	var got: Array = [_optimum(s, true), _moves(s, true), _shares(s, true)]
	var pair := _pair(s, true)
	for _k in range(2):
		got.append([_pass(pair, s), _amounts(s), pair.paced.size()])
	got.append(_shares(s, true))
	got.append(_ran(s, true))
	return got


static func _test_worked_change() -> Dictionary:
	## S10, S12 and S13 on design 6.10's worked change: a horizontal pair
	## on a floor, a holding three water particles of 200_000 q (indices 0
	## to 2), 600_000 q, beside b's two (3, 4), 400_000 q. No whole move
	## descends: a particle of m = 200_000 crossing a to b changes grav2 by
	## 2 * rho * m * (F_b - F_a + m) = 0, and b to a by 2 * rho * m * (F_a
	## - F_b + m) > 0 (two valued, a's three and b's two being one figure
	## each). The optimum: D_a = 16_384 * 1_200_000 = 19_660_800_000, D_b =
	## 16_384 * 800_000 = 13_107_200_000, t* = 6_553_600_000 / 65_536 =
	## 100_000, under a's least particle, 200_000, so the remainder rule
	## leaves it, within the limits (t_hi = min(200_000, FRAC_ONE -
	## 200_000) = 200_000) and over the dead band. Water's viscosity_q is
	## 314_572 = 2 * 157_286, so the share is half, 100_000 * 157_286 /
	## 314_572 = 50_000, valued by the header's figure at 2 * 16_384 *
	## 50_000 * (400_000 - 600_000 + 50_000) = -245_760_000_000_000 (the
	## whole optimum would be worth -327_680_000_000_000, the design's
	## figure); it passes from a's largest particle, the first of three
	## equal, index 0, to b's smallest, the first of two equal, index 3:
	## 150_000 and 250_000 q. The pass valued three candidates, two moves
	## and the share. The key is then marked paced, so the second pass of
	## the pair forms no share (four moves valued, of 150_000 and 200_000 q
	## from a and of 250_000 and 200_000 q from b; none descends: the least,
	## 150_000 q a to b, changes grav2 by 2 * rho * 150_000 * (450_000 -
	## 550_000 + 150_000) > 0), and the pair ends. Unmarked, the pass loop
	## would take the half again and again, to the whole optimum. The mark
	## lives for one pair in one phase: the next run of the pair shares
	## again, t* = (550_000 - 450_000) / 2 = 50_000, half of it 25_000,
	## worth 2 * 16_384 * 25_000 * (450_000 - 550_000 + 25_000) =
	## -61_440_000_000_000, from a's largest then, index 1 (200_000 q; index
	## 0 holds 150_000), to b's smallest then, index 4 (200_000 q; index 3
	## holds 250_000). The same amounts of the fixture's mercury
	## (viscosity_q 157_286 = SHARE_PACE_Q: unpaced) pass the whole 100_000
	## in one share, worth 2 * 221_184 * 100_000 * (400_000 - 600_000 +
	## 100_000) = -4_423_680_000_000_000, no key is marked, the second pass
	## finds the fills level (t* = 0) and the next run takes nothing.
	## Break: share the whole optimum whatever the viscosity, value the
	## share at the optimum and pass the paced amount, leave the key
	## unmarked (the second pass shares 25_000 more), keep the mark across
	## runs, or give from a's last particle or to b's last.
	var got: Array = [_worked(H.WATER), _worked(H.MERCURY)]
	var water_share: Array = [SHARE, -1, 0, 3, 50_000, 0, -245_760_000_000_000]
	var mercury_share: Array = [SHARE, -1, 0, 3, 100_000, 0, -4_423_680_000_000_000]
	var cells: Array = [5, 5, 5, 6, 6]
	var expected: Array = [
		[
			100_000, [NONE, -1, 0, 0, 2], [SHARE, 0, 3, 50_000, 0, -245_760_000_000_000, 1],
			[[water_share, 3], [150_000, 200_000, 200_000, 250_000, 200_000], 1],
			[[NO_CHOICE, 4], [150_000, 200_000, 200_000, 250_000, 200_000], 1],
			[SHARE, 1, 4, 25_000, 0, -61_440_000_000_000, 1],
			[cells, [150_000, 175_000, 200_000, 250_000, 225_000], [0, 0, 1], 0],
		],
		[
			100_000, [NONE, -1, 0, 0, 2], [SHARE, 0, 3, 100_000, 0, -4_423_680_000_000_000, 1],
			[[mercury_share, 3], [100_000, 200_000, 200_000, 300_000, 200_000], 0],
			[[NO_CHOICE, 4], [100_000, 200_000, 200_000, 300_000, 200_000], 0],
			NO_SHARE,
			[cells, [100_000, 200_000, 200_000, 300_000, 200_000], [0, 0, 0], 0],
		],
	]
	var ok := got == expected
	var msg := "expected, for three particles of 200_000 q beside two, of water and then of mercury, [the optimum, the best move [kind, i, dcomp, dgrav, valued], the builder's share [kind, giver, receiver, amount, dcomp, dgrav, valued], two passes of one pair, each [[the choice [kind, i, giver, receiver, amount, dcomp, dgrav], the pass's valuations], the amounts, the keys paced], the builder's share over a new pair, the next run [cells, amounts, [moves, swaps and exchanges, shares], capped]] %s; got %s" % [
		str(expected), str(got)]
	return H.result("share_worked_change", ok, msg)


static func _film(sub: int) -> Array:
	## The vertical fixture with a film particle of 80_000 q of sub in a
	## (index 0) over seven eighths (1 to 7) and a particle of 51_222 q (8)
	## in b. Returns [[b's type, in_flight of the film], the optimum, the
	## best move, the builder's share, the run, the fills after, then with
	## the fields formed again the builder's share, the run and the fills].
	var film: Array[int] = [80_000]
	var s := _stand(false, [_liquid(sub, film)], [_liquid(sub, _eighths(8, 51_222))])
	var got: Array = [
		[s.type[_b(s, false)], LiqSettlePair.in_flight(s, 0)], _optimum(s, false), _moves(s, false), _shares(s, false), _ran(s, false),
		_fills(s, false),
	]
	_form(s)
	got.append(_shares(s, false))
	got.append(_ran(s, false))
	got.append(_fills(s, false))
	return got


static func _test_film_tops_up() -> Dictionary:
	## Design 6.10, "a film tops its cell up to the quantum": a film
	## particle of 80_000 q of mercury (index 0) in the upper cell a over a
	## cell b at 968_726 q, seven eighths (917_504 q, indices 1 to 7) and a
	## particle of 51_222 q (8); b is FLUID, so the film is not in flight.
	## b has room for FRAC_ONE - 968_726 = 79_850 q, so the film's whole
	## move would leave b 150 q over, dcomp = 150 * 150 = 22_500, and is
	## refused; the moves up rise (three valued: the film, an eighth, the
	## 51_222 q). The share: A + B <= 0, so the interval is [A, -B] and its
	## top is 79_850; t_g = (FRAC_ONE + 80_000 - 968_726) / 2 = 79_925 (D_a
	## - D_b = rho * 319_700, over 4 * rho), so t* = 79_850, under the
	## film's 80_000 q: the share passes 79_850 q to the lower cell's
	## smallest particle, the 51_222 q, which then holds 131_072 q, an
	## eighth; dcomp = 0 and by the header's figure dgrav = 2 * 221_184 *
	## 79_850 * (968_726 - 80_000 - 1_048_576 + 79_850) = -2 * 221_184 *
	## 79_850 * 80_000 = -2_825_846_784_000_000. The lower cell holds
	## FRAC_ONE exactly and 150 q stay above as a film. Then nothing: the
	## interval's top is 0 (t* = 0), and the 150 q would put b over. For
	## water the first share is half, 79_850 * 157_286 / 314_572 = 39_925
	## q, worth 2 * 16_384 * 39_925 * (968_726 - 80_000 - 1_048_576 +
	## 39_925) = -2 * 16_384 * 39_925 * 119_925 = -156_893_368_320_000; a
	## keeps 40_075 q and b holds 1_008_651 q; the key is paced and the
	## 40_075 q do not fit, so the pair ends. The phases after bring the
	## rest: with the fields formed again, the top is FRAC_ONE - 1_008_651
	## = 39_925, t_g = (FRAC_ONE + 40_075 - 1_008_651) / 2 = 40_000, t* =
	## 39_925, under the film's 40_075 q, and half of it, floored, is
	## 19_962 q, worth 2 * 16_384 * 19_962 * (1_008_651 - 40_075 -
	## 1_048_576 + 19_962) = -2 * 16_384 * 19_962 * 60_038 =
	## -39_271_745_323_008. Break: hold the optimum to the gravity point
	## alone (79_925 q would put b 75 q over), pass to the lower cell's
	## largest or first particle, round the pace up (19_963), or let the
	## film's whole move stand.
	var got: Array = [_film(H.MERCURY), _film(H.WATER)]
	var column: Array = [4, 7, 7, 7, 7, 7, 7, 7, 7]
	var topped: Array = [150, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH]
	var first: Array = [40_075, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 91_147]
	var second: Array = [20_113, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 111_109]
	var expected: Array = [
		[
			[FLUID, false], 79_850, [NONE, -1, 0, 0, 3], [SHARE, 0, 8, 79_850, 0, -2_825_846_784_000_000, 1], [column, topped, [0, 0, 1], 0],
			[150, FRAC_ONE], NO_SHARE, [column, topped, [0, 0, 0], 0], [150, FRAC_ONE],
		],
		[
			[FLUID, false], 79_850, [NONE, -1, 0, 0, 3], [SHARE, 0, 8, 39_925, 0, -156_893_368_320_000, 1], [column, first, [0, 0, 1], 0],
			[40_075, 1_008_651], [SHARE, 0, 8, 19_962, 0, -39_271_745_323_008, 1], [column, second, [0, 0, 1], 0], [20_113, 1_028_613],
		],
	]
	var ok := got == expected
	var msg := "expected, for a film of 80_000 q over a cell at 968_726 q, of mercury and then of water, [[b's type, the film in flight], the optimum, the best move, the builder's share [kind, giver, receiver, amount, dcomp, dgrav, valued], the run [cells, amounts, [moves, swaps and exchanges, shares], capped], the fills, then with the fields formed again the builder's share, the run and the fills] %s; got %s" % [
		str(expected), str(got)]
	return H.result("share_film_tops_up", ok, msg)


static func _edge(rows_a: Array, rows_b: Array) -> Array:
	## A horizontal scene of _stand read and run: [the optimum, the
	## builder's share, the first pass's choice (_chosen), the run (_ran)].
	var s := _stand(true, rows_a, rows_b)
	var first := LiqSettle.choose(_pair(s, true), s, false)
	return [_optimum(s, true), _shares(s, true), _chosen(first), _ran(s, true)]


static func _test_remainder_rule_edge() -> Dictionary:
	## S10's remainder rule on both sides of its edge (design 6.6): a
	## share is for the remainder under one particle; when t* > 0 and t*
	## >= m_a, a's least taking-part particle of the key (or t* < 0 and -t*
	## >= m_b), there is no share, and the whole move is the candidate.
	## Mercury (unpaced) in a horizontal pair on a floor, a holding 300_000
	## q (index 0) and 100_000 q (1), so m_a = 100_000 and F_a = 400_000,
	## beside one particle in b (2); t* = (F_a - F_b) / 2.
	## One quantum under: b holds 200_002 q, t* = 199_998 / 2 = 99_999 <
	## m_a. The share passes 99_999 q from a's largest, index 0, to index
	## 2, worth 2 * 221_184 * 99_999 * (200_002 - 400_000 + 99_999) = -2 *
	## 221_184 * 99_999 * 99_999 = -4_423_591_526_842_368, and both cells
	## then hold 300_001 q. The whole move of the 100_000 q is a candidate
	## too, one quantum past the optimum: 2 * 221_184 * 100_000 * (200_002
	## - 400_000 + 100_000) = -4_423_591_526_400_000, more by 2 * rho =
	## 442_368, so the share is the pass's choice though the move is
	## valued first.
	## At the particle: b holds 200_000 q, t* = 100_000 = m_a: no share is
	## valued, and the 100_000 q crosses whole, 2 * 221_184 * 100_000 *
	## (200_000 - 400_000 + 100_000) = -4_423_680_000_000_000; then 300_000
	## q stand in each cell.
	## The other side reads m_b: a holding 200_002 q (index 0) beside b's
	## 300_000 q (1) and 100_000 q (2), t* = -99_999: the share passes
	## 99_999 q from index 1 to index 0, the same figure; with a at
	## 200_000 q, t* = -100_000 and particle 2 crosses whole.
	## Break: drop the rule (at the edge the share of 100_000 ties with the
	## move and the move stands, but a share is then valued), compare with
	## >, read the giver's amount or the cell's largest for the least, or
	## read m_a for both directions.
	var a_two: Array[int] = [300_000, 100_000]
	var under: Array[int] = [200_002]
	var at: Array[int] = [200_000]
	var got: Array = [
		_edge([_liquid(H.MERCURY, a_two)], [_liquid(H.MERCURY, under)]), _edge([_liquid(H.MERCURY, a_two)], [_liquid(H.MERCURY, at)]),
		_edge([_liquid(H.MERCURY, under)], [_liquid(H.MERCURY, a_two)]), _edge([_liquid(H.MERCURY, at)], [_liquid(H.MERCURY, a_two)]),
	]
	var expected: Array = [
		[
			99_999, [SHARE, 0, 2, 99_999, 0, -4_423_591_526_842_368, 1], [SHARE, -1, 0, 2, 99_999, 0, -4_423_591_526_842_368],
			[[5, 5, 6], [200_001, 100_000, 300_001], [0, 0, 1], 0],
		],
		[
			100_000, NO_SHARE, [MOVE_AB, 1, -1, -1, 0, 0, -4_423_680_000_000_000], [[5, 6, 6], [300_000, 100_000, 200_000], [1, 0, 0], 0],
		],
		[
			-99_999, [SHARE, 1, 0, 99_999, 0, -4_423_591_526_842_368, 1], [SHARE, -1, 1, 0, 99_999, 0, -4_423_591_526_842_368],
			[[5, 6, 6], [300_001, 200_001, 100_000], [0, 0, 1], 0],
		],
		[
			-100_000, NO_SHARE, [MOVE_BA, 2, -1, -1, 0, 0, -4_423_680_000_000_000], [[5, 6, 5], [200_000, 300_000, 100_000], [1, 0, 0], 0],
		],
	]
	var ok := got == expected
	var msg := "expected, for mercury of 300_000 and 100_000 q beside 200_002 q and beside 200_000 q, and then the same two scenes with the cells exchanged, each [the optimum, the builder's share [kind, giver, receiver, amount, dcomp, dgrav, valued], the first pass's choice [kind, i, giver, receiver, amount, dcomp, dgrav], the run [cells, amounts, [moves, swaps and exchanges, shares], capped]] %s; got %s" % [
		str(expected), str(got)]
	return H.result("share_remainder_rule_edge", ok, msg)


static func _test_ceiling() -> Dictionary:
	## S10's receivers and limits (design 6.6): the receiver is the cell's
	## smallest taking-part particle of the key under the ceiling, amount <
	## SHARE_CEIL_Q = FRAC_ONE, ties to the first; t_hi = min(amount[g_a],
	## FRAC_ONE - amount[r_b]), 0 when b has no receiver. Mercury in a
	## horizontal pair on a floor, p 0, a holding 900_000 q (index 0) and
	## 400_000 q (1): F_a = 1_300_000, A = 251_424 over a cell.
	## The limit by the receiver's room. b holds one particle of FRAC_ONE
	## - 3000 q (2), B = -3000. A + B > 0, so the optimum is the
	## compression point, t_c = 2 * (A - B) / 4 = 508_848 / 4 = 127_212
	## (within [-B, A]), under a's least particle. The receiver has room
	## for 3000 q: t_hi = min(900_000, 3000) = 3000, and the share is 3000
	## q from a's largest, index 0, which leaves b's particle at FRAC_ONE
	## exactly: dcomp = (248_424 - 251_424) * (248_424 + 251_424) = -3000 *
	## 499_848 = -1_499_544_000 (b gains no excess), dgrav = 2 * 221_184 *
	## 3000 * (1_045_576 - 1_300_000 + 3000) = -2 * 221_184 * 3000 * 251_424
	## = -333_665_796_096_000. Every whole move puts b far over (the 400_000
	## q: dcomp = -251_424^2 + 397_000^2 > 0), so the share is taken.
	## A receiver at the ceiling is none. b's one particle then holds
	## FRAC_ONE: it is no receiver, t_hi = 0, and though the optimum is 2 *
	## 248_424 / 4 = 124_212 q toward b the share is held to 0 and is
	## none; no move relieves; the pair ends with a 248_424 q over, under
	## its least particle (design 7.4's fixed point).
	## The smallest under the ceiling, ties to the first. b holds a
	## particle of FRAC_ONE (2) and two of 30_000 q (3, 4): B = 60_000, t_c
	## = 2 * (251_424 - 60_000) / 4 = 95_712. The first particle of b's
	## order is at the ceiling and is passed over; of the two of 30_000 q
	## the first, index 3, receives: t_hi = min(900_000, 1_018_576), so the
	## share is the whole 95_712 q, which leaves both cells 155_712 q over:
	## dcomp = -95_712 * (155_712 + 251_424) + 95_712 * (155_712 + 60_000)
	## = 95_712 * -191_424 = -18_321_573_888, dgrav = 2 * 221_184 * 95_712
	## * (1_108_576 - 1_300_000 + 95_712) = -2 * 221_184 * 95_712 * 95_712 =
	## -4_052_438_998_843_392. Break: limit by the giver alone (the receiver
	## would pass FRAC_ONE, which the store stops on R75's assert), test
	## the band before the limits (a share of 0 q would be valued where the
	## receiver stands at the ceiling), pass to the cell's first particle
	## or its last of equals, or measure the room from the cell's fill.
	var a_two: Array[int] = [900_000, 400_000]
	var near: Array[int] = [FRAC_ONE - 3000]
	var s := _stand(true, [_liquid(H.MERCURY, a_two)], [_liquid(H.MERCURY, near)])
	var limited: Array = [_optimum(s, true), _shares(s, true), _ran(s, true), _optimum(s, true), _shares(s, true), _moves(s, true)[0]]
	var limited_expected: Array = [
		127_212, [SHARE, 0, 2, 3000, -1_499_544_000, -333_665_796_096_000, 1], [[5, 5, 6], [897_000, 400_000, FRAC_ONE], [0, 0, 1], 0], 124_212,
		NO_SHARE, NONE,
	]
	var three: Array[int] = [FRAC_ONE, 30_000, 30_000]
	var t := _stand(true, [_liquid(H.MERCURY, a_two)], [_liquid(H.MERCURY, three)])
	var smallest: Array = [_optimum(t, true), _shares(t, true), _ran(t, true)]
	var smallest_expected: Array = [
		95_712, [SHARE, 0, 3, 95_712, -18_321_573_888, -4_052_438_998_843_392, 1],
		[[5, 5, 6, 6, 6], [804_288, 400_000, FRAC_ONE, 125_712, 30_000], [0, 0, 1], 0],
	]
	var ok := limited == limited_expected and smallest == smallest_expected
	var msg := "expected, for mercury of 900_000 and 400_000 q beside one particle 3000 q under FRAC_ONE, [the optimum, the builder's share [kind, giver, receiver, amount, dcomp, dgrav, valued], the run [cells, amounts, [moves, swaps and exchanges, shares], capped], then with the receiver at FRAC_ONE the optimum, the builder's share, the best move's kind] %s, and beside a particle of FRAC_ONE and two of 30_000 q [the optimum, the builder's share, the run] %s; got %s, %s" % [
		str(limited_expected), str(smallest_expected), str(limited), str(smallest)]
	return H.result("share_ceiling", ok, msg)


static func _banded(p: CellProps, sub: int, amount_a: int, amount_b: int) -> Array:
	## The registry's horizontal pair with one particle of sub in a (index
	## 0) and one in b (1). Returns [the builder's share, the amounts after
	## a run of the pair].
	var s := _registry_pair(p)
	L.lay(s, 5, sub, LIQUID, [amount_a])
	L.lay(s, 6, sub, LIQUID, [amount_b])
	_form(s)
	var built := _shares(s, true)
	LiqSettle.run_pair(s, 5, 6, true)
	return [built, _amounts(s)]


static func _test_dead_band_edge() -> Dictionary:
	## S11 (design 6.6; the call C1): |t| < SHARE_MIN_Q = 1024 is no share,
	## whatever the pace, so every liquid has the same rest states. On a
	## state with the registry's table (mercury's viscosity_q 157_286,
	## unpaced, its class 221_184; oil's 734_003, floor(700_000 * 2^20 /
	## 10^6), its class 838_860 >> 6 = 13_107), a horizontal pair on a
	## floor with one particle a cell, t* = (F_a - F_b) / 2. Fills 2047 q
	## apart, 202_047 beside 200_000: t* = 1023, under the band: no share,
	## in mercury and in oil alike. 2048 q apart: t* = 1024: mercury passes
	## 1024 q, worth 2 * 221_184 * 1024 * (200_000 - 202_048 + 1024) = -2 *
	## 221_184 * 1024 * 1024 = -463_856_467_968, and the cells stand level
	## at 201_024 q; oil passes its fraction of the optimum, 1024 * 157_286
	## / 734_003 = 161_060_864 / 734_003 = 219 (floored), worth 2 * 13_107
	## * 219 * (200_000 - 202_048 + 219) = -2 * 13_107 * 219 * 1829 =
	## -10_500_043_914: the band is on the optimum, before the pace. (Were
	## it on the paced amount, oil's 219 q would be none, and oil would
	## rest up to 9557 q off level, a paced 1024 q needing an optimum of
	## 4779, where mercury rests within 2047.) The other
	## way about, 200_000 beside 202_047: t* = -2047 / 2 = -1023 by
	## orientation, none (a floor would give -1024 and a share); beside
	## 202_048 mercury passes 1024 q from b to a. Break: test the band
	## after the pace, with <=, or on the optimum before the limits; or
	## floor a negative optimum.
	var p := _registry_props()
	var mercury := p.id_of("Mercury")
	var oil := p.id_of("Oil")
	var table: Array = [
		p.viscosity_q[mercury], p.viscosity_q[oil], LiqSettlePotential.class_of(p.density_q[mercury]), LiqSettlePotential.class_of(p.density_q[oil]),
		LiquidConstants.SHARE_MIN_Q,
	]
	var table_expected: Array = [157_286, 734_003, 221_184, 13_107, 1024]
	var got: Array = [
		_banded(p, mercury, 202_047, 200_000), _banded(p, oil, 202_047, 200_000), _banded(p, mercury, 202_048, 200_000),
		_banded(p, oil, 202_048, 200_000), _banded(p, mercury, 200_000, 202_047), _banded(p, mercury, 200_000, 202_048),
	]
	var expected: Array = [
		[NO_SHARE, [202_047, 200_000]], [NO_SHARE, [202_047, 200_000]], [[SHARE, 0, 1, 1024, 0, -463_856_467_968, 1], [201_024, 201_024]],
		[[SHARE, 0, 1, 219, 0, -10_500_043_914, 1], [201_829, 200_219]], [NO_SHARE, [200_000, 202_047]],
		[[SHARE, 1, 0, 1024, 0, -463_856_467_968, 1], [201_024, 201_024]],
	]
	var ok := table == table_expected and got == expected
	var msg := "expected the registry's [viscosity_q of mercury, of oil, class of mercury, of oil, SHARE_MIN_Q] %s and [the builder's share [kind, giver, receiver, amount, dcomp, dgrav, valued], the amounts after a run] for mercury and oil 2047 q apart, mercury and oil 2048 q apart, and mercury with b the fuller by 2047 and by 2048 q %s; got %s, %s" % [
		str(table_expected), str(expected), str(table), str(got)]
	return H.result("share_dead_band_edge", ok, msg)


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


static func _test_vertical_and_horizontal() -> Dictionary:
	## S10 in every pair, horizontal and vertical (design 6.6): the same
	## law, the upper cell's height entering through the optimum and the
	## value alone; and S14: a share moves no particle. Mercury, 200_000 q
	## in a (index 0), 900_000 q (1) and 100_000 q (2) in b.
	## Horizontal, on a floor. t* = (200_000 - 1_000_000) / 2 = -400_000,
	## past b's least particle, 100_000 q: no share, and that particle
	## crosses whole, 2 * 221_184 * 100_000 * (200_000 - 1_000_000 +
	## 100_000) = -30_965_760_000_000_000. Then 300_000 q stand beside
	## 900_000: t* = -300_000, under b's one particle of 900_000 q: the
	## share passes 300_000 q from index 1 to a's smallest, index 2
	## (100_000 q; index 0 holds 200_000), worth 2 * 221_184 * 300_000 *
	## (300_000 - 900_000 + 300_000) = -39_813_120_000_000_000 (b to a, the
	## header's figure with the cells exchanged). Both cells hold 600_000 q
	## and the third pass finds nothing.
	## Vertical, a over b. b holds 1_000_000 q and has room for 48_576 q;
	## the interval's top is 48_576 and t_g = (FRAC_ONE + 200_000 -
	## 1_000_000) / 2 = 124_288, so t* = 48_576, under a's 200_000 q: the
	## share passes 48_576 q down to b's smallest, index 2, worth 2 *
	## 221_184 * 48_576 * (1_000_000 - 200_000 - 1_048_576 + 48_576) = -2 *
	## 221_184 * 48_576 * 200_000 = -4_297_693_593_600_000; b is then
	## exactly full. Giver and receiver were laid moving at (100, -200)
	## and (-300, 400), under the quiet speed, with carries (3, -4) and
	## (-5, 6) and sink credits 300 and -500: every word of both but the
	## amount is as it was (S14; design 6.9: a share leaves both credits).
	## A share against gravity, by compression first. a holds 100_000 q
	## (index 0) over b's 600_000 q (1) and 500_000 q (2), 51_424 q over a
	## cell, p 0. The interval is [A, -B] with -B = -51_424, and t_g =
	## (FRAC_ONE + 100_000 - 1_100_000) / 2 = 24_288 is held to it: t* =
	## -51_424, the excess, under b's least particle: the share passes it
	## up from b's largest, index 1, to index 0: dcomp = (0 - 51_424) *
	## (0 + 51_424) = -2_644_427_776, and gravity rises, dgrav = 2 *
	## 221_184 * 51_424 * (FRAC_ONE + 100_000 - 1_100_000 + 51_424) = 2 *
	## 221_184 * 51_424 * 100_000 = 2_274_833_203_200_000. Each whole move
	## up relieves b as much (dcomp -2_644_427_776: b is not over after)
	## and lifts more, the least the 500_000 q, 2 * 221_184 * 500_000 *
	## (FRAC_ONE + 100_000 - 1_100_000 + 500_000) =
	## 121_336_233_984_000_000 (three moves valued); the share is strictly
	## under it and is the pass's choice. b is then exactly full. Break:
	## share in horizontal pairs alone, leave the height out of the
	## optimum (the vertical optimum would read -400_000, past b's least
	## particle: no share), move or seat a particle with its share, or
	## reset a credit.
	var one: Array[int] = [200_000]
	var two: Array[int] = [900_000, 100_000]
	var s := _stand(true, [_liquid(H.MERCURY, one)], [_liquid(H.MERCURY, two)])
	var pair := _pair(s, true)
	var level: Array = []
	for _k in range(3):
		level.append(_pass(pair, s)[0])
	level.append(_cells(s))
	level.append(_amounts(s))
	var level_expected: Array = [
		[MOVE_BA, 2, -1, -1, 0, 0, -30_965_760_000_000_000], [SHARE, -1, 1, 2, 300_000, 0, -39_813_120_000_000_000], NO_CHOICE, [5, 6, 5],
		[200_000, 600_000, 400_000],
	]
	var motion: Array = [
		[0, W_VEL_X, 100], [0, W_VEL_Y, -200], [0, W_CARRY_X, 3], [0, W_CARRY_Y, -4], [0, W_SINK_CREDIT, 300], [2, W_VEL_X, -300],
		[2, W_VEL_Y, 400], [2, W_CARRY_X, -5], [2, W_CARRY_Y, 6], [2, W_SINK_CREDIT, -500],
	]
	var t := _stand(false, [_liquid(H.MERCURY, one)], [_liquid(H.MERCURY, two)], motion)
	var before: Array = [_words(t, 0, KEPT), _words(t, 2, KEPT)]
	var down: Array = [_optimum(t, false), _shares(t, false), _ran(t, false), [_words(t, 0, KEPT), _words(t, 2, KEPT)] == before, _fills(t, false)]
	var down_expected: Array = [
		48_576, [SHARE, 0, 2, 48_576, 0, -4_297_693_593_600_000, 1], [[4, 7, 7], [151_424, 900_000, 148_576], [0, 0, 1], 0], true,
		[151_424, FRAC_ONE],
	]
	var film: Array[int] = [100_000]
	var crowd: Array[int] = [600_000, 500_000]
	var u := _stand(false, [_liquid(H.MERCURY, film)], [_liquid(H.MERCURY, crowd)])
	var up: Array = [_optimum(u, false), _moves(u, false), _shares(u, false), _ran(u, false), _fills(u, false)]
	var up_expected: Array = [
		-51_424, [MOVE_BA, 2, -2_644_427_776, 121_336_233_984_000_000, 3], [SHARE, 1, 0, 51_424, -2_644_427_776, 2_274_833_203_200_000, 1],
		[[4, 7, 7], [151_424, 548_576, 500_000], [0, 0, 1], 0], [151_424, FRAC_ONE],
	]
	var ok := level == level_expected and down == down_expected and up == up_expected
	var msg := "expected, for mercury of 200_000 q beside 900_000 and 100_000 q, three passes' choices [kind, i, giver, receiver, amount, dcomp, dgrav], the cells and the amounts %s; for the same over them [the optimum, the builder's share, the run, giver's and receiver's other words kept, the fills] %s; and for 100_000 q over 600_000 and 500_000 q [the optimum, the best move, the builder's share, the run, the fills] %s; got %s, %s, %s" % [
		str(level_expected), str(down_expected), str(up_expected), str(level), str(down), str(up)]
	return H.result("share_vertical_and_horizontal", ok, msg)


static func _test_books_hold() -> Dictionary:
	## S14 and the gate G3 (design 6.6; N6): a share carries E * d / A of
	## the giver's energy and of each of its two solute amounts, A its
	## amount before, floored, the remainder staying with the giver, so
	## the stage's books (LiqSettle.books: amount and energy by substance,
	## solute amounts by solute) are the same before and after. The worked
	## change's pair, each of the five water particles carrying ash in
	## solute slot a and sand in slot b (one key): the giver, index 0,
	## 200_000 q with energy 1001 and solute amounts 7 and 3; the receiver,
	## index 3, with energy 40 and solute amounts 2 and 0. One run of the
	## stage (LiqSettle.run: of the four phases the pair is phase 1's, x
	## odd) takes the one share of 50_000 q: 1001 * 50_000 / 200_000 =
	## 250.25, so 250 of the energy passes and 751 stays; 7 / 4 = 1.75, so
	## 1 of the ash passes and 6 stays; 3 / 4 = 0.75, so none of the sand
	## passes. The receiver holds energy 290 and solute amounts 3 and 0.
	## The books: water 1_000_000 q at [4] and its energy 1041 at [9 + 4],
	## sand 3 at [18 + 2], ash 9 at [18 + 3], before and after, and the
	## run's own comparison counts no difference. Break: round the energy
	## to the nearest (251 and 2 pass), leave a solute behind or pass it
	## whole, or take the proportion of the receiver's amount.
	var three: Array[int] = [200_000, 200_000, 200_000]
	var two: Array[int] = [200_000, 200_000]
	var extra: Array = [[0, W_ENERGY, 1001], [0, W_SOLUTE_AMT_A, 7], [0, W_SOLUTE_AMT_B, 3], [3, W_ENERGY, 40], [3, W_SOLUTE_AMT_A, 2]]
	for i in range(5):
		extra.append([i, W_SOLUTE_A, H.ASH])
		extra.append([i, W_SOLUTE_B, H.SAND])
	var s := _stand(true, [_liquid(H.WATER, three)], [_liquid(H.WATER, two)], extra)
	var before := LiqSettle.books(s)
	var tally := LiqSettleTally.new()
	LiqSettle.run(s, 0, tally)
	var after := LiqSettle.books(s)
	var shared: Array[int] = [W_AMOUNT, W_ENERGY, W_SOLUTE_AMT_A, W_SOLUTE_AMT_B]
	var got: Array = [
		after == before, tally.books_bad, tally.taken[SHARE], _words(s, 0, shared), _words(s, 3, shared), after[H.WATER], after[9 + H.WATER],
		after[18 + H.SAND], after[18 + H.ASH],
	]
	var expected: Array = [true, 0, 1, [150_000, 751, 6, 3], [250_000, 290, 3, 0], 1_000_000, 1041, 3, 9]
	var ok := got == expected
	var msg := "expected [the books kept, books_bad, the shares taken, the giver's [amount, energy, solute amounts a and b], the receiver's, the books' water amount, water energy, sand and ash held as solutes] %s; got %s" % [
		str(expected), str(got)]
	return H.result("share_books_hold", ok, msg)


static func _with_dead(amounts_a: Array[int], amounts_b: Array[int]) -> Array:
	## The horizontal fixture with mercury particles of the given amounts
	## in a and in b, an amount of 0 a dead particle. Returns [the
	## builder's share, the run, every word of the dead particles kept,
	## the changed flag].
	var s := _stand(true, [_liquid(H.MERCURY, amounts_a)], [_liquid(H.MERCURY, amounts_b)])
	var dead := PackedInt32Array()
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) == 0:
			dead.append(i)
	var before: Array = []
	for i in dead:
		before.append(s.particles.slice(i * LiquidConstants.PARTICLE_WORDS, (i + 1) * LiquidConstants.PARTICLE_WORDS))
	var built := _shares(s, true)
	var ran := _ran(s, true)
	var after: Array = []
	for i in dead:
		after.append(s.particles.slice(i * LiquidConstants.PARTICLE_WORDS, (i + 1) * LiquidConstants.PARTICLE_WORDS))
	return [built, ran, after == before, s.changed[s.flag]]


static func _test_dead_particle_is_no_receiver() -> Dictionary:
	## Plan Review Focus (design 6.3's S3): a dead particle, amount 0,
	## listed until the boundary's compaction, is absent to the stage: of
	## a share neither giver nor receiver, and never the "smallest"
	## particle of its cell or its least. Mercury in a horizontal pair on
	## a floor.
	## A dead particle first in the receiving cell: a holds 300_000 q
	## (index 0), b a dead particle (1) and 200_000 q (2). t* = 50_000;
	## the receiver is index 2, not the dead one, which a scan for the
	## smallest amount would name: 50_000 q pass, worth 2 * 221_184 *
	## 50_000 * (200_000 - 300_000 + 50_000) = -1_105_920_000_000_000, and
	## the cells stand level at 250_000 q.
	## A dead particle alone of its key in the receiving cell: a holds
	## 300_000 q, b one dead particle. The key is not held in b, so there
	## is no share (a stage that took the dead particle for a receiver
	## would pass 150_000 q into it and raise it from the dead), and the
	## lone particle's whole move changes grav2 by 0: nothing is taken, no
	## word of any particle changes and no flag is set.
	## A dead particle in the giving cell: a holds a dead particle (0) and
	## 300_000 q (1), b 200_000 q (2). The least amount of a is 300_000,
	## not 0 (with 0 the remainder rule would refuse every share), and the
	## giver is index 1: 50_000 q pass to index 2. Each dead particle
	## keeps every word. Break: read a cell's list for the receiver, the
	## giver or the least amount without the test of the amount.
	var got: Array = [
		_with_dead([300_000], [0, 200_000]), _with_dead([300_000], [0]), _with_dead([0, 300_000], [200_000]),
	]
	var expected: Array = [
		[[SHARE, 0, 2, 50_000, 0, -1_105_920_000_000_000, 1], [[5, 6, 6], [250_000, 0, 250_000], [0, 0, 1], 0], true, 1],
		[NO_SHARE, [[5, 6], [300_000, 0], [0, 0, 0], 0], true, 0],
		[[SHARE, 1, 2, 50_000, 0, -1_105_920_000_000_000, 1], [[5, 5, 6], [0, 250_000, 250_000], [0, 0, 1], 0], true, 1],
	]
	var ok := got == expected
	var msg := "expected [the builder's share [kind, giver, receiver, amount, dcomp, dgrav, valued], the run [cells, amounts, [moves, swaps and exchanges, shares], capped], the dead particles' words kept, the changed flag] with a dead particle first in the receiving cell, alone in it, and first in the giving cell %s; got %s" % [
		str(expected), str(got)]
	return H.result("share_dead_particle_is_no_receiver", ok, msg)


static func _two_keys(salted_first: bool) -> LiquidState:
	## The horizontal fixture with two keys of water: in a, plain water of
	## 150_000 q and water carrying ash of 250_000 q (the salted one index
	## 0 when salted_first, else index 1), and in b plain water of 200_000
	## q (2) and salted water of 100_000 q (3); the salted particles' ash
	## amounts are 1000 in a and 2000 in b.
	var salted_a := 0 if salted_first else 1
	var plain_a: Array = _liquid(H.WATER, [150_000])
	var salt_a: Array = _liquid(H.WATER, [250_000])
	var rows_a: Array = [salt_a, plain_a] if salted_first else [plain_a, salt_a]
	var solute: Array = [[salted_a, W_SOLUTE_A, H.ASH], [salted_a, W_SOLUTE_AMT_A, 1000], [3, W_SOLUTE_A, H.ASH], [3, W_SOLUTE_AMT_A, 2000]]
	return _stand(true, rows_a, [_liquid(H.WATER, [200_000]), _liquid(H.WATER, [100_000])], solute)


static func _test_two_keys_one_class() -> Dictionary:
	## Plan Review Focus (design 6.3's S3, 6.6's S10): two keys of one
	## class in a pair, plain water beside water that carries a solute,
	## share only within a key and never swap; the pair ends its passes.
	## A horizontal pair on a floor: a holds plain water of 150_000 q
	## (index 0) and salted water of 250_000 q (1), F_a = 400_000; b plain
	## water of 200_000 q (2) and salted water of 100_000 q (3), F_b =
	## 300_000. One class, so no swap and no exchange is valued. The
	## class's optimum is (400_000 - 300_000) / 2 = 50_000 for both keys,
	## under each key's least particle in a, and water shares half, 25_000
	## q, worth 2 * 16_384 * 25_000 * (300_000 - 400_000 + 25_000) =
	## -61_440_000_000_000 for either key. Giver and receiver are read
	## within the key: the plain key gives from index 0, though a's
	## largest particle is the salted one, and to index 2, though b's
	## smallest is the salted one; the salted key gives from 1 to 3. The
	## two candidates tie and the first stands, the key whose first
	## particle comes first in a's order: the plain key (four moves and
	## two shares valued: six). It is then paced. The second pass: t* =
	## (375_000 - 325_000) / 2 = 25_000, the salted key alone shares, half,
	## 12_500 q from 1 to 3, worth 2 * 16_384 * 12_500 * (325_000 - 375_000
	## + 12_500) = -15_360_000_000_000 (five valued), carrying 1000 *
	## 12_500 / 250_000 = 50 of the giver's ash: 950 and 2050. Both keys
	## are then paced; the third pass values the four moves, none of which
	## descends (the least, 125_000 q a to b: 337_500 - 362_500 + 125_000 >
	## 0), and ends the pair: two shares, no particle moved, not capped.
	## With the salted particle laid first in a (index 0, the plain one 1)
	## the tie goes to the salted key: 25_000 q from 0 to 3. Break: read
	## the giver or the receiver over the whole cell (the plain share
	## would pass from the salted particle, which the pair's applier stops
	## on its assert of one key), share once a class, order the keys by
	## their figure or by b's order, or swap two particles of one class.
	var s := _two_keys(false)
	var pair := _pair(s, true)
	var keys: Array = [pair.key_of(0) != pair.key_of(1), pair.key_of(0) == pair.key_of(2), pair.key_of(1) == pair.key_of(3), pair.rho.size()]
	var swaps := LiqSettleChoice.new()
	LiqSettleWhole.swaps(pair, swaps, LiqSettle.gravity_open(pair), true)
	var passes: Array = []
	for _k in range(3):
		passes.append(_pass(pair, s))
	var after: Array = [_amounts(s), s.particle(1, W_SOLUTE_AMT_A), s.particle(3, W_SOLUTE_AMT_A), pair.paced.size()]
	var ran := _ran(_two_keys(false), true)
	var other := _two_keys(true)
	var other_first: Array = _pass(_pair(other, true), other)[0]
	var got: Array = [keys, swaps.valued, passes, after, ran, other_first]
	var expected: Array = [
		[true, true, true, 1], 0,
		[
			[[SHARE, -1, 0, 2, 25_000, 0, -61_440_000_000_000], 6], [[SHARE, -1, 1, 3, 12_500, 0, -15_360_000_000_000], 5], [NO_CHOICE, 4],
		],
		[[125_000, 237_500, 225_000, 112_500], 950, 2050, 2], [[5, 5, 6, 6], [125_000, 237_500, 225_000, 112_500], [0, 0, 2], 0],
		[SHARE, -1, 0, 3, 25_000, 0, -61_440_000_000_000],
	]
	var ok := got == expected
	var msg := "expected [[the two keys of a differ, the plain key in both cells, the salted key in both cells, the classes], the swaps valued under PLAIN, three passes' [choice [kind, i, giver, receiver, amount, dcomp, dgrav], valuations], [the amounts, the salted particles' ash, the keys paced], the run [cells, amounts, [moves, swaps and exchanges, shares], capped], the first choice with the salted particle laid first] %s; got %s" % [
		str(expected), str(got)]
	return H.result("share_two_keys_one_class", ok, msg)


static func _ends(rows_a: Array, rows_b: Array, words: Array = []) -> Array:
	## A horizontal scene of _stand read and run: [the builder's share, the
	## run, the books kept, the changed flag].
	var s := _stand(true, rows_a, rows_b, words)
	var before := LiqSettle.books(s)
	var built := _shares(s, true)
	var ran := _ran(s, true)
	return [built, ran, LiqSettle.books(s) == before, s.changed[s.flag]]


static func _test_amounts_at_the_ends() -> Dictionary:
	## Design risk 14 (chemistry may leave a particle at any amount from 1
	## to FRAC_ONE): the share at the ends of an amount's range, with no
	## assert met and the books kept. Mercury, on the horizontal fixture
	## but for the fourth scene.
	## A receiver of 1 q: a holds 1 q (index 0) beside 600_000 q (1). t* =
	## (1 - 600_000) / 2 = -299_999 by orientation, under b's one particle:
	## 299_999 q pass to the particle of 1 q, worth -2 * 221_184 * 299_999
	## * 300_000 = -39_812_987_289_600_000 (2 * rho * x * (F_a - F_b + x)
	## with x = 299_999: 1 - 600_000 + 299_999 = -300_000), and 300_000
	## stand beside 300_001: t* = -1 / 2 = 0.
	## Givers of 1 q: a holds three particles of 1 q (0 to 2) beside one
	## (3). t* = (3 - 1) / 2 = 1, which reaches a's least particle: no
	## share, and one particle of 1 q crosses whole, 2 * 221_184 * 1 * (1 -
	## 3 + 1) = -442_368; two stand beside two.
	## A giver of 1 q in a loud pair, where the least amounts read FRAC_ONE
	## + 1: a holds 1 q of plain mercury (index 0) and a whole-cell
	## particle of mercury that carries ash (1), one quantum over a cell;
	## b plain mercury of 100_000 q (2), moving at the quiet speed. The
	## plain key's optimum is (1_048_577 - 100_000) / 2 = 474_288, held by
	## the giver to t_hi = 1, under the dead band: no share, though it
	## would relieve; the particle of 1 q crosses whole, dcomp = (0 - 1) *
	## (0 + 1) = -1 (its dgrav 2 * 221_184 * 1 * (100_000 - 1_048_577 + 1)
	## = -419_619_667_968).
	## A receiver at FRAC_ONE - 1: a film of 80_000 q (index 0) in the
	## upper cell over one particle of 1_048_575 q (1), which carries it
	## (not in flight). The top of the interval is 1, so t* = 1, the
	## receiver's room: under the band, no share; the film does not fit:
	## nothing is taken and no flag is set.
	## A particle of FRAC_ONE on each side: a holds a whole-cell particle
	## (index 0, energy 2^31 - 1 = 2_147_483_647) and 300_000 q (1), b a
	## whole-cell particle (2) and 100_000 q (3), p 0. Both cells are
	## over, by 300_000 and 100_000: t_c = 2 * 200_000 / 4 = 100_000. The
	## giver is a's largest, the whole-cell particle; b's whole-cell
	## particle is at the ceiling and the receiver is index 3: 100_000 q
	## pass, dcomp = -100_000 * (200_000 + 300_000) + 100_000 * (200_000 +
	## 100_000) = -20_000_000_000, dgrav = 2 * 221_184 * 100_000 *
	## (1_148_576 - 1_348_576 + 100_000) = -4_423_680_000_000_000, and with
	## them floor(2_147_483_647 * 100_000 / 1_048_576) = 204_799_999 of the
	## energy (214_748_364_700_000 / 1_048_576 = 204_799_999.9), 1_942_683_648
	## staying: N6's quotient with its word at the top (the scene's fields
	## are left 0, the lists alone built: on the floor no particle is in
	## flight, and stage 3's sums are not asked to hold that energy). Two
	## whole-cell
	## particles alone, one a cell: neither can receive, t_hi = t_lo = 0,
	## and no move stands: nothing is taken. Break: let the band pass a
	## share of 1 q, take a receiver with no room, form E * d in one word,
	## or hold the giver's amount under FRAC_ONE.
	var top := WORD_MAX
	var salted: Array = [[1, W_SOLUTE_A, H.ASH], [1, W_SOLUTE_AMT_A, 5], [2, W_VEL_X, QUIET]]
	var film := _stand(false, [_liquid(H.MERCURY, [80_000])], [_liquid(H.MERCURY, [FRAC_ONE - 1])])
	var film_row: Array = [LiqSettlePair.in_flight(film, 0), _optimum(film, false), _shares(film, false), _ran(film, false), film.changed[film.flag]]
	var full := L.settle_pair(true)
	_lay_rows(full, true, [_liquid(H.MERCURY, [FRAC_ONE, 300_000])], [_liquid(H.MERCURY, [FRAC_ONE, 100_000])], [[0, W_ENERGY, top]])
	LiqCellLists.run(full)
	var full_before := LiqSettle.books(full)
	var full_row: Array = [
		_shares(full, true), _ran(full, true), LiqSettle.books(full) == full_before, full.particle(0, W_ENERGY), full.particle(3, W_ENERGY),
	]
	var got: Array = [
		_ends([_liquid(H.MERCURY, [1])], [_liquid(H.MERCURY, [600_000])]),
		_ends([_liquid(H.MERCURY, [1, 1, 1])], [_liquid(H.MERCURY, [1])]),
		_ends([_liquid(H.MERCURY, [1]), _liquid(H.MERCURY, [FRAC_ONE])], [_liquid(H.MERCURY, [100_000])], salted),
		film_row, full_row,
		_ends([_liquid(H.MERCURY, [FRAC_ONE])], [_liquid(H.MERCURY, [FRAC_ONE])]),
	]
	var expected: Array = [
		[[SHARE, 1, 0, 299_999, 0, -39_812_987_289_600_000, 1], [[5, 6], [300_000, 300_001], [0, 0, 1], 0], true, 1],
		[NO_SHARE, [[6, 5, 5, 6], [1, 1, 1, 1], [1, 0, 0], 0], true, 1],
		[NO_SHARE, [[6, 5, 6], [1, FRAC_ONE, 100_000], [1, 0, 0], 0], true, 1],
		[false, 1, NO_SHARE, [[4, 7], [80_000, FRAC_ONE - 1], [0, 0, 0], 0], 0],
		[
			[SHARE, 0, 3, 100_000, -20_000_000_000, -4_423_680_000_000_000, 1],
			[[5, 5, 6, 6], [948_576, 300_000, FRAC_ONE, 200_000], [0, 0, 1], 0], true, 1_942_683_648, 204_799_999,
		],
		[NO_SHARE, [[5, 6], [FRAC_ONE, FRAC_ONE], [0, 0, 0], 0], true, 0],
	]
	var ok := got == expected
	var msg := "expected [the builder's share, the run [cells, amounts, [moves, swaps and exchanges, shares], capped], the books kept, the changed flag] for 1 q beside 600_000 q, three particles of 1 q beside one, and a loud pair with a giver of 1 q; [the film in flight, the optimum, the builder's share, the run, the flag] for a film over a particle of FRAC_ONE - 1; [the builder's share, the run, the books kept, the giver's energy, the receiver's] for a whole-cell particle and 300_000 q beside a whole-cell particle and 100_000 q; and the first row's form for two whole-cell particles alone %s; got %s" % [
		str(expected), str(got)]
	return H.result("share_amounts_at_the_ends", ok, msg)


static func _test_range_words() -> Dictionary:
	## The range row of N6 (design 7.3; exact T3): the share's words.
	## |t| * SHARE_PACE_Q is under 2^39 = 549_755_813_888 and is divided by
	## a positive word: a share is at most a particle, |t| <= 2^20
	## (LiqSettlePotential.net_fits, asserted before the product), and at
	## that edge the product is 1_048_576 * 157_286 = 164_926_324_736
	## (2^37.3). product_fits is the predicate, asserted where the product
	## is formed: 0, the edge's product and 2^39 - 1 fit, 2^39 and -1 do
	## not; net_fits takes 2^20 either way and not one more. At the edge:
	## paced_amount(2^20, 734_003) = 164_926_324_736 / 734_003 = 224_694
	## (734_003 * 224_694 = 164_926_070_082, 254_654 short), -224_694 for
	## -2^20, and with the divisor at the word's top, 2^31 - 1 =
	## 2_147_483_647, 76 (2_147_483_647 * 76 = 163_208_757_172, * 77 is
	## past the product).
	## E * d / A is a word by at most 2^20 over at most 2^20, the same for
	## each solute amount, formed through two words (LiqSettlePair.
	## pass_amount by LiquidMath.mul_div_u). At its top: a giver of
	## FRAC_ONE with energy and ash both 2^31 - 1 passes d = 2^20 - 1 to a
	## receiver of 1 q: (2^31 - 1) * (2^20 - 1) / 2^20 = 2_147_483_647 -
	## 2047.99 = 2_147_481_599 (floored), 2048 staying; the product, 2^51,
	## is past one word. The receiver's sums are stored as words and its
	## amount, FRAC_ONE exactly, in R75's range. Break: let product_fits
	## take 2^39, form the product without the assert of the particle, or
	## form E * d in a word that wraps.
	var edge := FRAC_ONE * LiquidConstants.SHARE_PACE_Q
	var fits: Array = [
		LiqSettleShare.product_fits(0), LiqSettleShare.product_fits(edge), LiqSettleShare.product_fits((1 << 39) - 1),
		LiqSettleShare.product_fits(1 << 39), LiqSettleShare.product_fits(-1), LiqSettlePotential.net_fits(FRAC_ONE),
		LiqSettlePotential.net_fits(FRAC_ONE + 1), LiqSettlePotential.net_fits(-FRAC_ONE), LiqSettlePotential.net_fits(-FRAC_ONE - 1),
	]
	var fits_expected: Array = [true, true, true, false, false, true, false, true, false]
	var paced: Array = [
		edge, LiqSettleShare.paced_amount(FRAC_ONE, 734_003), LiqSettleShare.paced_amount(-FRAC_ONE, 734_003),
		LiqSettleShare.paced_amount(FRAC_ONE, WORD_MAX),
	]
	var paced_expected: Array = [164_926_324_736, 224_694, -224_694, 76]
	var s := L.settle_pair(true)
	var words: Array = [[0, W_ENERGY, WORD_MAX], [0, W_SOLUTE_A, H.ASH], [0, W_SOLUTE_AMT_A, WORD_MAX], [1, W_SOLUTE_A, H.ASH]]
	_lay_rows(s, true, [_liquid(H.WATER, [FRAC_ONE])], [_liquid(H.WATER, [1])], words)
	LiqCellLists.run(s)
	var pair := _pair(s, true)
	pair.pass_amount(0, 1, FRAC_ONE - 1)
	var shared: Array[int] = [W_AMOUNT, W_ENERGY, W_SOLUTE_AMT_A]
	var passed: Array = [_words(s, 0, shared), _words(s, 1, shared)]
	var passed_expected: Array = [[1, 2048, 2048], [FRAC_ONE, 2_147_481_599, 2_147_481_599]]
	var asserting: Array = [
		_lines("static func paced_amount(", "\\bassert\\(LiqSettlePotential\\.net_fits\\(t\\)"),
		_lines("static func paced_amount(", "\\bassert\\(product_fits\\(product\\)"),
		_lines("static func paced_amount(", "\\bassert\\(LiquidMath\\.fits_i32\\(viscosity_q\\)"),
	]
	var asserting_expected: Array = [1, 1, 1]
	var ok := fits == fits_expected and paced == paced_expected and passed == passed_expected and asserting == asserting_expected
	var msg := "expected product_fits of [0, 2^20 * SHARE_PACE_Q, 2^39 - 1, 2^39, -1] and net_fits of [2^20, 2^20 + 1, -2^20, -2^20 - 1] = %s, [the edge's product, paced_amount(2^20, 734_003), (-2^20, 734_003), (2^20, 2^31 - 1)] = %s, the giver's and the receiver's [amount, energy, ash] after 2^20 - 1 of 2^20 passed with both words at 2^31 - 1 = %s, and one line each of paced_amount asserting [the particle, the product, the divisor's word] %s; got %s, %s, %s, %s" % [
		str(fits_expected), str(paced_expected), str(passed_expected), str(asserting_expected), str(fits), str(paced), str(passed), str(asserting)]
	return H.result("share_range_words", ok, msg)


static func _test_two_classes_sums() -> Dictionary:
	## A share in a pair of two classes, with the pair's sums followed per
	## class (the note carried from Task 3's review: pass_amount had run
	## on one class only), and S7's choice among the shares: the least and
	## not the first. A horizontal pair on a floor, a holding mercury of
	## 200_000 q (index 0) under water of 300_000 q (1), b mercury of
	## 200_000 q (2) under water of 100_000 q (3): rho = [221_184, 16_384],
	## sums_a = [200_000, 300_000], sums_b = [200_000, 100_000]. No cell is
	## over a cell and no move, swap or exchange descends.
	## The mercury's key comes first in a's order. Its slopes differ by
	## the water it lifts: D_a - D_b = 2 * rho_w * (300_000 - 100_000) =
	## 6_553_600_000, over 4 * rho_m = 884_736: t* = 7407 (7407.4), over
	## the band: the mercury would pass 7407 q toward the cell under less
	## water, worth t * (D_b - D_a + 2 * rho_m * t) = 7407 * (-6_553_600_000
	## + 3_276_619_776) = 7407 * -3_276_980_224 = -24_272_592_519_168. The
	## water's: D_a - D_b = rho_w * (2 * 500_000 - 2 * 300_000) = rho_w *
	## 400_000, t* = 100_000, half of it 50_000 q, worth 50_000 * 16_384 *
	## (-400_000 + 100_000) = -245_760_000_000_000, the less: it stands
	## though the mercury's was valued first (two shares valued). Applied,
	## the water passes from index 1 to index 3 and class 1's sums follow,
	## [200_000, 250_000] and [200_000, 150_000], class 0's standing; the
	## water's key is paced. The second pass: the mercury's slopes differ
	## by 2 * rho_w * (250_000 - 150_000) = 3_276_800_000, t* = 3703
	## (3703.7), worth 3703 * (-3_276_800_000 + 2 * 221_184 * 3703) = 3703
	## * -1_638_711_296 = -6_068_147_929_088: it passes from index 0 to
	## index 2 and class 0's sums follow, [196_297, 250_000] and [203_703,
	## 150_000], class 1's standing. The third pass finds nothing (the
	## mercury's slopes then differ by 622_592, under 4 * rho_m: t* = 0).
	## Break: carry a share in class 0's sum whatever its class, take the
	## first share under (0, 0), or form a key's optimum from another
	## class's slopes.
	var s := _stand(true, [_liquid(H.MERCURY, [200_000]), _liquid(H.WATER, [300_000])], [_liquid(H.MERCURY, [200_000]), _liquid(H.WATER, [100_000])])
	var pair := _pair(s, true)
	var read: Array = [
		Array(pair.rho), _optimum(s, true, 0), _optimum(s, true, 1),
		LiqSettlePotential.transfer(pair.rho, pair.sums_a, pair.sums_b, 0, 7407, pair.hh_a), _built(pair, s),
	]
	var read_expected: Array = [[221_184, 16_384], 7407, 100_000, -24_272_592_519_168, [SHARE, 1, 3, 50_000, 0, -245_760_000_000_000, 2]]
	var passes: Array = []
	for _k in range(3):
		passes.append([_pass(pair, s)[0], Array(pair.sums_a), Array(pair.sums_b), pair.fill_a, pair.fill_b, pair.paced.size()])
	var passes_expected: Array = [
		[[SHARE, -1, 1, 3, 50_000, 0, -245_760_000_000_000], [200_000, 250_000], [200_000, 150_000], 450_000, 350_000, 1],
		[[SHARE, -1, 0, 2, 3703, 0, -6_068_147_929_088], [196_297, 250_000], [203_703, 150_000], 446_297, 353_703, 1],
		[NO_CHOICE, [196_297, 250_000], [203_703, 150_000], 446_297, 353_703, 1],
	]
	var ok := read == read_expected and passes == passes_expected
	var msg := "expected [rho, the mercury's optimum, the water's, the worth of the mercury's share, the builder's share [kind, giver, receiver, amount, dcomp, dgrav, valued]] %s and three passes' [choice [kind, i, giver, receiver, amount, dcomp, dgrav], sums_a, sums_b, fill_a, fill_b, keys paced] %s; got %s, %s" % [
		str(read_expected), str(passes_expected), str(read), str(passes)]
	return H.result("share_two_classes_sums", ok, msg)


static func _sped(rows_a: Array, rows_b: Array, fast: int, speed: int) -> Array:
	## A horizontal scene of _stand with particle `fast` at vel_x = speed:
	## [the pair's loud, the builder's share, the run].
	var s := _stand(true, rows_a, rows_b, [[fast, W_VEL_X, speed]])
	return [_pair(s, true).loud, _shares(s, true), _ran(s, true)]


static func _test_loud_and_closed_take_only_relief() -> Dictionary:
	## S7 with S5, and N5 (design 6.3, 6.5, 6.6, 7.3; ruling R182): in a
	## loud pair a share is a candidate only when dcomp < 0, and both
	## least amounts of the remainder rule read FRAC_ONE + 1; a pass the
	## gravity guard closed runs as a loud pair whose gravity reads 0, the
	## optimum's t_g among it, and the builder gates it itself.
	## A loud pair refuses a share that only levels. The worked change's
	## pair (three water particles of 200_000 q beside two) with b's last
	## particle at vel_x = 16_384: the share of 50_000 q is valued (one)
	## and, leaving compression as it is, is no candidate: nothing is
	## taken. One quantum slower the pair is quiet and takes it.
	## A loud pair shares past a particle. Mercury, a holding 900_000 q
	## (index 0) and 200_000 q (1), 51_424 q over a cell, beside 100_000 q
	## (2) at the quiet speed, p 0. The interval is [51_424, 948_576] and
	## t_g = (1_100_000 - 100_000) / 2 = 500_000 = t*, past a's least
	## particle, 200_000 q; the pair being loud, the rule does not stop
	## it. t_hi = min(900_000, FRAC_ONE - 100_000): the share is 500_000 q
	## from index 0 to index 2, dcomp = (0 - 51_424) * (0 + 51_424) =
	## -2_644_427_776, dgrav = 2 * 221_184 * 500_000 * (100_000 - 1_100_000
	## + 500_000) = -110_592_000_000_000_000. Each whole move relieves as
	## much and descends less (the 200_000 q: 2 * 221_184 * 200_000 *
	## -800_000 = -70_778_880_000_000_000; the 900_000 q:
	## -39_813_120_000_000_000), so the share is taken, 600_000 q stand in
	## each cell, and nothing after it relieves. One quantum slower the
	## pair is quiet: the rule stops the share (none valued), the 200_000 q
	## crosses whole, and then t* = (900_000 - 300_000) / 2 = 300_000,
	## under a's one particle, passes from index 0 to b's smallest, index
	## 2: one move and one share.
	## A closed pass. Mercury crowded past the guard, a holding three
	## whole-cell particles (indices 0 to 2) and 300_000 q (3), 3_445_728
	## q; b two whole-cell particles (4, 5) and 100_000 q (6), 2_197_152
	## q; p 0. The guard: (221_184 + 1) * (1_048_576 + 3_445_728 +
	## 1_048_576) = 221_185 * 5_542_880 = 1_226_001_912_800, at least 2^40 =
	## 1_099_511_627_776: closed. With A = 2_397_152 and B = 1_148_576 the
	## excesses, the compression point is 2 * (A - B) / 4 = 624_288, and
	## t_g reads 0, held to that point: t* = 624_288, past a's 300_000 q,
	## which the closed pass, as a loud pair, does not stop. The giver is
	## a's first whole-cell particle and the receiver b's 100_000 q (t_hi
	## = min(1_048_576, 948_576)): 624_288 q pass, leaving both cells
	## 1_772_864 q over, dcomp = 624_288 * ((1_772_864 + 1_148_576) -
	## (1_772_864 + 2_397_152)) = 624_288 * -1_248_576 = -779_471_013_888,
	## and its dgrav reads 0: no gravity is formed. The best move is the
	## 300_000 q, 300_000 * ((2 * 1_148_576 + 300_000) - (2 * 2_397_152 -
	## 300_000)) = 300_000 * -1_897_152 = -569_145_600_000 (four valued; a
	## whole-cell particle: 1_048_576 * -400_000 = -419_430_400_000), so
	## the share is the pass's choice. The next pass is open (221_185 * (2
	## * 1_048_576 + 2_821_440) = 1_087_918_771_520 < 2^40), the fills are
	## equal and every transfer raises compression: one share, one pass
	## closed.
	## A closed pass forms no gravity point. With mercury a closed pair
	## holds more than two cells together and its interval is one point;
	## a liquid at the top of the table's densities closes the guard at
	## any fill. Heavy (class 2^20 - 1 = 1_048_575, unpaced; _heavy_pair;
	## the fields left 0, the lists alone built: on the floor no particle
	## is in flight), a holding 900_000 q (index 0) and 400_000 q (1),
	## 251_424 q over a cell, beside 700_000 q (2), 348_576 q under, p 0.
	## The guard: 1_048_575 * 900_000 >> 20 = 899_999, and 900_000 *
	## (1_048_576 + 1_300_000 + 900_000) = 2_923_718_400_000, past 2^40:
	## closed. A + B <= 0, so the interval is [251_424, 348_576], and t_g
	## reads 0, held to its lower end: t* = 251_424, the excess and no
	## more, which leaves a exactly full: dcomp = (0 - 251_424) * (0 +
	## 251_424) = -63_214_027_776, dgrav reading 0. Every particle of a is
	## larger than b's room, so the best move, the 400_000 q, leaves b
	## 51_424 q over, -63_214_027_776 + 51_424 * 51_424 = -60_569_600_000
	## (three valued), and the share stands: 251_424 q from index 0 to
	## index 2. The pair is closed still (951_424 * (2 * 1_048_576 +
	## 951_424) is past 2^40) and nothing then relieves: one share, two
	## passes closed. The same amounts of mercury are an open pair
	## ((221_184 * 900_000 >> 20) + 1 = 189_844, times 3_248_576, is
	## 616_722_662_144, under 2^40): t_g = (1_300_000 - 700_000) / 2 =
	## 300_000, within the interval and under a's least particle, so
	## 300_000 q pass, the same dcomp and dgrav = 2 * 221_184 * 300_000 *
	## (700_000 - 1_300_000 + 300_000) = -39_813_120_000_000_000: the
	## gravity point is the open pass's alone.
	## Break: take a share of dcomp 0 in a loud pair, keep the remainder
	## rule in one or in a closed pass, form t_g or a share's gravity in a
	## closed pass, or leave the closed pass's gate to the caller.
	var three: Array[int] = [200_000, 200_000, 200_000]
	var two: Array[int] = [200_000, 200_000]
	var level_a: Array = [_liquid(H.WATER, three)]
	var level_b: Array = [_liquid(H.WATER, two)]
	var still: Array = [200_000, 200_000, 200_000, 200_000, 200_000]
	var cells: Array = [5, 5, 5, 6, 6]
	var levels: Array = [_sped(level_a, level_b, 4, QUIET), _sped(level_a, level_b, 4, QUIET - 1)]
	var levels_expected: Array = [
		[true, [NONE, -1, -1, 0, 0, 0, 1], [cells, still, [0, 0, 0], 0]],
		[false, [SHARE, 0, 3, 50_000, 0, -245_760_000_000_000, 1], [cells, [150_000, 200_000, 200_000, 250_000, 200_000], [0, 0, 1], 0]],
	]
	var over_a: Array = [_liquid(H.MERCURY, [900_000, 200_000])]
	var over_b: Array = [_liquid(H.MERCURY, [100_000])]
	var past: Array = [_sped(over_a, over_b, 2, QUIET), _sped(over_a, over_b, 2, QUIET - 1)]
	var past_expected: Array = [
		[true, [SHARE, 0, 2, 500_000, -2_644_427_776, -110_592_000_000_000_000, 1], [[5, 5, 6], [400_000, 200_000, 600_000], [0, 0, 1], 0]],
		[false, NO_SHARE, [[5, 6, 6], [600_000, 200_000, 400_000], [1, 0, 1], 0]],
	]
	var crowd_a: Array = [_liquid(H.MERCURY, [FRAC_ONE, FRAC_ONE, FRAC_ONE, 300_000])]
	var crowd_b: Array = [_liquid(H.MERCURY, [FRAC_ONE, FRAC_ONE, 100_000])]
	var s := _stand(true, crowd_a, crowd_b)
	var pair := _pair(s, true)
	var tally := LiqSettleTally.new()
	var closed: Array = [LiqSettle.gravity_open(pair), _moves(s, true), _built(pair, s), _chosen(LiqSettle.choose(pair, s, false))]
	LiqSettle.run_pair(s, 5, 6, true, 0, tally)
	LiqCellLists.run(s)
	closed.append([_amounts(s), tally.taken[SHARE], tally.taken[MOVE_AB] + tally.taken[MOVE_BA], tally.passes_closed])
	closed.append(LiqSettle.gravity_open(_pair(s, true)))
	var closed_expected: Array = [
		false, [MOVE_AB, 3, -569_145_600_000, 0, 4], [SHARE, 0, 6, 624_288, -779_471_013_888, 0, 1],
		[SHARE, -1, 0, 6, 624_288, -779_471_013_888, 0], [[424_288, FRAC_ONE, FRAC_ONE, 300_000, FRAC_ONE, FRAC_ONE, 724_288], 1, 0, 1], true,
	]
	var gates: Array = [
		_lines("static func shares(", "\\bvar relief_only := pair\\.loud or not gravity\\b"),
		_lines("static func shares(", "\\bif relief_only and dcomp >= 0:"),
	]
	var gates_expected: Array = [1, 1]
	var h := _heavy_pair()
	var heavy := h.sub_cap - 1
	_lay_rows(h, true, [_liquid(heavy, [900_000, 400_000])], [_liquid(heavy, [700_000])], [])
	LiqCellLists.run(h)
	var heavy_pair := _pair(h, true)
	var heavy_tally := LiqSettleTally.new()
	var dense: Array = [Array(heavy_pair.rho), h.substance_viscosity[heavy], LiqSettle.gravity_open(heavy_pair), _moves(h, true), _built(heavy_pair, h)]
	LiqSettle.run_pair(h, 5, 6, true, 0, heavy_tally)
	dense.append([_amounts(h), heavy_tally.taken[SHARE], heavy_tally.taken[MOVE_AB] + heavy_tally.taken[MOVE_BA], heavy_tally.passes_closed])
	var m := _stand(true, [_liquid(H.MERCURY, [900_000, 400_000])], [_liquid(H.MERCURY, [700_000])])
	dense.append([LiqSettle.gravity_open(_pair(m, true)), _shares(m, true)])
	var dense_expected: Array = [
		[1_048_575], 157_286, false, [MOVE_AB, 1, -60_569_600_000, 0, 3], [SHARE, 0, 2, 251_424, -63_214_027_776, 0, 1],
		[[648_576, 400_000, 951_424], 1, 0, 2], [true, [SHARE, 0, 2, 300_000, -63_214_027_776, -39_813_120_000_000_000, 1]],
	]
	var ok := (levels == levels_expected and past == past_expected and closed == closed_expected and gates == gates_expected
		and dense == dense_expected)
	var msg := "expected [loud, the builder's share [kind, giver, receiver, amount, dcomp, dgrav, valued], the run [cells, amounts, [moves, swaps and exchanges, shares], capped]] for the worked change's pair at the quiet speed and one quantum slower %s, for mercury of 900_000 and 200_000 q beside 100_000 q at the quiet speed and one quantum slower %s, for the crowded pair [the guard open, the best move, the builder's share, the pass's choice, [the amounts after a run, the shares taken, the moves, the passes closed], the guard open after] %s, the builder's own gate in two lines %s, and for Heavy of 900_000 and 400_000 q beside 700_000 q [rho, its viscosity_q, the guard open, the best move, the builder's share, [the amounts after a run, the shares taken, the moves, the passes closed], the same amounts of mercury [the guard open, the builder's share]] %s; got %s, %s, %s, %s, %s" % [
		str(levels_expected), str(past_expected), str(closed_expected), str(gates_expected), str(dense_expected), str(levels), str(past), str(closed),
		str(gates), str(dense)]
	return H.result("share_loud_and_closed_take_only_relief", ok, msg)


static func _test_out_particles_absent() -> Dictionary:
	## S4 on the shares (design 6.3): an out particle is neither giver nor
	## receiver, though it stands in its cell's fill, its class sums and
	## its order. A horizontal pair on a floor, a holding a steam particle
	## of 300_000 q (index 0, gas beside liquid: out) and water of 200_000
	## q (1), b steam of 100_000 q (2) and water of 200_000 q (3): rho =
	## [16_384, 9]. The steam's key is held in both cells and is first in
	## a's order, and were it a candidate it would share: its slopes are 9
	## * (2 * 200_000 + 2 * 300_000) and 9 * (2 * 200_000 + 2 * 100_000), t*
	## = 9 * 400_000 / 36 = 100_000, under its one particle in a, and
	## steam's viscosity_q is 0, unpaced. No taking-part particle holds
	## the key, so no share of it is formed. The water's key: its slopes
	## differ by the steam it lifts, 2 * 9 * (300_000 - 100_000) =
	## 3_600_000, over 4 * 16_384: t* = 54, under the band. No share is
	## valued; the water's moves each way rise (1_310_000_000_000_000 and
	## 1_311_440_000_000_000: the water would lie under more or under less
	## steam at the same level); nothing is taken, no word changes and no
	## flag is set.
	## An out particle stands in its cell's order: it is its key's first
	## particle for the order of the keys (S10: "in the order of the key's
	## first particle in a"; a's order is over its live particles, S3),
	## though it gives nothing. A vertical pair of mercury, two keys of
	## one class. Stage 3 reads a holding plain mercury of 100_000 q
	## (index 0) over b's plain 200_000 q (1) and 200_000 q that carry ash
	## (2): both cells AIR and b with room, so particle 0 is in flight,
	## out. After stage 3 two particles of 700_000 q arrive in a, first
	## the salted (3), then the plain (4); by stage 3's fill of b, 400_000
	## q, neither fits, so both are carried and take part. a holds
	## 1_500_000 q, 451_424 q over a cell; b has room for 648_576 q. The
	## interval is [451_424, 648_576] and t_g = (1_048_576 + 1_500_000 -
	## 400_000) / 2 = 1_074_288, so t* = 648_576 for both keys, under
	## each key's least taking-part particle, 700_000 q (the flying 100_000
	## q is no least), and each key's share is the whole of it, 700_000 q
	## giving to 200_000 q: a exactly relieved, b exactly full, dcomp = (0
	## - 451_424) * (0 + 451_424) = -203_783_627_776, dgrav = 2 * 221_184 *
	## 648_576 * (400_000 - 1_500_000 - 1_048_576 + 648_576) = -2 * 221_184
	## * 648_576 * 1_500_000 = -430_363_901_952_000_000. The best move, a
	## particle of 700_000 q, leaves b 51_424 q over: -203_783_627_776 +
	## 2_644_427_776 = -201_139_200_000 (dgrav 2 * 221_184 * 700_000 *
	## -1_448_576 = -448_562_567_577_600_000; two moves valued, the flying
	## particle none). The two shares tie, and the first stands: the plain
	## key's, whose first particle in a's order is the flying particle 0,
	## though the salted key's taking-part particle, 3, comes before the
	## plain key's, 4. The stage passes 648_576 q from particle 4 to
	## particle 1; particle 0 keeps every word. Break: read a key's givers
	## and receivers over every live particle (100_000 q of steam would
	## pass), take the flying particle for its key's least, or order the
	## keys by their first taking-part particle (the salted key's share
	## would stand, 3 to 2).
	var s := _stand(true, [[H.STEAM, GAS, [300_000]], _liquid(H.WATER, [200_000])], [[H.STEAM, GAS, [100_000]], _liquid(H.WATER, [200_000])])
	var pair := _pair(s, true)
	var before := s.particles.duplicate()
	var got: Array = [
		Array(pair.rho), pair.takes_part(0), pair.takes_part(1), pair.key_of(0) == pair.key_of(2), _optimum(s, true, 1), _optimum(s, true, 0),
		s.substance_viscosity[H.STEAM], _shares(s, true), _moves(s, true), _ran(s, true), s.particles == before, s.changed[s.flag],
	]
	var expected: Array = [
		[16_384, 9], false, true, true, 100_000, 54, 0, NO_SHARE, [NONE, -1, 0, 0, 2],
		[[5, 5, 6, 6], [300_000, 200_000, 100_000, 200_000], [0, 0, 0], 0], true, 0,
	]
	var t := L.settle_pair(false)
	_lay_rows(t, false, [_liquid(H.MERCURY, [100_000])], [_liquid(H.MERCURY, [200_000]), _liquid(H.MERCURY, [200_000])],
		[[2, W_SOLUTE_A, H.ASH]])
	_form(t)
	_lay_rows(t, false, [_liquid(H.MERCURY, [700_000]), _liquid(H.MERCURY, [700_000])], [], [[3, W_SOLUTE_A, H.ASH]])
	LiqCellLists.run(t)
	t.changed.fill(0)
	var order_pair := _pair(t, false)
	var flying_before := t.particles.slice(0, LiquidConstants.PARTICLE_WORDS)
	var order: Array = [
		t.type[_a(t)] != FLUID and t.type[_b(t, false)] != FLUID, LiqSettlePair.in_flight(t, 0), order_pair.takes_part(0), order_pair.takes_part(3),
		order_pair.takes_part(4), order_pair.key_of(0) == order_pair.key_of(4), order_pair.key_of(3) == order_pair.key_of(2),
		order_pair.key_of(3) != order_pair.key_of(4), _optimum(t, false), _moves(t, false), _built(order_pair, t), _ran(t, false),
		t.particles.slice(0, LiquidConstants.PARTICLE_WORDS) == flying_before,
	]
	var order_expected: Array = [
		true, true, false, true, true, true, true, true, 648_576, [MOVE_AB, 3, -201_139_200_000, -448_562_567_577_600_000, 2],
		[SHARE, 4, 1, 648_576, -203_783_627_776, -430_363_901_952_000_000, 2],
		[[4, 7, 7, 4, 4], [100_000, 848_576, 200_000, 700_000, 51_424], [0, 0, 1], 0], true,
	]
	var ok := got == expected and order == order_expected
	var msg := "expected [rho, the steam takes part, the water takes part, the steam's key in both cells, the steam's optimum, the water's, steam's viscosity_q, the builder's share, the best move, the run, every word kept, the changed flag] %s, and for the two keys of mercury with a flying particle first in a [neither cell FLUID, particle 0 in flight, takes_part of 0, 3 and 4, the plain key in 0 and 4, the salted in 3 and 2, the two keys differ, the optimum, the best move, the builder's share [kind, giver, receiver, amount, dcomp, dgrav, valued], the run, the flying particle's words kept] %s; got %s, %s" % [
		str(expected), str(order_expected), str(got), str(order)]
	return H.result("share_out_particles_absent", ok, msg)


static func _standing(pair: LiqSettlePair) -> Array:
	## What the stage's readers of a pair's classes read of it: [rho,
	## sums_a, sums_b, fill_a, fill_b, members of a, of b, the guard open,
	## the upper particle valued alone, the classes all live].
	return [
		Array(pair.rho), Array(pair.sums_a), Array(pair.sums_b), pair.fill_a, pair.fill_b, Array(pair.members(0)), Array(pair.members(1)),
		LiqSettle.gravity_open(pair), LiqSettleWhole.upper_alone(pair), LiqSettlePair.classes_live(pair.sums_a, pair.sums_b),
	]


static func _test_whole_amount_ties_and_classes_stand() -> Dictionary:
	## S14's share of a whole amount, and the pair's classes as the pair
	## stands (design 6.6; ruling R183). A horizontal pair on a floor, a
	## holding mercury of 60_000 q (index 0) and eight steam eighths (1 to
	## 8: gas beside liquid, out, and a cell of fill), 60_000 q over a
	## cell; b mercury of 100_000 q (9) at the quiet speed: the pair is
	## loud, rho = [221_184, 9], p 0.
	## The share of the whole amount. The mercury's interval is [60_000,
	## 948_576] and its t_g is negative (D_a - D_b = 221_184 * (120_000 -
	## 200_000) + 2 * 9 * 1_048_576 = -17_675_845_632), so t* = 60_000,
	## the excess; the pair being loud, a's least particle does not stop
	## it, and t_hi = min(60_000, FRAC_ONE - 100_000) = 60_000: the builder
	## forms a share of the giver's whole amount, dcomp = (0 - 60_000) *
	## (0 + 60_000) = -3_600_000_000, dgrav = 60_000 * (17_675_845_632 + 2
	## * 221_184 * 60_000) = 60_000 * 44_217_925_632 =
	## 2_653_075_537_920_000 (the mercury leaves the bottom of a for the
	## top of b's). It is the whole move's transfer, valued alike, and the
	## move is S7's first: the pass's choice is the move of particle 0,
	## and the stage takes one move and no share. So no share of a pass
	## leaves a giver dead (design 6.6: "a share of a whole particle ties
	## with the whole move, which comes first").
	## The classes as the pair stands. Were that share applied (the
	## builder's own choice, handed to LiqSettle.apply), the giver is dead,
	## absent from a's order, and a holds no mercury: sums_a = [0,
	## 1_048_576], sums_b = [160_000, 0]. The class is a class of the pair
	## still, since a share's receiver is of the giver's key and so of its
	## class: no way of applying takes a class's last live particle out of
	## the pair (a crossing lands in the pair's other cell), so the
	## classes of the pair as it stands are those of its start, which the
	## pair asserts wherever it forms the sums (classes_live, in _hold).
	## The pair that stood through the share reads what a pair formed anew
	## on the state reads, as a device that re-forms the classes by scans
	## would: the same classes, sums, fills, orders, guard and the same
	## next pass (nothing: the mercury's move back would put a 160_000 q
	## over, dcomp = 160_000^2 = 25_600_000_000). classes_live is the
	## predicate: a class with a live amount in either cell is live; a
	## class with none in both is not. Break: let a share of the whole
	## amount win the tie (a giver would die in a pass), drop the dead
	## giver's class from one reader and not another, or drop the assert.
	var steam: Array = [H.STEAM, GAS, _eighths(8)]
	var rows_a: Array = [_liquid(H.MERCURY, [60_000]), steam]
	var rows_b: Array = [_liquid(H.MERCURY, [100_000])]
	var fast: Array = [[9, W_VEL_X, QUIET]]
	var s := _stand(true, rows_a, rows_b, fast)
	var pair := _pair(s, true)
	var read: Array = [
		Array(pair.rho), pair.loud, pair.takes_part(0), pair.takes_part(1), _optimum(s, true), _moves(s, true), _built(pair, s),
		_chosen(LiqSettle.choose(pair, s, false)), LiqSettle.choose(pair, s, false).valued,
	]
	var read_expected: Array = [
		[221_184, 9], true, true, false, 60_000, [MOVE_AB, 0, -3_600_000_000, 2_653_075_537_920_000, 2],
		[SHARE, 0, 9, 60_000, -3_600_000_000, 2_653_075_537_920_000, 1], [MOVE_AB, 0, -1, -1, 0, -3_600_000_000, 2_653_075_537_920_000], 3,
	]
	var ran := _ran(_stand(true, rows_a, rows_b, fast), true)
	var ran_expected: Array = [[6, 5, 5, 5, 5, 5, 5, 5, 5, 6], [60_000, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 100_000], [1, 0, 0], 0]
	var share := LiqSettleChoice.new()
	LiqSettleShare.shares(pair, s, share, LiqSettle.gravity_open(pair))
	if share.kind == SHARE:
		LiqSettle.apply(pair, s, share)
	var anew := _pair(s, true)
	var next := LiqSettle.choose(pair, s, false)
	var next_anew := LiqSettle.choose(anew, s, false)
	var stood: Array = [
		s.particle(0, W_AMOUNT), s.particle(9, W_AMOUNT), _standing(pair), _standing(pair) == _standing(anew), _chosen(next),
		_chosen(next) == _chosen(next_anew), next.valued == next_anew.valued,
	]
	var stood_expected: Array = [
		0, 160_000, [[221_184, 9], [0, FRAC_ONE], [160_000, 0], FRAC_ONE, 160_000, [1, 2, 3, 4, 5, 6, 7, 8], [9], true, false, true], true, NO_CHOICE,
		true, true,
	]
	var live: Array = [
		LiqSettlePair.classes_live(PackedInt64Array([0, 5]), PackedInt64Array([3, 0])),
		LiqSettlePair.classes_live(PackedInt64Array([0, 5]), PackedInt64Array([0, 2])),
		LiqSettlePair.classes_live(PackedInt64Array([4]), PackedInt64Array([0])), LiqSettlePair.classes_live(PackedInt64Array([0]), PackedInt64Array([0])),
		_lines("func _hold(", "\\bassert\\(classes_live\\(sums_a, sums_b\\)", PAIR_SOURCE),
	]
	var live_expected: Array = [true, false, true, false, 1]
	var ok := read == read_expected and ran == ran_expected and stood == stood_expected and live == live_expected
	var msg := "expected [rho, loud, the mercury takes part, the steam takes part, the optimum, the best move, the builder's share [kind, giver, receiver, amount, dcomp, dgrav, valued], the pass's choice [kind, i, giver, receiver, amount, dcomp, dgrav], its valuations] %s, the run [cells, amounts, [moves, swaps and exchanges, shares], capped] %s, with the builder's share applied [the giver's amount, the receiver's, the pair as it stands [rho, sums_a, sums_b, fill_a, fill_b, members of a, of b, the guard open, the upper particle alone, the classes live], the same as a pair formed anew, the next pass's choice, the same as the new pair's, the same valuations] %s, and classes_live of [0, 5] with [3, 0], of [0, 5] with [0, 2], of [4] with [0], of [0] with [0] and its one asserting line in _hold %s; got %s, %s, %s, %s" % [
		str(read_expected), str(ran_expected), str(stood_expected), str(live_expected), str(read), str(ran), str(stood), str(live)]
	return H.result("share_whole_amount_ties_and_classes_stand", ok, msg)


static func _test_asserting_lines() -> Dictionary:
	## The shares' asserts that no run of a right stage can trip, each
	## read where it stands (a failed assert cannot be caught; the manner
	## of the stage's asserting lines). In LiqSettleShare: dcomp under 2^62
	## where the two compression changes are summed (N2, _compression);
	## take's premises, that a share stands, that its giver and its
	## receiver stand in different cells and that its key is not paced
	## (the rest are the pair's own: pass_amount asserts that both take
	## part, one key, a live receiver and the amount's range, which
	## pair_out_particles_count and pair_pass_amount_proportion read). In
	## LiqSettle: apply takes the kinds this build offers, the moves to the
	## share, and hands a share to LiqSettleShare.take; choose asks the
	## shares after the exchanges, S7's order, handing them the guard it
	## read. Break: drop any of them, or ask the shares first.
	var choose_text := L.body_of(FileAccess.get_file_as_string(STAGE_SOURCE), "static func choose(")
	var got: Array = [
		_lines("static func _compression(", "\\bassert\\(LiqSettlePotential\\.fits_62\\(dcomp\\)"),
		_lines("static func take(", "\\bassert\\(best\\.kind == LiqSettleChoice\\.SHARE\\b"),
		_lines("static func take(", "\\bassert\\(pair\\.side_of\\(best\\.giver\\) != pair\\.side_of\\(best\\.receiver\\)"),
		_lines("static func take(", "\\bassert\\(not pair\\.paced\\.has\\(key\\)"),
		_lines("static func take(", "\\bpair\\.pass_amount\\(best\\.giver, best\\.receiver, best\\.amount\\)"),
		_lines("static func apply(", "\\bassert\\(kind >= LiqSettleChoice\\.MOVE_AB and kind <= LiqSettleChoice\\.SHARE\\b", STAGE_SOURCE),
		_lines("static func apply(", "\\bLiqSettleShare\\.take\\(pair, s, best\\)", STAGE_SOURCE),
		_lines("static func choose(", "\\bLiqSettleShare\\.shares\\(pair, s, best, gravity\\)", STAGE_SOURCE),
		choose_text.find("LiqSettleWhole.exchanges(") >= 0 and choose_text.find("LiqSettleWhole.exchanges(") < choose_text.find("LiqSettleShare.shares("),
	]
	var expected: Array = [1, 1, 1, 1, 1, 1, 1, 1, true]
	var ok := got == expected
	var msg := "expected one line each for [dcomp's bound in LiqSettleShare, take's kind, its two cells, its unpaced key, its one pass_amount, apply's kinds through the share, apply's handing of a share, choose's asking of the shares] and the shares asked after the exchanges %s; got %s" % [
		str(expected), str(got)]
	return H.result("share_asserting_lines", ok, msg)
