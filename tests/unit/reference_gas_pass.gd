class_name ReferenceGasPass
extends GasPass
## A test helper, not a suite (no test_ prefix): the gas pass of the start
## of the pass-speed plan's second round (design 2026-12-28, section 15),
## as far as the round's forms have changed the gas pass and its helpers:
## it makes a ReferenceGasAdvection (form F2) where GasPass.run makes a
## GasAdvection, a ReferenceGasPooling (form F4's pooling) where it
## makes a GasPooling and a ReferenceGasField (forms F6 and F7) where it
## makes a GasField; its _links (form F4's links) and _diffusion (form
## F8) are the
## round's-start text, which hands every in-bounds neighbour of an active
## free or pile cell to _list_link and every pair it forms to
## _list_diffusion, those two helpers then making the kind tests; it is
## otherwise the product's own. The reference of
## advection_walks_are_the_reference_walks (tests/unit/test_gas_advection.gd),
## of gas_links_walk_is_the_reference_walk and
## gas_diffusion_walk_is_the_reference_walk (tests/unit/test_gas_pass.gd),
## of pooling_walks_are_the_reference_walks and
## pooling_fast_deliveries_count (tests/unit/test_gas_pooling.gd)
## and of the soak's third tick (tests/unit/test_pass_speed_soak.gd,
## PassSpeedHelpers.set_references). It adds no count and increments none:
## link_calls and diffusion_calls, which GasPass.run sets to 0 at its head
## and only the product's two walks increment, read 0 behind every run,
## and so do its pooling's fast_deliveries (ReferenceGasPooling) and its
## field's flood_cells and list_refreshed (ReferenceGasField).
## A CellTick takes one in its gas pass's place before its first tick
## (PassSpeedHelpers.set_references).


func run(world: CellWorld, props: CellProps, sky_cells: PackedInt32Array, sleep: ChunkSleep) -> void:
	## GasPass.run with the reference helpers: when the world is another
	## object than the last run's, the field, the advection and the pooling
	## are made here first (the five statements of GasPass.run that make
	## them, with ReferenceGasField for GasField, ReferenceGasAdvection for
	## GasAdvection and ReferenceGasPooling for GasPooling), so the test of
	## GasPass.run that follows finds the world its own and makes nothing;
	## then GasPass.run.
	if world != _world:
		field = ReferenceGasField.new(world)
		advection = ReferenceGasAdvection.new()
		pooling = ReferenceGasPooling.new()
		field.refresh_all(world, props)
		_world = world
	super(world, props, sky_cells, sleep)


func _links(world: CellWorld, props: CellProps, sleep: ChunkSleep) -> void:
	## Step 2 (design 4.3): lists every pile link once from the snapshot, then
	## applies the list and refreshes the touched cells. From each active free
	## or pile cell c and each in-bounds 4-neighbour n (right, down, left, up)
	## of kind free or pile: a pile c pairs with a free n always, and with a
	## pile n when n is right or down of c or n's chunk sleeps; a free c pairs
	## with a pile n only when n's chunk sleeps. Free-free pairs are pooling's.
	## Each listed quantity is applied as a fraction of the source's live gas
	## quantity (_move_fraction), so a cell feeding several links gives each
	## its own flux; a pair is touched for the refresh only when something
	## moved.
	_clear_fluxes()
	var w := world.width
	for a in range(_active_n):
		var cell := _active_cells[a]
		var kc := field.kind[cell]
		if kc != GasField.KIND_FREE and kc != GasField.KIND_PILE:
			continue
		var x := cell % w
		if x + 1 < w:
			_list_link(sleep, cell, cell + 1, kc, true)
		if cell + w < field.cell_count:
			_list_link(sleep, cell, cell + w, kc, true)
		if x > 0:
			_list_link(sleep, cell, cell - 1, kc, false)
		if cell >= w:
			_list_link(sleep, cell, cell - w, kc, false)
	for k in range(_flux_n):
		var src := _src[k]
		var dst := _dst[k]
		if _move_fraction(world, props, sleep, src, dst, _qty[k]):
			field.touch(src)
			field.touch(dst)
	field.refresh_touched(world, props)


func _diffusion(world: CellWorld, props: CellProps, sleep: ChunkSleep) -> void:
	## Step 4 (design 4.4): lists the diffusion fluxes of every pair with an
	## active cell from the live world, then applies them. Pairs are generated
	## as plan 1 did: right and down from each active cell, left and up when
	## that neighbour's chunk sleeps; both cells free, pile or sky. Rule W3
	## (sole_first): a pair whose two cells' cached sole gas is the same
	## substance (0 or above) can exchange nothing and is counted in
	## same_sole_pairs instead of being listed; the field's sole is current
	## here, the links having ended with refresh_touched and every advection
	## exchange having refreshed its two cells. A flux that moved marks,
	## compacts and touches both cells.
	_clear_fluxes()
	var w := world.width
	for a in range(_active_n):
		var cell := _active_cells[a]
		if not _diffuses(field.kind[cell]):
			continue
		var x := cell % w
		var mine := field.sole[cell]
		var rule := sole_first and mine >= 0
		if x + 1 < w:
			if rule and mine == field.sole[cell + 1]:
				same_sole_pairs += 1
			else:
				_list_diffusion(world, cell, cell + 1)
		if cell + w < field.cell_count:
			if rule and mine == field.sole[cell + w]:
				same_sole_pairs += 1
			else:
				_list_diffusion(world, cell, cell + w)
		if x > 0 and not sleep.is_active(cell - 1):
			if rule and mine == field.sole[cell - 1]:
				same_sole_pairs += 1
			else:
				_list_diffusion(world, cell - 1, cell)
		if cell >= w and not sleep.is_active(cell - w):
			if rule and mine == field.sole[cell - w]:
				same_sole_pairs += 1
			else:
				_list_diffusion(world, cell - w, cell)
	for k in range(_flux_n):
		var src := _src[k]
		var dst := _dst[k]
		if _move_substance(world, props, src, dst, _sub[k], _qty[k]):
			sleep.mark_cell(src)
			sleep.mark_cell(dst)
			world.compact(src)
			world.compact(dst)
			field.touch(src)
			field.touch(dst)
