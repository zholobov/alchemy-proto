extends SceneTree
## Scratch (controller, diagnosis round, R206): a tick-form scene run as
## the probe runs it; at every SUBSTEP's end the probe's own "over"
## measure (settling_measure.gd): an open cell whose fill, summed over
## its live particles, is more than ONE + its largest particle + 256.
## Prints a line for every substep that holds such a cell (the worst
## cell: where, fill, largest particle, excess, type, the four
## neighbours' fills from the same sum), and a summary.
## args: scene ticks.
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const OVER_Q := 256
const LOW := -1099511627776
const TYPES := ["a", "F", "W"]


func _at(s: LiquidState, fill: PackedInt64Array, x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= s.width or y >= s.height:
		return "out"
	var c := y * s.width + x
	if s.obstacle[c] != 0:
		return "W"
	return "%d%s" % [fill[c], TYPES[s.type[c]] if s.type[c] < 3 else "?"]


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
	var point := L.scene_point(t)
	var books := PackedStringArray()
	var run := {}
	var substeps := 0
	var over_substeps := 0
	var over_tick_ends := 0
	var most_excess: int = LOW
	var most_at := ""
	var most_fill := 0
	print("OVER EXACT %s to tick %d, variant %d, fall %s" % [scene, ticks, LiqNormalise.diag_variant(), OS.get_environment("DIAG_FALL_Q")])
	for tick in range(ticks + 1):
		if tick > 0:
			for k in range(SUBSTEPS):
				t.run_substeps(k, 1)
				var s := twin.state
				var fill := PackedInt64Array()
				fill.resize(s.cell_count)
				var largest := PackedInt64Array()
				largest.resize(s.cell_count)
				for i in range(s.live):
					var a := s.particle(i, LiquidConstants.W_AMOUNT)
					if a == 0:
						continue
					var c := s.cell_of_particle(i)
					fill[c] += a
					largest[c] = maxi(largest[c], a)
				var over := 0
				var worst := -1
				var worst_excess: int = LOW
				var fullest := 0
				for c in range(s.cell_count):
					if s.obstacle[c] != 0:
						continue
					fullest = maxi(fullest, fill[c])
					var excess := fill[c] - (FixedMath.FRAC_ONE + largest[c] + OVER_Q)
					if fill[c] > 0 and excess > worst_excess:
						worst_excess = excess
						worst = c
					if excess > 0:
						over += 1
				substeps += 1
				most_fill = maxi(most_fill, fullest)
				if worst >= 0 and worst_excess > most_excess:
					most_excess = worst_excess
					most_at = "t%d s%d (%d,%d) fill %d largest %d" % [tick, k, worst % s.width, worst / s.width, fill[worst], largest[worst]]
				if over > 0:
					over_substeps += 1
					if k == SUBSTEPS - 1:
						over_tick_ends += 1
					var x := worst % s.width
					var y := worst / s.width
					print("t%d s%d over %d | worst (%d,%d) fill %d largest %d excess %d type %s | up %s down %s left %s right %s" % [
						tick, k, over, x, y, fill[worst], largest[worst], worst_excess, TYPES[s.type[worst]] if s.type[worst] < 3 else "?",
						_at(s, fill, x, y - 1), _at(s, fill, x, y + 1), _at(s, fill, x - 1, y), _at(s, fill, x + 1, y)])
		SettlingScenes.step(t, scene, tick, run)
		point = L.tick_booked(t, point, books)
	print("SUMMARY %s: substeps %d, with a cell over %d, of them a tick's last %d; the nearest to the line or furthest past it: %d q at %s; the fullest cell %d" % [
		scene, substeps, over_substeps, over_tick_ends, most_excess, most_at, most_fill])
	quit(0)
