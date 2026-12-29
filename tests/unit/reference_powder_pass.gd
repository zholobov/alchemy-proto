class_name ReferencePowderPass
extends PowderPass
## A test helper, not a suite (no test_ prefix): the powder pass with its
## two walks in the form they had at the start of the pass-speed plan's
## second round (design 2026-12-28, section 15; form F9), the reference
## of powder_walks_are_the_reference_walks and powder_walks_count
## (tests/unit/test_powder_pass.gd) and of the soak's third tick
## (tests/unit/test_pass_speed_soak.gd, PassSpeedHelpers.set_references).
## The round wrote PowderPass._fall_column and _roll_pair each as one loop
## that steps a cell's powder portions in place, with no result moved;
## this class is what "no result" is held against: _fall_column and
## _roll_pair below are the round's-start text, statement for statement,
## and call _fall_cell and _roll_cell, which left the product with that
## change and are kept here under their names. Everything else (run, the
## scratch's sizing, _find_holders, _speed_factor, _advance, _move and the
## laws under it, _mark, _rest, _settle) is the product's own. It adds no
## count and increments none: the walks the product counts in
## (fall_walks, roll_walks) are the ones overridden, so a reference reads
## 0 there; settle_walks is counted in _settle, the product's own, which
## a reference runs too. A law of the pass that changes on purpose
## changes here too, or the differential says so. A CellTick takes one in
## its powder pass's place before its first tick
## (PassSpeedHelpers.set_references).


func _fall_column(world: CellWorld, props: CellProps, sleep: ChunkSleep, x: int) -> void:
	## The vertical phase of one column unit: its cells bottom up, a chunk
	## row skipped whole while asleep, each origin cell's powder portions
	## stepped toward the cell below (none on the bottom row). A chunk row
	## whose chunk holds no powder and no carry (rule W1, _holds 0) is
	## skipped as a sleeping one is.
	var cx := x / CellWorld.CHUNK
	for cy in range(sleep.chunks_y - 1, -1, -1):
		var c := cy * sleep.chunks_x + cx
		if sleep.active[c] == 0 or _holds[c] == 0:
			continue
		var y1 := mini((cy + 1) * CellWorld.CHUNK, world.height)
		for y in range(y1 - 1, cy * CellWorld.CHUNK - 1, -1):
			var cell := y * world.width + x
			if world.count[cell] == 0 or world.mask[cell] == CellWorld.MASK_WALL:
				continue
			_fall_cell(world, props, sleep, cell, cell + world.width if y + 1 < world.height else -1)


func _fall_cell(world: CellWorld, props: CellProps, sleep: ChunkSleep, cell: int,
		below: int) -> void:
	## The vertical phase of one origin cell: the first powder portion in
	## slot order whose f toward below (-1 on the bottom row) is positive
	## feeds the cell's carry by the rule of _advance and moves when the
	## carry reaches POS_ONE; its cell-mates wait for a later substep (the
	## carry is the cell's and grows once per substep). Slots added by the
	## move (gas pushed back, powder swapped up) are not stepped in this
	## phase. Compacts the cell when the portion left it entirely.
	for s in range(world.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		if not world.is_powder(i):
			continue
		var f := _speed_factor(world, props, cell, s, below)
		if f > 0:
			_advance(world, props, sleep, cell, s, below, f)
			if world.amount[i] == 0:
				world.compact(cell)
			return


func _roll_pair(world: CellWorld, props: CellProps, sleep: ChunkSleep, x0: int) -> void:
	## The diagonal phase of one pair unit, columns x0 and x0 + 1: rows bottom
	## up, the left column first within a row, a chunk row skipped whole
	## while both its chunks sleep; each origin cell's blocked powder
	## portions are stepped toward the partner column's cell one row down,
	## or straight down where a roll earlier in this walk has freed the cell
	## below (_roll_cell). Each side's chunk that holds no powder and no
	## carry (rule W1, _holds 0) is passed by as a sleeping one is.
	var left_cx := x0 / CellWorld.CHUNK
	var right_cx := (x0 + 1) / CellWorld.CHUNK
	for cy in range(sleep.chunks_y - 1, -1, -1):
		var chunk_row := cy * sleep.chunks_x
		var left_awake := sleep.active[chunk_row + left_cx] == 1 and _holds[chunk_row + left_cx] == 1
		var right_awake := sleep.active[chunk_row + right_cx] == 1 and _holds[chunk_row + right_cx] == 1
		if not left_awake and not right_awake:
			continue
		var y1 := mini((cy + 1) * CellWorld.CHUNK, world.height)
		for y in range(y1 - 1, cy * CellWorld.CHUNK - 1, -1):
			if left_awake:
				_roll_cell(world, props, sleep, x0, y, x0 + 1)
			if right_awake:
				_roll_cell(world, props, sleep, x0 + 1, y, x0)


func _roll_cell(world: CellWorld, props: CellProps, sleep: ChunkSleep, x: int, y: int,
		partner_x: int) -> void:
	## The diagonal phase of one origin cell (x, y): the first powder portion
	## in slot order with a positive f straight down or, when the cell below
	## blocks it (f 0 straight down, the bottom row included), a positive f
	## toward (partner_x, y + 1) feeds the cell's carry by the rule of
	## _advance toward that target and moves when the carry reaches POS_ONE;
	## its cell-mates wait for a later substep. A cell fed this substep (a
	## portion of it took the vertical phase's increment or arrived by a
	## move) is skipped whole: the carry grows once per substep, so a grain
	## that fell rolls only in a later substep. The vertical phase found
	## every portion of a cell reaching this point blocked, so a positive f
	## straight down here means a roll earlier in this pair's walk vacated
	## the cell below (or left lighter powder there by a swap): the portion
	## takes that straight-down step in this phase instead of waiting for
	## the next vertical phase (amended 2026-11-02; passed over before, which
	## dilated a landed packed column into a lattice of one-row holes). The
	## cell below is in the pair's own column, so the unit still reads and
	## writes only its two columns. Compacts the cell when the portion left
	## it entirely.
	var cell := world.idx(x, y)
	if world.count[cell] == 0 or world.mask[cell] == CellWorld.MASK_WALL or _fed[cell] == 1:
		return
	var below := -1
	var target := -1
	if y + 1 < world.height:
		below = cell + world.width
		target = world.idx(partner_x, y + 1)
	for s in range(world.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		if not world.is_powder(i):
			continue
		var dst := below
		var f := _speed_factor(world, props, cell, s, below)
		if f == 0:
			dst = target
			f = _speed_factor(world, props, cell, s, target)
		if f > 0:
			_advance(world, props, sleep, cell, s, dst, f)
			if world.amount[i] == 0:
				world.compact(cell)
			return
