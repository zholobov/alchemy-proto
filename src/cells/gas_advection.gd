class_name GasAdvection
extends RefCounted
## Buoyant advection in whole-cell steps (gas design 4.4, plan decision 1):
## one top-down sweep in which every gas parcel of an active free or pile
## cell climbs while its lift lasts, a cell at a time. Each step is an
## exchange with the cell above that keeps the pair's quantities: the parcel
## goes up and the same quantity of the upper cell's mix comes down with its
## energy. A parcel the upper cell cannot take whole is split at that cell's
## gas quantity and the pair permeability, the rest staying put. The fraction
## of a step the budget could not cover is carried to the next tick per
## parcel. Every exchange refreshes both cells of the field and marks both
## chunks, so the field is exact when the sweep ends. Heavy gas sinks
## because the lighter gas beneath it rises through it: there is no downward
## sweep. No Dictionary is iterated here.

## Fraction of the next step already covered, per parcel, keyed
## cell * 1024 + substance like CellWorld.remainders. Read and written by key
## only: an entry is stored when a parcel stops for budget with a positive
## remainder, at the cell it stopped in, and taken (erased) when the parcel
## is next walked.
var carry: Dictionary = {}

## Gas substance ids of the cell being processed, listed before its walks.
var _subs := PackedInt32Array()
## Cells the walks of the cell being processed exchanged with, compacted
## with it after its slot loop.
var _exchanged := PackedInt32Array()


func run(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, dt: float) -> void:
	## One sweep, rows top-down and x ascending, over the cells of active
	## chunks whose kind is free or pile; wall, closed and sky cells are never
	## origins (a sky cell is a target, and entering it ends a walk). A parcel
	## may climb RISE_SPEED * dt cells at full lift.
	var budget_full := GasPass.RISE_SPEED * dt
	var w := world.width
	for y in range(world.height):
		var row := y * w
		for x in range(w):
			var cell := row + x
			if not sleep.is_active(cell):
				continue
			var k := field.kind[cell]
			if k == GasField.KIND_FREE or k == GasField.KIND_PILE:
				_process_cell(world, props, field, sleep, cell, budget_full)


func _process_cell(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, cell: int,
		budget_full: float) -> void:
	## Walks each gas slot the cell holds when its processing begins, in slot
	## order, then compacts the cell and every cell its walks exchanged with.
	## The count is read once and the substances are listed first, each
	## parcel's slot being looked up as its walk begins: refresh_cell compacts
	## a cell whose parcel left it whole, which shifts the slots after it. A
	## share that arrives during an earlier walk waits for the next tick; a
	## portion listed here walks with its live amount.
	_subs.clear()
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		if world.owner[base + s] == CellWorld.OWNER_GAS:
			_subs.append(world.substance[base + s])
	if _subs.is_empty():
		return
	_exchanged.clear()
	for sub in _subs:
		var slot := world.find_portion(cell, sub, CellWorld.OWNER_GAS)
		if slot >= 0:
			_rise(world, props, field, sleep, cell, slot, budget_full)
	world.compact(cell)
	for other in _exchanged:
		world.compact(other)


func _rise(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, cell: int, slot: int,
		budget_full: float) -> void:
	## The walk of one parcel, the portion at slot of cell, mirroring
	## PowderPass._process_cell: the carry at the origin key is taken and
	## erased, the budget is budget_full in full-lift cells and a step costs
	## 1 / f. Each step: the target u is the cell above (none on row 0); a
	## wall or closed target stops the walk; the lift is f = clamp((d_u - rho
	## * tau_cur) / d_u, 0, 1) against the target's density index d_u, 0 when
	## the target holds no gas, and a lift of 0 stops; the carry is spent on
	## the first step; a budget short of the step stores the fraction covered
	## at the parcel's current cell and stops; else the step moves q_step =
	## min(q, Q_u) * min(perm_cur, perm_u) of the parcel's live amount q,
	## stopping when that is at most MOVE_EPS of q or when the exchange is
	## refused; both cells are refreshed and marked; a sky target ends the
	## walk (the parcel left the world); else the walk goes on from the
	## target with the parcel's slot there. A stop for any reason but budget
	## carries nothing; the remainder of a split parcel stays with no carry.
	## The loop ends: an iteration either stops or spends a cost of at least
	## 1 (f is at most 1) from a finite budget.
	var s := world.substance[cell * CellWorld.SLOTS + slot]
	var rho := props.density[s]
	var key := cell * 1024 + s
	var carried := float(carry.get(key, 0.0))
	carry.erase(key)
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
				carry[cur * 1024 + s] = left
			break
		budget -= cost
		var q := world.amount[cur * CellWorld.SLOTS + cur_slot]
		var q_step := minf(q, field.quantity[u]) * minf(field.perm[cur], field.perm[u])
		if q_step <= GasPass.MOVE_EPS * q:
			break
		if not _exchange(world, props, cur, u, cur_slot, q_step):
			break
		field.refresh_cell(world, props, cur)
		field.refresh_cell(world, props, u)
		sleep.mark_cell(cur)
		sleep.mark_cell(u)
		_exchanged.append(u)
		if field.kind[u] == GasField.KIND_SKY:
			break
		cur = u
		cur_slot = world.find_portion(u, s, CellWorld.OWNER_GAS)
		if cur_slot < 0:
			break


func _exchange(world: CellWorld, props: CellProps, cur: int, u: int, slot: int, q_step: float) -> bool:
	## One step's exchange: q_step of the parcel at slot of cur goes up into u
	## at cur's temperature, and the same quantity of u's gas mix, the
	## fraction q_step / Q_u of every gas portion, comes down into cur at u's
	## temperature. Refused, touching nothing, unless u can take the parcel's
	## substance and cur every substance of the mix: both slot checks run
	## before anything moves, so a refusal has nothing to roll back, and the
	## adds below cannot fail. The mix is read into two local packed arrays
	## first. Removing mass at a cell's own temperature leaves its temperature
	## unchanged, so the two add_with_energy calls carry exactly the parcel's
	## and the mix's energies. Returns whether the exchange happened.
	var i := cur * CellWorld.SLOTS + slot
	var s := world.substance[i]
	if not world.can_take(u, PackedInt32Array([s]), CellWorld.OWNER_GAS):
		return false
	var mix_subs := PackedInt32Array()
	var mix_amounts := PackedFloat32Array()
	var base_u := u * CellWorld.SLOTS
	var q_u := 0.0
	for t in range(world.count[u]):
		var j := base_u + t
		if world.owner[j] == CellWorld.OWNER_GAS:
			mix_subs.append(world.substance[j])
			mix_amounts.append(world.amount[j])
			q_u += world.amount[j]
	if q_u <= 0.0 or not world.can_take(cur, mix_subs, CellWorld.OWNER_GAS):
		return false
	var t_cur := world.temperature[cur]
	var t_u := world.temperature[u]
	var frac := q_step / q_u
	for t in range(world.count[u]):
		var j := base_u + t
		if world.owner[j] == CellWorld.OWNER_GAS:
			world.amount[j] -= world.amount[j] * frac
	world.amount[i] -= q_step
	for m in range(mix_subs.size()):
		world.add_with_energy(cur, mix_subs[m], mix_amounts[m] * frac, CellWorld.OWNER_GAS, t_u, props)
	world.add_with_energy(u, s, q_step, CellWorld.OWNER_GAS, t_cur, props)
	return true
