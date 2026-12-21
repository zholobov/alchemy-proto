extends SceneTree
## Diagnosis 2 driver (scratch): a bridge_rest scene, fast mode, tick by
## tick, with what the bridge denied, the edits sent, the solver's
## substeps, the boundary walk's joins and splits (on an instrumented
## tree) and the stages that stored motion words.
## Arguments: <scene: mercury|refused|carried|five> <ticks> <verbose 0|1>


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var scene := args[0]
	var ticks := int(args[1])
	var verbose := int(args[2]) if args.size() > 2 else 1
	var R: GDScript = load("res://tests/unit/test_liquid_bridge_rest.gd")
	var t: CellTick
	match scene:
		"mercury":
			t = R.call("_layered", 0)
		"refused":
			t = R.call("_full_cell", 0, false)
		"carried":
			t = R.call("_full_cell", 0, true)
		"five":
			t = R.call("_five_keys", 0)
	var twin := t.solver as LiquidTwinSolver
	var s := twin.state
	var inst := "trace_on" in s
	if inst:
		s.set("trace_on", true)
	var state := {"tick": t, "owes": false}
	print("SCENE %s instrumented %s" % [scene, str(inst)])
	_dump(t, -1, verbose)
	for k in range(ticks):
		if scene == "carried" and k == 6:
			R.call("_free_two", state, 0)
			print("HAND _free_two")
		var b_run := int(t.bridge.builds_run)
		var b_skip := int(t.bridge.builds_skipped)
		var sub_run := twin.substeps_run()
		var ms: Array = [0, 0, 0]
		if inst:
			var c: Array = s.get("ms_counts")
			ms = c.duplicate()
			(s.get("trace") as Array).clear()
		var tick_before := t.tick_index
		if state["owes"]:
			t.run_substeps()
		var sub_mid := twin.substeps_run()
		var trace_sub: Dictionary = {}
		if inst:
			trace_sub = _by_stage(s.get("trace"))
			(s.get("trace") as Array).clear()
		t.run_tick()
		state["owes"] = t.tick_index != tick_before
		var made := int(t.bridge.builds_run) + int(t.bridge.builds_skipped) - b_run - b_skip
		var ms_now: Array = [0, 0, 0]
		var trace_apply: Dictionary = {}
		if inst:
			var c2: Array = s.get("ms_counts")
			ms_now = [c2[0] - ms[0], c2[1] - ms[1], c2[2] - ms[2]]
			trace_apply = _by_stage(s.get("trace"))
		print("TICK %d (index %d): built %s denied %d rested %s | substeps run before this tick %d | stores in those substeps by stage %s | at the apply: mend %d merge %d split %d, stores %s | live %d | hash %d" % [
			k, tick_before, "yes" if made > 0 else "no", int(t.bridge.denied) if made > 0 else -1, str(t.bridge.rested), sub_mid - sub_run,
			str(trace_sub), ms_now[0], ms_now[1], ms_now[2], str(trace_apply), twin.live_count(), t.state_hash()])
		print("  world cells with two liquids' portions (the test's count) %d" % int(R.call("_two_keyed", t)))
		if t.messages.size() > 0:
			print("  messages %s" % str(t.messages))
		var sent := t.bridge.sent
		for i in range(sent.size()):
			var line := "  sent kind %d cell %d [%d %d %d %d]" % [sent.kind[i], sent.cell[i], sent.a[i], sent.b[i], sent.c[i], sent.d[i]]
			if sent.kind[i] == LiquidEdits.SET_ENERGY:
				line += " readback cell energy %d" % t.bridge.readback.cell_energy(sent.cell[i])
			print(line)
		print("  handed %s carried %d ledger handed_energy %s" % [str(t.bridge.ledger.handed), t.bridge.carried_over.size(), str(t.bridge.ledger.handed_energy)])
		_dump(t, k, verbose)
	quit(0)


static func _by_stage(trace: Array) -> Dictionary:
	var d := {}
	for e: Array in trace:
		if e[0] == "sp":
			var key := "%s:w%d" % [e[1], e[3]]
			d[key] = int(d.get(key, 0)) + 1
	return d


static func _dump(t: CellTick, _k: int, verbose: int) -> void:
	var twin := t.solver as LiquidTwinSolver
	var s := twin.state
	var cells := {}
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a <= 0:
			continue
		var c := s.cell_of_particle(i)
		if not cells.has(c):
			cells[c] = []
		(cells[c] as Array).append([i, s.particle(i, LiquidConstants.W_SUBSTANCE), s.particle(i, LiquidConstants.W_KIND), a,
			s.particle(i, LiquidConstants.W_VEL_X), s.particle(i, LiquidConstants.W_VEL_Y), s.particle(i, LiquidConstants.W_ENERGY)])
	var keys := cells.keys()
	keys.sort()
	var two := 0
	for c: int in keys:
		var subs := {}
		for p: Array in cells[c]:
			if p[2] != LiquidConstants.KIND_GAS:
				subs[p[1]] = true
		if subs.size() >= 2:
			two += 1
	print("  twin cells with particles %d, cells holding two condensed substances %d" % [keys.size(), two])
	if verbose >= 1:
		for c: int in keys:
			print("   cell %d (%d,%d): %s" % [c, c % s.width, c / s.width, str(cells[c])])
	if verbose >= 2:
		var w := t.world
		for c: int in keys:
			var row := []
			for sl in range(w.count[c]):
				row.append([w.substance[c * CellWorld.SLOTS + sl], w.owner[c * CellWorld.SLOTS + sl], w.amount[c * CellWorld.SLOTS + sl]])
			print("   world %d: %s energy %d" % [c, str(row), w.energy[c]])
