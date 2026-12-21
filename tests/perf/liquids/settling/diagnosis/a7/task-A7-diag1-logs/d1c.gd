extends SceneTree
## Diagnosis 1c: a still pool laid by hand, driven as the probes' test
## drives its scenes; args: cols rows variant pmode limit.
## variant: none | eighth | quarter | sand | oil ; pmode: hydro | zero | cycle

const P := preload("res://tests/unit/test_liquid_probes.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const POS_ONE := FixedMath.POS_ONE
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const TOP := 4


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var a := OS.get_cmdline_user_args()
	var cols := int(a[0])
	var rows := int(a[1])
	var variant: String = a[2]
	var pmode: String = a[3]
	var limit := int(a[4])
	var w := cols + 2
	var h := TOP + rows + 1
	var bottom := TOP + rows - 1
	var props := L.props()
	var oil := -1
	if variant == "oil":
		oil = props.add_ppm("Oil", SubstanceDef.Phase.LIQUID, 800_000, 1_000_000, 150_000, 1_000_000, Color.WHITE, 1_000_000, 700_000)
	var solver := LiquidTwinSolver.new()
	solver.setup(w, h, props, 1)
	solver.set_obstacles(L.state(w, h).obstacle)
	var s := solver.state
	var world := CellWorld.new(w, h)
	var centre := (cols + 1) / 2
	var special := -1
	for y in range(TOP, bottom + 1):
		for x in range(1, cols + 1):
			var slot := 0
			for sy in P.SUB_Y:
				for sx in P.SUB_X:
					var sub := H.WATER
					var kind := LiquidConstants.KIND_LIQUID
					if x == centre and y == bottom and (variant == "eighth" and slot == 6 or variant == "quarter" and slot >= 6 or variant == "full"):
						sub = H.MERCURY
					elif x == centre and y == bottom and variant == "sand" and slot == 6:
						sub = H.SAND
						kind = LiquidConstants.KIND_SEDIMENT
					elif x == centre and y == TOP and variant == "oil" and slot == 0:
						sub = oil
					var i := L.add(s, x * POS_ONE + sx, y * POS_ONE + sy, 0, 0, sub, kind, SPAWN, world.ambient_energy_of(SPAWN, sub, props))
					if sub != H.WATER:
						special = i
					slot += 1
	if pmode == "hydro":
		for y in range(TOP, bottom + 1):
			for x in range(1, cols + 1):
				s.p[y * w + x] = P.GRAVITY * (y - TOP + 1)
	elif pmode == "cycle":
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[5]))
		var pp: Array = d["p"]
		assert(pp.size() == s.cell_count)
		for c in range(s.cell_count):
			s.p[c] = int(pp[c])
	var hash0 := solver.state_hash()
	var rest := -1
	var last_run := -1
	var wakes := 0
	var was_asleep := false
	var last_trace: Array = []
	var run_before := 0
	for k in range(limit):
		s.trace = []
		s.dump_on = k == 0 and a.size() > 6 and a[6] == "dump"
		s.trace_on = true
		run_before = solver.substeps_run()
		var r := P._drive(solver, false, k, 1)
		s.trace_on = false
		var ran := solver.substeps_run() > run_before
		if ran:
			last_run = k
			last_trace = s.trace
			if was_asleep:
				wakes += 1
		var asleep_now: bool = s.changed[1 - s.flag] == 0 and P._max_vel(s) == 0
		was_asleep = asleep_now
		if rest < 0 and r > 0:
			rest = r
	var nsp := 0
	var njac := 0
	var jmax := 0
	var stages := {}
	var cells := {}
	for e in last_trace:
		if e[0] == "sp":
			nsp += 1
			stages[e[1]] = int(stages.get(e[1], 0)) + 1
		else:
			njac += 1
			jmax = maxi(jmax, absi(int(e[5]) - int(e[4])))
			cells[Vector2i(e[2], e[3])] = true
	var rows_hit := {}
	for c in cells:
		rows_hit[c.y] = true
	var srow := (s.particle(special, LiquidConstants.W_POS_Y) >> FixedMath.POS_SHIFT) if special >= 0 else -1
	print("SCENE cols %d rows %d %s p=%s: first rest at substep %d; substeps run %d skipped %d; last substep run %d; woken after a rest %d times; hash moved %s; live %d; special particle row %d; in the last substep run: stores %d %s, jacobi flips %d in %d cells (rows %s), max|out-cur| %d; verdict at end %d" % [
		cols, rows, variant, pmode, rest, solver.substeps_run(), solver.substeps_skipped(), last_run, wakes,
		str(solver.state_hash() != hash0), s.live, srow, nsp, str(stages), njac, cells.size(), str(rows_hit.keys()), jmax, s.changed[1 - s.flag]])
	quit(0)
