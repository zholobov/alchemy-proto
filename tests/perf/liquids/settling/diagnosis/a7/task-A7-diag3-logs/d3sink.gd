extends SceneTree
## Diagnosis 3, the sink scene run on: as settling_probe.gd's _run_twin
## runs a well's sink scene (the pool to its first sleep by _rest_twin's
## rule, the tracer made, then substeps from it, run_substeps(n % 12, 1),
## the skip off for the first SINK_DETAIL), but on past the probe's cap
## and its stop, to --ticks or to --after_sleep ticks asleep in a row.
## Prints each crossing of the tracer, a T line a tick every --every with
## the tick's stores by stage/word and Jacobi flips, and REP lines.

const SUB := LiquidConstants.SUBSTEPS_PER_TICK


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var o := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			o[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
	var scene := str(o.get("scene", "sink:oil_in_water"))
	var ticks := int(o.get("ticks", "300"))
	var every := int(o.get("every", "10"))
	var after_sleep := int(o.get("after_sleep", "3"))
	var trace_from := int(o.get("trace_from", "-1"))
	var trace_to := int(o.get("trace_to", "-1"))
	var solver := SettlingScenes.build_twin(scene)
	var s := solver.state
	var tally := LiqSettleTally.new()
	var rested := -1
	for k in range(SettlingScenes.SINK_REST_CAP):
		var skipped := solver.substeps_skipped()
		solver.run_substeps(k % SUB, 1)
		if solver.substeps_skipped() == skipped and solver.state.changed[1 - solver.state.flag] == 0:
			rested = k + 1
			break
	var tracer := SettlingScenes.tracer(solver, scene)
	var made: Array = tracer["particles"]
	var sub: int = tracer["substance"]
	var kind: int = tracer["kind"]
	var target: int = tracer["target_row"]
	solver.settle_tally = tally
	solver.settle_flags = 0
	tally.watched = int(made[0])
	var prev := {}
	for i: int in made:
		prev[i] = s.cell_of_particle(i) / s.width
	print("=== d3sink %s rested %d tracer %s start row %s target %d live %d ===" % [scene, rested, str(made), str(prev.values()), target, s.live])
	var seen := {}
	var reps := 0
	var arrived := -1
	var first_sleep := -1
	var asleep_run := 0
	var tick_counts := {}
	var tick_jac := 0
	var tick_ran := 0
	var t0 := Time.get_ticks_msec()
	for n in range(ticks * SUB):
		solver.skip_enabled = n >= SettlingScenes.SINK_DETAIL
		var tick := n / SUB
		var tracing := tick >= trace_from and tick < trace_to
		s.dbg_trace_on = tracing
		s.dbg_trace = []
		s.dbg_counts = {}
		s.dbg_jac = 0
		var ran0 := solver.substeps_run()
		solver.run_substeps(n % SUB, 1)
		var ran := solver.substeps_run() - ran0
		tick_ran += ran
		for k in s.dbg_counts:
			tick_counts[k] = int(tick_counts.get(k, 0)) + int(s.dbg_counts[k])
		tick_jac += s.dbg_jac
		if tracing:
			print("SUBSTEP %d jac %d | %s" % [n + 1, s.dbg_jac, _fmt(s.dbg_counts)])
			for e: Array in s.dbg_trace:
				if e[0] == "sp":
					var i: int = e[2]
					print("  sp %s p%d w%d %d -> %d cell (%d,%d) sub %d" % [e[1], i, e[3], e[4], e[5], s.cell_of_particle(i) % s.width, s.cell_of_particle(i) / s.width, s.particle(i, LiquidConstants.W_SUBSTANCE)])
		if ran > 0:
			var h := solver.state_hash()
			if seen.has(h):
				reps += 1
				if reps <= 20:
					print("REP substep %d hash %d seen at substep %d: period %d" % [n + 1, h, seen[h], n + 1 - int(seen[h])])
			seen[h] = n + 1
		for i: int in prev:
			var r := s.cell_of_particle(i) / s.width
			if r != int(prev[i]):
				print("CROSS substep %d p%d row %d -> %d credit %d" % [n + 1, i, prev[i], r, s.particle(i, LiquidConstants.W_SINK_CREDIT)])
				prev[i] = r
				if r == target and arrived < 0:
					arrived = n + 1
		if (n + 1) % SUB == 0:
			var t := tick + 1
			if tick_ran == 0:
				asleep_run += 1
				if first_sleep < 0:
					first_sleep = t
			else:
				asleep_run = 0
			if t % every == 0 or (arrived >= 0 and t - arrived / SUB < 30) or first_sleep == t:
				print("T %d ran %d jac %d | tracer rows %s | %s | %d s" % [t, tick_ran, tick_jac, str(prev.values()), _fmt(tick_counts), (Time.get_ticks_msec() - t0) / 1000])
			tick_counts = {}
			tick_jac = 0
			tick_ran = 0
			if first_sleep >= 0 and asleep_run >= after_sleep:
				break
	print("END arrived substep %d first_sleep tick %d reps %d waits %d taken %s hash %d" % [arrived, first_sleep, reps, tally.waits, str(Array(tally.taken)), solver.state_hash()])
	quit(0)


func _fmt(counts: Dictionary) -> String:
	var keys := counts.keys()
	keys.sort()
	var parts := PackedStringArray()
	for k in keys:
		parts.append("%s=%d" % [k, counts[k]])
	return " ".join(parts) if parts.size() > 0 else "-"
