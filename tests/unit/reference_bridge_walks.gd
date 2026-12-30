class_name ReferenceBridgeWalks
extends LiquidBridge
## A test helper, not a suite (no test_ prefix): the liquid bridge with
## the two walks of its apply that cross the world and the walks of its
## build in the form they had at the start of the pass-speed plan's second
## round (design 2026-12-28, section 15; forms F5 and F1), the reference of
## bridge_apply_walks_are_the_reference_walks, bridge_shares_in_place_count,
## bridge_blob_is_the_reference_blob, bridge_blob_tested_count,
## bridge_build_walks_are_the_reference_walks and bridge_build_paths_count
## (tests/unit/test_bridge_walks.gd, with the scenes and their readers in
## tests/unit/bridge_walks.gd, tests/unit/bridge_blob_walks.gd and
## tests/unit/bridge_build_walks.gd) and of the soak's third tick
## (tests/unit/test_pass_speed_soak.gd, PassSpeedHelpers.set_references
## puts one in a tick's bridge's place when the tick has a solver). The
## round wrote LiquidBridge._displace with CellWorld.gas_quantity,
## CellWorld.room and LiquidBridge._closes written in one walk of a cell's
## slots and its merge slots, for a build whose readback has no overflow
## entry, and GasDisplacement.run by arrays (ReferenceGasDisplacement holds
## its round's-start text); _displace below is the round's-start text with
## the call of the displacement law naming ReferenceGasDisplacement.run.
## The round wrote LiquidBridge._form_set_energy with
## CellWorld.liquid_energy_share (liquid_fine_mass, energy_share,
## thermal_mass_fine, thermal_mass_fine_of) in the loop over a cell's
## slots for a cell that is no wall and holds no dissolved portion, the
## fine masses formed from the tables _fine_tables forms at the walk's
## head, and the walk of LiquidBridge._form_mask over the chunks written
## with is_obstacle (powder_amount, owner_amount) in its loop, the arrays
## of both read through locals taken once, with no result moved. And the
## round wrote step 3's loop of LiquidBridge.build with two direct entries
## in it (an open cell that holds no portion and whose merge slots each
## hold an amount above 0 and together no more than the portion's bound,
## which _enter_alone entered at the round's start; and an open cell that
## has a slot for each of its merge slots, entered in the words of
## _enter_slots, _take, _add_liquid, CellWorld.add_with_energy, _note_fill
## and _note_portion), and the walk of LiquidBridge._drop_and_list over the
## bridge's list with _drop_liquid's words in it for a cell that is no wall
## and holds no dissolved portion, counting the cells of each
## (entered_alone, entered_open, dropped_in_place). This class is what "no
## result" is held against: _form_set_energy, _form_mask, _displace, build
## and _drop_and_list below are the round's-start text, statement for
## statement (_displace but the one token above), and _enter_alone, which
## the round's-start build calls and the round took out of the bridge,
## stands here with that text. Everything else (the apply that calls the
## first two, is_obstacle, _closes, _drop_liquid, _enter_slots, _take,
## _add_liquid, _note_fill, _note_portion, _changed, the load, the save,
## _fine_tables, which only the product's walks call) is the product's
## own. It adds no count and increments none: the product counts
## shares_in_place in its _form_set_energy alone, blob_tested in its
## _displace alone, entered_alone and entered_open in its build alone
## (which sets the three of the build to 0 at its head) and
## dropped_in_place in its _drop_and_list alone, all overridden here, so a
## reference reads 0 in each behind every apply and every build. A law of
## the bridge that changes on purpose changes here too, or the
## differential says so. This is not ReferenceLiquidBridge
## (tests/unit/reference_liquid_bridge.gd), the bridge before plan Task
## 22b that the rest suite's third run uses.


func _form_set_energy() -> void:
	## The apply's SET_ENERGY edits (the class header): for every cell
	## that holds a liquid-owned portion, cells ascending, the figure
	## liquid_energy_share on the cell as it stands plus the energy of the
	## merge portions the build refused for it, queued when it differs
	## from the merge's energy for the cell or an amount edit touched the
	## cell this tick. The cells are _liquid_cells', those the tick's
	## build left liquid in: no other cell holds such a portion, and one
	## of them that lost its liquid since (sediment at rest) forms none.
	## A cell that holds nothing but undissolved liquid and is no wall
	## gives all of its energy as its share, or none when its portions
	## have no fine thermal mass (CellWorld.energy_share: the mass moved
	## is the cell's whole mass), which is read here without the walk of
	## the cell's portions that liquid_energy_share makes twice.
	assert(readback.slot_energy.size() == world.cell_count * 4, "LiquidBridge.apply: the merge's energy of a cell is summed over four slots below, and the readback holds another count a cell (MERGE_SLOTS)")
	_amount_edited.fill(0)
	for i in range(edits.size()):
		if edits.kind[i] != LiquidEdits.SET_ENERGY:
			_amount_edited[edits.cell[i]] = 1
	for cell in _liquid_cells:
		var base := cell * CellWorld.SLOTS
		var holds := false
		var alone := world.mask[cell] != CellWorld.MASK_WALL
		var massive := false
		for s in range(world.count[cell]):
			var i := base + s
			if world.owner[i] != CellWorld.OWNER_LIQUID:
				alone = false
				continue
			holds = true
			if world.solvent[i] != -1:
				alone = false
			elif alone and not massive and world.thermal_mass_fine_of(world.amount[i], world.substance[i], props) > 0:
				massive = true
		if not holds:
			continue
		var figure := _refused_energy[cell]
		if not alone:
			figure += world.liquid_energy_share(cell, props)
		elif massive:
			figure += world.energy[cell]
		var at := cell * LiquidConstants.MERGE_SLOTS
		if _amount_edited[cell] == 1 or figure != (readback.slot_energy[at] + readback.slot_energy[at + 1] + readback.slot_energy[at + 2]
				+ readback.slot_energy[at + 3]):
			edits.add_set_energy(cell, figure)


func _form_mask(sleep: ChunkSleep) -> bool:
	## The mask's rule, written once for the apply and the load:
	## is_obstacle over the world as it stands, into obstacle_mask; returns
	## whether an entry changed. With a sleeper, once a mask is uploaded,
	## the cells of the chunks that are active or marked changed alone
	## (plan Task 22b): a cell's entry is its wall, which never changes,
	## or its settled flag with its powder, and between two applies those
	## are written by the powder pass's settling, which walks the active
	## chunks, or by a writer that marks the cell (a paint, a grain's
	## move, the handoff pass's rest and erosion), whose chunk is then
	## active in the tick or marked changed at the apply. Else every cell:
	## the first apply, a load, a caller without a sleeper, and an apply
	## whose sleeper's flags do not cover what was written since the last
	## apply: the tick's build found the sleeper another or not one tick
	## on (_gapped: ticks were run with no solver attached, and a grain
	## may have settled in them), or the sleeper handed here is not that
	## build's in its tick (_flags_cover).
	var differs := false
	if sleep == null or not _mask_uploaded or _gapped or not _flags_cover(sleep):
		for cell in range(world.cell_count):
			var entry := 1 if is_obstacle(cell) else 0
			if obstacle_mask[cell] != entry:
				obstacle_mask[cell] = entry
				differs = true
		return differs
	for chunk in range(sleep.chunk_count):
		if sleep.active[chunk] == 0 and sleep.changed[chunk] == 0:
			continue
		var x0 := (chunk % sleep.chunks_x) * CellWorld.CHUNK
		var y0 := (chunk / sleep.chunks_x) * CellWorld.CHUNK
		for y in range(y0, mini(y0 + CellWorld.CHUNK, world.height)):
			for x in range(x0, mini(x0 + CellWorld.CHUNK, world.width)):
				var cell := y * world.width + x
				var entry := 1 if is_obstacle(cell) else 0
				if obstacle_mask[cell] != entry:
					obstacle_mask[cell] = entry
					differs = true
	return differs


func _displace(sleep: ChunkSleep, cells: PackedInt32Array) -> void:
	## Step 2: the blob, ascending, and the displacement law over it with
	## keep 0 and the exits the merge does not close. The blob's cells are
	## among `cells`, the cells of steps 2 and 3: the merge closes no cell
	## it does not name.
	## The round's-start text, statement for statement, but one token: the
	## call names ReferenceGasDisplacement.run, the displacement law's
	## round's-start text, where the round's start named
	## GasDisplacement.run (a static function, which no subclass can stand
	## in for), so that the build of a tick of references runs the law of
	## the round's start whole.
	var blob := PackedInt32Array()
	for cell in cells:
		if world.count[cell] != 0 and world.mask[cell] != CellWorld.MASK_WALL and world.gas_quantity(cell) > 0 and _closes(cell):
			blob.append(cell)
	if blob.is_empty():
		return
	ReferenceGasDisplacement.run(world, props, sleep, blob, false, func(c: int) -> bool: return not _closes(c))


func build(sleep: ChunkSleep, messages: PackedStringArray) -> void:
	## The build described above, on the readback just taken
	## (take_readback, asserted): the spawn entries the pool refused handed
	## again (ruling R108) and the handed books cleared; then, unless the
	## build is the identity (_build_is_identity: it is then not made, and
	## rested says so), the books, step 1 over the cells that hold liquid,
	## the displacement and step 3 over the cells that can differ
	## (_drop_and_list), with the marking; the refused portions are booked
	## once at the end. In step 3
	## a sky cell's merge portions leave the world, booked in the ledger's
	## sky figures with a remove queued for the tick's apply (ruling R76),
	## and step 2 passes a sky cell over. Last, one message when a portion
	## handed on stands above the portion's bound (rulings R65 and R135)
	## and one when an open cell's whole fill does (ruling R147); and what
	## the next build needs to know this one by: the readback, the cells
	## left liquid and whether a message of its own was said.
	assert(_taken, "LiquidBridge.build: no readback was taken for this build")
	_taken = false
	assert(readback.width == world.width and readback.height == world.height, "LiquidBridge.build: the readback is not the world's size")
	_built = true
	ledger.clear_handed()
	_hand_refused_again(messages)
	var identity := _build_is_identity(sleep)
	_gapped = (denied & 32) != 0
	_built_sleep = sleep
	_built_ticks = sleep.ticks
	rested = identity and not _never_rests
	if rested:
		builds_skipped += 1
		return
	builds_run += 1
	var said_from := messages.size()
	_refused_energy.fill(0)
	if readback.spigot_amount != 0 or readback.spigot_energy != 0:
		ledger.book_spigot(readback.spigot_substance, readback.spigot_amount, readback.spigot_energy)
	var carried := in_cell_order(carried_over)
	carried_over = []
	var refused: Array[Dictionary] = []
	_over_count = 0
	_over_amount = 0
	_fill_cell = -1
	_fill_count = 0
	_fill_largest = 0
	_slots_handed = 0
	_index_overflow()
	var cells := _drop_and_list(carried)
	assert(world.owner.find(CellWorld.OWNER_LIQUID) < 0, "LiquidBridge.build: a liquid-owned portion stands in a cell step 1 did not drop (the list of the cells that hold liquid is not complete)")
	_displace(sleep, cells)
	var escaped_at := 0
	var carried_at := 0
	var liquid := PackedInt32Array()
	for cell in cells:
		while carried_at < carried.size() and int(carried[carried_at]["cell"]) == cell:
			var e := carried[carried_at]
			_add_gas(cell, int(e["substance"]), int(e["amount"]), int(e["energy"]), refused, sleep, messages)
			carried_at += 1
		var entered := _enter_alone(cell, escaped_at, sleep)
		if entered < 0:
			_enter_slots(cell, refused, messages)
			escaped_at = _enter_escaped(cell, escaped_at, refused, sleep, messages)
			_enter_overflow(cell, refused, messages)
			world.compact(cell)
			if _changed(cell):
				sleep.mark_cell(cell)
			entered = 1 if _holds_liquid(cell) else 0
		if entered > 0:
			liquid.append(cell)
	assert(escaped_at == readback.escaped_cell.size(), "LiquidBridge.build: the escaped list is not cell-ascending")
	assert(_slots_handed == readback.slot_substance.size() - readback.slot_substance.count(0), "LiquidBridge.build: a merge slot is in use in a cell the build did not enter (a cell's slots are taken from its first on, by which the build finds the cell)")
	ledger.book_handed(refused)
	if _over_count > 0:
		messages.append("tick build: %d liquid portion(s) above the bound of %d quanta, the largest %d of %s (kind %d) in cell %d" % [
			_over_count, CellWorld.PORTION_MAX_Q, _over_amount, props.names[_over_substance], _over_kind, _over_cell])
	if _fill_count > 0:
		messages.append("tick build: %d cell(s) hold more liquid than the bound of %d quanta, every key together, the fullest %d in cell %d" % [
			_fill_count, CellWorld.PORTION_MAX_Q, _fill_largest, _fill_largest_cell])
	_liquid_cells = liquid
	_liquid_known = true
	_chunks_known = false
	_built_on = readback
	_said = messages.size() != said_from


func _drop_and_list(carried: Array[Dictionary]) -> PackedInt32Array:
	## Step 1 over the cells that hold liquid, and the cells of steps 2
	## and 3, ascending (the class header: the cells a build walks). The
	## cells of _liquid_cells are dropped (_drop_liquid), or, while the
	## bridge does not know the world's liquid, every cell that holds a
	## liquid-owned portion. Then the cells the build may enter something
	## in are listed with them: a cell whose first merge slot is in use
	## (one walk of the readback's first slots, a word a cell), the cells
	## of the overflow entries, of the escaped entries and of the carried
	## rows. For a cell step 1 did not drop the marking's scratch is laid
	## here, before the displacement can change the cell: its energy, and
	## no dropped portion.
	_build_number += 1
	var cells := PackedInt32Array()
	if _liquid_known:
		cells = _liquid_cells
		for cell in cells:
			_drop_liquid(cell)
			_listed[cell] = _build_number
	else:
		for cell in range(world.cell_count):
			if _holds_liquid(cell):
				_drop_liquid(cell)
				_listed[cell] = _build_number
				cells.append(cell)
	var named := PackedInt32Array()
	var at := 0
	for cell in range(world.cell_count):
		if readback.slot_substance[at] != 0 and _listed[cell] != _build_number:
			_listed[cell] = _build_number
			named.append(cell)
		at += LiquidConstants.MERGE_SLOTS
	for cell: int in _overflow_of:
		if _listed[cell] != _build_number:
			_listed[cell] = _build_number
			named.append(cell)
	for cell in readback.escaped_cell:
		if _listed[cell] != _build_number:
			_listed[cell] = _build_number
			named.append(cell)
	for e in carried:
		var cell: int = e["cell"]
		if _listed[cell] != _build_number:
			_listed[cell] = _build_number
			named.append(cell)
	if named.is_empty():
		return cells
	for cell in named:
		_energy_before[cell] = world.energy[cell]
		_dropped_n[cell] = 0
	cells.append_array(named)
	cells.sort()
	return cells


func _enter_alone(cell: int, escaped_at: int, sleep: ChunkSleep) -> int:
	## Step 3 on a cell that takes its merge slots and nothing else into
	## no portion of its own: an open cell (neither wall nor sky) that
	## holds no portion as step 3 reaches it, with no escaped entry (the
	## cursor's next entry is another cell's) and no overflow entry, whose
	## slots hold an amount above 0 each and no more than the portion's
	## bound together. Returns the liquid-owned portions the cell then
	## holds, or -1 when the cell is not such a one and nothing was done:
	## the build then enters it by the general functions. To the words of
	## those: each slot in slot order is a portion behind the ones before
	## it, or joins the earlier portion of its substance (add_portion's
	## rule), its kind asserted to agree with its substance's phase and
	## its energy added to the cell's; nothing can be refused (an empty
	## cell has a slot for each of four); no measure fires (a cell's fill
	## at or under the bound holds no portion above it); no slot is left
	## empty for the compaction; and the cell is marked when it changed,
	## which is read on the scratch directly where the portions stand as
	## they were dropped, in their order, and by _changed otherwise. The
	## words are add_portion's and add_with_energy's written a second
	## time; _drop_liquid says what holds the copy to them. The slots in
	## use are counted for the build's closing assert (_slots_handed).
	if world.count[cell] != 0 or world.mask[cell] != CellWorld.MASK_OPEN:
		return -1
	if escaped_at < readback.escaped_cell.size() and readback.escaped_cell[escaped_at] == cell:
		return -1
	if not _overflow_of.is_empty() and _overflow_of.has(cell):
		return -1
	var at := cell * LiquidConstants.MERGE_SLOTS
	var fill := 0
	var used := 0
	for k in range(LiquidConstants.MERGE_SLOTS):
		if readback.slot_substance[at + k] != 0:
			if readback.slot_amount[at + k] <= 0:
				return -1
			fill += readback.slot_amount[at + k]
			used += 1
	if fill > CellWorld.PORTION_MAX_Q:
		return -1
	_slots_handed += used
	var base := cell * CellWorld.SLOTS
	var n := 0
	var energy := world.energy[cell]
	for k in range(LiquidConstants.MERGE_SLOTS):
		var sub := readback.slot_substance[at + k]
		if sub == 0:
			continue
		assert(kind_agrees(props, sub, readback.slot_kind[at + k]),
			"LiquidBridge: a merge slot's kind disagrees with its substance's phase")
		var into := 0
		while into < n and world.substance[base + into] != sub:
			into += 1
		if into < n:
			world.amount[base + into] += readback.slot_amount[at + k]
		else:
			world.substance[base + n] = sub
			world.amount[base + n] = readback.slot_amount[at + k]
			world.owner[base + n] = CellWorld.OWNER_LIQUID
			world.solvent[base + n] = -1
			n += 1
		energy += readback.slot_energy[at + k]
	world.count[cell] = n
	world.energy[cell] = energy
	var changed := energy != _energy_before[cell] or n != _dropped_n[cell]
	if not changed:
		for k in range(n):
			if _dropped_sub[base + k] != world.substance[base + k] or _dropped_amt[base + k] != world.amount[base + k]:
				changed = _changed(cell)
				break
	if changed:
		sleep.mark_cell(cell)
	return n
