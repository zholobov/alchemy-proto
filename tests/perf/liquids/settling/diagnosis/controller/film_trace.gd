extends SceneTree
## Scratch (controller, 2026-12-14, R214 check 3): an uneven water film on
## a flat mercury pool, to see what the free surface's sign does. A box 16
## wide in a wall ring; two rows of mercury laid full; the row above laid
## with `left` eighths of water a column in columns 1 to 8 and `right`
## eighths in columns 9 to 16. A line a substep for the first `fine`
## ticks, then a line a tick: the largest u face between two mercury
## cells of the top mercury row, the mercury's fastest particle, the
## mercury out of its two rows, the film a column. args: left right ticks fine
## [lower film]: the two liquids' names (Mercury and Water when left out;
## the lines still say "mercury" for the lower liquid).
const ROWS := 6
const W := 16


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var left := int(args[0])
	var right := int(args[1])
	var ticks := int(args[2])
	var fine := int(args[3])
	var props := SettlingScenes._registry()
	var lower_name := str(args[4]) if args.size() > 4 else "Mercury"
	var film_name := str(args[5]) if args.size() > 5 else "Water"
	var mercury := props.id_of(lower_name)
	var water := props.id_of(film_name)
	var solver := SettlingScenes._twin(W + 2, ROWS + 2, props, SettlingScenes._ring(W + 2, ROWS + 2))
	for x in range(1, W + 1):
		SettlingScenes._lay_eighths(solver, props, x, ROWS, mercury, SettlingScenes.LIQUID, 8)
		SettlingScenes._lay_eighths(solver, props, x, ROWS - 1, mercury, SettlingScenes.LIQUID, 8)
		var e := left if x <= W / 2 else right
		if e > 0:
			SettlingScenes._lay_eighths(solver, props, x, ROWS - 2, water, SettlingScenes.LIQUID, e)
	var s := solver.state
	print("FILM %d|%d eighths of %s on %s, variant %d, live %d" % [left, right, film_name, lower_name, LiqNormalise.diag_variant(), solver.live_count()])
	var first_sleep := -1
	var worst_u := 0
	var worst_m := 0
	for t in range(ticks):
		var skipped0 := solver.substeps_skipped()
		for k in range(LiquidConstants.SUBSTEPS_PER_TICK):
			solver.run_substeps(k, 1)
			var line := _line(s, mercury, water)
			worst_u = maxi(worst_u, absi(line["u"]))
			worst_m = maxi(worst_m, line["m_top"])
			if t < fine:
				print("t %d s %d | %s" % [t, k, line["text"]])
		if solver.substeps_skipped() - skipped0 == LiquidConstants.SUBSTEPS_PER_TICK:
			if first_sleep < 0:
				first_sleep = t
		else:
			first_sleep = -1
		if t >= fine and (t % 5 == 4 or t == ticks - 1):
			print("tick %d | %s" % [t, _line(s, mercury, water)["text"]])
	print("END first tick of the last sleep %d | largest mercury u face %d | fastest mercury particle %d" % [first_sleep, worst_u, worst_m])
	quit(0)


func _line(s: LiquidState, mercury: int, water: int) -> Dictionary:
	var y := ROWS - 1
	var u_big := 0
	var u_at := 0
	for x in range(2, W + 1):
		var u := s.u[y * (s.width + 1) + x]
		if absi(u) > absi(u_big):
			u_big = u
			u_at = x
	var m_top := 0
	var m_x := 0
	var nonzero := 0
	var out := 0
	var film := PackedInt32Array()
	film.resize(s.width)
	var merc_col := PackedInt32Array()
	merc_col.resize(s.width)
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a == 0:
			continue
		var c := s.cell_of_particle(i)
		var vx := s.particle(i, LiquidConstants.W_VEL_X)
		var vy := s.particle(i, LiquidConstants.W_VEL_Y)
		if vx != 0 or vy != 0:
			nonzero += 1
		if s.particle(i, LiquidConstants.W_SUBSTANCE) == mercury:
			merc_col[c % s.width] += a
			if maxi(absi(vx), absi(vy)) > m_top:
				m_top = maxi(absi(vx), absi(vy))
				m_x = vx
			if c / s.width < ROWS - 1:
				out += a
		elif s.particle(i, LiquidConstants.W_SUBSTANCE) == water:
			film[c % s.width] += a
	var f := ""
	var m := ""
	for x in range(1, W + 1):
		f += " %d" % (film[x] / 1024)
		m += " %d" % ((merc_col[x] - 2 * 1048576) / 1024)
	var p := ""
	for x in range(1, W + 1):
		p += " %d" % s.p[y * s.width + x]
	return {"u": u_big, "m_top": m_top, "text": "nonzero %d | u %d at face %d | mercury fastest %d (vx %d) out of its rows %d q | film/1024:%s | mercury col - 2 cells /1024:%s | p top mercury row:%s" % [
		nonzero, u_big, u_at, m_top, m_x, out, f, m, p]}
