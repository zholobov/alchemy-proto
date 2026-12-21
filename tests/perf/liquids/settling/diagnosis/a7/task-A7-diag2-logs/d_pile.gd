extends SceneTree
## Diagnosis 2 driver (scratch): the cell tick suite's rise scene
## (TestCellTick._rise_scene) as _watch runs it (run_tick, then its
## substeps), with the ash and water of the cells around the well printed
## at each tick's start, before and after the powder pass and the handoff
## pass (spies), and the twin's ash particles.
## Arguments: <ticks>

const CELLS: Array[int] = [35, 36, 43, 44, 45, 52]


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var ticks := int(OS.get_cmdline_user_args()[0])
	var TC: GDScript = load("res://tests/unit/test_cell_tick.gd")
	var t: CellTick = TC.call("_rise_scene")
	var watch := func(w: CellWorld) -> String:
		var parts := PackedStringArray()
		for c in CELLS:
			var row := []
			for sl in range(w.count[c]):
				var at := c * CellWorld.SLOTS + sl
				if w.substance[at] == 3 or w.substance[at] == 4:
					row.append("%s%s:%d" % ["ash" if w.substance[at] == 3 else "wat", "P" if w.owner[at] == CellWorld.OWNER_POWDER else ("L" if w.owner[at] == CellWorld.OWNER_LIQUID else str(w.owner[at])), w.amount[at]])
			parts.append("(%d,%d)%s%s" % [c % 8, c / 8, "s" if w.settled[c] != 0 else "", str(row)])
		return " ".join(parts)
	var sp: PowderPass = load("res://diag/spy_powder.gd").new()
	sp.set("watch", watch)
	t.powder = sp
	var sh: HandoffPass = load("res://diag/spy_handoff.gd").new()
	sh.set("watch", watch)
	t.handoffs = sh
	var twin := t.solver as LiquidTwinSolver
	var s := twin.state
	for tick in range(ticks):
		print("TICK %d start: %s" % [tick, watch.call(t.world)])
		t.run_tick()
		var sent := []
		for i in range(t.bridge.sent.size()):
			sent.append([t.bridge.sent.kind[i], t.bridge.sent.cell[i], t.bridge.sent.a[i], t.bridge.sent.b[i], t.bridge.sent.c[i]])
		var req := []
		for r: Dictionary in t.world.spawn_requests:
			req.append([int(r["cell"]), int(r["substance"]), int(r["kind"]), int(r["amount"])])
		print("  after run_tick: %s | sent %s | requests %s" % [watch.call(t.world), str(sent), str(req)])
		t.run_substeps()
		var ash := []
		for i in range(s.live):
			if s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.particle(i, LiquidConstants.W_SUBSTANCE) == 3:
				var c := s.cell_of_particle(i)
				ash.append([i, "(%d,%d)" % [c % 8, c / 8], s.particle(i, LiquidConstants.W_AMOUNT), s.particle(i, LiquidConstants.W_VEL_X), s.particle(i, LiquidConstants.W_VEL_Y)])
		print("  twin ash after the substeps: %s" % str(ash))
	quit(0)
