class_name TestLiquidProbes
extends RefCounted
## Replay-pinned scenario tests of the twin that the probes of design 10 fix
## (liquids design 2026-11-02, 6.3, 6.4, 9 scenario 3 and 10 probe 2; plan
## Task 9; tests/perf/liquids/twin_probe.gd and its REPORT.md): a small pool
## on LiquidTwinSolver at the constants in force, each test asserting an
## integer fact of its scenario and the state hash "pinned by replay" at the
## commit its comment names (exact T4), the small full-pipeline scene of
## design 9. The pool: an 8x12 state with the wall ring, water in columns 1
## to 6 and rows 4 to 10 (the surface row 4, the bottom row 10, seven
## rows), eight particles of SPAWN_AMOUNT_Q per cell at the sub-cell
## centres of a 2x4 sub-lattice, velocity 0, carries 0, at the ambient
## energy of water, 336 particles, every cell's fill_all exactly FRAC_ONE.
## The probe's other two scenarios, the rising bubble and the sinking
## mercury (twin_bubble_rises, twin_mercury_sinks), wait on the ruling the
## probe's failed gates call for (REPORT.md (a): the projection alone does
## not sort a one-in-eight tracer; design 6.6's fallback is the Archimedes
## stage, plan Task 9b).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const POS_ONE := FixedMath.POS_ONE
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GRAVITY := LiquidConstants.GRAVITY_SUBSTEP_Q
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const WIDTH := 8
const HEIGHT := 12
const TOP_ROW := 4
const BOTTOM_ROW := 10
## The 2x4 sub-lattice of a cell's eight particles, the sub-cell centres.
const SUB_X: Array[int] = [POS_ONE / 4, 3 * POS_ONE / 4]
const SUB_Y: Array[int] = [POS_ONE / 8, 3 * POS_ONE / 8, 5 * POS_ONE / 8, 7 * POS_ONE / 8]
## A bound on the cold start's rest, generous against the pinned substep.
const REST_LIMIT := 240
## Pinned by replay at 79dea16: the substep at which the cold-start pool's
## changed flag clears, and the state hash of the resting pool.
const REST_SUBSTEP := 18
const REST_HASH := -4445775811156771489


static func run_tests() -> Array:
	return [
		_test_twin_pool_rests(),
	]


static func _pool() -> LiquidTwinSolver:
	## The pool of the header on a fresh twin (run seed 1) with the ring as
	## its mask: cell by cell in row-major order, within a cell sub-row by
	## sub-row.
	var solver := LiquidTwinSolver.new()
	var props := L.props()
	solver.setup(WIDTH, HEIGHT, props, 1)
	solver.set_obstacles(L.state(WIDTH, HEIGHT).obstacle)
	var energy := CellWorld.new(WIDTH, HEIGHT).ambient_energy_of(SPAWN, H.WATER, props)
	for y in range(TOP_ROW, BOTTOM_ROW + 1):
		for x in range(1, WIDTH - 1):
			for sy in SUB_Y:
				for sx in SUB_X:
					L.add(solver.state, x * POS_ONE + sx, y * POS_ONE + sy, 0, 0, H.WATER, LIQUID, SPAWN, energy)
	return solver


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
