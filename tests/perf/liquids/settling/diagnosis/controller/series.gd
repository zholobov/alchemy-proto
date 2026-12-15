extends SceneTree
## Scratch (controller, diagnosis round, ruling R205): a tick-form scene
## run as the probe runs it, a line a tick. args: scene ticks [zero_at]
## zero_at: at that tick's end every particle velocity is set to 0 (the
## proof that the creeping state is self-sustained and not forced).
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
	var zero_at := int(args[2]) if args.size() > 2 else -1
	var t: CellTick = SettlingScenes.build(scene)
	var twin := t.solver as LiquidTwinSolver
	var point := L.scene_point(t)
	var books := PackedStringArray()
	var run := {}
	print("SERIES %s %d ticks, variant %d, zero at %d" % [scene, ticks, LiqNormalise.diag_variant(), zero_at])
	var first_sleep := -1
	for tick in range(ticks + 1):
		var ran := 0
		var skipped := 0
		if tick > 0:
			var r0 := twin.substeps_run()
			var s0 := twin.substeps_skipped()
			for k in range(SUBSTEPS):
				t.run_substeps(k, 1)
			ran = twin.substeps_run() - r0
			skipped = twin.substeps_skipped() - s0
		var s := twin.state
		var nonzero := 0
		var top := 0
		var where := ""
		for i in range(s.live):
			if s.particle(i, LiquidConstants.W_AMOUNT) == 0:
				continue
			var vx := absi(s.particle(i, LiquidConstants.W_VEL_X))
			var vy := absi(s.particle(i, LiquidConstants.W_VEL_Y))
			if vx != 0 or vy != 0:
				nonzero += 1
				top = maxi(top, maxi(vx, vy))
				if nonzero <= 6:
					where += " (%d,%d):%d,%d" % [s.particle(i, LiquidConstants.W_POS_X) >> 16, s.particle(i, LiquidConstants.W_POS_Y) >> 16,
						s.particle(i, LiquidConstants.W_VEL_X), s.particle(i, LiquidConstants.W_VEL_Y)]
		if skipped == SUBSTEPS and first_sleep < 0:
			first_sleep = tick
		print("tick %d ran %d skipped %d nonzero %d top %d live %d%s" % [tick, ran, skipped, nonzero, top, twin.live_count(), where])
		if tick == zero_at:
			for i in range(s.live):
				if s.particle(i, LiquidConstants.W_AMOUNT) != 0:
					s.set_particle(i, LiquidConstants.W_VEL_X, 0)
					s.set_particle(i, LiquidConstants.W_VEL_Y, 0)
			print("  every velocity set to 0 at the end of tick %d" % tick)
		SettlingScenes.step(t, scene, tick, run)
		point = L.tick_booked(t, point, books)
	print("FIRST SLEEP %d; books failing %d" % [first_sleep, books.size()])
	quit(0)
