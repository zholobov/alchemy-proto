extends SceneTree
## Windowed timing of the device's settle stage (settling amendment 3, K11;
## its Task F9: spike 6's t1_settle.gd brought to the tree's names, the
## flat law alone). Run by hand under the probe lock on a quiet machine; it
## is in no runner and quits 0 whatever it finds: what it prints is a
## record (tests/perf/liquids/settling/logs/device/taskF9.md), not a
## verdict. Headless there is no device and it prints one line saying so.
## Usage (a window opens; through the wrapper, which a -d run needs):
##   tests/godot_safe.sh --path . -d --script tests/perf/liquids/device_stall/settle_timing.gd -- poured 57 3
##   tests/godot_safe.sh --path . -d --rendering-driver vulkan --script tests/perf/liquids/device_stall/settle_timing.gd -- poured 57 3
## Arguments: <scene> <tick> [takes], a scene of TestLiquidScenariosGpu.
## SCENES (K11's is poured at tick 57, three takes).
##
## The scene runs on the device to the hash point of the tick, as the
## windowed scenes run it (LiquidScenarios96.begin and advance). That
## state is the start of every take: it is uploaded, the substep's stages
## before the settle stage run one by one by run_stage (each recorded,
## submitted and waited for), and the device's state there, the first
## take's, is the settle stage's input for every take after. Then the
## settle stage phase by phase: the cell lists, then liq_settle_plan_<p>
## and liq_settle_apply_<p> as two dispatches each, timed apart; then
## liq_surface. Then, on the same input uploaded again, the stage whole as
## one submission (liq_settle_flat: the four phases with their lists).
## Each figure is a wall time of run_stage: record, submit, wait. K11 reads
## the four phases' plan and apply dispatches, the middle of the takes, at
## most 3.0 ms.

const T := preload("res://tests/integration/liquids/test_liquid_scenarios_gpu.gd")
const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")
const SETTLE := "liq_settle_flat"
var _started := false


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return true
	if _started:
		return false
	_started = true
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		print("SETTLE_TIMING usage: -- <scene> <tick> [takes]")
		quit(0)
		return false
	var scene_name := args[0]
	var at_tick := int(args[1])
	var takes := int(args[2]) if args.size() > 2 else 3
	var row: Array = []
	for r: Array in T.SCENES:
		if r[0] == scene_name:
			row = r
	if row.is_empty():
		print("SETTLE_TIMING no scene %s among TestLiquidScenariosGpu.SCENES" % scene_name)
		quit(0)
		return false
	var t := T.scene(scene_name)
	var run := C.begin(t, row[2])
	var gpu := TestLiquidParityBoundary.on_device(t)
	if not gpu.available():
		print("SETTLE_TIMING no device (headless?): nothing timed")
		quit(0)
		return false
	var began := Time.get_ticks_msec()
	var index := -1
	while index < at_tick:
		var at := C.advance(t, run)
		index = at["tick"]
	var s0 := gpu.download_state()
	print("SETTLE_TIMING %s at the hash point of tick %d after %d ms; live %d; load %s" % [scene_name, index,
		Time.get_ticks_msec() - began, s0.live, TestLiquidParityTick.load_average()])
	var s_pre: LiquidState = null
	var figures := {"phases": [], "plan": [], "apply": [], "lists": [], "whole": [], "rest": []}
	for take in range(takes):
		gpu.upload_state(LiquidParity.copy_of(s0))
		var rest := 0.0
		for stage in LiquidDispatchPlan.SUBSTEP_STAGES:
			if stage == SETTLE:
				break
			rest += _timed(gpu, stage)
		if s_pre == null:
			s_pre = gpu.download_state()
		gpu.upload_state(LiquidParity.copy_of(s_pre))
		var lists := 0.0
		var plan := 0.0
		var apply := 0.0
		var phases := PackedStringArray()
		for phase in range(LiqSettle.PHASES):
			lists += _timed(gpu, "liq_cell_lists")
			var p_ms := _timed(gpu, "liq_settle_plan_%d" % phase)
			var a_ms := _timed(gpu, "liq_settle_apply_%d" % phase)
			plan += p_ms
			apply += a_ms
			phases.append("%.2f+%.2f" % [p_ms, a_ms])
		var surface := _timed(gpu, "liq_surface")
		gpu.upload_state(LiquidParity.copy_of(s_pre))
		var whole := _timed(gpu, SETTLE)
		print("SETTLE_TIMING %s tick %d take %d: settle phases %.2f ms (plan %.2f, apply %.2f; by phase %s), lists before them %.2f ms, the stage whole as one submission (%s) %.2f ms; the substep's other stages: before the settle stage %.2f ms, liq_surface %.2f ms, sum %.2f ms; load %s" % [
			scene_name, index, take, plan + apply, plan, apply, ", ".join(phases), lists, SETTLE, whole, rest, surface, rest + surface,
			TestLiquidParityTick.load_average()])
		figures["phases"].append(plan + apply)
		figures["plan"].append(plan)
		figures["apply"].append(apply)
		figures["lists"].append(lists)
		figures["whole"].append(whole)
		figures["rest"].append(rest + surface)
	var line := PackedStringArray()
	for what in ["phases", "plan", "apply", "lists", "whole", "rest"]:
		var v: Array = figures[what]
		v.sort()
		line.append("%s least %.2f middle %.2f" % [what, v[0], v[v.size() / 2]])
	print("SETTLE_TIMING_SUM %s tick %d over %d takes: %s" % [scene_name, index, takes, "; ".join(line)])
	gpu.cleanup()
	print("SETTLE_TIMING done (load %s)" % TestLiquidParityTick.load_average())
	quit(0)
	return false


func _timed(gpu: LiquidGpuSolver, stage: String) -> float:
	var t0 := Time.get_ticks_usec()
	gpu.run_stage(stage, 0)
	return (Time.get_ticks_usec() - t0) / 1000.0
