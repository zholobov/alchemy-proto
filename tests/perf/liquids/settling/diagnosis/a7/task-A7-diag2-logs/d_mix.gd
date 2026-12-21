extends SceneTree
## Diagnosis 2 driver (scratch): scenario 2's laid scene (the bridge_rest
## test's _layered, fast), substep by substep: every cell of the twin that
## holds water and mercury particles at the end of a substep, with the
## stores that put each of its water particles there (instrumented tree:
## the stage of each store of a position word).
## Arguments: <ticks>


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var ticks := int(OS.get_cmdline_user_args()[0])
	var R: GDScript = load("res://tests/unit/test_liquid_bridge_rest.gd")
	var t: CellTick = R.call("_layered", 0)
	var twin := t.solver as LiquidTwinSolver
	var s := twin.state
	s.set("trace_on", true)
	var mixed_substeps := 0
	var dip_count := 0
	for tick in range(ticks):
		t.run_tick()
		for k in range(LiquidConstants.SUBSTEPS_PER_TICK):
			(s.get("trace") as Array).clear()
			var before := twin.substeps_run()
			t.run_substeps(k, 1)
			if twin.substeps_run() == before:
				continue
			var dips := []
			for e: Array in s.get("trace"):
				if e[0] == "sp" and e[3] == 1 and s.particle(e[2], LiquidConstants.W_SUBSTANCE) == 4 and (e[5] >> 16) > (e[4] >> 16):
					var x := s.particle(e[2], LiquidConstants.W_POS_X) >> 16
					var dest: int = (int(e[5]) >> 16) * s.width + x
					var merc := 0
					for j in range(s.live):
						if s.particle(j, LiquidConstants.W_AMOUNT) > 0 and s.particle(j, LiquidConstants.W_SUBSTANCE) == 8 and s.cell_of_particle(j) == dest:
							merc += s.particle(j, LiquidConstants.W_AMOUNT)
					if merc > 0:
						dips.append([e[1], e[2], e[4], e[5], dest, merc])
			if not dips.is_empty():
				dip_count += dips.size()
				print("DIP tick %d substep %d: a water particle's y stored into a cell holding mercury [stage, i, old y, new y, cell, mercury there] %s" % [tick, k, str(dips.slice(0, 6))])
			var water := {}
			var mercury := {}
			for i in range(s.live):
				if s.particle(i, LiquidConstants.W_AMOUNT) <= 0:
					continue
				var c := s.cell_of_particle(i)
				var sub := s.particle(i, LiquidConstants.W_SUBSTANCE)
				if sub == 4:
					if not water.has(c):
						water[c] = []
					(water[c] as Array).append(i)
				elif sub == 8:
					mercury[c] = true
			for c: int in water.keys():
				if not mercury.has(c):
					continue
				mixed_substeps += 1
				var who: Array = water[c]
				var stores := []
				for e: Array in s.get("trace"):
					if e[0] == "sp" and who.has(e[2]) and (e[3] == 0 or e[3] == 1 or e[3] == 3):
						stores.append([e[1], e[2], e[3], e[4], e[5]])
				var amounts := []
				for i: int in who:
					amounts.append([i, s.particle(i, LiquidConstants.W_AMOUNT), s.particle(i, LiquidConstants.W_POS_Y), s.particle(i, LiquidConstants.W_VEL_Y)])
				print("MIXED tick %d substep %d cell %d (%d,%d): water %s; the substep's stores on them [stage, i, word, old, new] %s" % [
					tick, k, c, c % 16, c / 16, str(amounts), str(stores.slice(0, 12))])
	print("mixed (cell, substep) pairs %d, dips %d" % [mixed_substeps, dip_count])
	quit(0)
