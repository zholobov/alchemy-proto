class_name TestLiquidParityStages
extends RefCounted
## Integration test, windowed (liquids design 2026-11-02, sections 6.1, 8
## and 9: P3, T8 and its "debugging switch [that] reads back and compares
## every buffer"; exact S6; plan Tasks 18 to 20): every GLSL stage of a
## substep against the twin's, alone and word for word, on the same
## states: stages 1 to 7 with 3b and 3c (Task 18), stages 8 to 12, the
## pressure solve, the gradient, the extrapolation, the viscosity and the
## second wall zero (Task 19), and stages 13 to 15 with 13b, the
## grid-to-particle update, the buoyancy, the advection and the surface
## conversion, with the spigot's stage (Task 20). Headless there is no
## device and the test is skipped with a counted SKIP line
## (LiquidParity.device_or_skip), never a silent pass. No hash and no
## figure of any scene is pinned: every comparison is LiquidParity.compare
## of the twin's state with the one read back from the GPU. The whole
## substep, the tick, the driver's turn and the skip are
## test_liquid_parity_tick.gd's and test_liquid_gpu_driver.gd's.
##
## The states are LiquidParityScenes' (its header lists them): eight
## scenes at a hash point and five states laid by hand. The solver's own
## list of the stages it has (LiquidDispatchPlan.SUBSTEP_STAGES) must be
## the fixture's list of the twin's stages in the driver's order
## (LiquidParityScenes.twin_stages), which the fixture holds to the
## twin's driver for every scene; and every scene must show what it was
## chosen for (LiquidParityScenes.faults).
## A tally of what the twin's stages 1 to 12 met on these states (seen) is
## the vacuity guard of clause 1 for them: every branch named in MUST_SEE
## occurs at least once (seen_in for stages 1 to 7, seen_later for stages
## 8 to 12), and every branch named in SEEN_AT_LEAST as often as it
## says. It is counted over the first input of each state, the input
## clause 1 compares stage by stage, so a branch it counts is one a stage
## was judged on by itself (Task 19's fix round 1, the review's M4). The
## particle stages' guard is clause 10's: every branch of stages 13 to 15
## and of the spigot's is met on states laid for it
## (LiquidParticleStates.MUST_SEE over its cases), where a threshold is
## met to the quantum; how many of those branches the first inputs meet
## as well is counted and printed, not required.
##
## The clauses (check), each an equality, the message naming the state,
## the stage and the first differing word. Clauses 2, 3, 5 and 7 of Tasks
## 18 and 19 (the substep, two substeps, the sandbox's size and the fixed
## point) compare whole substeps and went to the tick parity with plan
## Task 20; the numbers that stay are kept, so that the reports of those
## tasks still name them.
## 1. Stage by stage, on the first input of every scene and hand state:
##    the twin's stage runs on a copy and the GPU's (run_stage) on the
##    upload, and the two compare "equal" after every one of the twenty
##    stages (the settle stage among them since the settling plan's Task
##    20); after a difference the twin's state is uploaded again, so
##    that each stage is judged on the twin's input and one failure does
##    not hide the next.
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
## 6. Nothing is logged by the engine from the first setup to the last
##    cleanup, and every solver made is released.
## 8. The pressure's two buffers at any count of sweeps. The twin's solve
##    takes its count (LiqJacobi.run(s, n)) and the solver's
##    run_jacobi(n) the same: for the counts 0, 1, 2, 3, JACOBI_ITERATIONS
##    - 1 and JACOBI_ITERATIONS + 1, on the solve's own input (the state
##    after the twin's stages 1 to 7) of four states, two solves in a row
##    on each side compare equal in every array, p and p_next both: after
##    an even count and after an odd one the result is in p, p_next holds
##    what the twin's holds, and the second solve starts from where the
##    first left. And the changed flag over the whole solve (the settling
##    plan's Task 16c, remedy A), on the two states its twin tests stand
##    on, typed by hand (LiquidParityScenes.alternating_pair and
##    scratch_column): from each, the solve alone at 1, 2, 3 and
##    JACOBI_ITERATIONS sweeps compares equal in every array, the changed
##    words among them, and the twin leaves the flag and p that
##    FLAG_WORDS and FLAG_FIELDS say (the pair's flag 1, 0, 1, 0 as its
##    two pressures swap; the column's 0 at every count, its p_next stale
##    beforehand), so that a device whose flag is any sweep's own
##    comparison, or whose first sweep compares the scratch, differs.
## 9. The edges (Task 19's fix round 1, the review's M2; Task 20's fix
##    round 1, the reviews' M1, M5 and M7). Each of stages 8 to 11 alone,
##    the twin's class against run_stage or run_jacobi, on states at the
##    edge of what its twin class takes (LiquidEdgeStates.cases, laid by
##    hand: no scene stands there): the stopping rule's gap of 2^32 - 1
##    after 1, 2 and JACOBI_ITERATIONS sweeps, a difference of two
##    pressures of 2^32 - 1 in the gradient, a sum of two inv_rho past
##    2^31 in the solve and in the gradient, the viscosity's weight sums
##    2^32 - 2 and 2^31, a Laplacian whose partial sums pass a word while
##    the sum fits, the extrapolation's mean of four words at the ends of
##    the range, weights of 2^31 - 1 with pressures at both ends, the
##    gradient's quotient at 2^31 - 1, and stage 9's rule that an AIR side
##    stands at its p_air (0 where it does not press, S22) whatever its p
##    word holds. And the particle stages at
##    the ends of a word, where an uploaded or loaded velocity may stand
##    though no stage stores one: stage 14's gravity and stage 13b's push
##    on a velocity within the term of an end of a word (ruling R111: the
##    stage compares before it adds, so that the word it stores is the
##    twin's 64-bit clamp), the first through a whole substep after a load
##    too; stage 14's totals at both ends; stage 13's blend at both ends,
##    and its product of a difference and FLIP_NUM past a signed word with
##    the blend inside the cap (at the ends the cap stores the same word
##    whatever the product was formed in); stage 15's sums at the end of a
##    word; and the spigot's total formed unsigned, at the largest rate a
##    word holds with the largest carry, 1366 particles in one substep.
##    Every case must stand at its edge and be changed by the twin's class
##    (the vacuity guard; tests/unit/test_liquid_edge_states.gd derives
##    the twin's values by hand). Three kinds of state the twin and the
##    device answer differently are not parity states, and
##    LiquidEdgeStates' header says why in a sentence each: sums that give
##    a face viscosity past a signed word now stop the twin (ruling R103),
##    and a negative inv_rho and a changed word that is neither 0 nor 1
##    are outside what any stage writes.
## 10. The particle stages alone (plan Task 20). Each of stages 13, 13b, 14
##    and 15 and the spigot's stage, the twin's class against run_stage,
##    on the states laid by hand for it (LiquidParticleStates.cases; its
##    header says what each holds): the rest rule one quantum under
##    REST_SPEED_Q and at it, the cap at VEL_CAP_Q and one past it in both
##    signs, the blend's two quotients by orientation, the still field's
##    four samples one quantum under the rest speed and at it (S20); the
##    support rule's every clause with a lighter and a heavier medium
##    above and below, its fit test at FRAC_ONE - amount and one quantum
##    over, and a liquid and a sediment minority stage 13b skips (it
##    pushes gas alone); a
##    step into a wall on each axis and in each direction and off each
##    edge of the grid, a zero step that keeps its carry, the landing on
##    the last quantum before an obstacle and on its first, the push-out
##    in each of its four directions, a particle sealed in an obstacle
##    (ruling R16); a bubble on both sides of LIQ_MIN_Q in its own cell
##    and in the cell above, and of FLUID_FILL_Q under an obstacle, with an
##    energy sum past a word; the spigot with a remainder particle alone,
##    with full particles and one, with none, with a carry taken and
##    left, at the cap in both signs, with a run seed and a tick past one
##    word, with nothing to spawn and off. The spigot's cases are run at
##    the tick, the substep and the run seed each names. Every branch the
##    five stages have must be met on the cases (the vacuity guard: the
##    fixture's tally against its MUST_SEE), and the twin's class must
##    change every case but the two that have nothing to do, which it
##    must leave (tests/unit/test_liquid_particle_states.gd derives the
##    twin's values by hand). And the stage's range (Task 20's fix round
##    1, the tests review's I1): what makes a particle dispatch the
##    twin's loop is its bound by the device's `live`, and the slots past
##    it are no state, so each case of stages 13, 13b, 14 and 15 is run a
##    second time on its own state with no particle, uploaded over the
##    case's particles, which then lie past `live` and look alive: the
##    device must hand the state back as the twin leaves it, the changed
##    words clear and the escaped sums as they were. The spigot's cases
##    are laid over slots that hold words: a spawn writes all sixteen
##    words of its slot. Each of the two shapes reads its premise back
##    (Task 20's fix round 2, the re-review's M6): after the last upload
##    the slots past `live` hold the words left there
##    (LiquidParity.stale_words), so that an upload that cleared them
##    fails the clause. And the shape through whole substeps (the same
##    round, the re-review's first observation), for the particle
##    dispatches no case of this clause runs alone, the cell lists' count
##    and scatter and stages 2 and 3b: a pool of 60 particles is uploaded
##    (stale_pool), then the device is stood where a twin over its first
##    37 stands, and again over none, and two substeps by run_substeps
##    beside the twin leave the twin's state, the 23 and the 60 particles
##    past `live` in no sum and no list.
## 11. The dominant substance is held where it is read (Task 20's fix
##    round 1, the source review's M2). `dominant` is scratch stage 3
##    writes before any reader of a substep, but a stage run alone reads
##    what an upload left there, and the word indexes the substance table.
##    Each of the mass stage and stages 13, 13b and 14 alone on a state
##    whose every word of `dominant` lies outside the table
##    (LiquidParticleStates.dominant_state): the device equals the twin's
##    class run on the state with the words held to the table's ids,
##    which is what the grid include's dominant_of reads
##    (tests/unit/test_liquid_particle_states.gd derives the values and
##    shows that each end of the clamp decides).
## 12. The flat settle law's stages alone (amendment 3's Task F8; the
##    substep's settle stage since Task F9, which clause 1 runs whole as
##    liq_settle_flat). On every state of
##    LiquidSettleStates (the generated sweep pairs of its SWEEP_SEEDS
##    among them) and on every scene of LiquidParityScenes after the
##    twin's stages 1 to 14 (the advection; the cell lists rebuilt by
##    LiqCellLists): for each of the four phases, the twin's plans of the
##    phase on a copy (the order words cleared, LiqSettlePlan over
##    LiqSettle.pairs_walked, as LiqSettle.run_phase begins) against
##    run_stage("liq_settle_plan_<phase>") on the upload, compared in the
##    order words of every slot under `live` (the op word's low eight
##    bits, the twin's, and the five words beside it whole; the device's
##    own marks above bit 7 are not the twin's), then
##    run_stage("liq_settle_apply_<phase>") on what the plan left against
##    LiqSettle.run_phase, compared in every buffer of the state
##    (LiquidParity.compare), and every order word of the slots under
##    `live` 0 behind the apply (the twin's apply clears a slot's six
##    words); each phase whole, the cell lists, the plan and the apply
##    (run_stage("liq_settle_flat_<phase>") against LiqCellLists.run and
##    run_phase); and the stage whole, run_stage("liq_settle_flat")
##    against LiqSettle.run. Each phase whole and the stage whole again
##    over slots that hold words past `live` (LiquidParity.stale_fill
##    uploaded first, the premise read back after the upload,
##    LiquidParity.stale_words). And each phase's plan and apply again
##    over order words that are not 0 (Task F9's context, item 1; the
##    device form of the twin's phase_stale_orders_change_nothing): after
##    the upload every word of the order buffer, under `live` and past it,
##    holds rubbish (stale_orders, read back whole as the premise), and the
##    plan's order words and the apply's state must be the clean run's
##    (the twin clears its array before a phase; the device's plan clears
##    the words of every slot it owns), every word under `live` 0 behind
##    the apply; the buffer is then cleared whole for the runs after it.
##    The plan clears without planning the slots of a cell in no pair, of
##    a pair with an obstacle and of a pair of no live particle (the
##    states dead_pair_alone hold the last; Task F9's review): the clause
##    counts the slots under each path over the phases (clear_paths) and
##    fails when one is 0.
##    The state exchange_tries_tie is among those compared. Not vacuous: the clause prints the twin's counts
##    over the phases' plans (FLAT_COUNTS: decision 5's tally and what
##    the pairs' plans and order words show) and fails on a count at 0,
##    on fewer runs than the cases' (a phase's plan and apply one run, a
##    phase whole and the stage whole one each, and as many over stale
##    slots, and a phase's runs over stale order words one each), on no
##    more cases than the fixture holds, on a state or an
##    order read the device did not hand back, and on a stage name the
##    dispatch plan does not know (then nothing runs on the device). A
##    solver serves every case of one shape and one substance table; the
##    clause prints its count of cases and its wall time, the compile
##    times of liq_settle_plan and liq_settle_apply on this device
##    (LiquidShaders.compile_stage and the pipeline, timed on a local
##    device of its own) and the time of the stages on the slowest states
##    (TIMED_STATES, each run's time by its stage and its form, and the
##    slowest run of all).
## Break: a stage's shader writes one word more or less than its twin,
## rounds a signed quotient another way, drops a carry, reads a
## neighbour's cell for its own, keeps a face the twin zeroes, sorts no
## run, runs its dispatches in another order, leaves the pressure in the
## other buffer after an odd count, writes a converged pressure anew,
## judges the changed flag by one sweep where the twin judges it over
## the whole solve, compares the first sweep's store with the scratch,
## reads the stopping rule's gap or a difference of two pressures as a
## signed word, halves a signed sum of two inv_rho, reads an AIR cell's
## pressure word, stands a pressing AIR side at 0, weighs a vertical
## face between two FLUID cells by their mean, saturates a partial sum
## of the Laplacian, tests the rest rule or a threshold with the other
## comparison, clamps before the rest rule, pushes a supported particle,
## tests a wall for a zero step, searches the push-out's neighbours in
## another order, drops the escaped energy's carry, loses the spigot's
## remainder or its carry, keys a spread draw by the low words alone,
## runs a particle stage on the slots past `live`, leaves a word of a
## spawned particle's slot as it was, adds a velocity and its term in
## one word, forms the spigot's total signed, or holds the dominant
## substance to another range than the table's.
##
## From settling amendment 3's Task F6 (2026-12-26; ruling R401) to its
## Task F9 this test was expected unequal wherever the settle stage acts
## in a substep: the twin's settle stage was the flat law and the
## device's substep ran the first law's liq_settle.glsl. Since Task F9 the
## substep's settle stage is the flat law's (liq_settle_flat: the plan and
## the apply of each phase behind its cell lists), and clause 1 holds it
## to the twin's LiqSettle.run on every scene.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const TEST_NAME := "liquid_parity_stages"

const ONE := FixedMath.FRAC_ONE
## The most differences a message lists.
const LISTED := 8
## The twin's classes of stages 1 to 7 (with 3b and 3c): the tally of
## what stages 1 to 7 met is read on the state after them (seen_in), and
## the tally of stages 8 to 12 runs those stages on from it (seen_later).
const SEEN_AFTER := 10
## The seed of the words clause 10 leaves in the slots past a spigot
## case's particles (LiquidParity.stale_fill).
const STALE_SEED := 2011
## How many of the stale pool's particles the twin keeps in each run of
## clause 10's whole-substep form: the rest lie past `live` on the device.
const STALE_KEPT: Array[int] = [37, 0]
## The settle states whose every run clause 12 prints the time of, each
## run a submission of its own (run_stage submits and waits): a phase's
## plan is one dispatch and its apply one (timed together), a phase whole
## seven (the cell lists' five, the plan, the apply), the stage whole 28.
const TIMED_STATES: PackedStringArray = ["guard_closed_by_an_out_particle", "edge_fill_at_the_words_end"]
## The flat settle law's names on the device (amendment 3's Task F8),
## spelled here so that the clause runs, and fails as a test, on a tree
## whose dispatch plan does not know them yet: the stage whole by the name
## dispatches_of takes, the files of a phase's plan and of its apply, the
## buffer of the order words (LiquidState.STAGE_WORK's name, a row of
## LiquidGpuFrame.non_state_rows).
const SETTLE_FLAT := "liq_settle_flat"
const SETTLE_PLAN_FILE := "liq_settle_plan"
const SETTLE_APPLY_FILE := "liq_settle_apply"
const SETTLE_ORDERS := "settle_orders"
## The op word's bits that are the twin's (LiqSettleOrders: CROSS 1 to SEAT
## 128); the device keeps its own marks above them.
const OP_FLAGS := 255
## The tally's counts of the flat law (LiqSettleTally; amendment 3's plan,
## decision 5) that clause 12 sums over the twin's plans of every case and
## phase, each required above 0.
const TALLY_COUNTS: PackedStringArray = ["steps", "steps_most", "transfers", "exchanges_wanted", "exchanges_made", "round4", "seats",
	"fall_pairs", "way_skips"]
## Every count clause 12 prints and requires above 0: the tally's, then
## what each pair's plan and its order words show (Task F8's context,
## items 2 and 3): pairs whose particles that take part are of three
## classes and of four or more; plans with two exchanges made, and of
## them those of a paced pair (S30); a loud pair with sediment taking
## part; a holder (HOLDER) that also crosses, gives or receives; a giver
## of a share that pays without crossing (the due holder whose share
## stopped the prefix, against a whole crosser of the other way: S30's
## `paydue`); a receiver of a share, or the taker of a change, in a loud
## pair, that moves at S5's speed against the way its delivery took (a
## share's receiver stands in the cell given into, a change's taker in
## the cell given from).
const FLAT_COUNTS: PackedStringArray = ["steps", "steps_most", "transfers", "exchanges_wanted", "exchanges_made", "round4", "seats",
	"fall_pairs", "way_skips", "pairs of 3 classes", "pairs of 4 classes or more", "plans with two exchanges made",
	"paced plans with two exchanges made", "loud pairs with sediment taking part", "holders with an order",
	"due holders that gave the share and pay", "receivers or takers moving against the way"]
## The counts of sweeps clause 8 runs the pressure solve at, and the
## states it runs them on.
const JACOBI_COUNTS: Array[int] = [0, 1, 2, 3, LiquidConstants.JACOBI_ITERATIONS - 1, LiquidConstants.JACOBI_ITERATIONS + 1]
const COUNT_STATES: PackedStringArray = ["fill_pouring", "tall_pool", "calm_at_rest", "gas_pocket"]
## Clause 8's two states typed by hand (LiquidParityScenes.alternating_pair
## and scratch_column; the settling plan's Task 16c, remedy A): the counts
## the solve runs at from each, the changed flag's word the twin leaves
## after each count and the twin's p then (every word 0 but those given).
## The pair's sweeps swap its two pressures, 100 at cell 5 and 40 at cell
## 6: an odd count ends on the swapped field and sets the flag, an even
## one ends on the start and leaves it clear
## (jacobi_alternation_leaves_flag_clear). The column's field, 3274 at
## cell 7 and 6550 at cell 10, is its fixed point and its p_next stale:
## every count ends on it with the flag clear
## (jacobi_first_sweep_reads_no_scratch).
const FLAG_COUNTS: Array[int] = [1, 2, 3, LiquidConstants.JACOBI_ITERATIONS]
const FLAG_WORDS: Dictionary = {"alternating_pair": [1, 0, 1, 0], "scratch_column": [0, 0, 0, 0]}
const FLAG_FIELDS: Dictionary = {
	"alternating_pair": [{5: 40, 6: 100}, {5: 100, 6: 40}, {5: 40, 6: 100}, {5: 100, 6: 40}],
	"scratch_column": [{7: 3274, 10: 6550}, {7: 3274, 10: 6550}, {7: 3274, 10: 6550}, {7: 3274, 10: 6550}],
}
## What the states must show the stages more than once, with how often
## (seen). A FLUID cell with a pressing AIR cell under it, twice: once in
## the drawn particles of edge_16, (15, 12) over (15, 13), and once laid
## by hand there, (12, 8) over (12, 9) (rider 3 of the settling plan's
## Task 20, LiquidParityScenes.edge_slabs), so that the instance laid by
## hand is held and not only the branch.
const SEEN_AT_LEAST: Dictionary = {"a FLUID cell with a pressing AIR cell under it": 2}
## What the states must show the stages, each at least once (seen).
const MUST_SEE: PackedStringArray = [
	"a dead particle", "a gas particle", "a sediment particle", "a particle of its cell's majority",
	"a supported minority particle", "an unsupported minority particle", "a particle in an obstacle cell",
	"an AIR cell that holds particles", "an obstacle cell", "a face sum past one word", "a negative face sum",
	"a cell's energy past one word", "a run longer than MERGE_ABOVE", "a tie for a cell's dominant substance",
	"a face with no weight", "a face the wall zero keeps", "a face the wall zero clears",
	"a sinking minority in the bottom row", "a sinking minority over an obstacle", "a sinking minority over a cell it fits",
	"a sinking minority over a cell it does not fit", "a rising minority in the top row", "a rising minority under an obstacle",
	"a rising condensed minority under an AIR cell", "a rising minority under a cell it fits",
	"a rising minority under a cell it does not fit",
	# stages 2, 3, 3b and 3c on the settling design's amendment 1 (S19, S21, S22, S25)
	"a cell of liquid whose largest sum over every kind is a gas's", "a cell of liquid where a gas ties its largest sum over every kind",
	"a condensed particle at rest one quantum inside the quiet speed on x", "a condensed particle at the quiet speed on x",
	"a condensed particle at rest one quantum inside the quiet speed on y", "a condensed particle at the quiet speed on y",
	"a cell of two slabs", "a cell of three slabs", "a condensed minority in its own slab", "a condensed minority in its leader's slab",
	"a gas particle in a cell of two slabs or more", "an AIR cell pressing on a FLUID cell", "an AIR cell pressing on an obstacle",
	"an AIR cell pressing in the bottom row", "an AIR cell with liquid at rest over an AIR cell",
	# stage 8
	"a FLUID cell beside a FLUID cell of another density", "a FLUID cell beside an AIR cell", "a FLUID cell beside a wall or the grid's edge",
	"a FLUID cell with no neighbour in the solve", "a FLUID cell of gas alone", "a pressure left in a cell that is not FLUID",
	"a pressure the sweep finds as it is", "a pressure the stopping rule holds a quantum from its new value", "a pressure the sweep writes",
	"a negative pressure sum that does not divide evenly", "a weighted pressure sum past one word", "a solve that sets the changed flag",
	"a solve that leaves the changed flag clear", "a negative pressure",
	# stage 8 on the settling design's amendment 1 (S22, S24)
	"a FLUID cell with a pressing AIR cell above it", "a FLUID cell with a pressing AIR cell beside it",
	"a FLUID cell with a pressing AIR cell under it", "a FLUID cell with an AIR side that does not press",
	"a FLUID cell over a FLUID cell of another density", "a FLUID cell under a FLUID cell of another density",
	# stage 9
	"a kept face between FLUID cells of two densities", "a kept face with AIR before it", "a kept face with AIR beyond it",
	"a negative pressure step that does not divide evenly", "a pressure step's product past one word",
	# stage 9 on the settling design's amendment 1 (S24)
	"a vertical kept face between FLUID cells of two densities with the denser below",
	"a vertical kept face between FLUID cells of two densities with the lighter below",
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


static func seen_in(e: LiquidState, seen: Dictionary) -> void:
	## Adds to `seen` what the twin's stages met on a state, read after
	## its stages 1 to 7: per particle its kind, whether it is dead, in an
	## obstacle cell, of its cell's majority, a supported minority or an
	## unsupported one (the predicate of stage 3b) and, for a minority,
	## which way it pushes and what it pushes toward (the grid's edge, an
	## obstacle, an AIR cell for a condensed particle that rises, a cell
	## it fits, a cell it does not fit: the support's fit test, fill_all
	## of the cell over FRAC_ONE - amount, LiqBuoyancy.supported); per
	## cell an AIR cell that holds particles, an obstacle, an energy sum
	## past a word, a run longer than MERGE_ABOVE, a tie for the dominant
	## substance; per face a sum past one word, a negative sum, no weight,
	## and whether the wall zero keeps it. Stage 7 is the outflow alone on
	## both sides since the settling plan's Task 16 and has no branch but
	## a cell's type; the tally of the density correction's branches went
	## with the correction. And the branches of the settling design's
	## amendment 1 in stages 2, 3, 3b and 3c (the settling plan's Task
	## 16b): stage 3's ranking (S19), a cell that holds liquid whose
	## largest sum over every kind (cell_sub_amount) is a gas's alone, or a
	## gas's tied with a condensed substance's, where the ranking over
	## every kind would lead with the gas, the gas's id the lower (the tie
	## for the dominant substance reads the sums stage 3 ranks:
	## cell_sub_condensed in a cell that holds liquid, cell_sub_amount in
	## one of gas alone);
	## stage 2's resting amount (S21), a condensed particle one quantum
	## inside QUIET_SPEED_Q in magnitude on one axis and at it, the other
	## axis inside it (_quiet_bound); stage 3b's bank (S25), a cell whose
	## bank holds two slabs and one that holds three, a condensed minority
	## the predicate holds (it lies in its own slab) and one it does not
	## (in the leading substance's slab), a gas particle in a cell of two
	## slabs or more (its product joins the thrust in the mass words); and
	## stage 3c's pressing cell (S22), an AIR cell whose p_air is above 0
	## over a FLUID cell, over an obstacle and in the bottom row (the three
	## ways it is borne), and an AIR cell with liquid at rest over an AIR
	## cell (not borne: p_air 0).
	for i in range(e.live):
		if e.particle(i, LiquidConstants.W_AMOUNT) == 0:
			LiquidParity.count(seen, "a dead particle")
			continue
		var kind := e.particle(i, LiquidConstants.W_KIND)
		var c := e.cell_of_particle(i)
		if kind == LiquidConstants.KIND_GAS:
			LiquidParity.count(seen, "a gas particle")
			if _slabs(e, c) >= 2:
				LiquidParity.count(seen, "a gas particle in a cell of two slabs or more")
		else:
			var vx := e.particle(i, LiquidConstants.W_VEL_X)
			var vy := e.particle(i, LiquidConstants.W_VEL_Y)
			_quiet_bound(vx, vy, "x", seen)
			_quiet_bound(vy, vx, "y", seen)
		if kind == LiquidConstants.KIND_SEDIMENT:
			LiquidParity.count(seen, "a sediment particle")
		if e.obstacle[c] == 1:
			LiquidParity.count(seen, "a particle in an obstacle cell")
		if LiqBuoyancy.is_majority(e, i):
			LiquidParity.count(seen, "a particle of its cell's majority")
			continue
		var held := LiqBuoyancy.supported(e, i)
		LiquidParity.count(seen, "a supported minority particle" if held else "an unsupported minority particle")
		if kind != LiquidConstants.KIND_GAS:
			LiquidParity.count(seen, "a condensed minority in its own slab" if held else "a condensed minority in its leader's slab")
		var rho_self := e.substance_density[e.particle(i, LiquidConstants.W_SUBSTANCE)]
		var rho_amb := e.substance_density[e.dominant[c]]
		var room := ONE - e.particle(i, LiquidConstants.W_AMOUNT)
		if rho_self > rho_amb:
			var below := c + e.width
			if below >= e.cell_count:
				LiquidParity.count(seen, "a sinking minority in the bottom row")
			elif e.obstacle[below] == 1:
				LiquidParity.count(seen, "a sinking minority over an obstacle")
			elif e.fill_all[below] <= room:
				LiquidParity.count(seen, "a sinking minority over a cell it fits")
			else:
				LiquidParity.count(seen, "a sinking minority over a cell it does not fit")
		elif rho_self < rho_amb:
			var above := c - e.width
			if above < 0:
				LiquidParity.count(seen, "a rising minority in the top row")
			elif e.obstacle[above] == 1:
				LiquidParity.count(seen, "a rising minority under an obstacle")
			elif kind != LiquidConstants.KIND_GAS and e.fill_all[above] < LiquidConstants.FLUID_FILL_Q:
				LiquidParity.count(seen, "a rising condensed minority under an AIR cell")
			elif e.fill_all[above] <= room:
				LiquidParity.count(seen, "a rising minority under a cell it fits")
			else:
				LiquidParity.count(seen, "a rising minority under a cell it does not fit")
	for c in range(e.cell_count):
		if e.obstacle[c] == 1:
			LiquidParity.count(seen, "an obstacle cell")
		if e.type[c] == LiquidConstants.TYPE_AIR and e.cell_amount_all[c] > 0:
			LiquidParity.count(seen, "an AIR cell that holds particles")
		if e.cell_energy_hi[c] != 0:
			LiquidParity.count(seen, "a cell's energy past one word")
		if e.cell_start[c + 1] - e.cell_start[c] > LiquidConstants.MERGE_ABOVE:
			LiquidParity.count(seen, "a run longer than MERGE_ABOVE")
		var ranked := e.cell_sub_condensed if e.cell_amount_liquid[c] > 0 else e.cell_sub_amount
		var best := 0
		var ties := 0
		for sub in range(e.sub_cap):
			var a := ranked[c * e.sub_cap + sub]
			if a > best:
				best = a
				ties = 1
			elif a == best and a > 0:
				ties += 1
		if ties > 1:
			LiquidParity.count(seen, "a tie for a cell's dominant substance")
		if e.cell_amount_liquid[c] > 0:
			_gas_lead(e, c, seen)
		var slabs := _slabs(e, c)
		if slabs == 2:
			LiquidParity.count(seen, "a cell of two slabs")
		elif slabs == 3:
			LiquidParity.count(seen, "a cell of three slabs")
		if e.type[c] == LiquidConstants.TYPE_AIR and e.rest_liquid[c] > 0:
			var below := c + e.width
			if e.p_air[c] > 0:
				if below >= e.cell_count:
					LiquidParity.count(seen, "an AIR cell pressing in the bottom row")
				elif e.obstacle[below] == 1:
					LiquidParity.count(seen, "an AIR cell pressing on an obstacle")
				elif e.type[below] == LiquidConstants.TYPE_FLUID:
					LiquidParity.count(seen, "an AIR cell pressing on a FLUID cell")
			elif below < e.cell_count and e.type[below] == LiquidConstants.TYPE_AIR:
				LiquidParity.count(seen, "an AIR cell with liquid at rest over an AIR cell")
	for pair: Array in [[e.acc_u_hi, e.acc_u_w], [e.acc_v_hi, e.acc_v_w]]:
		var hi: PackedInt32Array = pair[0]
		var weight: PackedInt32Array = pair[1]
		for f in range(hi.size()):
			if hi[f] != 0 and hi[f] != -1:
				LiquidParity.count(seen, "a face sum past one word")
			if hi[f] < 0:
				LiquidParity.count(seen, "a negative face sum")
			if weight[f] == 0:
				LiquidParity.count(seen, "a face with no weight")
	for y in range(e.height):
		for x in range(e.width + 1):
			LiquidParity.count(seen, "a face the wall zero keeps" if LiqWallZero.u_kept(e, x, y) else "a face the wall zero clears")


static func _quiet_bound(along: int, across: int, axis: String, seen: Dictionary) -> void:
	## S21's bound on one axis of a condensed particle's velocity, the
	## other axis inside QUIET_SPEED_Q in magnitude (so this axis alone
	## decides whether stage 2 counts the particle at rest): one quantum
	## inside it, 16_383 in magnitude (at rest), or at it, 16_384 (not).
	if absi(across) >= LiquidConstants.QUIET_SPEED_Q:
		return
	if absi(along) == LiquidConstants.QUIET_SPEED_Q - 1:
		LiquidParity.count(seen, "a condensed particle at rest one quantum inside the quiet speed on " + axis)
	elif absi(along) == LiquidConstants.QUIET_SPEED_Q:
		LiquidParity.count(seen, "a condensed particle at the quiet speed on " + axis)


static func _slabs(e: LiquidState, c: int) -> int:
	## The slabs stage 3b laid in cell c: the entries of its bank above 0.
	var slabs := 0
	for sub in range(e.sub_cap):
		if e.cell_slab_amount[c * e.sub_cap + sub] > 0:
			slabs += 1
	return slabs


static func _gas_lead(e: LiquidState, c: int, seen: Dictionary) -> void:
	## S19 on cell c, which holds liquid: whether its largest sum over
	## every kind (cell_sub_amount) is a gas's (an entry with no condensed
	## amount) alone, or a gas's tied with a condensed substance's, which
	## a ranking over every kind would have led with: the tie's lowest id
	## is the gas's, since a ranking leads a tie with the lower id (the
	## settling plan's Task 16c, from Task 16b's review: a tie whose gas
	## has the higher id is no such tie, and is not counted).
	var top := 0
	for sub in range(e.sub_cap):
		top = maxi(top, e.cell_sub_amount[c * e.sub_cap + sub])
	var gas := false
	var condensed := false
	var lowest := -1
	for sub in range(e.sub_cap):
		var at := c * e.sub_cap + sub
		if top > 0 and e.cell_sub_amount[at] == top:
			if lowest < 0:
				lowest = sub
			if e.cell_sub_condensed[at] == 0:
				gas = true
			else:
				condensed = true
	if gas and condensed:
		if e.cell_sub_condensed[c * e.sub_cap + lowest] == 0:
			LiquidParity.count(seen, "a cell of liquid where a gas ties its largest sum over every kind")
	elif gas:
		LiquidParity.count(seen, "a cell of liquid whose largest sum over every kind is a gas's")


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
	## changed flag, and a negative pressure. And the gather's terms of the
	## settling design's amendment 1 (the settling plan's Task 16c): an AIR
	## side that presses (p_air above 0, S22: it weighs the cell's inv_rho
	## by its p_air) above the cell, in its row or under it, and an AIR
	## side that does not (p_air 0); a FLUID side of another inv_rho in the
	## cell's row (the mean), under the cell (the neighbour's inv_rho, S24)
	## or above it (the cell's own). Stage 9, per kept face: its two sides
	## (two FLUID cells of two inv_rho, AIR before it, AIR beyond it), and
	## for a v face between two FLUID cells of two inv_rho which of the two
	## is the denser, the lower ("here") cell or the upper (S24: the face
	## weighs the lower cell's inv_rho, so the two orders weigh the two
	## different words), a product past a word, a negative product that
	## 2^INV_RHO_SHIFT does not divide, the product formed as the twin's
	## LiqGradient._loss forms it (an AIR side at its p_air, the weight of
	## S24). Stage 10, per candidate face: the pass that fills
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
					LiquidParity.count(seen, "a pressure left in a cell that is not FLUID")
				continue
			if e.fill_liquid[c] == 0:
				LiquidParity.count(seen, "a FLUID cell of gas alone")
			var t := LiqJacobi.terms(e, e.p, x, y)
			for k in range(4):
				var nx := x + LiqJacobi.DX[k]
				var ny := y + LiqJacobi.DY[k]
				var side := LiqWallZero.side_type(e, nx, ny)
				if side == LiquidConstants.TYPE_WALL:
					LiquidParity.count(seen, "a FLUID cell beside a wall or the grid's edge")
				elif side == LiquidConstants.TYPE_AIR:
					LiquidParity.count(seen, "a FLUID cell beside an AIR cell")
					if e.p_air[ny * w + nx] == 0:
						LiquidParity.count(seen, "a FLUID cell with an AIR side that does not press")
					elif ny < y:
						LiquidParity.count(seen, "a FLUID cell with a pressing AIR cell above it")
					elif ny == y:
						LiquidParity.count(seen, "a FLUID cell with a pressing AIR cell beside it")
					else:
						LiquidParity.count(seen, "a FLUID cell with a pressing AIR cell under it")
				elif e.inv_rho[ny * w + nx] != e.inv_rho[c]:
					LiquidParity.count(seen, "a FLUID cell beside a FLUID cell of another density")
					if ny > y:
						LiquidParity.count(seen, "a FLUID cell over a FLUID cell of another density")
					elif ny < y:
						LiquidParity.count(seen, "a FLUID cell under a FLUID cell of another density")
			if t[1] == 0:
				LiquidParity.count(seen, "a FLUID cell with no neighbour in the solve")
				continue
			if absi(t[2]) > LiquidMath.MASK32:
				LiquidParity.count(seen, "a weighted pressure sum past one word")
			var numerator := t[2] - e.div[c] * LiqJacobi.SCALE
			if numerator < 0 and (-numerator) % t[1] != 0:
				LiquidParity.count(seen, "a negative pressure sum that does not divide evenly")
			var delta := LiquidMath.div_oriented_i64(numerator, t[1]) - e.p[c]
			if delta == 0:
				LiquidParity.count(seen, "a pressure the sweep finds as it is")
			elif absi(delta) <= LiquidConstants.P_SETTLE_Q:
				LiquidParity.count(seen, "a pressure the stopping rule holds a quantum from its new value")
			else:
				LiquidParity.count(seen, "a pressure the sweep writes")
	LiqJacobi.run(e, LiquidConstants.JACOBI_ITERATIONS)
	LiquidParity.count(seen, "a solve that sets the changed flag" if e.changed[e.flag] == 1 else "a solve that leaves the changed flag clear")
	for c in range(e.cell_count):
		if e.p[c] < 0:
			LiquidParity.count(seen, "a negative pressure")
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
			if is_u:
				weight = (e.inv_rho[there] + e.inv_rho[here]) / 2
			if e.inv_rho[there] != e.inv_rho[here]:
				LiquidParity.count(seen, "a kept face between FLUID cells of two densities")
				if not is_u and e.inv_rho[here] < e.inv_rho[there]:
					LiquidParity.count(seen, "a vertical kept face between FLUID cells of two densities with the denser below")
				elif not is_u:
					LiquidParity.count(seen, "a vertical kept face between FLUID cells of two densities with the lighter below")
		elif there_fluid:
			weight = e.inv_rho[there]
			LiquidParity.count(seen, "a kept face with AIR beyond it")
		else:
			LiquidParity.count(seen, "a kept face with AIR before it")
		var step := ((e.p[here] if here_fluid else e.p_air[here]) - (e.p[there] if there_fluid else e.p_air[there])) * weight
		if absi(step) > LiquidMath.MASK32:
			LiquidParity.count(seen, "a pressure step's product past one word")
		if step < 0 and (-step) % LiqGradient.SCALE != 0:
			LiquidParity.count(seen, "a negative pressure step that does not divide evenly")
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
		LiquidParity.count(seen, ["a candidate face the first pass fills", "a candidate face the second pass fills", "a candidate face no pass reaches"][steps - 1])
		if x == 0 or y == 0 or x == cols - 1 or y == rows - 1:
			LiquidParity.count(seen, "a candidate face at the lattice's edge")
		if (e.u if is_u else e.v)[f] != 0:
			LiquidParity.count(seen, "an extrapolated face that is not 0")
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
			LiquidParity.count(seen, "a candidate face with four valid neighbours")
		if total < 0 and (-total) % n != 0:
			LiquidParity.count(seen, "a negative mean that does not divide evenly")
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
			LiquidParity.count(seen, "a kept face with no liquid on either side")
		elif (e.cell_visc_w[a] > 0 and e.cell_visc_w[b] > 0
				and LiquidMath.to_i64(e.cell_visc_hi[a], e.cell_visc_lo[a]) * e.cell_visc_w[b]
				!= LiquidMath.to_i64(e.cell_visc_hi[b], e.cell_visc_lo[b]) * e.cell_visc_w[a]):
			LiquidParity.count(seen, "a kept face between liquids of two viscosities")
		var gain := (e.u if is_u else e.v)[f] - copy[f]
		if gain > 0:
			LiquidParity.count(seen, "a face the viscosity raises")
		elif gain < 0:
			LiquidParity.count(seen, "a face the viscosity lowers")
		var laplacian := -4 * copy[f]
		for k in range(4):
			var nx := x + LiqViscosity.DX[k]
			var ny := y + LiqViscosity.DY[k]
			if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
				LiquidParity.count(seen, "a Laplacian at the lattice's edge")
				continue
			laplacian += copy[ny * cols + nx]
			if copy[ny * cols + nx] != 0 and _face_candidate(e, is_u, nx, ny):
				LiquidParity.count(seen, "a Laplacian that reads an extrapolated face")
		if no_liquid and absi(laplacian) >= LiqViscosity.RATE_DEN:
			LiquidParity.count(seen, "a kept face with no liquid and a Laplacian past the rate's denominator")
		var product := LiqViscosity.face_viscosity(e, a, b) * laplacian
		if product < 0 and (-product) % LiqViscosity.RATE_DEN != 0:
			LiquidParity.count(seen, "a negative viscous product that does not divide evenly")
	for face in faces:
		var is_u: bool = face[0]
		var f: int = face[3]
		if not _face_kept(e, is_u, face[1], face[2]) and (e.u if is_u else e.v)[f] != 0:
			LiquidParity.count(seen, "a face stage 12 zeroes")
	LiqWallZero.run(e)


static func met_on(start: LiquidState, first: LiquidState, tick: int, run_seed: int, met: Dictionary) -> void:
	## Counts into `met` the branches of the particle stages
	## (LiquidParticleStates.tally) that the twin's stages meet on a
	## state: the spigot's on the state its tick starts from, and stages
	## 13, 13b, 14 and 15 on the first input, each read on the state as it
	## stands when that stage begins (the twin's stages are run on a copy
	## up to stage 13, and each of the four is tallied and then run).
	var names := LiquidParityScenes.stage_names(LiquidParityScenes.twin_stages().size())
	var stages := LiquidParityScenes.twin_stages()
	var from := names.find(LiquidParticleStates.G2P)
	LiquidParticleStates.tally(start, LiquidParticleStates.SPIGOT, tick, 0, run_seed, met)
	var e := LiquidParity.copy_of(first)
	LiquidParityScenes.run_twin_stages(e, from)
	for k in range(from, stages.size()):
		var stage_name: String = stages[k][0]
		var stage: Callable = stages[k][1]
		LiquidParticleStates.tally(e, stage_name, tick, 0, run_seed, met)
		stage.call(e)


static func prepare() -> Dictionary:
	## The states and what the twin makes of them, built once (a mutation
	## run checks many solvers against one preparation): the thirteen
	## states of the fixture, the tally of what stages 1 to 12 met on the
	## first input of each (the input clause 1 judges every stage on), the
	## particle stages' cases with the tally of their branches over them
	## (clause 10's guard), and the same tally over the first inputs
	## (printed, not required).
	var scenes := LiquidParityScenes.scenes()
	var seen := {}
	var met_on_inputs := {}
	for scene in scenes:
		var inputs: Array[LiquidState] = scene["inputs"]
		var first := inputs[0]
		var e := LiquidParity.copy_of(first)
		LiquidParityScenes.run_twin_stages(e, SEEN_AFTER)
		seen_in(e, seen)
		seen_later(e, seen)
		var start: LiquidTwinSolver = scene["start"]
		var tick: int = start.get(LiquidParity.TWIN_TICK)
		var run_seed: int = scene["run_seed"]
		met_on(start.state, first, tick, run_seed, met_on_inputs)
	var cases := LiquidParticleStates.cases()
	var met := {}
	for row in cases:
		var s: LiquidState = row["state"]
		var stage: String = row["stage"]
		var tick: int = row["tick"]
		var substep: int = row["substep"]
		var run_seed: int = row["seed"]
		LiquidParticleStates.tally(s, stage, tick, substep, run_seed, met)
	return {"scenes": scenes, "seen": seen, "cases": cases, "met": met, "met_on_inputs": met_on_inputs}


static func compare_edges(failures: PackedStringArray) -> Dictionary:
	## Clause 9: every case of LiquidEdgeStates, the twin's class of its
	## step on a copy against the device's on the upload (run_jacobi at
	## the step's count of sweeps, or run_stage; for the whole substep the
	## twin's driver against run_substeps, the device put where a fresh
	## twin over the state stands), compared in every array. One solver a
	## shape, set up at the fixture's seed. Returns the cases compared,
	## those that do not stand at their edge or that the twin's class
	## leaves unchanged (the vacuity guard) and whether every solver was
	## released.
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
			made.setup(s.width, s.height, L.props(), LiquidEdgeStates.SEED)
			solvers[shape] = made
		var gpu: LiquidGpuSolver = solvers[shape]
		if not gpu.available():
			failures.append("edge %s: the solver has no device after setup" % case_name)
			continue
		var twin := LiquidParity.copy_of(s)
		if step == LiquidEdgeStates.SUBSTEP:
			# A whole substep after a load: the device where a fresh twin over the state stands, then one substep by each driver.
			var over := LiquidParity.twin_over(twin, L.props(), LiquidEdgeStates.SEED, 0)
			LiquidParity.stand_at(gpu, over)
			over.run_substeps(0, 1)
			gpu.run_substeps(0, 1)
		else:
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


static func compare_cases(cases: Array[Dictionary], failures: PackedStringArray) -> Dictionary:
	## Clause 10: every case of LiquidParticleStates, the twin's class of
	## its stage on a copy against the device's on the upload (run_stage at
	## the case's substep), compared in every array and scalar. A solver a
	## case, set up at the case's run seed and put at its tick
	## (LiquidParity.stand_at over a fresh twin: awake, not woken). Then
	## the stage's range (Task 20's fix round 1, the tests review's I1):
	## a particle stage is the twin's loop over the particles under `live`
	## and no slot past it. For stages 13, 13b, 14 and 15 the case's state
	## is uploaded again and then the same state with no particle, so that
	## the device's slots past `live` still hold the case's particles, and
	## the stage is run again: the twin's class leaves a state with no
	## particle as it is, and the device must hand it back equal, the
	## changed words clear and the escaped sums as they were. The spigot's
	## cases are laid over slots that hold words (LiquidParity.stale_fill
	## uploaded first): a spawn writes all sixteen words of its slot, so
	## the appended particles are the twin's whatever the slots held. Both
	## shapes lean on an upload leaving the slots past the state's as they
	## were, and each reads them back after its last upload
	## (LiquidParity.stale_words: the premise; a case whose slots do not
	## hold what was left there is a difference).
	## Returns the cases compared, the cases run again over stale slots,
	## those the twin's class changes that should stay or leaves that
	## should change (the vacuity guard) and whether every solver was
	## released.
	var compared := 0
	var stale_checks := 0
	var gaps := PackedStringArray()
	var released := true
	var words := LiquidConstants.PARTICLE_WORDS
	for row in cases:
		var case_name: String = row["name"]
		var s: LiquidState = row["state"]
		var stage: String = row["stage"]
		var tick: int = row["tick"]
		var substep: int = row["substep"]
		var run_seed: int = row["seed"]
		var gpu := LiquidGpuSolver.new()
		gpu.setup(s.width, s.height, L.props(), run_seed)
		if not gpu.available():
			failures.append("case %s: the solver has no device after setup" % case_name)
			continue
		var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), run_seed, tick)
		if stage == LiquidParticleStates.SPIGOT:
			gpu.upload_state(LiquidParity.stale_fill(s, STALE_SEED))
		LiquidParity.stand_at(gpu, twin)
		if stage == LiquidParticleStates.SPIGOT:
			var filler := LiquidParity.stale_fill(s, STALE_SEED)
			if LiquidParity.stale_words(gpu, s.live, filler.live) != filler.particles.slice(s.live * words):
				failures.append("case %s: the slots past `live` do not hold the filler's words after the case went up: the shape has lost its premise" % case_name)
		LiquidParticleStates.run_twin(twin.state, stage, tick, substep, run_seed)
		gpu.run_stage(stage, substep)
		var difference := LiquidParity.compare(twin.state, gpu.download_state())
		compared += 1
		if difference != "equal":
			failures.append("case %s, stage %s: %s" % [case_name, stage, difference])
		var changed := LiquidParity.compare(s, twin.state) != "equal"
		if changed == LiquidParticleStates.UNCHANGED.has(case_name):
			gaps.append("%s: the twin's class %s" % [case_name, "changes it" if changed else "changes nothing"])
		if stage != LiquidParticleStates.SPIGOT:
			var emptied := LiquidParity.copy_of(s)
			emptied.particles = PackedInt32Array()
			emptied.live = 0
			emptied.changed = PackedInt32Array([0, 0])
			var left := LiquidParity.copy_of(emptied)
			LiquidParticleStates.run_twin(left, stage, tick, substep, run_seed)
			gpu.upload_state(LiquidParity.copy_of(s))
			gpu.upload_state(emptied)
			if LiquidParity.stale_words(gpu, 0, s.live) != s.particles:
				failures.append("case %s: the slots past `live` do not hold the case's particles after the state with no particle went up: the shape has lost its premise" % case_name)
			gpu.run_stage(stage, substep)
			var stale := LiquidParity.compare(left, gpu.download_state())
			stale_checks += 1
			if stale != "equal":
				failures.append("case %s, stage %s over the case's stale slots: %s" % [case_name, stage, stale])
			if s.live == 0 or LiquidParity.compare(emptied, left) != "equal":
				gaps.append("%s: the case holds no particle to leave stale, or the twin's class changes the state with no particle" % case_name)
		gpu.cleanup()
		released = released and not gpu.available()
	return {"compared": compared, "stale": stale_checks, "gaps": gaps, "released": released}


static func stale_pool() -> LiquidState:
	## The state of clause 10's whole-substep form: 8x8 with the wall ring,
	## a pool of water two cells deep over the floor's six cells, four
	## particles a cell (48, the upper row's 24 first), mercury in two of
	## the upper row's cells, four particles each, and four particles of
	## water falling above the pool; 60 particles, every one in motion or
	## in a cell that holds others.
	var s := L.state(8, 8)
	var one := FixedMath.POS_ONE
	var liquid := LiquidConstants.KIND_LIQUID
	var spawn := LiquidConstants.SPAWN_AMOUNT_Q
	for y: int in [5, 6]:
		for x in range(1, 7):
			for n in range(4):
				L.add(s, x * one + 9000 + 14_000 * n, y * one + 11_000 + 13_000 * n, 300 * (n - 1), -200 * n, H.WATER, liquid, spawn, 600_064)
	for x: int in [2, 4]:
		for n in range(4):
			L.add(s, x * one + 20_000 + 9000 * n, 5 * one + 30_000, 0, 0, H.MERCURY, liquid, spawn, 100_000)
	for n in range(4):
		L.add(s, (2 + n) * one + one / 2, 2 * one + one / 2, 1000 * (n - 2), 5000, H.WATER, liquid, spawn, 600_064)
	return s


static func compare_stale_substeps(failures: PackedStringArray) -> Dictionary:
	## Clause 10's whole-substep form: the stale pool is uploaded with its
	## 60 particles, then the device is stood where a twin over the first
	## of them stands (STALE_KEPT: 37, then none), so that the others stay
	## in the device's buffer past `live`, which is read back (the
	## premise), and two substeps are run by run_substeps beside the twin.
	## Every particle dispatch of a substep (the cell lists' count and
	## scatter, stages 2, 3b, 13, 13b, 14 and 15) must keep to the
	## particles under `live`: the state read back is the twin's. Returns
	## the runs compared, the twin's [run, skipped] of each, one after the
	## other, and whether the solver was released.
	var full := stale_pool()
	var words := LiquidConstants.PARTICLE_WORDS
	var gpu := LiquidGpuSolver.new()
	gpu.setup(full.width, full.height, L.props(), LiquidParityScenes.HAND_SEED)
	if not gpu.available():
		failures.append("the stale pool: the solver has no device after setup")
		return {"compared": 0, "counts": [], "released": true}
	var compared := 0
	var counts: Array[int] = []
	for kept in STALE_KEPT:
		var part := LiquidParity.copy_of(full)
		part.particles = full.particles.slice(0, kept * words)
		part.live = kept
		var twin := LiquidParity.twin_over(part, L.props(), LiquidParityScenes.HAND_SEED, 0)
		gpu.upload_state(LiquidParity.copy_of(full))
		LiquidParity.stand_at(gpu, twin)
		if LiquidParity.stale_words(gpu, kept, full.live) != full.particles.slice(kept * words):
			failures.append("the stale pool, %d of %d kept: the slots past `live` do not hold the pool's other particles: the shape has lost its premise" % [kept, full.live])
		twin.run_substeps(0, 2)
		gpu.run_substeps(0, 2)
		var difference := LiquidParity.compare(twin.state, gpu.download_state())
		compared += 1
		if difference != "equal":
			failures.append("the stale pool, %d of %d kept, two substeps: %s" % [kept, full.live, difference])
		counts.append_array(LiquidParity.counts_of(twin))
	gpu.cleanup()
	return {"compared": compared, "counts": counts, "released": not gpu.available()}


static func compare_dominant(failures: PackedStringArray) -> Dictionary:
	## Clause 11: each stage that reads a cell's dominant substance, run
	## alone on the dominant state (LiquidParticleStates.dominant_state),
	## whose `dominant` holds full words. The twin's class runs on the
	## state with the words held to the table's ids (dominant_held), which
	## is what the device's stages read through dominant_of, and its
	## result, with the full words put back, is compared with the device's
	## in every array and scalar. Returns the stages compared, the words of
	## the state that lie outside the table and whether the solver was
	## released.
	var raw := LiquidParticleStates.dominant_state()
	var outside := 0
	for c in range(raw.cell_count):
		if raw.dominant[c] < 0 or raw.dominant[c] >= raw.sub_cap:
			outside += 1
	var gpu := LiquidGpuSolver.new()
	gpu.setup(raw.width, raw.height, L.props(), LiquidParityScenes.HAND_SEED)
	if not gpu.available():
		failures.append("the dominant state: the solver has no device after setup")
		return {"compared": 0, "outside": outside, "released": true}
	var compared := 0
	for stage in LiquidParticleStates.DOMINANT_STAGES:
		var twin := LiquidParticleStates.dominant_held(raw, 0, raw.sub_cap - 1)
		LiquidParticleStates.run_twin(twin, stage, 0, 0, LiquidParityScenes.HAND_SEED)
		twin.dominant = raw.dominant.duplicate()
		gpu.upload_state(LiquidParity.copy_of(raw))
		gpu.run_stage(stage)
		var difference := LiquidParity.compare(twin, gpu.download_state())
		compared += 1
		if difference != "equal":
			failures.append("the dominant state, stage %s: %s" % [stage, difference])
	gpu.cleanup()
	return {"compared": compared, "outside": outside, "released": not gpu.available()}


static func compare_stages(gpu: LiquidGpuSolver, input: LiquidState, label: String, failures: PackedStringArray) -> int:
	## Clause 1 on one input: the twin's stage on a copy, the GPU's on the
	## upload, compared after every stage the solver has; a difference is
	## appended as "label, stage name: the first difference" and the
	## twin's state uploaded again. Returns the stages compared.
	var count := LiquidDispatchPlan.SUBSTEP_STAGES.size()
	var stages := LiquidParityScenes.twin_stages()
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


static func compare_jacobi_counts(gpu: LiquidGpuSolver, input: LiquidState, label: String, failures: PackedStringArray) -> int:
	## Clause 8 on one input: on the solve's own input, the state after
	## the twin's stages 1 to 7, the pressure solve at each count of
	## JACOBI_COUNTS run twice in a row, the twin's (LiqJacobi.run(s, n))
	## on a copy and the GPU's (run_jacobi(n)) on the upload, compared in
	## every array, p and p_next among them. Returns the comparisons made.
	var base := LiquidParity.copy_of(input)
	LiquidParityScenes.run_twin_stages(base, SEEN_AFTER)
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


static func compare_flag_states(failures: PackedStringArray) -> Dictionary:
	## Clause 8 on its two states typed by hand
	## (LiquidParityScenes.alternating_pair and scratch_column; the
	## settling plan's Task 16c, remedy A): the pressure solve alone at
	## each count of FLAG_COUNTS from the state as laid, the twin's
	## (LiqJacobi.run(s, n)) on a copy and the GPU's (run_jacobi(n)) on the
	## upload, compared in every array, changed among them. And the
	## premise, on the twin: after each count the flag's word is
	## FLAG_WORDS' of the state (the pair's 1, 0, 1, 0, the column's 0 at
	## every count; tests/unit/test_liquid_pressure.gd derives both) and p
	## the field FLAG_FIELDS says, the start's or
	## the pair's swapped field, so that a count at which the device's
	## flag differs from the twin's is a count the state shows. One solver
	## a state. Returns the comparisons made, the premises that fail and
	## whether every solver was released.
	var compared := 0
	var gaps := PackedStringArray()
	var released := true
	for state_name: String in FLAG_WORDS:
		var laid: LiquidState = LiquidParityScenes.alternating_pair() if state_name == "alternating_pair" else LiquidParityScenes.scratch_column()
		var gpu := LiquidGpuSolver.new()
		gpu.setup(laid.width, laid.height, L.props(), LiquidParityScenes.HAND_SEED)
		if not gpu.available():
			failures.append("%s: the solver has no device after setup" % state_name)
			continue
		var words: Array = FLAG_WORDS[state_name]
		var fields: Array = FLAG_FIELDS[state_name]
		for k in range(FLAG_COUNTS.size()):
			var n := FLAG_COUNTS[k]
			var twin := LiquidParity.copy_of(laid)
			gpu.upload_state(twin)
			LiqJacobi.run(twin, n)
			gpu.run_jacobi(n)
			var difference := LiquidParity.compare(twin, gpu.download_state())
			compared += 1
			if difference != "equal":
				failures.append("%s, the solve at %d sweeps, once: %s" % [state_name, n, difference])
			var want_field: Dictionary = fields[k]
			if twin.changed[twin.flag] != int(words[k]) or twin.p != _field(twin.cell_count, want_field):
				gaps.append("%s at %d sweeps: the twin's flag %d (expected %d), p %s (expected %s)" % [
					state_name, n, twin.changed[twin.flag], int(words[k]), str(twin.p), str(want_field)])
		gpu.cleanup()
		released = released and not gpu.available()
	return {"compared": compared, "gaps": gaps, "released": released}


static func _field(cells: int, words: Dictionary) -> PackedInt32Array:
	## A pressure field of `cells` words, 0 but where `words` gives one.
	var field := PackedInt32Array()
	field.resize(cells)
	for c: int in words:
		field[c] = int(words[c])
	return field


static func step_of(line: String) -> String:
	## The step a difference's line names: its text between its first ", "
	## and the first ": " after it ("golden_tick_5, stage liq_clear:
	## cell_sub_condensed[364]: ..." names "stage liq_clear"); from the
	## line's start when it holds no ", ", and to its end when no ": "
	## follows.
	var from := line.find(", ")
	var start := from + 2 if from >= 0 else 0
	var to := line.find(": ", start)
	return line.substr(start) if to < 0 else line.substr(start, to - start)


static func by_step(lines: PackedStringArray) -> String:
	## The differences tallied by step (step_of), every step with its count
	## in the order the steps first occur; "none" when there is none.
	var counts := {}
	for line in lines:
		var key := step_of(line)
		counts[key] = int(counts.get(key, 0)) + 1
	var parts := PackedStringArray()
	for key: String in counts:
		parts.append("%s = %d" % [key, counts[key]])
	return "none" if parts.is_empty() else "; ".join(parts)


static func settle_key(s: LiquidState, props: CellProps) -> String:
	## The solver a settle case runs on: one of its shape and its substance
	## table (a solver is set up for one of each; the state's table goes up
	## with the state).
	return "%dx%d %s %s" % [s.width, s.height, str(props.density_q), str(props.viscosity_q)]


static func settle_cases(scenes: Array[Dictionary]) -> Array[Dictionary]:
	## Clause 12's cases, {name, state, props} each: every state of
	## LiquidSettleStates as laid (its cell lists current), then every
	## scene's first input after the twin's stages 1 to 14 with the cell
	## lists rebuilt (LiqCellLists).
	var rows: Array[Dictionary] = []
	for row in LiquidSettleStates.cases():
		rows.append({"name": row["name"], "state": row["state"], "props": row["props"]})
	var through_advection := LiquidParityScenes.twin_stages().size() - 1
	for scene in scenes:
		var inputs: Array[LiquidState] = scene["inputs"]
		var e := LiquidParity.copy_of(inputs[0])
		LiquidParityScenes.run_twin_stages(e, through_advection)
		LiqCellLists.run(e)
		rows.append({"name": "scene %s after stage 14" % scene["name"], "state": e, "props": scene["props"]})
	return rows


static func settle_run(gpu: LiquidGpuSolver, s: LiquidState, stage: String, stale: bool) -> Dictionary:
	## One device run of clause 12: the state up (over a filler first when
	## `stale`), the stage, the state down; {"state" (null when the device
	## handed none back), "ms": the stage's wall time, "premise": the
	## filler's slots past `live` as they were after the upload ("" when
	## they were or the run is not stale), "after": the same after the
	## run}.
	var words := LiquidConstants.PARTICLE_WORDS
	var capacity := LiquidGpuFrame.capacity_of(s.width, s.height)
	var filler := LiquidParity.stale_fill(s, STALE_SEED)
	var premise := ""
	if stale:
		gpu.upload_state(filler)
	gpu.upload_state(LiquidParity.copy_of(s))
	if stale and LiquidParity.stale_words(gpu, s.live, capacity) != filler.particles.slice(s.live * words):
		premise = "the slots past `live` do not hold the filler's words after the case went up: the shape has lost its premise"
	var start := Time.get_ticks_usec()
	gpu.run_stage(stage)
	var spent := Time.get_ticks_usec() - start
	var back := gpu.download_state()
	var after := ""
	if stale and LiquidParity.stale_words(gpu, s.live, capacity) != filler.particles.slice(s.live * words):
		after = "the slots past `live` do not hold the filler's words after the stage"
	return {"state": back, "ms": spent / 1000.0, "premise": premise, "after": after}


static func settle_orders_of(gpu: LiquidGpuSolver, live: int) -> PackedInt32Array:
	## The order words the device holds for the slots under `live`
	## (SETTLE_ORDER_WORDS a slot), read from the buffer settle_orders
	## itself (it is no state: no download carries it). Empty when the
	## device fails the read or the frame has no such buffer.
	var frame: LiquidGpuFrame = gpu.get(LiquidParity.SOLVER_FRAME)
	var count := live * LiquidConstants.SETTLE_ORDER_WORDS
	if count == 0:
		return PackedInt32Array()
	return frame.read(SETTLE_ORDERS, count)


static func stale_orders(s: LiquidState) -> PackedInt32Array:
	## Rubbish for every word of the device's order buffer, the slots under
	## `live` and past it to the capacity (Task F9's context, item 1; the
	## twin's phase_stale_orders_change_nothing writes the same): word k
	## holds 1 + (k * 7919 + 13) % 250, 1 to 250 and never 0, so every slot
	## holds op bits no plan wrote (crossings, shares, holders, payers), an
	## amount, an energy, two solute parts and a gain.
	var words := PackedInt32Array()
	words.resize(LiquidConstants.SETTLE_ORDER_WORDS * LiquidGpuFrame.capacity_of(s.width, s.height))
	for k in range(words.size()):
		words[k] = 1 + (k * 7919 + 13) % 250
	return words


static func write_stale_orders(gpu: LiquidGpuSolver, s: LiquidState) -> String:
	## Writes stale_orders(s) into the device's order buffer and reads it
	## back whole: "" when every word is there, else what the read found
	## (the case's premise: a plan that met clear words would prove
	## nothing).
	var frame: LiquidGpuFrame = gpu.get(LiquidParity.SOLVER_FRAME)
	var words := stale_orders(s)
	if not frame.write(SETTLE_ORDERS, words):
		return "the write of the stale order words was refused"
	var back := frame.read(SETTLE_ORDERS, words.size())
	if back != words:
		return "the order buffer does not hold the stale words after the write (%d words read of %d)" % [back.size(), words.size()]
	return ""


static func orders_difference(twin: LiquidState, device: PackedInt32Array) -> String:
	## "equal" when the device's order words of the slots under live are
	## the twin plan's: the op word's low eight bits (LiqSettleOrders'
	## bits; the device's op word holds the pair's class index at bits 8
	## to 15 and its mark of a particle that takes no part at bit 16,
	## LiquidSettleConstants' OP_CLASS_SHIFT and OP_OUT, which no twin word
	## holds) and the five words beside it whole; else the first that
	## differs.
	var per := LiquidConstants.SETTLE_ORDER_WORDS
	if device.size() != twin.live * per:
		return "the device handed %d order words for %d" % [device.size(), twin.live * per]
	for i in range(twin.live):
		for w in range(per):
			var want := twin.settle_orders[i * per + w]
			var got := device[i * per + w]
			if w == LiqSettleOrders.OP:
				got = got & OP_FLAGS
			if got != want:
				return "slot %d, word %d: twin %d, gpu %d (the device's whole word %d)" % [i, w, want, got, device[i * per + w]]
	return "equal"


static func plan_counts(s: LiquidState, phase: int, counts: Dictionary) -> LiquidState:
	## The twin's plans of one phase on a copy of s, pair by pair in the
	## walk's order (LiqSettle.run_phase's first half: the orders cleared,
	## then LiqSettlePlan over LiqSettle.pairs_walked), with decision 5's
	## tally summed into `counts` (steps_most its greatest) and the pair
	## counts of FLAT_COUNTS read off each pair's plan and its order words.
	## Returns the copy, its orders as the plans left them.
	var c := LiquidParity.copy_of(s)
	c.settle_orders.fill(0)
	var horizontal := phase < LiqSettle.VERTICAL_FROM
	var axis := LiquidConstants.W_VEL_X if horizontal else LiquidConstants.W_VEL_Y
	var pairs := LiqSettle.pairs_walked(c, phase, 0)
	var tally := LiqSettleTally.new()
	for at in range(0, pairs.size(), 2):
		var made_before := tally.exchanges_made
		var plan := LiqSettlePlan.new(c, pairs[at], pairs[at + 1], horizontal, tally)
		plan.run()
		if plan.pair == null:
			continue
		var part := PackedInt32Array()
		var sediment := false
		for side in range(2):
			for i in plan.members[side]:
				if plan.pair.takes_part(i):
					if not part.has(plan.pair.class_at(i)):
						part.append(plan.pair.class_at(i))
					sediment = sediment or c.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_SEDIMENT
		if part.size() == 3:
			counts["pairs of 3 classes"] += 1
		if part.size() >= 4:
			counts["pairs of 4 classes or more"] += 1
		if tally.exchanges_made - made_before >= 2:
			counts["plans with two exchanges made"] += 1
			if plan.pair.sink != null:
				counts["paced plans with two exchanges made"] += 1
		if plan.pair.loud and sediment:
			counts["loud pairs with sediment taking part"] += 1
		for side in range(2):
			for i in plan.members[side]:
				var op := LiqSettleOrders.op(c, i)
				var ordered := op & (LiqSettleOrders.CROSS | LiqSettleOrders.GIVE | LiqSettleOrders.RECV)
				if (op & LiqSettleOrders.HOLDER) != 0 and ordered != 0:
					counts["holders with an order"] += 1
				if (op & LiqSettleOrders.GIVE) != 0 and (op & LiqSettleOrders.PAY) != 0 and (op & LiqSettleOrders.CROSS) == 0:
					counts["due holders that gave the share and pay"] += 1
				if (op & LiqSettleOrders.RECV) != 0 and plan.pair.loud:
					# A share's receiver stands in the cell the delivery gives
					# into, a change's taker in the cell it gives from.
					var a_to_b := (side == 1) != ((op & LiqSettleOrders.SEAT) == 0)
					var v := c.particle(i, axis)
					if (a_to_b and v <= -LiquidConstants.QUIET_SPEED_Q) or (not a_to_b and v >= LiquidConstants.QUIET_SPEED_Q):
						counts["receivers or takers moving against the way"] += 1
	for key: String in TALLY_COUNTS:
		var value: int = tally.get(key)
		if key == "steps_most":
			counts[key] = maxi(int(counts[key]), value)
		else:
			counts[key] += value
	return c


static func settle_compile_ms(file: String) -> float:
	## The compile time of a stage file on a local device of its own: the
	## file's text through LiquidShaders.compile_stage and its pipeline;
	## -1 when the device cannot be made or the stage does not compile.
	var rd := RenderingServer.create_local_rendering_device()
	if rd == null:
		return -1.0
	var start := Time.get_ticks_usec()
	var text := FileAccess.get_file_as_string("res://src/shaders/liquids/%s.glsl" % file)
	var spent := -1.0
	if text != "":
		var shader := LiquidShaders.compile_stage(rd, file, text)
		if shader.is_valid():
			var pipeline := rd.compute_pipeline_create(shader)
			spent = (Time.get_ticks_usec() - start) / 1000.0
			if pipeline.is_valid():
				rd.free_rid(pipeline)
			rd.free_rid(shader)
	rd.free()
	return spent


static func clear_paths(s: LiquidState, phase: int, paths: Dictionary) -> void:
	## Adds to `paths` the listed slots of s (the cell lists current) that
	## the plan of `phase` clears without planning them, by the path it
	## takes (Task F9's review, Important 1): "no pair", a cell the phase
	## pairs with nothing (the first column or row when the phase pairs
	## the odd ones, the last when it has no partner; liq_settle_plan's
	## invocation); "obstacle", a pair with an obstacle; "no live", a pair
	## of open cells neither of which holds a live particle (S2's skip,
	## LiqSettle.pair_runs false; plan_pair's early returns). The pairing
	## is LiqSettle.pairs_of's.
	var horizontal := phase < LiqSettle.VERTICAL_FROM
	var parity := phase & 1
	var step := 1 if horizontal else s.width
	for cell in range(s.width * s.height):
		var held := s.cell_start[cell + 1] - s.cell_start[cell]
		if held == 0:
			continue
		var at := cell % s.width if horizontal else cell / s.width
		var span := s.width if horizontal else s.height
		var a := -1
		if (at & 1) == parity and at + 1 < span:
			a = cell
		elif (at & 1) != parity and at >= 1:
			a = cell - step
		var path := ""
		if a < 0:
			path = "no pair"
		elif s.obstacle[a] == 1 or s.obstacle[a + step] == 1:
			path = "obstacle"
		elif not LiqSettle.pair_runs(s, a, a + step):
			path = "no live"
		if path != "":
			paths[path] = int(paths.get(path, 0)) + held


static func compare_settle(scenes: Array[Dictionary], failures: PackedStringArray) -> Dictionary:
	## Clause 12: the flat settle law's stages alone against the twin on
	## every settle state and every scene after stage 14: each phase's
	## plan (its order words) and its apply (the state), each phase whole
	## and the stage whole, the last two again over stale slots; the
	## twin's counts (FLAT_COUNTS) over the phases' plans. Returns the
	## runs compared ("compared": a phase's plan and apply are one run,
	## and the stale runs are "stale"), the counts expected of each, the
	## counts at 0 ("unmet"), whether exchange_tries_tie was compared,
	## whether every solver was released and the line the message carries
	## (the counts, the wall time, the compile times and the slowest
	## states' times).
	var start := Time.get_ticks_msec()
	var cases := settle_cases(scenes)
	var counts := {}
	for key: String in FLAT_COUNTS:
		counts[key] = 0
	var unknown := PackedStringArray()
	for stage in flat_stages():
		if LiquidDispatchPlan.dispatches_of(stage).is_empty():
			unknown.append(stage)
	if not unknown.is_empty():
		failures.append("the stages %s are unknown to the dispatch plan (dispatches_of gives none): nothing of clause 12 ran on the device" % str(unknown))
	var compile_ms: Array[float] = [settle_compile_ms(SETTLE_PLAN_FILE), settle_compile_ms(SETTLE_APPLY_FILE)]
	var solvers := {}
	var released := true
	var compared := 0
	var stale_checks := 0
	var stale_orders_checks := 0
	var paths := {"no pair": 0, "obstacle": 0, "no live": 0}
	var tie := false
	var times := {}
	var runs := {}
	var slowest_ms := 0.0
	var slowest := ""
	for row in cases:
		var case_name: String = row["name"]
		var s: LiquidState = row["state"]
		var props: CellProps = row["props"]
		var planned: Array[LiquidState] = []
		for phase in range(LiqSettle.PHASES):
			planned.append(plan_counts(s, phase, counts))
		if not unknown.is_empty():
			continue
		var key := settle_key(s, props)
		if not solvers.has(key):
			var made := LiquidGpuSolver.new()
			made.setup(s.width, s.height, props, 0)
			solvers[key] = made
		var gpu: LiquidGpuSolver = solvers[key]
		if not gpu.available():
			failures.append("case %s: the solver has no device after setup" % case_name)
			continue
		tie = tie or case_name == "exchange_tries_tie"
		var spent := 0.0
		# A phase's plan and its apply: one upload, the order words read
		# between the two, and after the apply the state and the orders
		# cleared (the apply clears a slot's six words).
		for phase in range(LiqSettle.PHASES):
			var twin := LiquidParity.copy_of(s)
			LiqSettle.run_phase(twin, phase)
			gpu.upload_state(LiquidParity.copy_of(s))
			var plan_stage := "liq_settle_plan_%d" % phase
			var apply_stage := "liq_settle_apply_%d" % phase
			var begun := Time.get_ticks_usec()
			gpu.run_stage(plan_stage)
			var ms := (Time.get_ticks_usec() - begun) / 1000.0
			var orders := orders_difference(planned[phase], settle_orders_of(gpu, s.live))
			if orders != "equal":
				failures.append("case %s, stage %s, the order words: %s" % [case_name, plan_stage, orders])
			begun = Time.get_ticks_usec()
			gpu.run_stage(apply_stage)
			ms += (Time.get_ticks_usec() - begun) / 1000.0
			var back := gpu.download_state()
			compared += 1
			if back == null:
				failures.append("case %s, stage %s: the device handed no state back" % [case_name, apply_stage])
			else:
				var difference := LiquidParity.compare(twin, back)
				if difference != "equal":
					failures.append("case %s, stage %s: %s" % [case_name, apply_stage, difference])
			var left := settle_orders_of(gpu, s.live)
			if left.size() != s.live * LiquidConstants.SETTLE_ORDER_WORDS or left.count(0) != left.size():
				failures.append("case %s, stage %s: the apply left %d of the %d order words of the slots under `live` not 0 (or the read failed: %d words)" % [
					case_name, apply_stage, left.size() - left.count(0), s.live * LiquidConstants.SETTLE_ORDER_WORDS, left.size()])
			spent += ms
			if TIMED_STATES.has(case_name):
				var listed: PackedStringArray = runs.get(case_name, PackedStringArray())
				listed.append("%s and %s %.1f ms" % [plan_stage, apply_stage, ms])
				runs[case_name] = listed
			if ms > slowest_ms:
				slowest_ms = ms
				slowest = "%s, %s and %s" % [case_name, plan_stage, apply_stage]
			# The same over stale order words (Task F9's context, item 1): rubbish in every word of the order buffer
			# before the plan; the twin's run_phase clears its array, so its plans and its state are the clean run's.
			# The slots the plan clears without planning them are counted by its path (each count must be above 0).
			clear_paths(s, phase, paths)
			gpu.upload_state(LiquidParity.copy_of(s))
			var premise := write_stale_orders(gpu, s)
			if premise != "":
				failures.append("case %s, phase %d over stale order words: %s" % [case_name, phase, premise])
			gpu.run_stage(plan_stage)
			var stale_plan := orders_difference(planned[phase], settle_orders_of(gpu, s.live))
			if stale_plan != "equal":
				failures.append("case %s, stage %s over stale order words, the order words: %s" % [case_name, plan_stage, stale_plan])
			gpu.run_stage(apply_stage)
			var stale_back := gpu.download_state()
			stale_orders_checks += 1
			if stale_back == null:
				failures.append("case %s, stage %s over stale order words: the device handed no state back" % [case_name, apply_stage])
			else:
				var stale_difference := LiquidParity.compare(twin, stale_back)
				if stale_difference != "equal":
					failures.append("case %s, stage %s over stale order words: %s" % [case_name, apply_stage, stale_difference])
			var stale_left := settle_orders_of(gpu, s.live)
			if stale_left.size() != s.live * LiquidConstants.SETTLE_ORDER_WORDS or stale_left.count(0) != stale_left.size():
				failures.append("case %s, stage %s over stale order words: %d of the %d order words of the slots under `live` left not 0 (or the read failed: %d words)" % [
					case_name, apply_stage, stale_left.size() - stale_left.count(0), s.live * LiquidConstants.SETTLE_ORDER_WORDS, stale_left.size()])
			# The words past `live` keep the rubbish (no stage reads them in a phase): the buffer is cleared whole again, so that
			# the clean runs after this one start from clear words as before.
			var zeros := PackedInt32Array()
			zeros.resize(LiquidConstants.SETTLE_ORDER_WORDS * LiquidGpuFrame.capacity_of(s.width, s.height))
			var frame: LiquidGpuFrame = gpu.get(LiquidParity.SOLVER_FRAME)
			if not frame.write(SETTLE_ORDERS, zeros):
				failures.append("case %s, phase %d: the order buffer could not be cleared after the stale run" % [case_name, phase])
		# A phase whole (the cell lists, the plan, the apply) and the stage
		# whole, each plainly and over stale slots.
		for stage in whole_stages():
			var twin := LiquidParity.copy_of(s)
			if stage == SETTLE_FLAT:
				LiqSettle.run(twin)
			else:
				LiqCellLists.run(twin)
				LiqSettle.run_phase(twin, int(stage.substr(stage.length() - 1)))
			for stale: bool in [false, true]:
				var got := settle_run(gpu, s, stage, stale)
				var label := " over stale slots" if stale else ""
				if stale:
					stale_checks += 1
				else:
					compared += 1
				var state: LiquidState = got["state"]
				if state == null:
					failures.append("case %s, stage %s%s: the device handed no state back" % [case_name, stage, label])
				else:
					var difference := LiquidParity.compare(twin, state)
					if difference != "equal":
						failures.append("case %s, stage %s%s: %s" % [case_name, stage, label, difference])
				for premise: String in [got["premise"], got["after"]]:
					if premise != "":
						failures.append("case %s, stage %s%s: %s" % [case_name, stage, label, premise])
				var ms: float = got["ms"]
				spent += ms
				if TIMED_STATES.has(case_name):
					var listed: PackedStringArray = runs.get(case_name, PackedStringArray())
					listed.append("%s%s %.1f ms" % [stage, label, ms])
					runs[case_name] = listed
				if ms > slowest_ms:
					slowest_ms = ms
					slowest = "%s, %s%s" % [case_name, stage, label]
		times[case_name] = spent
	for key: String in solvers:
		var gpu: LiquidGpuSolver = solvers[key]
		gpu.cleanup()
		released = released and not gpu.available()
	var unmet := PackedStringArray()
	var shown := PackedStringArray()
	for key: String in FLAT_COUNTS:
		shown.append("%s %d" % [key, int(counts[key])])
		if int(counts[key]) == 0:
			unmet.append(key)
	var named := PackedStringArray()
	for case_name: String in TIMED_STATES:
		var listed: PackedStringArray = runs.get(case_name, PackedStringArray())
		named.append("%s %.1f ms over its runs (%s)" % [case_name, float(times.get(case_name, -1.0)), ", ".join(listed)])
	var per_case := LiqSettle.PHASES + whole_stages().size()
	var line := ("clause 12 compared %d settle cases (%d states and scenes, of them %d of the fixture, on %d solvers; %d runs, %d over stale slots, %d phases over stale order words, "
		+ "the slots there the plan clears unplanned by its path: in no pair %d, in a pair with an obstacle %d, in a pair of no live particle %d) in %d ms; "
		+ "%s compiled in %.1f ms and %s in %.1f ms; the twin's counts over the phases' plans: %s; %s; the slowest run %s, %.1f ms") % [
		0 if per_case == 0 else compared / per_case, cases.size(), LiquidSettleStates.cases().size(), solvers.size(), compared, stale_checks,
		stale_orders_checks, int(paths["no pair"]), int(paths["obstacle"]), int(paths["no live"]), Time.get_ticks_msec() - start, SETTLE_PLAN_FILE, compile_ms[0], SETTLE_APPLY_FILE, compile_ms[1], ", ".join(shown), "; ".join(named),
		slowest, slowest_ms]
	print("liquid_parity_stages: " + line)
	return {"compared": compared, "stale": stale_checks, "expected": cases.size() * per_case, "expected_stale": cases.size() * whole_stages().size(),
		"stale_orders": stale_orders_checks, "expected_stale_orders": cases.size() * LiqSettle.PHASES, "paths": paths,
		"cases": cases.size(), "fixture": LiquidSettleStates.cases().size(), "unmet": unmet, "tie": tie, "released": released, "line": line}


static func flat_stages() -> PackedStringArray:
	## Every name clause 12 runs: each phase's plan and apply, each phase
	## whole, the stage whole.
	var names := PackedStringArray()
	for phase in range(LiqSettle.PHASES):
		names.append_array(["liq_settle_plan_%d" % phase, "liq_settle_apply_%d" % phase])
	names.append_array(whole_stages())
	return names


static func whole_stages() -> PackedStringArray:
	## Each phase whole by its name (liq_settle_flat_<phase>) and the stage
	## whole (SETTLE_FLAT).
	var names := PackedStringArray()
	for phase in range(LiqSettle.PHASES):
		names.append("liq_settle_flat_%d" % phase)
	names.append(SETTLE_FLAT)
	return names


static func check(prepared: Dictionary) -> Dictionary:
	## The clauses against what prepare built. The result carries,
	## beside the name, the verdict and the message the runner prints
	## (which counts the differences by step, by_step, and lists the first
	## of them), every difference found, under "differences", for a tool
	## that looks for one of them.
	var failures := PackedStringArray()
	var scenes: Array[Dictionary] = prepared["scenes"]
	var seen: Dictionary = prepared["seen"]
	var cases: Array[Dictionary] = prepared["cases"]
	var met: Dictionary = prepared["met"]
	var met_on_inputs: Dictionary = prepared["met_on_inputs"]
	var count := LiquidDispatchPlan.SUBSTEP_STAGES.size()
	var listed := LiquidParityScenes.stage_names(LiquidParityScenes.twin_stages().size()) == LiquidDispatchPlan.SUBSTEP_STAGES and count > 0
	var unseen := PackedStringArray()
	for what in MUST_SEE:
		if int(seen.get(what, 0)) == 0:
			unseen.append(what)
	for what: String in SEEN_AT_LEAST:
		if int(seen.get(what, 0)) < int(SEEN_AT_LEAST[what]):
			unseen.append("%s (%d of at least %d)" % [what, int(seen.get(what, 0)), int(SEEN_AT_LEAST[what])])
	var unmet := PackedStringArray()
	var met_twice := 0
	for what in LiquidParticleStates.MUST_SEE:
		if int(met.get(what, 0)) == 0:
			unmet.append(what)
		if int(met_on_inputs.get(what, 0)) > 0:
			met_twice += 1
	var scene_gaps := LiquidParityScenes.faults(scenes)
	var drivers := PackedStringArray()
	for scene in scenes:
		var driver: String = scene["driver"]
		if driver != "equal":
			drivers.append("%s: %s" % [scene["name"], driver])

	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var stage_checks := 0
	var count_checks := 0
	var released := true
	var lists := {}
	var crowded_live := 0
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
		if scene_name == "crowded" or scene_name == "one_cell":
			lists[scene_name] = compare_lists(gpu, first, scene_name, failures)
		if scene_name == "crowded":
			crowded_live = first.live
		if COUNT_STATES.has(scene_name):
			count_checks += compare_jacobi_counts(gpu, first, scene_name, failures)
		gpu.cleanup()
		released = released and not gpu.available()

	# 8, its two states typed by hand: the solve alone, the changed flag over the whole solve.
	var flagged := compare_flag_states(failures)
	var flag_checks: int = flagged["compared"]
	var flag_gaps: PackedStringArray = flagged["gaps"]
	var flags_released: bool = flagged["released"]
	released = released and flags_released

	# 9: each of stages 8 to 11 alone on the states at the edges.
	var edges := compare_edges(failures)
	var edge_checks: int = edges["compared"]
	var edge_gaps: PackedStringArray = edges["gaps"]
	var edges_released: bool = edges["released"]
	released = released and edges_released

	# 10: each particle stage alone on the states laid for it.
	var alone := compare_cases(cases, failures)
	var case_checks: int = alone["compared"]
	var stale_checks: int = alone["stale"]
	var case_gaps: PackedStringArray = alone["gaps"]
	var cases_released: bool = alone["released"]
	released = released and cases_released
	var spigot_cases := 0
	for row in cases:
		if row["stage"] == LiquidParticleStates.SPIGOT:
			spigot_cases += 1
	# 10, the whole-substep form: two substeps over slots that look alive past `live`.
	var whole := compare_stale_substeps(failures)
	var whole_checks: int = whole["compared"]
	var whole_counts: Array = whole["counts"]
	var whole_released: bool = whole["released"]
	released = released and whole_released

	# 11: each reader of a cell's dominant substance alone on a state whose words lie outside the table.
	var held := compare_dominant(failures)
	var dominant_checks: int = held["compared"]
	var dominant_outside: int = held["outside"]
	var dominant_released: bool = held["released"]
	released = released and dominant_released
	# 12: the flat settle law's stages alone, a phase's plan and apply, a phase whole and the stage whole, on the settle states and on the scenes after stage 14.
	var settled := compare_settle(scenes, failures)
	var settle_checks: int = settled["compared"]
	var settle_stale: int = settled["stale"]
	var settle_expected: int = settled["expected"]
	var settle_expected_stale: int = settled["expected_stale"]
	var settle_stale_orders: int = settled["stale_orders"]
	var settle_expected_stale_orders: int = settled["expected_stale_orders"]
	var settle_case_count: int = settled["cases"]
	var settle_fixture: int = settled["fixture"]
	var settle_paths: Dictionary = settled["paths"]
	var settle_paths_met := settle_paths.values().all(func(n: int) -> bool: return n > 0)
	var settle_unmet: PackedStringArray = settled["unmet"]
	var settle_tie: bool = settled["tie"]
	var settle_released: bool = settled["released"]
	var settle_line: String = settled["line"]
	released = released and settle_released
	var logged := counter.logged()
	OS.remove_logger(counter)

	var crowded: Dictionary = lists.get("crowded", {})
	var one_cell: Dictionary = lists.get("one_cell", {})
	var long_runs := (int(crowded.get("longest", 0)) > 2 * LiquidConstants.MERGE_ABOVE and crowded_live == LiquidGpuFrame.capacity_of(5, 5)
		and int(one_cell.get("longest", 0)) == LiquidGpuFrame.capacity_of(3, 3))
	var ok := (failures.is_empty() and listed and unseen.is_empty() and scene_gaps.is_empty() and drivers.is_empty() and logged.is_empty()
		and released and long_runs and stage_checks == count * scenes.size() and stage_checks > 0
		and count_checks == JACOBI_COUNTS.size() * COUNT_STATES.size()
		and flag_checks == FLAG_COUNTS.size() * FLAG_WORDS.size() and flag_gaps.is_empty()
		and edge_checks == LiquidEdgeStates.cases().size() and edge_checks > 0 and edge_gaps.is_empty()
		and case_checks == cases.size() and case_checks > 0 and case_gaps.is_empty() and unmet.is_empty()
		and stale_checks == cases.size() - spigot_cases and stale_checks > 0 and spigot_cases > 0
		and whole_checks == STALE_KEPT.size() and whole_counts == [2, 0, 1, 1]
		and dominant_checks == LiquidParticleStates.DOMINANT_STAGES.size() and dominant_checks > 0 and dominant_outside > 0
		and settle_checks == settle_expected and settle_checks > 0 and settle_stale == settle_expected_stale and settle_stale > 0
		and settle_stale_orders == settle_expected_stale_orders and settle_stale_orders > 0 and settle_paths_met
		and settle_case_count > settle_fixture and settle_fixture > 0 and settle_unmet.is_empty() and settle_tie)
	var shown := failures.slice(0, LISTED)
	var msg := ("expected the solver's stages %s to be the twin's in the driver's order, every scene to show what it was chosen for, "
		+ "the twin's stage list to give the driver's states, every branch stages 1 to 12 have to be met, no difference after any of the %d "
		+ "stages of the %d states, the scatter to give the twin's runs in some order and the sort the twin's lists on runs of more than %d "
		+ "particles and of the capacity's %d, the solve at the sweep counts %s twice in a row to equal the twin's on %s, the solve at %s once "
		+ "to equal the twin's on %s with the twin's flag and p as laid down, each of stages 8 to "
		+ "11 and 13 to 15, the spigot's stage and a whole substep alone to equal the twin's on the %d states at the edges, each standing at its edge, each of stages 13 to 15 and the spigot's "
		+ "alone to equal its twin class on the %d states laid for them with every one of their %d branches met, each of stages 13 to 15 to leave the state alone over the case's stale slots and the spigot's to append the twin's particles over slots that hold words, "
		+ "two substeps over the stale pool's particles past `live` to leave the twin's state with %s of its 60 kept, the twin's [run, skipped] [2, 0] and then [1, 1], "
		+ "each of the %d stages that read a cell's dominant substance to equal its twin class, the words held to the table, on a state whose words lie outside it, "
		+ "the flat settle law's stages to equal the twin's on every settle state (more cases than the fixture's, none of them skipped) and every scene after stage 14: each phase's plan in its order words and its apply in the state with every order word cleared, each phase whole and the stage whole, the last two again over slots that hold words past `live`, each phase's plan and apply again over order words that are not 0 with slots under each of the plan's three paths that clear without planning (in no pair, in a pair with an obstacle, in a pair of no live particle), every count of the twin's plans above 0, exchange_tries_tie among the states, nothing logged and every "
		+ "solver released; got the twin's stages listed %s, scene gaps %s, driver %s, not met %s, %d difference(s) (by step: %s)%s%s, %d stage "
		+ "comparisons, %d solves at other counts, %d solves on the two typed states (premises not held %s), %d edge cases (off their edge or unchanged by the twin %s), %d particle-stage cases "
		+ "(wrongly changed or unchanged %s; branches not met on them %s; %d of the %d met on the states' first inputs as well; %d run again over stale slots, %d of the spigot's over slots that hold words), "
		+ "%d runs of two substeps over the stale pool, the twin's [run, skipped] %s, "
		+ "%d readers of the dominant substance on %d words outside the table, %s, counts at 0 %s, exchange_tries_tie compared %s, the cell "
		+ "lists %s, logged %s, released %s") % [
			str(LiquidDispatchPlan.SUBSTEP_STAGES), count, scenes.size(), 2 * LiquidConstants.MERGE_ABOVE,
			LiquidGpuFrame.capacity_of(3, 3), str(JACOBI_COUNTS), str(COUNT_STATES), str(FLAG_COUNTS), str(FLAG_WORDS.keys()),
			LiquidEdgeStates.cases().size(), cases.size(),
			LiquidParticleStates.MUST_SEE.size(), str(STALE_KEPT), LiquidParticleStates.DOMINANT_STAGES.size(),
			str(listed), str(scene_gaps), str(drivers), str(unseen),
			failures.size(), by_step(failures), "" if failures.is_empty() else ", the first: ", "; ".join(shown), stage_checks, count_checks,
			flag_checks, str(flag_gaps), edge_checks, str(edge_gaps), case_checks, str(case_gaps), str(unmet), met_twice, LiquidParticleStates.MUST_SEE.size(),
			stale_checks, spigot_cases, whole_checks, str(whole_counts), dominant_checks, dominant_outside, settle_line, str(settle_unmet), str(settle_tie), str(lists),
			str(logged.slice(0, LISTED)), str(released)]
	return {"name": TEST_NAME, "pass": ok, "msg": msg, "differences": failures}
