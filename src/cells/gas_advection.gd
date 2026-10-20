class_name GasAdvection
extends RefCounted
## Buoyant advection in whole-cell steps (gas design 4.4, plan decision 1):
## one top-down sweep in which every gas parcel of an active free or pile
## cell climbs while its lift lasts, a cell at a time, moving its own amount
## and nothing it meets on the way. Each step is an exchange with the cell
## above that keeps the pair's quantities: the parcel goes up and the same
## quantity of the upper cell's mix comes down with its energy. A parcel the
## upper cell cannot take whole is split at that cell's gas quantity and the
## pair permeability, the rest staying put unless it would be dust, which
## goes up with the parcel; a share of the mix that would come down as dust
## stays in the upper cell (ruling R15). The fraction of a step the
## budget could not cover is carried to the next tick, one carry per cell in
## packed arrays. Every exchange refreshes both cells of the field and marks
## both chunks, so the field is exact when the sweep ends. Heavy gas sinks
## because the lighter gas beneath it rises through it: there is no downward
## sweep. The scratch lists are members with fill counts, grown only upward
## (ruling R28).

## Substance of the carry each cell holds, -1 for none: one carry per cell,
## the fraction of its parcel's next step already covered. Stored when a
## parcel stops for budget with a positive remainder, at the cell it stopped
## in, overwriting what that cell held; taken (set to -1) when a parcel of
## that substance is next walked from the cell; erased when the cell is
## visited without holding the substance, so no orphan survives a visit.
var carry_sub := PackedInt32Array()
## Fraction of the next step already covered, per cell, meaningful where
## carry_sub is not -1.
var carry_left := PackedFloat32Array()

## Gas substance ids of the cell being processed, listed before its walks;
## _subs_n filled.
var _subs := PackedInt32Array()
var _subs_n := 0
## Cells the walks of the cell being processed exchanged with, compacted
## with it after its slot loop; _exchanged_n filled.
var _exchanged := PackedInt32Array()
var _exchanged_n := 0
## The parcel's substance as a one-entry list for CellWorld.can_take.
var _one := PackedInt32Array([0])
## The upper cell's gas mix read by _exchange: slot index, substance and
## amount per gas portion in slot order, _mix_n filled; the amounts are
## overwritten with the shares that come down.
var _mix_slots := PackedInt32Array()
var _mix_subs := PackedInt32Array()
var _mix_amounts := PackedFloat64Array()
var _mix_n := 0


func run(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, dt: float) -> void:
	## One sweep, rows top-down and x ascending, over the cells of active
	## chunks whose kind is free or pile; wall, closed and sky cells are never
	## origins (a sky cell is a target, and entering it ends a walk). Within a
	## row the cells of a sleeping chunk are skipped eight at a time (ruling
	## R28, as R25 did for the powder pass), the order unchanged. A parcel
	## may climb RISE_SPEED * dt cells at full lift. The carry arrays are
	## sized to the world on the first run and again when the world changes;
	## the slot-sized scratch lists once.
	if carry_sub.size() != world.cell_count:
		carry_sub.resize(world.cell_count)
		carry_sub.fill(-1)
		carry_left.resize(world.cell_count)
		carry_left.fill(0.0)
	if _subs.size() < CellWorld.SLOTS:
		_subs.resize(CellWorld.SLOTS)
		_mix_slots.resize(CellWorld.SLOTS)
		_mix_subs.resize(CellWorld.SLOTS)
		_mix_amounts.resize(CellWorld.SLOTS)
	var budget_full := GasPass.RISE_SPEED * dt
	var w := world.width
	for y in range(world.height):
		var row := y * w
		var chunk_row := int(float(y) / float(CellWorld.CHUNK)) * sleep.chunks_x
		for cx in range(sleep.chunks_x):
			if sleep.active[chunk_row + cx] == 0:
				continue
			var x_end := mini((cx + 1) * CellWorld.CHUNK, w)
			for x in range(cx * CellWorld.CHUNK, x_end):
				var cell := row + x
				var k := field.kind[cell]
				if k == GasField.KIND_FREE or k == GasField.KIND_PILE:
					_process_cell(world, props, field, sleep, cell, budget_full)


func carry_count() -> int:
	## Number of cells holding a carry.
	var n := 0
	for sub in carry_sub:
		if sub >= 0:
			n += 1
	return n


func _process_cell(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, cell: int,
		budget_full: float) -> void:
	## Walks each gas slot the cell holds when its processing begins, in slot
	## order, then compacts the cell and every cell its walks exchanged with.
	## The count is read once and the substances are listed first, each
	## parcel's slot being looked up as its walk begins: refresh_cell compacts
	## a cell whose parcel left it whole, which shifts the slots after it. A
	## share that arrives during an earlier walk waits for the next tick; a
	## portion listed here walks with its live amount. A carry the cell holds
	## for a substance it no longer has is erased here.
	_subs_n = 0
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		if world.owner[base + s] == CellWorld.OWNER_GAS:
			_subs[_subs_n] = world.substance[base + s]
			_subs_n += 1
	var held := carry_sub[cell]
	if held >= 0 and not _lists_sub(held):
		carry_sub[cell] = -1
		carry_left[cell] = 0.0
	if _subs_n == 0:
		return
	_exchanged_n = 0
	for k in range(_subs_n):
		var slot := world.find_portion(cell, _subs[k], CellWorld.OWNER_GAS)
		if slot >= 0:
			_rise(world, props, field, sleep, cell, slot, budget_full)
	world.compact(cell)
	for k in range(_exchanged_n):
		world.compact(_exchanged[k])


func _lists_sub(sub: int) -> bool:
	## Whether sub is among the listed substances of the cell being processed.
	for k in range(_subs_n):
		if _subs[k] == sub:
			return true
	return false


func _rise(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, cell: int, slot: int,
		budget_full: float) -> void:
	## The walk of one parcel, the portion at slot of cell, mirroring
	## PowderPass._process_cell: the cell's carry is taken and erased when it
	## is this substance's, the budget is budget_full in full-lift cells and
	## a step costs 1 / f. The parcel's amount q_parcel is the slot's live
	## amount at the origin and, after a step, what that step moved: gas
	## already in a cell the parcel enters is not dragged on with it, it
	## moves on that cell's own visit. Each step: the target u is the cell
	## above (none on row 0); a wall or closed target stops the walk; the
	## lift is f = clamp((d_u - rho * tau_cur) / d_u, 0, 1) against the
	## target's density index d_u, 0 when the target holds no gas, and a lift
	## of 0 stops; the carry is spent on the first step; a budget short of
	## the step stores the fraction covered at the parcel's current cell and
	## stops; else the step moves q_step = min(q, Q_u) * min(perm_cur,
	## perm_u) with q = min(q_parcel, the live amount of the parcel's slot),
	## stopping when the cached estimate of that is at most MOVE_EPS of q or
	## when the exchange is refused; the exchange itself takes Q_u from the
	## live float64 sum of u's gas and lets a rest at or below AMOUNT_EPS go up
	## with the parcel (ruling R15), so neither side is left with a float32
	## residue for the refresh to drop; both cells are refreshed and marked; a
	## sky target ends the
	## walk (the parcel left the world); else the walk goes on from the
	## target with the parcel's slot there. A stop for any reason but budget
	## carries nothing; the remainder of a split parcel stays with no carry.
	## The loop ends: an iteration either stops or spends a cost of at least
	## 1 (f is at most 1) from a finite budget.
	var s := world.substance[cell * CellWorld.SLOTS + slot]
	var rho := props.density[s]
	var carried := 0.0
	if carry_sub[cell] == s:
		carried = carry_left[cell]
		carry_sub[cell] = -1
		carry_left[cell] = 0.0
	var q_parcel := world.amount[cell * CellWorld.SLOTS + slot]
	var budget := budget_full
	var cur := cell
	var cur_slot := slot
	var w := world.width
	while true:
		if cur < w:
			break
		var u := cur - w
		var k := field.kind[u]
		if k == GasField.KIND_WALL or k == GasField.KIND_CLOSED:
			break
		var d_u := field.density[u]
		var f := 0.0 if d_u <= CellWorld.AMOUNT_EPS else clampf((d_u - rho * field.tau[cur]) / d_u, 0.0, 1.0)
		if f <= 0.0:
			break
		var cost := 1.0 / f
		budget += carried * cost
		carried = 0.0
		if budget < cost:
			var left := budget / cost
			if left > 0.0:
				carry_sub[cur] = s
				carry_left[cur] = left
			break
		budget -= cost
		var q := minf(q_parcel, world.amount[cur * CellWorld.SLOTS + cur_slot])
		var perm_pair := minf(field.perm[cur], field.perm[u])
		if minf(q, field.quantity[u]) * perm_pair <= GasPass.MOVE_EPS * q:
			break
		var q_step := _exchange(world, props, cur, u, cur_slot, q, perm_pair)
		if q_step <= 0.0:
			break
		q_parcel = q_step
		field.refresh_cell(world, props, cur)
		field.refresh_cell(world, props, u)
		sleep.mark_cell(cur)
		sleep.mark_cell(u)
		if _exchanged_n == _exchanged.size():
			_exchanged.resize(_exchanged_n + 16)
		_exchanged[_exchanged_n] = u
		_exchanged_n += 1
		if field.kind[u] == GasField.KIND_SKY:
			break
		cur = u
		cur_slot = world.find_portion(u, s, CellWorld.OWNER_GAS)
		if cur_slot < 0:
			break


func _exchange(world: CellWorld, props: CellProps, cur: int, u: int, slot: int, q: float, perm_pair: float) -> float:
	## One step's exchange: up = min(q, Q_u) * perm_pair of the parcel at slot
	## of cur goes up into u at cur's temperature, and the same quantity of
	## u's gas mix, the fraction up / Q_u of every gas portion, comes down into
	## cur at u's temperature, with Q_u the float64 sum of u's gas portions
	## read here rather than the float32 cache (ruling R15): a parcel at least
	## as large as Q_u at permeability 1 takes the mix whole with the fraction
	## exactly 1, leaving no residue in u. When the slot would be left with a
	## rest at or below AMOUNT_EPS (a split a hair short of the slot, or a
	## dust-sized share waiting in it), the whole slot goes up instead and at
	## most Q_u * perm_pair comes down, so no rest is created for the refresh
	## to drop as dust. Likewise a share of the mix at or below AMOUNT_EPS
	## (a trace of u times the fraction) stays in u rather than landing in
	## cur as dust, the parcel's own emptied slot included. Either way the
	## pair's quantities differ afterwards by at most AMOUNT_EPS per portion,
	## far under the PRESSURE_EPS band. Refused, touching nothing, unless u
	## can take the parcel's substance and cur every substance of the mix:
	## both slot checks run before anything moves, so a refusal has nothing
	## to roll back, and the adds below cannot fail. The mix is read into
	## three local packed arrays first (slots, substances, amounts), the
	## amounts then overwritten with the shares that come down. Removing
	## mass at a cell's own temperature leaves its temperature unchanged, so
	## the add_with_energy calls carry exactly the parcel's and the shares'
	## energies. The mix is read into the member tables, not fresh arrays
	## (ruling R28). Returns what went up, or 0 when refused.
	var i := cur * CellWorld.SLOTS + slot
	var s := world.substance[i]
	_one[0] = s
	if not world.can_take(u, _one, CellWorld.OWNER_GAS):
		return 0.0
	_mix_n = 0
	var base_u := u * CellWorld.SLOTS
	var q_u := 0.0
	for t in range(world.count[u]):
		var j := base_u + t
		if world.owner[j] == CellWorld.OWNER_GAS:
			_mix_slots[_mix_n] = j
			_mix_subs[_mix_n] = world.substance[j]
			_mix_amounts[_mix_n] = world.amount[j]
			q_u += world.amount[j]
			_mix_n += 1
	if q_u <= 0.0 or not world.can_take(cur, _mix_subs, CellWorld.OWNER_GAS, _mix_n):
		return 0.0
	var up := minf(q, q_u) * perm_pair
	if up <= 0.0:
		return 0.0
	var down := up
	var live := world.amount[i]
	if live - up <= CellWorld.AMOUNT_EPS:
		up = live
		down = minf(live, q_u) * perm_pair
	var t_cur := world.temperature[cur]
	var t_u := world.temperature[u]
	var frac := down / q_u
	for m in range(_mix_n):
		var share := _mix_amounts[m] * frac
		if share <= CellWorld.AMOUNT_EPS:
			_mix_amounts[m] = 0.0
			continue
		_mix_amounts[m] = share
		world.amount[_mix_slots[m]] -= share
	world.amount[i] -= up
	for m in range(_mix_n):
		if _mix_amounts[m] > 0.0:
			world.add_with_energy(cur, _mix_subs[m], _mix_amounts[m], CellWorld.OWNER_GAS, t_u, props)
	world.add_with_energy(u, s, up, CellWorld.OWNER_GAS, t_cur, props)
	return up
