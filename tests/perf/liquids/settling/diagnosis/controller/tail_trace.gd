extends SceneTree
## Scratch (controller, diagnosis round, R205): a tick-form scene run as
## the probe runs it; from tick `from` a line a tick: the spread, the
## live count, what the stage took by kind, and why shares were or were
## not made (LiqSettleShare.diag of the scratch copy), with the sizes of
## the particles by amount band. args: scene ticks from. Env DIAG_SIZE=off
## switches the size rule off.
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
	var from := int(args[2])
	if OS.get_environment("DIAG_SIZE") == "off":
		LiquidTwinSolver.size_rule = false
	var t: CellTick = SettlingScenes.build(scene)
	var twin := t.solver as LiquidTwinSolver
	var tally := LiqSettleTally.new()
	twin.settle_tally = tally
	var point := L.scene_point(t)
	var books := PackedStringArray()
	var run := {}
	print("TAIL %s %d ticks from %d, size rule %s, variant %d" % [scene, ticks, from, str(LiquidTwinSolver.size_rule), LiqNormalise.diag_variant()])
	var taken_before: Array = []
	for tick in range(ticks + 1):
		LiqSettleShare.diag_on = tick >= from
		LiqSettleShare.diag = {}
		var skipped := 0
		if tick > 0:
			var s0 := twin.substeps_skipped()
			for k in range(SUBSTEPS):
				t.run_substeps(k, 1)
			skipped = twin.substeps_skipped() - s0
		if tick >= from:
			var m := SettlingMeasure.measure(t)
			var s := twin.state
			var bands: Array[int] = [0, 0, 0, 0, 0]
			for i in range(s.live):
				var a := s.particle(i, LiquidConstants.W_AMOUNT)
				if a == 0:
					continue
				if a < 16384:
					bands[0] += 1
				elif a < 65536:
					bands[1] += 1
				elif a < 131072:
					bands[2] += 1
				elif a < 262144:
					bands[3] += 1
				else:
					bands[4] += 1
			var took: Array = []
			for k in range(tally.taken.size()):
				took.append(int(tally.taken[k]) - (int(taken_before[k]) if k < taken_before.size() else 0))
			print("tick %d skipped %d live %d nonzero %d spread %d | took %s | sizes under a 64th, to a 16th, to an 8th, to a quarter, over: %s | shares %s" % [
				tick, skipped, m["live"], m["nonzero"], m["spread_q"], str(took), str(bands), JSON.stringify(LiqSettleShare.diag)])
		taken_before = Array(tally.taken)
		SettlingScenes.step(t, scene, tick, run)
		point = L.tick_booked(t, point, books)
	quit(0)
