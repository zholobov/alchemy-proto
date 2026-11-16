class_name LiquidSubstepDriver
extends RefCounted
## The CPU's side of the GPU solver's substep driver (liquids design
## 2026-11-02, sections 5, 6.4 and 6.7; exact P5; plan Task 20): what
## LiquidGpuSolver holds on the main thread to drive the substeps it
## records without reading the device, and the layout of the words the
## device holds for the same driver. Pure bookkeeping, no device: the
## solver writes and reads the words this class names.
##
## The twin's driver (LiquidTwinSolver.run_substeps) decides at every
## substep: it is skipped, and the rest of the call with it, when
## `skip_enabled and _asleep and not _woken and not on`; a substep that
## runs sets _asleep from its flag, clears _woken and counts itself. On
## the GPU a call records all of its substeps before any of them runs, so
## the verdict of a substep is known to the device alone and the same
## rule is read in two places:
##   - on the device, within a call. The driver's words are a buffer of
##     the solver's, `driver`, WORDS int32 words: D_ASLEEP and D_WOKEN are
##     the twin's _asleep and _woken, held as such (never read from a
##     word of the state: an uploaded state's changed words may be
##     anything). Every stage of a substep returns at once when the
##     substep is slept through (liquid_grid.glslinc: sleeps, idle), and
##     the substep's last dispatch, the turn (liq_turn.glsl), writes the
##     verdict, clears the wake, turns the flag and counts the substep in
##     D_RUN, or counts it in D_SKIPPED when it was slept through. The
##     words a stage's test reads are written by the turn and by the CPU
##     between calls, never by a stage, so every stage of a substep reads
##     one answer;
##   - on the CPU, across calls (skips_call). A call is not dispatched at
##     all when the CPU knows the solver asleep, not woken and the spigot
##     off. It knows the wake (it sets it, and a call it recorded has
##     consumed it: a recorded call runs a substep, which clears it; the
##     one exception is a call a fault halted, after which the device
##     keeps its wake while the CPU's copy is cleared, harmlessly, since
##     the verdict is then unknown until a read takes both words) and the
##     verdict from the last time it read the words (take_words; the
##     boundary's readback feeds it once a tick, plan Task 21a): a call that was
##     recorded ran substeps whose verdict the CPU has not read, so its
##     verdict is unknown and the next call is recorded, the device
##     deciding. The substeps of a call skipped here are counted here
##     (skipped_here) and added to the device's count.
## An upload sets the device's two words as the twin's driver has them
## (take_state, upload_words): a fresh twin is awake and not woken.
##
## The live count (design 5: "the CPU knows the live count from the
## readback"; the review of Task 18's M2). A dispatch over the particles
## covers the slots the CPU counts, so a count that is too small would
## leave particles out. The spigot appends on the device, inside the
## substeps; the CPU follows it by the twin's own law (spawned,
## lives_of_call: the spigot's rate and carry are words the CPU gave the
## device, and a spigot that is on runs every substep), so its count is
## the device's after every call without a readback. Should the two part
## all the same (a word written behind the solver's back), the device
## does not run on: the call's opening check (liq_turn.glsl, part 0) sets
## D_FAULT when the device holds more particles than the call's
## dispatches cover, the spigot's stage appends nothing it is not covered
## for and leaves MARK_REFUSED in D_SPIGOT_MARK, which the turn makes a
## fault, and every stage of every substep returns at once while D_FAULT
## is set. And the other way round (ruling R112 of 2026-11-11): the
## spigot's stage leaves MARK_RAN whenever it ran with the device's
## spigot on, and a substep that ran with the device's spigot on and no
## mark, its dispatches holding no spigot stage because the CPU's copy of
## `on` was off, is made a fault by its turn too (FAULT_UNRECORDED): a
## spawn the CPU did not record is as loud as one it could not cover. The
## fault is the CPU's to read (take_words returns it in words) and to
## clear: the solver clears it on the device once it has reported it, and
## an upload clears it.
##
## The fault's line (halted_line; ruling R140 of 2026-11-12). The error
## that reports a fault says what was halted and by which figures. The
## fault of the live count is an opening check's: the count its dispatches
## were sized by was below the device's. Several checks may be recorded
## between two reads of the words (a tick's apply and its calls), and the
## device keeps a bit, not the check: the driver keeps the first opening
## check recorded since the device's fault word was last known clear
## (opening_recorded; clear at an upload and at every read of the words,
## which reports and clears a fault it finds: checks_clean), the count it
## was recorded with and what it opened, a call of substeps, an apply or
## a stage run alone. That is the check the fault is the mark of whenever
## the count was short when it was recorded, since a check that fails
## halts every stage behind it and the checks behind it then compare a
## count that is no longer the device's to move: a tick's apply halted by
## its own check is named as that apply, with the count it compared, and
## not as the tick's last call with the cover the apply left (until this
## ruling the line named the solver's count at the read, a cover after an
## apply, as "the solver counted", and said "the substeps were halted" of
## an apply). And a count that goes short between two checks of one span
## (an apply that ran and left more particles than its cover, a word
## written behind the solver's back) is named by the check that failed
## (ruling R154 (5) of 2026-11-15): nothing runs from the fault on, so
## the device's count read with the fault is the count the failing check
## met, and that check is one whose count is under it: a check whose
## count is not under it passed. So the driver keeps every check of the
## span in its order (span_opened, span_live), and failed_check picks
## the first whose count is under the device's. Where several are, the
## counts alone do not tell them apart (an apply recorded at 100 with
## the device at 150 before it, or an apply that ran and left 150 over
## its cover of 140: the same record, the same count), and one more
## fact does when the read brings it: the count's word of the readback
## buffer's header, which a dispatched apply writes as not taken and
## its spawn stage stores a count over. A count there says that the
## span's last apply ran, so its check and every check before it
## passed, and the search starts behind it (`apply_ran`: the readback's
## read brings the word; a read of the driver's words alone does not,
## and names the first). With the device's count not read, or when no
## check searched is under it, the line names the span's first. The two
## faults a substep's turn makes are named as the substeps' own, with
## the solver's count as it stands at the read, said as a cover while
## it is one.
##
## The boundary's apply (plan Task 21b; ruling R120 (2)). An apply moves
## the device's live count four times, by what its stages find: the two
## compactions lower it, the spawns the pool takes and the splits raise
## it. The CPU does not follow them: after an apply it holds a cover, a
## count never below the device's (cover; LiquidApplyLayout.covers gives
## it), and knows that it does (live_is_cover). The dispatches of the
## substeps that follow are sized by it, each stage ranging itself by the
## device's own count, the spigot's law moves it on as it moves a count,
## and the next read of the count (take_live: the readback's; take_scalars
## and take_state) makes it the device's again. The apply's merge and
## split wake the device by a word of their own stage's, so an apply that
## was dispatched leaves the verdict unknown here (apply_recorded), as a
## recorded call does: the next call is recorded, the device deciding.
## And the apply hands the spigot's event: the two words of it the spawn
## law reads, `on` and the rate, are set here in the same breath as the
## device's (take_event; the re-review of Task 20's third observation: a
## copy that said off over a device that says on would skip the call that
## makes the fault loud).

## The words of the device's driver buffer.
const WORDS := 8
const D_ASLEEP := 0
const D_WOKEN := 1
const D_FAULT := 2
const D_SPIGOT_MARK := 3
const D_RUN_LO := 4
const D_RUN_HI := 5
const D_SKIPPED_LO := 6
const D_SKIPPED_HI := 7
## The spigot's mark of a substep (D_SPIGOT_MARK): its stage ran with the
## device's spigot on, or it refused a spawn the dispatches did not
## cover. The turn reads it and clears it, so within a call it is 0 while
## the stage has not run in the substep. The stage run alone by the
## harness (LiquidGpuSolver.run_stage) has no turn behind it and leaves
## its mark until the next turn, upload or read of a fault (Task 20's fix
## round 2, the re-review's M8).
const MARK_RAN := 1
const MARK_REFUSED := 2
## The fault's bits: the device held more particles than the dispatches
## of a call covered; the spigot would have appended more than they did;
## a substep ran with the device's spigot on and no spigot stage among
## its dispatches.
const FAULT_LIVE := 1
const FAULT_SPAWN := 2
const FAULT_UNRECORDED := 4
## What an opening check that was recorded opened (opening_recorded): a
## call of substeps, the boundary's apply, or nothing but itself, the
## stage run alone by the harness; OPENED_NOTHING while no check was
## recorded since the device's fault word was last known clear. And what
## the fault's line calls each (halted_line).
const OPENED_NOTHING := 0
const OPENED_CALL := 1
const OPENED_APPLY := 2
const OPENED_ALONE := 3
const OPENED_NAMES: PackedStringArray = ["a dispatch", "a call of substeps", "an apply", "an opening check run alone"]

## The CPU's copy of the live count: the slots the particle dispatches
## cover. After an apply it is a cover, never below the device's count,
## until a read takes the count (live_is_cover).
var live := 0
var live_is_cover := false
## The CPU's copy of the spigot's on, rate and carry, the three words the
## spawn count follows from.
var spigot_on := false
var spigot_rate := 0
var spigot_carry := 0
## The twin's _woken as the CPU knows it: the CPU sets it, and a recorded
## call is taken to have run a substep and cleared it (the one exception,
## a call a fault halted, is the header's: the verdict is then unknown
## until a read takes both words).
var woken := false
## The twin's _asleep as the CPU last read it, and whether that is still
## the device's: false after a call was recorded.
var asleep := false
var asleep_known := true
## The substeps of the calls the CPU skipped without a dispatch.
var skipped_here := 0
## The first opening check recorded since the device's fault word was
## last known clear (the header's last paragraph): what it opened
## (OPENED_NOTHING while none was recorded) and the count it was recorded
## with, the slots its dispatches cover.
var opened := OPENED_NOTHING
var opened_live := 0
## Every opening check recorded since the device's fault word was last
## known clear, in the order recorded (the header's paragraph on the
## fault's line): what each opened and the count it was recorded with.
## The first is (opened, opened_live). A span is a tick's apply and its
## calls, seven checks, between two reads of the words.
var span_opened := PackedInt32Array()
var span_live := PackedInt32Array()


static func spawned(rate: int, carry: int) -> PackedInt32Array:
	## What one substep of a spigot that is on appends and the carry it
	## leaves, [count, carry], by LiqSpigot.run's law: total = rate + carry,
	## amount = total / SUBSTEPS_PER_TICK, the carry total - amount *
	## SUBSTEPS_PER_TICK, and amount / SPAWN_AMOUNT_Q particles of the spawn
	## amount with one more for a remainder. driver_spawn_law_matches_twin
	## holds it to the twin's stage at every carry.
	var total := rate + carry
	var amount := total / LiquidConstants.SUBSTEPS_PER_TICK
	var full := amount / LiquidConstants.SPAWN_AMOUNT_Q
	var count := full + (1 if amount - full * LiquidConstants.SPAWN_AMOUNT_Q > 0 else 0)
	return PackedInt32Array([count, total - amount * LiquidConstants.SUBSTEPS_PER_TICK])


func take_state(s: LiquidState, p_asleep: bool, p_woken: bool) -> void:
	## The driver after an upload of s whose twin's driver is asleep or not
	## and woken or not: the live count and the spigot's three words are
	## the state's, the verdict and the wake the ones given, known; and no
	## opening check stands recorded, the upload having cleared the
	## device's fault word (checks_clean).
	live = s.live
	live_is_cover = false
	spigot_on = s.spigot["on"]
	spigot_rate = s.spigot["rate_q"]
	spigot_carry = s.spigot["carry"]
	asleep = p_asleep
	asleep_known = true
	woken = p_woken
	checks_clean()


func take_scalars(p_live: int, p_on: bool, p_rate: int, p_carry: int) -> void:
	## The live count and the spigot's three words as read back from the
	## device's scalars: the count is the device's, no cover.
	live = p_live
	live_is_cover = false
	spigot_on = p_on
	spigot_rate = p_rate
	spigot_carry = p_carry


func cover(slots: int) -> void:
	## The live count after an apply: `slots`, a count never below the
	## device's, held as a cover until a read takes the device's.
	live = slots
	live_is_cover = true


func take_live(count: int) -> void:
	## The live count as a read brought it (the readback's): the device's,
	## no cover.
	live = count
	live_is_cover = false


func take_event(on: bool, rate: int) -> void:
	## The spigot's `on` and rate as the apply's event sets them on the
	## device, the two words of an event the spawn law reads; the carry is
	## the solver's own and stays.
	spigot_on = on
	spigot_rate = rate


func apply_recorded() -> void:
	## The driver after an apply was dispatched, or a stage of the apply
	## run alone (LiquidGpuApply.run and run_stage): its merge or its split
	## may have woken the device, so the verdict is the device's alone
	## until its words are read; the wake stays as the CPU set it.
	asleep_known = false


func wake() -> void:
	## The twin's _woken = true: the next substep runs whatever the verdict.
	woken = true


func take_verdict(p_asleep: bool) -> void:
	## The verdict as just read from the device.
	asleep = p_asleep
	asleep_known = true


func skips_call(skip_enabled: bool) -> bool:
	## Whether a call is skipped without a dispatch: the twin's test, on a
	## verdict the CPU knows. `skip_enabled` is the twin's test switch of
	## P5, the solver's (false runs every substep whatever the verdict).
	return skip_enabled and asleep_known and asleep and not woken and not spigot_on


func skip_call(count: int) -> void:
	## Counts the substeps of a call that was skipped without a dispatch.
	skipped_here += count


func lives_of_call(count: int) -> PackedInt32Array:
	## The live count after the spawn of each of the `count` substeps of a
	## call, each the slots that substep's particle dispatches cover: the
	## count as it stands with the spigot off, and with it on the count
	## grown by the law (spawned) from the rate and the carry as they
	## stand. Nothing of the driver changes: call_recorded does that.
	return _stepped(count).slice(0, count)


func _stepped(count: int) -> PackedInt32Array:
	## The law stepped through `count` substeps from the driver as it
	## stands, the one place it is stepped: the live count after each
	## substep's spawn, then, as the last entry, the carry the last
	## substep leaves. lives_of_call reads the counts and spawn_recorded
	## commits the last count and the carry.
	var stepped := PackedInt32Array()
	var at := live
	var carry := spigot_carry
	for _k in range(count):
		if spigot_on:
			var step := spawned(spigot_rate, carry)
			at += step[0]
			carry = step[1]
		stepped.append(at)
	stepped.append(carry)
	return stepped


func call_recorded(count: int) -> void:
	## The driver after a call of `count` substeps was recorded: the live
	## count and the carry moved on by the law (spawn_recorded), the wake
	## consumed and the verdict unknown until the words are read
	## (turn_recorded).
	spawn_recorded(count)
	turn_recorded()


func spawn_recorded(count: int) -> void:
	## The live count and the carry after the spigot's stage of `count`
	## substeps was recorded: moved on by the law (_stepped) while the
	## spigot is on, as they stand while it is off; nothing for a count of
	## 0.
	if count <= 0:
		return
	var stepped := _stepped(count)
	live = stepped[count - 1]
	spigot_carry = stepped[count]


func turn_recorded() -> void:
	## The driver after a substep's turn was recorded: the wake is consumed
	## (a woken solver's next substep runs, and a substep that runs clears
	## the wake) and the verdict is the device's alone until its words are
	## read.
	woken = false
	asleep_known = false


func upload_words() -> PackedInt32Array:
	## The first four words of the device's driver buffer as an upload
	## writes them: the verdict, the wake, no fault, no mark of the
	## spigot's. The counters after them count since setup and stay.
	return PackedInt32Array([1 if asleep else 0, 1 if woken else 0, 0, 0])


func take_words(words: PackedInt32Array) -> String:
	## Takes the device's driver words as read back: the verdict and the
	## wake become the driver's, known. Returns "" when the device holds no
	## fault, else the fault in words, its sentences joined by "; "
	## (fault_text).
	take_verdict(words[D_ASLEEP] != 0)
	woken = words[D_WOKEN] != 0
	return fault_text(words[D_FAULT])


static func fault_text(fault: int) -> String:
	## The fault word in words, a sentence a bit, joined by "; "; "" for no
	## fault.
	var faults := PackedStringArray()
	if fault & FAULT_LIVE != 0:
		faults.append("the device holds more particles than the dispatches covered")
	if fault & FAULT_SPAWN != 0:
		faults.append("the spigot would have appended more particles than the dispatches covered")
	if fault & FAULT_UNRECORDED != 0:
		faults.append("the device's spigot is on and the substep's dispatches held no spigot stage")
	return "; ".join(faults)


func opening_recorded(count: int, what: int) -> void:
	## An opening check was recorded for `count` particle slots, opening
	## `what` (OPENED_CALL, OPENED_APPLY or OPENED_ALONE): kept when it is
	## the first since the device's fault word was last known clear (the
	## header's last paragraph), else the first stands; and kept in the
	## span's record either way (failed_check).
	if opened == OPENED_NOTHING:
		opened = what
		opened_live = count
	span_opened.append(what)
	span_live.append(count)


func checks_clean() -> void:
	## The device's fault word is known clear: an upload cleared it, or the
	## driver's words were read (a fault among them is reported and cleared
	## by that read). The next opening check recorded is the first a fault
	## of the live count can be the mark of, and the span's record starts
	## empty.
	opened = OPENED_NOTHING
	opened_live = 0
	span_opened = PackedInt32Array()
	span_live = PackedInt32Array()


func failed_check(device_live: int, apply_ran: bool) -> PackedInt32Array:
	## [what it opened, the count it was recorded with] of the opening
	## check a fault of the live count is the mark of (the header's
	## paragraph on the fault's line): the first check of the span whose
	## count is under `device_live`, the device's count as the read behind
	## the fault brought it, searched from the span's first check or,
	## with `apply_ran` (the read brought a count the span's last apply
	## stored: that apply ran), from the check behind the span's last
	## apply; the span's first check (opened, opened_live) when the
	## device's count was not read (below 0) or no check searched is
	## under it.
	var from := 0
	if apply_ran:
		for k in range(span_opened.size()):
			if span_opened[k] == OPENED_APPLY:
				from = k + 1
	if device_live >= 0:
		for k in range(from, span_live.size()):
			if span_live[k] < device_live:
				return PackedInt32Array([span_opened[k], span_live[k]])
	return PackedInt32Array([opened, opened_live])


static func halted_line(fault: int, what: int, covered: int, counted: int, counted_is_cover: bool, device_live: int) -> String:
	## The error line of the fault word `fault` read from the device (the
	## header's last paragraph): what was halted, the fault in words
	## (fault_text) and the figures it is about, then that no stage ran
	## from the fault on. `what` and `covered` are the opening check that
	## failed (failed_check);
	## `counted` is the solver's count as it stands at the read and
	## `counted_is_cover` whether that is a cover; `device_live` is the
	## device's count as the scalars read for the fault brought it, below 0
	## when that read failed. A fault of the live count alone is the
	## opening check's: "<what> was halted", with the count the check
	## covered. A fault a substep's turn made, alone or with the other, is
	## the substeps': "the substeps were halted", with the solver's count,
	## said as a cover when it is one.
	var device := "the device's count was not read" if device_live < 0 else "the device holds %d" % device_live
	if fault & (FAULT_SPAWN | FAULT_UNRECORDED) != 0:
		return "LiquidGpuSolver: the substeps were halted: %s (the solver %s %d particles, %s); no stage ran from the fault on" % [
			fault_text(fault), "covers" if counted_is_cover else "counts", counted, device]
	return "LiquidGpuSolver: %s was halted: %s (its opening check covered %d particles, %s); no stage ran from the fault on" % [
		OPENED_NAMES[what], fault_text(fault), covered, device]


static func substeps_run(words: PackedInt32Array) -> int:
	## The substeps the device ran since setup: the counter's two words
	## joined.
	return LiquidMath.to_i64(words[D_RUN_HI], words[D_RUN_LO])


func substeps_skipped(words: PackedInt32Array) -> int:
	## The substeps skipped since setup: those the device slept through,
	## the counter's two words joined, and those of the calls the CPU did
	## not dispatch.
	return LiquidMath.to_i64(words[D_SKIPPED_HI], words[D_SKIPPED_LO]) + skipped_here
