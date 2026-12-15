extends SceneTree
## Scratch (controller, 2026-12-14): which vertical FLUID|FLUID faces of a
## scene hold two different inv_rho (where S24 can act), tick by tick.
## args: scene ticks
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
	print("FACES %s %d ticks, variant %d, mass '%s'" % [scene, ticks, LiqNormalise.diag_variant(), OS.get_environment("DIAG_MASS")])
	for tick in range(ticks + 1):
		var sub_differ := 0
		var sub_lead := 0
		var sub_where := ""
		if tick > 0:
			for k in range(SUBSTEPS):
				t.run_substeps(k, 1)
				var q := twin.state
				for yy in range(q.height - 1):
					for xx in range(q.width):
						var cc := yy * q.width + xx
						var nn := cc + q.width
						if q.type[cc] != LiquidConstants.TYPE_FLUID or q.type[nn] != LiquidConstants.TYPE_FLUID:
							continue
						if q.dominant[cc] != q.dominant[nn]:
							sub_lead += 1
						if q.inv_rho[cc] != q.inv_rho[nn]:
							sub_differ += 1
							if sub_where.length() < 200:
								sub_where += " s%d (%d,%d) inv %d|%d rho %d|%d fill %d|%d mass %d|%d" % [k, xx, yy, q.inv_rho[cc], q.inv_rho[nn],
									q.rho[cc], q.rho[nn], q.fill_all[cc], q.fill_all[nn], q.mass[cc], q.mass[nn]]
		var s := twin.state
		var words := PackedInt64Array()
		for i in range(s.live):
			if s.particle(i, LiquidConstants.W_AMOUNT) == 0:
				continue
			words.append(s.particle(i, LiquidConstants.W_POS_X))
			words.append(s.particle(i, LiquidConstants.W_POS_Y))
			words.append(s.particle(i, LiquidConstants.W_VEL_X))
			words.append(s.particle(i, LiquidConstants.W_VEL_Y))
			words.append(s.particle(i, LiquidConstants.W_AMOUNT))
		print("tick %d: particle hash %d (%d particles); over the tick's substeps: faces with two inv_rho %d, with two leaders %d%s" % [
			tick, hash(words), words.size() / 5, sub_differ, sub_lead, sub_where])
		var faces := 0
		var differ := 0
		var lead := 0
		var shown := 0
		var gas := 0
		for i in range(s.live):
			if s.particle(i, LiquidConstants.W_AMOUNT) != 0 and s.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_GAS:
				gas += 1
		var seen := {}
		for y in range(s.height - 1):
			for x in range(s.width):
				var c := y * s.width + x
				var n := c + s.width
				if s.type[c] != LiquidConstants.TYPE_FLUID or s.type[n] != LiquidConstants.TYPE_FLUID:
					continue
				faces += 1
				if s.dominant[c] != s.dominant[n]:
					lead += 1
				if s.inv_rho[c] != s.inv_rho[n]:
					differ += 1
					if shown < 4:
						shown += 1
						print("  (%d,%d) over (%d,%d): inv_rho %d | %d, rho %d | %d, fill_all %d | %d, fill_liquid %d | %d, mass %d | %d, dominant %d | %d" % [
							x, y, x, y + 1, s.inv_rho[c], s.inv_rho[n], s.rho[c], s.rho[n], s.fill_all[c], s.fill_all[n],
							s.fill_liquid[c], s.fill_liquid[n], s.mass[c], s.mass[n], s.dominant[c], s.dominant[n]])
				seen[s.inv_rho[c]] = int(seen.get(s.inv_rho[c], 0)) + 1
		print("tick %d: vertical FLUID|FLUID faces %d, inv_rho differs at %d, leader differs at %d, gas particles %d, inv_rho values of the upper cells %s" % [
			tick, faces, differ, lead, gas, str(seen)])
		SettlingScenes.step(t, scene, tick, run)
		point = L.tick_booked(t, point, books)
	quit(0)
