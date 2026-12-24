extends SceneTree
## Spike 5: the wash scene tick by tick (K7's reading and the landing
## cell's state), for either arm. Run from the worktree:
##   [LIQ_SPIKE=flat] timeout 300 godot --path . --headless --script <this file> < /dev/null

const L := preload("res://tests/unit/liquid_test_helpers.gd")
var _started := false


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return true
	if _started:
		return false
	_started = true
	var scene := "motion:wash"
	var t := SettlingScenes.build(scene)
	var twin := t.solver as LiquidTwinSolver
	var s := twin.state
	var cell := TestLiquidScenarios.WASH_LANDING
	var run := {}
	var books := PackedStringArray()
	var point := L.scene_point(t)
	for tick in range(22):
		LiqSettleFlat.dbg_cell = cell if OS.get_environment("SPK_DBG") == "1" and tick <= 6 else -1
		if tick > 0:
			for k in range(12):
				t.run_substeps(k, 1)
		var fill := 0
		var count := 0
		var fast := 0
		var vy_most := 0
		for i in range(s.live):
			if s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.cell_of_particle(i) == cell:
				fill += s.particle(i, LiquidConstants.W_AMOUNT)
				count += 1
				vy_most = maxi(vy_most, absi(s.particle(i, LiquidConstants.W_VEL_Y)))
				if absi(s.particle(i, LiquidConstants.W_VEL_Y)) >= LiquidConstants.QUIET_SPEED_Q or absi(s.particle(i, LiquidConstants.W_VEL_X)) >= LiquidConstants.QUIET_SPEED_Q:
					fast += 1
		SettlingScenes.step(t, scene, tick, run)
		point = L.tick_booked(t, point, books)
		var rb := t.bridge.readback
		var speed := TestLiquidScenarios._speed(rb, cell) if rb != null else -1
		print("WASH %s tick %d | landing cell fill %d particles %d fast %d |vy| most %d type %d | readback speed %d reading %d | live %d" % [
			LiqSpike.arm(), tick, fill, count, fast, vy_most, s.type[cell], speed, SettlingScenes.motion_reading(t, scene), twin.live_count()])
	quit(0)
	return false
