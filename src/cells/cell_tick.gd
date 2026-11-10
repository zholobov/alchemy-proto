class_name CellTick
extends RefCounted
## Runs one integer cell-world tick in spec 10.2 order under the exact
## arithmetic design (2026-10-20): the tick is a pure function of the state
## and the input events (P1), runs synchronously on the main thread (P4)
## and reads no clock, no engine random source and no float in its body
## (P8). Inputs are events stamped with the tick they belong to, paint
## events (matter into a cell) and burner events (the burner switch);
## run_tick applies the events of its own index at its start, so the passes
## see a world that changed only at the tick boundary, and logs each of
## them as the seed of the replay recorder. Nothing in here touches the
## scene tree: messages and timings are collected, not logged.
##
## With a liquid solver attached (solver, null by default) the tick is the
## boundary of the liquids design (2026-11-02, section 3; plan Task 13):
## the messages' clear, the world's begin, the bridge ledger's clear (the
## ledger is per tick, ruling R34: a tick's paint and spigot figures are
## its own), the inputs, then the bridge's build (step 2: the readback's
## merge enters the world, LiquidBridge.build), the sleep flags, heat,
## powder, gas and the handoff pass (step 3), then the bridge's apply
## (step 4: the edits, the spawn requests, the obstacle mask and the
## spigot state go to the solver, LiquidBridge.apply), so the state hash
## after run_tick is the design's hash point: the world after its passes,
## the solver after its edits and before any substep. The substeps of the
## tick then run through run_substeps between boundaries. Without a
## solver the tick is as it was: the bridge exists but is neither built
## nor applied, and the spawn requests are reported as having no taker.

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
## The spigot event of the tick for the apply (liquids design 6.7): the
## seven fields the solver's apply reads, off until plan Task 15 fills it
## from the tick's input events.
var pending_spigot: Dictionary = spigot_off()
## Ticks run so far, and the index of the next one; the powder pass reads it
## for its substep parity.
var tick_index := 0
## The run's seed, kept for the designs that will draw from
## FixedMath.hash32(run_seed, tick, cell, draw) (P2); nothing in this plan's
## passes is random, so no pass reads it yet.
var run_seed := 42
## Microseconds per pass from the last tick: sleep, heat, powder, gas,
## total, as integers (the display code divides for milliseconds), and
## with a solver attached bridge, the build plus the apply, and handoffs,
## the handoff pass.
var timings_us: Dictionary = {}
## Warnings produced by the last tick, for the game log.
var messages := PackedStringArray()
## Events queued by apply_inputs for ticks not yet run, in arrival order.
var pending: Array = []
## Every due event with its tick, in application order: paint events with
## the amount and the energy that entered (0 included: an event without
## room, or one a cell with no free slot refused) and applied_for, the
## _paint_applies figure at the event's turn: the first positive figure
## on a cell decided the blob's membership, a later event on the same
## cell logs its figure against the room the earlier add left. A refused add logs 0
## entered beside the figure that shaped the blob, so a recorder
## replaying by applied_for reproduces the run (the final review's ruling
## of 2026-11-01, closed 2026-11-02). Burner
## events carry their state. The replay record (P1): only events on wall
## cells or with an owner outside this plan are left out.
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
	## (LiquidTwinSolver.EVENT_KEYS) at its default.
	return {"on": false, "x_q": 0, "y_q": 0, "vel_x_q": 0, "vel_y_q": 0, "substance": 0, "rate_q": 0}


func apply_inputs(events: Array) -> void:
	## Queues events for the start of the tick whose index matches (P1): a
	## paint event {"tick": int, "type": "paint", "cell": int, "substance":
	## int, "amount": int, "owner": int} (an event without a type is a paint
	## event) or a burner event {"tick": int, "type": "burner", "on": bool}.
	## An event stamped with a tick already run is dropped at the next tick
	## with a message.
	pending.append_array(events)


func run_tick() -> void:
	## One tick: the world's begin, the bridge ledger's clear, this tick's
	## input events, the bridge's build when a solver is attached, the sleep
	## flags, heat, powder, gas, then with a solver the handoffs and the
	## bridge's apply; then the timings and the messages of the tick. The
	## same state and events give the same arrays.
	messages.clear()
	world.begin_tick()
	bridge.ledger.clear()
	_apply_due()
	var t0 := Time.get_ticks_usec()
	if solver != null:
		bridge.build(solver, sleep, messages)
	var t1 := Time.get_ticks_usec()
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
		bridge.apply(solver, tick_index, pending_spigot)
	var t7 := Time.get_ticks_usec()
	timings_us = {
		"sleep": t2 - t1,
		"heat": t3 - t2,
		"powder": t4 - t3,
		"gas": t5 - t4,
		"total": t7 - t0,
	}
	if solver != null:
		timings_us["bridge"] = (t1 - t0) + (t7 - t6)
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
	## substeps.
	if solver == null:
		return world.state_hash()
	return FixedMath.fnv1a64(world.state_hash(), solver.state_hash())


func _apply_due() -> void:
	## Applies the queued events of tick_index in arrival order and keeps
	## the later ones; events of a tick already run are dropped and counted
	## in a message. A burner event sets heat.burner_on and is logged. The
	## paint events on non-wall cells with a powder or gas owner are the
	## inputs of this plan; each is logged with the amount that entered, 0
	## included, and the figure it applied for (a refused add logs 0 beside
	## its figure, see inputs), so the log is the record of what entered the
	## tick (P1): the powder events that apply something
	## (_paint_applies > 0)
	## form one blob, ascending, whose gas the sandbox law displaces first
	## (_displace_blob_gas); then each event enters _paint_applies of its
	## substance with ambient_energy_of as the energy (matter arrives at
	## ambient) and marks its cell. An event on a wall cell or with another
	## owner is neither applied nor logged.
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
			"paint":
				if _is_input(e):
					_apply_paint(e)


func _type_of(e: Dictionary) -> String:
	## The event's type; an event without the field is a paint event, the
	## schema's original form.
	return String(e.get("type", "paint"))


func _is_input(e: Dictionary) -> bool:
	## Whether a paint event is an input of this plan: a non-wall cell with
	## a powder or gas owner.
	var cell: int = e["cell"]
	var own: int = e["owner"]
	return world.mask[cell] != CellWorld.MASK_WALL and (own == CellWorld.OWNER_POWDER or own == CellWorld.OWNER_GAS)


func _paint_applies(e: Dictionary) -> int:
	## The amount a paint input applies in the world as it stands: the
	## event's amount for gas, min(amount, room) for powder, never below 0.
	## Gas takes no room, so a powder event's figure is the same before and
	## after the blob's gas is displaced, and the figure logged decides the
	## blob on a replay as it did on the run. A cell without a free slot
	## refuses the add afterwards: nothing enters, the world counts the
	## overflow and the event is logged with 0 entered and this figure as
	## applied_for, the figure having shaped the blob. Taken at the event's
	## turn: a second powder event on the same cell in a tick forms its
	## figure against the room the first left, and logs that.
	var cell: int = e["cell"]
	var amount: int = e["amount"]
	if e["owner"] == CellWorld.OWNER_POWDER:
		return maxi(0, mini(amount, world.room(cell)))
	return maxi(0, amount)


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


func _displace_blob_gas(blob: PackedInt32Array) -> void:
	## The paint's displacement law over the blob (GasDisplacement.run: spec
	## 6.1, 6.4, ruling R23): every filled cell keeps its pore gas and every
	## open cell outside the blob is an exit.
	GasDisplacement.run(world, props, sleep, blob, true, func(_cell: int) -> bool: return true)
