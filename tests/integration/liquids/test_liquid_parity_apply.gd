class_name TestLiquidParityApply
extends RefCounted
## Integration test, windowed (liquids design 2026-11-02, sections 3 step
## 4, 5, 6.4 and 7.3; exact P2, P3, P5, S1, S6; rulings R29, R108 and R120;
## plan Task 21b): the stages of the boundary's apply on the device, each
## alone against the twin's stage and word for word, whole applies against
## the twin's apply on states laid by hand, what a fault does to an
## apply, what the range checks refuse, and the rule under which an apply
## is not dispatched. Headless there is no device and the test is skipped
## with a counted SKIP line (LiquidParity.device_or_skip), never a silent
## pass. No hash and no figure of a law is pinned: every comparison of a
## state is LiquidParity.compare of the twin's with the one read back.
## The apply under CellTick, tick after tick, is
## test_liquid_parity_boundary.gd's.
##
## The states are LiquidApplyStates' (its header lists the cases and
## what each was laid for; tests/unit/test_liquid_apply_pack.gd proves
## headless that the twin runs each, that together they show the things
## LiquidApplyStates.MUST_SEE and SIZED_MUST_SEE name, which is what they
## were laid for and not every branch the stages have (a branch no case
## meets is found by a mutant that survives), and that the forms the
## stages are written in equal the twin). Clause 1 runs 508 cases
## (CASES): the thirty-four of cases(); the size rule's sixty-five
## (sized_cases), the stage alone; the 400 drawn states of the sized walk
## (drawn_sized: slivers, particles above SIZE_MAX_Q, credits across
## their range), the stage alone, a failing one named "sized drawn n" as
## the headless test names it; and the width box's nine boundaries at
## which the live count rises (box_cases, ruling R288), whole applies
## (the settling plan's Task 17, when the stage took the size rule).
##
## The lone clause (S33 of settling amendment 3; rulings R401 and R421:
## a liquid particle alone of its key in its cell, of two slivers or more,
## not in flight, is divided) is in the twin's division walk and its
## device form in GDScript (LiquidApplyPack) since the amendment's Task
## F6, and in the tree's liq_merge_split.glsl since its Task F8; between
## the two the parity was unequal on the states where the clause acts.
## Those states: split_axes and split_axes_wide (cell 35's spawned
## particle), the eighteen size_rule_lone_* cases of sized_cases and its
## sized_lone_over_a_denser_majority (the lone water the clause divides
## over a denser majority; sized_lone_over_a_lighter_majority, which the
## clause leaves in flight, holds the stage's density test), the drawn
## states that lay a lone particle the clause divides, and the box's
## boundaries at the ticks 4, 5 and 6. The box's count, 9, is the flat
## law's replay (apply_box_boundaries_replayed; 12 under the stage's
## first law).
##
## The quiet part: the engine logs nothing through clauses 1 to 3.
## 1. Stage by stage (LiquidGpuSolver.run_boundary_stage) and whole apply
##    by whole apply (apply), over stale slots. For each case a solver of
##    its shape at its seed takes, first, the case's state with every
##    particle slot past its live count filled with words that are none
##    of them 0 (LiquidParity.stale_fill: slots that look alive, as a
##    compaction leaves them), then the tick and the state itself
##    (stand_at); the slots past `live` are read back and hold the
##    filler's words (the premise). The stage runs, the twin's beside it
##    (LiquidApplyStates.run_twin), and the state read back is the twin's
##    in every array and scalar; the count of spawn entries taken, read
##    from the device's word through the save, is the twin's; the
##    driver's wake word is 1 exactly when the twin's stage woke the
##    solver (a merge or a split; for a whole apply the CPU's three terms
##    too); and the solver's live count, read when it is asked, is the
##    twin's. The slots past the new live count hold what they held (the
##    range of every dispatch over the particles, and of every append):
##    after the edits the filler; after a compaction the words the slots
##    from the survivors' count to the old count held before it, then the
##    filler (a compaction copies the survivors and writes nothing past
##    them); after the spawns and after the splits the filler past the
##    last particle appended, whose every word was written. And after a
##    compaction the buffer the survivors are gathered in (`moved`) holds
##    nothing past them (the source review's M2): a slot past the old
##    live count that looks alive gathers nothing, so the words there are
##    the zeros a solver's setup left. Four of the cases have such slots
##    under a compaction that drops a particle. A case's solvers are set
##    up on the case's own substance table (LiquidApplyStates: the
##    fixture's, and for the dense cell's two cases a table with a liquid
##    at the registry's ceiling, whose energies' products with a fine
##    mass pass 63 bits: the safety item's part 1 on a device).
## 2. The rule of ruling R120 (3) on the device, by applies made on both
##    sides: on three particles of 20_000 in one cell, a pool with nothing
##    to mend, merge or split (small_pool says why), twelve applies, the
##    dispatches and the reads each costs the device taken around the call
##    alone:
##      a  nothing handed, the first apply after the state went up:
##         dispatched, 21 (LiquidDispatchPlan: the opening check and
##         APPLY_STAGES);
##      b  nothing handed, the driver's words read since: none;
##      c  nothing handed and an event that is off with another nozzle:
##         none, and the device's spigot words are the event's;
##      d  an energy edit: 27, with the cell lists and the edits' stage;
##      e  nothing handed, and nothing read since d: none, by a read of
##         the apply's own (d left the verdict unknown, so the apply reads
##         the driver's words first, which is what tells it that the pool
##         rests: the one read the twelve applies make; a tick's readback
##         stands there, and its apply reads nothing);
##      f  nothing handed, the words read: none;
##      g  one spawn request: 21;
##      h  nothing handed, the words read, the wake of g standing: 21;
##      i  nothing handed after the twin's state went up again, not
##         woken, and the words were read: 21 (the state was replaced);
##      j  nothing handed and an event that is on, the words read: none,
##         and the wake word is 1, as the twin is woken;
##      k  a remove of 700 of the cell's water, 80_000 with what g
##         spawned: 27;
##      l  nothing handed and the event of j again, after the twin's
##         state went up with its spigot set off by hand: 21, and the
##         device's spigot words are the event's (what the device holds
##         after an upload is the state's spigot, not the last event).
##    After each the state is the twin's. Then the cover: after g the
##    solver holds a cover of the live count; live_count() reads the
##    device once and answers the twin's count, and asked again reads
##    nothing. And a pool woken by a remove runs (design 6.4): from the
##    state uploaded asleep once more, its spigot off, and the words
##    read, a remove of 700 of the 79_300 the cell holds is applied on
##    both, the wake word is 1, and a call of two substeps runs both of
##    them on the twin and on the device, the states equal after it,
##    where a solver left asleep would have skipped the call. And a pool
##    asleep that a split wakes (ruling R29): one particle above the spawn
##    amount, uploaded asleep, the words read; an apply that hands
##    nothing splits it on both, the device's stage sets the wake word,
##    and a call of two substeps runs both on the twin and on the device:
##    the CPU, which handed nothing that wakes, does not take the pool for
##    asleep after an apply it dispatched. And a stage of the apply run
##    alone marks the driver as an apply does (the source review's M3):
##    the same particle, its cell lists built, uploaded asleep, the words
##    read; the merge and split run alone (run_boundary_stage) splits it
##    and its stage sets the wake word, the twin's stage beside it with
##    the twin woken as its apply wakes on a split; a call of two
##    substeps is recorded and runs both on the device as on the twin,
##    where a solver that still took the pool for asleep would have
##    skipped the call over a device that is woken. And the boundary does
##    not sleep (ruling R120 (4)): a pool uploaded asleep with a dead particle
##    before three live ones in a cell and no cell lists (a state laid by
##    hand) takes an energy edit; the apply's 27 dispatches run on a
##    device whose every substep would be slept through, the cell lists
##    before the edits (else the edit finds no particle) and the ones
##    after the compaction (else they name the slots as they were), the
##    wake word stays 0 (no wake on an energy edit) and the state is the
##    twin's.
## 3. A whole apply whose edits pass the buffer's room (the case
##    edits_two_batches as an apply): two batches, the second written
##    behind a submit, the state the twin's. And the items of a batch
##    are the batch's own (the stale-slot shape, in the edits' buffer):
##    an apply with an energy for each of three cells, then one with a
##    remove, an add and an energy of the first cell alone. The second
##    batch has one item and three rows, and the two items the first
##    left behind it in the buffer would each find a row of it; both
##    applies leave the twin's state. And a list longer than the pool,
##    its tail handed again in the bridge's order (rulings R108 and R137;
##    the safety item's part 3 and its fix round). A 4x4 pool of 256
##    slots with 250 particles laid, six slots free, takes on both sides
##    an apply with a remove of cell 0's whole water, sixteen particles,
##    and two requests of water (tail_requests): 29 cells and 5 quanta
##    into cell 3, 30 entries (30_408_709 = 30 * 1_013_623 + 19, so the
##    ranks 0 to 18 hold 1_013_624 and the rest 1_013_623; the energy
##    99_999 = 30 * 3333 + 9, so the ranks 0 to 8 hold 3334 and the rest
##    3333), and 270 cells and 7 quanta into cell 5, 271 entries
##    (283_115_527 = 271 * 1_044_706 + 201, so the ranks 0 to 200 hold
##    1_044_707 and the rest 1_044_706; the energy 1_000_003 = 271 * 3690
##    + 13, so the ranks 0 to 12 hold 3691 and the rest 3690). Of the 301
##    entries the CPU's side forms the first 256 and no more, cell 3's
##    thirty and cell 5's ranks 0 to 225. The compaction frees sixteen
##    slots and the pool takes 22, cell 3's ranks 0 to 21. Each side then
##    reads its readback, takes the count of entries taken from it and
##    forms from its own count what the bridge hands at its next apply
##    (tail_of). The rows are the ones the bridge keeps waiting, formed
##    by the functions it forms them with: the entries from the sixth on
##    of the first 256, a row each, the six before them having been sure
##    of a slot, then the rest of cell 5's request as one row, its ranks
##    226 to 270, 45 parts of 1_044_706 at 3690, 47_011_770 at 166_050;
##    less the 22 - 6 = 16 rows the count says were taken: 235 rows. And
##    they stand in the order the bridge's apply hands a world's requests
##    in, by the world's own sort (CellWorld.sort_spawn_requests: cell,
##    substance, kind, amount, energy): cell 3's ranks 22 to 29, eight
##    rows of 1_013_623 at 3333; then of cell 5 the 25 rows of 1_044_706
##    at 3690 (its ranks 201 to 225), the 188 of 1_044_707 at 3690 (ranks
##    13 to 200), the 13 of 1_044_707 at 3691 (ranks 0 to 12) and the
##    rest row. A second apply hands that list with a remove of cell 1's
##    sixteen: 16 more are taken, the eight of cell 3 and the first eight
##    of cell 5, and the last sixteen particles of each side's state are
##    read for them (TAIL_SECOND): 8 in cell 3, 8 * 1_013_623 = 8_108_984
##    at 8 * 3333 = 26_664, and 8 in cell 5, 8 * 1_044_706 = 8_357_648 at
##    8 * 3690 = 29_520. The states are equal after each apply and the
##    readbacks between them. What each figure holds by itself: the rows
##    handed again are the bridge's functions' arithmetic (a rest row
##    left out reads 234 with every other figure as it is); the second
##    apply's sixteen tell the order (in the order the entries were
##    formed, cell 5's eight would be its ranks 0 to 7, 8_357_656 at
##    29_528) and the count (a device whose count were 23 is handed seven
##    rows of cell 3 and spawns seven and nine, another state). What the
##    clause does not tell apart: a world's sort that ordered a cell's
##    requests by amount downward, which the unit test's runs alone see
##    (the rest row then stands first of cell 5's, and its first eight
##    entries carry the amounts and the energies of the smallest rows',
##    47_011_770 being 45 times 1_044_706 and 166_050 45 times 3690, so
##    the figures of the second apply's sixteen do not move), and a sort
##    that ignored the cell, which leaves this list as it is (its runs
##    rise in amount with their cells); the world's order itself is the
##    cell passes' tests' to hold (tests/unit/test_handoff_pass.gd), and
##    this clause holds that the tail goes in it. The twin's half is held
##    headless by tests/unit/test_liquid_apply_pack.gd
##    (apply_tail_in_the_bridges_order: tail_twin).
##
## The loud part: each fault is an error the engine logs (the run prints
## them: they are the test's own), counted line by line.
## 4. A fault a call left (ruling R120 (4)). The solver's count is set to
##    1 behind it over three particles and a call of one substep is
##    recorded: the opening check halts it. The apply that follows reads
##    the driver's words first, reports the fault, one line, and clears
##    it, and then runs whole: the state is the twin's apply on the state
##    as it went up.
## 5. The apply's own opening check. With the verdict known and the count
##    set to 1 behind the solver, an apply is recorded over one slot: its
##    opening check finds the device holding more and every stage of it
##    returns at once, so the state comes back as it went up; the read is
##    one error; the same apply made again runs and equals the twin's.
##    The state gives every stage something to do, so that one that ran
##    under the fault would show: a dead particle before three live ones
##    in a cell (the compaction), a particle above the spawn amount in
##    another (the split), the cell lists of both built (the edits and
##    the merge walk them, and the lists' own stages are halted with the
##    rest), an energy edit and a spawn request.
##    And the rule does not rest on an apply that a fault halted (plan
##    Task 21b's fix round 1: the source review's I1, the tests review's
##    Important 4; fault_then_nothing). The apply that its own opening
##    check halts hands nothing and records its 21 dispatches; the fault
##    is read, one error, by one read of the driver's words or by two (the
##    second finds the fault cleared, the count where it was and the wake
##    clear: all the rule asks of a pool at rest); then an apply that
##    hands nothing is dispatched, 21, and the state is the twin's one
##    apply of that tick on the state as it went up: the dead slot dropped
##    and the large particle split. A halted apply is lost (ruling R127),
##    so the twin makes the one apply the device runs. And in a tick's own
##    calls (fault_in_a_tick), where the second read is the readback's
##    slow road's: a pool of 67 slots, one of them dead, asleep and read
##    (built on both); the count set to 1; an apply with an energy edit
##    (halted and lost: the twin makes none); the tick's twelve substeps
##    (the call's opening check finds the count short again, the cover
##    being 1 + 3 * 16 = 49: halted; the twin, asleep, skips its call);
##    the readback, which reads the fault with the driver's words, one
##    error, which names the apply and the count its opening check
##    covered, 1, beside the device's 67 (ruling R140 of 2026-11-12: the
##    first check since the words were last read, not the tick's call
##    behind it with the cover the apply left), and, the buffer not being
##    whole, reads the state back and with it the words again: the slow
##    road, told by the solver's own count of the readbacks that took it
##    (LiquidGpuSolver.readbacks_slow grows by one; the reads do not tell
##    the roads apart, since a readback behind a fault reads the scalars
##    beside the buffer whichever road it then takes, and with an apply
##    that handed nothing in the halted one's place the readback is the
##    held one and the count stands: the safety item's part 3); then an
##    apply that hands nothing:
##    dispatched, 21. The tick after it records its substeps and its
##    readback, 1 + 12 * 93 + 8 = 1125 dispatches and one read (the
##    opening check, twelve substeps of 93 dispatches each, the settle
##    stage's 28 among them since settling amendment 3's Task F9, and
##    the readback's 8; the device sleeps
##    through the substeps, the read shows the pool at rest on the apply
##    that did run, and the apply is not dispatched); the tick after
##    that records nothing and reads nothing. The readbacks are the twin's
##    at every one of them and the state at the end is the twin's, the
##    dead slot gone.
## 6. What the range checks refuse: an apply with an edit off the grid,
##    one with a spawn request of the empty substance and one with an
##    event that is on with no substance each log one line that names the
##    fault and apply nothing: no dispatch is recorded, the state and the
##    tick stay.
## And the costs, after the faults; nothing is logged through them.
## 7. The apply at the sandbox's size and the stages in a crowded cell
##    (ruling R120 (5)), each timed and each held to the twin:
##    - at 96x72 with the sandbox's state (LiquidParityScenes.
##      sandbox_state), an apply that hands nothing and an apply with an
##      energy edit for every cell that holds liquid: 21 and 27
##      dispatches, the state after each the twin's;
##    - a tick at rest at that size (design 6.4; ruling R120 (3)): the
##      sandbox's pool at the apply's fixed point goes up asleep, takes
##      one apply and one readback, and then four ticks, each an apply
##      that hands nothing, a call of two substeps and a readback, record
##      no dispatch and make no read, the state the twin's, which ran the
##      same calls and slept through its substeps;
##    - the crowd (LiquidApplyStates.crowd_cases), a 16x16 grid's whole
##      pool of 4096 particles in one cell: the edits, the compaction,
##      the spawns, the walk on one key (4096 slivers: since the stage
##      took the size rule, 4095 mend joins into the first particle and
##      no merge) and on particles at the spawn amount; and the merge's
##      longest search, a crowd with no pair, by the amounts and by the
##      keys, at 512 and at 1024 particles (the search is the square of
##      the count, and at 4096 it outlasts the driver's wait for the
##      device; the keys' crowd is of slivers, so the mend's two scans
##      weigh every pair as well, n * n steps beside the merge's n * (n -
##      1) / 2); each stage alone and the state after it the twin's
##      sized walk; and the cell lists an apply builds twice, on the
##      crowd of one key.
##    The message carries the times, with the load average: figures for
##    the report and for plan Task 22, not a judgement.
## Break: run a stage on a slot past `live`, leave a word of an appended
## slot as it was, write past the survivors, take an entry the pool has no
## slot for, split when the pool is full, count a merged particle's slot
## as free, restart the merge's scan, run a cell's energy before its
## remove, drop the third word of an energy's product with a fine mass,
## form one entry fewer than the pool has slots, take another count of
## entries than the pool took, hand a tail in another order than the
## world's sort, leave the rest of a request out of what waits, leave the
## mend out of the walk or run it behind the merge, split by the clause
## in force alone or count a merged cell no split, leave the cap of three
## out of the count or out of the splitting, leave the sink credit out of
## a join's means or halve it with the sums, drop an
## edit past the room, sleep through an apply, run a part of an apply
## under a fault, dispatch an apply that hands nothing to a pool at rest,
## leave one out that hands something, rest a pool on an apply that a
## fault halted, leave the verdict known after a stage of the apply run
## alone, or let a slot past the live count gather words.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const TEST_NAME := "liquid_parity_apply"

const WORDS := LiquidConstants.PARTICLE_WORDS
const LIQUID := LiquidConstants.KIND_LIQUID
## The seed of the words the cases' stale slots hold (LiquidParity.
## stale_fill).
const STALE_SEED := 3023
## The most differences a message lists.
const LISTED := 8
## The cases of clause 1: the fixture's 34 (cases), the size rule's 65
## (sized_cases, the lone clause's eighteen and the two of the majority
## below a lone particle among them), the 400 drawn states (drawn_sized)
## and the width box's 9 dividing boundaries (box_cases): 508.
const CASES := 34 + 65 + LiquidApplyStates.SIZED_DRAWN + 9
## The applies and the stage runs a cost is taken over, after one that
## is not timed.
const TIMED := 4
## The tick of the costs' applies, and the substeps of a tick at rest's
## call.
const COST_TICK := 11
const SUBSTEPS := 2
## The solver's member that holds the CPU's side of the driver: clauses 4
## and 5 reach behind the solver through it, to set what no caller can.
const DRIVER_MEMBER := "_drv"
## The tail's clause (tail_again, tail_twin): the particles laid in its
## 4x4 pool, the amount of each, its two requests of water as [cell,
## amount, energy] and, by hand (the header's clause 3), what its second
## apply spawns: [the particles it spawns into the first request's cell,
## the sum of their amounts, of their energies, the same three of the
## second request's cell].
const TAIL_LAID := 250
const TAIL_DROP := 600_000
const TAIL_REQUESTS: Array[Array] = [[3, 29 * FixedMath.FRAC_ONE + 5, 99_999], [5, 270 * FixedMath.FRAC_ONE + 7, 1_000_003]]
const TAIL_SECOND: Array[int] = [8, 8_108_984, 26_664, 8, 8_357_648, 29_520]


static func run_test(_tree: SceneTree) -> Dictionary:
	var skip := LiquidParity.device_or_skip()
	if not skip.is_empty():
		skip["name"] = TEST_NAME
		return skip
	return check(prepare())


static func prepare() -> Dictionary:
	## The cases and what the twin makes of each, built once (a mutation
	## run checks many solvers against one preparation): {"cases": the
	## fixture's cases(), then sized_cases(), the SIZED_DRAWN drawn states
	## (drawn_sized) and the width box's boundaries (box_cases), "after":
	## the twin's state after each case's stage, "results": what
	## run_twin returned for each, "crowds" and "crowds_after": the same
	## for the crowd's cases, "sandbox": sandbox_facts}.
	var cases := LiquidApplyStates.cases()
	cases.append_array(LiquidApplyStates.sized_cases())
	for n in range(LiquidApplyStates.SIZED_DRAWN):
		cases.append(LiquidApplyStates.drawn_sized(n))
	cases.append_array(LiquidApplyStates.box_cases())
	var after: Array[LiquidState] = []
	var results: Array[Dictionary] = []
	for row in cases:
		var s: LiquidState = row["state"]
		var twin := LiquidParity.copy_of(s)
		results.append(LiquidApplyStates.run_twin(row, twin))
		after.append(twin)
	var crowds := LiquidApplyStates.crowd_cases()
	var crowds_after: Array[LiquidState] = []
	for row in crowds:
		var s: LiquidState = row["state"]
		var twin := LiquidParity.copy_of(s)
		LiquidApplyStates.run_twin(row, twin)
		crowds_after.append(twin)
	return {"cases": cases, "after": after, "results": results, "crowds": crowds, "crowds_after": crowds_after, "sandbox": sandbox_facts()}


static func energies(s: LiquidState) -> LiquidEdits:
	## An energy edit for every cell of s that holds a live particle, of
	## 50_000 and the cell's index.
	var held := PackedByteArray()
	held.resize(s.cell_count)
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) > 0:
			held[s.cell_of_particle(i)] = 1
	var edits := LiquidEdits.new()
	for cell in range(s.cell_count):
		if held[cell] == 1:
			edits.add_set_energy(cell, 50_000 + cell)
	return edits


static func sandbox_facts() -> Dictionary:
	## Clause 7's states at the sandbox's size, the twin's side of them:
	## {"start": the sandbox's state, "plain": the twin's state after an
	## apply that hands nothing at COST_TICK, "edits": an energy edit for
	## every cell that holds liquid, "heated": the twin's state after an
	## apply with those edits, "rest": the twin's state at the apply's
	## fixed point (applies that hand nothing until one changes no word;
	## null when seven more do not reach one), "rested": the twin's state
	## after the calls rest_cost makes on the device, from `rest` taken
	## asleep, "slept": the substeps the twin ran in them, 0}.
	var start := LiquidParityScenes.sandbox_state()
	var none: Array[Dictionary] = []
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(start), L.props(), LiquidApplyStates.SEED, 0)
	twin.apply(LiquidEdits.new(), none, CellTick.spigot_off(), COST_TICK)
	var plain := LiquidParity.copy_of(twin.state)
	var rest: LiquidState = null
	for n in range(1, 8):
		var before := LiquidParity.copy_of(twin.state)
		twin.apply(LiquidEdits.new(), none, CellTick.spigot_off(), COST_TICK + n)
		if LiquidParity.compare(before, twin.state) == "equal":
			rest = before
			break
	var edits := energies(start)
	var heated := LiquidParity.twin_over(LiquidParity.copy_of(start), L.props(), LiquidApplyStates.SEED, 0)
	heated.apply(edits, none, CellTick.spigot_off(), COST_TICK)
	var facts := {"start": start, "plain": plain, "edits": edits, "heated": heated.state, "rest": rest, "rested": null, "slept": -1}
	if rest != null:
		var asleep := LiquidParity.twin_over(LiquidParity.copy_of(rest), L.props(), LiquidApplyStates.SEED, 0)
		asleep.set(LiquidParity.TWIN_ASLEEP, true)
		asleep.apply(LiquidEdits.new(), none, CellTick.spigot_off(), COST_TICK)
		asleep.readback()
		var base := LiquidParity.counts_of(asleep)
		for n in range(TIMED):
			asleep.apply(LiquidEdits.new(), none, CellTick.spigot_off(), COST_TICK + 1 + n)
			asleep.run_substeps(0, SUBSTEPS)
			asleep.readback()
		facts["rested"] = asleep.state
		facts["slept"] = LiquidParity.grown(asleep, base)[0]
	return facts


static func compare_cases(prepared: Dictionary, failures: PackedStringArray) -> Dictionary:
	## Clause 1. Returns the cases compared, whether every solver was
	## released and the compactions that dropped a particle under slots
	## past the live count that look alive ("gathered": the cases on which
	## the buffer the survivors are gathered in could hold words past them).
	var cases: Array[Dictionary] = prepared["cases"]
	var after: Array[LiquidState] = prepared["after"]
	var results: Array[Dictionary] = prepared["results"]
	var compared := 0
	var released := true
	var gathered := 0
	for n in range(cases.size()):
		var row := cases[n]
		var case_name: String = row["name"]
		var stage: String = row["stage"]
		var s: LiquidState = row["state"]
		var edits: LiquidEdits = row["edits"]
		var spawns: Array[Dictionary] = row["spawns"]
		var tick: int = row["tick"]
		var run_seed: int = row["seed"]
		var props: CellProps = row["props"]
		var expected := after[n]
		var result := results[n]
		var gpu := LiquidGpuSolver.new()
		gpu.setup(s.width, s.height, props, run_seed)
		if not gpu.available():
			failures.append("case %s: the solver has no device after setup" % case_name)
			continue
		var capacity := LiquidGpuFrame.capacity_of(s.width, s.height)
		var filler := LiquidParity.stale_fill(s, STALE_SEED)
		gpu.upload_state(filler)
		LiquidParity.stand_at(gpu, LiquidParity.twin_over(LiquidParity.copy_of(s), props, run_seed, tick))
		if LiquidParity.stale_words(gpu, s.live, capacity) != filler.particles.slice(s.live * WORDS):
			failures.append("case %s: the slots past `live` do not hold the filler's words after the case went up: the shape has lost its premise" % case_name)
		if stage == LiquidApplyStates.WHOLE:
			gpu.apply(edits, spawns, LiquidApplyStates.event_of(row), tick)
		else:
			gpu.run_boundary_stage(stage, edits, spawns)
		var counted := gpu.live_count()
		var words := gpu.driver_words()
		var back := gpu.download_state()
		compared += 1
		var difference := LiquidParity.compare(expected, back)
		if difference != "equal":
			failures.append("case %s, %s: %s" % [case_name, stage, difference])
		if counted != expected.live:
			failures.append("case %s, %s: live_count() answers %d, the twin holds %d" % [case_name, stage, counted, expected.live])
		var woken: bool = result["woken"]
		if words.size() != LiquidSubstepDriver.WORDS or words[LiquidSubstepDriver.D_WOKEN] != (1 if woken else 0):
			failures.append("case %s, %s: the wake word is %s, the twin's stage woke %s" % [case_name, stage,
				str(words[LiquidSubstepDriver.D_WOKEN]) if words.size() == LiquidSubstepDriver.WORDS else "not read", str(woken)])
		if stage == LiquidDispatchPlan.SPAWN or stage == LiquidApplyStates.WHOLE:
			var saved := gpu.save()
			var taken: int = saved.get("spawns_taken", -1)
			if taken != int(result["taken"]):
				failures.append("case %s, %s: the device took %d spawn entries, the twin %d" % [case_name, stage, taken, int(result["taken"])])
		if stage != LiquidApplyStates.WHOLE:
			var past := filler.particles.slice(maxi(s.live, expected.live) * WORDS)
			if stage == LiquidDispatchPlan.COMPACT:
				past = s.particles.slice(expected.live * WORDS) + filler.particles.slice(s.live * WORDS)
				# The survivors gathered, and nothing past them: the solver's setup left zeros there and no upload or apply before the stage wrote any.
				var beyond := LiquidParity.gathered_words(gpu, expected.live, capacity)
				if beyond.size() != (capacity - expected.live) * WORDS or beyond.count(0) != beyond.size():
					failures.append("case %s, %s: the buffer the survivors are gathered in holds %d word(s) that are not 0 past them (%d read)" % [
						case_name, stage, beyond.size() - beyond.count(0), beyond.size()])
				if expected.live < s.live and s.live < capacity:
					gathered += 1
			if LiquidParity.stale_words(gpu, expected.live, capacity) != past:
				failures.append("case %s, %s: the slots past the new live count do not hold what they held" % [case_name, stage])
		gpu.cleanup()
		released = released and not gpu.available()
	return {"compared": compared, "released": released, "gathered": gathered}


static func small_pool() -> LiquidState:
	## Clause 2's and the faults' state: a 4x4 grid with three water
	## particles of 20_000 in cell 5, a pool with nothing to mend, merge or
	## split (ruling R302 of the settling plan's Task 17). 20_000 is at or
	## above SIZE_MIN_Q (16_384), so no particle is a sliver and the mend
	## joins none; at or under the spawn amount (131_072), so neither
	## clause of the division takes one (nor SIZE_MAX_Q's, 262_144, above
	## it); and three, or four with clause 2's spawn, are under MERGE_ABOVE
	## (16), so the merge does not run. Clause 2's applies keep it so: the
	## spawn of request() adds a fourth particle of 20_000 (80_000 in the
	## cell), the energy edit changes no amount, the remove of 700 of
	## 80_000 takes a share of 700 * 20_000 / 80_000 = 175 from each of
	## the four (no remainder), 19_825 each, and the remove of 700 of
	## 79_300 a share of 700 * 19_825 / 79_300 = 175 from each again
	## (19_650): none falls under SIZE_MIN_Q or rises above the spawn
	## amount.
	var s := LiquidApplyStates.blank(4, 4)
	for _n in range(3):
		LiquidApplyStates.put(s, 5, H.WATER, LIQUID, 20_000, 10)
	return s


static func busy_pool() -> LiquidState:
	## Clause 5's state: a 4x4 grid with a dead particle and three water
	## particles of 1000 in cell 5 and one of 400_001 in cell 9, the cell
	## lists built: an apply with an energy edit and a spawn request has
	## an edit to make, a dead slot to drop, an entry to take, slivers to
	## mend (the three of 1000, under SIZE_MIN_Q) and a particle to split
	## (400_001, above SIZE_MAX_Q).
	var s := LiquidApplyStates.blank(4, 4)
	LiquidApplyStates.put(s, 5, H.WATER, LIQUID, 0, 0)
	for _n in range(3):
		LiquidApplyStates.put(s, 5, H.WATER, LIQUID, 1000, 10)
	LiquidApplyStates.put(s, 9, H.WATER, LIQUID, 400_001, 4001)
	LiqCellLists.run(s)
	return s


static func request() -> Array[Dictionary]:
	## One spawn request: 20_000 of water in cell 5, no sliver and at or
	## under the spawn amount (small_pool says why).
	return [{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": 20_000, "energy": 5}]


static func heat() -> LiquidEdits:
	## One energy edit: 9999 for cell 5.
	var edits := LiquidEdits.new()
	edits.add_set_energy(5, 9999)
	return edits


static func rest_rule(failures: PackedStringArray) -> Dictionary:
	## Clause 2. Returns the dispatches each of the twelve applies recorded
	## ("dispatches"), the reads they made themselves ("reads"), the wake
	## word after apply j ("woken"), the cover's figures [the count
	## live_count() answered, the reads it made, the same asked again]
	## ("cover"), the figures of the pool woken by a remove [the wake word
	## after the apply, the substeps the call of two ran on the twin, on
	## the device, and skipped on the device] ("remove") and whether the
	## solver was released.
	var s := small_pool()
	var none: Array[Dictionary] = []
	var off := CellTick.spigot_off()
	var moved := CellTick.spigot_off()
	moved["x_q"] = 70_000
	moved["y_q"] = 80_000
	var on := {"on": true, "x_q": 100_000, "y_q": 100_000, "vel_x_q": 0, "vel_y_q": L.POUR_AIM_Y_Q, "substance": H.WATER, "rate_q": 0}
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), LiquidApplyStates.SEED)
	if not gpu.available():
		failures.append("the rule: the solver has no device after setup")
		return {"dispatches": [], "reads": -1, "woken": -1, "cover": [], "remove": [], "released": true}
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidApplyStates.SEED, 0)
	LiquidParity.stand_at(gpu, twin)
	gpu.read_verdict()
	# [what, the edits, the requests, the event, what is done before it: "" nothing, "read" the words read, "upload" the twin's state up and the words read]
	var steps: Array[Array] = [
		["a", LiquidEdits.new(), none, off, ""], ["b", LiquidEdits.new(), none, off, "read"], ["c", LiquidEdits.new(), none, moved, "read"],
		["d", heat(), none, moved, "read"], ["e", LiquidEdits.new(), none, moved, ""], ["f", LiquidEdits.new(), none, moved, "read"],
		["g", LiquidEdits.new(), request(), moved, "read"], ["h", LiquidEdits.new(), none, moved, "read"],
		["i", LiquidEdits.new(), none, moved, "upload"], ["j", LiquidEdits.new(), none, on, "read"],
		["k", part(80_000), none, on, "read"],
	]
	var woken_at_j := -1
	var dispatches: Array[int] = []
	var reads := 0
	var cover: Array[int] = []
	var tick := 0
	for step in steps:
		var what: String = step[0]
		var edits: LiquidEdits = step[1]
		var spawns: Array[Dictionary] = step[2]
		var event: Dictionary = step[3]
		var before: String = step[4]
		tick += 1
		if before == "upload":
			# The twin's state up again, the wake of g taken off both, as a substep that ran would have left them.
			var asleep: bool = twin.get(LiquidParity.TWIN_ASLEEP)
			twin.set(LiquidParity.TWIN_WOKEN, false)
			gpu.upload_state(twin.state, asleep, false)
		if before != "":
			gpu.read_verdict()
		var recorded := gpu.dispatches_recorded()
		var read := gpu.device_reads()
		twin.apply(edits, spawns, event, tick)
		gpu.apply(edits, spawns, event, tick)
		dispatches.append(gpu.dispatches_recorded() - recorded)
		reads += gpu.device_reads() - read
		if what == "g":
			read = gpu.device_reads()
			cover.append(gpu.live_count())
			cover.append(gpu.device_reads() - read)
			read = gpu.device_reads()
			cover.append(gpu.live_count())
			cover.append(gpu.device_reads() - read)
		if what != "d":
			var difference := LiquidParity.compare(twin.state, gpu.download_state())
			if difference != "equal":
				failures.append("the rule, apply %s: %s" % [what, difference])
		if what == "j":
			woken_at_j = wake_word(gpu)
			var woken_by_event: bool = twin.get(LiquidParity.TWIN_WOKEN)
			if not woken_by_event:
				failures.append("the rule: the twin is not woken by an event that is on")
	# l: the event after an upload. The twin's state goes up with its spigot set off by hand, and the event that is on is applied again.
	twin.state.spigot["on"] = false
	var twin_asleep: bool = twin.get(LiquidParity.TWIN_ASLEEP)
	var twin_woken: bool = twin.get(LiquidParity.TWIN_WOKEN)
	gpu.upload_state(twin.state, twin_asleep, twin_woken)
	gpu.read_verdict()
	tick += 1
	var recorded_l := gpu.dispatches_recorded()
	var read_l := gpu.device_reads()
	twin.apply(LiquidEdits.new(), none, on, tick)
	gpu.apply(LiquidEdits.new(), none, on, tick)
	dispatches.append(gpu.dispatches_recorded() - recorded_l)
	reads += gpu.device_reads() - read_l
	var after_upload := LiquidParity.compare(twin.state, gpu.download_state())
	if after_upload != "equal":
		failures.append("the rule, apply l: %s" % after_upload)
	# A pool asleep, woken by a remove: the state up asleep and not woken, the spigot off, then the remove and a call of two substeps.
	var remove: Array[int] = []
	twin.state.spigot["on"] = false
	twin.set(LiquidParity.TWIN_ASLEEP, true)
	twin.set(LiquidParity.TWIN_WOKEN, false)
	gpu.upload_state(twin.state, true, false)
	gpu.read_verdict()
	twin.apply(part(79_300), none, off, tick + 1)
	gpu.apply(part(79_300), none, off, tick + 1)
	remove.append(wake_word(gpu))
	var base_twin := LiquidParity.counts_of(twin)
	var base := LiquidParity.counts_of(gpu)
	twin.run_substeps(0, 2)
	gpu.run_substeps(0, 2)
	remove.append(LiquidParity.grown(twin, base_twin)[0])
	remove.append_array(LiquidParity.grown(gpu, base))
	var ran := LiquidParity.compare(twin.state, gpu.download_state())
	if ran != "equal":
		failures.append("the rule, a pool woken by a remove, after two substeps: %s" % ran)
	gpu.cleanup()
	return {"dispatches": dispatches, "reads": reads, "woken": woken_at_j, "cover": cover, "remove": remove, "released": not gpu.available()}


static func split_wakes(failures: PackedStringArray) -> Array[int]:
	## Clause 2's last part. Returns [the wake word after the apply, the
	## twin's live count after it, the substeps the call of two ran on the
	## twin, 1 when the device's call was recorded, the substeps the
	## device has run since its setup].
	var s := LiquidApplyStates.blank(4, 4)
	LiquidApplyStates.put(s, 5, H.WATER, LIQUID, 400_001, 4001)
	var none: Array[Dictionary] = []
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), LiquidApplyStates.SEED)
	if not gpu.available():
		failures.append("a split that wakes: the solver has no device after setup")
		return []
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidApplyStates.SEED, 0)
	twin.set(LiquidParity.TWIN_ASLEEP, true)
	LiquidParity.stand_at(gpu, twin)
	gpu.read_verdict()
	twin.apply(LiquidEdits.new(), none, CellTick.spigot_off(), 1)
	gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), 1)
	var got: Array[int] = [wake_word(gpu), twin.live_count()]
	var base_twin := LiquidParity.counts_of(twin)
	var recorded := gpu.dispatches_recorded()
	twin.run_substeps(0, 2)
	gpu.run_substeps(0, 2)
	var dispatched := gpu.dispatches_recorded() - recorded
	got.append(LiquidParity.grown(twin, base_twin)[0])
	got.append(1 if dispatched > 0 else 0)
	var difference := LiquidParity.compare(twin.state, gpu.download_state())
	if difference != "equal":
		failures.append("a split that wakes, after two substeps: %s" % difference)
	got.append(gpu.substeps_run())
	gpu.cleanup()
	return got


static func stage_alone_wakes(failures: PackedStringArray) -> Array[int]:
	## Clause 2's part on a stage of the apply run alone (the source
	## review's M3). Returns [the wake word after the merge and split run
	## alone, the twin's live count after its stage, 1 when the device's
	## call of two substeps was recorded, the substeps the twin ran in its
	## call, the substeps the device has run since its setup].
	var s := LiquidApplyStates.blank(4, 4)
	LiquidApplyStates.put(s, 5, H.WATER, LIQUID, 400_001, 4001)
	LiqCellLists.run(s)
	var none: Array[Dictionary] = []
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), LiquidApplyStates.SEED)
	if not gpu.available():
		failures.append("a stage alone that wakes: the solver has no device after setup")
		return []
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidApplyStates.SEED, 1)
	twin.set(LiquidParity.TWIN_ASLEEP, true)
	LiquidParity.stand_at(gpu, twin)
	gpu.read_verdict()
	# The twin's stage, and the wake its apply sets on a merge or a split (a stage alone does not reach the twin's driver).
	var reshaped := LiqMergeSplit.run(twin.state, 1, LiquidApplyStates.SEED)
	twin.set(LiquidParity.TWIN_WOKEN, reshaped)
	gpu.run_boundary_stage(LiquidDispatchPlan.MERGE_SPLIT, LiquidEdits.new(), none)
	var got: Array[int] = [wake_word(gpu), twin.live_count()]
	var base_twin := LiquidParity.counts_of(twin)
	var recorded := gpu.dispatches_recorded()
	twin.run_substeps(0, 2)
	gpu.run_substeps(0, 2)
	got.append(1 if gpu.dispatches_recorded() > recorded else 0)
	got.append(LiquidParity.grown(twin, base_twin)[0])
	var difference := LiquidParity.compare(twin.state, gpu.download_state())
	if difference != "equal":
		failures.append("a stage alone that wakes, after two substeps: %s" % difference)
	got.append(gpu.substeps_run())
	gpu.cleanup()
	return got


static func asleep_lists(failures: PackedStringArray) -> Array[int]:
	## Clause 2's part on the cell lists of a pool asleep. Returns [the
	## dispatches of the apply, the wake word after it]. The three live
	## particles are of 20_000, small_pool's amount: no sliver to mend, no
	## clause to split by and no merge, so the energy edit wakes nothing.
	var s := LiquidApplyStates.blank(4, 4)
	LiquidApplyStates.put(s, 5, H.WATER, LIQUID, 0, 0)
	for _n in range(3):
		LiquidApplyStates.put(s, 5, H.WATER, LIQUID, 20_000, 10)
	var none: Array[Dictionary] = []
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), LiquidApplyStates.SEED)
	if not gpu.available():
		failures.append("a pool asleep whose lists are stale: the solver has no device after setup")
		return []
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidApplyStates.SEED, 0)
	twin.set(LiquidParity.TWIN_ASLEEP, true)
	LiquidParity.stand_at(gpu, twin)
	gpu.read_verdict()
	var recorded := gpu.dispatches_recorded()
	twin.apply(heat(), none, CellTick.spigot_off(), 1)
	gpu.apply(heat(), none, CellTick.spigot_off(), 1)
	var got: Array[int] = [gpu.dispatches_recorded() - recorded, wake_word(gpu)]
	var difference := LiquidParity.compare(twin.state, gpu.download_state())
	if difference != "equal":
		failures.append("a pool asleep whose lists are stale, after an energy edit: %s" % difference)
	gpu.cleanup()
	return got


static func wake_word(gpu: LiquidGpuSolver) -> int:
	## The driver's wake word as the device holds it; -1 when the device
	## fails the read.
	var words := gpu.driver_words()
	return words[LiquidSubstepDriver.D_WOKEN] if words.size() == LiquidSubstepDriver.WORDS else -1


static func part(total: int) -> LiquidEdits:
	## A remove of 700 of the water of cell 5, `total` being the water the
	## cell holds, as the merge would report it.
	var edits := LiquidEdits.new()
	edits.add_remove(5, H.WATER, LIQUID, 700, total)
	return edits


static func two_batches(prepared: Dictionary, failures: PackedStringArray) -> Dictionary:
	## Clause 3: edits_two_batches as a whole apply. Returns the batches its
	## edits pack to, the dispatches the apply recorded and whether the
	## solver was released.
	var cases: Array[Dictionary] = prepared["cases"]
	var row := {}
	for candidate in cases:
		if candidate["name"] == "edits_two_batches":
			row = candidate
	if row.is_empty():
		failures.append("two batches: the fixture has no case edits_two_batches")
		return {"batches": 0, "dispatches": 0, "released": true}
	var s: LiquidState = row["state"]
	var edits: LiquidEdits = row["edits"]
	var none: Array[Dictionary] = []
	var gpu := LiquidGpuSolver.new()
	gpu.setup(s.width, s.height, L.props(), LiquidApplyStates.SEED)
	if not gpu.available():
		failures.append("two batches: the solver has no device after setup")
		return {"batches": 0, "dispatches": 0, "released": true}
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidApplyStates.SEED, 0)
	LiquidParity.stand_at(gpu, twin)
	var recorded := gpu.dispatches_recorded()
	twin.apply(edits, none, CellTick.spigot_off(), 4)
	gpu.apply(edits, none, CellTick.spigot_off(), 4)
	var cost := gpu.dispatches_recorded() - recorded
	var difference := LiquidParity.compare(twin.state, gpu.download_state())
	if difference != "equal":
		failures.append("two batches: %s" % difference)
	gpu.cleanup()
	return {"batches": LiquidApplyLayout.pack_edits(edits, s.cell_count).size(), "dispatches": cost, "released": not gpu.available()}


static func stale_items(failures: PackedStringArray) -> Array[int]:
	## Clause 3's second part. Returns the dispatches of the two applies.
	## Each of cells 5, 6 and 7 holds three water particles of 1000, slivers
	## of one key (under SIZE_MIN_Q, 16_384), so since the device took the
	## size rule (the settling plan's Task 17) the first apply's mend joins
	## each cell's three into one of 3000, as the twin's does; the second
	## apply's remove, add and energy then walk one particle of cell 5, and
	## the remove's total, 3000, is still the water the cell holds. What
	## the clause holds stands either way: the second batch's one item and
	## three rows, and each apply's state the twin's.
	var s := LiquidApplyStates.blank(4, 4)
	for cell: int in [5, 6, 7]:
		for _n in range(3):
			LiquidApplyStates.put(s, cell, H.WATER, LIQUID, 1000, 10)
	var none: Array[Dictionary] = []
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), LiquidApplyStates.SEED)
	if not gpu.available():
		failures.append("a batch's items: the solver has no device after setup")
		return []
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidApplyStates.SEED, 0)
	LiquidParity.stand_at(gpu, twin)
	var three := LiquidEdits.new()
	three.add_set_energy(5, 3000)
	three.add_set_energy(6, 6000)
	three.add_set_energy(7, 9000)
	var one := LiquidEdits.new()
	one.add_set_energy(5, 1234)
	one.add_add_solute(5, H.WATER, H.ASH, 90)
	one.add_remove(5, H.WATER, LIQUID, 700, 3000)
	var got: Array[int] = []
	var tick := 0
	for edits: LiquidEdits in [three, one]:
		tick += 1
		var recorded := gpu.dispatches_recorded()
		twin.apply(edits, none, CellTick.spigot_off(), tick)
		gpu.apply(edits, none, CellTick.spigot_off(), tick)
		got.append(gpu.dispatches_recorded() - recorded)
		var difference := LiquidParity.compare(twin.state, gpu.download_state())
		if difference != "equal":
			failures.append("a batch's items, apply %d: %s" % [tick, difference])
	gpu.cleanup()
	return got


static func crowded_pool() -> LiquidState:
	## The tail's state: a 4x4 grid, 256 slots, with 250 water particles of
	## 600_000 laid over its sixteen cells in turn (cells 0 to 9 hold
	## sixteen, cells 10 to 15 fifteen): no two are within the spawn amount
	## together, so nothing merges, and no cell is under SPLIT_BELOW; six
	## slots are free. Every particle is above SIZE_MAX_Q (262_144), and so
	## is every entry the tail's requests spawn, so the size clause would
	## divide each; but the tail's applies leave no slot free behind their
	## spawns (22 entries taken into the 22 free behind the first apply's
	## compaction, then 16 into 16), so neither makes a split, under the
	## size rule as before it.
	var s := LiquidApplyStates.blank(4, 4)
	for n in range(TAIL_LAID):
		LiquidApplyStates.put(s, n % 16, H.WATER, LIQUID, TAIL_DROP, 1000 + n)
	return s


static func emptied(cell: int) -> LiquidEdits:
	## A remove of the whole water of a cell of crowded_pool that holds
	## sixteen: each particle gives floor(600_000 * 9_600_000 / 9_600_000),
	## all it holds, and dies.
	var edits := LiquidEdits.new()
	edits.add_remove(cell, H.WATER, LIQUID, 16 * TAIL_DROP, 16 * TAIL_DROP)
	return edits


static func tail_requests() -> Array[Dictionary]:
	## The tail's two requests of water, sorted by cell (TAIL_REQUESTS).
	var spawns: Array[Dictionary] = []
	for row in TAIL_REQUESTS:
		var cell: int = row[0]
		var amount: int = row[1]
		var energy: int = row[2]
		spawns.append({"cell": cell, "substance": H.WATER, "kind": LIQUID, "amount": amount, "energy": energy})
	return spawns


static func tail_of(spawns: Array[Dictionary], capacity: int, sure: int, taken: int) -> Array[Dictionary]:
	## What the bridge hands the solver at its next apply of a request
	## list whose first `sure` entries were sure of a slot and of which
	## the pool took `taken`, nothing else being requested. The rows are
	## the ones the bridge keeps waiting, formed by the functions it forms
	## them with (LiquidBridge._keep_waiting: LiqSpawn.expand_from from
	## `sure` on within the capacity, a row each without its rank, then
	## LiqSpawn.rest_of); the ones from the count on are handed again
	## (_hand_refused_again: the same slice); and their order is the one
	## the bridge's apply hands a world's requests in, by the world's own
	## sort (CellWorld.sort_spawn_requests, on a world made for its list
	## alone), not by a second implementation of that order.
	var waiting: Array[Dictionary] = []
	for entry in LiqSpawn.expand_from(spawns, sure, capacity):
		waiting.append({"cell": entry["cell"], "substance": entry["substance"], "kind": entry["kind"], "amount": entry["amount"],
			"energy": entry["energy"]})
	waiting.append_array(LiqSpawn.rest_of(spawns, capacity))
	var world := CellWorld.new(4, 4)
	for row in waiting.slice(maxi(0, taken - sure)):
		world.spawn_requests.append(row)
	world.sort_spawn_requests()
	var handed: Array[Dictionary] = []
	handed.assign(world.spawn_requests)
	return handed


static func runs_of(rows: Array[Dictionary]) -> Array[Array]:
	## A list of requests as its runs of equal rows, in the list's order:
	## [cell, amount, energy, the rows of the run] each.
	var runs: Array[Array] = []
	for row in rows:
		var cell: int = row["cell"]
		var amount: int = row["amount"]
		var energy: int = row["energy"]
		var last: Array = runs[runs.size() - 1] if not runs.is_empty() else []
		if not last.is_empty() and last[0] == cell and last[1] == amount and last[2] == energy:
			last[3] = int(last[3]) + 1
		else:
			runs.append([cell, amount, energy, 1])
	return runs


static func spawned_last(s: LiquidState, count: int) -> Array[int]:
	## Of the last `count` live particles of a state, the ones an apply's
	## spawn stage appended behind its compaction: [those in the first
	## request's cell, the sum of their amounts, of their energies, the
	## same three of the second request's cell] (TAIL_REQUESTS' cells).
	var figures: Array[int] = [0, 0, 0, 0, 0, 0]
	for i in range(maxi(0, s.live - count), s.live):
		var cell := s.cell_of_particle(i)
		for k in range(TAIL_REQUESTS.size()):
			var of_request: int = TAIL_REQUESTS[k][0]
			if cell == of_request:
				figures[3 * k] += 1
				figures[3 * k + 1] += s.particle(i, LiquidConstants.W_AMOUNT)
				figures[3 * k + 2] += s.particle(i, LiquidConstants.W_ENERGY)
	return figures


static func tail_twin() -> Dictionary:
	## The twin's half of the tail's clause, with no device (the unit
	## suite holds it headless: apply_tail_in_the_bridges_order):
	## {"figures": [the entries the first apply took, the rows handed
	## again, the entries the second apply took, the live count after it],
	## "runs": the list handed again as its runs of equal rows (runs_of),
	## "spawned": what the second apply spawned (spawned_last)}.
	var s := crowded_pool()
	var spawns := tail_requests()
	var capacity := LiquidGpuFrame.capacity_of(4, 4)
	var sure := capacity - s.live
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidApplyStates.SEED, 0)
	twin.apply(emptied(0), spawns, CellTick.spigot_off(), 3)
	var first := twin.readback().spawns_taken
	var again := tail_of(spawns, capacity, sure, first)
	var handed: Array[Dictionary] = []
	handed.assign(again)
	twin.apply(emptied(1), handed, CellTick.spigot_off(), 4)
	var second := twin.readback().spawns_taken
	var figures: Array[int] = [first, again.size(), second, twin.live_count()]
	return {"figures": figures, "runs": runs_of(again), "spawned": spawned_last(twin.state, second)}


static func tail_again(failures: PackedStringArray) -> Array[int]:
	## Clause 3's last part: a list longer than the pool, its tail handed
	## again in the bridge's order (the header's paragraph). Returns [the
	## entries the first apply took on the twin, on the device, the rows
	## each side hands again when the two lists are equal (else -1), the
	## entries the second apply took on the twin, on the device, the
	## twin's live count after it, then what the second apply spawned on
	## the twin (spawned_last, six figures) and on the device (six)].
	var label := "a list longer than the pool"
	var s := crowded_pool()
	var spawns := tail_requests()
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), LiquidApplyStates.SEED)
	if not gpu.available():
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidApplyStates.SEED, 0)
	LiquidParity.stand_at(gpu, twin)
	var capacity := LiquidGpuFrame.capacity_of(4, 4)
	var sure := capacity - s.live
	var lists: Array[Array] = [spawns, spawns]
	var figures: Array[int] = []
	var spawned: Array[int] = []
	for step in range(2):
		var of_twin: Array[Dictionary] = []
		of_twin.assign(lists[0])
		var of_gpu: Array[Dictionary] = []
		of_gpu.assign(lists[1])
		twin.apply(emptied(step), of_twin, CellTick.spigot_off(), 3 + step)
		gpu.apply(emptied(step), of_gpu, CellTick.spigot_off(), 3 + step)
		var on_device := gpu.download_state()
		var difference := LiquidParity.compare(twin.state, on_device)
		if difference != "equal":
			failures.append("%s, apply %d: %s" % [label, step + 1, difference])
		var twin_back := twin.readback()
		var gpu_back := gpu.readback()
		var readbacks := LiquidParity.compare_readbacks(twin_back, gpu_back)
		if readbacks != "equal":
			failures.append("%s, the readback behind apply %d: %s" % [label, step + 1, readbacks])
		var taken_gpu := gpu_back.spawns_taken if gpu_back != null else -1
		figures.append_array([twin_back.spawns_taken, taken_gpu])
		if step == 0:
			lists = [tail_of(spawns, capacity, sure, twin_back.spawns_taken), tail_of(spawns, capacity, sure, maxi(taken_gpu, 0))]
			figures.append(lists[0].size() if lists[0] == lists[1] else -1)
		else:
			var on_gpu: Array[int] = [-1, -1, -1, -1, -1, -1]
			if on_device != null:
				on_gpu = spawned_last(on_device, maxi(taken_gpu, 0))
			spawned.append_array(spawned_last(twin.state, twin_back.spawns_taken))
			spawned.append_array(on_gpu)
	figures.append(twin.live_count())
	figures.append_array(spawned)
	gpu.cleanup()
	return figures


static func fault_of_a_call(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 4. Returns [the lines the halted call logged, the lines the
	## apply logged, 1 when the state after the apply is the twin's].
	var s := small_pool()
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), LiquidApplyStates.SEED)
	if not gpu.available():
		failures.append("a fault a call left: the solver has no device after setup")
		return []
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidApplyStates.SEED, 0)
	LiquidParity.stand_at(gpu, twin)
	var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
	drv.live = 1
	var lines := counter.count()
	gpu.run_substeps(0, 1)
	gpu.settle()
	var by_call := counter.count() - lines
	lines = counter.count()
	twin.apply(heat(), request(), CellTick.spigot_off(), 3)
	gpu.apply(heat(), request(), CellTick.spigot_off(), 3)
	gpu.settle()
	var by_apply := counter.logged(lines)
	if by_apply.size() != 1 or not by_apply[0].contains("a call of substeps was halted: the device holds more particles than the dispatches covered (its opening check covered 1 particles, the device holds 3)"):
		failures.append("a fault a call left: the apply logged %s, not the one fault with both counts" % str(by_apply))
	var difference := LiquidParity.compare(twin.state, gpu.download_state())
	if difference != "equal":
		failures.append("a fault a call left, the apply after it: %s" % difference)
	gpu.cleanup()
	return [by_call, by_apply.size(), 1 if difference == "equal" else 0]


static func fault_of_the_apply(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 5. Returns [the lines the apply logged, the lines the read
	## logged, 1 when the state came back as it went up, 1 when the apply
	## made again equals the twin's, the lines it and its read logged].
	var s := busy_pool()
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), LiquidApplyStates.SEED)
	if not gpu.available():
		failures.append("the apply's own fault: the solver has no device after setup")
		return []
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidApplyStates.SEED, 0)
	LiquidParity.stand_at(gpu, twin)
	gpu.read_verdict()
	var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
	drv.live = 1
	var lines := counter.count()
	gpu.apply(heat(), request(), CellTick.spigot_off(), 3)
	gpu.settle()
	var by_apply := counter.count() - lines
	lines = counter.count()
	var back := gpu.download_state()
	var by_read := counter.logged(lines)
	if by_read.size() != 1 or not by_read[0].contains("an apply was halted: the device holds more particles than the dispatches covered (its opening check covered 1 particles, the device holds 5)"):
		failures.append("the apply's own fault: the read logged %s, not the one fault of the apply with the count its check covered and the device's" % str(by_read))
	var untouched := LiquidParity.compare(s, back)
	if untouched != "equal":
		failures.append("the apply's own fault: the state did not come back as it went up: %s" % untouched)
	lines = counter.count()
	twin.apply(heat(), request(), CellTick.spigot_off(), 3)
	gpu.apply(heat(), request(), CellTick.spigot_off(), 3)
	var difference := LiquidParity.compare(twin.state, gpu.download_state())
	if difference != "equal":
		failures.append("the apply's own fault, the apply made again: %s" % difference)
	var again := counter.count() - lines
	gpu.cleanup()
	return [by_apply, by_read.size(), 1 if untouched == "equal" else 0, 1 if difference == "equal" else 0, again]


static func fault_then_nothing(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 5, the rule after the fault of the apply's own opening check
	## (the header's paragraph). Returns, for one read of the driver's
	## words between the halted apply and the next and then for two, [the
	## dispatches the halted apply recorded, the lines the reads logged,
	## the dispatches of the apply that hands nothing after them, 1 when
	## the state after it is the twin's one apply].
	var none: Array[Dictionary] = []
	var figures: Array[int] = []
	for reads: int in [1, 2]:
		var label := "the apply's own fault, %d read(s), then an apply that hands nothing" % reads
		var s := busy_pool()
		var gpu := LiquidGpuSolver.new()
		gpu.setup(4, 4, L.props(), LiquidApplyStates.SEED)
		if not gpu.available():
			failures.append("%s: the solver has no device after setup" % label)
			return []
		LiquidParity.stand_at(gpu, LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidApplyStates.SEED, 0))
		gpu.read_verdict()
		var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
		drv.live = 1
		var recorded := gpu.dispatches_recorded()
		gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), 3)
		gpu.settle()
		var halted := gpu.dispatches_recorded() - recorded
		var lines := counter.count()
		for _n in range(reads):
			gpu.read_verdict()
		var by_reads := counter.logged(lines)
		if by_reads.size() != 1 or not by_reads[0].contains("an apply was halted: the device holds more particles than the dispatches covered (its opening check covered 1 particles, the device holds 5)"):
			failures.append("%s: the read(s) logged %s, not the one fault of the apply" % [label, str(by_reads)])
		# The halted apply is lost (ruling R127): the twin makes the one apply the device runs, on the state as it went up.
		var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidApplyStates.SEED, 0)
		recorded = gpu.dispatches_recorded()
		twin.apply(LiquidEdits.new(), none, CellTick.spigot_off(), 4)
		gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), 4)
		var next := gpu.dispatches_recorded() - recorded
		var difference := LiquidParity.compare(twin.state, gpu.download_state())
		if difference != "equal":
			failures.append("%s: %s" % [label, difference])
		figures.append_array([halted, by_reads.size(), next, 1 if difference == "equal" else 0])
		gpu.cleanup()
	return figures


static func dead_slot_pool() -> LiquidState:
	## Clause 5's state for a tick's own calls: a 4x4 grid with thirteen
	## water particles of 60_000 in each of the cells 0 to 4 (no cell
	## above MERGE_ABOVE, none under SPLIT_BELOW), then a dead particle
	## and one of 1000 in cell 5: 67 slots in use, 66 of them alive. An
	## apply that hands nothing drops the dead slot and neither mends,
	## merges nor splits (cell 5's one sliver has no live partner, and
	## the particles of 60_000 are no slivers), so it wakes nothing; and
	## with the solver's count set to 1 the cover an apply leaves, 1 + 3
	## * 16 = 49, is below the 67 the device holds: the readback behind
	## it is not whole.
	var s := LiquidApplyStates.blank(4, 4)
	for cell in range(5):
		for _n in range(13):
			LiquidApplyStates.put(s, cell, H.WATER, LIQUID, 60_000, 10)
	LiquidApplyStates.put(s, 5, H.WATER, LIQUID, 0, 0)
	LiquidApplyStates.put(s, 5, H.WATER, LIQUID, 1000, 10)
	return s


static func fault_in_a_tick(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 5, the same in a tick's own calls, the second read being the
	## readback's slow road's (the header's paragraph). Returns [the lines
	## the halted apply, the halted call and the readback behind them
	## logged, the readbacks that took the slow road among them, 1 (the
	## solver's count, LiquidGpuSolver.readbacks_slow, around that
	## readback: 0 says it was the held one handed back), the dispatches of
	## the apply that hands nothing after it, the dispatches and the reads
	## of the tick after it, those of the tick after that, 1 when the state
	## at the end is the twin's].
	var label := "the apply's own fault in a tick's calls"
	var none: Array[Dictionary] = []
	var s := dead_slot_pool()
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), LiquidApplyStates.SEED)
	if not gpu.available():
		failures.append("%s: the solver has no device after setup" % label)
		return []
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidApplyStates.SEED, 0)
	twin.set(LiquidParity.TWIN_ASLEEP, true)
	LiquidParity.stand_at(gpu, twin)
	var first := LiquidParity.compare_readbacks(twin.readback(), gpu.readback())
	if first != "equal":
		failures.append("%s, the readback built first: %s" % [label, first])
	var drv: LiquidSubstepDriver = gpu.get(DRIVER_MEMBER)
	drv.live = 1
	var lines := counter.count()
	# The apply the fault halts is lost (ruling R127): the twin makes none, and, asleep, skips the call the fault halts on the device.
	gpu.apply(heat(), none, CellTick.spigot_off(), 3)
	twin.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
	gpu.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
	var slowly := gpu.readbacks_slow()
	var back := gpu.readback()
	var slow := gpu.readbacks_slow() - slowly
	var said := counter.logged(lines)
	if said.size() != 1 or not said[0].contains("an apply was halted: the device holds more particles than the dispatches covered (its opening check covered 1 particles, the device holds 67)"):
		failures.append("%s: the halted apply, the halted call and the readback behind them logged %s, not the one fault, the apply's with the count its check covered" % [label, str(said)])
	var behind := LiquidParity.compare_readbacks(twin.readback(), back)
	if behind != "equal":
		failures.append("%s, the readback behind the fault: %s" % [label, behind])
	var recorded := gpu.dispatches_recorded()
	twin.apply(LiquidEdits.new(), none, CellTick.spigot_off(), 4)
	gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), 4)
	var figures: Array[int] = [said.size(), slow, gpu.dispatches_recorded() - recorded]
	for tick: int in [5, 6]:
		recorded = gpu.dispatches_recorded()
		var reads := gpu.device_reads()
		twin.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
		gpu.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
		var readbacks := LiquidParity.compare_readbacks(twin.readback(), gpu.readback())
		if readbacks != "equal":
			failures.append("%s, the readback of tick %d: %s" % [label, tick, readbacks])
		twin.apply(LiquidEdits.new(), none, CellTick.spigot_off(), tick)
		gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), tick)
		figures.append_array([gpu.dispatches_recorded() - recorded, gpu.device_reads() - reads])
	var difference := LiquidParity.compare(twin.state, gpu.download_state())
	if difference != "equal":
		failures.append("%s, the state after the ticks: %s" % [label, difference])
	figures.append(1 if difference == "equal" else 0)
	gpu.cleanup()
	return figures


static func refused(counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 6. Returns [the lines the three applies logged, the
	## dispatches they recorded, 1 when the state stayed, 1 when the tick
	## stayed].
	var s := small_pool()
	var none: Array[Dictionary] = []
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, L.props(), LiquidApplyStates.SEED)
	if not gpu.available():
		failures.append("the range checks: the solver has no device after setup")
		return []
	LiquidParity.stand_at(gpu, LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), LiquidApplyStates.SEED, 7))
	var off_grid := LiquidEdits.new()
	off_grid.add_set_energy(16, 5)
	var empty_substance: Array[Dictionary] = [{"cell": 5, "substance": 0, "kind": LIQUID, "amount": 500, "energy": 5}]
	var no_substance := {"on": true, "x_q": 100_000, "y_q": 100_000, "vel_x_q": 0, "vel_y_q": 0, "substance": 0, "rate_q": 5}
	var lines := counter.count()
	var recorded := gpu.dispatches_recorded()
	gpu.apply(off_grid, none, CellTick.spigot_off(), 9)
	gpu.apply(LiquidEdits.new(), empty_substance, CellTick.spigot_off(), 9)
	gpu.apply(LiquidEdits.new(), none, no_substance, 9)
	var cost := gpu.dispatches_recorded() - recorded
	var said := counter.logged(lines)
	var wanted := PackedStringArray([
		"LiquidGpuSolver.apply: edit 0: its cell 16 is off the grid's 16 cells; nothing is applied",
		"LiquidGpuSolver.apply: spawn request 0: its substance 0 is no substance of the table's 9; nothing is applied",
		"LiquidGpuSolver.apply: the spigot is on with the substance 0, no substance of the table's 9; nothing is applied",
	])
	for k in range(wanted.size()):
		if k >= said.size() or not said[k].begins_with(wanted[k]):
			failures.append("the range checks: line %d is `%s`, not `%s`" % [k, said[k] if k < said.size() else "", wanted[k]])
	var kept := LiquidParity.compare(s, gpu.download_state())
	if kept != "equal":
		failures.append("the range checks: a refused apply changed the state: %s" % kept)
	var saved := gpu.save()
	var tick: int = saved.get("tick", -1)
	gpu.cleanup()
	return [said.size(), cost, 1 if kept == "equal" else 0, 1 if tick == 7 else 0]


static func apply_cost(gpu: LiquidGpuSolver, what: String, start: LiquidState, expected: LiquidState, edits: LiquidEdits,
		figures: Array[int], failures: PackedStringArray) -> String:
	## Clause 7: a dispatched apply at the sandbox's size. `start` goes up
	## and the driver's words are read, as a tick's readback leaves them,
	## so that the apply makes no read of its own; then the apply at
	## COST_TICK is timed, the call (the checks, the packing, the writes
	## and the recording: the main thread's time) and, apart, the wait
	## for what it submitted (the device's time), TIMED times after one
	## that is not timed. Appends the dispatches of one apply to `figures`
	## and returns the line: mean and maximum in microseconds, the reads
	## the timed applies made, the load average. The state after the last
	## is the twin's (`expected`).
	var none: Array[Dictionary] = []
	var call_sum := 0
	var call_most := 0
	var wait_sum := 0
	var wait_most := 0
	var dispatched := 0
	var reads := 0
	for n in range(TIMED + 1):
		gpu.upload_state(start)
		gpu.read_verdict()
		var recorded := gpu.dispatches_recorded()
		var read := gpu.device_reads()
		var began := Time.get_ticks_usec()
		gpu.apply(edits, none, CellTick.spigot_off(), COST_TICK)
		var called := Time.get_ticks_usec() - began
		began = Time.get_ticks_usec()
		gpu.settle()
		var waited := Time.get_ticks_usec() - began
		dispatched = gpu.dispatches_recorded() - recorded
		if n > 0:
			call_sum += called
			call_most = maxi(call_most, called)
			wait_sum += waited
			wait_most = maxi(wait_most, waited)
			reads += gpu.device_reads() - read
	figures.append(dispatched)
	var difference := LiquidParity.compare(expected, gpu.download_state())
	if difference != "equal":
		failures.append("the costs, %s: %s" % [what, difference])
	return "%s: %d dispatches, the call mean %d us and max %d us, the wait for the device mean %d us and max %d us over %d applies, %d read(s) by them (load %s)" % [
		what, dispatched, call_sum / TIMED, call_most, wait_sum / TIMED, wait_most, TIMED, reads, TestLiquidParityTick.load_average()]


static func rest_cost(gpu: LiquidGpuSolver, sandbox: Dictionary, figures: Array[int], failures: PackedStringArray) -> String:
	## Clause 7: a tick at rest at the sandbox's size. The sandbox's pool
	## at the apply's fixed point goes up asleep and not woken, an apply
	## that hands nothing is dispatched over it and a readback built, the
	## one tick more a pool that comes to rest pays; then TIMED ticks,
	## each an apply that hands nothing, a call of SUBSTEPS substeps and a
	## readback, are timed, the three calls together. Appends to `figures`
	## the dispatches and the reads of those ticks and returns the line.
	## The state after them is the twin's after the same calls.
	var none: Array[Dictionary] = []
	var rest: LiquidState = sandbox["rest"]
	var rested: LiquidState = sandbox["rested"]
	gpu.upload_state(rest, true, false)
	gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), COST_TICK)
	gpu.readback()
	var recorded := gpu.dispatches_recorded()
	var read := gpu.device_reads()
	var sum := 0
	var most := 0
	for n in range(TIMED):
		var began := Time.get_ticks_usec()
		gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), COST_TICK + 1 + n)
		gpu.run_substeps(0, SUBSTEPS)
		gpu.readback()
		var took := Time.get_ticks_usec() - began
		sum += took
		most = maxi(most, took)
	var dispatched := gpu.dispatches_recorded() - recorded
	var reads := gpu.device_reads() - read
	figures.append(dispatched)
	figures.append(reads)
	var difference := LiquidParity.compare(rested, gpu.download_state())
	if difference != "equal":
		failures.append("the costs, a tick at rest: %s" % difference)
	return "96x72, a tick at rest (an apply that hands nothing, a call of %d substeps, a readback): %d dispatches and %d reads over %d ticks, the three calls mean %d us and max %d us (load %s)" % [
		SUBSTEPS, dispatched, reads, TIMED, sum / TIMED, most, TestLiquidParityTick.load_average()]


static func stage_cost(gpu: LiquidGpuSolver, row: Dictionary, expected: LiquidState, failures: PackedStringArray) -> String:
	## Clause 7: one stage of the apply alone on a crowd's case. The case
	## goes up at its tick (stand_at), then the stage is timed, recorded,
	## submitted and waited for (run_boundary_stage), TIMED times after
	## one that is not timed. Returns the line: the dispatches of the
	## stage, mean and maximum in microseconds. The state after the last
	## run is the twin's (`expected`).
	var case_name: String = row["name"]
	var stage: String = row["stage"]
	var s: LiquidState = row["state"]
	var edits: LiquidEdits = row["edits"]
	var spawns: Array[Dictionary] = row["spawns"]
	var tick: int = row["tick"]
	var run_seed: int = row["seed"]
	var sum := 0
	var most := 0
	var dispatched := 0
	for n in range(TIMED + 1):
		LiquidParity.stand_at(gpu, LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), run_seed, tick))
		gpu.settle()
		var recorded := gpu.dispatches_recorded()
		var began := Time.get_ticks_usec()
		gpu.run_boundary_stage(stage, edits, spawns)
		var took := Time.get_ticks_usec() - began
		dispatched = gpu.dispatches_recorded() - recorded
		if n > 0:
			sum += took
			most = maxi(most, took)
	var difference := LiquidParity.compare(expected, gpu.download_state())
	if difference != "equal":
		failures.append("the costs, %s: %s" % [case_name, difference])
	return "%s (%s, %d dispatches): mean %d us and max %d us" % [case_name, stage, dispatched, sum / TIMED, most]


static func lists_cost(gpu: LiquidGpuSolver, s: LiquidState) -> String:
	## Clause 7: the cell lists on a crowd's state, the substep's stage as
	## an apply records it (its block's skip_enabled 0), timed as
	## stage_cost times a stage. No comparison: the stage is the substep
	## parity's.
	var sum := 0
	var most := 0
	var dispatched := 0
	for n in range(TIMED + 1):
		gpu.upload_state(s)
		gpu.settle()
		var recorded := gpu.dispatches_recorded()
		var began := Time.get_ticks_usec()
		gpu.run_stage("liq_cell_lists")
		var took := Time.get_ticks_usec() - began
		dispatched = gpu.dispatches_recorded() - recorded
		if n > 0:
			sum += took
			most = maxi(most, took)
	return "the cell lists of %d particles in one cell (%d dispatches): mean %d us and max %d us" % [s.live, dispatched, sum / TIMED, most]


static func costs(prepared: Dictionary, figures: Array[int], failures: PackedStringArray) -> PackedStringArray:
	## Clause 7. Returns its lines and appends to `figures` [the dispatches
	## of an apply that hands nothing at the sandbox's size, of one with
	## an energy edit a liquid cell, the dispatches and the reads of the
	## ticks at rest, the substeps the twin ran in them].
	var lines := PackedStringArray()
	var sandbox: Dictionary = prepared["sandbox"]
	var start: LiquidState = sandbox["start"]
	var plain: LiquidState = sandbox["plain"]
	var heated: LiquidState = sandbox["heated"]
	var edits: LiquidEdits = sandbox["edits"]
	var big := LiquidGpuSolver.new()
	big.setup(start.width, start.height, L.props(), LiquidApplyStates.SEED)
	if not big.available():
		failures.append("the costs: the solver has no device after setup")
		return lines
	lines.append(apply_cost(big, "96x72 with the sandbox's %d particles, an apply that hands nothing" % start.live, start, plain, LiquidEdits.new(),
		figures, failures))
	lines.append(apply_cost(big, "the same with an energy edit for each of the %d cells that hold liquid" % edits.size(), start, heated, edits, figures,
		failures))
	if sandbox["rest"] == null:
		failures.append("the costs: the sandbox's pool reached no fixed point of the apply in eight applies of the twin")
	else:
		lines.append(rest_cost(big, sandbox, figures, failures))
		var slept: int = sandbox["slept"]
		figures.append(slept)
	big.cleanup()
	var crowds: Array[Dictionary] = prepared["crowds"]
	var crowds_after: Array[LiquidState] = prepared["crowds_after"]
	var small := LiquidGpuSolver.new()
	small.setup(16, 16, L.props(), LiquidApplyStates.SEED)
	if not small.available():
		failures.append("the costs: the crowd's solver has no device after setup")
		return lines
	for n in range(crowds.size()):
		var row := crowds[n]
		var case_name: String = row["name"]
		lines.append(stage_cost(small, row, crowds_after[n], failures))
		if case_name == "crowd_one_key":
			var listed: LiquidState = row["state"]
			lines.append(lists_cost(small, listed))
	small.cleanup()
	return lines


static func case_of(line: String) -> String:
	## The case or the clause a difference's line names: its text before
	## its first ": " ("the costs, crowd_one_key: ..." names "the costs,
	## crowd_one_key"), the whole line when it holds no ": "; and for a
	## line of clause 1, "case <name>, <stage>: ...", the text up to its
	## stage, since some cases' names hold a ": " of their own ("case
	## size_walk_in_force_departs: the dead slot, liq_merge_split: live:
	## ..." names "case size_walk_in_force_departs: the dead slot,
	## liq_merge_split").
	var to := line.find(": ")
	if line.begins_with("case "):
		var earliest := -1
		for stage: String in [LiquidDispatchPlan.APPLY, LiquidDispatchPlan.COMPACT, LiquidDispatchPlan.SPAWN, LiquidDispatchPlan.MERGE_SPLIT,
				LiquidApplyStates.WHOLE]:
			var at := line.find(", %s: " % stage)
			if at >= 0 and (earliest < 0 or at < earliest):
				earliest = at
				to = at + 2 + stage.length()
	return line if to < 0 else line.substr(0, to)


static func by_case(lines: PackedStringArray) -> String:
	## The differences tallied by case (case_of), every key with its count
	## in the order the keys first occur; "none" when there is none.
	var counts := {}
	for line in lines:
		var key := case_of(line)
		counts[key] = int(counts.get(key, 0)) + 1
	var parts := PackedStringArray()
	for key: String in counts:
		parts.append("%s = %d" % [key, counts[key]])
	return "none" if parts.is_empty() else "; ".join(parts)


static func check(prepared: Dictionary) -> Dictionary:
	## The seven clauses against what prepare built. The result carries,
	## beside the name, the verdict and the message the runner prints
	## (which counts the differences, tallies them by case, by_case, lists
	## the first LISTED of them and gives clause 1's time, a figure for
	## the report and not a judgement), every difference found, under
	## "differences", for a tool that looks for one of them.
	var failures := PackedStringArray()
	var cases: Array[Dictionary] = prepared["cases"]
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var began := Time.get_ticks_msec()
	var alone := compare_cases(prepared, failures)
	var clause_1_ms := Time.get_ticks_msec() - began
	var rule := rest_rule(failures)
	var split := split_wakes(failures)
	var staged := stage_alone_wakes(failures)
	var lists := asleep_lists(failures)
	var batches := two_batches(prepared, failures)
	var items := stale_items(failures)
	var tail := tail_again(failures)
	var quiet := counter.logged()
	var left := fault_of_a_call(counter, failures)
	var own := fault_of_the_apply(counter, failures)
	var after_fault := fault_then_nothing(counter, failures)
	var in_tick := fault_in_a_tick(counter, failures)
	var range_checks := refused(counter, failures)
	var loud := counter.count() - quiet.size()
	var cost_figures: Array[int] = []
	var times := costs(prepared, cost_figures, failures)
	var after := counter.count() - quiet.size() - loud
	OS.remove_logger(counter)

	var with_edits := 27
	var plain := 21
	var tail_wanted: Array[int] = [22, 22, 235, 16, 16, 256]
	tail_wanted.append_array(TAIL_SECOND)
	tail_wanted.append_array(TAIL_SECOND)
	var case_checks: int = alone["compared"]
	var released: bool = alone["released"] and rule["released"] and batches["released"]
	var dispatches: Array = rule["dispatches"]
	var cover: Array = rule["cover"]
	# [the clause, what its figures are, the figures, the figures expected]
	var clauses: Array[Array] = [
		["the rule", "the dispatches of the applies a to l", dispatches, [plain, 0, 0, with_edits, 0, 0, plain, plain, plain, 0, with_edits, plain]],
		# One read, apply e's own: the verdict was not known after d.
		["the rule's reads", "[the reads the twelve applies made, the wake word after apply j]", [rule["reads"], rule["woken"]], [1, 1]],
		# One particle of 400_001 splits in two; the call is recorded and both substeps run: 2 substeps run on the device since its setup.
		["a pool asleep that a split wakes", "[the wake word after the apply, the twin's live count, the substeps the twin ran, whether the device's call was recorded, the substeps the device ran]",
			split, [1, 2, 2, 1, 2]],
		# The remove wakes; the call of two runs both substeps on the twin and on the device and none is skipped.
		["a pool woken by a remove", "[the wake word after the apply, the substeps run by the twin, by the device, skipped on the device]",
			rule["remove"], [1, 2, 2, 0]],
		# The stage splits the one particle and wakes the device; the call is recorded and both substeps run: 2 run on the device since its setup.
		["a stage alone that wakes", "[the wake word after the merge and split run alone, the twin's live count, whether the device's call was recorded, the substeps the twin ran, the substeps the device ran]",
			staged, [1, 2, 1, 2, 2]],
		# The energy edit's apply is dispatched whole on the pool asleep, and an energy edit does not wake.
		["a pool asleep whose lists are stale", "[the dispatches of an apply with an energy edit, the wake word after it]", lists, [with_edits, 0]],
		# Three particles and the one of the request the pool took: 4, by one read of the scalars; asked again, the count is held.
		["the cover", "[live_count() after a spawn, the reads it made, live_count() again, the reads it made]", cover, [4, 1, 4, 0]],
		# Twenty rows at a room of sixteen: two batches; the apply's 21 dispatches, the five of the cell lists and one of the edits a batch.
		["two batches", "[the batches of edits_two_batches, the dispatches of its apply]", [batches["batches"], batches["dispatches"]], [2, plain + 5 + 2]],
		# One batch each, the first of three items and three rows, the second of one item and three rows.
		["a batch's items", "[the dispatches of an apply with an energy for three cells, of one with three edits of the first]", items,
			[with_edits, with_edits]],
		# 250 laid, six free; the first apply's remove frees sixteen and 22 of the 301 entries are taken; 250 + 1 rows wait and the count takes 16 of
		# them off: 235 handed again; the second apply's remove frees sixteen and 16 are taken, eight of cell 3 and eight of cell 5 (TAIL_SECOND, on
		# each side); the pool is full, 256.
		["a list longer than the pool, its tail handed again in the bridge's order", "[the entries the first apply took on the twin, on the device, the rows handed again, the entries the second apply took on the twin, on the device, the live count; then of the second apply's sixteen, on the twin and on the device: those in cell 3, their amounts, their energies, those in cell 5, their amounts, their energies]",
			tail, tail_wanted],
		["a fault a call left", "[lines by the halted call, lines by the apply, the state the twin's]", left, [0, 1, 1]],
		["the apply's own fault", "[lines by the apply, lines by the read, the state as it went up, the apply made again the twin's, the lines it logged]",
			own, [0, 1, 1, 1, 0]],
		# The halted apply records its 21; one error by the reads, whether one or two; the apply after them is dispatched, 21, and leaves the twin's state.
		["the rule after the apply's own fault", "[the halted apply's dispatches, lines by the read(s), the dispatches of the apply that hands nothing after them, the state the twin's] after one read and after two",
			after_fault, [plain, 1, plain, 1, plain, 1, plain, 1]],
		# One error; the readback behind the fault by the slow road; the apply after it dispatched; then 1 + 12 * 93 + 8 = 1125 dispatches
		# (the opening check, twelve substeps of 93, the settle stage's 28 among them, the readback's 8) and one read, then nothing.
		["the apply's own fault in a tick", "[lines by the halted calls and the readback behind them, the readbacks that took the slow road among them, the dispatches of the apply after it, the dispatches and the reads of the next tick, of the one after it, the state the twin's]",
			in_tick, [1, 1, plain, 1125, 1, 0, 0, 1]],
		["the range checks", "[lines by the three applies, dispatches, the state kept, the tick kept]", range_checks, [3, 0, 1, 1]],
		# At 96x72: the apply's 21 and 27; four ticks at rest record nothing and read nothing, and the twin ran no substep in them.
		["the costs' counts", "[the dispatches of an apply that hands nothing at 96x72, of one with an energy edit a liquid cell, the dispatches and the reads of four ticks at rest, the substeps the twin ran in them]",
			cost_figures, [plain, with_edits, 0, 0, 0]],
	]
	var expected := PackedStringArray()
	var got := PackedStringArray()
	for clause in clauses:
		var clause_name: String = clause[0]
		var what: String = clause[1]
		var figures: Array = clause[2]
		var wanted: Array = clause[3]
		expected.append("%s, %s = %s" % [clause_name, what, str(wanted)])
		got.append(str(figures))
		if figures != wanted:
			failures.append("%s: expected %s = %s, got %s" % [clause_name, what, str(wanted), str(figures)])
	if not quiet.is_empty():
		failures.append("the quiet part logged %s" % str(quiet.slice(0, 4)))
	# A fault a call left, the apply's own, its two after one read and after two, its one in a tick's calls, and the three refusals.
	if loud != 8:
		failures.append("the faults logged %d line(s), not 8" % loud)
	if case_checks != cases.size():
		failures.append("%d of the %d cases were compared" % [case_checks, cases.size()])
	if cases.size() != CASES:
		failures.append("the fixture gave %d cases, not %d" % [cases.size(), CASES])
	# compact_dead_first, compact_dead_last, compact_dead_run and compact_all_dead: each drops a particle with slots that look alive past its live count.
	if int(alone["gathered"]) != 4:
		failures.append("%d compaction(s) dropped a particle under slots past the live count that look alive, not 4" % int(alone["gathered"]))
	if after != 0:
		failures.append("the costs logged %d line(s)" % after)
	# Two applies and a tick at rest at the sandbox's size, the crowd's nine cases and the cell lists.
	if times.size() != 13:
		failures.append("the costs gave %d line(s), not 13" % times.size())
	var ok := failures.is_empty() and released and cases.size() > 0
	var msg := ("expected each of the %d cases' stages to leave the twin's state over stale slots, with the twin's count taken, wake and live count, and the slots "
		+ "past the new live count as they were; %s; the sandbox's two applies, its ticks at rest and the crowd's nine stages equal to the twin's; nothing "
		+ "logged in the quiet part or by the costs, eight lines by the faults and every solver released; got %d "
		+ "compared, %s; logged in the quiet part %s, %d line(s) by the faults, %d by the costs, released %s; %d difference(s) (by case: %s)%s%s; "
		+ "clause 1 took %d ms; the costs: %s") % [
			cases.size(), "; ".join(expected), case_checks, "; ".join(got), str(quiet.slice(0, 4)), loud, after, str(released), failures.size(),
			by_case(failures), "" if failures.is_empty() else ", the first: ", "; ".join(failures.slice(0, LISTED)), clause_1_ms, "; ".join(times)]
	return {"name": TEST_NAME, "pass": ok, "msg": msg, "differences": failures}
