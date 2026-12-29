class_name ReferenceHeatPass
extends HeatPass
## A test helper, not a suite (no test_ prefix): the heat pass with the
## walk of its pairs in the form it had at the start of the pass-speed
## plan's second round (design 2026-12-28, section 15; form F3), the
## reference of heat_walk_is_the_reference_walk
## (tests/unit/test_heat_pass.gd) and of the soak's third tick
## (tests/unit/test_pass_speed_soak.gd, PassSpeedHelpers.set_references).
## The round wrote HeatPass._conduct_chunk as one loop that forms each
## pair's snapshot and its conductivities in place, with no result moved;
## this class is what "no result" is held against: _conduct_chunk below
## is the round's-start text, statement for statement, and calls
## _exchange and _prep, which left the product with that change and are
## kept here under their names. Everything else (run, the scratch's
## sizing, _enter, _visits, _apply, the burner, the boundary, _leave) is
## the product's own. It adds no count and increments none: the walk the
## product counts in (conductivities_formed) is the one overridden, so a
## reference reads 0. A law of the pass that changes on purpose changes
## here too, or the differential says so. A CellTick takes one in its heat
## pass's place before its first tick (PassSpeedHelpers.set_references).


func _prep(world: CellWorld, props: CellProps, cell: int) -> void:
	## Caches a cell once per substep from the state at the substep's start
	## (the snapshot): cap = thermal_mass (FRAC), energy (ENERGY), temp =
	## (energy << 22) / cap (TEMP: 2^14 energy over 2^20 capacity to 2^16
	## temperature, floor; 0 when cap is 0, the cell has no temperature, 4.3),
	## cond = conductivity_of (FRAC), delta 0.
	if _stamp[cell] == _substep_id:
		return
	_stamp[cell] = _substep_id
	var cap := world.thermal_mass(cell, props)
	var e := world.energy[cell]
	_cap[cell] = cap
	_energy[cell] = e
	_temp[cell] = 0 if cap == 0 else (e << 22) / cap
	_cond[cell] = world.conductivity_of(cell, props)
	_delta[cell] = 0
	_touched[_touched_n] = cell
	_touched_n += 1


func _conduct_chunk(world: CellWorld, props: CellProps, sleep: ChunkSleep, chunk: int) -> void:
	## Lists the flux of the right and down pair of every cell in chunk
	## (including the pairs that cross into the chunks to the right and
	## below), plus the left and up pairs that cross in from chunks the pass
	## does not visit, so every cross pair is exchanged exactly once.
	var cx0 := (chunk % sleep.chunks_x) * CellWorld.CHUNK
	var cy0 := (chunk / sleep.chunks_x) * CellWorld.CHUNK
	var x1 := mini(cx0 + CellWorld.CHUNK, world.width)
	var y1 := mini(cy0 + CellWorld.CHUNK, world.height)
	var left_sleeps := cx0 > 0 and not _visits(sleep, chunk - 1)
	var up_sleeps := cy0 > 0 and not _visits(sleep, chunk - sleep.chunks_x)
	for y in range(cy0, y1):
		for x in range(cx0, x1):
			var cell := world.idx(x, y)
			if x + 1 < world.width:
				_exchange(world, props, sleep, cell, cell + 1)
			if y + 1 < world.height:
				_exchange(world, props, sleep, cell, cell + world.width)
			if x == cx0 and left_sleeps:
				_exchange(world, props, sleep, cell - 1, cell)
			if y == cy0 and up_sleeps:
				_exchange(world, props, sleep, cell - world.width, cell)


func _exchange(world: CellWorld, props: CellProps, sleep: ChunkSleep, a: int, b: int) -> void:
	## The flux of one pair from the snapshot (5.3), with h the cell of higher
	## temperature and c the other so every operand is non-negative (D1):
	##   diff  = temp[h] - temp[c]                                 TEMP, > 0
	##   k     = min(cond[h], cond[c]) / (TICK_HZ * substeps)      FRAC per substep, floor
	##   clamp = mul_div(cap[h], cap[c], 4 * (cap[h] + cap[c]))    FRAC, floor: a quarter of
	##                                                             the equalising rate, per substep
	##   rate  = min(k, clamp)                                     FRAC
	##   q     = (rate * diff) >> 22                               2^20 * 2^16 -> 2^14 ENERGY, floor
	##   delta[h] -= q;  delta[c] += q
	## A tie, a thermal mass of 0 on either side (the cell holds no energy,
	## 4.3) or a rate of 0 moves nothing. A pair that moves a quantum keeps
	## both its chunks heat-active for the next tick (R5).
	_prep(world, props, a)
	_prep(world, props, b)
	if _cap[a] == 0 or _cap[b] == 0 or _temp[a] == _temp[b]:
		return
	var h := a
	var c := b
	if _temp[a] < _temp[b]:
		h = b
		c = a
	var diff := _temp[h] - _temp[c]
	var k := mini(_cond[h], _cond[c]) / (FixedMath.TICK_HZ * substeps)
	var clamp_q := FixedMath.mul_div(_cap[h], _cap[c], 4 * (_cap[h] + _cap[c]))
	var q := (mini(k, clamp_q) * diff) >> 22
	if q == 0:
		return
	_delta[h] -= q
	_delta[c] += q
	_next_active[sleep.chunk_of(h)] = 1
	_next_active[sleep.chunk_of(c)] = 1
