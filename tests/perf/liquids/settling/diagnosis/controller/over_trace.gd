extends SceneTree
## Scratch (controller, diagnosis round, R205): a tick-form scene run as
## the probe runs it; from tick `from`, at every SUBSTEP's end, the
## fullest cell: where, how full, its type, and the fills and types of
## its four neighbours, with the count of cells over a cell and a
## particle. args: scene ticks from.
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const TYPES := ["a", "F", "W"]


func _cell(s: LiquidState, x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= s.width or y >= s.height:
		return "out"
	var c := y * s.width + x
	return "%d%s" % [s.cell_amount_all[c], TYPES[s.type[c]] if s.type[c] < 3 else "?"]


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var scene := str(args[0])
	var ticks := int(args[1])
	var from := int(args[2])
	var t: CellTick = SettlingScenes.build(scene)
	var twin := t.solver as LiquidTwinSolver
	var point := L.scene_point(t)
	var books := PackedStringArray()
	var run := {}
	print("OVER TRACE %s to tick %d from %d, variant %d" % [scene, ticks, from, LiqNormalise.diag_variant()])
	for tick in range(ticks + 1):
		if tick > 0:
			for k in range(SUBSTEPS):
				t.run_substeps(k, 1)
				if tick >= from:
					var s := twin.state
					var best := 0
					var over := 0
					for c in range(s.cell_count):
						if s.cell_amount_all[c] > s.cell_amount_all[best]:
							best = c
						if s.cell_amount_all[c] > FixedMath.FRAC_ONE + 131072:
							over += 1
					var x := best % s.width
					var y := best / s.width
					var fastest := 0
					for i in range(s.live):
						if s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.cell_of_particle(i) == best:
							fastest = maxi(fastest, maxi(absi(s.particle(i, LiquidConstants.W_VEL_X)), absi(s.particle(i, LiquidConstants.W_VEL_Y))))
					print("t%d s%d over %d | fullest (%d,%d) %s fastest in it %d | up %s down %s left %s right %s" % [
						tick, k, over, x, y, _cell(s, x, y), fastest, _cell(s, x, y - 1), _cell(s, x, y + 1), _cell(s, x - 1, y), _cell(s, x + 1, y)])
		SettlingScenes.step(t, scene, tick, run)
		point = L.tick_booked(t, point, books)
	quit(0)
