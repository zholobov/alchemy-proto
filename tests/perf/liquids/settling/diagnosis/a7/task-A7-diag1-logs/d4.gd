extends SceneTree
## Item 4: the trapped gas under the calm pool, the fast run alone; per
## tick the well's gas, the solver's substeps, every gas particle; then
## one traced substep's stores on the gas particles. args: ticks [variant]
## variant: base | whole | eighth | deep

const R := preload("res://tests/unit/test_liquid_bridge_rest.gd")
const SC := preload("res://tests/unit/test_liquid_scenarios.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const ONE := FixedMath.FRAC_ONE


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var a := OS.get_cmdline_user_args()
	var ticks := int(a[0])
	var variant: String = a[1] if a.size() > 1 else "base"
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
		var well := t.world.idx(8, 10)
		var amt := ONE
		if variant == "eighth":
			amt = ONE / 8
		t.world.add_portion(well, H.AIR, amt, R.GAS)
		t.world.set_ambient(well, t.props)
		t = R.dress(t, R.FAST)
	var state := {"tick": t, "owes": false}
	var twin := t.solver as LiquidTwinSolver
	var w := t.world
	var wellc := w.idx(8, 10)
	print("world %dx%d; open cells by row:" % [w.width, w.height])
	for y in range(w.height):
		var line := ""
		for x in range(w.width):
			var c := w.idx(x, y)
			line += "#" if w.mask[c] == CellWorld.MASK_WALL else ("~" if w.mask[c] != CellWorld.MASK_OPEN else ".")
		print("  %2d %s" % [y, line])
	for k in range(ticks):
		var before := twin.substeps_run()
		R._tick(state)
		t = state["tick"]
		var s := twin.state
		var gas_parts := []
		for i in range(s.live):
			if s.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_GAS and s.particle(i, LiquidConstants.W_AMOUNT) > 0:
				gas_parts.append(_desc(s, i))
		var slots := []
		for sl in range(w.count[wellc]):
			var ii := wellc * CellWorld.SLOTS + sl
			slots.append([w.substance[ii], w.owner[ii], w.amount[ii]])
		var above := w.idx(8, 9)
		var slots_above := []
		for sl in range(w.count[above]):
			var ii := above * CellWorld.SLOTS + sl
			slots_above.append([w.substance[ii], w.owner[ii], w.amount[ii]])
		var req := []
		for r in w.spawn_requests:
			req.append([int(r["cell"]), int(r["substance"]), int(r["kind"]), int(r["amount"])])
		print("    world well [substance, owner, amount] %s, its gas capacity %d; above (8, 9) %s; spawn requests %s" % [str(slots), GasField.capacity_of(w, wellc, t.props), str(slots_above), str(req)])
		print("tick %d: well gas %d, substeps run since the last tick %d (total %d, skipped %d), denied %d, live %d, gas particles %d" % [
			k, w.gas_quantity(wellc), twin.substeps_run() - before, twin.substeps_run(), twin.substeps_skipped(), int(t.bridge.denied), s.live, gas_parts.size()])
		for g in gas_parts:
			print("    ", g)
	# one traced substep on the twin, skip off, from the state as it stands
	var s2 := twin.state
	twin.skip_enabled = false
	for sub in range(2):
		var gas_idx := []
		var before_words := {}
		for i in range(s2.live):
			if s2.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_GAS and s2.particle(i, LiquidConstants.W_AMOUNT) > 0:
				gas_idx.append(i)
				before_words[i] = s2.particles.slice(i * 16, i * 16 + 16)
		s2.trace = []
		s2.trace_on = true
		twin.run_substeps(sub, 1)
		s2.trace_on = false
		var nj := 0
		var stores := []
		for e in s2.trace:
			if e[0] == "jac":
				nj += 1
			elif gas_idx.has(e[2]):
				stores.append(e)
		print("TRACED substep %d (skip off): verdict %d, jacobi flips %d, stores on gas particles: %s, other stores %d" % [
			sub, s2.changed[1 - s2.flag], nj, str(stores), s2.trace.size() - nj - stores.size()])
		for i in gas_idx:
			var same: bool = s2.particles.slice(i * 16, i * 16 + 16) == before_words[i]
			print("    gas %d unchanged over the substep: %s; now %s" % [i, str(same), str(_desc(s2, i))])
	quit(0)


static func _desc(s: LiquidState, i: int) -> Dictionary:
	var c := s.cell_of_particle(i)
	var x := c % s.width
	var y := c / s.width
	return {"i": i, "cell": [x, y], "type": s.type[c], "fill_all": s.fill_all[c], "fill_liquid": s.fill_liquid[c], "dominant": s.dominant[c],
		"sub": s.particle(i, LiquidConstants.W_SUBSTANCE), "amount": s.particle(i, LiquidConstants.W_AMOUNT),
		"vel": [s.particle(i, LiquidConstants.W_VEL_X), s.particle(i, LiquidConstants.W_VEL_Y)],
		"pos_in_cell": [s.particle(i, LiquidConstants.W_POS_X) - x * FixedMath.POS_ONE, s.particle(i, LiquidConstants.W_POS_Y) - y * FixedMath.POS_ONE],
		"carry": [s.particle(i, LiquidConstants.W_CARRY_X), s.particle(i, LiquidConstants.W_CARRY_Y)], "credit": s.particle(i, LiquidConstants.W_SINK_CREDIT),
		"p": s.p[c], "p_above": s.p[c - s.width], "type_above": s.type[c - s.width], "fill_above": s.fill_all[c - s.width], "fill_liquid_above": s.fill_liquid[c - s.width], "dominant_above": s.dominant[c - s.width]}
