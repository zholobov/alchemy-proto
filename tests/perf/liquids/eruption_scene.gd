class_name EruptionScene
extends RefCounted
## The eruption's scene (liquids design 2026-11-02, 6.1 stages 3, 3b, 3c,
## 8 and 9, and 6.6; rulings R22 to R24, R133 and R136; plan Task 22a's
## fix round 1), shared by its probe, tests/perf/liquids/eruption_probe.gd,
## whose header says what the scene shows and why, and by the settling
## probe's set `eruption` (settling design 2026-11-23, 10.2 and the gate
## H7; the settling plan's Task 12). Not a test. A bare twin, no world and
## no bridge; every figure an integer.
##
## The scene. A vessel of 5 by 6 cells, walls in columns 0 and 4 and in
## row 5, the floor, the top open. Six cells of one liquid, rows 3 and 4
## of the three open columns, laid full (eight particles of an eighth a
## cell, the lower row first) and run for REST_TICKS ticks, which the twin
## sleeps through after three substeps. In the floor row's middle cell,
## (2, 4), all but KEPT of its particles are then taken out (amount 0, as
## a consumed particle: R10) and one gas particle of air_eighths eighths
## of air is put in at the cell's centre; then one substep, by the twin's
## own run_substeps with the skip off. row returns that scene's solver and
## the integers the probe prints of it.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")

const POS := FixedMath.POS_ONE
const EIGHTH := FixedMath.FRAC_ONE / 8
const CAP := LiquidConstants.VEL_CAP_Q
## The vessel and the cell whose content is replaced, (2, 4).
const WIDTH := 5
const HEIGHT := 6
const CELL := 4 * WIDTH + 2
## The ticks the laid pool is given to rest, and the particles of the
## cell that are kept.
const REST_TICKS := 40
const KEPT := 2


static func row(liquid: int, air_eighths: int) -> Dictionary:
	## One row of the probe: the rested pool of `liquid` (an id of the cell
	## fixture's table, LiquidTestHelpers.props), the cell's particles
	## taken out but for KEPT, a gas particle of air_eighths * EIGHTH of air
	## put in at the cell's centre, one substep with the skip off. Returns
	## "solver" (the twin after that substep) and the integers: "slept"
	## (the substeps of rest the twin skipped), "rest_substeps", "kept_q"
	## (the liquid left in the cell), "air_q", "type" and "fill" (the
	## cell's type and fill_all as that substep's stage 3 wrote them),
	## "dominant", "rho", "inv_rho" (the cell's, as stages 3 to 3c left
	## them), "fastest" (the largest speed of a live particle on an axis
	## after the substep), "capped" (the live particles at VEL_CAP_Q on an
	## axis) and "alive" (the live particles). And its books (the settling
	## probe's H1, ruling R200; LiquidTestHelpers.books_off): each
	## substance's live amount plus what escaped less what was poured,
	## against the laid pool at the end of each tick of rest, and against
	## the state as edited (the particles taken out and the air put in are
	## the scene's inputs) after the substep: "books" (the checks that
	## failed), "books_ticks" (the checks made, REST_TICKS + 1) and
	## "books_checked" (true). The sums are read, never cleared, so the
	## probe's integers are those of a run without the books.
	var ledger := {"ticks": 0, "off": 0}
	var solver := _rested(liquid, ledger)
	var s := solver.state
	var slept := solver.substeps_skipped()
	var kept := 0
	for i in range(s.live):
		if s.cell_of_particle(i) == CELL:
			kept += 1
			if kept > KEPT:
				s.particles[i * LiquidConstants.PARTICLE_WORDS + LiquidConstants.W_AMOUNT] = 0
	var air := air_eighths * EIGHTH
	L.add(s, 2 * POS + POS / 2, 4 * POS + POS / 2, 0, 0, H.AIR, LiquidConstants.KIND_GAS, air, 100)
	var start := L.amounts_by_substance(s)
	var carried := L.outflow_by_substance(s)
	for k in range(carried.size()):
		carried[k] = -carried[k]
	solver.skip_enabled = false
	solver.run_substeps(0, 1)
	ledger["ticks"] += 1
	if L.books_off(s, carried, start) >= 0:
		ledger["off"] += 1
	var fastest := 0
	var capped := 0
	var alive := 0
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) == 0:
			continue
		alive += 1
		var vx := absi(s.particle(i, LiquidConstants.W_VEL_X))
		var vy := absi(s.particle(i, LiquidConstants.W_VEL_Y))
		fastest = maxi(fastest, maxi(vx, vy))
		if vx == CAP or vy == CAP:
			capped += 1
	return {"solver": solver, "slept": slept, "rest_substeps": REST_TICKS * LiquidConstants.SUBSTEPS_PER_TICK, "kept_q": KEPT * EIGHTH,
		"air_q": air, "type": s.type[CELL], "fill": s.fill_all[CELL], "dominant": s.dominant[CELL], "rho": s.rho[CELL],
		"inv_rho": s.inv_rho[CELL], "fastest": fastest, "capped": capped, "alive": alive, "books": ledger["off"], "books_ticks": ledger["ticks"],
		"books_checked": true}


static func _rested(liquid: int, ledger: Dictionary) -> LiquidTwinSolver:
	## The vessel with rows 3 and 4 of its three open columns laid full of
	## the liquid at rest, eight particles of an eighth a cell on the
	## cell's grid of four columns and two rows, the lower row first, run
	## for REST_TICKS ticks; at each tick's end the books against the laid
	## pool, counted in ledger's "ticks" and, failed, "off" (row).
	var solver := LiquidTwinSolver.new()
	solver.setup(WIDTH, HEIGHT, L.props(), 42)
	var mask := PackedInt32Array()
	mask.resize(WIDTH * HEIGHT)
	for c in range(WIDTH * HEIGHT):
		mask[c] = 1 if (c % WIDTH == 0 or c % WIDTH == WIDTH - 1 or c / WIDTH == HEIGHT - 1) else 0
	solver.set_obstacles(mask)
	var rows: Array[int] = [4, 3]
	for y in rows:
		for x in range(1, WIDTH - 1):
			for k in range(8):
				L.add(solver.state, x * POS + POS * (2 * (k % 4) + 1) / 8, y * POS + POS * (3 - 2 * (k / 4)) / 4, 0, 0, liquid,
					LiquidConstants.KIND_LIQUID, EIGHTH, 1000)
	var start := L.amounts_by_substance(solver.state)
	var none := PackedInt64Array()
	none.resize(solver.state.sub_cap)
	for _n in range(REST_TICKS):
		solver.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
		ledger["ticks"] += 1
		if L.books_off(solver.state, none, start) >= 0:
			ledger["off"] += 1
	return solver
