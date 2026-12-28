class_name CellTick
extends RefCounted
## Runs one integer cell-world tick in spec 10.2 order under the exact
## arithmetic design (2026-10-20): the tick is a pure function of the state
## and the input events (P1), runs synchronously on the main thread (P4)
## and reads no clock, no engine random source and no float in its body
## (P8). Inputs are events stamped with the tick they belong to: paint
## events (matter into a cell), burner events (the burner switch) and,
## with a liquid solver attached, spigot events (the spigot's state);
## run_tick applies the events of its own index before its passes (first
## of all without a solver, after the bridge's build with one), so the
## passes see a world that changed only at the tick boundary, and logs
## each of them as the seed of the replay recorder. Nothing in here
## touches the scene tree: messages and timings are collected, not logged.
##
## With a liquid solver attached (solver, null by default) the tick is the
## boundary of the liquids design (2026-11-02, section 3; plan Tasks 13
## and 15): the messages' clear, the solver's readback taken (step 1,
## LiquidBridge.take_readback: the tick's first act, below), the world's
## begin, the bridge ledger's clear (the ledger is per tick, ruling R34:
## a tick's paint and spigot figures are its own), the bridge's build
## (step 2: the readback's merge enters the world, LiquidBridge.build),
## then the inputs, the sleep
## flags, heat, powder, gas and the handoff pass (step 3), then the
## bridge's apply (step 4: the edits, the spawn requests, the obstacle
## mask and the spigot state go to the solver, LiquidBridge.apply), so the
## state hash after run_tick is the design's hash point: the world after
## its passes, the solver after its edits and before any substep. The
## substeps of the tick then run through run_substeps between boundaries.
## A solver asleep hands back the readback it holds, and the bridge then
## makes no build where the build would be the identity, and neither the
## handoff pass's rest walk nor the apply's SET_ENERGY walk while the
## liquid rests (plan Task 22b of 2026-11-15; LiquidBridge's header and
## its _build_is_identity and rests have the conditions and the proofs):
## a pool nobody touches costs the tick's boundary a walk of the chunks'
## flags. The apply is handed the sleeper for that, and for the chunks
## whose obstacle mask can have changed. A tick run with no solver
## attached runs the inputs and the passes and steps the sleeper, and
## calls neither the build nor the apply: the sleeper's flags then no
## longer cover what was written since the bridge's last build, the
## bridge knows it by the sleeper's count of ticks (ChunkSleep.ticks),
## and the first tick with a solver again makes its build and forms its
## mask over every cell (the condition's clause 6; ruling R164).
## The build comes before the inputs (ruling R71): it exchanges the
## world's liquid for the solver's before anything else touches a cell,
## so the liquid's share it drops from a cell is the share the last apply
## gave the solver (nothing runs between an apply and the next build but
## the three clears), and an input acts on the merged world: its room is
## this tick's, and the apply's set_energy carries whatever it changed.
## With the inputs first, powder or gas painted into a cell that held
## liquid, or gas displaced into one, changed the cell between the apply
## and the build, the build dropped another share than the solver held,
## and the difference was energy no ledger booked. Without a solver the
## tick is as it was: the bridge exists but is neither built nor applied,
## the inputs come first as they always did, the spawn requests are
## reported as having no taker, and the two liquid inputs below are
## neither applied nor logged (ruling R45: a request with no taker would
## leave every book).
##
## A tick that does not run (ruling R140 of 2026-11-12). The readback is
## the tick's first act, before the world's begin, so that a tick whose
## solver hands none changes nothing. A solver hands none when it cannot
## be used (LiquidSolver.unusable: its setup refused its substance table,
## it has no device, a read of its device failed and it is lost, or the
## state it holds is out of the range its stages index by), or
## when a read fails in the readback's own call. The tick then does not
## run: the world, the bridge with its readback, its ledger and the rows
## that wait, the queued events and tick_index are as they were before
## the call, so the state hash and a save are too; the timings are the
## last tick's that ran; and messages holds one line, "tick N did not
## run: " and why, in the solver's words. Nothing is retried: the next
## call asks again, and a solver that is lost says so until a state is
## loaded into it. The substeps of such a tick do not run either: the
## solver refuses the call (run_substeps). Until the ruling the build
## took the readback behind the world's begin and read the width of
## whatever came back: a null readback stopped the tick in the middle,
## and the zeros a failed read of the device brought were built into the
## world as a pool with no liquid. Taking the readback first moves no
## result: the solver's readback reads nothing of the world, and the
## world's begin and the ledger's clear touch nothing of the solver.
## A tick that runs and loses its solver in its apply (a proof the apply
## or the mask's upload was refused, ruling R160; the liquids plan's final
## review) says so in its own messages: behind the bridge's apply the
## tick asks solver.unusable() once and, when it gives a reason, appends
## "tick N lost its solver in its apply: " and the reason. Nothing else
## of such a tick changes (its passes have run and the books are as they
## are); the next tick then does not run, as above, and says so again.
## TickMessageFilter stops the sandbox on either line.
##
## The liquid inputs (liquids design 6.7 and 7.3; plan Task 15; rulings
## R42 to R44 and R74). A spigot event replaces pending_spigot, the
## player's standing setting, with its seven fields, or with spigot_off()
## when one of them fails a check (_spigot_applies: the solver's spigot
## stage asserts where this checks), so a refused event still switches a
## running spigot off. At every tick, just before the apply, the tick
## forms from the setting the event it hands the solver: the same fields
## with the rate cut to the room of the nozzle's cell (_spigot_of_tick,
## ruling R74). The spigot delivers into room, as paint does, so no rate
## puts more than a cell's room into the grid in a tick and a full cell
## under the nozzle is handed nothing; and it delivers into the solver's
## particle pool, the rate cut again to the slots the pool is sure to
## have free, so no tick's substeps append past the pool (ruling R108 of
## 2026-11-11, plan Task 21a). Liquid paint enters nothing in the
## world: it is a spawn request at ambient, booked as the tick's paint in
## the bridge's ledger, which the apply hands the solver and the next
## tick's build returns through the merge, where the liquid displaces the
## cell's gas. Both inputs are logged, so the log replays the run; the
## spigot's figure of a tick is a function of the state and is not logged.

## The words between "tick N" and the reason in the line of a tick that
## lost its solver in its apply (the class header; TickMessageFilter
## reads them).
const LOST_IN_APPLY := " lost its solver in its apply: "

## The arrays every pass reads and writes.
var world: CellWorld
## Per-substance properties, indexed by substance id.
var props: CellProps
## Static mask and the cell lists the heat and gas passes take.
var vessel: Vessel
## Chunk activity flags; begin_tick() runs before the passes each tick.
var sleep: ChunkSleep
var heat := HeatPass.new()
var powder := PowderPass.new()
var gas := GasPass.new()
## The handoff pass between the gas pass and the bridge's apply (liquids
## design 7.5; plan Task 14): sediment rest, whose removes the apply
## sends, and erosion, whose spawn requests the apply hands to the solver.
var handoffs := HandoffPass.new()
## The liquid solver the bridge drives at the boundary, null until a scene
## or a test attaches one (the twin, LiquidTwinSolver, or the GPU solver).
var solver: LiquidSolver = null
## The bridge between the world and the solver, with its ledger; made with
## the tick, built and applied only while a solver is attached.
var bridge: LiquidBridge
## The spigot's standing setting (liquids design 6.7; rulings R42 and
## R74): exactly the seven fields the solver's apply reads, the keys of
## spigot_off(), as the player's last spigot event gave them. A level, not
## an edge: only a spigot event replaces it (_apply_spigot: the event's
## fields as received when it is applied, spigot_off() when it is refused)
## and it then stays as it is, tick after tick, until the next one. The
## tick hands the solver an event at every apply and the solver copies it
## each time; while the setting is on that event is not this dictionary
## but the event of the tick formed from it (_spigot_of_tick: the rate cut
## to the room of the nozzle's cell), which leaves the setting untouched.
## Nothing resets it at the end of a tick, and without a solver nothing
## writes it. The setting is state that neither state_hash nor the
## solver's save holds (ruling R74, 2026-11-10, plan Task 15): since the
## ruling the solver's spigot state is the tick's figure, not the
## setting, so a save of a run carries this dictionary beside the tick's
## other scalar state (exact P6), and two runs whose settings differ
## hash alike until their figures part.
var pending_spigot: Dictionary = spigot_off()
## Ticks run so far, and the index of the next one; the powder pass reads it
## for its substep parity.
var tick_index := 0
## The run's seed, kept for the designs that will draw from
## FixedMath.hash32(run_seed, tick, cell, draw) (P2); nothing in this plan's
## passes is random, so no pass reads it yet.
var run_seed := 42
## Microseconds per pass from the last tick that ran: sleep, heat, powder,
## gas, total, as integers (the display code divides for milliseconds),
## and with a solver attached bridge, the readback and the build plus the
## apply, and handoffs, the handoff pass. The inputs' time is in none of
## them, total included: total is the readback, the build, the sleep
## flags, the passes, the handoffs and the apply, as it was when the
## inputs came before the build and the build took the readback.
var timings_us: Dictionary = {}
## Warnings produced by the last tick, for the game log.
var messages := PackedStringArray()
## Events queued by apply_inputs for ticks not yet run, in arrival order.
var pending: Array = []
## Every due event that is an input, with its tick, in application order:
## the replay record (P1), which fed back through apply_inputs reproduces
## the run. Burner events carry their state. Powder and gas paint events
## carry the amount and the energy that entered (0 included: an event
## without room, or one a cell with no free slot refused) and applied_for,
## the _paint_applies figure at the event's turn: the first positive
## figure on a cell decided the blob's membership, a later event on the
## same cell logs its figure against the room the earlier add left. A
## refused add logs 0 entered beside the figure that shaped the blob, so a
## recorder replaying by applied_for reproduces the run (the final
## review's ruling of 2026-11-01, closed 2026-11-02). Liquid paint events
## carry the figure requested, as amount and as applied_for, and the
## request's energy, all 0 for an event that found no room (ruling R44).
## Spigot events carry their seven fields as received and "applied",
## whether the event passed _spigot_applies (ruling R43); apply_inputs
## ignores that key. Left out: a paint event on a wall cell, off the grid
## or of a substance outside the table (ruling R73); a paint event whose
## owner does not agree with its substance's phase, or is none of powder,
## gas and liquid (ruling R51); without a solver every liquid paint and
## every spigot event (ruling R45); and an event stamped with a tick
## already run, which is dropped.
var inputs: Array = []


func _init(p_world: CellWorld, p_props: CellProps, p_vessel: Vessel) -> void:
	## Binds the world, props and vessel; the sleep tracker starts awake and
	## the bridge is sized to the world.
	world = p_world
	props = p_props
	vessel = p_vessel
	sleep = ChunkSleep.new(world.width, world.height)
	bridge = LiquidBridge.new(world, props)


static func spigot_off() -> Dictionary:
	## A spigot event that is off, every field the solver's apply reads
	## (LiquidTwinSolver.EVENT_KEYS) at its default: what pending_spigot
	## holds before the first spigot event and after a refused one.
	return {"on": false, "x_q": 0, "y_q": 0, "vel_x_q": 0, "vel_y_q": 0, "substance": 0, "rate_q": 0}


func apply_inputs(events: Array) -> void:
	## Queues events for the start of the tick whose index matches (P1): a
	## paint event {"tick": int, "type": "paint", "cell": int, "substance":
	## int, "amount": int, "owner": int} (an event without a type is a paint
	## event; the owner is OWNER_POWDER, OWNER_GAS or, with a solver,
	## OWNER_LIQUID, the one the substance's phase gives), a burner event
	## {"tick": int, "type": "burner", "on": bool} or, with a solver, a
	## spigot event {"tick": int, "type": "spigot", "x_q": int, "y_q": int,
	## "vel_x_q": int, "vel_y_q": int, "substance": int, "rate_q": int, "on":
	## bool} (liquids design 6.7: the nozzle in POS_ONE, the aim in POS_ONE
	## per tick, the amount per tick in FRAC_ONE). The keys an entry of
	## inputs adds (energy, applied_for, applied) are ignored, so a log is
	## a list of events. An event stamped with a tick already run is
	## dropped at the next tick with a message.
	pending.append_array(events)


func run_tick() -> void:
	## One tick: with a solver attached its readback taken first (the
	## class header: a tick whose solver hands none does not run, changes
	## nothing and says why in messages); then the world's begin, the
	## bridge ledger's clear, the bridge's build on that readback, this
	## tick's input events (after the build, ruling R71: see the class
	## header), the sleep flags, heat, powder, gas, then with a solver the
	## handoffs and the bridge's apply, which is handed the spigot event of
	## the tick, formed just before it on the world as the passes left it
	## (_spigot_of_tick, ruling R74); then the timings and the messages of
	## the tick. Without a solver there is no readback and no build and
	## the inputs are the tick's first act, as before. Behind the apply the
	## solver is asked once whether it can still be used, and a reason is
	## the tick's message (the class header). The same state and
	## events give the same arrays. The time of the inputs is kept out of
	## every figure of timings_us: total is the readback's span and the
	## span from the build's start to the apply's end less the inputs'.
	messages.clear()
	var took := 0
	if solver != null:
		var began := Time.get_ticks_usec()
		var why := bridge.take_readback(solver)
		if why != "":
			messages.append("tick %d did not run: %s" % [tick_index, why])
			return
		took = Time.get_ticks_usec() - began
	world.begin_tick()
	bridge.ledger.clear()
	var t0 := Time.get_ticks_usec()
	if solver != null:
		bridge.build(sleep, messages)
	var t1 := Time.get_ticks_usec()
	_apply_due()
	var t_inputs := Time.get_ticks_usec()
	sleep.begin_tick()
	var t2 := Time.get_ticks_usec()
	heat.run(world, props, vessel.burner_cells, vessel.boundary_cells, sleep)
	var t3 := Time.get_ticks_usec()
	powder.run(world, props, sleep, tick_index)
	var t4 := Time.get_ticks_usec()
	gas.run(world, props, vessel.sky_cells, sleep)
	var t5 := Time.get_ticks_usec()
	if solver != null:
		handoffs.run(world, props, bridge, sleep)
	var t6 := Time.get_ticks_usec()
	if solver != null:
		bridge.apply(solver, tick_index, _spigot_of_tick(), sleep)
	var t7 := Time.get_ticks_usec()
	if solver != null:
		var lost_in_apply := solver.unusable()
		if lost_in_apply != "":
			messages.append("tick %d%s%s" % [tick_index, LOST_IN_APPLY, lost_in_apply])
	timings_us = {
		"sleep": t2 - t_inputs,
		"heat": t3 - t2,
		"powder": t4 - t3,
		"gas": t5 - t4,
		"total": took + (t7 - t0) - (t_inputs - t1),
	}
	if solver != null:
		timings_us["bridge"] = took + (t1 - t0) + (t7 - t6)
		timings_us["handoffs"] = t6 - t5
	if world.overflow_count > 0:
		messages.append("tick %d: %d portion overflows" % [tick_index, world.overflow_count])
	if solver == null and not world.spawn_requests.is_empty():
		messages.append("tick %d: %d spawn requests and no solver to take them" % [tick_index, world.spawn_requests.size()])
	tick_index += 1


func run_substeps(first: int = 0, count: int = LiquidConstants.SUBSTEPS_PER_TICK) -> void:
	## Runs the solver's substeps first to first + count - 1 of the tick
	## just applied (liquids design 3: the substeps between boundaries, two
	## per physics frame in the sandbox, all twelve at once in a test);
	## nothing without a solver.
	if solver != null:
		solver.run_substeps(first, count)


func state_hash() -> int:
	## The replay signature of the tick's state (exact P7, liquids design
	## 8): the world's state_hash folded with the solver's by
	## FixedMath.fnv1a64 when a solver is attached, the world's alone
	## otherwise; taken at the hash point, after run_tick and before the
	## substeps. The spawn entries the solver's particle pool may have
	## refused at the apply are state there, in neither the world nor the
	## solver, and are folded after the solver's hash
	## (LiquidBridge.fold_waiting, ruling R108); nothing is folded while
	## nothing waits, which is every tick whose pool is not near its bound.
	## Behind them the bridge's carried rows (escaped gas a full cell
	## refused at the build, in neither side either) are folded the same
	## way (LiquidBridge.fold_carried, after a mark that keeps the two
	## lists apart; the liquids plan's final review, I1, 2026-12-27);
	## nothing is folded while nothing is carried.
	## Over a solver that cannot hash (LiquidSolver.state_hash: one that
	## is lost, was refused its table or failed the read, each with its
	## error line; one with no device, in silence) the number is the
	## world's hash folded with 0, with what waits and with what is
	## carried: the signature of no state, equal from tick to tick while
	## the tick does not run and equal to no hash a solver that could be
	## read gives but by chance.
	## A caller that compares hashes asks solver.unusable() first (ruling
	## R154 (3) of 2026-11-15; what the sandbox shows of it is the plan's
	## Task 23).
	if solver == null:
		return world.state_hash()
	return bridge.fold_carried(bridge.fold_waiting(FixedMath.fnv1a64(world.state_hash(), solver.state_hash())))


func _apply_due() -> void:
	## Applies the queued events of tick_index in arrival order and keeps
	## the later ones; events of a tick already run are dropped and counted
	## in a message, whatever their type. With a solver attached the tick
	## calls this after the bridge's build (ruling R71), so the world the
	## events read and change is the merged one: the liquid the solver
	## holds now is in its cells. A burner event sets heat.burner_on and is
	## logged. A spigot event replaces pending_spigot and is logged
	## (_apply_spigot) when a solver is attached, and is neither applied
	## nor logged without one (ruling R45). The paint events that are
	## inputs (_is_input: a cell of the grid that is not a wall, a
	## substance of the table and an owner the substance's phase gives) are
	## each logged with the amount that entered, 0 included, and the figure
	## it applied for (a refused add logs 0 beside its figure, see inputs),
	## so the log is the record of what entered the tick (P1): the powder
	## events that apply something (_paint_applies > 0) form one blob,
	## ascending, whose gas the sandbox law displaces first
	## (_displace_blob_gas); then each powder or gas event enters
	## _paint_applies of its substance with ambient_energy_of as the energy
	## (matter arrives at ambient) and marks its cell (_apply_paint), while
	## a liquid event joins no blob and enters nothing: it becomes a spawn
	## request (_apply_liquid_paint). Any other paint event is neither
	## applied nor logged.
	var due: Array = []
	var later: Array = []
	var late := 0
	for e in pending:
		var tick: int = e["tick"]
		if tick == tick_index:
			due.append(e)
		elif tick > tick_index:
			later.append(e)
		else:
			late += 1
	pending = later
	if late > 0:
		messages.append("tick %d: %d input events for a tick already run, dropped" % [tick_index, late])
	if due.is_empty():
		return
	var blob := PackedInt32Array()
	for e in due:
		if _type_of(e) != "paint" or not _is_input(e) or e["owner"] != CellWorld.OWNER_POWDER:
			continue
		var cell: int = e["cell"]
		if _paint_applies(e) > 0 and not blob.has(cell):
			blob.append(cell)
	if not blob.is_empty():
		blob.sort()
		_displace_blob_gas(blob)
	for e in due:
		match _type_of(e):
			"burner":
				var on: bool = e["on"]
				heat.burner_on = on
				inputs.append({"tick": tick_index, "type": "burner", "on": on})
			"spigot":
				if solver != null:
					_apply_spigot(e)
			"paint":
				if _is_input(e):
					if e["owner"] == CellWorld.OWNER_LIQUID:
						_apply_liquid_paint(e)
					else:
						_apply_paint(e)


func _type_of(e: Dictionary) -> String:
	## The event's type; an event without the field is a paint event, the
	## schema's original form.
	return String(e.get("type", "paint"))


func _is_input(e: Dictionary) -> bool:
	## Whether a paint event is an input (rulings R44, R45, R51 and R73):
	## its cell is a cell of the grid, 0 <= cell < cell_count, and its
	## substance an id of the props' table above 0, both tested before the
	## mask and the phase are read, so an event from a damaged replay
	## raises nothing (a negative index would read an array from its end,
	## one past the end raises); its cell is not a wall; and its owner is
	## the one its substance's phase gives, OWNER_POWDER for a POWDER-phase
	## substance, OWNER_GAS for a GAS-phase one or, with a solver attached,
	## OWNER_LIQUID for a LIQUID-phase one. This is the entry rule of the
	## kind-from-phase
	## invariant (LiquidBridge.is_sediment, LiquidBridge.kind_agrees): the
	## world stores no kind and reads a liquid-owned portion's from its
	## substance's phase, and the passes that hand matter to the solver
	## take the kind from the owner, so matter enters under the owner its
	## phase gives; a liquid event's request is KIND_LIQUID for the same
	## reason. Any other pairing is no input, with or without a solver: a
	## solid under any owner, a liquid painted as powder, a body's owner.
	## Without a solver a liquid event is none either: its request would
	## have no taker.
	var cell: int = e["cell"]
	var sub: int = e["substance"]
	if cell < 0 or cell >= world.cell_count or sub <= 0 or sub >= props.size():
		return false
	if world.mask[cell] == CellWorld.MASK_WALL:
		return false
	var own: int = e["owner"]
	match own:
		CellWorld.OWNER_POWDER:
			return props.phase[sub] == SubstanceDef.Phase.POWDER
		CellWorld.OWNER_GAS:
			return props.phase[sub] == SubstanceDef.Phase.GAS
		CellWorld.OWNER_LIQUID:
			return solver != null and props.phase[sub] == SubstanceDef.Phase.LIQUID
	return false


func _paint_applies(e: Dictionary) -> int:
	## The amount a paint input applies in the world as it stands: the
	## event's amount for gas, min(amount, room) for powder and for liquid,
	## never below 0. Gas takes no room, so a powder event's figure is the
	## same before and after the blob's gas is displaced, and the figure
	## logged decides the blob on a replay as it did on the run. A cell
	## without a free slot refuses the add afterwards: nothing enters, the
	## world counts the overflow and the event is logged with 0 entered and
	## this figure as applied_for, the figure having shaped the blob. Taken
	## at the event's turn: a second powder event on the same cell in a tick
	## forms its figure against the room the first left, and logs that. A
	## liquid event's room is world.room(cell) less what the tick's earlier
	## requests ask of the cell (_requested; ruling R44: the liquid paints
	## before it in the tick and the entries the pool refused, which the
	## build handed again as requests of this tick, ruling R108). The room
	## the world shows is this tick's: the build has run (ruling R71), so
	## the liquid the solver holds now is in the cell, the paint of the
	## tick before included, and liquid painted into one cell tick after
	## tick is asked for one cell. What _requested still guards is two
	## events on one cell in one tick: the world does not change at a
	## liquid paint, so the room it shows does not shrink within the tick,
	## and the second would otherwise ask for it again. The figure is then
	## what the event requests. A powder event's figure does not count
	## those requests: the powder paint law is as it was.
	var cell: int = e["cell"]
	var amount: int = e["amount"]
	if e["owner"] == CellWorld.OWNER_POWDER:
		return maxi(0, mini(amount, world.room(cell)))
	if e["owner"] == CellWorld.OWNER_LIQUID:
		return maxi(0, mini(amount, world.room(cell) - _requested(cell)))
	return maxi(0, amount)


func _requested(cell: int) -> int:
	## FRAC_ONE scale: the sum of the amounts the spawn requests made so far
	## this tick ask of the cell. At the input those are the tick's earlier
	## liquid paints and the spawn entries the particle pool refused at the
	## last apply, which the build has just handed again as requests of
	## this tick (LiquidBridge._hand_refused_again; ruling R108):
	## begin_tick cleared the list and no pass has run.
	var total := 0
	for r in world.spawn_requests:
		if int(r["cell"]) == cell:
			total += int(r["amount"])
	return total


func _apply_paint(e: Dictionary) -> void:
	## Enters _paint_applies of the event's substance at ambient_energy_of,
	## marks the cell when something entered, and logs the event with the
	## amount and the energy that entered (both 0 when nothing did: no room,
	## or the add refused by a cell with no free slot) and applied_for, the
	## _paint_applies figure.
	var cell: int = e["cell"]
	var sub: int = e["substance"]
	var own: int = e["owner"]
	var applied_for := _paint_applies(e)
	var amount := applied_for
	var energy := 0
	if amount > 0:
		energy = world.ambient_energy_of(amount, sub, props)
		if world.add_with_energy(cell, sub, amount, own, energy) < 0:
			amount = 0
			energy = 0
		else:
			sleep.mark_cell(cell)
	inputs.append({"tick": tick_index, "type": "paint", "cell": cell, "substance": sub, "amount": amount, "owner": own,
		"energy": energy, "applied_for": applied_for})


func _apply_liquid_paint(e: Dictionary) -> void:
	## A liquid paint input (liquids design 7.3; ruling R44): the figure,
	## _paint_applies, becomes a spawn request {cell, substance, kind
	## KIND_LIQUID, amount, energy} at ambient_energy_of, as the powder
	## paint enters its matter, booked as the tick's paint in the bridge's
	## ledger (the tick cleared it before the inputs, ruling R34); the apply
	## hands the request to the solver and the next build returns it
	## through the merge, which is when the liquid displaces the cell's
	## gas. Nothing changes in the world here: no portion, no energy, no
	## displacement, no sleep mark. A figure of 0 appends and books nothing
	## (the spawn stage takes no empty request). The requests are left as
	## appended: the passes and the apply put the list in its canonical
	## order. The event is logged with the figure as its amount and as
	## applied_for and with the request's energy, all 0 when it found no
	## room.
	var cell: int = e["cell"]
	var sub: int = e["substance"]
	var figure := _paint_applies(e)
	var energy := 0
	if figure > 0:
		energy = world.ambient_energy_of(figure, sub, props)
		world.spawn_requests.append({
			"cell": cell, "substance": sub, "kind": LiquidConstants.KIND_LIQUID, "amount": figure, "energy": energy,
		})
		bridge.ledger.book_paint(sub, figure, energy)
	inputs.append({"tick": tick_index, "type": "paint", "cell": cell, "substance": sub, "amount": figure,
		"owner": CellWorld.OWNER_LIQUID, "energy": energy, "applied_for": figure})


func _apply_spigot(e: Dictionary) -> void:
	## A spigot input (liquids design 6.7; rulings R42 and R43): the event's
	## seven fields are read as received. When they pass _spigot_applies
	## they become pending_spigot, the standing setting from which every
	## tick forms the event it hands the solver (_spigot_of_tick, ruling
	## R74) until the next spigot event; otherwise pending_spigot becomes
	## spigot_off(), every field at its default, so no unchecked word
	## reaches the solver and a refused event still switches a running
	## spigot off. Either way the event is logged as received, with the
	## tick and with "applied": the log holds the setting, never a tick's
	## figure. A later spigot event of the same tick replaces this one, and
	## both are logged.
	var on: bool = e["on"]
	var x_q: int = e["x_q"]
	var y_q: int = e["y_q"]
	var vel_x_q: int = e["vel_x_q"]
	var vel_y_q: int = e["vel_y_q"]
	var sub: int = e["substance"]
	var rate_q: int = e["rate_q"]
	var received := {"on": on, "x_q": x_q, "y_q": y_q, "vel_x_q": vel_x_q, "vel_y_q": vel_y_q, "substance": sub,
		"rate_q": rate_q}
	var applied := _spigot_applies(received)
	pending_spigot = received if applied else spigot_off()
	inputs.append({"tick": tick_index, "type": "spigot", "x_q": x_q, "y_q": y_q, "vel_x_q": vel_x_q, "vel_y_q": vel_y_q,
		"substance": sub, "rate_q": rate_q, "on": on, "applied": applied})


func _spigot_applies(e: Dictionary) -> bool:
	## Whether a spigot event is applied (ruling R43): each word the
	## solver's spigot stage asserts is checked here, since that stage
	## asserts where this refuses. The nozzle is on the grid, 0 <= x_q <
	## width * POS_ONE and 0 <= y_q < height * POS_ONE, and its cell, (y_q
	## >> POS_SHIFT) * width + (x_q >> POS_SHIFT) (the positions are not
	## negative there, so the shifts floor), is not a wall. The substance is
	## an id of the props' table above 0 whose phase is LIQUID: the spigot
	## spawns KIND_LIQUID particles, and the world reads a liquid-owned
	## portion's kind from its substance's phase (_is_input's rule). The
	## rate is not negative and fits a signed word: a setting may ask for
	## any rate a word holds, and what a tick delivers of it is
	## _spigot_of_tick's (ruling R74). Each component of the aim lies from
	## -VEL_CAP_Q to VEL_CAP_Q, compared against both bounds: an absolute
	## value would pass -2^63, the one 64-bit word that is its own
	## negative, and the spigot stage would raise on it at every substep.
	## The on field is not read: an off event that passes is applied, off,
	## with the fields it came with.
	var x_q: int = e["x_q"]
	var y_q: int = e["y_q"]
	if x_q < 0 or x_q >= world.width * FixedMath.POS_ONE or y_q < 0 or y_q >= world.height * FixedMath.POS_ONE:
		return false
	if world.mask[_nozzle_cell(e)] == CellWorld.MASK_WALL:
		return false
	var sub: int = e["substance"]
	if sub <= 0 or sub >= props.size() or props.phase[sub] != SubstanceDef.Phase.LIQUID:
		return false
	var rate_q: int = e["rate_q"]
	if rate_q < 0 or not LiquidMath.fits_i32(rate_q):
		return false
	var vel_x_q: int = e["vel_x_q"]
	var vel_y_q: int = e["vel_y_q"]
	return (-LiquidConstants.VEL_CAP_Q <= vel_x_q and vel_x_q <= LiquidConstants.VEL_CAP_Q
		and -LiquidConstants.VEL_CAP_Q <= vel_y_q and vel_y_q <= LiquidConstants.VEL_CAP_Q)


func _nozzle_cell(e: Dictionary) -> int:
	## The cell of a spigot event's nozzle, (y_q >> POS_SHIFT) * width +
	## (x_q >> POS_SHIFT), for a nozzle on the grid (the positions are not
	## negative there, so the shifts floor).
	var x_q: int = e["x_q"]
	var y_q: int = e["y_q"]
	return (y_q >> FixedMath.POS_SHIFT) * world.width + (x_q >> FixedMath.POS_SHIFT)


func _spigot_of_tick() -> Dictionary:
	## The spigot event the tick hands the solver (rulings R74 and R108):
	## the spigot delivers into room, as paint does. A setting that is off
	## is handed as it is. A setting that is on is handed as a copy whose
	## rate_q is
	##   max(0, min(rate_q, world.room(nozzle) - _requested(nozzle)))
	## cut once more to the particle pool's room (further below), with
	## nozzle the cell of the setting's nozzle (_nozzle_cell), and 0
	## when that cell is an obstacle of the mask the apply is about to send
	## (LiquidBridge.is_obstacle: a wall, or settled powder at or above
	## POWDER_SOLID_Q). The figure is formed here, just before the apply,
	## on the world as the tick's passes and handoffs left it: the room is
	## the world's reading of the cell the apply's spawns will enter, and
	## _requested counts every request of the tick into the cell, paint,
	## traps and hand-offs alike. One thing the solver holds there is in
	## neither figure: a merge portion the build refused for want of a
	## slot, which stays in the solver's cell, booked as handed, and takes
	## no room in the world.
	## pending_spigot is not written: the setting is the player's and the
	## next tick forms its own figure from it, so a full cell is handed
	## nothing and the delivery returns with the room.
	##
	## The pool's room (ruling R108 of 2026-11-11, plan Task 21a). The
	## spigot delivers into the solver's particle pool as it does into the
	## cell: the figure is cut again to
	##   LiqSpigot.rate_within(bridge.pool_room())
	## the largest rate whose twelve substeps append no more particles
	## than the pool is sure to have free after the apply
	## (LiquidBridge.pool_room: the capacity less the slots the readback
	## counted, the tick's spawn entries and the splits' reserve, figures
	## both solvers give alike, the solver's own count after its apply
	## being the device's on the GPU). So the spigot's stage always finds
	## its slots, the twin's assert and the GPU solver's refusal of a call
	## past the pool are never reached by a tick, and a pool at its bound
	## is handed nothing until the boundary's merge or a removal frees
	## room. Under one particle a substep, twelve slots, the figure is 0.
	##
	## Bounds (D4). The figure is at most the cell's room, so at most
	## FRAC_ONE whatever the setting asks, up to the word's 2^31 - 1. The
	## solver's spigot amount sum of a tick is the figure. Its energy sum
	## is Σ ambient_energy_of(a_i) over the tick's particles, Σ a_i the
	## figure, each term floor(e_full * fine(a_i) / fine(ONE)) (LiqSpigot's
	## port of CellWorld.ambient_energy_of). With P = density_q *
	## heat_capacity_q:
	##   cap       = P >> 20                        FRAC: a full cell's thermal mass
	##   e_full    = (cap * T_AMBIENT_Q) >> 22      ENERGY: at most cap * T_AMBIENT_Q / 2^22
	##   fine(a)   = (a * P) >> 30                  at most a * P / 2^30
	##   fine(ONE) = P >> 10                        at least (P / 2^10) * (1 - 2^-10) when cap >= 1
	## (cap 0 gives no energy at all; cap >= 1 means P >= 2^20, so P / 2^10
	## is at least 2^10 and its floor loses under a 2^-10 part). A term is
	## then at most cap * T_AMBIENT_Q * a_i / (2^42 * (1 - 2^-10)). P is
	## under 2^42 for every substance a solver carries (exact design 4.3:
	## LiquidTableRange refuses a table that holds one at or past it where
	## the solver takes the table, and substance_energy_ceiling holds the
	## registry to it; rulings R65, R109 and R135 of 2026-11-12),
	## so cap is under 2^22 and a tick's sum under T_AMBIENT_Q * (1 + 2^-9)
	## = 19_239_552, under a hundredth of a signed word's 2^31. And the
	## spigot adds nothing past the room the tick's requests leave in the
	## nozzle's cell. The requests alone may pass that room, a hand-off
	## of sediment into a full cell for one; the figure is then 0.
	##
	## What the law does not bound is what the solver itself then piles
	## into a cell: liquid flows and a stream lands on a pool, and no law
	## caps what advection carries in (the settling design, 2026-11-23,
	## 7.4). The settle stage relieves a crowded cell by its compression
	## term and bounds what a pool keeps, not what arrives: at rest no cell
	## over a cell and a particle, except inside a region closed by
	## obstacles that holds more than its room (7.4; gate H4 gives such a
	## region its amendment 1's C14, its own verdict): odd:sealed, 25.5
	## cells of water in a sealed box of 24, rests with its fullest cell at
	## 1_184_192 quanta and 4 cells over
	## (tests/perf/liquids/settling/logs/amendment3/h9/odd.log). While a
	## pour runs, the bound read at every tick's end is its amendment 3's
	## C33, a gate: the probe's one-liquid pours are held at every tick's
	## end to 1_310_976 quanta (on the record 1_053_495 and 1_081_131);
	## water poured onto mercury reached 1_580_945 at a tick's end, which
	## the owner accepted on 2026-12-27 "as a known limit of this plan
	## (limit 51), with a gate so that it cannot grow unnoticed; a fix is
	## not part of this plan"; and the fills inside a tick are read by no
	## gate: more than a cell and a quarter arrives there, in that pour up
	## to 1_696_102 quanta at a mark of a tick under the flat law, the
	## largest over its worst ticks (C33's note of 2026-12-27;
	## tests/perf/liquids/settling/logs/amendment3/pour2_trace/README.md).
	## The settling probe's deep column of mercury held 3_315_788 at its
	## second tick, the fullest at a tick's end on the record of h9
	## (tests/perf/liquids/settling/logs/amendment3/readings/fullest.txt).
	## Under the laws before the settle stage 7.75 cells of water stood in
	## one cell under a stream of a cell a tick. What is stated is the
	## bound up to which the arithmetic of a liquid portion is exact,
	## CellWorld.PORTION_MAX_Q, 32 cells (rulings R65 and R135 of
	## 2026-11-12), and a portion above it is reported by the bridge's
	## build in the tick's messages, whole and with its books kept. The
	## boundary's merge adds no lump to that: it joins a crowded cell's
	## particles only up to the spawn amount, an eighth of a cell (rulings
	## R75 and R78), so a particle the spigot or the merge made carries at
	## most that much fill from cell to cell. A spigot left on over a pool
	## that does not come to rest is handed room again each time the pool's
	## motion empties the nozzle's cell; what the vessel cannot hold then
	## leaves the world through the sky row (ruling R76:
	## LiquidBridge.build).
	var on: bool = pending_spigot["on"]
	if not on:
		return pending_spigot
	var nozzle := _nozzle_cell(pending_spigot)
	var event := pending_spigot.duplicate()
	var rate := 0
	if not bridge.is_obstacle(nozzle):
		var asked: int = pending_spigot["rate_q"]
		rate = maxi(0, mini(asked, world.room(nozzle) - _requested(nozzle)))
		rate = mini(rate, LiqSpigot.rate_within(bridge.pool_room()))
	event["rate_q"] = rate
	return event


func _displace_blob_gas(blob: PackedInt32Array) -> void:
	## The paint's displacement law over the blob (GasDisplacement.run: spec
	## 6.1, 6.4, ruling R23): every filled cell keeps its pore gas and every
	## open cell outside the blob is an exit.
	GasDisplacement.run(world, props, sleep, blob, true, func(_cell: int) -> bool: return true)
