extends SceneTree
## Scratch (controller, 2026-12-14, R214 check 4): the resting interface of
## a two-liquid tick-form scene, a particle at a time, and what the settle
## stage values at each edge of the denser liquid's upper row. args:
## scene ticks row x0 x1 seed_q after. row is the upper row of the step.
## With seed_q > 0: at every edge where one cell of the row holds the
## denser liquid and its neighbour holds none of it, seed_q quanta are
## carved out of the fuller cell's largest particle into a new particle in
## the empty neighbour; the run goes on `after` ticks with the skip off and
## the row is printed again.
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
	var x0 := int(args[3])
	var x1 := int(args[4])
	var seed_q := int(args[5])
	var after := int(args[6])
	var t: CellTick = SettlingScenes.build(scene)
	var twin := t.solver as LiquidTwinSolver
	var point := L.scene_point(t)
	var books := PackedStringArray()
	var run := {}
	var rest_from := -1
	for tick in range(ticks + 1):
		var skipped := 0
		if tick > 0:
			var s0 := twin.substeps_skipped()
			for k in range(SUBSTEPS):
				t.run_substeps(k, 1)
			skipped = twin.substeps_skipped() - s0
		if tick > 0 and skipped == SUBSTEPS and _nonzero(twin.state) == 0:
			if rest_from < 0:
				rest_from = tick
		else:
			rest_from = -1
		SettlingScenes.step(t, scene, tick, run)
		point = L.tick_booked(t, point, books)
	var s := twin.state
	var heavy := -1
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) > 0:
			var sub := s.particle(i, LiquidConstants.W_SUBSTANCE)
			if heavy < 0 or s.substance_density[sub] > s.substance_density[heavy]:
				heavy = sub
	print("STEP %s at tick %d, variant %d, at rest from %d, denser substance %d" % [scene, ticks, LiqNormalise.diag_variant(), rest_from, heavy])
	_rows(s, heavy, row, x0, x1)
	LiqCellLists.run(s)
	for x in range(x0, x1):
		var a := row * s.width + x
		var ha := _held(s, a, heavy)
		var hb := _held(s, a + 1, heavy)
		if (ha.size() == 0) == (hb.size() == 0):
			continue
		_pair(s, a, a + 1, true)
		_pair(s, a, a + s.width, false)
		_pair(s, a + 1, a + 1 + s.width, false)
	if seed_q <= 0:
		quit(0)
		return
	var seeded := 0
	for x in range(x0, x1):
		var a := row * s.width + x
		var ha := _held(s, a, heavy)
		var hb := _held(s, a + 1, heavy)
		if (ha.size() == 0) == (hb.size() == 0):
			continue
		var from: Array = ha if ha.size() > 0 else hb
		var to_x := x + 1 if ha.size() > 0 else x
		var giver: int = from[0]
		for i: int in from:
			if s.particle(i, LiquidConstants.W_AMOUNT) > s.particle(giver, LiquidConstants.W_AMOUNT):
				giver = i
		var amount := s.particle(giver, LiquidConstants.W_AMOUNT)
		if amount <= 2 * seed_q:
			continue
		s.set_particle(giver, LiquidConstants.W_AMOUNT, amount - seed_q)
		L.add(s, to_x * FixedMath.POS_ONE + FixedMath.POS_ONE / 2, s.particle(giver, LiquidConstants.W_POS_Y), 0, 0, heavy,
			LiquidConstants.KIND_LIQUID, seed_q, t.world.ambient_energy_of(seed_q, heavy, t.props))
		seeded += 1
		print("SEED %d q of substance %d from particle %d (%d q) of column %d into column %d" % [seed_q, heavy, giver, amount, x if ha.size() > 0 else x + 1, to_x])
	twin.skip_enabled = false
	for tick in range(after):
		for k in range(SUBSTEPS):
			t.run_substeps(k, 1)
	print("AFTER %d seeds and %d ticks with the skip off: %d particles with a velocity" % [seeded, after, _nonzero(s)])
	_rows(s, heavy, row, x0, x1)
	quit(0)


func _nonzero(s: LiquidState) -> int:
	var n := 0
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) > 0 and (s.particle(i, LiquidConstants.W_VEL_X) != 0 or s.particle(i, LiquidConstants.W_VEL_Y) != 0):
			n += 1
	return n


func _held(s: LiquidState, cell: int, sub: int) -> Array:
	var out := []
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.particle(i, LiquidConstants.W_SUBSTANCE) == sub and s.cell_of_particle(i) == cell:
			out.append(i)
	return out


func _rows(s: LiquidState, heavy: int, row: int, x0: int, x1: int) -> void:
	for y in range(row - 1, row + 2):
		var line := "row %d:" % y
		for x in range(x0, x1 + 1):
			var c := y * s.width + x
			var h := ""
			var l := ""
			for i in range(s.live):
				var a := s.particle(i, LiquidConstants.W_AMOUNT)
				if a == 0 or s.cell_of_particle(i) != c:
					continue
				if s.particle(i, LiquidConstants.W_SUBSTANCE) == heavy:
					h += ("+" if h != "" else "") + str(a / 1024)
				else:
					l += ("+" if l != "" else "") + str(a / 1024)
			line += " %d[%s|%s]" % [x, h, l]
		print(line + "   (per cell: the denser liquid's particles | the others', in 1/1024 of a cell)")


func _pair(s: LiquidState, a: int, b: int, horizontal: bool) -> void:
	if not LiqSettle.pair_runs(s, a, b):
		print("PAIR (%d,%d)-(%d,%d): does not run" % [a % s.width, a / s.width, b % s.width, b / s.width])
		return
	var pair := LiqSettlePair.new(s, a, b, horizontal)
	var tally := LiqSettleTally.new()
	var best := LiqSettle.choose(pair, s, false, tally)
	print("PAIR (%d,%d)-(%d,%d) %s: gravity open %s, loud %s, best kind %d (0 is none), valued %d, refused for want of a receiver %d" % [a % s.width, a / s.width,
		b % s.width, b / s.width, "horizontal" if horizontal else "vertical", str(LiqSettle.gravity_open(pair)), str(pair.loud), best.kind, best.valued, tally.no_receiver])
