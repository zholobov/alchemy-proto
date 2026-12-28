extends SceneTree
## Scratch (the plan's check of the two unit tests' form and pins, on the
## scratch copy w2): width:16:Oil bare and with a boundary after every
## twelfth substep, to its first tick asleep and 20 ticks on.
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	for with_boundary: bool in [false, true]:
		var began := Time.get_ticks_msec()
		var solver := SettlingScenes.build_twin("width:16:Oil")
		var s := solver.state
		var no_spawns: Array[Dictionary] = []
		var laid := _total(s)
		var first := -1
		var hash_before := 0
		var hash_at := 0
		var took := 0
		var facts := []
		var after_run := 0
		for tick in range(1, 401):
			var skipped := solver.substeps_skipped()
			var ran := solver.substeps_run()
			solver.run_substeps(0, SUBSTEPS)
			var slept := solver.substeps_skipped() - skipped == SUBSTEPS
			if first >= 0:
				after_run += solver.substeps_run() - ran
			if slept and first < 0:
				first = tick
				hash_before = solver.state_hash()
			if with_boundary:
				solver.apply(LiquidEdits.new(), no_spawns, s.spigot.duplicate(), tick)
			if slept and first == tick:
				hash_at = solver.state_hash()
				took = Time.get_ticks_msec() - began
				facts = _facts(solver)
			if first >= 0 and tick == first + 20:
				break
		print("boundary %s | first %d | hash before its boundary %d | after %d | 20 ticks on %d | substeps run after the first sleep %d | laid %d | %s | ms to first %d, in all %d" % [
			str(with_boundary), first, hash_before, hash_at, solver.state_hash(), after_run, laid, str(facts), took, Time.get_ticks_msec() - began])
	quit(0)


func _total(s: LiquidState) -> int:
	var n := 0
	for i in range(s.live):
		n += s.particle(i, LiquidConstants.W_AMOUNT)
	return n


func _facts(solver: LiquidTwinSolver) -> Array:
	var s := solver.state
	var m := SettlingMeasure.measure_state(s)
	var fill := PackedInt64Array()
	fill.resize(s.cell_count)
	var largest := 0
	var above := 0
	var live := 0
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a > 0:
			live += 1
			fill[s.cell_of_particle(i)] += a
			largest = maxi(largest, a)
			if a > LiquidConstants.SIZE_MAX_Q:
				above += 1
	var reached := 0
	var row := SettlingScenes.WIDTH_ROWS - 1
	var film := []
	for x in range(1, s.width - 1):
		film.append(fill[row * s.width + x])
		if fill[row * s.width + x] > 0:
			reached += 1
	return ["total", _total(s), "reached", reached, "m.top_reached", m["top_reached"], "largest", largest, "m.largest_q", m["largest_q"], "above", above,
		"m.above_max", m["above_max"], "live", live, "m.live", m["live"], "live_count", solver.live_count(), "s.live", s.live, "nonzero", m["nonzero"], "width", s.width, "height", s.height, "film", film]
