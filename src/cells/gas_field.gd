class_name GasField
extends RefCounted
## Persistent per-cell gas caches and the bodies of free cells over the
## integer CellWorld (gas design 4.1, 4.2; exact arithmetic design 2026-10-20:
## tau as the ambient energy ratio of 4.3 and the rounding law of 5). Per
## cell: kind, tau, capacity (C), quantity (Q), density (d) and link
## permeability, every number an integer at the FRAC scale, refreshed only
## for the cells a pass touched; per body: the free cells in CSR segments and
## a sky flag, rebuilt only after a refresh changed a kind. The field owns
## the static definitions of tau, capacity and the density index (the float
## gas pass kept them on the pass), so the gas pass, pooling and advection
## read one chain. The gas pass owns one field per world and writes the
## caches through refresh_cell, refresh_list, refresh_touched and
## rebuild_bodies alone; the field never writes the world (R3: a zero-amount
## slot is compacted by the pass that emptied it, not here). Every body here
## is integer-only: products stay in 64 bits, divisions have non-negative
## operands and floor (D1, D4), and each chain is written in its function's
## comment.

const KIND_FREE := 0
const KIND_PILE := 1
const KIND_CLOSED := 2
const KIND_WALL := 3
const KIND_SKY := 4

## FRAC: the pressure difference below which a link does not drive and
## pooling leaves a cell in band, half a percent of ambient as a floored
## quantum count, floor(0.005 * FRAC_ONE) = floor(5242.88) (gas design 4.3,
## 4.7; R4, and R5: physical, so it stays and applies whether or not a chunk
## is visited). Read by GasPooling and GasPass.
const PRESSURE_EPS_Q := 5242

## Cells of the world the field was sized for.
var cell_count: int

## Cell class, a KIND_ code; -1 until the cell's first refresh.
var kind := PackedInt32Array()
## tau_of per cell, FRAC: the energy the cell would hold at ambient over the
## energy it holds; below FRAC_ONE when hot.
var tau := PackedInt64Array()
## capacity_of per cell, FRAC: C, the quantity at which its gas has pressure
## FRAC_ONE.
var capacity := PackedInt64Array()
## Gas quantity per cell, FRAC: Q, the sum of its gas-owned portions.
var quantity := PackedInt64Array()
## density_index_of per cell, FRAC: d, the mean reference density of its gas
## mix times tau; 0 without gas.
var density := PackedInt64Array()
## Link permeability per cell, FRAC (design 4.1): FRAC_ONE free or sky, 0
## wall or closed, the amount-weighted powder permeability of a pile.
var perm := PackedInt64Array()
## The substance of the cell's one gas-owned slot, -1 when it holds none or
## several, the slot counted whatever its amount (GasPass._sole_gas's figure,
## cached by the refresh). Not state: nothing hashes or saves it.
var sole := PackedInt32Array()
## Body label per cell; -1 for every cell that is not free.
var body_of := PackedInt32Array()
## 1 where a free cell has a 4-neighbour of kind sky.
var sky_adjacent := PackedInt32Array()

## Every free cell, grouped by body, in ascending cell order inside a body.
var body_cells := PackedInt32Array()
## Offset of each body's segment in body_cells.
var body_start := PackedInt32Array()
## Number of cells in each body.
var body_size := PackedInt32Array()
## 1 where a body has a sky-adjacent member.
var body_touches_sky := PackedInt32Array()
## Number of bodies the last rebuild found.
var body_count := 0

## Raised by a refresh that changed a cell's kind; cleared by rebuild_bodies.
var kinds_changed := false
## Cells the last rebuild_bodies took from its stack (each free cell once);
## set to 0 at its head. Not state: nothing hashes or saves it.
var flood_cells := 0
## Cells the last refresh_touched handed to refresh_list. Not state:
## nothing hashes or saves it.
var list_refreshed := 0
## Cells touched since the last refresh_touched, each once, in touch order.
var touched := PackedInt32Array()

## Per cell, the tick in which it was listed in touched; 0 when it is not.
var _stamp := PackedInt32Array()
## The current tick, incremented by begin_tick. Starts at 1 so the zero
## stamps of a fresh field match no tick.
var _tick := 1


func _init(world: CellWorld) -> void:
	## Sizes every per-cell array for world. Kinds start at -1 so the first
	## refresh of every cell counts as a kind change; labels start at -1.
	cell_count = world.cell_count
	kind.resize(cell_count)
	kind.fill(-1)
	tau.resize(cell_count)
	capacity.resize(cell_count)
	quantity.resize(cell_count)
	density.resize(cell_count)
	perm.resize(cell_count)
	sole.resize(cell_count)
	sole.fill(-1)
	body_of.resize(cell_count)
	body_of.fill(-1)
	sky_adjacent.resize(cell_count)
	_stamp.resize(cell_count)


static func tau_of(world: CellWorld, cell: int, props: CellProps) -> int:
	## FRAC (design 4.3's tau, ambient over actual): the energy the cell's
	## thermal mass would hold at ambient over the energy it holds, below
	## FRAC_ONE when hot and above it when cold:
	##   cap   = thermal_mass(cell)                          FRAC
	##   e_amb = e_ambient(cap) = (cap * T_AMBIENT_Q) >> 22  ENERGY, floor
	##   tau   = mul_div(e_amb, FRAC_ONE, energy)            FRAC, floor
	## FRAC_ONE when the thermal mass or the energy is 0 (the cell has no
	## temperature and counts as ambient), and exactly FRAC_ONE for a cell
	## created at ambient, whose energy is e_amb itself whatever the floor
	## took; a temperature ratio would put such a cell a hair off one.
	var cap := world.thermal_mass(cell, props)
	var e := world.energy[cell]
	if cap == 0 or e == 0:
		return FixedMath.FRAC_ONE
	return FixedMath.mul_div(world.e_ambient(cap), FixedMath.FRAC_ONE, e)


static func capacity_of(world: CellWorld, cell: int, props: CellProps) -> int:
	## FRAC: the quantity at which the cell's gas has pressure FRAC_ONE, the
	## room floored to R_MIN_Q at the cell's temperature relative to ambient:
	##   capacity = (max(room, R_MIN_Q) * tau) >> FRAC_SHIFT   2^20 * 2^20 -> 2^20, floor
	## pressure and the equalising transfer of the links derive from it.
	return (maxi(world.room(cell), CellWorld.R_MIN_Q) * tau_of(world, cell, props)) >> FixedMath.FRAC_SHIFT


static func density_index_of(world: CellWorld, props: CellProps, cell: int) -> int:
	## FRAC: the mean reference density of the cell's gas mix per unit
	## quantity, corrected to ambient temperature; 0 when the cell holds no
	## gas. Differences in quantity are pressure's business and do not enter:
	##   mass = Σ over gas portions of (amount * density_q) >> FRAC_SHIFT   FRAC, each portion floored (mass_of)
	##   q    = Σ over gas portions of amount                               FRAC
	##   mean = mul_div(mass, FRAC_ONE, q)                                  FRAC, floor
	##   d    = (mean * tau) >> FRAC_SHIFT                                  FRAC, floor
	var q := 0
	var mass := 0
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] == CellWorld.OWNER_GAS:
			q += world.amount[i]
			mass += world.mass_of(world.amount[i], world.substance[i], props)
	return _density_from(mass, q, tau_of(world, cell, props))


static func kind_of(world: CellWorld, props: CellProps, cell: int) -> int:
	## Cell class (design 4.1), in precedence: wall and sky by mask; closed
	## when the room is gone and the liquid figure reaches LIQ_MIN_Q, the
	## figure being liquid_amount, which counts no bubbles (liquids design
	## 7.4, builder check 2: the closed rule reads the quantity the solver's
	## free-surface rule reads, so a bubble is not trapped and freed by
	## turns; a bubble takes room all the same); pile when powder plus body
	## coverage reach POWDER_SOLID_Q; free otherwise, a half-liquid cell
	## included.
	return _kind_from(world.mask[cell], world.room(cell), world.liquid_amount(cell, props),
		world.powder_amount(cell) + world.body_coverage(cell))


static func perm_of(world: CellWorld, props: CellProps, cell: int, k: int) -> int:
	## Link permeability of a cell of kind k (design 4.1): FRAC_ONE for free
	## and sky, 0 for wall and closed, and for a pile the amount-weighted mean
	## of its powder portions' permeability_q over powder plus body amount,
	## bodies counting 0 (the chain is in _perm_from).
	if k != KIND_PILE:
		return _perm_from(k, 0, 0)
	var weighted := 0
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] == CellWorld.OWNER_POWDER and world.solvent[i] == -1:
			weighted += (world.amount[i] * props.permeability_q[world.substance[i]]) >> FixedMath.FRAC_SHIFT
	return _perm_from(k, weighted, world.powder_amount(cell) + world.body_coverage(cell))


static func _kind_from(cell_mask: int, room: int, liquid: int, solid: int) -> int:
	## kind_of from a cell's mask, room, liquid amount (the figure of
	## liquid_amount: no bubbles) and powder plus body amount: closed when
	## room == 0 and liquid >= LIQ_MIN_Q; pile when solid >= POWDER_SOLID_Q.
	if cell_mask == CellWorld.MASK_WALL:
		return KIND_WALL
	if cell_mask == CellWorld.MASK_SKY:
		return KIND_SKY
	if room == 0 and liquid >= CellWorld.LIQ_MIN_Q:
		return KIND_CLOSED
	if solid >= PowderPass.POWDER_SOLID_Q:
		return KIND_PILE
	return KIND_FREE


static func _perm_from(k: int, weighted: int, solid: int) -> int:
	## perm_of from the kind, the sum over the powder portions of
	## (amount * permeability_q) >> FRAC_SHIFT (each portion's product shifted
	## before the sum, FRAC) and the powder plus body amount:
	##   perm = mul_div(weighted, FRAC_ONE, solid)   FRAC, floor
	## A pile holds at least POWDER_SOLID_Q of solid; a caller passing
	## KIND_PILE for a cell without any gets FRAC_ONE.
	if k == KIND_WALL or k == KIND_CLOSED:
		return 0
	if k != KIND_PILE or solid <= 0:
		return FixedMath.FRAC_ONE
	return FixedMath.mul_div(weighted, FixedMath.FRAC_ONE, solid)


static func _density_from(mass: int, q: int, t: int) -> int:
	## density_index_of from the summed gas mass, the gas quantity and tau:
	## 0 without gas, else (mul_div(mass, FRAC_ONE, q) * t) >> FRAC_SHIFT.
	if q == 0:
		return 0
	return (FixedMath.mul_div(mass, FixedMath.FRAC_ONE, q) * t) >> FixedMath.FRAC_SHIFT


func refresh_cell(world: CellWorld, props: CellProps, cell: int) -> void:
	## Recomputes the cell's caches from the world in one pass over the slots
	## that collects what kind, capacity, quantity, density and perm need,
	## with the sums of CellWorld.room and liquid_amount (the OWNER_LIQUID
	## portions of the substances that are not gas-phase: a bubble takes
	## room and counts for nothing as liquid) and the chains of capacity_of,
	## density_index_of and _perm_from, tau through tau_of. Nothing is
	## compacted: a zero-amount slot adds nothing to any sum and is the
	## business of the pass that emptied it (R3), but it counts as a gas
	## slot for sole, which reads no amount (GasPass._sole_gas's figure: the
	## one gas-owned slot's substance, -1 for none or several). Raises
	## kinds_changed when the kind differs from the cached one. refresh_list
	## writes these statements a second time: a change here is a change there.
	var base := cell * CellWorld.SLOTS
	var taken := 0
	var powder := 0
	var body := 0
	var liquid := 0
	var q := 0
	var mass := 0
	var weighted := 0
	var gas_n := 0
	var gas_sub := -1
	for s in range(world.count[cell]):
		var i := base + s
		var a := world.amount[i]
		var own := world.owner[i]
		if own == CellWorld.OWNER_GAS:
			# In place: CellWorld.gas_quantity
			q += a
			# In place: GasField.density_index_of
			mass += world.mass_of(a, world.substance[i], props)
			# In place: GasPass._sole_gas
			gas_n += 1
			gas_sub = world.substance[i]
			continue
		# In place: CellWorld.body_coverage
		if own >= CellWorld.OWNER_BODY_BASE:
			body += a
		# In place: CellWorld.room
		# In place: CellWorld.is_room_taking
		if world.solvent[i] != -1:
			continue
		taken += a
		if own == CellWorld.OWNER_POWDER:
			# In place: CellWorld.powder_amount
			# In place: CellWorld.owner_amount
			powder += a
			# In place: GasField.perm_of
			weighted += (a * props.permeability_q[world.substance[i]]) >> FixedMath.FRAC_SHIFT
		elif own == CellWorld.OWNER_LIQUID and props.phase[world.substance[i]] != SubstanceDef.Phase.GAS:
			# In place: CellWorld.liquid_amount
			liquid += a
	# In place: GasPass._sole_gas
	sole[cell] = gas_sub if gas_n == 1 else -1
	var cell_mask := world.mask[cell]
	# In place: CellWorld.room
	var room := 0 if cell_mask == CellWorld.MASK_WALL else maxi(0, FixedMath.FRAC_ONE - taken)
	# In place: GasField.kind_of
	var k := _kind_from(cell_mask, room, liquid, powder + body)
	if k != kind[cell]:
		kind[cell] = k
		kinds_changed = true
	var t := tau_of(world, cell, props)
	tau[cell] = t
	# In place: GasField.capacity_of
	capacity[cell] = (maxi(room, CellWorld.R_MIN_Q) * t) >> FixedMath.FRAC_SHIFT
	quantity[cell] = q
	# In place: GasField.density_index_of
	density[cell] = _density_from(mass, q, t)
	# In place: GasField.perm_of
	perm[cell] = _perm_from(k, weighted, powder + body)


## refresh_list is refresh_cell's statements written a second time, in one
## loop over a list (rule W5 of the pass-speed design, measured 3.7 times
## faster a cell than a call of refresh_cell a cell): a change to either is
## a change to both. The test gas_field_refresh_list_is_refresh_cell
## (tests/unit/test_gas_field.gd) holds the two texts together, field
## against field and against the static laws, over a world that reaches
## every branch of the law.
func refresh_list(world: CellWorld, props: CellProps, cells: PackedInt32Array, n: int) -> void:
	## Refreshes the first n cells of cells, in list order, as refresh_cell
	## would: kind, tau, capacity, quantity, density, perm and sole, raising
	## kinds_changed when a kind differs from the cached one. No function is
	## called a cell beyond the engine's own: the world's and the table's
	## arrays are read through locals taken once, and each chain is written
	## in place, the names being the functions whose chains they are:
	##   mass_of(a, sub)          = (a * density_q[sub]) >> FRAC_SHIFT
	##   thermal_mass_of(a, sub)  = (mass_of * heat_capacity_q[sub]) >> FRAC_SHIFT
	##   thermal_mass(cell)       = Σ over every slot of thermal_mass_of, plus
	##                              (density_q[w] * heat_capacity_q[w]) >> FRAC_SHIFT
	##                              for a wall of material w: folded into the
	##                              same walk of the slots
	##   e_ambient(cap)           = (cap * T_AMBIENT_Q) >> 22
	##   tau_of                   = FRAC_ONE when cap or energy is 0, else
	##                              mul_div(e_ambient(cap), FRAC_ONE, energy)
	##   _kind_from, _density_from, _perm_from as written there
	## with FixedMath.mul_div(a, b, c) = a * b / c.
	var w_amount := world.amount
	var w_owner := world.owner
	var w_sub := world.substance
	var w_solv := world.solvent
	var w_count := world.count
	var w_mask := world.mask
	var w_wall := world.wall_substance
	var w_energy := world.energy
	var dens := props.density_q
	var heat_cap := props.heat_capacity_q
	var perm_q := props.permeability_q
	var phase := props.phase
	for c in range(n):
		var cell := cells[c]
		var base := cell * CellWorld.SLOTS
		var taken := 0
		var powder := 0
		var body := 0
		var liquid := 0
		var q := 0
		var mass := 0
		var weighted := 0
		var gas_n := 0
		var gas_sub := -1
		var cap := 0
		for i in range(base, base + w_count[cell]):
			var a := w_amount[i]
			var sub := w_sub[i]
			var own := w_owner[i]
			# In place: CellWorld.mass_of
			var m := (a * dens[sub]) >> FixedMath.FRAC_SHIFT
			# In place: CellWorld.thermal_mass
			# In place: CellWorld.thermal_mass_of
			cap += (m * heat_cap[sub]) >> FixedMath.FRAC_SHIFT
			if own == CellWorld.OWNER_GAS:
				# In place: CellWorld.gas_quantity
				q += a
				# In place: GasField.density_index_of
				mass += m
				# In place: GasPass._sole_gas
				gas_n += 1
				gas_sub = sub
				continue
			# In place: CellWorld.body_coverage
			if own >= CellWorld.OWNER_BODY_BASE:
				body += a
			# In place: CellWorld.room
			# In place: CellWorld.is_room_taking
			if w_solv[i] != -1:
				continue
			taken += a
			if own == CellWorld.OWNER_POWDER:
				# In place: CellWorld.powder_amount
				# In place: CellWorld.owner_amount
				powder += a
				# In place: GasField.perm_of
				weighted += (a * perm_q[sub]) >> FixedMath.FRAC_SHIFT
			elif own == CellWorld.OWNER_LIQUID and phase[sub] != SubstanceDef.Phase.GAS:
				# In place: CellWorld.liquid_amount
				liquid += a
		# In place: GasPass._sole_gas
		sole[cell] = gas_sub if gas_n == 1 else -1
		var cell_mask := w_mask[cell]
		# In place: CellWorld.room
		var room := 0
		if cell_mask == CellWorld.MASK_WALL:
			# In place: CellWorld.thermal_mass
			var ws := w_wall[cell]
			cap += (dens[ws] * heat_cap[ws]) >> FixedMath.FRAC_SHIFT
		else:
			room = maxi(0, FixedMath.FRAC_ONE - taken)
		var solid := powder + body
		# In place: GasField.kind_of
		# In place: GasField._kind_from
		var k := KIND_FREE
		if cell_mask == CellWorld.MASK_WALL:
			k = KIND_WALL
		elif cell_mask == CellWorld.MASK_SKY:
			k = KIND_SKY
		elif room == 0 and liquid >= CellWorld.LIQ_MIN_Q:
			k = KIND_CLOSED
		elif solid >= PowderPass.POWDER_SOLID_Q:
			k = KIND_PILE
		if k != kind[cell]:
			kind[cell] = k
			kinds_changed = true
		# In place: GasField.tau_of
		# In place: CellWorld.e_ambient
		var e := w_energy[cell]
		var t := FixedMath.FRAC_ONE
		if cap != 0 and e != 0:
			t = ((cap * CellWorld.T_AMBIENT_Q) >> 22) * FixedMath.FRAC_ONE / e
		tau[cell] = t
		# In place: GasField.capacity_of
		capacity[cell] = (maxi(room, CellWorld.R_MIN_Q) * t) >> FixedMath.FRAC_SHIFT
		quantity[cell] = q
		# In place: GasField.density_index_of
		# In place: GasField._density_from
		density[cell] = 0 if q == 0 else ((mass * FixedMath.FRAC_ONE / q) * t) >> FixedMath.FRAC_SHIFT
		# In place: GasField.perm_of
		# In place: GasField._perm_from
		if k == KIND_WALL or k == KIND_CLOSED:
			perm[cell] = 0
		elif k != KIND_PILE or solid <= 0:
			perm[cell] = FixedMath.FRAC_ONE
		else:
			perm[cell] = weighted * FixedMath.FRAC_ONE / solid


func refresh_all(world: CellWorld, props: CellProps) -> void:
	## Refreshes every cell, then rebuilds the bodies, which clears kinds_changed.
	for cell in range(cell_count):
		refresh_cell(world, props, cell)
	rebuild_bodies(world)


func begin_tick() -> void:
	## Starts a tick: a cell listed in an earlier tick may be touched again.
	_tick += 1


func touch(cell: int) -> void:
	## Lists the cell for the next refresh_touched, once: a cell already listed
	## since the last refresh is skipped.
	if _stamp[cell] == _tick:
		return
	_stamp[cell] = _tick
	touched.append(cell)


func refresh_touched(world: CellWorld, props: CellProps) -> void:
	## Refreshes every listed cell in touch order and empties the list. A
	## refreshed cell may be touched again within the tick, so a pass that
	## refreshes between its steps sees every change. The list is handed to
	## refresh_list whole, refresh_cell's statements in one loop, and the
	## stamps are cleared behind the whole list: a refresh reads no stamp (it
	## reads the world, the table and its own cell's cached kind) and writes
	## its own cell's caches and the flag kinds_changed, which a refresh only
	## ever raises, so no refresh depends on when a stamp is cleared.
	## list_refreshed counts the cells handed on.
	refresh_list(world, props, touched, touched.size())
	list_refreshed = touched.size()
	for cell in touched:
		_stamp[cell] = 0
	touched.clear()


func rebuild_bodies(world: CellWorld) -> void:
	## Relabels the bodies from the cached kinds (design 4.2): an iterative
	## flood fill (explicit stack, 4-neighbours right, down, left, up) from
	## every unlabelled free cell in ascending order, which also flags the
	## sky-adjacent members; then a counting pass lays each body's cells in
	## body_cells in ascending order and flags the bodies with a sky-adjacent
	## member. Clears kinds_changed. The neighbour's scan is written in place
	## on each of the four sides (a sky neighbour flags the member
	## sky-adjacent; an unlabelled free neighbour joins the body and the
	## stack), the arrays are read through locals taken once, and the stack
	## is an array sized once with its own top (at most every cell is pushed,
	## each once), popped from its top (last in, first out). flood_cells
	## counts the cells taken from the stack.
	var w := world.width
	var n_cells := cell_count
	var kind_a := kind
	var body_a := body_of
	var sky_a := sky_adjacent
	body_a.fill(-1)
	sky_a.fill(0)
	body_count = 0
	flood_cells = 0
	var stack := PackedInt32Array()
	stack.resize(n_cells + 1)
	var top := 0
	for origin in range(n_cells):
		if kind_a[origin] != KIND_FREE or body_a[origin] != -1:
			continue
		var b := body_count
		body_count += 1
		body_a[origin] = b
		stack[top] = origin
		top += 1
		while top > 0:
			top -= 1
			var cell := stack[top]
			flood_cells += 1
			var x := cell % w
			if x + 1 < w:
				# In place: the neighbour's scan (right)
				var n := cell + 1
				var k := kind_a[n]
				if k == KIND_SKY:
					sky_a[cell] = 1
				elif k == KIND_FREE and body_a[n] == -1:
					body_a[n] = b
					stack[top] = n
					top += 1
			if cell + w < n_cells:
				# In place: the neighbour's scan (down)
				var n := cell + w
				var k := kind_a[n]
				if k == KIND_SKY:
					sky_a[cell] = 1
				elif k == KIND_FREE and body_a[n] == -1:
					body_a[n] = b
					stack[top] = n
					top += 1
			if x > 0:
				# In place: the neighbour's scan (left)
				var n := cell - 1
				var k := kind_a[n]
				if k == KIND_SKY:
					sky_a[cell] = 1
				elif k == KIND_FREE and body_a[n] == -1:
					body_a[n] = b
					stack[top] = n
					top += 1
			if cell >= w:
				# In place: the neighbour's scan (up)
				var n := cell - w
				var k := kind_a[n]
				if k == KIND_SKY:
					sky_a[cell] = 1
				elif k == KIND_FREE and body_a[n] == -1:
					body_a[n] = b
					stack[top] = n
					top += 1
	body_start.resize(body_count)
	body_size.resize(body_count)
	body_size.fill(0)
	body_touches_sky.resize(body_count)
	body_touches_sky.fill(0)
	var size_a := body_size
	var touches := body_touches_sky
	for cell in range(n_cells):
		var b := body_a[cell]
		if b < 0:
			continue
		size_a[b] += 1
		if sky_a[cell] == 1:
			touches[b] = 1
	var offset := 0
	for b in range(body_count):
		body_start[b] = offset
		offset += size_a[b]
	body_cells.resize(offset)
	var cells_a := body_cells
	var cursor := body_start.duplicate()
	for cell in range(n_cells):
		var b := body_a[cell]
		if b >= 0:
			cells_a[cursor[b]] = cell
			cursor[b] += 1
	kinds_changed = false


func pressure(cell: int) -> int:
	## FRAC: quantity over capacity from the cache,
	##   pressure = mul_div(quantity, FRAC_ONE, capacity)   floor
	## so FRAC_ONE of ambient air in an empty cell reads FRAC_ONE. The
	## capacity is positive while tau is at least 21 at a room of R_MIN_Q
	## (52_428 * 21 >> 20 = 1), which the data ceiling of 4.5 guarantees: at
	## 10,000 degrees tau is still about 30_723.
	return FixedMath.mul_div(quantity[cell], FixedMath.FRAC_ONE, capacity[cell])
