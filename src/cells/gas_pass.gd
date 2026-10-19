class_name GasPass
extends RefCounted
## Moves atmosphere gas between cells by pressure, buoyancy and diffusion
## (spec 6.5), turns trapped gas into spawn requests and relaxes open-sky cells.
## Pairs are visited once from the left or upper cell; a pair whose other cell
## sleeps is visited from the active one. Every cell whose quantity or
## temperature changes is marked for chunk sleeping, and the heat pass also
## visits transport-active chunks, so warm gas carried into a heat-sleeping
## chunk conducts there next tick (spec 6.7).

## Floor of the room a cell's gas is squeezed into, so pressure stays finite.
const R_MIN := 0.05
## Quantity per second moved per unit of pressure difference (spec 6.5).
const PRESSURE_RATE := 2.0
## Fraction per second of a portion that climbs or sinks at full buoyancy.
const BUOY_RATE := 2.0
## Fraction per second of the smaller quantity exchanged per unit of mole
## fraction difference; well below BUOY_RATE so a light gas still stratifies.
const DIFF_RATE := 0.2
## Fraction per second by which open-sky cells relax toward ambient air.
const SKY_RATE := 5.0
## Offset from the cell temperature scale to absolute temperature.
const T_ZERO := 273.0
## No exchange moves more than this fraction of a cell's quantity per tick.
const CAP := 0.25
## A pressure exchange moves at most this fraction of the transfer that would
## equalise the pair's pressures (spec 6.5): a quarter, the clamp of spec 7.2,
## so four neighbours cannot push a cell past any of them and the explicit
## step stays stable for nearly full cells, whose room is near R_MIN.
const EQUALISE_FRACTION := 0.25
## Pressure differences below this, half a percent of ambient, drive no
## exchange, so a settled field stops marking chunks; the analogue of
## HeatPass.HEAT_EPS.
const PRESSURE_EPS := 0.005
## Churn threshold, one part in 1e5 of the portion a move comes from: smaller
## moves are skipped, larger ones go through however small the portion, so a
## trace keeps spreading until compact() drops it. Sky relaxation uses it as
## the absolute change below which a cell is not marked.
const MOVE_EPS := 1e-5
## Speed of a rising gas parcel at full lift, in cells per second (gas design
## 4.4): a parcel climbs RISE_SPEED * lift * dt cells a tick, whole cells at a
## time, with the fraction left over carried to the next tick.
const RISE_SPEED := 100.0
## Fraction per second of the equalising transfer a pile link moves at
## permeability 1 (gas design 4.3): at TICK_DT it reaches the EQUALISE_FRACTION
## clamp, so a fully permeable pile passes the quarter per tick plan 1 allowed;
## a lower permeability throttles the link and 0 seals it.
const PORE_RATE := 2.5

## Scan direction, toggled each run: x ascending when false, descending when true.
var flip := false


static func tau(world: CellWorld, cell: int) -> float:
	## Ambient absolute temperature over the cell's: below 1 when hot.
	return (CellWorld.T_AMBIENT + T_ZERO) / (world.temperature[cell] + T_ZERO)


static func capacity(world: CellWorld, cell: int) -> float:
	## Quantity at which the cell's gas has pressure 1: the room, at least
	## R_MIN, at absolute temperature relative to ambient. pressure() and the
	## equalising transfer of _pair are both derived from it.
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
	## One gas tick: the right and down pair of every active, non-wall cell,
	## the left and up pairs that cross in from sleeping chunks, trapping and
	## compaction per cell, then sky relaxation. Appends gas spawn requests.
	flip = not flip
	for y in range(world.height):
		for xi in range(world.width):
			var x := (world.width - 1 - xi) if flip else xi
			var cell := world.idx(x, y)
			if world.mask[cell] == CellWorld.MASK_WALL or not sleep.is_active(cell):
				continue
			if x + 1 < world.width:
				_pair(world, props, sleep, cell, cell + 1, false, dt)
			if y + 1 < world.height:
				_pair(world, props, sleep, cell, cell + world.width, true, dt)
			if x > 0 and not sleep.is_active(cell - 1):
				_pair(world, props, sleep, cell - 1, cell, false, dt)
			if y > 0 and not sleep.is_active(cell - world.width):
				_pair(world, props, sleep, cell - world.width, cell, true, dt)
			_trap(world, sleep, cell)
			world.compact(cell)
	for cell in sky_cells:
		_relax_sky(world, props, sleep, cell, dt)


func _closed(world: CellWorld, cell: int) -> bool:
	## A cell with no room that holds liquid takes no gas.
	return world.room(cell) <= CellWorld.AMOUNT_EPS and world.liquid_amount(cell) >= CellWorld.LIQ_MIN


func _pair(world: CellWorld, props: CellProps, sleep: ChunkSleep, a: int, b: int, vertical: bool, dt: float) -> void:
	## a is the left or upper cell, b the right or lower one.
	if world.mask[a] == CellWorld.MASK_WALL or world.mask[b] == CellWorld.MASK_WALL:
		return
	var qa := world.gas_quantity(a)
	var qb := world.gas_quantity(b)
	if qa <= CellWorld.AMOUNT_EPS and qb <= CellWorld.AMOUNT_EPS:
		return
	var a_closed := _closed(world, a)
	var b_closed := _closed(world, b)
	var ca := capacity(world, a)
	var cb := capacity(world, b)
	var dp := qa / ca - qb / cb
	if absf(dp) >= PRESSURE_EPS:
		var flux := PRESSURE_RATE * dp * dt
		# The transfer that would equalise the pair's pressures, signed like dp.
		var q_eq := dp / (1.0 / ca + 1.0 / cb)
		if flux > 0.0 and qa > CellWorld.AMOUNT_EPS and not b_closed:
			_move_fraction(world, props, sleep, a, b, _pressure_move(flux, qa, q_eq) / qa)
		elif flux < 0.0 and qb > CellWorld.AMOUNT_EPS and not a_closed:
			_move_fraction(world, props, sleep, b, a, _pressure_move(-flux, qb, -q_eq) / qb)
	if a_closed or b_closed:
		return
	if vertical:
		_buoyancy(world, props, sleep, a, b, dt)
	_diffusion(world, props, sleep, a, b, dt)


static func _pressure_move(flux: float, q_src: float, q_eq: float) -> float:
	## Quantity one pressure exchange moves (spec 6.5): the flux, at most CAP of
	## the source and at most EQUALISE_FRACTION of the equalising transfer. The
	## last bound keeps the explicit step stable; it never exceeds the CAP
	## bound, since q_eq is below the source quantity.
	return minf(minf(flux, CAP * q_src), EQUALISE_FRACTION * q_eq)


func _move_fraction(world: CellWorld, props: CellProps, sleep: ChunkSleep, src: int, dst: int, frac: float) -> void:
	## Moves this fraction of every gas portion of src into dst, with its energy.
	if frac <= 0.0:
		return
	var n := world.count[src]
	var moved := 0.0
	for s in range(n):
		var i := src * CellWorld.SLOTS + s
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


func _buoyancy(world: CellWorld, props: CellProps, sleep: ChunkSleep, u: int, l: int, dt: float) -> void:
	## Per substance: lighter gas in the lower cell climbs and heavier gas in the
	## upper cell sinks, each judged against the other cell's mean density.
	var d_u := density_index(world, props, u)
	var d_l := density_index(world, props, l)
	var tau_u := tau(world, u)
	var tau_l := tau(world, l)
	var moved := 0.0
	if d_u > CellWorld.AMOUNT_EPS:
		var n_l := world.count[l]
		for s in range(n_l):
			var i := l * CellWorld.SLOTS + s
			if world.owner[i] != CellWorld.OWNER_GAS:
				continue
			var lift := clampf((d_u - props.density[world.substance[i]] * tau_l) / d_u, 0.0, 1.0)
			var q := minf(BUOY_RATE * dt * lift, CAP) * world.amount[i]
			if q > MOVE_EPS * world.amount[i] and world.move_amount(l, s, u, q, props) >= 0:
				moved += q
	if d_l > CellWorld.AMOUNT_EPS:
		var n_u := world.count[u]
		for s in range(n_u):
			var i := u * CellWorld.SLOTS + s
			if world.owner[i] != CellWorld.OWNER_GAS:
				continue
			var sink := clampf((props.density[world.substance[i]] * tau_u - d_l) / d_l, 0.0, 1.0)
			var q := minf(BUOY_RATE * dt * sink, CAP) * world.amount[i]
			if q > MOVE_EPS * world.amount[i] and world.move_amount(u, s, l, q, props) >= 0:
				moved += q
	if moved > 0.0:
		sleep.mark_cell(u)
		sleep.mark_cell(l)
	world.compact(u)
	world.compact(l)


func _diffusion(world: CellWorld, props: CellProps, sleep: ChunkSleep, a: int, b: int, dt: float) -> void:
	## Mixes composition toward equal mole fractions without net quantity flow.
	var qa := world.gas_quantity(a)
	var qb := world.gas_quantity(b)
	if qa <= CellWorld.AMOUNT_EPS or qb <= CellWorld.AMOUNT_EPS:
		return
	var qmin := minf(qa, qb)
	var subs := PackedInt32Array()
	_collect_gas_substances(world, a, subs)
	_collect_gas_substances(world, b, subs)
	var moved := 0.0
	for sub in subs:
		var qa_s := _gas_of(world, a, sub)
		var qb_s := _gas_of(world, b, sub)
		var xa := qa_s / qa
		var xb := qb_s / qb
		var d := DIFF_RATE * (xa - xb) * dt * qmin
		if d > MOVE_EPS * qa_s:
			moved += _move_substance(world, props, a, b, sub, minf(d, CAP * qa_s))
		elif d < -MOVE_EPS * qb_s:
			moved += _move_substance(world, props, b, a, sub, minf(-d, CAP * qb_s))
	if moved > 0.0:
		sleep.mark_cell(a)
		sleep.mark_cell(b)
	world.compact(a)
	world.compact(b)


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


func _trap(world: CellWorld, sleep: ChunkSleep, cell: int) -> void:
	## Gas in a cell with no room and liquid becomes solver particles (spec 6.5):
	## one request per gas substance with that substance's quantity, so nothing
	## is relabelled (spec 13.3). Dust at or below AMOUNT_EPS is left to compact().
	if not _closed(world, cell):
		return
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


func _relax_sky(world: CellWorld, props: CellProps, sleep: ChunkSleep, cell: int, dt: float) -> void:
	## Open-sky cells drift toward one unit of ambient air at ambient temperature.
	var rate := minf(1.0, SKY_RATE * dt)
	var base := cell * CellWorld.SLOTS
	var changed := 0.0
	var has_air := false
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] != CellWorld.OWNER_GAS:
			continue
		var delta: float
		if world.substance[i] == props.air_id:
			has_air = true
			delta = (1.0 - world.amount[i]) * rate
		else:
			delta = -world.amount[i] * rate
		world.amount[i] += delta
		changed += absf(delta)
	if not has_air and props.air_id > 0:
		world.add_portion(cell, props.air_id, rate, CellWorld.OWNER_GAS)
		changed += rate
	var t_delta := (CellWorld.T_AMBIENT - world.temperature[cell]) * rate
	world.temperature[cell] += t_delta
	changed += absf(t_delta)
	world.compact(cell)
	if changed > MOVE_EPS:
		sleep.mark_cell(cell)
