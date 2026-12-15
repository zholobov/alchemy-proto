extends SceneTree
## Scratch (controller, 2026-12-14): the gas particles of a scene by
## substance and cell, tick by tick. args: scene ticks
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var scene := str(args[0])
	var ticks := int(args[1])
	var t: CellTick = SettlingScenes.build(scene)
	var twin := t.solver as LiquidTwinSolver
	var run := {}
	var point := L.scene_point(t)
	var books := PackedStringArray()
	print("GAS %s %d ticks, variant %d, mass '%s'" % [scene, ticks, LiqNormalise.diag_variant(), OS.get_environment("DIAG_MASS")])
	for tick in range(ticks + 1):
		if tick > 0:
			for k in range(SUBSTEPS):
				t.run_substeps(k, 1)
		var s := twin.state
		var by := {}
		var where := ""
		var total := 0
		for i in range(s.live):
			var a := s.particle(i, LiquidConstants.W_AMOUNT)
			if a == 0 or s.particle(i, LiquidConstants.W_KIND) != LiquidConstants.KIND_GAS:
				continue
			var sub := s.particle(i, LiquidConstants.W_SUBSTANCE)
			by[sub] = int(by.get(sub, 0)) + 1
			total += a
			if where.length() < 160:
				where += " (%d,%d) sub %d amount %d" % [s.particle(i, LiquidConstants.W_POS_X) >> 16, s.particle(i, LiquidConstants.W_POS_Y) >> 16, sub, a]
		var names := ""
		for sub: int in by:
			names += " %s x%d" % [t.props.name_of(sub) if t.props.has_method("name_of") else str(sub), by[sub]]
		print("tick %d: gas particles%s, %d q in all;%s" % [tick, names if names != "" else " none", total, where])
		SettlingScenes.step(t, scene, tick, run)
		point = L.tick_booked(t, point, books)
	quit(0)
