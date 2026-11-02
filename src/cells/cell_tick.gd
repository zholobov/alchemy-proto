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

## 4-neighbour offsets in the order up, down, left, right.
const NEIGHBOUR_DX: PackedInt32Array = [0, 0, -1, 1]
const NEIGHBOUR_DY: PackedInt32Array = [-1, 1, 0, 0]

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
## Ticks run so far, and the index of the next one; the powder pass reads it
## for its substep parity.
var tick_index := 0
## The run's seed, kept for the designs that will draw from
## FixedMath.hash32(run_seed, tick, cell, draw) (P2); nothing in this plan's
## passes is random, so no pass reads it yet.
var run_seed := 42
## Microseconds per pass from the last tick: sleep, heat, powder, gas,
## total, as integers (the display code divides for milliseconds).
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
	## Binds the world, props and vessel; the sleep tracker starts awake.
	world = p_world
	props = p_props
	vessel = p_vessel
	sleep = ChunkSleep.new(world.width, world.height)


func apply_inputs(events: Array) -> void:
	## Queues events for the start of the tick whose index matches (P1): a
	## paint event {"tick": int, "type": "paint", "cell": int, "substance":
	## int, "amount": int, "owner": int} (an event without a type is a paint
	## event) or a burner event {"tick": int, "type": "burner", "on": bool}.
	## An event stamped with a tick already run is dropped at the next tick
	## with a message.
	pending.append_array(events)


func run_tick() -> void:
	## One tick: the world's begin, this tick's input events, the sleep
	## flags, heat, powder, gas; then the timings and the messages of the
	## tick. The same state and events give the same arrays.
	messages.clear()
	world.begin_tick()
	_apply_due()
	var t0 := Time.get_ticks_usec()
	sleep.begin_tick()
	var t1 := Time.get_ticks_usec()
	heat.run(world, props, vessel.burner_cells, vessel.boundary_cells, sleep)
	var t2 := Time.get_ticks_usec()
	powder.run(world, props, sleep, tick_index)
	var t3 := Time.get_ticks_usec()
	gas.run(world, props, vessel.sky_cells, sleep)
	var t4 := Time.get_ticks_usec()
	timings_us = {
		"sleep": t1 - t0,
		"heat": t2 - t1,
		"powder": t3 - t2,
		"gas": t4 - t3,
		"total": t4 - t0,
	}
	if world.overflow_count > 0:
		messages.append("tick %d: %d portion overflows" % [tick_index, world.overflow_count])
	if not world.spawn_requests.is_empty():
		messages.append("tick %d: %d spawn requests and no solver to take them" % [tick_index, world.spawn_requests.size()])
	tick_index += 1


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
	## Pushes the blob's gas above its post-fill capacity out into the open
	## cells around it before the blob is filled, so a pour displaces
	## atmosphere instead of injecting it (spec 6.1, 6.4) and the filled
	## cells keep their pore gas (ruling R23). Each cell keeps
	##   keep   = mul_div(R_MIN_Q, tau, C)   FRAC, floor: the share its pore holds at the same pressure once full
	##   leaves = FRAC_ONE - keep            FRAC; a cell at or under R_MIN_Q of room keeps everything
	## of every gas portion, with tau and C = capacity_of the cell's values
	## before the fill. Each blob cell gets its exit distance (0 when it
	## touches an open cell outside the blob, else one more than its nearest
	## blob neighbour, by a breadth-first walk from the distance-0 cells);
	## the leaving gas then flows strictly downhill in that distance,
	## farthest cells first and cells ascending within a distance, each gas
	## portion in slot order giving
	##   share = ((amount * leaves) >> FRAC_SHIFT) / targets   FRAC, floor, the remainder staying (R1)
	## to each downhill neighbour (up, down, left, right) through
	## move_amount, which carries the energy by the fine chain (R2); a cell
	## the gas flows through keeps the same share of what passes. Gas in a
	## blob with no way out stays where it is. Every cell that gave or
	## received is marked; a cell that gave is compacted. The distances are
	## read by key only (P3).
	var distance := {}
	var frontier := PackedInt32Array()
	for cell in blob:
		for nb in _open_neighbours(cell):
			if not blob.has(nb):
				distance[cell] = 0
				frontier.append(cell)
				break
	var head := 0
	var farthest := 0
	while head < frontier.size():
		var cell := frontier[head]
		head += 1
		var next: int = distance[cell] + 1
		for nb in _open_neighbours(cell):
			if blob.has(nb) and not distance.has(nb):
				distance[nb] = next
				farthest = maxi(farthest, next)
				frontier.append(nb)
	for d in range(farthest, -1, -1):
		for cell in blob:
			if not distance.has(cell) or int(distance[cell]) != d:
				continue
			var targets := PackedInt32Array()
			for nb in _open_neighbours(cell):
				var downhill := (not blob.has(nb)) if d == 0 else (distance.has(nb) and int(distance[nb]) == d - 1)
				if downhill:
					targets.append(nb)
			if targets.is_empty():
				continue
			var keep := FixedMath.mul_div(CellWorld.R_MIN_Q, GasField.tau_of(world, cell, props), GasField.capacity_of(world, cell, props))
			var leaves := FixedMath.FRAC_ONE - keep
			if leaves <= 0:
				continue
			var moved := false
			for s in range(world.count[cell]):
				var i := cell * CellWorld.SLOTS + s
				if world.owner[i] != CellWorld.OWNER_GAS:
					continue
				var share := ((world.amount[i] * leaves) >> FixedMath.FRAC_SHIFT) / targets.size()
				if share <= 0:
					continue
				for nb in targets:
					if world.move_amount(cell, s, nb, share, props) >= 0:
						sleep.mark_cell(nb)
						moved = true
			if moved:
				sleep.mark_cell(cell)
				world.compact(cell)


func _open_neighbours(cell: int) -> PackedInt32Array:
	## In-bounds, non-wall 4-neighbours of a cell: up, down, left, right.
	var result := PackedInt32Array()
	var x := world.cell_x(cell)
	var y := world.cell_y(cell)
	for k in range(4):
		var nx := x + NEIGHBOUR_DX[k]
		var ny := y + NEIGHBOUR_DY[k]
		if world.in_bounds(nx, ny) and world.mask[world.idx(nx, ny)] != CellWorld.MASK_WALL:
			result.append(world.idx(nx, ny))
	return result
