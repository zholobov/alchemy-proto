extends SceneTree
## Scratch (controller, diagnosis round, ruling R205): the still column
## (`slack`) run as the probe runs it, then one tick on a copy with the
## grid and the moving particles printed. args: ticks_before rows_from rows_to
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const PW := LiquidConstants.PARTICLE_WORDS


class StagedTwin extends LiquidTwinSolver:
	var watch: Array[int] = []
	var y0 := 0
	var y1 := 0
	var verbose := false

	func _dump_particles(label: String) -> void:
		var s := state
		var line := label
		for i in watch:
			line += " | #%d (%d.%05d,%d.%05d) v(%d,%d)" % [i, s.particle(i, LiquidConstants.W_POS_X) >> 16, s.particle(i, LiquidConstants.W_POS_X) & 65535,
				s.particle(i, LiquidConstants.W_POS_Y) >> 16, s.particle(i, LiquidConstants.W_POS_Y) & 65535,
				s.particle(i, LiquidConstants.W_VEL_X), s.particle(i, LiquidConstants.W_VEL_Y)]
		print(line)

	func _dump_grid(label: String) -> void:
		var s := state
		print(label)
		for y in range(y0, y1 + 1):
			var line := "  y%2d" % y
			for x in range(s.width):
				var c := y * s.width + x
				if s.obstacle[c] == 1:
					line += "        ##"
				else:
					line += " %7d%s" % [s.fill_all[c], "F" if s.type[c] == LiquidConstants.TYPE_FLUID else "a"]
			print(line)
		for y in range(y0, y1 + 1):
			var line := "  v%2d" % y
			for x in range(s.width):
				line += " %8d" % s.v[y * s.width + x]
			print(line)
		for y in range(y0, y1 + 1):
			var line := "  u%2d" % y
			for x in range(s.width + 1):
				line += " %8d" % s.u[y * (s.width + 1) + x]
			print(line)
		for y in range(y0, y1 + 1):
			var line := "  p%2d" % y
			for x in range(s.width):
				line += " %8d" % s.p[y * s.width + x]
			print(line)

	func _run_substep(index: int) -> void:
		var s := state
		var on: bool = s.spigot["on"]
		if on:
			LiqSpigot.run(s, _tick, index, _run_seed)
		LiqClear.run(s)
		LiqCellLists.run(s)
		LiqP2g.run(s)
		LiqNormalise.run(s)
		LiqMass.run(s)
		LiqDensity.run(s)
		LiqWallZero.run(s)
		LiqSaveVel.run(s)
		if verbose:
			_dump_grid("substep %d after P2G (the field the particles carry)" % index)
		LiqGravity.run(s)
		LiqDivergence.run(s)
		LiqJacobi.run(s, LiquidConstants.JACOBI_ITERATIONS)
		LiqGradient.run(s)
		LiqExtrapolate.run(s)
		LiqViscosity.run(s)
		LiqWallZero.run(s)
		if verbose:
			_dump_grid("substep %d after the projection and viscosity" % index)
		_dump_particles("substep %d before G2P" % index)
		LiqG2p.run(s)
		_dump_particles("substep %d after G2P " % index)
		LiqBuoyancy.run(s)
		LiqAdvect.run(s)
		_dump_particles("substep %d after adv " % index)
		var tally := LiqSettleTally.new()
		LiqSettle.run(s, settle_flags, tally)
		_dump_particles("substep %d after settle (taken %s)" % [index, str(tally.taken)])
		LiqSurface.run(s)
		_asleep = s.changed[s.flag] == 0
		print("substep %d changed flag %d" % [index, s.changed[s.flag]])
		_woken = false
		s.flag = 1 - s.flag
		_substeps_run += 1
		_ran_since_readback += 1


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var before := int(args[0])
	var scene := str(args[3]) if args.size() > 3 else "slack"
	var t: CellTick = SettlingScenes.build(scene)
	var twin := t.solver as LiquidTwinSolver
	var point := L.scene_point(t)
	var books := PackedStringArray()
	var run := {}
	for tick in range(before + 1):
		if tick > 0:
			for k in range(SUBSTEPS):
				t.run_substeps(k, 1)
		SettlingScenes.step(t, scene, tick, run)
		point = L.tick_booked(t, point, books)
	var copy := StagedTwin.new()
	copy.state = SettlingMeasure._copy(twin.state)
	copy.skip_enabled = false
	copy.y0 = int(args[1])
	copy.y1 = int(args[2])
	var s := copy.state
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) != 0 and (s.particle(i, LiquidConstants.W_VEL_X) != 0 or s.particle(i, LiquidConstants.W_VEL_Y) != 0):
			copy.watch.append(i)
	print("TRACE %s after %d ticks: live %d, particles with a velocity %d: %s" % [scene, before, twin.live_count(), copy.watch.size(), str(copy.watch)])
	for i in copy.watch:
		print("  #%d amount %d substance %d kind %d" % [i, s.particle(i, LiquidConstants.W_AMOUNT), s.particle(i, LiquidConstants.W_SUBSTANCE), s.particle(i, LiquidConstants.W_KIND)])
	for k in range(SUBSTEPS):
		copy.verbose = k == 0 or k == SUBSTEPS - 1
		copy.run_substeps(k, 1)
	quit(0)
