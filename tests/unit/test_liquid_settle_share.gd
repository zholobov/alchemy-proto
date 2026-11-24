class_name TestLiquidSettleShare
extends RefCounted
## Unit tests for the shares and the exchange shares of the settle
## stage, stage 14b (settling design 2026-11-23, 6.6's S10 to S14, 6.7's
## S15, 6.10's worked figures and 7.3's N6 and N7; plan Tasks 6 and 7):
## LiqSettleShare's builders and pace, LiqSettlePotential's g and h of an
## exchange share in both forms, the stage's taking of a share and of an
## exchange share, and the paced mark. Each law stands on a pair of a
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
## The exchange shares (6.7's S15, 6.10's closed form and 7.3's N7; plan
## Task 7) are held the same way. _xshares is their builder alone on a
## fresh choice: [kind, giver, receiver, giver_back, receiver_back,
## amount, dcomp, dgrav, the exchange shares valued]; _xpass a pass with
## its exchange share's four particles read: [[kind, i, giver, receiver,
## giver_back, receiver_back, amount, dcomp, dgrav], the candidates the
## pass valued]; _xran a run of the pair: [the cells, the amounts, [moves,
## swaps and exchanges, shares, exchange shares], the pairs capped].
## Since the plan's Task 8 a pass also values the exchanges with change
## (S17; their own laws are held in test_liquid_settle_change.gd): one
## carries a particle's whole amount of one class one way and as much of
## another back, an exchange share's two transfers at t = the particle's
## amount, so its worth is this suite's g * t + h * t * t at that t. On
## this suite's vertical scenes it is under the exchange share wherever
## it has a receiver, and on its horizontal scenes it carries past the
## level (t above -g / h) and rises, so that the exchange share stands
## there. (Neither holds of every pair: a vertical exchange share may
## be worth more than an exchange with change that has a receiver, and
## a horizontal exchange with change may level an interface, as
## change_horizontal_levels_an_interface holds.) So on the vertical
## scenes an exchange share is read from its builder and taken by
## _xtake, the builder alone on a fresh choice, its best applied by
## LiqSettle.apply: [[kind, i, giver, receiver, giver_back,
## receiver_back, amount, dcomp, dgrav], the exchange shares valued];
## and a pass's count of valuations has the exchanges with change in
## it, each derived where it stands. A paced key (S12) is no key of a
## share or an exchange share again in its pair; an exchange with
## change is not held by the mark.
## Since the plan's Task 9 the pace of S18 (its own laws are held in
## test_liquid_settle_sink.gd) acts in every vertical pair of more than
## one class. This suite lays no sink credit but where a test's words
## name one, so on its vertical scenes a passage by a whole particle
## (a swap, an exchange, an exchange with change that leaves
## compression and descends) is not due and waits, and the stage's own
## pass takes the exchange share; and a vertical exchange share's
## amount, after S12's pace, is held to S18's cap, FRAC_ONE * g /
## POS_ONE with g the two classes' gain: 80_896 q for mercury through
## water in water (g = 5056), 142_384 q through sand or with sand in
## mercury (g = 8899) and 161_792 q through water in mercury (g =
## 10_112); both its keys are then marked, whatever S12 says of the two
## liquids. A horizontal pair has no pace and no cap. Each vertical
## figure the cap moved is derived again where it stands.
## Their figure: when t of class k1 passes a to b and t of class k2 b to
## a, grav2 changes by exactly g * t + h * t * t, with g = (D_b(k1) -
## D_a(k1)) - (D_b(k2) - D_a(k2)) on the slopes as the pair stands and h =
## 2 * |rho(k1) - rho(k2)|. In a pair of two classes, d the denser and l
## the lighter, s_a and s_b the denser class's amounts in the two cells,
## the lighter class's terms cancel and for k1 = d
##   g = -2 * (rho_d - rho_l) * (hh + s_a - s_b)        (the exchange figure)
## (its negative for k1 = l), so the amount that leaves the potential
## least is -g / (2 * h) = (hh + s_a - s_b) / 2: half the difference of
## the two interfaces in a horizontal pair, and in a vertical one more
## than half of what the upper cell holds of the denser class. With
## mercury over water h = 2 * 204_800 = 409_600; with mercury over sand
## (class 40_960, viscosity_q 0: unpaced, as mercury is) h = 2 * 180_224
## = 360_448.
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
const XSHARE := LiqSettleChoice.XSHARE
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const POTENTIAL_SOURCE := "res://src/liquids/twin/settle_potential.gd"
## S5's quiet speed, 16_384: a pair with a particle at it is loud.
const QUIET := LiquidConstants.QUIET_SPEED_Q
## The largest positive signed word.
const WORD_MAX := 2_147_483_647
## The builder's row when no share stands and none was valued.
const NO_SHARE: Array = [NONE, -1, -1, 0, 0, 0, 0]
## A pass's row when no candidate stands.
const NO_CHOICE: Array = [NONE, -1, -1, -1, 0, 0, 0]
## The exchange shares' builder's row when none stands and none was
## valued, and a pass's row with the exchange share's particles (_xpass)
## when no candidate stands.
const NO_XSHARE: Array = [NONE, -1, -1, -1, -1, 0, 0, 0, 0]
const NO_XCHOICE: Array = [NONE, -1, -1, -1, -1, -1, 0, 0, 0]
## 2^55, the bound of N7's gravity figures, and 2^21, the bound of h.
const TWO_55 := 36_028_797_018_963_968
const TWO_21 := 2_097_152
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
		_test_mirrored_limits(),
		_test_xshare_gh_two_forms(),
		_test_xshare_none_when_g_not_negative(),
		_test_xshare_amount_and_bands(),
		_test_xshare_vertical_sorts(),
		_test_xshare_horizontal_levels_an_interface(),
		_test_xshare_paced_by_the_more_viscous(),
		_test_xshare_only_when_nothing_lowers_compression(),
		_test_xshare_not_in_loud_pair(),
		_test_xshare_range_quotient(),
		_test_xshare_keys_order_and_ties(),
		_test_xshare_keys_nesting(),
		_test_xshare_dead_giver_absent(),
		_test_xshare_out_particles_absent(),
		_test_xshare_asserting_lines(),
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


static func _sand(amounts: Array[int]) -> Array:
	## One row of _stand: sediment particles of the fixture's sand (class
	## 40_960; its viscosity_q is 0, so it is unpaced) with the given
	## amounts.
	return [H.SAND, SEDIMENT, amounts]


static func _xbuilt(pair: LiqSettlePair, s: LiquidState) -> Array:
	## The exchange shares' builder alone over the pair as it stands, on a
	## fresh choice and with the guard as the stage reads it: [kind, giver,
	## receiver, giver_back, receiver_back, amount, dcomp, dgrav, the
	## exchange shares valued].
	var best := LiqSettleChoice.new()
	LiqSettleShare.exchange_shares(pair, s, best, LiqSettle.gravity_open(pair))
	return [best.kind, best.giver, best.receiver, best.giver_back, best.receiver_back, best.amount, best.dcomp, best.dgrav, best.valued]


static func _xshares(s: LiquidState, horizontal: bool) -> Array:
	## _xbuilt over a fresh pair of the fixture as the state stands.
	return _xbuilt(_pair(s, horizontal), s)


static func _xpass(pair: LiqSettlePair, s: LiquidState) -> Array:
	## One pass of the pair as the stage makes it, the choice applied when
	## one stands: [[kind, i, giver, receiver, giver_back, receiver_back,
	## amount, dcomp, dgrav], the candidates the pass valued].
	var best := LiqSettle.choose(pair, s, false)
	var row: Array = [
		[best.kind, best.i, best.giver, best.receiver, best.giver_back, best.receiver_back, best.amount, best.dcomp, best.dgrav], best.valued,
	]
	if best.kind != NONE:
		LiqSettle.apply(pair, s, best)
	return row


static func _xtake(pair: LiqSettlePair, s: LiquidState) -> Array:
	## The exchange shares' builder alone over the pair as it stands, on a
	## fresh choice and with the guard as the stage reads it, its best
	## applied by LiqSettle.apply when one stands: [[kind, i, giver,
	## receiver, giver_back, receiver_back, amount, dcomp, dgrav], the
	## exchange shares valued]. It is how an exchange share is read and
	## taken on a scene whose pass the stage gives to another candidate
	## first (an exchange with change, the header).
	var best := LiqSettleChoice.new()
	LiqSettleShare.exchange_shares(pair, s, best, LiqSettle.gravity_open(pair))
	var row: Array = [
		[best.kind, best.i, best.giver, best.receiver, best.giver_back, best.receiver_back, best.amount, best.dcomp, best.dgrav], best.valued,
	]
	if best.kind != NONE:
		LiqSettle.apply(pair, s, best)
	return row


static func _xran(s: LiquidState, horizontal: bool) -> Array:
	## Runs the fixture's pair once with a tally: [the cells, the amounts,
	## [the moves taken (both ways), the swaps and exchanges, the shares,
	## the exchange shares], the pairs capped].
	var tally := LiqSettleTally.new()
	LiqSettle.run_pair(s, _a(s), _b(s, horizontal), horizontal, 0, tally)
	var taken: Array = [
		tally.taken[MOVE_AB] + tally.taken[MOVE_BA], tally.taken[SWAP] + tally.taken[EXCHANGE], tally.taken[SHARE], tally.taken[XSHARE],
	]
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
	## (2^37.3). LiqSettlePotential.pace_product_fits is the predicate (it
	## stands with the stage's other bounds since the plan's Task 7),
	## asserted where the product is formed: 0, the edge's product and
	## 2^39 - 1 fit, 2^39 and -1 do not; net_fits takes 2^20 either way and not one more. At the edge:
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
	## amount, FRAC_ONE exactly, in R75's range. Break: let
	## pace_product_fits take 2^39, form the product without the assert of
	## the particle, or form E * d in a word that wraps.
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
		_lines("static func paced_amount(", "\\bassert\\(LiqSettlePotential\\.pace_product_fits\\(product\\)"),
		_lines("static func paced_amount(", "\\bassert\\(LiquidMath\\.fits_i32\\(viscosity_q\\)"),
	]
	var asserting_expected: Array = [1, 1, 1]
	var ok := fits == fits_expected and paced == paced_expected and passed == passed_expected and asserting == asserting_expected
	var msg := "expected pace_product_fits of [0, 2^20 * SHARE_PACE_Q, 2^39 - 1, 2^39, -1] and net_fits of [2^20, 2^20 + 1, -2^20, -2^20 - 1] = %s, [the edge's product, paced_amount(2^20, 734_003), (-2^20, 734_003), (2^20, 2^31 - 1)] = %s, the giver's and the receiver's [amount, energy, ash] after 2^20 - 1 of 2^20 passed with both words at 2^31 - 1 = %s, and one line each of paced_amount asserting [the particle, the product, the divisor's word] %s; got %s, %s, %s, %s" % [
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
	## No exchange share is formed beside them (the plan's Task 7): in
	## the first pass the mercury stands level, 200_000 q in each cell,
	## so g = 0 either way about, and from then on the water's key is
	## paced.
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
	## the pace of S18 acting in it (a vertical pair of more than one
	## class: its sink made), the classes all live].
	return [
		Array(pair.rho), Array(pair.sums_a), Array(pair.sums_b), pair.fill_a, pair.fill_b, Array(pair.members(0)), Array(pair.members(1)),
		LiqSettle.gravity_open(pair), pair.sink != null, LiqSettlePair.classes_live(pair.sums_a, pair.sums_b),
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
	var msg := "expected [rho, loud, the mercury takes part, the steam takes part, the optimum, the best move, the builder's share [kind, giver, receiver, amount, dcomp, dgrav, valued], the pass's choice [kind, i, giver, receiver, amount, dcomp, dgrav], its valuations] %s, the run [cells, amounts, [moves, swaps and exchanges, shares], capped] %s, with the builder's share applied [the giver's amount, the receiver's, the pair as it stands [rho, sums_a, sums_b, fill_a, fill_b, members of a, of b, the guard open, the pair paced by S18, the classes live], the same as a pair formed anew, the next pass's choice, the same as the new pair's, the same valuations] %s, and classes_live of [0, 5] with [3, 0], of [0, 5] with [0, 2], of [4] with [0], of [0] with [0] and its one asserting line in _hold %s; got %s, %s, %s, %s" % [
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
	## LiqSettle: apply takes the kinds this build offers (the moves to
	## the exchange share since the plan's Task 7, which
	## xshare_asserting_lines reads) and hands a share to LiqSettleShare.
	## take; choose asks the shares after the exchanges, S7's order,
	## handing them the guard it read. Break: drop any of them, or ask
	## the shares first.
	var choose_text := L.body_of(FileAccess.get_file_as_string(STAGE_SOURCE), "static func choose(")
	var got: Array = [
		_lines("static func _compression(", "\\bassert\\(LiqSettlePotential\\.fits_62\\(dcomp\\)"),
		_lines("static func take(", "\\bassert\\(best\\.kind == LiqSettleChoice\\.SHARE\\b"),
		_lines("static func take(", "\\bassert\\(pair\\.side_of\\(best\\.giver\\) != pair\\.side_of\\(best\\.receiver\\)"),
		_lines("static func take(", "\\bassert\\(not pair\\.paced\\.has\\(key\\)"),
		_lines("static func take(", "\\bpair\\.pass_amount\\(best\\.giver, best\\.receiver, best\\.amount\\)"),
		_lines("static func apply(", "\\bLiqSettleShare\\.take\\(pair, s, best\\)", STAGE_SOURCE),
		_lines("static func choose(", "\\bLiqSettleShare\\.shares\\(pair, s, best, gravity\\)", STAGE_SOURCE),
		choose_text.find("LiqSettleWhole.exchanges(") >= 0 and choose_text.find("LiqSettleWhole.exchanges(") < choose_text.find("LiqSettleShare.shares("),
	]
	var expected: Array = [1, 1, 1, 1, 1, 1, 1, true]
	var ok := got == expected
	var msg := "expected one line each for [dcomp's bound in LiqSettleShare, take's kind, its two cells, its unpaced key, its one pass_amount, apply's handing of a share, choose's asking of the shares] and the shares asked after the exchanges %s; got %s" % [
		str(expected), str(got)]
	return H.result("share_asserting_lines", ok, msg)


static func _test_mirrored_limits() -> Dictionary:
	## S10's lower limit, t_lo = -min(amount[g_b], FRAC_ONE - amount[r_a]),
	## 0 when a has no receiver (design 6.6), on the mirror of
	## share_ceiling's scenes: there t_hi binds, and t_lo bound in no
	## scene (the note carried from the review of the plan's Task 6).
	## Mercury in a horizontal pair on a floor, p 0, a holding one
	## particle of FRAC_ONE - 3000 q (index 0), A = -3000, beside b's
	## 900_000 q (1) and 400_000 q (2): F_b = 1_300_000, B = 251_424 over a
	## cell.
	## A share from b to a held to a's receiver's room. A + B > 0, so the
	## optimum is the compression point, t_c = 2 * (A - B) / 4 = -508_848 /
	## 4 = -127_212, within [-B, A] = [-251_424, -3000] and under b's least
	## particle, 400_000 q. a's receiver has room for 3000 q: t_lo =
	## -min(900_000, 3000) = -3000 (t_hi = min(1_045_576, FRAC_ONE -
	## 400_000) = 648_576 is not the limit that holds it), and the share is
	## 3000 q from b's largest, index 1, to index 0, which then holds
	## FRAC_ONE exactly: dcomp = (248_424 - 251_424) * (248_424 + 251_424) =
	## -3000 * 499_848 = -1_499_544_000 (a gains no excess), and by the
	## header's figure with the cells exchanged dgrav = 2 * 221_184 * 3000
	## * (1_045_576 - 1_300_000 + 3000) = -2 * 221_184 * 3000 * 251_424 =
	## -333_665_796_096_000. Every whole move puts a far over (the 400_000
	## q: -251_424^2 + 397_000^2 > 0), so the share is taken.
	## a's only particle of the key at FRAC_ONE: t_lo = 0. After that
	## share a's one particle is at the ceiling and is no receiver. The
	## optimum is still toward a, 2 * (0 - 248_424) / 4 = -124_212, but t_lo
	## = 0 while t_hi = min(FRAC_ONE, FRAC_ONE - 400_000) = 648_576 is not
	## (b's smallest particle can receive: the skip of "both limits 0"
	## does not end it), so the share is held to 0 and is none; no move
	## relieves; the pair ends with b 248_424 q over, under its least
	## particle. Break: limit a share from b by its giver alone (a's
	## particle would pass FRAC_ONE, which the store stops on R75's
	## assert), read a's receiver for t_hi and b's for t_lo, or take a
	## particle at the ceiling for a's receiver.
	var near: Array[int] = [FRAC_ONE - 3000]
	var b_two: Array[int] = [900_000, 400_000]
	var s := _stand(true, [_liquid(H.MERCURY, near)], [_liquid(H.MERCURY, b_two)])
	var got: Array = [_optimum(s, true), _shares(s, true), _ran(s, true), _optimum(s, true), _shares(s, true), _moves(s, true)[0]]
	var expected: Array = [
		-127_212, [SHARE, 1, 0, 3000, -1_499_544_000, -333_665_796_096_000, 1], [[5, 6, 6], [FRAC_ONE, 897_000, 400_000], [0, 0, 1], 0], -124_212,
		NO_SHARE, NONE,
	]
	var ok := got == expected
	var msg := "expected, for mercury of one particle 3000 q under FRAC_ONE beside 900_000 and 400_000 q, [the optimum, the builder's share [kind, giver, receiver, amount, dcomp, dgrav, valued], the run [cells, amounts, [moves, swaps and exchanges, shares], capped], then with a's particle at FRAC_ONE the optimum, the builder's share, the best move's kind] %s; got %s" % [
		str(expected), str(got)]
	return H.result("share_mirrored_limits", ok, msg)


static func _both_forms(rho: Array, of_a: Array, of_b: Array, k1: int, k2: int, hh: int) -> Array:
	## S15's g and h for one pair of classes by both forms, and the exact
	## changes they are built from: [[g, h] as built, [g, h] in closed
	## form, E(1), E(2)], E(t) the change of grav2 when t of class k1
	## passes a to b and t of class k2 b to a (LiqSettlePotential.
	## transfer_pair).
	var densities := PackedInt64Array(rho)
	var sums_a := PackedInt64Array(of_a)
	var sums_b := PackedInt64Array(of_b)
	return [
		Array(LiqSettlePotential.xshare_gh(densities, sums_a, sums_b, k1, k2, hh)),
		Array(LiqSettlePotential.xshare_gh_closed(densities, sums_a, sums_b, k1, k2, hh)),
		LiqSettlePotential.transfer_pair(densities, sums_a, sums_b, k1, 1, k2, -1, hh),
		LiqSettlePotential.transfer_pair(densities, sums_a, sums_b, k1, 2, k2, -2, hh),
	]


static func _test_xshare_gh_two_forms() -> Dictionary:
	## S15's g and h (design 6.7 and 6.10; the plan's decision 3): the
	## change of grav2 when t of class k1 passes a to b and t of class k2
	## b to a is g * t + h * t * t exactly. As built, g and h come from its
	## exact values at t = 1 and t = 2, h = (E(2) - 2 * E(1)) / 2 and g =
	## E(1) - h (xshare_gh); in closed form, on the slopes as the pair
	## stands, g = (D_b(k1) - D_a(k1)) - (D_b(k2) - D_a(k2)) and h = 2 *
	## |rho(k1) - rho(k2)| (xshare_gh_closed, the form the device takes).
	## Four pairs by hand, each [the two forms, E(1) = g + h, E(2) = 2 * g
	## + 4 * h].
	## Mercury down through water, a vertical pair (hh = FRAC_ONE): rho =
	## [221_184, 16_384], a holds [300_000, 748_576] and b [500_000,
	## 548_576], k1 the mercury. D_a(m) = 221_184 * (2_097_152 + 600_000) +
	## 2 * 16_384 * 748_576 = 596_566_867_968 + 24_529_338_368 =
	## 621_096_206_336; D_b(m) = 221_184 * 1_000_000 + 2 * 16_384 * 548_576
	## = 221_184_000_000 + 17_975_738_368 = 239_159_738_368; D_a(w) = 16_384
	## * (2_097_152 + 2 * 1_048_576) = 68_719_476_736; D_b(w) = 16_384 * 2 *
	## 1_048_576 = 34_359_738_368. g = (239_159_738_368 - 621_096_206_336) -
	## (34_359_738_368 - 68_719_476_736) = -381_936_467_968 + 34_359_738_368
	## = -347_576_729_600, the header's -2 * 204_800 * (1_048_576 + 300_000
	## - 500_000); h = 2 * 204_800 = 409_600. E(1) by its four changes: the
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
	## classes; either height): in every one the two forms are equal, h is
	## positive and 2 * |rho(k1) - rho(k2)|, and the change at a drawn t, 1
	## to 1000, is g * t + h * t * t. The draws are held not to be of one
	## sort: both heights, k1 the denser and k1 the lighter, g of both
	## signs. Break: form h from the classes' sum or without the
	## magnitude, leave a slope's lift or its height out of the closed g,
	## take the slopes of a for b's, or value E on the sums of the pair's
	## start.
	var water_mercury: Array = [221_184, 16_384]
	var three: Array = [221_184, 40_960, 16_384]
	var hand: Array = [
		_both_forms(water_mercury, [300_000, 748_576], [500_000, 548_576], 0, 1, FRAC_ONE),
		_both_forms(water_mercury, [300_000, 748_576], [500_000, 548_576], 1, 0, FRAC_ONE),
		_both_forms(water_mercury, [400_000, 648_576], [600_000, 448_576], 1, 0, 0),
		_both_forms(three, [100_000, 200_000, 300_000], [50_000, 400_000, 250_000], 0, 2, FRAC_ONE),
		_both_forms(three, [100_000, 200_000, 300_000], [50_000, 400_000, 250_000], 2, 1, 0),
	]
	var hand_expected: Array = [
		[[-347_576_729_600, 409_600], [-347_576_729_600, 409_600], -347_576_320_000, -695_151_820_800],
		[[347_576_729_600, 409_600], [347_576_729_600, 409_600], 347_577_139_200, 695_155_097_600],
		[[-81_920_000_000, 409_600], [-81_920_000_000, 409_600], -81_919_590_400, -163_838_361_600],
		[[-440_146_329_600, 409_600], [-440_146_329_600, 409_600], -440_145_920_000, -880_291_020_800],
		[[-7_372_800_000, 49_152], [-7_372_800_000, 49_152], -7_372_750_848, -14_745_403_392],
	]
	var equal := 0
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
		var built := LiqSettlePotential.xshare_gh(rho, sums_a, sums_b, k1, k2, hh)
		var closed := LiqSettlePotential.xshare_gh_closed(rho, sums_a, sums_b, k1, k2, hh)
		if built == closed:
			equal += 1
		if built[1] > 0 and built[1] == 2 * absi(rho[k1] - rho[k2]):
			positive += 1
		if LiqSettlePotential.transfer_pair(rho, sums_a, sums_b, k1, t, k2, -t, hh) == built[0] * t + built[1] * t * t:
			exact += 1
		sorts["upper" if hh > 0 else "level"] = true
		sorts["denser" if k1 < k2 else "lighter"] = true
		sorts["down" if built[0] < 0 else "up"] = true
	var drawn: Array = [equal, positive, exact, sorts.size()]
	var drawn_expected: Array = [256, 256, 256, 6]
	var ok := hand == hand_expected and drawn == drawn_expected
	var msg := "expected [[g, h] as built, [g, h] in closed form, E(1), E(2)] for mercury down through water in a vertical pair, the same with the water as k1, the water as k1 in a horizontal pair, mercury and water over a class between them, and water and sand under mercury %s, and of 256 drawn pairs [the two forms equal, h positive and twice the classes' difference, the change at a drawn t equal to g * t + h * t * t, the sorts met (both heights, k1 denser and lighter, g of both signs)] %s; got %s, %s" % [
		str(hand_expected), str(drawn_expected), str(hand), str(drawn)]
	return H.result("xshare_gh_two_forms", ok, msg)


static func _test_xshare_none_when_g_not_negative() -> Dictionary:
	## S15: g >= 0 is no exchange share (design 6.7): the exchange would
	## leave the potential as it is or raise it at every amount, since h
	## is positive. xshare_amount is 0 for g = 0 and for g = 1 whatever
	## t_max, and for g < 0 the truncated quotient -g / (2 * h): 0 for g =
	## -1 and for g = -3 with h = 2 (3 / 4), 1 for g = -4.
	## The interface level. A horizontal pair on a floor, both cells
	## exactly full, a holding mercury of 500_000 q (index 0) and water of
	## 548_576 q (1), b the same (2, 3). By the header's exchange figure g
	## = -2 * 204_800 * (500_000 - 500_000) = 0 with the mercury as k1, and
	## its negative, 0, with the water: no exchange share is valued, and
	## the pass takes nothing (twelve valued: the four moves, each putting
	## a cell over; the two swaps and the four one-for-one exchanges, each
	## carrying a net of 48_576 q; and two exchanges with change, either
	## cell's mercury of 500_000 q crossing for as much of the other
	## cell's water, which its own cell's water has the room for to the
	## quantum: by the figure at t = 500_000, 500_000 * (0 + 409_600 *
	## 500_000) = 102_400_000_000_000_000 either way, a rise, the level
	## interface tipped by the whole particle).
	## One quantum off level, mercury over sand (unpaced): a holds mercury
	## of 500_001 q and sand of 548_575 q, b 500_000 and 548_576 q. g = -2
	## * 180_224 * 1 = -360_448 < 0, and the quotient is 360_448 / 720_896 =
	## 0, under the dead band: none. g < 0 alone makes no share.
	## The direction that descends shut, the other open. A vertical pair,
	## a holding mercury of 500 q (index 0) and water of 1_048_076 q (1)
	## over b's mercury of 500_000 q (2) and water of 548_576 q (3).
	## Mercury down and water up descends, but t_max = 500, a's mercury,
	## is under the band: none. Water down and mercury up has room, t_max
	## = min(1_048_076, 500_000, FRAC_ONE - 548_576, FRAC_ONE - 500) =
	## 500_000, and g = 2 * 204_800 * (1_048_576 + 500 - 500_000) =
	## 224_901_529_600 > 0: none. Break: take the magnitude of g, test g >
	## 0 in place of g >= 0 with a floor, or value a candidate before its g
	## is read.
	var amounts: Array = [
		LiqSettlePotential.xshare_amount(0, 409_600, 300_000), LiqSettlePotential.xshare_amount(1, 409_600, 300_000),
		LiqSettlePotential.xshare_amount(347_576_729_600, 409_600, 300_000), LiqSettlePotential.xshare_amount(-1, 2, 5),
		LiqSettlePotential.xshare_amount(-3, 2, 5), LiqSettlePotential.xshare_amount(-4, 2, 5),
	]
	var amounts_expected: Array = [0, 0, 0, 0, 0, 1]
	var level := _stand(true, [_liquid(H.MERCURY, [500_000]), _liquid(H.WATER, [548_576])], [_liquid(H.MERCURY, [500_000]), _liquid(H.WATER, [548_576])])
	var level_pair := _pair(level, true)
	var near := _stand(true, [_liquid(H.MERCURY, [500_001]), _sand([548_575])], [_liquid(H.MERCURY, [500_000]), _sand([548_576])])
	var near_pair := _pair(near, true)
	var shut := _stand(false, [_liquid(H.MERCURY, [500]), _liquid(H.WATER, [1_048_076])], [_liquid(H.MERCURY, [500_000]), _liquid(H.WATER, [548_576])])
	var shut_pair := _pair(shut, false)
	var got: Array = [
		Array(LiqSettlePotential.xshare_gh(level_pair.rho, level_pair.sums_a, level_pair.sums_b, 0, 1, 0)), _xbuilt(level_pair, level),
		_xpass(level_pair, level), Array(LiqSettlePotential.xshare_gh(near_pair.rho, near_pair.sums_a, near_pair.sums_b, 0, 1, 0)),
		_xbuilt(near_pair, near), Array(LiqSettlePotential.xshare_gh(shut_pair.rho, shut_pair.sums_a, shut_pair.sums_b, 1, 0, FRAC_ONE)),
		_xbuilt(shut_pair, shut),
	]
	var expected: Array = [
		[0, 409_600], NO_XSHARE, [NO_XCHOICE, 12], [-360_448, 360_448], NO_XSHARE, [224_901_529_600, 409_600], NO_XSHARE,
	]
	var ok := amounts == amounts_expected and got == expected
	var msg := "expected xshare_amount of [(0, 409_600, 300_000), (1, 409_600, 300_000), (347_576_729_600, 409_600, 300_000), (-1, 2, 5), (-3, 2, 5), (-4, 2, 5)] = %s, and [[g, h] with the interface level, the builder's exchange share [kind, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav, valued], the pass [[kind, i, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav], valuations], [g, h] one quantum off level, the builder's, [g, h] of water down through mercury, the builder's] %s; got %s, %s" % [
		str(amounts_expected), str(expected), str(amounts), str(got)]
	return H.result("xshare_none_when_g_not_negative", ok, msg)


static func _xscene(horizontal: bool, mercury_a: Array[int], sand_a: Array[int], mercury_b: Array[int], sand_b: Array[int]) -> Array:
	## The fixture with mercury and then sand laid in a and in b, each in
	## particles of the given amounts: the exchange shares' builder's row
	## (_xshares).
	var s := _stand(horizontal, [_liquid(H.MERCURY, mercury_a), _sand(sand_a)], [_liquid(H.MERCURY, mercury_b), _sand(sand_b)])
	return _xshares(s, horizontal)


static func _test_xshare_amount_and_bands() -> Dictionary:
	## S15's amount (design 6.7): t_max is the least of the two givers'
	## amounts and the two receivers' room under FRAC_ONE; t_max < max(2,
	## SHARE_MIN_Q) = 1024 is none; else t = min(t_max, -g / (2 * h)),
	## truncated, and t < SHARE_MIN_Q is none. The givers are a's largest
	## particle of k1 and b's largest of k2, the receivers b's smallest of
	## k1 and a's smallest of k2, ties to the first. Mercury over sand
	## (both unpaced, so the amount is the share; h = 360_448), mercury
	## laid first in each cell, valued by g * t + h * t * t.
	## Six scenes of one quotient. Side by side, a holding 700_000 q of
	## mercury and 348_576 q of sand, b 100_000 and 948_576 q: g = -2 *
	## 180_224 * 600_000 = -216_268_800_000 and the quotient is 300_000.
	##   - Nothing binds: one particle a key a cell (indices 0 to 3). t_max
	##     = min(700_000, 948_576, FRAC_ONE - 100_000, FRAC_ONE - 348_576) =
	##     700_000; t = 300_000, worth 300_000 * (-216_268_800_000 +
	##     108_134_400_000) = -32_440_320_000_000_000.
	##   - k1's giver binds: a's mercury in 200_000 (0), 250_000 (1) and
	##     250_000 q (2), its sand index 3, b's 4 and 5. The giver is the
	##     first of the two largest, index 1: t = t_max = 250_000, worth
	##     250_000 * (-216_268_800_000 + 90_112_000_000) =
	##     -31_539_200_000_000_000.
	##   - k2's giver binds: b's sand in 228_576 (3) and three of 240_000 q
	##     (4 to 6). The giver is index 4: t = 240_000, worth 240_000 *
	##     (-216_268_800_000 + 86_507_520_000) = -31_142_707_200_000_000.
	##   - Largest, smallest and the first of equals, all four read at
	##     once: a's mercury 150_000 (0), 250_000 (1), 250_000 (2) and
	##     50_000 q (3), its sand 100_000 (4), 100_000 (5) and 148_576 q
	##     (6); b's mercury 60_000 (7), 20_000 (8) and 20_000 q (9), its
	##     sand 300_000 (10), 348_576 (11) and 300_000 q (12). Givers 1 and
	##     11, receivers 8 and 4; t_max = min(250_000, 348_576, FRAC_ONE -
	##     20_000, FRAC_ONE - 100_000) = 250_000, the second scene's worth.
	## A receiver's room binds only in a crowded cell (in a cell that is
	## not over, a key's smallest particle has at least the room the
	## other key's giver fills), so these two are a over b with one cell
	## over, read at the builder (in a pass relief would come first). They
	## are vertical pairs of two classes, so S18's cap holds the amount
	## too, 142_384 q for mercury and sand (derived again with the plan's
	## Task 9: the rooms were 148_576 q, past the cap, and are laid at
	## 98_576 q, under it, so that the room is what binds):
	##   - k1's receiver: a holds 300_000 (0) and 748_576 q (1), b
	##     950_000 (2) and 400_000 q (3). g = -2 * 180_224 * (1_048_576 +
	##     300_000 - 950_000) = -360_448 * 398_576 = -143_665_922_048, the
	##     quotient 199_288; t_max = min(300_000, 400_000, FRAC_ONE -
	##     950_000, FRAC_ONE - 748_576) = 98_576, the room of b's mercury,
	##     worth 98_576 * (-143_665_922_048 + 360_448 * 98_576) = 98_576 *
	##     (-143_665_922_048 + 35_531_522_048) = 98_576 * -108_134_400_000
	##     = -10_659_456_614_400_000.
	##   - k2's receiver: a holds 300_000 and 950_000 q, b 500_000 and
	##     548_576 q. g = -2 * 180_224 * 848_576 = -305_867_522_048, the
	##     quotient 424_288; t_max = min(300_000, 548_576, FRAC_ONE -
	##     500_000, FRAC_ONE - 950_000) = 98_576, the room of a's sand,
	##     worth 98_576 * (-305_867_522_048 + 35_531_522_048) = 98_576 *
	##     -270_336_000_000 = -26_648_641_536_000_000.
	## The bands. t_max: a over b, a holding 1023 q of mercury and
	## 1_047_553 q of sand, b 500_000 and 548_576 q: t_max = 1023, none,
	## though the quotient is 274_799; with 1024 and 1_047_552 q, g = -2 *
	## 180_224 * 549_600 = -198_102_220_800 and t = 1024, the giver's whole
	## amount, worth 1024 * (-198_102_220_800 + 369_098_752) =
	## -202_478_716_977_152. The quotient: side by side, a holding 502_047
	## and 546_529 q, b 500_000 and 548_576 q: 2047 / 2 = 1023, none; with
	## 502_048 and 546_528 q the quotient is 1024, worth 1024 *
	## (-738_197_504 + 369_098_752) = -377_957_122_048. Truncated: 600_001
	## and 448_575 q beside 400_000 and 648_576 q: g = -360_448 * 200_001 =
	## -72_089_960_448 and the quotient is 100_000 (100_000.5), worth
	## 100_000 * (-72_089_960_448 + 36_044_800_000) =
	## -3_604_516_044_800_000. The band is on the amount before the pace
	## (S11: every liquid has the same rest states): the scene of the
	## quotient 1024 with water in the sand's place (h = 409_600, g =
	## -409_600 * 2048 = -838_860_800) passes water's half, 512 q, worth
	## 512 * (-838_860_800 + 209_715_200) = -322_122_547_200. Break: leave
	## a giver or a room out of t_max, take a cell's first particle or
	## its last of equals, test a band with <= or after the pace, round
	## the quotient, or drop max(2, SHARE_MIN_Q) (E(2) needs two quanta
	## of each giver).
	var one_quotient: Array = [
		_xscene(true, [700_000], [348_576], [100_000], [948_576]),
		_xscene(true, [200_000, 250_000, 250_000], [348_576], [100_000], [948_576]),
		_xscene(true, [700_000], [348_576], [100_000], [228_576, 240_000, 240_000, 240_000]),
		_xscene(true, [150_000, 250_000, 250_000, 50_000], [100_000, 100_000, 148_576], [60_000, 20_000, 20_000], [300_000, 348_576, 300_000]),
		_xscene(false, [300_000], [748_576], [950_000], [400_000]),
		_xscene(false, [300_000], [950_000], [500_000], [548_576]),
	]
	var one_quotient_expected: Array = [
		[XSHARE, 0, 2, 3, 1, 300_000, 0, -32_440_320_000_000_000, 1],
		[XSHARE, 1, 4, 5, 3, 250_000, 0, -31_539_200_000_000_000, 1],
		[XSHARE, 0, 2, 4, 1, 240_000, 0, -31_142_707_200_000_000, 1],
		[XSHARE, 1, 8, 11, 4, 250_000, 0, -31_539_200_000_000_000, 1],
		[XSHARE, 0, 2, 3, 1, 98_576, 0, -10_659_456_614_400_000, 1],
		[XSHARE, 0, 2, 3, 1, 98_576, 0, -26_648_641_536_000_000, 1],
	]
	var bands: Array = [
		_xscene(false, [1023], [1_047_553], [500_000], [548_576]), _xscene(false, [1024], [1_047_552], [500_000], [548_576]),
		_xscene(true, [502_047], [546_529], [500_000], [548_576]), _xscene(true, [502_048], [546_528], [500_000], [548_576]),
		_xscene(true, [600_001], [448_575], [400_000], [648_576]),
		_lines("static func exchange_shares(", "\\bif t_max < maxi\\(2, LiquidConstants\\.SHARE_MIN_Q\\):"),
		_xshares(_stand(true, [_liquid(H.MERCURY, [502_048]), _liquid(H.WATER, [546_528])], [_liquid(H.MERCURY, [500_000]), _liquid(H.WATER, [548_576])]), true),
	]
	var bands_expected: Array = [
		NO_XSHARE, [XSHARE, 0, 2, 3, 1, 1024, 0, -202_478_716_977_152, 1], NO_XSHARE, [XSHARE, 0, 2, 3, 1, 1024, 0, -377_957_122_048, 1],
		[XSHARE, 0, 2, 3, 1, 100_000, 0, -3_604_516_044_800_000, 1], 1, [XSHARE, 0, 2, 3, 1, 512, 0, -322_122_547_200, 1],
	]
	var ok := one_quotient == one_quotient_expected and bands == bands_expected
	var msg := "expected the builder's exchange share [kind, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav, valued] for mercury over sand where nothing binds, k1's giver binds, k2's giver binds, the largest and the smallest are read among equals, k1's receiver's room binds and k2's receiver's room binds %s, and for t_max 1023, t_max 1024, a quotient of 1023, of 1024 and of 100_000.5, the one line that holds t_max to max(2, SHARE_MIN_Q), and a quotient of 1024 over water %s; got %s, %s" % [
		str(one_quotient_expected), str(bands_expected), str(one_quotient), str(bands)]
	return H.result("xshare_amount_and_bands", ok, msg)


static func _sorting_rows(lighter: Array) -> Array:
	## The vertical sorting scene as rows of _stand: a holds mercury of
	## 300_000 q (index 0) and 748_576 q of the lighter row's substance
	## (1), b mercury of 500_000 q (2) and 548_576 q of it (3); both cells
	## exactly full. lighter is [substance, kind].
	return [
		[_liquid(H.MERCURY, [300_000]), [lighter[0], lighter[1], [748_576]]], [_liquid(H.MERCURY, [500_000]), [lighter[0], lighter[1], [548_576]]],
	]


static func _test_xshare_vertical_sorts() -> Dictionary:
	## S15 in a vertical pair (design 6.7): an exchange share sorts,
	## heavier down and lighter up, where no whole candidate fits. a over
	## b, both exactly full: a holds mercury of 300_000 q (index 0) and
	## water of 748_576 q (1), b mercury of 500_000 q (2) and water of
	## 548_576 q (3). Every move puts a cell over; each swap and each
	## one-for-one exchange carries a net of 248_576 q (300_000 for 548_576,
	## or 748_576 for 500_000) and puts a cell that much over, which
	## compression refuses; the fills being full, S13's interval is the
	## point 0 and no share is formed. The exchange share, mercury down
	## and water up: the givers are a's mercury, 0, and b's water, 3, the
	## receivers b's mercury, 2, and a's water, 1; t_max = min(300_000,
	## 548_576, FRAC_ONE - 500_000, FRAC_ONE - 748_576) = 300_000; by the
	## header's exchange figure g = -2 * 204_800 * (1_048_576 + 300_000 -
	## 500_000) = -347_576_729_600 and h = 409_600, so the quotient is
	## 424_288 and t = t_max = 300_000; water being the more viscous, S12
	## passes half of it, 150_000 q; and the pair being vertical, S18's
	## cap holds that to 80_896 q (water is the medium, 1_297_152 q to the
	## mercury's 800_000, so g = 5056), worth 80_896 * (-347_576_729_600 +
	## 409_600 * 80_896) = 80_896 * -314_441_728_000 =
	## -25_437_078_028_288_000 (derived again with the plan's Task 9: it
	## was the 150_000 q, worth -42_920_509_440_000_000).
	## The other order, water down and mercury up, has g > 0. It is the
	## one exchange share the builder values, and taken (_xtake) it
	## leaves a holding 219_104 and 829_472 q, b 580_896 and 467_680 q,
	## both fills FRAC_ONE as before, so the changed flag is set by the
	## amounts alone. It is applied as two
	## shares (S14): with the mercury, 900 * 80_896 / 300_000 = 242
	## (242.7) of its giver's energy 900, 658 staying (the receiver's 7
	## becomes 249); with the water, 1000 * 80_896 / 548_576 = 147 (147.5)
	## of its giver's 1000, 853 staying (the receiver's 11 becomes 158);
	## and no other word of the four changes: no particle moves, and the
	## sink credits stand (design 6.9; they are read after the applying
	## and before the pair's end). Both keys are then paced: the builder
	## values none on that pair. A pair formed anew (the next phase's)
	## passes the cap again: t_max = 219_104, g = -2 * 204_800 *
	## (1_048_576 + 219_104 - 580_896) = -281_306_726_400, the quotient
	## 343_392, half of t_max 109_552, held to 80_896 q, worth 80_896 *
	## (-281_306_726_400 + 33_135_001_600) = 80_896 * -248_171_724_800 =
	## -20_076_099_849_420_800, leaving 138_208 and 910_368 q over 661_792
	## and 386_784 q.
	## What the stage's own pass takes on this pair. The exchange with
	## change is under the exchange share (the plan's Task 8): the
	## mercury's walk of b's water passes it at the one particle, m = 1:
	## need = 300_000 of b's 548_576 q, to a's water, which holds 748_576 q
	## and has the room to the quantum. It carries the exchange share's
	## two transfers at t = 300_000 whole: 300_000 * (-347_576_729_600 +
	## 409_600 * 300_000) = 300_000 * -224_696_729_600 =
	## -67_409_018_880_000_000, strictly under the exchange share's. It
	## leaves compression and descends, so it is paced (the plan's Task
	## 9), and its holder is the mercury.
	##   - With no credit laid the mercury gains 5056, is not due, and the
	##     exchange with change waits: the pass values thirteen candidates
	##     (four moves, two swaps, four exchanges, that exchange with
	##     change and b's mercury's, 500_000 q up for as much of a's water,
	##     a rise, and the exchange share) and takes the exchange share of
	##     80_896 q. The second pass values twelve (four moves, two swaps,
	##     four exchanges, each carrying a net, and two exchanges with
	##     change: the mercury's 219_104 q down for as much of b's water,
	##     which waits, and b's mercury up, a rise; both keys are paced,
	##     so no exchange share) and ends the pair: one exchange share.
	##   - With the mercury laid at a credit of 65_536 it is due and the
	##     exchange with change stands, as before the pace: the pass
	##     values the thirteen and takes it: the mercury particle in b, a
	##     one water particle of FRAC_ONE, b's water 248_576 q: the pair
	##     sorted whole. The second pass values eleven (four moves, two
	##     swaps, three exchanges and two exchanges with change, each
	##     mercury of b up for as much of a's water) and ends the pair:
	##     one exchange with change, no exchange share.
	## Break: pass one key and not the other (a cell is over), value the
	## share at t before the pace or before the cap, pass the lighter
	## down, move or seat a particle, carry the energy by the receiver's
	## amount, or let the exchange with change stand without its credit.
	var rows := _sorting_rows([H.WATER, LIQUID])
	var words: Array = [
		[0, W_ENERGY, 900], [1, W_ENERGY, 11], [2, W_ENERGY, 7], [3, W_ENERGY, 1000], [0, W_VEL_X, 100], [0, W_VEL_Y, -200], [0, W_CARRY_X, 3],
		[0, W_CARRY_Y, -4], [0, W_SINK_CREDIT, 300], [1, W_SINK_CREDIT, 65_536], [2, W_VEL_X, -300], [2, W_SINK_CREDIT, -500], [3, W_VEL_Y, 400],
		[3, W_CARRY_X, -5], [3, W_SINK_CREDIT, 77],
	]
	var s := _stand(false, rows[0], rows[1], words)
	var before_kept: Array = []
	for i in range(4):
		before_kept.append(_words(s, i, KEPT))
	var books := LiqSettle.books(s)
	var pair := _pair(s, false)
	var read: Array = [s.type[_a(s)], LiqSettlePair.in_flight(s, 0), _shares(s, false), _xbuilt(pair, s)]
	var read_expected: Array = [FLUID, false, NO_SHARE, [XSHARE, 0, 2, 3, 1, 80_896, 0, -25_437_078_028_288_000, 1]]
	var passes: Array = [_xtake(pair, s), _xbuilt(pair, s)]
	var passes_expected: Array = [[[XSHARE, -1, 0, 2, 3, 1, 80_896, 0, -25_437_078_028_288_000], 1], NO_XSHARE]
	var after_kept: Array = []
	var energies: Array = []
	for i in range(4):
		after_kept.append(_words(s, i, KEPT))
		energies.append(s.particle(i, W_ENERGY))
	var after: Array = [
		_cells(s), _amounts(s), _fills(s, false), energies, after_kept == before_kept, LiqSettle.books(s) == books, s.changed[s.flag],
		pair.paced.size(),
	]
	var after_expected: Array = [[4, 4, 7, 7], [219_104, 829_472, 580_896, 467_680], [FRAC_ONE, FRAC_ONE], [658, 158, 249, 853], true, true, 1, 2]
	var anew := _pair(s, false)
	var runs: Array = [_xbuilt(anew, s), _xtake(anew, s)[0], _amounts(s), _cells(s)]
	var runs_expected: Array = [
		[XSHARE, 0, 2, 3, 1, 80_896, 0, -20_076_099_849_420_800, 1], [XSHARE, -1, 0, 2, 3, 1, 80_896, 0, -20_076_099_849_420_800],
		[138_208, 910_368, 661_792, 386_784], [4, 4, 7, 7],
	]
	var t := _stand(false, rows[0], rows[1])
	var t_pair := _pair(t, false)
	var staged: Array = [_xpass(t_pair, t), _xpass(t_pair, t), _xran(_stand(false, rows[0], rows[1]), false)]
	var staged_expected: Array = [
		[[XSHARE, -1, 0, 2, 3, 1, 80_896, 0, -25_437_078_028_288_000], 13], [NO_XCHOICE, 12],
		[[4, 4, 7, 7], [219_104, 829_472, 580_896, 467_680], [0, 0, 0, 1], 0],
	]
	var due_words: Array = [[0, W_SINK_CREDIT, POS_ONE]]
	var d := _stand(false, rows[0], rows[1], due_words)
	var d_pair := _pair(d, false)
	var due: Array = [_xpass(d_pair, d), _xpass(d_pair, d), _xran(_stand(false, rows[0], rows[1], due_words), false)]
	var due_expected: Array = [
		[[LiqSettleChoice.CHANGE, 0, 3, 1, -1, -1, 300_000, 0, -67_409_018_880_000_000], 13], [NO_XCHOICE, 11],
		[[7, 4, 7, 7], [300_000, FRAC_ONE, 500_000, 248_576], [0, 0, 0, 0], 0],
	]
	var ok := (read == read_expected and passes == passes_expected and after == after_expected and runs == runs_expected and staged == staged_expected
		and due == due_expected)
	var msg := "expected, for mercury of 300_000 q and water of 748_576 q over mercury of 500_000 q and water of 548_576 q, [a's type, the mercury in flight, the builder's share, the builder's exchange share [kind, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav, valued]] %s, [the builder's exchange share, taken [[kind, i, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav], the exchange shares valued], the builder on that pair after] %s, then [the cells, the amounts, the fills, the energies, every other word of the four kept, the books kept, the changed flag, the keys paced] %s, on a pair formed anew [the builder's exchange share, the same taken, the amounts, the cells] %s, and on a fresh scene the stage's [first pass [[kind, i, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav], valuations], second pass, run [cells, amounts, [moves, swaps and exchanges, shares, exchange shares], capped]] with no credit laid %s and with the mercury's at 65_536 %s; got %s, %s, %s, %s, %s, %s" % [
		str(read_expected), str(passes_expected), str(after_expected), str(runs_expected), str(staged_expected), str(due_expected), str(read), str(passes),
		str(after), str(runs), str(staged), str(due)]
	return H.result("xshare_vertical_sorts", ok, msg)


static func _test_xshare_horizontal_levels_an_interface() -> Dictionary:
	## S15 in a horizontal pair (design 6.7): an exchange share levels an
	## interface between two exactly full cells, where a swap cannot (it
	## would carry a net and put a cell over) and a share cannot (the
	## fills are level). On a floor, a holding mercury of 600_000 q (index
	## 0) and 448_576 q of a lighter class (1), b mercury of 400_000 q (2)
	## and 648_576 q of it (3): the mercury stands 200_000 q higher in a.
	## By the header's exchange figure, mercury to b and the lighter back:
	## g = -2 * (rho_m - rho_l) * (600_000 - 400_000), and the quotient is
	## 100_000, half the difference; t_max = min(600_000, 648_576, FRAC_ONE
	## - 400_000, FRAC_ONE - 448_576) = 600_000 does not hold it.
	## Over sand (unpaced): g = -72_089_600_000, h = 360_448; the whole
	## 100_000 q pass, worth 100_000 * (-72_089_600_000 + 36_044_800_000) =
	## -3_604_480_000_000_000 (thirteen valued: four moves, two swaps, four
	## exchanges, two exchanges with change and the exchange share). The
	## exchanges with change carry a mercury particle whole: a's 600_000 q
	## to b for as much of b's sand, which a's sand has the room for to
	## the quantum, worth 600_000 * (g + h * 600_000) = 600_000 *
	## 144_179_200_000 = 86_507_520_000_000_000, a rise, the particle
	## being six times the 100_000 q that level the interface; and b's
	## 400_000 q to a, the same transfers the other way at t = -400_000,
	## -400_000 * (g - h * 400_000), the same figure. Neither stands, and
	## the exchange share does. The mercury then stands at 500_000 q in
	## both cells; the second pass finds g = 0, values the ten whole
	## candidates and two exchanges with change that would tip the level
	## interface (500_000 * h * 500_000 = 90_112_000_000_000_000 either
	## way), twelve, and nothing stands: the pair ends with one exchange
	## share, no particle moved.
	## Over water (paced, half): g = -81_920_000_000, h = 409_600; 50_000 q
	## pass, worth 50_000 * (-81_920_000_000 + 20_480_000_000) =
	## -3_072_000_000_000_000; both keys are paced and the pair ends with
	## the mercury at 550_000 and 450_000 q. The next run passes half of
	## what is left: the quotient 50_000, 25_000 q, worth 25_000 *
	## (-40_960_000_000 + 10_240_000_000) = -768_000_000_000_000.
	## The cells exchanged (a holds 400_000 and 648_576 q, b 600_000 and
	## 448_576 q): the mercury flows from b, so k1 is the water, a's
	## second key, and k2 the mercury: the water's giver is a's particle 1
	## and its receiver b's 3, the mercury's giver b's 2 and its receiver
	## a's 0; the same 50_000 q at the same worth. Break: let k1 be the
	## denser class alone, read the givers in the receiving cells, or
	## leave the level interface a candidate (g = 0).
	var sand_a: Array = [_liquid(H.MERCURY, [600_000]), _sand([448_576])]
	var sand_b: Array = [_liquid(H.MERCURY, [400_000]), _sand([648_576])]
	var s := _stand(true, sand_a, sand_b)
	var pair := _pair(s, true)
	var over_sand: Array = [_xpass(pair, s), _xpass(pair, s), _amounts(s), _cells(s), pair.paced.size(), _xran(_stand(true, sand_a, sand_b), true)]
	var over_sand_expected: Array = [
		[[XSHARE, -1, 0, 2, 3, 1, 100_000, 0, -3_604_480_000_000_000], 13], [NO_XCHOICE, 12], [500_000, 548_576, 500_000, 548_576], [5, 5, 6, 6], 0,
		[[5, 5, 6, 6], [500_000, 548_576, 500_000, 548_576], [0, 0, 0, 1], 0],
	]
	var water_a: Array = [_liquid(H.MERCURY, [600_000]), _liquid(H.WATER, [448_576])]
	var water_b: Array = [_liquid(H.MERCURY, [400_000]), _liquid(H.WATER, [648_576])]
	var t := _stand(true, water_a, water_b)
	var over_water: Array = [_xshares(t, true), _xran(t, true)]
	_form(t)
	over_water.append(_xshares(t, true))
	over_water.append(_xran(t, true))
	var over_water_expected: Array = [
		[XSHARE, 0, 2, 3, 1, 50_000, 0, -3_072_000_000_000_000, 1], [[5, 5, 6, 6], [550_000, 498_576, 450_000, 598_576], [0, 0, 0, 1], 0],
		[XSHARE, 0, 2, 3, 1, 25_000, 0, -768_000_000_000_000, 1], [[5, 5, 6, 6], [525_000, 523_576, 475_000, 573_576], [0, 0, 0, 1], 0],
	]
	var u := _stand(true, water_b, water_a)
	var exchanged: Array = [_xshares(u, true), _xran(u, true)]
	var exchanged_expected: Array = [
		[XSHARE, 1, 3, 2, 0, 50_000, 0, -3_072_000_000_000_000, 1], [[5, 5, 6, 6], [450_000, 598_576, 550_000, 498_576], [0, 0, 0, 1], 0],
	]
	var ok := over_sand == over_sand_expected and over_water == over_water_expected and exchanged == exchanged_expected
	var msg := "expected, for mercury of 600_000 q beside 400_000 q in full cells, over sand [two passes' [[kind, i, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav], valuations], the amounts, the cells, the keys paced, the run [cells, amounts, [moves, swaps and exchanges, shares, exchange shares], capped]] %s, over water [the builder's exchange share [kind, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav, valued], the run, the next run's exchange share, the next run] %s, and with the cells exchanged [the builder's exchange share, the run] %s; got %s, %s, %s" % [
		str(over_sand_expected), str(over_water_expected), str(exchanged_expected), str(over_sand), str(over_water), str(exchanged)]
	return H.result("xshare_horizontal_levels_an_interface", ok, msg)


static func _paced_row(s: LiquidState, horizontal: bool, first: int, second: int) -> Array:
	## One pair of a scene read for the pace: [the builder's exchange
	## share, taken (_xtake's choice), the keys paced after it, whether
	## the keys of particles first and second are paced, the exchange
	## shares the builder values on the pair after it, the exchange share
	## a pair formed anew would take (_xshares' kind and amount)].
	var pair := _pair(s, horizontal)
	var taken: Array = _xtake(pair, s)[0]
	var anew := _xshares(s, horizontal)
	return [
		taken, pair.paced.size(), pair.paced.has(pair.key_of(first)), pair.paced.has(pair.key_of(second)), _xbuilt(pair, s)[8], anew[0], anew[5],
	]


static func _test_xshare_paced_by_the_more_viscous() -> Dictionary:
	## S15 with S12 (design 6.7): an exchange share is paced by the more
	## viscous of its two substances, by S12's law on the amount, and both
	## keys are then marked paced, so that neither shares again in this
	## pair in this phase. Each exchange share is read from its builder
	## and taken (_xtake). S12's own law is read side by side, where S18
	## does not act (derived again with the plan's Task 9: the mercury's
	## two scenes were the vertical sorting scene, whose amount the cap
	## now holds; they are the last two rows here).
	## Mercury with water, the mercury k1: side by side, a holding mercury
	## of 600_000 q (index 0) and water of 448_576 q (1), b mercury of
	## 400_000 q (2) and water of 648_576 q (3). t = (600_000 - 400_000) /
	## 2 = 100_000; mercury's viscosity_q, 157_286, is not over
	## SHARE_PACE_Q, water's, 314_572, is: the more viscous paces, 100_000
	## * 157_286 / 314_572 = 50_000, half of t, worth
	## -3_072_000_000_000_000 (xshare_horizontal_levels_an_interface).
	## Both keys are marked: the builder then values none on that pair,
	## though a pair formed anew (the next phase's) would pass 25_000 q.
	## Water with mercury, the water k1: side by side, a holding water of
	## 648_576 q (index 0) and mercury of 400_000 q (1), b water of 448_576
	## q (2) and mercury of 600_000 q (3). The water passes to b and the
	## mercury back, t = (600_000 - 400_000) / 2 = 100_000, and half of it
	## passes, 50_000 q, worth -3_072_000_000_000_000: the pace is the more
	## viscous substance's whichever key is the first. A new pair would
	## pass 25_000 q.
	## Mercury with sand, side by side with the first row's amounts:
	## neither is paced (sand's viscosity_q is 0, shielded to 1): the
	## whole t = 100_000 passes, worth -3_604_480_000_000_000
	## (xshare_horizontal_levels_an_interface), and no key is marked; the
	## interface is then level, so neither that pair nor a new one values
	## another.
	## Two paced liquids, on the registry's table: water (class 16_384,
	## viscosity_q 314_572) of 600_000 q (index 0) and oil (class 13_107,
	## viscosity_q 734_003) of 448_576 q (1) beside water of 400_000 q (2)
	## and oil of 648_576 q (3). g = -2 * 3277 * 200_000 = -1_310_800_000,
	## h = 6554, t = 100_000; the more viscous is the oil: 100_000 *
	## 157_286 / 734_003 = 21_428 (21_428.5), worth 21_428 *
	## (-1_310_800_000 + 6554 * 21_428) = 21_428 * -1_170_360_888 =
	## -25_078_493_108_064 (the water's own fraction would pass 50_000).
	## Both keys are marked; a new pair's t is (578_572 - 421_428) / 2 =
	## 78_572, and 78_572 * 157_286 / 734_003 = 16_836 (16_836.8).
	## In a vertical pair S12's amount is then held to S18's cap, and
	## both keys are marked whatever S12 says. The sorting scene (a over
	## b: mercury 300_000 q and 748_576 q of the lighter over 500_000 and
	## 548_576 q), t = 300_000:
	##   - over water: S12's half, 150_000 q, held to 80_896 q, worth
	##     -25_437_078_028_288_000 (xshare_vertical_sorts); a new pair
	##     passes 80_896 q again;
	##   - over sand: S12 leaves the 300_000 q whole and the cap holds it
	##     to 142_384 q (sand is the medium, viscosity_q 0: g = 8899): g =
	##     -2 * 180_224 * 848_576 = -305_867_522_048, worth 142_384 *
	##     (-305_867_522_048 + 360_448 * 142_384) = 142_384 *
	##     -254_545_494_016 = -36_243_205_619_974_144; both keys are
	##     marked though neither liquid is paced by S12, and a new pair
	##     (157_616 q of mercury left above) passes 142_384 q again.
	## Break: pace by k1's substance, by the less viscous, or by the
	## denser; mark one key; mark where the pace is the whole in a
	## horizontal pair; or cap before S12's pace.
	var m := _stand(true, [_liquid(H.MERCURY, [600_000]), _liquid(H.WATER, [448_576])], [_liquid(H.MERCURY, [400_000]), _liquid(H.WATER, [648_576])])
	var w := _stand(true, [_liquid(H.WATER, [648_576]), _liquid(H.MERCURY, [400_000])], [_liquid(H.WATER, [448_576]), _liquid(H.MERCURY, [600_000])])
	var u := _stand(true, [_liquid(H.MERCURY, [600_000]), _sand([448_576])], [_liquid(H.MERCURY, [400_000]), _sand([648_576])])
	var sorting := _sorting_rows([H.WATER, LIQUID])
	var upright := _stand(false, sorting[0], sorting[1])
	var sorting_sand := _sorting_rows([H.SAND, SEDIMENT])
	var upright_sand := _stand(false, sorting_sand[0], sorting_sand[1])
	var p := _registry_props()
	var water := p.id_of("Water")
	var oil := p.id_of("Oil")
	var r := _registry_pair(p)
	L.lay(r, 5, water, LIQUID, [600_000])
	L.lay(r, 5, oil, LIQUID, [448_576])
	L.lay(r, 6, water, LIQUID, [400_000])
	L.lay(r, 6, oil, LIQUID, [648_576])
	_form(r)
	var table: Array = [
		m.substance_viscosity[H.MERCURY], m.substance_viscosity[H.WATER], m.substance_viscosity[H.SAND], p.viscosity_q[water], p.viscosity_q[oil],
		LiqSettlePotential.class_of(p.density_q[water]), LiqSettlePotential.class_of(p.density_q[oil]),
	]
	var table_expected: Array = [157_286, 314_572, 0, 314_572, 734_003, 16_384, 13_107]
	var got: Array = [
		_paced_row(m, true, 0, 1), _paced_row(w, true, 0, 1), _paced_row(u, true, 0, 1), _paced_row(r, true, 0, 1), _paced_row(upright, false, 0, 1),
		_paced_row(upright_sand, false, 0, 1),
	]
	var expected: Array = [
		[[XSHARE, -1, 0, 2, 3, 1, 50_000, 0, -3_072_000_000_000_000], 2, true, true, 0, XSHARE, 25_000],
		[[XSHARE, -1, 0, 2, 3, 1, 50_000, 0, -3_072_000_000_000_000], 2, true, true, 0, XSHARE, 25_000],
		[[XSHARE, -1, 0, 2, 3, 1, 100_000, 0, -3_604_480_000_000_000], 0, false, false, 0, NONE, 0],
		[[XSHARE, -1, 0, 2, 3, 1, 21_428, 0, -25_078_493_108_064], 2, true, true, 0, XSHARE, 16_836],
		[[XSHARE, -1, 0, 2, 3, 1, 80_896, 0, -25_437_078_028_288_000], 2, true, true, 0, XSHARE, 80_896],
		[[XSHARE, -1, 0, 2, 3, 1, 142_384, 0, -36_243_205_619_974_144], 2, true, true, 0, XSHARE, 142_384],
	]
	var ok := table == table_expected and got == expected
	var msg := "expected [viscosity_q of the fixture's mercury, water and sand and of the registry's water and oil, the registry's classes of water and oil] %s and, for mercury with water, water with mercury, mercury with sand and the registry's water with oil side by side, and for mercury over water and over sand in a vertical pair, [the builder's exchange share, taken [kind, i, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav], the keys paced, k1's key paced, k2's key paced, the exchange shares valued on that pair after, a new pair's exchange share's kind and amount] %s; got %s, %s" % [
		str(table_expected), str(expected), str(table), str(got)]
	return H.result("xshare_paced_by_the_more_viscous", ok, msg)


static func _test_xshare_only_when_nothing_lowers_compression() -> Dictionary:
	## S7 on the exchange share (design 6.5 and 6.7): it is taken only when
	## no candidate of the pass lowers compression, the best so far having
	## dcomp = 0; relief comes first, whatever the exchange would be worth.
	## A horizontal pair on a floor, a holding mercury of 400_000 q (index
	## 0) and water of 648_576 q (1) and 100_000 q (2), 100_000 q over a
	## cell; b mercury of 600_000 q (3) and water of 348_576 q (4), 100_000
	## q under.
	## The first pass. The least dcomp any candidate can have is -100_000 *
	## 100_000 = -10_000_000_000, a's excess gone and b not over, which
	## takes a net of exactly 100_000 q toward b. The water of 100_000 q
	## crossing whole is one: by the two-class slopes its dgrav is 100_000
	## * 16_384 * (-400_000 + 200_000) = -327_680_000_000_000. The
	## mercury's share of 100_000 q is the other, and it rises: 100_000 *
	## (400_000 * 188_416 + 2 * 221_184 * 100_000) =
	## 11_960_320_000_000_000. (The water's share is left to the whole
	## move by the remainder rule; each swap and exchange carries a net of
	## 48_576, 51_424 or -500_000 q.) So the move stands, fourteen valued:
	## five moves, three swaps, five exchanges and the mercury's share;
	## no exchange with change is formed behind the move, which lowers
	## compression (S7).
	## The exchange share that the fills would allow, water to b and
	## mercury back (g = -2 * 204_800 * (600_000 - 400_000) =
	## -81_920_000_000, t = 100_000, half of it 50_000 q, worth
	## -3_072_000_000_000_000, nearly ten times the move's descent), is
	## not valued in that pass: the builder forms none behind a choice
	## that lowers compression, and forms that one on a fresh choice over
	## the same pair.
	## The second pass. Both cells are exactly full, nothing lowers
	## compression, and the exchange share is taken: the water's giver is
	## a's largest, index 1, and its receiver b's smallest, index 2, the
	## particle that crossed (100_000 q; index 4 holds 348_576); the
	## mercury passes from 3 to 0; nineteen valued (five moves, three
	## swaps, six exchanges, four exchanges with change and the exchange
	## share). The four exchanges with change each have a receiver and
	## each rise, by the figure with g = 2 * 204_800 * 200_000 for mercury
	## to b (the mercury stands higher in b): a's mercury of 400_000 q to
	## b, and b's waters of 100_000 and 348_576 q to a for as much of a's
	## mercury, t * (g + h * t); b's mercury of 600_000 q to a, -600_000
	## * (g - h * 600_000) = 600_000 * 163_840_000_000, six times the
	## 100_000 q that would level the interface. The third pass values
	## the fourteen whole candidates and the same four exchanges with
	## change (the mercury then at 450_000 and 550_000 q; the two keys are
	## paced, so no exchange share), eighteen, and ends the pair: one
	## move and one exchange share. Break: offer the exchange shares
	## before relief is known, or value them in a pass that relieves.
	var rows_a: Array = [_liquid(H.MERCURY, [400_000]), _liquid(H.WATER, [648_576, 100_000])]
	var rows_b: Array = [_liquid(H.MERCURY, [600_000]), _liquid(H.WATER, [348_576])]
	var s := _stand(true, rows_a, rows_b)
	var pair := _pair(s, true)
	var relief := LiqSettleChoice.new()
	LiqSettleWhole.moves(pair, relief, true, false)
	var moved: Array = [relief.kind, relief.i, relief.dcomp, relief.dgrav, relief.valued]
	LiqSettleShare.exchange_shares(pair, s, relief, true)
	var gated: Array = [LiqSettle.gravity_open(pair), moved, [relief.kind, relief.i, relief.dcomp, relief.dgrav, relief.valued], _xbuilt(pair, s)]
	var gated_expected: Array = [
		true, [MOVE_AB, 2, -10_000_000_000, -327_680_000_000_000, 5], [MOVE_AB, 2, -10_000_000_000, -327_680_000_000_000, 5],
		[XSHARE, 1, 4, 3, 0, 50_000, 0, -3_072_000_000_000_000, 1],
	]
	var passes: Array = [_shares(s, true), _xpass(pair, s), _xpass(pair, s), _xpass(pair, s), _amounts(s), _cells(s)]
	var passes_expected: Array = [
		[SHARE, 0, 3, 100_000, -10_000_000_000, 11_960_320_000_000_000, 1], [[MOVE_AB, 2, -1, -1, -1, -1, 0, -10_000_000_000, -327_680_000_000_000], 14],
		[[XSHARE, -1, 1, 2, 3, 0, 50_000, 0, -3_072_000_000_000_000], 19], [NO_XCHOICE, 18], [450_000, 598_576, 150_000, 550_000, 348_576],
		[5, 5, 6, 6, 6],
	]
	var ran := _xran(_stand(true, rows_a, rows_b), true)
	var ran_expected: Array = [[5, 5, 6, 6, 6], [450_000, 598_576, 150_000, 550_000, 348_576], [1, 0, 0, 1], 0]
	var gate: Array = [_lines("static func exchange_shares(", "\\bbest\\.dcomp != 0\\b")]
	var gate_expected: Array = [1]
	var ok := gated == gated_expected and passes == passes_expected and ran == ran_expected and gate == gate_expected
	var msg := "expected, for a over by a particle of water beside b under by as much, the mercury standing higher in b, [the guard open, the best move [kind, i, dcomp, dgrav, valued], the same choice after the exchange shares' builder was asked behind it, the builder's exchange share on a fresh choice [kind, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav, valued]] %s, [the builder's share, three passes' [[kind, i, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav], valuations], the amounts, the cells] %s, the run [cells, amounts, [moves, swaps and exchanges, shares, exchange shares], capped] %s and the builder's one line reading the best so far %s; got %s, %s, %s, %s" % [
		str(gated_expected), str(passes_expected), str(ran_expected), str(gate_expected), str(gated), str(passes), str(ran), str(gate)]
	return H.result("xshare_only_when_nothing_lowers_compression", ok, msg)


static func _test_xshare_not_in_loud_pair() -> Dictionary:
	## S5 and N5 on the exchange share (design 6.3, 6.7 and 7.3; ruling
	## R182): there is none in a loud pair, and none in a pass the gravity
	## guard closed, which the builder gates itself.
	## Loud. The sorting scene (xshare_vertical_sorts) with b's water at
	## vel_x = 16_384, the quiet speed: no exchange share is valued, and
	## the pass values six candidates, the four moves and the two swaps
	## (no exchange in a loud pair), none of which relieves: nothing is
	## taken. One quantum slower the pair is quiet: the builder forms the
	## exchange share of 80_896 q, and the run of the pair takes it (the
	## exchange with change that is under it waits for its pace, no credit
	## being laid: xshare_vertical_sorts; derived again with the plan's
	## Task 9, before which the run took that exchange with change).
	## Closed. Heavy (class 2^20 - 1 = 1_048_575, viscosity_q mercury's;
	## _heavy_pair; the fields left 0, the lists alone built: on the floor
	## no particle is in flight) of 600_000 q (index 0) and water of
	## 448_576 q (1) beside Heavy of 400_000 q (2) and water of 648_576 q
	## (3), both cells exactly full. The guard: the largest amount is
	## 648_576 q; (1_048_575 * 648_576 >> 20) + 1 = 648_576, times
	## (1_048_576 + 1_048_576 + 648_576) = 2_745_728, is 1_780_813_283_328,
	## at least 2^40 = 1_099_511_627_776: closed. The interface stands
	## 200_000 q higher in a and the exchange share would level it, but
	## the pass forms no gravity: none is valued, six candidates are (the
	## moves and the swaps, each putting a cell over), nothing is taken and
	## one pass is counted closed. The same amounts of mercury are an open
	## pair ((221_184 * 648_576 >> 20) + 1 = 136_810, times 2_745_728, is
	## 375_643_047_680, under 2^40) and pass 50_000 q
	## (xshare_horizontal_levels_an_interface). Break: leave the loud gate
	## or the closed pass's gate out of the builder, or to its caller.
	var rows := _sorting_rows([H.WATER, LIQUID])
	var loud := _stand(false, rows[0], rows[1], [[3, W_VEL_X, QUIET]])
	var loud_pair := _pair(loud, false)
	var quiet := _stand(false, rows[0], rows[1], [[3, W_VEL_X, QUIET - 1]])
	var quiet_pair := _pair(quiet, false)
	var speeds: Array = [
		loud_pair.loud, _xbuilt(loud_pair, loud), _xpass(loud_pair, loud), _xran(loud, false), quiet_pair.loud, _xbuilt(quiet_pair, quiet),
		_xran(quiet, false),
	]
	var still: Array = [[4, 4, 7, 7], [300_000, 748_576, 500_000, 548_576], [0, 0, 0, 0], 0]
	var speeds_expected: Array = [
		true, NO_XSHARE, [NO_XCHOICE, 6], still, false, [XSHARE, 0, 2, 3, 1, 80_896, 0, -25_437_078_028_288_000, 1],
		[[4, 4, 7, 7], [219_104, 829_472, 580_896, 467_680], [0, 0, 0, 1], 0],
	]
	var h := _heavy_pair()
	var heavy := h.sub_cap - 1
	_lay_rows(h, true, [_liquid(heavy, [600_000]), _liquid(H.WATER, [448_576])], [_liquid(heavy, [400_000]), _liquid(H.WATER, [648_576])], [])
	LiqCellLists.run(h)
	var heavy_pair := _pair(h, true)
	var tally := LiqSettleTally.new()
	var closed: Array = [Array(heavy_pair.rho), LiqSettle.gravity_open(heavy_pair), _xbuilt(heavy_pair, h), _xpass(heavy_pair, h)]
	LiqSettle.run_pair(h, 5, 6, true, 0, tally)
	closed.append([_amounts(h), tally.taken[XSHARE], tally.passes_closed])
	var m := _stand(true, [_liquid(H.MERCURY, [600_000]), _liquid(H.WATER, [448_576])], [_liquid(H.MERCURY, [400_000]), _liquid(H.WATER, [648_576])])
	closed.append([LiqSettle.gravity_open(_pair(m, true)), _xshares(m, true)])
	var closed_expected: Array = [
		[1_048_575, 16_384], false, NO_XSHARE, [NO_XCHOICE, 6], [[600_000, 448_576, 400_000, 648_576], 0, 1],
		[true, [XSHARE, 0, 2, 3, 1, 50_000, 0, -3_072_000_000_000_000, 1]],
	]
	var gates: Array = [_lines("static func exchange_shares(", "\\bif pair\\.loud or not gravity or\\b")]
	var gates_expected: Array = [1]
	var ok := speeds == speeds_expected and closed == closed_expected and gates == gates_expected
	var msg := "expected, for the sorting scene with b's water at the quiet speed and one quantum slower, [loud, the builder's exchange share [kind, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav, valued], the pass, the run [cells, amounts, [moves, swaps and exchanges, shares, exchange shares], capped]] and [loud, the builder's exchange share, the run] %s; for Heavy of 600_000 q and water beside Heavy of 400_000 q and water [rho, the guard open, the builder's exchange share, the pass, [the amounts after a run, the exchange shares taken, the passes closed], the same amounts of mercury [the guard open, the builder's exchange share]] %s; and the builder's own gate in one line %s; got %s, %s, %s" % [
		str(speeds_expected), str(closed_expected), str(gates_expected), str(speeds), str(closed), str(gates)]
	return H.result("xshare_not_in_loud_pair", ok, msg)


static func _test_xshare_range_quotient() -> Dictionary:
	## The range row of N7 (design 7.3; exact T3): the exchange share's
	## words. E(1) and E(2) are gravity changes of one and two quanta and
	## g is E(1) - h: each is under 2^55 = 36_028_797_018_963_968 in
	## magnitude (fits_55: 2^55 - 1 fits either way, 2^55 does not). h = 2
	## * |rho(k1) - rho(k2)| is positive and under 2^21 = 2_097_152
	## (xshare_h_fits: 1 and 2^21 - 1 fit; 0, 2^21 and -2 do not), so 2 * h
	## is under 2^22: the largest a table gives is 2 * (1_048_575 - 2) =
	## 2_097_146, the two ends of N8's range.
	## At the top of the stage's words: a vertical pair of the two end
	## classes, rho = [1_048_575, 2], a holding 2_147_483_645 q of the
	## denser and 2 q of the lighter, the largest fill a word holds, over
	## b's 2 q of the lighter. The slope of the denser in a is 1_048_575 *
	## (2_097_152 + 4_294_967_290) + 2 * 2 * 2 = 4_505_794_347_270_158,
	## under 2^53 (N4), and by the header's exchange figure g = -2 *
	## 1_048_573 * (1_048_576 + 2_147_483_645) = -4_505_785_753_141_266
	## (2^52.0), h = 2_097_146, E(1) = g + h = -4_505_785_751_044_120 and
	## E(2) = 2 * g + 4 * h = -9_011_571_497_893_948, past 2^53 and under
	## 2^55; both forms give the same g and h.
	## The quotient -g / (2 * h) is compared with t_max as |g| >= 2 * h *
	## t_max before it is formed, so that what is divided has a quotient
	## under t_max, at most 2^20: a word (the product is under 2^22 *
	## 2^20). At the top pair the quotient would be 1_074_266_110 and the
	## amount is t_max. With h = 2_097_146 and t_max = FRAC_ONE the product
	## is 4_398_033_928_192: g = -4_398_033_928_192 gives t_max, 1_048_576,
	## and one quantum less of |g| gives 1_048_575, the quotient. With g =
	## -(2^55 - 1) and h = 1 the quotient, 2^54 - 1, is no word and is
	## never formed: the amount is t_max, 1_048_576, or 0 for a t_max of
	## 0. Break: divide before the comparison, compare with > (the
	## quotient at the edge is t_max either way, but one past the range
	## the division would be formed), let fits_55 take 2^55, or let
	## xshare_h_fits take 0 (a division by 0) or 2^21.
	var fits: Array = [
		LiqSettlePotential.fits_55(TWO_55 - 1), LiqSettlePotential.fits_55(TWO_55), LiqSettlePotential.fits_55(1 - TWO_55),
		LiqSettlePotential.fits_55(-TWO_55), LiqSettlePotential.xshare_h_fits(1), LiqSettlePotential.xshare_h_fits(2_097_146),
		LiqSettlePotential.xshare_h_fits(TWO_21 - 1), LiqSettlePotential.xshare_h_fits(TWO_21), LiqSettlePotential.xshare_h_fits(0),
		LiqSettlePotential.xshare_h_fits(-2),
	]
	var fits_expected: Array = [true, false, true, false, true, true, true, false, false, false]
	var top: Array = _both_forms([1_048_575, 2], [WORD_MAX - 2, 2], [0, 2], 0, 1, FRAC_ONE)
	top.append(LiqSettlePotential.slope(PackedInt64Array([1_048_575, 2]), PackedInt64Array([WORD_MAX - 2, 2]), 0, FRAC_ONE))
	var top_expected: Array = [
		[-4_505_785_753_141_266, 2_097_146], [-4_505_785_753_141_266, 2_097_146], -4_505_785_751_044_120, -9_011_571_497_893_948,
		4_505_794_347_270_158,
	]
	var edge := 2 * 2_097_146 * FRAC_ONE
	var amounts: Array = [
		edge, LiqSettlePotential.xshare_amount(-4_505_785_753_141_266, 2_097_146, FRAC_ONE), LiqSettlePotential.xshare_amount(-edge, 2_097_146, FRAC_ONE),
		LiqSettlePotential.xshare_amount(1 - edge, 2_097_146, FRAC_ONE), LiqSettlePotential.xshare_amount(1 - TWO_55, 1, FRAC_ONE),
		LiqSettlePotential.xshare_amount(1 - TWO_55, 1, 0), LiqSettlePotential.xshare_amount(-4_194_292, 2_097_146, FRAC_ONE),
		LiqSettlePotential.xshare_amount(-4_194_291, 2_097_146, FRAC_ONE),
	]
	var amounts_expected: Array = [4_398_033_928_192, 1_048_576, 1_048_576, 1_048_575, 1_048_576, 0, 1, 0]
	var asserting: Array = [
		_lines("static func xshare_gh(", "\\bassert\\(fits_55\\(e1\\) and fits_55\\(e2\\)", POTENTIAL_SOURCE),
		_lines("static func xshare_gh(", "\\bassert\\(fits_55\\(g\\) and xshare_h_fits\\(h\\)", POTENTIAL_SOURCE),
		_lines("static func xshare_gh_closed(", "\\bassert\\(fits_55\\(g\\) and xshare_h_fits\\(h\\)", POTENTIAL_SOURCE),
		_lines("static func xshare_amount(", "\\bassert\\(fits_55\\(g\\) and xshare_h_fits\\(h\\)", POTENTIAL_SOURCE),
		_lines("static func xshare_amount(", "\\bassert\\(t_max >= 0 and t_max <= FRAC_ONE\\b", POTENTIAL_SOURCE),
		_lines("static func xshare_amount(", "\\bif -g >= twice \\* t_max:", POTENTIAL_SOURCE),
		_lines("static func xshare_gh(", "\\bassert\\(k1 != k2\\b", POTENTIAL_SOURCE),
		_lines("static func xshare_gh_closed(", "\\bassert\\(k1 != k2\\b", POTENTIAL_SOURCE),
	]
	var asserting_expected: Array = [1, 1, 1, 1, 1, 1, 1, 1]
	var ok := fits == fits_expected and top == top_expected and amounts == amounts_expected and asserting == asserting_expected
	var msg := "expected fits_55 of [2^55 - 1, 2^55, 1 - 2^55, -2^55] and xshare_h_fits of [1, 2_097_146, 2^21 - 1, 2^21, 0, -2] = %s, at the top pair [[g, h] as built, [g, h] in closed form, E(1), E(2), the denser class's slope in a] %s, [2 * h * t_max at the top, xshare_amount at the top pair's g, at -2 * h * t_max, one quantum short of it, at g = 1 - 2^55 with h = 1 for t_max 2^20 and for t_max 0, at g = -2 * h and one quantum short of it] %s, and one line each for [the bound of E(1) and E(2), of g and h as built, in closed form and where the amount is formed, t_max's range, the comparison before the division, two different classes in both forms] %s; got %s, %s, %s, %s" % [
		str(fits_expected), str(top_expected), str(amounts_expected), str(asserting_expected), str(fits), str(top), str(amounts), str(asserting)]
	return H.result("xshare_range_quotient", ok, msg)


static func _two_waters(mercury_a: int, water_a: int, mercury_b: int, water_b: int, salted_first_a: bool, salted_first_b: bool) -> Array:
	## The horizontal fixture with mercury (index 0) and two keys of water
	## in a (1, 2), plain water and water that carries ash, each of
	## water_a q, and the same in b (3, and 4, 5) with mercury_b and
	## water_b q; the salted water is laid before the plain one where its
	## flag says so. Returns the exchange shares' builder's row
	## (_xshares).
	var salted_a := 1 if salted_first_a else 2
	var salted_b := 4 if salted_first_b else 5
	var s := _stand(true, [_liquid(H.MERCURY, [mercury_a]), _liquid(H.WATER, [water_a, water_a])],
		[_liquid(H.MERCURY, [mercury_b]), _liquid(H.WATER, [water_b, water_b])], [[salted_a, W_SOLUTE_A, H.ASH], [salted_b, W_SOLUTE_A, H.ASH]])
	return _xshares(s, true)


static func _test_xshare_keys_order_and_ties() -> Dictionary:
	## S15's keys (design 6.7): two keys of different classes, each held
	## by taking-part particles in both cells; k1 in the order of its
	## first particle in a and, for each k1, k2 in the order of its first
	## particle in b; the least value stands and a tie stays with the
	## first (S7). Two keys of one class never exchange.
	## Ties, by two keys of water (plain, and carrying ash) of equal
	## amounts beside mercury, in full cells side by side.
	## k1's order. a holds mercury of 400_000 q (index 0) and two waters
	## of 324_288 q (1, 2), b mercury of 600_000 q (3) and two waters of
	## 224_288 q (4, 5): the mercury stands higher in b, so a water passes
	## to b and the mercury back, t = 100_000 held by no limit (t_max =
	## min(324_288, 600_000, FRAC_ONE - 224_288, FRAC_ONE - 400_000)), half
	## of it, 50_000 q, worth -3_072_000_000_000_000 for either water (the
	## class sums are those of xshare_horizontal_levels_an_interface).
	## Two candidates are valued and tie; the first stands, the key whose
	## first particle comes first in a: with the plain water laid first,
	## index 1 gives to b's plain water, 4; with the salted laid first in
	## a, index 1 is the salted and gives to b's salted, 5. The two waters
	## are of one class and are never k1 and k2 to each other.
	## k2's order. a holds mercury of 600_000 q and two waters of 224_288
	## q, b mercury of 400_000 q and two waters of 324_288 q: the mercury
	## passes to b and a water back, the two waters tying as k2. The first
	## in b's order stands: with the plain laid first in b, b's index 4
	## gives to a's plain water, 1; with the salted laid first in b, index
	## 4 is the salted and gives to a's salted, 2.
	## The least, though valued later: three classes side by side in full
	## cells, a holding mercury of 400_000 q (index 0), sand of 300_000 q
	## (1) and water of 348_576 q (2), b mercury of 400_000 q (3), sand of
	## 200_000 q (4) and water of 448_576 q (5). By the closed form the
	## mercury's slopes differ by the sand and the water it lifts, D_b(m)
	## - D_a(m) = 2 * 40_960 * (200_000 - 300_000) + 2 * 16_384 * (448_576 -
	## 348_576) = -4_915_200_000; the sand's by the same figure (2 * 40_960
	## * (600_000 - 700_000) + 2 * 16_384 * 100_000); the water's are equal
	## (both cells full). Mercury to b for water back is valued first: g =
	## -4_915_200_000, h = 409_600, the quotient 6000, half of it 3000 q,
	## worth 3000 * (-4_915_200_000 + 1_228_800_000) = -11_059_200_000_000.
	## Mercury for sand has g = 0. Sand to b for water back: the same g,
	## h = 2 * 24_576 = 49_152, the quotient 50_000, half of it 25_000 q
	## (water paces), worth 25_000 * (-4_915_200_000 + 1_228_800_000) =
	## -92_160_000_000_000: it is strictly under the first and stands,
	## sand from 1 to 4 and water from 5 to 2. The other four orders have
	## g >= 0. Two valued. Break: take the first exchange share under (0,
	## 0), order k1 by b or k2 by a, walk a cell from its last particle,
	## or exchange two keys of one class.
	var ties: Array = [
		_two_waters(400_000, 324_288, 600_000, 224_288, false, false), _two_waters(400_000, 324_288, 600_000, 224_288, true, false),
		_two_waters(600_000, 224_288, 400_000, 324_288, false, false), _two_waters(600_000, 224_288, 400_000, 324_288, false, true),
	]
	var ties_expected: Array = [
		[XSHARE, 1, 4, 3, 0, 50_000, 0, -3_072_000_000_000_000, 2], [XSHARE, 1, 5, 3, 0, 50_000, 0, -3_072_000_000_000_000, 2],
		[XSHARE, 0, 3, 4, 1, 50_000, 0, -3_072_000_000_000_000, 2], [XSHARE, 0, 3, 4, 2, 50_000, 0, -3_072_000_000_000_000, 2],
	]
	var s := _stand(true, [_liquid(H.MERCURY, [400_000]), _sand([300_000]), _liquid(H.WATER, [348_576])],
		[_liquid(H.MERCURY, [400_000]), _sand([200_000]), _liquid(H.WATER, [448_576])])
	var pair := _pair(s, true)
	var least: Array = [
		Array(pair.rho), Array(LiqSettlePotential.xshare_gh(pair.rho, pair.sums_a, pair.sums_b, 0, 2, 0)),
		Array(LiqSettlePotential.xshare_gh(pair.rho, pair.sums_a, pair.sums_b, 0, 1, 0)),
		Array(LiqSettlePotential.xshare_gh(pair.rho, pair.sums_a, pair.sums_b, 1, 2, 0)),
		LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, 0, 3000, 2, -3000, 0), _xbuilt(pair, s),
	]
	var least_expected: Array = [
		[221_184, 40_960, 16_384], [-4_915_200_000, 409_600], [0, 360_448], [-4_915_200_000, 49_152], -11_059_200_000_000,
		[XSHARE, 1, 4, 5, 2, 25_000, 0, -92_160_000_000_000, 2],
	]
	var ok := ties == ties_expected and least == least_expected
	var msg := "expected the builder's exchange share [kind, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav, valued] for two tying waters as k1 with the plain and then the salted laid first in a, and as k2 with the plain and then the salted laid first in b %s, and for mercury, sand and water side by side [rho, [g, h] of mercury for water, of mercury for sand, of sand for water, the worth of mercury for water at 3000 q, the builder's exchange share] %s; got %s, %s" % [
		str(ties_expected), str(least_expected), str(ties), str(least)]
	return H.result("xshare_keys_order_and_ties", ok, msg)


static func _test_xshare_keys_nesting() -> Dictionary:
	## S15's nesting of the two walks (design 6.7: k1 in the order of its
	## first particle in a, "and for each k1", k2 in the order of its
	## first particle in b), held by a scene (the scene of the review of
	## the plan's Task 7; the plan's Task 9). The nesting shows in a tie
	## between two exchange shares that differ in both keys, which takes
	## three classes. A horizontal pair, both cells exactly full, so S18's
	## pace does not touch it; the builder alone is read (the stage's
	## first pass takes an exchange with change on this pair). a holds
	## three sand particles of 8800 q (indices 0 to 2), mercury of 500_000
	## q (3), plain water of 261_088 q (4) and water that carries ash of
	## 261_088 q (5); b sand of 150 q (6), mercury of 494_350 q (7), plain
	## water of 5000 q (8) and water that carries ash of 549_076 q (9);
	## rho = [221_184, 40_960, 16_384]. The mercury stands 5650 q higher in
	## a and the sand 26_250 q, and the water's slopes are equal (each
	## cell is full to the water's top).
	##   - Mercury for either water: g = -(409_600 * 5650 + 49_152 *
	##     26_250) = -(2_314_240_000 + 1_290_240_000) = -3_604_480_000 (the
	##     mercury's slope falls by twice its own 5650 q at 221_184, by
	##     twice the sand's 26_250 q at 40_960 and rises by twice the
	##     water's 31_900 q at 16_384), h = 409_600, the quotient 4400; with
	##     the plain water t_max is 5000 (b's giver), with the salted
	##     500_000: 4400 either way, water's half of it 2200 q, worth 2200
	##     * (-3_604_480_000 + 409_600 * 2200) = 2200 * -2_703_360_000 =
	##     -5_947_392_000_000.
	##   - Sand for water: g = -3_604_480_000 + 360_448 * 5650 =
	##     -1_567_948_800, h = 49_152, the quotient 15_950. With the plain
	##     water t_max is 5000 (b's giver): 2500 q pass, worth 2500 *
	##     (-1_567_948_800 + 122_880_000) = -3_612_672_000_000. With the
	##     salted water t_max is 8800 (a's sand): 4400 q pass, worth 4400 *
	##     (-1_567_948_800 + 49_152 * 4400) = 4400 * -1_351_680_000 =
	##     -5_947_392_000_000, the mercury's figure to the quantum.
	##   - Mercury for sand has t_max 150 (b's sand): none. Every other
	##     order has g > 0.
	## With k1 outer the sand's two are valued first (a's first key), the
	## second of them standing, and the mercury's two tie with it and do
	## not stand: sand for salted water, giver 0 (the first of a's equal
	## sands) to b's sand 6, and b's salted water 9 to a's 5, four valued.
	## With k2 outer the plain water's two would be valued first and the
	## mercury for plain water stand, 3 to 7 and 8 to 4, 2200 q. Break:
	## nest the walks the other way, or walk b's keys in a's order.
	var sand: Array[int] = [8800, 8800, 8800]
	var rows_a: Array = [_sand(sand), _liquid(H.MERCURY, [500_000]), _liquid(H.WATER, [261_088, 261_088])]
	var rows_b: Array = [_sand([150]), _liquid(H.MERCURY, [494_350]), _liquid(H.WATER, [5000, 549_076])]
	var s := _stand(true, rows_a, rows_b, [[5, W_SOLUTE_A, H.ASH], [9, W_SOLUTE_A, H.ASH]])
	var pair := _pair(s, true)
	var got: Array = [
		Array(pair.rho), _fills(s, true), pair.sink == null, pair.key_of(4) == pair.key_of(8), pair.key_of(5) == pair.key_of(9),
		pair.key_of(4) != pair.key_of(5), Array(LiqSettlePotential.xshare_gh(pair.rho, pair.sums_a, pair.sums_b, 0, 2, 0)),
		Array(LiqSettlePotential.xshare_gh(pair.rho, pair.sums_a, pair.sums_b, 1, 2, 0)), _xbuilt(pair, s),
	]
	var expected: Array = [
		[221_184, 40_960, 16_384], [FRAC_ONE, FRAC_ONE], true, true, true, true, [-3_604_480_000, 409_600], [-1_567_948_800, 49_152],
		[XSHARE, 0, 6, 9, 5, 4400, 0, -5_947_392_000_000, 4],
	]
	var ok := got == expected
	var msg := "expected, for sand, mercury and two keys of water side by side, [rho, the fills, no pace, the plain key in 4 and 8, the salted in 5 and 9, the two keys differ, [g, h] of mercury for water, of sand for water, the builder's exchange share [kind, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav, valued]] %s; got %s" % [
		str(expected), str(got)]
	return H.result("xshare_keys_nesting", ok, msg)


static func _test_xshare_dead_giver_absent() -> Dictionary:
	## An exchange share may leave a giver dead, and a dead particle is
	## absent from every later pass (design 6.6's S14, 6.7; the plan's
	## Review Focus; rulings R183 and R184; the note carried from the
	## review of the plan's Task 6). Unlike a share (S10), whose whole
	## amount ties with the whole move and loses to it, an exchange share
	## of t_max equal to a giver's whole amount has no move, swap or
	## exchange beside it where the cells are full.
	## Over sand, neither substance paced: a over b, a holding mercury of
	## 100_000 q (index 0, energy 900) and sand of 948_576 q (1), b
	## mercury of 500_000 q (2) and sand of 548_576 q (3), both exactly
	## full. t_max = min(100_000, 548_576, FRAC_ONE - 500_000, FRAC_ONE -
	## 948_576) = 100_000, the mercury giver's whole amount; g = -2 *
	## 180_224 * (1_048_576 + 100_000 - 500_000) = -360_448 * 648_576 =
	## -233_777_922_048 and the quotient is 324_288; S12 leaves the amount
	## whole and S18's cap for mercury and sand, 142_384 q, is past it, so
	## t = 100_000, worth 100_000 * (-233_777_922_048 + 36_044_800_000) =
	## -19_773_312_204_800_000. (Derived again with the plan's Task 9: the
	## scene was the sorting scene, whose mercury of 300_000 q the cap no
	## longer lets pass whole; in a vertical pair an exchange share leaves
	## a giver dead only when the giver holds no more than the cap.)
	## It is read from the builder and taken (_xtake; one valued). The
	## exchange with change of that particle is the same two transfers at
	## the same value, the mercury crossing alive, and stands before the
	## exchange share in S7's order when it is due; here the mercury's
	## credit is 300, it gains 8899 and is not due, so the stage's own
	## pass takes the exchange share as well (thirteen valued: four
	## moves, two swaps, four exchanges, the two exchanges with change,
	## the mercury's waiting and b's mercury's a rise, and the exchange
	## share). Applied, particle 0 holds 0 q and nothing else of its own
	## (all its energy passes with its whole amount), a's sand holds
	## FRAC_ONE, b 600_000 and 448_576 q. The dead giver is absent: a's
	## order is its sand alone; the classes of the pair are both live still
	## (the mercury in b: the pair's classes cannot change, R184), sums_a =
	## [0, 1_048_576] and sums_b = [600_000, 448_576]; and the pair that
	## stood through the exchange share reads what a pair formed anew on
	## the state reads. Both keys are marked (the pair is vertical: S18).
	## The second pass values seven candidates (a's sand
	## down; b's two up; the one swap, sand for mercury; two exchanges, a's
	## sand for b's mercury and b's mercury for a's sand, b's sand finding
	## no mercury in a; and the exchange with change of b's mercury,
	## 600_000 q up for as much of a's sand, which b's 448_576 q has the
	## room for to the quantum: a rise), no share (the sand's key is
	## paced; on a pair formed anew a's sand is at the ceiling and the
	## fills are level) and no exchange share (the mercury
	## is held in b alone), and takes none: each carries a net into a full
	## cell. A stage that still read the dead particle would find mercury's
	## key in both cells. The next run takes nothing, and every word of the
	## dead particle but its amount and its energy is as it was laid, its
	## credit among them: a dead particle is no particle of the upper
	## cell, so S18's reset at that run's end passes it by.
	## A dead particle is no receiver. Side by side, a holding a dead
	## mercury particle (index 0), mercury of 400_000 q (1) and sand of
	## 648_576 q (2), b mercury of 600_000 q (3) and sand of 448_576 q (4).
	## The mercury stands higher in b: sand passes to b and mercury back,
	## 100_000 q (unpaced), worth -3_604_480_000_000_000, and the
	## mercury's receiver in a is its smallest live particle, index 1, not
	## the dead one, which a scan for the smallest amount would name and
	## raise from the dead. Break: read a giver, a receiver or a key's
	## presence over a cell's list without the test of the amount, or let
	## a class with a dead giver leave one reader of the pair's classes
	## and not another.
	var rows: Array = [[_liquid(H.MERCURY, [100_000]), _sand([948_576])], [_liquid(H.MERCURY, [500_000]), _sand([548_576])]]
	var laid: Array = [[0, W_ENERGY, 900], [0, W_VEL_X, 50], [0, W_SINK_CREDIT, 300]]
	var s := _stand(false, rows[0], rows[1], laid)
	var kept_before := _words(s, 0, KEPT)
	var fresh := _stand(false, rows[0], rows[1], laid)
	var staged := _xpass(_pair(fresh, false), fresh)
	var pair := _pair(s, false)
	var first := _xtake(pair, s)
	var anew := _pair(s, false)
	var second_anew := LiqSettle.choose(anew, s, false)
	var stood: Array = [
		first, _amounts(s), s.particle(0, W_ENERGY), s.particle(2, W_ENERGY), _standing(pair), _standing(pair) == _standing(anew), pair.paced.size(),
		_built(pair, s), _xbuilt(pair, s),
	]
	var second := _xpass(pair, s)
	stood.append(second)
	stood.append([second_anew.kind, second_anew.valued])
	stood.append(_xran(s, false))
	stood.append(_words(s, 0, KEPT) == kept_before)
	stood.append(staged)
	stood.append(_amounts(fresh))
	var taken: Array = [XSHARE, -1, 0, 2, 3, 1, 100_000, 0, -19_773_312_204_800_000]
	var stood_expected: Array = [
		[taken, 1], [0, FRAC_ONE, 600_000, 448_576], 0, 900,
		[[221_184, 40_960], [0, FRAC_ONE], [600_000, 448_576], FRAC_ONE, FRAC_ONE, [1], [2, 3], true, true, true], true, 2, NO_SHARE, NO_XSHARE,
		[NO_XCHOICE, 7], [NONE, 7], [[4, 4, 7, 7], [0, FRAC_ONE, 600_000, 448_576], [0, 0, 0, 0], 0], true, [taken, 13],
		[0, FRAC_ONE, 600_000, 448_576],
	]
	var d := _stand(true, [_liquid(H.MERCURY, [0, 400_000]), _sand([648_576])], [_liquid(H.MERCURY, [600_000]), _sand([448_576])])
	var dead_before := d.particles.slice(0, LiquidConstants.PARTICLE_WORDS)
	var receiver: Array = [_xshares(d, true), _xran(d, true), d.particles.slice(0, LiquidConstants.PARTICLE_WORDS) == dead_before]
	var receiver_expected: Array = [
		[XSHARE, 2, 4, 3, 1, 100_000, 0, -3_604_480_000_000_000, 1], [[5, 5, 5, 6, 6], [0, 500_000, 548_576, 500_000, 548_576], [0, 0, 0, 1], 0], true,
	]
	var ok := stood == stood_expected and receiver == receiver_expected
	var msg := "expected, for mercury of 100_000 q and sand over mercury of 500_000 q and sand, [the builder's exchange share, taken [[kind, i, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav], the exchange shares valued], the amounts, the dead giver's energy, its receiver's, the pair as it stands [rho, sums_a, sums_b, fill_a, fill_b, members of a, of b, the guard open, the pair paced by S18, the classes live], the same as a pair formed anew, the keys paced, the builder's share, the builder's exchange share, the second pass, a new pair's pass [kind, valuations], the next run [cells, amounts, [moves, swaps and exchanges, shares, exchange shares], capped], the dead giver's other words kept, the stage's own first pass on a fresh scene [the choice, valuations], the amounts after it] %s, and with a dead mercury particle first in a [the builder's exchange share, the run, the dead particle's words kept] %s; got %s, %s" % [
		str(stood_expected), str(receiver_expected), str(stood), str(receiver)]
	return H.result("xshare_dead_giver_absent", ok, msg)


static func _test_xshare_out_particles_absent() -> Dictionary:
	## S4 on the exchange share (design 6.3 and 6.7): each key is held by
	## taking-part particles in both cells, and an out particle neither
	## gives nor receives. A horizontal pair on a floor, both cells
	## exactly full, a holding water of 600_000 q (index 0) and steam of
	## 448_576 q (1), b water of 400_000 q (2) and steam of 648_576 q (3):
	## rho = [16_384, 9]. The steam is gas beside liquid, out. Were it a
	## candidate, the water would pass to b and the steam back: by the
	## header's exchange figure g = -2 * 16_375 * (600_000 - 400_000) =
	## -6_550_000_000 and h = 32_750, the quotient 100_000, half of it
	## 50_000 q (steam's viscosity_q is 0; water paces). No taking-part
	## particle holds the steam's key, so no exchange share is formed; the
	## water's share has an optimum of 0 (the fills are level) and its two
	## moves put a cell over (two valued; no swap, no exchange): nothing
	## is taken, no word changes and no flag is set.
	## An out particle stands in its cell's order: it is its key's first
	## particle for the order of the keys, as for the shares
	## (share_out_particles_absent), though it gives nothing and is no
	## key's largest. A vertical pair, two keys of mercury and water.
	## Stage 3 reads a holding plain mercury of 50_000 q (index 0) over
	## b's plain mercury of 200_000 q (1) and 200_000 q that carry ash
	## (2): both cells AIR and b with room, so particle 0 is in flight,
	## out. After stage 3 there arrive in a mercury of 700_000 q that
	## carries ash (3), plain mercury of 700_000 q (4) and water of 700_000
	## q (5), and in b water of 600_000 q (6); by stage 3's fill of b,
	## 400_000 q, none of a's three fits, so each is carried and takes
	## part. The builder alone, on a fresh choice (a is over a cell, so in
	## a pass relief would come first; the guard is open: (221_184 *
	## 700_000 >> 20) + 1 = 147_657, times 1_048_576 + 2_150_000 + 700_000,
	## is 575_652_036_432, under 2^40). Mercury down and water up, for
	## either key of mercury: a's mercury is 1_450_000 q and b's 400_000,
	## so g = -2 * 204_800 * (1_048_576 + 1_450_000 - 400_000) =
	## -859_576_729_600 and the quotient is 1_049_288; t_max = min(700_000,
	## 600_000, FRAC_ONE - 200_000, FRAC_ONE - 700_000) = 348_576, the room
	## of a's water; S12's half of it is 174_288 q, and S18's cap holds
	## that to 161_792 q: the pair is vertical and mercury its medium
	## (1_850_000 q, the flying particle's among them, to the water's
	## 1_300_000), so g = 10_112 and the cap is 1_048_576 * 10_112 /
	## 65_536. Worth 161_792 * (-859_576_729_600 + 409_600 * 161_792) =
	## 161_792 * (-859_576_729_600 + 66_270_003_200) = 161_792 *
	## -793_306_726_400 = -128_350_681_877_708_800 (derived again with the
	## plan's Task 9: it was the 174_288 q, worth
	## -137_371_773_724_262_400). The
	## two keys tie (two valued) and the first stands: the plain key's,
	## whose first particle in a's order is the flying particle 0, though
	## the salted key's taking-part particle, 3, comes before the plain
	## key's, 4. Its giver is particle 4, the key's largest that takes
	## part, and its receiver b's plain mercury, 1; the water passes from
	## 6 to 5. Break: read a key's givers and receivers over every live
	## particle (the gas would be carried through the liquid by the
	## stage, a row a phase), or order the keys by their first
	## taking-part particle (the salted key's would stand, 3 to 2).
	var s := _stand(true, [_liquid(H.WATER, [600_000]), [H.STEAM, GAS, [448_576]]], [_liquid(H.WATER, [400_000]), [H.STEAM, GAS, [648_576]]])
	var pair := _pair(s, true)
	var before := s.particles.duplicate()
	var got: Array = [
		Array(pair.rho), pair.takes_part(0), pair.takes_part(1), pair.takes_part(3), pair.key_of(1) == pair.key_of(3),
		Array(LiqSettlePotential.xshare_gh(pair.rho, pair.sums_a, pair.sums_b, 0, 1, 0)), _xbuilt(pair, s), _xpass(pair, s), _xran(s, true),
		s.particles == before, s.changed[s.flag],
	]
	var expected: Array = [
		[16_384, 9], true, false, false, true, [-6_550_000_000, 32_750], NO_XSHARE, [NO_XCHOICE, 2],
		[[5, 5, 6, 6], [600_000, 448_576, 400_000, 648_576], [0, 0, 0, 0], 0], true, 0,
	]
	var t := L.settle_pair(false)
	_lay_rows(t, false, [_liquid(H.MERCURY, [50_000])], [_liquid(H.MERCURY, [200_000]), _liquid(H.MERCURY, [200_000])], [[2, W_SOLUTE_A, H.ASH]])
	_form(t)
	_lay_rows(t, false, [_liquid(H.MERCURY, [700_000]), _liquid(H.MERCURY, [700_000]), _liquid(H.WATER, [700_000])], [_liquid(H.WATER, [600_000])],
		[[3, W_SOLUTE_A, H.ASH]])
	LiqCellLists.run(t)
	var order_pair := _pair(t, false)
	var order: Array = [
		t.type[_a(t)] != FLUID and t.type[_b(t, false)] != FLUID, LiqSettlePair.in_flight(t, 0), order_pair.takes_part(0),
		[order_pair.takes_part(3), order_pair.takes_part(4), order_pair.takes_part(5), order_pair.takes_part(6)],
		order_pair.key_of(0) == order_pair.key_of(4), order_pair.key_of(3) == order_pair.key_of(2), order_pair.key_of(3) != order_pair.key_of(4),
		LiqSettle.gravity_open(order_pair), _xbuilt(order_pair, t),
	]
	var order_expected: Array = [
		true, true, false, [true, true, true, true], true, true, true, true, [XSHARE, 4, 1, 6, 5, 161_792, 0, -128_350_681_877_708_800, 2],
	]
	var ok := got == expected and order == order_expected
	var msg := "expected, for water and steam beside water and steam, [rho, the water takes part, a's steam, b's steam, the steam's key in both cells, [g, h] of water for steam, the builder's exchange share [kind, giver, receiver, giver_back, receiver_back, amount, dcomp, dgrav, valued], the pass, the run [cells, amounts, [moves, swaps and exchanges, shares, exchange shares], capped], every word kept, the changed flag] %s, and for two keys of mercury over them with a flying particle first in a [neither cell FLUID, particle 0 in flight, takes_part of 0, of 3 to 6, the plain key in 0 and 4, the salted in 3 and 2, the two keys differ, the guard open, the builder's exchange share] %s; got %s, %s" % [
		str(expected), str(order_expected), str(got), str(order)]
	return H.result("xshare_out_particles_absent", ok, msg)


static func _test_xshare_asserting_lines() -> Dictionary:
	## The exchange shares' asserts that no run of a right stage can trip,
	## and the lines that hold the builder and the stage to the law's
	## order, each read where it stands (a failed assert cannot be caught;
	## the manner of share_asserting_lines). In LiqSettleShare.
	## take_exchange: that an exchange share stands; that its first giver
	## is in a and its receiver in b, its second giver in b and its
	## receiver in a; that the two givers are of different classes; that
	## neither key is paced; the two pass_amounts (LiqSettlePair asserts
	## for each that both take part, one key, a live receiver and the
	## amount's range); and that both fills stand after them. In
	## LiqSettle: apply hands an exchange share to take_exchange (its
	## assert of the kinds this build offers is read in
	## settle_asserting_lines and change_asserting_lines, since the
	## plan's Task 8); choose asks the exchange shares after the shares,
	## S7's order, handing them the guard it read; and the builder walks
	## k1 in the outer loop, over a's keys, and k2 in the inner, over b's
	## (S15's order, which xshare_keys_nesting holds by a scene of three
	## classes in which the two nestings name different exchange shares;
	## the two lines are read here beside it). The bounds' one statement
	## each
	## (rulings R181 and the note carried from Task 6's review): N1's
	## fill_fits is LiqSettlePotential's, read by the guard and by the
	## pair's sums, and LiqSettlePair and LiqSettleShare state no bound of
	## their own. Break: drop any of them, ask the exchange shares before
	## the shares, or state a bound twice.
	var choose_text := L.body_of(FileAccess.get_file_as_string(STAGE_SOURCE), "static func choose(")
	var pair_text := FileAccess.get_file_as_string(PAIR_SOURCE)
	var share_text := FileAccess.get_file_as_string(SOURCE)
	var builder_text := L.body_of(share_text, "static func exchange_shares(")
	var outer := builder_text.find("for forth in _legs(pair, in_a, in_b):")
	var inner := builder_text.find("for leg in back:")
	var got: Array = [
		_lines("static func take_exchange(", "\\bassert\\(best\\.kind == LiqSettleChoice\\.XSHARE\\b"),
		_lines("static func take_exchange(", "\\bassert\\(pair\\.side_of\\(best\\.giver\\) == 0 and pair\\.side_of\\(best\\.receiver\\) == 1\\b"),
		_lines("static func take_exchange(", "\\bassert\\(pair\\.side_of\\(best\\.giver_back\\) == 1 and pair\\.side_of\\(best\\.receiver_back\\) == 0\\b"),
		_lines("static func take_exchange(", "\\bassert\\(pair\\.class_at\\(best\\.giver\\) != pair\\.class_at\\(best\\.giver_back\\)"),
		_lines("static func take_exchange(", "\\bassert\\(not pair\\.paced\\.has\\(key_1\\) and not pair\\.paced\\.has\\(key_2\\)"),
		_lines("static func take_exchange(", "\\bpair\\.pass_amount\\(best\\.giver, best\\.receiver, best\\.amount\\)"),
		_lines("static func take_exchange(", "\\bpair\\.pass_amount\\(best\\.giver_back, best\\.receiver_back, best\\.amount\\)"),
		_lines("static func take_exchange(", "\\bassert\\(pair\\.fill_a == fill_a and pair\\.fill_b == fill_b\\b"),
		_lines("static func apply(", "\\bLiqSettleShare\\.take_exchange\\(pair, s, best\\)", STAGE_SOURCE),
		_lines("static func choose(", "\\bLiqSettleShare\\.exchange_shares\\(pair, s, best, gravity\\)", STAGE_SOURCE),
		choose_text.find("LiqSettleShare.shares(") >= 0 and choose_text.find("LiqSettleShare.shares(") < choose_text.find("LiqSettleShare.exchange_shares("),
		_lines("static func guard_open(", "\\bassert\\(fill_fits\\(f_hi\\)", POTENTIAL_SOURCE),
		_lines("static func sums_fit(", "\\bif not LiqSettlePotential\\.fill_fits\\(fill\\):", PAIR_SOURCE),
		pair_text.find("func fill_fits(") < 0, share_text.find("func product_fits(") < 0, share_text.find("TWO_39") < 0,
		outer >= 0 and outer < inner, _lines("static func exchange_shares(", "\\bvar back := _legs\\(pair, in_b, in_a\\)"),
	]
	var expected: Array = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, true, 1, 1, true, true, true, true, 1]
	var ok := got == expected
	var msg := "expected one line each for [take_exchange's kind, its first share's cells, its second's, its two classes, its unpaced keys, its two pass_amounts, the fills standing, apply's handing of one, choose's asking of the exchange shares], the exchange shares asked after the shares, [the guard's and the pair's one reading of fill_fits], no fill_fits in LiqSettlePair, no product_fits and no 2^39 in LiqSettleShare, and the builder's outer walk over a's keys with its inner one over b's %s; got %s" % [
		str(expected), str(got)]
	return H.result("xshare_asserting_lines", ok, msg)
