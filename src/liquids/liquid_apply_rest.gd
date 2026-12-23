class_name LiquidApplyRest
extends RefCounted
## What the GPU solver knows of whether an apply would change its state
## (liquids design 2026-11-02, section 6.4: "a pool at rest costs nothing";
## exact P5; ruling R120 (3); plan Task 21b). Pure bookkeeping, no device,
## as LiquidSubstepDriver is for the substeps and LiquidReadbackHold for
## the readback.
##
## The twin's apply runs its stages at every boundary. On the device that
## would cost a pool at rest the apply's dispatches every tick, and more:
## an apply that was dispatched leaves the verdict unknown to the CPU (its
## merge or its split may have woken the device), so the tick's calls of
## substeps would be recorded and slept through and the readback would go
## to the device. So an apply that can change nothing is not dispatched.
##
## The rule (skips): an apply is not dispatched when it hands no edit and
## no spawn request and the pool is known to rest on an apply's fixed
## point (rested). The spigot's event is no term of it: its words go to
## the device by a write either way, with the wake when it is on.
##
## Why the twin's apply changes nothing then, in the twin's terms. Let A
## be the last apply that was dispatched, equal to the twin's by the
## parity, and let it have neither mended, merged nor split, with no
## substep run and no state uploaded since. After A the state holds no
## dead particle: A's first compaction dropped those the substeps left,
## its spawns appended live ones, its mend, merge and split changed
## nothing, so its last compaction moved nothing. The cell lists are the
## lists of the particles
## as they stand: A built them after its spawns and nothing moved since.
## The twin's apply with nothing handed then runs:
##   - the cell lists: a function of the particles' cells and of `live`,
##     so the lists it builds are the ones that stand;
##   - the edits: none;
##   - the compaction: no dead particle, so no word moves and `live`
##     stays;
##   - the spawns: none, so no particle is appended, the changed flag is
##     not set, and the count taken is 0, which is what A stored (A handed
##     no request either: a request wakes the device by the CPU's own
##     write, and then the rest would not hold);
##   - the cell lists again: the same;
##   - the mend, the merge and the split (the size rule's walk): the walk
##     A made, on the same particles and lists. A cell that mended nothing
##     held no sliver with a partner, and holds none now. A cell that
##     found no pair finds none. A cell that split nothing either held no
##     particle a clause of the split takes (none above SIZE_MAX_Q, and
##     none above the spawn amount while the cell held fewer than
##     SPLIT_BELOW), and holds none now, its count being what A's walk
##     read, or found the pool without a free slot, and `live` is what it
##     was when A's walk read it, so it finds none again. The tick enters
##     the walk through the split's axis draw alone, which is drawn only
##     for a split that happens;
##   - the compaction: nothing died.
## What is left of the twin's apply is what the CPU does without a
## dispatch: the tick is taken, the event's seven fields go to the
## spigot's words by a write, the wake is written when the event is on,
## and the count of spawn entries taken is 0.
##
## How the CPU knows (rested), from the driver's words alone. applied()
## notes an apply that was dispatched, with the device's count of
## substeps run as the CPU last read it, when that count is still the
## device's (no call of substeps was recorded since the read: in a tick
## the readback's read stands just before the apply). words_read, at
## every later read of the driver's words, takes the rest when the count
## of substeps run is still that count, the wake word is clear and no
## fault was read since the apply:
##   - had A mended, merged or split, its stage set the wake word, which
##     only a substep's turn clears (the count then moved) or an upload
##     (replaced);
##   - had a substep run since A, the count moved;
##   - a fault means that the opening check of a call or of an apply
##     found the CPU's count of the particles below the device's and
##     halted every stage behind it. The read that reports it does not
##     take the rest and drops the candidate, so that no later read
##     takes it either (plan Task 21b's fix round 1; ruling R130). A
##     halted call of substeps ran nothing, and an apply before it would
##     stand as it stood. But an apply that its own opening check halted
##     ran not at all: A is then no apply, the dead slots and the due
##     merges and splits it would have dealt with are still there, and
##     the words read after the fault is cleared look as a fixed point's
##     do (the count where it was, the wake clear). The words cannot
##     tell the two apart, so neither is taken: only a new apply and a
##     read after it give the rest back, at the price of one apply
##     dispatched after a fault.
## A call of substeps that is recorded ends the rest until the words are
## read again (substeps_recorded): the device may run it. A read that
## finds the count where it was restores it, the device having slept
## through the call. A state uploaded or loaded ends it for good, and so
## does a stage or a solve run alone by the harness, which changes the
## state with no turn to count it (replaced, stage_recorded): only a new
## apply and a read after it give the rest back. And a read the device
## failed ends it (lost; ruling R140 of 2026-11-12): what such a read
## brought is taken for nothing, here as everywhere, and the solver runs
## nothing until a state goes up.
##
## So a pool that comes to rest pays for one tick more, the tick whose
## apply was dispatched while its substeps were slept through, and for
## the readback of the tick after it, which brings the words; from then on
## a tick records no dispatch and reads nothing, while the state, the hash
## and the readback stay the twin's, which runs its stages and changes
## nothing.

## Whether the pool is known to rest on an apply's fixed point.
var rested := false
## Whether an apply was dispatched at a count of substeps run the CPU
## knew, and since then nothing uncounted touched the state and no fault
## was read.
var _candidate := false
## The device's count of substeps run at that apply.
var _run_at_apply := 0
## The count of substeps run as last read, and whether it is still the
## device's: no call of substeps was recorded since the read.
var _run_seen := 0
var _run_current := false


func skips(edits: LiquidEdits, spawns: Array[Dictionary]) -> bool:
	## The rule: whether an apply with these edits and spawn requests is not
	## dispatched.
	return rested and edits.size() == 0 and spawns.is_empty()


func applied() -> void:
	## An apply was dispatched: the rest is the next read's to take, and it
	## can only when the count of substeps run at this apply is known.
	_candidate = _run_current
	_run_at_apply = _run_seen
	rested = false


func substeps_recorded() -> void:
	## A call of substeps was recorded: the device may run it, so the rest
	## is not known until the words are read, and the count last read is
	## no longer the device's.
	rested = false
	_run_current = false


func replaced() -> void:
	## A state was uploaded or loaded: it is another state, and nothing is
	## known of it until an apply is dispatched on it.
	rested = false
	_candidate = false


func stage_recorded() -> void:
	## A stage or a solve was run alone (the parity harness's step): the
	## state changed with no turn to count it, or a turn alone counted a
	## substep.
	replaced()
	_run_current = false


func lost() -> void:
	## A read of the device failed (ruling R140 of 2026-11-12; the solver
	## is lost: LiquidGpuSolver's header): nothing is known of the pool's
	## rest any more. The rest is not held, no candidate stands for a later
	## read to confirm and the count last read is no longer taken for the
	## device's, until a state goes up and an apply is dispatched on it.
	## The words of a failed read are never handed to words_read: as zeros
	## they would say "no fault" and "no wake" at a count of 0.
	rested = false
	_candidate = false
	_run_current = false


func words_read(words: PackedInt32Array) -> void:
	## The driver's words were read from the device: the count of substeps
	## run is known again, and the rest holds exactly when an apply stands
	## at this count with the wake clear (the header's paragraph). A fault
	## among the words drops the candidate: the apply it stands on may be
	## the one the fault halted, which never ran.
	_run_seen = LiquidSubstepDriver.substeps_run(words)
	_run_current = true
	if words[LiquidSubstepDriver.D_FAULT] != 0:
		_candidate = false
	rested = _candidate and _run_seen == _run_at_apply and words[LiquidSubstepDriver.D_WOKEN] == 0
