class_name GasPassF
extends RefCounted
## One gas tick over the cell world (gas design 4.5): the field snapshot,
## pile links, buoyant advection, diffusion, trapping, pooling and the sky
## reset, in that order, each step reading one consistent state. GasFieldF
## holds the per-cell caches and the bodies, GasPoolingF levels the bodies and
## GasAdvectionF walks the parcels; this class keeps the definitions (tau,
## capacity, pressure, density index) and the constants, the run order, the
## two flux-list transports (links and diffusion), the trap and the sky reset
## with its GasLedgerF entries. Every cell a step changes is marked for chunk
## sleeping and touched for the field, and each tick ends with the touched
## cells refreshed, so no stale cache survives into the next tick. The
## scratch lists are members with fill counts, grown only upward (ruling
## R28).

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
## HeatPassF.HEAT_EPS.
const PRESSURE_EPS := 0.005
## Churn threshold, one part in 1e5 of the portion a move comes from: smaller
## moves are skipped, larger ones go through however small the portion, so a
## trace keeps spreading until compact() drops it. The sky reset uses it as
## the absolute change below which a cell is not marked.
const MOVE_EPS := 1e-5

## Per-cell caches and bodies of the world the pass last ran on: null until
## the first run, built afresh with the two steps below when another world
## arrives.
var field: GasFieldF = null
## The buoyant advection step, with its per-cell carries; null until the
## first run.
var advection: GasAdvectionF = null
## The body levelling step; null until the first run.
var pooling: GasPoolingF = null
## What left and entered through the sky this tick; cleared by every run.
var ledger := GasLedgerF.new()
## The world the field, advection and pooling were built for, told apart by
## identity, not size: a run on another world builds all three again.
var _world: CellWorldF = null

## Cells of the active chunks, rows top-down and x ascending, listed by the
## snapshot for the tick's sweeps; _active_n filled.
var _active_cells := PackedInt32Array()
var _active_n := 0
## The flux list of the step being applied, one entry per move: source cell,
## destination cell, substance (-1 for the source's whole mix) and quantity;
## _flux_n filled.
var _src := PackedInt32Array()
var _dst := PackedInt32Array()
var _sub := PackedInt32Array()
var _qty := PackedFloat64Array()
var _flux_n := 0
## The gas slots of the pair being diffused, one scan per cell: substance,
## amount and solvent of each gas-owned slot in slot order, side 0 (cell a)
## at offset 0 and side 1 (cell b) at offset SLOTS; _tab_n per side.
var _tab_sub := PackedInt32Array()
var _tab_amt := PackedFloat64Array()
var _tab_solv := PackedInt32Array()
var _tab_n := PackedInt32Array([0, 0])
## Substance ids of the pair being diffused, each once; _union_n filled.
var _union := PackedInt32Array()
var _union_n := 0


static func tau(world: CellWorldF, cell: int) -> float:
	## Ambient absolute temperature over the cell's: below 1 when hot.
	return (CellWorldF.T_AMBIENT + T_ZERO) / (world.temperature[cell] + T_ZERO)


static func capacity(world: CellWorldF, cell: int) -> float:
	## Quantity at which the cell's gas has pressure 1: the room, at least
	## R_MIN, at absolute temperature relative to ambient. pressure() and the
	## equalising transfer of the links are both derived from it.
	return maxf(world.room(cell), R_MIN) * tau(world, cell)


static func pressure(world: CellWorldF, cell: int) -> float:
	## Quantity over capacity, so one unit of ambient air in an empty cell has
	## pressure 1.
	return world.gas_quantity(cell) / capacity(world, cell)


static func density_index(world: CellWorldF, props: CellProps, cell: int) -> float:
	## Mean reference density of the cell's gas mix per unit quantity, corrected
	## to ambient temperature; 0 when the cell holds no gas. Differences in
	## quantity are pressure's business and do not enter here.
	var q := 0.0
	var m := 0.0
	var base := cell * CellWorldF.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] == CellWorldF.OWNER_GAS:
			q += world.amount[i]
			m += world.amount[i] * props.density[world.substance[i]]
	if q <= CellWorldF.AMOUNT_EPS:
		return 0.0
	return m / q * tau(world, cell)


func run(world: CellWorldF, props: CellProps, sky_cells: PackedInt32Array, sleep: ChunkSleep, dt: float) -> void:
	## One gas tick (design 4.5): the ledger is cleared; a new world (another
	## object than the last run's, whatever its size) gets a field refreshed
	## whole, with a fresh advection and pooling; nothing happens while no
	## chunk is active. Then the snapshot of the active and changed chunks,
	## the pile links, advection, diffusion, trapping, a refresh of the
	## touched cells, pooling, the sky reset and a last refresh. Appends gas
	## spawn requests for closed cells.
	ledger.clear()
	if world != _world:
		field = GasFieldF.new(world)
		advection = GasAdvectionF.new()
		pooling = GasPoolingF.new()
		field.refresh_all(world, props)
		_world = world
	if _active_cells.size() < world.cell_count:
		_active_cells.resize(world.cell_count)
	if _tab_sub.size() < 2 * CellWorldF.SLOTS:
		_tab_sub.resize(2 * CellWorldF.SLOTS)
		_tab_amt.resize(2 * CellWorldF.SLOTS)
		_tab_solv.resize(2 * CellWorldF.SLOTS)
		_union.resize(2 * CellWorldF.SLOTS)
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


func _snapshot(world: CellWorldF, props: CellProps, sleep: ChunkSleep) -> void:
	## Step 1 of the tick (design 4.1): refreshes every cell of every chunk
	## that is active (marked last tick, the sandbox's paint included) or
	## changed (this tick's heat and powder marks), lists the active chunks'
	## cells for the sweeps, rows top-down and x ascending, and rebuilds the
	## bodies when a refresh changed a kind.
	field.begin_tick()
	_active_n = 0
	var w := world.width
	for y in range(world.height):
		var row := y * w
		var chunk_row := int(float(y) / float(CellWorldF.CHUNK)) * sleep.chunks_x
		for cx in range(sleep.chunks_x):
			var c := chunk_row + cx
			var active := sleep.active[c] == 1
			if not active and sleep.changed[c] == 0:
				continue
			var x_end := mini((cx + 1) * CellWorldF.CHUNK, w)
			for x in range(cx * CellWorldF.CHUNK, x_end):
				var cell := row + x
				field.refresh_cell(world, props, cell)
				if active:
					_active_cells[_active_n] = cell
					_active_n += 1
	if field.kinds_changed:
		field.rebuild_bodies(world)


func _clear_fluxes() -> void:
	## Empties the flux list for the next step; the buffers are kept.
	_flux_n = 0


func _push(src: int, dst: int, sub: int, q: float) -> void:
	## Lists one move of q from src to dst: of substance sub, or of the whole
	## gas mix when sub is -1. The list grows by doubling and never shrinks.
	if _flux_n == _src.size():
		var n := maxi(64, 2 * _src.size())
		_src.resize(n)
		_dst.resize(n)
		_sub.resize(n)
		_qty.resize(n)
	_src[_flux_n] = src
	_dst[_flux_n] = dst
	_sub[_flux_n] = sub
	_qty[_flux_n] = q
	_flux_n += 1


func _links(world: CellWorldF, props: CellProps, sleep: ChunkSleep, dt: float) -> void:
	## Step 2 (design 4.3): lists every pile link once from the snapshot, then
	## applies the list and refreshes the touched cells. From each active free
	## or pile cell c and each in-bounds 4-neighbour n (right, down, left, up)
	## of kind free or pile: a pile c pairs with a free n always, and with a
	## pile n when n is right or down of c or n's chunk sleeps; a free c pairs
	## with a pile n only when n's chunk sleeps. Free-free pairs are pooling's.
	## Each listed quantity is moved whole, as a fraction of the source's live
	## gas quantity, so a cell feeding several links gives each its own flux;
	## a pair is touched for the refresh only when something moved.
	_clear_fluxes()
	var w := world.width
	for a in range(_active_n):
		var cell := _active_cells[a]
		var kc := field.kind[cell]
		if kc != GasFieldF.KIND_FREE and kc != GasFieldF.KIND_PILE:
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
	for k in range(_flux_n):
		var src := _src[k]
		var dst := _dst[k]
		var q_src := world.gas_quantity(src)
		if q_src <= CellWorldF.AMOUNT_EPS:
			continue
		if _move_fraction(world, props, sleep, src, dst, _qty[k] / q_src):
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
	if kn != GasFieldF.KIND_FREE and kn != GasFieldF.KIND_PILE:
		return
	var listed: bool
	if kc == GasFieldF.KIND_PILE:
		listed = kn == GasFieldF.KIND_FREE or forward or not sleep.is_active(n)
	else:
		listed = kn == GasFieldF.KIND_PILE and not sleep.is_active(n)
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


func _move_fraction(world: CellWorldF, props: CellProps, sleep: ChunkSleep, src: int, dst: int, frac: float) -> bool:
	## Moves this fraction of every gas portion of src into dst with its
	## energy, skipping shares at or below MOVE_EPS of their portion; marks
	## and compacts both cells when something moved. Returns whether it did.
	if frac <= 0.0:
		return false
	var base := src * CellWorldF.SLOTS
	var moved := 0.0
	for s in range(world.count[src]):
		var i := base + s
		if world.owner[i] != CellWorldF.OWNER_GAS:
			continue
		var q := world.amount[i] * frac
		if q <= MOVE_EPS * world.amount[i]:
			continue
		if world.move_amount(src, s, dst, q, props) >= 0:
			moved += q
	if moved <= 0.0:
		return false
	sleep.mark_cell(src)
	sleep.mark_cell(dst)
	world.compact(src)
	world.compact(dst)
	return true


static func _diffuses(k: int) -> bool:
	## Whether a cell of kind k takes part in diffusion: free, pile or sky.
	return k == GasFieldF.KIND_FREE or k == GasFieldF.KIND_PILE or k == GasFieldF.KIND_SKY


func _diffusion(world: CellWorldF, props: CellProps, sleep: ChunkSleep, dt: float) -> void:
	## Step 4 (design 4.4): lists the diffusion fluxes of every pair with an
	## active cell from the live world, then applies them. Pairs are generated
	## as plan 1 did: right and down from each active cell, left and up when
	## that neighbour's chunk sleeps; both cells free, pile or sky. A flux that
	## moved marks, compacts and touches both cells.
	_clear_fluxes()
	var w := world.width
	for a in range(_active_n):
		var cell := _active_cells[a]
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
	for k in range(_flux_n):
		var src := _src[k]
		var dst := _dst[k]
		if _move_substance(world, props, src, dst, _sub[k], _qty[k]) > 0.0:
			sleep.mark_cell(src)
			sleep.mark_cell(dst)
			world.compact(src)
			world.compact(dst)
			field.touch(src)
			field.touch(dst)


func _list_diffusion(world: CellWorldF, a: int, b: int, dt: float) -> void:
	## Lists the diffusion fluxes of the pair a-b (a the left or upper cell).
	## The pair permeability scales the flux and 0 blocks it; a pair whose two
	## cells each hold a single gas portion of the same substance has nothing
	## to mix and is skipped before any quantity is read (the common pair of
	## an atmosphere, two cheap scans); otherwise each cell's gas slots are
	## scanned once into the pair tables (ruling R28), which give the gas
	## quantities, the substance union and each substance's amount; a cell
	## without gas takes no part. Per substance of the union d = DIFF_RATE *
	## (x_a - x_b) * dt * min(Q_a, Q_b) * perm_pair, listed from a to b when
	## d exceeds MOVE_EPS of a's portion and from b to a when -d exceeds
	## MOVE_EPS of b's.
	if not _diffuses(field.kind[a]) or not _diffuses(field.kind[b]):
		return
	var perm_pair := minf(field.perm[a], field.perm[b])
	if perm_pair <= 0.0:
		return
	var sole_a := _sole_gas(world, a)
	if sole_a >= 0 and sole_a == _sole_gas(world, b):
		return
	var qa := _scan_gas(world, a, 0)
	var qb := _scan_gas(world, b, 1)
	if qa <= CellWorldF.AMOUNT_EPS or qb <= CellWorldF.AMOUNT_EPS:
		return
	var scale := DIFF_RATE * dt * minf(qa, qb) * perm_pair
	_union_n = 0
	_collect_union(0)
	_collect_union(1)
	for u in range(_union_n):
		var sub := _union[u]
		var qa_s := _tab_amount(0, sub)
		var qb_s := _tab_amount(1, sub)
		var d := scale * (qa_s / qa - qb_s / qb)
		if d > MOVE_EPS * qa_s:
			_push(a, b, sub, d)
		elif d < -MOVE_EPS * qb_s:
			_push(b, a, sub, -d)


static func _sole_gas(world: CellWorldF, cell: int) -> int:
	## The substance of the cell's one gas portion, or -1 when it holds none
	## or several; reads no amount.
	var found := -1
	var base := cell * CellWorldF.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] == CellWorldF.OWNER_GAS:
			if found >= 0:
				return -1
			found = world.substance[i]
	return found


func _scan_gas(world: CellWorldF, cell: int, side: int) -> float:
	## Fills side's pair table with the cell's gas-owned slots in slot order
	## and returns their quantity, the float64 sum CellWorldF.gas_quantity
	## gives.
	var off := side * CellWorldF.SLOTS
	var n := 0
	var q := 0.0
	var base := cell * CellWorldF.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] != CellWorldF.OWNER_GAS:
			continue
		var a := world.amount[i]
		q += a
		_tab_sub[off + n] = world.substance[i]
		_tab_amt[off + n] = a
		_tab_solv[off + n] = world.solvent[i]
		n += 1
	_tab_n[side] = n
	return q


func _collect_union(side: int) -> void:
	## Appends side's substances to the union, once each, in slot order.
	var off := side * CellWorldF.SLOTS
	for k in range(_tab_n[side]):
		var sub := _tab_sub[off + k]
		var listed := false
		for u in range(_union_n):
			if _union[u] == sub:
				listed = true
				break
		if not listed:
			_union[_union_n] = sub
			_union_n += 1


func _tab_amount(side: int, sub: int) -> float:
	## Amount of sub on side: its first solvent-free gas slot, as
	## CellWorldF.find_portion with the default solvent finds it; 0 when there
	## is none.
	var off := side * CellWorldF.SLOTS
	for k in range(_tab_n[side]):
		if _tab_sub[off + k] == sub and _tab_solv[off + k] == -1:
			return _tab_amt[off + k]
	return 0.0


func _move_substance(world: CellWorldF, props: CellProps, src: int, dst: int, sub: int, q: float) -> float:
	## Moves q of one gas substance with its energy; returns what moved.
	var s := world.find_portion(src, sub, CellWorldF.OWNER_GAS)
	if s < 0 or q <= 0.0:
		return 0.0
	return q if world.move_amount(src, s, dst, q, props) >= 0 else 0.0


func _trap_closed(world: CellWorldF, sleep: ChunkSleep) -> void:
	## Step 5: every active cell of kind closed hands its gas to the liquid
	## solver as spawn requests; a cell that gave something is touched, so the
	## refresh drops its emptied portions.
	for a in range(_active_n):
		var cell := _active_cells[a]
		if field.kind[cell] == GasFieldF.KIND_CLOSED and _trap(world, sleep, cell):
			field.touch(cell)


func _trap(world: CellWorldF, sleep: ChunkSleep, cell: int) -> bool:
	## Gas in a closed cell becomes solver particles (spec 6.5): one request per
	## gas substance with that substance's quantity, so nothing is relabelled
	## (spec 13.3); the cell is marked when it gave something. Dust at or below
	## AMOUNT_EPS is left to the refresh. Returns whether anything was trapped.
	var trapped := false
	var base := cell * CellWorldF.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] != CellWorldF.OWNER_GAS or world.amount[i] <= CellWorldF.AMOUNT_EPS:
			continue
		world.spawn_requests.append({
			"cell": cell, "substance": world.substance[i], "kind": CellWorldF.KIND_GAS,
			"amount": world.amount[i], "temperature": world.temperature[cell],
		})
		world.amount[i] = 0.0
		trapped = true
	if trapped:
		sleep.mark_cell(cell)
	return trapped


func _reset_sky(world: CellWorldF, props: CellProps, sky_cells: PackedInt32Array, sleep: ChunkSleep) -> void:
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
		var base := cell * CellWorldF.SLOTS
		for s in range(world.count[cell]):
			var i := base + s
			if world.owner[i] != CellWorldF.OWNER_GAS:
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
				var e_in := -net * cp_air * CellWorldF.T_AMBIENT
				ledger.add_entered(sub, -net, e_in)
				e_entered += e_in
			net_abs += absf(net)
			world.amount[i] = target
		world.compact(cell)
		if not has_air and air > 0 and world.add_portion(cell, air, 1.0, CellWorldF.OWNER_GAS) >= 0:
			var e_in := cp_air * CellWorldF.T_AMBIENT
			ledger.add_entered(air, 1.0, e_in)
			e_entered += e_in
			net_abs += 1.0
		world.temperature[cell] = CellWorldF.T_AMBIENT
		var e_after := world.thermal_mass_raw(cell, props) * CellWorldF.T_AMBIENT
		var residual := e_before - e_after - e_left + e_entered
		if residual > 0.0:
			ledger.energy_left += residual
		elif residual < 0.0:
			ledger.energy_entered -= residual
		var t_change := absf(t - CellWorldF.T_AMBIENT)
		if net_abs > MOVE_EPS or t_change > MOVE_EPS:
			sleep.mark_cell(cell)
		if net_abs > 0.0 or t_change > 0.0:
			field.touch(cell)
