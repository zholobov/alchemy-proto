extends SceneTree
## Diagnosis 1b: the lone tracer's pool on this tree, run to rest or a
## limit; per substep the flag's setters (instrumented copy).

const P := preload("res://tests/unit/test_liquid_probes.gd")


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var limit := int(args[0]) if args.size() > 0 else 6000
	var built: Dictionary = P._scene(P.SCENE_SINK, true)
	var solver: LiquidTwinSolver = built["solver"]
	var tracer: int = built["tracer"]
	var s := solver.state
	var rest := -1
	var clear_first := -1
	var last_sp := -1
	var last_jac := -1
	var prev_hash := solver.state_hash()
	var last_hash_change := -1
	for k in range(limit):
		s.trace = []
		s.trace_on = true
		var r := P._drive(solver, false, k, 1)
		s.trace_on = false
		var nsp := 0
		var njac := 0
		var jmax := 0
		var stages := {}
		for e in s.trace:
			if e[0] == "sp":
				nsp += 1
				stages[e[1]] = int(stages.get(e[1], 0)) + 1
			else:
				njac += 1
				jmax = maxi(jmax, absi(int(e[5]) - int(e[4])))
		if nsp > 0:
			last_sp = k
		if njac > 0:
			last_jac = k
		var h := solver.state_hash()
		if h != prev_hash:
			last_hash_change = k
		prev_hash = h
		if clear_first < 0 and s.changed[1 - s.flag] == 0:
			clear_first = k + 1
		if k < 12 or (k >= 60 and k <= 100) or k % 50 == 0 or (k >= limit - 4) or r > 0:
			print("sub %d: stores %d %s, jacobi flips %d max|out-cur| %d, verdict %d, maxvel %d, tracer row %d, hash %d" % [k, nsp, str(stages), njac, jmax, s.changed[1 - s.flag], P._max_vel(s), P._row(s, tracer), h])
		if r > 0:
			rest = r
			break
	print("RESULT rest %d (first clear verdict %d), last substep with a store %d, last with a Jacobi flip %d, last hash change %d, hash %d, live %d, tracer row %d, above %d" % [
		rest, clear_first, last_sp, last_jac, last_hash_change, solver.state_hash(), s.live, P._row(s, tracer), P._above(s)])
	quit(0)
