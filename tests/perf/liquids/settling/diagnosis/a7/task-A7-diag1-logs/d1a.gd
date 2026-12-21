extends SceneTree
## Diagnosis 1a: what sets the changed flag in the lone tracer's pool once
## the state stops moving.

const P := preload("res://tests/unit/test_liquid_probes.gd")


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var first := 600
	var count := 4
	if args.size() >= 2:
		first = int(args[0])
		count = int(args[1])
	var built: Dictionary = P._scene(P.SCENE_SINK, false)
	var solver: LiquidTwinSolver = built["solver"]
	var tracer: int = built["tracer"]
	var s := solver.state
	for k in range(first):
		P._drive(solver, false, k, 1)
	for k in range(first, first + count):
		var parts := s.particles.slice(0, s.live * LiquidConstants.PARTICLE_WORDS)
		var p0 := s.p.duplicate()
		var h0 := solver.state_hash()
		s.trace = []
		s.dump_on = k == first
		s.trace_on = true
		P._drive(solver, false, k, 1)
		s.trace_on = false
		var parts1 := s.particles.slice(0, s.live * LiquidConstants.PARTICLE_WORDS)
		var diff_words := 0
		for w in range(mini(parts.size(), parts1.size())):
			if parts[w] != parts1[w]:
				diff_words += 1
		var diff_p := 0
		for c in range(s.cell_count):
			if s.p[c] != p0[c]:
				diff_p += 1
		print("SUBSTEP %d tick %d sub %d: hash %d -> %d, verdict changed=%d, live %d, particle words differing start/end %d (sizes %d/%d), p cells differing %d, tracer row %d credit %d" % [
			k, k / 12, k % 12, h0, solver.state_hash(), s.changed[1 - s.flag], s.live, diff_words, parts.size(), parts1.size(), diff_p,
			s.particle(tracer, LiquidConstants.W_POS_Y) >> FixedMath.POS_SHIFT, s.particle(tracer, LiquidConstants.W_SINK_CREDIT)])
		var n := 0
		for e in s.trace:
			if n < 200:
				print("  ", e)
			n += 1
		print("  trace entries: %d" % n)
	quit(0)
