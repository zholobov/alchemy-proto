class_name CellsSandbox
extends Node2D
## Standalone sandbox for the integer cell world: vessel, powder, gas, heat,
## renderer and inspector, no liquid solver and no bodies (plan 1 of the
## coarse-grid core). Run: godot --path . src/cells/cells_sandbox.tscn
## Keys: B burner, H heat overlay, P pin cell, R reset; left mouse paints
## sand, right mouse adds steam; F2 game log, F3 perf monitor. The mouse is
## sampled every physics frame into pending paint and handed to the tick as
## paint events at the tick boundary, and the B key queues a burner event
## for the next tick (exact arithmetic design P1), so the tick never reads
## the pointer or the keyboard and its input log replays the session.
## Display code: the mouse-to-cell mapping and the timings are the floats
## here.

## Physics frames per cell tick: 60 Hz over 10 Hz.
const TICK_FRAMES := 6
## Steam quantity added to each painted cell per physics frame (60 Hz), a
## hundredth of a cell in quanta, summed over the frames of a tick so the
## amount painted per second does not depend on the render frame rate: 0.6
## cells per second per cell, a puff, not a flood.
const STEAM_PER_FRAME_Q := 10_486
## Cells on each side of the pointer that a paint stroke covers: 1 is a 3x3 blob.
const PAINT_RADIUS := 1

var props: CellProps
var world: CellWorld
var vessel: Vessel
var tick: CellTick
var renderer: CellRenderer
var inspector: CellInspector
var game_log: GameLog
var perf: PerfMonitor
var fps: FPSOverlay

var _frame := 0
var _sand_id := 0
var _steam_id := 0
var _iron_id := 0
## Powder painted since the last tick: cell -> substance id.
var _pending_powder: Dictionary = {}
## Steam painted since the last tick: cell -> quanta, summed over the frames.
var _pending_gas: Dictionary = {}
## The burner state the B key asked for; each press queues a burner event
## for the next tick, so the state reaches the heat pass as an input.
var _burner_wanted := false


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
	## A fresh vessel with FRAC_ONE of air at ambient in every open cell, a
	## fresh tick and no pending paint.
	world = CellWorld.new()
	vessel = Vessel.build(world, _iron_id)
	for cell in range(world.cell_count):
		if world.mask[cell] != CellWorld.MASK_WALL:
			world.add_portion(cell, props.air_id, FixedMath.FRAC_ONE, CellWorld.OWNER_GAS)
	world.reset_energy_ambient(props)
	tick = CellTick.new(world, props, vessel)
	_pending_powder.clear()
	_pending_gas.clear()
	_burner_wanted = false
	renderer.setup(world, props)


func _physics_process(_delta: float) -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_paint(_sand_id, true)
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_paint(_steam_id, false)
	_frame += 1
	if _frame % TICK_FRAMES != 0:
		return
	tick.apply_inputs(_take_pending_events())
	tick.run_tick()
	for key: String in ["heat", "powder", "gas", "total"]:
		perf.report("tick %s" % key, float(tick.timings_us[key]) / 1000.0)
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
			_burner_wanted = not _burner_wanted
			tick.apply_inputs([{"tick": tick.tick_index, "type": "burner", "on": _burner_wanted}])
			game_log.log_event("burner %s" % ("on" if _burner_wanted else "off"), Color.YELLOW)
		KEY_H:
			renderer.heat_overlay = not renderer.heat_overlay
		KEY_P:
			inspector.pinned_cell = -1 if inspector.pinned_cell >= 0 else _cell_under_mouse()
		KEY_R:
			_reset()
			game_log.log_event("reset", Color.YELLOW)


func _cell_under_mouse() -> int:
	## The cell under the pointer, -1 outside the grid: the float local
	## position floored to a cell, the one place the pointer meets the grid.
	var local := renderer.get_local_mouse_position()
	var x := int(floor(local.x / float(CellWorld.CELL_PX)))
	var y := int(floor(local.y / float(CellWorld.CELL_PX)))
	if not world.in_bounds(x, y):
		return -1
	return world.idx(x, y)


func _take_pending_events() -> Array:
	## The paint sampled since the last tick as paint events for the tick
	## about to run, cells ascending, powder first: a powder event asks for
	## a full cell (the tick fills the room after displacing the pore gas),
	## a gas event carries the quanta summed over the frames. Clears the
	## pending paint.
	var events: Array = []
	var cells := PackedInt32Array(_pending_powder.keys())
	cells.sort()
	for cell in cells:
		events.append({"tick": tick.tick_index, "type": "paint", "cell": cell, "substance": _pending_powder[cell],
			"amount": FixedMath.FRAC_ONE, "owner": CellWorld.OWNER_POWDER})
	cells = PackedInt32Array(_pending_gas.keys())
	cells.sort()
	for cell in cells:
		events.append({"tick": tick.tick_index, "type": "paint", "cell": cell, "substance": _steam_id,
			"amount": _pending_gas[cell], "owner": CellWorld.OWNER_GAS})
	_pending_powder.clear()
	_pending_gas.clear()
	return events


func _paint(sub: int, as_powder: bool) -> void:
	## Samples one frame of paint: the blob of PAINT_RADIUS cells around the
	## pointer goes into the pending paint, powder as cells to fill, steam
	## as STEAM_PER_FRAME_Q more quanta per cell.
	var centre := _cell_under_mouse()
	if centre < 0 or sub <= 0:
		return
	for cell in _blob_cells(centre):
		if as_powder:
			_pending_powder[cell] = sub
		else:
			_pending_gas[cell] = int(_pending_gas.get(cell, 0)) + STEAM_PER_FRAME_Q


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
			if world.mask[cell] != CellWorld.MASK_WALL:
				cells.append(cell)
	return cells
