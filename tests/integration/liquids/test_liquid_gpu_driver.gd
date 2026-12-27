class_name TestLiquidGpuDriver
extends RefCounted
## Integration test, windowed (liquids design 2026-11-02, sections 5, 6.4
## and 6.7; exact P5; plan Task 20; the reviews of Task 18's M2 and M9):
## the substep driver of the GPU solver on fixtures whose counts are known
## by hand, and what it does when its bookkeeping and the device part.
## The twin's driver has unit tests that pin its rules (driver_skip_exact,
## driver_wakes_on_mask and the driver's case of changed_flag_fixed_point,
## tests/unit/test_liquid_surface.gd); the first three clauses here are
## those tests on the device, the same fixtures and the same figures.
## Headless there is no device and the test is skipped with a counted
## SKIP line (LiquidParity.device_or_skip), never a silent pass. The
## states against the twin through whole ticks are test_liquid_parity_
## tick.gd's.
##
## The quiet part: the engine logs nothing through clauses 1 to 8, 13 and
## 14 (nor in the last part of clause 10).
## 1. The exact skip (design 6.4, P5; the twin's driver_skip_exact). A 4x4
##    grid with the wall ring, the skip on and off, run_substeps(0, 12)
##    each: (a) with no particle the first substep runs (a fresh solver is
##    awake) and stores nothing, so with the skip on the rest of the call
##    is slept through on the device, 1 run and 11 skipped, and with it
##    off all 12 run; (b) with one water particle of SPAWN_AMOUNT_Q
##    resting on the floor of cell (1, 2), at (98_304, 196_607), the same
##    counts, the particle's six words (98_304, 196_607, 0, 0, 0, 0) on
##    both. The device's hash with the skip on is its hash with the skip
##    off in (a) and in (b), (b)'s differs from (a)'s, and each is the
##    hash of a twin run the same way.
## 2. The wake on a mask change (the twin's driver_wakes_on_mask). A 4x4
##    grid with the ring and no particle, uploaded over a state of another
##    mask (the mask the solver compares with is the one it last sent,
##    upload or set_obstacles): run_substeps(0, 1) runs (1, 0); (1, 1) is
##    skipped (1, 1); set_obstacles with the ring again, then (2, 1):
##    skipped (1, 2); set_obstacles with the ring and cell 5, then (3, 1):
##    runs (2, 2) and the device's obstacle[5] reads 1; (4, 1) is skipped
##    (2, 3): the substep that ran consumed the wake; and set_obstacles
##    with the ring and cell 5 again, then (5, 1): skipped (2, 4), the
##    changed mask being the same mask now. The counts are read after
##    every call, which tells the solver the verdict, so the four skipped
##    calls record no dispatch; the same six calls with nothing read
##    between them end at (2, 4) too, every call recorded and the device
##    sleeping through the four.
## 3. The verdict is the flag's (the driver's case of the twin's
##    changed_flag_fixed_point). A 4x4 grid with the ring and no
##    particle, changed[0] set by hand in the state uploaded: after
##    run_substeps(0, 1) the substep ran (1, 0), stage 1 cleared the word
##    and the flag reads 1 with both changed words 0; run_substeps(1, 1)
##    is skipped (1, 1). With one water particle at the centre of cell (1,
##    1), at rest: the substep moves it, to (98_304, 98_577) with vel_y
##    3276, the verdict is awake (changed[0] reads 1 behind the turned
##    flag), and run_substeps(1, 1) runs (2, 0).
## 4. What a call costs. A call of n substeps records 1 + n * 93
##    dispatches with the spigot off and 1 + n * 94 with it on (the
##    opening check and LiquidDispatchPlan.substep_rows, the settle
##    stage's 28 among a substep's 93 since settling amendment 3's Task
##    F9; the first law's 24 among 89 before it), whether the
##    device then runs the substeps or sleeps through them; a call the
##    solver knows asleep records none.
## 5. The live count's law (the review of Task 18's M2). A 6x5 state with
##    a spigot that appends three particles in one substep and two in
##    each of the next two, in turn (mercury at 3 * 2^20 + 4 a tick with a
##    carry of 11, at a tick and a run seed past one word): through a
##    whole tick in one call, in six and in twelve, 28 particles are
##    appended, and the solver's live count with nothing read back is the
##    twin's and the device's, and the state is the twin's.
## 6. A stage run alone never sleeps, and a call does. On the falling
##    particle's fixture uploaded asleep: run_stage of stage 14 moves the
##    particle as the twin's stage does, and run_substeps(0, 1) changes
##    nothing, records no dispatch and counts a skipped substep. And a
##    turn run alone leaves the verdict the device's: the fixture uploaded
##    asleep again, the nineteen stages and the turn run one by one (the
##    particle falls, so the turn's verdict is awake), then
##    run_substeps(1, 1) runs, where a solver that still held the
##    uploaded verdict would skip it: 2 run with the turn's, none skipped.
## 7. The counts pass a word. With the low word of the device's count of
##    substeps run set to 2^32 - 1 behind the solver, one substep run
##    reads 2^32; the count of substeps skipped likewise.
## 8. The store's rule (design 6.4; rulings R17 and R18), which the
##    verdict stands on: the grid include's set_particle, run from a stage
##    compiled from a text on a device of the test's own, against
##    LiquidState.set_particle. For each of a particle's sixteen words,
##    at either flag: a store of the value the word holds changes nothing
##    and sets no changed word; a store of another value changes that
##    word alone and sets changed[flag], and only that word of the two,
##    exactly when the word is a motion word (the position, the velocity,
##    the substance, the kind, the amount, the two carries and the sink
##    credit, word 14, W_SINK_CREDIT: ten of the sixteen, the mask 0x707F
##    of the settling design 6.1 and rulings R177 and R178; the energy, the
##    solutes and the reserved word 15 ride on the particle and set
##    nothing).
##
## The loud part: each fault is an error the engine logs (the run prints
## them: they are the test's own), counted line by line.
## 9. A live count that is too small is loud, not partial (M2). On a
##    state of three particles the solver's own count is set to 1 behind
##    it, and run_substeps(0, 2) is recorded over one slot: the call's
##    opening check finds the device holding more, no stage of either
##    substep runs, and the state comes back word for word as it went up
##    with neither count moved; the read is one error that names the
##    fault and both counts, after which the solver holds the device's
##    count and the same call runs and equals the twin's two substeps.
## 10. A spawn the dispatches do not cover is refused whole. With the
##    spigot on at two particles a substep and the solver's copy of its
##    rate set behind it to one a substep, the call's dispatches cover
##    half of each spawn: the spigot's stage appends nothing and changes
##    no word, the substep runs on the particles there are (the state is
##    the twin's stages run on it without the spigot's, the flag turned),
##    the turn makes the refusal a fault, and no stage of the call's
##    second substep runs, the spigot's among them, although its
##    dispatches would by then cover a spawn: 1 run, 0 skipped, one error
##    that names it. And the other way round, quietly: with the
##    spigot off on the device and the solver's copy saying on, the
##    spigot's stage is dispatched and pours nothing (the device's word
##    decides, as the twin's `on` does): two substeps equal the twin's
##    with the spigot off, nothing is logged, and the read gives the
##    solver the device's count back.
## 11. The capacity. On a 3x3 grid (144 slots) holding 143 particles with
##    the spigot on at a particle a substep, run_substeps(0, 2) would
##    append past the capacity: it is refused before anything is
##    recorded, one error, no dispatch, the state as it was. (The twin's
##    buffer grows without bound; what a full pool does to a spawn is the
##    boundary's ruling, plan Task 21.) run_substeps(0, 1) fills the last
##    slot and equals the twin's substep; then run_stage of the spigot's
##    stage alone is refused the same way.
## 12. A spawn the solver did not record is loud too (ruling R112 of
##    2026-11-11; Task 20's fix round 1, the source review's M3), clause
##    10's mirror, on a device that has poured (its fix round 2, the
##    re-review's I1: the mark is a substep's, and the turn that reads it
##    clears it). With the spigot on at a particle a substep, one substep
##    is recorded with its spigot stage, beside the twin: it spawns, live
##    4, and its turn takes the mark. Then the solver's copy of `on` is
##    set off behind it, and a call of two holds no spigot stage: its
##    first substep runs on the particles there are, without its spawn
##    (the state is the twin's after its one substep with its stages run
##    on it without the spigot's, the flag turned), its turn finds the
##    device's spigot on and no mark of its stage, the mark of the substep
##    before being cleared, and makes that a fault, and no stage of its
##    second substep runs: 2 run in all, 0 skipped, the device's live
##    count 4, one error at the read that names it; the read mends the
##    solver's copy, and one more substep spawns: live 5.
## 15. The mark's roads (Task 20's fix round 2, the re-review's M8). The
##    spigot's stage run alone leaves its mark, no turn following it: an
##    upload clears it, a load clears it (it uploads), a read that finds
##    no fault leaves it, and the read of a fault clears it with the
##    fault. On the three particles with the spigot on, the device's
##    [fault, mark] read after each step (driver_words, a read that takes
##    and clears nothing): [0, MARK_RAN] after the stage alone, [0, 0]
##    after an upload, [0, MARK_RAN] after the stage again, [0, 0] after a
##    load of the solver's own save, [0, MARK_RAN] after the stage and a
##    read of the verdict, [FAULT_LIVE, MARK_RAN] after a call the opening
##    check halts (the solver's count set to 1 behind it), and [0, 0]
##    after the read that reports it: one error, and none before it.
## And, in the quiet part:
## 13. Awake after a load (exact P5; the tests review's M1). The resting
##    particle's fixture with its twin put asleep, the device where it
##    stands (asleep, the verdict known to the solver); both load the
##    twin's own save and run twelve substeps in one call: a loaded solver
##    runs its next substep, which maps the resting state to itself, so 1
##    runs and 11 are skipped on both sides, the state the twin's.
## 14. A spigot that is on with nothing to spawn makes no fault (ruling
##    R112; Task 20's fix round 2, the re-review's I1): its stage leaves
##    the mark whatever it appended. The spigot's fixture on at a rate of
##    0 with a carry of 7 (a twelfth of 7 is no quantum, so nothing is
##    appended and the carry stays 7; CellTick hands such a spigot when
##    the nozzle's cell or the pool has no room), two substeps in one call
##    beside the twin: no fault and no mark on the device after them, 2
##    run and none skipped on both sides (a spigot that is on never
##    sleeps), three particles on both, the state the twin's.
## 16. The sink credit through a save on the device (the settling design
##    6.9 and 9.3; the settling plan's Task 20: the twin's
##    settle_save_load_mid_passage on the device). sink:1's pool
##    (SettlingScenes.build_twin("sink:1"), at the run seed 1), the
##    device where the twin stands: twelve substeps in one call, the
##    tick's, bring the tracer's credit to 12 * 5056 = 60_672 in the
##    surface row, 4, short of a cell, and the device's own save is taken
##    there, in mid-passage. The device runs twelve more; a second
##    solver, where a fresh twin of the same grid stands, loads the save
##    and runs the same twelve. Both read the tracer in row 5 with the
##    credit 55_808 and the hash the twin's continued and uninterrupted
##    runs both pin, TestLiquidSettleScenes.SAVE_HASH: the credit, word
##    14, goes through the device's save and load whole.
## Break: sleep on the device without the wake, with the spigot on or
## with the skip off; read the verdict of a skipped substep; wake on the
## same mask; skip a call whose verdict was not read; run a part of the
## particles when the count is stale; append what the dispatches do not
## cover; run a substep whose spawn was not recorded in silence; keep the
## spigot's mark past its substep's turn; leave no mark when the stage
## had nothing to append; clear a fault and leave the mark; keep the
## verdict through a load; add to a count in one word; or leave the sink
## credit out of the device's save or its load.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const TEST_NAME := "liquid_gpu_driver"

const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const LIQUID := LiquidConstants.KIND_LIQUID
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
## The run seed of the fixtures (the twin's tests use 1).
const SEED := 1
## The solver's members that hold the CPU's side of the driver and the
## frame (LiquidGpuFrame, whose write is the door for words to a buffer):
## clauses 7, 9, 10, 12 and 15 reach behind the solver through them, to
## set what no caller can.
const DRIVER_MEMBER := "_drv"
const FRAME_MEMBER := "_frame"
## Clause 8's stage as its text: the grid include's store on particle 0,
## the word the push block's `part` names taking the value its `substep`
## carries. It binds what the store and the driver's section read.
const STORE_STAGE := """#[compute]
#version 450

layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict buffer Changed { int changed[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
#define LIQUID_GRID_DRIVER
#define LIQUID_GRID_STORE
#include "liquid_grid.glslinc"

void main() {
    set_particle(0, k.part, k.substep);
}
"""
## The value every word of clause 8's particle holds, and the other value
## stored over it (both inside an amount's range, which the twin's store
## asserts).
const HELD := 7
const OTHER := 9


static func run_test(_tree: SceneTree) -> Dictionary:
	var skip := LiquidParity.device_or_skip()
	if not skip.is_empty():
		skip["name"] = TEST_NAME
		return skip
	return check()


static func ring_state() -> LiquidState:
	## The 4x4 fixture of the twin's driver tests: the wall ring, no
	## particle.
	return L.state(4, 4)


static func resting_state() -> LiquidState:
	## driver_skip_exact's (b): one water particle of SPAWN_AMOUNT_Q on the
	## floor of cell (1, 2), at (98_304, 3 * POS_ONE - 1) with velocity 0.
	var s := ring_state()
	L.add(s, POS_ONE + HALF, 3 * POS_ONE - 1, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	return s


static func falling_state() -> LiquidState:
	## changed_flag_fixed_point's falling particle: one water particle of
	## SPAWN_AMOUNT_Q at the centre of cell (1, 1), at rest.
	var s := ring_state()
	L.add(s, POS_ONE + HALF, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	return s


static func six_words(s: LiquidState, i: int) -> Array[int]:
	## Position, velocity and carries of particle i; six -1 when there is
	## no such particle or no state.
	if s == null or i >= s.live:
		return [-1, -1, -1, -1, -1, -1]
	return [s.particle(i, LiquidConstants.W_POS_X), s.particle(i, LiquidConstants.W_POS_Y), s.particle(i, LiquidConstants.W_VEL_X),
		s.particle(i, LiquidConstants.W_VEL_Y), s.particle(i, LiquidConstants.W_CARRY_X), s.particle(i, LiquidConstants.W_CARRY_Y)]


static func skip_exact(gpu: LiquidGpuSolver, failures: PackedStringArray) -> Array[int]:
	## Clause 1. Returns [run, skipped] of (a) skip on, (a) skip off, (b)
	## skip on, (b) skip off, then the particle's six words on both.
	var got: Array[int] = []
	var hashes: Array[int] = []
	var twin_hashes: Array[int] = []
	var words: Array[int] = []
	for state: LiquidState in [ring_state(), resting_state()]:
		for skip_on: bool in [true, false]:
			var twin := LiquidParity.twin_over(LiquidParity.copy_of(state), L.props(), SEED, 0)
			twin.skip_enabled = skip_on
			LiquidParity.stand_at(gpu, twin)
			var base := LiquidParity.counts_of(gpu)
			twin.run_substeps(0, SUBSTEPS)
			gpu.run_substeps(0, SUBSTEPS)
			got.append_array(LiquidParity.grown(gpu, base))
			hashes.append(gpu.state_hash())
			twin_hashes.append(twin.state_hash())
			if state.live > 0:
				words.append_array(six_words(gpu.download_state(), 0))
	got.append_array(words)
	if hashes != twin_hashes:
		failures.append("the exact skip: the device's hashes %s are not the twin's %s" % [str(hashes), str(twin_hashes)])
	if hashes[0] != hashes[1] or hashes[2] != hashes[3] or hashes[0] == hashes[2] or hashes[0] == 0:
		failures.append("the exact skip: the device's hashes with the skip on and off, empty and with the particle, are %s: each pair must be equal and the pairs different" % str(hashes))
	return got


static func wakes_on_mask(gpu: LiquidGpuSolver, read_between: bool) -> Array[int]:
	## Clause 2: the six calls, the counts' growth read after each when
	## read_between (then the device's obstacle[5] after the fourth), else
	## read once at the end. The last entry is the dispatches the six
	## calls recorded.
	var ring := ring_state()
	var changed_mask := ring.obstacle.duplicate()
	changed_mask[5] = 1
	var other := ring_state()
	other.obstacle = changed_mask.duplicate()
	gpu.skip_enabled = true
	gpu.upload_state(other)
	gpu.upload_state(ring)
	var base := LiquidParity.counts_of(gpu)
	var recorded := gpu.dispatches_recorded()
	var got: Array[int] = []
	for k in range(6):
		if k == 2:
			gpu.set_obstacles(ring.obstacle.duplicate())
		elif k == 3 or k == 5:
			gpu.set_obstacles(changed_mask.duplicate())
		gpu.run_substeps(k, 1)
		if read_between:
			got.append_array(LiquidParity.grown(gpu, base))
			if k == 3:
				var s := gpu.download_state()
				got.append(-1 if s == null else s.obstacle[5])
	if not read_between:
		got.append_array(LiquidParity.grown(gpu, base))
	got.append(gpu.dispatches_recorded() - recorded)
	return got


static func verdict_is_the_flags(gpu: LiquidGpuSolver) -> Array[int]:
	## Clause 3. Returns the empty state's [run, skipped, flag, changed[0],
	## changed[1]] after one substep and its counts after a second call,
	## then the falling particle's [flag, the changed word behind it, its
	## six words] after one substep and the counts after a second call.
	var got: Array[int] = []
	var stale := ring_state()
	stale.changed[0] = 1
	gpu.skip_enabled = true
	gpu.upload_state(stale)
	var base := LiquidParity.counts_of(gpu)
	gpu.run_substeps(0, 1)
	got.append_array(LiquidParity.grown(gpu, base))
	var s := gpu.download_state()
	got.append_array([-1, -1, -1] if s == null else [s.flag, s.changed[0], s.changed[1]])
	gpu.run_substeps(1, 1)
	got.append_array(LiquidParity.grown(gpu, base))
	gpu.upload_state(falling_state())
	base = LiquidParity.counts_of(gpu)
	gpu.run_substeps(0, 1)
	s = gpu.download_state()
	got.append_array([-1, -1] if s == null else [s.flag, s.changed[1 - s.flag]])
	got.append_array(six_words(s, 0))
	gpu.run_substeps(1, 1)
	got.append_array(LiquidParity.grown(gpu, base))
	return got


static func pouring_state() -> LiquidState:
	## Clause 5's state: the particle states' spigot fixture pouring
	## mercury at 3 * 2^20 + 4 a tick with a carry of 11, aimed (30_000,
	## -40_000): 6x5 with three particles of water, the spigot on.
	return LiquidParticleStates.spigot_state(H.MERCURY, 3 * FixedMath.FRAC_ONE + 4, 11, 30_000, -40_000, true)


static func call_costs(gpu: LiquidGpuSolver, pour: LiquidGpuSolver) -> Array[int]:
	## Clause 4. The dispatches recorded by: a call of 3 substeps on the
	## awake falling particle; a call of 2 on the empty state, awake, whose
	## second substep the device sleeps through; a call of 2 on it once the
	## verdict was read (asleep); and, on the pouring solver, a call of 2
	## with the spigot on.
	var got: Array[int] = []
	gpu.skip_enabled = true
	gpu.upload_state(falling_state())
	var recorded := gpu.dispatches_recorded()
	gpu.run_substeps(0, 3)
	got.append(gpu.dispatches_recorded() - recorded)
	gpu.upload_state(ring_state())
	recorded = gpu.dispatches_recorded()
	gpu.run_substeps(0, 2)
	got.append(gpu.dispatches_recorded() - recorded)
	gpu.read_verdict()
	recorded = gpu.dispatches_recorded()
	gpu.run_substeps(2, 2)
	got.append(gpu.dispatches_recorded() - recorded)
	pour.upload_state(pouring_state())
	recorded = pour.dispatches_recorded()
	pour.run_substeps(0, 2)
	got.append(pour.dispatches_recorded() - recorded)
	return got


static func live_law(pour: LiquidGpuSolver, tick: int, failures: PackedStringArray) -> Array[int]:
	## Clause 5: the pouring state through a tick in one call, in six and
	## in twelve. Returns, per pattern, the twin's live count at the end
	## and the particles the tick appended.
	var got: Array[int] = []
	for sizes: Array in [[12], [2, 2, 2, 2, 2, 2], [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]]:
		var twin := LiquidParity.twin_over(pouring_state(), L.props(), pour_seed(), tick)
		LiquidParity.stand_at(pour, twin)
		var began := twin.live_count()
		var first := 0
		for size: int in sizes:
			twin.run_substeps(first, size)
			pour.run_substeps(first, size)
			first += size
		var counted := pour.live_count()
		var read := pour.download_state()
		var label := "the live count's law, %d call(s)" % sizes.size()
		if counted != twin.live_count() or read == null or read.live != counted:
			failures.append("%s: the solver counts %d particles with nothing read back, the device holds %d, the twin %d" % [
				label, counted, -1 if read == null else read.live, twin.live_count()])
		var difference := LiquidParity.compare(twin.state, read)
		if difference != "equal":
			failures.append("%s: %s" % [label, difference])
		got.append_array([twin.live_count(), twin.live_count() - began])
	return got


static func pour_seed() -> int:
	## The pouring solver's run seed and tick: past one word each, as the
	## particle states' case of the same spigot.
	return (5 << 32) + 42


static func alone_never_sleeps(gpu: LiquidGpuSolver, failures: PackedStringArray) -> Array[int]:
	## Clause 6. Returns the particle's six words after stage 14 run alone
	## on the fixture uploaded asleep, then [run, skipped, dispatches
	## recorded] of run_substeps(0, 1) on it uploaded asleep again and the
	## particle's six words after it, then [run, skipped] after the
	## substep run stage by stage with its turn and a call of one after it.
	var got: Array[int] = []
	var twin := LiquidParity.copy_of(falling_state())
	gpu.skip_enabled = true
	gpu.upload_state(twin, true, false)
	LiqAdvect.run(twin)
	gpu.run_stage("liq_advect")
	var moved := gpu.download_state()
	var difference := LiquidParity.compare(twin, moved)
	if difference != "equal":
		failures.append("a stage run alone on a solver asleep: %s" % difference)
	got.append_array(six_words(moved, 0))
	gpu.upload_state(falling_state(), true, false)
	var base := LiquidParity.counts_of(gpu)
	var recorded := gpu.dispatches_recorded()
	gpu.run_substeps(0, 1)
	got.append_array(LiquidParity.grown(gpu, base))
	got.append(gpu.dispatches_recorded() - recorded)
	got.append_array(six_words(gpu.download_state(), 0))
	gpu.upload_state(falling_state(), true, false)
	base = LiquidParity.counts_of(gpu)
	for stage_name in LiquidDispatchPlan.SUBSTEP_STAGES:
		gpu.run_stage(stage_name)
	gpu.run_stage(LiquidDispatchPlan.TURN)
	gpu.run_substeps(1, 1)
	got.append_array(LiquidParity.grown(gpu, base))
	return got


static func counts_pass_a_word(gpu: LiquidGpuSolver) -> Array[int]:
	## Clause 7. The low words of the device's two counts are set to 2^32 -
	## 1 behind the solver (their high words to 0), then one substep is run
	## on the empty fixture, awake, and one more is slept through on the
	## device. Returns the two counts read after.
	gpu.skip_enabled = true
	gpu.upload_state(ring_state())
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	frame.write(LiquidGpuFrame.DRIVER, PackedInt32Array([-1, 0, -1, 0]), LiquidSubstepDriver.D_RUN_LO)
	var here := gpu.substeps_skipped() - LiquidMath.MASK32
	gpu.upload_state(ring_state())
	gpu.run_substeps(0, 2)
	return [gpu.substeps_run(), gpu.substeps_skipped() - here]


static func store_rule(failures: PackedStringArray) -> Array[int]:
	## Clause 8. Returns [the cases run, the stores of another value that
	## set a changed word in the twin, the stores of the held value that set
	## one]; a case in which the device's particle or changed words are not
	## the twin's is appended to the failures.
	var rd := RenderingServer.create_local_rendering_device()
	var words := LiquidConstants.PARTICLE_WORDS
	var sizes: Array[int] = [LiquidGpuFrame.SCALAR_WORDS, words, 2, LiquidSubstepDriver.WORDS]
	var stage := LiquidParity.text_stage(rd, "driver_store", STORE_STAGE, sizes)
	if stage.is_empty():
		failures.append("the store's rule: the stage did not compile")
		rd.free()
		return []
	var buffers: Array[RID] = stage["buffers"]
	var block := LiquidGpuFrame.push_words(3, 3, L.props().size(), LiquidGpuFrame.capacity_of(3, 3), SEED).to_byte_array()
	var held := PackedInt32Array()
	held.resize(words)
	held.fill(HELD)
	var cases := 0
	var set_by_other := 0
	var set_by_held := 0
	for flag in range(2):
		for word in range(words):
			for value: int in [HELD, OTHER]:
				var twin := LiquidState.new(3, 3, L.props().size())
				twin.append_particle(held)
				twin.flag = flag
				twin.set_particle(0, word, value)
				if twin.changed != PackedInt32Array([0, 0]):
					if value == OTHER:
						set_by_other += 1
					else:
						set_by_held += 1
				var scalars := PackedInt32Array()
				scalars.resize(LiquidGpuFrame.SCALAR_WORDS)
				scalars.fill(0)
				scalars[LiquidGpuFrame.SCALARS.find("live")] = 1
				scalars[LiquidGpuFrame.SCALARS.find("flag")] = flag
				rd.buffer_update(buffers[0], 0, scalars.size() * 4, scalars.to_byte_array())
				rd.buffer_update(buffers[1], 0, words * 4, held.to_byte_array())
				rd.buffer_update(buffers[2], 0, 8, PackedInt32Array([0, 0]).to_byte_array())
				block.encode_s32(LiquidGpuFrame.PUSH_PART_WORD * 4, word)
				block.encode_s32(LiquidGpuFrame.PUSH_SUBSTEP_WORD * 4, value)
				LiquidParity.dispatch_text_stage(rd, stage, block, 1)
				var particle := rd.buffer_get_data(buffers[1]).to_int32_array()
				var changed := rd.buffer_get_data(buffers[2]).to_int32_array()
				cases += 1
				if particle != twin.particles or changed != twin.changed:
					failures.append("the store's rule: word %d, flag %d, the value %d over %d: the twin's particle %s and changed words %s, the device's %s and %s" % [
						word, flag, value, HELD, str(twin.particles), str(twin.changed), str(particle), str(changed)])
	LiquidParity.free_text_stage(rd, stage)
	rd.free()
	return [cases, set_by_other, set_by_held]


static func three_particles(on: bool) -> LiquidState:
	## The particle states' spigot fixture with the scenes' rate, a
	## particle a substep: 6x5 with three particles of water.
	return LiquidParticleStates.spigot_state(H.WATER, L.POUR_RATE_Q, 0, 0, L.POUR_AIM_Y_Q, on)


static func stale_small_live(gpu: LiquidGpuSolver, counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 9. Returns [the lines logged by the call itself, the lines
	## logged by the read after it, run, skipped, the solver's live count
	## after the read, the lines logged by the call made again].
	var s := three_particles(false)
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), SEED, 0)
	gpu.skip_enabled = true
	gpu.upload_state(s)
	var base := LiquidParity.counts_of(gpu)
	var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
	drv.live = 1
	var lines := counter.count()
	gpu.run_substeps(0, 2)
	gpu.settle()
	var by_call := counter.count() - lines
	lines = counter.count()
	var back := gpu.download_state()
	var by_read := counter.logged(lines)
	var untouched := LiquidParity.compare(s, back)
	if untouched != "equal":
		failures.append("a live count that is too small: the state did not come back as it went up: %s" % untouched)
	if by_read.size() != 1 or not by_read[0].contains("a call of substeps was halted: the device holds more particles than the dispatches covered (its opening check covered 1 particles, the device holds 3)"):
		failures.append("a live count that is too small: the read logged %s, not the one fault with both counts" % str(by_read))
	var got: Array[int] = [by_call, by_read.size()]
	got.append_array(LiquidParity.grown(gpu, base))
	got.append(gpu.live_count())
	lines = counter.count()
	twin.run_substeps(0, 2)
	gpu.run_substeps(0, 2)
	var difference := LiquidParity.compare(twin.state, gpu.download_state())
	if difference != "equal":
		failures.append("a live count that is too small, the call made again after the read: %s" % difference)
	got.append(counter.count() - lines)
	return got


static func spawn_refused(gpu: LiquidGpuSolver, counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 10. Returns [the lines the read logged, run, skipped, the
	## device's live count, the solver's live count after the read, the
	## live count after a call of one substep made after it]. The device's
	## spigot pours two particles of SPAWN_AMOUNT_Q a substep (24 of them a
	## tick, no remainder and no carry) and the solver's copy of the rate
	## is set to half of it, one particle a substep.
	var s := LiquidParticleStates.spigot_state(H.WATER, 2 * SUBSTEPS * SPAWN, 0, 0, L.POUR_AIM_Y_Q, true)
	var expected := LiquidParity.copy_of(s)
	LiquidParityScenes.run_twin_stages(expected, LiquidParityScenes.twin_stages().size())
	expected.flag = 1 - expected.flag
	gpu.skip_enabled = true
	gpu.upload_state(s)
	var base := LiquidParity.counts_of(gpu)
	var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
	drv.spigot_rate = SUBSTEPS * SPAWN
	var lines := counter.count()
	gpu.run_substeps(0, 2)
	var back := gpu.download_state()
	var by_read := counter.logged(lines)
	var difference := LiquidParity.compare(expected, back)
	if difference != "equal":
		failures.append("a spawn the dispatches do not cover: the state is not the substep's without the spawn: %s" % difference)
	if by_read.size() != 1 or not by_read[0].contains("the spigot would have appended more particles than the dispatches covered"):
		failures.append("a spawn the dispatches do not cover: the read logged %s, not the one fault" % str(by_read))
	var got: Array[int] = [by_read.size()]
	got.append_array(LiquidParity.grown(gpu, base))
	got.append(-1 if back == null else back.live)
	got.append(gpu.live_count())
	gpu.run_substeps(1, 1)
	var after := gpu.download_state()
	got.append(-1 if after == null else after.live)
	return got


static func off_pours_nothing(gpu: LiquidGpuSolver, counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 10's other half. Returns [the lines logged, the dispatches the
	## call of two recorded, the solver's live count before the read, the
	## device's, the solver's after the read].
	var s := three_particles(false)
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), SEED, 0)
	gpu.skip_enabled = true
	gpu.upload_state(s)
	var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
	drv.spigot_on = true
	var lines := counter.count()
	var recorded := gpu.dispatches_recorded()
	twin.run_substeps(0, 2)
	gpu.run_substeps(0, 2)
	var got: Array[int] = [0, gpu.dispatches_recorded() - recorded, gpu.live_count()]
	var back := gpu.download_state()
	var difference := LiquidParity.compare(twin.state, back)
	if difference != "equal":
		failures.append("a spigot that is off on the device and on in the solver's copy: %s" % difference)
	got[0] = counter.count() - lines
	got.append(-1 if back == null else back.live)
	got.append(gpu.live_count())
	return got


static func spawn_unrecorded(gpu: LiquidGpuSolver, counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 12. Returns [the lines the call of two logged, the lines the
	## read logged, run, skipped, the device's live count, the solver's
	## after the read, the live count after one more substep], the counts
	## from before the substep recorded whole. The device's spigot pours a
	## particle a substep; one substep is recorded with its spigot stage,
	## then the solver's copy of `on` is set off behind it, so the
	## dispatches of the call of two hold no spigot stage.
	var twin := LiquidParity.twin_over(three_particles(true), L.props(), SEED, 0)
	LiquidParity.stand_at(gpu, twin)
	var base := LiquidParity.counts_of(gpu)
	twin.run_substeps(0, 1)
	gpu.run_substeps(0, 1)
	var expected := LiquidParity.copy_of(twin.state)
	LiquidParityScenes.run_twin_stages(expected, LiquidParityScenes.twin_stages().size())
	expected.flag = 1 - expected.flag
	var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
	drv.spigot_on = false
	var lines := counter.count()
	gpu.run_substeps(1, 2)
	gpu.settle()
	var by_call := counter.count() - lines
	lines = counter.count()
	var back := gpu.download_state()
	var by_read := counter.logged(lines)
	var difference := LiquidParity.compare(expected, back)
	if difference != "equal":
		failures.append("a spawn the solver did not record: the state is not the twin's substep and then a substep without the spawn: %s" % difference)
	if by_read.size() != 1 or not by_read[0].contains("the device's spigot is on and the substep's dispatches held no spigot stage"):
		failures.append("a spawn the solver did not record: the read logged %s, not the one fault" % str(by_read))
	var got: Array[int] = [by_call, by_read.size()]
	got.append_array(LiquidParity.grown(gpu, base))
	got.append(-1 if back == null else back.live)
	got.append(gpu.live_count())
	gpu.run_substeps(2, 1)
	var after := gpu.download_state()
	got.append(-1 if after == null else after.live)
	return got


static func mark_roads(gpu: LiquidGpuSolver, counter: ErrorCounter) -> Array[int]:
	## Clause 15. Returns the device's [fault, mark] after the spigot's
	## stage alone, after an upload, after the stage again, after a load of
	## the solver's own save, after the stage and a read of the verdict,
	## after a call the opening check halts and after the read of that
	## fault, then [the lines logged before that read, the lines it logged].
	var s := three_particles(true)
	var got: Array[int] = []
	var lines := counter.count()
	gpu.skip_enabled = true
	gpu.upload_state(LiquidParity.copy_of(s))
	gpu.run_stage(LiquidDispatchPlan.SPIGOT, 0)
	got.append_array(fault_and_mark(gpu))
	gpu.upload_state(LiquidParity.copy_of(s))
	got.append_array(fault_and_mark(gpu))
	gpu.run_stage(LiquidDispatchPlan.SPIGOT, 0)
	got.append_array(fault_and_mark(gpu))
	gpu.load(gpu.save())
	got.append_array(fault_and_mark(gpu))
	gpu.run_stage(LiquidDispatchPlan.SPIGOT, 0)
	gpu.read_verdict()
	got.append_array(fault_and_mark(gpu))
	var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
	drv.live = 1
	gpu.run_substeps(1, 1)
	got.append_array(fault_and_mark(gpu))
	var before := counter.count() - lines
	lines = counter.count()
	gpu.read_verdict()
	var by_read := counter.count() - lines
	got.append_array(fault_and_mark(gpu))
	got.append_array([before, by_read])
	return got


static func fault_and_mark(gpu: LiquidGpuSolver) -> Array[int]:
	## The device's fault word and its spigot's mark, read with nothing
	## taken or cleared (LiquidGpuSolver.driver_words); two -1 when the
	## device fails the read.
	var words := gpu.driver_words()
	if words.size() != LiquidSubstepDriver.WORDS:
		return [-1, -1]
	return [words[LiquidSubstepDriver.D_FAULT], words[LiquidSubstepDriver.D_SPIGOT_MARK]]


static func nothing_to_spawn(pour: LiquidGpuSolver, failures: PackedStringArray) -> Array[int]:
	## Clause 14. Returns the device's [fault, mark, run, skipped] after two
	## substeps of a spigot that is on at a rate of 0 with a carry of 7,
	## then the twin's [run, skipped], the twin's live count and carry and
	## the device's live count.
	var s := LiquidParticleStates.spigot_state(H.WATER, 0, 7, 0, L.POUR_AIM_Y_Q, true)
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), pour_seed(), 0)
	LiquidParity.stand_at(pour, twin)
	var base_twin := LiquidParity.counts_of(twin)
	var base := LiquidParity.counts_of(pour)
	twin.run_substeps(0, 2)
	pour.run_substeps(0, 2)
	var got: Array[int] = fault_and_mark(pour)
	got.append_array(LiquidParity.grown(pour, base))
	got.append_array(LiquidParity.grown(twin, base_twin))
	var back := pour.download_state()
	var difference := LiquidParity.compare(twin.state, back)
	if difference != "equal":
		failures.append("a spigot that is on with nothing to spawn: %s" % difference)
	var carry: int = twin.state.spigot["carry"]
	got.append_array([twin.state.live, carry, -1 if back == null else back.live])
	return got


static func load_wakes(gpu: LiquidGpuSolver, failures: PackedStringArray) -> Array[int]:
	## Clause 13. Returns the twin's [run, skipped] of a call of twelve
	## made after it loaded its own save asleep, then the device's.
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(resting_state()), L.props(), SEED, 0)
	twin.set(LiquidParity.TWIN_ASLEEP, true)
	LiquidParity.stand_at(gpu, twin)
	var data := twin.save()
	twin.load(data)
	gpu.load(data)
	var base_twin := LiquidParity.counts_of(twin)
	var base_gpu := LiquidParity.counts_of(gpu)
	twin.run_substeps(0, SUBSTEPS)
	gpu.run_substeps(0, SUBSTEPS)
	var got: Array[int] = LiquidParity.grown(twin, base_twin)
	got.append_array(LiquidParity.grown(gpu, base_gpu))
	var difference := LiquidParity.compare(twin.state, gpu.download_state())
	if difference != "equal":
		failures.append("awake after a load: %s" % difference)
	return got


static func capacity_refused(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 11. Returns [the lines the call of two logged, the dispatches
	## it recorded, the live count after it, the lines the call of one
	## logged, the live count after it, the lines the spigot's stage alone
	## logged, the live count after it, whether the solver was released].
	var s := LiquidState.new(3, 3, L.props().size())
	s.set_substance_table(L.props())
	var capacity := LiquidGpuFrame.capacity_of(3, 3)
	for i in range(capacity - 1):
		L.add(s, POS_ONE + (i * 397) % POS_ONE, 2 * POS_ONE + (i * 211) % POS_ONE, 0, 0, H.WATER, LIQUID, 7000, 4000)
	s.spigot = {"on": true, "x_q": POS_ONE + HALF, "y_q": HALF, "vel_x_q": 0, "vel_y_q": L.POUR_AIM_Y_Q, "substance": H.WATER,
		"rate_q": L.POUR_RATE_Q, "carry": 0}
	var gpu := LiquidGpuSolver.new()
	gpu.setup(3, 3, L.props(), SEED)
	if not gpu.available():
		failures.append("the capacity: the solver has no device after setup")
		return []
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), SEED, 0)
	LiquidParity.stand_at(gpu, twin)
	var lines := counter.count()
	var recorded := gpu.dispatches_recorded()
	gpu.run_substeps(0, 2)
	var by_two := counter.logged(lines)
	var got: Array[int] = [by_two.size(), gpu.dispatches_recorded() - recorded]
	var kept := LiquidParity.compare(s, gpu.download_state())
	if kept != "equal":
		failures.append("the capacity: the refused call changed the state: %s" % kept)
	if by_two.size() != 1 or not by_two[0].contains("the spigot would append 2 particles in the substeps 0 to 1, past the capacity of %d (%d are held); no substep is run" % [capacity, capacity - 1]):
		failures.append("the capacity: the call of two logged %s, not the one refusal" % str(by_two))
	got.append(gpu.live_count())
	lines = counter.count()
	twin.run_substeps(0, 1)
	gpu.run_substeps(0, 1)
	got.append(counter.count() - lines)
	var filled := LiquidParity.compare(twin.state, gpu.download_state())
	if filled != "equal":
		failures.append("the capacity: the call of one that fills the last slot: %s" % filled)
	got.append(gpu.live_count())
	lines = counter.count()
	gpu.run_stage(LiquidDispatchPlan.SPIGOT, 1)
	var by_stage := counter.logged(lines)
	if by_stage.size() != 1 or not by_stage[0].contains("the spigot would append 1 particles, past the capacity of %d (%d are held); the stage is not run" % [capacity, capacity]):
		failures.append("the capacity: the spigot's stage alone logged %s, not the one refusal" % str(by_stage))
	got.append(by_stage.size())
	got.append(gpu.live_count())
	gpu.cleanup()
	got.append(0 if gpu.available() else 1)
	return got


static func save_mid_passage(failures: PackedStringArray) -> Array[int]:
	## Clause 16. Returns [the tracer's row and credit at the save, at the
	## end of the device's uninterrupted run, at the end of the loaded
	## solver's, the two hashes]; empty when a solver has no device.
	var start := SettlingScenes.build_twin("sink:1")
	var tracer := LiquidParity.sink_tracer(start, "the credit through a save", failures)
	if tracer < 0:
		return []
	var whole := LiquidGpuSolver.new()
	whole.setup(start.state.width, start.state.height, L.props(), SEED)
	if not whole.available():
		failures.append("the credit through a save: the solver has no device after setup")
		return []
	LiquidParity.stand_at(whole, start)
	whole.run_substeps(0, TestLiquidSettleScenes.SAVE_AT)
	var at_save := whole.download_state()
	var data := whole.save()
	whole.run_substeps(0, TestLiquidSettleScenes.SAVE_MORE)
	var at_end := whole.download_state()
	var hash_whole := whole.state_hash()
	whole.cleanup()
	var loaded := LiquidGpuSolver.new()
	loaded.setup(start.state.width, start.state.height, L.props(), SEED)
	if not loaded.available():
		failures.append("the credit through a save: the second solver has no device after setup")
		return []
	LiquidParity.stand_at(loaded, TestLiquidProbes._fresh())
	loaded.load(data)
	loaded.run_substeps(0, TestLiquidSettleScenes.SAVE_MORE)
	var loaded_end := loaded.download_state()
	var hash_loaded := loaded.state_hash()
	loaded.cleanup()
	var got: Array[int] = []
	for s: LiquidState in [at_save, at_end, loaded_end]:
		got.append(s.cell_of_particle(tracer) / s.width)
		got.append(s.particle(tracer, LiquidConstants.W_SINK_CREDIT))
	got.append_array([hash_whole, hash_loaded])
	return got


static func check() -> Dictionary:
	## The sixteen clauses. The result carries, beside the name, the verdict
	## and the message the runner prints, every difference found, under
	## "differences", for a tool that looks for one of them.
	var failures := PackedStringArray()
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), SEED)
	var pour := LiquidGpuSolver.new()
	pour.setup(6, 5, L.props(), pour_seed())
	if not gpu.available() or not pour.available():
		OS.remove_logger(counter)
		gpu.cleanup()
		pour.cleanup()
		return {"name": TEST_NAME, "pass": false, "msg": "expected a solver with a device after setup; got none", "differences": failures}
	var exact := skip_exact(gpu, failures)
	var woken_read := wakes_on_mask(gpu, true)
	var woken_unread := wakes_on_mask(gpu, false)
	var verdict := verdict_is_the_flags(gpu)
	var costs := call_costs(gpu, pour)
	var law := live_law(pour, (3 << 32) + 7, failures)
	var alone := alone_never_sleeps(gpu, failures)
	var passed := counts_pass_a_word(gpu)
	var stored := store_rule(failures)
	var loaded := load_wakes(gpu, failures)
	var nothing := nothing_to_spawn(pour, failures)
	var credit_saved := save_mid_passage(failures)
	var quiet := counter.logged()
	var small_gpu := LiquidGpuSolver.new()
	small_gpu.setup(6, 5, L.props(), SEED)
	var small: Array[int] = []
	var refused: Array[int] = []
	var off: Array[int] = []
	var unrecorded: Array[int] = []
	var roads: Array[int] = []
	if not small_gpu.available():
		failures.append("the faults: the solver has no device after setup")
	else:
		small = stale_small_live(small_gpu, counter, failures)
		refused = spawn_refused(small_gpu, counter, failures)
		off = off_pours_nothing(small_gpu, counter, failures)
		unrecorded = spawn_unrecorded(small_gpu, counter, failures)
		roads = mark_roads(small_gpu, counter)
	var full := capacity_refused(counter, failures)
	var loud := counter.count() - quiet.size()
	gpu.cleanup()
	pour.cleanup()
	small_gpu.cleanup()
	var released := not gpu.available() and not pour.available() and not small_gpu.available()
	var after := counter.count() - quiet.size() - loud
	OS.remove_logger(counter)

	var rows := LiquidDispatchPlan.substep_rows(false).size()
	var rows_on := LiquidDispatchPlan.substep_rows(true).size()
	var resting: Array[int] = [POS_ONE + HALF, 3 * POS_ONE - 1, 0, 0, 0, 0]
	var expected_exact: Array[int] = [1, 11, 12, 0, 1, 11, 12, 0]
	expected_exact.append_array(resting)
	expected_exact.append_array(resting)
	var capacity := LiquidGpuFrame.capacity_of(3, 3)
	var ran := LiquidSubstepDriver.MARK_RAN
	# [the clause, what its figures are, the figures, the figures expected]
	var clauses: Array[Array] = [
		["the exact skip", "[run, skipped] with no particle, the skip on and off, and with the resting particle, on and off, then its six words on both",
			exact, expected_exact],
		["the wake on a mask, the counts read after every call", "[run, skipped] after each of the six calls, the device's obstacle[5] after the fourth, then the dispatches recorded",
			woken_read, [1, 0, 1, 1, 1, 2, 2, 2, 1, 2, 3, 2, 4, 2 * (1 + rows)]],
		["the wake on a mask, nothing read between the calls", "[run, skipped] after the six calls, then the dispatches recorded",
			woken_unread, [2, 4, 6 * (1 + rows)]],
		["the verdict is the flag's", "the empty state's [run, skipped, flag, changed[0], changed[1]] after one substep and its counts after a second call, then the falling particle's [flag, the changed word behind it, its six words] and the counts after a second call",
			verdict, [1, 0, 1, 0, 0, 1, 1, 1, 1, POS_ONE + HALF, 98_577, 0, 3276, 0, 0, 2, 0]],
		["what a call costs", "the dispatches of a call of 3, of a call of 2 half slept through, of a call known asleep and of a call of 2 with the spigot on",
			costs, [1 + 3 * rows, 1 + 2 * rows, 0, 1 + 2 * rows_on]],
		# Mercury at 3_145_732 a tick with a carry of 11: 3_145_743 / 12 = 262_145 and a carry of 3, two particles of 131_072 and one
		# of 1; then 3_145_735 / 12 = 262_144 and a carry of 7, two particles; then 3_145_739 / 12 = 262_144 and a carry of 11, two;
		# and the three repeat four times: 4 * (3 + 2 + 2) = 28 particles in the tick, from 3 to 31 (4 * 786_433 = 3_145_732, the rate).
		["the live count's law", "the pouring tick's [live, appended] in one call, in six and in twelve", law, [31, 28, 31, 28, 31, 28]],
		["a stage run alone never sleeps", "the particle's six words after stage 14 alone on the fixture asleep, [run, skipped, dispatches] of a call on it asleep and its six words, [run, skipped] after a substep by its stages with the turn and a call of one",
			alone, [POS_ONE + HALF, 98_577, 0, 3276, 0, 0, 0, 1, 0, POS_ONE + HALF, POS_ONE + HALF, 0, 0, 0, 0, 2, 0]],
		["the counts pass a word", "the counts of substeps run and skipped after one more each from 2^32 - 1", passed, [LiquidMath.TWO32, LiquidMath.TWO32]],
		# Sixteen words at two flags with two values each, 16 * 2 * 2 = 64 cases. A store of another value sets a changed
		# word exactly at a motion word: MOTION_WORD_MASK 0x707F has 10 set bits (words 0 to 6, 12, 13 and 14, the sink
		# credit; rulings R177 and R178), each met at both flags, so 10 * 2 = 20; a store of the held value sets none, 0.
		["the store's rule", "[cases, stores of another value that set a changed word, stores of the held value that set one]", stored, [64, 20, 0]],
		["a live count that is too small", "[lines by the call, lines by the read, run, skipped, the solver's live after the read, lines by the call made again]",
			small, [0, 1, 0, 0, 3, 0]],
		["a spawn the dispatches do not cover", "[lines by the read, run, skipped, the device's live, the solver's after the read, live after one more substep]",
			refused, [1, 1, 0, 3, 3, 5]],
		# The solver's copy says on at the scenes' rate, a particle a substep: it records the spigot's stage in both substeps and counts 5.
		["a spigot that is off on the device and on in the solver's copy", "[lines, dispatches, the solver's live before the read, the device's, the solver's after]",
			off, [0, 1 + 2 * rows_on, 5, 3, 3]],
		# The device's spigot pours a particle a substep. The substep recorded whole spawns, 4 particles, and its turn clears the mark; of
		# the call of two, the first substep runs without its spawn and its turn makes the fault, the second is halted: 2 run in all. The
		# read mends the solver's copy, and the next substep spawns: 5.
		["a spawn the solver did not record", "[lines by the call of two, lines by the read, run, skipped, the device's live, the solver's after the read, live after one more substep]",
			unrecorded, [0, 1, 2, 0, 4, 4, 5]],
		["the mark's roads", "the device's [fault, mark] after the spigot's stage alone, after an upload, after the stage again, after a load, after the stage and a read with no fault, after a halted call and after the read of its fault, then [lines before that read, lines by it]",
			roads, [0, ran, 0, 0, 0, ran, 0, 0, 0, ran, LiquidSubstepDriver.FAULT_LIVE, ran, 0, 0, 0, 1]],
		["awake after a load", "the twin's [run, skipped] of a call of twelve after it loaded its own save asleep, then the device's",
			loaded, [1, 11, 1, 11]],
		# A rate of 0 with a carry of 7: 7 / 12 = 0 and a carry of 7, nothing to spawn in either substep.
		["a spigot that is on with nothing to spawn", "the device's [fault, mark, run, skipped] after two substeps, the twin's [run, skipped], its live count and carry, the device's live count",
			nothing, [0, 0, 2, 0, 2, 0, 3, 7, 3]],
		# The twin's settle_save_load_mid_passage: 12 * 5056 = 60_672 in row 4 at the save, then 65_728 - 65_536 - 5056 + 5056 + 11 * 5056
		# = 55_808 in row 5 after twelve more.
		["the credit through a save", "the tracer's [row, credit] at the save, after twelve more on the device, after the same twelve on the solver that loaded the save, then the two hashes",
			credit_saved, [4, 60_672, 5, 55_808, 5, 55_808, TestLiquidSettleScenes.SAVE_HASH, TestLiquidSettleScenes.SAVE_HASH]],
		["the capacity", "[lines by the call of two, its dispatches, live, lines by the call of one, live, lines by the stage alone, live, released]",
			full, [1, 0, capacity - 1, 0, capacity, 1, capacity, 1]],
	]
	var expected := PackedStringArray()
	var got := PackedStringArray()
	# A clause whose figures are empty compared nothing (Task F9's context, item 8): the clauses compared are counted, and the
	# test fails unless every clause compared figures.
	var compared := 0
	for clause in clauses:
		var clause_name: String = clause[0]
		var what: String = clause[1]
		var figures: Array = clause[2]
		var wanted: Array = clause[3]
		if not figures.is_empty():
			compared += 1
		expected.append("%s, %s = %s" % [clause_name, what, str(wanted)])
		got.append(str(figures))
		if figures != wanted:
			failures.append("%s: expected %s = %s, got %s" % [clause_name, what, str(wanted), str(figures)])
	if not quiet.is_empty():
		failures.append("the quiet part logged %s" % str(quiet.slice(0, 4)))
	if loud != 6 or after != 0:
		failures.append("the faults logged %d line(s), not 6, and the cleanups %d, not 0" % [loud, after])
	if rows != 93 or rows_on != 94:
		failures.append("a substep is %d dispatches, or %d with the spigot's stage, not 93 and 94" % [rows, rows_on])
	if compared != clauses.size() or compared == 0:
		failures.append("%d of the %d clauses compared figures" % [compared, clauses.size()])
	var ok := failures.is_empty() and released and compared == clauses.size() and compared > 0
	var msg := ("expected %s; the device's hashes the twin's in the exact skip, equal within each pair and different between them; the "
		+ "solver's live count the device's and the twin's through the pouring tick; the device's words the twin's in every case of "
		+ "the store's rule; nothing logged in the quiet part, six lines by the faults, none by the cleanups, and every solver "
		+ "released; got %s; logged in the quiet part %s, %d line(s) by the faults, %d by the cleanups, released %s; %d of %d "
		+ "clauses compared; %d difference(s)%s%s") % [
			"; ".join(expected), "; ".join(got), str(quiet.slice(0, 4)), loud, after, str(released), compared, clauses.size(), failures.size(),
			"" if failures.is_empty() else ": ", "; ".join(failures.slice(0, 8))]
	return {"name": TEST_NAME, "pass": ok, "msg": msg, "differences": failures}
