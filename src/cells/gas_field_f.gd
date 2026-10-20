class_name GasFieldF
extends RefCounted
## Persistent per-cell gas caches and the bodies of free cells (gas design 4.1,
## 4.2). Per cell: kind, tau, capacity (C), quantity (Q), density (d) and link
## permeability, refreshed only for the cells a pass touched; per body: the
## free cells in CSR segments and a sky flag, rebuilt only after a refresh
## changed a kind. The gas pass owns one field per world and writes the caches
## through refresh_cell, refresh_touched and rebuild_bodies alone.

const KIND_FREE := 0
const KIND_PILE := 1
const KIND_CLOSED := 2
const KIND_WALL := 3
const KIND_SKY := 4

## Cells of the world the field was sized for.
var cell_count: int

## Cell class, a KIND_ code; -1 until the cell's first refresh.
var kind := PackedInt32Array()
## GasPassF.tau per cell: ambient absolute temperature over the cell's.
var tau := PackedFloat32Array()
## GasPassF.capacity per cell, C: the quantity at which its gas has pressure 1.
var capacity := PackedFloat32Array()
## Gas quantity per cell, Q: the sum of its gas-owned portions.
var quantity := PackedFloat32Array()
## GasPassF.density_index per cell, d: the mean reference density of its gas
## mix times tau; 0 without gas.
var density := PackedFloat32Array()
## Link permeability per cell (design 4.1): 1 free or sky, 0 wall or closed,
## the amount-weighted powder permeability of a pile.
var perm := PackedFloat32Array()
## Body label per cell; -1 for every cell that is not free.
var body_of := PackedInt32Array()
## 1 where a free cell has a 4-neighbour of kind sky.
var sky_adjacent := PackedInt32Array()

## Every free cell, grouped by body, in ascending cell order inside a body.
var body_cells := PackedInt32Array()
## Offset of each body's segment in body_cells.
var body_start := PackedInt32Array()
## Number of cells in each body.
var body_size := PackedInt32Array()
## 1 where a body has a sky-adjacent member.
var body_touches_sky := PackedInt32Array()
## Number of bodies the last rebuild found.
var body_count := 0

## Raised by a refresh that changed a cell's kind; cleared by rebuild_bodies.
var kinds_changed := false
## Cells touched since the last refresh_touched, each once, in touch order.
var touched := PackedInt32Array()

## Per cell, the tick in which it was listed in touched; 0 when it is not.
var _stamp := PackedInt32Array()
## The current tick, incremented by begin_tick. Starts at 1 so the zero
## stamps of a fresh field match no tick.
var _tick := 1


func _init(world: CellWorldF) -> void:
	## Sizes every per-cell array for world. Kinds start at -1 so the first
	## refresh of every cell counts as a kind change; labels start at -1.
	cell_count = world.cell_count
	kind.resize(cell_count)
	kind.fill(-1)
	tau.resize(cell_count)
	capacity.resize(cell_count)
	quantity.resize(cell_count)
	density.resize(cell_count)
	perm.resize(cell_count)
	body_of.resize(cell_count)
	body_of.fill(-1)
	sky_adjacent.resize(cell_count)
	_stamp.resize(cell_count)


static func kind_of(world: CellWorldF, cell: int) -> int:
	## Cell class (design 4.1), in precedence: wall and sky by mask; closed when
	## the room is gone and liquid reaches LIQ_MIN; pile when powder plus body
	## coverage reach POWDER_SOLID; free otherwise, a half-liquid cell included.
	return _kind_from(world.mask[cell], world.room(cell), world.liquid_amount(cell),
		world.powder_amount(cell) + world.body_coverage(cell))


static func perm_of(world: CellWorldF, props: CellProps, cell: int, k: int) -> float:
	## Link permeability of a cell of kind k (design 4.1): 1 for free and sky, 0
	## for wall and closed, and for a pile the amount-weighted mean of its powder
	## portions' permeability over powder plus body amount, bodies counting 0.
	if k != KIND_PILE:
		return _perm_from(k, 0.0, 0.0)
	var weighted := 0.0
	var base := cell * CellWorldF.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] == CellWorldF.OWNER_POWDER and world.solvent[i] == -1:
			weighted += world.amount[i] * props.permeability[world.substance[i]]
	return _perm_from(k, weighted, world.powder_amount(cell) + world.body_coverage(cell))


static func _kind_from(cell_mask: int, room: float, liquid: float, solid: float) -> int:
	## kind_of from a cell's mask, room, liquid amount and powder plus body amount.
	if cell_mask == CellWorldF.MASK_WALL:
		return KIND_WALL
	if cell_mask == CellWorldF.MASK_SKY:
		return KIND_SKY
	if room <= CellWorldF.AMOUNT_EPS and liquid >= CellWorldF.LIQ_MIN:
		return KIND_CLOSED
	if solid >= PowderPassF.POWDER_SOLID:
		return KIND_PILE
	return KIND_FREE


static func _perm_from(k: int, weighted: float, solid: float) -> float:
	## perm_of from the kind, the sum of amount times permeability over the
	## powder portions and the powder plus body amount. A pile holds at least
	## POWDER_SOLID of solid; a caller passing KIND_PILE for a cell without any
	## gets 1.
	if k == KIND_WALL or k == KIND_CLOSED:
		return 0.0
	if k != KIND_PILE or solid <= 0.0:
		return 1.0
	return weighted / solid


func refresh_cell(world: CellWorldF, props: CellProps, cell: int) -> void:
	## Recomputes the cell's caches from the world in one pass over the slots
	## that collects what kind, capacity, quantity, density and perm need, with
	## the sums of CellWorldF.room and the formulas of GasPassF.capacity and
	## density_index, and notes dust, a portion at or below AMOUNT_EPS. A cell
	## with dust is compacted (plan decision 5) and summed once more by the
	## same loop, the rare path written out so the common one pays no outer
	## loop (ruling R28). Raises kinds_changed when the kind differs from the
	## cached one.
	var base := cell * CellWorldF.SLOTS
	var taken := 0.0
	var powder := 0.0
	var body := 0.0
	var liquid := 0.0
	var q := 0.0
	var mass := 0.0
	var weighted := 0.0
	var dusty := false
	for s in range(world.count[cell]):
		var i := base + s
		var a := world.amount[i]
		if a <= CellWorldF.AMOUNT_EPS:
			dusty = true
		var own := world.owner[i]
		if own == CellWorldF.OWNER_GAS:
			q += a
			mass += a * props.density[world.substance[i]]
			continue
		if own >= CellWorldF.OWNER_BODY_BASE:
			body += a
		if world.solvent[i] != -1:
			continue
		taken += a
		if own == CellWorldF.OWNER_POWDER:
			powder += a
			weighted += a * props.permeability[world.substance[i]]
		elif own == CellWorldF.OWNER_LIQUID:
			liquid += a
	if dusty:
		world.compact(cell)
		taken = 0.0
		powder = 0.0
		body = 0.0
		liquid = 0.0
		q = 0.0
		mass = 0.0
		weighted = 0.0
		for s in range(world.count[cell]):
			var i := base + s
			var a := world.amount[i]
			var own := world.owner[i]
			if own == CellWorldF.OWNER_GAS:
				q += a
				mass += a * props.density[world.substance[i]]
				continue
			if own >= CellWorldF.OWNER_BODY_BASE:
				body += a
			if world.solvent[i] != -1:
				continue
			taken += a
			if own == CellWorldF.OWNER_POWDER:
				powder += a
				weighted += a * props.permeability[world.substance[i]]
			elif own == CellWorldF.OWNER_LIQUID:
				liquid += a
	var cell_mask := world.mask[cell]
	var room := 0.0 if cell_mask == CellWorldF.MASK_WALL else maxf(0.0, 1.0 - taken)
	var k := _kind_from(cell_mask, room, liquid, powder + body)
	if k != kind[cell]:
		kind[cell] = k
		kinds_changed = true
	var t := GasPassF.tau(world, cell)
	tau[cell] = t
	capacity[cell] = maxf(room, GasPassF.R_MIN) * t
	quantity[cell] = q
	density[cell] = 0.0 if q <= CellWorldF.AMOUNT_EPS else mass / q * t
	perm[cell] = _perm_from(k, weighted, powder + body)


func refresh_all(world: CellWorldF, props: CellProps) -> void:
	## Refreshes every cell, then rebuilds the bodies, which clears kinds_changed.
	for cell in range(cell_count):
		refresh_cell(world, props, cell)
	rebuild_bodies(world)


func begin_tick() -> void:
	## Starts a tick: a cell listed in an earlier tick may be touched again.
	_tick += 1


func touch(cell: int) -> void:
	## Lists the cell for the next refresh_touched, once: a cell already listed
	## since the last refresh is skipped.
	if _stamp[cell] == _tick:
		return
	_stamp[cell] = _tick
	touched.append(cell)


func refresh_touched(world: CellWorldF, props: CellProps) -> void:
	## Refreshes every listed cell in touch order and empties the list. A
	## refreshed cell may be touched again within the tick, so a pass that
	## refreshes between its steps sees every change.
	for cell in touched:
		refresh_cell(world, props, cell)
		_stamp[cell] = 0
	touched.clear()


func rebuild_bodies(world: CellWorldF) -> void:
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


func pressure(cell: int) -> float:
	## Quantity over capacity, from the cache.
	return quantity[cell] / capacity[cell]
