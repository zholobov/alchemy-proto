class_name LiquidTwinSolver
extends LiquidSolver
## The twin solver (liquids design 2026-11-02, sections 3, 6.1, 6.4, 6.7;
## exact P5, P7): LiquidSolver over a LiquidState, driving the GDScript
## stages of src/liquids/twin in the design's order, the reference the GPU
## solver must match bit for bit (exact S6, T8). run_substeps(first,
## count) runs the substeps first to first + count - 1 of the current
## tick: for each, the spigot stage (LiqSpigot, when the spigot is on),
## then stages 1 to 15 with 3b, 3c and 13b (LiqClear, LiqCellLists,
## LiqP2g, LiqNormalise, LiqMass and LiqDensity (stages 3b and 3c, design
## 6.1 as amended 2026-11-09: the mass sum at the density each particle
## loads its cell with, ruling R24, then the density fields), LiqWallZero,
## LiqSaveVel, LiqGravity, LiqDivergence,
## LiqJacobi at JACOBI_ITERATIONS, LiqGradient, LiqExtrapolate,
## LiqViscosity, LiqWallZero (stage 12, the full pass again: ruling R27
## of 2026-11-09 tried the wall-only pass and fell back, stage_wall_zero.gd),
## LiqG2p, LiqBuoyancy (stage 13b, design 6.6
## as amended 2026-11-08 after probe 1: the Archimedes law on the
## particle, ruling R20), LiqAdvect, LiqSurface), then the flag's verdict
## is read and the flag flipped. The two flags (6.4): LiqClear zeroes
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
## state, and a substep that stored none of the first two mapped the
## state to itself, so running it again would reproduce the state
## (driver_skip_exact pins the hash equality with the skip on and off;
## skip_enabled is that test's switch, true in use). Across ticks the
## same rule holds through apply: an apply that carries only energy or
## solute edits, or an off spigot, wakes nothing, so a heated pool at
## rest stays asleep (6.4). This task's apply stores the spigot event
## into the state and records the tick and the wake; the edits,
## compaction, the spawns, the merge and the split are the plan's Task
## 10, as are readback (whose count readbacks_run holds), save and load,
## which stay the base's errors here; layer_bytes is Task 23's.
## state_hash (P7): FNV-1a 64 from FixedMath.FNV_OFFSET over the particle
## buffer's live * PARTICLE_WORDS words in index order, then p cell by
## cell, then the spigot's on (0 or 1), x_q, y_q, vel_x_q, vel_y_q,
## substance, rate_q and carry; the cell tick's hash folds it after the
## cell world's arrays (P7).

## The spigot event's fields (design 6.7), in the order apply copies them
## and state_hash folds the integer ones; carry is the solver's own and
## not in the event.
const EVENT_KEYS: Array[String] = ["on", "x_q", "y_q", "vel_x_q", "vel_y_q", "substance", "rate_q"]
const HASHED_INT_KEYS: Array[String] = ["x_q", "y_q", "vel_x_q", "vel_y_q", "substance", "rate_q", "carry"]

var state: LiquidState
## The test switch of P5: false runs every substep whatever the verdict,
## so a test can compare the hashes with and without the skip.
var skip_enabled := true

var _run_seed := 0
var _tick := 0
var _asleep := false
var _woken := false
var _substeps_run := 0
var _substeps_skipped := 0
var _readbacks_run := 0


func setup(width: int, height: int, props: CellProps, run_seed: int) -> void:
	## A fresh state over width by height with props' substance table
	## (LiquidState.set_substance_table, the construction the test
	## fixture shares) and no obstacle (the bridge uploads the mask),
	## awake, with the counters at 0.
	state = LiquidState.new(width, height, props.size())
	state.set_substance_table(props)
	_run_seed = run_seed
	_tick = 0
	_asleep = false
	_woken = false
	_substeps_run = 0
	_substeps_skipped = 0
	_readbacks_run = 0


func set_obstacles(mask: PackedInt32Array) -> void:
	## Copies the mask cell by cell (1 per wall cell, design 6.8) and wakes
	## the solver when any cell changed; the same mask again wakes nothing.
	assert(mask.size() == state.cell_count, "LiquidTwinSolver.set_obstacles: the mask is not cell_count long")
	for c in range(state.cell_count):
		if state.obstacle[c] != mask[c]:
			state.obstacle[c] = mask[c]
			_woken = true


func apply(edits: LiquidEdits, spawns: Array[Dictionary], spigot: Dictionary, tick_index: int) -> void:
	## This task's part of the boundary's apply (design 7.3): records the
	## tick for the spigot's hash draws, copies the event's seven fields
	## (EVENT_KEYS) into the state's spigot, the carry staying as it is
	## (the solver's own remainder, P6), and wakes the solver when the
	## edits carry a REMOVE, spawns is not empty or the spigot is on
	## (6.4). The edits themselves, the compaction, the spawns, the merge
	## and the split are the plan's Task 10, which extends this method.
	_tick = tick_index
	for key in EVENT_KEYS:
		assert(spigot.has(key), "LiquidTwinSolver.apply: the spigot event lacks " + key)
		state.spigot[key] = spigot[key]
	var on: bool = spigot["on"]
	if on or spawns.size() > 0 or edits.kind.has(LiquidEdits.REMOVE):
		_woken = true


func run_substeps(first: int, count: int) -> void:
	## Runs the substeps first to first + count - 1, or skips the rest of
	## the call once the skip rule above holds.
	assert(first >= 0 and count >= 0, "LiquidTwinSolver.run_substeps: a negative index or count")
	var on: bool = state.spigot["on"]
	for k in range(count):
		if skip_enabled and _asleep and not _woken and not on:
			_substeps_skipped += count - k
			return
		_run_substep(first + k)


func state_hash() -> int:
	## The fold of P7 described above.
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
	return state.live


func substeps_run() -> int:
	return _substeps_run


func substeps_skipped() -> int:
	return _substeps_skipped


func readbacks_run() -> int:
	return _readbacks_run


func _run_substep(index: int) -> void:
	## One substep: the spigot when on, stages 1 to 15 with 3b, 3c and
	## 13b, the verdict, the flip; it clears the wake and counts itself.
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
	LiqSurface.run(s)
	_asleep = s.changed[s.flag] == 0
	_woken = false
	s.flag = 1 - s.flag
	_substeps_run += 1
