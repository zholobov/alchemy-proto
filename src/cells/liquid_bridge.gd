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
## (LiquidSolver.unusable: its substance table was refused at setup, or a
## read of its device failed and it is lost) hands none, and neither does
## one a read fails in that very call: the bridge then says why and
## changes nothing, the readback of the build before stays with the rows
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
## the spigot sums are booked; then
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
##    it stays an exit for the gas of a cell the merge does close;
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
##    not on any one portion: stage 3b weighs a supported or majority
##    particle at the cell's dominant density (LiqMass, ruling R24), so
##    a cell whose whole fill is at or under the bound weighs inside the
##    word whatever its mix (LiquidTableRange's mass term), and one
##    above it may not, with every portion under the bound. The cells
##    above it are said once a tick, in a line of their own behind the
##    portions': "tick build: %d cell(s) hold more liquid than the bound
##    of %d quanta, every key together, the fullest %d in cell %d" (the
##    first met of equal ones, cells ascending); nothing is cut. A sky
##    cell's fill is not measured: its liquid leaves. The measure is the
##    build's, at the tick's boundary: between two boundaries nothing
##    measures a cell (there the twin stops on the store's assert and the
##    device keeps the low word). No law holds a cell's fill under the
##    bound; what does is the redesign of the settling laws' to say, and
##    the two messages are how a run that needs it is seen.
## Then every cell whose portions or energy changed is marked for the
## chunk sleeper (sleep.mark_cell): a cell whose merge returns the portions
## it gave, substance for substance and amount for amount, the order of its
## slots aside, at the energy it had, is not, so a resting pool wakes
## nothing (design 6.4); the displacement marks the cells it moved gas
## between, and a credited escaped portion marks its cell.
##
## apply(solver, tick_index, spigot), design 3 step 4 and 7.3, the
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
## is at or above PowderPass.POWDER_SOLID_Q) is rebuilt and uploaded
## through set_obstacles on the first apply and whenever it changed (a
## change wakes the solver); then solver.apply takes the edits, the
## spawns, the spigot event and the tick index, and the bridge's two
## edits objects swap: the batch sent becomes sent, kept for the inspector
## and the tests until the next apply, and the object that was sent until
## then becomes edits, cleared (S5: none is made per tick; a solver reads
## the edits within its apply and keeps no reference to them).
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
## pool is not near its bound is as it was) and the load restores it. The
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
## and the scratch is rebuilt by every build and apply. The obstacle mask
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

var world: CellWorld
var props: CellProps
## The books of the identity.
var ledger := BridgeLedger.new()
## The readback the last build consumed; replaced at every build and
## valid until the next one: the handoff pass and the apply read it within
## the tick and the inspector after it (the apply leaves it in place,
## ruling R36). Nobody keeps it past the next build, where the solver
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
## Per cell 1 where the tick's edits hold an amount edit, and the mask the
## apply rebuilds before comparing it with the uploaded one.
var _amount_edited := PackedInt32Array()
var _mask_next := PackedInt32Array()
## Whether any apply uploaded the mask: the first always does.
var _mask_uploaded := false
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
	_mask_next.resize(world.cell_count)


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
	## again (ruling R108), the books, step 1 over every cell, the
	## displacement, step 3 over every cell with the marking; the refused
	## portions are booked once at the end. In step 3
	## a sky cell's merge portions leave the world, booked in the ledger's
	## sky figures with a remove queued for the tick's apply (ruling R76),
	## and step 2 passes a sky cell over. Last, one message when a portion
	## handed on stands above the portion's bound (rulings R65 and R135)
	## and one when an open cell's whole fill does (ruling R147).
	assert(_taken, "LiquidBridge.build: no readback was taken for this build")
	_taken = false
	assert(readback.width == world.width and readback.height == world.height, "LiquidBridge.build: the readback is not the world's size")
	_built = true
	ledger.clear_handed()
	_hand_refused_again(messages)
	_refused_energy.fill(0)
	if readback.spigot_amount != 0 or readback.spigot_energy != 0:
		ledger.book_spigot(readback.spigot_substance, readback.spigot_amount, readback.spigot_energy)
	var carried := carried_over
	carried_over = []
	var refused: Array[Dictionary] = []
	_over_count = 0
	_over_amount = 0
	_fill_cell = -1
	_fill_count = 0
	_fill_largest = 0
	for cell in range(world.cell_count):
		_drop_liquid(cell)
	_displace(sleep)
	var escaped_at := 0
	for cell in range(world.cell_count):
		for e in carried:
			if int(e["cell"]) == cell:
				_add_gas(cell, int(e["substance"]), int(e["amount"]), int(e["energy"]), refused, sleep, messages)
		_enter_slots(cell, refused, messages)
		escaped_at = _enter_escaped(cell, escaped_at, refused, sleep, messages)
		_enter_overflow(cell, refused, messages)
		world.compact(cell)
		if _changed(cell):
			sleep.mark_cell(cell)
	assert(escaped_at == readback.escaped_cell.size(), "LiquidBridge.build: the escaped list is not cell-ascending")
	ledger.book_handed(refused)
	if _over_count > 0:
		messages.append("tick build: %d liquid portion(s) above the bound of %d quanta, the largest %d of %s (kind %d) in cell %d" % [
			_over_count, CellWorld.PORTION_MAX_Q, _over_amount, props.names[_over_substance], _over_kind, _over_cell])
	if _fill_count > 0:
		messages.append("tick build: %d cell(s) hold more liquid than the bound of %d quanta, every key together, the fullest %d in cell %d" % [
			_fill_count, CellWorld.PORTION_MAX_Q, _fill_largest, _fill_largest_cell])


func apply(solver: LiquidSolver, tick_index: int, spigot: Dictionary) -> void:
	## The apply described above: the SET_ENERGY edits formed over the
	## queued ones, the edits sorted, the requests booked and handed, the
	## entries the pool may refuse kept (ruling R108), the mask, the
	## solver's apply, then the swap that keeps the batch as sent and
	## leaves the other object, cleared, as the queue.
	assert(_built, "LiquidBridge.apply: no build preceded the apply")
	_built = false
	_amount_edited.fill(0)
	for i in range(edits.size()):
		if edits.kind[i] != LiquidEdits.SET_ENERGY:
			_amount_edited[edits.cell[i]] = 1
	for cell in range(world.cell_count):
		if not _holds_liquid(cell):
			continue
		var figure := world.liquid_energy_share(cell, props) + _refused_energy[cell]
		if _amount_edited[cell] == 1 or figure != readback.cell_energy(cell):
			edits.add_set_energy(cell, figure)
	edits.sort()
	world.sort_spawn_requests()
	ledger.book_handed(world.spawn_requests)
	_keep_waiting()
	_upload_mask(solver)
	solver.apply(edits, world.spawn_requests, spigot, tick_index)
	var previous := sent
	sent = edits
	edits = previous
	edits.clear()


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
	## obstacle mask, formed from the world by the apply's rule
	## (_form_mask) and uploaded to the solver (_send_mask), which leaves
	## the bridge as if its last apply had uploaded that mask.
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
	_form_mask()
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
	## request of very many cells costs the pool's slots and no more. The
	## count of entries sure of a slot is kept either way (_sure), for the
	## next build's word on an apply that ran not at all.
	waiting = []
	waiting_first = 0
	var handed := LiqSpawn.entries_of(world.spawn_requests)
	var sure := clampi(_capacity - readback.live, 0, handed)
	_sure = sure
	if sure == handed:
		return
	var entries := LiqSpawn.expand(world.spawn_requests, _capacity)
	for k in range(sure, entries.size()):
		var entry := entries[k]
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
	## predicate over every cell (_upload_mask), and the tick reads it for
	## the spigot's nozzle just before the apply (ruling R74), on the same
	## world, so the two agree.
	return (world.mask[cell] == CellWorld.MASK_WALL
		or (world.settled[cell] == 1 and world.powder_amount(cell) >= PowderPass.POWDER_SOLID_Q))


func _upload_mask(solver: LiquidSolver) -> void:
	## The obstacle mask of design 6.8 rebuilt cell by cell (_form_mask)
	## and uploaded (_send_mask) when it differs from the one uploaded
	## last, or on the first apply.
	_form_mask()
	if _mask_uploaded and _mask_next == obstacle_mask:
		return
	_send_mask(solver)


func _form_mask() -> void:
	## The mask's rule, written once for the apply and the load: is_obstacle
	## over every cell of the world as it stands, into _mask_next.
	for cell in range(world.cell_count):
		_mask_next[cell] = 1 if is_obstacle(cell) else 0


func _send_mask(solver: LiquidSolver) -> void:
	## Makes the mask just formed the bridge's (the two arrays swap, S5:
	## none is made per tick), uploads it and notes that a mask is
	## uploaded.
	var previous := obstacle_mask
	obstacle_mask = _mask_next
	_mask_next = previous
	solver.set_obstacles(obstacle_mask)
	_mask_uploaded = true


func _drop_liquid(cell: int) -> void:
	## Step 1 on one cell, recording its energy and its room-taking liquid
	## portions for the marking: the share leaves, the OWNER_LIQUID amounts
	## are zeroed, the cell is compacted.
	_energy_before[cell] = world.energy[cell]
	var share := world.liquid_energy_share(cell, props)
	var base := cell * CellWorld.SLOTS
	var n := 0
	for s in range(world.count[cell]):
		var i := base + s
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


func _displace(sleep: ChunkSleep) -> void:
	## Step 2: the blob, ascending, and the displacement law over it with
	## keep 0 and the exits the merge does not close.
	var blob := PackedInt32Array()
	for cell in range(world.cell_count):
		if world.mask[cell] != CellWorld.MASK_WALL and world.gas_quantity(cell) > 0 and _closes(cell):
			blob.append(cell)
	if blob.is_empty():
		return
	GasDisplacement.run(world, props, sleep, blob, false, func(c: int) -> bool: return not _closes(c))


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
	for e in readback.overflow:
		if int(e["cell"]) == cell:
			sum += int(e["amount"])
	return sum


func _merge_liquid(cell: int) -> int:
	## FRAC: the liquid and sediment among them (cell_fill_liquid and the
	## overflow entries that are not of KIND_GAS).
	var sum := readback.cell_fill_liquid(cell)
	for e in readback.overflow:
		if int(e["cell"]) == cell and int(e["kind"]) != LiquidConstants.KIND_GAS:
			sum += int(e["amount"])
	return sum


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
	for e in readback.overflow:
		if int(e["cell"]) != cell:
			continue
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
	## an open cell's whole fill is summed (_note_fill).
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
	for e in readback.overflow:
		if int(e["cell"]) == cell and int(e["substance"]) == sub and int(e["kind"]) == kind:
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
