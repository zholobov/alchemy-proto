class_name LiquidReadbackHold
extends RefCounted
## The held readback of the GPU solver, the CPU's side of it (liquids
## design 2026-11-02, section 6.4; rulings R29 and R31; plan Task 21a):
## the twin's rule for handing the readback it holds back instead of
## building one (LiquidTwinSolver.readback), on what the GPU solver knows.
## Pure bookkeeping, no device, as LiquidSubstepDriver is for the
## substeps.
##
## The twin returns the held readback, its flows emptied and its live
## count refreshed, when
##   _held != null and _ran_since_readback == 0 and _asleep and not _woken
##   and not _edited and not on
## and counts no readback; else it builds one, clears the sums it copied,
## counts it and holds it. Here the same rule is read at two moments:
##   - before anything is touched (holds). `dispatched` says whether a
##     call of substeps was recorded since the held readback was built: a
##     call the solver did not dispatch ran nothing, so with no call
##     recorded no substep ran, and the verdict and the wake are the
##     driver's as the last read left them (LiquidSubstepDriver: known
##     asleep, not woken, the spigot off). Then the held readback is
##     handed back with no dispatch and no read: an asleep solver costs
##     the boundary nothing. The mark is the hold's own: the driver's
##     "verdict known" would not do, since a read between a recorded call
##     and the readback (a hash, a save, the harness's verdict) makes the
##     verdict known again though substeps ran;
##   - after the read (holds_after_read), when a call was recorded and
##     the readback was therefore built on the device and read. The words
##     read hold the device's count of substeps run, and the substeps run
##     since the held readback was built are its difference from the
##     count read then (run_mark): no word of its own is kept for it.
##     When that difference is 0 and the words read say asleep and not
##     woken, with no edit and the spigot off, the twin would have held:
##     the held readback is handed back and no readback is counted. A
##     call that was recorded on a known verdict runs its first substep,
##     so this is reached only when the verdict was not known (a stage
##     run alone by the harness) or a fault halted the call. The read
##     has then shown that nothing ran since the held readback was
##     built, so the mark of a recorded call is cleared with it
##     (read_held): the next readback of the pool at rest is handed back
##     before anything is touched (Task 21a's fix round 1, the review's
##     M1: until it, every later readback of such a pool cost a read
##     and eight dispatches).
## `edited` is the twin's _edited: an apply that carried an edit, a merge
## or a split changed the merge without a substep. An apply that carried
## an edit marks it (applied; plan Task 21b); a merge or a split is the
## device's to know and needs no mark here: its stage sets the wake word,
## and an apply that was dispatched marks a call recorded, so the next
## readback goes to the device, where the wake, or the count of the
## substeps that consumed it, says that the twin builds. An upload, which
## replaces the state, marks an edit too.
## A load drops the held readback and every mark (drop), as the twin's
## load does; the solver it leaves is awake, so its next readback is
## built whatever is held.
## `spawns_taken` is the count of spawn entries the last apply took
## (ruling R108) as the solver last knew it: every readback reports it,
## a held one refreshed. An apply that handed no entry took none, and the
## CPU knows it (applied sets 0); the count an apply with entries took is
## the device's word in the readback buffer's header, which the next
## readback reads (such an apply was dispatched and woke the solver, so
## that readback goes to the device), built or held after the read
## (read_held takes the count the bytes hold; the review of Task 21a's
## M9), and until then the count here is left as it stood.
## The marks are set and cleared here and nowhere else (the review's M8):
## each event has its method and the solver calls the method of what
## happened. uploaded, recorded and applied leave a mark; read_held, a
## read that held, clears the mark of a recorded call and takes the count
## of spawn entries the bytes hold; take, a readback built, clears both
## marks; and drop, a load's (loaded), clears every one. lost, a read the
## device failed (ruling R140 of 2026-11-12), holds no readback from then
## on: nothing a failed read brought is held, and nothing held before it
## is handed back behind it.

## The readback held, null until one was built and after a load.
var held: BridgeReadback = null
## The twin's _edited.
var edited := false
## Whether a call of substeps was recorded since the held readback was
## built.
var dispatched := false
## The device's count of substeps run when the held readback was built.
var run_mark := 0
## The readbacks built since setup (readbacks_run).
var built := 0
## The count of spawn entries the last apply took, as last known: after
## an apply that handed entries it is the count before that apply until
## a readback reads the device's word.
var spawns_taken := 0


func holds(drv: LiquidSubstepDriver) -> bool:
	## Whether the held readback is handed back with nothing dispatched
	## and nothing read: the twin's rule on what the CPU knows.
	return held != null and not dispatched and drv.asleep_known and drv.asleep and not drv.woken and not edited and not drv.spigot_on


func holds_after_read(drv: LiquidSubstepDriver, run: int) -> bool:
	## Whether the twin would have held, read on the driver's words as the
	## readback just read them (`drv` has taken them) and on the device's
	## count of substeps run, `run`.
	return held != null and run == run_mark and drv.asleep and not drv.woken and not edited and not drv.spigot_on


func uploaded() -> void:
	## A state was uploaded: it replaced the state the held readback is the
	## merge of, so the next readback is built (the mark an edit leaves).
	edited = true


func recorded() -> void:
	## A call of substeps, a stage alone or a pressure solve alone was
	## recorded: what ran since the held readback was built is the device's
	## to say, and the next readback goes to it.
	dispatched = true


func applied(carried_edit: bool, entries: int) -> void:
	## What an apply leaves for the next readback (plan Task 21b; the
	## twin's `if edits.size() > 0 or reshaped: _edited = true` and its
	## _spawns_taken): an apply that carried an edit marks it, one that
	## carried none leaves the mark as it stands (only a readback built
	## consumes it); and an apply that handed no spawn entry (`entries`
	## 0) took none. The count one with entries took is the device's
	## word, which the next readback reads: the count here stays as it
	## stood until then.
	if carried_edit:
		edited = true
	if entries == 0:
		spawns_taken = 0


func read_held(live: int, taken: int) -> BridgeReadback:
	## The held readback handed back after a read that held
	## (holds_after_read): the words just read say that no substep ran
	## since it was built, so no call is recorded any more, and the next
	## readback is handed back with nothing dispatched and nothing read
	## while the driver's words stay as they are. `taken` is the count of
	## spawn entries the last apply took as the bytes just read hold it,
	## the device's word.
	dispatched = false
	spawns_taken = taken
	return again(live)


func loaded(taken: int) -> void:
	## A load: no readback is held and nothing is marked (drop), and the
	## count of spawn entries the last apply took is the save's.
	drop()
	spawns_taken = taken


func again(live: int) -> BridgeReadback:
	## The held readback handed back (ruling R31): its flows emptied, its
	## live count and its count of spawn entries taken refreshed.
	held.clear_flows()
	held.live = live
	held.spawns_taken = spawns_taken
	return held


func take(r: BridgeReadback, run: int) -> void:
	## A readback was built: it is held and counted, the edit it covered
	## is consumed, no call is recorded since, and the device's count of
	## substeps run is the mark the next one measures from.
	held = r
	spawns_taken = r.spawns_taken
	edited = false
	dispatched = false
	run_mark = run
	built += 1


func drop() -> void:
	## A load: no readback is held and nothing is marked (the twin's
	## load); the count of readbacks built stays.
	held = null
	edited = false
	dispatched = false
	run_mark = 0


func lost() -> void:
	## A read of the device failed (ruling R140 of 2026-11-12; the solver
	## is lost: LiquidGpuSolver's header): no readback is held any more,
	## so none is handed back on what the CPU knew before the read. The
	## marks, the count of readbacks built and the count of spawn entries
	## last known stay as they are: a state must go up before the solver
	## runs again, and that marks an edit (uploaded) or drops everything
	## (loaded).
	held = null
