class_name TestLiquidSizeRule
extends RefCounted
## Unit tests for the size rule at the tick boundary (settling design
## 2026-11-23, 6.11, the author's law under the controller's call C4;
## plan Task 10; ruling R188): LiqMergeSplit.run_sized, the boundary's
## walk with the rule, standalone beside the walk in force
## (LiqMergeSplit.run), which no test here changes. Per cell, in the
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
##     force); at most SPLIT_BELOW - 1 = 3 splits a cell a boundary.
## The rule moves nothing between cells, and a mend or a division wakes
## the solver as a merge or a split does (R29: run_sized returns it).
## Every expected quantum is derived by hand in its test's comment
## (exact T1) but a split's axis, which FixedMath.hash32 fixes (P2) and
## the test derives through the same hash. The states are a few cells of
## a walled LiquidState (LiquidTestHelpers.state) laid by hand, the
## lists built by LiqCellLists and the stage run by hand; the states of
## the tests in force are their suites' own builders (TestLiquidBoundary,
## TestLiquidPool). The credit's mean and copy are TestLiquidBoundary's
## (credit_merge_and_mend_mean and its neighbours).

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
const W_CARRY_X := LiquidConstants.W_CARRY_X
const W_CARRY_Y := LiquidConstants.W_CARRY_Y
## The largest sliver, a quantum under SIZE_MIN_Q, and seven of it: the
## two sum to 131_064 = 8 * 16_383, so their weighted mean is (7 * p + q)
## / 8 exactly.
const SLIVER := 16_383
const SEVEN := 114_681


static func run_tests() -> Array:
	return [
		_test_mend_partner_and_ceiling(),
		_test_division_edge(),
		_test_cap_of_three(),
		_test_whole_cell_in_two_boundaries(),
		_test_mend_merge_split_in_one_cell(),
		_test_clause_in_force_counts_after_the_mend(),
		_test_moves_nothing_between_cells(),
		_test_walk_in_force_within(),
		_test_walk_in_force_departs(),
		_test_returns_reshaped(),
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
	## state with 47 particles in eight cells, as that test's comment
	## places them.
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
	_at(s, 3, 2, H.MERCURY, 100_000, 1)
	var other := _at(s, 3, 2, H.WATER, 100_000, 1)
	s.set_particle(other, W_SOLUTE_A, H.IRON)
	s.set_particle(other, W_SOLUTE_AMT_A, 5)
	_at(s, 4, 2, H.WATER, 240_000, 5)
	_at(s, 4, 2, H.WATER, 10_000, 1)
	_at(s, 4, 2, H.WATER, 12_000, 2)
	_at(s, 4, 2, H.WATER, 5000, 4)
	for _k in range(2):
		_at(s, 4, 2, H.MERCURY, 30_000, 1)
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
	##     spawn amount (70_000 + 70_000 = 140_000). The walk in force on
	##     this cell joins 8 and 9 instead (86_383, the merge's lowest
	##     pair within the spawn amount) and leaves the seven other
	##     cells as they are: the control, on the same state.
	##   D = (4, 1) = 10: water 100_000 and water 16_384. 16_384 is no
	##     sliver: nothing.
	##   E = (1, 2) = 13: water 245_762, water 16_383 and two mercuries of
	##     30_000 (four in the cell, so the clause in force splits
	##     nothing). 245_762 + 16_383 = 262_145, a quantum past
	##     SIZE_MAX_Q: no partner, nothing.
	##   F = (2, 2) = 14: water 245_761 at energy 7 (index 33), water
	##     16_383 at energy 2 (34) and three mercuries. The sum is exactly
	##     262_144: 33 holds 262_144 at energy 9, 34 is dead; four are
	##     left and 262_144 is not above SIZE_MAX_Q, so nothing splits.
	##   G = (3, 2) = 15: water 16_383, mercury 100_000 and water 100_000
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
	## Every particle but 0 and 1 stands at its cell's centre at rest, so
	## its means are that place and 0. run_sized returns true and sets the
	## changed flag; live stays 47 (compaction is the apply's next stage).
	## The whole buffer is as derived, word for word. Break: gate the mend
	## by the cell's count (A, B, F and H stay; C joins 8 and 9), hold a
	## partner's sum to the spawn amount (C, F and H stay), test the sum
	## strictly (F stays) or let it pass the size (E joins: 262_145), call
	## 16_384 a sliver (D joins), join across keys (B's sliver takes the
	## mercury; G joins), take the last or the smallest partner (B's
	## sliver takes 6), join into the sliver's index (A's index 1 holds
	## the sum), mend one sliver a cell (H's 43 stays), take the slivers
	## from the last (H's 41 holds 257_000 and 42 stays), or floor the
	## velocity's mean (-2).
	var s := laid_mend()
	var before := s.particles.duplicate()
	s.changed[s.flag] = 0
	var mended := LiqMergeSplit.run_sized(s, 0, 1)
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
	var in_force := laid_mend()
	var merged := LiqMergeSplit.run(in_force, 0, 1)
	var control := _patched(before, [[8, W_AMOUNT, 86_383], [8, W_ENERGY, 4]] + _dead(9, 9))
	var facts: Array[int] = [s.live, s.changed[s.flag], SIZE_MIN - SLIVER, SEVEN - 7 * SLIVER, SEVEN + SLIVER]
	var ok := (mended and s.particles == expected and facts == [47, 1, 1, 0, 131_064]
		and merged and in_force.particles == control)
	var msg := ("expected run_sized to return true and leave the buffer as derived (the amounts %s), with [live, the flag, "
		+ "SIZE_MIN_Q less the sliver, 114_681 less seven slivers, the two together] = [47, 1, 1, 0, 131064], and the walk in "
		+ "force on the same state to join 8 and 9 alone; got returned %s, as derived %s (the amounts %s), %s, the walk in "
		+ "force returned %s and as derived %s") % [
			str(_amounts_of(expected)), str(mended), str(s.particles == expected), str(_amounts(s)), str(facts), str(merged),
			str(in_force.particles == control)]
	return H.result("size_mend_partner_and_ceiling", ok, msg)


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
	## cell). run_sized returns true; live 5. The next boundary's walk
	## returns false and changes nothing: five in the cell, and 131_073,
	## though above the spawn amount, is not above the size. The walk in
	## force on the first state returns false: a cell of four splits
	## nothing. Break: gate the size clause by SPLIT_BELOW (nothing
	## splits), split from 262_144 (index 0 splits), give the half the odd
	## quantum (131_072 and 131_073), or split a half again where the
	## cell holds four or more.
	var s := laid_edge()
	var before := s.particles.duplicate()
	var split := LiqMergeSplit.run_sized(s, 2, 1)
	var axis := FixedMath.hash32(1, 2, 6, SALT) & 1
	var expected := _patched(before, [[1, W_AMOUNT, 131_073], [1, W_ENERGY, 501], [1, W_SOLUTE_AMT_A, 6]])
	expected.append_array(PackedInt32Array([
		POS_ONE + 1000 + (OFFSET if axis == 0 else 0), POS_ONE + 2000 + (OFFSET if axis == 1 else 0),
		3, -4, H.WATER, LIQUID, 131_072, 500, H.IRON, 5, 0, 0, 5, -6, 0, 0,
	]))
	var first_ok := split and s.particles == expected and s.live == 5
	var got := _amounts(s)
	_next_boundary(s)
	var again := LiqMergeSplit.run_sized(s, 3, 1)
	var in_force := laid_edge()
	var in_force_split := LiqMergeSplit.run(in_force, 2, 1)
	var ok := first_ok and not again and s.particles == expected and not in_force_split and in_force.particles == before
	var msg := ("expected run_sized to return true and leave the amounts [262144, 131073, 70000, 70000, 131072] with the "
		+ "buffer as derived (the half's words %s), the next walk to return false and change nothing, and the walk in force "
		+ "to return false and change nothing; got returned %s, the amounts %s, as derived %s, the half %s, the next walk "
		+ "returned %s and unchanged %s, the walk in force returned %s and unchanged %s") % [
			str(expected.slice(4 * WORDS)), str(split), str(got), str(first_ok), str(_words_of(s, 4)), str(again),
			str(s.particles == expected), str(in_force_split), str(in_force.particles == before)]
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
	var first := LiqMergeSplit.run_sized(s, 2, 1)
	var first_amounts := _amounts(s)
	var first_energies := _energies(s)
	_next_boundary(s)
	var second := LiqMergeSplit.run_sized(s, 3, 1)
	var second_amounts := _amounts(s)
	var second_energies := _energies(s)
	var second_cells := _cells(s)
	_next_boundary(s)
	var kept := s.particles.duplicate()
	var third := LiqMergeSplit.run_sized(s, 4, 1)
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
	## walk's axis from the centre, at most 16_384 past it. The walk in
	## force on the same state leaves B's particle whole at both
	## boundaries (it divides A's, by the clause in force alone). Break:
	## gate the size clause by SPLIT_BELOW (B keeps a particle of a
	## cell), or split a half again in the walk that made it (A holds
	## four after the first walk).
	var s := laid_whole()
	var first := LiqMergeSplit.run_sized(s, 2, 1)
	var first_amounts := _amounts(s)
	_next_boundary(s)
	var second := LiqMergeSplit.run_sized(s, 3, 1)
	var second_amounts := _amounts(s)
	var second_energies := _energies(s)
	var second_cells := _cells(s)
	_next_boundary(s)
	var third := LiqMergeSplit.run_sized(s, 4, 1)
	var in_force := laid_whole()
	LiqMergeSplit.run(in_force, 2, 1)
	_next_boundary(in_force)
	LiqMergeSplit.run(in_force, 3, 1)
	var half := FRAC_ONE / 2
	var q := SIZE_MAX
	var expected_first: Array[int] = [half, half, 20_000, 20_000, 20_000, half, half]
	var expected_second: Array[int] = [q, q, 20_000, 20_000, 20_000, q, q, q, q, q, q]
	var expected_energies: Array[int] = [251, 251, 1, 1, 1, 251, 251, 251, 250, 251, 250]
	var expected_cells: Array[int] = [6, 7, 7, 7, 7, 6, 7, 6, 6, 7, 7]
	var expected_in_force: Array[int] = [q, FRAC_ONE, 20_000, 20_000, 20_000, q, q, q]
	var ok := (first and first_amounts == expected_first and second and second_amounts == expected_second
		and second_energies == expected_energies and second_cells == expected_cells and not third and s.live == 11
		and _amounts(in_force) == expected_in_force)
	var msg := ("expected the first walk true with the amounts %s, the second true with %s, the energies %s and the cells %s, "
		+ "the third false and 11 live, and the walk in force's two walks leaving %s; got %s, %s; %s, %s, %s, %s; %s, live %d; "
		+ "%s") % [
			str(expected_first), str(expected_second), str(expected_energies), str(expected_cells), str(expected_in_force),
			str(first), str(first_amounts), str(second), str(second_amounts), str(second_energies), str(second_cells), str(third),
			s.live, str(_amounts(in_force))]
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
	## run_sized returns true; live 20, seventeen of them live in the
	## cell; the buffer is as derived, word for word. The order shows in
	## two places. Merged first, the sliver's lowest pair within the spawn
	## amount is index 3: 1 takes 3, 4 and 5 and holds 70_000, and 2
	## keeps 125_000, which is what the walk in force leaves (the control,
	## on the same state: it then splits nothing, the cell holding
	## sixteen). Split first, index 0 holds 150_000 and is the sliver's
	## lowest-index partner: it holds 160_000 and index 1 is dead. The
	## merge and the split read nothing of each other's: a merged
	## particle is within the spawn amount and the merge leaves sixteen,
	## so neither clause takes it, and a half joins no list of this walk.
	## Break: merge before the mend, split before the mend, or leave any
	## of the three out.
	var s := laid_three_acts()
	var before := s.particles.duplicate()
	var reshaped := LiqMergeSplit.run_sized(s, 2, 1)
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
	var in_force := laid_three_acts()
	var merged := LiqMergeSplit.run(in_force, 2, 1)
	var control := _patched(before, [[1, W_AMOUNT, 70_000], [1, W_ENERGY, 1 + 3 + 4 + 5]] + _dead(3, 5))
	var counts: Array[int] = [s.live, _live_in(s, 6), in_force.live, _live_in(in_force, 6)]
	var ok := reshaped and s.particles == expected and merged and in_force.particles == control and counts == [20, 17, 19, 16]
	var msg := ("expected run_sized to return true and leave the amounts %s with the buffer as derived, the walk in force to "
		+ "leave %s, and [live, the cell's live count] of the two = [20, 17, 19, 16]; got returned %s, %s, as derived %s; the "
		+ "walk in force returned %s, %s, as derived %s; %s") % [
			str(_amounts_of(expected)), str(_amounts_of(control)), str(reshaped), str(_amounts(s)), str(s.particles == expected),
			str(merged), str(_amounts(in_force)), str(in_force.particles == control), str(counts)]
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
	## run_sized returns true; live 10; the buffer is as derived, word
	## for word. The walk in force returns false on the same state and
	## changes nothing (cells of four and of five, neither above
	## MERGE_ABOVE nor under SPLIT_BELOW). The count after the merge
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
	var reshaped := LiqMergeSplit.run_sized(s, 2, 1)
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
	var in_force := laid_count_after_mend()
	var in_force_reshaped := LiqMergeSplit.run(in_force, 2, 1)
	var counts: Array[int] = [s.live, _live_in(s, 6), _live_in(s, 7), in_force.live]
	var ok := (reshaped and s.particles == expected and counts == [10, 4, 4, 9]
		and not in_force_reshaped and in_force.particles == before)
	var msg := ("expected run_sized to return true and leave the amounts %s with the buffer as derived, [live, the two cells' "
		+ "live counts, live under the walk in force] = [10, 4, 4, 9], and the walk in force to return false and change "
		+ "nothing; got returned %s, the amounts %s, as derived %s, %s, the walk in force returned %s and unchanged %s") % [
			str(_amounts_of(expected)), str(reshaped), str(_amounts(s)), str(s.particles == expected), str(counts),
			str(in_force_reshaped), str(in_force.particles == before)]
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
	var reshaped := LiqMergeSplit.run_sized(s, 2, 1)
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
	var msg := ("expected run_sized to return true, the key rows %s before and after, the amounts %s, the cells %s (the first "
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
	## The walk in force stands within the sized walk (ruling R188, which
	## narrows the plan's line to design 6.11): on a state that holds no
	## sliver with a partner and no particle above SIZE_MAX_Q that the
	## clause in force would leave, the mend finds nothing, the merge is
	## the merge in force and the split pass makes the splits of the
	## clause in force, so run_sized leaves what run leaves. Held on the
	## states of seven tests in force, each from its test's own builder,
	## walked at that test's ticks and seed, the compaction and the lists
	## between two walks: after every walk the two buffers, live counts
	## and changed words are equal and the two returns are equal. Why
	## each agrees:
	##   - merge_above_merges_lowest_pair: every particle is 65_536.
	##   - merge_no_pair_within_spawn_amount_changes_nothing: 65_537,
	##     65_536 and, in the cell of three keys, 32_761; none under
	##     16_384.
	##   - merge_cell_of_a_cell_ends_with_sixteen: 32_768; 61_680 and
	##     61_696; 65_536 and 65_537.
	##   - merge_count_a_neighbours_half_stays_in_its_cell (R91): 30_000,
	##     and 262_144 alone in its cell, which is not above the size and
	##     which the clause in force halves.
	##   - split_below_halves: 131_072 and 131_073 are under the size;
	##     300_001 and 262_146 are above it, each alone in its cell,
	##     where the clause in force splits it once as the size clause
	##     does, and each particle is considered once; at the second walk
	##     no particle is above 150_001.
	##   - split_half_stays_in_its_cell (R91): 262_144, each alone.
	##   - pool_split_waits_for_a_free_slot (R108): the crowd is 70_000;
	##     the particles of 300_000 are above the size, alone in a cell
	##     or two in one, where the clause in force splits each as well,
	##     and a split that finds no free slot happens under neither
	##     clause (the full pool returns false from both walks).
	## The returns are the tests' in force, so that no row is two walks
	## that do nothing by mistake: [true, false], false, true, false,
	## true, true, false, [true, false], true, [true, true], true, false,
	## true, true, true. Two tests in force lay slivers beside partners
	## and a third three particles above the size in one cell: on those
	## the walks part, and size_walk_in_force_departs pins what each
	## leaves. Break: mend or divide where the rule is silent, change a
	## word of the merge or of the clause in force, or miss a wake.
	var in_force := within_states()
	var sized := within_states()
	var returns: Array = []
	var differing := PackedStringArray()
	for k in range(in_force.size()):
		var row: Array = in_force[k]
		var sized_row: Array = sized[k]
		var a: LiquidState = row[1]
		var b: LiquidState = sized_row[1]
		var ticks: Array = row[2]
		var run_seed: int = row[3]
		var of_state: Array = []
		for step in range(ticks.size()):
			var tick: int = ticks[step]
			if step > 0:
				_next_boundary(a)
				_next_boundary(b)
			a.changed[a.flag] = 0
			b.changed[b.flag] = 0
			var returned := LiqMergeSplit.run(a, tick, run_seed)
			var returned_sized := LiqMergeSplit.run_sized(b, tick, run_seed)
			of_state.append(returned)
			if returned != returned_sized or a.particles != b.particles or a.live != b.live or a.changed != b.changed:
				differing.append("%s, walk %d" % [str(row[0]), step])
		returns.append(of_state)
	var expected: Array = [[true, false], [false], [true], [false], [true], [true], [false], [true, false], [true], [true, true],
		[true], [false], [true], [true], [true]]
	var ok := differing.is_empty() and returns == expected
	var msg := "expected run_sized to leave what run leaves on every state and walk, the returns %s; got the returns %s, differing %s" % [
		str(expected), str(returns), str(differing)]
	return H.result("size_walk_in_force_within", ok, msg)


static func _departs_mends() -> Array:
	## The first state of size_walk_in_force_departs: the pins [the
	## amounts of 0, 1, 2, 3, 17, 18, 20, 34, 36, 51, 52, 53 and 54; the
	## live counts of the cells 7, 8, 9 and 10; live] under the walk in
	## force and under the sized walk, then whether the sized walk's
	## buffer is word for word as derived, and its return.
	var slots: Array[int] = [0, 1, 2, 3, 17, 18, 20, 34, 36, 51, 52, 53, 54]
	var pins: Array = []
	var as_derived := false
	var returned := false
	for sized: bool in [false, true]:
		var s := TestLiquidBoundary.laid_merge_mends()
		var before := s.particles.duplicate()
		LiqCellLists.run(s)
		var reshaped := LiqMergeSplit.run_sized(s, 0, 1) if sized else LiqMergeSplit.run(s, 0, 1)
		var pin: Array[int] = []
		for i in slots:
			pin.append(s.particle(i, W_AMOUNT))
		for cell: int in [7, 8, 9, 10]:
			pin.append(_live_in(s, cell))
		pin.append(s.live)
		pins.append(pin)
		if sized:
			returned = reshaped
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
			as_derived = s.particles == expected
	return [pins[0], pins[1], as_derived, returned]


static func _departs_dead_slot(sized: bool) -> Array[int]:
	## The second state of size_walk_in_force_departs, the pins of
	## pool_dead_slot_is_in_use in its own order: [reshaped, live, the
	## dead slots, index 0's amount, the candidate's; live after the
	## compaction; reshaped, live, the candidate's amount, its half's and
	## the half's cell after the next walk], with index 0's energy after
	## the first walk at the end.
	var s := TestLiquidPool.laid_dead_slot()
	var first := LiqMergeSplit.run_sized(s, 3, 42) if sized else LiqMergeSplit.run(s, 3, 42)
	var dead := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) == 0:
			dead += 1
	var got: Array[int] = [1 if first else 0, s.live, dead, s.particle(0, W_AMOUNT), s.particle(255, W_AMOUNT)]
	var energy := s.particle(0, W_ENERGY)
	_next_boundary(s)
	var candidate := s.live - 1
	got.append(s.live)
	var second := LiqMergeSplit.run_sized(s, 3, 42) if sized else LiqMergeSplit.run(s, 3, 42)
	got.append_array([1 if second else 0, s.live, s.particle(candidate, W_AMOUNT), s.particle(s.live - 1, W_AMOUNT),
		s.cell_of_particle(s.live - 1), energy])
	return got


static func _departs_once_each(sized: bool) -> Array[int]:
	## The third state of size_walk_in_force_departs, the pins of
	## pool_split_once_each: the particles one walk appends in a cell of
	## one, two and three particles of 300_000 and on the grid of two a
	## cell; then, for the cell of three, live, the number of particles
	## at 150_000 and at energy 1500, and the number standing in cell 5.
	var got: Array[int] = []
	for n: int in [1, 2, 3]:
		var s := TestLiquidPool.laid_once_each(n)
		if sized:
			LiqMergeSplit.run_sized(s, 3, 42)
		else:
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
	if sized:
		LiqMergeSplit.run_sized(all, 3, 42)
	else:
		LiqMergeSplit.run(all, 3, 42)
	got.insert(3, all.live - 32)
	return got


static func _test_walk_in_force_departs() -> Dictionary:
	## Where the sized walk parts from the walk in force (ruling R188):
	## three tests in force lay states on which design 6.11 acts, and the
	## figures below are what run_sized leaves on them, each beside the
	## walk in force's own (the pins of those tests), both taken here on
	## the tests' own builders. They are the figures those three tests
	## take when the walks are folded (plan Task 14).
	##
	## 1. merge_mends_up_to_spawn_amount's state, one walk at tick 0 with
	## run seed 1. Every cell holds slivers of 7500 (A one of 15_000 too)
	## beside particles of their key, and the mend joins each sliver to
	## its cell's lowest index while the sum is within 262_144, which it
	## is throughout; the walk in force joins pairs within 131_072 until
	## sixteen are left.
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
	##     125_000. Three live. In force: 0 and 1 keep every word, 2
	##     takes 3 (22_500), sixteen live.
	##   B = 8: index 17 of 125_000 at energy 300, 18 of 62_500, 19 of
	##     75_000, 20 of 68_572, and 21 to 33, thirteen of 7500 at energy
	##     1. Index 17 takes the thirteen: 222_500 at energy 313. Four
	##     live, and none above the size: nothing splits. In force: 18
	##     takes 20 (131_072), sixteen live.
	##   C = 9: index 34 of 65_536 at energy 1, 35 of 65_537, 36 of
	##     65_536, and 37 to 50, fourteen of 7500 at energy 1. Index 34
	##     takes the fourteen: 170_536 at energy 15. Three are left, so
	##     the clause in force halves it: 85_268 at energy 8, and the
	##     half, index 70, 85_268 at energy 7. Four live. In force: 34
	##     takes 36 (131_072), sixteen live.
	##   D = 10: indices 51 and 52 of 62_500 at energy 1 and 53 to 68,
	##     sixteen of 7500 at energy 1. Index 51 takes the sixteen:
	##     182_500 at energy 17; two are left and it is halved: 91_250 at
	##     energy 9, and the half, index 71, 91_250 at energy 8. Three
	##     live. In force: 51 takes 52 (125_000) and 53 takes 54
	##     (15_000), sixteen live.
	## The pins [the amounts of 0, 1, 2, 3, 17, 18, 20, 34, 36, 51, 52,
	## 53, 54; the four cells' live counts; live]: in force [125_000,
	## 125_000, 22_500, 0, 125_000, 131_072, 0, 131_072, 0, 125_000, 0,
	## 15_000, 0; 16, 16, 16, 16; 69], sized [122_500, 125_000, 0, 0,
	## 222_500, 62_500, 68_572, 85_268, 65_536, 91_250, 62_500, 0, 0; 3,
	## 4, 4, 3; 72]; and the sized walk's whole buffer is as derived, the
	## three halves' places through the hash (the cells 7, 9 and 10; each
	## forward, the particles standing near their cells' middles).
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
	## its half's, the half's cell] and index 0's energy: in force [1,
	## 256, 4, 10_000, 300_000, 252, 1, 253, 150_000, 150_000, 9] and
	## 100, sized [1, 256, 19, 40_000, 300_000, 237, 1, 238, 150_000,
	## 150_000, 9] and 400. Ruling R108's claim stands under both.
	##
	## 3. pool_split_once_each's states (R123), one walk at tick 3 with
	## run seed 42: a cell of one, two and three waters of 300_000 at
	## energy 3000, and the grid of two a cell. Each is above the size,
	## so the size clause splits every one, up to the cap of three: the
	## walk appends [1, 2, 3, 32], where the walk in force appends [1,
	## 2, 1, 32] (its cell of three holds four after the first split and
	## stops). The cell of three ends with six of 150_000 at energy 1500,
	## all in cell 5. The reserve of three a cell is now the walk's most,
	## and no longer a bound it stays under.
	##
	## Break: a mend gated by the cell's count, either one that leaves a
	## cell above MERGE_ABOVE to the merge (the cells A to D and cell 5
	## read the walk in force's figures) or one that stops at sixteen as
	## the merge does (they end at sixteen: A's index 0 at 140_000, cell
	## 5's at 10_000); or a size clause gated by SPLIT_BELOW (the cell of
	## three appends 1). A mend that acts only above MERGE_ABOVE, and
	## then in full, is not this test's: every cell here is above it
	## (size_mend_partner_and_ceiling's cells of two and five are).
	var mends := _departs_mends()
	var mends_in_force: Array[int] = [125_000, 125_000, 22_500, 0, 125_000, SPAWN, 0, SPAWN, 0, 125_000, 0, 15_000, 0, 16, 16, 16, 16, 69]
	var mends_sized: Array[int] = [122_500, 125_000, 0, 0, 222_500, 62_500, 68_572, 85_268, 65_536, 91_250, 62_500, 0, 0, 3, 4, 4, 3, 72]
	var dead_in_force: Array[int] = [1, 256, 4, 10_000, 300_000, 252, 1, 253, 150_000, 150_000, 9, 100]
	var dead_sized: Array[int] = [1, 256, 19, 40_000, 300_000, 237, 1, 238, 150_000, 150_000, 9, 400]
	var once_in_force: Array[int] = [1, 2, 1, 32, 4, 2, 4]
	var once_sized: Array[int] = [1, 2, 3, 32, 6, 6, 6]
	var got: Array = [mends[0], mends[1], _departs_dead_slot(false), _departs_dead_slot(true), _departs_once_each(false),
		_departs_once_each(true)]
	var expected: Array = [mends_in_force, mends_sized, dead_in_force, dead_sized, once_in_force, once_sized]
	var as_derived: bool = mends[2]
	var returned: bool = mends[3]
	var ok := got == expected and as_derived and returned
	var msg := ("expected, the walk in force's pins before the sized walk's, the mended cells %s and %s, the dead slot's %s "
		+ "and %s, the splits of one boundary %s and %s, with the sized walk's buffer on the mended cells as derived and its "
		+ "return true; got %s, as derived %s, returned %s") % [
			str(mends_in_force), str(mends_sized), str(dead_in_force), str(dead_sized), str(once_in_force), str(once_sized),
			str(got), str(as_derived), str(returned)]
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
	## run_sized returns true on either, as on a merge or a split, and
	## the amount being a motion word the changed flag is set; a walk
	## that does neither returns false and leaves the flag clear and the
	## buffer as it was. Four cells, each alone on a 5x4 state, run seed
	## 1 at tick 2, the flag cleared before the walk:
	##   - a mend alone: waters of 10_000 and 50_000. The sliver joins:
	##     60_000, within the spawn amount, so nothing splits. true, flag
	##     1.
	##   - a division alone: waters of 300_000 and three of 70_000: four
	##     in the cell, one above the size. true, flag 1, live 5.
	##   - neither, at both edges: waters of 16_384 (no sliver), 262_144
	##     (not above the size) and two of 70_000. false, flag 0, the
	##     buffer unchanged.
	##   - a sliver with no partner: a water of 10_000 beside a water of
	##     252_145 (262_145 together, a quantum past the size) and two
	##     mercuries of 70_000, another key. false, flag 0, unchanged: a
	##     search that joins nothing is no change.
	## The walk in force returns false on all four (a cell of two or of
	## four with nothing above the spawn amount under SPLIT_BELOW, and no
	## cell above MERGE_ABOVE): the first two wakes are the size rule's.
	## A division that finds no free slot is no change either: the full
	## pool of size_walk_in_force_within returns false. Break: return
	## the merge's and the clause in force's changes alone (the first
	## two return false and the pool sleeps on a mended or divided
	## state), or return true for a walk that searched and changed
	## nothing.
	var sized: Array = []
	var in_force: Array = []
	for build in range(4):
		for walk in range(2):
			var s := reshaped_state(build)
			var before := s.particles.duplicate()
			s.changed[s.flag] = 0
			var returned := LiqMergeSplit.run_sized(s, 2, 1) if walk == 0 else LiqMergeSplit.run(s, 2, 1)
			var row: Array = [returned, s.changed[s.flag], s.live, s.particles == before]
			if walk == 0:
				sized.append(row)
			else:
				in_force.append(row)
	var expected: Array = [[true, 1, 2, false], [true, 1, 5, false], [false, 0, 4, true], [false, 0, 4, true]]
	var expected_in_force: Array = [[false, 0, 2, true], [false, 0, 4, true], [false, 0, 4, true], [false, 0, 4, true]]
	var ok := sized == expected and in_force == expected_in_force
	var msg := ("expected [returned, the flag, live, unchanged] of run_sized on the mend alone, the division alone, the cell "
		+ "at both edges and the sliver with no partner %s, and of the walk in force %s; got %s and %s") % [
			str(expected), str(expected_in_force), str(sized), str(in_force)]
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
