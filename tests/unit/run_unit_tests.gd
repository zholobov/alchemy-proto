extends SceneTree
## Headless unit-test runner.
## Usage: tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd
## (under -d the entry points run through the wrapper alone: see its header).


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	var total := 0
	var passed := 0
	var failed := 0
	var results: Array[Dictionary] = []

	# Discover and run all test_*.gd files in res://tests/unit/.
	var dir := DirAccess.open("res://tests/unit/")
	if not dir:
		print("ERROR: cannot open res://tests/unit/")
		quit(1)
		return

	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name.begins_with("test_") and file_name.ends_with(".gd"):
			var path := "res://tests/unit/" + file_name
			var script := load(path)
			if script and script.has_method("run_tests"):
				var suite_results: Variant = script.run_tests()
				if not suite_results is Array:
					results.append(_null_result(file_name, "run_tests() returned no Array"))
				else:
					for r in suite_results:
						results.append(r if r is Dictionary else _null_result(file_name, "a test returned no Dictionary"))
		file_name = dir.get_next()
	dir.list_dir_end()

	# Print results.
	print("")
	print("=== Unit Test Results ===")
	print("")
	for r in results:
		total += 1
		var status: String
		if r["pass"]:
			passed += 1
			status = "PASS"
		else:
			failed += 1
			status = "FAIL"
		print("  [%s] %s — %s" % [status, r["name"], r["msg"]])

	print("")
	print("Total: %d  Passed: %d  Failed: %d" % [total, passed, failed])
	print("")

	quit(0 if failed == 0 else 1)


func _null_result(suite: String, why: String) -> Dictionary:
	## A failure standing in for a result the suite did not produce: a suite
	## whose dependency failed to parse returns null from each of its tests.
	return {"name": suite, "pass": false, "msg": why + " (half-compiled suite? read the console for the parse error)"}
