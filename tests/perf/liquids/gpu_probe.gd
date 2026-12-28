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
## (at_rest, settling, at_bound, slow_road, crowds, kept, place), each a few
## seconds but the last two, a quarter of a minute each. The first row of such a
## run is taken in the seconds after the process starts and reads cheaper
## than the same row later (`kept`'s first row against its "again":
## tests/perf/liquids/REPORT.md), so `place` is run behind `kept`,
## `-- --only=kept,place`, as the record's runs were.
##
## The two regimes (plan Task 22a's fix round 1, ruling R136). With a
## tick that holds the main thread for seven frames and more, as the cell
## world's does with the cauldron half full, the engine runs the frames
## behind a tick at once: every figure of the fill's phases is taken
## while the engine catches up, the main thread never idle and the device
## idle only through a tick's boundary. A game whose tick fits its frame
## keeps its sixty frames a second and both idle most of every frame, and
## the same calls then cost several times as much. So two phases drive
## the solver alone, with no cell world, no bridge and none of the tick's
## passes (_lone), at a cadence the engine keeps and back to back beside
## it: `kept`, one state and the same work every frame against the idle
## gap between two frames, and `place`, the wait before a frame's call by
## the frame's place in the tick, in the two orders of a tick frame.
## Every figure of a phase that awaits the engine's frames is printed
## with the count of the frames the engine did not keep (_ran_as; fix
## round 2, ruling R144): a figure "at a kept cadence" holds of the frames
## the engine kept, so both phases give theirs apart by how the engine ran
## the frame (_by_ran), and `place` gate 1's figure by the frame's place
## in the tick as well.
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
## game would wait for. When a frame overruns, the engine runs the next
## one at once, as it would in the game, and a frame it runs at once finds
## the work of the one before still out. Such a frame begins as long after
## the frame before as that frame took, 9 ms behind a tick frame that held
## the main thread for 9 ms, so a count of the frames begun under
## FRAME_CATCH_UP_US after the one before cannot see it. The frames the
## engine did not keep are therefore counted by what makes them so
## (_ran_as): begun within FRAME_AT_ONCE_US of the end of the frame
## before, "at once", or else under FRAME_KEPT_US after the frame before
## began, "early"; the first count is printed beside it, for the logs of
## record that have it alone. In a tick frame the apply submits and does
## not wait, and the first dispatch the frame's substeps record takes the
## wait (LiquidGpuFrame.record): the tick frame's call waits for the
## apply's device time whatever the tick took. So the wait before a
## frame's call is printed by the frame's place in the tick (_by_place):
## the tick frame, the frame after it and the four others.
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
## half-full pool at rest, and under the burner; the half-full pool laid
## with its pressure at 0, which settles (plan Task 22b: a readback built
## at every tick over a pool whose cells stay as they are); the passes of
## the fill's pool by their parts; the pool at its bound;
## the readback's slow road; a crowded cell; the solver alone at a kept
## cadence against the idle gap; the wait by the frame's place in the
## tick in both orders.
##
## What plan Task 22b added (the bridge's cost at the tick's boundary).
## Every line of a tick's parts gives the readback and the build apart
## (TimedLiquidBridge's "bridge_readback" and "bridge_build") beside
## their sum, the gate's figure, and what the bridge's build did: the
## builds it ran and the builds it skipped as the identity (the bridge's
## own counts; "not counted" on a bridge that keeps none). The ticks
## after the fill and the phase `settling` count, at every tick, the
## cells whose merge differs from the tick before's (_merge_figures): the
## measure of how much of a pool a build has to rewrite, which the
## headless probe of the tick's CPU side lays its moving pool by
## (tests/perf/liquids/bridge_probe.gd). The two pools are two regimes:
## the fill's never rests and four of five of its cells hold another
## amount at every tick; the pool laid with its pressure at 0 moves
## within its cells, and its merge stays almost as it was (a handful of
## its 2377 cells differ a tick) while the solver runs every substep and
## builds a readback at every tick. Behind the gates the fill's pool is
## run for PARTS_FRAMES frames with the three passes timed by their
## parts (TimedHeatPass, TimedPowderPass, TimedGasPass; ProbeLines):
## where the passes' time is with a moving pool in the world. That phase
## was added behind Task 22b's first run of the probe, so the phases
## behind it start PARTS_FRAMES / 6 ticks later than in that run. And
## every solver the probe
## drives says, where it is released, how many proofs its frame asked
## before a write (LiquidGpuFrame.proofs: a write that found a wait in
## doubt; ruling R154 (2)): a proof costs a read of the device, so a run
## of record says that none was asked, or how many.

const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
## The game's cadence: physics frames a tick (SandboxCadence.TICK_FRAMES) and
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
## How the engine ran a frame, read against the frame before it
## (_ran_as), in microseconds (a frame is 16_667). A frame is not kept
## when it began under FRAME_AT_ONCE_US after the frame before ended on
## the main thread, RAN_AT_ONCE: the engine ran it at once behind
## another, whatever the gap between their starts; or else under
## FRAME_KEPT_US, three quarters of a frame, after the frame before
## began, RAN_EARLY. Every other frame is RAN_KEPT, but a phase's first,
## which has no frame before it: RAN_FIRST, counted as neither.
const FRAME_AT_ONCE_US := 1000
const FRAME_KEPT_US := 12_500
const RAN_KEPT := 0
const RAN_EARLY := 1
const RAN_AT_ONCE := 2
const RAN_FIRST := 3
## The first count (Task 22a, fix round 1), printed beside the frames
## not kept: a frame that began sooner than this after the one before
## began, in microseconds. A frame the engine ran at once behind one
## that held the main thread this long is not among them.
const FRAME_CATCH_UP_US := 8000
## The three places of a frame in its tick (_by_place).
const PLACE_NAMES: PackedStringArray = ["the tick frame", "the frame after it", "the four others"]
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
## The phase `settling`: the ticks run back to back, each counted
## (_merge_figures), before its frames.
const SETTLING_WARM_TICKS := 20
## The frames of the fill's pool run with the passes timed by their
## parts (_parts), whole ticks.
const PARTS_FRAMES := 60
## The pool at its bound: the particles a cell under the rim is laid with
## and their amount, one quantum over half the spawn amount, so that no
## two of them merge; and the slots left free of the pool's 110_592.
const BOUND_PER_CELL := 23
const BOUND_AMOUNT := LiquidConstants.SPAWN_AMOUNT_Q / 2 + 1
const BOUND_FREE := 200
## The crowds laid in one cell, in particles.
const CROWDS: Array[int] = [64, 256, 1024]
## The solver driven alone (_lone_row): the frames kept of a row of `kept`
## and of `place` and the frames of warm-up before them, whole ticks.
const KEPT_FRAMES := 120
const KEPT_WARM := 30
const PLACE_FRAMES := 180
const PLACE_WARM := 24
## The cadences of such a row: one engine physics frame a frame; the
## frames back to back; and a frame begun a gap after the one before with
## the main thread asleep until then (OS.delay_usec) or kept busy until
## then (a loop on the clock), no engine frame between two.
const BY_ENGINE := 0
const BACK_TO_BACK := 1
const ASLEEP := 2
const BUSY := 3
## The gaps of `kept` between two frames' starts, in microseconds; the
## last is a frame of the game.
const GAPS_US: Array[int] = [4000, 8000, 16_667]

var _started := false
var _dry := false
## The spans the probe itself keeps, by name (microseconds or counts).
var _spans: Dictionary[String, PackedInt64Array] = {}
## The usec clock at the last frame's start and at its end on the main
## thread, for how the engine ran the frame after it (_ran_as).
var _last_frame_us := 0
var _last_frame_end_us := 0
## The display's interval in microseconds (8333 at 120 Hz), 0 where the
## display's rate is unknown, as headless (_print_env).
var _display_us := 0
## The proofs the frames of the solvers released so far asked (_proofs).
var _proofs_asked := 0
## The merge of the tick before, for the count of the cells that differ
## (_merge_figures): the slots' substances, amounts and energies.
var _merge_substance := PackedInt32Array()
var _merge_amount := PackedInt64Array()
var _merge_energy := PackedInt64Array()


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return true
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
		await _parts(t)
		await _device_times(t)
		await _exact_count(t)
		await _spigot_on(t)
		await _tick_last(t)
		await _burner(t)
		_release(t)
	if only.is_empty() or only.has("at_rest"):
		await _at_rest()
	if only.is_empty() or only.has("settling"):
		await _settling()
	if only.is_empty() or only.has("at_bound"):
		await _at_bound()
	if only.is_empty() or only.has("slow_road"):
		_slow_road()
	if only.is_empty() or only.has("crowds"):
		_crowds()
	if only.is_empty() or only.has("kept"):
		await _kept()
	if only.is_empty() or only.has("place"):
		await _place()
	print("=== done: the frames of the solvers driven asked %d proof(s) in all (load %s) ===" % [_proofs_asked, TestLiquidParityTick.load_average()])
	quit(0)


func _print_env() -> void:
	## The machine, the engine and the driver, for the report; and the
	## display's interval kept (_display_us), which a tick frame is read
	## against (_length_place_line).
	var version := Engine.get_version_info()
	var refresh := DisplayServer.screen_get_refresh_rate()
	if refresh > 0.0:
		_display_us = int(1_000_000.0 / refresh)
	print("Godot %s | debug build %s | %s %s | %s | rendering method '%s' driver '%s' | screen refresh %.1f Hz, vsync mode %d | load %s" % [version["string"],
		str(OS.is_debug_build()), OS.get_name(), OS.get_version(), OS.get_processor_name(), RenderingServer.get_current_rendering_method(),
		RenderingServer.get_current_rendering_driver_name(), refresh, DisplayServer.window_get_vsync_mode(), TestLiquidParityTick.load_average()])


func _frames(wanted: int) -> int:
	## The frames of a phase: `wanted`, or a tenth of them in a dry run,
	## whole ticks either way.
	if not _dry:
		return wanted
	return maxi(FRAMES_PER_TICK, (wanted / 10 / FRAMES_PER_TICK) * FRAMES_PER_TICK)


func _new_tick(laid_top_row: int, hydrostatic: bool = true) -> CellTick:
	## A fresh 96x72 cauldron under a CellTick whose bridge is timed and
	## whose solver is a TimedGpuSolver put where the fixture's twin stands
	## (LiquidParity.stand_at), or that twin itself in a dry run. With
	## laid_top_row at 0 or more the open cells from that row down are
	## laid full of water at rest with the pressure at its fixed point,
	## or with `hydrostatic` false at 0 (LiquidScenarios96.calm_scene).
	var t: CellTick = C.cauldron() if laid_top_row < 0 else C.calm_scene(laid_top_row, hydrostatic)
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
	## Frees the tick's device, its frame's proofs said first (_proofs).
	var gpu := _gpu(t)
	if gpu != null:
		_proofs(gpu)
		gpu.cleanup()


func _proofs(gpu: LiquidGpuSolver) -> void:
	## One line for a solver about to be released: the proofs its frame
	## asked before a write since its setup (LiquidGpuFrame.proofs: a
	## write that found a wait in doubt asks one, a read of the device)
	## and the reads they made. A run of record reads none here.
	var frame: LiquidGpuFrame = gpu.get(LiquidParity.SOLVER_FRAME)
	_proofs_asked += frame.proofs()
	print("  (this solver's frame asked %d proof(s) before a write, %d read(s) of the device by them)" % [frame.proofs(), frame.proof_reads()])


func _bridge_counts(t: CellTick) -> String:
	## "ran a, skipped b" for the builds of the tick's bridge since it was
	## made (the bridge's own counts, plan Task 22b), or "not counted" on
	## a bridge that keeps none.
	var ran: Variant = t.bridge.get("builds_run")
	var skipped: Variant = t.bridge.get("builds_skipped")
	if ran == null or skipped == null:
		return "not counted (this bridge keeps no count)"
	return "ran %d, skipped %d as the identity" % [int(ran), int(skipped)]


func _merge_figures(t: CellTick) -> void:
	## Counts, for the tick just run, how the merge its build consumed
	## differs from the tick before's, cell by cell over the slots'
	## substances, amounts and energies (the first tick counted has
	## nothing to differ from and notes nothing): "merge_cells", the cells
	## the merge names (a slot in use); "merge_moved", those whose
	## substances or amounts differ from the tick before's, a cell that
	## gained or lost its liquid among them; "merge_warmed", those whose
	## amounts are the same and whose energies differ; "merge_partial",
	## the cells whose slots hold under seven eighths of a cell together;
	## "merge_moved_chunks", the chunks that hold a cell of merge_moved;
	## and "world_gas", the cells of the world that hold liquid and gas
	## both after the tick. Not timed: the probe's own walk, made between
	## two ticks that are run back to back.
	var r := t.bridge.readback
	var slots := LiquidConstants.MERGE_SLOTS
	var cells := r.width * r.height
	var known := _merge_substance.size() == cells * slots
	var named := 0
	var moved := 0
	var warmed := 0
	var partial := 0
	var chunks := {}
	for at in range(cells):
		var base := at * slots
		var fill := 0
		var differs := false
		var warmer := false
		for k in range(slots):
			if r.slot_substance[base + k] != 0:
				fill += r.slot_amount[base + k]
			if known:
				if r.slot_substance[base + k] != _merge_substance[base + k] or r.slot_amount[base + k] != _merge_amount[base + k]:
					differs = true
				elif r.slot_energy[base + k] != _merge_energy[base + k]:
					warmer = true
		if r.slot_substance[base] != 0:
			named += 1
			if fill < 7 * (ONE / 8):
				partial += 1
		if differs:
			moved += 1
			chunks[t.sleep.chunk_of(at)] = true
		elif warmer:
			warmed += 1
	var shared := 0
	for at in range(cells):
		if t.world.gas_quantity(at) > 0 and t.world.liquid_amount(at, t.props) > 0:
			shared += 1
	if known:
		_note("merge_cells", named)
		_note("merge_moved", moved)
		_note("merge_warmed", warmed)
		_note("merge_partial", partial)
		_note("merge_moved_chunks", chunks.size())
		_note("world_gas", shared)
		_note("merge_active_chunks", t.sleep.active_count())
	_merge_substance = r.slot_substance.duplicate()
	_merge_amount = r.slot_amount.duplicate()
	_merge_energy = r.slot_energy.duplicate()


func _merge_line(spans: Dictionary[String, PackedInt64Array]) -> String:
	## The line of _merge_figures' counts over the ticks counted.
	return "a tick's merge against the tick before's: cells the merge names %s; of them moved (substances or amounts differ) %s, in chunks %s; warmed alone (amounts equal, energies differ) %s; under seven eighths of a cell %s; cells of the world with liquid and gas both %s; chunks active in the tick's passes %s" % [
		_spread_counts(spans, "merge_cells"), _spread_counts(spans, "merge_moved"), _spread_counts(spans, "merge_moved_chunks"),
		_spread_counts(spans, "merge_warmed"), _spread_counts(spans, "merge_partial"), _spread_counts(spans, "world_gas"),
		_spread_counts(spans, "merge_active_chunks")]


static func _spread_counts(spans: Dictionary[String, PackedInt64Array], span: String) -> String:
	## "mean a, min b, max c over n" for a span of counts.
	var values: PackedInt64Array = spans.get(span, PackedInt64Array())
	if values.is_empty():
		return "no sample"
	return "mean %.1f, min %d, max %d over %d" % [float(_sum(values)) / float(values.size()), _least(values), _most(values), values.size()]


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


static func _least(values: PackedInt64Array) -> int:
	## The smallest of the values, 0 for none.
	var least := 0
	for i in range(values.size()):
		if i == 0 or values[i] < least:
			least = values[i]
	return least


static func _spread(values: PackedInt64Array) -> String:
	## "mean a ms, min b ms, max c ms over n" for spans of microseconds.
	if values.is_empty():
		return "no sample"
	return "mean %.3f ms, min %.3f ms, max %.3f ms over %d" % [_mean_ms(values), _ms(_least(values)), _ms(_most(values)), values.size()]


static func _spread_of(spans: Dictionary[String, PackedInt64Array], span: String) -> String:
	## _spread of the span of that name.
	var values: PackedInt64Array = spans.get(span, PackedInt64Array())
	return _spread(values)


static func _against(values: PackedInt64Array) -> String:
	## "mean a ms, max b ms over n: under|over the budget" for spans of
	## microseconds read as a gate reads them: under when the mean and the
	## max are both under BUDGET_US.
	if values.is_empty():
		return "no sample"
	var mean_us := float(_sum(values)) / float(values.size())
	var under := mean_us < float(BUDGET_US) and _most(values) < BUDGET_US
	return "mean %.3f ms, max %.3f ms over %d: %s the budget of %.3f ms" % [mean_us / 1000.0, _ms(_most(values)), values.size(),
		"under" if under else "over", _ms(BUDGET_US)]


static func _by_place(values: PackedInt64Array, tick_last: bool) -> Array[PackedInt64Array]:
	## The spans of a phase's frames, one a frame from a frame that opens a
	## tick on, as three by the frame's place in the tick: [the tick
	## frames', those of the frames after them, those of the four others].
	## The tick frame is the one that holds the boundary: the tick's first,
	## whose substeps follow the boundary, or with tick_last its last,
	## whose substeps come before it.
	var tick_frames := PackedInt64Array()
	var after_frames := PackedInt64Array()
	var others := PackedInt64Array()
	var holds := FRAMES_PER_TICK - 1 if tick_last else 0
	for i in range(values.size()):
		var after := (i % FRAMES_PER_TICK - holds + FRAMES_PER_TICK) % FRAMES_PER_TICK
		if after == 0:
			tick_frames.append(values[i])
		elif after == 1:
			after_frames.append(values[i])
		else:
			others.append(values[i])
	var places: Array[PackedInt64Array] = [tick_frames, after_frames, others]
	return places


static func _off_tick(values: PackedInt64Array, tick_last: bool) -> PackedInt64Array:
	## Of values, one a frame from a frame that opens a tick on, those of
	## the frames that hold no boundary, in the frames' order (the frames
	## whose device time a row takes right after the call: _lone_frame).
	var holds := FRAMES_PER_TICK - 1 if tick_last else 0
	var out := PackedInt64Array()
	for i in range(values.size()):
		if i % FRAMES_PER_TICK != holds:
			out.append(values[i])
	return out


static func _ran_as(gap_us: int, rest_us: int) -> int:
	## How the engine ran a frame that began gap_us after the frame before
	## it began and rest_us after that frame ended on the main thread:
	## RAN_AT_ONCE, RAN_EARLY or RAN_KEPT (the constants' header).
	if rest_us < FRAME_AT_ONCE_US:
		return RAN_AT_ONCE
	if gap_us < FRAME_KEPT_US:
		return RAN_EARLY
	return RAN_KEPT


static func _picked(values: PackedInt64Array, kinds: PackedInt64Array, kind: int) -> PackedInt64Array:
	## Of values and kinds, one of each a frame, the values of the frames
	## the engine ran as `kind` (the "frame_ran" span).
	var out := PackedInt64Array()
	for i in range(mini(values.size(), kinds.size())):
		if kinds[i] == kind:
			out.append(values[i])
	return out


static func _not_kept(kinds: PackedInt64Array) -> String:
	## "k of n (a at once, b early)": of the frames that have a frame
	## before them, those the engine did not keep, and how it ran them.
	var at_once := _picked(kinds, kinds, RAN_AT_ONCE).size()
	var early := _picked(kinds, kinds, RAN_EARLY).size()
	var first := _picked(kinds, kinds, RAN_FIRST).size()
	return "%d of %d (%d at once, %d early)" % [at_once + early, kinds.size() - first, at_once, early]


static func _ran_line(spans: Dictionary[String, PackedInt64Array]) -> String:
	## What a phase prints of how the engine ran its frames: those it did
	## not keep (_not_kept) and, beside them, the first count, the frames
	## begun under FRAME_CATCH_UP_US after the one before; each over the
	## frames that have a frame before them.
	var kinds: PackedInt64Array = spans.get("frame_ran", PackedInt64Array())
	var gaps: PackedInt64Array = spans.get("frame_gap", PackedInt64Array())
	return "frames not kept: %s; begun under %.1f ms after the one before: %d of %d" % [_not_kept(kinds), _ms(FRAME_CATCH_UP_US), _catch_ups(spans),
		gaps.size()]


static func _by_ran(values: PackedInt64Array, kinds: PackedInt64Array, as_gate: bool) -> String:
	## "kept a; at once b; early c": the values, one a frame, apart by how
	## the engine ran the frame (_picked), each as _spread or, with
	## as_gate, as a gate reads them (_against); "none" where the engine
	## ran no frame that way. A phase's first frame is in none of the
	## three; a row of _lone_row has no such frame.
	var names: PackedStringArray = ["kept", "at once", "early"]
	var order: Array[int] = [RAN_KEPT, RAN_AT_ONCE, RAN_EARLY]
	var parts := PackedStringArray()
	for k in range(order.size()):
		var picked := _picked(values, kinds, order[k])
		if picked.is_empty():
			parts.append("%s none" % names[k])
		else:
			parts.append("%s %s" % [names[k], _against(picked) if as_gate else _spread(picked)])
	return "; ".join(parts)


static func _by_place_and_ran(values: PackedInt64Array, kinds: PackedInt64Array, tick_last: bool, as_gate: bool) -> String:
	## _by_ran of the values of each place of a frame in its tick
	## (_by_place), the three places apart.
	var value_places := _by_place(values, tick_last)
	var kind_places := _by_place(kinds, tick_last)
	var parts := PackedStringArray()
	for k in range(PLACE_NAMES.size()):
		parts.append("%s: %s" % [PLACE_NAMES[k], _by_ran(value_places[k], kind_places[k], as_gate)])
	return " | ".join(parts)


static func _ran_place_line(spans: Dictionary[String, PackedInt64Array], tick_last: bool) -> String:
	## The frames the engine did not keep by the frame's place in the tick
	## (_by_place, _not_kept), and how long the frame before each frame it
	## ran at once had held the main thread ("frame_before"): a frame is
	## run at once behind one that was long.
	var kinds: PackedInt64Array = spans.get("frame_ran", PackedInt64Array())
	var kind_places := _by_place(kinds, tick_last)
	var counts := PackedStringArray()
	for k in range(PLACE_NAMES.size()):
		counts.append("%s %s" % [PLACE_NAMES[k], _not_kept(kind_places[k])])
	var before := _picked(spans.get("frame_before", PackedInt64Array()), kinds, RAN_AT_ONCE)
	return "frames not kept by the frame's place in the tick: %s; the frame before a frame run at once held the main thread %s" % [
		"; ".join(counts), "(no frame was run at once)" if before.is_empty() else _spread(before)]


func _length_place_line(spans: Dictionary[String, PackedInt64Array], tick_last: bool) -> String:
	## The frame whole on the main thread by the frame's place in the tick
	## (_by_place), and the tick frames that held it longer than the
	## display's interval (_display_us; not counted where the display's
	## rate is unknown), which the frames the engine ran at once behind
	## a tick frame are read against (_ran_place_line).
	var places := _by_place(spans.get("frame", PackedInt64Array()), tick_last)
	var parts := PackedStringArray()
	for k in range(PLACE_NAMES.size()):
		parts.append("%s %s" % [PLACE_NAMES[k], _spread(places[k])])
	var over := 0
	for length in places[0]:
		if length > _display_us:
			over += 1
	return "the frame whole on the main thread by the frame's place in the tick: %s; tick frames longer than the display's interval of %.3f ms: %s" % [
		"; ".join(parts), _ms(_display_us), "%d of %d" % [over, places[0].size()] if _display_us > 0 else "not counted (the display's rate is unknown)"]


static func _place_line(spans: Dictionary[String, PackedInt64Array], tick_last: bool) -> String:
	## The wait before the call of a frame's two substeps by the frame's
	## place in the tick (_by_place), each place with its share of the mean
	## wait a frame: its waits summed, over all the phase's frames. In the
	## probe's order the tick frame's wait is the order's (the apply was
	## submitted in the same frame, just before); the others' are what the
	## frame before left out, which a frame finds when the engine runs it at
	## once behind that frame (_by_ran has the waits apart).
	var waits: PackedInt64Array = spans.get("substeps_wait", PackedInt64Array())
	if waits.is_empty():
		return "the wait before the call by the frame's place in the tick: no sample"
	var places := _by_place(waits, tick_last)
	var parts := PackedStringArray()
	for k in range(places.size()):
		parts.append("%s %s, %.3f ms of the mean wait a frame" % [PLACE_NAMES[k], _spread(places[k]), float(_sum(places[k])) / float(waits.size()) / 1000.0])
	return "the wait before the call by the frame's place in the tick (%s): %s" % [
		"the boundary after the tick's last substeps" if tick_last else "the boundary first, then the frame's substeps", "; ".join(parts)]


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
	_note("tick_requests", t.world.spawn_requests.size())
	var timed_heat := t.heat as TimedHeatPass
	if timed_heat != null:
		timed_heat.count()
		(t.powder as TimedPowderPass).census(t.world, t.sleep)
		(t.gas as TimedGasPass).count()
	if gpu != null:
		_note("tick_dispatches", gpu.dispatches_recorded() - recorded)
		_note("tick_reads", gpu.device_reads() - reads)


func _game_frame(t: CellTick, frame: int, tick_last: bool) -> void:
	## One frame of the game (the header's cadence): in a tick frame the
	## boundary, then the frame's two substeps; with tick_last the
	## boundary follows the last frame's substeps instead (the order the
	## probe's _tick_last measures). "frame" is the whole of it on the
	## main thread; "frame_gap" the time since the frame before began,
	## none for a phase's first frame; "frame_ran" how the engine ran the
	## frame (_ran_as), one a frame.
	var began := Time.get_ticks_usec()
	if _last_frame_us > 0:
		_note("frame_gap", began - _last_frame_us)
		_note("frame_ran", _ran_as(began - _last_frame_us, began - _last_frame_end_us))
	else:
		_note("frame_ran", RAN_FIRST)
	_last_frame_us = began
	var slot := frame % FRAMES_PER_TICK
	if slot == 0 and not tick_last:
		_boundary(t)
	t.run_substeps(slot * SUBSTEPS_PER_FRAME, SUBSTEPS_PER_FRAME)
	if slot == FRAMES_PER_TICK - 1 and tick_last:
		_boundary(t)
	_last_frame_end_us = Time.get_ticks_usec()
	_note("frame", _last_frame_end_us - began)


func _paced(t: CellTick, frames: int, tick_last: bool = false) -> Dictionary[String, PackedInt64Array]:
	## `frames` frames of the game, one an engine physics frame, from a
	## state whose last tick's substeps have all run; returns the spans.
	## With tick_last the phase opens with a boundary of its own and
	## closes with the last tick's substeps, neither timed, so that it
	## ends where it began.
	_take(t)
	_last_frame_us = 0
	_last_frame_end_us = 0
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
	## The frames that began under FRAME_CATCH_UP_US after the one before
	## (the first count: _ran_line).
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


func _fill_tick(t: CellTick, seen: Dictionary) -> void:
	## One tick of the fill back to back (the boundary, then its twelve
	## substeps in one call), with three of the figures
	## LiquidScenarios96.note_figures reads of a tick counted into `seen`:
	## "waited", the spawn entries the pool refused at the apply before and
	## the tick's build handed again; "overflow", the overflow entries of
	## the readback the build consumed; "slow_roads", 1 when the tick's own
	## calls made more than one read of the device (a readback built on the
	## device is one read; more is the slow road's read of the whole
	## state), which a dry run on the twin cannot count.
	var gpu := _gpu(t)
	var kept := t.bridge.waiting.size()
	var first := t.bridge.waiting_first
	var reads := 0 if gpu == null else gpu.device_reads()
	t.run_tick()
	t.run_substeps()
	if kept > 0:
		seen["waited"] = int(seen["waited"]) + kept - (t.bridge.readback.spawns_taken - first)
	seen["overflow"] = int(seen["overflow"]) + t.bridge.readback.overflow.size()
	if gpu != null and gpu.device_reads() - reads > 1:
		seen["slow_roads"] = int(seen["slow_roads"]) + 1


func _fill(t: CellTick) -> void:
	## The scene (the header). Prints the ticks and the wall time the fill
	## took, the rate handed, the live count reached, what left by the sky
	## and, read from every tick's readback as the pour made them, the
	## largest count of particles of one key in a cell and the largest
	## portion (a merge slot's amount); and, counted at every tick of the
	## fill and of the ticks after it (_fill_tick), the spawn entries that
	## waited, the overflow entries and the readbacks by the slow road.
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
	var seen := {"waited": 0, "overflow": 0, "slow_roads": 0}
	var slice := Time.get_ticks_msec()
	while filled < target and t.tick_index < FILL_LIMIT:
		_fill_tick(t, seen)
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
	_merge_substance = PackedInt32Array()
	for _n in range(SETTLE_TICKS if not _dry else 4):
		_fill_tick(t, seen)
		_merge_figures(t)
		await process_frame
	var settled := _take(t)
	var live: int = t.solver.live_count()
	print("fill: %d ticks in %.1f s, then %d ticks with the spigot off; the world holds %d quanta of water (%d cells and %d quanta), %d of the fill's ticks handed under a cell; live %d particles; %d quanta of water left by the sky; the largest count of one key in a cell %d, the largest portion %d quanta; %d message(s) (load %s)" % [
		fill_ticks, float(Time.get_ticks_msec() - began) / 1000.0, t.tick_index - fill_ticks, H.total_amount(t.world, H.WATER),
		H.total_amount(t.world, H.WATER) / ONE, H.total_amount(t.world, H.WATER) % ONE, cut, live, sky, crowd, portion, messages, _load()])
	print("fill: counted at each of those %d ticks: %d spawn entries waited and were handed again, %d overflow entries, %d readbacks by the slow road%s" % [
		t.tick_index, int(seen["waited"]), int(seen["overflow"]), int(seen["slow_roads"]), " (the twin makes no read: not counted dry)" if _dry else ""])
	print("fill: over the ticks with the spigot off, %s" % _merge_line(settled))
	print("fill: the bridge's builds so far: %s" % _bridge_counts(t))


func _tick_lines(spans: Dictionary[String, PackedInt64Array]) -> void:
	## The lines every phase prints of its ticks: the whole boundary on
	## the main thread and its parts.
	print("  the whole tick on the main thread (readback, build, inputs, passes, apply): %s" % _time(spans, "tick"))
	print("    the bridge's build (readback and build): %s; of it the wait for what was out %s, the solver's readback %s (%s read(s))" % [
		_time(spans, "build"), _time(spans, "readback_wait"), _time(spans, "readback_call"), _count(spans, "readback_reads")])
	print("    apart: the readback taken (LiquidBridge.take_readback, the solver's call and its wait in it) %s; the build alone (LiquidBridge.build, the world's side) %s" % [
		_time(spans, "bridge_readback"), _time(spans, "bridge_build")])
	print("    the passes: heat %s; powder %s; gas %s; handoffs %s; sleep flags %s" % [_time(spans, "tick_heat"), _time(spans, "tick_powder"),
		_time(spans, "tick_gas"), _time(spans, "tick_handoffs"), _time(spans, "tick_sleep")])
	print("    the bridge's apply: %s; of it the solver's apply %s; edits sent %s; dispatches of an apply %s" % [_time(spans, "apply"),
		_time(spans, "apply_call"), _count(spans, "tick_sent"), _count(spans, "apply_dispatches")])
	print("    a tick's dispatches %s, its reads %s, its messages %s, its spawn requests %s" % [_count(spans, "tick_dispatches"), _count(spans, "tick_reads"),
		_count(spans, "tick_messages"), _count(spans, "tick_requests")])


func _frame_lines(spans: Dictionary[String, PackedInt64Array]) -> void:
	## The lines every phase prints of its frames; the counts are over the
	## frames that have a frame before them, one fewer than the phase's
	## (_ran_line).
	print("  the frame's two substeps on the main thread: the call %s; the wait before it %s; dispatches %s" % [_time(spans, "substeps_call"),
		_time(spans, "substeps_wait"), _count(spans, "substeps_dispatches")])
	print("  the whole frame on the main thread (a tick frame holds the boundary): %s; %s" % [_time(spans, "frame"), _ran_line(spans)])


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
	print("  %s" % _place_line(spans, false))
	_tick_lines(spans)
	print("  (load %s)" % _load())
	_readback_split(t)


func _parts(t: CellTick) -> void:
	## Where the three passes' time is with the fill's pool in the world
	## (plan Task 22b): PARTS_FRAMES frames of the game with the tick's
	## heat, powder and gas passes replaced by the timed ones
	## (TimedHeatPass, TimedPowderPass, TimedGasPass: the passes' own
	## methods with the clock read between their parts), then passes of
	## the plain kind again. Every pass put in is a new one: the heat
	## pass's dials and its switch are handed on, the powder pass keeps
	## nothing between ticks, and a gas pass that meets the world for the
	## first time builds its field afresh, in the first of these ticks
	## and again in the first tick behind them (a refresh of every cell:
	## the field is a cache of the world, and a loaded tick starts the
	## same way). The counts the timed passes read behind a tick
	## (_boundary) are outside every span of the tick.
	print("--- the passes by their parts: %d frames of the game, the cauldron half full, the spigot off ---" % _frames(PARTS_FRAMES))
	var heat := TimedHeatPass.new()
	heat.substeps = t.heat.substeps
	heat.burner_on = t.heat.burner_on
	heat.burner_temperature_q = t.heat.burner_temperature_q
	var powder := TimedPowderPass.new()
	var gas := TimedGasPass.new()
	t.heat = heat
	t.powder = powder
	t.gas = gas
	var spans := await _paced(t, _frames(PARTS_FRAMES))
	_tick_lines(spans)
	ProbeLines.print_parts(heat.take(), powder.take(), gas.take())
	print("  (load %s)" % _load())
	var again := HeatPass.new()
	again.substeps = heat.substeps
	again.burner_on = heat.burner_on
	again.burner_temperature_q = heat.burner_temperature_q
	t.heat = again
	t.powder = PowderPass.new()
	t.gas = GasPass.new()


func _readback_split(t: CellTick) -> void:
	## The readback's three parts, each timed apart on the pool as it
	## stands, after the wait for whatever was out: a frame's substeps are
	## run and waited for, then readback() is timed whole (its eight
	## dispatches recorded and submitted, the wait for them, the one read,
	## the unpacking); then, the device idle and the buffer still holding
	## what the readback packed, the read alone (the frame's read_bytes of
	## the same words) and the unpacking alone (LiquidReadbackLayout.
	## unpack of those bytes). The wait is what is left of the whole.
	## These nine readbacks are built outside a tick, so each takes the
	## flows of its two substeps (the escaped and the spigot sums it copies
	## are cleared on the device) and hands them to no bridge: the pool's
	## books are open after this function by whatever surfaced in those
	## eighteen substeps. No figure of the probe depends on it, and the
	## integers the record calls equal on the two drivers are printed
	## before it.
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
	## order costs the readback against the gates' phase, and what it
	## leaves of the wait before a frame's call: the two figures the gates
	## read, in this order, and the wait by the frame's place in the tick
	## (the frame after the tick frame opens the next tick: its call finds
	## the apply out when the engine runs it at once).
	print("--- the boundary after a frame's substeps: %d frames ---" % _frames(FIGURE_FRAMES))
	var spans := await _paced(t, _frames(FIGURE_FRAMES), true)
	print("  the bridge's build (readback and build): %s; of it the wait for the frame just submitted %s, the solver's readback %s (load %s)" % [
		_time(spans, "build"), _time(spans, "readback_wait"), _time(spans, "readback_call"), _load()])
	print("  in this order: the call of a frame's two substeps with the wait before it %s; the readback and the build %s" % [
		_against(_added(spans, "substeps_wait", "substeps_call")), _against(spans.get("build", PackedInt64Array()))])
	_frame_lines(spans)
	print("  %s" % _place_line(spans, true))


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
	print("  live %d particles; the bridge's builds since the scene was laid: %s" % [t.solver.live_count(), _bridge_counts(t)])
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
	print("  the frame's device time (every substep slept through): %s; the apply's: %s; the bridge's builds since the scene was laid: %s" % [
		_time(spans, "substeps_device"), _time(spans, "apply_device"), _bridge_counts(t)])
	_frame_lines(spans)
	_tick_lines(spans)
	print("  (load %s)" % _load())
	_release(t)


func _settling() -> void:
	## A pool that settles, in seconds (plan Task 22b): the half-full pool
	## laid with its pressure at 0 (rows 38 to 70, 19_016 particles: at
	## this depth such a pool is no calm start, its particles move
	## through the whole row; the scene of `place`, under a CellTick
	## here), SETTLING_WARM_TICKS ticks back to back, each counted
	## (_merge_figures: how many cells of the merge differ from the tick
	## before's), then the game's frames with the device waited for at
	## once: what a tick costs the main thread by its parts. The solver
	## runs every substep and builds a readback at every tick, and the
	## merge stays almost as it was: the particles move within their
	## cells. It is the regime between a pool at rest and the fill's
	## pool, whose cells change at every tick, and no stand-in for that
	## one: the counts printed here and beside the fill tell the two
	## apart.
	print("--- settling: the cauldron half full laid with its pressure at 0, %d ticks of warm-up, then %d frames ---" % [
		SETTLING_WARM_TICKS if not _dry else 2, _frames(FIGURE_FRAMES)])
	var t := _new_tick(HALF_TOP_ROW if not _dry else C.FLOOR_ROW, false)
	_merge_substance = PackedInt32Array()
	for _n in range(SETTLING_WARM_TICKS if not _dry else 2):
		t.run_tick()
		t.run_substeps()
		_merge_figures(t)
		await process_frame
	var warm := _take(t)
	print("  over the warm-up's ticks, %s" % _merge_line(warm))
	var gpu := _gpu(t)
	if gpu != null:
		gpu.wait_after = true
	var spans := await _paced(t, _frames(FIGURE_FRAMES))
	if gpu != null:
		gpu.wait_after = false
	print("  live %d particles; the device's time for a frame's two substeps: %s; for an apply: %s; the bridge's builds since the scene was laid: %s" % [
		t.solver.live_count(), _time(spans, "substeps_device"), _time(spans, "apply_device"), _bridge_counts(t)])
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
	_proofs(gpu)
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
		_proofs(gpu)
		gpu.cleanup()


func _lone(top_row: int, hydrostatic: bool, skip: bool) -> LiquidSolver:
	## A solver driven alone, with no CellTick, no bridge and none of the
	## tick's passes, so that a frame costs the main thread the solver's
	## calls and nothing else and the engine keeps its frames: the vessel
	## laid full of water at rest from top_row down (LiquidScenarios96.
	## calm_scene), the pressure at its fixed point or at 0, inside the
	## vessel's walls (_walled), on a TimedGpuSolver put where that twin
	## stands; in a dry run the twin itself. `skip` is the solver's
	## skip_enabled.
	var t := C.calm_scene(top_row, hydrostatic)
	var twin := _walled(t)
	twin.skip_enabled = skip
	if _dry:
		return twin
	var gpu := TimedGpuSolver.new()
	gpu.setup(t.world.width, t.world.height, t.props, t.run_seed)
	LiquidParity.stand_at(gpu, twin)
	gpu.take()
	return gpu


func _lone_top() -> int:
	## The top row of the pool a solver driven alone is laid with: the
	## half-full cauldron's, or in a dry run the floor row (two rows of
	## water: the twin's substeps at this size are slow).
	return C.FLOOR_ROW if _dry else HALF_TOP_ROW


func _release_lone(solver: LiquidSolver) -> void:
	## Frees the device of a solver driven alone, its frame's proofs said
	## first (_proofs); nothing for a twin.
	var gpu := solver as TimedGpuSolver
	if gpu != null:
		_proofs(gpu)
		gpu.cleanup()


func _lone_boundary(solver: LiquidSolver, tick: int) -> void:
	## The boundary of a solver driven alone: its readback, then an apply
	## that hands nothing (no edit, no spawn request, the spigot off) at
	## the tick `tick`. No bridge takes the readback: the flows it carries
	## are dropped, as _readback_split's are, and no figure depends on
	## them.
	var none: Array[Dictionary] = []
	solver.readback()
	solver.apply(LiquidEdits.new(), none, CellTick.spigot_off(), tick)


func _lone_split(gpu: TimedGpuSolver) -> void:
	## The two parts of the readback that are the main thread's alone,
	## timed as _readback_split times them, the device idle: the read of
	## the readback buffer ("split_read": LiquidGpuFrame.read_bytes of the
	## words a readback reads) and the unpacking of those bytes
	## ("split_unpack": LiquidReadbackLayout.unpack). The buffer holds what
	## the tick's readback packed; a read costs what its size costs.
	var frame: LiquidGpuFrame = gpu.get(LiquidParity.SOLVER_FRAME)
	var words := LiquidReadbackLayout.read_words(frame.grid_cells())
	var began := Time.get_ticks_usec()
	var bytes := frame.read_bytes(LiquidGpuFrame.READBACK, words)
	var got := Time.get_ticks_usec()
	LiquidReadbackLayout.unpack(bytes, frame.grid_width(), frame.grid_height(), frame.particle_slots())
	_note("split_read", got - began)
	_note("split_unpack", Time.get_ticks_usec() - got)


func _lone_frame(solver: LiquidSolver, frame: int, tick_last: bool, at_once: bool, split: bool) -> void:
	## One frame of the game for a solver driven alone, frame `frame` of
	## its row: the frame's two substeps, and in the tick frame the
	## boundary (_lone_boundary), before them in the tick's first frame or,
	## with tick_last, after them in its last. With at_once the wait for
	## what a call submitted is taken, and timed, right after the call
	## (TimedGpuSolver.wait_after), but for the tick frame's substeps,
	## whose wait is left to the frame after: a tick frame that held the
	## readback, the apply and both waits would near a frame's 16.7 ms on
	## the main thread, and a frame that overruns is one the engine does
	## not keep. As it stands the tick frame holds the main thread 7 to 10 ms,
	## inside a frame and over the interval of a 120 Hz display, and in some
	## ticks the engine runs the frame after it at once (_ran_place_line
	## counts them). Without at_once the calls return as the game's do, their
	## work out, and a wait falls where the frame's gate takes it. With
	## `split` and at_once, the tick's second frame ends with the readback's
	## two parts timed alone (_lone_split), the device idle after that frame's
	## own wait; nothing in a dry run.
	var gpu := solver as TimedGpuSolver
	var slot := frame % FRAMES_PER_TICK
	var holds := slot == (FRAMES_PER_TICK - 1 if tick_last else 0)
	var tick := frame / FRAMES_PER_TICK + 1
	if gpu != null:
		gpu.wait_after = at_once
	if holds and not tick_last:
		_lone_boundary(solver, tick)
	if gpu != null:
		gpu.wait_after = at_once and not holds
	solver.run_substeps(slot * SUBSTEPS_PER_FRAME, SUBSTEPS_PER_FRAME)
	if gpu != null:
		gpu.wait_after = at_once
	if holds and tick_last:
		_lone_boundary(solver, tick)
	if split and at_once and gpu != null and slot == 1:
		_lone_split(gpu)


func _lone_row(solver: LiquidSolver, warm: int, frames: int, cadence: int, gap_us: int, tick_last: bool, at_once: bool,
		split: bool) -> Dictionary[String, PackedInt64Array]:
	## A row of a solver driven alone: `warm` frames that are not kept,
	## then `frames` frames (_lone_frame), both whole ticks, at the
	## cadence: BY_ENGINE, each frame an engine physics frame, awaited;
	## BACK_TO_BACK, the frames one after the other with nothing between;
	## ASLEEP and BUSY, a frame begun gap_us after the one before began,
	## the main thread asleep or kept busy until then, and no engine frame
	## between two. An asleep row sleeps once a gap, so that nothing wakes
	## the thread in it; the system wakes a sleeper late (by a fifth of
	## the sleep asked and more, headless), so each sleep is asked shorter
	## by the mean of how late the sleeps before it woke, and the gap the
	## row kept is printed, not the gap asked. Returns the spans of the
	## frames kept: the solver's, the probe's "frame", the frame whole on
	## the main thread, "frame_gap", the time from the start of the frame
	## before to the frame's own, "frame_before", how long the frame before
	## held the main thread, and "frame_ran", how the engine ran the frame
	## (_ran_as, read on that gap and on the time since the frame before
	## ended: a sleep or a busy loop behind a frame is not the frame's); and,
	## one value each, what tells how the engine paced the row:
	## "engine_frames", the process frames the engine ran from the first frame
	## kept to the last (none in a row that awaits no engine frame), and
	## "window_draws" and "window_focused", 1 when at the row's end the window
	## could draw and had the focus (an engine whose window cannot draw is
	## paced by a sleep, not by the display).
	var gpu := solver as TimedGpuSolver
	var last := 0
	var ended := 0
	var late := 0
	var engine_from := 0
	_spans = {}
	for frame in range(warm + frames):
		if cadence == BY_ENGINE:
			await physics_frame
		var began := Time.get_ticks_usec()
		if frame == warm:
			_spans = {}
			engine_from = Engine.get_process_frames()
			if gpu != null:
				gpu.take()
		if frame >= warm:
			if last > 0:
				_note("frame_gap", began - last)
				_note("frame_before", ended - last)
				_note("frame_ran", _ran_as(began - last, began - ended))
			else:
				_note("frame_before", 0)
				_note("frame_ran", RAN_FIRST)
		last = began
		_lone_frame(solver, frame, tick_last, at_once, split)
		ended = Time.get_ticks_usec()
		_note("frame", ended - began)
		if cadence == ASLEEP:
			var left := gap_us - (Time.get_ticks_usec() - began) - late
			if left > 0:
				var slept_from := Time.get_ticks_usec()
				OS.delay_usec(left)
				late = (late + maxi(0, Time.get_ticks_usec() - slept_from - left)) / 2
		elif cadence == BUSY:
			while Time.get_ticks_usec() - began < gap_us:
				pass
	_note("engine_frames", Engine.get_process_frames() - engine_from)
	_note("window_draws", 1 if DisplayServer.window_can_draw() else 0)
	_note("window_focused", 1 if DisplayServer.window_is_focused() else 0)
	var spans := _spans
	_spans = {}
	if gpu != null:
		spans.merge(gpu.take())
	return spans


func _gap_line(spans: Dictionary[String, PackedInt64Array]) -> String:
	## The line every row of a solver driven alone begins with: the gap
	## between two frames' starts, the frames the engine did not keep
	## (_ran_line), and how the engine paced the row (_lone_row).
	var gaps: PackedInt64Array = spans.get("frame_gap", PackedInt64Array())
	return "the gap between two frames' starts %s; %s; the engine ran %d process frame(s) meanwhile (at the end the window can draw: %s, has the focus: %s)" % [
		_spread(gaps), _ran_line(spans), _sum(spans.get("engine_frames", PackedInt64Array())),
		"yes" if _sum(spans.get("window_draws", PackedInt64Array())) > 0 else "no",
		"yes" if _sum(spans.get("window_focused", PackedInt64Array())) > 0 else "no"]


func _kept_lines(label: String, spans: Dictionary[String, PackedInt64Array], solver: LiquidSolver) -> void:
	## The lines of one row of `kept`: the row's figures over all its frames,
	## and the call and the device's time apart by how the engine ran the
	## frame (_by_ran; the device's time is taken in the frames that hold no
	## boundary: _off_tick).
	var kinds: PackedInt64Array = spans.get("frame_ran", PackedInt64Array())
	print("--- %s" % label)
	print("  %s" % _gap_line(spans))
	print("  %s" % _ran_place_line(spans, false))
	print("  %s" % _length_place_line(spans, false))
	print("  a frame's two substeps: the call on the main thread %s; the device's time %s; dispatches a call %s" % [_spread_of(spans, "substeps_call"),
		_spread_of(spans, "substeps_device"), _count(spans, "substeps_dispatches")])
	print("  by how the engine ran the frame: the call %s | the device's time %s" % [_by_ran(spans.get("substeps_call", PackedInt64Array()), kinds, false),
		_by_ran(spans.get("substeps_device", PackedInt64Array()), _off_tick(kinds, false), false)])
	print("  a built readback, the device idle before it: %s (%s read(s)); the read alone %s; the unpacking alone %s" % [_spread_of(spans, "readback_call"),
		_count(spans, "readback_reads"), _spread_of(spans, "split_read"), _spread_of(spans, "split_unpack")])
	print("  an apply that hands nothing: the call %s; the device's time %s; dispatches %s" % [_spread_of(spans, "apply_call"),
		_spread_of(spans, "apply_device"), _count(spans, "apply_dispatches")])
	print("  the frame whole on the main thread %s; substeps the device ran %d and slept through %d, readbacks built %d (load %s)" % [_spread_of(spans, "frame"),
		solver.substeps_run(), solver.substeps_skipped(), solver.readbacks_run(), _load()])


func _kept() -> void:
	## The solver's own cost against the idle gap between two frames: one
	## state and the same work every frame, at the cadence the engine keeps
	## and back to back beside it. The state: the cauldron half full laid
	## at rest with its pressure at the fixed point (rows 38 to 70, 19_016
	## particles; scenario 3's pool) inside the vessel's walls, the
	## solver's skip off, so that every substep runs whole on a state it
	## maps to itself: a frame's two substeps are the same dispatches over
	## the same words in every frame of every row. Every sixth frame holds
	## the boundary first: a readback, built (the substeps were counted as
	## run), then an apply that hands nothing and is dispatched; and the
	## frame after it ends with the read alone and the unpacking alone of
	## the buffer the readback left (_lone_split). The wait for what a call
	## submitted is taken, and timed, right after the call (_lone_frame),
	## so that the figures are apart: the call on the main thread, the
	## device's time for it, the readback with the device idle before it.
	## The rows (_lone_row), each on a solver of its own after
	## KEPT_WARM frames that are not kept: one engine physics frame a
	## frame; the frames back to back, as the engine runs them while it
	## catches up; a frame every GAPS_US with the main thread asleep
	## between two; a frame of the game apart with the main thread kept
	## busy between two; then the first two again, to see that the order of
	## the rows did not make the difference. The asleep and the busy rows
	## have no engine frame between two frames: against the engine's row
	## they tell the gap from what the engine does in it, and against each
	## other the main thread's idleness from everything else that idles
	## through the gap (no row keeps the device busy with the thread asleep,
	## so what is left is not shown to be the device's own). A row that awaits
	## the engine's frames holds a few the engine did not keep (the tick frame
	## runs over a 120 Hz display's interval): the call and the device's time
	## are printed apart for them (_kept_lines). In a dry run the skip is left
	## on and the twin sleeps through the substeps (a twin's substep at this
	## size takes a fifth of a second).
	var frames := _frames(KEPT_FRAMES)
	var warm := _frames(KEPT_WARM)
	print("--- kept: the solver alone, one state and the same work a frame, against the idle gap: %d frames a row after %d of warm-up ---" % [frames, warm])
	var rows: Array[Array] = [["one engine physics frame a frame (the cadence the engine keeps)", BY_ENGINE, 0],
		["the frames back to back (the engine catching up)", BACK_TO_BACK, 0]]
	for gap in GAPS_US:
		rows.append(["a frame every %.1f ms, the main thread asleep between two, no engine frame" % _ms(gap), ASLEEP, gap])
	rows.append(["a frame every %.1f ms, the main thread kept busy between two, no engine frame" % _ms(GAPS_US[GAPS_US.size() - 1]), BUSY,
		GAPS_US[GAPS_US.size() - 1]])
	rows.append(["one engine physics frame a frame, again", BY_ENGINE, 0])
	rows.append(["the frames back to back, again", BACK_TO_BACK, 0])
	for row in rows:
		await process_frame
		var solver := _lone(_lone_top(), true, _dry)
		var cadence: int = row[1]
		var gap: int = row[2]
		var spans := await _lone_row(solver, warm, frames, cadence, gap, false, true, true)
		var label: String = row[0]
		_kept_lines(label, spans, solver)
		_release_lone(solver)


func _place_lines(label: String, spans: Dictionary[String, PackedInt64Array], solver: LiquidSolver, tick_last: bool, at_once: bool) -> void:
	## The lines of one row of `place`: the frames the engine did not keep by
	## the frame's place in the tick; then, in a row whose calls return with
	## their work out, the wait before a frame's call and gate 1's figure, the
	## call with that wait, each by the frame's place, by how the engine ran
	## the frame (_by_ran) and by both, so that the frames the engine kept and
	## those it ran at once behind another are read apart; in a row that takes
	## the wait right after each call, the device's time, for a frame's
	## substeps by how the engine ran the frame as well.
	var kinds: PackedInt64Array = spans.get("frame_ran", PackedInt64Array())
	print("--- %s" % label)
	print("  %s" % _gap_line(spans))
	print("  %s" % _ran_place_line(spans, tick_last))
	print("  %s" % _length_place_line(spans, tick_last))
	if at_once:
		print("  the device's time: for a frame's two substeps %s; for an apply that hands nothing %s" % [_spread_of(spans, "substeps_device"),
			_spread_of(spans, "apply_device")])
		print("  the device's time for a frame's two substeps by how the engine ran the frame: %s" % _by_ran(
			spans.get("substeps_device", PackedInt64Array()), _off_tick(kinds, tick_last), false))
	else:
		var waits: PackedInt64Array = spans.get("substeps_wait", PackedInt64Array())
		var gate := _added(spans, "substeps_wait", "substeps_call")
		print("  %s" % _place_line(spans, tick_last))
		print("  the wait before the call by how the engine ran the frame: %s" % _by_ran(waits, kinds, false))
		print("  the same by the frame's place in the tick: %s" % _by_place_and_ran(waits, kinds, tick_last, false))
		print("  the call with the wait before it (gate 1's figure) by how the engine ran the frame: %s" % _by_ran(gate, kinds, true))
		print("  the same by the frame's place in the tick: %s" % _by_place_and_ran(gate, kinds, tick_last, true))
		print("  against G6's budgets, the solver alone: the call of a frame's two substeps with the wait before it %s; the readback with the wait before it %s (the bridge's build is not run)" % [
			_against(gate), _against(_added(spans, "readback_wait", "readback_call"))])
	print("  every frame: the wait before the call %s; the call %s; dispatches a call %s" % [_spread_of(spans, "substeps_wait"),
		_spread_of(spans, "substeps_call"), _count(spans, "substeps_dispatches")])
	print("  the boundary: the wait before the readback %s; the readback %s (%s read(s)); the apply's call %s, its dispatches %s" % [
		_spread_of(spans, "readback_wait"), _spread_of(spans, "readback_call"), _count(spans, "readback_reads"), _spread_of(spans, "apply_call"),
		_count(spans, "apply_dispatches")])
	print("  the frame whole on the main thread %s; live %d particles at the end, substeps the device ran %d and slept through %d (load %s)" % [
		_spread_of(spans, "frame"), solver.live_count(), solver.substeps_run(), solver.substeps_skipped(), _load()])


func _place() -> void:
	## The wait before the call of a frame's two substeps by the frame's
	## place in the tick, for a solver driven alone, in the two orders of a
	## tick frame, at the cadence the engine keeps and back to back beside
	## it. The state: the cauldron half full laid with its pressure at 0
	## (19_016 particles: at this depth such a pool is no calm start, it
	## moves through the whole row) inside the vessel's walls, the skip on
	## as in the game; the apply hands nothing. Three rows a cadence, each
	## on a solver of its own after PLACE_WARM frames that are not kept:
	## the probe's order, the boundary first and then the tick frame's
	## substeps, whose call finds the apply just submitted; the other
	## order, the boundary after the tick's last substeps, where the
	## readback finds that frame's substeps just submitted; and the
	## probe's order with the wait taken right after each call, for the
	## device's time of a frame's substeps and of the apply in this scene,
	## which the waits of the first two rows are read against. The calls
	## of the first two rows return as the game's do, with their work out.
	## A row that awaits the engine's frames is not a kept cadence in every
	## frame: the tick frame holds the main thread longer than a 120 Hz
	## display's interval, and in some ticks the engine runs the frame after
	## it at once, which then finds the tick frame's work out. So each row
	## counts the frames the engine did not keep by their place in the tick,
	## and gives the wait and gate 1's figure for the frames it kept and for
	## the others apart (_place_lines).
	var frames := _frames(PLACE_FRAMES)
	var warm := _frames(PLACE_WARM)
	print("--- place: the solver alone, the wait by the frame's place in the tick in both orders of a tick frame: %d frames a row after %d of warm-up ---" % [
		frames, warm])
	var cadences: Array[Array] = [["one engine physics frame a frame", BY_ENGINE], ["the frames back to back", BACK_TO_BACK]]
	var orders: Array[Array] = [["the boundary (readback, apply) first, then the tick frame's substeps", false, false],
		["the boundary after the tick's last substeps", true, false],
		["the boundary first, the wait taken right after each call (the device's time)", false, true]]
	for pace in cadences:
		for order in orders:
			await process_frame
			var solver := _lone(_lone_top(), false, true)
			var cadence: int = pace[1]
			var tick_last: bool = order[1]
			var at_once: bool = order[2]
			var spans := await _lone_row(solver, warm, frames, cadence, 0, tick_last, at_once, false)
			_place_lines("%s; %s" % [pace[0], order[0]], spans, solver, tick_last, at_once)
			_release_lone(solver)
