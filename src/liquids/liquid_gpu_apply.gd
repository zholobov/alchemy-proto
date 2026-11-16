class_name LiquidGpuApply
extends RefCounted
## The boundary's apply on the device, the CPU's side of it (liquids design
## 2026-11-02, sections 3 step 4, 5, 6.4, 6.7 and 7.3; exact P2, P3, P5,
## S1; rulings R29, R108 and R120; plan Task 21b): what an apply checks,
## packs, writes and records, which LiquidGpuSolver.apply hands on to it.
## It holds the solver's frame and reaches the device through the frame's
## doors alone (a write, a dispatch recorded, a submit), as the solver
## does. What goes up and where is LiquidApplyLayout's; which stage files
## run and in what order is LiquidDispatchPlan's; whether an apply is
## dispatched at all is LiquidApplyRest's.
##
## An apply is the twin's (LiquidTwinSolver.apply), in the twin's order:
##   1. what the CPU hands whether or not anything is dispatched (_hand):
##      the spigot event's seven words go to the device's spigot words by
##      a write, when they are not the words it holds, and the solver's
##      copy of `on` and of the rate is set in the same breath; and the
##      wake, on a spigot that is on, a spawn request handed, taken or
##      not, or a REMOVE among the edits (LiquidApplyLayout.wakes), is
##      written to the driver's word and to the solver's copy. The wake
##      stands where the device's `on` is written (the re-review of Task
##      20's third observation): a device whose spigot is on is never left
##      with a solver that would skip its calls;
##   2. the rule of ruling R120 (3) (LiquidApplyRest.skips): an apply that
##      hands no edit and no spawn request to a pool known to rest on an
##      apply's fixed point changes no word of the state, and records
##      nothing;
##   3. else the writes, all before the first dispatch is recorded: the
##      spawn entries (LiqSpawn.expand on the CPU: the division of a
##      request is a 64-bit line; the first `capacity` of them and no
##      more, ruling R137: an entry behind as many as the pool has slots
##      is refused whatever the pool holds, so it is not formed, and the
##      entries' count stands for the whole list wherever it is read: a
##      cover is held to the capacity and the hold asks only whether any
##      was handed), with them the word that says no entry of this list
##      was taken yet (the count's word, below), and the first batch of
##      the edits;
##   4. the dispatches, submitted once and not waited for: the opening
##      check; with edits, the cell lists and the edits' stage, once a
##      batch (a second batch is written behind a submit, the frame's gate
##      taking the wait: a list past the buffer's room is rare, and no
##      edit is dropped); the compaction; the spawns; the cell lists; the
##      merge and split; the compaction.
##
## The proof (ruling R154 (2) of 2026-11-15; LiquidGpuFrame's header: no
## write behind a wait that gave up). The solver asks the frame's proof
## before it hands an apply on (LiquidGpuSolver._proved), behind the
## gate's wait; from there to the apply's first submit no wait is taken,
## so none of the writes of 1 and 3 can be refused. A later batch of
## edits is written behind a submit of the apply's own, and the wait for
## it may be in doubt: its write asks the proof again, and when the
## device does not give it the batch is not written, nothing more is
## recorded and run says REFUSED. The solver is then lost: the batches
## before it were submitted and are the device's to run, the rest of the
## apply is not, and what the CPU held of the device is dropped.
##
## The covers (ruling R120 (2); LiquidApplyLayout.covers). The device's
## live count moves four times within an apply, and each dispatch over the
## particles is sized by a count never below it and ranged on the device
## by `sc.live`: the opening check, the first cell lists and the first
## compaction by the count the solver holds as the apply begins; the cell
## lists after the spawns by that count and the entries handed; the last
## compaction by that with LiquidApplyLayout.SPLITS_PER_CELL a cell more,
## which is the cover the solver holds after the apply
## (LiquidSubstepDriver.cover) until the next readback brings the device's
## count. The edits' stage is dispatched over the items of its batch and
## the spawn's second part over the entries handed; the merge and split
## run a cell an invocation.
##
## A fault (ruling R120 (4)). The apply's dispatches carry skip_enabled 0,
## so no stage of it sleeps; every one of them returns at once while the
## driver's fault word is set (the apply's stages by halted(), the cell
## lists by idle()), so an apply runs whole or not at all. The solver
## reads the driver's words before an apply whenever a call was recorded
## since its last read, which reports and clears a fault a call left; the
## fault an apply's own opening check makes (the solver's count below the
## device's) halts every stage of that apply and is reported at the next
## read, as a call's is (the driver is told of the check and of the count
## it was sized by: LiquidSubstepDriver.opening_recorded, for the error's
## line).
##
## The count's word (ruling R140 of 2026-11-12). The spawn stage stores
## how many entries it took in the readback buffer's header
## (LiquidReadbackLayout.RB_SPAWNS_TAKEN), and the bridge reads the count
## at the next build to hand the refused tail again. An apply that a
## fault halted never ran that stage, and the word then held the count of
## the apply before, of another list: the bridge would have cut this
## list's waiting rows by it. So an apply that is dispatched writes
## LiquidReadbackLayout.RB_NOT_TAKEN there with its entries, a word no
## count is: the stage stores its count over it, and when it stands at
## the next read the apply ran not at all and is read as having taken
## none (LiquidReadbackLayout.spawns_taken), which is what it took. It
## is written whether or not an entry was handed (ruling R154 (6) of
## 2026-11-15): until it an apply that handed none wrote nothing there,
## and behind one a fault halted the device said the count of the apply
## before, in a save too, where the twin told not to run says 0. And the
## word tells one thing more to the read that brings it: a count there
## says that the apply ran (LiquidSubstepDriver.failed_check).
##
## The marks. An apply that was dispatched leaves the verdict unknown to
## the CPU (its merge or its split may have woken the device:
## LiquidSubstepDriver.apply_recorded), marks the readback's hold as a
## recorded call does and, when it carried an edit, as edited; the count
## of spawn entries taken is 0 for an apply that handed none and the
## device's word otherwise, which the next readback reads
## (LiquidReadbackHold.applied). An apply that was not dispatched leaves
## the hold's marks and the verdict as they stand, and the count at 0.
## An apply cut at a batch that was refused the proof leaves the driver
## without its cover and the hold without its marks: the solver is lost
## with it, and what it held of the device is dropped.

## What run and run_stage say of an apply or a stage of it: nothing was
## dispatched (an apply at rest; a name that is no stage of the apply),
## it was dispatched whole, or a later batch of edits was refused the
## frame's proof and the rest was not written or recorded (the header's
## paragraph on the proof).
const SKIPPED := 0
const DISPATCHED := 1
const REFUSED := 2

## What the CPU knows of whether an apply would change the state.
var rest := LiquidApplyRest.new()

## The solver's frame: the device's doors.
var _frame: LiquidGpuFrame = null
## The seven words of the spigot's event as the device holds them, empty
## while they are not known (a state went up since the last event).
var _event := PackedInt32Array()
## The dispatches of the apply's pieces (LiquidDispatchPlan.dispatches_of).
var _open_rows: Array[Array] = []
var _list_rows: Array[Array] = []
var _edit_rows: Array[Array] = []
var _compact_rows: Array[Array] = []
var _spawn_rows: Array[Array] = []
var _merge_rows: Array[Array] = []


func setup(frame: LiquidGpuFrame) -> void:
	## The apply of the solver whose frame this is: nothing is known of the
	## device's state yet.
	_frame = frame
	_event = PackedInt32Array()
	rest = LiquidApplyRest.new()
	_open_rows = LiquidDispatchPlan.dispatches_of(LiquidDispatchPlan.OPEN)
	_list_rows = LiquidDispatchPlan.dispatches_of("liq_cell_lists")
	_edit_rows = LiquidDispatchPlan.dispatches_of(LiquidDispatchPlan.APPLY)
	_compact_rows = LiquidDispatchPlan.dispatches_of(LiquidDispatchPlan.COMPACT)
	_spawn_rows = LiquidDispatchPlan.dispatches_of(LiquidDispatchPlan.SPAWN)
	_merge_rows = LiquidDispatchPlan.dispatches_of(LiquidDispatchPlan.MERGE_SPLIT)


func fault(edits: LiquidEdits, spawns: Array[Dictionary], spigot: Dictionary) -> String:
	## "" when the apply can take what it is handed, else the first fault,
	## in the order the twin's apply would stop on them: the edits, the
	## spawn requests, the spigot's event (LiquidApplyLayout's three range
	## checks). A question about the arguments: it needs no device.
	var cells := _frame.grid_cells()
	var found := LiquidApplyLayout.edit_fault(edits, cells)
	if found == "":
		found = LiquidApplyLayout.spawn_fault(spawns, cells, _frame.substance_ids())
	if found == "":
		found = LiquidApplyLayout.event_fault(spigot, _frame.grid_width(), _frame.grid_height(), _frame.substance_ids())
	return found


func replaced() -> void:
	## A state was uploaded or loaded: its spigot's words went up with it,
	## so the event's words on the device are not known, and nothing is
	## known of the state's rest.
	_event = PackedInt32Array()
	rest.replaced()


func run(edits: LiquidEdits, spawns: Array[Dictionary], spigot: Dictionary, tick: int, drv: LiquidSubstepDriver,
		hold: LiquidReadbackHold) -> int:
	## The apply described above, at the tick `tick`, on what the caller
	## has checked (fault) and behind the proof it has asked (the header's
	## paragraph). `drv` and `hold` are the solver's driver and its
	## readback's hold, which take what the apply leaves them. SKIPPED for
	## an apply that was not dispatched, DISPATCHED for one that was, and
	## REFUSED when a later batch of edits was refused the proof: the
	## batch is not written, nothing behind it is recorded, the driver is
	## told of no cover and of no apply recorded, and the hold of nothing.
	_hand(edits, spawns, spigot, drv)
	if rest.skips(edits, spawns):
		hold.applied(false, 0)
		return SKIPPED
	var cells := _frame.grid_cells()
	var capacity := _frame.particle_slots()
	var entries := LiqSpawn.expand(spawns, capacity)
	var handed := mini(entries.size(), capacity)
	var batches := LiquidApplyLayout.pack_edits(edits, cells)
	var cover := LiquidApplyLayout.covers(drv.live, entries.size(), cells, capacity)
	_frame.write(LiquidApplyLayout.SPAWNS, LiquidApplyLayout.pack_spawns(entries, capacity))
	_frame.write(LiquidGpuFrame.READBACK, PackedInt32Array([LiquidReadbackLayout.RB_NOT_TAKEN]), LiquidReadbackLayout.RB_SPAWNS_TAKEN)
	if not batches.is_empty():
		_write_batch(batches[0])
	var first := _frame.blocks_of(false, cover[0], 0, tick)
	_record(_open_rows, first, cover[0], 0)
	drv.opening_recorded(cover[0], LiquidSubstepDriver.OPENED_APPLY)
	if not batches.is_empty():
		_record(_list_rows, first, cover[0], 0)
		for b in range(batches.size()):
			if b > 0:
				_frame.submit()
				if not _write_batch(batches[b]):
					return REFUSED
			_record(_edit_rows, first, cover[0], _items_of(batches[b]))
	_record(_compact_rows, first, cover[0], 0)
	_record(_spawn_rows, first, cover[0], handed)
	var spawned := _frame.blocks_of(false, cover[1], 0, tick)
	_record(_list_rows, spawned, cover[1], 0)
	_record(_merge_rows, spawned, cover[1], 0)
	var last := _frame.blocks_of(false, cover[2], 0, tick)
	_record(_compact_rows, last, cover[2], 0)
	_frame.submit()
	drv.cover(cover[2])
	drv.apply_recorded()
	hold.recorded()
	hold.applied(edits.size() > 0, entries.size())
	rest.applied()
	return DISPATCHED


func run_stage(stage_name: String, edits: LiquidEdits, spawns: Array[Dictionary], tick: int, drv: LiquidSubstepDriver) -> int:
	## One stage of the apply alone, recorded and submitted: the parity
	## harness's step, a stage of the twin against a stage here on the same
	## state. The names are LiquidDispatchPlan's APPLY (the edits, every
	## batch of them, on the cell lists as the state holds them), COMPACT,
	## SPAWN (the requests expanded and written, then the stage) and
	## MERGE_SPLIT; the dispatches are sized by the count the solver holds,
	## which a stage that moves the device's count leaves as a cover (the
	## spawns by the entries handed, the splits by their reserve). The
	## driver is marked as an apply marks it (LiquidSubstepDriver.
	## apply_recorded; plan Task 21b's fix round 1, the source review's
	## M3): a merge or a split wakes the device by its stage's own word,
	## so the verdict is the device's alone until its words are read, and
	## a solver that knew the pool asleep does not skip the call behind
	## the stage. DISPATCHED for a stage that ran; SKIPPED, with nothing
	## recorded, for another name; REFUSED when a later batch of the
	## edits was refused the frame's proof behind the submit before it
	## (the header's paragraph): that batch is not written and nothing
	## more is recorded.
	var cells := _frame.grid_cells()
	var capacity := _frame.particle_slots()
	var blocks := _frame.blocks_of(false, drv.live, 0, tick)
	var reached := drv.live
	match stage_name:
		LiquidDispatchPlan.APPLY:
			var batches := LiquidApplyLayout.pack_edits(edits, cells)
			for b in range(batches.size()):
				if b > 0:
					_frame.submit()
				if not _write_batch(batches[b]):
					return REFUSED
				_record(_edit_rows, blocks, drv.live, _items_of(batches[b]))
		LiquidDispatchPlan.COMPACT:
			_record(_compact_rows, blocks, drv.live, 0)
		LiquidDispatchPlan.SPAWN:
			var entries := LiqSpawn.expand(spawns, capacity)
			_frame.write(LiquidApplyLayout.SPAWNS, LiquidApplyLayout.pack_spawns(entries, capacity))
			_record(_spawn_rows, blocks, drv.live, mini(entries.size(), capacity))
			reached = mini(capacity, drv.live + entries.size())
		LiquidDispatchPlan.MERGE_SPLIT:
			_record(_merge_rows, blocks, drv.live, 0)
			reached = mini(capacity, drv.live + LiquidApplyLayout.SPLITS_PER_CELL * cells)
		_:
			return SKIPPED
	_frame.submit()
	drv.cover(reached)
	drv.apply_recorded()
	rest.stage_recorded()
	return DISPATCHED


func _hand(edits: LiquidEdits, spawns: Array[Dictionary], spigot: Dictionary, drv: LiquidSubstepDriver) -> void:
	## What an apply hands whether or not it is dispatched: the event's
	## seven words to the device's spigot words (behind the scalars' four,
	## in the frame's order of the spigot's keys), written when they are not
	## the words the device is known to hold; the solver's copy of `on` and
	## of the rate, set with them; and the wake, where the device's `on` is
	## written.
	var words := LiquidApplyLayout.event_words(spigot)
	if words != _event:
		_frame.write(LiquidGpuFrame.SCALARS_BUFFER, words, LiquidGpuFrame.SCALARS.size())
		_event = words
	var on: bool = spigot[LiquidGpuFrame.SPIGOT_ON]
	var rate: int = spigot["rate_q"]
	drv.take_event(on, rate)
	if LiquidApplyLayout.wakes(edits, spawns, spigot):
		wake(drv)


func wake(drv: LiquidSubstepDriver) -> void:
	## The twin's _woken = true, on the CPU's side (`drv`, the solver's
	## driver) and on the device's, the driver's wake word: the next
	## substep runs whatever the verdict. The one place the CPU wakes: an
	## apply's wake (_hand) and the solver's on a changed obstacle mask
	## (LiquidGpuSolver.set_obstacles) are this function (plan Task 21b's
	## fix round 1, the source review's M5). It is not the one place the
	## word is written by the CPU: an upload writes the driver's first
	## four words of eight, the verdict, the wake as its caller gives it,
	## no fault and no mark (LiquidGpuSolver.upload_state;
	## LiquidSubstepDriver.upload_words: the counters behind them stay).
	drv.wake()
	_frame.write(LiquidGpuFrame.DRIVER, PackedInt32Array([1]), LiquidSubstepDriver.D_WOKEN)


func _write_batch(batch: Array) -> bool:
	## One batch of edits into the edits' buffer: the header and the items
	## from its first word, the rows from the rows' base. False, with
	## nothing written, when the frame's proof is refused before the
	## first of the two (a batch behind a submit whose wait is in doubt:
	## LiquidGpuFrame.write); no wait stands between the two.
	var head: PackedInt32Array = batch[0]
	var packed: PackedInt32Array = batch[1]
	if not _frame.write(LiquidApplyLayout.EDITS, head, 0, "apply"):
		return false
	_frame.write(LiquidApplyLayout.EDITS, packed, LiquidApplyLayout.edit_rows_base(_frame.grid_cells()))
	return true


static func _items_of(batch: Array) -> int:
	## The items of a batch, its header's count.
	var head: PackedInt32Array = batch[0]
	return head[LiquidApplyLayout.ED_ITEMS]


func _record(rows: Array[Array], blocks: Array[PackedByteArray], covered: int, items: int) -> void:
	## Records the dispatches `rows` with the push blocks `blocks`: a row
	## over a handed list covers `items`, every other row the particle
	## slots `covered`.
	for row in rows:
		var over: int = row[2]
		_frame.record(row, blocks, items if over == LiquidDispatchPlan.OVER_ITEMS else covered)
