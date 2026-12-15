extends SceneTree
## Scratch (controller, diagnosis round, R205): a twin-form scene, a line
## every `every` ticks: the top rows' fills and types, the particles with
## a velocity, the type flips of the row named since the last line.
## args: scene ticks every row


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var scene := str(args[0])
	var ticks := int(args[1])
	var every := int(args[2])
	var row := int(args[3])
	var solver: LiquidTwinSolver = SettlingScenes.build_twin(scene)
	var s := solver.state
	print("WIDTH TRACE %s: %d x %d, live %d, variant %d" % [scene, s.width, s.height, solver.live_count(), LiqNormalise.diag_variant()])
	var last := PackedInt32Array()
	last.resize(s.width)
	var flips := 0
	var first_sleep := -1
	for t in range(ticks):
		var skipped0 := solver.substeps_skipped()
		for k in range(LiquidConstants.SUBSTEPS_PER_TICK):
			solver.run_substeps(k, 1)
			for x in range(s.width):
				var ty := s.type[row * s.width + x]
				if t + k > 0 and ty != last[x]:
					flips += 1
				last[x] = ty
		if solver.substeps_skipped() - skipped0 == LiquidConstants.SUBSTEPS_PER_TICK and first_sleep < 0:
			first_sleep = t
		if (t + 1) % every == 0 or t == ticks - 1:
			var nonzero := 0
			var top := 0
			for i in range(s.live):
				if s.particle(i, LiquidConstants.W_AMOUNT) == 0:
					continue
				var v := maxi(absi(s.particle(i, LiquidConstants.W_VEL_X)), absi(s.particle(i, LiquidConstants.W_VEL_Y)))
				if v != 0:
					nonzero += 1
					top = maxi(top, v)
			var line := ""
			var fluid := 0
			for x in range(s.width):
				var c := row * s.width + x
				if s.obstacle[c] == 1:
					continue
				line += " %d%s" % [s.fill_all[c] / 1024, "F" if s.type[c] == LiquidConstants.TYPE_FLUID else "a"]
				if s.type[c] == LiquidConstants.TYPE_FLUID:
					fluid += 1
			print("tick %d: nonzero %d top %d, row %d fluid cells %d, type flips since the last line %d | fills (1/1024 cell):%s" % [t, nonzero, top, row, fluid, flips, line])
			flips = 0
	print("FIRST SLEEP %d" % first_sleep)
	quit(0)
