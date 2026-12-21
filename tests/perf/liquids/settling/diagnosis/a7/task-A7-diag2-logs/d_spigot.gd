extends SceneTree
## Diagnosis 2 driver (scratch): inputs_spigot_held_on_in_the_cauldron's
## run (_held_on(RATE_WORD_MAX, ticks)): at each hash point the rate
## handed, the nozzle cell's room, the pool's room and the fills of the
## cells of rows 1 to 6 (FRAC, room-taking), and the twin's particles in
## the nozzle's cell after the substeps of the ticks named.
## Arguments: <ticks> <first tick to dump particles> <last>

const NOZZLE := 20


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var ticks := int(args[0])
	var d0 := int(args[1])
	var d1 := int(args[2])
	var TI: GDScript = load("res://tests/unit/test_liquid_inputs.gd")
	var L: GDScript = load("res://tests/unit/liquid_test_helpers.gd")
	var t: CellTick = L.call("cauldron", 8, 8)
	t.apply_inputs([TI.call("_but", TI.call("_pour", 0), {"rate_q": 2_147_483_647})])
	var books := PackedStringArray()
	var point: Dictionary = L.call("hash_point", t)
	var total := 0
	for tick in range(ticks):
		point = L.call("tick_booked", t, point, books)
		var handed := int(TI.call("_handed", t))
		total += handed
		var rows := PackedStringArray()
		for y in range(1, 7):
			var r := PackedStringArray()
			for x in range(1, 7):
				r.append(str(int(TI.call("_fill", t.world, t.world.idx(x, y)))))
			rows.append("r%d[%s]" % [y, ",".join(r)])
		print("TICK %d handed %d room_left %d world.room %d pool_room %d total %d | %s" % [tick, handed,
			int(TI.call("_room_left", t, NOZZLE)), t.world.room(NOZZLE), t.bridge.pool_room(), total, " ".join(rows)])
		t.run_substeps()
		if tick >= d0 and tick <= d1:
			var s := (t.solver as LiquidTwinSolver).state
			var ps := []
			for i in range(s.live):
				if s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.cell_of_particle(i) == NOZZLE:
					ps.append([i, s.particle(i, LiquidConstants.W_AMOUNT), s.particle(i, LiquidConstants.W_POS_X), s.particle(i, LiquidConstants.W_POS_Y),
						s.particle(i, LiquidConstants.W_VEL_X), s.particle(i, LiquidConstants.W_VEL_Y)])
			print("  after the substeps of tick %d, the nozzle cell's particles (%d): %s" % [tick, ps.size(), str(ps)])
	print("books failed %d" % books.size())
	quit(0)
