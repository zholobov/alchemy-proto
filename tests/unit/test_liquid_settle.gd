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
##
## The swaps and the exchanges (6.5's S7, candidates 3 and 4, and S8;
## plan Task 5) are held the same way: the value of the best swap and of
## the best exchange is read from LiqSettleWhole.swaps and exchanges on
## the pair as it stands (_swaps, _exchanges, with the candidates each
## valued, deduplicated and under PLAIN), and a run of the pair is held
## to the cells, the fills and the swaps and exchanges taken, on scenes
## where no later pass has a candidate. In a vertical scene every
## particle of the upper cell is laid with its sink credit, word 14, at
## POS_ONE (_stand), so that under the pace of S18 (6.9; plan Task 9;
## its own laws are held in test_liquid_settle_sink.gd) a passage that
## leaves compression and descends is due at once and stands as it
## stood before the pace: a holder accrues its gain on the 65_536 laid,
## and a second pass of the pair finds it due still. No figure of the
## swaps' and the exchanges' tests moved with the pace: a paced
## candidate is valued and counted whether it then waits or not, and
## these tests hold cells, fills, values and counts, not credits.
##
## The walk's two exactness tests (plan Task 9) run on
## LiquidTestHelpers.every_kind_scene, on which twelve runs of the
## stage take every kind of candidate, paced ones among them
## (settle_every_kind_scene_vacuity holds that): the order pairs are
## taken in shows in no word (settle_reversed_walk_every_kind: S2, the
## gate H6 at unit scale), and the deduplicated walk is the plain one
## (settle_plain_walk_equal, on that scene and on 256 drawn pairs).
##
## The shares (6.6's S10 to S14; plan Task 6; their own laws are held in
## test_liquid_settle_share.gd) pass amounts and move no particle, so
## the cells and the moves, swaps and exchanges of a scene stand where a
## share is taken beside them; each test whose run now takes a share
## says so, with the share derived, and a figure the shares moved is
## derived again where it stands (settle_pv_toward_lower_pressure). A
## pass's whole count of valuations (the tracer's, the pass cap's) is
## derived with the shares in it: a share is counted where its value is
## formed, and a key that the limits, the remainder rule or the dead
## band leaves without a share counts none.
##
## The exchange shares (6.7's S15; plan Task 7; their own laws are held
## in test_liquid_settle_share.gd) need two keys of different classes,
## each held by taking-part particles in both cells, and a best so far
## that leaves compression as it is. Of this suite's scenes one meets
## that, in the passes after its first swap
## (exchange_out_particles_absent, where each exchange share valued is
## derived and loses to the swap); in every other scene a class stands
## in one cell alone, or the pair is of one class, loud or closed, so
## no exchange share's value is formed and no figure here moved: the
## whole-pass counts (the tracer's, the pass cap's) say why where they
## stand.
##
## The exchange with change (6.8's S17; plan Task 8; its own laws are
## held in test_liquid_settle_change.gd) is formed inside the exchanges'
## walk, after the tries of a particle and a class whose walk's sum
## passed the particle's amount, and only where the best so far leaves
## compression as it is and the remainder has a receiver; it is counted
## with the tries, where its value is formed, and _exchanges names it
## by its kind when it stands. In most of this suite's scenes none is
## formed: the walk reaches the amount exactly (eighths for eighths) or
## falls short, or it passes at its first particle (m = 1) with no
## particle of that particle's key in the source cell, so there is no
## receiver. Where one is valued it is derived where it stands: it
## loses to a try in exchange_three_tries and in
## exchange_needs_two_classes, and it stands in one scene of
## swap_exchange_ties_to_the_first. The scenes of
## settle_stage_writes_particles_only and settle_reversed_walk_equal
## value some and take none (their pins are of the words, the hash and
## the tallies).
##
## The figure most of the vertical scenes lean on. Cell a, the upper
## one, holds t of mercury under u of water, cell b holds W of water
## alone, and a candidate carries the t of mercury down and g of water
## up (a swap: g one particle; an exchange: g a group). With F =
## FRAC_ONE, a's height, twice the potential is, before, rho_m * t * (2
## * F + t) + rho_w * u * (2 * F + 2 * t + u) in a and rho_w * W * W in
## b, and after, rho_w * (u + g) * (2 * F + u + g) in a and rho_m * t *
## t + rho_w * (W - g) * (2 * t + W - g) in b. The mercury's terms
## differ by -2 * F * rho_m * t. The water's differ by rho_w times 2 * F
## * g + (u + g)^2 - u^2 - 2 * t * u + 2 * t * (W - g) + (W - g)^2 - W^2
## = 2 * F * g + 2 * (u * g + g * g - t * u + t * W - t * g - W * g) = 2
## * F * g + 2 * (g - t) * (u + g - W). So
##   dgrav = -2 * F * (rho_m * t - rho_w * g)
##           + 2 * rho_w * (g - t) * (u + g - W)             (the figure)
## whose first term is the mercury a cell down and the water a cell up,
## and whose second is 0 when equal amounts cross (g = t) or when a's
## water after is b's water before (u + g = W). The law forms the same
## number by its changes (LiqSettlePotential.transfer_pair), which is
## what each equality below holds it to.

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
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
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
const W_SINK_CREDIT := LiquidConstants.W_SINK_CREDIT
const NONE := LiqSettleChoice.NONE
const MOVE_AB := LiqSettleChoice.MOVE_AB
const MOVE_BA := LiqSettleChoice.MOVE_BA
const SWAP := LiqSettleChoice.SWAP
const EXCHANGE := LiqSettleChoice.EXCHANGE
const SHARE := LiqSettleChoice.SHARE
## S5's quiet speed, 16_384: a pair with a particle at it is loud.
const QUIET := LiquidConstants.QUIET_SPEED_Q
## The six motion words a crossing may touch, in the order the tests
## print them.
const MOVED: Array[int] = [W_POS_X, W_POS_Y, W_VEL_X, W_VEL_Y, W_CARRY_X, W_CARRY_Y]
## The state's arrays the stage may write (S1): the particle buffer, the
## two arrays of the per-cell lists it rebuilds, and the changed flags a
## store of a motion word sets.
const WRITTEN: PackedStringArray = ["particles", "cell_start", "cell_particles", "changed"]
## The drawn pairs of settle_plain_walk_equal: their count and the first
## argument of every FixedMath.hash32 that draws them.
const DRAWN_PAIRS := 256
const DRAWN_SEED := 29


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
		_test_every_kind_scene_vacuity(),
		_test_reversed_walk_every_kind(),
		_test_plain_walk_equal(),
		_test_swap_first_of_a_sinking_tracer(),
		_test_swap_not_within_a_class(),
		_test_swap_levels_an_interface(),
		_test_swap_loud_pair_takes_only_relief(),
		_test_swap_closed_pass_reads_no_gravity(),
		_test_exchange_one_for_two(),
		_test_exchange_three_tries(),
		_test_exchange_three_classes_order(),
		_test_exchange_from_below(),
		_test_exchange_not_in_loud_pair(),
		_test_exchange_not_in_closed_pass(),
		_test_exchange_needs_two_classes(),
		_test_exchange_out_particles_absent(),
		_test_exchange_group_passes_over_out_particles(),
		_test_swap_exchange_ties_to_the_first(),
		_test_swap_exchange_valuations(),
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


static func _stand(horizontal: bool, rows_a: Array, rows_b: Array, words: Array = []) -> LiquidState:
	## The fixture laid from rows of [substance, kind, amounts], a's rows
	## and then b's, the particle indices in the order laid; then each of
	## words, [particle, word, value], stored. In a vertical fixture every
	## particle of the upper cell a has its sink credit, word 14, at
	## POS_ONE (the plan's Tasks 5 and 9: under the pace of S18 a passage
	## is then due at once). The fields are formed and the changed flags
	## cleared.
	var s := L.settle_pair(horizontal)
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
	if not horizontal:
		for i in range(s.live):
			if s.cell_of_particle(i) == _a(s):
				s.set_particle(i, W_SINK_CREDIT, POS_ONE)
	_form(s)
	return s


static func _swaps(s: LiquidState, horizontal: bool, plain: bool = false) -> Array:
	## The best of S7's third candidates, the swaps, over the fixture's
	## pair as the state stands, valued with the guard as the stage reads
	## it: [kind, i, j, dcomp, dgrav, the candidates valued].
	var pair := _pair(s, horizontal)
	var best := LiqSettleChoice.new()
	LiqSettleWhole.swaps(pair, best, LiqSettle.gravity_open(pair), plain)
	return [best.kind, best.i, best.j, best.dcomp, best.dgrav, best.valued]


static func _exchanges(s: LiquidState, horizontal: bool, plain: bool = false) -> Array:
	## The best of the exchanges' builder, S8's tries and S17's exchanges
	## with change, over the fixture's pair as the state stands: [kind, i,
	## dir, klass, m, dcomp, dgrav, the tries and the exchanges with
	## change valued], the kind EXCHANGE or CHANGE. The builder is handed
	## the guard as the stage reads it and forms nothing in a pass the
	## guard of N5 closed (ruling R182).
	var pair := _pair(s, horizontal)
	var best := LiqSettleChoice.new()
	LiqSettleWhole.exchanges(pair, best, LiqSettle.gravity_open(pair), plain)
	return [best.kind, best.i, best.dir, best.klass, best.m, best.dcomp, best.dgrav, best.valued]


static func _built(s: LiquidState, horizontal: bool) -> Array:
	## The three builders of the whole candidates over the fixture's pair
	## as the state stands: [the best move (_moves), the best swap
	## (_swaps), the best exchange (_exchanges), [the swaps valued under
	## PLAIN, the tries valued under PLAIN, whether each builder's best is
	## the same candidate at the same value under PLAIN]].
	var moves := _moves(s, horizontal)
	var swaps := _swaps(s, horizontal)
	var exchanges := _exchanges(s, horizontal)
	var plain_moves := _moves(s, horizontal, true)
	var plain_swaps := _swaps(s, horizontal, true)
	var plain_exchanges := _exchanges(s, horizontal, true)
	var same := (plain_moves.slice(0, 4) == moves.slice(0, 4) and plain_swaps.slice(0, 5) == swaps.slice(0, 5)
		and plain_exchanges.slice(0, 7) == exchanges.slice(0, 7))
	return [moves, swaps, exchanges, [plain_swaps[5], plain_exchanges[7], same]]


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


static func _ran(s: LiquidState, horizontal: bool, flags: int = 0) -> Array:
	## Runs the fixture's pair once with a tally and returns [the cells of
	## the particles, the moves taken (both ways), the swaps taken, the
	## exchanges taken, the two fills after].
	var tally := LiqSettleTally.new()
	LiqSettle.run_pair(s, _a(s), _b(s, horizontal), horizontal, flags, tally)
	return [_cells(s), tally.taken[MOVE_AB] + tally.taken[MOVE_BA], tally.taken[SWAP], tally.taken[EXCHANGE], _fills(s, horizontal)]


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
	## kind before applied is cleared with it (i reads -1; so do the four
	## particles and the amount an exchange share names, which a builder
	## set on its standing candidate: a later candidate of another kind
	## never reads an earlier one's); (-1, 1000) true
	## (compression is compared first, whatever the gravity); (-1, 1000)
	## false; (1, -10^18) false; (-1, 999) true. offer counts nothing:
	## valued stays 0 (a builder counts its valuations). The kinds are 0 to
	## 7 in the plan's order and KINDS = 8. A fresh tally holds eight
	## zeros by kind and every count 0. Break: take a tie (<=), compare
	## the sum of the two terms or gravity first, start the best anywhere
	## but (0, 0), or keep the earlier candidate's particle.
	var c := LiqSettleChoice.new()
	var fresh: Array = [
		c.kind, c.dcomp, c.dgrav, c.i, c.j, c.dir, c.klass, c.m, c.giver, c.receiver, c.giver_back, c.receiver_back, c.amount, c.valued,
	]
	var fresh_expected: Array = [NONE, 0, 0, -1, -1, 0, -1, 0, -1, -1, -1, -1, 0, 0]
	var got: Array = []
	got.append([c.offer(MOVE_AB, 0, 0), c.kind])
	got.append([c.offer(MOVE_AB, 0, -5), c.kind])
	c.i = 3
	c.giver = 4
	c.receiver = 5
	c.giver_back = 6
	c.receiver_back = 7
	c.amount = 8
	got.append([c.offer(MOVE_BA, 0, -5), c.kind, c.i, [c.giver, c.receiver, c.giver_back, c.receiver_back, c.amount]])
	got.append([c.offer(MOVE_BA, 0, -6), c.kind, c.i, c.dgrav, [c.giver, c.receiver, c.giver_back, c.receiver_back, c.amount]])
	got.append([c.offer(MOVE_AB, -1, 1000), c.kind, c.dcomp, c.dgrav])
	got.append([c.offer(MOVE_BA, -1, 1000), c.kind])
	got.append([c.offer(MOVE_BA, 1, -1_000_000_000_000_000_000), c.kind])
	got.append([c.offer(MOVE_BA, -1, 999), c.kind, c.dcomp, c.dgrav, c.valued])
	var expected: Array = [
		[false, NONE], [true, MOVE_AB], [false, MOVE_AB, 3, [4, 5, 6, 7, 8]], [true, MOVE_BA, -1, -6, [-1, -1, -1, -1, 0]], [true, MOVE_AB, -1, 1000],
		[false, MOVE_AB], [false, MOVE_AB], [true, MOVE_BA, -1, 999, 0],
	]
	var kinds: Array = [
		LiqSettleChoice.NONE, LiqSettleChoice.MOVE_AB, LiqSettleChoice.MOVE_BA, LiqSettleChoice.SWAP, LiqSettleChoice.EXCHANGE, LiqSettleChoice.SHARE,
		LiqSettleChoice.XSHARE, LiqSettleChoice.CHANGE, LiqSettleChoice.KINDS,
	]
	var kinds_expected: Array = [0, 1, 2, 3, 4, 5, 6, 7, 8]
	var tally := _tally_row(LiqSettleTally.new())
	var tally_expected: Array = [[0, 0, 0, 0, 0, 0, 0, 0], 0, 0, 0, 0, 0, 0]
	var ok := fresh == fresh_expected and got == expected and kinds == kinds_expected and tally == tally_expected
	var msg := "expected a fresh choice [kind, dcomp, dgrav, i, j, dir, klass, m, giver, receiver, giver_back, receiver_back, amount, valued] %s, the eight offers (the third and the fourth with [giver, receiver, giver_back, receiver_back, amount]) %s, the kinds and their count %s and a fresh tally %s; got %s, %s, %s, %s" % [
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
	## six eighths and one of last_b. Returns [carried_below of particle 0,
	## the best move, the run, particle 0's six motion words after it].
	var s := L.settle_pair(false)
	L.lay(s, 4, H.WATER, LIQUID, [EIGHTH])
	L.lay(s, 7, H.WATER, LIQUID, _eighths(7, last_b))
	var moving: Array[int] = [W_VEL_X, 100, W_VEL_Y, 200, W_CARRY_X, 3, W_CARRY_Y, 4]
	for at in range(0, moving.size(), 2):
		s.set_particle(0, moving[at], moving[at + 1])
	_form(s)
	var carried := LiqBuoyancy.carried_below(s, 0)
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
	## (What fits then passes as a share, with no particle moved: b has
	## room for 131_071 q, the top of S13's interval, and t_g = (FRAC_ONE +
	## 131_072 - 917_505) / 2 = 131_071 by truncation, one quantum under
	## the particle, of which water passes half, 65_535 q, to b's first
	## eighth; particle 0 keeps its cell and its six motion words, as
	## pinned. share_film_tops_up holds that law.)
	## carried_below reads the same edge: not carried where it fits, carried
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
	var msg := "expected [carried_below, the best move [kind, i, dcomp, dgrav, valued], the run [cells, moves a to b, b to a, capped, closed], particle 0's (pos, vel, carry)] over 917_504 q and over 917_505 q %s; got %s" % [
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
	## 2 * rho * m * (m) > 0, and the pair ends: one move (the fills are
	## level, so no share either). Two beside one: the change is 2 * rho *
	## m * (m - 2 * m + m) = 0, not a descent, so no particle changes cell
	## (the half eighth that would level the two is the share's: t* = m /
	## 2 = 65_536, of which water passes half, 32_768 q, from particle 0
	## to particle 2, and no particle moves), and the same for a lone
	## eighth beside an empty cell (0 - m + m = 0): a lone particle gains
	## nothing by crossing, and a cell that holds no particle of the key
	## receives no share. Break: take a change of 0 (<=), level on the
	## fills' sign alone, or mirror on the other axis.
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
			LiqSettle.apply(pair, s, best)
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
	## best move, the run, the two fills after it].
	var s := _laid(true, H.WATER, _eighths(9), H.WATER, _eighths(8))
	s.p[5] = p_a
	s.p[6] = p_b
	var best := _moves(s, true)
	var ran := _run(s, true)
	return [best, ran, _fills(s, true)]


static func _test_pv_toward_lower_pressure() -> Dictionary:
	## S6's pressure-volume work (design 6.4): comp = e * e + e * w, w =
	## 256 * max(0, p), so an excess passes toward the cell at the lower
	## pressure, with no direction in the law. A horizontal pair, a one
	## eighth over a cell (nine eighths) beside a full b (eight). The move
	## a to b carries the excess across: in a (0 - m) * (0 + m + w_a), in b
	## (m - 0) * (m + 0 + w_b), dcomp = m * (w_b - w_a); gravity is level,
	## 2 * rho * m * (8 * m - 9 * m + m) = 0. With p_a = 100 and p_b = 40:
	## w = 25_600 and 10_240, dcomp = 131_072 * -15_360 = -2_013_265_920,
	## the best move. With p_a = 40 and p_b = 100 the move is
	## +2_013_265_920 and none stands (a move b to a would put a two
	## eighths over). With equal pressures, 70 and 70, the move is (0, 0),
	## no descent. A negative pressure reads as 0: p_a = 100 over p_b =
	## -50 gives 131_072 * -25_600 = -3_355_443_200.
	## What the stage takes of it (derived again with the plan's Task 6:
	## before the shares the run took the best move, one move under (100,
	## 40) and under (100, -50)). The excess is one particle's and the
	## term e * e is least where the two cells share it, which no whole
	## move can do and a share does: the two cells being over a cell
	## together (A = m, B = 0), S13's optimum is the compression point t_c
	## = (2 * (A - B) + w_a - w_b) / 4, under a's least particle, and
	## water passes half of it (S12) from particle 0 to particle 9, b's
	## first:
	##   (100, 40):  (262_144 + 15_360) / 4 = 69_376, half 34_688;
	##   (40, 100):  (262_144 - 15_360) / 4 = 61_696, half 30_848;
	##   (70, 70):   262_144 / 4 = 65_536, half 32_768;
	##   (100, -50): (262_144 + 25_600) / 4 = 71_936, half 35_968;
	## more toward the lower pressure, less against it. Under (100, 40)
	## a's excess goes from m to 96_384, (96_384 - 131_072) * (96_384 +
	## 131_072 + 25_600) = -34_688 * 253_056 = -8_778_006_528, and b's from
	## 0 to 34_688, 34_688 * (34_688 + 10_240) = 1_558_462_464: dcomp =
	## -7_219_544_064, under the move's -2_013_265_920, so the share is the
	## pass's choice; under (100, -50) it is -35_968 * 251_776 + 35_968 *
	## 35_968 = -7_762_182_144, under the move's -3_355_443_200; under the
	## other two no move stands. The key is then paced, and no move
	## stands after the share: under (100, 40) the particle that gave
	## holds 96_384 q, a's whole excess then, and its move would change
	## compression by -96_384 * (96_384 + 25_600) + 96_384 * (131_072 +
	## 34_688 + 10_240) = 96_384 * 54_016 > 0, an eighth's by more, and a
	## move b to a adds to the fuller cell; likewise under the other
	## three. So every run takes no move and one share, and the fills
	## after it are 1_179_648 less the share and FRAC_ONE with it. Break:
	## leave w out of the compression term (every scene would share
	## 32_768), read both weights from one cell, or exchange them.
	var got: Array = [_pressed(100, 40), _pressed(40, 100), _pressed(70, 70), _pressed(100, -50)]
	var kept: Array = [5, 5, 5, 5, 5, 5, 5, 5, 5, 6, 6, 6, 6, 6, 6, 6, 6]
	var expected: Array = [
		[[MOVE_AB, 0, -2_013_265_920, 0, 2], [kept, 0, 0, 0, 0], [1_144_960, 1_083_264]],
		[[NONE, -1, 0, 0, 2], [kept, 0, 0, 0, 0], [1_148_800, 1_079_424]],
		[[NONE, -1, 0, 0, 2], [kept, 0, 0, 0, 0], [1_146_880, 1_081_344]],
		[[MOVE_AB, 0, -3_355_443_200, 0, 2], [kept, 0, 0, 0, 0], [1_143_680, 1_084_544]],
	]
	var ok := got == expected
	var msg := "expected [the best move [kind, i, dcomp, dgrav, valued], the run [cells, moves a to b, b to a, capped, closed], the fills after it] under (p_a, p_b) = (100, 40), (40, 100), (70, 70) and (100, -50) %s; got %s" % [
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
	## (With the water laid first the water left in a then shares with the
	## eighth that crossed, their columns standing 2 * m and m high: t* = m
	## / 2, water's half of it 32_768 q, from particle 2 to particle 0;
	## with the mercury laid first no key is held in both cells. No cell
	## changes either way.)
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
		LiqSettle.apply(pair, across, best)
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
	## The valuations (risk 12's count, the moves': the swaps and the
	## exchanges value nothing in a pair of one class, as
	## swap_not_within_a_class and exchange_needs_two_classes hold, nor
	## is an exchange with change formed outside the exchanges' walk, and
	## the shares none here: with n in b, 1 to 39, the key is held in both
	## cells and the optimum is t_g = (64 * q + (40 - n) * q - n * q) / 2 =
	## (52 - n) * q, at least 13 * q and within the interval, so it
	## reaches a's least particle, q, in every pass and the remainder rule
	## leaves the whole move; a key left without a share counts no
	## valuation; and the exchange shares none, a pair of one class
	## having no two keys of different classes): deduplicated, the first pass values one move (forty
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
	var first := LiqSettle.choose(_pair(s, true), s, false, tally)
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
	## + 1) < 0, from 5|4 it is 0), four moves; the half eighth that would
	## level 5|4 is then the share's, t* = m / 2, water's half of it 32_768
	## q from particle 4 to particle 0, with no cell changed (before it the
	## optimum reaches a whole eighth and the remainder rule leaves the
	## move). The steam's pair is loud: from 8|1 a share of an eighth
	## would lower gravity and relieve nothing, and is no candidate.
	## Break: leave gas out of a pair of gas alone, run such a pair as a
	## quiet one, or let gas alone skip the compression term.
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
	## grid: carried_below, so not in flight) and takes part. The four
	## phases, the lists rebuilt before each, the fields those of the
	## substep's start:
	##   phase 0 runs (6,7) alone ((0,1) and (3,4) hold no particle):
	##     three eighths beside none, 2 * rho * m * (0 - 3 * m + m) < 0,
	##     particle 0 crosses to its mirror across x = 65_536, 131_071 -
	##     16_384 = 114_687; two then stand beside one, where no move
	##     descends and the share levels: t* = m / 2 = 65_536, water's half
	##     of it 32_768 q, from particle 1, the first of cell 6's two, to
	##     particle 0, which then holds 163_840 q;
	##   phase 1 runs (1,2), (4,5) and (7,8). In (1,2) the eighth of cell
	##     2 is in flight (its cell AIR, cell 5 with room and not FLUID)
	##     and nothing is valued. In (4,5) the eighth of cell 5 takes part
	##     (cell 8 below it is FLUID) and its move into the empty cell 4
	##     changes grav2 by 0; the empty cell receives no share. In (7,8),
	##     163_840 q beside four eighths: the optimum, (163_840 - 524_288)
	##     / 2 = -180_224, is past an eighth, so the move b to a is the
	##     candidate, 2 * rho * m * (163_840 - 4 * m + m) < 0, and particle
	##     3 crosses to 262_143 - 147_456 = 114_687; then 294_912 q stand
	##     beside 393_216: a further eighth would rise (294_912 - 393_216 +
	##     131_072 > 0), t* = -49_152, and water's half of it, 24_576 q,
	##     passes from particle 4, the first of cell 8's three, to the
	##     smaller of cell 7's two, particle 3;
	##   phase 2 runs (2,5) alone: the upper eighth flies, the lower one's
	##     move up rises, and the key has no taking-part particle above;
	##   phase 3 runs (3,6), (4,7) and (5,8): the bottom row's moves up
	##     rise, and in (5,8) the eighth of cell 5 fits cell 8 (368_640 q
	##     now, four eighths by stage 3's fill: it fits both) and moves
	##     down, 2 * rho * m * (368_640 + m - 8 * m - m) < 0, to its mirror
	##     across y = 131_072, 262_143 - 73_728 = 188_415 (the optimum
	##     there, (8 * m + m - 368_640) / 2, is past the eighth: no share).
	## So the pairs that run are [6,7], [1,2, 4,5, 7,8], [2,5] and [3,6,
	## 4,7, 5,8], the particles end in cells [7, 6, 6, 7, 8, 8, 8, 8, 2],
	## two moves a to b and one b to a (the counts of the plan's Task 4,
	## read again with the shares: they stand), two shares, the books
	## hold, the flying particle keeps every word, and no index leaves the
	## grid: every
	## position is within the 3 * 65_536 quanta of each axis. The phases
	## run one by one and LiqSettle.run on a second copy leave the same
	## words. Break: read the cell below a bottom-row particle, run x to
	## width - 1 (the pair (2,3) wraps a row), run y to height - 1, or
	## mirror across a's own face.
	var s := _edge_scene()
	var start: Array = [s.type[8], s.type[6], LiqBuoyancy.carried_below(s, 0), LiqSettlePair.in_flight(s, 0), LiqSettlePair.in_flight(s, 8)]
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
	var amounts: Array = []
	for i in range(s.live):
		amounts.append(s.particle(i, W_AMOUNT))
	var got: Array = [
		_cells(s), tally.taken[MOVE_AB], tally.taken[MOVE_BA], _words(s, 0, [W_POS_X, W_POS_Y]), _words(s, 3, [W_POS_X, W_POS_Y]),
		_words(s, 7, [W_POS_X, W_POS_Y]), s.particles.slice(8 * LiquidConstants.PARTICLE_WORDS, 9 * LiquidConstants.PARTICLE_WORDS) == flying_before,
		outside, whole.particles == s.particles, whole_tally.books_bad, whole_tally.taken[MOVE_AB], whole_tally.taken[MOVE_BA],
		tally.taken[SHARE], whole_tally.taken[SHARE], amounts,
	]
	var expected: Array = [
		[7, 6, 6, 7, 8, 8, 8, 8, 2], 2, 1, [114_687, 139_264], [114_687, 139_264], [147_456, 188_415], true, 0, true, 0, 2, 1, 2, 2,
		[163_840, 98_304, EIGHTH, 155_648, 106_496, EIGHTH, EIGHTH, EIGHTH, EIGHTH],
	]
	var ok := start == start_expected and pairs == pairs_expected and got == expected
	var msg := "expected [type of cell 8, of cell 6, carried_below and in_flight of the bottom-row particle 0, in_flight of particle 8] %s, the pairs run in phases 0 to 3 %s and [the cells, moves a to b, b to a, the places of particles 0, 3 and 7, the flying particle's words kept, positions off the grid, run() leaving the same words, its books_bad, its moves a to b, b to a, the shares taken phase by phase and by run(), the amounts] %s; got %s, %s, %s" % [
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
	## is not empty: it moves particles (both move kinds taken) and
	## shares (an amount is a particle word like any other), so the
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
		tally.books_bad, bare.particles == s.particles, tally.taken[SHARE] > 0,
	]
	var expected: Array = [[], true, true, true, 1, true, true, 0, true, true]
	var ok := got == expected
	var msg := "expected [the arrays changed outside the particle buffer, the lists and the flags, the named fields among the %d arrays compared, the particle buffer changed, the live count kept, the changed flag, a move a to b taken, a move b to a taken, books_bad, the same words with no tally, a share taken] %s; got %s (the arrays that differ: %s)" % [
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
	## pinned figure; the run is not empty (moves of both kinds and
	## shares are taken; a share's paced mark lives in its pair, so no
	## order of the pairs shows in it). The order pairs are run in shows in no word, by the law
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
		_lines("static func run_phase(", "\\bpairs_of\\(s, phase, \\(flags & REVERSED\\) != 0\\)"), taken[SHARE] > 0,
	]
	var expected: Array = [true, true, true, true, true, true, true, true, 0, true, 1, true]
	var ok := got == expected
	var msg := "expected [the hash equal under REVERSED, the particle words equal, the tally equal, the two walks of phase 0 different, the words equal under PLAIN, the candidates taken equal under PLAIN, a move a to b taken, a move b to a taken, books_bad, more valuations in a pair under PLAIN, the lines of run_phase that hand the walk REVERSED's bit, a share taken] %s; got %s (hashes %d and %d, tallies %s, %s and %s)" % [
		str(expected), str(got), forward[0], backward[0], str(forward_tally), str(backward[2]), str(plain_tally)]
	return H.result("settle_reversed_walk_equal", ok, msg)


static func _every_kind(flags: int) -> Array:
	## The scene of LiquidTestHelpers.every_kind_scene run for twelve
	## substeps of the stage alone, a tick's worth (the fields formed,
	## then LiqSettle.run under flags, with one tally). Returns [the fold
	## of the particle buffer, the buffer, the tally's row].
	var s := L.every_kind_scene()
	var tally := LiqSettleTally.new()
	for _substep in range(LiquidConstants.SUBSTEPS_PER_TICK):
		L.settle_fields(s)
		LiqSettle.run(s, flags, tally)
	return [_fold(s), s.particles.duplicate(), _tally_row(tally)]


static func _test_every_kind_scene_vacuity() -> Dictionary:
	## The scene the walk's two exactness tests run on is not idle (plan
	## Task 9): on LiquidTestHelpers.every_kind_scene twelve runs of the
	## stage alone take every kind of candidate S7 names, so an equality
	## of two walks over it is an equality over moves both ways, swaps,
	## exchanges, shares, exchange shares and exchanges with change, in
	## horizontal pairs and in vertical ones, paced and not. Where each
	## comes from, by the scene's rooms: the pool to level gives the moves
	## both ways and the shares; four mercury eighths beside four of water
	## a swap; two mercury quarters beside four water eighths the exchange
	## of one for two (it leaves the fills and descends by -2 * 2 * m *
	## 204_800 * (4 * m - 2 * m), under the quarter's own move and its
	## swap for one eighth); the full cells of 600_000 q of mercury beside
	## 400_000 q an exchange share; two mercury particles of 300_000 q
	## beside eight water eighths an exchange with change; and the four
	## columns the pace's candidates: a tracer and a grain laid due, a
	## water eighth that rises through mercury at 10_112 a substep and is
	## due at the seventh run (7 * 10_112 = 70_784), and a capped exchange
	## share a run. Pairs wait meanwhile (the mercury over that water for
	## six runs, and others), the guard closes no pass and the books
	## stand. The counts by kind are the replay's and are not pinned;
	## what is held is that none is 0. Break: lay a room at rest, or run
	## the scene for fewer substeps than the rising water needs.
	var row: Array = _every_kind(0)[2]
	var taken: Array = row[0]
	var kinds: Array = []
	for kind in range(MOVE_AB, LiqSettleChoice.KINDS):
		var count: int = taken[kind]
		kinds.append(count > 0)
	var waits: int = row[3]
	var got: Array = [kinds, taken[NONE], waits > 0, row[1], row[6]]
	var expected: Array = [[true, true, true, true, true, true, true], 0, true, 0, 0]
	var ok := got == expected
	var msg := "expected, over twelve runs of the stage on the every-kind scene, [each kind taken (the move a to b, the move b to a, the swap, the exchange, the share, the exchange share, the exchange with change), the count at NONE, a pair waited, passes_closed, books_bad] %s; got %s (the tally [taken by kind, passes_closed, pairs_capped, waits, no_receiver, valuations_most, books_bad] %s)" % [
		str(expected), str(got), str(row)]
	return H.result("settle_every_kind_scene_vacuity", ok, msg)


static func _test_reversed_walk_every_kind() -> Dictionary:
	## S2's law of order on every kind of candidate (design 6.2; exact
	## S1; the gate H6 at unit scale; plan Task 9): the pairs of a phase
	## share no cell and a pair reads and writes only its own two cells'
	## particles and fields no phase writes, so a phase's result does not
	## depend on the order its pairs are taken in. The every-kind scene,
	## twelve substeps of the stage alone: under REVERSED, which walks
	## every phase's pairs in the opposite order, the particle buffer
	## hashes alike and is word for word the same, the sink credits among
	## its words (a holder's gain, its payment and the reset are its
	## pair's own), and so is every count of the tally. The flag is not
	## idle: the two walks of each of the four phases differ on the scene.
	## An equality with no pinned figure; settle_every_kind_scene_vacuity
	## holds that every kind is taken in it. Break: keep the pace's
	## working state across pairs (a holder's credit would then follow
	## the walk), read a credit another pair of the phase stored, pair
	## every x in a horizontal phase, or walk forward whatever the flag.
	var forward := _every_kind(0)
	var backward := _every_kind(LiqSettle.REVERSED)
	var scene := L.every_kind_scene()
	L.settle_fields(scene)
	var differ: Array = []
	for phase in range(LiqSettle.PHASES):
		differ.append(LiqSettle.pairs_of(scene, phase, false) != LiqSettle.pairs_of(scene, phase, true))
	var forward_buffer: PackedInt32Array = forward[1]
	var backward_buffer: PackedInt32Array = backward[1]
	var got: Array = [forward[0] == backward[0], forward_buffer == backward_buffer, forward[2] == backward[2], differ]
	var expected: Array = [true, true, true, [true, true, true, true]]
	var ok := got == expected
	var msg := "expected [the hash equal under REVERSED, the particle words equal, the tally equal, the two walks of each phase different] %s; got %s (hashes %d and %d, tallies %s and %s)" % [
		str(expected), str(got), forward[0], backward[0], str(forward[2]), str(backward[2])]
	return H.result("settle_reversed_walk_every_kind", ok, msg)


static func _drawn(n: int) -> LiquidState:
	## Pair n of the drawn pairs of settle_plain_walk_equal, drawn by
	## FixedMath.hash32 under DRAWN_SEED: the fixture's pair, horizontal
	## or vertical, each cell laid with 2 to 7 particles of mercury, water
	## (one in three carrying ash, a second key of its class) and sand
	## that together fill it (in one draw of eight the cells are part
	## full, 600_000 to 1_299_999 q, in one a quantum off a cell), in
	## irregular amounts or, one cell in three, in eighths, which are the
	## equal particles the deduplication acts on. Every particle is laid
	## with a sink credit: 0, POS_ONE, or a figure from -POS_ONE to
	## POS_ONE. The fields are formed.
	var subs: Array = [[H.MERCURY, LIQUID], [H.WATER, LIQUID], [H.SAND, SEDIMENT]]
	var horizontal := FixedMath.hash32(DRAWN_SEED, n, 0, 0) % 2 == 0
	var s := L.settle_pair(horizontal)
	var shape := FixedMath.hash32(DRAWN_SEED, n, 1, 0) % 8
	for side in range(2):
		var cell := _a(s) if side == 0 else _b(s, horizontal)
		var room := FRAC_ONE
		if shape == 0:
			room = 600_000 + FixedMath.hash32(DRAWN_SEED, n, 2, side) % 700_000
		elif shape == 1:
			room = FRAC_ONE + FixedMath.hash32(DRAWN_SEED, n, 2, side) % 3 - 1
		var eighths := FixedMath.hash32(DRAWN_SEED, n, 8, side) % 3 == 0
		var count := 2 + FixedMath.hash32(DRAWN_SEED, n, 3, side) % 6
		for j in range(count):
			var at := side * 16 + j
			var sub: Array = subs[FixedMath.hash32(DRAWN_SEED, n, 4, at) % 3]
			var amount := room
			if j < count - 1:
				amount = mini(room, 1 + FixedMath.hash32(DRAWN_SEED, n, 5, at) % (2 * room / count))
				if eighths and room >= EIGHTH:
					amount = EIGHTH
			amount = mini(amount, FRAC_ONE)
			if amount <= 0:
				continue
			room -= amount
			var substance: int = sub[0]
			var kind: int = sub[1]
			var laid := L.lay(s, cell, substance, kind, [amount])
			if substance == H.WATER and FixedMath.hash32(DRAWN_SEED, n, 6, at) % 3 == 0:
				s.set_particle(laid[0], W_SOLUTE_A, H.ASH)
			var credit := 0
			var sort := FixedMath.hash32(DRAWN_SEED, n, 7, at) % 4
			if sort == 1:
				credit = POS_ONE
			elif sort > 1:
				credit = FixedMath.hash32(DRAWN_SEED, n, 9, at) % (2 * POS_ONE + 1) - POS_ONE
			s.set_particle(laid[0], W_SINK_CREDIT, credit)
	L.settle_fields(s)
	return s


static func _test_plain_walk_equal() -> Dictionary:
	## The deduplication is exact (the plan's decision 2 and Task 9;
	## design 9.1's equivalent form): the twin skips a candidate whose
	## class, amount and gates equal an earlier one's of the same kind
	## and direction, except the upper particle of a swap, an exchange
	## or an exchange with change in a pair the pace acts in; PLAIN values
	## every candidate, as the device's form does. The two walks take the
	## same candidates and leave the same words, the sink credits among
	## them: a skipped candidate has an earlier one's value and loses the
	## tie to it, and under the pace it has that one's holder and classes,
	## so the pace was asked the same question and no credit accrues by
	## it that had not already.
	## On the every-kind scene, twelve substeps: the particle buffer is
	## word for word the same and hashes alike, the candidates taken and
	## the pairs that waited are the same, and PLAIN's most valuations in
	## a pair are more, so the deduplication was not idle.
	## And on 256 drawn pairs (_drawn), one run of the pair each way: the
	## words, the candidates taken by kind and the waits are equal in
	## every one. The draws are held not to be idle or of one sort: over
	## the 256 every kind of candidate is taken, pairs wait, both
	## orientations are drawn, and in some pairs PLAIN values more than
	## the deduplicated walk (it never values fewer). The counts are the
	## replay's and are not pinned. Break: deduplicate the upper cell's
	## equal particles under the pace (each holds its own credit: one
	## would gain and pass where two should), deduplicate across classes
	## or across directions, skip a candidate before its amount is read,
	## or hand a builder the walk's flag turned.
	var forward := _every_kind(0)
	var plain := _every_kind(LiqSettle.PLAIN)
	var forward_buffer: PackedInt32Array = forward[1]
	var plain_buffer: PackedInt32Array = plain[1]
	var forward_tally: Array = forward[2]
	var plain_tally: Array = plain[2]
	var scene: Array = [
		forward[0] == plain[0], forward_buffer == plain_buffer, forward_tally[0] == plain_tally[0], forward_tally[3] == plain_tally[3],
		plain_tally[5] > forward_tally[5],
	]
	var scene_expected: Array = [true, true, true, true, true]
	var equal := 0
	var fewer := 0
	var more := 0
	var waited := 0
	var sorts := {}
	var taken := PackedInt64Array()
	taken.resize(LiqSettleChoice.KINDS)
	for n in range(DRAWN_PAIRS):
		var s := _drawn(n)
		var t := _drawn(n)
		var horizontal := s.width > s.height
		var s_tally := LiqSettleTally.new()
		var t_tally := LiqSettleTally.new()
		LiqSettle.run_pair(s, _a(s), _b(s, horizontal), horizontal, 0, s_tally)
		LiqSettle.run_pair(t, _a(t), _b(t, horizontal), horizontal, LiqSettle.PLAIN, t_tally)
		if s.particles == t.particles and s_tally.taken == t_tally.taken and s_tally.waits == t_tally.waits:
			equal += 1
		if t_tally.valuations_most < s_tally.valuations_most:
			fewer += 1
		if t_tally.valuations_most > s_tally.valuations_most:
			more += 1
		waited += s_tally.waits
		sorts["level" if horizontal else "upright"] = true
		for kind in range(LiqSettleChoice.KINDS):
			taken[kind] += s_tally.taken[kind]
	var kinds: Array = []
	for kind in range(MOVE_AB, LiqSettleChoice.KINDS):
		kinds.append(taken[kind] > 0)
	var drawn: Array = [equal, fewer, more > 0, waited > 0, sorts.size(), kinds]
	var drawn_expected: Array = [DRAWN_PAIRS, 0, true, true, 2, [true, true, true, true, true, true, true]]
	var ok := scene == scene_expected and drawn == drawn_expected
	var msg := "expected on the every-kind scene [the hash equal under PLAIN, the particle words equal, the candidates taken equal, the waits equal, more valuations in a pair under PLAIN] %s, and of %d drawn pairs [those with equal words, candidates and waits, those PLAIN valued fewer in, some it valued more in, some that waited, the orientations drawn, each kind taken] %s; got %s, %s (taken by kind over the draws %s, %d waits, PLAIN valued more in %d; the scene's tallies %s and %s)" % [
		str(scene_expected), DRAWN_PAIRS, str(drawn_expected), str(scene), str(drawn), str(Array(taken)), waited, more, str(forward_tally), str(plain_tally)]
	return H.result("settle_plain_walk_equal", ok, msg)


static func _tracer_rows() -> Array:
	## Design 6.10's pair of the first swap of a sinking tracer, as rows
	## of _stand: a holds a mercury eighth (index 0) and seven water
	## eighths (1 to 7), b eight water eighths (8 to 15).
	return [[[H.MERCURY, LIQUID, [EIGHTH]], [H.WATER, LIQUID, _eighths(7)]], [[H.WATER, LIQUID, _eighths(8)]]]


static func _test_swap_first_of_a_sinking_tracer() -> Dictionary:
	## S7's third candidate (design 6.5) on design 6.10's pair, "the first
	## swap of a sinking tracer": a vertical pair, a holding mercury 131_072
	## q (index 0) and water 917_504 q (seven eighths, 1 to 7) over b's
	## water 1_048_576 q (eight eighths, 8 to 15); rho = [221_184, 16_384].
	## Both cells are exactly full, so each move puts a cell an eighth over
	## a cell, dcomp = m * m = 17_179_869_184, and is refused: the
	## mercury's and a water eighth's down, a water eighth's up, three
	## valued, none standing. The swap of the mercury for b's first eighth
	## leaves both fills, dcomp = 0, and by the header's figure with t = g
	## = m its dgrav is -2 * F * m * (rho_m - rho_w) = -2 * 1_048_576 *
	## 131_072 * 204_800 = -56_294_995_342_131_200, the design's figure
	## (its four changes: -68_539_156_829_044_736 and 8_303_511_812_964_352
	## for the mercury, 8_725_724_278_030_336 and -4_785_074_604_081_152
	## for the water on the sums so left). The swaps valued: in a vertical
	## pair of more than one class each particle of the upper cell is
	## valued on its own (the plan's decision 2: S18's pace holds each its
	## own credit), and for each the equal particles of b are one
	## valuation: the mercury against b's eight equal eighths is one; a's
	## seven waters meet no other class in b; so 1, and 8 under PLAIN. The
	## one-for-one exchange is the same two transfers and ties: a to b,
	## the mercury for the first eighth (m = 1), and b to a, an eighth for
	## the mercury, two tries deduplicated (a's waters find no mercury in
	## b), 1 + 8 = 9 under PLAIN; the first stands among the exchanges, and
	## in the pass the swap, which S7 orders before them. So the stage
	## takes one swap and nothing else: the mercury in b, b's first eighth
	## in a, both fills FRAC_ONE; after it every candidate raises the
	## mercury or puts a cell over, and the pair ends. The pass's own
	## count is the builders' together, the walk's flag reaching each of
	## the first three: 3 + 1 + 2 = 6 valuations, and under PLAIN (8 + 8
	## moves) + 8 + 9 = 33. The shares add none to either count (derived
	## again with the plan's Task 6): the water's key is held in both
	## cells, but both are exactly full, so S13's interval is the one
	## point 0, t* = 0, under the dead band, and no share's value is
	## formed; the mercury's key is held in a alone. The exchange shares
	## add none either (derived again with the plan's Task 7): an
	## exchange share needs both its keys in both cells, and the mercury
	## is one particle, in a before the swap and in b after it. Nor does
	## the exchange with change (derived again with the plan's Task 8):
	## every particle of the pair is an eighth, so each walk reaches its
	## particle's amount exactly at its first particle and none passes
	## it. A swap
	## exchanges the two particles' places, both words, and seats both
	## (S9): the mercury, laid at (81_920, 73_728) moving at
	## (100, 200) with carries (3, 4), stands where the eighth stood,
	## (81_920, 139_264), its y velocity and y carry zeroed and those of x
	## kept, and the eighth where the mercury stood (a mirror would land
	## them at y = 188_415 and 122_879). The PLAIN walk leaves the same.
	## Break: value a swap on its net transfer alone (dgrav 0), value the
	## second transfer on the sums of the pair's start
	## (-55_169_095_435_288_576), offer the exchanges before the swaps,
	## apply a swap as two mirrored crossings, deduplicate the upper
	## cell's particles of a vertical pair, or hand a builder the walk's
	## flag turned.
	var rows := _tracer_rows()
	var rows_a: Array = rows[0]
	var rows_b: Array = rows[1]
	var motion: Array = [
		[0, W_VEL_X, 100], [0, W_VEL_Y, 200], [0, W_CARRY_X, 3], [0, W_CARRY_Y, 4], [8, W_VEL_X, 100], [8, W_VEL_Y, 200], [8, W_CARRY_X, 3],
		[8, W_CARRY_Y, 4],
	]
	var s := _stand(false, rows_a, rows_b, motion)
	var credits: Array = [s.particle(0, W_SINK_CREDIT), s.particle(7, W_SINK_CREDIT), s.particle(8, W_SINK_CREDIT)]
	var built := _built(s, false)
	var passes: Array = [LiqSettle.choose(_pair(s, false), s, false).valued, LiqSettle.choose(_pair(s, false), s, true).valued]
	var ran := _ran(s, false)
	var places: Array = [_words(s, 0, MOVED), _words(s, 8, MOVED)]
	var plain := _ran(_stand(false, rows_a, rows_b, motion), false, LiqSettle.PLAIN)
	var built_expected: Array = [
		[NONE, -1, 0, 0, 3], [SWAP, 0, 8, 0, -56_294_995_342_131_200, 1], [EXCHANGE, 0, 0, 1, 1, 0, -56_294_995_342_131_200, 2], [8, 9, true],
	]
	var ran_expected: Array = [[7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7], 0, 1, 0, [FRAC_ONE, FRAC_ONE]]
	var places_expected: Array = [[81_920, 139_264, 100, 0, 3, 0], [81_920, 73_728, 100, 0, 3, 0]]
	var credits_expected: Array = [POS_ONE, POS_ONE, 0]
	var passes_expected: Array = [6, 33]
	var ok := (credits == credits_expected and built == built_expected and passes == passes_expected and ran == ran_expected
		and places == places_expected and plain == ran_expected)
	var msg := "expected the credits laid on particles 0, 7 and 8 %s, [the best move [kind, i, dcomp, dgrav, valued], the best swap [kind, i, j, dcomp, dgrav, valued], the best exchange [kind, i, dir, klass, m, dcomp, dgrav, valued], [swaps valued under PLAIN, tries valued under PLAIN, the same bests]] %s, the first pass's valuations deduplicated and PLAIN %s, the run [cells, moves, swaps, exchanges, fills] %s, deduplicated and PLAIN, and the (pos, vel, carry) of the mercury and of the eighth it was swapped for %s; got %s, %s, %s, %s and PLAIN %s, %s" % [
		str(credits_expected), str(built_expected), str(passes_expected), str(ran_expected), str(places_expected), str(credits), str(built),
		str(passes), str(ran), str(plain), str(places)]
	return H.result("swap_first_of_a_sinking_tracer", ok, msg)


static func _one_class_rows() -> Array:
	## Rows of _stand for a horizontal pair of water alone in which a swap
	## or an exchange within the class would descend were it valued: two
	## particles of 300_000 q in a (indices 0, 1) beside 200_000 q (2) and
	## 150_000 q (3) in b.
	return [[[H.WATER, LIQUID, [300_000, 300_000]]], [[H.WATER, LIQUID, [200_000, 150_000]]]]


static func _test_swap_not_within_a_class() -> Dictionary:
	## S7 (design 6.5): a swap is between particles of different classes;
	## a swap inside one class is a transfer of the difference, which the
	## share finds exactly. A horizontal pair of water alone on a floor, a
	## holding two particles of 300_000 q (F_a = 600_000) beside b's 200_000
	## and 150_000 q (F_b = 350_000). No whole move descends: a particle of
	## m crossing a to b changes grav2 by 2 * rho * m * (F_b - F_a + m) =
	## 2 * rho * 300_000 * 50_000 > 0, and b to a by 2 * rho * m * (F_a -
	## F_b + m) > 0; three moves valued (a's two are one figure). Were the
	## swap of a's 300_000 for b's 200_000 valued, it is the transfer of
	## 100_000 q a to b, worth 2 * 16_384 * 100_000 * (350_000 - 600_000 +
	## 100_000) = -491_520_000_000_000, a descent, and it would be taken
	## (and the swap for b's 150_000 the same figure, 150_000 * -100_000).
	## The builder values no swap in the pair, deduplicated or PLAIN, and
	## the stage takes none: the transfer is the share's, t* = (600_000 -
	## 350_000) / 2 = 125_000 q, of which water's half, 62_500 q, passes
	## from particle 0 to b's smallest, particle 3, with no particle
	## moved (share_worked_change holds that law). The class decides and
	## not the key: with b's
	## two particles carrying a solute (ash, 1000 q) the pair holds two
	## keys of one class, and still no swap is valued (the plan's Review
	## Focus: two keys of one class never swap), nor is there a share
	## then: neither key is held in both cells. Break: swap any two
	## particles of unequal amounts, or tell particles apart by their key
	## or their substance in place of their class.
	var rows := _one_class_rows()
	var rows_a: Array = rows[0]
	var rows_b: Array = rows[1]
	var s := _stand(true, rows_a, rows_b)
	var pair := _pair(s, true)
	var worth := LiqSettlePotential.transfer(pair.rho, pair.sums_a, pair.sums_b, 0, 100_000, pair.hh_a)
	var built := _built(s, true)
	var ran := _ran(s, true)
	var solute: Array = [[2, W_SOLUTE_A, H.ASH], [2, W_SOLUTE_AMT_A, 1000], [3, W_SOLUTE_A, H.ASH], [3, W_SOLUTE_AMT_A, 1000]]
	var keyed := _stand(true, rows_a, rows_b, solute)
	var keyed_pair := _pair(keyed, true)
	var keys: Array = [keyed_pair.key_of(0) != keyed_pair.key_of(2), keyed_pair.rho.size()]
	var keyed_swaps: Array = [_swaps(keyed, true), _swaps(keyed, true, true)]
	var keyed_ran := _ran(keyed, true)
	var got: Array = [
		Array(pair.rho), worth, built[0], built[1], built[3], ran[2], keys, keyed_swaps, keyed_ran[2],
	]
	var none: Array = [NONE, -1, -1, 0, 0, 0]
	var expected: Array = [[16_384], -491_520_000_000_000, [NONE, -1, 0, 0, 3], none, [0, 0, true], 0, [true, 1], [none, none], 0]
	var ok := got == expected
	var msg := "expected [rho, the worth of 100_000 q a to b, the best move, the best swap [kind, i, j, dcomp, dgrav, valued], [swaps and tries valued under PLAIN, the same bests], the swaps the run takes, with a solute in b [the keys differ, the classes], the best swap deduplicated and PLAIN, the swaps the run takes] %s; got %s" % [
		str(expected), str(got)]
	return H.result("swap_not_within_a_class", ok, msg)


static func _test_swap_levels_an_interface() -> Dictionary:
	## S7's swaps in a horizontal pair (design 6.5; S9's applying): on a
	## floor, a full of mercury (eight eighths, indices 0 to 7) beside b
	## full of water (8 to 15). Every move puts a cell over. With k eighths
	## swapped a holds (8 - k) * m of mercury under k * m of water and b
	## k * m of mercury under (8 - k) * m of water, and twice the
	## potential, in m * m, is rho_m * ((8 - k)^2 + k^2) + rho_w * (k * (16
	## - k) + (8 - k) * (8 + k)) = 64 * (rho_m + rho_w) - (16 * k - 2 * k
	## * k) * (rho_m - rho_w): the swap from k to k + 1 changes it by -(14
	## - 4 * k) * (rho_m - rho_w) * m * m, with (rho_m - rho_w) * m * m =
	## 204_800 * 2^34 = 3_518_437_208_883_200: -49_258_120_924_364_800,
	## -35_184_372_088_832_000, -21_110_623_253_299_200 and
	## -7_036_874_417_766_400 for the first four, and +7_036_874_417_766_400
	## for a fifth, as for the swap back, so four are taken and the
	## interface stands level, four eighths of each in each cell. Read
	## pass by pass from the builder and applied by LiqSettle.apply: the
	## first mercury of a's order for the first water of b's order each
	## time, (0, 8), (1, 9), (2, 10), (3, 11), b's mercury being passed
	## over as of the swapper's own class; a horizontal pair deduplicates
	## both sides, so the first pass values one swap and each later one
	## two (a mercury for a water, a water for a mercury). After the first
	## swap particle 0 stands at the eighth's place in b, (147_456, 73_728),
	## and the eighth at (81_920, 73_728). Break: walk a's or b's order
	## from the last particle, swap a particle for one of its own class,
	## leave the pair's class sums as they were after a swap, or stop
	## after the first swap.
	var s := _stand(true, [[H.MERCURY, LIQUID, _eighths(8)]], [[H.WATER, LIQUID, _eighths(8)]])
	var pair := _pair(s, true)
	var got: Array = []
	for swap_pass in range(5):
		var best := LiqSettleChoice.new()
		LiqSettleWhole.swaps(pair, best, LiqSettle.gravity_open(pair), false)
		got.append([best.kind, best.i, best.j, best.dcomp, best.dgrav, best.valued])
		if best.kind != NONE:
			LiqSettle.apply(pair, s, best)
		if swap_pass == 0:
			got.append([_words(s, 0, [W_POS_X, W_POS_Y]), _words(s, 8, [W_POS_X, W_POS_Y])])
	got.append([Array(pair.sums_a), Array(pair.sums_b), pair.fill_a, pair.fill_b, Array(pair.members(0)), Array(pair.members(1))])
	var expected: Array = [
		[SWAP, 0, 8, 0, -49_258_120_924_364_800, 1], [[147_456, 73_728], [81_920, 73_728]], [SWAP, 1, 9, 0, -35_184_372_088_832_000, 2],
		[SWAP, 2, 10, 0, -21_110_623_253_299_200, 2], [SWAP, 3, 11, 0, -7_036_874_417_766_400, 2], [NONE, -1, -1, 0, 0, 2],
		[[524_288, 524_288], [524_288, 524_288], FRAC_ONE, FRAC_ONE, [4, 5, 6, 7, 8, 9, 10, 11], [0, 1, 2, 3, 12, 13, 14, 15]],
	]
	var ok := got == expected
	var msg := "expected, pass by pass, the best swap [kind, i, j, dcomp, dgrav, valued] (after the first, the places of particles 0 and 8) and at the end [sums_a, sums_b, fill_a, fill_b, members of a, of b] %s; got %s" % [
		str(expected), str(got)]
	return H.result("swap_levels_an_interface", ok, msg)


static func _test_swap_loud_pair_takes_only_relief() -> Dictionary:
	## S7 with S5 (design 6.3, 6.5): in a loud pair a swap is a candidate
	## only when dcomp < 0. The tracer's pair (_tracer_rows) with one of
	## a's water eighths at vel_x = 16_384, QUIET_SPEED_Q: the pair is
	## loud, the swap of the mercury is valued (one) and, leaving
	## compression as it is, is no candidate; no particle changes cell. At
	## 16_383 the pair is quiet and the swap is taken. And a swap that
	## relieves is taken in a loud pair: a holding mercury 300_000 q
	## (index 0) and six water eighths (1 to 6), 1_086_432 q, 37_856 q over
	## a cell, above b's water of 262_144 q (7), five eighths (8 to 12)
	## and 93_216 q (13), 1_010_720 q, 37_856 q under. Every move puts b
	## over by more than it relieves a (the least, an eighth down: -37_856^2
	## + 93_216^2 > 0) or adds to a, so none stands (five valued). The
	## swap of the mercury for b's 262_144 q carries a net 37_856 q down
	## and leaves both cells exactly full: dcomp = (0 - 37_856) * (0 +
	## 37_856) = -1_433_076_736, and by the header's figure with t =
	## 300_000, g = 262_144, u = 786_432, W = 1_010_720 (g - t = -37_856, u
	## + g - W = 37_856): dgrav = -2 * 1_048_576 * (221_184 * 300_000 -
	## 16_384 * 262_144) - 2 * 16_384 * 37_856 * 37_856 = -2_097_152 *
	## 62_060_232_704 - 46_959_058_485_248 = -130_196_700_194_144_256 (a
	## loud pair forms gravity; it only takes nothing that does not
	## relieve). The swaps for an eighth and for the 93_216 q put b over
	## (dcomp 15_746_792_448 and 27_103_592_448) and are no candidates:
	## three valued for the mercury on its own, seven under PLAIN. The
	## stage takes the one swap, mercury in b and the 262_144 q in a, both
	## fills FRAC_ONE, and no exchange (a loud pair has none). Break: gate
	## a loud pair's swaps on dcomp <= 0, or leave the gate to the moves
	## alone.
	var rows := _tracer_rows()
	var loud := _stand(false, rows[0], rows[1], [[1, W_VEL_X, QUIET]])
	var loud_swaps := _swaps(loud, false)
	var loud_ran := _ran(loud, false)
	var quiet := _stand(false, rows[0], rows[1], [[1, W_VEL_X, QUIET - 1]])
	var quiet_ran := _ran(quiet, false)
	var tracer: Array = [_pair(_stand(false, rows[0], rows[1], [[1, W_VEL_X, QUIET]]), false).loud, loud_swaps, loud_ran, quiet_ran[2]]
	var still: Array = [4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7]
	var tracer_expected: Array = [true, [NONE, -1, -1, 0, 0, 1], [still, 0, 0, 0, [FRAC_ONE, FRAC_ONE]], 1]
	var rows_a: Array = [[H.MERCURY, LIQUID, [300_000]], [H.WATER, LIQUID, _eighths(6)]]
	var rows_b: Array = [[H.WATER, LIQUID, [262_144, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 93_216]]]
	var fast: Array = [[1, W_VEL_X, QUIET]]
	var s := _stand(false, rows_a, rows_b, fast)
	var fills := _fills(s, false)
	var built := _built(s, false)
	var ran := _ran(s, false)
	var plain := _ran(_stand(false, rows_a, rows_b, fast), false, LiqSettle.PLAIN)
	var got: Array = [fills, built, ran, plain == ran]
	var expected: Array = [
		[1_086_432, 1_010_720],
		[[NONE, -1, 0, 0, 5], [SWAP, 0, 7, -1_433_076_736, -130_196_700_194_144_256, 3], [NONE, -1, 0, -1, 0, 0, 0, 0], [7, 0, true]],
		[[7, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7], 0, 1, 0, [FRAC_ONE, FRAC_ONE]], true,
	]
	var ok := tracer == tracer_expected and got == expected
	var msg := "expected, for the tracer's pair with a particle at the quiet speed, [loud, the best swap, the run [cells, moves, swaps, exchanges, fills], the swaps taken one quantum slower] %s, and for the loud pair a swap relieves [the fills, [the best move, the best swap, the best exchange, [swaps and tries valued under PLAIN, the same bests]], the run, the PLAIN run equal] %s; got %s, %s" % [
		str(tracer_expected), str(expected), str(tracer), str(got)]
	return H.result("swap_loud_pair_takes_only_relief", ok, msg)


static func _test_swap_closed_pass_reads_no_gravity() -> Dictionary:
	## N5 (design 7.3) on the swaps: in a pass the gravity guard closed a
	## swap's gravity change reads 0 and it is a candidate only when it
	## lowers compression, the least dcomp taken. The crowded pair of
	## exchange_not_in_closed_pass with b's 224_288 q of mercury: a holds
	## mercury 300_000 q (index 0), five water eighths (1 to 5) and two
	## whole-cell particles of mercury (6, 7), 3_052_512 q; b seven water
	## eighths (8 to 14), mercury 224_288 q (15) and two whole-cell
	## particles of mercury (16, 17), 3_238_944 q; p 0. The guard is closed
	## as there (221_185 * 5_336_096 >= 2^40), and a net t passing a to b
	## changes compression by 2 * t * (t + 186_432). The best move is a
	## water eighth up, 2 * -131_072 * 55_360 = -14_512_291_840 (the
	## 224_288 q up overshoots; six valued). The swap of a's first water
	## eighth for b's mercury of 224_288 q carries a net 93_216 q up, 2 *
	## -93_216 * 93_216 = -17_378_445_312, the least of the pass; every
	## other swap carries a net down or more than 186_432 q up (a water
	## eighth for a whole-cell mercury, 917_504 q up) and is no candidate.
	## So the swap of particle 1 for particle 15 stands, with dgrav 0: no
	## gravity is formed. (The mercury's share ties with it and comes
	## later in S7's order: the compression point is 2 * (A - B) / 4 =
	## -93_216, the same net, which b's first whole-cell particle would
	## pass to a's 300_000 q at the same -17_378_445_312 and a dgrav of 0;
	## the swap, valued first, stands. The water's share, half of that,
	## relieves less.) The swaps valued, the upper particles each on
	## its own: the 300_000 q against b's water, one; each of a's five
	## waters against b's two mercury figures, ten; each whole-cell
	## mercury against b's water, two: 13, and 7 + 5 * 3 + 2 * 7 = 36 under
	## PLAIN. The pass's choice is that swap at (-17_378_445_312, 0): the
	## stage hands the swaps the guard it read. The stage takes the one
	## swap, the fills then both 3_145_728 q, where no net either way
	## relieves (2 * t * t > 0). Break: form a swap's gravity whatever the
	## guard, in the builder or by handing it an open guard, or take the
	## first candidate that relieves in a closed pass.
	var crowd: Array = [H.MERCURY, LIQUID, [FRAC_ONE, FRAC_ONE]]
	var rows_a: Array = [[H.MERCURY, LIQUID, [300_000]], [H.WATER, LIQUID, _eighths(5)], crowd]
	var rows_b: Array = [[H.WATER, LIQUID, _eighths(7)], [H.MERCURY, LIQUID, [224_288]], crowd]
	var s := _stand(false, rows_a, rows_b)
	var open := LiqSettle.gravity_open(_pair(s, false))
	var fills := _fills(s, false)
	var built := _built(s, false)
	var first := LiqSettle.choose(_pair(s, false), s, false)
	var chosen: Array = [first.kind, first.i, first.j, first.dcomp, first.dgrav]
	var ran := _ran(s, false)
	var plain := _ran(_stand(false, rows_a, rows_b), false, LiqSettle.PLAIN)
	var got: Array = [open, fills, built, chosen, ran, plain == ran]
	var expected: Array = [
		false, [3_052_512, 3_238_944],
		[[MOVE_BA, 8, -14_512_291_840, 0, 6], [SWAP, 1, 15, -17_378_445_312, 0, 13], [NONE, -1, 0, -1, 0, 0, 0, 0], [36, 0, true]],
		[SWAP, 1, 15, -17_378_445_312, 0],
		[[4, 7, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 4, 7, 7], 0, 1, 0, [3_145_728, 3_145_728]], true,
	]
	var ok := got == expected
	var msg := "expected [the guard open, the fills, [the best move, the best swap [kind, i, j, dcomp, dgrav, valued], the best exchange, [swaps and tries valued under PLAIN, the same bests]], the pass's choice [kind, i, j, dcomp, dgrav], the run [cells, moves, swaps, exchanges, fills], the PLAIN run equal] %s; got %s" % [
		str(expected), str(got)]
	return H.result("swap_closed_pass_reads_no_gravity", ok, msg)


static func _one_for_two_rows() -> Array:
	## Rows of _stand for the exchange of one for two: a holds a mercury
	## particle of a quarter of a cell, 262_144 q (index 0), and six water
	## eighths (1 to 6), b eight water eighths (7 to 14); both cells are
	## exactly full.
	return [[[H.MERCURY, LIQUID, [2 * EIGHTH]], [H.WATER, LIQUID, _eighths(6)]], [[H.WATER, LIQUID, _eighths(8)]]]


static func _test_exchange_one_for_two() -> Dictionary:
	## S8 (design 6.5): the exchange, one for many. A vertical pair, a
	## holding a mercury particle of 262_144 q = 2 * m (index 0) and six
	## water eighths (1 to 6), full, over b's eight water eighths (7 to
	## 14), full. Each move puts a cell over (three valued, none
	## standing), and the one swap valued, the mercury for an eighth,
	## carries a net eighth down and puts b over, dcomp = m * m > 0. The
	## exchange: for the mercury and the other class, water, the walk of
	## b's water in b's order sums 131_072, then 262_144, which reaches the
	## particle's amount at m = 2 and does not pass it: one try, the
	## mercury down for the first two eighths up. Both fills stand, dcomp
	## = 0, and by the header's figure with t = g = 2 * m: dgrav = -2 * F *
	## 2 * m * (rho_m - rho_w) = -2 * 1_048_576 * 262_144 * 204_800 =
	## -112_589_990_684_262_400. By the law's changes, in m * m: the
	## mercury down, in a D = rho_m * 20 + rho_w * 12 and the change -2 *
	## (D - 2 * rho_m) = -(36 * rho_m + 24 * rho_w), in b D = 16 * rho_w
	## and the change 2 * (D + 2 * rho_m) = 4 * rho_m + 32 * rho_w; the
	## water up on the sums so left, in a D = 28 * rho_w and the change 2
	## * 30 * rho_w = 60 * rho_w, in b D = 20 * rho_w and the change -2 *
	## 18 * rho_w = -36 * rho_w; together -32 * rho_m + 32 * rho_w = -32 *
	## 204_800 * 2^34, the same number. The other try valued, b to a: a
	## water eighth up for the mercury down (the walk of a's mercury
	## passes the eighth at its first particle, m = 1, so there is no try
	## of m - 1), which puts b an eighth over; a's waters find no mercury
	## in b: two tries deduplicated, 1 + 8 = 9 under PLAIN. The stage takes
	## the one exchange: the mercury lands at its mirror across the face y
	## = 131_072, 262_143 - 73_728 = 188_415, seated (laid moving at (100,
	## 200) with carries (3, 4): its y velocity and carry zeroed, those of
	## x kept), and b's first two eighths at theirs, 262_143 - 139_264 =
	## 122_879, their x kept (81_920 and 114_688): each particle of an
	## exchange crosses by its own mirror, where a swap exchanges places.
	## Both cells are exactly full after, and no candidate is left: the
	## pair ends. Break: stop the walk at the first particle (one for one
	## alone), value the try on the particle's transfer alone, carry the
	## group the same way as the particle, cross the last m of the class
	## in place of the first, or apply the exchange as a swap of places.
	var rows := _one_for_two_rows()
	var motion: Array = [
		[0, W_VEL_X, 100], [0, W_VEL_Y, 200], [0, W_CARRY_X, 3], [0, W_CARRY_Y, 4], [7, W_VEL_X, 100], [7, W_VEL_Y, 200], [7, W_CARRY_X, 3],
		[7, W_CARRY_Y, 4],
	]
	var s := _stand(false, rows[0], rows[1], motion)
	var built := _built(s, false)
	var ran := _ran(s, false)
	var places: Array = [_words(s, 0, MOVED), _words(s, 7, MOVED), _words(s, 8, [W_POS_X, W_POS_Y])]
	var plain := _ran(_stand(false, rows[0], rows[1], motion), false, LiqSettle.PLAIN)
	var built_expected: Array = [
		[NONE, -1, 0, 0, 3], [NONE, -1, -1, 0, 0, 1], [EXCHANGE, 0, 0, 1, 2, 0, -112_589_990_684_262_400, 2], [8, 9, true],
	]
	var ran_expected: Array = [[7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7], 0, 0, 1, [FRAC_ONE, FRAC_ONE]]
	var places_expected: Array = [[81_920, 188_415, 100, 0, 3, 0], [81_920, 122_879, 100, 0, 3, 0], [114_688, 122_879]]
	var ok := built == built_expected and ran == ran_expected and places == places_expected and plain == ran_expected
	var msg := "expected [the best move, the best swap, the best exchange [kind, i, dir, klass, m, dcomp, dgrav, valued], [swaps and tries valued under PLAIN, the same bests]] %s, the run [cells, moves, swaps, exchanges, fills] %s, deduplicated and PLAIN, and [the mercury's (pos, vel, carry), the first eighth's, the second eighth's place] %s; got %s, %s and PLAIN %s, %s" % [
		str(built_expected), str(ran_expected), str(places_expected), str(built), str(ran), str(plain), str(places)]
	return H.result("exchange_one_for_two", ok, msg)


static func _tried(rows_a: Array, rows_b: Array) -> Array:
	## A vertical scene of _stand read and run: [the fills before, the
	## builders (_built), the run (_ran), whether the PLAIN run of a second
	## copy is equal].
	var s := _stand(false, rows_a, rows_b)
	var fills := _fills(s, false)
	var built := _built(s, false)
	var ran := _ran(s, false)
	var plain := _ran(_stand(false, rows_a, rows_b), false, LiqSettle.PLAIN)
	return [fills, built, ran, plain == ran]


static func _test_exchange_three_tries() -> Dictionary:
	## S8's tries (design 6.5): the walk of the other class sums amounts to
	## the first count m whose sum reaches the particle's amount, and the
	## tries are the first m - 1 when the sum at m passes the amount and m
	## > 1, the first m, and all of them when every one falls short. Three
	## vertical pairs, each read by the header's figure, dgrav = -2 * F *
	## (rho_m * t - rho_w * g) + 2 * rho_w * (g - t) * (u + g - W).
	## The try of m - 1. a holds mercury 300_000 q (index 0), five water
	## eighths (1 to 5) and water 93_216 q (6), exactly full; b seven water
	## eighths (7 to 13) and 93_216 q, last in order (14): 1_010_720 q,
	## 37_856 q under. The walk of b's water sums 131_072, 262_144 and
	## 393_216, which passes 300_000 at m = 3: two tries. The first two
	## eighths up, g = 262_144: a net 37_856 q goes down, b ends exactly
	## full and a 37_856 q under, dcomp = 0, and with u = 748_576, W =
	## 1_010_720, u + g - W = 0: dgrav = -2_097_152 * (221_184 * 300_000 -
	## 16_384 * 262_144) = -2_097_152 * 62_060_232_704 =
	## -130_149_741_135_659_008. The first three up, g = 393_216: a net
	## 93_216 q goes up into the full a, dcomp = 93_216 * 93_216 =
	## 8_689_222_656 > 0, refused. So the try of m - 1 stands; four tries
	## valued (those two; b to a, an eighth and the 93_216 q each for the
	## mercury, which put b over), 2 + 8 = 10 under PLAIN. After the two
	## tries the walk's exchange with change is valued (the plan's Task 8;
	## the sum passed the mercury, and the try that stands leaves
	## compression as it is): need = 300_000 - 262_144 = 37_856 of the
	## third eighth, to a's smallest water, the 93_216 q; equal amounts
	## cross, so by the header's figure with g = t it is worth -2 * F *
	## 300_000 * 204_800 = -128_849_018_880_000_000, which is not under the
	## try of m - 1: that try lifts 37_856 q less water and b had the room
	## for the difference. So five are valued, and 11 under PLAIN, the try
	## still standing. (From below the eighth's and the 93_216 q's walks
	## pass at a's one mercury particle, m = 1, and b holds no mercury:
	## no receiver, nothing valued.) No move stands
	## (b has room for 37_856 q and no particle is that small: five
	## valued), nor a swap (the mercury for an eighth or for the 93_216 q
	## puts b over: two valued, eight under PLAIN). The stage takes the
	## one exchange: the mercury in b, b's first two eighths in a.
	## The try of m. a holds the mercury and five water eighths (1 to 5),
	## 955_360 q, 93_216 q under a cell; b eight eighths (6 to 13) and the
	## 93_216 q (14), 1_141_792 q, 93_216 q over; p 0. The same walk and
	## the same two tries. The first three up carry a net 93_216 q up and
	## leave both cells exactly full: dcomp = (0 - 93_216) * (0 + 93_216) =
	## -8_689_222_656, and with u = 655_360, W = 1_141_792, g - t = 93_216,
	## u + g - W = -93_216: dgrav = -2_097_152 * (66_355_200_000 -
	## 6_442_450_944) - 2 * 16_384 * 93_216 * 93_216 =
	## -125_646_141_508_288_512 - 284_728_447_991_808 =
	## -125_930_869_956_280_320. The first two up put b further over
	## (dcomp 8_490_646_528 > 0). No exchange with change is formed behind
	## the try of three: it lowers compression, and an exchange with
	## change is a candidate only when the best so far does not (four
	## valued still). The lone move up of the 93_216 q ties on
	## compression, -8_689_222_656, both cells exactly full, and is the
	## best move (an eighth up leaves a 37_856 q over: -7_256_145_920); its
	## dgrav rises, 93_216 * 16_384 * (4_101_088 - 2_190_368) =
	## 2_918_148_923_719_680 (in a D = rho_w * 2 * (1_048_576 + 955_360),
	## in b D = rho_w * 2 * 1_141_792), so the exchange, later in S7's
	## order, is strictly under it and stands: the stage takes the
	## exchange and no move, the mercury in b, b's first three eighths in
	## a, both cells exactly full.
	## All of them. A whole-cell particle of mercury (index 0) over five
	## water eighths (1 to 5): the walk sums to 655_360 and every count
	## falls short, so the one try is all five up for the mercury down: a
	## net 393_216 q down, b exactly full, dcomp = 0, and with t = F, g = 5
	## * m, u = 0, W = 5 * m, u + g - W = 0: dgrav = -2 * F * (rho_m * 8 *
	## m - rho_w * 5 * m) = -16 * (8 * rho_m - 5 * rho_w) * m * m = -16 *
	## 1_687_552 * 2^34 = -463_870_761_619_161_088. The mercury's move
	## down puts b five eighths over and its swap for an eighth four. All
	## five cross. (The walk's sum never passes the mercury, so there is
	## no exchange with change.)
	## Break: try the first m alone or the first m - 1 alone, try m - 1
	## when the sum only reaches the amount, drop the try when every
	## particle falls short, or gate an exchange on leaving compression as
	## it is.
	var mercury: Array = [H.MERCURY, LIQUID, [300_000]]
	var short: Array[int] = [EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 93_216]
	var under := _tried([mercury, [H.WATER, LIQUID, short]], [[H.WATER, LIQUID, _eighths(8, 93_216)]])
	var third_try := LiqSettlePotential.comp_change(FRAC_ONE, FRAC_ONE + 93_216, 0) + LiqSettlePotential.comp_change(1_010_720, 1_010_720 - 93_216, 0)
	var over := _tried([mercury, [H.WATER, LIQUID, _eighths(5)]], [[H.WATER, LIQUID, _eighths(9, 93_216)]])
	var whole := _tried([[H.MERCURY, LIQUID, [FRAC_ONE]]], [[H.WATER, LIQUID, _eighths(5)]])
	var got: Array = [under, third_try, over, whole]
	var expected: Array = [
		[
			[FRAC_ONE, 1_010_720],
			[[NONE, -1, 0, 0, 5], [NONE, -1, -1, 0, 0, 2], [EXCHANGE, 0, 0, 1, 2, 0, -130_149_741_135_659_008, 5], [8, 11, true]],
			[[7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7], 0, 0, 1, [1_010_720, FRAC_ONE]], true,
		],
		8_689_222_656,
		[
			[955_360, 1_141_792],
			[
				[MOVE_BA, 14, -8_689_222_656, 2_918_148_923_719_680, 4], [NONE, -1, -1, 0, 0, 2],
				[EXCHANGE, 0, 0, 1, 3, -8_689_222_656, -125_930_869_956_280_320, 4], [9, 11, true],
			],
			[[7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7], 0, 0, 1, [FRAC_ONE, FRAC_ONE]], true,
		],
		[
			[FRAC_ONE, 655_360],
			[[NONE, -1, 0, 0, 2], [NONE, -1, -1, 0, 0, 1], [EXCHANGE, 0, 0, 1, 5, 0, -463_870_761_619_161_088, 2], [5, 6, true]],
			[[7, 4, 4, 4, 4, 4], 0, 0, 1, [655_360, FRAC_ONE]], true,
		],
	]
	var ok := got == expected
	var msg := "expected, for the mercury of 300_000 q in a full cell over 1_010_720 q, then the dcomp of its try of three, then for it 93_216 q under a cell over a cell 93_216 q over, then for a whole-cell particle over five eighths, each [the fills, [the best move, the best swap, the best exchange [kind, i, dir, klass, m, dcomp, dgrav, valued], [swaps and tries valued under PLAIN, the same bests]], the run [cells, moves, swaps, exchanges, fills], the PLAIN run equal] %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_three_tries", ok, msg)


static func _test_exchange_three_classes_order() -> Dictionary:
	## S8 in a pair of three classes (design 6.5; the plan's Review Focus):
	## for a particle the other classes are tried in class order, densest
	## first, and of all the tries the least stands. rho = [221_184,
	## 40_960, 16_384]: mercury, sand, water; sand's class is 2.5 times
	## water's.
	## The order, on a tie. a holds a mercury particle of 2 * m (index 0)
	## over b's sand particle of 2 * m (1, sediment) and water particle of
	## 5 * m (2); b is FLUID, so the mercury above it is not in flight. For
	## the mercury the sand is walked first: its one particle reaches 2 *
	## m, the try is one for one, and in m * m the potential goes from 36
	## * rho_m (a) + 4 * rho_s + 45 * rho_w (b) to 36 * rho_s (a) + 4 *
	## rho_m + 45 * rho_w (b): -32 * (rho_m - rho_s) = -32 * 180_224 * 2^34
	## = -99_079_191_802_150_912. Then the water: its one particle passes
	## 2 * m at m = 1, the try is the mercury for the 5 * m, and the
	## potential goes to 105 * rho_w (a) + 4 * rho_m + 12 * rho_s (b): -32
	## * rho_m + 8 * rho_s + 60 * rho_w, which with 8 * rho_s = 20 * rho_w
	## and 32 * rho_s = 80 * rho_w is the same number (the two tries lift
	## equal masses, rho_s * 2 * m = rho_w * 5 * m, by the same height).
	## Neither puts a cell over. The tie goes to the first valued: the
	## sand's, klass 1. The two tries b to a are the same two exchanges
	## and tie as well: four valued, the first standing, a to b.
	## The least. a holds the mercury of 2 * m (index 0) and six water
	## eighths (1 to 6), b sand and water eighths laid in turn (sand 7, 9,
	## 11, 13; water 8, 10, 12, 14); both cells full. The mercury for b's
	## first two sand eighths: from 36 * rho_m + 156 * rho_w (a) + 16 *
	## rho_s + 48 * rho_w (b) to 36 * rho_s + 156 * rho_w (a) + 4 * rho_m +
	## 12 * rho_s + 48 * rho_w (b), -32 * (rho_m - rho_s), the figure
	## above. The mercury for b's first two water eighths, 8 and 10, the
	## sand between them passed over: to 192 * rho_w (a) + 4 * rho_m + 32
	## * rho_s + 28 * rho_w (b), -32 * rho_m + 16 * rho_s + 16 * rho_w =
	## -16 * 385_024 * 2^34 = -105_834_591_243_206_656, the less: the sand
	## stays low. It stands though the sand's try was valued first, klass
	## 2, m 2. The tries valued: a to b, the upper particles each on its
	## own, the mercury two and each of a's six waters one (for a sand
	## eighth; there is no mercury in b), eight; b to a deduplicated, a
	## sand eighth for the mercury and for a water eighth, a water eighth
	## for the mercury, three: 11, and 8 + 4 * 2 + 4 = 20 under PLAIN. No
	## move stands (four valued), and of the swaps (the mercury for an
	## eighth puts b over; a's water for b's sand lifts the sand,
	## 5_910_974_510_923_776 > 0) none: eight valued, 8 + 6 * 4 = 32 under
	## PLAIN. The stage takes the one exchange: the mercury in b, water 8
	## and 10 in a, every sand eighth still in b.
	## Break: walk the classes lightest first (the tie then stands with
	## the water), take the first try under (0, 0) and not the least, or
	## count the other classes' particles into a class's walk.
	var tie := _stand(false, [[H.MERCURY, LIQUID, [2 * EIGHTH]]], [[H.SAND, SEDIMENT, [2 * EIGHTH]], [H.WATER, LIQUID, [5 * EIGHTH]]])
	var pair := _pair(tie, false)
	var tied: Array = [
		Array(pair.rho), pair.takes_part(0),
		LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, 0, 2 * EIGHTH, 1, -2 * EIGHTH, pair.hh_a),
		LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, 0, 2 * EIGHTH, 2, -5 * EIGHTH, pair.hh_a),
		_exchanges(tie, false), _exchanges(tie, false, true),
	]
	var tied_best: Array = [EXCHANGE, 0, 0, 1, 1, 0, -99_079_191_802_150_912, 4]
	var tied_expected: Array = [[221_184, 40_960, 16_384], true, -99_079_191_802_150_912, -99_079_191_802_150_912, tied_best, tied_best]
	var rows_a: Array = [[H.MERCURY, LIQUID, [2 * EIGHTH]], [H.WATER, LIQUID, _eighths(6)]]
	var rows_b: Array = []
	for _k in range(4):
		rows_b.append([H.SAND, SEDIMENT, [EIGHTH]])
		rows_b.append([H.WATER, LIQUID, [EIGHTH]])
	var least := _tried(rows_a, rows_b)
	var least_pair := _pair(_stand(false, rows_a, rows_b), false)
	var sand_try := LiqSettlePotential.transfer_pair(least_pair.rho, least_pair.sums_a, least_pair.sums_b, 0, 2 * EIGHTH, 1, -2 * EIGHTH, least_pair.hh_a)
	var least_expected: Array = [
		[FRAC_ONE, FRAC_ONE],
		[[NONE, -1, 0, 0, 4], [NONE, -1, -1, 0, 0, 8], [EXCHANGE, 0, 0, 2, 2, 0, -105_834_591_243_206_656, 11], [32, 20, true]],
		[[7, 4, 4, 4, 4, 4, 4, 7, 4, 7, 4, 7, 7, 7, 7], 0, 0, 1, [FRAC_ONE, FRAC_ONE]], true,
	]
	var ok := tied == tied_expected and least == least_expected and sand_try == -99_079_191_802_150_912
	var msg := "expected, for mercury over one sand and one water particle of equal mass, [rho, the mercury takes part, the sand try's dgrav, the water try's, the best exchange [kind, i, dir, klass, m, dcomp, dgrav, valued] deduplicated and PLAIN] %s, and for mercury over sand and water eighths [the fills, [the best move, the best swap, the best exchange, [swaps and tries valued under PLAIN, the same bests]], the run [cells, moves, swaps, exchanges, fills], the PLAIN run equal] %s with the sand try's dgrav -99_079_191_802_150_912; got %s, %s, %d" % [
		str(tied_expected), str(least_expected), str(tied), str(least), sand_try]
	return H.result("exchange_three_classes_order", ok, msg)


static func _test_exchange_from_below() -> Dictionary:
	## S8's second direction (design 6.5): after a to b the exchanges b to
	## a, the single particle from the lower cell and the group from the
	## upper, valued with the signs reversed. A vertical pair, a full of
	## mercury eighths (indices 0 to 7) over b's water particle of 2 * m
	## (8) and six water eighths (9 to 14), full. a to b, each mercury
	## eighth on its own: the walk of b's water passes the eighth at its
	## first particle, the 2 * m, m = 1, so the one try is the eighth down
	## for 2 * m up, which puts a an eighth over: eight tries, none
	## standing. b to a: the water of 2 * m for a's first two mercury
	## eighths, the walk reaching 2 * m at m = 2: both fills stand, and in
	## m * m twice the potential goes from 192 * rho_m (a) + 64 * rho_w (b)
	## to 132 * rho_m + 60 * rho_w (a: six eighths of mercury under the
	## water) + 4 * rho_m + 60 * rho_w (b), -56 * (rho_m - rho_w) = -56 *
	## 204_800 * 2^34 = -197_032_483_697_459_200; then a water eighth for
	## one mercury eighth, to 161 * rho_m + 31 * rho_w (a) + rho_m + 63 *
	## rho_w (b), -30 * (rho_m - rho_w) = -105_553_116_266_496_000, not
	## less. Ten tries (b's six equal eighths are one), 8 + 7 = 15 under
	## PLAIN. The best swap is that last exchange's equal, mercury 0 for
	## water eighth 9 (the 2 * m is first in b's order and puts a over):
	## sixteen valued, each of a's eight against b's two figures, 8 * 7 =
	## 56 under PLAIN. The pass's choice is the exchange from below, dir 1,
	## the single particle 8, klass 0, m 2: applied, the water lands at its
	## mirror in a, (81_920, 262_143 - 139_264 = 122_879), and mercury 0
	## and 1 at theirs in b, y = 262_143 - 73_728 = 188_415, x kept; a
	## then holds six eighths of mercury and the 2 * m of water, b two of
	## mercury and six of water. Break: value b to a with the signs of a
	## to b (the mercury would be drawn from b, which holds none), take
	## the group from the single particle's own cell, cross the group
	## alone, or skip the second direction.
	var s := _stand(false, [[H.MERCURY, LIQUID, _eighths(8)]], [[H.WATER, LIQUID, [2 * EIGHTH]], [H.WATER, LIQUID, _eighths(6)]])
	var built := _built(s, false)
	var pair := _pair(s, false)
	var best := LiqSettle.choose(pair, s, false)
	var chosen: Array = [best.kind, best.i, best.dir, best.klass, best.m, best.dcomp, best.dgrav]
	if best.kind != NONE:
		LiqSettle.apply(pair, s, best)
	var after: Array = [
		Array(pair.sums_a), Array(pair.sums_b), pair.fill_a, pair.fill_b, Array(pair.members(0)), Array(pair.members(1)),
		_words(s, 8, [W_POS_X, W_POS_Y]), _words(s, 0, [W_POS_X, W_POS_Y]), _words(s, 1, [W_POS_X, W_POS_Y]),
	]
	var built_expected: Array = [
		[NONE, -1, 0, 0, 3], [SWAP, 0, 9, 0, -105_553_116_266_496_000, 16], [EXCHANGE, 8, 1, 0, 2, 0, -197_032_483_697_459_200, 10], [56, 15, true],
	]
	var chosen_expected: Array = [EXCHANGE, 8, 1, 0, 2, 0, -197_032_483_697_459_200]
	var after_expected: Array = [
		[786_432, 262_144], [262_144, 786_432], FRAC_ONE, FRAC_ONE, [2, 3, 4, 5, 6, 7, 8], [0, 1, 9, 10, 11, 12, 13, 14],
		[81_920, 122_879], [81_920, 188_415], [114_688, 188_415],
	]
	var ok := built == built_expected and chosen == chosen_expected and after == after_expected
	var msg := "expected [the best move, the best swap, the best exchange [kind, i, dir, klass, m, dcomp, dgrav, valued], [swaps and tries valued under PLAIN, the same bests]] %s, the pass's choice [kind, i, dir, klass, m, dcomp, dgrav] %s and after it [sums_a, sums_b, fill_a, fill_b, members of a, of b, the places of particles 8, 0 and 1] %s; got %s, %s, %s" % [
		str(built_expected), str(chosen_expected), str(after_expected), str(built), str(chosen), str(after)]
	return H.result("exchange_from_below", ok, msg)


static func _test_exchange_not_in_loud_pair() -> Dictionary:
	## S8 with S5 (design 6.3, 6.5): an exchange is never a candidate of a
	## loud pair. The pair of exchange_one_for_two (_one_for_two_rows) with
	## one of a's water eighths at vel_y = -16_384, QUIET_SPEED_Q in
	## magnitude: the pair is loud, no try is valued, deduplicated or
	## PLAIN, and the run of the pair takes nothing: every particle in its
	## cell, both fills FRAC_ONE. One quantum slower, -16_383, the pair is
	## quiet and the exchange of one for two is taken. Break: value the
	## exchanges of a loud pair, or gate them on dcomp < 0 as the moves
	## and the swaps are gated (the exchange here leaves compression as it
	## is, but one that relieves would then pass).
	var rows := _one_for_two_rows()
	var fast: Array = [[1, W_VEL_Y, -QUIET]]
	var loud := _stand(false, rows[0], rows[1], fast)
	var is_loud := _pair(loud, false).loud
	var tries: Array = [_exchanges(loud, false), _exchanges(loud, false, true)]
	var ran := _ran(loud, false)
	var slow: Array = [[1, W_VEL_Y, 1 - QUIET]]
	var quiet := _stand(false, rows[0], rows[1], slow)
	var is_quiet := not _pair(quiet, false).loud
	var quiet_ran := _ran(quiet, false)
	var got: Array = [is_loud, tries, ran, is_quiet, quiet_ran[3]]
	var none: Array = [NONE, -1, 0, -1, 0, 0, 0, 0]
	var expected: Array = [true, [none, none], [[4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7], 0, 0, 0, [FRAC_ONE, FRAC_ONE]], true, 1]
	var ok := got == expected
	var msg := "expected, for the pair of one for two with a particle at the quiet speed, [loud, the best exchange deduplicated and PLAIN, the run [cells, moves, swaps, exchanges, fills], quiet one quantum slower, the exchanges then taken] %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_not_in_loud_pair", ok, msg)


static func _test_exchange_not_in_closed_pass() -> Dictionary:
	## N5 (design 7.3): when the gravity guard is closed there are no
	## exchanges; the pass takes only what lowers compression, among the
	## moves and the swaps (and, when they are built, the shares). A
	## vertical pair crowded past the guard: a holds mercury 300_000 q
	## (index 0), five water eighths (1 to 5) and two whole-cell particles
	## of mercury (6, 7), 3_052_512 q; b seven water eighths (8 to 14),
	## water 224_288 q (15) and two whole-cell particles of mercury (16,
	## 17), 3_238_944 q; p 0. The guard: (221_184 + 1) * (1_048_576 +
	## 3_238_944 + 1_048_576) = 221_185 * 5_336_096 = 1_180_264_393_760, at
	## least 2^40 = 1_099_511_627_776: closed. Both cells are over before
	## and after any candidate, so with A = 2_003_936 and B = 2_190_368
	## their excesses, a net t passing a to b changes compression by (-t) *
	## (2 * A - t) + t * (2 * B + t) = 2 * t * (t + 186_432): under 0 only
	## for a net of less than 186_432 q going up. The moves: a water
	## eighth up, 2 * -131_072 * 55_360 = -14_512_291_840, the first of
	## b's order, particle 8; the 224_288 q up overshoots (2 * -224_288 *
	## -37_856 > 0); everything else carries more than that or goes down.
	## Six moves valued; the best reads dgrav 0, the pass being closed.
	## The swaps (the upper particles each on its own: the 300_000 q
	## against an eighth and the 224_288 q, each water eighth against a
	## whole-cell mercury, each whole-cell mercury against the two waters'
	## figures, 2 + 5 + 4 = 11 valued): each carries a net down or more
	## than 186_432 q up, none relieves, none stands. Were the exchanges
	## valued, the mercury of 300_000 q for b's first three eighths (the
	## walk passes it at m = 3) carries a net 93_216 q up, 2 * -93_216 *
	## 93_216 = -17_378_445_312, under the best move: it would stand (the
	## exchanges are offered before the shares). By the law it is no
	## candidate: the pass's choice is not an exchange and the run of the
	## pair takes none, with a pass counted closed. What the closed pass
	## takes is the share that carries the same net (the plan's Task 6):
	## the compression point is 2 * (A - B) / 4 = -93_216; the mercury's
	## key, first in a's order, passes it whole from b's largest, the
	## first whole-cell particle, index 16, to a's smallest under the
	## ceiling, the 300_000 q, index 0, at 2 * -93_216 * 93_216 =
	## -17_378_445_312 with a dgrav of 0 (the water's key passes half,
	## 46_608 q, 2 * -46_608 * 139_824 = -13_033_833_984, which is more);
	## the fills are then both 3_145_728 q, where nothing relieves. The
	## scene is not idle: the same particles without the four whole-cell
	## ones (a 955_360 q, b 1_141_792 q, the guard open) take that
	## exchange, m = 3, both cells then exactly full, dcomp -8_689_222_656
	## under the best move's -7_256_145_920 (an eighth up, which rises by
	## 131_072 * 16_384 * (4_138_944 - 2_152_512) = 4_265_830_237_863_936)
	## and dgrav -125_930_869_956_280_320 (exchange_three_tries' second
	## pair has these class sums). Break: value the exchanges whatever the
	## guard, or read the guard for the moves alone.
	var mercury: Array = [H.MERCURY, LIQUID, [300_000]]
	var crowd: Array = [H.MERCURY, LIQUID, [FRAC_ONE, FRAC_ONE]]
	var rows_a: Array = [mercury, [H.WATER, LIQUID, _eighths(5)]]
	var rows_b: Array = [[H.WATER, LIQUID, _eighths(8, 224_288)]]
	var s := _stand(false, rows_a + [crowd], rows_b + [crowd])
	var fills := _fills(s, false)
	var open := LiqSettle.gravity_open(_pair(s, false))
	var would := LiqSettlePotential.comp_change(fills[0], fills[0] + 93_216, 0) + LiqSettlePotential.comp_change(fills[1], fills[1] - 93_216, 0)
	var moves := _moves(s, false)
	var swaps := _swaps(s, false)
	var first := LiqSettle.choose(_pair(s, false), s, false)
	var tally := LiqSettleTally.new()
	LiqSettle.run_pair(s, 4, 7, false, 0, tally)
	var chosen: Array = [first.kind, first.giver, first.receiver, first.amount, first.dcomp, first.dgrav]
	var got: Array = [
		fills, open, would, moves, swaps, first.kind == EXCHANGE, tally.taken[EXCHANGE], tally.passes_closed > 0, chosen, _fills(s, false),
	]
	var expected: Array = [
		[3_052_512, 3_238_944], false, -17_378_445_312, [MOVE_BA, 8, -14_512_291_840, 0, 6], [NONE, -1, -1, 0, 0, 11], false, 0, true,
		[SHARE, 16, 0, 93_216, -17_378_445_312, 0], [3_145_728, 3_145_728],
	]
	var bare := _stand(false, rows_a, rows_b)
	var bare_open := LiqSettle.gravity_open(_pair(bare, false))
	var bare_built := _built(bare, false)
	var bare_ran := _ran(bare, false)
	var bare_got: Array = [bare_open, bare_built[0], bare_built[2], bare_ran]
	var bare_expected: Array = [
		true, [MOVE_BA, 6, -7_256_145_920, 4_265_830_237_863_936, 4], [EXCHANGE, 0, 0, 1, 3, -8_689_222_656, -125_930_869_956_280_320, 4],
		[[7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7], 0, 0, 1, [FRAC_ONE, FRAC_ONE]],
	]
	var ok := got == expected and bare_got == bare_expected
	var msg := "expected, for the crowded pair, [the fills, the guard open, the dcomp the exchange of three would have, the best move, the best swap, the pass's choice an exchange, the exchanges the run takes, a pass counted closed, the pass's choice [kind, giver, receiver, amount, dcomp, dgrav], the fills after the run] %s, and without the crowd [the guard open, the best move, the best exchange, the run [cells, moves, swaps, exchanges, fills]] %s; got %s, %s" % [
		str(expected), str(bare_expected), str(got), str(bare_got)]
	return H.result("exchange_not_in_closed_pass", ok, msg)


static func _test_exchange_needs_two_classes() -> Dictionary:
	## S8 (design 6.5): the exchange is only in a pair of more than one
	## class, and a particle's group is of another class. The horizontal
	## pair of water alone of swap_not_within_a_class (_one_class_rows): a
	## holds two particles of 300_000 q beside b's 200_000 and 150_000 q.
	## Were the class not asked, the walk of b for a's first particle
	## passes 300_000 at its second, m = 2, and the try of m - 1, 300_000
	## for 200_000, is the transfer of 100_000 q, worth
	## -491_520_000_000_000, a descent that would stand. No try is valued,
	## deduplicated or PLAIN, and the stage takes no exchange (it takes
	## the share of swap_not_within_a_class, 62_500 q); nor with a
	## solute in b's particles, two keys of one class. The same amounts
	## with a's two particles of mercury are a pair of two classes, and
	## the tries are valued. No cell is over a cell before or after (the
	## fills are 600_000 and 350_000 q). In 10^6 q * q, twice the potential
	## is 360_000 * rho_m + 122_500 * rho_w before. The mercury's walk of
	## b's water passes it at m = 2: the try of m - 1, 300_000 for 200_000,
	## leaves a with 300_000 of mercury under 200_000 of water and b with
	## 300_000 under 150_000, 180_000 * rho_m + (160_000 + 112_500) *
	## rho_w: -180_000 * rho_m + 150_000 * rho_w = -37_355_520_000 * 10^6;
	## the try of m, 300_000 for 350_000, leaves 180_000 * rho_m + 332_500
	## * rho_w: -36_372_480_000 * 10^6, the more. b to a, the 200_000 and
	## the 150_000 each for a's first mercury are the first try again and
	## its mirror image (a with 150_000 of water, b with 200_000: the same
	## sum): four tries deduplicated (a's second mercury is the first's
	## equal), six under PLAIN, the first standing, m = 1. After the
	## mercury's two tries its exchange with change is valued (the plan's
	## Task 8): need = 300_000 - 200_000 = 100_000 of b's 150_000 q, to the
	## 200_000 q that crosses (a holds no water). Equal amounts cross: a
	## is left with 300_000 of mercury under 300_000 of water and b with
	## 300_000 under 50_000, 180_000 * rho_m + (270_000 + 32_500) * rho_w:
	## -180_000 * rho_m + 180_000 * rho_w = -36_864_000_000 * 10^6, which is
	## not under the try of m - 1 (it lifts 100_000 q more water onto a's
	## mercury). From below the two waters' walks pass at a's first
	## mercury, m = 1, and b holds no mercury: no receiver. So five are
	## valued deduplicated and 6 + 2 = 8 under PLAIN, the try still
	## standing. Break: walk the particle's own class, or ask for two keys
	## in place of two classes.
	var rows := _one_class_rows()
	var s := _stand(true, rows[0], rows[1])
	var pair := _pair(s, true)
	var worth := LiqSettlePotential.transfer(pair.rho, pair.sums_a, pair.sums_b, 0, 100_000, pair.hh_a)
	var tries: Array = [_exchanges(s, true), _exchanges(s, true, true)]
	var ran := _ran(s, true)
	var solute: Array = [[2, W_SOLUTE_A, H.ASH], [2, W_SOLUTE_AMT_A, 1000], [3, W_SOLUTE_A, H.ASH], [3, W_SOLUTE_AMT_A, 1000]]
	var keyed := _stand(true, rows[0], rows[1], solute)
	var keyed_tries: Array = [_exchanges(keyed, true), _exchanges(keyed, true, true)]
	var keyed_ran := _ran(keyed, true)
	var two := _stand(true, [[H.MERCURY, LIQUID, [300_000, 300_000]]], rows[1])
	var two_tries: Array = [Array(_pair(two, true).rho), _exchanges(two, true), _exchanges(two, true, true)]
	var none: Array = [NONE, -1, 0, -1, 0, 0, 0, 0]
	var got: Array = [pair.rho.size(), worth, tries, ran[3], keyed_tries, keyed_ran[3], two_tries]
	var expected: Array = [
		1, -491_520_000_000_000, [none, none], 0, [none, none], 0,
		[[221_184, 16_384], [EXCHANGE, 0, 0, 1, 1, 0, -37_355_520_000_000_000, 5], [EXCHANGE, 0, 0, 1, 1, 0, -37_355_520_000_000_000, 8]],
	]
	var ok := got == expected
	var msg := "expected, for the pair of water alone, [its classes, the worth of 100_000 q a to b, the best exchange [kind, i, dir, klass, m, dcomp, dgrav, valued] deduplicated and PLAIN, the exchanges the run takes, the same two with a solute in b, and with a's particles of mercury [rho, the best exchange deduplicated and PLAIN]] %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_needs_two_classes", ok, msg)


static func _test_exchange_out_particles_absent() -> Dictionary:
	## S4 (design 6.3) on the swaps and the exchanges: an out particle is
	## no candidate of any kind, neither the particle that crosses nor one
	## of a group, though it stands in its cell's fill and class sums. The
	## pair of exchange_one_for_two with b's first particle a steam eighth
	## (index 7, gas beside liquid: out) and seven water eighths after it
	## (8 to 14): rho = [221_184, 16_384, 9], both cells full. The swaps:
	## the mercury meets the steam first in b's order and passes it over;
	## one swap is valued, the mercury for a water eighth, which puts b
	## over; a's waters have no partner (the steam is out, the water their
	## own class): none stands. The exchanges: the mercury's walk of b's
	## water starts at particle 8, reaches 2 * m at m = 2 and is the one
	## try, the steam's layer staying where it is above the water, so the
	## value is exchange_one_for_two's, -112_589_990_684_262_400; its walk
	## of the third class finds no particle that takes part and makes no
	## try; the steam is no single particle of an exchange from below; a
	## water eighth of b for the mercury is the second try valued (it
	## puts b over). Two tries, 1 + 7 = 8 under PLAIN; one swap, seven
	## under PLAIN. The stage takes the one exchange, water 8 and 9
	## crossing, and then nothing: the steam stays in b with every word it
	## had (were it a candidate, the second pass would lift it into a for
	## a water eighth, a descent).
	## And an out particle of a is no swap's particle. A horizontal pair
	## on a floor, a holding a steam eighth (index 0, out) and seven water
	## eighths (1 to 7) beside b's eight mercury eighths (8 to 15), both
	## full; in a the steam's layer lies over the water. The first water
	## for the first mercury: in m * m twice the potential goes from (49 *
	## rho_w + 135) + 64 * rho_m to (rho_m + 48 * rho_w + 135) + (49 *
	## rho_m + 15 * rho_w), -14 * (rho_m - rho_w) = -49_258_120_924_364_800
	## (135 = 9 * 15, the steam's eighth over seven eighths either way).
	## The steam for the first mercury would be worth the same (a to rho_m
	## + 63 * rho_w, b to 49 * rho_m + 135) and comes first in a's order:
	## were it a candidate it would stand. The best swap is particle 1 for
	## particle 8, one valued (a horizontal pair deduplicates a's seven
	## waters), 7 * 8 = 56 under PLAIN; the exchanges value two tries, the
	## water for a mercury and the mercury for a water, the first
	## standing; and after a run of the pair the steam is in a with every
	## word it had. That run takes four swaps (swap_levels_an_interface's
	## figures, the steam's layer staying above a's water either way),
	## and from its second pass the water and the mercury are both held
	## in both cells, so an exchange share is valued beside each swap
	## (the plan's Task 7) and loses to it: with k eighths swapped, water
	## to b and mercury back has g = -2 * 204_800 * (8 - 2 * k) * m, t_max
	## one eighth (every particle is one) and, water pacing, t = 65_536,
	## worth 65_536 * (g + 409_600 * 65_536): -19_351_404_648_857_600,
	## -12_314_530_231_091_200 and -5_277_655_813_324_800 for k = 1, 2 and
	## 3, against the swaps' -35_184_372_088_832_000,
	## -21_110_623_253_299_200 and -7_036_874_417_766_400; at k = 4 the
	## interface is level and g = 0. The steam's key is in a alone and
	## is no key of an exchange share. Break: walk a group over every
	## live particle of the
	## class, let an out particle be swapped from either cell, or drop
	## the out particles from the class sums.
	var rows_a: Array = [[H.MERCURY, LIQUID, [2 * EIGHTH]], [H.WATER, LIQUID, _eighths(6)]]
	var rows_b: Array = [[H.STEAM, GAS, [EIGHTH]], [H.WATER, LIQUID, _eighths(7)]]
	var s := _stand(false, rows_a, rows_b)
	var pair := _pair(s, false)
	var read: Array = [Array(pair.rho), pair.takes_part(7), Array(pair.sums_b)]
	var steam_before := s.particles.slice(7 * LiquidConstants.PARTICLE_WORDS, 8 * LiquidConstants.PARTICLE_WORDS)
	var built := _built(s, false)
	var ran := _ran(s, false)
	var steam_kept := s.particles.slice(7 * LiquidConstants.PARTICLE_WORDS, 8 * LiquidConstants.PARTICLE_WORDS) == steam_before
	var plain := _ran(_stand(false, rows_a, rows_b), false, LiqSettle.PLAIN)
	var got: Array = [read, built, ran, steam_kept, plain == ran]
	var expected: Array = [
		[[221_184, 16_384, 9], false, [0, 917_504, 131_072]],
		[[NONE, -1, 0, 0, 3], [NONE, -1, -1, 0, 0, 1], [EXCHANGE, 0, 0, 1, 2, 0, -112_589_990_684_262_400, 2], [7, 8, true]],
		[[7, 4, 4, 4, 4, 4, 4, 7, 4, 4, 7, 7, 7, 7, 7], 0, 0, 1, [FRAC_ONE, FRAC_ONE]], true, true,
	]
	var beside := _stand(true, [[H.STEAM, GAS, [EIGHTH]], [H.WATER, LIQUID, _eighths(7)]], [[H.MERCURY, LIQUID, _eighths(8)]])
	var beside_pair := _pair(beside, true)
	var steam_swap := LiqSettlePotential.transfer_pair(beside_pair.rho, beside_pair.sums_a, beside_pair.sums_b, 2, EIGHTH, 0, -EIGHTH, beside_pair.hh_a)
	var beside_steam := beside.particles.slice(0, LiquidConstants.PARTICLE_WORDS)
	var beside_built := _built(beside, true)
	LiqSettle.run_pair(beside, 5, 6, true)
	var beside_got: Array = [
		beside_pair.takes_part(0), steam_swap, beside_built, beside.cell_of_particle(0), beside.particles.slice(0, LiquidConstants.PARTICLE_WORDS) == beside_steam,
	]
	var beside_expected: Array = [
		false, -49_258_120_924_364_800,
		[[NONE, -1, 0, 0, 2], [SWAP, 1, 8, 0, -49_258_120_924_364_800, 1], [EXCHANGE, 1, 0, 0, 1, 0, -49_258_120_924_364_800, 2], [56, 15, true]],
		5, true,
	]
	var ok := got == expected and beside_got == beside_expected
	var msg := "expected [[rho, the steam takes part, sums_b], [the best move, the best swap, the best exchange [kind, i, dir, klass, m, dcomp, dgrav, valued], [swaps and tries valued under PLAIN, the same bests]], the run [cells, moves, swaps, exchanges, fills], the steam's words kept, the PLAIN run equal] %s, and for steam and water beside mercury [the steam takes part, what its swap would be worth, the builders, the steam's cell after a run, its words kept] %s; got %s, %s" % [
		str(expected), str(beside_expected), str(got), str(beside_got)]
	return H.result("exchange_out_particles_absent", ok, msg)


static func _light_column() -> LiquidState:
	## The vertical fixture's shape (3x4, walled, a = 4 over b = 7) over
	## the fixture's table and a tenth substance, Light (id 9), a liquid
	## authored at 600 ppm, steam's density: density_q floor(600 * 2^20 /
	## 10^6) = floor(629.1456) = 629, so its class is 629 >> 6 = 9, steam's
	## class. No particle.
	var p := L.props()
	p.add_ppm("Light", SubstanceDef.Phase.LIQUID, 600, 1_000_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	var s := LiquidState.new(3, 4, p.size())
	s.set_substance_table(p)
	for y in range(s.height):
		for x in range(s.width):
			if x == 0 or y == 0 or x == s.width - 1 or y == s.height - 1:
				s.obstacle[y * s.width + x] = 1
	return s


static func _test_exchange_group_passes_over_out_particles() -> Dictionary:
	## S8 with S4 (design 6.3, 6.5): a group is the first m taking-part
	## particles of its class, where it is valued and where it is applied;
	## an out particle of the same class standing before them in the
	## cell's order is passed over both times. A class can hold both: a
	## class is a density, not a kind, and a liquid as light as a gas
	## shares the gas's class. The table's tenth substance here, Light, is
	## a liquid of steam's density, class 9 (_light_column). A vertical
	## pair, rho = [16_384, 9]: a holds a water particle of 2 * m (index 0)
	## and six Light eighths (1 to 6), full; b a steam eighth (7, gas
	## beside liquid: out) and seven Light eighths (8 to 14), full, its
	## class sum of 9 the whole cell. The water's walk of class 9 in b
	## passes the steam over, sums Light 8 and 9 to 2 * m and is the one
	## try: the pair of exchange_one_for_two with water for the mercury
	## and class 9 for the water, dcomp 0 and dgrav = -32 * (16_384 - 9) *
	## 2^34 = -9_002_251_452_416_000. Two tries valued (b to a, a Light
	## eighth for the water puts b over), eight under PLAIN; one swap
	## valued, the water for a Light eighth, the steam passed over, seven
	## under PLAIN. The stage takes the exchange and crosses Light 8 and
	## 9, the steam staying in b with every word it had; the fills stand.
	## Break: take the group's particles at the apply from every live
	## particle of the class (the steam would cross, which the pair's
	## applier stops), or tell a group's particles by their kind.
	var s := _light_column()
	var light := s.sub_cap - 1
	var quarter: Array[int] = [2 * EIGHTH]
	var eighth: Array[int] = [EIGHTH]
	L.lay(s, 4, H.WATER, LIQUID, quarter)
	L.lay(s, 4, light, LIQUID, _eighths(6))
	L.lay(s, 7, H.STEAM, GAS, eighth)
	L.lay(s, 7, light, LIQUID, _eighths(7))
	for i in range(7):
		s.set_particle(i, W_SINK_CREDIT, POS_ONE)
	_form(s)
	var pair := _pair(s, false)
	var read: Array = [light, Array(pair.rho), pair.class_at(7) == pair.class_at(8), pair.takes_part(7), pair.takes_part(8), Array(pair.sums_b)]
	var steam_before := s.particles.slice(7 * LiquidConstants.PARTICLE_WORDS, 8 * LiquidConstants.PARTICLE_WORDS)
	var built := _built(s, false)
	var ran := _ran(s, false)
	var steam_kept := s.particles.slice(7 * LiquidConstants.PARTICLE_WORDS, 8 * LiquidConstants.PARTICLE_WORDS) == steam_before
	var got: Array = [read, built, ran, steam_kept]
	var expected: Array = [
		[9, [16_384, 9], true, false, true, [0, FRAC_ONE]],
		[[NONE, -1, 0, 0, 3], [NONE, -1, -1, 0, 0, 1], [EXCHANGE, 0, 0, 1, 2, 0, -9_002_251_452_416_000, 2], [7, 8, true]],
		[[7, 4, 4, 4, 4, 4, 4, 7, 4, 4, 7, 7, 7, 7, 7], 0, 0, 1, [FRAC_ONE, FRAC_ONE]], true,
	]
	var ok := got == expected
	var msg := "expected [[Light's id, rho, the steam and a Light eighth of one class, the steam takes part, the Light eighth takes part, sums_b], [the best move, the best swap, the best exchange [kind, i, dir, klass, m, dcomp, dgrav, valued], [swaps and tries valued under PLAIN, the same bests]], the run [cells, moves, swaps, exchanges, fills], the steam's words kept] %s; got %s" % [
		str(expected), str(got)]
	return H.result("exchange_group_passes_over_out_particles", ok, msg)


static func _test_swap_exchange_ties_to_the_first() -> Dictionary:
	## S7's order on a tie (design 6.5), for the candidates of this task:
	## the moves come before the swaps, and of a walk's tries the first m
	## - 1 before the first m (S8). Two horizontal pairs on a floor, in
	## which a candidate and its mirror image tie; U = 65_536, half an
	## eighth, U * U = 2^32, and no cell is over a cell before or after.
	## A move and a swap. a holds water of 3 * U (index 0) and of 2 * U
	## (1) beside b's mercury of 2 * U (2): twice the potential, in U * U,
	## is 25 * rho_w + 4 * rho_m. The move of the water of 2 * U leaves 9 *
	## rho_w in a and 4 * rho_m + 12 * rho_w in b: -4 * rho_w = -2^48 =
	## -281_474_976_710_656 (the 3 * U would change it by 0, the mercury's
	## move by +20 * rho_w). The swap of the water of 3 * U for the mercury
	## leaves 4 * rho_m + 12 * rho_w in a and 9 * rho_w in b, the move's
	## result turned about the face: the same -2^48 (the other swap, 0).
	## The pass's choice is the move, particle 1, S7's first.
	## Two tries of one walk. a holds water of 3 * U, 2 * U and 3 * U
	## (indices 0 to 2) beside b's mercury of 2 * U, 4 * U and 2 * U (3 to
	## 5), half a cell each: 64 * rho_w + 64 * rho_m. For the mercury of 4
	## * U, b to a, the walk of a's water sums 3 * U and then 5 * U, which
	## passes it at m = 2. The try of m - 1, the mercury for 3 * U of
	## water, leaves 16 * rho_m + 65 * rho_w in a and 16 * rho_m + 33 *
	## rho_w in b; the try of m, for 5 * U, leaves the same two the other
	## way about: both -32 * rho_m + 34 * rho_w = -6_520_832 * 2^32 =
	## -28_006_760_182_710_272. The other tries are less of a descent (a
	## water of 3 * U for the mercury of 2 * U, either way: -24 * rho_m +
	## 26 * rho_w; for b's first two, -24 * rho_m + 42 * rho_w; the water
	## of 2 * U for a mercury of 2 * U: -24 * rho_m + 24 * rho_w). So the
	## best exchange is the mercury of 4 * U, particle 4, from below, for
	## the first one of a's waters, m = 1: six tries valued (the equal
	## particles of each side once), 5 + 4 = 9 under PLAIN. That is read
	## with a's water of 2 * U carrying ash, another key than the other
	## waters' (the tries are by class and are what they were). With all
	## three waters plain the walk's exchange with change (the plan's Task
	## 8) is under both tries and stands in their place: need = 4 * U - 3
	## * U = U of the 2 * U, to the 3 * U that crosses (b holds no water),
	## so 4 * U of each class crosses and each cell is left with 4 * U of
	## mercury under 4 * U of water, 2 * (16 * rho_m + 48 * rho_w): -32 *
	## rho_m + 32 * rho_w = -6_553_600 * 2^32 = -28_147_497_671_065_600;
	## it names the mercury, particle 4, from below, one water crossing
	## back whole (m 1). With the 2 * U salted, j_m is of a key that b
	## does not hold and the 3 * U that crosses is not of: no receiver,
	## and the try of m - 1 stands. One exchange with change is valued
	## beside the tries in either scene, a to b: a water of 3 * U for
	## mercury, whose walk sums 2 * U and then 6 * U; need = U of b's 4 *
	## U, to the 2 * U that crosses; 3 * U of each class crossing leaves a
	## with 3 * U of mercury under 5 * U of water and b with 5 * U under 3
	## * U, 34 * rho_m + 94 * rho_w: -30 * rho_m + 30 * rho_w, which stands
	## until the mercury's tries are valued. So 6 + 1 = 7 are valued with
	## the 2 * U salted (9 + 2 = 11 under PLAIN, each of a's two waters of
	## 3 * U having one) and 6 + 2 = 8 with it plain (9 + 3 = 12). Break:
	## offer the swaps before the moves, or try the first m before the
	## first m - 1.
	var unit := 65_536
	var s := _stand(true, [[H.WATER, LIQUID, [3 * unit, 2 * unit]]], [[H.MERCURY, LIQUID, [2 * unit]]])
	var first := LiqSettle.choose(_pair(s, true), s, false)
	var tied: Array = [_moves(s, true), _swaps(s, true), [first.kind, first.i, first.dcomp, first.dgrav]]
	var tied_expected: Array = [
		[MOVE_AB, 1, 0, -281_474_976_710_656, 3], [SWAP, 0, 2, 0, -281_474_976_710_656, 2], [MOVE_AB, 1, 0, -281_474_976_710_656],
	]
	var waters: Array = [[H.WATER, LIQUID, [3 * unit, 2 * unit, 3 * unit]]]
	var mercuries: Array = [[H.MERCURY, LIQUID, [2 * unit, 4 * unit, 2 * unit]]]
	var t := _stand(true, waters, mercuries, [[1, W_SOLUTE_A, H.ASH]])
	var pair := _pair(t, true)
	var plain_waters := _stand(true, waters, mercuries)
	var tries: Array = [
		LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, 0, -4 * unit, 1, 3 * unit, pair.hh_a),
		LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, 0, -4 * unit, 1, 5 * unit, pair.hh_a),
		_exchanges(t, true), _exchanges(t, true, true), _exchanges(plain_waters, true), _exchanges(plain_waters, true, true),
	]
	var tries_expected: Array = [
		-28_006_760_182_710_272, -28_006_760_182_710_272, [EXCHANGE, 4, 1, 1, 1, 0, -28_006_760_182_710_272, 7],
		[EXCHANGE, 4, 1, 1, 1, 0, -28_006_760_182_710_272, 11], [LiqSettleChoice.CHANGE, 4, 1, 1, 1, 0, -28_147_497_671_065_600, 8],
		[LiqSettleChoice.CHANGE, 4, 1, 1, 1, 0, -28_147_497_671_065_600, 12],
	]
	var ok := tied == tied_expected and tries == tries_expected
	var msg := "expected, for water of 196_608 and 131_072 q beside mercury of 131_072 q, [the best move, the best swap, the pass's choice [kind, i, dcomp, dgrav]] %s, and for three waters beside three mercuries [the dgrav of the mercury of 262_144 q for 196_608 q of water, for 327_680 q, the best exchange [kind, i, dir, klass, m, dcomp, dgrav, valued] deduplicated and PLAIN with the 131_072 q of water of another key, and with it plain] %s; got %s, %s" % [
		str(tied_expected), str(tries_expected), str(tied), str(tries)]
	return H.result("swap_exchange_ties_to_the_first", ok, msg)


static func _valued(horizontal: bool) -> Array:
	## The fixture with two mercury eighths (indices 0, 1) and a water
	## eighth (2) in a, four water eighths (3 to 6) and a mercury eighth
	## (7) in b, read by the builders: [the best swap, the swaps valued
	## under PLAIN, the best exchange, the tries valued under PLAIN, the
	## same bests under PLAIN].
	var s := _stand(horizontal, [[H.MERCURY, LIQUID, _eighths(2)], [H.WATER, LIQUID, _eighths(1)]],
		[[H.WATER, LIQUID, _eighths(4)], [H.MERCURY, LIQUID, _eighths(1)]])
	var built := _built(s, horizontal)
	var plain: Array = built[3]
	return [built[1], plain[0], built[2], plain[1], plain[2]]


static func _test_swap_exchange_valuations() -> Dictionary:
	## The deduplication of the swaps and the exchanges (the plan's
	## decision 2) and their counts (design risk 12; the builders raise
	## the choice's valued where they form a value). A candidate whose
	## class and amount equal an earlier one's of the same kind and
	## direction has its value and loses the tie, so it is not valued:
	## for a swap the particle of a and, for each, the particle of b; for
	## an exchange the single particle. One exception: in a vertical pair
	## of more than one class the particle of the upper cell (a swap's
	## particle of a, an exchange's single particle a to b) is valued on
	## its own, since S18's pace will hold each its own credit. PLAIN
	## values every one and the same candidate stands. The pair: a holds
	## two mercury eighths (indices 0, 1) and a water eighth (2), b four
	## water eighths (3 to 6) and a mercury eighth (7).
	## Horizontal, on a floor. Swaps: a's figures are the mercury (0; 1
	## is its equal) and the water (2); the mercury against b's waters is
	## one valuation, the water against b's mercury one: 2, and under
	## PLAIN 4 + 4 + 1 = 9. Exchanges: a to b, the mercury for b's first
	## water and the water for b's mercury, each a walk of one; b to a, a
	## water for a's first mercury and the mercury for a's water: 4, and
	## under PLAIN 3 + 5 = 8. No cell is over, and none descends: a
	## mercury eighth for a water eighth leaves twice the potential, in m
	## * m, at (rho_m + 8 * rho_w) + (4 * rho_m + 21 * rho_w) from (4 *
	## rho_m + 5 * rho_w) + (rho_m + 24 * rho_w), a change of 0, and the
	## water for b's mercury raises it by 4 * (rho_m - rho_w).
	## Vertical (b is FLUID, so a's particles are not in flight). Swaps:
	## each of a's three on its own, one valuation each: 3, and 9 under
	## PLAIN. Exchanges: a to b three, b to a two: 5, and 8 under PLAIN.
	## The mercury down for a water eighth up: from (36 * rho_m + 21 *
	## rho_w) + (rho_m + 24 * rho_w) to (17 * rho_m + 40 * rho_w) + (4 *
	## rho_m + 21 * rho_w), -16 * (rho_m - rho_w) * m * m =
	## -56_294_995_342_131_200, an eighth of mercury a cell down for an
	## eighth of water; particle 0 for particle 3 stands among the swaps,
	## and the same exchange, m = 1, among the tries. Break: deduplicate
	## the upper particle of a vertical pair, deduplicate nothing or under
	## PLAIN too, deduplicate b's particles across the particles of a,
	## form the figure from the amount alone, or count a valuation only
	## when it is offered.
	var got: Array = [_valued(true), _valued(false)]
	var expected: Array = [
		[[NONE, -1, -1, 0, 0, 2], 9, [NONE, -1, 0, -1, 0, 0, 0, 4], 8, true],
		[[SWAP, 0, 3, 0, -56_294_995_342_131_200, 3], 9, [EXCHANGE, 0, 0, 1, 1, 0, -56_294_995_342_131_200, 5], 8, true],
	]
	var ok := got == expected
	var msg := "expected, horizontal and then vertical, [the best swap [kind, i, j, dcomp, dgrav, valued], the swaps valued under PLAIN, the best exchange [kind, i, dir, klass, m, dcomp, dgrav, valued], the tries valued under PLAIN, the same bests under PLAIN] %s; got %s" % [
		str(expected), str(got)]
	return H.result("swap_exchange_valuations", ok, msg)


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
	## move carries a particle's every word with it, and a share its part
	## of the energy and of each solute with the amount, the rest staying
	## with the giver (share_books_hold), so no run of the stage changes
	## the books; run compares them before and after when it is handed a
	## tally and counts a difference in books_bad (0 here after a run
	## that takes three moves and two shares, settle_open_grid_edges'
	## scene). No run can make them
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
	var held: Array = [LiqSettle.books(moved) == before, tally.books_bad, tally.taken[MOVE_AB] + tally.taken[MOVE_BA], tally.taken[SHARE]]
	var held_expected: Array = [true, 0, 3, 2]
	var lines: Array = [_lines("static func run(", "\\btally\\.books_bad \\+= 1"), _lines("static func run(", "\\bbooks\\(s\\) != before\\b")]
	var lines_expected: Array = [1, 1]
	var ok := books == books_expected and held == held_expected and lines == lines_expected
	var msg := "expected the books of three particles %s, [the books kept by a run that moves and shares, books_bad, the moves taken, the shares taken] %s and one line of run that raises books_bad and one that compares the books %s; got %s, %s, %s" % [
		str(books_expected), str(held_expected), str(lines_expected), str(books), str(held), str(lines)]
	return H.result("settle_books", ok, msg)


static func _test_asserting_lines() -> Dictionary:
	## The stage's asserts that no run of a right stage can trip, each
	## read where it stands (a failed assert cannot be caught; the manner
	## of the potential's and the pair's range rows). In LiqSettleWhole:
	## the live amount's range where the deduplication figure is formed
	## from it (R75, _figure, which every builder calls for every particle
	## it values); dcomp under 2^62 where the two compression changes are
	## summed (N2, _compression, the one place the builders form it); the
	## walk of an exchange's group stopped at the first count that reaches
	## the particle's amount, the sum before it short (N5's premise: a
	## group is under two particles); a try's net transfer at most a
	## particle (N2's premise); and group's count, the m particles the
	## try was valued on. In LiqSettle: apply asserts that a kind this
	## build offers stands (the moves to the exchange with change, since
	## the plan's Task 8), that a move's particle is in the cell its kind
	## crosses from,
	## that a swap's two are in a and in b, and that an
	## exchange's direction is one of the two and its single particle in
	## the cell it names (the premises the builders stated); gravity_open
	## that the pair has a class (S2's skip came first); run_phase that no
	## flag but REVERSED and PLAIN is set; pairs_of the phase's range. In
	## LiqSettleChoice.offer: the kind is a candidate's, 1 to 7. Break:
	## drop any of them.
	var got: Array = [
		_lines("static func _figure(", "\\bassert\\(amount > 0 and LiquidState\\.amount_in_range\\(amount\\)", WHOLE_SOURCE),
		_lines("static func _compression(", "\\bassert\\(LiqSettlePotential\\.fits_62\\(dcomp\\)", WHOLE_SOURCE),
		_lines("static func _exchanges_from(", "\\bassert\\(before < amount\\b", WHOLE_SOURCE),
		_lines("static func _try(", "\\bassert\\(LiqSettlePotential\\.net_fits\\(net\\)", WHOLE_SOURCE),
		_lines("static func group(", "\\bassert\\(found\\.size\\(\\) == m\\b", WHOLE_SOURCE),
		_lines("static func apply(", "\\bassert\\(kind >= LiqSettleChoice\\.MOVE_AB and kind <= LiqSettleChoice\\.CHANGE\\b"),
		_lines("static func apply(", "\\bassert\\(pair\\.side_of\\(best\\.i\\) == \\(0 if kind == LiqSettleChoice\\.MOVE_AB else 1\\)"),
		_lines("static func apply(", "\\bassert\\(pair\\.side_of\\(best\\.i\\) == 0 and pair\\.side_of\\(best\\.j\\) == 1\\b"),
		_lines("static func apply(", "\\bassert\\(\\(best\\.dir == 0 or best\\.dir == 1\\) and pair\\.side_of\\(best\\.i\\) == best\\.dir\\b"),
		_lines("static func gravity_open(", "\\bassert\\(not pair\\.rho\\.is_empty\\(\\)"),
		_lines("static func run_phase(", "\\bassert\\(\\(flags & ~\\(REVERSED \\| PLAIN\\)\\) == 0"),
		_lines("static func pairs_of(", "\\bassert\\(phase >= 0 and phase < PHASES\\b"),
		_lines("func offer(", "\\bassert\\(p_kind > NONE and p_kind < KINDS\\b", CHOICE_SOURCE),
	]
	var expected: Array = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
	var ok := got == expected
	var msg := "expected one asserting line each for [a live amount's range, dcomp's bound, the walk's stop, a try's net and the group's count in LiqSettleWhole, apply's kind, its move's side, its swap's sides and its exchange's direction and side, the guard's class, run_phase's flags, pairs_of's phase, offer's kind] %s; got %s" % [
		str(expected), str(got)]
	return H.result("settle_asserting_lines", ok, msg)
