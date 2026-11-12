extends SceneTree
## Windowed perf probe of the GPU liquid solver (liquids design 2026-11-02,
## section 2's G6, sections 3 and 6.4, section 9's T7 and section 10's
## probes 3 and 6; plan Task 22a, ruling R128): the cauldron half full of
## water by the spigot, driven at the game's cadence, with a GATE line for
## each of G6's two budgets and the figures the plan's Task 22b and its
## cell-fill item are ruled from. Run by hand, on Metal and on Vulkan; not
## a unit test and in no runner. It quits 0 whatever the gates say: a FAIL
## is a figure for the report, not a crash.
## Usage (a window opens; about seven minutes, five of them the fill):
##   godot --path . --script tests/perf/liquids/gpu_probe.gd
##   godot --path . --rendering-driver vulkan --script tests/perf/liquids/gpu_probe.gd
## Headless there is no device and the probe prints one SKIP line; with
## the user argument `-- --dry` it runs its whole course on the twin at a
## hundredth of the sizes, to prove the script and nothing else (no figure
## of a dry run is a cost). With `-- --only=<names>` it runs, without the
## fill, the named phases among those that lay a state of their own
## (at_rest, at_bound, slow_road, crowds), each a few seconds.
##
## The scene (fill). The sandbox's 96x72 iron vessel full of air
## (LiquidTestHelpers.cauldron) under CellTick with the GPU solver; one
## spigot event at tick 0: water from the centre of the rim row's cell
## over the well, (48, 12), aimed straight down at eight cells a tick,
## asked a cell a tick. The tick hands what the nozzle's cell has room for
## (ruling R74), and at that aim a particle leaves the nozzle's cell in
## the substep it is born in, so every tick hands the whole cell: twelve
## particles of 87_381 or 87_382, twelve to a cell, too large to merge.
## The ticks run back to back (run_tick, then its twelve substeps in one
## call) until the world holds half of the vessel's open cells under the
## rim in water, 2384 cells; then the spigot is switched off and
## SETTLE_TICKS more run. The live count reached is printed.
##
## The cadence (paced). Design 3's: one physics frame of the engine, 60 a
## second, is one frame of the game; a frame calls two substeps
## (CellTick.run_substeps(first, 2)); every sixth frame is a tick frame,
## in which the boundary (CellTick.run_tick: the readback, the build, the
## inputs, the cell world's passes, the apply) runs first and the tick's
## substeps 0 and 1 after it, the frames behind it calling substeps 2 to
## 11. The frames are the engine's own (await physics_frame): between two
## of them lies the rest of a real frame, so a wait measures what the
## game would wait for. When a frame overruns its sixtieth of a second
## the engine runs the next one at once, as it would in the game; the
## frames that began under FRAME_CATCH_UP_US after the one before are
## counted and printed.
##
## The clocks (TimedGpuSolver and TimedLiquidBridge say where each starts
## and stops). GATE 1, the solver's cost on the main thread a frame: the
## whole call of the frame's two substeps, the wait for the frame before
## included (substeps_wait + substeps_call), mean and max over GATE_FRAMES
## frames. GATE 2, the tick's readback and build on the main thread: the
## whole of LiquidBridge.build, the solver's readback (its waits, its one
## read, its unpacking) and the world's side, mean and max over the ticks
## of those frames. A gate passes when its mean and its max are both
## under BUDGET_US.
##
## The figures beside the gates, each a line with the load average (the
## header of every phase's function says what it runs): the device's time
## for a frame's substeps and for an apply; the substeps sized by the
## apply's cover against the exact count; the spigot on; the readback
## called right after a frame's submit; the burner under the pool; the
## half-full pool at rest, and under the burner; the pool at its bound;
## the readback's slow road; a crowded cell.

const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
## The game's cadence: physics frames a tick (CellsSandbox.TICK_FRAMES) and
## substeps a frame.
const FRAMES_PER_TICK := 6
const SUBSTEPS_PER_FRAME := 2
## G6's budget for each gate, in microseconds.
const BUDGET_US := 2000
## The frames of the gates' phase, of the warm-up before it and of each
## figure's phase.
const GATE_FRAMES := 300
const WARM_FRAMES := 30
const FIGURE_FRAMES := 120
## A frame that begins sooner than this after the one before is the
## engine catching up, in microseconds (a frame is 16_667).
const FRAME_CATCH_UP_US := 8000
## The fill: the spigot's aim, eight cells a tick, the ticks after which
## a fill that has not reached its target is cut off, and the ticks run
## after the spigot is switched off.
const AIM_Q := 8 * FixedMath.POS_ONE
const FILL_LIMIT := 6000
const SETTLE_TICKS := 60
## The half-full pool laid at rest: its top row (rows 38 to 70 hold 2377
## of the 4769 open cells under the rim).
const HALF_TOP_ROW := 38
## The ticks run under the burner before its figures are taken.
const BURNER_WARM_TICKS := 20
## The pool at its bound: the particles a cell under the rim is laid with
## and their amount, one quantum over half the spawn amount, so that no
## two of them merge; and the slots left free of the pool's 110_592.
const BOUND_PER_CELL := 23
const BOUND_AMOUNT := LiquidConstants.SPAWN_AMOUNT_Q / 2 + 1
const BOUND_FREE := 200
## The crowds laid in one cell, in particles.
const CROWDS: Array[int] = [64, 256, 1024]

var _started := false
var _dry := false
## The spans the probe itself keeps, by name (microseconds or counts).
var _spans: Dictionary[String, PackedInt64Array] = {}
## The usec clock at the last frame's start, for the catch-up count.
var _last_frame_us := 0


func _process(_delta: float) -> bool:
	if _started:
		return false
	_started = true
	_run()
	return false


func _run() -> void:
	## The probe's course; quits when done.
	_dry = OS.get_cmdline_user_args().has("--dry")
	print("=== liquids G6 probe: gpu_probe ===")
	_print_env()
	var rd := RenderingServer.create_local_rendering_device()
	if rd == null and not _dry:
		print("SKIP: no local RenderingDevice (a headless run, or a machine without one); run windowed: godot --path . --script tests/perf/liquids/gpu_probe.gd")
		quit(0)
		return
	if rd != null:
		print("local RenderingDevice: device '%s' | vendor '%s'" % [rd.get_device_name(), rd.get_device_vendor_name()])
		rd.free()
	if _dry:
		print("DRY RUN on the twin at reduced sizes: no figure below is a cost")
	var only := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.substr(7).split(",")
			print("ONLY the phases %s: the fill and its phases are not run" % str(only))
	if only.is_empty():
		var t := _new_tick(-1)
		await _fill(t)
		await _gates(t)
		await _device_times(t)
		await _exact_count(t)
		await _spigot_on(t)
		await _tick_last(t)
		await _burner(t)
		_release(t)
	if only.is_empty() or only.has("at_rest"):
		await _at_rest()
	if only.is_empty() or only.has("at_bound"):
		await _at_bound()
	if only.is_empty() or only.has("slow_road"):
		_slow_road()
	if only.is_empty() or only.has("crowds"):
		_crowds()
	print("=== done (load %s) ===" % TestLiquidParityTick.load_average())
	quit(0)


func _print_env() -> void:
	## The machine, the engine and the driver, for the report.
	var version := Engine.get_version_info()
	print("Godot %s | debug build %s | %s %s | %s | rendering method '%s' driver '%s' | load %s" % [version["string"], str(OS.is_debug_build()),
		OS.get_name(), OS.get_version(), OS.get_processor_name(), RenderingServer.get_current_rendering_method(),
		RenderingServer.get_current_rendering_driver_name(), TestLiquidParityTick.load_average()])


func _frames(wanted: int) -> int:
	## The frames of a phase: `wanted`, or a tenth of them in a dry run,
	## whole ticks either way.
	if not _dry:
		return wanted
	return maxi(FRAMES_PER_TICK, (wanted / 10 / FRAMES_PER_TICK) * FRAMES_PER_TICK)


func _new_tick(laid_top_row: int) -> CellTick:
	## A fresh 96x72 cauldron under a CellTick whose bridge is timed and
	## whose solver is a TimedGpuSolver put where the fixture's twin stands
	## (LiquidParity.stand_at), or that twin itself in a dry run. With
	## laid_top_row at 0 or more the open cells from that row down are
	## laid full of water at rest with the pressure at its fixed point
	## (LiquidScenarios96.calm_scene).
	var t: CellTick = C.cauldron() if laid_top_row < 0 else C.calm_scene(laid_top_row, true)
	t.bridge = TimedLiquidBridge.new(t.world, t.props)
	_on_device(t)
	return t


func _on_device(t: CellTick) -> void:
	## Puts a TimedGpuSolver where the tick's twin stands; nothing in a dry
	## run.
	if _dry:
		return
	var twin := t.solver as LiquidTwinSolver
	var gpu := TimedGpuSolver.new()
	gpu.setup(t.world.width, t.world.height, t.props, t.run_seed)
	LiquidParity.stand_at(gpu, twin)
	gpu.take()
	t.solver = gpu


func _walled(t: CellTick) -> LiquidTwinSolver:
	## The tick's twin with the vessel's walls written into its state's
	## obstacle mask (1 on a wall cell of the world, as the bridge's first
	## apply uploads it): for the two phases that drive a solver with no
	## CellTick, whose state would else go up with no obstacle and whose
	## pool would run out through the vessel's walls.
	var twin := t.solver as LiquidTwinSolver
	for at in range(t.world.cell_count):
		twin.state.obstacle[at] = 1 if t.world.mask[at] == CellWorld.MASK_WALL else 0
	return twin


func _gpu(t: CellTick) -> TimedGpuSolver:
	## The tick's timed solver, null in a dry run.
	return t.solver as TimedGpuSolver


func _release(t: CellTick) -> void:
	## Frees the tick's device.
	var gpu := _gpu(t)
	if gpu != null:
		gpu.cleanup()


func _note(span: String, value: int) -> void:
	## Keeps one value under the span's name.
	var held: PackedInt64Array = _spans.get(span, PackedInt64Array())
	held.append(value)
	_spans[span] = held


func _take(t: CellTick) -> Dictionary[String, PackedInt64Array]:
	## Every span kept since the last take: the probe's own, the solver's
	## and the bridge's, which are then forgotten.
	var all := _spans
	_spans = {}
	var gpu := _gpu(t)
	if gpu != null:
		all.merge(gpu.take())
	var bridge := t.bridge as TimedLiquidBridge
	if bridge != null:
		all.merge(bridge.take())
	return all


static func _sum(values: PackedInt64Array) -> int:
	var total := 0
	for value in values:
		total += value
	return total


static func _most(values: PackedInt64Array) -> int:
	var most := 0
	for value in values:
		most = maxi(most, value)
	return most


static func _ms(us: int) -> float:
	## Integer microseconds as milliseconds, for printing.
	return float(us) / 1000.0


static func _mean_ms(values: PackedInt64Array) -> float:
	## The mean of the spans in milliseconds, 0 for none.
	if values.is_empty():
		return 0.0
	return float(_sum(values)) / float(values.size()) / 1000.0


static func _time(spans: Dictionary[String, PackedInt64Array], span: String) -> String:
	## "mean a ms, max b ms over n" for a span of microseconds.
	var values: PackedInt64Array = spans.get(span, PackedInt64Array())
	if values.is_empty():
		return "no sample"
	return "mean %.3f ms, max %.3f ms over %d" % [_mean_ms(values), _ms(_most(values)), values.size()]


static func _count(spans: Dictionary[String, PackedInt64Array], span: String) -> String:
	## "mean a, max b over n" for a span of counts.
	var values: PackedInt64Array = spans.get(span, PackedInt64Array())
	if values.is_empty():
		return "no sample"
	return "mean %.1f, max %d over %d" % [float(_sum(values)) / float(values.size()), _most(values), values.size()]


static func _added(spans: Dictionary[String, PackedInt64Array], first: String, second: String) -> PackedInt64Array:
	## The two spans added sample by sample (a call's wait and the call).
	var a: PackedInt64Array = spans.get(first, PackedInt64Array())
	var b: PackedInt64Array = spans.get(second, PackedInt64Array())
	var sums := PackedInt64Array()
	for i in range(mini(a.size(), b.size())):
		sums.append(a[i] + b[i])
	return sums


func _load() -> String:
	return TestLiquidParityTick.load_average()


func _spigot(tick: int, on: bool) -> Dictionary:
	## The probe's spigot event: water from the centre of (48, 12), aimed
	## down at AIM_Q, asked a cell a tick.
	return {"tick": tick, "type": "spigot", "x_q": C.WELL_X * POS_ONE + POS_ONE / 2, "y_q": C.RIM_ROW * POS_ONE + POS_ONE / 2,
		"vel_x_q": 0, "vel_y_q": AIM_Q, "substance": H.WATER, "rate_q": ONE, "on": on}


func _boundary(t: CellTick) -> void:
	## One tick's boundary, timed whole on the main thread ("tick"), with
	## the tick's own figures for its passes (CellTick.timings_us, which
	## leave the inputs out) and what its calls recorded and read.
	var gpu := _gpu(t)
	var recorded := 0 if gpu == null else gpu.dispatches_recorded()
	var reads := 0 if gpu == null else gpu.device_reads()
	var began := Time.get_ticks_usec()
	t.run_tick()
	_note("tick", Time.get_ticks_usec() - began)
	for key: String in ["sleep", "heat", "powder", "gas", "handoffs", "bridge", "total"]:
		_note("tick_" + key, int(t.timings_us[key]))
	_note("tick_messages", t.messages.size())
	_note("tick_sent", t.bridge.sent.size())
	if gpu != null:
		_note("tick_dispatches", gpu.dispatches_recorded() - recorded)
		_note("tick_reads", gpu.device_reads() - reads)


func _game_frame(t: CellTick, frame: int, tick_last: bool) -> void:
	## One frame of the game (the header's cadence): in a tick frame the
	## boundary, then the frame's two substeps; with tick_last the
	## boundary follows the last frame's substeps instead (the order the
	## probe's _tick_last measures). "frame" is the whole of it on the
	## main thread; "frame_gap" the time since the frame before began.
	var began := Time.get_ticks_usec()
	if _last_frame_us > 0:
		_note("frame_gap", began - _last_frame_us)
	_last_frame_us = began
	var slot := frame % FRAMES_PER_TICK
	if slot == 0 and not tick_last:
		_boundary(t)
	t.run_substeps(slot * SUBSTEPS_PER_FRAME, SUBSTEPS_PER_FRAME)
	if slot == FRAMES_PER_TICK - 1 and tick_last:
		_boundary(t)
	_note("frame", Time.get_ticks_usec() - began)


func _paced(t: CellTick, frames: int, tick_last: bool = false) -> Dictionary[String, PackedInt64Array]:
	## `frames` frames of the game, one an engine physics frame, from a
	## state whose last tick's substeps have all run; returns the spans.
	## With tick_last the phase opens with a boundary of its own and
	## closes with the last tick's substeps, neither timed, so that it
	## ends where it began.
	_take(t)
	_last_frame_us = 0
	if tick_last:
		t.run_tick()
		_take(t)
	for frame in range(frames):
		await physics_frame
		_game_frame(t, frame, tick_last)
	var spans := _take(t)
	if tick_last:
		t.run_substeps()
		_take(t)
	return spans


func _unpaced(t: CellTick, ticks: int) -> void:
	## `ticks` ticks back to back (the boundary, then its twelve substeps
	## in one call), a render frame let through every tick so that the
	## window lives; nothing is kept.
	for _n in range(ticks):
		t.run_tick()
		t.run_substeps()
		await process_frame
	_take(t)


static func _catch_ups(spans: Dictionary[String, PackedInt64Array]) -> int:
	## The frames that began under FRAME_CATCH_UP_US after the one before.
	var n := 0
	var gaps: PackedInt64Array = spans.get("frame_gap", PackedInt64Array())
	for gap in gaps:
		if gap < FRAME_CATCH_UP_US:
			n += 1
	return n


func _gate(label: String, values: PackedInt64Array) -> void:
	## One GATE line: the mean and the max of the spans against BUDGET_US;
	## SKIP in a dry run or with no sample.
	if _dry or values.is_empty():
		print("GATE %s (budget %.3f ms): SKIP (%s)" % [label, _ms(BUDGET_US), "a dry run on the twin" if _dry else "no sample"])
		return
	var mean_us := float(_sum(values)) / float(values.size())
	var ok := mean_us < float(BUDGET_US) and _most(values) < BUDGET_US
	print("GATE %s (mean %.3f ms, max %.3f ms over %d, budget %.3f ms): %s" % [label, mean_us / 1000.0, _ms(_most(values)), values.size(),
		_ms(BUDGET_US), "PASS" if ok else "FAIL"])


func _fill(t: CellTick) -> void:
	## The scene (the header). Prints the ticks and the wall time the fill
	## took, the rate handed, the live count reached, what left by the sky
	## and, read from every tick's readback as the pour made them, the
	## largest count of particles of one key in a cell and the largest
	## portion (a merge slot's amount).
	var target := (C.open_cells(t, C.RIM_ROW) / 2) * ONE
	if _dry:
		target = 12 * ONE
	print("--- fill: the spigot at (48, 12), aimed down at %d cells a tick, asked a cell a tick, until the world holds %d cells of water ---" % [
		AIM_Q / POS_ONE, target / ONE])
	t.apply_inputs([_spigot(0, true)])
	var began := Time.get_ticks_msec()
	var filled := 0
	var sky := 0
	var crowd := 0
	var portion := 0
	var messages := 0
	var cut := 0
	var slice := Time.get_ticks_msec()
	while filled < target and t.tick_index < FILL_LIMIT:
		t.run_tick()
		t.run_substeps()
		var ledger := t.bridge.ledger
		filled += int(ledger.spigot_in.get(H.WATER, 0)) - int(ledger.sky_out.get(H.WATER, 0))
		sky += int(ledger.sky_out.get(H.WATER, 0))
		messages += t.messages.size()
		var handed: int = t.bridge.readback.spigot_amount
		if t.tick_index > 2 and handed < ONE:
			cut += 1
		for count in t.bridge.readback.slot_count:
			crowd = maxi(crowd, count)
		for amount in t.bridge.readback.slot_amount:
			portion = maxi(portion, amount)
		if t.tick_index % 200 == 0:
			print("  tick %d: %d cells of water, live %d, %.1f s" % [t.tick_index, filled / ONE, t.bridge.readback.live, float(Time.get_ticks_msec() - began) / 1000.0])
		if Time.get_ticks_msec() - slice > 40:
			await process_frame
			slice = Time.get_ticks_msec()
	var fill_ticks := t.tick_index
	t.apply_inputs([_spigot(t.tick_index, false)])
	await _unpaced(t, SETTLE_TICKS if not _dry else 4)
	var live: int = t.solver.live_count()
	print("fill: %d ticks in %.1f s, then %d ticks with the spigot off; the world holds %d quanta of water (%d cells and %d quanta), %d of the fill's ticks handed under a cell; live %d particles; %d quanta of water left by the sky; the largest count of one key in a cell %d, the largest portion %d quanta; %d message(s) (load %s)" % [
		fill_ticks, float(Time.get_ticks_msec() - began) / 1000.0, t.tick_index - fill_ticks, H.total_amount(t.world, H.WATER),
		H.total_amount(t.world, H.WATER) / ONE, H.total_amount(t.world, H.WATER) % ONE, cut, live, sky, crowd, portion, messages, _load()])


func _tick_lines(spans: Dictionary[String, PackedInt64Array]) -> void:
	## The lines every phase prints of its ticks: the whole boundary on
	## the main thread and its parts.
	print("  the whole tick on the main thread (readback, build, inputs, passes, apply): %s" % _time(spans, "tick"))
	print("    the bridge's build (readback and build): %s; of it the wait for what was out %s, the solver's readback %s (%s read(s))" % [
		_time(spans, "build"), _time(spans, "readback_wait"), _time(spans, "readback_call"), _count(spans, "readback_reads")])
	print("    the passes: heat %s; powder %s; gas %s; handoffs %s; sleep flags %s" % [_time(spans, "tick_heat"), _time(spans, "tick_powder"),
		_time(spans, "tick_gas"), _time(spans, "tick_handoffs"), _time(spans, "tick_sleep")])
	print("    the bridge's apply: %s; of it the solver's apply %s; edits sent %s; dispatches of an apply %s" % [_time(spans, "apply"),
		_time(spans, "apply_call"), _count(spans, "tick_sent"), _count(spans, "apply_dispatches")])
	print("    a tick's dispatches %s, its reads %s, its messages %s" % [_count(spans, "tick_dispatches"), _count(spans, "tick_reads"),
		_count(spans, "tick_messages")])


func _frame_lines(spans: Dictionary[String, PackedInt64Array]) -> void:
	## The lines every phase prints of its frames.
	print("  the frame's two substeps on the main thread: the call %s; the wait before it %s; dispatches %s" % [_time(spans, "substeps_call"),
		_time(spans, "substeps_wait"), _count(spans, "substeps_dispatches")])
	print("  the whole frame on the main thread (a tick frame holds the boundary): %s; frames begun under %.1f ms after the one before: %d of %d" % [
		_time(spans, "frame"), _ms(FRAME_CATCH_UP_US), _catch_ups(spans), spans.get("frame", PackedInt64Array()).size()])


func _gates(t: CellTick) -> void:
	## G6's two gates on the pool the fill left (the spigot off, the pool
	## moving): WARM_FRAMES frames that are not kept, then GATE_FRAMES
	## frames of the game.
	print("--- gates: %d frames of the game after %d of warm-up, the cauldron half full, the spigot off ---" % [_frames(GATE_FRAMES), _frames(WARM_FRAMES)])
	await _paced(t, _frames(WARM_FRAMES))
	var spans := await _paced(t, _frames(GATE_FRAMES))
	_gate("G6 solver per frame, main thread", _added(spans, "substeps_wait", "substeps_call"))
	_gate("G6 readback and build per tick, main thread", spans.get("build", PackedInt64Array()))
	_frame_lines(spans)
	_tick_lines(spans)
	print("  (load %s)" % _load())
	_readback_split(t)


func _readback_split(t: CellTick) -> void:
	## The readback's three parts, each timed apart on the pool as it
	## stands, after the wait for whatever was out: a frame's substeps are
	## run and waited for, then readback() is timed whole (its eight
	## dispatches recorded and submitted, the wait for them, the one read,
	## the unpacking); then, the device idle and the buffer still holding
	## what the readback packed, the read alone (the frame's read_bytes of
	## the same words) and the unpacking alone (LiquidReadbackLayout.
	## unpack of those bytes). The wait is what is left of the whole.
	var gpu := _gpu(t)
	if gpu == null:
		return
	var frame: LiquidGpuFrame = gpu.get(LiquidParity.SOLVER_FRAME)
	var words := LiquidReadbackLayout.read_words(frame.grid_cells())
	var whole := PackedInt64Array()
	var read := PackedInt64Array()
	var unpacked := PackedInt64Array()
	for n in range(9):
		gpu.run_substeps(0, SUBSTEPS_PER_FRAME)
		gpu.settle()
		var began := Time.get_ticks_usec()
		gpu.readback()
		var built := Time.get_ticks_usec()
		var bytes := frame.read_bytes(LiquidGpuFrame.READBACK, words)
		var got := Time.get_ticks_usec()
		LiquidReadbackLayout.unpack(bytes, frame.grid_width(), frame.grid_height(), frame.particle_slots())
		var done := Time.get_ticks_usec()
		if n > 0:
			whole.append(built - began)
			read.append(got - built)
			unpacked.append(done - got)
	gpu.take()
	var rest := _mean_ms(whole) - _mean_ms(read) - _mean_ms(unpacked)
	print("  the readback split, the device idle before it (8 of 9 timed, %d bytes a read): whole mean %.3f ms, max %.3f ms; the read alone mean %.3f ms, max %.3f ms; the unpacking alone mean %.3f ms, max %.3f ms; what is left, the dispatches recorded and the wait for them, mean %.3f ms (load %s)" % [
		words * LiquidReadbackLayout.WORD_BYTES, _mean_ms(whole), _ms(_most(whole)), _mean_ms(read), _ms(_most(read)), _mean_ms(unpacked),
		_ms(_most(unpacked)), rest, _load()])


func _device_times(t: CellTick) -> void:
	## The device's time: the same frames with the wait for what a call
	## submitted taken, and timed, right after the call (TimedGpuSolver.
	## wait_after): for a frame's two substeps and for a tick's apply.
	## The apply's cover sizes the substeps here, as in the game.
	print("--- the device's time: %d frames, each call waited for at once ---" % _frames(FIGURE_FRAMES))
	var gpu := _gpu(t)
	if gpu != null:
		gpu.wait_after = true
	var spans := await _paced(t, _frames(FIGURE_FRAMES))
	if gpu != null:
		gpu.wait_after = false
	print("  the device's time for a frame's two substeps: %s (%s dispatches); for an apply: %s (%s dispatches, edits %s)" % [
		_time(spans, "substeps_device"), _count(spans, "substeps_dispatches"), _time(spans, "apply_device"), _count(spans, "apply_dispatches"),
		_count(spans, "apply_edits")])
	_frame_lines(spans)
	_tick_lines(spans)
	print("  (load %s)" % _load())


func _exact_count(t: CellTick) -> void:
	## The cover's cost: the same frames with the device's live count read
	## after every apply (TimedGpuSolver.exact_count), so that the tick's
	## substeps are sized by the count where the game sizes them by the
	## apply's cover (the count and three slots a cell). The device's time
	## for a frame against _device_times' is what the cover costs; the
	## read's own time is the price of knowing the count.
	print("--- the cover's cost: %d frames with the live count read after every apply ---" % _frames(FIGURE_FRAMES))
	var gpu := _gpu(t)
	if gpu != null:
		gpu.wait_after = true
		gpu.exact_count = true
	var spans := await _paced(t, _frames(FIGURE_FRAMES))
	if gpu != null:
		gpu.wait_after = false
		gpu.exact_count = false
	print("  sized by the exact count, the device's time for a frame's two substeps: %s; the call %s; the read of the count after an apply: %s (load %s)" % [
		_time(spans, "substeps_device"), _time(spans, "substeps_call"), _time(spans, "live_read"), _load()])


func _spigot_on(t: CellTick) -> void:
	## The frames with the spigot on (a spigot stage more a substep): the
	## probe's spigot switched on again, the same frames, the device
	## waited for at once; then off, and the stream let land.
	print("--- the spigot on: %d frames ---" % _frames(FIGURE_FRAMES))
	t.apply_inputs([_spigot(t.tick_index, true)])
	var gpu := _gpu(t)
	if gpu != null:
		gpu.wait_after = true
	var spans := await _paced(t, _frames(FIGURE_FRAMES))
	if gpu != null:
		gpu.wait_after = false
	print("  the frame's two substeps: the call %s; the device %s; dispatches %s" % [_time(spans, "substeps_call"), _time(spans, "substeps_device"),
		_count(spans, "substeps_dispatches")])
	_tick_lines(spans)
	print("  (load %s)" % _load())
	t.apply_inputs([_spigot(t.tick_index, false)])
	await _unpaced(t, 20 if not _dry else 2)


func _tick_last(t: CellTick) -> void:
	## The other order of a tick frame: the boundary after the frame's
	## substeps, so that the readback is called right after a frame was
	## submitted and its first wait is that frame's device time. What the
	## order costs the readback against the gates' phase.
	print("--- the boundary after a frame's substeps: %d frames ---" % _frames(FIGURE_FRAMES))
	var spans := await _paced(t, _frames(FIGURE_FRAMES), true)
	print("  the bridge's build (readback and build): %s; of it the wait for the frame just submitted %s, the solver's readback %s (load %s)" % [
		_time(spans, "build"), _time(spans, "readback_wait"), _time(spans, "readback_call"), _load()])


func _burner(t: CellTick) -> void:
	## The apply under a burner: the burner is switched on, BURNER_WARM_TICKS
	## ticks run back to back for the heat to reach the liquid, then the
	## same frames, the device waited for at once: the edits a tick sends
	## (an energy edit for every liquid cell whose share the heat pass
	## changed), the apply on the main thread and on the device.
	print("--- the burner under the half-full pool: %d ticks of warm-up, then %d frames ---" % [BURNER_WARM_TICKS if not _dry else 2, _frames(FIGURE_FRAMES)])
	t.apply_inputs([{"tick": t.tick_index, "type": "burner", "on": true}])
	await _unpaced(t, BURNER_WARM_TICKS if not _dry else 2)
	var gpu := _gpu(t)
	if gpu != null:
		gpu.wait_after = true
	var spans := await _paced(t, _frames(FIGURE_FRAMES))
	if gpu != null:
		gpu.wait_after = false
	print("  the apply under the burner: the bridge's apply %s; the solver's apply on the main thread %s; on the device %s; edits %s; dispatches %s" % [
		_time(spans, "apply"), _time(spans, "apply_call"), _time(spans, "apply_device"), _count(spans, "apply_edits"), _count(spans, "apply_dispatches")])
	_tick_lines(spans)
	print("  (load %s)" % _load())


func _at_rest() -> void:
	## A pool at rest, and at rest under a burner: the cauldron half full
	## laid at rest with its pressure at the fixed point (rows 38 to 70,
	## 19_016 particles; scenario 3's pool), four ticks back to back for
	## the solver to find itself at rest, then the game's frames: what a
	## tick records and reads (0 and 0 expected) and what a frame and a
	## tick cost the main thread. Then the burner is switched on: an
	## energy edit does not wake the pool, but every tick's apply is
	## dispatched and leaves the verdict unknown, so a tick's calls are
	## recorded and slept through and its readback is built.
	print("--- a pool at rest: the cauldron half full laid at its fixed point, %d frames ---" % _frames(FIGURE_FRAMES))
	var t := _new_tick(HALF_TOP_ROW)
	await _unpaced(t, 4)
	var spans := await _paced(t, _frames(FIGURE_FRAMES))
	print("  live %d particles" % t.solver.live_count())
	_frame_lines(spans)
	_tick_lines(spans)
	print("  (load %s)" % _load())
	print("--- the same pool under the burner: %d ticks of warm-up, then %d frames ---" % [BURNER_WARM_TICKS if not _dry else 2, _frames(FIGURE_FRAMES)])
	t.apply_inputs([{"tick": t.tick_index, "type": "burner", "on": true}])
	await _unpaced(t, BURNER_WARM_TICKS if not _dry else 2)
	var gpu := _gpu(t)
	if gpu != null:
		gpu.wait_after = true
	spans = await _paced(t, _frames(FIGURE_FRAMES))
	if gpu != null:
		gpu.wait_after = false
	print("  the frame's device time (every substep slept through): %s; the apply's: %s" % [_time(spans, "substeps_device"), _time(spans, "apply_device")])
	_frame_lines(spans)
	_tick_lines(spans)
	print("  (load %s)" % _load())
	_release(t)


func _bound_tick() -> CellTick:
	## The pool at its bound: every open cell under the rim laid with
	## BOUND_PER_CELL particles of BOUND_AMOUNT water at rest (23 of
	## 65_537, 1.44 cells of water a cell, which no two can merge), and one
	## more in the first cells until BOUND_FREE of the pool's slots are
	## left; and liquid paint, an eighth of a cell, queued for tick 0 into
	## 2 * BOUND_FREE of the air cells above the rim, so that half of the
	## tick's spawn entries find the pool full and wait in the bridge. No
	## pool at rest holds as much (sixteen particles a cell that cannot
	## merge are a cell of water exactly): the state is over-full, and
	## what it costs is the cost of a pool at its bound, not of a scene
	## the game makes.
	var t := C.cauldron()
	var s := (t.solver as LiquidTwinSolver).state
	var energy := t.world.ambient_energy_of(BOUND_AMOUNT, H.WATER, t.props)
	var cells: Array[int] = []
	for y in range(C.RIM_ROW, C.WELL_ROW + 1):
		for x in C.open_xs(t, y):
			cells.append(C.cell(x, y))
	var wanted := s.capacity - BOUND_FREE
	if _dry:
		wanted = 400
	var laid := 0
	var index := 0
	while laid < wanted:
		var at := cells[index % cells.size()]
		var x := at % t.world.width
		var y := at / t.world.width
		var px := x * POS_ONE + FixedMath.hash32(7, index, 0, 0) % POS_ONE
		var py := y * POS_ONE + FixedMath.hash32(7, index, 1, 0) % POS_ONE
		L.add(s, px, py, 0, 0, H.WATER, LiquidConstants.KIND_LIQUID, BOUND_AMOUNT, energy)
		laid += 1
		index += 1
	var events := []
	var asked := 0
	for y in range(1, C.RIM_ROW):
		for x in range(1, t.world.width - 1):
			if asked < 2 * BOUND_FREE:
				events.append(C.paint(0, C.cell(x, y), H.WATER, ONE / 8, CellWorld.OWNER_LIQUID))
				asked += 1
	t.apply_inputs(events)
	t.bridge = TimedLiquidBridge.new(t.world, t.props)
	return t


func _at_bound() -> void:
	## The pool at its bound (_bound_tick): four ticks back to back, each
	## printed (the particles the readback counts, the spawn entries that
	## wait in the bridge, what the tick recorded and read, its time on
	## the main thread), then 60 frames of the game, the device waited for
	## at once.
	print("--- the pool at its bound: %d particles laid, %d spawn entries asked of %d free slots ---" % [
		LiquidState.capacity_of(C.WIDTH, C.HEIGHT) - BOUND_FREE, 2 * BOUND_FREE, BOUND_FREE])
	var t := _bound_tick()
	_on_device(t)
	for n in range(4):
		_boundary(t)
		t.run_substeps()
		await process_frame
		var spans := _take(t)
		print("  tick %d: readback live %d, entries waiting %d, dispatches %s, reads %s, the tick on the main thread %s, messages %d" % [n, t.bridge.readback.live,
			t.bridge.waiting.size(), _count(spans, "tick_dispatches"), _count(spans, "tick_reads"), _time(spans, "tick"), t.messages.size()])
	var gpu := _gpu(t)
	if gpu != null:
		gpu.wait_after = true
	var paced := await _paced(t, _frames(60))
	if gpu != null:
		gpu.wait_after = false
	print("  live %d particles, entries waiting %d; the device's time for a frame's two substeps: %s; for an apply: %s" % [t.solver.live_count(),
		t.bridge.waiting.size(), _time(paced, "substeps_device"), _time(paced, "apply_device")])
	_frame_lines(paced)
	_tick_lines(paced)
	print("  (load %s)" % _load())
	_release(t)


func _slow_road() -> void:
	## The readback's slow road: the half-full pool laid at rest inside
	## the vessel's walls (_walled) in which, in every cell, the first
	## particle carries the solute id 5, the second the id 7 and the six
	## others a third id, 2, each of them logged apart: six overflow
	## entries a cell, 14_262, past the list's room of one a cell. The
	## buffer then does not hold the readback whole and the solver reads
	## the state back, runs the twin's merge over it on the CPU and writes
	## the state back. The slow road is a built readback's: over a pool at
	## rest the readback after it is the held one, handed back with
	## nothing read. So the state goes up again before each of the six
	## readbacks (an upload marks an edit, and the next readback is
	## built), a frame of two substeps is run and waited for, and
	## readback() is timed, five times after one that is not, with the
	## reads it makes and the overflow entries it hands back. This is the
	## solver's call alone: the build would then walk the overflow list
	## once a cell in three places (LiquidBridge._merge_room_taking,
	## _merge_liquid, _enter_overflow), which is not run here.
	if _dry:
		print("--- the readback's slow road: not run dry ---")
		return
	var t := C.calm_scene(HALF_TOP_ROW, true)
	var s := (t.solver as LiquidTwinSolver).state
	var words := LiquidConstants.PARTICLE_WORDS
	for i in range(s.live):
		var id := 5 if i % 8 == 0 else (7 if i % 8 == 1 else 2)
		s.particles[i * words + LiquidConstants.W_SOLUTE_A] = id
		s.particles[i * words + LiquidConstants.W_SOLUTE_AMT_A] = 100
	var gpu := TimedGpuSolver.new()
	gpu.setup(t.world.width, t.world.height, t.props, t.run_seed)
	var twin := _walled(t)
	print("--- the readback's slow road: %d particles, six a cell logged for a third solute id ---" % s.live)
	var spent := PackedInt64Array()
	var reads := 0
	var entries := 0
	for n in range(6):
		LiquidParity.stand_at(gpu, twin)
		gpu.run_substeps(0, SUBSTEPS_PER_FRAME)
		gpu.settle()
		var before := gpu.device_reads()
		var began := Time.get_ticks_usec()
		var r := gpu.readback()
		var took := Time.get_ticks_usec() - began
		if n > 0:
			spent.append(took)
			reads += gpu.device_reads() - before
		if r != null:
			entries = r.overflow.size()
	print("  readback() by the slow road: mean %.3f ms, max %.3f ms over %d, %d reads each, %d overflow entries against a room of %d (load %s)" % [
		_mean_ms(spent), _ms(_most(spent)), spent.size(), reads / maxi(1, spent.size()), entries, LiquidReadbackLayout.list_room(s.cell_count), _load()])
	gpu.cleanup()


func _crowds() -> void:
	## A cell under the nozzle with a crowd: the half-full pool laid at
	## rest inside the vessel's walls (_walled) and, in the air cell over
	## the middle of its surface, (48, 37), a crowd of `count` particles
	## of water at rest, half a cell between them, at drawn places. For
	## each crowd: four frames of two substeps with the crowd in the cell
	## lists, the device waited for at once (the substep's sort of a
	## crowded cell; the first frame after the state goes up is given
	## apart), then one apply that hands nothing, waited for at once (the
	## boundary's merge joins the crowd's particles), and the live count
	## after it.
	if _dry:
		print("--- a crowded cell: not run dry ---")
		return
	print("--- a crowded cell: a crowd laid in (48, 37) over the half-full pool at rest ---")
	for count in CROWDS:
		var t := C.calm_scene(HALF_TOP_ROW, true)
		var s := (t.solver as LiquidTwinSolver).state
		var amount := ONE / 2 / count
		var energy := t.world.ambient_energy_of(amount, H.WATER, t.props)
		for n in range(count):
			L.add(s, C.WELL_X * POS_ONE + FixedMath.hash32(11, n, 0, 0) % POS_ONE, (HALF_TOP_ROW - 1) * POS_ONE + FixedMath.hash32(11, n, 1, 0) % POS_ONE,
				0, 0, H.WATER, LiquidConstants.KIND_LIQUID, amount, energy)
		var gpu := TimedGpuSolver.new()
		gpu.setup(t.world.width, t.world.height, t.props, t.run_seed)
		LiquidParity.stand_at(gpu, _walled(t))
		gpu.take()
		gpu.wait_after = true
		var before := gpu.live_count()
		for n in range(4):
			gpu.run_substeps(2 * n, SUBSTEPS_PER_FRAME)
		var none: Array[Dictionary] = []
		var spans := gpu.take()
		gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), 1)
		spans.merge(gpu.take())
		var frames: PackedInt64Array = spans.get("substeps_device", PackedInt64Array())
		print("  a crowd of %d (%d quanta each), live %d: the device's time for a frame's two substeps %s after the first's %.3f ms; the apply's (the merge) %s, %s dispatches; live %d after it (load %s)" % [
			count, amount, before, _time({"rest": frames.slice(1)} as Dictionary[String, PackedInt64Array], "rest"), _ms(frames[0]) if frames.size() > 0 else 0.0,
			_time(spans, "apply_device"), _count(spans, "apply_dispatches"), gpu.live_count(), _load()])
		gpu.cleanup()
