class_name TestUnitRunner
extends RefCounted
## Unit tests for the unit runner's own choices (the pass-speed plan's Task
## 0, decision L1): which suite a run is asked for (--suite=<name>, after
## the user arguments' "--"), which test files that name takes, and what
## the runner lists for a result a test handed back. Each reads the
## runner's static functions; none runs the runner, whose _init is the run.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const RUNNER := preload("res://tests/unit/run_unit_tests.gd")


static func run_tests() -> Array:
	return [
		_test_unit_runner_suite_of_args(),
		_test_unit_runner_wanted(),
		_test_unit_runner_checked_result(),
	]


static func _test_unit_runner_suite_of_args() -> Dictionary:
	## suite_of gives the value of the first argument that begins with
	## --suite=, the text after the "=", whatever stands before it:
	## ["--suite=test_heat_pass"] gives "test_heat_pass"; ["--parts",
	## "--suite=test_x.gd"] gives "test_x.gd", the ending kept (wanted
	## takes both forms). No such argument gives "", the whole suite: the
	## empty list, and ["--other"], an argument of another name. Break:
	## read only the first argument, drop the ".gd", or give anything but
	## "" when no --suite= is there.
	var named := RUNNER.suite_of(PackedStringArray(["--suite=test_heat_pass"]))
	var second := RUNNER.suite_of(PackedStringArray(["--parts", "--suite=test_x.gd"]))
	var none := RUNNER.suite_of(PackedStringArray())
	var other := RUNNER.suite_of(PackedStringArray(["--other"]))
	var ok := named == "test_heat_pass" and second == "test_x.gd" and none == "" and other == ""
	return H.result("unit_runner_suite_of_args", ok, "expected \"test_heat_pass\", \"test_x.gd\", \"\" and \"\"; got \"%s\", \"%s\", \"%s\" and \"%s\"" % [
		named, second, none, other])


static func _test_unit_runner_wanted() -> Dictionary:
	## wanted takes a file when no suite is named (""), or when the name is
	## the file's name with or without its ".gd": test_heat_pass.gd is
	## taken by "", "test_heat_pass" and "test_heat_pass.gd". Nothing else:
	## a prefix ("test_heat", which would also take test_heat_pass's
	## neighbours) and a part of the name ("heat_pass") are not. Break:
	## take every file whatever the name, match by prefix or by contains,
	## or take only one of the two forms.
	var got := [
		RUNNER.wanted("test_heat_pass.gd", ""),
		RUNNER.wanted("test_heat_pass.gd", "test_heat_pass"),
		RUNNER.wanted("test_heat_pass.gd", "test_heat_pass.gd"),
		RUNNER.wanted("test_heat_pass.gd", "test_heat"),
		RUNNER.wanted("test_heat_pass.gd", "heat_pass"),
	]
	var want := [true, true, true, false, false]
	return H.result("unit_runner_wanted", got == want, "expected %s; got %s" % [str(want), str(got)])


static func _test_unit_runner_checked_result() -> Dictionary:
	## checked hands a well-formed result on unchanged: {"name": "a",
	## "pass": true, "msg": "m"} comes back equal. Anything else becomes a
	## failing result named after the suite ("test_x.gd"): the empty
	## Dictionary (what a test that met a script error returns, whose
	## "pass" the print loop could not read), null (what each test of a
	## half-compiled suite returns), and a Dictionary short of "msg". Break:
	## pass every Dictionary on (the empty one then stops the print loop),
	## take a malformed result for a pass, or name the failure otherwise.
	var good := {"name": "a", "pass": true, "msg": "m"}
	var kept := RUNNER.checked(good, "test_x.gd")
	var empty := RUNNER.checked({}, "test_x.gd")
	var null_r := RUNNER.checked(null, "test_x.gd")
	var short := RUNNER.checked({"name": "a", "pass": true}, "test_x.gd")
	var ok: bool = kept == {"name": "a", "pass": true, "msg": "m"}
	ok = ok and empty["pass"] == false and empty["name"] == "test_x.gd"
	ok = ok and null_r["pass"] == false and short["pass"] == false
	return H.result("unit_runner_checked_result", ok, "expected the result kept and three failures named test_x.gd; got %s, %s, %s and %s" % [
		str(kept), str(empty), str(null_r), str(short)])
