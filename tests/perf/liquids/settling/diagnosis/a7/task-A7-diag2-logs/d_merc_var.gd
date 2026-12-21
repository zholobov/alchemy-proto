extends SceneTree
## Diagnosis 2 driver (scratch): water laid on mercury three ways, as
## rest_water_laid_on_mercury_three_ways runs it, with the mercury of the
## seven floor cells painted at <floor eighths> eighths of a cell in place
## of a whole cell (the well's stays whole). Prints the row of clauses,
## the counts and the peak of cells holding two liquids' portions.
## Arguments: <floor eighths> <ticks>


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var eighths := int(args[0])
	var ticks := int(args[1])
	var R: GDScript = load("res://tests/unit/test_liquid_bridge_rest.gd")
	var L: GDScript = load("res://tests/unit/liquid_test_helpers.gd")
	var H: GDScript = load("res://tests/unit/cell_test_helpers.gd")
	var one := FixedMath.FRAC_ONE
	var make := func(mode: int) -> CellTick:
		var t: CellTick = L.call("cauldron", 16, 12)
		var mercury: int = H.get("MERCURY")
		var water: int = H.get("WATER")
		var events := [{"tick": 0, "type": "paint", "cell": 168, "substance": mercury, "amount": one, "owner": CellWorld.OWNER_LIQUID}]
		for x in range(5, 12):
			events.append({"tick": 0, "type": "paint", "cell": t.world.idx(x, 9), "substance": mercury, "amount": eighths * (one / 8), "owner": CellWorld.OWNER_LIQUID})
		var layer: Array[int] = [8, 8, 8, 8, 8, 8, 8, 8, 2, 0, 0]
		for k in range(11):
			if layer[k] > 0:
				events.append({"tick": 10, "type": "paint", "cell": t.world.idx(3 + k, 8), "substance": water, "amount": layer[k] * (one / 8), "owner": CellWorld.OWNER_LIQUID})
		t.apply_inputs(events)
		return R.call("dress", t, mode)
	var peak: Array[int] = [0]
	var per_tick: Array[int] = []
	var note := func(state: Dictionary, mode: int) -> void:
		if mode == 0:
			var t: CellTick = state["tick"]
			var n: int = R.call("_two_keyed", t)
			peak[0] = maxi(peak[0], n)
			per_tick.append(n)
	var script: Array = []
	for _n in range(ticks):
		script.append(1)
		script.append(note)
	var result: Dictionary = R.call("run_alike", make, script)
	print("FLOOR EIGHTHS %d: alike %s; %s; peak two-liquid cells %d; per tick %s" % [eighths, str(R.call("_alike", result)), str(R.call("_said", result)), peak[0], str(per_tick)])
	quit(0)
