class_name PowderPass
extends RefCounted
## Moves powder portions through air and settled piles over the integer
## CellWorld (core design 6.1 as amended by the exact arithmetic design
## 2026-10-20: the column-parallel substeps of S1, the carry in POS_ONE
## accumulating the FRAC_ONE speed factor, the displacement law in quanta by
## R1, energy by thermal mass by R2, and no randomness: the diagonal side is
## the pair parity). Never through liquid: a powder that sinks into a
## liquid cell (rulings R55 and R63: one denser than the cell's liquid,
## _sinks) is handed to the solver as sediment, a spawn request the bridge's
## apply takes, and a powder no denser stays powder, the cell being to it a
## cell like any other (its room, else the full-cell rule). The way back is
## the handoff pass's (HandoffPass, liquids design 7.5): sediment at rest
## over an obstacle returns as powder for this pass to move, and a settled
## cell gives powder back to the solver as sediment, lifted by a liquid
## above it in which it is light or eroded by fast liquid on any side
## (R62), read from the settled flag this pass writes. Every body here is
## integer-only: products stay in 64 bits, divisions have non-negative
## operands and floor (D1, D4), and each chain is written in its function's
## comment.
##
## A tick is FALL_SUBSTEPS substeps. Substep k of tick_index has the global
## index g = tick_index * FALL_SUBSTEPS + k and two phases of work units that
## share no writes. The vertical phase treats every column as a unit and
## walks it bottom up, each powder portion of an origin cell advancing at
## most one cell down. The diagonal phase treats column pairs as units: the
## pairs (x, x + 1) for even x at parity g % 2 == 0 and for odd x at parity 1,
## an edge column left unpaired doing nothing; a pair walks its rows bottom
## up, the left column first within a row, each portion that the cell below
## blocks advancing at most one cell into the partner column, and a portion
## whose cell below a roll earlier in that walk has vacated (or left lighter
## powder in, by a swap) stepping straight down instead (amended
## 2026-11-02). The carry is the cell's and grows once per substep, fed by
## the first powder portion in slot order with a positive factor in the
## phase being evaluated (straight down in the vertical phase; in the
## diagonal phase straight down where a roll has since made room, else
## toward this substep's partner); that portion moves when the carry
## reaches POS_ONE and its cell-mates wait for a later substep, so a cell
## moves at most one portion one cell per substep, three per tick at full
## speed. At a substep's end a carry survives only where some portion of
## the cell has an exit: below, down-left or down-right, whatever the
## parity. A unit reads and writes only its own cells, so the order of units
## is free and reverse_units proves it; the rest rule reads a cell's three
## targets after every unit has finished. Origins are the non-wall,
## non-empty cells of active chunks; a cell of a sleeping chunk may be a
## target. Rule W1 (pass_by_empty): a chunk that holds no powder-owned slot
## and no fall carry at a substep's head, and that no grain has entered
## since, is passed by as a sleeping one is: walking it would write nothing.
## The flags are found at each substep's head while some chunk is active;
## with none active no walk reads them, and no search is made. Rule W6
## (head_return): a run with no chunk active returns at its head, behind
## its counts' reset and the requests' sort. Rule W7 (skip_unheld): a
## substep in which no chunk is flagged passes its three walks by.

## Substeps per tick: 30 cells per second over TICK_HZ 10, one cell per
## substep at full speed (core design 6.1's FALL_SPEED).
const FALL_SUBSTEPS := 3
## Settled powder amount (FRAC) from which a cell joins the liquid solver's
## obstacle mask (6.1, 6.6) and the gas field's pile threshold (6.5.1); read
## by the gas field and the bridge's obstacle mask (LiquidBridge), not by
## this pass.
const POWDER_SOLID_Q := FixedMath.FRAC_ONE / 2
## Body coverage (FRAC) from which a cell blocks powder (6.1). Plan 3's bodies
## and their eviction (6.2) use the same threshold.
const BODY_SOLID_Q := FixedMath.FRAC_ONE / 2
## Returned by _move when the portion left the cell world.
const HANDED_OFF := -2

## Tests only: columns and pairs processed in descending order. The units
## share no writes, so the result must not change.
var reverse_units := false
## Rule W1: each substep passes by a chunk that holds no powder and no fall
## carry at the substep's head and that no grain entered since, in the
## vertical phase, the diagonal phase and the rest rule, and the tick's end
## passes it by in the settling (_holds). false walks every active chunk,
## as before the rule.
var pass_by_empty := true
## Rule W6: a run in which no chunk is active returns at its head
## (_returns_at_head), behind its counts' reset and with the spawn
## requests' sort every run ends with. false walks the substeps, as before
## the rule.
var head_return := true
## Rule W7: a substep in which no chunk holds powder or a fall carry at its
## head (no flag of _holds 1, behind _find_holders) passes its fall, roll
## and rest walks by (_begin_substep). false walks every substep, as
## before the rule.
var skip_unheld := true
## Rule W6's count: the substeps the last run began (each through
## _begin_substep): 0 on a head return, else FALL_SUBSTEPS; set to 0 at
## the head of every run, before the head return.
var substeps_begun := 0
## Rule W7's count: the substeps of the last run whose walks were made (with
## skip_unheld false, substeps_begun); set to 0 at the head of every run,
## before the head return.
var substeps_walked := 0
## The chunks the rest rule walked over the last run's FALL_SUBSTEPS
## substeps (with pass_by_empty false, FALL_SUBSTEPS times the active
## chunks); set to 0 at the head of every run.
var walked_chunks := 0
## The searches of the world for powder-owned slots and fall carries the
## last run made (_find_holders): one a substep while some chunk is active,
## FALL_SUBSTEPS a run, and none while no chunk is active (with
## pass_by_empty false, 0: no search is made); set to 0 at the head of
## every run.
var holder_searches := 0
## Rule W1's count over the vertical phase (design E3): the column and
## chunk pairs the last run's _fall_column walked, a column's cells within
## one chunk, over its FALL_SUBSTEPS substeps; set to 0 at the head of
## every run.
var fall_walks := 0
## The same over the diagonal phase: the pair and chunk-row pairs the last
## run's _roll_pair walked (a pair's rows within one chunk row, one side
## or both); set to 0 at the head of every run.
var roll_walks := 0
## The same over the settling: the chunks the last run's _settle walked;
## set to 0 at the head of every run.
var settle_walks := 0
## Form F12's count: the calls of _speed_walk the last run's _fall_column
## and _roll_pair made, one for each weighing of a powder slot against one
## target (one a slot in the fall; in the roll one, and a second where the
## first gave 0), each walk's calls counted in a local and added once. The
## rest rule's weighings are _speed_factor's own and are not counted. Set
## to 0 at the head of every run.
var speed_walks := 0

## Per-cell scratch sized once (S5): 1 where a portion moved in or out this
## tick (such a cell is not settled).
var _moved := PackedInt32Array()
## 1 where a portion took this substep's increment or arrived by a move (the
## diagonal phase adds nothing to such a cell; see _advance).
var _fed := PackedInt32Array()
## Rule W1's flags per chunk, sized to the tracker's chunk_count and found
## at the head of each substep a run begins (_find_holders, called by
## _begin_substep). A run that returns at its head (rule W6) begins no
## substep and leaves them as they were: behind it the flags and their
## size are those of the last run that began a substep, and no walk reads
## them before the next substep's search. In a substep begun with
## pass_by_empty false every flag is 1. With it true, in a substep begun
## while no chunk is active every flag is 0: no search is made, and no
## walk reads a flag. Otherwise a flag is 1 where the chunk holds a
## powder-owned slot or a cell whose fall carry is not 0 at the substep's
## head, or where a step's destination lies (_mark), and 0 elsewhere; an
## active chunk at 0 is passed by: none of its cells holds powder or a
## carry, so walking it would write nothing. _find_holders alone sizes
## it, and a run calls that only where a substep begins: a caller of
## _move or _mark outside a run sizes it first (_find_holders).
var _holds := PackedInt32Array()


func run(world: CellWorld, props: CellProps, sleep: ChunkSleep, tick_index: int) -> void:
	## One powder tick: FALL_SUBSTEPS substeps, each the vertical phase over
	## every column, the diagonal phase over the pairs of parity g % 2 and
	## the rest rule; then settled is set for every origin cell whose powder
	## neither left nor arrived, and spawn_requests is put in its canonical
	## order so it does not depend on the order of units. Rule W1's flags
	## are found at each substep's head while some chunk is active
	## (_find_holders). The counts of the walks (walked_chunks,
	## holder_searches, fall_walks, roll_walks, settle_walks, speed_walks)
	## and of the substeps (substeps_begun, substeps_walked) start at 0.
	## Rule W6: with no chunk active the run returns behind that reset, with
	## the requests' sort (_returns_at_head). Rule W7: a substep with no
	## chunk holding powder or a carry at its head passes its three walks
	## by (_begin_substep).
	walked_chunks = 0
	holder_searches = 0
	fall_walks = 0
	roll_walks = 0
	settle_walks = 0
	speed_walks = 0
	substeps_begun = 0
	substeps_walked = 0
	if _returns_at_head(sleep):
		world.sort_spawn_requests()
		return
	_size_scratch(world.cell_count)
	_moved.fill(0)
	for k in range(FALL_SUBSTEPS):
		if not _begin_substep(world, sleep):
			continue
		var g := tick_index * FALL_SUBSTEPS + k
		for u in range(world.width):
			_fall_column(world, props, sleep, (world.width - 1 - u) if reverse_units else u)
		var parity := g & 1
		var pairs := (world.width - parity) / 2
		for u in range(pairs):
			var pair := (pairs - 1 - u) if reverse_units else u
			_roll_pair(world, props, sleep, parity + 2 * pair)
		_rest(world, props, sleep)
	_settle(world, sleep)
	world.sort_spawn_requests()


func _returns_at_head(sleep: ChunkSleep) -> bool:
	## Rule W6's test: true when head_return is on and no chunk is active,
	## and run then returns behind its counts' reset and the requests' sort.
	## Why nothing moves: every walk of the pass (the fall, the roll, the
	## rest rule, the settling) reads sleep.active and passes a chunk that
	## is not active by, and nothing inside a run writes active, so such a
	## run would change nothing but its counts and the requests' order. It
	## leans on that alone; the scratch is not sized on a return, and the
	## next run that walks sizes it (_size_scratch, _find_holders).
	return head_return and not sleep.active.has(1)


func _begin_substep(world: CellWorld, sleep: ChunkSleep) -> bool:
	## A substep's head: the fed flags cleared, rule W1's flags found by
	## this substep's own search (_find_holders), the substep counted in
	## substeps_begun. Rule W7: false, the substep's fall, roll and rest
	## walks to be passed by, when skip_unheld is on and no flag of _holds
	## is 1; else the substep is counted in substeps_walked and true. Why
	## nothing moves: each of the three walks passes by every chunk whose
	## flag is 0, and a flag is set within a substep only by a grain's move
	## (_mark), which only a walk makes, so with no flag 1 the walks write
	## nothing. It leans on _find_holders: a fall carry that is not 0 sets
	## its chunk's flag (a stale carry is still met by the rest rule), with
	## pass_by_empty off every flag is 1, and the flags read are this
	## substep's, found before the test (powder painted between two runs is
	## met by the next run's first substep).
	_fed.fill(0)
	_find_holders(world, sleep)
	substeps_begun += 1
	if skip_unheld and not _holds.has(1):
		return false
	substeps_walked += 1
	return true


func _size_scratch(cell_count: int) -> void:
	## Sizes the scratch for the world once.
	if _moved.size() != cell_count:
		_moved.resize(cell_count)
		_fed.resize(cell_count)


func _find_holders(world: CellWorld, sleep: ChunkSleep) -> void:
	## Rule W1's flags at a substep's head: 1 for the chunk of every cell
	## that holds a powder-owned slot (the engine's search of the owners,
	## one find a cell) and of every cell whose fall carry is not 0 (walked
	## only when the engine's count of zeros says some carry is not 0);
	## every flag 1 with pass_by_empty false. With no chunk active no walk
	## of the pass reads a flag (each reads _holds[c] only where
	## sleep.active[c] is 1, and nothing in a run writes active), so the
	## search is not made and the flags stay 0. Each search made counts in
	## holder_searches. A grain's entry sets its destination's flag during
	## the substep (_mark). _holds is sized to sleep.chunk_count, again
	## whenever that differs from its size, so a second world of another
	## size is right.
	if _holds.size() != sleep.chunk_count:
		_holds.resize(sleep.chunk_count)
	if not pass_by_empty:
		_holds.fill(1)
		return
	_holds.fill(0)
	if not sleep.active.has(1):
		return
	holder_searches += 1
	var at := world.owner.find(CellWorld.OWNER_POWDER)
	while at >= 0:
		var cell := at / CellWorld.SLOTS
		_holds[sleep.chunk_of(cell)] = 1
		at = world.owner.find(CellWorld.OWNER_POWDER, (cell + 1) * CellWorld.SLOTS)
	if world.fall_carry.count(0) != world.cell_count:
		for cell in range(world.cell_count):
			if world.fall_carry[cell] != 0:
				_holds[sleep.chunk_of(cell)] = 1


func _fall_column(world: CellWorld, props: CellProps, sleep: ChunkSleep, x: int) -> void:
	## The vertical phase of one column unit: its cells bottom up, a chunk
	## row skipped whole while asleep, each origin cell's powder portions
	## stepped toward the cell below (none on the bottom row). A chunk row
	## whose chunk holds no powder and no carry (rule W1, _holds 0) is
	## skipped as a sleeping one is; each chunk row walked counts in
	## fall_walks. Each origin cell, in one loop: the first powder portion
	## in slot order (CellWorld.is_powder's three terms: powder-owned,
	## room-taking, amount above 0) whose f toward below (-1 on the bottom
	## row) is positive feeds the cell's carry by the rule of _advance and
	## moves when the carry reaches POS_ONE; its cell-mates wait for a later
	## substep (the carry is the cell's and grows once per substep). Slots
	## added by the move (gas pushed back, powder swapped up) are not
	## stepped in this phase. The cell is compacted when the portion left it
	## entirely. The world's arrays and the pass's flags are read through
	## locals that are the arrays themselves, so a write by _advance is read
	## where the loop reads it next (the amount behind the move). Form F12:
	## f is _speed_factor's value, formed by _speed_walk in one walk of the
	## target's slots from the portion's substance (the slot's word, read
	## where the law reads it) and the same arrays, with the table's
	## density and phase columns; each call counts in speed_walks, through
	## a local added once.
	var cx := x / CellWorld.CHUNK
	var width := world.width
	var height := world.height
	var chunks_x := sleep.chunks_x
	var active := sleep.active
	var holds := _holds
	var count_a := world.count
	var mask_a := world.mask
	var own_a := world.owner
	var solv_a := world.solvent
	var amt_a := world.amount
	var sub_a := world.substance
	var dens := props.density_q
	var phase := props.phase
	var walks := 0
	for cy in range(sleep.chunks_y - 1, -1, -1):
		var c := cy * chunks_x + cx
		if active[c] == 0 or holds[c] == 0:
			continue
		fall_walks += 1
		var y1 := mini((cy + 1) * CellWorld.CHUNK, height)
		for y in range(y1 - 1, cy * CellWorld.CHUNK - 1, -1):
			var cell := y * width + x
			var held := count_a[cell]
			if held == 0 or mask_a[cell] == CellWorld.MASK_WALL:
				continue
			var below := cell + width if y + 1 < height else -1
			var base := cell * CellWorld.SLOTS
			for s in range(held):
				var i := base + s
				# In place: CellWorld.is_powder
				if own_a[i] != CellWorld.OWNER_POWDER or solv_a[i] != -1 or amt_a[i] <= 0:
					continue
				walks += 1
				var f := _speed_walk(count_a, mask_a, own_a, solv_a, amt_a, sub_a, dens, phase, sub_a[i], below)
				if f > 0:
					_advance(world, props, sleep, cell, s, below, f)
					if amt_a[i] == 0:
						world.compact(cell)
					break
	speed_walks += walks


func _roll_pair(world: CellWorld, props: CellProps, sleep: ChunkSleep, x0: int) -> void:
	## The diagonal phase of one pair unit, columns x0 and x0 + 1: rows bottom
	## up, the left column first within a row, a chunk row skipped whole
	## while both its chunks sleep. Each side's chunk that holds no powder
	## and no carry (rule W1, _holds 0) is passed by as a sleeping one is;
	## each chunk row walked (one side or both) counts in roll_walks. Each
	## origin cell (x, y), in one loop: a cell fed this substep (a portion
	## of it took the vertical phase's increment or arrived by a move) is
	## skipped whole: the carry grows once per substep, so a grain that fell
	## rolls only in a later substep. Else the first powder portion in slot
	## order (CellWorld.is_powder's three terms) with a positive f straight
	## down or, when the cell below blocks it (f 0 straight down, the bottom
	## row included), a positive f toward the partner column's cell one row
	## down feeds the cell's carry by the rule of _advance toward that
	## target and moves when the carry reaches POS_ONE; its cell-mates wait
	## for a later substep. The vertical phase found every portion of a cell
	## reaching this point blocked, so a positive f straight down here means
	## a roll earlier in this pair's walk vacated the cell below (or left
	## lighter powder there by a swap): the portion takes that straight-down
	## step in this phase instead of waiting for the next vertical phase
	## (amended 2026-11-02; passed over before, which dilated a landed packed
	## column into a lattice of one-row holes). The cell below is in the
	## pair's own column, so the unit still reads and writes only its two
	## columns. The cell is compacted when the portion left it entirely. The
	## world's arrays and the pass's flags are read through locals that are
	## the arrays themselves, as in _fall_column. Form F12: each f is
	## _speed_factor's value, formed by _speed_walk as in _fall_column, the
	## one toward the partner's cell only where the one straight down is 0;
	## each call counts in speed_walks, through a local added once.
	var left_cx := x0 / CellWorld.CHUNK
	var right_cx := (x0 + 1) / CellWorld.CHUNK
	var width := world.width
	var height := world.height
	var chunks_x := sleep.chunks_x
	var active := sleep.active
	var holds := _holds
	var fed := _fed
	var count_a := world.count
	var mask_a := world.mask
	var own_a := world.owner
	var solv_a := world.solvent
	var amt_a := world.amount
	var sub_a := world.substance
	var dens := props.density_q
	var phase := props.phase
	var walks := 0
	for cy in range(sleep.chunks_y - 1, -1, -1):
		var chunk_row := cy * chunks_x
		var left_awake := active[chunk_row + left_cx] == 1 and holds[chunk_row + left_cx] == 1
		var right_awake := active[chunk_row + right_cx] == 1 and holds[chunk_row + right_cx] == 1
		if not left_awake and not right_awake:
			continue
		roll_walks += 1
		var y1 := mini((cy + 1) * CellWorld.CHUNK, height)
		for y in range(y1 - 1, cy * CellWorld.CHUNK - 1, -1):
			for side in range(2):
				if (side == 0 and not left_awake) or (side == 1 and not right_awake):
					continue
				var x := x0 if side == 0 else x0 + 1
				var partner_x := x0 + 1 if side == 0 else x0
				var cell := y * width + x
				var held := count_a[cell]
				if held == 0 or mask_a[cell] == CellWorld.MASK_WALL or fed[cell] == 1:
					continue
				var below := -1
				var target := -1
				if y + 1 < height:
					below = cell + width
					target = (y + 1) * width + partner_x
				var base := cell * CellWorld.SLOTS
				for s in range(held):
					var i := base + s
					# In place: CellWorld.is_powder
					if own_a[i] != CellWorld.OWNER_POWDER or solv_a[i] != -1 or amt_a[i] <= 0:
						continue
					var dst := below
					var sub := sub_a[i]
					walks += 1
					var f := _speed_walk(count_a, mask_a, own_a, solv_a, amt_a, sub_a, dens, phase, sub, below)
					if f == 0:
						dst = target
						walks += 1
						f = _speed_walk(count_a, mask_a, own_a, solv_a, amt_a, sub_a, dens, phase, sub, target)
					if f > 0:
						_advance(world, props, sleep, cell, s, dst, f)
						if amt_a[i] == 0:
							world.compact(cell)
						break
	speed_walks += walks


func _advance(world: CellWorld, props: CellProps, sleep: ChunkSleep, cell: int, s: int,
		dst: int, f: int) -> void:
	## The carry rule for the cell's first portion with a positive f (FRAC)
	## toward dst, applied once per substep per cell (by the vertical phase
	## with the straight-down f, else by the diagonal phase with the
	## straight-down f where a roll has since freed the cell below, else with
	## the f toward this substep's partner):
	##   inc   = (f * POS_ONE) >> FRAC_SHIFT       2^20 * 2^16 -> 2^16, floor
	##   carry = fall_carry[cell] + inc            POS_ONE: cells of fall distance
	## The cell is fed (the diagonal phase adds nothing more to it this
	## substep) and, when the carry changed, marked for chunk sleeping (the
	## carry is state, P5); an f below 16 floors to inc 0 and changes nothing.
	## At carry >= POS_ONE the portion moves one cell by _move: the
	## destination inherits carry - POS_ONE, overwriting any carry of its own,
	## and is fed (a hand-off leaves the world and inherits nothing); the
	## origin's carry becomes 0 and its remaining portions wait for a later
	## substep. A refused move (no slot, nothing to swap) also
	## leaves the origin's carry 0: the portion is at rest this substep, as in
	## the float pass.
	_fed[cell] = 1
	var inc := (f * FixedMath.POS_ONE) >> FixedMath.FRAC_SHIFT
	if inc == 0:
		return
	var carry := world.fall_carry[cell] + inc
	world.fall_carry[cell] = carry
	sleep.mark_cell(cell)
	if carry < FixedMath.POS_ONE:
		return
	var moved := _move(world, props, sleep, cell, s, dst)
	world.fall_carry[cell] = 0
	if moved >= 0:
		world.fall_carry[dst] = carry - FixedMath.POS_ONE
		_fed[dst] = 1


static func _sinks(world: CellWorld, props: CellProps, sub: int, dst: int) -> bool:
	## The liquid rule's one predicate, read by _speed_factor and _move alike
	## (rulings R55 and R63: sinking needs density, and reads the liquid
	## alone): whether dst takes a powder of substance sub by hand-off. It
	## does when it holds liquid (carrier_amount, the liquid-phase
	## OWNER_LIQUID portions, at or above LIQ_MIN_Q: erosion's gate, R57)
	## and the powder is denser than that liquid:
	##   density_q[sub] > liquid_density(dst)                     FRAC against FRAC, strict
	## The handoff pass asks the same gate and the same measure whether a
	## liquid floats a powder, so a powder either sinks into a cell's liquid
	## or is light in it, never both. Sediment and bubbles are no liquid: a
	## cell of sediment with under LIQ_MIN_Q of liquid takes no hand-off
	## (its sediment rests or moves on first). A powder that does not sink
	## skips the liquid rule and dst is judged as any other cell.
	return (world.carrier_amount(dst, props) >= CellWorld.LIQ_MIN_Q
		and props.density_q[sub] > world.liquid_density(dst, props))


static func _speed_factor(world: CellWorld, props: CellProps, cur: int, s: int, dst: int) -> int:
	## FRAC: the fraction of full speed at which slot s of cur enters dst, 0
	## when dst blocks it, by 6.1's target rules in order: off the grid (dst
	## -1), a wall or body coverage at or above BODY_SOLID_Q blocks; liquid
	## the portion sinks into (a hand-off, _sinks: rulings R55, R63) or room above
	## 0 takes it at ONE; else the cell is full, of liquid no lighter than
	## the portion or of anything else, and the portion sinks only through
	## lighter powder:
	##   rho   = density_q[sub]                                   FRAC
	##   d_dst = room_taking_density(dst)                         FRAC, Σ (amount * density_q) >> 20
	##   f     = clamp(mul_div(rho - d_dst, ONE, rho), 0, ONE)    floor; formed only when d_dst < rho,
	##           so the operands are non-negative (D1)
	## 0 when d_dst >= rho (denser or as dense) or dst holds no powder
	## lighter than rho to swap with.
	if dst < 0 or world.mask[dst] == CellWorld.MASK_WALL:
		return 0
	if world.body_coverage(dst) >= BODY_SOLID_Q:
		return 0
	var sub := world.substance[cur * CellWorld.SLOTS + s]
	if _sinks(world, props, sub, dst) or world.room(dst) > 0:
		return FixedMath.FRAC_ONE
	var rho := props.density_q[sub]
	var d := world.room_taking_density(dst, props)
	if d >= rho or _lightest_powder_slot(world, props, dst, rho) < 0:
		return 0
	return clampi(FixedMath.mul_div(rho - d, FixedMath.FRAC_ONE, rho), 0, FixedMath.FRAC_ONE)


static func _speed_walk(count_a: PackedInt32Array, mask_a: PackedInt32Array, own_a: PackedInt32Array,
		solv_a: PackedInt32Array, amt_a: PackedInt64Array, sub_a: PackedInt32Array, dens: PackedInt64Array,
		phase: PackedInt32Array, sub: int, dst: int) -> int:
	## Form F12: _speed_factor's value for a powder portion of substance sub
	## toward dst (below 0 when off the grid), by one walk of dst's slots in
	## the place of the law's calls, each of which walks them again
	## (CellWorld.body_coverage, carrier_amount and carrier_mass through
	## _sinks and liquid_density, room, room_taking_density,
	## _lightest_powder_slot). The arrays are the world's count, mask, owner,
	## solvent, amount and substance and the table's density_q and phase,
	## handed in by the fall and the roll, which hold them in locals. The
	## walk sums what the law's rules read: the body-owned amounts whatever
	## their solvent word (body); the room-taking amounts (taken) and their
	## masses, each product floored a slot (mass); the carrier's amount and
	## its raw mass, over the room-taking liquid-owned slots of liquid-phase
	## substances (carrier, carrier_mass); and whether a powder-owned
	## room-taking slot with an amount holds a substance lighter than sub
	## (lighter: _lightest_powder_slot's answer is read only for being at or
	## above 0). One test, which passes a gas-owned or dissolved slot by,
	## stands for is_room_taking in the room and in the density and for the
	## solvent test of the carrier and of is_powder, whose owners are not
	## gas. Behind the walk the law's rules follow in the law's order: body
	## coverage at or above BODY_SOLID_Q, 0; a carrier at or above LIQ_MIN_Q
	## that sub is denser than, ONE (the quotient is formed behind that gate
	## alone, and LIQ_MIN_Q is above 0, so liquid_density's answer for a
	## cell with no carrier is never asked for); room above 0, ONE (max(0,
	## ONE - taken) > 0 is ONE - taken > 0, and a wall's room is the head's
	## test); else the full cell's rule. The walk reads every slot of dst,
	## and of the table the density of sub and of every room-taking slot's
	## substance, before the first rule, where the law reads each only
	## under the rule that asks for it: nothing is written, and every id a
	## slot holds is a row of the table, so no value depends on it.
	## powder_speed_walk_is_the_speed_factor holds the walk to the law value
	## for value; a change to a law function marked below is made in the
	## function and here.
	# In place: PowderPass._speed_factor
	if dst < 0 or mask_a[dst] == CellWorld.MASK_WALL:
		return 0
	var rho := dens[sub]
	var body := 0
	var taken := 0
	var mass := 0
	var carrier := 0
	var carrier_mass := 0
	var lighter := false
	var base := dst * CellWorld.SLOTS
	for t in range(count_a[dst]):
		var j := base + t
		var own := own_a[j]
		var a := amt_a[j]
		# In place: CellWorld.body_coverage
		if own >= CellWorld.OWNER_BODY_BASE:
			body += a
		# In place: CellWorld.room
		# In place: CellWorld.room_taking_density
		# In place: CellWorld.is_room_taking
		if own == CellWorld.OWNER_GAS or solv_a[j] != -1:
			continue
		taken += a
		var u := sub_a[j]
		var d := dens[u]
		# In place: CellWorld.mass_of
		mass += (a * d) >> FixedMath.FRAC_SHIFT
		# In place: CellWorld.carrier_amount
		# In place: CellWorld.carrier_mass
		if own == CellWorld.OWNER_LIQUID and phase[u] == SubstanceDef.Phase.LIQUID:
			carrier += a
			carrier_mass += a * d
		# In place: PowderPass._lightest_powder_slot
		# In place: CellWorld.is_powder
		if own == CellWorld.OWNER_POWDER and a > 0 and d < rho:
			lighter = true
	# In place: PowderPass._speed_factor
	if body >= BODY_SOLID_Q:
		return 0
	# In place: PowderPass._sinks
	# In place: CellWorld.liquid_density
	if carrier >= CellWorld.LIQ_MIN_Q and rho > carrier_mass / carrier:
		return FixedMath.FRAC_ONE
	# In place: CellWorld.room
	if FixedMath.FRAC_ONE - taken > 0:
		return FixedMath.FRAC_ONE
	# In place: PowderPass._speed_factor
	if mass >= rho or not lighter:
		return 0
	return clampi(FixedMath.mul_div(rho - mass, FixedMath.FRAC_ONE, rho), 0, FixedMath.FRAC_ONE)


func _move(world: CellWorld, props: CellProps, sleep: ChunkSleep, src: int, s: int,
		dst: int) -> int:
	## One step of slot s from src into dst, which _speed_factor accepted, in
	## the order of its rules: liquid the portion sinks into (_sinks) hands
	## off, whole, before room is considered; room before a swap. Liquid it
	## does not sink into counts for nothing here: the portion enters such a
	## cell's room as powder, min(m, room), or swaps with a lighter powder in
	## it (rulings R55, R63). A move that a cell cannot take (six slots and no
	## portion of the arriving substance) is refused before anything moves.
	## Returns dst * SLOTS + slot of the moved portion, HANDED_OFF when it
	## became a spawn request, or -1 when nothing moved.
	var i := src * CellWorld.SLOTS + s
	var sub := world.substance[i]
	var m := world.amount[i]
	if _sinks(world, props, sub, dst):
		_hand_off(world, props, src, i, dst)
		_mark(world, sleep, src, dst)
		return HANDED_OFF
	var r := world.room(dst)
	if r > 0:
		if not _can_take(world, dst, sub):
			return -1
		var taken := mini(m, r)
		if world.gas_quantity(dst) > 0:
			_push_gas_back(world, props, dst, src, _lost_capacity_fraction(r, taken))
		var entered := world.move_amount(src, s, dst, taken, props)
		_mark(world, sleep, src, dst)
		return dst * CellWorld.SLOTS + entered
	var lighter := _lightest_powder_slot(world, props, dst, props.density_q[sub])
	if lighter < 0:
		return -1
	var j := dst * CellWorld.SLOTS + lighter
	if not _can_take(world, dst, sub) or not _can_take(world, src, world.substance[j]):
		return -1
	_swap(world, props, src, i, dst, j, mini(m, world.amount[j]))
	_mark(world, sleep, src, dst)
	return dst * CellWorld.SLOTS + world.find_portion(dst, sub, CellWorld.OWNER_POWDER)


static func _hand_off(world: CellWorld, props: CellProps, src: int, i: int, dst: int) -> void:
	## The whole portion at slot index i of src becomes a sediment spawn
	## request in dst, carrying its R2 share of the source's energy by the
	## fine thermal mass:
	##   e = energy_share(src, thermal_mass_fine_of(m, sub))     ENERGY, floor
	## subtracted from src; the portion's amount becomes 0.
	var sub := world.substance[i]
	var m := world.amount[i]
	var e := world.energy_share(src, world.thermal_mass_fine_of(m, sub, props), props)
	world.spawn_requests.append({
		"cell": dst, "substance": sub, "kind": CellWorld.KIND_SEDIMENT, "amount": m, "energy": e,
	})
	world.amount[i] = 0
	world.energy[src] -= e


static func _swap(world: CellWorld, props: CellProps, src: int, i: int, dst: int, j: int,
		sw: int) -> void:
	## sw of the portion at slot index i of src and sw of the lighter portion
	## at slot index j of dst change cells, each with its R2 share of its
	## cell's energy from the state before the swap, by the fine thermal mass:
	##   e_down = energy_share(src, thermal_mass_fine_of(sw, sub_i))     ENERGY, floor
	##   e_up   = energy_share(dst, thermal_mass_fine_of(sw, sub_j))     ENERGY, floor
	## Both shares are formed before either side moves (R2: the cell's
	## thermal mass before the move); two move_amount calls in sequence would
	## take the second share from a cell already holding the first's energy
	## and thermalise the pair. dst is compacted when its lighter portion
	## left entirely; src is compacted by its caller.
	var sub := world.substance[i]
	var lighter_sub := world.substance[j]
	var e_down := world.energy_share(src, world.thermal_mass_fine_of(sw, sub, props), props)
	var e_up := world.energy_share(dst, world.thermal_mass_fine_of(sw, lighter_sub, props), props)
	world.amount[i] -= sw
	world.energy[src] -= e_down
	world.amount[j] -= sw
	world.energy[dst] -= e_up
	world.add_with_energy(dst, sub, sw, CellWorld.OWNER_POWDER, e_down)
	world.add_with_energy(src, lighter_sub, sw, CellWorld.OWNER_POWDER, e_up)
	if world.amount[j] == 0:
		world.compact(dst)


static func _can_take(world: CellWorld, cell: int, sub: int) -> bool:
	## Whether cell can take a powder portion of sub: it holds one already, or
	## it has a free slot. Checked before anything moves, so a refused move
	## has nothing to roll back.
	return (world.find_portion(cell, sub, CellWorld.OWNER_POWDER) >= 0
		or world.count[cell] < CellWorld.SLOTS)


static func _lost_capacity_fraction(room_before: int, taken: int) -> int:
	## FRAC: the fraction of its gas a cell gives up when a grain takes room
	## of it (ruling R23), 1 - C_after / C_before with C = max(room, R_MIN_Q),
	## so that the cell's pressure is unchanged:
	##   c_before = max(room_before, R_MIN_Q)
	##   c_after  = max(room_before - taken, R_MIN_Q)
	##   frac     = ONE - mul_div(c_after, ONE, c_before)     floor
	## That is taken / room while the room left is at least R_MIN_Q; a grain
	## that fills the cell leaves R_MIN_Q / C_before of the gas in the pore
	## instead of none, and a cell already under R_MIN_Q gives nothing.
	var c_before := maxi(room_before, CellWorld.R_MIN_Q)
	var c_after := maxi(room_before - taken, CellWorld.R_MIN_Q)
	return FixedMath.FRAC_ONE - FixedMath.mul_div(c_after, FixedMath.FRAC_ONE, c_before)


static func _push_gas_back(world: CellWorld, props: CellProps, dst: int, src: int,
		frac: int) -> void:
	## Gas in the entered cell moves to the vacated cell: of every gas portion
	##   q = (amount * frac) >> FRAC_SHIFT      2^20 * 2^20 -> 2^20, floor (R1: the remainder stays)
	## through move_amount, so its energy follows by thermal mass (R2); gas
	## the vacated cell cannot take stays and counts an overflow. frac is
	## below ONE, so no gas slot empties.
	if frac <= 0:
		return
	var n := world.count[dst]
	for t in range(n):
		var j := dst * CellWorld.SLOTS + t
		if world.owner[j] == CellWorld.OWNER_GAS:
			world.move_amount(dst, t, src, (world.amount[j] * frac) >> FixedMath.FRAC_SHIFT, props)


static func _lightest_powder_slot(world: CellWorld, props: CellProps, cell: int, rho: int) -> int:
	## Slot of the lightest powder portion of cell with density_q below rho,
	## the lowest slot among equals (P3); -1 when there is none.
	var best := -1
	var best_rho := rho
	var base := cell * CellWorld.SLOTS
	for t in range(world.count[cell]):
		var j := base + t
		if not world.is_powder(j):
			continue
		var d := props.density_q[world.substance[j]]
		if d < best_rho:
			best_rho = d
			best = t
	return best


func _mark(world: CellWorld, sleep: ChunkSleep, src: int, dst: int) -> void:
	## Both cells of a step changed: wake their chunks, flag them moved and
	## clear settled; the destination's chunk is flagged as holding powder
	## for the rest of the substep (rule W1).
	sleep.mark_cell(src)
	sleep.mark_cell(dst)
	_holds[sleep.chunk_of(dst)] = 1
	_moved[src] = 1
	_moved[dst] = 1
	world.settled[src] = 0
	world.settled[dst] = 0


func _rest(world: CellWorld, props: CellProps, sleep: ChunkSleep) -> void:
	## The rest rule at a substep's end, after every unit has finished: a
	## cell of an active chunk whose carry is not 0 and whose powder has no
	## exit at all (_has_exit: f 0 straight down and toward both diagonal
	## neighbours, whatever this substep's parity) holds powder at rest,
	## which carries nothing: its fall_carry becomes 0 and the cell is
	## marked. A grain whose only exit is the diagonal that is not this
	## substep's partner keeps its carry for the parity that pairs it. A
	## cell of a sleeping chunk is left alone: a non-zero carry was marked
	## when it was written, so its chunk is active; and no dead-end
	## remainder is left in a sleeping chunk by this pass, because a move's
	## destination lies within CHUNK cells of the last-tick change that woke
	## its origin's chunk (so its chunk is active this tick), and every moved
	## grain is in a changed chunk whose 8-neighbourhood is active next tick.
	## A chunk that holds no powder and no carry (rule W1, _holds 0) is
	## passed by as a sleeping one is: every carry in it is 0. Every
	## chunk walked counts in walked_chunks.
	for c in range(sleep.chunk_count):
		if sleep.active[c] == 0 or _holds[c] == 0:
			continue
		walked_chunks += 1
		var x0 := (c % sleep.chunks_x) * CellWorld.CHUNK
		var y0 := (c / sleep.chunks_x) * CellWorld.CHUNK
		var x1 := mini(x0 + CellWorld.CHUNK, world.width)
		var y1 := mini(y0 + CellWorld.CHUNK, world.height)
		for y in range(y0, y1):
			for x in range(x0, x1):
				var cell := y * world.width + x
				if world.fall_carry[cell] != 0 and not _has_exit(world, props, cell):
					world.fall_carry[cell] = 0
					sleep.mark_cell(cell)


static func _has_exit(world: CellWorld, props: CellProps, cell: int) -> bool:
	## Whether some powder portion of cell has a positive f toward one of its
	## three targets: the cell below, down-left or down-right (an off-grid
	## target counts as blocked). False on the bottom row and for a cell that
	## holds no powder.
	var y := world.cell_y(cell) + 1
	if y >= world.height:
		return false
	var x := world.cell_x(cell)
	var below := cell + world.width
	var left := below - 1 if x > 0 else -1
	var right := below + 1 if x + 1 < world.width else -1
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		if not world.is_powder(base + s):
			continue
		if (_speed_factor(world, props, cell, s, below) > 0
				or _speed_factor(world, props, cell, s, left) > 0
				or _speed_factor(world, props, cell, s, right) > 0):
			return true
	return false


func _settle(world: CellWorld, sleep: ChunkSleep) -> void:
	## At the tick's end every origin cell that holds powder which neither
	## left nor arrived in any substep is settled; _mark cleared the others.
	## A chunk that held no powder at the last substep's head and that no
	## grain entered since (rule W1, _holds 0) holds none, and is passed by
	## as a sleeping one is. Every chunk walked counts in settle_walks.
	for c in range(sleep.chunk_count):
		if sleep.active[c] == 0 or _holds[c] == 0:
			continue
		settle_walks += 1
		var x0 := (c % sleep.chunks_x) * CellWorld.CHUNK
		var y0 := (c / sleep.chunks_x) * CellWorld.CHUNK
		var x1 := mini(x0 + CellWorld.CHUNK, world.width)
		var y1 := mini(y0 + CellWorld.CHUNK, world.height)
		for y in range(y0, y1):
			for x in range(x0, x1):
				var cell := y * world.width + x
				if _moved[cell] == 0 and world.powder_amount(cell) > 0:
					world.settled[cell] = 1
