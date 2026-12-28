class_name TestLiquidLost
extends RefCounted
## Unit tests for a tick whose solver cannot be used and for what a
## solver's apply that ran not at all leaves the bridge (liquids design
## 2026-11-02, sections 3 and 7.3; ruling R140 of 2026-11-12, the safety
## item's part 2): CellTick.run_tick with a solver that hands no readback
## changes nothing and says so; the twin is never lost; and behind an
## apply that did not run the bridge hands every waiting spawn entry again
## and names the ones that are lost, whether or not a row waited (ruling
## R154 (6) of 2026-11-15); and a GPU solver with no device cannot be
## used and says so in silence. No device: the solvers here are the
## twin, a stub that cannot be used (StubLiquidSolver), a twin one of
## whose applies is told not to run (HaltingTwinSolver, the twin's words
## for the device's apply that a fault halted) and a GPU solver that was
## never set up. The device itself, a read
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
## The pool far from its bound (the source review's probe H4): 100 of the
## 256 slots in use, 156 free.
const LAID_FAR := 100
## The words of a stub that loses itself in its apply (why_behind_apply).
const LOST_IN_APPLY_LINE := "the solver is lost: in apply, the proof of the edits was refused"
const LOST_LINE := "the solver is lost: in readback, the read of 15200 words of `readback` brought 0 in its word 9 where 37 was chosen for this read (zeros: the device did not complete the read)"


static func run_tests() -> Array:
	return [
		_test_tick_without_a_readback_changes_nothing(),
		_test_tick_runs_once_its_solver_can_be_used(),
		_test_twin_is_never_lost(),
		_test_halted_apply_hands_the_waiting_rows_again(),
		_test_halted_apply_far_from_the_bound_says_the_loss(),
		_test_halted_apply_said_behind_a_load(),
		_test_count_under_the_sure_entries(),
		_test_build_consumes_the_readback_taken(),
		_test_stub_says_what_it_was_told(),
		_test_stub_hands_the_readbacks_laid(),
		_test_tick_says_a_solver_lost_in_its_apply(),
		_test_tick_over_a_solver_with_no_device(),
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
	## events and tick_index are as before the call, the bridge's save
	## with them and the state hash too wherever the solver answers its
	## own hash as it did before the call (the fourth case is the one
	## where it does not), and messages holds the one line "tick 3 did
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
	##     asks, takes, asks again and has the loss's words. Here one
	##     thing reads otherwise behind the call, and it is the solver's,
	##     not the tick's: the tick's hash folds the solver's hash, which
	##     was the solver's word before the loss and is 0, no hash, behind
	##     it (the stub answers as a lost solver does); the world's hash
	##     and every other reading are as they were.
	## In every case the tick's hash behind the call is the world's hash
	## folded with what the solver then answers, 0 from a solver that
	## cannot be read and the stub's word from one that hands null, with
	## what waits and with the carried row (CellTick.state_hash; the
	## carried rows folded since the liquids plan's final review, I1).
	## After each, nothing of _standing differs but that hash in the fourth
	## case, the timings included (the
	## tick that did not run kept none), and the stub was called for
	## nothing else: no apply, no mask (the calls are the tick's own: the
	## scene's reading asks the stub for its hash, which it counts since
	## the stub answers a hash as a solver does, and those are left out).
	## Then the tick's substeps are asked
	## for (run_substeps): the call is the solver's to refuse, the tick
	## hands it on and changes nothing. And nothing is logged through any
	## of it (an ErrorCounter listens): a tick that read the width of a
	## null readback, or a pass that ran with no build before it, would
	## log where it stopped. Break: take the readback behind the world's
	## begin (the spawn request is gone), build from a null readback (the
	## tick stops on it), or run the passes all the same.
	var refused_line := "the solver is not set up: its substance table was refused: Void (id 9): density_q 0 is not above 0 (a particle's buoyancy divides by it)"
	var cases: Array = [
		["lost", LOST_LINE, "", "tick 3 did not run: " + LOST_LINE, ["unusable"], [], 0],
		["refused", refused_line, "", "tick 3 did not run: " + refused_line, ["unusable"], [], 0],
		["null", "", "", "tick 3 did not run: the solver handed no readback", ["unusable", "readback", "unusable"], [], 77],
		["lost in the call", "", LOST_LINE, "tick 3 did not run: " + LOST_LINE, ["unusable", "readback", "unusable"], ["hash"], 0],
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
		var from := stub.calls.size()
		t.run_tick()
		var asked := stub.calls.slice(from)
		var after := _standing(t)
		var said := t.messages.duplicate()
		from = stub.calls.size()
		t.run_substeps()
		var behind := stub.calls.slice(from)
		var differing := _changed(before, after)
		var later := _changed(after, _standing(t))
		var calls: Array = row[4]
		var reads_otherwise: Array = row[5]
		var solver_word: int = row[6]
		var hash_behind := t.bridge.fold_carried(t.bridge.fold_waiting(FixedMath.fnv1a64(t.world.state_hash(), solver_word)))
		if (differing != PackedStringArray(reads_otherwise) or not later.is_empty() or int(after["hash"]) != hash_behind
				or said != PackedStringArray([String(row[3])]) or asked != PackedStringArray(calls) or behind != PackedStringArray(["run_substeps"])):
			wrong.append("%s: changed %s and then %s, hash %d against %d, messages %s, calls %s then %s" % [String(row[0]), str(differing), str(later),
				int(after["hash"]), hash_behind, str(said), str(asked), str(behind)])
	OS.remove_logger(counter)
	var ok := wrong.is_empty() and counter.count() == 0
	var msg := "expected, for a solver that is lost, one whose table was refused, one that hands null and one its readback loses, nothing of the standing tick changed by run_tick (but the tick's hash where the readback lost the solver: the solver's part of it reads 0 from then on) nor by run_substeps behind it, the hash behind the call the world's folded with the solver's answer, what waits and what is carried, the one message `tick 3 did not run: <why>`, the solver asked [unusable] or [unusable, readback, unusable] and then for the substeps alone, and nothing logged; got %d wrong: %s; logged %s" % [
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


static func _pool_tick(solver: LiquidTwinSolver, laid: int = LAID, drop: int = DROP) -> CellTick:
	## A CellTick over an open 4x4 world (no wall, no sky, air ONE at
	## ambient in all sixteen cells: 256 slots) with a bare vessel and the
	## solver given, set up on it at the seed 42 with `laid` water
	## particles of `drop` at rest laid, sixteen a cell from cell 0 on and
	## the rest in the cell behind the last full one: by default LAID =
	## 254, sixteen in each of cells 0 to 14 and fourteen in cell 15, two
	## slots free; with LAID_FAR = 100, sixteen in each of cells 0 to 5 and
	## four in cell 6. No cell is above MERGE_ABOVE. By default a drop is
	## DROP, a sliver under the size rule, which the suites here read on
	## the twin's own words; the windowed test_liquid_lost_read lays drops
	## that are no sliver (its POOL_AMOUNT, ruling R303 of the settling
	## plan's Task 17), so that an apply that runs mends none of them and
	## the device's count its fault line names stands.
	var w := CellWorld.new(4, 4)
	var p := L.props()
	H.fill_air(w, p)
	solver.setup(4, 4, p, 42)
	solver.set_obstacles(w.mask)
	for slot in range(laid):
		var cell := slot / 16
		L.add(solver.state, (cell % 4) * POS_ONE + POS_ONE / 2, (cell / 4 + 1) * POS_ONE - 1, 0, 0, H.WATER, KIND_LIQUID, drop, 0)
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


static func _test_halted_apply_far_from_the_bound_says_the_loss() -> Dictionary:
	## The loss of an apply that ran not at all is said whether or not a
	## row waited (ruling R154 (6) of 2026-11-15; the source review's Minor
	## 1 and its probe H4). Far from the pool's bound nothing waits, which
	## is every tick of the twelve scenes: the pool tick with LAID_FAR =
	## 100 of its 256 slots in use. One boundary: the build (the readback
	## counts 100), ten requests of 3000 to 3009, the apply. 256 - 100 =
	## 156 slots are free, so all ten entries are sure of one: none is
	## kept, nothing waits, the first place stays 0, and the ledger books
	## the ten, 10 * 3000 + 45 = 30_045.
	## The apply that runs (the twin's own): the next build reads a count
	## of 10 and says nothing.
	## The apply that ran not at all (the halting twin): 100 particles
	## still, and the next build reads 0 where ten were sure: "tick build:
	## the solver's last apply took 0 spawn(s) where 10 were sure of a
	## slot: it did not run; 10 spawn(s) it was handed are in no book and
	## lost, and none waited to be handed again". Until the ruling the
	## build returned before it looked at the count when no row waited,
	## and said nothing: the loss was loud by the solver's fault line
	## alone, which names no entry. No request is handed again and nothing
	## waits. The build behind that one (an apply that hands nothing in
	## between) says nothing: every apply sets the count of entries sure
	## of a slot anew, and that apply handed none.
	## And a load brings the count of its save and no other: a third pool,
	## its bridge's save taken before the boundary, the boundary made with
	## its apply told not to run, and the save loaded (LiquidBridge.load
	## takes the count the save holds, 0 here: no apply had been made): the
	## next build says nothing of an apply the load replaced. Nothing is
	## logged by any of it. (A save taken behind the halted apply holds its
	## count, and the build behind its load says the loss:
	## lost_halted_apply_said_behind_a_load.)
	## Break: return from the build before the count is read when no row
	## waits (the halted apply's ten are lost in silence), keep the count
	## of the apply before at an apply (the loss is said again behind an
	## apply that handed nothing), or keep it through a load (a loaded
	## tick says the loss of an apply it never made).
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var ran := _pool_tick(LiquidTwinSolver.new(), LAID_FAR)
	_boundary_with_paints(ran)
	var ran_figures: Array[int] = [ran.bridge.waiting.size(), ran.bridge.waiting_first, int(ran.bridge.ledger.handed.get(H.WATER, 0))]
	var ran_messages := L.build(ran)
	var ran_count := ran.bridge.readback.spawns_taken
	var halting := HaltingTwinSolver.new()
	var halted := _pool_tick(halting, LAID_FAR)
	halting.halt_next = true
	_boundary_with_paints(halted)
	var halted_figures: Array[int] = [halted.bridge.waiting.size(), halted.bridge.waiting_first, int(halted.bridge.ledger.handed.get(H.WATER, 0))]
	var halted_messages := L.build(halted)
	var halted_after: Array[int] = [halted.bridge.readback.spawns_taken, halting.state.live, halted.world.spawn_requests.size(), halted.bridge.waiting.size()]
	halted.bridge.apply(halting, 1, CellTick.spigot_off())
	var behind_messages := L.build(halted)
	var loading := HaltingTwinSolver.new()
	var loaded := _pool_tick(loading, LAID_FAR)
	var saved := loaded.bridge.save()
	loading.halt_next = true
	_boundary_with_paints(loaded)
	loaded.bridge.load(saved, loading)
	var loaded_messages := L.build(loaded)
	OS.remove_logger(counter)
	var lost_line := "tick build: the solver's last apply took 0 spawn(s) where 10 were sure of a slot: it did not run; 10 spawn(s) it was handed are in no book and lost, and none waited to be handed again"
	var ok := (ran_figures == [0, 0, 30_045] and ran_messages.is_empty() and ran_count == PAINTS
		and halted_figures == [0, 0, 30_045] and halted_messages == PackedStringArray([lost_line]) and halted_after == [0, LAID_FAR, 0, 0]
		and behind_messages.is_empty() and loaded_messages.is_empty() and counter.count() == 0)
	var msg := "expected, 100 of 256 slots in use and ten entries handed, nothing waiting from the place 0 and 30045 handed behind both applies; the apply that ran: a count of 10 and no message; the apply that did not: `%s`, then [count, live, requests handed again, waiting] = [0, 100, 0, 0], no message from the build behind it and none behind a load; nothing logged; got %s, %s and a count of %d; %s, %s, %s, then %s and %s; logged %s" % [
		lost_line, str(ran_figures), str(ran_messages), ran_count, str(halted_figures), str(halted_messages), str(halted_after),
		str(behind_messages), str(loaded_messages), str(counter.logged().slice(0, 3))]
	return H.result("lost_halted_apply_far_from_the_bound_says_the_loss", ok, msg)


static func _test_halted_apply_said_behind_a_load() -> Dictionary:
	## A run loaded from a save says what the run it was saved from says
	## (ruling R159 of 2026-11-15, the tests review's Minor 5 of the safety
	## item's part 2): the bridge's count of entries sure of a slot is in
	## its save. The pool far from its bound (_pool_tick with LAID_FAR =
	## 100 of 256 slots in use), on a halting twin, twice. One boundary
	## each: the build, ten requests of 3000 to 3009, the apply told not to
	## run. All ten entries were sure of a slot (156 free), so nothing
	## waits and waiting_first is 0; the twin reports a count of 0.
	## - The run that goes on: its next build says "tick build: the
	##   solver's last apply took 0 spawn(s) where 10 were sure of a slot:
	##   it did not run; 10 spawn(s) it was handed are in no book and lost,
	##   and none waited to be handed again".
	## - The run saved at that hash point and loaded (LiquidTestHelpers.
	##   loaded over a bare vessel: the world's copy, the solver's save,
	##   which holds the count of 0 taken, and the bridge's): the save
	##   holds "sure": 10 beside "waiting_first": 0, and the loaded tick's
	##   next build says the same line, entry for entry. Until the ruling
	##   the save held no count, the load took it from waiting_first, 0,
	##   and the loaded run said nothing: ten spawns gone in silence across
	##   a save.
	## And a save without the key, one made before the ruling, loads as
	## every save did: the same save with "sure" taken out, loaded into a
	## third bridge, leaves the count at its waiting_first, 0, and the
	## build behind it says nothing; with rows waiting the count is their
	## first place (a bridge loaded from {"waiting_first": 2, one waiting
	## row} holds 2). Nothing is logged by any of it. Break: leave the
	## count out of the save, or load it from waiting_first whatever the
	## save holds.
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var going := HaltingTwinSolver.new()
	var on := _pool_tick(going, LAID_FAR)
	going.halt_next = true
	_boundary_with_paints(on)
	var on_messages := L.build(on)
	var halting := HaltingTwinSolver.new()
	var saved_tick := _pool_tick(halting, LAID_FAR)
	halting.halt_next = true
	_boundary_with_paints(saved_tick)
	var save := saved_tick.bridge.save()
	var loaded := L.loaded(saved_tick, "", Vessel.new())
	var loaded_sure: int = loaded.bridge.get("_sure")
	var loaded_messages := L.build(loaded)
	var old_save := save.duplicate(true)
	old_save.erase("sure")
	var old := L.loaded(saved_tick, "bridge", Vessel.new())
	old.bridge.load(old_save, old.solver)
	var old_sure: int = old.bridge.get("_sure")
	var old_messages := L.build(old)
	var waited := L.loaded(saved_tick, "bridge", Vessel.new())
	waited.bridge.load({"carried_over": [], "waiting": [_row(3002, 32)], "waiting_first": 2}, waited.solver)
	var waited_sure: int = waited.bridge.get("_sure")
	OS.remove_logger(counter)
	var lost_line := "tick build: the solver's last apply took 0 spawn(s) where 10 were sure of a slot: it did not run; 10 spawn(s) it was handed are in no book and lost, and none waited to be handed again"
	var figures: Array[int] = [int(save.get("sure", -1)), int(save["waiting_first"]), loaded_sure, old_sure, waited_sure]
	var ok := (on_messages == PackedStringArray([lost_line]) and loaded_messages == on_messages and figures == [10, 0, 10, 0, 2]
		and old_messages.is_empty() and counter.count() == 0)
	var msg := "expected the run that goes on behind a halted apply far from the bound to say `%s`, the run loaded from a save taken at that hash point to say the same, [the save's sure, its waiting_first, the loaded bridge's count, that of a bridge loaded from the save without the key, that of one loaded from a save without the key whose row waits from the place 2] = [10, 0, 10, 0, 2], no message behind the load without the key and nothing logged; got %s and %s, %s, %s, logged %s" % [
		lost_line, str(on_messages), str(loaded_messages), str(figures), str(old_messages), str(counter.logged().slice(0, 3))]
	return H.result("lost_halted_apply_said_behind_a_load", ok, msg)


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


static func _test_stub_says_what_it_was_told() -> Dictionary:
	## The stub answers lost() and table_fault() as a solver does (the
	## tests review's Minor 11 of the safety item's part 2): each is the
	## part of unusable()'s text that names it, as on LiquidGpuSolver,
	## whose unusable() is "the solver is lost: " and lost(), or "the
	## solver is not set up: its substance table was refused: " and
	## table_fault(). Until the fix round the two answered members no test
	## set: a stub told it was lost said lost() == "", the opposite of the
	## solver it stands for, and neither call was counted. Three stubs:
	## told the loss's line (LOST_LINE), lost() is the line behind its
	## opening and table_fault() ""; told a refused table, table_fault()
	## is "Void (id 9): density_q 0 is not above 0" and lost() ""; told
	## nothing, both are "". Each answer is a call counted by its name, in
	## order, with unusable()'s: [lost, table_fault, unusable]. And the two
	## answers a solver that cannot be read refuses (the tests re-review's
	## Minor 6 of that item's fix round; ruling R154 (3)): state_hash() is
	## 0, which is no hash, and save() is empty, which is no save, from a
	## stub told it is lost and from one told its table was refused, as
	## LiquidGpuSolver answers both; a stub told nothing answers its
	## hash_word, 77, and an empty save (it holds no state to save). Both
	## calls are counted, [state_hash, save] behind the three. Until plan
	## Task 22b the stub answered 77 whatever it was told, and counted
	## neither: a tick over a lost stub hashed as no lost solver does.
	## The error line a production solver says with each refusal is not
	## the stub's to say (the unit suite prints no error line): it is held
	## on a device by tests/integration/liquids/test_liquid_lost_read.gd
	## and headless by test_liquid_table_refused.gd. Break:
	## answer "" for a stub told it is lost (a caller's test of lost()
	## written on the stub is told the opposite of production), or answer
	## the hash word from a stub told it is lost.
	var loss := "in readback, the read of 15200 words of `readback` brought 0 in its word 9 where 37 was chosen for this read (zeros: the device did not complete the read)"
	var fault := "Void (id 9): density_q 0 is not above 0"
	var told: Array[String] = [LOST_LINE, "the solver is not set up: its substance table was refused: " + fault, ""]
	var got: Array = []
	var refusals: Array = []
	var counted := true
	for why in told:
		var stub := StubLiquidSolver.new()
		stub.why = why
		got.append([stub.lost(), stub.table_fault(), stub.unusable()])
		refusals.append([stub.state_hash(), stub.save().size()])
		counted = counted and stub.calls == PackedStringArray(["lost", "table_fault", "unusable", "state_hash", "save"])
	var expected := [[loss, "", told[0]], ["", fault, told[1]], ["", "", ""]]
	var ok := (got == expected and refusals == [[0, 0], [0, 0], [77, 0]] and counted and LOST_LINE == StubLiquidSolver.LOST_OPENING + loss)
	var msg := "expected [lost, table_fault, unusable] of a stub told it is lost, told its table was refused and told nothing = %s, [state_hash, the save's size] of the three = [[0, 0], [0, 0], [77, 0]], each call counted by its name; got %s, %s, counted %s" % [
		str(expected), str(got), str(refusals), str(counted)]
	return H.result("lost_stub_says_what_it_was_told", ok, msg)


static func _laid_readback(w: CellWorld, cell: int, amount: int, energy: int) -> BridgeReadback:
	## A readback of the world's size with one merge slot, water as liquid
	## in `cell` (one particle of `amount` at `energy`), and flows: an
	## escaped entry of steam in the cell, 7 quanta at 3, and spigot sums
	## of 11 quanta of water at 5.
	var r := BridgeReadback.new()
	r.width = w.width
	r.height = w.height
	r.live = 1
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
	var at := cell * LiquidConstants.MERGE_SLOTS
	r.slot_substance[at] = H.WATER
	r.slot_kind[at] = KIND_LIQUID
	r.slot_count[at] = 1
	r.slot_amount[at] = amount
	r.slot_energy[at] = energy
	r.escaped_cell.append(cell)
	r.escaped_substance.append(H.STEAM)
	r.escaped_amount.append(7)
	r.escaped_energy.append(3)
	r.spigot_substance = H.WATER
	r.spigot_amount = 11
	r.spigot_energy = 5
	return r


static func _test_stub_hands_the_readbacks_laid() -> Dictionary:
	## The stub with readbacks laid (plan Task 22b: the solver of the
	## probe of the tick's CPU side, tests/perf/liquids/bridge_probe.gd)
	## promises of a readback what the twin does and no more. Told nothing,
	## it answers [lost, table_fault, unusable] as a healthy solver, three
	## empty texts. One readback laid (water ONE / 4 at 1000 in cell 5 of
	## an open 4x4 world, with an escaped entry and spigot sums): the first
	## call hands that object as laid, its flows on it ([1 escaped entry,
	## 11, 5]); the second and the third hand the same object, the held
	## readback, with its flows emptied ([0, 0, 0]) and its merge as laid
	## (R31: the twin's rule, LiquidTwinSolver.readback). Two laid: the
	## calls hand the first, the second, the first, each another object
	## than the call before handed, and each as laid, a built readback
	## with its flows. None laid: null, as before. A stub told it is lost
	## hands null whatever is laid. And a tick runs over it: the 4x4 world
	## under a CellTick whose solver is the stub with the one readback
	## laid: run_tick says nothing, tick_index is 1, the cell holds the
	## water as OWNER_LIQUID and the calls are [unusable, readback,
	## set_obstacles, apply, unusable]: the first apply's mask and the
	## apply, then the one question behind the apply (the liquids plan's
	## final review: the tick says a solver lost in its apply in that
	## tick), no substep. Break: hand the held readback with its flows left on it
	## (the bridge books the spigot's 11 quanta at every tick), or hand a
	## copy at each call (no readback is ever the held one).
	var w := CellWorld.new(4, 4)
	var p := L.props()
	H.fill_air(w, p)
	var healthy := StubLiquidSolver.new()
	var answers: Array[String] = [healthy.lost(), healthy.table_fault(), healthy.unusable()]
	var one := _laid_readback(w, 5, ONE / 4, 1000)
	healthy.laid = [one]
	var handed: Array = []
	var flows: Array = []
	for _call in range(3):
		var r := healthy.readback()
		handed.append(r == one)
		flows.append([r.escaped_cell.size(), r.spigot_amount, r.spigot_energy])
	var merge_kept := one.slot_amount[5 * LiquidConstants.MERGE_SLOTS] == ONE / 4 and one.slot_energy[5 * LiquidConstants.MERGE_SLOTS] == 1000
	var first := _laid_readback(w, 5, ONE / 4, 1000)
	var second := _laid_readback(w, 6, ONE / 8, 500)
	var two := StubLiquidSolver.new()
	two.laid = [first, second]
	var turns: Array = []
	for _call in range(3):
		var r := two.readback()
		turns.append([1 if r == first else 2, r.escaped_cell.size(), r.spigot_amount])
	var none := StubLiquidSolver.new().readback() == null
	var lost := StubLiquidSolver.new()
	lost.why = LOST_LINE
	lost.laid = [_laid_readback(w, 5, ONE / 4, 1000)]
	var refused := lost.readback() == null
	var t := CellTick.new(w, p, Vessel.new())
	var driven := StubLiquidSolver.new()
	driven.laid = [_laid_readback(w, 5, ONE / 4, 1000)]
	t.solver = driven
	t.run_tick()
	var ok := (answers == ["", "", ""] and handed == [true, true, true] and flows == [[1, 11, 5], [0, 0, 0], [0, 0, 0]] and merge_kept
		and turns == [[1, 1, 11], [2, 1, 11], [1, 1, 11]] and none and refused and t.messages.is_empty() and t.tick_index == 1
		and L.liquid_portions(w, 5) == [H.WATER, ONE / 4]
		and driven.calls == PackedStringArray(["unusable", "readback", "set_obstacles", "apply", "unusable"]))
	var msg := "expected a stub told nothing to answer [lost, table_fault, unusable] = three empty texts; one readback laid handed three times as the same object with [escaped entries, spigot amount, spigot energy] = [1, 11, 5] then [0, 0, 0] twice and its merge kept; two laid handed [1, 2, 1], each with its flows; none laid and a lost stub null; and a tick over the stub to say nothing, reach tick 1, hold [water, ONE / 4] in cell 5 and call [unusable, readback, set_obstacles, apply, unusable]; got %s, same object %s, flows %s, merge kept %s, turns %s, null %s and %s, messages %s, tick %d, portions %s, calls %s" % [
		str(answers), str(handed), str(flows), str(merge_kept), str(turns), str(none), str(refused), str(t.messages), t.tick_index,
		str(L.liquid_portions(w, 5)), str(driven.calls)]
	return H.result("lost_stub_hands_the_readbacks_laid", ok, msg)


static func _test_tick_says_a_solver_lost_in_its_apply() -> Dictionary:
	## Ruling R160 (carried Q1 and U3; the liquids plan's final review): a
	## tick that runs and loses its solver in its apply says so in its own
	## messages, not one tick late. Behind the bridge's apply the tick asks
	## unusable() once and appends "tick N" + CellTick.LOST_IN_APPLY + the
	## reason. The 4x4 world of the test above under a CellTick whose
	## solver is a stub with one readback laid, twice:
	##   - a stub that turns unusable inside its apply (why_behind_apply =
	##     LOST_IN_APPLY_LINE): the tick runs whole (tick_index 0 to 1,
	##     cell 5 holds the water laid, [water, ONE / 4]) and its messages
	##     are exactly ["tick 0 lost its solver in its apply: the solver is
	##     lost: in apply, the proof of the edits was refused"]; the calls
	##     are [unusable, readback, set_obstacles, apply, unusable]. The
	##     next tick does not run and says so ("tick 1 did not run: " and
	##     the same words), the stub asked [unusable] alone, tick_index
	##     still 1. And the sandbox's filter (TickMessageFilter) stops on
	##     the first tick's line, logging it with the stop line, and logs
	##     nothing of the second's: the sandbox stops driving the solver in
	##     the tick of the loss;
	##   - a stub that stays usable: the same tick says nothing and its
	##     calls are the same five (the question is asked at every tick
	##     that runs, and a solver that can be used answers "").
	## Break: leave the question out (the first tick says nothing, the
	## loss shows in the next tick's line alone), or ask it before the
	## apply (the stub has not lost itself yet: the first tick says
	## nothing).
	var w := CellWorld.new(4, 4)
	var p := L.props()
	H.fill_air(w, p)
	var t := CellTick.new(w, p, Vessel.new())
	var losing := StubLiquidSolver.new()
	losing.laid = [_laid_readback(w, 5, ONE / 4, 1000)]
	losing.why_behind_apply = LOST_IN_APPLY_LINE
	t.solver = losing
	t.run_tick()
	var said := t.messages.duplicate()
	var first_calls := losing.calls.duplicate()
	var first_index := t.tick_index
	var portions := L.liquid_portions(w, 5)
	var filter := TickMessageFilter.new()
	var logged := filter.lines_of(said, 0)
	var stopped_at_first := filter.stopped
	var from := losing.calls.size()
	t.run_tick()
	var next_said := t.messages.duplicate()
	var next_calls := losing.calls.slice(from)
	var next_logged := filter.lines_of(next_said, 100)
	var w2 := CellWorld.new(4, 4)
	H.fill_air(w2, p)
	var t2 := CellTick.new(w2, p, Vessel.new())
	var healthy := StubLiquidSolver.new()
	healthy.laid = [_laid_readback(w2, 5, ONE / 4, 1000)]
	t2.solver = healthy
	t2.run_tick()
	var five := PackedStringArray(["unusable", "readback", "set_obstacles", "apply", "unusable"])
	var line := "tick 0 lost its solver in its apply: " + LOST_IN_APPLY_LINE
	var ok := (said == PackedStringArray([line]) and first_calls == five and first_index == 1 and portions == [H.WATER, ONE / 4]
		and logged == PackedStringArray([line, TickMessageFilter.STOPPED_LINE]) and stopped_at_first
		and next_said == PackedStringArray(["tick 1 did not run: " + LOST_IN_APPLY_LINE]) and next_calls == PackedStringArray(["unusable"])
		and t.tick_index == 1 and next_logged.is_empty()
		and t2.messages.is_empty() and healthy.calls == five and t2.tick_index == 1)
	var msg := ("expected the losing stub's tick to say [%s], call %s, reach tick 1 with [water, ONE / 4] in cell 5, the filter "
		+ "to log the line and the stop line and stop; the next tick to say [tick 1 did not run: <the same words>], ask "
		+ "[unusable] alone, stay at 1 and log nothing; and the usable stub's tick to say nothing, call the same five and "
		+ "reach tick 1; got %s, calls %s, tick %d, portions %s, logged %s (stopped %s); then %s, calls %s, tick %d, logged "
		+ "%s; the usable one %s, calls %s, tick %d") % [
			line, str(five), str(said), str(first_calls), first_index, str(portions), str(logged), str(stopped_at_first),
			str(next_said), str(next_calls), t.tick_index, str(next_logged), str(t2.messages), str(healthy.calls), t2.tick_index]
	return H.result("lost_in_the_apply_said_in_its_tick", ok, msg)


static func _test_tick_over_a_solver_with_no_device() -> Dictionary:
	## The third of the reasons a solver cannot be used, on the real
	## solver and in silence (the tests review's Minor 8 of the safety
	## item's part 2): a LiquidGpuSolver with no device, which is the
	## headless run and the machine without a GPU. One never set up has
	## none whatever the run: unusable() is "the solver has no device",
	## lost() and table_fault() are "", and nothing is logged by asking.
	## The standing tick (_standing_tick) with that solver in the twin's
	## place, run twice: each time messages is the one line "tick 3 did
	## not run: the solver has no device", and nothing of the standing
	## scene differs after either (the world, the index, the events, the
	## requests, the waiting and the carried rows, the books, the burner,
	## the readback held, the bridge's save and the timings; the tick's
	## hash, which folds the 0 a solver with no device answers, is the
	## same number before and after); the substeps asked for behind it
	## change nothing; and nothing is logged through any of it (an
	## ErrorCounter listens): a solver without a device is no error, the
	## caller reports it by these words. Break: let unusable() answer ""
	## for a solver with no device (the tick takes a null readback and
	## says "the solver handed no readback", or stops on it).
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var bare := LiquidGpuSolver.new()
	var answers: Array[String] = [bare.unusable(), bare.lost(), bare.table_fault()]
	var t := _standing_tick()
	t.solver = bare
	var before := _standing(t)
	var said: Array[PackedStringArray] = []
	var differing := PackedStringArray()
	for _round in range(2):
		t.run_tick()
		said.append(t.messages.duplicate())
		differing.append_array(_changed(before, _standing(t)))
		t.run_substeps()
		differing.append_array(_changed(before, _standing(t)))
	OS.remove_logger(counter)
	var line := PackedStringArray(["tick 3 did not run: the solver has no device"])
	var ok := (answers == ["the solver has no device", "", ""] and said == [line, line] and differing.is_empty() and not bare.available()
		and counter.count() == 0)
	var msg := "expected [unusable, lost, table_fault] of a GPU solver never set up = [the solver has no device, , ], the standing tick over it to say %s at each of two calls and to change nothing, its substeps neither, and nothing logged; got %s, messages %s, changed %s, logged %s" % [
		str(line), str(answers), str(said), str(differing), str(counter.logged().slice(0, 3))]
	return H.result("lost_tick_over_a_solver_with_no_device", ok, msg)
