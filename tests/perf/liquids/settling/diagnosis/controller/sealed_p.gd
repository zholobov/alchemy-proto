extends SceneTree
## Scratch (controller, diagnosis round, R205): odd:sealed, the fills and
## the stage 8 pressure by cell after each of the first ticks.


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var solver: LiquidTwinSolver = SettlingScenes.build_twin("odd:sealed")
	var s := solver.state
	for t in range(4):
		solver.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
		LiqCellLists.run(s)
		print("after tick %d (run %d, skipped %d): fill | pressure | 256 * max(0, p)" % [t, solver.substeps_run(), solver.substeps_skipped()])
		for y in range(1, s.height - 1):
			var a := ""
			var b := ""
			var w := ""
			for x in range(1, s.width - 1):
				var c := y * s.width + x
				var fill := 0
				for k in range(s.cell_start[c], s.cell_start[c + 1]):
					fill += s.particle(s.cell_particles[k], LiquidConstants.W_AMOUNT)
				a += "%9d" % fill
				b += "%8d" % s.p[c]
				w += "%9d" % (256 * maxi(0, s.p[c]))
			print("  %s |%s |%s" % [a, b, w])
	quit(0)
