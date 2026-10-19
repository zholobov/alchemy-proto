class_name GasPass
extends RefCounted
## One gas tick over the cell world (gas design 4.5): the field snapshot,
## pile links, buoyant advection, diffusion, trapping, pooling and the sky
## reset, in that order, each step reading one consistent state. GasField
## holds the per-cell caches and the bodies, GasPooling levels the bodies and
## GasAdvection walks the parcels; this class keeps the definitions (tau,
## capacity, pressure, density index) and the constants, the run order, the
## two flux-list transports (links and diffusion), the trap and the sky reset
## with its GasLedger entries. Every cell a step changes is marked for chunk
## sleeping and touched for the field, and each tick ends with the touched
## cells refreshed, so no stale cache survives into the next tick.

## Floor of the room a cell's gas is squeezed into, so pressure stays finite.
const R_MIN := 0.05
## Offset from the cell temperature scale to absolute temperature.
const T_ZERO := 273.0
## Fraction per second of the smaller quantity of a pair exchanged by
## diffusion per unit of mole fraction difference (design 4.4).
const DIFF_RATE := 0.2
## Fraction per second of the equalising transfer a pile link moves at
## permeability 1 (design 4.3): at TICK_DT it reaches the EQUALISE_FRACTION
## clamp, so a fully permeable pile passes the quarter per tick plan 1
## allowed; a lower permeability throttles the link and 0 seals it.
const PORE_RATE := 2.5
## Speed of a rising gas parcel at full lift, in cells per second (design
## 4.4): a parcel climbs RISE_SPEED * lift * dt cells a tick, whole cells at a
## time, with the fraction left over carried to the next tick.
const RISE_SPEED := 100.0
## A link moves at most this fraction of the transfer that would equalise the
## pair's pressures (design 4.3): a quarter, so four neighbours cannot push a
## cell past any of them and the explicit step stays stable for full cells,
## whose capacity is near R_MIN.
const EQUALISE_FRACTION := 0.25
## Pressure differences below this, half a percent of ambient, drive no link,
## and pooling leaves a body whose every cell is within this fraction of its
## target, so a settled field stops marking chunks; the analogue of
## HeatPass.HEAT_EPS.
const PRESSURE_EPS := 0.005
## Churn threshold, one part in 1e5 of the portion a move comes from: smaller
## moves are skipped, larger ones go through however small the portion, so a
## trace keeps spreading until compact() drops it. The sky reset uses it as
## the absolute change below which a cell is not marked.
const MOVE_EPS := 1e-5

## Per-cell caches and bodies of the world the pass last ran on: null until
## the first run, rebuilt with the two steps below when a world of another
## size arrives.
var field: GasField = null
## The buoyant advection step, with its per-cell carries.
var advection := GasAdvection.new()
## The body levelling step.
var pooling := GasPooling.new()
## What left and entered through the sky this tick; cleared by every run.
var ledger := GasLedger.new()

## Cells of the active chunks, rows top-down and x ascending, listed by the
## snapshot for the tick's sweeps.
var _active_cells := PackedInt32Array()
## The flux list of the step being applied, one entry per move: source cell,
## destination cell, substance (-1 for the source's whole mix) and quantity.
var _src := PackedInt32Array()
var _dst := PackedInt32Array()
var _sub := PackedInt32Array()
var _qty := PackedFloat64Array()
## Substance ids of the pair being diffused, each once.
var _union := PackedInt32Array()


static func tau(world: CellWorld, cell: int) -> float:
	## Ambient absolute temperature over the cell's: below 1 when hot.
	return (CellWorld.T_AMBIENT + T_ZERO) / (world.temperature[cell] + T_ZERO)


static func capacity(world: CellWorld, cell: int) -> float:
	## Quantity at which the cell's gas has pressure 1: the room, at least
	## R_MIN, at absolute temperature relative to ambient. pressure() and the
	## equalising transfer of the links are both derived from it.
	return maxf(world.room(cell), R_MIN) * tau(world, cell)


static func pressure(world: CellWorld, cell: int) -> float:
	## Quantity over capacity, so one unit of ambient air in an empty cell has
	## pressure 1.
	return world.gas_quantity(cell) / capacity(world, cell)


static func density_index(world: CellWorld, props: CellProps, cell: int) -> float:
	## Mean reference density of the cell's gas mix per unit quantity, corrected
	## to ambient temperature; 0 when the cell holds no gas. Differences in
	## quantity are pressure's business and do not enter here.
	var q := 0.0
	var m := 0.0
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] == CellWorld.OWNER_GAS:
			q += world.amount[i]
			m += world.amount[i] * props.density[world.substance[i]]
	if q <= CellWorld.AMOUNT_EPS:
		return 0.0
	return m / q * tau(world, cell)


func run(world: CellWorld, props: CellProps, sky_cells: PackedInt32Array, sleep: ChunkSleep, dt: float) -> void:
	## One gas tick (design 4.5): the ledger is cleared; a new world gets a
	## field refreshed whole, with a fresh advection and pooling; nothing
	## happens while no chunk is active. Then the snapshot of the active and
	## changed chunks, the pile links, advection, diffusion, trapping, a
	## refresh of the touched cells, pooling, the sky reset and a last
	## refresh. Appends gas spawn requests for closed cells.
	ledger.clear()
	if field == null or field.cell_count != world.cell_count:
		field = GasField.new(world)
		advection = GasAdvection.new()
		pooling = GasPooling.new()
		field.refresh_all(world, props)
	if sleep.active_count() == 0:
		return
	_snapshot(world, props, sleep)
	_links(world, props, sleep, dt)
	advection.run(world, props, field, sleep, dt)
	_diffusion(world, props, sleep, dt)
	_trap_closed(world, sleep)
	field.refresh_touched(world, props)
	pooling.run(world, props, field, sleep, ledger)
	_reset_sky(world, props, sky_cells, sleep)
	field.refresh_touched(world, props)


func _snapshot(world: CellWorld, props: CellProps, sleep: ChunkSleep) -> void:
	## Step 1 of the tick (design 4.1): refreshes every cell of every chunk
	## that is active (marked last tick, the sandbox's paint included) or
	## changed (this tick's heat and powder marks), lists the active chunks'
	## cells for the sweeps, rows top-down and x ascending, and rebuilds the
	## bodies when a refresh changed a kind.
	field.begin_tick()
	_active_cells.clear()
	var w := world.width
	for y in range(world.height):
		var row := y * w
		var chunk_row := int(float(y) / float(CellWorld.CHUNK)) * sleep.chunks_x
		for cx in range(sleep.chunks_x):
			var c := chunk_row + cx
			var active := sleep.active[c] == 1
			if not active and sleep.changed[c] == 0:
				continue
			var x_end := mini((cx + 1) * CellWorld.CHUNK, w)
			for x in range(cx * CellWorld.CHUNK, x_end):
				var cell := row + x
				field.refresh_cell(world, props, cell)
				if active:
					_active_cells.append(cell)
	if field.kinds_changed:
		field.rebuild_bodies(world)


func _clear_fluxes() -> void:
	## Empties the flux list for the next step.
	_src.clear()
	_dst.clear()
	_sub.clear()
	_qty.clear()


func _push(src: int, dst: int, sub: int, q: float) -> void:
	## Lists one move of q from src to dst: of substance sub, or of the whole
	## gas mix when sub is -1.
	_src.append(src)
	_dst.append(dst)
	_sub.append(sub)
	_qty.append(q)


func _links(world: CellWorld, props: CellProps, sleep: ChunkSleep, dt: float) -> void:
	## Step 2 (design 4.3): lists every pile link once from the snapshot, then
	## applies the list and refreshes the touched cells. From each active free
	## or pile cell c and each in-bounds 4-neighbour n (right, down, left, up)
	## of kind free or pile: a pile c pairs with a free n always, and with a
	## pile n when n is right or down of c or n's chunk sleeps; a free c pairs
	## with a pile n only when n's chunk sleeps. Free-free pairs are pooling's.
	## Each listed quantity is moved whole, as a fraction of the source's live
	## gas quantity, so a cell feeding several links gives each its own flux.
	_clear_fluxes()
	var w := world.width
	for cell in _active_cells:
		var kc := field.kind[cell]
		if kc != GasField.KIND_FREE and kc != GasField.KIND_PILE:
			continue
		var x := cell % w
		if x + 1 < w:
			_list_link(sleep, cell, cell + 1, kc, true, dt)
		if cell + w < field.cell_count:
			_list_link(sleep, cell, cell + w, kc, true, dt)
		if x > 0:
			_list_link(sleep, cell, cell - 1, kc, false, dt)
		if cell >= w:
			_list_link(sleep, cell, cell - w, kc, false, dt)
	for k in range(_src.size()):
		var src := _src[k]
		var dst := _dst[k]
		var q_src := world.gas_quantity(src)
		if q_src <= CellWorld.AMOUNT_EPS:
			continue
		_move_fraction(world, props, sleep, src, dst, _qty[k] / q_src)
		field.touch(src)
		field.touch(dst)
	field.refresh_touched(world, props)


func _list_link(sleep: ChunkSleep, c: int, n: int, kc: int, forward: bool, dt: float) -> void:
	## Lists the link c-n when the pair rule of _links emits it from c
	## (forward: n is right or down of c) and the snapshot moves something: the
	## pair permeability is the smaller of the two, 0 sealing the link; a
	## pressure difference under PRESSURE_EPS is left alone; else the quantity
	## is min(perm * PORE_RATE * dt, EQUALISE_FRACTION) of the equalising
	## transfer q_eq = dp / (1 / C_c + 1 / C_n), listed from the higher
	## pressure to the lower.
	var kn := field.kind[n]
	if kn != GasField.KIND_FREE and kn != GasField.KIND_PILE:
		return
	var listed: bool
	if kc == GasField.KIND_PILE:
		listed = kn == GasField.KIND_FREE or forward or not sleep.is_active(n)
	else:
		listed = kn == GasField.KIND_PILE and not sleep.is_active(n)
	if not listed:
		return
	var perm_pair := minf(field.perm[c], field.perm[n])
	if perm_pair <= 0.0:
		return
	var dp := field.pressure(c) - field.pressure(n)
	if absf(dp) < PRESSURE_EPS:
		return
	var q_eq := dp / (1.0 / field.capacity[c] + 1.0 / field.capacity[n])
	var q := minf(perm_pair * PORE_RATE * dt, EQUALISE_FRACTION) * q_eq
	if q > 0.0:
		_push(c, n, -1, q)
	else:
		_push(n, c, -1, -q)


func _move_fraction(world: CellWorld, props: CellProps, sleep: ChunkSleep, src: int, dst: int, frac: float) -> void:
	## Moves this fraction of every gas portion of src into dst with its
	## energy, skipping shares at or below MOVE_EPS of their portion; marks
	## and compacts both cells when something moved.
	if frac <= 0.0:
		return
	var base := src * CellWorld.SLOTS
	var moved := 0.0
	for s in range(world.count[src]):
		var i := base + s
		if world.owner[i] != CellWorld.OWNER_GAS:
			continue
		var q := world.amount[i] * frac
		if q <= MOVE_EPS * world.amount[i]:
			continue
		if world.move_amount(src, s, dst, q, props) >= 0:
			moved += q
	if moved > 0.0:
		sleep.mark_cell(src)
		sleep.mark_cell(dst)
		world.compact(src)
		world.compact(dst)


static func _diffuses(k: int) -> bool:
	## Whether a cell of kind k takes part in diffusion: free, pile or sky.
	return k == GasField.KIND_FREE or k == GasField.KIND_PILE or k == GasField.KIND_SKY


func _diffusion(world: CellWorld, props: CellProps, sleep: ChunkSleep, dt: float) -> void:
	## Step 4 (design 4.4): lists the diffusion fluxes of every pair with an
	## active cell from the live world, then applies them. Pairs are generated
	## as plan 1 did: right and down from each active cell, left and up when
	## that neighbour's chunk sleeps; both cells free, pile or sky. A flux that
	## moved marks, compacts and touches both cells.
	_clear_fluxes()
	var w := world.width
	for cell in _active_cells:
		if not _diffuses(field.kind[cell]):
			continue
		var x := cell % w
		if x + 1 < w:
			_list_diffusion(world, cell, cell + 1, dt)
		if cell + w < field.cell_count:
			_list_diffusion(world, cell, cell + w, dt)
		if x > 0 and not sleep.is_active(cell - 1):
			_list_diffusion(world, cell - 1, cell, dt)
		if cell >= w and not sleep.is_active(cell - w):
			_list_diffusion(world, cell - w, cell, dt)
	for k in range(_src.size()):
		var src := _src[k]
		var dst := _dst[k]
		if _move_substance(world, props, src, dst, _sub[k], _qty[k]) > 0.0:
			sleep.mark_cell(src)
			sleep.mark_cell(dst)
			world.compact(src)
			world.compact(dst)
			field.touch(src)
			field.touch(dst)


func _list_diffusion(world: CellWorld, a: int, b: int, dt: float) -> void:
	## Lists the diffusion fluxes of the pair a-b (a the left or upper cell).
	## The pair permeability scales the flux and 0 blocks it; a pair whose two
	## cells each hold a single gas portion of the same substance has nothing
	## to mix and is skipped before any quantity is read; a cell without gas
	## takes no part. Per substance of the union d = DIFF_RATE * (x_a - x_b) *
	## dt * min(Q_a, Q_b) * perm_pair, listed from a to b when d exceeds
	## MOVE_EPS of a's portion and from b to a when -d exceeds MOVE_EPS of b's.
	if not _diffuses(field.kind[a]) or not _diffuses(field.kind[b]):
		return
	var perm_pair := minf(field.perm[a], field.perm[b])
	if perm_pair <= 0.0:
		return
	var sole_a := _sole_gas(world, a)
	if sole_a >= 0 and sole_a == _sole_gas(world, b):
		return
	var qa := world.gas_quantity(a)
	var qb := world.gas_quantity(b)
	if qa <= CellWorld.AMOUNT_EPS or qb <= CellWorld.AMOUNT_EPS:
		return
	var scale := DIFF_RATE * dt * minf(qa, qb) * perm_pair
	_union.clear()
	_collect_gas_substances(world, a, _union)
	_collect_gas_substances(world, b, _union)
	for sub in _union:
		var qa_s := _gas_of(world, a, sub)
		var qb_s := _gas_of(world, b, sub)
		var d := scale * (qa_s / qa - qb_s / qb)
		if d > MOVE_EPS * qa_s:
			_push(a, b, sub, d)
		elif d < -MOVE_EPS * qb_s:
			_push(b, a, sub, -d)


static func _sole_gas(world: CellWorld, cell: int) -> int:
	## The substance of the cell's one gas portion, or -1 when it holds none
	## or several; reads no amount.
	var found := -1
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] == CellWorld.OWNER_GAS:
			if found >= 0:
				return -1
			found = world.substance[i]
	return found


func _collect_gas_substances(world: CellWorld, cell: int, out: PackedInt32Array) -> void:
	## Appends the cell's gas substance ids to out, once each.
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] == CellWorld.OWNER_GAS and not out.has(world.substance[i]):
			out.append(world.substance[i])


func _gas_of(world: CellWorld, cell: int, sub: int) -> float:
	## Quantity of one gas substance in cell, 0 when absent.
	var s := world.find_portion(cell, sub, CellWorld.OWNER_GAS)
	return 0.0 if s < 0 else world.amount[cell * CellWorld.SLOTS + s]


func _move_substance(world: CellWorld, props: CellProps, src: int, dst: int, sub: int, q: float) -> float:
	## Moves q of one gas substance with its energy; returns what moved.
	var s := world.find_portion(src, sub, CellWorld.OWNER_GAS)
	if s < 0 or q <= 0.0:
		return 0.0
	return q if world.move_amount(src, s, dst, q, props) >= 0 else 0.0


func _trap_closed(world: CellWorld, sleep: ChunkSleep) -> void:
	## Step 5: every active cell of kind closed hands its gas to the liquid
	## solver as spawn requests; a cell that gave something is touched, so the
	## refresh drops its emptied portions.
	for cell in _active_cells:
		if field.kind[cell] == GasField.KIND_CLOSED and _trap(world, sleep, cell):
			field.touch(cell)


func _trap(world: CellWorld, sleep: ChunkSleep, cell: int) -> bool:
	## Gas in a closed cell becomes solver particles (spec 6.5): one request per
	## gas substance with that substance's quantity, so nothing is relabelled
	## (spec 13.3); the cell is marked when it gave something. Dust at or below
	## AMOUNT_EPS is left to the refresh. Returns whether anything was trapped.
	var trapped := false
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] != CellWorld.OWNER_GAS or world.amount[i] <= CellWorld.AMOUNT_EPS:
			continue
		world.spawn_requests.append({
			"cell": cell, "substance": world.substance[i], "kind": CellWorld.KIND_GAS,
			"amount": world.amount[i], "temperature": world.temperature[cell],
		})
		world.amount[i] = 0.0
		trapped = true
	if trapped:
		sleep.mark_cell(cell)
	return trapped


func _reset_sky(world: CellWorld, props: CellProps, sky_cells: PackedInt32Array, sleep: ChunkSleep) -> void:
	## Step 7 (design 4.2): every listed cell is rewritten to exactly one unit
	## of air at T_AMBIENT (to no gas at all when props has no air), and the
	## ledger books the difference, not the content: per gas portion the
	## amount minus its target (1 for air, 0 otherwise) is the net that left,
	## with its energy at the cell's temperature, or that entered, as ambient
	## air; a missing air portion counts 1 entered. The remaining energy
	## change, the retained matter cooling or warming to ambient, is booked as
	## energy alone, so energy_net() is exactly the cell's energy before minus
	## after. A cell is marked when the summed absolute net exceeds MOVE_EPS
	## or its temperature changed by more than MOVE_EPS, and touched whenever
	## anything changed.
	var air := props.air_id
	var cp_air := 0.0 if air == 0 else props.density[air] * props.heat_capacity[air]
	for cell in sky_cells:
		var t := world.temperature[cell]
		var e_before := world.thermal_mass_raw(cell, props) * t
		var e_left := 0.0
		var e_entered := 0.0
		var net_abs := 0.0
		var has_air := false
		var base := cell * CellWorld.SLOTS
		for s in range(world.count[cell]):
			var i := base + s
			if world.owner[i] != CellWorld.OWNER_GAS:
				continue
			var sub := world.substance[i]
			var target := 1.0 if sub == air else 0.0
			var net := world.amount[i] - target
			if sub == air:
				has_air = true
			if net > 0.0:
				var e_out := net * props.density[sub] * props.heat_capacity[sub] * t
				ledger.add_left(sub, net, e_out)
				e_left += e_out
			elif net < 0.0:
				var e_in := -net * cp_air * CellWorld.T_AMBIENT
				ledger.add_entered(sub, -net, e_in)
				e_entered += e_in
			net_abs += absf(net)
			world.amount[i] = target
		world.compact(cell)
		if not has_air and air > 0 and world.add_portion(cell, air, 1.0, CellWorld.OWNER_GAS) >= 0:
			var e_in := cp_air * CellWorld.T_AMBIENT
			ledger.add_entered(air, 1.0, e_in)
			e_entered += e_in
			net_abs += 1.0
		world.temperature[cell] = CellWorld.T_AMBIENT
		var e_after := world.thermal_mass_raw(cell, props) * CellWorld.T_AMBIENT
		var residual := e_before - e_after - e_left + e_entered
		if residual > 0.0:
			ledger.energy_left += residual
		elif residual < 0.0:
			ledger.energy_entered -= residual
		var t_change := absf(t - CellWorld.T_AMBIENT)
		if net_abs > MOVE_EPS or t_change > MOVE_EPS:
			sleep.mark_cell(cell)
		if net_abs > 0.0 or t_change > 0.0:
			field.touch(cell)
