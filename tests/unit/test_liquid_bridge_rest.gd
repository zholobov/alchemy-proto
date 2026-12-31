class_name TestLiquidBridgeRest
extends RefCounted
## The differential tests of the bridge at rest (liquids design
## 2026-11-02, sections 3, 6.4, 7.3 and 7.4; plan Task 22b of 2026-11-15,
## ruling R132): the bridge makes no build where the build is the
## identity, walks the cells that can differ where it builds, and makes
## neither the handoff pass's rest walk nor the apply's SET_ENERGY walk
## while the liquid rests; and no result moves. What "no result" is held
## against, tick for tick, on the twin:
##   fast   the tick as it is;
##   built  the same tick with the bridge's seam set (_never_rests): the
##          build is made at every tick and rested is never true, so
##          every walk is made, in its new form;
##   was    the tick with the bridge and the handoff pass in the form
##          they had before the task (ReferenceLiquidBridge and
##          ReferenceHandoffPass: the texts of commit e6d1eae), every
##          step over every cell of the world.
## A scene is made three times, once for each, run step by step, and
## behind every step the built and the was runs are compared with the
## fast one on everything a tick leaves (_differ): the world's arrays and
## its state hash, the spawn requests, the bridge's ledger, the messages,
## the sleeper's three flags a chunk, the edits sent, the entries that
## wait with their first place and the count sure of a slot, the carried
## rows, the obstacle mask, the refused energies, the bridge's save, the
## solver's state hash, the tick's state hash, the tick's index and its
## logged inputs. fast against built is the skip's own differential: a
## build not made where it would have differed turns it red. fast against
## was holds the walks, and with them that the whole is the tick it was.
##
## What each scene reaches is pinned (the dispatch's word: a scene that
## does not reach its clause proves nothing): the bridge keeps, for every
## build, the clauses of LiquidBridge._build_is_identity that failed, as
## bits of `denied` (1 the readback is another object, 2 it brings a flow
## or a row is carried, 4 the last build said something, 8 the last apply
## stirred the solver, 16 a chunk that holds liquid is awake or one beside
## it is marked, 32 the sleeper is another than the last build's or has
## not begun one tick since), 0 when the build was not made. A scene pins
## the fast
## run's row of those figures, one a tick, with its counts of builds run
## and builds not made; the built run reads the same row and makes every
## build. The rows are pinned by replay; what each stands for is said in
## its test. A scene that stands on one clause shows a tick where that
## clause alone fails (the figure is the clause's bit and nothing else)
## and the build that is then made differs from none: the mutant that
## drops the clause makes the fast run rest there and the differential
## red (the task's mutation log has each).
##
## What a build does before it reads the merge (the waiting spawn entries
## handed again, the line of an apply that ran not at all) is held at a
## tick whose build is not made by two scenes on the stub, since a solver
## of production wakes on an apply that hands it spawns and builds its
## readback anew (fix round 1, 2026-11-22: the tests review's Important
## 1). The same round's clause 6 has its scenes in ticks run with no
## solver attached, and a merge slot of no amount, which the build now
## says at every tick and the bridge as it was did not, has a scene in
## which the was run is held to differ in its messages alone.
##
## Every scene is small (the twin's cost is the suite's): the golden
## scene and three of the scenario suite's on the 16x12 cauldron, ring
## worlds of a few chunks with a twin over them, and the stub solver that
## hands the readbacks a test lays, for what no solver that keeps its
## word does (a readback handed again with a flow on it, or behind an
## edit) and for the crowd, a room of merges laid from a stream of
## numbers, which holds the walks to their old forms over more kinds of
## cell at once than a pool of the twin's shows.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const KIND_LIQUID := LiquidConstants.KIND_LIQUID
const KIND_GAS := LiquidConstants.KIND_GAS
const KIND_SEDIMENT := LiquidConstants.KIND_SEDIMENT
const GAS := CellWorld.OWNER_GAS
const POWDER := CellWorld.OWNER_POWDER
const LIQUID := CellWorld.OWNER_LIQUID
## The three runs of a scene.
const FAST := 0
const BUILT := 1
const WAS := 2
const MODES: PackedStringArray = ["fast", "built", "was"]
## The clauses' bits in LiquidBridge.denied.
const OBJECT := 1
const BRINGS := 2
const SAID := 4
const STIRRED := 8
const AWAKE := 16
const GAP := 32
## The line a lost solver says of itself (TestLiquidLost.LOST_LINE's).
const LOST_LINE := "the solver is lost: in readback, the read of 15200 words of `readback` brought 0 in its word 9 where 37 was chosen for this read (zeros: the device did not complete the read)"
const REFUSED_LINE := "the solver is not set up: its substance table was refused: Void (id 9): density_q 0 is not above 0 (a particle's buoyancy divides by it)"


static func run_tests() -> Array:
	return [
		_test_golden_scene_three_ways(),
		_test_water_laid_on_mercury_three_ways(),
		_test_stream_washes_sand_three_ways(),
		_test_crowd_of_laid_readbacks_three_ways(),
		_test_cells_entered_alone_are_marked_as_before(),
		_test_resting_pool_is_not_built(),
		_test_trapped_gas_under_a_pool(),
		_test_refused_portion_is_built_at_every_tick(),
		_test_carried_portion_is_built_until_it_enters(),
		_test_fifth_substance_three_ways(),
		_test_slot_of_no_amount_is_said_at_every_tick(),
		_test_sky_slot_three_ways(),
		_test_direct_entries_beside_a_sky_cell_three_ways(),
		_test_direct_entries_beside_an_entered_cell_three_ways(),
		_test_entries_waiting_for_the_pool(),
		_test_waiting_entries_are_handed_again_at_a_tick_of_no_build(),
		_test_lost_spawns_are_said_at_a_tick_of_no_build(),
		_test_gas_painted_into_a_resting_cell(),
		_test_painted_air_is_answered_in_the_tick_of_no_build(),
		_test_burner_under_a_resting_pool(),
		_test_load_in_the_middle(),
		_test_load_into_a_bridge_that_built(),
		_test_tick_that_does_not_run_stands_still(),
		_test_ticks_without_a_solver_force_a_build(),
		_test_mask_is_formed_whole_behind_ticks_without_a_solver(),
		_test_another_sleeper_forces_a_build(),
		_test_rests_is_asked_of_the_builds_sleeper_in_its_tick(),
		_test_halted_apply_and_a_load_behind_it(),
		_test_far_activity_leaves_the_pool_at_rest(),
		_test_activity_beside_the_pool_builds(),
		_test_exit_opened_across_a_chunk_border_builds(),
		_test_mask_changed_under_sediment_is_answered(),
		_test_mask_follows_an_erosion_in_a_chunk_asleep(),
		_test_trace_painted_behind_the_liquid_builds(),
		_test_portion_written_by_a_pass_builds(),
		_test_carried_row_laid_by_hand_builds(),
		_test_flow_on_a_readback_handed_again_builds(),
		_test_edit_behind_a_readback_handed_again_builds(),
		_test_readback_handed_again_is_the_held_one(),
		_test_readback_slots_are_taken_from_the_first(),
		_test_spawn_expansion_from_a_place(),
		_test_carried_rows_in_cell_order(),
		_test_direct_paths_write_the_worlds_own_words(),
		_test_premises_of_the_walks_are_asserted(),
	]


static func dress(t: CellTick, mode: int) -> CellTick:
	## Makes a tick, before its first tick, the run of its mode: as it is
	## (FAST), with the bridge's seam set (BUILT), or with the bridge and
	## the handoff pass as they were before the task (WAS).
	match mode:
		BUILT:
			t.bridge.set("_never_rests", true)
		WAS:
			t.bridge = ReferenceLiquidBridge.new(t.world, t.props)
			t.handoffs = ReferenceHandoffPass.new()
	return t


static func _edit_rows(e: LiquidEdits) -> Array[int]:
	## The edits as [cell, kind, a, b, c, d, ...] in their order.
	var rows: Array[int] = []
	for i in range(e.size()):
		rows.append_array([e.cell[i], e.kind[i], e.a[i], e.b[i], e.c[i], e.d[i]])
	return rows


static func _differ(a: CellTick, b: CellTick) -> PackedStringArray:
	## The names of what two ticks hold differently (the header's list),
	## none when they stand alike.
	var names := PackedStringArray()
	var aw := a.world
	var bw := b.world
	if aw.state_hash() != bw.state_hash():
		names.append("the world's hash")
	var arrays: Array = [["substance", aw.substance, bw.substance], ["amount", aw.amount, bw.amount], ["owner", aw.owner, bw.owner],
		["solvent", aw.solvent, bw.solvent], ["count", aw.count, bw.count], ["energy", aw.energy, bw.energy],
		["fall_carry", aw.fall_carry, bw.fall_carry], ["rise_carry", aw.rise_carry, bw.rise_carry], ["settled", aw.settled, bw.settled],
		["sleep.changed", a.sleep.changed, b.sleep.changed], ["sleep.active", a.sleep.active, b.sleep.active],
		["sleep.heat_active", a.sleep.heat_active, b.sleep.heat_active],
		["obstacle_mask", a.bridge.obstacle_mask, b.bridge.obstacle_mask],
		["refused energies", a.bridge.get("_refused_energy"), b.bridge.get("_refused_energy")]]
	for row: Array in arrays:
		if row[1] != row[2]:
			names.append(String(row[0]))
	var al := a.bridge.ledger
	var bl := b.bridge.ledger
	var plain: Array = [["spawn requests", aw.spawn_requests, bw.spawn_requests], ["overflow_count", aw.overflow_count, bw.overflow_count],
		["messages", a.messages, b.messages], ["spigot_in", al.spigot_in, bl.spigot_in], ["spigot_energy_in", al.spigot_energy_in, bl.spigot_energy_in],
		["handed", al.handed, bl.handed], ["handed_energy", al.handed_energy, bl.handed_energy], ["paint_in", al.paint_in, bl.paint_in],
		["paint_energy_in", al.paint_energy_in, bl.paint_energy_in], ["sky_out", al.sky_out, bl.sky_out],
		["sky_energy_out", al.sky_energy_out, bl.sky_energy_out], ["edits sent", _edit_rows(a.bridge.sent), _edit_rows(b.bridge.sent)],
		["edits queued", a.bridge.edits.size(), b.bridge.edits.size()], ["waiting", a.bridge.waiting, b.bridge.waiting],
		["waiting_first", a.bridge.waiting_first, b.bridge.waiting_first], ["sure", a.bridge.get("_sure"), b.bridge.get("_sure")],
		["carried_over", a.bridge.carried_over, b.bridge.carried_over], ["the bridge's save", a.bridge.save(), b.bridge.save()],
		["the solver's hash", a.solver.state_hash(), b.solver.state_hash()], ["the tick's hash", a.state_hash(), b.state_hash()],
		["tick_index", a.tick_index, b.tick_index], ["inputs", a.inputs, b.inputs], ["pending", a.pending, b.pending],
		["pending_spigot", a.pending_spigot, b.pending_spigot], ["burner", a.heat.burner_on, b.heat.burner_on]]
	for row: Array in plain:
		if row[1] != row[2]:
			names.append(String(row[0]))
	return names


static func _tick(state: Dictionary) -> void:
	## One tick of a run to its hash point: the substeps the last tick that
	## ran owes, then run_tick. A tick that does not run owes none.
	var t: CellTick = state["tick"]
	if state["owes"]:
		t.run_substeps()
	var index := t.tick_index
	t.run_tick()
	state["owes"] = t.tick_index != index


static func run_alike(make: Callable, script: Array) -> Dictionary:
	## Runs a scene three ways. make.call(mode) gives the scene's tick,
	## dressed for the mode, with its events queued. `script` is the run:
	## an int is that many ticks, each to its hash point (_tick); a
	## Callable is a hand laid on the scene between two ticks, called for
	## each run as step.call(state, mode), state being {"tick": the run's
	## CellTick, which the hand may replace by another (a load), "owes":
	## whether the run owes the last tick's substeps}. Behind every tick
	## and every hand the built and the was runs are compared with the
	## fast one (_differ). Returns {"differ": one line for each step at
	## which a run differed, with what; "denied": the fast run's
	## LiquidBridge.denied behind each tick of the script, 0 where the
	## build was not made; "built_denied": the built run's; "counts":
	## [the fast run's builds run, its builds not made, the built run's
	## builds not made]; "ticks": the three ticks as they stand}.
	var states: Array[Dictionary] = []
	for mode in range(MODES.size()):
		var made: CellTick = make.call(mode)
		states.append({"tick": made, "owes": false})
	var differ := PackedStringArray()
	var denied: Array[int] = []
	var built_denied: Array[int] = []
	var run := 0
	var skipped := 0
	var built_skipped := 0
	var step_index := 0
	for step: Variant in script:
		var repeats := 1
		if step is int:
			repeats = step
		for _n in range(repeats):
			var before: Array[int] = []
			for mode in range(MODES.size()):
				var of_mode: CellTick = states[mode]["tick"]
				before.append_array([int(of_mode.bridge.builds_run), int(of_mode.bridge.builds_skipped)])
				if step is int:
					_tick(states[mode])
				else:
					var hand: Callable = step
					hand.call(states[mode], mode)
			var fast: CellTick = states[FAST]["tick"]
			for mode in range(1, MODES.size()):
				var other: CellTick = states[mode]["tick"]
				var names := _differ(fast, other)
				if not names.is_empty():
					differ.append("step %d (tick %d), %s: %s" % [step_index, fast.tick_index, MODES[mode], ", ".join(names)])
			if step is int:
				var built: CellTick = states[BUILT]["tick"]
				var built_made := int(built.bridge.builds_run) + int(built.bridge.builds_skipped) - before[2] - before[3]
				var fast_made := int(fast.bridge.builds_run) + int(fast.bridge.builds_skipped) - before[0] - before[1]
				denied.append(int(fast.bridge.denied) if fast_made > 0 else -1)
				built_denied.append(int(built.bridge.denied) if built_made > 0 else -1)
				run += int(fast.bridge.builds_run) - before[0]
				skipped += int(fast.bridge.builds_skipped) - before[1]
				built_skipped += int(built.bridge.builds_skipped) - before[3]
			step_index += 1
	var ticks: Array[CellTick] = []
	for state in states:
		var of_state: CellTick = state["tick"]
		ticks.append(of_state)
	var counts: Array[int] = [run, skipped, built_skipped]
	return {"differ": differ, "denied": denied, "built_denied": built_denied, "counts": counts, "ticks": ticks}


static func _alike(result: Dictionary) -> bool:
	## Whether a scene's three runs stood alike at every step and the built
	## run read the fast run's row of clauses and made every build.
	var differ: PackedStringArray = result["differ"]
	var counts: Array[int] = result["counts"]
	return differ.is_empty() and result["denied"] == result["built_denied"] and counts[2] == 0


static func _said(result: Dictionary) -> String:
	## What a scene's test prints of its runs.
	var differ: PackedStringArray = result["differ"]
	return "the clauses denied a tick %s (the built run's %s), [builds run, builds not made, the built run's not made] %s, %d step(s) differing: %s" % [
		str(result["denied"]), "the same" if result["denied"] == result["built_denied"] else str(result["built_denied"]),
		str(result["counts"]), differ.size(), "; ".join(differ.slice(0, 3))]


static func _load(state: Dictionary, mode: int) -> void:
	## A hand of a script: the run's tick saved at its hash point and
	## loaded (LiquidTestHelpers.loaded: a new world, tick, twin and
	## bridge), dressed for the mode before the bridge takes its save. The
	## loaded tick owes the substeps the saved one owed.
	var t: CellTick = state["tick"]
	var bare: bool = state.get("bare", false)
	var loaded := L.loaded(t, "bridge", Vessel.new() if bare else null)
	dress(loaded, mode)
	loaded.bridge.load(t.bridge.save(), loaded.solver)
	state["tick"] = loaded


static func _refused_tick(state: Dictionary, why: String) -> PackedStringArray:
	## A hand of a script: one call of run_tick with a stub that cannot be
	## used (told `why`) in the solver's place, the run's own solver put
	## back behind it; returns the tick's messages. The substeps the last
	## tick that ran owes are run first, on the run's own solver, as a loop
	## runs them before the next boundary; the call's own substeps are
	## asked of the stub, which runs none, and the run owes none behind it.
	var t: CellTick = state["tick"]
	if state["owes"]:
		t.run_substeps()
		state["owes"] = false
	var own := t.solver
	var stub := StubLiquidSolver.new()
	stub.why = why
	t.solver = stub
	t.run_tick()
	var said := t.messages.duplicate()
	t.run_substeps()
	t.solver = own
	return said


static func _calm(mode: int) -> CellTick:
	## The scenes' pool at rest: the calm filled pool of the scenario suite
	## on the 16x12 cauldron (eight cells of water at rest in the floor row
	## and the well, 64 particles, the pressure at 0), dressed for the
	## mode.
	return dress(TestLiquidScenarios.calm_pool(16), mode)


static func _full(solver: LiquidTwinSolver, w: CellWorld, p: CellProps, cell: int) -> void:
	## A cell laid full of water at rest in a twin, as the scenario suite
	## lays one: eight particles of an eighth at their ambient energy on the
	## cell's grid of four columns and two rows, the cell's air taken out
	## and the cell left empty until the first build.
	for s in range(w.count[cell]):
		w.amount[cell * CellWorld.SLOTS + s] = 0
	w.compact(cell)
	w.set_ambient(cell, p)
	var x := w.cell_x(cell)
	var y := w.cell_y(cell)
	for k in range(8):
		L.add(solver.state, x * POS_ONE + POS_ONE * (2 * (k % 4) + 1) / 8, y * POS_ONE + POS_ONE * (2 * (k / 4) + 1) / 4,
			0, 0, H.WATER, KIND_LIQUID, ONE / 8, w.ambient_energy_of(ONE / 8, H.WATER, p))


static func _wall_up(w: CellWorld, p: CellProps, cells: Array[int]) -> void:
	## Makes the given open cells of a world iron walls, as its ring's are:
	## each cell's portions taken out, its mask and its wall substance set,
	## and the cell set at ambient for what it then is.
	for cell in cells:
		for s in range(w.count[cell]):
			w.amount[cell * CellWorld.SLOTS + s] = 0
		w.compact(cell)
		w.mask[cell] = CellWorld.MASK_WALL
		w.wall_substance[cell] = H.IRON
		w.set_ambient(cell, p)


static func _walled(t: CellTick, cells: Array[int]) -> CellTick:
	## The tick with the given open cells of its world made iron walls
	## (_wall_up) before its first tick, and its twin's obstacles set again
	## from the world's walls, as LiquidTestHelpers.tick_over sets them.
	_wall_up(t.world, t.props, cells)
	var mask := PackedInt32Array()
	mask.resize(t.world.cell_count)
	for cell in range(t.world.cell_count):
		mask[cell] = 1 if t.world.mask[cell] == CellWorld.MASK_WALL else 0
	t.solver.set_obstacles(mask)
	return t


static func _blank(w: CellWorld) -> BridgeReadback:
	## A readback of the world's size that names nothing: every slot
	## empty, the velocities 0, no flow, no particle.
	var r := BridgeReadback.new()
	r.width = w.width
	r.height = w.height
	var n := w.cell_count * LiquidConstants.MERGE_SLOTS
	r.slot_substance.resize(n)
	r.slot_kind.resize(n)
	r.slot_count.resize(n)
	r.slot_amount.resize(n)
	r.slot_energy.resize(n)
	r.slot_solute_a.resize(n)
	r.slot_solute_amt_a.resize(n)
	r.slot_solute_b.resize(n)
	r.slot_solute_amt_b.resize(n)
	r.vel_x.resize(w.cell_count)
	r.vel_y.resize(w.cell_count)
	return r


static func _lay(w: CellWorld, p: CellProps, r: BridgeReadback, cell: int, sub: int, kind: int, amount: int, sixteenths: int = 0) -> void:
	## One more merge slot of the cell on a readback laid by hand, the
	## cell's next free one: one particle of `amount` of the substance, at
	## the energy that amount carries at ambient and `sixteenths`
	## sixteenths of it more.
	var at := cell * LiquidConstants.MERGE_SLOTS
	while r.slot_substance[at] != 0:
		at += 1
	var ambient := w.ambient_energy_of(amount, sub, p)
	r.slot_substance[at] = sub
	r.slot_kind[at] = kind
	r.slot_count[at] = 1
	r.slot_amount[at] = amount
	r.slot_energy[at] = ambient + ambient * sixteenths / 16
	r.live += 1


static func _film(t: CellTick, cell: int, amount: int) -> void:
	## One particle of water at rest on the floor of the cell (its y a
	## quantum above the cell below: over a wall the floor carries it), at
	## its ambient energy; the cell keeps its air.
	var w := t.world
	L.add((t.solver as LiquidTwinSolver).state, w.cell_x(cell) * POS_ONE + POS_ONE / 2, (w.cell_y(cell) + 1) * POS_ONE - 1, 0, 0, H.WATER,
		KIND_LIQUID, amount, w.ambient_energy_of(amount, H.WATER, t.props))


static func _paint(tick: int, cell: int, sub: int, amount: int, own: int) -> Dictionary:
	## One paint event as CellTick.apply_inputs takes it.
	return {"tick": tick, "type": "paint", "cell": cell, "substance": sub, "amount": amount, "owner": own}


static func _test_golden_scene_three_ways() -> Dictionary:
	## The golden scene (LiquidTestHelpers.golden_setup: the spigot on for
	## eight ticks over the 16x12 cauldron, twenty ticks) run three ways.
	## The three stand alike at every hash point and each ends at
	## TestLiquidScenarios.GOLDEN_LIQUIDS: the bridge that rests, the one
	## that never does and the bridge as it was make the one golden run.
	## The pool does not come to rest in the scene, so every build is made:
	## the readback is another object at every tick (bit 1), and at most
	## ticks the last apply sent edits and the chunks are awake as well.
	## The three runs are three: the was run's bridge and handoff pass are
	## the reference doubles (their classes are asked), its bridge counts
	## no build of the new kind, and the fast run's bridge is no double.
	## Break: enter a merge slot the old build entered otherwise, in any
	## of the walks (the was run parts from the fast one at the first cell
	## that differs).
	var result := run_alike(func(mode: int) -> CellTick: return dress(L.golden_setup(), mode), [L.GOLDEN_TICKS])
	var ticks: Array[CellTick] = result["ticks"]
	var hashes: Array[int] = [ticks[FAST].state_hash(), ticks[BUILT].state_hash(), ticks[WAS].state_hash()]
	var denied: Array[int] = result["denied"]
	var every_object := true
	for figure in denied:
		every_object = every_object and (figure & OBJECT) != 0
	var golden := TestLiquidScenarios.GOLDEN_LIQUIDS
	var doubles: bool = (ticks[WAS].bridge is ReferenceLiquidBridge and ticks[WAS].handoffs is ReferenceHandoffPass
		and int(ticks[WAS].bridge.builds_run) == 0 and not (ticks[FAST].bridge is ReferenceLiquidBridge)
		and not (ticks[FAST].handoffs is ReferenceHandoffPass))
	var ok: bool = (_alike(result) and hashes == [golden, golden, golden] and result["counts"] == [L.GOLDEN_TICKS, 0, 0] and every_object
		and doubles)
	var msg := "expected the golden scene's three runs alike at each of its %d hash points, each ending at %d, every build made on a readback that is another object ([%d, 0, 0]), the was run on the reference doubles; got hashes %s, doubles %s, %s" % [
		L.GOLDEN_TICKS, golden, L.GOLDEN_TICKS, str(hashes), str(doubles), _said(result)]
	return H.result("rest_golden_scene_three_ways", ok, msg)


static func _layered(mode: int) -> CellTick:
	## Scenario 2's scene (TestLiquidScenarios._laid) with the floor row's
	## mercury at half a cell: the 16x12 cauldron with mercury painted as
	## liquid at tick 0, ONE into the well (8, 10) and ONE / 2 into each of
	## the seven floor cells (5 to 11, 9), and at tick 10 an uneven layer
	## of water into row 8, eight cells full and one at two eighths, as the
	## scenario lays it.
	var t := L.cauldron(16, 12)
	var events := [_paint(0, TestLiquidScenarios.WELL, H.MERCURY, ONE, LIQUID)]
	for x in range(5, 12):
		events.append(_paint(0, t.world.idx(x, TestLiquidScenarios.FLOOR_ROW), H.MERCURY, ONE / 2, LIQUID))
	var layer: Array[int] = [8, 8, 8, 8, 8, 8, 8, 8, 2, 0, 0]
	for k in range(layer.size()):
		if layer[k] > 0:
			events.append(_paint(TestLiquidScenarios.LAID_TICK, t.world.idx(3 + k, TestLiquidScenarios.FLOOR_ROW - 1), H.WATER, layer[k] * (ONE / 8),
				LIQUID))
	t.apply_inputs(events)
	return dress(t, mode)


static func _two_keyed_cells(t: CellTick) -> Array[int]:
	## The cells that hold liquid-owned portions of two substances or more,
	## ascending.
	var cells: Array[int] = []
	for cell in range(t.world.cell_count):
		if L.liquid_portions(t.world, cell).size() >= 4:
			cells.append(cell)
	return cells


static func _test_water_laid_on_mercury_three_ways() -> Dictionary:
	## Two liquids, painted and moving, in cells that hold both (scenario 2
	## of the scenario suite with the floor row's mercury at half a cell,
	## _layered): mercury painted as liquid at tick 0, an uneven layer of
	## water painted over it at tick 10, which runs out over the mercury
	## and comes to rest. Its first UNEVEN_RUN ticks, three ways: the runs
	## stand alike at every hash point, through the paints (spawn requests
	## handed, the merge returning them), the water's run and its rest.
	## Why the scene lays the floor's mercury at half a cell: on a floor of
	## whole cells of mercury no cell holds two liquids at any hash point
	## under the laws in force (the settle stage moves a particle down only
	## where it fits, settling design 6.10 and S16, and never sorts water
	## under mercury), so the walks through a cell's second liquid portion
	## were not made. Here each floor cell (5 to 11, 9) keeps half a cell
	## free over its mercury and the water of row 8 falls into that half:
	## from tick 11's hash point (the paint's spawns enter at tick 10's apply
	## and fall in that tick's substeps) to the run's end the seven floor
	## cells, and no other, hold two liquids' portions, so every build from
	## tick 11 drops and enters a second liquid portion in each of them.
	## Derived: the mercury alone rests from tick UNEVEN_MERCURY to tick
	## 10, builds that are not made (the readback is the one the solver
	## holds, nothing was stirred and no chunk with liquid was awake; the
	## water's paint at tick 10 is an input, behind the build); tick 11's
	## build is made on a readback built anew (bit 1, behind the paint's
	## spawns); and up to tick UNEVEN_ALONE the build is denied by clause 5
	## alone (16: the readback is the held one and the last apply stirred
	## nothing, but a chunk that holds liquid was awake in the last tick or
	## one beside it is marked). Pinned by replay: the whole row
	## (UNEVEN_ROW: UNEVEN_MERCURY, the run of 25s, UNEVEN_ALONE, no build
	## from UNEVEN_ALONE + 1 to the run's end) and the counts. Break: drop
	## or enter a cell's second liquid portion otherwise than its first.
	var per_tick: Array = []
	var note := func(state: Dictionary, mode: int) -> void:
		if mode == FAST:
			var t: CellTick = state["tick"]
			per_tick.append(_two_keyed_cells(t))
	var script: Array = []
	for _n in range(UNEVEN_RUN):
		script.append(1)
		script.append(note)
	var result := run_alike(_layered, script)
	var denied: Array[int] = result["denied"]
	var ticks: Array[CellTick] = result["ticks"]
	var w := ticks[FAST].world
	var floor_cells: Array[int] = []
	for x in range(5, 12):
		floor_cells.append(w.idx(x, TestLiquidScenarios.FLOOR_ROW))
	var want_per_tick: Array = []
	for tick in range(UNEVEN_RUN):
		var none: Array[int] = []
		want_per_tick.append(floor_cells if tick >= 11 else none)
	var made := UNEVEN_RUN - (11 - UNEVEN_MERCURY) - (UNEVEN_RUN - UNEVEN_ALONE - 1)
	var ok: bool = (_alike(result) and denied == UNEVEN_ROW and denied.slice(UNEVEN_MERCURY, 11).count(0) == 11 - UNEVEN_MERCURY
		and (denied[11] & OBJECT) != 0 and denied[UNEVEN_ALONE] == AWAKE and _ends_at_rest(result, UNEVEN_ALONE + 1)
		and result["counts"] == [made, UNEVEN_RUN - made, 0] and per_tick == want_per_tick)
	var msg := "expected the three runs of water laid on mercury alike at each of %d hash points, the clauses denied %s (no build from tick %d to tick 10, tick 11's on a readback built anew, clause 5 alone at tick %d and no build after it), [%d, %d, 0], the cells holding two liquids none to tick 10 and the seven floor cells %s from tick 11; got %s, the cells holding two liquids a hash point %s" % [
		UNEVEN_RUN, str(UNEVEN_ROW), UNEVEN_MERCURY, UNEVEN_ALONE, made, UNEVEN_RUN - made, str(floor_cells), _said(result), str(per_tick)]
	return H.result("rest_water_laid_on_mercury_three_ways", ok, msg)


## water_laid_on_mercury_three_ways: the ticks run, and, pinned by
## replay, the fast run's row, the first tick at which the mercury alone
## rests and the last tick denied by clause 5 alone, after which no build
## is made to the run's end (under the flat law of amendment 3 two ticks
## are denied by clause 5 alone, 27 and 28; under the stage's first law
## one, 29, behind two more ticks of 25).
const UNEVEN_RUN := 42
const UNEVEN_MERCURY := 4
const UNEVEN_ALONE := 28
const UNEVEN_ROW: Array[int] = [1, 9, 25, 16, 0, 0, 0, 0, 0, 0, 0, 1, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 16, 16, 0, 0, 0,
	0, 0, 0, 0, 0, 0, 0, 0, 0, 0]


## The crowd (crowd_of_laid_readbacks_three_ways): the seeds of its three
## readbacks; the two cells with no free slot, (3, 9) and (12, 5); the
## floor wall cell the readbacks name, (8, 15); the cell named by an
## overflow entry alone, (10, 10), and the cell whose water stands in two
## slots, (5, 10); the sky cell that holds no air, (5, 0); the two floor
## cells of settled sand, (5, 14) and (6, 14), and the fast cells beside
## them, (4, 14) and (7, 14). The crowd lays no slot of no amount: no
## merge holds one, and the build says one at every tick, which the
## bridge as it was did not (slot_of_no_amount_is_said_at_every_tick).
const CROWD_SEEDS: Array[int] = [20_261_115, 7, 424_242]
const CROWD_FULL: Array[int] = [9 * 16 + 3, 5 * 16 + 12]
const CROWD_WALL := 15 * 16 + 8
const CROWD_LONE := 10 * 16 + 10
const CROWD_TWICE := 10 * 16 + 5
const CROWD_SKY := 5
const CROWD_SAND: Array[int] = [14 * 16 + 5, 14 * 16 + 6]
const CROWD_FAST: Array[int] = [14 * 16 + 4, 14 * 16 + 7]
## What the crowd's run must have met, by name (the test says each).
const CROWD_MET: PackedStringArray = ["carried", "fifth", "lost", "no slot", "remove", "rested", "sediment", "set_energy", "sky", "spigot",
	"trapped"]


static func _next(word: int) -> int:
	## The crowd's stream: one step of a linear congruential generator on
	## 31 bits, a pure function of its word (the product stays under 2^62).
	return (word * 1_103_515_245 + 12_345) & 2_147_483_647


static func _crowd_readback(w: CellWorld, p: CellProps, seed_word: int, turn: int) -> BridgeReadback:
	## A readback of the world's size laid from a stream of numbers
	## (_next from seed_word), as no pool looks and as any merge may: for
	## each cell that is no wall, by the stream, one lot of eight: three
	## of them nothing; water; water and mercury; sand as sediment and
	## water; water and a bubble of steam; or five keys, sand, ash, water
	## and gravel in the slots and mercury as an overflow entry, with a
	## second overflow entry of water beside the slot's (a key the merge
	## reports in two places). A cell's slots stand in the order of their
	## substances' ids, from its first slot on, each one particle, the
	## amounts from one quantum to a cell (the second key's to half a
	## cell), each at its ambient energy and up to three sixteenths more;
	## the kinds agree with the phases. Every cell is laid a velocity from
	## -8_000 to 8_000 on each axis, about the rest rule's bound of 5_240.
	## One cell in twelve, by the stream, has an escaped entry of steam
	## (the list cell-ascending). And by hand: the two cells with no free
	## slot (CROWD_FULL) have an escaped entry in the first readback,
	## which they refuse and the bridge carries, and the first of them is
	## laid water in every readback, which it refuses, while nothing else
	## names the second (its carried row is all that brings a build to
	## it); the floor wall cell CROWD_WALL is laid water (a merge may name
	## a wall); CROWD_LONE is named by an overflow entry of mercury and
	## no slot, and CROWD_TWICE holds water in two slots, a cell and a
	## quarter of one, which the world keeps as one portion (neither is a
	## merge's form, and the build as it was took both); the sky cell
	## CROWD_SKY, which the room holds empty, is laid water (a cell with
	## no portion that is no open cell: its water leaves by the sky); the
	## cells beside the settled sand (CROWD_FAST) are laid water over
	## half a cell at 90_000 across, above the sand's critical speed of
	## 64_210.
	## The overflow list is in cell order in an even turn and reversed in
	## an odd one. The spigot sums are 1000 + turn quanta of water at 50 +
	## turn. The sky row's cells take lots as any other (their portions
	## leave by the sky).
	var r := _blank(w)
	var word := seed_word
	var over: Array[Dictionary] = []
	for cell in range(w.cell_count):
		word = _next(word)
		var lot := (word >> 8) % 8
		word = _next(word)
		var a := 1 + (word >> 6) % ONE
		word = _next(word)
		var b := 1 + (word >> 6) % (ONE / 2)
		word = _next(word)
		var warm := (word >> 8) % 4
		word = _next(word)
		r.vel_x[cell] = (word >> 8) % 16_001 - 8_000
		word = _next(word)
		r.vel_y[cell] = (word >> 8) % 16_001 - 8_000
		word = _next(word)
		var escapes := (word >> 8) % 12 == 0
		if w.mask[cell] == CellWorld.MASK_WALL:
			if cell == CROWD_WALL:
				_lay(w, p, r, cell, H.WATER, KIND_LIQUID, a, warm)
			continue
		if CROWD_FAST.has(cell):
			_lay(w, p, r, cell, H.WATER, KIND_LIQUID, ONE / 2 + b, warm)
			r.vel_x[cell] = 90_000
			continue
		if cell == CROWD_FULL[0]:
			_lay(w, p, r, cell, H.WATER, KIND_LIQUID, a, warm)
			escapes = turn == 0
		elif cell == CROWD_FULL[1]:
			escapes = turn == 0
		elif cell == CROWD_LONE:
			over.append({"cell": cell, "substance": H.MERCURY, "kind": KIND_LIQUID, "amount": b, "energy": w.ambient_energy_of(b, H.MERCURY, p)})
			r.live += 1
			escapes = false
		elif cell == CROWD_TWICE:
			_lay(w, p, r, cell, H.WATER, KIND_LIQUID, ONE, warm)
			_lay(w, p, r, cell, H.WATER, KIND_LIQUID, ONE / 4, warm)
			escapes = false
		elif cell == CROWD_SKY:
			_lay(w, p, r, cell, H.WATER, KIND_LIQUID, a, warm)
			escapes = false
		else:
			match lot:
				3:
					_lay(w, p, r, cell, H.WATER, KIND_LIQUID, a, warm)
				4:
					_lay(w, p, r, cell, H.WATER, KIND_LIQUID, a, warm)
					_lay(w, p, r, cell, H.MERCURY, KIND_LIQUID, b, warm)
				5:
					_lay(w, p, r, cell, H.SAND, KIND_SEDIMENT, b, warm)
					_lay(w, p, r, cell, H.WATER, KIND_LIQUID, a, warm)
				6:
					_lay(w, p, r, cell, H.WATER, KIND_LIQUID, a, warm)
					_lay(w, p, r, cell, H.STEAM, KIND_GAS, b, warm)
				7:
					_lay(w, p, r, cell, H.SAND, KIND_SEDIMENT, b, warm)
					_lay(w, p, r, cell, H.ASH, KIND_SEDIMENT, b / 2 + 1, warm)
					_lay(w, p, r, cell, H.WATER, KIND_LIQUID, a, warm)
					_lay(w, p, r, cell, H.GRAVEL, KIND_SEDIMENT, b, warm)
					over.append({"cell": cell, "substance": H.MERCURY, "kind": KIND_LIQUID, "amount": b,
						"energy": w.ambient_energy_of(b, H.MERCURY, p)})
					over.append({"cell": cell, "substance": H.WATER, "kind": KIND_LIQUID, "amount": b / 2 + 1,
						"energy": w.ambient_energy_of(b / 2 + 1, H.WATER, p)})
					r.live += 2
		if escapes:
			r.escaped_cell.append(cell)
			r.escaped_substance.append(H.STEAM)
			r.escaped_amount.append(b / 4 + 1)
			r.escaped_energy.append(w.ambient_energy_of(b / 4 + 1, H.STEAM, p))
	if turn % 2 == 1:
		over.reverse()
	r.overflow = over
	r.spigot_substance = H.WATER
	r.spigot_amount = 1000 + turn
	r.spigot_energy = 50 + turn
	return r


static func _crowd(mode: int) -> CellTick:
	## The crowd's room under a tick: a ring world of 16 by 16 (two chunks
	## by two) with its top row open to the sky, the sky cell CROWD_SKY
	## emptied of its air, the two cells of CROWD_FULL holding their air
	## and iron ONE / 8 under five bodies' owners (six portions: no free
	## slot), a stub solver that hands the
	## three readbacks of CROWD_SEEDS in turn (_crowd_readback), and sand
	## ONE painted as powder into the two cells of CROWD_SAND at tick 0.
	var p := L.props()
	var w := L.ring_world(16, 16, p, true)
	for s in range(w.count[CROWD_SKY]):
		w.amount[CROWD_SKY * CellWorld.SLOTS + s] = 0
	w.compact(CROWD_SKY)
	w.set_ambient(CROWD_SKY, p)
	for cell in CROWD_FULL:
		for k in range(5):
			w.add_portion(cell, H.IRON, ONE / 8, CellWorld.OWNER_BODY_BASE + k)
		w.set_ambient(cell, p)
	var t := CellTick.new(w, p, Vessel.new())
	var stub := StubLiquidSolver.new()
	for turn in range(CROWD_SEEDS.size()):
		stub.laid.append(_crowd_readback(w, p, CROWD_SEEDS[turn], turn))
	t.solver = stub
	var events := []
	for cell in CROWD_SAND:
		events.append(_paint(0, cell, H.SAND, ONE, POWDER))
	t.apply_inputs(events)
	return dress(t, mode)


static func _crowd_met(t: CellTick, met: Dictionary) -> void:
	## Notes, by name, what a tick of the crowd's run shows at its hash
	## point: "fifth", "no slot" and "lost" by the lines of its messages
	## (a fifth key; a refused add; an apply the stub did not run);
	## "carried", a row the bridge carries; "sky" and "spigot" by the
	## tick's ledger; "remove" and "set_energy" by the kinds of the edits
	## sent, and "rested" by a sediment's remove in a cell that is no sky
	## cell (the handoff pass's rest); "trapped" and "sediment" by the
	## kinds of the spawn requests handed (the gas pass's trap; an erosion
	## or a grain handed over).
	for line in t.messages:
		if line.contains("holds a fifth substance"):
			met["fifth"] = true
		if line.contains("has no slot for"):
			met["no slot"] = true
		if line.contains("it did not run"):
			met["lost"] = true
	if not t.bridge.carried_over.is_empty():
		met["carried"] = true
	if not t.bridge.ledger.sky_out.is_empty():
		met["sky"] = true
	if int(t.bridge.ledger.spigot_in.get(H.WATER, 0)) > 0:
		met["spigot"] = true
	var sent := t.bridge.sent
	for i in range(sent.size()):
		if sent.kind[i] == LiquidEdits.SET_ENERGY:
			met["set_energy"] = true
		elif sent.kind[i] == LiquidEdits.REMOVE:
			met["remove"] = true
			if sent.b[i] == KIND_SEDIMENT and t.world.mask[sent.cell[i]] != CellWorld.MASK_SKY:
				met["rested"] = true
	for request in t.world.spawn_requests:
		if int(request["kind"]) == KIND_GAS:
			met["trapped"] = true
		elif int(request["kind"]) == KIND_SEDIMENT:
			met["sediment"] = true


static func _test_crowd_of_laid_readbacks_three_ways() -> Dictionary:
	## The walks of a build, of the apply and of the handoff pass against
	## their old forms over what no pool of a test's holds at once (plan
	## Task 22b, part C): a room whose every other cell is named by a
	## readback laid from a stream of numbers (_crowd, _crowd_readback),
	## three such readbacks handed in turn for nine ticks, so that every
	## build is made on another merge than the last, and then the third
	## handed four times running, the held one. Cells of one and of two
	## liquids, sediment, bubbles, five keys with two overflow entries a
	## cell, the overflow list out of cell order, escaped entries, a
	## carried row, refused portions, slots in sky cells and in a wall,
	## films beside gas and cells the merge closes, sediment at rest over
	## the floor and settled sand beside fast water: the three runs stand
	## alike at every tick on everything a tick leaves, which holds every
	## walk to the walk over every cell. The stub follows no edit and
	## takes no spawn, so nothing settles and every build is made
	## (CROWD_ROW, pinned by replay: 3 at tick 0, no object and what the
	## first readback brings; 31 while the readbacks turn, every clause;
	## 30 in the held tail, where the object is the last build's and the
	## bridge still carries a row, says its lines, sends its edits and
	## finds the chunks awake). And the run met what it was laid to meet
	## (CROWD_MET, each name noted from the fast run's ticks by
	## _crowd_met). Break: any walk that leaves out a cell the old one
	## acted in, or acts in the cells in another order.
	var met := {}
	var note := func(state: Dictionary, mode: int) -> void:
		if mode == FAST:
			var t: CellTick = state["tick"]
			_crowd_met(t, met)
	var hold := func(state: Dictionary, _mode: int) -> void:
		var t: CellTick = state["tick"]
		var stub := t.solver as StubLiquidSolver
		var last: Array[BridgeReadback] = [stub.laid[2]]
		stub.laid = last
	var script: Array = []
	for n in range(13):
		if n == 9:
			script.append(hold)
		script.append(1)
		script.append(note)
	var result := run_alike(_crowd, script)
	var names := PackedStringArray()
	for key: String in met:
		names.append(key)
	names.sort()
	var ok: bool = _alike(result) and result["denied"] == CROWD_ROW and result["counts"] == [13, 0, 0] and names == CROWD_MET
	var msg := "expected the three runs of the crowd alike at each of 13 ticks, the clauses denied %s, every build made, and the run to have met %s; got %s, met %s" % [
		str(CROWD_ROW), str(CROWD_MET), _said(result), str(names)]
	return H.result("rest_crowd_of_laid_readbacks_three_ways", ok, msg)


## crowd_of_laid_readbacks_three_ways' row, pinned by replay.
const CROWD_ROW: Array[int] = [3, 31, 31, 31, 31, 31, 31, 31, 31, 30, 30, 30, 30]


## cells_entered_alone_are_marked_as_before: four sealed cells of a room
## 56 cells wide, in its first, third, fifth and seventh chunk.
const MARKS_CELLS: Array[int] = [3 * 56 + 3, 3 * 56 + 19, 3 * 56 + 35, 3 * 56 + 51]


static func _marks_room(mode: int) -> CellTick:
	## Four cells whose merge changes in one thing at a time: a ring
	## world of 56 by 8 (seven chunks in a row) with the cells (3, 3),
	## (19, 3), (35, 3) and (51, 3), in the first, the third, the fifth
	## and the seventh chunk, each sealed by four walls and emptied of
	## its air, so that nothing but a build writes them and a mark in one
	## chunk wakes no other of the four (a chunk lies between). The
	## solver is a stub that hands three readbacks in turn:
	##   (3, 3)   a bubble of two quanta of steam; nothing; the bubble
	##            again. Two quanta of steam carry no fine thermal mass
	##            and no energy, so the cell's energy is 0 throughout.
	##   (19, 3)  water ONE at its ambient energy; the same water with
	##            64 more; at ambient again.
	##   (35, 3)  a bubble of two quanta of steam; of one quantum; of
	##            two.
	##   (51, 3)  in each, a bubble of two quanta of steam laid an
	##            energy of 9: a portion with no fine thermal mass in a
	##            cell with energy, whose share of the cell is 0 (no
	##            trap or edit of a solver's leaves one; the build and
	##            the apply as they were took it so).
	var p := L.props()
	var w := L.ring_world(56, 8, p)
	var walls: Array[int] = []
	for cell in MARKS_CELLS:
		walls.append_array([cell - 1, cell + 1, cell - 56, cell + 56])
	_wall_up(w, p, walls)
	for cell in MARKS_CELLS:
		for s in range(w.count[cell]):
			w.amount[cell * CellWorld.SLOTS + s] = 0
		w.compact(cell)
		w.set_ambient(cell, p)
	var t := CellTick.new(w, p, Vessel.new())
	var stub := StubLiquidSolver.new()
	for turn in range(3):
		var r := _blank(w)
		if turn != 1:
			_lay(w, p, r, MARKS_CELLS[0], H.STEAM, KIND_GAS, 2)
		_lay(w, p, r, MARKS_CELLS[1], H.WATER, KIND_LIQUID, ONE)
		if turn == 1:
			r.slot_energy[MARKS_CELLS[1] * LiquidConstants.MERGE_SLOTS] += 64
		_lay(w, p, r, MARKS_CELLS[2], H.STEAM, KIND_GAS, 1 if turn == 1 else 2)
		_lay(w, p, r, MARKS_CELLS[3], H.STEAM, KIND_GAS, 2)
		r.slot_energy[MARKS_CELLS[3] * LiquidConstants.MERGE_SLOTS] = 9
		stub.laid.append(r)
	t.solver = stub
	return dress(t, mode)


static func _test_cells_entered_alone_are_marked_as_before() -> Dictionary:
	## The marking of a cell the build enters by itself (the first direct
	## entry of LiquidBridge.build's step 3 reads the build's scratch where
	## the general walk asks _changed), against the bridge that walked
	## every cell: a cell is
	## marked when its energy changed, when the count of its liquid
	## portions changed or when one of them is another substance or
	## amount, and a cell the build names without having dropped it is
	## read against no dropped portion. The marks' room (_marks_room),
	## four ticks, each on another readback than the last. Tick 1: (3, 3)
	## loses its bubble (the count), (19, 3) holds the same water at 64
	## more (the energy alone), (35, 3) holds one quantum where it held
	## two (the amount alone, the energy 0 before and behind). Tick 2: (3,
	## 3) is named again, with the very bubble the build of tick 1
	## dropped from it, at the energy 0 the empty cell has: against the
	## scratch that build left the cell would read as unchanged. And
	## (51, 3) holds a portion without thermal mass in a cell with
	## energy: no share leaves with it at a build (the cell's energy
	## grows by 9 a build: 9, 18, 27, 36), and every apply sends
	## SET_ENERGY(cell, 0), the share of a massless portion, where the
	## merge says 9. Each of the four is the one mark of its chunk and of
	## the chunks beside it, so behind ticks 1 and 2 all seven chunks are
	## active, and the three runs stand alike at every tick, the
	## sleeper's flags and the edits sent among what is compared. Break:
	## mark by the energy alone (the fifth chunk sleeps behind tick 1),
	## by the portions alone (the third), read a named cell against the
	## scratch of an earlier build (the first sleeps behind tick 2), or
	## take a massless cell's energy for its liquid's share (no edit is
	## sent for the seventh chunk's cell).
	var flags: Array = []
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			flags.append(t.sleep.active.duplicate())
	var result := run_alike(_marks_room, [2, note, 1, note, 1])
	var all_awake := PackedInt32Array([1, 1, 1, 1, 1, 1, 1])
	var ticks: Array[CellTick] = result["ticks"]
	var massless: Array[int] = [ticks[FAST].world.energy[MARKS_CELLS[3]]]
	var sent := ticks[FAST].bridge.sent
	for i in range(sent.size()):
		if sent.cell[i] == MARKS_CELLS[3]:
			massless.append_array([sent.kind[i], sent.a[i]])
	var ok: bool = (_alike(result) and flags == [all_awake, all_awake] and result["counts"] == [4, 0, 0]
		and massless == [36, LiquidEdits.SET_ENERGY, 0])
	var msg := "expected the three runs alike over 4 ticks, every build made, the seven chunks active behind tick 1 and behind tick 2, %s each, and the massless cell's [energy, its edit's kind, its figure] = [36, 1, 0] at the end; got %s, %s, %s" % [
		str(all_awake), str(flags), str(massless), _said(result)]
	return H.result("rest_cells_entered_alone_are_marked_as_before", ok, msg)


static func _test_resting_pool_is_not_built() -> Dictionary:
	## A pool at rest costs no build (design 6.4, ruling R132). The calm
	## pool (_calm), twelve ticks. Pinned by replay, the clauses denied a
	## tick, RESTING. Tick 0: the first build has no build before it (1;
	## the bridge knows no liquid yet, so no chunk is asked). Tick 1: the
	## readback is built anew (1: a new solver is awake and its substeps
	## ran), the first apply uploaded the mask (8), and a new sleeper
	## starts with every chunk awake (16). From tick 2 on a tick denies
	## nothing: the solver sleeps and hands the readback it holds, tick
	## 1's apply sent nothing, and tick 1's build marked no cell (each
	## cell of the pool held what its merge brought), so the pool's chunks
	## sleep. Every build from there is not made, and the three runs stand
	## alike through all of it, the bridge as it was building at every
	## tick what the fast one leaves alone. Break: make the build at a
	## tick it is the identity (the count of builds not made falls), or
	## rest where a clause fails (the rows part).
	var result := run_alike(_calm, [12])
	var denied: Array[int] = result["denied"]
	var first_rest := denied.find(0)
	var rests_on := first_rest >= 0
	for k in range(maxi(first_rest, 0), denied.size()):
		rests_on = rests_on and denied[k] == 0
	var counts: Array[int] = result["counts"]
	var ok: bool = _alike(result) and rests_on and first_rest == RESTING_FROM and counts == [RESTING_FROM, 12 - RESTING_FROM, 0] and denied == RESTING
	var msg := "expected the calm pool's three runs alike over 12 ticks, the clauses denied %s: no build from tick %d on ([%d, %d, 0]); got %s" % [
		str(RESTING), RESTING_FROM, RESTING_FROM, 12 - RESTING_FROM, _said(result)]
	return H.result("rest_resting_pool_is_not_built", ok, msg)


## resting_pool_is_not_built's row, pinned by replay, and the tick from
## which no build is made.
const RESTING: Array[int] = [1, 25, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
const RESTING_FROM := 2


static func _ends_at_rest(result: Dictionary, from: int) -> bool:
	## Whether the fast run made no build from the tick `from` of the
	## script on (every figure of the row from there is 0) and made one at
	## the tick before.
	var denied: Array[int] = result["denied"]
	if from <= 0 or from >= denied.size() or denied[from - 1] <= 0:
		return false
	for k in range(from, denied.size()):
		if denied[k] != 0:
			return false
	return true


static func _trapped(mode: int) -> CellTick:
	## The calm pool with the well's air left in it: the well (8, 10) is
	## laid full of water like the floor row over it, and holds its air
	## ONE as well; walls stand on its other three sides.
	var t := TestLiquidScenarios.calm_pool(16)
	var well := t.world.idx(8, 10)
	t.world.add_portion(well, H.AIR, ONE, GAS)
	t.world.set_ambient(well, t.props)
	return dress(t, mode)


static func _test_trapped_gas_under_a_pool() -> Dictionary:
	## Gas in a cell the merge closes, with no way out, is trapped by the
	## gas pass, and the bridge comes to rest behind it. The calm pool
	## with the well's air left in the well (_trapped), under the closed
	## floor row, TRAPPED_RUN = 24 ticks. What the bubble does on its way
	## out is the settle law's and is told here as the replay shows it
	## under the flat law of settling amendment 3 (2026-12-26, Task F6);
	## the stage's first law is told after it.
	## tick 0. The first build finds the well closed with gas and no exit,
	##   moves nothing and enters the water; the gas pass of that tick
	##   traps the air as a bubble, a spawn request of air ONE (KIND_GAS)
	##   in the well (8, 10). The apply spawns it, and the size rule
	##   (settling design 6.11) halves it, a particle above SIZE_MAX_Q:
	##   two of 524_288.
	## ticks 1 to 7 (the replay's, under the flat law). The well holds two
	##   cells of matter in one, its water and the bubble; the boundary
	##   of tick 1 halves the halves (four of 262_144). The gas rises
	##   through the pool as particles, a row or so a tick (the well, cell
	##   168, then 152, 136 and 120, the row over the pool), and escapes
	##   at the surface: stage 15 converts a gas particle whose cell's
	##   fill_liquid and its open cell above's are under LIQ_MIN_Q. The
	##   solver holds no gas particle from tick 8 on. The pool is thrown
	##   about on the way (the row over the floor row holds up to 0.7 of
	##   a cell of water in the well's column) and falls back.
	## ticks TRAPPED_BROUGHT = 5, 7 and 8. The build is made on a readback
	##   that brings escaped entries (bit 2), and each escape is credited
	##   to the cell it was made in, where it is gas of the cell world:
	##   cells over the pool, not the well.
	## At the end the well holds its water, 1_049_105 (529 over a cell,
	## inside the share's dead band), energy 4_802_931 and no gas (pinned
	## by replay): nothing was credited to it and the gas pass brings a
	## closed cell none. Its room is 0, so R_MIN_Q = FRAC_ONE / 20 =
	## 52_428 is taken; the thermal mass is the water's 1_049_105
	## (density and heat capacity FRAC_ONE); at ambient (1_049_105 *
	## 19_202_048) >> 22 = 4_802_933; tau = floor(4_802_933 * 2^20 /
	## 4_802_931) = 1_048_576 (two quanta colder than ambient, less than
	## tau resolves); the capacity (52_428 * 1_048_576) >> 20 = 52_428.
	## Not read by this test and seen in the same replay: the splash
	## leaves films of water on the two shelves of the row over the floor
	## row, 25_112 to 48_108 a cell in (3, 8), (4, 8), (12, 8) and (13,
	## 8), two particles a cell, 146_463 in all, which rest there to the
	## run's end; the floor row's cells rest at 1_025_855 to 1_029_154,
	## about a fiftieth under a cell, the water being whole, 8 * ONE
	## (under the stage's first law, by the same replay on its tree:
	## 64_887 to 75_757 in three of the shelf cells, 215_224 in all, the
	## floor row's cells at 1_015_387 to 1_019_761).
	## Under the stage's first law the bubble did not rise: stage 13b
	## drove the water out of the well, the projection carried the halves
	## up into (8, 9) and back down, both halves escaped in the well in
	## tick 1's substeps, tick 1's readback brought the escape, the gas
	## pass moved what was above the well's capacity out through the
	## pool, the well ended with water 1_048_150 and gas 52_427, its
	## capacity, and no build was made from tick 13.
	## The three runs stand alike at every tick: the build that tries the
	## displacement at every tick it is made and the bridge as it was
	## leave the same world. While the bubble lives and the pool moves a
	## build is made at every tick; the pool comes to rest behind it and
	## from tick TRAPPED_FROM on no build is made. Pinned by replay: the
	## ticks, the counts, the well's water and energy. Break: let the
	## gas pass leave a closed cell's gas untrapped (GasPass._trap_closed
	## skips the trap): the air stays in the well beside its water, no
	## bubble is made, no build is made from tick 2 on and the well ends
	## with water and gas ONE each (gas [1_048_576, 1_048_576]).
	var result := run_alike(_trapped, [TRAPPED_RUN])
	var denied: Array[int] = result["denied"]
	var brought: Array[int] = []
	for tick in range(denied.size()):
		if denied[tick] > 0 and (denied[tick] & BRINGS) != 0:
			brought.append(tick)
	var ticks: Array[CellTick] = result["ticks"]
	var w := ticks[FAST].world
	var p := ticks[FAST].props
	var well := w.idx(8, 10)
	var gas: Array[int] = [w.gas_quantity(well), ticks[WAS].world.gas_quantity(well)]
	var figures: Array[int] = [w.owner_amount(well, LIQUID), w.energy[well], w.room(well), w.thermal_mass(well, p), GasField.tau_of(w, well, p),
		GasField.capacity_of(w, well, p)]
	var bubbles: Array[int] = []
	for of_mode in ticks:
		var s := (of_mode.solver as LiquidTwinSolver).state
		var held := 0
		for i in range(s.live):
			if s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.particle(i, LiquidConstants.W_KIND) == KIND_GAS:
				held += 1
		bubbles.append(held)
	var ok: bool = (_alike(result) and _ends_at_rest(result, TRAPPED_FROM) and result["counts"] == [TRAPPED_FROM, TRAPPED_RUN - TRAPPED_FROM, 0]
		and brought == TRAPPED_BROUGHT and gas == [0, 0] and figures == [1_049_105, 4_802_931, 0, 1_049_105, 1_048_576, 52_428]
		and bubbles == [0, 0, 0])
	var msg := "expected the three runs of the pool over trapped air alike over 24 ticks, a build at every tick before tick %d and none from it on, the builds on a readback that brings escaped gas at the ticks %s, the well's gas [fast, was] [0, 0], its [water, energy, room, thermal mass, tau, gas capacity] [1049105, 4802931, 0, 1049105, 1048576, 52428] and no gas particle in the three runs' solvers; got %s, escaped gas brought at %s, the well's gas %s, figures %s, gas particles %s" % [
		TRAPPED_FROM, str(TRAPPED_BROUGHT), _said(result), str(brought), str(gas), str(figures), str(bubbles)]
	return H.result("rest_trapped_gas_under_a_pool", ok, msg)


## trapped_gas_under_a_pool's ticks run, its first tick with no build
## and the ticks whose readback brings escaped gas, pinned by replay
## (under the flat law of amendment 3; 13 and tick 1 alone under the
## stage's first law, in a run of 18).
const TRAPPED_RUN := 24
const TRAPPED_FROM := 17
const TRAPPED_BROUGHT: Array[int] = [5, 7, 8]


static func _full_cell(mode: int, with_steam: bool) -> CellTick:
	## The bridge suite's fixture of a cell with no free slot, under a tick:
	## the 8x8 ring world whose floor cell (2, 6) = 50 holds air ONE and
	## iron ONE / 8 under five bodies' owners, six portions; the twin
	## holds water ONE / 4 at rest on the cell's floor and, with
	## `with_steam`, escaped sums of steam ONE / 8 at 5000 for the cell.
	var p := L.props()
	var w := L.ring_world(8, 8, p)
	var cell := w.idx(2, 6)
	for k in range(5):
		w.add_portion(cell, H.IRON, ONE / 8, CellWorld.OWNER_BODY_BASE + k)
	w.set_ambient(cell, p)
	var t := L.tick_over(w, p)
	var twin := t.solver as LiquidTwinSolver
	L.add(twin.state, w.cell_x(cell) * POS_ONE + POS_ONE / 2, (w.cell_y(cell) + 1) * POS_ONE - 1, 0, 0, H.WATER, KIND_LIQUID, ONE / 4, 1_000_000)
	if with_steam:
		var at := cell * twin.state.sub_cap + H.STEAM
		twin.state.escaped_amount[at] = ONE / 8
		twin.state.escaped_energy_lo[at] = 5000
	return dress(t, mode)


static func _free_two(state: Dictionary, _mode: int) -> void:
	## A hand of a script: two of the full cell's bodies taken out of cell
	## 50 (the iron of the owners OWNER_BODY_BASE + 3 and + 4 zeroed, the
	## cell compacted and marked, as a pass that moved them would).
	var t: CellTick = state["tick"]
	var cell := t.world.idx(2, 6)
	for k in range(3, 5):
		var s := t.world.find_portion(cell, H.IRON, CellWorld.OWNER_BODY_BASE + k)
		t.world.amount[cell * CellWorld.SLOTS + s] = 0
	t.world.compact(cell)
	t.sleep.mark_cell(cell)


static func _test_refused_portion_is_built_at_every_tick() -> Dictionary:
	## A merge portion a full cell refuses is logged and booked as handed
	## at every tick (design 7.4 step 3), so behind it the build is made
	## at every tick: clause 3 of the condition, alone. The full cell
	## (_full_cell, no steam), eight ticks: the water finds no slot in
	## cell 50 at any of them; every tick's messages hold "tick build:
	## cell 50 has no slot for Water" (and behind it the tick's own count
	## of the refused add, "tick N: 1 portion overflows") and its books
	## hold the water as handed, in the three runs alike. The twin's
	## particle rests on the cell's floor, so from tick REFUSED_ALONE on
	## the readback is the held one, nothing is stirred and no chunk holds
	## liquid: the figure is 4, that the last build said something, and
	## nothing else. A build left out there would leave the message and
	## the book out (the mutant that drops the clause: the fast run's
	## messages lack the line the others' hold). The cell's two floor
	## neighbours, (1, 6) = 49 and (3, 6) = 51, are iron walls from before
	## the first tick (_walled), so that clause 3 is left to act alone:
	## the water is halved at tick 0's boundary (one particle in its cell,
	## under SPLIT_BELOW, and above SPAWN_AMOUNT_Q: the split clause in
	## force), and where the floor cells beside it are open the level law
	## (settling design 6.10) moves one half whole into the empty one, a
	## horizontal pair of one class whose gravity term the move lowers;
	## that half then enters the world as liquid beside the cell's air,
	## colder than it, and the heat pass's warming of it brings a
	## SET_ENERGY at every tick, so the build is denied by clauses 1, 8
	## and 16 beside 3 and the scene no longer tells the mutant apart.
	## With the walls both halves stay in cell 50, refused together.
	## Break: rest behind a build that logged.
	var result := run_alike(func(mode: int) -> CellTick: return _walled(_full_cell(mode, false), [49, 51]), [8])
	var denied: Array[int] = result["denied"]
	var alone := true
	for k in range(REFUSED_ALONE, denied.size()):
		alone = alone and denied[k] == SAID
	var ticks: Array[CellTick] = result["ticks"]
	var lines := PackedStringArray(["tick build: cell 50 has no slot for Water", "tick 7: 1 portion overflows"])
	var handed := int(ticks[FAST].bridge.ledger.handed.get(H.WATER, 0))
	var ok: bool = (_alike(result) and alone and denied[REFUSED_ALONE - 1] != SAID and result["counts"] == [8, 0, 0] and ticks[FAST].messages == lines
		and handed == ONE / 4)
	var msg := "expected the three runs of a refused merge portion alike over 8 ticks, a build at every tick, denied by clause 3 alone (4) from tick %d on, the last tick's messages %s and water handed %d; got %s, messages %s, handed %d" % [
		REFUSED_ALONE, str(lines), ONE / 4, _said(result), str(ticks[FAST].messages), handed]
	return H.result("rest_refused_portion_is_built_at_every_tick", ok, msg)


## refused_portion_is_built_at_every_tick: the first tick denied by clause
## 3 alone, pinned by replay.
const REFUSED_ALONE := 2


static func _test_carried_portion_is_built_until_it_enters() -> Dictionary:
	## An escaped portion a full cell refuses is carried by the bridge and
	## tried again at every build (design 7.4 step 3), so while a row is
	## carried the build is made: clause 2. The full cell with escaped
	## steam (_full_cell): the first build refuses the water and the
	## steam; the steam's row is carried and booked again at every tick
	## with its message, and the water's is refused again. The figure is
	## 6 from tick CARRIED_BOTH to tick 6: a row is carried (2) and the
	## last build said so (4), nothing else. Behind tick 5 two bodies are
	## taken out of the cell by hand (_free_two, marked as a pass's write):
	## the build of tick 6 enters the carried steam first, as gas, and then
	## the water, and nothing is carried or refused from there: neither
	## clause denies tick 7 (the steam then spreads through the room's
	## air, so the scene's builds are made to its end for other reasons).
	## The three runs stand alike throughout. The cell's two floor
	## neighbours, 49 and 51, are iron walls from before the first tick
	## (_walled), for the reason refused_portion_is_built_at_every_tick
	## gives: with them open the level law (settling design 6.10) moves
	## half of the water into cell 51 at tick 1, the SET_ENERGY the heat
	## pass's warming brings it at every tick denies the builds beside
	## clauses 2 and 3 (31 from tick 2), and the scene no longer tells the
	## mutant that drops clause 2 apart. Break: rest while a row is
	## carried (the steam is never credited once a slot is free).
	var result := run_alike(func(mode: int) -> CellTick: return _walled(_full_cell(mode, true), [49, 51]), [6, _free_two, 4])
	var denied: Array[int] = result["denied"]
	var both := true
	for k in range(CARRIED_BOTH, 7):
		both = both and denied[k] == (BRINGS | SAID)
	var ticks: Array[CellTick] = result["ticks"]
	var held: Array[int] = [H.total_amount(ticks[FAST].world, H.STEAM), H.total_amount(ticks[FAST].world, H.WATER), ticks[FAST].bridge.carried_over.size()]
	var ok: bool = (_alike(result) and both and denied[CARRIED_BOTH - 1] != (BRINGS | SAID) and (denied[7] & (BRINGS | SAID)) == 0
		and held == [ONE / 8, ONE / 4, 0])
	var msg := "expected the three runs of a carried escaped portion alike, denied by clauses 2 and 3 alone (6) from tick %d to tick 6, the build of tick 6 entering the steam and the water once two slots are free ([steam, water, carried rows] = [%d, %d, 0]) and neither clause denying tick 7; got %s, %s" % [
		CARRIED_BOTH, ONE / 8, ONE / 4, _said(result), str(held)]
	return H.result("rest_carried_portion_is_built_until_it_enters", ok, msg)


## carried_portion_is_built_until_it_enters: the first tick denied by
## clauses 2 and 3 alone, pinned by replay.
const CARRIED_BOTH := 2


static func _five_keys(mode: int) -> CellTick:
	## A cell with five keys: the 8x8 ring world's floor cell (3, 6) = 51
	## with five particles at rest on its floor in the twin, ONE / 16 each:
	## sand, ash and gravel as sediment, water and mercury as liquid. The
	## merge's four slots take sand, ash, water and gravel (ids 2, 3, 4,
	## 7) and the mercury (8) is its overflow entry.
	var p := L.props()
	var w := L.ring_world(8, 8, p)
	var t := L.tick_over(w, p)
	var cell := w.idx(3, 6)
	var twin := t.solver as LiquidTwinSolver
	var keys: Array = [[H.SAND, KIND_SEDIMENT], [H.ASH, KIND_SEDIMENT], [H.WATER, KIND_LIQUID], [H.GRAVEL, KIND_SEDIMENT], [H.MERCURY, KIND_LIQUID]]
	for k in range(keys.size()):
		var sub: int = keys[k][0]
		var kind: int = keys[k][1]
		L.add(twin.state, w.cell_x(cell) * POS_ONE + POS_ONE * (2 * k + 1) / 10, (w.cell_y(cell) + 1) * POS_ONE - 1, 0, 0, sub, kind, ONE / 16,
			w.ambient_energy_of(ONE / 16, sub, p))
	return dress(t, mode)


static func _test_fifth_substance_three_ways() -> Dictionary:
	## A fifth key in a cell is the merge's overflow entry, entered behind
	## the cell's slots and logged at every build that holds it (design
	## 7.2). Five keys in one cell (_five_keys), six ticks: every build
	## logs "tick build: cell 51 holds a fifth substance, raise
	## MERGE_SLOTS" and enters all five, the mercury last, from the
	## overflow list; the three runs stand alike at every tick, the
	## message among what is compared, so the overflow's index by cell
	## enters the entry where the old walk of the whole list did. The
	## sediment stays liquid-owned: the cell's liquid is water and
	## mercury in equal amounts, of density (1_048_576 + 14_155_776) / 2 =
	## 7_602_176, above the sand's 2_621_440, the ash's 524_288 and the
	## gravel's 2_306_867, and its carrier mass, 65_536 * 15_204_352, is
	## above their masses together, 65_536 * 5_452_595: the draft law
	## floats all three (HandoffPass, R56). The build is made at every
	## tick, FIFTH holding the row: 13 from tick 3 on, the line the build
	## said (4), the SET_ENERGY the cell is sent at every tick, the
	## merge's energy for a cell being its four slots' and not the
	## entry's (8; LiquidBridge's header), and the readback built anew
	## behind that edit (1). The cell's two floor neighbours, (2, 6) = 50
	## and (4, 6) = 52, are iron walls from before the first tick
	## (_walled): where they are open the level law (settling design 6.10)
	## moves the lighter keys whole into them in tick 1's substeps (a
	## particle of a lighter class over the denser ones lowers its gravity
	## term by crossing into an empty cell at the same floor; the mercury,
	## the densest, stays), so from tick 1 the cell holds two keys, no
	## build holds a fifth and the overflow entry's walk is made by tick
	## 0's build alone. With the walls the five keys stay in the one cell
	## to the end. Break: enter an overflow entry before the cell's slots,
	## or not at all.
	var result := run_alike(func(mode: int) -> CellTick: return _walled(_five_keys(mode), [50, 52]), [6])
	var ticks: Array[CellTick] = result["ticks"]
	var w := ticks[FAST].world
	var cell := w.idx(3, 6)
	var portions := L.liquid_portions(w, cell)
	var expected: Array[int] = [H.SAND, ONE / 16, H.ASH, ONE / 16, H.WATER, ONE / 16, H.GRAVEL, ONE / 16, H.MERCURY, ONE / 16]
	var line := "tick build: cell 51 holds a fifth substance, raise MERGE_SLOTS"
	var liquid: Array[int] = [w.liquid_density(cell, ticks[FAST].props), w.carrier_mass(cell, ticks[FAST].props)]
	var ok: bool = (_alike(result) and result["denied"] == FIFTH and portions == expected and ticks[FAST].messages.has(line) and cell == 51
		and liquid == [7_602_176, 65_536 * 15_204_352])
	var msg := "expected the three runs of a cell with five keys alike over 6 ticks, the clauses denied %s, the cell's liquid portions %s, its liquid's [density, carrier mass] [7602176, %d] and the fifth key's line in the last tick's messages; got %s, portions %s, liquid %s, messages %s" % [
		str(FIFTH), str(expected), 65_536 * 15_204_352, _said(result), str(portions), str(liquid), str(ticks[FAST].messages)]
	return H.result("rest_fifth_substance_three_ways", ok, msg)


## fifth_substance_three_ways' row, pinned by replay.
const FIFTH: Array[int] = [1, 29, 29, 13, 13, 13]


## slot_of_no_amount_is_said_at_every_tick: the sealed cell (3, 3) of a
## room 8 cells wide.
const NIL_CELL := 3 * 8 + 3


static func _nil_room(mode: int) -> CellTick:
	## A merge slot in use that holds no amount: the 8x8 ring world with
	## the cell (3, 3) sealed by four walls and emptied of its air, and a
	## stub solver that hands one readback at every tick, whose one slot
	## in use is water of amount 0 at an energy of 7 in that cell. No
	## solver hands such a slot (a merge passes a dead particle by and
	## takes a slot for a key that counts a particle: BridgeReadback's
	## header has the stages' lines).
	var p := L.props()
	var w := L.ring_world(8, 8, p)
	_wall_up(w, p, [NIL_CELL - 1, NIL_CELL + 1, NIL_CELL - 8, NIL_CELL + 8])
	for s in range(w.count[NIL_CELL]):
		w.amount[NIL_CELL * CellWorld.SLOTS + s] = 0
	w.compact(NIL_CELL)
	w.set_ambient(NIL_CELL, p)
	var t := CellTick.new(w, p, Vessel.new())
	var r := _blank(w)
	_lay(w, p, r, NIL_CELL, H.WATER, KIND_LIQUID, 1)
	r.slot_amount[NIL_CELL * LiquidConstants.MERGE_SLOTS] = 0
	r.slot_energy[NIL_CELL * LiquidConstants.MERGE_SLOTS] = 7
	var stub := StubLiquidSolver.new()
	stub.laid = [r]
	t.solver = stub
	return dress(t, mode)


static func _test_slot_of_no_amount_is_said_at_every_tick() -> Dictionary:
	## The condition's premise that a slot in use holds an amount above 0,
	## made loud and held (plan Task 22b, fix round 1; ruling R164). A
	## merge portion of no amount leaves its energy in the cell and no
	## portion (the compaction drops it), so a build that hands one on is
	## not the identity, marks only a cell that holds no liquid, and on
	## the readback handed again would be taken for one. The build says
	## every such portion, "tick build: cell 27 holds a merge portion of
	## Water with no amount", and a build that said something is built
	## behind (clause 3). The nil room (_nil_room), six ticks: the line
	## at every tick; the row is NIL_ROW, 4 and nothing else from tick 2
	## on, every build made; the cell holds no portion and 7 more of
	## energy a tick, 42 at the end (an empty sealed cell has no thermal
	## mass and exchanges none). The fast and the built runs stand alike.
	## The bridge as it was did the same to the world and said nothing:
	## the was run differs at every tick in its messages, and in nothing
	## else. Break: say nothing of a portion of no amount (the fast run
	## rests from tick 2 on and the cell's energy stays at 14), or take
	## such a slot by the direct path (an empty portion stays in the
	## cell).
	var result := run_alike(_nil_room, [6])
	var differ: PackedStringArray = result["differ"]
	var only_the_line := differ.size() == 6
	for line in differ:
		only_the_line = only_the_line and line.ends_with(", was: messages")
	var ticks: Array[CellTick] = result["ticks"]
	var said := PackedStringArray(["tick build: cell 27 holds a merge portion of Water with no amount"])
	var cell: Array[int] = [ticks[FAST].world.count[NIL_CELL], ticks[FAST].world.energy[NIL_CELL], ticks[WAS].world.energy[NIL_CELL]]
	var ok: bool = (only_the_line and result["denied"] == NIL_ROW and result["denied"] == result["built_denied"] and result["counts"] == [6, 0, 0]
		and ticks[FAST].messages == said and ticks[BUILT].messages == said and ticks[WAS].messages.is_empty() and cell == [0, 42, 42] and NIL_CELL == 27)
	var msg := "expected the fast and the built runs alike over 6 ticks, each tick saying %s, the clauses denied %s with every build made, the was run differing in its messages alone at each of the 6 ticks, and the cell's [portions, energy, the was run's energy] = [0, 42, 42]; got %s, messages %s and %s, the was run's %s, %s" % [
		str(said), str(NIL_ROW), _said(result), str(ticks[FAST].messages), str(ticks[BUILT].messages), str(ticks[WAS].messages), str(cell)]
	return H.result("rest_slot_of_no_amount_is_said_at_every_tick", ok, msg)


## slot_of_no_amount_is_said_at_every_tick's row, pinned by replay: tick
## 1 the first apply's mask (8) and the line (4), then the line alone.
const NIL_ROW: Array[int] = [1, 12, 4, 4, 4, 4]


static func _sky_drop(mode: int) -> CellTick:
	## Liquid in a sky cell: the 8x8 ring world with its top row open to
	## the sky and one particle of water ONE / 8 in the sky cell (3, 0) =
	## 3, nothing else.
	var p := L.props()
	var w := L.ring_world(8, 8, p, true)
	var t := L.tick_over(w, p)
	L.add((t.solver as LiquidTwinSolver).state, 3 * POS_ONE + POS_ONE / 2, POS_ONE / 2, 0, 0, H.WATER, KIND_LIQUID, ONE / 8,
		w.ambient_energy_of(ONE / 8, H.WATER, p))
	return dress(t, mode)


static func _test_sky_slot_three_ways() -> Dictionary:
	## What the merge reports in a sky cell leaves the world (ruling R76):
	## booked in the ledger's sky figures, a remove queued for the apply.
	## A particle in a sky cell (_sky_drop), six ticks. Tick 0: the slot
	## of cell 3 leaves by the sky (sky_out holds ONE / 8 of water) and
	## the apply sends its remove, in the three runs alike; the particle
	## is gone from the solver and the readback behind it names nothing.
	## The edit stirs the solver, so the build behind it is made (tick
	## 1's figure holds 8, with the readback built anew, 1); the solver,
	## empty, then sleeps and from tick SKY_FROM on no build is made.
	## Break: leave a sky cell's slot out of the walk (the particle stays,
	## and the sky books nothing).
	var seen: Array[int] = []
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			seen.append_array([int(t.bridge.ledger.sky_out.get(H.WATER, 0)), t.bridge.sent.size(), t.solver.live_count()])
	var result := run_alike(_sky_drop, [1, note, 5])
	var denied: Array[int] = result["denied"]
	var ok: bool = (_alike(result) and seen == [ONE / 8, 1, 0] and (denied[1] & (OBJECT | STIRRED)) == (OBJECT | STIRRED)
		and _ends_at_rest(result, SKY_FROM))
	var msg := "expected the three runs of a particle in a sky cell alike over 6 ticks, tick 0's [water out by the sky, edits sent, live particles] = [%d, 1, 0], tick 1 built on a new readback behind the edit, and no build from tick %d on; got %s, %s" % [
		ONE / 8, SKY_FROM, str(seen), _said(result)]
	return H.result("rest_sky_slot_three_ways", ok, msg)


## sky_slot_three_ways' first tick with no build, pinned by replay.
const SKY_FROM := 2


## direct_entries_beside_a_sky_cell_three_ways: the room, 10 by 8; its
## four sides in the order the test names them (an open cell left of,
## right of, below and above a sky cell); for each side the cell that
## takes the build's first direct entry, (8, 2), (1, 2), (3, 1) and (3,
## 5), emptied of its air, and the cell that takes the second, (8, 3),
## (1, 3), (6, 1) and (6, 5), with its air; the rows of the two side
## columns made sky (1 to 3, as a vessel's above its rim), the two sky
## cells laid by hand in the floor row, (3, 6) and (6, 6); the room's
## sky cells (the top row's eight, the columns' six, the two by hand);
## and the run's ticks. Each cell is written as x + BESIDE_WIDTH y, the
## left side's x as BESIDE_WIDTH - 2 and the floor row as BESIDE_HEIGHT - 2.
const BESIDE_WIDTH := 10
const BESIDE_HEIGHT := 8
const BESIDE_SIDES: PackedStringArray = ["left", "right", "below", "above"]
const BESIDE_FIRST: Array[int] = [BESIDE_WIDTH - 2 + 2 * BESIDE_WIDTH, 1 + 2 * BESIDE_WIDTH, 3 + 1 * BESIDE_WIDTH, 3 + 5 * BESIDE_WIDTH]
const BESIDE_SECOND: Array[int] = [BESIDE_WIDTH - 2 + 3 * BESIDE_WIDTH, 1 + 3 * BESIDE_WIDTH, 6 + 1 * BESIDE_WIDTH, 6 + 5 * BESIDE_WIDTH]
const BESIDE_COLUMN_ROWS := 3
const BESIDE_HAND_SKY: Array[int] = [3 + (BESIDE_HEIGHT - 2) * BESIDE_WIDTH, 6 + (BESIDE_HEIGHT - 2) * BESIDE_WIDTH]
const BESIDE_SKY_CELLS := BESIDE_WIDTH - 2 + 2 * BESIDE_COLUMN_ROWS + 2
const BESIDE_TICKS := 3


static func _beside_sky_readback(w: CellWorld, p: CellProps) -> BridgeReadback:
	## The merge of the room beside the sky: water ONE in each cell of
	## BESIDE_FIRST (one slot: an empty cell's fill within the portion's
	## bound), water ONE / 2 in each of BESIDE_SECOND (one slot beside the
	## cell's air: two portions of six, every amount above 0), and water
	## ONE / 4 in every sky cell of the room; no escaped entry and no
	## overflow entry, so no named cell is the escaped cursor's or has an
	## overflow entry.
	var r := _blank(w)
	for cell in BESIDE_FIRST:
		_lay(w, p, r, cell, H.WATER, KIND_LIQUID, ONE)
	for cell in BESIDE_SECOND:
		_lay(w, p, r, cell, H.WATER, KIND_LIQUID, ONE / 2)
	for cell in range(w.cell_count):
		if w.mask[cell] == CellWorld.MASK_SKY:
			_lay(w, p, r, cell, H.WATER, KIND_LIQUID, ONE / 4)
	return r


static func _beside_sky(mode: int) -> CellTick:
	## The room beside the sky under a tick: a ring world of BESIDE_WIDTH
	## by BESIDE_HEIGHT with its top row open to the sky (the vessel's own
	## first case: an open cell of row 1 under a sky cell); rows 1 to
	## BESIDE_COLUMN_ROWS of its two side columns made sky as a vessel's
	## are above its rim (Vessel.build; its second case: an open cell of
	## column 1 or of column BESIDE_WIDTH - 2 beside a sky cell), each
	## laid air ONE at ambient as the top row's cells hold it; the two
	## cells of BESIDE_HAND_SKY made sky by hand, their air kept (an open
	## cell above a sky cell, which no vessel lays); the four cells of
	## BESIDE_FIRST emptied of their air. A stub solver hands two
	## readbacks laid alike (_beside_sky_readback) in turn, so that every
	## build is made on another object than the last's.
	var p := L.props()
	var w := L.ring_world(BESIDE_WIDTH, BESIDE_HEIGHT, p, true)
	for y in range(1, BESIDE_COLUMN_ROWS + 1):
		for x: int in [0, BESIDE_WIDTH - 1]:
			var side := w.idx(x, y)
			w.mask[side] = CellWorld.MASK_SKY
			w.wall_substance[side] = 0
			w.add_portion(side, H.AIR, ONE, GAS)
			w.set_ambient(side, p)
	for cell in BESIDE_HAND_SKY:
		w.mask[cell] = CellWorld.MASK_SKY
	for cell in BESIDE_FIRST:
		for s in range(w.count[cell]):
			w.amount[cell * CellWorld.SLOTS + s] = 0
		w.compact(cell)
		w.set_ambient(cell, p)
	var t := CellTick.new(w, p, Vessel.new())
	var stub := StubLiquidSolver.new()
	for _turn in range(2):
		stub.laid.append(_beside_sky_readback(w, p))
	t.solver = stub
	return dress(t, mode)


static func _beside_label(cell: int) -> String:
	## A named cell of the room beside the sky as the test's message says
	## it: its side, its entry and its place.
	var at := BESIDE_FIRST.find(cell)
	var entry := "first"
	if at < 0:
		at = BESIDE_SECOND.find(cell)
		entry = "second"
	return "%s %s (%d, %d)" % [BESIDE_SIDES[at], entry, cell % BESIDE_WIDTH, cell / BESIDE_WIDTH]


static func _beside_parted(a: CellWorld, b: CellWorld) -> PackedStringArray:
	## The cells of the room beside the sky whose words (_slot_words) two
	## worlds hold differently: the eight named cells by their labels
	## (_beside_label), then how many other cells.
	var named: Array[int] = []
	for k in range(BESIDE_SIDES.size()):
		named.append_array([BESIDE_FIRST[k], BESIDE_SECOND[k]])
	var parted := PackedStringArray()
	for cell in named:
		if _slot_words(a, cell) != _slot_words(b, cell):
			parted.append(_beside_label(cell))
	var others := 0
	for cell in range(a.cell_count):
		if not named.has(cell) and _slot_words(a, cell) != _slot_words(b, cell):
			others += 1
	if others > 0:
		parted.append("%d other cell(s)" % others)
	return parted


static func _beside_held(w: CellWorld) -> PackedStringArray:
	## The named cells of the room beside the sky that do not hold, going
	## into a build, what their entry asks: a cell of BESIDE_FIRST that
	## holds a portion the liquid does not own, and a cell of
	## BESIDE_SECOND that holds none; each by its label (_beside_label).
	var wrong := PackedStringArray()
	for k in range(BESIDE_SIDES.size()):
		for cell: int in [BESIDE_FIRST[k], BESIDE_SECOND[k]]:
			var kept := 0
			for s in range(w.count[cell]):
				if w.owner[cell * CellWorld.SLOTS + s] != LIQUID:
					kept += 1
			if (kept > 0) == (cell == BESIDE_FIRST[k]):
				wrong.append("%s holds %d portion(s) the liquid does not own" % [_beside_label(cell), kept])
	return wrong


static func _test_direct_entries_beside_a_sky_cell_three_ways() -> Dictionary:
	## The two direct entries of LiquidBridge.build's step 3 take an open
	## cell on every side of a sky cell as _take hands it on: into the
	## world. The condition at the head of the two entries repeats
	## _take's test of the sky (a cell that passes it never reaches
	## _take), and a change of _take's test that acts in a cell beside a
	## sky cell, made in the product and in ReferenceLiquidBridge's copy
	## and not in the condition, parts the build from the bridge as it
	## was in that cell alone; no other scene of the suite hands a merge
	## portion to an open cell left of, right of or above a sky cell
	## (the hygiene plan's mutation 14 passed the whole unit suite). The
	## room beside the sky (_beside_sky): for each side two open cells
	## beside a sky cell, the vessel's own two cases by their layout (an
	## open cell under the top row; an open cell beside a side column
	## made sky above the rim, on each side of the room) and an open cell
	## above a sky cell laid by hand; one of each side's two emptied of
	## its air and laid water ONE (the first direct entry: no portion
	## held, the fill within the bound), the other keeping its air and
	## laid water ONE / 2 (the second: its portions and slots six or
	## fewer); every sky cell laid water ONE / 4, which leaves by _take's
	## sky branch in the same builds. Three ticks, the stub handing two
	## readbacks laid alike in turn, so every build is made. The three
	## runs stand alike at every tick; and the scene is met on the fast
	## run, cell by cell and build by build. Going into each build (before
	## tick 0, and behind each tick but the last: nothing writes the world
	## between a tick's hash point and the next build, the stub's
	## substeps changing nothing), each cell of BESIDE_FIRST holds no
	## portion the liquid does not own and each of BESIDE_SECOND holds at
	## least one (its air) (_beside_held). That shows the entry each takes:
	## step 1 drops every liquid-owned portion (build asserts it), and
	## step 2's displacement moves gas only out of a cell the merge
	## closes and only into one it does not, so at step 3 a first cell,
	## closed by its water ONE, holds no portion (held 0, its fill ONE
	## within the bound: the first entry), and a second cell, its water
	## ONE / 2 closing nothing, still holds its air (held 1 and one slot:
	## the second entry). Behind each tick [entered_alone, entered_open] =
	## [4, 4] (only the eight named cells are open cells the merge names,
	## a cell takes one entry a build) and BESIDE_SKY_CELLS times ONE / 4
	## of water out by the sky. A cell that held the wrong portions is
	## named by its label in the message (a scene with one side's first
	## cell aired and another side's second cell emptied, their merges
	## swapped with them, reads [4, 4] and fails here by those two cells:
	## logs/task-1/fix1-swapped-scene.log). On a
	## difference the message names, for the built and the was run, the
	## first tick behind which a named cell parted from the fast run's and
	## the cells that did, by side and entry. Break: widen _take's test to
	## a cell beside a sky cell on any one side, in the product and in
	## the reference, and leave the condition (that side's two cells part
	## in the was run; the plan 2026-12-30-entry-condition-beside-sky's
	## logs/task-1/mutation-<side>.log, one for each side).
	var seen: Array = []
	var first_parted := {}
	var fast_of := {}
	var held_wrong := PackedStringArray()
	var hold := func(state: Dictionary, mode: int) -> void:
		if mode == FAST:
			var t: CellTick = state["tick"]
			for line in _beside_held(t.world):
				held_wrong.append("into build %d: %s" % [seen.size(), line])
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			fast_of["tick"] = t
			seen.append([t.bridge.entered_alone, t.bridge.entered_open, int(t.bridge.ledger.sky_out.get(H.WATER, 0))])
		elif not first_parted.has(MODES[mode]):
			var fast: CellTick = fast_of["tick"]
			var cells := _beside_parted(fast.world, t.world)
			if not cells.is_empty():
				first_parted[MODES[mode]] = "%s behind tick %d: %s" % [MODES[mode], seen.size() - 1, ", ".join(cells)]
	var script: Array = []
	for _n in range(BESIDE_TICKS):
		script.append_array([hold, 1, note])
	var result := run_alike(_beside_sky, script)
	var each: Array = []
	for _n in range(BESIDE_TICKS):
		each.append([4, 4, BESIDE_SKY_CELLS * (ONE / 4)])
	var parted := PackedStringArray()
	for key: String in first_parted:
		parted.append(String(first_parted[key]))
	var first := PackedStringArray()
	var second := PackedStringArray()
	for k in range(BESIDE_SIDES.size()):
		first.append(_beside_label(BESIDE_FIRST[k]))
		second.append(_beside_label(BESIDE_SECOND[k]))
	var ok: bool = (_alike(result) and result["counts"] == [BESIDE_TICKS, 0, 0] and seen == each and parted.is_empty()
		and held_wrong.is_empty())
	var msg := "expected the three runs of the room beside the sky alike over %d ticks, every build made, going into each build of the fast run no portion but the liquid's in the cells of the first direct entry (%s) and one at least in those of the second (%s), and behind each tick [entered_alone, entered_open, water out by the sky] = [4, 4, %d]; got %s; the cells that held otherwise: %s; the named cells parted from the fast run's: %s; %s" % [
		BESIDE_TICKS, ", ".join(first), ", ".join(second), BESIDE_SKY_CELLS * (ONE / 4), str(seen),
		"none" if held_wrong.is_empty() else "; ".join(held_wrong.slice(0, 6)), "none" if parted.is_empty() else "; ".join(parted), _said(result)]
	return H.result("rest_direct_entries_beside_a_sky_cell_three_ways", ok, msg)


## direct_entries_beside_an_entered_cell_three_ways: the room, 11 by 8
## (a ring world: its open cells x 1 to 9, y 1 to 6); the two cells with
## an overflow entry, (2, 2) and (4, 5), and the two with an escaped
## entry, (6, 2) and (8, 5), none in a border column or row, no two
## adjacent and no two sharing a neighbour; the seven sides in the order
## the test names them; for each side the cell that takes the build's
## first direct entry, emptied of its air, and the cell that takes the
## second, with its air (around the first overflow cell the left and the
## above cell take the first entry and the right and the below cell the
## second, around the second the other way round; around the first
## escaped cell the left and the right cell take the first entry and the
## above cell the second, around the second the other way round); the
## amount of each overflow entry and of each escaped entry; and the
## run's ticks. Each cell is written as x + ENTERED_WIDTH y, each named
## cell as its entered cell and a step to the side.
const ENTERED_WIDTH := 11
const ENTERED_HEIGHT := 8
const ENTERED_OVER_A := 2 + 2 * ENTERED_WIDTH
const ENTERED_OVER_B := 4 + 5 * ENTERED_WIDTH
const ENTERED_ESC_A := 6 + 2 * ENTERED_WIDTH
const ENTERED_ESC_B := 8 + 5 * ENTERED_WIDTH
const ENTERED_OVERFLOW: Array[int] = [ENTERED_OVER_A, ENTERED_OVER_B]
const ENTERED_ESCAPED: Array[int] = [ENTERED_ESC_A, ENTERED_ESC_B]
const ENTERED_SIDES: PackedStringArray = ["left of an overflow cell", "right of an overflow cell", "above an overflow cell",
	"below an overflow cell", "left of an escaped cell", "above an escaped cell", "right of an escaped cell"]
const ENTERED_FIRST: Array[int] = [ENTERED_OVER_A - 1, ENTERED_OVER_B + 1, ENTERED_OVER_A - ENTERED_WIDTH, ENTERED_OVER_B + ENTERED_WIDTH,
	ENTERED_ESC_A - 1, ENTERED_ESC_B - ENTERED_WIDTH, ENTERED_ESC_A + 1]
const ENTERED_SECOND: Array[int] = [ENTERED_OVER_B - 1, ENTERED_OVER_A + 1, ENTERED_OVER_B - ENTERED_WIDTH, ENTERED_OVER_A + ENTERED_WIDTH,
	ENTERED_ESC_B - 1, ENTERED_ESC_A - ENTERED_WIDTH, ENTERED_ESC_B + 1]
const ENTERED_OVER := ONE / 16
const ENTERED_ESCAPE := ONE / 8
const ENTERED_TICKS := 3


static func _beside_entries_readback(w: CellWorld, p: CellProps) -> BridgeReadback:
	## The merge of the room of the entered cells: water ONE in each cell
	## of ENTERED_FIRST (one slot: an empty cell's fill within the
	## portion's bound), water ONE / 2 in each of ENTERED_SECOND (one slot
	## beside the cell's air: two portions of six, every amount above 0);
	## in each cell of ENTERED_OVERFLOW four slots, sand, ash and gravel
	## as sediment and mercury as liquid, ONE / 16 each in the order of
	## their ids, and a fifth key, water ENTERED_OVER, as its overflow
	## entry (the five keys of _five_keys' cell, water the fifth); and for
	## each cell of ENTERED_ESCAPED an escaped entry of air ENTERED_ESCAPE at
	## ambient, the list cell-ascending. The four entered cells take no
	## direct entry (an overflow cell is in the overflow list, an escaped
	## cell the escaped cursor's next), and every named cell's first merge
	## slot names a key.
	var r := _blank(w)
	for cell in ENTERED_FIRST:
		_lay(w, p, r, cell, H.WATER, KIND_LIQUID, ONE)
	for cell in ENTERED_SECOND:
		_lay(w, p, r, cell, H.WATER, KIND_LIQUID, ONE / 2)
	var over: Array[Dictionary] = []
	for cell in ENTERED_OVERFLOW:
		_lay(w, p, r, cell, H.SAND, KIND_SEDIMENT, ONE / 16)
		_lay(w, p, r, cell, H.ASH, KIND_SEDIMENT, ONE / 16)
		_lay(w, p, r, cell, H.GRAVEL, KIND_SEDIMENT, ONE / 16)
		_lay(w, p, r, cell, H.MERCURY, KIND_LIQUID, ONE / 16)
		over.append({"cell": cell, "substance": H.WATER, "kind": KIND_LIQUID, "amount": ENTERED_OVER,
			"energy": w.ambient_energy_of(ENTERED_OVER, H.WATER, p)})
		r.live += 1
	r.overflow = over
	for cell in ENTERED_ESCAPED:
		r.escaped_cell.append(cell)
		r.escaped_substance.append(H.AIR)
		r.escaped_amount.append(ENTERED_ESCAPE)
		r.escaped_energy.append(w.ambient_energy_of(ENTERED_ESCAPE, H.AIR, p))
	return r


static func _beside_entries(mode: int) -> CellTick:
	## The room of the entered cells under a tick: a ring world of
	## ENTERED_WIDTH by ENTERED_HEIGHT, every open cell holding air ONE at
	## ambient, the seven cells of ENTERED_FIRST emptied of their air. A
	## stub solver hands two readbacks laid alike
	## (_beside_entries_readback) in turn, so that every build is made on
	## another object than the last's.
	var p := L.props()
	var w := L.ring_world(ENTERED_WIDTH, ENTERED_HEIGHT, p)
	for cell in ENTERED_FIRST:
		for s in range(w.count[cell]):
			w.amount[cell * CellWorld.SLOTS + s] = 0
		w.compact(cell)
		w.set_ambient(cell, p)
	var t := CellTick.new(w, p, Vessel.new())
	t.heat = WordsBehindBuild.new()
	var stub := StubLiquidSolver.new()
	for _turn in range(2):
		stub.laid.append(_beside_entries_readback(w, p))
	t.solver = stub
	return dress(t, mode)


static func _entered_label(cell: int) -> String:
	## A named cell of the room of the entered cells as the test's message
	## says it: its side, its entry and its place.
	var at := ENTERED_FIRST.find(cell)
	var entry := "first"
	if at < 0:
		at = ENTERED_SECOND.find(cell)
		entry = "second"
	return "%s %s (%d, %d)" % [ENTERED_SIDES[at], entry, cell % ENTERED_WIDTH, cell / ENTERED_WIDTH]


static func _behind_build(words: Array, cell: int) -> Array:
	## A cell's words (_slot_words' list) in the world's words as a
	## WordsBehindBuild kept them.
	var base := cell * CellWorld.SLOTS
	var sub: PackedInt32Array = words[0]
	var amt: PackedInt64Array = words[1]
	var own: PackedInt32Array = words[2]
	var solv: PackedInt32Array = words[3]
	var count: PackedInt32Array = words[4]
	var energy: PackedInt64Array = words[5]
	return [sub.slice(base, base + CellWorld.SLOTS), amt.slice(base, base + CellWorld.SLOTS), own.slice(base, base + CellWorld.SLOTS),
		solv.slice(base, base + CellWorld.SLOTS), count[cell], energy[cell]]


static func _entered_parted(a: Array, b: Array) -> PackedStringArray:
	## The cells of the room of the entered cells whose words two runs'
	## builds left differently (each run's world's words as its
	## WordsBehindBuild kept them, _behind_build): the fourteen named
	## cells by their labels (_entered_label), then how many other cells.
	var named: Array[int] = []
	for k in range(ENTERED_SIDES.size()):
		named.append_array([ENTERED_FIRST[k], ENTERED_SECOND[k]])
	var parted := PackedStringArray()
	for cell in named:
		if _behind_build(a, cell) != _behind_build(b, cell):
			parted.append(_entered_label(cell))
	var others := 0
	var cells: PackedInt32Array = a[4]
	for cell in range(cells.size()):
		if not named.has(cell) and _behind_build(a, cell) != _behind_build(b, cell):
			others += 1
	if others > 0:
		parted.append("%d other cell(s)" % others)
	return parted


static func _entered_held(w: CellWorld) -> PackedStringArray:
	## The named cells of the room of the entered cells that do not hold,
	## going into a build, what their entry asks: a cell of ENTERED_FIRST
	## that holds a portion the liquid does not own, and a cell of
	## ENTERED_SECOND that holds none; each by its label (_entered_label).
	var wrong := PackedStringArray()
	for k in range(ENTERED_SIDES.size()):
		for cell: int in [ENTERED_FIRST[k], ENTERED_SECOND[k]]:
			var kept := 0
			for s in range(w.count[cell]):
				if w.owner[cell * CellWorld.SLOTS + s] != LIQUID:
					kept += 1
			if (kept > 0) == (cell == ENTERED_FIRST[k]):
				wrong.append("%s holds %d portion(s) the liquid does not own" % [_entered_label(cell), kept])
	return wrong


static func _test_direct_entries_beside_an_entered_cell_three_ways() -> Dictionary:
	## The two direct entries of LiquidBridge.build's step 3 take an open
	## cell beside a cell with an overflow entry or an escaped entry, and
	## the entry is entered in its own cell by the general functions
	## (_enter_overflow, _enter_escaped), as the bridge as it was enters
	## it. The condition at the head of the two entries repeats the tests
	## by which _enter_escaped and _enter_overflow find a cell's entries
	## (a cell with an entry never takes a direct one), and a change of
	## one of those tests that gives an entry to a cell beside its own,
	## made in the product and in ReferenceLiquidBridge's copy and not in
	## the condition, loses the entry where that cell takes a direct
	## entry: the build parts from the bridge as it was there alone.
	## Before this test the suite caught such a change, where it did, by
	## where the crowd's stream laid its cells (the plan
	## 2026-12-31-entry-terms-hygiene, Task 2's brief, "The gap, as
	## measured"); this scene lays a direct entry of each kind on each
	## side by hand. The room of the entered cells
	## (_beside_entries): two cells with an overflow entry (four merge
	## slots in use and a fifth key in the overflow list) and two with an
	## escaped entry of air, no two adjacent or sharing a neighbour; an
	## open cell on each of the four sides of an overflow cell and left
	## of, above and right of an escaped cell, seven sides, each with one
	## cell emptied of its air and laid water ONE (the first direct entry:
	## no portion held, the fill within the bound) and one keeping its air
	## and laid water ONE / 2 (the second: its portions and slots six or
	## fewer), so every named cell's first merge slot names a key, which
	## is what each changed law asks of the cell it enters an entry in.
	## Three ticks, the stub handing two readbacks laid alike in turn, so
	## every build is made. The three runs stand alike at every tick; and
	## the scene is met on the fast run, cell by cell and build by build:
	## going into each build each cell of ENTERED_FIRST holds no portion
	## the liquid does not own and each of ENTERED_SECOND holds at least
	## one (its air) (_entered_held), which shows the entry each takes as
	## in direct_entries_beside_a_sky_cell_three_ways; and behind each
	## tick [entered_alone, entered_open] = [7, 7] (the fourteen named
	## cells are the only open cells the merge names that have no entry,
	## a cell takes one entry a build), the line "tick build: cell <c>
	## holds a fifth substance, raise MERGE_SLOTS" said for each of the
	## two overflow cells (its entry entered there), and the world's air 47
	## cells of ONE (the room's 54 open cells less the seven emptied) and
	## two escaped entries of ENTERED_ESCAPE a build more (each entered).
	## A cell that held the wrong portions is named by its label in the
	## message (a scene with one side's first cell aired and another
	## side's second cell emptied, their merges swapped with them, reads
	## [7, 7] and fails here by those two cells:
	## logs/task-2/variant-swapped.log of the plan
	## 2026-12-31-entry-terms-hygiene). On a difference the message names,
	## for the built and the was run, the first build whose words in a
	## named cell parted from the fast run's and the cells that did, by
	## side and entry; it reads the world as each build left it
	## (WordsBehindBuild), since behind a whole tick a later pass of the
	## tick has carried a difference of a quantum of air through the room
	## (read behind the tick, the first change below names more named
	## cells than its side's two, and other cells besides:
	## logs/task-2/variant-after-tick.log of the same plan). Break: change
	## _enter_overflow's test to enter a cell's overflow entry in the cell
	## on any one of its four sides when that cell's first merge slot
	## names a key, or _enter_escaped's to enter an escaped entry in the
	## cell left of or above its own on the same terms, in the product and
	## in the reference, and leave the condition (that side's two cells
	## part in the was run by build 0: the same plan's
	## logs/task-2/mutation-<change>.log, one for each of the six; with the
	## condition changed alike the three runs stand alike,
	## logs/task-2/control-<change>.log). The same change for the cell
	## right of an escaped cell ends in the build's closing assertion that
	## the escaped list is cell-ascending
	## (logs/task-2/mutation-escaped-right.log: the run is invalid).
	var seen: Array = []
	var first_parted := {}
	var fast_of := {}
	var held_wrong := PackedStringArray()
	var hold := func(state: Dictionary, mode: int) -> void:
		if mode == FAST:
			var t: CellTick = state["tick"]
			for line in _entered_held(t.world):
				held_wrong.append("into build %d: %s" % [seen.size(), line])
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		var words: Array = (t.heat as WordsBehindBuild).words
		if mode == FAST:
			fast_of["words"] = words
			var fifth := 0
			for cell in ENTERED_OVERFLOW:
				if t.messages.has("tick build: cell %d holds a fifth substance, raise MERGE_SLOTS" % cell):
					fifth += 1
			seen.append([t.bridge.entered_alone, t.bridge.entered_open, fifth, H.total_amount(t.world, H.AIR)])
		elif not first_parted.has(MODES[mode]):
			var cells := _entered_parted(fast_of["words"], words)
			if not cells.is_empty():
				first_parted[MODES[mode]] = "%s by build %d: %s" % [MODES[mode], seen.size() - 1, ", ".join(cells)]
	var script: Array = []
	for _n in range(ENTERED_TICKS):
		script.append_array([hold, 1, note])
	var result := run_alike(_beside_entries, script)
	var air := ((ENTERED_WIDTH - 2) * (ENTERED_HEIGHT - 2) - ENTERED_FIRST.size()) * ONE
	var each: Array = []
	for k in range(ENTERED_TICKS):
		each.append([ENTERED_FIRST.size(), ENTERED_SECOND.size(), ENTERED_OVERFLOW.size(), air + (k + 1) * ENTERED_ESCAPED.size() * ENTERED_ESCAPE])
	var parted := PackedStringArray()
	for key: String in first_parted:
		parted.append(String(first_parted[key]))
	var first := PackedStringArray()
	var second := PackedStringArray()
	for k in range(ENTERED_SIDES.size()):
		first.append(_entered_label(ENTERED_FIRST[k]))
		second.append(_entered_label(ENTERED_SECOND[k]))
	var ok: bool = (_alike(result) and result["counts"] == [ENTERED_TICKS, 0, 0] and seen == each and parted.is_empty()
		and held_wrong.is_empty())
	var msg := "expected the three runs of the room of the entered cells alike over %d ticks, every build made, going into each build of the fast run no portion but the liquid's in the cells of the first direct entry (%s) and one at least in those of the second (%s), and behind each tick [entered_alone, entered_open, the fifth-substance lines of the overflow cells, the world's air] = %s; got %s; the cells that held otherwise: %s; the named cells parted from the fast run's: %s; %s" % [
		ENTERED_TICKS, ", ".join(first), ", ".join(second), str(each), str(seen),
		"none" if held_wrong.is_empty() else "; ".join(held_wrong.slice(0, 6)), "none" if parted.is_empty() else "; ".join(parted), _said(result)]
	return H.result("rest_direct_entries_beside_an_entered_cell_three_ways", ok, msg)


static func _full_pool(mode: int) -> CellTick:
	## The pool suite's pool near its bound under a tick: the open 4x4
	## world (256 slots) with 254 water particles of 2000 quanta at rest,
	## and ten liquid paints of water into cell 5 queued for tick 0, 3000
	## quanta and k more for k from 0 to 9.
	var t := TestLiquidLost._pool_tick(LiquidTwinSolver.new())
	var events := []
	for k in range(10):
		events.append(_paint(0, 5, H.WATER, 3000 + k, LIQUID))
	t.apply_inputs(events)
	return dress(t, mode)


static func _test_entries_waiting_for_the_pool() -> Dictionary:
	## Spawn entries the particle pool refuses wait in the bridge and are
	## handed again at the next build, with one message (ruling R108),
	## and the entries the bridge keeps are formed from the first that
	## waits (LiqSpawn.expand_from) where the bridge as it was formed the
	## whole expansion. The pool near its bound (_full_pool), six ticks:
	## tick 0's apply hands ten entries to a pool with two slots free,
	## eight wait; the builds behind it hand the waiting ones again and
	## say "tick build: the particle pool is full, N spawn(s) wait for
	## room" while any do. The three runs stand alike at every tick: the
	## waiting rows, their first place, the count sure of a slot, the
	## messages and the requests handed again. Every build is made in
	## this scene (WAITING_ROW, pinned by replay, and the counts [6, 0,
	## 0]): a twin wakes on an apply that hands it spawns and builds its
	## readback anew. That the rows are handed again at a tick whose
	## build is not made is another scene's
	## (waiting_entries_are_handed_again_at_a_tick_of_no_build). Break:
	## form the waiting entries from another place than the count sure
	## of a slot.
	var said: Array = []
	var note_waiting := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			said.append([t.bridge.waiting.size(), t.bridge.waiting_first, int(t.bridge.get("_sure"))])
	var note_messages := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			said.append(t.messages.duplicate())
	var result := run_alike(_full_pool, [1, note_waiting, 1, note_messages, 4])
	var ok: bool = (_alike(result) and said.size() == 2 and said[0] == [8, 2, 2]
		and said[1] == PackedStringArray(["tick build: the particle pool is full, 8 spawn(s) wait for room"])
		and result["denied"] == WAITING_ROW and result["counts"] == [6, 0, 0])
	var msg := "expected the three runs of a pool near its bound alike over 6 ticks, [entries waiting, their first place, the count sure of a slot] behind tick 0 = [8, 2, 2], tick 1's messages the pool's line of 8, and every build made, the clauses denied %s ([6, 0, 0]); got %s, %s" % [
		str(WAITING_ROW), str(said), _said(result)]
	return H.result("rest_entries_waiting_for_the_pool", ok, msg)


## entries_waiting_for_the_pool's row, pinned by replay.
const WAITING_ROW: Array[int] = [1, 25, 25, 25, 25, 25]


## The two scenes of a build's first acts at a tick of no build: the
## pool's cell (3, 6) and the cell the paints are aimed at, (36, 2), four
## chunks away, in a room 40 cells wide.
const HAND_POOL := 6 * 40 + 3
const HAND_PAINTED := 2 * 40 + 36
## Their row, pinned by replay: the first build (1); the first apply's
## mask and the new sleeper's chunks (24); the chunks once more (16);
## then no build, at the tick of the paints (6) and at the tick behind
## them (7) as at every other.
const HAND_ROW: Array[int] = [1, 24, 16, 0, 0, 0, 0, 0, 0, 0]


static func _hand_room(mode: int, near_bound: bool) -> CellTick:
	## A pool at rest far from where spawns are asked: a ring world of 40
	## by 8 (five chunks in a row) under a stub solver that hands one
	## readback at every tick, water ONE in (3, 6); ten liquid paints of
	## water into (36, 2) queued for tick 6, 3000 quanta and k more (one
	## spawn entry each). A liquid paint writes nothing in the world and
	## marks nothing. With `near_bound` the readback says the pool is two
	## slots under its capacity and that the last apply took two entries;
	## else that it holds one particle and took none. A stub takes no
	## spawn and hands its held readback behind an apply that handed it
	## some: what no solver of production does (the twin and the device's
	## solver wake on an apply that hands spawns and build the readback
	## anew), so that the build's first acts are seen at a tick whose
	## build is not made.
	var p := L.props()
	var w := L.ring_world(40, 8, p)
	var t := CellTick.new(w, p, Vessel.new())
	var r := _blank(w)
	_lay(w, p, r, HAND_POOL, H.WATER, KIND_LIQUID, ONE)
	if near_bound:
		r.live = LiquidState.capacity_of(w.width, w.height) - 2
		r.spawns_taken = 2
	var stub := StubLiquidSolver.new()
	stub.laid = [r]
	t.solver = stub
	var events := []
	for k in range(10):
		events.append(_paint(6, HAND_PAINTED, H.WATER, 3000 + k, LIQUID))
	t.apply_inputs(events)
	return dress(t, mode)


static func _hand_seen(seen: Array) -> Callable:
	## A hand that notes, of the fast run, [the tick's messages, the spawn
	## requests, the entries waiting, their first place, the count sure of
	## a slot, the clauses denied, whether the build was not made, water
	## handed in the tick's ledger].
	return func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			seen.append([t.messages.duplicate(), t.world.spawn_requests.size(), t.bridge.waiting.size(), t.bridge.waiting_first,
				int(t.bridge.get("_sure")), int(t.bridge.denied), t.bridge.rested, int(t.bridge.ledger.handed.get(H.WATER, 0))])


static func _test_waiting_entries_are_handed_again_at_a_tick_of_no_build() -> Dictionary:
	## What a build does before it reads the merge is done whether or not
	## the build is made (LiquidBridge.build: the handed books' clear and
	## _hand_refused_again stand before the identity is asked; the tests
	## review's Important 1 of plan Task 22b): the spawn entries the pool
	## refused are handed again as requests of the tick, with their line.
	## The hand's room near its bound (_hand_room), ten ticks. Tick 6:
	## no build (the paints are inputs, behind it); its apply hands ten
	## entries where two are sure of a slot and keeps eight. Tick 7: the
	## readback is the held one, nothing was stirred (a spawn is no edit)
	## and no chunk woke, so the build is not made, the figure 0; and the
	## eight are handed again: "tick build: the particle pool is full, 8
	## spawn(s) wait for room", eight requests, booked as handed (their
	## 24_044 quanta: 3002 to 3009), and behind that tick's apply six
	## wait. The row is HAND_ROW and the counts [3, 7, 0]; the three
	## runs stand alike at every tick. Break: hand the waiting entries
	## again only where the build is made (at tick 7 the eight are in no
	## request and no book, with no line).
	var seen: Array = []
	var note := _hand_seen(seen)
	var result := run_alike(func(mode: int) -> CellTick: return _hand_room(mode, true), [7, note, 1, note, 2])
	var kept: Array = [PackedStringArray(), 10, 8, 2, 2, 0, true, 30_045]
	var again: Array = [PackedStringArray(["tick build: the particle pool is full, 8 spawn(s) wait for room"]), 8, 6, 2, 2, 0, true, 24_044]
	var ok: bool = _alike(result) and result["denied"] == HAND_ROW and result["counts"] == [3, 7, 0] and seen == [kept, again]
	var msg := "expected the three runs alike over 10 ticks, the clauses denied %s ([3, 7, 0]), and of the fast run [messages, requests, waiting, their first place, sure, denied, not built, water handed] = %s behind tick 6 and %s behind tick 7; got %s, %s" % [
		str(HAND_ROW), str(kept), str(again), str(seen), _said(result)]
	return H.result("rest_waiting_entries_are_handed_again_at_a_tick_of_no_build", ok, msg)


static func _test_lost_spawns_are_said_at_a_tick_of_no_build() -> Dictionary:
	## The other of a build's first acts: the line that names the spawn
	## entries an apply that ran not at all lost (rulings R140 and R154
	## (6)) is said at a tick whose build is not made. The hand's room far
	## from its bound (_hand_room), ten ticks. Tick 6: no build; its apply
	## hands ten entries, all sure of a slot, and keeps none. The stub
	## took none and its readback says so. Tick 7: the build is not made,
	## the figure 0, and its messages hold "tick build: the solver's last
	## apply took 0 spawn(s) where 10 were sure of a slot: it did not run;
	## 10 spawn(s) it was handed are in no book and lost, and none waited
	## to be handed again". The row is HAND_ROW and the counts [3, 7, 0];
	## the three runs stand alike at every tick. Break: leave the line to
	## a build that is made (tick 7 says nothing of the ten).
	var seen: Array = []
	var note := _hand_seen(seen)
	var result := run_alike(func(mode: int) -> CellTick: return _hand_room(mode, false), [7, note, 1, note, 2])
	var lost_line := PackedStringArray(["tick build: the solver's last apply took 0 spawn(s) where 10 were sure of a slot: it did not run; 10 spawn(s) it was handed are in no book and lost, and none waited to be handed again"])
	var handed: Array = [PackedStringArray(), 10, 0, 0, 10, 0, true, 30_045]
	var lost: Array = [lost_line, 0, 0, 0, 0, 0, true, 0]
	var ok: bool = _alike(result) and result["denied"] == HAND_ROW and result["counts"] == [3, 7, 0] and seen == [handed, lost]
	var msg := "expected the three runs alike over 10 ticks, the clauses denied %s ([3, 7, 0]), and of the fast run [messages, requests, waiting, their first place, sure, denied, not built, water handed] = %s behind tick 6 and %s behind tick 7; got %s, %s" % [
		str(HAND_ROW), str(handed), str(lost), str(seen), _said(result)]
	return H.result("rest_lost_spawns_are_said_at_a_tick_of_no_build", ok, msg)


static func _painted(mode: int) -> CellTick:
	## The calm pool with one paint event: steam ONE / 8 as gas into the
	## well (8, 10) at tick 6, when the pool rests.
	var t := TestLiquidScenarios.calm_pool(16)
	t.apply_inputs([_paint(6, t.world.idx(8, 10), H.STEAM, ONE / 8, GAS)])
	return dress(t, mode)


static func _test_gas_painted_into_a_resting_cell() -> Dictionary:
	## An input lands behind the build (ruling R71), so a build that is
	## not made at the tick of a paint is still the identity; what the
	## paint starts is the next tick's. The calm pool, resting from tick
	## RESTING_FROM, with steam painted as gas into the well at tick 6
	## (_painted), 22 ticks: tick 6's build is not made (the figure is 0:
	## the paint comes behind it), the gas pass traps the steam in that
	## tick, the apply hands the bubble to the solver, and from tick 7 a
	## build is made at every tick while the bubble rises, surfaces and is
	## credited, and then while the credited steam spreads in the air over
	## the pool: there the solver sleeps again and hands the readback it
	## holds, and the figure is 16 and nothing else, the pool's chunks
	## awake by the gas pass's marks (those builds leave the world as they
	## find it). Then the pool rests again: from tick PAINTED_FROM on no
	## build is made. The three runs stand alike at every tick. Break:
	## rest at tick 7 on the readback of the pool before the bubble.
	var result := run_alike(_painted, [22])
	var denied: Array[int] = result["denied"]
	var ok: bool = (_alike(result) and denied.slice(RESTING_FROM, 7).count(0) == 7 - RESTING_FROM and (denied[7] & OBJECT) != 0
		and denied[PAINTED_FROM - 1] == AWAKE and _ends_at_rest(result, PAINTED_FROM))
	var msg := "expected the three runs of gas painted into a resting cell alike over 22 ticks, no build at ticks %d to 6, one at tick 7 on a readback built anew, the last build before the rest denied by clause 5 alone (16) and none from tick %d on; got %s" % [
		RESTING_FROM, PAINTED_FROM, _said(result)]
	return H.result("rest_gas_painted_into_a_resting_cell", ok, msg)


## gas_painted_into_a_resting_cell's first tick with no build behind the
## bubble, pinned by replay.
const PAINTED_FROM := 17


static func _test_painted_air_is_answered_in_the_tick_of_no_build() -> Dictionary:
	## What rests() asks beside the build's word (LiquidBridge.rests): a
	## tick whose build was not made may still write a liquid cell, by an
	## input and the passes behind it, and its apply must then form the
	## cell's SET_ENERGY. The calm pool at rest with air ONE painted as
	## gas into the well (8, 10) at tick 6. Tick 6's build is not made
	## (the paint lands behind it). The paint brings the air's ambient
	## energy, 1378, to the well's 4_800_512; the gas pass traps the air
	## as a bubble in the same tick and gives it the share of its fine
	## thermal mass, 309_165 of the cell's 2^30 + 309_165:
	## floor(4_801_890 * 309_165 / 1_074_050_989) = floor(1382.22) = 1382.
	## So the well, all liquid again, holds 4_801_890 - 1382 = 4_800_508,
	## four quanta under what the merge read back, and tick 6's apply
	## sends the one edit SET_ENERGY(well, 4_800_508), in the three runs
	## alike: the paint woke the well's chunk, so the liquid does not
	## rest in that tick though its build was not made. Break: take the
	## build's word alone for the liquid's rest (the apply forms no edit
	## and the solver's water keeps four quanta the world gave the
	## bubble).
	var sent: Array = []
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			sent.append(_edit_rows(t.bridge.sent))
			sent.append(t.world.energy[t.world.idx(8, 10)])
	var make := func(mode: int) -> CellTick:
		var t := TestLiquidScenarios.calm_pool(16)
		t.apply_inputs([_paint(6, t.world.idx(8, 10), H.AIR, ONE, GAS)])
		return dress(t, mode)
	var result := run_alike(make, [7, note, 2])
	var denied: Array[int] = result["denied"]
	var well := 10 * 16 + 8
	var edit: Array[int] = [well, LiquidEdits.SET_ENERGY, 4_800_508, 0, 0, 0]
	var ok: bool = _alike(result) and denied[6] == 0 and sent == [edit, 4_800_508] and (denied[7] & STIRRED) != 0
	var msg := "expected the three runs alike, no build at tick 6, that tick's apply sending the one edit %s with the well at 4800508, and tick 7's build made behind it (its figure holds 8); got %s, %s" % [
		str(edit), str(sent), _said(result)]
	return H.result("rest_painted_air_is_answered_in_the_tick_of_no_build", ok, msg)


static func _burned(mode: int) -> CellTick:
	## The calm pool with the burner switched on at tick 5 and off at tick
	## 9.
	var t := TestLiquidScenarios.calm_pool(16)
	t.apply_inputs([{"tick": 5, "type": "burner", "on": true}, {"tick": 9, "type": "burner", "on": false}])
	return dress(t, mode)


static func _test_burner_under_a_resting_pool() -> Dictionary:
	## Heat is the cell world's: a burner under a pool at rest moves no
	## particle, and the pool's energies follow the cells' through the
	## apply's SET_ENERGY (design 6.4, 7.3). The calm pool with the burner
	## on from tick 5 to tick 8 (_burned), 16 ticks; BURNED holds the row.
	## Tick 5's build is not made (the switch is an input, behind the
	## build). Tick 6's is, by clause 5 alone (16): the heat pass marked
	## the burner's cells, which lie in or beside the pool's chunks, and
	## the readback is still the held one, no liquid cell's share having
	## moved yet; that build leaves the world as it finds it. From there
	## the heat reaches the water by conduction, the apply sends every
	## cell whose share it changed a SET_ENERGY, and the build behind such
	## an apply is made (25: the readback built anew, the apply stirred,
	## the chunks awake), tick after tick while the vessel's heat moves,
	## which it still does when the scene ends. The three runs stand alike
	## at every tick, with the apply's SET_ENERGY walk made over the cells
	## that hold liquid where the bridge as it was walked the world.
	## Break: rest while the passes change a liquid cell's energy (the
	## solver's particles keep the old energy).
	var result := run_alike(_burned, [16])
	var denied: Array[int] = result["denied"]
	var ticks: Array[CellTick] = result["ticks"]
	var sent := ticks[FAST].bridge.sent.size()
	var ok: bool = _alike(result) and denied == BURNED and sent > 0
	var msg := "expected the three runs of a burner under the calm pool alike over 16 ticks, the clauses denied %s, edits still sent at the last tick; got %s, %d edit(s)" % [
		str(BURNED), _said(result), sent]
	return H.result("rest_burner_under_a_resting_pool", ok, msg)


## burner_under_a_resting_pool's row, pinned by replay.
const BURNED: Array[int] = [1, 25, 0, 0, 0, 0, 16, 25, 25, 25, 25, 25, 25, 25, 25, 25]


static func _test_load_in_the_middle() -> Dictionary:
	## A loaded tick knows nothing of the build before its save: its
	## bridge is new, so its first build is made, and that is exact
	## whatever the saved run would have done, since a build that is not
	## made is the identity. The calm pool run six ticks (it rests from
	## tick RESTING_FROM), then each run saved at its hash point and
	## loaded (_load), then eight ticks more. The loaded fast run makes
	## its first build (1: no object; it knows no liquid yet, so no chunk
	## is asked), builds once more while its new sleeper has every chunk
	## awake (16), and rests again from the place LOADED_FROM of the ticks
	## behind the load; the three runs stand alike at every tick, the
	## bridge as it was building all along. And the run that was not
	## loaded goes on resting: the same scene run fourteen ticks straight
	## ends at the loaded runs' state hash. Break: take the first
	## readback a bridge is handed for the one its last build was made on
	## (the loaded bridge, which made none, rests on a world it never
	## built), or rest while the loaded tick's new sleeper has every
	## chunk awake. What a load into a bridge that had built must forget
	## is another scene's (load_into_a_bridge_that_built).
	var result := run_alike(_calm, [6, _load, 8])
	var denied: Array[int] = result["denied"]
	var straight := _calm(FAST)
	L.run_to_hash_point(straight, 14)
	var ticks: Array[CellTick] = result["ticks"]
	var behind := denied.slice(6)
	var first_rest := behind.find(0)
	var ok: bool = (_alike(result) and denied[6] == OBJECT and denied[7] == AWAKE and first_rest == LOADED_FROM
		and behind.slice(LOADED_FROM).count(0) == 8 - LOADED_FROM
		and ticks[FAST].state_hash() == straight.state_hash() and int(straight.bridge.builds_skipped) == 14 - RESTING_FROM)
	var msg := "expected the three runs alike through a load behind tick 5, the loaded run's first build made on no object (1) and its second by the chunks alone (16), no build from the place %d of its 8 ticks on, and its last hash the hash of the scene run 14 ticks straight (which made no build from tick %d on); got %s, hashes %d and %d, the straight run's builds not made %d" % [
		LOADED_FROM, RESTING_FROM, _said(result), ticks[FAST].state_hash(), straight.state_hash(), int(straight.bridge.builds_skipped)]
	return H.result("rest_load_in_the_middle", ok, msg)


## load_in_the_middle: the place, among the ticks behind the load, of the
## first with no build, pinned by replay.
const LOADED_FROM := 2


static func _test_load_into_a_bridge_that_built() -> Dictionary:
	## A load forgets what the bridge knew of its last build, on a bridge
	## that has built as on a new one (LiquidBridge.load). The stub's room
	## at rest (_stub_room: water ONE in cell 51, the same readback at
	## every tick); behind tick 6 a hand, in each run, loads another world
	## into the run's own objects: the world as it stands with water ONE /
	## 2 written as a liquid-owned portion into the air cell (5, 3) = 29
	## at its ambient energy, a state the stub's readback does not
	## describe, by CellWorld.copy_from, and then the bridge its own save
	## (load). The stub is as it was and hands the object it handed
	## before. Tick 7's figure is 1 and nothing else, no object: the build
	## is made, finds the liquid by walking every cell and drops the
	## portion of cell 29, which the merge does not name, in the three
	## runs alike. Break: keep the last build's object through a load (the
	## build is not made, and cell 29 keeps a liquid no particle stands
	## for), or keep the cells left liquid (the build is made over the
	## cells it knew and passes cell 29 by).
	var seen: Array = []
	var load_other := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		var other := CellWorld.new(t.world.width, t.world.height)
		other.copy_from(t.world)
		other.add_with_energy(29, H.WATER, ONE / 2, LIQUID, other.ambient_energy_of(ONE / 2, H.WATER, t.props))
		t.world.copy_from(other)
		t.bridge.load(t.bridge.save(), t.solver)
		if mode == FAST:
			seen.append(L.liquid_portions(t.world, 29))
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			seen.append(L.liquid_portions(t.world, 29))
			seen.append(L.liquid_portions(t.world, 51))
	var result := run_alike(func(mode: int) -> CellTick: return _stub_room(mode, false, 51, ONE), [7, load_other, 1, note, 2])
	var denied: Array[int] = result["denied"]
	var loaded: Array[int] = [H.WATER, ONE / 2]
	var none: Array[int] = []
	var kept: Array[int] = [H.WATER, ONE]
	var ok: bool = _alike(result) and denied[6] == 0 and denied[7] == OBJECT and seen == [loaded, none, kept]
	var msg := "expected the three runs alike through a load into the bridge that built, no build at tick 6, the build of tick 7 made on no object (1), and cell 29's liquid portions %s behind the load and %s behind tick 7, cell 51's %s; got %s, %s" % [
		str(loaded), str(none), str(kept), str(seen), _said(result)]
	return H.result("rest_load_into_a_bridge_that_built", ok, msg)


static func _test_tick_that_does_not_run_stands_still() -> Dictionary:
	## A tick whose solver hands no readback does not run (ruling R140):
	## the bridge takes none, so no build is asked and nothing of what the
	## bridge knows of its last build moves. The calm pool run six ticks,
	## then, in each of the three runs: a call of run_tick over a solver
	## that is lost and one over a solver whose table was refused
	## (_refused_tick: a stub in the twin's place for the call), three
	## ticks, another call over a lost solver, a load, and four ticks.
	## Behind each refused call the three runs stand alike and still: the
	## one message "tick 6 did not run: " and why (and "tick 9" behind the
	## three ticks), the same in each run, and no build counted. The ticks
	## between go on resting as if no call had been refused (their figure
	## is 0), and the load behind the last refusal builds and comes to
	## rest as a load does. Break: count a readback as taken, or forget
	## the last build's object, in a tick that did not run (the next tick
	## builds where the straight run rests).
	var said: Array = []
	var lost := func(state: Dictionary, mode: int) -> void:
		var lines := _refused_tick(state, LOST_LINE)
		if mode == FAST:
			said.append(lines)
	var refused := func(state: Dictionary, mode: int) -> void:
		var lines := _refused_tick(state, REFUSED_LINE)
		if mode == FAST:
			said.append(lines)
	var result := run_alike(_calm, [6, lost, refused, 3, lost, _load, 4])
	var denied: Array[int] = result["denied"]
	var expected := [PackedStringArray(["tick 6 did not run: " + LOST_LINE]), PackedStringArray(["tick 6 did not run: " + REFUSED_LINE]),
		PackedStringArray(["tick 9 did not run: " + LOST_LINE])]
	var ok: bool = (_alike(result) and said == expected and denied.slice(RESTING_FROM, 9).count(0) == 9 - RESTING_FROM and (denied[9] & OBJECT) != 0
		and denied.size() == 13)
	var msg := "expected the three runs alike through three ticks that did not run and a load, the refused calls' messages %s, no build from tick %d to tick 8, and a build on no object behind the load; got messages %s, %s" % [
		str(expected), RESTING_FROM, str(said), _said(result)]
	return H.result("rest_tick_that_does_not_run_stands_still", ok, msg)


static func _away(state: Dictionary, ticks: int, event: Dictionary) -> void:
	## A hand of a script: `ticks` ticks of the run's CellTick with no
	## solver attached (CellTick.solver set to null and put back), the
	## event applied in the first of them. The substeps the last tick
	## that ran owes are run first, on the solver. A tick with no solver
	## runs the inputs and the passes and steps the sleeper, and makes
	## neither a build nor an apply.
	var t: CellTick = state["tick"]
	if state["owes"]:
		t.run_substeps()
		state["owes"] = false
	var own := t.solver
	t.solver = null
	event["tick"] = t.tick_index
	t.apply_inputs([event])
	for _n in range(ticks):
		t.run_tick()
	t.solver = own


static func _aged_like(sleep: ChunkSleep, w: CellWorld) -> ChunkSleep:
	## Another sleeper of the world's size that has begun as many ticks as
	## the given one (two at the least), with no chunk marked, active or
	## heat-active: a sleeper that says nothing was written.
	var aged := ChunkSleep.new(w.width, w.height)
	var count: Variant = sleep.get("ticks")
	for _n in range(maxi(2, 0 if count == null else int(count))):
		aged.begin_tick()
	aged.heat_active.fill(0)
	return aged


static func _test_ticks_without_a_solver_force_a_build() -> Dictionary:
	## Clause 6 of the condition (plan Task 22b, fix round 1; ruling
	## R164): the sleeper's flags hold the marks of one tick and of the
	## tick before, so a build may lean on them only when the sleeper has
	## begun one tick since the bridge's last build. The film at rest in
	## its pocket (_film_room, the twin); behind tick 6 the solver is
	## taken off the tick for three ticks (_away) and two quanta of steam
	## are painted as gas into the film's cell in the first of them, then
	## the solver is put back. The paint marked the cell, and the two
	## ticks behind it aged the mark out of both flags: at the re-attach
	## no chunk is active or marked, the twin (which ran no substep) hands
	## the readback it holds and nothing was said or stirred, yet the
	## cell's slots are [air, water, steam]. Tick 10's figure is 32 and
	## nothing else: the sleeper began four ticks since the last build
	## where one is asked. The build is made and puts the water behind
	## the steam, in the three runs alike. Break: ask nothing of the
	## sleeper's count (the build is not made and the slots stay as the
	## paint left them).
	var seen: Array = []
	var away := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		_away(state, 3, _paint(0, t.world.idx(1, 6), H.STEAM, 2, GAS))
		if mode == FAST:
			seen.append([_slots_of(t, t.world.idx(1, 6)), t.sleep.active_count(), t.sleep.changed[0], t.tick_index])
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			seen.append(_slots_of(t, t.world.idx(1, 6)))
	var result := run_alike(_film_room, [7, away, 1, note, 2])
	var denied: Array[int] = result["denied"]
	var painted: Array[int] = [H.AIR, GAS, ONE, H.WATER, LIQUID, ONE / 4, H.STEAM, GAS, 2]
	var built: Array[int] = [H.AIR, GAS, ONE, H.STEAM, GAS, 2, H.WATER, LIQUID, ONE / 4]
	var ok: bool = _alike(result) and denied[6] == 0 and denied[7] == GAP and seen == [[painted, 0, 0, 10], built]
	var msg := "expected the three runs alike through three ticks with no solver attached, [the film's slots, chunks active, the chunk marked, the tick's index] = %s at the re-attach, the build behind it denied by clause 6 alone (32), and the film's slots %s behind it; got %s, %s" % [
		str([painted, 0, 0, 10]), str(built), str(seen), _said(result)]
	return H.result("rest_ticks_without_a_solver_force_a_build", ok, msg)


static func _test_mask_is_formed_whole_behind_ticks_without_a_solver() -> Dictionary:
	## The apply's walk of the obstacle mask over the chunks written leans
	## on the sleeper's flags as the build does, so behind ticks the
	## bridge did not build in the mask is formed over every cell
	## (LiquidBridge._form_mask; plan Task 22b, fix round 1). The pit's
	## room without its far paint (_pit_room): sediment over an open pit,
	## at rest. Behind tick 6 the solver is taken off the tick for three
	## ticks (_away) and sand ONE is painted as powder into the pit in
	## the first of them: the powder pass settles it there, and the two
	## ticks behind age every flag out. At the re-attach the pit holds
	## settled sand, the mask does not know it, and no chunk is active or
	## marked: [0, 1, 0, 0]. Tick 10 is built by clause 6 alone (32); its
	## rest walk reads the mask of the last apply, as it does by design,
	## and rests nothing; its apply forms the mask whole, finds the pit
	## and uploads it. Tick 11 is built behind that upload (8 and nothing
	## else) and rests the sediment over what is now an obstacle: the
	## remove and the SET_ENERGY of mask_changed_under_sediment_is_
	## answered (4_200_447, derived there), in the three runs alike.
	## Break: form the mask over the chunks the flags name at the tick
	## behind a gap (the pit never enters the mask and the sediment stays
	## the solver's over a floor).
	var seen: Array = []
	var away := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		_away(state, 3, _paint(0, PIT, H.SAND, ONE, POWDER))
		if mode == FAST:
			seen.append([t.bridge.obstacle_mask[PIT], t.world.settled[PIT], t.sleep.active_count(),
				t.sleep.changed[0] + t.sleep.changed[1] + t.sleep.changed[2]])
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			seen.append([t.bridge.obstacle_mask[PIT], t.world.powder_amount(PIT_OVER), _edit_rows(t.bridge.sent)])
	var result := run_alike(func(mode: int) -> CellTick: return _pit_room(mode, false), [7, away, 1, note, 1, note])
	var denied: Array[int] = result["denied"]
	var no_edit: Array[int] = []
	var rested: Array[int] = [PIT_OVER, LiquidEdits.REMOVE, H.SAND, KIND_SEDIMENT, ONE / 8, ONE / 8, PIT_OVER, LiquidEdits.SET_ENERGY, 4_200_447, 0, 0, 0]
	var ok: bool = (_alike(result) and denied[6] == 0 and denied[7] == GAP and denied[8] == STIRRED
		and seen == [[0, 1, 0, 0], [1, 0, no_edit], [1, ONE / 8, rested]])
	var msg := "expected the three runs alike through three ticks with no solver attached, [the pit's mask entry, its settled flag, chunks active, chunks marked] = [0, 1, 0, 0] at the re-attach, the build behind it denied by clause 6 alone (32) and ending with [the pit's mask entry, powder in the liquid's cell, edits sent] = [1, 0, []], the next by clause 4 alone (8) and ending with [1, %d, %s]; got %s, %s" % [
		ONE / 8, str(rested), str(seen), _said(result)]
	return H.result("rest_mask_is_formed_whole_behind_ticks_without_a_solver", ok, msg)


static func _test_another_sleeper_forces_a_build() -> Dictionary:
	## Clause 6's other term: the flags a build leans on are those of the
	## sleeper its last build was handed; another sleeper's say nothing
	## of what was marked on that one. The film at rest in its pocket;
	## behind tick 6 a hand writes two quanta of steam as gas behind the
	## film's water and marks the cell, as a pass does, and then gives
	## the tick another sleeper that has begun as many ticks and holds no
	## flag (_aged_like): the mark is on a sleeper nobody reads. Tick 7's
	## figure is 32 and nothing else; the build is made and puts the
	## water behind the steam, in the three runs alike. No source
	## replaces a tick's sleeper (CellTick makes it once): the state is a
	## test's, and the clause holds the bridge's word for any caller.
	## Break: ask the sleeper's count alone (the build is not made and
	## the slots stay as the write left them).
	var seen: Array = []
	var swap := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		var cell := t.world.idx(1, 6)
		t.world.add_portion(cell, H.STEAM, 2, GAS)
		t.sleep.mark_cell(cell)
		t.sleep = _aged_like(t.sleep, t.world)
		if mode == FAST:
			seen.append([_slots_of(t, cell), t.sleep.active_count(), t.sleep.changed[0]])
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			seen.append(_slots_of(t, t.world.idx(1, 6)))
	var result := run_alike(_film_room, [7, swap, 1, note, 2])
	var denied: Array[int] = result["denied"]
	var written: Array[int] = [H.AIR, GAS, ONE, H.WATER, LIQUID, ONE / 4, H.STEAM, GAS, 2]
	var built: Array[int] = [H.AIR, GAS, ONE, H.STEAM, GAS, 2, H.WATER, LIQUID, ONE / 4]
	var ok: bool = _alike(result) and denied[6] == 0 and denied[7] == GAP and seen == [[written, 0, 0], built]
	var msg := "expected the three runs alike, [the film's slots, chunks active, the chunk marked] = %s on the sleeper the tick is given behind tick 6, the build of tick 7 denied by clause 6 alone (32), and the film's slots %s behind it; got %s, %s" % [
		str([written, 0, 0]), str(built), str(seen), _said(result)]
	return H.result("rest_another_sleeper_forces_a_build", ok, msg)


static func _test_rests_is_asked_of_the_builds_sleeper_in_its_tick() -> Dictionary:
	## LiquidBridge.rests, the word the handoff pass and the apply ask,
	## holds for the sleeper the tick's build was handed, until that
	## sleeper begins a second tick behind the build; of another sleeper,
	## or later, the flags do not cover what was written since the build
	## and the answer is no. The stub's room at rest (_stub_room: water
	## ONE in cell 51), eight ticks; then, at the hash point of a tick
	## whose build was not made: rests(the tick's sleeper) is true;
	## rests(another sleeper that has begun as many ticks and holds no
	## flag) is false; and once the tick's sleeper has begun a tick the
	## bridge did not build in, rests(it) is false, with no flag set on
	## it. The apply's walk of the mask over the chunks written asks the
	## same (_form_mask): a second room of the same kind at the same
	## point, a grain of sand ONE written settled into the floor cell (5,
	## 6) = 53 with no mark, so that no flag holds it, and one boundary
	## made by hand as the tick makes it (the readback taken, the build,
	## which is not made, the apply): handed another sleeper of the same
	## count and no flag, the apply forms the mask over every cell and
	## finds the grain, 1; handed the tick's own, in a third room, it
	## walks the chunks the flags name and passes the unmarked grain by,
	## 0. Break: ask the flags of whatever sleeper is handed (the second
	## answer is true and the mask's first entry 0), or of the build's
	## sleeper however many ticks it has begun since (the third answer
	## is true).
	var masks: Array[int] = []
	for other: bool in [true, false]:
		var m := _stub_room(FAST, false, 51, ONE)
		L.run_to_hash_point(m, 8)
		m.world.add_portion(53, H.SAND, ONE, POWDER)
		m.world.settled[53] = 1
		m.world.begin_tick()
		m.bridge.ledger.clear()
		m.bridge.take_readback(m.solver)
		var lines := PackedStringArray()
		m.bridge.build(m.sleep, lines)
		m.bridge.apply(m.solver, m.tick_index, CellTick.spigot_off(), _aged_like(m.sleep, m.world) if other else m.sleep)
		masks.append_array([m.bridge.obstacle_mask[53], int(m.bridge.denied)])
	var t := _stub_room(FAST, false, 51, ONE)
	L.run_to_hash_point(t, 8)
	var answers: Array[int] = [1 if t.bridge.rested else 0, 1 if t.bridge.rests(t.sleep) else 0,
		1 if t.bridge.rests(_aged_like(t.sleep, t.world)) else 0]
	t.sleep.begin_tick()
	answers.append_array([1 if t.bridge.rests(t.sleep) else 0, t.sleep.active_count(), t.sleep.changed[0]])
	var ok: bool = answers == [1, 1, 0, 0, 0, 0] and masks == [1, 0, 0, 0]
	var msg := "expected [the last build not made, rests of the tick's sleeper, rests of another sleeper of the same count and no flag, rests of the tick's sleeper once it began a tick with no build, its chunks active, its chunk marked] = [1, 1, 0, 0, 0, 0], and [the unmarked grain's mask entry, the clauses denied] behind an apply handed another sleeper and behind one handed the tick's own = [1, 0, 0, 0]; got %s and %s" % [
		str(answers), str(masks)]
	return H.result("rest_rests_is_asked_of_the_builds_sleeper_in_its_tick", ok, msg)


static func _halted(mode: int) -> CellTick:
	## The pool suite's pool far from its bound (100 of 256 slots in use)
	## on a twin whose first apply runs not at all, with ten liquid paints
	## of water into cell 5 queued for tick 0, 3000 quanta and k more.
	var halting := HaltingTwinSolver.new()
	var t := TestLiquidLost._pool_tick(halting, TestLiquidLost.LAID_FAR)
	halting.halt_next = true
	var events := []
	for k in range(10):
		events.append(_paint(0, 5, H.WATER, 3000 + k, LIQUID))
	t.apply_inputs(events)
	return dress(t, mode)


static func _test_halted_apply_and_a_load_behind_it() -> Dictionary:
	## Item G three ways (rulings R140, R154 (6) and R159): the line that
	## names the spawn entries an apply that ran not at all lost is said
	## by the run that goes on and by a run loaded behind that apply
	## alike. The pool far from its bound with ten liquid paints at tick
	## 0 and that tick's apply halted (_halted). Twice: run three ticks
	## straight, and run one tick, saved and loaded (_load), then two. In
	## both, and in each of the three runs alike, tick 1's messages hold
	## "tick build: the solver's last apply took 0 spawn(s) where 10 were
	## sure of a slot: it did not run; 10 spawn(s) it was handed are in no
	## book and lost, and none waited to be handed again", and tick 2's
	## hold nothing. Every build is made in this scene (the rows [1, 25,
	## 25] straight and [1, 1, 25] through the load, pinned by replay,
	## and the counts [3, 0, 0] of each): the halting twin wakes on the
	## apply it was handed, as a twin does. That the line is said at a
	## tick whose build is not made is another scene's
	## (lost_spawns_are_said_at_a_tick_of_no_build). Break: leave the
	## count of entries sure of a slot out of the save (the loaded run
	## says nothing at tick 1).
	var lost_line := PackedStringArray(["tick build: the solver's last apply took 0 spawn(s) where 10 were sure of a slot: it did not run; 10 spawn(s) it was handed are in no book and lost, and none waited to be handed again"])
	var said: Array = []
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			said.append(t.messages.duplicate())
	var bare_load := func(state: Dictionary, mode: int) -> void:
		state["bare"] = true
		_load(state, mode)
	var straight := run_alike(_halted, [2, note, 1, note])
	var loaded := run_alike(_halted, [1, bare_load, 1, note, 1, note])
	var straight_row: Array[int] = [1, 25, 25]
	var loaded_row: Array[int] = [1, 1, 25]
	var ok: bool = (_alike(straight) and _alike(loaded) and said == [lost_line, PackedStringArray(), lost_line, PackedStringArray()]
		and straight["denied"] == straight_row and loaded["denied"] == loaded_row and straight["counts"] == [3, 0, 0] and loaded["counts"] == [3, 0, 0])
	var msg := "expected the three runs alike behind a halted apply, straight and through a load, tick 1 saying %s and tick 2 nothing in both, every build made (the clauses denied %s and %s, [3, 0, 0] each); got %s; straight: %s; loaded: %s" % [
		str(lost_line), str(straight_row), str(loaded_row), str(said), _said(straight), _said(loaded)]
	return H.result("rest_halted_apply_and_a_load_behind_it", ok, msg)


static func _washed(mode: int) -> CellTick:
	## The scenario suite's scene of a stream washing a sand pile: the
	## 16x12 cauldron with sand ONE painted as powder at tick 0 into the
	## two floor cells (10, 9) and (11, 9), and the scenes' spigot in the
	## rim row's cell (9, 2), on from tick 0 and off from tick 10.
	var t := L.cauldron(16, 12)
	t.apply_inputs([_paint(0, TestLiquidScenarios.PILE_EDGE, H.SAND, ONE, POWDER), _paint(0, TestLiquidScenarios.PILE_BACK, H.SAND, ONE, POWDER),
		L.pour(0, TestLiquidScenarios.WASH_NOZZLE_X, true), L.pour(TestLiquidScenarios.WASH_OFF_TICK, TestLiquidScenarios.WASH_NOZZLE_X, false)])
	return dress(t, mode)


static func _test_stream_washes_sand_three_ways() -> Dictionary:
	## The handoff pass's two walks (design 7.5; plan Task 22b): the rest
	## walk over the cells that hold a liquid-owned portion and the
	## erosion walk over the settled cells, each found by a search of the
	## world's arrays, against the walks over every cell. Scenario 5's
	## scene (_washed: the stream erodes the edge of a sand pile, the
	## sediment travels and returns to powder), its first WASHED_RUN = 28
	## ticks, by which all of the sand is powder again (the scenario's
	## WASH_BACK_TICK is 24 under the flat settle law of amendment 3,
	## pinned by replay in its Task F6; 21 under the stage's first law,
	## when this test ran 24 ticks): the three runs stand alike at every hash
	## point, the removes and the sediment requests among what is
	## compared. Both walks act in the scene, in each run: the pile's edge
	## has lost sand to the stream (the erosion walk), and all of the
	## sand, 2 * ONE, is powder at the end (the rest walk). The scene's
	## hash at its 40 ticks is the scenario suite's pin, which the tick as
	## it is still meets (liquids_scenario_5_stream_washes_sand). Break:
	## make no rest walk at all (the sediment never returns to powder),
	## or leave a slot's energy out of a cell the build enters by itself
	## (the runs part at the first tick of the stream). A search that
	## starts a cell late is not this scene's to find (its sediment
	## stands in no two cells side by side): the crowd's and the
	## erosion room's are.
	var result := run_alike(_washed, [WASHED_RUN])
	var ticks: Array[CellTick] = result["ticks"]
	var figures: Array = []
	for t in ticks:
		figures.append([TestLiquidScenarios._owned(t.world, H.SAND, POWDER), 1 if t.world.powder_amount(TestLiquidScenarios.PILE_EDGE) < ONE else 0])
	var ok: bool = _alike(result) and figures == [[2 * ONE, 1], [2 * ONE, 1], [2 * ONE, 1]]
	var msg := "expected the three runs of the washed pile alike at each of %d hash points, and in each [the sand that is powder, the pile's edge eroded] = [%d, 1]; got %s, %s" % [
		WASHED_RUN, 2 * ONE, str(figures), _said(result)]
	return H.result("rest_stream_washes_sand_three_ways", ok, msg)


## stream_washes_sand_three_ways: the ticks run, past the scenario's
## WASH_BACK_TICK (24).
const WASHED_RUN := 28


static func _far_pool(mode: int, sand_x: int) -> CellTick:
	## A pool in the left end of a long room with sand let fall elsewhere:
	## a ring world of 40 by 16 (five chunks by two) whose floor cell (4,
	## 14) is a wall as well, so that the floor cells (1, 14) to (3, 14)
	## are a basin a cell deep, laid full of water at rest (_full); and
	## sand ONE / 4 painted as powder into the cell (sand_x, 2) at tick 6.
	var p := L.props()
	var w := L.ring_world(40, 16, p)
	_wall_up(w, p, [w.idx(4, 14)])
	var t := L.tick_over(w, p)
	for x in range(1, 4):
		_full(t.solver as LiquidTwinSolver, w, p, w.idx(x, 14))
	t.apply_inputs([_paint(6, w.idx(sand_x, 2), H.SAND, ONE / 4, POWDER)])
	return dress(t, mode)


static func _test_far_activity_leaves_the_pool_at_rest() -> Dictionary:
	## The liquid rests while the world moves elsewhere: clause 5 asks of
	## the chunks that hold liquid and of the chunks beside them, not of
	## the world. A pool in the first chunk column of a room five chunks
	## long, and sand painted at tick 6 into the fifth column (_far_pool
	## with x = 36: three chunks lie between), 16 ticks; FAR_ROW holds
	## the row, pinned by replay. The room is one body of air: the gas
	## pass spreads the air the paint displaced through all of it, every
	## chunk is marked for three ticks, and the pool's builds of ticks 7
	## to 10 are made, by clause 5 alone (16). From tick 11 on the sand
	## lies on the floor under its column and its end of the room stays
	## awake to the scene's end (its chunk is marked at every tick, the
	## heat it still exchanges, and four chunks are active in the
	## passes), and no build is made through it: FAR_ACTIVE of the ticks
	## at which no build is made end with a chunk active. The three runs
	## stand alike: the bridge as it was builds at every tick and leaves
	## what the fast one does not touch. Break: ask clause 5 of every
	## chunk (the build is made while the far chunks are awake, and the
	## row's last five figures are 16).
	var active: Array[int] = [0]
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST and t.sleep.active_count() > 0 and int(t.bridge.denied) == 0 and t.bridge.rested:
			active[0] += 1
	var script: Array = []
	for _n in range(16):
		script.append(1)
		script.append(note)
	var result := run_alike(func(mode: int) -> CellTick: return _far_pool(mode, 36), script)
	var ticks: Array[CellTick] = result["ticks"]
	var sand := ticks[FAST].world.powder_amount(14 * 40 + 36)
	var ok: bool = _alike(result) and result["denied"] == FAR_ROW and active[0] == FAR_ACTIVE and sand == ONE / 4
	var msg := "expected the three runs alike over 16 ticks with sand falling three chunks from the pool, the clauses denied %s, %d of the ticks with no build ending with a chunk active in the passes, and the sand at rest on the floor under its column (%d); got %s, %d tick(s) at rest with a chunk active, sand %d" % [
		str(FAR_ROW), FAR_ACTIVE, ONE / 4, _said(result), active[0], sand]
	return H.result("rest_far_activity_leaves_the_pool_at_rest", ok, msg)


## far_activity_leaves_the_pool_at_rest: the row and the ticks with no
## build that end with a chunk active (tick 6 and ticks 11 to 15),
## pinned by replay.
const FAR_ROW: Array[int] = [1, 25, 0, 0, 0, 0, 0, 16, 16, 16, 16, 0, 0, 0, 0, 0]
const FAR_ACTIVE := 6


static func _test_activity_beside_the_pool_builds() -> Dictionary:
	## The same room with the sand painted into the second chunk column,
	## (10, 2), beside the pool's (_far_pool with x = 10), 16 ticks:
	## where the far sand's end of the room stays awake by itself, this
	## sand settles in the chunk beside the pool's, that chunk is marked
	## at every tick to the scene's end and the pool's own is awake by
	## it, so the build is made at every tick from tick 7 on, by clause 5
	## alone (NEAR_ROW, pinned by replay: 16 where the far sand's row
	## returns to 0). The three runs stand alike at every tick. Break:
	## ask clause 5 of no chunk (the row's figures behind tick 6 are 0).
	var result := run_alike(func(mode: int) -> CellTick: return _far_pool(mode, 10), [16])
	var ticks: Array[CellTick] = result["ticks"]
	var sand := ticks[FAST].world.powder_amount(14 * 40 + 10)
	var ok: bool = _alike(result) and result["denied"] == NEAR_ROW and sand == ONE / 4
	var msg := "expected the three runs alike over 16 ticks with sand falling in the chunk column beside the pool's, the clauses denied %s (16 alone from tick 7 on), and the sand at rest on the floor under its column (%d); got %s, sand %d" % [
		str(NEAR_ROW), ONE / 4, _said(result), sand]
	return H.result("rest_activity_beside_the_pool_builds", ok, msg)


## activity_beside_the_pool_builds' row, pinned by replay.
const NEAR_ROW: Array[int] = [1, 25, 0, 0, 0, 0, 0, 16, 16, 16, 16, 16, 16, 16, 16, 16]


## exit_opened_across_a_chunk_border_builds: the closing cell (7, 6) and
## its one open neighbour (8, 6), in a room 16 cells wide.
const BORDER_CELL := 6 * 16 + 7
const BORDER_EXIT := 6 * 16 + 8


static func _border_room(mode: int) -> CellTick:
	## A cell at a chunk's border whose one way out lies across the
	## border: a ring world of 16 by 8 (two chunks side by side, the
	## border between x = 7 and x = 8) with the cells (6, 6) and (7, 5)
	## made walls as well, so that the floor cell (7, 6) opens to (8, 6)
	## alone; (7, 6) is emptied of its air; (8, 6) holds its air and iron
	## ONE / 8 under five bodies' owners, six portions, no free slot. The
	## solver is a stub that hands one readback at every tick, water ONE
	## in (7, 6): the merge closes that cell.
	var p := L.props()
	var w := L.ring_world(16, 8, p)
	_wall_up(w, p, [w.idx(6, 6), w.idx(7, 5)])
	for s in range(w.count[BORDER_CELL]):
		w.amount[BORDER_CELL * CellWorld.SLOTS + s] = 0
	w.compact(BORDER_CELL)
	w.set_ambient(BORDER_CELL, p)
	for k in range(5):
		w.add_portion(BORDER_EXIT, H.IRON, ONE / 8, CellWorld.OWNER_BODY_BASE + k)
	w.set_ambient(BORDER_EXIT, p)
	var t := CellTick.new(w, p, Vessel.new())
	var r := _blank(w)
	_lay(w, p, r, BORDER_CELL, H.WATER, KIND_LIQUID, ONE)
	var stub := StubLiquidSolver.new()
	stub.laid = [r]
	t.solver = stub
	return dress(t, mode)


static func _test_exit_opened_across_a_chunk_border_builds() -> Dictionary:
	## Why clause 5 asks of the chunks beside the liquid's: the
	## displacement reads a closing cell's neighbours, and one of them may
	## lie in the next chunk. The state it guards against is laid by hand,
	## for no pass leaves it: the gas pass takes the gas of a closed cell
	## as a bubble in the tick the cell was written, so gas does not stay
	## in a cell the merge closes while its chunk sleeps. The border room
	## (_border_room) at rest; behind tick 6 a hand, in each run, (1)
	## writes two quanta of steam into the closing cell in front of its
	## water, with no mark (the state: gas in a cell the merge closes,
	## which a build's displacement tried to move and could not, its one
	## exit having no slot for it; two quanta carry no fine thermal mass,
	## so the liquid's share stands), and (2) takes one body out of the
	## exit and marks that cell, as a pass that moved the body would: a
	## slot is free there, in the other chunk. Then [the liquid's chunk
	## marked, the exit's chunk marked, chunks active] is [0, 1, 0]. Tick
	## 7's figure is 16 and nothing else; the build is made and its
	## displacement moves the steam out through the exit, in the three
	## runs alike: the closing cell holds no gas and the exit holds the
	## two quanta. Break: ask clause 5 of the liquid's own chunks alone
	## (the build is not made and the steam stays under the liquid).
	var seen: Array = []
	var lay := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		var w := t.world
		w.amount[BORDER_CELL * CellWorld.SLOTS] = 0
		w.compact(BORDER_CELL)
		w.add_portion(BORDER_CELL, H.STEAM, 2, GAS)
		w.add_portion(BORDER_CELL, H.WATER, ONE, LIQUID)
		var s := w.find_portion(BORDER_EXIT, H.IRON, CellWorld.OWNER_BODY_BASE + 4)
		w.amount[BORDER_EXIT * CellWorld.SLOTS + s] = 0
		w.compact(BORDER_EXIT)
		t.sleep.mark_cell(BORDER_EXIT)
		if mode == FAST:
			seen.append([_slots_of(t, BORDER_CELL), t.sleep.changed[0], t.sleep.changed[1], t.sleep.active_count()])
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			seen.append([t.world.gas_quantity(BORDER_CELL), H.gas_of(t.world, 8, 6, H.STEAM), L.liquid_portions(t.world, BORDER_CELL)])
	var result := run_alike(_border_room, [7, lay, 1, note, 2])
	var denied: Array[int] = result["denied"]
	var slots: Array[int] = [H.STEAM, GAS, 2, H.WATER, LIQUID, ONE]
	var water: Array[int] = [H.WATER, ONE]
	var laid: Array = [slots, 0, 1, 0]
	var moved: Array = [0, 2, water]
	var ok: bool = _alike(result) and denied[6] == 0 and denied[7] == AWAKE and seen == [laid, moved]
	var msg := "expected the three runs alike, no build at tick 6, then, with [the closing cell's slots, its chunk marked, the exit's chunk marked, chunks active] laid as %s, the build of tick 7 denied by clause 5 alone (16) and behind it [the closing cell's gas, the exit's steam, the closing cell's liquid] = %s; got %s, %s" % [
		str(laid), str(moved), str(seen), _said(result)]
	return H.result("rest_exit_opened_across_a_chunk_border_builds", ok, msg)


## mask_changed_under_sediment_is_answered: the liquid's cell (3, 7), the
## pit under it (3, 8) and the sealed cell two chunks down (3, 20), in a
## room 8 cells wide.
const PIT_OVER := 7 * 8 + 3
const PIT := 8 * 8 + 3
const PIT_FAR := 20 * 8 + 3


static func _pit_room(mode: int, far_paint: bool = true) -> CellTick:
	## Sediment over a pit: a ring world of 8 by 24 (three chunks, one
	## over the other; the liquid's cell is in the first chunk's bottom
	## row) with walls laid so that (3, 8), the cell under the liquid's,
	## is a pit closed on its other three sides and from the cells below
	## them, and (3, 20) is sealed on all four sides and from below; the
	## three cells are emptied of their air. The solver is a stub that
	## hands one readback at every tick: sand ONE / 8 as sediment and
	## water seven eighths in (3, 7), which the merge closes, at rest.
	## One input is queued, with `far_paint`: sand ONE / 4 painted as
	## powder into the sealed cell at tick 7.
	var p := L.props()
	var w := L.ring_world(8, 24, p)
	_wall_up(w, p, [w.idx(2, 8), w.idx(4, 8), w.idx(2, 9), w.idx(3, 9), w.idx(4, 9), w.idx(3, 19), w.idx(2, 20), w.idx(4, 20), w.idx(2, 21),
		w.idx(3, 21), w.idx(4, 21)])
	var emptied: Array[int] = [PIT_OVER, PIT, PIT_FAR]
	for cell in emptied:
		for s in range(w.count[cell]):
			w.amount[cell * CellWorld.SLOTS + s] = 0
		w.compact(cell)
		w.set_ambient(cell, p)
	var t := CellTick.new(w, p, Vessel.new())
	var r := _blank(w)
	_lay(w, p, r, PIT_OVER, H.SAND, KIND_SEDIMENT, ONE / 8)
	_lay(w, p, r, PIT_OVER, H.WATER, KIND_LIQUID, 7 * (ONE / 8))
	var stub := StubLiquidSolver.new()
	stub.laid = [r]
	t.solver = stub
	if far_paint:
		t.apply_inputs([_paint(7, PIT_FAR, H.SAND, ONE / 4, POWDER)])
	return dress(t, mode)


static func _test_mask_changed_under_sediment_is_answered() -> Dictionary:
	## Why clause 4 holds an uploaded mask beside a sent edit: the handoff
	## pass's rest walk reads the obstacle mask, and is not made while
	## the liquid rests. The state it guards against is laid by hand, for
	## no pass leaves it: a grain is settled by the powder pass in the
	## tick behind its arrival, and the arrival's mark wakes the chunks
	## beside it, the liquid's among them, so a mask entry under a liquid
	## cell does not change while the liquid's chunk sleeps. The pit's
	## room (_pit_room) at rest: the liquid's sediment does not rest, the
	## pit under it being open. Behind tick 6 a hand, in each run, lays
	## sand ONE in the pit, at ambient, unsettled and with no mark. Tick
	## 7: no build is made; the tick's input, far below, wakes the pit's
	## chunk and not the liquid's ([0, 1, 1] are the three chunks'
	## active flags); the powder pass settles the pit's grain, which
	## marks nothing, and the apply finds the mask changed there and
	## uploads it. Tick 8's figure is 8 and nothing else: the build is
	## made, so the liquid does not rest in that tick, the rest walk is
	## made and rests the sediment over what is now an obstacle: the sand
	## of (3, 7) is powder and its remove is sent, with the SET_ENERGY
	## that follows the liquid's smaller share, in the three runs alike.
	## That share by hand: the cell holds the water's 4_800_512 * 7 / 8 =
	## 4_200_448 and the sand's 300_031 (an eighth of a full cell's
	## 2_400_251, by the fine masses 67_108_800 of 536_870_400), 4_500_479
	## together; the water's fine mass is seven eighths of 2^30,
	## 939_524_096, of the cell's 1_006_632_896, so the share is
	## floor(4_500_479 * 939_524_096 / 1_006_632_896) = 4_200_447. Break:
	## let an uploaded mask stir nothing (tick 8 rests and the sediment
	## stays the solver's over a floor).
	var seen: Array = []
	var lay := func(state: Dictionary, _mode: int) -> void:
		var t: CellTick = state["tick"]
		t.world.add_portion(PIT, H.SAND, ONE, POWDER)
		t.world.set_ambient(PIT, t.props)
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			seen.append([t.bridge.obstacle_mask[PIT], t.world.settled[PIT], t.sleep.active[0], t.sleep.active[1], t.sleep.active[2],
				t.sleep.changed[0] + t.sleep.changed[1] + t.sleep.changed[2], t.world.powder_amount(PIT_OVER), _edit_rows(t.bridge.sent)])
	var result := run_alike(_pit_room, [7, lay, 1, note, 1, note])
	var denied: Array[int] = result["denied"]
	var no_edit: Array[int] = []
	var remove: Array[int] = [PIT_OVER, LiquidEdits.REMOVE, H.SAND, KIND_SEDIMENT, ONE / 8, ONE / 8, PIT_OVER, LiquidEdits.SET_ENERGY, 4_200_447, 0, 0, 0]
	var ok: bool = (_alike(result) and denied[6] == 0 and denied[7] == 0 and denied[8] == STIRRED
		and seen == [[1, 1, 0, 1, 1, 0, 0, no_edit], [1, 1, 0, 0, 0, 1, ONE / 8, remove]])
	var msg := "expected the three runs alike, no build at ticks 6 and 7, tick 7 ending with [the pit's mask entry, its settled flag, the three chunks' active flags, chunks marked, powder in the liquid's cell, edits sent] = [1, 1, 0, 1, 1, 0, 0, []], tick 8 built by clause 4 alone (8) and ending with [1, 1, 0, 0, 0, 1, %d, %s]; got %s, %s" % [
		ONE / 8, str(remove), str(seen), _said(result)]
	return H.result("rest_mask_changed_under_sediment_is_answered", ok, msg)


## mask_follows_an_erosion_in_a_chunk_asleep: the two cells of settled
## sand, (3, 6) and (4, 6), and the water's on either side of them, (2,
## 6) and (5, 6), in a room 8 cells wide; the sand's amount a cell, a
## hundred quanta over the mask's bound of half a cell.
const ERODED: Array[int] = [6 * 8 + 3, 6 * 8 + 4]
const ERODERS: Array[int] = [6 * 8 + 2, 6 * 8 + 5]
const ERODED_SAND := ONE / 2 + 100


static func _eroding_readback(w: CellWorld, p: CellProps, speed: int) -> BridgeReadback:
	## The erosion room's readback: water ONE in each of the two cells
	## beside the sand, at the given speed across.
	var r := _blank(w)
	for cell in ERODERS:
		_lay(w, p, r, cell, H.WATER, KIND_LIQUID, ONE)
		r.vel_x[cell] = speed
	return r


static func _eroding_room(mode: int) -> CellTick:
	## Settled sand between water that stands still: the 8x8 ring world
	## emptied of its air, with sand ERODED_SAND painted as powder into
	## the floor cells (3, 6) and (4, 6) at tick 0, and a stub solver that
	## hands one readback at every tick, water ONE at rest in the floor
	## cells (2, 6) and (5, 6). No air and full cells, because a stub
	## follows no edit: a share that the room's gas moved by a quantum
	## would be sent again at every tick and the scene would never rest.
	var p := L.props()
	var w := L.ring_world(8, 8, p)
	for cell in range(w.cell_count):
		for s in range(w.count[cell]):
			w.amount[cell * CellWorld.SLOTS + s] = 0
		w.compact(cell)
		w.set_ambient(cell, p)
	var t := CellTick.new(w, p, Vessel.new())
	var stub := StubLiquidSolver.new()
	stub.laid = [_eroding_readback(w, p, 0)]
	t.solver = stub
	var events := []
	for cell in ERODED:
		events.append(_paint(0, cell, H.SAND, ERODED_SAND, POWDER))
	t.apply_inputs(events)
	return dress(t, mode)


static func _test_mask_follows_an_erosion_in_a_chunk_asleep() -> Dictionary:
	## The apply forms the obstacle mask over the chunks that were active
	## in the tick or are marked changed (LiquidBridge._form_mask), where
	## it formed it over every cell; the marked ones are needed, for the
	## handoff pass is not gated on the sleeper. And the erosion walk goes
	## from one settled cell to the next that is settled, the cell beside
	## it among them. The erosion room (_eroding_room): the two cells of
	## sand settle, the mask holds both (half a cell and a hundred quanta
	## of settled powder is an obstacle), and the scene rests. Behind tick
	## 11 a hand, in each run, gives the stub another readback of the same
	## water flowing at 90_000 across, above the sand's critical speed in
	## water, 64_210. Tick 12: the readback is another object, so the
	## build is made (1 and nothing else), and it marks nothing, the water
	## being what it was; no chunk is active in the tick. The handoff pass
	## erodes each cell of sand into the water beside it,
	## floor(52_428 * (90_000 - 64_210) / 64_210) = 21_057 quanta each, as
	## two sediment requests, and marks the cells; each cell of sand then
	## holds 524_388 - 21_057 = 503_331, under half a cell, and the apply
	## takes both out of the mask and uploads it, in the three runs alike.
	## Break: form the mask over the active chunks alone (the mask keeps
	## obstacles where the sand no longer is one), or start the erosion
	## walk's next search a cell late (the second cell of sand keeps its
	## 21_057 quanta).
	var seen: Array = []
	var flow := func(state: Dictionary, _mode: int) -> void:
		var t: CellTick = state["tick"]
		var stub := t.solver as StubLiquidSolver
		var flowing: Array[BridgeReadback] = [_eroding_readback(t.world, t.props, 90_000)]
		stub.laid = flowing
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			var requests: Array = []
			for request in t.world.spawn_requests:
				requests.append([int(request["cell"]), int(request["substance"]), int(request["kind"]), int(request["amount"])])
			seen.append([t.bridge.obstacle_mask[ERODED[0]], t.bridge.obstacle_mask[ERODED[1]], t.world.powder_amount(ERODED[0]),
				t.world.powder_amount(ERODED[1]), t.sleep.active_count(), t.sleep.changed[0], requests])
	var result := run_alike(_eroding_room, [12, note, flow, 1, note])
	var denied: Array[int] = result["denied"]
	var at_rest: Array = [1, 1, ERODED_SAND, ERODED_SAND, 0, 0, []]
	var eroded: Array = [0, 0, ERODED_SAND - 21_057, ERODED_SAND - 21_057, 0, 1,
		[[ERODERS[0], H.SAND, KIND_SEDIMENT, 21_057], [ERODERS[1], H.SAND, KIND_SEDIMENT, 21_057]]]
	var ok: bool = _alike(result) and denied[11] == 0 and denied[12] == OBJECT and seen == [at_rest, eroded]
	var msg := "expected the three runs alike, no build at tick 11 with [the two sands' mask entries, their powder, chunks active, the chunk marked, the requests] = %s, the build of tick 12 made on another object alone (1) and behind it %s; got %s, %s" % [
		str(at_rest), str(eroded), str(seen), _said(result)]
	return H.result("rest_mask_follows_an_erosion_in_a_chunk_asleep", ok, msg)


static func _film_room(mode: int) -> CellTick:
	## A film at rest in a pocket: the 8x8 ring world with the cells (2,
	## 6) and (1, 5) made walls as well, so that the corner cell (1, 6) =
	## 49 has a wall on each of its four sides and its gas cannot leave
	## it; water ONE / 4 as one particle on its floor, the cell keeping
	## its air.
	var p := L.props()
	var w := L.ring_world(8, 8, p)
	_wall_up(w, p, [w.idx(2, 6), w.idx(1, 5)])
	var t := L.tick_over(w, p)
	_film(t, w.idx(1, 6), ONE / 4)
	return dress(t, mode)


static func _slots_of(t: CellTick, cell: int) -> Array[int]:
	## The cell's portions in slot order as [substance, owner, amount, ...].
	var rows: Array[int] = []
	for s in range(t.world.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		rows.append_array([t.world.substance[i], t.world.owner[i], t.world.amount[i]])
	return rows


static func _test_trace_painted_behind_the_liquid_builds() -> Dictionary:
	## Why clause 5 is needed where the solver sleeps on: a portion that
	## lands behind a cell's liquid changes the cell's slots and nothing
	## the solver hears of. The film at rest in its pocket (_film_room)
	## with two quanta of steam painted as gas into its cell at tick 6
	## (the pocket's walls keep the gas pass from moving them on). Two
	## quanta of steam carry no fine thermal mass, floor(2 * 629 * 524_288
	## / 2^30) = 0, and so no energy at ambient: the liquid's share of the
	## cell is what it was, the apply sends no edit and the solver hands
	## the held readback at tick 7; but the cell's slots are [air, water,
	## steam], and a build puts the liquid behind the portions the cell
	## keeps: [air, steam, water]. The paint marked the cell, so tick 7's
	## figure is 16 and nothing else, the build is made and the three runs
	## stand alike, the cell's slots in the built order in each. A build
	## left out there would leave the slots as the paint left them (the
	## mutant that drops the clause: the world's arrays part from the
	## others' at tick 7). Break: rest while a chunk that holds liquid is
	## awake.
	var order: Array = []
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			order.append(_slots_of(t, t.world.idx(1, 6)))
	var make := func(mode: int) -> CellTick:
		var t := _film_room(mode)
		t.apply_inputs([_paint(6, t.world.idx(1, 6), H.STEAM, 2, GAS)])
		return t
	var result := run_alike(make, [7, note, 1, note, 2])
	var denied: Array[int] = result["denied"]
	var painted: Array[int] = [H.AIR, GAS, ONE, H.WATER, LIQUID, ONE / 4, H.STEAM, GAS, 2]
	var built: Array[int] = [H.AIR, GAS, ONE, H.STEAM, GAS, 2, H.WATER, LIQUID, ONE / 4]
	var ok: bool = _alike(result) and denied[6] == 0 and denied[7] == AWAKE and order == [painted, built]
	var msg := "expected the three runs alike, no build at tick 6 (the paint lands behind it), the build of tick 7 denied by clause 5 alone (16), and cell 49's slots %s behind tick 6 and %s behind tick 7; got %s, slots %s" % [
		str(painted), str(built), _said(result), str(order)]
	return H.result("rest_trace_painted_behind_the_liquid_builds", ok, msg)


## portion_written_by_a_pass_builds: the film's pocket (33, 6) of a room
## 40 cells wide, in its fifth chunk.
const FAR_FILM := 6 * 40 + 33


static func _far_film_room(mode: int) -> CellTick:
	## The film's pocket far from the room's first chunk: a ring world of
	## 40 by 8 (five chunks in a row) with the cells (32, 6), (34, 6) and
	## (33, 5) made walls as well, so that the floor cell (33, 6), in the
	## fifth chunk, has a wall on each of its four sides; water ONE / 4 as
	## one particle on its floor, the cell keeping its air.
	var p := L.props()
	var w := L.ring_world(40, 8, p)
	_wall_up(w, p, [w.idx(32, 6), w.idx(34, 6), w.idx(33, 5)])
	var t := L.tick_over(w, p)
	_film(t, FAR_FILM, ONE / 4)
	return dress(t, mode)


static func _test_portion_written_by_a_pass_builds() -> Dictionary:
	## Clause 5's other half: what a pass of the last tick wrote is in the
	## sleeper's `changed` marks, not in `active`; and the chunks asked
	## are the liquid's own, wherever in the world they lie. The film at
	## rest in a pocket of the room's fifth chunk (_far_film_room); behind
	## tick 6 a hand writes what a pass could, two quanta of steam as gas
	## behind the film's water, and marks the cell as a pass does: the
	## mark stands in `changed`, of the fifth chunk alone ([0, 0, 0, 0,
	## 1]), and no chunk is active. Tick 7's figure is 16 and nothing
	## else; the build is made and puts the water behind the steam, in the
	## three runs alike. Break: read `active` alone, or ask the marks of
	## another chunk than the liquid's (the build is not made and the
	## slots stay as the pass left them).
	var order: Array = []
	var write := func(state: Dictionary, _mode: int) -> void:
		var t: CellTick = state["tick"]
		t.world.add_portion(FAR_FILM, H.STEAM, 2, GAS)
		t.sleep.mark_cell(FAR_FILM)
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			order.append([_slots_of(t, FAR_FILM), t.sleep.active_count(), t.sleep.changed.duplicate()])
	var result := run_alike(_far_film_room, [7, write, note, 1, note, 2])
	var denied: Array[int] = result["denied"]
	var written: Array[int] = [H.AIR, GAS, ONE, H.WATER, LIQUID, ONE / 4, H.STEAM, GAS, 2]
	var built: Array[int] = [H.AIR, GAS, ONE, H.STEAM, GAS, 2, H.WATER, LIQUID, ONE / 4]
	var ok: bool = (_alike(result) and denied[6] == 0 and denied[7] == AWAKE and order.size() == 2
		and order[0] == [written, 0, PackedInt32Array([0, 0, 0, 0, 1])] and (order[1] as Array)[0] == built)
	var msg := "expected the three runs alike, the build behind a pass's write denied by clause 5 alone (16) with no chunk active before it and the fifth chunk alone marked, and the film's slots %s then %s; got %s, %s" % [
		str(written), str(built), _said(result), str(order)]
	return H.result("rest_portion_written_by_a_pass_builds", ok, msg)


static func _test_carried_row_laid_by_hand_builds() -> Dictionary:
	## Clause 2's second half: a row the bridge carries is entered by the
	## next build, whatever the readback. The film at rest; behind tick 6
	## a hand lays a carried row on the bridge of each run, steam ONE / 8
	## at 4000 for the air cell (5, 3) = 29 (as the standing-tick test of
	## the lost suite lays one). Tick 7's figure is 2 and nothing else:
	## the readback is the held one, with no flow, nothing was said or
	## stirred and every chunk sleeps. The build is made and credits the
	## steam to cell 29 as gas, in the three runs alike. Break: rest while
	## a row is carried (the steam is in no cell and in no book).
	var lay := func(state: Dictionary, _mode: int) -> void:
		var t: CellTick = state["tick"]
		t.bridge.carried_over = [{"cell": 29, "substance": H.STEAM, "kind": KIND_GAS, "amount": ONE / 8, "energy": 4000}]
	var result := run_alike(_film_room, [7, lay, 3])
	var denied: Array[int] = result["denied"]
	var ticks: Array[CellTick] = result["ticks"]
	var steam: Array[int] = [H.total_amount(ticks[FAST].world, H.STEAM), ticks[FAST].bridge.carried_over.size()]
	var ok: bool = _alike(result) and denied[6] == 0 and denied[7] == BRINGS and steam == [ONE / 8, 0]
	var msg := "expected the three runs alike, the build behind a carried row laid by hand denied by clause 2 alone (2), and the steam in the world ([%d, 0 rows carried]); got %s, %s" % [
		ONE / 8, _said(result), str(steam)]
	return H.result("rest_carried_row_laid_by_hand_builds", ok, msg)


static func _stub_room(mode: int, sky: bool, cell: int, amount: int) -> CellTick:
	## An 8x8 ring world (its top row open to the sky with `sky`) under a
	## tick whose solver is a stub that hands one laid readback, at every
	## tick: water `amount` in one merge slot of `cell`, one particle, at
	## its ambient energy. Dressed for the mode.
	var p := L.props()
	var w := L.ring_world(8, 8, p, sky)
	var t := CellTick.new(w, p, Vessel.new())
	var r := _blank(w)
	_lay(w, p, r, cell, H.WATER, KIND_LIQUID, amount)
	var stub := StubLiquidSolver.new()
	stub.laid = [r]
	t.solver = stub
	return dress(t, mode)


static func _test_flow_on_a_readback_handed_again_builds() -> Dictionary:
	## Clause 2's first half, term by term: a readback that brings a flow
	## is built on, though it is the object the last build was made on.
	## No solver that keeps its word hands one (a held readback's flows
	## are emptied, ruling R31), so the solver here is the stub that
	## hands a readback a test lays: an empty cell (3, 6) = 51 of a ring
	## world, laid water ONE (its air is displaced at the first build),
	## the same object at every tick. The scene rests from tick
	## STUB_FROM. Three hands, each in each run, each laying one flow
	## alone on the readback and making the stub forget that it handed
	## the object, so that the stub hands it as laid (what no solver does
	## with a readback it hands again):
	##   behind tick 6   a spigot amount, 11 quanta of water, at no
	##                   energy: tick 7's figure is 2 and nothing else,
	##                   and its ledger books [11, 0];
	##   behind tick 9   a spigot energy, 5, of no amount: tick 10's
	##                   figure is 2, and its ledger books [0, 5];
	##   behind tick 12  an escaped entry, steam ONE / 8 at its ambient
	##                   energy for the air cell (5, 3) = 29: tick 13's
	##                   figure is 2, and the steam stands in the world
	##                   as gas.
	## The three runs stand alike at every tick, and the tick behind each
	## spigot hand is not built (the stub hands the object as the held
	## one again). Break: leave any one of the three terms out of the
	## clause (the amount is in no book, the energy is in no book, or the
	## steam is in no cell).
	var forget := func(t: CellTick) -> void:
		t.solver.set("_handed", null)
	var lay_amount := func(state: Dictionary, _mode: int) -> void:
		var t: CellTick = state["tick"]
		t.bridge.readback.spigot_substance = H.WATER
		t.bridge.readback.spigot_amount = 11
		forget.call(t)
	var lay_energy := func(state: Dictionary, _mode: int) -> void:
		var t: CellTick = state["tick"]
		t.bridge.readback.spigot_substance = H.WATER
		t.bridge.readback.spigot_energy = 5
		forget.call(t)
	var lay_escaped := func(state: Dictionary, _mode: int) -> void:
		var t: CellTick = state["tick"]
		var r := t.bridge.readback
		r.escaped_cell.append(29)
		r.escaped_substance.append(H.STEAM)
		r.escaped_amount.append(ONE / 8)
		r.escaped_energy.append(t.world.ambient_energy_of(ONE / 8, H.STEAM, t.props))
		forget.call(t)
	var booked: Array = []
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			booked.append([int(t.bridge.ledger.spigot_in.get(H.WATER, 0)), t.bridge.ledger.spigot_energy_in, H.total_amount(t.world, H.STEAM)])
	var result := run_alike(func(mode: int) -> CellTick: return _stub_room(mode, false, 51, ONE),
		[7, lay_amount, 1, note, 2, lay_energy, 1, note, 2, lay_escaped, 1, note, 2])
	var denied: Array[int] = result["denied"]
	var ok: bool = (_alike(result) and denied.find(0) == STUB_FROM and denied.slice(STUB_FROM, 7).count(0) == 7 - STUB_FROM
		and denied.slice(7, 14) == [BRINGS, 0, 0, BRINGS, 0, 0, BRINGS] and booked == [[11, 0, 0], [0, 5, 0], [0, 0, ONE / 8]])
	var msg := "expected the three runs over a stub alike, no build from tick %d to tick 6, the clauses denied [2, 0, 0, 2, 0, 0, 2] at ticks 7 to 13 (each build behind a flow laid alone denied by clause 2 alone), and [spigot amount booked, spigot energy booked, steam in the world] = [11, 0, 0], [0, 5, 0] and [0, 0, %d] behind ticks 7, 10 and 13; got %s, booked %s" % [
		STUB_FROM, ONE / 8, _said(result), str(booked)]
	return H.result("rest_flow_on_a_readback_handed_again_builds", ok, msg)


## The first tick with no build of a stub's room laid one closed cell,
## pinned by replay.
const STUB_FROM := 3


static func _test_edit_behind_a_readback_handed_again_builds() -> Dictionary:
	## Clause 4: behind an apply that sent the solver an edit the build is
	## made, though the readback is the object the last build was made on.
	## A solver that keeps its word builds its readback anew behind an
	## edit, so the solver here is the stub, which follows no edit: its
	## one readback names a slot in a sky cell, water ONE / 8 in (3, 0) =
	## 3 of a ring world whose top row is the sky. Every build lets that
	## slot leave by the sky and queues its remove (ruling R76); nothing
	## enters the world, nothing is logged and nothing marked, so from
	## tick SKY_STUB_ALONE on the figure is 8 and nothing else: the last
	## apply sent an edit. The build is made at every tick, and every
	## tick's ledger holds the slot out by the sky and its apply the
	## remove, in the three runs alike. A build left out would queue no
	## remove and book nothing (the mutant that drops the clause). Break:
	## rest behind an apply that sent an edit.
	var result := run_alike(func(mode: int) -> CellTick: return _stub_room(mode, true, 3, ONE / 8), [8])
	var denied: Array[int] = result["denied"]
	var alone := true
	for k in range(SKY_STUB_ALONE, denied.size()):
		alone = alone and denied[k] == STIRRED
	var ticks: Array[CellTick] = result["ticks"]
	var last: Array[int] = [int(ticks[FAST].bridge.ledger.sky_out.get(H.WATER, 0)), ticks[FAST].bridge.sent.size()]
	var ok: bool = _alike(result) and alone and denied[SKY_STUB_ALONE - 1] != STIRRED and result["counts"] == [8, 0, 0] and last == [ONE / 8, 1]
	var msg := "expected the three runs over a stub whose readback names a sky cell alike over 8 ticks, a build at every tick, denied by clause 4 alone (8) from tick %d on, the last tick's [water out by the sky, edits sent] = [%d, 1]; got %s, %s" % [
		SKY_STUB_ALONE, ONE / 8, _said(result), str(last)]
	return H.result("rest_edit_behind_a_readback_handed_again_builds", ok, msg)


## edit_behind_a_readback_handed_again_builds: the first tick denied by
## clause 4 alone, pinned by replay.
const SKY_STUB_ALONE := 1


static func _merge_of(r: BridgeReadback) -> Array:
	## Copies of a readback's merge: the slots' five columns, the overflow
	## list and the two velocity arrays.
	return [r.slot_substance.duplicate(), r.slot_kind.duplicate(), r.slot_count.duplicate(), r.slot_amount.duplicate(), r.slot_energy.duplicate(),
		r.overflow.duplicate(true), r.vel_x.duplicate(), r.vel_y.duplicate()]


static func _test_readback_handed_again_is_the_held_one() -> Dictionary:
	## The word the bridge's first clause leans on (LiquidSolver.readback):
	## a readback that is built is a new object, and the same object
	## handed again is the held one, its merge and its velocity field as
	## they were built, its flows emptied. On the twin, over the calm
	## pool's 64 particles (the solver alone, no tick; its mask the
	## cauldron's walls): twelve substeps and a readback, built
	## (readbacks_run 1); an apply that carries one energy edit, which
	## wakes nothing, and a readback: built anew, another object (2), the
	## edited cell's energy in its merge; then a readback with nothing
	## between, and one behind twelve substeps that are skipped: each is
	## the second object again, readbacks_run stays 2, and that object's
	## merge reads as the copy taken when it was built (_merge_of), slot
	## for slot, with no escaped entry and no spigot sum. The device's
	## solver keeps the same word, held by the windowed parity of the
	## readback (tests/integration/liquids/test_liquid_parity_readback.gd,
	## its clause of the held readback's history: "the same object").
	## Break: build into the object held (the bridge takes a new merge for
	## the one its last build entered), or hand a copy of the held
	## readback (no build is ever left out).
	var t := TestLiquidScenarios.calm_pool(16)
	var twin := t.solver as LiquidTwinSolver
	var mask := PackedInt32Array()
	mask.resize(t.world.cell_count)
	for at in range(t.world.cell_count):
		mask[at] = 1 if t.world.mask[at] == CellWorld.MASK_WALL else 0
	twin.set_obstacles(mask)
	twin.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
	var first := twin.readback()
	var counts: Array[int] = [twin.readbacks_run()]
	var well := t.world.idx(8, 10)
	var warm := LiquidEdits.new()
	warm.add_set_energy(well, 5_000_000)
	var none: Array[Dictionary] = []
	twin.apply(warm, none, CellTick.spigot_off(), 1)
	var second := twin.readback()
	counts.append(twin.readbacks_run())
	var copy := _merge_of(second)
	var skipped := twin.substeps_skipped()
	var again := twin.readback()
	twin.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
	var behind := twin.readback()
	var figures: Array[int] = [1 if first != second else 0, 1 if again == second else 0, 1 if behind == second else 0, twin.readbacks_run(),
		twin.substeps_skipped() - skipped, 1 if _merge_of(behind) == copy else 0, behind.escaped_cell.size(), behind.spigot_amount,
		behind.spigot_energy, second.cell_energy(well), 1 if first.cell_energy(well) != 5_000_000 else 0]
	var ok: bool = counts == [1, 2] and figures == [1, 1, 1, 2, 12, 1, 0, 0, 0, 5_000_000, 1]
	var msg := "expected two built readbacks counted [1, 2], and [the second another object than the first, the third the second again, the fourth the second again, readbacks built, substeps skipped before the fourth, its merge as built, escaped entries, spigot amount, spigot energy, the edited cell's energy in the second, the first's energy for it another] = [1, 1, 1, 2, 12, 1, 0, 0, 0, 5000000, 1]; got %s, %s" % [
		str(counts), str(figures)]
	return H.result("rest_readback_handed_again_is_the_held_one", ok, msg)


static func _test_readback_slots_are_taken_from_the_first() -> Dictionary:
	## The word the build's walk leans on (BridgeReadback): a cell's merge
	## slots are taken from its first on, so a cell the merge names has
	## its first slot in use and the build finds it there. Read on the
	## twin's merge at each of the golden scene's twenty hash points and
	## on the five-key cell's first readback: in no cell is a slot in use
	## behind an empty one, and the five-key cell's four slots are all in
	## use with its fifth key in the overflow list. The device's readback
	## is the twin's word for word (the windowed parity of the readback).
	## Break: compact a cell's keys into its last slots.
	var t := L.golden_setup()
	var gaps := 0
	var named := 0
	for _n in range(L.GOLDEN_TICKS):
		L.run_to_hash_point(t, 1)
		var r := t.bridge.readback
		for cell in range(t.world.cell_count):
			var empty_seen := false
			for k in range(LiquidConstants.MERGE_SLOTS):
				var used := r.slot_substance[cell * LiquidConstants.MERGE_SLOTS + k] != 0
				if used and empty_seen:
					gaps += 1
				if not used:
					empty_seen = true
				elif k == 0:
					named += 1
	var five := _five_keys(FAST)
	five.run_tick()
	var r5 := five.bridge.readback
	var at := five.world.idx(3, 6) * LiquidConstants.MERGE_SLOTS
	var subs: Array[int] = [r5.slot_substance[at], r5.slot_substance[at + 1], r5.slot_substance[at + 2], r5.slot_substance[at + 3], r5.overflow.size()]
	var ok: bool = gaps == 0 and named > 0 and subs == [H.SAND, H.ASH, H.WATER, H.GRAVEL, 1]
	var msg := "expected no merge slot in use behind an empty one of its cell at the golden scene's %d hash points (with cells named at them), and the five-key cell's slots [sand, ash, water, gravel] with 1 overflow entry; got %d gap(s), %d cell(s) named, %s" % [
		L.GOLDEN_TICKS, gaps, named, str(subs)]
	return H.result("rest_readback_slots_are_taken_from_the_first", ok, msg)


static func _test_spawn_expansion_from_a_place() -> Dictionary:
	## LiqSpawn.expand_from(spawns, first, limit) is expand(spawns, limit)
	## from the place `first` on, the entries before it not formed (plan
	## Task 22b: the bridge keeps the entries the pool may refuse and
	## formed the sure ones only to drop them). A list of four requests,
	## sorted: cell 2 water 5 * ONE / 2 at 1000 (three parts: 873_814,
	## 873_813, 873_813 at 334, 333, 333), cell 2 water ONE / 4 at 7 (one
	## part, rank 3 of its cell), cell 5 steam 3 * ONE at 9 as gas (three
	## parts of ONE at 3 each), cell 9 water 1 at 0 (one part): eight
	## entries. For every limit of -1 (none) and 0 to 9 and every first
	## place of 0 to 9 the two agree: expand_from equals expand's entries
	## from `first` on, entry for entry with its rank, and holds none when
	## `first` is at or past them; and with first 0 it is expand itself.
	## By hand: expand_from(spawns, 2, 5) is entries 2, 3 and 4: [cell 2,
	## 873_813 at 333, rank 2], [cell 2, 262_144 at 7, rank 3], [cell 5,
	## ONE at 3, rank 0]. Break: count the rank or the place over the
	## entries formed alone (the first kept entry of a cell takes rank 0).
	var spawns: Array[Dictionary] = [
		{"cell": 2, "substance": H.WATER, "kind": KIND_LIQUID, "amount": 5 * ONE / 2, "energy": 1000},
		{"cell": 2, "substance": H.WATER, "kind": KIND_LIQUID, "amount": ONE / 4, "energy": 7},
		{"cell": 5, "substance": H.STEAM, "kind": KIND_GAS, "amount": 3 * ONE, "energy": 9},
		{"cell": 9, "substance": H.WATER, "kind": KIND_LIQUID, "amount": 1, "energy": 0},
	]
	var wrong := PackedStringArray()
	for limit in range(-1, 10):
		var whole := LiqSpawn.expand(spawns, limit)
		for first in range(10):
			var from := LiqSpawn.expand_from(spawns, first, limit)
			if from != whole.slice(first):
				wrong.append("limit %d, first %d" % [limit, first])
	var by_hand := LiqSpawn.expand_from(spawns, 2, 5)
	var rows: Array = []
	for entry in by_hand:
		rows.append([int(entry["cell"]), int(entry["substance"]), int(entry["amount"]), int(entry["energy"]), int(entry["rank"])])
	var expected := [[2, H.WATER, 873_813, 333, 2], [2, H.WATER, 262_144, 7, 3], [5, H.STEAM, ONE, 3, 0]]
	var ok: bool = wrong.is_empty() and rows == expected and LiqSpawn.expand(spawns, LiqSpawn.NO_LIMIT).size() == 8
	var msg := "expected expand_from equal to expand's entries from its first place on for every limit of -1 to 9 and first place of 0 to 9 over four requests of eight entries, and expand_from(2, 5) = %s; got %d wrong: %s; %s" % [
		str(expected), wrong.size(), ", ".join(wrong.slice(0, 5)), str(rows)]
	return H.result("rest_spawn_expansion_from_a_place", ok, msg)


static func _test_carried_rows_in_cell_order() -> Dictionary:
	## LiquidBridge.in_cell_order puts the carried rows in the order the
	## build enters them in, cells ascending and a cell's rows as the list
	## has them, which is how the old build took them from a list in any
	## order (for each cell in turn, the rows of that cell in the list's
	## order). A list a build left is in that order and is handed back as
	## it is, the same object; a list laid in another order, [cell 9 a,
	## cell 4 b, cell 9 c, cell 4 d, cell 2 e], comes back as another list,
	## [2 e, 4 b, 4 d, 9 a, 9 c], the list given left as it was. And a
	## build over rows laid out of order credits them as the bridge that
	## was does: on the film's room, steam rows for the cells 29, 12 and
	## 29 again laid by hand on each run (the three runs stand alike, and
	## the two rows of cell 29 are one gas portion of both amounts).
	## Break: sort the rows by cell with an unstable sort, or take them
	## in the list's order whatever their cells.
	var rows: Array[Dictionary] = []
	var laid: Array = [[9, "a"], [4, "b"], [9, "c"], [4, "d"], [2, "e"]]
	for row: Array in laid:
		rows.append({"cell": row[0], "tag": row[1]})
	var ordered := LiquidBridge.in_cell_order(rows)
	var tags: Array = []
	for row in ordered:
		tags.append([int(row["cell"]), String(row["tag"])])
	var kept: Array = []
	for row in rows:
		kept.append(String(row["tag"]))
	var again := LiquidBridge.in_cell_order(ordered)
	var lay := func(state: Dictionary, _mode: int) -> void:
		var t: CellTick = state["tick"]
		t.bridge.carried_over = [
			{"cell": 29, "substance": H.STEAM, "kind": KIND_GAS, "amount": 300, "energy": 3},
			{"cell": 12, "substance": H.STEAM, "kind": KIND_GAS, "amount": 500, "energy": 5},
			{"cell": 29, "substance": H.STEAM, "kind": KIND_GAS, "amount": 700, "energy": 7},
		]
	var credited: Array[int] = []
	var note := func(state: Dictionary, mode: int) -> void:
		var t: CellTick = state["tick"]
		if mode == FAST:
			credited.append_array([t.bridge.carried_over.size(), H.total_amount(t.world, H.STEAM)])
	var result := run_alike(_film_room, [7, lay, 1, note])
	var ok: bool = (tags == [[2, "e"], [4, "b"], [4, "d"], [9, "a"], [9, "c"]] and kept == ["a", "b", "c", "d", "e"] and is_same(again, ordered)
		and not is_same(ordered, rows) and _alike(result) and credited == [0, 1500])
	var msg := "expected the rows [9a, 4b, 9c, 4d, 2e] in cell order [2e, 4b, 4d, 9a, 9c] as another list, the given one kept, an ordered list handed back as itself, and three rows laid out of order credited alike in the three runs ([0 carried, 1500 of steam]); got %s, kept %s, same %s, %s, credited %s" % [
		str(tags), str(kept), str(is_same(again, ordered)), _said(result), str(credited)]
	return H.result("rest_carried_rows_in_cell_order", ok, msg)


static func _slot_words(w: CellWorld, cell: int) -> Array:
	## Every word of a cell: its six slots' substances, amounts, owners
	## and solvents, its count and its energy.
	var base := cell * CellWorld.SLOTS
	return [w.substance.slice(base, base + CellWorld.SLOTS), w.amount.slice(base, base + CellWorld.SLOTS), w.owner.slice(base, base + CellWorld.SLOTS),
		w.solvent.slice(base, base + CellWorld.SLOTS), w.count[cell], w.energy[cell]]


static func _dropped_by_the_world(w: CellWorld, p: CellProps, cell: int) -> void:
	## The liquid of a cell dropped by CellWorld's own functions, as the
	## bridge's general walk drops it: its share of the cell's energy
	## leaves (liquid_energy_share), its amounts are zeroed and the cell
	## is compacted.
	var share := w.liquid_energy_share(cell, p)
	for s in range(w.count[cell]):
		if w.owner[cell * CellWorld.SLOTS + s] == LIQUID:
			w.amount[cell * CellWorld.SLOTS + s] = 0
	w.energy[cell] -= share
	w.compact(cell)


static func _direct_scene() -> Dictionary:
	## The worlds, the readback and the cells of
	## rest_direct_paths_write_the_worlds_own_words, whose comment says what
	## each cell is: {"p" the props, "a" the bridge's world, "b" the second
	## world, "r" the readback laid on a, "cases" the seven cases' slots,
	## "cells" their cells, "massless" the cell of steam alone, "refused"
	## [the sky cell, the cell that kept its air, the cell with an escaped
	## entry, the cell with an overflow entry, the cell with a slot of no
	## amount, the cell one quantum above the portion's bound]}. No bridge
	## and no build. bridge_build_paths_count (tests/unit/test_bridge_walks.gd)
	## pins the build's counts on the same laid readback.
	var p := L.props()
	var cases: Array = [
		[[H.WATER, KIND_LIQUID, ONE]],
		[[H.WATER, KIND_LIQUID, ONE / 2], [H.MERCURY, KIND_LIQUID, ONE / 4]],
		[[H.SAND, KIND_SEDIMENT, ONE / 8], [H.WATER, KIND_LIQUID, 7 * (ONE / 8)]],
		[[H.WATER, KIND_LIQUID, ONE / 4], [H.STEAM, KIND_GAS, 2]],
		[[H.SAND, KIND_SEDIMENT, ONE / 16], [H.ASH, KIND_SEDIMENT, ONE / 16], [H.WATER, KIND_LIQUID, ONE / 2], [H.GRAVEL, KIND_SEDIMENT, ONE / 16]],
		[[H.WATER, KIND_LIQUID, ONE], [H.WATER, KIND_LIQUID, ONE / 4]],
		[[H.STEAM, KIND_GAS, 2]],
	]
	var a := L.ring_world(8, 8, p)
	var b := L.ring_world(8, 8, p)
	var r := _blank(a)
	var cells: Array[int] = []
	for k in range(cases.size()):
		var cell := a.idx(1 + k % 6, 3 + k / 6)
		cells.append(cell)
		for w: CellWorld in [a, b]:
			for s in range(w.count[cell]):
				w.amount[cell * CellWorld.SLOTS + s] = 0
			w.compact(cell)
			w.set_ambient(cell, p)
		for slot: Array in cases[k]:
			var sub: int = slot[0]
			var kind: int = slot[1]
			var amount: int = slot[2]
			_lay(a, p, r, cell, sub, kind, amount, k)
	var massless := cells[6]
	r.slot_energy[massless * LiquidConstants.MERGE_SLOTS] = 9
	# The six cells the first path must not take, each laid on the same readback.
	var sky := a.idx(2, 4)
	var aired := a.idx(3, 4)
	var escaping := a.idx(4, 4)
	var fifth := a.idx(5, 4)
	var nil := a.idx(6, 4)
	var over := a.idx(1, 5)
	var refused_cells: Array[int] = [sky, aired, escaping, fifth, nil, over]
	for cell in refused_cells:
		if cell == aired:
			continue
		for s in range(a.count[cell]):
			a.amount[cell * CellWorld.SLOTS + s] = 0
		a.compact(cell)
		a.set_ambient(cell, p)
	a.mask[sky] = CellWorld.MASK_SKY
	for cell in refused_cells:
		_lay(a, p, r, cell, H.WATER, KIND_LIQUID, CellWorld.PORTION_MAX_Q if cell == over else ONE / 2)
	_lay(a, p, r, over, H.MERCURY, KIND_LIQUID, 1)
	r.slot_amount[nil * LiquidConstants.MERGE_SLOTS] = 0
	r.escaped_cell.append(escaping)
	r.escaped_substance.append(H.STEAM)
	r.escaped_amount.append(4)
	r.escaped_energy.append(a.ambient_energy_of(4, H.STEAM, p))
	r.overflow = [{"cell": fifth, "substance": H.MERCURY, "kind": KIND_LIQUID, "amount": ONE / 8, "energy": a.ambient_energy_of(ONE / 8, H.MERCURY, p)}]
	return {"p": p, "a": a, "b": b, "r": r, "cases": cases, "cells": cells, "massless": massless, "refused": refused_cells}


static func _built(bridge: LiquidBridge, solver: LiquidSolver, sleep: ChunkSleep) -> PackedStringArray:
	## One build by hand with no tick, as LiquidTestHelpers.build makes it
	## on a tick: the solver's readback taken, the world's begin, the
	## ledger's clear and the bridge's build; returns the build's messages.
	var messages := PackedStringArray()
	bridge.take_readback(solver)
	bridge.world.begin_tick()
	bridge.ledger.clear()
	bridge.build(sleep, messages)
	return messages


static func _dropped_alike(a: CellWorld, b: CellWorld, bridge: LiquidBridge, cell: int, stood: Array[int], energy_before: int) -> String:
	## "" when a cell dropped by the bridge on world a holds the words the
	## world's own functions left on world b and the bridge's scratch holds
	## the portions as they stood and the energy the cell had; else what
	## differs.
	var dropped_n: PackedInt32Array = bridge.get("_dropped_n")
	var dropped_sub: PackedInt32Array = bridge.get("_dropped_sub")
	var dropped_amt: PackedInt64Array = bridge.get("_dropped_amt")
	var before: PackedInt64Array = bridge.get("_energy_before")
	var noted: Array[int] = []
	for n in range(dropped_n[cell]):
		noted.append_array([dropped_sub[cell * CellWorld.SLOTS + n], dropped_amt[cell * CellWorld.SLOTS + n]])
	if _slot_words(a, cell) != _slot_words(b, cell) or noted != stood or before[cell] != energy_before:
		return "%s against %s; noted %s of %s, energy before %d of %d" % [str(_slot_words(a, cell)), str(_slot_words(b, cell)),
			str(noted), str(stood), before[cell], energy_before]
	return ""


static func _test_direct_paths_write_the_worlds_own_words() -> Dictionary:
	## The build's direct paths write a cell's words themselves where the
	## general functions call CellWorld's: the first entry in the loop of
	## LiquidBridge.build's step 3 (an open cell that holds no portion) for
	## add_with_energy; the drop in the walk of LiquidBridge._drop_and_list
	## over the bridge's list and _drop_liquid's whole-cell drop for
	## liquid_energy_share and compact. The differentials' runs
	## (ReferenceLiquidBridge, which calls CellWorld's functions, and
	## ReferenceBridgeWalks) are their guard against CellWorld's laws
	## moving under them; this test holds them to those laws by itself
	## and stays if those references are retired (the source review's note
	## on the report's concern 7). An 8x8 ring world and a second like it,
	## a readback laid by hand (_direct_scene), no tick: the builds are
	## made by hand (_built) with a stub solver that hands the laid
	## readback and then a blank one.
	## What the paths take: seven cells, each emptied: water ONE; water
	## and mercury; sand as sediment and water; water and a bubble of two
	## quanta of steam; sand, ash, water and gravel; water in two slots;
	## and two quanta of steam alone at an energy of 9, a portion with no
	## fine thermal mass. (enter) One whole build on the laid readback
	## enters them, against add_with_energy, slot by slot, on the second
	## world: every word of each cell equal (_slot_words), its count 1 or
	## more and the cell on the bridge's list (the build lists a cell its
	## path says it left liquid in), and the build's count of the first
	## path's cells, entered_alone, 7: the seven, since each of the six
	## cells below goes another way. (drop) A second build, on a blank
	## readback, drops them in the walk of its list, against the second
	## world's own functions (_dropped_by_the_world): every word equal
	## again, and the bridge's scratch holds the portions as they stood
	## (_dropped_alike). Its count dropped_in_place is 11: the list the
	## first build left is the seven cells and four of the six below (the
	## cell that kept its air holds its water; the cell with the escaped
	## entry its water; the cell with the overflow entry its water and its
	## mercury; the cell above the bound its water and its mercury; the
	## sky cell's portion left the world and the portion of no amount was
	## compacted away), none of the eleven is a wall and none holds a
	## portion with a solvent word. Then each of the seven is laid again
	## by add_with_energy in both worlds and dropped by _drop_liquid on
	## the first against the world's functions on the second, to the same
	## comparisons (the function's whole-cell drop, which a wall, a
	## dissolved portion and a build that does not know its list still
	## reach). By hand: the first cell entered is one slot [water, liquid,
	## ONE] at 4_800_512, and dropped it holds no slot and energy 0; the
	## cell of steam, dropped by the second build, holds no slot and the 9
	## it held (no share leaves with a portion that has no thermal mass).
	## What the first path leaves to the others: a wall cell that holds
	## water (laid by add_with_energy in both worlds: no direct path
	## enters a wall) is dropped by _drop_liquid to the world's own words,
	## the wall keeping its share of the cell's energy (WALL_KEPT, pinned
	## by replay: not 0, which a whole-cell drop would leave); and six
	## cells: a sky cell, a cell that kept its air, a cell with an escaped
	## entry, a cell with an overflow entry, a cell with a slot of no
	## amount, and a cell whose slots sum to one quantum above the
	## portion's bound. The round's-start build (an ObservedBridgeBuild, a
	## ReferenceBridgeWalks that notes what its _enter_alone answers) runs
	## on a copy of the first world taken before the build, on the same
	## readback: its _enter_alone answers -1 for each of the six, each of
	## the six holds on the first world the words that build leaves on the
	## copy, the two builds say the same messages, and entered_open is 2:
	## the cell that kept its air (one portion and one slot in use, every
	## amount above 0: its air ONE stays through step 2, since the merge
	## does not close the cell, its room ONE, of which the air takes none,
	## less the merge's ONE / 2 being above 0, so the displacement moves
	## none of it) and the cell above the bound (no portion, two slots
	## in use) each have a slot for every merge slot and no escaped or
	## overflow entry, so the second path takes them; the sky cell, the
	## cells with an escaped and with an overflow entry and the cell with
	## a slot of no amount go by the general functions. The reference's
	## two counts read 0. Behind the second build each of the six holds
	## again the words the round's-start build leaves on the copy, on its
	## own blank readback: every slot of the cell, those behind its count
	## too (the compaction of the drop in the walk clears what it leaves
	## behind the portions it keeps). Not held here: which cells the
	## entry marks for the sleeper, a law of the bridge's own and no word
	## of CellWorld's (rest_cells_entered_alone_are_marked_as_before
	## holds it).
	## Break: let a path leave a word CellWorld's functions write (the
	## compaction of the drop in LiquidBridge._drop_and_list's walk not
	## clearing the slots behind the portions it keeps: the cell that
	## kept its air and the cell with the escaped entry part from the
	## copy behind the second build, [1, 0, 0, 1, 1, 1]); take the energy
	## of a cell whose liquid has no thermal mass (the drop in the walk
	## with its test of a thermal mass always true: 2 wrong, the steam's
	## cell left [0, 0]); drop a wall cell whole (LiquidBridge._drop_liquid
	## with its wall test always true: 1 wrong, the wall left [0, 0,
	## 8956300]); or let the first path take any of the six cells (its
	## test of the fill always true: the counts [8, 1, 0, 0]).
	var scene := _direct_scene()
	var p: CellProps = scene["p"]
	var cases: Array = scene["cases"]
	var a: CellWorld = scene["a"]
	var b: CellWorld = scene["b"]
	var r: BridgeReadback = scene["r"]
	var cells: Array[int] = []
	cells.assign(scene["cells"])
	var massless: int = scene["massless"]
	var refused_cells: Array[int] = []
	refused_cells.assign(scene["refused"])
	var copy := CellWorld.new(8, 8)
	copy.copy_from(a)
	var bridge := LiquidBridge.new(a, p)
	var sleep := ChunkSleep.new(8, 8)
	var was := ObservedBridgeBuild.new(copy, p)
	var stub := StubLiquidSolver.new()
	stub.laid.append(r)
	stub.laid.append(_blank(a))
	var was_stub := StubLiquidSolver.new()
	was_stub.laid.append(r)
	was_stub.laid.append(_blank(a))
	var was_sleep := ChunkSleep.new(8, 8)
	# The entries: one whole build on the laid readback, and the round's-start build on the copy.
	var said := _built(bridge, stub, sleep)
	var was_said := _built(was, was_stub, was_sleep)
	var counts: Array[int] = [bridge.entered_alone, bridge.entered_open, was.entered_alone, was.entered_open]
	var listed: PackedInt32Array = bridge.get("_liquid_cells")
	var wrong := PackedStringArray()
	if said != was_said:
		wrong.append("the build's messages: %s against the round's-start build's %s" % [str(said), str(was_said)])
	var first: Array = []
	for k in range(cases.size()):
		var cell := cells[k]
		for n in range(LiquidConstants.MERGE_SLOTS):
			var at := cell * LiquidConstants.MERGE_SLOTS + n
			if r.slot_substance[at] != 0:
				b.add_with_energy(cell, r.slot_substance[at], r.slot_amount[at], LIQUID, r.slot_energy[at])
		if _slot_words(a, cell) != _slot_words(b, cell) or a.count[cell] < 1 or not listed.has(cell):
			wrong.append("case %d entered: %s against %s (on the bridge's list: %s)" % [k, str(_slot_words(a, cell)), str(_slot_words(b, cell)),
				str(listed.has(cell))])
		if k == 0:
			first.append(_slot_words(a, cell))
	# The six: -1 from the round's-start _enter_alone, and the words its build leaves on the copy.
	var answered: Dictionary = was.rec["answers"]
	var answers: Array[int] = []
	var as_the_copy: Array[int] = []
	for cell in refused_cells:
		answers.append(int(answered[cell]))
		as_the_copy.append(1 if _slot_words(a, cell) == _slot_words(copy, cell) else 0)
	# The plain drop: a second build, on a blank readback, drops the cells of the list in its walk.
	var stood: Array = []
	var held: Array[int] = []
	for cell in cells:
		stood.append(L.liquid_portions(a, cell))
		held.append(a.energy[cell])
	_built(bridge, stub, sleep)
	var dropped: int = bridge.dropped_in_place
	_built(was, was_stub, was_sleep)
	for k in range(cases.size()):
		var cell := cells[k]
		_dropped_by_the_world(b, p, cell)
		var stood_k: Array[int] = []
		stood_k.assign(stood[k])
		var what := _dropped_alike(a, b, bridge, cell, stood_k, held[k])
		if what != "":
			wrong.append("case %d dropped by the build: %s" % [k, what])
		if k == 0:
			first.append(_slot_words(a, cell))
	var steam_left: Array[int] = [a.count[massless], a.energy[massless]]
	var dropped_as_the_copy: Array[int] = []
	for cell in refused_cells:
		if L.liquid_portions(a, cell) != []:
			wrong.append("cell %d holds liquid behind the second build: %s" % [cell, str(_slot_words(a, cell))])
		dropped_as_the_copy.append(1 if _slot_words(a, cell) == _slot_words(copy, cell) else 0)
	# _drop_liquid itself: each case laid again by the world's own function in both worlds, then dropped by each road.
	for k in range(cases.size()):
		var cell := cells[k]
		for n in range(LiquidConstants.MERGE_SLOTS):
			var at := cell * LiquidConstants.MERGE_SLOTS + n
			if r.slot_substance[at] != 0:
				for w: CellWorld in [a, b]:
					w.add_with_energy(cell, r.slot_substance[at], r.slot_amount[at], LIQUID, r.slot_energy[at])
		var stood_k := L.liquid_portions(a, cell)
		var energy_before := a.energy[cell]
		bridge.call("_drop_liquid", cell)
		_dropped_by_the_world(b, p, cell)
		var what := _dropped_alike(a, b, bridge, cell, stood_k, energy_before)
		if what != "":
			wrong.append("case %d dropped by _drop_liquid: %s" % [k, what])
	# The wall: water laid by the world's own function in both worlds, then dropped by each road.
	var wall := a.idx(0, 3)
	for w: CellWorld in [a, b]:
		w.add_with_energy(wall, H.WATER, ONE, LIQUID, w.ambient_energy_of(ONE, H.WATER, p))
	var wall_held := a.energy[wall]
	bridge.call("_drop_liquid", wall)
	_dropped_by_the_world(b, p, wall)
	if _slot_words(a, wall) != _slot_words(b, wall):
		wrong.append("the wall dropped: %s against %s" % [str(_slot_words(a, wall)), str(_slot_words(b, wall))])
	var wall_left: Array[int] = [a.count[wall], a.energy[wall], wall_held]
	var none := PackedInt32Array([0, 0, 0, 0, 0, 0])
	var entered_by_hand: Array = [PackedInt32Array([H.WATER, 0, 0, 0, 0, 0]), PackedInt64Array([ONE, 0, 0, 0, 0, 0]), PackedInt32Array([LIQUID, 0, 0, 0, 0, 0]),
		PackedInt32Array([-1, -1, -1, -1, -1, -1]), 1, 4_800_512]
	var dropped_by_hand: Array = [none, PackedInt64Array([0, 0, 0, 0, 0, 0]), none, PackedInt32Array([-1, -1, -1, -1, -1, -1]), 0, 0]
	var ok: bool = (wrong.is_empty() and first == [entered_by_hand, dropped_by_hand] and steam_left == [0, 9] and wall_left == WALL_KEPT
		and answers == [-1, -1, -1, -1, -1, -1] and as_the_copy == [1, 1, 1, 1, 1, 1] and counts == [7, 2, 0, 0] and dropped == 11
		and dropped_as_the_copy == [1, 1, 1, 1, 1, 1]
		and was is ReferenceBridgeWalks)
	var msg := "expected each of seven cells entered by the build's first path and dropped in the walk of its list, and by _drop_liquid, to hold the words CellWorld's own functions leave, the first cell's words entered %s and dropped %s, the cell of steam without thermal mass left [no portion, energy] = [0, 9], the wall dropped to the world's words and left [no portion, its energy, of what it held] = %s, the round's-start entry to answer -1 for [a sky cell, a cell with its air, an escaped entry, an overflow entry, a slot of no amount, a fill above the bound], each of the six to hold the words the round's-start build leaves on a copy, behind the first build and behind the second, [entered_alone, entered_open, the reference's two] = [7, 2, 0, 0] and dropped_in_place 11 behind the second build; got %d wrong: %s; the first cell %s; the steam's %s; the wall %s; the entry's answers %s, as the copy %s and, dropped, %s; counts %s, dropped_in_place %d" % [
		str(entered_by_hand), str(dropped_by_hand), str(WALL_KEPT), wrong.size(), "; ".join(wrong.slice(0, 2)), str(first), str(steam_left), str(wall_left),
		str(answers), str(as_the_copy), str(dropped_as_the_copy), str(counts), dropped]
	return H.result("rest_direct_paths_write_the_worlds_own_words", ok, msg)


## [portions, energy] a wall cell of iron is left with when the water ONE
## it held at ambient is dropped from it, and the energy it held with
## the water (rest_direct_paths_write_the_worlds_own_words; pinned by
## replay). Of the 8_956_300 held, 4_800_512 came with the water and
## 4_155_788 are the wall's own at ambient; the share that leaves with
## the water is 4_800_510 (CellWorld.liquid_energy_share: the liquid's
## part of the cell's fine thermal mass), and the wall keeps the rest.
const WALL_KEPT: Array[int] = [0, 4_155_790, 8_956_300]


static func _test_premises_of_the_walks_are_asserted() -> Dictionary:
	## What the build's walks lean on is asserted where a breach costs a
	## debug build one engine call (plan Task 22b, fix round 1; the source
	## review's Minors 3 and 4). No run can trip these lines without
	## stopping (a failed assert stops a run), so they are read as text
	## (LiquidTestHelpers.body_of, TestStaticGuards.findings), each in
	## the body that must hold it: in build, behind step 1, that no
	## liquid-owned portion is left in the world (the list of the cells
	## that hold liquid is complete), and at its end that the merge
	## slots handed on are the readback's slots in use (a cell with a
	## slot in use has its first in use); in _form_set_energy, that the
	## readback holds four slots a cell (the sum there is written for
	## four); in _init, that a cell of the world has a slot for each
	## merge slot (the first direct entry of build's step 3 writes one
	## portion a merge slot into an empty cell). Break: take any of the
	## four lines out.
	var text := FileAccess.get_file_as_string("res://src/cells/liquid_bridge.gd")
	var rows: Array = [
		["func build(", "assert\\(world\\.owner\\.find\\(CellWorld\\.OWNER_LIQUID\\) < 0,"],
		["func build(", "assert\\(_slots_handed == readback\\.slot_substance\\.size\\(\\) - readback\\.slot_substance\\.count\\(0\\),"],
		["func _form_set_energy(", "assert\\(readback\\.slot_energy\\.size\\(\\) == world\\.cell_count \\* 4,"],
		["func _init(", "assert\\(world\\.substance\\.size\\(\\) >= world\\.cell_count \\* LiquidConstants\\.MERGE_SLOTS,"],
	]
	var found: Array[int] = []
	for row: Array in rows:
		found.append(TestStaticGuards.findings(L.body_of(text, row[0]), PackedStringArray([row[1]]), "bridge").size())
	var ok: bool = found == [1, 1, 1, 1]
	var msg := "expected one asserting line each in build (no liquid-owned portion left behind step 1; the slots handed on are the slots in use), in _form_set_energy (four slots a cell) and in _init (a slot for each merge slot); got %s" % str(found)
	return H.result("rest_premises_of_the_walks_are_asserted", ok, msg)


class WordsBehindBuild extends HeatPass:
	## The heat pass of the room of the entered cells
	## (direct_entries_beside_an_entered_cell_three_ways): before it runs
	## it keeps a copy of the world's words, the six arrays _slot_words
	## reads, as the tick's build left them (CellTick.run_tick runs heat
	## first behind the build, the tick's input events and the sleeper's
	## begin, and the scene queues no event), and then runs as HeatPass
	## does. So the test names the cells two runs' builds entered
	## differently before a pass spreads the difference (a later pass of
	## the tick moves a quantum of air through the whole room).
	var words: Array = []

	func run(world: CellWorld, props: CellProps, burner_cells: PackedInt32Array,
			boundary_cells: PackedInt32Array, sleep: ChunkSleep) -> void:
		words = [world.substance.duplicate(), world.amount.duplicate(), world.owner.duplicate(), world.solvent.duplicate(),
			world.count.duplicate(), world.energy.duplicate()]
		super(world, props, burner_cells, boundary_cells, sleep)
