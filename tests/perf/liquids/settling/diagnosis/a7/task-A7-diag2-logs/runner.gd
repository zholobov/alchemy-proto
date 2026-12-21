extends SceneTree
## Diagnosis 2 runner (scratch): runs named static test functions of a
## suite under tests/unit and prints each result's pass and message.
## Arguments: <suite file> <function>[:figures] ...


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var suite: GDScript = load("res://tests/unit/" + args[0])
	for k in range(1, args.size()):
		var fn := args[k]
		var started := Time.get_ticks_msec()
		var r: Variant
		if fn.ends_with(":figures"):
			r = suite.call(fn.trim_suffix(":figures"), {})
		else:
			r = suite.call(fn)
		var d: Dictionary = r
		print("RESULT %s %s (%d ms): %s" % [d["name"], "PASS" if d["pass"] else "FAIL", Time.get_ticks_msec() - started, str(d["msg"])])
	quit(0)
