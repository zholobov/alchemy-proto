class_name LiquidGpuSolver
extends LiquidSolver
## The GPU solver (liquids design 2026-11-02, sections 3, 4, 6.1, 6.4,
## 6.7, 7.2, 7.3, 8 and 13; exact S1 to S6, P5, T8; plan Tasks 17 to 21b):
## LiquidSolver over a local RenderingDevice. It is two files since plan
## Task 21a (ruling R106; the seam the review of Task 20 named, the device
## against what is run on it), and the boundary's apply is a third since
## Task 21b (LiquidGpuApply, ruling R120: what an apply checks, packs,
## writes and records). The frame, LiquidGpuFrame, is the device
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
## spigot's stage and the substep's driver; Task 21a: the boundary's
## readback; Task 21b: the boundary's apply) are integer GLSL compute
## shaders, each bit-equal to its twin class.
##
## The device. setup sets the frame up (LiquidGpuFrame.setup makes the
## device). A run without one, headless or on a machine with no GPU,
## leaves the solver unavailable: available() is false and every method
## is a no-op that returns the neutral value (no state, no readback, 0,
## an empty save), for the sandbox to report (plan Task 23). The shape and
## the push constant block are the frame's either way.
##
## The substance table (rulings R65, R109 and R135 of 2026-11-12). setup
## asks LiquidTableRange before the frame is set up, as the twin's setup
## does: a table that holds a substance the arithmetic of a liquid
## portion cannot carry (a carried substance of density 0 or less, with
## which the device stored a buoyancy quotient of its own; a portion at
## the bound that would not weigh inside a word; a density-capacity
## product at or past 2^42, at which the device's fine thermal mass
## wraps) is refused with an error that names the substance and the
## figure; and so is a table whose carried substances are of more than
## LiquidConstants.SETTLE_CLASSES distinct settle classes, by the twin's
## one line for the table (settling amendment 3's N17: a pair's thread of
## liq_settle_plan holds SETTLE_CLASSES classes; LiquidTableRange.
## class_fault, asked through LiquidTableRange.fault with the rows'). The
## solver is then unavailable: no device is made and no table
## goes up, table_fault says why, and each of its methods that would run
## or read the state is an error that names the method and the fault and
## does nothing, as the twin's is (_not_set_up; ruling R140 of
## 2026-11-12: until it they were the silent no-ops of a solver without
## a device, the hash a silent 0); its counters read 0. It never runs
## with a table it refused by setup.
## A state written up afterwards (upload_state) carries its own three
## substance columns to the device and is not asked the check: that road
## is the test harness's (the parity suites lay states by it), and no
## production caller hands a solver a table by it (a load reads back
## what the device already holds).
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
## stays what it was. And a state the device itself holds can be out of
## range where no upload put it: scalars read back that name more
## particles or longer lists than the buffers hold (LiquidGpuFrame.
## read_state hands out no state of them). That read was the device's
## answer and is no loss, and the solver keeps what it said
## (_scalars_fault) until a state goes up: no stage runs on such a
## device either. Both faults are reasons the solver cannot be used
## (unusable; ruling R154 (5) of 2026-11-15): a readback that cannot be
## built on a state out of range is then no tick's to wait for, and the
## substeps of a tick that did not run do not run (CellTick.run_tick
## stops at unusable(), and run_substeps refuses here).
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
## turn, the opening check), two parts of the cell lists the harness
## tells apart, liq_cell_scatter and liq_cell_sort, and the settle stage's
## (stage 14b, the flat law's: settling amendment 3's Tasks F8 and F9):
## liq_settle_plan_<phase> and liq_settle_apply_<phase>, a phase's plan
## and its apply alone, liq_settle_flat_<phase>, a phase whole with its
## cell lists, and liq_settle_flat, the stage whole. A stage run alone
## never sleeps (its block's skip_enabled is 0): the harness judges a
## stage on the state it uploaded; a fault the device holds halts it all
## the same, as it halts every stage. run_jacobi(iterations), for
## the harness too, runs the pressure solve at a count of sweeps of the
## caller's, as the twin's LiqJacobi.run(s, iterations) takes its own.
## run_substeps(first, count) is the twin's (LiquidTwinSolver.
## run_substeps; design 6.4, exact P5; plan Task 20). It records the
## call's opening check and then, for each of the `count` substeps, the
## dispatches of a substep (LiquidDispatchPlan.substep_rows: the spigot's
## stage when the spigot is on, stages 1 to 15 with the settle stage
## 14b, the turn), and submits them once: one submit a call, whatever
## the count, and no wait. The twin decides at each substep whether it
## is skipped; here the call is recorded before any substep runs, so the
## rule is read in two places, which LiquidSubstepDriver's header sets
## out: on the device every stage of a substep returns at once when the
## driver's words say the substep is slept through, and the turn counts
## it as skipped, so the rest of a call is skipped as the twin skips it;
## and on the CPU a call is not dispatched at all when the solver is
## known to be asleep, not woken and the spigot off. What the CPU knows
## of the verdict it has from the last time it read the driver's words
## (the boundary's readback, which brings them with everything else it
## reads; read_verdict for the harness); a call it recorded leaves the
## verdict unknown, and the next call is recorded again, the device
## deciding. The words therefore equal the twin's for any call pattern,
## one call of twelve, six of two or twelve of one, whether or not the
## verdict is read between them. skip_enabled is the twin's test switch
## of that name. substeps_run and substeps_skipped read the device's two
## counters (and wait for it), the second adding the substeps of the
## calls the CPU did not dispatch; nothing on the per-frame path reads
## the device. dispatches_recorded counts the dispatches recorded since
## setup, on the CPU: what a call costs the device in dispatches, and
## the proof that a call the CPU skipped cost none.
##
## The live count (LiquidSubstepDriver's header; the review of Task 18's
## M2). The particle dispatches cover the slots the CPU counts. The spigot
## appends on the device, and the CPU follows it by the twin's own law, so
## its count is the device's after every call with no readback. A call
## whose spawns would pass the capacity is refused before anything is
## recorded, with an error, and runs nothing: the loud net under the
## pool's law (ruling R108: the tick cuts the spigot's rate to the pool's
## room, so a law-abiding tick never reaches it). And should the device
## ever hold more particles than a call's dispatches cover, no stage of
## that call runs: the opening check sets a fault that every stage reads
## first, and the next read of the driver's words reports it as an error,
## takes the device's count and clears it. The same read reports the two
## faults of the spigot: a spawn its stage refused because the dispatches
## did not cover it, and a substep that ran with the device's spigot on
## and no spigot stage among its dispatches (ruling R112: the solver's
## copy of the spigot's `on` was off), each made a fault by that substep's
## turn.
##
## The wait for the device is the frame's (LiquidGpuFrame's gate): its
## three doors, a write, a read and a dispatch recorded, each take the
## wait first when a submit is out, and this class has no other way to
## the device (plan Task 20, the review of Task 18's M9, closed by the
## cut: no method here holds a device to call).
##
## A read the device fails (ruling R140 of 2026-11-12; the safety item's
## part 2). The frame believes no read by its size: every read must bring
## the word chosen for it (LiquidGpuFrame's seal), and one that does not
## comes back empty, with one error line that names the method here that
## made it, the buffer, the word chosen and the word found. Until this
## ruling such a read was taken as the buffer's words: zeros said no
## particle, awake, no fault and not whole, the slow road then read a
## state of zeros and wrote it back, and the liquid was gone with no line
## logged (reproduced: tests/perf/liquids/REPORT.md, "A device that fails
## a wait"). Now nothing is taken from a failed read: no live count, no
## verdict, no wake, no "no fault", no rest, no readback to hold; no
## fault is cleared on the device and no state written back to it. The
## solver is then lost (lost: the failed read's text and the method;
## _lose), and stays lost until a whole state goes up (upload_state,
## load). While it is, apply, run_substeps, readback, run_stage,
## run_jacobi, run_boundary_stage, set_obstacles, live_count, state_hash,
## save and the three reads that take the driver's words (read_verdict,
## substeps_run, substeps_skipped) record nothing and read nothing and
## return the neutral value, each with one error line since the loss
## (_refuses_lost: a lost solver is asked every frame, and the lines
## behind a method's first would say nothing new); what the CPU held of
## the device, the readback held and the apply's rest, is dropped at the
## loss. A lost solver saves nothing and hashes nothing (rulings R153 (2)
## and R154 (3)): its state is not persisted as if it were whole (what a
## save made then lacks stands in the readback buffer alone, the flows
## of the tick whose read failed), and a save's read of that buffer's
## header ended the frame's wait for the lost build. What it still
## allows: lost, unusable and table_fault, which touch nothing; an
## upload and a load, which end the loss; cleanup; and the parity
## harness's download_state and driver_words, which read and take
## nothing into the solver: they say what the device holds once it
## answers again, each read believed by its own word, and a load goes
## through the first. None of them reads the readback buffer or stamps
## its header, and none but an upload, which ends the wait with the loss,
## moves the word the frame awaits: a read stages nothing (ruling R154
## (1): its word is stamped by a dispatch of the frame's own), so
## whatever a lost solver is asked, the device is left as the failed
## read left it. The tick does not run on a lost solver and changes
## nothing (CellTick.run_tick). A retry is not built: the build of a
## readback whose read failed stays awaited by the frame, so a read of
## the buffer once the device is back would tell it from one that never
## ran (the record: the readback built behind a failed wait was whole in
## its buffer), but nothing here reads it late.
##
## No write behind a wait that gave up (ruling R154 (2); LiquidGpuFrame's
## header has the mechanism). The engine keeps a write's bytes on a
## staging block until the device copies them, and reuses the block from
## its first byte once a wait returns, given up or not: a write staged
## behind a wait that gave up lies on the bytes of a write the device has
## yet to take. The frame takes a wait of half a second or more as in
## doubt and then asks a proof, stamped reads that stage nothing, before
## it stages anything. Every method here that writes asks it once,
## behind the gate's wait and before its first write (_proved: apply,
## run_boundary_stage, set_obstacles and the fault's clearing in
## _take_driver_words; the slow road's write-back through the frame's
## door for a state written back, LiquidGpuFrame.write_state), and no
## wait stands between that and the method's writes; an apply's later
## batch of edits, written behind a submit of its own, asks again
## (LiquidGpuApply). A proof that fails stages nothing, is one error
## line and loses the solver in that method. The one write that asks no
## proof is an upload's (upload_state, and a load's, which is one): it
## is the road out of a loss, and it rewrites every word a write still
## waiting for the device could have left spoiled. By the buffers the
## CPU writes: the state's arrays (the particles, the lists, the mask
## and the rest: the slow road's write-back, set_obstacles' mask, an
## upload before) and the scalars (an apply's event) go up whole; the
## driver's first four words (the wake, the fault's clearing) are the
## upload's own four; the count's word of the readback buffer (an
## apply's not-taken word, a load's count) is written again, as the CPU
## last wrote it, when a write to it is not known taken (_count_word;
## LiquidGpuFrame.waits_on); and the edits' and the spawns' buffers are
## written by every apply before a stage of it reads them, as far as
## that stage reads. What the list does not cover is an upload staged
## while an earlier upload still waits: an upload asks no proof, so its
## bytes can lie on those of one the device has yet to take. The device
## then takes the earlier one as the later one's bytes, and what was
## recorded between the two (a call of substeps writes nothing and asks
## no proof) runs on those words, which no range check has seen as a
## state, before the later upload replaces them. No road under src leads
## there: an upload is setup's, on a device just made, or a load's, and a
## load reads the whole state back first, each read by its own word,
## which the device can only answer once it has taken what was staged to
## those buffers. A bare upload_state behind a device that is out is a
## harness's.
##
## The readback (design 3 step 1, 6.4, 7.2 and 10.3; rulings R9, R29, R31,
## R88 and R108; plan Task 21a). readback() is the twin's
## (LiquidTwinSolver.readback), field for field. It records the eight
## dispatches of LiquidDispatchPlan.readback_rows, the twin's LiqMerge and
## LiquidState.clear_escaped as four stage files (the scatter with its two
## solute claims, the compaction, the velocity field, the escaped list
## with the header), submits them once and reads one buffer with one call
## after one wait (LiquidGpuFrame.read_bytes of the `readback` buffer;
## R88): the stages pack into it everything a BridgeReadback holds, in the
## columns LiquidReadbackLayout names, with the eight words of the substep
## driver in its header, and clear the escaped and the spigot sums they
## copied (R9), so no second wait is taken. The driver's words are taken
## as _sync takes them: the CPU knows the verdict after a readback, so a
## pool asleep is not dispatched in the tick that follows, and a fault the
## device holds is reported. The slots, the velocity field and the escaped
## list are slices of the bytes read (LiquidReadbackLayout.unpack: no pass
## over the words on the CPU, with one exception); the overflow list,
## which the device's threads fill in the order they reserve its entries,
## is put in the twin's order by the key each entry carries: that sort is
## the exception, a pass in GDScript over the list's entries, which are
## none in a pool no cell of which logs an error. The lists have room for
## one entry a cell. A readback whose lists hold more, or whose particle
## dispatches covered fewer slots than the device holds, is not whole: the
## stages then clear nothing, and the solver reads the state back, runs
## the twin's merge over it, clears the sums and writes the state back
## (the slow road: exact by construction, the twin's own code). A count
## the solver held too small is an error there, as it is for a call; a
## count held above the device's, a cover, costs nothing, and the readback
## brings the solver's count down to the device's (design 5: the CPU knows
## the live count from the readback). A boundary stage does not ask
## idle(): the readback runs whatever the verdict, and a fault does not
## halt it, since the readback is what reports the fault.
##
## The held readback (R31; LiquidReadbackHold). The twin hands the
## readback it holds back, its flows emptied and its live count refreshed,
## when nothing can have changed the merge since it was built, and counts
## no readback. Here the same rule is read twice. Before the device is
## touched: when the solver knows itself asleep, not woken, the spigot
## off, with no edit applied and no call recorded since the held readback
## was built, it is handed back with no dispatch and no read, so an asleep
## solver costs the boundary nothing. And after the read, on the driver's
## words the buffer brought: when the device's count of substeps run is
## the count it had when the held readback was built and the words say
## asleep and not woken, the twin would have held, and the held one is
## handed back and none counted. The stages then ran on a state no counted
## substep changed, and they cleared sums that were clear: only a substep
## the turn counts makes sums, the escaped ones in its stage 15 and the
## spigot's in its spigot stage. A stage that makes sums, run alone by the
## harness (liq_surface, liq_spigot), is no counted substep: its sums
## would be cleared on the device and kept by the twin, which held, so the
## harness reads back after such a stage only where it builds. The read
## that held also clears the hold's mark of a recorded call
## (LiquidReadbackHold.read_held), so the readbacks after it cost nothing
## again, and a live count the solver held below the device's is taken,
## with its error, before the held readback is handed back. readbacks_run
## counts the readbacks built, the twin's count. What an apply leaves for
## the next readback (LiquidReadbackHold.applied): the edit mark when it
## carried an edit (R29; a merge or a split is the device's to say, by the
## wake word its stage sets, which the readback's read brings), the mark
## of a recorded call when it was dispatched, and the count of spawn
## entries it took (R108), 0 for an apply that handed none and else the
## word the apply's spawn stage stores in the buffer's header, which the
## readback's read brings, for a readback it builds and for one it hands
## back alike. An upload replaces the state and so marks an edit, and a
## load drops the held readback as the twin's does. The count of spawn
## entries taken is in the save (R108): save reads the device's word and
## load writes it.
##
## The apply (design 3 step 4, 6.4, 7.3; rulings R29, R108, R120 and R154;
## plan Task 21b). apply(edits, spawns, spigot, tick_index) is the twin's
## (LiquidTwinSolver.apply), array for array: the edits, the compaction,
## the spawns, the merge and split, the compaction, the spigot's event,
## the tick and the wake. LiquidGpuApply's header sets out what goes up
## and what is recorded; here stand what the solver itself decides. An
## apply whose edits, spawn requests or event fail their range check
## (LiquidApplyLayout: what the twin's asserts refuse) is an error and
## applies nothing. A fault a call left on the device is read, reported
## and cleared before the apply records anything, by a read of the
## driver's words taken whenever a call was recorded since the last one
## (in a tick the readback has read them, so the tick's path pays no
## read); the fault the apply's own opening check makes halts every stage
## of that apply, which then runs not at all, and is reported at the next
## read. The live count after an apply is the device's to know: the
## solver holds a cover (LiquidSubstepDriver.cover), the readback brings
## the count, and live_count() reads it when asked while only a cover is
## held. And an apply that hands no edit and no spawn request to a pool
## at rest is not dispatched (LiquidApplyRest: the rule and its proof),
## so a pool at rest costs a tick no dispatch and no read.
## run_boundary_stage(name, edits, spawns) runs one stage of the apply
## alone, for the parity harness.
##
## set_obstacles uploads the mask when it differs from the one the device
## holds and wakes the solver then (design 6.4, 6.8: the twin's rule; the
## same mask again writes nothing and wakes nothing). The solver keeps a
## copy of the mask it uploaded, so the comparison reads nothing back.
##
## The liquid layer (liquids design 7.6; plan Task 23b), two calls.
## prepare_layer records the layer's six dispatches
## (LiquidDispatchPlan.layer_rows: the merge's scatter and compaction on
## their layer sets, which pack the slots into the frame's LAYER_MERGE and
## leave the merge's scratch as a readback's merge of the same state
## leaves it, the twin's prepare too; then liq_layer, which writes the
## frame's LAYER) behind what was recorded last, and reads nothing. A
## solver that has prepared a layer once leaves the submit of each later
## call of substeps open, and prepare_layer closes it
## (LiquidGpuFrame.submit_recorded): the layer goes to the device in the
## same submit as the substeps it follows, so no wait is taken between
## them (a dispatch recorded behind a submit that is out waits for it: the
## gate), and the device has a frame to make it. An open list always has
## a door that closes it: the prepare, the head of the next call of
## substeps, settle, cleanup (on a solver that is not lost), and any
## method that submits or reads. device_submits counts the submits. layer_bytes reads LAYER
## once, behind the gate's wait, the first time it is asked after a
## prepare, and hands the same bytes again, with no read, until the next
## prepare. A prepare is skipped, false and no dispatch, when the layer
## last prepared is still the state's: no dispatch was recorded since its
## own and no state went up (a pool at rest, which the CPU knows, records
## nothing: its layer is the one already drawn). Empty from layer_bytes
## before any prepare since setup and since a state went up (an upload, a
## load), and from a solver that is lost or holds a state out of the
## stages' range, with no read and no error line of its own (prepare_layer
## refuses as a stage does: one line a method since a loss). A read that
## fails loses the solver, as every read does. Nothing here clears a
## flow: the escaped list's stage, which copies and clears the sums, is a
## readback's alone, and no layer dispatch writes the readback buffer.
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
## the spigot off and with it on, of a call's opening check and of the
## boundary's readback.
var _substep_rows: Array[Array] = []
var _substep_rows_on: Array[Array] = []
var _open_rows: Array[Array] = []
var _readback_rows: Array[Array] = []
## The layer's dispatches (LiquidDispatchPlan.layer_rows), the bytes of
## the layer last read, whether the layer last prepared waits for its
## read, the count of dispatches recorded when it was prepared (-1: none
## stands since setup or since a state went up), and whether a caller
## prepares layers behind its substeps (the header's paragraph).
var _layer_rows: Array[Array] = []
var _layer := PackedByteArray()
var _layer_unread := false
var _layer_mark := -1
var _layer_follows := false
## The CPU's side of the substep driver: the live count, the spigot's
## three words, the wake and the verdict as last read.
var _drv := LiquidSubstepDriver.new()
## The readback held and what decides whether it is handed back (the
## twin's _held, _edited and _ran_since_readback; ruling R31).
var _hold := LiquidReadbackHold.new()
## The boundary's apply: what it checks, packs, writes and records, and
## what the CPU knows of whether one would change the state (ruling R120).
var _apply := LiquidGpuApply.new()
## The obstacle mask the device holds, as last uploaded.
var _mask := PackedInt32Array()
## The tick index the last apply or the last load set: the spigot's
## spread draws, the spawns' and the split's are keyed by it (design 6.7;
## ruling R30), so the save carries it.
var _tick := 0
## The fault LiquidStateRange found in the state last uploaded, "" when it
## is in range: while there is one no stage runs.
var _range_fault := ""
## Why the last setup refused its substance table (LiquidTableRange.fault),
## "" when it took it and before any setup.
var _table_fault := ""
## The readbacks that took the slow road since setup (readbacks_slow).
var _slow := 0
## What a read of the device's scalars found out of range (LiquidGpuFrame.
## out_of_range: more particles or longer lists than the buffers hold),
## "" when no read found any since a state last went up: while there is
## one no stage runs.
var _scalars_fault := ""
## The word the CPU last wrote at the count's place in the readback
## buffer's header (LiquidReadbackLayout.RB_SPAWNS_TAKEN): the not-taken
## word of the last apply dispatched, or the count a load restored; 0
## after setup, as the buffer is made. An upload writes it again when a
## write to that word is not known taken (the header's paragraph).
var _count_word := 0
## Why the solver is lost (lost): the method that made the first read
## the device failed, or asked the first proof it did not give, and
## what the frame said of the read; "" while none failed since a state
## last went up.
var _lost := ""
## The methods that have said, since the loss, that they refuse
## (_refuses_lost: one error line a method).
var _refusals := PackedStringArray()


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
	## setup starts over. A table out of range (LiquidTableRange.fault; the
	## header's paragraph) is refused before the frame is set up, with an
	## error that names the substance and the figure: no device is made
	## and the solver is unavailable.
	cleanup()
	_tick = 0
	_range_fault = ""
	_scalars_fault = ""
	_count_word = 0
	_slow = 0
	_lost = ""
	_refusals = PackedStringArray()
	_drv = LiquidSubstepDriver.new()
	_hold = LiquidReadbackHold.new()
	_apply.setup(_frame)
	_mask = PackedInt32Array()
	_mask.resize(width * height)
	_substep_rows = LiquidDispatchPlan.substep_rows(false)
	_substep_rows_on = LiquidDispatchPlan.substep_rows(true)
	_open_rows = LiquidDispatchPlan.dispatches_of(LiquidDispatchPlan.OPEN)
	_readback_rows = LiquidDispatchPlan.readback_rows()
	_layer_rows = LiquidDispatchPlan.layer_rows()
	_drop_layer()
	_layer_follows = false
	_table_fault = LiquidTableRange.fault(props)
	if _table_fault != "":
		push_error("LiquidGpuSolver.setup: the substance table is refused: %s; the solver is not set up" % _table_fault)
		return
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


func table_fault() -> String:
	## "" when the last setup took its substance table, else why it
	## refused it (LiquidTableRange.fault): the solver is then unavailable.
	return _table_fault


func lost() -> String:
	## "" while every read of the device was believed since a state last
	## went up; else why the solver is lost (the header's paragraph): the
	## method that made the first read the device failed and what the
	## frame said of it, the buffer, the word chosen for the read and the
	## word it brought; for a proof the device did not give before a
	## write, the wait that was in doubt before it too.
	return _lost


func unusable() -> String:
	## "" when the solver can be used; else why not (the interface's one
	## answer): its setup refused its substance table, by the fault's
	## text; or it has no device; or it is lost, by the loss's text; or
	## the state it holds is out of the stages' range, the one uploaded
	## (range_fault) or the device's own as its scalars were read back
	## (the header's paragraph on the range): no stage runs on it and no
	## readback is built of it.
	if _table_fault != "":
		return "the solver is not set up: its substance table was refused: " + _table_fault
	if not _frame.available():
		return "the solver has no device"
	if _lost != "":
		return "the solver is lost: " + _lost
	if _range_fault != "":
		return "the state uploaded is out of the stages' range: " + _range_fault
	if _scalars_fault != "":
		return "the device's state is out of the stages' range: " + _scalars_fault
	return ""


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
	## and the obstacle mask become the state's. The state is replaced, so
	## a readback held is no longer its merge: the upload marks an edit,
	## and the next readback is built. And nothing is known of the new
	## state's rest or of its spigot's words as an event (LiquidGpuApply.
	## replaced): the next apply is dispatched and writes its event. And a
	## lost solver is lost no longer (the header's paragraph): a whole
	## state has gone up, every word the solver holds of the device is the
	## upload's, and the frame awaits no build of the state it replaced.
	## The layer prepared is dropped (the header's paragraph): it was of
	## the state replaced.
	## An upload is the one write that asks no proof (the header: no write
	## behind a wait that gave up): its writes go through the frame's door
	## for it (write_state_over, write_over), and it leaves no word a
	## waiting write could have spoiled: the state's arrays and the
	## scalars whole, the driver's first four words, and the count's word
	## of the readback buffer, as the CPU last wrote it, when a write to
	## it is not known taken. A fault the device's scalars were read with
	## (the header's paragraph on the range) ends with the state it was
	## of.
	if _not_set_up("upload_state"):
		return
	var refusal := _frame.upload_refusal(s)
	if refusal != "":
		push_error("LiquidGpuSolver.upload_state: " + refusal)
		return
	_range_fault = LiquidStateRange.fault(s)
	_scalars_fault = ""
	var count_waits := _frame.waits_on(LiquidGpuFrame.READBACK)
	_frame.write_state_over(s)
	_drv.take_state(s, asleep, woken)
	_frame.write_over(LiquidGpuFrame.DRIVER, _drv.upload_words())
	if count_waits:
		_frame.write_over(LiquidGpuFrame.READBACK, PackedInt32Array([_count_word]), LiquidReadbackLayout.RB_SPAWNS_TAKEN)
	_mask = s.obstacle.duplicate()
	_hold.uploaded()
	_apply.replaced()
	_drop_layer()
	_lost = ""
	_refusals = PackedStringArray()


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
	## count and the spigot's words become the device's. A read the device
	## fails loses the solver (the header's paragraph): no state is handed
	## out and nothing is taken. From a lost solver the state is read and
	## nothing else: the driver's words are not read, no fault is reported
	## or cleared and no copy of the solver's moves; it is what the device
	## holds, each read believed by its own word.
	return _download("download_state")


func set_obstacles(mask: PackedInt32Array) -> void:
	## Uploads the obstacle mask, 1 per wall cell (design 6.8), into the
	## obstacle buffer and wakes the solver, when any cell differs from the
	## mask the device holds (design 6.4; the twin's set_obstacles: a
	## changed mask wakes, the same mask again wakes nothing, and here
	## writes nothing). The comparison is with the solver's own copy of
	## the mask it last uploaded: nothing is read back. A mask that is not
	## cell_count long is an error and nothing is written; a lost solver
	## writes nothing; and behind a wait in doubt the proof is asked
	## before the mask is written (_proved): when the device does not give
	## it the solver is lost, nothing is written and the mask the solver
	## holds stays the device's.
	if _not_set_up("set_obstacles") or _refuses_lost("set_obstacles"):
		return
	if mask.size() != _frame.grid_cells():
		push_error("LiquidGpuSolver.set_obstacles: the mask holds %d cells, the grid %d" % [mask.size(), _frame.grid_cells()])
		return
	if mask == _mask:
		return
	if not _proved("set_obstacles"):
		return
	_frame.write(LiquidGpuFrame.OBSTACLE, mask)
	_mask = mask.duplicate()
	_apply.wake(_drv)


func state_hash() -> int:
	## The fold of P7 over the state read back, by the twin's own code; 0
	## without a device or when the state cannot be read back (a read the
	## device fails is an error and loses the solver), and 0 with an error
	## from a solver whose setup refused its table and from a lost solver
	## (the header's paragraph: a lost solver hashes nothing and reads
	## nothing; one line since the loss). The 0 is no hash: a caller that
	## folds it (CellTick.state_hash) says what its number then is.
	if _not_set_up("state_hash") or _refuses_lost("state_hash"):
		return 0
	var s := _download("state_hash")
	if s == null:
		return 0
	return _twin_over(s).state_hash()


func save() -> Dictionary:
	## The save of P6 over the state read back, by the twin's own code,
	## with this solver's tick and the count of spawn entries the last
	## apply took, the device's word (ruling R108: the header of the
	## readback buffer holds it, read as LiquidReadbackLayout.taken_of
	## reads it); empty without a device or when the state or the word
	## cannot be read back (a read the device fails is an error and loses
	## the solver), and empty with an error from a solver whose setup
	## refused its table and from a lost solver (rulings R153 (2) and
	## R154 (3); the header's paragraph: a lost solver saves nothing and
	## reads nothing; one line since the loss). An empty save is no save:
	## load refuses it.
	if _not_set_up("save") or _refuses_lost("save"):
		return {}
	var s := _download("save")
	if s == null:
		return {}
	var head := _read(LiquidGpuFrame.READBACK, LiquidReadbackLayout.RB_SPAWNS_TAKEN + 1, "save")
	if head.is_empty():
		return {}
	var data := _twin_over(s).save()
	data["tick"] = _tick
	data["spawns_taken"] = LiquidReadbackLayout.taken_of(head[LiquidReadbackLayout.RB_SPAWNS_TAKEN])
	return data


func load(data: Dictionary) -> void:
	## Restores a save (P6): the twin's load over the state read back (its
	## asserts on the save's shape included), the result uploaded, the
	## tick taken, the count of spawn entries the last apply took written
	## to the device's word, and the held readback dropped, as the twin's
	## load drops its own. A save that holds more particles than the capacity, or
	## a word a stage indexes by out of its range (LiquidStateRange: a save
	## is restored to be run), is an error and changes nothing. An empty
	## save, what a solver that could not save hands out, is an error and
	## changes nothing. A no-op without a device or when the state cannot
	## be read back, and an error from a solver whose setup refused its
	## table. A lost solver is loaded like any other, and the upload ends
	## the loss: the state is read back first, every read by its own word
	## and nothing taken, so a load made while the device is still out
	## fails at its first read and writes nothing.
	if _not_set_up("load"):
		return
	if data.is_empty():
		push_error("LiquidGpuSolver.load: the save is empty (a solver that could not save handed it out); nothing is loaded")
		return
	var s := _download("load")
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
	var taken: int = data["spawns_taken"]
	_hold.loaded(taken)
	_count_word = taken
	_frame.write_over(LiquidGpuFrame.READBACK, PackedInt32Array([taken]), LiquidReadbackLayout.RB_SPAWNS_TAKEN)


func live_count() -> int:
	## The device's live count: the count the solver holds, the state's at
	## an upload or a download and the readback's at a readback, moved on
	## through every call recorded since by the spigot's law
	## (LiquidSubstepDriver), with no read; and after an apply, while the
	## solver holds a cover of the count and not the count (ruling R120
	## (2)), the count read from the device's scalars, which it then
	## holds. Never a cover. 0 without a device, from a lost solver and
	## when the device fails the read, which loses the solver: the cover
	## is not handed out for the count (the header's paragraph).
	if _not_set_up("live_count") or _refuses_lost("live_count"):
		return 0
	if _drv.live_is_cover:
		var scalars := _read(LiquidGpuFrame.SCALARS_BUFFER, LiquidGpuFrame.SCALAR_WORDS, "live_count")
		if scalars.is_empty():
			return 0
		_take_scalars(scalars)
	return _drv.live


func range_fault() -> String:
	## The fault LiquidStateRange found in the state last uploaded, "" when
	## its words are in range (and before any upload, and without a
	## device): while it is not "", run_substeps, run_stage and run_jacobi
	## refuse, and unusable() says it.
	return _range_fault


func apply(edits: LiquidEdits, spawns: Array[Dictionary], spigot: Dictionary, tick_index: int) -> void:
	## The boundary's apply, the twin's (the header's paragraph;
	## LiquidGpuApply.run): the edits, sorted in place as the twin sorts
	## them, the compaction, the spawns, the merge and split, the
	## compaction, the spigot's event, the tick and the wake. Edits, spawn
	## requests or an event out of range (LiquidGpuApply.fault) are an
	## error and nothing is applied, as on a state out of the stages'
	## range. The driver's words are read first when a call was recorded
	## since their last read, so a fault a call left is reported and
	## cleared before anything is recorded; when the device fails that
	## read the solver is lost and nothing is applied: no word of the
	## event is written, no tick taken and nothing recorded. And the proof
	## is asked before the apply's first write (_proved; the header: no
	## write behind a wait that gave up): when the device does not give
	## it, the solver is lost and nothing is applied in the same way. An
	## apply whose later batch of edits is refused the proof behind its
	## own submit (LiquidGpuApply.run: REFUSED) loses the solver there:
	## that batch is not written and nothing more of the apply is
	## recorded. A no-op without a device.
	if _not_set_up("apply"):
		return
	if _refuses_stages("apply"):
		return
	var fault := _apply.fault(edits, spawns, spigot)
	if fault != "":
		push_error("LiquidGpuSolver.apply: %s; nothing is applied" % fault)
		return
	if not _drv.asleep_known and _sync("apply").is_empty():
		return
	if not _proved("apply"):
		return
	_tick = tick_index
	var went := _apply.run(edits, spawns, spigot, _tick, _drv, _hold)
	if went == LiquidGpuApply.REFUSED:
		_lose("apply")
	elif went == LiquidGpuApply.DISPATCHED:
		_count_word = LiquidReadbackLayout.RB_NOT_TAKEN


func run_boundary_stage(stage_name: String, edits: LiquidEdits, spawns: Array[Dictionary]) -> void:
	## Runs one stage of the apply alone (LiquidGpuApply.run_stage),
	## submitted and waited for: the parity harness's step, the twin's
	## LiqApply, LiqCompact, LiqSpawn or LiqMergeSplit against the stage of
	## that name here (LiquidDispatchPlan's APPLY, COMPACT, SPAWN,
	## MERGE_SPLIT), at the solver's tick, on the edits or the spawn
	## requests given (the others take neither). The edits' stage walks
	## the cell lists the state holds: the harness uploads them built. The
	## solver's count is a cover after it and the verdict the device's
	## alone, as after an apply (a merge or a split wakes the device), and
	## the hold and the rest are marked as for a stage alone. A name that
	## is none of the four, and edits or requests out of range, are errors
	## and run nothing. The proof is asked before the stage's first write,
	## as an apply asks it, and a later batch of edits refused it loses
	## the solver there. A no-op without a device.
	if _not_set_up("run_boundary_stage"):
		return
	if _refuses_stages("run_boundary_stage"):
		return
	var fault := _apply.fault(edits, spawns, LiquidApplyLayout.event_off())
	if fault != "":
		push_error("LiquidGpuSolver.run_boundary_stage: %s; nothing is run" % fault)
		return
	if not _proved("run_boundary_stage"):
		return
	var went := _apply.run_stage(stage_name, edits, spawns, _tick, _drv)
	if went == LiquidGpuApply.REFUSED:
		_lose("run_boundary_stage")
		return
	if went == LiquidGpuApply.SKIPPED:
		push_error("LiquidGpuSolver.run_boundary_stage: `%s` is no stage of the apply" % stage_name)
		return
	_hold.recorded()
	_frame.settle()


func run_substeps(first: int, count: int) -> void:
	## Runs the substeps first to first + count - 1 of the current tick,
	## or skips them, as the twin does (the header's paragraph). Nothing is
	## dispatched when the solver is known to be asleep, not woken and the
	## spigot off: the substeps are counted as skipped. Else the call's
	## opening check and the dispatches of every substep are recorded in
	## order and submitted once, with no wait (the frame's gate takes it
	## when the device is next needed), and the device skips what the twin
	## skips; behind a prepare_layer the submit is left open for the next
	## one to close (the header's paragraph on the layer).
	## A negative index or count, an index past a signed word (the
	## spigot's draws are keyed by it, as one word) and a call whose
	## spawns would pass the particle capacity are errors and run nothing;
	## a count of 0 runs nothing. A no-op without a device. A list an
	## earlier call left open (no prepare_layer behind it) is submitted
	## first, whatever this call then does: an open list never outlives
	## one call of substeps (the header's paragraph on the layer).
	if _not_set_up("run_substeps"):
		return
	_frame.submit_recorded()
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
	_drv.opening_recorded(_drv.live, LiquidSubstepDriver.OPENED_CALL)
	var rows := _substep_rows_on if _drv.spigot_on else _substep_rows
	for k in range(count):
		var blocks := _blocks_of(skip_enabled, lives[k], first + k)
		for row in rows:
			_frame.record(row, blocks, lives[k])
	_drv.call_recorded(count)
	_hold.recorded()
	_apply.rest.substeps_recorded()
	if not _layer_follows:
		_frame.submit()


func run_stage(stage_name: String, substep: int = 0) -> void:
	## Runs one stage (LiquidDispatchPlan.dispatches_of), its dispatches
	## recorded in order, submitted and waited for: the parity harness's
	## step, a stage of the twin against a stage here on the same state.
	## The stage runs whatever verdict and wake the driver's words hold
	## (its block's skip_enabled is 0); a fault the device holds still
	## halts it, as it halts every stage (idle), until a read reports and
	## clears it. `substep` is the substep's index within the tick, which
	## the spigot's stage alone reads. The solver's own copies follow what
	## the stage does on the device: the spigot's stage moves the live
	## count and the carry on by the law, and the turn consumes the wake
	## and leaves the verdict unknown. The spigot's stage run alone leaves
	## its mark on the device (no turn follows it): it stands until the
	## next turn, which takes it for its own substep's, an upload or the
	## read of a fault. A name that is no stage, a negative index or one
	## past a signed word, and a spawn past the capacity are errors and run
	## nothing. A no-op without a device.
	if _not_set_up("run_stage"):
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
	_hold.recorded()
	_apply.rest.stage_recorded()
	_frame.submit()
	_frame.settle()
	if stage_name == LiquidDispatchPlan.SPIGOT:
		_drv.spawn_recorded(1)
	elif stage_name == LiquidDispatchPlan.TURN:
		_drv.turn_recorded()
	elif stage_name == LiquidDispatchPlan.OPEN:
		_drv.opening_recorded(covered, LiquidSubstepDriver.OPENED_ALONE)


func run_jacobi(iterations: int) -> void:
	## Runs the pressure solve at `iterations` sweeps
	## (LiquidDispatchPlan.jacobi_rows), submitted and waited for: the
	## parity harness's step for a count other than JACOBI_ITERATIONS, an
	## odd one above all, as the twin's LiqJacobi.run(s, iterations) takes
	## its count. The rows are recorded as they come, each with the push
	## block of its part: the first sweep's (part 0, nothing compared),
	## the later sweeps' (part 2, each store compared with the word it
	## overwrites) and the copy's after an odd count (part 1, p_next
	## compared with p), so the changed flag is judged over the whole
	## solve as the twin's is. A negative count is an error and runs
	## nothing; a count of 0 runs nothing. A no-op without a device.
	if _not_set_up("run_jacobi"):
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
	_hold.recorded()
	_apply.rest.stage_recorded()
	_frame.submit()
	_frame.settle()


func _not_set_up(method: String) -> bool:
	## Whether the method does nothing because the solver was not set up:
	## without a device, in silence, as the unavailable solver always was
	## (a headless run, a machine with no GPU: the sandbox reports it); and
	## after a setup that refused its substance table, with an error that
	## names the method and the fault (unusable), as the twin's refusals
	## are worded (ruling R140 of 2026-11-12).
	if _table_fault != "":
		push_error("LiquidGpuSolver.%s: %s; nothing is run" % [method, unusable()])
		return true
	return not _frame.available()


func _refuses_lost(method: String) -> bool:
	## Whether the method does nothing because the solver is lost (lost;
	## the header's paragraph): it records nothing and reads nothing. The
	## refusal is an error that names the method and the loss, once a
	## method since the loss.
	if _lost == "":
		return false
	if not _refusals.has(method):
		_refusals.append(method)
		push_error("LiquidGpuSolver.%s: %s; nothing is run until a state is uploaded or loaded" % [method, unusable()])
	return true


func _refuses_stages(method: String) -> bool:
	## Whether no stage may run: the solver is lost (_refuses_lost), or the
	## state last uploaded has a word a stage indexes by out of range
	## (range_fault), or the device's scalars were read back out of range
	## (_scalars_fault). The refusal is an error that names the method and
	## the loss or the fault.
	if _refuses_lost(method):
		return true
	if _range_fault != "":
		push_error("LiquidGpuSolver.%s: the state uploaded is out of the stages' range (%s); no stage runs on it" % [method, _range_fault])
		return true
	if _scalars_fault != "":
		push_error("LiquidGpuSolver.%s: the device's state is out of the stages' range (%s); no stage runs on it" % [method, _scalars_fault])
		return true
	return false


func _lose(method: String) -> void:
	## A read of the device failed in `method`, or the device did not give
	## the proof a write of `method` asked (the frame has said so, in the
	## one error line of the loss): the solver is lost from here on (the
	## header's paragraph). The first loss's text is kept until a state
	## goes up; the readback held and the apply's rest are dropped with
	## what the CPU knew of the device.
	if _lost == "":
		_lost = "in %s, %s" % [method, _frame.failed_read()]
	_hold.lost()
	_apply.rest.lost()


func _proved(method: String) -> bool:
	## Whether `method` may write to the device (LiquidGpuFrame.proved;
	## the header: no write behind a wait that gave up), asked behind the
	## gate's wait and before the method's first write: true while no
	## wait is in doubt, and when the device gives the proof. A proof it
	## does not give is the frame's one error line and loses the solver
	## in `method`: nothing is staged.
	if _frame.proved(method):
		return true
	_lose(method)
	return false


func _read(buffer_name: String, words: int, method: String) -> PackedInt32Array:
	## The buffer's first `words` words for `method` (LiquidGpuFrame.read);
	## empty when the device fails the read, which loses the solver
	## (_lose): the one way this class reads words it means to take.
	var held := _frame.read(buffer_name, words, method)
	if held.size() != words:
		_lose(method)
		return PackedInt32Array()
	return held


func _download(method: String) -> LiquidState:
	## download_state for `method`, the public method that asked (an
	## error names it): null without a device and, with its error, from a
	## solver whose setup refused its table; the driver's words read first
	## (_sync) and the solver's copies made the device's, but from a lost
	## solver the state alone, with nothing taken. A read the device fails
	## loses the solver and hands out no state; scalars that name more
	## particles than the pool holds are the frame's error and no state,
	## and no loss: that read was the device's. What it said is kept
	## (_scalars_fault; the header's paragraph on the range): no stage runs
	## on such a device and the solver cannot be used until a state goes
	## up.
	if _not_set_up(method):
		return null
	if _lost == "" and _sync(method).is_empty():
		return null
	var s := _frame.read_state(method)
	if s == null:
		if _frame.failed_read() != "":
			_lose(method)
		elif _frame.out_of_range() != "":
			_scalars_fault = _frame.out_of_range()
		return null
	if _lost == "":
		_take_scalars(LiquidGpuFrame.scalar_words(s))
	return s


func settle() -> void:
	## Waits for the dispatches submitted and not yet waited for, if any
	## (LiquidGpuFrame.settle), a list left open by run_substeps submitted
	## first (the header's paragraph on the layer). The frame's gate takes
	## the wait itself; a caller needs it only to time the device. A no-op
	## without a device.
	_frame.submit_recorded()
	_frame.settle()


func readback() -> BridgeReadback:
	## The boundary's readback, the twin's field for field (the header's
	## two paragraphs): the held one, its flows emptied and its live count
	## and its count of spawn entries refreshed (R31), when nothing can
	## have changed the merge since it was built, with no dispatch and no
	## read when the CPU knows that, else after the read; else one built on
	## the device, the eight dispatches of the plan submitted once and the
	## readback buffer read with one call after one wait, counted and held.
	## A readback the buffer does not hold whole is built by the slow road
	## (_readback_slowly). The live count the buffer brings becomes the
	## solver's (design 5: the CPU knows the live count from the readback):
	## the dispatches cover the slots the solver counts, and a count above
	## the device's, a cover, is brought down to it here; one below it is
	## the slow road's to mend, with its error, or, when the readback
	## holds, taken with its error before the held one is handed back
	## (_take_short_count). null without a device, on a state out of the
	## stages' range (an error, as for a stage), from a lost solver and
	## when the device fails a read, which loses the solver (the header's
	## paragraph): nothing is taken from a read that failed, no count, no
	## verdict, no wake, no fault and no readback to hold, and the slow
	## road writes nothing back behind one; and null, with the solver
	## lost, when the device does not give the proof the fault's clearing
	## or the slow road's write-back asks behind a wait in doubt. The
	## build behind a failed read
	## may have run all the same: the escaped and the spigot sums were
	## then cleared by the invocations that copied them, which is the
	## price of taking no second wait, and the tick's flows stand in the
	## readback buffer alone, unread. The word chosen for the build rides
	## in its dispatches' push blocks and is the word the buffer's read
	## must bring (LiquidGpuFrame.readback_blocks: the seal).
	if _not_set_up("readback"):
		return null
	if _refuses_stages("readback"):
		return null
	if _hold.holds(_drv):
		return _hold.again(_drv.live)
	var covered := _drv.live
	var blocks := _frame.readback_blocks(covered, _tick)
	for row in _readback_rows:
		_frame.record(row, blocks, covered)
	_frame.submit()
	var bytes := _frame.read_bytes(LiquidGpuFrame.READBACK, LiquidReadbackLayout.read_words(_frame.grid_cells()), "readback")
	if bytes.is_empty():
		_lose("readback")
		return null
	var words := LiquidReadbackLayout.driver_words(bytes)
	var apply_ran := LiquidReadbackLayout.word(bytes, LiquidReadbackLayout.RB_SPAWNS_TAKEN) != LiquidReadbackLayout.RB_NOT_TAKEN
	var faulted := _take_driver_words(words, "readback", apply_ran)
	if _lost != "":
		return null
	var run := LiquidSubstepDriver.substeps_run(words)
	var live := LiquidReadbackLayout.word(bytes, LiquidReadbackLayout.RB_LIVE)
	if live <= covered:
		_drv.take_live(live)
	if _hold.holds_after_read(_drv, run):
		if live > covered:
			_take_short_count(live, covered, faulted)
		return _hold.read_held(live, LiquidReadbackLayout.spawns_taken(bytes))
	var r: BridgeReadback = null
	if LiquidReadbackLayout.is_whole(bytes):
		r = LiquidReadbackLayout.unpack(bytes, _frame.grid_width(), _frame.grid_height(), _frame.particle_slots())
	else:
		r = _readback_slowly(bytes, covered, faulted)
	if r == null:
		return null
	_hold.take(r, run)
	return r


func driver_words() -> PackedInt32Array:
	## The eight words of the substep driver as the device holds them
	## (LiquidSubstepDriver: the verdict, the wake, the fault, the spigot's
	## mark and the two counts), read and nothing else: the solver's own
	## copies are left as they are and a fault is neither reported nor
	## cleared. For the parity harness, which compares the verdict, the
	## wake and the fault themselves with the twin's. It waits for what
	## was submitted. Empty without a device or when the device fails the
	## read, which loses the solver.
	if _not_set_up("driver_words"):
		return PackedInt32Array()
	return _read(LiquidGpuFrame.DRIVER, LiquidSubstepDriver.WORDS, "driver_words")


func read_verdict() -> bool:
	## Reads the driver's words from the device (it waits for what was
	## submitted) and returns the verdict, the twin's _asleep: whether the
	## last substep that ran left its flag clear. What it reads becomes what
	## the solver knows, so that the next call is not dispatched at all when
	## the solver is asleep, not woken and the spigot off. The boundary's
	## readback brings the same words with everything else it reads, once a
	## tick (plan Task 21a); this is the parity harness's step and a caller's
	## choice between two readbacks. A fault the device holds is reported as
	## an error. False without a device, from a lost solver and when the
	## device fails the read, which loses the solver.
	if _not_set_up("read_verdict") or _refuses_lost("read_verdict"):
		return false
	var words := _sync("read_verdict")
	return not words.is_empty() and words[LiquidSubstepDriver.D_ASLEEP] != 0


func substeps_run() -> int:
	## The substeps run since setup, the device's counter (it waits for
	## what was submitted); 0 without a device, from a lost solver and
	## when the device fails the read, which loses the solver. The read is
	## of the driver's words (_sync), so it is not without effect: it
	## makes the verdict known to the solver, and a fault the device holds
	## is reported as an error, the solver takes the device's live count
	## and spigot's words for its own, and the fault is cleared.
	if not _frame.available() or _refuses_lost("substeps_run"):
		return 0
	var words := _sync("substeps_run")
	return 0 if words.is_empty() else LiquidSubstepDriver.substeps_run(words)


func substeps_skipped() -> int:
	## The substeps skipped since setup: the device's counter of those it
	## slept through (it waits for what was submitted) and those of the
	## calls the solver did not dispatch; 0 without a device, from a lost
	## solver and when the device fails the read, which loses the solver.
	## Like substeps_run it reads the driver's words (_sync): the verdict
	## becomes known, and a fault is reported, mended in the solver's
	## copies and cleared.
	if not _frame.available() or _refuses_lost("substeps_skipped"):
		return 0
	var words := _sync("substeps_skipped")
	return 0 if words.is_empty() else _drv.substeps_skipped(words)


func dispatches_recorded() -> int:
	## The dispatches recorded since setup, by every method that records
	## one (LiquidGpuFrame.record): 1 for a call's opening check and, for
	## each of its substeps, the dispatches of
	## LiquidDispatchPlan.substep_rows, whether the device then runs the
	## substep or sleeps through it; none for a call the solver did not
	## dispatch. Counted on the CPU: it reads nothing. 0 without a device.
	return _frame.recorded()


func device_reads() -> int:
	## The reads of the device made since setup (LiquidGpuFrame.reads), by
	## every method that reads a buffer: what a call costs in read calls,
	## and the proof that a readback built on the device costs one and a
	## held one none. Counted on the CPU: it reads nothing. 0 without a
	## device.
	return _frame.reads()


func device_submits() -> int:
	## The submits made since setup (LiquidGpuFrame.submits), by every
	## method that submits: a call of substeps that records is one, or,
	## behind a prepare_layer, none, its list going out with the layer's
	## in the prepare's one (the header's paragraph on the layer). Counted
	## on the CPU: it reads nothing. 0 without a device.
	return _frame.submits()


func readbacks_run() -> int:
	## The readbacks built since setup, the twin's count: a held readback
	## handed back is not one. 0 without a device.
	return _hold.built


func readbacks_slow() -> int:
	## The readbacks since setup that the buffer did not hold whole and
	## that took the slow road (_readback_slowly: the state read back,
	## the merge run on the CPU, the state written back), whether or not
	## one was handed out at its end. A read of a whole state is what such
	## a readback costs, so the count is what a scene pins at 0 (rulings
	## R153 (7) and R154 (7)). Counted on the CPU. 0 without a device.
	return _slow


func prepare_layer() -> bool:
	## The layer's dispatches recorded behind what was recorded last and
	## submitted with it, and true; false, with no dispatch, when the layer
	## last prepared is still the state's (the header's paragraph). False,
	## and nothing recorded, without a device, on a state out of the
	## stages' range and from a lost solver (an error, as for a stage);
	## a submit left open is closed in every case. Reads nothing.
	if _not_set_up("prepare_layer"):
		return false
	if _refuses_stages("prepare_layer"):
		_frame.submit_recorded()
		return false
	_layer_follows = true
	if _layer_mark == _frame.recorded():
		_frame.submit_recorded()
		return false
	var covered := _drv.live
	var blocks := _blocks_of(false, covered, 0)
	for row in _layer_rows:
		_frame.record(row, blocks, covered)
	_frame.submit()
	_layer_mark = _frame.recorded()
	_layer_unread = true
	return true


func layer_bytes() -> PackedByteArray:
	## The layer the last prepare_layer made (the header's paragraph): read
	## once, then handed again with no read. Empty, with no read and no
	## error, without a device, before any prepare since setup or since a
	## state went up, from a lost solver and on a state or scalars out of
	## the stages' range; and empty when the device fails the read, which
	## loses the solver.
	if not _frame.available() or _lost != "" or _range_fault != "" or _scalars_fault != "":
		return PackedByteArray()
	if _layer_unread:
		_layer_unread = false
		var bytes := _frame.read_bytes(LiquidGpuFrame.LAYER, _frame.grid_cells(), "layer_bytes")
		if bytes.size() != _frame.grid_cells() * LiquidGpuFrame.WORD_BYTES:
			_lose("layer_bytes")
			_drop_layer()
			return PackedByteArray()
		_layer = bytes
	return _layer


func proofs() -> int:
	## The proofs the frame asked since setup (LiquidGpuFrame.proofs: a
	## write behind a wait in doubt asks one), for the sandbox's figures.
	## Counted on the CPU. 0 without a device.
	return _frame.proofs()


func _drop_layer() -> void:
	## No layer stands: the state it was of went, or the solver is new.
	_layer = PackedByteArray()
	_layer_unread = false
	_layer_mark = -1


func cleanup() -> void:
	## Frees the frame (the stages, every buffer and the device, after the
	## wait for what was submitted); the solver is not available after it.
	## A list left open by run_substeps is submitted first, so the wait
	## covers it, on a solver that is not lost; a lost solver's cleanup
	## adds no wait, as before the layer (the header's paragraph on the
	## layer). A no-op without a device.
	if not _frame.available():
		return
	if _lost == "":
		_frame.submit_recorded()
	_frame.cleanup()
	_drop_layer()
	_layer_follows = false
	_drv = LiquidSubstepDriver.new()
	_hold = LiquidReadbackHold.new()
	_apply = LiquidGpuApply.new()
	_range_fault = ""
	_scalars_fault = ""
	_count_word = 0
	_slow = 0
	_lost = ""
	_refusals = PackedStringArray()


func _blocks_of(may_skip: bool, covered: int, substep: int) -> Array[PackedByteArray]:
	## The push blocks of the dispatches of one substep at the solver's
	## tick (LiquidGpuFrame.blocks_of: one per part of a stage file, each the
	## frame's block with the six words a dispatch sets).
	return _frame.blocks_of(may_skip, covered, substep, _tick)


func _sync(method: String) -> PackedInt32Array:
	## Reads the driver's words from the device for `method` and makes
	## them what the solver knows (_take_driver_words): the verdict and
	## the wake. A fault among them is an error that says what was halted;
	## the solver then takes the device's live count and spigot's words
	## for its own, which is what the fault says they were not, and clears
	## the fault on the device, so that the next call runs. Returns the
	## words; empty when the device fails the read of them or, behind a
	## fault, the read of the scalars, or does not give the proof the
	## fault's clearing asks: the solver is then lost and has taken
	## nothing from the read that failed.
	var words := _read(LiquidGpuFrame.DRIVER, LiquidSubstepDriver.WORDS, method)
	if words.is_empty():
		return words
	_take_driver_words(words, method, false)
	return PackedInt32Array() if _lost != "" else words


func _take_driver_words(words: PackedInt32Array, method: String, apply_ran: bool) -> bool:
	## Makes the driver's eight words, as a read the frame believed brought
	## them (_sync's own read, or the readback buffer's header), what the
	## solver knows: the verdict and the wake (LiquidSubstepDriver.
	## take_words), and whether the pool rests on the last apply's fixed
	## point (LiquidApplyRest.words_read). A fault among them is an error
	## that says what was halted and by which figures (LiquidSubstepDriver.
	## halted_line, with the opening check that failed: failed_check, the
	## first of the span whose count is under the device's; `apply_ran`
	## says that the read also brought the count the last apply's spawn
	## stage stored, which only the readback's header does, so that the
	## apply's own check is known to have passed; the substeps for a fault
	## a turn made); the solver then takes the device's live count and
	## spigot's words for its own and clears the fault on the device. When
	## the device fails the read of the scalars that brings that count,
	## the solver is lost (_lose, for `method`): the fault is reported
	## without the device's count, the solver's copies stay as they are
	## and the fault is not cleared on the device. And when the device
	## does not give the proof the clearing asks behind a wait in doubt
	## (_proved), the solver is lost with the fault reported and not
	## cleared: nothing is written. Returns whether there was a fault.
	var counted := _drv.live
	var counted_is_cover := _drv.live_is_cover
	var fault := _drv.take_words(words)
	_apply.rest.words_read(words)
	if fault == "":
		_drv.checks_clean()
		return false
	var bits := words[LiquidSubstepDriver.D_FAULT]
	var scalars := _read(LiquidGpuFrame.SCALARS_BUFFER, LiquidGpuFrame.SCALAR_WORDS, method)
	if scalars.is_empty():
		var first := _drv.failed_check(-1, false)
		push_error(LiquidSubstepDriver.halted_line(bits, first[0], first[1], counted, counted_is_cover, -1))
		return true
	_take_scalars(scalars)
	var failed := _drv.failed_check(_drv.live, apply_ran)
	push_error(LiquidSubstepDriver.halted_line(bits, failed[0], failed[1], counted, counted_is_cover, _drv.live))
	if not _proved(method):
		return true
	_frame.write(LiquidGpuFrame.DRIVER, PackedInt32Array([0, 0]), LiquidSubstepDriver.D_FAULT)
	_drv.checks_clean()
	return true


func _take_short_count(live: int, covered: int, faulted: bool) -> void:
	## A live count the solver held too small, found by a readback that
	## holds (the dispatches covered fewer slots than the device holds, and
	## the words read say that nothing ran since the held readback was
	## built): the device's count is taken before the held readback is
	## handed back, and the short count is an error unless the driver's
	## words already reported it as the fault of a call. Without it the
	## count stayed short: a solver that knows itself asleep records no
	## call, so no opening check would mend it (Task 21a's fix round 1, the
	## review's M2). The held road mends the count and not the merge's
	## scratch: a readback that holds reads nothing back and writes
	## nothing, so the device's scratch (merge_amount and its fellows) is
	## what this readback's scatter left, the sums of the slots its
	## dispatches covered, where the twin, which held without a scatter,
	## keeps the sums of every particle. Within one group of the particle
	## dispatches the two are equal; with the count held a group short they
	## are not. Nothing but the merge reads the scratch and the next
	## readback that is built clears it, so no result depends on it: it is
	## the one place where the state after a readback is not the twin's
	## (the readback parity's row across a group's edge names it).
	if not faulted:
		push_error("LiquidGpuSolver.readback: the device holds %d particles and the readback's dispatches covered %d; the readback held is handed back and the solver takes the device's count" % [
			live, covered])
	_drv.take_live(live)


func _readback_slowly(bytes: PackedByteArray, covered: int, faulted: bool) -> BridgeReadback:
	## The readback of a buffer that does not hold it whole (its lists
	## pass their room, or the particle dispatches covered fewer slots
	## than the device holds; the stages then cleared no sum): the state
	## read back, the twin's merge run over it (LiqMerge.run: the twin's
	## own code, exact by construction), the count of spawn entries taken
	## from the bytes read, the sums the merge copied cleared
	## (LiquidState.clear_escaped) and the state written back, so that the
	## device holds what the twin holds after its readback. A live count
	## the solver held too small is an error here unless the driver's
	## words already reported it as the fault of a call; the read of the
	## state mends the count. null when the state cannot be read back: a
	## read the device fails loses the solver, no merge is run on a state
	## that was not handed out and nothing is written back (the header's
	## paragraph: until ruling R140 a state of zeros went back up here).
	## null too, with the solver lost, when the device does not give the
	## proof the write-back asks behind a wait in doubt
	## (LiquidGpuFrame.write_state): nothing is written, the device keeps
	## the sums the merge copied, and no readback is handed out of them.
	_slow += 1
	var live := LiquidReadbackLayout.word(bytes, LiquidReadbackLayout.RB_LIVE)
	if live > covered and not faulted:
		push_error("LiquidGpuSolver.readback: the device holds %d particles and the readback's dispatches covered %d; the state is read back, the merge run on the CPU and the solver takes the device's count" % [
			live, covered])
	var s := _download("readback")
	if s == null:
		return null
	var r := LiqMerge.run(s)
	r.spawns_taken = LiquidReadbackLayout.spawns_taken(bytes)
	s.clear_escaped()
	if not _frame.write_state(s, "readback"):
		_lose("readback")
		return null
	return r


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
