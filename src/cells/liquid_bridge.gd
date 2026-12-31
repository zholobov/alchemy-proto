class_name LiquidBridge
extends RefCounted
## The bridge between the liquid solver and the cell world (liquids design
## 2026-11-02, sections 3, 6.8, 7.1 to 7.4 and 8; builder check questions
## 1 and 3; plan Tasks 12, 13, 15b and 16): at the tick boundary it builds
## the cell world from the solver's readback (build, below), applies the
## cell world's edits and spawns to the solver (apply, below) and books
## every transfer in its ledger (BridgeLedger, per tick: CellTick clears
## it before the tick's inputs, ruling R34). A pure function of the world,
## the props, the readback and its own carried portions; nothing here
## touches the scene. Every body is integer-only (P8): the energies are
## shares by the fine chain of CellWorld (R2) and sums of them, and the
## one division is the displacement law's.
##
## take_readback(solver), design 3 step 1, the boundary's first act
## (ruling R140 of 2026-11-12): solver.readback() is taken (held or
## built; a held one carries no flow, ruling R31), before anything of the
## tick has changed the world. A solver that cannot be used
## (LiquidSolver.unusable: its substance table was refused at setup, it
## has no device, a read of its device failed and it is lost, or the
## state it holds is out of the range its stages index by) hands none,
## and neither does one a read fails in that very call: the bridge then
## says why and changes nothing, the readback of the build before stays with the rows
## that wait and the books, and the tick does not run (CellTick.run_tick).
## Until the ruling the build took the readback itself, behind the
## world's begin, and read its width off whatever came back.
##
## build(sleep, messages), design 7.4, the boundary's step 2, on the
## readback just taken: the previous tick's handed figures are cleared
## (what was handed is in this merge, or refused again and booked again
## below),
## the spawn entries the particle pool refused at the last apply are
## handed again as requests of this tick (the pool's bound, below) and
## the spigot sums are booked; then (where the build is not the identity,
## and over the cells that can differ: the two paragraphs behind this
## list)
## 1. in cell order, the liquid's share leaves: the cell's energy drops by
##    liquid_energy_share (energy_share of the fine thermal mass of its
##    OWNER_LIQUID portions, formed on the cell as it stands, the function
##    that formed the apply's set_energy, so what leaves is what the solver
##    was given), every OWNER_LIQUID portion's amount is zeroed and the
##    cell compacted;
## 2. the displacement (builder check question 3): every open cell holding
##    atmosphere gas (gas_quantity > 0) that the merge's room-taking
##    portions would close,
##      room(cell) - merge_room_taking(cell) <= 0  and  merge_liquid(cell) >= LIQ_MIN_Q,
##    merge_room_taking the sum of the cell's slots of every kind (liquid,
##    sediment, bubbles) and of its overflow entries, merge_liquid the
##    liquid and sediment among them (the cell world's liquid_amount of the
##    merged cell: no bubble), joins the blob, ascending; over it
##    GasDisplacement.run with keep_pore_gas false (liquid has no pores: a
##    closing cell gives all of its gas) and the exit predicate "not closed
##    by the merge", the same two conditions on a cell outside the blob:
##    after step 1 no cell holds liquid, so the closed rule read on the cell
##    as it then stands would make every cell an exit, and a cell under
##    liquid takes none (7.4). Gas with no way out stays, and the gas pass
##    traps it at the next tick (the entrainment of 7.4). A sky cell is
##    exempt (ruling R76): nothing of the merge enters it (step 3), so the
##    merge closes no sky cell; its gas stays as the gas pass left it and
##    it stays an exit for the gas of a cell the merge does close. In a
##    build whose readback has no overflow entry the blob's test of a cell
##    that holds a portion and is no wall is one walk of its slots and,
##    when it holds gas and is no sky cell, one walk of its merge slots,
##    with gas_quantity, room and _closes written in place and the arrays
##    read through locals taken once, counting such cells (blob_tested);
##    in a build that has one, gas_quantity and _closes themselves test
##    each cell;
## 3. in cell order, the portions enter through add_with_energy: first the
##    escaped portions carried from the previous build (below), then the
##    cell's merge slots as OWNER_LIQUID with their amounts and energies (a
##    slot of a gas-phase substance is a bubble, of a powder-phase one
##    sediment: the world keys portions by substance and owner, and
##    is_sediment below is that reading of a portion, the one the handoff
##    pass's rest rule shares), then the cell's escaped entries as
##    OWNER_GAS (the gas joins the atmosphere of the cell it converted in,
##    7.5), then the readback's overflow entries for the cell as
##    OWNER_LIQUID, each logged "tick build: cell %d holds a fifth
##    substance, raise MERGE_SLOTS" (7.2); the cell is compacted. A
##    refused add (no free slot: add_with_energy returns -1 and the world
##    counts the overflow) is logged "tick build: cell %d has no slot for
##    %s" and nothing is dropped: its amount and energy are booked as
##    handed, on the solver's side and not in the world, so the identity
##    holds. A refused merge slot or overflow entry stays in the solver's
##    particles, which the next merge presents again (a copy carried by
##    the bridge would enter twice); a refused escaped entry is gone from
##    the solver (the particle died at the surface and the sums were
##    cleared at the readback), so the bridge keeps it in carried_over and
##    adds it first at the next build, booking it again while it waits.
##    A sky cell (CellWorld.MASK_SKY) takes no merge slot and no overflow
##    entry (ruling R76 of 2026-11-10, plan Task 15b: the sky is the
##    world's boundary, core 6.5.7, for the solver's matter as for gas;
##    the grid had no way to lose liquid, so a spigot left on compressed a
##    full vessel without bound, where a full cauldron overflows at its
##    rim). Each of them leaves the world: its amount and its energy sum
##    are booked in the ledger's sky figures (book_sky) and a remove of
##    its whole amount is queued on edits, add_remove(cell, substance,
##    kind, amount, total), total the key's whole amount in the cell as
##    the merge reports it, so the tick's apply kills exactly the
##    particles the merge described and at the hash point the solver
##    holds nothing in a sky cell that the merge reported. What the
##    tick's spawns put there stands until the next build, which takes
##    it by this law (ruling R82 of 2026-11-10, plan Task 15b: liquid
##    painted into a sky cell stays an input, since of the masks
##    CellTick refuses a wall alone, and its request spawns at the
##    apply as in any cell). The remove is the edit kind the handoff
##    pass queues for sediment at rest and LiqApply's walk is as it
##    was, so the GLSL stages have one walk to transcribe; what is new
##    is in its contract: a key the merge reports in several places has
##    several removes in the cell, each with the key's whole amount as
##    its total, and a later one finds less than its total in the
##    particles (LiqApply's header). Nothing is logged for a slot that
##    leaves (a fifth key is logged as in any cell) and nothing is
##    handed. The cell's escaped entries and carried portions are
##    credited as in any cell, and the gas pass's sky reset then books
##    that gas as it books any gas in a sky cell. One function, _take,
##    hands every merge portion on, into the world or out through the
##    sky, so what enters an open cell is what leaves a sky cell.
##    And every portion handed on is measured against the portion's
##    bound, CellWorld.PORTION_MAX_Q (rulings R65 and R135 of 2026-11-12:
##    32 cells of one substance in one cell, the amount up to which the
##    arithmetic of a liquid portion is exact for every substance a
##    solver's table admits). The figure read is the cell's liquid-owned
##    portion the merge portion joined, where it entered (a key the merge
##    reports in several places is one portion of the world), and the
##    merge portion's own amount where it left by the sky or was refused
##    (a sky key the merge reports in a slot and in an overflow entry is
##    measured row by row: each row is booked out and removed by itself
##    and nothing joins them, so two rows under the bound say nothing
##    though their sum is above it; this is the message's count alone).
##    A figure above the bound is not cut and not lost: it enters, leaves
##    or waits as any other, the books hold it, and the build says so
##    once a tick, with how many portions are above the bound and the
##    cell, the key and the amount of the largest (the first met of equal
##    ones, cells ascending and a cell's slots before its overflow
##    entries): "tick build: %d liquid portion(s) above the bound of %d
##    quanta, the largest %d of %s (kind %d) in cell %d".
##    And each open cell's whole liquid fill is measured against the same
##    bound (ruling R147 of 2026-11-12): the sum of the merge portions
##    handed on in the cell, every key and every kind together, the ones
##    the cell refused among them (the solver holds their particles
##    there). The solver's cell mass, one word, leans on that fill and
##    not on any one portion: stage 3b weighs a supported or majority gas
##    particle at the cell's dominant density (LiqMass, ruling R24, which
##    stands for gas alone since S25 of the settling design's amendment
##    1), and stage 3c weighs the cell's liquid and sediment at the
##    density of its slabs (LiqDensity.rho_liquid, between the lightest
##    and the densest slab's density_q, each a substance of the cell's
##    own particles), so a cell whose whole fill is at or under the
##    bound weighs inside the word whatever its mix (LiquidTableRange's
##    mass term), and one above it may not, with every portion under
##    the bound. The cells
##    above it are said once a tick, in a line of their own behind the
##    portions': "tick build: %d cell(s) hold more liquid than the bound
##    of %d quanta, every key together, the fullest %d in cell %d" (the
##    first met of equal ones, cells ascending); nothing is cut. A sky
##    cell's fill is not measured: its liquid leaves. The measure is the
##    build's, at the tick's boundary: between two boundaries nothing
##    measures a cell (there the twin stops on the store's assert and
##    the device keeps the low word). No law caps what arrives in a
##    cell; the settle stage bounds what a pool keeps (the settling
##    design, 2026-11-23, 7.4; its amendment 1's C14; its amendment 3's
##    C33 and that call's note of 2026-12-27). At rest a cell and a
##    particle, except inside a region closed by obstacles that holds
##    more than its room (gate H4's own verdict there, C14): odd:sealed,
##    25.5 cells of water in a sealed box of 24, rests with its fullest
##    cell at 1_184_192 quanta and 4 cells over
##    (tests/perf/liquids/settling/logs/amendment3/h9/odd.log). While a
##    pour runs, the bound read at every tick's end is C33's, a gate:
##    the probe's one-liquid pours are held at every tick's end to
##    1_310_976 quanta; water poured onto mercury reached 1_580_945 at a
##    tick's end, which the owner accepted on 2026-12-27 "as a known
##    limit of this plan (limit 51), with a gate so that it cannot grow
##    unnoticed; a fix is not part of this plan". The fills inside a
##    tick are read by no gate, and more than a cell and a quarter
##    arrives there: in that pour up to 1_696_102 quanta at a mark of a
##    tick under the flat law, the largest over its worst ticks
##    (tests/perf/liquids/settling/logs/amendment3/pour2_trace/README.md).
##    The settling probe's deep column of mercury held 3_315_788 at its
##    second tick, the fullest at a tick's end on the record of h9
##    (tests/perf/liquids/settling/logs/amendment3/readings/fullest.txt).
##    All are under PORTION_MAX_Q; the two messages are how a run past it is
##    seen.
##    A merge portion of no amount (a slot in use or an overflow entry
##    that holds none; no solver hands one: BridgeReadback's header has
##    the stages' lines) is handed on as any other, which leaves its
##    energy in the cell and no portion (the compaction drops it), and
##    is said at every tick: "tick build: cell %d holds a merge portion
##    of %s with no amount" (plan Task 22b's fix round 1, ruling R164: a
##    build that hands one on is not the identity, and the line is what
##    makes the next one be made).
## Then every cell whose portions or energy changed is marked for the
## chunk sleeper (sleep.mark_cell): a cell whose merge returns the portions
## it gave, substance for substance and amount for amount, the order of its
## slots aside, at the energy it had, is not, so a resting pool wakes
## nothing (design 6.4); the displacement marks the cells it moved gas
## between, and a credited escaped portion marks its cell.
##
## Where the build is the identity (plan Task 22b of 2026-11-15, ruling
## R132; design 6.4: a pool at rest costs nothing). A solver asleep hands
## back the readback it holds, the same object (the interface's word:
## LiquidSolver.readback), and the world then holds what the build would
## write. The build then does only what does not read the merge (the
## handed books' clear and the waiting spawn entries handed again),
## counts itself in builds_skipped and says so in `rested`; a build that
## runs is counted in builds_run. The condition is one function,
## _build_is_identity, with its proof clause by clause. The differential
## tests (tests/unit/test_liquid_bridge_rest.gd) hold the bridge, tick
## for tick, to one that never rests (_never_rests, a test's seam) and
## to the bridge as it was before the task (ReferenceLiquidBridge).
##
## The cells a build walks (the same task). Step 1 walks the cells the
## last build left liquid in (_liquid_cells: nothing else enters a
## liquid-owned portion, see the member), or every cell while the bridge
## does not know them (the first build, and the first behind a load).
## Steps 2 and 3 walk, ascending, the cells step 1 dropped and the cells
## the readback or a carried row names: a cell with a merge slot (found
## by its first slot: a cell's slots are taken from the first on,
## BridgeReadback), an overflow entry, an escaped entry or a carried
## row. No other cell can change: step 1 drops nothing where no liquid
## is, the merge closes no cell it does not name, and step 3 enters
## nothing where nothing is named; a cell outside the walk into which
## the displacement moves gas is marked by the displacement. Until the
## task every step walked every cell and step 3 compacted each: a cell
## no step touched has no empty slot to drop (exact R3: the pass that
## empties a slot drops it). The order of every effect is as it was:
## cells ascending within a step, and within a cell the carried rows,
## the slots, the escaped entries, the overflow entries. The overflow
## list is read through an index by cell, made once a build
## (_index_overflow), where three functions walked the whole list for
## every cell. Three kinds of cell skip the general functions, to the
## same words. A cell of the list of the cells that hold liquid that is
## no wall and holds no portion with a solvent word is dropped in step
## 1's walk of that list (_drop_and_list), its share formed from the
## tables _fine_tables forms at that walk's head; _drop_liquid drops
## every other cell, and whole one that holds nothing but undissolved
## liquid. And step 3's loop (build) enters by itself an open cell that
## has no escaped entry and no overflow entry and whose merge slots in
## use hold an amount above 0 each: into no portion of its own, when it
## holds none as step 3 reaches it and its slots sum to the portion's
## bound or less; else beside the portions it holds, when it has a slot
## for each of its merge slots in use.
##
## apply(solver, tick_index, spigot, sleep), design 3 step 4 and 7.3, the
## boundary's step 4 after the passes and the handoff pass: the edits the
## tick queued on edits (the build's removes for the merge portions of a
## sky cell, each already booked out by the sky, ruling R76, and the
## handoff pass's, each already credited to its taker in the world's
## books as it was queued) gain a
## SET_ENERGY for every cell holding an OWNER_LIQUID portion whose figure
## differs from the merge's energy for the cell (readback.cell_energy, 0
## for a cell the merge gave nothing) or that an amount edit touched this
## tick (then after that edit: the solver repartitions energy through
## SET_ENERGY alone), the figure being liquid_energy_share on the cell as
## it stands after the passes plus the energy of the merge portions the
## build refused for the cell (they stay in the solver's particles and
## not in the world, booked as handed; the solver partitions the figure
## among all of the cell's particles, so the refused energy must be in
## it for the books to hold while the portion waits); a resting cell
## nobody touched gets none, its share being what the merge read back.
## The edits are sorted (LiquidEdits.sort), the tick's spawn requests
## (CellWorld.spawn_requests in their canonical order, the matter and its
## energy already out of the world's books) are booked as handed, once,
## additively to the carried figures the build booked, and go to the
## solver as its spawns; the obstacle mask (design 6.8: 1 on a wall cell
## and on a cell whose settled powder, as the powder pass leaves the flag,
## is at or above PowderPass.POWDER_SOLID_Q) is formed and uploaded
## through set_obstacles on the first apply and whenever it changed (a
## change wakes the solver); then solver.apply takes the edits, the
## spawns, the spigot event and the tick index, and the bridge's two
## edits objects swap: the batch sent becomes sent, kept for the inspector
## and the tests until the next apply, and the object that was sent until
## then becomes edits, cleared (S5: none is made per tick; a solver reads
## the edits within its apply and keeps no reference to them).
## The apply's walks (plan Task 22b). The SET_ENERGY walk visits the
## cells the tick's build left liquid in (_liquid_cells: no other cell
## holds a liquid-owned portion), and no cell at all while the liquid
## rests (rests: the tick's build was the identity and no chunk that
## holds liquid was written since, so each such cell's figure is the one
## the last apply compared and found equal). The obstacle mask is formed
## over the chunks that were active in the tick or are marked changed
## (_form_mask: a cell's entry follows its settled flag and its powder,
## which are written in an active chunk or with a mark), and over every
## cell on the first apply, behind a load and for a caller that hands
## no sleeper; the mask is one array, written in place where an entry
## changed, where two were swapped until the task. Both walks write the
## law functions they repeat in their loops, the arrays read through
## locals taken once: the SET_ENERGY walk forms each portion's fine
## thermal mass from two tables of the props' density-capacity products
## (_fine_hi and _fine_lo, formed at the walk's head by _fine_tables) and
## the share of a cell that holds a portion of another owner, no wall
## and no dissolved portion from its two sums (liquid_energy_share),
## counting such cells (shares_in_place); the walk of the mask over the
## chunks writes is_obstacle.
##
## The pool's bound (ruling R108 of 2026-11-11, plan Task 21a). The
## solver's particle pool holds LiquidState.capacity_of slots and nothing
## appends past it: its spawn stage takes the entries of the requests
## (LiqSpawn.expand over the sorted list, one entry per particle) in
## their order while a slot is free and refuses the tail. A refused entry
## is in neither the world (its matter left as the request was made) nor
## the solver; it is never lost and never in a place the books do not
## count: it stays handed, booked by the apply with the tick's requests,
## and it returns as a request. How many entries were taken is the
## solver's to say, and the GPU solver's count is on the device until
## the next readback, so the road is the same for both solvers and reads
## nothing at the apply:
##   - at the apply the bridge keeps the entries the pool may have
##     refused (waiting, with waiting_first the place of the first of
##     them in the list handed). The slots the readback counted,
##     readback.live, are the most the spawn stage finds in use (nothing
##     appends between the readback and the spawns, and the compaction
##     before them only frees), so the first capacity - readback.live
##     entries are sure of a slot and are not kept. Far from the pool's
##     bound nothing waits and the list is empty;
##   - at the next build the readback says how many entries the stage
##     took (spawns_taken), the entries from that count on are appended
##     to the tick's spawn requests, one message says so, and the tick's
##     apply hands them with the tick's own requests and books them as
##     handed again. An entry waits this way, tick after tick, until the
##     pool has room, as an escaped portion a full cell refused waits in
##     carried_over;
##   - a count under the entries that were sure of a slot is no count of
##     an apply that ran: the spawn stage finds at least the slots the
##     readback left free. It is what a solver whose apply ran not at all
##     reports (the GPU solver's, when a fault halted the apply: it took
##     none, LiquidGpuApply's header; ruling R140 of 2026-11-12; the twin
##     has no fault to halt on and never reports one, which the pool's
##     tests hold). Entries are taken in their order, so every row that
##     waited was refused and is handed again, by the same arithmetic;
##     and the entries between the count and the first that waited, which
##     were sure of a slot and so not kept, are in no book: the build says
##     how many are lost (lost_before), in a message of its own. Until the
##     ruling the device's count was then the apply before's, of another
##     list, and the rows were cut by it or the build stopped on its
##     assert. The loss is said whether or not a row waited (ruling R154
##     (6) of 2026-11-15): the count of entries that were sure of a slot
##     is kept at every apply (_sure; waiting_first is that count only
##     while a row waits), so far from the pool's bound, where nothing
##     waits, a count under it is said too. That count is state at the
##     hash point (ruling R159 of 2026-11-15): no array of the world and
##     no hash depends on it, but the line a build says does, and a run
##     loaded from a save says what the run it was saved from says; so
##     the save holds it and the load restores it (a save made before
##     the ruling has no such key, and its load takes the count from
##     waiting_first, as every load did: behind such a load the loss is
##     said when a row waited);
##   - the entries kept one by one are only those the pool could take at
##     all, the ones before the capacity's place in the list handed
##     (ruling R137 of 2026-11-12: a request is as many entries as it
##     holds cells and nothing bounds a request, so a request of very
##     many cells is never formed whole). An entry behind as many as the
##     pool has slots is refused whatever the pool holds, so what lies
##     there waits unformed, as the rest of its request, one row a
##     request (LiqSpawn.rest_of), behind the entries: the count taken
##     never reaches such a row, the build hands it again whole with the
##     entries, and at the next apply it divides into the very parts it
##     was the sum of. The list is then at most the capacity and a row a
##     request long.
## It is the road with the least new state. The other, to put a refused
## entry back into its cell as world matter, has no owner for a liquid
## request (liquid in the world is the solver's portion, which the next
## build drops) and would add a rule per kind; a request, by contrast, is
## what the entry was, the passes already count it against the cell's
## room (CellTick._requested) and the ledger already books it. What waits
## is state at the hash point, like carried_over: the save holds it,
## CellTick.state_hash folds it after the solver's hash (fold_waiting; a
## bridge with nothing waiting folds nothing, so the hash of a tick whose
## pool is not near its bound is as it was) and the load restores it.
## The carried rows are folded behind what waits, for the same reason
## (fold_carried; the liquids plan's final review, I1, 2026-12-27): they
## too are matter held in neither the world nor the solver at the hash
## point, and a bridge with nothing carried folds nothing for them. The
## spigot is kept inside the pool by the tick, which cuts the rate it
## hands the solver to the room the pool is sure to have (pool_room,
## CellTick._spigot_of_tick).
##
## save() and load(data, solver), exact P6 and liquids design 8 (rulings
## R46 of 2026-11-09, plan Task 16, and R108): the bridge's part of a
## save taken at the hash point, after the apply and before any substep.
## Its state there is carried_over, what waits and the count of entries
## the last apply held sure of a slot. The escaped portions
## a full cell refused at the last build are in neither the world (the
## add was refused) nor the solver (the particle died at the surface and
## the sums were cleared at the readback), so a save without them loses
## that gas; and the spawn entries the pool may have refused are in
## neither until the next build hands them again; and the count of
## entries sure of a slot is what the next build's line on an apply that
## ran not at all is said from (ruling R159: the pool's bound, above).
## save() returns {"carried_over": a deep copy, "waiting": a deep copy,
## "waiting_first": the int, "sure": the int} and load restores deep
## copies of them.
## Nothing else of the bridge outlives the hash point: the readback is
## replaced at the next build, the edit queue is empty after the apply and
## the batch sent is kept for readers alone, the ledger is the tick's own
## and the scratch is rebuilt by every build that runs and by every
## apply that makes its walk (a build that is not made leaves the
## refused energies as the last build that ran left them, zeros by the
## condition's clause 3, and an apply at rest refills no mark of an
## amount edit). What the bridge keeps of its last build and its last
## apply to know the next build for the identity (the readback's
## object, the cells left liquid, whether the build said something and
## the apply stirred the solver, the sleeper the build was handed and
## that sleeper's count of ticks) is not state: a loaded bridge takes
## none of it for the loaded world's and builds, which is exact whatever
## the saved bridge would have done (a build that is not made is the
## identity). The obstacle mask
## is not saved either: nothing changes the world between the apply and
## the hash point, so the mask the apply uploaded is is_obstacle over the
## saved world, and load forms it again by that rule and uploads it. It
## must be uploaded at the load and not left to the next apply: a freshly
## set-up solver holds no obstacle, the save tick's substeps run before
## that apply (the liquid would cross the walls), and the handoff pass of
## the next tick reads obstacle_mask before its apply rebuilds it.
##
## Two consequences of the SET_ENERGY rule. A film that shares its cell
## with gas is as a rule sent an edit on its first tick, at rest as well:
## the cell holds one energy, and the liquid's share of it by fine thermal
## mass is not, to the quantum, the energy its particles brought; the
## solver then holds the share, the next merge returns it to a cell that
## gave it and no edit follows, so the mirror settles in one tick. And
## readback.cell_energy sums the cell's merge slots alone, so a cell
## holding an overflow entry (a fifth key, the path the build logs at
## every tick) is sent a SET_ENERGY at every tick: the figure counts the
## entry, the merge's sum does not, and the figure is the right one.

## The word fold_carried folds before the carried rows: below every word
## that begins what waits or an entry of it (waiting_first and a cell are
## 0 or more), so the fold of one list cannot be read as the other's.
const CARRIED_MARK := -1

var world: CellWorld
var props: CellProps
## The books of the identity.
var ledger := BridgeLedger.new()
## The readback the last build consumed; replaced at every build and
## valid until the next one: the handoff pass and the apply read it within
## the tick and the inspector after it (the apply leaves it in place,
## ruling R36). The bridge keeps the object the last build was made on
## (_built_on) to know the held readback by, and reads nothing of it
## there; nobody else keeps it past the next build, where the solver
## hands the held object back and mutates it.
var readback: BridgeReadback = null
## The edits queued during the tick, consumed by apply, which leaves an
## empty queue here: the object that was sent until then, cleared (the
## two swap at every apply). Two writers: the build, a remove for each
## merge portion of a sky cell (ruling R76, plan Task 15b), and the
## handoff pass, a remove for sediment at rest (plan Task 14).
var edits := LiquidEdits.new()
## The edits the last apply sent, sorted, with the SET_ENERGY edits it
## formed; empty until the first apply, and the last apply's until the
## next one, which clears the object and makes it the queue: a reader
## takes what it needs before then and keeps no reference across it.
var sent := LiquidEdits.new()
## 1 per cell the solver treats as an obstacle (design 6.8), cell_count
## long, as the last apply uploaded it.
var obstacle_mask := PackedInt32Array()
## Escaped portions a full cell refused at the last build, {cell,
## substance, kind KIND_GAS, amount, energy}, added as OWNER_GAS first at
## the next build.
var carried_over: Array[Dictionary] = []
## Spawn entries the last apply handed that the particle pool may have
## refused (ruling R108 of 2026-11-11; the class header), {cell,
## substance, kind, amount, energy} in the order they were handed: the
## entries from waiting_first on of LiqSpawn.expand over the sorted
## requests, as far as the capacity's place in the list, and behind them
## what lies past it as the rest of each request, a row a request (ruling
## R137: no pool takes it at this apply, and it is not formed). Empty
## unless the pool nears its bound; the next build hands the refused
## ones among them again and empties it.
var waiting: Array[Dictionary] = []
## The place of waiting's first entry in the list the last apply handed;
## 0 while nothing waits.
var waiting_first := 0
## How many entries of the list the last apply handed were sure of a slot
## (the class header: the pool's bound), whether or not a row waited
## behind them: every apply sets it (_keep_waiting), and the build behind
## that apply reads it, to say what an apply that ran not at all lost. In
## the save (ruling R159): the build behind a load says the same.
var _sure := 0

## Whether the tick's build was the identity and was not made (the class
## header; _build_is_identity): every build sets it. The handoff pass and
## the apply read it through rests().
var rested := false
## The clauses of _build_is_identity that failed at the last build, as
## bits: 1 the readback is not the object the last build was made on, 2
## it brings a flow or the bridge carries a row, 4 the last build that
## ran said something, 8 the last apply stirred the solver, 16 a chunk
## that holds liquid is awake or one beside it is marked, 32 the sleeper
## is another than the last build's or has not begun one tick since; 0
## when the build was the identity. Why a build was made, for the
## tests, the probes and the inspector.
var denied := 0
## The builds that ran and the builds that were not made, since the
## bridge was made: counts for the tests, the probes and the inspector.
var builds_run := 0
var builds_skipped := 0
## The cells of the last SET_ENERGY walk (_form_set_energy) whose share was
## formed in its loop: each cell that holds a liquid-owned portion and a
## portion of another owner, is no wall and holds no portion with a
## solvent word. Set to 0 at the walk's head; an apply that makes no walk
## (the liquid rests) leaves the last walk's figure. A count for the
## tests, not state: no hash and no save holds it.
var shares_in_place := 0
## The cells of the last build that ran whose blob test _displace made in
## its loop: each cell of the build's list that holds a portion and is no
## wall, in a build whose readback has no overflow entry (counted before
## its gas is tested). Set to 0 at _displace's head; a build that is not
## made (the identity) leaves the last figure. A count for the tests, not
## state: no hash and no save holds it.
var blob_tested := 0
## The cells of the last build that step 3 entered by its first direct
## entry, in its loop: each open cell of the build's cells with no
## escaped entry and no overflow entry, whose merge slots in use hold an
## amount above 0 each, that holds no portion as step 3 reaches it
## (behind its carried rows) and whose merge slots sum to
## CellWorld.PORTION_MAX_Q or less; a cell that no merge slot names is
## among them. Set to 0 at build's head, as the two counts below, so a
## build that is not made (the identity) reads 0 in the three. A count
## for the tests, not state: no hash and no save holds it.
var entered_alone := 0
## The cells of the last build that step 3 entered by its second direct
## entry, in its loop: each cell of the same kind (open, no escaped entry,
## no overflow entry, every merge slot in use above 0) that the first
## entry does not take and whose portions and merge slots in use are
## together CellWorld.SLOTS or fewer. Set to 0 at build's head. A count
## for the tests, not state: no hash and no save holds it.
var entered_open := 0
## The cells of the last build that step 1 dropped in its walk of the
## list of the cells that hold liquid (_drop_and_list): each cell of
## that list that is no wall and holds no portion with a solvent word,
## whatever else it holds; none in a build that walks every cell (the
## bridge does not know its list). Set to 0 at build's head. A count for
## the tests, not state: no hash and no save holds it.
var dropped_in_place := 0
## The cells the last build that ran left a liquid-owned portion in,
## ascending (plan Task 22b): the cells step 1 of the next build drops,
## the cells the apply forms its SET_ENERGY figures for and the cells
## whose chunks must sleep for the liquid to rest. It is every cell of
## the world that holds an OWNER_LIQUID portion, for as long as nothing
## but the build enters one: the two direct entries of build's step 3
## and _add_liquid hold the only lines under src that write that owner
## (the static guard guard_liquid_portions_entered_by_the_build_alone);
## the handoff pass
## re-owns sediment at rest as powder, which leaves a cell of the list
## without liquid (it then drops nothing and forms no figure); a paint
## of liquid is a spawn request and enters nothing; and no pass moves a
## liquid-owned portion (each asks the owner of what it moves). A world
## that holds liquid the bridge did not enter is a loaded one or a
## test's: _liquid_known is false until the first build and behind a
## load, and that build finds the liquid by walking every cell.
var _liquid_cells := PackedInt32Array()
var _liquid_known := false
## The readback the last build was made on, whether it ran or was the
## identity; null until the first build and behind a load.
var _built_on: BridgeReadback = null
## Whether the last build that ran logged a message of its own (a
## refused add, an overflow entry, a portion or a cell above the bound):
## a build repeats each at every tick, so behind one the build runs.
var _said := false
## Whether the last apply sent the solver an edit or uploaded a mask.
var _stirred := false
## The sleeper the last build was handed, whether it ran or was the
## identity, and how many ticks that sleeper had begun then
## (ChunkSleep.ticks): what the next build knows the flags' reach by
## (the condition's clause 6); null until the first build and behind a
## load.
var _built_sleep: ChunkSleep = null
var _built_ticks := 0
## Whether the tick's build found the sleeper another than the last
## build's, or not one tick on (clause 6 failed): the flags then do not
## cover what was written since the last apply either, and the tick's
## apply forms the obstacle mask over every cell (_form_mask).
var _gapped := false
## Per chunk of the sleeper 1 where the chunk holds a cell of
## _liquid_cells, and 1 where it is such a chunk or beside one; formed
## when first asked behind a build that ran (_chunks_known).
var _liquid_chunk := PackedInt32Array()
var _liquid_reach := PackedInt32Array()
var _chunks_known := false
## The seam of the differential tests (tests/unit/
## test_liquid_bridge_rest.gd): true, the build is made at every tick and
## rested is never true, so the apply and the handoff pass make their
## walks. No line under src sets it (the static guard
## guard_bridge_seam_in_the_bridge_alone).
var _never_rests := false

## Scratch sized once for the world (S5): per cell its energy before step 1
## and its dropped room-taking OWNER_LIQUID portions (substance and amount
## per slot, and how many), read by the marking.
var _energy_before := PackedInt64Array()
var _dropped_sub := PackedInt32Array()
var _dropped_amt := PackedInt64Array()
var _dropped_n := PackedInt32Array()
## Per cell the energy of the merge portions the last build refused (in
## the solver, not in the world), read by the apply's figure.
var _refused_energy := PackedInt64Array()
## Per cell 1 where the tick's edits hold an amount edit.
var _amount_edited := PackedInt32Array()
## Per cell the number of the build that listed it for steps 2 and 3
## (_drop_and_list), and that number, which every build that runs raises.
var _listed := PackedInt64Array()
var _build_number := 0
## The readback's overflow entries by cell: cell -> the entries' places
## in readback.overflow, in the list's order; made by every build that
## runs (_index_overflow), read by key alone (P3).
var _overflow_of: Dictionary[int, PackedInt32Array] = {}
## Whether any apply uploaded the mask: the first always does.
var _mask_uploaded := false
## The merge slots in use that the build has handed on, counted where a
## cell's slots are entered (_enter_slots and the two direct entries of
## build's step 3) and held at the build's end to the readback's own
## count of slots in use (an assert: a slot in use in a cell the build
## did not find).
var _slots_handed := 0
## The build's measure of the portions it handed on against
## CellWorld.PORTION_MAX_Q (the class header's step 3): how many are
## above the bound, and the cell, the substance, the kind and the amount
## of the largest; reset by every build.
var _over_count := 0
var _over_cell := -1
var _over_substance := 0
var _over_kind := 0
var _over_amount := 0
## The build's measure of each open cell's whole liquid fill against the
## same bound (the class header's step 3; ruling R147): the cell whose
## merge portions are being summed and their sum so far, how many cells
## stand above the bound, the largest fill and its cell; reset by every
## build.
var _fill_cell := -1
var _fill := 0
var _fill_count := 0
var _fill_largest := 0
var _fill_largest_cell := -1
## Whether a build ran since the last apply (ruling R36): the build sets
## it, the apply asserts it and clears it, its figures being formed on
## that build's readback and refused energies.
var _built := false
## Whether a readback was taken that no build has consumed yet
## (take_readback sets it, the build asserts it and clears it).
var _taken := false
## The solver's particle pool (LiquidState.capacity_of over the world's
## grid; ruling R108).
var _capacity := 0
## The fine thermal mass's density-capacity product of every substance of
## the props (CellWorld.thermal_mass_fine_of's density_q * heat_capacity_q)
## split at FINE_SHIFT: _fine_hi its high part (product >> FINE_SHIFT),
## _fine_lo its low part (product & FINE_MASK), by substance id. They are
## members of the bridge, sized and formed again by _fine_tables at the
## head of each of their two readers: every _form_set_energy, and every
## walk of _drop_and_list over the list of the cells that hold liquid.
## Between two of those walks nothing reads or writes them.
var _fine_hi := PackedInt64Array()
var _fine_lo := PackedInt64Array()


func _init(p_world: CellWorld, p_props: CellProps) -> void:
	## Binds the world and the props and sizes the mask and the scratch.
	world = p_world
	props = p_props
	_capacity = LiquidState.capacity_of(world.width, world.height)
	obstacle_mask.resize(world.cell_count)
	_energy_before.resize(world.cell_count)
	_dropped_sub.resize(world.cell_count * CellWorld.SLOTS)
	_dropped_amt.resize(world.cell_count * CellWorld.SLOTS)
	_dropped_n.resize(world.cell_count)
	_refused_energy.resize(world.cell_count)
	_amount_edited.resize(world.cell_count)
	_listed.resize(world.cell_count)
	assert(world.substance.size() >= world.cell_count * LiquidConstants.MERGE_SLOTS, "LiquidBridge: a cell of the world has fewer slots than a cell of the merge (the build's first direct entry writes a portion a merge slot into an empty cell)")


func take_readback(solver: LiquidSolver) -> String:
	## The boundary's first act, described above: "" when the solver handed
	## its readback, which is the bridge's from here on and the build's to
	## consume; else why it handed none, in words: the solver cannot be
	## used (LiquidSolver.unusable, asked before the readback and again
	## behind a null one: a read of the device may have failed in that
	## very call), or, from a solver that says it can be, that it handed
	## no readback. Nothing of the bridge changes when none is taken.
	var why := solver.unusable()
	if why == "":
		var taken := solver.readback()
		if taken != null:
			readback = taken
			_taken = true
			return ""
		why = solver.unusable()
	return why if why != "" else "the solver handed no readback"


func build(sleep: ChunkSleep, messages: PackedStringArray) -> void:
	## The build described above, on the readback just taken
	## (take_readback, asserted): the spawn entries the pool refused handed
	## again (ruling R108) and the handed books cleared; then, unless the
	## build is the identity (_build_is_identity: it is then not made, and
	## rested says so), the books, step 1 over the cells that hold liquid,
	## the displacement and step 3 over the cells that can differ
	## (_drop_and_list), with the marking; the refused portions are booked
	## once at the end. In step 3
	## a sky cell's merge portions leave the world, booked in the ledger's
	## sky figures with a remove queued for the tick's apply (ruling R76),
	## and step 2 passes a sky cell over.
	## Step 3's loop enters two kinds of cell by itself, to the words of
	## the general functions (_enter_slots, _enter_escaped, _enter_overflow,
	## the compaction, the marking), and every other cell by those. Both
	## are open cells (neither wall nor sky) with no escaped entry (the
	## cursor's next entry is another cell's) and no overflow entry, whose
	## merge slots in use hold an amount above 0 each (a slot of no amount
	## is said by _take, so its cell goes by it). The first (counted in
	## entered_alone) holds no portion as step 3 reaches it, behind its
	## carried rows, and its slots sum to the portion's bound or less: each
	## slot in slot order is a portion behind the ones before it, or joins
	## the earlier portion of its substance (CellWorld.add_portion's rule;
	## every portion there is this walk's own), its kind asserted to agree
	## with its substance's phase and its energy added to the cell's;
	## nothing can be refused (an empty cell has a slot for each of four,
	## _init's assert); no measure fires (a cell's fill at or under the
	## bound holds no portion above it) and the fill's running sum is not
	## touched (the next cell that sums starts its own); no slot is left
	## empty for the compaction; and the cell is marked when it changed,
	## which is read on the scratch directly where the portions stand as
	## they were dropped, in their order, and by _changed otherwise. The
	## second (counted in entered_open) is every other such cell whose
	## portions and merge slots in use are together CellWorld.SLOTS or
	## fewer, so that no add can be refused: each slot is handed on as
	## _take hands it to an open cell (_add_liquid's add, the two measures
	## _note_fill and _note_portion), the cell's count and energy kept in
	## two locals and written behind the slots; the cell is compacted when
	## it holds a slot of no amount or a solvent word (CellWorld.compact
	## changes no other cell), marked as _changed says, and listed as
	## holding liquid when a slot was entered. The slots in use are counted
	## in both (_slots_handed). These are the general functions' and
	## CellWorld's words written a second time; _drop_liquid says what
	## holds the copies to them. Three branches of the copies act on no
	## state a tick reaches today (round 2's Task 9, its lemmas J1, J2 and
	## P2): the first kind's join and the second kind's join, since the
	## merge names a substance once a cell (its keys are (substance, kind),
	## each laid once, BridgeReadback's header, and a slot's kind is the
	## one its substance's phase gives, kind_agrees) and step 1 leaves no
	## liquid-owned portion behind it for a slot to join; and the second
	## kind's compaction, since at a build every portion a cell holds has
	## an amount above 0 (a writer that empties a portion compacts its
	## cell before its pass returns) and the solvent word -1 (no writer
	## gives another while dissolution has no law), and each slot the
	## second kind enters adds an amount above 0 with the word -1. They
	## stand all the same: each kind's entry is the general functions'
	## text on every state the types admit, which the design's V1 asks
	## (2026-12-28, every result identical), and the differentials of
	## round 2's Tasks 7 to 9 hold them there on states laid by hand.
	## Last, one message when a portion
	## handed on stands above the portion's bound (rulings R65 and R135)
	## and one when an open cell's whole fill does (ruling R147); and what
	## the next build needs to know this one by: the readback, the cells
	## left liquid and whether a message of its own was said.
	assert(_taken, "LiquidBridge.build: no readback was taken for this build")
	_taken = false
	assert(readback.width == world.width and readback.height == world.height, "LiquidBridge.build: the readback is not the world's size")
	_built = true
	entered_alone = 0
	entered_open = 0
	dropped_in_place = 0
	ledger.clear_handed()
	_hand_refused_again(messages)
	var identity := _build_is_identity(sleep)
	_gapped = (denied & 32) != 0
	_built_sleep = sleep
	_built_ticks = sleep.ticks
	rested = identity and not _never_rests
	if rested:
		builds_skipped += 1
		return
	builds_run += 1
	var said_from := messages.size()
	_refused_energy.fill(0)
	if readback.spigot_amount != 0 or readback.spigot_energy != 0:
		ledger.book_spigot(readback.spigot_substance, readback.spigot_amount, readback.spigot_energy)
	var carried := in_cell_order(carried_over)
	carried_over = []
	var refused: Array[Dictionary] = []
	_over_count = 0
	_over_amount = 0
	_fill_cell = -1
	_fill_count = 0
	_fill_largest = 0
	_slots_handed = 0
	_index_overflow()
	var cells := _drop_and_list(carried)
	assert(world.owner.find(CellWorld.OWNER_LIQUID) < 0, "LiquidBridge.build: a liquid-owned portion stands in a cell step 1 did not drop (the list of the cells that hold liquid is not complete)")
	_displace(sleep, cells)
	var escaped_at := 0
	var carried_at := 0
	var liquid := PackedInt32Array()
	# The loop's arrays, each read and written through a local taken once
	# (a local names the array itself: a write through it is a write of
	# the world), and the three figures no statement of the loop changes.
	var esc := readback.escaped_cell
	var esc_n := esc.size()
	var no_overflow := _overflow_of.is_empty()
	var r_sub := readback.slot_substance
	var r_amt := readback.slot_amount
	var r_kind := readback.slot_kind
	var r_e := readback.slot_energy
	var count_a := world.count
	var mask_a := world.mask
	var energy_a := world.energy
	var sub_a := world.substance
	var amt_a := world.amount
	var own_a := world.owner
	var solv_a := world.solvent
	var carried_n := carried.size()
	for cell in cells:
		while carried_at < carried_n and int(carried[carried_at]["cell"]) == cell:
			var e := carried[carried_at]
			_add_gas(cell, int(e["substance"]), int(e["amount"]), int(e["energy"]), refused, sleep, messages)
			carried_at += 1
		var entered := -1
		# In place: LiquidBridge._take
		# In place: LiquidBridge._enter_escaped
		# In place: LiquidBridge._enter_overflow
		if mask_a[cell] == CellWorld.MASK_OPEN and not (escaped_at < esc_n and esc[escaped_at] == cell) and (no_overflow or not _overflow_of.has(cell)):
			# The cell's merge slots in use: how many, their sum, and
			# whether each holds an amount above 0.
			var at := cell * LiquidConstants.MERGE_SLOTS
			var fill := 0
			var used := 0
			var positive := true
			for k in range(LiquidConstants.MERGE_SLOTS):
				if r_sub[at + k] != 0:
					if r_amt[at + k] <= 0:
						positive = false
						break
					fill += r_amt[at + k]
					used += 1
			var held := count_a[cell]
			var base := cell * CellWorld.SLOTS
			if positive and held == 0 and fill <= CellWorld.PORTION_MAX_Q:
				# In place: the entry into an empty cell
				entered_alone += 1
				_slots_handed += used
				var n := 0
				var energy := energy_a[cell]
				# In place: LiquidBridge._enter_slots
				for k in range(LiquidConstants.MERGE_SLOTS):
					var sub := r_sub[at + k]
					if sub == 0:
						continue
					assert(kind_agrees(props, sub, r_kind[at + k]),
						"LiquidBridge: a merge slot's kind disagrees with its substance's phase")
					# In place: LiquidBridge._take
					# In place: LiquidBridge._add_liquid
					# In place: CellWorld.add_with_energy
					# In place: CellWorld.add_portion
					# In place: CellWorld.find_portion
					var into := 0
					while into < n and sub_a[base + into] != sub:
						into += 1
					if into < n:
						amt_a[base + into] += r_amt[at + k]
					else:
						sub_a[base + n] = sub
						amt_a[base + n] = r_amt[at + k]
						own_a[base + n] = CellWorld.OWNER_LIQUID
						solv_a[base + n] = -1
						n += 1
					energy += r_e[at + k]
				count_a[cell] = n
				energy_a[cell] = energy
				# In place: LiquidBridge._changed
				var changed := energy != _energy_before[cell] or n != _dropped_n[cell]
				if not changed:
					for k in range(n):
						if _dropped_sub[base + k] != sub_a[base + k] or _dropped_amt[base + k] != amt_a[base + k]:
							changed = _changed(cell)
							break
				if changed:
					sleep.mark_cell(cell)
				entered = n
			elif positive and held + used <= CellWorld.SLOTS:
				entered_open += 1
				var energy := energy_a[cell]
				# In place: LiquidBridge._enter_slots
				for k in range(LiquidConstants.MERGE_SLOTS):
					var sub := r_sub[at + k]
					if sub == 0:
						continue
					assert(kind_agrees(props, sub, r_kind[at + k]),
						"LiquidBridge: a merge slot's kind disagrees with its substance's phase")
					_slots_handed += 1
					var amount := r_amt[at + k]
					# In place: LiquidBridge._take
					# In place: LiquidBridge._add_liquid
					# In place: CellWorld.add_with_energy
					# In place: CellWorld.add_portion
					# In place: CellWorld.find_portion
					var s := 0
					while s < held and not (sub_a[base + s] == sub and own_a[base + s] == CellWorld.OWNER_LIQUID and solv_a[base + s] == -1):
						s += 1
					var figure := amount
					if s < held:
						amt_a[base + s] += amount
						figure = amt_a[base + s]
					else:
						sub_a[base + held] = sub
						amt_a[base + held] = amount
						own_a[base + held] = CellWorld.OWNER_LIQUID
						solv_a[base + held] = -1
						held += 1
					energy += r_e[at + k]
					# In place: LiquidBridge._note_fill
					if cell != _fill_cell:
						_fill_cell = cell
						_fill = 0
					var before := _fill
					_fill += amount
					if _fill > CellWorld.PORTION_MAX_Q:
						if before <= CellWorld.PORTION_MAX_Q:
							_fill_count += 1
						if _fill > _fill_largest:
							_fill_largest = _fill
							_fill_largest_cell = cell
					# In place: LiquidBridge._note_portion
					if figure > CellWorld.PORTION_MAX_Q:
						_note_portion(cell, sub, r_kind[at + k], figure, amount)
				count_a[cell] = held
				energy_a[cell] = energy
				# In place: CellWorld.compact
				var plain := true
				for k in range(held):
					if amt_a[base + k] == 0 or solv_a[base + k] != -1:
						plain = false
						break
				if not plain:
					world.compact(cell)
				# In place: LiquidBridge._changed
				if energy != _energy_before[cell] or _changed(cell):
					sleep.mark_cell(cell)
				# In place: LiquidBridge._holds_liquid
				entered = 1 if used > 0 or _holds_liquid(cell) else 0
		if entered < 0:
			_enter_slots(cell, refused, messages)
			escaped_at = _enter_escaped(cell, escaped_at, refused, sleep, messages)
			_enter_overflow(cell, refused, messages)
			world.compact(cell)
			if _changed(cell):
				sleep.mark_cell(cell)
			entered = 1 if _holds_liquid(cell) else 0
		if entered > 0:
			liquid.append(cell)
	assert(escaped_at == readback.escaped_cell.size(), "LiquidBridge.build: the escaped list is not cell-ascending")
	assert(_slots_handed == readback.slot_substance.size() - readback.slot_substance.count(0), "LiquidBridge.build: a merge slot is in use in a cell the build did not enter (a cell's slots are taken from its first on, by which the build finds the cell)")
	ledger.book_handed(refused)
	if _over_count > 0:
		messages.append("tick build: %d liquid portion(s) above the bound of %d quanta, the largest %d of %s (kind %d) in cell %d" % [
			_over_count, CellWorld.PORTION_MAX_Q, _over_amount, props.names[_over_substance], _over_kind, _over_cell])
	if _fill_count > 0:
		messages.append("tick build: %d cell(s) hold more liquid than the bound of %d quanta, every key together, the fullest %d in cell %d" % [
			_fill_count, CellWorld.PORTION_MAX_Q, _fill_largest, _fill_largest_cell])
	_liquid_cells = liquid
	_liquid_known = true
	_chunks_known = false
	_built_on = readback
	_said = messages.size() != said_from


func _build_is_identity(sleep: ChunkSleep) -> bool:
	## Whether the build on the readback just taken would leave the world,
	## the sleeper's marks, the queued edits, the ledger, the carried rows,
	## the refused energies and the messages as they are (plan Task 22b,
	## ruling R132): the build is then not made. What a build does before
	## it reads the merge is done either way: the handed books cleared and
	## the waiting spawn entries handed again (_hand_refused_again, with
	## its messages), which read the readback's count alone. Six clauses,
	## each of them needed (tests/unit/test_liquid_bridge_rest.gd names,
	## for each, the scene that fails without it):
	##
	## 1. The readback is the object the last build was made on
	##    (_built_on). A solver hands a readback back only as the one it
	##    holds, with the merge and the velocity field it was built with
	##    (LiquidSolver.readback: a readback that was built is another
	##    object). So this build would read the merge R the last one
	##    read, of the size asserted then. Not so before the first build
	##    and behind a load, which forgets the object.
	## 2. It brings nothing the merge does not hold: no escaped entry and
	##    no spigot sum (a held readback's flows are emptied, ruling R31),
	##    and the bridge carries no row over. So step 3 would enter the
	##    merge's portions and nothing else, and no spigot is booked.
	## 3. The last build that ran said nothing of its own (_said). Every
	##    refused add is logged, so that build refused nothing:
	##    _refused_energy is 0 everywhere, as a build leaves it without a
	##    refusal, nothing would be booked as handed, and every merge
	##    portion of an open cell stands in the world. Every overflow
	##    entry is logged, so R holds none. Both of the bound's measures
	##    are logged, so no portion and no cell's fill stands above the
	##    bound. And every merge portion of no amount is logged (_take),
	##    so every slot of R that is in use holds an amount above 0 and
	##    the portion it entered stands in the world: one of no amount
	##    would have left its energy in its cell and no portion there, a
	##    build that is not the identity in a cell that then holds no
	##    liquid, which no other clause asks about. No solver hands such
	##    a slot (BridgeReadback's header has the lines of both merges);
	##    the line makes the function exact for every readback the type
	##    admits, and not only for a solver's. A build repeats each of
	##    these lines at every tick, so behind one of them the build is
	##    made.
	## 4. The last apply stirred nothing (_stirred): it sent the solver no
	##    edit and uploaded no mask. No edit: the build before it queued
	##    no remove, so R names nothing in a sky cell; the handoff pass
	##    queued none, so no sediment rested; and the apply formed no
	##    SET_ENERGY, so for every cell c that held a liquid-owned portion
	##    then, liquid_energy_share(c) + _refused_energy[c] ==
	##    R.cell_energy(c) on the world as the tick's passes left it,
	##    which is the world this build finds (nothing writes the world
	##    between an apply and the next build: CellTick). The mask is no
	##    part of a build; it stands here for rests(), which the handoff
	##    pass and the apply ask.
	## 5. Every chunk that holds liquid has slept since before the last
	##    build, and no chunk beside one is marked (_liquid_sleeps). At
	##    this point of a tick the sleeper's `active` spreads, to a chunk
	##    and its eight neighbours, the marks made between the last two
	##    begin_tick, those of the passes two ticks ago, of the last
	##    build and of the last tick's inputs; and `changed` holds the
	##    marks of the last tick's passes and handoffs. Every pass and
	##    every input marks the cell it writes (ChunkSleep's contract, on
	##    which the passes' own sleeping stands), and a build marks every
	##    cell whose energy or liquid it changed, every cell it moved gas
	##    out of or into and every cell it credited an escaped or a
	##    carried portion to. So, with T the cells that hold liquid and
	##    their four neighbours: the last build marked nothing in T, and
	##    nothing wrote a cell of T since it ended, provided the flags
	##    are the ones clause 6 asks for.
	## 6. The sleeper is the one the last build was handed, and it has
	##    begun one tick since that build (ChunkSleep.ticks against the
	##    count kept then; _built_sleep, _built_ticks). Clause 5 reads
	##    the flags of exactly that tick: begin_tick turns the marks made
	##    since the begin_tick before it into `active` and forgets the
	##    older ones, so `active` holds the last build's marks and the
	##    inputs' behind it only while one begin_tick lies between that
	##    build and this one. A tick the sleeper began with no build of
	##    this bridge (CellTick runs one when no solver is attached: the
	##    inputs and the passes write and mark, the flags age, and
	##    neither the build nor the apply is called) leaves marks that no
	##    flag holds by the time a solver is attached again; and another
	##    sleeper's flags say nothing of what was marked on this one. A
	##    sleeper that has begun no tick since the last build (a caller
	##    that builds twice in a tick) fails the clause too: the build is
	##    made, which is always exact. Behind a failed clause 6 the
	##    tick's apply forms the obstacle mask over every cell (_gapped):
	##    its walk over the chunks written leans on the same flags.
	##    Before the first build and behind a load there is no build to
	##    count from, and clause 1 has failed.
	##
	## Then this build is the identity. Let B be the last build; it was
	## made on R too (1).
	## - If B was not made, it would have been the identity, and the
	##   world in T is as it was then (5): this build reads what B would
	##   have read. The chain of builds that were not made ends at one
	##   that ran, since clause 1 fails before any.
	## - If B ran: it dropped every liquid-owned portion of the world and
	##   entered R's, in each cell behind the portions the cell kept (3:
	##   none was refused; 5: no gas was credited behind them, which
	##   would have marked the cell). So a cell of _liquid_cells holds the
	##   portions it kept and then R's portions in R's order,
	##   undissolved, and no other cell holds a liquid-owned portion
	##   (nothing but a build enters one: _liquid_cells). Step 1 of this
	##   build would drop, from each such cell, the share the last apply
	##   compared, which is R's energy for the cell (4, with 3), and R's
	##   portions, and its compaction would leave the kept portions in
	##   their order. Step 2: a cell that holds gas and that R closes,
	##   and its neighbours, are in T and stand as B's own step 2 left
	##   them (B's step 3 entered liquid, which step 1 has just dropped
	##   again, and credited no gas there); B's displacement moved
	##   nothing in T, since it marks what it moves, and the displacement
	##   is a function of those cells and of R: it would move nothing.
	##   Step 3 would enter R's portions behind the kept ones with R's
	##   energy, so every cell would hold the slots and the energy it
	##   holds, _changed would be false and nothing marked; nothing would
	##   be refused (each cell has the slots it gave), so nothing logged,
	##   booked, carried or noted for the apply; R names no sky cell (4),
	##   so no remove would be queued; and no measure would fire (3).
	## The scratch a build fills (the energies before, the dropped
	## portions, the measures, the overflow's index) is read by that
	## build alone, and every build that runs fills it first;
	## _liquid_cells, _built_on and _said stay the last run's, which is
	## what this build would leave.
	## Every clause is read, and the ones that failed are kept as bits of
	## `denied`, in the clauses' order.
	denied = 0
	if readback != _built_on:
		denied |= 1
	if not (readback.escaped_cell.is_empty() and readback.spigot_amount == 0 and readback.spigot_energy == 0 and carried_over.is_empty()):
		denied |= 2
	if _said:
		denied |= 4
	if _stirred:
		denied |= 8
	if not _liquid_sleeps(sleep):
		denied |= 16
	if _built_sleep != null and (sleep != _built_sleep or sleep.ticks != _built_ticks + 1):
		denied |= 32
	return denied == 0


func rests(sleep: ChunkSleep) -> bool:
	## Whether the liquid rests at this point of the tick (plan Task 22b):
	## the tick's build was the identity (rested) and no chunk that holds
	## liquid was awake in the tick, nor is one of them or a chunk beside
	## one marked (_liquid_sleeps: the tick's inputs wake a chunk for the
	## tick, the tick's passes mark it changed). The handoff pass asks it
	## before its rest walk and the apply before its SET_ENERGY walk, and
	## each walk is then the identity:
	## - the rest walk. The last tick's rested nothing: it queues a
	##   remove for what it rests, and the last apply sent no edit
	##   (_build_is_identity's clause 4; a rest walk that was not made
	##   would have rested nothing, by this proof). What the walk reads
	##   of a cell is its slots, the readback's velocity (the same
	##   readback) and the obstacle mask (the same mask: the last apply
	##   uploaded none). No cell that holds liquid was written since, so
	##   the walk would rest nothing;
	## - the SET_ENERGY walk. At the build, every cell that holds liquid
	##   had the figure the last apply compared with the merge's energy
	##   and found equal, and no amount edit. No such cell was written
	##   since, and no edit is queued on one (the handoff pass marks the
	##   cell it queues a remove for): the walk would form no edit.
	## The flags are read as the build read them: of the sleeper the
	## tick's build was handed, before that sleeper begins a second tick
	## behind the build (_flags_cover; the handoff pass and the apply ask
	## in the build's own tick, behind its one begin_tick). Of another
	## sleeper, or later, the flags do not cover what was written since
	## the build, and the answer is no.
	return rested and _flags_cover(sleep) and _liquid_sleeps(sleep)


func _flags_cover(sleep: ChunkSleep) -> bool:
	## Whether the sleeper's flags hold every mark made since the tick's
	## build began: it is the sleeper that build was handed, and it has
	## begun at most one tick since, the build's own (marks made before
	## that begin_tick are spread in `active`, marks made behind it stand
	## in `changed`; a second begin_tick would have dropped the first).
	return sleep == _built_sleep and sleep.ticks <= _built_ticks + 1


func _liquid_sleeps(sleep: ChunkSleep) -> bool:
	## Whether no chunk that holds a cell of _liquid_cells is active and
	## no such chunk nor one beside it is marked changed, on the sleeper's
	## flags as they stand. The two per-chunk arrays are formed from the
	## list when first asked behind a build that ran.
	if not _chunks_known or _liquid_chunk.size() != sleep.chunk_count:
		_note_liquid_chunks(sleep)
	for chunk in range(sleep.chunk_count):
		if (_liquid_chunk[chunk] == 1 and sleep.active[chunk] == 1) or (_liquid_reach[chunk] == 1 and sleep.changed[chunk] == 1):
			return false
	return true


func _note_liquid_chunks(sleep: ChunkSleep) -> void:
	## Forms _liquid_chunk, 1 for a chunk that holds a cell of
	## _liquid_cells, and _liquid_reach, 1 for such a chunk and for its
	## eight neighbours.
	_liquid_chunk.resize(sleep.chunk_count)
	_liquid_chunk.fill(0)
	_liquid_reach.resize(sleep.chunk_count)
	_liquid_reach.fill(0)
	for cell in _liquid_cells:
		_liquid_chunk[sleep.chunk_of(cell)] = 1
	for chunk in range(sleep.chunk_count):
		if _liquid_chunk[chunk] == 0:
			continue
		var cx := chunk % sleep.chunks_x
		var cy := chunk / sleep.chunks_x
		for ny in range(maxi(0, cy - 1), mini(sleep.chunks_y, cy + 2)):
			for nx in range(maxi(0, cx - 1), mini(sleep.chunks_x, cx + 2)):
				_liquid_reach[ny * sleep.chunks_x + nx] = 1
	_chunks_known = true


func apply(solver: LiquidSolver, tick_index: int, spigot: Dictionary, sleep: ChunkSleep = null) -> void:
	## The apply described above: the SET_ENERGY edits formed over the
	## queued ones (_form_set_energy; not while the liquid rests), the
	## edits sorted, the requests booked and handed, the entries the pool
	## may refuse kept (ruling R108), the mask, the solver's apply, then
	## the swap that keeps the batch as sent and leaves the other object,
	## cleared, as the queue. `sleep` is the tick's sleeper, by which the
	## apply knows the chunks written in the tick (the class header: the
	## apply's walks); a caller that hands none gets every walk whole.
	assert(_built, "LiquidBridge.apply: no build preceded the apply")
	_built = false
	if sleep == null or not rests(sleep):
		_form_set_energy()
	edits.sort()
	world.sort_spawn_requests()
	ledger.book_handed(world.spawn_requests)
	_keep_waiting()
	var uploaded := _upload_mask(solver, sleep)
	_stirred = uploaded or edits.size() > 0
	solver.apply(edits, world.spawn_requests, spigot, tick_index)
	var previous := sent
	sent = edits
	edits = previous
	edits.clear()


func _form_set_energy() -> void:
	## The apply's SET_ENERGY edits (the class header): for every cell
	## that holds a liquid-owned portion, cells ascending, the figure
	## liquid_energy_share on the cell as it stands plus the energy of the
	## merge portions the build refused for it, queued when it differs
	## from the merge's energy for the cell or an amount edit touched the
	## cell this tick. The cells are _liquid_cells', those the tick's
	## build left liquid in: no other cell holds such a portion, and one
	## of them that lost its liquid since (sediment at rest) forms none.
	## One loop over a cell's slots forms each portion's fine thermal mass
	## (CellWorld.thermal_mass_fine_of, from the tables _fine_tables forms
	## at the walk's head) and sums them twice, over every portion
	## (CellWorld.thermal_mass_fine without a wall's term) and over the
	## liquid-owned ones (CellWorld.liquid_fine_mass), and notes whether the
	## cell is a wall, holds a portion of another owner and holds a portion
	## with a solvent word. A cell that holds nothing but undissolved
	## liquid and is no wall gives all of its energy as its share, or none
	## when its portions have no fine thermal mass (CellWorld.energy_share:
	## the mass moved is the cell's whole mass). A cell that also holds a
	## portion of another owner, is no wall and holds no portion with a
	## solvent word has its share formed from the two sums
	## (CellWorld.liquid_energy_share's energy_share: 0 when the cell's
	## fine thermal mass is 0, all of the energy when the liquid's is the
	## cell's, else FixedMath.mul_div_wide of the energy, the liquid's and
	## the cell's), and is counted (shares_in_place). A wall, whose own
	## fine thermal mass thermal_mass_fine adds, and a cell with a solvent
	## word take liquid_energy_share itself. The arrays are read through
	## locals taken once; the walk writes no array of the world.
	assert(readback.slot_energy.size() == world.cell_count * 4, "LiquidBridge.apply: the merge's energy of a cell is summed over four slots below, and the readback holds another count a cell (MERGE_SLOTS)")
	shares_in_place = 0
	_fine_tables()
	_amount_edited.fill(0)
	for i in range(edits.size()):
		if edits.kind[i] != LiquidEdits.SET_ENERGY:
			_amount_edited[edits.cell[i]] = 1
	var fine_hi := _fine_hi
	var fine_lo := _fine_lo
	var count_a := world.count
	var mask_a := world.mask
	var energy_a := world.energy
	var sub_a := world.substance
	var amt_a := world.amount
	var own_a := world.owner
	var solv_a := world.solvent
	var r_e := readback.slot_energy
	for cell in _liquid_cells:
		var base := cell * CellWorld.SLOTS
		var holds := false
		# A wall takes liquid_energy_share itself: thermal_mass_fine adds
		# the wall's own fine thermal mass, which the two sums leave out.
		var wall := mask_a[cell] == CellWorld.MASK_WALL
		var alone := not wall
		var plain := not wall
		var massive := false
		var liquid_fine := 0
		var whole_fine := 0
		for s in range(count_a[cell]):
			var i := base + s
			var a := amt_a[i]
			var sub := sub_a[i]
			# In place: CellWorld.thermal_mass_fine_of
			var fine := a * fine_hi[sub] + ((a * fine_lo[sub]) >> CellWorld.FINE_SHIFT)
			# In place: CellWorld.thermal_mass_fine
			whole_fine += fine
			if own_a[i] != CellWorld.OWNER_LIQUID:
				alone = false
				if solv_a[i] != -1:
					plain = false
				continue
			holds = true
			# In place: CellWorld.liquid_fine_mass
			liquid_fine += fine
			if solv_a[i] != -1:
				alone = false
				plain = false
			elif alone and not massive and fine > 0:
				massive = true
		if not holds:
			continue
		var figure := _refused_energy[cell]
		if not alone:
			if plain:
				shares_in_place += 1
				# In place: CellWorld.liquid_energy_share
				# In place: CellWorld.energy_share
				if whole_fine != 0:
					var e := energy_a[cell]
					figure += e if liquid_fine >= whole_fine else FixedMath.mul_div_wide(e, liquid_fine, whole_fine)
			else:
				figure += world.liquid_energy_share(cell, props)
		elif massive:
			# In place: CellWorld.liquid_energy_share
			# In place: CellWorld.energy_share
			figure += energy_a[cell]
		var at := cell * LiquidConstants.MERGE_SLOTS
		if _amount_edited[cell] == 1 or figure != (r_e[at] + r_e[at + 1] + r_e[at + 2] + r_e[at + 3]):
			edits.add_set_energy(cell, figure)


func pool_room() -> int:
	## The particle slots the pool is sure to have free once the tick's
	## apply has run, for the spigot of the tick's substeps (ruling R108;
	## design 6.7), never below 0:
	##   capacity - readback.live - the tick's spawn entries - (SPLIT_BELOW - 1) * cells
	## formed from figures both solvers give alike, on the world as the
	## tick's passes left it. readback.live is the most slots the spawn
	## stage finds in use (the class header); every spawn entry of the
	## tick (LiqSpawn.entries_of over the requests, the ones handed again
	## among them) may take one; and the splits of one boundary append at
	## most SPLIT_BELOW - 1 a cell, a split raising a cell's count to at
	## most SPLIT_BELOW from at least 1 (LiqMergeSplit): that is the
	## reserve. It is a bound and not the walk's most (ruling R123 of
	## 2026-11-11, plan Task 21a's fix round 1): the walk considers each
	## particle of a cell's list once, so a cell of one, two or three
	## splits once, twice or once, and the most one boundary appends is 2
	## a cell; the reserve stays at the simple figure, 3 a cell, which is
	## also what the GPU solver's cover of its live count adds. A merge
	## and the compactions only free. So the apply leaves at most capacity
	## less this figure in use, whatever the particles are, and what the
	## spigot appends within it never passes the pool. The bound leans on
	## two premises: no substep runs between the build, whose readback
	## counted the slots, and the apply; and at most SUBSTEPS_PER_TICK
	## substeps run after an apply before the next build (the rate is cut
	## for twelve). Past either, the spigot stage's assert on the twin,
	## and the GPU solver's refusal of the call, are the loud net.
	return maxi(0, _capacity - readback.live - LiqSpawn.entries_of(world.spawn_requests)
		- (LiquidConstants.SPLIT_BELOW - 1) * world.cell_count)


func fold_waiting(h: int) -> int:
	## Folds what waits into the hash h by FixedMath.fnv1a64 (exact P7;
	## ruling R108): waiting_first, then each waiting entry's cell,
	## substance, kind, amount and energy in the list's order. Nothing is
	## folded while nothing waits, so h comes back as it was.
	if waiting.is_empty():
		return h
	h = FixedMath.fnv1a64(h, waiting_first)
	for entry in waiting:
		for key: String in ["cell", "substance", "kind", "amount", "energy"]:
			var word: int = entry[key]
			h = FixedMath.fnv1a64(h, word)
	return h


func fold_carried(h: int) -> int:
	## Folds the carried rows into the hash h by FixedMath.fnv1a64 (exact
	## P7, as fold_waiting does for what waits; the liquids plan's final
	## review, I1, 2026-12-27): CARRIED_MARK, then each row's cell,
	## substance, kind, amount and energy in the list's order. Nothing is
	## folded while nothing is carried, so h comes back as it was.
	## CellTick.state_hash calls it behind fold_waiting. The mark keeps the
	## two lists apart: what waits begins with waiting_first and each of
	## its entries with a cell, all 0 or more, and the mark (-1) stands
	## where one of those would, so the words folded for one state can
	## never be the words folded for a state that holds the same rows in
	## the other list (one row waiting and none carried folds
	## [waiting_first, row], one carried and none waiting [-1, row]; a row
	## waiting and a row carried [waiting_first, row, -1, row], two waiting
	## [waiting_first, row, row], which without the mark would be the same
	## words). Two different sequences of words hash alike only by a 64-bit
	## chance, and two of one length that differ in one word alone never:
	## each fold x -> (x ^ v) * FNV_PRIME is a bijection of x for a given v
	## and of v for a given x.
	if carried_over.is_empty():
		return h
	h = FixedMath.fnv1a64(h, CARRIED_MARK)
	for row in carried_over:
		for key: String in ["cell", "substance", "kind", "amount", "energy"]:
			var word: int = row[key]
			h = FixedMath.fnv1a64(h, word)
	return h


func save() -> Dictionary:
	## The bridge's part of a save taken at the hash point (exact P6;
	## liquids design 8; rulings R46, R108 and R159): {"carried_over": a
	## deep copy of the carried rows, "waiting": a deep copy of the
	## waiting entries, "waiting_first": its int, "sure": the count of
	## entries the last apply held sure of a slot} and nothing else. See
	## the class header for why nothing else of the bridge is state
	## there. The hash point is asserted: no build stands without its
	## apply (Task 16's review, minor 9).
	assert(not _built, "LiquidBridge.save: a build stands without its apply, the bridge is not at a hash point")
	return {"carried_over": carried_over.duplicate(true), "waiting": waiting.duplicate(true), "waiting_first": waiting_first, "sure": _sure}


func load(data: Dictionary, solver: LiquidSolver) -> void:
	## Restores a save (rulings R46, R108 and R159): carried_over and what
	## waits from deep copies of the data's rows (the keys asserted), so
	## the bridge and the save share nothing, and the count of entries the
	## saved apply held sure of a slot ("sure"), so that the next build
	## says of that apply what the saved run's would; a save without the
	## key, one made before ruling R159, loads the count from
	## waiting_first, as every load did until then (the loss of an apply
	## that ran not at all is then said when a row waited). Then the
	## obstacle mask, formed from the world by the apply's rule over every
	## cell (_form_mask) and uploaded to the solver (_send_mask), which
	## leaves the bridge as if its last apply had uploaded that mask. And
	## the bridge forgets what it knew of its last build (the readback's
	## object, the cells left liquid, what was said and stirred; plan Task
	## 22b): the world is another, so the next build is made and finds
	## the liquid by walking every cell.
	## The world must be the saved one (the caller loads it first) and the
	## solver the one the tick will drive: a freshly set-up solver holds no
	## obstacle, and the save tick's substeps run before the next apply.
	## Like the save, the load is at a hash point, asserted: no build stands
	## without its apply.
	assert(not _built, "LiquidBridge.load: a build stands without its apply, the bridge is not at a hash point")
	assert(data.has("carried_over"), "LiquidBridge.load: the save lacks carried_over")
	assert(data.has("waiting") and data.has("waiting_first"), "LiquidBridge.load: the save lacks waiting or waiting_first")
	var rows: Array = data["carried_over"]
	carried_over = []
	for row: Dictionary in rows:
		carried_over.append(row.duplicate(true))
	var entries: Array = data["waiting"]
	waiting = []
	for entry: Dictionary in entries:
		waiting.append(entry.duplicate(true))
	waiting_first = data["waiting_first"]
	_sure = int(data["sure"]) if data.has("sure") else waiting_first
	_built_on = null
	_built_sleep = null
	_gapped = false
	_liquid_cells = PackedInt32Array()
	_liquid_known = false
	_chunks_known = false
	_said = false
	_stirred = false
	rested = false
	_form_mask(null)
	_send_mask(solver)


func _hand_refused_again(messages: PackedStringArray) -> void:
	## The spawn entries the pool refused at the last apply, handed again
	## (ruling R108; the class header): the readback says how many entries
	## that apply's spawn stage took, the waiting rows from that count on
	## were refused and are appended to the tick's spawn requests, with
	## one message that counts the entries they stand for; then nothing
	## waits. A count under the entries that were sure of a slot (ruling
	## R140; the class header: the apply ran not at all) refuses every
	## waiting row by the same arithmetic, and the entries between, which
	## nothing kept, are named lost in a message of their own
	## (lost_before). Any other count is asserted to lie among the entries
	## that waited one by one (taken_among), so a rest row is always among
	## the refused and never cut. With no row waiting, a count under the
	## entries that were sure of a slot (_sure, kept at every apply) is
	## said by the same message, with none handed again (ruling R154 (6)).
	var sure := _sure
	var taken := readback.spawns_taken
	if waiting.is_empty():
		var gone := lost_before(taken, sure)
		if gone > 0:
			messages.append("tick build: the solver's last apply took %d spawn(s) where %d were sure of a slot: it did not run; %d spawn(s) it was handed are in no book and lost, and none waited to be handed again" % [
				taken, sure, gone])
		return
	var lost := lost_before(taken, waiting_first)
	assert(lost > 0 or taken_among(taken, waiting_first, waiting.size(), _capacity),
		"LiquidBridge.build: the readback's count of spawn entries taken is outside the entries that waited")
	var refused := waiting.slice(maxi(0, taken - waiting_first))
	for entry in refused:
		world.spawn_requests.append(entry)
	if lost > 0:
		messages.append("tick build: the solver's last apply took %d spawn(s) where %d were sure of a slot: it did not run; %d spawn(s) it was handed are in no book and lost, the %d that waited are handed again" % [
			taken, waiting_first, lost, LiqSpawn.entries_of(refused)])
	elif not refused.is_empty():
		messages.append("tick build: the particle pool is full, %d spawn(s) wait for room" % LiqSpawn.entries_of(refused))
	waiting = []
	waiting_first = 0


func _keep_waiting() -> void:
	## Keeps the entries of the sorted requests that the pool may refuse
	## (ruling R108; the class header): those from capacity - readback.live
	## on, held to the list, each as a request of its own (the entry
	## without its rank, which the next expansion gives it again). When
	## every entry is sure of a slot, far from the pool's bound, nothing is
	## formed and nothing waits. The entries are formed as far as the
	## capacity's place in the list and no further (ruling R137): what lies
	## behind it can be taken by no pool at this apply, and waits as the
	## rest of its request, a row a request (LiqSpawn.rest_of), so a
	## request of very many cells costs the pool's slots and no more; and
	## from the first that waits on (LiqSpawn.expand_from, plan Task 22b):
	## the entries sure of a slot are not formed to be dropped. The
	## count of entries sure of a slot is kept either way (_sure), for the
	## next build's word on an apply that ran not at all.
	waiting = []
	waiting_first = 0
	var handed := LiqSpawn.entries_of(world.spawn_requests)
	var sure := clampi(_capacity - readback.live, 0, handed)
	_sure = sure
	if sure == handed:
		return
	for entry in LiqSpawn.expand_from(world.spawn_requests, sure, _capacity):
		waiting.append(_portion(int(entry["cell"]), int(entry["substance"]), int(entry["kind"]), int(entry["amount"]), int(entry["energy"])))
	for rest in LiqSpawn.rest_of(world.spawn_requests, _capacity):
		waiting.append(_portion(int(rest["cell"]), int(rest["substance"]), int(rest["kind"]), int(rest["amount"]), int(rest["energy"])))
	waiting_first = sure


func _holds_liquid(cell: int) -> bool:
	## Whether the cell holds an OWNER_LIQUID portion (room-taking or
	## dissolved: every one carries fine thermal mass in the share).
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		if world.owner[base + s] == CellWorld.OWNER_LIQUID:
			return true
	return false


func is_obstacle(cell: int) -> bool:
	## Whether the solver treats the cell as an obstacle (design 6.8), on
	## the world as it stands: a wall, or a cell whose settled powder, as
	## the powder pass leaves the flag, is at or above
	## PowderPass.POWDER_SOLID_Q. The mask the apply uploads is this
	## predicate over every cell (_form_mask), and the tick reads it for
	## the spigot's nozzle just before the apply (ruling R74), on the same
	## world, so the two agree.
	return (world.mask[cell] == CellWorld.MASK_WALL
		or (world.settled[cell] == 1 and world.powder_amount(cell) >= PowderPass.POWDER_SOLID_Q))


func _upload_mask(solver: LiquidSolver, sleep: ChunkSleep) -> bool:
	## The obstacle mask of design 6.8 formed over the cells whose entry
	## can have changed (_form_mask) and uploaded (_send_mask) when an
	## entry changed, or on the first apply; returns whether it was
	## uploaded.
	var differs := _form_mask(sleep)
	if _mask_uploaded and not differs:
		return false
	_send_mask(solver)
	return true


func _form_mask(sleep: ChunkSleep) -> bool:
	## The mask's rule, written once for the apply and the load:
	## is_obstacle over the world as it stands, into obstacle_mask; returns
	## whether an entry changed. With a sleeper, once a mask is uploaded,
	## the cells of the chunks that are active or marked changed alone
	## (plan Task 22b): a cell's entry is its wall, which never changes,
	## or its settled flag with its powder, and between two applies those
	## are written by the powder pass's settling, which walks the active
	## chunks, or by a writer that marks the cell (a paint, a grain's
	## move, the handoff pass's rest and erosion), whose chunk is then
	## active in the tick or marked changed at the apply. Else every cell:
	## the first apply, a load, a caller without a sleeper, and an apply
	## whose sleeper's flags do not cover what was written since the last
	## apply: the tick's build found the sleeper another or not one tick
	## on (_gapped: ticks were run with no solver attached, and a grain
	## may have settled in them), or the sleeper handed here is not that
	## build's in its tick (_flags_cover). The walk over every cell calls
	## is_obstacle; the walk over the chunks writes is_obstacle's
	## statements in its loop (the wall test, then for a settled cell the
	## sum of its undissolved powder-owned amounts, powder_amount's
	## owner_amount, against PowderPass.POWDER_SOLID_Q), the arrays read
	## through locals taken once and the entries written through a local
	## that is obstacle_mask itself.
	var differs := false
	if sleep == null or not _mask_uploaded or _gapped or not _flags_cover(sleep):
		for cell in range(world.cell_count):
			var entry := 1 if is_obstacle(cell) else 0
			if obstacle_mask[cell] != entry:
				obstacle_mask[cell] = entry
				differs = true
		return differs
	var mask_a := world.mask
	var settled_a := world.settled
	var count_a := world.count
	var own_a := world.owner
	var solv_a := world.solvent
	var amt_a := world.amount
	var om := obstacle_mask
	var width := world.width
	var height := world.height
	for chunk in range(sleep.chunk_count):
		if sleep.active[chunk] == 0 and sleep.changed[chunk] == 0:
			continue
		var x0 := (chunk % sleep.chunks_x) * CellWorld.CHUNK
		var y0 := (chunk / sleep.chunks_x) * CellWorld.CHUNK
		for y in range(y0, mini(y0 + CellWorld.CHUNK, height)):
			for x in range(x0, mini(x0 + CellWorld.CHUNK, width)):
				var cell := y * width + x
				# In place: LiquidBridge.is_obstacle
				var entry := 0
				if mask_a[cell] == CellWorld.MASK_WALL:
					entry = 1
				elif settled_a[cell] == 1:
					# In place: CellWorld.powder_amount
					# In place: CellWorld.owner_amount
					var powder := 0
					var base := cell * CellWorld.SLOTS
					for s in range(count_a[cell]):
						if own_a[base + s] == CellWorld.OWNER_POWDER and solv_a[base + s] == -1:
							powder += amt_a[base + s]
					if powder >= PowderPass.POWDER_SOLID_Q:
						entry = 1
				if om[cell] != entry:
					om[cell] = entry
					differs = true
	return differs


func _send_mask(solver: LiquidSolver) -> void:
	## Uploads the mask just formed and notes that a mask is uploaded.
	solver.set_obstacles(obstacle_mask)
	_mask_uploaded = true


func _drop_and_list(carried: Array[Dictionary]) -> PackedInt32Array:
	## Step 1 over the cells that hold liquid, and the cells of steps 2
	## and 3, ascending (the class header: the cells a build walks). The
	## cells of _liquid_cells are dropped, or, while the bridge does not
	## know the world's liquid, every cell that holds a liquid-owned
	## portion (_drop_liquid). The walk of _liquid_cells drops a cell by
	## itself, to _drop_liquid's words, when the cell is no wall and holds
	## no portion with a solvent word (counted in dropped_in_place), and
	## hands every other cell of the list to _drop_liquid. One walk of the
	## cell's slots reads the fine thermal mass of each portion from the
	## tables _fine_tables forms at the walk's head (so the walk reads the
	## props' columns as they stand at that build) and sums the cell's
	## whole and its liquid's. A cell that holds nothing but liquid-owned
	## portions is dropped whole, as _drop_liquid drops one. From any
	## other the liquid's share of the energy leaves
	## (CellWorld.liquid_energy_share: none of a cell without fine thermal
	## mass, all where the liquid's is the whole, else the floor of
	## energy * liquid / whole), the liquid-owned amounts are recorded for
	## the marking and zeroed, and the cell is compacted
	## (CellWorld.compact on a cell without a solvent word: unless every
	## slot is kept, the portions of an amount other than 0 move down in
	## their order and every slot behind them is cleared). The arrays are
	## read and written through locals taken once. Then the cells the
	## build may enter something
	## in are listed with them: a cell whose first merge slot is in use
	## (one walk of the readback's first slots, a word a cell), the cells
	## of the overflow entries, of the escaped entries and of the carried
	## rows. For a cell step 1 did not drop the marking's scratch is laid
	## here, before the displacement can change the cell: its energy, and
	## no dropped portion.
	_build_number += 1
	var cells := PackedInt32Array()
	if _liquid_known:
		cells = _liquid_cells
		_fine_tables()
		var sub_a := world.substance
		var amt_a := world.amount
		var own_a := world.owner
		var solv_a := world.solvent
		var count_a := world.count
		var mask_a := world.mask
		var energy_a := world.energy
		var fine_hi := _fine_hi
		var fine_lo := _fine_lo
		var listed := _listed
		var number := _build_number
		for cell in cells:
			listed[cell] = number
			var base := cell * CellWorld.SLOTS
			var held := count_a[cell]
			# In place: LiquidBridge._drop_liquid
			var plain := mask_a[cell] != CellWorld.MASK_WALL
			var alone := true
			var massive := false
			var liquid_fine := 0
			var whole_fine := 0
			for k in range(held):
				var i := base + k
				if solv_a[i] != -1:
					plain = false
					break
				var sub := sub_a[i]
				var a := amt_a[i]
				# In place: CellWorld.thermal_mass_fine_of
				var fine := a * fine_hi[sub] + ((a * fine_lo[sub]) >> CellWorld.FINE_SHIFT)
				# In place: CellWorld.thermal_mass_fine
				whole_fine += fine
				if own_a[i] == CellWorld.OWNER_LIQUID:
					# In place: CellWorld.liquid_fine_mass
					liquid_fine += fine
					if fine > 0:
						massive = true
				else:
					alone = false
			if not plain:
				_drop_liquid(cell)
				continue
			dropped_in_place += 1
			var e := energy_a[cell]
			_energy_before[cell] = e
			if alone:
				# In place: CellWorld.compact
				for k in range(held):
					var i := base + k
					_dropped_sub[i] = sub_a[i]
					_dropped_amt[i] = amt_a[i]
					sub_a[i] = 0
					amt_a[i] = 0
					own_a[i] = CellWorld.OWNER_NONE
				_dropped_n[cell] = held
				count_a[cell] = 0
				# In place: CellWorld.liquid_energy_share
				# In place: CellWorld.energy_share
				if massive:
					energy_a[cell] = 0
				continue
			# In place: CellWorld.liquid_energy_share
			# In place: CellWorld.energy_share
			var share := 0
			if whole_fine != 0:
				share = e if liquid_fine >= whole_fine else FixedMath.mul_div_wide(e, liquid_fine, whole_fine)
			var n := 0
			var kept := 0
			for k in range(held):
				var i := base + k
				if own_a[i] != CellWorld.OWNER_LIQUID:
					if amt_a[i] != 0:
						kept += 1
					continue
				_dropped_sub[base + n] = sub_a[i]
				_dropped_amt[base + n] = amt_a[i]
				n += 1
				amt_a[i] = 0
			_dropped_n[cell] = n
			energy_a[cell] = e - share
			# In place: CellWorld.compact
			if kept == held:
				continue
			var to := 0
			for k in range(held):
				var i := base + k
				if amt_a[i] == 0:
					continue
				if to != k:
					sub_a[base + to] = sub_a[i]
					amt_a[base + to] = amt_a[i]
					own_a[base + to] = own_a[i]
				to += 1
			for k in range(to, CellWorld.SLOTS):
				var i := base + k
				sub_a[i] = 0
				amt_a[i] = 0
				own_a[i] = CellWorld.OWNER_NONE
				solv_a[i] = -1
			count_a[cell] = to
	else:
		for cell in range(world.cell_count):
			if _holds_liquid(cell):
				_drop_liquid(cell)
				_listed[cell] = _build_number
				cells.append(cell)
	var named := PackedInt32Array()
	var at := 0
	var r_sub := readback.slot_substance
	for cell in range(world.cell_count):
		if r_sub[at] != 0 and _listed[cell] != _build_number:
			_listed[cell] = _build_number
			named.append(cell)
		at += LiquidConstants.MERGE_SLOTS
	for cell: int in _overflow_of:
		if _listed[cell] != _build_number:
			_listed[cell] = _build_number
			named.append(cell)
	for cell in readback.escaped_cell:
		if _listed[cell] != _build_number:
			_listed[cell] = _build_number
			named.append(cell)
	for e in carried:
		var cell: int = e["cell"]
		if _listed[cell] != _build_number:
			_listed[cell] = _build_number
			named.append(cell)
	if named.is_empty():
		return cells
	for cell in named:
		_energy_before[cell] = world.energy[cell]
		_dropped_n[cell] = 0
	cells.append_array(named)
	cells.sort()
	return cells


func _drop_liquid(cell: int) -> void:
	## Step 1 on one cell, recording its energy and its room-taking liquid
	## portions for the marking: the share leaves, the OWNER_LIQUID amounts
	## are zeroed, the cell is compacted. _drop_and_list calls it for a
	## wall and for a cell that holds a portion with a solvent word, in its
	## walk of the list of the cells that hold liquid (which drops every
	## other cell of the list by itself, to these words), and for every
	## cell that holds liquid while the bridge does not know that list. A
	## cell that is no wall and holds
	## nothing but undissolved liquid-owned portions is dropped whole,
	## without the general walk and to the same words: its share is all
	## of its energy, the fine thermal mass moved being the cell's whole
	## (CellWorld.energy_share), or none when no portion of it has a fine
	## thermal mass; every slot is recorded and emptied as the compaction
	## leaves an emptied slot, and the cell holds no portion. These are
	## CellWorld's words written a second time (liquid_energy_share,
	## compact): what holds the copy to them is the differential's run
	## on the bridge as it was (tests/unit/reference_liquid_bridge.gd,
	## which calls CellWorld's functions), and, should that reference be
	## retired, rest_direct_paths_write_the_worlds_own_words, which holds
	## this path, the drop in _drop_and_list's walk and the first direct
	## entry of build's step 3 to those functions cell by cell. A law of
	## CellWorld that changes must change here and in those two.
	_energy_before[cell] = world.energy[cell]
	var base := cell * CellWorld.SLOTS
	var held := world.count[cell]
	var alone := world.mask[cell] != CellWorld.MASK_WALL
	var massive := false
	var s := 0
	# In place: CellWorld.liquid_fine_mass
	while alone and s < held:
		var i := base + s
		if world.owner[i] != CellWorld.OWNER_LIQUID or world.solvent[i] != -1:
			alone = false
		elif not massive and world.thermal_mass_fine_of(world.amount[i], world.substance[i], props) > 0:
			massive = true
		s += 1
	if alone:
		# In place: CellWorld.compact
		for k in range(held):
			var i := base + k
			_dropped_sub[i] = world.substance[i]
			_dropped_amt[i] = world.amount[i]
			world.substance[i] = 0
			world.amount[i] = 0
			world.owner[i] = CellWorld.OWNER_NONE
		_dropped_n[cell] = held
		world.count[cell] = 0
		# In place: CellWorld.liquid_energy_share
		# In place: CellWorld.energy_share
		if massive:
			world.energy[cell] = 0
		return
	var share := world.liquid_energy_share(cell, props)
	var n := 0
	for k in range(held):
		var i := base + k
		if world.owner[i] != CellWorld.OWNER_LIQUID:
			continue
		if world.solvent[i] == -1:
			_dropped_sub[base + n] = world.substance[i]
			_dropped_amt[base + n] = world.amount[i]
			n += 1
		world.amount[i] = 0
	_dropped_n[cell] = n
	world.energy[cell] -= share
	world.compact(cell)


func _displace(sleep: ChunkSleep, cells: PackedInt32Array) -> void:
	## Step 2: the blob, ascending, and the displacement law over it with
	## keep 0 and the exits the merge does not close. The blob's cells are
	## among `cells`, the cells of steps 2 and 3: the merge closes no cell
	## it does not name. A cell of `cells` that holds no portion or is a
	## wall joins no blob. In a build whose readback has no overflow entry
	## each other cell is tested in one walk of its slots (its gas, as
	## CellWorld.gas_quantity sums it, and the room-taking amounts that
	## CellWorld.room takes from one cell) and, when it holds gas and is no
	## sky cell, one walk of its merge slots (the merge's room-taking sum
	## and its liquid, as _closes sums them with no overflow entry), and
	## counted in blob_tested; in a build that has one, gas_quantity and
	## _closes test it.
	blob_tested = 0
	var blob := PackedInt32Array()
	var count_a := world.count
	var mask_a := world.mask
	var own_a := world.owner
	var solv_a := world.solvent
	var amt_a := world.amount
	var r_sub := readback.slot_substance
	var r_amt := readback.slot_amount
	var r_kind := readback.slot_kind
	var no_overflow := _overflow_of.is_empty()
	for cell in cells:
		var held := count_a[cell]
		var m := mask_a[cell]
		if held == 0 or m == CellWorld.MASK_WALL:
			continue
		if not no_overflow:
			if world.gas_quantity(cell) > 0 and _closes(cell):
				blob.append(cell)
			continue
		blob_tested += 1
		var base := cell * CellWorld.SLOTS
		var gas := 0
		var taken := 0
		# In place: CellWorld.gas_quantity
		# In place: CellWorld.room
		# In place: CellWorld.is_room_taking
		for k in range(held):
			var i := base + k
			if own_a[i] == CellWorld.OWNER_GAS:
				gas += amt_a[i]
			elif solv_a[i] == -1:
				taken += amt_a[i]
		if gas <= 0:
			continue
		# In place: LiquidBridge._closes
		# In place: CellWorld.room
		# In place: LiquidBridge._merge_room_taking
		# In place: LiquidBridge._merge_liquid
		# In place: BridgeReadback.cell_fill_liquid
		if m == CellWorld.MASK_SKY:
			continue
		var at := cell * LiquidConstants.MERGE_SLOTS
		var merge_room := 0
		var merge_liquid := 0
		for k in range(LiquidConstants.MERGE_SLOTS):
			if r_sub[at + k] != 0:
				merge_room += r_amt[at + k]
				if r_kind[at + k] != LiquidConstants.KIND_GAS:
					merge_liquid += r_amt[at + k]
		if maxi(0, FixedMath.FRAC_ONE - taken) - merge_room <= 0 and merge_liquid >= CellWorld.LIQ_MIN_Q:
			blob.append(cell)
	if blob.is_empty():
		return
	GasDisplacement.run(world, props, sleep, blob, false, func(c: int) -> bool: return not _closes(c))


func _fine_tables() -> void:
	## _fine_hi and _fine_lo sized to the props' substances and formed for
	## every one: the density-capacity product of CellWorld.thermal_mass_fine_of
	## split at FINE_SHIFT, its high part (product >> FINE_SHIFT) in
	## _fine_hi and its low part (product & FINE_MASK) in _fine_lo, so that
	## a portion's fine thermal mass is amt * _fine_hi[sub] + ((amt *
	## _fine_lo[sub]) >> FINE_SHIFT), the law's figure. Called at the head
	## of every _form_set_energy and of every walk of _drop_and_list over
	## the list of the cells that hold liquid, so each walk reads the
	## props' columns as they stand at that apply or that build.
	var n := props.density_q.size()
	_fine_hi.resize(n)
	_fine_lo.resize(n)
	# In place: CellWorld.thermal_mass_fine_of
	for sub in range(n):
		var product := props.density_q[sub] * props.heat_capacity_q[sub]
		_fine_hi[sub] = product >> CellWorld.FINE_SHIFT
		_fine_lo[sub] = product & CellWorld.FINE_MASK


func _closes(cell: int) -> bool:
	## Whether the merge closes the cell, the gas pass's closed rule on the
	## merged content: the room after step 1 less the merge's room-taking
	## sum is 0 or less, and the merge's liquid and sediment reach
	## LIQ_MIN_Q. Never a sky cell (ruling R76): its merge portions leave
	## the world in step 3 and nothing enters it, so it joins no blob and
	## stays an exit.
	if world.mask[cell] == CellWorld.MASK_SKY:
		return false
	return world.room(cell) - _merge_room_taking(cell) <= 0 and _merge_liquid(cell) >= CellWorld.LIQ_MIN_Q


func _merge_room_taking(cell: int) -> int:
	## FRAC: the sum of the cell's merge slots of every kind and of its
	## overflow entries.
	var sum := 0
	for k in range(LiquidConstants.MERGE_SLOTS):
		var at := cell * LiquidConstants.MERGE_SLOTS + k
		if readback.slot_substance[at] != 0:
			sum += readback.slot_amount[at]
	if not _overflow_of.is_empty():
		for place in _overflow_of.get(cell, PackedInt32Array()):
			sum += int(readback.overflow[place]["amount"])
	return sum


func _merge_liquid(cell: int) -> int:
	## FRAC: the liquid and sediment among them (cell_fill_liquid and the
	## overflow entries that are not of KIND_GAS).
	var sum := readback.cell_fill_liquid(cell)
	if not _overflow_of.is_empty():
		for place in _overflow_of.get(cell, PackedInt32Array()):
			var e := readback.overflow[place]
			if int(e["kind"]) != LiquidConstants.KIND_GAS:
				sum += int(e["amount"])
	return sum


func _index_overflow() -> void:
	## Forms _overflow_of for the readback's overflow list: per cell the
	## places of its entries in the list, in the list's order (the order
	## step 3 enters them in). An empty list, every readback of a pool
	## that holds no fifth key in a cell, leaves an empty index.
	_overflow_of.clear()
	for place in range(readback.overflow.size()):
		var cell: int = readback.overflow[place]["cell"]
		var places: PackedInt32Array = _overflow_of.get(cell, PackedInt32Array())
		places.append(place)
		_overflow_of[cell] = places


func _enter_slots(cell: int, refused: Array[Dictionary], messages: PackedStringArray) -> void:
	## The cell's merge slots, in slot order, each handed on by _take: as
	## OWNER_LIQUID into the world, or out of it in a sky cell. Each slot's
	## kind agrees with its substance's phase (R51, kind_agrees): the world
	## stores no kind and reads it from the phase.
	for k in range(LiquidConstants.MERGE_SLOTS):
		var at := cell * LiquidConstants.MERGE_SLOTS + k
		var sub := readback.slot_substance[at]
		if sub != 0:
			assert(kind_agrees(props, sub, readback.slot_kind[at]),
				"LiquidBridge: a merge slot's kind disagrees with its substance's phase")
			_slots_handed += 1
			_take(cell, sub, readback.slot_kind[at], readback.slot_amount[at], readback.slot_energy[at], refused, messages)


func _enter_escaped(cell: int, cursor: int, refused: Array[Dictionary], sleep: ChunkSleep, messages: PackedStringArray) -> int:
	## The cell's entries of the escaped list (cell ascending, so a cursor
	## walks it once), as OWNER_GAS; returns the cursor past them. Each is
	## of a gas-phase substance (R51): only a KIND_GAS particle escapes.
	var n := readback.escaped_cell.size()
	while cursor < n and readback.escaped_cell[cursor] == cell:
		assert(props.phase[readback.escaped_substance[cursor]] == SubstanceDef.Phase.GAS,
			"LiquidBridge: an escaped entry's substance is not of the gas phase")
		_add_gas(cell, readback.escaped_substance[cursor], readback.escaped_amount[cursor], readback.escaped_energy[cursor],
			refused, sleep, messages)
		cursor += 1
	return cursor


func _enter_overflow(cell: int, refused: Array[Dictionary], messages: PackedStringArray) -> void:
	## The readback's overflow entries for the cell, each logged and handed
	## on by _take as a merge slot is. Each entry's kind agrees with its
	## substance's phase (R51, kind_agrees), as a merge slot's does.
	if _overflow_of.is_empty():
		return
	for place in _overflow_of.get(cell, PackedInt32Array()):
		var e := readback.overflow[place]
		assert(kind_agrees(props, int(e["substance"]), int(e["kind"])),
			"LiquidBridge: an overflow entry's kind disagrees with its substance's phase")
		messages.append("tick build: cell %d holds a fifth substance, raise MERGE_SLOTS" % cell)
		_take(cell, int(e["substance"]), int(e["kind"]), int(e["amount"]), int(e["energy"]), refused, messages)


func _take(cell: int, sub: int, kind: int, amount: int, energy: int, refused: Array[Dictionary],
		messages: PackedStringArray) -> void:
	## One merge portion of the cell, a slot's or an overflow entry's,
	## handed on: into the world as OWNER_LIQUID (_add_liquid), or, in a
	## sky cell, out of the world (_leave_by_sky, ruling R76). The one
	## place the two walks pass a portion through, so whatever enters an
	## open cell for a portion is what leaves a sky cell for it; and so
	## the one place a portion is measured against its bound
	## (_note_portion): by the cell's portion it joined where it entered,
	## by its own amount where it left or was refused; and the one place
	## an open cell's whole fill is summed (_note_fill). And the one place
	## a portion of no amount is said (plan Task 22b's fix round 1, ruling
	## R164): it is handed on as any other, which leaves its energy in
	## the cell and no portion, or books it out by the sky; the line is
	## the build's own, so the build behind it is made (the condition's
	## clause 3), where a build not made would have left that energy out.
	if amount <= 0:
		messages.append("tick build: cell %d holds a merge portion of %s with no amount" % [cell, props.names[sub]])
	var figure := amount
	if world.mask[cell] == CellWorld.MASK_SKY:
		_leave_by_sky(cell, sub, kind, amount, energy)
	else:
		figure = _add_liquid(cell, sub, amount, energy, refused, messages)
		_note_fill(cell, amount)
	_note_portion(cell, sub, kind, figure, amount)


func _note_portion(cell: int, sub: int, kind: int, figure: int, added: int) -> void:
	## The portion's bound read on one merge portion handed on (rulings
	## R65 and R135; the class header's step 3): `figure` is the amount it
	## stands at, the cell's portion after `added` joined it or `added`
	## itself. Above CellWorld.PORTION_MAX_Q the portion is counted, once:
	## when this add took it across the bound (a later row of the same key
	## joins a portion already counted), and it is kept as the tick's
	## largest when it is strictly above the largest so far, so the first
	## met of equal ones stands. Nothing is changed in the world.
	if figure <= CellWorld.PORTION_MAX_Q:
		return
	if figure - added <= CellWorld.PORTION_MAX_Q:
		_over_count += 1
	if figure > _over_amount:
		_over_amount = figure
		_over_cell = cell
		_over_substance = sub
		_over_kind = kind


func _note_fill(cell: int, added: int) -> void:
	## An open cell's whole liquid fill read on one merge portion handed
	## on in it (ruling R147; the class header's step 3): `added` joins
	## the cell's sum, which starts anew when the cell is another than
	## the last one's (the build takes a cell's slots and overflow entries
	## together, cells ascending). A cell is counted once, when this
	## portion takes its sum across CellWorld.PORTION_MAX_Q, and its sum
	## is kept as the tick's largest when it is strictly above the
	## largest so far, so the first met of equal fills stands and a cell
	## that grows on takes its own figure with it. Nothing is changed in
	## the world.
	if cell != _fill_cell:
		_fill_cell = cell
		_fill = 0
	var before := _fill
	_fill += added
	if _fill <= CellWorld.PORTION_MAX_Q:
		return
	if before <= CellWorld.PORTION_MAX_Q:
		_fill_count += 1
	if _fill > _fill_largest:
		_fill_largest = _fill
		_fill_largest_cell = cell


func _leave_by_sky(cell: int, sub: int, kind: int, amount: int, energy: int) -> void:
	## One merge portion of a sky cell leaves the world (ruling R76): its
	## amount and its energy sum are booked in the ledger's sky figures
	## and its remove is queued for the tick's apply, which kills the
	## particles the merge described. The amount removed is the portion's
	## whole amount and the remove's total is the key's whole amount in
	## the cell (_merge_key_amount), the figure LiqApply's walk divides
	## by. The two are equal but for a key the merge reports in several
	## places, a slot and the particles logged apart for a third or a
	## later solute id: their removes then take the key's particles
	## between them, each its part of every particle that is left and
	## then its remainder in index order, and the last leaves none. No
	## SET_ENERGY follows: the cell holds no liquid-owned portion.
	ledger.book_sky(sub, amount, energy)
	edits.add_remove(cell, sub, kind, amount, _merge_key_amount(cell, sub, kind))


func _merge_key_amount(cell: int, sub: int, kind: int) -> int:
	## FRAC: everything the merge reports for the key (sub, kind) in the
	## cell: its slot's amount and the amounts of its overflow entries (a
	## fifth key's one entry, or the particles LiqMerge logs apart for a
	## third solute id beside their key's slot or entry). It is what the
	## solver's particles of that key in the cell hold.
	var sum := 0
	var at := readback.slot_index(cell, sub, kind)
	if at >= 0:
		sum += readback.slot_amount[at]
	if not _overflow_of.is_empty():
		for place in _overflow_of.get(cell, PackedInt32Array()):
			var e := readback.overflow[place]
			if int(e["substance"]) == sub and int(e["kind"]) == kind:
				sum += int(e["amount"])
	return sum


func _add_liquid(cell: int, sub: int, amount: int, energy: int, refused: Array[Dictionary], messages: PackedStringArray) -> int:
	## One merge portion as OWNER_LIQUID; a refused add is logged and
	## booked, its energy noted for the apply's figure (the solver keeps
	## the particles). Returns the amount the portion stands at: the
	## cell's liquid-owned portion of the substance after the add, which
	## an earlier row of the same key may have begun, or the merge
	## portion's own amount when the add was refused.
	var slot := world.add_with_energy(cell, sub, amount, CellWorld.OWNER_LIQUID, energy)
	if slot < 0:
		messages.append(_no_slot(cell, sub))
		refused.append(_portion(cell, sub, LiquidConstants.KIND_LIQUID, amount, energy))
		_refused_energy[cell] += energy
		return amount
	return world.amount[cell * CellWorld.SLOTS + slot]


func _add_gas(cell: int, sub: int, amount: int, energy: int, refused: Array[Dictionary], sleep: ChunkSleep,
		messages: PackedStringArray) -> void:
	## One escaped portion as OWNER_GAS, its cell marked; a refused add is
	## logged, booked and carried to the next build.
	if world.add_with_energy(cell, sub, amount, CellWorld.OWNER_GAS, energy) < 0:
		messages.append(_no_slot(cell, sub))
		var entry := _portion(cell, sub, LiquidConstants.KIND_GAS, amount, energy)
		refused.append(entry)
		carried_over.append(entry)
		return
	sleep.mark_cell(cell)


func _no_slot(cell: int, sub: int) -> String:
	## The message of a refused add.
	return "tick build: cell %d has no slot for %s" % [cell, props.names[sub]]


func _changed(cell: int) -> bool:
	## Whether step 1 and step 3 left the cell with another energy or
	## other room-taking liquid portions than it had: a different number of
	## them, or a dropped substance absent or at another amount (the
	## portions are keyed by substance, so this compares the two sets).
	if world.energy[cell] != _energy_before[cell]:
		return true
	var base := cell * CellWorld.SLOTS
	var liquid := 0
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] == CellWorld.OWNER_LIQUID and world.solvent[i] == -1:
			liquid += 1
	if liquid != _dropped_n[cell]:
		return true
	for k in range(_dropped_n[cell]):
		var s := world.find_portion(cell, _dropped_sub[base + k], CellWorld.OWNER_LIQUID)
		if s < 0 or world.amount[base + s] != _dropped_amt[base + k]:
			return true
	return false


static func in_cell_order(rows: Array[Dictionary]) -> Array[Dictionary]:
	## The rows in the order of their cells, the rows of one cell in the
	## order they stand in: the order step 3 enters the carried rows in,
	## cells ascending and a cell's rows as the list has them. A list a
	## build left is in that order already (it is filled cells ascending)
	## and is handed back as it is; another (a test's, laid by hand) is
	## copied and put in order by a stable insertion.
	var ordered := true
	for k in range(1, rows.size()):
		if int(rows[k]["cell"]) < int(rows[k - 1]["cell"]):
			ordered = false
			break
	if ordered:
		return rows
	var sorted: Array[Dictionary] = []
	sorted.append_array(rows)
	for k in range(1, sorted.size()):
		var row := sorted[k]
		var at := k
		while at > 0 and int(sorted[at - 1]["cell"]) > int(row["cell"]):
			sorted[at] = sorted[at - 1]
			at -= 1
		sorted[at] = row
	return sorted


static func taken_among(taken: int, first: int, rows: int, capacity: int) -> bool:
	## The guard of the readback's count of spawn entries taken against
	## the rows that waited (rulings R108, R137 and R149): whether the
	## count lies among the entries that waited one by one, first <= taken
	## <= first + min(rows, capacity - first). The entries before `first`
	## were sure of a slot; no more can be taken than the rows before the
	## capacity's place in the list handed; the rows behind those are the
	## rests of requests, which no pool takes, so a count that reaches one
	## belongs to another list. A predicate of its own, as
	## LiqSpigot.fits_pool is, so that its edges are held by rows where a
	## failed assert could only stop a run.
	return taken >= first and taken <= first + mini(rows, capacity - first)


static func lost_before(taken: int, first: int) -> int:
	## How many spawn entries the last apply was handed that are in no
	## book (ruling R140; the class header): those from the count the
	## solver took up to `first`, the first that waited, max(0, first -
	## taken). They were sure of a slot, so the bridge kept none of them,
	## and an apply that ran took them all: the figure is above 0 only
	## behind an apply that ran not at all.
	return maxi(0, first - taken)


static func kind_agrees(p_props: CellProps, sub: int, kind: int) -> bool:
	## Whether a solver kind is the one the phase of substance sub gives
	## (R51 as tightened by R60): KIND_LIQUID for a liquid-phase substance,
	## KIND_GAS for a gas-phase one, KIND_SEDIMENT for a powder-phase one.
	## No kind agrees with a solid-phase substance (a solid is never
	## liquid-owned) and no value outside the three agrees with anything.
	## The build asserts it for every merge slot and overflow entry it
	## enters.
	match p_props.phase[sub]:
		SubstanceDef.Phase.LIQUID:
			return kind == LiquidConstants.KIND_LIQUID
		SubstanceDef.Phase.GAS:
			return kind == LiquidConstants.KIND_GAS
		SubstanceDef.Phase.POWDER:
			return kind == LiquidConstants.KIND_SEDIMENT
	return false


static func is_sediment(p_world: CellWorld, p_props: CellProps, i: int) -> bool:
	## Whether the portion at slot array index i of p_world is sediment: a
	## room-taking OWNER_LIQUID portion of a powder-phase substance. The
	## world stores no kind: a liquid-owned portion's kind is its
	## substance's phase, and a dissolved portion (solvent set) is its
	## solvent's solute, not sediment. Kind from phase is an invariant of
	## the two sims (R51), not a property of this reading. Its producers
	## take the kind from the owner they hand over: the powder pass's
	## hand-off and the handoff pass's erosion request KIND_SEDIMENT for
	## OWNER_POWDER matter, the gas pass's trap KIND_GAS for OWNER_GAS
	## matter; the spigot and liquid paint enter liquid. Its entry rule: a
	## paint event's owner agrees with its substance's phase, and a
	## spigot's substance is a liquid (CellTick._is_input and
	## CellTick._spigot_applies; plan Task 15). Its check: the build asserts
	## kind_agrees for every merge slot and overflow entry it enters (step
	## 3) and a gas phase for every escaped entry. So the portions the
	## handoff pass's rest rule reads by this predicate (design 7.5) are
	## those the solver holds as KIND_SEDIMENT particles. Static, so the
	## parameters carry the p_ prefix of _init beside the members of the
	## same names.
	return (p_world.owner[i] == CellWorld.OWNER_LIQUID and p_world.solvent[i] == -1
		and p_props.phase[p_world.substance[i]] == SubstanceDef.Phase.POWDER)


static func _portion(cell: int, sub: int, kind: int, amount: int, energy: int) -> Dictionary:
	## A refused portion in the spawn request's shape, which book_handed
	## reads.
	return {"cell": cell, "substance": sub, "kind": kind, "amount": amount, "energy": energy}
