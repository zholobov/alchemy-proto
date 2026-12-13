extends SceneTree
## Headless settle probe (liquids design 2026-11-02, sections 1, 6.3 to 6.6,
## 9 scenario 1 and 10 probe 2; plan Task 9c, the controller's addition):
## does a DISTURBED pool come to rest? Probe 2 of design 10 (twin_probe.gd
## and REPORT.md, plan Task 9) tested rest from a calm start only and
## passed; Task 9b found, sinking one mercury particle through the same
## pool, that the pool loosened and its free surface kept simmering with
## the Archimedes stage silent (REPORT.md, the rerun with the mass rule).
## The user's experience of section 1, "once the spigot stops, the pool
## calms over a few seconds and ends flat", and scenario 1 of section 9
## (every particle velocity 0 and the solver asleep within 50 ticks of the
## spigot stopping) need rest from a disturbed start, and the GPU port
## transcribes the twin, so this probe measures it before Task 10. Three
## scenes, each on the 16x16 pool of twin_probe.gd (water in columns 1 to
## 14 and rows TOP_ROW to BOTTOM_ROW, eight particles of SPAWN_AMOUNT_Q per
## cell at the sub-cell centres, velocity 0, the hand-set hydrostatic p,
## the calm start), run on TwinProbeSolver (LiquidTwinSolver's substep with
## REST_SPEED_Q and DENSITY_STIFFNESS_Q as knobs; the water's viscosity_q
## is scaled in the substance table the solver is set up with, data and not
## a law, design 6.5) with the skip enabled, one substep at a time to
## RUN_LIMIT substeps (ten seconds), the figures printed every PRINT_EVERY
## substeps: max |u| and max |v| over the kept faces after stage 12 (the
## field the particles sample; the other faces are 0 then), max |vel| over
## the live particles, the particles above the original surface row and
## those in cells typed AIR, the FLUID cells and how many are over and
## under FRAC_ONE, max |p|, the residual of the solve, the changed verdict
## and substeps_skipped. A, the splash: one water particle of
## SPAWN_AMOUNT_Q at rest in row DROP_ROW over the pool's centre column,
## falling in. B, the short pour: the spigot on for POUR_TICKS tick at
## rate_q POUR_RATE, aimed straight down at POUR_SPEED from the same point,
## set through LiquidTwinSolver.apply with the event of design 6.7, then
## off. C, the sink: Task 9b's lone mercury tracer, a mercury particle of
## SPAWN_AMOUNT_Q in the first slot of the top centre cell in place of the
## water, from the hand-set p this time (9b ran it from p = 0), for
## comparison with its report; its lines add the tracer's row and vy, its
## cell's particle count and the density stage 3c loaded it with (rho),
## whether LiqBuoyancy.rests_in_medium holds for it, the substep it reached
## the floor and how often that predicate flipped since (the re-review's
## first control: the support rule is a hard threshold on fill_all[dest],
## so a minority particle on a packed layer whose top cell dips under full
## would alternate between the medium's density and its own; the obstacle
## clause makes a drop on the floor immune). GATE per scene: the pool rests
## (the changed verdict clear and every particle velocity 0) within
## REST_WINDOW substeps, five seconds, the user's "a few seconds"; the
## figure is the resting substep, or the state at REST_WINDOW and at
## RUN_LIMIT when it does not rest. A resting scene then runs a tick with
## the skip (every substep skipped) and a tick with the skip off, whose
## hash must equal the resting hash (the rest is a fixed point of the
## substep, exact P5). Every scene prints its surface profile (the top
## FLUID row per column, that cell's fill, the particles above it) and the
## bottom row's p per column against the hand-set value (the re-review's
## second control: under ruling R24 a supported minority's excess weight
## leaves the pressure field, so the floor under a resting drop reads a
## pure water column's p); a scene that does not rest adds its centre
## column and a trace of two particles over TRACE_SUBSTEPS more substeps,
## the highest and the fastest, with the cell each starts the substep in,
## that cell's type, fill and top and bottom faces, the velocity before,
## blended (TwinProbeSolver.tracked_vy, the stage-13 value before the rest
## rule) and after, and the position: the evidence for the diagnosis in
## REPORT.md. Then the knob sweep on A and B: REST_SPEED_Q over SWEEP_REST,
## the water's viscosity over SWEEP_VISC (1, 3 and 10 times its 300_000
## ppm; the explicit diffusion of stage 11 is stable up to a coefficient
## of 1 / 4 per substep, a viscosity_q of 3 * FRAC_ONE, which the tenfold
## 3_145_720 just meets) and DENSITY_STIFFNESS_Q over SWEEP_STIFFNESS,
## each combination run to SWEEP_LIMIT substeps, the resting substep or
## "none" per combination as a line with the end state and as a matrix
## row. The first GATE runs the probe's solver against LiquidTwinSolver
## over CHECK_SUBSTEPS substeps of A at the constants in force (the knobs
## and the table at x1 stand for the base). Every GATE prints its figure
## beside the verdict and the script quits 0 whatever they say (a FAIL is
## data for REPORT.md). Nothing in src/liquids changes for this, and no
## law or constant is changed by it: the task reports. Integer figures
## throughout; a position prints as cell.hundredths by integer arithmetic.
## Not a unit test: the runner discovers test_*.gd under tests/unit/ only.
##
## Parts: a substep of the 16x16 pool costs about 50 ms on the twin, so the
## three scenes take about three minutes and the 48 sweep runs up to 24,
## and GDScript threads give no speedup (the VM serialises them), so the
## probe takes its part from the user arguments after "--" and the parts
## run as parallel processes: "scenes" runs the check and the three gated
## scenes; "sweep A 655" (or B, or another SWEEP_REST value, or no value
## for all four) runs that scene's sweep row(s); no part runs everything
## serially; "quick" cuts every limit to a few ticks for a smoke run.
## Usage, the parts in parallel (about four minutes of wall time, each
## part under its own timeout), their outputs concatenated in REPORT.md:
##   timeout 900 godot --path . --headless -d --script tests/perf/liquids/settle_probe.gd -- scenes < /dev/null
##   timeout 900 godot --path . --headless -d --script tests/perf/liquids/settle_probe.gd -- sweep A 655 < /dev/null
##   (and sweep A 1311, A 2621, A 5242, B 655, B 1311, B 2621, B 5242)
## The smoke run: the same with "-- quick" (everything, about a minute).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const POS_ONE := FixedMath.POS_ONE
const FRAC_ONE := FixedMath.FRAC_ONE
const HALF := POS_ONE / 2
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GRAVITY := LiquidConstants.GRAVITY_SUBSTEP_Q
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const FLUID := LiquidConstants.TYPE_FLUID
const AIR := LiquidConstants.TYPE_AIR
const W_POS_X := LiquidConstants.W_POS_X
const W_POS_Y := LiquidConstants.W_POS_Y
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_AMOUNT := LiquidConstants.W_AMOUNT
## The grid and the pool: columns 1 to GRID - 2 inside the ring, rows
## TOP_ROW to BOTTOM_ROW; the disturbance comes down CENTRE_COL from the
## centre of row DROP_ROW.
const GRID := 16
const TOP_ROW := 4
const BOTTOM_ROW := 14
const CENTRE_COL := 8
const DROP_ROW := 1
## The 2x4 sub-lattice of a cell's eight particles, the sub-cell centres.
const SUB_X: Array[int] = [POS_ONE / 4, 3 * POS_ONE / 4]
const SUB_Y: Array[int] = [POS_ONE / 8, 3 * POS_ONE / 8, 5 * POS_ONE / 8, 7 * POS_ONE / 8]
const RUN_SEED := 42
const SCENE_SPLASH := 0
const SCENE_POUR := 1
const SCENE_SINK := 2
const SCENE_NAMES: Array[String] = ["A, the splash", "B, the short pour", "C, the sink"]
const SCENE_LETTERS: Array[String] = ["A", "B", "C"]
## The pour: half a cell per tick, straight down at a cell per tick, for
## one tick (twelve particles of 43_690 or 43_691, a third of
## SPAWN_AMOUNT_Q each).
const POUR_RATE := FRAC_ONE / 2
const POUR_SPEED := POS_ONE
const POUR_TICKS := 1
const CHECK_SUBSTEPS := 20
const PRINT_EVERY := 20
const REST_WINDOW := 600
const RUN_LIMIT := 1200
const SWEEP_LIMIT := 600
const TRACE_SUBSTEPS := 20
const SWEEP_REST: Array[int] = [655, 1311, 2621, 5242]
const SWEEP_VISC: Array[int] = [1, 3, 10]
const SWEEP_STIFFNESS: Array[int] = [8192, 32_768]
## The smoke run's limits (-- quick).
const QUICK_WINDOW := 20
const QUICK_LIMIT := 40


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var quick := false
	var part := "all"
	var sweep_scene := -1
	var sweep_rest := 0
	for a in args:
		if a == "quick":
			quick = true
		elif a == "scenes" or a == "sweep":
			part = a
		elif a == "A":
			sweep_scene = SCENE_SPLASH
		elif a == "B":
			sweep_scene = SCENE_POUR
		elif a.is_valid_int():
			sweep_rest = a.to_int()
	var window := QUICK_WINDOW if quick else REST_WINDOW
	var limit := QUICK_LIMIT if quick else RUN_LIMIT
	var sweep_limit := QUICK_WINDOW if quick else SWEEP_LIMIT
	var v: Dictionary = Engine.get_version_info()
	print("=== settle probe: a disturbed pool's rest on the twin (liquids design 6.4, 9 scenario 1; plan Task 9c): part %s%s ===" % [
		part if part != "sweep" else "sweep %s %s" % ["A and B" if sweep_scene < 0 else SCENE_LETTERS[sweep_scene], str(SWEEP_REST) if sweep_rest == 0 else str(sweep_rest)],
		" (quick)" if quick else ""])
	print("Godot %s | debug build %s | arch %s | cpu %s" % [
		v["string"], OS.is_debug_build(), Engine.get_architecture_name(), OS.get_processor_name()])
	print("pool %dx%d, water rows %d to %d in columns 1 to %d, 8 particles of %d per cell, the hand-set hydrostatic p; constants in force: JACOBI_ITERATIONS %d, REST_SPEED_Q %d, DENSITY_STIFFNESS_Q %d, P_SETTLE_Q %d, FLIP %d/%d, VISC_RATE_DEN %d; water viscosity_q %d, mercury %d" % [
		GRID, GRID, TOP_ROW, BOTTOM_ROW, GRID - 2, SPAWN, LiquidConstants.JACOBI_ITERATIONS,
		LiquidConstants.REST_SPEED_Q, LiquidConstants.DENSITY_STIFFNESS_Q, LiquidConstants.P_SETTLE_Q,
		LiquidConstants.FLIP_NUM, LiquidConstants.FLIP_DEN, LiquidConstants.VISC_RATE_DEN,
		L.props().viscosity_q[H.WATER], L.props().viscosity_q[H.MERCURY]])
	print("scenes: A one water particle of %d at rest at (%d.50, %d.50) falling in; B the spigot at that point aimed (0, %d) at rate_q %d for %d tick, then off; C a mercury particle of %d in the first slot of cell (%d, %d); REST_WINDOW %d, RUN_LIMIT %d, SWEEP_LIMIT %d, PRINT_EVERY %d, the skip on" % [
		SPAWN, CENTRE_COL, DROP_ROW, POUR_SPEED, POUR_RATE, POUR_TICKS, SPAWN, CENTRE_COL, TOP_ROW,
		window, limit, sweep_limit, PRINT_EVERY])
	if part != "sweep":
		_check()
		_scenes(limit, window)
	if part != "scenes":
		_sweep(sweep_scene, sweep_rest, sweep_limit)
	quit(0)


func _scenes(limit: int, window: int) -> void:
	## The three gated scenes at the constants in force, each printed as it
	## completes, with its GATE.
	var t0 := Time.get_ticks_usec()
	for scene in range(SCENE_NAMES.size()):
		print("--- %s: %d substeps from the calm pool at REST_SPEED_Q %d, the water's viscosity x1, DENSITY_STIFFNESS_Q %d ---" % [
			SCENE_NAMES[scene], limit, LiquidConstants.REST_SPEED_Q, LiquidConstants.DENSITY_STIFFNESS_Q])
		var r := _job(_spec(scene, LiquidConstants.REST_SPEED_Q, 1, LiquidConstants.DENSITY_STIFFNESS_Q, limit, window, PRINT_EVERY, true))
		var lines: PackedStringArray = r["lines"]
		for line in lines:
			print(line)
		var rest: int = r["rest"]
		_gate("%s rests within %d substeps at the constants in force" % [SCENE_NAMES[scene], window],
			rest > 0 and rest <= window, _rest_figure(r, window, limit))
	print("the gated scenes took %d ms of wall time" % _ms(Time.get_ticks_usec() - t0))


func _solver(rest_q: int, visc: int, stiffness: int) -> TwinProbeSolver:
	## A GRID by GRID probe solver over the fixture's substances, the
	## water's viscosity_q scaled by visc in the table it is set up with
	## (L.props() builds a fresh CellProps each call), with the wall ring as
	## its mask and the two knobs set.
	var pr := L.props()
	pr.viscosity_q[H.WATER] = pr.viscosity_q[H.WATER] * visc
	var solver := TwinProbeSolver.new()
	solver.setup(GRID, GRID, pr, RUN_SEED)
	solver.set_obstacles(L.state(GRID, GRID).obstacle)
	solver.rest_speed_q = rest_q
	solver.density_stiffness_q = stiffness
	return solver


func _fill_pool(s: LiquidState, mercury: bool) -> int:
	## The pool of twin_probe.gd: eight water particles of SPAWN_AMOUNT_Q
	## per cell over columns 1 to GRID - 2 and rows TOP_ROW to BOTTOM_ROW
	## at the sub-cell centres (SUB_X by SUB_Y), velocity 0, carries 0, at
	## CellWorld.ambient_energy_of for water, cell by cell in row-major
	## order and within a cell sub-row by sub-row, so every cell's fill_all
	## is exactly FRAC_ONE and TYPE_FLUID. With mercury, the first slot of
	## the top centre cell (CENTRE_COL, TOP_ROW) holds a mercury particle of
	## SPAWN_AMOUNT_Q at its own ambient energy in place of the water
	## (Task 9b's lone tracer). Returns the mercury particle's index, -1
	## without one.
	var props := L.props()
	var world := CellWorld.new(GRID, GRID)
	var e_water := world.ambient_energy_of(SPAWN, H.WATER, props)
	var e_mercury := world.ambient_energy_of(SPAWN, H.MERCURY, props)
	var tracer := -1
	for y in range(TOP_ROW, BOTTOM_ROW + 1):
		for x in range(1, GRID - 1):
			var slot := 0
			for sy in SUB_Y:
				for sx in SUB_X:
					if mercury and slot == 0 and x == CENTRE_COL and y == TOP_ROW:
						tracer = L.add(s, x * POS_ONE + sx, y * POS_ONE + sy, 0, 0, H.MERCURY, LIQUID, SPAWN, e_mercury)
					else:
						L.add(s, x * POS_ONE + sx, y * POS_ONE + sy, 0, 0, H.WATER, LIQUID, SPAWN, e_water)
					slot += 1
	return tracer


func _set_hydrostatic(s: LiquidState) -> void:
	## p = GRAVITY_SUBSTEP_Q * (rows of water at or above the cell) on the
	## pool's cells, 0 elsewhere: the water column's exact fixed point
	## (twin_probe.gd derives it), so the pool starts calm.
	for y in range(TOP_ROW, BOTTOM_ROW + 1):
		for x in range(1, GRID - 1):
			s.p[y * GRID + x] = GRAVITY * (y - TOP_ROW + 1)


func _add_drop(s: LiquidState) -> int:
	## Scene A's droplet: one water particle of SPAWN_AMOUNT_Q at rest at
	## the centre of cell (CENTRE_COL, DROP_ROW), in the air over the
	## pool; returns its index.
	var props := L.props()
	var world := CellWorld.new(GRID, GRID)
	return L.add(s, CENTRE_COL * POS_ONE + HALF, DROP_ROW * POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN,
		world.ambient_energy_of(SPAWN, H.WATER, props))


func _event(on: bool) -> Dictionary:
	## The spigot event of design 6.7: water at the centre of cell
	## (CENTRE_COL, DROP_ROW), aimed straight down at POUR_SPEED, rate_q
	## POUR_RATE, on or off.
	return {"on": on, "x_q": CENTRE_COL * POS_ONE + HALF, "y_q": DROP_ROW * POS_ONE + HALF,
		"vel_x_q": 0, "vel_y_q": POUR_SPEED, "substance": H.WATER, "rate_q": POUR_RATE}


func _step(solver: LiquidTwinSolver, k: int, scene: int) -> void:
	## Substep k of the run as the boundary would drive it: at a tick's
	## first substep an apply with no edits, no spawns and the spigot
	## event, on during the pour's first POUR_TICKS ticks in scene B and
	## off otherwise (an off spigot wakes nothing, 6.4), then
	## run_substeps(substep, 1) with the substep's index within the tick,
	## which the spigot's hash reads.
	var tick := k / SUBSTEPS
	var sub := k - tick * SUBSTEPS
	if sub == 0:
		var no_spawns: Array[Dictionary] = []
		solver.apply(LiquidEdits.new(), no_spawns, _event(scene == SCENE_POUR and tick < POUR_TICKS), tick)
	solver.run_substeps(sub, 1)


func _verdict(s: LiquidState) -> int:
	## The changed flag of the last substep run, read after the driver's
	## flip: 1 when it stored a particle word or a pressure, 0 at rest.
	return s.changed[1 - s.flag]


func _row(s: LiquidState, i: int) -> int:
	return s.particle(i, W_POS_Y) >> FixedMath.POS_SHIFT


func _col(s: LiquidState, i: int) -> int:
	return s.particle(i, W_POS_X) >> FixedMath.POS_SHIFT


func _max_vel(s: LiquidState) -> int:
	## The largest |vel_x| or |vel_y| over the live particles.
	var m := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) == 0:
			continue
		m = maxi(m, maxi(absi(s.particle(i, W_VEL_X)), absi(s.particle(i, W_VEL_Y))))
	return m


func _above(s: LiquidState) -> int:
	## The live particles in a row above TOP_ROW, the original surface row.
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) != 0 and _row(s, i) < TOP_ROW:
			n += 1
	return n


func _in_air(s: LiquidState) -> int:
	## The live particles whose cell this substep's stage 3c typed AIR
	## (the type array holds the types of the cells the particles started
	## the substep in; a particle that crossed into another cell during
	## stage 14 is counted against that cell's type).
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) != 0 and s.type[s.cell_of_particle(i)] == AIR:
			n += 1
	return n


func _fill_counts(s: LiquidState) -> Array[int]:
	## [the TYPE_FLUID cells, those with fill_all above FRAC_ONE, those
	## below it].
	var fluid := 0
	var over := 0
	var under := 0
	for c in range(s.cell_count):
		if s.type[c] != FLUID:
			continue
		fluid += 1
		if s.fill_all[c] > FRAC_ONE:
			over += 1
		elif s.fill_all[c] < FRAC_ONE:
			under += 1
	return [fluid, over, under]


func _count_in_cell(s: LiquidState, cell: int) -> int:
	## The live particles whose cell is cell.
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) != 0 and s.cell_of_particle(i) == cell:
			n += 1
	return n


func _figures(solver: TwinProbeSolver, mercury: int) -> Dictionary:
	## The readings of the substep just run, the header's figures; the
	## tracer's, when there is one, read on the state the substep left
	## (its cell's rho and the predicate on this substep's stage-3 arrays).
	var s := solver.state
	var fills := _fill_counts(s)
	var f := {"max_u": TwinProbeSolver.max_abs(s.u), "max_v": TwinProbeSolver.max_abs(s.v),
		"max_vel": _max_vel(s), "above": _above(s), "air": _in_air(s),
		"fluid": fills[0], "over": fills[1], "under": fills[2],
		"max_p": solver.max_abs_p, "residual": solver.residual_div,
		"verdict": _verdict(s), "skipped": solver.substeps_skipped(), "mercury_row": -1, "mercury_vy": 0,
		"mercury_cell_n": 0, "mercury_rho": 0, "mercury_supported": false, "landed": -1, "flips": 0}
	if mercury >= 0:
		var c := s.cell_of_particle(mercury)
		f["mercury_row"] = _row(s, mercury)
		f["mercury_vy"] = s.particle(mercury, W_VEL_Y)
		f["mercury_cell_n"] = _count_in_cell(s, c)
		f["mercury_rho"] = s.rho[c]
		f["mercury_supported"] = LiqBuoyancy.rests_in_medium(s, mercury)
	return f


func _figure_text(f: Dictionary) -> String:
	## One state's figures as text.
	var text := "max |u| %d, max |v| %d, max |vel| %d, above row %d: %d, in AIR cells %d, FLUID cells %d (over %d, under %d), max |p| %d, residual %d, verdict %d, skipped %d" % [
		f["max_u"], f["max_v"], f["max_vel"], TOP_ROW, f["above"], f["air"], f["fluid"], f["over"], f["under"],
		f["max_p"], f["residual"], f["verdict"], f["skipped"]]
	var mercury_row: int = f["mercury_row"]
	if mercury_row >= 0:
		text += ", mercury row %d vy %d, its cell %d particles rho %d, supported %s, landed at %d, support flips since %d" % [
			mercury_row, f["mercury_vy"], f["mercury_cell_n"], f["mercury_rho"], f["mercury_supported"], f["landed"], f["flips"]]
	return text


func _short_text(f: Dictionary) -> String:
	## The figures a sweep line needs.
	return "max |u| %d, max |v| %d, max |vel| %d, above %d, in AIR %d, FLUID cells %d (over %d, under %d)" % [
		f["max_u"], f["max_v"], f["max_vel"], f["above"], f["air"], f["fluid"], f["over"], f["under"]]


func _pos_text(q: int) -> String:
	## A position quantum as cell.hundredths, by integer arithmetic.
	return "%d.%02d" % [q >> FixedMath.POS_SHIFT, ((q & (POS_ONE - 1)) * 100) >> FixedMath.POS_SHIFT]


func _type_text(t: int) -> String:
	return "FLUID" if t == FLUID else ("AIR" if t == AIR else "WALL")


func _surface_profile(s: LiquidState) -> String:
	## Per column 1 to GRID - 2: the top TYPE_FLUID row, that cell's fill
	## as a percentage of FRAC_ONE, and the live particles in the column
	## above that row (in cells typed AIR, so in free fall).
	var tops: Array[int] = []
	var fills: Array[int] = []
	var above: Array[int] = []
	for x in range(1, GRID - 1):
		var top := -1
		for y in range(GRID):
			if s.type[y * GRID + x] == FLUID:
				top = y
				break
		tops.append(top)
		fills.append((s.fill_all[top * GRID + x] * 100) / FRAC_ONE if top >= 0 else 0)
		var n := 0
		for i in range(s.live):
			if s.particle(i, W_AMOUNT) != 0 and _col(s, i) == x and _row(s, i) < top:
				n += 1
		above.append(n)
	return "surface: top FLUID row per column 1 to %d %s, its fill in percent %s, particles above it %s" % [
		GRID - 2, str(tops), str(fills), str(above)]


func _bottom_profile(s: LiquidState) -> String:
	## The bottom row's p per column 1 to GRID - 2 against the hand-set
	## value (a pure water column's): the control on ruling R24's under-read
	## (a supported minority loads its cell with the medium's density, so
	## its excess weight leaves the pressure field; under the drop's column
	## the floor's p would read about (14_155_776 - 1_048_576) / 1_048_576 *
	## 3276 / 8 = 5118 more if the drop weighed as mercury).
	var ps: Array[int] = []
	for x in range(1, GRID - 1):
		ps.append(s.p[BOTTOM_ROW * GRID + x])
	return "bottom row %d p per column 1 to %d %s (hand-set %d)" % [BOTTOM_ROW, GRID - 2, str(ps), GRAVITY * (BOTTOM_ROW - TOP_ROW + 1)]


func _column_profile(s: LiquidState, lines: PackedStringArray) -> void:
	## The centre column, rows DROP_ROW to BOTTOM_ROW: the type, the fill
	## in percent, p against the hand-set value, the v face above the cell
	## and the particles in the cell.
	lines.append("centre column %d, rows %d to %d (type, fill percent, p against the hand-set p, v face above, particles):" % [
		CENTRE_COL, DROP_ROW, BOTTOM_ROW])
	for y in range(DROP_ROW, BOTTOM_ROW + 1):
		var c := y * GRID + CENTRE_COL
		var hand := GRAVITY * (y - TOP_ROW + 1) if y >= TOP_ROW else 0
		lines.append("  row %2d: %-5s fill %3d%%, p %6d (hand-set %6d, over by %5d), v above %6d, %d particles" % [
			y, _type_text(s.type[c]), (s.fill_all[c] * 100) / FRAC_ONE, s.p[c], hand, s.p[c] - hand,
			s.v[s.v_index(CENTRE_COL, y)], _count_in_cell(s, c)])


func _highest(s: LiquidState) -> int:
	## The live particle with the smallest pos_y, the lowest index on a tie.
	var best := -1
	var best_y := GRID * POS_ONE
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) != 0 and s.particle(i, W_POS_Y) < best_y:
			best = i
			best_y = s.particle(i, W_POS_Y)
	return best


func _fastest(s: LiquidState) -> int:
	## The live particle with the largest |vel_y|, the lowest index on a tie.
	var best := -1
	var best_v := -1
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) != 0 and absi(s.particle(i, W_VEL_Y)) > best_v:
			best = i
			best_v = absi(s.particle(i, W_VEL_Y))
	return best


func _trace(solver: TwinProbeSolver, scene: int, first: int, lines: PackedStringArray) -> void:
	## TRACE_SUBSTEPS more substeps from substep first, following the
	## highest and the fastest particle of the state: per substep and
	## particle, the cell it started the substep in with that cell's type,
	## fill and top and bottom v faces as this substep left them (the field
	## of stage 12 the particle sampled), vy before the substep, the
	## blended vy of stage 13 before the rest rule (the stored vy where the
	## stage skipped the particle, in an AIR cell) and vy after, vx before
	## and after, and pos_y before and after; then the substep's counts of
	## overfilled cells and particles in AIR cells.
	var s := solver.state
	var tracked: Array[int] = [_highest(s), _fastest(s)]
	var names: Array[String] = ["highest", "fastest"]
	solver.tracked = tracked.duplicate()
	solver.tracked_vy = [0, 0]
	lines.append("trace of %d substeps from substep %d: the highest particle %d (row %d) and the fastest %d (|vy| %d):" % [
		TRACE_SUBSTEPS, first, tracked[0], _row(s, tracked[0]), tracked[1], absi(s.particle(tracked[1], W_VEL_Y))])
	for k in range(TRACE_SUBSTEPS):
		var before_y: Array[int] = []
		var before_vy: Array[int] = []
		var before_vx: Array[int] = []
		var cells: Array[int] = []
		for i in tracked:
			before_y.append(s.particle(i, W_POS_Y))
			before_vy.append(s.particle(i, W_VEL_Y))
			before_vx.append(s.particle(i, W_VEL_X))
			cells.append(s.cell_of_particle(i))
		_step(solver, first + k, scene)
		var fills := _fill_counts(s)
		for t in range(tracked.size()):
			var i := tracked[t]
			var c := cells[t]
			var cx := c % GRID
			var cy := c / GRID
			var blended := "blended %6d" % solver.tracked_vy[t] if s.type[c] == FLUID else "in the air  "
			lines.append("  substep %4d %-7s: from cell (%2d, %2d) %-5s fill %3d%% faces top %6d bottom %6d, vy %6d -> %s -> %6d, vx %6d -> %6d, y %s -> %s | cells over %d, in AIR %d" % [
				first + k + 1, names[t], cx, cy, _type_text(s.type[c]), (s.fill_all[c] * 100) / FRAC_ONE,
				s.v[s.v_index(cx, cy)], s.v[s.v_index(cx, cy + 1)],
				before_vy[t], blended, s.particle(i, W_VEL_Y), before_vx[t], s.particle(i, W_VEL_X),
				_pos_text(before_y[t]), _pos_text(s.particle(i, W_POS_Y)), fills[1], _in_air(s)])


func _spec(scene: int, rest_q: int, visc: int, stiffness: int, limit: int, window: int, print_every: int, gated: bool) -> Dictionary:
	## A job for _job.
	return {"scene": scene, "rest_q": rest_q, "visc": visc, "stiffness": stiffness,
		"limit": limit, "window": window, "print_every": print_every, "gated": gated}


func _job(job: Dictionary) -> Dictionary:
	## One run of a scene at a knob setting, one substep at a time to limit
	## or to rest (the verdict clear and every particle velocity 0),
	## buffering a figures line every print_every substeps (none for 0)
	## and at rest; returns the resting substep (-1 for none), the figures
	## at min(rest, window) and at the end, the lines and the time. A gated
	## job also confirms a rest (a tick skipped whole, then a tick with the
	## skip off holding the hash) or documents a non-rest (the surface and
	## bottom profiles at window and at the end, the centre column and the
	## trace). For the tracer (scene C) it counts the flips of
	## LiqBuoyancy.rests_in_medium from the substep the tracer reaches the
	## floor on.
	var scene: int = job["scene"]
	var rest_q: int = job["rest_q"]
	var visc: int = job["visc"]
	var stiffness: int = job["stiffness"]
	var limit: int = job["limit"]
	var window: int = job["window"]
	var print_every: int = job["print_every"]
	var gated: bool = job["gated"]
	var lines := PackedStringArray()
	var solver := _solver(rest_q, visc, stiffness)
	var s := solver.state
	var mercury := _fill_pool(s, scene == SCENE_SINK)
	_set_hydrostatic(s)
	if scene == SCENE_SPLASH:
		_add_drop(s)
	var t0 := Time.get_ticks_usec()
	var rest := -1
	var at_window := {}
	var at_end := {}
	var held := false
	var last := 0
	var landed := -1
	var flips := 0
	var supported := false
	for k in range(limit):
		_step(solver, k, scene)
		last = k + 1
		if _verdict(s) == 0 and _max_vel(s) == 0:
			rest = last
		if mercury >= 0:
			var now := LiqBuoyancy.rests_in_medium(s, mercury)
			if landed > 0 and now != supported:
				flips += 1
			supported = now
			if landed < 0 and _row(s, mercury) == BOTTOM_ROW:
				landed = last
		var printing := print_every > 0 and (last % print_every == 0 or rest > 0)
		if printing or last == window or last == limit or rest > 0:
			var f := _figures(solver, mercury)
			f["landed"] = landed
			f["flips"] = flips
			if printing:
				lines.append("substep %4d: %s, %d ms" % [last, _figure_text(f), _ms(Time.get_ticks_usec() - t0)])
			if last == window or (rest > 0 and rest <= window):
				at_window = f
			if gated and (last == window or rest > 0) and rest != window:
				lines.append(_surface_profile(s))
			at_end = f
		if rest > 0:
			break
	if gated:
		if rest > 0:
			var rest_hash := solver.state_hash()
			var skipped_before := solver.substeps_skipped()
			_run_tick(solver, rest, scene)
			var skipped := solver.substeps_skipped() - skipped_before
			solver.skip_enabled = false
			_run_tick(solver, rest + SUBSTEPS, scene)
			held = solver.state_hash() == rest_hash and _max_vel(s) == 0
			lines.append("rest at substep %d (hash %d): the next tick skipped %d of %d substeps; with the skip off the tick after holds the hash %s and every velocity 0 %s" % [
				rest, rest_hash, skipped, SUBSTEPS, "yes" if solver.state_hash() == rest_hash else "NO", "yes" if _max_vel(s) == 0 else "NO"])
			lines.append(_surface_profile(s))
			lines.append(_bottom_profile(s))
		else:
			lines.append(_surface_profile(s))
			lines.append(_bottom_profile(s))
			_column_profile(s, lines)
			_trace(solver, scene, limit, lines)
	return {"rest": rest, "at_window": at_window, "at_end": at_end,
		"held": held, "lines": lines, "ms": _ms(Time.get_ticks_usec() - t0), "last": last}


func _run_tick(solver: LiquidTwinSolver, first: int, scene: int) -> void:
	## SUBSTEPS substeps from substep first of the run, through _step.
	for k in range(SUBSTEPS):
		_step(solver, first + k, scene)


func _rest_figure(r: Dictionary, window: int, limit: int) -> String:
	## A gated scene's GATE figure: the resting substep and the held check,
	## or the figures at window and at limit.
	var rest: int = r["rest"]
	if rest > 0 and rest <= window:
		return "substep %d, the fixed point held over a skip-off tick: %s" % [rest, "yes" if r["held"] else "NO"]
	if rest > 0:
		return "rest at substep %d, after the window; at %d: %s" % [rest, window, _figure_text(r["at_window"])]
	return "no rest within %d substeps; at %d: %s; at %d: %s" % [
		limit, window, _figure_text(r["at_window"]), limit, _figure_text(r["at_end"])]


func _check() -> void:
	## The probe's solver at the constants in force and the table at x1
	## against LiquidTwinSolver over CHECK_SUBSTEPS substeps of scene A:
	## equal hashes, particle buffers, pressures, flags and counters, or
	## the knobs and the scaled table do not stand for the base.
	print("--- check: TwinProbeSolver with the probe's table at x1 against LiquidTwinSolver, %d substeps of A ---" % CHECK_SUBSTEPS)
	var base := LiquidTwinSolver.new()
	base.setup(GRID, GRID, L.props(), RUN_SEED)
	base.set_obstacles(L.state(GRID, GRID).obstacle)
	_fill_pool(base.state, false)
	_set_hydrostatic(base.state)
	_add_drop(base.state)
	var probe := _solver(LiquidConstants.REST_SPEED_Q, 1, LiquidConstants.DENSITY_STIFFNESS_Q)
	_fill_pool(probe.state, false)
	_set_hydrostatic(probe.state)
	_add_drop(probe.state)
	var t0 := Time.get_ticks_usec()
	for k in range(CHECK_SUBSTEPS):
		_step(base, k, SCENE_SPLASH)
	var t1 := Time.get_ticks_usec()
	for k in range(CHECK_SUBSTEPS):
		_step(probe, k, SCENE_SPLASH)
	var t2 := Time.get_ticks_usec()
	var same := (base.state_hash() == probe.state_hash()
		and base.state.particles == probe.state.particles and base.state.p == probe.state.p
		and base.state.changed == probe.state.changed and base.state.flag == probe.state.flag
		and base.substeps_run() == probe.substeps_run() and base.substeps_skipped() == probe.substeps_skipped())
	print("base hash %d in %d ms, probe hash %d in %d ms, run %d and %d, skipped %d and %d" % [
		base.state_hash(), _ms(t1 - t0), probe.state_hash(), _ms(t2 - t1),
		base.substeps_run(), probe.substeps_run(), base.substeps_skipped(), probe.substeps_skipped()])
	_gate("TwinProbeSolver with the x1 table matches LiquidTwinSolver over %d substeps of A" % CHECK_SUBSTEPS, same,
		"hashes %s" % ("equal" if same else "differ"))


func _sweep(only_scene: int, only_rest: int, sweep_limit: int) -> void:
	## The knob sweep on A and B (or the one scene given): every
	## combination of SWEEP_REST (or the one value given), SWEEP_VISC and
	## SWEEP_STIFFNESS to sweep_limit substeps, one line per combination
	## as it completes, then the matrix rows of resting substeps per scene
	## (a row per REST_SPEED_Q, a column per viscosity by stiffness).
	var scenes: Array[int] = [SCENE_SPLASH, SCENE_POUR]
	if only_scene >= 0:
		scenes = [only_scene]
	var rests: Array[int] = SWEEP_REST.duplicate()
	if only_rest != 0:
		rests = [only_rest]
	var header := "REST_SPEED_Q"
	for visc in SWEEP_VISC:
		for stiffness in SWEEP_STIFFNESS:
			header += " | x%d @ %d" % [visc, stiffness]
	for scene in scenes:
		var t0 := Time.get_ticks_usec()
		print("--- the knob sweep on %s: REST_SPEED_Q %s, the water's viscosity x%s, DENSITY_STIFFNESS_Q %s, each combination to %d substeps ---" % [
			SCENE_NAMES[scene], str(rests), str(SWEEP_VISC), str(SWEEP_STIFFNESS), sweep_limit])
		var matrix := PackedStringArray()
		matrix.append(header)
		for rest_q in rests:
			var row := "%12d" % rest_q
			for visc in SWEEP_VISC:
				for stiffness in SWEEP_STIFFNESS:
					var r := _job(_spec(scene, rest_q, visc, stiffness, sweep_limit, sweep_limit, 0, false))
					var rest: int = r["rest"]
					var cell := "none"
					if rest > 0:
						cell = str(rest)
						print("%s: REST_SPEED_Q %4d, the water's viscosity x%2d, DENSITY_STIFFNESS_Q %6d: rests at substep %d (%s), %d ms" % [
							SCENE_NAMES[scene], rest_q, visc, stiffness, rest, _short_text(r["at_end"]), r["ms"]])
					else:
						print("%s: REST_SPEED_Q %4d, the water's viscosity x%2d, DENSITY_STIFFNESS_Q %6d: none within %d (%s), %d ms" % [
							SCENE_NAMES[scene], rest_q, visc, stiffness, sweep_limit, _short_text(r["at_end"]), r["ms"]])
					row += " | %s" % cell.lpad(("x%d @ %d" % [visc, stiffness]).length())
			matrix.append(row)
		print("resting substep per combination, %s (none: no rest within %d):" % [SCENE_NAMES[scene], sweep_limit])
		for line in matrix:
			print("  " + line)
		print("the sweep on %s took %d ms of wall time" % [SCENE_NAMES[scene], _ms(Time.get_ticks_usec() - t0)])


func _ms(us: int) -> int:
	## Integer microseconds as whole milliseconds, for printing.
	return us / 1000


func _gate(label: String, ok: bool, figure: String) -> void:
	## One GATE line with its figure.
	print("GATE %s: %s (%s)" % [label, "PASS" if ok else "FAIL", figure])
