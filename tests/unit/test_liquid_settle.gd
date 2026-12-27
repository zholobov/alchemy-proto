class_name TestLiquidSettle
extends RefCounted
## Unit tests for what the settle stage, stage 14b, keeps from before
## its flat law (settling design 2026-11-23, 6.1's S1 and 6.2's S2): the
## phases and their pairs (LiqSettle.pairs_of), the walk's order showing
## in no word on LiquidTestHelpers.every_kind_scene (S2, the gate H6 at
## unit scale), the stage's books (LiqSettle.books, the gate G3's
## measure), what the stage writes (S1: particle words only, the order
## words zero behind it) and the stage on a grid with no wall ring, the
## three last under the flat law since amendment 3's Task F6 (ruling
## R422).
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
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
const W_POS_X := LiquidConstants.W_POS_X
const W_POS_Y := LiquidConstants.W_POS_Y
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SOLUTE_AMT_A := LiquidConstants.W_SOLUTE_AMT_A
const W_SOLUTE_B := LiquidConstants.W_SOLUTE_B
const W_SOLUTE_AMT_B := LiquidConstants.W_SOLUTE_AMT_B
const AIR := LiquidConstants.TYPE_AIR
const FLUID := LiquidConstants.TYPE_FLUID
const POS_ONE := FixedMath.POS_ONE
## The stage's source, for the test that reads the lines of run that
## keep the books (a run cannot make them differ).
const SOURCE := "res://src/liquids/twin/stage_settle.gd"
## The state's arrays the stage may leave changed (S1): the particle
## buffer, the two arrays of the per-cell lists it rebuilds, and the
## changed flags a store of a motion word sets. The order words
## (settle_orders) are the stage's own work and are zero again behind
## every phase (decision 1), so they are not among them.
const WRITTEN: PackedStringArray = ["particles", "cell_start", "cell_particles", "changed"]


static func run_tests() -> Array:
	return [
		_test_phase_pairings(),
		_test_reversed_walk_every_kind(),
		_test_books(),
		_test_stage_writes_particles_only(),
		_test_open_grid_edges(),
	]


static func _open(w: int, h: int) -> LiquidState:
	## A w by h state over the fixture's table with no obstacle at all: a
	## grid with no wall ring (plan Review Focus).
	var pr := L.props()
	var s := LiquidState.new(w, h, pr.size())
	s.set_substance_table(pr)
	return s


static func _tally_row(t: LiqSettleTally) -> Array:
	## Every count of a tally, in the order LiqSettleTally declares them:
	## [passes_closed, waits, books_bad, then the flat law's steps,
	## steps_most, transfers, exchanges_wanted, exchanges_made, round4,
	## seats, fall_pairs, way_skips, then the boundary's lone_splits and
	## lone_flight, which the stage alone leaves 0]. (The first law's
	## counts by kind, pairs_capped, no_receiver and valuations_most left
	## with it: Task F6.)
	return [
		t.passes_closed, t.waits, t.books_bad, t.steps, t.steps_most, t.transfers, t.exchanges_wanted, t.exchanges_made, t.round4, t.seats,
		t.fall_pairs, t.way_skips, t.lone_splits, t.lone_flight,
	]


static func _fold(s: LiquidState) -> int:
	## The fold of the particle buffer the state hash makes (exact P7:
	## FNV-1a 64 over every word of every particle up to live).
	var h := FixedMath.FNV_OFFSET
	for at in range(s.live * LiquidConstants.PARTICLE_WORDS):
		h = FixedMath.fnv1a64(h, s.particles[at])
	return h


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


static func _test_reversed_walk_every_kind() -> Dictionary:
	## S2's law of order (design 6.2; exact S1; the gate H6 at unit
	## scale; plan Task 9; under the flat law of amendment 3, 5.2 S26):
	## the pairs of a phase share no cell, a pair's plan reads its own
	## two cells as the phase found them and writes order words of their
	## particles alone, and the apply is a particle's own, so a phase's
	## result does not depend on the order its pairs are taken in. The
	## every-kind scene (L.every_kind_scene: under the stage's first law
	## a scene that took every kind of candidate; under the flat law it
	## takes single transfers, exchanges and seated shares, counted
	## below), twelve substeps of the stage alone: under REVERSED, which
	## walks every phase's pairs in the opposite order, the particle
	## buffer hashes alike and is word for word the same, the sink
	## credits among its words (a holder's gain, its payment and the
	## reset are its pair's own), and so is every count of the tally
	## (_tally_row: the flat law's steps, transfers, exchanges and seats
	## among them; ruling R412: the order changes no state and no
	## count). The flag is not idle in pairs_of: the two walks of each of
	## the four phases differ on the scene. Nor are the counts: the
	## forward walk's steps, transfers, exchanges made and seats are each
	## above 0.
	## An equality with no pinned figure. Since amendment 3's Task F6 the
	## stage under it is the flat law, whose order test over threads is
	## phase_threads_in_any_order (test_liquid_settle_phase.gd); that the
	## scene moves under the flat law is held by
	## phase_run_is_the_four_phases there. What it gates (Task 9's review,
	## Minor 5; the settling plan's Task 22): a read or a write shared
	## between two pairs of one phase, by which the walk's order would
	## reach the state, as a pair whose plan reads or writes a particle of
	## a cell another pair of the phase holds, or working state of the
	## pace kept from one pair to the next. No such mutant was run against
	## it under either law. It does not gate a stage that walks forward
	## whatever the flag (both walks are then one and the test passes):
	## that is phase_pair_walk_by_flags's (test_liquid_settle_phase.gd).
	## Break: a phase's result that depends on the order of its pairs.
	var forward := _every_kind(0)
	var backward := _every_kind(LiqSettle.REVERSED)
	var scene := L.every_kind_scene()
	L.settle_fields(scene)
	var differ: Array = []
	for phase in range(LiqSettle.PHASES):
		differ.append(LiqSettle.pairs_of(scene, phase, false) != LiqSettle.pairs_of(scene, phase, true))
	var forward_buffer: PackedInt32Array = forward[1]
	var backward_buffer: PackedInt32Array = backward[1]
	var counts: Array = forward[2]
	var counted: bool = counts[3] > 0 and counts[5] > 0 and counts[7] > 0 and counts[9] > 0
	var got: Array = [forward[0] == backward[0], forward_buffer == backward_buffer, forward[2] == backward[2], differ, counted]
	var expected: Array = [true, true, true, [true, true, true, true], true]
	var ok := got == expected
	var msg := "expected [the hash equal under REVERSED, the particle words equal, every count of the tally equal, the two walks of each phase different, the forward tally's steps, transfers, exchanges made and seats each above 0] %s; got %s (hashes %d and %d, tallies %s and %s)" % [
		str(expected), str(got), forward[0], backward[0], str(forward[2]), str(backward[2])]
	return H.result("settle_reversed_walk_every_kind", ok, msg)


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


static func _lines(head: String, pattern: String) -> int:
	## The number of code lines of the function `head` of the stage's
	## source that match the pattern, read with the static guards'
	## scanner (comments and messages left out).
	var text := FileAccess.get_file_as_string(SOURCE)
	return TestStaticGuards.findings(L.body_of(text, head), PackedStringArray([pattern]), head).size()


static func _eighths(n: int) -> Array[int]:
	## n amounts of an eighth of a cell.
	var amounts: Array[int] = []
	for _k in range(n):
		amounts.append(EIGHTH)
	return amounts


static func _edge_scene() -> LiquidState:
	## A 3x3 state with no obstacle at all (cells 0 to 8, row by row),
	## water in the last row and the last column: three eighths in cell 6
	## (indices 0 to 2), four in cell 8 (3 to 6), one in cell 5 (7) and
	## one in cell 2 (8), each at rest in its cell's slots in order
	## (LiquidTestHelpers.lay: slot k at (16_384 or 49_152, 8192 + 16_384
	## * (k / 2)) from the cell's corner); the fields formed, the flags
	## cleared.
	var s := _open(3, 3)
	L.lay(s, 6, H.WATER, LIQUID, _eighths(3))
	L.lay(s, 8, H.WATER, LIQUID, _eighths(4))
	L.lay(s, 5, H.WATER, LIQUID, _eighths(1))
	L.lay(s, 2, H.WATER, LIQUID, _eighths(1))
	L.settle_fields(s)
	s.changed.fill(0)
	return s


static func _test_books() -> Dictionary:
	## The stage's books (the gate G3's measure; ruling R422): books(s)
	## is, for each substance id of the table, its amount over every
	## particle, its energy, and the amount of it held as a solute in
	## either solute slot: three runs of sub_cap = 9 entries, [amount by
	## substance, energy by substance, solute amount by solute id]. Three
	## particles: a water one of 100 q with energy 7, holding 5 q of
	## mercury (id 8) in slot a and 3 q of sand (id 2) in slot b; a water
	## one of 50 q with energy 2; a mercury one of 30 q with energy 11,
	## holding 9 q of water (id 4) in slot a. Amounts: water 150 at [4],
	## mercury 30 at [8]. Energies: water 9 at [9 + 4], mercury 11 at [9
	## + 8]. Solutes: sand 3 at [18 + 2], water 9 at [18 + 4], mercury 5
	## at [18 + 8]. Under the flat law a particle that crosses carries
	## its every word with it and a share its part of the energy and of
	## each solute with the amount, the rest staying with the giver (S14,
	## S26), so no run of the stage changes the books; run compares them
	## before and after when it is handed a tally and counts a difference
	## in books_bad: 0 after a run of the every-kind scene, which passes
	## amounts (the tally counts transfers and exchanges made) and keeps
	## the books it had. No run can make them differ, so that line is
	## read where it stands: one line of run raises books_bad, under one
	## comparison of books(s) with the books before. Break: leave the
	## energy or a solute slot out of the books, index a solute by the
	## particle's substance, or count books_bad without comparing.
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
	var moved := L.every_kind_scene()
	L.settle_fields(moved)
	var before := LiqSettle.books(moved)
	var buffer := moved.particles.duplicate()
	var tally := LiqSettleTally.new()
	LiqSettle.run(moved, 0, tally)
	var held: Array = [LiqSettle.books(moved) == before, tally.books_bad, tally.transfers > 0, tally.exchanges_made > 0,
		moved.particles != buffer]
	var held_expected: Array = [true, 0, true, true, true]
	var lines: Array = [_lines("static func run(", "\\btally\\.books_bad \\+= 1"), _lines("static func run(", "\\bbooks\\(s\\) != before\\b")]
	var lines_expected: Array = [1, 1]
	var ok := books == books_expected and held == held_expected and lines == lines_expected
	var msg := ("expected the books of three particles %s, [the books kept by a run of the every-kind scene, books_bad, "
		+ "transfers made, exchanges made, the particle buffer changed] %s and one line of run that raises books_bad and "
		+ "one that compares the books %s; got %s, %s (%d transfers, %d exchanges), %s") % [
			str(books_expected), str(held_expected), str(lines_expected), str(books), str(held), tally.transfers,
			tally.exchanges_made, str(lines)]
	return H.result("settle_books", ok, msg)


static func _test_stage_writes_particles_only() -> Dictionary:
	## S1 (design 6.1) under the flat law (ruling R422): the stage writes
	## particle words only, with the per-cell lists it rebuilds before
	## each phase and the changed flags a store sets; its order words
	## (settle_orders), written by the plans and carried out by the
	## apply, are cleared slot by slot behind each phase (decision 1), so
	## they are all zero after a run. The every-kind scene with its
	## fields formed, every PackedInt32Array of the state copied, and one
	## run of the stage: every array but the particle buffer, the lists'
	## two arrays and the changed flags is word for word what
	## settle_fields left (type, fill_all, dominant, p, the cell sums
	## cell_amount_all and cell_sub_amount, the obstacle mask and
	## settle_orders among the arrays compared), the order words read
	## all zero, and the live count is as it was. The run is not empty:
	## it makes transfers and exchanges, so the particle buffer differs
	## and the flag of a changed motion word is set (exact P5 stands
	## through set_particle). The order words are not idle either: after
	## the plans of phase 0 alone, before its apply, some are set. A
	## tally feeds nothing: the same scene run with none leaves the same
	## particle words. Break: refresh fill_all or the type after a
	## transfer, clear p, leave a slot's order uncleared behind the apply
	## (the last phase's orders stand), or write the flag by hand
	## without a store.
	var s := L.every_kind_scene()
	L.settle_fields(s)
	s.changed.fill(0)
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
	for member: String in ["type", "fill_all", "dominant", "p", "cell_amount_all", "cell_sub_amount", "obstacle", "particles", "cell_start",
			"settle_orders"]:
		compared = compared and before.has(member)
	var orders_set := 0
	for value in s.settle_orders:
		if value != 0:
			orders_set += 1
	var planned := L.every_kind_scene()
	L.settle_fields(planned)
	var pairs := LiqSettle.pairs_of(planned, 0, false)
	for at in range(0, pairs.size(), 2):
		LiqSettlePlan.new(planned, pairs[at], pairs[at + 1], true).run()
	var planned_set := 0
	for value in planned.settle_orders:
		if value != 0:
			planned_set += 1
	var bare := L.every_kind_scene()
	L.settle_fields(bare)
	LiqSettle.run(bare)
	var got: Array = [
		Array(unwritten), compared, differ.has("particles"), s.live == live, s.changed[s.flag], tally.transfers > 0, tally.exchanges_made > 0,
		tally.books_bad, bare.particles == s.particles, orders_set, s.settle_orders.size() == LiquidConstants.SETTLE_ORDER_WORDS * s.capacity,
		planned_set > 0,
	]
	var expected: Array = [[], true, true, true, 1, true, true, 0, true, 0, true, true]
	var ok := got == expected
	var msg := ("expected [the arrays changed outside the particle buffer, the lists and the flags, the named fields among "
		+ "the %d arrays compared, the particle buffer changed, the live count kept, the changed flag, transfers made, "
		+ "exchanges made, books_bad, the run without a tally equal, the order words that are not 0 after the run, the "
		+ "order words six a slot of the capacity, order words set by phase 0's plans] %s; got %s (changed: %s; %d order "
		+ "words set by phase 0's plans)") % [before.size(), str(expected), str(got), str(differ), planned_set]
	return H.result("settle_stage_writes_particles_only", ok, msg)


static func _test_open_grid_edges() -> Dictionary:
	## The stage on a grid with no wall ring (the sandbox's world has
	## open sky in row 0; ruling R422), the flat law by hand. The 3x3
	## scene of _edge_scene: cell 8 holds four eighths, FLUID_FILL_Q, and
	## is FLUID, every other cell is AIR. A bottom-row particle is
	## carried by the grid's end (the cell below is off the grid:
	## carried_below, so not in flight) and takes part. Every pair is
	## quiet (all at rest) with its guard open (water in eighths), so a
	## single transfer reads gravity: one class, t = S13's optimum, (the
	## sum in a less the sum in b) / 2 in a horizontal pair, held in the
	## compression interval, which no cell here is near. The four
	## phases, the lists rebuilt before each, the fields those of the
	## substep's start:
	##   phase 0 runs (6,7) alone ((0,1) and (3,4) hold no particle; x
	##     stops at width - 2, so no pair (2,3) wraps a row). Three
	##     eighths beside none: t = 393_216 / 2 = 196_608. The delivery
	##     (S28): particle 0, an eighth, is within it and crosses whole;
	##     particle 1 would pass it (262_144): the stopper, with a rest
	##     of 65_536. Cell 7 holds no receiver, so it is a crossing with
	##     change: the stopper crosses and gives its amount less the
	##     share to the smallest other particle of its cell that does
	##     not cross, particle 2. The share, 65_536, is paced by water
	##     (S12: 65_536 * 157_286 / 314_572 = 32_768), which is no
	##     sliver's amount, and the taker would hold 131_072 + 131_072 -
	##     32_768 = 229_376, within the ceiling. So particle 1 arrives
	##     with 32_768 and particle 2 holds 229_376; particles 0 and 1
	##     stand at their mirrors across x = 65_536, 131_071 - 16_384 =
	##     114_687 and 131_071 - 49_152 = 81_919;
	##   phase 1 runs (1,2), (4,5) and (7,8). In (1,2) the eighth of cell
	##     2 is in flight (its cell AIR, cell 5 with room and not FLUID):
	##     it takes no part and nothing is delivered. In (4,5) the eighth
	##     of cell 5 takes part (cell 8 below it is FLUID); t = -65_536,
	##     b to a; the eighth would pass it, cell 4 holds no receiver
	##     and cell 5 no second particle for a change: nothing. In (7,8),
	##     163_840 q beside four eighths: t = (163_840 - 524_288) / 2 =
	##     -180_224, b to a. Particle 3, the first of cell 8, crosses
	##     whole to 262_143 - 147_456 = 114_687; particle 4 would pass
	##     the rest: the giver, 49_152 left. The receiver is the smallest
	##     of cell 7's two, particle 1 (32_768): the share, 49_152,
	##     paced, is 24_576. Particle 1 holds 57_344 and particle 4
	##     106_496: 319_488 beside 368_640;
	##   phase 2 runs (2,5) alone: t = (2 * FRAC_ONE + 2 * 131_072 - 2 *
	##     131_072) / 4 = 524_288, a to b, down, and the upper cell's one
	##     particle flies: nothing;
	##   phase 3 runs (3,6), (4,7) and (5,8). In (3,6) and (4,7) the
	##     upper cell is empty and the optimum is down ((2 * FRAC_ONE -
	##     2 * 229_376) / 4 = 409_600 and (2 * FRAC_ONE - 2 * 319_488) /
	##     4 = 364_544): nothing rises. In (5,8) t = (2 * FRAC_ONE + 2 *
	##     131_072 - 2 * 368_640) / 4 = 405_504; the eighth of cell 5 is
	##     within it and crosses whole, down, to its mirror across y =
	##     131_072, 262_143 - 73_728 = 188_415; no giver is left for the
	##     rest.
	## So the pairs that run are [6,7], [1,2, 4,5, 7,8], [2,5] and [3,6,
	## 4,7, 5,8]; the particles end in the cells [7, 7, 6, 7, 8, 8, 8,
	## 8, 2] holding [131_072, 57_344, 229_376, 131_072, 106_496,
	## 131_072, 131_072, 131_072, 131_072], nine eighths in all as laid;
	## three single transfers pass an amount and one share is seated (the
	## change stays in its cell, unseated); the books hold; the flying
	## particle keeps every word; and no index leaves the grid: every
	## position is within the 3 * 65_536 quanta of each axis. The phases
	## run one by one and LiqSettle.run on a second copy leave the same
	## words. Break: read the cell below a bottom-row particle, run x to
	## width - 1 (the pair (2,3) wraps a row: phase 0 runs [2,3, 6,7]),
	## run y to height - 1, or mirror across a's own face.
	var s := _edge_scene()
	var start: Array = [s.type[8], s.type[6], LiqBuoyancy.carried_below(s, 0), LiqSettlePair.in_flight(s, 0), LiqSettlePair.in_flight(s, 7),
		LiqSettlePair.in_flight(s, 8)]
	var start_expected: Array = [FLUID, AIR, true, false, false, true]
	var words := LiquidConstants.PARTICLE_WORDS
	var flying_before := s.particles.slice(8 * words, 9 * words)
	var tally := LiqSettleTally.new()
	var pairs: Array = []
	for phase in range(LiqSettle.PHASES):
		LiqCellLists.run(s)
		pairs.append(Array(LiqSettle.pairs_of(s, phase, false)))
		LiqSettle.run_phase(s, phase, 0, tally)
	var pairs_expected: Array = [[6, 7], [1, 2, 4, 5, 7, 8], [2, 5], [3, 6, 4, 7, 5, 8]]
	var outside := 0
	var cells: Array = []
	var amounts: Array = []
	var total := 0
	for i in range(s.live):
		cells.append(s.cell_of_particle(i))
		amounts.append(s.particle(i, W_AMOUNT))
		total += s.particle(i, W_AMOUNT)
		for word: int in [W_POS_X, W_POS_Y]:
			if s.particle(i, word) < 0 or s.particle(i, word) >= 3 * POS_ONE:
				outside += 1
	var whole := _edge_scene()
	var whole_tally := LiqSettleTally.new()
	LiqSettle.run(whole, 0, whole_tally)
	var places: Array = []
	for i: int in [0, 1, 3, 7]:
		places.append([s.particle(i, W_POS_X), s.particle(i, W_POS_Y)])
	var got: Array = [
		cells, amounts, total, places, tally.transfers, tally.seats, tally.exchanges_made,
		s.particles.slice(8 * words, 9 * words) == flying_before, outside, whole.particles == s.particles, whole_tally.books_bad,
		whole_tally.transfers,
	]
	var expected: Array = [
		[7, 7, 6, 7, 8, 8, 8, 8, 2], [EIGHTH, 57_344, 229_376, EIGHTH, 106_496, EIGHTH, EIGHTH, EIGHTH, EIGHTH], 9 * EIGHTH,
		[[114_687, 139_264], [81_919, 139_264], [114_687, 139_264], [147_456, 188_415]], 3, 1, 0, true, 0, true, 0, 3,
	]
	var ok := start == start_expected and pairs == pairs_expected and got == expected
	var msg := ("expected [type of cell 8, of cell 6, carried_below and in_flight of the bottom-row particle 0, in_flight of "
		+ "particles 7 and 8] %s, the pairs run in phases 0 to 3 %s and [the cells, the amounts, their sum, the places of "
		+ "particles 0, 1, 3 and 7, transfers, seats, exchanges made, the flying particle's words kept, positions outside "
		+ "the grid, LiqSettle.run on a copy equal, its books_bad, its transfers] %s; got %s, %s, %s") % [
			str(start_expected), str(pairs_expected), str(expected), str(start), str(pairs), str(got)]
	return H.result("settle_open_grid_edges", ok, msg)
