extends SceneTree
## Diagnosis 2 driver (scratch): scenario 4's bubble scene as the test
## runs it, tick by tick: the SET_ENERGY edits sent, with the merge's
## energy and the twin's particles of each cell named, and the settle
## stage's stores of the substeps before each tick (instrumented tree).
## Arguments: <ticks>


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var ticks := int(args[0])
	var SC: GDScript = load("res://tests/unit/test_liquid_scenarios.gd")
	var t: CellTick = SC.call("calm_pool", 16)
	t.apply_inputs([SC.call("_paint", 3, 168, 5, FixedMath.FRAC_ONE / 8, CellWorld.OWNER_GAS)])
	var twin := t.solver as LiquidTwinSolver
	var s := twin.state
	var inst := "trace_on" in s
	if inst:
		s.set("trace_on", true)
	for tick in range(ticks):
		if inst:
			(s.get("trace") as Array).clear()
		var before := twin.substeps_run()
		if tick > 0:
			t.run_substeps()
		var ran := twin.substeps_run() - before
		var settle := []
		if inst:
			for e: Array in s.get("trace"):
				if e[0] == "sp" and e[1] == "LiqSettle":
					settle.append([e[2], e[3], e[4], e[5]])
		var ms: Array = [0, 0, 0]
		if inst:
			ms = (s.get("ms_counts") as Array).duplicate()
			(s.get("trace") as Array).clear()
		t.run_tick()
		var ms2: Array = [0, 0, 0]
		if inst:
			var c: Array = s.get("ms_counts")
			ms2 = [c[0] - ms[0], c[1] - ms[1], c[2] - ms[2]]
		print("TICK %d: substeps run before it %d, settle stores (particle, word, old, new) %s; apply: mend %d merge %d split %d; denied %d rested %s" % [
			tick, ran, str(settle), ms2[0], ms2[1], ms2[2], int(t.bridge.denied), str(t.bridge.rested)])
		var sent := t.bridge.sent
		for i in range(sent.size()):
			var cell: int = sent.cell[i]
			if sent.kind[i] != LiquidEdits.SET_ENERGY:
				print("  edit kind %d cell %d [%d %d %d %d]" % [sent.kind[i], cell, sent.a[i], sent.b[i], sent.c[i], sent.d[i]])
				continue
			var w := t.world
			var row := []
			for sl in range(w.count[cell]):
				row.append([w.substance[cell * CellWorld.SLOTS + sl], w.owner[cell * CellWorld.SLOTS + sl], w.amount[cell * CellWorld.SLOTS + sl]])
			var parts := []
			for p in range(s.live):
				if s.particle(p, LiquidConstants.W_AMOUNT) > 0 and s.cell_of_particle(p) == cell:
					parts.append([p, s.particle(p, LiquidConstants.W_SUBSTANCE), s.particle(p, LiquidConstants.W_AMOUNT), s.particle(p, LiquidConstants.W_ENERGY)])
			print("  SET_ENERGY cell %d (%d,%d) figure %d, merge's energy %d (diff %d); world %s energy %d; twin after the apply %s" % [
				cell, cell % 16, cell / 16, sent.a[i], t.bridge.readback.cell_energy(cell), sent.a[i] - t.bridge.readback.cell_energy(cell), str(row), w.energy[cell], str(parts)])
	quit(0)
