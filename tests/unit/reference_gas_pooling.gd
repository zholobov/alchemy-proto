class_name ReferenceGasPooling
extends GasPooling
## A test helper, not a suite (no test_ prefix): the gas pooling with its
## body algorithm's two walks of a body, its surplus removal and its
## distribution in the form they had at the start of the pass-speed
## plan's second round (design 2026-12-28, section 15; form F4's
## pooling), the reference of pooling_walks_are_the_reference_walks and
## pooling_fast_deliveries_count (tests/unit/test_gas_pooling.gd, with
## the scene and its readers in tests/unit/gas_pooling_walks.gd) and,
## made by ReferenceGasPass.run, of the soak's third tick
## (tests/unit/test_pass_speed_soak.gd, PassSpeedHelpers.set_references).
## The round wrote GasPooling._remove_surplus with the energy share, the
## fine thermal masses, the pool's index, the compaction of a cell with
## no dissolved portion and the note of a change in place, gave
## GasPooling._distribute the pool's total in place and a delivery
## written with the pool's thermal mass and the adding of a portion in
## place (GasPooling._deliver_fast), and made the two walks that
## classified a body's cells and collected its sides one
## (GasPooling._classify_and_collect), with no result moved; this class
## is what "no result" is held against: _pool_body, _remove_surplus and
## _distribute below are the round's-start text, statement for
## statement, and call _classify and _collect_sides, which left the
## product with that change and are kept here under their names.
## Everything else (run, _holds_active, _sealed_pressure_if_active, the
## pool's substances and the slot check, _pool_index, _pool_total,
## _pool_thermal_mass, _pool_energy_share, _deliver, the exits, the
## return of the remainder, _note_change) is the product's own. It adds
## no count and increments none: the function the product counts in
## (fast_deliveries, in _deliver_fast) is called by the product's
## _distribute alone, the one overridden, so a reference reads 0 behind
## every run. A law of the pooling that changes on purpose changes here
## too, or the differential says so. A gas pass of the round's start
## makes one where GasPass.run makes its pooling (ReferenceGasPass.run).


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
	_distribute(world, props, field, sleep, ledger, sky, moved, deficit_sum)
	if sky:
		_exit_leftover(world, props, field, sleep, ledger, start, stop)
	else:
		_return_remainder(world, props, field, sleep)


func _classify(field: GasField, start: int, stop: int, p: int) -> bool:
	## Step 1 and the trigger per cell, from the cached Q and C:
	##   target = (p * C) >> FRAC_SHIFT     2^20 * 2^20 -> 2^20, floor
	##   delta  = Q - target
	##   band   = (PRESSURE_EPS_Q * C) >> FRAC_SHIFT
	## Returns whether a cell is out of band, |delta| > band; a body with
	## every cell inside the band is left alone, so this one arithmetic pass
	## is all a settled body costs. p * C stays in 64 bits for p and C each
	## below 2^31 (the range table's 2048 cells of gas).
	var triggered := false
	for k in range(start, stop):
		var cell := field.body_cells[k]
		var c := field.capacity[cell]
		var d := field.quantity[cell] - ((p * c) >> FixedMath.FRAC_SHIFT)
		_delta[cell] = d
		if absi(d) > (GasField.PRESSURE_EPS_Q * c) >> FixedMath.FRAC_SHIFT:
			triggered = true
	return triggered


func _collect_sides(field: GasField, start: int, stop: int) -> void:
	## Step 2's cell lists for a triggered body, ascending: the surplus cells,
	## delta above 0, and the deficit cells, delta below 0, before the slot
	## check; there is no floor on taking part (R3: no MOVE_EPS). The lists
	## are grown to the segment's size once and filled by count.
	var size := stop - start
	if _surplus.size() < size:
		_surplus.resize(size)
	if _deficit.size() < size:
		_deficit.resize(size)
	_surplus_n = 0
	_deficit_n = 0
	for k in range(start, stop):
		var cell := field.body_cells[k]
		var d := _delta[cell]
		if d > 0:
			_surplus[_surplus_n] = cell
			_surplus_n += 1
		elif d < 0:
			_deficit[_deficit_n] = cell
			_deficit_n += 1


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
	if _pool_amount.size() < _pool_n:
		_pool_amount.resize(_pool_n)
	for k in range(_pool_n):
		_pool_amount[k] = 0
	_pool_energy = 0
	var moved := 0
	for k in range(_surplus_n):
		var cell := _surplus[k]
		var delta := _delta[cell]
		var q := field.quantity[cell]
		var base := cell * CellWorld.SLOTS
		var given := 0
		for s in range(world.count[cell]):
			var i := base + s
			if world.owner[i] != CellWorld.OWNER_GAS:
				continue
			var share := FixedMath.mul_div(world.amount[i], delta, q)
			if share <= 0:
				continue
			var sub := world.substance[i]
			var e := world.energy_share(cell, world.thermal_mass_fine_of(share, sub, props), props)
			world.amount[i] -= share
			world.energy[cell] -= e
			_pool_amount[_pool_index(sub)] += share
			_pool_energy += e
			given += share
		if given > 0:
			world.compact(cell)
			_note_change(field, sleep, cell, given)
			moved += given
	return moved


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
	var pool_left := moved
	var air := props.air_id
	for k in range(_deficit_n):
		var cell := _deficit[k]
		var deficit := -_delta[cell]
		var give := mini(deficit, pool_left) if sky else FixedMath.mul_div(deficit, moved, deficit_sum)
		var received := _deliver(world, props, cell, give, pool_left)
		pool_left = _pool_total()
		if sky and air > 0 and deficit > received:
			var rest := deficit - received
			var e := world.ambient_energy_of(rest, air, props)
			if world.add_with_energy(cell, air, rest, CellWorld.OWNER_GAS, e) >= 0:
				ledger.add_entered(air, rest, e)
				received += rest
		_note_change(field, sleep, cell, received)
