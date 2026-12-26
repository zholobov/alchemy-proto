extends SceneTree
## Spike 8 (spike 6's runner, copied): the arm `lz` (amendment 3's LZ) added, and
## the scene `pour2` (spk_run96's w:pour2:Oil:Water: 60 ticks of oil, then 30 of
## water from tick 130). The ticks are given on the command line (the reference
## CRSR line's ticks_run).
## Spike 6, check 2: a 96x72 scene of TestLiquidScenariosGpu run to its ticks by
## LiquidScenarios96.advance (one call of twelve substeps a tick), on the twin or
## on the device, under the arm given, printing at each tick's hash point the
## full hash (LiquidScenarios96.hash_of: the world, the solver, what waits in the
## bridge) and the solver state's own hash. Two runs' HASH lines are compared
## line for line outside Godot.
##   -- <twin|device> <arm: f9|f9x|tree> <scene> [ticks]
## The device's substep runs the flat stage when the arm holds `flat` (the
## solver's rows follow LiqSpike at setup); the twin's LiquidTwinSolver runs
## LiqSettleFlat under the same switch.

const T := preload("res://tests/integration/liquids/test_liquid_scenarios_gpu.gd")
const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")
const TICKS := {"laid_scaled": 130, "poured": 160}
const ARMS := {"tree": "", "f9": "flat,change,both,paceup,paydue", "f9x": "flat,change,both,paceup,paydue,loudx",
	"lz": "flat,change,both,paceup,paydue,loudx,liqfall,lone,loudway,rounds4,seatshare"}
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
	var on_device := args[0] == "device"
	LiqSpike.set_arm(ARMS[args[1]])
	var scene_name := args[2]
	var row: Array = [scene_name, 0, false]
	for r: Array in T.SCENES:
		if r[0] == scene_name:
			row = r
	var ticks: int = int(args[3]) if args.size() > 3 else int(TICKS.get(scene_name, row[1]))
	var t: CellTick = _pour2() if scene_name == "pour2" else T.scene(scene_name)
	var run := C.begin(t, row[2])
	if on_device:
		var gpu := TestLiquidParityBoundary.on_device(t)
		if not gpu.available():
			print("HASHES no device")
			quit(0)
			return false
	var t0 := Time.get_ticks_msec()
	var index := -1
	for _n in range(ticks):
		var at := C.advance(t, run)
		index = at["tick"]
		var s: LiquidState = at["state"]
		var solver := LiquidTwinSolver.new()
		solver.state = s
		print("HASH %s %s tick %d full %d state %d live %d" % [scene_name, args[1], index, C.hash_of(t, s), solver.state_hash(), s.live])
	print("HASHES %s %s on the %s: %d ticks in %d ms; arm '%s'; books %s; final hash %d" % [scene_name, args[1], "device" if on_device else "twin", ticks,
		Time.get_ticks_msec() - t0, LiqSpike.arm(), str(run["books"]), t.state_hash()])
	if on_device:
		(t.solver as LiquidGpuSolver).cleanup()
	quit(0)
	return false


func _pour2() -> CellTick:
	## spk_run96.gd's w:pour2:Oil:Water.
	var t := SettlingScenes._pour("Oil")
	var nozzle := SandboxSpigot.nozzle_of(t.world, t.vessel)
	var aim := SettlingScenes._aim(nozzle)
	var sub := t.props.id_of("Water")
	t.apply_inputs([SandboxSpigot.event(130, nozzle, aim, sub, true), SandboxSpigot.event(160, nozzle, aim, sub, false)])
	return t
