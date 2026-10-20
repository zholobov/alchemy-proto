class_name PowderPassF
extends RefCounted
## Moves powder portions through air and settled piles (spec 6.1). Never through
## liquid: powder entering a liquid cell is handed to the solver as sediment.
## Sweeps bottom up over active chunks, alternating scan direction each tick.

## Fall speed in cells per second (spec 6.1).
const FALL_SPEED := 30.0
## Settled powder amount from which a cell joins the liquid solver's obstacle
## mask (spec 6.1, 6.6) and the gas field's pile threshold (spec 6.5.1):
## GasFieldF.kind_of makes a pile of a cell whose powder plus body coverage
## reaches it. Plan 2's obstacle mask consumes it too; this pass does not
## read it.
const POWDER_SOLID := 0.5
## Body coverage from which a cell blocks powder (spec 6.1). Plan 3's bodies
## and their eviction (spec 6.2) use the same threshold.
const BODY_SOLID := 0.5
## Returned by _move when the portion left the cell world.
const HANDED_OFF := -2

## Source of every random choice the pass makes; the tick seeds it.
var rng := RandomNumberGenerator.new()
## Scan direction, toggled each run: x ascending when false, descending when true.
var flip := false

## 1 where a portion moved in or out this tick; such cells are not settled.
var _moved := PackedInt32Array()


func run(world: CellWorldF, props: CellProps, sleep: ChunkSleep, dt: float) -> void:
	## One powder tick: every powder portion in an active, non-wall cell, rows
	## bottom up so a portion is never visited twice in one tick. Within a row
	## the cells of a sleeping chunk are skipped eight at a time (ruling R25)
	## and the cells visited keep plan 1's order: x ascending, or descending
	## on a flipped tick, chunk by chunk.
	var n := world.cell_count
	if _moved.size() != n:
		_moved.resize(n)
	_moved.fill(0)
	flip = not flip
	var w := world.width
	var chunks_x := sleep.chunks_x
	for y in range(world.height - 1, -1, -1):
		var row := y * w
		var chunk_row := int(float(y) / float(CellWorldF.CHUNK)) * chunks_x
		for ci in range(chunks_x):
			var cx := (chunks_x - 1 - ci) if flip else ci
			if sleep.active[chunk_row + cx] == 0:
				continue
			var x0 := cx * CellWorldF.CHUNK
			var x1 := mini(x0 + CellWorldF.CHUNK, w)
			for xi in range(x0, x1):
				var x := (x0 + x1 - 1 - xi) if flip else xi
				var cell := row + x
				if world.count[cell] == 0 or world.mask[cell] == CellWorldF.MASK_WALL:
					continue
				_process_cell(world, props, sleep, cell, dt)


func _process_cell(world: CellWorldF, props: CellProps, sleep: ChunkSleep, cell: int, dt: float) -> void:
	## Steps each powder portion of cell down its path while its distance budget
	## lasts, then settles the cell when nothing moved in or out of it. Only the
	## slots the cell held when its processing began are stepped: a lighter
	## portion swapped up into it, or gas pushed back, waits for the next tick. The
	## budget is FALL_SPEED * dt in full-speed cells and a step costs 1 / f. The
	## cell's fall_carry is the fraction of the next step, at that step's own
	## speed, already covered last tick (spec 6.1): it is spent on the first
	## step and stored again when the budget runs out short of a step; a portion
	## that stops for any other reason is at rest and carries nothing.
	var s := 0
	var n := world.count[cell]
	while s < n:
		var i := cell * CellWorldF.SLOTS + s
		var is_powder := world.owner[i] == CellWorldF.OWNER_POWDER and world.solvent[i] == -1
		if not is_powder or world.amount[i] <= CellWorldF.AMOUNT_EPS:
			s += 1
			continue
		var carry := world.fall_carry[cell]
		world.fall_carry[cell] = 0.0
		var budget := FALL_SPEED * dt
		var cur := cell
		var cur_slot := s
		var left := 0.0
		while budget > 0.0:
			var dst := _pick_target(world, props, cur, cur_slot)
			if dst < 0:
				break
			var f := _speed_factor(world, props, cur, cur_slot, dst)
			if f <= 0.0:
				break
			var cost := 1.0 / f
			budget += carry * cost
			carry = 0.0
			if budget < cost:
				left = budget / cost
				break
			budget -= cost
			var moved := _move(world, props, sleep, cur, cur_slot, dst)
			if cur != cell:
				world.compact(cur)
			if moved < 0:
				break
			cur = int(float(moved) / float(CellWorldF.SLOTS))
			cur_slot = moved % CellWorldF.SLOTS
		world.fall_carry[cur] = left
		s += 1
	world.compact(cell)
	if _moved[cell] == 0 and world.powder_amount(cell) > 0.0:
		world.settled[cell] = 1


func _pick_target(world: CellWorldF, props: CellProps, cur: int, s: int) -> int:
	## Straight down when it can take the portion, else a random diagonal.
	## Every candidate is bounds-checked before any array is indexed, so a grain
	## in a sky cell on the grid edge never produces an out-of-range index.
	var x := world.cell_x(cur)
	var y := world.cell_y(cur) + 1
	if y >= world.height:
		return -1
	var below := _candidate(world, props, cur, s, x, y)
	if below >= 0:
		return below
	var dx := -1 if rng.randf() < 0.5 else 1
	var first := _candidate(world, props, cur, s, x + dx, y)
	if first >= 0:
		return first
	return _candidate(world, props, cur, s, x - dx, y)


func _candidate(world: CellWorldF, props: CellProps, cur: int, s: int, tx: int, ty: int) -> int:
	## Index of (tx, ty) when it is on the grid and can take slot s of cur, else -1.
	if not world.in_bounds(tx, ty):
		return -1
	var dst := world.idx(tx, ty)
	return dst if _can_enter(world, props, cur, s, dst) else -1


func _can_enter(world: CellWorldF, props: CellProps, cur: int, s: int, dst: int) -> bool:
	## Spec 6.1 target rules in order: a wall or a solid body blocks; liquid takes
	## the portion as sediment, then room takes it as powder; denser content
	## blocks; otherwise the portion needs lighter powder to swap with.
	if world.mask[dst] == CellWorldF.MASK_WALL:
		return false
	if world.body_coverage(dst) >= BODY_SOLID:
		return false
	if world.liquid_amount(dst) >= CellWorldF.LIQ_MIN:
		return true
	if world.room(dst) > CellWorldF.AMOUNT_EPS:
		return true
	var rho := props.density[world.substance[cur * CellWorldF.SLOTS + s]]
	if world.room_taking_density(dst, props) >= rho:
		return false
	return _lightest_powder_slot(world, props, dst, rho) >= 0


func _speed_factor(world: CellWorldF, props: CellProps, cur: int, s: int, dst: int) -> float:
	## 1 into liquid or room; the density-difference fraction when sinking
	## through lighter powder.
	if world.liquid_amount(dst) >= CellWorldF.LIQ_MIN or world.room(dst) > CellWorldF.AMOUNT_EPS:
		return 1.0
	var rho := props.density[world.substance[cur * CellWorldF.SLOTS + s]]
	return clampf((rho - world.room_taking_density(dst, props)) / rho, 0.0, 1.0)


func _move(world: CellWorldF, props: CellProps, sleep: ChunkSleep, src: int, s: int, dst: int) -> int:
	## One step of slot s from src into dst, which _can_enter accepted, in the
	## order of _can_enter: liquid hands off before room is considered. A swap
	## that either cell cannot take (six slots and no portion of the arriving
	## substance) is refused before anything moves. Returns dst * SLOTS + slot
	## of the moved portion, HANDED_OFF when it became a spawn request, or -1
	## when nothing moved.
	var i := src * CellWorldF.SLOTS + s
	var sub := world.substance[i]
	var m := world.amount[i]
	if world.liquid_amount(dst) >= CellWorldF.LIQ_MIN:
		world.spawn_requests.append({
			"cell": dst, "substance": sub, "kind": CellWorldF.KIND_SEDIMENT,
			"amount": m, "temperature": world.temperature[src],
		})
		world.amount[i] = 0.0
		_mark(world, sleep, src, dst)
		return HANDED_OFF
	var r := world.room(dst)
	if r > CellWorldF.AMOUNT_EPS:
		var taken := minf(m, r)
		if world.gas_quantity(dst) > CellWorldF.AMOUNT_EPS:
			_push_gas_back(world, props, dst, src, _lost_capacity_fraction(r, taken))
		var entered := world.move_amount(src, s, dst, taken, props)
		if entered < 0:
			return -1
		_mark(world, sleep, src, dst)
		return dst * CellWorldF.SLOTS + entered
	var lighter := _lightest_powder_slot(world, props, dst, props.density[sub])
	if lighter < 0:
		return -1
	var j := dst * CellWorldF.SLOTS + lighter
	if not _can_take(world, dst, sub) or not _can_take(world, src, world.substance[j]):
		return -1
	var sw := minf(m, world.amount[j])
	var t_src := world.temperature[src]
	world.amount[i] -= sw
	world.move_amount(dst, lighter, src, sw, props)
	world.add_with_energy(dst, sub, sw, CellWorldF.OWNER_POWDER, t_src, props)
	world.compact(dst)
	_mark(world, sleep, src, dst)
	var landed := world.find_portion(dst, sub, CellWorldF.OWNER_POWDER)
	if landed < 0:
		return -1
	return dst * CellWorldF.SLOTS + landed


static func _can_take(world: CellWorldF, cell: int, sub: int) -> bool:
	## Whether cell can take a powder portion of sub: it holds one already, or it
	## has a free slot. A swap checks both cells before touching either, so a
	## refused swap has nothing to roll back and no energy comes back at the
	## wrong temperature.
	return world.find_portion(cell, sub, CellWorldF.OWNER_POWDER) >= 0 or world.count[cell] < CellWorldF.SLOTS


static func _lost_capacity_fraction(room_before: float, taken: float) -> float:
	## The fraction of its gas a cell gives up when a grain takes room of it
	## (ruling R23): 1 - C_after / C_before with C = max(room, GasPassF.R_MIN),
	## tau cancelling, so the cell's pressure is unchanged. It is taken / room
	## while the room left is at least R_MIN, plan 1's push-back; a grain that
	## fills the cell below R_MIN leaves R_MIN / C_before of the gas in the
	## pore instead of none, and a cell already under R_MIN gives nothing.
	var c_before := maxf(room_before, GasPassF.R_MIN)
	var c_after := maxf(room_before - taken, GasPassF.R_MIN)
	return 1.0 - c_after / c_before


func _push_gas_back(world: CellWorldF, props: CellProps, dst: int, src: int, frac: float) -> void:
	## Gas in the entered cell moves to the vacated cell: the fraction frac of
	## every gas portion, the share of the capacity the cell loses (see
	## _lost_capacity_fraction), so the entered cell's pressure is unchanged.
	if frac <= 0.0:
		return
	var n := world.count[dst]
	for t in range(n):
		var j := dst * CellWorldF.SLOTS + t
		if world.owner[j] == CellWorldF.OWNER_GAS:
			world.move_amount(dst, t, src, world.amount[j] * frac, props)
	world.compact(dst)


func _lightest_powder_slot(world: CellWorldF, props: CellProps, cell: int, rho: float) -> int:
	## Slot of the lightest powder portion lighter than rho, or -1.
	var best := -1
	var best_rho := rho
	var base := cell * CellWorldF.SLOTS
	for t in range(world.count[cell]):
		var j := base + t
		if world.owner[j] != CellWorldF.OWNER_POWDER or world.solvent[j] != -1 or world.amount[j] <= CellWorldF.AMOUNT_EPS:
			continue
		var d := props.density[world.substance[j]]
		if d < best_rho:
			best_rho = d
			best = t
	return best


func _mark(world: CellWorldF, sleep: ChunkSleep, src: int, dst: int) -> void:
	## Both cells of a step changed: wake their chunks and clear settled.
	sleep.mark_cell(src)
	sleep.mark_cell(dst)
	_moved[src] = 1
	_moved[dst] = 1
	world.settled[src] = 0
	world.settled[dst] = 0
