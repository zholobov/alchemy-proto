class_name LiquidTwinSolver
extends LiquidSolver
## The twin solver (liquids design 2026-11-02, sections 3, 6.1, 6.4, 6.7;
## settling design 2026-11-23, 6.1 and 6.11; exact P5, P7): LiquidSolver
## over a LiquidState, driving the GDScript
## stages of src/liquids/twin in the design's order, the reference the GPU
## solver must match bit for bit (exact S6, T8). run_substeps(first,
## count) runs the substeps first to first + count - 1 of the current
## tick: for each, the spigot stage (LiqSpigot, when the spigot is on),
## then stages 1 to 15 with 3b, 3c, 13b and 14b (LiqClear, LiqCellLists,
## LiqP2g, LiqNormalise, LiqMass and LiqDensity (stages 3b and 3c, design
## 6.1 as amended 2026-11-09 and by the settling design's amendment 1 of
## 2026-12-14, S25: the gas's mass at the density each gas particle loads
## its cell with, ruling R24, and the liquid and sediment laid in the
## slab bank; then the thrust of the slabs taken as stratified and the
## density fields), LiqWallZero,
## LiqSaveVel, LiqGravity, LiqDivergence (the divergence alone since the
## settling design: no density correction),
## LiqJacobi at JACOBI_ITERATIONS, LiqGradient, LiqExtrapolate,
## LiqViscosity, LiqWallZero (stage 12, the full pass again: ruling R27
## of 2026-11-09 tried the wall-only pass and fell back, stage_wall_zero.gd),
## LiqG2p, LiqBuoyancy (stage 13b, design 6.6
## as amended 2026-11-08 after probe 1: the Archimedes law on the
## particle, ruling R20; on gas particles alone since the settling
## design), LiqAdvect, LiqSettle (stage 14b, the settling design's S1:
## the settle stage, after advection and before the free-surface
## conversion, in every substep that runs; it reads this substep's stage
## 3 fields and the particles as stage 14 left them, and every store it
## makes is of a particle word through LiquidState.set_particle, so the
## verdict below counts it with no flag of its own), LiqSurface), then
## the flag's verdict is read and the flag flipped. settle_flags is
## handed to the settle stage as the order of its threads
## (LiqSettle.REVERSED, LiqSettle.SHUFFLED: the test switch of S2's
## order test and of the gate H6, 0 in use, as skip_enabled is P5's; the
## stage takes no other flag and asserts it) and settle_tally as its
## tally (a probe's or a test's counters, null in use: they feed no law,
## so the substep stays a function of the state); the boundary's walk
## (LiqMergeSplit.run, in apply) is handed the same tally for S33's two
## counts. The two flags (6.4): LiqClear zeroes
## changed[flag], the one this substep writes, at the substep's start;
## the stages set it where the particles or p change (ruling R17 of
## 2026-11-02: LiquidState.set_particle and LiqJacobi's store of p); the
## driver reads it after stage 15 as the verdict (asleep when clear) and
## flips flag, so the next substep writes the other word and the GPU's
## stages of the next substep can read this verdict while that word is
## being cleared. The skip (6.4, exact P5): a substep is skipped, and the
## rest of the call with it (counted in substeps_skipped), when the last
## substep run left its flag clear (_asleep), nothing woke the solver
## since (_woken: set_obstacles on a changed mask, apply on a remove, a
## spawn or a spigot that is on) and the spigot is off; a substep that
## runs clears _woken and is counted in substeps_run; a fresh solver is
## awake. The skip is exact: a substep is a pure function of the
## particles, p, the obstacle mask, the substance table and the spigot
## state, and a substep that left neither of the first two changed (p
## judged from the solve's start to its end, LiqJacobi's header) mapped
## the state to itself, so running it again would reproduce the state
## (driver_skip_exact pins the hash equality with the skip on and off;
## skip_enabled is that test's switch, true in use). Across ticks the
## same rule holds through apply: an apply that carries only energy or
## solute edits, or an off spigot, wakes nothing, so a heated pool at
## rest stays asleep (6.4).
##
## The boundary's apply (design 3 step 4, 7.3; plan Task 10): the edits
## sorted (LiquidEdits.sort), the per-cell lists (LiqCellLists), the edits
## (LiqApply), compaction (LiqCompact), the spawns (LiqSpawn), the lists
## again, the boundary's walk (LiqMergeSplit.run: the mend, the merge
## and the split by the size rule of the settling design's 6.11),
## compaction again, then
## the spigot event's seven fields (EVENT_KEYS) copied into the state's
## spigot, the carry staying as it is (the solver's own remainder, P6),
## the tick recorded for the hash draws, the wake on a REMOVE, a spawn, a
## spigot that is on (6.4) or a mend, a merge or a split (ruling R29 of
## the plan's ledger: a merged or split particle is motion state no substep
## has mapped to itself, so the skip's reasoning, P5, needs a substep over
## it), and _edited on any edit or any merge or split (the slots' counts
## changed). The pool's bound (ruling R108 of 2026-11-11, plan Task
## 21a): the particle pool holds LiquidState.capacity slots and nothing
## appends past it. The spawn stage takes the entries of the requests in
## their order while a slot is free and refuses the tail (LiqSpawn.run);
## the count it took is kept (_spawns_taken, the last apply's, 0 for an
## apply with no request) and every readback reports it
## (BridgeReadback.spawns_taken), so that the bridge can hand the refused
## tail again. The apply wakes on a spawn it was handed, taken or not:
## the wake is by what the caller gave, which the GPU solver's CPU side
## knows too, where the count taken is the device's. A split happens only
## while a slot is free (LiqMergeSplit) and the spigot's stage asserts
## its substep's particles fit (LiqSpigot), the tick having cut the rate.
## The readback (7.2, 6.4): LiqMerge builds it from the state and
## LiquidState.clear_escaped then zeroes the escaped and spigot sums it
## copied (ruling R9 of 2026-11-02); it is counted in readbacks_run and
## held, and the held one is returned instead when nothing can have
## changed the merge since it was built: no substep ran since (a spawn or
## a mask change wakes the solver, whose substeps consume the wake, and a
## pool that rests again within the tick would otherwise return the
## readback built before the spawn, so the count of substeps since the
## last readback tells, not the wake), the solver is asleep and not woken,
## no edit was applied since (an energy edit does not wake the solver but
## the merge changed, 6.4) and the spigot is off. A held readback carries
## the tick's flows once (ruling R31): the escaped list and the spigot
## sums go out on the readback that was built, and every held return
## hands the merge back with them emptied (BridgeReadback.clear_flows)
## and its live count refreshed, so the bridge credits and books each
## tick's flows once. The save (P6; rulings R30 and R108) is
## {particles, live, p, spigot, tick, spawns_taken}: the particle
## buffer's live * PARTICLE_WORDS words, the live count, the pressure,
## the spigot's seven fields with its carry, the tick index the last
## apply set (the spigot's spread draws are keyed by it, 6.7, so a solver
## loaded mid-tick must draw the same) and the count of spawn entries the
## last apply took (the next readback reports it, and a save taken while
## a refused tail waits in the bridge must carry it), packed arrays and
## ints (the spigot's on a bool); load restores them, drops the held
## readback and the layer prepared
## and marks the solver awake (the changed flag is not state: a loaded
## solver runs its next substep, which maps a resting state to itself,
## P5). The layer is two calls (plan Task 23b; 23a's one call, ruling
## R167, cut in two so that the device's layer is made behind a frame's
## substeps and read a frame later): prepare_layer fixes
## LiquidLayer.bytes_of over a merge of the state as it stands
## (LiqMerge.run, the readback's own stage, so the layer is the one encode
## gives on the readback the next boundary would take) and answers true,
## at every call (the twin knows no cheaper road: a pool at rest is
## merged again); layer_bytes hands the bytes fixed, empty before any
## prepare since setup and since a load. A prepare counts no readback,
## holds nothing, clears no flow and changes no word the hash, the save
## or a readback reads: the merge writes only its scratch (the eight
## merge_* rows), which every merge zeroes at its start, and leaves it as
## a readback's merge of the same state does; the GPU solver's layer
## leaves the device's scratch so too, so the two move alike.
## state_hash (P7): FNV-1a 64 from FixedMath.FNV_OFFSET over the particle
## buffer's live * PARTICLE_WORDS words in index order, then p cell by
## cell, then the spigot's on (0 or 1), x_q, y_q, vel_x_q, vel_y_q,
## substance, rate_q and carry; the cell tick's hash folds it after the
## cell world's arrays (P7).
##
## The substance table (rulings R65, R109 and R135 of 2026-11-12). setup
## asks LiquidTableRange before it builds anything: a table that holds a
## substance the arithmetic of a liquid portion cannot carry (a carried
## substance of density 0 or less, on which stage 13b stopped in the
## middle of a run; a portion at the bound that would not weigh inside a
## word; a density-capacity product at or past 2^42) is refused with an
## error that names the substance and the figure, and the twin is not set
## up: it holds no state, table_fault says why, and each of its methods
## that reads the state (set_obstacles, apply, run_substeps, readback,
## save, load, state_hash, live_count) is an error that names the fault,
## changes nothing and returns the neutral value. It never runs with a
## table it refused by setup; a later setup on a table in range sets it
## up as any other. A state assigned to `state` by hand carries its own
## three substance columns and is not asked the check, whatever
## table_fault still says: that road is the test harness's and the GPU
## solver's own (its twin over a state read back from the device,
## LiquidGpuSolver._twin_over), and no production caller hands a twin a
## table by it.

## The spigot event's fields (design 6.7), in the order apply copies them
## and state_hash folds the integer ones; carry is the solver's own and
## not in the event.
const EVENT_KEYS: Array[String] = ["on", "x_q", "y_q", "vel_x_q", "vel_y_q", "substance", "rate_q"]
const HASHED_INT_KEYS: Array[String] = ["x_q", "y_q", "vel_x_q", "vel_y_q", "substance", "rate_q", "carry"]

var state: LiquidState
## The test switch of P5: false runs every substep whatever the verdict,
## so a test can compare the hashes with and without the skip.
var skip_enabled := true
## The order of the settle stage's threads (LiqSettle.REVERSED,
## LiqSettle.SHUFFLED): the test switch of S2 and H6, 0 in use. The
## stage asserts that no other flag is set.
var settle_flags := 0
## The settle stage's tally, null in use: a probe's or a test's counters,
## which feed no law. The boundary's walk counts S33's divisions and its
## flight refusals in it (LiqMergeSplit.run).
var settle_tally: LiqSettleTally = null

var _run_seed := 0
var _tick := 0
var _asleep := false
var _woken := false
var _substeps_run := 0
var _substeps_skipped := 0
var _readbacks_run := 0
## How many spawn entries the last apply's spawn stage took (ruling R108:
## the tail past it found the pool full and was refused); every readback
## reports it.
var _spawns_taken := 0
## The readback skip's state: whether an apply carried an edit since the
## last readback, the readback held, and the substeps run since it was
## built.
var _edited := false
var _held: BridgeReadback = null
var _ran_since_readback := 0
## The layer the last prepare_layer fixed, empty before any since setup
## and since a load.
var _layer := PackedByteArray()
## Why the last setup refused its substance table (LiquidTableRange.fault),
## "" when it took it and before any setup.
var _table_fault := ""


func setup(width: int, height: int, props: CellProps, run_seed: int) -> void:
	## A fresh state over width by height with props' substance table
	## (LiquidState.set_substance_table, the construction the test
	## fixture shares) and no obstacle (the bridge uploads the mask),
	## awake, with the counters at 0 and no readback held. A table out of
	## range (LiquidTableRange.fault; the header's last paragraph) is an
	## error that names the substance and the figure: no state is built,
	## the counters are at 0 and nothing is held.
	_table_fault = LiquidTableRange.fault(props)
	state = null
	if _table_fault == "":
		state = LiquidState.new(width, height, props.size())
		state.set_substance_table(props)
	else:
		push_error("LiquidTwinSolver.setup: the substance table is refused: %s; the solver is not set up" % _table_fault)
	_run_seed = run_seed
	_tick = 0
	_asleep = false
	_woken = false
	_substeps_run = 0
	_substeps_skipped = 0
	_readbacks_run = 0
	_spawns_taken = 0
	_edited = false
	_held = null
	_ran_since_readback = 0
	_layer = PackedByteArray()


func table_fault() -> String:
	## "" when the last setup took its substance table, else why it
	## refused it (LiquidTableRange.fault): the twin then holds no state.
	return _table_fault


func lost() -> String:
	## "" always: the twin reads no device, so no read of one can fail
	## (ruling R140 of 2026-11-12).
	return ""


func unusable() -> String:
	## "" when the twin holds a state; else that it is not set up, with
	## the table's fault when its setup refused its table (the interface's
	## one answer: the tick and the twin's own refusals read it).
	if state != null:
		return ""
	return "the solver is not set up" + ("" if _table_fault == "" else ": its substance table was refused: " + _table_fault)


func set_obstacles(mask: PackedInt32Array) -> void:
	## Copies the mask cell by cell (1 per wall cell, design 6.8) and wakes
	## the solver when any cell changed; the same mask again wakes nothing.
	if _not_set_up("set_obstacles"):
		return
	assert(mask.size() == state.cell_count, "LiquidTwinSolver.set_obstacles: the mask is not cell_count long")
	for c in range(state.cell_count):
		if state.obstacle[c] != mask[c]:
			state.obstacle[c] = mask[c]
			_woken = true


func apply(edits: LiquidEdits, spawns: Array[Dictionary], spigot: Dictionary, tick_index: int) -> void:
	## The boundary's apply described above (design 7.3): the stages in
	## their order, the count of spawn entries the pool took kept (ruling
	## R108), then the spigot event, the tick, the wake and the edited
	## mark (R29: a merge or a split sets both).
	if _not_set_up("apply"):
		return
	_tick = tick_index
	var s := state
	edits.sort()
	LiqCellLists.run(s)
	LiqApply.run(s, edits)
	LiqCompact.run(s)
	_spawns_taken = LiqSpawn.run(s, spawns, _tick, _run_seed)
	LiqCellLists.run(s)
	var reshaped := LiqMergeSplit.run(s, _tick, _run_seed, settle_tally)
	LiqCompact.run(s)
	for key in EVENT_KEYS:
		assert(spigot.has(key), "LiquidTwinSolver.apply: the spigot event lacks " + key)
		s.spigot[key] = spigot[key]
	var on: bool = spigot["on"]
	if on or spawns.size() > 0 or edits.kind.has(LiquidEdits.REMOVE) or reshaped:
		_woken = true
	if edits.size() > 0 or reshaped:
		_edited = true


func run_substeps(first: int, count: int) -> void:
	## Runs the substeps first to first + count - 1, or skips the rest of
	## the call once the skip rule above holds.
	if _not_set_up("run_substeps"):
		return
	assert(first >= 0 and count >= 0, "LiquidTwinSolver.run_substeps: a negative index or count")
	var on: bool = state.spigot["on"]
	for k in range(count):
		if skip_enabled and _asleep and not _woken and not on:
			_substeps_skipped += count - k
			return
		_run_substep(first + k)


func readback() -> BridgeReadback:
	## The readback described above: the held one, its flows emptied and
	## its live refreshed (R31), when nothing can have changed the merge
	## since it was built, else built by LiqMerge, the sums it copied
	## cleared, counted and held. Either carries the count of spawn
	## entries the last apply took (ruling R108). null, with its error,
	## from a twin that was not set up.
	if _not_set_up("readback"):
		return null
	var on: bool = state.spigot["on"]
	if _held != null and _ran_since_readback == 0 and _asleep and not _woken and not _edited and not on:
		_held.clear_flows()
		_held.live = state.live
		_held.spawns_taken = _spawns_taken
		return _held
	_held = LiqMerge.run(state)
	_held.spawns_taken = _spawns_taken
	state.clear_escaped()
	_edited = false
	_ran_since_readback = 0
	_readbacks_run += 1
	return _held


func save() -> Dictionary:
	## The save of P6 described above: copies of the particle buffer's
	## live words, live, p, the spigot state with its carry, the tick
	## (R30) and the count of spawn entries the last apply took (R108).
	## Empty, with its error, from a twin that was not set up.
	if _not_set_up("save"):
		return {}
	var s := state
	return {"particles": s.particles.slice(0, s.live * LiquidConstants.PARTICLE_WORDS), "live": s.live,
		"p": s.p.duplicate(), "spigot": s.spigot.duplicate(), "tick": _tick, "spawns_taken": _spawns_taken}


func load(data: Dictionary) -> void:
	## Restores a save into the state (its shape asserted), the tick and
	## the count of spawn entries taken, drops the held readback and the
	## layer prepared and marks the solver awake; nothing else is resized,
	## since the grid and the table are setup's.
	if _not_set_up("load"):
		return
	var s := state
	var particles: PackedInt32Array = data["particles"]
	var live: int = data["live"]
	var p: PackedInt32Array = data["p"]
	var spigot: Dictionary = data["spigot"]
	var tick: int = data["tick"]
	var spawns_taken: int = data["spawns_taken"]
	assert(particles.size() == live * LiquidConstants.PARTICLE_WORDS, "LiquidTwinSolver.load: the particles are not live * PARTICLE_WORDS words")
	assert(p.size() == s.cell_count, "LiquidTwinSolver.load: p is not cell_count long")
	for key in EVENT_KEYS:
		assert(spigot.has(key), "LiquidTwinSolver.load: the spigot lacks " + key)
	assert(spigot.has("carry"), "LiquidTwinSolver.load: the spigot lacks carry")
	assert(tick >= 0, "LiquidTwinSolver.load: a negative tick")
	assert(spawns_taken >= 0, "LiquidTwinSolver.load: a negative count of spawn entries taken")
	s.particles = particles.duplicate()
	s.live = live
	s.p = p.duplicate()
	s.spigot = spigot.duplicate()
	_tick = tick
	_spawns_taken = spawns_taken
	_asleep = false
	_woken = false
	_edited = false
	_held = null
	_ran_since_readback = 0
	_layer = PackedByteArray()


func state_hash() -> int:
	## The fold of P7 described above; 0, with its error, from a twin that
	## was not set up.
	if _not_set_up("state_hash"):
		return 0
	var s := state
	var h := FixedMath.FNV_OFFSET
	for i in range(s.live * LiquidConstants.PARTICLE_WORDS):
		h = FixedMath.fnv1a64(h, s.particles[i])
	for c in range(s.cell_count):
		h = FixedMath.fnv1a64(h, s.p[c])
	var on: bool = s.spigot["on"]
	h = FixedMath.fnv1a64(h, 1 if on else 0)
	for key in HASHED_INT_KEYS:
		var value: int = s.spigot[key]
		h = FixedMath.fnv1a64(h, value)
	return h


func live_count() -> int:
	if _not_set_up("live_count"):
		return 0
	return state.live


func substeps_run() -> int:
	return _substeps_run


func substeps_skipped() -> int:
	return _substeps_skipped


func readbacks_run() -> int:
	return _readbacks_run


func prepare_layer() -> bool:
	## The layer described above fixed for layer_bytes, and true; false,
	## with its error, from a twin that was not set up.
	if _not_set_up("prepare_layer"):
		return false
	_layer = LiquidLayer.bytes_of(LiqMerge.run(state))
	return true


func layer_bytes() -> PackedByteArray:
	## The layer the last prepare_layer fixed; empty before any since setup
	## and since a load, and, with its error, from a twin that was not set
	## up.
	if _not_set_up("layer_bytes"):
		return PackedByteArray()
	return _layer


func _not_set_up(method: String) -> bool:
	## Whether the twin holds no state, which is how a setup that refused
	## its substance table leaves it (and a twin never set up): the
	## refusal of every method that reads the state, an error that names
	## the method and why the twin cannot be used (unusable: the table's
	## fault among it). A twin given a state by hand (the GPU solver's
	## hash, save and load go through one) is set up.
	var why := unusable()
	if why == "":
		return false
	push_error("LiquidTwinSolver.%s: %s; nothing is run" % [method, why])
	return true


func _run_substep(index: int) -> void:
	## One substep: the spigot when on, stages 1 to 15 with 3b, 3c, 13b
	## and 14b, the verdict, the flip; it clears the wake and counts
	## itself.
	var s := state
	var on: bool = s.spigot["on"]
	if on:
		LiqSpigot.run(s, _tick, index, _run_seed)
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)
	LiqMass.run(s)
	LiqDensity.run(s)
	LiqWallZero.run(s)
	LiqSaveVel.run(s)
	LiqGravity.run(s)
	LiqDivergence.run(s)
	LiqJacobi.run(s, LiquidConstants.JACOBI_ITERATIONS)
	LiqGradient.run(s)
	LiqExtrapolate.run(s)
	LiqViscosity.run(s)
	LiqWallZero.run(s)
	LiqG2p.run(s)
	LiqBuoyancy.run(s)
	LiqAdvect.run(s)
	LiqSettle.run(s, settle_flags, settle_tally)
	LiqSurface.run(s)
	_asleep = s.changed[s.flag] == 0
	_woken = false
	s.flag = 1 - s.flag
	_substeps_run += 1
	_ran_since_readback += 1
