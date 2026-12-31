extends SceneTree
## Integration-test runner.
## Usage, windowed (the GPU tests need a local RenderingDevice, which only
## a run with a window has):
##   godot --path . -d --script tests/integration/run_integration_tests.gd
## and headless, where every GPU test is skipped and the tests that need
## no device run as they do windowed:
##   godot --path . --headless -d --script tests/integration/run_integration_tests.gd
##
## Each test script must expose:
##   static func run_test(tree: SceneTree) -> Dictionary
## where the returned Dictionary has keys: name, pass, msg.
## Tests may use `await` internally (the runner awaits each one).
## A test that hands back anything else (a run_test that met a script
## error returns an empty Dictionary, the typed return's default) is a
## failure named after its file, and the run goes on to its summary line
## (checked); tests/godot_safe.sh calls such a run invalid, for the script
## error.
##
## A result whose msg begins with SKIP is a skip (liquids design
## 2026-11-02, section 9: the GPU tests are "skipped headless with a
## printed SKIP line that the runner counts and reports, never a silent
## pass"; plan Task 17): it is printed as [SKIP] and counted as skipped,
## whatever its pass flag says, neither a pass nor a failure, and the
## summary line reads Total, Passed, Failed, Skipped. The run exits 1 when
## a test failed and 0 otherwise, so a headless run that skipped every
## GPU test exits 0 and says so in its last line.
##
## Windowed, every test listed below passes and the run exits 0. The legacy
## float scene's test (rb_obstacle_mask_blocks_liquid) failed from 73fef86
## on, the branch's fork point a098718 included, with 24 violations where
## 15 were allowed (ruling R88); its cause, in pflip_advect.glsl, was fixed
## on 2026-11-11 and it allows no violation now.

## Every test_*.gd under tests/integration, each once: the legacy float
## scene's test, then the liquid solver's GPU tests (liquids plan Tasks 17
## to 22), with the test of a refused substance table behind the smoke
## test: it holds the solvers' loud paths that need no device (the unit
## suite prints no error), so it passes headless too (ruling R137). A
## test is never left out to make a run pass
## (integration_runner_lists_every_test, in the unit suite, holds the list
## against the files).
const TEST_SCRIPTS: Array[String] = [
	"res://tests/integration/test_rb_obstacle_mask.gd",
	"res://tests/integration/liquids/test_liquid_gpu_smoke.gd",
	"res://tests/integration/liquids/test_liquid_table_refused.gd",
	"res://tests/integration/liquids/test_liquid_parity_stages.gd",
	"res://tests/integration/liquids/test_liquid_parity_tick.gd",
	"res://tests/integration/liquids/test_liquid_gpu_driver.gd",
	"res://tests/integration/liquids/test_liquid_parity_readback.gd",
	"res://tests/integration/liquids/test_liquid_parity_apply.gd",
	"res://tests/integration/liquids/test_liquid_parity_boundary.gd",
	"res://tests/integration/liquids/test_liquid_lost_read.gd",
	"res://tests/integration/liquids/test_liquid_scenarios_gpu.gd",
	"res://tests/integration/liquids/test_liquid_parity_layer.gd",
]


var _started := false


func _init() -> void:
	# Defer to _process so the scene tree is fully initialised and autoloads
	# (SubstanceRegistry) have had their _ready() called.
	pass


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return true
	if _started:
		return false
	_started = true
	# Run once, then the coroutine will call quit() when done.
	_run_all_tests()
	return false


static func status_of(result: Dictionary) -> String:
	## SKIP for a result whose msg begins with SKIP, whatever its pass flag
	## says; else PASS or FAIL by the flag.
	if str(result["msg"]).begins_with("SKIP"):
		return "SKIP"
	return "PASS" if result["pass"] else "FAIL"


static func tally_of(results: Array[Dictionary]) -> Array[int]:
	## [total, passed, failed, skipped] over the results, each counted once
	## by its status.
	var tally: Array[int] = [0, 0, 0, 0]
	for r in results:
		tally[0] += 1
		match status_of(r):
			"PASS":
				tally[1] += 1
			"FAIL":
				tally[2] += 1
			"SKIP":
				tally[3] += 1
	return tally


static func summary_of(tally: Array[int]) -> String:
	## The summary line of a tally.
	return "Total: %d  Passed: %d  Failed: %d  Skipped: %d" % [tally[0], tally[1], tally[2], tally[3]]


static func exit_code_of(tally: Array[int]) -> int:
	## The run's exit code: 1 when a test failed, else 0; a skip fails
	## nothing.
	return 0 if tally[2] == 0 else 1


static func checked(r: Variant, path: String) -> Dictionary:
	## A test's result as the print loop may read it (the unit runner's
	## checked is the model): the result itself when it is a Dictionary
	## holding name, pass and msg; otherwise a failure named after the
	## test's file saying what came back. A test that meets a script error
	## returns an empty Dictionary (the typed return's default), whose name
	## and msg the print loop could not read: the loop would stop before
	## the run's summary and its quit. The
	## msg begins with run_test(), never with what came back, so a failure
	## can never read as a skip.
	if r is Dictionary and (r as Dictionary).has_all(["name", "pass", "msg"]):
		return r
	return {"name": path, "pass": false, "msg": "run_test() returned %s, no result holding name, pass and msg (a script error in the test? read the console)" % str(r)}


func _run_all_tests() -> void:
	var results: Array[Dictionary] = []

	for path in TEST_SCRIPTS:
		var script := load(path)
		if not script:
			results.append({
				"name": path,
				"pass": false,
				"msg": "could not load script",
			})
			continue
		if not script.has_method("run_test"):
			results.append({
				"name": path,
				"pass": false,
				"msg": "missing static run_test(tree) method",
			})
			continue
		results.append(checked(await script.run_test(self), path))

	print("")
	print("=== Integration Test Results ===")
	print("")
	for r in results:
		print("  [%s] %s — %s" % [status_of(r), r["name"], r["msg"]])
	var tally := tally_of(results)

	print("")
	print(summary_of(tally))
	print("")

	quit(exit_code_of(tally))
