extends SceneTree
## Scratch (controller, 2026-12-14, R218): a tick-form scene run as the
## probe runs it, to `ticks`; then, for the rows `row - up` to `row`, each
## column's cell: the amounts of the heavy and the light substance (by
## density, the two largest sums of the row), the fill, the type, the
## leader, rho, inv_rho, p and the u face on its left. args: scene ticks
## row up [every]: with `every`, the dump also at each tick that divides.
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
	var row := int(args[2])
	var up := int(args[3])
	var every := int(args[4]) if args.size() > 4 else 0
	var t: CellTick = SettlingScenes.build(scene)
	var twin := t.solver as LiquidTwinSolver
	var point := L.scene_point(t)
	var books := PackedStringArray()
	var run := {}
	print("CELLS %s %d ticks, variant %d v0d %s mass %s" % [scene, ticks, LiqNormalise.diag_variant(), OS.get_environment("DIAG_V0D"), OS.get_environment("DIAG_MASS")])
	for tick in range(ticks + 1):
		if tick > 0:
			for k in range(SUBSTEPS):
				t.run_substeps(k, 1)
		SettlingScenes.step(t, scene, tick, run)
		point = L.tick_booked(t, point, books)
		if tick == ticks or (every > 0 and tick > 0 and tick % every == 0):
			_dump(twin.state, tick, row, up)
	quit(0)


func _dump(s: LiquidState, tick: int, row: int, up: int) -> void:
	var amount := {}
	var moving := 0
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a == 0:
			continue
		if s.particle(i, LiquidConstants.W_VEL_X) != 0 or s.particle(i, LiquidConstants.W_VEL_Y) != 0:
			moving += 1
		var c := s.cell_of_particle(i)
		var sub := s.particle(i, LiquidConstants.W_SUBSTANCE)
		if not amount.has(c):
			amount[c] = {}
		amount[c][sub] = int(amount[c].get(sub, 0)) + a
	print("TICK %d: particles with a velocity %d" % [tick, moving])
	for y in range(row - up, row + 1):
		var line := "row %d:" % y
		for x in range(s.width):
			var c := y * s.width + x
			if s.obstacle[c] == 1:
				continue
			var parts := ""
			var held: Dictionary = amount.get(c, {})
			var subs := held.keys()
			subs.sort()
			for sub in subs:
				parts += "%d=%d " % [sub, int(held[sub]) / 1024]
			line += "\n  x%d [%s] fill %d type %d lead %d rho %d inv %d p %d u_left %d v_top %d" % [x, parts.strip_edges(), s.fill_all[c] / 1024, s.type[c], s.dominant[c], s.rho[c], s.inv_rho[c], s.p[c], s.u[y * (s.width + 1) + x], s.v[y * s.width + x]]
		print(line)
