class_name TestLiquidScenarios
extends RefCounted
## The acceptance scenarios of the liquids design on the twin, its
## determinism tests and the golden scene (liquids design 2026-11-02,
## sections 3, 8 and 9: T2, T4 and the user-approved scenario set; plan
## Task 16; rulings R42 to R49, R71, R74, R76 and R79). Every scene is the
## whole pipeline: the cell tick with its inputs and passes, the bridge's
## build and apply, the handoff pass and the twin solver's substeps, on
## LiquidTestHelpers.cauldron (the iron vessel full of air at ambient, run
## seed 42), 16x12 unless a test says otherwise. In the 16x12 cauldron the
## rim row is y = 2, the vessel is open from x = 2 to 13 in rows 2 to 6,
## from 3 to 13 in rows 7 and 8, from 5 to 11 in the floor row 9 and at x
## = 8 alone in row 10, the well (8, 10) = 168 over the floor wall; row 0
## and the cells (0, 1) and (15, 1) are sky.
##
## The scenarios: 1, the spigot fills the cauldron and the pool comes to
## rest flat; 2, water laid unevenly on mercury settles and rests layered
## (the design's scenario 2 as poured is unmet, see below), and a level
## layered pool at rest stays at rest; 3, a calm filled pool
## repeats its hash and the solver
## dispatches nothing; 4, a steam bubble trapped at the bottom of the pool
## reaches the surface and joins the atmosphere with its amount and its
## energy; 5, the stream washes grains off the edge of a sand pile and
## they return to powder. Scenario 2 of the design's set as it words it,
## water poured onto mercury, is unmet and has no test: a poured pool
## with a partial top layer does not come to rest under the laws in
## force, and no set of laws was found under which poured pools rest and
## sort (ruling R89, 2026-11-11, plan Task 16b; the record, with the
## mechanisms traced and the probes as a patch, is
## tests/perf/liquids/poured_pools/). What holds is tested: water laid
## on mercury. The golden scene also carries the mirror law of design
## 7.4 at every tick (T2). The determinism tests
## run the golden scene (LiquidTestHelpers.golden_setup) twice, with the
## solver's skip on and off, through a save and load at tick 7 and with
## one carried item of that save left out at a time; the sleep test runs
## a sleeping cell world against one kept all awake; and the golden
## scene's hash is GOLDEN_LIQUIDS, which the GPU solver must reproduce bit
## for bit (plan Tasks 18 to 22). The six scenes' runs also give their
## fill figures, the largest fill of a cell, the largest portion and the
## per-cell particle counts, which the last test pins by replay
## (scenario_figures; ruling R137: figures, not bounds).
##
## Where a hash is taken (ruling R47): at the design's hash point, after
## run_tick and before that tick's substeps. Each test says which loop it
## uses: LiquidTestHelpers.run_to_hash_point (the substeps the tick
## before owes, then the tick), or the same sequence written out around
## LiquidTestHelpers.tick_booked where the books are read at every tick.
## No test here uses LiquidTestHelpers.run, which ends after a tick's
## substeps. "Tick k" below is the tick of index k, and "the hash point
## of tick k" the state after its run_tick. Every assertion is an integer
## equality; a figure derived by hand has its derivation in the test's
## comment, and every other multi-tick figure is "pinned by replay": it
## detects a change of a law and does not prove the number (exact T1, T4).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const KIND_LIQUID := LiquidConstants.KIND_LIQUID
const KIND_GAS := LiquidConstants.KIND_GAS
const KIND_SEDIMENT := LiquidConstants.KIND_SEDIMENT
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_KIND := LiquidConstants.W_KIND
const W_ENERGY := LiquidConstants.W_ENERGY
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const POWDER := CellWorld.OWNER_POWDER
const GAS := CellWorld.OWNER_GAS
const LIQUID := CellWorld.OWNER_LIQUID
## The pour's rate, half a cell a tick (LiquidTestHelpers.POUR_RATE_Q).
const RATE := FixedMath.FRAC_ONE / 2
## The 16x12 cauldron's cells the scenes name (cell = y * 16 + x): the
## well (8, 10), the floor cell over it (8, 9), the air cell over that (8,
## 8) and the golden scene's nozzle cell (8, 2).
const WELL := 168
const OVER_WELL := 152
const ABOVE_POOL := 136
const NOZZLE_CELL := 40
## The floor row and the well's row.
const FLOOR_ROW := 9
const WELL_ROW := 10
## The sand-on-water scene (sand_poured_on_water_settles): the cells laid
## with water at tick 0, the floor row (5, 9) to (11, 9) and the well; the
## tick the sand is painted; the run's length; and, pinned by replay (the
## liquids plan's Task 24b, under the flat settle law), the tick from
## whose hash point the sand rests as powder in the well.
const SAND_POOL: Array[int] = [149, 150, 151, 152, 153, 154, 155, 168]
const SAND_TICK := 5
const SAND_TICKS := 60
const SAND_DOWN_TICK := 9
## Every figure below that is "pinned by replay" was pinned by replay at
## 2aec37f (the bridge's save and load, over the laws of 5167406, plan
## Task 15b's fix round 1; this task adds no law) and re-taken by replay
## in the settling plan's amendment Task A7 (2026-12-20), on the tree
## with stage 14b in the substep, the sized walk at every apply (the
## settling plan's Task 14) and amendment 1's laws S19 to S25; each was
## taken from the replay's printed figure, the replay run twice and with
## the skip on and off. The figures the settle stage's law reaches were
## taken again, in the same way, under the flat law of settling amendment
## 3 and its lone clause S33 (Task F6, 2026-12-26): the golden hash, the
## skip test's two figures, and scenarios 1, 2, 4 and 5 with the scene
## figures; each such comment gives the first law's figure beside the
## new one.
##
## The golden scene's hash (liquids design 9, T4: the committed golden
## hash of the twin's small full-pipeline scene), pinned by replay at
## 2aec37f: the state_hash of LiquidTestHelpers.golden_scene(), the 16x12
## cauldron with the scenes' spigot on from tick 0 and off from tick 8 in
## the rim row's centre cell, at the hash point of its 20th tick. A
## change means a law changed between the spigot and the hash: the commit
## that changes the pin says which rule and why (T4). Changed in
## amendment 3's Task F6: the settle stage's law is the flat law (S26 to
## S32) and the boundary divides a lone particle (S33); under the
## stage's first law the hash was 7086510944476677214. The scene's
## shape, below, is as it was.
const GOLDEN_LIQUIDS := 1923322754401477564
## The golden scene's shape at that hash point, pinned by replay
## (golden_scene_shape): its live particles and the cells stage 3c of the
## last substep run typed FLUID.
const GOLDEN_LIVE := 78
const GOLDEN_FLUID := 1
## The tick count at which the golden scene, run on, first shows skipped
## substeps (liquids_skip_on_off), and how many, pinned by replay (under
## the flat law; 25 and 11 under the stage's first law).
const SKIP_TICKS := 24
const SKIP_FIRST := 9
## The later tick count the skip test compares at as well.
const SKIP_LATER := 34
## The tick the save tests save at, and the golden scene's live particles
## at that hash point, pinned by replay.
const SAVE_TICK := 7
const SAVE_LIVE := 68
## The tick count liquids_save_load_leaves_out continues its saves to
## (three ticks past the save: an item left out parts the run at once,
## and the suite's time is spared the other ten), and the particles its
## continuation without the bridge's load has inside wall cells after the
## save tick's substeps, pinned by replay.
const LEAVE_TICKS := 10
const WALL_CROSSERS := 22
## Scenario 1: the spigot's last tick and the run's length; and, pinned
## by replay, the tick whose hash point first finds every particle at
## velocity 0 after the spigot stops, the tick before whose hash point
## all twelve substeps were first skipped, as before every later one,
## the substeps the run ran in all, and the state hash at the run's last
## hash point. Under the flat law the pool is asleep two ticks after
## its last velocity and not one: the shares of the tick between move
## amounts and give no velocity (under the stage's first law 27, 28,
## 317 and 4137653548876179716).
const FILL_OFF_TICK := 10
const FILL_TICKS := 50
const FILL_STILL_TICK := 27
const FILL_ASLEEP_FROM := 29
const FILL_RUN := 325
const FILL_HASH := -1863749294845076070
## The laid scenes: the tick of the water's paint. The level row
## (layered_pool_at_rest_stays_at_rest): the run's length and, pinned by
## replay, the tick before whose hash point all twelve substeps were
## first skipped (those of tick LAID_ASLEEP_FROM - 1), as they are before
## every later one, and the state hash at the run's last hash point; both
## were re-pinned under ruling R91 (with a split's half placed forward
## across a border the run parted at tick 0's boundary, where the half of
## the mercury of 524_288 in (10, 9) landed in the floor wall (10, 10),
## and the pins were 20 and -5734499064833242285). The uneven layer of
## scenario 2: the run's length and, pinned by replay, the same tick, the
## hash points at which a particle has a velocity, the most particles
## moving at one, and the state hash at the last hash point (the uneven
## layer's last two are the flat law's; 4 and -1271157183540752830 under
## the stage's first law; its tick and its count of hash points did not
## change, nor the level row's figures).
const LAID_TICK := 10
const LAID_TICKS := 40
const LAID_ASLEEP_FROM := 13
const LAID_HASH := -7436676623539720102
const UNEVEN_TICKS := 60
const UNEVEN_ASLEEP_FROM := 24
const UNEVEN_MOVING_TICKS := 3
const UNEVEN_MOVING_PEAK := 6
const UNEVEN_HASH := -5047284903845069531
## Scenario 3, pinned by replay: the substeps the calm pool runs before
## it sleeps, and the hash it repeats.
const CALM_SUBSTEPS := 2
const CALM_HASH := -3746210572919803112
## Scenario 4: the tick of the steam paint, the amount painted, an eighth
## of a cell (one particle, ruling R79), and its energies (derived in the
## test); and, pinned by replay, the bubble's cell at each hash point at
## which it lives and the state hash at the run's last hash point (the
## hash is the flat law's; 3920360113456724985 under the stage's first
## law; the bubble's cells did not change).
const BUBBLE_TICK := 3
const BUBBLE_AMOUNT := FixedMath.FRAC_ONE / 8
const BUBBLE_ENERGY := 179
const BUBBLE_TICKS := 34
const BUBBLE_CELLS: Array[int] = [WELL, WELL, WELL, OVER_WELL]
const BUBBLE_HASH := -3203256250519142531
## Scenario 4, pinned by replay: the SET_ENERGY edits the applies of ticks
## 3 to 7 send (the test's comment), and the one of them on a cell that
## holds liquid and no gas, as [tick, cell, figure] (under the stage's
## first law 23 edits, every one on a cell holding liquid beside gas).
const BUBBLE_SET_ENERGIES := 16
const BUBBLE_SET_ENERGY_FULL: Array = [[6, 154, 4_804_093]]
## Scenario 5: the pile's cells (10, 9) and (11, 9), the stream's column
## beside them and the cell it lands in, (9, 9); the spigot's last tick
## and the run's length; and, pinned by replay, the run's sediment
## requests as [tick, taker cell, amount] rows, the readback speed of the
## landing cell at the first of them, the most sediment particles alive
## at a hash point, the removes the applies sent (the rests), the tick
## from which all the sand is powder again, and the state hash at the
## run's last hash point.
const PILE_EDGE := 154
const PILE_BACK := 155
const WASH_NOZZLE_X := 9
const WASH_LANDING := 153
const WASH_OFF_TICK := 10
const WASH_TICKS := 40
const WASH_REQUESTS: Array = [
	[6, 153, 17_177], [8, 153, 5913], [8, 168, 17_177], [11, 152, 2931], [11, 153, 6237], [12, 153, 322], [18, 168, 4079],
	[22, 168, 4079],
]
const WASH_FIRST_SPEED := 85_248
const WASH_SEDIMENT_PEAK := 2
## Scenario 5, pinned by replay: the sediment particles counted left of
## the landing cell's column, summed over the hash points. The figures
## after the first request are the flat law's (under the stage's first
## law: seven requests, [8, 153, 5362], [8, 168, 17_177], [11, 152,
## 1045], [11, 153, 5438], [17, 168, 6407] and [19, 168, 6407] after
## the first; 14 downstream, 6 removes, all powder from tick 21, the
## hash 4628153437665416649).
const WASH_DOWNSTREAM := 10
const WASH_REMOVES := 7
const WASH_BACK_TICK := 24
const WASH_HASH := -3325528581958987781
## The sleep test's cauldron: three chunks wide (CellWorld.CHUNK = 8), so
## that a change in an end column of chunks leaves the other end asleep;
## in the 16-wide cauldron's 2x2 chunks every chunk neighbours every
## other, and they wake and sleep together. Its floor row 9 is open from
## x = 6 to 18 over a well at (12, 10); the bubble's cell is (17, 9).
const SLEEP_WIDTH := 3 * CellWorld.CHUNK
const SLEEP_BUBBLE_X := 17
const SLEEP_TICKS := 12
## The sleep test's guard, pinned by replay: the [tick, active chunks]
## rows of the ticks at which the sleeping run's hash changed while fewer
## than all six chunks were active.
const GUARD_ROWS: Array = [[1, 0], [3, 4], [8, 4]]
## The fill figures of the six scenes (scenario_figures), pinned by
## replay: [the largest fill of a cell, the largest portion, the most
## particles in a cell before the boundary's merge, after it, the largest
## live count] over a scene's hash points. The fill's, the bubble's and
## the wash's rows are the flat law's (under the stage's first law
## [1_047_893, 1_047_893, 21, 16, 108], [1_048_576, 1_048_576, 9, 9,
## 65] and [1_048_575, 1_048_575, 23, 16, 112]).
const SCENE_FIGURES_FILL: Array[int] = [1_050_250, 1_050_250, 22, 16, 109]
const SCENE_FIGURES_UNEVEN: Array[int] = [1_048_576, 1_048_576, 4, 4, 76]
const SCENE_FIGURES_LEVEL: Array[int] = [1_048_576, 1_048_576, 4, 4, 76]
const SCENE_FIGURES_CALM: Array[int] = [1_048_576, 1_048_576, 8, 8, 64]
const SCENE_FIGURES_BUBBLE: Array[int] = [1_064_486, 1_064_486, 9, 9, 71]
const SCENE_FIGURES_WASH: Array[int] = [1_087_804, 1_087_804, 21, 16, 114]


## A twin that counts the hashes and the saves asked of it
## (liquids_hash_never_per_tick).
class CountingTwin extends LiquidTwinSolver:
	var hashes := 0
	var saves := 0

	func state_hash() -> int:
		hashes += 1
		return super()

	func save() -> Dictionary:
		saves += 1
		return super()


static func run_tests() -> Array:
	## The six scenes' runs fill `figures` as they go (_note_figures) and
	## the last test reads it (scenario_figures): no scene is run twice.
	var figures := {}
	return [
		_test_run_to_hash_point_owes_substeps(),
		_test_golden_hash(),
		_test_golden_scene_shape(),
		_test_golden_mirror_every_tick(),
		_test_determinism_twice(),
		_test_skip_on_off(),
		_test_hash_never_per_tick(),
		_test_save_load_mid_run(),
		_test_save_load_leaves_out(),
		_test_sleep_vacuity(),
		_test_scenario_1_spigot_fill_rests(figures),
		_test_scenario_2_water_laid_on_mercury(figures),
		_test_layered_pool_at_rest_stays_at_rest(figures),
		_test_scenario_3_sealed_pool_repeats(figures),
		_test_scenario_4_bubble_to_atmosphere(figures),
		_test_scenario_5_stream_washes_sand(figures),
		_test_sand_poured_on_water_settles(),
		_test_scenario_figures(figures),
	]


static func _note_figures(figures: Dictionary, scene: String, t: CellTick) -> void:
	## Takes one hash point of a scene's run into the suite's figures
	## (ruling R137 of the plan's ledger: the fill figures of the
	## acceptance scenes pinned, so that a law change that moves them is
	## seen): figures[scene] holds the run's maxima as
	## LiquidScenarios96.note_figures keeps them for the 96x72 scenes, the
	## readback the tick's build consumed and the twin's state at the hash
	## point.
	if not figures.has(scene):
		figures[scene] = LiquidScenarios96.figures()
	LiquidScenarios96.note_figures(figures[scene], t, _twin(t).state, 0, 0)


static func _twin(t: CellTick) -> LiquidTwinSolver:
	## The tick's solver as the twin the cauldron attached.
	return t.solver as LiquidTwinSolver


static func _paint(tick: int, cell: int, sub: int, amount: int, own: int) -> Dictionary:
	## One paint event as apply_inputs takes it.
	return {"tick": tick, "type": "paint", "cell": cell, "substance": sub, "amount": amount, "owner": own}


static func _handed(t: CellTick) -> int:
	## The rate of the spigot event the tick's apply handed the solver, 0
	## when it handed the spigot off: read from the twin's spigot state.
	var spigot := _twin(t).state.spigot
	var on: bool = spigot["on"]
	return int(spigot["rate_q"]) if on else 0


static func _live_of_kind(t: CellTick, kind: int) -> int:
	## The twin's live particles (amount above 0) of the kind.
	var s := _twin(t).state
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) > 0 and s.particle(i, W_KIND) == kind:
			n += 1
	return n


static func _moving(t: CellTick) -> int:
	## The twin's live particles whose velocity is not (0, 0).
	var s := _twin(t).state
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) > 0 and (s.particle(i, W_VEL_X) != 0 or s.particle(i, W_VEL_Y) != 0):
			n += 1
	return n


static func _twin_amount(t: CellTick, sub: int) -> int:
	## FRAC: the summed amount of the twin's particles of the substance.
	var s := _twin(t).state
	var total := 0
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_SUBSTANCE) == sub:
			total += s.particle(i, W_AMOUNT)
	return total


static func _fluid_cells(t: CellTick) -> int:
	## The cells the last substep run typed TYPE_FLUID (stage 3c: fill_all
	## at half a cell or more) in the grid.
	var s := _twin(t).state
	var n := 0
	for c in range(s.cell_count):
		if s.type[c] == LiquidConstants.TYPE_FLUID:
			n += 1
	return n


static func _sky_out(t: CellTick) -> int:
	## What the tick's build let leave by the sky on the solver's side
	## (ruling R76): the ledger's sky figures summed over the substances,
	## plus its energy figure, so 0 says nothing left.
	var ledger := t.bridge.ledger
	var total := ledger.sky_energy_out
	for sub: int in ledger.sky_out:
		total += int(ledger.sky_out[sub])
	return total


static func _requests_of_kind(w: CellWorld, kind: int) -> Array:
	## The tick's spawn requests of the kind as [cell, substance, amount,
	## energy] rows, in the list's order.
	var rows := []
	for r: Dictionary in w.spawn_requests:
		if int(r["kind"]) == kind:
			rows.append([int(r["cell"]), int(r["substance"]), int(r["amount"]), int(r["energy"])])
	return rows


static func _owned(w: CellWorld, sub: int, own: int) -> int:
	## FRAC: the amount of sub the world holds undissolved under the owner.
	var total := 0
	for i in range(w.cell_count * CellWorld.SLOTS):
		if w.amount[i] > 0 and w.substance[i] == sub and w.owner[i] == own and w.solvent[i] == -1:
			total += w.amount[i]
	return total


static func _lay_full(t: CellTick, x: int, y: int) -> void:
	## A full cell of water at rest for the cell (x, y) of a cauldron, laid
	## in its twin as the cell tick suite lays its pools: eight particles of
	## ONE / 8 at velocity 0, each with its ambient energy 600_064 (4_800_512
	## / 8), on the cell's grid of four columns and two rows (particle k at
	## the cell's corner plus (2 * (k % 4) + 1) / 8 of a cell across and (2 *
	## (k / 4) + 1) / 4 of a cell down), and the cell's air removed, the cell
	## left empty at energy 0 until the first tick's build enters the water.
	var cell := t.world.idx(x, y)
	t.world.amount[cell * CellWorld.SLOTS] = 0
	t.world.compact(cell)
	t.world.set_ambient(cell, t.props)
	for k in range(8):
		L.add(_twin(t).state, x * POS_ONE + POS_ONE * (2 * (k % 4) + 1) / 8, y * POS_ONE + POS_ONE * (2 * (k / 4) + 1) / 4,
			0, 0, H.WATER, KIND_LIQUID, ONE / 8, t.world.ambient_energy_of(ONE / 8, H.WATER, t.props))


static func calm_pool(width: int) -> CellTick:
	## The calm filled pool: a width by 12 cauldron whose floor row and well
	## (every open cell of rows 9 and 10) are laid full of water at rest
	## (_lay_full), wall to wall: eight cells and 64 particles at width 16
	## ((5 to 11, 9) and the well (8, 10)), fourteen cells and 112 particles
	## at width 24 ((6 to 18, 9) and the well (12, 10)). The pressure starts
	## at 0. Not private: the GPU parity test of the stages
	## (tests/integration/liquids/test_liquid_parity_stages.gd) builds this
	## suite's bubble scene on it.
	var t := L.cauldron(width, 12)
	for y in range(FLOOR_ROW, WELL_ROW + 1):
		for x in range(width):
			if t.world.mask[t.world.idx(x, y)] == CellWorld.MASK_OPEN:
				_lay_full(t, x, y)
	return t


static func _hashes(t: CellTick, ticks: int) -> Array[int]:
	## Runs `ticks` ticks by the sequence of run_to_hash_point and returns
	## the state hash at each hash point.
	var hashes: Array[int] = []
	for _i in range(ticks):
		L.run_to_hash_point(t, 1)
		hashes.append(t.state_hash())
	return hashes


static func _in_walls(t: CellTick) -> int:
	## The twin's live particles whose cell is a wall of the world.
	var s := _twin(t).state
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) > 0 and t.world.mask[s.cell_of_particle(i)] == CellWorld.MASK_WALL:
			n += 1
	return n


static func _test_run_to_hash_point_owes_substeps() -> Dictionary:
	## Ruling R47: run_to_hash_point(t, n) runs n ticks and stops at the
	## last one's hash point; before every tick but a scene's first it runs
	## the substeps the tick before owes. The golden scene's setup, three
	## ticks, four ways. (a) The helper, run_to_hash_point(a, 3). (b) The
	## sequence by hand: run_tick, run_substeps, run_tick, run_substeps,
	## run_tick. (c) The helper in two calls, 1 then 2. (d) The sandbox's
	## loop, LiquidTestHelpers.run(d, 3): tick then substeps, three times.
	## a, b and c are at one state: equal hashes, tick_index 3 and 24
	## substeps run, the twelve of tick 0 and of tick 1 (the spigot is on,
	## so the driver runs every substep), tick 2's not run. d has run 36 and
	## hashes otherwise: it is past the hash point. A call of 0 ticks runs
	## nothing: the fresh scene's hash, tick_index 0. Break: run the
	## substeps after each tick instead of before the next (a reads 36 and
	## d's hash), or owe none on a later call (c reads 12 substeps and
	## another hash).
	var a := L.golden_setup()
	var fresh := a.state_hash()
	L.run_to_hash_point(a, 0)
	var idle: Array[int] = [a.tick_index, _twin(a).substeps_run(), 1 if a.state_hash() == fresh else 0]
	L.run_to_hash_point(a, 3)
	var b := L.golden_setup()
	b.run_tick()
	b.run_substeps()
	b.run_tick()
	b.run_substeps()
	b.run_tick()
	var c := L.golden_setup()
	L.run_to_hash_point(c, 1)
	L.run_to_hash_point(c, 2)
	var d := L.golden_setup()
	L.run(d, 3)
	var rows := [[a.tick_index, _twin(a).substeps_run()], [b.tick_index, _twin(b).substeps_run()],
		[c.tick_index, _twin(c).substeps_run()], [d.tick_index, _twin(d).substeps_run()]]
	var expected := [[3, 2 * SUBSTEPS], [3, 2 * SUBSTEPS], [3, 2 * SUBSTEPS], [3, 3 * SUBSTEPS]]
	var ok := (idle == [0, 0, 1] and rows == expected and a.state_hash() == b.state_hash() and a.state_hash() == c.state_hash()
		and a.state_hash() != d.state_hash() and a.state_hash() != fresh)
	var msg := ("expected [tick_index, substeps run, the fresh hash kept] = [0, 0, 1] after a call of 0 ticks, the rows "
		+ "[tick_index, substeps run] of the helper, the hand sequence, the helper in two calls and the sandbox's loop = %s, "
		+ "the first three at one hash, unlike the fresh scene's and the loop's; got %s, %s, hashes %d, %d, %d, the loop's %d, "
		+ "the fresh scene's %d") % [str(expected), str(idle), str(rows), a.state_hash(), b.state_hash(), c.state_hash(),
			d.state_hash(), fresh]
	return H.result("run_to_hash_point_owes_substeps", ok, msg)


static func _test_golden_hash() -> Dictionary:
	## T4's golden scene of the liquids design (section 9; ruling R47):
	## LiquidTestHelpers.golden_scene(), the 16x12 cauldron with the scenes'
	## spigot on from tick 0 and off from tick 8 in the rim row's centre
	## cell, at the hash point of its 20th tick: tick_index 20, the substeps
	## of ticks 0 to 18 accounted for (run or skipped: 19 * 12 = 228) and
	## those of tick 19 not, and state_hash() == GOLDEN_LIQUIDS (pinned by
	## replay, see the constant). The hash is CellTick.state_hash, the cell
	## world's folded with the twin's (P7). A failure here says a law
	## changed; re-pin only with the rule and the reason in the commit.
	## Uses run_to_hash_point, inside the helper.
	var t := L.golden_scene()
	var twin := _twin(t)
	var h := t.state_hash()
	var accounted := twin.substeps_run() + twin.substeps_skipped()
	var ok := h == GOLDEN_LIQUIDS and t.tick_index == L.GOLDEN_TICKS and accounted == (L.GOLDEN_TICKS - 1) * SUBSTEPS
	var msg := "expected the pinned hash %d at tick_index 20 with 228 substeps accounted for; got %d at tick_index %d with %d" % [
		GOLDEN_LIQUIDS, h, t.tick_index, accounted]
	return H.result("liquids_golden_hash", ok, msg)


static func _test_golden_scene_shape() -> Dictionary:
	## What makes the golden scene a test of the pipeline and not an empty
	## run: its facts at the 20 hash points, read with the T2 identity at
	## every tick (the sequence of run_to_hash_point written out around
	## LiquidTestHelpers.tick_booked). Derived by hand. The nozzle's cell
	## (8, 2) = 40 is open air, never reached by the pool, so the room the
	## spigot delivers into (ruling R74) is the cell less the stream's own
	## tail: ONE at tick 0, and at ticks 1 to 7 ONE less what the last five
	## substeps of the tick before spawned, 43_691 + 43_691 + 43_690 +
	## 43_691 + 43_691 = 218_454 (substeps 7 to 11 of the schedule 43_690,
	## 43_691, 43_691 repeated; a particle born at the cell's centre moves
	## (65_536 + 3276 j) / 12 in its j-th substep, 31_401 in five and
	## 38_501 in six against the 32_768 to the cell's edge, so those of the
	## last five substeps are still in the cell): 830_122. Each is above
	## the setting's 524_288, so R74 cuts no tick: the eight applies of
	## ticks 0 to 7 hand 524_288 and those of ticks 8 to 19 hand the spigot
	## off, the solver spawns each figure whole, booked by the next tick's
	## build as spigot_in (0 at tick 0, 524_288 at ticks 1 to 8, 0 after),
	## and the scene holds 8 * 524_288 = 4_194_304 = 4 * ONE of water, in
	## the world and in the twin alike, with nothing handed. The liquid
	## reaches no sky cell: the ledger's sky figures are 0 at every tick,
	## for every substance and for the energy. The books hold at each of
	## the 20 ticks. Pinned by replay: GOLDEN_LIVE live particles at the
	## last hash point (the spigot spawned 8 * 12 = 96; the boundary's merge
	## mends the stream's fragments where a cell passes 16) and
	## GOLDEN_FLUID cells typed FLUID by the last substep run (the well and
	## the floor cells that reach half a cell; the rest of the four cells
	## lies as a film under half a cell on the floor row); and the run ends
	## at GOLDEN_LIQUIDS, so these are the golden scene's facts. Break: a
	## spigot that books its rate at the input (spigot_in a tick early), a
	## rate cut where the room allows it (a handed figure under 524_288), or
	## a merge that drops matter (the twin's water under 4 * ONE).
	var t := L.golden_setup()
	var books := PackedStringArray()
	var point := L.hash_point(t)
	var handed: Array[int] = []
	var booked: Array[int] = []
	var rooms: Array[int] = []
	var sky := 0
	for tick in range(L.GOLDEN_TICKS):
		if tick > 0:
			t.run_substeps()
		point = L.tick_booked(t, point, books)
		handed.append(_handed(t))
		booked.append(int(t.bridge.ledger.spigot_in.get(H.WATER, 0)))
		rooms.append(t.world.room(NOZZLE_CELL))
		sky += _sky_out(t)
	var want_handed: Array[int] = []
	var want_booked: Array[int] = []
	for tick in range(L.GOLDEN_TICKS):
		want_handed.append(RATE if tick < L.GOLDEN_OFF_TICK else 0)
		want_booked.append(RATE if tick >= 1 and tick <= L.GOLDEN_OFF_TICK else 0)
	var want_rooms: Array[int] = [ONE, 830_122, 830_122, 830_122, 830_122, 830_122, 830_122, 830_122]
	var totals: Array[int] = [H.total_amount(t.world, H.WATER), _twin_amount(t, H.WATER), t.bridge.ledger.handed.size()]
	var shape: Array[int] = [_twin(t).live_count(), _fluid_cells(t)]
	var ok := (handed == want_handed and booked == want_booked and rooms.slice(0, L.GOLDEN_OFF_TICK) == want_rooms and sky == 0
		and totals == [4 * ONE, 4 * ONE, 0] and books.is_empty() and shape == [GOLDEN_LIVE, GOLDEN_FLUID]
		and t.state_hash() == GOLDEN_LIQUIDS and GOLDEN_LIVE > 0 and GOLDEN_FLUID > 0)
	var msg := ("expected the rates handed at ticks 0 to 19 = %s, spigot_in at each = %s, the nozzle cell's room at ticks 0 to 7 "
		+ "= %s, nothing by the sky, [the world's water, the twin's, handed keys] = [%d, %d, 0], the books ok, [live, FLUID "
		+ "cells] = [%d, %d] and the hash %d; got handed %s, booked %s, rooms %s, sky %d, totals %s, books %s, shape %s, hash "
		+ "%d") % [str(want_handed), str(want_booked), str(want_rooms), 4 * ONE, 4 * ONE, GOLDEN_LIVE, GOLDEN_FLUID,
			GOLDEN_LIQUIDS, str(handed), str(booked), str(rooms), sky, str(totals), str(books), str(shape), t.state_hash()]
	return H.result("golden_scene_shape", ok, msg)


static func _test_golden_mirror_every_tick() -> Dictionary:
	## T2's second ledger (design 3 and 7.4): the mirror law after the
	## apply of every tick of the golden scene. At a hash point the
	## solver's particles are the cell world's OWNER_LIQUID portions plus
	## the tick's spawn requests, cell for cell and substance for
	## substance, and their energies sum per cell to the liquid's share of
	## the cell's energy (CellWorld.liquid_energy_share, the figure the
	## apply's SET_ENERGY sends) plus the requests' energies: the law as
	## LiquidTestHelpers.mirror_off reads it on the twin, with the
	## world's side by the reader the bridge suite's mirror test uses
	## (liquid_portions). The golden scene (golden_setup), each of its 20
	## ticks run to its hash point (run_to_hash_point) and read there: the
	## law holds in every cell at every one of the 20. The golden scene
	## raises no spawn request (0 of its 20 ticks: the spigot emits inside
	## the solver), so here the law's request half is read over nothing;
	## scenario_2_water_laid_on_mercury, scenario_4_bubble_to_atmosphere
	## and scenario_5_stream_washes_sand read the law at every tick of
	## scenes where requests stand (the paints', the trap's, the erosions'
	## and the hand-off's). The guard against a
	## vacuous pass: the twin holds live particles at 19 of the 20 hash
	## points (tick 0's apply hands the spigot its first setting and the
	## stream starts in tick 0's substeps), GOLDEN_LIVE at the last, and
	## the last hash is GOLDEN_LIQUIDS. Pins existing behaviour. Break:
	## let the apply's SET_ENERGY store one quantum more (a cell's
	## particles then sum to more than the liquid's share), or add the
	## merge's slots to the world at half their amount.
	var t := L.golden_setup()
	var off := PackedStringArray()
	var with_liquid := 0
	var with_requests := 0
	for tick in range(L.GOLDEN_TICKS):
		L.run_to_hash_point(t, 1)
		var m := L.mirror_off(t)
		if m != "":
			off.append("tick %d: %s" % [tick, m])
		if _twin(t).live_count() > 0:
			with_liquid += 1
		if not t.world.spawn_requests.is_empty():
			with_requests += 1
	var ok := (off.is_empty() and with_liquid == L.GOLDEN_TICKS - 1 and with_requests == 0 and _twin(t).live_count() == GOLDEN_LIVE
		and t.state_hash() == GOLDEN_LIQUIDS)
	var msg := ("expected the mirror law to hold at each of the %d hash points, live particles at %d of them, a request at "
		+ "none, %d live at the last and the hash %d; got off %s, with liquid %d, with requests %d, live %d, hash %d") % [
			L.GOLDEN_TICKS, L.GOLDEN_TICKS - 1, GOLDEN_LIVE, GOLDEN_LIQUIDS, str(off), with_liquid, with_requests,
			_twin(t).live_count(), t.state_hash()]
	return H.result("liquids_golden_mirror_every_tick", ok, msg)


static func _test_determinism_twice() -> Dictionary:
	## T4: the golden scene run twice gives the same state hash at every one
	## of its 20 hash points (_hashes: the sequence of run_to_hash_point),
	## and the last is GOLDEN_LIQUIDS. The run is not still: the 20 hashes
	## of a run are 20 different values. The tick reads no clock and no
	## engine random source, and the solver draws from FixedMath.hash32 on
	## the run seed, the tick, the substep and the particle's rank alone
	## (P2). Break: draw the spigot's spread or a spawn's position from an
	## engine random source, or read wall time in a stage.
	var first := _hashes(L.golden_setup(), L.GOLDEN_TICKS)
	var second := _hashes(L.golden_setup(), L.GOLDEN_TICKS)
	var distinct := {}
	for h in first:
		distinct[h] = true
	var ok := first == second and first.size() == L.GOLDEN_TICKS and distinct.size() == L.GOLDEN_TICKS and first[-1] == GOLDEN_LIQUIDS
	var msg := "expected two runs' 20 hashes equal, 20 different values, the last %d; got %s and %s (%d different)" % [
		GOLDEN_LIQUIDS, str(first), str(second), distinct.size()]
	return H.result("liquids_determinism_twice", ok, msg)


static func _test_hash_never_per_tick() -> Dictionary:
	## Liquids design 8, P7: the solver's hash is "computed from a readback
	## only when asked (determinism tests, saves, the probe), never per
	## tick". The 16x12 cauldron with its twin replaced by a CountingTwin
	## set up alike (the same grid, substances and run seed), the scenes'
	## spigot on from tick 0 and off from tick 6 at the golden nozzle's
	## column, and ten ticks of the sandbox's loop (LiquidTestHelpers.run:
	## run_tick, then the tick's twelve substeps). Through them the twin is
	## asked for no hash and no save: [hashes, saves] = [0, 0], with liquid
	## in the twin (live above 0: the ticks did run it). Then one
	## CellTick.state_hash, which folds the solver's: the twin's count is 1,
	## so the count sees a call. Break: hash the solver in run_tick or in
	## the bridge's build or apply ([10, 0]), or save it there.
	var t := L.cauldron(16, 12)
	var counting := CountingTwin.new()
	counting.setup(16, 12, t.props, t.run_seed)
	t.solver = counting
	t.apply_inputs([L.pour(0, NOZZLE_CELL % 16, true), L.pour(6, NOZZLE_CELL % 16, false)])
	L.run(t, 10)
	var during: Array[int] = [counting.hashes, counting.saves]
	var live := counting.state.live
	t.state_hash()
	var after := counting.hashes
	var ok := during == [0, 0] and live > 0 and after == 1
	var msg := "expected [hashes, saves] = [0, 0] over ten ticks with liquid in the twin, then 1 hash after one state_hash; got %s, live %d, then %d" % [
		str(during), live, after]
	return H.result("liquids_hash_never_per_tick", ok, msg)


static func _test_skip_on_off() -> Dictionary:
	## Exact P5 for the solver's skip (liquids design 6.4, 8): the golden
	## scene run with LiquidTwinSolver.skip_enabled false, every substep
	## run whatever the verdict, hashes as the run that skips, at the
	## golden scene's hash point and past it. The skip does not fire within
	## the golden scene's 20 ticks (the spigot is on to tick 7 and the pool
	## is still moving at tick 19: both runs have run 19 * 12 = 228
	## substeps and skipped none), so both are run on (ruling R49) to
	## SKIP_TICKS ticks, pinned by replay as the first tick count at which
	## the skipping run has skipped a substep (none one tick earlier):
	## SKIP_FIRST of the substeps of tick SKIP_TICKS - 2, the pool's first
	## rest (24 ticks and 9 substeps under the flat law of amendment 3;
	## 25 and 11 under the stage's first law). Then to SKIP_LATER = 34 ticks, through whole skipped ticks
	## while the cell world under the sleeping pool still changes (the
	## air's levelling and the energy's, with SET_ENERGY edits to a solver
	## that stays asleep): the skipping run has skipped SKIP_FIRST + 12 *
	## (34 - SKIP_TICKS) substeps by then, every one of them a substep the
	## other run ran, and the two hash alike at all four tick counts, 20,
	## SKIP_TICKS - 1, SKIP_TICKS and 34. That the state went on changing
	## through the whole skipped ticks is asserted too (Task 16's review,
	## minor 3): the skipping run's hash at 34 ticks differs from its hash
	## at SKIP_TICKS. The vacuity guard: the skipping
	## run's counter is above 0 where the hashes are compared, and the
	## other run's is 0 with (ticks - 1) * 12 substeps run. Break: read
	## every substep's verdict as clear (the skipping run rests while the
	## pool still moves and parts from the other), or hand the held
	## readback back after an energy edit (the build of a skipped tick
	## then enters the energies of before the edit). run_to_hash_point
	## throughout.
	var a := L.golden_setup()
	var b := L.golden_setup()
	_twin(b).skip_enabled = false
	var counts: Array[int] = [L.GOLDEN_TICKS, SKIP_TICKS - 1, SKIP_TICKS, SKIP_LATER]
	var rows := []
	var same := []
	var seen: Array[int] = []
	for n in counts:
		L.run_to_hash_point(a, n - a.tick_index)
		L.run_to_hash_point(b, n - b.tick_index)
		rows.append([_twin(a).substeps_run(), _twin(a).substeps_skipped(), _twin(b).substeps_run(), _twin(b).substeps_skipped()])
		same.append(a.state_hash() == b.state_hash())
		seen.append(a.state_hash())
	var later_skipped := SKIP_FIRST + SUBSTEPS * (SKIP_LATER - SKIP_TICKS)
	var expected := [
		[(L.GOLDEN_TICKS - 1) * SUBSTEPS, 0, (L.GOLDEN_TICKS - 1) * SUBSTEPS, 0],
		[(SKIP_TICKS - 2) * SUBSTEPS, 0, (SKIP_TICKS - 2) * SUBSTEPS, 0],
		[(SKIP_TICKS - 1) * SUBSTEPS - SKIP_FIRST, SKIP_FIRST, (SKIP_TICKS - 1) * SUBSTEPS, 0],
		[(SKIP_LATER - 1) * SUBSTEPS - later_skipped, later_skipped, (SKIP_LATER - 1) * SUBSTEPS, 0],
	]
	var ok := (rows == expected and same == [true, true, true, true] and SKIP_FIRST > 0 and SKIP_TICKS > L.GOLDEN_TICKS
		and seen[3] != seen[2])
	var msg := ("expected the rows [run, skipped] of the skipping run and of the run with the skip off at %s ticks = %s, the two "
		+ "hashes equal at each, and the skipping run's hash at %d ticks another than at %d; got %s, equal %s (hashes %d and %d "
		+ "at the end, %d at %d ticks)") % [
			str(counts), str(expected), SKIP_LATER, SKIP_TICKS, str(rows), str(same), a.state_hash(), b.state_hash(), seen[2], SKIP_TICKS]
	return H.result("liquids_skip_on_off", ok, msg)


static func _test_save_load_mid_run() -> Dictionary:
	## Exact P6 and liquids design 8 for the whole pipeline (rulings R46,
	## R47 and R49): a save at tick 7 continued to tick 20 equals the
	## uninterrupted run. The golden scene run to the hash point with
	## tick_index 7 (run_to_hash_point): the spigot is on (the off event of
	## tick 8 is still queued, the setting pending_spigot is on) and the
	## stream is in flight, SAVE_LIVE live particles (pinned by replay).
	## The save is the world's copy, the solver's save and the bridge's;
	## the continuation (LiquidTestHelpers.loaded) is a new world, vessel, tick, twin and
	## bridge given them and the tick's scalars. It hashes as the save at
	## the load, and after 13 more ticks, at tick_index 20, as the run that
	## went on uninterrupted (the saved tick itself, run on by the same
	## call: taking a save changes nothing), which is the golden scene:
	## GOLDEN_LIQUIDS. Not vacuous: liquids_save_load_leaves_out continues
	## the same save with one item left out at a time, each to another
	## hash. Break: keep a carry or a draw's state in a stage instead of
	## the particle buffer, hash or save the solver after a substep (the
	## flows in flight are in neither), or leave the tick index out of the
	## solver's save (the spigot's spread draws another stream).
	var part := L.golden_setup()
	L.run_to_hash_point(part, SAVE_TICK)
	var saved_hash := part.state_hash()
	var in_flight: Array[int] = [_twin(part).live_count(), 1 if bool(part.pending_spigot["on"]) else 0, part.pending.size(),
		part.bridge.carried_over.size()]
	var c := L.loaded(part)
	var loaded_hash := c.state_hash()
	L.run_to_hash_point(part, L.GOLDEN_TICKS - SAVE_TICK)
	L.run_to_hash_point(c, L.GOLDEN_TICKS - SAVE_TICK)
	var ok := (in_flight == [SAVE_LIVE, 1, 1, 0] and SAVE_LIVE > 0 and loaded_hash == saved_hash
		and c.state_hash() == part.state_hash() and c.tick_index == L.GOLDEN_TICKS and part.state_hash() == GOLDEN_LIQUIDS
		and saved_hash != GOLDEN_LIQUIDS)
	var msg := ("expected at the save [live, the setting on, events queued, carried rows] = [%d, 1, 1, 0], the load hashing as "
		+ "the save, and the continuation at tick_index 20 hashing as the uninterrupted run, %d; got %s, saved %d loaded %d, "
		+ "the continuation %d at tick_index %d against %d") % [
			SAVE_LIVE, GOLDEN_LIQUIDS, str(in_flight), saved_hash, loaded_hash, c.state_hash(), c.tick_index, part.state_hash()]
	return H.result("liquids_save_load_mid_run", ok, msg)


static func _test_save_load_leaves_out() -> Dictionary:
	## The save of liquids_save_load_mid_run is not vacuous: each item the
	## loader carries is state. The golden scene saved at tick 7 and
	## continued to tick_index LEAVE_TICKS = 10 (run_to_hash_point) five
	## ways (LiquidTestHelpers.loaded): whole, and with one item left out. Each row is [1
	## when the end hash is the uninterrupted run's at that tick count,
	## the world's water at the end]. Whole: the uninterrupted run's hash
	## and its 8 * 524_288 = 4_194_304. Without
	## pending_spigot the new tick's setting is off: the solver's save
	## still holds tick 6's event, so tick 6's substeps spawn, but tick 7's
	## apply hands the spigot off and one tick's delivery is missing, 7 *
	## 524_288 = 3_670_016. Without the events not yet due the off event of
	## tick 8 is lost and the spigot stays on: the builds to tick 9 have
	## entered what ticks 0 to 8 spawned, 9 * 524_288 = 4_718_592 (the
	## pool is nowhere near the nozzle: no tick is cut). Without the
	## solver's load the new solver holds no particle and its spigot is
	## off: tick 6's substeps spawn nothing, tick 7's build finds an empty
	## merge and drops the world's water, and what remains is the one tick
	## the setting still delivers, tick 7's 524_288. Without the bridge's
	## load no obstacle mask is uploaded to the new solver before the save
	## tick's substeps: the water is all there, 4_194_304, at another hash,
	## and the third figure tells why: after the continuation's first twelve
	## substeps (tick 6's) WALL_CROSSERS of its particles (pinned by
	## replay) are inside wall cells, where every other load's has none.
	## The uninterrupted run is the saved tick itself, run on to the same
	## tick count. Break: a loader that needs none of these (an item that
	## is not state would leave its row at the uninterrupted hash).
	var part := L.golden_setup()
	L.run_to_hash_point(part, SAVE_TICK)
	var cases: Array[String] = ["", "pending_spigot", "pending", "solver", "bridge"]
	var ends: Array[int] = []
	var waters: Array[int] = []
	var crossers: Array[int] = []
	var ticks: Array[int] = []
	for leave_out in cases:
		var c := L.loaded(part, leave_out)
		c.run_substeps()
		crossers.append(_in_walls(c))
		c.run_tick()
		L.run_to_hash_point(c, LEAVE_TICKS - SAVE_TICK - 1)
		ends.append(c.state_hash())
		waters.append(H.total_amount(c.world, H.WATER))
		ticks.append(c.tick_index)
	L.run_to_hash_point(part, LEAVE_TICKS - SAVE_TICK)
	var whole := part.state_hash()
	var same: Array[int] = []
	for h in ends:
		same.append(1 if h == whole else 0)
	var want_waters: Array[int] = [8 * RATE, 7 * RATE, 9 * RATE, RATE, 8 * RATE]
	var ok := (same == [1, 0, 0, 0, 0] and waters == want_waters and crossers == [0, 0, 0, 0, WALL_CROSSERS] and WALL_CROSSERS > 0
		and ticks == [LEAVE_TICKS, LEAVE_TICKS, LEAVE_TICKS, LEAVE_TICKS, LEAVE_TICKS] and part.tick_index == LEAVE_TICKS)
	var msg := ("expected for the loads %s [the end hash is the uninterrupted run's] = [1, 0, 0, 0, 0], the world's water %s, "
		+ "the particles inside walls after the save tick's substeps [0, 0, 0, 0, %d], each at tick_index 10; got %s, %s, %s, "
		+ "tick_index %s, ends %s against the uninterrupted run's %d") % [
			str(cases), str(want_waters), WALL_CROSSERS, str(same), str(waters), str(crossers), str(ticks), str(ends), whole]
	return H.result("liquids_save_load_leaves_out", ok, msg)


static func _sleep_scene() -> CellTick:
	## The sleep test's scene: the calm filled pool on the 24x12 cauldron
	## (calm_pool(SLEEP_WIDTH): fourteen cells of water at rest, 112
	## particles) with one paint event, steam ONE / 8 as gas into the floor
	## cell (17, 9) at tick 3, in the right-hand column of chunks: the gas
	## pass traps it in that tick (the cell is closed) and the bubble rises
	## into the air over the pool and converts.
	var t := calm_pool(SLEEP_WIDTH)
	t.apply_inputs([_paint(BUBBLE_TICK, t.world.idx(SLEEP_BUBBLE_X, FLOOR_ROW), H.STEAM, BUBBLE_AMOUNT, GAS)])
	return t


static func _test_sleep_vacuity() -> Dictionary:
	## Exact P5 for the cell world's chunk sleeping with a solver attached,
	## the guard pattern of tick_sleep_exact: the scene run with
	## sleep.mark_all() before every tick (every chunk visited by every
	## pass) hashes as the run that lets chunks sleep, at each of its 12
	## hash points (the sequence of run_to_hash_point, written out for the
	## mark). The scene (_sleep_scene) is on a 24x12 cauldron, three chunks
	## wide: in the 16x12 cauldron's 2x2 chunks every chunk neighbours
	## every other, so they are all awake or all asleep together. The
	## vacuity guard (CellTestHelpers.slept_while_changing): the sleeping
	## run has ticks at which the state hash changed while fewer than all
	## six chunks were active, so it slept somewhere while the pool moved
	## elsewhere. Pinned by replay, the rows [tick, active chunks] of those
	## ticks, GUARD_ROWS: tick 1 with none active (tick 0's substeps
	## settled the pressure under a world already asleep), then the ticks
	## from the bubble's paint on with four of six active, the bubble's
	## column of chunks and its neighbour awake and the far column asleep.
	## The run kept all awake has six active at every tick. The liquid
	## reaches no sky cell; the steam leaves as atmosphere, by the gas
	## pass. Break: an input that changes a cell without marking it (the
	## paint lands in a world asleep, no pass visits its chunk and the
	## steam is not trapped in its tick), or a changed chunk that wakes
	## itself alone and not its neighbours. The marks of the build, of the
	## trap and of the credited escape are each covered in this scene by a
	## mark beside them; bridge_build_marks_changed_cells holds the
	## build's.
	var a := _sleep_scene()
	var b := _sleep_scene()
	var first: Array[int] = []
	var second: Array[int] = []
	var guard := []
	var awake := 0
	var prev := a.state_hash()
	for tick in range(SLEEP_TICKS):
		if tick > 0:
			a.run_substeps()
			b.run_substeps()
		a.run_tick()
		b.sleep.mark_all()
		b.run_tick()
		var h := a.state_hash()
		if H.slept_while_changing(a.sleep, prev, h):
			guard.append([tick, a.sleep.active_count()])
		prev = h
		first.append(h)
		second.append(b.state_hash())
		if b.sleep.active_count() == b.sleep.chunk_count:
			awake += 1
	var ok := (first == second and guard == GUARD_ROWS and not GUARD_ROWS.is_empty() and awake == SLEEP_TICKS
		and a.sleep.chunk_count == 6 and first[0] != first[-1])
	var msg := ("expected the sleeping run's 12 hashes equal to the all-awake run's, the rows [tick, active chunks] of the ticks "
		+ "whose hash changed with fewer than all 6 chunks active = %s, and the other run all awake at 12 ticks; got %s and "
		+ "%s, rows %s, all awake at %d ticks of %d chunks") % [
			str(GUARD_ROWS), str(first), str(second), str(guard), awake, a.sleep.chunk_count]
	return H.result("liquids_sleep_vacuity", ok, msg)


static func _test_scenario_1_spigot_fill_rests(figures: Dictionary) -> Dictionary:
	## Scenario 1 of the design's set, reduced for the suite: the spigot
	## fills the empty cauldron for 10 ticks and stops, and within 40 more
	## ticks the pool is at rest, flat, with no gas in the solver. The
	## 16x12 cauldron with the scenes' spigot, the golden scene's (half a
	## cell a tick from the rim row's centre cell, aimed down at a cell a
	## tick), on from tick 0 and off from tick 10, run for 50 ticks with
	## the T2 identity read at every hash point (the sequence of
	## run_to_hash_point written out around tick_booked). Derived: the
	## nozzle's cell is open air, so ruling R74 cuts no tick (see
	## golden_scene_shape): the ten applies hand 524_288 each and the scene
	## holds 10 * 524_288 = 5_242_880 of water, five cells, in the world
	## and in the twin; it reaches no sky cell (the sky figures are 0 at
	## every tick). The flat clause in the settling design's words (10.1,
	## scenario 1; SettlingMeasure.measure at the last hash point): the
	## spread of the pool's surface is at most the largest particle of the
	## top rows, and, where the top layer reaches every column of the pool,
	## at most (n - 1) * (2 * SHARE_MIN_Q - 1) = (n - 1) * 2047 over its n
	## columns (the level law's step). The wording of the laws before the
	## settle stage, every cell of the top row FLUID, is dropped: five
	## cells fill the well and leave four for the seven cells of the floor
	## row, under half a cell each, and the settle stage's level law, not
	## the cell type, is what makes that layer flat. Pinned by replay: the
	## hash point of tick FILL_STILL_TICK is the first after the spigot
	## stops at which every particle's velocity is (0, 0), within the 40
	## ticks; the twelve substeps before the hash point of tick
	## FILL_ASLEEP_FROM and before every later one are skipped, to the
	## run's end (the skip counter grows by 12 a tick and the run counter
	## not at all: FILL_RUN substeps run of the 49 * 12 = 588 the run
	## accounts for). Under the flat law of amendment 3 that is two ticks
	## after the last velocity, 29 for 27: in the tick between the settle
	## stage still levels the top layer by shares, which move amounts and
	## give no velocity (under the stage's first law the next tick, 28); the pour entrained no gas (no KIND_GAS request at any
	## tick and no KIND_GAS particle at the end: the air the fill displaced
	## left by the build's displacement, into the atmosphere); and the
	## state hash at the last hash point is FILL_HASH. The books hold at
	## each of the 50 ticks. Break: a rest rule that leaves a velocity
	## under REST_SPEED_Q standing (the pool never sleeps), a merge that
	## moves fill between cells (the pool rests elsewhere or not at all), or
	## a build that leaves a closing cell's air in it (gas requests,
	## bubbles).
	## The scenario is met at this amount and not at every amount (design
	## 9; ruling R89, 2026-11-11, plan Task 16b). Stage 7's correction (as
	## it stood until the settling plan's Task 14, which took it out of the
	## twin; its constant left with the device's at Task 16) moves nothing
	## while a cell's fill is within a band of the whole
	## cell: its term, (|fill - FRAC_ONE| * DENSITY_STIFFNESS_Q) >> 20, is
	## then under REST_SPEED_Q = 655 and stage 13's rest rule stops what it
	## starts; that is a fill within 20_960 of 1_048_576, 2 percent of a
	## cell. A particle is far more than the band: at half a cell a tick
	## the spigot emits 524_288 / 12 = 43_690.67 a substep, a particle of
	## 43_690 or 43_691, and 24 of them are 1_048_576, the well's one cell
	## exactly, so the well can stand full to the quantum. At 11 / 16 of a
	## cell a tick a particle is 60_074.67: 17 hold 1_021_269, 27_307
	## under a cell, and 18 hold 1_081_344, 32_768 over, both outside the
	## band, and that pool hunts and does not rest within 300 ticks. The
	## record of the amounts tried, the mechanisms and the laws tried
	## against them is tests/perf/liquids/poured_pools/.
	var t := L.cauldron(16, 12)
	t.apply_inputs([L.pour(0, L.GOLDEN_NOZZLE_X, true), L.pour(FILL_OFF_TICK, L.GOLDEN_NOZZLE_X, false)])
	var twin := _twin(t)
	var books := PackedStringArray()
	var point := L.hash_point(t)
	var handed: Array[int] = []
	var sky := 0
	var gas_requests := 0
	var still_tick := -1
	var asleep_from := -1
	var skipped_before := 0
	for tick in range(FILL_TICKS):
		if tick > 0:
			t.run_substeps()
		var skipped := twin.substeps_skipped() - skipped_before
		skipped_before = twin.substeps_skipped()
		point = L.tick_booked(t, point, books)
		_note_figures(figures, "fill", t)
		handed.append(_handed(t))
		sky += _sky_out(t)
		gas_requests += _requests_of_kind(t.world, KIND_GAS).size()
		if tick > FILL_OFF_TICK and still_tick < 0 and _moving(t) == 0:
			still_tick = tick
		if skipped == SUBSTEPS:
			if asleep_from < 0:
				asleep_from = tick
		else:
			asleep_from = -1
	var want_handed: Array[int] = []
	for tick in range(FILL_TICKS):
		want_handed.append(RATE if tick < FILL_OFF_TICK else 0)
	var water: Array[int] = [H.total_amount(t.world, H.WATER), _twin_amount(t, H.WATER)]
	var rest: Array[int] = [_moving(t), _live_of_kind(t, KIND_GAS), gas_requests, twin.substeps_run(), twin.substeps_skipped()]
	var want_rest: Array[int] = [0, 0, 0, FILL_RUN, (FILL_TICKS - 1) * SUBSTEPS - FILL_RUN]
	var m := SettlingMeasure.measure(t)
	var spread := int(m["spread_q"])
	var columns := int(m["pool_columns"])
	var flat := spread <= int(m["top_largest_q"]) and columns > 0
	if int(m["top_reached"]) == columns:
		flat = flat and spread <= (columns - 1) * (2 * LiquidConstants.SHARE_MIN_Q - 1)
	var ok := (handed == want_handed and water == [10 * RATE, 10 * RATE] and sky == 0 and books.is_empty()
		and still_tick == FILL_STILL_TICK and still_tick > FILL_OFF_TICK and still_tick <= FILL_OFF_TICK + 40
		and asleep_from == FILL_ASLEEP_FROM and asleep_from > still_tick and rest == want_rest and flat
		and t.state_hash() == FILL_HASH)
	var msg := ("expected the rates handed %s, [the world's water, the twin's] = [%d, %d], nothing by the sky, the books ok, "
		+ "every velocity 0 first at tick %d and twelve substeps skipped before every tick from tick %d on, [moving, gas particles, "
		+ "gas requests, substeps run, skipped] = %s, the surface flat (the spread at most the top rows' largest particle and, "
		+ "the top layer reaching every column, at most (n - 1) * 2047) and the hash %d; got handed %s, water %s, sky %d, books %s, "
		+ "still at %d, asleep from %d, %s, flat %s (spread %d, the top rows' largest %d, %d of %d columns reached), hash %d") % [
			str(want_handed), 10 * RATE, 10 * RATE, FILL_STILL_TICK, FILL_ASLEEP_FROM, str(want_rest), FILL_HASH, str(handed),
			str(water), sky, str(books), still_tick, asleep_from, str(rest), str(flat), spread, m["top_largest_q"], m["top_reached"],
			columns, t.state_hash()]
	return H.result("scenario_1_spigot_fill_rests", ok, msg)


static func _laid(t: CellTick, water_eighths: Array[int]) -> void:
	## The laid scenes' inputs: paint events as OWNER_LIQUID, at tick 0
	## mercury ONE in the well (8, 10) and in each of the seven floor cells
	## (5 to 11, 9), eight cells, 8_388_608; at tick LAID_TICK water in the
	## eleven open cells of row 8 (3 to 13, 8), the k-th cell given
	## water_eighths[k] eighths of a cell (0: no paint). Each cell of row 8
	## holds air alone then, so each paint applies whole (gas takes no
	## room).
	var events := [_paint(0, WELL, H.MERCURY, ONE, LIQUID)]
	for x in range(5, 12):
		events.append(_paint(0, t.world.idx(x, FLOOR_ROW), H.MERCURY, ONE, LIQUID))
	for k in range(11):
		if water_eighths[k] > 0:
			events.append(_paint(LAID_TICK, t.world.idx(3 + k, FLOOR_ROW - 1), H.WATER, water_eighths[k] * (ONE / 8), LIQUID))
	t.apply_inputs(events)


static func _laid_run(t: CellTick, ticks: int, figures: Dictionary, scene: String) -> Dictionary:
	## Runs a laid scene for `ticks` ticks with the T2 identity read at
	## every hash point (the sequence of run_to_hash_point written out
	## around tick_booked) and returns what the hash points saw:
	## "asleep_from", the tick before whose hash point all twelve substeps
	## were first skipped, as before every later one (-1: never to the
	## end); "moving_ticks", the hash points at which a particle had a
	## velocity, and "moving_peak", the most particles moving at one;
	## "in_walls", the particles standing in a wall cell, summed over the
	## hash points; "request_ticks", the hash points at which a spawn
	## request stood; "mirror", the hash points at which the mirror law of
	## 7.4 was off (LiquidTestHelpers.mirror_off); "books", the failed
	## identities. Every hash point is taken into the suite's figures
	## under `scene` (_note_figures).
	var twin := _twin(t)
	var books := PackedStringArray()
	var mirror := PackedStringArray()
	var point := L.hash_point(t)
	var asleep_from := -1
	var skipped_before := 0
	var moving_ticks := 0
	var moving_peak := 0
	var in_walls := 0
	var request_ticks := 0
	for tick in range(ticks):
		if tick > 0:
			t.run_substeps()
		var skipped := twin.substeps_skipped() - skipped_before
		skipped_before = twin.substeps_skipped()
		point = L.tick_booked(t, point, books)
		_note_figures(figures, scene, t)
		in_walls += _in_walls(t)
		var moving := _moving(t)
		if moving > 0:
			moving_ticks += 1
		moving_peak = maxi(moving_peak, moving)
		if not t.world.spawn_requests.is_empty():
			request_ticks += 1
		var mirror_now := L.mirror_off(t)
		if mirror_now != "":
			mirror.append("tick %d: %s" % [tick, mirror_now])
		if skipped == SUBSTEPS:
			if asleep_from < 0:
				asleep_from = tick
		else:
			asleep_from = -1
	return {"asleep_from": asleep_from, "moving_ticks": moving_ticks, "moving_peak": moving_peak, "in_walls": in_walls,
		"request_ticks": request_ticks, "mirror": mirror, "books": books}


static func _layers(t: CellTick) -> Dictionary:
	## The layering of the twin's water and mercury at a hash point, the
	## design's facts of scenario 2 as integers: "unsorted", the columns
	## with a water particle in a row under the column's highest mercury
	## particle; "mixed", the cells holding particles of both; "interface",
	## [column, the lowest water row, the highest mercury row] for each
	## column holding both, in column order; "mercury_rows", the rows
	## holding a mercury particle, ascending.
	var s := _twin(t).state
	var width := t.world.width
	var water_low := PackedInt32Array()
	var mercury_high := PackedInt32Array()
	water_low.resize(width)
	mercury_high.resize(width)
	water_low.fill(-1)
	mercury_high.fill(t.world.height)
	var holds := {}
	var mercury_rows := {}
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) == 0:
			continue
		var cell := s.cell_of_particle(i)
		var x := cell % width
		var y := cell / width
		var sub := s.particle(i, LiquidConstants.W_SUBSTANCE)
		holds[cell] = int(holds.get(cell, 0)) | (1 if sub == H.WATER else 2)
		if sub == H.WATER:
			water_low[x] = maxi(water_low[x], y)
		else:
			mercury_high[x] = mini(mercury_high[x], y)
			mercury_rows[y] = true
	var unsorted := 0
	var interface: Array[int] = []
	for x in range(width):
		if water_low[x] > mercury_high[x]:
			unsorted += 1
		if water_low[x] >= 0 and mercury_high[x] < t.world.height:
			interface.append_array([x, water_low[x], mercury_high[x]])
	var mixed := 0
	for cell: int in holds:
		if int(holds[cell]) == 3:
			mixed += 1
	var rows: Array = mercury_rows.keys()
	rows.sort()
	return {"unsorted": unsorted, "mixed": mixed, "interface": interface, "mercury_rows": rows}


static func _floor_interface() -> Array[int]:
	## The interface of a layered pool on the full mercury row: in each of
	## the seven columns 5 to 11 the lowest water in row 8 and the highest
	## mercury in row 9, the floor row.
	var want: Array[int] = []
	for x in range(5, 12):
		want.append_array([x, FLOOR_ROW - 1, FLOOR_ROW])
	return want


static func _test_scenario_2_water_laid_on_mercury(figures: Dictionary) -> Dictionary:
	## Scenario 2 of the design's set as far as it holds (design 9; rulings
	## R89 and R93, plan Task 16b): water laid unevenly on mercury settles
	## and rests layered. The design words the scenario as water poured
	## onto mercury; as poured it was unmet under the laws before the
	## settle stage (the record: tests/perf/liquids/poured_pools/), and
	## under stage 14b it is met as poured (TestLiquidSettleScenes'
	## scenario_2_water_poured_on_mercury). The scene is one in which liquid
	## has to move: the 16x12 cauldron with the mercury of _laid and, at
	## tick LAID_TICK = 10, a layer of 6 eighths of row 8 laid as whole
	## cells from the left ledge, water ONE in the eight cells (3 to 10, 8)
	## and 2 eighths in (11, 8), nothing in (12, 8) and (13, 8): 66 eighths,
	## 8_650_752 (the record's lay:6:m). Run for UNEVEN_TICKS = 60 ticks
	## (_laid_run). The water runs out over the empty cells and comes to
	## rest: pinned by replay, a particle has a velocity at
	## UNEVEN_MOVING_TICKS of the hash points, UNEVEN_MOVING_PEAK particles
	## at the most, and all twelve substeps are skipped before every tick
	## from tick UNEVEN_ASLEEP_FROM on, to the run's end, where no particle
	## has a velocity. The design's three facts at the last hash point:
	## no column has a water particle under its highest mercury particle
	## and no cell holds both (0 and 0); the interface is one row, the
	## lowest water in row 8 and the highest mercury in row 9 in each of
	## the seven columns 5 to 11, with mercury in rows 9 and 10 alone; and
	## the solver is asleep. Conserved: the world and the twin each hold
	## water 8_650_752 and mercury 8_388_608, and the books hold at each
	## of the 60 ticks. At every hash point no particle stands in a wall
	## cell and the mirror law of 7.4 holds in every cell, requests
	## standing at two of them (the paints of ticks 0 and 10). The state
	## hash at the last hash point is UNEVEN_HASH (pinned by replay).
	## Under the laws before the settle stage its neighbours did not rest,
	## by the record's probe over 300 ticks: the layers of 2 and of 4
	## eighths laid the same way, six cells at 6 eighths beside five
	## empty, and every pour tried. Pins existing behaviour. Break: let a
	## full cell carry nothing (LiqBuoyancy.carried_below false over a
	## liquid cell): the pool still comes to rest, and the test fails on
	## its replay pins (UNEVEN_MOVING_TICKS, UNEVEN_MOVING_PEAK and
	## UNEVEN_HASH).
	var t := L.cauldron(16, 12)
	_laid(t, [8, 8, 8, 8, 8, 8, 8, 8, 2, 0, 0])
	var run := _laid_run(t, UNEVEN_TICKS, figures, "uneven")
	var layers := _layers(t)
	var mirror: PackedStringArray = run["mirror"]
	var books: PackedStringArray = run["books"]
	var facts: Array[int] = [int(layers["unsorted"]), int(layers["mixed"]), int(run["asleep_from"]), _moving(t),
		int(run["moving_ticks"]), int(run["moving_peak"]), int(run["in_walls"]), int(run["request_ticks"])]
	var want_facts: Array[int] = [0, 0, UNEVEN_ASLEEP_FROM, 0, UNEVEN_MOVING_TICKS, UNEVEN_MOVING_PEAK, 0, 2]
	var amounts: Array[int] = [H.total_amount(t.world, H.WATER), _twin_amount(t, H.WATER),
		H.total_amount(t.world, H.MERCURY), _twin_amount(t, H.MERCURY)]
	var ok: bool = (facts == want_facts and UNEVEN_MOVING_TICKS > 0 and UNEVEN_MOVING_PEAK > 0 and layers["interface"] == _floor_interface()
		and layers["mercury_rows"] == [FLOOR_ROW, WELL_ROW] and amounts == [66 * (ONE / 8), 66 * (ONE / 8), 8 * ONE, 8 * ONE]
		and mirror.is_empty() and books.is_empty() and t.state_hash() == UNEVEN_HASH)
	var msg := ("expected [columns with water under mercury, cells holding both, the tick from which every tick's substeps "
		+ "are skipped, particles moving at the end, hash points with a particle moving, the most moving at one, particles "
		+ "in wall cells, hash points with a request] = %s, [column, the lowest water row, the highest mercury row] = %s, "
		+ "mercury in rows [9, 10], [the world's water, the twin's, the world's mercury, the twin's] = [%d, %d, %d, %d], the "
		+ "mirror law and the books at every tick and the hash %d; got %s, %s, rows %s, %s, mirror off %s, books %s, hash %d") % [
			str(want_facts), str(_floor_interface()), 66 * (ONE / 8), 66 * (ONE / 8), 8 * ONE, 8 * ONE, UNEVEN_HASH, str(facts),
			str(layers["interface"]), str(layers["mercury_rows"]), str(amounts), str(mirror), str(books), t.state_hash()]
	return H.result("scenario_2_water_laid_on_mercury", ok, msg)


static func _test_layered_pool_at_rest_stays_at_rest(figures: Dictionary) -> Dictionary:
	## A layered pool at rest stays at rest (rulings R91 and R93, plan Task
	## 16b): the level laid row beside scenario 2's uneven one. The 16x12
	## cauldron with the mercury of _laid and, at tick LAID_TICK = 10,
	## water ONE in each of the eleven cells of row 8, 11_534_336, run for
	## LAID_TICKS = 40 ticks (_laid_run). Every particle is spawned at
	## rest in a full cell over a full cell or a floor and nothing moves:
	## no particle has a velocity at any of the 40 hash points (0 hash
	## points, 0 particles at the most), and, pinned by replay, all twelve
	## substeps are skipped before every tick from tick LAID_ASLEEP_FROM
	## on (the substeps before it store the pressures and move no
	## particle). The layering stands as laid: no column with water under
	## mercury, no cell holding both, the interface between rows 8 and 9
	## in each of the seven columns 5 to 11, mercury in rows 9 and 10
	## alone. The world and the twin each hold water 11_534_336 and
	## mercury 8_388_608; the books and the mirror law hold at each of
	## the 40 ticks, requests standing at two of them; no particle stands
	## in a wall cell at any hash point (before ruling R91 a split's half
	## stood in the floor wall (10, 10) at tick 0's and in (7, 10) at tick
	## 1's, and the pool was asleep only from tick 20); the state hash at
	## the last hash point is LAID_HASH (pinned by replay). This is not a
	## settling: scenario_2_water_laid_on_mercury is. Pins existing
	## behaviour. Break: let stage 9 take no pressure gradient from the
	## faces (LiqGradient._loss 0: gravity goes unanswered and the
	## particles move).
	var t := L.cauldron(16, 12)
	_laid(t, [8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8])
	var run := _laid_run(t, LAID_TICKS, figures, "level")
	var layers := _layers(t)
	var mirror: PackedStringArray = run["mirror"]
	var books: PackedStringArray = run["books"]
	var facts: Array[int] = [int(layers["unsorted"]), int(layers["mixed"]), int(run["asleep_from"]), _moving(t),
		int(run["moving_ticks"]), int(run["moving_peak"]), int(run["in_walls"]), int(run["request_ticks"])]
	var want_facts: Array[int] = [0, 0, LAID_ASLEEP_FROM, 0, 0, 0, 0, 2]
	var amounts: Array[int] = [H.total_amount(t.world, H.WATER), _twin_amount(t, H.WATER),
		H.total_amount(t.world, H.MERCURY), _twin_amount(t, H.MERCURY)]
	var ok: bool = (facts == want_facts and layers["interface"] == _floor_interface() and layers["mercury_rows"] == [FLOOR_ROW, WELL_ROW]
		and amounts == [11 * ONE, 11 * ONE, 8 * ONE, 8 * ONE] and mirror.is_empty() and books.is_empty()
		and t.state_hash() == LAID_HASH)
	var msg := ("expected [columns with water under mercury, cells holding both, the tick from which every tick's substeps "
		+ "are skipped, particles moving at the end, hash points with a particle moving, the most moving at one, particles "
		+ "in wall cells, hash points with a request] = %s, [column, the lowest water row, the highest mercury row] = %s, "
		+ "mercury in rows [9, 10], [the world's water, the twin's, the world's mercury, the twin's] = [%d, %d, %d, %d], the "
		+ "mirror law and the books at every tick and the hash %d; got %s, %s, rows %s, %s, mirror off %s, books %s, hash %d") % [
			str(want_facts), str(_floor_interface()), 11 * ONE, 11 * ONE, 8 * ONE, 8 * ONE, LAID_HASH, str(facts),
			str(layers["interface"]), str(layers["mercury_rows"]), str(amounts), str(mirror), str(books), t.state_hash()]
	return H.result("layered_pool_at_rest_stays_at_rest", ok, msg)


static func _test_scenario_3_sealed_pool_repeats(figures: Dictionary) -> Dictionary:
	## Scenario 3 of the design's set: from a filled, calm start the hash
	## repeats and the solver dispatches nothing. The pressure is state
	## (P7), so a pool laid with its pressure at 0, as this one is, repeats
	## from the tick after its pressure reaches the fixed point, tick 1
	## here, and not from tick 0 (Task 16's review, minor 5; the design's
	## section 9 carries the clause since ruling R89). The
	## calm filled pool (calm_pool(16): the well and the seven floor cells
	## laid full of water at rest, wall to wall, 64 particles, the pressure
	## at 0), eleven ticks, the hash read at every hash point (the sequence
	## of run_to_hash_point). Tick 0's build enters the water and its
	## substeps bring the pressure from 0 to its fixed point: CALM_SUBSTEPS
	## substeps run (pinned by replay: the first stores the hydrostatic
	## pressure, the next finds nothing to store and the driver sleeps), the
	## other 12 - CALM_SUBSTEPS skipped. From then on nothing is dispatched:
	## the hash at tick 1's hash point is CALM_HASH (pinned by replay) and
	## the hash points of ticks 2 to 10 repeat it, ten equal hashes; the
	## run counter stays at CALM_SUBSTEPS, the skip counter grows by 12 a
	## tick (12 - CALM_SUBSTEPS + 12 * 9 at the end, the substeps of ticks 0
	## to 9); and the readback is skipped: the twin built one at tick 0
	## (the empty merge before any substep) and one at tick 1 (after tick
	## 0's substeps) and hands the held one back at every later tick, 2
	## built in all. Tick 0's hash differs from the repeated one: the
	## pressure is state (P7) and has not been solved yet. The world sleeps
	## too: no chunk is active from tick 2 on, and the books hold at every
	## tick, the laid water standing as the scene's start (scene_point);
	## a pool at rest under the rim reaches no sky cell. Break: a
	## Jacobi stopping rule that keeps writing a converged pressure (the
	## run counter grows), a build that marks a cell whose merge returned
	## what it gave (the world never sleeps), or a readback rebuilt at
	## every tick (11 built).
	var t := calm_pool(16)
	var twin := _twin(t)
	var books := PackedStringArray()
	var point := L.scene_point(t)
	var hashes: Array[int] = []
	var rows := []
	var active: Array[int] = []
	for tick in range(11):
		if tick > 0:
			t.run_substeps()
		point = L.tick_booked(t, point, books)
		_note_figures(figures, "calm", t)
		hashes.append(t.state_hash())
		rows.append([twin.substeps_run(), twin.substeps_skipped(), twin.readbacks_run()])
		active.append(t.sleep.active_count())
	var want_rows := [[0, 0, 1]]
	var want_hashes: Array[int] = []
	for tick in range(1, 11):
		want_rows.append([CALM_SUBSTEPS, SUBSTEPS - CALM_SUBSTEPS + SUBSTEPS * (tick - 1), 2])
		want_hashes.append(CALM_HASH)
	var ok := (hashes.slice(1) == want_hashes and hashes[0] != CALM_HASH and rows == want_rows and CALM_SUBSTEPS > 0
		and twin.live_count() == 64 and H.total_amount(t.world, H.WATER) == 8 * ONE and active.slice(2) == [0, 0, 0, 0, 0, 0, 0, 0, 0]
		and books.is_empty())
	var msg := ("expected the hash points of ticks 1 to 10 all at %d and tick 0's elsewhere, the rows [substeps run, skipped, "
		+ "readbacks built] of ticks 0 to 10 = %s, 64 live particles, water %d, no chunk active from tick 2 on and the books "
		+ "ok; got hashes %s, rows %s, live %d, water %d, active %s, books %s") % [
			CALM_HASH, str(want_rows), 8 * ONE, str(hashes), str(rows), twin.live_count(), H.total_amount(t.world, H.WATER),
			str(active), str(books)]
	return H.result("scenario_3_sealed_pool_repeats", ok, msg)


static func _test_scenario_4_bubble_to_atmosphere(figures: Dictionary) -> Dictionary:
	## Scenario 4 of the design's set (ruling R48: the request arises by the
	## tick's own path): a steam bubble trapped at the bottom of the pool
	## reaches the surface and joins the atmosphere with its amount and its
	## energy, and the books close. The calm filled pool (calm_pool(16)),
	## at rest from tick 1 (scenario 3), with one paint event: steam ONE / 8
	## = 131_072 as gas into the well (8, 10) = 168 at tick 3; 34 ticks, the
	## paint's and 30 more, the T2 identity read at every hash point (the
	## sequence of run_to_hash_point written out around tick_booked).
	##
	## Derived by hand. The paint enters the steam at ambient:
	## ambient_energy_of(131_072, steam) = mul_div(e_full, fine(131_072),
	## fine(ONE)) with e_full = e_ambient(314) = (314 * 19_202_048) >> 22 =
	## 1437 (a full cell's thermal mass (629 * 524_288) >> 20 = 314),
	## fine(ONE) = (2^20 * 629 * 524_288) >> 30 = 322_048 and fine(131_072)
	## = 40_256: floor(1437 * 40_256 / 322_048) = floor(179.62) = 179,
	## logged with the amount. The well then holds its water ONE and the
	## steam at 4_800_512 + 179 = 4_800_691; it is closed (no room, liquid
	## ONE), so the gas pass of the same tick traps the steam: one request
	## [168, steam, KIND_GAS, 131_072, e] with e = energy_share(168, 40_256)
	## = mul_div(4_800_691, 40_256, 2^30 + 40_256 = 1_073_782_080) =
	## floor(193_256_616_896 / 1_073_782_080) = floor(179.98) = 179, and
	## the well keeps 4_800_512, its water's ambient energy to the quantum.
	## At tick 3's hash point the world holds no steam, the request is the
	## tick's only one, and the apply has made it one particle (ruling R79:
	## under a cell) of 131_072 at 179.
	##
	## The energy. The particle's energy word changes only by a SET_ENERGY
	## edit on its cell. The apply sends one on a cell that holds liquid
	## where the figure, the liquid's share of the cell's energy as
	## CellWorld.liquid_energy_share gives it on the world as the tick's
	## passes left it, differs from the merge's energy for the cell
	## (LiquidBridge._form_set_energy, liquids 7.4 step 1). The bubble's
	## volume lifts water into the air row over the pool (the settle
	## stage's compression term, settling design 6.10), so from tick 4 the
	## pool's top cells hold liquid beside gas, and there the share, a
	## floor of the cell's energy by fine mass, differs from the merge's
	## sum by a few quanta: every SET_ENERGY of ticks 3 to 7 is on a cell
	## whose world holds liquid, and carries that cell's liquid share at
	## the tick's hash point (no merge portion is refused here, so the
	## figure is the share alone). Their count, BUBBLE_SET_ENERGIES, is
	## pinned by replay, 16 under the flat law of amendment 3. All but
	## one are on cells that hold gas beside the liquid. The one,
	## BUBBLE_SET_ENERGY_FULL, is tick 6's on the floor cell (10, 9) =
	## 154, which the flat law leaves 782 q over a cell at that hash
	## point (1_049_358; an excess under the dead band rests, amendment
	## 3's design 8.2 and its known limit 50): it has no room and holds
	## no gas, its liquid share is its whole energy, 4_804_093, and the
	## merge's sum for it is 4_804_094 (pinned by replay). Under the
	## stage's first law no cell of the scene was over a cell at a hash
	## point and every one of the 23 edits was on a cell holding both.
	## None of them falls on the bubble's cell under the flat law: at
	## tick 6's hash point, where the bubble is in (8, 9) = 152, that
	## cell's share is the merge's sum and no edit is formed, so the
	## bubble's energy word is never rewritten and it carries the trap's
	## 179 at every hash point it lives. (Under the stage's first law
	## tick 6's apply sent one there, figure 4_063_449 over seven water
	## particles of fine mass 908_841_984 and the steam's 40_256, and
	## the partition, floor(4_063_449 * 40_256 / 908_882_240) = 179,
	## gave the steam the trap's 179 again. The partition of a SET_ENERGY
	## among a cell's particles by fine thermal mass, liquids 7.3, is
	## held by TestLiquidBoundary's apply_set_energy_partition, not by
	## this scene.)
	## The bubble converts at the free surface, in the air cell over the
	## pool's column, (8, 8) = 136, and the build of the next tick credits
	## the escaped entry to that cell's atmosphere as gas with exactly the
	## request's amount and energy: [136, steam, 131_072, 179]
	## (bridge_build_escaped_credited pins the credit's law). The amount
	## over the run: the steam leaves through the sky by the gas pass, and
	## at the end the world's gas-owned steam plus the sum over the ticks
	## of gas.ledger.net(steam) is the 131_072 painted, the solver holding
	## no steam particle and nothing handed; here the world's is 0, all of
	## it having left.
	##
	## Pinned by replay: the bubble's cell at the hash points of ticks 3
	## to 6, BUBBLE_CELLS (the well, then the floor cell over it), with the
	## particle at 131_072 and 179 at each; the tick whose build credits
	## it, BUBBLE_TICK + 4 = 7; no gas particle from then to the run's end,
	## well within the 30 ticks allowed; the count of SET_ENERGY edits of
	## ticks 3 to 7, the one on a cell without gas, that none is on the
	## bubble's cell; and the state hash at the last hash point,
	## BUBBLE_HASH. The
	## liquid reaches no sky cell (the sky figures of the bridge's ledger
	## are 0: the steam leaves as atmosphere, through the gas pass's
	## ledger). The books hold at each of the 34 ticks, the paint counted
	## as tick_booked counts gas paint. Break: trap the steam without its
	## energy share (the request reads 0 and the well keeps 4_800_691),
	## convert the bubble under the surface (the escaped cell is the
	## well's), or drop the escaped entry's energy at the credit (the
	## energy identity fails at that tick).
	var t := calm_pool(16)
	t.apply_inputs([_paint(BUBBLE_TICK, WELL, H.STEAM, BUBBLE_AMOUNT, GAS)])
	var twin := _twin(t)
	var s := twin.state
	var books := PackedStringArray()
	var point := L.scene_point(t)
	var trap := []
	var well_energy := -1
	var logged := {}
	var cells: Array[int] = []
	var carried := []
	var credits := []
	var set_energies := 0
	var set_energy_off := []
	var set_energy_full := []
	var on_bubble := []
	var net := 0
	var sky := 0
	var last_gas_tick := -1
	var request_ticks := 0
	var mirror := PackedStringArray()
	for tick in range(BUBBLE_TICKS):
		if tick > 0:
			t.run_substeps()
		point = L.tick_booked(t, point, books)
		_note_figures(figures, "bubble", t)
		if not t.world.spawn_requests.is_empty():
			request_ticks += 1
		var mirror_now := L.mirror_off(t)
		if mirror_now != "":
			mirror.append("tick %d: %s" % [tick, mirror_now])
		net += t.gas.ledger.net(H.STEAM)
		sky += _sky_out(t)
		if tick == BUBBLE_TICK:
			trap = [_requests_of_kind(t.world, KIND_GAS), t.world.spawn_requests.size(), H.total_amount(t.world, H.STEAM),
				int(t.bridge.ledger.handed.get(H.STEAM, 0))]
			well_energy = t.world.energy[WELL]
			logged = t.inputs[0]
		for i in range(s.live):
			if s.particle(i, W_AMOUNT) > 0 and s.particle(i, W_KIND) == KIND_GAS:
				last_gas_tick = tick
				cells.append(s.cell_of_particle(i))
				carried.append([s.particle(i, LiquidConstants.W_SUBSTANCE), s.particle(i, W_AMOUNT), s.particle(i, W_ENERGY)])
		var readback := t.bridge.readback
		for k in range(readback.escaped_cell.size()):
			credits.append([tick, readback.escaped_cell[k], readback.escaped_substance[k], int(readback.escaped_amount[k]),
				int(readback.escaped_energy[k])])
		if tick >= BUBBLE_TICK and tick <= BUBBLE_TICK + 4:
			for k in range(t.bridge.sent.size()):
				if t.bridge.sent.kind[k] != LiquidEdits.SET_ENERGY:
					continue
				set_energies += 1
				var at := t.bridge.sent.cell[k]
				var figure := t.bridge.sent.a[k]
				if t.world.owner_amount(at, LIQUID) == 0 or figure != t.world.liquid_energy_share(at, t.props):
					set_energy_off.append([tick, at, figure])
				elif t.world.gas_quantity(at) == 0:
					set_energy_full.append([tick, at, figure])
				for i in range(s.live):
					if s.particle(i, W_AMOUNT) > 0 and s.particle(i, W_KIND) == KIND_GAS and s.cell_of_particle(i) == at:
						var fine_water := 0
						var fine_steam := 0
						for j in range(s.live):
							if s.particle(j, W_AMOUNT) > 0 and s.cell_of_particle(j) == at:
								if s.particle(j, W_KIND) == KIND_GAS:
									fine_steam += LiqApply._fine(s, j)
								else:
									fine_water += LiqApply._fine(s, j)
						on_bubble.append([tick, at, figure, fine_water, fine_steam, s.particle(i, W_ENERGY)])
	var bubble := [H.STEAM, BUBBLE_AMOUNT, BUBBLE_ENERGY]
	var want_carried := []
	for _i in range(BUBBLE_CELLS.size()):
		want_carried.append(bubble)
	var want_logged := {"tick": BUBBLE_TICK, "type": "paint", "cell": WELL, "substance": H.STEAM, "amount": BUBBLE_AMOUNT,
		"owner": GAS, "energy": BUBBLE_ENERGY, "applied_for": BUBBLE_AMOUNT}
	var want_trap := [[[WELL, H.STEAM, BUBBLE_AMOUNT, BUBBLE_ENERGY]], 1, 0, BUBBLE_AMOUNT]
	var want_credits := [[BUBBLE_TICK + 4, ABOVE_POOL, H.STEAM, BUBBLE_AMOUNT, BUBBLE_ENERGY]]
	var end: Array[int] = [_owned(t.world, H.STEAM, GAS), net, _twin_amount(t, H.STEAM), int(t.bridge.ledger.handed.get(H.STEAM, 0)),
		H.total_amount(t.world, H.STEAM), _live_of_kind(t, KIND_GAS)]
	var ok := (logged == want_logged and trap == want_trap and well_energy == 4_800_512 and cells == BUBBLE_CELLS
		and not BUBBLE_CELLS.is_empty() and carried == want_carried and credits == want_credits and set_energies == BUBBLE_SET_ENERGIES
		and set_energy_off.is_empty() and set_energy_full == BUBBLE_SET_ENERGY_FULL and on_bubble.is_empty()
		and last_gas_tick == BUBBLE_TICK + 3 and end == [0, BUBBLE_AMOUNT, 0, 0, 0, 0] and sky == 0 and books.is_empty()
		and t.state_hash() == BUBBLE_HASH)
	var msg := ("expected the paint logged as %s, at tick 3 [the gas requests, all requests, the world's steam, the steam "
		+ "handed] = %s with the well at 4800512, the bubble in the cells %s at %s each, the credits [tick, cell, substance, "
		+ "amount, energy] = %s, %d SET_ENERGY in ticks 3 to 7, each on a cell holding liquid at its liquid share, the ones on a cell without gas [tick, cell, figure] = %s, none on the bubble's cell (under the stage's first law one, [6, 152, 4063449, 908841984, 40256, 179]), the last gas particle at tick 6, at the end [gas-owned steam, "
		+ "the sum of the sky's net, the twin's steam, steam handed, steam in the world, gas particles] = [0, %d, 0, 0, 0, 0], "
		+ "nothing by the bridge's sky, the books ok and the hash %d; got logged %s, trap %s, well %d, cells %s, carried %s, "
		+ "credits %s, SET_ENERGY %d, off the rule %s, on a cell without gas %s, on the bubble's cell %s, last gas tick %d, end %s, sky %d, books %s, hash %d") % [
			str(want_logged), str(want_trap), str(BUBBLE_CELLS), str(bubble), str(want_credits), BUBBLE_SET_ENERGIES, str(BUBBLE_SET_ENERGY_FULL), BUBBLE_AMOUNT, BUBBLE_HASH,
			str(logged), str(trap), well_energy, str(cells), str(carried), str(credits), set_energies, str(set_energy_off), str(set_energy_full), str(on_bubble),
			last_gas_tick, str(end),
			sky, str(books), t.state_hash()]
	ok = ok and request_ticks == 1 and mirror.is_empty()
	msg += ("; a request standing at 1 hash point (the trap's) and the mirror law of 7.4 at each of the %d; got %d with "
		+ "requests, mirror off %s") % [BUBBLE_TICKS, request_ticks, str(mirror)]
	return H.result("scenario_4_bubble_to_atmosphere", ok, msg)


static func _erosion_offer(t: CellTick, cell: int) -> int:
	## Core 6.3's rate (HandoffPass._rate_offer) for sand beside the clear
	## water of `cell`, formed from the readback the tick's handoff pass
	## read (the bridge keeps it until the next build): EROSION_RATE_TICK_Q
	## * (v - v_crit) / v_crit, floored, with v = isqrt(vel_x^2 + vel_y^2)
	## and v_crit = critical_speed(sand, water) = 64_210; 0 at or under the
	## critical speed.
	var readback := t.bridge.readback
	var v := _speed(readback, cell)
	var v_crit := HandoffPass.critical_speed(t.props.density_q[H.SAND], t.props.density_q[H.WATER])
	if v <= v_crit:
		return 0
	return FixedMath.mul_div(LiquidConstants.EROSION_RATE_TICK_Q, v - v_crit, v_crit)


static func _speed(readback: BridgeReadback, cell: int) -> int:
	## The length of the cell's readback velocity, isqrt(vel_x^2 + vel_y^2).
	var vx := readback.vel_x[cell]
	var vy := readback.vel_y[cell]
	return FixedMath.isqrt(vx * vx + vy * vy)


static func _test_sand_poured_on_water_settles() -> Dictionary:
	## The core design's scenario of 13.3, "sand poured on water: all of it
	## settles on the bottom within 5 s", at unit scale (the liquids plan's
	## Task 24b; no 96x72 scene holds it). The 16x12 cauldron with water
	## painted as liquid at tick 0, a whole cell ONE in each of the floor
	## row's open cells (5, 9) to (11, 9) and the well (8, 10) = 168
	## (SAND_POOL, eight cells), and sand ONE painted as powder at tick
	## SAND_TICK = 5 in the air cell (8, 8) = 136 over the pool; SAND_TICKS
	## = 60 ticks, the T2 identity read at every hash point (the sequence
	## of run_to_hash_point written out around tick_booked, as scenario 5).
	##
	## Derived. 5 s is 50 ticks at TICK_HZ 10, so the sand must be down by
	## the hash point of tick 5 + 50 = 55. "On the bottom" is the well
	## (8, 10) = 168, the one open cell of row 10, the lowest open cell of
	## the vessel: the sand down is the world holding all of it, ONE, as
	## powder in cell 168 alone, that cell settled, with no sediment
	## particle in the twin, no liquid-owned sand and none handed. The
	## sand is conserved: the world's sand plus the sand handed is ONE =
	## 1_048_576 at each of the 55 hash points from tick 5 to tick 59 (60 -
	## 5 = 55). The water stays 8 * ONE = 8_388_608 in the world and in
	## the twin (no tick reaches the sky: the pool's top is row 9, the rim
	## row 2). Pinned by replay: SAND_DOWN_TICK, the tick from whose hash
	## point to the run's end the sand is down, 9, four ticks after the
	## paint (within the 50); the sand is down at every hash point from
	## it to tick 59 (60 - 9 = 51 points). Break: never rest a sediment
	## portion (HandoffPass.run's rest walk: the sand stays liquid-owned),
	## rest it without its remove, or a sediment that does not sink.
	var t := L.cauldron(16, 12)
	var events: Array[Dictionary] = []
	for cell in SAND_POOL:
		events.append(_paint(0, cell, H.WATER, ONE, LIQUID))
	events.append(_paint(SAND_TICK, ABOVE_POOL, H.SAND, ONE, POWDER))
	t.apply_inputs(events)
	var s := _twin(t).state
	var books := PackedStringArray()
	var point := L.hash_point(t)
	var conserved := 0
	var down := 0
	var last_not_down := -1
	for tick in range(SAND_TICKS):
		if tick > 0:
			t.run_substeps()
		point = L.tick_booked(t, point, books)
		var amounts: Dictionary = point["amounts"]
		if tick >= SAND_TICK and int(amounts[H.SAND]) == ONE:
			conserved += 1
		var sediment := 0
		for i in range(s.live):
			if s.particle(i, W_AMOUNT) > 0 and s.particle(i, W_KIND) == KIND_SEDIMENT:
				sediment += 1
		var is_down := (sediment == 0 and _owned(t.world, H.SAND, LIQUID) == 0
			and int(t.bridge.ledger.handed.get(H.SAND, 0)) == 0 and _owned(t.world, H.SAND, POWDER) == ONE
			and t.world.powder_amount(WELL) == ONE and t.world.settled[WELL] == 1)
		if is_down:
			down += 1
		elif tick >= SAND_TICK:
			last_not_down = tick
	var water: Array[int] = [H.total_amount(t.world, H.WATER), _twin_amount(t, H.WATER)]
	var ok := (conserved == SAND_TICKS - SAND_TICK and last_not_down + 1 == SAND_DOWN_TICK
		and down == SAND_TICKS - SAND_DOWN_TICK and SAND_DOWN_TICK <= SAND_TICK + 5 * FixedMath.TICK_HZ
		and water == [8 * ONE, 8 * ONE] and books.is_empty())
	var msg := ("expected the sand total ONE at the %d hash points from tick %d, the sand down (all of it powder in the well "
		+ "168, settled, nothing afloat or handed) from tick %d at every one of the %d hash points to the end (within 5 s: "
		+ "by tick %d), the water [world, twin] = [%d, %d] and the books ok; got conserved at %d, last not down %d, down at "
		+ "%d, water %s, books %s") % [SAND_TICKS - SAND_TICK, SAND_TICK, SAND_DOWN_TICK, SAND_TICKS - SAND_DOWN_TICK,
		SAND_TICK + 5 * FixedMath.TICK_HZ, 8 * ONE, 8 * ONE, conserved, last_not_down, down, str(water), str(books)]
	return H.result("sand_poured_on_water_settles", ok, msg)


static func _test_scenario_5_stream_washes_sand(figures: Dictionary) -> Dictionary:
	## Scenario 5 of the design's set: the stream washes grains off the
	## edge of a sand pile, sediment travels downstream, and after the
	## stream stops it rests and returns to powder with the sand conserved.
	## The 16x12 cauldron with a pile of two cells of sand painted as powder
	## at tick 0 at the right end of the floor row, (10, 9) = 154 and (11,
	## 9) = 155, over the floor wall (the powder pass settles both in tick
	## 0: each is at ONE and joins the bridge's obstacle mask), and the
	## scenes' spigot in the rim row's cell (9, 2), the column beside the
	## pile's edge, on from tick 0 and off from tick 10; 40 ticks, the T2
	## identity read at every hash point (the sequence of run_to_hash_point
	## written out around tick_booked, which counts the powder paint). The
	## stream lands in (9, 9) = 153, against the pile's edge on its right,
	## and runs off to the left, toward the well.
	##
	## Derived. Erosion is core 6.3's rate (HandoffPass): a settled cell
	## gives the neighbour whose liquid is faster than v_crit =
	## critical_speed(sand, water) = 64_210 (handoff_critical_speed) the
	## amount EROSION_RATE_TICK_Q * (v - v_crit) / v_crit a tick, v the
	## neighbour's readback speed. Every sediment request into the landing
	## cell 153 is that figure on the readback of its tick (_erosion_offer,
	## an equality per request): the first, at the pinned speed
	## WASH_FIRST_SPEED = 85_248, is floor(52_428 * (85_248 - 64_210) /
	## 64_210) = floor(1_102_980_264 / 64_210) = 17_177. The edge cell (10,
	## 9) loses exactly what those requests took, ONE less their sum, and
	## the cell behind it, (11, 9), which no liquid touches, keeps its ONE.
	## The sand is conserved at every tick: the world's sand, powder and
	## liquid-owned, plus the sand handed is 2 * ONE = 2_097_152 at each of
	## the 40 hash points, and at the end all of it is powder again. The
	## nozzle's cell is open air, so no tick is cut and the scene holds 10
	## * 524_288 = 5_242_880 of water; the liquid reaches no sky cell.
	##
	## Pinned by replay: the run's sediment requests WASH_REQUESTS as
	## [tick, taker, amount] rows, four erosions of the edge into the
	## landing cell while the stream runs and just after (ticks 6, 8, 11
	## and 12; the edge loses their sum and no more), and four requests into
	## other cells, the floor cell (8, 9) = 152 and the well, the powder
	## pass's hand-offs of rested grains into the water they roll into (a
	## grain denser than the liquid it enters sinks, core 6.1), two of
	## them standing in the tick of an erosion; sediment particles alive
	## at hash points, WASH_SEDIMENT_PEAK at the most, and among them
	## particles in columns left of the landing cell's, downstream (their
	## count over the hash points is WASH_DOWNSTREAM, pinned by replay);
	## the removes the applies sent, WASH_REMOVES, each a sediment
	## portion at rest over an obstacle going back to powder
	## (design 7.5); and WASH_BACK_TICK, the tick from which to the run's
	## end the twin holds no sediment particle, the world no liquid-owned
	## sand and nothing of it is handed. Where a lone grain comes to lie is
	## not asserted (ruling R40); the state hash at the last hash point,
	## WASH_HASH, holds the whole scene. The books hold at each of the 40
	## ticks. Break: erode by the liquid's bulk speed where the readback's
	## is 0 (other amounts), rest sediment without its remove (the sand
	## total grows by the rested amount at the next build), or never rest
	## it (liquid-owned sand at the end).
	var t := L.cauldron(16, 12)
	t.apply_inputs([_paint(0, PILE_EDGE, H.SAND, ONE, POWDER), _paint(0, PILE_BACK, H.SAND, ONE, POWDER),
		L.pour(0, WASH_NOZZLE_X, true), L.pour(WASH_OFF_TICK, WASH_NOZZLE_X, false)])
	var twin := _twin(t)
	var s := twin.state
	var books := PackedStringArray()
	var point := L.hash_point(t)
	var requests := []
	var offers_agree := true
	var eroded := 0
	var first_speed := 0
	var conserved := 0
	var peak := 0
	var downstream := 0
	var removes := 0
	var last_afloat := -1
	var settled_at_0 := 0
	var sky := 0
	var request_ticks := 0
	var mirror := PackedStringArray()
	for tick in range(WASH_TICKS):
		if tick > 0:
			t.run_substeps()
		point = L.tick_booked(t, point, books)
		_note_figures(figures, "wash", t)
		if not t.world.spawn_requests.is_empty():
			request_ticks += 1
		var mirror_now := L.mirror_off(t)
		if mirror_now != "":
			mirror.append("tick %d: %s" % [tick, mirror_now])
		sky += _sky_out(t)
		if tick == 0:
			settled_at_0 = (t.world.settled[PILE_EDGE] + t.world.settled[PILE_BACK] + t.bridge.obstacle_mask[PILE_EDGE]
				+ t.bridge.obstacle_mask[PILE_BACK])
		var amounts: Dictionary = point["amounts"]
		if int(amounts[H.SAND]) == 2 * ONE:
			conserved += 1
		for r: Array in _requests_of_kind(t.world, KIND_SEDIMENT):
			requests.append([tick, r[0], r[2]])
			if r[0] == WASH_LANDING:
				if first_speed == 0:
					first_speed = _speed(t.bridge.readback, WASH_LANDING)
				offers_agree = offers_agree and r[1] == H.SAND and r[2] == _erosion_offer(t, WASH_LANDING)
				eroded += int(r[2])
		var sediment := 0
		for i in range(s.live):
			if s.particle(i, W_AMOUNT) > 0 and s.particle(i, W_KIND) == KIND_SEDIMENT:
				sediment += 1
				if s.cell_of_particle(i) % s.width < WASH_NOZZLE_X:
					downstream += 1
		peak = maxi(peak, sediment)
		for i in range(t.bridge.sent.size()):
			if t.bridge.sent.kind[i] == LiquidEdits.REMOVE:
				removes += 1
		if sediment > 0 or _owned(t.world, H.SAND, LIQUID) > 0 or int(t.bridge.ledger.handed.get(H.SAND, 0)) > 0:
			last_afloat = tick
	var sand: Array[int] = [_owned(t.world, H.SAND, POWDER), H.total_amount(t.world, H.SAND), t.world.powder_amount(PILE_EDGE),
		t.world.powder_amount(PILE_BACK)]
	var water: Array[int] = [H.total_amount(t.world, H.WATER), _twin_amount(t, H.WATER)]
	var ok := (settled_at_0 == 4 and requests == WASH_REQUESTS and not WASH_REQUESTS.is_empty() and offers_agree
		and first_speed == WASH_FIRST_SPEED and eroded > 0 and conserved == WASH_TICKS
		and sand == [2 * ONE, 2 * ONE, ONE - eroded, ONE] and water == [10 * RATE, 10 * RATE] and peak == WASH_SEDIMENT_PEAK
		and downstream == WASH_DOWNSTREAM and removes == WASH_REMOVES and last_afloat + 1 == WASH_BACK_TICK and last_afloat >= WASH_OFF_TICK
		and sky == 0 and books.is_empty() and t.state_hash() == WASH_HASH)
	var msg := ("expected the pile settled and masked at tick 0, the sediment requests [tick, taker, amount] = %s, each into "
		+ "cell 153 the rate law's figure on its tick's readback (the first at speed %d), the sand total %d at all 40 ticks, "
		+ "[sand as powder, sand in all, the edge cell's powder, the back cell's] = [%d, %d, ONE less the erosions, %d], "
		+ "[the world's water, the twin's] = [%d, %d], %d sediment particles at the most with %d counted left of column 9, %d "
		+ "removes, all sand powder from tick %d, nothing by the sky, the books ok and the hash %d; got settled %d, requests "
		+ "%s, offers agree %s, first speed %d, eroded %d, conserved at %d ticks, sand %s, water %s, peak %d, downstream %d, "
		+ "removes %d, last afloat %d, sky %d, books %s, hash %d") % [
			str(WASH_REQUESTS), WASH_FIRST_SPEED, 2 * ONE, 2 * ONE, 2 * ONE, ONE, 10 * RATE, 10 * RATE, WASH_SEDIMENT_PEAK,
			WASH_DOWNSTREAM, WASH_REMOVES, WASH_BACK_TICK, WASH_HASH, settled_at_0, str(requests), str(offers_agree), first_speed, eroded,
			conserved, str(sand), str(water), peak, downstream, removes, last_afloat, sky, str(books), t.state_hash()]
	var ticks_with := {}
	for r: Array in WASH_REQUESTS:
		ticks_with[r[0]] = true
	ok = ok and request_ticks == ticks_with.size() and mirror.is_empty()
	msg += ("; a request standing at %d hash points (the ticks of the rows above) and the mirror law of 7.4 at each of "
		+ "the %d; got %d with requests, mirror off %s") % [ticks_with.size(), WASH_TICKS, request_ticks, str(mirror)]
	return H.result("scenario_5_stream_washes_sand", ok, msg)


static func _test_scenario_figures(figures: Dictionary) -> Dictionary:
	## The fill figures of the six 16x12 scenes, pinned as figures and not
	## as bounds (ruling R137 of the plan's ledger, the safety item: a law
	## change that moves them is seen; the portion's bound itself is
	## CellWorld.PORTION_MAX_Q and is held elsewhere). Read at every hash
	## point of the scenes' own runs above (_note_figures: no scene is run
	## again), as Task 22a read them at 96x72 (LiquidScenarios96.
	## note_figures): the largest sum of a cell's merge slots and overflow
	## entries (the fill), the largest amount of one slot or entry (the
	## portion: one cell, one key), the most live particles in a cell
	## before the boundary's merge and split (the readback's counts) and
	## after it (the state at the hash point), and the largest live count,
	## each a row [fill, portion, count before, count after, live]. Every
	## row is pinned by replay (exact T1, T4: it detects a change and does
	## not prove the number), at 3593ca8's laws, again in the settling
	## plan's amendment Task A7 under stage 14b and again in amendment
	## 3's Task F6 under the flat law. What the rows say: under the flat
	## law a cell of three of the six scenes is over a cell at some hash
	## point, by 1674 q in the fill, 15_910 in the bubble's scene and
	## 39_228, 3.7 percent, in the wash (the largest fills 1_050_250,
	## 1_064_486 and 1_087_804; with 22 and 21 particles in a cell before
	## the merge mends them to 16). No law caps what advection carries
	## into a cell, and the flat law's four bounded phases a substep
	## relieve it over the next substeps where the first law's pass loop
	## (until amendment 3, 2026-12-26) ran to its end in the same
	## substep; amendment 3's design 8.3
	## (C33) bounds it while a scene moves by FRAC_ONE + SIZE_MAX_Q +
	## 256 = 1_310_976 and names it among its known limits (50, 51).
	## Under the stage's first law no cell of the six passed a cell at a
	## hash point (1_047_893, 1_048_576 and 1_048_575). The uneven
	## layer, the level layer and the calm pool stand at a cell,
	## 1_048_576, as before. The largest portion of the six is
	## 1_087_804, about a thirty-first of the bound's 33_554_432. The 96x72
	## scenes' rows are in tests/perf/liquids/REPORT.md (the figures of
	## every scenario), where the largest is the fill's 4_106_919 and a
	## held-on stream's
	## 8_126_465. Break: any law of the stream, the merge or the split
	## that moves a fill.
	var rows := {}
	for scene: String in figures:
		rows[scene] = LiquidScenarios96.figure_row(figures[scene]).slice(0, 5)
	var want := {
		"fill": SCENE_FIGURES_FILL, "uneven": SCENE_FIGURES_UNEVEN, "level": SCENE_FIGURES_LEVEL,
		"calm": SCENE_FIGURES_CALM, "bubble": SCENE_FIGURES_BUBBLE, "wash": SCENE_FIGURES_WASH,
	}
	var missing := PackedStringArray()
	for scene: String in want:
		if not rows.has(scene):
			missing.append(scene)
	if not missing.is_empty():
		return H.result("scenario_figures", false, "this test reads the figures the six scenario tests before it gather at their hash points and was handed none of %s: it cannot run alone, run the suite whole (run_tests)" % str(missing))
	var msg := "expected the scenes' rows [the largest fill of a cell, the largest portion, the most particles in a cell before the merge, after it, the largest live count] = %s; got %s" % [
		str(want), str(rows)]
	return H.result("scenario_figures", rows == want, msg)
