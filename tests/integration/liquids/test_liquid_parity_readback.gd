class_name TestLiquidParityReadback
extends RefCounted
## Integration test, windowed (liquids design 2026-11-02, sections 3 step
## 1, 6.4, 7.2, 8 and 10.3: P3, P5, T8; exact S1, S4, S6; rulings R9, R29,
## R31, R88 and R108; plan Task 21a): the GPU solver's readback against
## the twin's. LiquidGpuSolver.readback() must hand back a BridgeReadback
## equal, field for field, to LiquidTwinSolver.readback() on the same
## state and the same history of calls, leave the state the twin's
## readback leaves (the escaped and the spigot sums cleared, the merge's
## scratch as the twin's merge leaves it), count what the twin counts
## (readbacks_run), and cost the device one read after one wait. No hash
## and no figure of any scene is pinned: every expected value is the
## twin's, computed beside the device. Seven clauses:
##  1. The scenes. Each of the thirteen states of LiquidParityScenes, the
##     device put where the scene's twin stands and run 0, 1 and 12
##     substeps by its own run_substeps, then read: the readback's every
##     field the twin's after the same substeps (LiquidParity.
##     compare_readbacks), the state after it the twin's
##     (LiquidParity.compare over every array, the cleared sums and the
##     merge's scratch among them), one readback counted on both, the
##     device's driver words the twin's verdict and wake with no fault,
##     and the cost one read and the plan's eight dispatches. Between
##     them the scenes must show an escaped list, the spigot's sums, a
##     changed flag set and clear, a gas and a sediment slot and an empty
##     grid (the vacuity guard: what the twin's readbacks hold).
##  2. The states laid for the merge's laws (LiquidReadbackStates: keys
##     past a cell's slots, escaped sums in several cells and substances,
##     the spigot's sums and the flag, two solute ids and three, sums
##     past a word, faces at the ends of a word, lists past their room, a
##     cell of 4_096 particles) and the sandbox's 96 by 72 state, each
##     uploaded over slots that hold words (LiquidParity.stale_fill
##     first: what makes a particle dispatch the twin's loop is its bound
##     by the device's live count, Task 20's I1), with two spawn entries
##     taken by the last apply on both sides (the count rides in every
##     readback, by the buffer's header and by the slow road alike), and
##     read twice in a row:
##     the second readback follows the first with no substep between, so
##     its scratch must have been zeroed anew and its flows are empty. A
##     state whose lists pass the buffer's room is not held whole: the
##     solver reads the state back and runs the twin's merge (more than
##     one read), and the result and the state it leaves are the twin's
##     all the same.
##  3. The held readback (R31; the twin's _held, _edited and
##     _ran_since_readback), on the two scenes at rest, the device driven
##     beside a twin through one history, the state given spigot sums and
##     an escaped entry first so that the readback built carries flows:
##     read (built); read again (held:
##     no read, no dispatch, none counted, the flows emptied); a tick
##     slept through, which the CPU skips, and read (held); a stage run
##     alone, after which the CPU no longer knows what ran, and read (the
##     device is read and its words say nothing ran: held, none counted);
##     read again (the read that held cleared the mark of the recorded
##     stage: held with no read and no dispatch; Task 21a's fix round 1);
##     a pressure solve of one sweep run alone, which marks as a stage
##     does, and read (the device is read: held, none counted);
##     woken by a mask laid on a pool cell, twelve substeps, and read
##     (built), and again while the pool moves (built). Then the scene
##     stood awake and read (built), a tick recorded whole (the device
##     runs one substep and sleeps through eleven), the verdict read, and
##     the readback: the solver knows itself asleep and holds a readback,
##     and still builds one, since a substep ran after the held one was
##     built (the twin's _ran_since_readback). And the readback alone
##     feeds the CPU's skip: the scene stood awake, a tick recorded
##     whole, the readback and nothing else read (built on both), and
##     the next tick records no dispatch and the next readback is held: a
##     pool asleep costs the boundary and the tick nothing.
##  4. What an apply leaves, by an apply made on each side (plan Task
##     21b; until it the harness said it): the scene read (built), an
##     apply that carries an energy edit of the pool's cell and nothing
##     else, read (built: the edit changed the merge and woke nothing),
##     read again (held, nothing dispatched and nothing read). A state
##     uploaded over a held readback, asleep: the upload replaced the
##     state the held readback was the merge of, and the next readback is
##     built. And the spigot on: every readback is built. And the mark an
##     apply leaves on the hold (plan Task 21b's fix round 1, the tests
##     review's Important 2; compare_hold_mark): a pool of a dead particle and
##     three live ones of 20_000, no sliver and none above the spawn
##     amount (ruling R303), stood asleep and read (built on both); an apply
##     that hands nothing, dispatched since the state just went up (21),
##     which drops the dead slot, 4 particles to 3; the driver's words
##     read (read_verdict), after which the solver knows the pool asleep
##     and not woken again; then the readback. The twin hands its held
##     one back with the live count refreshed to 3 and builds none. The
##     device's is the same by a read: the apply marked the hold as a
##     recorded call does, so the readback goes to the device, eight
##     dispatches and one read, holds after it and builds none. Without
##     the mark the held readback would be handed back from the CPU with
##     the solver's cover of the live count, 4 + 3 * 16 = 52, in it.
##  5. The save and the load: a save of the twin with three spawn entries
##     taken (the field set by name: the scene has no room to take three
##     and rest) is loaded on both; the held readback is gone on both,
##     the next is built and reports the count, 3, the solver awake, and
##     the device's save equals the twin's with the count in it. The tick
##     after the load runs its first substep and sleeps, the readback is
##     built and still reports 3; an apply that hands nothing is made on
##     both, and the readback is the held one with the count refreshed to
##     0 (the device's by a read: its apply was dispatched, the load
##     having left nothing known of the state's rest; the count is the
##     word the apply's spawn stage stored, the review's M9); a second
##     apply that hands nothing is not dispatched, and the readback after
##     it is handed back with nothing dispatched and nothing read.
##  6. A live count the solver holds too small (set behind it): the
##     particle dispatches cover fewer slots than the device holds, the
##     buffer is not whole, one error says so, and the readback is the
##     twin's by the slow road, the solver's count mended. And the same
##     with a call of one substep made first: the call's opening check
##     halts the substeps, the readback reads the fault with the driver's
##     words and reports it, one error and no second one, and is the
##     twin's of the state that did not move. And a count held above the
##     device's, a cover: the buffer is whole, nothing is logged, the
##     readback is the twin's by one read, and the solver's count is the
##     device's after it, with nothing else read. And a count held too
##     small under a readback that holds (the state stood asleep, read,
##     a stage run alone, then the count set one short): the device's
##     count is taken before the held readback is handed back, with one
##     error and one read, where it once stayed short (the fix round's
##     M2). And the two roads to that hold the row above does not walk
##     (the closing minors' A1 and A2). After a fault
##     (compare_held_after_fault): the pool stood asleep and read, the
##     count one short and a call recorded, which its opening check
##     halts; the readback reads the fault with the driver's words, one
##     error, the fault's, and takes the count with no second error;
##     the readback after it is handed back with nothing dispatched and
##     nothing read. Across a group's edge (compare_held_across_groups):
##     70 particles with the count held at 64, one group of the particle
##     dispatches' 64, so that the scatter of the readback that holds
##     covers 64 of the 70: one read, one error, the count 70, the
##     readback the twin's; the state the device is left with is the
##     twin's but for the merge's scratch, which is named and left out.
##  7. The cost, printed (figures for plan Task 22's gate against the
##     design's 2 ms, not a judgement here): at 96 by 72 with the
##     sandbox's state, the main thread's time around readback(), the
##     wait for the device included, the bytes read and the load average
##     beside it, each readback behind a frame of two substeps; the same
##     with a cell of 4_096 particles, each readback behind an upload of
##     the laid state, waited for (ruling R314 of the settling plan's
##     Task 20: the twin's settle stage refuses that fixture, its third
##     solute id being outside the table, so no substep on it is held to
##     anything, and an upload builds the readback again as the substeps
##     did); and the time of a held readback. Every timed readback that
##     is not the held one must be built (the solver's count of
##     readbacks run rises by one each).

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const B := preload("res://src/liquids/liquid_readback_layout.gd")
const TEST_NAME := "liquid_parity_readback"

const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
## The substeps a scene is run before it is read.
const AFTER: Array[int] = [0, 1, SUBSTEPS]
## The seed of the words laid in the slots past a state's live count.
const STALE_SEED := 2111
## The differences the message lists.
const LISTED := 8
## The readbacks timed for each cost line, after one that is not timed.
const TIMED := 12
## The count of spawn entries the last apply took, as clause 2's states
## are given it (the twin's field; the device takes it from the twin's
## save).
const CASE_SPAWNS_TAKEN := 2
## The energy clause 4's apply sets the pool's cell to: any figure, the
## partition being the twin's on both sides.
const APPLY_ENERGY := 654_321
## The stage clause 3 runs alone, and the twin's class of it.
const ALONE := "liq_save_vel"
## The solver's member that holds the CPU's side of the driver: clause 6
## reaches behind the solver through it.
const DRIVER_MEMBER := "_drv"
## The merge's scratch among the state's arrays (LiquidState: the sums the
## readback's scatter leaves by (cell, substance, kind)), which the row
## across a group's edge leaves out of what it compares.
const SCRATCH_OF_THE_MERGE: PackedStringArray = ["merge_amount", "merge_energy_lo", "merge_energy_hi", "merge_count", "merge_solute_a",
	"merge_solute_amt_a", "merge_solute_b", "merge_solute_amt_b"]
## What the scenes' readbacks must show between them.
const MUST_SEE: PackedStringArray = ["an escaped entry", "the spigot's sums", "changed", "not changed", "a gas slot", "a sediment slot",
	"no particle", "two keys in a cell"]


static func run_test(_tree: SceneTree) -> Dictionary:
	var skip := LiquidParity.device_or_skip()
	if not skip.is_empty():
		skip["name"] = TEST_NAME
		return skip
	return check(prepare())


static func prepare() -> Dictionary:
	## The states and what the twin makes of them, built once (a mutation
	## run checks many solvers against one preparation): the thirteen
	## scenes, each with its twin after 0, 1 and 12 substeps ("after": the
	## twin's own substeps, the slow part), the states laid for the merge
	## and the sandbox's state.
	var scenes := LiquidParityScenes.scenes()
	for scene in scenes:
		var start: LiquidTwinSolver = scene["start"]
		var one := LiquidParity.twin_copy(start)
		one.run_substeps(0, 1)
		var tick := LiquidParity.twin_copy(one)
		tick.run_substeps(1, SUBSTEPS - 1)
		scene["after"] = {0: LiquidParity.twin_copy(start), 1: one, SUBSTEPS: tick}
	var cases := LiquidReadbackStates.cases()
	cases.append({"name": "sandbox_laid", "state": LiquidParityScenes.sandbox_state()})
	return {"scenes": scenes, "cases": cases}


static func seen_in(r: BridgeReadback, seen: Dictionary) -> void:
	## Tallies what a readback of the twin's shows, for the vacuity guard.
	if r.escaped_cell.size() > 0:
		LiquidParity.count(seen, "an escaped entry")
	if r.spigot_amount > 0 and r.spigot_energy > 0:
		LiquidParity.count(seen, "the spigot's sums")
	LiquidParity.count(seen, "changed" if r.changed else "not changed")
	if r.live == 0:
		LiquidParity.count(seen, "no particle")
	for slot in range(r.slot_substance.size()):
		if r.slot_substance[slot] == 0:
			continue
		if r.slot_kind[slot] == LiquidConstants.KIND_GAS:
			LiquidParity.count(seen, "a gas slot")
		if r.slot_kind[slot] == LiquidConstants.KIND_SEDIMENT:
			LiquidParity.count(seen, "a sediment slot")
		if slot % LiquidConstants.MERGE_SLOTS == 1:
			LiquidParity.count(seen, "two keys in a cell")


static func boundary(gpu: LiquidGpuSolver, twin: LiquidTwinSolver, label: String, failures: PackedStringArray, seen: Dictionary = {}) -> Array[int]:
	## One readback on the device and one on the twin beside it, compared:
	## every field of the two readbacks, the count of readbacks each built,
	## the device's driver words against the twin's verdict and wake, and
	## the state each is left with; a difference is appended as "label:
	## ...". Returns what the device's readback cost and counted,
	## [readbacks the twin built, readbacks the device built, reads of the
	## device, dispatches recorded], the costs taken around readback()
	## alone.
	var reads := gpu.device_reads()
	var recorded := gpu.dispatches_recorded()
	var built_gpu := gpu.readbacks_run()
	var built_twin := twin.readbacks_run()
	var got := gpu.readback()
	var cost_reads := gpu.device_reads() - reads
	var cost_dispatches := gpu.dispatches_recorded() - recorded
	var expected := twin.readback()
	seen_in(expected, seen)
	var difference := LiquidParity.compare_readbacks(expected, got)
	if difference != "equal":
		failures.append("%s: %s" % [label, difference])
	var words := gpu.driver_words()
	var asleep: bool = twin.get(LiquidParity.TWIN_ASLEEP)
	var woken: bool = twin.get(LiquidParity.TWIN_WOKEN)
	var driver: Array[int] = [1 if asleep else 0, 1 if woken else 0, 0]
	var held: Array[int] = []
	if words.size() == LiquidSubstepDriver.WORDS:
		held = [words[LiquidSubstepDriver.D_ASLEEP], words[LiquidSubstepDriver.D_WOKEN], words[LiquidSubstepDriver.D_FAULT]]
	if held != driver:
		failures.append("%s: the driver's words [asleep, woken, fault]: twin %s, gpu %s" % [label, str(driver), str(held)])
	var left := LiquidParity.compare(twin.state, gpu.download_state())
	if left != "equal":
		failures.append("%s, the state after the readback: %s" % [label, left])
	return [twin.readbacks_run() - built_twin, gpu.readbacks_run() - built_gpu, cost_reads, cost_dispatches]


static func expect(got: Array[int], wanted: Array[int], label: String, failures: PackedStringArray) -> void:
	## Holds a boundary's [twin built, device built, reads, dispatches] to
	## the figures wanted; a reads figure of -1 wants more than one read
	## (the slow road) and does not look at the dispatches.
	var equal := got == wanted
	if wanted[2] < 0:
		equal = got[0] == wanted[0] and got[1] == wanted[1] and got[2] > 1
	if not equal:
		failures.append("%s: [readbacks the twin built, the device built, reads, dispatches] = %s, not %s%s" % [label, str(got), str(wanted),
			" (-1: more than one read)" if wanted[2] < 0 else ""])


static func compare_scene(scene: Dictionary, failures: PackedStringArray, seen: Dictionary) -> Array[int]:
	## Clause 1 on one scene. Returns [the readbacks compared, 1 when the
	## solver was released].
	var scene_name: String = scene["name"]
	var start: LiquidTwinSolver = scene["start"]
	var after: Dictionary = scene["after"]
	var rows := LiquidDispatchPlan.readback_rows().size()
	var gpu := LiquidGpuSolver.new()
	gpu.setup(start.state.width, start.state.height, scene["props"], scene["run_seed"])
	if not gpu.available():
		failures.append("%s: the solver has no device after setup" % scene_name)
		return [0, 1]
	var compared := 0
	for count in AFTER:
		var label := "%s after %d substep(s)" % [scene_name, count]
		LiquidParity.stand_at(gpu, LiquidParity.twin_copy(start))
		gpu.run_substeps(0, count)
		var stood: LiquidTwinSolver = after[count]
		expect(boundary(gpu, LiquidParity.twin_copy(stood), label, failures, seen), [1, 1, 1, rows], label, failures)
		compared += 1
	gpu.cleanup()
	return [compared, 0 if gpu.available() else 1]


static func compare_case(row: Dictionary, failures: PackedStringArray) -> Array[int]:
	## Clause 2 on one state. Returns [the readbacks compared, 1 when the
	## solver was released, 1 when the first readback took the slow road].
	var case_name: String = row["name"]
	var s: LiquidState = row["state"]
	var rows := LiquidDispatchPlan.readback_rows().size()
	var gpu := LiquidGpuSolver.new()
	gpu.setup(s.width, s.height, L.props(), LiquidParityScenes.HAND_SEED)
	if not gpu.available():
		failures.append("case %s: the solver has no device after setup" % case_name)
		return [0, 1, 0]
	var slow := LiquidReadbackStates.NOT_WHOLE.has(case_name)
	gpu.upload_state(LiquidParity.stale_fill(s, STALE_SEED))
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidParityScenes.HAND_SEED, 0)
	twin.set(LiquidParity.TWIN_SPAWNS_TAKEN, CASE_SPAWNS_TAKEN)
	# The load brings the twin's count of spawn entries taken with its particles, p and spigot; every other array is the filler's, the state's own.
	gpu.load(twin.save())
	var first := boundary(gpu, twin, "case %s" % case_name, failures)
	expect(first, [1, 1, -1 if slow else 1, rows], "case %s" % case_name, failures)
	var again := boundary(gpu, twin, "case %s, read again" % case_name, failures)
	if again[0] != 1 or again[1] != 1:
		failures.append("case %s, read again: readbacks built: twin %d, gpu %d, not 1 and 1 (the twin is awake)" % [case_name, again[0], again[1]])
	gpu.cleanup()
	return [2, 0 if gpu.available() else 1, 1 if first[2] > 1 else 0]


static func compare_held(scene: Dictionary, failures: PackedStringArray) -> Dictionary:
	## Clauses 3, 4 and 5 on one scene at rest; the parts in the header's
	## order. Returns the readbacks compared ("compared"), whether the
	## solver was released ("released"), the dispatches the slept-through
	## tick recorded ("slept"), whether the two saves were equal ("saved"),
	## whether the pool woken by the mask moved on the twin ("moved") and
	## the dispatches recorded by the tick after a readback that alone
	## told the CPU the pool was asleep ("fed").
	var scene_name: String = scene["name"]
	var start: LiquidTwinSolver = scene["start"]
	var rows := LiquidDispatchPlan.readback_rows().size()
	var gpu := LiquidGpuSolver.new()
	gpu.setup(start.state.width, start.state.height, scene["props"], scene["run_seed"])
	if not gpu.available():
		failures.append("%s, held: the solver has no device after setup" % scene_name)
		return {"compared": 0, "released": true, "slept": -1, "saved": false, "moved": false, "fed": -1}
	var compared := 0
	# 3: the pool at rest read twice, slept through, a stage alone, woken.
	var twin := LiquidParity.twin_copy(start)
	twin.state.spigot_amount = 4321
	twin.state.spigot_energy = 765
	var flow := TestLiquidParityTick.pool_cell(start.state) * start.state.sub_cap + H.STEAM
	twin.state.escaped_amount[flow] = 99
	twin.state.escaped_energy_lo[flow] = 7
	LiquidParity.stand_at(gpu, twin)
	var steps: Array[Array] = [["read", [1, 1, 1, rows]], ["read again", [0, 0, 0, 0]]]
	for step in steps:
		var label := "%s at rest, %s" % [scene_name, step[0]]
		var wanted: Array[int] = []
		wanted.assign(step[1])
		expect(boundary(gpu, twin, label, failures), wanted, label, failures)
		compared += 1
	var recorded := gpu.dispatches_recorded()
	twin.run_substeps(0, SUBSTEPS)
	gpu.run_substeps(0, SUBSTEPS)
	var slept := gpu.dispatches_recorded() - recorded
	var label_slept := "%s at rest, a tick slept through" % scene_name
	expect(boundary(gpu, twin, label_slept, failures), [0, 0, 0, 0], label_slept, failures)
	LiqSaveVel.run(twin.state)
	gpu.run_stage(ALONE)
	var label_alone := "%s at rest, a stage run alone" % scene_name
	expect(boundary(gpu, twin, label_alone, failures), [0, 0, 1, rows], label_alone, failures)
	var label_cleared := "%s at rest, read again after the read that held" % scene_name
	expect(boundary(gpu, twin, label_cleared, failures), [0, 0, 0, 0], label_cleared, failures)
	LiqJacobi.run(twin.state, 1)
	gpu.run_jacobi(1)
	var label_solve := "%s at rest, a pressure solve run alone" % scene_name
	expect(boundary(gpu, twin, label_solve, failures), [0, 0, 1, rows], label_solve, failures)
	compared += 4
	var cell := TestLiquidParityTick.pool_cell(start.state)
	var mask := start.state.obstacle.duplicate()
	mask[cell] = 1
	var before := LiquidParity.copy_of(twin.state)
	twin.set_obstacles(mask)
	gpu.set_obstacles(mask)
	twin.run_substeps(0, SUBSTEPS)
	gpu.run_substeps(0, SUBSTEPS)
	var moved := twin.state.particles != before.particles
	for step_name: String in ["woken by a mask on a pool cell", "read again while it moves"]:
		var label := "%s, %s" % [scene_name, step_name]
		expect(boundary(gpu, twin, label, failures), [1, 1, 1, rows], label, failures)
		compared += 1
	# 3: a substep ran since the held readback was built, and the solver knows itself asleep.
	var known := LiquidParity.twin_copy(start)
	known.set(LiquidParity.TWIN_ASLEEP, false)
	LiquidParity.stand_at(gpu, known)
	var label_known := "%s, stood awake, read" % scene_name
	expect(boundary(gpu, known, label_known, failures), [1, 1, 1, rows], label_known, failures)
	known.run_substeps(0, SUBSTEPS)
	gpu.run_substeps(0, SUBSTEPS)
	var rested: bool = known.get(LiquidParity.TWIN_ASLEEP)
	if not rested or not gpu.read_verdict():
		failures.append("%s, stood awake and a tick run: the twin asleep %s, the device's verdict read %s, not both asleep" % [
			scene_name, str(rested), str(gpu.read_verdict())])
	var label_ran := "%s, after a tick that ran a substep, the verdict read" % scene_name
	expect(boundary(gpu, known, label_ran, failures), [1, 1, 1, rows], label_ran, failures)
	compared += 2
	# 3, the last part: the readback alone feeds the CPU's skip.
	var fed := LiquidParity.twin_copy(start)
	fed.set(LiquidParity.TWIN_ASLEEP, false)
	LiquidParity.stand_at(gpu, fed)
	fed.run_substeps(0, SUBSTEPS)
	gpu.run_substeps(0, SUBSTEPS)
	var fed_built: Array[int] = [fed.readbacks_run(), gpu.readbacks_run()]
	var fed_difference := LiquidParity.compare_readbacks(fed.readback(), gpu.readback())
	if fed_difference != "equal":
		failures.append("%s, stood awake and a tick recorded: %s" % [scene_name, fed_difference])
	if fed.readbacks_run() - fed_built[0] != 1 or gpu.readbacks_run() - fed_built[1] != 1:
		failures.append("%s, stood awake and a tick recorded: readbacks built: twin %d, gpu %d, not 1 and 1" % [
			scene_name, fed.readbacks_run() - fed_built[0], gpu.readbacks_run() - fed_built[1]])
	recorded = gpu.dispatches_recorded()
	fed.run_substeps(0, SUBSTEPS)
	gpu.run_substeps(0, SUBSTEPS)
	var fed_dispatches := gpu.dispatches_recorded() - recorded
	var label_fed := "%s, the tick after a readback that found the pool asleep" % scene_name
	expect(boundary(gpu, fed, label_fed, failures), [0, 0, 0, 0], label_fed, failures)
	compared += 2
	# 4: what an apply leaves, by an apply on each side.
	var none: Array[Dictionary] = []
	var tick: int = start.get(LiquidParity.TWIN_TICK)
	var edited := LiquidParity.twin_copy(start)
	LiquidParity.stand_at(gpu, edited)
	var label_first := "%s, before an apply" % scene_name
	expect(boundary(gpu, edited, label_first, failures), [1, 1, 1, rows], label_first, failures)
	var heat := LiquidEdits.new()
	heat.add_set_energy(TestLiquidParityTick.pool_cell(start.state), APPLY_ENERGY)
	edited.apply(heat, none, CellTick.spigot_off(), tick)
	gpu.apply(heat, none, CellTick.spigot_off(), tick)
	var label_edit := "%s, after an apply that carried an energy edit" % scene_name
	expect(boundary(gpu, edited, label_edit, failures), [1, 1, 1, rows], label_edit, failures)
	var label_kept := "%s, after the edit, read again" % scene_name
	expect(boundary(gpu, edited, label_kept, failures), [0, 0, 0, 0], label_kept, failures)
	# 5: the save carries the count; a load drops the held readback.
	edited.set(LiquidParity.TWIN_SPAWNS_TAKEN, 3)
	var saved_twin := edited.save()
	edited.load(saved_twin)
	gpu.load(saved_twin)
	var label_loaded := "%s, after a load of a save with three spawn entries taken" % scene_name
	expect(boundary(gpu, edited, label_loaded, failures), [1, 1, 1, rows], label_loaded, failures)
	var saved_gpu := gpu.save()
	var saved := saved_gpu == edited.save() and int(saved_gpu.get("spawns_taken", -1)) == 3
	if not saved:
		failures.append("%s, the save: the device's is not the twin's with 3 spawn entries taken in it (keys %s against %s, taken %s)" % [
			scene_name, str(saved_gpu.keys()), str(saved_twin.keys()), str(saved_gpu.get("spawns_taken", "none"))])
	edited.run_substeps(0, SUBSTEPS)
	gpu.run_substeps(0, SUBSTEPS)
	var label_behind := "%s, after the tick behind the load" % scene_name
	expect(boundary(gpu, edited, label_behind, failures), [1, 1, 1, rows], label_behind, failures)
	edited.apply(LiquidEdits.new(), none, CellTick.spigot_off(), tick + 1)
	gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), tick + 1)
	var label_none := "%s, after an apply that handed nothing" % scene_name
	expect(boundary(gpu, edited, label_none, failures), [0, 0, 1, rows], label_none, failures)
	edited.apply(LiquidEdits.new(), none, CellTick.spigot_off(), tick + 2)
	gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), tick + 2)
	var label_rest := "%s, after a second apply that handed nothing" % scene_name
	expect(boundary(gpu, edited, label_rest, failures), [0, 0, 0, 0], label_rest, failures)
	compared += 7
	# 4: a state uploaded over a held readback.
	var first := LiquidParity.twin_copy(start)
	LiquidParity.stand_at(gpu, first)
	var label_held := "%s, before an upload" % scene_name
	expect(boundary(gpu, first, label_held, failures), [1, 1, 1, rows], label_held, failures)
	var other := LiquidParity.twin_copy(start)
	other.state.spigot_amount = 99
	other.state.particles[LiquidConstants.W_ENERGY] += 1
	var other_asleep: bool = other.get(LiquidParity.TWIN_ASLEEP)
	var other_woken: bool = other.get(LiquidParity.TWIN_WOKEN)
	gpu.upload_state(other.state, other_asleep, other_woken)
	var label_other := "%s, another state uploaded over a held readback" % scene_name
	expect(boundary(gpu, other, label_other, failures), [1, 1, 1, rows], label_other, failures)
	compared += 2
	# 4, the spigot on: every readback is built.
	var pouring := LiquidParity.twin_copy(start)
	var event := L.pour(0, L.GOLDEN_NOZZLE_X, true)
	for key in LiquidTwinSolver.EVENT_KEYS:
		pouring.state.spigot[key] = event[key]
	LiquidParity.stand_at(gpu, pouring)
	for step_name: String in ["the spigot on, read", "the spigot on, read again"]:
		var label := "%s, %s" % [scene_name, step_name]
		expect(boundary(gpu, pouring, label, failures), [1, 1, 1, rows], label, failures)
		compared += 1
	gpu.cleanup()
	return {"compared": compared, "released": not gpu.available(), "slept": slept, "saved": saved, "moved": moved, "fed": fed_dispatches}


static func compare_hold_mark(failures: PackedStringArray) -> Array[int]:
	## Clause 4, the mark an apply leaves on the readback's hold (the
	## header's last lines of the clause). Returns [the dispatches of the
	## apply that hands nothing, then the readback behind it and a read of
	## the driver's words: readbacks the twin built, the device built, its
	## reads, its dispatches], then 1 when the solver was released. Break:
	## leave the hold unmarked by an apply that was dispatched (the
	## readback is the held one with a cover for its live count).
	var label := "the hold's mark after an apply and a read of the words"
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), LiquidParityScenes.HAND_SEED)
	if not gpu.available():
		failures.append("%s: the solver has no device after setup" % label)
		return []
	# The three live particles are of 20_000 (ruling R303 of the settling plan's Task 17, as R302 for the apply parity's pool): no sliver
	# (at or above SIZE_MIN_Q, 16_384), none above the spawn amount, three under MERGE_ABOVE, so the apply mends, merges and splits
	# nothing and wakes nothing, and the pool stays asleep behind it.
	var s := LiquidReadbackStates.blank(4, 4)
	LiquidReadbackStates.put(s, 5, H.WATER, LiquidConstants.KIND_LIQUID, 0, 0)
	for _n in range(3):
		LiquidReadbackStates.put(s, 5, H.WATER, LiquidConstants.KIND_LIQUID, 20_000, 10)
	var twin := stood_asleep(s, gpu, label, failures)
	var none: Array[Dictionary] = []
	var recorded := gpu.dispatches_recorded()
	twin.apply(LiquidEdits.new(), none, CellTick.spigot_off(), 1)
	gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), 1)
	var figures: Array[int] = [gpu.dispatches_recorded() - recorded]
	gpu.read_verdict()
	figures.append_array(boundary(gpu, twin, label, failures))
	gpu.cleanup()
	figures.append(0 if gpu.available() else 1)
	return figures


static func compare_short_count(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 6. Returns, for the count set too small with nothing run,
	## then with a call of one substep made first, then set five above the
	## device's, then set too small under a readback that holds, [the
	## lines the call logged, the lines the readback logged, the solver's
	## live count after the readback and before anything else is read],
	## then 1 when the solver was released.
	var s := LiquidReadbackStates.two_solute_ids()
	var gpu := LiquidGpuSolver.new()
	gpu.setup(s.width, s.height, L.props(), LiquidParityScenes.HAND_SEED)
	if not gpu.available():
		failures.append("a live count too small: the solver has no device after setup")
		return []
	var figures: Array[int] = []
	# [what, the count the solver is given less the device's, what comes first ("" nothing, "call" a call of one substep, "held" a readback held and a stage alone), what the one error says]
	var rows: Array[Array] = [
		["a live count too small", -1, "", "the device holds 11 particles and the readback's dispatches covered 10"],
		["a live count too small, a substep halted first", -1, "call", "a call of substeps was halted: the device holds more particles than the dispatches covered (its opening check covered 10 particles, the device holds 11)"],
		["a live count above the device's", 5, "", ""],
		["a live count too small, the readback held", -1, "held", "the device holds 11 particles and the readback's dispatches covered 10; the readback held is handed back and the solver takes the device's count"],
	]
	for row in rows:
		var label: String = row[0]
		var off: int = row[1]
		var before: String = row[2]
		var call_first := before == "call"
		var held_first := before == "held"
		var said: String = row[3]
		var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidParityScenes.HAND_SEED, 0)
		if held_first:
			twin.set(LiquidParity.TWIN_ASLEEP, true)
		LiquidParity.stand_at(gpu, twin)
		if held_first:
			# A readback built and held on both, then a stage alone: the next readback goes to the device and holds after its read.
			var first_difference := LiquidParity.compare_readbacks(twin.readback(), gpu.readback())
			if first_difference != "equal":
				failures.append("%s, the readback built first: %s" % [label, first_difference])
			LiqSaveVel.run(twin.state)
			gpu.run_stage(ALONE)
		var built_twin := twin.readbacks_run()
		var built_gpu := gpu.readbacks_run()
		var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
		drv.live = s.live + off
		var lines := counter.count()
		if call_first:
			gpu.run_substeps(0, 1)
			gpu.settle()
		var by_call := counter.count() - lines
		lines = counter.count()
		var reads := gpu.device_reads()
		var got := gpu.readback()
		var by_readback := counter.logged(lines)
		var cost := gpu.device_reads() - reads
		var live_after := gpu.live_count()
		var difference := LiquidParity.compare_readbacks(twin.readback(), got)
		if difference != "equal":
			failures.append("%s: %s" % [label, difference])
		if held_first:
			if cost != 1 or twin.readbacks_run() != built_twin or gpu.readbacks_run() != built_gpu:
				failures.append("%s: the readback took %d read(s) and built %d on the twin and %d on the device, not one read and none built: it holds" % [
					label, cost, twin.readbacks_run() - built_twin, gpu.readbacks_run() - built_gpu])
			if by_readback.size() != 1 or not by_readback[0].contains(said):
				failures.append("%s: the readback logged %s, not the one error `%s`" % [label, str(by_readback), said])
		elif off < 0:
			if cost <= 1:
				failures.append("%s: the readback took one read: the buffer was taken as whole" % label)
			if by_readback.size() != 1 or not by_readback[0].contains(said):
				failures.append("%s: the readback logged %s, not the one error `%s`" % [label, str(by_readback), said])
		elif cost != 1 or not by_readback.is_empty():
			failures.append("%s: the readback took %d read(s) and logged %s, not one read and nothing: a cover is no fault" % [label, cost, str(by_readback)])
		var left := LiquidParity.compare(twin.state, gpu.download_state())
		if left != "equal":
			failures.append("%s, the state after the readback: %s" % [label, left])
		figures.append_array([by_call, by_readback.size(), live_after])
	gpu.cleanup()
	figures.append(0 if gpu.available() else 1)
	return figures


static func short_pool(count: int) -> LiquidState:
	## A 4x4 state with no obstacle and `count` water particles at rest,
	## laid in turn in the cells 5, 6, 9 and 10, particle i of 100 + i at
	## an energy of 10 + i (the re-review's probe state).
	var s := LiquidReadbackStates.blank(4, 4)
	var cells: Array[int] = [5, 6, 9, 10]
	for i in range(count):
		LiquidReadbackStates.put(s, cells[i % 4], H.WATER, LiquidConstants.KIND_LIQUID, 100 + i, 10 + i)
	return s


static func stood_asleep(s: LiquidState, gpu: LiquidGpuSolver, label: String, failures: PackedStringArray) -> LiquidTwinSolver:
	## A twin over a copy of s, asleep, the device stood where it stands,
	## and a readback built and held on both, equal, the states equal
	## after it. Returns the twin.
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidParityScenes.HAND_SEED, 0)
	twin.set(LiquidParity.TWIN_ASLEEP, true)
	LiquidParity.stand_at(gpu, twin)
	var first := LiquidParity.compare_readbacks(twin.readback(), gpu.readback())
	if first != "equal":
		failures.append("%s, the readback built first: %s" % [label, first])
	var left := LiquidParity.compare(twin.state, gpu.download_state())
	if left != "equal":
		failures.append("%s, the state after the readback built first: %s" % [label, left])
	return twin


static func compare_held_after_fault(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 6, the hold after the read by way of a fault (the closing
	## minors' A1: the half of _take_short_count's `faulted` that no row
	## reached). The pool of eleven particles (short_pool) stood asleep and
	## read: a readback built and held on both. Behind the solver the
	## count is set one short, 10, and the verdict made unknown, so that
	## a call of two substeps is recorded where a solver that knows itself
	## asleep records none. Derived:
	##   the call  logs nothing (0) and records its dispatches (1): the
	##             opening check finds the device's 11 above the 10 the
	##             dispatches cover and sets the fault, which halts every
	##             stage; nothing reads it yet.
	##   the readback  reads the buffer (one read), whose header brings
	##             the driver's words with the fault: the fault is
	##             reported, one error, with the device's scalars read
	##             for the count (a second read: 2 reads), and cleared.
	##             No substep was counted since the held readback was
	##             built and the words say asleep and not woken, so the
	##             readback holds: none is built on the twin (0) or on
	##             the device (0). The buffer's count, 11, is above the
	##             10 covered: _take_short_count takes it, and because
	##             the fault already said so it logs no second error (1
	##             line in all). The solver's count after it is 11.
	##   the readback after it  is handed back with nothing read (0) and
	##             nothing dispatched (0), logs nothing (0) and is the
	##             same object (1): the read that held cleared the mark
	##             of the recorded call.
	## Returns [lines by the call, 1 when the call recorded dispatches,
	## lines by the readback, its reads, readbacks built by the twin, by
	## the device, the solver's count after, then the next readback's
	## reads, dispatches, lines and 1 when it is the same object], then 1
	## when the solver was released. Break: log the short count though a
	## fault reported it (two lines for one).
	var label := "a live count too small after a fault, the readback held"
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), LiquidParityScenes.HAND_SEED)
	if not gpu.available():
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var s := short_pool(11)
	var twin := stood_asleep(s, gpu, label, failures)
	var built_twin := twin.readbacks_run()
	var built_gpu := gpu.readbacks_run()
	var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
	drv.live = s.live - 1
	drv.asleep_known = false
	var lines := counter.count()
	var recorded := gpu.dispatches_recorded()
	gpu.run_substeps(0, 2)
	gpu.settle()
	var by_call := counter.count() - lines
	var call_recorded := 1 if gpu.dispatches_recorded() > recorded else 0
	lines = counter.count()
	var reads := gpu.device_reads()
	var got := gpu.readback()
	var by_readback := counter.logged(lines)
	var cost := gpu.device_reads() - reads
	var live_after := gpu.live_count()
	var difference := LiquidParity.compare_readbacks(twin.readback(), got)
	if difference != "equal":
		failures.append("%s: %s" % [label, difference])
	var said := "a call of substeps was halted: the device holds more particles than the dispatches covered (its opening check covered 10 particles, the device holds 11)"
	if by_readback.size() != 1 or not by_readback[0].contains(said):
		failures.append("%s: the readback logged %s, not the fault's one error `%s`" % [label, str(by_readback), said])
	var left := LiquidParity.compare(twin.state, gpu.download_state())
	if left != "equal":
		failures.append("%s, the state after the readback: %s" % [label, left])
	var figures: Array[int] = [by_call, call_recorded, by_readback.size(), cost, twin.readbacks_run() - built_twin, gpu.readbacks_run() - built_gpu,
		live_after]
	lines = counter.count()
	reads = gpu.device_reads()
	recorded = gpu.dispatches_recorded()
	var again := gpu.readback()
	figures.append_array([gpu.device_reads() - reads, gpu.dispatches_recorded() - recorded, counter.count() - lines, 1 if again == got else 0])
	var again_difference := LiquidParity.compare_readbacks(twin.readback(), again)
	if again_difference != "equal":
		failures.append("%s, the readback after the read that held: %s" % [label, again_difference])
	gpu.cleanup()
	figures.append(0 if gpu.available() else 1)
	return figures


static func compare_held_across_groups(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 6, the held road across a group's edge (the closing minors'
	## A2). The pool of 70 particles (short_pool: 18, 18, 17 and 17 in the
	## cells 5, 6, 9 and 10) stood asleep and read, a stage run alone on
	## both so that the next readback goes to the device and holds after
	## its read, and the count set behind the solver to 64, one group of
	## the particle dispatches' LINE_GROUP: the readback's scatter then
	## covers the slots 0 to 63 and the particles 64 to 69 are in no
	## invocation. As in the row within one group: one read, none built
	## on either side, one error that names the held road, the solver's
	## count 70 after it, and the readback handed back the twin's (it is
	## the held one: the scatter's result is not read).
	## What the comparison of the states leaves out, and why. A readback
	## that holds reads nothing back and writes nothing, so the merge's
	## scratch on the device is what this readback's scatter left, the
	## sums of the 64 slots covered, where the twin, which held without
	## a scatter, keeps the sums of all 70 from the readback built first.
	## Derived for cell 5's water, merge_index (5 * 9 + 4) * 3 = 147: the
	## twin's amount is the eighteen particles 0, 4, ..., 68, 18 * 100 + 4
	## * (0 + 1 + ... + 17) = 1800 + 612 = 2412, and the device's the
	## sixteen under slot 64, 16 * 100 + 4 * (0 + ... + 15) = 1600 + 480 =
	## 2080. Nothing but the merge reads the scratch, and the next
	## readback that is built clears it before it scatters, so no result
	## depends on it: it is the one place where the state after a readback
	## is not the twin's (LiquidGpuSolver._take_short_count says so). The
	## row therefore holds the first difference to be exactly that word,
	## and every array that differs to be one of the merge's scratch
	## (SCRATCH_OF_THE_MERGE): a difference anywhere else fails it.
	## Returns [the readback's reads, readbacks built by the twin, by the
	## device, lines logged, the solver's count after], then 1 when the
	## solver was released.
	var label := "a live count a group short, the readback held"
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), LiquidParityScenes.HAND_SEED)
	if not gpu.available():
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var s := short_pool(70)
	var twin := stood_asleep(s, gpu, label, failures)
	LiqSaveVel.run(twin.state)
	gpu.run_stage(ALONE)
	var built_twin := twin.readbacks_run()
	var built_gpu := gpu.readbacks_run()
	var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
	drv.live = LiquidDispatchPlan.LINE_GROUP
	var lines := counter.count()
	var reads := gpu.device_reads()
	var got := gpu.readback()
	var by_readback := counter.logged(lines)
	var cost := gpu.device_reads() - reads
	var live_after := gpu.live_count()
	var difference := LiquidParity.compare_readbacks(twin.readback(), got)
	if difference != "equal":
		failures.append("%s: %s" % [label, difference])
	var said := "the device holds 70 particles and the readback's dispatches covered 64; the readback held is handed back and the solver takes the device's count"
	if by_readback.size() != 1 or not by_readback[0].contains(said):
		failures.append("%s: the readback logged %s, not the one error `%s`" % [label, str(by_readback), said])
	var after := gpu.download_state()
	var first := LiquidParity.compare(twin.state, after)
	if first != "merge_amount[147]: twin 2412, gpu 2080":
		failures.append("%s, the state after the readback: the first difference is `%s`, not the scratch's `merge_amount[147]: twin 2412, gpu 2080`" % [label, first])
	if after != null:
		for array_name in LiquidParity.differing(twin.state, after):
			if not SCRATCH_OF_THE_MERGE.has(array_name):
				failures.append("%s, the state after the readback: `%s` differs, which is no scratch of the merge" % [label, array_name])
	var figures: Array[int] = [cost, twin.readbacks_run() - built_twin, gpu.readbacks_run() - built_gpu, by_readback.size(), live_after]
	gpu.cleanup()
	figures.append(0 if gpu.available() else 1)
	return figures


static func readback_time(gpu: LiquidGpuSolver, what: String, held: bool, cells: int, failures: PackedStringArray,
		laid: LiquidState = null) -> String:
	## The main thread's time around readback(), the wait for the device
	## included, over TIMED readbacks after one that is not timed: mean and
	## maximum in microseconds, with the bytes a read takes and the load
	## average. A timed readback is prepared one of three ways: held,
	## nothing run between them; with `laid`, behind an upload of that
	## state, waited for (ruling R314); else behind a frame of two
	## substeps, waited for. The last two make the readback built again,
	## so that the time is the readback's own: a readback of either that
	## the solver does not count as run is a line of failures. A figure
	## for the report and for plan Task 22's gate, not a judgement.
	var sum := 0
	var most := 0
	var reads := 0
	var unbuilt := 0
	for n in range(TIMED + 1):
		if laid != null:
			gpu.upload_state(laid)
			gpu.settle()
		elif not held:
			gpu.run_substeps(0, 2)
			gpu.settle()
		var read_before := gpu.device_reads()
		var built_before := gpu.readbacks_run()
		var began := Time.get_ticks_usec()
		gpu.readback()
		var took := Time.get_ticks_usec() - began
		if not held and gpu.readbacks_run() != built_before + 1:
			unbuilt += 1
		if n > 0:
			sum += took
			most = maxi(most, took)
			reads += gpu.device_reads() - read_before
	if unbuilt > 0:
		failures.append("the cost, %s: %d of the %d readbacks were not built" % [what, unbuilt, TIMED + 1])
	return "%s: mean %d us and max %d us over %d readbacks, %d read(s) of %d bytes each (load %s)" % [
		what, sum / TIMED, most, TIMED, reads / TIMED, 0 if held else B.read_words(cells) * B.WORD_BYTES, TestLiquidParityTick.load_average()]


static func costs(failures: PackedStringArray) -> PackedStringArray:
	## Clause 7's lines: the sandbox's state read, each readback behind
	## two substeps; the crowded cell read, each behind an upload of it
	## (ruling R314); and a held readback at the sandbox's size.
	var lines := PackedStringArray()
	var sandbox := LiquidParityScenes.sandbox_state()
	var big := LiquidGpuSolver.new()
	big.setup(sandbox.width, sandbox.height, L.props(), LiquidParityScenes.HAND_SEED)
	if not big.available():
		failures.append("the cost: the solver has no device after setup")
		return lines
	big.upload_state(sandbox)
	lines.append(readback_time(big, "96x72 with the sandbox's %d particles" % sandbox.live, false, sandbox.cell_count, failures))
	big.upload_state(sandbox, true, false)
	big.readback()
	lines.append(readback_time(big, "96x72, a held readback", true, sandbox.cell_count, failures))
	big.cleanup()
	var crowd := LiquidReadbackStates.a_crowded_cell()
	var small := LiquidGpuSolver.new()
	small.setup(crowd.width, crowd.height, L.props(), LiquidParityScenes.HAND_SEED)
	if small.available():
		small.upload_state(crowd)
		lines.append(readback_time(small, "16x16 with %d particles in one cell, each readback behind an upload of it" % crowd.live, false,
			crowd.cell_count, failures, crowd))
		small.cleanup()
	return lines


static func check(prepared: Dictionary) -> Dictionary:
	## The seven clauses against what prepare built. The result carries,
	## beside the name, the verdict and the message the runner prints
	## (which lists the first differences), every difference found, under
	## "differences", for a tool that looks for one of them.
	var failures := PackedStringArray()
	var scenes: Array[Dictionary] = prepared["scenes"]
	var cases: Array[Dictionary] = prepared["cases"]
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var seen := {}
	var scene_checks := 0
	var case_checks := 0
	var held_checks := 0
	var released := true
	var slow := PackedStringArray()
	var held := {}
	for scene in scenes:
		var figures := compare_scene(scene, failures, seen)
		scene_checks += figures[0]
		released = released and figures[1] == 1
	for row in cases:
		var figures := compare_case(row, failures)
		case_checks += figures[0]
		released = released and figures[1] == 1
		if figures[2] == 1:
			slow.append(row["name"])
	for scene in scenes:
		var scene_name: String = scene["name"]
		if not LiquidParityScenes.AT_REST.has(scene_name):
			continue
		var facts := compare_held(scene, failures)
		var compared: int = facts["compared"]
		var let_go: bool = facts["released"]
		held_checks += compared
		released = released and let_go
		held[scene_name] = [facts["slept"], facts["fed"], facts["saved"], facts["moved"]]
		if facts["slept"] != 0 or facts["fed"] != 0 or not facts["moved"]:
			failures.append("%s, held: the tick slept through recorded %s dispatch(es) and the tick after the readback that found the pool asleep %s, not 0 and 0, or the pool woken by the mask did not move on the twin (%s)" % [
				scene_name, str(facts["slept"]), str(facts["fed"]), str(facts["moved"])])
	var mark := compare_hold_mark(failures)
	var quiet := counter.logged()
	var short := compare_short_count(counter, failures)
	var faulted := compare_held_after_fault(counter, failures)
	var across := compare_held_across_groups(counter, failures)
	var loud := counter.count() - quiet.size()
	var times := costs(failures)
	var after := counter.count() - quiet.size() - loud
	OS.remove_logger(counter)

	var unmet := PackedStringArray()
	for fact in MUST_SEE:
		if not seen.has(fact):
			unmet.append(fact)
	var slow_wanted := PackedStringArray(LiquidReadbackStates.NOT_WHOLE)
	var ok := (failures.is_empty() and unmet.is_empty() and scene_checks == AFTER.size() * scenes.size() and case_checks == 2 * cases.size()
		and scene_checks > 0 and case_checks > 0
		and held_checks == 23 * LiquidParityScenes.AT_REST.size() and held.size() == LiquidParityScenes.AT_REST.size() and slow == slow_wanted
		and quiet.is_empty() and short == [0, 1, 11, 0, 1, 11, 0, 0, 11, 0, 1, 11, 1] and faulted == [0, 1, 1, 2, 0, 0, 11, 0, 0, 0, 1, 1]
		and across == [1, 0, 0, 1, 70, 1] and loud == 5 and after == 0 and times.size() == 3 and released
		and mark == [21, 0, 0, 1, LiquidDispatchPlan.readback_rows().size(), 1])
	var shown := failures.slice(0, LISTED)
	var msg := ("expected the device's readback to equal the twin's in every field, to leave the twin's state, to count as the twin counts and "
		+ "to cost one read and %d dispatches when it is built: on the %d scenes after %s substeps (%d readbacks), which between them show %s; "
		+ "on the %d states laid for the merge and the sandbox's, each over stale slots and read twice (%d readbacks), the two past their "
		+ "lists' room %s by the slow road; through the held readback's history on the %d scenes at rest (%d readbacks: read, held, a tick "
		+ "slept through with no dispatch, a stage alone, read again with nothing touched, a pressure solve alone, woken by a mask on a "
		+ "pool cell, a substep run since the held one with the verdict "
		+ "read, the tick after a readback that alone found the pool asleep, an edit with spawn entries taken, the save, an apply with no "
		+ "spawn, a load, a state uploaded over a held readback, the spigot on); the readback behind an apply that handed nothing and a read "
		+ "of the driver's words to go to the device and hold, [the apply's dispatches, built by the twin, by the device, reads, dispatches, "
		+ "released] = [21, 0, 0, 1, %d, 1]; a live count held too small "
		+ "to be one error, with nothing run and with a substep halted first, a count held above it to be none, and a count held too "
		+ "small under a readback that holds to be one error with the count taken, [lines by the call, "
		+ "lines by the readback, the solver's count after it] four times and released = [0, 1, 11, 0, 1, 11, 0, 0, 11, 0, 1, 11, 1]; the "
		+ "hold after a fault to be the fault's one error, [lines by the call, the call recorded, lines by the readback, its reads, built by "
		+ "the twin, by the device, the count after, the next readback's reads, dispatches, lines, the same object, released] = [0, 1, 1, 2, "
		+ "0, 0, 11, 0, 0, 0, 1, 1]; the hold with the count a group short, [reads, built by the twin, by the device, lines, the count "
		+ "after, released] = [1, 0, 0, 1, 70, 1] with the state the twin's but for the merge's scratch; nothing else "
		+ "logged and every solver released; got %d difference(s)%s%s, %d scene, "
		+ "%d case and %d held readbacks, seen %s, not seen %s, by the slow road %s, at rest [dispatches of the tick slept through, of the "
		+ "tick after the readback, saves equal, moved when woken] %s, the hold's mark %s, the short count %s, after a fault %s, across a group's edge %s, "
		+ "logged in the quiet part %s, %d line(s) by the short counts, %d after, released %s; the readback's time: %s") % [
			LiquidDispatchPlan.readback_rows().size(), scenes.size(), str(AFTER), AFTER.size() * scenes.size(), str(MUST_SEE), cases.size(),
			2 * cases.size(), str(slow_wanted), LiquidParityScenes.AT_REST.size(), 23 * LiquidParityScenes.AT_REST.size(),
			LiquidDispatchPlan.readback_rows().size(),
			failures.size(), "" if failures.is_empty() else ", the first: ", "; ".join(shown), scene_checks, case_checks, held_checks,
			str(seen), str(unmet), str(slow), str(held), str(mark), str(short), str(faulted), str(across), str(quiet.slice(0, LISTED)), loud, after,
			str(released),
			"; ".join(times)]
	return {"name": TEST_NAME, "pass": ok, "msg": msg, "differences": failures}
