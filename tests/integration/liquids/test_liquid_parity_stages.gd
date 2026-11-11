class_name TestLiquidParityStages
extends RefCounted
## Integration test, windowed (liquids design 2026-11-02, sections 6.1, 8
## and 9: P3, T8 and its "debugging switch [that] reads back and compares
## every buffer"; exact S6; plan Tasks 18 and 19): the GLSL stages of a
## substep against the twin's, word for word, on the same states: stages 1
## to 7 with 3b and 3c (Task 18) and stages 8 to 12, the pressure solve,
## the gradient, the extrapolation, the viscosity and the second wall zero
## (Task 19). Headless there is no device and the test is skipped with a
## counted SKIP line (LiquidParity.device_or_skip), never a silent pass.
## No hash and no figure of any scene is pinned: every comparison is
## LiquidParity.compare of the twin's state with the one read back from
## the GPU, but for clause 7, which reads the GPU's state against the
## state it was given.
##
## The reference. twin_stages lists the twin's stages of a substep in the
## driver's order (LiquidTwinSolver._run_substep), each with the name the
## GPU solver gives the stage. The solver's own list of the stages it has
## (LiquidDispatchPlan.SUBSTEP_STAGES) must be the first names of that
## list: the stages compared are the ones the solver says it runs, so a
## stage a later task adds joins every clause below by its line there.
## That the list is the driver's is held too: for every scene the twin's
## tick is run twice, by the driver (run_substeps, its skip off) and by
## the list on a copy, and the two states compare equal after each of the
## twelve substeps.
##
## The states (prepare). Eight scenes, each a cell tick with a twin solver
## taken at a hash point, the twelve substeps of that tick giving twelve
## inputs (the state a substep's stage 1 starts from, the spigot's stage
## already run when the spigot is on):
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
## The two at rest are states whose pressure is at its fixed point: the
## solve must reproduce it word for word and leave the changed flag clear
## (clause 7), where every other scene's tick changes its particles or its
## pressure.
## Six states laid by hand, one input each, every array the stages write
## holding stale words and every cell a pressure left by no solve
## (stale_scratch), on the grid's border as well:
##   crowded            5x5 with a wall ring and every particle slot used:
##                      three quarters of them in the centre cell, of four
##                      substances and the three kinds, at the speed cap
##                      in both signs, with energies that carry the cell's
##                      sum past a word; around it, cells laid for each
##                      way a minority particle can push (toward the
##                      grid's edge, an obstacle, an AIR cell, a cell that
##                      is not full, a full cell), particles on a face of
##                      each lattice (the weight product of 2^32), in the
##                      grid's corners (the clamps and the far face that
##                      is skipped), in wall cells, a tie for a cell's
##                      dominant substance, dead particles;
##   one_cell           3x3 with every slot of the capacity in one cell of
##                      the top row: a run as long as a run can be;
##   edge_16            16x17 with no obstacle and particles along the
##                      right column and the bottom row: the last node of
##                      each row and the last entries of cell_start lie
##                      past whole workgroups;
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
##                      cells on every edge of the grid;
##   sandbox_laid       the sandbox's 96x72 vessel with its lower part
##                      laid with particles, some tens of thousands: the
##                      size the solver runs at.
## A tally of what the twin's stages met on these states (seen) is the
## vacuity guard: every branch named there occurs at least once (seen_in
## for stages 1 to 7, seen_later for stages 8 to 12). It is counted over
## the first input of each state, the input clause 1 compares stage by
## stage, so a branch it counts is one a stage was judged on by itself
## (Task 19's fix round 1, the review's M4: counted over all twelve inputs
## of a scene, a branch met on a later input alone would have satisfied
## the guard while clause 2 saw it only inside a whole substep).
##
## The clauses (check), each an equality, the message naming the scene,
## the stage or substep and the first differing word:
## 1. Stage by stage, on the first input of every scene and hand state:
##    the twin's stage runs on a copy and the GPU's (run_stage) on the
##    upload, and the two compare "equal" after every stage; after a
##    difference the twin's state is uploaded again, so that each stage
##    is judged on the twin's input and one failure does not hide the
##    next.
## 2. The substep, on all twelve inputs of every scene and on the hand
##    states: run_substeps(k, 1) against the twin's stages run in order.
## 3. Two substeps in one call, run_substeps(0, 2), and in two calls with
##    nothing between them, each against the stages run twice: a second
##    substep recorded behind a first in one submit, or submitted behind
##    it, leaves what the twin leaves. What the clause can tell: stages 1
##    to 7 rebuild the grid from particles that no stage built so far
##    moves, so under them alone the twin's state after two runs was its
##    state after one, and the clause could not tell whether the second
##    ran (Task 18's surviving mutant X7). With stage 8 the pressure is
##    carried from one substep to the next, so a second run can change
##    the twin's state: the test finds, state by state, the words in
##    which the twin's state after two runs differs from its state after
##    one (second_tells; the printed message lists the states by those
##    words), requires some states to tell, and there a second substep
##    that did not run is a difference. By what a state tells matters
##    (Task 19's fix round 1, the review's M3): where the solve has not
##    converged within the first substep the faces and both pressure
##    arrays differ (u, v, p and p_next: three states today); where it has,
##    the one word that differs is changed[flag], which the first
##    substep's solve set and the second's stage 1 cleared with nothing to
##    set it again (eight states); and a state whose pressure is at its
##    fixed point tells nothing (the two at rest). No particle word tells
##    in any state: no stage built so far moves a particle, and the
##    positions and velocities after two substeps are those after one
##    until plan Task 20's stages, which is also when the flag turns with
##    every substep and the one word moves.
## 4. The cell lists. The scatter alone (the counts, the prefix sum and
##    the unordered scatter) gives the twin's starts and, in every run,
##    the twin's particles in some order; the sort alone, on lists whose
##    every run was reversed, gives the twin's lists; both on the two
##    hand states, whose longest runs are three quarters of a capacity
##    of 400 and a whole capacity of 144 (the range row of the sort: a run
##    is at most the particles there are, and the sort is correct and
##    bounded for any such run). And on the stale starts those states are
##    uploaded with, which are no prefix sum, the sort alone ends and
##    writes nothing but list entries.
## 5. The sandbox's size: one substep at 96x72, and the time the
##    two-substep frame takes there, printed and not judged (plan Task
##    22's gate).
## 6. Nothing is logged by the engine from the first setup to the last
##    cleanup, and every solver made is released.
## 7. The fixed point. On the first input of each scene at rest the GPU's
##    substep, by itself and not against the twin, hands back the
##    pressure it was given, word for word, with the changed flag clear
##    and the particles as they were: a converged solve reproduces itself
##    (design 6.3, 6.4).
## 8. The pressure's two buffers at any count of sweeps. The twin's solve
##    takes its count (LiqJacobi.run(s, n)) and the solver's
##    run_jacobi(n) the same: for the counts 0, 1, 2, 3, JACOBI_ITERATIONS
##    - 1 and JACOBI_ITERATIONS + 1, on the solve's own input (the state
##    after the twin's stages 1 to 7) of four states, two solves in a row
##    on each side compare equal in every array, p and p_next both: after
##    an even count and after an odd one the result is in p, p_next holds
##    what the twin's holds, and the second solve starts from where the
##    first left.
## 9. The edges (Task 19's fix round 1, the review's M2). Each of stages 8
##    to 11 alone, the twin's class against run_stage or run_jacobi, on
##    states at the edge of what its twin class takes
##    (LiquidEdgeStates.cases, laid by hand: no scene stands there): the
##    stopping rule's gap of 2^32 - 1 after 1, 2 and JACOBI_ITERATIONS
##    sweeps, a difference of two pressures of 2^32 - 1 in the gradient, a
##    sum of two inv_rho past 2^31 in the solve and in the gradient, the
##    viscosity's weight sums 2^32 - 2 and 2^31, a Laplacian whose partial
##    sums pass a word while the sum fits, the extrapolation's mean of
##    four words at the ends of the range, weights of 2^31 - 1 with
##    pressures at both ends, the gradient's quotient at 2^31 - 1, and
##    stage 9's rule that an AIR side stands at p = 0 whatever its word
##    holds. Every case must stand at its edge and be changed by the
##    twin's class (the vacuity guard; tests/unit/test_liquid_edge_states.gd
##    derives the twin's values by hand). Three kinds of state the twin
##    and the device answer differently are not parity states, and
##    LiquidEdgeStates' header says why in a sentence each: sums that give
##    a face viscosity past a signed word now stop the twin (ruling R103),
##    and a negative inv_rho and a changed word that is neither 0 nor 1
##    are outside what any stage writes.
## Break: a stage's shader writes one word more or less than its twin,
## rounds a signed quotient another way, drops a carry, reads a
## neighbour's cell for its own, keeps a face the twin zeroes, sorts no
## run, runs its dispatches in another order, leaves the pressure in the
## other buffer after an odd count, writes a converged pressure anew,
## reads the stopping rule's gap or a difference of two pressures as a
## signed word, halves a signed sum of two inv_rho, reads an AIR cell's
## pressure word, or saturates a partial sum of the Laplacian.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const S := preload("res://tests/unit/test_liquid_scenarios.gd")
const TEST_NAME := "liquid_parity_stages"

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
## The frames the frame's time is taken over.
const TIMED_FRAMES := 40
## The most differences a message lists.
const LISTED := 8
## The twin's classes of stages 1 to 7 (with 3b and 3c): the tally of
## what stages 1 to 7 met is read on the state after them (seen_in), and
## the tally of stages 8 to 12 runs those stages on from it (seen_later).
const SEEN_AFTER := 10
## The arrays stages 1 to 12 write that hold no state between substeps: a
## state laid by hand holds stale words in every one of them
## (stale_scratch), as a state mid-run holds the words of the substep
## before.
const SCRATCH: PackedStringArray = ["u", "v", "u_old", "v_old", "acc_u_lo", "acc_u_hi", "acc_u_w", "acc_v_lo", "acc_v_hi", "acc_v_w",
	"cell_amount_liquid", "cell_amount_all", "cell_mass_lo", "cell_mass_hi", "cell_energy_lo", "cell_energy_hi", "cell_visc_lo",
	"cell_visc_hi", "cell_visc_w", "cell_sub_amount", "fill_liquid", "fill_all", "mass", "rho", "inv_rho", "type", "dominant", "div",
	"p_next", "cell_start", "changed"]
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
## The counts of sweeps clause 8 runs the pressure solve at, and the
## states it runs them on.
const JACOBI_COUNTS: Array[int] = [0, 1, 2, 3, LiquidConstants.JACOBI_ITERATIONS - 1, LiquidConstants.JACOBI_ITERATIONS + 1]
const COUNT_STATES: PackedStringArray = ["fill_pouring", "tall_pool", "calm_at_rest", "gas_pocket"]
## The scenes at rest: every substep of their tick maps the state to
## itself.
const AT_REST: PackedStringArray = ["calm_at_rest", "layered_at_rest"]
## What the states must show the stages, each at least once (seen).
const MUST_SEE: PackedStringArray = [
	"a dead particle", "a gas particle", "a sediment particle", "a particle of its cell's majority",
	"a supported minority particle", "an unsupported minority particle", "a particle in an obstacle cell",
	"a FLUID cell above the target", "a FLUID cell under the target that is pulled on", "a FLUID cell at a free surface",
	"an AIR cell that holds particles", "an obstacle cell", "a face sum past one word", "a negative face sum",
	"a cell's energy past one word", "a run longer than MERGE_ABOVE", "a tie for a cell's dominant substance",
	"a face with no weight", "a face the wall zero keeps", "a face the wall zero clears",
	"a sinking minority in the bottom row", "a sinking minority over an obstacle", "a sinking minority over a cell that is not full",
	"a sinking minority over a full cell", "a rising minority in the top row", "a rising minority under an obstacle",
	"a rising condensed minority under an AIR cell", "a rising minority under a cell that is not full",
	"a rising minority under a full cell", "a FLUID cell in the top row", "a FLUID cell under an obstacle and under the target",
	# stage 8
	"a FLUID cell beside a FLUID cell of another density", "a FLUID cell beside an AIR cell", "a FLUID cell beside a wall or the grid's edge",
	"a FLUID cell with no neighbour in the solve", "a FLUID cell of gas alone", "a pressure left in a cell that is not FLUID",
	"a pressure the sweep finds as it is", "a pressure the stopping rule holds a quantum from its new value", "a pressure the sweep writes",
	"a negative pressure sum that does not divide evenly", "a weighted pressure sum past one word", "a solve that sets the changed flag",
	"a solve that leaves the changed flag clear", "a negative pressure",
	# stage 9
	"a kept face between FLUID cells of two densities", "a kept face with AIR before it", "a kept face with AIR beyond it",
	"a negative pressure step that does not divide evenly", "a pressure step's product past one word",
	# stage 10
	"a candidate face the first pass fills", "a candidate face the second pass fills", "a candidate face no pass reaches",
	"a candidate face with four valid neighbours", "a negative mean that does not divide evenly", "a candidate face at the lattice's edge",
	"an extrapolated face that is not 0",
	# stage 11
	"a kept face with no liquid on either side", "a kept face with no liquid and a Laplacian past the rate's denominator",
	"a kept face between liquids of two viscosities", "a face the viscosity raises", "a face the viscosity lowers",
	"a negative viscous product that does not divide evenly", "a Laplacian that reads an extrapolated face",
	"a Laplacian at the lattice's edge",
	# stage 12
	"a face stage 12 zeroes",
]


static func run_test(_tree: SceneTree) -> Dictionary:
	var skip := LiquidParity.device_or_skip()
	if not skip.is_empty():
		skip["name"] = TEST_NAME
		return skip
	return check(prepare())


static func twin_stages() -> Array[Array]:
	## The twin's stages of a substep in the driver's order
	## (LiquidTwinSolver._run_substep, after the spigot's), [the stage's
	## name on the GPU solver, the twin's call] each. Stage 12 is stage 4's
	## pass again and carries its name.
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
	## pressure as they were and its flag clear (scene_faults).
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
	## The twelve inputs of the tick a scene stands at, and whether the
	## list of twin_stages is the driver's: a copy of the twin's state is
	## taken through the tick's substeps by the list (the spigot's stage
	## first when the spigot is on, then every stage, then the flag's
	## flip), the copy before stage 1 of each substep kept as an input,
	## while the twin's own driver runs the same substep with its skip
	## off; "driver" is "equal" when the two states compared equal after
	## every substep, else the first difference. "moves" says whether the
	## particles or the pressure of the last input differ from the
	## first's, and "flags" counts the substeps that left their changed
	## flag set: a scene at rest has neither.
	var twin := t.solver as LiquidTwinSolver
	twin.skip_enabled = false
	var tick := t.tick_index - 1
	var work := LiquidParity.copy_of(twin.state)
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
		twin.run_substeps(k, 1)
		var difference := LiquidParity.compare(twin.state, work)
		if difference != "equal" and driver == "equal":
			driver = "substep %d: %s" % [k, difference]
	var settled_powder := 0
	for c in range(t.world.cell_count):
		if t.bridge.obstacle_mask[c] == 1 and t.world.mask[c] != CellWorld.MASK_WALL:
			settled_powder += 1
	var first := inputs[0]
	var last := inputs[SUBSTEPS - 1]
	return {"name": scene_name, "props": t.props, "run_seed": t.run_seed, "inputs": inputs, "driver": driver,
		"moves": first.particles != last.particles or first.p != last.p, "flags": flags, "settled_powder": settled_powder}


static func hand_inputs(state_name: String, s: LiquidState) -> Dictionary:
	## A state laid by hand as a scene of one input.
	var inputs: Array[LiquidState] = [s]
	return {"name": state_name, "props": L.props(), "run_seed": HAND_SEED, "inputs": inputs, "driver": "equal", "moves": true,
		"flags": 1, "settled_powder": 0}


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
	##     correction pulls on it);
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
	while s.live < LiquidGpuSolver.capacity_of(5, 5):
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
	for i in range(LiquidGpuSolver.capacity_of(3, 3)):
		L.add(s, POS_ONE + draw(7, i, POS_ONE), draw(8, i, POS_ONE), draw(9, i, 2 * POS_ONE + 1) - POS_ONE,
			draw(10, i, 2 * POS_ONE + 1) - POS_ONE, H.WATER, LiquidConstants.KIND_LIQUID, 7000, 4000)
	return s


static func edge_state() -> LiquidState:
	## The grid's far edges where a workgroup ends: a 16x17 grid with no
	## obstacle (the nodes are 17 by 18, one more than a 16 by 16 group in
	## each direction, and the 273 entries of cell_start are not whole
	## groups of 64), with a particle of water in every cell of the right
	## column and of the bottom row, at drawn places and velocities up to
	## a cell a tick, 600_000 quanta in every other cell and 100_000 in
	## the rest (FLUID and AIR cells in turn along both edges), and four
	## particles on the grid's last quantum of each axis.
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
	return s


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
	##   - (4, 6): five eighths of water under a full cell, pulled on;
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


static func seen_in(e: LiquidState, seen: Dictionary) -> void:
	## Adds to `seen` what the twin's stages met on a state, read after
	## its stages 1 to 7: per particle its kind, whether it is dead, in an
	## obstacle cell, of its cell's majority, a supported minority or an
	## unsupported one (the predicate of stage 3b) and, for a minority,
	## which way it pushes and what it pushes toward (the grid's edge, an
	## obstacle, an AIR cell for a condensed particle that rises, a cell
	## that is not full, a full cell); per cell its type's branch of the
	## density correction (above the target, pulled on, at a free
	## surface, in the top row, under an obstacle), an AIR cell that holds
	## particles, an obstacle, an
	## energy sum past a word, a run longer than MERGE_ABOVE, a tie for
	## the dominant substance; per face a sum past one word, a negative
	## sum, no weight, and whether the wall zero keeps it.
	for i in range(e.live):
		if e.particle(i, LiquidConstants.W_AMOUNT) == 0:
			_count(seen, "a dead particle")
			continue
		var kind := e.particle(i, LiquidConstants.W_KIND)
		if kind == LiquidConstants.KIND_GAS:
			_count(seen, "a gas particle")
		elif kind == LiquidConstants.KIND_SEDIMENT:
			_count(seen, "a sediment particle")
		if e.obstacle[e.cell_of_particle(i)] == 1:
			_count(seen, "a particle in an obstacle cell")
		if LiqBuoyancy.is_majority(e, i):
			_count(seen, "a particle of its cell's majority")
			continue
		_count(seen, "a supported minority particle" if LiqBuoyancy.supported(e, i) else "an unsupported minority particle")
		var c := e.cell_of_particle(i)
		var rho_self := e.substance_density[e.particle(i, LiquidConstants.W_SUBSTANCE)]
		var rho_amb := e.substance_density[e.dominant[c]]
		if rho_self > rho_amb:
			var below := c + e.width
			if below >= e.cell_count:
				_count(seen, "a sinking minority in the bottom row")
			elif e.obstacle[below] == 1:
				_count(seen, "a sinking minority over an obstacle")
			elif e.fill_all[below] < ONE:
				_count(seen, "a sinking minority over a cell that is not full")
			else:
				_count(seen, "a sinking minority over a full cell")
		elif rho_self < rho_amb:
			var above := c - e.width
			if above < 0:
				_count(seen, "a rising minority in the top row")
			elif e.obstacle[above] == 1:
				_count(seen, "a rising minority under an obstacle")
			elif kind != LiquidConstants.KIND_GAS and e.fill_all[above] < LiquidConstants.FLUID_FILL_Q:
				_count(seen, "a rising condensed minority under an AIR cell")
			elif e.fill_all[above] < ONE:
				_count(seen, "a rising minority under a cell that is not full")
			else:
				_count(seen, "a rising minority under a full cell")
	for c in range(e.cell_count):
		if e.obstacle[c] == 1:
			_count(seen, "an obstacle cell")
		if e.type[c] == LiquidConstants.TYPE_FLUID:
			if c < e.width:
				_count(seen, "a FLUID cell in the top row")
			elif e.obstacle[c - e.width] == 1 and e.fill_all[c] < ONE:
				_count(seen, "a FLUID cell under an obstacle and under the target")
			if e.fill_all[c] > ONE:
				_count(seen, "a FLUID cell above the target")
			elif e.fill_all[c] < ONE and LiqDivergence.at_free_surface(e, c):
				_count(seen, "a FLUID cell at a free surface")
			elif e.fill_all[c] < ONE:
				_count(seen, "a FLUID cell under the target that is pulled on")
		elif e.type[c] == LiquidConstants.TYPE_AIR and e.cell_amount_all[c] > 0:
			_count(seen, "an AIR cell that holds particles")
		if e.cell_energy_hi[c] != 0:
			_count(seen, "a cell's energy past one word")
		if e.cell_start[c + 1] - e.cell_start[c] > LiquidConstants.MERGE_ABOVE:
			_count(seen, "a run longer than MERGE_ABOVE")
		var best := 0
		var ties := 0
		for sub in range(e.sub_cap):
			var a := e.cell_sub_amount[c * e.sub_cap + sub]
			if a > best:
				best = a
				ties = 1
			elif a == best and a > 0:
				ties += 1
		if ties > 1:
			_count(seen, "a tie for a cell's dominant substance")
	for pair: Array in [[e.acc_u_hi, e.acc_u_w], [e.acc_v_hi, e.acc_v_w]]:
		var hi: PackedInt32Array = pair[0]
		var weight: PackedInt32Array = pair[1]
		for f in range(hi.size()):
			if hi[f] != 0 and hi[f] != -1:
				_count(seen, "a face sum past one word")
			if hi[f] < 0:
				_count(seen, "a negative face sum")
			if weight[f] == 0:
				_count(seen, "a face with no weight")
	for y in range(e.height):
		for x in range(e.width + 1):
			_count(seen, "a face the wall zero keeps" if LiqWallZero.u_kept(e, x, y) else "a face the wall zero clears")


static func _count(seen: Dictionary, what: String) -> void:
	seen[what] = int(seen.get(what, 0)) + 1


static func _faces(e: LiquidState) -> Array[Array]:
	## Every face of both lattices as [whether it is a u face, x, y, its
	## index, the lattice's columns, the lattice's rows]: the u faces,
	## width + 1 by height, then the v faces, width by height + 1.
	var rows: Array[Array] = []
	for y in range(e.height):
		for x in range(e.width + 1):
			rows.append([true, x, y, e.u_index(x, y), e.width + 1, e.height])
	for y in range(e.height + 1):
		for x in range(e.width):
			rows.append([false, x, y, e.v_index(x, y), e.width, e.height + 1])
	return rows


static func _face_kept(e: LiquidState, is_u: bool, x: int, y: int) -> bool:
	## Whether stage 4 keeps the face (x, y) of a lattice.
	return LiqWallZero.u_kept(e, x, y) if is_u else LiqWallZero.v_kept(e, x, y)


static func _face_candidate(e: LiquidState, is_u: bool, x: int, y: int) -> bool:
	## Whether the face (x, y) of a lattice is a candidate of stage 10.
	var first := LiqWallZero.side_type(e, x - 1, y) if is_u else LiqWallZero.side_type(e, x, y - 1)
	return LiqExtrapolate.candidate(first, LiqWallZero.side_type(e, x, y))


static func _steps_to_kept(e: LiquidState, is_u: bool, x: int, y: int, cols: int, rows: int) -> int:
	## How far a candidate face lies from a face stage 4 keeps, counted in
	## the passes of stage 10: 1 when a neighbour in its lattice is kept
	## (the first pass fills it), 2 when a neighbour is a candidate with a
	## kept neighbour (the second pass does), else 3 (no pass reaches it).
	var steps := 3
	for k in range(4):
		var nx := x + LiqExtrapolate.DX[k]
		var ny := y + LiqExtrapolate.DY[k]
		if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
			continue
		if _face_kept(e, is_u, nx, ny):
			return 1
		if not _face_candidate(e, is_u, nx, ny):
			continue
		for j in range(4):
			var mx := nx + LiqExtrapolate.DX[j]
			var my := ny + LiqExtrapolate.DY[j]
			if mx >= 0 and my >= 0 and mx < cols and my < rows and _face_kept(e, is_u, mx, my):
				steps = 2
	return steps


static func seen_later(e: LiquidState, seen: Dictionary) -> void:
	## Adds to `seen` what the twin's stages 8 to 12 meet on a state, given
	## as it stands after stages 1 to 7, and runs those five stages on it.
	## Stage 8, read on its first sweep (LiqJacobi.terms on the pressure
	## the state brought): per cell that is not FLUID a pressure left in
	## it; per FLUID cell each neighbour's kind (a wall or the grid's edge,
	## an AIR cell, a FLUID cell of another inv_rho), no neighbour at all,
	## a cell of gas alone, a weighted pressure sum past a word, a
	## negative numerator that its weight sum does not divide, and the
	## write's three branches (the new pressure is the current one, within
	## P_SETTLE_Q of it, or further); after the solve, whether it set the
	## changed flag, and a negative pressure. Stage 9, per kept face: its
	## two sides (two FLUID cells of two inv_rho, AIR before it, AIR beyond
	## it), a product past a word, a negative product that 2^INV_RHO_SHIFT
	## does not divide. Stage 10, per candidate face: the pass that fills
	## it or none (_steps_to_kept), four valid neighbours, a negative sum
	## its count does not divide, a place on the lattice's edge, a value
	## that is not 0 after the stage. Stage 11, per kept face: no liquid on
	## either side, and there a Laplacian at or past the rate's
	## denominator (where the face's viscosity must be the 0 of the rule
	## and not a quotient by a weight of 0: any other value would move
	## the face), liquids of two viscosities, a face raised and a face
	## lowered, a negative product the rate's denominator does not divide,
	## a Laplacian that reads an extrapolated face or past the lattice.
	## Stage 12: a face that is not kept and holds a value before it.
	var w := e.width
	var fluid := LiquidConstants.TYPE_FLUID
	for y in range(e.height):
		for x in range(w):
			var c := y * w + x
			if e.type[c] != fluid:
				if e.p[c] != 0:
					_count(seen, "a pressure left in a cell that is not FLUID")
				continue
			if e.fill_liquid[c] == 0:
				_count(seen, "a FLUID cell of gas alone")
			var t := LiqJacobi.terms(e, e.p, x, y)
			for k in range(4):
				var nx := x + LiqJacobi.DX[k]
				var ny := y + LiqJacobi.DY[k]
				var side := LiqWallZero.side_type(e, nx, ny)
				if side == LiquidConstants.TYPE_WALL:
					_count(seen, "a FLUID cell beside a wall or the grid's edge")
				elif side == LiquidConstants.TYPE_AIR:
					_count(seen, "a FLUID cell beside an AIR cell")
				elif e.inv_rho[ny * w + nx] != e.inv_rho[c]:
					_count(seen, "a FLUID cell beside a FLUID cell of another density")
			if t[1] == 0:
				_count(seen, "a FLUID cell with no neighbour in the solve")
				continue
			if absi(t[2]) > LiquidMath.MASK32:
				_count(seen, "a weighted pressure sum past one word")
			var numerator := t[2] - e.div[c] * LiqJacobi.SCALE
			if numerator < 0 and (-numerator) % t[1] != 0:
				_count(seen, "a negative pressure sum that does not divide evenly")
			var delta := LiquidMath.div_oriented_i64(numerator, t[1]) - e.p[c]
			if delta == 0:
				_count(seen, "a pressure the sweep finds as it is")
			elif absi(delta) <= LiquidConstants.P_SETTLE_Q:
				_count(seen, "a pressure the stopping rule holds a quantum from its new value")
			else:
				_count(seen, "a pressure the sweep writes")
	LiqJacobi.run(e, LiquidConstants.JACOBI_ITERATIONS)
	_count(seen, "a solve that sets the changed flag" if e.changed[e.flag] == 1 else "a solve that leaves the changed flag clear")
	for c in range(e.cell_count):
		if e.p[c] < 0:
			_count(seen, "a negative pressure")
	var faces := _faces(e)
	for face in faces:
		var is_u: bool = face[0]
		var x: int = face[1]
		var y: int = face[2]
		if not _face_kept(e, is_u, x, y):
			continue
		var here := y * w + x
		var there := here - (1 if is_u else w)
		var here_fluid := e.type[here] == fluid
		var there_fluid := e.type[there] == fluid
		var weight := e.inv_rho[here]
		if here_fluid and there_fluid:
			weight = (e.inv_rho[there] + e.inv_rho[here]) / 2
			if e.inv_rho[there] != e.inv_rho[here]:
				_count(seen, "a kept face between FLUID cells of two densities")
		elif there_fluid:
			weight = e.inv_rho[there]
			_count(seen, "a kept face with AIR beyond it")
		else:
			_count(seen, "a kept face with AIR before it")
		var step := ((e.p[here] if here_fluid else 0) - (e.p[there] if there_fluid else 0)) * weight
		if absi(step) > LiquidMath.MASK32:
			_count(seen, "a pressure step's product past one word")
		if step < 0 and (-step) % LiqGradient.SCALE != 0:
			_count(seen, "a negative pressure step that does not divide evenly")
	LiqGradient.run(e)
	var before := [e.u.duplicate(), e.v.duplicate()]
	LiqExtrapolate.run(e)
	for face in faces:
		var is_u: bool = face[0]
		var x: int = face[1]
		var y: int = face[2]
		var f: int = face[3]
		var cols: int = face[4]
		var rows: int = face[5]
		if not _face_candidate(e, is_u, x, y):
			continue
		var held: PackedInt32Array = before[0 if is_u else 1]
		var steps := _steps_to_kept(e, is_u, x, y, cols, rows)
		_count(seen, ["a candidate face the first pass fills", "a candidate face the second pass fills", "a candidate face no pass reaches"][steps - 1])
		if x == 0 or y == 0 or x == cols - 1 or y == rows - 1:
			_count(seen, "a candidate face at the lattice's edge")
		if (e.u if is_u else e.v)[f] != 0:
			_count(seen, "an extrapolated face that is not 0")
		if steps != 1:
			continue
		var total := 0
		var n := 0
		for k in range(4):
			var nx := x + LiqExtrapolate.DX[k]
			var ny := y + LiqExtrapolate.DY[k]
			if nx >= 0 and ny >= 0 and nx < cols and ny < rows and _face_kept(e, is_u, nx, ny):
				total += held[ny * cols + nx]
				n += 1
		if n == 4:
			_count(seen, "a candidate face with four valid neighbours")
		if total < 0 and (-total) % n != 0:
			_count(seen, "a negative mean that does not divide evenly")
	var copies := [e.u.duplicate(), e.v.duplicate()]
	LiqViscosity.run(e)
	for face in faces:
		var is_u: bool = face[0]
		var x: int = face[1]
		var y: int = face[2]
		var f: int = face[3]
		var cols: int = face[4]
		var rows: int = face[5]
		if not _face_kept(e, is_u, x, y):
			continue
		var b := y * w + x
		var a := b - (1 if is_u else w)
		var copy: PackedInt32Array = copies[0 if is_u else 1]
		var no_liquid := e.cell_visc_w[a] + e.cell_visc_w[b] == 0
		if no_liquid:
			_count(seen, "a kept face with no liquid on either side")
		elif (e.cell_visc_w[a] > 0 and e.cell_visc_w[b] > 0
				and LiquidMath.to_i64(e.cell_visc_hi[a], e.cell_visc_lo[a]) * e.cell_visc_w[b]
				!= LiquidMath.to_i64(e.cell_visc_hi[b], e.cell_visc_lo[b]) * e.cell_visc_w[a]):
			_count(seen, "a kept face between liquids of two viscosities")
		var gain := (e.u if is_u else e.v)[f] - copy[f]
		if gain > 0:
			_count(seen, "a face the viscosity raises")
		elif gain < 0:
			_count(seen, "a face the viscosity lowers")
		var laplacian := -4 * copy[f]
		for k in range(4):
			var nx := x + LiqViscosity.DX[k]
			var ny := y + LiqViscosity.DY[k]
			if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
				_count(seen, "a Laplacian at the lattice's edge")
				continue
			laplacian += copy[ny * cols + nx]
			if copy[ny * cols + nx] != 0 and _face_candidate(e, is_u, nx, ny):
				_count(seen, "a Laplacian that reads an extrapolated face")
		if no_liquid and absi(laplacian) >= LiqViscosity.RATE_DEN:
			_count(seen, "a kept face with no liquid and a Laplacian past the rate's denominator")
		var product := LiqViscosity.face_viscosity(e, a, b) * laplacian
		if product < 0 and (-product) % LiqViscosity.RATE_DEN != 0:
			_count(seen, "a negative viscous product that does not divide evenly")
	for face in faces:
		var is_u: bool = face[0]
		var f: int = face[3]
		if not _face_kept(e, is_u, face[1], face[2]) and (e.u if is_u else e.v)[f] != 0:
			_count(seen, "a face stage 12 zeroes")
	LiqWallZero.run(e)


static func prepare() -> Dictionary:
	## The states and what the twin makes of them, built once (a mutation
	## run checks many solvers against one preparation): the eight scenes'
	## inputs, the five hand states, the sandbox state with the twin's
	## state after its stages (the one state too large to run the twin on
	## at every check), the tally of what the stages met on the first
	## input of each state (the input clause 1 judges every stage on), and
	## for every state the words in which a second substep of the stages
	## built changes what the first left (second_tells, the names of the
	## scalars and arrays that differ: where there are some, clause 3 tells
	## a second substep that did not run, by those words).
	var count := LiquidDispatchPlan.SUBSTEP_STAGES.size()
	var scenes: Array[Dictionary] = []
	for row in scene_rows():
		var scene_name: String = row[0]
		var t: CellTick = row[1]
		scenes.append(tick_inputs(scene_name, t))
	for row: Array in [["crowded", crowded_state()], ["one_cell", one_cell_state()], ["edge_16", edge_state()], ["empty", L.state(5, 5)],
			["gas_pocket", gas_pocket_state()]]:
		var state_name: String = row[0]
		var state: LiquidState = row[1]
		stale_scratch(state)
		scenes.append(hand_inputs(state_name, state))
	var seen := {}
	var facts := {}
	for scene in scenes:
		var inputs: Array[LiquidState] = scene["inputs"]
		var first := inputs[0]
		var e := LiquidParity.copy_of(first)
		run_twin_stages(e, SEEN_AFTER)
		seen_in(e, seen)
		seen_later(e, seen)
		var once := LiquidParity.copy_of(first)
		run_twin_stages(once, count)
		var twice := LiquidParity.copy_of(once)
		run_twin_stages(twice, count)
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
		facts[scene["name"]] = {"live": first.live, "gas": gas, "sediment": sediment, "liquids": liquids.size(), "on": on,
			"moves": scene["moves"], "flags": scene["flags"], "settled_powder": scene["settled_powder"],
			"second_tells": differing(once, twice)}
	var sandbox := sandbox_state()
	stale_scratch(sandbox)
	var expected := LiquidParity.copy_of(sandbox)
	run_twin_stages(expected, count)
	return {"scenes": scenes, "seen": seen, "facts": facts, "sandbox": sandbox, "sandbox_expected": expected}


static func differing(a: LiquidState, b: LiquidState) -> PackedStringArray:
	## The names of the scalars and the arrays in which two states of one
	## shape differ, in the order LiquidParity.compare looks: the scalars
	## (SCALARS, then the spigot's keys as spigot.<key>), then the arrays
	## of the one list. Empty when compare reads "equal".
	var names := PackedStringArray()
	for key in LiquidGpuSolver.SCALARS:
		if a.get(key) != b.get(key):
			names.append(key)
	for key in LiquidGpuSolver.SPIGOT_KEYS:
		if LiquidGpuSolver.spigot_word(a, key) != LiquidGpuSolver.spigot_word(b, key):
			names.append("spigot." + key)
	for row in LiquidGpuSolver.buffer_rows(a.width, a.height, a.sub_cap, LiquidGpuSolver.capacity_of(a.width, a.height)):
		var array_name: String = row[0]
		var held_a: PackedInt32Array = a.get(array_name)
		var held_b: PackedInt32Array = b.get(array_name)
		if held_a != held_b:
			names.append(array_name)
	return names


static func tells_by(facts: Dictionary) -> Dictionary:
	## The states grouped by the words in which a second substep changes
	## the twin's state (facts' second_tells): "the words, joined" -> the
	## states' names, "nothing" for a state in which it changes no word.
	var groups := {}
	for scene_name: String in facts:
		var words: PackedStringArray = facts[scene_name]["second_tells"]
		var key := "nothing" if words.is_empty() else ", ".join(words)
		if not groups.has(key):
			groups[key] = PackedStringArray()
		var held: PackedStringArray = groups[key]
		held.append(scene_name)
		groups[key] = held
	return groups


static func compare_edges(failures: PackedStringArray) -> Dictionary:
	## Clause 9: every case of LiquidEdgeStates, the twin's class of its
	## step on a copy against the device's on the upload (run_jacobi at
	## the step's count of sweeps, or run_stage), compared in every array.
	## One solver a shape. Returns the cases compared, those that do not
	## stand at their edge or that the twin's class leaves unchanged (the
	## vacuity guard) and whether every solver was released.
	var solvers := {}
	var compared := 0
	var gaps := PackedStringArray()
	var released := true
	for row in LiquidEdgeStates.cases():
		var case_name: String = row["name"]
		var s: LiquidState = row["state"]
		var step: String = row["step"]
		var holds: bool = row["holds"]
		var shape := Vector2i(s.width, s.height)
		if not solvers.has(shape):
			var made := LiquidGpuSolver.new()
			made.setup(s.width, s.height, L.props(), HAND_SEED)
			solvers[shape] = made
		var gpu: LiquidGpuSolver = solvers[shape]
		if not gpu.available():
			failures.append("edge %s: the solver has no device after setup" % case_name)
			continue
		var twin := LiquidParity.copy_of(s)
		gpu.upload_state(twin)
		LiquidEdgeStates.run_twin(twin, step)
		if step.begins_with(LiquidEdgeStates.SWEEPS_PREFIX):
			gpu.run_jacobi(int(step.trim_prefix(LiquidEdgeStates.SWEEPS_PREFIX)))
		else:
			gpu.run_stage(step.trim_prefix(LiquidEdgeStates.STAGE_PREFIX))
		var difference := LiquidParity.compare(twin, gpu.download_state())
		compared += 1
		if difference != "equal":
			failures.append("edge %s, %s: %s" % [case_name, step, difference])
		if not holds:
			gaps.append("%s does not stand at its edge (%s)" % [case_name, row["edge"]])
		if LiquidParity.compare(s, twin) == "equal":
			gaps.append("%s: the twin's class changes nothing" % case_name)
	for shape: Vector2i in solvers:
		var gpu: LiquidGpuSolver = solvers[shape]
		gpu.cleanup()
		released = released and not gpu.available()
	return {"compared": compared, "gaps": gaps, "released": released}


static func scene_faults(facts: Dictionary) -> PackedStringArray:
	## What a scene fails to show of what it was chosen for: the golden
	## scene and the fill with the spigot on, the bubble scene a gas
	## particle, the wash sediment and settled powder in the obstacle mask,
	## the laid pool two liquids, the tall pool two liquids on a grid
	## wider and taller than one workgroup, the gas pocket state gas,
	## sediment and two liquids; every scene particles (and the empty state
	## none); every scene but the two at rest a tick in which the
	## particles or the pressure change; and the two at rest (AT_REST) a
	## tick that changes neither and leaves the changed flag clear after
	## every one of its substeps, the layered one with two liquids.
	var faults := PackedStringArray()
	var wanted := {"golden_tick_5": ["on"], "fill_pouring": ["on"], "bubble_rising": ["gas"], "wash_sediment": ["sediment", "settled_powder"],
		"laid_on_mercury": ["two liquids"], "tall_pool": ["two liquids"], "calm_at_rest": [], "layered_at_rest": ["two liquids"],
		"crowded": ["gas", "sediment", "two liquids"], "one_cell": [], "edge_16": [], "empty": ["no particle"],
		"gas_pocket": ["gas", "sediment", "two liquids"]}
	for scene_name: String in wanted:
		if not facts.has(scene_name):
			faults.append("%s: no such scene" % scene_name)
			continue
		var fact: Dictionary = facts[scene_name]
		var live: int = fact["live"]
		var moves: bool = fact["moves"]
		var wants: Array = wanted[scene_name]
		if live == 0 and not wants.has("no particle"):
			faults.append("%s: no particle" % scene_name)
		if AT_REST.has(scene_name):
			if moves or int(fact["flags"]) != 0:
				faults.append("%s: not at rest (its tick changes its particles or its pressure: %s; substeps that set the flag: %d)" % [
					scene_name, str(moves), int(fact["flags"])])
		elif not moves:
			faults.append("%s: nothing changes in its tick" % scene_name)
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
				faults.append("%s: no %s" % [scene_name, want])
	return faults


static func compare_stages(gpu: LiquidGpuSolver, input: LiquidState, label: String, failures: PackedStringArray) -> int:
	## Clause 1 on one input: the twin's stage on a copy, the GPU's on the
	## upload, compared after every stage the solver has; a difference is
	## appended as "label, stage name: the first difference" and the
	## twin's state uploaded again. Returns the stages compared.
	var count := LiquidDispatchPlan.SUBSTEP_STAGES.size()
	var stages := twin_stages()
	var twin := LiquidParity.copy_of(input)
	gpu.upload_state(twin)
	var compared := 0
	for k in range(mini(count, stages.size())):
		var stage_name: String = stages[k][0]
		var stage: Callable = stages[k][1]
		stage.call(twin)
		gpu.run_stage(stage_name)
		var difference := LiquidParity.compare(twin, gpu.download_state())
		compared += 1
		if difference != "equal":
			failures.append("%s, stage %s: %s" % [label, stage_name, difference])
			gpu.upload_state(twin)
	return compared


static func compare_substeps(gpu: LiquidGpuSolver, input: LiquidState, first: int, count: int, label: String, failures: PackedStringArray) -> void:
	## Clauses 2 and 3 on one input: run_substeps(first, count) on the
	## upload against the twin's stages (those the solver has) run `count`
	## times on a copy.
	var twin := LiquidParity.copy_of(input)
	gpu.upload_state(twin)
	for _n in range(count):
		run_twin_stages(twin, LiquidDispatchPlan.SUBSTEP_STAGES.size())
	gpu.run_substeps(first, count)
	var difference := LiquidParity.compare(twin, gpu.download_state())
	if difference != "equal":
		failures.append("%s, %s: %s" % [label, "substep %d" % first if count == 1 else "substeps %d to %d in one call" % [first, first + count - 1], difference])


static func compare_two_calls(gpu: LiquidGpuSolver, input: LiquidState, label: String, failures: PackedStringArray) -> void:
	## Clause 3's other half on one input: two calls of run_substeps with
	## nothing between them, the second of which must wait for the first
	## (the device takes nothing between a submit and its wait), against
	## the twin's stages run twice.
	var twin := LiquidParity.copy_of(input)
	gpu.upload_state(twin)
	for _n in range(2):
		run_twin_stages(twin, LiquidDispatchPlan.SUBSTEP_STAGES.size())
	gpu.run_substeps(0, 1)
	gpu.run_substeps(1, 1)
	var difference := LiquidParity.compare(twin, gpu.download_state())
	if difference != "equal":
		failures.append("%s, substeps 0 and 1 in two calls: %s" % [label, difference])


static func compare_lists(gpu: LiquidGpuSolver, input: LiquidState, label: String, failures: PackedStringArray) -> Dictionary:
	## Clause 4 on one input. The scatter alone (liq_cell_scatter): the
	## twin's starts, and in every run the twin's particles in some order
	## (the run sorted is the twin's run). The sort alone (liq_cell_sort):
	## the twin's lists with every run reversed are uploaded and come back
	## as the twin's; and on the input as it stands, whose starts are
	## stale words and no prefix sum, the sort ends and changes nothing
	## but the entries of the lists (it stays inside the buffer; the
	## engine's log, read by the check, holds no wait that ran out).
	## Returns the longest run, the runs longer than one and how many of
	## them the scatter left out of order.
	var twin := LiquidParity.copy_of(input)
	LiqCellLists.run(twin)
	gpu.upload_state(input)
	gpu.run_stage("liq_cell_scatter")
	var scattered := gpu.download_state()
	var longest := 0
	var runs := 0
	var unordered := 0
	if scattered == null or scattered.cell_start != twin.cell_start or scattered.cell_particles.size() != twin.cell_particles.size():
		failures.append("%s, the scatter: the starts or the lists' length are not the twin's" % label)
	else:
		for c in range(twin.cell_count):
			var from := twin.cell_start[c]
			var to := twin.cell_start[c + 1]
			longest = maxi(longest, to - from)
			if to - from < 2:
				continue
			runs += 1
			var run := scattered.cell_particles.slice(from, to)
			var wanted := twin.cell_particles.slice(from, to)
			if run != wanted:
				unordered += 1
				run.sort()
				if run != wanted:
					failures.append("%s, the scatter: the run of cell %d does not hold the twin's particles" % [label, c])
	var reversed := LiquidParity.copy_of(twin)
	for c in range(twin.cell_count):
		var from := twin.cell_start[c]
		var to := twin.cell_start[c + 1]
		for k in range(from, to):
			reversed.cell_particles[k] = twin.cell_particles[to - 1 - (k - from)]
	gpu.upload_state(reversed)
	gpu.run_stage("liq_cell_sort")
	var difference := LiquidParity.compare(twin, gpu.download_state())
	if difference != "equal":
		failures.append("%s, the sort of reversed runs: %s" % [label, difference])
	if LiquidParity.compare(twin, reversed) == "equal":
		failures.append("%s, the sort of reversed runs: no run has two particles, the lists reversed are the lists" % label)
	gpu.upload_state(input)
	gpu.run_stage("liq_cell_sort")
	var kept := gpu.download_state()
	var wanted_kept := LiquidParity.copy_of(input)
	if kept != null and kept.cell_particles.size() == input.cell_particles.size():
		wanted_kept.cell_particles = kept.cell_particles
	var strayed := LiquidParity.compare(wanted_kept, kept)
	if strayed != "equal":
		failures.append("%s, the sort on starts that are no prefix sum: %s" % [label, strayed])
	return {"longest": longest, "runs": runs, "unordered": unordered}


static func compare_fixed_point(gpu: LiquidGpuSolver, input: LiquidState, label: String, failures: PackedStringArray) -> void:
	## Clause 7 on one input, a state whose pressure is at its fixed point:
	## the GPU's substep on the upload hands back the pressure it was
	## given, the particles as they were and the changed flag clear. The
	## verdict is the GPU's own, read against the input and not against
	## the twin (clauses 1 and 2 hold the two equal on the same input).
	gpu.upload_state(input)
	gpu.run_substeps(0, 1)
	var after := gpu.download_state()
	if after == null:
		failures.append("%s, the fixed point: no state came back" % label)
		return
	if after.p != input.p:
		var at := 0
		while at < input.p.size() and after.p[at] == input.p[at]:
			at += 1
		failures.append("%s, the fixed point: the solve did not reproduce the pressure: p[%d]: given %d, gpu %d" % [label, at, input.p[at], after.p[at]])
	if after.changed[after.flag] != 0:
		failures.append("%s, the fixed point: the changed flag is set: changed[%d]: gpu %d" % [label, after.flag, after.changed[after.flag]])
	if after.particles != input.particles:
		failures.append("%s, the fixed point: the particles are not as they were" % label)


static func compare_jacobi_counts(gpu: LiquidGpuSolver, input: LiquidState, label: String, failures: PackedStringArray) -> int:
	## Clause 8 on one input: on the solve's own input, the state after
	## the twin's stages 1 to 7, the pressure solve at each count of
	## JACOBI_COUNTS run twice in a row, the twin's (LiqJacobi.run(s, n))
	## on a copy and the GPU's (run_jacobi(n)) on the upload, compared in
	## every array, p and p_next among them. Returns the comparisons made.
	var base := LiquidParity.copy_of(input)
	run_twin_stages(base, SEEN_AFTER)
	var compared := 0
	for n in JACOBI_COUNTS:
		var twin := LiquidParity.copy_of(base)
		gpu.upload_state(twin)
		for _run in range(2):
			LiqJacobi.run(twin, n)
			gpu.run_jacobi(n)
		var difference := LiquidParity.compare(twin, gpu.download_state())
		compared += 1
		if difference != "equal":
			failures.append("%s, the solve at %d sweeps, twice: %s" % [label, n, difference])
	return compared


static func check(prepared: Dictionary) -> Dictionary:
	## The nine clauses against what prepare built. The result carries,
	## beside the name, the verdict and the message the runner prints
	## (which lists the first differences), every difference found, under
	## "differences", for a tool that looks for one of them.
	var failures := PackedStringArray()
	var scenes: Array[Dictionary] = prepared["scenes"]
	var seen: Dictionary = prepared["seen"]
	var facts: Dictionary = prepared["facts"]
	var count := LiquidDispatchPlan.SUBSTEP_STAGES.size()
	var listed := stage_names(count) == LiquidDispatchPlan.SUBSTEP_STAGES and count > 0 and count <= twin_stages().size()
	var unseen := PackedStringArray()
	for what in MUST_SEE:
		if int(seen.get(what, 0)) == 0:
			unseen.append(what)
	var scene_gaps := scene_faults(facts)
	var drivers := PackedStringArray()
	for scene in scenes:
		var driver: String = scene["driver"]
		if driver != "equal":
			drivers.append("%s: %s" % [scene["name"], driver])
	var second_tells := 0
	for scene_name: String in facts:
		var words: PackedStringArray = facts[scene_name]["second_tells"]
		if not words.is_empty():
			second_tells += 1

	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var stage_checks := 0
	var substep_checks := 0
	var count_checks := 0
	var rest_checks := 0
	var released := true
	var lists := {}
	for scene in scenes:
		var scene_name: String = scene["name"]
		var inputs: Array[LiquidState] = scene["inputs"]
		var props: CellProps = scene["props"]
		var run_seed: int = scene["run_seed"]
		var first := inputs[0]
		var gpu := LiquidGpuSolver.new()
		gpu.setup(first.width, first.height, props, run_seed)
		if not gpu.available():
			failures.append("%s: the solver has no device after setup" % scene_name)
			continue
		stage_checks += compare_stages(gpu, first, scene_name, failures)
		for k in range(inputs.size()):
			compare_substeps(gpu, inputs[k], k, 1, scene_name, failures)
			substep_checks += 1
		compare_substeps(gpu, first, 0, 2, scene_name, failures)
		compare_two_calls(gpu, first, scene_name, failures)
		if scene_name == "crowded" or scene_name == "one_cell":
			lists[scene_name] = compare_lists(gpu, first, scene_name, failures)
		if AT_REST.has(scene_name):
			compare_fixed_point(gpu, first, scene_name, failures)
			rest_checks += 1
		if COUNT_STATES.has(scene_name):
			count_checks += compare_jacobi_counts(gpu, first, scene_name, failures)
		gpu.cleanup()
		released = released and not gpu.available()

	# 9: each of stages 8 to 11 alone on the states at the edges.
	var edges := compare_edges(failures)
	var edge_checks: int = edges["compared"]
	var edge_gaps: PackedStringArray = edges["gaps"]
	var edges_released: bool = edges["released"]
	released = released and edges_released

	# 5: the sandbox's size, and the frame's time there.
	var sandbox: LiquidState = prepared["sandbox"]
	var sandbox_expected: LiquidState = prepared["sandbox_expected"]
	var big := LiquidGpuSolver.new()
	big.setup(sandbox.width, sandbox.height, L.props(), HAND_SEED)
	var timing := "not timed"
	if not big.available():
		failures.append("sandbox_laid: the solver has no device after setup")
	else:
		big.upload_state(sandbox)
		big.run_substeps(0, 1)
		var difference := LiquidParity.compare(sandbox_expected, big.download_state())
		if difference != "equal":
			failures.append("sandbox_laid, substep 0: %s" % difference)
		timing = _frame_time(big, sandbox.live)
		big.cleanup()
		released = released and not big.available()
	var logged := counter.logged()
	OS.remove_logger(counter)

	var crowded: Dictionary = lists.get("crowded", {})
	var one_cell: Dictionary = lists.get("one_cell", {})
	var crowded_live: int = facts.get("crowded", {}).get("live", 0)
	var long_runs := (int(crowded.get("longest", 0)) > 2 * LiquidConstants.MERGE_ABOVE and crowded_live == LiquidGpuSolver.capacity_of(5, 5)
		and int(one_cell.get("longest", 0)) == LiquidGpuSolver.capacity_of(3, 3))
	var ok := (failures.is_empty() and listed and unseen.is_empty() and scene_gaps.is_empty() and drivers.is_empty() and logged.is_empty()
		and released and long_runs and stage_checks == count * scenes.size() and substep_checks > 0 and sandbox.live > 0
		and second_tells > 0 and rest_checks == AT_REST.size() and count_checks == JACOBI_COUNTS.size() * COUNT_STATES.size()
		and edge_checks == LiquidEdgeStates.cases().size() and edge_checks > 0 and edge_gaps.is_empty())
	var shown := failures.slice(0, LISTED)
	var msg := ("expected the solver's stages %s to be the twin's first %d in the driver's order, every scene to show what it was chosen for, "
		+ "the twin's stage list to give the driver's states, every branch the stages have to be met, no difference after any of the %d stages "
		+ "of the %d states, after any of their %d substeps, after two substeps in one call (a second substep changing the twin's state in "
		+ "some of them) or after a substep of the sandbox's %d particles, the scatter to give the twin's runs in some order and the sort the "
		+ "twin's lists on runs of more than %d particles and of the capacity's %d, the %d scenes at rest to get their pressure back from the "
		+ "GPU's substep with the flag clear, the solve at the sweep counts %s twice in a row to equal the twin's on %s, each of stages 8 to "
		+ "11 alone to equal its twin class on the %d states at the edges, each standing at its edge, nothing logged and "
		+ "every solver released; got the twin's first stages %s (the solver's list is these: %s), scene gaps %s, "
		+ "driver %s, not met %s, %d difference(s)%s%s, %d stage and %d substep comparisons, a second substep telling in %d of %d states "
		+ "(by the words: %s), %d fixed points, %d solves at other counts, %d edge cases (off their edge or unchanged by the twin %s), "
		+ "the cell lists %s, logged %s, released %s; "
		+ "the frame of two substeps of these stages at 96x72: %s") % [
			str(LiquidDispatchPlan.SUBSTEP_STAGES), count, count, scenes.size(), substep_checks, sandbox.live, 2 * LiquidConstants.MERGE_ABOVE,
			LiquidGpuSolver.capacity_of(3, 3), AT_REST.size(), str(JACOBI_COUNTS), str(COUNT_STATES), LiquidEdgeStates.cases().size(),
			str(stage_names(count)), str(listed), str(scene_gaps), str(drivers), str(unseen),
			failures.size(), "" if failures.is_empty() else ", the first: ", "; ".join(shown), stage_checks, substep_checks, second_tells,
			facts.size(), str(tells_by(facts)), rest_checks, count_checks, edge_checks, str(edge_gaps), str(lists),
			str(logged.slice(0, LISTED)), str(released), timing]
	return {"name": TEST_NAME, "pass": ok, "msg": msg, "differences": failures}


static func _frame_time(gpu: LiquidGpuSolver, live: int) -> String:
	## The time of the sandbox's frame, two substeps in one call, over
	## TIMED_FRAMES frames after one that is not timed: the call itself
	## (the dispatches recorded and submitted, the main thread's share)
	## and the wait for the device after it, mean and maximum in
	## microseconds. A figure for the report and for plan Task 22's gate,
	## not a judgement.
	gpu.run_substeps(0, 2)
	gpu.settle()
	var call_sum := 0
	var call_max := 0
	var wait_sum := 0
	var wait_max := 0
	for _n in range(TIMED_FRAMES):
		var began := Time.get_ticks_usec()
		gpu.run_substeps(0, 2)
		var submitted := Time.get_ticks_usec()
		gpu.settle()
		var done := Time.get_ticks_usec()
		call_sum += submitted - began
		call_max = maxi(call_max, submitted - began)
		wait_sum += done - submitted
		wait_max = maxi(wait_max, done - submitted)
	return "%d particles, %d frames, the call mean %d us and max %d us, the wait for the device mean %d us and max %d us" % [
		live, TIMED_FRAMES, call_sum / TIMED_FRAMES, call_max, wait_sum / TIMED_FRAMES, wait_max]
