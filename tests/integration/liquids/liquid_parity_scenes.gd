class_name LiquidParityScenes
extends RefCounted
## The states the GPU parity tests run on (liquids design 2026-11-02,
## sections 6.1, 8 and 9: T8; exact S6; plan Tasks 18 to 20): the twin's
## stages of a substep in the driver's order, eight scenes each taken at a
## hash point with the twelve inputs of its tick, five states laid by
## hand, and the sandbox-sized state. Not a test: no test_ prefix. The
## stage parity (test_liquid_parity_stages.gd) judges every stage alone on
## them and the tick parity (test_liquid_parity_tick.gd) whole substeps
## and ticks, so a stage and the substep it is part of are judged on the
## same states; until plan Task 20 they were the stage parity's own.
##
## The reference. twin_stages lists the twin's stages of a substep in the
## driver's order (LiquidTwinSolver._run_substep), each with the name the
## GPU solver gives the stage. That the list is the driver's is held for
## every scene: the twin's tick is run twice, by the driver (run_substeps
## on a copy of the scene's twin, its skip off) and by the list on a copy
## of its state, the spigot's stage first while the spigot is on and the
## flag turned after, and the two states compare equal after each of the
## twelve substeps (the scene's "driver").
##
## The states (scenes). Eight scenes, each a cell tick with a twin solver
## taken at a hash point. A scene carries its twin as it stands there
## ("start": a copy, LiquidParity.twin_copy, with the tick, the verdict
## and the wake of the hash point; a test drives copies of it and never
## the scene's own) and the twelve inputs of that tick ("inputs": the
## state a substep's stage 1 starts from, the spigot's stage already run
## when the spigot is on):
##   golden_tick_5      the golden scene (LiquidTestHelpers.golden_setup)
##                      at the hash point of tick 5, the spigot on;
##   fill_pouring       the scenario suite's spigot fill at tick 9, the
##                      last tick the spigot is on, more water than the
##                      golden scene ever holds;
##   bubble_rising      its steam bubble in the calm pool, at tick 5, the
##                      gas particle alive and on its way up;
##   wash_sediment      its stream beside the sand pile at tick 9: sediment
##                      particles, and the settled pile in the obstacle
##                      mask;
##   laid_on_mercury    its water laid on mercury at the tick of the
##                      paint, tick 10, before the pool rests: two liquids;
##   tall_pool          a 24x20 cauldron (more than one 16x16 workgroup in
##                      each direction) with three rows of mercury and
##                      three of water painted at tick 0, at tick 2: some
##                      hundreds of particles of two liquids and the air
##                      the fall trapped;
##   calm_at_rest       the scenario suite's calm filled pool at tick 2,
##                      past the tick whose substeps bring its pressure to
##                      the fixed point: every substep of the tick maps
##                      the state to itself;
##   layered_at_rest    its level row of water laid on mercury, at the
##                      first tick whose substeps the twin skips: the
##                      fixed point of a pool of two densities.
## The two at rest (AT_REST) are states whose pressure is at its fixed
## point: the solve must reproduce it word for word and leave the changed
## flag clear, where every other scene's tick changes its particles or its
## pressure; their twins stand asleep at the hash point, so the twin's own
## tick skips all twelve substeps ("run" and "skipped": what the twin's
## driver, its skip on, makes of the tick).
## Five states laid by hand, one input each and a fresh twin over it
## (awake, tick 0), every array the stages write holding stale words, the
## two changed words among them, and every cell a pressure left by no
## solve (stale_scratch), on the grid's border as well:
##   crowded            5x5 with a wall ring and every particle slot used:
##                      three quarters of them in the centre cell, of four
##                      substances and the three kinds, at the speed cap
##                      in both signs, with energies that carry the cell's
##                      sum past a word; around it, cells laid for each
##                      way a minority particle can push (toward the
##                      grid's edge, an obstacle, an AIR cell, a cell it
##                      fits, a cell it does not fit), particles on a face of
##                      each lattice (the weight product of 2^32), in the
##                      grid's corners (the clamps and the far face that
##                      is skipped), in wall cells, a tie for a cell's
##                      dominant substance, dead particles;
##   one_cell           3x3 with every slot of the capacity in one cell of
##                      the top row: a run as long as a run can be;
##   edge_16            16x17 with particles along the right column and
##                      the bottom row: the last node of each row and the
##                      last entries of cell_start lie past whole
##                      workgroups; and, inside, cells laid for stages 2
##                      to 3c on the settling design's amendment 1 (S19,
##                      S21, S22, S25): a gas leading a cell of liquid
##                      and a gas tied with it, liquid one quantum inside
##                      the quiet speed and at it on each axis, cells of
##                      two and three slabs with held and unheld
##                      minorities and gas, and AIR cells of liquid at
##                      rest borne by a FLUID cell, by an obstacle (the
##                      grid's one) and by the bottom row, and over an
##                      AIR cell, and a FLUID cell over the one the
##                      obstacle bears;
##   empty              5x5 with a wall ring and no particle: the solver
##                      before its first spawn, with everything stale to
##                      clear and nothing to add;
##   gas_pocket         10x9 with no wall ring, laid for stages 8 to 12
##                      (gas_pocket_state): cells of steam alone beside
##                      water, over an AIR cell and over each other (the
##                      steam-to-water contrast of the solve's weights,
##                      faces with no liquid on either side), mercury
##                      beside water, a cell of sediment alone, a FLUID cell
##                      boxed by obstacles (no equation), an obstacle in
##                      the pool, pairs of AIR cells enclosed by FLUID
##                      cells (a candidate face with four valid
##                      neighbours on each lattice), open air a face, two
##                      faces and three faces from the fluid, and FLUID
##                      cells on every edge of the grid.
## And, apart (sandbox_state: the twin is too slow to run on it at every
## check, so each test prepares what it needs of it once):
##   sandbox_laid       the sandbox's 96x72 vessel with its lower part
##                      laid with particles, some tens of thousands: the
##                      size the solver runs at.
## And, apart, two states typed by hand for the pressure solve alone
## (the stage parity's clause 8; the settling plan's Task 16c, remedy A),
## the two the twin's tests of the solve's changed flag stand on:
##   alternating_pair   two water cells walled in whose sweeps swap their
##                      two pressures: the flag over the whole solve is
##                      1, 0, 1, 0 after 1, 2, 3 and 40 sweeps;
##   scratch_column     a water column of two cells at its fixed point
##                      with every word of p_next left by no solve: the
##                      first sweep reads no scratch, the flag stays 0.
## faults says what a scene fails to show of what it was chosen for; both
## tests require none.
## And, apart again (edge_scenes; rulings R151 and R152 of 2026-11-12, the
## safety item's part 3), three states at the lower edge of a carried
## density, on a table of their own (LiquidTestHelpers.thin_props: a
## ninth substance, Thin, a liquid whose density_q is
## LiquidTableRange.DENSITY_MIN_Q, 131), which the tick parity alone runs
## on a device and the table check's unit test on the twin:
##   thin_light         one particle of 15_888 quanta of Thin: its cell
##                      reads the least density a cell of one substance
##                      can, and is not FLUID;
##   thin_fluid         524_289 quanta of it: a FLUID cell of the least
##                      density a FLUID cell can read, among four AIR
##                      neighbours, the largest weight sum the pressure
##                      solve divides by; at rest, so the quotient is 0;
##   thin_pressed       the same fill laid by hand as two particles a
##                      quarter cell left and right of the cell's centre
##                      that move apart: the cell's divergence is not 0
##                      and the solve's quotient by that weight sum is a
##                      pressure the divisor decides.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const S := preload("res://tests/unit/test_liquid_scenarios.gd")

const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const POS_ONE := FixedMath.POS_ONE
const ONE := FixedMath.FRAC_ONE
## The seed of the hand states' hash draws.
const HAND_SEED := 1811
## The tall pool's grid and rows: mercury in every open cell of rows 15
## to 17 and water in rows 11 to 13, a full cell each, painted at tick 0.
const TALL_WIDTH := 24
const TALL_HEIGHT := 20
const TALL_MERCURY_ROWS: Array[int] = [15, 16, 17]
const TALL_WATER_ROWS: Array[int] = [11, 12, 13]
const TALL_TICK := 2
## The ticks the scenario suite's scenes are taken at (their hash points).
const GOLDEN_TICK := 5
const FILL_TICK := 9
const BUBBLE_AT_TICK := 5
const WASH_TICK := 9
## The sandbox's grid and the first row laid with particles.
const SANDBOX_WIDTH := 96
const SANDBOX_HEIGHT := 72
const SANDBOX_TOP_ROW := 30
## The arrays stages 1 to 12 write that hold no state between substeps: a
## state laid by hand holds stale words in every one of them
## (stale_scratch), as a state mid-run holds the words of the substep
## before. The last four are the settling design's amendment 1's derived
## fields (the settling plan's Task 16b): the condensed sums, the liquid
## at rest and the slab bank, which stage 1 clears, and p_air, which
## stage 3c writes whole.
const SCRATCH: PackedStringArray = ["u", "v", "u_old", "v_old", "acc_u_lo", "acc_u_hi", "acc_u_w", "acc_v_lo", "acc_v_hi", "acc_v_w",
	"cell_amount_liquid", "cell_amount_all", "cell_mass_lo", "cell_mass_hi", "cell_energy_lo", "cell_energy_hi", "cell_visc_lo",
	"cell_visc_hi", "cell_visc_w", "cell_sub_amount", "fill_liquid", "fill_all", "mass", "rho", "inv_rho", "type", "dominant", "div",
	"p_next", "cell_start", "changed", "cell_sub_condensed", "rest_liquid", "cell_slab_amount", "p_air"]
## The pressure a state laid by hand holds in every cell, walls and air
## included: a draw from -STALE_PRESSURE to STALE_PRESSURE, a pressure left
## by no solve (the pressure is state: the solve starts from it, and
## writes 0 over it in a cell that is not FLUID).
const STALE_PRESSURE := 50_000
## The tick the calm pool is taken at (two ticks after the tick whose
## substeps bring its pressure to the fixed point).
const CALM_TICK := 2
## The gas pocket state's grid, cell by cell (gas_pocket_state): W a full
## cell of water, w five eighths of one, M a full cell of mercury, G five
## eighths of a cell of steam as gas, S six eighths of sand as sediment, a
## two eighths of water (an AIR cell that holds particles), # an obstacle,
## . nothing.
const POCKET_ROWS: PackedStringArray = [
	"WWGW...#W#",
	"W..WWM.###",
	"WWWWMM....",
	"GW.WM..a..",
	"GW.WM.....",
	"SWWWMM...W",
	"WM#Ww....W",
	"MMMW....WW",
	"MMMW......",
]
## The most a particle of the gas pocket state moves in a tick, each axis.
const POCKET_SPEED := 20_000
## The scenes at rest: every substep of their tick maps the state to
## itself.
const AT_REST: PackedStringArray = ["calm_at_rest", "layered_at_rest"]
## The edge scenes (edge_scenes): their run seed, the cell that takes
## the request and, by scene, its name and the request's amount.
const EDGE_SEED := 7
const EDGE_CELL := 5
const EDGE_ROWS: Array[Array] = [["thin_light", 15_888], ["thin_fluid", 524_289]]
## The obstacle an AIR cell of edge_16 is borne by (edge_state, its one
## obstacle; the settling plan's Task 16b).
const EDGE_OBSTACLE: Array[int] = [12, 10]
## Water's inv_rho, 2^36 / 2^20, in the two states clause 8 of the stage
## parity types by hand (alternating_pair, scratch_column).
const PAIR_INV := 65_536
## thin_pressed: the speed at which its two particles move apart on x, in
## POS_ONE a tick (under VEL_CAP_Q), and their amounts, 524_289 together.
const EDGE_SPEED := 400_000
const EDGE_HALVES: Array[int] = [262_145, 262_144]


static func twin_stages() -> Array[Array]:
	## The twin's stages of a substep in the driver's order
	## (LiquidTwinSolver._run_substep, after the spigot's), [the stage's
	## name on the GPU solver, the twin's call] each. Stage 12 is stage 4's
	## pass again and carries its name. The settle stage, 14b, is the flat
	## law's stage whole on the device, liq_settle_flat (settling amendment
	## 3's Task F9; the first law's liq_settle until then).
	return [
		["liq_clear", func(s: LiquidState) -> void: LiqClear.run(s)],
		["liq_cell_lists", func(s: LiquidState) -> void: LiqCellLists.run(s)],
		["liq_p2g", func(s: LiquidState) -> void: LiqP2g.run(s)],
		["liq_normalise", func(s: LiquidState) -> void: LiqNormalise.run(s)],
		["liq_mass", func(s: LiquidState) -> void: LiqMass.run(s)],
		["liq_density", func(s: LiquidState) -> void: LiqDensity.run(s)],
		["liq_wall_zero", func(s: LiquidState) -> void: LiqWallZero.run(s)],
		["liq_save_vel", func(s: LiquidState) -> void: LiqSaveVel.run(s)],
		["liq_gravity", func(s: LiquidState) -> void: LiqGravity.run(s)],
		["liq_divergence", func(s: LiquidState) -> void: LiqDivergence.run(s)],
		["liq_jacobi", func(s: LiquidState) -> void: LiqJacobi.run(s, LiquidConstants.JACOBI_ITERATIONS)],
		["liq_gradient", func(s: LiquidState) -> void: LiqGradient.run(s)],
		["liq_extrapolate", func(s: LiquidState) -> void: LiqExtrapolate.run(s)],
		["liq_viscosity", func(s: LiquidState) -> void: LiqViscosity.run(s)],
		["liq_wall_zero", func(s: LiquidState) -> void: LiqWallZero.run(s)],
		["liq_g2p", func(s: LiquidState) -> void: LiqG2p.run(s)],
		["liq_buoyancy", func(s: LiquidState) -> void: LiqBuoyancy.run(s)],
		["liq_advect", func(s: LiquidState) -> void: LiqAdvect.run(s)],
		["liq_settle_flat", func(s: LiquidState) -> void: LiqSettle.run(s)],
		["liq_surface", func(s: LiquidState) -> void: LiqSurface.run(s)],
	]


static func stage_names(count: int) -> PackedStringArray:
	## The names of the twin's first `count` stages.
	var names := PackedStringArray()
	var stages := twin_stages()
	for k in range(mini(count, stages.size())):
		var stage_name: String = stages[k][0]
		names.append(stage_name)
	return names


static func run_twin_stages(s: LiquidState, count: int) -> void:
	## Runs the twin's first `count` stages of a substep on s, in order.
	var stages := twin_stages()
	for k in range(mini(count, stages.size())):
		var stage: Callable = stages[k][1]
		stage.call(s)


static func paint(tick: int, cell: int, sub: int, amount: int, own: int) -> Dictionary:
	## One paint event as CellTick.apply_inputs takes it.
	return {"tick": tick, "type": "paint", "cell": cell, "substance": sub, "amount": amount, "owner": own}


static func scenes() -> Array[Dictionary]:
	## The thirteen states as scenes: the eight of scene_rows, each with its
	## tick's inputs (tick_inputs), then the five laid by hand, each given
	## stale scratch (stale_scratch) and its one input (hand_inputs).
	var rows: Array[Dictionary] = []
	for row in scene_rows():
		var scene_name: String = row[0]
		var t: CellTick = row[1]
		rows.append(tick_inputs(scene_name, t))
	for row: Array in [["crowded", crowded_state()], ["one_cell", one_cell_state()], ["edge_16", edge_state()], ["empty", L.state(5, 5)],
			["gas_pocket", gas_pocket_state()]]:
		var state_name: String = row[0]
		var state: LiquidState = row[1]
		stale_scratch(state)
		rows.append(hand_inputs(state_name, state))
	return rows


static func scene_rows() -> Array[Array]:
	## The eight scenes, [name, the cell tick at its hash point] each: the
	## golden scene and the scenario suite's four, built from that suite's
	## own events and constants (its calm pool by its own builder, so that
	## the scene is the suite's and not a copy of it), the tall pool, and
	## the two at rest: the suite's calm pool at tick CALM_TICK, past the
	## tick whose substeps bring its pressure to the fixed point, and its
	## level row of water laid on mercury (the events of laid_on_mercury)
	## at the tick the suite's S.LAID_ASLEEP_FROM names, the first whose
	## substeps the twin skips. That they are at rest is not taken from
	## those figures: the scene's own tick must leave its particles and its
	## pressure as they were and its flag clear (faults).
	var rows: Array[Array] = []
	var golden := L.golden_setup()
	L.run_to_hash_point(golden, GOLDEN_TICK + 1)
	rows.append(["golden_tick_5", golden])

	var fill := L.cauldron(16, 12)
	fill.apply_inputs([L.pour(0, L.GOLDEN_NOZZLE_X, true), L.pour(S.FILL_OFF_TICK, L.GOLDEN_NOZZLE_X, false)])
	L.run_to_hash_point(fill, FILL_TICK + 1)
	rows.append(["fill_pouring", fill])

	var bubble: CellTick = S.calm_pool(16)
	bubble.apply_inputs([paint(S.BUBBLE_TICK, S.WELL, H.STEAM, S.BUBBLE_AMOUNT, CellWorld.OWNER_GAS)])
	L.run_to_hash_point(bubble, BUBBLE_AT_TICK + 1)
	rows.append(["bubble_rising", bubble])

	var wash := L.cauldron(16, 12)
	wash.apply_inputs([paint(0, S.PILE_EDGE, H.SAND, ONE, CellWorld.OWNER_POWDER), paint(0, S.PILE_BACK, H.SAND, ONE, CellWorld.OWNER_POWDER),
		L.pour(0, S.WASH_NOZZLE_X, true), L.pour(S.WASH_OFF_TICK, S.WASH_NOZZLE_X, false)])
	L.run_to_hash_point(wash, WASH_TICK + 1)
	rows.append(["wash_sediment", wash])

	var laid := L.cauldron(16, 12)
	var events := [paint(0, S.WELL, H.MERCURY, ONE, CellWorld.OWNER_LIQUID)]
	for x in range(5, 12):
		events.append(paint(0, laid.world.idx(x, S.FLOOR_ROW), H.MERCURY, ONE, CellWorld.OWNER_LIQUID))
	for x in range(3, 14):
		events.append(paint(S.LAID_TICK, laid.world.idx(x, S.FLOOR_ROW - 1), H.WATER, ONE, CellWorld.OWNER_LIQUID))
	laid.apply_inputs(events)
	L.run_to_hash_point(laid, S.LAID_TICK + 1)
	rows.append(["laid_on_mercury", laid])

	var tall := L.cauldron(TALL_WIDTH, TALL_HEIGHT)
	var paints := []
	for y: int in TALL_MERCURY_ROWS + TALL_WATER_ROWS:
		var sub := H.MERCURY if TALL_MERCURY_ROWS.has(y) else H.WATER
		for x in range(TALL_WIDTH):
			var cell := tall.world.idx(x, y)
			if tall.world.mask[cell] == CellWorld.MASK_OPEN:
				paints.append(paint(0, cell, sub, ONE, CellWorld.OWNER_LIQUID))
	tall.apply_inputs(paints)
	L.run_to_hash_point(tall, TALL_TICK + 1)
	rows.append(["tall_pool", tall])

	var calm: CellTick = S.calm_pool(16)
	L.run_to_hash_point(calm, CALM_TICK + 1)
	rows.append(["calm_at_rest", calm])

	var layered := L.cauldron(16, 12)
	layered.apply_inputs(events)
	L.run_to_hash_point(layered, S.LAID_ASLEEP_FROM + 1)
	rows.append(["layered_at_rest", layered])
	return rows


static func tick_inputs(scene_name: String, t: CellTick) -> Dictionary:
	## A scene: the twin as it stands at the hash point ("start", a copy),
	## the twelve inputs of the tick it stands at, and whether the list of
	## twin_stages is the driver's: a copy of the twin's state is taken
	## through the tick's substeps by the list (the spigot's stage first
	## when the spigot is on, then every stage, then the flag's flip), the
	## copy before stage 1 of each substep kept as an input, while a copy
	## of the twin runs the same substep by its own driver with its skip
	## off; "driver" is "equal" when the two states compared equal after
	## every substep, else the first difference. "moves" says whether the
	## particles or the pressure of the last input differ from the
	## first's, and "flags" counts the substeps that left their changed
	## flag set: a scene at rest has neither. "run" and "skipped" are what
	## the twin's own driver, its skip on, makes of the tick's twelve
	## substeps in one call, "asleep" and "woken" its verdict and its wake
	## at the hash point; the rest is what the first input holds (_holds).
	var start := LiquidParity.twin_copy(t.solver as LiquidTwinSolver)
	var driven := LiquidParity.twin_copy(start)
	driven.skip_enabled = false
	var tick := t.tick_index - 1
	var work := LiquidParity.copy_of(start.state)
	var inputs: Array[LiquidState] = []
	var driver := "equal"
	var all := twin_stages().size()
	var flags := 0
	for k in range(SUBSTEPS):
		var on: bool = work.spigot["on"]
		if on:
			LiqSpigot.run(work, tick, k, t.run_seed)
		inputs.append(LiquidParity.copy_of(work))
		run_twin_stages(work, all)
		flags += work.changed[work.flag]
		work.flag = 1 - work.flag
		driven.run_substeps(k, 1)
		var difference := LiquidParity.compare(driven.state, work)
		if difference != "equal" and driver == "equal":
			driver = "substep %d: %s" % [k, difference]
	var settled_powder := 0
	for c in range(t.world.cell_count):
		if t.bridge.obstacle_mask[c] == 1 and t.world.mask[c] != CellWorld.MASK_WALL:
			settled_powder += 1
	var slept := LiquidParity.twin_copy(start)
	slept.run_substeps(0, SUBSTEPS)
	var first := inputs[0]
	var last := inputs[SUBSTEPS - 1]
	var asleep: bool = start.get(LiquidParity.TWIN_ASLEEP)
	var woken: bool = start.get(LiquidParity.TWIN_WOKEN)
	var scene := {"name": scene_name, "hand": false, "props": t.props, "run_seed": t.run_seed, "start": start, "inputs": inputs,
		"driver": driver, "moves": first.particles != last.particles or first.p != last.p, "flags": flags,
		"settled_powder": settled_powder, "run": slept.substeps_run() - start.substeps_run(),
		"skipped": slept.substeps_skipped() - start.substeps_skipped(), "asleep": asleep, "woken": woken}
	scene.merge(_holds(first))
	return scene


static func hand_inputs(state_name: String, s: LiquidState) -> Dictionary:
	## A state laid by hand as a scene of one input, with a fresh twin over
	## it as its start (LiquidParity.twin_over: awake, not woken, tick 0,
	## the hand states' seed). The input is the start's own state: a test
	## runs on copies of it.
	var inputs: Array[LiquidState] = [s]
	var scene := {"name": state_name, "hand": true, "props": L.props(), "run_seed": HAND_SEED,
		"start": LiquidParity.twin_over(s, L.props(), HAND_SEED, 0), "inputs": inputs, "driver": "equal", "moves": true, "flags": 1,
		"settled_powder": 0, "run": 0, "skipped": 0, "asleep": false, "woken": false}
	scene.merge(_holds(s))
	return scene


static func _holds(first: LiquidState) -> Dictionary:
	## What a scene's first input holds, for faults: its live count, its
	## live gas and sediment particles, how many liquids its live liquid
	## particles are of, and whether its spigot is on.
	var gas := 0
	var sediment := 0
	var liquids := {}
	for i in range(first.live):
		if first.particle(i, LiquidConstants.W_AMOUNT) == 0:
			continue
		var kind := first.particle(i, LiquidConstants.W_KIND)
		if kind == LiquidConstants.KIND_GAS:
			gas += 1
		elif kind == LiquidConstants.KIND_SEDIMENT:
			sediment += 1
		else:
			liquids[first.particle(i, LiquidConstants.W_SUBSTANCE)] = true
	var on: bool = first.spigot["on"]
	return {"live": first.live, "gas": gas, "sediment": sediment, "liquids": liquids.size(), "on": on}


static func faults(rows: Array[Dictionary]) -> PackedStringArray:
	## What the scenes fail to show of what they were chosen for: the
	## golden scene and the fill with the spigot on, the bubble scene a gas
	## particle, the wash sediment and settled powder in the obstacle mask,
	## the laid pool two liquids, the tall pool two liquids on a grid
	## wider and taller than one workgroup, the gas pocket state gas,
	## sediment and two liquids; every scene particles (and the empty state
	## none); every scene but the two at rest a tick in which the
	## particles or the pressure change and of which the twin's own driver
	## runs a substep; and the two at rest (AT_REST) a tick that changes
	## neither and leaves the changed flag clear after every one of its
	## substeps, the layered one with two liquids, with a twin that stands
	## asleep and not woken at the hash point and skips the twelve
	## substeps.
	var found := PackedStringArray()
	var facts := {}
	for row in rows:
		facts[row["name"]] = row
	var wanted := {"golden_tick_5": ["on"], "fill_pouring": ["on"], "bubble_rising": ["gas"], "wash_sediment": ["sediment", "settled_powder"],
		"laid_on_mercury": ["two liquids"], "tall_pool": ["two liquids"], "calm_at_rest": [], "layered_at_rest": ["two liquids"],
		"crowded": ["gas", "sediment", "two liquids"], "one_cell": [], "edge_16": [], "empty": ["no particle"],
		"gas_pocket": ["gas", "sediment", "two liquids"]}
	for scene_name: String in wanted:
		if not facts.has(scene_name):
			found.append("%s: no such scene" % scene_name)
			continue
		var fact: Dictionary = facts[scene_name]
		var live: int = fact["live"]
		var moves: bool = fact["moves"]
		var wants: Array = wanted[scene_name]
		if live == 0 and not wants.has("no particle"):
			found.append("%s: no particle" % scene_name)
		var hand: bool = fact["hand"]
		if AT_REST.has(scene_name):
			var asleep: bool = fact["asleep"]
			var woken: bool = fact["woken"]
			if moves or int(fact["flags"]) != 0:
				found.append("%s: not at rest (its tick changes its particles or its pressure: %s; substeps that set the flag: %d)" % [
					scene_name, str(moves), int(fact["flags"])])
			if not asleep or woken or int(fact["run"]) != 0 or int(fact["skipped"]) != SUBSTEPS:
				found.append("%s: its twin does not sleep through the tick (asleep %s, woken %s, %d run, %d skipped)" % [
					scene_name, str(asleep), str(woken), int(fact["run"]), int(fact["skipped"])])
		elif not moves:
			found.append("%s: nothing changes in its tick" % scene_name)
		elif not hand and int(fact["run"]) == 0:
			found.append("%s: its twin runs no substep of the tick" % scene_name)
		for want: String in wants:
			var held := false
			match want:
				"no particle":
					held = live == 0
				"on":
					held = fact["on"]
				"two liquids":
					held = int(fact["liquids"]) >= 2
				_:
					held = int(fact[want]) > 0
			if not held:
				found.append("%s: no %s" % [scene_name, want])
	return found


static func edge_scenes() -> Array[Dictionary]:
	## The three states at the lower edge of a carried density (the
	## header's last paragraph), the one laying of them: the tick parity
	## runs them on a device and tests/unit/test_liquid_table_range.gd
	## runs the twin on them headless and derives their figures
	## (table_range_density_at_the_stages_edge). Two are spawned: a twin
	## set up on thin_props' table at 4x4 with no obstacle and the edge's
	## seed, and one request of Thin, EDGE_ROWS' amount at no energy,
	## spawned into EDGE_CELL by its apply at tick 0 (the apply's split
	## halves the larger one: two particles in the cell, the fill the
	## same). And thin_pressed is laid by hand with no request: the two
	## halves, EDGE_HALVES, at the cell's mid height, a quarter cell left
	## and right of its centre, the left one moving left and the right
	## one right at EDGE_SPEED, so that stage 2 gives the cell's left face
	## -EDGE_SPEED / 2 and its right face EDGE_SPEED / 2 (each face takes
	## three quarters of the near particle and a quarter of the far one,
	## by position alone) and the cell a divergence of EDGE_SPEED. A scene
	## is {"name", "hand": whether the state was laid by hand (the third)
	## or by an apply of its request (the first two), "props", "run_seed",
	## "spawns": the request, empty for the state laid by hand, "start":
	## the twin as it stands after its apply, or over the state laid (a
	## test drives copies of it), "edge": what makes the state the edge,
	## read from a copy of the twin after its first substep: [the cell's
	## rho, its inv_rho, the pressure solve's weight sum for it, 0 for a
	## cell that is not FLUID and has no equation, the pressure the solve
	## left in it]}.
	var rows: Array[Dictionary] = []
	for row in EDGE_ROWS:
		var scene_name: String = row[0]
		var amount: int = row[1]
		var props := L.thin_props()
		var twin := LiquidTwinSolver.new()
		twin.setup(4, 4, props, EDGE_SEED)
		var spawns: Array[Dictionary] = [{"cell": EDGE_CELL, "substance": props.size() - 1, "kind": LiquidConstants.KIND_LIQUID, "amount": amount,
			"energy": 0}]
		twin.apply(LiquidEdits.new(), spawns, CellTick.spigot_off(), 0)
		rows.append({"name": scene_name, "hand": false, "props": props, "run_seed": EDGE_SEED, "spawns": spawns, "start": twin,
			"edge": _edge_of(twin)})
	var thin := L.thin_props()
	var pressed := LiquidState.new(4, 4, thin.size())
	pressed.set_substance_table(thin)
	var mid_x := (EDGE_CELL % pressed.width) * POS_ONE + POS_ONE / 2
	var mid_y := (EDGE_CELL / pressed.width) * POS_ONE + POS_ONE / 2
	L.add(pressed, mid_x - POS_ONE / 4, mid_y, -EDGE_SPEED, 0, thin.size() - 1, LiquidConstants.KIND_LIQUID, EDGE_HALVES[0], 0)
	L.add(pressed, mid_x + POS_ONE / 4, mid_y, EDGE_SPEED, 0, thin.size() - 1, LiquidConstants.KIND_LIQUID, EDGE_HALVES[1], 0)
	var none: Array[Dictionary] = []
	var over := LiquidParity.twin_over(pressed, thin, EDGE_SEED, 0)
	rows.append({"name": "thin_pressed", "hand": true, "props": thin, "run_seed": EDGE_SEED, "spawns": none, "start": over, "edge": _edge_of(over)})
	return rows


static func _edge_of(twin: LiquidTwinSolver) -> Array[int]:
	## What makes an edge scene the edge: [rho, inv_rho, the pressure
	## solve's weight sum, the pressure] of EDGE_CELL after one substep of
	## a copy of the twin (the weight sum 0 for a cell that is not FLUID).
	var probe := LiquidParity.twin_copy(twin)
	probe.run_substeps(0, 1)
	var s := probe.state
	var weights := 0
	if s.type[EDGE_CELL] == LiquidConstants.TYPE_FLUID:
		weights = LiqJacobi.terms(s, s.p, EDGE_CELL % s.width, EDGE_CELL / s.width)[1]
	return [s.rho[EDGE_CELL], s.inv_rho[EDGE_CELL], weights, s.p[EDGE_CELL]]


static func draw(a: int, b: int, modulus: int) -> int:
	## The hand states' draw: FixedMath.hash32(HAND_SEED, a, b, 0) reduced
	## to 0 .. modulus - 1.
	return FixedMath.hash32(HAND_SEED, a, b, 0) % modulus


static func crowded_state() -> LiquidState:
	## The crowded state: a 5x5 grid with its wall ring (the fixture's
	## state: the interior is the cells (1, 1) to (3, 3)) and every one of
	## its 25 * MERGE_ABOVE = 400 particle slots in use. Laid by hand
	## first, each group for a branch of the stages:
	##   - the cells above and below the centre, (2, 1) and (2, 3): twenty
	##     particles each of the four substances in turn, 20_000 to
	##     119_999 a particle, about 1.4 cells: full cells for the centre's
	##     minorities to push against;
	##   - (1, 2): eight waters of 70_000 (FLUID, not full) with a mercury
	##     particle (it sinks, and the cell below, (1, 3), is empty), a
	##     steam bubble and an ash grain (they rise, and the cell above,
	##     (1, 1), is not full);
	##   - (3, 2): eight waters with an ash grain (the cell above, (3, 1),
	##     is AIR: the grain is afloat) and a mercury particle;
	##   - (3, 3): eight waters with a mercury particle over the floor
	##     ring;
	##   - (1, 1): four waters and four mercury particles of 65_536 each, a
	##     tie for the dominant substance, in a cell that holds FLUID_FILL_Q
	##     to the quantum (FLUID, and no AIR cell for the grains under it
	##     to float against) under the ring and is not full (the density
	##     correction pulled on it until the settling plan's Task 16);
	##   - (3, 1): two waters of 50_000 and a steam bubble under the ring
	##     (an AIR cell);
	##   - the wall cells (2, 4) and (2, 0): a water with a mercury
	##     particle in the bottom row and a water with a steam bubble in
	##     the top row (the cell below, or above, is off the grid);
	##   - a particle on a u face and one on a v face of each lattice, both
	##     fractions 0 (the weight product is 2^32), the four corners of
	##     the grid and a particle near the middle of each side (the
	##     samples clamp and the far faces are skipped), all inside wall
	##     cells but the lattice ones.
	## The rest of the slots, three quarters of the capacity, lie in the
	## centre cell (2, 2) at drawn places, of water, mercury, steam as gas
	## and sand as sediment in turn, each axis of the velocity at the cap
	## with a drawn sign, 3000 to 4999 a particle (the cell holds about 1.2
	## cells) with an energy of 2^24 and a little (the cell's energy sum
	## passes 2^32); every tenth of them is dead.
	var s := L.state(5, 5)
	var water := H.WATER
	var mercury := H.MERCURY
	var liquid := LiquidConstants.KIND_LIQUID
	var gas := LiquidConstants.KIND_GAS
	var sediment := LiquidConstants.KIND_SEDIMENT
	var subs: Array[int] = [water, mercury, H.STEAM, H.SAND]
	var kinds: Array[int] = [liquid, liquid, gas, sediment]
	var half := POS_ONE / 2
	var edge := 5 * POS_ONE - 1
	for column: int in [1, 3]:
		for n in range(20):
			var i := s.live
			L.add(s, 2 * POS_ONE + draw(2, i, POS_ONE), column * POS_ONE + draw(3, i, POS_ONE),
				draw(4, i, 4 * POS_ONE + 1) - 2 * POS_ONE, draw(5, i, 4 * POS_ONE + 1) - 2 * POS_ONE,
				subs[n % 4], kinds[n % 4], 20_000 + draw(1, i, 100_000), 300_000 + draw(6, i, 1000))
	# [cell x, cell y, substance, kind, amount] of the particles laid one by one, each at a drawn place in its cell.
	var laid: Array[Array] = []
	for cell: Array in [[1, 2], [3, 2], [3, 3]]:
		for n in range(8):
			laid.append([cell[0], cell[1], water, liquid, 70_000])
	laid.append_array([[1, 2, mercury, liquid, 30_000], [1, 2, H.STEAM, gas, 20_000], [1, 2, H.ASH, sediment, 25_000],
		[3, 2, H.ASH, sediment, 25_000], [3, 2, mercury, liquid, 30_000], [3, 3, mercury, liquid, 30_000]])
	for n in range(8):
		laid.append([1, 1, water if n % 2 == 0 else mercury, liquid, 65_536])
	laid.append_array([[3, 1, water, liquid, 50_000], [3, 1, water, liquid, 50_000], [3, 1, H.STEAM, gas, 20_000],
		[2, 4, water, liquid, 50_000], [2, 4, mercury, liquid, 10_000], [2, 0, water, liquid, 50_000], [2, 0, H.STEAM, gas, 10_000]])
	for row in laid:
		var i := s.live
		var cx: int = row[0]
		var cy: int = row[1]
		var sub: int = row[2]
		var kind: int = row[3]
		var amount: int = row[4]
		L.add(s, cx * POS_ONE + draw(2, i, POS_ONE), cy * POS_ONE + draw(3, i, POS_ONE), draw(4, i, 2 * POS_ONE + 1) - POS_ONE,
			draw(5, i, 2 * POS_ONE + 1) - POS_ONE, sub, kind, amount, 280_000 + draw(6, i, 1000))
	# [x, y, vel_x, vel_y] of the particles placed to the quantum.
	var placed: Array[Array] = [
		[3 * POS_ONE, 3 * POS_ONE + half, 70_000, -30_000], [3 * POS_ONE + half, 3 * POS_ONE, -70_000, 30_000],
		[2 * POS_ONE, POS_ONE + half, 1, -1], [POS_ONE + half, 2 * POS_ONE, -1, 1],
		[0, 0, 5000, 5000], [edge, 0, -5000, 5000], [0, edge, 5000, -5000], [edge, edge, -5000, -5000],
		[100, 2 * POS_ONE + 7, 900, -900], [edge - 100, 2 * POS_ONE + 9, -900, 900],
		[2 * POS_ONE + 11, 100, 800, 800], [2 * POS_ONE + 13, edge - 100, -800, -800],
	]
	for row in placed:
		var x: int = row[0]
		var y: int = row[1]
		var vx: int = row[2]
		var vy: int = row[3]
		L.add(s, x, y, vx, vy, water, liquid, 50_000, 290_000)
	var cap := LiquidConstants.VEL_CAP_Q
	var n := 0
	while s.live < LiquidGpuFrame.capacity_of(5, 5):
		var i := s.live
		var amount := 0 if n % 10 == 9 else 3000 + draw(1, i, 2000)
		L.add(s, 2 * POS_ONE + draw(2, i, POS_ONE), 2 * POS_ONE + draw(3, i, POS_ONE),
			cap if draw(4, i, 2) == 0 else -cap, cap if draw(5, i, 2) == 0 else -cap,
			subs[n % 4], kinds[n % 4], amount, (1 << 24) + draw(6, i, 1000))
		n += 1
	return s


static func one_cell_state() -> LiquidState:
	## The longest run there can be: a 3x3 grid with no obstacle and all
	## of its 9 * MERGE_ABOVE = 144 particle slots in the cell (1, 0), in
	## the grid's top row (a FLUID cell with open sky above it), of water,
	## at drawn places and drawn velocities up to a cell a tick, 7000
	## quanta each (the cell holds 1_008_000, just under a cell).
	var s := LiquidState.new(3, 3, L.props().size())
	s.set_substance_table(L.props())
	for i in range(LiquidGpuFrame.capacity_of(3, 3)):
		L.add(s, POS_ONE + draw(7, i, POS_ONE), draw(8, i, POS_ONE), draw(9, i, 2 * POS_ONE + 1) - POS_ONE,
			draw(10, i, 2 * POS_ONE + 1) - POS_ONE, H.WATER, LiquidConstants.KIND_LIQUID, 7000, 4000)
	return s


static func edge_state() -> LiquidState:
	## The grid's far edges where a workgroup ends: a 16x17 grid (the nodes
	## are 17 by 18, one more than a 16 by 16 group in each direction, and
	## the 273 entries of cell_start are not whole groups of 64), with a
	## particle of water in every cell of the right column and of the
	## bottom row, at drawn places and velocities up to a cell a tick,
	## 600_000 quanta in every other cell and 100_000 in the rest (FLUID
	## and AIR cells in turn along both edges), and four particles on the
	## grid's last quantum of each axis. Then, inside the grid and after
	## those, the cells of edge_slabs laid for stages 2 to 3c on the
	## settling design's amendment 1 (the settling plan's Task 16b), each
	## particle at rest (velocity 0) unless its row says otherwise, the
	## n-th of a cell at its cell's corner plus (2 * (n % 4) + 1) / 8 of a
	## cell across and (2 * (n / 4) + 1) / 4 down, and the obstacle
	## EDGE_OBSTACLE, the grid's one:
	##   - S19 (stage 3's ranking): (8, 3), two eighths of water and three
	##     of air as gas, a FLUID cell whose largest sum over every kind is
	##     the air's; (10, 3), two and two, the air's sum tied with the
	##     water's, air's id 1 under water's 4: ranked over every kind both
	##     would lead with air, ranked over liquid and sediment both lead
	##     with water;
	##   - S21 (stage 2's liquid at rest): row 5, x from 1 to 8, an eighth
	##     of water each, its velocity (16_383, 0), (-16_383, 0), (16_384,
	##     0), (-16_384, 0), (0, 16_383), (0, -16_383), (0, 16_384), (0,
	##     -16_384): one quantum inside QUIET_SPEED_Q and at it, both signs,
	##     on each axis; each an AIR cell over an empty AIR cell (those at
	##     rest are not borne: p_air 0);
	##   - S25 (stage 3b's bank, stage 3c's thrust): (2, 9) and (3, 9) a
	##     full cell of mercury each; (2, 8) over the first, four eighths
	##     of water, an eighth of mercury and an eighth of sand as sediment
	##     (both sink and the full mercury below carries them: each in its
	##     own slab), a sixteenth of ash as sediment (it rises, and (2, 7),
	##     five eighths of water, fits it: in the water's slab) and a
	##     sixteenth of air as gas, three slabs (mercury 131_072, sand
	##     131_072, water 589_824); (3, 8) over the second, five eighths of
	##     water, an eighth of mercury (carried: its own slab) and a
	##     sixteenth of steam as gas, two slabs; (5, 8), five eighths of
	##     water and an eighth of mercury over the empty (5, 9), which fits
	##     it: one slab, the mercury in the water's;
	##   - S22 (stage 3c's pressing cell): (8, 9), two eighths of water at
	##     rest over (8, 10), a full cell of water (FLUID); (12, 9), the
	##     same over the obstacle (12, 10); and (4, 16), in the bottom row
	##     beside the edge's particle of 100_000 there, an eighth of water
	##     at rest: three AIR cells borne three ways; and (12, 8), a full
	##     cell of water at rest over (12, 9), a FLUID cell with a pressing
	##     AIR cell under it laid by hand (the settling plan's Task 20: the
	##     drawn particles give the one other, (15, 12) over (15, 13)).
	var s := LiquidState.new(16, 17, L.props().size())
	s.set_substance_table(L.props())
	var cells: Array[Array] = []
	for y in range(17):
		cells.append([15, y])
	for x in range(15):
		cells.append([x, 16])
	for cell in cells:
		var i := s.live
		var cx: int = cell[0]
		var cy: int = cell[1]
		L.add(s, cx * POS_ONE + draw(15, i, POS_ONE), cy * POS_ONE + draw(16, i, POS_ONE), draw(17, i, 2 * POS_ONE + 1) - POS_ONE,
			draw(18, i, 2 * POS_ONE + 1) - POS_ONE, H.WATER, LiquidConstants.KIND_LIQUID, 600_000 if i % 2 == 0 else 100_000, 300_000)
	var last_x := 16 * POS_ONE - 1
	var last_y := 17 * POS_ONE - 1
	for corner: Array in [[last_x, POS_ONE / 2], [last_x, last_y], [POS_ONE / 2, last_y], [last_x, 9 * POS_ONE]]:
		var x: int = corner[0]
		var y: int = corner[1]
		L.add(s, x, y, 40_000, 40_000, H.WATER, LiquidConstants.KIND_LIQUID, 50_000, 300_000)
	s.obstacle[EDGE_OBSTACLE[1] * s.width + EDGE_OBSTACLE[0]] = 1
	var placed := {}
	for row in edge_slabs():
		var cx: int = row[0]
		var cy: int = row[1]
		var count: int = row[4]
		var vx: int = row[6] if row.size() > 6 else 0
		var vy: int = row[7] if row.size() > 6 else 0
		for _particle in range(count):
			var n: int = placed.get(cx + cy * s.width, 0)
			placed[cx + cy * s.width] = n + 1
			L.add(s, cx * POS_ONE + POS_ONE * (2 * (n % 4) + 1) / 8, cy * POS_ONE + POS_ONE * (2 * (n / 4) + 1) / 4, vx, vy,
				row[2], row[3], row[5], 300_000)
	return s


static func edge_slabs() -> Array[Array]:
	## The cells edge_16 lays inside its grid for stages 2 to 3c
	## (edge_state; the settling plan's Task 16b): [cell x, cell y,
	## substance, kind, how many particles, the amount of each, and the
	## velocity's x and y where it is not 0], in eighths of a cell (e) and
	## sixteenths.
	var e := ONE / 8
	var liquid := LiquidConstants.KIND_LIQUID
	var gas := LiquidConstants.KIND_GAS
	var sediment := LiquidConstants.KIND_SEDIMENT
	var quiet := LiquidConstants.QUIET_SPEED_Q
	var rows: Array[Array] = [
		# S19: the air leads the cell over every kind, then ties the water.
		[8, 3, H.WATER, liquid, 2, e], [8, 3, H.AIR, gas, 3, e],
		[10, 3, H.WATER, liquid, 2, e], [10, 3, H.AIR, gas, 2, e],
		# S21: one quantum inside QUIET_SPEED_Q and at it, both signs, each axis.
		[1, 5, H.WATER, liquid, 1, e, quiet - 1, 0],
		[2, 5, H.WATER, liquid, 1, e, 1 - quiet, 0],
		[3, 5, H.WATER, liquid, 1, e, quiet, 0],
		[4, 5, H.WATER, liquid, 1, e, -quiet, 0],
		[5, 5, H.WATER, liquid, 1, e, 0, quiet - 1],
		[6, 5, H.WATER, liquid, 1, e, 0, 1 - quiet],
		[7, 5, H.WATER, liquid, 1, e, 0, quiet],
		[8, 5, H.WATER, liquid, 1, e, 0, -quiet],
		# S25: three slabs over full mercury, two slabs, and an unheld minority in the leader's slab.
		[2, 9, H.MERCURY, liquid, 8, e], [3, 9, H.MERCURY, liquid, 8, e],
		[2, 7, H.WATER, liquid, 5, e],
		[2, 8, H.WATER, liquid, 4, e], [2, 8, H.MERCURY, liquid, 1, e],
		[2, 8, H.SAND, sediment, 1, e], [2, 8, H.ASH, sediment, 1, e / 2],
		[2, 8, H.AIR, gas, 1, e / 2],
		[3, 8, H.WATER, liquid, 5, e], [3, 8, H.MERCURY, liquid, 1, e],
		[3, 8, H.STEAM, gas, 1, e / 2],
		[5, 8, H.WATER, liquid, 5, e], [5, 8, H.MERCURY, liquid, 1, e],
		# S22: AIR cells of liquid at rest borne by a FLUID cell, by the obstacle and by the bottom row; a FLUID cell over the one the
		# obstacle bears.
		[8, 9, H.WATER, liquid, 2, e], [8, 10, H.WATER, liquid, 8, e],
		[12, 9, H.WATER, liquid, 2, e], [4, 16, H.WATER, liquid, 1, e], [12, 8, H.WATER, liquid, 8, e],
	]
	return rows


static func gas_pocket_state() -> LiquidState:
	## The state laid for stages 8 to 12: POCKET_ROWS, 10x9 with no wall
	## ring (the grid's edge is the wall of every border face), each cell
	## filled as its letter says, its particles on the cell's grid of four
	## columns and two rows (particle n at the cell's corner plus (2 * (n %
	## 4) + 1) / 8 of a cell across and (2 * (n / 4) + 1) / 4 down, each
	## moved by a drawn sixteenth of a cell at the most), an eighth of a
	## cell each, with drawn velocities up to POCKET_SPEED in each axis:
	##   - (2, 0), (0, 3) and (0, 4): steam alone, five eighths, a FLUID
	##     cell at steam's density (inv_rho about 109 million against
	##     water's 65_536): the first in the top row between water cells
	##     with an AIR cell under it (the kept face under it has no liquid
	##     on either side), the other two one over the other against the
	##     left edge, under the surface, water above and beside them;
	##   - (0, 5): sediment alone, six eighths, a FLUID cell with no liquid,
	##     under the two of steam. The faces between those three cells
	##     have no liquid on either side, and the pressure steps around
	##     cells so light, left by the stale pressures at steam's inv_rho,
	##     put tens of cells a tick on the faces there: their Laplacian
	##     passes the viscosity's denominator, so a face viscosity that is
	##     not the rule's 0 would move them;
	##   - mercury beside water in rows 1 to 8;
	##   - (8, 0): water boxed by the obstacles (7, 0), (9, 0), (8, 1) and
	##     the grid's top edge: a FLUID cell with no neighbour in the solve;
	##     (2, 6) an obstacle inside the pool;
	##   - (1, 1) and (2, 1), two AIR cells side by side, and (2, 3) and (2,
	##     4), two one over the other, each pair enclosed by FLUID cells:
	##     the u face and the v face between them are candidates with four
	##     kept neighbours;
	##   - the open air right of the pool, up to five cells from it: faces
	##     one, two and three steps from a kept face; (7, 3) holds two
	##     eighths of water in the middle of it (an AIR cell with
	##     particles);
	##   - (4, 6): five eighths of water under a full cell, which the
	##     density correction pulled on until the settling plan's Task 16;
	##   - FLUID cells in the top row, the bottom row and against the left
	##     and right edges (kept faces whose Laplacian reads past the
	##     lattice).
	var width := POCKET_ROWS[0].length()
	var height := POCKET_ROWS.size()
	var s := LiquidState.new(width, height, L.props().size())
	s.set_substance_table(L.props())
	var liquid := LiquidConstants.KIND_LIQUID
	# letter -> [substance, kind, particles]
	var fills := {"W": [H.WATER, liquid, 8], "w": [H.WATER, liquid, 5], "M": [H.MERCURY, liquid, 8],
		"G": [H.STEAM, LiquidConstants.KIND_GAS, 5], "S": [H.SAND, LiquidConstants.KIND_SEDIMENT, 6], "a": [H.WATER, liquid, 2]}
	for y in range(height):
		for x in range(width):
			var letter := POCKET_ROWS[y][x]
			if letter == "#":
				s.obstacle[y * width + x] = 1
			if not fills.has(letter):
				continue
			var fill: Array = fills[letter]
			var count: int = fill[2]
			for n in range(count):
				var i := s.live
				L.add(s, x * POS_ONE + POS_ONE * (2 * (n % 4) + 1) / 8 + draw(21, i, POS_ONE / 8) - POS_ONE / 16,
					y * POS_ONE + POS_ONE * (2 * (n / 4) + 1) / 4 + draw(22, i, POS_ONE / 8) - POS_ONE / 16,
					draw(23, i, 2 * POCKET_SPEED + 1) - POCKET_SPEED, draw(24, i, 2 * POCKET_SPEED + 1) - POCKET_SPEED,
					fill[0], fill[1], ONE / 8, 600_064)
	return s


static func alternating_pair() -> LiquidState:
	## The first of clause 8's two states typed by hand (the settling
	## plan's Task 16c, remedy A; tests/unit/test_liquid_pressure.gd's
	## jacobi_alternation_leaves_flag_clear derives it): a 4x3 state typed
	## as stage 3 types an obstacle ring (LiquidTestHelpers.typed_state),
	## two water cells walled in, (1, 1) = 5 and (2, 1) = 6, TYPE_FLUID at
	## inv_rho 65_536, div 0, p 100 at cell 5 and 40 at cell 6, every other
	## p 0, the changed flag's word 0. Each cell's one side in the solve
	## is the other cell, a FLUID side of its row at the mean (65_536 +
	## 65_536) / 2 = 65_536: cell 5's new pressure is 65_536 * 40 /
	## 65_536 = 40 and cell 6's 100, each 60 from the cell's own, outside
	## P_SETTLE_Q = 1, so every sweep swaps the two values and the ring
	## writes 0 over 0. From this state: one sweep swaps them and, the
	## last of an odd count, stores 40 where it read 100: the flag 1; two
	## sweeps end on the start, every store of sweep 1 the word it
	## overwrites: the flag 0; three end swapped: the flag 1; 40 end on
	## the start: the flag 0. No particle: the solve is run on it alone,
	## the stages before it would type every cell AIR.
	var s := L.typed_state(4, 3)
	s.type[5] = LiquidConstants.TYPE_FLUID
	s.type[6] = LiquidConstants.TYPE_FLUID
	s.inv_rho[5] = PAIR_INV
	s.inv_rho[6] = PAIR_INV
	s.p[5] = 100
	s.p[6] = 40
	s.changed[s.flag] = 0
	return s


static func scratch_column() -> LiquidState:
	## The second of clause 8's two states typed by hand (the settling
	## plan's Task 16c; tests/unit/test_liquid_pressure.gd's
	## jacobi_first_sweep_reads_no_scratch and jacobi_settle_fixed_point
	## derive it): a 3x5 state typed with its ring, a water column of two
	## cells, (1, 2) = 7 and (1, 3) = 10, TYPE_FLUID at inv_rho 65_536
	## under the AIR cell (1, 1) = 4, its faces given stage 6's gravity and
	## its divergence stage 7's (LiqGravity.run, LiqDivergence.run: div 0
	## at cell 7 and -3276 at cell 10), p at the column's fixed point,
	## 3274 at cell 7 and 6550 at cell 10, which every sweep reproduces;
	## every cell of p_next 1000 + the cell's index (1007 at cell 7, 1010
	## at cell 10), no word of the field, as an earlier substep's scratch;
	## the changed flag's word 0. At any count the solve ends on the field
	## it began with and leaves the flag 0: sweep 0 overwrites p_next and
	## compares nothing, every later sweep stores the word it overwrites,
	## and the copy after an odd count copies the field over itself.
	var s := L.typed_state(3, 5)
	s.type[7] = LiquidConstants.TYPE_FLUID
	s.type[10] = LiquidConstants.TYPE_FLUID
	s.inv_rho[7] = PAIR_INV
	s.inv_rho[10] = PAIR_INV
	LiqGravity.run(s)
	LiqDivergence.run(s)
	s.p[7] = 3274
	s.p[10] = 6550
	for c in range(s.cell_count):
		s.p_next[c] = 1000 + c
	s.changed[s.flag] = 0
	return s


static func stale_scratch(s: LiquidState) -> void:
	## Gives a state laid by hand what a state mid-run has: words left by
	## another substep in every array stages 1 to 12 write that holds no
	## state (SCRATCH), here hash draws, so that a stage that leaves a
	## word unwritten, on the grid's border too, differs from the twin,
	## which writes it; and in every cell, walls and air included, a
	## pressure no solve left, a draw from -STALE_PRESSURE to
	## STALE_PRESSURE (the pressure is state, read by stage 8 as its
	## start: a full word there would pass the ranges the twin asserts).
	## The lists are given five entries fewer than there are particles
	## (three entries where there is no particle), drawn too, so that
	## their length is not the one the stage must set.
	for k in range(SCRATCH.size()):
		var held: PackedInt32Array = s.get(SCRATCH[k])
		for i in range(held.size()):
			held[i] = FixedMath.hash32(HAND_SEED, 100 + k, i, 0)
	for c in range(s.cell_count):
		s.p[c] = draw(98, c, 2 * STALE_PRESSURE + 1) - STALE_PRESSURE
	s.cell_particles.resize(maxi(0, s.live - 5) if s.live > 0 else 3)
	for i in range(s.cell_particles.size()):
		s.cell_particles[i] = FixedMath.hash32(HAND_SEED, 99, i, 0)


static func sandbox_state() -> LiquidState:
	## The sandbox's size: the 96x72 iron vessel's wall mask as the
	## obstacle mask and, in every open cell from row SANDBOX_TOP_ROW down,
	## eight particles on the cell's grid of four columns and two rows,
	## each moved by a drawn eighth of a cell at the most: mercury in the
	## rows from 60 down and water above, an eighth of a cell each, with
	## drawn velocities up to two cells a tick; every 97th particle is
	## steam as gas, every 89th sand as sediment and every 101st dead.
	var world := CellWorld.new(SANDBOX_WIDTH, SANDBOX_HEIGHT)
	Vessel.build(world, H.IRON)
	var s := LiquidState.new(SANDBOX_WIDTH, SANDBOX_HEIGHT, L.props().size())
	s.set_substance_table(L.props())
	for c in range(s.cell_count):
		if world.mask[c] == CellWorld.MASK_WALL:
			s.obstacle[c] = 1
	var i := 0
	for y in range(SANDBOX_TOP_ROW, SANDBOX_HEIGHT):
		for x in range(SANDBOX_WIDTH):
			if world.mask[world.idx(x, y)] != CellWorld.MASK_OPEN:
				continue
			for n in range(8):
				var sub := H.MERCURY if y >= 60 else H.WATER
				var kind := LiquidConstants.KIND_LIQUID
				if i % 97 == 0:
					sub = H.STEAM
					kind = LiquidConstants.KIND_GAS
				elif i % 89 == 0:
					sub = H.SAND
					kind = LiquidConstants.KIND_SEDIMENT
				var px := x * POS_ONE + POS_ONE * (2 * (n % 4) + 1) / 8 + draw(11, i, POS_ONE / 8) - POS_ONE / 16
				var py := y * POS_ONE + POS_ONE * (2 * (n / 4) + 1) / 4 + draw(12, i, POS_ONE / 8) - POS_ONE / 16
				L.add(s, px, py, draw(13, i, 4 * POS_ONE + 1) - 2 * POS_ONE, draw(14, i, 4 * POS_ONE + 1) - 2 * POS_ONE,
					sub, kind, 0 if i % 101 == 0 else ONE / 8, 600_064)
				i += 1
	return s
