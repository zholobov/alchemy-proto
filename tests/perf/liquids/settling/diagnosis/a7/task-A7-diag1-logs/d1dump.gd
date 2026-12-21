extends SceneTree
## Dumps the Jacobi inputs of the lone tracer's pool at substep N (skip off).

const P := preload("res://tests/unit/test_liquid_probes.gd")


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var n := int(OS.get_cmdline_user_args()[0])
	var built: Dictionary = P._scene(P.SCENE_SINK, false)
	var solver: LiquidTwinSolver = built["solver"]
	var s := solver.state
	for k in range(n):
		P._drive(solver, false, k, 1)
	s.trace = []
	s.dump_on = true
	s.trace_on = true
	P._drive(solver, false, n, 1)
	s.trace_on = false
	var t := solver.state
	var tr: int = built["tracer"]
	print("tracer cell (%d, %d), flips %d" % [t.particle(tr, 0) >> FixedMath.POS_SHIFT, t.particle(tr, 1) >> FixedMath.POS_SHIFT, s.trace.size()])
	quit(0)
