class_name TestLiquidSettle
extends RefCounted
## Unit tests for the settle stage, stage 14b, standalone (settling design
## 2026-11-23, 6.1's S1, 6.2's S2, 6.5's S7, 6.10's S16, 7.3's N5 and the
## call C11; plan Task 4): the phases and their pairs, the pass loop with
## its cap, the choice, the whole moves, the pass the gravity guard
## closes, the pair of gas alone and the books. Each law stands on a pair
## of a few particles laid by hand with every figure derived in its
## comment (exact T1); the fixture is LiquidTestHelpers' (settle_pair,
## lay, settle_fields): a walled state whose only open cells are the
## pair's, a = width + 1 and b beside or below it, on a floor. The stage
## is called here and by no substep.
##
## What a test of this suite holds a scene to, so that the candidate
## kinds the later tasks add do not move it: the cells the particles end
## in, the moves taken (LiqSettleTally.taken at the two move kinds) and
## the value of the best move, read from LiqSettleWhole.moves on the
## pair as it stands (_moves) and not from the pass's whole choice. A
## changed flag or a word-for-word claim is made only where no candidate
## of any kind can stand (a skipped pair, a pair whose taking-part
## particles all stand in one cell and have no move that descends). The
## one figure that counts every valuation of a pair with particles of
## one key in both cells, valuations_most in settle_pass_cap, is the
## moves' count and says so.
##
## Through the suite m is an eighth of a cell, 131_072 = 2^17, so m * m =
## 2^34 = 17_179_869_184; water's class is 16_384 = 2^14, so rho_w * m *
## m = 2^48 = 281_474_976_710_656; mercury's is 221_184 and steam's 9.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const SOURCE := "res://src/liquids/twin/stage_settle.gd"
const WHOLE_SOURCE := "res://src/liquids/twin/settle_whole.gd"
const CHOICE_SOURCE := "res://src/liquids/twin/settle_choice.gd"
const FRAC_ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
## An eighth of a cell, the spawned particle's amount, 131_072.
const EIGHTH := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const AIR := LiquidConstants.TYPE_AIR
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
const NONE := LiqSettleChoice.NONE
const MOVE_AB := LiqSettleChoice.MOVE_AB
const MOVE_BA := LiqSettleChoice.MOVE_BA
## The six motion words a crossing may touch, in the order the tests
## print them.
const MOVED: Array[int] = [W_POS_X, W_POS_Y, W_VEL_X, W_VEL_Y, W_CARRY_X, W_CARRY_Y]
## The state's arrays the stage may write (S1): the particle buffer, the
## two arrays of the per-cell lists it rebuilds, and the changed flags a
## store of a motion word sets.
const WRITTEN: PackedStringArray = ["particles", "cell_start", "cell_particles", "changed"]


static func run_tests() -> Array:
	return [
		_test_choice_offer(),
		_test_phase_pairings(),
		_test_skipped_pair_untouched(),
		_test_move_down_when_it_fits(),
		_test_level_whole_move(),
		_test_move_two_classes(),
		_test_relief_before_gravity(),
		_test_pv_toward_lower_pressure(),
		_test_loud_pair_takes_only_relief(),
		_test_ties_to_first(),
		_test_pass_cap(),
		_test_guard_closed_pass(),
		_test_gas_alone_relieves(),
		_test_gas_alone_flying_gas_out(),
		_test_gas_beside_liquid_never_moves(),
		_test_flying_particle_untouched(),
		_test_open_grid_edges(),
		_test_stage_writes_particles_only(),
		_test_reversed_walk_equal(),
		_test_books(),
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


static func _open(w: int, h: int) -> LiquidState:
	## A w by h state over the fixture's table with no obstacle at all: a
	## grid with no wall ring (plan Review Focus).
	var pr := L.props()
	var s := LiquidState.new(w, h, pr.size())
	s.set_substance_table(pr)
	return s


static func _eighths(n: int, last: int = EIGHTH) -> Array[int]:
	## n amounts of an eighth of a cell, the last of them `last`.
	var amounts: Array[int] = []
	for _k in range(n):
		amounts.append(EIGHTH)
	if n > 0:
		amounts[n - 1] = last
	return amounts


static func _laid(horizontal: bool, sub_a: int, amounts_a: Array[int], sub_b: int, amounts_b: Array[int], kind: int = LIQUID) -> LiquidState:
	## The fixture with particles of sub_a laid in a (the first of them
	## index 0) and of sub_b in b, all of the one kind, the fields formed
	## and the changed flags cleared.
	var s := L.settle_pair(horizontal)
	L.lay(s, _a(s), sub_a, kind, amounts_a)
	L.lay(s, _b(s, horizontal), sub_b, kind, amounts_b)
	_form(s)
	return s


static func _form(s: LiquidState) -> void:
	## This substep's stage 3 fields over the particles as they lie, the
	## lists among them, and both changed flags cleared, so that a flag
	## read after a run is the run's.
	L.settle_fields(s)
	s.changed.fill(0)


static func _words(s: LiquidState, i: int, words: Array[int]) -> Array:
	## The given words of particle i.
	var got: Array = []
	for word in words:
		got.append(s.particle(i, word))
	return got


static func _cells(s: LiquidState) -> Array:
	## The cell of every particle, in index order.
	var got: Array = []
	for i in range(s.live):
		got.append(s.cell_of_particle(i))
	return got


static func _moves(s: LiquidState, horizontal: bool, plain: bool = false) -> Array:
	## The best of S7's candidates 1 and 2 over the fixture's pair as the
	## state stands, valued with the guard as the stage reads it: [kind,
	## i, dcomp, dgrav, the candidates valued].
	var pair := _pair(s, horizontal)
	var best := LiqSettleChoice.new()
	LiqSettleWhole.moves(pair, best, LiqSettle.gravity_open(pair), plain)
	return [best.kind, best.i, best.dcomp, best.dgrav, best.valued]


static func _run(s: LiquidState, horizontal: bool, flags: int = 0) -> Array:
	## Runs the fixture's pair once with a tally and returns [the cells of
	## the particles, the moves taken a to b, b to a, the pairs capped,
	## the passes closed].
	var tally := LiqSettleTally.new()
	LiqSettle.run_pair(s, _a(s), _b(s, horizontal), horizontal, flags, tally)
	return [_cells(s), tally.taken[MOVE_AB], tally.taken[MOVE_BA], tally.pairs_capped, tally.passes_closed]


static func _tally_row(t: LiqSettleTally) -> Array:
	## Every count of a tally: [taken by kind, passes_closed, pairs_capped,
	## waits, no_receiver, valuations_most, books_bad].
	return [Array(t.taken), t.passes_closed, t.pairs_capped, t.waits, t.no_receiver, t.valuations_most, t.books_bad]


static func _fold(s: LiquidState) -> int:
	## The fold of the particle buffer the state hash makes (exact P7:
	## FNV-1a 64 over every word of every particle up to live).
	var h := FixedMath.FNV_OFFSET
	for at in range(s.live * LiquidConstants.PARTICLE_WORDS):
		h = FixedMath.fnv1a64(h, s.particles[at])
	return h


static func _arrays(s: LiquidState) -> Dictionary:
	## A copy of every PackedInt32Array the state holds, by its name.
	var copies := {}
	for prop in s.get_property_list():
		var usage: int = prop["usage"]
		var member_type: int = prop["type"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0 or member_type != TYPE_PACKED_INT32_ARRAY:
			continue
		var member: String = prop["name"]
		var held: PackedInt32Array = s.get(member)
		copies[member] = held.duplicate()
	return copies


static func _lines(head: String, pattern: String, source: String = SOURCE) -> int:
	## The number of code lines of the function `head` of the source (the
	## stage's, unless another is named) that match the pattern, read with
	## the static guards' scanner (comments and messages left out).
	var text := FileAccess.get_file_as_string(source)
	return TestStaticGuards.findings(L.body_of(text, head), PackedStringArray([pattern]), head).size()


static func _test_choice_offer() -> Dictionary:
	## S7's choice (design 6.5) and the tally: LiqSettleChoice holds the
	## best candidate of a pass, and its value starts at (0, 0), so a
	## candidate stands only strictly under it: compression first, gravity
	## between equal compressions, and an equal value stays with the
	## first. A fresh choice is [NONE, 0, 0]. Offered in turn: (0, 0)
	## false; (0, -5) as MOVE_AB true (the builder then names its particle,
	## i = 3); (0, -5) as MOVE_BA false, the tie staying with the first,
	## kind MOVE_AB and i 3 still; (0, -6) as MOVE_BA true, and what the
	## kind before applied is cleared with it (i reads -1); (-1, 1000) true
	## (compression is compared first, whatever the gravity); (-1, 1000)
	## false; (1, -10^18) false; (-1, 999) true. offer counts nothing:
	## valued stays 0 (a builder counts its valuations). The kinds are 0 to
	## 7 in the plan's order and KINDS = 8. A fresh tally holds eight
	## zeros by kind and every count 0. Break: take a tie (<=), compare
	## the sum of the two terms or gravity first, start the best anywhere
	## but (0, 0), or keep the earlier candidate's particle.
	var c := LiqSettleChoice.new()
	var fresh: Array = [c.kind, c.dcomp, c.dgrav, c.i, c.j, c.dir, c.klass, c.m, c.giver, c.receiver, c.amount, c.valued]
	var fresh_expected: Array = [NONE, 0, 0, -1, -1, 0, -1, 0, -1, -1, 0, 0]
	var got: Array = []
	got.append([c.offer(MOVE_AB, 0, 0), c.kind])
	got.append([c.offer(MOVE_AB, 0, -5), c.kind])
	c.i = 3
	got.append([c.offer(MOVE_BA, 0, -5), c.kind, c.i])
	got.append([c.offer(MOVE_BA, 0, -6), c.kind, c.i, c.dgrav])
	got.append([c.offer(MOVE_AB, -1, 1000), c.kind, c.dcomp, c.dgrav])
	got.append([c.offer(MOVE_BA, -1, 1000), c.kind])
	got.append([c.offer(MOVE_BA, 1, -1_000_000_000_000_000_000), c.kind])
	got.append([c.offer(MOVE_BA, -1, 999), c.kind, c.dcomp, c.dgrav, c.valued])
	var expected: Array = [
		[false, NONE], [true, MOVE_AB], [false, MOVE_AB, 3], [true, MOVE_BA, -1, -6], [true, MOVE_AB, -1, 1000], [false, MOVE_AB], [false, MOVE_AB],
		[true, MOVE_BA, -1, 999, 0],
	]
	var kinds: Array = [
		LiqSettleChoice.NONE, LiqSettleChoice.MOVE_AB, LiqSettleChoice.MOVE_BA, LiqSettleChoice.SWAP, LiqSettleChoice.EXCHANGE, LiqSettleChoice.SHARE,
		LiqSettleChoice.XSHARE, LiqSettleChoice.CHANGE, LiqSettleChoice.KINDS,
	]
	var kinds_expected: Array = [0, 1, 2, 3, 4, 5, 6, 7, 8]
	var tally := _tally_row(LiqSettleTally.new())
	var tally_expected: Array = [[0, 0, 0, 0, 0, 0, 0, 0], 0, 0, 0, 0, 0, 0]
	var ok := fresh == fresh_expected and got == expected and kinds == kinds_expected and tally == tally_expected
	var msg := "expected a fresh choice [kind, dcomp, dgrav, i, j, dir, klass, m, giver, receiver, amount, valued] %s, the eight offers %s, the kinds and their count %s and a fresh tally %s; got %s, %s, %s, %s" % [
		str(fresh_expected), str(expected), str(kinds_expected), str(tally_expected), str(fresh), str(got), str(kinds), str(tally)]
	return H.result("settle_choice_offer", ok, msg)


static func _test_phase_pairings() -> Dictionary:
	## S2 (design 6.2): four phases, a the left cell of a horizontal pair
	## and the upper cell of a vertical one; phase 0 pairs (x, y) with (x +
	## 1, y) for x even, phase 1 for x odd, phase 2 (x, y) with (x, y + 1)
	## for y even, phase 3 for y odd; x runs to width - 2 and y to height
	## - 2. On a 4x4 grid with no obstacle and a water eighth in every
	## cell (the particle's index its cell's), walked row by row and in a
	## row by x:
	##   phase 0, x in {0, 2}: (0,1) (2,3) (4,5) (6,7) (8,9) (10,11)
	##     (12,13) (14,15), 8 pairs;
	##   phase 1, x = 1: (1,2) (5,6) (9,10) (13,14), 4 pairs;
	##   phase 2, y in {0, 2}: (0,4) (1,5) (2,6) (3,7) (8,12) (9,13)
	##     (10,14) (11,15), 8 pairs;
	##   phase 3, y = 1: (4,8) (5,9) (6,10) (7,11), 4 pairs.
	## No cell is twice in a phase (counted), so a phase's pairs share no
	## cell. REVERSED gives the same pairs in the opposite order, each
	## still [a, b]. A pair is skipped when either cell is an obstacle or
	## when neither holds a live particle: with cell 5 an obstacle (its
	## particle still in it) and the particles of cells 10, 11 and 15 dead
	## (amount 0, still listed), phase 0 loses (4,5) and (10,11) and keeps
	## (14,15), phase 1 loses (5,6) and keeps (9,10), phase 2 loses (1,5)
	## and (11,15) and keeps (10,14), phase 3 loses (5,9) and keeps (6,10)
	## and (7,11). And on the same grid with one particle, in cell 0: phase
	## 0 is (0,1), phase 2 (0,4), phases 1 and 3 none. Break: pair every x
	## in phase 0, run x to width - 1, walk a vertical phase by x parity,
	## skip a pair with one empty cell, keep a pair of dead particles, or
	## keep a pair with an obstacle cell.
	var s := _open(4, 4)
	for c in range(16):
		L.lay(s, c, H.WATER, LIQUID, [EIGHTH])
	LiqCellLists.run(s)
	var full: Array = []
	var reversed_walk: Array = []
	var twice := 0
	for phase in range(4):
		var pairs := LiqSettle.pairs_of(s, phase, false)
		full.append(Array(pairs))
		reversed_walk.append(Array(LiqSettle.pairs_of(s, phase, true)))
		for c in range(16):
			if pairs.count(c) > 1:
				twice += 1
	var full_expected: Array = [
		[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15], [1, 2, 5, 6, 9, 10, 13, 14],
		[0, 4, 1, 5, 2, 6, 3, 7, 8, 12, 9, 13, 10, 14, 11, 15], [4, 8, 5, 9, 6, 10, 7, 11],
	]
	var reversed_expected: Array = [
		[14, 15, 12, 13, 10, 11, 8, 9, 6, 7, 4, 5, 2, 3, 0, 1], [13, 14, 9, 10, 5, 6, 1, 2],
		[11, 15, 10, 14, 9, 13, 8, 12, 3, 7, 2, 6, 1, 5, 0, 4], [7, 11, 6, 10, 5, 9, 4, 8],
	]
	s.obstacle[5] = 1
	for i: int in [10, 11, 15]:
		s.set_particle(i, W_AMOUNT, 0)
	var lone := _open(4, 4)
	L.lay(lone, 0, H.WATER, LIQUID, [EIGHTH])
	LiqCellLists.run(lone)
	var skipped: Array = []
	var lone_pairs: Array = []
	for phase in range(4):
		skipped.append(Array(LiqSettle.pairs_of(s, phase, false)))
		lone_pairs.append(Array(LiqSettle.pairs_of(lone, phase, false)))
	var skipped_expected: Array = [
		[0, 1, 2, 3, 6, 7, 8, 9, 12, 13, 14, 15], [1, 2, 9, 10, 13, 14], [0, 4, 2, 6, 3, 7, 8, 12, 9, 13, 10, 14], [4, 8, 6, 10, 7, 11],
	]
	var lone_expected: Array = [[0, 1], [], [0, 4], []]
	var ok := (full == full_expected and reversed_walk == reversed_expected and twice == 0 and skipped == skipped_expected
		and lone_pairs == lone_expected)
	var msg := "expected the pairs of phases 0 to 3 on a full 4x4 grid %s, reversed %s, no cell twice in a phase (0), with cell 5 an obstacle and cells 10, 11 and 15 dead %s, and with one particle in cell 0 %s; got %s, %s, %d, %s, %s" % [
		str(full_expected), str(reversed_expected), str(skipped_expected), str(lone_expected), str(full), str(reversed_walk), twice, str(skipped),
		str(lone_pairs)]
	return H.result("settle_phase_pairings", ok, msg)


static func _skipped(obstacle_b: bool, dead: bool) -> Array:
	## The horizontal fixture with three water eighths in a and one in b
	## (dead: amount 0 every one), cell b made an obstacle after the
	## fields were formed when obstacle_b; the pair is run once with a
	## tally. Returns [pair_runs, the cells, the changed flag, the tally].
	var amount := 0 if dead else EIGHTH
	var amounts_a: Array[int] = [amount, amount, amount]
	var amounts_b: Array[int] = [amount]
	var s := _laid(true, H.WATER, amounts_a, H.WATER, amounts_b)
	if obstacle_b:
		s.obstacle[6] = 1
	var tally := LiqSettleTally.new()
	var runs := LiqSettle.pair_runs(s, 5, 6)
	LiqSettle.run_pair(s, 5, 6, true, 0, tally)
	return [runs, _cells(s), s.changed[s.flag], _tally_row(tally)]


static func _test_skipped_pair_untouched() -> Dictionary:
	## S2's skip comes before the pair is asked anything (design 6.2; the
	## note carried from Task 3's review): a pair with an obstacle cell, or
	## with no live particle, is not run, by the walk (pairs_of) and by
	## run_pair itself (pair_runs is the one predicate of both). A pair of
	## no live particle would read as gas alone and loud and has no class
	## for the guard to read, so the skip must come first: run_pair on a
	## pair of four dead particles returns with every count 0, and the
	## same on three live eighths beside one when cell b is an obstacle:
	## no particle changes cell, no flag is set, nothing is valued. The
	## same pair with b open runs: one particle crosses (three eighths
	## beside one: settle_level_whole_move), and the stage's counts of it
	## are one move a to b, no pass closed, no pair capped. Break: build
	## the pair before the skip, skip on the lists' lengths (a dead
	## particle is listed), or leave the mask out of the skip.
	var got: Array = [_skipped(true, false), _skipped(false, true)]
	var zeros: Array = [[0, 0, 0, 0, 0, 0, 0, 0], 0, 0, 0, 0, 0, 0]
	var expected: Array = [[false, [5, 5, 5, 6], 0, zeros], [false, [5, 5, 5, 6], 0, zeros]]
	var open := _skipped(false, false)
	var open_tally: Array = open[3]
	var open_taken: Array = open_tally[0]
	var open_got: Array = [open[0], open[1], open[2], open_taken[MOVE_AB], open_taken[MOVE_BA], open_tally[1], open_tally[2], open_tally[6]]
	var open_expected: Array = [true, [6, 5, 5, 6], 1, 1, 0, 0, 0, 0]
	var ok := got == expected and open_got == open_expected
	var msg := "expected [pair_runs, cells, changed flag, tally] with b an obstacle and with four dead particles %s, and with b open [pair_runs, cells, flag, moves a to b, b to a, passes closed, pairs capped, books bad] %s; got %s, %s" % [
		str(expected), str(open_expected), str(got), str(open_got)]
	return H.result("settle_skipped_pair_untouched", ok, msg)


static func _column_case(last_b: int) -> Array:
	## The vertical fixture with one water eighth in a (index 0, moving at
	## (100, 200) with carries (3, 4)) over seven water particles in b,
	## six eighths and one of last_b. Returns [carried_fit of particle 0,
	## the best move, the run, particle 0's six motion words after it].
	var s := L.settle_pair(false)
	L.lay(s, 4, H.WATER, LIQUID, [EIGHTH])
	L.lay(s, 7, H.WATER, LIQUID, _eighths(7, last_b))
	var moving: Array[int] = [W_VEL_X, 100, W_VEL_Y, 200, W_CARRY_X, 3, W_CARRY_Y, 4]
	for at in range(0, moving.size(), 2):
		s.set_particle(0, moving[at], moving[at + 1])
	_form(s)
	var carried := LiqBuoyancy.carried_fit(s, 0)
	var best := _moves(s, false)
	var ran := _run(s, false)
	return [carried, best, ran, _words(s, 0, MOVED)]


static func _test_move_down_when_it_fits() -> Dictionary:
	## S16 (design 6.10): the stage and the fit test agree to the quantum.
	## A water eighth, m = 131_072 q, in the upper cell a over a cell b of
	## seven eighths, 917_504 q: F_b + m = 1_048_576 = FRAC_ONE, so it fits
	## exactly, no cell is over a cell before or after and dcomp = 0. With
	## rho = 16_384 and hh = FRAC_ONE = 8 * m, the upper cell's change for
	## x = -m is -m * (rho * (2 * hh + 2 * m) - rho * m) = -17 * rho * m *
	## m, the lower cell's for x = +m is m * (rho * 14 * m + rho * m) = 15
	## * rho * m * m, so dgrav = -2 * rho * m * m = 2 * 16_384 * 131_072 *
	## (917_504 + 131_072 - 1_048_576 - 131_072) = -562_949_953_421_312 =
	## -2^49, the design's 2 * rho * m * (F_b + m - FRAC_ONE - F_a). It is
	## the first candidate valued and the least (the seven moves up are one
	## valuation, equal in class and amount, and rise: two valued), so the
	## particle crosses: it lands at its mirror across the face y = 2 *
	## 65_536, 262_143 - 73_728 = 188_415, with its x, its x velocity and
	## its x carry kept and those of y zeroed (S9), all eight particles in
	## b, one move a to b. Over a cell of 917_505 q (the seventh particle
	## 131_073) the particle does not fit: the move would leave b one
	## quantum over, dcomp = (1 - 0) * (1 + 0 + 0) = 1, and no move up
	## descends, so no move stands and every particle stays in its cell.
	## carried_fit reads the same edge: not carried where it fits, carried
	## one quantum past. Break: accept a move that leaves a cell over
	## (compare gravity first), test the fit with >= in place of >, leave
	## the upper cell's height out of the gravity term, or leave the
	## crossed axis unseated.
	var got: Array = [_column_case(EIGHTH), _column_case(EIGHTH + 1)]
	var expected: Array = [
		[false, [MOVE_AB, 0, 0, -562_949_953_421_312, 2], [[7, 7, 7, 7, 7, 7, 7, 7], 1, 0, 0, 0], [81_920, 188_415, 100, 0, 3, 0]],
		[true, [NONE, -1, 0, 0, 3], [[4, 7, 7, 7, 7, 7, 7, 7], 0, 0, 0, 0], [81_920, 73_728, 100, 200, 3, 4]],
	]
	var ok := got == expected
	var msg := "expected [carried_fit, the best move [kind, i, dcomp, dgrav, valued], the run [cells, moves a to b, b to a, capped, closed], particle 0's (pos, vel, carry)] over 917_504 q and over 917_505 q %s; got %s" % [
		str(expected), str(got)]
	return H.result("settle_move_down_when_it_fits", ok, msg)


static func _test_level_whole_move() -> Dictionary:
	## The levelling of one liquid by whole moves (design 6.10, "Level, one
	## liquid"). In a horizontal pair of one class hh is 0 in both cells,
	## and a particle of m crossing from a changes grav2 by -m * (2 * rho
	## * F_a - rho * m) + m * (2 * rho * F_b + rho * m) = 2 * rho * m * (F_b
	## - F_a + m): a descent exactly when m < F_a - F_b. On a floor, three
	## water eighths in a beside one in b: 2 * 16_384 * 131_072 * (131_072
	## - 393_216 + 131_072) = -2 * rho * m * m = -562_949_953_421_312 with
	## dcomp 0, the first candidate, so particle 0 crosses to its mirror
	## across the face x = 2 * 65_536, 262_143 - 81_920 = 180_223, its y
	## kept; then two stand beside two, a move either way changes grav2 by
	## 2 * rho * m * (m) > 0, and the pair ends: one move. Two beside one:
	## the change is 2 * rho * m * (m - 2 * m + m) = 0, not a descent, so
	## no particle changes cell, and the same for a lone eighth beside an
	## empty cell (0 - m + m = 0): a lone particle gains nothing by
	## crossing. Break: take a change of 0 (<=), level on the fills' sign
	## alone, or mirror on the other axis.
	var three := _laid(true, H.WATER, _eighths(3), H.WATER, _eighths(1))
	var three_best := _moves(three, true)
	var three_ran := _run(three, true)
	var two := _laid(true, H.WATER, _eighths(2), H.WATER, _eighths(1))
	var two_best := _moves(two, true)
	var two_ran := _run(two, true)
	var one := _laid(true, H.WATER, _eighths(1), H.WATER, [])
	var one_best := _moves(one, true)
	var one_ran := _run(one, true)
	var got: Array = [three_best, three_ran, _words(three, 0, [W_POS_X, W_POS_Y]), two_best, two_ran, one_best, one_ran]
	var expected: Array = [
		[MOVE_AB, 0, 0, -562_949_953_421_312, 2], [[6, 5, 5, 6], 1, 0, 0, 0], [180_223, 73_728],
		[NONE, -1, 0, 0, 2], [[5, 5, 6], 0, 0, 0, 0], [NONE, -1, 0, 0, 1], [[5], 0, 0, 0, 0],
	]
	var ok := got == expected
	var msg := "expected, for three eighths beside one, [the best move, the run, particle 0's place], for two beside one and for one beside none [the best move, the run] %s; got %s" % [
		str(expected), str(got)]
	return H.result("settle_level_whole_move", ok, msg)


static func _test_move_two_classes() -> Dictionary:
	## A whole move in a pair of two classes, the least and not the first
	## (S7), with the pair's sums followed per class (the note carried
	## from Task 3's review: cross had run on one class only). A vertical
	## pair, a holding a water eighth (index 0) and a mercury eighth (1),
	## b four water eighths (2 to 5): rho = [221_184, 16_384], sums_a = [m,
	## m], sums_b = [0, 4 * m], hh = 8 * m. Both of a's particles fit b, so
	## dcomp is 0 for each. The water eighth, first in a's order: in a, D =
	## rho_w * (16 * m + 2 * m + 2 * m), the change -m * (20 - 1) * rho_w *
	## m; in b, D = rho_w * 8 * m, the change m * (8 + 1) * rho_w * m: td =
	## -10 * rho_w * m * m = -10 * 2^48 = -2_814_749_767_106_560. The
	## mercury eighth, second: in a, D = rho_m * 18 * m + 2 * rho_w * m, the
	## change -m * m * (17 * rho_m + 2 * rho_w); in b, D = 2 * rho_w * 4 *
	## m (the water it lifts), the change m * m * (8 * rho_w + rho_m): td =
	## m * m * (6 * rho_w - 16 * rho_m) = 2^34 * (98_304 - 3_538_944) =
	## -3_440_640 * 2^34 = -105 * 2^49 = -59_109_745_109_237_760. The
	## mercury's is the least, so particle 1 crosses though particle 0 is
	## first: sums_a = [0, m], sums_b = [m, 4 * m], fills m and 5 * m. The
	## second pass on the sums so left: the water eighth, in a D = rho_w *
	## 18 * m, the change -17 * rho_w * m * m, in b D = rho_w * (2 * m + 8
	## * m), the change 11 * rho_w * m * m: td = -6 * 2^48 =
	## -1_688_849_860_263_936; it crosses, sums_a = [0, 0], sums_b = [m, 5
	## * m]. No move then descends. Run as the stage runs it, the pair
	## takes two moves a to b and all six particles end in b. Break: take
	## the first candidate under (0, 0) and not the least, carry a crossing
	## amount in class 0's sum whatever its class, or value the second pass
	## on the sums of the pair's start.
	var s := L.settle_pair(false)
	L.lay(s, 4, H.WATER, LIQUID, [EIGHTH])
	L.lay(s, 4, H.MERCURY, LIQUID, [EIGHTH])
	L.lay(s, 7, H.WATER, LIQUID, _eighths(4))
	_form(s)
	var pair := _pair(s, false)
	var water_first := LiqSettlePotential.transfer(pair.rho, pair.sums_a, pair.sums_b, 1, EIGHTH, pair.hh_a)
	var got: Array = [Array(pair.rho), water_first]
	for _pass in range(3):
		var best := LiqSettleChoice.new()
		LiqSettleWhole.moves(pair, best, LiqSettle.gravity_open(pair), false)
		got.append([best.kind, best.i, best.dcomp, best.dgrav])
		if best.kind != NONE:
			LiqSettle.apply(pair, best)
		got.append([Array(pair.sums_a), Array(pair.sums_b), pair.fill_a, pair.fill_b, Array(pair.members(0)), Array(pair.members(1))])
	var expected: Array = [
		[221_184, 16_384], -2_814_749_767_106_560,
		[MOVE_AB, 1, 0, -59_109_745_109_237_760], [[0, 131_072], [131_072, 524_288], 131_072, 655_360, [0], [1, 2, 3, 4, 5]],
		[MOVE_AB, 0, 0, -1_688_849_860_263_936], [[0, 0], [131_072, 655_360], 0, 786_432, [], [0, 1, 2, 3, 4, 5]],
		[NONE, -1, 0, 0], [[0, 0], [131_072, 655_360], 0, 786_432, [], [0, 1, 2, 3, 4, 5]],
	]
	var t := L.settle_pair(false)
	L.lay(t, 4, H.WATER, LIQUID, [EIGHTH])
	L.lay(t, 4, H.MERCURY, LIQUID, [EIGHTH])
	L.lay(t, 7, H.WATER, LIQUID, _eighths(4))
	_form(t)
	var ran := _run(t, false)
	var ran_expected: Array = [[7, 7, 7, 7, 7, 7], 2, 0, 0, 0]
	var ok := got == expected and ran == ran_expected
	var msg := "expected [rho, the water eighth's td, then for three passes the best move [kind, i, dcomp, dgrav] and the pair after it [sums_a, sums_b, fill_a, fill_b, members of a, of b]] %s and the stage's run [cells, moves a to b, b to a, capped, closed] %s; got %s, %s" % [
		str(expected), str(ran_expected), str(got), str(ran)]
	return H.result("settle_move_two_classes", ok, msg)


static func _test_relief_before_gravity() -> Dictionary:
	## S6's order (design 6.4): compression is compared before gravity, so
	## a crowded cell is relieved against gravity. A vertical pair, a
	## holding two water eighths (0, 1) with room, b nine (2 to 10), one
	## eighth over a cell, p 0. The move up of b's first particle: b's
	## excess goes from m to 0, (0 - m) * (0 + m + 0) = -m * m =
	## -17_179_869_184, and a stays under a cell, so dcomp = -2^34; the
	## gravity term rises, in a m * (rho * (16 * m + 4 * m) + rho * m) = 21
	## * rho * m * m and in b -m * (rho * 18 * m - rho * m) = -17 * rho *
	## m * m, dgrav = +4 * rho * m * m = 2^50 = 1_125_899_906_842_624.
	## (dcomp, dgrav) is under (0, 0) by its first term, so particle 2
	## goes up, to its mirror across the face y = 131_072: 262_143 -
	## 139_264 = 122_879. A move down of either of a's would leave b two
	## eighths over (dcomp = m * 3 * m > 0). After it three stand over
	## eight: a move down puts b over (dcomp = m * m > 0) and a move up
	## raises gravity with nothing to relieve, so the pair ends: one move
	## b to a. Break: compare gravity first, compare the sum of the two
	## terms (2^50 - 2^34 > 0), or value only the moves a to b.
	var s := _laid(false, H.WATER, _eighths(2), H.WATER, _eighths(9))
	var best := _moves(s, false)
	var ran := _run(s, false)
	var got: Array = [best, ran, _words(s, 2, [W_POS_X, W_POS_Y])]
	var expected: Array = [
		[MOVE_BA, 2, -17_179_869_184, 1_125_899_906_842_624, 2], [[4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7], 0, 1, 0, 0], [81_920, 122_879],
	]
	var ok := got == expected
	var msg := "expected [the best move [kind, i, dcomp, dgrav, valued], the run [cells, moves a to b, b to a, capped, closed], particle 2's place] %s; got %s" % [
		str(expected), str(got)]
	return H.result("settle_relief_before_gravity", ok, msg)


static func _pressed(p_a: int, p_b: int) -> Array:
	## The horizontal fixture with nine water eighths in a (0 to 8) and
	## eight in b (9 to 16) under the pressures p_a and p_b. Returns [the
	## best move, the run].
	var s := _laid(true, H.WATER, _eighths(9), H.WATER, _eighths(8))
	s.p[5] = p_a
	s.p[6] = p_b
	var best := _moves(s, true)
	return [best, _run(s, true)]


static func _test_pv_toward_lower_pressure() -> Dictionary:
	## S6's pressure-volume work (design 6.4): comp = e * e + e * w, w =
	## 256 * max(0, p), so an excess passes toward the cell at the lower
	## pressure, with no direction in the law. A horizontal pair, a one
	## eighth over a cell (nine eighths) beside a full b (eight). The move
	## a to b carries the excess across: in a (0 - m) * (0 + m + w_a), in b
	## (m - 0) * (m + 0 + w_b), dcomp = m * (w_b - w_a); gravity is level,
	## 2 * rho * m * (8 * m - 9 * m + m) = 0. With p_a = 100 and p_b = 40:
	## w = 25_600 and 10_240, dcomp = 131_072 * -15_360 = -2_013_265_920,
	## and particle 0 crosses; b then holds the excess and the move back
	## is +2_013_265_920, so the pair ends: one move. With p_a = 40 and
	## p_b = 100 the move is +2_013_265_920 and a keeps its particle (a
	## move b to a would put a two eighths over). With equal pressures,
	## 70 and 70, the move is (0, 0), no descent. A negative pressure
	## reads as 0: p_a = 100 over p_b = -50 gives 131_072 * -25_600 =
	## -3_355_443_200. Break: leave w out of the compression term, read
	## both weights from one cell, or exchange them.
	var got: Array = [_pressed(100, 40), _pressed(40, 100), _pressed(70, 70), _pressed(100, -50)]
	var crossed: Array = [6, 5, 5, 5, 5, 5, 5, 5, 5, 6, 6, 6, 6, 6, 6, 6, 6]
	var kept: Array = [5, 5, 5, 5, 5, 5, 5, 5, 5, 6, 6, 6, 6, 6, 6, 6, 6]
	var expected: Array = [
		[[MOVE_AB, 0, -2_013_265_920, 0, 2], [crossed, 1, 0, 0, 0]], [[NONE, -1, 0, 0, 2], [kept, 0, 0, 0, 0]],
		[[NONE, -1, 0, 0, 2], [kept, 0, 0, 0, 0]], [[MOVE_AB, 0, -3_355_443_200, 0, 2], [crossed, 1, 0, 0, 0]],
	]
	var ok := got == expected
	var msg := "expected [the best move [kind, i, dcomp, dgrav, valued], the run [cells, moves a to b, b to a, capped, closed]] under (p_a, p_b) = (100, 40), (40, 100), (70, 70) and (100, -50) %s; got %s" % [
		str(expected), str(got)]
	return H.result("settle_pv_toward_lower_pressure", ok, msg)


static func _sped(count_a: int, speed_x: int, speed_y: int) -> Array:
	## The horizontal fixture with count_a water eighths in a and one in
	## b, b's particle moving at (speed_x, speed_y). Returns [the pair's
	## loud, the best move, the run].
	var s := L.settle_pair(true)
	L.lay(s, 5, H.WATER, LIQUID, _eighths(count_a))
	var last := L.lay(s, 6, H.WATER, LIQUID, [EIGHTH])[0]
	s.set_particle(last, W_VEL_X, speed_x)
	s.set_particle(last, W_VEL_Y, speed_y)
	_form(s)
	var loud := _pair(s, true).loud
	var best := _moves(s, true)
	return [loud, best, _run(s, true)]


static func _test_loud_pair_takes_only_relief() -> Dictionary:
	## S5 and S7 (design 6.3, 6.5): in a loud pair a move is a candidate
	## only when dcomp < 0. The pair of settle_level_whole_move, three
	## water eighths beside one: with b's particle at 16_384 on y (the
	## quiet speed: loud) no move stands, though the first would lower
	## gravity by 2^49, and no particle changes cell; at 16_383 the pair
	## is quiet and particle 0 crosses. A loud pair one particle over
	## still relieves: nine eighths beside one, b's particle at -16_384 on
	## x: the move a to b takes a's excess from m to 0, dcomp = -m * m =
	## -17_179_869_184, and its gravity is formed as in any pass, 2 * rho
	## * m * (m - 9 * m + m) = -14 * rho * m * m = -14 * 2^48 =
	## -3_940_649_673_949_184; it is taken, and nothing after it: eight
	## stand beside two, where a quiet pair goes on levelling. The same
	## pair at -16_383 is quiet and levels: 9|1, 8|2, 7|3, 6|4, 5|5 (a move
	## from 6|4 changes grav2 by 2 * rho * m * (4 - 6 + 1) * m < 0, from
	## 5|5 by +2 * rho * m * m), four moves, particles 0 to 3. Break: let a
	## loud pair take a candidate of dcomp 0, refuse it every candidate, or
	## read the gate per particle (the crossing particle is at rest).
	var got: Array = [_sped(3, 0, 16_384), _sped(3, 0, 16_383), _sped(9, -16_384, 0), _sped(9, -16_383, 0)]
	var expected: Array = [
		[true, [NONE, -1, 0, 0, 2], [[5, 5, 5, 6], 0, 0, 0, 0]],
		[false, [MOVE_AB, 0, 0, -562_949_953_421_312, 2], [[6, 5, 5, 6], 1, 0, 0, 0]],
		[true, [MOVE_AB, 0, -17_179_869_184, -3_940_649_673_949_184, 2], [[6, 5, 5, 5, 5, 5, 5, 5, 5, 6], 1, 0, 0, 0]],
		[false, [MOVE_AB, 0, -17_179_869_184, -3_940_649_673_949_184, 2], [[6, 6, 6, 6, 5, 5, 5, 5, 5, 6], 4, 0, 0, 0]],
	]
	var ok := got == expected
	var msg := "expected [loud, the best move [kind, i, dcomp, dgrav, valued], the run [cells, moves a to b, b to a, capped, closed]] for three beside one at 16_384 and at 16_383, and nine beside one at -16_384 and at -16_383 %s; got %s" % [
		str(expected), str(got)]
	return H.result("settle_loud_pair_takes_only_relief", ok, msg)


static func _tied(subs_a: Array[int], flags: int) -> Array:
	## The horizontal fixture with one eighth of each of subs_a laid in a,
	## in that order, beside an empty b, run once under flags. Returns
	## [the td of class 0 and of class 1 for an eighth a to b, the best
	## move under those flags, the cells after the run].
	var s := L.settle_pair(true)
	for sub in subs_a:
		L.lay(s, 5, sub, LIQUID, [EIGHTH])
	_form(s)
	var pair := _pair(s, true)
	var tds: Array = []
	for k in range(pair.rho.size()):
		tds.append(LiqSettlePotential.transfer(pair.rho, pair.sums_a, pair.sums_b, k, EIGHTH, pair.hh_a))
	var best := _moves(s, true, (flags & LiqSettle.PLAIN) != 0)
	var ran := _run(s, true, flags)
	return [tds, best, ran[0]]


static func _test_ties_to_first() -> Dictionary:
	## S7 (design 6.5): ties go to the first candidate in the order given,
	## each cell's particles in ascending index (S3). Of equal particles
	## the lower index crosses: a holding water eighths 0, 2 and 3 beside
	## b's eighth 1 (laid a, b, a, a), the three moves a to b are one
	## value, -2^49, and particle 0 crosses, under the deduplicated walk
	## (the equal ones are not valued: two valuations) and under PLAIN
	## (each is valued and loses the tie: four). And a tie between two
	## classes, which no deduplication covers: a holding an eighth of
	## water, of mercury and of water beside an empty b on a floor, rho =
	## [221_184, 16_384], sums_a = [m, 2 * m]. The mercury eighth: in a, D
	## = rho_m * 2 * m + 2 * rho_w * 2 * m, the change -m * m * (rho_m + 4
	## * rho_w), and in the empty b +rho_m * m * m: td = -4 * rho_w * m *
	## m. A water eighth: in a, D = rho_w * (2 * m + 4 * m), the change -5
	## * rho_w * m * m, and in b +rho_w * m * m: td = -4 * rho_w * m * m.
	## Both are -2^50 = -1_125_899_906_842_624 (a layer of m leaves the
	## column whichever it is), so the first in a's order crosses: particle
	## 0, the water, when the water is laid first, and particle 0, the
	## mercury, when the mercury is. After it no move descends (the
	## mercury's and the water's are each 0), so one particle crosses.
	## And a tie between the two directions goes to the move a to b, S7's
	## first candidate. With u = 16_384 = 2^14: a holding water particles
	## of 4 * u (index 0) and 51 * u (1), 55 * u together, beside two
	## mercury particles of 6 * u (2, 3) in b, on a floor; neither cell is
	## over a cell before or after either move (901_120 + 98_304 and
	## 196_608 + 835_584 are within a cell), so every dcomp is 0. The
	## water of 4 * u a to b: in a, D = rho_w * 110 * u, the change -4 * u
	## * (110 - 4) * rho_w * u = -424 * rho_w * u * u; in b, on 12 * u of
	## mercury, D = rho_w * 24 * u, the change 4 * u * (24 + 4) * rho_w *
	## u = 112 * rho_w * u * u: td = -312 * rho_w * u * u. A mercury
	## particle of 6 * u b to a: in a, under the water it lifts, D = 2 *
	## rho_w * 55 * u, the change 6 * u * (110 * rho_w * u + 6 * rho_m *
	## u); in b, D = rho_m * 24 * u, the change -6 * u * (24 - 6) * rho_m
	## * u: td = (660 * rho_w - 72 * rho_m) * u * u = (660 - 972) * rho_w
	## * u * u (rho_m = 13.5 * rho_w) = -312 * rho_w * u * u. Both are
	## -312 * 2^42 = -1_372_190_511_464_448; the water of 51 * u would
	## rise (2 * rho_w * 51 * u * (12 * u - 55 * u + 51 * u) > 0). The
	## move a to b stands, particle 0, and applied it is in b. The
	## deduplication is by class and amount, never by a figure two classes
	## can share: a water eighth (index 0, class index 1) and a mercury
	## particle of m + 1 (1, class index 0) in a beside an empty b are two
	## candidates, both valued, though class + amount is one number for
	## both; their values tie again, -2 * rho_w * m * (m + 1) = -2^32 *
	## 131_073 = -562_954_248_388_608 (the water: -m * rho_w * (3 * m + 2)
	## in a and +rho_w * m * m in b; the mercury: -(m + 1) * (rho_m * (m +
	## 1) + 2 * rho_w * m) in a and +rho_m * (m + 1) * (m + 1) in b), and
	## the first stands. Break: take a tie (<=, the later of equals),
	## value the candidates in descending index, value the moves b to a
	## first, deduplicate across classes, or form the deduplication's
	## figure with a radix an amount can reach.
	var s := L.settle_pair(true)
	L.lay(s, 5, H.WATER, LIQUID, [EIGHTH])
	L.lay(s, 6, H.WATER, LIQUID, [EIGHTH])
	L.lay(s, 5, H.WATER, LIQUID, _eighths(2))
	_form(s)
	var t := L.settle_pair(true)
	L.lay(t, 5, H.WATER, LIQUID, [EIGHTH])
	L.lay(t, 6, H.WATER, LIQUID, [EIGHTH])
	L.lay(t, 5, H.WATER, LIQUID, _eighths(2))
	_form(t)
	var same: Array = [_moves(s, true), _run(s, true)[0], _moves(t, true, true), _run(t, true, LiqSettle.PLAIN)[0]]
	var same_expected: Array = [
		[MOVE_AB, 0, 0, -562_949_953_421_312, 2], [6, 6, 5, 5], [MOVE_AB, 0, 0, -562_949_953_421_312, 4], [6, 6, 5, 5],
	]
	var water_first: Array[int] = [H.WATER, H.MERCURY, H.WATER]
	var mercury_first: Array[int] = [H.MERCURY, H.WATER, H.WATER]
	var got: Array = [
		_tied(water_first, 0), _tied(water_first, LiqSettle.PLAIN), _tied(mercury_first, 0), _tied(mercury_first, LiqSettle.PLAIN),
	]
	var tie: Array = [-1_125_899_906_842_624, -1_125_899_906_842_624]
	var expected: Array = [
		[tie, [MOVE_AB, 0, 0, -1_125_899_906_842_624, 2], [6, 5, 5]], [tie, [MOVE_AB, 0, 0, -1_125_899_906_842_624, 3], [6, 5, 5]],
		[tie, [MOVE_AB, 0, 0, -1_125_899_906_842_624, 2], [6, 5, 5]], [tie, [MOVE_AB, 0, 0, -1_125_899_906_842_624, 3], [6, 5, 5]],
	]
	var unit := 16_384
	var across := _laid(true, H.WATER, [4 * unit, 51 * unit], H.MERCURY, [6 * unit, 6 * unit])
	var pair := _pair(across, true)
	var ways: Array = [
		LiqSettlePotential.transfer(pair.rho, pair.sums_a, pair.sums_b, 1, 4 * unit, pair.hh_a),
		LiqSettlePotential.transfer(pair.rho, pair.sums_a, pair.sums_b, 0, -6 * unit, pair.hh_a),
		pair.fill_a, pair.fill_b, _moves(across, true), _moves(across, true, true),
	]
	var best := LiqSettleChoice.new()
	LiqSettleWhole.moves(pair, best, LiqSettle.gravity_open(pair), false)
	if best.kind == MOVE_AB:
		LiqSettle.apply(pair, best)
	ways.append(_cells(across))
	var ways_expected: Array = [
		-1_372_190_511_464_448, -1_372_190_511_464_448, 901_120, 196_608, [MOVE_AB, 0, 0, -1_372_190_511_464_448, 3],
		[MOVE_AB, 0, 0, -1_372_190_511_464_448, 4], [6, 5, 6, 6],
	]
	var near := L.settle_pair(true)
	L.lay(near, 5, H.WATER, LIQUID, [EIGHTH])
	L.lay(near, 5, H.MERCURY, LIQUID, [EIGHTH + 1])
	_form(near)
	var figures: Array = [_moves(near, true), _moves(near, true, true)]
	var figures_expected: Array = [[MOVE_AB, 0, 0, -562_954_248_388_608, 2], [MOVE_AB, 0, 0, -562_954_248_388_608, 2]]
	var ok := same == same_expected and got == expected and ways == ways_expected and figures == figures_expected
	var msg := "expected, for water eighths 0, 2 and 3 beside eighth 1, [the best move, the cells after the run] deduplicated and PLAIN %s, for an eighth of water, mercury, water and of mercury, water, water beside an empty cell, each deduplicated and PLAIN, [the two classes' td, the best move, the cells] %s, and for water of 65_536 and 835_584 q beside two mercury particles of 98_304 q [the water's td a to b, the mercury's b to a, fill_a, fill_b, the best move deduplicated and PLAIN, the cells with it applied] %s, and for a water eighth and a mercury particle of 131_073 q beside an empty cell the best move deduplicated and PLAIN %s; got %s, %s, %s, %s" % [
		str(same_expected), str(expected), str(ways_expected), str(figures_expected), str(same), str(got), str(ways), str(figures)]
	return H.result("settle_ties_to_first", ok, msg)


static func _capped(flags: int) -> Array:
	## The vertical fixture with forty water particles of 16_384 q in a
	## over an empty b, the pair run twice under flags with one tally.
	## Returns [a's type, the first pass's moves valued, then after each
	## run: the number of particles in b, the highest index in b, the
	## moves a to b, the pairs capped, valuations_most].
	var forty: Array[int] = []
	for _k in range(40):
		forty.append(16_384)
	var s := _laid(false, H.WATER, forty, H.WATER, [])
	var got: Array = [s.type[4], _moves(s, false, (flags & LiqSettle.PLAIN) != 0)[4]]
	var tally := LiqSettleTally.new()
	for _run_index in range(2):
		LiqCellLists.run(s)
		LiqSettle.run_pair(s, 4, 7, false, flags, tally)
		var cells := _cells(s)
		got.append([cells.count(7), cells.rfind(7), tally.taken[MOVE_AB], tally.pairs_capped, tally.valuations_most])
	return got


static func _test_pass_cap() -> Dictionary:
	## S7's cap (design 6.5; SETTLE_PASS_CAP = 32): a pair takes at most 32
	## candidates in a phase. Forty water particles of q = 16_384 in a,
	## 655_360 q, at least half a cell, so a is FLUID and none is in
	## flight, over an empty b. With n already in b the next move down has
	## dcomp 0 ((n + 1) * q is within a cell, 64 * q) and dgrav = 2 * rho *
	## q * (n * q + q - 64 * q - (40 - n) * q) = 2 * rho * q * q * (2 * n -
	## 103), negative for every n to 39: all forty would cross. One run of
	## the pair takes exactly 32, particles 0 to 31 in index order (each
	## pass the first of a's equal particles), and counts the pair capped
	## once: pairs_capped is the pairs that took a candidate in every one
	## of their 32 passes. The cap ends the pair and not the descent: a
	## second run of the pair takes the other eight and is not capped.
	## The valuations (risk 12's count, the moves', the only candidates of
	## this pair): deduplicated, the first pass values one move (forty
	## equal particles in a, none in b) and each of the 31 after it two
	## (one a to b, one b to a), 1 + 62 = 63 in the first run, and 8 * 2 +
	## 1 = 17 in the second, so the most in a pair is 63; under PLAIN every
	## particle is valued in every pass, 40 * 32 = 1280 (and 40 * 9 = 360
	## in the second run), and the same particles cross. Break: stop at
	## 31 or 33, count a pair capped only when a 33rd candidate stood,
	## count the valuations of the last pass alone, or sum them over the
	## pairs.
	var got: Array = [_capped(0), _capped(LiqSettle.PLAIN)]
	var expected: Array = [[FLUID, 1, [32, 31, 32, 1, 63], [40, 39, 40, 1, 63]], [FLUID, 40, [32, 31, 32, 1, 1280], [40, 39, 40, 1, 1280]]]
	var ok := got == expected
	var msg := "expected [a's type, the first pass's valuations, then after each of two runs of the pair [particles in b, the highest index in b, moves a to b, pairs capped, valuations_most]] deduplicated and PLAIN %s; got %s" % [
		str(expected), str(got)]
	return H.result("settle_pass_cap", ok, msg)


static func _test_guard_closed_pass() -> Dictionary:
	## N5 and H2 (design 7.3): at the start of each pass the gravity guard
	## is read from the largest live amount in the pair, x_hi, the pair's
	## densest class, rho_hi, and the larger fill, f_hi: gravity is formed
	## only when ((rho_hi * x_hi >> 20) + 1) * (FRAC_ONE + f_hi + x_hi) <
	## 2^40. Three whole-cell particles of mercury (F = 1_048_576 q each)
	## in a beside an empty b on a floor, p 0: (221_184 + 1) * (F + 3 * F
	## + F) = 221_185 * 5_242_880 = 1_159_646_412_800, at least 2^40 =
	## 1_099_511_627_776: closed. A closed pass runs as a loud pair whose
	## gravity changes read 0: only a move that lowers compression is
	## taken. The move a to b takes a's excess from 2 * F to F, (F - 2 *
	## F) * (F + 2 * F + 0) = -3 * F * F = -3_298_534_883_328, and leaves b
	## exactly full; its dgrav reads 0. Particle 0, the first of three
	## equal, crosses. The second pass is open: 221_185 * (F + 2 * F + F)
	## = 927_717_130_240 < 2^40; a then holds two cells and b one, the
	## move a to b changes compression by (0 - F) * (0 + F) + (F - 0) * (F
	## + 0) = 0 and gravity by 2 * rho * F * (F - 2 * F + F) = 0, and the
	## move back raises compression, so nothing stands: a holds two, b
	## one, one move, one pass closed. Each of the guard's three readings
	## closes it here: a's 1 q of water laid first (index 0) beside three
	## whole-cell particles of mercury (1 to 3) is closed, (221_184 + 1) *
	## (F + 3 * F + 1 + F), where the smallest amount (1: P >> 20 = 0), the
	## lighter class (16_385 * (5 * F + 1) < 2^37) or the smaller fill
	## (221_185 * 2 * F = 463_858_565_120) would each read it open; and in
	## that closed pass the least dcomp is taken and not the first: the
	## water's quantum lowers a's compression by (2 * F - (2 * F + 1)) *
	## (4 * F + 1) = -4_194_305, a mercury particle by (F + 1 - (2 * F +
	## 1)) * (3 * F + 2) = -3 * F * F - 2 * F = -3_298_536_980_480, so
	## particle 1 stands with a dgrav of 0. Break: form gravity in a closed
	## pass, take a candidate of dcomp 0 in one, read the guard once a
	## pair and not once a pass, or read it from the smallest amount, the
	## lightest class or the smaller fill.
	var whole: Array[int] = [FRAC_ONE, FRAC_ONE, FRAC_ONE]
	var s := _laid(true, H.MERCURY, whole, H.MERCURY, [])
	var open_before := LiqSettle.gravity_open(_pair(s, true))
	var best := _moves(s, true)
	var tally := LiqSettleTally.new()
	var first := LiqSettle.choose(_pair(s, true), false, tally)
	var chosen: Array = [first.kind, first.i, first.dcomp, first.dgrav, tally.passes_closed]
	var ran := _run(s, true)
	LiqCellLists.run(s)
	var open_after := LiqSettle.gravity_open(_pair(s, true))
	var after := _moves(s, true)
	var got: Array = [open_before, best, chosen, ran, open_after, after]
	var expected: Array = [
		false, [MOVE_AB, 0, -3_298_534_883_328, 0, 1], [MOVE_AB, 0, -3_298_534_883_328, 0, 1], [[6, 5, 5], 1, 0, 0, 1], true, [NONE, -1, 0, 0, 2],
	]
	var t := L.settle_pair(true)
	L.lay(t, 5, H.WATER, LIQUID, [1])
	L.lay(t, 5, H.MERCURY, LIQUID, whole)
	_form(t)
	var mixed: Array = [LiqSettle.gravity_open(_pair(t, true)), _moves(t, true)]
	var mixed_expected: Array = [false, [MOVE_AB, 1, -3_298_536_980_480, 0, 2]]
	var ok := got == expected and mixed == mixed_expected
	var msg := "expected, for three whole-cell particles of mercury beside an empty cell, [the guard open, the best move [kind, i, dcomp, dgrav, valued], the pass's choice [kind, i, dcomp, dgrav, passes closed], the run [cells, moves a to b, b to a, capped, closed], the guard open after it, the best move then] %s, and with 1 q of water laid first [the guard open, the best move] %s; got %s, %s" % [
		str(expected), str(mixed_expected), str(got), str(mixed)]
	return H.result("settle_guard_closed_pass", ok, msg)


static func _test_gas_alone_relieves() -> Dictionary:
	## C11 in S4 (design 6.3, 7.4): a pair whose every live particle is
	## gas takes part and is run as a loud pair, so a cell over-full by gas
	## alone is relieved and nothing else is done. Nine steam eighths in a
	## beside an empty b on a floor: the pair is gas alone and loud; the
	## move a to b takes a's excess from m to 0, dcomp = -m * m =
	## -17_179_869_184, with its gravity formed (steam's class is 629 >> 6
	## = 9): 2 * 9 * m * (0 - 9 * m + m) = -144 * m * m =
	## -2_473_901_162_496. Particle 0 crosses, and nothing more: eight
	## stand beside one, with no levelling (every further move has dcomp
	## 0). The same nine eighths of water, a quiet pair, level on: 9|0,
	## 8|1, 7|2, 6|3, 5|4 (from 6|3 the change is 2 * rho * m * m * (3 - 6
	## + 1) < 0, from 5|4 it is 0), four moves. Break: leave gas out of a
	## pair of gas alone, run such a pair as a quiet one, or let gas alone
	## skip the compression term.
	var gas := _laid(true, H.STEAM, _eighths(9), H.STEAM, [], GAS)
	var gas_pair := _pair(gas, true)
	var readings: Array = [gas_pair.gas_alone, gas_pair.loud, gas_pair.takes_part(0)]
	var gas_best := _moves(gas, true)
	var gas_ran := _run(gas, true)
	var water := _laid(true, H.WATER, _eighths(9), H.WATER, [])
	var water_ran := _run(water, true)
	var got: Array = [readings, gas_best, gas_ran, water_ran]
	var expected: Array = [
		[true, true, true], [MOVE_AB, 0, -17_179_869_184, -2_473_901_162_496, 1], [[6, 5, 5, 5, 5, 5, 5, 5, 5], 1, 0, 0, 0],
		[[6, 6, 6, 6, 5, 5, 5, 5, 5], 4, 0, 0, 0],
	]
	var ok := got == expected
	var msg := "expected, for nine steam eighths beside an empty cell, [[gas_alone, loud, takes_part of 0], the best move [kind, i, dcomp, dgrav, valued], the run [cells, moves a to b, b to a, capped, closed]], then the run of nine water eighths %s; got %s" % [
		str(expected), str(got)]
	return H.result("settle_gas_alone_relieves", ok, msg)


static func _thin_gas(late_cell: int, late_count: int) -> Array:
	## The vertical fixture with one steam eighth in a (index 0) and one
	## in b (1), the fields formed over the two, and then late_count more
	## steam eighths arriving in late_cell (2 and up), as stage 14 would
	## leave them after stage 3 typed the cells; the lists rebuilt and the
	## pair run once. Returns [[type of a, of b, gas_alone, loud], the
	## taking part of every particle, the pair's two fills, particle 0's
	## sixteen words kept, the run, the changed flag].
	var s := L.settle_pair(false)
	L.lay(s, 4, H.STEAM, GAS, [EIGHTH])
	L.lay(s, 7, H.STEAM, GAS, [EIGHTH])
	_form(s)
	L.lay(s, late_cell, H.STEAM, GAS, _eighths(late_count))
	LiqCellLists.run(s)
	var pair := _pair(s, false)
	var part: Array = []
	for i in range(s.live):
		part.append(pair.takes_part(i))
	var readings: Array = [s.type[4], s.type[7], pair.gas_alone, pair.loud]
	var fills: Array = [pair.fill_a, pair.fill_b]
	var before := s.particles.slice(0, LiquidConstants.PARTICLE_WORDS)
	var ran := _run(s, false)
	return [readings, part, fills, s.particles.slice(0, LiquidConstants.PARTICLE_WORDS) == before, ran, s.changed[s.flag]]


static func _test_gas_alone_flying_gas_out() -> Dictionary:
	## C11 with S4's flight (design 6.3; the note carried from Task 3's
	## review): in a vertical pair of gas alone a gas particle in flight
	## does not take part, and the stage moves nothing it should not. Thin
	## gas over thin gas: a steam eighth in a over a steam eighth in b,
	## both cells typed AIR by stage 3 (m is under half a cell). The upper
	## particle is in flight: its cell is AIR, the cell below has room for
	## it by stage 3's fill (m + m within a cell) and is not FLUID; the
	## lower one is carried by the floor. The pair is gas alone and loud.
	## Nine more eighths arriving in a after stage 3 read the same fields
	## and fly too: a then holds ten eighths, two over a cell, and nothing
	## moves, since none of a's takes part and b's move up would crowd a
	## further (dcomp = m * (5 * m) > 0): no cell changes, no flag is set.
	## A stage that let the flying gas take part would relieve a downward
	## ((m - 2 * m) * (m + 2 * m) < 0). Eight more arriving in b: b holds
	## nine, one over a cell, and its first particle, index 1, is relieved
	## upward (dcomp = -m * m), past the flying particle, which counts in
	## a's fill (m, then 2 * m) and keeps every word; one move b to a.
	## Break: let a pair of gas alone ignore the flight test, read flight
	## on the fills as they are now and not on stage 3's, or leave the
	## flying particle out of a's fill.
	var out_ten: Array = [false, true, false, false, false, false, false, false, false, false, false]
	var out_one: Array = [false, true, true, true, true, true, true, true, true, true]
	var got: Array = [_thin_gas(4, 9), _thin_gas(7, 8)]
	var expected: Array = [
		[[AIR, AIR, true, true], out_ten, [1_310_720, 131_072], true, [[4, 7, 4, 4, 4, 4, 4, 4, 4, 4, 4], 0, 0, 0, 0], 0],
		[[AIR, AIR, true, true], out_one, [131_072, 1_179_648], true, [[4, 4, 7, 7, 7, 7, 7, 7, 7, 7], 0, 1, 0, 0], 1],
	]
	var ok := got == expected
	var msg := "expected [[type of a, of b, gas_alone, loud], takes_part of every particle, [fill_a, fill_b], particle 0's words kept, the run [cells, moves a to b, b to a, capped, closed], the changed flag] with nine more eighths arriving in a and with eight more in b %s; got %s" % [
		str(expected), str(got)]
	return H.result("settle_gas_alone_flying_gas_out", ok, msg)


static func _test_gas_beside_liquid_never_moves() -> Dictionary:
	## S4 (design 6.3, 6.1 "gas is no candidate of the stage"): gas in a
	## pair that holds anything but gas is out; it counts in its cell's
	## fill and is never moved. Nine steam eighths in a beside one water
	## eighth in b on a floor: a is one eighth over a cell and the pair is
	## quiet, yet no gas particle is a candidate, and the water's move
	## into a would crowd it further (dcomp = (2 * m - m) * (2 * m + m) >
	## 0): one valuation, no move, no cell and no word of any particle
	## changed, no flag set. Eight steam eighths (0 to 7) and one water
	## eighth (8, last in a's order) in a beside an empty b: the cell is
	## over by the gas's amount, and the water relieves it, the only
	## candidate: dcomp = -m * m = -17_179_869_184, and with rho = [16_384,
	## 9], sums_a = [m, 8 * m]: in a D = rho_w * 2 * m + 2 * 9 * 8 * m,
	## the change -m * m * (rho_w + 144), in b +rho_w * m * m, dgrav =
	## -144 * m * m = -2_473_901_162_496. Particle 8 crosses and every gas
	## particle keeps its place: one move. Break: let gas take part beside
	## liquid, leave the gas out of the fill (no cell is then over), or
	## lift the gas as the lightest class.
	var s := L.settle_pair(true)
	L.lay(s, 5, H.STEAM, GAS, _eighths(9))
	L.lay(s, 6, H.WATER, LIQUID, [EIGHTH])
	_form(s)
	var before := s.particles.duplicate()
	var none_best := _moves(s, true)
	var none_ran := _run(s, true)
	var kept := s.particles == before
	var t := L.settle_pair(true)
	L.lay(t, 5, H.STEAM, GAS, _eighths(8))
	L.lay(t, 5, H.WATER, LIQUID, [EIGHTH])
	_form(t)
	var gas_words := t.particles.slice(0, 8 * LiquidConstants.PARTICLE_WORDS)
	var water_best := _moves(t, true)
	var water_ran := _run(t, true)
	var got: Array = [
		none_best, none_ran, kept, s.changed[s.flag], water_best, water_ran, t.particles.slice(0, 8 * LiquidConstants.PARTICLE_WORDS) == gas_words,
	]
	var expected: Array = [
		[NONE, -1, 0, 0, 1], [[5, 5, 5, 5, 5, 5, 5, 5, 5, 6], 0, 0, 0, 0], true, 0,
		[MOVE_AB, 8, -17_179_869_184, -2_473_901_162_496, 1], [[5, 5, 5, 5, 5, 5, 5, 5, 6], 1, 0, 0, 0], true,
	]
	var ok := got == expected
	var msg := "expected, for nine steam eighths beside a water eighth, [the best move, the run, every word kept, the changed flag], and for eight steam eighths and a water eighth beside an empty cell [the best move, the run, the gas particles' words kept] %s; got %s" % [
		str(expected), str(got)]
	return H.result("settle_gas_beside_liquid_never_moves", ok, msg)


static func _film(count_b: int) -> Array:
	## The vertical fixture with one water eighth in a (index 0, falling
	## at 5000 on y) over count_b water eighths in b. Returns [b's type,
	## in_flight of particle 0, the best move, the run, particle 0's y
	## velocity after it, every word kept, the changed flag].
	var s := L.settle_pair(false)
	L.lay(s, 4, H.WATER, LIQUID, [EIGHTH])
	L.lay(s, 7, H.WATER, LIQUID, _eighths(count_b))
	s.set_particle(0, W_VEL_Y, 5000)
	_form(s)
	var before := s.particles.duplicate()
	var flying := LiqSettlePair.in_flight(s, 0)
	var best := _moves(s, false)
	var ran := _run(s, false)
	return [s.type[7], flying, best, ran, s.particle(0, W_VEL_Y), s.particles == before, s.changed[s.flag]]


static func _test_flying_particle_untouched() -> Dictionary:
	## S4's flight (design 6.3): a particle in flight is no candidate;
	## free flight is stage 14's. A water eighth falling at 5000 in a over
	## three water eighths in b (393_216 q, under half a cell: AIR): its
	## cell is AIR, the cell below has room for it and is not FLUID, so it
	## is in flight and out. The move down would descend (dcomp 0 and 2 *
	## rho * m * (3 * m + m - 8 * m - m) < 0) and is not valued; b's
	## particles are alone of their key among those taking part and their
	## move up rises: one valuation, nothing taken, no word of any
	## particle changed and no flag set. Over four eighths (524_288 q,
	## half a cell: FLUID) the same particle is not in flight, the film
	## the stage seats: its move is dcomp 0 and dgrav = 2 * rho * m * (4 *
	## m + m - 8 * m - m) = -8 * rho * m * m = -2^51 =
	## -2_251_799_813_685_248, it crosses and its y velocity is zeroed.
	## The pair over three eighths makes one pass, which finds nothing, and
	## its one valuation is the pair's count (valuations_most 1: the pass
	## that ends a pair is counted with the others). Break: value a flying
	## particle, read flight after the crossing, drop the clause of the
	## FLUID cell below, or count the valuations of the passes that take a
	## candidate alone.
	var got: Array = [_film(3), _film(4)]
	var lone := L.settle_pair(false)
	L.lay(lone, 4, H.WATER, LIQUID, [EIGHTH])
	L.lay(lone, 7, H.WATER, LIQUID, _eighths(3))
	_form(lone)
	var lone_tally := LiqSettleTally.new()
	LiqSettle.run_pair(lone, 4, 7, false, 0, lone_tally)
	var counted := _tally_row(lone_tally)
	var counted_expected: Array = [[0, 0, 0, 0, 0, 0, 0, 0], 0, 0, 0, 0, 1, 0]
	var expected: Array = [
		[AIR, true, [NONE, -1, 0, 0, 1], [[4, 7, 7, 7], 0, 0, 0, 0], 5000, true, 0],
		[FLUID, false, [MOVE_AB, 0, 0, -2_251_799_813_685_248, 2], [[7, 7, 7, 7, 7], 1, 0, 0, 0], 0, false, 1],
	]
	var ok := got == expected and counted == counted_expected
	var msg := "expected [b's type, in_flight of particle 0, the best move [kind, i, dcomp, dgrav, valued], the run [cells, moves a to b, b to a, capped, closed], particle 0's y velocity, every word kept, the changed flag] over three eighths and over four %s, and the tally of the pair over three eighths %s; got %s, %s" % [
		str(expected), str(counted_expected), str(got), str(counted)]
	return H.result("settle_flying_particle_untouched", ok, msg)


static func _edge_scene() -> LiquidState:
	## A 3x3 state with no obstacle at all (cells 0 to 8, row by row),
	## water in the last row and the last column: three eighths in cell 6
	## (indices 0 to 2), four in cell 8 (3 to 6), one in cell 5 (7) and
	## one in cell 2 (8); the fields formed, the flags cleared.
	var s := _open(3, 3)
	L.lay(s, 6, H.WATER, LIQUID, _eighths(3))
	L.lay(s, 8, H.WATER, LIQUID, _eighths(4))
	L.lay(s, 5, H.WATER, LIQUID, [EIGHTH])
	L.lay(s, 2, H.WATER, LIQUID, [EIGHTH])
	_form(s)
	return s


static func _test_open_grid_edges() -> Dictionary:
	## Plan Review Focus: a grid with no wall ring (the sandbox's world has
	## open sky in row 0). The 3x3 scene of _edge_scene: cell 8 holds four
	## eighths and is FLUID, every other cell is AIR. A bottom-row
	## particle is carried by the grid's end (the cell below is off the
	## grid: carried_fit, so not in flight) and takes part. The four
	## phases, the lists rebuilt before each, the fields those of the
	## substep's start:
	##   phase 0 runs (6,7) alone ((0,1) and (3,4) hold no particle):
	##     three eighths beside none, 2 * rho * m * (0 - 3 * m + m) < 0,
	##     particle 0 crosses to its mirror across x = 65_536, 131_071 -
	##     16_384 = 114_687; two beside one is level;
	##   phase 1 runs (1,2), (4,5) and (7,8). In (1,2) the eighth of cell
	##     2 is in flight (its cell AIR, cell 5 with room and not FLUID)
	##     and nothing is valued. In (4,5) the eighth of cell 5 takes part
	##     (cell 8 below it is FLUID) and its move into the empty cell 4
	##     changes grav2 by 0. In (7,8), one eighth beside four: the move b
	##     to a is 2 * rho * m * (m - 4 * m + m) < 0, particle 3 crosses to
	##     262_143 - 147_456 = 114_687, and two beside three is level;
	##   phase 2 runs (2,5) alone: the upper eighth flies, the lower one's
	##     move up rises;
	##   phase 3 runs (3,6), (4,7) and (5,8): the bottom row's moves up
	##     rise, and in (5,8) the eighth of cell 5 fits cell 8 (three
	##     eighths now, four by stage 3's fill: it fits both) and moves
	##     down, 2 * rho * m * (3 * m + m - 8 * m - m) < 0, to its mirror
	##     across y = 131_072, 262_143 - 73_728 = 188_415.
	## So the pairs that run are [6,7], [1,2, 4,5, 7,8], [2,5] and [3,6,
	## 4,7, 5,8], the particles end in cells [7, 6, 6, 7, 8, 8, 8, 8, 2],
	## two moves a to b and one b to a, the books hold, the flying
	## particle keeps every word, and no index leaves the grid: every
	## position is within the 3 * 65_536 quanta of each axis. The phases
	## run one by one and LiqSettle.run on a second copy leave the same
	## words. Break: read the cell below a bottom-row particle, run x to
	## width - 1 (the pair (2,3) wraps a row), run y to height - 1, or
	## mirror across a's own face.
	var s := _edge_scene()
	var start: Array = [s.type[8], s.type[6], LiqBuoyancy.carried_fit(s, 0), LiqSettlePair.in_flight(s, 0), LiqSettlePair.in_flight(s, 8)]
	var start_expected: Array = [FLUID, AIR, true, false, true]
	var flying_before := s.particles.slice(8 * LiquidConstants.PARTICLE_WORDS, 9 * LiquidConstants.PARTICLE_WORDS)
	var tally := LiqSettleTally.new()
	var pairs: Array = []
	for phase in range(4):
		LiqCellLists.run(s)
		pairs.append(Array(LiqSettle.pairs_of(s, phase, false)))
		LiqSettle.run_phase(s, phase, 0, tally)
	var pairs_expected: Array = [[6, 7], [1, 2, 4, 5, 7, 8], [2, 5], [3, 6, 4, 7, 5, 8]]
	var outside := 0
	for i in range(s.live):
		for word: int in [W_POS_X, W_POS_Y]:
			if s.particle(i, word) < 0 or s.particle(i, word) >= 3 * POS_ONE:
				outside += 1
	var whole := _edge_scene()
	var whole_tally := LiqSettleTally.new()
	LiqSettle.run(whole, 0, whole_tally)
	var got: Array = [
		_cells(s), tally.taken[MOVE_AB], tally.taken[MOVE_BA], _words(s, 0, [W_POS_X, W_POS_Y]), _words(s, 3, [W_POS_X, W_POS_Y]),
		_words(s, 7, [W_POS_X, W_POS_Y]), s.particles.slice(8 * LiquidConstants.PARTICLE_WORDS, 9 * LiquidConstants.PARTICLE_WORDS) == flying_before,
		outside, whole.particles == s.particles, whole_tally.books_bad, whole_tally.taken[MOVE_AB], whole_tally.taken[MOVE_BA],
	]
	var expected: Array = [[7, 6, 6, 7, 8, 8, 8, 8, 2], 2, 1, [114_687, 139_264], [114_687, 139_264], [147_456, 188_415], true, 0, true, 0, 2, 1]
	var ok := start == start_expected and pairs == pairs_expected and got == expected
	var msg := "expected [type of cell 8, of cell 6, carried_fit and in_flight of the bottom-row particle 0, in_flight of particle 8] %s, the pairs run in phases 0 to 3 %s and [the cells, moves a to b, b to a, the places of particles 0, 3 and 7, the flying particle's words kept, positions off the grid, run() leaving the same words, its books_bad, its moves a to b, b to a] %s; got %s, %s, %s" % [
		str(start_expected), str(pairs_expected), str(expected), str(start), str(pairs), str(got)]
	return H.result("settle_open_grid_edges", ok, msg)


static func _scene() -> LiquidState:
	## A 6x5 walled scene (open cells x 1 to 4, y 1 to 3: rows 7 to 10,
	## 13 to 16 and 19 to 22, the last on the floor) of the candidates of
	## this suite: rows to level, a cell over a cell (21, nine eighths),
	## mercury over and beside water, films to seat, small particles, a
	## gas particle and pressures that differ from cell to cell (37 * (c
	## mod 7)). No field is formed.
	var s := L.state(6, 5)
	L.lay(s, 19, H.WATER, LIQUID, _eighths(5))
	L.lay(s, 20, H.WATER, LIQUID, _eighths(1))
	L.lay(s, 21, H.WATER, LIQUID, _eighths(9))
	L.lay(s, 22, H.MERCURY, LIQUID, _eighths(2))
	L.lay(s, 22, H.WATER, LIQUID, _eighths(1))
	L.lay(s, 13, H.WATER, LIQUID, _eighths(4))
	L.lay(s, 14, H.WATER, LIQUID, _eighths(3))
	L.lay(s, 14, H.MERCURY, LIQUID, _eighths(1))
	L.lay(s, 15, H.WATER, LIQUID, _eighths(2))
	L.lay(s, 7, H.WATER, LIQUID, _eighths(1))
	var mixed: Array[int] = [16_384, 16_384, 16_384, 300_000, 300_000]
	L.lay(s, 8, H.WATER, LIQUID, mixed)
	L.lay(s, 10, H.STEAM, GAS, _eighths(1))
	for c in range(s.cell_count):
		s.p[c] = 37 * (c % 7)
	return s


static func _test_stage_writes_particles_only() -> Dictionary:
	## S1 (design 6.1): the stage writes particle words only, and the
	## per-cell lists it rebuilds before each phase. The 6x5 scene of
	## _scene with its fields formed, every PackedInt32Array of the state
	## copied, and one run of the stage: every array but the particle
	## buffer, the lists' two arrays and the changed flags is word for
	## word what settle_fields left: type, fill_all, dominant, p, the
	## cell sums (cell_amount_all, cell_sub_amount) and the obstacle mask
	## among the arrays compared, and the live count as it was. The run
	## is not empty: it moves particles (both move kinds taken), so the
	## particle buffer differs and the flag of a changed motion word is
	## set (exact P5 stands through set_particle). A tally feeds nothing:
	## the same scene run with none leaves the same particle words.
	## Break: refresh fill_all or the type after a move, clear p, or
	## write the flag by hand without a store.
	var s := _scene()
	_form(s)
	var before := _arrays(s)
	var live := s.live
	var tally := LiqSettleTally.new()
	LiqSettle.run(s, 0, tally)
	var after := _arrays(s)
	var differ := PackedStringArray()
	for member: String in before:
		var was: PackedInt32Array = before[member]
		var now: PackedInt32Array = after[member]
		if was != now:
			differ.append(member)
	differ.sort()
	var unwritten := PackedStringArray()
	for member in differ:
		if not WRITTEN.has(member):
			unwritten.append(member)
	var compared := true
	for member: String in ["type", "fill_all", "dominant", "p", "cell_amount_all", "cell_sub_amount", "obstacle", "particles", "cell_start"]:
		compared = compared and before.has(member)
	var bare := _scene()
	_form(bare)
	LiqSettle.run(bare)
	var got: Array = [
		Array(unwritten), compared, differ.has("particles"), s.live == live, s.changed[s.flag], tally.taken[MOVE_AB] > 0, tally.taken[MOVE_BA] > 0,
		tally.books_bad, bare.particles == s.particles,
	]
	var expected: Array = [[], true, true, true, 1, true, true, 0, true]
	var ok := got == expected
	var msg := "expected [the arrays changed outside the particle buffer, the lists and the flags, the named fields among the %d arrays compared, the particle buffer changed, the live count kept, the changed flag, a move a to b taken, a move b to a taken, books_bad, the same words with no tally] %s; got %s (the arrays that differ: %s)" % [
		before.size(), str(expected), str(got), str(differ)]
	return H.result("settle_stage_writes_particles_only", ok, msg)


static func _walked(flags: int) -> Array:
	## The 6x5 scene of _scene run for three substeps of the stage alone
	## (the fields formed, then LiqSettle.run under flags, with one
	## tally). Returns [the fold of the particle buffer, the buffer, the
	## tally's row].
	var s := _scene()
	var tally := LiqSettleTally.new()
	for _substep in range(3):
		L.settle_fields(s)
		LiqSettle.run(s, flags, tally)
	return [_fold(s), s.particles.duplicate(), _tally_row(tally)]


static func _test_reversed_walk_equal() -> Dictionary:
	## S2's law of order (design 6.2; exact S1; the gate H6 at unit
	## scale): the pairs of a phase share no cell and a pair reads and
	## writes only its own two cells' particles and fields no phase
	## writes, so a phase's result does not depend on the order its pairs
	## are taken in. The 6x5 scene of _scene, three substeps of the stage
	## alone: under REVERSED, which walks every phase's pairs in the
	## opposite order (the two walks of phase 0 differ on the scene, so
	## the flag is not idle), the particle buffer hashes alike and is word
	## for word the same, and so is every count of the tally; PLAIN, which
	## values every candidate, leaves the same words and takes the same
	## candidates, and its most valuations in a pair are more (the flag
	## reaches the pairs through run and run_phase). An equality with no
	## pinned figure; the run is not empty (moves of both kinds are
	## taken). The order pairs are run in shows in no word, by the law
	## itself, so that run_phase hands the walk REVERSED's bit and no
	## other is read where it stands: one line of run_phase. Break: pair
	## every x in phase 0 (two pairs then share a cell and the order
	## shows), read fill_all refreshed by an earlier pair, keep the best
	## candidate across pairs, drop the flags between run and the pair, or
	## walk forward whatever the flag.
	var forward := _walked(0)
	var backward := _walked(LiqSettle.REVERSED)
	var plain := _walked(LiqSettle.PLAIN)
	var scene := _scene()
	L.settle_fields(scene)
	var walks_differ := LiqSettle.pairs_of(scene, 0, false) != LiqSettle.pairs_of(scene, 0, true)
	var forward_tally: Array = forward[2]
	var plain_tally: Array = plain[2]
	var taken: Array = forward_tally[0]
	var forward_buffer: PackedInt32Array = forward[1]
	var backward_buffer: PackedInt32Array = backward[1]
	var plain_buffer: PackedInt32Array = plain[1]
	var got: Array = [
		forward[0] == backward[0], forward_buffer == backward_buffer, forward_tally == backward[2], walks_differ, forward_buffer == plain_buffer,
		taken == plain_tally[0], taken[MOVE_AB] > 0, taken[MOVE_BA] > 0, forward_tally[6], plain_tally[5] > forward_tally[5],
		_lines("static func run_phase(", "\\bpairs_of\\(s, phase, \\(flags & REVERSED\\) != 0\\)"),
	]
	var expected: Array = [true, true, true, true, true, true, true, true, 0, true, 1]
	var ok := got == expected
	var msg := "expected [the hash equal under REVERSED, the particle words equal, the tally equal, the two walks of phase 0 different, the words equal under PLAIN, the candidates taken equal under PLAIN, a move a to b taken, a move b to a taken, books_bad, more valuations in a pair under PLAIN, the lines of run_phase that hand the walk REVERSED's bit] %s; got %s (hashes %d and %d, tallies %s, %s and %s)" % [
		str(expected), str(got), forward[0], backward[0], str(forward_tally), str(backward[2]), str(plain_tally)]
	return H.result("settle_reversed_walk_equal", ok, msg)


static func _test_books() -> Dictionary:
	## The stage's books (plan Task 4; the gate G3's measure): books(s) is,
	## for each substance id of the table, its amount over every particle,
	## its energy, and the amount of it held as a solute in either solute
	## slot: three runs of sub_cap = 9 entries, [amount by substance,
	## energy by substance, solute amount by solute id]. Three particles: a
	## water one of 100 q with energy 7, holding 5 q of mercury (id 8) in
	## slot a and 3 q of sand (id 2) in slot b; a water one of 50 q with
	## energy 2; a mercury one of 30 q with energy 11, holding 9 q of water
	## (id 4) in slot a. Amounts: water 150 at [4], mercury 30 at [8].
	## Energies: water 9 at [9 + 4], mercury 11 at [9 + 8]. Solutes: sand 3
	## at [18 + 2], water 9 at [18 + 4], mercury 5 at [18 + 8]. A whole
	## move carries a particle's every word with it, so no run of this
	## task's stage changes the books; run compares them before and after
	## when it is handed a tally and counts a difference in books_bad (0
	## here after a run that moves particles). No run can make them
	## differ, so that line is read where it stands: one line of run
	## raises books_bad, under one comparison of books(s) with the books
	## before. Break: leave the energy or a solute slot out of the books,
	## index a solute by the particle's substance, or count books_bad
	## without comparing.
	var s := L.settle_pair(true)
	L.lay(s, 5, H.WATER, LIQUID, [100, 50])
	L.lay(s, 6, H.MERCURY, LIQUID, [30])
	var extra: Array = [
		[0, W_ENERGY, 7], [0, W_SOLUTE_A, H.MERCURY], [0, W_SOLUTE_AMT_A, 5], [0, W_SOLUTE_B, H.SAND], [0, W_SOLUTE_AMT_B, 3], [1, W_ENERGY, 2],
		[2, W_ENERGY, 11], [2, W_SOLUTE_A, H.WATER], [2, W_SOLUTE_AMT_A, 9],
	]
	for row: Array in extra:
		var i: int = row[0]
		var word: int = row[1]
		var value: int = row[2]
		s.set_particle(i, word, value)
	var books := Array(LiqSettle.books(s))
	var books_expected: Array = [
		0, 0, 0, 0, 150, 0, 0, 0, 30,
		0, 0, 0, 0, 9, 0, 0, 0, 11,
		0, 0, 3, 0, 9, 0, 0, 0, 5,
	]
	var moved := _edge_scene()
	var before := LiqSettle.books(moved)
	var tally := LiqSettleTally.new()
	LiqSettle.run(moved, 0, tally)
	var held: Array = [LiqSettle.books(moved) == before, tally.books_bad, tally.taken[MOVE_AB] + tally.taken[MOVE_BA]]
	var held_expected: Array = [true, 0, 3]
	var lines: Array = [_lines("static func run(", "\\btally\\.books_bad \\+= 1"), _lines("static func run(", "\\bbooks\\(s\\) != before\\b")]
	var lines_expected: Array = [1, 1]
	var ok := books == books_expected and held == held_expected and lines == lines_expected
	var msg := "expected the books of three particles %s, [the books kept by a run that moves, books_bad, the moves taken] %s and one line of run that raises books_bad and one that compares the books %s; got %s, %s, %s" % [
		str(books_expected), str(held_expected), str(lines_expected), str(books), str(held), str(lines)]
	return H.result("settle_books", ok, msg)


static func _test_asserting_lines() -> Dictionary:
	## The stage's asserts that no run of a right stage can trip, each
	## read where it stands (a failed assert cannot be caught; the manner
	## of the potential's and the pair's range rows). In LiqSettleWhole's
	## walk of a side: the live amount's range before the deduplication
	## figure is formed from it (R75), and dcomp under 2^62 where the two
	## compression changes are summed (N2). In LiqSettle: apply asserts
	## that a kind this build offers stands and that the move's particle
	## is in the cell its kind crosses from (the premise the builder
	## stated); gravity_open that the pair has a class (S2's skip came
	## first); run_phase that no flag but REVERSED and PLAIN is set;
	## pairs_of the phase's range. In LiqSettleChoice.offer: the kind is
	## a candidate's, 1 to 7. Break: drop any of them.
	var got: Array = [
		_lines("static func _moves_from(", "\\bassert\\(amount > 0 and LiquidState\\.amount_in_range\\(amount\\)", WHOLE_SOURCE),
		_lines("static func _moves_from(", "\\bassert\\(LiqSettlePotential\\.fits_62\\(dcomp\\)", WHOLE_SOURCE),
		_lines("static func apply(", "\\bassert\\(best\\.kind == LiqSettleChoice\\.MOVE_AB or best\\.kind == LiqSettleChoice\\.MOVE_BA\\b"),
		_lines("static func apply(", "\\bassert\\(pair\\.side_of\\(best\\.i\\) == \\(0 if best\\.kind == LiqSettleChoice\\.MOVE_AB else 1\\)"),
		_lines("static func gravity_open(", "\\bassert\\(not pair\\.rho\\.is_empty\\(\\)"),
		_lines("static func run_phase(", "\\bassert\\(\\(flags & ~\\(REVERSED \\| PLAIN\\)\\) == 0"),
		_lines("static func pairs_of(", "\\bassert\\(phase >= 0 and phase < PHASES\\b"),
		_lines("func offer(", "\\bassert\\(p_kind > NONE and p_kind < KINDS\\b", CHOICE_SOURCE),
	]
	var expected: Array = [1, 1, 1, 1, 1, 1, 1, 1]
	var ok := got == expected
	var msg := "expected one asserting line each for [a live amount's range and dcomp's bound in the moves' walk, apply's kind and its particle's side, the guard's class, run_phase's flags, pairs_of's phase, offer's kind] %s; got %s" % [
		str(expected), str(got)]
	return H.result("settle_asserting_lines", ok, msg)
