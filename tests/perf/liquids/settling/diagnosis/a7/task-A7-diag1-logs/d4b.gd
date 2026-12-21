extends SceneTree
## Item 4, substep by substep: the trapped gas scene (fast run), ticks 0
## to N - 1, each tick's twelve substeps one at a time with every gas
## particle and every store made on one; after each run_tick the well's
## gas, the escaped entries the readback carried and the spawn requests.
## args: ticks variant (base | whole | eighth | deep)

const R := preload("res://tests/unit/test_liquid_bridge_rest.gd")
const SC := preload("res://tests/unit/test_liquid_scenarios.gd")
const D := preload("res://diag/d4.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const ONE := FixedMath.FRAC_ONE


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var a := OS.get_cmdline_user_args()
	var ticks := int(a[0])
	var variant: String = a[1]
	var t: CellTick
	if variant == "base":
		t = R._trapped(R.FAST)
	else:
		t = SC.calm_pool(16)
		if variant == "deep":
			for y in range(5, 9):
				for x in range(16):
					if t.world.mask[t.world.idx(x, y)] == CellWorld.MASK_OPEN:
						SC._lay_full(t, x, y)
		var wc := t.world.idx(8, 10)
		t.world.add_portion(wc, H.AIR, ONE / 8 if variant == "eighth" else ONE, R.GAS)
		t.world.set_ambient(wc, t.props)
		t = R.dress(t, R.FAST)
	var twin := t.solver as LiquidTwinSolver
	var w := t.world
	var well := w.idx(8, 10)
	var owes := false
	for k in range(ticks):
		var s := twin.state
		if owes:
			for sub in range(12):
				var before := twin.substeps_run()
				s.trace = []
				s.trace_on = true
				t.run_substeps(sub, 1)
				s.trace_on = false
				var gas := []
				for i in range(s.live):
					if s.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_GAS:
						gas.append(i)
				var line := "  tick %d sub %d: ran %s, verdict %d" % [k, sub, str(twin.substeps_run() > before), s.changed[1 - s.flag]]
				print(line)
				for i in gas:
					var st := []
					for e in s.trace:
						if e[0] == "sp" and e[2] == i:
							st.append([e[1], e[3], e[4], e[5]])
					var d := D._desc(s, i)
					d["stores [stage, word, old, new]"] = st
					print("      ", d)
		var index := t.tick_index
		t.run_tick()
		owes = t.tick_index != index
		var req := []
		for r in w.spawn_requests:
			req.append([int(r["cell"]), int(r["substance"]), int(r["kind"]), int(r["amount"])])
		var esc := []
		for c in range(s.cell_count):
			for sub_id in range(s.sub_cap):
				pass
		print("TICK %d: well gas %d, denied %d, spawn requests [cell, sub, kind, amount] %s, live %d, gas in world by cell: %s" % [
			k, w.gas_quantity(well), int(t.bridge.denied), str(req), s.live, str(_gas_cells(w))])
	quit(0)


static func _gas_cells(w: CellWorld) -> Dictionary:
	var out := {}
	for c in range(w.width * w.height):
		var g := w.gas_quantity(c)
		if g > 0 and w.mask[c] == CellWorld.MASK_OPEN:
			out[Vector2i(c % w.width, c / w.width)] = g
	return out
