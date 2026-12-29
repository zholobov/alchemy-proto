class_name ReferenceGasAdvection
extends GasAdvection
## A test helper, not a suite (no test_ prefix): the gas advection with
## its listing and its rise in the form they had at the start of the
## pass-speed plan's second round (design 2026-12-28, section 15; form F2),
## the reference of advection_walks_are_the_reference_walks,
## advection_feeding_slot_is_as_it_was and advection_unwalked_origins_count
## (tests/unit/test_gas_advection.gd) and, made by ReferenceGasPass.run, of
## the soak's third tick (tests/unit/test_pass_speed_soak.gd,
## PassSpeedHelpers.set_references). The round wrote
## GasAdvection._list_columns and _rise_column each as one loop with the
## chunk test, the origin test, the tests _lift makes of the cell above
## and the clearing of a carry in place, with no result moved, and gave
## GasAdvection._feeding_slot an early return for what _lift rules out for
## every slot alike; this class is what "no result" is held against:
## _list_columns and _rise_column below are the round's-start text,
## statement for statement, with one name changed (the listing and
## _process_cell call _was_feeding_slot, the round's-start text of
## _feeding_slot, where that text called _feeding_slot), and call
## _process_cell, _walks and _is_origin, which left the product with that
## change and are kept here under their names. Everything else (run, the
## scratch's sizing, _advance, _exchange, _lift, _live, _set_carry) is the
## product's own. It adds no count and increments none: the walk the
## product counts in (unwalked_origins) is the listing, the one
## overridden, so a reference reads 0. A law of the pass that changes on
## purpose changes here too, or the differential says so. A gas pass of
## the round's start makes one where GasPass.run makes its advection
## (ReferenceGasPass.run).


func _list_columns(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep) -> void:
	## Lists, in ascending order, every column with an origin cell of a
	## walked chunk (_walks: active, or marked this tick by an earlier pass,
	## whose cells the gas pass's snapshot refreshed as well) holding a
	## rising portion (_feeding_slot from the field's caches). An origin
	## without one is at rest and its carry is cleared here, so a column off
	## the list holds no carry a substep would have cleared: the list is
	## exact for the tick. Rule W2's flags are sized to the world here
	## (width * chunks_y, again whenever that differs, so a second world of
	## another size is right) and cleared; a walked segment is flagged
	## listed, and live when an origin of it has a feeding slot.
	_columns_n = 0
	var segs := world.width * sleep.chunks_y
	if _seg_listed.size() != segs:
		_seg_listed.resize(segs)
		_seg_live.resize(segs)
	_seg_listed.fill(0)
	_seg_live.fill(0)
	for x in range(world.width):
		var listed := false
		var cx := x / CellWorld.CHUNK
		for cy in range(sleep.chunks_y):
			if not _walks(sleep, cy * sleep.chunks_x + cx):
				continue
			var seg := cy * world.width + x
			_seg_listed[seg] = 1
			var y1 := mini((cy + 1) * CellWorld.CHUNK, world.height)
			for y in range(cy * CellWorld.CHUNK, y1):
				var cell := y * world.width + x
				if not _is_origin(field, cell):
					continue
				if _was_feeding_slot(world, props, field, cell, cell - world.width if y > 0 else -1) >= 0:
					listed = true
					_seg_live[seg] = 1
				else:
					_set_carry(world, sleep, cell, -1, 0)
		if listed:
			_columns[_columns_n] = x
			_columns_n += 1


func _rise_column(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, x: int) -> void:
	## One column unit of a substep: its origin cells top-down, a chunk row
	## skipped whole while its chunk is neither active nor marked this tick
	## (_walks, read live: a parcel that entered a sleeping chunk in an
	## earlier substep marked it, so this substep walks it on), each stepped
	## toward the cell above (none on row 0). Rule W2 (pass_by_dead): a
	## segment the listing walked whose live flag is 0 is passed by and
	## counted in passed_segments; a segment the listing did not walk is
	## never passed by. A segment walked has its flag cleared first, and its
	## cells set it again as they are processed (_process_cell, _advance).
	var cx := x / CellWorld.CHUNK
	for cy in range(sleep.chunks_y):
		if not _walks(sleep, cy * sleep.chunks_x + cx):
			continue
		var seg := cy * world.width + x
		if pass_by_dead and _seg_listed[seg] == 1 and _seg_live[seg] == 0:
			passed_segments += 1
			continue
		_seg_live[seg] = 0
		var y1 := mini((cy + 1) * CellWorld.CHUNK, world.height)
		for y in range(cy * CellWorld.CHUNK, y1):
			var cell := y * world.width + x
			if _is_origin(field, cell):
				_process_cell(world, props, field, sleep, cell, cell - world.width if y > 0 else -1)


func _process_cell(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, cell: int,
		u: int) -> void:
	## One origin cell of a substep: the gas portion with the greatest lift
	## toward u (-1 on row 0; _feeding_slot) feeds the cell's carry by the
	## rule of _advance and exchanges when the carry reaches POS_ONE; its
	## cell-mates wait for a later substep. A cell without a rising portion
	## holds parcels at rest, which carry nothing: its carry is cleared. A
	## feeding cell keeps its segment live for the next substep (rule W2).
	var s := _was_feeding_slot(world, props, field, cell, u)
	if s < 0:
		_set_carry(world, sleep, cell, -1, 0)
		return
	_live(world, cell)
	var f := _lift(props, field, cell, world.substance[cell * CellWorld.SLOTS + s], u)
	_advance(world, props, field, sleep, cell, s, u, f)


static func _was_feeding_slot(world: CellWorld, props: CellProps, field: GasField, cell: int, u: int) -> int:
	## Slot of the gas portion of cell with the greatest lift toward u, the
	## lowest slot on a tie; -1 when no portion lifts (a lift under
	## LIFT_EPS_Q is 0; a zero-amount slot is empty, R3). The most buoyant
	## gas feeds the carry and rises first (the Task 10 ruling).
	var best := -1
	var best_f := 0
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] != CellWorld.OWNER_GAS or world.amount[i] <= 0:
			continue
		var f := _lift(props, field, cell, world.substance[i], u)
		if f > best_f:
			best = s
			best_f = f
	return best


static func _walks(sleep: ChunkSleep, chunk: int) -> bool:
	## Whether the pass walks the chunk: active this tick, or marked this
	## tick (sleep.changed, read live), a set an all-awake run visits as
	## well; a chunk neither active nor marked holds no origin with a lift or
	## a carry (every lift and carry change marks), so skipping it changes
	## nothing (P5). Reading the marks live keeps the units independent: the
	## cells a late mark adds to a substep are ones that would have done
	## nothing, so the order of units still does not matter.
	return sleep.active[chunk] == 1 or sleep.changed[chunk] == 1


static func _is_origin(field: GasField, cell: int) -> bool:
	## Whether the cell is an origin: free or pile by the field's cached
	## kind. Wall, closed and sky cells are never walked.
	var k := field.kind[cell]
	return k == GasField.KIND_FREE or k == GasField.KIND_PILE
