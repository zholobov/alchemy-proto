class_name TestLiquidLostRead
extends RefCounted
## Integration test, windowed (liquids design 2026-11-02, sections 3, 6.4
## and 7.2; rulings R124, R127, R131, R140, R153 and R154 of the plan's
## ledger; the safety item's part 2 and its fix round 1): a read of the
## device that failed is found by its seal, taken for nothing and written
## back from never, and the solver is lost; a read stages nothing, and no
## write is staged behind a wait that gave up. The failed read is put at
## each read the GPU solver makes without stalling the device, by the
## frame's seam for a test (LiquidGpuFrame._spared, _failing and _stale:
## the reads to come that pass, then those handed on as a device that
## failed its wait hands them, every byte 0, and as one that did not run
## them does, under the word of an earlier read; and _giving_up, the
## waits to come that are taken for waits that gave up): what a stalled
## device really hands is the stall probe's record
## (tests/perf/liquids/device_stall/stall_probe.gd; its record
## tests/perf/liquids/REPORT.md),
## which this test's seam repeats. Every expected value is the twin's, an
## integer, or a line of text compared by equality or by its fixed parts.
## Twenty-two clauses:
##  1. The readback's read (readback_read; zeros and the word of the
##     build before). The golden scene's solver before the boundary of its
##     tick 5 (LiquidTestHelpers.golden_setup: the spigot on, the tick's
##     sums standing), the device stood where that twin stands; the
##     readback's eight dispatches go out (the scatter's four parts, the
##     compaction, the velocity field and the escaped list's two) and its
##     one read fails. The readback is null; one error line names the
##     method, the buffer and the two words; the solver is lost by that
##     text (lost, unusable); nothing is held. The device's state is the
##     twin's after its own readback, word for word: the build ran and
##     cleared the sums it copied, and nothing was written back. And the
##     readback the build packed is still in its buffer: the word the
##     device holds in the header is the word the frame still awaits;
##     read again behind the solver, the frame believes it by that word
##     and awaits none after, and it unpacks to the twin's readback (what
##     a retry would read; none is built).
##  2. A lost solver refuses (refuses_all, behind clause 1): apply,
##     run_substeps, readback, run_stage, run_jacobi, run_boundary_stage,
##     live_count, set_obstacles, read_verdict, substeps_run,
##     substeps_skipped, save and state_hash, thirteen methods, each
##     record nothing, read nothing, return the neutral value and log one
##     error that names the method and the loss, the first time; asked
##     again, each logs nothing. The tick the apply was handed is not
##     taken, and the mask handed, which differs from the device's, is
##     not written: the device's state is still the twin's. And a read
##     that fails while the solver is lost (a download's, the harness's)
##     leaves the first loss's text.
##  3. An upload ends the loss (behind clause 2): the device is stood
##     where a twin stands again, lost() is "", and a tick's twelve
##     substeps and its readback are the twin's, the state after them too.
##     Lost a second time, a method that refused before says so again,
##     once.
##  4. The read of the driver's words before an apply (sync_read; zeros
##     and an earlier word, as every clause to 10 is run): an apply that
##     hands nothing made on both, after which the solver does not know
##     the verdict (a merge or a split may have woken the device), then
##     an apply with an energy edit, a spawn request and a spigot event
##     that is on, its read failed. Nothing is applied: no dispatch
##     recorded, no word of the event written, the tick not taken; the
##     state is the twin's after its one apply.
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
##     good and the read of the scalars behind it failed, in each of five
##     ways the words are read: by read_verdict, by a readback (whose
##     buffer's own read is good: no readback is handed out), before an
##     apply (nothing is applied), by a download (no state is handed out)
##     and by substeps_run (0). Two lines each: the failed read's, and
##     the fault's with the count its opening check covered and no
##     device's count ("the device's count was not read"). The fault is
##     not cleared on the device, by the read that failed or by a
##     download made while the solver is lost (its word still reads
##     FAULT_LIVE), the solver's count is still 1 and the state is as it
##     went up (but for the merge's scratch behind the readback's build).
##     And the check the fault's line names (checks_by_read): an apply
##     made and the words read clean, then the count set to 1 and an
##     opening check run alone: the line names that check, at 1, not the
##     apply's before the read; then the count set to 2 and an apply: the
##     line names the apply's check, at 2, not the check the read before
##     reported and cleared. And a check that passed and whose count the
##     device then outgrew: an apply at 3 that spawns one (the device
##     holds 4), the words read clean, an opening check alone at 3: the
##     line names that check, at 3 beside the device's 4, and not the
##     apply's, of the same count, which the clean read took off the
##     record.
##  7. live_count's read (live_read): an apply with a spawn request on
##     both, after which the solver holds a cover, 3 + 1 + 3 * 16 = 52,
##     and the device 4. With the read failed live_count is 0, not the
##     cover; on a solver stood the same way with no failure it is the
##     twin's 4.
##  8. Every read of a download (download_reads): the pool downloaded
##     once with no failure (the state is the twin's; its reads are
##     counted and each one's buffer named: the driver's words, the
##     scalars, then every array of the state that holds a word, 56 = 1
##     + 1 + 54: DOWNLOAD_READS), then once for each of them with that
##     read failed and every read behind it good again: no state is
##     handed out, and the loss names that read's buffer. A device that
##     is back for the next read does not make a failed read believed:
##     every read is checked by itself. Then the same with every read
##     from the third on failed, and with the second and the fourth
##     handed on under the word of an earlier read. After each the
##     device holds the twin's state.
##  9. Every read of the slow road (slow_road_reads): the 2x2 state
##     whose lists pass their room
##     (LiquidReadbackStates.escaped_past_the_room), whose readback is
##     not whole, so that the solver reads the state back to run the
##     twin's merge on it and write it back. With no failure the
##     readback is the twin's and the reads are 56: the buffer's own,
##     the driver's words, the scalars and the 53 arrays that hold a
##     word (SLOW_READS); then once for each of the 55 behind the
##     buffer's own, that read failed: the readback is null, the solver
##     lost, no merge is run on a state that was not handed out and
##     nothing is written back: the device's state differs from the one
##     before the call in the merge's scratch alone, which the build's
##     own stages wrote (until ruling R140 a state read as zeros went
##     back up here, and the liquid was gone). And its reads 1 and 3
##     under an earlier word: refused alike. The solver counts each as a
##     readback that took the slow road (readbacks_slow: 1 behind the
##     first, 58 = 1 + 55 + 2 behind all: the count the twelve scenes
##     pin at 0).
## 10. The save's read of the header and the hash's download
##     (save_and_hash): a save whose last read, of the readback buffer's
##     header, fails is empty, and a hash whose first read fails is 0,
##     each with the solver lost in that method and the device's state
##     the twin's behind it; with no failure the save holds the twin's
##     particles and the hash is the twin's.
## 11. What the bridge hands again behind an apply a fault halted
##     (halted_apply; rulings R127 and R140). The pool tick of the unit
##     suite (TestLiquidLost: 256 slots, 254 in use, its drops laid at
##     POOL_AMOUNT, ten spawn requests, two sure of a slot and eight
##     waiting) on the device, the count of an apply before laid in the
##     device's word, 9; the solver's count set to 1, so that the
##     apply's opening check halts it. The next boundary: the fault's
##     line names the apply and the count its check covered, 1, beside
##     the device's 254; the readback reports no entry taken, not the 9
##     of another list, by which the build would have handed the last
##     row alone again; the build hands the eight waiting rows again and
##     says that two are lost; and the device's state, the world's hash
##     and the build's messages are those of the twin whose apply was
##     told not to run (HaltingTwinSolver); a save made then holds a
##     count of 0 too. And the word a build stamps in the buffer's
##     header, read from the device itself behind two builds: neither is
##     0 and the two differ. And the apply that hands no entry
##     (halted_apply_without_entries; ruling R154 (6)): the pool's first
##     boundary run on both, its apply taking two; the second's build
##     reads a count of 2 on both; then an apply with no request, halted
##     (the device holds 254 again: the two taken raised cell 5 to 18,
##     and they are paints of 3000 and 3001, slivers, which the apply's
##     mend joins into a drop of the cell, so it holds 16 again and
##     nothing merges; the drops are laid at POOL_AMOUNT, no sliver, so
##     the mend joins none of them; the count its check covered is 1).
##     The build behind it reads 0 on both, and a save holds 0 on both:
##     the not-taken word is written at every dispatched apply (until
##     the ruling the device said 2 there, the count of the apply
##     before).
## 12. A buffer the build did not reach (unreached_build), with no seam:
##     a readback built and read as it is; then the frame is asked for
##     the blocks of a build (LiquidGpuFrame.readback_blocks) and none is
##     recorded: the buffer still holds the build before. A read of it is
##     not believed, twice: the word of an earlier build is not the word
##     chosen for this one, and the word stays awaited. A state uploaded
##     ends the wait: the save's read of the header is believed again and
##     the save is whole.
## 13. The word of a plain read (plain_words), with no seam: two solvers
##     stood over the pool, the row of words laid at 1, and four reads
##     through their frames with no build awaited: the scalars of the
##     first twice, the driver's words of the second, then a word of the
##     first's readback buffer. Behind each the word the device itself
##     holds at the buffer's seal is the next of the row from 1, 48_271,
##     182_605_794, 1_291_394_886 and 1_914_720_637 (WORDS_FROM_ONE),
##     whichever buffer and whichever frame the read before was of: the
##     dispatch that stamps a read stores the word chosen at the seal,
##     and the words of a read made before, of the same buffer or by
##     another frame of the process, are never the answer to a read.
## 14. A read the device answered is no loss, whatever it holds, and a
##     state the device holds out of range is a reason the solver cannot
##     be used (answered_out_of_range; ruling R154 (5)), on a solver that
##     failed a read before and was stood anew (the frame's text of that
##     read is cleared by the next read it believes): the live word of
##     the device's scalars is laid at the pool's capacity and one, 257.
##     A download hands out no state, with the frame's one line that
##     names the 257 particles, in two reads (the driver's words, the
##     scalars), and the solver is not lost; unusable() says "the
##     device's state is out of the stages' range" and the figures; the
##     substeps asked for behind it record nothing and a readback is
##     null, a line each. The word laid back at 3, the state is the
##     twin's again, and an upload makes the solver usable. And by the
##     readback's own road: the word laid at 257 again, the readback's
##     dispatches cover the three the solver counts, the buffer is not
##     whole and the slow road reads the scalars: null in three reads
##     (the buffer, the driver's words, the scalars) with two lines, the
##     short count's and the frame's; no loss, the same words from
##     unusable(), and the substeps behind it record nothing.
## 15. A read stages nothing (read_stages_nothing; ruling R154 (1)). The
##     pool stood, a read believed (so that nothing staged waits), a
##     substep run on both and the wait for it taken as given up; then
##     58 reads: the driver's words, the scalars through the frame, and
##     a download's 56 (58 = 2 + DOWNLOAD_READS). Each is stamped by a
##     dispatch of the frame's own (58 stamps), which the plan's count
##     of dispatches does not hold (0), every one is believed, the state
##     is the twin's, and no buffer is said to wait on a write. A mask
##     handed behind them asks the proof, which reads two seals, the
##     driver's and the scalars', and no more, and is written.
## 16. No write behind a wait that gave up (ruling R154 (2)): each write
##     the solver makes, asked behind a wait taken as given up with the
##     proof's first read handed on as zeros. The write is not staged,
##     one line says so (the method, the wait, the read of the driver's
##     seal, "nothing is written"), the solver is lost in that method by
##     that text, and the device's state is word for word what it was:
##     a. set_obstacles behind a substep (refused_writes): the mask and
##        the wake unwritten, the mask the solver holds still the
##        device's;
##     b. an apply behind a substep, its read of the driver's words
##        good: nothing applied, the tick not taken;
##     c. a stage of the apply run alone behind a substep;
##     d. an apply's later batch (refused_batch): the two-batch edits of
##        the apply's fixture, the wait for the submit between the
##        batches in doubt. The apply recorded seven dispatches (the
##        opening check, the cell lists' five, the first batch's edits)
##        and no more, the edits' buffer still holds the first batch,
##        and the state is the twin's behind the cell lists and the
##        first batch's sixteen rows;
##     e. a fault's clearing (refused_clearing): the fault of clause 6,
##        the reads of the driver's words and of the scalars good. Two
##        lines, the fault's (it covered 1, the device holds 3) and the
##        proof's; the solver took the device's count, 3; the fault's
##        word still stands on the device;
##     f. the slow road's write-back (refused_write_back): the state
##        of clause 9, its 56 reads good (SLOW_READS): no readback, none
##        held, 56 reads, and the state differs from the one before in
##        the merge's scratch alone;
##     g. the proof the device gives (proof_answered): the wait in
##        doubt, a read of the driver's words believed behind it (which
##        ends no doubt), then a mask handed. With nothing staged the
##        proof reads two seals; behind an apply that staged the
##        scalars, the driver's words, the spawns, the count's word and
##        the edits it reads five; the mask and the wake are then
##        written, nothing is logged and the state is the twin's;
##     h. an upload asks no proof (upload_in_doubt): no read, no line,
##        the solver not lost; the doubt stands behind it, so the next
##        write asks the proof and, refused, loses the solver, the state
##        the upload's. And the count's word: an apply that hands one
##        entry, which its spawn stage takes; a state uploaded behind it
##        leaves the device's word 1 when the apply's wait was short,
##        and writes the not-taken word, -1, the CPU's last, when it was
##        in doubt; when a proof given to a write between the two has
##        shown the apply's writes taken, the word is left 1 again; and
##        behind a load of a save whose count is 7 and a substep, an
##        upload in doubt writes 7 again, the load's.
## 17. A load (load_ends_it, load_reads; ruling R154 (3)). A save taken,
##     two substeps run on both, the solver lost by a failed read; the
##     save loaded on both ends the loss in 55 reads (the scalars and
##     the 54 arrays, DOWNLOAD_READS - 1: a lost solver's download reads
##     no driver's words) with no line, the state is the twin's, and a
##     tick's twelve substeps and its readback are the twin's. A load
##     whose read fails uploads nothing, the device's state the twin's
##     behind the substeps: on a lost solver, its first read failed (one
##     read, the first loss's text kept); on one that is not lost, its
##     first read failed (lost in load of the driver's words) and its
##     last, the 56th (DOWNLOAD_READS; lost in load of
##     merge_solute_amt_b). And an empty save, what a solver that could
##     not save hands out, is refused with one line and no read, by a
##     solver that is not lost and by a lost one, which stays lost.
## 18. What a lost solver still allows leaves the frame's awaited word
##     and the header's stamp as they were (allowed_while_lost; ruling
##     R154 (3)): behind a readback whose read failed, lost, unusable,
##     table_fault, download_state, driver_words and the two that now
##     refuse, save and state_hash, seven asked, each leave the word the
##     frame awaits and the word the device holds in the header equal to
##     the build's. A load, and on a second loss an upload, leave the
##     header's stamp and end the wait with the loss (the build awaited
##     was of the state they replace); a cleanup leaves no device.
## 19. An upload the frame refuses does not end a loss (refused_upload):
##     a state of another shape handed to a lost solver is one line, and
##     the loss stands.
## 20. The three reads of the driver's words on a pool that ran and
##     sleeps (ran_and_sleeps): four ticks of twelve substeps on both,
##     after which the solver reads [asleep, 42 run, 6 skipped], the
##     twin's (re-taken from the twin at settling amendment 3's Task F9:
##     the flat settle law brings the pool to sleep two substeps sooner
##     than the first law's 44 and 4 of the settling plan's Task 20, the
##     42 and 6 of the solver before it again); behind a loss the
##     three are false, 0 and 0, a refusal each: the neutral values are
##     not the true ones there.
## 21. A tick on the device (tick_on_the_device): the golden scene's
##     tick loaded onto a device at the hash point of its tick 4, the
##     substeps run, and the tick run with its readback's read failed.
##     messages is the one line "tick 5 did not run: the solver is lost:
##     in readback, the read of 15200 words of `readback` ..."; the
##     index, the world's hash, the queued event and the bridge's
##     readback stay; one read, eight dispatches, one line. The tick's
##     hash behind it is the world's folded with 0, at both askings, the
##     first with the solver's one refusal; the substeps asked for record
##     nothing, with their one refusal; a second tick logs nothing and
##     says the same line.
## 22. The check a fault's line names behind an apply that ran
##     (check_named_behind_an_apply; ruling R154 (5)): an apply with a
##     spawn request on both (its check at 3; the device then holds 4),
##     the solver's count set to 2 and a call, which its check halts.
##     Read by a readback, whose header brings the count the apply's
##     spawn stage stored, the line names the call's check, at 2; the
##     readback handed out is the twin's. Read by read_verdict, which
##     brings the driver's words alone, it names the apply's, at 3: both
##     counts are under the device's 4 and the words do not tell them
##     apart.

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
## The amount of a particle of pool() and of every spawn request a clause
## hands it, and of a drop of the unit suite's pool tick as clause 11 lays
## it (ruling R303 of the settling plan's Task 17): at or above SIZE_MIN_Q
## (16_384), so no particle is a sliver and the walk mends none, and at or
## under the spawn amount (131_072), so neither clause of the division
## takes one. The counts the fault lines name stand by it.
const POOL_AMOUNT := 20_000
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
## The seam's fourth member: the waits to come, of a submit that is out,
## that are taken for waits that gave up (ruling R154 (2)); and the
## frame's record of the buffers a write was staged to and is not known
## taken, the solver's copy of the mask it uploaded and the row of words
## chosen for the reads, which clause 13 lays at 1.
const GIVING_UP := "_giving_up"
const STAGED_MEMBER := "_staged"
const MASK_MEMBER := "_mask"
const DEVICE_MEMBER := "_rd"
const BUFFERS_MEMBER := "_buf"
const SEALS_MEMBER := "_seal_at"
## The frame's word for the build whose read it still awaits (clause 1).
const AWAITED := "_awaited"
## How a failed read's text ends, by what the read brought.
const ZEROS := " was chosen for this read (zeros: the device did not complete the read)"
const EARLIER := " was chosen for this read (the word of an earlier read or build: the device did not do this one)"
## How the text of a proof the device did not give goes on behind the
## wait's length, and how it ends: the proof's first read, of the driver's
## seal, handed on as zeros.
const PROOF_READ := " ms, and the read of the one word at `driver`'s seal brought 0 in its word 0 where "
const PROOF_ENDING := ZEROS + ": it has not shown that it took what was submitted"
## The methods a lost solver refuses, in the order refuses_all calls them.
const REFUSING: PackedStringArray = ["apply", "run_substeps", "readback", "run_stage", "run_jacobi", "run_boundary_stage", "live_count",
	"set_obstacles", "read_verdict", "substeps_run", "substeps_skipped", "save", "state_hash"]
## The merge's scratch among the state's arrays, which a readback's own
## stages write.
const SCRATCH_OF_THE_MERGE: PackedStringArray = ["merge_amount", "merge_energy_lo", "merge_energy_hi", "merge_count", "merge_solute_a",
	"merge_solute_amt_a", "merge_solute_b", "merge_solute_amt_b"]
## The count of an apply before, laid in the device's word (clause 11).
const BEFORE_COUNT := 9
## The count of spawn entries taken laid in a save by hand (clause 16 h):
## a count no apply of the clause's scene leaves.
const LOADED_COUNT := 7
## The reads of a download of the pool with its lists built, from a
## solver that is not lost (clauses 8, 15, 17): the driver's words, the
## scalars and the 54 arrays of the state (LiquidGpuFrame.buffer_rows),
## each of which holds a word there: the particles (3 live), the lists
## (3 entries) and every other array, sized by the grid, the slots or the
## table. Five of the 54 came with the settling plan's Task 14 (commit
## 4aee27a): cell_sub_condensed and cell_slab_amount, a word per cell per
## substance id, rest_liquid and p_air, a word per cell, and slab_order,
## a word per id; each is sized by the grid or the table alone, so each
## holds a word on any state. The count stood at 49 behind them until
## ruling R304 of the settling plan's Task 17; the unit suite holds it to
## the list (lost_read_counts_follow_buffer_rows).
const DOWNLOAD_READS := 1 + 1 + 54
## The reads of the slow road on the 2x2 state whose lists pass their
## room (clauses 9 and 16): the readback buffer's own, the driver's
## words, the scalars and the 53 arrays that hold a word: every array of
## the 54 but cell_particles, which holds none (the state's lists hold
## no entry); the five of Task 14 hold a word here as on the pool.
const SLOW_READS := 1 + 1 + 1 + 53
## The words chosen for four reads behind the row laid at 1 (clause 13;
## LiquidGpuFrame.nonce_after): 1 * 48_271; 48_271 * 48_271 =
## 2_330_089_441, less the prime 2_147_483_647; and the two behind it
## (182_605_794 * 48_271 = 8_814_564_282_174, less 4104 primes,
## 8_813_272_887_288; 1_291_394_886 * 48_271 = 62_336_922_542_106, less
## 29_027 primes, 62_335_007_821_469).
const WORDS_FROM_ONE: Array[int] = [48_271, 182_605_794, 1_291_394_886, 1_914_720_637]


static func run_test(_tree: SceneTree) -> Dictionary:
	var skip := LiquidParity.device_or_skip()
	if not skip.is_empty():
		skip["name"] = TEST_NAME
		return skip
	return check()


static func pool() -> LiquidState:
	## A 4x4 grid with three water particles of POOL_AMOUNT in cell 5: a
	## pool with nothing to mend, merge or split. No particle is a sliver
	## (POOL_AMOUNT is at or above SIZE_MIN_Q) and none is above the spawn
	## amount, and three, or four with a clause's spawn request of
	## POOL_AMOUNT (80_000 in the cell), are under MERGE_ABOVE (16), so an
	## apply leaves the count the fault lines name: 3, or 4 behind a spawn.
	## The energy edits the clauses hand change no amount.
	var s := LiquidApplyStates.blank(4, 4)
	for _n in range(3):
		LiquidApplyStates.put(s, 5, H.WATER, LIQUID, POOL_AMOUNT, 10)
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


static func doubt(gpu: LiquidGpuSolver, waits: int) -> void:
	## Sets the seam's waits: the next `waits` waits the frame's gate
	## takes for a submit that is out are taken for waits that gave up
	## (the device does not say; the frame goes by the wait's length);
	## 0 clears it.
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	frame.set(GIVING_UP, waits)


static func ending(stale: bool) -> String:
	## How the text of a read failed in the form given ends.
	return EARLIER if stale else ZEROS


static func fail_at(gpu: LiquidGpuSolver, spared: int, stale: bool) -> void:
	## Sets the seam for one failed read behind `spared` good ones, handed
	## on as zeros or, with `stale`, under the word of an earlier read.
	seam(gpu, spared, 0 if stale else 1, 1 if stale else 0)


static func read_line(line: String, method: String, words: int, buffer_name: String, at: int, stale: bool) -> bool:
	## Whether the line is the one error of a read of `words` words of the
	## buffer that failed in `method`, its seal at the word `at`: the
	## method, the buffer and the place, and the kind by which it failed.
	var opening := "LiquidGpuSolver.%s: the read of %d words of `%s` brought " % [method, words, buffer_name]
	var found := " in its word %d where " % at
	if stale:
		return line.begins_with(opening) and line.contains(found) and line.contains(EARLIER)
	return line.begins_with(opening + "0" + found) and line.contains(ZEROS)


static func proof_line(line: String, method: String) -> bool:
	## Whether the line is the one error of a proof the device did not give
	## before a write of `method`: the method, the wait, the read of the
	## driver's seal as zeros, and that nothing is written.
	return (line.begins_with("LiquidGpuSolver.%s: a wait for the device took " % method) and line.contains(PROOF_READ)
		and line.contains(PROOF_ENDING + "; nothing is written"))


static func lost_by_proof(gpu: LiquidGpuSolver, method: String, label: String, failures: PackedStringArray) -> void:
	## Holds the solver lost in the method by a proof the device did not
	## give: lost() begins "in <method>, a wait for the device took ",
	## names the read of the driver's seal as zeros and ends with what the
	## device has not shown; unusable() is "the solver is lost: " and that
	## text.
	var loss := gpu.lost()
	if not loss.begins_with("in %s, a wait for the device took " % method) or not loss.contains(PROOF_READ) or not loss.ends_with(PROOF_ENDING):
		failures.append("%s: lost() is `%s`, not a proof refused in %s" % [label, loss, method])
	if gpu.unusable() != "the solver is lost: " + loss:
		failures.append("%s: unusable() is `%s`, not the loss's words" % [label, gpu.unusable()])


static func mask_of(s: LiquidState) -> PackedInt32Array:
	## The state's obstacle mask with its cell 0 turned: a mask the device
	## does not hold.
	var mask := s.obstacle.duplicate()
	mask[0] = 1 - mask[0]
	return mask


static func lost_in(gpu: LiquidGpuSolver, method: String, buffer_name: String, tail: String, label: String, failures: PackedStringArray) -> void:
	## Holds the solver lost by a read of the buffer made in the method:
	## lost() begins "in <method>, the read of ", names the buffer and
	## ends as the failed read's kind does (`tail`), and unusable() is "the
	## solver is lost: " and that text.
	var loss := gpu.lost()
	if not loss.begins_with("in %s, the read of " % method) or not loss.contains(" words of `%s` brought " % buffer_name) or not loss.ends_with(tail):
		failures.append("%s: lost() is `%s`, not a read of `%s` in %s that ends `%s`" % [label, loss, buffer_name, method, tail])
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
	## both, 1 when every value returned was the neutral one]; a download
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
		var saved := gpu.save()
		var hashed := gpu.state_hash()
		neutral = (neutral and handed == null and live == 0 and not verdict and run == 0 and skipped == 0 and saved.is_empty()
			and hashed == 0)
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
	var handed_out := gpu.download_state()
	if handed_out != null or gpu.lost() != first_loss:
		failures.append("%s, a download whose read failed: a state was handed out (%s) and lost() is `%s`, not none and the first loss's `%s`" % [
			label, str(handed_out != null), gpu.lost(), first_loss])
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


static func sync_read(stale: bool, counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 4, with the read handed on as zeros or, with `stale`, under
	## an earlier word. Returns [the dispatches and the reads of the apply,
	## the lines it logged, 1 when the tick stayed].
	var label := "the driver's words read before an apply, %s" % ("an earlier word" if stale else "zeros")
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
	var spawns: Array[Dictionary] = [{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": POOL_AMOUNT, "energy": 5}]
	var on := {"on": true, "x_q": 100_000, "y_q": 100_000, "vel_x_q": 0, "vel_y_q": 1000, "substance": H.WATER, "rate_q": 4096}
	var tick_before: int = gpu.get(TICK_MEMBER)
	var recorded := gpu.dispatches_recorded()
	var reads := gpu.device_reads()
	var lines := counter.count()
	fail_at(gpu, 0, stale)
	gpu.apply(edits, spawns, on, 7)
	var said := counter.logged(lines)
	var figures: Array[int] = [gpu.dispatches_recorded() - recorded, gpu.device_reads() - reads, said.size()]
	if said.size() != 1 or not read_line(said[0], "apply", LiquidSubstepDriver.WORDS, LiquidGpuFrame.DRIVER, LiquidSubstepDriver.WORDS, stale):
		failures.append("%s: the apply logged %s, not the one line of the failed read" % [label, str(said)])
	lost_in(gpu, "apply", LiquidGpuFrame.DRIVER, ending(stale), label, failures)
	var tick_after: int = gpu.get(TICK_MEMBER)
	figures.append(1 if tick_after == tick_before else 0)
	same_state(twin.state, gpu, label, failures)
	gpu.cleanup()
	return figures


static func words_reads(stale: bool, counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 5, with the read handed on as zeros or, with `stale`, under
	## an earlier word. Returns, for each of the four methods, [1 when it
	## returned the neutral value, the lines it logged], then [1 when the
	## solver held a readback and knew the rest before read_verdict's
	## failed read, 1 when it held neither behind it].
	var figures: Array[int] = []
	var held: Array[int] = []
	var nothing: Array[Dictionary] = []
	for method: String in ["read_verdict", "substeps_run", "substeps_skipped", "driver_words"]:
		var label := "%s's read, %s" % [method, "an earlier word" if stale else "zeros"]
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
		fail_at(gpu, 0, stale)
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
		lost_in(gpu, method, LiquidGpuFrame.DRIVER, ending(stale), label, failures)
		if method == "read_verdict":
			held.append(1 if hold.held == null and not applier.rest.rested else 0)
		same_state(twin.state, gpu, label, failures)
		gpu.cleanup()
	figures.append_array(held)
	return figures


static func fault_read(stale: bool, counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 6, with the read handed on as zeros or, with `stale`, under
	## an earlier word. Returns, for the fault read by read_verdict, by a
	## readback, before an apply, by a download and by substeps_run, [the
	## lines the read logged, the device's fault word behind it and behind
	## a download made while lost, the solver's count behind it, the reads
	## it made, the dispatches it recorded].
	var figures: Array[int] = []
	var fault_line := "LiquidGpuSolver: a call of substeps was halted: the device holds more particles than the dispatches covered (its opening check covered 1 particles, the device's count was not read); no stage ran from the fault on"
	for way: String in ["read_verdict", "readback", "apply", "download_state", "substeps_run"]:
		var label := "the scalars read behind a fault, by %s, %s" % [way, "an earlier word" if stale else "zeros"]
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
		fail_at(gpu, 1, stale)
		var handed := false
		match way:
			"read_verdict":
				handed = gpu.read_verdict()
			"download_state":
				handed = gpu.download_state() != null
			"substeps_run":
				handed = gpu.substeps_run() != 0
			"readback":
				handed = gpu.readback() != null
			"apply":
				var edits := LiquidEdits.new()
				edits.add_set_energy(5, 9999)
				var spawns: Array[Dictionary] = [{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": POOL_AMOUNT, "energy": 5}]
				gpu.apply(edits, spawns, {"on": true, "x_q": 100_000, "y_q": 100_000, "vel_x_q": 0, "vel_y_q": 1000, "substance": H.WATER, "rate_q": 4096}, 7)
		var said := counter.logged(lines)
		var made_reads := gpu.device_reads() - reads
		var made_dispatches := gpu.dispatches_recorded() - recorded
		if (handed or said.size() != 2
				or not read_line(said[0], way, LiquidGpuFrame.SCALAR_WORDS, LiquidGpuFrame.SCALARS_BUFFER, LiquidGpuFrame.SCALAR_WORDS, stale)
				or not said[1].begins_with(fault_line)):
			failures.append("%s: the call handed out %s and logged %s, not nothing with the failed read's line and `%s`" % [label, str(handed), str(said), fault_line])
		lost_in(gpu, way, LiquidGpuFrame.SCALARS_BUFFER, ending(stale), label, failures)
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
	## behind the apply logged, the lines the read behind an opening check
	## run alone logged where an apply before a clean read had left the
	## device one particle more].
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
	# A check that passed, whose count the device has since outgrown: an apply at 3 that spawns one (the device then holds 4), the words read
	# clean, then an opening check alone at 3. The line names that check and not the apply's, which stands at the same count before the read.
	made = stood(pool())
	gpu = made[0]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return [alone.size(), applied.size()]
	var spawns: Array[Dictionary] = [{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": POOL_AMOUNT, "energy": 5}]
	gpu.apply(LiquidEdits.new(), spawns, CellTick.spigot_off(), 1)
	gpu.read_verdict()
	drv = gpu.get(DRIVER_MEMBER)
	drv.live = 3
	gpu.run_stage(LiquidDispatchPlan.OPEN)
	lines = counter.count()
	gpu.read_verdict()
	var outgrown := counter.logged(lines)
	var outgrown_line := "LiquidGpuSolver: an opening check run alone was halted: %s (its opening check covered 3 particles, the device holds 4); no stage ran from the fault on" % live
	if outgrown.size() != 1 or not outgrown[0].begins_with(outgrown_line):
		failures.append("%s, an opening check alone behind an apply that spawned and a clean read: the read logged %s, not `%s`" % [label, str(outgrown), outgrown_line])
	gpu.cleanup()
	return [alone.size(), applied.size(), outgrown.size()]


static func live_read(stale: bool, counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 7, with the read handed on as zeros or, with `stale`, under
	## an earlier word. Returns [the count handed out behind the failed
	## read, the cover the solver held, the lines logged, the count with
	## no failure, the twin's].
	var label := "live_count's read, %s" % ("an earlier word" if stale else "zeros")
	var figures: Array[int] = []
	var none := LiquidEdits.new()
	var spawns: Array[Dictionary] = [{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": POOL_AMOUNT, "energy": 5}]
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
			fail_at(gpu, 0, stale)
			figures.append_array([gpu.live_count(), cover, counter.count() - lines])
			lost_in(gpu, "live_count", LiquidGpuFrame.SCALARS_BUFFER, ending(stale), label, failures)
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
	## readbacks refused with one read failed, the lines they logged, the
	## readbacks refused with the read 1 and the read 3 handed on under an
	## earlier word, the readbacks the solver counts as having taken the
	## slow road behind the first, behind all of them].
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
	var slow_first := gpu.readbacks_slow()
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
	var earlier := 0
	for k: int in [1, 3]:
		var here := "%s, its read %d under an earlier word" % [label, k]
		LiquidParity.stand_at(gpu, twin)
		seam(gpu, k, 0, 1)
		if gpu.readback() == null:
			earlier += 1
		else:
			failures.append("%s: a readback was handed out" % here)
		if not gpu.lost().begins_with("in readback, the read of ") or not gpu.lost().ends_with(EARLIER):
			failures.append("%s: lost() is `%s`" % [here, gpu.lost()])
		seam(gpu, 0, 0)
	var slow_all := gpu.readbacks_slow()
	gpu.cleanup()
	return [count, refused, said, earlier, slow_first, slow_all]


static func save_and_hash(stale: bool, counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 10, with the read handed on as zeros or, with `stale`, under
	## an earlier word. Returns [1 when the save with no failure held the
	## twin's particles, 1 when the hash with none was the twin's, the
	## size of the save behind a failed header read, the hash behind a
	## failed first read, the lines logged].
	var label := "the save and the hash, %s" % ("an earlier word" if stale else "zeros")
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
	fail_at(gpu, names.size(), stale)
	var empty := gpu.save().size()
	lost_in(gpu, "save", LiquidGpuFrame.READBACK, ending(stale), "%s, the save's header read failed" % label, failures)
	same_state(twin.state, gpu, "%s, the save's header read failed" % label, failures)
	LiquidParity.stand_at(gpu, twin)
	fail_at(gpu, 0, stale)
	var zero := gpu.state_hash()
	lost_in(gpu, "state_hash", LiquidGpuFrame.DRIVER, ending(stale), "%s, the hash's first read failed" % label, failures)
	same_state(twin.state, gpu, "%s, the hash's first read failed" % label, failures)
	var said := counter.count() - lines
	gpu.cleanup()
	return [whole, hashed, empty, zero, said]


static func seal_word(gpu: LiquidGpuSolver, buffer_name: String) -> int:
	## The word the device itself holds at the seal of the buffer, read
	## behind the frame (a read through the frame has a dispatch store a
	## word of its own there first, when no build is awaited); 0 when the
	## device hands no such read.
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
	var model: CellTick = U._pool_tick(halting, U.LAID, POOL_AMOUNT)
	var laid := LiquidTwinSolver.new()
	var start: CellTick = U._pool_tick(laid, U.LAID, POOL_AMOUNT)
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
	## Clause 13. Returns, for each of the four reads, 1 when the word the
	## device holds at the buffer's seal behind it is the word of
	## WORDS_FROM_ONE at its place: the row of words is laid at 1 before
	## the first.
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
	LiquidGpuFrame._nonce = 1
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
		if word != WORDS_FROM_ONE[k]:
			failures.append("%s: behind the read %d, of `%s`, the device holds %d at the seal, not %d" % [label, k, buffer_name, word, WORDS_FROM_ONE[k]])
		figures.append(1 if word == WORDS_FROM_ONE[k] else 0)
	a.cleanup()
	b.cleanup()
	return figures


static func answered_out_of_range(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 14. Returns [1 when no state was handed out, the lines the
	## download logged, 1 when the solver was not lost behind it, the reads
	## it made, 1 when unusable() was the range's words, the dispatches and
	## the lines of the substeps and the readback asked for behind it, 1
	## when the readback was null, 1 when the solver could be used again
	## behind an upload; then, for the readback whose slow road reads the
	## count: 1 when it was null, its lines, its reads, 1 when the solver
	## was not lost and unusable() the range's words, the dispatches of
	## the substeps asked for behind it].
	var label := "a read the device answered, out of range"
	var made := stood(pool())
	var gpu: LiquidGpuSolver = made[0]
	var twin: LiquidTwinSolver = made[1]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	seam(gpu, 0, 1)
	gpu.driver_words()
	seam(gpu, 0, 0)
	if frame.failed_read() == "" or gpu.lost() == "":
		failures.append("%s: the read failed before it left no text (`%s`) or no loss (`%s`)" % [label, frame.failed_read(), gpu.lost()])
	LiquidParity.stand_at(gpu, twin)
	var over := frame.particle_slots() + 1
	var range_words := "the device's state is out of the stages' range: the scalars buffer names %d particles and lists of 0, outside 0 to the capacity %d" % [
		over, frame.particle_slots()]
	frame.write(LiquidGpuFrame.SCALARS_BUFFER, PackedInt32Array([over]))
	var lines := counter.count()
	var reads := gpu.device_reads()
	var handed := gpu.download_state()
	var said := counter.logged(lines)
	var figures: Array[int] = [1 if handed == null else 0, said.size(), 1 if gpu.lost() == "" else 0, gpu.device_reads() - reads,
		1 if gpu.unusable() == range_words else 0]
	if said.size() != 1 or not said[0].begins_with("LiquidGpuSolver.download_state: the scalars buffer names %d particles " % over):
		failures.append("%s: the download logged %s, not the frame's one line that names %d particles" % [label, str(said), over])
	if gpu.unusable() != range_words or frame.failed_read() != "":
		failures.append("%s: unusable() is `%s`, not `%s`; the frame's failed read `%s`" % [label, gpu.unusable(), range_words, frame.failed_read()])
	lines = counter.count()
	var recorded := gpu.dispatches_recorded()
	gpu.run_substeps(0, 2)
	var none_built := gpu.readback()
	said = counter.logged(lines)
	figures.append_array([gpu.dispatches_recorded() - recorded, said.size(), 1 if none_built == null else 0])
	var refusal := "LiquidGpuSolver.run_substeps: the device's state is out of the stages' range (the scalars buffer names %d particles " % over
	if said.size() != 2 or not said[0].begins_with(refusal) or not said[1].begins_with("LiquidGpuSolver.readback: the device's state is out of the stages' range ("):
		failures.append("%s: the substeps and the readback behind it logged %s, not their two refusals by the range" % [label, str(said)])
	frame.write(LiquidGpuFrame.SCALARS_BUFFER, PackedInt32Array([twin.state.live]))
	same_state(twin.state, gpu, label, failures)
	LiquidParity.stand_at(gpu, twin)
	figures.append(1 if gpu.unusable() == "" and gpu.lost() == "" else 0)
	# The readback's own road to the same count: its dispatches cover the three the solver counts, the buffer is not whole, and the slow road reads the scalars.
	frame.write(LiquidGpuFrame.SCALARS_BUFFER, PackedInt32Array([over]))
	lines = counter.count()
	reads = gpu.device_reads()
	var built := gpu.readback()
	said = counter.logged(lines)
	var short_line := "LiquidGpuSolver.readback: the device holds %d particles and the readback's dispatches covered %d; " % [over, twin.state.live]
	if said.size() != 2 or not said[0].begins_with(short_line) or not said[1].begins_with("LiquidGpuSolver.readback: the scalars buffer names %d particles " % over):
		failures.append("%s, by a readback: it logged %s, not the short count's line and the frame's line that names %d particles" % [label, str(said), over])
	figures.append_array([1 if built == null else 0, said.size(), gpu.device_reads() - reads, 1 if gpu.lost() == "" and gpu.unusable() == range_words else 0])
	recorded = gpu.dispatches_recorded()
	gpu.run_substeps(0, 2)
	figures.append(gpu.dispatches_recorded() - recorded)
	gpu.cleanup()
	return figures


static func read_stages_nothing(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 15. Returns [the stamps recorded for the 58 reads, the
	## dispatches of the plan recorded by them, the reads, the buffers a
	## write waits on behind them, the lines logged; then the reads of the
	## proof a write behind them asked, the reads the solver counts for
	## that write, the proofs asked, 1 when the solver was not lost].
	var label := "a read stages nothing"
	var s := pool()
	LiqCellLists.run(s)
	var made := stood(s)
	var gpu: LiquidGpuSolver = made[0]
	var twin: LiquidTwinSolver = made[1]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	gpu.driver_words()
	twin.run_substeps(0, 1)
	gpu.run_substeps(0, 1)
	var stamped := frame.stamped()
	var recorded := gpu.dispatches_recorded()
	var reads := gpu.device_reads()
	var lines := counter.count()
	doubt(gpu, 1)
	var words := gpu.driver_words()
	var scalars := frame.read(LiquidGpuFrame.SCALARS_BUFFER, LiquidGpuFrame.SCALAR_WORDS)
	var state := gpu.download_state()
	var staged: Dictionary = frame.get(STAGED_MEMBER)
	var figures: Array[int] = [frame.stamped() - stamped, gpu.dispatches_recorded() - recorded, gpu.device_reads() - reads, staged.size(),
		counter.count() - lines]
	if words.size() != LiquidSubstepDriver.WORDS or scalars.size() != LiquidGpuFrame.SCALAR_WORDS or LiquidParity.compare(twin.state, state) != "equal":
		failures.append("%s: the reads behind a wait in doubt brought %d words of the driver, %d of the scalars and a state that is %s" % [
			label, words.size(), scalars.size(), "none" if state == null else LiquidParity.compare(twin.state, state)])
	if not staged.is_empty():
		failures.append("%s: behind the reads a write is said to wait on %s" % [label, str(staged.keys())])
	var mask := mask_of(twin.state)
	reads = gpu.device_reads()
	twin.set_obstacles(mask)
	gpu.set_obstacles(mask)
	figures.append_array([frame.proof_reads(), gpu.device_reads() - reads, frame.proofs(), 1 if gpu.lost() == "" else 0])
	same_state(twin.state, gpu, label, failures)
	gpu.cleanup()
	return figures


static func refused_writes(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 16, a to c. Returns, for set_obstacles, an apply and a stage
	## of the apply run alone, [the dispatches recorded, the reads the
	## method made, the reads the proof made, the lines logged, the proofs
	## asked].
	var figures: Array[int] = []
	var edits := LiquidEdits.new()
	edits.add_set_energy(5, 9999)
	var spawns: Array[Dictionary] = [{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": POOL_AMOUNT, "energy": 5}]
	var on := {"on": true, "x_q": 100_000, "y_q": 100_000, "vel_x_q": 0, "vel_y_q": 1000, "substance": H.WATER, "rate_q": 4096}
	for way: String in ["set_obstacles", "apply", "run_boundary_stage"]:
		var label := "a write behind a wait that gave up, by %s" % way
		var made := stood(pool())
		var gpu: LiquidGpuSolver = made[0]
		var twin: LiquidTwinSolver = made[1]
		if gpu == null:
			failures.append("%s: the solver has no device after setup" % label)
			return []
		var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
		twin.run_substeps(0, 1)
		gpu.run_substeps(0, 1)
		var tick_before: int = gpu.get(TICK_MEMBER)
		var recorded := gpu.dispatches_recorded()
		var reads := gpu.device_reads()
		var lines := counter.count()
		# An apply reads the driver's words first, a call having been recorded: that read is good, and the proof's first is not.
		var spared := 1 if way == "apply" else 0
		seam(gpu, spared, 1)
		doubt(gpu, 1)
		match way:
			"set_obstacles":
				gpu.set_obstacles(mask_of(twin.state))
			"apply":
				gpu.apply(edits, spawns, on, 7)
			"run_boundary_stage":
				gpu.run_boundary_stage(LiquidDispatchPlan.SPAWN, LiquidEdits.new(), spawns)
		var said := counter.logged(lines)
		figures.append_array([gpu.dispatches_recorded() - recorded, gpu.device_reads() - reads, frame.proof_reads(), said.size(), frame.proofs()])
		if said.size() != 1 or not proof_line(said[0], way):
			failures.append("%s: the call logged %s, not the one line of the proof refused" % [label, str(said)])
		lost_by_proof(gpu, way, label, failures)
		var tick_after: int = gpu.get(TICK_MEMBER)
		var held: PackedInt32Array = gpu.get(MASK_MEMBER)
		if tick_after != tick_before or held != twin.state.obstacle:
			failures.append("%s: the tick moved from %d to %d, or the mask the solver holds is not the device's" % [label, tick_before, tick_after])
		seam(gpu, 0, 0)
		doubt(gpu, 0)
		var words := gpu.driver_words()
		if words.size() != LiquidSubstepDriver.WORDS or words[LiquidSubstepDriver.D_WOKEN] != 0:
			failures.append("%s: the driver's words behind it are %s: the wake was written, or they were not read" % [label, str(words)])
		same_state(twin.state, gpu, label, failures)
		gpu.cleanup()
	return figures


static func refused_batch(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 16, d. Returns [the batches the edits pack to, the dispatches
	## the apply recorded, its reads, the proof's reads, its lines, the
	## proofs asked, 1 when
	## the edits' buffer held the first batch word for word behind it, 1
	## when the device's state was the twin's behind the first batch's
	## edits].
	var label := "a later batch of edits behind a wait that gave up"
	var row := {}
	for candidate in LiquidApplyStates.cases():
		if candidate["name"] == "edits_two_batches":
			row = candidate
	if row.is_empty():
		failures.append("%s: the fixture has no case edits_two_batches" % label)
		return []
	var s: LiquidState = row["state"]
	var edits: LiquidEdits = row["edits"]
	var none: Array[Dictionary] = []
	var cells := s.cell_count
	var gpu := LiquidGpuSolver.new()
	gpu.setup(s.width, s.height, L.props(), LiquidApplyStates.SEED)
	if not gpu.available():
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidApplyStates.SEED, 0)
	LiquidParity.stand_at(gpu, twin)
	var batches := LiquidApplyLayout.pack_edits(edits, cells)
	# The first batch's edits as a list of their own: the first cell's edits that are no energy, then its first two energies (a cell's rows stand
	# in that order, and sixteen rows are a batch).
	var first := LiquidEdits.new()
	var energies := 0
	for pass_index in range(2):
		for e in range(edits.size()):
			var is_energy := edits.kind[e] == LiquidEdits.SET_ENERGY
			if edits.cell[e] != edits.cell[0] or is_energy != (pass_index == 1) or (is_energy and energies == 2):
				continue
			if is_energy:
				energies += 1
			first.cell.append(edits.cell[e])
			first.kind.append(edits.kind[e])
			first.a.append(edits.a[e])
			first.b.append(edits.b[e])
			first.c.append(edits.c[e])
			first.d.append(edits.d[e])
	var alone := LiquidApplyLayout.pack_edits(first, cells)
	if batches.size() != 2 or alone.size() != 1 or alone[0] != batches[0]:
		failures.append("%s: the fixture's edits pack to %d batches and the sixteen laid apart to %d, the first of the two or not: the clause holds nothing" % [
			label, batches.size(), alone.size()])
		gpu.cleanup()
		return [batches.size()]
	var behind_first := LiquidParity.copy_of(s)
	LiqCellLists.run(behind_first)
	LiqApply.run(behind_first, first)
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	var recorded := gpu.dispatches_recorded()
	var reads := gpu.device_reads()
	var lines := counter.count()
	seam(gpu, 0, 1)
	doubt(gpu, 1)
	gpu.apply(edits, none, CellTick.spigot_off(), 4)
	var said := counter.logged(lines)
	var figures: Array[int] = [batches.size(), gpu.dispatches_recorded() - recorded, gpu.device_reads() - reads, frame.proof_reads(), said.size(),
		frame.proofs()]
	if said.size() != 1 or not proof_line(said[0], "apply"):
		failures.append("%s: the apply logged %s, not the one line of the proof refused" % [label, str(said)])
	lost_by_proof(gpu, "apply", label, failures)
	seam(gpu, 0, 0)
	doubt(gpu, 0)
	var head: PackedInt32Array = batches[0][0]
	var rows: PackedInt32Array = batches[0][1]
	var base := LiquidApplyLayout.edit_rows_base(cells)
	var on_device := frame.read(LiquidApplyLayout.EDITS, base + rows.size())
	var kept := on_device.size() == base + rows.size() and on_device.slice(0, head.size()) == head and on_device.slice(base) == rows
	if not kept:
		failures.append("%s: the edits' buffer does not hold the first batch behind the refusal (its head %s where %s went up)" % [
			label, str(on_device.slice(0, head.size())), str(head)])
	var state := LiquidParity.compare(behind_first, gpu.download_state())
	if state != "equal":
		failures.append("%s, the device's state against the twin's behind the first batch's edits: %s" % [label, state])
	figures.append_array([1 if kept else 0, 1 if state == "equal" else 0])
	gpu.cleanup()
	return figures


static func refused_clearing(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 16, e. Returns [the lines the read logged, the device's
	## fault word behind it, the solver's count, the reads it made, the
	## proof's reads, the dispatches it recorded, the proofs asked].
	var label := "a fault's clearing behind a wait that gave up"
	var s := pool()
	var made := stood(s)
	var gpu: LiquidGpuSolver = made[0]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
	drv.live = 1
	gpu.run_substeps(0, 1)
	var lines := counter.count()
	var reads := gpu.device_reads()
	var recorded := gpu.dispatches_recorded()
	seam(gpu, 2, 1)
	doubt(gpu, 1)
	var verdict := gpu.read_verdict()
	var said := counter.logged(lines)
	var made_reads := gpu.device_reads() - reads
	var made_dispatches := gpu.dispatches_recorded() - recorded
	var fault_line := "LiquidGpuSolver: a call of substeps was halted: the device holds more particles than the dispatches covered (its opening check covered 1 particles, the device holds 3); no stage ran from the fault on"
	if verdict or said.size() != 2 or not said[0].begins_with(fault_line) or not proof_line(said[1], "read_verdict"):
		failures.append("%s: the read handed out %s and logged %s, not false with `%s` and the line of the proof refused" % [label, str(verdict), str(said), fault_line])
	lost_by_proof(gpu, "read_verdict", label, failures)
	seam(gpu, 0, 0)
	doubt(gpu, 0)
	var words := gpu.driver_words()
	var fault := words[LiquidSubstepDriver.D_FAULT] if words.size() == LiquidSubstepDriver.WORDS else -1
	var after := gpu.download_state()
	if after == null or LiquidParity.compare(s, after) != "equal":
		failures.append("%s: the state behind it is not what went up (%s)" % [label, "none" if after == null else LiquidParity.compare(s, after)])
	var figures: Array[int] = [said.size(), fault, drv.live, made_reads, frame.proof_reads(), made_dispatches, frame.proofs()]
	gpu.cleanup()
	return figures


static func refused_write_back(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 16, f. Returns [1 when no readback was handed out, the lines
	## the call logged, its reads, the proof's reads, the proofs asked, 1
	## when none is held].
	var label := "the slow road's write-back behind a wait that gave up"
	var made := stood(LiquidReadbackStates.escaped_past_the_room())
	var gpu: LiquidGpuSolver = made[0]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	var before := gpu.download_state()
	var lines := counter.count()
	var reads := gpu.device_reads()
	seam(gpu, SLOW_READS, 1)
	doubt(gpu, 1)
	var handed := gpu.readback()
	var said := counter.logged(lines)
	var figures: Array[int] = [1 if handed == null else 0, said.size(), gpu.device_reads() - reads, frame.proof_reads(), frame.proofs()]
	if said.size() != 1 or not proof_line(said[0], "readback"):
		failures.append("%s: the readback logged %s, not the one line of the proof refused" % [label, str(said)])
	lost_by_proof(gpu, "readback", label, failures)
	seam(gpu, 0, 0)
	doubt(gpu, 0)
	var after := gpu.download_state()
	if before == null or after == null:
		failures.append("%s: the state could not be read before or after" % label)
	else:
		for array_name in LiquidParity.differing(before, after):
			if not SCRATCH_OF_THE_MERGE.has(array_name):
				failures.append("%s: `%s` is not what it was before the call (%s)" % [label, array_name, LiquidParity.compare(before, after)])
	var hold: LiquidReadbackHold = gpu.get(HOLD_MEMBER)
	figures.append(1 if hold.held == null else 0)
	gpu.cleanup()
	return figures


static func proof_answered(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 16, g. Returns, with nothing staged and behind an apply that
	## staged five buffers, [the reads of the proof, the proofs asked, the
	## lines logged, 1 when the solver was not lost, the device's wake
	## word behind the write].
	var figures: Array[int] = []
	var edits := LiquidEdits.new()
	edits.add_set_energy(5, 9999)
	var spawns: Array[Dictionary] = [{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": POOL_AMOUNT, "energy": 5}]
	var on := {"on": true, "x_q": 100_000, "y_q": 100_000, "vel_x_q": 0, "vel_y_q": 1000, "substance": H.WATER, "rate_q": 4096}
	for staged: bool in [false, true]:
		var label := "a proof the device gives, %s" % ("behind an apply's writes" if staged else "with nothing staged")
		var made := stood(pool())
		var gpu: LiquidGpuSolver = made[0]
		var twin: LiquidTwinSolver = made[1]
		if gpu == null:
			failures.append("%s: the solver has no device after setup" % label)
			return []
		var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
		gpu.driver_words()
		if staged:
			twin.apply(edits, spawns, on, 7)
			gpu.apply(edits, spawns, on, 7)
		else:
			twin.run_substeps(0, 1)
			gpu.run_substeps(0, 1)
		var mask := mask_of(twin.state)
		var lines := counter.count()
		doubt(gpu, 1)
		# A read believed behind the wait in doubt: it proves its own buffer and ends no doubt, and what was staged before the wait still waits.
		if gpu.driver_words().size() != LiquidSubstepDriver.WORDS:
			failures.append("%s: the driver's words were not read behind the wait in doubt" % label)
		twin.set_obstacles(mask)
		gpu.set_obstacles(mask)
		figures.append_array([frame.proof_reads(), frame.proofs(), counter.count() - lines, 1 if gpu.lost() == "" else 0])
		var words := gpu.driver_words()
		figures.append(words[LiquidSubstepDriver.D_WOKEN] if words.size() == LiquidSubstepDriver.WORDS else -1)
		same_state(twin.state, gpu, label, failures)
		gpu.cleanup()
	return figures


static func upload_in_doubt(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 16, h. Returns [the proofs asked, the reads and the lines of
	## an upload behind a wait in doubt, 1 when the solver was not lost
	## behind it; the proofs asked once a write behind it has asked one, 1
	## when that write lost the solver, 1 when the device's state was the
	## upload's; then the count's word on the device behind an upload with
	## no wait in doubt, behind one in doubt, behind one whose doubt a
	## proof had ended, and behind one in doubt that follows a load].
	var label := "an upload behind a wait that gave up"
	var made := stood(pool())
	var gpu: LiquidGpuSolver = made[0]
	var twin: LiquidTwinSolver = made[1]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	twin.run_substeps(0, 1)
	gpu.run_substeps(0, 1)
	var other := pool()
	LiquidApplyStates.put(other, 6, H.WATER, LIQUID, 700, 7)
	var reads := gpu.device_reads()
	var lines := counter.count()
	seam(gpu, 0, 1)
	doubt(gpu, 1)
	gpu.upload_state(other)
	var figures: Array[int] = [frame.proofs(), gpu.device_reads() - reads, counter.count() - lines, 1 if gpu.lost() == "" else 0]
	gpu.set_obstacles(mask_of(other))
	figures.append_array([frame.proofs(), 1 if gpu.lost().begins_with("in set_obstacles, a wait for the device took ") else 0])
	lost_by_proof(gpu, "set_obstacles", label, failures)
	seam(gpu, 0, 0)
	doubt(gpu, 0)
	var state := LiquidParity.compare(other, gpu.download_state())
	if state != "equal":
		failures.append("%s, the device's state against the state uploaded: %s" % [label, state])
	figures.append(1 if state == "equal" else 0)
	gpu.cleanup()
	# The count's word: an apply that hands one entry, which its spawn stage takes; then a state uploaded, with the apply's wait in doubt or not.
	var none := LiquidEdits.new()
	var spawns: Array[Dictionary] = [{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": POOL_AMOUNT, "energy": 5}]
	for wait: String in ["short", "in doubt", "in doubt and proved"]:
		made = stood(pool())
		gpu = made[0]
		twin = made[1]
		if gpu == null:
			failures.append("%s: the solver has no device after setup" % label)
			return figures
		frame = gpu.get(FRAME_MEMBER)
		gpu.apply(none, spawns, CellTick.spigot_off(), 3)
		doubt(gpu, 0 if wait == "short" else 1)
		if wait == "in doubt and proved":
			# A mask handed first: its proof is given, so the apply's writes are known taken and none waits when the state goes up.
			gpu.set_obstacles(mask_of(twin.state))
			if gpu.lost() != "" or frame.proofs() != 1:
				failures.append("%s, the count's word behind a proof: the mask's proof was not given (lost `%s`, %d proof(s))" % [label, gpu.lost(), frame.proofs()])
		gpu.upload_state(LiquidParity.copy_of(twin.state))
		doubt(gpu, 0)
		var header := frame.read(LiquidGpuFrame.READBACK, B.RB_SPAWNS_TAKEN + 1)
		figures.append(header[B.RB_SPAWNS_TAKEN] if header.size() == B.RB_SPAWNS_TAKEN + 1 else -2)
		gpu.cleanup()
	# And behind a load: the word the CPU wrote last at the count's place is the save's count, here laid at LOADED_COUNT in the save by hand.
	made = stood(pool())
	gpu = made[0]
	twin = made[1]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return figures
	frame = gpu.get(FRAME_MEMBER)
	var data := gpu.save()
	data["spawns_taken"] = LOADED_COUNT
	gpu.load(data)
	gpu.run_substeps(0, 1)
	doubt(gpu, 1)
	gpu.upload_state(LiquidParity.copy_of(twin.state))
	doubt(gpu, 0)
	var behind_load := frame.read(LiquidGpuFrame.READBACK, B.RB_SPAWNS_TAKEN + 1)
	figures.append(behind_load[B.RB_SPAWNS_TAKEN] if behind_load.size() == B.RB_SPAWNS_TAKEN + 1 else -2)
	gpu.cleanup()
	return figures


static func load_ends_it(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 17, the load that ends a loss. Returns [1 when lost() was ""
	## behind the load, the lines it logged, its reads, 1 when the tick's
	## readback and the state after it were the twin's].
	var label := "a load behind the loss"
	var s := pool()
	LiqCellLists.run(s)
	var made := stood(s)
	var gpu: LiquidGpuSolver = made[0]
	var twin: LiquidTwinSolver = made[1]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var data := gpu.save()
	twin.run_substeps(0, 2)
	gpu.run_substeps(0, 2)
	seam(gpu, 0, 1)
	gpu.read_verdict()
	seam(gpu, 0, 0)
	if data.is_empty() or gpu.lost() == "":
		failures.append("%s: the save before the loss holds %d keys and lost() is `%s`: the clause holds nothing" % [label, data.size(), gpu.lost()])
	var lines := counter.count()
	var reads := gpu.device_reads()
	gpu.load(data)
	twin.load(data)
	var figures: Array[int] = [1 if gpu.lost() == "" and gpu.unusable() == "" else 0, counter.count() - lines, gpu.device_reads() - reads]
	var loaded := LiquidParity.compare(twin.state, gpu.download_state())
	twin.run_substeps(0, SUBSTEPS)
	gpu.run_substeps(0, SUBSTEPS)
	var readbacks := LiquidParity.compare_readbacks(twin.readback(), gpu.readback())
	var state := LiquidParity.compare(twin.state, gpu.download_state())
	if loaded != "equal" or readbacks != "equal" or state != "equal":
		failures.append("%s: the state loaded: %s; the tick's readback: %s; the state after it: %s" % [label, loaded, readbacks, state])
	figures.append(1 if loaded == "equal" and readbacks == "equal" and state == "equal" else 0)
	gpu.cleanup()
	return figures


static func load_reads(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 17, a load's failed reads and an empty save. Returns, for a
	## lost solver whose load's first read fails, for a solver that is not
	## lost with the load's first read failed and with its last, [the
	## reads the load made, the lines it logged]; then, for an empty save
	## handed to a solver that is not lost and to a lost one, [the lines,
	## the reads].
	var figures: Array[int] = []
	var s := pool()
	LiqCellLists.run(s)
	var last := read_names(s).size() - 1
	# [the row, whether the solver is lost before the load, the reads spared, the buffer the loss names]
	var rows: Array = [
		["a lost solver's load, its first read failed", true, 0, LiquidGpuFrame.SCALARS_BUFFER],
		["a load's first read failed", false, 0, LiquidGpuFrame.DRIVER],
		["a load's last read failed", false, last, read_names(s)[last]],
	]
	for row: Array in rows:
		var label: String = row[0]
		var lost_first: bool = row[1]
		var spared: int = row[2]
		var buffer_name: String = row[3]
		var made := stood(s)
		var gpu: LiquidGpuSolver = made[0]
		var twin: LiquidTwinSolver = made[1]
		if gpu == null:
			failures.append("%s: the solver has no device after setup" % label)
			return []
		var data := gpu.save()
		twin.run_substeps(0, 2)
		gpu.run_substeps(0, 2)
		if lost_first:
			seam(gpu, 0, 1)
			gpu.read_verdict()
		var first_loss := gpu.lost()
		var lines := counter.count()
		var reads := gpu.device_reads()
		seam(gpu, spared, 1)
		gpu.load(data)
		figures.append_array([gpu.device_reads() - reads, counter.count() - lines])
		if lost_first:
			if first_loss == "" or gpu.lost() != first_loss:
				failures.append("%s: lost() is `%s`, not the first loss's `%s`" % [label, gpu.lost(), first_loss])
		else:
			lost_in(gpu, "load", buffer_name, ZEROS, label, failures)
		same_state(twin.state, gpu, label, failures)
		gpu.cleanup()
	var empty_line := "LiquidGpuSolver.load: the save is empty (a solver that could not save handed it out); nothing is loaded"
	for lost_first: bool in [false, true]:
		var label := "an empty save handed to a load, the solver %s" % ("lost" if lost_first else "not lost")
		var made := stood(s)
		var gpu: LiquidGpuSolver = made[0]
		var twin: LiquidTwinSolver = made[1]
		if gpu == null:
			failures.append("%s: the solver has no device after setup" % label)
			return []
		if lost_first:
			seam(gpu, 0, 1)
			gpu.read_verdict()
			seam(gpu, 0, 0)
		var loss := gpu.lost()
		var lines := counter.count()
		var reads := gpu.device_reads()
		gpu.load({})
		var said := counter.logged(lines)
		figures.append_array([said.size(), gpu.device_reads() - reads])
		if said.size() != 1 or not said[0].begins_with(empty_line) or gpu.lost() != loss or (loss == "") == lost_first:
			failures.append("%s: the load logged %s and lost() is `%s` where it was `%s`" % [label, str(said), gpu.lost(), loss])
		same_state(twin.state, gpu, label, failures)
		gpu.cleanup()
	return figures


static func allowed_while_lost(failures: PackedStringArray) -> Array[int]:
	## Clause 18. Returns [the methods a lost solver still allows that
	## left the frame's awaited word and the header's stamp as they were,
	## of seven asked; 1 when a load left the stamp, ended the wait and
	## the loss; 1 when an upload did; 1 when a cleanup left no device].
	var label := "what a lost solver still allows"
	var s := pool()
	LiqCellLists.run(s)
	var made := stood(s)
	var gpu: LiquidGpuSolver = made[0]
	var twin: LiquidTwinSolver = made[1]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	var data := gpu.save()
	var figures: Array[int] = []
	for ending_by: String in ["load", "upload_state"]:
		twin.run_substeps(0, 2)
		gpu.run_substeps(0, 2)
		seam(gpu, 0, 1)
		var handed := gpu.readback()
		seam(gpu, 0, 0)
		# The build ran on the device and its read alone failed: the twin makes its readback too, so that the two hold the same merge's scratch.
		twin.readback()
		var awaited: int = frame.get(AWAITED)
		var stamped := stamp(gpu)
		if handed != null or gpu.lost() == "" or awaited == 0 or stamped != awaited:
			failures.append("%s: behind the readback's failed read the solver is lost `%s`, the frame awaits %d and the header holds %d: the clause holds nothing" % [
				label, gpu.lost(), awaited, stamped])
		if ending_by == "load":
			var left := 0
			for method: String in ["lost", "unusable", "table_fault", "download_state", "driver_words", "save", "state_hash"]:
				match method:
					"lost":
						gpu.lost()
					"unusable":
						gpu.unusable()
					"table_fault":
						gpu.table_fault()
					"download_state":
						gpu.download_state()
					"driver_words":
						gpu.driver_words()
					"save":
						gpu.save()
					"state_hash":
						gpu.state_hash()
				var awaits: int = frame.get(AWAITED)
				if awaits == awaited and stamp(gpu) == awaited:
					left += 1
				else:
					failures.append("%s: behind %s the frame awaits %d and the header holds %d, not %d and %d" % [label, method, awaits, stamp(gpu), awaited, awaited])
			figures.append(left)
			gpu.load(data)
			twin.load(data)
		else:
			gpu.upload_state(LiquidParity.copy_of(twin.state))
		var behind: int = frame.get(AWAITED)
		var ended := behind == 0 and stamp(gpu) == awaited and gpu.lost() == ""
		if not ended:
			failures.append("%s: behind %s the frame awaits %d, the header holds %d where the build stamped %d, and lost() is `%s`" % [
				label, ending_by, behind, stamp(gpu), awaited, gpu.lost()])
		figures.append(1 if ended else 0)
		same_state(twin.state, gpu, "%s, behind %s" % [label, ending_by], failures)
	gpu.cleanup()
	figures.append(1 if not gpu.available() and gpu.unusable() == "the solver has no device" else 0)
	return figures


static func refused_upload(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 19. Returns [the lines an upload the frame refuses logged on
	## a lost solver, 1 when the loss was the same behind it].
	var label := "an upload the frame refuses, on a lost solver"
	var made := stood(pool())
	var gpu: LiquidGpuSolver = made[0]
	var twin: LiquidTwinSolver = made[1]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	seam(gpu, 0, 1)
	gpu.read_verdict()
	seam(gpu, 0, 0)
	var loss := gpu.lost()
	var lines := counter.count()
	gpu.upload_state(LiquidState.new(5, 5, twin.state.sub_cap))
	var said := counter.logged(lines)
	if said.size() != 1 or not said[0].begins_with("LiquidGpuSolver.upload_state: the state is 5x5 with "):
		failures.append("%s: the upload logged %s, not the one line of its refusal" % [label, str(said)])
	var figures: Array[int] = [said.size(), 1 if loss != "" and gpu.lost() == loss else 0]
	same_state(twin.state, gpu, label, failures)
	gpu.cleanup()
	return figures


static func ran_and_sleeps(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 20. Returns [the verdict, the substeps run and skipped the
	## solver reads before the loss, then behind it, the lines the three
	## logged behind it].
	var label := "the driver's three reads on a pool that ran and sleeps"
	var made := stood(pool())
	var gpu: LiquidGpuSolver = made[0]
	var twin: LiquidTwinSolver = made[1]
	if gpu == null:
		failures.append("%s: the solver has no device after setup" % label)
		return []
	for _tick in range(4):
		twin.run_substeps(0, SUBSTEPS)
		gpu.run_substeps(0, SUBSTEPS)
	var figures: Array[int] = [1 if gpu.read_verdict() else 0, gpu.substeps_run(), gpu.substeps_skipped()]
	var asleep: bool = twin.get(LiquidParity.TWIN_ASLEEP)
	var of_twin: Array[int] = [1 if asleep else 0, twin.substeps_run(), twin.substeps_skipped()]
	if figures != of_twin:
		failures.append("%s: before the loss [verdict, run, skipped] is %s, the twin's %s" % [label, str(figures), str(of_twin)])
	seam(gpu, 0, 1)
	gpu.driver_words()
	seam(gpu, 0, 0)
	var lines := counter.count()
	figures.append_array([1 if gpu.read_verdict() else 0, gpu.substeps_run(), gpu.substeps_skipped(), counter.count() - lines])
	gpu.cleanup()
	return figures


static func tick_on_the_device(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 21. Returns [1 when the tick's one message was the loss's,
	## 1 when the index, the world's hash, the events queued and the
	## readback the bridge holds stayed, the reads, the dispatches and the
	## lines of the call; 1 when the tick's hash behind it was the world's
	## folded with 0 at both askings, the lines the two askings logged;
	## the dispatches and the lines of the substeps asked for behind it;
	## the lines of a second tick, 1 when its message was the same].
	var label := "a tick on the device, its readback's read failed"
	var t := L.golden_setup()
	L.run_to_hash_point(t, 5)
	var gpu := LiquidGpuSolver.new()
	var g := L.loaded(t, "", null, gpu)
	if not gpu.available():
		failures.append("%s: the solver has no device after setup" % label)
		return []
	t.run_substeps()
	g.run_substeps()
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	var words := B.read_words(frame.grid_cells())
	var world_before := g.world.state_hash()
	var index_before := g.tick_index
	var held_before := 0 if g.bridge.readback == null else g.bridge.readback.get_instance_id()
	var pending_before := g.pending.size()
	var lines := counter.count()
	var reads := gpu.device_reads()
	var recorded := gpu.dispatches_recorded()
	seam(gpu, 0, 1)
	g.run_tick()
	seam(gpu, 0, 0)
	var said := counter.logged(lines)
	var message := "tick %d did not run: the solver is lost: in readback, the read of %d words of `readback` brought 0 in its word %d where " % [index_before, words, B.RB_NONCE]
	var told := g.messages.size() == 1 and g.messages[0].begins_with(message) and g.messages[0] == "tick %d did not run: %s" % [index_before, gpu.unusable()]
	if not told:
		failures.append("%s: the tick's messages are %s, not the one line `%s...`" % [label, str(g.messages), message])
	lost_in(gpu, "readback", LiquidGpuFrame.READBACK, ZEROS, label, failures)
	var stayed := (g.tick_index == index_before and g.world.state_hash() == world_before and g.pending.size() == pending_before
		and (0 if g.bridge.readback == null else g.bridge.readback.get_instance_id()) == held_before)
	if not stayed:
		failures.append("%s: the index went from %d to %d, the events queued from %d to %d, or the world's hash or the bridge's readback moved" % [
			label, index_before, g.tick_index, pending_before, g.pending.size()])
	var figures: Array[int] = [1 if told else 0, 1 if stayed else 0, gpu.device_reads() - reads, gpu.dispatches_recorded() - recorded, said.size()]
	lines = counter.count()
	var folded := FixedMath.fnv1a64(g.world.state_hash(), 0)
	var hashes: Array[int] = [g.state_hash(), g.state_hash()]
	if hashes != [folded, folded] or not g.bridge.waiting.is_empty():
		failures.append("%s: the tick's hash behind it is %s, not twice the world's folded with 0, %d (nothing waits: %s)" % [
			label, str(hashes), folded, str(g.bridge.waiting.is_empty())])
	figures.append_array([1 if hashes == [folded, folded] else 0, counter.count() - lines])
	lines = counter.count()
	recorded = gpu.dispatches_recorded()
	g.run_substeps()
	figures.append_array([gpu.dispatches_recorded() - recorded, counter.count() - lines])
	lines = counter.count()
	var first_message := g.messages[0] if g.messages.size() == 1 else ""
	g.run_tick()
	figures.append_array([counter.count() - lines, 1 if g.messages.size() == 1 and g.messages[0] == first_message and first_message != "" else 0])
	gpu.cleanup()
	return figures


static func check_named_behind_an_apply(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 22. Returns [the lines the readback logged, 1 when the
	## readback it handed out was the twin's, the lines read_verdict
	## logged on a solver stood the same way].
	var figures: Array[int] = []
	var live := "the device holds more particles than the dispatches covered"
	var none := LiquidEdits.new()
	var spawns: Array[Dictionary] = [{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": POOL_AMOUNT, "energy": 5}]
	for by_readback: bool in [true, false]:
		var label := "the check a fault's line names behind an apply that ran, read by %s" % ("a readback" if by_readback else "read_verdict")
		var made := stood(pool())
		var gpu: LiquidGpuSolver = made[0]
		var twin: LiquidTwinSolver = made[1]
		if gpu == null:
			failures.append("%s: the solver has no device after setup" % label)
			return []
		twin.apply(none, spawns, CellTick.spigot_off(), 3)
		gpu.apply(none, spawns, CellTick.spigot_off(), 3)
		var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
		drv.live = 2
		gpu.run_substeps(0, 1)
		var lines := counter.count()
		var wanted := ""
		if by_readback:
			var handed := gpu.readback()
			var same := "none" if handed == null else LiquidParity.compare_readbacks(twin.readback(), handed)
			wanted = "LiquidGpuSolver: a call of substeps was halted: %s (its opening check covered 2 particles, the device holds 4); no stage ran from the fault on" % live
			var said := counter.logged(lines)
			if said.size() != 1 or not said[0].begins_with(wanted) or same != "equal":
				failures.append("%s: it logged %s, not `%s`; the readback against the twin's: %s" % [label, str(said), wanted, same])
			figures.append_array([said.size(), 1 if same == "equal" else 0])
		else:
			gpu.read_verdict()
			wanted = "LiquidGpuSolver: an apply was halted: %s (its opening check covered 3 particles, the device holds 4); no stage ran from the fault on" % live
			var said := counter.logged(lines)
			if said.size() != 1 or not said[0].begins_with(wanted):
				failures.append("%s: it logged %s, not `%s`" % [label, str(said), wanted])
			figures.append(said.size())
		gpu.cleanup()
	return figures


static func halted_apply_without_entries(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 11, the apply that hands no entry. Returns [the count the
	## readback before the halted apply reports on the halting twin and on
	## the device, the count behind it on both, the count a save made then
	## holds on both, the lines the boundary behind it logged, 1 when the
	## device's state, the world's hash and the two builds' messages were
	## the halting twin's].
	var label := "the boundary behind a halted apply that handed no entry"
	var halting := HaltingTwinSolver.new()
	var model: CellTick = U._pool_tick(halting, U.LAID, POOL_AMOUNT)
	var laid := LiquidTwinSolver.new()
	var start: CellTick = U._pool_tick(laid, U.LAID, POOL_AMOUNT)
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), 42)
	if not gpu.available():
		failures.append("%s: the solver has no device after setup" % label)
		return []
	LiquidParity.stand_at(gpu, laid)
	var g := CellTick.new(start.world, start.props, Vessel.new())
	g.solver = gpu
	U._boundary_with_paints(model)
	U._boundary_with_paints(g)
	var model_second := L.build(model)
	var second := L.build(g)
	var figures: Array[int] = [model.bridge.readback.spawns_taken, g.bridge.readback.spawns_taken]
	model.world.spawn_requests.clear()
	g.world.spawn_requests.clear()
	halting.halt_next = true
	model.bridge.apply(halting, 1, CellTick.spigot_off())
	var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
	drv.live = 1
	g.bridge.apply(gpu, 1, CellTick.spigot_off())
	var lines := counter.count()
	var model_third := L.build(model)
	var third := L.build(g)
	var said := counter.logged(lines)
	var fault_line := "LiquidGpuSolver: an apply was halted: the device holds more particles than the dispatches covered (its opening check covered 1 particles, the device holds %d); no stage ran from the fault on" % U.LAID
	if said.size() != 1 or not said[0].begins_with(fault_line):
		failures.append("%s: the boundary logged %s, not the one line `%s`" % [label, str(said), fault_line])
	figures.append_array([model.bridge.readback.spawns_taken, g.bridge.readback.spawns_taken])
	var state := LiquidParity.compare(halting.state, gpu.download_state())
	var model_saved: int = halting.save().get("spawns_taken", -2)
	var saved: int = gpu.save().get("spawns_taken", -2)
	figures.append_array([model_saved, saved, said.size()])
	var same := state == "equal" and g.world.state_hash() == model.world.state_hash() and second == model_second and third == model_third
	if not same:
		failures.append("%s: the device's state against the halting twin's: %s; the worlds' hashes %d and %d; the messages %s and %s, then %s and %s" % [
			label, state, g.world.state_hash(), model.world.state_hash(), str(second), str(model_second), str(third), str(model_third)])
	figures.append(1 if same else 0)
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
	var fault := LiquidSubstepDriver.FAULT_LIVE
	# [the clause, what its figures are, the figures, the figures expected]
	var figures: Array = [
		["1, zeros", "[reads, dispatches, lines, the stamp is the word awaited, the buffer read again is the twin's]", zeros[2], [1, 8, 1, 1, 1]],
		["1, an earlier word", "[reads, dispatches, lines, the stamp is the word awaited, the buffer read again is the twin's]", stale[2], [1, 8, 1, 1, 1]],
		["2", "[lines of the first round, of the second, dispatches, reads, every value neutral]", refusals, [13, 0, 0, 0, 1]],
		["3", "[lost() is \"\", lines, the tick is the twin's, the refusals of two applies once lost again]", ended, [1, 0, 1, 1]],
	]
	for form: bool in [false, true]:
		var by := ", an earlier word" if form else ", zeros"
		figures.append(["4" + by, "[dispatches, reads, lines, the tick stayed]", sync_read(form, counter, failures), [0, 1, 1, 1]])
		figures.append(["5" + by, "[neutral, lines] for each of the four, then [a readback held and the rest known before the loss, neither behind it]",
			words_reads(form, counter, failures), [1, 1, 1, 1, 1, 1, 1, 1, 1, 1]])
		figures.append(["6" + by, "[lines, the device's fault word, the solver's count, reads, dispatches] by read_verdict, by a readback, before an apply, by a download and by substeps_run",
			fault_read(form, counter, failures),
			[2, fault, 1, 2, 0, 2, fault, 1, 2, 8, 2, fault, 1, 2, 0, 2, fault, 1, 2, 0, 2, fault, 1, 2, 0]])
		figures.append(["7" + by, "[the count behind the failed read, the cover held, lines; the count with no failure, the twin's]",
			live_read(form, counter, failures), [0, 52, 1, 4, 4]])
		figures.append(["10" + by, "[the save is the twin's, the hash is the twin's, the save behind a failed read, the hash behind one, lines]",
			save_and_hash(form, counter, failures), [1, 1, 0, 0, 2]])
	figures.append_array([
		["6, the check named", "[lines behind an opening check alone, behind an apply, behind an opening check alone at a count the device outgrew before a clean read]",
			checks_by_read(counter, failures), [1, 1, 1]],
		["8", "[reads, buffers named, refused one by one, with the rest failed, under an earlier word, lines]", download_reads(counter, failures),
			[DOWNLOAD_READS, DOWNLOAD_READS, DOWNLOAD_READS, 1, 2, DOWNLOAD_READS + 3]],
		["9", "[the slow road's reads, readbacks refused, lines, refused under an earlier word, readbacks counted slow behind the first, behind all]",
			slow_road_reads(counter, failures), [SLOW_READS, SLOW_READS - 1, SLOW_READS - 1, 2, 1, 1 + SLOW_READS - 1 + 2]],
		["11", "[the count reported, rows handed again, their amount, lines, the halting twin's state, world and messages, two stamps, the count a save holds]",
			halted_apply(counter, failures), [0, 8, 24_044, 1, 1, 1, 0]],
		["11, no entry handed", "[the count before the halted apply on the twin and the device, behind it on both, in a save on both, lines, the halting twin's state, world and messages]",
			halted_apply_without_entries(counter, failures), [2, 2, 0, 0, 0, 0, 1, 1]],
		["12", "[a readback handed out first, the bytes of the two reads no build reached, their lines, the save behind an upload whole, not lost]",
			unreached_build(counter, failures), [1, 0, 0, 2, 1, 1]],
		["13", "[the words the device holds at the seal behind four reads are the row's from 1]", plain_words(failures), [1, 1, 1, 1]],
		["14", "[no state handed out, lines, not lost, reads, unusable() the range's, dispatches and lines of the substeps and the readback behind it, the readback null, usable behind an upload; by a readback: null, lines, reads, not lost and unusable() the range's, dispatches of the substeps behind it]",
			answered_out_of_range(counter, failures), [1, 1, 1, 2, 1, 0, 2, 1, 1, 1, 2, 3, 1, 0]],
		["15", "[stamps, dispatches of the plan, reads, buffers a write waits on, lines; the proof's reads, the reads of the write that asked it, proofs, not lost]",
			read_stages_nothing(counter, failures), [2 + DOWNLOAD_READS, 0, 2 + DOWNLOAD_READS, 0, 0, 2, 0, 1, 1]],
		["16, a to c", "[dispatches, the method's reads, the proof's reads, lines, proofs] by set_obstacles, by an apply and by a stage of the apply alone",
			refused_writes(counter, failures), [0, 0, 1, 1, 1, 0, 1, 1, 1, 1, 0, 0, 1, 1, 1]],
		["16, d", "[batches, dispatches, reads, the proof's reads, lines, proofs, the edits' buffer holds the first batch, the state is the twin's behind it]",
			refused_batch(counter, failures), [2, 1 + 5 + 1, 0, 1, 1, 1, 1, 1]],
		["16, e", "[lines, the device's fault word, the solver's count, reads, the proof's reads, dispatches, proofs]", refused_clearing(counter, failures),
			[2, fault, 3, 2, 1, 0, 1]],
		["16, f", "[no readback, lines, reads, the proof's reads, proofs, none held]", refused_write_back(counter, failures), [1, 1, SLOW_READS, 1, 1, 1]],
		["16, g", "[the proof's reads, proofs, lines, not lost, the wake word] with nothing staged and behind an apply's writes",
			proof_answered(counter, failures), [2, 1, 0, 1, 1, 5, 1, 0, 1, 1]],
		["16, h", "[proofs, reads, lines, not lost behind the upload; proofs, lost in set_obstacles, the state the upload's; the count's word with no doubt, in doubt, behind a proof given, in doubt behind a load]",
			upload_in_doubt(counter, failures), [0, 0, 0, 1, 1, 1, 1, 1, B.RB_NOT_TAKEN, 1, LOADED_COUNT]],
		["17, the load", "[lost() is \"\", lines, reads, the state loaded and the tick behind it are the twin's]", load_ends_it(counter, failures),
			[1, 0, DOWNLOAD_READS - 1, 1]],
		["17, its reads", "[reads, lines] of a lost solver's load with its first read failed, of a load's first and last; [lines, reads] of an empty save, not lost and lost",
			load_reads(counter, failures), [1, 1, 1, 1, DOWNLOAD_READS, 1, 1, 0, 1, 0]],
		["18", "[methods of seven that left the awaited word and the stamp, a load left the stamp and ended the wait, an upload did, a cleanup left no device]",
			allowed_while_lost(failures), [7, 1, 1, 1]],
		["19", "[lines, the loss the same]", refused_upload(counter, failures), [1, 1]],
		["20", "[verdict, run, skipped] before the loss and behind it, then the lines behind it", ran_and_sleeps(counter, failures), [1, 42, 6, 0, 0, 0, 3]],
		["21", "[the message, nothing moved, reads, dispatches, lines; the hash folds 0 twice, its lines; the substeps' dispatches and lines; a second tick's lines, its message the same]",
			tick_on_the_device(counter, failures), [1, 1, 1, 8, 1, 1, 1, 0, 1, 0, 1]],
		["22", "[lines by a readback, its readback the twin's, lines by read_verdict]", check_named_behind_an_apply(counter, failures), [1, 1, 1]],
	])
	OS.remove_logger(counter)
	# A row whose figures are empty compared nothing (Task F9's context, item 8): the rows compared are counted, and the test
	# fails unless every row of the list compared figures.
	var compared := 0
	for row: Array in figures:
		var got_figures: Array = row[2]
		if not got_figures.is_empty():
			compared += 1
		if str(row[2]) != str(row[3]):
			failures.append("%s: %s = %s, not %s" % [String(row[0]), String(row[1]), str(row[2]), str(row[3])])
	if compared != figures.size() or compared == 0:
		failures.append("%d of the %d clause rows compared figures" % [compared, figures.size()])
	var ok := failures.is_empty() and compared == figures.size() and compared > 0
	var msg := "expected a failed read at each read of the solver to be found, taken for nothing and written back from never, as zeros and under an earlier word (the readback's, 8 dispatches and one read; a lost solver's 13 refusals once each; the loss ended by an upload and by a load; the reads before an apply, of the driver's words, behind a fault, of the live count, of a download's %d reads one by one, of the slow road's %d, of a save, a hash and a load); a read to stage nothing and no write to be staged behind a wait that gave up; the boundary behind a halted apply, a buffer no build reached, the word of each plain read, a state out of range, what a lost solver still allows and a tick on the device; %d clause rows, %d of them compared, %d difference(s): %s" % [
		DOWNLOAD_READS, SLOW_READS, figures.size(), compared, failures.size(), "; ".join(failures.slice(0, 8))]
	return {"name": TEST_NAME, "pass": ok, "msg": msg, "differences": failures}
