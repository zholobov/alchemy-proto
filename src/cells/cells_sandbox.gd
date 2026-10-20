class_name CellsSandbox
extends Node2D
## Standalone sandbox for the cell world: vessel, powder, gas, heat, renderer
## and inspector, no liquid solver and no bodies (plan 1 of the coarse-grid core).
## Run: godot --path . src/cells/cells_sandbox.tscn
## Keys: B burner, H heat overlay, P pin cell, R reset; left mouse paints sand,
## right mouse adds steam; F2 game log, F3 perf monitor.

## Physics frames per cell tick: 60 Hz over 10 Hz.
const TICK_FRAMES := 6
## Steam quantity added to each painted cell per physics frame (60 Hz), so the
## amount painted per second does not depend on the render frame rate: 0.6 units
## per second per cell, a puff, not a flood (0.1 added 54 units in one second
## over the 3x3 blob and kept half the world active for twenty seconds).
const STEAM_PER_FRAME := 0.01
## Cells on each side of the pointer that a paint stroke covers: 1 is a 3x3 blob.
const PAINT_RADIUS := 1

var props: CellProps
var world: CellWorldF
var vessel: Vessel
var tick: CellTickF
var renderer: CellRenderer
var inspector: CellInspector
var game_log: GameLog
var perf: PerfMonitor
var fps: FPSOverlay

var _frame := 0
var _sand_id := 0
var _steam_id := 0
var _iron_id := 0


func _ready() -> void:
	props = CellProps.from_substances(SubstanceRegistry.substances)
	_sand_id = props.id_of("Sand")
	_steam_id = props.id_of("Steam")
	_iron_id = props.id_of("Iron Ingot")
	renderer = CellRenderer.new()
	add_child(renderer)
	_reset()
	inspector = CellInspector.new()
	inspector.position = Vector2(renderer.size.x + 16, 16)
	add_child(inspector)
	game_log = GameLog.new()
	game_log.position = Vector2(renderer.size.x + 16, 420)
	add_child(game_log)
	perf = PerfMonitor.new()
	add_child(perf)
	perf.position = Vector2(renderer.size.x + 16, 200)
	fps = FPSOverlay.new()
	add_child(fps)
	game_log.log_event("cells sandbox: B burner, H heat, P pin, R reset, LMB sand, RMB steam", Color.CYAN)


func _reset() -> void:
	world = CellWorldF.new()
	vessel = Vessel.build(world, _iron_id)
	for cell in range(world.cell_count):
		if world.mask[cell] != CellWorldF.MASK_WALL:
			world.add_portion(cell, props.air_id, 1.0, CellWorldF.OWNER_GAS)
	tick = CellTickF.new(world, props, vessel)
	renderer.setup(world, props)


func _physics_process(_delta: float) -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_paint(_sand_id, true)
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_paint(_steam_id, false)
	_frame += 1
	if _frame % TICK_FRAMES != 0:
		return
	tick.run_tick()
	for key: String in ["heat", "powder", "gas", "total"]:
		perf.report("tick %s" % key, float(tick.timings_ms[key]))
	for message in tick.messages:
		game_log.log_event(message, Color.ORANGE)
	perf.begin_timing("render")
	renderer.update_cells(world)
	perf.end_timing("render")


func _process(_delta: float) -> void:
	var cell := inspector.pinned_cell if inspector.pinned_cell >= 0 else _cell_under_mouse()
	if cell >= 0:
		inspector.show_cell(world, props, tick.sleep, cell)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_B:
			tick.heat.burner_on = not tick.heat.burner_on
			game_log.log_event("burner %s" % ("on" if tick.heat.burner_on else "off"), Color.YELLOW)
		KEY_H:
			renderer.heat_overlay = not renderer.heat_overlay
		KEY_P:
			inspector.pinned_cell = -1 if inspector.pinned_cell >= 0 else _cell_under_mouse()
		KEY_R:
			_reset()
			game_log.log_event("reset", Color.YELLOW)


func _cell_under_mouse() -> int:
	var local := renderer.get_local_mouse_position()
	var x := int(floor(local.x / float(CellWorldF.CELL_PX)))
	var y := int(floor(local.y / float(CellWorldF.CELL_PX)))
	if not world.in_bounds(x, y):
		return -1
	return world.idx(x, y)


func _paint(sub: int, as_powder: bool) -> void:
	## Paints a blob of PAINT_RADIUS cells around the pointer: powder fills the
	## room after the blob's gas is pushed out into the surrounding cells, gas
	## adds quantity.
	var centre := _cell_under_mouse()
	if centre < 0 or sub <= 0:
		return
	var blob := _blob_cells(centre)
	if as_powder:
		_displace_blob_gas(blob)
		for cell in blob:
			var r := world.room(cell)
			if r > 0.0:
				world.add_portion(cell, sub, r, CellWorldF.OWNER_POWDER)
			tick.sleep.mark_cell(cell)
	else:
		for cell in blob:
			world.add_portion(cell, sub, STEAM_PER_FRAME, CellWorldF.OWNER_GAS)
			tick.sleep.mark_cell(cell)


func _blob_cells(centre: int) -> PackedInt32Array:
	## Open (non-wall) cells within PAINT_RADIUS of the centre, in bounds.
	var cells := PackedInt32Array()
	var cx := world.cell_x(centre)
	var cy := world.cell_y(centre)
	for dy in range(-PAINT_RADIUS, PAINT_RADIUS + 1):
		for dx in range(-PAINT_RADIUS, PAINT_RADIUS + 1):
			var x := cx + dx
			var y := cy + dy
			if not world.in_bounds(x, y):
				continue
			var cell := world.idx(x, y)
			if world.mask[cell] != CellWorldF.MASK_WALL:
				cells.append(cell)
	return cells


func _displace_blob_gas(blob: PackedInt32Array) -> void:
	## Pushes the blob's gas above its post-fill capacity out into the open
	## cells around it before the blob is filled, so a pour displaces
	## atmosphere instead of injecting it (spec 6.1, 6.4) and the filled cells
	## keep their pore gas (ruling R23): each cell keeps R_MIN * tau / C_before
	## of every gas portion, with C_before its capacity before the fill, the
	## quantity its pore holds at the same pressure once full, and the rest
	## leaves. Each blob cell gets its exit distance (0 when it touches an open
	## cell outside the blob, else one more than its nearest blob neighbour);
	## the leaving gas then flows strictly downhill in that distance, farthest
	## cells first, and leaves through the distance-0 cells (a cell the gas
	## flows through keeps the same share of what passes, a pore a little over
	## pressure that the links vent). Gas in a blob with no way out stays
	## where it is.
	var distance := {}
	var frontier := PackedInt32Array()
	for cell in blob:
		for nb in _open_neighbours(cell):
			if not blob.has(nb):
				distance[cell] = 0
				frontier.append(cell)
				break
	var head := 0
	while head < frontier.size():
		var cell: int = frontier[head]
		head += 1
		for nb in _open_neighbours(cell):
			if blob.has(nb) and not distance.has(nb):
				distance[nb] = int(distance[cell]) + 1
				frontier.append(nb)
	var farthest := 0
	for cell in distance:
		farthest = maxi(farthest, int(distance[cell]))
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
			var leaves := 1.0 - GasPassF.R_MIN * GasPassF.tau(world, cell) / GasPassF.capacity(world, cell)
			if leaves <= 0.0:
				continue
			for s in range(world.count[cell]):
				var i := cell * CellWorldF.SLOTS + s
				if world.owner[i] != CellWorldF.OWNER_GAS or world.amount[i] <= CellWorldF.AMOUNT_EPS:
					continue
				var share := world.amount[i] * leaves / float(targets.size())
				for nb in targets:
					world.move_amount(cell, s, nb, share, props)
					tick.sleep.mark_cell(nb)
			world.compact(cell)


func _open_neighbours(cell: int) -> PackedInt32Array:
	## In-bounds, non-wall 4-neighbours of a cell.
	var result := PackedInt32Array()
	var x := world.cell_x(cell)
	var y := world.cell_y(cell)
	for offset: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var nx := x + offset.x
		var ny := y + offset.y
		if world.in_bounds(nx, ny) and world.mask[world.idx(nx, ny)] != CellWorldF.MASK_WALL:
			result.append(world.idx(nx, ny))
	return result
