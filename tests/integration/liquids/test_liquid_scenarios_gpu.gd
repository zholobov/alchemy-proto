class_name TestLiquidScenariosGpu
extends RefCounted
## Integration test, windowed (liquids design 2026-11-02, sections 3, 6.4,
## 7.4, 8, 9 and 10: G1, G2, T2, T4, probe 7 and the user-approved
## scenario set "at 96x72 windowed"; plan Task 22a, ruling R128): the five
## acceptance scenarios at the game's size, in the sandbox's vessel
## (Vessel.build(CellWorld.new(), IRON)), whole ticks under CellTick on the
## GPU solver. Headless there is no device and the test is skipped with a
## counted SKIP line (LiquidParity.device_or_skip), never a silent pass.
## Every figure "pinned by replay" was read on a run of these functions
## and detects a change of a law; it does not prove the number (exact T1,
## T4). Since the settling plan's Task 20 the figures are taken from the
## twin, headless, judged by these functions on its own facts
## (tests/perf/liquids/scenarios_96_twin.gd, the runner that does it:
## the twin gives every figure but the device's count of readbacks that
## took the slow road, which it sets apart; the state the device reads
## back is the twin's, word for word), and the device is held to them.
## The scenes and the readers are LiquidScenarios96's; a scene is built
## on the tick fixture with a twin attached, as TestLiquidScenarios
## builds its 16x12 scenes, and a GPU solver is put where that twin
## stands (TestLiquidParityBoundary.on_device) before the first tick.
##
## What is read (facts): each scene is run to its last hash point with,
## at every hash point, the T2 identity of the bridge per substance and
## for the energy (LiquidTestHelpers.books_hold, chained), the mirror law
## of design 7.4 (LiquidTestHelpers.mirror_off_state), the substeps the
## tick before ran and skipped, and the state's particles. Every clause is
## an integer equality (judge).
##
## A hash is pinned only when it repeats (design T4, P5 and probe 7): the
## scene's GOLDEN_96_* constant is its CellTick.state_hash at its last
## hash point (a) on the run that reads every hash point, the tick's
## twelve substeps in one call; (b) on a second run with nothing read
## between the ticks and the substeps in six calls of two, the game's
## frames, with the same counts of substeps run and skipped; (c) with the
## solver's skip off, every substep run whatever the verdict, where (a)
## skipped a substep (the vacuity guard: (c) skips none); and on Metal and
## under --rendering-driver vulkan, the one constant passing on both.
##
## The scenes (SCENES; the design's scenario in brackets), with what holds
## at this size. The laws are those in force, the settle stage among them
## (the settling plan's Task 20): the four scenes the design's rest clauses
## are read on (fill, fill_10, laid_scaled, poured) meet every one of
## LiquidScenarios96.rest_clauses, the settling probe's own clauses, read
## on the device's facts; a rest clause that does not hold is a failure
## and is never weakened or labelled.
##   fill         [1] the scenes' spigot over the well, on for the design's
##                30 ticks, read for the design's 50 more. Met: the rates
##                handed, the water in the world and in the solver, the
##                books, the mirror, no gas, and every rest clause (at rest
##                and asleep within the 50 ticks, flat; judge_fill).
##   fill_10      [1] the 16x12 scene's own ten ticks: the pool comes to
##                rest within the design's 50 ticks and meets every rest
##                clause; asleep, no gas, the books closed.
##   laid         [2] water laid unevenly on mercury settles and rests
##                layered: every cell of row 68 but the last two (30 full
##                cells and 6 eighths in the 31st), the 16x12 scene's
##                shape at its right end, 70 ticks. Met: sorted, one
##                interface row, asleep.
##   laid_scaled  [2] the 16x12 scene's 6 eighths of the row as whole cells
##                from the left ledge (24 full cells and 6 eighths), 130
##                ticks: it rests layered and meets every rest clause;
##                nothing leaves by the sky and no air is trapped.
##   level        [2] the level laid row: a layered pool at rest stays at
##                rest, no particle ever moves.
##   poured       [2] the scenario as the design words it, the spigot's 30
##                ticks of water onto the mercury, 160 ticks: it rests
##                layered and meets every rest clause.
##   calm         [3] the floor row and the well laid full with the
##                pressure at 0, as the suite's pool is laid: the hash
##                repeats from the tick after the pressure reaches its
##                fixed point and nothing is dispatched.
##   calm_fixed   [3] the cauldron half full (rows 38 to 70, 19_016
##                particles) with the pressure at its fixed point: the hash
##                repeats from the first tick.
##   bubble       [4] a steam bubble trapped in the well reaches the
##                surface and joins the atmosphere with its amount and its
##                energy.
##   wash         [5] the stream beside a sand pile washes grains off its
##                edge, sediment travels downstream and returns to powder
##                with the sand conserved.
##   drop         a pool that comes to rest in the middle of a tick: a cell
##                of water dropped into the calm pool.
##   ledge        a pool at rest woken by a change of the obstacle mask
##                that moves it: sand painted onto a film's cell.
## And, apart: a save and a load mid-run on fill (save_load: design P6,
## T4), and what a pool at rest costs a device, on calm and calm_fixed
## with nothing read between the ticks (rest_costs: design 6.4; ruling
## R120 (3)).
## No clause is labelled UNMET: the settling plan's Task 20 took away the
## labels and their guards (stale_unmet) with the laws that met them.
## Break: any stage, apply or readback of the device that differs from the
## law by a word (a hash), a wake lost or made, a skip that is not exact
## (the counts, the hash of (b) or (c)), an edit or a spawn that leaves the
## books (a line of books), or a driver that computes another word than
## the other (the same constant fails on one of them).

const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const TEST_NAME := "liquid_scenarios_gpu"

const ONE := FixedMath.FRAC_ONE
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const RATE := L.POUR_RATE_Q
const KIND_GAS := LiquidConstants.KIND_GAS
const KIND_SEDIMENT := LiquidConstants.KIND_SEDIMENT
const POWDER := CellWorld.OWNER_POWDER
const GAS := CellWorld.OWNER_GAS
const LIQUID := CellWorld.OWNER_LIQUID
## The most differences a message lists.
const LISTED := 8
## The scenes: [name, ticks run, whether its liquid is laid by hand in the
## solver's state, whether its hash is read at every hash point].
## laid_scaled and poured run the settling probe's game ticks
## (SettlingScenes.GAME_TICKS, 130 and 160; ruling R312 of the settling
## plan's Task 20), so that their hashes are the twin's game run's. laid
## runs 70 (ruling R316): under the settle stage it is asleep from tick
## 61, and the old 60 was five ticks past the old law's 55.
const SCENES: Array[Array] = [
	["fill", 80, false, false], ["fill_10", 75, false, false], ["laid", 70, false, false], ["laid_scaled", 130, false, false],
	["level", 24, false, false], ["poured", 160, false, false], ["calm", 11, true, true], ["calm_fixed", 8, true, true],
	["bubble", 34, true, false], ["wash", 60, false, false], ["drop", 40, true, false], ["ledge", 32, true, false],
]
## The cells the scenes name: the well (48, 70), the floor cell over it
## and the air cell over that.
const WELL := 70 * 96 + 48
const OVER_WELL := 69 * 96 + 48
const ABOVE_POOL := 68 * 96 + 48
## Scenario 1, the design's figures: the spigot's last tick is 29 and the
## run reads 50 ticks more.
const FILL_OFF_TICK := 30
## The 16x12 scene's own figure.
const FILL_10_OFF_TICK := 10
## Scenario 2 as poured: the spigot on from the tick the laid scenes lay
## their water at, for scenario 1's 30 ticks.
const POURED_ON_TICK := 10
const POURED_OFF_TICK := 40
## Scenario 3's half-full pool: its top row. Rows 38 to 70 hold 2377 of
## the 4769 open cells under the rim.
const HALF_TOP_ROW := 38
## Scenario 4: the tick of the steam paint and the amount painted, an
## eighth of a cell (one particle), with its energy (derived in
## TestLiquidScenarios.scenario_4_bubble_to_atmosphere: 179).
const BUBBLE_TICK := 3
const BUBBLE_AMOUNT := FixedMath.FRAC_ONE / 8
const BUBBLE_ENERGY := 179
## Scenario 5: the stream's column, the cell it lands in, (57, 69), and
## the pile's two cells beside it at the right end of the floor row, (58,
## 69) and (59, 69), over the floor wall; the spigot's last tick is 29.
const WASH_NOZZLE_X := 57
const WASH_LANDING := 69 * 96 + 57
const PILE_EDGE := 69 * 96 + 58
const PILE_BACK := 69 * 96 + 59
## The cell left of the landing cell, (56, 69), over the floor wall: the
## first grain washed off (tick 16) rests there as powder, and it erodes
## into the landing cell beside the edge (judge_wash).
const WASH_RESTED := 69 * 96 + 56
const WASH_OFF_TICK := 30
## The drop: a cell of water painted at tick 5 into (48, 60), nine rows
## above the pool.
const DROP_TICK := 5
const DROP_CELL := 60 * 96 + 48
## The ledge: a film of three eighths, and four eighths of sand painted
## at tick 12 into (32, 68), with the cell above it, (32, 67).
const LEDGE_FILM := 3
const LEDGE_TICK := 12
const LEDGE_SAND := 4
const LEDGE_CELL := 68 * 96 + 32
const ABOVE_LEDGE := 67 * 96 + 32
## The tick fill is saved at (save_load): the spigot is on and the stream
## in flight, as at the suite's save.
const SAVE_TICK := 7

## The committed hashes (design T4: "committed golden hashes ... windowed,
## for the 96x72 scenarios"), each the scene's CellTick.state_hash at its
## last hash point. Re-taken at the settling plan's Task 20 (the settle
## stage in the substep), and again at settling amendment 3's Task F9 (the
## flat settle law in the device's substep, S33 at its boundary since
## Task F8): each is the twin's, run headless through these functions
## (tests/perf/liquids/scenarios_96_twin.gd, with the twin's skip on and
## off: the same hash), and the device holds it on Metal and under
## --rendering-driver vulkan. Of the twelve, level, calm and calm_fixed
## kept their hashes at F9, the nine others moved. A change means a law
## changed between the scene's inputs and the hash: the commit that
## changes a pin says which rule and why.
const GOLDEN_96_FILL := 4452960484574539233
const GOLDEN_96_FILL_10 := 1985780144133065405
const GOLDEN_96_LAID := 304710817385528841
const GOLDEN_96_LAID_SCALED := 5206497204118154441
const GOLDEN_96_LEVEL := 1545591180102074579
const GOLDEN_96_POURED := 4488589862486720545
const GOLDEN_96_CALM := -3305144201358942931
const GOLDEN_96_CALM_FIXED := 6659860000161495991
const GOLDEN_96_BUBBLE := 7954557432066216324
const GOLDEN_96_WASH := 782238095601321121
const GOLDEN_96_DROP := 5284935650632611803
const GOLDEN_96_LEDGE := -3208279467927922879
## Every figure below is pinned by replay, re-taken with the hashes at the
## settling plan's Task 20 and again at settling amendment 3's Task F9
## from the twin's run of these functions and held on the device (the
## records: tests/perf/liquids/settling/logs/device/task20.md and
## taskF9.md).
##
## fill (judge_fill), at the hash point of tick 79: the particles moving
## and the largest speed; [the tick from which every substep is skipped
## (-1: none to the run's end), the substeps run, skipped]; and [the top
## liquid row, its FLUID cells of 23, FLUID cells in all].
const FILL_MOVING := 0
const FILL_SPEED := 0
const FILL_SLEEP: Array = [69, 805, 143]
const FILL_FLAT: Array = [69, 23, 24]
## fill_10 (judge_fill_10): the tick whose hash point first finds every
## velocity 0, the substeps before it as [run, skipped], and [the top
## liquid row, its FLUID cells of 23, FLUID cells in all].
const FILL_10_STILL := 46
const FILL_10_REST: Array = [7, 5]
const FILL_10_FLAT: Array = [69, 0, 1]
## laid (judge_laid): the tick from which every substep is skipped, [the
## hash points at which a particle moved, the most at one], and the gas
## requests, [tick, cell, substance, amount, energy] (the settling layer
## closes over no air). The hash points at which a request stood are
## derived from them: the two paints' (the mercury's at tick 0, the
## water's at tick 10) and one for each trap, each at a tick of its own.
const LAID_ASLEEP := 62
const LAID_MOVED: Array[int] = [2, 4]
const LAID_TRAPS: Array = []
## laid_scaled (judge_laid_scaled): [the tick from which every substep is
## skipped, particles moving, the largest speed] at the last hash point;
## the largest speed at the hash points of ticks 10 to 87 and at tick 88
## (0: no burst at tick 88, where the old law erupted); the gas requests; the bridge's sky figures summed over the run; and
## [columns with water under mercury, cells holding both] at the end.
const LAID_SCALED_END: Array = [95, 0, 0]
const LAID_SCALED_BEFORE := 3795
const LAID_SCALED_BURST := 0
const LAID_SCALED_TRAPS: Array = []
const LAID_SCALED_SKY := 0
const LAID_SCALED_LAYERS: Array = [0, 0]
## level: the tick from which every substep is skipped.
const LEVEL_ASLEEP := 13
## poured (judge_poured): [the tick from which every substep is skipped,
## particles moving, the largest speed] at the last hash point, and
## [columns with water under mercury, cells holding both] there.
const POURED_END: Array = [77, 0, 0]
const POURED_LAYERS: Array = [0, 33]
## calm: the substeps the pool laid with its pressure at 0 runs before it
## sleeps (the first stores the hydrostatic pressure, the next finds
## nothing to store).
const CALM_SUBSTEPS := 2
## bubble (judge_bubble): the bubble's cell at the hash points of ticks 3
## to 5, and [the tick before whose hash point the pool came to rest, the
## substeps run before it, skipped]; and, observed (ruling R318), the
## SET_ENERGY edits at the hash points of ticks 3 to 6 by tick and the
## band [least, most] of their distance from the ambient energy of the
## cell's liquid, in ENERGY quanta.
const BUBBLE_CELLS: Array[int] = [WELL, OVER_WELL, OVER_WELL]
const BUBBLE_REST: Array[int] = [10, 3, 9]
const BUBBLE_SET_ENERGIES: Array[int] = [0, 1, 2, 12]
const BUBBLE_AMBIENT_BAND: Array[int] = [-19, 4]
## wash (judge_wash): the sediment requests [tick, cell, substance,
## amount, energy]; the landing cell's readback speed at the first; and
## [the most sediment particles at a hash point, those counted left of
## column 57 over the hash points, the removes sent, the tick from which
## all the sand is powder].
const WASH_REQUESTS: Array = [[16, 6681, 2, 44_521, 101_910], [20, 6681, 2, 40_427, 92_538], [20, 6681, 2, 40_427, 92_539],
	[22, 6679, 2, 4094, 9371], [24, 6679, 2, 2735, 6260], [25, 6679, 2, 369, 844], [31, 6681, 2, 280, 640], [31, 6681, 2, 280, 640],
	[34, 6679, 2, 710, 1625], [35, 6681, 2, 14_652, 33_538]]
const WASH_FIRST_SPEED := 118_737
const WASH_SEDIMENT: Array = [4, 49, 8, 45]
## drop (judge_drop): the live count at the hash points of ticks 5 to 10;
## [the hash points at which a particle moved, the most at one]; and [the
## tick before whose hash point the pool came to rest, the substeps run
## before it, skipped].
const DROP_LIVE: Array = [194, 196, 200, 204, 208, 212]
const DROP_MOVED: Array[int] = [3, 9]
const DROP_REST: Array[int] = [21, 3, 9]
## ledge (judge_ledge): the substeps of tick 12, the mask's tick, as [run,
## skipped]; the tick from which the pool is asleep again; the particles
## in the cell above the painted one at the hash point of tick 13
## (observed, ruling R317); and the energy the sand's paint enters with,
## derived:
## ambient_energy_of(524_288, sand) = mul_div(e_full, fine(524_288),
## fine(ONE)) with e_full = e_ambient(524_287) = (524_287 * 19_202_048) >>
## 22 = 2_400_251 (a full cell's thermal mass (2_621_440 * 209_715) >> 20 =
## 524_287), fine(ONE) = 536_870_400 and fine(524_288) = 268_435_200, half
## of it: floor(2_400_251 / 2) = 1_200_125.
const LEDGE_WOKEN: Array = [12, 0]
const LEDGE_ASLEEP := 26
const LEDGE_ABOVE := 2
const LEDGE_SAND_ENERGY := 1_200_125
## The save (save_load): the live particles at the hash point with
## tick_index 7, derived: the substeps of ticks 0 to 5 have run, twelve
## particles a tick, all still in flight and none merged.
const SAVE_LIVE := 72


static func run_test(_tree: SceneTree) -> Dictionary:
	var skip := LiquidParity.device_or_skip()
	if not skip.is_empty():
		skip["name"] = TEST_NAME
		return skip
	return check()


static func golden_of(scene_name: String) -> int:
	## The scene's committed hash.
	match scene_name:
		"fill":
			return GOLDEN_96_FILL
		"fill_10":
			return GOLDEN_96_FILL_10
		"laid":
			return GOLDEN_96_LAID
		"laid_scaled":
			return GOLDEN_96_LAID_SCALED
		"level":
			return GOLDEN_96_LEVEL
		"poured":
			return GOLDEN_96_POURED
		"calm":
			return GOLDEN_96_CALM
		"calm_fixed":
			return GOLDEN_96_CALM_FIXED
		"bubble":
			return GOLDEN_96_BUBBLE
		"wash":
			return GOLDEN_96_WASH
		"drop":
			return GOLDEN_96_DROP
		"ledge":
			return GOLDEN_96_LEDGE
	return 0


static func settling_eighths() -> Array[int]:
	## The layer of the scene `laid`: every cell of row 68 but the last
	## two, 30 full cells and 6 eighths in the 31st, 246 eighths (the 16x12
	## scene's shape at its right end: its 8 full cells and 2 eighths leave
	## the last two of eleven cells empty).
	var eighths: Array[int] = []
	for k in range(33):
		eighths.append(8 if k < 30 else (6 if k == 30 else 0))
	return eighths


static func scene(scene_name: String) -> CellTick:
	## The scene's CellTick before its first tick, a twin solver attached,
	## its events queued and its hand-laid particles in the twin's state.
	var t: CellTick = null
	match scene_name:
		"fill":
			t = C.fill_scene(FILL_OFF_TICK)
		"fill_10":
			t = C.fill_scene(FILL_10_OFF_TICK)
		"laid":
			t = C.laid_scene(settling_eighths())
		"laid_scaled":
			t = C.laid_scene(C.uneven_eighths())
		"level":
			t = C.laid_scene(C.level_eighths(8))
		"poured":
			t = C.poured_scene(POURED_ON_TICK, POURED_OFF_TICK)
		"calm":
			t = C.calm_scene(C.FLOOR_ROW, false)
		"calm_fixed":
			t = C.calm_scene(HALF_TOP_ROW, true)
		"bubble":
			t = C.bubble_scene(C.FLOOR_ROW, BUBBLE_TICK)
		"wash":
			var pile: Array[int] = [PILE_EDGE, PILE_BACK]
			t = C.wash_scene(WASH_NOZZLE_X, pile, WASH_OFF_TICK)
		"drop":
			t = C.drop_scene(DROP_TICK, DROP_CELL)
		"ledge":
			t = C.ledge_scene(LEDGE_FILM, LEDGE_TICK, LEDGE_SAND)
	return t


static func erosion_offer(t: CellTick, at: int) -> int:
	## Core 6.3's rate (HandoffPass) for sand beside the clear water of the
	## cell `at`, formed from the readback the tick's handoff pass read:
	## EROSION_RATE_TICK_Q * (v - v_crit) / v_crit, floored, with v =
	## isqrt(vel_x^2 + vel_y^2) and v_crit = critical_speed(sand, water);
	## 0 at or under the critical speed (TestLiquidScenarios._erosion_offer).
	var v := readback_speed(t, at)
	var v_crit := HandoffPass.critical_speed(t.props.density_q[H.SAND], t.props.density_q[H.WATER])
	if v <= v_crit:
		return 0
	return FixedMath.mul_div(LiquidConstants.EROSION_RATE_TICK_Q, v - v_crit, v_crit)


static func readback_speed(t: CellTick, at: int) -> int:
	## The length of the cell's velocity in the readback the tick's build
	## took, isqrt(vel_x^2 + vel_y^2).
	var vx := t.bridge.readback.vel_x[at]
	var vy := t.bridge.readback.vel_y[at]
	return FixedMath.isqrt(vx * vx + vy * vy)


static func obstacles(t: CellTick) -> int:
	## The cells of the obstacle mask the bridge last uploaded.
	var n := 0
	for word in t.bridge.obstacle_mask:
		n += word
	return n


static func facts(scene_name: String, t: CellTick, run: Dictionary, ticks: int, every_hash: bool) -> Dictionary:
	## Runs the scene's `ticks` ticks on the tick t (the solver it drives
	## is the caller's: a GPU solver in the test) from the run `run`
	## (LiquidScenarios96.begin) and returns what its hash points held, per
	## tick unless said: "rows" [substeps the tick before ran, skipped];
	## "moving", "speed", "live", "gas" and "sediment" the state's
	## particles (LiquidScenarios96's readers); "handed" the rate the
	## tick's apply handed the solver; "requests" every spawn request
	## standing, as [tick, cell, substance, kind, amount, energy] rows;
	## "removes" and "energies" the edits the apply sent, by kind; "active"
	## the cell world's active chunks; "top", "fluid_top" and "fluid" the
	## highest row holding a particle, the cells typed FLUID in it and in
	## the grid; "hashes" the state hash where every_hash asks for it;
	## "gas_at" [tick, cell, substance, amount, energy] for every gas
	## particle; "credits" [tick, cell, substance, amount, energy] for
	## every escaped entry the tick's build credited; "sky" what left by
	## the sky and "in_walls" the particles standing in wall cells, both
	## summed over the run; "books" and "mirror" the failed identities and
	## the hash points at which the mirror law was off; "figures" the
	## figures of plan Task 22a (LiquidScenarios96.FIGURES); "messages" the
	## ticks' messages; and of the last hash point "hash" (CellTick.
	## state_hash), "hash_agrees" (LiquidScenarios96.hash_of on the state
	## read there gives the same), "water", "mercury" and "steam" as [the
	## world's, the solver's], "layers", "readings" (LiquidScenarios96.
	## rest_readings of the state there, what rest_clauses reads), "run"
	## [substeps run, skipped, readbacks built]. A scene's own facts are
	## under "own" (bubble_own, wash_own, ledge_own, and at the end the
	## bubble's "owned", the world's gas-owned steam, and "handed", the
	## steam the last tick's ledger holds as handed, the wash's "sand",
	## [sand as powder, sand in all, the edge cell's powder, the back
	## cell's], and the ledge's "sand", the sand as powder).
	var f := {"rows": [], "moving": [], "speed": [], "live": [], "gas": [], "sediment": [], "handed": [], "requests": [], "removes": [],
		"energies": [], "active": [], "top": [], "fluid_top": [], "fluid": [], "hashes": [], "gas_at": [], "credits": [], "sky": 0,
		"in_walls": 0, "messages": PackedStringArray(), "own": {}}
	var last: LiquidState = null
	for _n in range(ticks):
		var at := C.advance(t, run)
		var s: LiquidState = at["state"]
		var index: int = at["tick"]
		last = s
		f["rows"].append([at["ran"], at["skipped"]])
		f["moving"].append(C.moving(s))
		f["speed"].append(C.largest_speed(s))
		f["live"].append(s.live)
		f["gas"].append(C.of_kind(s, KIND_GAS))
		f["sediment"].append(C.of_kind(s, KIND_SEDIMENT))
		var on: bool = s.spigot["on"]
		f["handed"].append(int(s.spigot["rate_q"]) if on else 0)
		for r: Dictionary in t.world.spawn_requests:
			f["requests"].append([index, int(r["cell"]), int(r["substance"]), int(r["kind"]), int(r["amount"]), int(r["energy"])])
		var removes := 0
		for i in range(t.bridge.sent.size()):
			if t.bridge.sent.kind[i] == LiquidEdits.REMOVE:
				removes += 1
		f["removes"].append(removes)
		f["energies"].append(t.bridge.sent.size() - removes)
		f["active"].append(t.sleep.active_count())
		var top := C.top_liquid_row(s)
		f["top"].append(top)
		f["fluid_top"].append(C.fluid_cells(s, top))
		f["fluid"].append(C.fluid_cells(s))
		if every_hash:
			f["hashes"].append(C.hash_of(t, s))
		for i in range(s.live):
			if s.particle(i, C.W_AMOUNT) > 0 and s.particle(i, C.W_KIND) == KIND_GAS:
				f["gas_at"].append([index, s.cell_of_particle(i), s.particle(i, C.W_SUBSTANCE), s.particle(i, C.W_AMOUNT),
					s.particle(i, LiquidConstants.W_ENERGY)])
		var readback := t.bridge.readback
		for k in range(readback.escaped_cell.size()):
			f["credits"].append([index, readback.escaped_cell[k], readback.escaped_substance[k], int(readback.escaped_amount[k]),
				int(readback.escaped_energy[k])])
		f["sky"] = int(f["sky"]) + C.sky_out(t)
		f["in_walls"] = int(f["in_walls"]) + C.in_walls(t, s)
		var messages: PackedStringArray = f["messages"]
		messages.append_array(t.messages)
		f["messages"] = messages
		match scene_name:
			"bubble":
				bubble_own(t, index, f["own"])
			"wash":
				wash_own(t, s, index, f["own"])
			"ledge":
				ledge_own(t, s, index, f["own"])
	f["books"] = run["books"]
	f["mirror"] = run["mirror"]
	f["figures"] = C.figure_row(run["figures"])
	f["hash"] = t.state_hash()
	f["hash_agrees"] = last != null and C.hash_of(t, last) == f["hash"]
	f["water"] = [H.total_amount(t.world, H.WATER), C.amount_of(last, H.WATER)]
	f["mercury"] = [H.total_amount(t.world, H.MERCURY), C.amount_of(last, H.MERCURY)]
	f["steam"] = [H.total_amount(t.world, H.STEAM), C.amount_of(last, H.STEAM)]
	f["layers"] = C.layers(t, last)
	f["readings"] = C.rest_readings(last)
	f["run"] = [t.solver.substeps_run(), t.solver.substeps_skipped(), t.solver.readbacks_run()]
	var on_device := t.solver as LiquidGpuSolver
	f["slow"] = -1 if on_device == null else on_device.readbacks_slow()
	match scene_name:
		"bubble":
			f["own"]["owned"] = C.owned(t, H.STEAM, GAS)
			f["own"]["handed"] = int(t.bridge.ledger.handed.get(H.STEAM, 0))
		"wash":
			f["own"]["sand"] = [C.owned(t, H.SAND, POWDER), H.total_amount(t.world, H.SAND), t.world.powder_amount(PILE_EDGE),
				t.world.powder_amount(PILE_BACK)]
		"ledge":
			f["own"]["sand"] = C.owned(t, H.SAND, POWDER)
	return f


static func bubble_own(t: CellTick, index: int, own: Dictionary) -> void:
	## The bubble scene's own facts at one hash point: "net", the sum of
	## the gas ledger's sky net of steam over the ticks; at the paint's
	## tick "trap", [the world's steam, the steam handed], "well", the
	## well's energy, and "logged", the paint as the tick logged it; and
	## at the hash points of the ticks the bubble lives in and is credited
	## at (BUBBLE_TICK to BUBBLE_TICK + BUBBLE_CELLS.size()) "set_energy",
	## a row [tick, cell, figure, the cell's liquid_energy_share, whether
	## its world holds liquid and gas both, the figure less the ambient
	## energy of the cell's liquid] for every SET_ENERGY the tick's apply
	## sent, the ambient energy being ambient_energy_of summed over the
	## cell's liquid-owned portions (its water, and the bubble's steam
	## where it stands).
	own["net"] = int(own.get("net", 0)) + t.gas.ledger.net(H.STEAM)
	if index >= BUBBLE_TICK and index <= BUBBLE_TICK + BUBBLE_CELLS.size():
		var rows: Array = own.get("set_energy", [])
		var sent := t.bridge.sent
		for k in range(sent.size()):
			if sent.kind[k] != LiquidEdits.SET_ENERGY:
				continue
			var cell := sent.cell[k]
			var ambient := 0
			var base := cell * CellWorld.SLOTS
			for slot in range(t.world.count[cell]):
				if t.world.owner[base + slot] == LIQUID:
					ambient += t.world.ambient_energy_of(t.world.amount[base + slot], t.world.substance[base + slot], t.props)
			var both := t.world.owner_amount(cell, LIQUID) > 0 and t.world.gas_quantity(cell) > 0
			rows.append([index, cell, int(sent.a[k]), t.world.liquid_energy_share(cell, t.props), both, int(sent.a[k]) - ambient])
		own["set_energy"] = rows
	if index == BUBBLE_TICK:
		own["trap"] = [H.total_amount(t.world, H.STEAM), int(t.bridge.ledger.handed.get(H.STEAM, 0))]
		own["well"] = t.world.energy[WELL]
		own["logged"] = t.inputs[0]


static func wash_own(t: CellTick, s: LiquidState, index: int, own: Dictionary) -> void:
	## The wash scene's own facts at one hash point: at tick 0 "settled",
	## the pile's two settled flags and its two obstacle words summed;
	## "conserved", the hash points at which the world's sand and the sand
	## handed are two cells; for every sediment request into the landing
	## cell "offers_agree", whether it is the rate law's figure on the
	## tick's readback (erosion_offer), "eroded", their sum, and
	## "first_speed", the landing cell's readback speed at the first;
	## "downstream", the sediment particles in columns left of the
	## stream's, summed over the hash points; "last_afloat", the last
	## tick at which a sediment particle lives, the world holds
	## liquid-owned sand or sand is handed; and "falls", at each hash
	## point with a request into the landing cell, [tick, the edge cell's
	## powder lost since the hash point before, WASH_RESTED's] (each
	## powder cell erodes one portion a tick: the requests' senders).
	if index == 0:
		own["settled"] = (t.world.settled[PILE_EDGE] + t.world.settled[PILE_BACK] + t.bridge.obstacle_mask[PILE_EDGE]
			+ t.bridge.obstacle_mask[PILE_BACK])
		own["conserved"] = 0
		own["offers_agree"] = true
		own["eroded"] = 0
		own["first_speed"] = 0
		own["downstream"] = 0
		own["last_afloat"] = -1
		own["falls"] = []
		own["powder"] = [0, 0]
	var powder: Array[int] = [t.world.powder_amount(PILE_EDGE), t.world.powder_amount(WASH_RESTED)]
	var into_landing := false
	var handed := int(t.bridge.ledger.handed.get(H.SAND, 0))
	if H.total_amount(t.world, H.SAND) + handed == 2 * ONE:
		own["conserved"] = int(own["conserved"]) + 1
	for r: Array in C.requests_of_kind(t, KIND_SEDIMENT):
		if r[0] == WASH_LANDING:
			if int(own["first_speed"]) == 0:
				own["first_speed"] = readback_speed(t, WASH_LANDING)
			own["offers_agree"] = bool(own["offers_agree"]) and r[1] == H.SAND and r[2] == erosion_offer(t, WASH_LANDING)
			own["eroded"] = int(own["eroded"]) + int(r[2])
			into_landing = true
	if into_landing:
		var held: Array = own["powder"]
		own["falls"].append([index, int(held[0]) - powder[0], int(held[1]) - powder[1]])
	own["powder"] = powder
	var sediment := 0
	for i in range(s.live):
		if s.particle(i, C.W_AMOUNT) > 0 and s.particle(i, C.W_KIND) == KIND_SEDIMENT:
			sediment += 1
			if s.cell_of_particle(i) % s.width < WASH_NOZZLE_X:
				own["downstream"] = int(own["downstream"]) + 1
	if sediment > 0 or C.owned(t, H.SAND, LIQUID) > 0 or handed > 0:
		own["last_afloat"] = index


static func ledge_own(t: CellTick, s: LiquidState, index: int, own: Dictionary) -> void:
	## The ledge scene's own facts: "cells", [the particles in the painted
	## cell, in the cell above it] at each hash point from the tick before
	## the paint to the tick after it; "mask", the obstacle cells at those
	## three; and at the paint's tick "painted", [the cell's settled flag,
	## its powder, its room, the requests standing] and "logged", the
	## paint as the tick logged it.
	if index < LEDGE_TICK - 1 or index > LEDGE_TICK + 1:
		return
	if index == LEDGE_TICK - 1:
		own["cells"] = []
		own["mask"] = []
	own["cells"].append([C.count_in(s, LEDGE_CELL), C.count_in(s, ABOVE_LEDGE)])
	own["mask"].append(obstacles(t))
	if index == LEDGE_TICK:
		own["painted"] = [t.world.settled[LEDGE_CELL], t.world.powder_amount(LEDGE_CELL), t.world.room(LEDGE_CELL), t.world.spawn_requests.size()]
		own["logged"] = t.inputs[0]


static func still_tick(f: Dictionary, after: int) -> int:
	## The first tick past `after` whose hash point finds every particle at
	## velocity (0, 0); -1 when there is none.
	var moving: Array = f["moving"]
	for index in range(after + 1, moving.size()):
		if moving[index] == 0:
			return index
	return -1


static func asleep_from(f: Dictionary) -> int:
	## The tick before whose hash point all twelve substeps were first
	## skipped, as before every later one; -1 when the run does not end
	## asleep.
	var rows: Array = f["rows"]
	var from := -1
	for index in range(rows.size()):
		if rows[index] == [0, SUBSTEPS]:
			if from < 0:
				from = index
		else:
			from = -1
	return from


static func moving_ticks(f: Dictionary) -> Array[int]:
	## [the hash points at which a particle has a velocity, the most
	## particles moving at one].
	var ticks := 0
	var peak := 0
	for count: int in f["moving"]:
		if count > 0:
			ticks += 1
		peak = maxi(peak, count)
	return [ticks, peak]


static func request_ticks(f: Dictionary) -> int:
	## The hash points at which a spawn request stood.
	var seen := {}
	for r: Array in f["requests"]:
		seen[r[0]] = true
	return seen.size()


static func requests_of(f: Dictionary, kind: int) -> Array:
	## The run's requests of the kind as [tick, cell, substance, amount,
	## energy] rows.
	var rows := []
	for r: Array in f["requests"]:
		if r[3] == kind:
			rows.append([r[0], r[1], r[2], r[4], r[5]])
	return rows


static func handed_as(on_ticks: int, ticks: int, from: int = 0) -> Array:
	## The rates a spigot of the scenes' rate hands: RATE at the ticks from
	## `from` to from + on_ticks - 1 and 0 at the others of `ticks`.
	var handed := []
	for index in range(ticks):
		handed.append(RATE if index >= from and index < from + on_ticks else 0)
	return handed


static func floor_interface() -> Array[int]:
	## The interface of a layered pool on the full mercury row: in each of
	## the 23 columns 37 to 59 the lowest water in row 68 and the highest
	## mercury in row 69.
	var want: Array[int] = []
	for x in range(37, 60):
		want.append_array([x, C.LEDGE_ROW, C.FLOOR_ROW])
	return want


static func rest_row(f: Dictionary, after: int) -> Array[int]:
	## [the first tick past `after` before whose hash point a substep was
	## slept through, the substeps run before that hash point, those slept
	## through]: where a pool that tick `after` set moving came to rest;
	## [-1, 0, 0] when no later tick's substeps were slept through.
	var rows: Array = f["rows"]
	for index in range(after + 1, rows.size()):
		var row: Array = rows[index]
		if row[1] > 0:
			var found: Array[int] = [index, int(row[0]), int(row[1])]
			return found
	return [-1, 0, 0]


static func expect(failures: PackedStringArray, label: String, what: String, got: Variant, want: Variant) -> void:
	## One clause: got == want, else a line "label: what: expected want,
	## got got".
	if got != want:
		failures.append("%s: %s: expected %s, got %s" % [label, what, str(want), str(got)])


static func judge_common(scene_name: String, f: Dictionary, failures: PackedStringArray) -> void:
	## What every scene holds: the books closed at every tick, the mirror
	## law at every hash point, no particle in a wall cell at any, the
	## readers' hash equal to CellTick.state_hash at the last tick, no
	## message from any tick, and no readback that took the slow road
	## (rulings R153 (7) and R154 (7) of the plan's ledger: a readback the
	## buffer does not hold whole reads the whole state back, a read of
	## the capacity; none of the twelve scenes makes one, and a scene that
	## came to make one would pay it at a tick).
	expect(failures, scene_name, "the T2 identities that failed", f["books"], PackedStringArray())
	expect(failures, scene_name, "the hash points at which the mirror law was off", f["mirror"], PackedStringArray())
	expect(failures, scene_name, "particles in wall cells, summed over the hash points", f["in_walls"], 0)
	expect(failures, scene_name, "the hash formed from the state read equals CellTick.state_hash", f["hash_agrees"], true)
	expect(failures, scene_name, "the ticks' messages", f["messages"], PackedStringArray())
	expect(failures, scene_name, "the readbacks that took the slow road", f["slow"], 0)


static func judge_fill(f: Dictionary, failures: PackedStringArray) -> void:
	## Scenario 1 at the design's figures: the scenes' spigot (half a cell
	## a tick, aimed down at a cell a tick) in the rim row's cell over the
	## well, (48, 12), on from tick 0 and off from tick 30, read for 50
	## ticks more: 80 ticks.
	##
	## Met. Derived as for the 16x12 scene (TestLiquidScenarios.
	## golden_scene_shape): the nozzle's cell is open air, 57 rows above
	## the pool, and holds the stream's own tail alone, 218_454 of its
	## cell, so ruling R74 cuts no tick: the thirty applies hand 524_288
	## each and the scene holds 30 * 524_288 = 15_728_640 of water,
	## fifteen cells, in the world and in the solver. Nothing leaves by
	## the sky, the books and the mirror law hold at each of the 80 hash
	## points, the pour raises no gas request and the solver holds no gas
	## particle at the end.
	##
	## Met, the rest clauses of the design ("within 50 more ticks every
	## particle velocity is 0, the solver is asleep ... and the top liquid
	## row is flat"): LiquidScenarios96.rest_clauses, every one met (the
	## settling plan's Task 20, which took the UNMET labels away). Pinned
	## by replay, beside them: at the hash point of tick 79 FILL_MOVING
	## particles move, the fastest at FILL_SPEED; the tick from which every
	## substep is skipped and the run's substeps as run and skipped
	## (FILL_SLEEP); and the top liquid row with its FLUID cells and the
	## grid's (FILL_FLAT). Fifteen cells are the well and the floor row's
	## 23 at 14 / 23: the stream falls 57 rows here and lands at eight
	## cells a tick, and the settle stage levels what lands.
	judge_common("fill", f, failures)
	var end: int = f["rows"].size() - 1
	expect(failures, "fill", "the rates handed", f["handed"], handed_as(FILL_OFF_TICK, end + 1))
	expect(failures, "fill", "[the world's water, the solver's]", f["water"], [30 * RATE, 30 * RATE])
	expect(failures, "fill", "what left by the sky", f["sky"], 0)
	expect(failures, "fill", "[gas requests, gas particles at the end]", [requests_of(f, KIND_GAS).size(), f["gas"][end]], [0, 0])
	expect(failures, "fill", "the rest clauses not met (LiquidScenarios96.rest_clauses)", C.rest_clauses("fill", f), PackedStringArray())
	expect(failures, "fill", "[particles moving, the largest speed] at the hash point of tick 79", [f["moving"][end], f["speed"][end]],
		[FILL_MOVING, FILL_SPEED])
	expect(failures, "fill", "[the tick from which every substep is skipped, substeps run, skipped]", [asleep_from(f), f["run"][0], f["run"][1]],
		FILL_SLEEP)
	expect(failures, "fill", "[the top liquid row, its FLUID cells, FLUID cells in all]", [f["top"][end], f["fluid_top"][end], f["fluid"][end]],
		FILL_FLAT)


static func judge_fill_10(f: Dictionary, failures: PackedStringArray) -> void:
	## Scenario 1 with the 16x12 scene's own events: the same spigot on
	## from tick 0 and off from tick 10, 75 ticks. The ten applies hand
	## 524_288 each: 5_242_880 of water, five cells, in the world and in
	## the solver; nothing by the sky; the books and the mirror at each
	## tick; no gas request and no gas particle.
	##
	## Met: LiquidScenarios96.rest_clauses, every one (the settling plan's
	## Task 20). Pinned by replay: the pool comes to rest. The hash point
	## of tick FILL_10_STILL is the first after the spigot stops at which
	## every velocity is (0, 0); the substeps before it ran FILL_10_REST[0]
	## and slept through FILL_10_REST[1], and the twelve substeps of every
	## tick after it are skipped to the run's end. Under the settle stage
	## the rest falls at a tick's edge (twelve run, none slept through);
	## the rest in the middle of a tick is the scene drop's to show. Five
	## cells are the well and a film of 4 / 23 of a cell on the floor row,
	## under the half cell that types a cell FLUID, so the top liquid row,
	## row 69, holds FILL_10_FLAT[1] FLUID cells of its 23 and the grid
	## FILL_10_FLAT[2], the well.
	judge_common("fill_10", f, failures)
	var end: int = f["rows"].size() - 1
	expect(failures, "fill_10", "the rates handed", f["handed"], handed_as(FILL_10_OFF_TICK, end + 1))
	expect(failures, "fill_10", "[the world's water, the solver's]", f["water"], [10 * RATE, 10 * RATE])
	expect(failures, "fill_10", "what left by the sky", f["sky"], 0)
	expect(failures, "fill_10", "[gas requests, gas particles at the end, particles moving at the end]",
		[requests_of(f, KIND_GAS).size(), f["gas"][end], f["moving"][end]], [0, 0, 0])
	var still := still_tick(f, FILL_10_OFF_TICK)
	expect(failures, "fill_10", "the rest clauses not met (LiquidScenarios96.rest_clauses)", C.rest_clauses("fill_10", f), PackedStringArray())
	expect(failures, "fill_10", "[the first tick at rest, asleep from, the substeps before the first tick at rest as run and skipped]",
		[still, asleep_from(f), f["rows"][still] if still >= 0 else []], [FILL_10_STILL, FILL_10_STILL + 1, FILL_10_REST])
	expect(failures, "fill_10", "[the top liquid row, its FLUID cells, FLUID cells in all]",
		[f["top"][end], f["fluid_top"][end], f["fluid"][end]], FILL_10_FLAT)
	if FILL_10_STILL < 0:
		failures.append("fill_10: the pins say the pool does not come to rest: the scene does not show its scenario")


static func judge_laid(scene_name: String, f: Dictionary, eighths: int, asleep: int, moved: Array[int], requests: int, failures: PackedStringArray) -> void:
	## A laid scene that ends layered and asleep (laid, level), as
	## TestLiquidScenarios reads its two: no column with a water particle
	## under its highest mercury particle and no cell holding both; the
	## interface one row, the lowest water in row 68 and the highest
	## mercury in row 69 in each of the 23 columns 37 to 59, mercury in
	## rows 69 and 70 alone; every substep skipped from tick `asleep` to
	## the run's end, where no particle has a velocity; `moved` the hash
	## points at which a particle moved and the most at one; `requests`
	## the hash points at which a request stood; the world and the solver
	## each holding `eighths` eighths of water and 24 cells of mercury.
	judge_common(scene_name, f, failures)
	var end: int = f["rows"].size() - 1
	var layers: Dictionary = f["layers"]
	expect(failures, scene_name, "[columns with water under mercury, cells holding both, asleep from, particles moving at the end]",
		[layers["unsorted"], layers["mixed"], asleep_from(f), f["moving"][end]], [0, 0, asleep, 0])
	expect(failures, scene_name, "[hash points with a particle moving, the most moving at one]", moving_ticks(f), moved)
	expect(failures, scene_name, "hash points with a request", request_ticks(f), requests)
	expect(failures, scene_name, "[column, the lowest water row, the highest mercury row]", layers["interface"], floor_interface())
	expect(failures, scene_name, "the rows holding mercury", layers["mercury_rows"], [C.FLOOR_ROW, C.WELL_ROW])
	expect(failures, scene_name, "[the world's water, the solver's]", f["water"], [eighths * (ONE / 8), eighths * (ONE / 8)])
	expect(failures, scene_name, "[the world's mercury, the solver's]", f["mercury"], [24 * ONE, 24 * ONE])
	expect(failures, scene_name, "what left by the sky", f["sky"], 0)


static func judge_laid_scaled(f: Dictionary, failures: PackedStringArray) -> void:
	## Scenario 2's layer scaled from the 16x12 scene: mercury painted in
	## the well and the floor row at tick 0, 24 cells, and at tick 10 six
	## eighths of row 68, 198 eighths of water, as whole cells from the
	## left ledge (24 full cells, 6 eighths in the 25th, eight cells
	## empty); 130 ticks (ruling R312).
	##
	## Met: LiquidScenarios96.rest_clauses, every one (at rest within the
	## scenario's window of the paint, layered; the settling plan's Task
	## 20, which took the UNMET labels away). Pinned by replay: [the tick
	## from which every substep is skipped, particles moving at the end,
	## the largest speed at the end] (LAID_SCALED_END); the largest speed
	## at the hash points of ticks 10 to 87 and at tick 88
	## (LAID_SCALED_BEFORE; LAID_SCALED_BURST, 0: under the settle stage
	## nothing moves at tick 88, where the old law's eruption threw the
	## layer at the speed cap, so the pin holds that no burst comes); the
	## gas requests (LAID_SCALED_TRAPS: the settling layer closes over no
	## air); what left by the bridge's sky figures (LAID_SCALED_SKY); and
	## [columns with water under mercury, cells holding both] at the end
	## (LAID_SCALED_LAYERS). Met with them: the books and the mirror law at
	## each of the 130 hash points, no particle in a wall cell, the water
	## and the mercury whole in the world and in the solver (nothing left
	## by the sky).
	judge_common("laid_scaled", f, failures)
	var end: int = f["rows"].size() - 1
	expect(failures, "laid_scaled", "the rest clauses not met (LiquidScenarios96.rest_clauses)", C.rest_clauses("laid_scaled", f), PackedStringArray())
	expect(failures, "laid_scaled", "[the tick from which every substep is skipped, particles moving at the end, the largest speed at the end]",
		[asleep_from(f), f["moving"][end], f["speed"][end]], LAID_SCALED_END)
	var before := 0
	for index in range(C.LAID_TICK, 88):
		before = maxi(before, f["speed"][index])
	expect(failures, "laid_scaled", "[the largest speed at the hash points of ticks 10 to 87, at tick 88]", [before, f["speed"][88]], [LAID_SCALED_BEFORE, LAID_SCALED_BURST])
	expect(failures, "laid_scaled", "the gas requests [tick, cell, substance, amount, energy]", requests_of(f, KIND_GAS), LAID_SCALED_TRAPS)
	expect(failures, "laid_scaled", "what left by the sky, amounts and energy summed over the run", f["sky"], LAID_SCALED_SKY)
	expect(failures, "laid_scaled", "[the world's water, the solver's]", f["water"], [198 * (ONE / 8), 198 * (ONE / 8)])
	expect(failures, "laid_scaled", "[the world's mercury, the solver's]", f["mercury"], [24 * ONE, 24 * ONE])
	var layers: Dictionary = f["layers"]
	expect(failures, "laid_scaled", "the layering at the end: [columns with water under mercury, cells holding both]", [layers["unsorted"], layers["mixed"]],
		LAID_SCALED_LAYERS)


static func judge_poured(f: Dictionary, failures: PackedStringArray) -> void:
	## Scenario 2 as the design words it, water poured onto mercury:
	## mercury painted in the well and the floor row at tick 0, 24 cells,
	## and the scenes' spigot over the well on from tick 10 and off from
	## tick 40, fifteen cells of water; 160 ticks (ruling R312). Met: the
	## thirty applies of ticks 10 to 39 hand 524_288 each (the nozzle's
	## cell is open air), the world and the solver each hold 15_728_640 of
	## water and 25_165_824 of mercury, nothing leaves by the sky, the
	## books and the mirror law hold at each of the 160 hash points, and
	## LiquidScenarios96.rest_clauses, every one (at rest within the
	## scenario's window of the spigot's last tick, layered; the settling
	## plan's Task 20, which took the UNMET labels away). Pinned by
	## replay: [the tick from which every substep is skipped, particles
	## moving at the end, the largest speed at the end] (POURED_END), and
	## [columns with water under their highest mercury, cells holding
	## both] at the end (POURED_LAYERS: the cells of the interface row
	## hold both, within the rest clauses' grain).
	judge_common("poured", f, failures)
	var end: int = f["rows"].size() - 1
	expect(failures, "poured", "the rates handed", f["handed"], handed_as(POURED_OFF_TICK - POURED_ON_TICK, end + 1, POURED_ON_TICK))
	expect(failures, "poured", "[the world's water, the solver's]", f["water"], [30 * RATE, 30 * RATE])
	expect(failures, "poured", "[the world's mercury, the solver's]", f["mercury"], [24 * ONE, 24 * ONE])
	expect(failures, "poured", "what left by the sky", f["sky"], 0)
	expect(failures, "poured", "the rest clauses not met (LiquidScenarios96.rest_clauses)", C.rest_clauses("poured", f), PackedStringArray())
	expect(failures, "poured", "[the tick from which every substep is skipped, particles moving at the end, the largest speed at the end]",
		[asleep_from(f), f["moving"][end], f["speed"][end]], POURED_END)
	var layers: Dictionary = f["layers"]
	expect(failures, "poured", "the layering at the end: [columns with water under mercury, cells holding both]", [layers["unsorted"], layers["mixed"]],
		POURED_LAYERS)


static func judge_calm(scene_name: String, f: Dictionary, first: int, substeps: int, cells: int, failures: PackedStringArray) -> void:
	## Scenario 3 on one of its two pools: `cells` open cells laid full of
	## water at rest, eight particles a cell. The hash at the hash points
	## from tick `first` on is the scene's committed hash, each of them
	## (the pool laid with its pressure at the fixed point repeats from
	## the first tick, 0; the one laid with its pressure at 0 from the
	## tick after its pressure reaches the fixed point, 1, tick 0's hash
	## being another). The substeps of tick 0 run `substeps` and sleep
	## through the rest, and nothing runs after them: the rows [substeps
	## run, skipped] of the run are [0, 0], then [substeps, 12 -
	## substeps], then [0, 12] at every tick; the solver built two
	## readbacks, tick 0's and tick 1's, and hands the held one back at
	## every later tick. No particle has a velocity at any hash point, no
	## chunk of the cell world is active from tick 2 on, nothing leaves by
	## the sky, and the world and the solver hold `cells` cells of water.
	judge_common(scene_name, f, failures)
	var ticks: int = f["rows"].size()
	var hashes: Array = f["hashes"]
	var want_hashes := []
	for _index in range(first, ticks):
		want_hashes.append(golden_of(scene_name))
	expect(failures, scene_name, "the hashes of the hash points from tick %d on" % first, hashes.slice(first), want_hashes)
	if first > 0 and hashes[0] == golden_of(scene_name):
		failures.append("%s: tick 0's hash is the repeated one, with the pressure not yet solved" % scene_name)
	var want_rows := [[0, 0], [substeps, SUBSTEPS - substeps]]
	for _index in range(2, ticks):
		want_rows.append([0, SUBSTEPS])
	expect(failures, scene_name, "the rows [substeps run, skipped] of the ticks", f["rows"], want_rows)
	expect(failures, scene_name, "[substeps run, skipped, readbacks built] in all", f["run"], [substeps, (ticks - 1) * SUBSTEPS - substeps, 2])
	expect(failures, scene_name, "[hash points with a particle moving, the most moving at one]", moving_ticks(f), [0, 0])
	var active: Array = f["active"]
	var awake := 0
	for index in range(2, ticks):
		awake += active[index]
	expect(failures, scene_name, "[active chunks summed from tick 2 on, live particles, what left by the sky]", [awake, f["live"][ticks - 1], f["sky"]],
		[0, 8 * cells, 0])
	expect(failures, scene_name, "[the world's water, the solver's]", f["water"], [cells * ONE, cells * ONE])


static func judge_bubble(f: Dictionary, failures: PackedStringArray) -> void:
	## Scenario 4: a steam bubble trapped at the bottom of the pool reaches
	## the surface and joins the atmosphere with its amount and its energy,
	## and the books close. The calm pool of the floor row and the well
	## (192 particles, at rest from tick 1 as the scene calm shows) with
	## one paint event: steam ONE / 8 = 131_072 as gas into the well (48,
	## 70) at tick 3; 34 ticks.
	##
	## Derived as in TestLiquidScenarios.scenario_4_bubble_to_atmosphere,
	## whose figures do not depend on the grid's size: the paint enters
	## 131_072 at ambient_energy_of = 179, logged; the well is closed (no
	## room, a cell of water), so the gas pass of the same tick traps the
	## steam as one request [the well, steam, 131_072, 179] and the well
	## keeps its water's 4_800_512; the world then holds no steam and the
	## steam is handed. The bubble's entry moves water, not heat (the
	## settle stage relieves the well and levels the surface it lifts), so
	## the pool's moved cells are sent their energy again: every SET_ENERGY
	## of the ticks the bubble lives in and is credited at lands on a cell
	## whose world holds liquid beside gas and carries that cell's
	## liquid_energy_share at the hash point, as the headless scenario 4
	## holds it (TestLiquidScenarios.scenario_4_bubble_to_atmosphere). No
	## heat is moved: the books' energy identity (judge_common, "the T2
	## identities that failed") holds the total at every tick. The particle
	## carries the trap's 179 to the surface (the gas particles' rows
	## below). It converts
	## in the air cell over the pool's column, (48, 68), and the build of
	## the next tick credits that cell's atmosphere with exactly the
	## request's amount and energy. At the end the steam has left through
	## the sky by the gas pass: the world holds none, gas-owned or other,
	## the solver none, nothing is handed, and the gas ledger's sky net of
	## steam summed over the ticks is the 131_072 painted. Nothing leaves
	## by the bridge's sky figures.
	##
	## Pinned by replay: the bubble's cell at the hash points at which it
	## lives (BUBBLE_CELLS, at 131_072 and 179 at each), the tick whose
	## build credits it, and the pool's rest after it: the bubble's
	## passage moves the pool, which comes to rest in the middle of a
	## tick, BUBBLE_REST[1] run and BUBBLE_REST[2] skipped before the hash
	## point of tick BUBBLE_REST[0], and sleeps from the next tick on. And,
	## observed (ruling R318 of the settling plan's Task 20): the
	## SET_ENERGY edits' count at each of those ticks
	## (BUBBLE_SET_ENERGIES), and the band of their distance from the
	## ambient energy of the cell's liquid (BUBBLE_AMBIENT_BAND, [least,
	## most], 1.5 parts in a million at most). The distance is the residue
	## of integer divisions: the air's part, air's ambient energy being
	## formed from a full cell's coarse figure (1378 where the fine chain
	## reads 1382) and so under water's by fine mass, at most (4_800_512 /
	## 2^30 - 1378 / 309_165) * 309_165 + 1 = 5.22 quanta, derived; the
	## share's floor, under one; and the remainders the particles carry
	## from the calm pool's partition (the lowest live index takes the
	## floors' remainder), which the settle stage moves between cells and
	## for which no closed bound is derived.
	judge_common("bubble", f, failures)
	var end: int = f["rows"].size() - 1
	var own: Dictionary = f["own"]
	var bubble := [H.STEAM, BUBBLE_AMOUNT, BUBBLE_ENERGY]
	expect(failures, "bubble", "the paint as logged", own["logged"], {"tick": BUBBLE_TICK, "type": "paint", "cell": WELL, "substance": H.STEAM,
		"amount": BUBBLE_AMOUNT, "owner": GAS, "energy": BUBBLE_ENERGY, "applied_for": BUBBLE_AMOUNT})
	expect(failures, "bubble", "every request of the run [tick, cell, substance, kind, amount, energy]", f["requests"],
		[[BUBBLE_TICK, WELL, H.STEAM, KIND_GAS, BUBBLE_AMOUNT, BUBBLE_ENERGY]])
	expect(failures, "bubble", "at the paint's tick [the world's steam, the steam handed, the well's energy]", [own["trap"][0], own["trap"][1], own["well"]],
		[0, BUBBLE_AMOUNT, 4_800_512])
	var want_at := []
	for k in range(BUBBLE_CELLS.size()):
		want_at.append([BUBBLE_TICK + k, BUBBLE_CELLS[k]] + bubble)
	expect(failures, "bubble", "the gas particles [tick, cell, substance, amount, energy]", f["gas_at"], want_at)
	expect(failures, "bubble", "the escaped entries credited [tick, cell, substance, amount, energy]", f["credits"],
		[[BUBBLE_TICK + BUBBLE_CELLS.size(), ABOVE_POOL] + bubble])
	var by_tick: Array[int] = []
	for index in range(BUBBLE_TICK, BUBBLE_TICK + BUBBLE_CELLS.size() + 1):
		by_tick.append(int(f["energies"][index]))
	var set_energy: Array = own.get("set_energy", [])
	var off_rule := []
	var band: Array[int] = []
	for row: Array in set_energy:
		if not bool(row[4]) or int(row[2]) != int(row[3]):
			off_rule.append(row.slice(0, 4))
		var distance := int(row[5])
		if band.is_empty():
			band.append_array([distance, distance])
		else:
			band[0] = mini(band[0], distance)
			band[1] = maxi(band[1], distance)
	var edits := 0
	for count in BUBBLE_SET_ENERGIES:
		edits += count
	expect(failures, "bubble", "the SET_ENERGY edits while the bubble lives and at its credit not on a cell holding liquid and gas at its liquid share [tick, cell, figure, share]",
		off_rule, [])
	expect(failures, "bubble", "[the edits of ticks 3 to 6 by tick, the SET_ENERGY rows among them, the band of their distance from the ambient energy of the cell's liquid]",
		[by_tick, set_energy.size(), band], [BUBBLE_SET_ENERGIES, edits, BUBBLE_AMBIENT_BAND])
	expect(failures, "bubble", "at the end [gas-owned steam, the sum of the sky's net, the world's steam, the solver's, the steam handed, gas particles]",
		[own["owned"], own["net"], f["steam"][0], f["steam"][1], own["handed"], f["gas"][end]], [0, BUBBLE_AMOUNT, 0, 0, 0, 0])
	var rest := rest_row(f, BUBBLE_TICK)
	expect(failures, "bubble", "[the first tick past the paint's with a substep slept through before its hash point, the substeps before it as run and skipped, asleep from]",
		[rest[0], rest[1], rest[2], asleep_from(f)], [BUBBLE_REST[0], BUBBLE_REST[1], BUBBLE_REST[2], BUBBLE_REST[0] + 1])
	expect(failures, "bubble", "[particles moving at the end, what left by the bridge's sky, the world's water]", [f["moving"][end], f["sky"], f["water"][0]],
		[0, 0, 24 * ONE])


static func judge_wash(f: Dictionary, failures: PackedStringArray) -> void:
	## Scenario 5: the stream washes grains off the edge of a sand pile,
	## sediment travels downstream, and it rests and returns to powder with
	## the sand conserved. A pile of two cells of sand painted as powder at
	## tick 0 at the right end of the floor row, (58, 69) and (59, 69),
	## over the floor wall (the powder pass settles both in tick 0 and
	## they join the obstacle mask), and the scenes' spigot in the rim
	## row's cell (57, 12), the column beside the pile's edge, on from
	## tick 0 and off from tick 30; 60 ticks. The stream lands in (57, 69)
	## against the pile's edge and runs off to the left, toward the well.
	##
	## Derived. Erosion is core 6.3's rate (HandoffPass): every sediment
	## request into the landing cell is EROSION_RATE_TICK_Q * (v - v_crit)
	## / v_crit on the readback of its tick (erosion_offer, an equality a
	## request). The cell behind the edge, which no liquid touches, keeps
	## its ONE. A powder cell erodes one portion a tick (HandoffPass), so a
	## tick's requests into the landing cell come from as many cells: the
	## edge cell sends the first, and under the flat settle law the first
	## grain washed off (tick 16) rests as powder in WASH_RESTED, (56,
	## 69), left of the landing cell over the floor wall, and sends the
	## second at the two ticks that hold two (20 and 31; the twin's run,
	## settling amendment 3's Task F9 and its review: the edge loses
	## 44_521, 40_427, 280 and 14_652, the rested cell 40_427 and 280). So
	## at each tick with a request into the landing cell the edge cell's
	## powder falls by the tick's first request and WASH_RESTED's by the
	## others, and the edge cell ends at ONE less one request a tick:
	## 1_048_576 - 99_880 = 948_696 (until Task F9, with one request a
	## tick, ONE less all of them). The rested cell also erodes into (55,
	## 69) (WASH_REQUESTS' other rows) and holds what rested again at the
	## end, a figure of the replay that is not asserted. The sand
	## is conserved at every tick: the world's sand plus the sand handed is
	## 2 * ONE at each of the 60 hash points, and at the end all of it is
	## powder again. The nozzle's cell is open air, so no tick is cut and
	## the scene holds 30 * 524_288 of water; the liquid reaches no sky
	## cell.
	##
	## Pinned by replay: the sediment requests WASH_REQUESTS as [tick,
	## cell, substance, amount, energy], whose hash points are the run's
	## only ones with a request (a count of hash points, the ticks of
	## WASH_REQUESTS, two of which hold two requests each under the flat
	## settle law: a gas trapped at another tick would be one more), the landing cell's readback speed
	## at the first, the most sediment particles alive at a hash point,
	## the sediment particles counted left of the stream's column summed
	## over the hash points (downstream), the removes the applies sent
	## (each a sediment portion at rest going back to powder, design 7.5)
	## and the tick from which to the run's end the solver holds no
	## sediment particle, the world no liquid-owned sand and none is
	## handed. Not a clause of the scenario and not met: the fifteen
	## cells of water do not come to rest (the scene fill's pool).
	judge_common("wash", f, failures)
	var end: int = f["rows"].size() - 1
	var own: Dictionary = f["own"]
	expect(failures, "wash", "the pile settled and masked at tick 0 (two flags and two mask words)", own["settled"], 4)
	expect(failures, "wash", "the sediment requests [tick, cell, substance, amount, energy]", requests_of(f, KIND_SEDIMENT), WASH_REQUESTS)
	var erosion_ticks := {}
	for r: Array in WASH_REQUESTS:
		erosion_ticks[r[0]] = true
	expect(failures, "wash", "hash points with a request (the erosions' and no other)", request_ticks(f), erosion_ticks.size())
	expect(failures, "wash", "[each request into the landing cell is the rate law's figure, the landing cell's speed at the first]",
		[own["offers_agree"], own["first_speed"]], [true, WASH_FIRST_SPEED])
	expect(failures, "wash", "the hash points at which the world's sand and the sand handed are two cells", own["conserved"], end + 1)
	var landing_ticks: Array[int] = []
	var by_tick := {}
	for r: Array in WASH_REQUESTS:
		if int(r[1]) == WASH_LANDING:
			if not by_tick.has(r[0]):
				landing_ticks.append(int(r[0]))
				by_tick[r[0]] = []
			by_tick[r[0]].append(int(r[3]))
	var falls := []
	var edge_left := ONE
	for at in landing_ticks:
		var amounts: Array = by_tick[at]
		var others := 0
		for k in range(1, amounts.size()):
			others += int(amounts[k])
		falls.append([at, int(amounts[0]), others])
		edge_left -= int(amounts[0])
	expect(failures, "wash", "at each tick of a request into the landing cell [tick, the edge cell's powder lost, (56, 69)'s] (the senders)",
		own["falls"], falls)
	expect(failures, "wash", "[sand as powder, sand in all, the edge cell's powder, the back cell's] at the end", own["sand"],
		[2 * ONE, 2 * ONE, edge_left, ONE])
	expect(failures, "wash", "[the world's water, the solver's]", f["water"], [30 * RATE, 30 * RATE])
	var peak := 0
	for count: int in f["sediment"]:
		peak = maxi(peak, count)
	var removes := 0
	for count: int in f["removes"]:
		removes += count
	expect(failures, "wash", "[the most sediment particles at a hash point, counted left of column 57, the removes sent, all sand powder from tick]",
		[peak, own["downstream"], removes, int(own["last_afloat"]) + 1], WASH_SEDIMENT)
	expect(failures, "wash", "what left by the sky", f["sky"], 0)
	if WASH_REQUESTS.is_empty() or int(WASH_SEDIMENT[1]) == 0 or int(own["eroded"]) == 0:
		failures.append("wash: no grain was washed off, or none was seen downstream: the scene does not show its scenario")


static func judge_drop(f: Dictionary, failures: PackedStringArray) -> void:
	## A pool that comes to rest in the middle of a tick (plan Task 21's
	## carried item). The calm pool of the floor row and the well, at rest
	## from tick 1, with one paint event: a cell of water as OWNER_LIQUID
	## into the air cell (48, 60) at tick 5; 40 ticks. Derived: the cell
	## holds air alone, so the paint applies whole, one request [the cell,
	## water, KIND_LIQUID, ONE, 4_800_512] at tick 5 (a full cell of water
	## at ambient), the tick's only one; the world and the solver end with
	## 25 cells of water; nothing leaves by the sky.
	##
	## Pinned by replay: the request spawns as one particle, which the
	## boundary's splits divide as it falls (DROP_LIVE, the live count at
	## the hash points of ticks 5 to 10); the drop lands and the pool
	## moves, DROP_MOVED[1] particles at the most; and the pool comes to
	## rest in the middle of a tick: the substeps before the hash point of
	## tick DROP_REST[0] ran DROP_REST[1] and slept through DROP_REST[2],
	## and every tick after it skips all twelve. The run with the substeps
	## in six calls of two (check) rests in the same substep: the device
	## sleeps through the rest of that call and through the calls after it
	## with nothing read, and its counts and its hash are this run's.
	judge_common("drop", f, failures)
	var end: int = f["rows"].size() - 1
	expect(failures, "drop", "every request of the run [tick, cell, substance, kind, amount, energy]", f["requests"],
		[[DROP_TICK, DROP_CELL, H.WATER, LiquidConstants.KIND_LIQUID, ONE, 4_800_512]])
	expect(failures, "drop", "the live count at the hash points of ticks 5 to 10", f["live"].slice(DROP_TICK, DROP_TICK + 6), DROP_LIVE)
	expect(failures, "drop", "[hash points with a particle moving, the most moving at one]", moving_ticks(f), DROP_MOVED)
	var rest := rest_row(f, DROP_TICK)
	expect(failures, "drop", "[the first tick past the paint's with a substep slept through before its hash point, the substeps before it as run and skipped, asleep from, moving at the end]",
		[rest[0], rest[1], rest[2], asleep_from(f), f["moving"][end]], [DROP_REST[0], DROP_REST[1], DROP_REST[2], DROP_REST[0] + 1, 0])
	expect(failures, "drop", "[the world's water, the solver's, what left by the sky]", [f["water"][0], f["water"][1], f["sky"]], [25 * ONE, 25 * ONE, 0])
	if DROP_REST[1] == 0 or DROP_REST[2] == 0:
		failures.append("drop: the pins say the pool rests at a tick's edge: the scene does not show a rest in the middle of a tick")


static func judge_ledge(f: Dictionary, failures: PackedStringArray) -> void:
	## A pool at rest woken by a change of the obstacle mask that moves it
	## (plan Task 21's carried item). The calm pool of the floor row and
	## the well under a level film of three eighths in each of row 68's 33
	## cells (24 * 8 + 33 * 3 = 291 particles), asleep from tick 2; at
	## tick 12 four eighths of a cell of sand are painted as powder into
	## the film's first cell, (32, 68), which stands over the floor wall
	## with a wall on its left; 32 ticks.
	##
	## Derived. The cell holds three eighths of water and its air, so it
	## has five eighths of room and the paint applies whole: 524_288 of
	## sand, logged. The powder pass has nowhere to move it (a wall below
	## and at both lower corners) and settles it in that tick, and 524_288
	## is POWDER_SOLID_Q, so the cell joins the obstacle mask at that
	## tick's apply: one cell more than the vessel's walls. An eighth of
	## room is left, so the cell is not closed and the gas pass traps
	## nothing: no request stands at the paint's tick, the apply sends no
	## remove and the spigot is off, so the changed mask is the tick's
	## only wake (design 6.4, 6.8). The pool was asleep (every substep of
	## ticks 1 to 11 skipped) and the substeps of tick 12 run: stage 14
	## pushes the three particles standing in the new obstacle out of it,
	## so the painted cell holds none at tick 13's hash point. No particle
	## stands in a wall cell at any hash point, the water is whole (24
	## cells and 99 eighths) and the sand is the 524_288 painted.
	##
	## Pinned by replay: the substeps of tick 12 as run and skipped
	## (LEDGE_WOKEN: under the settle stage the push and what follows it
	## run all twelve, none slept through), and the tick from which the
	## pool is asleep again (LEDGE_ASLEEP). And, observed
	## (ruling R317 of the settling plan's Task 20), the particles in the
	## cell above the painted one at tick 13 (LEDGE_ABOVE): the settle
	## stage carries the pushed water on within the same tick, so at that
	## hash point the cell above, (32, 67), holds one particle of 115_200
	## and the cell above and to the right, (33, 67), two of 81_920, and
	## the tick after, those two stand in the film's next cell, (33, 68).
	judge_common("ledge", f, failures)
	var end: int = f["rows"].size() - 1
	var own: Dictionary = f["own"]
	var asleep_before := true
	for index in range(2, LEDGE_TICK + 1):
		asleep_before = asleep_before and f["rows"][index] == [0, SUBSTEPS]
	expect(failures, "ledge", "every substep of ticks 1 to 11 was skipped (the rows of ticks 2 to 12)", asleep_before, true)
	expect(failures, "ledge", "the paint as logged", own["logged"], {"tick": LEDGE_TICK, "type": "paint", "cell": LEDGE_CELL, "substance": H.SAND,
		"amount": LEDGE_SAND * (ONE / 8), "owner": POWDER, "energy": LEDGE_SAND_ENERGY, "applied_for": LEDGE_SAND * (ONE / 8)})
	expect(failures, "ledge", "at the paint's tick [the cell settled, its powder, its room, requests standing, removes sent]",
		[own["painted"][0], own["painted"][1], own["painted"][2], own["painted"][3], f["removes"][LEDGE_TICK]],
		[1, LEDGE_SAND * (ONE / 8), ONE / 8, 0, 0])
	var walls: int = own["mask"][0]
	expect(failures, "ledge", "the obstacle cells at the hash points of ticks 11, 12 and 13", own["mask"], [walls, walls + 1, walls + 1])
	expect(failures, "ledge", "[particles in the painted cell, in the cell above it] at the hash points of ticks 11 and 12, and in the painted cell at 13",
		[own["cells"][0], own["cells"][1], own["cells"][2][0]], [[LEDGE_FILM, 0], [LEDGE_FILM, 0], 0])
	expect(failures, "ledge", "the particles in the cell above the painted one at the hash point of tick 13", own["cells"][2][1], LEDGE_ABOVE)
	expect(failures, "ledge", "[the substeps of tick 12 as run and skipped, asleep from, particles moving at the end]",
		[f["rows"][LEDGE_TICK + 1], asleep_from(f), f["moving"][end]], [LEDGE_WOKEN, LEDGE_ASLEEP, 0])
	expect(failures, "ledge", "[the world's water, the solver's, the sand as powder, requests in the run, what left by the sky]",
		[f["water"][0], f["water"][1], own["sand"], f["requests"].size(), f["sky"]], [24 * ONE + 99 * (ONE / 8), 24 * ONE + 99 * (ONE / 8), LEDGE_SAND * (ONE / 8), 0, 0])
	if LEDGE_WOKEN[0] == 0:
		failures.append("ledge: the pins say no substep ran after the mask changed: the scene does not show a wake")


static func judge(scene_name: String, f: Dictionary, failures: PackedStringArray) -> void:
	## The scene's clauses against its facts; every one that fails is a
	## line of `failures`.
	match scene_name:
		"fill":
			judge_fill(f, failures)
		"fill_10":
			judge_fill_10(f, failures)
		"laid":
			judge_laid("laid", f, 246, LAID_ASLEEP, LAID_MOVED, 2 + LAID_TRAPS.size(), failures)
			expect(failures, "laid", "the gas requests [tick, cell, substance, amount, energy]", requests_of(f, KIND_GAS), LAID_TRAPS)
			if LAID_MOVED[0] == 0 or LAID_MOVED[1] == 0:
				failures.append("laid: the pins say no particle moves: the scene does not show a settling (ruling R93: scenario 2's test tests a settling)")
		"laid_scaled":
			judge_laid_scaled(f, failures)
		"level":
			# 2: the two paints' hash points, as laid's; level pins no gas request of its own.
			judge_laid("level", f, 264, LEVEL_ASLEEP, [0, 0], 2, failures)
		"poured":
			judge_poured(f, failures)
		"calm":
			judge_calm("calm", f, 1, CALM_SUBSTEPS, 24, failures)
		"calm_fixed":
			judge_calm("calm_fixed", f, 0, 1, 2377, failures)
		"bubble":
			judge_bubble(f, failures)
		"wash":
			judge_wash(f, failures)
		"drop":
			judge_drop(f, failures)
		"ledge":
			judge_ledge(f, failures)


static func unread(scene_name: String, ticks: int, calls: int, skip_on: bool) -> Array[int]:
	## The scene run on a device with nothing read between its ticks but
	## what the ticks themselves read (the sandbox's path): the substeps of
	## a tick in `calls` equal calls (6: the game's frames of two; 1: one
	## call of twelve), the solver's skip on or off. Returns [the state
	## hash at the last hash point, substeps run, substeps skipped, 1 when
	## the solver was released]; zeros when the run has no device.
	var t := scene(scene_name)
	var gpu := TestLiquidParityBoundary.on_device(t)
	if not gpu.available():
		return [0, 0, 0, 0]
	gpu.skip_enabled = skip_on
	for _n in range(ticks):
		if t.tick_index > 0:
			for k in range(calls):
				t.run_substeps(k * (SUBSTEPS / calls), SUBSTEPS / calls)
		t.run_tick()
	var result: Array[int] = [t.state_hash(), gpu.substeps_run(), gpu.substeps_skipped()]
	gpu.cleanup()
	result.append(0 if gpu.available() else 1)
	return result


static func run_scene(row: Array, failures: PackedStringArray) -> Dictionary:
	## One scene of SCENES on the device: the run that reads every hash
	## point, judged (judge); the second run, unread, in the game's frames;
	## and, where the first skipped a substep, the run with the skip off.
	## The three hashes must be the scene's committed hash, the second
	## run's counts of substeps the first's, and the third must have
	## skipped none and run every substep the first ran or skipped.
	## Returns {"hashes": the hashes of the runs made, "run": the first
	## run's [substeps run, skipped, readbacks built], "figures": its
	## figures' row, "released": whether every solver was released}.
	var scene_name: String = row[0]
	var ticks: int = row[1]
	var by_hand: bool = row[2]
	var every_hash: bool = row[3]
	var t := scene(scene_name)
	var run := C.begin(t, by_hand)
	var gpu := TestLiquidParityBoundary.on_device(t)
	if not gpu.available():
		failures.append("%s: the solver has no device after setup" % scene_name)
		return {"hashes": [], "run": [], "figures": [], "released": true}
	var f := facts(scene_name, t, run, ticks, every_hash)
	gpu.cleanup()
	var released := not gpu.available()
	judge(scene_name, f, failures)
	var golden := golden_of(scene_name)
	var first: Array[int] = [f["hash"], f["run"][0], f["run"][1]]
	var hashes: Array[int] = [first[0]]
	var frames := unread(scene_name, ticks, 6, true)
	hashes.append(frames[0])
	released = released and frames[3] == 1
	if frames.slice(0, 3) != first:
		failures.append("%s, unread and in six calls of two: [hash, substeps run, skipped] is %s, the run read at every hash point gave %s" % [
			scene_name, str(frames.slice(0, 3)), str(first)])
	if first[2] > 0:
		var unskipped := unread(scene_name, ticks, 1, false)
		hashes.append(unskipped[0])
		released = released and unskipped[3] == 1
		if unskipped.slice(0, 3) != [first[0], first[1] + first[2], 0]:
			failures.append("%s, with the skip off: [hash, substeps run, skipped] is %s, not %s (the skipping run's hash, every substep run, none skipped)" % [
				scene_name, str(unskipped.slice(0, 3)), str([first[0], first[1] + first[2], 0])])
	if first[0] != golden:
		failures.append("%s: the hash at the hash point of tick %d is %d, not the committed %d" % [scene_name, ticks - 1, first[0], golden])
	return {"hashes": hashes, "run": f["run"], "figures": f["figures"], "released": released}


static func save_load(failures: PackedStringArray) -> Dictionary:
	## Exact P6 and design 8 at this size (T4: "a save and load mid-run"): the
	## scene fill run to the hash point with tick_index SAVE_TICK = 7, where
	## the spigot is on (the off event of tick 30 is still queued, the setting
	## pending_spigot is on) and the stream is in flight, SAVE_LIVE live
	## particles (the twelve of each of the six ticks whose substeps have run;
	## nothing has merged). The save is the world's copy, the solver's save
	## and the bridge's; the continuation (LiquidTestHelpers.loaded, the
	## suites' one loader, handed a GPU solver) is a new world, vessel,
	## tick, GPU solver and bridge given them and the tick's scalars. It
	## hashes as the save at the load and, run on for the 73 ticks that
	## remain, as the uninterrupted run: GOLDEN_96_FILL, which the scene's own
	## two runs hold. Returns {"in_flight": [live, the setting on, events
	## queued, carried rows], "hashes": [at the save, at the load, the
	## continuation's at the scene's end], "released": whether both solvers
	## were released}.
	var ticks := 0
	for row in SCENES:
		if row[0] == "fill":
			ticks = row[1]
	var t := scene("fill")
	var gpu := TestLiquidParityBoundary.on_device(t)
	if not gpu.available():
		failures.append("the save and load: the solver has no device after setup")
		return {"in_flight": [], "hashes": [], "released": true}
	for _n in range(SAVE_TICK):
		TestLiquidParityBoundary.step(t)
	var saved := t.state_hash()
	var in_flight: Array[int] = [gpu.live_count(), 1 if bool(t.pending_spigot["on"]) else 0, t.pending.size(), t.bridge.carried_over.size()]
	var c := L.loaded(t, "", null, LiquidGpuSolver.new())
	var device := c.solver as LiquidGpuSolver
	var loaded_hash := c.state_hash()
	gpu.cleanup()
	for _n in range(ticks - SAVE_TICK):
		TestLiquidParityBoundary.step(c)
	var hashes: Array[int] = [saved, loaded_hash, c.state_hash()]
	var index := c.tick_index
	device.cleanup()
	expect(failures, "the save and load", "[live, the setting on, events queued, carried rows] at the save", in_flight, [SAVE_LIVE, 1, 1, 0])
	expect(failures, "the save and load", "[the load hashes as the save, the continuation's tick_index, its hash at the scene's end]",
		[loaded_hash == saved, index, hashes[2]], [true, ticks, GOLDEN_96_FILL])
	if saved == GOLDEN_96_FILL:
		failures.append("the save and load: the save's hash is the scene's last: the run did not go on after it")
	return {"in_flight": in_flight, "hashes": hashes, "released": not gpu.available() and not device.available()}


static func rest_costs(scene_name: String, rests_in: int, failures: PackedStringArray) -> Array[int]:
	## What a pool at rest costs a device (design 6.4; ruling R120 (3); the
	## scene `rest` of TestLiquidParityBoundary at this size): the scene
	## run for its ticks with nothing read between them, the substeps of a
	## tick in one call of twelve, [dispatches, reads] counted around each
	## tick's own calls (the substeps owed and run_tick). The pool comes to
	## rest in the substeps of tick `rests_in` (0 for both calm pools) and
	## pays what the small scene pays:
	##   tick 0  the readback built (8 dispatches and the one read) and
	##           the apply (21): 29 and 1;
	##   tick 1  the substeps of tick 0 recorded (1 + 12 * 93 = 1117, a
	##           substep's 93 with the settle stage's 28 since settling
	##           amendment 3's Task F9; the device runs one or two and
	##           sleeps through the rest), the readback (8, 1) and the
	##           apply (21): 1146 and 1;
	##   tick 2  the substeps of tick 1, recorded again, the apply having
	##           left the verdict unknown, and slept through; the readback,
	##           handed back after its read (8, 1); and no apply: the read
	##           showed the pool at rest on the last apply: 1125 and 1;
	##   every later tick  nothing: 0 dispatches and 0 reads.
	## The hash at the last hash point is the scene's committed hash.
	## Returns the costs.
	var ticks := 0
	for row in SCENES:
		if row[0] == scene_name:
			ticks = row[1]
	var t := scene(scene_name)
	var gpu := TestLiquidParityBoundary.on_device(t)
	if not gpu.available():
		failures.append("%s at rest: the solver has no device after setup" % scene_name)
		return []
	var costs: Array[int] = []
	for _n in range(ticks):
		var recorded := gpu.dispatches_recorded()
		var reads := gpu.device_reads()
		TestLiquidParityBoundary.step(t)
		costs.append_array([gpu.dispatches_recorded() - recorded, gpu.device_reads() - reads])
	var h := t.state_hash()
	gpu.cleanup()
	var rows := LiquidDispatchPlan.substep_rows(false).size()
	var readback := LiquidDispatchPlan.readback_rows().size()
	var apply := LiquidDispatchPlan.dispatches_of(LiquidDispatchPlan.OPEN).size()
	for stage_name in LiquidDispatchPlan.APPLY_STAGES:
		apply += LiquidDispatchPlan.dispatches_of(stage_name).size()
	var slept := 1 + SUBSTEPS * rows
	var want: Array[int] = [readback + apply, 1]
	for _n in range(rests_in + 1):
		want.append_array([slept + readback + apply, 1])
	want.append_array([slept + readback, 1])
	while want.size() < 2 * ticks:
		want.append_array([0, 0])
	expect(failures, "%s at rest" % scene_name, "[dispatches, reads] of each tick's own calls", costs, want)
	expect(failures, "%s at rest" % scene_name, "[a substep's dispatches, a readback's, an apply's with no edit]", [rows, readback, apply], [93, 8, 21])
	expect(failures, "%s at rest" % scene_name, "the hash at the last hash point", h, golden_of(scene_name))
	if gpu.available():
		failures.append("%s at rest: the solver was not released" % scene_name)
	return costs


static func check() -> Dictionary:
	## The scenes of SCENES, the save and load, and the two pools at rest.
	## The result carries, beside the name, the verdict and the message
	## the runner prints (a line a scene: the hashes its runs read beside
	## its pin, its runs' counts and its figures), every clause that
	## failed, under "differences".
	var failures := PackedStringArray()
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var lines := PackedStringArray()
	var released := true
	var hashes := 0
	for row in SCENES:
		var scene_name: String = row[0]
		var result := run_scene(row, failures)
		released = released and bool(result["released"])
		hashes += result["hashes"].size()
		lines.append("%s: %d ticks, hashes read %s on %d runs against the pin %d, [substeps run, skipped, readbacks built] %s, figures %s" % [
			scene_name, row[1], str(result["hashes"]), result["hashes"].size(), golden_of(scene_name), str(result["run"]), str(result["figures"])])
	var saved := save_load(failures)
	released = released and bool(saved["released"])
	var calm := rest_costs("calm", 0, failures)
	var fixed := rest_costs("calm_fixed", 0, failures)
	var logged := counter.logged()
	OS.remove_logger(counter)
	var ok := failures.is_empty() and logged.is_empty() and released and hashes >= 2 * SCENES.size()
	var msg := ("expected the %d scenes at 96x72 to hold their clauses at every hash point (the books, the mirror law and the scene's own, met and unmet as "
		+ "pinned) and each scene's committed hash on the run read at every hash point, on the run unread in six calls of two and, where a substep was "
		+ "skipped, with the skip off; a save at tick %d loaded onto a new device to end at the scene's hash; the two pools at rest to cost [dispatches, "
		+ "reads] = [29, 1], [1146, 1], [1125, 1] and then nothing; nothing logged and every solver released; got %d hashes, the save and load %s with "
		+ "%s in flight, the costs at rest %s and %s, logged %s, released %s; %d clause(s) failed%s%s. The scenes, with the figures %s: %s") % [
			SCENES.size(), SAVE_TICK, hashes, str(saved["hashes"]), str(saved["in_flight"]), str(calm), str(fixed), str(logged.slice(0, LISTED)),
			str(released), failures.size(), "" if failures.is_empty() else ": ", "; ".join(failures.slice(0, LISTED)), str(C.FIGURES),
			" | ".join(lines)]
	return {"name": TEST_NAME, "pass": ok, "msg": msg, "differences": failures}
