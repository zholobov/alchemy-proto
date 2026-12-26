extends SceneTree
## Spike 8 (spike 6's runner, copied): the laws are the tree's and LZ (the plan
## compiled with FLAT_LOUDX, which in this worktree holds the four cures of the
## settle stage), alternating within a take; nothing else changed.
## Spike 6, T1 and T4: the heavy substep's settle phases on the device, the
## tree's stage against the flat stage (F9) and the flat stage with loudx, in one
## session, alternating, three takes each. Windowed (needs a device).
##   -- <scene> <tick> [takes]      (poured 57, fill 52)
## The scene runs on the device under the tree's law to the hash point of the
## tick (profile_poured's way). That state is the start of every take: it is
## uploaded, the substep's stages before the settle stage run one by one by
## run_stage (each submitted and waited for; T4's figure, the first take's
## device state after liq_advect is the settle stage's input), then one law's
## settle stage phase by phase: the cell lists, then the tree's liq_settle_<p>,
## or the flat stage's plan and apply as two dispatches; and then liq_surface.
## Then, on the same input uploaded again, the law's stage whole as one
## submission (liq_settle, liq_flat, liq_flatx: the four phases with their
## lists). Each figure is a wall time of run_stage: record, submit, wait.

const T := preload("res://tests/integration/liquids/test_liquid_scenarios_gpu.gd")
const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")
const LAWS: Array[String] = ["tree", "lz"]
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
	var scene_name := args[0]
	var at_tick := int(args[1])
	var takes := int(args[2]) if args.size() > 2 else 3
	LiqSpike.set_arm("")
	var row: Array = []
	for r: Array in T.SCENES:
		if r[0] == scene_name:
			row = r
	var t := T.scene(scene_name)
	var run := C.begin(t, row[2])
	var gpu := TestLiquidParityBoundary.on_device(t)
	if not gpu.available():
		print("T1 no device")
		quit(0)
		return false
	var began := Time.get_ticks_msec()
	var index := -1
	while index < at_tick:
		var at := C.advance(t, run)
		index = at["tick"]
	var s0 := gpu.download_state()
	print("T1 %s at the hash point of tick %d after %d ms (the tree's law on the device); live %d; load %s" % [scene_name, index,
		Time.get_ticks_msec() - began, s0.live, TestLiquidParityTick.load_average()])
	var s_pre: LiquidState = null
	var figures := {}
	for take in range(takes):
		for law in LAWS:
			gpu.upload_state(LiquidParity.copy_of(s0))
			var rest := 0.0
			for stage in LiquidDispatchPlan.SUBSTEP_STAGES:
				if stage == "liq_settle":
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
				if law == "tree":
					var ms := _timed(gpu, "liq_settle_%d" % phase)
					plan += ms
					phases.append("%.2f" % ms)
				else:
					var name := "liq_flatx"
					var p_ms := _timed(gpu, "%s_plan_%d" % [name, phase])
					var a_ms := _timed(gpu, "liq_flat_apply_%d" % phase)
					plan += p_ms
					apply += a_ms
					phases.append("%.2f+%.2f" % [p_ms, a_ms])
			var surface := _timed(gpu, "liq_surface")
			gpu.upload_state(LiquidParity.copy_of(s_pre))
			var whole_name := {"tree": "liq_settle", "lz": "liq_flatx"}[law] as String
			var whole := _timed(gpu, whole_name)
			var load_now := TestLiquidParityTick.load_average()
			print("T1 %s tick %d take %d law %s: settle phases %.2f ms (plan %.2f, apply %.2f; by phase %s), lists before them %.2f ms, the stage whole as one submission (%s) %.2f ms; T4 the substep's other stages: before the settle stage %.2f ms, liq_surface %.2f ms, sum %.2f ms; load %s" % [
				scene_name, index, take, law, plan + apply, plan, apply, ", ".join(phases), lists, whole_name, whole, rest, surface, rest + surface, load_now])
			var key := law
			if not figures.has(key):
				figures[key] = {"phases": [], "whole": [], "rest": [], "lists": [], "plan": [], "apply": []}
			figures[key]["phases"].append(plan + apply)
			figures[key]["whole"].append(whole)
			figures[key]["rest"].append(rest + surface)
			figures[key]["lists"].append(lists)
			figures[key]["plan"].append(plan)
			figures[key]["apply"].append(apply)
	for law in LAWS:
		var f: Dictionary = figures[law]
		var line := PackedStringArray()
		for what in ["phases", "plan", "apply", "lists", "whole", "rest"]:
			var v: Array = f[what]
			v.sort()
			line.append("%s least %.2f middle %.2f" % [what, v[0], v[v.size() / 2]])
		print("T1_SUM %s tick %d law %s over %d takes: %s" % [scene_name, index, law, takes, "; ".join(line)])
	gpu.cleanup()
	print("T1 done (load %s)" % TestLiquidParityTick.load_average())
	quit(0)
	return false


func _timed(gpu: LiquidGpuSolver, stage: String) -> float:
	var t0 := Time.get_ticks_usec()
	gpu.run_stage(stage, 0)
	return (Time.get_ticks_usec() - t0) / 1000.0
