extends SceneTree
## Headless unit-test runner.
## Usage: tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd
## (under -d the entry points run through the wrapper alone: see its header).
## One suite: add `-- --suite=<file name>` (with or without its .gd); such a
## run says PARTIAL RUN at its head and before its totals and is never a
## run of record.


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	var suite := suite_of(OS.get_cmdline_user_args())
	if suite != "":
		print(_partial_line(suite))
	var total := 0
	var passed := 0
	var failed := 0
	var matched := 0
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
		if file_name.begins_with("test_") and file_name.ends_with(".gd") and wanted(file_name, suite):
			matched += 1
			var path := "res://tests/unit/" + file_name
			results.append_array(results_of(load(path), file_name))
		file_name = dir.get_next()
	dir.list_dir_end()

	if matched == 0 and suite != "":
		print("ERROR: no suite named %s" % suite)
		quit(1)
		return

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
	if suite != "":
		print(_partial_line(suite))
	print("Total: %d  Passed: %d  Failed: %d" % [total, passed, failed])
	print("")

	quit(0 if failed == 0 else 1)


static func results_of(script: Variant, file_name: String) -> Array[Dictionary]:
	## What the run lists for one suite file, given what `load` handed back
	## for it. Null (the file did not load) and a script with no run_tests
	## (a file that does not parse loads as such a script, its parse error
	## in the console) each give one failing result named after the file,
	## so the file counts in the totals; a run_tests that returns no Array
	## gives _null_result's failure; each result it returns goes through
	## checked.
	var listed: Array[Dictionary] = []
	if not script is Object:
		listed.append({"name": file_name, "pass": false, "msg": "the file did not load (read the console)"})
		return listed
	if not (script as Object).has_method("run_tests"):
		listed.append({"name": file_name, "pass": false, "msg": "the script has no run_tests() (a parse error? read the console)"})
		return listed
	var suite_results: Variant = script.run_tests()
	if not suite_results is Array:
		listed.append(_null_result(file_name, "run_tests() returned no Array"))
		return listed
	for r in suite_results:
		listed.append(checked(r, file_name))
	return listed


static func _null_result(suite: String, why: String) -> Dictionary:
	## A failure standing in for a result the suite did not produce: a suite
	## whose dependency failed to parse returns null from each of its tests.
	return {"name": suite, "pass": false, "msg": why + " (half-compiled suite? read the console for the parse error)"}


static func suite_of(args: PackedStringArray) -> String:
	## The suite a run is asked for: the value of the first user argument
	## --suite=<name>; "" (every suite) when there is none.
	for arg in args:
		if arg.begins_with("--suite="):
			return arg.substr("--suite=".length())
	return ""


static func wanted(file_name: String, suite: String) -> bool:
	## Whether a run asked for `suite` runs the test file `file_name`: every
	## file when no suite is named, else the file whose name is the suite's,
	## with or without its .gd.
	return suite == "" or file_name == suite or file_name == suite + ".gd"


static func checked(r: Variant, suite: String) -> Dictionary:
	## A test's result as the print loop may read it: the result itself when
	## it is a Dictionary holding name, pass and msg; otherwise a failure
	## named after the suite saying what came back. A test that meets a
	## script error returns an empty Dictionary, whose "pass" the print loop
	## could not read: the loop would stop before the run's quit.
	if r is Dictionary and (r as Dictionary).has_all(["name", "pass", "msg"]):
		return r
	return {"name": suite, "pass": false, "msg": "a test returned %s, no result holding name, pass and msg (a script error in the test, or a half-compiled suite? read the console)" % str(r)}


func _partial_line(suite: String) -> String:
	return "PARTIAL RUN: suite %s only; not a run of record" % suite
