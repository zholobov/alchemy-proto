class_name TestLiquidPool
extends RefCounted
## Unit tests for the particle pool's bound (liquids design 2026-11-02,
## sections 5, 6.7 and 7.3 as amended by ruling R108 of 2026-11-11; plan
## Task 21a): the pool is every cell at MERGE_ABOVE particle slots, one
## definition the twin and the GPU solver read (LiquidState.capacity_of),
## and nothing appends past it. A spawn entry is taken while the pool has
## a free slot and the tail that finds none is refused: the bridge keeps
## the entries the pool may have refused across the hash point (saved,
## loaded, hashed, booked as handed), reads how many were taken from the
## next readback and hands the refused tail again as requests of the new
## tick, until room returns. A split happens only while a slot is free and
## loses nothing when it does not. The spigot's stage keeps its arithmetic
## and the tick cuts the rate it hands the solver to the room the pool is
## sure to have, so a law-abiding tick never reaches the stage's assert.
## And a request of more cells than the pool has slots is never formed
## whole (ruling R137 of 2026-11-12): the expansion takes its limit as a
## parameter no caller can leave out (ruling R149), what lies behind the
## capacity's place waits in the bridge as the rest of its request, one
## row with its substance, its kind and its sums, and the device's
## packing reads the limited expansion as it would the whole.
## Every expected quantum is derived by hand in its test's comment (exact
## T1) and every assertion is an integer equality; the live counts after
## a boundary follow the size rule's walk (settling design 6.11, run at
## every apply since the settling plan's Task 14), whose mend joins the
## scenes' particles of DROP, slivers under SIZE_MIN_Q, into partners up
## to SIZE_MAX_Q, and were re-taken by replay in the plan's amendment
## Task A7 where the walk's order made them so. The grids are 4x4, 16
## cells and 256 slots, so that a pool is filled by a few hundred
## particles laid by hand: an iron ring around the four open cells (1, 1)
## = 5, (2, 1) = 6, (1, 2) = 9 and (2, 2) = 10, the lower two over the
## floor.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const KIND_LIQUID := LiquidConstants.KIND_LIQUID
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
## The 4x4 grid's pool: 16 cells at MERGE_ABOVE = 16 slots.
const POOL := 256
## The amount of a particle laid by hand in the scenes: 124 of them are
## 248_000, under FLUID_FILL_Q = 524_288, so their cell is AIR and the
## floor carries them (ruling R25): they rest from the first substep. A
## particle of DROP is a sliver (under SIZE_MIN_Q = 16_384), so the first
## boundary's walk mends a cell's particles of DROP into as few as hold
## their sum at SIZE_MAX_Q = 262_144 a particle.
const DROP := 2000
## The amount of a particle of the waiting tail's scene (tail_scene) and
## the base of its paints: SIZE_MIN_Q, no sliver, so the size rule's mend
## joins nothing there and the merge alone frees the pool's slot.
const TAIL_DROP := LiquidConstants.SIZE_MIN_Q
## The scenes' paint: ten liquid paint events into cell 9 at tick 0, of
## PAINT + k for k from 0 to 9, 100_045 in all; the canonical order of the
## requests is by amount, so entry k is the paint of PAINT + k.
const PAINT := 10_000
const PAINTS := 10


static func run_tests() -> Array:
	return [
		_test_pool_capacity_one_definition(),
		_test_pool_spawn_takes_while_a_slot_is_free(),
		_test_pool_split_waits_for_a_free_slot(),
		_test_pool_rate_bounds_a_ticks_spawns(),
		_test_pool_spigot_stage_asserts_its_slots(),
		_test_pool_spigot_cut_to_the_pools_room(),
		_test_pool_refused_spawns_wait_and_return(),
		_test_pool_refusal_saved_and_loaded(),
		_test_pool_refusal_hashed_and_repeats(),
		_test_pool_held_readback_reports_the_last_apply(),
		_test_pool_dead_slot_is_in_use(),
		_test_pool_split_once_each(),
		_test_pool_waiting_entry_keeps_its_kind(),
		_test_pool_request_above_a_cell_waits_in_parts(),
		_test_pool_request_past_the_pool_waits_unformed(),
		_test_pool_limited_expansion_packs_as_the_whole(),
		_test_pool_count_taken_lies_among_the_entry_rows(),
		_test_pool_spawn_stage_forms_what_the_pool_can_take(),
		_test_pool_tail_waits_tick_after_tick(),
		_test_pool_room_floor_at_zero(),
	]


static func _world() -> CellWorld:
	## The 4x4 world: an iron wall on its outer ring and air ONE at ambient
	## in the four open cells 5, 6, 9 and 10.
	var w := CellWorld.new(4, 4)
	for cell in range(w.cell_count):
		var x := w.cell_x(cell)
		var y := w.cell_y(cell)
		if x == 0 or y == 0 or x == 3 or y == 3:
			w.mask[cell] = CellWorld.MASK_WALL
			w.wall_substance[cell] = H.IRON
	H.fill_air(w, L.props())
	return w


static func _tick() -> CellTick:
	## A CellTick over the 4x4 world with a bare vessel and a twin solver
	## whose obstacle mask is the world's walls, run seed 42, no particle.
	var w := _world()
	var p := L.props()
	var solver := LiquidTwinSolver.new()
	solver.setup(4, 4, p, 42)
	solver.set_obstacles(w.mask)
	var t := CellTick.new(w, p, Vessel.new())
	t.solver = solver
	return t


static func _lay(s: LiquidState, cell: int, count: int, amount: int, energy: int) -> void:
	## `count` water particles of `amount` at rest one quantum above the
	## floor of the cell, at its centre column.
	for _k in range(count):
		L.add(s, (cell % s.width) * POS_ONE + HALF, (cell / s.width + 1) * POS_ONE - 1, 0, 0, H.WATER, KIND_LIQUID, amount, energy)


static func _amounts_from(s: LiquidState, first: int) -> Array[int]:
	## The amounts of the particles from index `first` on.
	var a: Array[int] = []
	for i in range(first, s.live):
		a.append(s.particle(i, W_AMOUNT))
	return a


static func _rows(entries: Array[Dictionary]) -> Array:
	## Spawn entries as [cell, substance, kind, amount] rows in their order.
	var rows := []
	for e in entries:
		rows.append([int(e["cell"]), int(e["substance"]), int(e["kind"]), int(e["amount"])])
	return rows


static func _first_word(rows: Array, key: String) -> int:
	## The word `key` of the first row of a list of waiting rows, -1 when
	## the list is empty: a regression that empties the list then fails a
	## test's figure instead of stopping the test on an index (under -d a
	## script error hangs the suite; Task 21a's fix round 1, the review's
	## M7).
	return _word_at(rows, 0, key)


static func _set_first(rows: Array, key: String, value: int) -> void:
	## Sets the word `key` of the first row of a list of waiting rows, when
	## it has one.
	_set_at(rows, 0, key, value)


static func _word_at(rows: Array, index: int, key: String) -> int:
	## The word `key` of the row `index` of a list of waiting rows, -1 when
	## the list has no such row (_first_word's guard for any row).
	if index >= rows.size():
		return -1
	return int((rows[index] as Dictionary)[key])


static func _set_at(rows: Array, index: int, key: String, value: int) -> void:
	## Sets the word `key` of the row `index` of a list of waiting rows,
	## when it has one.
	if index < rows.size():
		(rows[index] as Dictionary)[key] = value


static func _open_tick() -> CellTick:
	## A CellTick over an open 4x4 world (no wall and no sky: air ONE at
	## ambient in all sixteen cells) with a bare vessel and a twin solver,
	## run seed 42, no particle.
	var w := CellWorld.new(4, 4)
	var p := L.props()
	H.fill_air(w, p)
	var solver := LiquidTwinSolver.new()
	solver.setup(4, 4, p, 42)
	solver.set_obstacles(w.mask)
	var t := CellTick.new(w, p, Vessel.new())
	t.solver = solver
	return t


static func _lay_nearly_full(t: CellTick, energy: int) -> void:
	## 255 water particles of DROP in the open tick's twin, sixteen in each
	## of cells 0 to 14 and fifteen in cell 15: one slot free, and nothing
	## for the boundary's merge to join (no cell holds more than
	## MERGE_ABOVE).
	var twin := t.solver as LiquidTwinSolver
	for cell in range(16):
		_lay(twin.state, cell, 15 if cell == 15 else 16, DROP, energy)


static func _pool_messages(messages: PackedStringArray) -> int:
	## The messages that name the pool.
	var named := 0
	for line in messages:
		if line.contains("the particle pool is full"):
			named += 1
	return named


static func _test_pool_capacity_one_definition() -> Dictionary:
	## The pool's size is one definition (ruling R108): LiquidState.
	## capacity_of(width, height) is every cell at MERGE_ABOVE = 16 slots,
	## the state holds it as `capacity`, and the GPU solver's capacity_of,
	## which sizes its particle buffer, is that function. 4x4: 16 * 16 =
	## 256; 3x2: 6 * 16 = 96; the sandbox's 96x72: 6912 * 16 = 110_592.
	## free_slots is what the pool has left: 256 on an empty 4x4 state, 253
	## after three particles, and 0, never less, at 256. A dead slot is not
	## a free slot (Task 21a's fix round 1, the review's I1): `live` counts
	## the slots in use, dead particles included until the compaction drops
	## them, so 255 live particles and one dead one leave 0 free slots, not
	## 1. Break: size the device's buffer by another count than the twin's
	## bound (the two capacities part), count the free slots from the
	## cells, or count them from the particles that hold an amount (a split
	## then takes a merge's dead slot and the walk ends past the pool).
	var s := L.state(4, 4)
	var empty := s.free_slots()
	_lay(s, 9, 3, DROP, 0)
	var three := s.free_slots()
	_lay(s, 9, 253, DROP, 0)
	var dead := L.state(4, 4)
	_lay(dead, 9, 255, DROP, 0)
	_lay(dead, 9, 1, 0, 0)
	var got: Array[int] = [LiquidState.capacity_of(4, 4), s.capacity, LiquidGpuFrame.capacity_of(4, 4), LiquidState.capacity_of(3, 2),
		LiquidGpuFrame.capacity_of(3, 2), LiquidState.capacity_of(96, 72), LiquidGpuFrame.capacity_of(96, 72), empty, three, s.live,
		s.free_slots(), dead.live, dead.free_slots()]
	var expected: Array[int] = [POOL, POOL, POOL, 96, 96, 110_592, 110_592, 256, 253, 256, 0, 256, 0]
	var msg := "expected [the 4x4 capacity by the state's function, the state's member and the GPU solver's function, the 3x2 capacity by both, the 96x72 capacity by both, the free slots of an empty state, with three particles, live and the free slots at 256, live and the free slots of 255 live particles and one dead] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("pool_capacity_one_definition", got == expected, msg)


static func _test_pool_spawn_takes_while_a_slot_is_free() -> Dictionary:
	## The spawns at a full pool (ruling R108; design 7.3): LiqSpawn.run
	## takes the entries of LiqSpawn.expand in their order while the pool
	## has a free slot, returns how many it took, and the tail is refused:
	## nothing of it is appended. A 4x4 state, 256 slots.
	## (a) 254 particles laid, three requests sorted by cell, water 5000 in
	##     cell 5, water 6000 in cell 6 and water 7000 in cell 9: two slots
	##     are free, so entries 0 and 1 are taken and the third is refused:
	##     run returns 2, live is 256, the two appended particles hold 5000
	##     and 6000 in cells 5 and 6, and the changed flag is set (a spawn
	##     appended).
	## (b) the pool full, 256 laid, the same requests: run returns 0, the
	##     particle buffer is word for word as it was and the changed flag,
	##     cleared before, stays clear: nothing was appended.
	## (c) a request above a cell with one slot free: 255 laid and one
	##     request of 2 * FRAC_ONE + 5 = 2_097_157 of water in cell 5, three
	##     parts by ruling R79 (2_097_157 = 3 * 699_052 + 1: the parts are
	##     699_053, 699_052, 699_052): the first part alone is taken, run
	##     returns 1 and the appended particle holds 699_053.
	## entries_of counts the particles a request list enters as without
	## forming them: 3 for the three requests of (a), 3 for the one of (c)
	## and 0 for none. Break: append past the capacity (live 257 in (a)),
	## take the last entries instead of the first, count a refused entry as
	## taken, or set the flag when nothing was appended.
	var requests: Array[Dictionary] = [
		{"cell": 5, "substance": H.WATER, "kind": KIND_LIQUID, "amount": 5000, "energy": 50},
		{"cell": 6, "substance": H.WATER, "kind": KIND_LIQUID, "amount": 6000, "energy": 60},
		{"cell": 9, "substance": H.WATER, "kind": KIND_LIQUID, "amount": 7000, "energy": 70},
	]
	var above: Array[Dictionary] = [{"cell": 5, "substance": H.WATER, "kind": KIND_LIQUID, "amount": 2 * ONE + 5, "energy": 9}]
	var none: Array[Dictionary] = []
	var a := L.state(4, 4)
	_lay(a, 10, 254, DROP, 0)
	var taken_a := LiqSpawn.run(a, requests, 3, 42)
	var cells_a: Array[int] = [a.cell_of_particle(254), a.cell_of_particle(255)]
	var b := L.state(4, 4)
	_lay(b, 10, 256, DROP, 0)
	b.changed = PackedInt32Array([0, 0])
	var before := b.particles.duplicate()
	var taken_b := LiqSpawn.run(b, requests, 3, 42)
	var c := L.state(4, 4)
	_lay(c, 10, 255, DROP, 0)
	var taken_c := LiqSpawn.run(c, above, 3, 42)
	var got: Array[int] = [taken_a, a.live, a.changed[a.flag], taken_b, b.live, b.changed[0], b.changed[1], taken_c, c.live,
		LiqSpawn.entries_of(requests), LiqSpawn.entries_of(above), LiqSpawn.entries_of(none)]
	var expected: Array[int] = [2, 256, 1, 0, 256, 0, 0, 1, 256, 3, 3, 0]
	var ok := (got == expected and _amounts_from(a, 254) == [5000, 6000] and cells_a == [5, 6] and b.particles == before
		and _amounts_from(c, 255) == [699_053])
	var msg := "expected [taken, live, the changed flag with two slots free; taken, live, the two changed words at a full pool; taken, live with one slot free for a request of three parts; the entries of the three lists] = %s, the appended amounts [5000, 6000] in cells [5, 6], the full pool's buffer as it was and the one part taken 699053; got %s, amounts %s in cells %s, buffer as it was %s, part %s" % [
		str(expected), str(got), str(_amounts_from(a, 254)), str(cells_a), str(b.particles == before), str(_amounts_from(c, 255))]
	return H.result("pool_spawn_takes_while_a_slot_is_free", ok, msg)


static func split_state(crowd: int, upper: int, lower: int) -> LiquidState:
	## The split's fixture (the size rule's suite walks it too,
	## size_walk_in_force_within), a 4x4 state: `crowd` water particles of
	## 70_000 in cell 5 (above MERGE_ABOVE, and no two of them within the spawn
	## amount, 140_000 against 131_072, so nothing merges), then `upper`
	## particles of 300_000 in cell 9 and `lower` in cell 10, each above the
	## spawn amount in a cell under SPLIT_BELOW. The lists are built.
	var s := L.state(4, 4)
	_lay(s, 5, crowd, 70_000, 700)
	_lay(s, 9, upper, 300_000, 3000)
	_lay(s, 10, lower, 300_000, 3000)
	LiqCellLists.run(s)
	return s


static func split_two_for_one_slot() -> LiquidState:
	## Case (c) of pool_split_waits_for_a_free_slot: one slot free and two
	## candidates in one cell: 252 of the crowd in cell 5, two of 300_000
	## in cell 9 (indices 252 and 253) and one more of the crowd, 255
	## laid. The lists are built.
	var s := L.state(4, 4)
	_lay(s, 5, 252, 70_000, 700)
	_lay(s, 9, 2, 300_000, 3000)
	_lay(s, 5, 1, 70_000, 700)
	LiqCellLists.run(s)
	return s


static func free_last_of_crowd(s: LiquidState) -> void:
	## Case (d) of pool_split_waits_for_a_free_slot, on split_state(254, 1,
	## 1): the crowd's last particle, index 253, made dead and compacted
	## away, and the lists built again: one slot is free.
	s.set_particle(253, W_AMOUNT, 0)
	LiqCompact.run(s)
	LiqCellLists.run(s)


static func _test_pool_split_waits_for_a_free_slot() -> Dictionary:
	## The split at a full pool (ruling R108; design 5): a particle splits
	## only while the pool has a free slot, cells in index order and a
	## cell's particles in list order; a split that does not happen changes
	## nothing and is tried again at a later boundary. split_state: the
	## crowd of 70_000 in cell 5 never merges and never splits (its cell is
	## above MERGE_ABOVE), and each particle of 300_000 in cells 9 and 10
	## would split into 150_000 and 150_000.
	## (a) the pool full: 254 in the crowd, one in cell 9 and one in cell
	##     10, 256: run returns false, the buffer is word for word as it
	##     was.
	## (b) one slot free: 253 in the crowd, 255 laid: cell 9, the lower
	##     index, takes it: run returns true, live 256, cell 9's particle
	##     (index 253) holds 150_000 and the appended half 150_000; cell
	##     10's particle (254) keeps 300_000.
	## (c) one slot free and two candidates in one cell: 252 in the crowd
	##     and two of 300_000 in cell 9 (indices 252 and 253), none in cell
	##     10, 254 laid, then 255 with one more crowd particle: the first of
	##     the list splits and the second waits: amounts 150_000, 300_000
	##     and the appended half 150_000.
	## (d) tried again once a slot is free: in (a)'s state the crowd's last
	##     particle is made dead and compacted away (live 255), the lists
	##     are rebuilt, and run now splits cell 9's particle: true, live
	##     256.
	## Break: split without asking the pool (live 258 in (a)), give the
	## free slot to the higher cell or to the later particle, or count a
	## split that did not happen as a change.
	var full := split_state(254, 1, 1)
	var before := full.particles.duplicate()
	var changed_full := LiqMergeSplit.run(full, 3, 42)
	var same := full.particles == before
	var one := split_state(253, 1, 1)
	var changed_one := LiqMergeSplit.run(one, 3, 42)
	var two := split_two_for_one_slot()
	var changed_two := LiqMergeSplit.run(two, 3, 42)
	free_last_of_crowd(full)
	var changed_later := LiqMergeSplit.run(full, 3, 42)
	var got: Array[int] = [1 if changed_full else 0, full.live, 1 if changed_one else 0, one.live, one.particle(253, W_AMOUNT),
		one.particle(254, W_AMOUNT), one.particle(255, W_AMOUNT), one.cell_of_particle(255), 1 if changed_two else 0, two.live,
		two.particle(252, W_AMOUNT), two.particle(253, W_AMOUNT), two.particle(255, W_AMOUNT), 1 if changed_later else 0]
	var expected: Array[int] = [0, 256, 1, 256, 150_000, 300_000, 150_000, 9, 1, 256, 150_000, 300_000, 150_000, 1]
	var ok := got == expected and same
	var msg := "expected [changed, live at a full pool after the retry; changed, live, the amounts of cell 9's particle, cell 10's and the appended half and its cell with one slot free; changed, live, the amounts of the two candidates and the appended half with one slot for two candidates; changed once a slot was freed] = %s with the full pool's buffer as it was; got %s, as it was %s" % [
		str(expected), str(got), str(same)]
	return H.result("pool_split_waits_for_a_free_slot", ok, msg)


static func _tick_spawns(rate: int, carry: int) -> int:
	## The particles the spigot's twelve substeps of one tick append at the
	## given rate from the given carry, by the stage's own law
	## (LiquidSubstepDriver.spawned, which driver_spawn_law_matches_twin
	## holds to LiqSpigot.run).
	var total := 0
	var at := carry
	for _k in range(SUBSTEPS):
		var step := LiquidSubstepDriver.spawned(rate, at)
		total += step[0]
		at = step[1]
	return total


static func _test_pool_rate_bounds_a_ticks_spawns() -> Dictionary:
	## The spigot's rate for a pool with `slots` free (ruling R108; design
	## 6.7): LiqSpigot.rate_within(slots) = (slots / 12) * 12 *
	## SPAWN_AMOUNT_Q, the largest rate whose tick appends at most `slots`
	## particles whatever the carry. A substep spawns amount = (rate +
	## carry) / 12 as amount / SPAWN_AMOUNT_Q full particles and one more
	## for a remainder; with r = slots / 12 and rate <= 12 * r * 131_072 the
	## amount is at most r * 131_072 for every carry under 12 (the carry
	## adds under one quantum to the quotient), so a substep appends at most
	## r and the tick at most 12 r <= slots. By hand: 0 for 0 and for 11
	## slots; 1_572_864 for 12 and for 23; 3_145_728 for 24. And the bound
	## is the law's own: at each of those rates and every carry from 0 to
	## 11 the tick appends no more than the slots (the most over the twelve
	## carries: 0, 0, 12, 12, 24), while one quantum more at the carry 11
	## appends one particle too many, 13 for 12 slots and 25 for 24 (the
	## first substep's amount is r * 131_072 + 1: r full particles and a
	## remainder). Break: give a pool of 11 slots a rate, or scale the rate
	## by the slots without the twelve substeps (rate_within(13) would let
	## a tick append 13 into 13 slots only by a carry's luck).
	var slots: Array[int] = [0, 11, 12, 23, 24]
	var rates: Array[int] = []
	var most: Array[int] = []
	for n in slots:
		var rate := LiqSpigot.rate_within(n)
		rates.append(rate)
		var worst := 0
		for carry in range(SUBSTEPS):
			worst = maxi(worst, _tick_spawns(rate, carry))
		most.append(worst)
	var over: Array[int] = [_tick_spawns(LiqSpigot.rate_within(12) + 1, 11), _tick_spawns(LiqSpigot.rate_within(24) + 1, 11)]
	var expected_rates: Array[int] = [0, 0, 1_572_864, 1_572_864, 3_145_728]
	var expected_most: Array[int] = [0, 0, 12, 12, 24]
	var ok := rates == expected_rates and most == expected_most and over == [13, 25]
	var msg := "expected the rates %s for %s free slots, the most a tick appends at them over every carry %s, and [13, 25] particles at one quantum more from the carry 11; got %s, %s and %s" % [
		str(expected_rates), str(slots), str(expected_most), str(rates), str(most), str(over)]
	return H.result("pool_rate_bounds_a_ticks_spawns", ok, msg)


static func _test_pool_spigot_stage_asserts_its_slots() -> Dictionary:
	## The spigot's stage keeps its arithmetic and appends nothing past the
	## pool (ruling R108): LiqSpigot.run asserts that the substep's
	## particles fit the free slots before it appends one, as the device's
	## stage appends nothing it is not covered for. A failed assert cannot
	## be caught, so the guard is a predicate of its own, fits_pool(full,
	## rest, free), held at its edge by rows (Task 21a's fix round 1, the
	## review's M2): twelve full particles fit twelve slots and thirteen do
	## not; eleven and a remainder fit twelve, the remainder's particle in
	## the last slot, and twelve and a remainder do not; nothing fits no
	## slot and a remainder alone does not. And the test reads the
	## asserting line (the static guards' scanner, comments and messages
	## left out): one line of LiqSpigot.run asserts fits_pool of its full
	## particles, its remainder and free_slots. And a tick the law cut never
	## trips it: on a 4x4 state with 244 particles and the scenes' spigot
	## (524_288 a tick: one particle a substep) twelve substeps append
	## twelve, live 256, the pool exactly full. Break: drop the assert (the
	## twin's buffer grows past the device's), or compare with the capacity
	## less one.
	var text := FileAccess.get_file_as_string("res://src/liquids/twin/stage_spigot.gd")
	var pattern: PackedStringArray = ["\\bassert\\(fits_pool\\(full, rest, s\\.free_slots\\(\\)\\)"]
	var asserting := TestStaticGuards.findings(L.body_of(text, "static func run("), pattern, "run").size()
	var fits: Array[bool] = [LiqSpigot.fits_pool(12, 0, 12), LiqSpigot.fits_pool(13, 0, 12), LiqSpigot.fits_pool(11, 9, 12),
		LiqSpigot.fits_pool(12, 9, 12), LiqSpigot.fits_pool(0, 0, 0), LiqSpigot.fits_pool(0, 1, 0)]
	var s := L.state(4, 4)
	_lay(s, 9, 244, DROP, 0)
	s.spigot = {"on": true, "x_q": POS_ONE + HALF, "y_q": POS_ONE + HALF, "vel_x_q": 0, "vel_y_q": POS_ONE, "substance": H.WATER,
		"rate_q": L.POUR_RATE_Q, "carry": 0}
	for k in range(SUBSTEPS):
		LiqSpigot.run(s, 0, k, 42)
	var got: Array[int] = [asserting, s.live, s.free_slots(), s.spigot_amount]
	var expected: Array[int] = [1, 256, 0, L.POUR_RATE_Q]
	var msg := "expected [the lines of LiqSpigot.run that assert fits_pool on free_slots, live, the free slots and the spigot's amount sum after a tick of twelve particles into twelve slots] = %s and fits_pool of (12, 0, 12), (13, 0, 12), (11, 9, 12), (12, 9, 12), (0, 0, 0) and (0, 1, 0) = [true, false, true, false, true, false]; got %s and %s" % [
		str(expected), str(got), str(fits)]
	return H.result("pool_spigot_stage_asserts_its_slots", got == expected and fits == [true, false, true, false, true, false], msg)


static func _spigot_handed(laid: int, paints: int) -> Array:
	## One tick of the 4x4 scene with `laid` water particles of DROP at rest
	## in cells 9 and 10 (half each, the odd one in cell 10), `paints`
	## liquid paint events of 1000 into cell 9 and the spigot set on at
	## tick 0 from the centre of cell 5 at POUR_RATE_Q: [the rate the tick
	## handed the solver, the setting's rate after the tick, the bridge's
	## pool_room after the tick, live after the tick's twelve substeps].
	var t := _tick()
	var twin := t.solver as LiquidTwinSolver
	_lay(twin.state, 9, laid / 2, DROP, 0)
	_lay(twin.state, 10, laid - laid / 2, DROP, 0)
	var events := [{"tick": 0, "type": "spigot", "x_q": POS_ONE + HALF, "y_q": POS_ONE + HALF, "vel_x_q": 0, "vel_y_q": POS_ONE,
		"substance": H.WATER, "rate_q": L.POUR_RATE_Q, "on": true}]
	for _k in range(paints):
		events.append({"tick": 0, "type": "paint", "cell": 9, "substance": H.WATER, "amount": 1000, "owner": CellWorld.OWNER_LIQUID})
	t.apply_inputs(events)
	t.run_tick()
	var handed: int = twin.state.spigot["rate_q"]
	var setting: int = t.pending_spigot["rate_q"]
	var room := t.bridge.pool_room()
	t.run_substeps()
	return [handed, setting, room, twin.live_count()]


static func _test_pool_spigot_cut_to_the_pools_room() -> Dictionary:
	## The spigot delivers into the pool's room (ruling R108; design 6.7):
	## just before the apply the tick cuts the rate it hands the solver to
	## LiqSpigot.rate_within(bridge.pool_room()), the room being
	##   capacity - readback.live - the tick's spawn entries - 3 * cells
	## never below 0: the slots the readback counted are the most the
	## spawn stage finds in use (nothing appends between the readback and
	## the spawns, and the compaction before them only frees), every entry
	## may take one, and the splits of one boundary append at most
	## SPLIT_BELOW - 1 = 3 a cell (a split raises a cell's count to at most
	## SPLIT_BELOW from at least 1). On the 4x4 scene the reserve is 3 * 16
	## = 48 and the nozzle's cell 5 is empty air, so ruling R74 leaves the
	## setting's 524_288 as it is.
	## (a) 196 laid, no paint: room 256 - 196 - 0 - 48 = 12, rate_within(12)
	##     = 1_572_864: the rate handed is the setting's 524_288, and the
	##     tick's substeps append twelve particles. The boundary's walk
	##     mends each of cells 9 and 10, 98 particles of 2000, into one of
	##     196_000 (under SIZE_MAX_Q), and splits it, above the spawn
	##     amount in a cell of one, into two of 98_000, so live is 4 + 12 =
	##     16 (under the merge before the size rule it was 32 + 12 = 44).
	## (b) 197 laid: room 11, under one particle a substep: the rate handed
	##     is 0 and nothing is appended, live 4 (cell 10's 99 mend into
	##     198_000 and split as cell 9's); the setting keeps 524_288.
	## (c) 190 laid and six paints of 1000 (six entries): room 256 - 190 - 6
	##     - 48 = 12: handed 524_288; live 4 + 12 = 16 (cell 9's 95 and the
	##     six paints mend into 196_000, cell 10's 95 into 190_000, each
	##     split in two).
	## (d) 190 laid and seven paints: room 11: handed 0, live 4.
	## pool_room is read after the tick, on the same readback and requests:
	## 12, 11, 12, 11. Break: leave the reserve out ((b) would be handed
	## the rate at a room of 59), leave the tick's entries out ((d) reads
	## 12), cut the setting itself, or read the live count of the solver
	## after its apply (the GPU's tick does not know it).
	var rows: Array = [_spigot_handed(196, 0), _spigot_handed(197, 0), _spigot_handed(190, 6), _spigot_handed(190, 7)]
	var expected: Array = [[L.POUR_RATE_Q, L.POUR_RATE_Q, 12, 16], [0, L.POUR_RATE_Q, 11, 4], [L.POUR_RATE_Q, L.POUR_RATE_Q, 12, 16],
		[0, L.POUR_RATE_Q, 11, 4]]
	var msg := "expected [the rate handed, the setting's rate, the pool's room, live after the substeps] of 196 laid, 197 laid, 190 laid with six paints and 190 with seven = %s; got %s" % [
		str(expected), str(rows)]
	return H.result("pool_spigot_cut_to_the_pools_room", rows == expected, msg)


static func refusal_scene() -> CellTick:
	## The refusal's scene (not private, nor the two scenes below: the GPU
	## parity of the boundary,
	## tests/integration/liquids/test_liquid_parity_boundary.gd, runs them
	## on the device beside the twin): the 4x4 tick with 124 water
	## particles of DROP at rest in cell 9, 124 in cell 10 (248_000 a cell,
	## each at the ambient energy of its amount) and two dead particles
	## (amount 0) in cell 9, 250 slots in use; and ten liquid paint events
	## into cell 9 at tick 0, of PAINT + k.
	var t := _tick()
	var twin := t.solver as LiquidTwinSolver
	var energy := t.world.ambient_energy_of(DROP, H.WATER, t.props)
	_lay(twin.state, 9, 124, DROP, energy)
	_lay(twin.state, 10, 124, DROP, energy)
	_lay(twin.state, 9, 2, 0, 0)
	var events := []
	for k in range(PAINTS):
		events.append({"tick": 0, "type": "paint", "cell": 9, "substance": H.WATER, "amount": PAINT + k, "owner": CellWorld.OWNER_LIQUID})
	t.apply_inputs(events)
	return t


static func _refusal_run(t: CellTick, point: Dictionary, ticks: int, books: PackedStringArray) -> Array:
	## Runs `ticks` ticks of a refusal scene from the hash point `point`,
	## each with the books read at its hash point and its substeps after,
	## and returns a row per tick: [the world's water, the water handed,
	## the waiting entries, waiting_first, the readback's spawns_taken, the
	## solver's live count, the messages that name the pool].
	var rows := []
	var at := point
	for _k in range(ticks):
		at = L.tick_booked(t, at, books)
		var named := 0
		for line in t.messages:
			if line.contains("the particle pool is full"):
				named += 1
		rows.append([H.total_amount(t.world, H.WATER), int(t.bridge.ledger.handed.get(H.WATER, 0)), t.bridge.waiting.size(),
			t.bridge.waiting_first, t.bridge.readback.spawns_taken, t.solver.live_count(), named])
		t.run_substeps()
	return rows


static func _test_pool_refused_spawns_wait_and_return() -> Dictionary:
	## A pool filled by spawns (ruling R108; design 7.3, 7.4): the tail the
	## pool refuses is never lost and never in a place the books do not
	## count. It stays handed, the bridge keeps the entries the pool may
	## have refused, the next readback says how many were taken, and the
	## refused tail is handed again as requests of the new tick. The
	## refusal's scene (refusal_scene), 256 slots:
	## tick 0. The build's readback counts 250 slots in use (248 live and
	##   two dead) and enters water 248 * 2000 = 496_000. The ten paints
	##   are ten requests into cell 9, 100_045 in all, in the canonical
	##   order by amount. At the apply the bridge keeps the entries from
	##   256 - 250 = 6 on, four of them (waiting_first 6): the six before
	##   are sure of a slot. The solver's compaction drops the two dead
	##   particles, so 248 slots are in use and the spawn stage takes 256 -
	##   248 = 8 entries and refuses two, the paints of 10_008 and 10_009.
	##   The walk then mends cell 9's 132 slivers (124 of 2000 and the
	##   eight paints, 328_028) into two particles, the most SIZE_MAX_Q
	##   allows, and cell 10's 124 into one of 248_000; no split finds a
	##   free slot (256 are in use until the compaction after the walk), so
	##   live is 3. At the hash point: the world's water 496_000, handed
	##   100_045.
	## tick 1. The readback's spawns_taken is 8, so the bridge hands the
	##   entries from the eighth on again, 10_008 + 10_009 = 20_017, with
	##   one message that names the pool, and the merge returns the eight
	##   taken, 10_000 + ... + 10_007 = 80_028: the world's water 576_028,
	##   handed 20_017. The pool has room (3 in use), nothing waits, and
	##   the two are taken; the walk mends them and splits where slots are
	##   free now: live 5 (by replay, re-taken in the settling plan's
	##   amendment Task A7; 32 under the merge before the size rule).
	## tick 2. The readback's spawns_taken is 2 and the merge returns them:
	##   the world's water 596_045 = 496_000 + 100_045, nothing handed,
	##   nothing waiting, no message; the walk's splits leave live 7 (by
	##   replay).
	## The books (LiquidTestHelpers.books_hold) hold at the three hash
	## points, chained from the scene's start, and the waiting rows at tick
	## 0's hash point are the paints of 10_006 to 10_009 in cell 9. Break:
	## drop the refused tail (tick 2's water is 576_028 and the books name
	## the 20_017), hand the whole waiting list again (the paints of 10_006
	## and 10_007 enter twice: 616_058), or keep waiting entries the pool
	## took for sure.
	var t := refusal_scene()
	var books := PackedStringArray()
	var rows := []
	var at := L.tick_booked(t, L.scene_point(t), books)
	var start_rows := _rows(t.bridge.waiting)
	rows.append([H.total_amount(t.world, H.WATER), int(t.bridge.ledger.handed.get(H.WATER, 0)), t.bridge.waiting.size(),
		t.bridge.waiting_first, t.bridge.readback.spawns_taken, t.solver.live_count(), 0])
	t.run_substeps()
	rows.append_array(_refusal_run(t, at, 2, books))
	var expected := [[496_000, 100_045, 4, 6, 0, 3, 0], [576_028, 20_017, 0, 0, 8, 5, 1], [596_045, 0, 0, 0, 2, 7, 0]]
	var expected_rows := []
	for k in range(6, PAINTS):
		expected_rows.append([9, H.WATER, KIND_LIQUID, PAINT + k])
	var ok := rows == expected and start_rows == expected_rows and books.is_empty()
	var msg := "expected the rows [the world's water, the water handed, the waiting entries, waiting_first, the readback's spawns_taken, live, the messages that name the pool] of ticks 0 to 2 = %s, the waiting rows of tick 0 %s and the books ok at the three hash points; got %s, waiting %s, books %s" % [
		str(expected), str(expected_rows), str(rows), str(start_rows), str(books)]
	return H.result("pool_refused_spawns_wait_and_return", ok, msg)


static func _test_pool_refusal_saved_and_loaded() -> Dictionary:
	## Exact P6 with rulings R46 and R108: a save taken in the middle of a
	## refusal carries it. At tick 0's hash point of the refusal's scene
	## two paints are refused and four entries wait: in neither the world
	## nor the solver. The bridge's save holds the waiting entries with
	## waiting_first and the solver's save holds spawns_taken, the count
	## its last apply took (8), which the next readback reports. The tick
	## is saved and loaded there (LiquidTestHelpers.loaded over a bare
	## vessel); the copy hashes as the save and both run two more ticks:
	## their rows (pool_refused_spawns_wait_and_return's ticks 1 and 2) and
	## their state hashes are equal and the books hold on both. The save
	## must carry both pieces: a copy whose bridge is left unloaded hands
	## nothing again, and its water after tick 2 is 576_028, short of the
	## refused 20_017; a copy whose solver's save has spawns_taken
	## overwritten with 10, every entry taken, ends short of them too. And
	## the save is a copy, as ruling R46 has it for carried_over: a save
	## whose first waiting amount is set to 1 leaves the bridge's at
	## 10_006, and a bridge loaded from a save keeps 10_006 when the save
	## is changed after the load. Break: leave waiting out of the bridge's
	## save, or spawns_taken out of the solver's, return the waiting list
	## itself from save or keep the data's entries at the load.
	var t := refusal_scene()
	var books := PackedStringArray()
	var point := L.tick_booked(t, L.scene_point(t), books)
	var saved_hash := t.state_hash()
	var solver_save: Dictionary = t.solver.save()
	var bridge_save: Dictionary = t.bridge.save()
	var c := L.loaded(t, "", Vessel.new())
	var loaded_hash := c.state_hash()
	var unbridged := L.loaded(t, "bridge", Vessel.new())
	unbridged.bridge.load({"carried_over": [], "waiting": [], "waiting_first": 0}, unbridged.solver)
	var probe: Dictionary = t.bridge.save()
	var probe_rows: Array = probe["waiting"]
	_set_first(probe_rows, "amount", 1)
	var kept_on_bridge := _first_word(t.bridge.waiting, "amount")
	var second_probe: Dictionary = t.bridge.save()
	var probed := L.loaded(t, "bridge", Vessel.new())
	probed.bridge.load(second_probe, probed.solver)
	var second_rows: Array = second_probe["waiting"]
	_set_first(second_rows, "amount", 1)
	var kept_on_loaded := _first_word(probed.bridge.waiting, "amount")
	var miscounted := L.loaded(t, "", Vessel.new())
	var altered := solver_save.duplicate(true)
	altered["spawns_taken"] = PAINTS
	miscounted.solver.load(altered)
	miscounted.bridge.load(bridge_save, miscounted.solver)
	t.run_substeps()
	c.run_substeps()
	unbridged.run_substeps()
	miscounted.run_substeps()
	var c_books := PackedStringArray()
	var lost_books := PackedStringArray()
	var rows := _refusal_run(t, point, 2, books)
	var c_rows := _refusal_run(c, point, 2, c_books)
	var unbridged_rows := _refusal_run(unbridged, point, 2, lost_books)
	var miscounted_rows := _refusal_run(miscounted, point, 2, lost_books)
	var saved_waiting: Array = bridge_save["waiting"]
	var got: Array[int] = [int(solver_save["spawns_taken"]), saved_waiting.size(), int(bridge_save["waiting_first"]),
		int(unbridged_rows[1][0]), int(miscounted_rows[1][0]), kept_on_bridge, kept_on_loaded]
	var expected: Array[int] = [8, 4, 6, 576_028, 576_028, PAINT + 6, PAINT + 6]
	var expected_rows := [[576_028, 20_017, 0, 0, 8, 5, 1], [596_045, 0, 0, 0, 2, 7, 0]]
	var ok := (got == expected and rows == expected_rows and c_rows == rows and loaded_hash == saved_hash and t.state_hash() == c.state_hash()
		and books.is_empty() and c_books.is_empty() and not lost_books.is_empty())
	var msg := "expected [the solver's saved spawns_taken, the bridge's saved waiting entries and waiting_first, the water after tick 2 of a copy whose bridge was not loaded and of one whose solver was told every entry was taken, the bridge's first waiting amount after a save was changed and a loaded bridge's after its save was changed] = %s, the rows of ticks 1 and 2 %s on the original and on the copy, the copy hashing as the save and as the original after tick 2, the books ok on both and not on the two that lost the tail; got %s, rows %s and %s, hashes %d and %d, then %d and %d, books %s and %s, the lost ones' %s" % [
		str(expected), str(expected_rows), str(got), str(rows), str(c_rows), saved_hash, loaded_hash, t.state_hash(), c.state_hash(),
		str(books), str(c_books), str(lost_books)]
	return H.result("pool_refusal_saved_and_loaded", ok, msg)


static func _test_pool_refusal_hashed_and_repeats() -> Dictionary:
	## Exact P3 and P7 with ruling R108: the refusal replays, and the state
	## hash covers what waits. The refusal's scene run twice gives the same
	## state hash at each of its three hash points (the entries taken, the
	## tail refused and its return do not depend on anything but the state
	## and the inputs), and the three differ from each other (the scene
	## moves: the vacuity guard). At tick 0's hash point four entries wait;
	## CellTick.state_hash folds waiting_first and their five words each
	## after the solver's hash, so the hash with the waiting list emptied
	## by hand differs, and so does the hash with any one word of what
	## waits changed (Task 21a's fix round 1, the review's M1): each of the
	## first entry's cell, substance, kind, amount and energy raised by 1
	## in turn, and waiting_first raised by 1, gives a hash that is not
	## tick 0's, and the six are six different hashes. An entry after the
	## first is folded as the first is (the closing minors' observation 1:
	## the fold walks the whole list): each of the second entry's five
	## words raised by 1 in turn gives five hashes more, none of them tick
	## 0's and none of the six. A bridge with nothing waiting folds
	## nothing: the hash of a tick whose pool is not near its bound is the
	## world's folded with the solver's, as it was (the scene's own tick 2,
	## where nothing waits, hashes as that fold). Break: leave the waiting
	## list out of the hash (two states that differ in what waits hash
	## alike), leave one of an entry's five words or waiting_first out of
	## the fold, fold the first waiting entry alone (the second entry's
	## five hashes are tick 0's), or fold a count for an empty list (every
	## golden hash moves).
	var first := refusal_scene()
	var second := refusal_scene()
	var hashes: Array[int] = []
	var again: Array[int] = []
	var emptied := 0
	var folded := {}
	var folded_second := {}
	var waited := 0
	for k in range(3):
		first.run_tick()
		second.run_tick()
		hashes.append(first.state_hash())
		again.append(second.state_hash())
		if k == 0:
			var kept := second.bridge.waiting
			var none: Array[Dictionary] = []
			second.bridge.waiting = none
			emptied = second.state_hash()
			second.bridge.waiting = kept
			for key: String in ["cell", "substance", "kind", "amount", "energy"]:
				var was := _first_word(kept, key)
				_set_first(kept, key, was + 1)
				folded[second.state_hash()] = key
				_set_first(kept, key, was)
			second.bridge.waiting_first += 1
			folded[second.state_hash()] = "waiting_first"
			second.bridge.waiting_first -= 1
			waited = kept.size()
			for key: String in ["cell", "substance", "kind", "amount", "energy"]:
				var was := _word_at(kept, 1, key)
				_set_at(kept, 1, key, was + 1)
				folded_second[second.state_hash()] = key
				_set_at(kept, 1, key, was)
		first.run_substeps()
		second.run_substeps()
	var plain := FixedMath.fnv1a64(first.world.state_hash(), first.solver.state_hash())
	var distinct := hashes[0] != hashes[1] and hashes[1] != hashes[2] and hashes[0] != hashes[2]
	var apart := true
	for h: int in folded_second:
		apart = apart and h != hashes[0] and h != emptied and not folded.has(h)
	var ok := (hashes == again and distinct and emptied != hashes[0] and folded.size() == 6 and not folded.has(hashes[0]) and not folded.has(emptied)
		and waited == 4 and folded_second.size() == 5 and apart and first.bridge.waiting.is_empty() and first.state_hash() == plain)
	var msg := "expected the two runs' hashes equal at the three hash points and distinct between them, the hash at tick 0 different with the waiting list emptied and six further hashes, none of them tick 0's, with each of the first waiting entry's five words and waiting_first changed in turn, five more, none of them tick 0's or of the six, with each of the second of the 4 waiting entries' five words changed in turn, and the hash where nothing waits to be the world's folded with the solver's; got %s and %s, emptied %d, changed %s, %d waiting, the second entry's changed %s (apart from the others: %s), waiting at the end %d, the last hash %d against the plain fold %d" % [
		str(hashes), str(again), emptied, str(folded.values()), waited, str(folded_second.values()), str(apart), first.bridge.waiting.size(),
		first.state_hash(), plain]
	return H.result("pool_refusal_hashed_and_repeats", ok, msg)


static func _test_pool_held_readback_reports_the_last_apply() -> Dictionary:
	## The count of spawn entries a readback reports is the last apply's,
	## on a readback the solver holds too (rulings R108 and R31). This is
	## the readback's contract, and what the test holds: the bridge reads
	## the count only while something waits (LiquidBridge.
	## _hand_refused_again), and a held readback handed back with the count
	## it was built with would name the tail of an apply that is no longer
	## the last. A twin on the 4x4 ring with one water particle of 2000 at
	## rest on the floor of cell 9. The last apply is made to have taken
	## three entries by the solver's own road for it, a save loaded with
	## the count at 3 (the scene has no room to take three and rest): the
	## load leaves the solver awake, the first substep of the tick runs and
	## leaves it asleep, and the other eleven are skipped. The readback is
	## built and reports 3, one readback counted. Then an apply that hands
	## no spawn, no edit and the spigot off: it takes 0 entries and wakes
	## nothing, so the next readback is the held one, the same object, none
	## counted, and it reports 0. Break: leave the count on the held
	## readback as it was built (3: the bridge would hand a tail again that
	## was taken).
	var solver := LiquidTwinSolver.new()
	solver.setup(4, 4, L.props(), 42)
	solver.set_obstacles(_world().mask)
	_lay(solver.state, 9, 1, DROP, 1000)
	var taken_three := solver.save()
	taken_three["spawns_taken"] = 3
	solver.load(taken_three)
	solver.run_substeps(0, SUBSTEPS)
	var built := solver.readback()
	var first: Array[int] = [built.spawns_taken, solver.readbacks_run(), solver.substeps_run(), solver.substeps_skipped()]
	var no_spawns: Array[Dictionary] = []
	var off := {"on": false, "x_q": 0, "y_q": 0, "vel_x_q": 0, "vel_y_q": 0, "substance": 0, "rate_q": 0}
	solver.apply(LiquidEdits.new(), no_spawns, off, 1)
	var held := solver.readback()
	var second: Array[int] = [held.spawns_taken, solver.readbacks_run(), 1 if held == built else 0, held.live]
	var ok := first == [3, 1, 1, 11] and second == [0, 1, 1, 1]
	var msg := "expected the readback's contract, the count of the last apply on a built readback and on a held one: [spawns taken, readbacks built, substeps run, skipped] = [3, 1, 1, 11] of the readback built at rest after a save loaded with the count at 3 and [spawns taken, readbacks built, the same readback, live] = [0, 1, 1, 1] of the held one after an apply that handed no spawn; got %s and %s" % [
		str(first), str(second)]
	return H.result("pool_held_readback_reports_the_last_apply", ok, msg)


static func laid_dead_slot() -> LiquidState:
	## The scene of pool_dead_slot_is_in_use, the lists built: a 4x4
	## state, the pool exactly full, with 20 waters of 2000 at energy 20
	## in cell 5, 235 of 70_000 in cell 6 and one of 300_000 in cell 9. A
	## builder, so that the size rule's suite walks the same state
	## (size_walk_in_force_departs: cell 5's twenty are slivers beside
	## partners, which the mend takes).
	var s := L.state(4, 4)
	_lay(s, 5, 20, DROP, 20)
	_lay(s, 6, 235, 70_000, 700)
	_lay(s, 9, 1, 300_000, 3000)
	LiqCellLists.run(s)
	return s


static func laid_once_each(n: int) -> LiquidState:
	## A scene of pool_split_once_each, the lists built: a 4x4 state with
	## n waters of 300_000 at energy 3000 in cell 5 (the size rule's
	## suite walks it too, size_walk_in_force_departs: with three, the
	## size clause splits all three, where the clause in force alone
	## split one).
	var s := L.state(4, 4)
	_lay(s, 5, n, 300_000, 3000)
	LiqCellLists.run(s)
	return s


static func laid_once_each_grid() -> LiquidState:
	## pool_split_once_each's grid, the lists built: two waters of 300_000
	## at energy 3000 in each of the sixteen cells of a 4x4 state.
	var s := L.state(4, 4)
	for cell in range(16):
		_lay(s, cell, 2, 300_000, 3000)
	LiqCellLists.run(s)
	return s


static func _test_pool_dead_slot_is_in_use() -> Dictionary:
	## A dead slot is not a free slot (ruling R108; design 5; Task 21a's
	## fix round 1, the review's I1): a slot a join of the walk frees is
	## free only after the compaction that follows the walk, so a split
	## later in the same walk does not take it. A 4x4 state, the pool
	## exactly full: cell 5, the lower index, holds 20 water particles of
	## 2000 at energy 20; cell 6 holds 235 of 70_000; cell 9 holds one of
	## 300_000: 20 + 235 + 1 = 256. Run seed 42 at tick 3.
	## The walk, cells in index order (the size rule's, settling design
	## 6.11, since the fold of the settling plan's Task 14; the figures
	## are TestLiquidSizeRule.size_walk_in_force_departs's state 2). Cell
	## 5's twenty are slivers (2000 is under SIZE_MIN_Q = 16_384) and the
	## mend runs whatever the cell's count: index 0's lowest partner is
	## index 1, and it takes 1 to 8 in turn (18_000 after the eighth, no
	## sliver now); each later sliver, 9 to 19, has index 0 as its
	## lowest-index partner (40_000 at the last, within SIZE_MAX_Q =
	## 262_144) and joins it. Index 0 holds 20 * 2000 = 40_000 at energy
	## 20 * 20 = 400, and nineteen slots are dead, particles 1 to 19.
	## Cell 6 has no sliver and no pair (140_000 is above 131_072) and
	## stays. Cell 9's particle, index 255, is above SIZE_MAX_Q, a split's
	## candidate whatever its cell holds, and the pool has no free slot:
	## live is 256, the nineteen dead slots are still in use. It keeps its
	## 300_000. run returns true (the joins), live stays 256.
	## After LiqCompact (256 - 19 = 237: index 0, the 235 of cell 6 at 1
	## to 235, the candidate at 236) and the lists again, the next walk
	## finds nineteen free slots and splits it, once (the walk considers
	## it once): true, live 238, 150_000 in the particle (index 236) and
	## 150_000 in its half, the last slot (index 237), in cell 9. Break:
	## count the free slots from the particles that hold an amount (the
	## first walk splits into a slot the mend freed and ends with 257
	## slots in use of 256).
	var s := laid_dead_slot()
	var first := LiqMergeSplit.run(s, 3, 42)
	var dead := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) == 0:
			dead += 1
	var got: Array[int] = [1 if first else 0, s.live, dead, s.particle(0, W_AMOUNT), s.particle(255, W_AMOUNT), s.particle(0, W_ENERGY)]
	LiqCompact.run(s)
	LiqCellLists.run(s)
	got.append(s.live)
	var second := LiqMergeSplit.run(s, 3, 42)
	got.append_array([1 if second else 0, s.live, s.particle(236, W_AMOUNT), s.particle(237, W_AMOUNT), s.cell_of_particle(237)])
	var expected: Array[int] = [1, 256, 19, 40_000, 300_000, 400, 237, 1, 238, 150_000, 150_000, 9]
	var msg := "expected [reshaped, live, dead slots, the mended particle's amount, the candidate's and the mended particle's energy after the first walk of a full pool; live after the compaction; reshaped, live, the candidate's amount, its half's and the half's cell after the next walk] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("pool_dead_slot_is_in_use", got == expected, msg)


static func _test_pool_split_once_each() -> Dictionary:
	## The splits of one boundary (design 5; ruling R123 of 2026-11-11,
	## Task 21a's fix round 1, the review's M5; the size rule of settling
	## design 6.11 since the fold of the settling plan's Task 14, the
	## figures TestLiquidSizeRule.size_walk_in_force_departs's state 3):
	## the walk considers each particle of a cell's list once, and a
	## particle above SIZE_MAX_Q = 262_144 splits whatever its cell holds,
	## at most SPLIT_BELOW - 1 = 3 a cell a boundary. 300_000 is above the
	## size, so a cell of one such particle splits once (2 particles), a
	## cell of two splits twice (4) and a cell of three three times (6,
	## the cap): one boundary appends at most 3 a cell. The reserve the
	## bridge keeps for the splits, and the GPU solver's cover, is
	## SPLIT_BELOW - 1 = 3 a cell: the walk's most, which the cell of
	## three meets. A 4x4 state with 1, 2 or 3 particles of 300_000 in
	## cell 5 appends 1, 2 and 3; with two such particles in each of its
	## sixteen cells it appends 32, 2 a cell, within the reserve's 48.
	## Break: split a half again in the same walk (a cell of one appends
	## 3), stop a cell of two after its first split, or let the size
	## clause wait for a cell under SPLIT_BELOW (a cell of three appends
	## 1).
	var appended: Array[int] = []
	for n: int in [1, 2, 3]:
		var s := laid_once_each(n)
		LiqMergeSplit.run(s, 3, 42)
		appended.append(s.live - n)
	var all := laid_once_each_grid()
	LiqMergeSplit.run(all, 3, 42)
	appended.append(all.live - 32)
	var reserve := (LiquidConstants.SPLIT_BELOW - 1) * 16
	var ok := appended == [1, 2, 3, 32] and reserve == 48
	var msg := "expected the splits of one boundary to append [1, 2, 3] in a cell of one, two and three particles above the size and 32 on a grid of two such particles in each of sixteen cells, within the reserve of 48; got %s, reserve %d" % [
		str(appended), reserve]
	return H.result("pool_split_once_each", ok, msg)


static func _test_pool_waiting_entry_keeps_its_kind() -> Dictionary:
	## An entry that waits is the entry that was handed, its kind too
	## (ruling R108; Task 21a's fix round 1, the review's M3): the bridge
	## keeps each waiting entry as a request of its own cell, substance,
	## kind, amount and energy, and a bubble or a grain that waited comes
	## back as a bubble or a grain. The open 4x4 tick, 255 particles laid
	## (one slot free). One boundary by hand: the build (the readback
	## counts 255), then three requests as a pass would append them, water
	## as liquid 5000 into cell 5, steam as gas 700 into cell 6 and sand as
	## sediment 900 into cell 9, then the apply. The first 256 - 255 = 1
	## entry is sure of a slot; the other two are kept: steam as KIND_GAS
	## and sand as KIND_SEDIMENT, waiting_first 1. The spawn stage takes
	## one. The next build reads the count 1 and hands the two again, with
	## one message: the tick's requests are the steam as gas and the sand
	## as sediment. Break: keep every waiting entry as a liquid (a bubble
	## that waited would come back as liquid steam, whose kind disagrees
	## with its phase).
	var t := _open_tick()
	_lay_nearly_full(t, 0)
	L.build(t)
	t.world.spawn_requests.append({"cell": 5, "substance": H.WATER, "kind": KIND_LIQUID, "amount": 5000, "energy": 50})
	t.world.spawn_requests.append({"cell": 6, "substance": H.STEAM, "kind": LiquidConstants.KIND_GAS, "amount": 700, "energy": 7})
	t.world.spawn_requests.append({"cell": 9, "substance": H.SAND, "kind": LiquidConstants.KIND_SEDIMENT, "amount": 900, "energy": 9})
	t.bridge.apply(t.solver, 0, CellTick.spigot_off())
	var waiting := _rows(t.bridge.waiting)
	var first := t.bridge.waiting_first
	var messages := L.build(t)
	var again := _rows(t.world.spawn_requests)
	var expected := [[6, H.STEAM, LiquidConstants.KIND_GAS, 700], [9, H.SAND, LiquidConstants.KIND_SEDIMENT, 900]]
	var ok := (waiting == expected and first == 1 and t.bridge.readback.spawns_taken == 1 and again == expected and _pool_messages(messages) == 1
		and t.bridge.waiting.is_empty())
	var msg := "expected the waiting rows [cell, substance, kind, amount] %s from the entry 1 on, the next readback's count 1, the same two rows as the next tick's requests with one message, and nothing waiting after; got %s from %d, count %d, requests %s, %d message(s), %d waiting" % [
		str(expected), str(waiting), first, t.bridge.readback.spawns_taken, str(again), _pool_messages(messages), t.bridge.waiting.size()]
	return H.result("pool_waiting_entry_keeps_its_kind", ok, msg)


static func _test_pool_request_above_a_cell_waits_in_parts() -> Dictionary:
	## A request above a cell taken in part (rulings R79 and R108; Task
	## 21a's fix round 1, the review's M3): what waits is entries, not
	## requests. The open 4x4 tick, 255 particles laid, one slot free. One
	## boundary by hand: the build, then one request of 2 * FRAC_ONE + 5 =
	## 2_097_157 of water at energy 10 into cell 5, then the apply. The
	## request enters as three parts (2_097_157 = 3 * 699_052 + 1 and 10 =
	## 3 * 3 + 1: 699_053 at 4, 699_052 at 3, 699_052 at 3). The ledger
	## books the whole request as handed, 2_097_157 at 10. The first part
	## is sure of the one slot and is taken; the other two wait, each as a
	## request of its own, 699_052 at 3, waiting_first 1. The particles
	## hold 255 * 2000 + 699_053 = 1_209_053. The walk mends each cell's
	## particles of 2000 into one (16 * 2000 = 32_000, cell 15's 30_000),
	## and the part, above SIZE_MAX_Q, finds no free slot to split into
	## (256 are in use until the compaction after the walk): live 16 + 1 =
	## 17 (255 under the merge before the size rule). The next build reads the
	## count 1 and hands the two parts again as two requests of 699_052 at
	## 3, with one message; nothing waits after. Break: keep the request
	## whole (2_097_157 would be handed again beside the part that was
	## taken), or drop the parts that were not taken.
	var t := _open_tick()
	_lay_nearly_full(t, 0)
	L.build(t)
	t.world.spawn_requests.append({"cell": 5, "substance": H.WATER, "kind": KIND_LIQUID, "amount": 2 * ONE + 5, "energy": 10})
	t.bridge.apply(t.solver, 0, CellTick.spigot_off())
	var twin := t.solver as LiquidTwinSolver
	var held := 0
	for i in range(twin.state.live):
		held += twin.state.particle(i, W_AMOUNT)
	var waiting := []
	for e in t.bridge.waiting:
		waiting.append([int(e["cell"]), int(e["amount"]), int(e["energy"])])
	var got: Array[int] = [int(t.bridge.ledger.handed.get(H.WATER, 0)), t.bridge.ledger.handed_energy, t.bridge.waiting_first, held, twin.state.live]
	var messages := L.build(t)
	var again := []
	for r in t.world.spawn_requests:
		again.append([int(r["cell"]), int(r["amount"]), int(r["energy"])])
	got.append_array([t.bridge.readback.spawns_taken, _pool_messages(messages), t.bridge.waiting.size()])
	var parts := [[5, 699_052, 3], [5, 699_052, 3]]
	var expected: Array[int] = [2_097_157, 10, 1, 1_209_053, 17, 1, 1, 0]
	var ok := got == expected and waiting == parts and again == parts
	var msg := "expected [the water handed, its energy, waiting_first, the particles' amount, live; then the next readback's count, the messages that name the pool, the entries waiting] = %s with the waiting rows and the next tick's requests [cell, amount, energy] both %s; got %s, waiting %s, requests %s" % [
		str(expected), str(parts), str(got), str(waiting), str(again)]
	return H.result("pool_request_above_a_cell_waits_in_parts", ok, msg)


static func _waiting_rows(t: CellTick) -> Array:
	## The bridge's waiting rows as [cell, substance, kind, amount, energy]
	## in their order: a row's books are all five.
	var rows := []
	for e in t.bridge.waiting:
		rows.append([int(e["cell"]), int(e["substance"]), int(e["kind"]), int(e["amount"]), int(e["energy"])])
	return rows


static func _request_rows(w: CellWorld) -> Array:
	## The world's spawn requests as [cell, substance, kind, amount,
	## energy] in their order.
	var rows := []
	for r in w.spawn_requests:
		rows.append([int(r["cell"]), int(r["substance"]), int(r["kind"]), int(r["amount"]), int(r["energy"])])
	return rows


static func _pool_line(messages: PackedStringArray) -> String:
	## The first message that names the pool, "" when there is none.
	for line in messages:
		if line.contains("the particle pool is full"):
			return line
	return ""


static func _books_after_apply(t: CellTick, sub: int) -> Array[int]:
	## [waiting_first, the amount of `sub` handed, the energy handed, the
	## twin's live count, the amount of `sub` its particles hold].
	var twin := t.solver as LiquidTwinSolver
	var held := 0
	for i in range(twin.state.live):
		if twin.state.particle(i, LiquidConstants.W_SUBSTANCE) == sub:
			held += twin.state.particle(i, W_AMOUNT)
	return [t.bridge.waiting_first, int(t.bridge.ledger.handed.get(sub, 0)), t.bridge.ledger.handed_energy, twin.state.live, held]


static func _past_the_pool(sub: int, kind: int, amount: int, energy: int, boundaries: int) -> Array:
	## Boundaries by hand on the open 4x4 tick with 255 water particles
	## laid (one slot free; no substep is run): the build, one request of
	## `amount` of `sub` as `kind` at `energy` into cell 5, the apply; then
	## `boundaries` - 1 more of a build and an apply, and a last build.
	## Returns, for each apply, [the waiting rows after it,
	## _books_after_apply] and, for each build after the first, [the
	## readback's spawns_taken, the tick's requests as the build left them,
	## the message that names the pool, the rows still waiting].
	var t := _open_tick()
	_lay_nearly_full(t, 0)
	L.build(t)
	t.world.spawn_requests.append({"cell": 5, "substance": sub, "kind": kind, "amount": amount, "energy": energy})
	var out := []
	for k in range(boundaries):
		t.bridge.apply(t.solver, k, CellTick.spigot_off())
		out.append([_waiting_rows(t), _books_after_apply(t, sub)])
		var messages := L.build(t)
		out.append([t.bridge.readback.spawns_taken, _request_rows(t.world), _pool_line(messages), t.bridge.waiting.size()])
	return out


static func _repeated(row: Array, count: int) -> Array:
	## `count` copies of the row.
	var rows := []
	for _k in range(count):
		rows.append(row.duplicate())
	return rows


static func _test_pool_request_past_the_pool_waits_unformed() -> Dictionary:
	## A request of more cells than the pool has slots is never formed
	## whole, and what waits keeps its books: its cell, its substance, its
	## kind and its sums to the quantum (liquids design 7.3; rulings R79,
	## R108 and R137 of the plan's ledger; the tests' review of the safety
	## item, Important 1). The bridge keeps as entries only the ones a pool
	## of its capacity could take at this apply, those before the
	## capacity's place in the list handed, and what lies behind them as
	## the rest of its request, one row (LiqSpawn.rest_of). The open 4x4
	## tick, 256 slots, 255 water particles of 2000 laid, one slot free
	## (_past_the_pool). The request: steam as a bubble, 300 * FRAC_ONE + 7
	## = 314_572_807 at energy 3001, into cell 5: 301 parts, the amount
	## 1_045_092 each with 115 odd quanta (301 * 1_045_092 = 314_572_692),
	## the energy 9 each with 292 (301 * 9 = 2709), so the ranks 0 to 114
	## hold 1_045_093 and the rest 1_045_092, and the ranks 0 to 291 hold 10.
	## The first apply. One entry is sure of its slot (256 - 255). The
	## entries 1 to 255 wait one by one: 114 rows of 1_045_093 at 10, then
	## 141 of 1_045_092 at 10. The 45 parts from the place 256 on wait as
	## one row: 314_572_807 less the 256 parts within (256 * 1_045_092 +
	## 115 = 267_543_667) is 47_029_140, at 3001 less (256 * 9 + 256 =
	## 2560) = 441. 256 rows, each of steam as KIND_GAS in cell 5,
	## waiting_first 1. The ledger books the request whole. The spawn
	## stage takes rank 0 (1_045_093 at 10); the walk mends each cell's
	## particles of 2000 into one and the part finds no free slot to split
	## into, so 17 slots are in use (255 under the merge before the size
	## rule, which left the next apply one sure slot; what follows was
	## derived again in the settling plan's amendment Task A7).
	## The second build reads the count 1 and hands the 256 rows again as
	## the tick's requests, in their order, with one message that counts
	## the entries they stand for, 255 + 45 = 300; nothing waits after.
	## The second apply, which takes the rest row as a request. The list
	## is sorted (cell, substance, kind, amount, energy): the 141 rows of
	## 1_045_092, the 114 of 1_045_093, the rest row; the rest divides in
	## 45 parts of 1_045_092 exactly (47_029_140 = 45 * 1_045_092) at 9
	## with 36 odd quanta (441 = 45 * 9 + 36), its rank 0 at 10: 300
	## entries. The readback counted 17, so 256 - 17 = 239 entries are
	## sure: the 141 of 1_045_092 and 98 of the 1_045_093. The entries 239
	## to 255 wait: the other 16 of 1_045_093 and the rest row's first
	## part, 1_045_092 at 10. Behind them the rest of the rest, 44 parts:
	## 45_984_048 at 431. 18 rows, waiting_first 239. The ledger books
	## what was handed, 314_572_807 - 1_045_093 = 313_527_714 at 2991. The
	## stage takes the 239: 141 * 1_045_092 + 98 * 1_045_093 = 249_777_086
	## at 2390, and with the first apply's part the particles hold
	## 250_822_179 of steam at 2400, live 17 + 239 = 256 (no split finds a
	## free slot); with the rows that wait, 16 * 1_045_093 + 1_045_092 +
	## 45_984_048 = 63_750_628 at 16 * 10 + 10 + 431 = 601, that is the
	## request to the quantum: 314_572_807 at 3001.
	## The third build reads the count 239 and hands the 18 rows: 16 + 1 +
	## 44 = 61 entries. And the request no pool can take, sand as
	## sediment, 2^45 quanta at energy 2^33 (33_554_432 parts of FRAC_ONE
	## at 256): one apply, 255 rows of sand as KIND_SEDIMENT at 256 and one
	## row of 2^45 - 256 * 2^20 = 35_184_103_653_376 at 2^33 - 256 * 256 =
	## 8_589_869_056, the count 2^25 - 1 = 33_554_431, live 17 as in the
	## steam's first apply, where every entry formed would be thirty-three
	## million rows (asked only once the first scene held).
	## Break: keep every entry (301 rows, and the second scene does not
	## end), keep the rest as the request whole, let a rest row wait as
	## another substance or another kind than its request's, count at
	## most one of a request's odd quanta in the parts within, or count
	## the rows in the message.
	var steam := [5, H.STEAM, LiquidConstants.KIND_GAS]
	var got := _past_the_pool(H.STEAM, LiquidConstants.KIND_GAS, 300 * ONE + 7, 3001, 2)
	var first_rows := _repeated(steam + [1_045_093, 10], 114)
	first_rows.append_array(_repeated(steam + [1_045_092, 10], 141))
	first_rows.append(steam + [47_029_140, 441])
	var second_rows := _repeated(steam + [1_045_093, 10], 16)
	second_rows.append(steam + [1_045_092, 10])
	second_rows.append(steam + [45_984_048, 431])
	var want := [
		[first_rows, [1, 314_572_807, 3001, 17, 1_045_093]],
		[1, first_rows, "tick build: the particle pool is full, 300 spawn(s) wait for room", 0],
		[second_rows, [239, 313_527_714, 2991, 256, 250_822_179]],
		[239, second_rows, "tick build: the particle pool is full, 61 spawn(s) wait for room", 0],
	]
	var summed := [0, 0]
	for row: Array in second_rows:
		summed[0] += int(row[3])
		summed[1] += int(row[4])
	var huge := []
	var want_huge := []
	if got == want:
		huge = _past_the_pool(H.SAND, LiquidConstants.KIND_SEDIMENT, 1 << 45, 1 << 33, 1)
		var sand := [5, H.SAND, LiquidConstants.KIND_SEDIMENT]
		var huge_rows := _repeated(sand + [ONE, 256], 255)
		huge_rows.append(sand + [35_184_103_653_376, 8_589_869_056])
		want_huge = [
			[huge_rows, [1, 1 << 45, 1 << 33, 17, ONE]],
			[1, huge_rows, "tick build: the particle pool is full, 33554431 spawn(s) wait for room", 0],
		]
	var ok := (got == want and huge == want_huge and not huge.is_empty() and first_rows.size() == 256 and second_rows.size() == 18
		and summed == [63_750_628, 601] and 250_822_179 + 63_750_628 == 300 * ONE + 7)
	var msg := "expected, for 300 cells and 7 quanta of steam at 3001 through two applies, [the waiting rows, [waiting_first, handed, its energy, live, the steam held]] and [the next readback's count, the next tick's requests, the pool's message, the rows waiting after] in turn as derived (256 rows of [5, steam, KIND_GAS, ...] then 18, the rests [47029140, 441] and [45984048, 431], the messages of 300 and 61 spawns), and for 2^45 quanta of sand 255 rows and the rest [35184103653376, 8589869056] with 33554431 spawns; got %s; and %s" % [
		_past_text(got), _past_text(huge)]
	return H.result("pool_request_past_the_pool_waits_unformed", ok, msg)


static func _past_text(out: Array) -> String:
	## _past_the_pool's figures for a message: per apply the count of the
	## waiting rows with the first and the last two and the books, per
	## build its figures with the count of the requests and their last
	## two; "not asked" for an empty list.
	if out.is_empty():
		return "not asked"
	var parts := PackedStringArray()
	for k in range(out.size()):
		var step: Array = out[k]
		if k % 2 == 0:
			var rows: Array = step[0]
			parts.append("apply: %d rows, first %s, last %s, books %s" % [rows.size(), str(rows.slice(0, 1)), str(rows.slice(-2)), str(step[1])])
		else:
			var requests: Array = step[1]
			parts.append("build: taken %d, %d requests ending %s, `%s`, %d waiting" % [int(step[0]), requests.size(), str(requests.slice(-2)),
				String(step[2]), int(step[3])])
	return "; ".join(parts)


static func _test_pool_limited_expansion_packs_as_the_whole() -> Dictionary:
	## The device's packing reads the limited and the whole expansion
	## alike (ruling R149 of 2026-11-12; the tests' review of the safety
	## item, Minor 1): LiquidGpuApply forms LiqSpawn.expand(spawns,
	## capacity), and every reader of the entries on the CPU's side either
	## holds their count to the capacity or asks only whether there is
	## any, so no word that goes up moves for the entries behind the
	## capacity's place. On lists shorter than, at and past a capacity of
	## 256 over 16 cells (sand 900 in cell 2, water n * FRAC_ONE + 7 at
	## 3001 in cell 5, n + 1 parts, steam 700 in cell 9: n + 3 entries, for
	## n = 3, 253, 254, 300 and 1000: 6, 256, 257, 303 and 1003):
	## LiquidApplyLayout.pack_spawns gives the same words for the two, the
	## header's count min(entries, 256) = 6, 256, 256, 256, 256 and six
	## words an entry behind the four of the header (40, 1540 four
	## times); LiquidApplyLayout.covers gives the same three covers at
	## live 0, 1, 100, 255 and 256 (by hand at live 100: [100, 106, 154]
	## for six entries, the splits' cover 106 + 3 * 16; [100, 256, 256]
	## from 156 entries on); the entries handed, min(size, capacity), are
	## the same; and each is empty or not as the other (the hold's
	## question). Break: pack past the capacity, or let a cover read the
	## whole count unheld.
	var capacity := 256
	var cells := 16
	var wrong := PackedStringArray()
	var counts: Array[int] = []
	var sizes: Array[int] = []
	for n: int in [3, 253, 254, 300, 1000]:
		var spawns: Array[Dictionary] = [
			{"cell": 2, "substance": H.SAND, "kind": LiquidConstants.KIND_SEDIMENT, "amount": 900, "energy": 9},
			{"cell": 5, "substance": H.WATER, "kind": KIND_LIQUID, "amount": n * ONE + 7, "energy": 3001},
			{"cell": 9, "substance": H.STEAM, "kind": LiquidConstants.KIND_GAS, "amount": 700, "energy": 7},
		]
		var whole := LiqSpawn.expand(spawns, LiqSpawn.NO_LIMIT)
		var limited := LiqSpawn.expand(spawns, capacity)
		var words := LiquidApplyLayout.pack_spawns(limited, capacity)
		if words != LiquidApplyLayout.pack_spawns(whole, capacity):
			wrong.append("n %d: the packed words differ" % n)
		for live: int in [0, 1, 100, 255, 256]:
			if LiquidApplyLayout.covers(live, limited.size(), cells, capacity) != LiquidApplyLayout.covers(live, whole.size(), cells, capacity):
				wrong.append("n %d: the covers differ at live %d" % [n, live])
		if mini(limited.size(), capacity) != mini(whole.size(), capacity) or limited.is_empty() != whole.is_empty():
			wrong.append("n %d: the entries handed differ" % n)
		counts.append_array([words[0], words.size()])
		sizes.append_array([whole.size(), limited.size()])
	var none: Array[Dictionary] = []
	var empty := [LiqSpawn.expand(none, capacity).size(), LiquidApplyLayout.pack_spawns(LiqSpawn.expand(none, capacity), capacity)]
	var by_hand := [LiquidApplyLayout.covers(100, 6, cells, capacity), LiquidApplyLayout.covers(100, 156, cells, capacity),
		LiquidApplyLayout.covers(100, 1003, cells, capacity)]
	var ok := (wrong.is_empty() and counts == [6, 40, 256, 1540, 256, 1540, 256, 1540, 256, 1540] and sizes == [6, 6, 256, 256, 257, 256, 303, 256, 1003, 256]
		and empty == [0, PackedInt32Array([0, 0, 0, 0])]
		and by_hand == [PackedInt32Array([100, 106, 154]), PackedInt32Array([100, 256, 256]), PackedInt32Array([100, 256, 256])])
	var msg := "expected the packed words and the covers of the limited and the whole expansion equal for lists of 6, 256, 257, 303 and 1003 entries at a capacity of 256, [the header's count, the words] = [6, 40, 256, 1540 x4], [whole, limited] sizes [6, 6, 256, 256, 257, 256, 303, 256, 1003, 256], an empty list as [0, [0, 0, 0, 0]] and the covers at live 100 for 6, 156 and 1003 entries = [[100, 106, 154], [100, 256, 256], [100, 256, 256]]; got %d wrong: %s; counts %s, sizes %s, empty %s, covers %s" % [
		wrong.size(), "; ".join(wrong), str(counts), str(sizes), str(empty), str(by_hand)]
	return H.result("pool_limited_expansion_packs_as_the_whole", ok, msg)


static func _test_pool_count_taken_lies_among_the_entry_rows() -> Dictionary:
	## The build's assert on the readback's count of spawn entries taken
	## is a predicate of its own (ruling R149 of 2026-11-12; the
	## convention since R75): LiquidBridge.taken_among(taken, first, rows,
	## capacity), whether the count lies among the entries that waited one
	## by one, first <= taken <= first + min(rows, capacity - first). The
	## rows behind the capacity's place are the rests of requests (ruling
	## R137), which no pool takes, so a count that reaches one belongs to
	## another list. With 256 rows waiting from the place 1 at a capacity
	## of 256 (the scene of pool_request_past_the_pool_waits_unformed: 255
	## entry rows and a rest row): a count of 1 (none of them taken) and
	## of 256 (every entry row) lie among them, 257 (the rest row) and 0
	## (under the first) do not; two rows from the place 0 take 2 and not
	## 3; and at a capacity of 4 with 3 rows from the place 2, two entry
	## rows, 4 is among them and 5 is not. The build asserts it once, for
	## every count that is not under the first place (ruling R140 of
	## 2026-11-12: a count under it is an apply that ran not at all, which
	## the build handles and says; lost_halted_apply_hands_the_waiting_
	## rows_again): _hand_refused_again's body holds the one line that
	## asserts `lost > 0 or taken_among(taken, waiting_first,
	## waiting.size(), _capacity)`. Break: hold the count to the rows that
	## waited (257 passes), or drop the assert.
	var got: Array[bool] = [LiquidBridge.taken_among(1, 1, 256, 256), LiquidBridge.taken_among(256, 1, 256, 256),
		LiquidBridge.taken_among(257, 1, 256, 256), LiquidBridge.taken_among(0, 1, 256, 256), LiquidBridge.taken_among(2, 0, 2, 256),
		LiquidBridge.taken_among(3, 0, 2, 256), LiquidBridge.taken_among(4, 2, 3, 4), LiquidBridge.taken_among(5, 2, 3, 4)]
	var text := FileAccess.get_file_as_string("res://src/cells/liquid_bridge.gd")
	var pattern: PackedStringArray = ["\\bassert\\(lost > 0 or taken_among\\(taken, waiting_first, waiting\\.size\\(\\), _capacity\\)"]
	var asserting := TestStaticGuards.findings(L.body_of(text, "func _hand_refused_again("), pattern, "_hand_refused_again").size()
	var ok := got == [true, true, false, false, true, false, true, false] and asserting == 1
	var msg := "expected taken_among of (1, 1, 256, 256), (256, 1, 256, 256), (257, 1, 256, 256), (0, 1, 256, 256), (2, 0, 2, 256), (3, 0, 2, 256), (4, 2, 3, 4), (5, 2, 3, 4) = [true, true, false, false, true, false, true, false] and one line of _hand_refused_again that asserts it; got %s and %d" % [
		str(got), asserting]
	return H.result("pool_count_taken_lies_among_the_entry_rows", ok, msg)


static func _test_pool_spawn_stage_forms_what_the_pool_can_take() -> Dictionary:
	## The twin's spawn stage forms as many entries as the pool has free
	## slots and no more (rulings R137 and R152 of 2026-11-12; the tests'
	## re-review of the safety item's fix round, Minor 1). LiqSpawn.run
	## takes its particles from LiqSpawn.entries_for(s, spawns), the first
	## free_slots of the expansion, so that a request of very many cells
	## costs the pool's room and no more. A limit too high changes no
	## result (the stage takes an entry only while a slot is free), so the
	## length of that list is what is held. A request of 300 cells and 7
	## quanta of steam at 3001, 301 parts (the first 115 of 1_045_093, the
	## first 292 at 10), on 4x4 states: with two slots free (254 laid) two
	## entries, the ranks 0 and 1, each 1_045_093 at 10; with the pool full
	## none; with the pool empty 256 of the 301; and a request of three
	## parts into the empty pool its three. run iterates that list and
	## expands nothing itself: its body holds the one line `for entry in
	## entries_for(s, spawns):` and no call of expand. Break: form more
	## than the free slots (free_slots() + 1000 gives 301, 301, 301 and 3),
	## or let run expand for itself.
	var steam: Array[Dictionary] = [{"cell": 5, "substance": H.STEAM, "kind": LiquidConstants.KIND_GAS, "amount": 300 * ONE + 7, "energy": 3001}]
	var small: Array[Dictionary] = [{"cell": 5, "substance": H.WATER, "kind": KIND_LIQUID, "amount": 2 * ONE + 6, "energy": 11}]
	var two_free := L.state(4, 4)
	_lay(two_free, 9, 254, DROP, 0)
	var full := L.state(4, 4)
	_lay(full, 9, 256, DROP, 0)
	var empty := L.state(4, 4)
	var two := LiqSpawn.entries_for(two_free, steam)
	var sizes: Array[int] = [two.size(), LiqSpawn.entries_for(full, steam).size(), LiqSpawn.entries_for(empty, steam).size(),
		LiqSpawn.entries_for(empty, small).size(), two_free.free_slots(), full.free_slots(), empty.free_slots()]
	var first: Array[int] = []
	for e in two.slice(0, 3):
		first.append_array([int(e["amount"]), int(e["energy"]), int(e["rank"])])
	var text := FileAccess.get_file_as_string("res://src/liquids/twin/stage_spawn.gd")
	var body := L.body_of(text, "static func run(")
	var reading: Array[int] = [
		TestStaticGuards.findings(body, PackedStringArray(["\\bfor entry in entries_for\\(s, spawns\\):"]), "run").size(),
		TestStaticGuards.findings(body, PackedStringArray(["\\bexpand\\("]), "run").size()]
	var ok := sizes == [2, 0, 256, 3, 2, 0, 256] and first == [1_045_093, 10, 0, 1_045_093, 10, 1] and reading == [1, 0]
	var msg := "expected entries_for to form [2, 0, 256, 3] entries for the request of 301 parts into pools with [2, 0, 256] free slots and for one of three parts into the empty pool, the two entries [amount, energy, rank] = [1045093, 10, 0, 1045093, 10, 1], and run's body to hold one line that iterates entries_for and no call of expand; got %s, %s and %s" % [
		str(sizes), str(first), str(reading)]
	return H.result("pool_spawn_stage_forms_what_the_pool_can_take", ok, msg)


static func tail_scene() -> CellTick:
	## The waiting tail's scene: the open 4x4 tick with the pool exactly
	## full of water particles of TAIL_DROP = SIZE_MIN_Q = 16_384 at their
	## ambient energy, seventeen in cell 0, sixteen in each of cells 1 to
	## 14 and fifteen in cell 15: 17 + 224 + 15 = 256. Liquid paints: at
	## tick 0, 16_384 into cell 15 and then 16_384 into cell 0; at each of
	## ticks 1 to 4, 16_384 + k into cell 0. No particle and no paint is a
	## sliver (under SIZE_MIN_Q), so the size rule's mend (settling design
	## 6.11) has nothing to join: laid at DROP, slivers, the mend at the
	## first apply joined every cell's particles into one and freed 240
	## slots, and no entry waited past tick 1.
	var t := _open_tick()
	var twin := t.solver as LiquidTwinSolver
	var energy := t.world.ambient_energy_of(TAIL_DROP, H.WATER, t.props)
	for cell in range(16):
		var n := 16
		if cell == 0:
			n = 17
		elif cell == 15:
			n = 15
		_lay(twin.state, cell, n, TAIL_DROP, energy)
	var events := [
		{"tick": 0, "type": "paint", "cell": 15, "substance": H.WATER, "amount": TAIL_DROP, "owner": CellWorld.OWNER_LIQUID},
		{"tick": 0, "type": "paint", "cell": 0, "substance": H.WATER, "amount": TAIL_DROP, "owner": CellWorld.OWNER_LIQUID},
	]
	for k in range(1, 5):
		events.append({"tick": k, "type": "paint", "cell": 0, "substance": H.WATER, "amount": TAIL_DROP + k, "owner": CellWorld.OWNER_LIQUID})
	t.apply_inputs(events)
	return t


static func _test_pool_tail_waits_tick_after_tick() -> Dictionary:
	## A tail that is refused again and again (ruling R108; Task 21a's fix
	## round 1, the review's M3): an entry waits tick after tick, behind
	## newer ones that sort before it, until the pool has room, and the
	## books hold at every hash point. The tail's scene (tail_scene): the
	## pool exactly full, 256 * 16_384 = 4_194_304 of water, and no substep
	## is run, so the pool stays as each boundary leaves it. The boundary's
	## walk (the size rule, settling design 6.11) per cell: the mend finds
	## no sliver (every amount is at least SIZE_MIN_Q); the merge, in a
	## cell above MERGE_ABOVE = 16, joins its lowest-index pair within the
	## spawn amount (two of 16_384 make 32_768); the split finds no cell
	## under SPLIT_BELOW = 4 (each holds 15 or more) and no particle above
	## SIZE_MAX_Q (cell 0's joined particle gathers at most seven of the
	## amounts here, under 7 * 16_389 = 114_723). So the apply of
	## tick 0 joins one pair of cell 0's seventeen and its last compaction
	## frees that one slot, and every apply from tick 1 to tick 5 finds 255
	## slots in use, takes one entry, the first of the canonical order
	## (cell ascending, then amount), into cell 0, which then holds
	## seventeen again, and joins one pair of them: 255 again.
	## tick 0. Requests 16_384 into cell 0 and 16_384 into cell 15, handed
	##   32_768. The readback counted 256, so no entry is sure of a slot:
	##   both wait, waiting_first 0, and the spawn stage, at a full pool,
	##   takes none. World water 4_194_304.
	## tick 1. The readback's count is 0: both are handed again (one
	##   message), with the tick's paint of 16_385: handed 49_153. The
	##   readback counted 255: one entry is sure, cell 0's 16_384; the
	##   16_385 and cell 15's 16_384 wait, waiting_first 1. One is taken.
	## tick 2. The count is 1, which is waiting_first: none of the waiting
	##   entries was taken and both are handed again. The 16_384 is back
	##   through the merge: world water 4_210_688. Handed 16_385 + 16_384 +
	##   16_386 = 49_155; the 16_386 and cell 15's entry wait.
	## ticks 3 and 4. The same, a paint later each: world water 4_227_073
	##   and 4_243_459, handed 49_157 and 49_159, cell 15's entry still
	##   behind the newer paint of cell 0.
	## tick 5. No paint: handed 16_388 + 16_384 = 32_772; the 16_388 is
	##   sure and cell 15's entry waits alone. World water 4_259_846.
	## tick 6. Handed 16_384, the one entry, sure of the slot: nothing
	##   waits. World water 4_276_234. The apply takes it into cell 15,
	##   which then holds sixteen: no cell is above MERGE_ABOVE, nothing
	##   joins, and the pool is full again.
	## tick 7. The entry is in the world, 4_292_618 = 4_194_304 + 16_384 +
	##   16_385 + 16_386 + 16_387 + 16_388 + 16_384; nothing handed, no
	##   message; the readback still reports the last apply's count, 1.
	## The rows are [the world's water, the water handed, the waiting rows
	## as [cell, amount], waiting_first, the readback's spawns_taken, the
	## messages that name the pool]; the books hold at the eight hash
	## points and the particles hold 4_292_618 at the end. Break: hand
	## again only the entries behind the count when the count is
	## waiting_first (the tail is dropped at tick 2).
	var t := tail_scene()
	var books := PackedStringArray()
	var point := L.scene_point(t)
	var rows := []
	for _k in range(8):
		point = L.tick_booked(t, point, books)
		var waiting := []
		for e in t.bridge.waiting:
			waiting.append([int(e["cell"]), int(e["amount"])])
		rows.append([H.total_amount(t.world, H.WATER), int(t.bridge.ledger.handed.get(H.WATER, 0)), waiting, t.bridge.waiting_first,
			t.bridge.readback.spawns_taken, _pool_messages(t.messages)])
	var twin := t.solver as LiquidTwinSolver
	var held := 0
	for i in range(twin.state.live):
		held += twin.state.particle(i, W_AMOUNT)
	var expected := [
		[4_194_304, 32_768, [[0, 16_384], [15, 16_384]], 0, 0, 0],
		[4_194_304, 49_153, [[0, 16_385], [15, 16_384]], 1, 0, 1],
		[4_210_688, 49_155, [[0, 16_386], [15, 16_384]], 1, 1, 1],
		[4_227_073, 49_157, [[0, 16_387], [15, 16_384]], 1, 1, 1],
		[4_243_459, 49_159, [[0, 16_388], [15, 16_384]], 1, 1, 1],
		[4_259_846, 32_772, [[15, 16_384]], 1, 1, 1],
		[4_276_234, 16_384, [], 0, 1, 1],
		[4_292_618, 0, [], 0, 1, 0],
	]
	var ok := rows == expected and books.is_empty() and held == 4_292_618
	var msg := "expected the rows [the world's water, the water handed, the waiting rows, waiting_first, the readback's spawns_taken, the messages that name the pool] of ticks 0 to 7 = %s, the books ok at the eight hash points and 4292618 in the particles at the end; got %s, books %s, %d in the particles" % [
		str(expected), str(rows), str(books), held]
	return H.result("pool_tail_waits_tick_after_tick", ok, msg)


static func mixed_scene() -> CellTick:
	## The spawns, the splits and the spigot of one tick together at a pool
	## near its bound: the 4x4 ring tick with 122 water particles of DROP
	## in cell 9 and 122 in cell 10, two dead particles in cell 9 and two
	## of 300_000 in cell 6 (a split's candidates), 248 slots in use; ten
	## liquid paints of PAINT + k into cell 9 at tick 0 and the scenes'
	## spigot on at tick 0 from the centre of cell 5.
	var t := _tick()
	var twin := t.solver as LiquidTwinSolver
	var energy := t.world.ambient_energy_of(DROP, H.WATER, t.props)
	_lay(twin.state, 9, 122, DROP, energy)
	_lay(twin.state, 10, 122, DROP, energy)
	_lay(twin.state, 9, 2, 0, 0)
	_lay(twin.state, 6, 2, 300_000, t.world.ambient_energy_of(300_000, H.WATER, t.props))
	var events := [{"tick": 0, "type": "spigot", "x_q": POS_ONE + HALF, "y_q": POS_ONE + HALF, "vel_x_q": 0, "vel_y_q": POS_ONE,
		"substance": H.WATER, "rate_q": L.POUR_RATE_Q, "on": true}]
	for k in range(PAINTS):
		events.append({"tick": 0, "type": "paint", "cell": 9, "substance": H.WATER, "amount": PAINT + k, "owner": CellWorld.OWNER_LIQUID})
	t.apply_inputs(events)
	return t


static func _test_pool_room_floor_at_zero() -> Dictionary:
	## The pool's room is never below 0 (ruling R108; design 6.7; Task
	## 21a's fix round 1, the review's M4): LiquidBridge.pool_room() is
	## max(0, capacity - readback.live - the tick's entries - 3 * cells),
	## and the figure under the max goes below 0 as soon as fewer slots are
	## free than the reserve. The mixed scene (mixed_scene), 248 slots in
	## use. After a build alone, no request yet: 256 - 248 - 0 - 48 = -40,
	## and pool_room() is 0. Then the scene's ticks.
	## tick 0. The ten paints are ten entries: 256 - 248 - 10 - 48 = -50,
	##   the room 0, rate_within(0) = 0: the spigot, on, is handed 0. The
	##   entries from 256 - 248 = 8 on wait, two of them. The compaction
	##   drops the two dead particles (246), the spawn stage takes all ten
	##   (256), the two candidates of cell 6 find no free slot at that walk
	##   (no slot a join of the walk frees is free before the compaction
	##   that follows it: the pool is full, 256 alive), and the mend joins
	##   cell 9's 132 slivers (122 of 2000 and the ten paints, 344_045) into
	##   two particles, the most SIZE_MAX_Q allows, and cell 10's 122 into
	##   one of 244_000: 2 + 2 + 1 = 5 (34 under the merge before the size
	##   rule, which left sixteen in each of cells 9 and 10).
	## tick 1. The readback counts 5 (the spigot appended nothing): the
	##   room is 256 - 5 - 0 - 48 = 203, twelve slots and more, and the
	##   spigot is handed the setting's 524_288.
	## Through six ticks, a substep at a time: the books hold at every hash
	## point and the slots in use rise above tick 0's 5 (the spigot's
	## stream) and never pass the pool's 256. Break: leave
	## the floor out (a negative room reaches rate_within, whose assert
	## stops the tick). That a merge's dead slot is in use until the
	## compaction is not this scene's to show (its splits are tried before
	## its merges): pool_dead_slot_is_in_use holds that law.
	var bare := mixed_scene()
	L.build(bare)
	var floor_alone := bare.bridge.pool_room()
	var raw_alone := POOL - bare.bridge.readback.live - (LiquidConstants.SPLIT_BELOW - 1) * 16
	var got: Array[int] = [raw_alone, floor_alone]
	var books := PackedStringArray()
	var most := 0
	if floor_alone == 0:
		var t := mixed_scene()
		var twin := t.solver as LiquidTwinSolver
		var point := L.scene_point(t)
		for k in range(6):
			point = L.tick_booked(t, point, books)
			if k < 2:
				var handed: int = twin.state.spigot["rate_q"]
				got.append_array([t.bridge.readback.live, LiqSpawn.entries_of(t.world.spawn_requests), t.bridge.pool_room(), handed,
					t.bridge.waiting.size(), t.bridge.waiting_first, twin.live_count()])
			for sub in range(SUBSTEPS):
				t.run_substeps(sub, 1)
				most = maxi(most, twin.live_count())
	var expected: Array[int] = [-40, 0, 248, 10, 0, 0, 2, 8, 5, 5, 0, 203, L.POUR_RATE_Q, 0, 0]
	var ok := got.slice(0, expected.size()) == expected and got.size() == expected.size() + 1 and books.is_empty() and most > 5 and most <= POOL
	var msg := "expected [the figure under the floor and the room after a build alone; then for tick 0 the readback's live count, the tick's entries, the room, the rate handed, the entries waiting, waiting_first and live after the apply; for tick 1 the same but for its live after the apply] = %s, the books ok over six ticks and the most slots in use after any substep above 5 and at most 256; got %s, books %s, most %d" % [
		str(expected), str(got), str(books), most]
	return H.result("pool_room_floor_at_zero", ok, msg)
