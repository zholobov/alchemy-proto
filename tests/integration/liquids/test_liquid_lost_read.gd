class_name TestLiquidLostRead
extends RefCounted
## Integration test, windowed (liquids design 2026-11-02, sections 3, 6.4
## and 7.2; rulings R124, R127, R131 and R140 of the plan's ledger; the
## safety item's part 2): a read of the device that failed is found by
## its seal, taken for nothing and written back from never, and the
## solver is lost. The failed read is put at each read the GPU solver
## makes without stalling the device, by the frame's seam for a test
## (LiquidGpuFrame._spared, _failing and _stale: the reads to come that
## pass, then those handed on as a device that failed its wait hands
## them, every byte 0, and as one that did not run them does, under the
## word of an earlier read): what a stalled device really hands is the
## stall probe's record (tests/perf/liquids/device_stall/stall_probe.gd;
## REPORT.md beside it), which this test's seam repeats. Every expected
## value is the twin's, an integer, or a line of text compared by
## equality or by its fixed parts. Fourteen clauses:
##  1. The readback's read (readback_read; zeros and the word of the
##     build before). The golden scene's solver before the boundary of its
##     tick 5 (LiquidTestHelpers.golden_setup: the spigot on, the tick's
##     sums standing), the device stood where that twin stands; the
##     readback's eight dispatches go out and its one read fails. The
##     readback is null; one error line names the method,
##     the buffer and the two words; the solver is lost by that text
##     (lost, unusable); nothing is held. The device's state is the twin's
##     after its own readback, word for word: the build ran and cleared
##     the sums it copied, and nothing was written back. And the readback
##     the build packed is still in its buffer: the word the device holds
##     in the header is the word the frame still awaits; read again behind
##     the solver, the frame believes it by that word and awaits none
##     after, and it unpacks to the twin's readback (what a retry would
##     read; none is built).
##  2. A lost solver refuses (refuses_all, behind clause 1): apply,
##     run_substeps, readback, run_stage, run_jacobi, run_boundary_stage,
##     live_count, set_obstacles, read_verdict, substeps_run and
##     substeps_skipped each record nothing, read nothing, return the
##     neutral value and log one error that names the method and the
##     loss, the first time; asked again, each logs nothing. The tick the
##     apply was handed is not taken, and the mask handed, which differs
##     from the device's, is not written: the device's state is still the
##     twin's. And a read that fails while the solver is lost (the hash's)
##     leaves the first loss's text.
##  3. An upload ends the loss (behind clause 2): the device is stood
##     where a twin stands again, lost() is "", and a tick's twelve
##     substeps and its readback are the twin's, the state after them too.
##     Lost a second time, a method that refused before says so again,
##     once.
##  4. The read of the driver's words before an apply (sync_read): an
##     apply that hands nothing made on both, after which the solver does
##     not know the verdict (a merge or a split may have woken the
##     device), then an apply with an energy edit, a spawn request and a
##     spigot event that is on, its read failed. Nothing is applied: no
##     dispatch recorded, no word of the event written, the tick not
##     taken; the state is the twin's after its one apply.
##  5. The three reads that take the driver's words, and the one that
##     only hands them out (words_reads): read_verdict, substeps_run,
##     substeps_skipped and driver_words, each on a pool stood anew, its
##     read failed: false, 0, 0 and no word, and the solver lost in that
##     method. Before read_verdict's the pool is brought to rest on an
##     apply and read, so that the solver holds a readback and knows the
##     rest: at the loss it holds neither.
##  6. The read of the scalars behind a fault (fault_read): the solver's
##     count set to 1 over a pool of three, a call of one substep, which
##     its opening check halts; then the driver's words read, that read
##     good and the read of the scalars behind it failed, in each of the
##     three ways the words are read: by read_verdict, by a readback
##     (whose buffer's own read is good: no readback is handed out) and
##     before an apply (nothing is applied). Two lines each: the failed
##     read's, and the fault's with the count its opening check covered
##     and no device's count ("the device's count was not read"). The
##     fault is not cleared on the device, by the read that failed or by
##     a download made while the solver is lost (its word still reads
##     FAULT_LIVE), the solver's count is still 1 and the state is as it
##     went up (but for the merge's scratch behind the readback's build).
##     And the check the fault's line names (checks_by_read): an apply
##     made and the words read clean, then the count set to 1 and an
##     opening check run alone: the line names that check, at 1, not the
##     apply's before the read; then the count set to 2 and an apply: the
##     line names the apply's check, at 2, not the check the read before
##     reported and cleared.
##  7. live_count's read (live_read): an apply with a spawn request on
##     both, after which the solver holds a cover, 3 + 1 + 3 * 16 = 52,
##     and the device 4. With the read failed live_count is 0, not the
##     cover; on a solver stood the same way with no failure it is the
##     twin's 4.
##  8. Every read of a download (download_reads): the pool downloaded
##     once with no failure (the state is the twin's; its reads are
##     counted and each one's buffer named: the driver's words, the
##     scalars, then every array of the state that holds a word), then
##     once for each of them with that read failed and every read behind
##     it good again: no state is handed out, and the loss names that
##     read's buffer. A device that is back for the next read does not
##     make a failed read believed: every read is checked by itself. Then
##     the same with every read from the third on failed, and with the
##     second and the fourth handed on under the word of an earlier read.
##     After each the device holds the twin's state.
##  9. Every read of the slow road (slow_road_reads): the 2x2 state whose
##     lists pass their room (LiquidReadbackStates.escaped_past_the_room),
##     whose readback is not whole, so that the solver reads the state
##     back to run the twin's merge on it and write it back. With no
##     failure the readback is the twin's and the reads are counted; then
##     once for each read behind the buffer's own, that read failed: the
##     readback is null, the solver lost, no merge is run on a state that
##     was not handed out and nothing is written back: the device's state
##     differs from the one before the call in the merge's scratch alone,
##     which the build's own stages wrote (until ruling R140 a state read
##     as zeros went back up here, and the liquid was gone).
## 10. The save's read of the header and the hash's download
##     (save_and_hash): a save whose last read, of the readback buffer's
##     header, fails is empty, and a hash whose first read fails is 0,
##     each with the solver lost in that method; with no failure the save
##     holds the twin's particles and the hash is the twin's.
## 11. What the bridge hands again behind an apply a fault halted
##     (halted_apply; rulings R127 and R140). The pool tick of the unit
##     suite (TestLiquidLost: 256 slots, 254 in use, ten spawn requests,
##     two sure of a slot and eight waiting) on the device, the count of an
##     apply before laid in the device's word, 9; the solver's count set
##     to 1, so that the apply's opening check halts it. The next
##     boundary: the fault's line names the apply and the count its check
##     covered, 1, beside the device's 254; the readback reports no entry
##     taken, not the 9 of another list, by which the build would have
##     handed the last row alone again; the build hands the eight waiting
##     rows again and says that two are lost; and the device's state, the
##     world's hash and the build's messages are those of the twin whose
##     apply was told not to run (HaltingTwinSolver); a save made then
##     holds a count of 0 too. And the word a build stamps in the
##     buffer's header, read from the device itself behind two builds:
##     neither is 0 and the two differ.
## 12. A buffer the build did not reach (unreached_build), with no seam:
##     a readback built and read as it is; then the frame is asked for
##     the blocks of a build (LiquidGpuFrame.readback_blocks) and none is
##     recorded: the buffer still holds the build before. A read of it is
##     not believed, twice: the word of an earlier build is not the word
##     chosen for this one, and the word stays awaited. A state uploaded
##     ends the wait: the save's read of the header is believed again and
##     the save is whole.
## 13. The word of a plain read (plain_words), with no seam: two solvers
##     stood over the pool, and four reads through their frames with no
##     build awaited: the scalars of the first twice, the driver's words of
##     the second, then a word of the first's readback buffer. Behind each
##     the word the device itself holds at the buffer's seal: the first is
##     not 0 and each of the others is the word after the one before it
##     (LiquidGpuFrame.nonce_after), whichever buffer and whichever frame
##     the read before was of. So the words of a read made before, of the
##     same buffer or by another frame of the process, are never the answer
##     to a read: its word is no other read's.
## 14. A read the device answered is no loss, whatever it holds
##     (answered_out_of_range), with no seam: the live word of the device's
##     scalars is laid at the pool's capacity and one, 257. A download
##     hands out no state, with the frame's one line that names the 257
##     particles, in two reads (the driver's words, the scalars), and the
##     solver is not lost: the scalars' read brought its word, and what it
##     holds is the device's own. The word laid back at 3, the state is
##     the twin's again.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const U := preload("res://tests/unit/test_liquid_lost.gd")
const B := preload("res://src/liquids/liquid_readback_layout.gd")
const TEST_NAME := "liquid_lost_read"

const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const LIQUID := LiquidConstants.KIND_LIQUID
## The seed of the states laid by hand; the golden scene's solver is set
## up at its tick's own, 42.
const SEED := 1811
## The solver's members a clause reaches behind it: the frame (its seam
## and its read), the driver's CPU side, the readback's hold and the tick.
const FRAME_MEMBER := "_frame"
const DRIVER_MEMBER := "_drv"
const HOLD_MEMBER := "_hold"
const TICK_MEMBER := "_tick"
const APPLY_MEMBER := "_apply"
## The frame's seam for a test, and its device, its buffers and the place
## of each buffer's seal (clauses 1, 11 and 13 read a seal's word from the
## device itself).
const SPARED := "_spared"
const FAILING := "_failing"
const STALE := "_stale"
const DEVICE_MEMBER := "_rd"
const BUFFERS_MEMBER := "_buf"
const SEALS_MEMBER := "_seal_at"
## The frame's word for the build whose read it still awaits (clause 1).
const AWAITED := "_awaited"
## How a failed read's text ends, by what the read brought.
const ZEROS := " was chosen for this read (zeros: the device did not complete the read)"
const EARLIER := " was chosen for this read (the word of an earlier read or build: the device did not do this one)"
## The methods a lost solver refuses, in the order refuses_all calls them.
const REFUSING: PackedStringArray = ["apply", "run_substeps", "readback", "run_stage", "run_jacobi", "run_boundary_stage", "live_count",
	"set_obstacles", "read_verdict", "substeps_run", "substeps_skipped"]
## The merge's scratch among the state's arrays, which a readback's own
## stages write.
const SCRATCH_OF_THE_MERGE: PackedStringArray = ["merge_amount", "merge_energy_lo", "merge_energy_hi", "merge_count", "merge_solute_a",
	"merge_solute_amt_a", "merge_solute_b", "merge_solute_amt_b"]
## The count of an apply before, laid in the device's word (clause 11).
const BEFORE_COUNT := 9


static func run_test(_tree: SceneTree) -> Dictionary:
	var skip := LiquidParity.device_or_skip()
	if not skip.is_empty():
		skip["name"] = TEST_NAME
		return skip
	return check()


static func pool() -> LiquidState:
	## A 4x4 grid with three water particles of 1000 in cell 5: a pool
	## with nothing to merge or split.
	var s := LiquidApplyStates.blank(4, 4)
	for _n in range(3):
		LiquidApplyStates.put(s, 5, H.WATER, LIQUID, 1000, 10)
	return s


static func stood(s: LiquidState) -> Array:
	## [a solver set up for the state's grid and stood where a fresh twin
	## over a copy of the state stands, that twin]; [null, null] when the
	## solver has no device.
	var gpu := LiquidGpuSolver.new()
	gpu.setup(s.width, s.height, L.props(), SEED)
	if not gpu.available():
		return [null, null]
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), SEED, 0)
	LiquidParity.stand_at(gpu, twin)
	return [gpu, twin]


static func seam(gpu: LiquidGpuSolver, spared: int, failing: int, stale: int = 0) -> void:
	## Sets the frame's seam: `spared` reads pass, then `failing` come back
	## as zeros, then `stale` under the word of an earlier read; (0, 0)
	## clears it.
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	frame.set(SPARED, spared)
	frame.set(FAILING, failing)
	frame.set(STALE, stale)


static func lost_in(gpu: LiquidGpuSolver, method: String, buffer_name: String, ending: String, label: String, failures: PackedStringArray) -> void:
	## Holds the solver lost by a read of the buffer made in the method:
	## lost() begins "in <method>, the read of ", names the buffer and
	## ends as the failed read's kind does, and unusable() is "the solver
	## is lost: " and that text.
	var loss := gpu.lost()
	if not loss.begins_with("in %s, the read of " % method) or not loss.contains(" words of `%s` brought " % buffer_name) or not loss.ends_with(ending):
		failures.append("%s: lost() is `%s`, not a read of `%s` in %s that ends `%s`" % [label, loss, buffer_name, method, ending])
	if gpu.unusable() != "the solver is lost: " + loss:
		failures.append("%s: unusable() is `%s`, not the loss's words" % [label, gpu.unusable()])


static func same_state(expected: LiquidState, gpu: LiquidGpuSolver, label: String, failures: PackedStringArray) -> void:
	## Holds the device's state, read with the seam cleared, to the
	## expected one, word for word.
	seam(gpu, 0, 0)
	var difference := LiquidParity.compare(expected, gpu.download_state())
	if difference != "equal":
		failures.append("%s, the device's state: %s" % [label, difference])


static func golden() -> LiquidTwinSolver:
	## The golden scene's twin before the boundary of its tick 5: the
	## scene run to the hash point of tick 4 and that tick's substeps run,
	## the spigot on and its sums standing (the stall probe's scene).
	var t := L.golden_setup()
	L.run_to_hash_point(t, 5)
	t.run_substeps()
	return t.solver as LiquidTwinSolver


static func stood_at(start: LiquidTwinSolver) -> Array:
	## [a solver set up for the twin's grid at the golden scene's seed and
	## stood where a copy of the twin stands, that copy]; [null, null]
	## when the solver has no device.
	var gpu := LiquidGpuSolver.new()
	gpu.setup(start.state.width, start.state.height, L.props(), 42)
	if not gpu.available():
		return [null, null]
	var twin := LiquidParity.twin_copy(start)
	LiquidParity.stand_at(gpu, twin)
	return [gpu, twin]


static func readback_read(stale: bool, start: LiquidTwinSolver, counter: ErrorCounter, failures: PackedStringArray) -> Array:
	## Clause 1, with the read handed on as zeros or, with `stale`, under
	## the word of the build before. Returns [the solver, left lost for
	## clause 2, the twin after its readback, [the reads and the dispatches
	## of the call, the lines it logged, 1 when the word the device holds
	## in the buffer's header is the word the frame still awaits and the
	## frame awaits none behind the read that brought it, 1 when the buffer
	## read again unpacked to the twin's readback]].
	var label := "the readback's read, %s" % ("the word of the build before" if stale else "zeros")
	var made := stood_at(start)
	var gpu: LiquidGpuSolver = made[0]
	var twin: LiquidTwinSolver = made[1]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return [null, null, []]
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	var words := B.read_words(frame.grid_cells())
	var reads := gpu.device_reads()
	var recorded := gpu.dispatches_recorded()
	var lines := counter.count()
	seam(gpu, 0, 0 if stale else 1, 1 if stale else 0)
	var got := gpu.readback()
	var said := counter.logged(lines)
	var figures: Array[int] = [gpu.device_reads() - reads, gpu.dispatches_recorded() - recorded, said.size()]
	if got != null:
		failures.append("%s: a readback was handed out" % label)
	if said.size() != 1 or not said[0].begins_with("LiquidGpuSolver.readback: the read of %d words of `readback` brought " % words) or not said[0].contains("; nothing of it is believed"):
		failures.append("%s: the call logged %s, not the one line of the failed read" % [label, str(said)])
	lost_in(gpu, "readback", "readback", EARLIER if stale else ZEROS, label, failures)
	var hold: LiquidReadbackHold = gpu.get(HOLD_MEMBER)
	if hold.held != null or gpu.readbacks_run() != 0:
		failures.append("%s: a readback is held, or one was counted (%d)" % [label, gpu.readbacks_run()])
	var wanted := twin.readback()
	same_state(twin.state, gpu, label, failures)
	var awaited: int = frame.get(AWAITED)
	var stamped := stamp(gpu)
	var bytes := frame.read_bytes(LiquidGpuFrame.READBACK, words)
	var behind: int = frame.get(AWAITED)
	if awaited == 0 or stamped != awaited or behind != 0:
		failures.append("%s: the frame awaits the word %d, the device's header holds %d, and behind the read that brought it the frame awaits %d (a word that is not 0, the same, and 0)" % [
			label, awaited, stamped, behind])
	figures.append(1 if awaited != 0 and stamped == awaited and behind == 0 else 0)
	var late := "not read"
	if bytes.size() == words * 4 and B.is_whole(bytes):
		late = LiquidParity.compare_readbacks(wanted, B.unpack(bytes, frame.grid_width(), frame.grid_height(), frame.particle_slots()))
	if late != "equal":
		failures.append("%s, the buffer read again behind the solver: %s" % [label, late])
	figures.append(1 if late == "equal" else 0)
	return [gpu, twin, figures]


static func refuses_all(gpu: LiquidGpuSolver, twin: LiquidTwinSolver, counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 2, on the solver clause 1 left lost. Returns [the lines of
	## the first round, of the second, the dispatches and the reads of
	## both, 1 when every value returned was the neutral one]; a hash
	## whose read fails is asked for behind them.
	var label := "a lost solver"
	var none: Array[Dictionary] = []
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	var mask := PackedInt32Array()
	mask.resize(frame.grid_cells())
	mask[0] = 1
	var tick_before: int = gpu.get(TICK_MEMBER)
	var recorded := gpu.dispatches_recorded()
	var reads := gpu.device_reads()
	var lines: Array[int] = []
	var neutral := true
	for _round in range(2):
		var from := counter.count()
		gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), 9)
		gpu.run_substeps(0, 2)
		var handed := gpu.readback()
		gpu.run_stage("liq_clear")
		gpu.run_jacobi(2)
		gpu.run_boundary_stage(LiquidDispatchPlan.COMPACT, LiquidEdits.new(), none)
		var live := gpu.live_count()
		gpu.set_obstacles(mask)
		var verdict := gpu.read_verdict()
		var run := gpu.substeps_run()
		var skipped := gpu.substeps_skipped()
		neutral = neutral and handed == null and live == 0 and not verdict and run == 0 and skipped == 0
		var said := counter.logged(from)
		lines.append(said.size())
		if _round == 0:
			for k in range(REFUSING.size()):
				if k >= said.size() or not said[k].begins_with("LiquidGpuSolver.%s: the solver is lost: in readback, the read of " % REFUSING[k]) or not said[k].contains("; nothing is run until a state is uploaded or loaded"):
					failures.append("%s: the refusal %d is `%s`, not %s's with the loss" % [label, k, said[k] if k < said.size() else "", REFUSING[k]])
	var cost: Array[int] = [gpu.dispatches_recorded() - recorded, gpu.device_reads() - reads]
	var tick_after: int = gpu.get(TICK_MEMBER)
	if tick_after != tick_before:
		failures.append("%s: the tick moved from %d to %d" % [label, tick_before, tick_after])
	var first_loss := gpu.lost()
	seam(gpu, 0, 1)
	var hashed := gpu.state_hash()
	if hashed != 0 or gpu.lost() != first_loss:
		failures.append("%s, a hash whose read failed: the hash is %d and lost() `%s`, not 0 and the first loss's `%s`" % [label, hashed, gpu.lost(), first_loss])
	same_state(twin.state, gpu, label, failures)
	return [lines[0], lines[1], cost[0], cost[1], 1 if neutral else 0]


static func upload_ends_it(gpu: LiquidGpuSolver, start: LiquidTwinSolver, counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 3, on the solver clauses 1 and 2 left lost. Returns [1 when
	## lost() is "" behind the upload, the lines logged, 1 when the tick's
	## readback and the state after it were the twin's, the lines two
	## applies logged once the solver was lost again].
	var label := "an upload behind the loss"
	var lines := counter.count()
	var twin := LiquidParity.twin_copy(start)
	LiquidParity.stand_at(gpu, twin)
	var found := 1 if gpu.lost() == "" and gpu.unusable() == "" else 0
	twin.run_substeps(0, SUBSTEPS)
	gpu.run_substeps(0, SUBSTEPS)
	var readbacks := LiquidParity.compare_readbacks(twin.readback(), gpu.readback())
	var state := LiquidParity.compare(twin.state, gpu.download_state())
	if readbacks != "equal" or state != "equal":
		failures.append("%s: the tick's readback: %s; the state after it: %s" % [label, readbacks, state])
	var quiet := counter.count() - lines
	var none: Array[Dictionary] = []
	seam(gpu, 0, 1)
	gpu.read_verdict()
	lines = counter.count()
	gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), 9)
	gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), 9)
	var again := counter.logged(lines)
	if again.size() != 1 or not again[0].begins_with("LiquidGpuSolver.apply: the solver is lost: in read_verdict, the read of "):
		failures.append("%s, lost a second time: two applies logged %s, not the one refusal with the second loss" % [label, str(again)])
	return [found, quiet, 1 if readbacks == "equal" and state == "equal" else 0, again.size()]


static func sync_read(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 4. Returns [the dispatches and the reads of the apply, the
	## lines it logged, 1 when the tick stayed].
	var label := "the driver's words read before an apply"
	var made := stood(pool())
	var gpu: LiquidGpuSolver = made[0]
	var twin: LiquidTwinSolver = made[1]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var nothing: Array[Dictionary] = []
	twin.apply(LiquidEdits.new(), nothing, CellTick.spigot_off(), 1)
	gpu.apply(LiquidEdits.new(), nothing, CellTick.spigot_off(), 1)
	var edits := LiquidEdits.new()
	edits.add_set_energy(5, 9999)
	var spawns: Array[Dictionary] = [{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": 500, "energy": 5}]
	var on := {"on": true, "x_q": 100_000, "y_q": 100_000, "vel_x_q": 0, "vel_y_q": 1000, "substance": H.WATER, "rate_q": 4096}
	var tick_before: int = gpu.get(TICK_MEMBER)
	var recorded := gpu.dispatches_recorded()
	var reads := gpu.device_reads()
	var lines := counter.count()
	seam(gpu, 0, 1)
	gpu.apply(edits, spawns, on, 7)
	var said := counter.logged(lines)
	var figures: Array[int] = [gpu.dispatches_recorded() - recorded, gpu.device_reads() - reads, said.size()]
	if said.size() != 1 or not said[0].begins_with("LiquidGpuSolver.apply: the read of %d words of `driver` brought 0 in its word %d where " % [
			LiquidSubstepDriver.WORDS, LiquidSubstepDriver.WORDS]):
		failures.append("%s: the apply logged %s, not the one line of the failed read" % [label, str(said)])
	lost_in(gpu, "apply", LiquidGpuFrame.DRIVER, ZEROS, label, failures)
	var tick_after: int = gpu.get(TICK_MEMBER)
	figures.append(1 if tick_after == tick_before else 0)
	same_state(twin.state, gpu, label, failures)
	gpu.cleanup()
	return figures


static func words_reads(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 5. Returns, for each of the four methods, [1 when it returned
	## the neutral value, the lines it logged], then [1 when the solver
	## held a readback and knew the rest before read_verdict's failed
	## read, 1 when it held neither behind it].
	var figures: Array[int] = []
	var held: Array[int] = []
	var nothing: Array[Dictionary] = []
	for method: String in ["read_verdict", "substeps_run", "substeps_skipped", "driver_words"]:
		var label := "%s's read" % method
		var made := stood(pool())
		var gpu: LiquidGpuSolver = made[0]
		var twin: LiquidTwinSolver = made[1]
		if gpu == null:
			failures.append("%s: the solver has no device after setup" % label)
			return []
		var hold: LiquidReadbackHold = gpu.get(HOLD_MEMBER)
		var applier: LiquidGpuApply = gpu.get(APPLY_MEMBER)
		if method == "read_verdict":
			gpu.read_verdict()
			twin.apply(LiquidEdits.new(), nothing, CellTick.spigot_off(), 1)
			gpu.apply(LiquidEdits.new(), nothing, CellTick.spigot_off(), 1)
			gpu.read_verdict()
			var built := LiquidParity.compare_readbacks(twin.readback(), gpu.readback())
			if built != "equal":
				failures.append("%s, the readback built before it: %s" % [label, built])
			held.append(1 if hold.held != null and applier.rest.rested else 0)
		var lines := counter.count()
		seam(gpu, 0, 1)
		var neutral := false
		match method:
			"read_verdict":
				neutral = not gpu.read_verdict()
			"substeps_run":
				neutral = gpu.substeps_run() == 0
			"substeps_skipped":
				neutral = gpu.substeps_skipped() == 0
			"driver_words":
				neutral = gpu.driver_words().is_empty()
		figures.append_array([1 if neutral else 0, counter.count() - lines])
		lost_in(gpu, method, LiquidGpuFrame.DRIVER, ZEROS, label, failures)
		if method == "read_verdict":
			held.append(1 if hold.held == null and not applier.rest.rested else 0)
		same_state(twin.state, gpu, label, failures)
		gpu.cleanup()
	figures.append_array(held)
	return figures


static func fault_read(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 6. Returns, for the fault read by read_verdict, by a readback
	## and before an apply, [the lines the read logged, the device's fault
	## word behind it and behind a download made while lost, the solver's
	## count behind it, the reads it made, the dispatches it recorded].
	var figures: Array[int] = []
	var fault_line := "LiquidGpuSolver: a call of substeps was halted: the device holds more particles than the dispatches covered (its opening check covered 1 particles, the device's count was not read); no stage ran from the fault on"
	for way: String in ["read_verdict", "readback", "apply"]:
		var label := "the scalars read behind a fault, by %s" % way
		var s := pool()
		var made := stood(s)
		var gpu: LiquidGpuSolver = made[0]
		if gpu == null:
			failures.append("%s: the solver has no device after setup" % label)
			return []
		var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
		drv.live = 1
		gpu.run_substeps(0, 1)
		gpu.settle()
		var tick_before: int = gpu.get(TICK_MEMBER)
		var lines := counter.count()
		var reads := gpu.device_reads()
		var recorded := gpu.dispatches_recorded()
		seam(gpu, 1, 1)
		var handed := false
		match way:
			"read_verdict":
				handed = gpu.read_verdict()
			"readback":
				handed = gpu.readback() != null
			"apply":
				var edits := LiquidEdits.new()
				edits.add_set_energy(5, 9999)
				var spawns: Array[Dictionary] = [{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": 500, "energy": 5}]
				gpu.apply(edits, spawns, {"on": true, "x_q": 100_000, "y_q": 100_000, "vel_x_q": 0, "vel_y_q": 1000, "substance": H.WATER, "rate_q": 4096}, 7)
		var said := counter.logged(lines)
		var made_reads := gpu.device_reads() - reads
		var made_dispatches := gpu.dispatches_recorded() - recorded
		if (handed or said.size() != 2 or not said[0].begins_with("LiquidGpuSolver.%s: the read of %d words of `scalars` brought 0 in its word %d where " % [
				way, LiquidGpuFrame.SCALAR_WORDS, LiquidGpuFrame.SCALAR_WORDS]) or not said[1].begins_with(fault_line)):
			failures.append("%s: the call handed out %s and logged %s, not nothing with the failed read's line and `%s`" % [label, str(handed), str(said), fault_line])
		lost_in(gpu, way, LiquidGpuFrame.SCALARS_BUFFER, ZEROS, label, failures)
		var tick_after: int = gpu.get(TICK_MEMBER)
		if tick_after != tick_before:
			failures.append("%s: the tick moved from %d to %d" % [label, tick_before, tick_after])
		seam(gpu, 0, 0)
		var after := gpu.download_state()
		if after == null:
			failures.append("%s: the state could not be read behind it" % label)
		else:
			for array_name in LiquidParity.differing(s, after):
				if way != "readback" or not SCRATCH_OF_THE_MERGE.has(array_name):
					failures.append("%s: `%s` is not what went up (%s)" % [label, array_name, LiquidParity.compare(s, after)])
		var words := gpu.driver_words()
		var fault := words[LiquidSubstepDriver.D_FAULT] if words.size() == LiquidSubstepDriver.WORDS else -1
		figures.append_array([said.size(), fault, drv.live, made_reads, made_dispatches])
		gpu.cleanup()
	return figures


static func checks_by_read(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 6, the check the fault's line names. Returns [the lines the
	## read behind the opening check run alone logged, the lines the read
	## behind the apply logged].
	var label := "the check a fault's line names"
	var made := stood(pool())
	var gpu: LiquidGpuSolver = made[0]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var nothing: Array[Dictionary] = []
	var live := "the device holds more particles than the dispatches covered"
	gpu.apply(LiquidEdits.new(), nothing, CellTick.spigot_off(), 1)
	gpu.read_verdict()
	var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
	drv.live = 1
	gpu.run_stage(LiquidDispatchPlan.OPEN)
	var lines := counter.count()
	gpu.read_verdict()
	var alone := counter.logged(lines)
	var alone_line := "LiquidGpuSolver: an opening check run alone was halted: %s (its opening check covered 1 particles, the device holds 3); no stage ran from the fault on" % live
	if alone.size() != 1 or not alone[0].begins_with(alone_line):
		failures.append("%s, an opening check alone behind a clean read: the read logged %s, not `%s`" % [label, str(alone), alone_line])
	drv.live = 2
	gpu.apply(LiquidEdits.new(), nothing, CellTick.spigot_off(), 2)
	lines = counter.count()
	gpu.read_verdict()
	var applied := counter.logged(lines)
	var apply_line := "LiquidGpuSolver: an apply was halted: %s (its opening check covered 2 particles, the device holds 3); no stage ran from the fault on" % live
	if applied.size() != 1 or not applied[0].begins_with(apply_line):
		failures.append("%s, an apply behind a fault that was read: the read logged %s, not `%s`" % [label, str(applied), apply_line])
	gpu.cleanup()
	return [alone.size(), applied.size()]


static func live_read(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 7. Returns [the count handed out behind the failed read, the
	## cover the solver held, the lines logged, the count with no failure,
	## the twin's].
	var label := "live_count's read"
	var figures: Array[int] = []
	var none := LiquidEdits.new()
	var spawns: Array[Dictionary] = [{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": 500, "energy": 5}]
	for failed: bool in [true, false]:
		var made := stood(pool())
		var gpu: LiquidGpuSolver = made[0]
		var twin: LiquidTwinSolver = made[1]
		if gpu == null:
			failures.append("%s: the solver has no device after setup" % label)
			return []
		twin.apply(none, spawns, CellTick.spigot_off(), 3)
		gpu.apply(none, spawns, CellTick.spigot_off(), 3)
		var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
		var cover := drv.live if drv.live_is_cover else -1
		var lines := counter.count()
		if failed:
			seam(gpu, 0, 1)
			figures.append_array([gpu.live_count(), cover, counter.count() - lines])
			lost_in(gpu, "live_count", LiquidGpuFrame.SCALARS_BUFFER, ZEROS, label, failures)
		else:
			figures.append_array([gpu.live_count(), twin.state.live])
		same_state(twin.state, gpu, label, failures)
		gpu.cleanup()
	return figures


static func read_names(s: LiquidState) -> PackedStringArray:
	## The buffers a download of the state reads, in the order it reads
	## them: the driver's words, the scalars, then every array of the
	## frame's list that holds a word (LiquidGpuFrame.used_words).
	var names := PackedStringArray([LiquidGpuFrame.DRIVER, LiquidGpuFrame.SCALARS_BUFFER])
	for row in LiquidGpuFrame.buffer_rows(s.width, s.height, s.sub_cap, LiquidGpuFrame.capacity_of(s.width, s.height)):
		var array_name: String = row[0]
		var words: int = row[1]
		if LiquidGpuFrame.used_words(array_name, words, s.live, s.cell_particles.size()) > 0:
			names.append(array_name)
	return names


static func download_reads(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 8. Returns [the reads of a download with no failure, the
	## buffers named for them, the downloads that handed out no state with
	## one read failed, with every read from the third on failed, with a
	## read handed on under an earlier word; the lines all of them logged].
	var label := "a download"
	var s := pool()
	LiqCellLists.run(s)
	var made := stood(s)
	var gpu: LiquidGpuSolver = made[0]
	var twin: LiquidTwinSolver = made[1]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var names := read_names(s)
	var reads := gpu.device_reads()
	var clean := LiquidParity.compare(twin.state, gpu.download_state())
	var count := gpu.device_reads() - reads
	if clean != "equal" or count != names.size():
		failures.append("%s with no failure: %s, in %d reads where %d buffers are named" % [label, clean, count, names.size()])
		gpu.cleanup()
		return [count, names.size()]
	var lines := counter.count()
	var refused := 0
	for k in range(count):
		LiquidParity.stand_at(gpu, twin)
		seam(gpu, k, 1)
		if gpu.download_state() == null:
			refused += 1
		else:
			failures.append("%s, its read %d (`%s`) failed: a state was handed out" % [label, k, names[k]])
		lost_in(gpu, "download_state", names[k], ZEROS, "%s, its read %d failed" % [label, k], failures)
		same_state(twin.state, gpu, "%s, its read %d failed" % [label, k], failures)
	LiquidParity.stand_at(gpu, twin)
	seam(gpu, 2, count)
	var out := 1 if gpu.download_state() == null else 0
	lost_in(gpu, "download_state", names[2], ZEROS, "%s, every read from the third on failed" % label, failures)
	same_state(twin.state, gpu, "%s, every read from the third on failed" % label, failures)
	var earlier := 0
	for k: int in [1, 3]:
		LiquidParity.stand_at(gpu, twin)
		seam(gpu, k, 0, 1)
		if gpu.download_state() == null:
			earlier += 1
		lost_in(gpu, "download_state", names[k], EARLIER, "%s, its read %d under an earlier word" % [label, k], failures)
		same_state(twin.state, gpu, "%s, its read %d under an earlier word" % [label, k], failures)
	var said := counter.count() - lines
	gpu.cleanup()
	return [count, names.size(), refused, out, earlier, said]


static func slow_road_reads(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 9. Returns [the reads of the slow road with no failure, the
	## readbacks refused with one read failed, the lines they logged].
	var label := "the slow road"
	var s := LiquidReadbackStates.escaped_past_the_room()
	var made := stood(s)
	var gpu: LiquidGpuSolver = made[0]
	var twin: LiquidTwinSolver = made[1]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var reads := gpu.device_reads()
	var clean := LiquidParity.compare_readbacks(LiquidParity.twin_copy(twin).readback(), gpu.readback())
	var count := gpu.device_reads() - reads
	if clean != "equal" or count < 3:
		failures.append("%s with no failure: %s, in %d reads (the slow road makes more than two)" % [label, clean, count])
		gpu.cleanup()
		return [count]
	var lines := counter.count()
	var refused := 0
	for k in range(1, count):
		var here := "%s, its read %d failed" % [label, k]
		LiquidParity.stand_at(gpu, twin)
		var before := gpu.download_state()
		seam(gpu, k, 1)
		if gpu.readback() == null:
			refused += 1
		else:
			failures.append("%s: a readback was handed out" % here)
		if not gpu.lost().begins_with("in readback, the read of ") or not gpu.lost().ends_with(ZEROS):
			failures.append("%s: lost() is `%s`" % [here, gpu.lost()])
		seam(gpu, 0, 0)
		var after := gpu.download_state()
		if before == null or after == null:
			failures.append("%s: the state could not be read before or after" % here)
			continue
		for array_name in LiquidParity.differing(before, after):
			if not SCRATCH_OF_THE_MERGE.has(array_name):
				failures.append("%s: `%s` is not what it was before the call (%s)" % [here, array_name, LiquidParity.compare(before, after)])
		var hold: LiquidReadbackHold = gpu.get(HOLD_MEMBER)
		if hold.held != null:
			failures.append("%s: a readback is held" % here)
	var said := counter.count() - lines
	gpu.cleanup()
	return [count, refused, said]


static func save_and_hash(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 10. Returns [1 when the save with no failure held the twin's
	## particles, 1 when the hash with none was the twin's, the size of
	## the save behind a failed header read, the hash behind a failed
	## first read, the lines logged].
	var label := "the save and the hash"
	var s := pool()
	LiqCellLists.run(s)
	var made := stood(s)
	var gpu: LiquidGpuSolver = made[0]
	var twin: LiquidTwinSolver = made[1]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var names := read_names(s)
	var saved := gpu.save()
	var whole := 1 if saved.get("particles", PackedInt32Array()) == twin.save()["particles"] else 0
	var hashed := 1 if gpu.state_hash() == twin.state_hash() else 0
	var lines := counter.count()
	LiquidParity.stand_at(gpu, twin)
	seam(gpu, names.size(), 1)
	var empty := gpu.save().size()
	lost_in(gpu, "save", LiquidGpuFrame.READBACK, ZEROS, "%s, the save's header read failed" % label, failures)
	LiquidParity.stand_at(gpu, twin)
	seam(gpu, 0, 1)
	var zero := gpu.state_hash()
	lost_in(gpu, "state_hash", LiquidGpuFrame.DRIVER, ZEROS, "%s, the hash's first read failed" % label, failures)
	same_state(twin.state, gpu, label, failures)
	var said := counter.count() - lines
	gpu.cleanup()
	return [whole, hashed, empty, zero, said]


static func seal_word(gpu: LiquidGpuSolver, buffer_name: String) -> int:
	## The word the device itself holds at the seal of the buffer, read
	## behind the frame (a read through the frame writes a word of its own
	## there first, when no build is awaited); 0 when the device hands no
	## such read.
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	frame.settle()
	var rd: RenderingDevice = frame.get(DEVICE_MEMBER)
	var buffers: Dictionary = frame.get(BUFFERS_MEMBER)
	var seals: Dictionary = frame.get(SEALS_MEMBER)
	var at: int = seals[buffer_name]
	var bytes := rd.buffer_get_data(buffers[buffer_name], 0, (at + 1) * 4)
	return bytes.decode_s32(at * 4) if bytes.size() == (at + 1) * 4 else 0


static func stamp(gpu: LiquidGpuSolver) -> int:
	## The word the last build stamped in the readback buffer's header
	## (LiquidReadbackLayout.RB_NONCE, the buffer's seal), as the device
	## itself holds it.
	return seal_word(gpu, LiquidGpuFrame.READBACK)


static func halted_apply(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 11. Returns [the count the readback behind the halted apply
	## reports, the rows handed again, their amount, the lines the
	## boundary logged, 1 when the device's state, the world's hash and
	## the build's messages were the halting twin's, 1 when the two builds'
	## stamps were neither 0 nor equal, the count a save made behind the
	## boundary holds].
	var label := "the boundary behind a halted apply"
	var halting := HaltingTwinSolver.new()
	var model: CellTick = U._pool_tick(halting)
	var laid := LiquidTwinSolver.new()
	var start: CellTick = U._pool_tick(laid)
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), 42)
	if not gpu.available():
		failures.append("%s: the solver has no device after setup" % label)
		return []
	LiquidParity.stand_at(gpu, laid)
	var g := CellTick.new(start.world, start.props, Vessel.new())
	g.solver = gpu
	halting.halt_next = true
	U._boundary_with_paints(model)
	var model_messages := L.build(model)
	L.build(g)
	var first_stamp := stamp(gpu)
	for k in range(U.PAINTS):
		g.world.spawn_requests.append({"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": U.PAINT + k, "energy": 30 + k})
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	frame.write(LiquidGpuFrame.READBACK, PackedInt32Array([BEFORE_COUNT]), B.RB_SPAWNS_TAKEN)
	var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
	drv.live = 1
	g.bridge.apply(gpu, 0, CellTick.spigot_off())
	gpu.settle()
	var lines := counter.count()
	var messages := L.build(g)
	var second_stamp := stamp(gpu)
	var said := counter.logged(lines)
	var fault_line := "LiquidGpuSolver: an apply was halted: the device holds more particles than the dispatches covered (its opening check covered 1 particles, the device holds %d); no stage ran from the fault on" % U.LAID
	if said.size() != 1 or not said[0].begins_with(fault_line):
		failures.append("%s: the boundary logged %s, not the one line `%s`" % [label, str(said), fault_line])
	var again: Array[int] = U._amounts(g.world.spawn_requests)
	var amount := 0
	for held in again:
		amount += held
	var state := LiquidParity.compare(halting.state, gpu.download_state())
	var same := state == "equal" and g.world.state_hash() == model.world.state_hash() and messages == model_messages
	if not same:
		failures.append("%s: the device's state against the halting twin's: %s; the worlds' hashes %d and %d; the messages %s and %s" % [
			label, state, g.world.state_hash(), model.world.state_hash(), str(messages), str(model_messages)])
	var saved: int = gpu.save().get("spawns_taken", -2)
	var figures: Array[int] = [g.bridge.readback.spawns_taken, again.size(), amount, said.size(), 1 if same else 0,
		1 if first_stamp != 0 and second_stamp != 0 and first_stamp != second_stamp else 0, saved]
	gpu.cleanup()
	return figures


static func unreached_build(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 12. Returns [1 when the first readback was handed out, the
	## bytes of the two reads of the buffer no build reached, the lines
	## they logged, 1 when the save behind an upload was whole, 1 when the
	## solver was not lost at the end].
	var label := "a buffer the build did not reach"
	var made := stood(pool())
	var gpu: LiquidGpuSolver = made[0]
	var twin: LiquidTwinSolver = made[1]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	var words := B.read_words(frame.grid_cells())
	var first := gpu.readback()
	var lines := counter.count()
	frame.readback_blocks(twin.state.live, 0)
	var unreached := frame.read_bytes(LiquidGpuFrame.READBACK, words, "readback")
	var said := frame.failed_read()
	if not said.begins_with("the read of %d words of `readback` brought " % words) or not said.ends_with(EARLIER):
		failures.append("%s: the frame says `%s` of the read, not the word of an earlier build" % [label, said])
	var again := frame.read_bytes(LiquidGpuFrame.READBACK, words)
	var logged := counter.count() - lines
	LiquidParity.stand_at(gpu, twin)
	var saved := gpu.save()
	var whole := 1 if saved.get("particles", PackedInt32Array()) == twin.save()["particles"] and saved.has("spawns_taken") else 0
	var figures: Array[int] = [1 if first != null else 0, unreached.size(), again.size(), logged, whole, 1 if gpu.lost() == "" else 0]
	gpu.cleanup()
	return figures


static func plain_words(failures: PackedStringArray) -> Array[int]:
	## Clause 13. Returns [1 when the word of the first read was not 0,
	## then, for each of the three reads behind it, 1 when its word was the
	## word after the one of the read before].
	var label := "the word of a plain read"
	var first := stood(pool())
	var second := stood(pool())
	var a: LiquidGpuSolver = first[0]
	var b: LiquidGpuSolver = second[0]
	if a == null or b == null:
		failures.append("%s: a solver has no device after setup" % label)
		return []
	# [the solver whose frame reads, the buffer, the words asked for]
	var reads: Array = [
		[a, LiquidGpuFrame.SCALARS_BUFFER, LiquidGpuFrame.SCALAR_WORDS],
		[a, LiquidGpuFrame.SCALARS_BUFFER, LiquidGpuFrame.SCALAR_WORDS],
		[b, LiquidGpuFrame.DRIVER, LiquidSubstepDriver.WORDS],
		[a, LiquidGpuFrame.READBACK, 1],
	]
	var figures: Array[int] = []
	var before := 0
	for k in range(reads.size()):
		var row: Array = reads[k]
		var gpu: LiquidGpuSolver = row[0]
		var buffer_name: String = row[1]
		var words: int = row[2]
		var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
		var got := frame.read(buffer_name, words)
		if got.size() != words:
			failures.append("%s: the read %d, of `%s`, was not believed: %s" % [label, k, buffer_name, frame.failed_read()])
		var word := seal_word(gpu, buffer_name)
		var its_own := word != 0 if k == 0 else word == LiquidGpuFrame.nonce_after(before)
		figures.append(1 if its_own else 0)
		before = word
	a.cleanup()
	b.cleanup()
	return figures


static func answered_out_of_range(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 14. Returns [1 when no state was handed out, the lines the
	## download logged, 1 when the solver was not lost behind it, the reads
	## it made].
	var label := "a read the device answered, out of range"
	var made := stood(pool())
	var gpu: LiquidGpuSolver = made[0]
	var twin: LiquidTwinSolver = made[1]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	var over := frame.particle_slots() + 1
	frame.write(LiquidGpuFrame.SCALARS_BUFFER, PackedInt32Array([over]))
	var lines := counter.count()
	var reads := gpu.device_reads()
	var handed := gpu.download_state()
	var said := counter.logged(lines)
	var figures: Array[int] = [1 if handed == null else 0, said.size(), 1 if gpu.lost() == "" and gpu.unusable() == "" else 0, gpu.device_reads() - reads]
	if said.size() != 1 or not said[0].begins_with("LiquidGpuSolver.download_state: the scalars buffer names %d particles " % over):
		failures.append("%s: the download logged %s, not the frame's one line that names %d particles" % [label, str(said), over])
	frame.write(LiquidGpuFrame.SCALARS_BUFFER, PackedInt32Array([twin.state.live]))
	same_state(twin.state, gpu, label, failures)
	gpu.cleanup()
	return figures


static func check() -> Dictionary:
	## The clauses. The result carries, beside the name, the verdict
	## and the message the runner prints, every difference found, under
	## "differences", for a tool that looks for one of them.
	var failures := PackedStringArray()
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var start := golden()
	var zeros := readback_read(false, start, counter, failures)
	var refusals: Array[int] = []
	var ended: Array[int] = []
	if zeros[0] != null:
		refusals = refuses_all(zeros[0], zeros[1], counter, failures)
		ended = upload_ends_it(zeros[0], start, counter, failures)
		var first: LiquidGpuSolver = zeros[0]
		first.cleanup()
	var stale := readback_read(true, start, counter, failures)
	if stale[0] != null:
		var second: LiquidGpuSolver = stale[0]
		second.cleanup()
	var synced := sync_read(counter, failures)
	var by_words := words_reads(counter, failures)
	var faulted := fault_read(counter, failures)
	var named := checks_by_read(counter, failures)
	var live := live_read(counter, failures)
	var downloads := download_reads(counter, failures)
	var slow := slow_road_reads(counter, failures)
	var saved := save_and_hash(counter, failures)
	var halted := halted_apply(counter, failures)
	var unreached := unreached_build(counter, failures)
	var plain := plain_words(failures)
	var ranged := answered_out_of_range(counter, failures)
	OS.remove_logger(counter)
	var rows := LiquidDispatchPlan.readback_rows().size()
	var methods := REFUSING.size()
	var slow_figures: Array[int] = []
	var slow_wanted: Array[int] = [1]
	if slow.size() == 3:
		slow_figures = [1 if slow[0] > 2 else 0, slow[1], slow[2]]
		slow_wanted = [1, slow[0] - 1, slow[0] - 1]
	# [the clause, what its figures are, the figures, the figures expected]
	var figures: Array = [
		["1, zeros", "[reads, dispatches, lines, the stamp is the word awaited, the buffer read again is the twin's]", zeros[2], [1, rows, 1, 1, 1]],
		["1, an earlier word", "[reads, dispatches, lines, the stamp is the word awaited, the buffer read again is the twin's]", stale[2], [1, rows, 1, 1, 1]],
		["2", "[lines of the first round, of the second, dispatches, reads, every value neutral]", refusals, [methods, 0, 0, 0, 1]],
		["3", "[lost() is \"\", lines, the tick is the twin's, the refusals of two applies once lost again]", ended, [1, 0, 1, 1]],
		["4", "[dispatches, reads, lines, the tick stayed]", synced, [0, 1, 1, 1]],
		["5", "[neutral, lines] for each of the four, then [a readback held and the rest known before the loss, neither behind it]", by_words,
			[1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
		["6", "[lines, the device's fault word, the solver's count, reads, dispatches] by read_verdict, by a readback and before an apply", faulted,
			[2, LiquidSubstepDriver.FAULT_LIVE, 1, 2, 0, 2, LiquidSubstepDriver.FAULT_LIVE, 1, 2, rows, 2, LiquidSubstepDriver.FAULT_LIVE, 1, 2, 0]],
		["6, the check named", "[lines behind an opening check alone, behind an apply]", named, [1, 1]],
		["7", "[the count behind the failed read, the cover held, lines; the count with no failure, the twin's]", live, [0, 52, 1, 4, 4]],
		["9", "[the slow road's reads above two, readbacks refused, lines]", slow_figures, slow_wanted],
		["10", "[the save is the twin's, the hash is the twin's, the save behind a failed read, the hash behind one, lines]", saved, [1, 1, 0, 0, 2]],
		["11", "[the count reported, rows handed again, their amount, lines, the halting twin's state, world and messages, two stamps, the count a save holds]", halted,
			[0, 8, 24_044, 1, 1, 1, 0]],
		["12", "[a readback handed out first, the bytes of the two reads no build reached, their lines, the save behind an upload whole, not lost]", unreached,
			[1, 0, 0, 2, 1, 1]],
		["13", "[the first read's word is not 0; the second's, another frame's and the readback buffer's are each the word after the one before]", plain,
			[1, 1, 1, 1]],
		["14", "[no state handed out, lines, the solver not lost, reads]", ranged, [1, 1, 1, 2]],
	]
	if downloads.size() == 6:
		figures.append(["8", "[reads, buffers named, refused one by one, with the rest failed, under an earlier word, lines]", downloads,
			[downloads[0], downloads[0], downloads[0], 1, 2, downloads[0] + 3]])
		if downloads[0] < 10:
			failures.append("8: a download made %d reads: the clause walks too few" % downloads[0])
	else:
		failures.append("8: the download with no failure did not come to its reads: %s" % str(downloads))
	for row: Array in figures:
		if str(row[2]) != str(row[3]):
			failures.append("%s: %s = %s, not %s" % [String(row[0]), String(row[1]), str(row[2]), str(row[3])])
	var ok := failures.is_empty()
	var msg := "expected a failed read at each read of the solver to be found, taken for nothing and written back from never: the readback's (%d dispatches, one read), a lost solver's %d refusals once each, the loss ended by an upload, the reads before an apply, of the driver's words, behind a fault, of the live count, of a download's %s reads one by one, of the slow road's %s, of a save and a hash, the boundary behind a halted apply, a buffer no build reached, the word of each plain read its own and a read the device answered no loss; %d difference(s): %s" % [
		rows, methods, str(downloads[0]) if downloads.size() > 0 else "?", str(slow[0]) if slow.size() > 0 else "?", failures.size(),
		"; ".join(failures.slice(0, 8))]
	return {"name": TEST_NAME, "pass": ok, "msg": msg, "differences": failures}
