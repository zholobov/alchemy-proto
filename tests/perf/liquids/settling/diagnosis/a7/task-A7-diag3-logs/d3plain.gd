extends SceneTree
## Diagnosis 3, uninstrumented and self-contained (for older trees): lays a
## width box as SettlingScenes._width_box lays it at e0e4174 (interior w
## by 4 in a wall ring, the floor row full, `eighths` eighths a column on
## the row above as whole cells from the left, the remainder in the next
## cell; each eighth on the sink lattice at its ambient energy; a bare
## twin at seed 1) and runs it as the probe runs FORM_TWIN (a substep a
## call, n % 12, skip on), printing a T line every --every ticks and at
## the first sleep: hash, live, nonzero velocities, substeps run.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const SUB := LiquidConstants.SUBSTEPS_PER_TICK
const POS := FixedMath.POS_ONE
const EIGHTH := FixedMath.FRAC_ONE / 8
const SX: Array[int] = [FixedMath.POS_ONE / 4, 3 * FixedMath.POS_ONE / 4]
const SY: Array[int] = [FixedMath.POS_ONE / 8, 3 * FixedMath.POS_ONE / 8, 5 * FixedMath.POS_ONE / 8, 7 * FixedMath.POS_ONE / 8]


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var o := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			o[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
	var w := int(o.get("w", "33"))
	var liquid_name := str(o.get("liquid", "Oil"))
	var eighths := int(o.get("eighths", "3"))
	var ticks := int(o.get("ticks", "400"))
	var every := int(o.get("every", "25"))
	var registry := load("res://src/substance/substance_registry.gd")
	var defs: Array = [null]
	for path: String in registry.SUBSTANCE_PATHS:
		defs.append(load(path) as SubstanceDef)
	var props := CellProps.from_substances(defs)
	var liquid := props.id_of(liquid_name)
	var solver := LiquidTwinSolver.new()
	solver.setup(w + 2, 6, props, 1)
	solver.set_obstacles(L.state(w + 2, 6).obstacle.duplicate())
	for x in range(1, w + 1):
		_lay(solver, props, x, 4, liquid, 8)
	var total := eighths * w
	for x in range(1, total / 8 + 1):
		_lay(solver, props, x, 3, liquid, 8)
	if total % 8 > 0:
		_lay(solver, props, total / 8 + 1, 3, liquid, total % 8)
	var s := solver.state
	print("=== d3plain w %d %s eighths %d: live %d hash %d ===" % [w, liquid_name, eighths, s.live, solver.state_hash()])
	var first_sleep := -1
	var asleep_run := 0
	var tick_ran := 0
	var t0 := Time.get_ticks_msec()
	for n in range(ticks * SUB):
		var r0 := solver.substeps_run()
		solver.run_substeps(n % SUB, 1)
		tick_ran += solver.substeps_run() - r0
		if (n + 1) % SUB == 0:
			var t := (n + 1) / SUB
			if tick_ran == 0:
				asleep_run += 1
				if first_sleep < 0:
					first_sleep = t
			else:
				asleep_run = 0
			if t % every == 0 or first_sleep == t:
				var nz := 0
				for i in range(s.live):
					if s.particle(i, LiquidConstants.W_AMOUNT) > 0 and (s.particle(i, LiquidConstants.W_VEL_X) != 0 or s.particle(i, LiquidConstants.W_VEL_Y) != 0):
						nz += 1
				print("T %d hash %d live %d nonzero %d ran %d | %d s" % [t, solver.state_hash(), s.live, nz, tick_ran, (Time.get_ticks_msec() - t0) / 1000])
				print(_prof(s, t))
			tick_ran = 0
			if asleep_run >= 3:
				break
	print("END first_sleep %d hash %d" % [first_sleep, solver.state_hash()])
	quit(0)


func _lay(solver: LiquidTwinSolver, props: CellProps, x: int, y: int, sub: int, count: int) -> void:
	var s := solver.state
	var energy := CellWorld.new(1, 1).ambient_energy_of(EIGHTH, sub, props)
	var slots: Array[int] = []
	for _round in range(count / 8):
		for k in range(8):
			slots.append(k)
	for k in range(count % 8):
		slots.append(8 - count % 8 + k)
	for slot in slots:
		L.add(s, x * POS + SX[slot % 2], y * POS + SY[slot / 2], 0, 0, sub, LiquidConstants.KIND_LIQUID, EIGHTH, energy)


func _prof(s: LiquidState, t: int) -> String:
	## Row 3 and the floor row by column in units of 1024 q, and the
	## count of particles in each row-3 cell.
	var parts := PackedStringArray()
	var counts := PackedStringArray()
	var floor_parts := PackedStringArray()
	for x in range(1, s.width - 1):
		var a := 0
		var n := 0
		var f := 0
		for i in range(s.live):
			var q := s.particle(i, LiquidConstants.W_AMOUNT)
			if q <= 0:
				continue
			var c := s.cell_of_particle(i)
			if c == (s.height - 3) * s.width + x:
				a += q
				n += 1
			elif c == (s.height - 2) * s.width + x:
				f += q
		parts.append(str(a / 1024))
		counts.append(str(n))
		floor_parts.append(str(f / 1024))
	return "PROF %d | top %s | n %s | floor %s" % [t, " ".join(parts), " ".join(counts), " ".join(floor_parts)]
