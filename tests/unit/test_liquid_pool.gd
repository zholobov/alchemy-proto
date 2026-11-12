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
## Every expected quantum is derived by hand in its test's comment (exact
## T1) and every assertion is an integer equality. The grids are 4x4, 16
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
## The 4x4 grid's pool: 16 cells at MERGE_ABOVE = 16 slots.
const POOL := 256
## The amount of a particle laid by hand in the scenes: 124 of them are
## 248_000, under FLUID_FILL_Q = 524_288, so their cell is AIR and the
## floor carries them (ruling R25): they rest from the first substep.
const DROP := 2000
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


static func _test_pool_capacity_one_definition() -> Dictionary:
	## The pool's size is one definition (ruling R108): LiquidState.
	## capacity_of(width, height) is every cell at MERGE_ABOVE = 16 slots,
	## the state holds it as `capacity`, and the GPU solver's capacity_of,
	## which sizes its particle buffer, is that function. 4x4: 16 * 16 =
	## 256; 3x2: 6 * 16 = 96; the sandbox's 96x72: 6912 * 16 = 110_592.
	## free_slots is what the pool has left: 256 on an empty 4x4 state, 253
	## after three particles, and 0, never less, at 256. Break: size the
	## device's buffer by another count than the twin's bound (the two
	## capacities part), or count the free slots from the cells.
	var s := L.state(4, 4)
	var empty := s.free_slots()
	_lay(s, 9, 3, DROP, 0)
	var three := s.free_slots()
	_lay(s, 9, 253, DROP, 0)
	var got: Array[int] = [LiquidState.capacity_of(4, 4), s.capacity, LiquidGpuFrame.capacity_of(4, 4), LiquidState.capacity_of(3, 2),
		LiquidGpuFrame.capacity_of(3, 2), LiquidState.capacity_of(96, 72), LiquidGpuFrame.capacity_of(96, 72), empty, three, s.live,
		s.free_slots()]
	var expected: Array[int] = [POOL, POOL, POOL, 96, 96, 110_592, 110_592, 256, 253, 256, 0]
	var msg := "expected [the 4x4 capacity by the state's function, the state's member and the GPU solver's function, the 3x2 capacity by both, the 96x72 capacity by both, the free slots of an empty state, with three particles, live and the free slots at 256] = %s; got %s" % [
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


static func _split_state(crowd: int, upper: int, lower: int) -> LiquidState:
	## The split's fixture, a 4x4 state: `crowd` water particles of 70_000
	## in cell 5 (above MERGE_ABOVE, and no two of them within the spawn
	## amount, 140_000 against 131_072, so nothing merges), then `upper`
	## particles of 300_000 in cell 9 and `lower` in cell 10, each above the
	## spawn amount in a cell under SPLIT_BELOW. The lists are built.
	var s := L.state(4, 4)
	_lay(s, 5, crowd, 70_000, 700)
	_lay(s, 9, upper, 300_000, 3000)
	_lay(s, 10, lower, 300_000, 3000)
	LiqCellLists.run(s)
	return s


static func _test_pool_split_waits_for_a_free_slot() -> Dictionary:
	## The split at a full pool (ruling R108; design 5): a particle splits
	## only while the pool has a free slot, cells in index order and a
	## cell's particles in list order; a split that does not happen changes
	## nothing and is tried again at a later boundary. _split_state: the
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
	var full := _split_state(254, 1, 1)
	var before := full.particles.duplicate()
	var changed_full := LiqMergeSplit.run(full, 3, 42)
	var same := full.particles == before
	var one := _split_state(253, 1, 1)
	var changed_one := LiqMergeSplit.run(one, 3, 42)
	var two := L.state(4, 4)
	_lay(two, 5, 252, 70_000, 700)
	_lay(two, 9, 2, 300_000, 3000)
	_lay(two, 5, 1, 70_000, 700)
	LiqCellLists.run(two)
	var changed_two := LiqMergeSplit.run(two, 3, 42)
	full.set_particle(253, W_AMOUNT, 0)
	LiqCompact.run(full)
	LiqCellLists.run(full)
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
	## be caught, so the test reads the asserting line in its place (the
	## static guards' scanner, comments and messages left out): one line of
	## LiqSpigot.run asserts on free_slots. And a tick the law cut never
	## trips it: on a 4x4 state with 244 particles and the scenes' spigot
	## (524_288 a tick: one particle a substep) twelve substeps append
	## twelve, live 256, the pool exactly full. Break: drop the assert (the
	## twin's buffer grows past the device's), or compare with the capacity
	## less one.
	var text := FileAccess.get_file_as_string("res://src/liquids/twin/stage_spigot.gd")
	var pattern: PackedStringArray = ["\\bassert\\(.*\\bfree_slots\\("]
	var asserting := TestStaticGuards.findings(L.body_of(text, "static func run("), pattern, "run").size()
	var s := L.state(4, 4)
	_lay(s, 9, 244, DROP, 0)
	s.spigot = {"on": true, "x_q": POS_ONE + HALF, "y_q": POS_ONE + HALF, "vel_x_q": 0, "vel_y_q": POS_ONE, "substance": H.WATER,
		"rate_q": L.POUR_RATE_Q, "carry": 0}
	for k in range(SUBSTEPS):
		LiqSpigot.run(s, 0, k, 42)
	var got: Array[int] = [asserting, s.live, s.free_slots(), s.spigot_amount]
	var expected: Array[int] = [1, 256, 0, L.POUR_RATE_Q]
	var msg := "expected [the lines of LiqSpigot.run that assert on free_slots, live, the free slots and the spigot's amount sum after a tick of twelve particles into twelve slots] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("pool_spigot_stage_asserts_its_slots", got == expected, msg)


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
	##     tick's substeps append twelve particles: the boundary's merge
	##     left 16 in each of cells 9 and 10 (98 particles of 2000 merge
	##     down to MERGE_ABOVE), so live is 32 + 12 = 44.
	## (b) 197 laid: room 11, under one particle a substep: the rate handed
	##     is 0 and nothing is appended, live 32; the setting keeps
	##     524_288.
	## (c) 190 laid and six paints of 1000 (six entries): room 256 - 190 - 6
	##     - 48 = 12: handed 524_288; live 32 + 12 = 44 (the six paints
	##     merged into cell 9's sixteen).
	## (d) 190 laid and seven paints: room 11: handed 0, live 32.
	## pool_room is read after the tick, on the same readback and requests:
	## 12, 11, 12, 11. Break: leave the reserve out ((b) would be handed
	## the rate at a room of 59), leave the tick's entries out ((d) reads
	## 12), cut the setting itself, or read the live count of the solver
	## after its apply (the GPU's tick does not know it).
	var rows: Array = [_spigot_handed(196, 0), _spigot_handed(197, 0), _spigot_handed(190, 6), _spigot_handed(190, 7)]
	var expected: Array = [[L.POUR_RATE_Q, L.POUR_RATE_Q, 12, 44], [0, L.POUR_RATE_Q, 11, 32], [L.POUR_RATE_Q, L.POUR_RATE_Q, 12, 44],
		[0, L.POUR_RATE_Q, 11, 32]]
	var msg := "expected [the rate handed, the setting's rate, the pool's room, live after the substeps] of 196 laid, 197 laid, 190 laid with six paints and 190 with seven = %s; got %s" % [
		str(expected), str(rows)]
	return H.result("pool_spigot_cut_to_the_pools_room", rows == expected, msg)


static func _refusal_scene() -> CellTick:
	## The refusal's scene: the 4x4 tick with 124 water particles of DROP
	## at rest in cell 9, 124 in cell 10 (248_000 a cell, each at the
	## ambient energy of its amount) and two dead particles (amount 0) in
	## cell 9, 250 slots in use; and ten liquid paint events into cell 9 at
	## tick 0, of PAINT + k.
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
	## refusal's scene (_refusal_scene), 256 slots:
	## tick 0. The build's readback counts 250 slots in use (248 live and
	##   two dead) and enters water 248 * 2000 = 496_000. The ten paints
	##   are ten requests into cell 9, 100_045 in all, in the canonical
	##   order by amount. At the apply the bridge keeps the entries from
	##   256 - 250 = 6 on, four of them (waiting_first 6): the six before
	##   are sure of a slot. The solver's compaction drops the two dead
	##   particles, so 248 slots are in use and the spawn stage takes 256 -
	##   248 = 8 entries and refuses two, the paints of 10_008 and 10_009.
	##   The merge then leaves 16 particles in each cell (132 and 124
	##   particles, every pair within the spawn amount), live 32. At the
	##   hash point: the world's water 496_000, handed 100_045.
	## tick 1. The readback's spawns_taken is 8, so the bridge hands the
	##   entries from the eighth on again, 10_008 + 10_009 = 20_017, with
	##   one message that names the pool, and the merge returns the eight
	##   taken, 10_000 + ... + 10_007 = 80_028: the world's water 576_028,
	##   handed 20_017. The pool has room (32 in use), nothing waits, and
	##   the two are taken; the merge joins two pairs of cell 9's eighteen,
	##   so live is 32 again.
	## tick 2. The readback's spawns_taken is 2 and the merge returns them:
	##   the world's water 596_045 = 496_000 + 100_045, nothing handed,
	##   nothing waiting, no message.
	## The books (LiquidTestHelpers.books_hold) hold at the three hash
	## points, chained from the scene's start, and the waiting rows at tick
	## 0's hash point are the paints of 10_006 to 10_009 in cell 9. Break:
	## drop the refused tail (tick 2's water is 576_028 and the books name
	## the 20_017), hand the whole waiting list again (the paints of 10_006
	## and 10_007 enter twice: 616_058), or keep waiting entries the pool
	## took for sure.
	var t := _refusal_scene()
	var books := PackedStringArray()
	var rows := []
	var at := L.tick_booked(t, L.scene_point(t), books)
	var start_rows := _rows(t.bridge.waiting)
	rows.append([H.total_amount(t.world, H.WATER), int(t.bridge.ledger.handed.get(H.WATER, 0)), t.bridge.waiting.size(),
		t.bridge.waiting_first, t.bridge.readback.spawns_taken, t.solver.live_count(), 0])
	t.run_substeps()
	rows.append_array(_refusal_run(t, at, 2, books))
	var expected := [[496_000, 100_045, 4, 6, 0, 32, 0], [576_028, 20_017, 0, 0, 8, 32, 1], [596_045, 0, 0, 0, 2, 32, 0]]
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
	var t := _refusal_scene()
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
	(probe_rows[0] as Dictionary)["amount"] = 1
	var kept_on_bridge: int = t.bridge.waiting[0]["amount"]
	var second_probe: Dictionary = t.bridge.save()
	var probed := L.loaded(t, "bridge", Vessel.new())
	probed.bridge.load(second_probe, probed.solver)
	var second_rows: Array = second_probe["waiting"]
	(second_rows[0] as Dictionary)["amount"] = 1
	var kept_on_loaded: int = probed.bridge.waiting[0]["amount"]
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
	var expected_rows := [[576_028, 20_017, 0, 0, 8, 32, 1], [596_045, 0, 0, 0, 2, 32, 0]]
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
	## by hand differs, and the hash with one waiting amount changed
	## differs too. A bridge with nothing waiting folds nothing: the hash
	## of a tick whose pool is not near its bound is the world's folded
	## with the solver's, as it was (the scene's own tick 2, where nothing
	## waits, hashes as that fold). Break: leave the waiting list out of
	## the hash (two states that differ in what waits hash alike), or fold
	## a count for an empty list (every golden hash moves).
	var first := _refusal_scene()
	var second := _refusal_scene()
	var hashes: Array[int] = []
	var again: Array[int] = []
	var emptied := 0
	var altered := 0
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
			var amount: int = kept[0]["amount"]
			kept[0]["amount"] = amount + 1
			altered = second.state_hash()
			kept[0]["amount"] = amount
		first.run_substeps()
		second.run_substeps()
	var plain := FixedMath.fnv1a64(first.world.state_hash(), first.solver.state_hash())
	var distinct := hashes[0] != hashes[1] and hashes[1] != hashes[2] and hashes[0] != hashes[2]
	var ok := (hashes == again and distinct and emptied != hashes[0] and altered != hashes[0] and emptied != altered
		and first.bridge.waiting.is_empty() and first.state_hash() == plain)
	var msg := "expected the two runs' hashes equal at the three hash points and distinct between them, the hash at tick 0 different with the waiting list emptied and with one waiting amount changed, and the hash where nothing waits to be the world's folded with the solver's; got %s and %s, emptied %d, altered %d, waiting at the end %d, the last hash %d against the plain fold %d" % [
		str(hashes), str(again), emptied, altered, first.bridge.waiting.size(), first.state_hash(), plain]
	return H.result("pool_refusal_hashed_and_repeats", ok, msg)


static func _test_pool_held_readback_reports_the_last_apply() -> Dictionary:
	## The count of spawn entries a readback reports is the last apply's,
	## on a readback the solver holds too (rulings R108 and R31): the
	## bridge reads it at every build to hand the refused tail again, and
	## a held readback handed back with the count it was built with would
	## name a tail of an apply that is no longer the last. A twin on the
	## 4x4 ring with one water particle of 2000 at rest on the floor of
	## cell 9: the mask wakes it, the first substep of the tick runs and
	## leaves it asleep, and the other eleven are skipped. The last apply
	## is said to have taken three entries (the solver's field: the scene
	## has no room to take three and rest). The readback is built and
	## reports 3, one readback counted. Then an apply that hands no spawn,
	## no edit and the spigot off: it takes 0 entries and wakes nothing, so
	## the next readback is the held one, the same object, none counted,
	## and it reports 0. Break: leave the count on the held readback as it
	## was built (3: the bridge would hand a tail again that was taken).
	var solver := LiquidTwinSolver.new()
	solver.setup(4, 4, L.props(), 42)
	solver.set_obstacles(_world().mask)
	_lay(solver.state, 9, 1, DROP, 1000)
	solver.run_substeps(0, SUBSTEPS)
	solver.set("_spawns_taken", 3)
	var built := solver.readback()
	var first: Array[int] = [built.spawns_taken, solver.readbacks_run(), solver.substeps_run(), solver.substeps_skipped()]
	var no_spawns: Array[Dictionary] = []
	var off := {"on": false, "x_q": 0, "y_q": 0, "vel_x_q": 0, "vel_y_q": 0, "substance": 0, "rate_q": 0}
	solver.apply(LiquidEdits.new(), no_spawns, off, 1)
	var held := solver.readback()
	var second: Array[int] = [held.spawns_taken, solver.readbacks_run(), 1 if held == built else 0, held.live]
	var ok := first == [3, 1, 1, 11] and second == [0, 1, 1, 1]
	var msg := "expected [spawns taken, readbacks built, substeps run, skipped] = [3, 1, 1, 11] of the readback built at rest and [spawns taken, readbacks built, the same readback, live] = [0, 1, 1, 1] of the held one after an apply that handed no spawn; got %s and %s" % [
		str(first), str(second)]
	return H.result("pool_held_readback_reports_the_last_apply", ok, msg)
