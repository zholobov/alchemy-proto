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
		_test_unit_runner_results_of_a_script(),
		_test_unit_runner_unlisted_tests(),
		_test_unit_runner_every_suite_lists_its_tests(),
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


static func _test_unit_runner_results_of_a_script() -> Dictionary:
	## results_of lists what one suite file gives, from what load handed
	## back for it. Each script is made here in memory (GDScript.new(), its
	## source_code, reload()), never a file that does not parse, whose
	## printed parse error would make the wrapper call the run invalid.
	## (a) null, a file that did not load: not an Object, so one result,
	## {"name": "test_x.gd", "pass": false, "msg": "the file did not load
	## (read the console)"}, the file's own name and results_of's text.
	## (b) a script of "extends RefCounted" alone, which parses and has no
	## run_tests (a file that does not parse loads as such a script, the
	## hole's log shows): one result, the file's name, pass false and the
	## text "the script has no run_tests() (a parse error? read the
	## console)". (c) a run_tests returning 7, no Array: _null_result's
	## failure, {"name": "test_x.gd", "pass": false, "msg": "run_tests()
	## returned no Array" + " (half-compiled suite? read the console for the
	## parse error)"}. (d) a run_tests returning [{"name": "a", "pass":
	## true, "msg": "m"}, {}]: each through checked, so two results, the
	## first the well-formed Dictionary itself and the second what checked
	## gives for {}, which lacks all three keys: pass false, name
	## "test_x.gd". (e) a run_tests returning []: one result, {"name":
	## "test_x.gd", "pass": false, "msg": "run_tests() returned an empty
	## Array: the suite lists no test"}. (f) a run_tests returning
	## [_test_a()], _test_a giving {"name": "a", "pass": true, "msg": "m"},
	## beside a _test_b it does not list: that result, then {"name":
	## "test_x.gd", "pass": false, "msg": "_test_b is defined and not
	## listed in run_tests()"}. Each case is an exact equality on the Array
	## returned. Break: results_of returning an empty Array for null
	## (mutation-12-1, (a) got []), for a script with no run_tests, the hole
	## itself (mutation-12-2, (b) got []), for a run_tests that returns no
	## Array (mutation-12-3, (c) got []), or for a run_tests that returns []
	## ((e) got []): each one-suite run of test_unit_runner lists this test
	## [FAIL] and reads "Total: 6  Passed: 5  Failed: 1"; or unlisted_tests
	## giving an empty list ((f) got the one result): this test and
	## unit_runner_unlisted_tests [FAIL], "Total: 6  Passed: 4  Failed: 2".
	var no_suite := GDScript.new()
	no_suite.source_code = "extends RefCounted\n"
	var no_suite_err := no_suite.reload()
	var seven := GDScript.new()
	seven.source_code = "extends RefCounted\n\n\nstatic func run_tests() -> int:\n\treturn 7\n"
	var seven_err := seven.reload()
	var two := GDScript.new()
	two.source_code = "extends RefCounted\n\n\nstatic func run_tests() -> Array:\n\treturn [{\"name\": \"a\", \"pass\": true, \"msg\": \"m\"}, {}]\n"
	var two_err := two.reload()
	var empty := GDScript.new()
	empty.source_code = "extends RefCounted\n\n\nstatic func run_tests() -> Array:\n\treturn []\n"
	var empty_err := empty.reload()
	var unlisted := GDScript.new()
	unlisted.source_code = ("extends RefCounted\n\n\nstatic func run_tests() -> Array:\n\treturn [_test_a()]\n\n\n"
		+ "static func _test_a() -> Dictionary:\n\treturn {\"name\": \"a\", \"pass\": true, \"msg\": \"m\"}\n\n\n"
		+ "static func _test_b() -> Dictionary:\n\treturn {}\n")
	var unlisted_err := unlisted.reload()

	var got_a := RUNNER.results_of(null, "test_x.gd")
	var got_b := RUNNER.results_of(no_suite, "test_x.gd")
	var got_c := RUNNER.results_of(seven, "test_x.gd")
	var got_d := RUNNER.results_of(two, "test_x.gd")
	var got_e := RUNNER.results_of(empty, "test_x.gd")
	var got_f := RUNNER.results_of(unlisted, "test_x.gd")
	var want_a: Array[Dictionary] = [{"name": "test_x.gd", "pass": false, "msg": "the file did not load (read the console)"}]
	var want_b: Array[Dictionary] = [{"name": "test_x.gd", "pass": false, "msg": "the script has no run_tests() (a parse error? read the console)"}]
	var want_c: Array[Dictionary] = [{"name": "test_x.gd", "pass": false, "msg": "run_tests() returned no Array (half-compiled suite? read the console for the parse error)"}]
	var want_e: Array[Dictionary] = [{"name": "test_x.gd", "pass": false, "msg": "run_tests() returned an empty Array: the suite lists no test"}]
	var want_f: Array[Dictionary] = [
		{"name": "a", "pass": true, "msg": "m"},
		{"name": "test_x.gd", "pass": false, "msg": "_test_b is defined and not listed in run_tests()"},
	]
	var ok := no_suite_err == OK and seven_err == OK and two_err == OK and empty_err == OK and unlisted_err == OK
	ok = ok and got_a == want_a and got_b == want_b and got_c == want_c
	ok = ok and got_d.size() == 2 and got_d[0] == {"name": "a", "pass": true, "msg": "m"}
	ok = ok and got_d.size() == 2 and got_d[1]["pass"] == false and got_d[1]["name"] == "test_x.gd"
	ok = ok and got_e == want_e and got_f == want_f
	return H.result("unit_runner_results_of_a_script", ok, "expected (a) %s, (b) %s, (c) %s, (d) the good result then a failure named test_x.gd, (e) %s and (f) %s; reload gave %d, %d, %d, %d, %d; got %s, %s, %s, %s, %s and %s" % [
		str(want_a), str(want_b), str(want_c), str(want_e), str(want_f), no_suite_err, seven_err, two_err, empty_err, unlisted_err,
		str(got_a), str(got_b), str(got_c), str(got_d), str(got_e), str(got_f)])


static func _test_unit_runner_unlisted_tests() -> Dictionary:
	## unlisted_tests gives, in the text's order, the _test_ functions a
	## text defines at a line's head that the body of its run_tests does
	## not call. Five texts, each an exact equality on the list returned.
	## t1: run_tests calls _test_a and holds _test_b behind a "#":
	## ["_test_b", "_test_c"] (a call in a comment is no call, a func that is
	## not static is a test too, _helper_test_d is no test's name). t2, no
	## run_tests: ["_test_a"]. t3: _test_a called from another function, not
	## from run_tests: ["_test_a"]. t4: two calls on one line, one with an
	## argument: []. t5: run_tests calls not_test_a and _test_ab, neither a
	## call of _test_a: ["_test_a"]. Break: the comment not taken off a line
	## (t1 gives ["_test_c"]), the body read to the text's end (t3 gives
	## []), or the test before the name's head dropped (t5 gives []).
	var t1 := ("extends RefCounted\n\n\nstatic func run_tests() -> Array:\n\treturn [\n\t\t_test_a(),\n\t\t# _test_b(),\n\t]\n\n\n"
		+ "static func _test_a() -> Dictionary:\n\treturn {}\n\n\nstatic func _test_b() -> Dictionary:\n\treturn {}\n\n\n"
		+ "func _test_c() -> Dictionary:\n\treturn {}\n\n\nstatic func _helper_test_d() -> int:\n\treturn 0\n")
	var t2 := "extends RefCounted\n\n\nstatic func _test_a() -> Dictionary:\n\treturn {}\n"
	var t3 := ("extends RefCounted\n\n\nstatic func run_tests() -> Array:\n\treturn []\n\n\n"
		+ "static func other() -> Dictionary:\n\treturn _test_a()\n\n\nstatic func _test_a() -> Dictionary:\n\treturn {}\n")
	var t4 := ("extends RefCounted\n\n\nstatic func run_tests() -> Array:\n\tvar figures := {}\n\treturn [_test_a(figures), _test_b()]\n\n\n"
		+ "static func _test_a(_f: Dictionary) -> Dictionary:\n\treturn {}\n\n\nstatic func _test_b() -> Dictionary:\n\treturn {}\n")
	var t5 := ("extends RefCounted\n\n\nstatic func run_tests() -> Array:\n\treturn [not_test_a(), _test_ab()]\n\n\n"
		+ "static func _test_a() -> Dictionary:\n\treturn {}\n\n\nstatic func _test_ab() -> Dictionary:\n\treturn {}\n\n\n"
		+ "static func not_test_a() -> Dictionary:\n\treturn {}\n")
	var got := [
		RUNNER.unlisted_tests(t1),
		RUNNER.unlisted_tests(t2),
		RUNNER.unlisted_tests(t3),
		RUNNER.unlisted_tests(t4),
		RUNNER.unlisted_tests(t5),
	]
	var want := [
		PackedStringArray(["_test_b", "_test_c"]),
		PackedStringArray(["_test_a"]),
		PackedStringArray(["_test_a"]),
		PackedStringArray(),
		PackedStringArray(["_test_a"]),
	]
	return H.result("unit_runner_unlisted_tests", got == want, "expected %s; got %s" % [str(want), str(got)])


static func _test_unit_runner_every_suite_lists_its_tests() -> Dictionary:
	## Every file test_*.gd of res://tests/unit/, its text read from disk,
	## holds a run_tests (a line that begins "func run_tests(" or "static
	## func run_tests(") and unlisted_tests gives it an empty list; more
	## than 70 files are read. A helper that is not a test is not named
	## _test_..., so a function of that name left out of run_tests is a test
	## that never runs. Break: define a _test_ function in a suite and leave
	## it out of that suite's run_tests (the file and the name are listed).
	var found := PackedStringArray()
	var read := 0
	for file_name in DirAccess.get_files_at("res://tests/unit/"):
		if not (file_name.begins_with("test_") and file_name.ends_with(".gd")):
			continue
		var text := FileAccess.get_file_as_string("res://tests/unit/" + file_name)
		read += 1
		if not (text.begins_with("func run_tests(") or text.begins_with("static func run_tests(")
				or text.contains("\nfunc run_tests(") or text.contains("\nstatic func run_tests(")):
			found.append("%s: no run_tests" % file_name)
		for test_name in RUNNER.unlisted_tests(text):
			found.append("%s: %s" % [file_name, test_name])
	var ok := read > 70 and found.is_empty()
	return H.result("unit_runner_every_suite_lists_its_tests", ok, "expected more than 70 files read, each with a run_tests and no test left out of it; read %d, found %s" % [
		read, str(found)])
