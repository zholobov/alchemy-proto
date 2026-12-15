extends SceneTree
## Scratch (controller, 2026-12-14, R215): a sink scene's tracer a tick:
## its cell, its velocity, its sink credit, and the pressure and inv_rho
## of its cell and of the cells above and below. args: scene ticks
func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var scene := str(args[0])
	var ticks := int(args[1])
	var solver: LiquidTwinSolver = SettlingScenes.build_twin(scene)
	var tr: Dictionary = SettlingScenes.tracer(solver, scene)
	var s := solver.state
	var i: int = tr["particles"][0]
	print("SINK TRACE %s variant %d tracer %d target row %d" % [scene, LiqNormalise.diag_variant(), i, tr["target_row"]])
	for t in range(ticks):
		var moved := 0
		var up := 0
		var last := s.cell_of_particle(i)
		for k in range(LiquidConstants.SUBSTEPS_PER_TICK):
			solver.run_substeps(k, 1)
			var c := s.cell_of_particle(i)
			if c != last:
				moved += 1
				if c < last:
					up += 1
				last = c
		var c2 := s.cell_of_particle(i)
		var w := s.width
		print("tick %d cell (%d,%d) amount %d vel (%d,%d) credit %d | cell changes %d (up or sideways-left %d) | p above/here/below %d %d %d | inv %d %d %d | fill here %d" % [t, c2 % w, c2 / w,
			s.particle(i, LiquidConstants.W_AMOUNT), s.particle(i, LiquidConstants.W_VEL_X), s.particle(i, LiquidConstants.W_VEL_Y), s.particle(i, LiquidConstants.W_SINK_CREDIT), moved, up,
			s.p[c2 - w], s.p[c2], s.p[mini(c2 + w, s.cell_count - 1)], s.inv_rho[c2 - w], s.inv_rho[c2], s.inv_rho[mini(c2 + w, s.cell_count - 1)], s.fill_all[c2]])
	quit(0)
