extends SceneTree
## Diagnosis 3: loads a save into a width box and lists, for rows
## --rows (comma separated), each cell's live particles (index:amount),
## from column --x0 to --x1.

func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var o := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			o[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
	var solver := SettlingScenes.build_twin(str(o["scene"]))
	var f := FileAccess.open(str(o["load"]), FileAccess.READ)
	solver.load(f.get_var())
	f.close()
	var s := solver.state
	var x0 := int(o.get("x0", "1"))
	var x1 := int(o.get("x1", str(s.width - 2)))
	for row in str(o.get("rows", "3,4")).split(","):
		var y := int(row)
		for x in range(x0, x1 + 1):
			var c := y * s.width + x
			var parts := PackedStringArray()
			var fill := 0
			for i in range(s.live):
				var a := s.particle(i, LiquidConstants.W_AMOUNT)
				if a > 0 and s.cell_of_particle(i) == c:
					parts.append("p%d:%d" % [i, a])
					fill += a
			print("CELL (%d,%d) fill %d n %d | %s" % [x, y, fill, parts.size(), " ".join(parts)])
	quit(0)
