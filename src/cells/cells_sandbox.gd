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
	world = CellWorld.new()
	vessel = Vessel.build(world, _iron_id)
	for cell in range(world.cell_count):
		if world.mask[cell] != CellWorld.MASK_WALL:
			world.add_portion(cell, props.air_id, 1.0, CellWorld.OWNER_GAS)
	tick = CellTick.new(world, props, vessel)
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
	var x := int(floor(local.x / float(CellWorld.CELL_PX)))
	var y := int(floor(local.y / float(CellWorld.CELL_PX)))
	if not world.in_bounds(x, y):
		return -1
	return world.idx(x, y)


func _paint(sub: int, as_powder: bool) -> void:
	## Writes a 3x3 blob at the pointer: powder fills the room, gas adds quantity.
	var centre := _cell_under_mouse()
	if centre < 0 or sub <= 0:
		return
	var cx := world.cell_x(centre)
	var cy := world.cell_y(centre)
	for dy in range(-PAINT_RADIUS, PAINT_RADIUS + 1):
		for dx in range(-PAINT_RADIUS, PAINT_RADIUS + 1):
			var x := cx + dx
			var y := cy + dy
			if not world.in_bounds(x, y):
				continue
			var cell := world.idx(x, y)
			if world.mask[cell] == CellWorld.MASK_WALL:
				continue
			if as_powder:
				var r := world.room(cell)
				if r > 0.0:
					world.add_portion(cell, sub, r, CellWorld.OWNER_POWDER)
			else:
				world.add_portion(cell, sub, STEAM_PER_FRAME, CellWorld.OWNER_GAS)
			tick.sleep.mark_cell(cell)
