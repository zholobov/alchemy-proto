class_name TestLiquidSizeRule
extends RefCounted
## Unit tests for the size rule at the tick boundary (settling design
## 2026-11-23, 6.11, the author's law under the controller's call C4;
## plan Tasks 10 and 14; ruling R188): LiqMergeSplit.run, the
## boundary's walk, which takes the rule. Task 10 built it as a second
## entry beside the walk before it; the fold of Task 14 (Step 6, the
## amendment's Task A1) left one walk, this one. Per cell, in the
## walk's order:
##   - the mend, whatever the cell's count: while the cell holds a
##     sliver (a live particle under SIZE_MIN_Q = 16_384, a 64th of a
##     cell) that has a partner, the lowest-index such sliver joins its
##     lowest-index partner into the lower index of the two, by the
##     merge's law of joining; a partner is another live particle of its
##     key in the cell whose amount with the sliver's is at most
##     SIZE_MAX_Q = 262_144, a quarter of a cell;
##   - the merge in force, unchanged (above MERGE_ABOVE = 16, pairs
##     within SPAWN_AMOUNT_Q = 131_072);
##   - the split pass, each particle of the list once in list order: a
##     particle splits by the split's law in force when its amount is
##     above SIZE_MAX_Q, whatever the cell's count, or above
##     SPAWN_AMOUNT_Q in a cell under SPLIT_BELOW = 4 (the clause in
##     force); at most SPLIT_BELOW - 1 = 3 splits a cell a boundary;
##     and, by S33 (settling amendment 3 of 2026-12-26, 5.9; its plan's
##     Task F6), a particle neither of those clauses divides splits
##     when it is liquid, alone of its key in its cell, of two slivers
##     or more (2 * SIZE_MIN_Q = 32_768), in a cell that with the
##     divisions made holds fewer than MERGE_ABOVE, and not in flight
##     (S4's test on stage 3's fields as they stand), inside the same
##     cap and free-slot test (the size_rule_lone_ tests, below).
## The rule moves nothing between cells, and a mend or a division wakes
## the solver as a merge or a split does (R29: run returns it).
## Every expected quantum is derived by hand in its test's comment
## (exact T1) but a split's axis, which FixedMath.hash32 fixes (P2) and
## the test derives through the same hash. The states are a few cells of
## a walled LiquidState (LiquidTestHelpers.state) laid by hand, the
## lists built by LiqCellLists and the stage run by hand; the states of
## the merge's and the split's tests are their suites' own builders
## (TestLiquidBoundary, TestLiquidPool). The credit's mean and copy are
## TestLiquidBoundary's (credit_merge_and_mend_mean and its neighbours).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const FRAC_ONE := FixedMath.FRAC_ONE
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const SIZE_MAX := LiquidConstants.SIZE_MAX_Q
const SIZE_MIN := LiquidConstants.SIZE_MIN_Q
const OFFSET := LiquidConstants.SPLIT_OFFSET_Q
const SALT := LiqMergeSplit.SPLIT_AXIS_SALT
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const AIR := LiquidConstants.TYPE_AIR
const FLUID := LiquidConstants.TYPE_FLUID
const WORDS := LiquidConstants.PARTICLE_WORDS
const W_POS_X := LiquidConstants.W_POS_X
const W_POS_Y := LiquidConstants.W_POS_Y
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_SUBSTANCE := LiquidConstants.W_SUBSTANCE
const W_KIND := LiquidConstants.W_KIND
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SOLUTE_AMT_A := LiquidConstants.W_SOLUTE_AMT_A
const W_SOLUTE_B := LiquidConstants.W_SOLUTE_B
const W_SOLUTE_AMT_B := LiquidConstants.W_SOLUTE_AMT_B
const W_CARRY_X := LiquidConstants.W_CARRY_X
const W_CARRY_Y := LiquidConstants.W_CARRY_Y
const W_SINK_CREDIT := LiquidConstants.W_SINK_CREDIT
## The largest sliver, a quantum under SIZE_MIN_Q, and seven of it: the
## two sum to 131_064 = 8 * 16_383, so their weighted mean is (7 * p + q)
## / 8 exactly.
const SLIVER := 16_383
const SEVEN := 114_681


static func run_tests() -> Array:
	return [
		_test_mend_partner_and_ceiling(),
		_test_join_sums_solutes(),
		_test_division_edge(),
		_test_cap_of_three(),
		_test_whole_cell_in_two_boundaries(),
		_test_mend_merge_split_in_one_cell(),
		_test_clause_in_force_counts_after_the_mend(),
		_test_moves_nothing_between_cells(),
		_test_walk_in_force_within(),
		_test_walk_in_force_departs(),
		_test_returns_reshaped(),
		_test_lone_divides(),
		_test_lone_refused_under_two_slivers(),
		_test_lone_refused_with_a_second_of_its_key(),
		_test_lone_refused_for_gas_and_sediment(),
		_test_lone_refused_in_flight(),
		_test_lone_refused_at_merge_above(),
		_test_lone_inside_the_cap_of_three(),
		_test_lone_refused_without_a_free_slot(),
		_test_lone_halves_not_joined_at_the_same_boundary(),
		_test_lone_counts(),
	]


static func _at(s: LiquidState, cell_x: int, cell_y: int, sub: int, amount: int, energy: int) -> int:
	## A liquid particle at rest at the centre of cell (cell_x, cell_y).
	return L.add(s, cell_x * POS_ONE + HALF, cell_y * POS_ONE + HALF, 0, 0, sub, LIQUID, amount, energy)


static func _patched(buffer: PackedInt32Array, rows: Array) -> PackedInt32Array:
	## A copy of the particle buffer with the rows [particle, word, value]
	## stored.
	var out := buffer.duplicate()
	for row: Array in rows:
		var i: int = row[0]
		var word: int = row[1]
		var value: int = row[2]
		out[i * WORDS + word] = value
	return out


static func _dead(first: int, last: int) -> Array:
	## The rows of _patched that make the particles first to last dead:
	## amount 0 and energy 0.
	var rows: Array = []
	for i in range(first, last + 1):
		rows.append([i, W_AMOUNT, 0])
		rows.append([i, W_ENERGY, 0])
	return rows


static func _amounts(s: LiquidState) -> Array[int]:
	## Every particle's amount in index order.
	var a: Array[int] = []
	for i in range(s.live):
		a.append(s.particle(i, W_AMOUNT))
	return a


static func _energies(s: LiquidState) -> Array[int]:
	## Every particle's energy in index order.
	var a: Array[int] = []
	for i in range(s.live):
		a.append(s.particle(i, W_ENERGY))
	return a


static func _cells(s: LiquidState) -> Array[int]:
	## Every particle's cell by its position, in index order (a dead
	## particle's too: its position words stay until compaction).
	var a: Array[int] = []
	for i in range(s.live):
		a.append(s.cell_of_particle(i))
	return a


static func _live_in(s: LiquidState, cell: int) -> int:
	## The number of live particles in a cell by the particles' positions.
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) > 0 and s.cell_of_particle(i) == cell:
			n += 1
	return n


static func _words_of(s: LiquidState, i: int) -> PackedInt32Array:
	## Particle i's sixteen words; empty when the buffer holds no such
	## particle.
	if i >= s.live:
		return PackedInt32Array()
	return s.particles.slice(i * WORDS, (i + 1) * WORDS)


static func _next_boundary(s: LiquidState) -> void:
	## What stands between two walks: the compaction that follows a walk
	## (LiquidTwinSolver.apply) and the next boundary's lists.
	LiqCompact.run(s)
	LiqCellLists.run(s)


static func laid_mend() -> LiquidState:
	## The scene of size_mend_partner_and_ceiling, the lists built: a 6x4
	## state with 48 particles in eight cells, as that test's comment
	## places them (the last laid, index 47, is F's second water).
	var s := L.state(6, 4)
	L.add(s, POS_ONE + 1000, POS_ONE + 2000, 8, -8, H.WATER, LIQUID, SEVEN, 40)
	L.add(s, POS_ONE + 9003, POS_ONE + 50_000, -70, 90, H.WATER, LIQUID, SLIVER, 3)
	_at(s, 2, 1, H.WATER, SLIVER, 3)
	_at(s, 2, 1, H.MERCURY, 60_000, 1)
	var iron := _at(s, 2, 1, H.WATER, 60_000, 1)
	s.set_particle(iron, W_SOLUTE_A, H.IRON)
	s.set_particle(iron, W_SOLUTE_AMT_A, 5)
	_at(s, 2, 1, H.WATER, SEVEN, 40)
	_at(s, 2, 1, H.WATER, 20_000, 9)
	_at(s, 3, 1, H.WATER, 200_000, 100)
	_at(s, 3, 1, H.WATER, 70_000, 1)
	_at(s, 3, 1, H.WATER, SLIVER, 3)
	for _k in range(17):
		_at(s, 3, 1, H.WATER, 70_000, 1)
	_at(s, 4, 1, H.WATER, 100_000, 1)
	_at(s, 4, 1, H.WATER, SIZE_MIN, 1)
	_at(s, 1, 2, H.WATER, SIZE_MAX - SLIVER + 1, 7)
	_at(s, 1, 2, H.WATER, SLIVER, 2)
	for _k in range(2):
		_at(s, 1, 2, H.MERCURY, 30_000, 1)
	_at(s, 2, 2, H.WATER, SIZE_MAX - SLIVER, 7)
	_at(s, 2, 2, H.WATER, SLIVER, 2)
	for _k in range(3):
		_at(s, 2, 2, H.MERCURY, 30_000, 1)
	_at(s, 3, 2, H.WATER, SLIVER, 1)
	_at(s, 3, 2, H.MERCURY, 30_000, 1)
	var other := _at(s, 3, 2, H.WATER, 30_000, 1)
	s.set_particle(other, W_SOLUTE_A, H.IRON)
	s.set_particle(other, W_SOLUTE_AMT_A, 5)
	_at(s, 4, 2, H.WATER, 240_000, 5)
	_at(s, 4, 2, H.WATER, 10_000, 1)
	_at(s, 4, 2, H.WATER, 12_000, 2)
	_at(s, 4, 2, H.WATER, 5000, 4)
	for _k in range(2):
		_at(s, 4, 2, H.MERCURY, 30_000, 1)
	_at(s, 2, 2, H.WATER, 20_000, 1)
	LiqCellLists.run(s)
	return s


static func _test_mend_partner_and_ceiling() -> Dictionary:
	## The mend of design 6.11: a sliver, a live particle under SIZE_MIN_Q
	## = 16_384, joins its lowest-index partner into the lower index of
	## the two, whatever the cell's count; a partner is another live
	## particle of its key (substance, kind, both solute ids) in the cell
	## whose amount with the sliver's is at most SIZE_MAX_Q = 262_144. The
	## join is the merge's: amounts and energies summed, position and
	## velocity the amount-weighted means by orientation, the higher index
	## dead at amount 0 and energy 0. A 6x4 state, eight cells, one walk
	## (run seed 1, tick 0); a sliver here is 16_383, the largest, and
	## 114_681 is seven of it, so the two sum to 131_064 = 8 * 16_383,
	## within the spawn amount (no clause splits it), and a weighted mean
	## is (7 * p + q) / 8 exactly.
	##   A = (1, 1) = 7, two particles, the sliver the higher index:
	##     index 0, water 114_681 at (POS_ONE + 1000, POS_ONE + 2000) with
	##     velocity (8, -8) at energy 40; index 1, water 16_383 at
	##     (POS_ONE + 9003, POS_ONE + 50_000) with (-70, 90) at energy 3.
	##     The sliver joins index 0, the lower index: 131_064 at energy
	##     43, at POS_ONE + (7 * 1000 + 9003) / 8 = 16_003 / 8 = 2000
	##     (2000.375 floors) and POS_ONE + (7 * 2000 + 50_000) / 8 = 8000,
	##     with velocity ((7 * 8 - 70) / 8, (7 * -8 + 90) / 8) = (-14 / 8,
	##     34 / 8) = (-1, 4) by orientation (a floor gives -2). Index 1
	##     is dead.
	##   B = (2, 1) = 8, five particles, the sliver the lower index:
	##     index 2, water 16_383 at energy 3; 3, mercury 60_000; 4, water
	##     60_000 carrying the solute IRON; 5, water 114_681 at energy 40;
	##     6, water 20_000. Mercury and the water with a solute are other
	##     keys, so the lowest-index partner is index 5 (6 is one too, and
	##     later): it joins into index 2, the lower index: 131_064 at
	##     energy 43; index 5 is dead; 3, 4 and 6 keep every word.
	##   C = (3, 1) = 9, twenty particles: index 7, water 200_000 at
	##     energy 100; 8, water 70_000; 9, water 16_383 at energy 3; 10 to
	##     26, seventeen waters of 70_000. The sliver's lowest-index
	##     partner is index 7 (216_383, within 262_144): 7 holds 216_383
	##     at energy 103 and 9 is dead. Nineteen are left, above
	##     MERGE_ABOVE, and the merge in force finds no pair within the
	##     spawn amount (70_000 + 70_000 = 140_000).
	##   D = (4, 1) = 10: water 100_000 and water 16_384. 16_384 is no
	##     sliver: nothing.
	##   E = (1, 2) = 13: water 245_762, water 16_383 and two mercuries of
	##     30_000 (four in the cell, so the clause in force splits
	##     nothing). 245_762 + 16_383 = 262_145, a quantum past
	##     SIZE_MAX_Q: no partner, nothing.
	##   F = (2, 2) = 14: water 245_761 at energy 7 (index 33), water
	##     16_383 at energy 2 (34), three mercuries and, laid last of
	##     all, a water of 20_000 (index 47). The sliver's lowest-index
	##     partner is 33 and the sum is exactly 262_144: 33 holds 262_144
	##     at energy 9, 34 is dead; five are left and 262_144 is not
	##     above SIZE_MAX_Q, so nothing splits.
	##   G = (3, 2) = 15: water 16_383, mercury 30_000 and water 30_000
	##     carrying IRON: the sliver is alone of its key and stays.
	##   H = (4, 2) = 16, three slivers of one key: index 41, water
	##     240_000 at energy 5; 42, water 10_000 at energy 1; 43, water
	##     12_000 at energy 2; 44, water 5000 at energy 4; and two
	##     mercuries. The slivers join in index order, each to its
	##     lowest-index partner, index 41: 250_000, then 262_000 at
	##     energy 8; the third finds 41 too large (267_000) and no other
	##     live particle of its key, so it stays: the one sliver a key
	##     may keep in a cell, every other particle of the key being
	##     within its amount of the size. Four are left: nothing splits.
	## The lone clause (amendment 3, S33: a liquid particle of two
	## slivers or more, alone of its key in its cell and not in flight,
	## is halved) divides nothing here, and the scene is laid so (until
	## amendment 3 F held no second water and G's two were 100_000: S33
	## would halve F's 262_144 and both of G's): on the floor row every
	## particle of 32_768 or more has a second of its key in its cell (E
	## and H as laid; F's water of 20_000, which is why it is there; G's
	## two are under 32_768), and the cells of row 1 stand over cells
	## that read empty (the fields are not built: fill 0 below), so A's
	## 131_064 and B's mercury and water with IRON, each alone of its
	## key, are in flight and S33 refuses them (S4;
	## size_rule_lone_refused_in_flight).
	## Every particle but 0 and 1 stands at its cell's centre at rest, so
	## its means are that place and 0. run returns true and sets the
	## changed flag; live stays 48 (compaction is the apply's next stage).
	## The whole buffer is as derived, word for word. Break: gate the mend
	## by the cell's count (A, B, F and H stay; C joins 8 and 9), hold a
	## partner's sum to the spawn amount (C, F and H stay), test the sum
	## strictly (F stays) or let it pass the size (E joins: 262_145), call
	## 16_384 a sliver (D joins), join across keys (B's sliver takes the
	## mercury; G joins), take the last or the smallest partner (B's
	## sliver takes 6; F's takes 47), join into the sliver's index (A's
	## index 1 holds the sum), mend one sliver a cell (H's 43 stays),
	## take the slivers from the last (H's 41 holds 257_000 and 42
	## stays), or floor the velocity's mean (-2).
	var s := laid_mend()
	var before := s.particles.duplicate()
	s.changed[s.flag] = 0
	var mended := LiqMergeSplit.run(s, 0, 1)
	var rows: Array = [
		[0, W_POS_X, POS_ONE + 2000], [0, W_POS_Y, POS_ONE + 8000], [0, W_VEL_X, -1], [0, W_VEL_Y, 4],
		[0, W_AMOUNT, 131_064], [0, W_ENERGY, 43],
		[2, W_AMOUNT, 131_064], [2, W_ENERGY, 43],
		[7, W_AMOUNT, 216_383], [7, W_ENERGY, 103],
		[33, W_AMOUNT, SIZE_MAX], [33, W_ENERGY, 9],
		[41, W_AMOUNT, 262_000], [41, W_ENERGY, 8],
	]
	for i: int in [1, 5, 9, 34, 42, 43]:
		rows.append_array(_dead(i, i))
	var expected := _patched(before, rows)
	var facts: Array[int] = [s.live, s.changed[s.flag], SIZE_MIN - SLIVER, SEVEN - 7 * SLIVER, SEVEN + SLIVER]
	var ok := mended and s.particles == expected and facts == [48, 1, 1, 0, 131_064]
	var msg := ("expected run to return true and leave the buffer as derived (the amounts %s), with [live, the flag, "
		+ "SIZE_MIN_Q less the sliver, 114_681 less seven slivers, the two together] = [48, 1, 1, 0, 131064]; got returned "
		+ "%s, as derived %s (the amounts %s), %s") % [
			str(_amounts_of(expected)), str(mended), str(s.particles == expected), str(_amounts(s)), str(facts)]
	return H.result("size_mend_partner_and_ceiling", ok, msg)


static func _test_join_sums_solutes() -> Dictionary:
	## A join sums the solute amounts, in a mend and in a merge (settling
	## design 6.11: the mend joins "by the merge's law of joining"; design
	## 5's merge: "the amounts, energies and solute amounts summed"; the
	## settling plan's Task 22, its handed item 8: no test held the solute
	## half of the sum, the keys of the other joins' tests carrying no
	## solute or only on a particle that does not join). A 6x4 state, one
	## walk at tick 0 with run seed 1; every particle water of one key,
	## the solute IRON (id 6) in slot a and ASH (id 3) in slot b, at rest
	## at its cell's centre, so a join's means are that place and 0.
	##   A = (1, 1) = 7, the mend: index 0 of 100_000 at energy 10 with
	##     IRON 30 and ASH 7; index 1, a sliver of 10_000 at energy 2 with
	##     IRON 4 and ASH 1. 110_000 is within SIZE_MAX_Q = 262_144, so
	##     the sliver joins index 0, the lower: 110_000 at energy 12, IRON
	##     30 + 4 = 34, ASH 7 + 1 = 8; index 1 dead at amount 0 and energy
	##     0, its solute amounts 0. One live: the cell is under SPLIT_BELOW
	##     and 110_000 is not above SPAWN_AMOUNT_Q = 131_072, so the clause
	##     in force leaves it; S33 refuses it for its flight test alone
	##     (the fields are not built, so the cell below reads AIR and
	##     empty: size_mend_partner_and_ceiling's reading).
	##   B = (2, 1) = 8, the merge in force: seventeen of 65_536 (indices 2
	##     to 18), no sliver, above MERGE_ABOVE = 16: the lowest-index pair
	##     within the spawn amount is 2 and 3, 131_072 exactly. Index 2 at
	##     energy 5 with IRON 100 and ASH 20, index 3 at energy 6 with IRON
	##     50 and ASH 3, the fifteen others at energy 1 with IRON 1 and ASH
	##     1. Index 2 holds 131_072 at energy 11, IRON 150 and ASH 23; index
	##     3 is dead, its solute amounts 0. Sixteen are left: no more
	##     merges, and none splits (131_072 is not above the spawn amount,
	##     and none is alone of its key).
	## The live particles' solute totals stand: A's IRON 34 and ASH 8, B's
	## IRON 150 + 15 = 165 and ASH 23 + 15 = 38. run returns true; live
	## stays 19 (compaction is the apply's next stage, and drops the dead
	## with whatever words they hold). Break: sum only the amount and the
	## energy at a join (index 0 keeps IRON 30 and ASH 7 and index 2 IRON
	## 100 and ASH 20, the dead 1 and 3 holding the rest, which compaction
	## drops: the live totals read 30 and 7, 115 and 35), or leave the
	## dead particle's solute amounts beside the sum (1 and 3 read 4 and
	## 1, 50 and 3).
	var s := L.state(6, 4)
	var laid: Array = [[1, 100_000, 10, 30, 7], [1, 10_000, 2, 4, 1], [2, 65_536, 5, 100, 20], [2, 65_536, 6, 50, 3]]
	for _k in range(15):
		laid.append([2, 65_536, 1, 1, 1])
	for row: Array in laid:
		var cell_x: int = row[0]
		var amount: int = row[1]
		var energy: int = row[2]
		var iron: int = row[3]
		var ash: int = row[4]
		var i := _at(s, cell_x, 1, H.WATER, amount, energy)
		s.set_particle(i, W_SOLUTE_A, H.IRON)
		s.set_particle(i, W_SOLUTE_AMT_A, iron)
		s.set_particle(i, W_SOLUTE_B, H.ASH)
		s.set_particle(i, W_SOLUTE_AMT_B, ash)
	LiqCellLists.run(s)
	var joined := LiqMergeSplit.run(s, 0, 1)
	var got: Array[int] = []
	for i: int in [0, 1, 2, 3]:
		got.append_array([s.particle(i, W_AMOUNT), s.particle(i, W_ENERGY), s.particle(i, W_SOLUTE_AMT_A), s.particle(i, W_SOLUTE_AMT_B)])
	var totals: Array[int] = [0, 0, 0, 0]
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) == 0:
			continue
		var at := 0 if s.cell_of_particle(i) == 7 else 2
		totals[at] += s.particle(i, W_SOLUTE_AMT_A)
		totals[at + 1] += s.particle(i, W_SOLUTE_AMT_B)
	got.append_array(totals)
	got.append(s.live)
	var expected: Array[int] = [110_000, 12, 34, 8, 0, 0, 0, 0, 131_072, 11, 150, 23, 0, 0, 0, 0, 34, 8, 165, 38, 19]
	var ok := joined and got == expected
	var msg := ("expected run to return true and [amount, energy, IRON, ASH] of 0, 1, 2 and 3, then the live particles' IRON and "
		+ "ASH in A and in B, and live = %s; got returned %s, %s") % [str(expected), str(joined), str(got)]
	return H.result("size_join_sums_solutes", ok, msg)


static func _amounts_of(buffer: PackedInt32Array) -> Array[int]:
	## The amounts of a particle buffer in index order.
	var a: Array[int] = []
	for i in range(buffer.size() / WORDS):
		a.append(buffer[i * WORDS + W_AMOUNT])
	return a


static func laid_edge() -> LiquidState:
	## The scene of size_division_edge, the lists built: a 5x4 state whose
	## cell (1, 1) = 6 holds four waters, as that test's comment places
	## them.
	var s := L.state(5, 4)
	_at(s, 1, 1, H.WATER, SIZE_MAX, 10)
	var odd := L.add(s, POS_ONE + 1000, POS_ONE + 2000, 3, -4, H.WATER, LIQUID, SIZE_MAX + 1, 1001)
	s.set_particle(odd, W_SOLUTE_A, H.IRON)
	s.set_particle(odd, W_SOLUTE_AMT_A, 11)
	s.set_particle(odd, W_CARRY_X, 5)
	s.set_particle(odd, W_CARRY_Y, -6)
	for _k in range(2):
		_at(s, 1, 1, H.WATER, 70_000, 1)
	LiqCellLists.run(s)
	return s


static func _test_division_edge() -> Dictionary:
	## The division of design 6.11 at its edge: a particle splits when its
	## amount is above SIZE_MAX_Q = 262_144, whatever the cell's count, by
	## the split's law in force (halves, the odd quantum with the
	## original, energy and solute amounts likewise, the half a copy of
	## the other words offset by SPLIT_OFFSET_Q = 8192 on the drawn axis,
	## inside its cell). A 5x4 state, run seed 1 at tick 2, cell (1, 1) =
	## 6 holding four waters, so the clause in force (under SPLIT_BELOW =
	## 4) is silent: index 0 of 262_144 at energy 10 at the centre; index
	## 1 of 262_145 at (POS_ONE + 1000, POS_ONE + 2000) with velocity (3,
	## -4), energy 1001, the solute IRON at 11 and the carries (5, -6);
	## indices 2 and 3 of 70_000. Index 0 stays: 262_144 is not above.
	## Index 1 splits: it keeps 262_145 - 131_072 = 131_073, energy 1001 -
	## 500 = 501 and solute 11 - 5 = 6; the half, index 4, holds 131_072,
	## energy 500, solute 5, the same velocity, substance, kind, solute id
	## and carries, at 8192 forward on the axis FixedMath.hash32(1, 2, 6,
	## 0x5157) & 1 (1000 + 8192 and 2000 + 8192 are both inside the
	## cell). run returns true; live 5. The next boundary's walk
	## returns false and changes nothing: five in the cell, and 131_073,
	## though above the spawn amount, is not above the size. Break: gate
	## the size clause by SPLIT_BELOW (nothing splits), split from 262_144
	## (index 0 splits), give the half the odd quantum (131_072 and
	## 131_073), or split a half again where the cell holds four or more.
	var s := laid_edge()
	var before := s.particles.duplicate()
	var split := LiqMergeSplit.run(s, 2, 1)
	var axis := FixedMath.hash32(1, 2, 6, SALT) & 1
	var expected := _patched(before, [[1, W_AMOUNT, 131_073], [1, W_ENERGY, 501], [1, W_SOLUTE_AMT_A, 6]])
	expected.append_array(PackedInt32Array([
		POS_ONE + 1000 + (OFFSET if axis == 0 else 0), POS_ONE + 2000 + (OFFSET if axis == 1 else 0),
		3, -4, H.WATER, LIQUID, 131_072, 500, H.IRON, 5, 0, 0, 5, -6, 0, 0,
	]))
	var first_ok := split and s.particles == expected and s.live == 5
	var got := _amounts(s)
	_next_boundary(s)
	var again := LiqMergeSplit.run(s, 3, 1)
	var ok := first_ok and not again and s.particles == expected
	var msg := ("expected run to return true and leave the amounts [262144, 131073, 70000, 70000, 131072] with the "
		+ "buffer as derived (the half's words %s), and the next walk to return false and change nothing; got returned %s, "
		+ "the amounts %s, as derived %s, the half %s, the next walk returned %s and unchanged %s") % [
			str(expected.slice(4 * WORDS)), str(split), str(got), str(first_ok), str(_words_of(s, 4)), str(again),
			str(s.particles == expected)]
	return H.result("size_division_edge", ok, msg)


static func laid_cap() -> LiquidState:
	## The scene of size_cap_of_three, the lists built: a 5x4 state with
	## twelve waters in three cells, as that test's comment places them.
	var s := L.state(5, 4)
	for k in range(5):
		_at(s, 1, 1, H.WATER, 300_000, 10 * (k + 1))
	_at(s, 2, 1, H.WATER, 300_000, 60)
	for _k in range(3):
		_at(s, 2, 1, H.WATER, 70_000, 1)
	_at(s, 3, 1, H.WATER, 300_000, 70)
	for _k in range(2):
		_at(s, 3, 1, H.WATER, 140_000, 1)
	LiqCellLists.run(s)
	return s


static func _test_cap_of_three() -> Dictionary:
	## The cap of design 6.11: a cell splits at most SPLIT_BELOW - 1 = 3
	## particles a boundary by the two clauses together, so that the
	## pool's reserve (liquids 6.7, R123) and the device's cover stand;
	## what is left divides at a later boundary. A 5x4 state, run seed 1,
	## three walks at the ticks 2, 3 and 4 with the compaction and the
	## lists between.
	##   A = (1, 1) = 6: indices 0 to 4, five waters of 300_000, each
	##     above SIZE_MAX_Q, at the energies 10, 20, 30, 40 and 50.
	##   B = (2, 1) = 7: index 5, a water of 300_000 at energy 60, and
	##     indices 6 to 8, three of 70_000 at energy 1: the cap is a
	##     cell's, so B's one division happens beside A's three.
	##   C = (3, 1) = 8: index 9, a water of 300_000 at energy 70, and
	##     indices 10 and 11, two of 140_000 at energy 1: the two clauses
	##     read one count.
	## (A holds a cell and a half: five particles above a quarter of a
	## cell are more than a cell, and the walk reads no fill.)
	## The first walk. A: 0, 1 and 2 split into 150_000 and 150_000 (the
	## halves at the energies 5, 10 and 15, the indices 12, 13 and 14);
	## the cap is met and 3 and 4 keep 300_000. B: 5 splits (index 15,
	## energy 30). C: 9 splits by its size (index 16, energy 35); the cell
	## then holds four, so 10, of 140_000, above the spawn amount, is not
	## in a cell under SPLIT_BELOW and stays, as 11 does. Live 17.
	## The second walk. A's list is 0 to 4 and 12 to 14, eight; only 3
	## and 4 are above the size: they split (the halves 17 and 18 at the
	## energies 20 and 25). B holds five and C four, none above the size:
	## nothing. Live 19.
	## The third walk returns false: ten of 150_000 in A, nothing above.
	## Break: split every particle above the size at once (live 19 after
	## the first walk), count the cap over the grid (B's and C's wait),
	## carry the cap into the next boundary, or leave a size split out of
	## the count the clause in force reads (C's index 10 splits: 70_000
	## and a half of 70_000).
	var s := laid_cap()
	var first := LiqMergeSplit.run(s, 2, 1)
	var first_amounts := _amounts(s)
	var first_energies := _energies(s)
	_next_boundary(s)
	var second := LiqMergeSplit.run(s, 3, 1)
	var second_amounts := _amounts(s)
	var second_energies := _energies(s)
	var second_cells := _cells(s)
	_next_boundary(s)
	var kept := s.particles.duplicate()
	var third := LiqMergeSplit.run(s, 4, 1)
	var h := 150_000
	var expected_first: Array[int] = [h, h, h, 300_000, 300_000, h, 70_000, 70_000, 70_000, h, 140_000, 140_000, h, h, h, h, h]
	var expected_first_e: Array[int] = [5, 10, 15, 40, 50, 30, 1, 1, 1, 35, 1, 1, 5, 10, 15, 30, 35]
	var expected_second: Array[int] = [h, h, h, h, h, h, 70_000, 70_000, 70_000, h, 140_000, 140_000, h, h, h, h, h, h, h]
	var expected_second_e: Array[int] = [5, 10, 15, 20, 25, 30, 1, 1, 1, 35, 1, 1, 5, 10, 15, 30, 35, 20, 25]
	var expected_cells: Array[int] = [6, 6, 6, 6, 6, 7, 7, 7, 7, 8, 8, 8, 6, 6, 6, 7, 8, 6, 6]
	var ok := (first and first_amounts == expected_first and first_energies == expected_first_e
		and second and second_amounts == expected_second and second_energies == expected_second_e and second_cells == expected_cells
		and not third and s.particles == kept and s.live == 19)
	var msg := ("expected the first walk to return true with the amounts %s and the energies %s, the second true with %s, %s "
		+ "and the cells %s, the third false with nothing changed and 19 live; got %s, %s, %s; %s, %s, %s, %s; %s, unchanged %s, "
		+ "live %d") % [
			str(expected_first), str(expected_first_e), str(expected_second), str(expected_second_e), str(expected_cells),
			str(first), str(first_amounts), str(first_energies), str(second), str(second_amounts), str(second_energies),
			str(second_cells), str(third), str(s.particles == kept), s.live]
	return H.result("size_cap_of_three", ok, msg)


static func laid_whole() -> LiquidState:
	## The scene of size_whole_cell_in_two_boundaries, the lists built: a
	## 5x4 state with a water of FRAC_ONE at energy 1003 alone at the
	## centre of cell (1, 1) = 6 and, in cell (2, 1) = 7, a water of
	## FRAC_ONE at energy 1003 at the centre beside three mercuries of
	## 20_000 at energy 1.
	var s := L.state(5, 4)
	_at(s, 1, 1, H.WATER, FRAC_ONE, 1003)
	_at(s, 2, 1, H.WATER, FRAC_ONE, 1003)
	for _k in range(3):
		_at(s, 2, 1, H.MERCURY, 20_000, 1)
	LiqCellLists.run(s)
	return s


static func _test_whole_cell_in_two_boundaries() -> Dictionary:
	## The bound of design 6.11: a particle that stood above SIZE_MAX_Q
	## holds half of what it held after a boundary's walk, so from any
	## amount a particle may hold, FRAC_ONE at the most, it is at most a
	## quarter of a cell after two. A 5x4 state, run seed 1, the walks at
	## the ticks 2, 3 and 4. A = (1, 1) = 6 holds index 0, a water of
	## FRAC_ONE = 1_048_576 at energy 1003, alone at the centre; B = (2,
	## 1) = 7 holds index 1, the same particle, beside three mercuries of
	## 20_000 (indices 2 to 4): a cell of four, where the clause in force
	## is silent and the size clause alone divides.
	## The first walk: each of 0 and 1 splits into 524_288 and 524_288,
	## energy 1003 - 501 = 502 kept and 501 to the half; the halves are
	## the indices 5 (A's) and 6 (B's). Live 7.
	## The second walk: A's list is 0 and 5, both above the size: 0
	## splits into 262_144 and 262_144 (energy 251 kept, 251 to the half,
	## index 7), 5 into 262_144 and 262_144 (501: 251 kept, 250 to the
	## half, index 8). B's list is 1 to 4 and 6: 1 and 6 split likewise
	## (the halves 9 and 10). Each cell made two splits, within the cap.
	## Live 11: four of 262_144 in each cell, at the energies 251, 251,
	## 251 and 250 (0, 5, 7, 8 and 1, 6, 9, 10), 1003 in all.
	## The third walk returns false: 262_144 is not above the size, and
	## A's four are no cell under SPLIT_BELOW.
	## Every half lies in its particle's cell: each is 8192 forward on its
	## walk's axis from the centre, at most 16_384 past it. Break:
	## gate the size clause by SPLIT_BELOW (B keeps a particle of a
	## cell), or split a half again in the walk that made it (A holds
	## four after the first walk).
	var s := laid_whole()
	var first := LiqMergeSplit.run(s, 2, 1)
	var first_amounts := _amounts(s)
	_next_boundary(s)
	var second := LiqMergeSplit.run(s, 3, 1)
	var second_amounts := _amounts(s)
	var second_energies := _energies(s)
	var second_cells := _cells(s)
	_next_boundary(s)
	var third := LiqMergeSplit.run(s, 4, 1)
	var half := FRAC_ONE / 2
	var q := SIZE_MAX
	var expected_first: Array[int] = [half, half, 20_000, 20_000, 20_000, half, half]
	var expected_second: Array[int] = [q, q, 20_000, 20_000, 20_000, q, q, q, q, q, q]
	var expected_energies: Array[int] = [251, 251, 1, 1, 1, 251, 251, 251, 250, 251, 250]
	var expected_cells: Array[int] = [6, 7, 7, 7, 7, 6, 7, 6, 6, 7, 7]
	var ok := (first and first_amounts == expected_first and second and second_amounts == expected_second
		and second_energies == expected_energies and second_cells == expected_cells and not third and s.live == 11)
	var msg := ("expected the first walk true with the amounts %s, the second true with %s, the energies %s and the cells %s, "
		+ "and the third false and 11 live; got %s, %s; %s, %s, %s, %s; %s, live %d") % [
			str(expected_first), str(expected_second), str(expected_energies), str(expected_cells),
			str(first), str(first_amounts), str(second), str(second_amounts), str(second_energies), str(second_cells), str(third),
			s.live]
	return H.result("size_whole_cell_in_two_boundaries", ok, msg)


static func laid_three_acts() -> LiquidState:
	## The scene of size_mend_merge_split_in_one_cell, the lists built: a
	## 5x4 state whose cell (1, 1) = 6 holds nineteen waters at rest at
	## its centre, as that test's comment places them.
	var s := L.state(5, 4)
	_at(s, 1, 1, H.WATER, 300_000, 1000)
	_at(s, 1, 1, H.WATER, 10_000, 1)
	_at(s, 1, 1, H.WATER, 125_000, 20)
	for k in range(3, 19):
		_at(s, 1, 1, H.WATER, 20_000, k)
	LiqCellLists.run(s)
	return s


static func _test_mend_merge_split_in_one_cell() -> Dictionary:
	## One cell that mends, merges and splits at one boundary, in that
	## order (design 6.11: the mend before the merge that is there today,
	## then the walk's split pass). A 5x4 state, run seed 1 at tick 2,
	## cell (1, 1) = 6 holding nineteen waters at rest at its centre:
	## index 0 of 300_000 at energy 1000; index 1 of 10_000, a sliver, at
	## energy 1; index 2 of 125_000 at energy 20; indices 3 to 18 of
	## 20_000 at the energies 3 to 18. 755_000 in all, under a cell.
	##   - The mend. The sliver's lowest-index partner is not index 0
	##     (310_000 passes 262_144) but index 2 (135_000): they join into
	##     index 1, the lower: 135_000 at energy 21; index 2 is dead.
	##     Eighteen live.
	##   - The merge in force, above MERGE_ABOVE = 16: indices 0 and 1
	##     have no partner within the spawn amount (135_000 + 20_000 =
	##     155_000), so 3 takes 4 (40_000) and, seventeen being left, 5
	##     (60_000): index 3 holds 60_000 at energy 3 + 4 + 5 = 12, and 4
	##     and 5 are dead. Sixteen live.
	##   - The split pass: index 0, above the size, splits into 150_000
	##     at energy 500 and a half of 150_000 at energy 500, index 19,
	##     8192 forward on the axis FixedMath.hash32(1, 2, 6, 0x5157) & 1
	##     from the centre. Index 1, 135_000, is above the spawn amount in
	##     a cell of seventeen and stays.
	## run returns true; live 20, seventeen of them live in the
	## cell; the buffer is as derived, word for word. The order shows in
	## two places. Merged first, the sliver's lowest pair within the spawn
	## amount is index 3: 1 takes 3, 4 and 5 and holds 70_000, and 2
	## keeps 125_000. Split first, index 0 holds 150_000 and is the sliver's
	## lowest-index partner: it holds 160_000 and index 1 is dead. The
	## merge and the split read nothing of each other's: a merged
	## particle is within the spawn amount and the merge leaves sixteen,
	## so neither clause takes it, and a half joins no list of this walk.
	## Break: merge before the mend, split before the mend, or leave any
	## of the three out.
	var s := laid_three_acts()
	var before := s.particles.duplicate()
	var reshaped := LiqMergeSplit.run(s, 2, 1)
	var axis := FixedMath.hash32(1, 2, 6, SALT) & 1
	var rows: Array = [
		[0, W_AMOUNT, 150_000], [0, W_ENERGY, 500], [1, W_AMOUNT, 135_000], [1, W_ENERGY, 21],
		[3, W_AMOUNT, 60_000], [3, W_ENERGY, 12],
	]
	rows.append_array(_dead(2, 2))
	rows.append_array(_dead(4, 5))
	var expected := _patched(before, rows)
	expected.append_array(PackedInt32Array([
		POS_ONE + HALF + (OFFSET if axis == 0 else 0), POS_ONE + HALF + (OFFSET if axis == 1 else 0),
		0, 0, H.WATER, LIQUID, 150_000, 500, 0, 0, 0, 0, 0, 0, 0, 0,
	]))
	var counts: Array[int] = [s.live, _live_in(s, 6)]
	var ok := reshaped and s.particles == expected and counts == [20, 17]
	var msg := ("expected run to return true and leave the amounts %s with the buffer as derived, and [live, the cell's "
		+ "live count] = [20, 17]; got returned %s, %s, as derived %s; %s") % [
			str(_amounts_of(expected)), str(reshaped), str(_amounts(s)), str(s.particles == expected), str(counts)]
	return H.result("size_mend_merge_split_in_one_cell", ok, msg)


static func laid_count_after_mend() -> LiquidState:
	## The scene of size_clause_in_force_counts_after_the_mend, the lists
	## built: a 5x4 state whose cell (1, 1) = 6 holds a water of 10_000 at
	## energy 1, a water of 125_000 at energy 20 and two mercuries of
	## 70_000 at energy 1, and whose cell (2, 1) = 7 holds the same and a
	## third mercury, each at rest at its cell's centre.
	var s := L.state(5, 4)
	for k in range(2):
		_at(s, 1 + k, 1, H.WATER, 10_000, 1)
		_at(s, 1 + k, 1, H.WATER, 125_000, 20)
		for _n in range(2 + k):
			_at(s, 1 + k, 1, H.MERCURY, 70_000, 1)
	LiqCellLists.run(s)
	return s


static func _test_clause_in_force_counts_after_the_mend() -> Dictionary:
	## The count the clause in force reads (ruling R190, the reading of
	## design 6.11's "a mended particle ... the clause in force may halve
	## it in a cell under SPLIT_BELOW"): a particle above SPAWN_AMOUNT_Q
	## = 131_072 splits in a cell under SPLIT_BELOW = 4, and the cell's
	## count is its live particles after the mend and after the merge,
	## with the splits this pass made. Pinned where the mend takes a cell
	## of sixteen or fewer from four to three. A 5x4 state, run seed 1 at
	## tick 2, every particle at rest at its cell's centre, so a join's
	## means are that place and 0.
	##   A = (1, 1) = 6, four live: index 0, a water of 10_000, a sliver,
	##     at energy 1; index 1, a water of 125_000 at energy 20; indices
	##     2 and 3, mercuries of 70_000 at energy 1. The mend: the
	##     sliver's lowest-index partner is index 1 (135_000 together,
	##     within 262_144); they join into index 0, the lower: 135_000 at
	##     energy 21, and index 1 is dead. Three are left. Nothing
	##     merges. The split pass: index 0 holds 135_000, above the spawn
	##     amount and not above the size, in a cell of three, under
	##     SPLIT_BELOW: it splits by the clause in force. It keeps
	##     135_000 - 67_500 = 67_500 at energy 21 - 10 = 11; the half,
	##     index 9, holds 67_500 at energy 10, 8192 forward of the centre
	##     on the axis FixedMath.hash32(1, 2, 6, 0x5157) & 1. The cell
	##     then holds four, and the mercuries are within the spawn amount
	##     anyway.
	##   B = (2, 1) = 7, the same with a third mercury, five live:
	##     indices 4 (the sliver), 5 (the water of 125_000) and 6 to 8.
	##     The mend leaves index 4 at 135_000 and energy 21 and index 5
	##     dead: four are left, which is not under SPLIT_BELOW, and
	##     135_000 is not above the size. Nothing splits: the control.
	## The lone clause of amendment 3 (S33) is silent on B for its flight
	## test alone: the mended water of 135_000 is liquid, alone of its key
	## and of two slivers or more, but no stage 3 ran on the state, so its
	## fields read every cell AIR and empty, and row 1 stands over an open
	## cell: S4's test reads the particle in flight and S33 refuses it
	## (size_rule_lone_refused_in_flight; with the flight test dropped
	## index 4 is halved and live reads 11).
	## run returns true; live 10; the buffer is as derived, word
	## for word. The count after the merge
	## cannot part from the count before it for this clause, and no cell
	## can show it: the merge leaves at least MERGE_ABOVE = 16, which is
	## not under SPLIT_BELOW either; the splits of this pass in the count
	## are size_cap_of_three's cell C. Break: read the cell's count
	## before the mend (A held four: index 0 keeps 135_000 at energy 21
	## and live stays 9), count the list's entries, the dead one among
	## them (the same), or halve a mended particle above the spawn amount
	## whatever its cell holds (B's index 4 splits too: live 11).
	var s := laid_count_after_mend()
	var before := s.particles.duplicate()
	var reshaped := LiqMergeSplit.run(s, 2, 1)
	var axis := FixedMath.hash32(1, 2, 6, SALT) & 1
	var rows: Array = [
		[0, W_AMOUNT, 67_500], [0, W_ENERGY, 11], [4, W_AMOUNT, 135_000], [4, W_ENERGY, 21],
	]
	rows.append_array(_dead(1, 1))
	rows.append_array(_dead(5, 5))
	var expected := _patched(before, rows)
	expected.append_array(PackedInt32Array([
		POS_ONE + HALF + (OFFSET if axis == 0 else 0), POS_ONE + HALF + (OFFSET if axis == 1 else 0),
		0, 0, H.WATER, LIQUID, 67_500, 10, 0, 0, 0, 0, 0, 0, 0, 0,
	]))
	var counts: Array[int] = [s.live, _live_in(s, 6), _live_in(s, 7)]
	var ok := reshaped and s.particles == expected and counts == [10, 4, 4]
	var msg := ("expected run to return true and leave the amounts %s with the buffer as derived, and [live, the two cells' "
		+ "live counts] = [10, 4, 4]; got returned %s, the amounts %s, as derived %s, %s") % [
			str(_amounts_of(expected)), str(reshaped), str(_amounts(s)), str(s.particles == expected), str(counts)]
	return H.result("size_clause_in_force_counts_after_the_mend", ok, msg)


static func _key_sums(s: LiquidState) -> Array:
	## The rows [cell, substance, kind, solute_a, solute_b, amount,
	## energy] of every key a cell holds live, by the particles'
	## positions: the cells in index order, a cell's keys in the order of
	## their lowest index.
	var rows: Array = []
	for cell in range(s.cell_count):
		var first := rows.size()
		for i in range(s.live):
			var amount := s.particle(i, W_AMOUNT)
			if amount == 0 or s.cell_of_particle(i) != cell:
				continue
			var key: Array = [cell, s.particle(i, W_SUBSTANCE), s.particle(i, W_KIND), s.particle(i, W_SOLUTE_A), s.particle(i, W_SOLUTE_B)]
			var at := -1
			for k in range(first, rows.size()):
				var row: Array = rows[k]
				if row.slice(0, 5) == key:
					at = k
			if at < 0:
				rows.append(key + [0, 0])
				at = rows.size() - 1
			var held: Array = rows[at]
			held[5] += amount
			held[6] += s.particle(i, W_ENERGY)
	return rows


static func laid_border() -> LiquidState:
	## The scene of size_moves_nothing_between_cells, the lists built: a
	## 6x4 state with seven particles in two cells side by side, as that
	## test's comment places them.
	var s := L.state(6, 4)
	L.add(s, 2 * POS_ONE - 1, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, 5000, 5)
	L.add(s, POS_ONE + 65_000, POS_ONE + 65_000, 0, 0, H.MERCURY, LIQUID, 300_000, 900)
	_at(s, 1, 1, H.MERCURY, 40_000, 4)
	_at(s, 1, 1, H.MERCURY, 9000, 9)
	L.add(s, 2 * POS_ONE, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, 100_000, 50)
	_at(s, 2, 1, H.WATER, 7000, 7)
	L.add(s, 2 * POS_ONE + 100, POS_ONE + 100, 0, 0, H.WATER, LIQUID, 600_000, 600)
	LiqCellLists.run(s)
	return s


static func _test_moves_nothing_between_cells() -> Dictionary:
	## The rule moves nothing between cells (design 6.11, the author's
	## choice against the letter of C4's "or a neighbour"; liquids 7.4's
	## mirror law, which a merge into a neighbouring cell would break at
	## the hash point as the split's half across a border did before
	## R91): every cell's amount and energy of every key is what it was,
	## no particle changes its cell, and every half lies in its
	## particle's cell. A 6x4 state, run seed 1 at tick 2, two cells side
	## by side with their matter at the border between them.
	##   A = (1, 1) = 7: index 0, a water sliver of 5000 at energy 5 in
	##     the cell's last column of quanta (x = 2 * POS_ONE - 1); index
	##     1, mercury 300_000 at energy 900, 536 quanta from the cell's
	##     far edge on either axis (POS_ONE + 65_000 on both); index 2,
	##     mercury 40_000 at energy 4 and index 3, a mercury sliver of
	##     9000 at energy 9, at the centre.
	##   B = (2, 1) = 8: index 4, water 100_000 at energy 50 in the
	##     cell's first column (x = 2 * POS_ONE), one quantum from A's
	##     sliver; index 5, a water sliver of 7000 at energy 7 at the
	##     centre; index 6, water 600_000 at energy 600 at (2 * POS_ONE +
	##     100, POS_ONE + 100).
	## A's water sliver is alone of its key in its cell and stays, with a
	## partner a quantum away in B. A's mercury sliver joins index 2 (not
	## 1: 309_000 passes the size): 49_000 at energy 13, at the centre
	## still. Index 1 splits, 150_000 at energy 450 and a half, index 7,
	## of 150_000 at energy 450: 8192 forward leaves the cell on either
	## axis (65_000 + 8192 = 73_192, a cell being 65_536), so the half is
	## placed 8192 back on the drawn axis (R91), at 56_808 in the cell.
	## B's sliver joins index 4, 107_000 at energy 57, at x = (131_072 *
	## 100_000 + 163_840 * 7000) / 107_000 = 14_254_080_000 / 107_000 =
	## 133_215 (107_000 * 133_215 = 14_254_005_000, 75_000 short), still
	## in B; index 6 splits, 300_000 at energy 300 and a half, index 8,
	## the same, 8192 forward (100 + 8192 is inside).
	## The amounts end [5000, 150_000, 49_000, 0, 107_000, 0, 300_000,
	## 150_000, 300_000], the cells [7, 7, 7, 7, 8, 8, 8, 7, 8], and the
	## key rows [cell, substance, kind, solute ids, amount, energy] read
	## before and after: A's water 5000 and 5, A's mercury 349_000 and
	## 913, B's water 707_000 and 657. Break: mend into a neighbour's
	## particle (A's water goes to B: the rows read 0 and 712_000), place
	## a half forward whatever its cell (A's half stands in the cell to
	## the right or below), or drop a remainder of the halving.
	var s := laid_border()
	var rows_before := _key_sums(s)
	var cells_before := _cells(s)
	var reshaped := LiqMergeSplit.run(s, 2, 1)
	var axis_a := FixedMath.hash32(1, 2, 7, SALT) & 1
	var axis_b := FixedMath.hash32(1, 2, 8, SALT) & 1
	var expected_rows: Array = [
		[7, H.WATER, LIQUID, 0, 0, 5000, 5], [7, H.MERCURY, LIQUID, 0, 0, 349_000, 913], [8, H.WATER, LIQUID, 0, 0, 707_000, 657],
	]
	var expected_amounts: Array[int] = [5000, 150_000, 49_000, 0, 107_000, 0, 300_000, 150_000, 300_000]
	var expected_cells: Array[int] = [7, 7, 7, 7, 8, 8, 8, 7, 8]
	var places: Array[int] = [
		s.particle(4, W_POS_X), s.particle(4, W_POS_Y),
		s.particle(7, W_POS_X) if s.live == 9 else -1, s.particle(7, W_POS_Y) if s.live == 9 else -1,
		s.particle(8, W_POS_X) if s.live == 9 else -1, s.particle(8, W_POS_Y) if s.live == 9 else -1,
	]
	var expected_places: Array[int] = [
		133_215, POS_ONE + HALF,
		POS_ONE + 65_000 - (OFFSET if axis_a == 0 else 0), POS_ONE + 65_000 - (OFFSET if axis_a == 1 else 0),
		2 * POS_ONE + 100 + (OFFSET if axis_b == 0 else 0), POS_ONE + 100 + (OFFSET if axis_b == 1 else 0),
	]
	var ok := (reshaped and rows_before == expected_rows and _key_sums(s) == expected_rows and _amounts(s) == expected_amounts
		and cells_before == expected_cells.slice(0, 7) and _cells(s) == expected_cells and places == expected_places)
	var msg := ("expected run to return true, the key rows %s before and after, the amounts %s, the cells %s (the first "
		+ "seven as laid) and [index 4's place, the two halves' places] = %s; got returned %s, the rows before %s and after %s, "
		+ "%s, the cells before %s and after %s, %s") % [
			str(expected_rows), str(expected_amounts), str(expected_cells), str(expected_places), str(reshaped), str(rows_before),
			str(_key_sums(s)), str(_amounts(s)), str(cells_before), str(_cells(s)), str(places)]
	return H.result("size_moves_nothing_between_cells", ok, msg)


static func _listed(s: LiquidState) -> LiquidState:
	## The state with its cell lists built.
	LiqCellLists.run(s)
	return s


static func _freed() -> LiquidState:
	## Case (d) of pool_split_waits_for_a_free_slot: the full pool with
	## the crowd's last particle made dead and compacted away.
	var s := TestLiquidPool.split_state(254, 1, 1)
	TestLiquidPool.free_last_of_crowd(s)
	return s


static func within_states() -> Array:
	## The states of size_walk_in_force_within as rows [name, state, the
	## ticks of its walks, run seed], each state from its own test's
	## builder with the lists built, and each row's ticks and seed that
	## test's.
	return [
		["merge_above_merges_lowest_pair", _listed(TestLiquidBoundary.laid_merge_above()), [0, 0], 1],
		["merge_no_pair: seventeen of 65_537", _listed(TestLiquidBoundary.laid_no_pair()), [0], 1],
		["merge_no_pair: the control", _listed(TestLiquidBoundary.laid_no_pair_control()), [0], 1],
		["merge_no_pair: three keys", _listed(TestLiquidBoundary.laid_three_keys()), [0], 1],
		["merge_cell_of_a_cell: 32", _listed(TestLiquidBoundary.laid_cell_in_32()), [0], 1],
		["merge_cell_of_a_cell: 17", _listed(TestLiquidBoundary.laid_cell_in_17()), [0], 1],
		["merge_cell_of_a_cell: above a cell", _listed(TestLiquidBoundary.laid_over_a_cell()), [0], 1],
		["merge_count_a_neighbours_half: 17", TestLiquidBoundary.half_across_border(17), [2, 3], 1],
		["merge_count_a_neighbours_half: 16", TestLiquidBoundary.half_across_border(16), [2], 1],
		["split_below_halves", _listed(TestLiquidBoundary.laid_split_below()), [2, 2], 1],
		["split_half_stays_in_its_cell", _listed(TestLiquidBoundary.laid_split_edges()), [2], 1],
		["pool_split_waits: the pool full", TestLiquidPool.split_state(254, 1, 1), [3], 42],
		["pool_split_waits: one slot", TestLiquidPool.split_state(253, 1, 1), [3], 42],
		["pool_split_waits: two for one slot", TestLiquidPool.split_two_for_one_slot(), [3], 42],
		["pool_split_waits: a slot freed", _freed(), [3], 42],
	]


static func _test_walk_in_force_within() -> Dictionary:
	## Where the rule is silent the walk is design 5's merge and split
	## (ruling R188, which narrows the plan's line to design 6.11): on a
	## state that holds no sliver with a partner and no particle above
	## SIZE_MAX_Q that the clause in force would leave, the mend finds
	## nothing, the merge is the merge in force and the split pass makes
	## the splits of the clause in force and, since amendment 3, the
	## lone clause's (S33; one particle of these fifteen states is its:
	## the cell of 131_072 in split_below_halves' state). Until the fold (the settling
	## plan's Task 14, Step 6) this test held the walk with the rule equal
	## to the walk before it, word for word, on the states of seven tests
	## of the merge and the split; since the fold those tests run this one
	## walk on their own builders and pin its words, and this test pins
	## the walk's [return, changed flag, live] after every walk on the
	## same fifteen states, each walked at its test's ticks and seed, the
	## compaction and the lists between two walks and the flag cleared
	## before each (live counts the dead a walk leaves: they go at the
	## compaction). A walk that returns true has stored an amount, a
	## motion word, so its flag is 1; one that returns false changed
	## nothing and its flag is 0. Row by row:
	##   - merge_above_merges_lowest_pair: 51 laid, every particle 65_536,
	##     no sliver and none above the size. The first walk merges one
	##     pair in each of the three cells of seventeen: [true, 1, 51];
	##     the compaction leaves 48, sixteen a cell, and the second walk
	##     finds nothing: [false, 0, 48].
	##   - merge_no_pair_within_spawn_amount_changes_nothing: seventeen of
	##     65_537 pair with nothing (131_074): [false, 0, 17]; the
	##     control, seventeen of 65_536, merges one pair: [true, 1, 17];
	##     the three keys (65_536, fourteen of 65_537, a grain and a
	##     mercury of 32_761, no sliver) pair with nothing: [false, 0,
	##     17].
	##   - merge_cell_of_a_cell_ends_with_sixteen: 32 of 32_768 make
	##     sixteen joins: [true, 1, 32]; sixteen of 61_680 and one of
	##     61_696 make one (123_360): [true, 1, 17]; 65_536 and sixteen
	##     of 65_537 pair with nothing: [false, 0, 17].
	##   - merge_count_a_neighbours_half_stays_in_its_cell (R91), 17 in
	##     A: B's 262_144, alone, is not above the size and the clause in
	##     force halves it, the half in B; A's seventeen of 30_000 merge
	##     once: [true, 1, 19]; at the next boundary B's two of 131_072
	##     are not above the spawn amount and A holds sixteen: [false, 0,
	##     18]. With 16 in A the split alone: [true, 1, 18].
	##   - split_below_halves: 300_001 and 262_146, each alone in its cell
	##     and above the size, split once each, as the clause in force
	##     splits them; the first of B's three of 131_073 splits by the
	##     clause in force and the cell then holds four; C's four are
	##     left; the cell of 131_072, which no clause in force divides
	##     (it is not above the spawn amount), is alone of its key on
	##     the floor and the lone clause (amendment 3, S33) halves it:
	##     four divisions, ten laid: [true, 1, 14]. The second walk: A's
	##     two (150_001 and 150_000) and the ring cell's two (131_073
	##     each), none above the size, split by the clause in force,
	##     and the two of 65_536 are two of one key: [true, 1, 18].
	##   - split_half_stays_in_its_cell (R91): five of 262_144, each
	##     alone, each halved by the clause in force: [true, 1, 10].
	##   - pool_split_waits_for_a_free_slot (R108): the crowd of 70_000
	##     neither merges nor splits; the particles of 300_000 are above
	##     the size, and a split that finds no free slot does not happen.
	##     The full pool: [false, 0, 256]; one slot free, cell 9's splits:
	##     [true, 1, 256]; two candidates for one slot, the first splits:
	##     [true, 1, 256]; a slot freed in the full pool (255 live), cell
	##     9's splits: [true, 1, 256].
	## Three tests of the merge and the split lay slivers beside partners
	## or particles above the size in a cell the clause in force leaves:
	## size_walk_in_force_departs pins the walk on those. Break: mend or
	## divide where the rule is silent (a live count moves: one more
	## after a division, or a merge lost), lose a merge or a split of
	## design 5, or miss a wake (a return or a flag).
	var got: Array = []
	for row: Array in within_states():
		var s: LiquidState = row[1]
		var ticks: Array = row[2]
		var run_seed: int = row[3]
		var of_state: Array = []
		for step in range(ticks.size()):
			if step > 0:
				_next_boundary(s)
			var tick: int = ticks[step]
			s.changed[s.flag] = 0
			var returned := LiqMergeSplit.run(s, tick, run_seed)
			of_state.append([returned, s.changed[s.flag], s.live])
		got.append(of_state)
	var expected: Array = [
		[[true, 1, 51], [false, 0, 48]], [[false, 0, 17]], [[true, 1, 17]], [[false, 0, 17]], [[true, 1, 32]], [[true, 1, 17]],
		[[false, 0, 17]], [[true, 1, 19], [false, 0, 18]], [[true, 1, 18]], [[true, 1, 14], [true, 1, 18]], [[true, 1, 10]],
		[[false, 0, 256]], [[true, 1, 256]], [[true, 1, 256]], [[true, 1, 256]],
	]
	var msg := "expected [returned, the flag, live] after every walk of the fifteen states %s; got %s" % [str(expected), str(got)]
	return H.result("size_walk_in_force_within", got == expected, msg)


static func _departs_mends() -> Array:
	## The first state of size_walk_in_force_departs: the pins [the
	## amounts of 0, 1, 2, 3, 17, 18, 20, 34, 36, 51, 52, 53 and 54; the
	## live counts of the cells 7, 8, 9 and 10; live], then whether the
	## walk's buffer is word for word as derived, and its return.
	var slots: Array[int] = [0, 1, 2, 3, 17, 18, 20, 34, 36, 51, 52, 53, 54]
	var s := TestLiquidBoundary.laid_merge_mends()
	var before := s.particles.duplicate()
	LiqCellLists.run(s)
	var reshaped := LiqMergeSplit.run(s, 0, 1)
	var pin: Array[int] = []
	for i in slots:
		pin.append(s.particle(i, W_AMOUNT))
	for cell: int in [7, 8, 9, 10]:
		pin.append(_live_in(s, cell))
	pin.append(s.live)
	var rows: Array = [
		[0, W_POS_X, 95_473], [0, W_POS_Y, 95_656], [0, W_AMOUNT, 122_500], [0, W_ENERGY, 63],
		[17, W_AMOUNT, 222_500], [17, W_ENERGY, 313],
		[34, W_AMOUNT, 85_268], [34, W_ENERGY, 8],
		[51, W_AMOUNT, 91_250], [51, W_ENERGY, 9],
	]
	rows.append_array(_dead(2, 16))
	rows.append_array(_dead(21, 33))
	rows.append_array(_dead(37, 50))
	rows.append_array(_dead(53, 68))
	var expected := _patched(before, rows)
	var axis_a := FixedMath.hash32(1, 0, 7, SALT) & 1
	var axis_c := FixedMath.hash32(1, 0, 9, SALT) & 1
	var axis_d := FixedMath.hash32(1, 0, 10, SALT) & 1
	expected.append_array(PackedInt32Array([
		95_473 + (OFFSET if axis_a == 0 else 0), 95_656 + (OFFSET if axis_a == 1 else 0),
		0, 0, H.WATER, LIQUID, 122_500, 62, 0, 0, 0, 0, 0, 0, 0, 0,
		3 * POS_ONE + HALF + (OFFSET if axis_c == 0 else 0), POS_ONE + HALF + (OFFSET if axis_c == 1 else 0),
		0, 0, H.WATER, LIQUID, 85_268, 7, 0, 0, 0, 0, 0, 0, 0, 0,
		4 * POS_ONE + HALF + (OFFSET if axis_d == 0 else 0), POS_ONE + HALF + (OFFSET if axis_d == 1 else 0),
		0, 0, H.WATER, LIQUID, 91_250, 8, 0, 0, 0, 0, 0, 0, 0, 0,
	]))
	return [pin, s.particles == expected, reshaped]


static func _departs_dead_slot() -> Array[int]:
	## The second state of size_walk_in_force_departs, the pins of
	## pool_dead_slot_is_in_use in its own order: [reshaped, live, the
	## dead slots, index 0's amount, the candidate's; live after the
	## compaction; reshaped, live, the candidate's amount, its half's and
	## the half's cell after the next walk], with index 0's energy after
	## the first walk at the end.
	var s := TestLiquidPool.laid_dead_slot()
	var first := LiqMergeSplit.run(s, 3, 42)
	var dead := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) == 0:
			dead += 1
	var got: Array[int] = [1 if first else 0, s.live, dead, s.particle(0, W_AMOUNT), s.particle(255, W_AMOUNT)]
	var energy := s.particle(0, W_ENERGY)
	_next_boundary(s)
	var candidate := s.live - 1
	got.append(s.live)
	var second := LiqMergeSplit.run(s, 3, 42)
	got.append_array([1 if second else 0, s.live, s.particle(candidate, W_AMOUNT), s.particle(s.live - 1, W_AMOUNT),
		s.cell_of_particle(s.live - 1), energy])
	return got


static func _departs_once_each() -> Array[int]:
	## The third state of size_walk_in_force_departs, the pins of
	## pool_split_once_each: the particles one walk appends in a cell of
	## one, two and three particles of 300_000 and on the grid of two a
	## cell; then, for the cell of three, live, the number of particles
	## at 150_000 and at energy 1500, and the number standing in cell 5.
	var got: Array[int] = []
	for n: int in [1, 2, 3]:
		var s := TestLiquidPool.laid_once_each(n)
		LiqMergeSplit.run(s, 3, 42)
		got.append(s.live - n)
		if n == 3:
			var halved := 0
			var in_cell := 0
			for i in range(s.live):
				if s.particle(i, W_AMOUNT) == 150_000 and s.particle(i, W_ENERGY) == 1500:
					halved += 1
				if s.cell_of_particle(i) == 5:
					in_cell += 1
			got.append_array([s.live, halved, in_cell])
	var all := TestLiquidPool.laid_once_each_grid()
	LiqMergeSplit.run(all, 3, 42)
	got.insert(3, all.live - 32)
	return got


static func _test_walk_in_force_departs() -> Dictionary:
	## Where the rule acts on the states of design 5's tests (ruling
	## R188): three tests of the merge and the split lay states on which
	## design 6.11 acts, and the figures below are what the walk leaves
	## on them, taken here on the tests' own builders. Until the fold
	## (the settling plan's Task 14, Step 6) this test set them beside
	## the figures of the walk before it; the fold moved those three
	## tests to these figures (mend_takes_slivers_before_the_merge,
	## pool_dead_slot_is_in_use and pool_split_once_each), and the
	## figures the walk before the fold left are kept below, in the
	## Break, as what a mend or a division lost would read.
	##
	## 1. mend_takes_slivers_before_the_merge's state, one walk at tick 0
	## with run seed 1. Every cell holds slivers of 7500 (A one of 15_000
	## too) beside particles of their key, and the mend joins each sliver
	## to its cell's lowest index while the sum is within 262_144, which
	## it is throughout.
	##   A = 7: indices 0 and 1 of 125_000 (energies 100 and 200), 2 of
	##     15_000 at (POS_ONE + 1000, POS_ONE + 3000) with velocity (9,
	##     -3) at energy 5, 3 of 7500 at (POS_ONE + 4000, POS_ONE + 6000)
	##     with (0, 6) at energy 7, and 4 to 16, thirteen of 7500 at the
	##     centre, 98_304 on both axes, at energy 1. Index 0 takes all
	##     fifteen in index order: 125_000 + 15_000 + 14 * 7500 = 245_000
	##     at energy 100 + 5 + 7 + 13 = 125. Its place, a floored mean a
	##     join: with index 2, x = (98_304 * 125_000 + 66_536 * 15_000) /
	##     140_000 = 13_286_040_000 / 140_000 = 94_900 and y = (98_304 *
	##     125_000 + 68_536 * 15_000) / 140_000 = 13_316_040_000 /
	##     140_000 = 95_114; with index 3, x = (94_900 * 140_000 + 69_536
	##     * 7500) / 147_500 = 13_807_520_000 / 147_500 = 93_610 and y =
	##     (95_114 * 140_000 + 71_536 * 7500) / 147_500 = 13_852_480_000
	##     / 147_500 = 93_915; then thirteen times p <- (p * a + 98_304 *
	##     7500) / (a + 7500) for a = 147_500, 155_000, ... 237_500: x
	##     reads 93_837, 94_043, 94_230, 94_402, 94_560, 94_705, 94_839,
	##     94_964, 95_080, 95_188, 95_289, 95_384 and 95_473, and y
	##     94_127, 94_319, 94_494, 94_654, 94_801, 94_937, 95_063, 95_180,
	##     95_288, 95_389, 95_484, 95_573 and 95_656. Its velocity stays
	##     (0, 0): 9 * 15_000 / 140_000 and -3 * 15_000 / 140_000 are 0 by
	##     orientation, and 6 * 7500 / 147_500 is 0. Two are left, under
	##     SPLIT_BELOW, so the clause in force halves index 0: it keeps
	##     122_500 at energy 63 and the half, index 69, holds 122_500 at
	##     energy 62 at 8192 forward on the cell's axis; index 1 keeps
	##     125_000. Three live.
	##   B = 8: index 17 of 125_000 at energy 300, 18 of 62_500, 19 of
	##     75_000, 20 of 68_572, and 21 to 33, thirteen of 7500 at energy
	##     1. Index 17 takes the thirteen: 222_500 at energy 313. Four
	##     live, and none above the size: nothing splits.
	##   C = 9: index 34 of 65_536 at energy 1, 35 of 65_537, 36 of
	##     65_536, and 37 to 50, fourteen of 7500 at energy 1. Index 34
	##     takes the fourteen: 170_536 at energy 15. Three are left, so
	##     the clause in force halves it: 85_268 at energy 8, and the
	##     half, index 70, 85_268 at energy 7. Four live.
	##   D = 10: indices 51 and 52 of 62_500 at energy 1 and 53 to 68,
	##     sixteen of 7500 at energy 1. Index 51 takes the sixteen:
	##     182_500 at energy 17; two are left and it is halved: 91_250 at
	##     energy 9, and the half, index 71, 91_250 at energy 8. Three
	##     live.
	## The pins [the amounts of 0, 1, 2, 3, 17, 18, 20, 34, 36, 51, 52,
	## 53, 54; the four cells' live counts; live]: [122_500, 125_000, 0,
	## 0, 222_500, 62_500, 68_572, 85_268, 65_536, 91_250, 62_500, 0, 0;
	## 3, 4, 4, 3; 72]; and the walk's whole buffer is as derived, the
	## three halves' places through the hash (the cells 7, 9 and 10; each
	## forward, the particles standing near their cells' middles); the
	## walk returns true.
	##
	## 2. pool_dead_slot_is_in_use's state, the pool exactly full, the
	## walks at tick 3 with run seed 42. Cell 5 holds twenty waters of
	## 2000 at energy 20, slivers all. The mend: index 0 takes 1 to 8
	## (18_000, no sliver now), and each later sliver's lowest-index
	## partner is index 0: it holds 40_000 at energy 400 and nineteen
	## slots are dead. Cell 6's 235 of 70_000 stay; cell 9's particle of
	## 300_000 is above the size and finds no free slot, the dead slots
	## being in use until the compaction. After it 237 are live, and the
	## next walk splits the candidate, now index 236, into 150_000 and a
	## half of 150_000, index 237, in cell 9: 238 live. The test's pins
	## [reshaped, live, dead slots, index 0's amount, the candidate's;
	## live after the compaction; reshaped, live, the candidate's amount,
	## its half's, the half's cell] and index 0's energy: [1, 256, 19,
	## 40_000, 300_000, 237, 1, 238, 150_000, 150_000, 9] and 400. Ruling
	## R108's claim stands. The lone clause of amendment 3 (S33) is
	## silent in the next walk for its flight test alone: cell 5's mended
	## water of 40_000 is liquid, alone of its key and of two slivers or
	## more, and a slot is free by then, but no stage 3 ran on the state,
	## so its fields read every cell AIR and empty, and cell 5 stands
	## over cell 9, an open cell: S4's test reads it in flight and S33
	## refuses it (with the flight test dropped that walk leaves 239
	## live).
	##
	## 3. pool_split_once_each's states (R123), one walk at tick 3 with
	## run seed 42: a cell of one, two and three waters of 300_000 at
	## energy 3000, and the grid of two a cell. Each is above the size,
	## so the size clause splits every one, up to the cap of three: the
	## walk appends [1, 2, 3, 32]. The cell of three ends with six of
	## 150_000 at energy 1500, all in cell 5. The reserve of three a cell
	## is the walk's most, and no longer a bound it stays under.
	##
	## Break: a mend gated by the cell's count, either one that leaves a
	## cell above MERGE_ABOVE to the merge (the cells A to D and cell 5
	## read the figures of the walk before the fold: [125_000, 125_000,
	## 22_500, 0, 125_000, 131_072, 0, 131_072, 0, 125_000, 0, 15_000, 0;
	## 16, 16, 16, 16; 69] and [1, 256, 4, 10_000, 300_000, 252, 1, 253,
	## 150_000, 150_000, 9] with 100) or one that stops at sixteen as the
	## merge does (they end at sixteen: A's index 0 at 140_000, cell 5's
	## at 10_000); or a size clause gated by SPLIT_BELOW (the cell of
	## three appends 1, and ends with four, two at 150_000 and energy
	## 1500, the reading [1, 2, 1, 32, 4, 2, 4]). A mend that acts only
	## above MERGE_ABOVE, and then in full, is not this test's: every cell
	## here is above it (size_mend_partner_and_ceiling's cells of two and
	## five are).
	var mends := _departs_mends()
	var mends_pins: Array[int] = [122_500, 125_000, 0, 0, 222_500, 62_500, 68_572, 85_268, 65_536, 91_250, 62_500, 0, 0, 3, 4, 4, 3, 72]
	var dead_pins: Array[int] = [1, 256, 19, 40_000, 300_000, 237, 1, 238, 150_000, 150_000, 9, 400]
	var once_pins: Array[int] = [1, 2, 3, 32, 6, 6, 6]
	var got: Array = [mends[0], _departs_dead_slot(), _departs_once_each()]
	var expected: Array = [mends_pins, dead_pins, once_pins]
	var as_derived: bool = mends[1]
	var returned: bool = mends[2]
	var ok := got == expected and as_derived and returned
	var msg := ("expected the mended cells' pins %s, the dead slot's %s and the splits of one boundary %s, with the walk's "
		+ "buffer on the mended cells as derived and its return true; got %s, as derived %s, returned %s") % [
			str(mends_pins), str(dead_pins), str(once_pins), str(got), str(as_derived), str(returned)]
	return H.result("size_walk_in_force_departs", ok, msg)


static func _one_cell(amounts: Array[int]) -> LiquidState:
	## A 5x4 state whose cell (1, 1) = 6 holds one water at rest at the
	## centre an amount, at energy 1; the lists built.
	var s := L.state(5, 4)
	for amount in amounts:
		_at(s, 1, 1, H.WATER, amount, 1)
	LiqCellLists.run(s)
	return s


static func _test_returns_reshaped() -> Dictionary:
	## The wake of ruling R29, as design 6.11 extends it: a mend or a
	## division is new motion state no substep has mapped to itself, so
	## run returns true on either, as on a merge or a split, and
	## the amount being a motion word the changed flag is set; a walk
	## that does neither returns false and leaves the flag clear and the
	## buffer as it was. Four cells, each alone on a 5x4 state, run seed
	## 1 at tick 2, the flag cleared before the walk:
	##   - a mend alone: waters of 10_000 and 50_000. The sliver joins:
	##     60_000, within the spawn amount, so nothing splits. true, flag
	##     1. The lone clause of amendment 3 (S33) is silent for its
	##     flight test alone: the mended water is liquid, alone of its key
	##     and of two slivers or more, but no stage 3 ran on the state, so
	##     its fields read every cell AIR and empty, and cell (1, 1)
	##     stands over an open cell: S4's test reads it in flight and S33
	##     refuses it (with the flight test dropped it is halved and live
	##     reads 3).
	##   - a division alone: waters of 300_000 and three of 70_000: four
	##     in the cell, one above the size. true, flag 1, live 5.
	##   - neither, at both edges: waters of 16_384 (no sliver), 262_144
	##     (not above the size) and two of 70_000. false, flag 0, the
	##     buffer unchanged.
	##   - a sliver with no partner: a water of 10_000 beside a water of
	##     252_145 (262_145 together, a quantum past the size) and two
	##     mercuries of 70_000, another key. false, flag 0, unchanged: a
	##     search that joins nothing is no change.
	## The first two wakes are the size rule's: a cell of two or of four
	## with nothing above the spawn amount under SPLIT_BELOW, and no cell
	## above MERGE_ABOVE, is one design 5's merge and split leave. A
	## division that finds no free slot is no change either: the full
	## pool of size_walk_in_force_within returns false. Break: return
	## the merge's and the clause in force's changes alone (the first
	## two return false and the pool sleeps on a mended or divided
	## state), or return true for a walk that searched and changed
	## nothing.
	var got: Array = []
	for build in range(4):
		var s := reshaped_state(build)
		var before := s.particles.duplicate()
		s.changed[s.flag] = 0
		var returned := LiqMergeSplit.run(s, 2, 1)
		got.append([returned, s.changed[s.flag], s.live, s.particles == before])
	var expected: Array = [[true, 1, 2, false], [true, 1, 5, false], [false, 0, 4, true], [false, 0, 4, true]]
	var ok := got == expected
	var msg := ("expected [returned, the flag, live, unchanged] of run on the mend alone, the division alone, the cell at "
		+ "both edges and the sliver with no partner %s; got %s") % [str(expected), str(got)]
	return H.result("size_returns_reshaped", ok, msg)


static func reshaped_state(build: int) -> LiquidState:
	## The four cells of size_returns_reshaped, by their order there.
	if build == 0:
		return _one_cell([10_000, 50_000])
	if build == 1:
		return _one_cell([300_000, 70_000, 70_000, 70_000])
	if build == 2:
		return _one_cell([SIZE_MIN, SIZE_MAX, 70_000, 70_000])
	var s := _one_cell([10_000, 252_145])
	for _k in range(2):
		_at(s, 1, 1, H.MERCURY, 70_000, 1)
	LiqCellLists.run(s)
	return s


## --- S33, the lone particle (amendment 3 of 2026-12-26, 5.9) ---------
## The states below are laid by hand and no stage 3 has run on them, so
## their stage 3 fields are 0: every cell typed AIR (TYPE_AIR is 0) and
## every fill 0. By S4's test (LiqSettlePair.in_flight) a particle of
## such a state is in flight exactly when the cell under it is open: a
## particle of the bottom open row stands over the ring's floor, which
## carries it (LiqBuoyancy.carried_below: an obstacle below), and one of
## a row above stands over an open cell with room for it that is not
## typed FLUID. So S33's states lay their cells in the bottom open row,
## and the cells of the flight test where that test says.


static func _of(s: LiquidState, cell_x: int, cell_y: int, sub: int, kind: int, amount: int, energy: int) -> int:
	## A particle of the given kind at rest at the centre of cell (cell_x,
	## cell_y).
	return L.add(s, cell_x * POS_ONE + HALF, cell_y * POS_ONE + HALF, 0, 0, sub, kind, amount, energy)


static func _crowd(s: LiquidState, cell_x: int, cell_y: int, count: int) -> void:
	## `count` waters of 70_000 at energy 1 at rest at the centre of cell
	## (cell_x, cell_y): one key, no two of them within the spawn amount
	## (140_000 against 131_072), none above it and none a sliver, so no
	## clause of the walk joins or divides one, whatever the cell's count.
	for _k in range(count):
		_at(s, cell_x, cell_y, H.WATER, 70_000, 1)


static func _picked(values: Array[int], at: Array[int]) -> Array[int]:
	## The values at the given indices, in that order; empty when an
	## index is past the values' end (a walk that left fewer particles
	## than its test derives).
	var out: Array[int] = []
	for i in at:
		if i >= values.size():
			return []
		out.append(values[i])
	return out


static func _flights(s: LiquidState, count: int) -> Array[bool]:
	## S4's flight test of the particles 0 to count - 1.
	var out: Array[bool] = []
	for i in range(count):
		out.append(LiqSettlePair.in_flight(s, i))
	return out


static func laid_lone() -> LiquidState:
	## The scene of size_rule_lone_divides, the lists built: a 6x4 state
	## with four particles in three cells of the floor row, as that test's
	## comment places them.
	var s := L.state(6, 4)
	var a := L.add(s, POS_ONE + 1000, 2 * POS_ONE + 2000, 3, -4, H.WATER, LIQUID, 40_000, 1001)
	s.set_particle(a, W_SOLUTE_A, H.IRON)
	s.set_particle(a, W_SOLUTE_AMT_A, 11)
	s.set_particle(a, W_CARRY_X, 5)
	s.set_particle(a, W_CARRY_Y, -6)
	s.set_particle(a, W_SINK_CREDIT, 700)
	L.add(s, 2 * POS_ONE + 60_000, 2 * POS_ONE + 60_000, 0, 0, H.WATER, LIQUID, 40_001, 7)
	_at(s, 3, 2, H.MERCURY, 40_000, 10)
	_at(s, 3, 2, H.WATER, 50_000, 20)
	LiqCellLists.run(s)
	return s


static func _test_lone_divides() -> Dictionary:
	## S33 (amendment 3, 5.9): in the split pass a particle that neither
	## clause in force divides is divided, by the split's own law, when it
	## is liquid, alone of its key in its cell, of two slivers or more, in
	## a cell that with the divisions made holds fewer than MERGE_ABOVE,
	## and not in flight. A 6x4 state, run seed 1 at tick 2, three cells
	## of the floor row (y = 2: the floor carries them, none is in
	## flight), the flag cleared before the walk:
	##   A = (1, 2) = 13: index 0, a water of 40_000 at (POS_ONE + 1000, 2
	##     * POS_ONE + 2000) with velocity (3, -4), energy 1001, the solute
	##     IRON at 11, the carries (5, -6) and a sink credit of 700. 40_000
	##     is under the spawn amount, so neither clause in force divides
	##     it; it is alone of its key and at least 32_768: S33 divides it.
	##     It keeps 40_000 - 20_000 = 20_000, energy 1001 - 500 = 501 and
	##     solute 11 - 5 = 6; the half holds 20_000, energy 500, solute 5,
	##     the same velocity, substance, kind, solute id, carries and
	##     credit, at 8192 forward on the axis FixedMath.hash32(1, 2, 13,
	##     0x5157) & 1 (1000 + 8192 and 2000 + 8192 are inside the cell).
	##   B = (2, 2) = 14: index 1, a water of 40_001 at energy 7 at 60_000
	##     past the cell's corner on both axes. It keeps 20_001 (the odd
	##     quantum stays) and energy 7 - 3 = 4; the half holds 20_000 and
	##     energy 3, and 60_000 + 8192 = 68_192 is past the cell's 65_536
	##     on either axis, so the half is laid backward (R91): 60_000 -
	##     8192 = 51_808 on the drawn axis.
	##   C = (3, 2) = 15: index 2, a mercury of 40_000 at energy 10, and
	##     index 3, a water of 50_000 at energy 20, both at the centre.
	##     Each is alone of its key (the other is another substance), so
	##     both divide, two divisions in one cell: 20_000 and 20_000 at
	##     the energies 5 and 5, 25_000 and 25_000 at 10 and 10, each
	##     half 8192 forward of the centre on the cell's axis.
	## The halves are appended in the walk's order: index 4 is A's, 5 B's,
	## 6 and 7 C's. run returns true, the flag is set, live is 8, and the
	## whole buffer is as derived, word for word. The next boundary's walk
	## returns false and changes nothing: every particle now has a second
	## of its key in its cell (and none holds two slivers' worth). Break:
	## leave S33 out (nothing divides: run returns false), divide by
	## another law than the split's (the half without the credit or the
	## carries, the odd quantum with the half, no offset or an offset out
	## of the cell), or divide a half again at the next boundary.
	var s := laid_lone()
	var before := s.particles.duplicate()
	s.changed[s.flag] = 0
	var divided := LiqMergeSplit.run(s, 2, 1)
	var flag := s.changed[s.flag]
	var axis_a := FixedMath.hash32(1, 2, 13, SALT) & 1
	var axis_b := FixedMath.hash32(1, 2, 14, SALT) & 1
	var axis_c := FixedMath.hash32(1, 2, 15, SALT) & 1
	var expected := _patched(before, [
		[0, W_AMOUNT, 20_000], [0, W_ENERGY, 501], [0, W_SOLUTE_AMT_A, 6],
		[1, W_AMOUNT, 20_001], [1, W_ENERGY, 4],
		[2, W_AMOUNT, 20_000], [2, W_ENERGY, 5],
		[3, W_AMOUNT, 25_000], [3, W_ENERGY, 10],
	])
	var c_x := 3 * POS_ONE + HALF + (OFFSET if axis_c == 0 else 0)
	var c_y := 2 * POS_ONE + HALF + (OFFSET if axis_c == 1 else 0)
	expected.append_array(PackedInt32Array([
		POS_ONE + 1000 + (OFFSET if axis_a == 0 else 0), 2 * POS_ONE + 2000 + (OFFSET if axis_a == 1 else 0),
		3, -4, H.WATER, LIQUID, 20_000, 500, H.IRON, 5, 0, 0, 5, -6, 700, 0,
		2 * POS_ONE + 60_000 - (OFFSET if axis_b == 0 else 0), 2 * POS_ONE + 60_000 - (OFFSET if axis_b == 1 else 0),
		0, 0, H.WATER, LIQUID, 20_000, 3, 0, 0, 0, 0, 0, 0, 0, 0,
		c_x, c_y, 0, 0, H.MERCURY, LIQUID, 20_000, 5, 0, 0, 0, 0, 0, 0, 0, 0,
		c_x, c_y, 0, 0, H.WATER, LIQUID, 25_000, 10, 0, 0, 0, 0, 0, 0, 0, 0,
	]))
	var first_ok := divided and flag == 1 and s.live == 8 and s.particles == expected
	var got := _amounts(s)
	var flying := _flights(s, 4)
	_next_boundary(s)
	var again := LiqMergeSplit.run(s, 3, 1)
	var ok := first_ok and not again and s.particles == expected and flying == [false, false, false, false]
	var msg := ("expected run to return true with the flag 1, 8 live and the buffer as derived (the amounts [20000, 20001, "
		+ "20000, 25000, 20000, 20000, 20000, 25000], the halves' words %s), none of the four in flight, and the next walk "
		+ "to return false and change nothing; got returned %s, the flag %d, live %d, the amounts %s, as derived %s, in "
		+ "flight %s, the next walk returned %s and unchanged %s") % [
			str(expected.slice(4 * WORDS)), str(divided), flag, s.live, str(got), str(first_ok), str(flying), str(again),
			str(s.particles == expected)]
	return H.result("size_rule_lone_divides", ok, msg)


static func laid_lone_two_slivers() -> LiquidState:
	## The scene of size_rule_lone_refused_under_two_slivers, the lists
	## built: a 6x4 state with one water at energy 9 at the centre of each
	## of the cells (1, 2), (2, 2) and (3, 2): 32_767, 32_768 and 32_769.
	var s := L.state(6, 4)
	_at(s, 1, 2, H.WATER, 2 * SIZE_MIN - 1, 9)
	_at(s, 2, 2, H.WATER, 2 * SIZE_MIN, 9)
	_at(s, 3, 2, H.WATER, 2 * SIZE_MIN + 1, 9)
	LiqCellLists.run(s)
	return s


static func _test_lone_refused_under_two_slivers() -> Dictionary:
	## S33's amount: a lone particle is divided when it holds at least two
	## slivers, 2 * SIZE_MIN_Q = 2 * 16_384 = 32_768, so that neither half
	## is a sliver (a sliver is under 16_384). A 6x4 state, run seed 1 at
	## tick 2, one lone water at energy 9 in each of three cells of the
	## floor row:
	##   (1, 2): 32_767, a quantum under: it stays (its halves would be
	##     16_384 and 16_383, the second a sliver).
	##   (2, 2): 32_768: it divides into 16_384 and 16_384, energy 9 - 4 =
	##     5 kept and 4 to the half (index 3).
	##   (3, 2): 32_769: it divides into 16_385 and 16_384, the odd
	##     quantum with the original, energy 5 and 4 (index 4).
	## run returns true, live 5. The next boundary's walk returns false
	## and changes nothing: 16_384 is no sliver, so the mend joins no
	## half, and no particle holds two slivers. Break: take the bound a
	## quantum lower or at one sliver (32_767 divides, into a half the
	## next boundary's mend joins again: a division and a join at every
	## boundary), or test it strictly (32_768 stays).
	var s := laid_lone_two_slivers()
	var divided := LiqMergeSplit.run(s, 2, 1)
	var amounts := _amounts(s)
	var energies := _energies(s)
	var cells := _cells(s)
	_next_boundary(s)
	var kept := s.particles.duplicate()
	var again := LiqMergeSplit.run(s, 3, 1)
	var expected_amounts: Array[int] = [32_767, 16_384, 16_385, 16_384, 16_384]
	var expected_energies: Array[int] = [9, 5, 5, 4, 4]
	var expected_cells: Array[int] = [13, 14, 15, 14, 15]
	var ok := (divided and amounts == expected_amounts and energies == expected_energies and cells == expected_cells
		and not again and s.particles == kept and 2 * SIZE_MIN == 32_768)
	var msg := ("expected run to return true with the amounts %s, the energies %s and the cells %s, two slivers 32768, and "
		+ "the next walk to return false and change nothing; got %s, %s, %s, %s, two slivers %d, the next walk returned %s "
		+ "and unchanged %s") % [
			str(expected_amounts), str(expected_energies), str(expected_cells), str(divided), str(amounts), str(energies),
			str(cells), 2 * SIZE_MIN, str(again), str(s.particles == kept)]
	return H.result("size_rule_lone_refused_under_two_slivers", ok, msg)


static func laid_lone_second_of_key() -> LiquidState:
	## The scene of size_rule_lone_refused_with_a_second_of_its_key, the
	## lists built: an 8x4 state with eleven particles at rest at the
	## centres of five cells of the floor row, as that test's comment
	## places them.
	var s := L.state(8, 4)
	_at(s, 1, 2, H.WATER, 40_000, 1)
	_at(s, 1, 2, H.WATER, 40_000, 1)
	_at(s, 2, 2, H.WATER, 40_000, 2)
	_at(s, 2, 2, H.WATER, 0, 0)
	_at(s, 3, 2, H.WATER, 40_000, 4)
	var brine := _at(s, 3, 2, H.WATER, 40_000, 4)
	s.set_particle(brine, W_SOLUTE_A, H.IRON)
	_at(s, 4, 2, H.WATER, 40_000, 30)
	_at(s, 4, 2, H.WATER, 10_000, 6)
	_at(s, 5, 2, H.WATER, 40_000, 1)
	_at(s, 5, 2, H.MERCURY, 40_000, 8)
	_at(s, 5, 2, H.WATER, 40_000, 1)
	LiqCellLists.run(s)
	return s


static func _test_lone_refused_with_a_second_of_its_key() -> Dictionary:
	## S33's "alone": no other live particle of the cell's list has the
	## particle's key (substance, kind and both solute ids, the merge's
	## key), one walk of the list, the particles before it and after it
	## alike. An 8x4 state, run seed 1 at tick 2, five cells of the floor
	## row, every particle at rest at its cell's centre:
	##   A = (1, 2) = 17: indices 0 and 1, two waters of 40_000. Each has
	##     the other: neither divides.
	##   B = (2, 2) = 18: index 2, a water of 40_000 at energy 2, and
	##     index 3, a dead water (amount 0). A dead particle is absent:
	##     index 2 is alone and divides, 20_000 and 20_000 at the energies
	##     1 and 1.
	##   C = (3, 2) = 19: index 4, a water of 40_000 at energy 4, and
	##     index 5, a water of 40_000 at energy 4 that carries the solute
	##     id IRON. The solute id is of the key: each is alone of its key
	##     and both divide, the energies 2 and 2 each.
	##   D = (4, 2) = 20: index 6, a water of 40_000 at energy 30, and
	##     index 7, a water of 10_000 at energy 6, a sliver. The mend
	##     comes first in the cell's walk: the sliver joins index 6,
	##     50_000 at energy 36, and index 7 is dead; the split pass then
	##     finds index 6 alone and divides it: 25_000 and 25_000 at the
	##     energies 18 and 18.
	##   E = (5, 2) = 21: index 8, a water of 40_000, index 9, a mercury
	##     of 40_000 at energy 8, and index 10, a water of 40_000. The
	##     waters have each other, across the mercury; the mercury is
	##     alone and divides, the energies 4 and 4.
	## The halves are the indices 11 (B's), 12 and 13 (C's), 14 (D's) and
	## 15 (E's); live 16. Break: call a particle alone when it is the
	## list's only entry (B, C and E's mercury stay), read the key as the
	## substance (C stays), count a dead particle as a second (B and D
	## stay), or look only before or only behind the particle in the list
	## (one of A's and one of E's waters divide).
	var s := laid_lone_second_of_key()
	var divided := LiqMergeSplit.run(s, 2, 1)
	var amounts := _amounts(s)
	var energies := _energies(s)
	var halves_at: Array[int] = [11, 12, 13, 14, 15]
	var cells := _picked(_cells(s), halves_at)
	var expected_amounts: Array[int] = [40_000, 40_000, 20_000, 0, 20_000, 20_000, 25_000, 0, 40_000, 20_000, 40_000,
		20_000, 20_000, 20_000, 25_000, 20_000]
	var expected_energies: Array[int] = [1, 1, 1, 0, 2, 2, 18, 0, 1, 4, 1, 1, 2, 2, 18, 4]
	var expected_cells: Array[int] = [18, 19, 19, 20, 21]
	var ok := divided and amounts == expected_amounts and energies == expected_energies and cells == expected_cells
	var msg := "expected run to return true with the amounts %s, the energies %s and the halves' cells %s; got %s, %s, %s, %s" % [
		str(expected_amounts), str(expected_energies), str(expected_cells), str(divided), str(amounts), str(energies), str(cells)]
	return H.result("size_rule_lone_refused_with_a_second_of_its_key", ok, msg)


static func laid_lone_kinds() -> LiquidState:
	## The scene of size_rule_lone_refused_for_gas_and_sediment, the lists
	## built: an 8x4 state with seven particles at rest at the centres of
	## six cells of the floor row, as that test's comment places them.
	var s := L.state(8, 4)
	_of(s, 1, 2, H.STEAM, GAS, 40_000, 1)
	_of(s, 2, 2, H.SAND, SEDIMENT, 40_000, 1)
	_at(s, 3, 2, H.WATER, 40_000, 2)
	_of(s, 4, 2, H.STEAM, GAS, SPAWN, 1)
	_of(s, 4, 2, H.SAND, SEDIMENT, SPAWN, 1)
	_of(s, 5, 2, H.STEAM, GAS, SPAWN + 1, 3)
	_of(s, 6, 2, H.SAND, SEDIMENT, 300_000, 4)
	LiqCellLists.run(s)
	return s


static func _test_lone_refused_for_gas_and_sediment() -> Dictionary:
	## S33's kind: only a particle of KIND_LIQUID is divided for being
	## alone; the two clauses in force read no kind and divide gas and
	## sediment as before. An 8x4 state, run seed 1 at tick 2, six cells
	## of the floor row (the floor carries every particle, gas too: none
	## is in flight, so the refusals below are the kind's), every particle
	## at rest at its cell's centre:
	##   (1, 2): index 0, steam, gas, 40_000, alone: it stays.
	##   (2, 2): index 1, sand, sediment, 40_000, alone: it stays.
	##   (3, 2): index 2, water, liquid, 40_000 at energy 2, alone: it
	##     divides, 20_000 and 20_000 at the energies 1 and 1.
	##   (4, 2): index 3, steam of 131_072, and index 4, sand of 131_072,
	##     each alone of its key at exactly the spawn amount, which no
	##     clause in force divides: both stay.
	##   (5, 2): index 5, steam of 131_073 at energy 3, alone in a cell
	##     under SPLIT_BELOW: the clause in force divides it, 65_537 and
	##     65_536 at the energies 2 and 1.
	##   (6, 2): index 6, sand of 300_000 at energy 4, above SIZE_MAX_Q:
	##     the size clause divides it, 150_000 and 150_000 at 2 and 2.
	## The halves are the indices 7 (water, liquid), 8 (steam, gas) and 9
	## (sand, sediment); live 10. Break: leave the kind out of S33 (the
	## indices 0, 1, 3 and 4 divide), refuse gas alone (1 and 4 divide),
	## or put the kind's test on the whole split pass (5 and 6 stay).
	var s := laid_lone_kinds()
	var divided := LiqMergeSplit.run(s, 2, 1)
	var amounts := _amounts(s)
	var kinds: Array[int] = []
	for i in range(7, s.live):
		kinds.append(s.particle(i, W_KIND))
	var flying := _flights(s, 7)
	var expected_amounts: Array[int] = [40_000, 40_000, 20_000, SPAWN, SPAWN, 65_537, 150_000, 20_000, 65_536, 150_000]
	var expected_kinds: Array[int] = [LIQUID, GAS, SEDIMENT]
	var ok := (divided and amounts == expected_amounts and kinds == expected_kinds
		and flying == [false, false, false, false, false, false, false])
	var msg := "expected run to return true with the amounts %s, the halves' kinds %s and none of the seven in flight; got %s, %s, %s, in flight %s" % [
		str(expected_amounts), str(expected_kinds), str(divided), str(amounts), str(kinds), str(flying)]
	return H.result("size_rule_lone_refused_for_gas_and_sediment", ok, msg)


static func laid_lone_flight() -> LiquidState:
	## The scene of size_rule_lone_refused_in_flight, the lists built and
	## the stage 3 fields set by hand: a 9x5 state with six waters of
	## 40_000 at energy 2, as that test's comment places them.
	var s := L.state(9, 5)
	for x in range(1, 6):
		_at(s, x, 2, H.WATER, 40_000, 2)
	_at(s, 7, 3, H.WATER, 40_000, 2)
	s.type[2 * 9 + 2] = FLUID
	s.type[3 * 9 + 3] = FLUID
	s.fill_all[3 * 9 + 4] = FRAC_ONE - 40_000 + 1
	s.dominant[3 * 9 + 4] = H.WATER
	s.fill_all[3 * 9 + 5] = FRAC_ONE - 40_000
	s.dominant[3 * 9 + 5] = H.WATER
	LiqCellLists.run(s)
	return s


static func laid_lone_flight_later() -> LiquidState:
	## The state of size_rule_lone_refused_in_flight's second walk, the
	## lists built: laid_lone_flight after its walk at tick 2 (run seed
	## 1), with cell (1, 2) = 19 then typed FLUID by hand, compacted. A
	## builder, so that the apply's fixture walks the same state
	## (LiquidApplyStates.sized_cases).
	var s := laid_lone_flight()
	LiqMergeSplit.run(s, 2, 1)
	s.type[2 * 9 + 1] = FLUID
	_next_boundary(s)
	return s


static func laid_lone_drops() -> LiquidState:
	## The second scene of size_rule_lone_refused_in_flight, its fields
	## formed by the substep's own stages 1 to 3c (L.settle_fields): a 3x6
	## state, a water of 40_000 at energy 2 at the centre of cell (1, 1),
	## three open cells over the floor, and another at the centre of cell
	## (1, 4), on the floor.
	var s := L.state(3, 6)
	_at(s, 1, 1, H.WATER, 40_000, 2)
	_at(s, 1, 4, H.WATER, 40_000, 2)
	L.settle_fields(s)
	return s


static func _test_lone_refused_in_flight() -> Dictionary:
	## S33's flight test: a lone particle in flight is not divided (a
	## falling stream's particles stay as they were spawned). The test is
	## S4's (LiqSettlePair.in_flight), read on stage 3's fields as they
	## stand: the particle's cell is typed AIR, the cell below does not
	## carry it (it has room for it, or its majority is lighter) and the
	## cell below is not typed FLUID. A 9x5 state, run seed 1 at tick 2,
	## the fields set by hand (all 0 but those named), six lone waters of
	## 40_000 at energy 2, five in the row y = 2 over the open row y = 3
	## and one in the row y = 3 over the floor:
	##   index 0 at (1, 2): every field 0. Its cell is AIR, the cell
	##     below holds nothing and is AIR: in flight, it stays.
	##   index 1 at (2, 2): its cell typed FLUID: not in flight, divides.
	##   index 2 at (3, 2): the cell below typed FLUID: divides.
	##   index 3 at (4, 2): the cell below holds 1_008_577 = FRAC_ONE -
	##     40_000 + 1 of water, a quantum more than leaves room for the
	##     particle, and water is not lighter than water: carried, not in
	##     flight, divides.
	##   index 4 at (5, 2): the cell below holds 1_008_576 = FRAC_ONE -
	##     40_000 of water: the particle fits, it is not carried, and the
	##     cell below is AIR: in flight, it stays.
	##   index 5 at (7, 3): over the floor, carried: divides.
	## Four divide, 20_000 and 20_000 each, the halves the indices 6 to 9
	## in the cells 20, 21, 22 and 34 (the walk's order); live 10. Then
	## the fields change and the particles do not: cell (1, 2) is typed
	## FLUID by hand, and the next boundary's walk divides index 0 (its
	## half index 10, in cell 19), while index 4 stays: the test reads
	## the fields as the last substep left them and nothing of the
	## particle's own motion.
	## The same on fields the stages formed (laid_lone_drops, run seed 1
	## at tick 2): the water over three open cells stands in a cell typed
	## AIR (40_000 is under FLUID_FILL_Q) over an empty cell and is in
	## flight: it stays; the water on the floor is carried and divides
	## (its half index 2); live 3.
	## Break: divide a lone particle whatever its flight (the indices 0
	## and 4 divide at the first walk and the falling drop divides), or
	## refuse by one clause of the test alone: by the AIR cell (2, 3 and
	## 5 stay and so does the drop on the floor), or by the cell below
	## not being FLUID (3 and 5 stay).
	var s := laid_lone_flight()
	var flying := _flights(s, 6)
	var divided := LiqMergeSplit.run(s, 2, 1)
	var amounts := _amounts(s)
	var halves_at: Array[int] = [6, 7, 8, 9]
	var cells := _picked(_cells(s), halves_at)
	s = laid_lone_flight_later()
	var again := LiqMergeSplit.run(s, 3, 1)
	var later: Array[int] = [s.live, s.particle(0, W_AMOUNT), s.particle(4, W_AMOUNT),
		s.particle(10, W_AMOUNT) if s.live == 11 else -1, s.cell_of_particle(10) if s.live == 11 else -1]
	var drops := laid_lone_drops()
	var drop_facts: Array = [drops.type[4], LiqSettlePair.in_flight(drops, 0), LiqSettlePair.in_flight(drops, 1)]
	var drops_divided := LiqMergeSplit.run(drops, 2, 1)
	var drop_amounts := _amounts(drops)
	var expected_amounts: Array[int] = [40_000, 20_000, 20_000, 20_000, 40_000, 20_000, 20_000, 20_000, 20_000, 20_000]
	var expected_cells: Array[int] = [20, 21, 22, 34]
	var expected_later: Array[int] = [11, 20_000, 40_000, 20_000, 19]
	var expected_drops: Array[int] = [40_000, 20_000, 20_000]
	var ok := (flying == [true, false, false, false, true, false] and divided and amounts == expected_amounts
		and cells == expected_cells and again and later == expected_later
		and drop_facts == [AIR, true, false] and drops_divided and drop_amounts == expected_drops)
	var msg := ("expected in_flight of the six [true, false, false, false, true, false], run to return true with the amounts "
		+ "%s and the halves' cells %s, the walk after cell (1, 2) is typed FLUID to return true with [live, the amounts of "
		+ "0 and 4, the new half's amount and cell] %s, and on the formed fields [the type of the drop's cell, in_flight of "
		+ "the drop and of the water on the floor] [0, true, false] with run true and the amounts %s; got %s, %s, %s, %s; "
		+ "%s, %s; %s, %s, %s") % [
			str(expected_amounts), str(expected_cells), str(expected_later), str(expected_drops), str(flying), str(divided),
			str(amounts), str(cells), str(again), str(later), str(drop_facts), str(drops_divided), str(drop_amounts)]
	return H.result("size_rule_lone_refused_in_flight", ok, msg)


static func laid_lone_merge_above() -> LiquidState:
	## The scene of size_rule_lone_refused_at_merge_above, the lists
	## built: an 8x4 state with 77 particles at rest at the centres of
	## five cells of the floor row, as that test's comment places them.
	var s := L.state(8, 4)
	_crowd(s, 1, 2, 15)
	_at(s, 1, 2, H.MERCURY, 40_000, 2)
	_crowd(s, 2, 2, 14)
	_at(s, 2, 2, H.MERCURY, 40_000, 2)
	_crowd(s, 3, 2, 13)
	_at(s, 3, 2, H.MERCURY, 40_000, 2)
	var brine := _at(s, 3, 2, H.WATER, 40_000, 2)
	s.set_particle(brine, W_SOLUTE_A, H.IRON)
	_at(s, 4, 2, H.WATER, 300_000, 2)
	_crowd(s, 4, 2, 13)
	_at(s, 4, 2, H.MERCURY, 40_000, 2)
	_crowd(s, 5, 2, 14)
	_at(s, 5, 2, H.WATER, 0, 0)
	_at(s, 5, 2, H.MERCURY, 40_000, 2)
	LiqCellLists.run(s)
	return s


static func _test_lone_refused_at_merge_above() -> Dictionary:
	## S33's count: a lone particle is divided only while its cell, with
	## the divisions made in it at this boundary, holds fewer than
	## MERGE_ABOVE = 16 live particles, so that the cell holds at most 16
	## afterwards and the merge, which acts above 16, does not join the
	## halves again. An 8x4 state, run seed 1 at tick 2, five cells of
	## the floor row, every particle at rest at its cell's centre; "the
	## crowd" is waters of 70_000, one key, which nothing joins or
	## divides (_crowd):
	##   A = (1, 2) = 17: a crowd of 15 (indices 0 to 14) and a mercury
	##     of 40_000 (15): 16 live. 16 is not under 16: the mercury
	##     stays, and the cell changes nothing.
	##   B = (2, 2) = 18: a crowd of 14 (16 to 29) and a mercury of
	##     40_000 (30): 15 live. It divides, 20_000 and 20_000: 16 live.
	##   C = (3, 2) = 19: a crowd of 13 (31 to 43), a mercury of 40_000
	##     (44) and a water of 40_000 that carries the solute id IRON
	##     (45), another key: 15 live, two lone particles. The mercury,
	##     first in the list, divides at 15; the count with that division
	##     is 16 and the other stays at 40_000.
	##   D = (4, 2) = 20: a water of 300_000 (46), a crowd of 13 (47 to
	##     59) and a mercury of 40_000 (60): 15 live. The water, above
	##     SIZE_MAX_Q, divides by the size clause, 150_000 and 150_000: a
	##     division of another clause counts as one made, the count is
	##     16 and the mercury stays.
	##   E = (5, 2) = 21: a crowd of 14 (61 to 74), a dead water (75) and
	##     a mercury of 40_000 (76): 16 listed, 15 live. The dead one is
	##     not counted: the mercury divides.
	## 77 particles laid; the halves are the indices 77 (B's), 78 (C's),
	## 79 (D's water) and 80 (E's); live 81; each of the five cells then
	## holds exactly 16 live particles, and the 69 waters of the crowds
	## are 70_000 each. Break: test the count without the divisions made
	## here (C's second and D's mercury divide: 17 in the cell), let the
	## count reach MERGE_ABOVE (A's mercury divides: 17, the next
	## boundary's merge joins the halves and the walk divides them again,
	## at every boundary), or count the dead (E's stays).
	var s := laid_lone_merge_above()
	var divided := LiqMergeSplit.run(s, 2, 1)
	var amounts := _amounts(s)
	var at: Array[int] = [15, 30, 44, 45, 46, 60, 76, 77, 78, 79, 80]
	var picked := _picked(amounts, at)
	var halves_at: Array[int] = [77, 78, 79, 80]
	var cells := _picked(_cells(s), halves_at)
	var held: Array[int] = []
	for cell in range(17, 22):
		held.append(_live_in(s, cell))
	var crowd := amounts.count(70_000)
	var expected_picked: Array[int] = [40_000, 20_000, 20_000, 40_000, 150_000, 40_000, 20_000, 20_000, 20_000, 150_000, 20_000]
	var expected_cells: Array[int] = [18, 19, 20, 21]
	var expected_held: Array[int] = [16, 16, 16, 16, 16]
	var ok := (divided and s.live == 81 and picked == expected_picked and cells == expected_cells and held == expected_held
		and crowd == 69 and LiquidConstants.MERGE_ABOVE == 16)
	var msg := ("expected run to return true with 81 live, the amounts at %s = %s, the halves' cells %s, the live particles "
		+ "of the cells 17 to 21 %s and 69 of the crowd at 70000; got %s, live %d, %s, %s, %s, %d of the crowd") % [
			str(at), str(expected_picked), str(expected_cells), str(expected_held), str(divided), s.live, str(picked),
			str(cells), str(held), crowd]
	return H.result("size_rule_lone_refused_at_merge_above", ok, msg)


static func laid_lone_cap() -> LiquidState:
	## The scene of size_rule_lone_inside_the_cap_of_three, the lists
	## built: a 6x4 state whose cell (1, 2) holds three waters of 300_000
	## at the energies 10, 20 and 30 and then a mercury of 40_000 at
	## energy 8, and whose cell (2, 2) holds the mercury first and then
	## the three waters, all at rest at the centres.
	var s := L.state(6, 4)
	for k in range(3):
		_at(s, 1, 2, H.WATER, 300_000, 10 * (k + 1))
	_at(s, 1, 2, H.MERCURY, 40_000, 8)
	_at(s, 2, 2, H.MERCURY, 40_000, 8)
	for k in range(3):
		_at(s, 2, 2, H.WATER, 300_000, 10 * (k + 1))
	LiqCellLists.run(s)
	return s


static func _test_lone_inside_the_cap_of_three() -> Dictionary:
	## S33 counts in the split pass's cap: a cell divides at most
	## SPLIT_BELOW - 1 = 3 particles a boundary by the three clauses
	## together, so the pool's reserve and the device's cover stand. A
	## 6x4 state, run seed 1, three walks at the ticks 2, 3 and 4 with
	## the compaction and the lists between, two cells of the floor row:
	##   A = (1, 2) = 13: indices 0 to 2, three waters of 300_000, each
	##     above SIZE_MAX_Q, and index 3, a mercury of 40_000, alone of
	##     its key.
	##   B = (2, 2) = 14: index 4, the mercury, and indices 5 to 7, the
	##     three waters.
	## The first walk. A: the three waters divide, 150_000 and 150_000
	## (the halves 8, 9 and 10); the cap is met and the lone mercury
	## waits at 40_000. B: the mercury, first in the list, divides,
	## 20_000 and 20_000 (the half 11), the waters 5 and 6 divide (12 and
	## 13), and the cap is met: the water 7 waits at 300_000. Live 14.
	## The second walk. A's list is 0 to 3 and 8 to 10, seven live: the
	## waters of 150_000 are above the spawn amount in a cell of seven
	## and not above the size, so they stay; the mercury is alone and
	## divides (the half 14). B's list is 4 to 7 and 11 to 13: the water
	## 7 divides by its size (the half 15); the two mercuries of 20_000
	## have each other. Live 16.
	## The third walk returns false. Break: let S33 divide past the cap
	## (A's mercury divides at the first walk: four divisions in a cell,
	## past the reserve of three), or leave S33's divisions out of the
	## cap's count (B's water 7 divides at the first walk).
	var s := laid_lone_cap()
	var first := LiqMergeSplit.run(s, 2, 1)
	var first_amounts := _amounts(s)
	var first_cells := _cells(s)
	_next_boundary(s)
	var second := LiqMergeSplit.run(s, 3, 1)
	var second_amounts := _amounts(s)
	var second_cells := _cells(s)
	_next_boundary(s)
	var kept := s.particles.duplicate()
	var third := LiqMergeSplit.run(s, 4, 1)
	var h := 150_000
	var expected_first: Array[int] = [h, h, h, 40_000, 20_000, h, h, 300_000, h, h, h, 20_000, h, h]
	var expected_first_cells: Array[int] = [13, 13, 13, 13, 14, 14, 14, 14, 13, 13, 13, 14, 14, 14]
	var expected_second: Array[int] = [h, h, h, 20_000, 20_000, h, h, h, h, h, h, 20_000, h, h, 20_000, h]
	var expected_second_cells: Array[int] = [13, 13, 13, 13, 14, 14, 14, 14, 13, 13, 13, 14, 14, 14, 13, 14]
	var ok := (first and first_amounts == expected_first and first_cells == expected_first_cells
		and second and second_amounts == expected_second and second_cells == expected_second_cells
		and not third and s.particles == kept and s.live == 16)
	var msg := ("expected the first walk to return true with the amounts %s in the cells %s, the second true with %s in %s, "
		+ "the third false with nothing changed and 16 live; got %s, %s, %s; %s, %s, %s; %s, unchanged %s, live %d") % [
			str(expected_first), str(expected_first_cells), str(expected_second), str(expected_second_cells), str(first),
			str(first_amounts), str(first_cells), str(second), str(second_amounts), str(second_cells), str(third),
			str(s.particles == kept), s.live]
	return H.result("size_rule_lone_inside_the_cap_of_three", ok, msg)


static func laid_lone_pool(crowd: int) -> LiquidState:
	## The fixture of size_rule_lone_refused_without_a_free_slot, the
	## lists built: a 4x4 state, whose pool holds 256 slots, with `crowd`
	## waters of 70_000 in cell (1, 1) = 5 (_crowd), then a mercury of
	## 40_000 at energy 8 at the centre of cell (1, 2) = 9 and another at
	## the centre of cell (2, 2) = 10, both on the floor.
	var s := L.state(4, 4)
	_crowd(s, 1, 1, crowd)
	_at(s, 1, 2, H.MERCURY, 40_000, 8)
	_at(s, 2, 2, H.MERCURY, 40_000, 8)
	LiqCellLists.run(s)
	return s


static func free_last_of_lone_pool(s: LiquidState) -> void:
	## Case (c) of size_rule_lone_refused_without_a_free_slot, on
	## laid_lone_pool(254): the crowd's last particle, index 253, made
	## dead and compacted away, and the lists built again: one slot free.
	s.set_particle(253, W_AMOUNT, 0)
	LiqCompact.run(s)
	LiqCellLists.run(s)


static func _test_lone_refused_without_a_free_slot() -> Dictionary:
	## S33 needs a free slot, as every division does (R108): a division
	## appends a particle, so it happens only while the pool has a slot
	## left, in the walk's order; one that finds none changes nothing and
	## is tried again at a later boundary. laid_lone_pool, run seed 42 at
	## tick 3: the crowd in cell 5 holds every slot but those named and
	## is never joined or divided, and each of the cells 9 and 10 holds a
	## lone mercury of 40_000 that S33 would divide.
	## (a) the pool full: 254 in the crowd and the two mercuries, 256:
	##     run returns false and the buffer is word for word as it was.
	## (b) one slot free: 253 in the crowd, 255 laid. Cell 9, the lower
	##     index, takes the slot: its mercury (index 253) holds 20_000
	##     and the appended half (255, in cell 9) 20_000; cell 10's
	##     (254) keeps 40_000. run returns true, live 256.
	## (c) tried again once a slot is free: in (a)'s state the crowd's
	##     last particle is made dead and compacted away (live 255; the
	##     mercuries are now the indices 253 and 254) and the lists are
	##     rebuilt: run divides cell 9's mercury as in (b).
	## Break: divide a lone particle without asking the pool (live 258
	## in (a): the buffer grows past the device's), or give the one slot
	## to the higher cell.
	var full := laid_lone_pool(254)
	var before := full.particles.duplicate()
	var changed_full := LiqMergeSplit.run(full, 3, 42)
	var same := full.particles == before
	var full_live := full.live
	var one := laid_lone_pool(253)
	var changed_one := LiqMergeSplit.run(one, 3, 42)
	free_last_of_lone_pool(full)
	var changed_later := LiqMergeSplit.run(full, 3, 42)
	var got: Array[int] = [1 if changed_full else 0, full_live, 1 if changed_one else 0, one.live]
	if one.live == 256 and full.live == 256:
		got.append_array([one.particle(253, W_AMOUNT), one.particle(254, W_AMOUNT), one.particle(255, W_AMOUNT),
			one.cell_of_particle(255), 1 if changed_later else 0, full.particle(253, W_AMOUNT), full.particle(254, W_AMOUNT),
			full.particle(255, W_AMOUNT), full.cell_of_particle(255)])
	var expected: Array[int] = [0, 256, 1, 256, 20_000, 40_000, 20_000, 9, 1, 20_000, 40_000, 20_000, 9]
	var ok := got == expected and same
	var msg := ("expected [changed and live at the full pool; changed and live with one slot free, the amounts of cell 9's "
		+ "mercury, of cell 10's and of the appended half and its cell; changed once a slot was freed, the same three "
		+ "amounts and the half's cell] = %s with the full pool's buffer as it was; got %s, as it was %s") % [
			str(expected), str(got), str(same)]
	return H.result("size_rule_lone_refused_without_a_free_slot", ok, msg)


static func laid_lone_halves() -> LiquidState:
	## The scene of size_rule_lone_halves_not_joined_at_the_same_boundary,
	## the lists built: a 6x4 state whose cell (1, 2) holds a crowd of 14
	## and a mercury of 40_000 at energy 8, and whose cell (2, 2) holds a
	## crowd of 15, two waters of 30_000 at energy 1 and a mercury of
	## 40_000 at energy 8, all at rest at the centres.
	var s := L.state(6, 4)
	_crowd(s, 1, 2, 14)
	_at(s, 1, 2, H.MERCURY, 40_000, 8)
	_crowd(s, 2, 2, 15)
	for _k in range(2):
		_at(s, 2, 2, H.WATER, 30_000, 1)
	_at(s, 2, 2, H.MERCURY, 40_000, 8)
	LiqCellLists.run(s)
	return s


static func _test_lone_halves_not_joined_at_the_same_boundary() -> Dictionary:
	## Why S33 reads MERGE_ABOVE: the halves it makes are a pair the
	## merge would join (two of one key, 40_000 together, within the
	## spawn amount), so a lone particle is divided only where the cell
	## then holds at most 16 and the merge, which acts above 16, leaves
	## them; and a cell the merge acted in at this boundary holds 16 or
	## more when its split pass runs, so no lone particle of it divides
	## at the boundary that merged. A 6x4 state, run seed 1, three walks
	## at the ticks 2, 3 and 4, two cells of the floor row:
	##   A = (1, 2) = 13: a crowd of 14 (indices 0 to 13) and index 14, a
	##     mercury of 40_000 at energy 8: 15 live.
	##   B = (2, 2) = 14: a crowd of 15 (15 to 29), two waters of 30_000
	##     at energy 1 (30 and 31) and index 32, a mercury of 40_000: 18
	##     live.
	## The first walk. A: the mercury divides, 20_000 at energy 4 and the
	## half (index 33) 20_000 at energy 4; the cell holds 16 and both
	## halves stand when the walk ends. B: above 16, so the merge takes
	## its lowest pair within the spawn amount: index 15 (70_000) with
	## index 30 (100_000 together), then, 17 being left, index 15 with
	## index 31 (130_000, within 131_072); 16 are left and the merge
	## ends. The split pass reads 16: 130_000 is not above the spawn
	## amount, and the lone mercury, at a count that is not under 16,
	## stays at 40_000. run returns true; live 34.
	## The second walk, after the compaction (the dead 30 and 31 go: the
	## mercury of B is now index 30 and A's half index 31; live 32). A
	## holds 16: neither half is a sliver, so the mend leaves them; the
	## cell is not above 16, so the merge does; each has the other, so
	## nothing divides. B holds 16 and its mercury stays. run returns
	## false and the buffer is as it was.
	## The third walk, with one water of 70_000 more laid in A (index 32;
	## 17 live): the merge acts, and the only pair of one key within the
	## spawn amount is the two halves: index 14 holds 40_000 again, at
	## energy 8, half an offset (4096) from the centre on the axis the
	## first walk drew for cell 13, and index 31 is dead. 16 are left:
	## the mercury, alone again, is not divided. run returns true. That
	## join is what the count's bound keeps a division from. Break: let
	## the count reach MERGE_ABOVE (B's mercury divides at the first
	## walk), or call the halves slivers (the second walk joins A's).
	var s := laid_lone_halves()
	var first := LiqMergeSplit.run(s, 2, 1)
	var at: Array[int] = [14, 15, 30, 31, 32, 33]
	var first_picked := _picked(_amounts(s), at)
	var first_held: Array[int] = [s.live, _live_in(s, 13), _live_in(s, 14)]
	_next_boundary(s)
	var kept := s.particles.duplicate()
	var second := LiqMergeSplit.run(s, 3, 1)
	var second_same := s.particles == kept
	var second_live := s.live
	_at(s, 1, 2, H.WATER, 70_000, 1)
	LiqCellLists.run(s)
	var third := LiqMergeSplit.run(s, 4, 1)
	var axis := FixedMath.hash32(1, 2, 13, SALT) & 1
	var third_got: Array[int] = [s.particle(14, W_AMOUNT), s.particle(14, W_ENERGY), s.particle(31, W_AMOUNT),
		s.particle(14, W_POS_X) - POS_ONE - HALF, s.particle(14, W_POS_Y) - 2 * POS_ONE - HALF, _live_in(s, 13), s.live]
	var expected_first: Array[int] = [20_000, 130_000, 0, 0, 40_000, 20_000]
	var expected_third: Array[int] = [40_000, 8, 0, 4096 if axis == 0 else 0, 4096 if axis == 1 else 0, 16, 33]
	var ok := (first and first_picked == expected_first and first_held == [34, 16, 16]
		and not second and second_same and second_live == 32 and third and third_got == expected_third)
	var msg := ("expected the first walk to return true with the amounts at %s = %s and [live, the live particles of cell 13 "
		+ "and of cell 14] [34, 16, 16]; the second to return false with 32 live and nothing changed; the third, with a "
		+ "seventeenth particle in cell 13, to return true with [the amount and energy of 14, the amount of 31, 14's "
		+ "offset from the centre on x and on y, the live particles of cell 13, live] %s; got %s, %s, %s; %s, live %d, "
		+ "unchanged %s; %s, %s") % [
			str(at), str(expected_first), str(expected_third), str(first), str(first_picked), str(first_held), str(second),
			second_live, str(second_same), str(third), str(third_got)]
	return H.result("size_rule_lone_halves_not_joined_at_the_same_boundary", ok, msg)


static func laid_lone_counts() -> LiquidState:
	## The scene of size_rule_lone_counts, the lists built: a 10x5 state
	## with 36 particles at rest at the centres of fifteen cells, seven
	## of the floor row y = 3 and eight of the row y = 1, over the empty
	## row y = 2, as that test's comment places them.
	var s := L.state(10, 5)
	_at(s, 1, 3, H.WATER, 40_000, 2)
	_at(s, 2, 3, H.MERCURY, 50_000, 2)
	_at(s, 3, 3, H.WATER, 300_000, 2)
	_of(s, 4, 3, H.STEAM, GAS, 40_000, 2)
	for _k in range(2):
		_at(s, 5, 3, H.WATER, 40_000, 2)
	_at(s, 6, 3, H.WATER, 2 * SIZE_MIN - 1, 2)
	_at(s, 7, 3, H.WATER, 140_000, 2)
	_at(s, 1, 1, H.WATER, 40_000, 2)
	_at(s, 2, 1, H.MERCURY, 40_000, 2)
	_at(s, 2, 1, H.WATER, 40_000, 2)
	_of(s, 3, 1, H.STEAM, GAS, 40_000, 2)
	_at(s, 4, 1, H.WATER, 2 * SIZE_MIN - 1, 2)
	for _k in range(2):
		_at(s, 5, 1, H.WATER, 40_000, 2)
	_at(s, 6, 1, H.WATER, 300_000, 2)
	_crowd(s, 7, 1, 15)
	_at(s, 7, 1, H.MERCURY, 40_000, 2)
	for _k in range(3):
		_at(s, 8, 1, H.WATER, 300_000, 2)
	_at(s, 8, 1, H.MERCURY, 40_000, 2)
	LiqCellLists.run(s)
	return s


static func _test_lone_counts() -> Dictionary:
	## S33's two counts, for a probe (LiqSettleTally.lone_splits and
	## lone_flight, fed through LiqMergeSplit.run's tally): the divisions
	## S33 makes, and the particles the flight test alone refuses: every
	## other condition of S33 met (two slivers, the count under
	## MERGE_ABOVE, liquid, alone of its key), inside the cap and with a
	## free slot, and in flight. A 10x5 state, the fields all 0, run seed
	## 1 at tick 2; the row y = 3 stands on the floor (not in flight),
	## the row y = 1 over the empty open row y = 2 (in flight).
	## On the floor, the cells (1, 3) to (7, 3):
	##   index 0, a water of 40_000, alone: S33 divides it. One.
	##   index 1, a mercury of 50_000, alone: S33 divides it. Two.
	##   index 2, a water of 300_000: the size clause divides it; that
	##     division is not S33's.
	##   index 3, steam of 40_000: refused by its kind.
	##   indices 4 and 5, two waters of 40_000: refused, each has the
	##     other.
	##   index 6, a water of 32_767: refused, under two slivers.
	##   index 7, a water of 140_000, alone in a cell under SPLIT_BELOW:
	##     the clause in force divides it; not S33's.
	## In flight, the cells (1, 1) to (8, 1):
	##   index 8, a water of 40_000, alone: the flight test refuses. One.
	##   indices 9 and 10, a mercury and a water of 40_000 in one cell,
	##     each alone of its key: the flight test refuses both. Three.
	##   index 11, steam of 40_000: refused by its kind before the
	##     flight test is asked: not counted.
	##   index 12, a water of 32_767: under two slivers: not counted.
	##   indices 13 and 14, two waters of 40_000: not alone: not counted.
	##   index 15, a water of 300_000: the size clause divides it, in
	##     flight or not (the flight test is S33's alone).
	##   indices 16 to 30, a crowd of 15, and index 31, a mercury of
	##     40_000: 16 live, the count's bound refuses: not counted.
	##   indices 32 to 34, three waters of 300_000, and index 35, a
	##     mercury of 40_000: the three divide by their size, the cap is
	##     met and the mercury is never asked: not counted.
	## So lone_splits is 2 and lone_flight 3. Eight divisions in all, the
	## halves appended in the walk's order (the cells of the row y = 1
	## first): index 36 (of 15), 37 to 39 (of 32 to 34), 40 (of 0), 41
	## (of 1), 42 (of 2) and 43 (of 7); live 44. A walk handed no tally
	## leaves the same buffer: the counts feed no law. Break: count a
	## flight refusal before the other conditions are met (4 to 7),
	## count every division of the pass as S33's (8), count a division
	## that found the flight test refusing, or leave either count out.
	var s := laid_lone_counts()
	var tally := LiqSettleTally.new()
	var divided := LiqMergeSplit.run(s, 2, 1, tally)
	var plain := laid_lone_counts()
	var plain_divided := LiqMergeSplit.run(plain, 2, 1)
	var amounts := _amounts(s)
	var at: Array[int] = [0, 1, 2, 7, 8, 9, 10, 15, 31, 35, 36, 37, 38, 39, 40, 41, 42, 43]
	var picked := _picked(amounts, at)
	var counts: Array[int] = [tally.lone_splits, tally.lone_flight]
	var flying := _flights(laid_lone_counts(), 36)
	var expected_picked: Array[int] = [20_000, 25_000, 150_000, 70_000, 40_000, 40_000, 40_000, 150_000, 40_000, 40_000,
		150_000, 150_000, 150_000, 150_000, 20_000, 25_000, 150_000, 70_000]
	var ok := (divided and plain_divided and counts == [2, 3] and s.live == 44 and picked == expected_picked
		and s.particles == plain.particles and flying.count(true) == 28 and flying.slice(0, 8).count(true) == 0)
	var msg := ("expected run to return true with [lone_splits, lone_flight] = [2, 3], 44 live, the amounts at %s = %s, the "
		+ "same buffer from a walk handed no tally, and the 8 particles of the floor row not in flight with the other 28 "
		+ "in flight; got %s, %s, live %d, %s, the same buffer %s, in flight %d of 36 and %d of the first 8") % [
			str(at), str(expected_picked), str(divided), str(counts), s.live, str(picked), str(s.particles == plain.particles),
			flying.count(true), flying.slice(0, 8).count(true)]
	return H.result("size_rule_lone_counts", ok, msg)
