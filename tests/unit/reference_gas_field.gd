class_name ReferenceGasField
extends GasField
## A test helper, not a suite (no test_ prefix): the gas field with its
## bodies' rebuild and its touched cells' refresh in the form they had at
## the start of the pass-speed plan's second round (design 2026-12-28,
## section 15; forms F6 and F7), the reference of
## gas_field_rebuild_is_the_reference_rebuild,
## gas_field_refresh_touched_is_the_reference and gas_field_form_counts
## (tests/unit/test_gas_field.gd, with the scenes, the observer and the
## readers in tests/unit/gas_field_walks.gd) and, made by
## ReferenceGasPass.run, of the soak's third tick
## (tests/unit/test_pass_speed_soak.gd, PassSpeedHelpers.set_references).
## The round wrote GasField.rebuild_bodies with the neighbour's scan in
## place in each of its four directions, the arrays read through locals
## taken once and the stack kept with its own top, and gave
## GasField.refresh_touched the list form (one GasField.refresh_list over
## the touched cells, then the stamps cleared), with no result moved; this
## class is what "no result" is held against: rebuild_bodies and
## refresh_touched below are the round's-start text, statement for
## statement, and rebuild_bodies calls _scan_neighbour, which left the
## product with that change and is kept here under its name. Everything
## else (the caches, refresh_cell, refresh_list, refresh_all, touch,
## begin_tick, the static laws) is the product's own; refresh_all calls
## the rebuild_bodies below. It adds no count and increments none:
## flood_cells and list_refreshed, which only the product's rebuild_bodies
## and refresh_touched write, read 0 behind every call here. A law of the
## field that changes on purpose changes here too, or the differential
## says so. A gas pass of the round's start makes one where GasPass.run
## makes its field (ReferenceGasPass.run).


func refresh_touched(world: CellWorld, props: CellProps) -> void:
	## Refreshes every listed cell in touch order and empties the list. A
	## refreshed cell may be touched again within the tick, so a pass that
	## refreshes between its steps sees every change.
	for cell in touched:
		refresh_cell(world, props, cell)
		_stamp[cell] = 0
	touched.clear()


func rebuild_bodies(world: CellWorld) -> void:
	## Relabels the bodies from the cached kinds (design 4.2): an iterative
	## flood fill (explicit stack, 4-neighbours right, down, left, up) from
	## every unlabelled free cell in ascending order, which also flags the
	## sky-adjacent members; then a counting pass lays each body's cells in
	## body_cells in ascending order and flags the bodies with a sky-adjacent
	## member. Clears kinds_changed.
	var w := world.width
	body_of.fill(-1)
	sky_adjacent.fill(0)
	body_count = 0
	var stack := PackedInt32Array()
	for origin in range(cell_count):
		if kind[origin] != KIND_FREE or body_of[origin] != -1:
			continue
		var b := body_count
		body_count += 1
		body_of[origin] = b
		stack.push_back(origin)
		while not stack.is_empty():
			var cell: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			var x := cell % w
			if x + 1 < w:
				_scan_neighbour(cell, cell + 1, b, stack)
			if cell + w < cell_count:
				_scan_neighbour(cell, cell + w, b, stack)
			if x > 0:
				_scan_neighbour(cell, cell - 1, b, stack)
			if cell >= w:
				_scan_neighbour(cell, cell - w, b, stack)
	body_start.resize(body_count)
	body_size.resize(body_count)
	body_size.fill(0)
	body_touches_sky.resize(body_count)
	body_touches_sky.fill(0)
	for cell in range(cell_count):
		var b := body_of[cell]
		if b < 0:
			continue
		body_size[b] += 1
		if sky_adjacent[cell] == 1:
			body_touches_sky[b] = 1
	var offset := 0
	for b in range(body_count):
		body_start[b] = offset
		offset += body_size[b]
	body_cells.resize(offset)
	var cursor := body_start.duplicate()
	for cell in range(cell_count):
		var b := body_of[cell]
		if b >= 0:
			body_cells[cursor[b]] = cell
			cursor[b] += 1
	kinds_changed = false


func _scan_neighbour(cell: int, n: int, b: int, stack: PackedInt32Array) -> void:
	## One 4-neighbour n of the body member cell: a sky neighbour flags the
	## member sky-adjacent; an unlabelled free neighbour joins body b and the
	## stack.
	var k := kind[n]
	if k == KIND_SKY:
		sky_adjacent[cell] = 1
	elif k == KIND_FREE and body_of[n] == -1:
		body_of[n] = b
		stack.push_back(n)
