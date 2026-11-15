class_name TestLiquidLost
extends RefCounted
## Unit tests for a tick whose solver cannot be used and for what a
## solver's apply that ran not at all leaves the bridge (liquids design
## 2026-11-02, sections 3 and 7.3; ruling R140 of 2026-11-12, the safety
## item's part 2): CellTick.run_tick with a solver that hands no readback
## changes nothing and says so; the twin is never lost; and behind an
## apply that did not run the bridge hands every waiting spawn entry again
## and names the ones that are lost. No device: the solvers here are the
## twin, a stub that cannot be used (StubLiquidSolver) and a twin one of
## whose applies is told not to run (HaltingTwinSolver, the twin's words
## for the device's apply that a fault halted). The device itself, a read
## of it failed at every read the GPU solver makes, is the windowed
## tests/integration/liquids/test_liquid_lost_read.gd, and the refusals
## that are errors are the headless integration test's
## (test_liquid_table_refused.gd: this suite logs none). Every expected
## value is an integer or a string compared by equality and derived in
## its test's comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const KIND_LIQUID := LiquidConstants.KIND_LIQUID
## The standing tick's cell: (8, 4) of the golden scene's 16x12 cauldron,
## the well's column two rows under the nozzle, open air until the stream
## reaches it.
const CELL := 4 * 16 + 8
## The tick the standing scene is taken before.
const TICK := 3
## What a tick that ran must have changed of the standing scene (_standing's
## keys; the timings are left out: two ticks may take the same
## microseconds).
const MUST_CHANGE: PackedStringArray = ["world", "tick_index", "pending", "inputs", "requests", "waiting", "carried", "handed", "paint",
	"burner", "readback", "save", "hash"]
## The halted apply's pool (the pool suite's sizes): an open 4x4 grid,
## 256 slots, 254 water particles of DROP laid, two slots free; ten liquid
## paints of PAINT + k into cell 5.
const DROP := 2000
const LAID := 254
const PAINT := 3000
const PAINTS := 10
const LOST_LINE := "the solver is lost: in readback, the read of 15200 words of `readback` brought 0 in its word 9 where 37 was chosen for this read (zeros: the device did not complete the read)"


static func run_tests() -> Array:
	return [
		_test_tick_without_a_readback_changes_nothing(),
		_test_tick_runs_once_its_solver_can_be_used(),
		_test_twin_is_never_lost(),
		_test_halted_apply_hands_the_waiting_rows_again(),
		_test_count_under_the_sure_entries(),
		_test_build_consumes_the_readback_taken(),
	]


static func _row(amount: int, energy: int) -> Dictionary:
	## A spawn request of water as liquid into CELL.
	return {"cell": CELL, "substance": H.WATER, "kind": KIND_LIQUID, "amount": amount, "energy": energy}


static func _standing_tick() -> CellTick:
	## The golden scene just before its tick TICK (LiquidTestHelpers.
	## golden_setup run to the hash point of tick TICK - 1 and that tick's
	## substeps run: tick_index is TICK), with something standing in every
	## place a tick changes: three events queued behind the scene's own
	## (the spigot's off event of tick 8), a sand paint of a quarter cell
	## into CELL and the burner switched on, both due at TICK, and the
	## burner switched off at TICK + 1; a spawn request in the world (a
	## tick's begin clears the list); one row waiting in the bridge from
	## the place 0 (the count the twin reports, 0, hands it again); a
	## carried row of steam; and a figure in the ledger's handed and paint
	## books.
	var t := L.golden_setup()
	L.run_to_hash_point(t, TICK)
	t.run_substeps()
	t.apply_inputs([
		{"tick": TICK, "type": "paint", "cell": CELL, "substance": H.SAND, "amount": ONE / 4, "owner": CellWorld.OWNER_POWDER},
		{"tick": TICK, "type": "burner", "on": true},
		{"tick": TICK + 1, "type": "burner", "on": false},
	])
	t.world.spawn_requests.append(_row(1000, 10))
	t.bridge.waiting = [_row(2000, 20)]
	t.bridge.waiting_first = 0
	t.bridge.carried_over = [{"cell": CELL, "substance": H.STEAM, "kind": LiquidConstants.KIND_GAS, "amount": 300, "energy": 3}]
	var booked: Array[Dictionary] = [_row(777, 7)]
	t.bridge.ledger.book_handed(booked)
	t.bridge.ledger.book_paint(H.WATER, 5, 6)
	return t


static func _standing(t: CellTick) -> Dictionary:
	## Everything a tick changes, read off the tick: the world's hash, the
	## index, the events queued and logged, the spawn requests, the
	## bridge's waiting rows with their first place, its carried rows, its
	## two books, the burner's switch, which readback the bridge holds (0
	## for none), the bridge's save, the tick's state hash and its timings.
	return {
		"world": t.world.state_hash(),
		"tick_index": t.tick_index,
		"pending": t.pending.duplicate(true),
		"inputs": t.inputs.size(),
		"requests": t.world.spawn_requests.duplicate(true),
		"waiting": t.bridge.waiting.duplicate(true),
		"waiting_first": t.bridge.waiting_first,
		"carried": t.bridge.carried_over.duplicate(true),
		"handed": [t.bridge.ledger.handed.duplicate(), t.bridge.ledger.handed_energy],
		"paint": [t.bridge.ledger.paint_in.duplicate(), t.bridge.ledger.paint_energy_in],
		"burner": t.heat.burner_on,
		"readback": 0 if t.bridge.readback == null else t.bridge.readback.get_instance_id(),
		"save": t.bridge.save(),
		"hash": t.state_hash(),
		"timings": t.timings_us.duplicate(),
	}


static func _changed(before: Dictionary, after: Dictionary) -> PackedStringArray:
	## The keys of _standing whose values differ between the two; a key
	## the second lacks differs.
	var names := PackedStringArray()
	for key: String in before:
		if not after.has(key) or before[key] != after[key]:
			names.append(key)
	return names


static func _test_tick_without_a_readback_changes_nothing() -> Dictionary:
	## A tick whose solver hands no readback does not run (ruling R140):
	## the world, the bridge, the ledger, the waiting rows, the queued
	## events and tick_index are as before the call, the state hash and the
	## bridge's save with them, and messages holds the one line "tick 3 did
	## not run: " and why. The standing tick (_standing_tick) with its twin
	## replaced by a stub, four times:
	##   - lost: the solver says it is lost. The tick asks it once
	##     (unusable) and nothing else: no readback is asked for. The line
	##     ends with the solver's words;
	##   - refused: the solver says its setup refused its table. The same;
	##   - null: the solver says it can be used and hands null. The tick
	##     asks, takes the readback, asks again: "the solver handed no
	##     readback";
	##   - lost in the call: the solver can be used until its readback,
	##     which loses it (a read of the device failed in it). The tick
	##     asks, takes, asks again and has the loss's words.
	## After each, nothing of _standing differs, the timings included (the
	## tick that did not run kept none), and the stub was called for
	## nothing else: no apply, no mask. Then the tick's substeps are asked
	## for (run_substeps): the call is the solver's to refuse, the tick
	## hands it on and changes nothing. And nothing is logged through any
	## of it (an ErrorCounter listens): a tick that read the width of a
	## null readback, or a pass that ran with no build before it, would
	## log where it stopped. Break: take the readback behind the world's
	## begin (the spawn request is gone), build from a null readback (the
	## tick stops on it), or run the passes all the same.
	var refused_line := "the solver is not set up: its substance table was refused: Void (id 9): density_q 0 is not above 0 (a particle's buoyancy divides by it)"
	var cases: Array = [
		["lost", LOST_LINE, "", "tick 3 did not run: " + LOST_LINE, ["unusable"]],
		["refused", refused_line, "", "tick 3 did not run: " + refused_line, ["unusable"]],
		["null", "", "", "tick 3 did not run: the solver handed no readback", ["unusable", "readback", "unusable"]],
		["lost in the call", "", LOST_LINE, "tick 3 did not run: " + LOST_LINE, ["unusable", "readback", "unusable"]],
	]
	var wrong := PackedStringArray()
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	for row: Array in cases:
		var t := _standing_tick()
		var stub := StubLiquidSolver.new()
		stub.why = row[1]
		stub.why_behind_readback = row[2]
		t.solver = stub
		var before := _standing(t)
		t.run_tick()
		var after := _standing(t)
		var said := t.messages.duplicate()
		var asked := stub.calls.duplicate()
		t.run_substeps()
		var differing := _changed(before, after)
		differing.append_array(_changed(before, _standing(t)))
		var calls: Array = row[4]
		if not differing.is_empty() or said != PackedStringArray([String(row[3])]) or asked != PackedStringArray(calls) or stub.calls.slice(asked.size()) != PackedStringArray(["run_substeps"]):
			wrong.append("%s: changed %s, messages %s, calls %s then %s" % [String(row[0]), str(differing), str(said), str(asked), str(stub.calls.slice(asked.size()))])
	OS.remove_logger(counter)
	var ok := wrong.is_empty() and counter.count() == 0
	var msg := "expected, for a solver that is lost, one whose table was refused, one that hands null and one its readback loses, nothing of the standing tick changed by run_tick or by run_substeps behind it, the one message `tick 3 did not run: <why>`, the solver asked [unusable] or [unusable, readback, unusable] and then for the substeps alone, and nothing logged; got %d wrong: %s; logged %s" % [
		wrong.size(), "; ".join(wrong), str(counter.logged().slice(0, 3))]
	return H.result("lost_tick_without_a_readback_changes_nothing", ok, msg)


static func _test_tick_runs_once_its_solver_can_be_used() -> Dictionary:
	## The vacuity guard of the test above, and what the refusal costs:
	## nothing. The standing tick refused once by a lost stub and then run
	## with its twin again changes every place the test above reads but the
	## waiting rows' first place (0 before and after): the world, the index
	## (3 to 4), the events queued (the two of tick 3 applied: 4 to 2), the
	## log (2 more), the spawn requests, the waiting row (handed again),
	## the carried row (credited), the two books, the burner (on), the
	## readback (built anew), the save and the hash; no message says the
	## tick did not run. And it is the tick the scene would have run with
	## no refusal before it: the same scene run with its twin from the
	## start has the same state hash. Break: let a refused tick consume an
	## event, clear a book or advance the index.
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var refused := _standing_tick()
	var twin := refused.solver
	var stub := StubLiquidSolver.new()
	stub.why = LOST_LINE
	refused.solver = stub
	refused.run_tick()
	refused.solver = twin
	var before := _standing(refused)
	refused.run_tick()
	var changed := _changed(before, _standing(refused))
	var at_timings := changed.find("timings")
	if at_timings >= 0:
		changed.remove_at(at_timings)
	var straight := _standing_tick()
	straight.run_tick()
	var silent := true
	for line in refused.messages:
		if line.contains("did not run"):
			silent = false
	OS.remove_logger(counter)
	var figures: Array[int] = [refused.tick_index, refused.pending.size(), refused.inputs.size() - int(before["inputs"]), 1 if refused.heat.burner_on else 0]
	var ok := (changed == MUST_CHANGE and figures == [TICK + 1, 2, 2, 1] and silent and refused.state_hash() == straight.state_hash()
		and refused.world.state_hash() == straight.world.state_hash() and counter.count() == 0)
	var msg := "expected the tick run behind a refusal to change %s, [tick_index, events queued, events logged by it, the burner] = [4, 2, 2, 1], no message that it did not run, the state hash of the same scene run with no refusal and nothing logged; got changed %s, %s, silent %s, hashes %d and %d, logged %s" % [
		str(MUST_CHANGE), str(changed), str(figures), str(silent), refused.state_hash(), straight.state_hash(), str(counter.logged().slice(0, 3))]
	return H.result("lost_tick_runs_once_its_solver_can_be_used", ok, msg)


static func _test_twin_is_never_lost() -> Dictionary:
	## The interface's two answers on the twin (ruling R140). lost() is ""
	## always: the twin reads no device. unusable() is "" for a twin that
	## holds a state, and for one that holds none "the solver is not set
	## up", with the table's fault behind it when a setup refused the
	## table (the fault is laid by name here, no setup is made on a bad
	## table: that path is an error, the integration test's). A twin never
	## set up, one set up, the golden scene's after its ticks, and a twin
	## with a fault laid: ["", "the solver is not set up"], ["", ""], ["",
	## ""], ["", "the solver is not set up: its substance table was
	## refused: a fault"]. Break: answer the fault for a twin that holds a
	## state, or let a twin without one say it can be used.
	var bare := LiquidTwinSolver.new()
	var fresh := LiquidTwinSolver.new()
	fresh.setup(4, 4, L.props(), 42)
	var run := _standing_tick().solver
	var faulted := LiquidTwinSolver.new()
	faulted.set("_table_fault", "a fault")
	var got := [[bare.lost(), bare.unusable()], [fresh.lost(), fresh.unusable()], [run.lost(), run.unusable()],
		[faulted.lost(), faulted.unusable()]]
	var expected := [["", "the solver is not set up"], ["", ""], ["", ""],
		["", "the solver is not set up: its substance table was refused: a fault"]]
	var ok := got == expected
	var msg := "expected [lost, unusable] of a twin never set up, one set up, one after ticks and one with a fault laid = %s; got %s" % [
		str(expected), str(got)]
	return H.result("lost_twin_is_never_lost", ok, msg)


static func _pool_tick(solver: LiquidTwinSolver) -> CellTick:
	## A CellTick over an open 4x4 world (no wall, no sky, air ONE at
	## ambient in all sixteen cells: 256 slots) with a bare vessel and the
	## solver given, set up on it at the seed 42 with LAID = 254 water
	## particles of DROP at rest laid, sixteen in each of cells 0 to 14 and
	## fourteen in cell 15: two slots free, and no cell above MERGE_ABOVE.
	var w := CellWorld.new(4, 4)
	var p := L.props()
	H.fill_air(w, p)
	solver.setup(4, 4, p, 42)
	solver.set_obstacles(w.mask)
	for cell in range(16):
		for _k in range(LAID - 240 if cell == 15 else 16):
			L.add(solver.state, (cell % 4) * POS_ONE + POS_ONE / 2, (cell / 4 + 1) * POS_ONE - 1, 0, 0, H.WATER, KIND_LIQUID, DROP, 0)
	var t := CellTick.new(w, p, Vessel.new())
	t.solver = solver
	return t


static func _boundary_with_paints(t: CellTick) -> void:
	## One boundary by hand: the build, then PAINTS requests of water as
	## liquid into cell 5, PAINT + k at the energy 30 + k for k from 0 to 9
	## (the canonical order is by amount: entry k is the request of PAINT +
	## k), then the apply.
	L.build(t)
	for k in range(PAINTS):
		t.world.spawn_requests.append({"cell": 5, "substance": H.WATER, "kind": KIND_LIQUID, "amount": PAINT + k, "energy": 30 + k})
	t.bridge.apply(t.solver, 0, CellTick.spigot_off())


static func _amounts(rows: Array[Dictionary]) -> Array[int]:
	## The amounts of spawn rows, in their order.
	var amounts: Array[int] = []
	for row in rows:
		amounts.append(int(row["amount"]))
	return amounts


static func _test_halted_apply_hands_the_waiting_rows_again() -> Dictionary:
	## What the bridge hands again behind an apply that ran not at all
	## (ruling R140; LiquidBridge's header), on the twin's words. The pool
	## tick (_pool_tick): 256 slots, 254 in use. One boundary: the build
	## (the readback counts 254), ten requests of 3000 to 3009, the apply.
	## 256 - 254 = 2 entries are sure of a slot and are not kept; the
	## entries 2 to 9 wait, 3002 to 3009, from the place 2; the ledger
	## books all ten, 10 * 3000 + 45 = 30_045.
	## The apply that runs (the twin's own): the spawn stage takes two, the
	## next build reads 2, hands the eight rows again and says "tick build:
	## the particle pool is full, 8 spawn(s) wait for room".
	## The apply that ran not at all (the halting twin, its count 0 as the
	## GPU solver reads the word a halted apply left): no particle changed
	## (254 still), and the next build reads 0, under the two that were
	## sure. Entries are taken in their order, so none of the eight that
	## waited was taken: all eight are handed again. The two before them
	## were kept nowhere: 3000 + 3001 = 6001 quanta that no book holds, and
	## the build says so, in the place of the pool's line: "tick build: the
	## solver's last apply took 0 spawn(s) where 2 were sure of a slot: it
	## did not run; 2 spawn(s) it was handed are in no book and lost, the 8
	## that waited are handed again". The rows handed again hold 8 * 3000 +
	## (2 + 3 + ... + 9 = 44) = 24_044, and 6001 + 24_044 = 30_045. Nothing
	## waits after either build, and nothing is logged by either boundary
	## (an ErrorCounter listens: a build that stopped on its assert would
	## log). Break: cut the waiting rows by a count under their first place
	## (0 - 2 = -2 from the end: the last two rows alone are handed again,
	## or the build stops on its assert), or say nothing of the two.
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var ran := _pool_tick(LiquidTwinSolver.new())
	_boundary_with_paints(ran)
	var ran_waiting := _amounts(ran.bridge.waiting)
	var ran_first := ran.bridge.waiting_first
	var ran_handed := int(ran.bridge.ledger.handed.get(H.WATER, 0))
	var ran_messages := L.build(ran)
	var halting := HaltingTwinSolver.new()
	var halted := _pool_tick(halting)
	halting.halt_next = true
	_boundary_with_paints(halted)
	var halted_waiting := _amounts(halted.bridge.waiting)
	var halted_live := halting.state.live
	var halted_messages := L.build(halted)
	OS.remove_logger(counter)
	var again := _amounts(halted.world.spawn_requests)
	var again_sum := 0
	for amount in again:
		again_sum += amount
	var figures: Array[int] = [ran_first, ran_handed, ran.bridge.readback.spawns_taken, ran.bridge.waiting.size(),
		halted.bridge.readback.spawns_taken, halted_live, again_sum, halted.bridge.waiting.size(), halted.bridge.waiting_first]
	var pool_line := "tick build: the particle pool is full, 8 spawn(s) wait for room"
	var lost_line := "tick build: the solver's last apply took 0 spawn(s) where 2 were sure of a slot: it did not run; 2 spawn(s) it was handed are in no book and lost, the 8 that waited are handed again"
	var eight: Array[int] = [3002, 3003, 3004, 3005, 3006, 3007, 3008, 3009]
	var ok := (figures == [2, 30_045, 2, 0, 0, LAID, 24_044, 0, 0] and ran_waiting == eight and halted_waiting == eight
		and _amounts(ran.world.spawn_requests) == eight and again == eight
		and ran_messages == PackedStringArray([pool_line]) and halted_messages == PackedStringArray([lost_line])
		and 2 * PAINT + 1 + again_sum == ran_handed and counter.count() == 0)
	var msg := "expected the rows 3002 to 3009 waiting from the place 2 after both applies and handed again by both builds; the apply that ran: 30045 handed, a count of 2, `%s`; the apply that did not: a count of 0, 254 particles still, 24044 handed again, `%s`; nothing waiting after and nothing logged; got waiting %s and %s, requests %s and %s, [first, handed, count, waiting after; count, live, handed again, waiting after, first after] %s, messages %s and %s, logged %s" % [
		pool_line, lost_line, str(ran_waiting), str(halted_waiting), str(_amounts(ran.world.spawn_requests)), str(again), str(figures),
		str(ran_messages), str(halted_messages), str(counter.logged().slice(0, 3))]
	return H.result("lost_halted_apply_hands_the_waiting_rows_again", ok, msg)


static func _test_count_under_the_sure_entries() -> Dictionary:
	## The arithmetic of a count under the entries that were sure of a
	## slot (ruling R140): LiquidBridge.lost_before(taken, first), the
	## entries handed that no book holds, max(0, first - taken). Six sure
	## and none taken lose 6; six sure and four taken lose 2; six sure and
	## six taken, and seven, lose none (the apply ran; a count past the
	## first is the pool's own refusal); none sure and none taken lose
	## none. And the build's line of _hand_refused_again cuts the waiting
	## rows from max(0, taken - waiting_first) on, so a count under the
	## first place cuts none of them. Break: return first - taken unheld
	## (a count of seven "loses" -1), or slice by taken - waiting_first
	## unheld (a count of 0 against a first place of 6 slices from -6: the
	## last six rows, or all of fewer).
	var got: Array[int] = [LiquidBridge.lost_before(0, 6), LiquidBridge.lost_before(4, 6), LiquidBridge.lost_before(6, 6),
		LiquidBridge.lost_before(7, 6), LiquidBridge.lost_before(0, 0)]
	var text := FileAccess.get_file_as_string("res://src/cells/liquid_bridge.gd")
	var pattern: PackedStringArray = ["\\bwaiting\\.slice\\(maxi\\(0, taken - waiting_first\\)\\)"]
	var held := TestStaticGuards.findings(L.body_of(text, "func _hand_refused_again("), pattern, "_hand_refused_again").size()
	var ok := got == [6, 2, 0, 0, 0] and held == 1
	var msg := "expected lost_before of (0, 6), (4, 6), (6, 6), (7, 6), (0, 0) = [6, 2, 0, 0, 0] and one line of _hand_refused_again that slices the waiting rows from max(0, taken - waiting_first); got %s and %d" % [
		str(got), held]
	return H.result("lost_count_under_the_sure_entries", ok, msg)


static func _test_build_consumes_the_readback_taken() -> Dictionary:
	## The build is made on a readback that was taken for it (ruling R140:
	## the readback is the boundary's first act, the build its second):
	## LiquidBridge.take_readback notes that one was taken and the build
	## asserts the note and clears it, so that a build is never made twice
	## on one readback or on the one of the tick before. No run can trip
	## an assert, so the lines are read: take_readback's body holds the one
	## line that sets _taken, on the readback it was handed and not on a
	## null one (behind `if taken != null:`), and build's body the one line
	## that asserts it and the one that clears it. And the taking itself:
	## on a standing tick whose stub solver hands no readback the bridge's
	## readback is the object it held, and with the twin back it is another
	## (the tick's own, built anew). Break: drop the assert, or leave the
	## note standing behind a build.
	var text := FileAccess.get_file_as_string("res://src/cells/liquid_bridge.gd")
	var take := L.body_of(text, "func take_readback(")
	var build := L.body_of(text, "func build(")
	var set_pattern: PackedStringArray = ["^\\t\\t\\t_taken = true$"]
	var guard_pattern: PackedStringArray = ["^\\t\\tif taken != null:$"]
	var assert_pattern: PackedStringArray = ["^\\tassert\\(_taken, "]
	var clear_pattern: PackedStringArray = ["^\\t_taken = false$"]
	var lines: Array[int] = [TestStaticGuards.findings(take, set_pattern, "take_readback").size(), TestStaticGuards.findings(take, guard_pattern, "take_readback").size(),
		TestStaticGuards.findings(build, assert_pattern, "build").size(), TestStaticGuards.findings(build, clear_pattern, "build").size()]
	var t := _standing_tick()
	var twin := t.solver
	var held := t.bridge.readback.get_instance_id()
	var stub := StubLiquidSolver.new()
	t.solver = stub
	var refused := t.bridge.take_readback(stub)
	var kept := t.bridge.readback.get_instance_id() == held
	var taken := t.bridge.take_readback(twin)
	var other := t.bridge.readback.get_instance_id() != held
	var ok := lines == [1, 1, 1, 1] and refused == "the solver handed no readback" and kept and taken == "" and other
	var msg := "expected one line each that sets _taken behind `if taken != null:`, asserts it in the build and clears it there = [1, 1, 1, 1], a refusal `the solver handed no readback` that keeps the bridge's readback and a taking \"\" that replaces it; got %s, `%s`, kept %s, `%s`, another %s" % [
		str(lines), refused, str(kept), taken, str(other)]
	return H.result("lost_build_consumes_the_readback_taken", ok, msg)
