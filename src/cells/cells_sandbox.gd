class_name CellsSandbox
extends Node2D
## Standalone sandbox for the integer cell world: vessel, powder, gas, heat,
## the liquid solver on the GPU when there is one (plan Task 23a, ruling
## R167), renderer and inspector, no bodies. Run: godot --path .
## src/cells/cells_sandbox.tscn
## Keys: B burner, H heat overlay, P pin cell, R reset, W spigot on/off, M
## the next liquid, L held with the left mouse paints the liquid; left
## mouse paints sand, right mouse adds steam; F2 game log, F3 perf
## monitor. The mouse is sampled every physics frame into pending paint
## and into the spigot's aim, handed to the tick as paint and spigot
## events at the tick boundary, and the B key queues a burner event for
## the next tick (exact arithmetic design P1), so the tick never reads the
## pointer or the keyboard and its input log replays the session.
##
## The solver. A LiquidGpuSolver set up on the world's size, the props and
## the tick's run seed is attached as tick.solver when it is available();
## else the log says "no GPU: liquids off" once (a headless run has no
## device) and the sandbox runs the cell world alone, as it did before.
## Reset (R) builds the world, the tick and the solver anew and frees the
## old solver's device; a solver is never detached and re-attached within
## a run (ruling R166). The loop, per physics frame (60 Hz, six frames a
## tick): on a tick frame the pending events, tick.run_tick(), then
## tick.run_substeps(0, 2); on the others tick.run_substeps((frame % 6) *
## 2, 2), so the twelve substeps of a tick run two a frame. The liquid
## layer is drawn at the frame's rate (plan Task 23b; LiquidLayerPacer):
## after the frame's substeps the solver prepares the layer of the state
## they left (prepare_layer: on the device, recorded behind them in the
## same submit), and the next frame, before its boundary and its
## substeps, reads it (layer_bytes) and hands it to the renderer: the
## liquid of one frame ago, and no frame waits for the device to draw it.
## A solver at rest prepares nothing and nothing is read (the CPU knows it
## asleep: its prepare answers false); the layer drawn last stands. With
## no solver, or one that cannot be used or hands no layer, the tick frame
## draws the layer encoded from the bridge's readback
## (LiquidLayer.bytes_of) once a tick, as before. The perf monitor (F3)
## shows, beside the solver's timings, a line of the display's refresh
## rate, the physics frames the engine ran at once behind a long frame
## (the last count and the most since reset) and the proofs the solver
## asked (LiquidGpuSolver.proofs).
## The tick's messages go through a TickMessageFilter; once a tick did not
## run (the solver cannot be used), or ran and lost its solver in its
## apply, the sandbox runs no more substeps and no more ticks until R: a
## tick frame takes the pending events, drops them and returns (_run_tick),
## so the world stands still and nothing queues. The sandbox
## never asks a solver for its state or its hash. Display code: the mouse-to-cell and mouse-to-position mappings
## and the timings are the floats here.

## Steam quantity added to each painted cell per physics frame (60 Hz), a
## hundredth of a cell in quanta, summed over the frames of a tick so the
## amount painted per second does not depend on the render frame rate: 0.6
## cells per second per cell, a puff, not a flood.
const STEAM_PER_FRAME_Q := 10_486
## Cells on each side of the pointer that a paint stroke covers: 1 is a 3x3 blob.
const PAINT_RADIUS := 1
const HELP_LINE := ("cells sandbox: B burner, H heat, P pin, R reset, W spigot (aim with the mouse), "
	+ "M next liquid, L+LMB paint liquid, LMB sand, RMB steam, F2 log, F3 perf")

var props: CellProps
var world: CellWorld
var vessel: Vessel
var tick: CellTick
var renderer: CellRenderer
var inspector: CellInspector
var game_log: GameLog
var perf: PerfMonitor
var fps: FPSOverlay

## The frame cadence: the tick's boundary and each frame's substeps.
var _cadence := SandboxCadence.new()
var _sand_id := 0
var _steam_id := 0
var _iron_id := 0
## The registry's liquids in id order and the one chosen (M steps it).
var _liquids := PackedInt32Array()
var _liquid_id := 0
## The solver of this run, null when there is none (no device).
var _solver: LiquidGpuSolver = null
var _said_no_gpu := false
## Powder painted since the last tick: cell -> substance id.
var _pending_powder: Dictionary = {}
## Steam painted since the last tick: cell -> quanta, summed over the frames.
var _pending_gas: Dictionary = {}
## Liquid painted since the last tick: cell -> substance id.
var _pending_liquid: Dictionary = {}
## The burner state the B key asked for; each press queues a burner event
## for the next tick, so the state reaches the heat pass as an input.
var _burner_wanted := false
## The spigot: on or off, the nozzle, the aim sampled at the last physics
## frame, and whether an event is owed at the next tick although the
## spigot is off (it was switched off, or the liquid changed).
var _spigot_on := false
var _spigot_due := false
var _nozzle := Vector2i()
var _aim := Vector2i(0, SandboxSpigot.SPIGOT_SPEED_Q)
var _filter := TickMessageFilter.new()
## The liquid layer a frame (the header's paragraph).
var _layer := LiquidLayerPacer.new()
## The display's refresh rate, read once; and the physics frames run in
## the current process frame, the last such count past one and the most
## since reset (frames run at once behind a long frame).
var _hz := 0.0
var _process_frame := -1
var _burst := 0
var _burst_last := 1
var _burst_most := 1


func _ready() -> void:
	props = CellProps.from_substances(SubstanceRegistry.substances)
	_sand_id = props.id_of("Sand")
	_steam_id = props.id_of("Steam")
	_iron_id = props.id_of("Iron Ingot")
	_liquids = LiquidChoice.liquids_of(props)
	_liquid_id = props.id_of("Water")
	if not _liquids.has(_liquid_id):
		_liquid_id = LiquidChoice.next_of(_liquids, 0)
	renderer = CellRenderer.new()
	add_child(renderer)
	inspector = CellInspector.new()
	add_child(inspector)
	game_log = GameLog.new()
	add_child(game_log)
	perf = PerfMonitor.new()
	add_child(perf)
	fps = FPSOverlay.new()
	add_child(fps)
	_log(HELP_LINE, Color.CYAN)
	_hz = DisplayServer.screen_get_refresh_rate()
	_log("display refresh rate %s" % ("%.1f Hz" % _hz if _hz > 0.0 else "unknown"), Color.CYAN)
	_reset()
	inspector.position = Vector2(renderer.size.x + 16, 16)
	game_log.position = Vector2(renderer.size.x + 16, 420)
	perf.position = Vector2(renderer.size.x + 16, 200)
	_log("liquid: %s" % props.names[_liquid_id], Color.YELLOW)


func _log(line: String, color: Color) -> void:
	## A line to the game log (F2) and to the console, so a run from a
	## terminal keeps it.
	game_log.log_event(line, color)
	print("[sandbox] " + line)


func _exit_tree() -> void:
	## Frees the solver's device when the scene leaves.
	if _solver != null:
		_solver.cleanup()
		_solver = null


func _reset() -> void:
	## A fresh vessel with FRAC_ONE of air at ambient in every open cell, a
	## fresh tick, a fresh solver (the old one's device freed first), no
	## pending paint, the spigot off and a fresh message filter.
	if _solver != null:
		_solver.cleanup()
		_solver = null
	world = CellWorld.new()
	vessel = Vessel.build(world, _iron_id)
	for cell in range(world.cell_count):
		if world.mask[cell] != CellWorld.MASK_WALL:
			world.add_portion(cell, props.air_id, FixedMath.FRAC_ONE, CellWorld.OWNER_GAS)
	world.reset_energy_ambient(props)
	tick = CellTick.new(world, props, vessel)
	_attach_solver()
	_pending_powder.clear()
	_pending_gas.clear()
	_pending_liquid.clear()
	_burner_wanted = false
	_spigot_on = false
	_spigot_due = false
	_nozzle = SandboxSpigot.nozzle_of(world, vessel)
	_filter = TickMessageFilter.new()
	_layer = LiquidLayerPacer.new()
	_burst_last = 1
	_burst_most = 1
	_cadence.reset()
	renderer.setup(world, props)


func _attach_solver() -> void:
	## A LiquidGpuSolver over the new world, attached when it has a device;
	## else the log says why once and the tick runs without one.
	var solver := LiquidGpuSolver.new()
	solver.setup(world.width, world.height, props, tick.run_seed)
	if solver.available():
		_solver = solver
		tick.solver = solver
		return
	if _said_no_gpu:
		return
	_said_no_gpu = true
	if solver.table_fault() != "":
		_log("liquids off: the substance table was refused: %s" % solver.table_fault(), Color.ORANGE)
	else:
		_log("no GPU: liquids off", Color.ORANGE)


func _physics_process(_delta: float) -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if Input.is_key_pressed(KEY_L):
			_paint_liquid()
		else:
			_paint(_sand_id, true)
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_paint(_steam_id, false)
	_aim = SandboxSpigot.aim_of(_nozzle, _pointer_q())
	_count_burst()
	_cadence.step(_layer, _solver, _run_tick, _run_frame_substeps, _draw_layer, perf)
	_show_figures()


func _run_frame_substeps(first: int, count: int) -> bool:
	## The frame's substeps, as the cadence gives them; false, with none
	## run, when there is no solver, the tick stopped or no tick ran yet.
	if _solver == null or _filter.stopped or tick.tick_index == 0:
		return false
	perf.begin_timing("solver frame")
	tick.run_substeps(first, count)
	perf.end_timing("solver frame")
	return true


func _draw_layer(bytes: PackedByteArray) -> void:
	## A layer the solver handed, to the renderer.
	perf.begin_timing("layer draw")
	renderer.update_liquid(bytes)
	perf.end_timing("layer draw")


func _count_burst() -> void:
	## Counts the physics frames the engine runs in one process frame: more
	## than one is the engine catching up behind a long frame.
	var now := Engine.get_process_frames()
	if now == _process_frame:
		_burst += 1
	else:
		if _burst > 1:
			_burst_last = _burst
		_process_frame = now
		_burst = 1
	_burst_most = maxi(_burst_most, _burst)


func _show_figures() -> void:
	## The perf monitor's line of figures beside the solver's timings: the
	## display's rate, the frames run at once and the solver's proofs.
	var hz := "%.1f Hz" % _hz if _hz > 0.0 else "unknown"
	var proofs := _solver.proofs() if _solver != null else 0
	perf.show_text("solver figures", "display %s, frames at once %d (most %d), proofs %d" % [hz, _burst_last, _burst_most, proofs])


func _run_tick() -> void:
	## The tick frame's boundary: the pending events, run_tick, the perf
	## lines, the filtered messages, then the cell layer and, while no
	## layer of the solver's own is drawn (LiquidLayerPacer.
	## needs_readback_layer), the liquid layer of the bridge's readback.
	## Once the filter says the liquids stopped (a tick that did not run,
	## or lost its solver in its apply), the frame takes the pending
	## events, drops them and returns before run_tick (ruling R476; the
	## liquids plan's final review, I2): the stop holds until R makes a
	## new tick, so nothing is lost that would have been applied, and
	## neither CellTick.pending nor the encoding of a readback that cannot
	## change grows frame after frame. The frame that sets stopped has run
	## its tick and logged its lines before this test can fire. Held by
	## reading: the sandbox does not load in a script run
	## (tests/COVERAGE.md, D3).
	if _filter.stopped:
		_take_pending_events()
		return
	tick.apply_inputs(_take_pending_events())
	tick.run_tick()
	for key: String in ["heat", "powder", "gas", "total", "bridge", "handoffs"]:
		if tick.timings_us.has(key):
			perf.report("tick %s" % key, float(tick.timings_us[key]) / 1000.0)
	for line in _filter.lines_of(tick.messages, Time.get_ticks_msec()):
		_log(line, Color.ORANGE)
	perf.begin_timing("render")
	renderer.update_cells(world)
	if tick.bridge.readback != null and _layer.needs_readback_layer(_solver):
		renderer.update_liquid(LiquidLayer.bytes_of(tick.bridge.readback))
	perf.end_timing("render")


func _process(_delta: float) -> void:
	var cell := inspector.pinned_cell if inspector.pinned_cell >= 0 else _cell_under_mouse()
	if cell >= 0:
		inspector.show_cell(world, props, tick.sleep, cell, tick.bridge.readback, LiqSpawn.entries_of(tick.bridge.waiting))


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_B:
			_burner_wanted = not _burner_wanted
			tick.apply_inputs([{"tick": tick.tick_index, "type": "burner", "on": _burner_wanted}])
			_log("burner %s" % ("on" if _burner_wanted else "off"), Color.YELLOW)
		KEY_H:
			renderer.heat_overlay = not renderer.heat_overlay
		KEY_P:
			inspector.pinned_cell = -1 if inspector.pinned_cell >= 0 else _cell_under_mouse()
		KEY_R:
			_reset()
			_log("reset", Color.YELLOW)
		KEY_W:
			_spigot_on = not _spigot_on
			_spigot_due = true
			var off_note := "" if _solver != null else " (liquids off)"
			_log("spigot %s%s" % ["on" if _spigot_on else "off", off_note], Color.YELLOW)
		KEY_M:
			var next := LiquidChoice.next_of(_liquids, _liquid_id)
			if next != _liquid_id:
				_liquid_id = next
				_spigot_due = true
			_log("liquid: %s" % props.names[_liquid_id], Color.YELLOW)


func _cell_under_mouse() -> int:
	## The cell under the pointer, -1 outside the grid: the float local
	## position floored to a cell, the one place the pointer meets the grid.
	var local := renderer.get_local_mouse_position()
	var x := int(floor(local.x / float(CellWorld.CELL_PX)))
	var y := int(floor(local.y / float(CellWorld.CELL_PX)))
	if not world.in_bounds(x, y):
		return -1
	return world.idx(x, y)


func _pointer_q() -> Vector2i:
	## The pointer in POS_ONE over the grid (a cell is CELL_PX pixels and
	## POS_ONE quanta), floored; it may lie off the grid, which only aims.
	var local := renderer.get_local_mouse_position()
	var scale_q := float(FixedMath.POS_ONE) / float(CellWorld.CELL_PX)
	return Vector2i(int(floor(local.x * scale_q)), int(floor(local.y * scale_q)))


func _take_pending_events() -> Array:
	## The paint sampled since the last tick as paint events for the tick
	## about to run, cells ascending, powder first: a powder event asks for
	## a full cell (the tick fills the room after displacing the pore gas),
	## a gas event carries the quanta summed over the frames, a liquid
	## event asks for a full cell as OWNER_LIQUID (the tick makes it a
	## spawn request for the room the cell has). Then the spigot's event,
	## one a tick while it is on and one when it was switched off or the
	## liquid changed. Clears the pending paint.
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
	cells = PackedInt32Array(_pending_liquid.keys())
	cells.sort()
	for cell in cells:
		events.append({"tick": tick.tick_index, "type": "paint", "cell": cell, "substance": _pending_liquid[cell],
			"amount": FixedMath.FRAC_ONE, "owner": CellWorld.OWNER_LIQUID})
	if _spigot_on or _spigot_due:
		events.append(SandboxSpigot.event(tick.tick_index, _nozzle, _aim, _liquid_id, _spigot_on))
		_spigot_due = false
	_pending_powder.clear()
	_pending_gas.clear()
	_pending_liquid.clear()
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


func _paint_liquid() -> void:
	## Samples one frame of liquid paint: the blob around the pointer, each
	## cell asked to be filled with the chosen liquid.
	var centre := _cell_under_mouse()
	if centre < 0 or _liquid_id <= 0:
		return
	for cell in _blob_cells(centre):
		_pending_liquid[cell] = _liquid_id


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
