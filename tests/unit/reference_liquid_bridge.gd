class_name ReferenceLiquidBridge
extends LiquidBridge
## A test helper, not a suite (no test_ prefix): the liquid bridge with
## its build and its apply in the form they had before plan Task 22b
## (liquids design 2026-11-02, sections 3, 7.3 and 7.4; the bridge of
## commit e6d1eae), the reference of the differential tests of
## tests/unit/test_liquid_bridge_rest.gd. That task made the bridge build
## nothing where the build is the identity and walk the cells that can
## differ, with no result moved; this class is what "no result" is held
## against: a build that runs at every tick and walks every cell of the
## world in every step, an apply that walks every cell for its
## SET_ENERGY edits and forms the whole obstacle mask, and the spawn
## entries that wait formed by the whole expansion. Every function below
## is that commit's text, statement for statement, under its name with
## `_was` before it (the two the tick calls, build and apply, keep their
## names and override the bridge's; apply takes the sleeper the tick now
## hands it and reads nothing of it), so that nothing here runs a line
## of the bridge's new walks. What it shares with the bridge: the
## members, take_readback, _hand_refused_again, pool_room, fold_waiting,
## the save, is_obstacle and the static predicates, which the task did
## not touch, and the load, which forms the mask over every cell by the
## rule's one text (as the old load did) and forgets what a bridge of
## the new kind keeps of its last build, of which this class reads
## nothing. A law of the bridge that changes on purpose changes here
## too, or the differential says so.
## A CellTick takes one in its bridge's place before its first tick,
## with ReferenceHandoffPass in its handoff pass's place: the new handoff
## pass asks the bridge what this one does not keep.

## The mask the old apply forms before comparing it with the uploaded
## one (the bridge's own second array until the task).
var _was_mask_next := PackedInt32Array()


func _init(p_world: CellWorld, p_props: CellProps) -> void:
	super(p_world, p_props)
	_was_mask_next.resize(world.cell_count)


func build(sleep: ChunkSleep, messages: PackedStringArray) -> void:
	## The build described above, on the readback just taken
	## (take_readback, asserted): the spawn entries the pool refused handed
	## again (ruling R108), the books, step 1 over every cell, the
	## displacement, step 3 over every cell with the marking; the refused
	## portions are booked once at the end. In step 3
	## a sky cell's merge portions leave the world, booked in the ledger's
	## sky figures with a remove queued for the tick's apply (ruling R76),
	## and step 2 passes a sky cell over. Last, one message when a portion
	## handed on stands above the portion's bound (rulings R65 and R135)
	## and one when an open cell's whole fill does (ruling R147).
	assert(_taken, "LiquidBridge.build: no readback was taken for this build")
	_taken = false
	assert(readback.width == world.width and readback.height == world.height, "LiquidBridge.build: the readback is not the world's size")
	_built = true
	ledger.clear_handed()
	_hand_refused_again(messages)
	_refused_energy.fill(0)
	if readback.spigot_amount != 0 or readback.spigot_energy != 0:
		ledger.book_spigot(readback.spigot_substance, readback.spigot_amount, readback.spigot_energy)
	var carried := carried_over
	carried_over = []
	var refused: Array[Dictionary] = []
	_over_count = 0
	_over_amount = 0
	_fill_cell = -1
	_fill_count = 0
	_fill_largest = 0
	for cell in range(world.cell_count):
		_was_drop_liquid(cell)
	_was_displace(sleep)
	var escaped_at := 0
	for cell in range(world.cell_count):
		for e in carried:
			if int(e["cell"]) == cell:
				_was_add_gas(cell, int(e["substance"]), int(e["amount"]), int(e["energy"]), refused, sleep, messages)
		_was_enter_slots(cell, refused, messages)
		escaped_at = _was_enter_escaped(cell, escaped_at, refused, sleep, messages)
		_was_enter_overflow(cell, refused, messages)
		world.compact(cell)
		if _was_changed(cell):
			sleep.mark_cell(cell)
	assert(escaped_at == readback.escaped_cell.size(), "LiquidBridge.build: the escaped list is not cell-ascending")
	ledger.book_handed(refused)
	if _over_count > 0:
		messages.append("tick build: %d liquid portion(s) above the bound of %d quanta, the largest %d of %s (kind %d) in cell %d" % [
			_over_count, CellWorld.PORTION_MAX_Q, _over_amount, props.names[_over_substance], _over_kind, _over_cell])
	if _fill_count > 0:
		messages.append("tick build: %d cell(s) hold more liquid than the bound of %d quanta, every key together, the fullest %d in cell %d" % [
			_fill_count, CellWorld.PORTION_MAX_Q, _fill_largest, _fill_largest_cell])


func apply(solver: LiquidSolver, tick_index: int, spigot: Dictionary, _sleep: ChunkSleep = null) -> void:
	## The apply described above: the SET_ENERGY edits formed over the
	## queued ones, the edits sorted, the requests booked and handed, the
	## entries the pool may refuse kept (ruling R108), the mask, the
	## solver's apply, then the swap that keeps the batch as sent and
	## leaves the other object, cleared, as the queue.
	assert(_built, "LiquidBridge.apply: no build preceded the apply")
	_built = false
	_amount_edited.fill(0)
	for i in range(edits.size()):
		if edits.kind[i] != LiquidEdits.SET_ENERGY:
			_amount_edited[edits.cell[i]] = 1
	for cell in range(world.cell_count):
		if not _was_holds_liquid(cell):
			continue
		var figure := world.liquid_energy_share(cell, props) + _refused_energy[cell]
		if _amount_edited[cell] == 1 or figure != readback.cell_energy(cell):
			edits.add_set_energy(cell, figure)
	edits.sort()
	world.sort_spawn_requests()
	ledger.book_handed(world.spawn_requests)
	_was_keep_waiting()
	_was_upload_mask(solver)
	solver.apply(edits, world.spawn_requests, spigot, tick_index)
	var previous := sent
	sent = edits
	edits = previous
	edits.clear()


func _was_keep_waiting() -> void:
	## Keeps the entries of the sorted requests that the pool may refuse
	## (ruling R108; the class header): those from capacity - readback.live
	## on, held to the list, each as a request of its own (the entry
	## without its rank, which the next expansion gives it again). When
	## every entry is sure of a slot, far from the pool's bound, nothing is
	## formed and nothing waits. The entries are formed as far as the
	## capacity's place in the list and no further (ruling R137): what lies
	## behind it can be taken by no pool at this apply, and waits as the
	## rest of its request, a row a request (LiqSpawn.rest_of), so a
	## request of very many cells costs the pool's slots and no more. The
	## count of entries sure of a slot is kept either way (_sure), for the
	## next build's word on an apply that ran not at all.
	waiting = []
	waiting_first = 0
	var handed := LiqSpawn.entries_of(world.spawn_requests)
	var sure := clampi(_capacity - readback.live, 0, handed)
	_sure = sure
	if sure == handed:
		return
	var entries := LiqSpawn.expand(world.spawn_requests, _capacity)
	for k in range(sure, entries.size()):
		var entry := entries[k]
		waiting.append(_portion(int(entry["cell"]), int(entry["substance"]), int(entry["kind"]), int(entry["amount"]), int(entry["energy"])))
	for rest in LiqSpawn.rest_of(world.spawn_requests, _capacity):
		waiting.append(_portion(int(rest["cell"]), int(rest["substance"]), int(rest["kind"]), int(rest["amount"]), int(rest["energy"])))
	waiting_first = sure


func _was_holds_liquid(cell: int) -> bool:
	## Whether the cell holds an OWNER_LIQUID portion (room-taking or
	## dissolved: every one carries fine thermal mass in the share).
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		if world.owner[base + s] == CellWorld.OWNER_LIQUID:
			return true
	return false


func _was_upload_mask(solver: LiquidSolver) -> void:
	## The obstacle mask of design 6.8 rebuilt cell by cell (_form_mask)
	## and uploaded (_send_mask) when it differs from the one uploaded
	## last, or on the first apply.
	_was_form_mask()
	if _mask_uploaded and _was_mask_next == obstacle_mask:
		return
	_was_send_mask(solver)


func _was_form_mask() -> void:
	## The mask's rule, written once for the apply and the load: is_obstacle
	## over every cell of the world as it stands, into _was_mask_next.
	for cell in range(world.cell_count):
		_was_mask_next[cell] = 1 if is_obstacle(cell) else 0


func _was_send_mask(solver: LiquidSolver) -> void:
	## Makes the mask just formed the bridge's (the two arrays swap, S5:
	## none is made per tick), uploads it and notes that a mask is
	## uploaded.
	var previous := obstacle_mask
	obstacle_mask = _was_mask_next
	_was_mask_next = previous
	solver.set_obstacles(obstacle_mask)
	_mask_uploaded = true


func _was_drop_liquid(cell: int) -> void:
	## Step 1 on one cell, recording its energy and its room-taking liquid
	## portions for the marking: the share leaves, the OWNER_LIQUID amounts
	## are zeroed, the cell is compacted.
	_energy_before[cell] = world.energy[cell]
	var share := world.liquid_energy_share(cell, props)
	var base := cell * CellWorld.SLOTS
	var n := 0
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] != CellWorld.OWNER_LIQUID:
			continue
		if world.solvent[i] == -1:
			_dropped_sub[base + n] = world.substance[i]
			_dropped_amt[base + n] = world.amount[i]
			n += 1
		world.amount[i] = 0
	_dropped_n[cell] = n
	world.energy[cell] -= share
	world.compact(cell)


func _was_displace(sleep: ChunkSleep) -> void:
	## Step 2: the blob, ascending, and the displacement law over it with
	## keep 0 and the exits the merge does not close.
	var blob := PackedInt32Array()
	for cell in range(world.cell_count):
		if world.mask[cell] != CellWorld.MASK_WALL and world.gas_quantity(cell) > 0 and _was_closes(cell):
			blob.append(cell)
	if blob.is_empty():
		return
	GasDisplacement.run(world, props, sleep, blob, false, func(c: int) -> bool: return not _was_closes(c))


func _was_closes(cell: int) -> bool:
	## Whether the merge closes the cell, the gas pass's closed rule on the
	## merged content: the room after step 1 less the merge's room-taking
	## sum is 0 or less, and the merge's liquid and sediment reach
	## LIQ_MIN_Q. Never a sky cell (ruling R76): its merge portions leave
	## the world in step 3 and nothing enters it, so it joins no blob and
	## stays an exit.
	if world.mask[cell] == CellWorld.MASK_SKY:
		return false
	return world.room(cell) - _was_merge_room_taking(cell) <= 0 and _was_merge_liquid(cell) >= CellWorld.LIQ_MIN_Q


func _was_merge_room_taking(cell: int) -> int:
	## FRAC: the sum of the cell's merge slots of every kind and of its
	## overflow entries.
	var sum := 0
	for k in range(LiquidConstants.MERGE_SLOTS):
		var at := cell * LiquidConstants.MERGE_SLOTS + k
		if readback.slot_substance[at] != 0:
			sum += readback.slot_amount[at]
	for e in readback.overflow:
		if int(e["cell"]) == cell:
			sum += int(e["amount"])
	return sum


func _was_merge_liquid(cell: int) -> int:
	## FRAC: the liquid and sediment among them (cell_fill_liquid and the
	## overflow entries that are not of KIND_GAS).
	var sum := readback.cell_fill_liquid(cell)
	for e in readback.overflow:
		if int(e["cell"]) == cell and int(e["kind"]) != LiquidConstants.KIND_GAS:
			sum += int(e["amount"])
	return sum


func _was_enter_slots(cell: int, refused: Array[Dictionary], messages: PackedStringArray) -> void:
	## The cell's merge slots, in slot order, each handed on by _take: as
	## OWNER_LIQUID into the world, or out of it in a sky cell. Each slot's
	## kind agrees with its substance's phase (R51, kind_agrees): the world
	## stores no kind and reads it from the phase.
	for k in range(LiquidConstants.MERGE_SLOTS):
		var at := cell * LiquidConstants.MERGE_SLOTS + k
		var sub := readback.slot_substance[at]
		if sub != 0:
			assert(kind_agrees(props, sub, readback.slot_kind[at]),
				"LiquidBridge: a merge slot's kind disagrees with its substance's phase")
			_was_take(cell, sub, readback.slot_kind[at], readback.slot_amount[at], readback.slot_energy[at], refused, messages)


func _was_enter_escaped(cell: int, cursor: int, refused: Array[Dictionary], sleep: ChunkSleep, messages: PackedStringArray) -> int:
	## The cell's entries of the escaped list (cell ascending, so a cursor
	## walks it once), as OWNER_GAS; returns the cursor past them. Each is
	## of a gas-phase substance (R51): only a KIND_GAS particle escapes.
	var n := readback.escaped_cell.size()
	while cursor < n and readback.escaped_cell[cursor] == cell:
		assert(props.phase[readback.escaped_substance[cursor]] == SubstanceDef.Phase.GAS,
			"LiquidBridge: an escaped entry's substance is not of the gas phase")
		_was_add_gas(cell, readback.escaped_substance[cursor], readback.escaped_amount[cursor], readback.escaped_energy[cursor],
			refused, sleep, messages)
		cursor += 1
	return cursor


func _was_enter_overflow(cell: int, refused: Array[Dictionary], messages: PackedStringArray) -> void:
	## The readback's overflow entries for the cell, each logged and handed
	## on by _take as a merge slot is. Each entry's kind agrees with its
	## substance's phase (R51, kind_agrees), as a merge slot's does.
	for e in readback.overflow:
		if int(e["cell"]) != cell:
			continue
		assert(kind_agrees(props, int(e["substance"]), int(e["kind"])),
			"LiquidBridge: an overflow entry's kind disagrees with its substance's phase")
		messages.append("tick build: cell %d holds a fifth substance, raise MERGE_SLOTS" % cell)
		_was_take(cell, int(e["substance"]), int(e["kind"]), int(e["amount"]), int(e["energy"]), refused, messages)


func _was_take(cell: int, sub: int, kind: int, amount: int, energy: int, refused: Array[Dictionary],
		messages: PackedStringArray) -> void:
	## One merge portion of the cell, a slot's or an overflow entry's,
	## handed on: into the world as OWNER_LIQUID (_add_liquid), or, in a
	## sky cell, out of the world (_leave_by_sky, ruling R76). The one
	## place the two walks pass a portion through, so whatever enters an
	## open cell for a portion is what leaves a sky cell for it; and so
	## the one place a portion is measured against its bound
	## (_note_portion): by the cell's portion it joined where it entered,
	## by its own amount where it left or was refused; and the one place
	## an open cell's whole fill is summed (_note_fill).
	var figure := amount
	if world.mask[cell] == CellWorld.MASK_SKY:
		_was_leave_by_sky(cell, sub, kind, amount, energy)
	else:
		figure = _was_add_liquid(cell, sub, amount, energy, refused, messages)
		_was_note_fill(cell, amount)
	_was_note_portion(cell, sub, kind, figure, amount)


func _was_note_portion(cell: int, sub: int, kind: int, figure: int, added: int) -> void:
	## The portion's bound read on one merge portion handed on (rulings
	## R65 and R135; the class header's step 3): `figure` is the amount it
	## stands at, the cell's portion after `added` joined it or `added`
	## itself. Above CellWorld.PORTION_MAX_Q the portion is counted, once:
	## when this add took it across the bound (a later row of the same key
	## joins a portion already counted), and it is kept as the tick's
	## largest when it is strictly above the largest so far, so the first
	## met of equal ones stands. Nothing is changed in the world.
	if figure <= CellWorld.PORTION_MAX_Q:
		return
	if figure - added <= CellWorld.PORTION_MAX_Q:
		_over_count += 1
	if figure > _over_amount:
		_over_amount = figure
		_over_cell = cell
		_over_substance = sub
		_over_kind = kind


func _was_note_fill(cell: int, added: int) -> void:
	## An open cell's whole liquid fill read on one merge portion handed
	## on in it (ruling R147; the class header's step 3): `added` joins
	## the cell's sum, which starts anew when the cell is another than
	## the last one's (the build takes a cell's slots and overflow entries
	## together, cells ascending). A cell is counted once, when this
	## portion takes its sum across CellWorld.PORTION_MAX_Q, and its sum
	## is kept as the tick's largest when it is strictly above the
	## largest so far, so the first met of equal fills stands and a cell
	## that grows on takes its own figure with it. Nothing is changed in
	## the world.
	if cell != _fill_cell:
		_fill_cell = cell
		_fill = 0
	var before := _fill
	_fill += added
	if _fill <= CellWorld.PORTION_MAX_Q:
		return
	if before <= CellWorld.PORTION_MAX_Q:
		_fill_count += 1
	if _fill > _fill_largest:
		_fill_largest = _fill
		_fill_largest_cell = cell


func _was_leave_by_sky(cell: int, sub: int, kind: int, amount: int, energy: int) -> void:
	## One merge portion of a sky cell leaves the world (ruling R76): its
	## amount and its energy sum are booked in the ledger's sky figures
	## and its remove is queued for the tick's apply, which kills the
	## particles the merge described. The amount removed is the portion's
	## whole amount and the remove's total is the key's whole amount in
	## the cell (_merge_key_amount), the figure LiqApply's walk divides
	## by. The two are equal but for a key the merge reports in several
	## places, a slot and the particles logged apart for a third or a
	## later solute id: their removes then take the key's particles
	## between them, each its part of every particle that is left and
	## then its remainder in index order, and the last leaves none. No
	## SET_ENERGY follows: the cell holds no liquid-owned portion.
	ledger.book_sky(sub, amount, energy)
	edits.add_remove(cell, sub, kind, amount, _was_merge_key_amount(cell, sub, kind))


func _was_merge_key_amount(cell: int, sub: int, kind: int) -> int:
	## FRAC: everything the merge reports for the key (sub, kind) in the
	## cell: its slot's amount and the amounts of its overflow entries (a
	## fifth key's one entry, or the particles LiqMerge logs apart for a
	## third solute id beside their key's slot or entry). It is what the
	## solver's particles of that key in the cell hold.
	var sum := 0
	var at := readback.slot_index(cell, sub, kind)
	if at >= 0:
		sum += readback.slot_amount[at]
	for e in readback.overflow:
		if int(e["cell"]) == cell and int(e["substance"]) == sub and int(e["kind"]) == kind:
			sum += int(e["amount"])
	return sum


func _was_add_liquid(cell: int, sub: int, amount: int, energy: int, refused: Array[Dictionary], messages: PackedStringArray) -> int:
	## One merge portion as OWNER_LIQUID; a refused add is logged and
	## booked, its energy noted for the apply's figure (the solver keeps
	## the particles). Returns the amount the portion stands at: the
	## cell's liquid-owned portion of the substance after the add, which
	## an earlier row of the same key may have begun, or the merge
	## portion's own amount when the add was refused.
	var slot := world.add_with_energy(cell, sub, amount, CellWorld.OWNER_LIQUID, energy)
	if slot < 0:
		messages.append(_was_no_slot(cell, sub))
		refused.append(_portion(cell, sub, LiquidConstants.KIND_LIQUID, amount, energy))
		_refused_energy[cell] += energy
		return amount
	return world.amount[cell * CellWorld.SLOTS + slot]


func _was_add_gas(cell: int, sub: int, amount: int, energy: int, refused: Array[Dictionary], sleep: ChunkSleep,
		messages: PackedStringArray) -> void:
	## One escaped portion as OWNER_GAS, its cell marked; a refused add is
	## logged, booked and carried to the next build.
	if world.add_with_energy(cell, sub, amount, CellWorld.OWNER_GAS, energy) < 0:
		messages.append(_was_no_slot(cell, sub))
		var entry := _portion(cell, sub, LiquidConstants.KIND_GAS, amount, energy)
		refused.append(entry)
		carried_over.append(entry)
		return
	sleep.mark_cell(cell)


func _was_no_slot(cell: int, sub: int) -> String:
	## The message of a refused add.
	return "tick build: cell %d has no slot for %s" % [cell, props.names[sub]]


func _was_changed(cell: int) -> bool:
	## Whether step 1 and step 3 left the cell with another energy or
	## other room-taking liquid portions than it had: a different number of
	## them, or a dropped substance absent or at another amount (the
	## portions are keyed by substance, so this compares the two sets).
	if world.energy[cell] != _energy_before[cell]:
		return true
	var base := cell * CellWorld.SLOTS
	var liquid := 0
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] == CellWorld.OWNER_LIQUID and world.solvent[i] == -1:
			liquid += 1
	if liquid != _dropped_n[cell]:
		return true
	for k in range(_dropped_n[cell]):
		var s := world.find_portion(cell, _dropped_sub[base + k], CellWorld.OWNER_LIQUID)
		if s < 0 or world.amount[base + s] != _dropped_amt[base + k]:
			return true
	return false
