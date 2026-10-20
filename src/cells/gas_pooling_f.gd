class_name GasPoolingF
extends RefCounted
## Levels every body of free cells to one pressure in a single step (gas
## design 4.2, plan decision 3, and decision 2's mark threshold with a
## trigger in place of its surplus floor). A body is levelled only when some
## cell is out of band, more than PRESSURE_EPS times its capacity from its
## target either way; then cells above the body pressure pour their surplus
## into a pool that keeps their composition and energy, and cells below it
## draw from the pool in ascending cell order. A body touching the sky levels
## to pressure 1: what the pool cannot cover enters as ambient air, and a
## surplus beyond the deficits is pushed into the sky-adjacent cells, whose
## own mix leaves through the sky; both flows go to a GasLedgerF. No share at
## or below the dust threshold is delivered: a trace rides in the pool to the
## cell that takes the remainder (ruling R15). The scratch arrays are members
## reused across runs, each with a fill count and grown only upward (ruling
## R28), and no Dictionary is read or iterated here.

## Quantity above the target P * C per cell, written for the body being pooled.
var _delta := PackedFloat32Array()
## Cells of the body above the surplus floor, ascending; _surplus_n filled.
var _surplus := PackedInt32Array()
var _surplus_n := 0
## Cells of the body below the deficit floor, ascending; the eligible ones
## once the slot check has run; _deficit_n filled.
var _deficit := PackedInt32Array()
var _deficit_n := 0
## Sky-adjacent cells of the body, ascending; _exits_n filled.
var _exits := PackedInt32Array()
var _exits_n := 0
## Substance ids the pool may carry: the surplus cells' gases, plus air for a
## body touching the sky; _pool_n filled.
var _pool_subs := PackedInt32Array()
var _pool_n := 0
## Pool quantity per entry of _pool_subs, the first _pool_n meaningful.
var _pool_amount := PackedFloat64Array()
## Energy the surplus cells put into the pool.
var _pool_energy := 0.0


func run(world: CellWorldF, props: CellProps, field: GasFieldF, sleep: ChunkSleep, ledger: GasLedgerF) -> void:
	## Pools every body that holds a cell of an active chunk, each on its own,
	## in body order, from the field's cached quantities and capacities (the
	## caller refreshes them first). A sky body is pinned at pressure 1 and
	## needs only the active check, which stops at the first active cell; a
	## sealed body's pressure and active flag come from one pass over its
	## segment. Every changed cell is touched, and marked when the quantity it
	## gave or received exceeds PRESSURE_EPS times its capacity; every cell
	## given from is compacted.
	if _delta.size() != world.cell_count:
		_delta.resize(world.cell_count)
	for b in range(field.body_count):
		var start := field.body_start[b]
		var stop := start + field.body_size[b]
		if field.body_touches_sky[b] == 1:
			if _holds_active(field, sleep, start, stop):
				_pool_body(world, props, field, sleep, ledger, start, stop, 1.0, true)
		else:
			var p := _sealed_pressure_if_active(field, sleep, start, stop)
			if p >= 0.0:
				_pool_body(world, props, field, sleep, ledger, start, stop, p, false)


func _holds_active(field: GasFieldF, sleep: ChunkSleep, start: int, stop: int) -> bool:
	## Whether a cell of the segment lies in an active chunk.
	for k in range(start, stop):
		if sleep.is_active(field.body_cells[k]):
			return true
	return false


func _sealed_pressure_if_active(field: GasFieldF, sleep: ChunkSleep, start: int, stop: int) -> float:
	## Step 1 for a sealed body in one pass: the segment's quantity over its
	## capacity when a cell of it lies in an active chunk, else -1.
	var sum_q := 0.0
	var sum_c := 0.0
	var active := false
	for k in range(start, stop):
		var cell := field.body_cells[k]
		sum_q += field.quantity[cell]
		sum_c += field.capacity[cell]
		if not active and sleep.is_active(cell):
			active = true
	return sum_q / sum_c if active else -1.0


func _pool_body(world: CellWorldF, props: CellProps, field: GasFieldF, sleep: ChunkSleep, ledger: GasLedgerF,
		start: int, stop: int, p: float, sky: bool) -> void:
	## The body algorithm over the segment [start, stop) of field.body_cells
	## at the body pressure p (1 for a sky body). Nothing happens unless a
	## cell is out of band; then every cell more than MOVE_EPS times its
	## capacity from its target takes part. A sealed body without a surplus
	## cell, or without an eligible deficit cell, is left as it is: no
	## removal, no mark, and in the first case no slot check either, so a
	## settled body full of matter does not report an overflow every tick. A
	## sky body goes on whenever either side is there.
	if not _classify(field, start, stop, p):
		return
	_collect_sides(field, start, stop)
	if not sky and _surplus_n == 0:
		return
	_collect_pool_subs(world, props.air_id if sky else 0)
	var deficit_sum := _drop_ineligible(world)
	if not sky and _deficit_n == 0:
		return
	var moved := _remove_surplus(world, props, field, sleep)
	var t_pool := _pool_temperature(props) if moved > 0.0 else CellWorldF.T_AMBIENT
	_distribute(world, props, field, sleep, ledger, sky, moved, deficit_sum, t_pool)
	if sky:
		_exit_leftover(world, props, field, sleep, ledger, start, stop, t_pool)


func _classify(field: GasFieldF, start: int, stop: int, p: float) -> bool:
	## Step 1 and the trigger: delta_i = Q_i - P * C_i per cell. Returns
	## whether a cell is out of band, more than PRESSURE_EPS * C_i from its
	## target either way; a body with every cell inside the band is left
	## alone, so this one arithmetic pass is all a settled body costs.
	var triggered := false
	for k in range(start, stop):
		var cell := field.body_cells[k]
		var c := field.capacity[cell]
		var d := field.quantity[cell] - p * c
		_delta[cell] = d
		if absf(d) > GasPassF.PRESSURE_EPS * c:
			triggered = true
	return triggered


func _collect_sides(field: GasFieldF, start: int, stop: int) -> void:
	## Step 2's cell lists for a triggered body, ascending: the surplus cells,
	## above their target by more than MOVE_EPS * C_i, and the deficit cells,
	## below it by more than that, before the slot check. The lists are grown
	## to the segment's size once and filled by count.
	var size := stop - start
	if _surplus.size() < size:
		_surplus.resize(size)
	if _deficit.size() < size:
		_deficit.resize(size)
	_surplus_n = 0
	_deficit_n = 0
	for k in range(start, stop):
		var cell := field.body_cells[k]
		var floor_q := GasPassF.MOVE_EPS * field.capacity[cell]
		var d := _delta[cell]
		if d > floor_q:
			_surplus[_surplus_n] = cell
			_surplus_n += 1
		elif -d > floor_q:
			_deficit[_deficit_n] = cell
			_deficit_n += 1


func _pool_index(sub: int) -> int:
	## Entry of sub among the first _pool_n pool substances, or -1.
	for k in range(_pool_n):
		if _pool_subs[k] == sub:
			return k
	return -1


func _pool_add_sub(sub: int) -> void:
	## Appends sub to the pool substances, growing the list when it is full.
	if _pool_n == _pool_subs.size():
		_pool_subs.resize(_pool_n + CellWorldF.SLOTS)
	_pool_subs[_pool_n] = sub
	_pool_n += 1


func _collect_pool_subs(world: CellWorldF, air: int) -> void:
	## The pool's substance set: every gas of the surplus cells, once each,
	## plus air when its id is given (a body touching the sky).
	_pool_n = 0
	for k in range(_surplus_n):
		var cell := _surplus[k]
		var base := cell * CellWorldF.SLOTS
		for s in range(world.count[cell]):
			var i := base + s
			if world.owner[i] == CellWorldF.OWNER_GAS and _pool_index(world.substance[i]) < 0:
				_pool_add_sub(world.substance[i])
	if air > 0 and _pool_index(air) < 0:
		_pool_add_sub(air)


func _drop_ineligible(world: CellWorldF) -> float:
	## Step 2's slot check: keeps the deficit cells that can take every pool
	## substance, counting each other one as an overflow. Returns D, the sum
	## of the eligible deficits.
	var kept := 0
	var deficit_sum := 0.0
	for k in range(_deficit_n):
		var cell := _deficit[k]
		if world.can_take(cell, _pool_subs, CellWorldF.OWNER_GAS, _pool_n):
			_deficit[kept] = cell
			kept += 1
			deficit_sum -= _delta[cell]
		else:
			world.overflow_count += 1
	_deficit_n = kept
	return deficit_sum


func _remove_surplus(world: CellWorldF, props: CellProps, field: GasFieldF, sleep: ChunkSleep) -> float:
	## Step 4: every surplus cell gives delta_i / Q_i of each gas portion into
	## the pool with its energy at the cell's temperature, which leaves the
	## cell's composition and temperature as they were; a share at or below
	## MOVE_EPS of its portion stays. A cell that gave is compacted and
	## touched, and marked when it gave more than PRESSURE_EPS * C_i. Returns
	## S_moved, what left the cells.
	if _pool_amount.size() < _pool_n:
		_pool_amount.resize(_pool_n)
	for k in range(_pool_n):
		_pool_amount[k] = 0.0
	_pool_energy = 0.0
	var moved := 0.0
	for k in range(_surplus_n):
		var cell := _surplus[k]
		var frac := _delta[cell] / field.quantity[cell]
		var t := world.temperature[cell]
		var base := cell * CellWorldF.SLOTS
		var given := 0.0
		for s in range(world.count[cell]):
			var i := base + s
			if world.owner[i] != CellWorldF.OWNER_GAS:
				continue
			var share := world.amount[i] * frac
			if share <= GasPassF.MOVE_EPS * world.amount[i]:
				continue
			world.amount[i] -= share
			var sub := world.substance[i]
			_pool_amount[_pool_index(sub)] += share
			_pool_energy += share * props.density[sub] * props.heat_capacity[sub] * t
			given += share
		if given > 0.0:
			world.compact(cell)
			_note_change(field, sleep, cell, given, field.capacity[cell])
			moved += given
	return moved


func _pool_temperature(props: CellProps) -> float:
	## The pool's energy over its thermal mass; ambient when its substances
	## carry no thermal mass, which also means no energy.
	var mass := 0.0
	for k in range(_pool_n):
		var sub := _pool_subs[k]
		mass += _pool_amount[k] * props.density[sub] * props.heat_capacity[sub]
	return _pool_energy / mass if mass > 0.0 else CellWorldF.T_AMBIENT


func _pool_total() -> float:
	## Quantity the pool still holds.
	var total := 0.0
	for k in range(_pool_n):
		total += _pool_amount[k]
	return total


func _distribute(world: CellWorldF, props: CellProps, field: GasFieldF, sleep: ChunkSleep, ledger: GasLedgerF,
		sky: bool, moved: float, deficit_sum: float, t_pool: float) -> void:
	## Step 5 over the eligible deficit cells in ascending order. A sealed body
	## gives cell i deficit_i * S_moved / D of the pool mix and the last cell
	## whatever the pool still holds, every trace too small to deliver in
	## proportion included, so rounding never creates matter. A sky body gives
	## min(deficit_i, pool left), then the rest of the deficit as ambient air
	## at T_AMBIENT, recorded as entered.
	var pool_left := moved
	var last := _deficit_n - 1
	var air := props.air_id
	for k in range(_deficit_n):
		var cell := _deficit[k]
		var deficit := -_delta[cell]
		var give: float
		if sky:
			give = minf(deficit, pool_left)
		elif k == last:
			give = pool_left
		else:
			give = deficit * moved / deficit_sum
		var received := _deliver(world, props, cell, give, pool_left, t_pool)
		pool_left = _pool_total()
		if sky and air > 0 and deficit > give:
			var rest := deficit - give
			if world.add_with_energy(cell, air, rest, CellWorldF.OWNER_GAS, CellWorldF.T_AMBIENT, props) >= 0:
				ledger.add_entered(air, rest, rest * props.density[air] * props.heat_capacity[air] * CellWorldF.T_AMBIENT)
				received += rest
		_note_change(field, sleep, cell, received, field.capacity[cell])


func _deliver(world: CellWorldF, props: CellProps, cell: int, give: float, pool_left: float, t_pool: float) -> float:
	## Adds give of the pool mix to the cell at the pool's temperature, per
	## substance in proportion to what the pool holds and capped by it; a give
	## at or above the pool's total takes everything, exactly. A proportional
	## share at or below AMOUNT_EPS is not delivered but kept in the pool
	## (ruling R15): the next refresh would drop it as dust, so a trace is
	## carried whole to the cell that takes the pool's remainder, the last
	## deficit cell or the last exit cell, instead of being smeared to
	## nothing; a trace at or below AMOUNT_EPS in total is dropped once there.
	## Returns what the cell received.
	if give <= 0.0 or pool_left <= 0.0:
		return 0.0
	var takes_all := give >= pool_left
	var received := 0.0
	for k in range(_pool_n):
		var held := _pool_amount[k]
		if held <= 0.0:
			continue
		var q := held if takes_all else minf(give * held / pool_left, held)
		if not takes_all and q <= CellWorldF.AMOUNT_EPS:
			continue
		if world.add_with_energy(cell, _pool_subs[k], q, CellWorldF.OWNER_GAS, t_pool, props) < 0:
			continue
		_pool_amount[k] = held - q
		received += q
	return received


func _exit_leftover(world: CellWorldF, props: CellProps, field: GasFieldF, sleep: ChunkSleep, ledger: GasLedgerF,
		start: int, stop: int, t_pool: float) -> void:
	## Step 6 for a sky body: what the pool still holds, L, is pushed into the
	## body's sky-adjacent cells, ascending, each taking L * C_e / C_exit (the
	## last the remainder) and first giving at most that much of its own mix
	## to the sky at its own temperature, so a surplus larger than the top
	## layer stays there at raised pressure and leaves over the next ticks. A
	## cell without a slot for the pool substances counts an overflow and
	## hands its share to the next; what no exit cell takes is recorded as
	## left with the pool's energy.
	var pool_left := _pool_total()
	if pool_left <= 0.0:
		return
	var size := stop - start
	if _exits.size() < size:
		_exits.resize(size)
	_exits_n = 0
	var c_exit := 0.0
	for k in range(start, stop):
		var cell := field.body_cells[k]
		if field.sky_adjacent[cell] == 1:
			_exits[_exits_n] = cell
			_exits_n += 1
			c_exit += field.capacity[cell]
	var leftover := pool_left
	var carry := 0.0
	var last := _exits_n - 1
	for k in range(_exits_n):
		var cell := _exits[k]
		var share := pool_left if k == last else minf(leftover * field.capacity[cell] / c_exit + carry, pool_left)
		if share <= 0.0:
			continue
		if not world.can_take(cell, _pool_subs, CellWorldF.OWNER_GAS, _pool_n):
			world.overflow_count += 1
			carry = share
			continue
		carry = 0.0
		_give_to_sky(world, props, ledger, cell, share)
		_deliver(world, props, cell, share, pool_left, t_pool)
		pool_left = _pool_total()
		_note_change(field, sleep, cell, share, field.capacity[cell])
	_discard_pool(props, ledger, t_pool)


func _give_to_sky(world: CellWorldF, props: CellProps, ledger: GasLedgerF, cell: int, share: float) -> void:
	## The cell gives min(share, its gas quantity) of its own mix, in
	## proportion over its gas portions, to the sky at its own temperature,
	## recorded as left; then it is compacted.
	var q := world.gas_quantity(cell)
	if q <= 0.0:
		return
	var frac := minf(share, q) / q
	var t := world.temperature[cell]
	var base := cell * CellWorldF.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] != CellWorldF.OWNER_GAS:
			continue
		var g := world.amount[i] * frac
		world.amount[i] -= g
		var sub := world.substance[i]
		ledger.add_left(sub, g, g * props.density[sub] * props.heat_capacity[sub] * t)
	world.compact(cell)


func _discard_pool(props: CellProps, ledger: GasLedgerF, t_pool: float) -> void:
	## Records what the pool still holds as left through the sky, with its
	## energy at the pool's temperature, and empties the pool.
	for k in range(_pool_n):
		var held := _pool_amount[k]
		if held <= 0.0:
			continue
		var sub := _pool_subs[k]
		ledger.add_left(sub, held, held * props.density[sub] * props.heat_capacity[sub] * t_pool)
		_pool_amount[k] = 0.0


func _note_change(field: GasFieldF, sleep: ChunkSleep, cell: int, q: float, c: float) -> void:
	## A cell that gave or received q is touched, and marked when q exceeds
	## PRESSURE_EPS times its capacity c.
	if q <= 0.0:
		return
	field.touch(cell)
	if q > GasPassF.PRESSURE_EPS * c:
		sleep.mark_cell(cell)
