extends SceneTree
## Headless probe of the cell tick's CPU side at the game's size with
## liquid in the world (liquids design 2026-11-02, G6 and sections 3, 7.3
## and 7.4; plan Task 22b, ruling R132): what the bridge's build, its
## apply, the handoff pass and the three passes cost the main thread a
## tick, part by part. Run by hand; not a unit test and in no runner. It
## quits 0.
## Usage:
##   godot --path . --headless --script tests/perf/liquids/bridge_probe.gd
##   godot --path . --headless --script tests/perf/liquids/bridge_probe.gd -- --parts
##   godot --path . --headless --script tests/perf/liquids/bridge_probe.gd -- --only=rest,moving
##
## No solver is run: the twin takes seconds a tick at 96x72 and a device
## is not headless. The bridge's cost is a function of the world and the
## readback, so a stub (StubLiquidSolver, the unit suite's double) hands
## the bridge readbacks laid here, as the twin hands its own: one laid,
## the same object at every tick with its flows emptied, the held
## readback of a solver asleep; two laid, each in turn, a built readback
## at every tick. The stub answers lost(), unusable() and table_fault()
## as a healthy solver does and takes the apply, the mask and nothing
## else: it runs no substep and follows no edit, so a laid readback's
## energies are the laid ones at every tick, and the solver's own cost
## (its readback's 0.95 ms on the device, its apply) is in no figure
## here: tests/perf/liquids/gpu_probe.gd has the real thing.
##
## The world of every scene: the sandbox's 96x72 iron vessel full of air
## at ambient (Vessel.build, the unit fixture's substances) under a
## CellTick whose bridge is the timed one (TimedLiquidBridge). The pool
## of the scenes is the cauldron half full: the open cells of rows 38 to
## 70, 2377 of them (the pool gpu_probe lays at rest), whose air is
## taken out before the first tick where the cell is laid full, as
## LiquidScenarios96.lay does. The pools are laid by LaidPools.
##
## The scenes (each WARM_TICKS ticks that are not kept, then TICKS):
##   rest     the pool at rest: every cell of it water ONE in one merge
##            slot (eight particles of an eighth), at ambient; one
##            readback, the held one at every tick but the first.
##   moving   the same pool moving: two readbacks of the same matter
##            handed in turn (LaidPools.moving says how they differ and
##            how many cells of them do, against the counts the windowed
##            probe read off the half-full cauldron itself).
##   layered  a deep layered pool at rest, water on mercury: rows 38 to
##            53 water, rows 55 to 70 mercury, and in row 54 both, half
##            a cell each (two merge slots a cell); one readback.
##   layered_moving  the layered pool with its surface and its
##            interface moving, by the pattern of `moving`.
##   empty    no liquid: a readback with no slot, the held one.
## For each: the mean and the max of the whole tick, of the readback
## taken, the build, the bridge's apply, the handoffs, heat, powder, gas
## and the sleep flags (CellTick.timings_us and the timed bridge's
## spans; the inputs are in none), with what the build did (the bridge's
## own counts of builds run and builds skipped, where it keeps them),
## the chunks active in the passes, the edits sent, the messages, and the
## world's state hash after the last tick: a scene is a pure function of
## what is laid, so the hash of a scene is the same number before and
## after a change that moves no result.
##
## With `-- --parts` every scene is run once more with the timed passes
## (TimedHeatPass, TimedPowderPass, TimedGasPass), which print where each
## pass's time is and what it walked; that run's state hash is held to
## the scene's own.

const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")

## The ticks kept of a scene and the ticks before them that are not.
const TICKS := 100
const WARM_TICKS := 20
## G6's budget for the readback and the build of a tick, in microseconds,
## and the device's built readback on Metal, which is in that budget and
## not in a figure here (tests/perf/liquids/REPORT.md, the Task 22a part).
const BUDGET_US := 2000
const DEVICE_READBACK_US := 950
## The scenes by name, in the order they are run.
const SCENES: PackedStringArray = ["rest", "moving", "layered", "layered_moving", "empty"]


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	var parts := OS.get_cmdline_user_args().has("--parts")
	var only := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.substr(7).split(",")
	print("=== liquids: bridge_probe (the tick's CPU side at 96x72, a stub solver handing laid readbacks) ===")
	print(ProbeLines.environment())
	for scene_name in SCENES:
		if not only.is_empty() and not only.has(scene_name):
			continue
		var hash_plain := _run(scene_name, false)
		if parts:
			var hash_timed := _run(scene_name, true)
			print("  the timed passes ran the scene's own ticks: the two state hashes are %s (%d and %d)" % [
				"equal" if hash_plain == hash_timed else "NOT EQUAL", hash_plain, hash_timed])
	print("=== done (load %s) ===" % ProbeLines.load_average())
	quit(0)


func _scene(scene_name: String) -> Dictionary:
	## The scene's tick with its readbacks laid on its stub, and a line
	## that says what is laid.
	var t := LaidPools.new_tick()
	var stub := t.solver as StubLiquidSolver
	var said := ""
	match scene_name:
		"rest":
			stub.laid = [LaidPools.resting(t, false)]
			said = "the cauldron half full at rest: %d cells of water ONE in rows %d to %d, one readback, the held one from the second tick on" % [
				LaidPools.cells(t).size(), LaidPools.TOP_ROW, C.WELL_ROW]
		"layered":
			stub.laid = [LaidPools.resting(t, true)]
			said = "a deep layered pool at rest: water in rows %d to %d, half a cell of water and half of mercury in row %d, mercury in rows %d to %d, %d cells; one readback, the held one from the second tick on" % [
				LaidPools.TOP_ROW, LaidPools.MERCURY_TOP_ROW - 2, LaidPools.MERCURY_TOP_ROW - 1, LaidPools.MERCURY_TOP_ROW, C.WELL_ROW,
				LaidPools.cells(t).size()]
		"moving", "layered_moving":
			var layered := scene_name == "layered_moving"
			var laid := LaidPools.moving(t, layered)
			stub.laid = [laid["first"], laid["second"]]
			said = "%s: %s" % ["the layered pool moving" if layered else "the cauldron half full and moving", str(laid["said"])]
		"empty":
			stub.laid = [LaidPools.blank(t)]
			said = "no liquid: a readback that names no cell, the held one from the second tick on"
	return {"tick": t, "said": said}


func _run(scene_name: String, parts: bool) -> int:
	## One scene: its ticks run, its figures printed; returns the world's
	## state hash after the last tick. With `parts` the three passes are
	## the timed ones and their parts are printed too.
	var made := _scene(scene_name)
	var t: CellTick = made["tick"]
	var bridge := t.bridge as TimedLiquidBridge
	var heat: TimedHeatPass = null
	var powder: TimedPowderPass = null
	var gas: TimedGasPass = null
	if parts:
		heat = TimedHeatPass.new()
		powder = TimedPowderPass.new()
		gas = TimedGasPass.new()
		t.heat = heat
		t.powder = powder
		t.gas = gas
	for _n in range(WARM_TICKS):
		t.run_tick()
	bridge.take()
	if parts:
		heat.take()
		powder.take()
		gas.take()
	var spans: Dictionary[String, PackedInt64Array] = {}
	for _n in range(TICKS):
		var began := Time.get_ticks_usec()
		t.run_tick()
		ProbeLines.note(spans, "tick", Time.get_ticks_usec() - began)
		if parts:
			heat.count()
			powder.census(t.world, t.sleep)
			gas.count()
		for key: String in ["sleep", "heat", "powder", "gas", "handoffs", "total"]:
			ProbeLines.note(spans, key, int(t.timings_us[key]))
		ProbeLines.note(spans, "active", t.sleep.active_count())
		ProbeLines.note(spans, "sent", t.bridge.sent.size())
		ProbeLines.note(spans, "requests", t.world.spawn_requests.size())
		ProbeLines.note(spans, "messages", t.messages.size())
	spans.merge(bridge.take())
	var liquid := 0
	var shared := 0
	for cell in range(t.world.cell_count):
		if t.world.liquid_amount(cell, t.props) > 0:
			liquid += 1
			if t.world.gas_quantity(cell) > 0:
				shared += 1
	var state_hash := t.world.state_hash()
	print("--- %s%s: %s ---" % [scene_name, ", the passes timed by their parts" if parts else "", str(made["said"])])
	print("  %d ticks after %d of warm-up; the world holds liquid in %d cells, %d of them with gas beside it; its state hash after the last tick %d" % [
		TICKS, WARM_TICKS, liquid, shared, state_hash])
	print("  the whole tick on the main thread: %s (CellTick's own total, the inputs out: %s)" % [ProbeLines.time(ProbeLines.of(spans, "tick")),
		ProbeLines.time(ProbeLines.of(spans, "total"))])
	print("    the readback taken (the stub's call: no device and no solver's work in it): %s" % ProbeLines.time(ProbeLines.of(spans, "bridge_readback")))
	print("    the bridge's build alone (the world's side): %s; %s" % [ProbeLines.time(ProbeLines.of(spans, "bridge_build")), _per_cell(spans, "bridge_build", liquid)])
	print("    the bridge's apply (the stub's own call is nothing): %s; %s" % [ProbeLines.time(ProbeLines.of(spans, "apply")), _per_cell(spans, "apply", liquid)])
	print("    the handoffs: %s; heat %s; powder %s; gas %s; the sleep flags %s" % [ProbeLines.time(ProbeLines.of(spans, "handoffs")),
		ProbeLines.time(ProbeLines.of(spans, "heat")), ProbeLines.time(ProbeLines.of(spans, "powder")), ProbeLines.time(ProbeLines.of(spans, "gas")),
		ProbeLines.time(ProbeLines.of(spans, "sleep"))])
	print("    the bridge's builds since the scene was laid: %s; chunks active in a tick's passes %s of %d; edits sent a tick %s; spawn requests a tick %s; messages a tick %s" % [
		_bridge_counts(t), ProbeLines.count(ProbeLines.of(spans, "active")), t.sleep.chunk_count, ProbeLines.count(ProbeLines.of(spans, "sent")),
		ProbeLines.count(ProbeLines.of(spans, "requests")), ProbeLines.count(ProbeLines.of(spans, "messages"))])
	var build := ProbeLines.of(spans, "bridge_build")
	var under := ProbeLines.mean(build) + float(DEVICE_READBACK_US) < float(BUDGET_US) and ProbeLines.most(build) + DEVICE_READBACK_US < BUDGET_US
	print("    against G6's budget (the readback and the build %.3f ms a tick, the device's built readback %.3f ms of it): the build alone leaves the pair %s the budget (load %s)" % [
		ProbeLines.ms(BUDGET_US), ProbeLines.ms(DEVICE_READBACK_US), "under" if under else "over", ProbeLines.load_average()])
	if parts:
		ProbeLines.print_parts(heat.take(), powder.take(), gas.take())
	return state_hash


static func _per_cell(spans: Dictionary[String, PackedInt64Array], span: String, cells: int) -> String:
	## "a us a cell of liquid" for a span's mean over the cells holding
	## liquid, or that there is none.
	if cells == 0:
		return "no cell holds liquid"
	return "%.2f us a cell of liquid" % (ProbeLines.mean(ProbeLines.of(spans, span)) / float(cells))


static func _bridge_counts(t: CellTick) -> String:
	## "ran a, skipped b" for the builds of the tick's bridge since it was
	## made (the bridge's own counts), or "not counted" on a bridge that
	## keeps none.
	var ran: Variant = t.bridge.get("builds_run")
	var skipped: Variant = t.bridge.get("builds_skipped")
	if ran == null or skipped == null:
		return "not counted (this bridge keeps no count)"
	return "ran %d, skipped %d as the identity" % [int(ran), int(skipped)]
