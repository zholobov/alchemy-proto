extends SceneTree
## Probe 6 of the liquids design (2026-11-02, section 10 item 6; plan Task
## 24 step 1, pulled forward to plan Task 22b): the idle cost of a pool in
## the cell world's passes. Headless, run by hand, not a unit test and in
## no runner; it quits 0 whatever its gate says (a FAIL is a figure for
## the report, not a crash).
## Usage:
##   godot --path . --headless --script tests/perf/liquids/idle_probe.gd
##   godot --path . --headless --script tests/perf/liquids/idle_probe.gd -- --parts
##
## The scene, as the plan states it: the sandbox's 96x72 iron vessel full
## of air at ambient (CellWorld's default size, Vessel.build, the unit
## fixture's substances) with water painted into rows 40 to 70 as
## OWNER_LIQUID: every open cell of those rows holds water ONE and
## nothing else, at ambient (its air gone, as a pool the solver's merge
## has entered holds none). No solver: the tick is the cell world's alone
## (no readback, no build, no handoffs, no apply), so that the three
## passes are measured over liquid that nothing moves. Before every tick
## the chunks that hold a painted cell are marked changed
## (ChunkSleep.mark_cell on every painted cell), which wakes them and
## their neighbours for the tick's passes: the plan's premise, a build
## that touches the pool's chunks at every tick. WARM_TICKS ticks are not
## kept (the first builds the gas field with every chunk awake), then
## TICKS ticks: the mean and the max of the heat, powder and gas passes,
## of the sleep flags and of the whole tick (CellTick.timings_us), and the
## chunks active in a tick. GATE: the whole tick under G6's budget, 2 ms,
## mean and max.
##
## Beside it, the same pool with no chunk marked: what the passes cost
## over a pool whose chunks nothing wakes, which is how the bridge's build
## leaves a pool whose merge did not change (it marks a cell only when
## the cell's portions or energy changed: LiquidBridge's header).
##
## With `-- --parts` the three passes are the timed ones
## (TimedHeatPass, TimedPowderPass, TimedGasPass): each prints the parts
## of its run and what it walked, and the scene's state hash is held to
## the one the passes themselves reach.

const H := preload("res://tests/unit/cell_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
## The painted rows, the plan's.
const FIRST_ROW := 40
const LAST_ROW := 70
## The ticks kept and the ticks before them that are not.
const TICKS := 100
const WARM_TICKS := 5
## G6's budget for the whole tick, in microseconds.
const BUDGET_US := 2000


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	var parts := OS.get_cmdline_user_args().has("--parts")
	print("=== liquids probe 6: idle_probe (the idle cost of a pool in the cell world's passes) ===")
	print(ProbeLines.environment())
	var marked := _run("the pool's chunks marked changed before every tick (the plan's probe)", true, false)
	_gate("probe 6, the whole tick with the pool's chunks marked changed", marked)
	var asleep := _run("the same pool with no chunk marked (a merge that did not change wakes nothing)", false, false)
	_gate("the same pool, no chunk marked", asleep)
	if parts:
		_run("the pool's chunks marked changed, the passes timed by their parts", true, true)
	print("=== done (load %s) ===" % ProbeLines.load_average())
	quit(0)


static func scene() -> Dictionary:
	## The probe's scene: {"tick": the CellTick over the vessel with the
	## pool painted, no solver; "painted": the painted cells, ascending}.
	var w := CellWorld.new()
	var p: CellProps = H.make_props()
	var v := Vessel.build(w, H.IRON)
	H.fill_air(w, p)
	var painted := PackedInt32Array()
	for y in range(FIRST_ROW, LAST_ROW + 1):
		for x in range(w.width):
			var cell := w.idx(x, y)
			if w.mask[cell] != CellWorld.MASK_OPEN:
				continue
			for s in range(w.count[cell]):
				w.amount[cell * CellWorld.SLOTS + s] = 0
			w.compact(cell)
			w.add_portion(cell, H.WATER, ONE, CellWorld.OWNER_LIQUID)
			w.set_ambient(cell, p)
			painted.append(cell)
	return {"tick": CellTick.new(w, p, v), "painted": painted}


func _run(label: String, mark: bool, parts: bool) -> PackedInt64Array:
	## One row: the scene run for WARM_TICKS and TICKS ticks, the painted
	## cells marked before each when `mark`; prints the passes' figures and
	## returns the whole tick's spans (microseconds).
	var made := scene()
	var t: CellTick = made["tick"]
	var painted: PackedInt32Array = made["painted"]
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
	var spans: Dictionary[String, PackedInt64Array] = {}
	for n in range(WARM_TICKS + TICKS):
		if mark:
			for cell in painted:
				t.sleep.mark_cell(cell)
		t.run_tick()
		if parts:
			heat.count()
			powder.census(t.world, t.sleep)
			gas.count()
		if n == WARM_TICKS - 1 and parts:
			heat.take()
			powder.take()
			gas.take()
		if n < WARM_TICKS:
			continue
		for key: String in ["sleep", "heat", "powder", "gas", "total"]:
			ProbeLines.note(spans, key, int(t.timings_us[key]))
		ProbeLines.note(spans, "active", t.sleep.active_count())
		ProbeLines.note(spans, "messages", t.messages.size())
	print("--- %s: %d cells of water in rows %d to %d, %d ticks after %d of warm-up ---" % [label, painted.size(), FIRST_ROW, LAST_ROW, TICKS, WARM_TICKS])
	print("  the whole tick: %s; heat %s; powder %s; gas %s; sleep flags %s" % [ProbeLines.time(spans["total"]), ProbeLines.time(spans["heat"]),
		ProbeLines.time(spans["powder"]), ProbeLines.time(spans["gas"]), ProbeLines.time(spans["sleep"])])
	print("  chunks active in a tick's passes %s of %d; messages a tick %s; the world's state hash after the last tick %d (load %s)" % [
		ProbeLines.count(spans["active"]), t.sleep.chunk_count, ProbeLines.count(spans["messages"]), t.world.state_hash(), ProbeLines.load_average()])
	if parts:
		ProbeLines.print_parts(heat.take(), powder.take(), gas.take())
	return spans["total"]


func _gate(label: String, values: PackedInt64Array) -> void:
	## One GATE line: the mean and the max of the whole tick against
	## BUDGET_US.
	var mean_us := ProbeLines.mean(values)
	var ok := mean_us < float(BUDGET_US) and ProbeLines.most(values) < BUDGET_US
	print("GATE %s (mean %.3f ms, max %.3f ms over %d, budget %.3f ms): %s" % [label, mean_us / 1000.0, ProbeLines.ms(ProbeLines.most(values)),
		values.size(), ProbeLines.ms(BUDGET_US), "PASS" if ok else "FAIL"])
