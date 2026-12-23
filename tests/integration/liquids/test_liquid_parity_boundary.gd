class_name TestLiquidParityBoundary
extends RefCounted
## Integration test, windowed (liquids design 2026-11-02, sections 3, 6.4,
## 7.3, 8 and 9: P7, T4 and T8, "the twin and the GPU hash-identical at
## every tick boundary"; exact S6; rulings R47, R108 and R120; plan Task
## 21b): whole ticks under CellTick on the GPU solver beside the same
## ticks on the twin, the boundary's readback, build and apply with the
## tick's substeps between them, as the sandbox runs them. Headless there
## is no device and the test is skipped with a counted SKIP line
## (LiquidParity.device_or_skip), never a silent pass. One hash is pinned,
## and it is the twin's own: the golden scene's GOLDEN_LIQUIDS
## (TestLiquidScenarios), which the device must reproduce; every other
## comparison is the device against the twin beside it.
##
## A scene is two CellTicks built alike, one driving a LiquidTwinSolver
## and one a LiquidGpuSolver put where that twin stands
## (LiquidParity.stand_at), run tick for tick by the sequence of
## LiquidTestHelpers.run_to_hash_point: the substeps the tick before owes,
## then run_tick, which leaves the tick at its hash point (ruling R47).
## At every hash point of a scene that is read (SCENES' third column):
##   - CellTick.state_hash() is equal, the world's, the solver's and what
##     waits folded together;
##   - the readback the bridge took at the tick's build is equal in every
##     field (LiquidParity.compare_readbacks), the count of spawn entries
##     taken among them;
##   - the solver's state is equal in every array and scalar
##     (LiquidParity.compare), the scratch the hash does not cover too;
##   - the driver's verdict and wake are the twin's and no fault stands;
##     the counts of substeps run and skipped and of readbacks built are
##     equal; live_count() is the twin's;
##   - the bridge's waiting entries and their first index are equal, and
##     the tick's messages;
##   - the two solvers' saves are equal (plan Task 21b's fix round 1, the
##     tests review's Important 1): the tick the last apply took and the
##     count of spawn entries it took are in the save and in no hash.
## The scenes, each chosen for what its applies carry (shown by the
## twin's own figures, the vacuity guard: MUST_SEE over what the twin's
## ticks held):
##   golden      the golden scene, 20 ticks: the spigot on for eight ticks
##               and off after, an energy edit in most ticks; its hash at
##               tick 20 is GOLDEN_LIQUIDS on both;
##   golden_unread  the same 20 ticks with nothing read between them but
##               what the ticks themselves read (the sandbox's path: the
##               solver's count a cover from apply to readback, the
##               verdict unknown through the tick): the hash at tick 20
##               is GOLDEN_LIQUIDS;
##   wash        the scenario suite's stream beside a sand pile, 22 ticks:
##               sediment the handoff pass removes (removes that kill) and
##               erosion's spawn requests;
##   laid        its water laid on mercury, 16 ticks: liquid painted by
##               the world, a cell a request, which the splits then divide;
##   laid_unread the same 16 ticks with nothing read between them: after
##               an apply whose spawns and splits raised the live count
##               the solver holds a cover and no count, and the calls of
##               substeps that follow are sized by it (a cover below the
##               device's count halts them, with an error);
##   bubble      its steam bubble in the calm pool, 12 ticks: a gas
##               particle that escapes, so the live count falls, and the
##               pool then rests;
##   sky         the calm pool with a cell of water painted into a sky
##               cell at tick 4, 10 ticks: the next build removes it (a
##               remove that kills what the spawn and its split left
##               there), the count falls and the pool rests again;
##   burner      the calm pool with the burner lit at tick 3, 9 ticks: a
##               pool asleep that takes energy edits tick after tick and
##               stays asleep;
##   refusal, tail, mixed  the pool's scenes on a 4x4 world
##               (TestLiquidPool's): spawn entries the pool refuses, the
##               count taken, the entries that wait in the bridge and are
##               handed again, and the spigot cut to the pool's room;
##   spigot_over_rest, spigot_over_rest_unread
##               the calm pool, at rest from its first tick's substeps on,
##               and the spigot turned on over it at tick 5 and off at
##               tick 8, 11 ticks (fix round 1, the tests review's scene).
##               The apply of tick 5 hands the event and nothing else to a
##               pool the solver knows at rest: it is not dispatched, and
##               what is left of the twin's apply is the CPU's to do with
##               no dispatch (LiquidApplyRest's header): the tick taken
##               (the spigot's draws in tick 5's substeps are keyed by
##               it), the event's words written, the solver's copy of
##               `on` and of the rate set (the next call's dispatches hold
##               the spigot's stage and its covers follow the law), the
##               wake written. Read at every hash point and unread: unread
##               the solver's copy of the event is its own from the apply
##               to the next readback;
##   calm_two_removes, calm_two_removes_unread
##               the calm pool, asleep, takes two removes of one key at
##               tick 4, 14 ticks (the tests review's Minor 1). They are
##               queued on the bridge's edits before the tick, on both
##               sides alike: no pass of the world removes liquid from a
##               pool at rest at 16x12, and the bridge's queue is the road
##               every remove takes to the apply. The cell, (8, 9), the
##               cell above the well, holds eight particles of 131_072,
##               the pool's 24 to 31. The first remove, 524_288 of
##               1_048_576, takes floor(131_072 * 524_288 / 1_048_576) =
##               65_536 of each and leaves no remainder; the second,
##               400_000 of 1_048_576, takes floor(65_536 * 400_000 /
##               1_048_576) = 25_000 of each, 200_000, and its remainder
##               of 200_000 goes in index order: four particles of 40_536
##               die and the fifth gives 37_856. (The edits' sort is
##               stable, so the two run in the order they were queued.) So
##               the pool is asleep when the removes come and they wake
##               it; the compaction moves survivors down in the middle of
##               the pool, 64 particles to 60; and the pool flows and
##               rests again;
##   rest        the calm pool, 8 ticks with nothing read between them:
##               the rule of ruling R120 (3). The pool rests from its
##               first tick's substeps on. What the device records and
##               reads in each tick, counted around the tick's own calls
##               (the substeps owed and run_tick):
##                 tick 0  the readback built (8 dispatches and the one
##                         read) and the apply (21): 29 and 1;
##                 tick 1  the substeps of tick 0, recorded (1 + 12 * 89 =
##                         1069, a substep's 89 with the settle stage's
##                         24; the device runs two and sleeps through
##                         ten), the readback (8, 1) and the apply (21):
##                         1098 and 1;
##                 tick 2  the substeps of tick 1, recorded again, the
##                         apply having left the verdict unknown, and
##                         slept through; the readback, handed back after
##                         its read (8, 1); and no apply: the read showed
##                         the pool at rest on the last apply: 1077 and
##                         1;
##                 ticks 3 to 7  nothing: the solver knows itself asleep,
##                         the readback is handed back untouched and the
##                         apply is not dispatched: 0 and 0.
##               The readbacks are equal at every tick, and after the
##               eight ticks the hash, the state and the counts.
## Break: any stage of the apply that differs from the twin's by a word
## (the hash, the state or the next readback shows it), a wake lost or
## made (the verdict or the counts of substeps), a count of entries taken
## that is not the pool's (what waits), an apply dispatched for a pool at
## rest or left out for one that is not (the counts of the scene at
## rest, or its state), or a cover below the device's count (a fault is
## logged).

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const S := preload("res://tests/unit/test_liquid_scenarios.gd")
const P := preload("res://tests/unit/test_liquid_pool.gd")
const TEST_NAME := "liquid_parity_boundary"

const ONE := FixedMath.FRAC_ONE
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
## The most differences a message lists.
const LISTED := 8
## The scenes: [name, ticks, whether every hash point is read].
const SCENES: Array[Array] = [
	["golden", L.GOLDEN_TICKS, true], ["golden_unread", L.GOLDEN_TICKS, false], ["wash", 22, true], ["laid", 16, true],
	["laid_unread", 16, false], ["bubble", 12, true], ["sky", 10, true], ["burner", 9, true], ["refusal", 6, true], ["tail", 8, true],
	["mixed", 6, true], ["spigot_over_rest", 11, true], ["spigot_over_rest_unread", 11, false], ["calm_two_removes", 14, true],
	["calm_two_removes_unread", 14, false], ["rest", 8, false],
]
## The sky cell the sky scene paints: (8, 0) of the 16x12 cauldron.
const SKY_CELL := 8
## The ticks at which spigot_over_rest turns the spigot on and off.
const SPIGOT_ON_TICK := 5
const SPIGOT_OFF_TICK := 8
## calm_two_removes: the tick before which the two removes are queued, the
## cell they take from, (8, 9) of the 16x12 cauldron, and their amounts,
## each of the cell's whole ONE as the merge would report it.
const REMOVE_TICK := 4
const REMOVE_CELL := 152
const REMOVE_AMOUNTS: Array[int] = [ONE / 2, 400_000]
## What the scenes must show between them (seen), each at least once.
const MUST_SEE: PackedStringArray = [
	"a tick the spigot is on", "a tick the spigot is off after it was on", "an energy edit", "a remove among a tick's edits",
	"a spawn request", "a tick whose live count fell", "a tick the twin slept through", "an energy edit of a pool asleep",
	"entries that wait in the bridge", "a readback that reports entries refused", "a tick whose apply merged or split and carried no edit",
	"a spigot turned on over a pool asleep with nothing else handed", "a remove on a pool asleep", "a split refused at a full pool",
	"splits that pass the groups of the cover before them",
]


static func run_test(_tree: SceneTree) -> Dictionary:
	var skip := LiquidParity.device_or_skip()
	if not skip.is_empty():
		skip["name"] = TEST_NAME
		return skip
	return check()


static func paint(tick: int, cell: int, sub: int, amount: int, own: int) -> Dictionary:
	## One paint event as CellTick.apply_inputs takes it.
	return {"tick": tick, "type": "paint", "cell": cell, "substance": sub, "amount": amount, "owner": own}


static func scene_tick(scene_name: String) -> CellTick:
	## The scene's CellTick before its first tick, a twin solver attached
	## and its events queued.
	var t: CellTick = null
	match scene_name:
		"golden", "golden_unread":
			t = L.golden_setup()
		"wash":
			t = L.cauldron(16, 12)
			t.apply_inputs([paint(0, S.PILE_EDGE, H.SAND, ONE, CellWorld.OWNER_POWDER), paint(0, S.PILE_BACK, H.SAND, ONE, CellWorld.OWNER_POWDER),
				L.pour(0, S.WASH_NOZZLE_X, true), L.pour(S.WASH_OFF_TICK, S.WASH_NOZZLE_X, false)])
		"laid", "laid_unread":
			t = L.cauldron(16, 12)
			var events := [paint(0, S.WELL, H.MERCURY, ONE, CellWorld.OWNER_LIQUID)]
			for x in range(5, 12):
				events.append(paint(0, t.world.idx(x, S.FLOOR_ROW), H.MERCURY, ONE, CellWorld.OWNER_LIQUID))
			for x in range(3, 14):
				events.append(paint(S.LAID_TICK, t.world.idx(x, S.FLOOR_ROW - 1), H.WATER, ONE, CellWorld.OWNER_LIQUID))
			t.apply_inputs(events)
		"bubble":
			t = S.calm_pool(16)
			t.apply_inputs([paint(S.BUBBLE_TICK, S.WELL, H.STEAM, S.BUBBLE_AMOUNT, CellWorld.OWNER_GAS)])
		"sky":
			t = S.calm_pool(16)
			t.apply_inputs([paint(4, SKY_CELL, H.WATER, ONE, CellWorld.OWNER_LIQUID)])
		"burner":
			t = S.calm_pool(16)
			t.apply_inputs([{"tick": 3, "type": "burner", "on": true}])
		"refusal":
			t = P.refusal_scene()
		"tail":
			t = P.tail_scene()
		"mixed":
			t = P.mixed_scene()
		"spigot_over_rest", "spigot_over_rest_unread":
			t = S.calm_pool(16)
			t.apply_inputs([L.pour(SPIGOT_ON_TICK, L.GOLDEN_NOZZLE_X, true), L.pour(SPIGOT_OFF_TICK, L.GOLDEN_NOZZLE_X, false)])
		"calm_two_removes", "calm_two_removes_unread", "rest":
			t = S.calm_pool(16)
	return t


static func queue_edits(scene_name: String, tick: int, t: CellTick) -> void:
	## What a scene queues on the bridge's edits before the tick `tick`,
	## beside its events: the two removes of calm_two_removes (the header's
	## paragraph), before REMOVE_TICK.
	if scene_name.begins_with("calm_two_removes") and tick == REMOVE_TICK:
		for amount in REMOVE_AMOUNTS:
			t.bridge.edits.add_remove(REMOVE_CELL, H.WATER, LiquidConstants.KIND_LIQUID, amount, ONE)


static func on_device(t: CellTick) -> LiquidGpuSolver:
	## Gives the tick t a GPU solver in its twin's place: set up on the
	## tick's grid, substances and run seed, and put where the twin stands
	## (LiquidParity.stand_at: the particles a scene laid by hand, the
	## obstacle mask, the verdict and the wake). Returns the solver, which
	## has no device when the run has none.
	var twin := t.solver as LiquidTwinSolver
	var gpu := LiquidGpuSolver.new()
	gpu.setup(t.world.width, t.world.height, t.props, t.run_seed)
	if gpu.available():
		LiquidParity.stand_at(gpu, twin)
	t.solver = gpu
	return gpu


static func step(t: CellTick) -> void:
	## One tick by run_to_hash_point's sequence: the substeps the tick
	## before owes, then the boundary.
	if t.tick_index > 0:
		t.run_substeps()
	t.run_tick()


static func seen_in(t: CellTick, twin: LiquidTwinSolver, was: Dictionary, seen: Dictionary) -> void:
	## Counts in `seen` what the twin's tick, just run to its hash point,
	## holds of MUST_SEE; `was` carries the twin's figures of the tick
	## before ({"live", "on", "run"}) and is brought up to date.
	var asleep: bool = twin.get(LiquidParity.TWIN_ASLEEP)
	var woken: bool = twin.get(LiquidParity.TWIN_WOKEN)
	var on: bool = twin.state.spigot["on"]
	var edits := t.bridge.sent
	var removes := edits.kind.has(LiquidEdits.REMOVE)
	var energies := edits.kind.has(LiquidEdits.SET_ENERGY)
	if on:
		LiquidParity.count(seen, "a tick the spigot is on")
		if not bool(was.get("on", false)) and asleep and edits.size() == 0 and t.world.spawn_requests.is_empty():
			# The verdict at the hash point is the last substep's, which ran before the apply: the pool was asleep when the event came.
			LiquidParity.count(seen, "a spigot turned on over a pool asleep with nothing else handed")
	elif bool(was.get("on", false)):
		LiquidParity.count(seen, "a tick the spigot is off after it was on")
	if energies:
		LiquidParity.count(seen, "an energy edit")
		if asleep and not woken:
			LiquidParity.count(seen, "an energy edit of a pool asleep")
	if removes:
		LiquidParity.count(seen, "a remove among a tick's edits")
		if asleep:
			LiquidParity.count(seen, "a remove on a pool asleep")
	if not t.world.spawn_requests.is_empty():
		LiquidParity.count(seen, "a spawn request")
	var edited: bool = twin.get(LiquidParity.TWIN_EDITED)
	if edited and edits.size() == 0:
		# The twin marks an edit for an edit, a merge or a split: with no edit in the tick, its apply merged or split.
		LiquidParity.count(seen, "a tick whose apply merged or split and carried no edit")
	if twin.live_count() < int(was.get("live", 0)):
		LiquidParity.count(seen, "a tick whose live count fell")
	if t.tick_index > 1 and twin.substeps_run() == int(was.get("run", -1)):
		LiquidParity.count(seen, "a tick the twin slept through")
	if not t.bridge.waiting.is_empty():
		LiquidParity.count(seen, "entries that wait in the bridge")
	if t.bridge.readback.spawns_taken < int(was.get("handed", 0)):
		LiquidParity.count(seen, "a readback that reports entries refused")
	if split_refused(twin.state):
		LiquidParity.count(seen, "a split refused at a full pool")
	if splits_pass_cover(t, twin.state):
		LiquidParity.count(seen, "splits that pass the groups of the cover before them")
	was["live"] = twin.live_count()
	was["on"] = on
	was["run"] = twin.substeps_run()
	was["handed"] = LiqSpawn.entries_of(t.world.spawn_requests)


static func split_refused(s: LiquidState) -> bool:
	## Whether the walk of the twin's last apply refused a split for want
	## of a slot, read off the state s the apply left, where the pool was
	## full when the walk began. The cell lists in s are the ones the
	## apply built after its spawns, just before the walk, and its last
	## compaction does not rebuild them: their length, cell_start's last
	## entry, is the count of the particles the walk found. At the pool's
	## capacity the walk has no free slot from its first cell to its last
	## (a slot a merge empties is in use until the compaction behind the
	## walk), so it splits nothing, and a cell under SPLIT_BELOW stands as
	## it stood (the merges are other cells', above MERGE_ABOVE): a
	## particle above the spawn amount in such a cell is a split that was
	## due and refused. A walk that began with a slot or more free and
	## ran out of them is not seen here: the row is the full pool's.
	if s.cell_start[s.cell_count] < s.capacity:
		return false
	var alive := PackedInt32Array()
	alive.resize(s.cell_count)
	var large := PackedInt32Array()
	large.resize(s.cell_count)
	for i in range(s.live):
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		if amount > 0:
			alive[s.cell_of_particle(i)] += 1
		if amount > LiquidConstants.SPAWN_AMOUNT_Q:
			large[s.cell_of_particle(i)] += 1
	for cell in range(s.cell_count):
		if alive[cell] > 0 and alive[cell] < LiquidConstants.SPLIT_BELOW and large[cell] > 0:
			return true
	return false


static func splits_pass_cover(t: CellTick, s: LiquidState) -> bool:
	## Whether the splits of the tick's apply carried the particles past
	## the last group of the cover that stands before them (the tests
	## review's Minor 6: what makes a tick the judge of the last
	## compaction's cover), read off the twin's state s after the apply.
	## The device sizes the cell lists after the spawns by the count it
	## held and the entries handed, the readback's live count and the
	## requests' entries here, and the last compaction by that with the
	## splits' reserve (LiquidApplyLayout.covers). The lists in s are the
	## ones the walk found (split_refused), so their length is the count
	## before the splits; where no run of them is above MERGE_ABOVE the
	## walk merged nothing, the compaction behind it dropped nothing, and
	## live less that length is the splits made. They pass the cover's
	## groups when the particles then stand past the last slot the groups
	## of LINE_GROUP that hold the cover reach: a last compaction sized by
	## the cover without the reserve would count the survivors short.
	var listed := s.cell_start[s.cell_count]
	for cell in range(s.cell_count):
		if s.cell_start[cell + 1] - s.cell_start[cell] > LiquidConstants.MERGE_ABOVE:
			return false
	if s.live <= listed:
		return false
	var cover := mini(s.capacity, t.bridge.readback.live + LiqSpawn.entries_of(t.world.spawn_requests))
	var reach := LiquidDispatchPlan.groups_of(LiquidDispatchPlan.OVER_PARTICLES, s.width, s.height, cover)[0] * LiquidDispatchPlan.LINE_GROUP
	return s.live > reach


static func save_difference(twin: Dictionary, gpu: Dictionary) -> String:
	## "equal" when the two saves hold the same keys and values, else the
	## first key of the twin's save, in its order, that the device's lacks
	## or holds another value under, with the two values when they are
	## scalars, or the first key the device's holds beside them.
	for key: String in twin:
		if not gpu.has(key):
			return "%s: missing from the device's" % key
		if twin[key] != gpu[key]:
			if twin[key] is int:
				return "%s: twin %s, gpu %s" % [key, str(twin[key]), str(gpu[key])]
			return "%s differs" % key
	for key: String in gpu:
		if not twin.has(key):
			return "%s: in the device's alone" % key
	return "equal"


static func compare_point(scene_name: String, tick: int, t_twin: CellTick, t_gpu: CellTick, twin: LiquidTwinSolver, gpu: LiquidGpuSolver,
		failures: PackedStringArray) -> void:
	## Everything the header lists for one hash point; a difference is
	## appended as "scene, tick n: ...".
	var label := "%s, tick %d" % [scene_name, tick]
	var readbacks := LiquidParity.compare_readbacks(t_twin.bridge.readback, t_gpu.bridge.readback)
	if readbacks != "equal":
		failures.append("%s, the readback: %s" % [label, readbacks])
	if t_twin.state_hash() != t_gpu.state_hash():
		failures.append("%s: the hash is %d on the twin and %d on the device" % [label, t_twin.state_hash(), t_gpu.state_hash()])
	var difference := LiquidParity.compare(twin.state, gpu.download_state())
	if difference != "equal":
		failures.append("%s, the state: %s" % [label, difference])
	var words := gpu.driver_words()
	var asleep: bool = twin.get(LiquidParity.TWIN_ASLEEP)
	var woken: bool = twin.get(LiquidParity.TWIN_WOKEN)
	var driver: Array[int] = [1 if asleep else 0, 1 if woken else 0, 0]
	var held: Array[int] = []
	if words.size() == LiquidSubstepDriver.WORDS:
		held = [words[LiquidSubstepDriver.D_ASLEEP], words[LiquidSubstepDriver.D_WOKEN], words[LiquidSubstepDriver.D_FAULT]]
	if held != driver:
		failures.append("%s: the driver's words [asleep, woken, fault]: twin %s, gpu %s" % [label, str(driver), str(held)])
	var counts: Array[int] = [twin.substeps_run(), twin.substeps_skipped(), twin.readbacks_run(), twin.live_count()]
	var counted: Array[int] = [gpu.substeps_run(), gpu.substeps_skipped(), gpu.readbacks_run(), gpu.live_count()]
	if counted != counts:
		failures.append("%s: [substeps run, skipped, readbacks built, live]: twin %s, gpu %s" % [label, str(counts), str(counted)])
	if t_twin.bridge.waiting != t_gpu.bridge.waiting or t_twin.bridge.waiting_first != t_gpu.bridge.waiting_first:
		failures.append("%s: what waits: twin %d entries from %d, gpu %d from %d" % [label, t_twin.bridge.waiting.size(), t_twin.bridge.waiting_first,
			t_gpu.bridge.waiting.size(), t_gpu.bridge.waiting_first])
	if t_twin.messages != t_gpu.messages:
		failures.append("%s: the tick's messages: twin %s, gpu %s" % [label, str(t_twin.messages), str(t_gpu.messages)])
	var saves := save_difference(twin.save(), gpu.save())
	if saves != "equal":
		failures.append("%s, the save: %s" % [label, saves])


static func run_scene(scene_name: String, ticks: int, read: bool, failures: PackedStringArray, seen: Dictionary) -> Dictionary:
	## One scene on both solvers. Returns {"points": the hash points
	## compared, "costs": for a scene that is not read, [dispatches, reads]
	## of each tick on the device, "hash": the device's hash at the last
	## hash point, "twin_hash": the twin's, "released": whether the solver
	## was released}.
	var t_twin := scene_tick(scene_name)
	var t_gpu := scene_tick(scene_name)
	var twin := t_twin.solver as LiquidTwinSolver
	var gpu := on_device(t_gpu)
	if not gpu.available():
		failures.append("%s: the solver has no device after setup" % scene_name)
		return {"points": 0, "costs": [], "hash": 0, "twin_hash": 0, "released": true}
	var points := 0
	var costs: Array[int] = []
	var was := {}
	for tick in range(ticks):
		queue_edits(scene_name, tick, t_twin)
		queue_edits(scene_name, tick, t_gpu)
		var recorded := gpu.dispatches_recorded()
		var reads := gpu.device_reads()
		step(t_twin)
		step(t_gpu)
		costs.append_array([gpu.dispatches_recorded() - recorded, gpu.device_reads() - reads])
		seen_in(t_twin, twin, was, seen)
		if read:
			compare_point(scene_name, tick, t_twin, t_gpu, twin, gpu, failures)
			points += 1
		else:
			var readbacks := LiquidParity.compare_readbacks(t_twin.bridge.readback, t_gpu.bridge.readback)
			if readbacks != "equal":
				failures.append("%s, tick %d, the readback: %s" % [scene_name, tick, readbacks])
	if not read:
		compare_point(scene_name, ticks - 1, t_twin, t_gpu, twin, gpu, failures)
		points += 1
	var result := {"points": points, "costs": costs if not read else [], "hash": t_gpu.state_hash(), "twin_hash": t_twin.state_hash()}
	gpu.cleanup()
	result["released"] = not gpu.available()
	return result


static func check() -> Dictionary:
	## The scenes of SCENES. The result carries, beside the name, the
	## verdict and the message the runner prints, every difference found,
	## under "differences", for a tool that looks for one of them.
	var failures := PackedStringArray()
	var seen := {}
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var points := 0
	var released := true
	var golden: Array[int] = []
	var rest_costs: Array = []
	for row in SCENES:
		var scene_name: String = row[0]
		var ticks: int = row[1]
		var read: bool = row[2]
		var result := run_scene(scene_name, ticks, read, failures, seen)
		points += int(result["points"])
		released = released and bool(result["released"])
		if scene_name.begins_with("golden"):
			golden.append_array([int(result["twin_hash"]), int(result["hash"])])
		if scene_name == "rest":
			rest_costs = result["costs"]
	var logged := counter.logged()
	OS.remove_logger(counter)
	var unseen := PackedStringArray()
	for what in MUST_SEE:
		if int(seen.get(what, 0)) == 0:
			unseen.append(what)
	var rows := LiquidDispatchPlan.substep_rows(false).size()
	var readback := LiquidDispatchPlan.readback_rows().size()
	var apply := LiquidDispatchPlan.dispatches_of(LiquidDispatchPlan.OPEN).size()
	for stage_name in LiquidDispatchPlan.APPLY_STAGES:
		apply += LiquidDispatchPlan.dispatches_of(stage_name).size()
	var slept := 1 + SUBSTEPS * rows
	var expected_costs: Array = [readback + apply, 1, slept + readback + apply, 1, slept + readback, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var expected_points := 0
	for row in SCENES:
		var ticks: int = row[1]
		var read: bool = row[2]
		expected_points += ticks if read else 1
	var pinned: Array[int] = [S.GOLDEN_LIQUIDS, S.GOLDEN_LIQUIDS, S.GOLDEN_LIQUIDS, S.GOLDEN_LIQUIDS]
	if golden != pinned:
		failures.append("the golden scene's hash at tick %d, [twin, device] read at every tick and then unread: %s, not the pinned %d" % [
			L.GOLDEN_TICKS, str(golden), S.GOLDEN_LIQUIDS])
	if rest_costs != expected_costs:
		failures.append("the scene at rest: [dispatches, reads] of its eight ticks are %s, not %s" % [str(rest_costs), str(expected_costs)])
	if [rows, readback, apply] != [89, 8, 21]:
		failures.append("a substep is %d dispatches, a readback %d and an apply with no edit %d, not 89, 8 and 21" % [rows, readback, apply])
	var ok := failures.is_empty() and unseen.is_empty() and logged.is_empty() and released and points == expected_points and points > 0
	var msg := ("expected the %d scenes equal at their hash points (the hash, the readback, the state, the driver's words, the counts, what waits, "
		+ "the messages and the save; %d points), the golden scene's hash %d on the twin and on the device, read at every tick and unread, the scene at rest to cost "
		+ "[dispatches, reads] = %s over its eight ticks, every branch of MUST_SEE (%d) met, nothing logged and every solver released; got %d points, "
		+ "the golden hashes %s, the costs %s, not met %s, logged %s, released %s; %d difference(s)%s%s") % [
			SCENES.size(), expected_points, S.GOLDEN_LIQUIDS, str(expected_costs), MUST_SEE.size(), points, str(golden), str(rest_costs),
			str(unseen), str(logged.slice(0, LISTED)), str(released), failures.size(), "" if failures.is_empty() else ": ",
			"; ".join(failures.slice(0, LISTED))]
	return {"name": TEST_NAME, "pass": ok, "msg": msg, "differences": failures}
