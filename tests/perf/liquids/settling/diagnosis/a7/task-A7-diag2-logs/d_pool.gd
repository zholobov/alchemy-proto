extends SceneTree
## Diagnosis 2 driver (scratch): the pool tail's scene (TestLiquidPool.
## tail_scene) with the particles' amount, the cell-0 paints' base and the
## cell-15 paint as arguments, and the test's rows tick by tick, with the
## boundary walk's joins and splits (instrumented tree) and the free slots.
## Arguments: <drop> <paint base> <paint 15> <ticks>


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var drop := int(args[0])
	var base := int(args[1])
	var p15 := int(args[2])
	var ticks := int(args[3])
	var P: GDScript = load("res://tests/unit/test_liquid_pool.gd")
	var L: GDScript = load("res://tests/unit/liquid_test_helpers.gd")
	var H: GDScript = load("res://tests/unit/cell_test_helpers.gd")
	var t: CellTick = P.call("_open_tick")
	var twin := t.solver as LiquidTwinSolver
	var water: int = H.get("WATER")
	var energy := t.world.ambient_energy_of(drop, water, t.props)
	for cell in range(16):
		var n := 16
		if cell == 0:
			n = 17
		elif cell == 15:
			n = 15
		P.call("_lay", twin.state, cell, n, drop, energy)
	var events := [
		{"tick": 0, "type": "paint", "cell": 15, "substance": water, "amount": p15, "owner": CellWorld.OWNER_LIQUID},
		{"tick": 0, "type": "paint", "cell": 0, "substance": water, "amount": base, "owner": CellWorld.OWNER_LIQUID},
	]
	for k in range(1, 5):
		events.append({"tick": k, "type": "paint", "cell": 0, "substance": water, "amount": base + k, "owner": CellWorld.OWNER_LIQUID})
	t.apply_inputs(events)
	var s := twin.state
	var inst := "ms_counts" in s
	var books := PackedStringArray()
	var point: Dictionary = L.call("scene_point", t)
	print("drop %d base %d p15 %d: live %d capacity %d" % [drop, base, p15, s.live, s.capacity])
	for k in range(ticks):
		var ms: Array = [0, 0, 0]
		if inst:
			ms = (s.get("ms_counts") as Array).duplicate()
		point = L.call("tick_booked", t, point, books)
		var ms2: Array = [0, 0, 0]
		if inst:
			var c: Array = s.get("ms_counts")
			ms2 = [c[0] - ms[0], c[1] - ms[1], c[2] - ms[2]]
		var waiting := []
		for e in t.bridge.waiting:
			waiting.append([int(e["cell"]), int(e["amount"])])
		var pool := 0
		for line in t.messages:
			if line.contains("the particle pool is full"):
				pool += 1
		var row := [H.call("total_amount", t.world, water), int(t.bridge.ledger.handed.get(water, 0)), waiting, t.bridge.waiting_first,
			t.bridge.readback.spawns_taken, pool]
		print("TICK %d row %s | apply: mend %d merge %d split %d | live %d free %d | substeps run so far %d" % [k, str(row), ms2[0], ms2[1], ms2[2], s.live, s.free_slots(), twin.substeps_run()])
	print("books %s" % str(books))
	quit(0)
