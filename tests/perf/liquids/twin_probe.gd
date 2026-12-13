extends SceneTree
## Headless twin probe (liquids design 2026-11-02, section 10 probes 1 and 2,
## sections 6.3, 6.4 and 6.6; plan Tasks 9 and 9b): three sections on a
## 16x16 pool of the fixture's water, eleven rows of eight particles per
## cell inside the wall ring, run on the twin through TwinProbeSolver
## (LiquidTwinSolver's substep with the three builder's constants as knobs;
## the first GATE proves it equal to the base at the constants in force by
## hash and array). (a) Probe 1 as the plan states it: one steam particle at
## the pool's bottom centre and one mercury particle at its top centre, each
## one of a cell's eight, PROBE_SUBSTEPS substeps from p = 0, printing per
## 10 substeps the two particles' rows and velocities (with the blended vy
## stage 13 forms before the rest rule), the max |p|, the residual of the
## solve after the gradient, the total fill_all drift and the max |face|;
## GATEs: the steam reaches row 4 and the mercury row 14 within the
## PROBE_SUBSTEPS substeps. Task 9 ran it over 100 substeps with the
## projection alone and both gates failed (REPORT.md: a one-in-eight
## tracer's cell takes a lift of 29 to 86 quanta per substep, zeroed by the
## rest rule); Task 9b added stage 13b, the Archimedes law on the particle
## (LiqBuoyancy, design 6.6 as amended, ruling R20), and reruns it over 240
## substeps, two seconds of simulated time (a terminal relative speed near
## a cell per tick needs about ten ticks for the ten rows). On a FAIL the
## section reruns once at JACOBI_ITERATIONS 80 (the brief's rerun) and once
## more with the rest rule off, which separates the lift the projection
## alone gives a mixed cell from what the rule absorbs; then, ungated, probe
## 1 as design 10 words it, one gas cell and one mercury cell (the eight
## particles of each centre cell), which puts the steam-to-mercury contrast
## itself through the solve (since ruling R19 a cell of pure steam no longer
## converts in place: stage 15 asks that the cell above hold no liquid
## either). (b) Probe 2: the pool alone from the hand-set
## hydrostatic p, counting substeps until the changed flag clears, at every
## REST_SPEED_Q candidate, then the same from p = 0 (the cold start of a
## freshly built pool, which the Jacobi climbs across substeps and whose
## residual the rest rule must absorb), with the resting pressure and the
## per-row gravity balance of the centre column at the constant in force;
## GATE: rests within 240 substeps at the constant from the hand-set p. The
## hand-set p is the fixed point the solve should hold: p = GRAVITY_SUBSTEP_Q
## * (rows of water at or above the cell), the surface row 3276 and the
## bottom row 36_036, so every kept v face loses exactly ((p_here - p_there)
## * 2^16) >> 16 = 3276, the quantum stage 6 added (water's inv_rho is
## 2^16), the u faces lose 0 and every Jacobi equation is met exactly (an
## interior cell's four neighbours average to its own p; the bottom row's
## three give (3p - 3276 + 3276) / 3; the surface row's AIR neighbour at p =
## 0 gives (3 * 3276 + 3276) / 4), so the first substep stores nothing and
## the flag is clear. (c) The density correction: the pool with one cell
## overfilled to 12 particles, from the hand-set p, at every
## DENSITY_STIFFNESS_Q candidate, counting substeps until the cell holds
## under 9; GATE: under 9 within 24 substeps at the constant in force. Every
## GATE prints its figure beside the verdict; the script quits 0 whatever
## they say (a FAIL is data for REPORT.md). Timings are wall-clock
## microseconds divided here for printing; the probe is outside any pass.
## Not a unit test: the runner discovers test_*.gd under tests/unit/ only.
## Usage: timeout 900 godot --path . --headless -d --script tests/perf/liquids/twin_probe.gd

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const POS_ONE := FixedMath.POS_ONE
const FRAC_ONE := FixedMath.FRAC_ONE
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const GRAVITY := LiquidConstants.GRAVITY_SUBSTEP_Q
const W_POS_X := LiquidConstants.W_POS_X
const W_POS_Y := LiquidConstants.W_POS_Y
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_AMOUNT := LiquidConstants.W_AMOUNT
## The grid and the pool: columns 1 to GRID - 2 inside the ring, rows
## TOP_ROW to BOTTOM_ROW, the tracers in CENTRE_COL.
const GRID := 16
const TOP_ROW := 4
const BOTTOM_ROW := 14
const CENTRE_COL := 8
## The 2x4 sub-lattice of a cell's eight particles, the sub-cell centres, and
## the 3x4 one of the overfilled cell's twelve.
const SUB_X: Array[int] = [POS_ONE / 4, 3 * POS_ONE / 4]
const SUB_Y: Array[int] = [POS_ONE / 8, 3 * POS_ONE / 8, 5 * POS_ONE / 8, 7 * POS_ONE / 8]
const SUB_X_12: Array[int] = [POS_ONE / 6, POS_ONE / 2, 5 * POS_ONE / 6]
const OVERFILL_X := 8
const OVERFILL_Y := 9
## What the two centre cells hold: water alone, one tracer particle each in
## the first slot (the plan's probe 1), or steam and mercury in all eight
## slots (design 10's one gas cell and one mercury cell).
const FILL_PLAIN := 0
const FILL_TRACERS := 1
const FILL_CELLS := 2
const RUN_SEED := 42
const CHECK_SUBSTEPS := 20
const PROBE_SUBSTEPS := 240
const PRINT_EVERY := 10
const JACOBI_RERUN := 80
const REST_LIMIT := 240
const REST_CANDIDATES: Array[int] = [164, 328, 655, 1311, 2621]
const STIFFNESS_CANDIDATES: Array[int] = [8192, 32_768, 131_072]
const SPREAD_LIMIT := 24
const SPREAD_UNDER := 9


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	var v: Dictionary = Engine.get_version_info()
	print("=== twin probe: probes 1 and 2 on the twin (liquids design 10; plan Tasks 9 and 9b) ===")
	print("Godot %s | debug build %s | arch %s | cpu %s" % [v["string"], OS.is_debug_build(), Engine.get_architecture_name(), OS.get_processor_name()])
	print("pool %dx%d, water rows %d to %d in columns 1 to %d, 8 particles of %d per cell; constants in force: JACOBI_ITERATIONS %d, REST_SPEED_Q %d, DENSITY_STIFFNESS_Q %d, P_SETTLE_Q %d" % [
		GRID, GRID, TOP_ROW, BOTTOM_ROW, GRID - 2, SPAWN, LiquidConstants.JACOBI_ITERATIONS,
		LiquidConstants.REST_SPEED_Q, LiquidConstants.DENSITY_STIFFNESS_Q, LiquidConstants.P_SETTLE_Q])
	_check()
	var passed := _probe_a(LiquidConstants.JACOBI_ITERATIONS, LiquidConstants.REST_SPEED_Q, FILL_TRACERS, true)
	if not passed:
		_probe_a(JACOBI_RERUN, LiquidConstants.REST_SPEED_Q, FILL_TRACERS, true)
		_probe_a(LiquidConstants.JACOBI_ITERATIONS, 0, FILL_TRACERS, false)
	_probe_a(LiquidConstants.JACOBI_ITERATIONS, LiquidConstants.REST_SPEED_Q, FILL_CELLS, false)
	_probe_b()
	_probe_c()
	print("chosen values: JACOBI_ITERATIONS %d, REST_SPEED_Q %d, DENSITY_STIFFNESS_Q %d" % [
		LiquidConstants.JACOBI_ITERATIONS, LiquidConstants.REST_SPEED_Q, LiquidConstants.DENSITY_STIFFNESS_Q])
	quit(0)


func _setup(solver: LiquidTwinSolver) -> void:
	## A GRID by GRID twin over the fixture's substances with the wall ring
	## (the obstacle mask of LiquidTestHelpers.state) as its mask.
	solver.setup(GRID, GRID, L.props(), RUN_SEED)
	solver.set_obstacles(L.state(GRID, GRID).obstacle)


func _fill_pool(s: LiquidState, fill: int, overfill: bool) -> Dictionary:
	## The pool: eight water particles of SPAWN_AMOUNT_Q per cell over
	## columns 1 to GRID - 2 and rows TOP_ROW to BOTTOM_ROW at the sub-cell
	## centres of the 2x4 sub-lattice (SUB_X by SUB_Y), velocity 0, carries
	## 0, at CellWorld.ambient_energy_of for water, cell by cell in
	## row-major order and within a cell sub-row by sub-row, so every cell's
	## fill_all is exactly FRAC_ONE and TYPE_FLUID. With FILL_TRACERS, the
	## first slot (the upper-left sub-centre) of the bottom centre cell
	## (CENTRE_COL, BOTTOM_ROW) holds a steam particle (KIND_GAS) and that
	## of the top centre cell (CENTRE_COL, TOP_ROW) a mercury particle, each
	## of SPAWN_AMOUNT_Q at its own ambient energy, in place of the water;
	## with FILL_CELLS, all eight slots of those two cells do. With
	## overfill, the cell (OVERFILL_X, OVERFILL_Y) holds twelve on the 3x4
	## sub-lattice SUB_X_12 by SUB_Y instead of eight. Returns the indices
	## of the steam particles and of the mercury particles as "steam" and
	## "mercury" (empty with FILL_PLAIN).
	var props := L.props()
	var world := CellWorld.new(GRID, GRID)
	var e_water := world.ambient_energy_of(SPAWN, H.WATER, props)
	var e_steam := world.ambient_energy_of(SPAWN, H.STEAM, props)
	var e_mercury := world.ambient_energy_of(SPAWN, H.MERCURY, props)
	var steam: Array[int] = []
	var mercury: Array[int] = []
	for y in range(TOP_ROW, BOTTOM_ROW + 1):
		for x in range(1, GRID - 1):
			var xs: Array[int] = SUB_X_12 if overfill and x == OVERFILL_X and y == OVERFILL_Y else SUB_X
			var slot := 0
			for sy in SUB_Y:
				for sx in xs:
					var px := x * POS_ONE + sx
					var py := y * POS_ONE + sy
					var special := fill == FILL_CELLS or (fill == FILL_TRACERS and slot == 0)
					if special and x == CENTRE_COL and y == BOTTOM_ROW:
						steam.append(L.add(s, px, py, 0, 0, H.STEAM, GAS, SPAWN, e_steam))
					elif special and x == CENTRE_COL and y == TOP_ROW:
						mercury.append(L.add(s, px, py, 0, 0, H.MERCURY, LIQUID, SPAWN, e_mercury))
					else:
						L.add(s, px, py, 0, 0, H.WATER, LIQUID, SPAWN, e_water)
					slot += 1
	return {"steam": steam, "mercury": mercury}


func _set_hydrostatic(s: LiquidState) -> void:
	## p = GRAVITY_SUBSTEP_Q * (rows of water at or above the cell) on the
	## pool's cells, 0 elsewhere: the water column's exact fixed point (the
	## header says why).
	for y in range(TOP_ROW, BOTTOM_ROW + 1):
		for x in range(1, GRID - 1):
			s.p[y * GRID + x] = GRAVITY * (y - TOP_ROW + 1)


func _row(s: LiquidState, i: int) -> int:
	## The row of particle i.
	return s.particle(i, W_POS_Y) >> FixedMath.POS_SHIFT


func _min_row(s: LiquidState, group: Array[int]) -> int:
	## The highest row (the smallest index) any particle of the group is in.
	var m := GRID
	for i in group:
		m = mini(m, _row(s, i))
	return m


func _max_row(s: LiquidState, group: Array[int]) -> int:
	## The lowest row (the largest index) any particle of the group is in.
	var m := -1
	for i in group:
		m = maxi(m, _row(s, i))
	return m


func _rows(s: LiquidState, group: Array[int]) -> String:
	## The group's rows for printing: one row, or "min-max".
	var lo := _min_row(s, group)
	var hi := _max_row(s, group)
	return str(lo) if lo == hi else "%d-%d" % [lo, hi]


func _escaped(s: LiquidState, group: Array[int]) -> int:
	## The particles of the group stage 15 converted (amount 0).
	var n := 0
	for i in group:
		if s.particle(i, W_AMOUNT) == 0:
			n += 1
	return n


func _displaced(s: LiquidState, start: PackedInt32Array) -> Array[int]:
	## [the count of particles whose position differs from start's, the
	## largest |dy| among them].
	var n := 0
	var far := 0
	for i in range(s.live):
		var base := i * LiquidConstants.PARTICLE_WORDS
		var dx := s.particles[base + W_POS_X] - start[base + W_POS_X]
		var dy := s.particles[base + W_POS_Y] - start[base + W_POS_Y]
		if dx != 0 or dy != 0:
			n += 1
			far = maxi(far, absi(dy))
	return [n, far]


func _fill_counts(s: LiquidState) -> Array[int]:
	## [the TYPE_FLUID cells with fill_all above FRAC_ONE, those below it].
	var over := 0
	var under := 0
	for c in range(s.cell_count):
		if s.type[c] != LiquidConstants.TYPE_FLUID:
			continue
		if s.fill_all[c] > FRAC_ONE:
			over += 1
		elif s.fill_all[c] < FRAC_ONE:
			under += 1
	return [over, under]


func _count_in_cell(s: LiquidState, cell: int) -> int:
	## The live particles whose cell is cell.
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) != 0 and s.cell_of_particle(i) == cell:
			n += 1
	return n


func _verdict(s: LiquidState) -> int:
	## The changed flag of the last substep run, read after the driver's
	## flip: 1 when it stored a particle word or a pressure, 0 at rest.
	return s.changed[1 - s.flag]


func _ms(us: int) -> int:
	## Integer microseconds as whole milliseconds, for printing.
	return us / 1000


func _gate(label: String, ok: bool, figure: String) -> void:
	## One GATE line with its figure.
	print("GATE %s: %s (%s)" % [label, "PASS" if ok else "FAIL", figure])


func _check() -> void:
	## The probe's solver against LiquidTwinSolver over CHECK_SUBSTEPS
	## substeps of (a)'s scene: equal hashes, particle buffers, pressures,
	## flags and counters, or the knobs do not stand for the constants.
	print("--- check: TwinProbeSolver against LiquidTwinSolver, %d substeps of (a)'s scene ---" % CHECK_SUBSTEPS)
	var base := LiquidTwinSolver.new()
	_setup(base)
	_fill_pool(base.state, FILL_TRACERS, false)
	var probe := TwinProbeSolver.new()
	_setup(probe)
	_fill_pool(probe.state, FILL_TRACERS, false)
	var t0 := Time.get_ticks_usec()
	base.run_substeps(0, CHECK_SUBSTEPS)
	var t1 := Time.get_ticks_usec()
	probe.run_substeps(0, CHECK_SUBSTEPS)
	var t2 := Time.get_ticks_usec()
	var same := (base.state_hash() == probe.state_hash()
		and base.state.particles == probe.state.particles and base.state.p == probe.state.p
		and base.state.changed == probe.state.changed and base.state.flag == probe.state.flag
		and base.substeps_run() == probe.substeps_run() and base.substeps_skipped() == probe.substeps_skipped())
	print("base hash %d in %d ms, probe hash %d in %d ms, run %d and %d, skipped %d and %d" % [
		base.state_hash(), _ms(t1 - t0), probe.state_hash(), _ms(t2 - t1),
		base.substeps_run(), probe.substeps_run(), base.substeps_skipped(), probe.substeps_skipped()])
	_gate("TwinProbeSolver matches LiquidTwinSolver over %d substeps" % CHECK_SUBSTEPS, same,
		"hashes %s" % ("equal" if same else "differ"))


func _probe_a(jacobi: int, rest_q: int, fill: int, gated: bool) -> bool:
	## Section (a): the pool with steam and mercury in the two centre cells
	## (fill: one particle each, or the whole cells) from p = 0,
	## PROBE_SUBSTEPS substeps at the given Jacobi count and rest speed, one
	## line per PRINT_EVERY substeps, the RESULT line and, when gated, the
	## two GATE lines; returns whether both gates passed (false when not
	## gated).
	var what := "one steam particle at (%d, %d) and one mercury particle at (%d, %d), the plan's probe 1" % [
		CENTRE_COL, BOTTOM_ROW, CENTRE_COL, TOP_ROW]
	if fill == FILL_CELLS:
		what = "a steam cell at (%d, %d) and a mercury cell at (%d, %d), design 10's probe 1" % [
			CENTRE_COL, BOTTOM_ROW, CENTRE_COL, TOP_ROW]
	var tag := "JACOBI_ITERATIONS %d, REST_SPEED_Q %d" % [jacobi, rest_q]
	if rest_q == 0:
		tag = "JACOBI_ITERATIONS %d, the rest rule off" % jacobi
	print("--- (a) %s: %d substeps from p = 0, %s ---" % [what, PROBE_SUBSTEPS, tag])
	var solver := TwinProbeSolver.new()
	_setup(solver)
	solver.jacobi_iterations = jacobi
	solver.rest_speed_q = rest_q
	var s := solver.state
	var groups := _fill_pool(s, fill, false)
	var steam: Array[int] = groups["steam"]
	var mercury: Array[int] = groups["mercury"]
	solver.tracked = [steam[0], mercury[0]]
	solver.tracked_vy = [0, 0]
	var fill0 := SPAWN * s.live
	var steam_start := _min_row(s, steam)
	var mercury_start := _max_row(s, mercury)
	var steam_min := steam_start
	var steam_min_at := 0
	var mercury_max := mercury_start
	var mercury_max_at := 0
	var p_max := 0
	var residual_max := 0
	var asleep_at := -1
	print("start: live %d, fill_all total %d, steam rows %s, mercury rows %s" % [s.live, fill0, _rows(s, steam), _rows(s, mercury)])
	var t0 := Time.get_ticks_usec()
	var drift := 0
	for k in range(PROBE_SUBSTEPS):
		solver.run_substeps(k, 1)
		if asleep_at < 0 and _verdict(s) == 0:
			asleep_at = k + 1
		var row_s := _min_row(s, steam)
		var row_m := _max_row(s, mercury)
		if row_s < steam_min:
			steam_min = row_s
			steam_min_at = k + 1
		if row_m > mercury_max:
			mercury_max = row_m
			mercury_max_at = k + 1
		p_max = maxi(p_max, solver.max_abs_p)
		residual_max = maxi(residual_max, solver.residual_div)
		drift = L.sum_of(s.fill_all) - fill0
		if (k + 1) % PRINT_EVERY == 0:
			print("substep %3d: steam rows %5s (first: vy %6d, blended %6d, escaped %d), mercury rows %5s (first: vy %6d, blended %6d), max |p| %6d, residual %5d, fill_all drift %d, max |face| %6d, verdict %d, %d ms" % [
				k + 1, _rows(s, steam), s.particle(steam[0], W_VEL_Y), solver.tracked_vy[0], _escaped(s, steam),
				_rows(s, mercury), s.particle(mercury[0], W_VEL_Y), solver.tracked_vy[1],
				solver.max_abs_p, solver.residual_div, drift, solver.max_abs_face, _verdict(s), _ms(Time.get_ticks_usec() - t0)])
	var steam_ok := steam_min <= TOP_ROW
	var mercury_ok := mercury_max >= BOTTOM_ROW
	print("RESULT (a) %s at %s: steam row %d -> min %d (substep %d), %d of %d escaped, mercury row %d -> max %d (substep %d), max |p| over the run %d, max residual %d, fill_all drift %d, substeps run %d, skipped %d%s, %d ms" % [
		"plan" if fill == FILL_TRACERS else "design 10", tag, steam_start, steam_min, steam_min_at, _escaped(s, steam), steam.size(),
		mercury_start, mercury_max, mercury_max_at, p_max, residual_max, drift,
		solver.substeps_run(), solver.substeps_skipped(),
		"" if asleep_at < 0 else " (asleep from substep %d)" % asleep_at, _ms(Time.get_ticks_usec() - t0)])
	if not gated:
		print("ungated: steam reached row %d %s, mercury reached row %d %s" % [
			TOP_ROW, "yes" if steam_ok else "no", BOTTOM_ROW, "yes" if mercury_ok else "no"])
		return false
	_gate("steam reaches row %d within %d substeps at JACOBI_ITERATIONS %d" % [TOP_ROW, PROBE_SUBSTEPS, jacobi], steam_ok,
		"min row %d at substep %d" % [steam_min, steam_min_at])
	_gate("mercury reaches row %d within %d substeps at JACOBI_ITERATIONS %d" % [BOTTOM_ROW, PROBE_SUBSTEPS, jacobi], mercury_ok,
		"max row %d at substep %d" % [mercury_max, mercury_max_at])
	return steam_ok and mercury_ok


func _rest_run(rest_q: int, hydrostatic: bool) -> Dictionary:
	## One (b) run: the pool alone at rest_q, from the hand-set p or from
	## p = 0, one substep at a time until the changed flag clears or
	## REST_LIMIT; returns the resting substep (-1 for none), the readings
	## of the last substep, the displacement, the fill counts and the state.
	var solver := TwinProbeSolver.new()
	_setup(solver)
	solver.rest_speed_q = rest_q
	var s := solver.state
	_fill_pool(s, FILL_PLAIN, false)
	if hydrostatic:
		_set_hydrostatic(s)
	var start := s.particles.duplicate()
	var rest := -1
	var t0 := Time.get_ticks_usec()
	for k in range(REST_LIMIT):
		solver.run_substeps(k, 1)
		if _verdict(s) == 0:
			rest = k + 1
			break
	var moved := _displaced(s, start)
	var fills := _fill_counts(s)
	return {"rest": rest, "max_face": solver.max_abs_face, "max_p": solver.max_abs_p, "residual": solver.residual_div,
		"displaced": moved[0], "far": moved[1], "over": fills[0], "under": fills[1],
		"ms": _ms(Time.get_ticks_usec() - t0), "state": s}


func _rest_line(rest_q: int, from: String, r: Dictionary) -> void:
	## One (b) candidate's line.
	var rest: int = r["rest"]
	print("REST_SPEED_Q %4d from %s: %s, max |face| %d, max |p| %d, residual %d, displaced %d particles (farthest %d quanta), cells over/under full %d/%d, %d ms" % [
		rest_q, from, "rests at substep %d" % rest if rest > 0 else "no rest within %d substeps" % REST_LIMIT,
		r["max_face"], r["max_p"], r["residual"], r["displaced"], r["far"], r["over"], r["under"], r["ms"]])


func _probe_b() -> void:
	## Section (b): the rest count at every REST_SPEED_Q candidate from the
	## hand-set p and from p = 0, the resting profile of the centre column
	## at the constant in force from the cold start, the RESULT line and
	## the GATE at the constant from the hand-set p.
	print("--- (b) probe 2: the pool alone, substeps until the changed flag clears, REST_LIMIT %d ---" % REST_LIMIT)
	var hand: Array[int] = []
	var cold: Array[int] = []
	var hand_faces: Array[int] = []
	var cold_faces: Array[int] = []
	var gate_rest := -1
	var profile: LiquidState = null
	for rest_q in REST_CANDIDATES:
		var r := _rest_run(rest_q, true)
		var rest: int = r["rest"]
		hand.append(rest)
		hand_faces.append(r["max_face"])
		if rest_q == LiquidConstants.REST_SPEED_Q:
			gate_rest = rest
		_rest_line(rest_q, "the hand-set p", r)
	for rest_q in REST_CANDIDATES:
		var r := _rest_run(rest_q, false)
		var rest: int = r["rest"]
		cold.append(rest)
		cold_faces.append(r["max_face"])
		if rest_q == LiquidConstants.REST_SPEED_Q:
			profile = r["state"]
		_rest_line(rest_q, "p = 0", r)
	print("resting profile from p = 0 at REST_SPEED_Q %d, column %d (p against the hand-set value; v above the cell is the gravity balance, 0 exact):" % [
		LiquidConstants.REST_SPEED_Q, CENTRE_COL])
	for y in range(TOP_ROW, BOTTOM_ROW + 1):
		var c := y * GRID + CENTRE_COL
		print("  row %2d: p %6d (hand-set %6d, over by %d), v above %d, fill_all %d" % [
			y, profile.p[c], GRAVITY * (y - TOP_ROW + 1), profile.p[c] - GRAVITY * (y - TOP_ROW + 1),
			profile.v[profile.v_index(CENTRE_COL, y)], profile.fill_all[c]])
	print("RESULT (b): from the hand-set p the flag clears at substep %s for REST_SPEED_Q %s (max |face| at rest %s); from p = 0 at %s (max |face| %s); -1 is no rest within %d" % [
		str(hand), str(REST_CANDIDATES), str(hand_faces), str(cold), str(cold_faces), REST_LIMIT])
	_gate("pool rests within %d substeps at REST_SPEED_Q %d from the hand-set p" % [REST_LIMIT, LiquidConstants.REST_SPEED_Q],
		gate_rest > 0 and gate_rest <= REST_LIMIT, "%d substeps" % gate_rest)


func _probe_c() -> void:
	## Section (c): the pool with the cell (OVERFILL_X, OVERFILL_Y) at
	## twelve particles, from the hand-set p, at every DENSITY_STIFFNESS_Q
	## candidate, the count in the cell every two substeps, the substep at
	## which it first reads under SPREAD_UNDER, the RESULT line and the
	## GATE at the constant in force.
	print("--- (c) the density correction: cell (%d, %d) at 12 particles (fill_all 3 * FRAC_ONE / 2), from the hand-set p, %d substeps ---" % [
		OVERFILL_X, OVERFILL_Y, SPREAD_LIMIT])
	var cell := OVERFILL_Y * GRID + OVERFILL_X
	var under: Array[int] = []
	var finals: Array[int] = []
	var gate_under := -1
	for stiffness in STIFFNESS_CANDIDATES:
		var solver := TwinProbeSolver.new()
		_setup(solver)
		solver.density_stiffness_q = stiffness
		var s := solver.state
		_fill_pool(s, FILL_PLAIN, true)
		_set_hydrostatic(s)
		var under_at := -1
		var least := _count_in_cell(s, cell)
		var t0 := Time.get_ticks_usec()
		print("DENSITY_STIFFNESS_Q %d: start %d particles in the cell" % [stiffness, least])
		for k in range(SPREAD_LIMIT):
			solver.run_substeps(k, 1)
			var n := _count_in_cell(s, cell)
			least = mini(least, n)
			if under_at < 0 and n < SPREAD_UNDER:
				under_at = k + 1
			if (k + 1) % 2 == 0:
				print("  substep %2d: %2d particles, fill_all %d, max |p| %d, residual %d, max |face| %d, verdict %d" % [
					k + 1, n, s.fill_all[cell], solver.max_abs_p, solver.residual_div, solver.max_abs_face, _verdict(s)])
		var final := _count_in_cell(s, cell)
		under.append(under_at)
		finals.append(final)
		if stiffness == LiquidConstants.DENSITY_STIFFNESS_Q:
			gate_under = under_at
		print("DENSITY_STIFFNESS_Q %d: %s, least %d, %d at substep %d, %d ms" % [
			stiffness, "under %d at substep %d" % [SPREAD_UNDER, under_at] if under_at > 0 else "not under %d within %d substeps" % [SPREAD_UNDER, SPREAD_LIMIT],
			least, final, SPREAD_LIMIT, _ms(Time.get_ticks_usec() - t0)])
	print("RESULT (c): the overfilled cell first holds under %d at substep %s for DENSITY_STIFFNESS_Q %s (-1 is not within %d), holding %s at substep %d" % [
		SPREAD_UNDER, str(under), str(STIFFNESS_CANDIDATES), SPREAD_LIMIT, str(finals), SPREAD_LIMIT])
	_gate("overfilled cell under %d particles within %d substeps at DENSITY_STIFFNESS_Q %d" % [SPREAD_UNDER, SPREAD_LIMIT, LiquidConstants.DENSITY_STIFFNESS_Q],
		gate_under > 0 and gate_under <= SPREAD_LIMIT, "substep %d" % gate_under)
