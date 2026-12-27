class_name TestLiquidParityTick
extends RefCounted
## Integration test, windowed (liquids design 2026-11-02, sections 6.1,
## 6.4, 6.7, 8 and 9: P5, T8; exact S6; plan Task 20): the GPU solver's
## substeps against the twin's, word for word. LiquidGpuSolver.
## run_substeps must be LiquidTwinSolver.run_substeps for every call
## pattern, one call of twelve substeps, six of two (the game's frame) and
## twelve of one, whether or not the verdict is read between the calls:
## every array and scalar of the state, the verdict, the live count the
## solver holds with nothing read back, and the counts of substeps run
## and skipped. Headless there is no device and the test is skipped with a
## counted SKIP line (LiquidParity.device_or_skip), never a silent pass.
##
## From settling amendment 3's Task F6 (2026-12-26; ruling R401) to its
## Task F9 this test was expected unequal wherever the settle stage acts
## in a substep: the twin's settle stage was the flat law and the
## device's the first law's liq_settle.glsl. Since Task F9 the device's
## substep runs the flat law (liq_settle_flat), and the test holds it to
## the twin's again.
## No hash and no figure of any scene is pinned: every comparison is with
## the twin driven beside the device, but for the fixed point, which reads
## the device's state against the state it was given, the skip's
## exactness, which reads the device's hash with the skip on against its
## hash with the skip off, and the density's edge, whose three states are
## held to the figures that make them the edge (clause 9). Each stage
## alone is test_liquid_parity_stages.gd's; the driver's rules on fixtures
## with counts known by hand and the faults are test_liquid_gpu_driver.
## gd's.
##
## The states are LiquidParityScenes' (its header lists them): eight
## scenes at a hash point, each with its twin as it stands there, tick,
## verdict and wake (three of them with the spigot on, two asleep at
## rest, one asleep and woken by the tick's paint, which its first
## substep brings to its fixed point), five states laid by hand with a
## fresh twin over each (their changed words are stale draws), and the
## sandbox-sized state.
## The device is put where a twin stands by LiquidParity.stand_at and a
## copy of the twin (LiquidParity.twin_copy) is driven beside it. The
## boundary is plan Task 21's: the twin's own apply brought each scene to
## its hash point, and the state is uploaded from there.
##
## The clauses (check), each an equality, the message naming the state,
## the step and the first differing word:
## 1. A substep run stage by stage, on every state: the spigot's stage
##    when the spigot is on (run_stage), then the twenty stages one by
##    one, then the driver's turn, each of the three steps compared with
##    the twin's (LiqSpigot at the twin's tick, the twin's stages, the
##    verdict read and the flag turned); after the turn the device's
##    verdict is the twin's and it has counted one substep run. After the
##    spigot's stage the solver's live count, with nothing read back, is
##    the twin's.
## 2. The tick substep by substep, on every state: twelve calls of one
##    substep, the whole state compared after each, with the verdict and
##    the counts. The state read back between two calls tells the solver
##    the verdict, so here it is the CPU that skips a call once the pool
##    sleeps.
## 3. The call patterns, on every state: one call of twelve, six calls of
##    two and twelve calls of one with nothing read between the calls (the
##    device alone decides what is skipped within a call and in the calls
##    after it), then the last two again with the verdict read after each
##    call (read_verdict: the CPU skips the calls it knows asleep), each
##    against the twin driven by the same calls. At the end of a pattern
##    the solver's live count, before anything is read, the state, the
##    verdict and the growth of the two counts are the twin's.
## 4. Two substeps, in one call and in two calls with nothing between
##    them, on every state and on the sandbox's: a second substep that
##    did not run must be a difference in the particle words. The twin
##    says where it can be (prepare): a state tells when its particle
##    words after two substeps differ from those after one, and there a
##    device whose particle words are the first substep's is reported as
##    a second substep that did not run. Every state whose second substep
##    changes its particles or its pressure must tell by its particles (a
##    state that is not at rest moves a particle, now that stage 14
##    exists); the states that cannot tell are named in the message with
##    why: the two at rest, whose twin sleeps through both substeps; the
##    pool laid on mercury, which the first substep brings to its fixed
##    point, so that the second runs and changes no particle and no
##    pressure; and the empty state, which holds no particle.
## 5. At rest, on the two scenes asleep at their hash point (both are
##    16x12 cauldrons):
##    (a) the fixed point: with the skip off the device runs the twelve
##        substeps and hands back the particles and the pressure it was
##        given, word for word, both changed words clear and the flag
##        where it was (design 6.3, 6.4): 12 run, none skipped;
##    (b) the same mask again wakes nothing: set_obstacles with the mask
##        the solver holds, then a call of twelve: none run, 12 skipped,
##        and not one dispatch recorded;
##    (c) woken by a changed mask: an open cell that holds no particle is
##        made an obstacle on both sides, then a call of twelve: the twin
##        runs at least one substep and skips at least one, and the
##        device's state and counts are the twin's (the device skips the
##        rest of the call by itself: the CPU has read nothing);
##    (d) the same with the skip off: all twelve run, the state the
##        twin's; and the device's hash after (d) is its hash after (c):
##        the skip is exact (P5, what driver_skip_exact pins on the twin),
##        with substeps in fact skipped in (c) and none in (d);
##        and (c) and (d) again with the mask laid on a pool cell, the
##        first open cell that holds particles (Task 20's fix round 1,
##        the tests review's M2: the dry cell's wake moves no particle
##        and no pressure, so its substep is held by the counts alone):
##        the particles pushed out of the new obstacle move, the twin's
##        particles or its pressure change, and the device's state,
##        counts and hash are the twin's with the skip on and off;
##    (e) asleep with the spigot on: the scene's spigot is switched on in
##        the state (the scenes' pour, with no wake: the wake is the
##        apply's), then a call of twelve: a solver whose spigot is on
##        sleeps through nothing, so the twin runs all twelve and appends
##        twelve particles, and the device's state and counts are the
##        twin's.
## 6. Stale changed words decide nothing. The verdict is the driver's
##    word, never a word of the uploaded state: (i) the rising bubble's
##    scene, whose twin is awake, uploaded with both changed words
##    cleared runs its twelve substeps as the twin does (a skip read from
##    the state's words, on the device or by the CPU, would sleep
##    through them); (ii) the calm pool, whose twin is asleep, uploaded
##    with both changed words set is skipped whole as the twin skips it.
##    It is the CPU's skip that (ii) holds: the solver knows the verdict
##    from the upload and records no dispatch, so a CPU that read the
##    state's set word would run the call, while a device that read it
##    is not reached there; the device's side is (i)'s.
## 7. The sandbox's size, 96x72 with some 25 thousand particles: two
##    substeps in one call equal the twin's (clause 4's detector with it).
##    Then the frame's times, printed and not judged (plan Task 22's
##    gate), each with the machine's load average: the two-substep frame
##    with every stage, the spigot off and on; the same frame slept
##    through on the device (every stage returns at its first test: the
##    driver is put asleep by a turn on a state whose flag was clear,
##    which the CPU has not read); and the frame the CPU skips, which
##    must record no dispatch.
## 8. Nothing is logged by the engine from the first setup to the last
##    cleanup, and every solver made is released.
## 9. The density's lower edge (rulings R151 and R152 of 2026-11-12; the
##    safety item's part 3): the table check refuses a carried substance
##    under density_q 131 (LiquidTableRange.DENSITY_MIN_Q), the edge of
##    the two words one substance alone can pass, stage 3c's inv_rho and
##    stage 8's divisor, and the device was never run there. On the
##    three states of LiquidParityScenes.edge_scenes, a table whose ninth
##    substance stands at that edge and a cell of it among air: where
##    the state is a request spawned into the cell (two of them), the
##    device's own apply of the request leaves the twin's state; then
##    clause 1 (the first substep's stages one by one and its turn) and
##    clause 2 (the tick's twelve substeps, one a call) from where the
##    twin stands. The states are the edge by the twin's own figures
##    after its first substep, [rho, inv_rho, the solve's weight sum, the
##    pressure] of the cell, which tests/unit/test_liquid_table_range.gd
##    derives and holds headless on the same scenes
##    (table_range_density_at_the_stages_edge): for 15_888 quanta the
##    mass word is (15_888 * 131) >> 20 = 1, rho floor(2^20 / 15_888) =
##    65 and inv_rho floor(2^36 / 65) = 1_057_222_719, the cell not FLUID
##    (no equation: 0 and 0); for 524_289 the mass word is (524_289 *
##    131) >> 20 = 65, rho floor(65 * 2^20 / 524_289) = 129, inv_rho
##    floor(2^36 / 129) = 532_709_121 and, among four AIR neighbours, the
##    weight sum 4 * 532_709_121 = 2_130_836_484, which a signed word
##    still holds; the cell is at rest, its divergence 0 and its pressure
##    0, whatever the divisor. So the third state, the same fill laid as
##    two particles, of 262_145 and 262_144 quanta, that move apart at
##    400_000. Stage 2's weights are positional and carry no amount, so
##    the two halves weigh alike though they differ by a quantum: the
##    cell's left face reads (-400_000 * 49_152 + 400_000 * 16_384) /
##    65_536 = -200_000 and its right face 200_000. Gravity adds its
##    quantum to the face above and to the face below alike and the cell
##    is at a free surface (no correction), so its divergence is 400_000,
##    and the solve gives it -(400_000 * 65_536) / 2_130_836_484 by
##    orientation, 26_214_400_000 / 2_130_836_484 = 12.3: -12. The sweep
##    writes it because the settle band, P_SETTLE_Q, is 1 (a band of 12
##    would keep the 0 it found), and every later sweep finds it again
##    (its neighbours are AIR, p = 0): a pressure that another divisor,
##    or a cell given no equation there, would not leave. No state past
##    the edge is put on the device: the twin stops there.
## 10. A passage that waits keeps the device awake, and one that has
##    passed lets it sleep (the settling design 6.9 and 6.1, exact P5;
##    the settling plan's Task 20): sink:1's pool, TestLiquidProbes'
##    8x12 lattice of water with a mercury eighth in the surface row
##    (SettlingScenes.build_twin("sink:1"), at the run seed 1), from p =
##    0, its tracer the mercury's index. The device where the twin
##    stands, then PASSAGE_TICKS ticks of twelve calls of one substep,
##    the whole state, the verdict and the counts compared after each
##    (end_of_run). The twin says what each substep is: a waiting
##    substep changes one word of the state's particles, the tracer's
##    sink credit, and leaves the twin awake (the credit is a motion
##    word: its store sets the flag); and the pool falls asleep once the
##    tracer has reached the floor row, skipping the substeps after.
##    There must be waiting substeps, every one of them followed by a
##    substep that runs, and a sleep, with the tracer in the floor row,
##    its credit left over, and substeps skipped. Then the same from the
##    start with PASSAGE_TICKS calls of twelve and nothing read between
##    the calls (the device alone decides what it sleeps through), held
##    to the twin's at the end. Each figure is held by an equality
##    (passage_wanted): the tracer's row and credit derived as sink:1's
##    record derives them, the waiting substeps and the substep of the
##    sleep pinned by replay, the rest following from those.
## 11. The width box with its boundaries (ruling R288; the settling
##    plan's amendment 2 and Task 20): the box width:16:Oil, an 18 by 6
##    grid (SettlingScenes.build_twin(TestLiquidSettleScenes.
##    FRONT_SCENE), over the game's registry at SettlingScenes.
##    TWIN_SEED), driven as LiquidApplyStates.box_replay drives it, a
##    tick at a time from tick 1: its twelve substeps in one call, then
##    the boundary, the apply with no edit, no spawn and the spigot as
##    the state holds it, at the tick's index, on the device and on the
##    twin; the state, the verdict and the counts compared after the
##    substeps, the state and the live count after the apply, stopping
##    after the first tick whose twelve substeps were all skipped. It
##    must end where TestLiquidSettleScenes.FRONT_BOUNDARY says, which
##    the headless suite holds on the twin (width_box_with_boundary_
##    levels_to_wall, apply_box_boundaries_replayed): under the flat
##    settle law (amendment 3, Task F6) asleep after tick 69 with the
##    hash 5251031294200673716 and 190 particles, the live count raised
##    by nine of the boundaries, on both sides, the device's hash the
##    twin's (under the stage's first law tick 67, 1433972325552695852,
##    199 and twelve).
## 12. A fourth round in a substep (settling amendment 3's Task F9, its
##    context's item 9): the settle state FOURTH_ROUND_STATE of
##    LiquidSettleStates (a sweep pair), one whole substep, the device's
##    stages one by one (LiquidDispatchPlan.SUBSTEP_STAGES by run_stage)
##    against the twin's (LiquidParityScenes.twin_stages), the state
##    compared after the substep. Its premise, read on the twin: the
##    settle stage, on the state the stages before it leave, has a pair
##    whose two deliveries come equal only in the fourth round
##    (LiqSettleTally.round4 above 0), so a plan whose round bound is
##    short of SETTLE_ROUNDS differs here; none of the scenes above
##    reaches a fourth round (the task's mutant rounds3 left them all
##    equal).
## Break: record one substep of a call of two, drop the turn, turn the
## flag in a skipped substep, read the verdict from a word of the state,
## skip on the device without the wake or with the spigot on, count a
## skipped substep as run, let the CPU skip a call whose verdict it has
## not read, keep the live count as it was through a call that spawns, or
## key the spigot's draws by another tick or substep, or form a FLUID
## cell's weight sum or its inverse density in a way that is right from
## steam's density up and wrong at the edge.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const TEST_NAME := "liquid_parity_tick"
## Clause 12's settle state (LiquidSettleStates' sweep pair of seed 7710).
const FOURTH_ROUND_STATE := "sweep 7710"

const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
## The most differences a message lists.
const LISTED := 8
## The call patterns of clause 3, each the sizes of its calls, with
## whether the verdict is read after every call.
const PATTERNS: Array[Array] = [
	["one call of 12", [12], false],
	["six calls of 2", [2, 2, 2, 2, 2, 2], false],
	["twelve calls of 1", [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], false],
	["six calls of 2, the verdict read between", [2, 2, 2, 2, 2, 2], true],
	["twelve calls of 1, the verdict read between", [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], true],
]
## The scenes clause 6 uploads with their changed words swapped for stale
## ones: one whose twin is awake, one whose twin is asleep.
const STALE_AWAKE := "bubble_rising"
const STALE_ASLEEP := "calm_at_rest"
## The frames a frame's time is taken over.
const TIMED_FRAMES := 40
## The sandbox's spigot for the timed frame with the spigot on: the
## scenes' rate from the centre of an open cell above the pool.
const SANDBOX_NOZZLE := Vector2i(48, 12)
## Clause 10: the ticks sink:1's pool is driven over, beyond the tick in
## which the twin falls asleep (its seventh, by sink:1's record).
const PASSAGE_TICKS := 8
const PASSAGE_SCENE := "sink:1"
## Clause 10's figures (passage_wanted). Derived, as sink:1's record
## derives them (TestLiquidSettleScenes' settle_save_load_mid_passage,
## and TestLiquidSettleSink's column_passages with its column one row
## lower, whose phases are sink:1's): the tracer starts in row 4, the
## upper cell of an even pair, gains 5056 a substep and passes a row at
## 65_536; the first passage pays ahead and leaves 192, each after it
## 192 more, and the sixth, from row 9, odd, pays 65_536 alone, so the
## tracer ends in the floor row (TestLiquidProbes.BOTTOM_ROW, 4 + 6)
## holding PASSAGE_CREDIT, 960 + 13 * 5056 - 65_536 = 1152. Pinned by
## replay (observed on the twin, not derived): the waiting substeps
## (PASSAGE_WAITING) and the substep after which the twin first sleeps
## (PASSAGE_SLEPT, counted from 0).
const PASSAGE_CREDIT := 5 * 192 + 13 * 5056 - 65_536
const PASSAGE_WAITING := 61
const PASSAGE_SLEPT := 81
## Clause 9: what makes each of the three edge scenes the edge, [rho,
## inv_rho, the pressure solve's weight sum, the pressure] of the cell
## after the twin's first substep, in LiquidParityScenes.edge_scenes'
## order.
const EDGE_FIGURES: Array[Array] = [[65, 1_057_222_719, 0, 0], [129, 532_709_121, 2_130_836_484, 0], [129, 532_709_121, 2_130_836_484, -12]]


static func run_test(_tree: SceneTree) -> Dictionary:
	var skip := LiquidParity.device_or_skip()
	if not skip.is_empty():
		skip["name"] = TEST_NAME
		return skip
	return check(prepare())


static func second_substep(start: LiquidTwinSolver) -> Dictionary:
	## What a second substep changes in the twin's state from where `start`
	## stands: the twin's state after one substep ("once") and after two
	## ("twice"), by its own driver; the scalars and arrays in which the
	## two differ ("words"); whether the particle words are among them
	## ("tells": a second substep that did not run then shows in the
	## particles); whether the second substep changes the particles or the
	## pressure at all ("moves": the state is not at its fixed point after
	## the first); and whether the twin ran it ("ran").
	var twin := LiquidParity.twin_copy(start)
	twin.run_substeps(0, 1)
	var once := LiquidParity.copy_of(twin.state)
	var run_once := twin.substeps_run()
	twin.run_substeps(1, 1)
	var words := LiquidParity.differing(once, twin.state)
	return {"once": once, "twice": twin.state, "words": words, "tells": words.has(LiquidGpuFrame.PARTICLES),
		"moves": once.particles != twin.state.particles or once.p != twin.state.p, "ran": twin.substeps_run() > run_once}


static func why_silent(scene_name: String, live: int, fact: Dictionary) -> String:
	## Why a state cannot tell a missing second substep by its particle
	## words, or "" when it can, or when it should (its second substep
	## changes its particles or its pressure: check then fails it).
	var tells: bool = fact["tells"]
	var moves: bool = fact["moves"]
	var ran: bool = fact["ran"]
	if tells or moves:
		return ""
	if live == 0:
		return "%s holds no particle" % scene_name
	if not ran:
		return "%s is at rest: its twin sleeps through the second substep" % scene_name
	return "%s is at its fixed point after the first substep: the second runs and changes no particle and no pressure" % scene_name


static func prepare() -> Dictionary:
	## The states and what the twin makes of them, built once (a mutation
	## run checks many solvers against one preparation): the thirteen
	## states of the fixture, for each what a second substep changes
	## (second_substep), and the sandbox's state with a fresh twin over it
	## and its second substep's facts (the one state too large to run the
	## twin on at every check).
	var scenes := LiquidParityScenes.scenes()
	var seconds := {}
	for scene in scenes:
		var start: LiquidTwinSolver = scene["start"]
		seconds[scene["name"]] = second_substep(start)
	var sandbox := LiquidParityScenes.sandbox_state()
	LiquidParityScenes.stale_scratch(sandbox)
	var sandbox_start := LiquidParity.twin_over(sandbox, L.props(), LiquidParityScenes.HAND_SEED, 0)
	return {"scenes": scenes, "seconds": seconds, "sandbox": sandbox_start, "sandbox_second": second_substep(sandbox_start),
		"edges": LiquidParityScenes.edge_scenes()}


static func end_of_run(gpu: LiquidGpuSolver, twin: LiquidTwinSolver, base_gpu: Array[int], base_twin: Array[int], label: String,
		failures: PackedStringArray) -> Array[int]:
	## The end of a run of calls made on the device and on the twin beside
	## it: the solver's live count before anything is read back, then the
	## state, the verdict and the growth of the two counts, each compared
	## with the twin's and a difference appended as "label: ...". Returns
	## the twin's growth, [run, skipped].
	var live := gpu.live_count()
	if live != twin.live_count():
		failures.append("%s: the solver counts %d particles with nothing read back, the twin %d" % [label, live, twin.live_count()])
	var difference := LiquidParity.compare(twin.state, gpu.download_state())
	if difference != "equal":
		failures.append("%s: %s" % [label, difference])
	var asleep: bool = twin.get(LiquidParity.TWIN_ASLEEP)
	if gpu.read_verdict() != asleep:
		failures.append("%s: the verdict: twin asleep %s, gpu %s" % [label, str(asleep), str(not asleep)])
	var twin_grown := LiquidParity.grown(twin, base_twin)
	var gpu_grown := LiquidParity.grown(gpu, base_gpu)
	if gpu_grown != twin_grown:
		failures.append("%s: substeps [run, skipped]: twin %s, gpu %s" % [label, str(twin_grown), str(gpu_grown)])
	return twin_grown


static func drive(gpu: LiquidGpuSolver, start: LiquidTwinSolver, sizes: Array, read_between: bool, label: String,
		failures: PackedStringArray, recorded_by: Array = []) -> Array[int]:
	## Clause 3 on one state and one pattern: the device is put where
	## `start` stands and a copy of the twin is driven beside it by the
	## same calls, substeps 0 on in calls of the given sizes; with
	## read_between the device's verdict is read after every call and
	## compared with the twin's. Then end_of_run. Returns the twin's
	## growth, [run, skipped]; the dispatches the calls themselves
	## recorded are appended to recorded_by (the stand before them records
	## an apply's: plan Task 21b).
	var twin := LiquidParity.twin_copy(start)
	LiquidParity.stand_at(gpu, twin)
	var base_twin := LiquidParity.counts_of(twin)
	var base_gpu := LiquidParity.counts_of(gpu)
	var recorded := gpu.dispatches_recorded()
	var first := 0
	for size: int in sizes:
		twin.run_substeps(first, size)
		gpu.run_substeps(first, size)
		first += size
		if read_between:
			var asleep: bool = twin.get(LiquidParity.TWIN_ASLEEP)
			if gpu.read_verdict() != asleep:
				failures.append("%s, after substep %d: the verdict: twin asleep %s, gpu %s" % [label, first - 1, str(asleep), str(not asleep)])
	recorded_by.append(gpu.dispatches_recorded() - recorded)
	return end_of_run(gpu, twin, base_gpu, base_twin, label, failures)


static func compare_staged_substep(gpu: LiquidGpuSolver, scene: Dictionary, failures: PackedStringArray) -> int:
	## Clause 1 on one state: the device where the scene's twin stands, and
	## substep 0 run step by step on both, the spigot's stage when the
	## spigot is on, the twenty stages one by one, the turn; the state
	## compared after each of the three, the live count after the spigot's
	## stage with nothing read back, the verdict and the count of substeps
	## run after the turn. After a difference the twin's state is uploaded
	## again, so that the next step is judged on the twin's input. Returns
	## the comparisons made.
	var scene_name: String = scene["name"]
	var start: LiquidTwinSolver = scene["start"]
	var run_seed: int = scene["run_seed"]
	var twin := LiquidParity.twin_copy(start)
	LiquidParity.stand_at(gpu, twin)
	var base_run := gpu.substeps_run()
	var s := twin.state
	var tick: int = twin.get(LiquidParity.TWIN_TICK)
	var compared := 0
	var on: bool = s.spigot["on"]
	if on:
		LiqSpigot.run(s, tick, 0, run_seed)
		gpu.run_stage(LiquidDispatchPlan.SPIGOT, 0)
		if gpu.live_count() != s.live:
			failures.append("%s, the spigot's stage: the solver counts %d particles with nothing read back, the twin %d" % [
				scene_name, gpu.live_count(), s.live])
		var spawned := LiquidParity.compare(s, gpu.download_state())
		compared += 1
		if spawned != "equal":
			failures.append("%s, the spigot's stage: %s" % [scene_name, spawned])
			gpu.upload_state(s)
	LiquidParityScenes.run_twin_stages(s, LiquidParityScenes.twin_stages().size())
	for stage_name in LiquidDispatchPlan.SUBSTEP_STAGES:
		gpu.run_stage(stage_name)
	var staged := LiquidParity.compare(s, gpu.download_state())
	compared += 1
	if staged != "equal":
		failures.append("%s, the stages one by one: %s" % [scene_name, staged])
		gpu.upload_state(s)
	var asleep := s.changed[s.flag] == 0
	s.flag = 1 - s.flag
	gpu.run_stage(LiquidDispatchPlan.TURN)
	var turned := LiquidParity.compare(s, gpu.download_state())
	compared += 1
	if turned != "equal":
		failures.append("%s, the turn: %s" % [scene_name, turned])
	if gpu.read_verdict() != asleep:
		failures.append("%s, the turn: the verdict: twin asleep %s, gpu %s" % [scene_name, str(asleep), str(not asleep)])
	var run := gpu.substeps_run() - base_run
	if run != 1:
		failures.append("%s, the turn: the device counted %d substep(s) run, not 1" % [scene_name, run])
	return compared


static func compare_tick_by_substep(gpu: LiquidGpuSolver, scene: Dictionary, failures: PackedStringArray) -> int:
	## Clause 2 on one state: twelve calls of one substep on the device and
	## on a copy of the scene's twin, the whole state, the verdict and the
	## counts compared after every substep. After a difference the twin's
	## state, verdict and wake are uploaded again, so that one failure
	## does not hide the next. Returns the substeps compared.
	var scene_name: String = scene["name"]
	var start: LiquidTwinSolver = scene["start"]
	var twin := LiquidParity.twin_copy(start)
	LiquidParity.stand_at(gpu, twin)
	var base_twin := LiquidParity.counts_of(twin)
	var base_gpu := LiquidParity.counts_of(gpu)
	var compared := 0
	for k in range(SUBSTEPS):
		twin.run_substeps(k, 1)
		gpu.run_substeps(k, 1)
		var difference := LiquidParity.compare(twin.state, gpu.download_state())
		var asleep: bool = twin.get(LiquidParity.TWIN_ASLEEP)
		var woken: bool = twin.get(LiquidParity.TWIN_WOKEN)
		var verdict := gpu.read_verdict()
		var twin_grown := LiquidParity.grown(twin, base_twin)
		var gpu_grown := LiquidParity.grown(gpu, base_gpu)
		compared += 1
		if difference != "equal":
			failures.append("%s, substep %d of the tick: %s" % [scene_name, k, difference])
			gpu.upload_state(twin.state, asleep, woken)
		elif verdict != asleep:
			failures.append("%s, substep %d of the tick: the verdict: twin asleep %s, gpu %s" % [scene_name, k, str(asleep), str(verdict)])
			gpu.upload_state(twin.state, asleep, woken)
		if gpu_grown != twin_grown:
			failures.append("%s, substep %d of the tick: substeps [run, skipped]: twin %s, gpu %s" % [scene_name, k, str(twin_grown), str(gpu_grown)])
			base_twin = LiquidParity.counts_of(twin)
			base_gpu = LiquidParity.counts_of(gpu)
	return compared


static func compare_two_substeps(gpu: LiquidGpuSolver, start: LiquidTwinSolver, fact: Dictionary, label: String,
		failures: PackedStringArray) -> void:
	## Clause 4 on one state: two substeps in one call, and in two calls
	## with nothing between them (the second waits for the first: the
	## device takes nothing between a submit and its wait), each against
	## the twin's state after two. Where the state tells (`fact`, from
	## second_substep), a device whose particle words are the twin's after
	## one substep is named: the second substep did not run.
	var once: LiquidState = fact["once"]
	var twice: LiquidState = fact["twice"]
	var tells: bool = fact["tells"]
	for sizes: Array in [[2], [1, 1]]:
		LiquidParity.stand_at(gpu, start)
		var first := 0
		for size: int in sizes:
			gpu.run_substeps(first, size)
			first += size
		var got := gpu.download_state()
		var difference := LiquidParity.compare(twice, got)
		if difference == "equal":
			continue
		var how := "two substeps in one call" if sizes.size() == 1 else "two substeps in two calls"
		var missing := tells and got != null and got.particles == once.particles
		failures.append("%s, %s: %s%s" % [label, how, difference,
			"; the second substep did not run: the particle words are those after one substep" if missing else ""])


static func compare_at_the_edge(gpu: LiquidGpuSolver, scene: Dictionary, failures: PackedStringArray) -> int:
	## Clause 9 on one edge scene: where the scene is a request, the
	## device's own apply of it, at tick 0 on the state setup left, against
	## the twin's state after its apply; then clauses 1 and 2 from where
	## the twin stands. Returns the comparisons made.
	var scene_name: String = scene["name"]
	var start: LiquidTwinSolver = scene["start"]
	var spawns: Array[Dictionary] = scene["spawns"]
	var compared := 0
	if not spawns.is_empty():
		gpu.apply(LiquidEdits.new(), spawns, CellTick.spigot_off(), 0)
		var applied := LiquidParity.compare(start.state, gpu.download_state())
		compared += 1
		if applied != "equal":
			failures.append("%s, the apply of its request: %s" % [scene_name, applied])
	return compared + compare_staged_substep(gpu, scene, failures) + compare_tick_by_substep(gpu, scene, failures)


static func free_cell(s: LiquidState) -> int:
	## The first cell of s, row by row from the top, that is open and holds
	## no particle; -1 when there is none.
	var held := {}
	for i in range(s.live):
		held[s.cell_of_particle(i)] = true
	for c in range(s.cell_count):
		if s.obstacle[c] == 0 and not held.has(c):
			return c
	return -1


static func pool_cell(s: LiquidState) -> int:
	## The first cell of s, row by row from the top, that is open and holds
	## a live particle; -1 when there is none.
	var held := {}
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) > 0:
			held[s.cell_of_particle(i)] = true
	for c in range(s.cell_count):
		if s.obstacle[c] == 0 and held.has(c):
			return c
	return -1


static func woken_by_mask(gpu: LiquidGpuSolver, start: LiquidTwinSolver, cell: int, label: String, failures: PackedStringArray) -> Dictionary:
	## Clause 5 (c) and (d) for one cell: the scene's mask with `cell` made
	## an obstacle, set on the device and on a copy of the twin, then a
	## call of twelve, with the skip on and with it off. Returns the
	## twin's [run, skipped] with the skip on ("woken") and off
	## ("unskipped"), whether the device's two hashes are equal and not 0
	## ("exact") and whether the twin's particles or its pressure changed
	## with the skip on ("moved").
	var given := start.state
	var mask := given.obstacle.duplicate()
	mask[cell] = 1
	var woken_counts: Array[int] = []
	var unskipped_counts: Array[int] = []
	var hashes: Array[int] = []
	var moved := false
	for skip_on: bool in [true, false]:
		var twin := LiquidParity.twin_copy(start)
		twin.skip_enabled = skip_on
		LiquidParity.stand_at(gpu, twin)
		var base_twin := LiquidParity.counts_of(twin)
		var base_gpu := LiquidParity.counts_of(gpu)
		twin.set_obstacles(mask)
		gpu.set_obstacles(mask)
		twin.run_substeps(0, SUBSTEPS)
		gpu.run_substeps(0, SUBSTEPS)
		var counts := end_of_run(gpu, twin, base_gpu, base_twin, "%s%s" % [label, "" if skip_on else " with the skip off"], failures)
		hashes.append(gpu.state_hash())
		if skip_on:
			woken_counts = counts
			moved = twin.state.particles != given.particles or twin.state.p != given.p
		else:
			unskipped_counts = counts
	if unskipped_counts != [SUBSTEPS, 0]:
		failures.append("%s with the skip off: the twin's substeps [run, skipped] are %s, not [%d, 0]" % [label, str(unskipped_counts), SUBSTEPS])
	if hashes[0] != hashes[1] or hashes[0] == 0:
		failures.append("%s: the device's hash with the skip on is not its hash with the skip off (%d, %d)" % [label, hashes[0], hashes[1]])
	return {"woken": woken_counts, "unskipped": unskipped_counts, "exact": hashes[0] == hashes[1] and hashes[0] != 0, "moved": moved}


static func compare_at_rest(gpu: LiquidGpuSolver, scene: Dictionary, failures: PackedStringArray) -> Dictionary:
	## Clause 5 on one scene at rest; the parts in the header's order.
	## Returns the twin's [run, skipped] of (c), (d) and (e), the dispatches
	## (b) recorded, whether the device's hashes after (c) and (d) are
	## equal, and the twin's [run, skipped] of (c) with the mask on a pool
	## cell ("wet").
	var scene_name: String = scene["name"]
	var start: LiquidTwinSolver = scene["start"]
	var given := start.state
	# (a) the fixed point, read against the state given.
	var unskipped := LiquidParity.twin_copy(start)
	unskipped.skip_enabled = false
	LiquidParity.stand_at(gpu, unskipped)
	var base := LiquidParity.counts_of(gpu)
	gpu.run_substeps(0, SUBSTEPS)
	var after := gpu.download_state()
	var fixed := LiquidParity.grown(gpu, base)
	if after == null:
		failures.append("%s, the fixed point: no state came back" % scene_name)
	else:
		if after.p != given.p:
			var at := 0
			while at < given.p.size() and after.p[at] == given.p[at]:
				at += 1
			failures.append("%s, the fixed point: the solve did not reproduce the pressure: p[%d]: given %d, gpu %d" % [
				scene_name, at, given.p[at], after.p[at]])
		if after.particles != given.particles:
			failures.append("%s, the fixed point: the particles are not as they were" % scene_name)
		if after.changed != PackedInt32Array([0, 0]) or after.flag != given.flag:
			failures.append("%s, the fixed point: the changed words are %s and the flag %d, not [0, 0] and %d" % [
				scene_name, str(after.changed), after.flag, given.flag])
	if fixed != [SUBSTEPS, 0]:
		failures.append("%s, the fixed point: substeps [run, skipped] with the skip off: %s, not [%d, 0]" % [scene_name, str(fixed), SUBSTEPS])
	# (b) the same mask again wakes nothing.
	var same := LiquidParity.twin_copy(start)
	LiquidParity.stand_at(gpu, same)
	var base_same := LiquidParity.counts_of(same)
	var base_gpu := LiquidParity.counts_of(gpu)
	var recorded := gpu.dispatches_recorded()
	same.set_obstacles(given.obstacle.duplicate())
	gpu.set_obstacles(given.obstacle.duplicate())
	same.run_substeps(0, SUBSTEPS)
	gpu.run_substeps(0, SUBSTEPS)
	var unwoken_recorded := gpu.dispatches_recorded() - recorded
	var unwoken := end_of_run(gpu, same, base_gpu, base_same, "%s, the same mask again" % scene_name, failures)
	if unwoken != [0, SUBSTEPS]:
		failures.append("%s, the same mask again: the twin's substeps [run, skipped] are %s, not [0, %d]" % [scene_name, str(unwoken), SUBSTEPS])
	if unwoken_recorded != 0:
		failures.append("%s, the same mask again: %d dispatch(es) recorded for a call the solver knows asleep" % [scene_name, unwoken_recorded])
	# (c) woken by a changed mask, and (d) the same with the skip off: on a dry cell, then on a pool cell.
	var cell := free_cell(given)
	var woken_counts: Array[int] = []
	var unskipped_counts: Array[int] = []
	var exact := false
	if cell < 0:
		failures.append("%s, woken by a changed mask: the scene has no open cell without a particle" % scene_name)
	else:
		var dry := woken_by_mask(gpu, start, cell, "%s, woken by a changed mask" % scene_name, failures)
		woken_counts = dry["woken"]
		unskipped_counts = dry["unskipped"]
		exact = dry["exact"]
		if woken_counts[0] < 1 or woken_counts[1] < 1:
			failures.append("%s, woken by a changed mask: the twin's substeps [run, skipped] are %s: the wake must run one and the rest must sleep" % [
				scene_name, str(woken_counts)])
	var wet_cell := pool_cell(given)
	var wet_counts: Array[int] = []
	if wet_cell < 0:
		failures.append("%s, woken by a mask on a pool cell: the scene has no open cell with a particle" % scene_name)
	else:
		var wet := woken_by_mask(gpu, start, wet_cell, "%s, woken by a mask on a pool cell" % scene_name, failures)
		wet_counts = wet["woken"]
		var wet_exact: bool = wet["exact"]
		var wet_moved: bool = wet["moved"]
		exact = exact and wet_exact
		if not wet_moved:
			failures.append("%s, woken by a mask on a pool cell: the twin's particles and its pressure are as they were: the wake moved nothing" % scene_name)
	# (e) asleep, not woken, the spigot on: nothing is slept through.
	var pouring := LiquidParity.twin_copy(start)
	var event := L.pour(0, L.GOLDEN_NOZZLE_X, true)
	for key in LiquidTwinSolver.EVENT_KEYS:
		pouring.state.spigot[key] = event[key]
	var poured := drive(gpu, pouring, [SUBSTEPS], false, "%s, asleep with the spigot on" % scene_name, failures)
	if poured != [SUBSTEPS, 0]:
		failures.append("%s, asleep with the spigot on: the twin's substeps [run, skipped] are %s, not [%d, 0]" % [scene_name, str(poured), SUBSTEPS])
	return {"woken": woken_counts, "unskipped": unskipped_counts, "same_mask_recorded": unwoken_recorded,
		"exact": exact, "pouring": poured, "wet": wet_counts}


static func compare_stale_words(gpu: LiquidGpuSolver, scene: Dictionary, words: Array[int], failures: PackedStringArray) -> Array[int]:
	## Clause 6 on one scene: the scene's twin with its state's two changed
	## words replaced by `words`, the tick's twelve substeps in one call on
	## the device and on the twin. Returns the twin's [run, skipped].
	var start := LiquidParity.twin_copy(scene["start"])
	start.state.changed = PackedInt32Array(words)
	return drive(gpu, start, [SUBSTEPS], false, "%s with the changed words %s" % [scene["name"], str(words)], failures)


static func load_average() -> String:
	## The machine's load averages as `uptime` prints them, for the times'
	## lines; "unknown" where the command or its line is not there.
	var output: Array = []
	if OS.execute("uptime", [], output) != 0 or output.is_empty():
		return "unknown"
	var line := str(output[0]).strip_edges()
	var at := line.find("load average")
	return line.substr(line.find(":", at) + 1).strip_edges() if at >= 0 else "unknown"


static func frame_time(gpu: LiquidGpuSolver, what: String) -> String:
	## The time of a frame of two substeps in one call over TIMED_FRAMES
	## frames after one that is not timed: the call itself (the dispatches
	## recorded and submitted, the main thread's share) and the wait for
	## the device after it, mean and maximum in microseconds, with the
	## dispatches a frame recorded and the load average. Nothing is read
	## from the device between the frames. A figure for the report and for
	## plan Task 22's gate, not a judgement.
	gpu.run_substeps(0, 2)
	gpu.settle()
	var call_sum := 0
	var call_max := 0
	var wait_sum := 0
	var wait_max := 0
	var recorded := gpu.dispatches_recorded()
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
	return "%s: %d dispatches a frame, the call mean %d us and max %d us, the wait for the device mean %d us and max %d us (load %s)" % [
		what, (gpu.dispatches_recorded() - recorded) / TIMED_FRAMES, call_sum / TIMED_FRAMES, call_max, wait_sum / TIMED_FRAMES, wait_max,
		load_average()]


static func sandbox_frames(gpu: LiquidGpuSolver, start: LiquidTwinSolver, failures: PackedStringArray) -> PackedStringArray:
	## Clause 7's times at the sandbox's size, a line each: the frame with
	## every stage, the spigot off and on; the frame slept through on the
	## device; the frame the CPU skips. What each frame did is held by the
	## counts: the first two run every substep (the second appending a
	## particle in each), the third skips every substep on the device with
	## all of its dispatches recorded (the driver put asleep by a turn run
	## alone on a state whose changed words are clear, which the solver
	## has not read), the fourth records no dispatch (the verdict read).
	var lines := PackedStringArray()
	var frames := TIMED_FRAMES + 1
	LiquidParity.stand_at(gpu, start)
	var base := LiquidParity.counts_of(gpu)
	lines.append(frame_time(gpu, "every stage, the spigot off"))
	if LiquidParity.grown(gpu, base) != [2 * frames, 0]:
		failures.append("sandbox_laid, the timed frames with the spigot off: substeps [run, skipped] %s, not [%d, 0]" % [
			str(LiquidParity.grown(gpu, base)), 2 * frames])
	var pouring := LiquidParity.twin_copy(start)
	if pouring.state.obstacle[SANDBOX_NOZZLE.y * pouring.state.width + SANDBOX_NOZZLE.x] == 1:
		failures.append("sandbox_laid, the timed frames with the spigot on: the nozzle's cell %s is an obstacle" % str(SANDBOX_NOZZLE))
	pouring.state.spigot = {"on": true, "x_q": SANDBOX_NOZZLE.x * FixedMath.POS_ONE + FixedMath.POS_ONE / 2,
		"y_q": SANDBOX_NOZZLE.y * FixedMath.POS_ONE + FixedMath.POS_ONE / 2, "vel_x_q": 0, "vel_y_q": L.POUR_AIM_Y_Q,
		"substance": H.WATER, "rate_q": L.POUR_RATE_Q, "carry": 0}
	LiquidParity.stand_at(gpu, pouring)
	base = LiquidParity.counts_of(gpu)
	lines.append(frame_time(gpu, "every stage, the spigot on"))
	if LiquidParity.grown(gpu, base) != [2 * frames, 0] or gpu.live_count() != pouring.state.live + 2 * frames:
		failures.append("sandbox_laid, the timed frames with the spigot on: substeps [run, skipped] %s and %d particles, not [%d, 0] and %d" % [
			str(LiquidParity.grown(gpu, base)), gpu.live_count(), 2 * frames, pouring.state.live + 2 * frames])
	var resting := LiquidParity.twin_copy(start)
	resting.state.changed = PackedInt32Array([0, 0])
	LiquidParity.stand_at(gpu, resting)
	base = LiquidParity.counts_of(gpu)
	var before := gpu.dispatches_recorded()
	gpu.run_stage(LiquidDispatchPlan.TURN)
	lines.append(frame_time(gpu, "asleep within the call (the device's early-outs)"))
	var dispatched := gpu.dispatches_recorded() - before
	var slept := LiquidParity.grown(gpu, base)
	var whole := 1 + frames * (1 + 2 * LiquidDispatchPlan.substep_rows(false).size())
	if slept != [1, 2 * frames] or dispatched != whole:
		failures.append("sandbox_laid, the timed frames slept through on the device: substeps [run, skipped] %s and %d dispatches, not [1, %d] (the turn that put the driver asleep, then every substep skipped) and %d" % [
			str(slept), dispatched, 2 * frames, whole])
	if not gpu.read_verdict():
		failures.append("sandbox_laid, the timed frames slept through on the device: the verdict read is awake")
	base = LiquidParity.counts_of(gpu)
	var recorded := gpu.dispatches_recorded()
	lines.append(frame_time(gpu, "asleep between calls (the CPU's skip)"))
	if LiquidParity.grown(gpu, base) != [0, 2 * frames] or gpu.dispatches_recorded() != recorded:
		failures.append("sandbox_laid, the timed frames the CPU skips: substeps [run, skipped] %s and %d dispatch(es), not [0, %d] and 0" % [
			str(LiquidParity.grown(gpu, base)), gpu.dispatches_recorded() - recorded, 2 * frames])
	return lines


static func passage_wanted() -> Array[int]:
	## Clause 10's figures in compare_passage's order: every waiting
	## substep followed by one that runs (the second equals the first);
	## the substeps skipped by calls of one, those of the PASSAGE_TICKS
	## ticks after the one the twin first sleeps after; and calls of
	## twelve running and skipping what calls of one do.
	var skipped := PASSAGE_TICKS * SUBSTEPS - (PASSAGE_SLEPT + 1)
	return [PASSAGE_WAITING, PASSAGE_WAITING, PASSAGE_SLEPT, TestLiquidProbes.BOTTOM_ROW, PASSAGE_CREDIT, skipped, PASSAGE_SLEPT + 1,
		skipped]


static func compare_passage(failures: PackedStringArray) -> Array[int]:
	## Clause 10. Returns [the waiting substeps, those of them followed
	## by a substep the twin ran, the substep after which the twin first
	## slept (-1 for none), the tracer's row and its credit at the end,
	## the substeps the twin skipped by calls of one, the twin's [run,
	## skipped] by calls of twelve]; empty when the solver has no device.
	var start := SettlingScenes.build_twin(PASSAGE_SCENE)
	var tracer := LiquidParity.sink_tracer(start, PASSAGE_SCENE, failures)
	if tracer < 0:
		return []
	var gpu := LiquidGpuSolver.new()
	gpu.setup(start.state.width, start.state.height, L.props(), 1)
	if not gpu.available():
		failures.append("%s: the solver has no device after setup" % PASSAGE_SCENE)
		return []
	var twin := LiquidParity.twin_copy(start)
	LiquidParity.stand_at(gpu, twin)
	var credit_word := tracer * LiquidConstants.PARTICLE_WORDS + LiquidConstants.W_SINK_CREDIT
	var waiting := 0
	var woke_after := 0
	var pending := false
	var slept := -1
	var skipped := 0
	for k in range(PASSAGE_TICKS * SUBSTEPS):
		var before := twin.state.particles.duplicate()
		var base_twin := LiquidParity.counts_of(twin)
		var base_gpu := LiquidParity.counts_of(gpu)
		twin.run_substeps(k % SUBSTEPS, 1)
		gpu.run_substeps(k % SUBSTEPS, 1)
		var grown := end_of_run(gpu, twin, base_gpu, base_twin, "%s, substep %d" % [PASSAGE_SCENE, k], failures)
		if pending and grown[0] == 1:
			woke_after += 1
		pending = false
		skipped += grown[1]
		var asleep: bool = twin.get(LiquidParity.TWIN_ASLEEP)
		if asleep and slept < 0:
			slept = k
		var changed: Array[int] = []
		for w in range(mini(before.size(), twin.state.particles.size())):
			if before[w] != twin.state.particles[w]:
				changed.append(w)
		if grown[0] == 1 and changed == [credit_word] and not asleep:
			waiting += 1
			pending = true
	var s := twin.state
	var row := s.cell_of_particle(tracer) / s.width
	var credit := s.particle(tracer, LiquidConstants.W_SINK_CREDIT)
	var whole := LiquidParity.twin_copy(start)
	LiquidParity.stand_at(gpu, whole)
	var base_whole := LiquidParity.counts_of(whole)
	var base_device := LiquidParity.counts_of(gpu)
	for t in range(PASSAGE_TICKS):
		whole.run_substeps(0, SUBSTEPS)
		gpu.run_substeps(0, SUBSTEPS)
	var by_calls := end_of_run(gpu, whole, base_device, base_whole, "%s, %d calls of %d" % [PASSAGE_SCENE, PASSAGE_TICKS, SUBSTEPS], failures)
	gpu.cleanup()
	var got: Array[int] = [waiting, woke_after, slept, row, credit, skipped]
	got.append_array(by_calls)
	return got


static func compare_fourth_round(failures: PackedStringArray) -> Array[int]:
	## Clause 12. Returns [the twin's round4 count over the settle stage of
	## the substep, the device's stages run, 1 when the device's state
	## after them is the twin's]; empty when the state is not found or the
	## solver has no device.
	var row: Dictionary = {}
	for each: Dictionary in LiquidSettleStates.cases():
		if String(each["name"]) == FOURTH_ROUND_STATE:
			row = each
	if row.is_empty():
		failures.append("the fourth round: no settle state %s" % FOURTH_ROUND_STATE)
		return []
	var s: LiquidState = row["state"]
	var props: CellProps = row["props"]
	var before_settle := LiquidParity.copy_of(s)
	var stages := LiquidParityScenes.twin_stages()
	var settle_at := -1
	for k in range(stages.size()):
		if String(stages[k][0]) == LiquidDispatchPlan.SETTLE_FLAT:
			settle_at = k
	LiquidParityScenes.run_twin_stages(before_settle, settle_at)
	var tally := LiqSettleTally.new()
	LiqSettle.run(before_settle, 0, tally)
	var twin := LiquidParity.copy_of(s)
	LiquidParityScenes.run_twin_stages(twin, stages.size())
	var gpu := LiquidGpuSolver.new()
	gpu.setup(s.width, s.height, props, 0)
	if not gpu.available():
		failures.append("the fourth round: the solver has no device after setup")
		return []
	gpu.upload_state(LiquidParity.copy_of(s))
	var ran := 0
	for stage in LiquidDispatchPlan.SUBSTEP_STAGES:
		gpu.run_stage(stage, 0)
		ran += 1
	var back := gpu.download_state()
	gpu.cleanup()
	var difference := "no state handed back" if back == null else LiquidParity.compare(twin, back)
	if difference != "equal":
		failures.append("the fourth round, %s after a substep: %s" % [FOURTH_ROUND_STATE, difference])
	return [tally.round4, ran, 1 if difference == "equal" else 0]


static func compare_width_box(failures: PackedStringArray) -> Array[int]:
	## Clause 11. Returns [the tick after which the twin's twelve
	## substeps were first all skipped (-1 for none), its hash there, the
	## device's, its live count, the device's, the boundaries that raised
	## the twin's live count, those that raised the device's]; empty when
	## the solver has no device.
	var twin := SettlingScenes.build_twin(TestLiquidSettleScenes.FRONT_SCENE)
	var gpu := LiquidGpuSolver.new()
	gpu.setup(twin.state.width, twin.state.height, LiquidSettleStates.registry_props(), SettlingScenes.TWIN_SEED)
	if not gpu.available():
		failures.append("the width box: the solver has no device after setup")
		return []
	LiquidParity.stand_at(gpu, twin)
	var none: Array[Dictionary] = []
	var asleep := -1
	var rises := 0
	var device_rises := 0
	for tick in range(1, TestLiquidSettleScenes.FRONT_TICKS + 1):
		var label := "the width box, tick %d" % tick
		var base_twin := LiquidParity.counts_of(twin)
		var base_gpu := LiquidParity.counts_of(gpu)
		twin.run_substeps(0, SUBSTEPS)
		gpu.run_substeps(0, SUBSTEPS)
		var grown := end_of_run(gpu, twin, base_gpu, base_twin, label + ", its substeps", failures)
		var live := twin.state.live
		var device_live := gpu.live_count()
		var event := twin.state.spigot.duplicate()
		twin.apply(LiquidEdits.new(), none, event, tick)
		gpu.apply(LiquidEdits.new(), none, event.duplicate(), tick)
		var difference := LiquidParity.compare(twin.state, gpu.download_state())
		if difference != "equal":
			failures.append("%s, its boundary: %s" % [label, difference])
		if gpu.live_count() != twin.state.live:
			failures.append("%s, its boundary: the solver counts %d particles, the twin %d" % [label, gpu.live_count(), twin.state.live])
		if twin.state.live > live:
			rises += 1
		if gpu.live_count() > device_live:
			device_rises += 1
		if grown[1] == SUBSTEPS:
			asleep = tick
			break
	var got: Array[int] = [asleep, twin.state_hash(), gpu.state_hash(), twin.state.live, gpu.live_count(), rises, device_rises]
	gpu.cleanup()
	return got


static func check(prepared: Dictionary) -> Dictionary:
	## The twelve clauses against what prepare built. The result carries,
	## beside the name, the verdict and the message the runner prints
	## (which lists the first differences), every difference found, under
	## "differences", for a tool that looks for one of them.
	var failures := PackedStringArray()
	var scenes: Array[Dictionary] = prepared["scenes"]
	var seconds: Dictionary = prepared["seconds"]
	var sandbox_start: LiquidTwinSolver = prepared["sandbox"]
	var sandbox_second: Dictionary = prepared["sandbox_second"]
	var scene_gaps := LiquidParityScenes.faults(scenes)
	var drivers := PackedStringArray()
	var tellers := PackedStringArray()
	var silent := PackedStringArray()
	var untold := PackedStringArray()
	for scene in scenes:
		var scene_name: String = scene["name"]
		var driver: String = scene["driver"]
		if driver != "equal":
			drivers.append("%s: %s" % [scene_name, driver])
		var fact: Dictionary = seconds[scene_name]
		var tells: bool = fact["tells"]
		var why := why_silent(scene_name, scene["live"], fact)
		if tells:
			tellers.append(scene_name)
		elif why != "":
			silent.append(why)
		else:
			untold.append("%s (its second substep changes %s)" % [scene_name, str(fact["words"])])
	var sandbox_tells: bool = sandbox_second["tells"]
	if sandbox_tells:
		tellers.append("sandbox_laid")
	else:
		untold.append("sandbox_laid (its second substep changes %s)" % str(sandbox_second["words"]))

	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var staged_checks := 0
	var substep_checks := 0
	var pattern_checks := 0
	var released := true
	var skipped_in_call := PackedStringArray()
	var skipped_by_cpu := PackedStringArray()
	var rest := {}
	var stale := {}
	for scene in scenes:
		var scene_name: String = scene["name"]
		var start: LiquidTwinSolver = scene["start"]
		var props: CellProps = scene["props"]
		var run_seed: int = scene["run_seed"]
		var gpu := LiquidGpuSolver.new()
		gpu.setup(start.state.width, start.state.height, props, run_seed)
		if not gpu.available():
			failures.append("%s: the solver has no device after setup" % scene_name)
			continue
		staged_checks += compare_staged_substep(gpu, scene, failures)
		substep_checks += compare_tick_by_substep(gpu, scene, failures)
		for pattern in PATTERNS:
			var what: String = pattern[0]
			var sizes: Array = pattern[1]
			var read_between: bool = pattern[2]
			var by_calls: Array = []
			var counts := drive(gpu, start, sizes, read_between, "%s, %s" % [scene_name, what], failures, by_calls)
			var recorded: int = by_calls[0]
			pattern_checks += 1
			# What the pattern exercised: substeps skipped in a call that was dispatched (the device's skip), or with no dispatch at all.
			if counts[1] > 0 and recorded > 0 and not skipped_in_call.has(scene_name):
				skipped_in_call.append(scene_name)
			if counts[1] > 0 and recorded == 0 and not skipped_by_cpu.has(scene_name):
				skipped_by_cpu.append(scene_name)
		compare_two_substeps(gpu, start, seconds[scene_name], scene_name, failures)
		if LiquidParityScenes.AT_REST.has(scene_name):
			rest[scene_name] = compare_at_rest(gpu, scene, failures)
		if scene_name == STALE_AWAKE:
			stale[scene_name] = compare_stale_words(gpu, scene, [0, 0], failures)
		if scene_name == STALE_ASLEEP:
			stale[scene_name] = compare_stale_words(gpu, scene, [1, 1], failures)
		gpu.cleanup()
		released = released and not gpu.available()

	# 9: the density's lower edge.
	var edges: Array[Dictionary] = prepared["edges"]
	var edge_figures: Array[Array] = []
	var edge_checks := 0
	# Two comparisons of clause 1 and twelve of clause 2 a scene, and one more for each scene that is a request.
	var edge_wanted := 0
	for scene in edges:
		var edge: Array[int] = scene["edge"]
		edge_figures.append(edge)
		var requested: Array[Dictionary] = scene["spawns"]
		edge_wanted += 2 + SUBSTEPS + (0 if requested.is_empty() else 1)
		var start: LiquidTwinSolver = scene["start"]
		var thin := LiquidGpuSolver.new()
		thin.setup(start.state.width, start.state.height, scene["props"], scene["run_seed"])
		if not thin.available():
			failures.append("%s: the solver has no device after setup" % String(scene["name"]))
			continue
		edge_checks += compare_at_the_edge(thin, scene, failures)
		thin.cleanup()
		released = released and not thin.available()

	# 10: a passage that waits, and one that has passed.
	var passage := compare_passage(failures)
	var passage_figures := passage_wanted()
	var passage_shown := passage == passage_figures
	# 11: the width box with its boundaries.
	var box := compare_width_box(failures)
	var front := TestLiquidSettleScenes.FRONT_BOUNDARY
	var box_wanted: Array[int] = [front[0], front[1], front[1], front[5], front[5], 9, 9]
	# 12: a fourth round in a substep.
	var fourth := compare_fourth_round(failures)
	var fourth_shown := fourth.size() == 3 and fourth[0] > 0 and fourth[1] == LiquidDispatchPlan.SUBSTEP_STAGES.size() and fourth[2] == 1

	# 7: the sandbox's size, and the frame's times there.
	var big := LiquidGpuSolver.new()
	big.setup(sandbox_start.state.width, sandbox_start.state.height, L.props(), LiquidParityScenes.HAND_SEED)
	var times := PackedStringArray()
	if not big.available():
		failures.append("sandbox_laid: the solver has no device after setup")
	else:
		compare_two_substeps(big, sandbox_start, sandbox_second, "sandbox_laid", failures)
		times = sandbox_frames(big, sandbox_start, failures)
		big.cleanup()
		released = released and not big.available()
	var logged := counter.logged()
	OS.remove_logger(counter)

	var stale_awake: Array = stale.get(STALE_AWAKE, [])
	var stale_asleep: Array = stale.get(STALE_ASLEEP, [])
	var stale_shown := stale_awake == [SUBSTEPS, 0] and stale_asleep == [0, SUBSTEPS]
	var ok := (failures.is_empty() and scene_gaps.is_empty() and drivers.is_empty() and untold.is_empty() and not tellers.is_empty()
		and substep_checks == SUBSTEPS * scenes.size() and pattern_checks == PATTERNS.size() * scenes.size() and staged_checks > 0
		and not scenes.is_empty() and substep_checks > 0 and pattern_checks > 0
		and rest.size() == LiquidParityScenes.AT_REST.size() and stale_shown and not skipped_in_call.is_empty()
		and not skipped_by_cpu.is_empty() and times.size() == 4 and logged.is_empty() and released
		and edge_figures == EDGE_FIGURES and edge_checks == edge_wanted and edges.size() == EDGE_FIGURES.size()
		and passage_shown and box == box_wanted and fourth_shown)
	var shown := failures.slice(0, LISTED)
	var msg := ("expected every scene to show what it was chosen for and the twin's stage list to give the driver's states; no difference "
		+ "after the spigot's stage, the stages one by one and the turn of a substep, after any substep of the tick, or after the tick in "
		+ "any of the %d call patterns %s, on the %d states, the solver's live count, the verdict and the counts of substeps run and "
		+ "skipped the twin's; no difference after two substeps in one call or in two, a second substep that did not run showing in the "
		+ "particle words of every state whose second substep changes its particles or its pressure; the %d scenes at rest to get their "
		+ "particles and their pressure back from twelve substeps with the skip off, to stay asleep at the same mask with no dispatch "
		+ "recorded, to wake at a changed mask as the twin does, on a dry cell and on a pool cell whose particles then move, to hash the same with the skip on and off and to run every substep "
		+ "once their spigot is on; stale changed words to decide nothing (%s awake with them clear runs %d, %s asleep with them set skips %d); substeps skipped on the device within a "
		+ "call and by the CPU with no dispatch in some state; two substeps of the sandbox's %d particles to equal the twin's; the three states "
		+ "at the density's lower edge, [rho, inv_rho, the solve's weight sum, the pressure] = %s after the twin's first substep, equal to the twin's after "
		+ "the apply of their request, after the first substep's stages and its turn and after each of the tick's substeps (%d comparisons); "
		+ "%s's pool equal to the twin's after each substep of %d ticks by calls of one and after %d calls of twelve, with substeps that wait "
		+ "(only the tracer's credit stored), each followed by one that runs, and a sleep with the tracer in the floor row, its credit left "
		+ "over, substeps skipped by both drives, the passage's figures %s; the width box equal to the twin's after every tick's substeps and boundary, ending on [tick, "
		+ "the twin's hash, the device's, the twin's live, the device's, the twin's rises, the device's] = %s; %s after a whole substep stage by stage "
		+ "equal to the twin's, with a pair of its settle stage equal only in the fourth round; nothing "
		+ "logged and every solver released; got [the twin's fourth rounds, the device's stages run, equal] %s, got the passage's [waiting, followed by a substep run, the substep after which it slept, the "
		+ "tracer's row, its credit, skipped by calls of one, the twin's run and skipped by calls of twelve] %s, the width box %s, the edge's figures %s and %d comparisons, scene gaps %s, driver %s, %d difference(s)%s%s, %d staged, %d substep and %d pattern "
		+ "comparisons; a second substep tells by the particle words in %s; it cannot in: %s; it should and does not in %s; skipped on "
		+ "the device within a dispatched call in %s, by the CPU with no dispatch in %s; at rest %s; the twin's [run, skipped] under "
		+ "stale words %s; logged %s, released %s; the two-substep frame at 96x72 with %d particles, %d frames each: %s") % [
			PATTERNS.size(), str(PATTERNS.map(func(p: Array) -> String: return p[0])), scenes.size(), LiquidParityScenes.AT_REST.size(),
			STALE_AWAKE, SUBSTEPS, STALE_ASLEEP, SUBSTEPS, sandbox_start.state.live,
			str(EDGE_FIGURES), edge_wanted, PASSAGE_SCENE, PASSAGE_TICKS, PASSAGE_TICKS, str(passage_figures), str(box_wanted), FOURTH_ROUND_STATE, str(fourth), str(passage), str(box),
			str(edge_figures), edge_checks,
			str(scene_gaps), str(drivers), failures.size(), "" if failures.is_empty() else ", the first: ", "; ".join(shown),
			staged_checks, substep_checks, pattern_checks, str(tellers), "; ".join(silent), str(untold), str(skipped_in_call),
			str(skipped_by_cpu), str(rest), str(stale), str(logged.slice(0, LISTED)), str(released),
			sandbox_start.state.live, TIMED_FRAMES, "; ".join(times)]
	return {"name": TEST_NAME, "pass": ok, "msg": msg, "differences": failures}
