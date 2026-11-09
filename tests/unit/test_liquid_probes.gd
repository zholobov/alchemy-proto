class_name TestLiquidProbes
extends RefCounted
## Replay-pinned scenario tests of the twin that the probes of design 10 fix
## (liquids design 2026-11-02, 6.3, 6.4, 6.6 as amended 2026-11-08, 9
## scenarios 2 to 4 and 10 probes 1 and 2; plan Tasks 9 and 9b;
## tests/perf/liquids/twin_probe.gd and its REPORT.md): a small pool on
## LiquidTwinSolver at the constants in force, each test asserting an
## integer fact of its scenario and the state hash "pinned by replay" at the
## commit its comment names (exact T4), the small full-pipeline scene of
## design 9. The pool: an 8x12 state with the wall ring, water in columns 1
## to 6 and rows 4 to 10 (the surface row 4, the bottom row 10, seven
## rows), eight particles of SPAWN_AMOUNT_Q per cell at the sub-cell
## centres of a 2x4 sub-lattice, velocity 0, carries 0, at the ambient
## energy of water, 336 particles, every cell's fill_all exactly FRAC_ONE;
## the two tracer scenarios put one steam or one mercury particle in the
## first slot of a centre cell (CENTRE_COL = 3) in place of the water, as
## the probe's section (a) does on its 16x16 pool.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const POS_ONE := FixedMath.POS_ONE
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const W_POS_Y := LiquidConstants.W_POS_Y
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_KIND := LiquidConstants.W_KIND
const GRAVITY := LiquidConstants.GRAVITY_SUBSTEP_Q
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const WIDTH := 8
const HEIGHT := 12
const TOP_ROW := 4
const BOTTOM_ROW := 10
const CENTRE_COL := 3
const PARTICLES := 336
## The 2x4 sub-lattice of a cell's eight particles, the sub-cell centres.
const SUB_X: Array[int] = [POS_ONE / 4, 3 * POS_ONE / 4]
const SUB_Y: Array[int] = [POS_ONE / 8, 3 * POS_ONE / 8, 5 * POS_ONE / 8, 7 * POS_ONE / 8]
## A bound on the cold start's rest, generous against the pinned substep.
const REST_LIMIT := 240
## Pinned by replay at 79dea16: the substep at which the cold-start pool's
## changed flag clears, and the state hash of the resting pool.
const REST_SUBSTEP := 18
const REST_HASH := -4445775811156771489
## The tracer scenarios run this many substeps, five ticks, each under a
## second; pinned by replay at d504759 (the commit that adds stage 13b):
## the substep at which the tracer
## first leaves its starting row, its row at TRACER_SUBSTEP and the state
## hash then.
const TRACER_SUBSTEP := 60
const BUBBLE_FIRST_MOVE := 8
const BUBBLE_ROW := 6
const BUBBLE_HASH := -8150684904176074748
const MERCURY_FIRST_MOVE := 23
const MERCURY_ROW := 7
const MERCURY_HASH := -3605187334361137555


static func run_tests() -> Array:
	return [
		_test_twin_pool_rests(),
		_test_twin_bubble_rises(),
		_test_twin_mercury_sinks(),
	]


static func _fresh() -> LiquidTwinSolver:
	## A fresh twin (run seed 1) over the fixture's substances with the ring
	## as its mask.
	var solver := LiquidTwinSolver.new()
	solver.setup(WIDTH, HEIGHT, L.props(), 1)
	solver.set_obstacles(L.state(WIDTH, HEIGHT).obstacle)
	return solver


static func _fill(solver: LiquidTwinSolver, tracer_sub: int, tracer_kind: int, tracer_row: int) -> int:
	## The pool of the header: cell by cell in row-major order, within a
	## cell sub-row by sub-row; with tracer_sub above 0, the first slot (the
	## upper-left sub-centre) of cell (CENTRE_COL, tracer_row) holds a
	## particle of that substance and kind at its own ambient energy in
	## place of the water. Returns the tracer's index, -1 for none.
	var props := L.props()
	var world := CellWorld.new(WIDTH, HEIGHT)
	var e_water := world.ambient_energy_of(SPAWN, H.WATER, props)
	var tracer := -1
	for y in range(TOP_ROW, BOTTOM_ROW + 1):
		for x in range(1, WIDTH - 1):
			var slot := 0
			for sy in SUB_Y:
				for sx in SUB_X:
					if tracer_sub > 0 and slot == 0 and x == CENTRE_COL and y == tracer_row:
						tracer = L.add(solver.state, x * POS_ONE + sx, y * POS_ONE + sy, 0, 0, tracer_sub, tracer_kind, SPAWN,
							world.ambient_energy_of(SPAWN, tracer_sub, props))
					else:
						L.add(solver.state, x * POS_ONE + sx, y * POS_ONE + sy, 0, 0, H.WATER, LIQUID, SPAWN, e_water)
					slot += 1
	return tracer


static func _pool() -> LiquidTwinSolver:
	## The pool alone.
	var solver := _fresh()
	_fill(solver, 0, 0, 0)
	return solver


static func _row(s: LiquidState, i: int) -> int:
	## The row of particle i.
	return s.particle(i, W_POS_Y) >> FixedMath.POS_SHIFT


static func _tracer_run(tracer_sub: int, tracer_kind: int, tracer_row: int) -> Dictionary:
	## The pool with the tracer, run one substep at a time to
	## TRACER_SUBSTEP: the tracer's starting row, the first substep at which
	## it is in another row (-1 for never), its row, amount and kind at the
	## end, the fill_all total and the escaped amount total then, the
	## counters and the hash.
	var solver := _fresh()
	var tracer := _fill(solver, tracer_sub, tracer_kind, tracer_row)
	var s := solver.state
	var start := _row(s, tracer)
	var first_move := -1
	for k in range(TRACER_SUBSTEP):
		solver.run_substeps(k, 1)
		if first_move < 0 and _row(s, tracer) != start:
			first_move = k + 1
	return {"start": start, "first_move": first_move, "row": _row(s, tracer),
		"amount": s.particle(tracer, W_AMOUNT), "kind": s.particle(tracer, W_KIND),
		"fill": L.sum_of(s.fill_all), "escaped": L.sum_of(s.escaped_amount),
		"run": solver.substeps_run(), "skipped": solver.substeps_skipped(), "hash": solver.state_hash()}


static func _set_hydrostatic(s: LiquidState) -> void:
	## p = GRAVITY_SUBSTEP_Q * (rows of water at or above the cell) on the
	## pool's cells, 3276 in the surface row to 22_932 in the bottom row.
	for y in range(TOP_ROW, BOTTOM_ROW + 1):
		for x in range(1, WIDTH - 1):
			s.p[y * WIDTH + x] = GRAVITY * (y - TOP_ROW + 1)


static func _test_twin_pool_rests() -> Dictionary:
	## Design 6.4's reachable rest and design 9's scenario 3 on the twin
	## (probe 2 of design 10; REPORT.md (b)). (a) From the hand-set
	## hydrostatic p, p = 3276 * (rows of water at or above the cell), 3276
	## in row 4 to 7 * 3276 = 22_932 in row 10: water's inv_rho is 2^16, so
	## every kept v face loses ((p_here - p_there) * 65_536) >> 16 = 3276,
	## the quantum stage 6 added, the u faces lose 0 (p is uniform along a
	## row) and every Jacobi equation holds exactly (an interior cell's four
	## neighbours average to its own p; the bottom row's three give (3p -
	## 3276 + 3276) / 3 = p; the surface row's AIR neighbour at p = 0 gives
	## (3 * 3276 + 3276) / 4 = 3276), so the first substep stores no
	## particle word and no pressure: its verdict is clear, the hash after
	## it equals the hash before it (a substep that stores nothing leaves
	## the hashed arrays as they were), and run_substeps(1, 11) is skipped
	## whole (1 run, 11 skipped). (b) From p = 0, the cold start of a
	## freshly built pool: the Jacobi climbs across substeps while the pool
	## settles onto the floor and the rest rule absorbs the residual, and
	## the flag clears at substep REST_SUBSTEP = 18 with the hash REST_HASH
	## (pinned by replay at 79dea16; the probe's 16x16 pool rests at 31);
	## a twin with the skip off run REST_SUBSTEP + 12 substeps holds the
	## same hash, since the resting state is a fixed point of the substep
	## (exact P5), and the skip-on twin skips the next 12 (REST_SUBSTEP run,
	## 12 skipped). Break: write p_new whatever the difference in the
	## Jacobi ((a) still holds, but the cold start's climb never freezes
	## and (b) finds no rest), set the flag for a scratch store ((a)'s
	## verdict reads 1), skip without the verdict, or change any stage's
	## law (the pinned hash moves).
	var hand := _pool()
	_set_hydrostatic(hand.state)
	var hash_before := hand.state_hash()
	hand.run_substeps(0, 1)
	var hand_verdict := hand.state.changed[1 - hand.state.flag]
	var hash_after := hand.state_hash()
	hand.run_substeps(1, SUBSTEPS - 1)
	var hand_counts: Array[int] = [hand.substeps_run(), hand.substeps_skipped()]
	var cold := _pool()
	var rest := -1
	for k in range(REST_LIMIT):
		cold.run_substeps(k, 1)
		if cold.state.changed[1 - cold.state.flag] == 0:
			rest = k + 1
			break
	var cold_hash := cold.state_hash()
	cold.run_substeps(rest, SUBSTEPS)
	var cold_counts: Array[int] = [cold.substeps_run(), cold.substeps_skipped()]
	var held := _pool()
	held.skip_enabled = false
	held.run_substeps(0, rest + SUBSTEPS)
	var held_hash := held.state_hash()
	var held_counts: Array[int] = [held.substeps_run(), held.substeps_skipped()]
	var ok := (hand_verdict == 0 and hash_after == hash_before and hand_counts == [1, SUBSTEPS - 1]
		and rest == REST_SUBSTEP and cold_hash == REST_HASH and cold_counts == [REST_SUBSTEP, SUBSTEPS]
		and held_hash == REST_HASH and held_counts == [REST_SUBSTEP + SUBSTEPS, 0])
	var msg := "expected the hand-set pool's verdict 0 with its hash unchanged and counts [1, 11]; the cold start resting at substep %d with hash %d, then [%d, 12] after 12 more; the skip-off twin at the same hash with counts [%d, 0]; got verdict %d, hashes %d then %d, counts %s; rest %d, hash %d, counts %s; held hash %d, counts %s" % [
		REST_SUBSTEP, REST_HASH, REST_SUBSTEP, REST_SUBSTEP + SUBSTEPS,
		hand_verdict, hash_before, hash_after, str(hand_counts), rest, cold_hash, str(cold_counts), held_hash, str(held_counts)]
	return H.result("twin_pool_rests", ok, msg)


static func _test_twin_bubble_rises() -> Dictionary:
	## Design 9's scenario 4 at a reduced size and design 6.6 as amended
	## 2026-11-08 (stage 13b; probe 1 of design 10 and its rerun, REPORT.md):
	## the pool with a steam particle in the first slot of the bottom centre
	## cell (CENTRE_COL, BOTTOM_ROW) = (3, 10), one of its eight, from p =
	## 0. Its cell holds seven waters and the steam, rho 917_582, so stage
	## 13b adds -3273 to its vel_y every substep (buoyancy_quantum derives
	## it) while the PIC pull of stage 13 relaxes its velocity a twentieth
	## of the way to its cell's each substep, toward a terminal rise near 20
	## * 3273 = 65_460 quanta per tick, a cell per tick, as the waters
	## around it take +409 and sink past it. Run one substep at a time to
	## TRACER_SUBSTEP = 60: the particle first leaves row 10 at substep
	## BUBBLE_FIRST_MOVE = 8 (its first slot sits 8192 quanta under the
	## row's top edge) and is in row BUBBLE_ROW = 6 at substep 60, four
	## rows under its start, still a live bubble of SPAWN_AMOUNT_Q (no
	## conversion: the
	## fill_all total holds 336 * 131_072 = 44_040_192 and the escaped sums
	## 0; nothing skipped), with the state hash BUBBLE_HASH (the three
	## pinned by replay at the commit the constants name, the twin's code at
	## the pin); the probe's 16x16 pool took its tracer ten rows in 154
	## substeps. Break: drop stage 13b from the driver (the bubble stays in
	## row 10 for the whole run, Task 9's probe), flip its sign (it presses
	## into the floor), or change any stage's law (the hash moves).
	var r := _tracer_run(H.STEAM, GAS, BOTTOM_ROW)
	var got: Array[int] = [r["start"], r["first_move"], r["row"], r["amount"], r["kind"], r["fill"], r["escaped"],
		r["run"], r["skipped"]]
	var expected: Array[int] = [BOTTOM_ROW, BUBBLE_FIRST_MOVE, BUBBLE_ROW, SPAWN, GAS, PARTICLES * SPAWN, 0,
		TRACER_SUBSTEP, 0]
	var row: int = r["row"]
	var got_hash: int = r["hash"]
	var ok := got == expected and row < BOTTOM_ROW and got_hash == BUBBLE_HASH
	var msg := "expected [the start row, the first substep in another row, the row at substep %d, the amount, the kind, the fill_all total, the escaped total, run, skipped] = %s with the row under %d and the hash %d; got %s, hash %d" % [
		TRACER_SUBSTEP, str(expected), BOTTOM_ROW, BUBBLE_HASH, str(got), got_hash]
	return H.result("twin_bubble_rises", ok, msg)


static func _test_twin_mercury_sinks() -> Dictionary:
	## Design 9's scenario 2 at a reduced size and design 6.6 as amended
	## 2026-11-08 (stage 13b; probe 1 of design 10 and its rerun): the pool
	## with a mercury particle in the first slot of the top centre cell
	## (CENTRE_COL, TOP_ROW) = (3, 4), the surface row, one of its eight,
	## from p = 0. Its cell holds seven waters and the mercury, rho
	## 2_686_976, so stage 13b adds +2654 to its vel_y every substep
	## (buoyancy_quantum derives it), the own-mass form g * (1 - rho_cell /
	## rho_self) exactly for the heavier phase, toward a terminal fall near
	## 20 * 2654 = 53_080 quanta per tick (0.81 cells per tick), as the
	## waters around it take -1997 and rise past it. Run one substep at a
	## time to TRACER_SUBSTEP = 60: the particle first leaves row 4 at
	## substep MERCURY_FIRST_MOVE = 23 (its first slot sits 57_344 quanta
	## over the row's bottom edge, and the velocity grows from 0) and is in
	## row MERCURY_ROW = 7 at substep 60, three rows below its start (a
	## greater row), still live at SPAWN_AMOUNT_Q and
	## KIND_LIQUID (the fill_all total 44_040_192, the escaped sums 0,
	## nothing skipped), with the state hash MERCURY_HASH (pinned by replay
	## as above); the probe's pool took its tracer ten rows in 156
	## substeps. Break: drop stage 13b (the particle sinks one row in a
	## hundred substeps, Task 9's probe), flip its sign (it rises out of
	## the pool), or change any stage's law (the hash moves).
	var r := _tracer_run(H.MERCURY, LIQUID, TOP_ROW)
	var got: Array[int] = [r["start"], r["first_move"], r["row"], r["amount"], r["kind"], r["fill"], r["escaped"],
		r["run"], r["skipped"]]
	var expected: Array[int] = [TOP_ROW, MERCURY_FIRST_MOVE, MERCURY_ROW, SPAWN, LIQUID, PARTICLES * SPAWN, 0,
		TRACER_SUBSTEP, 0]
	var row: int = r["row"]
	var got_hash: int = r["hash"]
	var ok := got == expected and row > TOP_ROW and got_hash == MERCURY_HASH
	var msg := "expected [the start row, the first substep in another row, the row at substep %d, the amount, the kind, the fill_all total, the escaped total, run, skipped] = %s with the row over %d and the hash %d; got %s, hash %d" % [
		TRACER_SUBSTEP, str(expected), TOP_ROW, MERCURY_HASH, str(got), got_hash]
	return H.result("twin_mercury_sinks", ok, msg)
