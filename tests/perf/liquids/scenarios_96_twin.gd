extends SceneTree
## Headless runner of the twelve 96x72 scenes on the twin, judged by the
## windowed scenario test's own functions (TestLiquidScenariosGpu: scene,
## facts, judge, golden_of): the way that test's pins are taken since the
## settling plan's Task 20 (ruling R319). The state the device reads back
## is the twin's word for word, so every figure the judges read is one
## the twin gives, but one: "the readbacks that took the slow road", a
## count of the device's (-1 on the twin, which builds no readback buffer),
## which is set apart here by its name. Run by hand; not a unit test and
## in no runner. It quits 0 when no other clause fails and every scene's
## hash is its pin, else 1.
## Usage (headless; the twin takes 2 to 17 seconds a tick at this size,
## about 17 minutes for the twelve; under -d through tests/godot_safe.sh):
##   tests/godot_safe.sh --path . --headless -d --script tests/perf/liquids/scenarios_96_twin.gd
##   tests/godot_safe.sh --path . --headless -d --script tests/perf/liquids/scenarios_96_twin.gd -- laid bubble
##   tests/godot_safe.sh --path . --headless -d --script tests/perf/liquids/scenarios_96_twin.gd -- --skip-off
##
## With --skip-off (settling amendment 3's Task F9) the twin runs every
## substep whatever its verdict (LiquidTwinSolver.skip_enabled false, the
## test switch of P5): a pin is taken with the skip on and must hash the
## same with it off. The judges' clauses that count substeps run and
## skipped then fail by design; the line that counts is each scene's hash
## against its pin, and the runner's last line counts the hashes that
## differ (it quits 0 when none does).
## A line a scene (SCENES_TWIN): its ticks, the hash at its last hash
## point against its pin (GOLDEN_96_*), [substeps run, skipped, readbacks
## built], the tick from which it is asleep and the first hash point at
## rest; for the four rest scenes the rest clauses left unmet
## (LiquidScenarios96.rest_clauses); then each failing clause (a pin that
## differs from the twin's figure shows there, with both); and at the end
## the count of failing clauses other than the device-only one.

const T := preload("res://tests/integration/liquids/test_liquid_scenarios_gpu.gd")
const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")
## The one clause of judge_common the twin cannot give.
const DEVICE_ONLY := "the readbacks that took the slow road"
const REST_SCENES: Array[String] = ["fill", "fill_10", "laid_scaled", "poured"]

var _started := false


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: under a debugger this probe runs only through tests/godot_safe.sh")
		quit(2)
		return true
	if _started:
		return false
	_started = true
	quit(_run(OS.get_cmdline_user_args()))
	return false


func _run(args: PackedStringArray) -> int:
	## The scenes of SCENES (those named in the arguments, or all), each
	## judged, with the twin's skip off under --skip-off; returns the exit
	## code.
	var skip_off := args.has("--skip-off")
	var only := PackedStringArray()
	for arg in args:
		if arg != "--skip-off":
			only.append(arg)
	var hashes_off := 0
	var others := 0
	var device_only := 0
	var judged := 0
	for row: Array in T.SCENES:
		var scene_name: String = row[0]
		if not only.is_empty() and not only.has(scene_name):
			continue
		var ticks: int = row[1]
		var began := Time.get_ticks_msec()
		var t := T.scene(scene_name)
		if skip_off:
			(t.solver as LiquidTwinSolver).skip_enabled = false
		var run := C.begin(t, row[2])
		var f := T.facts(scene_name, t, run, ticks, row[3])
		var failures := PackedStringArray()
		T.judge(scene_name, f, failures)
		if int(f["hash"]) != T.golden_of(scene_name):
			failures.append("%s: the hash at the last hash point is %d, not the pin %d" % [scene_name, f["hash"], T.golden_of(scene_name)])
			hashes_off += 1
		judged += 1
		print("SCENES_TWIN %s: %d ticks in %d ms, hash %d against the pin %d, run %s, asleep from %d, first at rest %d" % [scene_name, ticks,
			Time.get_ticks_msec() - began, f["hash"], T.golden_of(scene_name), str(f["run"]), T.asleep_from(f), C.rest_index(f)])
		if REST_SCENES.has(scene_name):
			print("SCENES_TWIN %s: the rest clauses unmet %s" % [scene_name, str(C.rest_clauses(scene_name, f))])
		for line in failures:
			if line.contains(DEVICE_ONLY):
				device_only += 1
				print("SCENES_TWIN %s: device-only, not the twin's to give: %s" % [scene_name, line])
			else:
				others += 1
				print("SCENES_TWIN %s: FAILING %s" % [scene_name, line])
	print("SCENES_TWIN %d scene(s) judged; %d failing clause(s) other than the device-only one; %d device-only line(s)" % [judged, others,
		device_only])
	if skip_off:
		print("SCENES_TWIN skip off: %d hash(es) of %d differ from the pins" % [hashes_off, judged])
		return 0 if hashes_off == 0 and judged > 0 else 1
	return 0 if others == 0 and judged > 0 else 1
