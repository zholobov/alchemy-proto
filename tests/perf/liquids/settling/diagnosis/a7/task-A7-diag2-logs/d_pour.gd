extends SceneTree
## Diagnosis 2 driver (scratch): the settling scenes' pour a1 (scenario
## 2 as poured), substep by substep: every water particle above the
## nozzle's row (rows 0 and 1) at a substep's end, with its cell and
## velocity, and the water the bridge books as gone by the sky each tick.
## Arguments: <ticks>


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var ticks := int(OS.get_cmdline_user_args()[0])
	var first_up := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 1000
	var follow := int(OS.get_cmdline_user_args()[2]) if OS.get_cmdline_user_args().size() > 2 else -1
	var SS: GDScript = load("res://tests/perf/liquids/settling/settling_scenes.gd")
	var t: CellTick = SS.call("build", "a1")
	var twin := t.solver as LiquidTwinSolver
	var s := twin.state
	var inst := "trace_on" in s
	if inst:
		s.set("trace_on", true)
	var sky_total := 0
	for tick in range(ticks):
		t.run_tick()
		var sky := int(t.bridge.ledger.sky_out.get(4, 0))
		sky_total += sky
		if sky > 0:
			print("TICK %d: the bridge books %d of water gone by the sky (energy %d)" % [tick, sky, t.bridge.ledger.sky_energy_out])
		for k in range(LiquidConstants.SUBSTEPS_PER_TICK):
			if inst:
				(s.get("trace") as Array).clear()
			t.run_substeps(k, 1)
			for i in range(s.live):
				if s.particle(i, LiquidConstants.W_AMOUNT) <= 0 or s.particle(i, LiquidConstants.W_SUBSTANCE) != 4:
					continue
				var y := s.particle(i, LiquidConstants.W_POS_Y)
				var up := s.particle(i, LiquidConstants.W_VEL_Y) < -20000
				if y >= 2 * FixedMath.POS_ONE and not (up and tick >= first_up) and i != follow:
					continue
				var why := []
				if inst:
					for e: Array in s.get("trace"):
						if e[0] == "sp" and e[2] == i and (e[3] <= 3 or e[3] == 6):
							why.append([e[1], e[3], e[4], e[5]])
				print("  tick %d substep %d: water %d amount %d at (%d, %d) cell (%d, %d) vel (%d, %d); its y/vel_y stores %s" % [tick, k, i,
					s.particle(i, LiquidConstants.W_AMOUNT), s.particle(i, LiquidConstants.W_POS_X), y, s.particle(i, LiquidConstants.W_POS_X) >> 16, y >> 16,
					s.particle(i, LiquidConstants.W_VEL_X), s.particle(i, LiquidConstants.W_VEL_Y), str(why)])
	print("sky total %d" % sky_total)
	quit(0)
