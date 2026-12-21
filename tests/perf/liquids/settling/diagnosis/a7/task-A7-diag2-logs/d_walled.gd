extends SceneTree
## Diagnosis 2 driver (scratch): items 2, 3 and 4's scenes with their
## cell's two floor neighbours made iron walls before the first tick
## (TestLiquidBridgeRest._wall_up, the solver's obstacles set again), run
## three ways as the tests run them; prints the clauses' row, the counts
## and what each test reads.
## Arguments: <scene: refused|carried|five>


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var scene := OS.get_cmdline_user_args()[0]
	var R: GDScript = load("res://tests/unit/test_liquid_bridge_rest.gd")
	var make := func(mode: int) -> CellTick:
		var t: CellTick
		var walls: Array[int] = []
		if scene == "five":
			t = R.call("_five_keys", mode)
			walls = [50, 52]
		else:
			t = R.call("_full_cell", mode, scene == "carried")
			walls = [49, 51]
		R.call("_wall_up", t.world, t.props, walls)
		t.solver.set_obstacles(t.world.mask)
		return t
	var script: Array = [8]
	if scene == "carried":
		script = [6, Callable(R, "_free_two"), 4]
	elif scene == "five":
		script = [6]
	var result: Dictionary = R.call("run_alike", make, script)
	var ticks: Array = result["ticks"]
	var fast: CellTick = ticks[0]
	var w := fast.world
	var extra := ""
	if scene == "five":
		extra = "portions %s messages %s" % [str(load("res://tests/unit/liquid_test_helpers.gd").call("liquid_portions", w, 51)), str(fast.messages)]
	else:
		extra = "handed %s messages %s steam %d water %d" % [str(fast.bridge.ledger.handed), str(fast.messages), int(load("res://tests/unit/cell_test_helpers.gd").call("total_amount", w, 5)), int(load("res://tests/unit/cell_test_helpers.gd").call("total_amount", w, 4))]
	print("WALLED %s: alike %s; %s; %s" % [scene, str(R.call("_alike", result)), str(R.call("_said", result)), extra])
	quit(0)
