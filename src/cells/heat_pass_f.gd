class_name HeatPassF
extends RefCounted
## Conduction between cells, sources and boundary relaxation (spec section 7).
## Energy moves; temperature follows from energy over thermal mass. Visits
## chunks that are heat-active or that transport changed last tick, plus the
## pairs that cross into chunks it does not visit.

## Temperature difference across a conducting pair above which both chunks
## stay heat-active for the next tick (spec 6.7).
const HEAT_EPS := 0.5
## Fraction per second by which boundary cells relax toward ambient (spec 7.3).
const BOUNDARY_RATE := 1.0
## Temperature change below which a cell is not marked changed for chunk
## sleeping.
const TEMP_MARK_EPS := 1e-4

## Conduction passes per tick, for materials that need faster spread (7.2).
var substeps := 1
## Energy per second into each burner cell while the burner is on (7.3).
var burner_power := 50.0
var burner_on := false

## Per-cell caches filled by _prep once per tick: thermal mass, energy and
## conductivity, with the tick stamp that says they are current.
var _mass := PackedFloat32Array()
var _energy := PackedFloat32Array()
var _cond := PackedFloat32Array()
var _stamp := PackedInt32Array()
## Cells prepped this tick; their temperature is written back at the end.
var _touched := PackedInt32Array()
var _tick := 0


func run(world: CellWorldF, props: CellProps, burner_cells: PackedInt32Array,
		boundary_cells: PackedInt32Array, sleep: ChunkSleep, dt: float) -> void:
	## One heat tick: conduction over the visited chunks (substeps times), the
	## burner, then the boundary. Writes world.temperature, marks the cells
	## whose temperature changed and replaces sleep.heat_active.
	_tick += 1
	var n := world.cell_count
	if _mass.size() != n:
		_mass.resize(n)
		_energy.resize(n)
		_cond.resize(n)
		_stamp.resize(n)
	_touched.clear()
	var next_active := PackedInt32Array()
	next_active.resize(sleep.chunk_count)
	var sub_dt := dt / float(substeps)
	for _step in range(substeps):
		for c in range(sleep.chunk_count):
			if _visits(sleep, c):
				_conduct_chunk(world, props, sleep, c, sub_dt, next_active)
	if burner_on:
		for cell in burner_cells:
			_prep(world, props, cell)
			_energy[cell] += burner_power * dt
			next_active[sleep.chunk_of(cell)] = 1
	for cell in boundary_cells:
		_prep(world, props, cell)
		var t := _energy[cell] / _mass[cell]
		t += (CellWorldF.T_AMBIENT - t) * minf(1.0, BOUNDARY_RATE * dt)
		_energy[cell] = t * _mass[cell]
	for cell in _touched:
		var t := _energy[cell] / _mass[cell]
		if absf(t - world.temperature[cell]) > TEMP_MARK_EPS:
			sleep.mark_cell(cell)
		world.temperature[cell] = t
	sleep.heat_active = next_active


static func _visits(sleep: ChunkSleep, chunk: int) -> bool:
	## Whether the pass visits chunk: heat-active, or active from transport.
	return sleep.heat_active[chunk] == 1 or sleep.active[chunk] == 1


func _prep(world: CellWorldF, props: CellProps, cell: int) -> void:
	## Caches mass, energy and conductivity of a cell once per tick.
	if _stamp[cell] == _tick:
		return
	_stamp[cell] = _tick
	_mass[cell] = world.thermal_mass(cell, props)
	_energy[cell] = _mass[cell] * world.temperature[cell]
	_cond[cell] = world.conductivity_of(cell, props)
	_touched.append(cell)


func _conduct_chunk(world: CellWorldF, props: CellProps, sleep: ChunkSleep, chunk: int,
		dt: float, next_active: PackedInt32Array) -> void:
	## Exchanges the right and down pair of every cell in chunk (including the
	## pairs that cross into the chunks to the right and below), plus the left
	## and up pairs that cross in from chunks the pass does not visit, so every
	## cross pair is exchanged exactly once.
	var cx0 := (chunk % sleep.chunks_x) * CellWorldF.CHUNK
	var cy0 := int(float(chunk) / float(sleep.chunks_x)) * CellWorldF.CHUNK
	var x1 := mini(cx0 + CellWorldF.CHUNK, world.width)
	var y1 := mini(cy0 + CellWorldF.CHUNK, world.height)
	var left_sleeps := cx0 > 0 and not _visits(sleep, chunk - 1)
	var up_sleeps := cy0 > 0 and not _visits(sleep, chunk - sleep.chunks_x)
	for y in range(cy0, y1):
		for x in range(cx0, x1):
			var cell := world.idx(x, y)
			if x + 1 < world.width:
				_exchange(world, props, sleep, cell, cell + 1, dt, next_active)
			if y + 1 < world.height:
				_exchange(world, props, sleep, cell, cell + world.width, dt, next_active)
			if x == cx0 and left_sleeps:
				_exchange(world, props, sleep, cell - 1, cell, dt, next_active)
			if y == cy0 and up_sleeps:
				_exchange(world, props, sleep, cell - world.width, cell, dt, next_active)


func _exchange(world: CellWorldF, props: CellProps, sleep: ChunkSleep, a: int, b: int,
		dt: float, next_active: PackedInt32Array) -> void:
	## Moves energy between two neighbours (spec 7.2). The clamp is a quarter of
	## the energy that would equalise the pair, so four neighbours can never push
	## a cell past any of them. A pair that cannot conduct marks nothing.
	_prep(world, props, a)
	_prep(world, props, b)
	var ta := _energy[a] / _mass[a]
	var tb := _energy[b] / _mass[b]
	var diff := ta - tb
	var k := minf(_cond[a], _cond[b])
	if k <= 0.0 or diff == 0.0:
		return
	if absf(diff) > HEAT_EPS:
		next_active[sleep.chunk_of(a)] = 1
		next_active[sleep.chunk_of(b)] = 1
	var cap := _mass[a] * _mass[b] / (4.0 * (_mass[a] + _mass[b]))
	var q := minf(k * dt, cap) * diff
	_energy[a] -= q
	_energy[b] += q
