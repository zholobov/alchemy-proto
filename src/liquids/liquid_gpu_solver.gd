class_name LiquidGpuSolver
extends LiquidSolver
## The GPU solver (liquids design 2026-11-02, sections 3, 4, 6.1, 6.4,
## 6.7, 8 and 13; exact S1 to S6, P5, T8; plan Tasks 17 to 21):
## LiquidSolver over a local RenderingDevice. It is two files since plan
## Task 21a (ruling R106; the seam the review of Task 20 named, the device
## against what is run on it). The frame, LiquidGpuFrame, is the device
## and what lies on it: one storage buffer per LiquidState array under
## the array's name and in the array's int32 layout, so that a GLSL stage
## reads the words the twin's stage reads, at the same offsets, the
## substance table, the constants, the stages compiled, a state's arrays
## and scalars going up and coming back, and the gate, the three doors
## through which anything reaches the device. This class holds a frame
## and no device, and is what is run on it and what the CPU knows of it:
## the substep driver (run_substeps is the twin's, word for word), the
## range of an uploaded state, the wake on a changed obstacle mask, the
## counts, and the hash, the save and the load read through the frame.
## The stages (plan Task 18: stages 1 to 7 of a substep, with 3b and 3c;
## Task 19: stages 8 to 12; Task 20: stages 13 to 15 with 13b, the
## spigot's stage and the substep's driver; Task 21 adds the boundary) are
## integer GLSL compute shaders, each bit-equal to its twin class.
##
## The device. setup sets the frame up (LiquidGpuFrame.setup makes the
## device). A run without one, headless or on a machine with no GPU,
## leaves the solver unavailable: available() is false and every method
## is a no-op that returns the neutral value (no state, no readback, 0,
## an empty save), for the sandbox to report (plan Task 23). The shape and
## the push constant block are the frame's either way.
##
## The state up and back. upload_state writes every array and the scalars
## of a LiquidState through the frame (LiquidGpuFrame.write_state), then
## the driver's words; upload_refusal says beforehand, in words, why a
## state cannot be taken (the frame's question), and a refused upload
## writes nothing. download_state reads the driver's words, then every
## buffer into a new LiquidState (LiquidGpuFrame.read_state): a read the
## device fails is an error and no state at all. Both are the parity
## harness's and the hash's; neither runs per tick (design 8, P7).
##
## The range of the words (plan Task 20; the review of Task 18's M1). A
## stage indexes its buffers by words of the state: the flag, a particle's
## cell, its substance, its kind, the spigot's words. The twin stops on a
## word out of range; a shader would write where the word says. So an
## upload also asks LiquidStateRange for the state's fault and the solver
## keeps it (range_fault): the frame takes the state up and hands it back
## as it is, which is what the harness's round-trip fixture needs, and
## every method that would run a stage on it (run_substeps, run_stage,
## run_jacobi) refuses with an error that names the fault, and runs
## nothing. load refuses a save whose state is out of range and changes
## nothing. It is not upload_refusal's question, which is about sizes and
## stays what it was.
##
## state_hash, save and load go through the frame and through the twin's
## own code: a LiquidTwinSolver set over the state read back folds the
## hash (P7), forms the save (P6: the particle buffer's live words, live,
## p, the spigot state with its carry, and the tick, which is this
## solver's) and restores one, so the two solvers' hashes and saves agree
## by construction and a field the twin's save gains is carried here once
## its array has a line in the frame's list.
##
## The driver's words (LiquidSubstepDriver; plan Task 20). A buffer of the
## frame that is no state, `driver`, eight words: the twin driver's
## _asleep and _woken, held on the device as such, the fault that halts
## the substeps with the spigot's mark, and the counts of substeps run and
## skipped. They are not the state's: an upload sets the first four (the
## verdict and the wake as the caller gives them, a fresh twin's by
## default, the fault cleared) and leaves the counters, which count since
## setup; download_state does not hand them out, and the parity harness
## reads them through read_verdict, substeps_run and substeps_skipped.
##
## run_stage(name) runs one stage, submitted and waited for, for the
## parity harness alone (tests/integration/liquids): the names of the
## plan's SUBSTEP_STAGES, the driver's three (the spigot's stage, the
## turn, the opening check) and two parts of the cell lists the harness
## tells apart, liq_cell_scatter and liq_cell_sort. A stage run alone
## never sleeps (its block's skip_enabled is 0): the harness judges a
## stage on the state it uploaded; a fault the device holds halts it all
## the same, as it halts every stage. run_jacobi(iterations), for
## the harness too, runs the pressure solve at a count of sweeps of the
## caller's, as the twin's LiqJacobi.run(s, iterations) takes its own.
## run_substeps(first, count) is the twin's (LiquidTwinSolver.
## run_substeps; design 6.4, exact P5; plan Task 20). It records the
## call's opening check and then, for each of the `count` substeps, the
## dispatches of a substep (LiquidDispatchPlan.substep_rows: the spigot's
## stage when the spigot is on, stages 1 to 15, the turn), and submits
## them once: one submit a call, whatever the count, and no wait. The
## twin decides at each substep whether it is skipped; here the call is
## recorded before any substep runs, so the rule is read in two places,
## which LiquidSubstepDriver's header sets out: on the device every stage
## of a substep returns at once when the driver's words say the substep
## is slept through, and the turn counts it as skipped, so the rest of a
## call is skipped as the twin skips it; and on the CPU a call is not
## dispatched at all when the solver is known to be asleep, not woken and
## the spigot off. What the CPU knows of the verdict it has from the last
## time it read the driver's words (read_verdict; the boundary's readback
## will feed it, plan Task 21); a call it recorded leaves the verdict
## unknown, and the next call is recorded again, the device deciding.
## The words therefore equal the twin's for any call pattern, one call of
## twelve, six of two or twelve of one, whether or not the verdict is
## read between them. skip_enabled is the twin's test switch of that
## name. substeps_run and substeps_skipped read the device's two
## counters (and wait for it), the second adding the substeps of the
## calls the CPU did not dispatch; nothing on the per-frame path reads
## the device. dispatches_recorded counts the dispatches recorded since
## setup, on the CPU: what a call costs the device in dispatches, and the
## proof that a call the CPU skipped cost none.
##
## The live count (LiquidSubstepDriver's header; the review of Task 18's
## M2). The particle dispatches cover the slots the CPU counts. The
## spigot appends on the device, and the CPU follows it by the twin's own
## law, so its count is the device's after every call with no readback.
## A call whose spawns would pass the capacity is refused before
## anything is recorded, with an error, and runs nothing (the twin's
## buffer grows without bound; what a full pool does is the boundary's
## ruling, plan Task 21). And should the device ever hold more particles
## than a call's dispatches cover, no stage of that call runs: the
## opening check sets a fault that every stage reads first, and the next
## read of the driver's words reports it as an error, takes the device's
## count and clears it. The same read reports the two faults of the
## spigot: a spawn its stage refused because the dispatches did not cover
## it, and a substep that ran with the device's spigot on and no spigot
## stage among its dispatches (ruling R112: the solver's copy of the
## spigot's `on` was off), each made a fault by that substep's turn.
##
## The wait for the device is the frame's (LiquidGpuFrame's gate): its
## three doors, a write, a read and a dispatch recorded, each take the
## wait first when a submit is out, and this class has no other way to
## the device (plan Task 20, the review of Task 18's M9, closed by the
## cut: no method here holds a device to call).
##
## set_obstacles uploads the mask when it differs from the one the device
## holds and wakes the solver then (design 6.4, 6.8: the twin's rule; the
## same mask again writes nothing and wakes nothing). The solver keeps a
## copy of the mask it uploaded, so the comparison reads nothing back.
## apply, readback, readbacks_run and layer_bytes are not built: with a
## device each is the base class's error, never a silent default.
##
## cleanup frees the frame: the stages' uniform sets, pipelines and
## shaders, every buffer and the device; a solver deleted without it
## drops its frame, which frees them too.

## The twin's test switch of P5 (LiquidTwinSolver.skip_enabled): false runs
## every substep whatever the verdict, so that a test can compare the
## states with and without the skip.
var skip_enabled := true

## The device and what lies on it; this class reaches the device through
## its doors alone.
var _frame := LiquidGpuFrame.new()
## The dispatches of one substep (LiquidDispatchPlan.substep_rows), with
## the spigot off and with it on, and of a call's opening check.
var _substep_rows: Array[Array] = []
var _substep_rows_on: Array[Array] = []
var _open_rows: Array[Array] = []
## The CPU's side of the substep driver: the live count, the spigot's
## three words, the wake and the verdict as last read.
var _drv := LiquidSubstepDriver.new()
## The obstacle mask the device holds, as last uploaded.
var _mask := PackedInt32Array()
## The tick index the last load set (the apply will set it, plan Task 21):
## the spigot's spread draws are keyed by it (design 6.7; ruling R30), so
## the save carries it.
var _tick := 0
## The fault LiquidStateRange found in the state last uploaded, "" when it
## is in range: while there is one no stage runs.
var _range_fault := ""


func setup(width: int, height: int, props: CellProps, run_seed: int) -> void:
	## The frame of a width by height grid with props' substance table and
	## the run seed (LiquidGpuFrame.setup: the shape, the list and the
	## constants, then the device and, when there is one, every buffer at
	## zero and the stages compiled), then the state a twin holds after
	## its setup uploaded (the substance table,
	## LiquidState.set_substance_table, the construction the twin shares,
	## no particle, no obstacle, the spigot off; the driver awake and not
	## woken, as a fresh twin's). A buffer or a stage that cannot be made
	## is the frame's error and leaves the solver unavailable. A second
	## setup starts over.
	cleanup()
	_tick = 0
	_range_fault = ""
	_drv = LiquidSubstepDriver.new()
	_mask = PackedInt32Array()
	_mask.resize(width * height)
	_substep_rows = LiquidDispatchPlan.substep_rows(false)
	_substep_rows_on = LiquidDispatchPlan.substep_rows(true)
	_open_rows = LiquidDispatchPlan.dispatches_of(LiquidDispatchPlan.OPEN)
	_frame.setup(width, height, props.size(), run_seed)
	if not _frame.available():
		return
	var fresh := LiquidState.new(width, height, props.size())
	fresh.set_substance_table(props)
	upload_state(fresh)


func available() -> bool:
	## Whether setup made a device; false before setup, without a GPU and
	## after cleanup.
	return _frame.available()


func push_constants() -> PackedByteArray:
	## A copy of the push constant block (LiquidGpuFrame.push_words as
	## bytes), empty before setup.
	return _frame.push_constants()


func upload_refusal(s: LiquidState) -> String:
	## "" when upload_state can take s, else why not (the frame's
	## question, LiquidGpuFrame.upload_refusal: no state, another shape,
	## more particles than the capacity, an array of another size than its
	## buffer, a scalar that fits no signed word or is missing). A
	## question about the shape: it needs no device.
	return _frame.upload_refusal(s)


func upload_state(s: LiquidState, asleep: bool = false, woken: bool = false) -> void:
	## Writes s to the buffers (LiquidGpuFrame.write_state): every array of
	## the list from its first word (the particle buffer and
	## cell_particles as far as the state fills them; what lies beyond is
	## not state) and the scalars buffer.
	## A state upload_refusal names a fault in is not taken: the fault is
	## an error and nothing is written. A state that is taken is asked for
	## the range of the words a stage indexes by (LiquidStateRange.fault),
	## and the answer is kept: such a state goes up and comes back like any
	## other, and no stage runs on it (range_fault). The driver's verdict
	## and wake are not words of the state, so the upload sets them as the
	## caller says the twin's driver has them: `asleep` its _asleep and
	## `woken` its _woken, by default a fresh twin's, awake and not woken,
	## which is also what a load leaves (a loaded solver runs its next
	## substep, P5). A fault the device held is cleared, the counters
	## stay, and the solver's copies of the live count, the spigot's words
	## and the obstacle mask become the state's.
	if not _frame.available():
		return
	var refusal := _frame.upload_refusal(s)
	if refusal != "":
		push_error("LiquidGpuSolver.upload_state: " + refusal)
		return
	_range_fault = LiquidStateRange.fault(s)
	_frame.write_state(s)
	_drv.take_state(s, asleep, woken)
	_frame.write(LiquidGpuFrame.DRIVER, _drv.upload_words())
	_mask = s.obstacle.duplicate()


func download_state() -> LiquidState:
	## Reads the buffers into a new LiquidState of the solver's shape
	## (LiquidGpuFrame.read_state): the scalars first (live, flag, the
	## spigot sums, the spigot's fields, on as a bool, and the lists'
	## length), then every array of the list, the particle buffer's live *
	## PARTICLE_WORDS words, cell_particles' listed words and every other
	## array whole. null without a device; null with an error when the
	## scalars read back name more particles than the buffers hold or when
	## the device fails a read: a state is whole or it is not handed out.
	## The driver's words are read with it (_sync), so a fault the device
	## holds is reported here too, and the solver's copies of the live
	## count and the spigot's words become the device's.
	if not _frame.available():
		return null
	if _sync().is_empty():
		return null
	var s := _frame.read_state()
	if s == null:
		return null
	_take_scalars(LiquidGpuFrame.scalar_words(s))
	return s


func set_obstacles(mask: PackedInt32Array) -> void:
	## Uploads the obstacle mask, 1 per wall cell (design 6.8), into the
	## obstacle buffer and wakes the solver, when any cell differs from the
	## mask the device holds (design 6.4; the twin's set_obstacles: a
	## changed mask wakes, the same mask again wakes nothing, and here
	## writes nothing). The comparison is with the solver's own copy of
	## the mask it last uploaded: nothing is read back. A mask that is not
	## cell_count long is an error and nothing is written.
	if not _frame.available():
		return
	if mask.size() != _frame.grid_cells():
		push_error("LiquidGpuSolver.set_obstacles: the mask holds %d cells, the grid %d" % [mask.size(), _frame.grid_cells()])
		return
	if mask == _mask:
		return
	_frame.write(LiquidGpuFrame.OBSTACLE, mask)
	_mask = mask.duplicate()
	_wake()


func state_hash() -> int:
	## The fold of P7 over the state read back, by the twin's own code; 0
	## without a device or when the state cannot be read back.
	var s := download_state()
	if s == null:
		return 0
	return _twin_over(s).state_hash()


func save() -> Dictionary:
	## The save of P6 over the state read back, by the twin's own code,
	## with this solver's tick; empty without a device or when the state
	## cannot be read back.
	var s := download_state()
	if s == null:
		return {}
	var data := _twin_over(s).save()
	data["tick"] = _tick
	return data


func load(data: Dictionary) -> void:
	## Restores a save (P6): the twin's load over the state read back (its
	## asserts on the save's shape included), the result uploaded, and the
	## tick taken. A save that holds more particles than the capacity, or
	## a word a stage indexes by out of its range (LiquidStateRange: a save
	## is restored to be run), is an error and changes nothing. A no-op
	## without a device or when the state cannot be read back.
	var s := download_state()
	if s == null:
		return
	_twin_over(s).load(data)
	var refusal := upload_refusal(s)
	if refusal == "":
		refusal = LiquidStateRange.fault(s)
	if refusal != "":
		push_error("LiquidGpuSolver.load: " + refusal)
		return
	upload_state(s)
	var tick: int = data["tick"]
	_tick = tick


func live_count() -> int:
	## The live count as the solver holds it: the state's at an upload or a
	## download, moved on through every call recorded since by the
	## spigot's law (LiquidSubstepDriver), with no readback; 0 without a
	## device.
	return _drv.live


func range_fault() -> String:
	## The fault LiquidStateRange found in the state last uploaded, "" when
	## its words are in range (and before any upload, and without a
	## device): while it is not "", run_substeps, run_stage and run_jacobi
	## refuse.
	return _range_fault


func apply(edits: LiquidEdits, spawns: Array[Dictionary], spigot: Dictionary, tick_index: int) -> void:
	## Not built (plan Task 21): the base's error with a device, a no-op
	## without one.
	if _frame.available():
		super.apply(edits, spawns, spigot, tick_index)


func run_substeps(first: int, count: int) -> void:
	## Runs the substeps first to first + count - 1 of the current tick,
	## or skips them, as the twin does (the header's paragraph). Nothing is
	## dispatched when the solver is known to be asleep, not woken and the
	## spigot off: the substeps are counted as skipped. Else the call's
	## opening check and the dispatches of every substep are recorded in
	## order and submitted once, with no wait (the frame's gate takes it
	## when the device is next needed), and the device skips what the twin
	## skips.
	## A negative index or count, an index past a signed word (the
	## spigot's draws are keyed by it, as one word) and a call whose
	## spawns would pass the particle capacity are errors and run nothing;
	## a count of 0 runs nothing. A no-op without a device.
	if not _frame.available():
		return
	if first < 0 or count < 0:
		push_error("LiquidGpuSolver.run_substeps: a negative index or count (%d, %d)" % [first, count])
		return
	if _refuses_stages("run_substeps"):
		return
	if count == 0:
		return
	if first + count - 1 > LiquidMath.I32_MAX:
		push_error("LiquidGpuSolver.run_substeps: the substeps %d to %d pass a signed word" % [first, first + count - 1])
		return
	if _drv.skips_call(skip_enabled):
		_drv.skip_call(count)
		return
	var lives := _drv.lives_of_call(count)
	if lives[count - 1] > _frame.particle_slots():
		push_error("LiquidGpuSolver.run_substeps: the spigot would append %d particles in the substeps %d to %d, past the capacity of %d (%d are held); no substep is run" % [
			lives[count - 1] - _drv.live, first, first + count - 1, _frame.particle_slots(), _drv.live])
		return
	var opening := _blocks_of(skip_enabled, _drv.live, first)
	for row in _open_rows:
		_frame.record(row, opening, _drv.live)
	var rows := _substep_rows_on if _drv.spigot_on else _substep_rows
	for k in range(count):
		var blocks := _blocks_of(skip_enabled, lives[k], first + k)
		for row in rows:
			_frame.record(row, blocks, lives[k])
	_drv.call_recorded(count)
	_frame.submit()


func run_stage(stage_name: String, substep: int = 0) -> void:
	## Runs one stage (LiquidDispatchPlan.dispatches_of), its dispatches
	## recorded in order, submitted and waited for: the parity harness's
	## step, a stage of the twin against a stage here on the same state.
	## The stage runs whatever verdict and wake the driver's words hold
	## (its block's skip_enabled is 0); a fault the device holds still
	## halts it, as it halts every stage (idle), until a read reports and
	## clears it. `substep` is the substep's index within the tick, which
	## the spigot's stage alone reads. The solver's own copies
	## follow what the stage does on the device: the spigot's stage moves
	## the live count and the carry on by the law, and the turn consumes
	## the wake and leaves the verdict unknown. A name that is no stage, a
	## negative index or one past a signed word, and a spawn past the
	## capacity are errors and run nothing. A no-op without a device.
	if not _frame.available():
		return
	var rows := LiquidDispatchPlan.dispatches_of(stage_name)
	if rows.is_empty():
		push_error("LiquidGpuSolver.run_stage: `%s` is no stage of the solver" % stage_name)
		return
	if substep < 0 or substep > LiquidMath.I32_MAX:
		push_error("LiquidGpuSolver.run_stage: the substep %d is negative or past a signed word" % substep)
		return
	if _refuses_stages("run_stage"):
		return
	var covered := _drv.live
	if stage_name == LiquidDispatchPlan.SPIGOT:
		covered = _drv.lives_of_call(1)[0]
		if covered > _frame.particle_slots():
			push_error("LiquidGpuSolver.run_stage: the spigot would append %d particles, past the capacity of %d (%d are held); the stage is not run" % [
				covered - _drv.live, _frame.particle_slots(), _drv.live])
			return
	var blocks := _blocks_of(false, covered, substep)
	for row in rows:
		_frame.record(row, blocks, covered)
	_frame.submit()
	_frame.settle()
	if stage_name == LiquidDispatchPlan.SPIGOT:
		_drv.spawn_recorded(1)
	elif stage_name == LiquidDispatchPlan.TURN:
		_drv.turn_recorded()


func run_jacobi(iterations: int) -> void:
	## Runs the pressure solve at `iterations` sweeps
	## (LiquidDispatchPlan.jacobi_rows), submitted and waited for: the
	## parity harness's step for a count other than JACOBI_ITERATIONS, an
	## odd one above all, as the twin's LiqJacobi.run(s, iterations) takes
	## its count. A negative count is an error and runs nothing; a count
	## of 0 runs nothing. A no-op without a device.
	if not _frame.available():
		return
	if iterations < 0:
		push_error("LiquidGpuSolver.run_jacobi: a negative count of sweeps (%d)" % iterations)
		return
	if _refuses_stages("run_jacobi"):
		return
	if iterations == 0:
		return
	var blocks := _blocks_of(false, _drv.live, 0)
	for row in LiquidDispatchPlan.jacobi_rows(iterations):
		_frame.record(row, blocks, _drv.live)
	_frame.submit()
	_frame.settle()


func _refuses_stages(method: String) -> bool:
	## Whether no stage may run: the state last uploaded has a word a stage
	## indexes by out of range (range_fault). The refusal is an error that
	## names the method and the fault.
	if _range_fault == "":
		return false
	push_error("LiquidGpuSolver.%s: the state uploaded is out of the stages' range (%s); no stage runs on it" % [method, _range_fault])
	return true


func settle() -> void:
	## Waits for the dispatches submitted and not yet waited for, if any
	## (LiquidGpuFrame.settle). The frame's gate takes the wait itself; a
	## caller needs it only to time the device. A no-op without a device.
	_frame.settle()


func readback() -> BridgeReadback:
	## Not built (plan Task 21): the base's error with a device, null
	## without one.
	if not _frame.available():
		return null
	return super.readback()


func read_verdict() -> bool:
	## Reads the driver's words from the device (it waits for what was
	## submitted) and returns the verdict, the twin's _asleep: whether the
	## last substep that ran left its flag clear. What it reads becomes
	## what the solver knows, so that the next call is not dispatched at
	## all when the solver is asleep, not woken and the spigot off. The
	## boundary's readback will read the same words (plan Task 21); until
	## then this is the parity harness's step and the caller's choice. A
	## fault the device holds is reported as an error. False without a
	## device or when the device fails the read.
	if not _frame.available():
		return false
	var words := _sync()
	return not words.is_empty() and words[LiquidSubstepDriver.D_ASLEEP] != 0


func substeps_run() -> int:
	## The substeps run since setup, the device's counter (it waits for
	## what was submitted); 0 without a device or when the device fails
	## the read. The read is of the driver's words (_sync), so it is not
	## without effect: it makes the verdict known to the solver, and a
	## fault the device holds is reported as an error, the solver takes
	## the device's live count and spigot's words for its own, and the
	## fault is cleared.
	if not _frame.available():
		return 0
	var words := _sync()
	return 0 if words.is_empty() else LiquidSubstepDriver.substeps_run(words)


func substeps_skipped() -> int:
	## The substeps skipped since setup: the device's counter of those it
	## slept through (it waits for what was submitted) and those of the
	## calls the solver did not dispatch; 0 without a device or when the
	## device fails the read. Like substeps_run it reads the driver's
	## words (_sync): the verdict becomes known, and a fault is reported,
	## mended in the solver's copies and cleared.
	if not _frame.available():
		return 0
	var words := _sync()
	return 0 if words.is_empty() else _drv.substeps_skipped(words)


func dispatches_recorded() -> int:
	## The dispatches recorded since setup, by every method that records
	## one (LiquidGpuFrame.record): 1 for a call's opening check and, for
	## each of its
	## substeps, the dispatches of LiquidDispatchPlan.substep_rows, whether
	## the device then runs the substep or sleeps through it; none for a
	## call the solver did not dispatch. Counted on the CPU: it reads
	## nothing. 0 without a device.
	return _frame.recorded()


func readbacks_run() -> int:
	## Not built (plan Task 21): the base's error with a device, 0 without
	## one.
	if not _frame.available():
		return 0
	return super.readbacks_run()


func layer_bytes() -> PackedByteArray:
	## Not built (plan Task 23): the base's error with a device, empty
	## without one.
	if not _frame.available():
		return PackedByteArray()
	return super.layer_bytes()


func cleanup() -> void:
	## Frees the frame (the stages, every buffer and the device, after the
	## wait for what was submitted); the solver is not available after it.
	## A no-op without a device.
	if not _frame.available():
		return
	_frame.cleanup()
	_drv = LiquidSubstepDriver.new()
	_range_fault = ""


func _blocks_of(may_skip: bool, covered: int, substep: int) -> Array[PackedByteArray]:
	## The push blocks of the dispatches of one substep, one per part of a
	## stage file (LiquidDispatchPlan.PARTS): the frame's block with the
	## six words a dispatch sets, the part, whether the substep may be
	## slept through, the particle slots its dispatches cover, its index
	## within the tick and the tick's two words.
	var blocks: Array[PackedByteArray] = []
	for part in range(LiquidDispatchPlan.PARTS):
		var block := _frame.push_constants()
		block.encode_s32(LiquidGpuFrame.PUSH_PART_WORD * LiquidGpuFrame.WORD_BYTES, part)
		block.encode_s32(LiquidGpuFrame.PUSH_SKIP_WORD * LiquidGpuFrame.WORD_BYTES, 1 if may_skip else 0)
		block.encode_s32(LiquidGpuFrame.PUSH_LIVE_WORD * LiquidGpuFrame.WORD_BYTES, covered)
		block.encode_s32(LiquidGpuFrame.PUSH_SUBSTEP_WORD * LiquidGpuFrame.WORD_BYTES, substep)
		block.encode_u32(LiquidGpuFrame.PUSH_TICK_LO_WORD * LiquidGpuFrame.WORD_BYTES, _tick & LiquidMath.MASK32)
		block.encode_u32(LiquidGpuFrame.PUSH_TICK_HI_WORD * LiquidGpuFrame.WORD_BYTES, (_tick >> 32) & LiquidMath.MASK32)
		blocks.append(block)
	return blocks


func _wake() -> void:
	## The twin's _woken = true, on the CPU's side and on the device's: the
	## next substep runs whatever the verdict.
	_drv.wake()
	_frame.write(LiquidGpuFrame.DRIVER, PackedInt32Array([1]), LiquidSubstepDriver.D_WOKEN)


func _sync() -> PackedInt32Array:
	## Reads the driver's words from the device and makes them what the
	## solver knows (LiquidSubstepDriver.take_words): the verdict and the
	## wake. A fault among them is an error that says what halted the
	## substeps; the solver then takes the device's live count and
	## spigot's words for its own, which is what the fault says they were
	## not, and clears the fault on the device, so that the next call
	## runs. Returns the words, empty when the device fails the read.
	var words := _frame.read(LiquidGpuFrame.DRIVER, LiquidSubstepDriver.WORDS)
	if words.size() != LiquidSubstepDriver.WORDS:
		return PackedInt32Array()
	var held := _drv.live
	var fault := _drv.take_words(words)
	if fault != "":
		var scalars := _frame.read(LiquidGpuFrame.SCALARS_BUFFER, LiquidGpuFrame.SCALAR_WORDS)
		if scalars.size() == LiquidGpuFrame.SCALAR_WORDS:
			_take_scalars(scalars)
		push_error("LiquidGpuSolver: the substeps were halted: %s (the solver counted %d particles, the device holds %d); no stage ran from the fault on" % [
			fault, held, _drv.live])
		_frame.write(LiquidGpuFrame.DRIVER, PackedInt32Array([0, 0]), LiquidSubstepDriver.D_FAULT)
	return words


func _take_scalars(scalars: PackedInt32Array) -> void:
	## Makes the live count and the spigot's on, rate and carry among the
	## words of the scalars' buffer (LiquidGpuFrame.scalar_words' layout)
	## the solver's own.
	var keys := LiquidGpuFrame.SPIGOT_KEYS
	var spigot_at := LiquidGpuFrame.SCALARS.size()
	_drv.take_scalars(scalars[LiquidGpuFrame.SCALARS.find("live")], scalars[spigot_at + keys.find(LiquidGpuFrame.SPIGOT_ON)] != 0,
		scalars[spigot_at + keys.find("rate_q")], scalars[spigot_at + keys.find("carry")])


func _twin_over(s: LiquidState) -> LiquidTwinSolver:
	## A twin solver over the state s, for the hash, the save and the load
	## the reference defines (exact S6).
	var twin := LiquidTwinSolver.new()
	twin.state = s
	return twin
