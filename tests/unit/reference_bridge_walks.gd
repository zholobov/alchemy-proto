class_name ReferenceBridgeWalks
extends LiquidBridge
## A test helper, not a suite (no test_ prefix): the liquid bridge with
## the two walks of its apply that cross the world in the form they had
## at the start of the pass-speed plan's second round (design
## 2026-12-28, section 15; form F5), the reference of
## bridge_apply_walks_are_the_reference_walks and
## bridge_shares_in_place_count (tests/unit/test_bridge_walks.gd, with the
## scenes and their readers in tests/unit/bridge_walks.gd) and of the
## soak's third tick (tests/unit/test_pass_speed_soak.gd,
## PassSpeedHelpers.set_references puts one in a tick's bridge's place
## when the tick has a solver). The round wrote
## LiquidBridge._form_set_energy with CellWorld.liquid_energy_share
## (liquid_fine_mass, energy_share, thermal_mass_fine,
## thermal_mass_fine_of) in the loop over a cell's slots for a cell that
## is no wall and holds no dissolved portion, the fine masses formed from
## the tables _fine_tables forms at the walk's head, and the walk of
## LiquidBridge._form_mask over the chunks written with is_obstacle
## (powder_amount, owner_amount) in its loop, the arrays of both read
## through locals taken once, with no result moved; this class is what
## "no result" is held against: _form_set_energy and _form_mask below are
## the round's-start text, statement for statement. Everything else (the
## build, the apply that calls the two, is_obstacle, the load, the save,
## _fine_tables, which only the product's _form_set_energy calls) is the
## product's own. It adds no count and increments none: the product
## counts shares_in_place in its _form_set_energy alone, the one
## overridden here, so a reference reads 0 behind every apply. A law of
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
