extends SceneTree
## Spike 8 (spike 6's runner, copied): the law `lz` (amendment 3's LZ: the
## substep's flat stage with the four cures, the boundary's liq_merge_split with
## MS_LONE, both formed at setup from the arm) added.
## Spike 6, T2: the longest and the mean call of twelve substeps (record, submit,
## wait) on the 96x72 scenes, as task-20/scratch/submissions.gd.txt takes them, with
## the tree's settle stage and with the flat stage in the substep (the solver's
## substep rows are formed at setup from LiqSpike's arm), the laws alternating
## within a scene in one session. Windowed.
##   -- <scene>[:<law>,<law>...] ...   laws: tree, flat (F9), flatx (F9 + loudx)

const T := preload("res://tests/integration/liquids/test_liquid_scenarios_gpu.gd")
const TICKS := {"laid_scaled": 130, "poured": 160}
const ARMS := {"tree": "", "flat": "flat,change,both,paceup,paydue", "flatx": "flat,change,both,paceup,paydue,loudx",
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
	for arg in OS.get_cmdline_user_args():
		var parts := arg.split(":")
		var scene_name := parts[0]
		var laws := ["tree", "flat"]
		if parts.size() > 1:
			laws = Array(parts[1].split(","))
		var row: Array = []
		for r: Array in T.SCENES:
			if r[0] == scene_name:
				row = r
		var ticks: int = TICKS.get(scene_name, row[1])
		for law: String in laws:
			_one(scene_name, ticks, law)
	quit(0)
	return false


func _one(scene_name: String, ticks: int, law: String) -> void:
	LiqSpike.set_arm(ARMS[law])
	var before := TestLiquidParityTick.load_average()
	var t := T.scene(scene_name)
	var gpu := TestLiquidParityBoundary.on_device(t)
	if not gpu.available():
		print("T2 %s %s: no device" % [scene_name, law])
		return
	var longest := 0
	var longest_tick := -1
	var sum := 0
	var calls := 0
	var over_100 := 0
	var tick_longest := 0
	for _n in range(ticks):
		var t0 := Time.get_ticks_usec()
		if t.tick_index > 0:
			t.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
			gpu.settle()
			var whole := Time.get_ticks_usec() - t0
			sum += whole
			calls += 1
			if whole >= 100_000:
				over_100 += 1
			if whole > longest:
				longest = whole
				longest_tick = t.tick_index
		t.run_tick()
		tick_longest = maxi(tick_longest, Time.get_ticks_usec() - t0)
	print("T2 %s law %s (arm '%s'): %d ticks, the longest call of 12 %.1f ms at tick %d, the mean %.1f ms over %d calls, calls at or over 100 ms %d, the longest whole tick %.1f ms; [run, skipped] %s; hash %d; load before %s, after %s" % [
		scene_name, law, LiqSpike.arm(), ticks, longest / 1000.0, longest_tick, (sum / 1000.0) / maxi(calls, 1), calls, over_100, tick_longest / 1000.0,
		str([gpu.substeps_run(), gpu.substeps_skipped()]), t.state_hash(), before, TestLiquidParityTick.load_average()])
	gpu.cleanup()
