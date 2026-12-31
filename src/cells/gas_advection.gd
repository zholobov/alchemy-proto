class_name GasAdvection
extends RefCounted
## Buoyant advection in whole-cell exchanges over the integer CellWorld (gas
## design 4.4 and 9.1 as amended by the exact arithmetic design 2026-10-20:
## the column-parallel substeps of S1, the carry in POS_ONE accumulating the
## FRAC_ONE lift, the exchange in quanta with the remainder staying by R1,
## energy by the fine thermal mass by R2, no dust by R3, and the carries in
## the world state by P6). Every body here is integer-only: products stay in
## 64 bits, divisions have non-negative operands and floor (D1, D4), and
## each chain is written in its function's comment.
##
## A tick is RISE_SUBSTEPS substeps over a list of columns made once at the
## start of the run: from the refreshed field, every column holding a gas
## portion with a positive lift in an origin cell of a walked chunk (one
## active this tick, or marked this tick by an earlier pass). A
## parcel never leaves its column and an exchange changes only the two cells
## of one column, so a column off the list stays as it is through the tick
## and the list is exact; a uniform atmosphere lists nothing. Each substep
## treats every listed column as a work unit and walks it top-down, so a
## parcel that rose into the cell above is not processed again in the
## substep and a parcel below sees what came down. The carry is the cell's
## and grows once per substep, fed by the gas portion with the greatest
## lift (the lowest slot on a tie): the most buoyant gas rises first, so
## steam does not wait behind warm air (the Task 10 ruling of 2026-10-27);
## that portion exchanges one cell up when the carry reaches POS_ONE and its
## cell-mates wait for a later substep, so a cell moves at most one portion
## one cell per substep, ten per tick at full lift. The carry persists when
## another portion takes over the feeding, rise_carry_sub recording the
## feeder. A unit reads and writes only its own cells, so the order of
## units is free and reverse_units proves it. Origins are the free and pile
## cells of the chunks the pass walks: a chunk row is listed and walked when
## its chunk is active this tick or marked (changed) this tick, the marks
## read live during the substeps, so a parcel that crosses into a sleeping
## chunk mid-tick (the exchange marks it) is walked on from the next substep
## as an all-awake run walks it (the final review's ruling of 2026-11-01: a
## chunk marked this tick is one a sleeping-off run would visit, so visiting
## it can only agree; before it the parcel stalled there for the rest of the
## tick, exact only while a parcel crossed at most one chunk boundary per
## tick). Wall, closed and sky cells are never origins (a sky cell is a
## target, and entering it ends a parcel's motion), and a cell of a sleeping
## chunk may be a target. A pair whose permeability is 0 (a
## sealed pile on either side) gives no lift, so a parcel under or inside a
## sealed pile is at rest like one under a wall, and its chunk may sleep
## (the Task 9 ruling of 2026-10-27); so does a lift under LIFT_EPS_Q.
## Heavy gas sinks because the lighter gas beneath it rises through it:
## there is no downward walk.
##
## Rule W2 (pass_by_dead, the gas pass's switch handed on before every
## run): a segment is one column's cells within one chunk row, and it is
## live while a cell of it may feed an exchange (a feeding cell, or a cell
## an exchange changed or whose target it changed). A substep passes by a
## segment that the listing walked and that is not live, counting it in
## passed_segments: its origins hold no feeding slot and no carry, so
## walking them would write nothing. A segment the listing did not walk
## (one a mark woke during the tick) is never passed by.

## Substeps per tick: 100 cells per second over TICK_HZ 10, one cell per
## substep at full lift (gas design 4.4's RISE_SPEED).
const RISE_SUBSTEPS := 10
## FRAC: the lift below which a parcel is at rest, the same half-percent
## band the pressure law uses (GasField.PRESSURE_EPS_Q), a sleeping rule
## kept as integer quanta (design R5; the Task 10 ruling of 2026-10-27). A
## one-quantum temperature difference between neighbouring cells of air
## lifts by a few thousandths (833 for 1378 against 1379, 5098 in a levelled
## eighth-cell body); without the floor such a carry grew every substep,
## marking the chunk, and a levelled body never slept. Lifts at or above
## the band are unchanged: steam under ambient air lifts at 524_288, air
## warmer by seven energy quanta at 5834.
const LIFT_EPS_Q := GasField.PRESSURE_EPS_Q

## Tests only: the listed columns processed in descending order. The units
## share no writes, so the result must not change.
var reverse_units := false
## The number of columns the last run listed and walked, for tests and the
## probe.
var visited_columns := 0
## Rule W2: a substep passes by a column segment (one column's cells within
## one chunk row) that the listing walked and in which no cell is live, no
## cell able to feed an exchange; the gas pass writes it before every run.
## false walks every segment, as before the rule.
var pass_by_dead := true
## The listed segments of listed columns the last run's ten substeps passed
## by as not live (0 with pass_by_dead false); set to 0 at the head of
## every run.
var passed_segments := 0
## The origin cells the last run's listing put out before walking their
## slots: no cell above (row 0), or a cell above that rules a lift out for
## every slot alike (a wall or closed cell, a pair permeability of 0, no
## gas); set to 0 at the head of every run. A count of the listing's own
## text alone, for tests.
var unwalked_origins := 0
## Form F11: the origin cells whose feeding slot the last run's ten
## substeps found by the rise's own loop (_rise_column), each origin a
## substep stepped counted once, one with no feeding slot included; set to
## 0 at the head of every run, so a run that lists no column reads 0. A
## count of the rise's own text alone, for tests.
var rise_origins := 0

## The listed columns, sized once to the world's width (S5); _columns_n
## filled.
var _columns := PackedInt32Array()
var _columns_n := 0
## The parcel's substance as a one-entry list for CellWorld.can_take.
var _one := PackedInt32Array([0])
## The upper cell's gas mix read by _exchange: slot array index, substance
## and amount per gas portion in slot order, _mix_n filled; the amounts are
## overwritten with the shares that come down and _mix_energy holds their
## energy shares.
var _mix_slots := PackedInt32Array()
var _mix_subs := PackedInt32Array()
var _mix_amounts := PackedInt64Array()
var _mix_energy := PackedInt64Array()
var _mix_n := 0
## Rule W2's flags per column segment (one column's cells within one chunk
## row, index cy * width + x), sized width * chunks_y and cleared where each
## listing begins: _seg_listed, 1 where the listing walked the segment;
## _seg_live, 1 where a cell of it may feed an exchange this substep (a
## feeding cell, or a cell an exchange changed or whose target it changed).
## A listed segment with no live cell is passed by: each of its origins has
## no feeding slot and a carry of 0, so walking it would write nothing.
## Both are sized inside run alone (_list_columns): a caller of _advance or
## _live outside a run sizes them first.
var _seg_listed := PackedInt32Array()
var _seg_live := PackedInt32Array()


func run(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep) -> void:
	## One advection tick: the column list from the refreshed field, then
	## RISE_SUBSTEPS substeps, each walking every listed column top-down as a
	## work unit. The scratch is sized to the world once.
	passed_segments = 0
	unwalked_origins = 0
	rise_origins = 0
	_size_scratch(world.width)
	_list_columns(world, props, field, sleep)
	visited_columns = _columns_n
	for _k in range(RISE_SUBSTEPS):
		for u in range(_columns_n):
			_rise_column(world, props, field, sleep, _columns[(_columns_n - 1 - u) if reverse_units else u])


func _size_scratch(width: int) -> void:
	## Sizes the column list for the world's width and the mix tables for
	## the slots, once.
	if _columns.size() != width:
		_columns.resize(width)
	if _mix_slots.size() < CellWorld.SLOTS:
		_mix_slots.resize(CellWorld.SLOTS)
		_mix_subs.resize(CellWorld.SLOTS)
		_mix_amounts.resize(CellWorld.SLOTS)
		_mix_energy.resize(CellWorld.SLOTS)


func _list_columns(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep) -> void:
	## Lists, in ascending order, every column with an origin cell of a
	## walked chunk (active, or marked this tick by an earlier pass, whose
	## cells the gas pass's snapshot refreshed as well) holding a rising
	## portion: a gas slot of amount above 0 whose lift toward the cell above
	## (_lift's chain from the field's caches) is at or above LIFT_EPS_Q,
	## which is _feeding_slot's test of a slot (some slot lifts). An origin
	## without one is at rest and its carry is cleared here (_set_carry's
	## clearing: written and the cell marked only when the stored carry is
	## not already 0 for no substance), so a column off the list holds no
	## carry a substep would have cleared: the list is exact for the tick.
	## An origin whose cell above rules a lift out for every slot alike (none
	## on row 0, a wall or closed cell, a pair permeability of 0, no gas; the
	## tests _lift makes before its weight) is put out before its slots are
	## walked and counted in unwalked_origins. The chunk test, the origin
	## test (free or pile by the field's cached kind) and the clearing are
	## written in the loop, and the world's, the field's, the sleeper's and
	## the props' arrays are read and the carries written through locals
	## taken once a call, each the array itself. Rule W2's flags are sized
	## to the world here (width * chunks_y, again whenever that differs, so
	## a second world of another size is right) and cleared; a walked
	## segment is flagged listed, and live when an origin of it has a
	## feeding slot.
	_columns_n = 0
	var segs := world.width * sleep.chunks_y
	if _seg_listed.size() != segs:
		_seg_listed.resize(segs)
		_seg_live.resize(segs)
	_seg_listed.fill(0)
	_seg_live.fill(0)
	var width := world.width
	var height := world.height
	var chunks_x := sleep.chunks_x
	var active := sleep.active
	var changed := sleep.changed
	var kind := field.kind
	var perm := field.perm
	var density := field.density
	var tau := field.tau
	var count_a := world.count
	var own_a := world.owner
	var amt_a := world.amount
	var sub_a := world.substance
	var density_q := props.density_q
	var carry_a := world.rise_carry
	var carry_sub := world.rise_carry_sub
	for x in range(width):
		var listed := false
		var cx := x / CellWorld.CHUNK
		for cy in range(sleep.chunks_y):
			var chunk := cy * chunks_x + cx
			# In place: the chunk test (active or marked)
			if active[chunk] != 1 and changed[chunk] != 1:
				continue
			var seg := cy * width + x
			_seg_listed[seg] = 1
			var y1 := mini((cy + 1) * CellWorld.CHUNK, height)
			for y in range(cy * CellWorld.CHUNK, y1):
				var cell := y * width + x
				var k := kind[cell]
				# In place: the origin test (free or pile)
				if k != GasField.KIND_FREE and k != GasField.KIND_PILE:
					continue
				var feeds := false
				var u := cell - width
				# In place: GasAdvection._feeding_slot
				# In place: GasAdvection._lift
				if (y == 0 or kind[u] == GasField.KIND_WALL or kind[u] == GasField.KIND_CLOSED
						or mini(perm[cell], perm[u]) == 0 or density[u] <= 0):
					unwalked_origins += 1
				else:
					var d_u := density[u]
					var t := tau[cell]
					var base := cell * CellWorld.SLOTS
					# In place: GasAdvection._feeding_slot
					# In place: GasAdvection._lift
					for s in range(count_a[cell]):
						var i := base + s
						if own_a[i] != CellWorld.OWNER_GAS or amt_a[i] <= 0:
							continue
						var w := (density_q[sub_a[i]] * t) >> FixedMath.FRAC_SHIFT
						if w >= d_u:
							continue
						var f := clampi(FixedMath.mul_div(d_u - w, FixedMath.FRAC_ONE, d_u), 0, FixedMath.FRAC_ONE)
						if f >= LIFT_EPS_Q:
							feeds = true
							break
				if feeds:
					listed = true
					_seg_live[seg] = 1
					continue
				# In place: GasAdvection._set_carry
				if carry_a[cell] != 0 or carry_sub[cell] != -1:
					carry_a[cell] = 0
					carry_sub[cell] = -1
					sleep.mark_cell(cell)
		if listed:
			_columns[_columns_n] = x
			_columns_n += 1


func _rise_column(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, x: int) -> void:
	## One column unit of a substep: its origin cells (free or pile by the
	## field's cached kind) top-down, a chunk row skipped whole while its
	## chunk is neither active nor marked this tick (the marks read live: a
	## parcel that entered a sleeping chunk in an earlier substep, or earlier
	## in this call, marked it, so the walk goes on into it), each stepped
	## toward the cell above (none on row 0): the gas portion with the
	## greatest lift toward it, the first such slot on a tie, feeds the
	## cell's carry by the rule of _advance (with its lift by _lift) and
	## exchanges when the carry reaches POS_ONE; its cell-mates wait for a
	## later substep. A cell without a rising portion holds parcels at rest,
	## which carry nothing: its carry is cleared (_set_carry's clearing,
	## written in the loop). A feeding cell keeps its segment live for the
	## next substep (rule W2). The chunk test, the origin test and the step
	## of an origin are written in the loop. Form F11: the feeding slot is
	## found in the loop by _feeding_slot's and _lift's statements, with no
	## call: none on row 0 or when the cell above rules every lift out (a
	## wall or closed cell, a pair permeability of 0, no gas), else the first
	## gas slot of amount above 0 with the strictly greatest lift at or above
	## LIFT_EPS_Q; each origin stepped is counted in rise_origins (a local
	## added once a call). The sleeper's flags, the field's kinds,
	## permeabilities, density indices and tau, the world's slot columns,
	## the props' densities and the carries are read (the carries also
	## written) through locals taken once a call, each the array itself:
	## nothing a call makes replaces one (an exchange writes into the
	## world's and the field's arrays and resizes none), so a mark, a carry
	## or a slot an exchange writes is read live.
	## Rule W2 (pass_by_dead): a segment the listing walked whose live flag
	## is 0 is passed by and counted in passed_segments; a segment the
	## listing did not walk is never passed by. A segment walked has its
	## flag cleared first, and its cells set it again as they are processed
	## (_live, _advance).
	var cx := x / CellWorld.CHUNK
	var width := world.width
	var height := world.height
	var chunks_x := sleep.chunks_x
	var active := sleep.active
	var changed := sleep.changed
	var kind := field.kind
	var perm := field.perm
	var density := field.density
	var tau := field.tau
	var count_a := world.count
	var own_a := world.owner
	var amt_a := world.amount
	var sub_a := world.substance
	var density_q := props.density_q
	var carry_a := world.rise_carry
	var carry_sub := world.rise_carry_sub
	var origins := 0
	for cy in range(sleep.chunks_y):
		var chunk := cy * chunks_x + cx
		# In place: the chunk test (active or marked)
		if active[chunk] != 1 and changed[chunk] != 1:
			continue
		var seg := cy * width + x
		if pass_by_dead and _seg_listed[seg] == 1 and _seg_live[seg] == 0:
			passed_segments += 1
			continue
		_seg_live[seg] = 0
		var y1 := mini((cy + 1) * CellWorld.CHUNK, height)
		for y in range(cy * CellWorld.CHUNK, y1):
			var cell := y * width + x
			var k := kind[cell]
			# In place: the origin test (free or pile)
			if k != GasField.KIND_FREE and k != GasField.KIND_PILE:
				continue
			origins += 1
			var u := cell - width if y > 0 else -1
			var s := -1
			# In place: GasAdvection._feeding_slot
			# In place: GasAdvection._lift
			if not (y == 0 or kind[u] == GasField.KIND_WALL or kind[u] == GasField.KIND_CLOSED
					or mini(perm[cell], perm[u]) == 0 or density[u] <= 0):
				var d_u := density[u]
				var t := tau[cell]
				var best_f := 0
				var base := cell * CellWorld.SLOTS
				# In place: GasAdvection._feeding_slot
				# In place: GasAdvection._lift
				for slot in range(count_a[cell]):
					var i := base + slot
					if own_a[i] != CellWorld.OWNER_GAS or amt_a[i] <= 0:
						continue
					var wt := (density_q[sub_a[i]] * t) >> FixedMath.FRAC_SHIFT
					if wt >= d_u:
						continue
					var lf := clampi(FixedMath.mul_div(d_u - wt, FixedMath.FRAC_ONE, d_u), 0, FixedMath.FRAC_ONE)
					if lf >= LIFT_EPS_Q and lf > best_f:
						s = slot
						best_f = lf
			if s < 0:
				# In place: GasAdvection._set_carry
				if carry_a[cell] != 0 or carry_sub[cell] != -1:
					carry_a[cell] = 0
					carry_sub[cell] = -1
					sleep.mark_cell(cell)
				continue
			_live(world, cell)
			var f := _lift(props, field, cell, sub_a[cell * CellWorld.SLOTS + s], u)
			_advance(world, props, field, sleep, cell, s, u, f)
	rise_origins += origins


func _advance(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, cell: int, s: int,
		u: int, f: int) -> void:
	## The carry rule for the cell's feeding portion, slot s of substance
	## sub with lift f (FRAC) toward u, applied once per substep per cell.
	## The carry is the cell's whatever portion fed it last: a portion that
	## takes over the feeding continues it (the Task 10 ruling), and
	## rise_carry_sub records the feeder.
	##   inc   = (f * POS_ONE) >> FRAC_SHIFT       2^20 * 2^16 -> 2^16, floor
	##   carry = rise_carry[cell] + inc            POS_ONE: cells of rise
	## Below POS_ONE the carry is stored for sub (a positive lift with a
	## short carry keeps it); a lift is at least LIFT_EPS_Q, so inc is at
	## least 327. At POS_ONE the portion exchanges one cell up by _exchange
	## with the pair permeability min(perm[cell], perm[u]): the origin's
	## carry is cleared, carry - POS_ONE travels with the parcel to u,
	## overwriting any carry there, unless u is a sky cell, where the
	## parcel's motion ends and nothing is carried; a refused exchange or an
	## up of 0 also leaves the origin's carry 0 (the parcel is at rest this
	## substep). Both cells of an exchange are compacted (R3: the pass that
	## empties a slot drops it), refreshed in the field and marked, and the
	## cell below the origin is marked as well, its target having changed
	## (P5 in the sinking direction). A carry
	## write that changes the stored value marks the cell, because the carry
	## is state (P5): a chunk holding a growing carry stays awake. An
	## exchange that moved something makes live (rule W2) the segments of
	## the three cells whose feeding it may have changed: u and the origin,
	## whose contents changed (u also takes the carry handed on), and the
	## cell below the origin, whose target changed. The origin's flag
	## restates the one _rise_column set before calling here (the only
	## caller), kept so the three writes of an exchange stand together.
	var i := cell * CellWorld.SLOTS + s
	var sub := world.substance[i]
	var carry := world.rise_carry[cell] + ((f * FixedMath.POS_ONE) >> FixedMath.FRAC_SHIFT)
	if carry < FixedMath.POS_ONE:
		_set_carry(world, sleep, cell, sub, carry)
		return
	var up := _exchange(world, props, cell, u, s, mini(field.perm[cell], field.perm[u]))
	_set_carry(world, sleep, cell, -1, 0)
	if up <= 0:
		return
	_live(world, u)
	_live(world, cell)
	if cell + world.width < world.cell_count:
		_live(world, cell + world.width)
	world.compact(cell)
	world.compact(u)
	field.refresh_cell(world, props, cell)
	field.refresh_cell(world, props, u)
	sleep.mark_cell(cell)
	sleep.mark_cell(u)
	# The cell below the origin now sees what came down as its target, so
	# its lift may have appeared this substep; marking it keeps P5 in the
	# sinking direction (a front sinking ten rows a tick can cross into a
	# chunk neither active nor marked, which the rise's chunk test then
	# picks up live).
	if cell + world.width < world.cell_count:
		sleep.mark_cell(cell + world.width)
	if field.kind[u] != GasField.KIND_SKY:
		_set_carry(world, sleep, u, sub, carry - FixedMath.POS_ONE)


func _exchange(world: CellWorld, props: CellProps, cur: int, u: int, slot: int, perm_pair: int) -> int:
	## One exchange: up of the parcel at slot of cur goes up into u and the
	## same up of u's gas mix comes down into cur, so the pair's quantities
	## are unchanged up to the floors of R1. With q the parcel's live amount
	## and Q_u the live sum of u's gas portions (zero-amount slots, empty by
	## R3, are not part of the mix):
	##   up      = (min(q, Q_u) * perm_pair) >> FRAC_SHIFT     2^20 * 2^20 -> 2^20, floor
	##   share_m = (amount_m * up) / Q_u                        per portion of the mix, floor; the remainder stays in u (R1)
	##   e_up    = energy_share(cur, thermal_mass_fine_of(up, s))          ENERGY, floor (R2, the fine chain)
	##   e_m     = energy_share(u, thermal_mass_fine_of(share_m, sub_m))   ENERGY, floor, from u's state before the move
	## Refused, touching nothing, unless u can take the parcel's substance
	## and cur every substance of the mix: both slot checks run before
	## anything moves, so a refusal has nothing to roll back and the adds
	## below cannot fail; an up of 0 (a parcel or mix too small for a
	## positive permeability; a sealed pair never reaches the exchange, its
	## lift being 0) is refused the same way. Every energy
	## share is formed from the state before either side moves (R2 takes the
	## cell's thermal mass before the move), then the parcel and the shares
	## are removed and added with those energies; a share of 0 moves nothing.
	## The mix is read into the member tables, not fresh arrays (S5).
	## Returns what went up, or 0 when refused.
	var i := cur * CellWorld.SLOTS + slot
	var s := world.substance[i]
	_one[0] = s
	if not world.can_take(u, _one, CellWorld.OWNER_GAS):
		return 0
	_mix_n = 0
	var base_u := u * CellWorld.SLOTS
	var q_u := 0
	for t in range(world.count[u]):
		var j := base_u + t
		if world.owner[j] == CellWorld.OWNER_GAS and world.amount[j] > 0:
			_mix_slots[_mix_n] = j
			_mix_subs[_mix_n] = world.substance[j]
			_mix_amounts[_mix_n] = world.amount[j]
			q_u += world.amount[j]
			_mix_n += 1
	if q_u <= 0 or not world.can_take(cur, _mix_subs, CellWorld.OWNER_GAS, _mix_n):
		return 0
	var up := (mini(world.amount[i], q_u) * perm_pair) >> FixedMath.FRAC_SHIFT
	if up <= 0:
		return 0
	var e_up := world.energy_share(cur, world.thermal_mass_fine_of(up, s, props), props)
	var e_down := 0
	for m in range(_mix_n):
		var share := (_mix_amounts[m] * up) / q_u
		_mix_amounts[m] = share
		_mix_energy[m] = world.energy_share(u, world.thermal_mass_fine_of(share, _mix_subs[m], props), props)
		e_down += _mix_energy[m]
	world.amount[i] -= up
	world.energy[cur] -= e_up
	for m in range(_mix_n):
		world.amount[_mix_slots[m]] -= _mix_amounts[m]
	world.energy[u] -= e_down
	for m in range(_mix_n):
		if _mix_amounts[m] > 0:
			world.add_with_energy(cur, _mix_subs[m], _mix_amounts[m], CellWorld.OWNER_GAS, _mix_energy[m])
	world.add_with_energy(u, s, up, CellWorld.OWNER_GAS, e_up)
	return up


static func _feeding_slot(world: CellWorld, props: CellProps, field: GasField, cell: int, u: int) -> int:
	## Slot of the gas portion of cell with the greatest lift toward u, the
	## lowest slot on a tie; -1 when no portion lifts (a lift under
	## LIFT_EPS_Q is 0; a zero-amount slot is empty, R3). The most buoyant
	## gas feeds the carry and rises first (the Task 10 ruling). What _lift
	## rules out for every slot alike (no cell above, a wall or closed cell
	## above, a pair permeability of 0, no gas above) is asked once, before
	## the slots are walked: -1, as the walk would give.
	var best := -1
	var best_f := 0
	if u < 0:
		return -1
	var ku := field.kind[u]
	# In place: GasAdvection._lift
	if ku == GasField.KIND_WALL or ku == GasField.KIND_CLOSED or mini(field.perm[cell], field.perm[u]) == 0 or field.density[u] <= 0:
		return -1
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] != CellWorld.OWNER_GAS or world.amount[i] <= 0:
			continue
		var f := _lift(props, field, cell, world.substance[i], u)
		if f > best_f:
			best = s
			best_f = f
	return best


static func _lift(props: CellProps, field: GasField, cell: int, sub: int, u: int) -> int:
	## FRAC: the lift of a parcel of sub in cell toward u, from the field's
	## caches (gas design 4.4's f). 0 off the grid (u -1), toward a wall or
	## closed cell, when the pair permeability min(perm[cell], perm[u]) is 0
	## (a sealed pile on either side: the parcel is at rest before any carry
	## grows, the Task 9 ruling), or when u holds no gas (index 0); else the
	## parcel's weight at its cell's temperature against u's density index:
	##   w    = (density_q[sub] * tau[cell]) >> FRAC_SHIFT          2^20 * 2^20 -> 2^20, floor
	##   f    = clamp(mul_div(d_u - w, FRAC_ONE, d_u), 0, FRAC_ONE)  floor; formed only when w < d_u,
	##          so the operands are non-negative (D1); 0 when w >= d_u
	##   lift = f when f >= LIFT_EPS_Q, else 0                       the rest floor (the Task 10 ruling)
	## Full lift is the limit of a weightless parcel and no gas with mass
	## reaches it.
	if u < 0:
		return 0
	var k := field.kind[u]
	if k == GasField.KIND_WALL or k == GasField.KIND_CLOSED:
		return 0
	if mini(field.perm[cell], field.perm[u]) == 0:
		return 0
	var d_u := field.density[u]
	if d_u <= 0:
		return 0
	var w := (props.density_q[sub] * field.tau[cell]) >> FixedMath.FRAC_SHIFT
	if w >= d_u:
		return 0
	var f := clampi(FixedMath.mul_div(d_u - w, FixedMath.FRAC_ONE, d_u), 0, FixedMath.FRAC_ONE)
	return f if f >= LIFT_EPS_Q else 0


func _live(world: CellWorld, cell: int) -> void:
	## Rule W2: flags the segment of the cell live, so that the substeps walk
	## it from the next on (or later in this one, when it is below):
	##   seg = (y / CHUNK) * width + x     y = cell / width, x = cell % width, floors
	_seg_live[(cell / world.width / CellWorld.CHUNK) * world.width + cell % world.width] = 1


static func _set_carry(world: CellWorld, sleep: ChunkSleep, cell: int, sub: int, carry: int) -> void:
	## Stores carry for sub at the cell (no substance when the carry is 0,
	## so a cell at rest reads -1 and 0) and marks the cell when the stored
	## value changed: the carry is state (P5).
	if carry == 0:
		sub = -1
	if world.rise_carry[cell] == carry and world.rise_carry_sub[cell] == sub:
		return
	world.rise_carry[cell] = carry
	world.rise_carry_sub[cell] = sub
	sleep.mark_cell(cell)
