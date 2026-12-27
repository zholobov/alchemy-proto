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
## The layered pool's interface row: water above it, mercury below it, and
## in it four waters over four mercury particles per cell.
const MIXED_ROW := 7
## The 2x4 sub-lattice of a cell's eight particles, the sub-cell centres.
const SUB_X: Array[int] = [POS_ONE / 4, 3 * POS_ONE / 4]
const SUB_Y: Array[int] = [POS_ONE / 8, 3 * POS_ONE / 8, 5 * POS_ONE / 8, 7 * POS_ONE / 8]
## A bound on the cold start's rest, generous against the pinned substep.
const REST_LIMIT := 240
## Pinned by replay at 79dea16: the substep at which the cold-start pool's
## changed flag clears, and the state hash of the resting pool (18 and
## -4445775811156771489 there); the settling plan's amendment Task A7
## (2026-12-20) re-took them by replay on the tree with stage 14b in the
## substep, the sized walk at every apply and amendment 1's laws S19 to
## S25 (the replay run twice and with the skip on and off).
const REST_SUBSTEP := 15
const REST_HASH := -1424708191060807465
## The tracer scenarios run this many substeps, five ticks, each under a
## second; pinned by replay at d392bf2 (the commit of ruling R26, Task 9e,
## the two-sided correction): the substep at
## which the tracer first leaves its starting row, its row at
## TRACER_SUBSTEP and the state hash then. The
## pins' history: at d504759, the stage alone, the bubble left row 10 at
## substep 8 and was in row 6 at substep 60 (hash -8150684904176074748),
## the mercury left row 4 at 23 and was in row 7 (-3605187334361137555);
## at 1343800, the support rule of R22, the waters beside a tracer took
## no term where they took +409 and -1997 (9 and row 7, hash
## 8432346852891002206; 23 and row 7, hash -8645099731387830709); under
## R23 the tracers' own terms change, the steam's -3273 to -3274 and the
## mercury's +2654 to +3033 against water instead of the cell's mean, and
## no water takes a term anywhere, so both replays moved again (the
## mercury now leaves row 4 one substep sooner); the mass rule of R24 (the
## third fix round) left both unchanged, since through these substeps
## each tracer is an unsupported minority at its own density and every
## water its cell's majority, so no mass changed; under R25 (Task 9d: a
## particle in an AIR cell over a full layer, or the floor, is carried,
## stage 13 blending it like a pool particle and stage 14 adding no
## gravity) both replays moved again with every fact held (9 and row 7,
## 22 and row 7), since the waters a tracer's passage throws into the
## AIR cells over the surface row are carried where they fell, where at
## 3b34b3a the hashes were 364082977613159850 and 5695420650227534986;
## the pool pins twin_pool_rests and twin_layered_pool_rests are
## unchanged, no particle of a calm pool entering an AIR cell; under R26
## (Task 9e: the correction pulls an under-full interior cell closed)
## both replays moved once more with every fact held (9 and row 7, 22
## and row 7), since the hole a tracer leaves behind, its cell at seven
## particles under a full one, is now pulled closed, where at 6a2a8a1
## the hashes were 677559548596672284 and -5181342446152055649; the pool
## pins are unchanged again (a packed pool at rest has no deficit). At
## the settle stage (the settling plan's Task 14 and amendment 1) the
## stage 7 correction and stage 13b's push on liquids are gone and the
## mercury sinks by stage 14b at the pace (S18), where under R26's
## laws the pins were 9, row 7 and 2861234556567770872 for the bubble
## and 22, row 7 and -8701386112011760305 for the mercury; the settling
## plan's amendment Task A7 (2026-12-20) re-took them by replay on the
## tree with stage 14b in the substep, the sized walk at every apply and
## amendment 1's laws S19 to S25 (the replay run twice and with the skip
## on and off):
## the bubble leaves row 10 one substep sooner and is in row 7 at
## substep 60, the mercury leaves row 4 at substep 13, is in row 8 at
## substep 60 and first in the floor row at MERCURY_FLOOR_AT. Under the
## flat settle law of amendment 3 (Task F6, 2026-12-26; the replay run
## twice) every one of those figures stands, the mercury's being the
## pace's own counts (S30's credit, 5056 a substep), and the two hashes
## moved with the law: 324747755755054853 for the bubble and
## 6733494583844947563 for the mercury under the stage's first law.
const TRACER_SUBSTEP := 60
const BUBBLE_FIRST_MOVE := 8
const BUBBLE_ROW := 7
const BUBBLE_HASH := 5553738079415869195
const MERCURY_FIRST_MOVE := 13
const MERCURY_ROW := 8
const MERCURY_HASH := 4342687527942197791
const MERCURY_FLOOR_AT := 78
## The bound on the mercury's run to the floor row.
const MERCURY_FLOOR_LIMIT := 120
## Pinned by replay at af702c9 (the commit that adds the mass rule of ruling
## R24, Task 9b's third fix round): the substep at which the layered
## pool's changed flag clears from the cold start and the state hash
## then. First pinned at 1343800 (rest 7, hash
## -4882991111079421853) and unchanged under R23, since in the interface
## row the mercury's term is supported and the waters' is 0 under either
## rule; under R24 the interface row's mercury, supported by the full
## mercury below, loads its cell with water's density, the medium's, so
## the interface cells weigh as water to the projection and the replay
## moved (rest 8, hash 5598777137693291749); the settling plan's
## amendment Task A7 (2026-12-20) re-took them by replay on the tree with
## stage 14b in the substep, the sized walk at every apply and amendment
## 1's laws S19 to S25 (the replay run twice and with the skip on and
## off).
const LAYERED_REST := 10
const LAYERED_HASH := -441030482987167451
## The thin light layer (ruling R61 of 2026-11-10, Task 14's fix round 3):
## the pool all mercury except the first THIN_WATERS slots, the upper
## sub-row, of every cell of the surface row, which are water. Pinned by
## replay at the commit that adds the afloat clause of the support rule:
## the substep at which the changed flag clears from the cold start and
## the state hash then, which the pool holds through THIN_TICKS ticks.
## Before the ruling the scene had no rest to pin: the waters took their
## -3033 in every substep and the verdict was never clear (probe 15 of
## Task 14's probe log: set in every substep of 30 ticks). Pinned at 23
## and -1827080941813237687 then; the settling plan's amendment Task A7
## (2026-12-20) re-took them by replay on the tree with stage 14b in the
## substep, the sized walk at every apply and amendment 1's laws S19 to
## S25 (the replay run twice and with the skip on and off).
const THIN_WATERS := 2
const THIN_REST := 18
const THIN_HASH := -5542910354562661443
const THIN_TICKS := 100
## The disturbed scenes of probe 2b (tests/perf/liquids/settle_probe.gd,
## plan Tasks 9c to 9e) at the column's size, pinned by replay at d392bf2
## (the commit of ruling R26, Task 9e), the pour re-pinned at 7746632
## (plan Task 10: LiquidTwinSolver.apply now runs the merge of design 5
## at every tick boundary, and the pool cell the stream lands in passes
## MERGE_ABOVE particles) and again in plan Task 15b's fix round 1 for
## ruling R78, the merge's ceiling at the spawn amount. The run parts
## from the one before at tick 11, the first boundary with a crowded
## cell: cell (3, 5) holds 17 live particles, five of the pool's at
## 131_072 and the stream's twelve at 43_690 or 43_691. The merge
## without that ceiling joined the two lowest indices, two of the
## pool's, into 262_144, and one more pair at a later boundary (346
## live, rest at 275). Under the ruling the pool's particles have no
## partner and the two lowest of the stream's join, 43_690 + 43_691 =
## 87_381: that one merge is the run's only one, the pool holds 347
## live particles and rests at 198 with 6 films. The splash and the
## sink, whose cells never pass 16, are unchanged. The scenes: the
## splash, one water particle of SPAWN_AMOUNT_Q at rest at the centre of
## cell (CENTRE_COL, DROP_ROW) over the calm pool from the hand-set p, and
## the pour, the spigot at that point aimed (0, POS_ONE) at rate_q
## POUR_RATE for tick 0 and off from tick 1 (twelve particles of a third of
## SPAWN_AMOUNT_Q); for each the substep at which the pool rests (the
## changed verdict clear and every velocity 0, the probe's reading), the
## state hash then, the particles above the original surface row at
## rest (the films of rulings R25 and R26) and the live count at rest
## (the merge of design 5 conserves the amount, which every scene asserts,
## and changes the count); and the sink, Task 9b's lone
## mercury tracer (the first slot of cell (CENTRE_COL, TOP_ROW)) from the
## hand-set p, with the tracer's row at rest.
## SCENE_LIMIT bounds the search. The splash's and the pour's pins were
## 120, -1213590580724433601, 1 and 337, and 198, 5744052708193251045, 6
## and 347; the settling plan's amendment Task A7 (2026-12-20) re-took
## them by replay on the tree with stage 14b in the substep, the sized
## walk at every apply and amendment 1's laws S19 to S25 (the replay run
## twice and with the skip on and off): under the settle stage a
## remainder under one particle passes as a share (S10 to S14), which
## divides a particle's amount between two cells, and the boundary's walk
## mends and merges what the shares leave, so the live count at rest is
## the replay's too. Taken again under the flat settle law of amendment
## 3 and its lone clause (Task F6, 2026-12-26; the replay run twice, the
## skip-off twin inside each test): the splash rests at 118 with 341
## live and the pour at 149 with 359 live and 12 films, where under the
## stage's first law they were 115, 6631583936808064058, 5 and 336, and
## 112, 2837771342463244589, 11 and 349. The pour's pool is awake 37
## substeps, three ticks, longer.
const SCENE_SPLASH := 0
const SCENE_POUR := 1
const SCENE_SINK := 2
const DROP_ROW := 1
const POUR_RATE := FixedMath.FRAC_ONE / 2
const SCENE_LIMIT := 600
const SPLASH_REST := 118
const SPLASH_HASH := 8418423151635219859
const SPLASH_ABOVE := 5
const SPLASH_LIVE := 341
const POUR_REST := 149
const POUR_HASH := 5830417975028474792
const POUR_ABOVE := 12
const POUR_LIVE := 359
## The sink's figures, pinned by replay (the run twice and with the skip
## on and off) on the laws in force, stage 8 setting the changed flag over
## the whole solve (design 6.4): the substep at which the pool rests, the
## state hash then, the particles above the original surface row (none)
## and the live count. Then the pool at rest with stage 8 alone on it: the
## count of cells whose pressure one sweep from the rest pressure changes
## and the largest change in quanta, pinned by replay with them. Under
## the flat settle law of amendment 3 and its lone clause (Task F6,
## 2026-12-26) the rest substep is the same, the mercury lies on the
## floor as five particles (340 live) and one sweep changes no cell;
## under the stage's first law the hash was 3189890036079805101, 336
## were live and one sweep changed 30 cells by up to 11 quanta.
const TRACER_REST := 80
const TRACER_HASH := 3040552548432377400
const TRACER_ABOVE := 0
const TRACER_LIVE := 340
const TRACER_SWING_CELLS := 0
const TRACER_SWING_Q := 0


static func run_tests() -> Array:
	return [
		_test_twin_pool_rests(),
		_test_twin_bubble_rises(),
		_test_twin_mercury_sinks(),
		_test_twin_layered_pool_rests(),
		_test_twin_thin_light_layer_rests(),
		_test_twin_splash_rests(),
		_test_twin_pour_rests(),
		_test_twin_lone_tracer_pool_rests(),
		_test_twin_tracer_pool_solve_converged_at_rest(),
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


static func _fill_layered(solver: LiquidTwinSolver) -> void:
	## The layered pool of design 9's scenario 2 after the sort: the
	## header's lattice with water in rows TOP_ROW to MIXED_ROW - 1, in
	## MIXED_ROW four waters in each cell's upper two sub-rows and four
	## mercury particles in its lower two, and mercury in rows MIXED_ROW +
	## 1 to BOTTOM_ROW, each at its own ambient energy, velocity 0.
	var props := L.props()
	var world := CellWorld.new(WIDTH, HEIGHT)
	var e_water := world.ambient_energy_of(SPAWN, H.WATER, props)
	var e_mercury := world.ambient_energy_of(SPAWN, H.MERCURY, props)
	for y in range(TOP_ROW, BOTTOM_ROW + 1):
		for x in range(1, WIDTH - 1):
			var slot := 0
			for sy in SUB_Y:
				for sx in SUB_X:
					var mercury := y > MIXED_ROW or (y == MIXED_ROW and slot >= 4)
					L.add(solver.state, x * POS_ONE + sx, y * POS_ONE + sy, 0, 0,
						H.MERCURY if mercury else H.WATER, LIQUID, SPAWN, e_mercury if mercury else e_water)
					slot += 1


static func _fill_thin_layer(solver: LiquidTwinSolver) -> void:
	## The thin light layer: the header's lattice all mercury, except the
	## first THIN_WATERS slots (the upper sub-row) of each cell of the
	## surface row TOP_ROW, which are water; each particle at its own
	## ambient energy, velocity 0.
	var props := L.props()
	var world := CellWorld.new(WIDTH, HEIGHT)
	var e_water := world.ambient_energy_of(SPAWN, H.WATER, props)
	var e_mercury := world.ambient_energy_of(SPAWN, H.MERCURY, props)
	for y in range(TOP_ROW, BOTTOM_ROW + 1):
		for x in range(1, WIDTH - 1):
			var slot := 0
			for sy in SUB_Y:
				for sx in SUB_X:
					var water := y == TOP_ROW and slot < THIN_WATERS
					L.add(solver.state, x * POS_ONE + sx, y * POS_ONE + sy, 0, 0,
						H.WATER if water else H.MERCURY, LIQUID, SPAWN, e_water if water else e_mercury)
					slot += 1


static func _sorted(s: LiquidState) -> bool:
	## Whether in every column every water particle's y is under (smaller
	## than) every mercury particle's y: scenario 2's fact, no mercury
	## above water.
	var water_max: Array[int] = []
	var mercury_min: Array[int] = []
	for _x in range(WIDTH):
		water_max.append(-1)
		mercury_min.append(HEIGHT * POS_ONE)
	for i in range(s.live):
		var x := s.particle(i, LiquidConstants.W_POS_X) >> FixedMath.POS_SHIFT
		var y := s.particle(i, W_POS_Y)
		if s.particle(i, LiquidConstants.W_SUBSTANCE) == H.MERCURY:
			mercury_min[x] = mini(mercury_min[x], y)
		else:
			water_max[x] = maxi(water_max[x], y)
	for x in range(WIDTH):
		if water_max[x] >= mercury_min[x]:
			return false
	return true


static func _displaced(s: LiquidState, start: PackedInt32Array) -> int:
	## The count of particles whose position differs from start's, over the
	## particles start holds (a particle appended since, the pour's, is not
	## displaced but spawned).
	var n := 0
	for i in range(mini(s.live, start.size() / LiquidConstants.PARTICLE_WORDS)):
		var base := i * LiquidConstants.PARTICLE_WORDS
		if (s.particles[base + LiquidConstants.W_POS_X] != start[base + LiquidConstants.W_POS_X]
				or s.particles[base + W_POS_Y] != start[base + W_POS_Y]):
			n += 1
	return n


static func _tracer_run(tracer_sub: int, tracer_kind: int, tracer_row: int, floor_limit: int = 0) -> Dictionary:
	## The pool with the tracer, run one substep at a time to
	## TRACER_SUBSTEP: the tracer's starting row, the first substep at which
	## it is in another row (-1 for never), its row, amount and kind at the
	## end, the fill_all total and the escaped amount total then, the
	## counters and the hash. With a floor_limit past TRACER_SUBSTEP the
	## run goes on, to that substep at the most, and "floor_at" is the
	## first substep at which the tracer is in BOTTOM_ROW (-1 for none);
	## the other readings are still TRACER_SUBSTEP's.
	var solver := _fresh()
	var tracer := _fill(solver, tracer_sub, tracer_kind, tracer_row)
	var s := solver.state
	var start := _row(s, tracer)
	var first_move := -1
	var floor_at := -1
	var r := {}
	for k in range(maxi(TRACER_SUBSTEP, floor_limit)):
		solver.run_substeps(k, 1)
		if first_move < 0 and _row(s, tracer) != start:
			first_move = k + 1
		if floor_at < 0 and _row(s, tracer) == BOTTOM_ROW:
			floor_at = k + 1
		if k + 1 == TRACER_SUBSTEP:
			r = {"start": start, "first_move": first_move, "row": _row(s, tracer),
				"amount": s.particle(tracer, W_AMOUNT), "kind": s.particle(tracer, W_KIND),
				"fill": L.sum_of(s.fill_all), "escaped": L.sum_of(s.escaped_amount),
				"run": solver.substeps_run(), "skipped": solver.substeps_skipped(), "hash": solver.state_hash()}
		if k + 1 >= TRACER_SUBSTEP and floor_at > 0:
			break
	r["floor_at"] = floor_at
	return r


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
	## the flag clears at substep REST_SUBSTEP = 15 with the hash REST_HASH
	## (pinned by replay, as the constants' note says; the probe's 16x16
	## pool rests at 31);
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
	## 0. Its cell holds seven waters and the steam, its medium water (R23),
	## so stage 13b adds -3274 to its vel_y every substep (buoyancy_quantum
	## derives it; its dest, the full water cell above, is mostly heavier
	## than it, so no layer supports it, R22) while the PIC pull of stage 13
	## relaxes its velocity a twentieth of the way to its cell's each
	## substep, toward a terminal rise near 20 * 3274 = 65_480 quanta per
	## tick, a cell per tick; the waters of its cell are its majority and
	## take no term. Run one
	## substep at a time to TRACER_SUBSTEP = 60: the particle first leaves
	## row 10 at substep BUBBLE_FIRST_MOVE = 8 (its first slot sits 8192
	## quanta under the row's top edge; 9 under the laws before the settle
	## stage, re-taken by replay as the constants say) and is in row
	## BUBBLE_ROW = 7 at substep 60, three rows under its start, still a
	## live bubble of SPAWN_AMOUNT_Q (no conversion: the fill_all total
	## holds 336 * 131_072 = 44_040_192 and the escaped sums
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
	## Design 9's scenario 2 at a reduced size, at the settle stage's pace
	## (settling design 2026-11-23, 6.9's S18; the settling plan's Step 8:
	## the tracer sinks by the stage at the pace): the pool with a mercury
	## particle in the first slot of the top centre cell (CENTRE_COL,
	## TOP_ROW) = (3, 4), the surface row, one of its eight, from p = 0.
	## Stage 13b's push on liquids is gone (the settling design's 6.1), so
	## no velocity term carries the mercury down; stage 14b moves it. Its
	## cell is the upper cell of a vertical pair of the even phase (rows 4
	## and 5), where the swap for the first eighth below waits on the pace:
	## a mercury eighth through water gains 5056 of sink credit a substep
	## (S18's table), so twelve substeps hold 12 * 5056 = 60_672, short of
	## a cell's 65_536 (POS_ONE), and substep 13 brings 65_728: the swap is
	## due and the particle first leaves row 4 at substep MERCURY_FIRST_MOVE
	## = 13 (settle_save_load_mid_passage derives the same credits through
	## a save). From there it goes on down about a row in thirteen
	## substeps (65_536 / 5056 = 12.96, the pairs' phases alternating
	## rows), each row by the same pace: it is in row MERCURY_ROW = 8 at
	## TRACER_SUBSTEP = 60, four rows below its start (a greater row),
	## still live at SPAWN_AMOUNT_Q and KIND_LIQUID (the fill_all total
	## 44_040_192, the escaped sums 0, nothing skipped), with the state hash
	## MERCURY_HASH, and it is first in the floor row, BOTTOM_ROW = 10, at
	## substep MERCURY_FLOOR_AT = 78 (the run goes on to
	## MERCURY_FLOOR_LIMIT at the most); the row at 60, the floor's
	## substep and the hash are pinned by replay. Under the laws before the
	## settle stage stage 13b added +3033 to its vel_y every substep and it
	## first left row 4 at substep 22 and was in row 7 at 60. Break: drop
	## the pace's credit (the mercury never swaps down: row 4 at the end),
	## pay the swap before a cell's credit (it leaves row 4 sooner), or
	## change any stage's law (the hash moves).
	var r := _tracer_run(H.MERCURY, LIQUID, TOP_ROW, MERCURY_FLOOR_LIMIT)
	var got: Array[int] = [r["start"], r["first_move"], r["row"], r["amount"], r["kind"], r["fill"], r["escaped"],
		r["run"], r["skipped"], r["floor_at"]]
	var expected: Array[int] = [TOP_ROW, MERCURY_FIRST_MOVE, MERCURY_ROW, SPAWN, LIQUID, PARTICLES * SPAWN, 0,
		TRACER_SUBSTEP, 0, MERCURY_FLOOR_AT]
	var row: int = r["row"]
	var got_hash: int = r["hash"]
	var ok := got == expected and row > TOP_ROW and got_hash == MERCURY_HASH
	var msg := "expected [the start row, the first substep in another row, the row at substep %d, the amount, the kind, the fill_all total, the escaped total, run, skipped, the first substep in the floor row] = %s with the row over %d and the hash %d; got %s, hash %d" % [
		TRACER_SUBSTEP, str(expected), TOP_ROW, MERCURY_HASH, str(got), got_hash]
	return H.result("twin_mercury_sinks", ok, msg)


static func _test_twin_layered_pool_rests() -> Dictionary:
	## Design 9's scenario 2 after the sort, at a reduced size, and the
	## support rule of stage 13b (ruling R22, amending R20 after the stage's
	## first review: a mixed cell never rested, its terms re-added every
	## substep): the pool with water in rows 4 to 6, mercury in rows 8 to
	## 10 and the interface row 7 mixed, four waters over four mercury
	## particles in each cell (a tie, so the medium is the lower id, water,
	## R23), 336 particles from p = 0. In the interface row a water is its
	## cell's majority and takes no term, and a mercury particle's term,
	## 3276 * (14_155_776 - 1_048_576) / 14_155_776 = 3033, looks at the
	## full mercury cell below, whose majority is not lighter: supported,
	## nothing stored (under the mean rho of the stage's earlier form the
	## waters' -2824 was supported by the full water above and the
	## mercury's +1516 likewise, so the replay is the same). A cell of one
	## substance gets 0. So the pool can rest: the cold start
	## moves it (the hash after the first substep differs from the start's
	## and DISPLACED particles sit elsewhere at rest, the vacuity guard),
	## the flag clears at substep LAYERED_REST with the hash LAYERED_HASH
	## (both pinned by replay at the commit the constants name; under R24
	## the interface row's supported mercury weighs as water, R24),
	## run_substeps(rest, 12) is skipped whole (counts [rest, 12]), and a
	## skip-off twin run rest + 12 substeps holds the same hash (the fixed
	## point, exact P5; counts [rest + 12, 0]); at rest the sort holds, in
	## every column every water particle under every mercury particle. No
	## rest within REST_LIMIT reads -1, and the skip checks are not run.
	## Break: drop the support rule (the interface row's mercury takes
	## +3033 every substep, the flag never clears and rest reads -1: the
	## first review's finding), support only against an obstacle (the
	## same), or change any stage's law (the hash moves).
	var cold := _fresh()
	_fill_layered(cold)
	var s := cold.state
	var start := s.particles.duplicate()
	var hash_start := cold.state_hash()
	var hash_first := 0
	var rest := -1
	for k in range(REST_LIMIT):
		cold.run_substeps(k, 1)
		if k == 0:
			hash_first = cold.state_hash()
		if s.changed[1 - s.flag] == 0:
			rest = k + 1
			break
	var cold_hash := cold.state_hash()
	var displaced := _displaced(s, start)
	var sorted := _sorted(s)
	var cold_counts: Array[int] = [-1, -1]
	var held_hash := 0
	var held_counts: Array[int] = [-1, -1]
	if rest > 0:
		cold.run_substeps(rest, SUBSTEPS)
		cold_counts = [cold.substeps_run(), cold.substeps_skipped()]
		var held := _fresh()
		_fill_layered(held)
		held.skip_enabled = false
		held.run_substeps(0, rest + SUBSTEPS)
		held_hash = held.state_hash()
		held_counts = [held.substeps_run(), held.substeps_skipped()]
	var ok := (s.live == PARTICLES and rest == LAYERED_REST and cold_hash == LAYERED_HASH and hash_first != hash_start
		and displaced > 0 and sorted and cold_counts == [LAYERED_REST, SUBSTEPS]
		and held_hash == LAYERED_HASH and held_counts == [LAYERED_REST + SUBSTEPS, 0])
	var msg := "expected %d particles, the cold start resting at substep %d with hash %d after a first substep that moved it and particles displaced, sorted, then counts [%d, 12]; the skip-off twin at the same hash with counts [%d, 0]; got live %d, rest %d, hash %d, first substep moved %s, displaced %d, sorted %s, counts %s; held hash %d, counts %s" % [
		PARTICLES, LAYERED_REST, LAYERED_HASH, LAYERED_REST, LAYERED_REST + SUBSTEPS,
		s.live, rest, cold_hash, str(hash_first != hash_start), displaced, str(sorted), str(cold_counts), held_hash, str(held_counts)]
	return H.result("twin_layered_pool_rests", ok, msg)


static func _max_vel(s: LiquidState) -> int:
	## The largest |vel_x| or |vel_y| over the live particles.
	var m := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) == 0:
			continue
		m = maxi(m, maxi(absi(s.particle(i, LiquidConstants.W_VEL_X)), absi(s.particle(i, LiquidConstants.W_VEL_Y))))
	return m


static func _amount_total(s: LiquidState) -> int:
	## The sum of every particle's amount.
	var total := 0
	for i in range(s.live):
		total += s.particle(i, W_AMOUNT)
	return total


static func _above(s: LiquidState) -> int:
	## The live particles in a row above TOP_ROW.
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) != 0 and _row(s, i) < TOP_ROW:
			n += 1
	return n


static func _event(on: bool) -> Dictionary:
	## The pour's spigot event (design 6.7): water at the centre of cell
	## (CENTRE_COL, DROP_ROW), aimed straight down at POS_ONE per tick,
	## rate_q POUR_RATE, on or off.
	return {"on": on, "x_q": CENTRE_COL * POS_ONE + POS_ONE / 2, "y_q": DROP_ROW * POS_ONE + POS_ONE / 2,
		"vel_x_q": 0, "vel_y_q": POS_ONE, "substance": H.WATER, "rate_q": POUR_RATE}


static func _scene(scene: int, skip: bool) -> Dictionary:
	## The calm pool from the hand-set p: for SCENE_SPLASH with the
	## droplet at rest at the centre of cell (CENTRE_COL, DROP_ROW), for
	## SCENE_SINK with the mercury tracer in the first slot of (CENTRE_COL,
	## TOP_ROW) in place of a water, for SCENE_POUR as it is (the spigot is
	## applied by _drive); returns the solver and the tracer's index (-1).
	var solver := _fresh()
	solver.skip_enabled = skip
	var tracer := _fill(solver, H.MERCURY if scene == SCENE_SINK else 0, LIQUID, TOP_ROW)
	_set_hydrostatic(solver.state)
	if scene == SCENE_SPLASH:
		var props := L.props()
		var world := CellWorld.new(WIDTH, HEIGHT)
		L.add(solver.state, CENTRE_COL * POS_ONE + POS_ONE / 2, DROP_ROW * POS_ONE + POS_ONE / 2, 0, 0,
			H.WATER, LIQUID, SPAWN, world.ambient_energy_of(SPAWN, H.WATER, props))
	return {"solver": solver, "tracer": tracer}


static func _drive(solver: LiquidTwinSolver, pour: bool, first: int, count: int) -> int:
	## Substeps first to first + count - 1 of the run as the boundary
	## drives them: at a tick's first substep an apply with no edits, no
	## spawns and the spigot event, on for the pour's tick 0 and off
	## otherwise (an off spigot wakes nothing), then run_substeps(substep,
	## 1) with the index within the tick; returns the first substep (from
	## 1) at which the verdict is clear and every velocity 0, -1 for none.
	var no_spawns: Array[Dictionary] = []
	var rest := -1
	for k in range(first, first + count):
		var tick := k / SUBSTEPS
		var sub := k - tick * SUBSTEPS
		if sub == 0:
			solver.apply(LiquidEdits.new(), no_spawns, _event(pour and tick == 0), tick)
		solver.run_substeps(sub, 1)
		var s := solver.state
		if rest < 0 and s.changed[1 - s.flag] == 0 and _max_vel(s) == 0:
			rest = k + 1
	return rest


static func _water_in_row(s: LiquidState, y: int) -> int:
	## The amount of water over the live particles of row y.
	var total := 0
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_SUBSTANCE) == H.WATER and _row(s, i) == y:
			total += s.particle(i, W_AMOUNT)
	return total


static func _scene_test(test_name: String, scene: int, pin_rest: int, pin_hash: int, pin_above: int, pin_row: int, pin_live: int,
		pin_rise: int = -1) -> Dictionary:
	## The scene run one substep at a time to rest or SCENE_LIMIT with the
	## skip on, then a tick with the skip (skipped whole), then a skip-off
	## twin driven rest + 12 substeps (the fixed point, exact P5); the
	## vacuity guard is that particles were displaced and that the amount
	## total at rest is the start's plus, for the pour, the tick's rate
	## (the spigot spawned it and the boundary's merges conserve it, R3),
	## with the live count at rest pin_live (and, for the sink, the
	## tracer's row at rest pin_row, the floor, and the water's rise
	## pin_rise: the water of the surface row TOP_ROW at rest less its
	## water at the start; -1 asks no rise).
	var pour := scene == SCENE_POUR
	var built := _scene(scene, true)
	var cold: LiquidTwinSolver = built["solver"]
	var tracer: int = built["tracer"]
	var s := cold.state
	var start := s.particles.duplicate()
	var amount_start := _amount_total(s)
	var water_start := _water_in_row(s, TOP_ROW)
	var rest := -1
	for k in range(SCENE_LIMIT):
		rest = _drive(cold, pour, k, 1)
		if rest > 0:
			break
	var cold_hash := cold.state_hash()
	var displaced := _displaced(s, start)
	var above := _above(s)
	var rise := _water_in_row(s, TOP_ROW) - water_start
	var cold_counts: Array[int] = [-1, -1]
	var held_hash := 0
	var held_counts: Array[int] = [-1, -1]
	if rest > 0:
		_drive(cold, pour, rest, SUBSTEPS)
		cold_counts = [cold.substeps_run(), cold.substeps_skipped()]
		var held_built := _scene(scene, false)
		var held: LiquidTwinSolver = held_built["solver"]
		_drive(held, pour, 0, rest + SUBSTEPS)
		held_hash = held.state_hash()
		held_counts = [held.substeps_run(), held.substeps_skipped()]
	var amount_expected := amount_start + (POUR_RATE if pour else 0)
	var conserved := _amount_total(s) == amount_expected and s.live == pin_live
	var row := _row(s, tracer) if tracer >= 0 else -1
	var risen := pin_rise < 0 or rise == pin_rise
	var ok := (rest == pin_rest and cold_hash == pin_hash and displaced > 0 and conserved and above == pin_above and row == pin_row and risen
		and cold_counts == [pin_rest, SUBSTEPS] and held_hash == pin_hash and held_counts == [pin_rest + SUBSTEPS, 0])
	var msg := "expected rest at substep %d with hash %d, particles displaced, the amount total %d with %d live, %d above row %d, the tracer's row %d, the surface row's water risen by %d (-1: not asked), then counts [%d, 12]; the skip-off twin at the same hash with counts [%d, 0]; got rest %d, hash %d, displaced %d, amount %d, live %d, above %d, row %d, risen by %d, counts %s; held hash %d, counts %s" % [
		pin_rest, pin_hash, amount_expected, pin_live, pin_above, TOP_ROW, pin_row, pin_rise, pin_rest, pin_rest + SUBSTEPS,
		rest, cold_hash, displaced, _amount_total(s), s.live, above, row, rise, str(cold_counts), held_hash, str(held_counts)]
	return H.result(test_name, ok, msg)


static func _test_twin_thin_light_layer_rests() -> Dictionary:
	## Ruling R61 of 2026-11-10 at the solver's level (design 6.6 as
	## amended that day; stage 13b's afloat clause): a mercury pool with a
	## little water in its top cells comes to rest. The pool of the header
	## all mercury, with two waters in the upper sub-row of each of the six
	## cells of the surface row, 336 particles (324 mercury and 12 water)
	## from p = 0. A water there is a minority lighter than its medium (two
	## waters, 262_144, against six mercury particles, 786_432), in the top
	## FLUID cell of its column: row 3 above it is empty, typed AIR. Its
	## term is -3033 (buoyancy_quantum), and above the top FLUID cell there
	## is no liquid to rise through: it is afloat, the push is 0, nothing
	## is stored, and through rests_in_medium it weighs as mercury, so the
	## projection reads a pool of one liquid. So the pool can rest: the
	## cold start moves it (the hash after the first substep differs from
	## the start's and particles sit elsewhere at rest, the vacuity guard),
	## the flag clears at substep THIN_REST with the hash THIN_HASH (both
	## pinned by replay), the next THIN_TICKS ticks are skipped whole with
	## the hash unchanged (counts [rest, 1200]), and a skip-off twin run
	## rest + 12 substeps holds the same hash (the fixed point, exact P5: a
	## substep that stores nothing leaves the next one the same state, so
	## the tick after rest stands for every later one; counts [rest + 12,
	## 0]). At rest every water is still in the surface row and no
	## particle has a velocity. Before the ruling the waters took -3033 in
	## every substep, left their cells for the AIR row and fell back, and
	## the verdict was never clear (probe 15 of Task 14's probe log). No
	## rest within REST_LIMIT reads -1, and the skip checks are not run.
	## Break: drop the afloat clause (rest reads -1), give it to gas alone
	## or hold only under an obstacle (the same), or change any stage's law
	## (the hash moves).
	var cold := _fresh()
	_fill_thin_layer(cold)
	var s := cold.state
	var start := s.particles.duplicate()
	var hash_start := cold.state_hash()
	var hash_first := 0
	var rest := -1
	for k in range(REST_LIMIT):
		cold.run_substeps(k, 1)
		if k == 0:
			hash_first = cold.state_hash()
		if s.changed[1 - s.flag] == 0:
			rest = k + 1
			break
	var cold_hash := cold.state_hash()
	var displaced := _displaced(s, start)
	var waters := 0
	var strayed := 0
	var moving := 0
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_SUBSTANCE) == H.WATER:
			waters += 1
			if _row(s, i) != TOP_ROW:
				strayed += 1
		if s.particle(i, LiquidConstants.W_VEL_X) != 0 or s.particle(i, LiquidConstants.W_VEL_Y) != 0:
			moving += 1
	var later_hash := 0
	var cold_counts: Array[int] = [-1, -1]
	var held_hash := 0
	var held_counts: Array[int] = [-1, -1]
	if rest > 0:
		cold.run_substeps(rest, THIN_TICKS * SUBSTEPS)
		later_hash = cold.state_hash()
		cold_counts = [cold.substeps_run(), cold.substeps_skipped()]
		var held := _fresh()
		_fill_thin_layer(held)
		held.skip_enabled = false
		held.run_substeps(0, rest + SUBSTEPS)
		held_hash = held.state_hash()
		held_counts = [held.substeps_run(), held.substeps_skipped()]
	var ok := (s.live == PARTICLES and waters == 6 * THIN_WATERS and rest == THIN_REST and cold_hash == THIN_HASH
		and hash_first != hash_start and displaced > 0 and strayed == 0 and moving == 0
		and later_hash == THIN_HASH and cold_counts == [THIN_REST, THIN_TICKS * SUBSTEPS]
		and held_hash == THIN_HASH and held_counts == [THIN_REST + SUBSTEPS, 0])
	var msg := "expected %d particles, %d of them water, the cold start resting at substep %d with hash %d after a first substep that moved it and particles displaced, no water out of the surface row and no particle moving, the same hash after %d more ticks with counts [%d, %d]; the skip-off twin at that hash with counts [%d, 0]; got %d particles, %d water, rest %d, hash %d, moved %s, displaced %d, strayed %d, moving %d, later hash %d, counts %s; skip-off hash %d, counts %s" % [
		PARTICLES, 6 * THIN_WATERS, THIN_REST, THIN_HASH, THIN_TICKS, THIN_REST, THIN_TICKS * SUBSTEPS, THIN_REST + SUBSTEPS,
		s.live, waters, rest, cold_hash, str(hash_first != hash_start), displaced, strayed, moving, later_hash, str(cold_counts),
		held_hash, str(held_counts)]
	return H.result("twin_thin_light_layer_rests", ok, msg)


static func _test_twin_splash_rests() -> Dictionary:
	## Scene A of probe 2b at the column's size (design 6.4 as amended
	## 2026-11-09, rulings R25 and R26; tests/perf/liquids/REPORT.md): one
	## water particle of SPAWN_AMOUNT_Q at rest at the centre of cell (3,
	## 1), two and a half cells over the calm pool's surface row, falls in
	## (the pool holds 337 particles, one more than its 42 cells seat at
	## eight). Under the laws before R25 the ninth particle cycled for ever
	## between the density correction's throw out of a full surface cell
	## and free fall back into it (probe 2b's pump); under R25 a particle
	## in an AIR cell over a full cell is carried, blended and given no
	## gravity, and the pool rests: the verdict clears with every velocity 0
	## at substep SPLASH_REST with the hash SPLASH_HASH (pinned by replay at
	## the commit the constants name), SPLASH_ABOVE particle resting above
	## the original surface row as a film, the next tick skipped whole
	## ([SPLASH_REST, 12]) and a skip-off twin at the same hash after
	## SPLASH_REST + 12 substeps; particles were displaced (the droplet and
	## the pool's), the amount total is the start's and SPLASH_LIVE = 341
	## particles are live at rest (the constants' note: the settle stage's
	## shares and the boundary's walk, the lone clause among its
	## divisions, set the count; under the laws before the settle stage
	## no cell passed MERGE_ABOVE and the 337 were all live). Break:
	## give gravity to every AIR-cell particle (no rest within
	## SCENE_LIMIT), skip a carried particle in stage 13 (the same), or
	## change any stage's law (the hash moves).
	return _scene_test("twin_splash_rests", SCENE_SPLASH, SPLASH_REST, SPLASH_HASH, SPLASH_ABOVE, -1, SPLASH_LIVE)


static func _test_twin_pour_rests() -> Dictionary:
	## Scene B of probe 2b at the column's size (design 9 scenario 1, the
	## spigot stopping; 6.4 as amended; rulings R25 and R26): the spigot at
	## the centre of cell (3, 1) aimed (0, POS_ONE) at rate_q FRAC_ONE / 2
	## for tick 0 (twelve particles of 43_690 or 43_691, half a cell of
	## water, through LiquidTwinSolver.apply with the event of design 6.7)
	## and off from tick 1: the stream hits at about two cells per tick and
	## the pool sloshes (under the laws before the settle stage, at tick
	## 11 the cell the stream lands in, (3, 5), held 17 live particles,
	## five of the pool's at 131_072 and the stream's twelve: above
	## MERGE_ABOVE, so the boundary merged one pair, design 5 and rulings
	## R75 and R78, the stream's first two, 43_690 + 43_691 = 87_381, and
	## the pool held 347 live particles at rest). The pool rests at
	## substep POUR_REST with the hash POUR_HASH (pinned by replay, see the
	## constants), POUR_ABOVE particles resting above the original surface
	## row as films, the next tick skipped whole and a skip-off twin at
	## the same hash after POUR_REST + 12; the amount total is the start's
	## plus POUR_RATE (the twelve spawned, merged without loss) over
	## POUR_LIVE = 359 live particles (the constants' note: the settle
	## stage's shares and the boundary's walk set the count), and
	## particles were displaced. The
	## user's "once
	## the spigot stops, the pool calms over a few seconds" (section 1), as
	## an integer fact. Break: as twin_splash_rests, spawn while off (the
	## amount total reads more), or merge without summing the amounts (it
	## reads less).
	return _scene_test("twin_pour_rests", SCENE_POUR, POUR_REST, POUR_HASH, POUR_ABOVE, -1, POUR_LIVE)


static func _test_twin_lone_tracer_pool_rests() -> Dictionary:
	## Scene C of probe 2b at the column's size (design 6.4 and 6.6): the
	## pool with one mercury particle in place of the water in the first
	## slot of cell (CENTRE_COL, TOP_ROW) = (3, 4), from the hand-set p,
	## driven as the boundary drives it (an apply with no edit at each
	## tick's first substep). By replay, under the flat settle law of
	## amendment 3 and its lone clause S33: the mercury, one particle of
	## 131_072 alone of its key in its cell, is divided at the boundaries
	## as it sinks and levels along its row as any liquid does. It leaves
	## the surface row at substep 13 (the pace, S30, as twin_mercury_sinks
	## derives it), in two halves of 65_536 in two columns (tick 1's
	## boundary, at substep 12, divided it); tick 2's boundary leaves four
	## of 32_768 in four columns and tick 3's eight of about 16_384 in
	## five, between which shares pass; tick 4's boundary mends them to
	## five particles of 23_040 to 29_915, one a column, 131_072 in all;
	## and they go down a row every 13 substeps, as the one did, to the floor
	## row BOTTOM_ROW at substep 78, where they lie as a film of mercury
	## under the water, in five of the pool's six columns. The water
	## comes up by the exchanges' shares, amounts and not particles: the
	## one particle of the start's that changed place is the mercury's
	## own, so the guard that particles were displaced is met by the
	## tracer alone and says nothing of the water. The water's rise is
	## held by its amount: the surface row starts with 47 eighths of
	## water beside the mercury's eighth and at rest it holds 48, the
	## whole row (the pool is 42 full cells and every drop of mercury is
	## in the floor row, so each row above is water): risen by one
	## eighth, SPAWN = 131_072 q, counted and not replayed.
	## The pool rests at substep TRACER_REST = 80 (the verdict clear
	## and every velocity 0) with the hash TRACER_HASH, TRACER_ABOVE = 0
	## particles above the original surface row and TRACER_LIVE = 340
	## particles live, the amount total the start's; the next tick is
	## skipped whole ([TRACER_REST, 12]) and a skip-off twin holds the same
	## hash after TRACER_REST + 12 substeps ([TRACER_REST + 12, 0]). The
	## rest substep, the hash, the live count and the count above the
	## surface row are pinned by replay (the constants' note). Under the
	## stage's first law the mercury went down whole, one particle of
	## 131_072 to one floor cell, each water of its sub-column rising a
	## row (seven particles displaced, 336 live), and the pool rested on
	## a pressure solve that alternated between two fields; under the
	## flat law the solve at rest is converged
	## (twin_tracer_pool_solve_converged_at_rest, which says what it
	## reads now). Break: change any stage's law (the hash moves), or
	## leave the lone clause out of the boundary's walk (the mercury
	## arrives whole: 336 live).
	return _scene_test("twin_lone_tracer_pool_rests", SCENE_SINK, TRACER_REST, TRACER_HASH, TRACER_ABOVE, BOTTOM_ROW, TRACER_LIVE, SPAWN)


static func _solve_from(s: LiquidState, p: PackedInt32Array, scratch: PackedInt32Array, sweeps: int) -> Dictionary:
	## Stage 8 alone on s from the pressure p and the scratch buffer
	## scratch (copies of both), the changed flag cleared first: the
	## pressure the solve leaves and the flag.
	s.p = p.duplicate()
	s.p_next = scratch.duplicate()
	s.changed[s.flag] = 0
	LiqJacobi.run(s, sweeps)
	return {"p": s.p.duplicate(), "flag": s.changed[s.flag]}


static func _test_twin_tracer_pool_solve_converged_at_rest() -> Dictionary:
	## What the pressure solve does on the rest state of
	## twin_lone_tracer_pool_rests. The test was named
	## twin_tracer_pool_solve_alternates_at_rest until 2026-12-27, after
	## the first law (amendment 3's Task F10 renamed it: ruling R427):
	## under the stage's first law that pool rested on a solve that
	## alternated between two pressure fields, not on a converged one
	## (one sweep from the rest pressure changed 30 cells by up to 11
	## quanta, a checkerboard in rows 6 to 10, with the flag set, and two
	## sweeps gave the rest pressure back), and this test was the scene
	## that exercised stage 8's flag over the whole solve (design 6.4).
	## Under the flat settle law of amendment 3 and its lone clause the
	## pool's rest is another state (the mercury a film of five particles
	## on the floor) and its solve is converged, which is what this test
	## pins by replay now (Task F6, 2026-12-26): one sweep of stage 8
	## from the rest pressure changes TRACER_SWING_CELLS = 0 cells, by
	## TRACER_SWING_Q = 0 quanta, with the flag clear, and so do two
	## sweeps and JACOBI_ITERATIONS = 40. The scene replayed to its rest
	## (substep TRACER_REST, hash TRACER_HASH), then stage 8 alone on the
	## rest state, from its pressure each time. The state holds stage 8's
	## inputs as the last substep's solve had them: div, inv_rho, type and
	## p_air are formed by stages 3 to 7 and no later stage writes them,
	## and p_next holds the field of that solve's 39th sweep, which is the
	## rest pressure too (the field one sweep gives is exactly it, which
	## ties the inputs to the solve's). So no scene of this suite rests on
	## an alternating solve any more (read by replay on its six rest
	## states in Task F6: none changes a cell in one sweep), and the rule
	## that a solve ending on the field it began with reads unchanged is
	## held by TestLiquidPressure's jacobi_alternation_leaves_flag_clear
	## alone, on two cells laid by hand. The scene is driven TRACER_REST
	## substeps whatever its verdict, so the readings of stage 8 are
	## taken on that state in any case. Break: set the flag in a sweep
	## that stores what it read (the flags read 1), or a law that moves
	## the rest state off a converged field (cells change in one sweep).
	var built := _scene(SCENE_SINK, true)
	var solver: LiquidTwinSolver = built["solver"]
	var rest := _drive(solver, false, 0, TRACER_REST)
	var s := solver.state
	var rest_hash := solver.state_hash()
	var rest_p := s.p.duplicate()
	var passed := s.p_next.duplicate()
	var one := _solve_from(s, rest_p, passed, 1)
	var two := _solve_from(s, rest_p, passed, 2)
	var full := _solve_from(s, rest_p, passed, LiquidConstants.JACOBI_ITERATIONS)
	var one_p: PackedInt32Array = one["p"]
	var two_p: PackedInt32Array = two["p"]
	var full_p: PackedInt32Array = full["p"]
	var flags: Array[int] = [one["flag"], two["flag"], full["flag"]]
	var cells := 0
	var swing := 0
	for c in range(s.cell_count):
		if one_p[c] != rest_p[c]:
			cells += 1
			swing = maxi(swing, absi(one_p[c] - rest_p[c]))
	var ok := (rest == TRACER_REST and rest_hash == TRACER_HASH and cells == TRACER_SWING_CELLS and swing == TRACER_SWING_Q
		and one_p == passed and two_p == rest_p and full_p == rest_p and flags == [0, 0, 0]
		and LiquidConstants.JACOBI_ITERATIONS == 40)
	var msg := "expected rest at substep %d with hash %d; one sweep from the rest pressure changing %d cells by up to %d quanta, its field the one the last substep's solve passed through; two sweeps and 40 sweeps giving the rest pressure back; the flags [0, 0, 0]; got rest %d, hash %d; one sweep: %d cells, up to %d quanta, the solve's field %s; two sweeps: the rest pressure %s; 40 sweeps: the rest pressure %s; the flags %s" % [
		TRACER_REST, TRACER_HASH, TRACER_SWING_CELLS, TRACER_SWING_Q,
		rest, rest_hash, cells, swing, str(one_p == passed), str(two_p == rest_p), str(full_p == rest_p), str(flags)]
	return H.result("twin_tracer_pool_solve_converged_at_rest", ok, msg)
