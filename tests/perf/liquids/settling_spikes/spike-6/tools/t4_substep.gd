extends SceneTree
## Spike 6, T4 beside t1_settle's stage-by-stage sums: the scene on the device
## under the tree's law to the hash point of the tick (profile_poured's way), its
## state read; then three more solvers, each set up under one law (the substep's
## rows follow LiqSpike at setup: tree, F9, F9 + loudx), and on each, from that
## one state uploaded awake: one substep as one submission (run_substeps(0, 1)
## and the wait), and the call of twelve (run_substeps(0, 12) and the wait).
## Three takes, the laws alternating. Windowed.
##   -- <scene> <tick>

const T := preload("res://tests/integration/liquids/test_liquid_scenarios_gpu.gd")
const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")
const ARMS := {"tree": "", "flat": "flat,change,both,paceup,paydue", "flatx": "flat,change,both,paceup,paydue,loudx"}
const TAKES := 3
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
	LiqSpike.set_arm("")
	var row: Array = []
	for r: Array in T.SCENES:
		if r[0] == scene_name:
			row = r
	var t := T.scene(scene_name)
	var run := C.begin(t, row[2])
	var gpu := TestLiquidParityBoundary.on_device(t)
	if not gpu.available():
		print("T4 no device")
		quit(0)
		return false
	var index := -1
	while index < at_tick:
		var at := C.advance(t, run)
		index = at["tick"]
	var s0 := gpu.download_state()
	gpu.cleanup()
	var solvers := {}
	for law: String in ARMS:
		LiqSpike.set_arm(ARMS[law])
		var made := LiquidGpuSolver.new()
		made.setup(t.world.width, t.world.height, t.props, t.run_seed)
		solvers[law] = made
	var one := {}
	var twelve := {}
	for take in range(TAKES):
		for law: String in ARMS:
			var g: LiquidGpuSolver = solvers[law]
			g.upload_state(LiquidParity.copy_of(s0))
			var t0 := Time.get_ticks_usec()
			g.run_substeps(0, 1)
			g.settle()
			var a := (Time.get_ticks_usec() - t0) / 1000.0
			g.upload_state(LiquidParity.copy_of(s0))
			t0 = Time.get_ticks_usec()
			g.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
			g.settle()
			var b := (Time.get_ticks_usec() - t0) / 1000.0
			if not one.has(law):
				one[law] = []
				twelve[law] = []
			one[law].append(a)
			twelve[law].append(b)
			print("T4 %s tick %d take %d law %s: one substep as one submission %.2f ms, the call of twelve %.2f ms; [run, skipped] %s; load %s" % [
				scene_name, index, take, law, a, b, str([g.substeps_run(), g.substeps_skipped()]), TestLiquidParityTick.load_average()])
	for law: String in ARMS:
		var a: Array = one[law]
		var b: Array = twelve[law]
		a.sort()
		b.sort()
		print("T4_SUM %s tick %d law %s over %d takes: one substep least %.2f middle %.2f; the call of twelve least %.2f middle %.2f" % [
			scene_name, index, law, TAKES, a[0], a[a.size() / 2], b[0], b[b.size() / 2]])
		(solvers[law] as LiquidGpuSolver).cleanup()
	quit(0)
	return false
