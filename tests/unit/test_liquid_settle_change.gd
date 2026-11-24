class_name TestLiquidSettleChange
extends RefCounted
## Unit tests for the exchange with change of the settle stage, stage 14b
## (settling design 2026-11-23, 6.8's S17, the controller's call C8,
## ruling R169, with 6.5's S7 and S8, 6.6's S14, 6.10's figure and risks
## 14 and 16; plan Task 8): the candidate LiqSettleWhole.exchanges forms
## after the tries of a particle and a class, and the stage's applying of
## it. Each law stands on a pair of a few particles laid by hand with
## every figure derived in its comment (exact T1); the fixture is
## LiquidTestHelpers' (settle_pair, lay, settle_fields): a walled state
## whose only open cells are the pair's, a = width + 1 and b beside or
## below it, on a floor. The stage is called here and by no substep.
##
## The law. Inside S8's walk, in a quiet pair of more than one class
## whose pass the guard of N5 left open: for particle i of the source
## cell (amount a_i) and another class kc of the other cell, after the
## tries of the same i and kc, when the walk's sum passes a_i at its
## m-th particle j_m (m may be 1): need = a_i less the sum of the first
## m - 1, so 0 < need < amount[j_m]. Particle i crosses whole, the first
## m - 1 cross back whole, and j_m passes need, by S14's law of a share,
## to the receiver: the smallest particle of j_m's key with amount +
## need <= FRAC_ONE among the source cell's taking-part particles and
## the m - 1 that cross, ties to the first, the source cell's before the
## m - 1 and each in its order. Exactly a_i crosses each way, so both
## fills stand, dcomp = 0, and the value is td(k_i, a_i) followed by
## td(kc, -a_i). It is offered only when the best so far leaves
## compression as it is. With no receiver there is no candidate.
##
## How a scene is read. A named candidate is [kind, i, dir, klass, m,
## giver, receiver, amount, dcomp, dgrav]: for an exchange with change i
## is the particle that crosses whole, dir the side it leaves (0: a to b,
## 1: b to a), klass the other class as its index into the pair's
## classes, m the count of that class's particles that cross back whole
## (the walk's count less one), giver j_m, receiver the particle the
## remainder passes to and amount the remainder, need. _built is the
## exchanges' builder alone on a fresh choice, with the guard as the
## stage reads it and a tally: the named best and then [the tries and
## the exchanges with change valued, the tally's no_receiver]. _pass is
## one pass of the pair as the stage makes it, the choice applied:
## [the named choice, the candidates the pass valued, no_receiver]. _ran
## is one run of the pair with a tally: [the cells, the amounts, the
## two fills, the candidates taken by kind (NONE, the move a to b, the
## move b to a, the swap, the exchange, the share, the exchange share,
## the exchange with change), no_receiver, valuations_most].
##
## The figure. An exchange with change carries t = a_i of one class one
## way and t of another the other way, which are an exchange share's two
## transfers (S15), so its dgrav is that candidate's g * t + h * t * t
## (test_liquid_settle_share.gd's exchange figure, held there against
## the potential formed whole). In a pair of two classes, d the denser
## and l the lighter, with s_a and s_b the denser class's amounts in the
## two cells, t of the denser passing a to b and t of the lighter b to
## a, g = -2 * (rho_d - rho_l) * (hh + s_a - s_b) and h = 2 * (rho_d -
## rho_l), so
##   dgrav = -2 * t * (rho_d - rho_l) * (hh + s_a - s_b - t)   (the figure)
## with hh = FRAC_ONE = F in a vertical pair and 0 in a horizontal one;
## its negative with t the other way. Where the upper cell's whole
## amount of the denser class crosses (t = s_a, s_b = 0) that is -2 * t *
## (rho_d - rho_l) * F: the amount a cell down and as much of the lighter
## a cell up, whatever else the cells hold of the lighter class. The
## classes: mercury 221_184, sand 40_960, water 16_384, so rho_m - rho_w
## = 204_800 and rho_s - rho_w = 24_576; an eighth of a cell is m =
## 131_072.
##
## In a vertical scene every particle of the upper cell is laid with
## its sink credit, word 14, at POS_ONE (_stand and _credit, the plan's
## Tasks 5 and 8), so that under the pace of S18 (plan Task 9; its own
## laws are held in test_liquid_settle_sink.gd) each passage is due at
## once: a paced candidate's holder accrues its gain on the 65_536 laid
## and stands as it stood before the pace. What the pace adds to these
## scenes is the pair's end, which a run of the pair makes (_ran) and a
## pass read by choose and apply (_pass, _first) does not: the holder
## that passed has paid, and every other particle that was in the upper
## cell at the pair's start is stored a credit of 0, a changed motion
## word, so a run that takes nothing still stores those credits and
## sets the changed flag (_upper_reset reads it).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const WHOLE_SOURCE := "res://src/liquids/twin/settle_whole.gd"
const STAGE_SOURCE := "res://src/liquids/twin/stage_settle.gd"
const FRAC_ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
## An eighth of a cell, the spawned particle's amount, 131_072.
const EIGHTH := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const FLUID := LiquidConstants.TYPE_FLUID
const W_POS_X := LiquidConstants.W_POS_X
const W_POS_Y := LiquidConstants.W_POS_Y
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
const SWAP := LiqSettleChoice.SWAP
const EXCHANGE := LiqSettleChoice.EXCHANGE
const CHANGE := LiqSettleChoice.CHANGE
## S5's quiet speed, 16_384: a pair with a particle at it is loud.
const QUIET := LiquidConstants.QUIET_SPEED_Q
## The six motion words a crossing may touch, in the order the tests
## print them.
const MOVED: Array[int] = [W_POS_X, W_POS_Y, W_VEL_X, W_VEL_Y, W_CARRY_X, W_CARRY_Y]
## A named candidate while none stands, and the builder's row then with
## nothing valued and no receiver missed.
const NO_NAMED: Array = [NONE, -1, 0, -1, 0, -1, -1, 0, 0, 0]
const NOT_BUILT: Array = [NONE, -1, 0, -1, 0, -1, -1, 0, 0, 0, 0, 0]
## The candidates taken by kind when one exchange with change was taken
## and nothing else, and when nothing was.
const ONE_CHANGE: Array = [0, 0, 0, 0, 0, 0, 0, 1]
const NONE_TAKEN: Array = [0, 0, 0, 0, 0, 0, 0, 0]
## The grain's figure of design 6.10: -2 * 16_573 * (40_960 - 16_384) *
## 1_048_576.
const GRAIN_DGRAV := -854_165_915_959_296


static func run_tests() -> Array:
	return [
		_test_grain_value(),
		_test_receiver_and_its_tie(),
		_test_ceiling_refuses_a_receiver(),
		_test_no_receiver_no_candidate(),
		_test_fitting_swap_wins_the_tie(),
		_test_remainder_carries_energy_and_solutes(),
		_test_nothing_in_loud_pair(),
		_test_only_when_nothing_lowers_compression(),
		_test_amounts_at_the_ends(),
		_test_from_below(),
		_test_horizontal_levels_an_interface(),
		_test_not_in_closed_pass(),
		_test_out_particles_absent(),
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


static func _run(head: Array, eighths: int, tail: Array = []) -> Array[int]:
	## Amounts: those of head, then so many eighths of a cell, then those
	## of tail.
	var amounts: Array[int] = []
	for amount: int in head:
		amounts.append(amount)
	for _k in range(eighths):
		amounts.append(EIGHTH)
	for amount: int in tail:
		amounts.append(amount)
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


static func _credit(s: LiquidState, horizontal: bool, words: Array) -> void:
	## In a vertical fixture, the sink credit, word 14, of every particle
	## of the upper cell a at POS_ONE (the header), but for the particles
	## whose credit words names, which keep the value given.
	if horizontal:
		return
	var named := {}
	for row: Array in words:
		var word: int = row[1]
		if word == W_SINK_CREDIT:
			named[row[0]] = true
	for i in range(s.live):
		if s.cell_of_particle(i) == _a(s) and not named.has(i):
			s.set_particle(i, W_SINK_CREDIT, POS_ONE)


static func _laid(s: LiquidState, horizontal: bool, rows_a: Array, rows_b: Array, words: Array = []) -> LiquidState:
	## The given state, of the fixture's shape, laid from rows (_lay_rows),
	## the upper cell's credits laid (_credit), the fields formed and the
	## changed flags cleared.
	_lay_rows(s, horizontal, rows_a, rows_b, words)
	_credit(s, horizontal, words)
	_form(s)
	return s


static func _stand(horizontal: bool, rows_a: Array, rows_b: Array, words: Array = []) -> LiquidState:
	## The fixture (LiquidTestHelpers.settle_pair) laid from rows (_laid).
	return _laid(L.settle_pair(horizontal), horizontal, rows_a, rows_b, words)


static func _column(p: CellProps) -> LiquidState:
	## The vertical fixture's shape (3x4, walled, a = 4 over b = 7) over
	## the table p. No particle.
	var s := LiquidState.new(3, 4, p.size())
	s.set_substance_table(p)
	for y in range(s.height):
		for x in range(s.width):
			if x == 0 or y == 0 or x == s.width - 1 or y == s.height - 1:
				s.obstacle[y * s.width + x] = 1
	return s


static func _registry_props() -> CellProps:
	## The registry's substances as the autoload builds them (the list of
	## SUBSTANCE_PATHS loaded in order behind the empty id).
	var registry := load("res://src/substance/substance_registry.gd")
	var defs: Array = [null]
	for path: String in registry.SUBSTANCE_PATHS:
		defs.append(load(path) as SubstanceDef)
	return CellProps.from_substances(defs)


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


static func _all_words(s: LiquidState, i: int) -> Array:
	## Every word of particle i.
	return Array(s.particles.slice(i * LiquidConstants.PARTICLE_WORDS, (i + 1) * LiquidConstants.PARTICLE_WORDS))


static func _upper_reset(s: LiquidState, before: PackedInt32Array) -> bool:
	## Whether the particle buffer is `before` word for word but for the
	## sink credit, word 14, of each particle in the fixture's cell a,
	## which is 0: what a run of a vertical pair of more than one class
	## leaves when it takes nothing and no particle of the upper cell held
	## a paced candidate (S18's reset at the pair's end, design 6.9; plan
	## Task 9).
	var want := before.duplicate()
	for i in range(s.live):
		if s.cell_of_particle(i) == _a(s):
			want[i * LiquidConstants.PARTICLE_WORDS + W_SINK_CREDIT] = 0
	return s.particles == want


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


static func _named(best: LiqSettleChoice) -> Array:
	## A choice's candidate as the header names it: [kind, i, dir, klass,
	## m, giver, receiver, amount, dcomp, dgrav].
	return [best.kind, best.i, best.dir, best.klass, best.m, best.giver, best.receiver, best.amount, best.dcomp, best.dgrav]


static func _built_on(pair: LiqSettlePair, plain: bool = false) -> Array:
	## The exchanges' builder alone over the pair as it stands, on a fresh
	## choice, with the guard as the stage reads it and a tally: the named
	## best, then the tries and the exchanges with change valued and the
	## tally's no_receiver (twelve entries).
	var best := LiqSettleChoice.new()
	var tally := LiqSettleTally.new()
	LiqSettleWhole.exchanges(pair, best, LiqSettle.gravity_open(pair), plain, tally)
	return _named(best) + [best.valued, tally.no_receiver]


static func _built(s: LiquidState, horizontal: bool, plain: bool = false) -> Array:
	## _built_on over a fresh pair of the fixture as the state stands.
	return _built_on(_pair(s, horizontal), plain)


static func _pass(pair: LiqSettlePair, s: LiquidState, plain: bool = false) -> Array:
	## One pass of the pair as the stage makes it, with a tally: the
	## choice, applied when one stands. Returns [the named choice, the
	## candidates the pass valued, the tally's no_receiver].
	var tally := LiqSettleTally.new()
	var best := LiqSettle.choose(pair, s, plain, tally)
	var row: Array = [_named(best), best.valued, tally.no_receiver]
	if best.kind != NONE:
		LiqSettle.apply(pair, s, best)
	return row


static func _first(s: LiquidState, horizontal: bool, plain: bool = false) -> Array:
	## The first pass of a fresh pair of the fixture, valued and not
	## applied: [the named choice, the candidates the pass valued, the
	## tally's no_receiver].
	var tally := LiqSettleTally.new()
	var best := LiqSettle.choose(_pair(s, horizontal), s, plain, tally)
	return [_named(best), best.valued, tally.no_receiver]


static func _ran(s: LiquidState, horizontal: bool, flags: int = 0) -> Array:
	## Runs the fixture's pair once with a tally: [the cells, the amounts,
	## the two fills, the candidates taken by kind, no_receiver,
	## valuations_most].
	var tally := LiqSettleTally.new()
	LiqSettle.run_pair(s, _a(s), _b(s, horizontal), horizontal, flags, tally)
	return [_cells(s), _amounts(s), _fills(s, horizontal), Array(tally.taken), tally.no_receiver, tally.valuations_most]


static func _lines(head: String, pattern: String, source: String = WHOLE_SOURCE) -> int:
	## The number of code lines of the function `head` of the source (the
	## whole candidates', unless another is named) that match the pattern,
	## read with the static guards' scanner (comments and messages left
	## out).
	var text := FileAccess.get_file_as_string(source)
	return TestStaticGuards.findings(L.body_of(text, head), PackedStringArray([pattern]), head).size()


static func _grain_rows() -> Array:
	## Design 6.8's grain, as rows of _stand: a holds a sand grain of
	## 16_573 q (index 0, sediment), water of 114_499 q (1) and seven water
	## eighths (2 to 8); b eight water eighths (9 to 16). Both cells are
	## exactly full: 16_573 + 114_499 = 131_072.
	return [[[H.SAND, SEDIMENT, [16_573]], [H.WATER, LIQUID, _run([114_499], 7)]], [[H.WATER, LIQUID, _run([], 8)]]]


static func _test_grain_value() -> Dictionary:
	## S17 on design 6.8's and 6.10's grain (the candidate the owner's
	## chosen design depends on: without it the grain never left the top
	## row, spike 4, 4). A vertical pair, a holding a sand grain of 16_573
	## q (index 0), water of 114_499 q (1) and seven water eighths (2 to
	## 8), over b's eight water eighths (9 to 16); rho = [40_960, 16_384];
	## both cells exactly full. Nothing else moves the grain. Each move
	## puts a cell over a cell (the figures valued: the grain, the 114_499
	## q and an eighth down, an eighth up: four, and 9 + 8 = 17 under
	## PLAIN). The one swap valued, the grain for an eighth (the upper
	## particle on its own; a's waters meet no other class in b), carries
	## a net 114_499 q up: dcomp = 114_499 * 114_499 > 0 (eight under
	## PLAIN). The exchanges: a to b, the grain's walk of b's water passes
	## 16_573 at its first eighth, m = 1, so the one try is that swap
	## again, refused; b to a, an eighth for a's sand, whose one grain
	## falls short, the same exchange once more (b's eight are one figure):
	## two tries. No share: the water's key is held in both cells, but
	## both are exactly full, so S13's interval is the one point 0; the
	## sand's key is in a alone, so there is no exchange share either.
	## The exchange with change, after the grain's try: need = 16_573
	## less the sum of the first m - 1 = 0 particles, 16_573, under j_m's
	## 131_072; j_m is b's first eighth, particle 9; the receiver is the
	## smallest particle of plain water's key in a, the 114_499 q,
	## particle 1 (114_499 + 16_573 = 131_072, under the ceiling). Both
	## fills stand, dcomp = 0, and by the header's figure with t = s_a =
	## 16_573 and s_b = 0: dgrav = -2 * 16_573 * 24_576 * 1_048_576 =
	## -854_165_915_959_296, design 6.10's figure, which is transfer_pair
	## of the grain's class down and as much of the water's up. So the
	## builder values 2 tries and 1 exchange with change, 3, and under
	## PLAIN 1 + 8 tries and 1: 10; the pass 4 + 1 + 3 = 8, and 17 + 8 + 10
	## = 35 under PLAIN; and the exchange with change stands: i 0 leaving
	## a, the other class water (index 1), nothing crossing back (m 0),
	## giver 9, receiver 1, 16_573 q.
	## Applied: the grain lands at its mirror across the face y = 131_072,
	## 262_143 - 73_728 = 188_415, seated (laid moving at (100, 200) with
	## carries (3, 4): its y velocity and carry zeroed, those of x kept);
	## particle 9 passes 16_573 q and holds 114_499; particle 1 holds
	## 131_072; neither moves (their places, velocities and carries, laid
	## at (-50, 60), (5, -6) and (70, -80), (-7, 8), stand); both fills
	## are FRAC_ONE; the changed flag is set. The second pass finds
	## nothing: a holds eight equal eighths of water, b the grain, the
	## 114_499 q and seven eighths; 1 + 3 moves, each putting a cell over;
	## 8 swaps, each of a's eighths for the grain (a net 114_499 q down);
	## 8 tries a to b, the same again; b to a the grain's try, refused,
	## and its exchange with change, which has a receiver (the 114_499 q
	## in b) and rises by the same 854_165_915_959_296: 4 + 8 + 10 = 22.
	## The run of the pair takes the one exchange with change and nothing
	## else, valuing 8 + 22 = 30; the PLAIN walk leaves the same particles
	## (35 + 35 = 70 valued: its second pass values 8 + 9 moves, 8 swaps,
	## 8 + 1 tries and the one exchange with change). A stage handed no
	## tally chooses the same.
	## Break: value the candidate on j_m's whole amount (the try's value),
	## pass the remainder from the receiver to j_m, cross j_m or the
	## receiver, take b's last eighth for j_m, or leave the grain where
	## it is (the design before C8).
	var rows := _grain_rows()
	var motion: Array = [
		[0, W_VEL_X, 100], [0, W_VEL_Y, 200], [0, W_CARRY_X, 3], [0, W_CARRY_Y, 4], [1, W_VEL_X, -50], [1, W_VEL_Y, 60], [1, W_CARRY_X, 5],
		[1, W_CARRY_Y, -6], [9, W_VEL_X, 70], [9, W_VEL_Y, -80], [9, W_CARRY_X, -7], [9, W_CARRY_Y, 8],
	]
	var s := _stand(false, rows[0], rows[1], motion)
	var pair := _pair(s, false)
	var read: Array = [
		Array(pair.rho), _fills(s, false), s.particle(0, W_SINK_CREDIT), s.particle(8, W_SINK_CREDIT), s.particle(9, W_SINK_CREDIT),
		LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, 0, 16_573, 1, -16_573, pair.hh_a),
	]
	var built: Array = [_built(s, false), _built(s, false, true), _first(s, false, true)]
	var untallied := _named(LiqSettle.choose(_pair(s, false), s, false))
	var first := _pass(pair, s)
	var after: Array = [_cells(s), _amounts(s), _fills(s, false), _words(s, 0, MOVED), _words(s, 1, MOVED), _words(s, 9, MOVED), s.changed[s.flag]]
	var second := _pass(pair, s)
	var ran := _ran(_stand(false, rows[0], rows[1], motion), false)
	var plain := _ran(_stand(false, rows[0], rows[1], motion), false, LiqSettle.PLAIN)
	var change: Array = [CHANGE, 0, 0, 1, 0, 9, 1, 16_573, 0, GRAIN_DGRAV]
	var read_expected: Array = [[40_960, 16_384], [FRAC_ONE, FRAC_ONE], POS_ONE, POS_ONE, 0, GRAIN_DGRAV]
	var built_expected: Array = [change + [3, 0], change + [10, 0], [change, 35, 0]]
	var cells: Array = [7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7]
	var amounts: Array = [16_573, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 114_499, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH]
	var after_expected: Array = [
		cells, amounts, [FRAC_ONE, FRAC_ONE], [81_920, 188_415, 100, 0, 3, 0], [114_688, 73_728, -50, 60, 5, -6], [81_920, 139_264, 70, -80, -7, 8], 1,
	]
	var ran_expected: Array = [cells, amounts, [FRAC_ONE, FRAC_ONE], ONE_CHANGE, 0, 30]
	var plain_expected: Array = [cells, amounts, [FRAC_ONE, FRAC_ONE], ONE_CHANGE, 0, 70]
	var ok := (read == read_expected and built == built_expected and untallied == change and first == [change, 8, 0] and after == after_expected
		and second == [NO_NAMED, 22, 0] and ran == ran_expected and plain == plain_expected)
	var msg := "expected [rho, the fills, the credits laid on particles 0, 8 and 9, transfer_pair of the grain down and as much water up] %s, the builder [kind, i, dir, klass, m, giver, receiver, amount, dcomp, dgrav, valued, no_receiver] deduplicated and PLAIN and the PLAIN pass %s, the same choice with no tally, the first pass [the choice, valued, no_receiver] %s, after it [cells, amounts, fills, (pos, vel, carry) of the grain, of the receiver and of the giver, the changed flag] %s, the second pass %s and the run [cells, amounts, fills, taken by kind, no_receiver, valuations_most] %s and PLAIN %s; got %s, %s, %s, %s, %s, %s, %s, %s" % [
		str(read_expected), str(built_expected), str([change, 8, 0]), str(after_expected), str([NO_NAMED, 22, 0]), str(ran_expected), str(plain_expected),
		str(read), str(built), str(untallied), str(first), str(after), str(second), str(ran), str(plain)]
	return H.result("change_grain_value", ok, msg)


static func _received(rows_a: Array, words: Array, water_b: Array[int] = []) -> Array:
	## A vertical scene over b's plain water, eight eighths unless other
	## amounts are given, read by the builder and passed once: [the
	## builder (_built), the first pass's named choice, the cells and the
	## amounts after it].
	var rows_b: Array = [[H.WATER, LIQUID, _run([], 8) if water_b.is_empty() else water_b]]
	var s := _stand(false, rows_a, rows_b, words)
	var built := _built(s, false)
	var pair := _pair(s, false)
	var first := _pass(pair, s)
	return [built, first[0], _cells(s), _amounts(s)]


static func _test_receiver_and_its_tie() -> Dictionary:
	## S17's receiver (design 6.8): the smallest particle of j_m's key
	## with amount + need <= FRAC_ONE among the source cell's taking-part
	## particles and the m - 1 particles that cross; ties to the first,
	## the source cell's particles before the m - 1 and each in its order.
	## Six vertical pairs, a full and holding one mercury particle (index
	## 0) over b's plain water, eight eighths but in the last, both cells
	## exactly full. In the first four the mercury is 200_000 q: its walk
	## of b's water sums 131_072 and then 262_144, which passes it at m =
	## 2; the try of one eighth carries a net 68_928 q down and the try of
	## two a net 62_144 q up, each putting a cell over; need = 200_000 -
	## 131_072 = 68_928, j_m is b's second eighth and one eighth crosses
	## back (m 1). By the header's figure with t = s_a = 200_000: dgrav =
	## -2 * 200_000 * 204_800 * 1_048_576 = -85_899_345_920_000_000. The
	## builder values 4 each time: the two tries and the exchange with
	## change, and, b to a, an eighth for the mercury (the walk of a's
	## mercury passes it at m = 1; a net 68_928 q down), whose own exchange
	## with change finds no receiver (b holds no mercury and nothing
	## crosses) and is no candidate; it is not counted in no_receiver,
	## since at -2 * 131_072 * 204_800 * (1_048_576 + 200_000 - 131_072) =
	## -59_995_539_164_364_800 it would not have stood under the best so
	## far.
	## Among the source cell's particles. a holds besides the mercury
	## plain water of 300_000 q (1), water carrying ash of 90_000 q (2),
	## and plain water of 360_000 q (3) and 98_576 q (4); b's eighths are
	## 5 to 12. The smallest water in a is the 90_000 q, but it is of
	## another key; of plain water's key the smallest is particle 4,
	## smaller than the eighth that crosses (5): the receiver is 4, which
	## then holds 167_504 q, j_m (6) 62_144 q, and particle 5 is in a.
	## Among the m - 1 that cross when the source cell holds none of the
	## key. a's water is two particles carrying ash (448_576 and 400_000
	## q, 1 and 2); b's eighths are 3 to 10. The receiver is the eighth
	## that crosses, particle 3: it lands in a holding 200_000 q, and j_m
	## (4) keeps 62_144 q.
	## Of two equal, the source cell's first. a's water is 131_072 q (1),
	## 131_072 q (2) and 586_432 q (3); b's eighths are 4 to 11; the
	## crossing eighth (4) is a third equal. The receiver is particle 1.
	## The smallest of all, wherever it stands. a's water is 300_000 q (1)
	## and 548_576 q (2); b's eighths are 3 to 10. The source cell holds
	## the key, but the crossing eighth (3) is smaller: the receiver is 3,
	## not 1 (the m - 1 are not a second choice for want of a first).
	## Of two that cross, the first. The mercury is 300_000 q over water
	## carrying ash (748_576 q, 1); b's eighths are 2 to 9. The walk passes
	## it at m = 3 (393_216), need = 300_000 - 262_144 = 37_856, j_m is the
	## third eighth (4) and two cross back (m 2), equal: the receiver is
	## the first, particle 2, which holds 168_928 q in a; j_m keeps 93_216.
	## dgrav = -2 * 300_000 * 204_800 * 1_048_576 =
	## -128_849_018_880_000_000.
	## Of two that cross, the smaller, though it is the second. The same
	## mercury and salted water over b's plain water of 200_000 q (2),
	## 50_000 q (3) and 798_576 q (4). The walk sums 200_000, 250_000 and
	## 1_048_576, passing the mercury at m = 3: need = 300_000 - 250_000 =
	## 50_000 of j_m (4), and of the two that cross the receiver is the
	## smaller, particle 3, which holds 100_000 q in a; j_m keeps 748_576.
	## The same value. The builder values 6: the two tries (250_000 q up
	## puts b over, all of b's water up a), the exchange with change, and
	## from below one try for each of b's three particles (the first two
	## pass at a's mercury and find no receiver; the third falls short).
	## Break: take the first particle of the key and not the smallest,
	## tell the receiver by its class and not its key (the 90_000 q),
	## search the m - 1 before the source cell or only when the source
	## cell holds none, take the last of two equal, or count j_m itself
	## among the m - 1.
	var mercury: Array = [H.MERCURY, LIQUID, [200_000]]
	var salted_small: Array = [[2, W_SOLUTE_A, H.ASH]]
	var in_source := _received([mercury, [H.WATER, LIQUID, [300_000, 90_000, 360_000, 98_576]]], salted_small)
	var salted_both: Array = [[1, W_SOLUTE_A, H.ASH], [2, W_SOLUTE_A, H.ASH]]
	var among_crossers := _received([mercury, [H.WATER, LIQUID, [448_576, 400_000]]], salted_both)
	var tied := _received([mercury, [H.WATER, LIQUID, [EIGHTH, EIGHTH, 586_432]]], [])
	var smallest := _received([mercury, [H.WATER, LIQUID, [300_000, 548_576]]], [])
	var salted_one: Array = [[1, W_SOLUTE_A, H.ASH]]
	var two_cross := _received([[H.MERCURY, LIQUID, [300_000]], [H.WATER, LIQUID, [748_576]]], salted_one)
	var second_cross := _received([[H.MERCURY, LIQUID, [300_000]], [H.WATER, LIQUID, [748_576]]], salted_one, [200_000, 50_000, 798_576])
	var keyed := _stand(false, [mercury, [H.WATER, LIQUID, [300_000, 90_000, 360_000, 98_576]]], [[H.WATER, LIQUID, _run([], 8)]], salted_small)
	var keyed_pair := _pair(keyed, false)
	var keys: Array = [keyed_pair.key_of(2) != keyed_pair.key_of(4), keyed_pair.class_at(2) == keyed_pair.class_at(4), keyed_pair.key_of(4) == keyed_pair.key_of(6)]
	var got: Array = [in_source, among_crossers, tied, smallest, two_cross, second_cross]
	var x := -85_899_345_920_000_000
	var y := -128_849_018_880_000_000
	var named: Array = [
		[CHANGE, 0, 0, 1, 1, 6, 4, 68_928, 0, x], [CHANGE, 0, 0, 1, 1, 4, 3, 68_928, 0, x], [CHANGE, 0, 0, 1, 1, 5, 1, 68_928, 0, x],
		[CHANGE, 0, 0, 1, 1, 4, 3, 68_928, 0, x], [CHANGE, 0, 0, 1, 2, 4, 2, 37_856, 0, y], [CHANGE, 0, 0, 1, 2, 4, 3, 50_000, 0, y],
	]
	var valued: Array = [4, 4, 4, 4, 4, 6]
	var cells: Array = [
		[7, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7], [7, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7], [7, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7], [7, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7],
		[7, 4, 4, 4, 7, 7, 7, 7, 7, 7], [7, 4, 4, 4, 7],
	]
	var amounts: Array = [
		[200_000, 300_000, 90_000, 360_000, 167_504, EIGHTH, 62_144, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH],
		[200_000, 448_576, 400_000, 200_000, 62_144, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH],
		[200_000, 200_000, EIGHTH, 586_432, EIGHTH, 62_144, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH],
		[200_000, 300_000, 548_576, 200_000, 62_144, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH],
		[300_000, 748_576, 168_928, EIGHTH, 93_216, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH], [300_000, 748_576, 200_000, 100_000, 748_576],
	]
	var expected: Array = []
	for k in range(named.size()):
		var row: Array = named[k]
		expected.append([row + [valued[k], 0], row, cells[k], amounts[k]])
	var ok := got == expected and keys == [true, true, true]
	var msg := "expected, for the receiver among the source cell's particles, among the m - 1 that cross, of two equal the source cell's first, the smallest wherever it stands, of two equal that cross the first and of two that cross the smaller, each [the builder [kind, i, dir, klass, m, giver, receiver, amount, dcomp, dgrav, valued, no_receiver], the first pass's choice, the cells and the amounts after it] %s, and in the first scene [the 90_000 q of another key than the receiver, of its class, the receiver of j_m's key] all true; got %s, %s" % [
		str(expected), str(got), str(keys)]
	return H.result("change_receiver_and_its_tie", ok, msg)


static func _ceiling(water_a: int) -> Array:
	## A vertical pair, a holding mercury of 100_000 q (index 0) and one
	## water particle of water_a q (1) over b's eight water eighths (2 to
	## 9), read and run: [the fills, the builder (_built), the first pass
	## (valued, not applied), the run (_ran), the changed flag after it].
	var s := _stand(false, [[H.MERCURY, LIQUID, [100_000]], [H.WATER, LIQUID, [water_a]]], [[H.WATER, LIQUID, _run([], 8)]])
	var fills := _fills(s, false)
	var built := _built(s, false)
	var first := _first(s, false)
	var ran := _ran(s, false)
	return [fills, built, first, ran, s.changed[s.flag]]


static func _test_ceiling_refuses_a_receiver() -> Dictionary:
	## S17's ceiling (design 6.8; liquids 4, R75: a particle never holds
	## more than a cell): a particle whose amount with the remainder
	## passes FRAC_ONE is no receiver. A vertical pair, a holding mercury
	## of 100_000 q (index 0) and one water particle (1) over b's eight
	## water eighths (2 to 9). The mercury's walk passes it at b's first
	## eighth, m = 1: need = 100_000, j_m is particle 2, nothing crosses
	## back, and a's one water particle is the only one of the key.
	## One quantum over. The water is 948_577 q: 948_577 + 100_000 =
	## 1_048_577, a quantum past the ceiling: no receiver, no candidate. a
	## is then a quantum over a cell, and nothing in the pass relieves it:
	## a move down relieves the one quantum and puts the particle's whole
	## amount over in the full b, an eighth up adds to a, the swap and the
	## two tries (the mercury for an eighth, either way) carry a net
	## 31_072 q up, and the water's share has its compression point at (2
	## * (1 - 0)) / 4 = 0. So the best so far leaves compression as it is, the
	## exchange with change is sought, and its want of a receiver is
	## counted: by the header's figure with t = s_a = 100_000 it would
	## have been worth -2 * 100_000 * 204_800 * 1_048_576 =
	## -42_949_672_960_000_000 and stood. The builder values the 2 tries
	## and names nothing; the pass values 3 moves (the mercury and the
	## water down, an eighth up), 1 swap and those 2, six, and takes
	## nothing: every particle where it was. The changed flag is set all
	## the same, by the pace's end of the pair (derived again with the
	## plan's Task 9; it was 0): neither particle of a held a paced
	## candidate (the swap and the tries raise compression, and an
	## exchange with change that finds no receiver asks nothing of the
	## pace), so S18 stores a credit of 0 on both in place of the 65_536
	## laid, and a changed credit is a changed motion word.
	## At the ceiling. The water is 948_576 q, a exactly full: 948_576 +
	## 100_000 = FRAC_ONE, a receiver. The exchange with change stands at
	## that value (the builder values 3, the pass 3 + 1 + 3 = 7) and is
	## taken: the mercury in b, particle 1 holding a whole cell, 1_048_576
	## q, and j_m 31_072 q. The second pass values 4 + 1 + 3 = 8 (b to a
	## the mercury's exchange with change would rise) and takes nothing.
	## Break: read the ceiling as amount + need < FRAC_ONE (no receiver at
	## the ceiling), leave it out (the twin then stops on R75's assert),
	## or count a receiver's own amount alone.
	var over := _ceiling(948_577)
	var met := _ceiling(948_576)
	var s := _stand(false, [[H.MERCURY, LIQUID, [100_000]], [H.WATER, LIQUID, [948_577]]], [[H.WATER, LIQUID, _run([], 8)]])
	var pair := _pair(s, false)
	var would := LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, 0, 100_000, 1, -100_000, pair.hh_a)
	var x := -42_949_672_960_000_000
	var still: Array = [4, 4, 7, 7, 7, 7, 7, 7, 7, 7]
	var over_expected: Array = [
		[FRAC_ONE + 1, FRAC_ONE], NO_NAMED + [2, 1], [NO_NAMED, 6, 1],
		[still, [100_000, 948_577, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH], [FRAC_ONE + 1, FRAC_ONE], NONE_TAKEN, 1, 6], 1,
	]
	var change: Array = [CHANGE, 0, 0, 1, 0, 2, 1, 100_000, 0, x]
	var met_expected: Array = [
		[FRAC_ONE, FRAC_ONE], change + [3, 0], [change, 7, 0],
		[[7, 4, 7, 7, 7, 7, 7, 7, 7, 7], [100_000, FRAC_ONE, 31_072, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH], [FRAC_ONE, FRAC_ONE], ONE_CHANGE, 0, 15], 1,
	]
	var ok := over == over_expected and met == met_expected and would == x
	var msg := "expected, with a's water at 948_577 q, [the fills, the builder [kind, i, dir, klass, m, giver, receiver, amount, dcomp, dgrav, valued, no_receiver], the first pass [the choice, valued, no_receiver], the run [cells, amounts, fills, taken by kind, no_receiver, valuations_most], the changed flag] %s with the candidate's worth had it a receiver %d, and at 948_576 q %s; got %s with %d, and %s" % [
		str(over_expected), x, str(met_expected), str(over), would, str(met)]
	return H.result("change_ceiling_refuses_a_receiver", ok, msg)


static func _test_no_receiver_no_candidate() -> Dictionary:
	## S17's one limit (design 6.8 and risk 16), by reading and never met
	## in a run: with m = 1 and no particle of j_m's key in the source
	## cell there is no receiver, the particle does not pass, and the
	## tally counts it. On the registry's table (classes sand 40_960, water
	## 16_384, oil 13_107): a vertical pair, a holding a sand grain of
	## 16_573 q (index 0), oil of 114_499 q (1) and seven oil eighths (2
	## to 8), over b's eight water eighths (9 to 16); both exactly full.
	## Every move puts a cell over (4 valued). The swaps, the upper
	## particles each on its own, 9: the grain for an eighth (a net
	## 114_499 q up) and the 114_499 q of oil for an eighth (16_573 q up)
	## put a over; an oil eighth for a water eighth leaves the fills and
	## rises, the lighter going down. The tries, 12: a to b the same nine
	## exchanges (each walk passes or reaches at b's first eighth, m = 1);
	## b to a an eighth for the grain (a's one grain falls short: the swap
	## again) and an eighth for a's oil, whose walk sums 114_499 and then
	## 245_571, passing the eighth at m = 2: the try of the first (16_573
	## q up) and of both (114_499 q down) each put a cell over.
	## The exchanges with change. The grain's, a to b through the water:
	## need = 16_573, j_m is b's first eighth, and a holds no water and
	## nothing crosses back: no receiver. It would have stood: sand down
	## and as much water up, under a's oil, which neither lifts, is the
	## grain's figure, -2 * 16_573 * 24_576 * 1_048_576 =
	## -854_165_915_959_296, and nothing stands before it. That is the one
	## counted. The 114_499 q of oil through the water also finds no
	## receiver, but it is no passage that was refused: oil down and water
	## up would rise by 2 * (16_384 - 13_107) * 114_499 * (16_573 +
	## 114_499) = 98_359_895_130_112 (the water lands under a's oil above
	## the grain; in b the oil lies on top), so it would not have stood
	## and is not counted. The eighth's, b to a through the oil, has a
	## receiver, the 114_499 q that crosses (need = 131_072 - 114_499 =
	## 16_573; b holds no oil): it is valued, the one exchange with
	## change, and rises by 2 * 3277 * 131_072 * (16_573 + 131_072) =
	## 126_833_830_133_760. So the pass values 4 + 9 + 12 + 1 = 26 and
	## takes nothing: the grain stays and no_receiver is 1. No particle of
	## a held a paced candidate (nothing that leaves compression
	## descends), so at the pair's end S18 stores a credit of 0 on each of
	## a's nine in place of the 65_536 laid: no other word changes, and
	## those stores set the flag (derived again with the plan's Task 9;
	## before the pace no word changed and no flag was set).
	## The contrast: the same pair with a's 114_499 q of plain water in
	## place of that oil. The grain's exchange with change has its
	## receiver, particle 1, stands at the same figure (the water it
	## leaves in a lies under the oil where the grain lay) and is taken:
	## the grain in b, particle 1 an eighth, b's first eighth 114_499 q.
	## The first pass values 4 moves, 8 swaps (the grain and the seven oil
	## eighths, each for a water eighth), 10 tries (a to b the grain's and
	## the seven oil eighths'; b to a an eighth for the grain and for a's
	## first oil eighth, which it reaches at m = 1) and the one exchange
	## with change: 23.
	## Break: count a receiver of another key or of the class alone (the
	## oil), take the receiver from the other cell, form the candidate
	## with no receiver (the pair's applier then stops), or count every
	## search that finds none (2 here).
	var p := _registry_props()
	var sand := p.id_of("Sand")
	var oil := p.id_of("Oil")
	var water := p.id_of("Water")
	var classes: Array = [
		LiqSettlePotential.class_of(p.density_q[sand]), LiqSettlePotential.class_of(p.density_q[water]), LiqSettlePotential.class_of(p.density_q[oil]),
	]
	var rows_b: Array = [[water, LIQUID, _run([], 8)]]
	var rows_a: Array = [[sand, SEDIMENT, [16_573]], [oil, LIQUID, _run([114_499], 7)]]
	var s := _laid(_column(p), false, rows_a, rows_b)
	var pair := _pair(s, false)
	var would: Array = [
		Array(pair.rho), pair.takes_part(0),
		LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, 0, 16_573, 1, -16_573, pair.hh_a),
		LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, 2, 114_499, 1, -114_499, pair.hh_a),
		LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, 1, -EIGHTH, 2, EIGHTH, pair.hh_a),
	]
	var before := s.particles.duplicate()
	var first := _first(s, false)
	var ran := _ran(s, false)
	var kept: Array = [_upper_reset(s, before), s.changed[s.flag]]
	var plain := _ran(_laid(_column(p), false, rows_a, rows_b), false, LiqSettle.PLAIN)
	var with_water: Array = [[sand, SEDIMENT, [16_573]], [water, LIQUID, [114_499]], [oil, LIQUID, _run([], 7)]]
	var t := _laid(_column(p), false, with_water, rows_b)
	var t_first := _first(t, false)
	var t_ran := _ran(t, false)
	var still: Array = [4, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7]
	var laid: Array = [16_573, 114_499, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH]
	var would_expected: Array = [[40_960, 16_384, 13_107], true, GRAIN_DGRAV, 98_359_895_130_112, 126_833_830_133_760]
	var ran_expected: Array = [still, laid, [FRAC_ONE, FRAC_ONE], NONE_TAKEN, 1, 26]
	var change: Array = [CHANGE, 0, 0, 1, 0, 9, 1, 16_573, 0, GRAIN_DGRAV]
	var passed: Array = [7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7]
	var passed_amounts: Array = [16_573, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 114_499, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH]
	var ok := (classes == [40_960, 16_384, 13_107] and would == would_expected and first == [NO_NAMED, 26, 1] and ran == ran_expected and kept == [true, 1]
		and plain.slice(0, 5) == ran_expected.slice(0, 5) and t_first == [change, 23, 0] and t_ran.slice(0, 5) == [passed, passed_amounts, [FRAC_ONE, FRAC_ONE], ONE_CHANGE, 0])
	var msg := "expected the registry's classes of sand, water and oil [40960, 16384, 13107], [rho, the grain takes part, what the grain's passage would be worth, the oil's, the valued one] %s, the pass [the choice, valued, no_receiver] %s, the run [cells, amounts, fills, taken by kind, no_receiver, valuations_most] %s, deduplicated and (its first five) PLAIN, [every word kept but the credits of a's nine, stored 0, the changed flag] [true, 1], and with 114_499 q of water in a the pass %s and the run's first five %s; got %s, %s, %s, %s, PLAIN %s, %s, %s, %s" % [
		str(would_expected), str([NO_NAMED, 26, 1]), str(ran_expected), str([change, 23, 0]), str([passed, passed_amounts, [FRAC_ONE, FRAC_ONE], ONE_CHANGE, 0]),
		str(classes), str(would), str(first), str(ran), str(plain), str(kept), str(t_first), str(t_ran)]
	return H.result("change_no_receiver_no_candidate", ok, msg)


static func _test_fitting_swap_wins_the_tie() -> Dictionary:
	## S17's place in S7's order (design 6.5, 6.8): the exchange with
	## change comes after the tries of the same particle and class, and so
	## after every swap; it is taken only when its value is strictly under
	## the best so far, so a fitting swap or exchange of the same value
	## wins the tie. Two pairs, each tie exact.
	## A swap. A vertical pair, a holding a mercury eighth (index 0) and
	## seven water eighths (1 to 7) over b's water of 262_144 q (8) and six
	## eighths (9 to 14), both full. The swaps, the mercury on its own
	## against b's two figures: for the 262_144 q a net eighth goes up, a
	## over; for an eighth, particle 9, both fills stand and by the
	## header's figure with t = s_a = m the value is -2 * 131_072 * 204_800
	## * 1_048_576 = -56_294_995_342_131_200 (the tracer's of design 6.10).
	## The mercury's walk of b's water passes it at the first particle,
	## the 262_144 q, m = 1: the try (the first swap again) is refused,
	## and the exchange with change, need = 131_072 from particle 8 to a's
	## first eighth (1), carries an eighth of each class each way: the
	## swap's two transfers, the same value to the quantum. The swap
	## stands, being first; the pass values 4 moves (a's two figures, b's
	## two), 2 swaps, 3 tries (the mercury's; b to a the 262_144 q for the
	## mercury, which falls short, and an eighth for it, the swap once
	## more) and the exchange with change: 10, and 15 + 7 + 8 + 1 = 31
	## under PLAIN. The run takes the swap and nothing else: no amount
	## changes. Read alone on a fresh choice, the builder's best is the
	## exchange with change, which there comes before the equal exchange
	## from below: the order decides, not the kind.
	## A try of the same particle and class. A horizontal pair on a floor,
	## a holding two mercury particles of 300_000 q (0, 1) and water of
	## 93_216 q (2), 693_216 q, beside b's five water eighths (3 to 7),
	## 655_360 q; no cell is over a cell before or after. The mercury's
	## walk passes it at b's third eighth: the try of m - 1 = 2 carries the
	## mercury one way and 262_144 q of water back, and the exchange with
	## change 37_856 q of water more (to the 93_216 q, particle 2, the
	## smallest of the key; j_m is particle 5). By the header's figure with
	## hh = 0, s_a = 600_000 and s_b = 0 the exchange with change is worth
	## -2 * 300_000 * 204_800 * (600_000 - 300_000) =
	## -36_864_000_000_000_000. The try differs from it by the 37_856 q of
	## water that stay in b, and a transfer of x of the lighter class from
	## a cell at a fill of F_from to one at F_to changes grav2 by 2 * rho *
	## x * (x - (F_from - F_to)) (it lies on top, so its slopes read the
	## fills, as in a pair of one class: test_liquid_settle_share.gd's
	## figure): after the try a holds 655_360 q and b 693_216 q, 37_856
	## apart, so passing those 37_856 q b to a mirrors the two fills and
	## changes nothing: the two candidates tie exactly. The try, valued
	## first, stands: the pass's choice is the exchange (i 0 leaving a,
	## class 1, m 2), with 3 moves, 1 swap, 3 tries (the two of the walk; b
	## to a an eighth for a mercury), the exchange with change and the
	## water's share (18_928 q by the optimum, 9_464 paced) valued: 9. It
	## is applied as an exchange: no amount changes.
	## Break: offer the exchange with change before the tries of its
	## particle and class, take it on a tie (offer on a value not above
	## the best), or value it before the swaps.
	var rows_a: Array = [[H.MERCURY, LIQUID, [EIGHTH]], [H.WATER, LIQUID, _run([], 7)]]
	var rows_b: Array = [[H.WATER, LIQUID, _run([2 * EIGHTH], 6)]]
	var s := _stand(false, rows_a, rows_b)
	var swap_pair := _pair(s, false)
	var swaps := LiqSettleChoice.new()
	LiqSettleWhole.swaps(swap_pair, swaps, LiqSettle.gravity_open(swap_pair), false)
	var x := -56_294_995_342_131_200
	var swapped: Array = [
		[swaps.kind, swaps.i, swaps.j, swaps.dcomp, swaps.dgrav, swaps.valued], _built(s, false), _first(s, false), _first(s, false, true)[1], _ran(s, false),
	]
	var named_swap: Array = [SWAP, 0, 0, -1, 0, -1, -1, 0, 0, x]
	var swapped_expected: Array = [
		[SWAP, 0, 9, 0, x, 2], [CHANGE, 0, 0, 1, 0, 8, 1, EIGHTH, 0, x, 4, 0], [named_swap, 10, 0], 31,
		[
			[7, 4, 4, 4, 4, 4, 4, 4, 7, 4, 7, 7, 7, 7, 7], [EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 2 * EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH],
			[FRAC_ONE, FRAC_ONE], [0, 0, 0, 1, 0, 0, 0, 0], 0, 31,
		],
	]
	var t := _stand(true, [[H.MERCURY, LIQUID, [300_000, 300_000]], [H.WATER, LIQUID, [93_216]]], [[H.WATER, LIQUID, _run([], 5)]])
	var pair := _pair(t, true)
	var y := -36_864_000_000_000_000
	var tried: Array = [
		_fills(t, true), LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, 0, 300_000, 1, -2 * EIGHTH, pair.hh_a),
		LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, 0, 300_000, 1, -300_000, pair.hh_a), _built(t, true), _pass(pair, t),
		_cells(t), _amounts(t),
	]
	var exchange: Array = [EXCHANGE, 0, 0, 1, 2, -1, -1, 0, 0, y]
	var tried_expected: Array = [
		[693_216, 655_360], y, y, exchange + [4, 0], [exchange, 9, 0], [6, 5, 5, 5, 5, 6, 6, 6], [300_000, 300_000, 93_216, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH],
	]
	var ok := swapped == swapped_expected and tried == tried_expected
	var msg := "expected, for a mercury eighth over 262_144 q and six eighths of water, [the best swap [kind, i, j, dcomp, dgrav, valued], the exchanges' builder alone [kind, i, dir, klass, m, giver, receiver, amount, dcomp, dgrav, valued, no_receiver], the first pass [the choice, valued, no_receiver], its valuations under PLAIN, the run [cells, amounts, fills, taken by kind, no_receiver, valuations_most]] %s, and for two mercury particles of 300_000 q beside five eighths [the fills, the worth of the try of two, of the exchange with change, the builder, the pass, the cells and the amounts after it] %s; got %s, %s" % [
		str(swapped_expected), str(tried_expected), str(swapped), str(tried)]
	return H.result("change_fitting_swap_wins_the_tie", ok, msg)


static func _test_remainder_carries_energy_and_solutes() -> Dictionary:
	## S17's applying (design 6.8) by S14's law of a share (6.6): j_m
	## passes need to the receiver, d of the amount and E * d / A of the
	## giver's energy and of each of its two solute amounts, A its amount
	## before, floored, the remainder staying with the giver; no other
	## word of either changes: neither moves, and their sink credits stand
	## (design 6.9: "the remainder of an exchange with change leave the
	## credits of giver and receiver as they are"). The grain's pair
	## (_grain_rows) with b's first eighth (index 9) and a's 114_499 q (1)
	## of one key, water carrying ash in slot a and sand in slot b, the
	## other waters plain: the grain's walk still passes at particle 9,
	## and of its key a holds particle 1 alone. The giver holds energy
	## 1_000_003, 5000 q of ash and 7 q of sand; the receiver 500, 40 and
	## 9. d = 16_573 of A = 131_072: the energy's part is floor(1_000_003 *
	## 16_573 / 131_072) = floor(16_573_049_719 / 131_072) = 126_442
	## (131_072 * 126_442 = 16_573_005_824, the remainder 43_895), the
	## ash's floor(82_865_000 / 131_072) = 632 and the sand's floor(116_011
	## / 131_072) = 0. So the giver keeps 114_499 q, 873_561, 4368 and 7,
	## and the receiver holds 131_072 q, 126_942, 672 and 9. Every other
	## word of the two is as it was: their places, their velocities (-50,
	## 60) and (70, -80), their carries, their keys, and their credits,
	## laid at -4321 and 1234 (the pass is read by choose and apply; the
	## receiver is an upper particle that holds no candidate, and S18's
	## store of 0 on it is the pair's end's, which this pass does not
	## make: sink_shares_leave_credits and sink_reset_of_a_non_holder
	## hold the two apart). The books stand (LiqSettle.books: each
	## substance's amount and energy, each solute's amount), and the
	## grain, which crossed, keeps its own energy, 77. Break: pass the
	## amount alone, round a part up or to the nearest, pass the receiver's
	## words to the giver, reset or move a credit, or carry the grain's
	## energy with the remainder.
	var rows := _grain_rows()
	var words: Array = [
		[0, W_ENERGY, 77],
		[1, W_SOLUTE_A, H.ASH], [1, W_SOLUTE_B, H.SAND], [1, W_ENERGY, 500], [1, W_SOLUTE_AMT_A, 40], [1, W_SOLUTE_AMT_B, 9],
		[1, W_VEL_X, -50], [1, W_VEL_Y, 60], [1, W_CARRY_X, 5], [1, W_CARRY_Y, -6], [1, W_SINK_CREDIT, -4321],
		[9, W_SOLUTE_A, H.ASH], [9, W_SOLUTE_B, H.SAND], [9, W_ENERGY, 1_000_003], [9, W_SOLUTE_AMT_A, 5000], [9, W_SOLUTE_AMT_B, 7],
		[9, W_VEL_X, 70], [9, W_VEL_Y, -80], [9, W_CARRY_X, -7], [9, W_CARRY_Y, 8], [9, W_SINK_CREDIT, 1234],
	]
	var s := _stand(false, rows[0], rows[1], words)
	var pair := _pair(s, false)
	var keys: Array = [pair.key_of(1) == pair.key_of(9), pair.key_of(1) != pair.key_of(2), pair.key_of(9) != pair.key_of(10)]
	var books := LiqSettle.books(s)
	var receiver_expected := _all_words(s, 1)
	var giver_expected := _all_words(s, 9)
	var passed: Array = [[W_AMOUNT, 16_573], [W_ENERGY, 126_442], [W_SOLUTE_AMT_A, 632], [W_SOLUTE_AMT_B, 0]]
	for row: Array in passed:
		var word: int = row[0]
		var part: int = row[1]
		receiver_expected[word] += part
		giver_expected[word] -= part
	var first := _pass(pair, s)
	var got: Array = [
		first, _all_words(s, 1) == receiver_expected, _all_words(s, 9) == giver_expected,
		_words(s, 1, [W_AMOUNT, W_ENERGY, W_SOLUTE_AMT_A, W_SOLUTE_AMT_B, W_SINK_CREDIT]),
		_words(s, 9, [W_AMOUNT, W_ENERGY, W_SOLUTE_AMT_A, W_SOLUTE_AMT_B, W_SINK_CREDIT]), s.particle(0, W_ENERGY), s.cell_of_particle(0),
		LiqSettle.books(s) == books,
	]
	var expected: Array = [
		[[CHANGE, 0, 0, 1, 0, 9, 1, 16_573, 0, GRAIN_DGRAV], 8, 0], true, true, [EIGHTH, 126_942, 672, 9, -4321], [114_499, 873_561, 4368, 7, 1234], 77, 7, true,
	]
	var ok := keys == [true, true, true] and got == expected
	var msg := "expected [giver and receiver of one key, the receiver's key not a plain eighth's in a, the giver's not one's in b] all true and [the pass [the choice, valued, no_receiver], every word of the receiver as derived, of the giver, the receiver's [amount, energy, ash, sand, credit], the giver's, the grain's energy, its cell, the books kept] %s; got %s, %s (the receiver's words %s, the giver's %s)" % [
		str(expected), str(keys), str(got), str(_all_words(s, 1)), str(_all_words(s, 9))]
	return H.result("change_remainder_carries_energy_and_solutes", ok, msg)


static func _test_nothing_in_loud_pair() -> Dictionary:
	## S17 with S5 (design 6.3, 6.8): the exchange with change is never a
	## candidate of a loud pair. The grain's pair (_grain_rows) with one
	## of b's eighths at vel_y = -16_384, QUIET_SPEED_Q in magnitude: the
	## pair is loud, the exchanges' builder values nothing and counts no
	## receiver missed, deduplicated or PLAIN, and the pass values the 4
	## moves and the 1 swap alone, none of which lowers compression: the
	## run takes nothing, and every word is as it was but the credits of
	## a's nine particles, which S18 stores 0 at the pair's end (a loud
	## pair has no paced candidate, so no particle is a holder; derived
	## again with the plan's Task 9). One quantum slower,
	## -16_383, the pair is quiet and the grain passes by its exchange
	## with change. Break: form the exchange with change in a loud pair,
	## or gate it as the moves and the swaps are gated (on dcomp < 0: it
	## leaves compression as it is and would never pass, but the tries
	## beside it would be valued).
	var rows := _grain_rows()
	var loud := _stand(false, rows[0], rows[1], [[10, W_VEL_Y, -QUIET]])
	var before := loud.particles.duplicate()
	var read: Array = [_pair(loud, false).loud, _built(loud, false), _built(loud, false, true), _first(loud, false)]
	var ran := _ran(loud, false)
	var quiet := _stand(false, rows[0], rows[1], [[10, W_VEL_Y, 1 - QUIET]])
	var quiet_loud := _pair(quiet, false).loud
	var quiet_ran := _ran(quiet, false)
	var got: Array = [read, ran[3], ran[4], _upper_reset(loud, before), quiet_loud, quiet_ran[3], quiet.cell_of_particle(0)]
	var expected: Array = [[true, NOT_BUILT, NOT_BUILT, [NO_NAMED, 5, 0]], NONE_TAKEN, 0, true, false, ONE_CHANGE, 7]
	var ok := got == expected
	var msg := "expected, for the grain's pair with a particle at the quiet speed, [[loud, the builder deduplicated and PLAIN, the pass [the choice, valued, no_receiver]], the run's taken by kind, its no_receiver, every word kept but the credits of a's nine, stored 0, loud one quantum slower, the run's taken then, the grain's cell] %s; got %s" % [
		str(expected), str(got)]
	return H.result("change_nothing_in_loud_pair", ok, msg)


static func _test_only_when_nothing_lowers_compression() -> Dictionary:
	## S7 and S17 (design 6.5, 6.8): the exchange with change is taken
	## only when no candidate of the pass lowers compression: it is formed
	## only when the best so far has dcomp = 0. The grain's pair with
	## 50_000 q of water more in a (index 9) and 50_000 q less in b, whose
	## last particle is 81_072 q (17): a is 50_000 q over a cell and b has
	## room for exactly that. The move down of the 50_000 q relieves a
	## whole and fills b: dcomp = (0 - 50_000) * (0 + 50_000) =
	## -2_500_000_000 (the grain's move relieves less, -16_573 * 83_427),
	## and by the one-class figure its dgrav is 2 * 16_384 * 50_000 *
	## (998_576 - 1_098_576 - 1_048_576 + 50_000) =
	## -1_799_906_918_400_000. It stands after the moves (6 valued: four
	## figures of a, two of b) and the 2 swaps (the grain for an eighth
	## and for the 81_072 q, each a net up into the over-full a). Behind
	## it the exchanges' builder values its 3 tries (the grain for b's
	## first eighth; b to a an eighth and the 81_072 q for the grain) and
	## no exchange with change: 3, where on a fresh choice it values 4 and
	## the grain's exchange with change stands (j_m particle 10, b's first
	## eighth, the receiver a's smallest water, the 50_000 q, particle 9;
	## the grain's figure whatever the fills, both of which stand). The
	## water's share is none (its optimum, 50_000 q, reaches a's least
	## particle: the remainder rule leaves it to the whole move). So the
	## first pass values 6 + 2 + 3 = 11 and takes the move. Then both
	## cells are exactly full and the second pass takes the grain's
	## exchange with change: in b's order the 50_000 q that crossed, index
	## 9, now comes before the eighths (S3: ascending index over the
	## particles in the cell now), so j_m is particle 9, which keeps
	## 33_427 q, and the receiver the 114_499 q, particle 1; 6 moves, 3
	## swaps (the grain against b's three figures), 4 tries and the one
	## exchange with change, 14. The third pass (5 + 8 + 9 + 1 = 23) takes
	## nothing. The run: one move, one exchange with change, 11 + 14 + 23
	## = 48 valued. Break: form the exchange with change whatever the best
	## so far (it could not stand against a relief, so the choice is the
	## same and only the count shows it: 4 behind the move), or form it
	## only on a choice where nothing stands yet.
	var rows_a: Array = [[H.SAND, SEDIMENT, [16_573]], [H.WATER, LIQUID, _run([114_499], 7, [50_000])]]
	var rows_b: Array = [[H.WATER, LIQUID, _run([], 7, [81_072])]]
	var s := _stand(false, rows_a, rows_b)
	var pair := _pair(s, false)
	var behind := LiqSettleChoice.new()
	LiqSettleWhole.moves(pair, behind, true, false)
	LiqSettleWhole.swaps(pair, behind, true, false)
	var standing: Array = [behind.kind, behind.i, behind.dcomp, behind.dgrav, behind.valued]
	var tally := LiqSettleTally.new()
	LiqSettleWhole.exchanges(pair, behind, true, false, tally)
	var gated: Array = [behind.kind, behind.i, behind.valued, tally.no_receiver]
	var read: Array = [_fills(s, false), LiqSettle.gravity_open(pair), standing, gated, _built(s, false)]
	var passes: Array = [_pass(pair, s), _pass(pair, s), _pass(pair, s)]
	var ran := _ran(_stand(false, rows_a, rows_b), false)
	var move: Array = [MOVE_AB, 9, 0, -1, 0, -1, -1, 0, -2_500_000_000, -1_799_906_918_400_000]
	var read_expected: Array = [
		[FRAC_ONE + 50_000, FRAC_ONE - 50_000], true, [MOVE_AB, 9, -2_500_000_000, -1_799_906_918_400_000, 8], [MOVE_AB, 9, 11, 0],
		[CHANGE, 0, 0, 1, 0, 10, 9, 16_573, 0, GRAIN_DGRAV, 4, 0],
	]
	var passes_expected: Array = [[move, 11, 0], [[CHANGE, 0, 0, 1, 0, 9, 1, 16_573, 0, GRAIN_DGRAV], 14, 0], [NO_NAMED, 23, 0]]
	var ran_expected: Array = [
		[7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7, 7],
		[16_573, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 33_427, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 81_072],
		[FRAC_ONE, FRAC_ONE], [0, 1, 0, 0, 0, 0, 0, 1], 0, 48,
	]
	var ok := read == read_expected and passes == passes_expected and ran == ran_expected
	var msg := "expected [the fills, the guard open, the best of the moves and the swaps [kind, i, dcomp, dgrav, valued], behind it the exchanges' builder [kind, i, valued in all, no_receiver], the builder on a fresh choice [kind, i, dir, klass, m, giver, receiver, amount, dcomp, dgrav, valued, no_receiver]] %s, the three passes [the choice, valued, no_receiver] %s and the run [cells, amounts, fills, taken by kind, no_receiver, valuations_most] %s; got %s, %s, %s" % [
		str(read_expected), str(passes_expected), str(ran_expected), str(read), str(passes), str(ran)]
	return H.result("change_only_when_nothing_lowers_compression", ok, msg)


static func _ended(rows_a: Array, rows_b: Array, words: Array = []) -> Array:
	## A vertical scene passed once: [the fills before, the guard open,
	## the first pass (_pass), the cells, the amounts and the fills after
	## it, the books kept].
	var s := _stand(false, rows_a, rows_b, words)
	var pair := _pair(s, false)
	var fills := _fills(s, false)
	var open := LiqSettle.gravity_open(pair)
	var books := LiqSettle.books(s)
	var first := _pass(pair, s)
	return [fills, open, first, _cells(s), _amounts(s), _fills(s, false), LiqSettle.books(s) == books]


static func _test_amounts_at_the_ends() -> Dictionary:
	## S17 with amounts at the ends of their range (design risk 14:
	## chemistry may shrink a particle to any amount; liquids 4, R75: an
	## amount is 1 to FRAC_ONE): four vertical pairs, no assert, the books
	## kept, each value by the header's figure.
	## A grain of 1 q. a holds sand of 1 q (index 0), water of 131_071 q
	## (1) and seven eighths (2 to 8) over b's eight eighths (9 to 16).
	## need = 1: b's first eighth passes one quantum to the 131_071 q and
	## keeps 131_071; dgrav = -2 * 1 * 24_576 * 1_048_576 = -51_539_607_552.
	## The giver's energy, 262_143, passes floor(262_143 * 1 / 131_072) =
	## 1. The pass values the grain's 8 (change_grain_value's counts).
	## A giver and a receiver of a whole cell. a holds the grain of 16_573
	## q (0) and one water particle of 1_032_003 q (1) over b's one water
	## particle of FRAC_ONE (2). The giver passes 16_573 q of its whole
	## cell and the receiver then holds a whole cell: the amounts 16_573,
	## 1_048_576 and 1_032_003; the grain's figure. 3 moves, 1 swap, 2
	## tries and the exchange with change: 7.
	## A particle of FRAC_ONE crossing, and a giver left with 1 q. a holds
	## one mercury particle of a whole cell (0) over b's seven water
	## eighths (1 to 7) and one of 131_073 q (8): b is a quantum over a
	## cell, and nothing relieves it (every particle of b is more than
	## the quantum). The guard is open ((221_184 + 1) * (1_048_576 +
	## 1_048_577 + 1_048_576) = 695_788_068_865, under 2^40). The mercury's
	## walk sums 917_504 at seven and 1_048_577 at eight, a quantum past
	## it: the try of seven puts b further over; the try of eight carries
	## the net quantum up and leaves compression as it is (a a quantum
	## over, b full: 1 - 1); and the exchange with change crosses the
	## seven eighths, need = 1_048_576 - 917_504 = 131_072 of j_m's
	## 131_073, to the first of the seven (a holds no water). By the
	## header's figure with t = s_a = F: dgrav = -2 * 1_048_576 * 204_800 *
	## 1_048_576 = -450_359_962_737_049_600, which is the try of eight's
	## less the quantum of water that try lifts as well, 2 * 16_384 *
	## 1_048_576 = 34_359_738_368: the exchange with change is strictly
	## under it and stands. j_m keeps 1 q, alive (R184: its class stands
	## in b), the receiver holds 262_144 q in a, the fills stand at
	## FRAC_ONE and FRAC_ONE + 1. 3 moves, 2 swaps, 4 tries (the two; b to
	## a an eighth and the 131_073 q for the mercury) and the one exchange
	## with change (from below the two find no receiver, and would not
	## have stood): 10.
	## 1 q from below. a holds eight mercury eighths (0 to 7) over b's
	## water of 1 q (8), mercury of 131_071 q (9) and seven mercury
	## eighths (10 to 16). b to a the water's walk of a's mercury passes
	## it at the first eighth: one quantum of mercury passes down from
	## particle 0 to b's 131_071 q and the quantum of water crosses up.
	## With s_a = F, s_b = F - 1 and t = 1: dgrav = -2 * 1 * 204_800 * (F +
	## F - (F - 1) - 1) = -2 * 204_800 * 1_048_576 = -429_496_729_600. 4
	## moves, 8 swaps (each mercury eighth of a for the quantum), 9 tries
	## and the one exchange with change: 22.
	## Break: refuse a remainder of 1 q or a giver left with 1 q (a dust
	## threshold, design 2), read need < amount[j_m] as need <=, or cap a
	## crossing particle under FRAC_ONE.
	var eights: Array = [[H.WATER, LIQUID, _run([], 8)]]
	var one := _ended([[H.SAND, SEDIMENT, [1]], [H.WATER, LIQUID, _run([131_071], 7)]], eights, [[9, W_ENERGY, 262_143]])
	var one_state := _stand(false, [[H.SAND, SEDIMENT, [1]], [H.WATER, LIQUID, _run([131_071], 7)]], eights, [[9, W_ENERGY, 262_143]])
	_pass(_pair(one_state, false), one_state)
	var one_energy: Array = [one_state.particle(9, W_ENERGY), one_state.particle(1, W_ENERGY)]
	var whole := _ended([[H.SAND, SEDIMENT, [16_573]], [H.WATER, LIQUID, [1_032_003]]], [[H.WATER, LIQUID, [FRAC_ONE]]])
	var crossing := _ended([[H.MERCURY, LIQUID, [FRAC_ONE]]], [[H.WATER, LIQUID, _run([], 7, [EIGHTH + 1])]])
	var below := _ended([[H.MERCURY, LIQUID, _run([], 8)]], [[H.WATER, LIQUID, [1]], [H.MERCURY, LIQUID, _run([131_071], 7)]])
	var got: Array = [one, one_energy, whole, crossing, below]
	var full: Array = [FRAC_ONE, FRAC_ONE]
	var expected: Array = [
		[
			full, true, [[CHANGE, 0, 0, 1, 0, 9, 1, 1, 0, -51_539_607_552], 8, 0], [7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7],
			[1, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 131_071, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH], full, true,
		],
		[262_142, 1],
		[full, true, [[CHANGE, 0, 0, 1, 0, 2, 1, 16_573, 0, GRAIN_DGRAV], 7, 0], [7, 4, 7], [16_573, FRAC_ONE, 1_032_003], full, true],
		[
			[FRAC_ONE, FRAC_ONE + 1], true, [[CHANGE, 0, 0, 1, 7, 8, 1, EIGHTH, 0, -450_359_962_737_049_600], 10, 0], [7, 4, 4, 4, 4, 4, 4, 4, 7],
			[FRAC_ONE, 2 * EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 1], [FRAC_ONE, FRAC_ONE + 1], true,
		],
		[
			full, true, [[CHANGE, 8, 1, 0, 0, 0, 9, 1, 0, -429_496_729_600], 22, 0], [4, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7],
			[131_071, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 1, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH], full, true,
		],
	]
	var crossing_pair := _pair(_stand(false, [[H.MERCURY, LIQUID, [FRAC_ONE]]], [[H.WATER, LIQUID, _run([], 7, [EIGHTH + 1])]]), false)
	var try_of_eight := LiqSettlePotential.transfer_pair(crossing_pair.rho, crossing_pair.sums_a, crossing_pair.sums_b, 0, FRAC_ONE, 1, -FRAC_ONE - 1, crossing_pair.hh_a)
	var ok := got == expected and try_of_eight == -450_359_962_737_049_600 + 34_359_738_368
	var msg := "expected, for a grain of 1 q, [the giver's and the receiver's energy after], a giver and a receiver of a whole cell, a whole-cell particle crossing with its giver left 1 q, and 1 q from below, each [the fills, the guard open, the pass [[kind, i, dir, klass, m, giver, receiver, amount, dcomp, dgrav], valued, no_receiver], the cells, the amounts and the fills after, the books kept] %s, and the try of eight's dgrav %d; got %s and %d" % [
		str(expected), -450_359_962_737_049_600 + 34_359_738_368, str(got), try_of_eight]
	return H.result("change_amounts_at_the_ends", ok, msg)


static func _below_rows() -> Array:
	## Rows of _stand for the exchange with change from below: a holds
	## five mercury particles, 100_000, 200_000, 250_000, 250_000 and
	## 248_576 q (indices 0 to 4), a whole cell; b mercury of 50_000 q
	## (5), water of 262_144 q (6), five water eighths (7 to 11) and water
	## of 81_072 q (12), a whole cell.
	return [
		[[H.MERCURY, LIQUID, [100_000, 200_000, 250_000, 250_000, 248_576]]],
		[[H.MERCURY, LIQUID, [50_000]], [H.WATER, LIQUID, _run([2 * EIGHTH], 5, [81_072])]],
	]


static func _test_from_below() -> Dictionary:
	## S17's second direction (design 6.8: "signs reversed for b to a"):
	## the particle that crosses whole leaves the lower cell, the group
	## and j_m are the upper cell's, and the receiver is sought in the
	## lower cell and among the m - 1 that cross down. A vertical pair, a
	## full of mercury in five particles (100_000, 200_000, 250_000,
	## 250_000 and 248_576 q, indices 0 to 4) over b's mercury of 50_000 q
	## (5), water of 262_144 q (6), five water eighths (7 to 11) and water
	## of 81_072 q (12), both exactly full; rho = [221_184, 16_384].
	## a to b nothing passes. Each mercury particle's walk of b's water
	## passes it at the first particle, the 262_144 q, m = 1: the try (a
	## net up into the full a) is refused, and the exchange with change
	## finds no receiver, a holding no water and nothing crossing back.
	## Each of the five would have stood (worth -2 * t * 204_800 *
	## (1_048_576 + 1_048_576 - 50_000 - t) by the header's figure, with
	## nothing standing before it), so no_receiver counts 5.
	## b to a. The water of 262_144 q, particle 6: its walk of a's mercury
	## sums 100_000 and then 300_000, passing it at m = 2; the tries (a
	## net 162_144 q up, a net 37_856 q down) each put a cell over; need =
	## 262_144 - 100_000 = 162_144 of j_m's 200_000 (particle 1); the
	## receiver is the smallest mercury of b and of the one that crosses
	## (particle 0, 100_000 q): b's 50_000 q, particle 5. By the header's
	## figure with s_a = F, s_b = 50_000 and t = 262_144: dgrav = -2 *
	## 262_144 * 204_800 * (2_097_152 - 50_000 - 262_144) = -2 * 262_144 *
	## 204_800 * 1_785_008 = -191_663_774_577_459_200. The eighths' (need
	## 31_072 of particle 1 to particle 5) and the 81_072 q's (the walk
	## passes at the 100_000 q, m = 1: 81_072 of particle 0 to particle 5)
	## carry less and are not under it. So the builder values 10 tries (5
	## a to b; 2, 2 and 1 b to a) and 3 exchanges with change, 13, and the
	## pass 8 moves (four figures a side), 15 swaps (each of a's five on
	## its own against b's three water figures) and those 13: 36.
	## Applied: the water crosses up to its mirror, (114_688, 262_143 -
	## 139_264 = 122_879); mercury 0 crosses down to (81_920, 262_143 -
	## 73_728 = 188_415); particle 1 keeps 37_856 q and particle 5 holds
	## 212_144 q, neither moved. a then holds 786_432 q of mercury under
	## the 262_144 q of water, b 312_144 q of mercury under 736_432 q of
	## water.
	## No receiver from below, and a whole particle rising. Three classes,
	## rho = [221_184, 40_960, 16_384]: a full of mercury eighths (indices
	## 0 to 7) over b's water of 100_000 q (8) and sand of 948_576 q (9),
	## both exactly full. a to b each mercury eighth's walk of b's sand
	## passes it at the one particle, m = 1, and a holds no sand: no
	## receiver, eight times (each upper particle on its own), each a
	## passage that would have stood (-2 * 131_072 * 180_224 * (2_097_152 -
	## 131_072) = -92_886_742_314_516_480, nothing standing before it); its
	## walk of b's water falls short. b to a the water's walk of a's
	## mercury passes it at the first eighth, m = 1, and b holds no
	## mercury: no receiver, counted too, the first from below (it would
	## be worth -2 * 100_000 * 1_997_152 * 221_184 + 2 * 100_000 * 1_048_576
	## * 16_384 + 2 * 100_000 * 948_576 * 40_960 = -77_140_905_164_800_000:
	## the mercury a cell down less its own depth, the water a cell up,
	## and b's sand lifted by the mercury under it). The sand's walk of
	## a's mercury sums 917_504 at seven and 1_048_576 at eight, passing it:
	## the two tries put a cell over; need = 948_576 - 917_504 = 31_072 of
	## the eighth eighth (7), seven crossing down, the receiver the first
	## of them (0). By the header's figure, the sand the lighter of the
	## two (b's water lies on top either way), with t = 948_576 of mercury
	## down, s_a = F, s_b = 0: dgrav = -2 * 948_576 * 180_224 * (2_097_152 -
	## 948_576) = -392_712_287_208_603_648. It stands: the sand particle
	## rises whole, i 9 leaving b, class 0, m 7, giver 7, receiver 0. The
	## builder values 19 tries (two for each of a's eight, one for the
	## water, two for the sand) and the one exchange with change, 20, and
	## the pass 3 moves, 16 swaps and those 20: 39; no_receiver is 9.
	## Break: seek the receiver in the upper cell for either
	## direction, value b to a with a to b's signs (the mercury would be
	## drawn from b's 50_000 q and the potential's guard stops the twin),
	## pass the remainder upward, skip the second direction, or count the
	## passages refused in one direction alone.
	var rows := _below_rows()
	var s := _stand(false, rows[0], rows[1])
	var built: Array = [_built(s, false), _built(s, false, true).slice(0, 10)]
	var pair := _pair(s, false)
	var kept_before: Array = [_words(s, 1, MOVED), _words(s, 5, MOVED)]
	var first := _pass(pair, s)
	var after: Array = [
		_cells(s), _amounts(s), Array(pair.sums_a), Array(pair.sums_b), pair.fill_a, pair.fill_b, _words(s, 6, [W_POS_X, W_POS_Y]),
		_words(s, 0, [W_POS_X, W_POS_Y]), [_words(s, 1, MOVED), _words(s, 5, MOVED)] == kept_before,
	]
	var three := _stand(false, [[H.MERCURY, LIQUID, _run([], 8)]], [[H.WATER, LIQUID, [100_000]], [H.SAND, SEDIMENT, [948_576]]])
	var three_pair := _pair(three, false)
	var rising: Array = [
		Array(three_pair.rho), LiqSettlePotential.transfer_pair(three_pair.rho, three_pair.sums_a, three_pair.sums_b, 0, EIGHTH, 1, -EIGHTH, three_pair.hh_a),
		LiqSettlePotential.transfer_pair(three_pair.rho, three_pair.sums_a, three_pair.sums_b, 2, -100_000, 0, 100_000, three_pair.hh_a), _built(three, false),
		_pass(three_pair, three), _cells(three), _amounts(three),
	]
	var risen: Array = [CHANGE, 9, 1, 0, 7, 7, 0, 31_072, 0, -392_712_287_208_603_648]
	var rising_expected: Array = [
		[221_184, 40_960, 16_384], -92_886_742_314_516_480, -77_140_905_164_800_000, risen + [20, 9], [risen, 39, 9], [7, 7, 7, 7, 7, 7, 7, 4, 7, 4],
		[162_144, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 100_000, 100_000, 948_576],
	]
	var change: Array = [CHANGE, 6, 1, 0, 1, 1, 5, 162_144, 0, -191_663_774_577_459_200]
	var built_expected: Array = [change + [13, 5], change]
	var after_expected: Array = [
		[7, 4, 4, 4, 4, 7, 4, 7, 7, 7, 7, 7, 7], [100_000, 37_856, 250_000, 250_000, 248_576, 212_144, 2 * EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 81_072],
		[786_432, 262_144], [312_144, 736_432], FRAC_ONE, FRAC_ONE, [114_688, 122_879], [81_920, 188_415], true,
	]
	var ok := built == built_expected and first == [change, 36, 5] and after == after_expected and rising == rising_expected
	var msg := "expected the builder [kind, i, dir, klass, m, giver, receiver, amount, dcomp, dgrav, valued, no_receiver] and its PLAIN best %s, the pass [the choice, valued, no_receiver] %s and after it [cells, amounts, sums_a, sums_b, fill_a, fill_b, the place of the water that crossed, of the mercury that crossed, giver and receiver unmoved] %s, and for mercury eighths over water and sand [rho, what a mercury eighth's passage through the sand would be worth, the water's through the mercury, the builder, the pass, the cells and the amounts after it] %s; got %s, %s, %s, %s" % [
		str(built_expected), str([change, 36, 5]), str(after_expected), str(rising_expected), str(built), str(first), str(after), str(rising)]
	return H.result("change_from_below", ok, msg)


static func _level_rows() -> Array:
	## Rows of _stand for an interface an exchange with change levels: a
	## holds two mercury particles of 300_000 q (indices 0, 1) and water
	## of 448_576 q (2); b eight water eighths (3 to 10). Both are exactly
	## full.
	return [[[H.MERCURY, LIQUID, [300_000, 300_000]], [H.WATER, LIQUID, [448_576]]], [[H.WATER, LIQUID, _run([], 8)]]]


static func _test_horizontal_levels_an_interface() -> Dictionary:
	## S17 in a horizontal pair (design 6.8: inside S8's walk, which is of
	## every pair), and the deduplication of its particle (the plan's
	## decision 2). On a floor, a holding two mercury particles of 300_000
	## q (indices 0, 1) and water of 448_576 q (2) beside b's eight water
	## eighths (3 to 10), both exactly full. Every move, the one swap
	## valued (a mercury for an eighth, a net 168_928 q into b) and the
	## tries put a cell over: the mercury's walk passes it at b's third
	## eighth (393_216), the try of two carrying a net 37_856 q into b and
	## the try of three a net 93_216 q into a. The exchange with change:
	## need = 300_000 - 262_144 = 37_856 of j_m (particle 5), two eighths
	## crossing back (m 2), and the receiver the smallest water of a and
	## of those two: the first of them, particle 3 (a's own is 448_576 q).
	## By the header's figure with hh = 0, s_a = 600_000, s_b = 0: dgrav =
	## -2 * 300_000 * 204_800 * (600_000 - 300_000) =
	## -36_864_000_000_000_000: half of a's mercury crosses and the
	## interface stands level, 300_000 q of mercury in each cell. A
	## horizontal pair deduplicates the particle: a's second mercury is
	## the first's equal and is not valued, so the builder values 2 tries
	## and 1 exchange with change a to b and 1 try b to a (an eighth for
	## a mercury; its exchange with change finds no mercury in b and
	## would not have stood at -2 * 131_072 * 204_800 * (600_000 -
	## 131_072)): 4, and under PLAIN 3 + 3 + 8 = 14 with the same best. The
	## pass values 3 moves, 1 swap and those 4: 8.
	## Applied: mercury 0 lands at its mirror across the face x = 131_072,
	## (262_143 - 81_920 = 180_223, 73_728), its x velocity and carry
	## zeroed and those of y kept (laid at (100, 200) and (3, 4)); eighths
	## 3 and 4 land at 262_143 - 147_456 = 114_687 and 262_143 - 180_224 =
	## 81_919; particle 3 holds 168_928 q and j_m 93_216 q. The second
	## pass finds the interface level and takes nothing: 4 + 3 moves, 2 +
	## 3 swaps, 8 tries and 6 exchanges with change, each of which rises
	## or changes nothing (and the one pair of keys now held in both
	## cells has g = 0: no exchange share): 26. The run takes the one
	## exchange with change, 8 + 26 = 34 valued.
	## The same particles in a vertical pair value each upper particle on
	## its own (the pair has a pace, pair.sink: S18 holds each its own
	## credit, and both are due on the 65_536 laid): 2
	## tries and 1 exchange with change for each mercury of a and the 1
	## try from below, 7, and 14 under PLAIN; the best is the first
	## mercury's, at -2 * 300_000 * 204_800 * (1_048_576 + 600_000 -
	## 300_000) = -165_713_018_880_000_000, the second's equal value not
	## standing against it.
	## Break: mirror a crossing on the wrong axis, deduplicate the upper
	## particle of a vertical pair or nothing in a horizontal one, or
	## leave the m - 1 where they were.
	var rows := _level_rows()
	var motion: Array = [[0, W_VEL_X, 100], [0, W_VEL_Y, 200], [0, W_CARRY_X, 3], [0, W_CARRY_Y, 4]]
	var s := _stand(true, rows[0], rows[1], motion)
	var built: Array = [_built(s, true), _built(s, true, true)]
	var pair := _pair(s, true)
	var first := _pass(pair, s)
	var after: Array = [
		_cells(s), _amounts(s), Array(pair.sums_a), Array(pair.sums_b), _words(s, 0, MOVED), _words(s, 3, [W_POS_X, W_POS_Y]), _words(s, 4, [W_POS_X, W_POS_Y]),
		_words(s, 5, [W_POS_X, W_POS_Y]),
	]
	var second := _pass(pair, s)
	var ran := _ran(_stand(true, rows[0], rows[1], motion), true)
	var plain := _ran(_stand(true, rows[0], rows[1], motion), true, LiqSettle.PLAIN)
	var upright := _stand(false, rows[0], rows[1])
	var upright_built: Array = [_built(upright, false), _built(upright, false, true)]
	var change: Array = [CHANGE, 0, 0, 1, 2, 5, 3, 37_856, 0, -36_864_000_000_000_000]
	var cells: Array = [6, 5, 5, 5, 5, 6, 6, 6, 6, 6, 6]
	var amounts: Array = [300_000, 300_000, 448_576, 168_928, EIGHTH, 93_216, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH]
	var after_expected: Array = [
		cells, amounts, [300_000, 748_576], [300_000, 748_576], [180_223, 73_728, 0, 200, 0, 4], [114_687, 73_728], [81_919, 73_728], [147_456, 90_112],
	]
	var ran_expected: Array = [cells, amounts, [FRAC_ONE, FRAC_ONE], ONE_CHANGE, 0, 34]
	var upright_change: Array = [CHANGE, 0, 0, 1, 2, 5, 3, 37_856, 0, -165_713_018_880_000_000]
	var ok := (built == [change + [4, 0], change + [14, 0]] and first == [change, 8, 0] and after == after_expected and second == [NO_NAMED, 26, 0]
		and ran == ran_expected and plain.slice(0, 5) == ran_expected.slice(0, 5) and upright_built == [upright_change + [7, 0], upright_change + [14, 0]])
	var msg := "expected the builder [kind, i, dir, klass, m, giver, receiver, amount, dcomp, dgrav, valued, no_receiver] deduplicated and PLAIN %s, the first pass %s, after it [cells, amounts, sums_a, sums_b, the (pos, vel, carry) of the mercury that crossed, the places of the two eighths that crossed, of j_m] %s, the second pass %s, the run [cells, amounts, fills, taken by kind, no_receiver, valuations_most] %s, deduplicated and (its first five) PLAIN, and for the same particles in a vertical pair the builder deduplicated and PLAIN %s; got %s, %s, %s, %s, %s, PLAIN %s, %s" % [
		str([change + [4, 0], change + [14, 0]]), str([change, 8, 0]), str(after_expected), str([NO_NAMED, 26, 0]), str(ran_expected),
		str([upright_change + [7, 0], upright_change + [14, 0]]), str(built), str(first), str(after), str(second), str(ran), str(plain), str(upright_built)]
	return H.result("change_horizontal_levels_an_interface", ok, msg)


static func _test_not_in_closed_pass() -> Dictionary:
	## N5 (design 7.3) and ruling R182: in a pass the gravity guard closed
	## there are no exchanges and no exchanges with change, and the
	## exchanges' builder gates its own closed pass, as the moves', the
	## swaps' and the exchange shares' builders do: the stage asks it
	## whatever the guard and hands it the guard it read. The grain's pair
	## (_grain_rows), whose guard is open: handed gravity false the
	## builder values nothing, names nothing and counts no receiver
	## missed; handed the guard as it reads, the grain's exchange with
	## change stands. And a pass the guard closes by itself: the grain's
	## pair with two whole-cell particles of mercury more in each cell,
	## both then 3_145_728 q. The guard: (221_184 + 1) * (1_048_576 +
	## 3_145_728 + 1_048_576) = 221_185 * 5_242_880 = 1_159_646_412_800, at
	## least 2^40 = 1_099_511_627_776: closed. Both cells are 2_097_152 q
	## over, before and after any candidate, so a net t passing either way
	## changes compression by 2 * t * t: nothing relieves, and the grain's
	## exchange with change, which leaves compression as it is and would
	## be worth its figure, is not formed. The pass values 6 moves (four
	## figures of a, two of b) and 12 swaps (the upper particles each on
	## its own: the grain against b's two figures, each of a's eight
	## waters and its two mercuries against one), 18, and takes nothing,
	## one pass counted closed; the run leaves every word but the credits
	## of a's eleven particles, which S18 stores 0 at the pair's end (a
	## closed pass reads no gravity, so nothing descends and no particle
	## is a holder; derived again with the plan's Task 9). Break: form the
	## exchanges or the exchange with change whatever the guard (the
	## try's transfer is what N5 bounds), or leave the gate to the stage
	## (a builder called with a closed guard would then form gravity).
	var rows := _grain_rows()
	var s := _stand(false, rows[0], rows[1])
	var pair := _pair(s, false)
	var shut := LiqSettleChoice.new()
	var shut_tally := LiqSettleTally.new()
	LiqSettleWhole.exchanges(pair, shut, false, false, shut_tally)
	var handed: Array = [LiqSettle.gravity_open(pair), _named(shut) + [shut.valued, shut_tally.no_receiver], _built(s, false).slice(0, 2)]
	var crowd: Array = [H.MERCURY, LIQUID, [FRAC_ONE, FRAC_ONE]]
	var rows_a: Array = rows[0]
	var rows_b: Array = rows[1]
	var crowded := _stand(false, rows_a + [crowd], rows_b + [crowd])
	var crowded_pair := _pair(crowded, false)
	var would := LiqSettlePotential.comp_change(3 * FRAC_ONE, 3 * FRAC_ONE - EIGHTH, 0) + LiqSettlePotential.comp_change(3 * FRAC_ONE, 3 * FRAC_ONE + EIGHTH, 0)
	var before := crowded.particles.duplicate()
	var tally := LiqSettleTally.new()
	var first := LiqSettle.choose(crowded_pair, crowded, false, tally)
	var closed: Array = [
		_fills(crowded, false), LiqSettle.gravity_open(crowded_pair), would, _built(crowded, false), _named(first), first.valued, tally.passes_closed,
		tally.no_receiver, _ran(crowded, false)[3], _upper_reset(crowded, before),
		_lines("static func exchanges(", "\\bif pair\\.loud or not gravity or pair\\.rho\\.size\\(\\) < 2:"),
		_lines("static func choose(", "\\bLiqSettleWhole\\.exchanges\\(pair, best, gravity, plain, tally\\)", STAGE_SOURCE),
		_lines("static func choose(", "\\bif gravity\\b", STAGE_SOURCE),
	]
	var handed_expected: Array = [true, NOT_BUILT, [CHANGE, 0]]
	var closed_expected: Array = [[3 * FRAC_ONE, 3 * FRAC_ONE], false, 2 * EIGHTH * EIGHTH, NOT_BUILT, NO_NAMED, 18, 1, 0, NONE_TAKEN, true, 1, 1, 0]
	var ok := handed == handed_expected and closed == closed_expected
	var msg := "expected, for the grain's pair, [the guard open, the builder handed a closed guard [kind, i, dir, klass, m, giver, receiver, amount, dcomp, dgrav, valued, no_receiver], the builder's kind and particle with the guard as read] %s, and crowded past the guard [the fills, the guard open, the dcomp of an eighth passing, the builder, the pass's choice, its valuations, passes_closed, no_receiver, the run's taken by kind, every word kept but the credits of a's eleven, stored 0, the builder's one gate line, the stage's one unconditional call, its lines gating on the guard] %s; got %s, %s" % [
		str(handed_expected), str(closed_expected), str(handed), str(closed)]
	return H.result("change_not_in_closed_pass", ok, msg)


static func _light_props() -> CellProps:
	## The fixture's table and a tenth substance, Light (id 9), a liquid
	## authored at 600 ppm, steam's density: density_q floor(600 * 2^20 /
	## 10^6) = 629, so its class is 629 >> 6 = 9, steam's class.
	var p := L.props()
	p.add_ppm("Light", SubstanceDef.Phase.LIQUID, 600, 1_000_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	return p


static func _test_out_particles_absent() -> Dictionary:
	## S4 on the exchange with change (design 6.3, 6.8: "every particle in
	## it taking part"), and the plan's Review Focus on a dead particle.
	## A dead particle is no receiver. The grain's pair with a dead water
	## particle (amount 0, index 1) laid in a before the 114_499 q (2) and
	## the seven eighths (3 to 9); b's eighths are 10 to 17. The dead
	## particle is absent to the stage: the receiver is the 114_499 q,
	## particle 2 (were the dead one read it would be the smallest, and
	## the pair's applier stops on a dead receiver); after the pass it
	## still holds 0 with every word it had.
	## j_m takes part. The table's tenth substance here, Light, is a
	## liquid of steam's class, 9 (_light_props). A vertical pair, rho =
	## [16_384, 9]: a holds a water eighth (index 0) and seven Light
	## eighths (1 to 7); b a steam eighth (8, gas beside liquid: out),
	## Light of 262_144 q (9) and five Light eighths (10 to 14); both
	## full, b's class sum of 9 the whole cell. The water's walk of class 9
	## passes the steam over: its first particle is the 262_144 q, which
	## passes the eighth at m = 1, so the try is refused (a net eighth up)
	## and the exchange with change takes need = 131_072 from particle 9
	## to a's first Light eighth (1): by the header's figure with t = s_a
	## = m, -2 * 131_072 * (16_384 - 9) * 1_048_576 =
	## -4_501_125_726_208_000. Were the steam walked it would reach the
	## eighth exactly and there would be an exchange and no exchange with
	## change. The builder values 3 tries (that one; b to a the 262_144 q
	## and an eighth for the water) and the one exchange with change, 4;
	## in the pass the swap of the water for a Light eighth has the same
	## value and stands first, and after a run the steam is where it was
	## with every word it had.
	## A flying particle of the key is no receiver. Stage 3 reads a
	## holding water of 20_000 q (index 0) over b's mercury of 300_000 q
	## (1) and water of 200_000 q (2): both cells AIR and b, at 500_000 q,
	## with room for the 20_000 q, so particle 0 is in flight, out. After
	## stage 3 mercury of 560_000 q (3) and water of 560_000 q (4) arrive
	## in a and water of 600_000 q (5) in b; by stage 3's fill of b neither
	## of a's two fits, and b's majority, mercury, is no lighter than
	## either, so both are carried and take part. a holds 1_140_000 q and
	## b 1_100_000 q, both over a cell, and on a fresh choice no try
	## lowers compression (the mercury for b's first water carries a net
	## 360_000 q down, for both a net 240_000 q up; each adds more than it
	## relieves). The mercury's walk of b's water sums 200_000 and then
	## 800_000, passing it at m = 2: need = 560_000 - 200_000 = 360_000 of
	## j_m (5). Of water's key the source cell holds the flying 20_000 q,
	## the smallest of all, and the 560_000 q; the one that crosses is
	## 200_000 q: the receiver is that one, particle 2, the flying
	## particle being no candidate. By the header's figure with s_a =
	## 560_000, s_b = 300_000 and t = 560_000: dgrav = -2 * 560_000 *
	## 204_800 * (1_048_576 + 560_000 - 300_000 - 560_000) = -2 * 560_000 *
	## 204_800 * 748_576 = -171_705_368_576_000_000. The builder values 6
	## tries (the mercury's two; a's water for b's mercury, which falls
	## short; b to a the mercury, the 200_000 q and the 600_000 q, one
	## each) and 3 exchanges with change (the mercury's; from below the
	## mercury's, to b's 200_000 q, which rises; the 200_000 q's, to b's
	## mercury, which is less of a descent): 9. Applied, the mercury is in
	## b, particle 2 in a holding 560_000 q, j_m keeps 240_000 q, and the
	## flying particle has every word it had.
	## Break: seek the receiver over every live particle of the key (the
	## flying 20_000 q), over every particle listed (the dead one), or
	## walk the class over its out particles.
	var rows := _grain_rows()
	var dead_rows: Array = [[H.SAND, SEDIMENT, [16_573]], [H.WATER, LIQUID, [0]], [H.WATER, LIQUID, _run([114_499], 7)]]
	var d := _stand(false, dead_rows, rows[1])
	var d_pair := _pair(d, false)
	var dead_words := _all_words(d, 1)
	var dead: Array = [Array(d_pair.members(0)).has(1), _built(d, false), _pass(d_pair, d)[0], d.particle(2, W_AMOUNT), _all_words(d, 1) == dead_words]
	var dead_change: Array = [CHANGE, 0, 0, 1, 0, 10, 2, 16_573, 0, GRAIN_DGRAV]
	var dead_expected: Array = [false, dead_change + [3, 0], dead_change, EIGHTH, true]
	var p := _light_props()
	var light := p.id_of("Light")
	var c := _laid(_column(p), false, [[H.WATER, LIQUID, [EIGHTH]], [light, LIQUID, _run([], 7)]],
		[[H.STEAM, GAS, [EIGHTH]], [light, LIQUID, _run([2 * EIGHTH], 5)]])
	var c_pair := _pair(c, false)
	var steam_words := _all_words(c, 8)
	var x := -4_501_125_726_208_000
	var walked: Array = [
		Array(c_pair.rho), c_pair.class_at(8) == c_pair.class_at(9), c_pair.takes_part(8), Array(c_pair.sums_b), _built(c, false), _first(c, false)[0],
	]
	LiqSettle.run_pair(c, 4, 7, false)
	walked.append_array([c.cell_of_particle(8), _all_words(c, 8) == steam_words])
	var walked_expected: Array = [
		[16_384, 9], true, false, [0, FRAC_ONE], [CHANGE, 0, 0, 1, 0, 9, 1, EIGHTH, 0, x, 4, 0], [SWAP, 0, 0, -1, 0, -1, -1, 0, 0, x], 7, true,
	]
	var t := L.settle_pair(false)
	_lay_rows(t, false, [[H.WATER, LIQUID, [20_000]]], [[H.MERCURY, LIQUID, [300_000]], [H.WATER, LIQUID, [200_000]]], [])
	_form(t)
	_lay_rows(t, false, [[H.MERCURY, LIQUID, [560_000]], [H.WATER, LIQUID, [560_000]]], [[H.WATER, LIQUID, [600_000]]], [])
	_credit(t, false, [])
	LiqCellLists.run(t)
	t.changed.fill(0)
	var t_pair := _pair(t, false)
	var flying_words := _all_words(t, 0)
	var flying: Array = [
		t.type[_a(t)] != FLUID and t.type[_b(t, false)] != FLUID, LiqSettlePair.in_flight(t, 0), t_pair.takes_part(0), t_pair.takes_part(3), t_pair.takes_part(4),
		t_pair.key_of(0) == t_pair.key_of(5), _fills(t, false), LiqSettle.gravity_open(t_pair), _built_on(t_pair),
	]
	var standing := LiqSettleChoice.new()
	LiqSettleWhole.exchanges(t_pair, standing, true, false, null)
	if standing.kind != NONE:
		LiqSettle.apply(t_pair, t, standing)
	flying.append_array([_cells(t), _amounts(t), _all_words(t, 0) == flying_words])
	var flying_expected: Array = [
		true, true, false, true, true, true, [1_140_000, 1_100_000], true, [CHANGE, 3, 0, 1, 1, 5, 2, 360_000, 0, -171_705_368_576_000_000, 9, 0],
		[4, 7, 4, 7, 4, 7], [20_000, 300_000, 560_000, 560_000, 560_000, 240_000], true,
	]
	var ok := dead == dead_expected and walked == walked_expected and flying == flying_expected
	var msg := "expected, with a dead water particle in a, [it is listed in a's order, the builder [kind, i, dir, klass, m, giver, receiver, amount, dcomp, dgrav, valued, no_receiver], the pass's choice, the receiver's amount after, the dead particle's words kept] %s; with steam before b's Light, [rho, the steam and the Light of one class, the steam takes part, sums_b, the builder, the pass's choice, the steam's cell after a run, its words kept] %s; and with a flying particle of the key in a, [neither cell FLUID, particle 0 in flight, takes_part of 0, 3 and 4, particle 0 of j_m's key, the fills, the guard open, the builder, the cells and the amounts after the candidate is applied, the flying particle's words kept] %s; got %s, %s, %s" % [
		str(dead_expected), str(walked_expected), str(flying_expected), str(dead), str(walked), str(flying)]
	return H.result("change_out_particles_absent", ok, msg)


static func _test_asserting_lines() -> Dictionary:
	## The asserts of the exchange with change that no run of a right
	## stage can trip, and the order S7 gives it, each read where it
	## stands (a failed assert cannot be caught; the manner of
	## settle_asserting_lines). In LiqSettleWhole: the particle and the
	## walk's class differ, so the particle is never of j_m's key (S17's
	## "other than i"); the remainder is 1 to one under j_m's amount, so
	## j_m stays alive and its class stays a class of the pair (R184); the
	## exchange with change is asked for after the two tries of its
	## particle and class, in that order in the source, and only where
	## the walk's sum passed the amount. In LiqSettle.apply: the kinds run
	## to the exchange with change; its giver stands in the cell the
	## particle crosses into and its receiver in the cell it left, once
	## the crossings are made; and both fills stand (exactly a_i crossed
	## each way). Break: drop any of them, or ask for the exchange with
	## change before a try.
	var body := L.body_of(FileAccess.get_file_as_string(WHOLE_SOURCE), "static func _exchanges_from(")
	var last_try := body.rfind("_try(pair, best, side, i, kc, m, reached, holder)")
	var asked := body.find("_change(pair, best, side, i, kc, walked, before, holder, tally)")
	var got: Array = [
		_lines("static func _change(", "\\bassert\\(pair\\.class_at\\(i\\) != kc\\b"),
		_lines("static func _change(", "\\bassert\\(need > 0 and need < pair\\.amount_of\\(giver\\)"),
		_lines("static func _exchanges_from(", "\\b_try\\("), _lines("static func _exchanges_from(", "\\b_change\\("),
		last_try >= 0 and asked > last_try, _lines("static func _exchanges_from(", "\\bif reached > amount:"),
		_lines("static func apply(", "\\bassert\\(kind >= LiqSettleChoice\\.MOVE_AB and kind <= LiqSettleChoice\\.CHANGE\\b", STAGE_SOURCE),
		_lines("static func apply(", "\\bassert\\(pair\\.side_of\\(best\\.giver\\) == 1 - best\\.dir and pair\\.side_of\\(best\\.receiver\\) == best\\.dir\\b", STAGE_SOURCE),
		_lines("static func apply(", "\\bassert\\(pair\\.fill_a == fill_a and pair\\.fill_b == fill_b\\b", STAGE_SOURCE),
	]
	var expected: Array = [1, 1, 2, 1, true, 1, 1, 1, 1]
	var ok := got == expected
	var msg := "expected [one line asserting the particle's class is not the walk's, one asserting the remainder's range, two lines of the walk that try and one that asks for the exchange with change, that one after the last try, one line gating it on a sum that passed, and in LiqSettle.apply one line each asserting the kinds to CHANGE, the giver's and the receiver's sides and the fills standing] %s; got %s" % [
		str(expected), str(got)]
	return H.result("change_asserting_lines", ok, msg)
