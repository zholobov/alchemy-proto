class_name GasPooling
extends RefCounted
## Levels every body of free cells to one pressure in a single step over the
## integer CellWorld and GasField (gas design 4.2 and 9.1 rule 2 as amended by
## the exact arithmetic design: R1's pool rule, R2 for energy, R3 no dust).
## A body is levelled only when some cell is out of band, more than
## (PRESSURE_EPS_Q * C) >> 20 from its target (p * C) >> 20 either way; then
## every cell with a non-zero delta takes part: cells above the body pressure
## pour their surplus into a pool that keeps their composition and their
## energy by thermal mass, and cells below it draw floored shares from the
## pool in ascending cell order. A sealed body's pool returns what it still
## holds, matter and energy, to the lowest-index surplus cell; a body touching
## the sky levels to pressure FRAC_ONE: what the pool cannot cover enters as
## ambient air, a surplus beyond the deficits is pushed into the sky-adjacent
## cells, whose own mix leaves through the sky, and the pool's remainder is
## booked as left; both flows go to a GasLedger. The pool is a transient cell
## for R2: its thermal mass is the sum of thermal_mass_fine_of over what it
## holds (the fine 2^30 chain that energy transport uses, so a share of air
## above three quanta carries its energy), recomputed before each give, and
## a delivery carries mul_div(pool energy, fine thermal mass delivered, pool
## fine thermal mass). Every body here is integer-only:
## products stay in 64 bits, divisions have non-negative operands and floor
## (D1, D4). The scratch arrays are members reused across runs, each with a
## fill count and grown only upward, and no Dictionary is read or iterated.
## The classification fills the two side lists in the walk that forms the
## deltas (_classify_and_collect). Two walks carry the statements of the
## laws they apply in their own loops, read and written through locals
## taken once, each place marked "In place": the surplus removal
## (_remove_surplus) and the distribution with its delivery (_distribute,
## _deliver_fast). The functions whose statements they repeat stand as they
## were for the exits and the return of the remainder, and a change to one
## of them is a change to its copies.

## Quantity above the target (p * C) >> 20 per cell, written for the body
## being pooled; negative below it.
var _delta := PackedInt64Array()
## Cells of the body with a positive delta, ascending; _surplus_n filled.
var _surplus := PackedInt32Array()
var _surplus_n := 0
## Cells of the body with a negative delta, ascending; the eligible ones once
## the slot check has run; _deficit_n filled.
var _deficit := PackedInt32Array()
var _deficit_n := 0
## Sky-adjacent cells of the body, ascending; _exits_n filled.
var _exits := PackedInt32Array()
var _exits_n := 0
## Substance ids the pool may carry: the surplus cells' gases, plus air for a
## body touching the sky; _pool_n filled.
var _pool_subs := PackedInt32Array()
var _pool_n := 0
## Pool quantity per entry of _pool_subs, FRAC, the first _pool_n meaningful.
var _pool_amount := PackedInt64Array()
## ENERGY: what the surplus cells' shares carried into the pool, less what
## the deliveries took out.
var _pool_energy := 0
## The calls of _deliver_fast the last run's distributions made, one for
## each eligible deficit cell of each body that reached its distribution;
## set to 0 at the head of every run.
var fast_deliveries := 0


func run(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, ledger: GasLedger) -> void:
	## Pools every body that holds a cell of an active chunk, each on its own,
	## in body order, from the field's cached quantities and capacities (the
	## caller refreshes them first). A sky body is pinned at FRAC_ONE and
	## needs only the active check, which stops at the first active cell; a
	## sealed body's pressure and active flag come from one pass over its
	## segment. Every cell whose quantity or energy changed is touched and
	## marked (the Task 10 ruling of 2026-10-27: a trace delivered into a
	## sleeping chunk wakes it, so advection walks it and sleeping stays
	## exact, P5; the band of _classify_and_collect remains the trigger, so
	## a levelled body is quiet the tick after); every cell given from is
	## compacted. fast_deliveries is set to 0 first.
	fast_deliveries = 0
	if _delta.size() != world.cell_count:
		_delta.resize(world.cell_count)
	for b in range(field.body_count):
		var start := field.body_start[b]
		var stop := start + field.body_size[b]
		if field.body_touches_sky[b] == 1:
			if _holds_active(field, sleep, start, stop):
				_pool_body(world, props, field, sleep, ledger, start, stop, FixedMath.FRAC_ONE, true)
		else:
			var p := _sealed_pressure_if_active(field, sleep, start, stop)
			if p >= 0:
				_pool_body(world, props, field, sleep, ledger, start, stop, p, false)


func _holds_active(field: GasField, sleep: ChunkSleep, start: int, stop: int) -> bool:
	## Whether a cell of the segment lies in an active chunk.
	for k in range(start, stop):
		if sleep.is_active(field.body_cells[k]):
			return true
	return false


func _sealed_pressure_if_active(field: GasField, sleep: ChunkSleep, start: int, stop: int) -> int:
	## Step 1 for a sealed body in one pass: its pressure, FRAC, when a cell
	## of it lies in an active chunk, else -1:
	##   p = mul_div(Σ Q, FRAC_ONE, Σ C)   floor
	## The product Σ Q * FRAC_ONE stays in 64 bits while the body holds fewer
	## than 2^43 quanta of gas (eight million cells of gas), far beyond any
	## state the pressure law produces; Σ C is positive (GasField.pressure).
	var sum_q := 0
	var sum_c := 0
	var active := false
	for k in range(start, stop):
		var cell := field.body_cells[k]
		sum_q += field.quantity[cell]
		sum_c += field.capacity[cell]
		if not active and sleep.is_active(cell):
			active = true
	return FixedMath.mul_div(sum_q, FixedMath.FRAC_ONE, sum_c) if active else -1


func _pool_body(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, ledger: GasLedger,
		start: int, stop: int, p: int, sky: bool) -> void:
	## The body algorithm over the segment [start, stop) of field.body_cells
	## at the body pressure p (FRAC_ONE for a sky body). Nothing happens
	## unless a cell is out of band; then every cell with a non-zero delta
	## takes part. A sealed body without a surplus cell, or without an
	## eligible deficit cell, is left as it is: no removal, no mark, and in
	## the first case no slot check either, so a settled body full of matter
	## does not report an overflow every tick. A sky body goes on whenever
	## either side is there. A sealed body ends by returning the pool's
	## remainder to the lowest-index surplus cell; a sky body by pushing it
	## out through the exits and booking what is left.
	if not _classify_and_collect(field, start, stop, p):
		return
	if not sky and _surplus_n == 0:
		return
	_collect_pool_subs(world, props.air_id if sky else 0)
	var deficit_sum := _drop_ineligible(world)
	if not sky and _deficit_n == 0:
		return
	var moved := _remove_surplus(world, props, field, sleep)
	_distribute(world, props, field, sleep, ledger, sky, moved, deficit_sum)
	if sky:
		_exit_leftover(world, props, field, sleep, ledger, start, stop)
	else:
		_return_remainder(world, props, field, sleep)


func _classify_and_collect(field: GasField, start: int, stop: int, p: int) -> bool:
	## Step 1 and the trigger per cell, from the cached Q and C, and step 2's
	## cell lists, in one walk of the body:
	##   target = (p * C) >> FRAC_SHIFT     2^20 * 2^20 -> 2^20, floor
	##   delta  = Q - target
	##   band   = (PRESSURE_EPS_Q * C) >> FRAC_SHIFT
	## Returns whether a cell is out of band, |delta| > band; a body with
	## every cell inside the band is left alone, so this one arithmetic pass
	## is all a settled body costs. p * C stays in 64 bits for p and C each
	## below 2^31 (the range table's 2048 cells of gas). The lists,
	## ascending: the surplus cells, delta above 0, and the deficit cells,
	## delta below 0, before the slot check; there is no floor on taking
	## part (R3: no MOVE_EPS). They are grown to the segment's size once
	## and filled by count, for every body: they are the pass's scratch,
	## read only behind a body that triggered and filled anew for the next
	## body, so filling them for a body that does not trigger moves no
	## result. The field's arrays, the deltas and the two lists are read
	## and written through locals taken once, behind the two resizes.
	var size := stop - start
	if _surplus.size() < size:
		_surplus.resize(size)
	if _deficit.size() < size:
		_deficit.resize(size)
	var cells := field.body_cells
	var cap_a := field.capacity
	var q_a := field.quantity
	var delta_a := _delta
	var surplus := _surplus
	var deficit := _deficit
	var sn := 0
	var dn := 0
	var triggered := false
	for k in range(start, stop):
		var cell := cells[k]
		var c := cap_a[cell]
		var d := q_a[cell] - ((p * c) >> FixedMath.FRAC_SHIFT)
		delta_a[cell] = d
		if absi(d) > (GasField.PRESSURE_EPS_Q * c) >> FixedMath.FRAC_SHIFT:
			triggered = true
		if d > 0:
			surplus[sn] = cell
			sn += 1
		elif d < 0:
			deficit[dn] = cell
			dn += 1
	_surplus_n = sn
	_deficit_n = dn
	return triggered


func _pool_index(sub: int) -> int:
	## Entry of sub among the first _pool_n pool substances, or -1.
	for k in range(_pool_n):
		if _pool_subs[k] == sub:
			return k
	return -1


func _pool_add_sub(sub: int) -> void:
	## Appends sub to the pool substances, growing the list when it is full.
	if _pool_n == _pool_subs.size():
		_pool_subs.resize(_pool_n + CellWorld.SLOTS)
	_pool_subs[_pool_n] = sub
	_pool_n += 1


func _collect_pool_subs(world: CellWorld, air: int) -> void:
	## The pool's substance set: every gas of the surplus cells, once each,
	## plus air when its id is given (a body touching the sky).
	_pool_n = 0
	for k in range(_surplus_n):
		var cell := _surplus[k]
		var base := cell * CellWorld.SLOTS
		for s in range(world.count[cell]):
			var i := base + s
			if world.owner[i] == CellWorld.OWNER_GAS and _pool_index(world.substance[i]) < 0:
				_pool_add_sub(world.substance[i])
	if air > 0 and _pool_index(air) < 0:
		_pool_add_sub(air)


func _drop_ineligible(world: CellWorld) -> int:
	## Step 2's slot check: keeps the deficit cells that can take every pool
	## substance, counting each other one as an overflow. Returns D, the sum
	## of the eligible deficits, FRAC.
	var kept := 0
	var deficit_sum := 0
	for k in range(_deficit_n):
		var cell := _deficit[k]
		if world.can_take(cell, _pool_subs, CellWorld.OWNER_GAS, _pool_n):
			_deficit[kept] = cell
			kept += 1
			deficit_sum -= _delta[cell]
		else:
			world.overflow_count += 1
	_deficit_n = kept
	return deficit_sum


func _remove_surplus(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep) -> int:
	## Step 4: every surplus cell gives its delta out of its cached quantity
	## Q, taken from each gas portion in slot order (R1: the floor's
	## remainder stays, so the cell keeps up to a quantum per portion):
	##   share = mul_div(amount_i, delta, Q)                      FRAC, floor
	##   s     = thermal_mass_fine_of(share, sub)                 FINE (2^30)
	##   e     = energy_share(cell, s)                            ENERGY, R2, from the cell as it then is
	## and the share with e goes into the pool, the cell's amount and energy
	## reduced before its next portion is read (the same sequence as
	## CellWorld.move_amount per portion). A cell that gave is compacted,
	## touched and marked. Returns what left the cells, FRAC. amount_i *
	## delta stays in 64 bits for both below 2^31.
	## The laws' statements stand in the loop, the world's, the props', the
	## field's and the pool's arrays read and written through locals taken
	## once: the share's fine thermal mass; the energy share, the cell's
	## fine thermal mass formed afresh for every share from the amounts as
	## they then stand (the shares before it already taken out), the wall's
	## material counted for a wall cell; the pool's entry of the substance
	## (the amounts' last entry for a substance the pool does not list, as
	## index -1 reads); the compaction of a cell that holds no dissolved
	## portion, which has no solvent link to re-point (the slots of an
	## amount other than 0 moved down in their order and, when one was
	## dropped, every slot behind them cleared and the count written),
	## CellWorld.compact itself for a cell that holds one; and the note of
	## the change.
	if _pool_amount.size() < _pool_n:
		_pool_amount.resize(_pool_n)
	for k in range(_pool_n):
		_pool_amount[k] = 0
	_pool_energy = 0
	var moved := 0
	var count_a := world.count
	var own_a := world.owner
	var amt_a := world.amount
	var sub_a := world.substance
	var solv_a := world.solvent
	var energy_a := world.energy
	var mask_a := world.mask
	var dq := props.density_q
	var hc := props.heat_capacity_q
	var q_a := field.quantity
	var pool_subs := _pool_subs
	var pool_amount := _pool_amount
	var pool_n := _pool_n
	for k in range(_surplus_n):
		var cell := _surplus[k]
		var delta := _delta[cell]
		var q := q_a[cell]
		var base := cell * CellWorld.SLOTS
		var given := 0
		var held := count_a[cell]
		for s in range(held):
			var i := base + s
			if own_a[i] != CellWorld.OWNER_GAS:
				continue
			var share := amt_a[i] * delta / q
			if share <= 0:
				continue
			var sub := sub_a[i]
			# In place: CellWorld.thermal_mass_fine_of
			var product := dq[sub] * hc[sub]
			var s_moved := (share * (product >> CellWorld.FINE_SHIFT)
				+ ((share * (product & CellWorld.FINE_MASK)) >> CellWorld.FINE_SHIFT))
			# In place: CellWorld.energy_share
			# In place: CellWorld.thermal_mass_fine
			# In place: CellWorld.thermal_mass_fine_of
			var c := 0
			for t in range(held):
				var jt := base + t
				var pt := dq[sub_a[jt]] * hc[sub_a[jt]]
				c += (amt_a[jt] * (pt >> CellWorld.FINE_SHIFT)
					+ ((amt_a[jt] * (pt & CellWorld.FINE_MASK)) >> CellWorld.FINE_SHIFT))
			if mask_a[cell] == CellWorld.MASK_WALL:
				var pw := dq[world.wall_substance[cell]] * hc[world.wall_substance[cell]]
				c += (FixedMath.FRAC_ONE * (pw >> CellWorld.FINE_SHIFT)
					+ ((FixedMath.FRAC_ONE * (pw & CellWorld.FINE_MASK)) >> CellWorld.FINE_SHIFT))
			var e := 0
			if c != 0:
				e = energy_a[cell] if s_moved >= c else FixedMath.mul_div_wide(energy_a[cell], s_moved, c)
			amt_a[i] -= share
			energy_a[cell] -= e
			# In place: GasPooling._pool_index
			var at := 0
			while at < pool_n and pool_subs[at] != sub:
				at += 1
			pool_amount[at if at < pool_n else -1] += share
			_pool_energy += e
			given += share
		if given > 0:
			var plain := true
			for t in range(held):
				if solv_a[base + t] != -1:
					plain = false
					break
			if plain:
				# In place: CellWorld.compact
				var to := 0
				for t in range(held):
					var it := base + t
					if amt_a[it] == 0:
						continue
					if to != t:
						sub_a[base + to] = sub_a[it]
						amt_a[base + to] = amt_a[it]
						own_a[base + to] = own_a[it]
					to += 1
				if to != held:
					for t in range(to, CellWorld.SLOTS):
						var it := base + t
						sub_a[it] = 0
						amt_a[it] = 0
						own_a[it] = CellWorld.OWNER_NONE
						solv_a[it] = -1
					count_a[cell] = to
			else:
				world.compact(cell)
			# In place: GasPooling._note_change
			field.touch(cell)
			sleep.mark_cell(cell)
			moved += given
	return moved


func _pool_thermal_mass(world: CellWorld, props: CellProps) -> int:
	## FINE (2^30): the pool's thermal mass as a cell's is formed for energy
	## transport, the sum of thermal_mass_fine_of over what it holds (each
	## substance's product floored, then summed).
	var mass := 0
	for k in range(_pool_n):
		mass += world.thermal_mass_fine_of(_pool_amount[k], _pool_subs[k], props)
	return mass


func _pool_energy_share(s_moved: int, c_pool: int) -> int:
	## R2 for the pool, ENERGY: the energy that thermal mass s_moved leaving
	## the pool carries, given the pool's thermal mass c_pool before the
	## give: 0 when c_pool is 0 (a pool with no thermal mass delivers no
	## energy), all of the pool's energy when s_moved >= c_pool, else
	## mul_div(pool energy, s_moved, c_pool), floor, the remainder staying in
	## the pool.
	if c_pool == 0:
		return 0
	if s_moved >= c_pool:
		return _pool_energy
	return FixedMath.mul_div(_pool_energy, s_moved, c_pool)


func _flush_share(world: CellWorld, props: CellProps, s_moved: int) -> int:
	## ENERGY: the pool's energy share for a substance leaving it whole at the
	## end of the body, the pool's thermal mass read as it then is: as
	## _pool_energy_share, except that a pool whose thermal mass is 0 gives
	## all its energy with the matter, because the pool holds nothing
	## between ticks and what its matter could not carry must go with it.
	var c := _pool_thermal_mass(world, props)
	if s_moved >= c:
		return _pool_energy
	return FixedMath.mul_div(_pool_energy, s_moved, c)


func _pool_total() -> int:
	## FRAC: quantity the pool still holds.
	var total := 0
	for k in range(_pool_n):
		total += _pool_amount[k]
	return total


func _distribute(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, ledger: GasLedger,
		sky: bool, moved: int, deficit_sum: int) -> void:
	## Step 5 over the eligible deficit cells in ascending order. A sealed
	## body gives cell i
	##   give = mul_div(deficit_i, moved, D)   FRAC, floor
	## of the pool mix, no cell taking the rest (R1: the pool's remainder
	## returns to the lowest-index giver afterwards); the floors of p and of
	## the targets leave moved at or above D, so a cell may land a few quanta
	## over its target. A sky body gives min(deficit_i, pool left), then the
	## rest of the deficit after what the pool delivered as ambient air
	## through add_with_energy with
	##   e = ambient_energy_of(rest, air)   ENERGY, the fine proportion of a full cell's creation energy
	## recorded as entered, so the cell lands on its target exactly.
	## deficit_i * moved stays in 64 bits while the body moves fewer than 2^32
	## quanta (4096 cells of gas) against a deficit below 2^31.
	## The pool's mix is delivered by _deliver_fast; what the pool still
	## holds is summed in the loop, behind every delivery, from the pool's
	## amounts through a local taken once, and the note of the change stands
	## in the loop.
	var pool_left := moved
	var air := props.air_id
	var pool_amount := _pool_amount
	var pool_n := _pool_n
	for k in range(_deficit_n):
		var cell := _deficit[k]
		var deficit := -_delta[cell]
		var give := mini(deficit, pool_left) if sky else FixedMath.mul_div(deficit, moved, deficit_sum)
		var received := _deliver_fast(world, props, cell, give, pool_left)
		# In place: GasPooling._pool_total
		pool_left = 0
		for t in range(pool_n):
			pool_left += pool_amount[t]
		if sky and air > 0 and deficit > received:
			var rest := deficit - received
			var e := world.ambient_energy_of(rest, air, props)
			if world.add_with_energy(cell, air, rest, CellWorld.OWNER_GAS, e) >= 0:
				ledger.add_entered(air, rest, e)
				received += rest
		# In place: GasPooling._note_change
		if received > 0:
			field.touch(cell)
			sleep.mark_cell(cell)


func _deliver_fast(world: CellWorld, props: CellProps, cell: int, give: int, pool_left: int) -> int:
	## _deliver for the distribution, counted in fast_deliveries: the same
	## statements in the same order, with the pool's fine thermal mass, the
	## fine thermal mass of what is delivered and the adding of a portion
	## (the search for the cell's portion of the key substance, OWNER_GAS,
	## not dissolved; then the amount raised, or the add refused and
	## counted as an overflow when the cell holds SLOTS slots, or a new
	## slot written and the count raised) standing in its two loops, the
	## props', the pool's and the world's arrays read and written through
	## locals taken once. The energy share is _pool_energy_share's, as
	## there. Returns what the cell received, FRAC.
	fast_deliveries += 1
	# In place: GasPooling._deliver
	if give <= 0 or pool_left <= 0:
		return 0
	give = mini(give, pool_left)
	var dq := props.density_q
	var hc := props.heat_capacity_q
	var pool_amount := _pool_amount
	var pool_subs := _pool_subs
	# In place: GasPooling._pool_thermal_mass
	# In place: CellWorld.thermal_mass_fine_of
	var c_pool := 0
	for k in range(_pool_n):
		var pk := dq[pool_subs[k]] * hc[pool_subs[k]]
		var ak := pool_amount[k]
		c_pool += ak * (pk >> CellWorld.FINE_SHIFT) + ((ak * (pk & CellWorld.FINE_MASK)) >> CellWorld.FINE_SHIFT)
	var received := 0
	var s_given := 0
	var count_a := world.count
	var sub_a := world.substance
	var own_a := world.owner
	var solv_a := world.solvent
	var amt_a := world.amount
	var base := cell * CellWorld.SLOTS
	for k in range(_pool_n):
		var held := pool_amount[k]
		if held <= 0:
			continue
		var q := give * held / pool_left
		if q <= 0:
			continue
		var sub := pool_subs[k]
		# In place: CellWorld.add_portion
		# In place: CellWorld.find_portion
		var n := count_a[cell]
		var s := 0
		while s < n and not (sub_a[base + s] == sub and own_a[base + s] == CellWorld.OWNER_GAS
				and solv_a[base + s] == -1):
			s += 1
		if s < n:
			amt_a[base + s] += q
		elif n >= CellWorld.SLOTS:
			world.overflow_count += 1
			continue
		else:
			sub_a[base + n] = sub
			amt_a[base + n] = q
			own_a[base + n] = CellWorld.OWNER_GAS
			solv_a[base + n] = -1
			count_a[cell] = n + 1
		pool_amount[k] = held - q
		received += q
		# In place: CellWorld.thermal_mass_fine_of
		var pq := dq[sub] * hc[sub]
		s_given += q * (pq >> CellWorld.FINE_SHIFT) + ((q * (pq & CellWorld.FINE_MASK)) >> CellWorld.FINE_SHIFT)
	if received == 0:
		return 0
	var e := _pool_energy_share(s_given, c_pool)
	world.energy[cell] += e
	_pool_energy -= e
	return received


func _deliver(world: CellWorld, props: CellProps, cell: int, give: int, pool_left: int) -> int:
	## Adds give of the pool mix to the cell, per substance in proportion to
	## what the pool holds (R3: no dust skip; a share that floors to 0 stays
	## in the pool and lands where it reaches one):
	##   q_k     = mul_div(give, held_k, pool_left)                 FRAC, floor; held_k exactly when give == pool_left
	##   s_given = Σ thermal_mass_fine_of(q_k, sub_k) over the delivered substances   FINE
	##   e       = _pool_energy_share(s_given, C_pool)              ENERGY, C_pool the pool's fine
	##                                                               thermal mass before the give
	## the matter through add_portion and the energy once for the delivery,
	## so energy follows thermal mass (R2) and the pool keeps the energy
	## remainder; a substance the cell has no slot for stays in the pool. A
	## give above what the pool holds is capped at it. Returns what the cell
	## received, FRAC; 0 energy moves when nothing was received.
	## give * held_k stays in 64 bits while the pool holds fewer than 2^32
	## quanta against a give below 2^31.
	if give <= 0 or pool_left <= 0:
		return 0
	give = mini(give, pool_left)
	var c_pool := _pool_thermal_mass(world, props)
	var received := 0
	var s_given := 0
	for k in range(_pool_n):
		var held := _pool_amount[k]
		if held <= 0:
			continue
		var q := FixedMath.mul_div(give, held, pool_left)
		if q <= 0:
			continue
		var sub := _pool_subs[k]
		if world.add_portion(cell, sub, q, CellWorld.OWNER_GAS) < 0:
			continue
		_pool_amount[k] = held - q
		received += q
		s_given += world.thermal_mass_fine_of(q, sub, props)
	if received == 0:
		return 0
	var e := _pool_energy_share(s_given, c_pool)
	world.energy[cell] += e
	_pool_energy -= e
	return received


func _exit_leftover(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, ledger: GasLedger,
		start: int, stop: int) -> void:
	## Step 6 for a sky body: what the pool still holds, L, is pushed into
	## the body's sky-adjacent cells, ascending, each taking
	##   share = min(mul_div(L, C_e, C_exit) + carry, pool left)   FRAC, floor, no cell taking the rest
	## and first giving at most that much of its own mix to the sky at its own
	## energy share, so a surplus larger than the top layer stays there at
	## raised pressure and leaves over the next ticks. A cell without a slot
	## for the pool substances counts an overflow and hands its share to the
	## next (the carry); what no exit cell takes, the floors' remainder
	## included, is booked as left with the pool's energy. L * C_e stays in
	## 64 bits while L is below 2^32 against a capacity below 2^31.
	var pool_left := _pool_total()
	if pool_left > 0:
		var size := stop - start
		if _exits.size() < size:
			_exits.resize(size)
		_exits_n = 0
		var c_exit := 0
		for k in range(start, stop):
			var cell := field.body_cells[k]
			if field.sky_adjacent[cell] == 1:
				_exits[_exits_n] = cell
				_exits_n += 1
				c_exit += field.capacity[cell]
		var leftover := pool_left
		var carry := 0
		for k in range(_exits_n):
			var cell := _exits[k]
			var share := mini(FixedMath.mul_div(leftover, field.capacity[cell], c_exit) + carry, pool_left)
			if share <= 0:
				continue
			if not world.can_take(cell, _pool_subs, CellWorld.OWNER_GAS, _pool_n):
				world.overflow_count += 1
				carry = share
				continue
			carry = 0
			var given := _give_to_sky(world, props, ledger, cell, share)
			var received := _deliver(world, props, cell, share, pool_left)
			pool_left = _pool_total()
			_note_change(field, sleep, cell, maxi(given, received))
	_discard_pool(world, props, ledger)


func _give_to_sky(world: CellWorld, props: CellProps, ledger: GasLedger, cell: int, share: int) -> int:
	## The cell gives out = min(share, its gas quantity q) of its own mix to
	## the sky, per gas portion in slot order (R1: the floor's remainder
	## stays):
	##   g = mul_div(amount_i, out, q)                    FRAC, floor; amount_i exactly when out == q
	##   e = energy_share(cell, thermal_mass_fine_of(g, sub))  ENERGY, R2, from the cell as it then is
	## each recorded as left; then it is compacted. Returns what it gave.
	var q := world.gas_quantity(cell)
	if q <= 0:
		return 0
	var out := mini(share, q)
	var base := cell * CellWorld.SLOTS
	var given := 0
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] != CellWorld.OWNER_GAS:
			continue
		var g := FixedMath.mul_div(world.amount[i], out, q)
		if g <= 0:
			continue
		var sub := world.substance[i]
		var e := world.energy_share(cell, world.thermal_mass_fine_of(g, sub, props), props)
		world.amount[i] -= g
		world.energy[cell] -= e
		ledger.add_left(sub, g, e)
		given += g
	world.compact(cell)
	return given


func _discard_pool(world: CellWorld, props: CellProps, ledger: GasLedger) -> void:
	## Records what the pool still holds as left through the sky, substance
	## by substance with its _flush_share of the pool's energy (the last one
	## taking what remains), then any energy the matter could not carry, and
	## empties the pool.
	for k in range(_pool_n):
		var held := _pool_amount[k]
		if held <= 0:
			continue
		var sub := _pool_subs[k]
		var e := _flush_share(world, props, world.thermal_mass_fine_of(held, sub, props))
		ledger.add_left(sub, held, e)
		_pool_amount[k] = 0
		_pool_energy -= e
	# Reached when a take-all delivery finds the pool's fine thermal mass 0
	# (_pool_energy_share then carries nothing; under four quanta of air): the
	# energy remainder is booked as left.
	if _pool_energy > 0:
		ledger.energy_left += _pool_energy
		_pool_energy = 0


func _flush_to(world: CellWorld, props: CellProps, cell: int) -> int:
	## Gives the cell everything the pool holds that it has a slot for,
	## substance by substance through add_with_energy with its _flush_share
	## of the pool's energy (the last one taking what remains); a substance
	## the cell cannot take stays in the pool with its share. Returns what the
	## cell received, FRAC.
	var received := 0
	for k in range(_pool_n):
		var held := _pool_amount[k]
		if held <= 0:
			continue
		var sub := _pool_subs[k]
		var e := _flush_share(world, props, world.thermal_mass_fine_of(held, sub, props))
		if world.add_with_energy(cell, sub, held, CellWorld.OWNER_GAS, e) < 0:
			continue
		_pool_amount[k] = 0
		_pool_energy -= e
		received += held
	return received


func _return_remainder(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep) -> void:
	## R1's pool rule for a sealed body: what the pool still holds after the
	## distribution, quantities per substance and energy, returns to the
	## lowest-index surplus cell. A substance that cell has no slot for goes
	## to the next surplus cell in index order, and failing those to the
	## eligible deficit cells, which the slot check proved can take every
	## pool substance, so nothing is dropped (R3); a cell that took anything
	## is touched and marked. Energy the matter could not carry (shares whose
	## thermal mass floored to 0) goes to the lowest-index surplus cell as
	## well, which is touched and marked for it.
	for k in range(_surplus_n + _deficit_n):
		if _pool_total() <= 0:
			break
		var cell := _surplus[k] if k < _surplus_n else _deficit[k - _surplus_n]
		_note_change(field, sleep, cell, _flush_to(world, props, cell))
	# Reached when a take-all delivery finds the pool's fine thermal mass 0
	# (_pool_energy_share then carries nothing; under four quanta of air): the
	# energy remainder goes to the lowest-index giver
	# (pooling_take_all_without_mass_returns_energy).
	if _pool_energy > 0:
		var lowest := _surplus[0]
		world.energy[lowest] += _pool_energy
		_pool_energy = 0
		field.touch(lowest)
		sleep.mark_cell(lowest)


func _note_change(field: GasField, sleep: ChunkSleep, cell: int, q: int) -> void:
	## A cell that gave or received q is touched and marked, whatever q
	## against its band (the Task 10 ruling: pooling marks every cell it
	## changed, so a trace delivered into a sleeping chunk wakes it, P5).
	if q <= 0:
		return
	field.touch(cell)
	sleep.mark_cell(cell)
