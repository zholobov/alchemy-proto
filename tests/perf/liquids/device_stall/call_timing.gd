extends SceneTree
## Windowed timing of the device's calls of twelve substeps on the 96x72
## scenes (settling amendment 3, K11; its Task F9: Task 20's submissions
## probe and spike 6's t2_submissions.gd brought to the tree, the tree's
## law alone). Run by hand under the probe lock on a quiet machine; it is
## in no runner and quits 0 whatever it finds: what it prints is a record
## (tests/perf/liquids/settling/logs/device/taskF9.md), not a verdict.
## Headless there is no device and it prints one line a scene saying so.
## Usage (a window opens; through the wrapper, which a -d run needs):
##   tests/godot_safe.sh --path . -d --script tests/perf/liquids/device_stall/call_timing.gd -- poured wash fill
##   tests/godot_safe.sh --path . -d --rendering-driver vulkan --script tests/perf/liquids/device_stall/call_timing.gd -- poured wash fill
## Arguments: the scenes of TestLiquidScenariosGpu.SCENES to run (all
## when none is named).
##
## Each scene runs on the device as TestLiquidScenariosGpu runs it unread
## (one call of twelve substeps a tick, then the tick's boundary): a call
## is timed from its record to the end of the wait for it (run_substeps,
## then settle), and the whole tick with its boundary. Printed a scene: the
## longest call and its tick, the mean over the calls, the calls at or over
## 100 ms (K11: none) and 500 ms, the longest whole tick, the substeps run
## and skipped, the hash at the end and the load before and after.

const T := preload("res://tests/integration/liquids/test_liquid_scenarios_gpu.gd")
const TICKS := {"laid_scaled": 130, "poured": 160}
var _started := false


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return true
	if _started:
		return false
	_started = true
	var only := OS.get_cmdline_user_args()
	for row: Array in T.SCENES:
		var scene_name: String = row[0]
		if not only.is_empty() and not only.has(scene_name):
			continue
		_one(scene_name, TICKS.get(scene_name, row[1]))
	quit(0)
	return false


func _one(scene_name: String, ticks: int) -> void:
	var before := TestLiquidParityTick.load_average()
	var t := T.scene(scene_name)
	var gpu := TestLiquidParityBoundary.on_device(t)
	if not gpu.available():
		print("CALL_TIMING %s: no device (headless?): nothing timed" % scene_name)
		return
	var longest := 0
	var longest_tick := -1
	var sum := 0
	var calls := 0
	var over_100 := 0
	var over_500 := PackedStringArray()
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
			if whole >= 500_000:
				over_500.append("%d: %.0f" % [t.tick_index, whole / 1000.0])
			if whole > longest:
				longest = whole
				longest_tick = t.tick_index
		t.run_tick()
		tick_longest = maxi(tick_longest, Time.get_ticks_usec() - t0)
	print("CALL_TIMING %s: %d ticks, the longest call of 12 (record, submit and wait) %.1f ms at tick %d, the mean %.1f ms over %d calls, calls at or over 100 ms %d, at or over 500 ms %d [%s], the longest whole tick with its boundary %.1f ms; [run, skipped] %s; hash %d; load before %s, after %s" % [
		scene_name, ticks, longest / 1000.0, longest_tick, (sum / 1000.0) / maxi(calls, 1), calls, over_100, over_500.size(), ", ".join(over_500),
		tick_longest / 1000.0, str([gpu.substeps_run(), gpu.substeps_skipped()]), t.state_hash(), before, TestLiquidParityTick.load_average()])
	gpu.cleanup()
