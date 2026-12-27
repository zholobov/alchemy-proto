extends RefCounted
## The entry guard: a Godot run of this project must never abort the
## engine (the owner's rule of 2026-12-13).
##
## Under -d, the local debugger that makes the analyzer's warnings print, a
## script error enters the debugger's console. With stdin at end of file
## the console takes its quit path, which reads the main loop with no null
## check (Godot 4.6, core/debugger/local_debugger.cpp, LocalDebugger::debug),
## and the main loop is null while the --script file loads and while its
## _init runs. The engine then aborts and the system logs a crash.
##
## Two halves keep that from happening, and each test here holds one:
##   - tests/godot_safe.sh feeds the debugger an endless "c" (continue), so
##     the quit path is never taken, marks its runs with GODOT_SAFE=1, and
##     calls a run that met a script error invalid;
##   - every script entry point (a file under tests/ or tools/ that extends
##     SceneTree or MainLoop) refuses, as the first statement of the first
##     function the engine calls in it, to run under a debugger without
##     that mark, before it can load or call anything that could fail.
## A directory holding a .gdignore is no part of the project and is not
## walked (the settling spikes' records).

const ROOTS: Array[String] = ["res://tests/", "res://tools/"]
const WRAPPER := "res://tests/godot_safe.sh"
const GUARD := "\tif EngineDebugger.is_active() and OS.get_environment(\"GODOT_SAFE\") != \"1\":\n"
const ENTRY_FUNCTIONS: Array[String] = ["func _init() -> void:\n", "func _process(_delta: float) -> bool:\n"]
const ENTRY_BASES: Array[String] = ["extends SceneTree", "extends MainLoop"]


static func run_tests() -> Array:
	return [
		_test_entry_points_refuse_a_bare_debugger(),
		_test_wrapper_keeps_the_debugger_from_its_quit_path(),
	]


static func is_entry(text: String) -> bool:
	## Whether a script's text is an entry point: its first line names the
	## main loop's class as its base.
	var first := text.get_slice("\n", 0).strip_edges()
	return ENTRY_BASES.has(first)


static func is_guarded(text: String) -> bool:
	## Whether an entry point refuses a bare debugger before anything else:
	## the guard's line stands directly under the signature of _init or of
	## _process.
	for signature in ENTRY_FUNCTIONS:
		if text.contains("\n" + signature + GUARD):
			return true
	return false


static func scripts_under(dir_path: String) -> PackedStringArray:
	## The .gd files of a directory and of every directory under it, by
	## sorted names, a directory holding a .gdignore left out with all
	## under it.
	var paths := PackedStringArray()
	if FileAccess.file_exists(dir_path + ".gdignore"):
		return paths
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return paths
	var files := dir.get_files()
	files.sort()
	for file_name in files:
		if file_name.ends_with(".gd"):
			paths.append(dir_path + file_name)
	var subs := dir.get_directories()
	subs.sort()
	for sub in subs:
		paths.append_array(scripts_under(dir_path + sub + "/"))
	return paths


static func _test_entry_points_refuse_a_bare_debugger() -> Dictionary:
	## Every entry point under tests/ and tools/ carries the guard as the
	## first statement of _init or of _process, the two gate runners among
	## them. The checker proves itself: a guarded text passes, the same
	## text with the guard one statement late does not, and a suite (no
	## main loop for a base) is no entry point. Break: add a probe that
	## extends SceneTree without the guard, or move a runner's guard below
	## its first load.
	var entries := PackedStringArray()
	var bare := PackedStringArray()
	for root in ROOTS:
		for path in scripts_under(root):
			var text := FileAccess.get_file_as_string(path)
			if not is_entry(text):
				continue
			entries.append(path)
			if not is_guarded(text):
				bare.append(path)
	var guarded_fixture := "extends SceneTree\n\n\nfunc _init() -> void:\n" + GUARD + "\t\tquit(2)\n\t\treturn\n\tload(\"res://x.gd\")\n"
	var late_fixture := "extends SceneTree\n\n\nfunc _init() -> void:\n\tload(\"res://x.gd\")\n" + GUARD + "\t\tquit(2)\n\t\treturn\n"
	var suite_fixture := "extends RefCounted\n\n\nstatic func run_tests() -> Array:\n\treturn []\n"
	var proves := (is_entry(guarded_fixture) and is_guarded(guarded_fixture)
		and is_entry(late_fixture) and not is_guarded(late_fixture)
		and not is_entry(suite_fixture))
	var ok := (bare.is_empty() and proves and entries.size() >= 19
		and entries.has("res://tests/unit/run_unit_tests.gd")
		and entries.has("res://tests/integration/run_integration_tests.gd")
		and entries.has("res://tests/perf/liquids/settling/settling_run96.gd"))
	var msg := "expected every entry point of at least 19 guarded, the two gate runners and the settling probe's 96 by 72 runner among them, and the checker proved on its fixtures (true); got %d entry point(s), %d bare: %s; proved %s" % [
		entries.size(), bare.size(), "; ".join(bare), str(proves)]
	return {"name": "guard_entry_points_refuse_a_bare_debugger", "pass": ok, "msg": msg}


static func _test_wrapper_keeps_the_debugger_from_its_quit_path() -> Dictionary:
	## The wrapper's three load-bearing lines stand: it marks its runs for
	## the guard, it feeds Godot's stdin the debugger's "continue" without
	## end, and it stops a run by SIGKILL (which logs no crash), never by a
	## signal the engine would turn into an abort. Break: run Godot with
	## stdin closed, or drop the mark.
	var text := FileAccess.get_file_as_string(WRAPPER)
	var marks := text.contains("\nexport GODOT_SAFE=1\n")
	var feeds := text.contains("\nyes c 2>/dev/null | \"$bin\" \"$@\" > \"$log\" 2>&1 &\n")
	var kills := text.contains("kill -KILL \"$pid\"")
	var ok := marks and feeds and kills
	var msg := "expected the wrapper to mark its runs (true), feed the debugger \"c\" without end (true) and stop a run by SIGKILL (true); got %s, %s, %s" % [
		str(marks), str(feeds), str(kills)]
	return {"name": "guard_wrapper_keeps_the_debugger_from_its_quit_path", "pass": ok, "msg": msg}
