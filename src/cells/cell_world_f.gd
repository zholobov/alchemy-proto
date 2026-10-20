class_name CellWorldF
extends RefCounted
## Packed-array state of the cell world (spec section 4). A cell holds up to
## SLOTS portions (substance, amount, owner, solvent) and one temperature.
## Passes are pure functions over these arrays; nothing here touches the scene.

const W := 96
const H := 72
const CELL_PX := 8
const SLOTS := 6
const STAMP_SLOTS := 8
const CHUNK := 8
const TICK_DT := 0.1
const PARTICLES_PER_CELL := 8

const OWNER_NONE := 0
const OWNER_POWDER := 1
const OWNER_GAS := 2
const OWNER_LIQUID := 3
## Body N owns portions with owner OWNER_BODY_BASE + N.
const OWNER_BODY_BASE := 4

const MASK_OPEN := 0
const MASK_WALL := 1
const MASK_SKY := 2

## Particle kinds for spawn requests (spec 9.1).
const KIND_LIQUID := 0
const KIND_GAS := 1
const KIND_SEDIMENT := 2

## Floor of a cell's thermal mass, so temperature is always defined.
const M_MIN := 0.0001
const T_AMBIENT := 20.0
## Portions at or below this amount are dropped by compact().
const AMOUNT_EPS := 1e-6
## A cell counts as holding liquid when its liquid amount reaches this
## (spec 6.1, 6.5); the powder and gas passes share it.
const LIQ_MIN := 0.125

var width: int
var height: int
var cell_count: int

# Per slot, indexed cell * SLOTS + slot.
var substance := PackedInt32Array()
var amount := PackedFloat32Array()
var owner := PackedInt32Array()
## Slot index of the solvent for a dissolved portion, -1 for a room-taking one.
var solvent := PackedInt32Array()

# Per cell.
var count := PackedInt32Array()
var temperature := PackedFloat32Array()
var mask := PackedInt32Array()
var wall_substance := PackedInt32Array()
## Fractional cells of fall distance carried to the next tick (spec 6.1).
var fall_carry := PackedFloat32Array()
## 1 when the cell's powder did not move last tick.
var settled := PackedInt32Array()
var stamp_body := PackedInt32Array()
var stamp_cell := PackedInt32Array()
var stamp_cov := PackedFloat32Array()
var stamp_count := PackedInt32Array()

## Fractional particles left over from solver edits, keyed cell * 1024 + substance.
var remainders: Dictionary = {}
## Matter handed to the liquid solver this tick:
## {"cell": int, "substance": int, "kind": int, "amount": float, "temperature": float}.
var spawn_requests: Array[Dictionary] = []
## Times add_portion found no free slot since begin_tick(); the tick logs it.
var overflow_count: int = 0


func _init(p_width: int = W, p_height: int = H) -> void:
	width = p_width
	height = p_height
	cell_count = width * height
	substance.resize(cell_count * SLOTS)
	amount.resize(cell_count * SLOTS)
	owner.resize(cell_count * SLOTS)
	solvent.resize(cell_count * SLOTS)
	solvent.fill(-1)
	count.resize(cell_count)
	temperature.resize(cell_count)
	temperature.fill(T_AMBIENT)
	mask.resize(cell_count)
	wall_substance.resize(cell_count)
	fall_carry.resize(cell_count)
	settled.resize(cell_count)
	stamp_body.resize(cell_count * STAMP_SLOTS)
	stamp_cell.resize(cell_count * STAMP_SLOTS)
	stamp_cov.resize(cell_count * STAMP_SLOTS)
	stamp_count.resize(cell_count)


func begin_tick() -> void:
	spawn_requests.clear()
	overflow_count = 0


func idx(x: int, y: int) -> int:
	return y * width + x


func cell_x(cell: int) -> int:
	return cell % width


func cell_y(cell: int) -> int:
	return int(float(cell) / float(width))


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and x < width and y >= 0 and y < height


func find_portion(cell: int, sub: int, own: int, solv: int = -1) -> int:
	## Slot index of the portion with this key, or -1.
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		if substance[i] == sub and owner[i] == own and solvent[i] == solv:
			return s
	return -1


func add_portion(cell: int, sub: int, amt: float, own: int, solv: int = -1) -> int:
	## Adds amt of sub owned by own, merging into a portion with the same key.
	## Returns the slot, or -1 when the cell has no free slot: then nothing
	## changes and overflow_count grows. Temperature is untouched; see
	## add_with_energy for mass that arrives at its own temperature.
	var s := find_portion(cell, sub, own, solv)
	if s >= 0:
		amount[cell * SLOTS + s] += amt
		return s
	if count[cell] >= SLOTS:
		overflow_count += 1
		return -1
	s = count[cell]
	var i := cell * SLOTS + s
	substance[i] = sub
	amount[i] = amt
	owner[i] = own
	solvent[i] = solv
	count[cell] = s + 1
	return s


func can_take(cell: int, subs: PackedInt32Array, own: int, n: int = -1) -> bool:
	## Whether the cell can hold a portion of every substance in subs (its
	## first n entries, or all of them when n is negative) under owner own:
	## each is already there (key sub, own, solvent -1) or takes one of the
	## SLOTS - count free slots. Checked before a move of several substances,
	## so a refused move has nothing to roll back.
	var free_slots := SLOTS - count[cell]
	var limit := subs.size() if n < 0 else n
	for k in range(limit):
		var sub := subs[k]
		if find_portion(cell, sub, own) >= 0:
			continue
		free_slots -= 1
		if free_slots < 0:
			return false
	return true


func add_with_energy(cell: int, sub: int, amt: float, own: int, t: float, props: CellProps) -> int:
	## add_portion plus energy (spec 7.1): the cell's temperature becomes the
	## raw-thermal-mass weighted mean of what it held and the mass arriving at t.
	## An empty cell holds no energy, so the first mass sets its temperature.
	## The M_MIN floor applies only to thermal_mass(); dividing by the raw mass
	## keeps energy exact however small the amounts are.
	var m0 := thermal_mass_raw(cell, props)
	var e := m0 * temperature[cell]
	var s := add_portion(cell, sub, amt, own, -1)
	if s < 0:
		return -1
	var cp := props.density[sub] * props.heat_capacity[sub]
	var m1 := m0 + amt * cp
	if m1 > 0.0:
		temperature[cell] = (e + amt * cp * t) / m1
	return s


func move_amount(src: int, s: int, dst: int, m: float, props: CellProps) -> int:
	## Moves up to m of slot s from src to dst, merging at dst and carrying the
	## energy of the moved mass. Returns the destination slot, or -1 when dst has
	## no free slot (nothing moves). The source slot may be left at amount 0:
	## call compact(src) when done iterating its slots.
	var i := src * SLOTS + s
	m = minf(m, amount[i])
	if m <= 0.0:
		return -1
	var dst_slot := add_with_energy(dst, substance[i], m, owner[i], temperature[src], props)
	if dst_slot < 0:
		return -1
	amount[i] -= m
	return dst_slot


func compact(cell: int) -> void:
	## Drops portions at or below AMOUNT_EPS, and dissolved portions whose solvent
	## is dropped, then rewrites the slots densely with solvent links re-pointed.
	var base := cell * SLOTS
	var n := count[cell]
	var keep := PackedInt32Array()
	for s in range(n):
		if amount[base + s] > AMOUNT_EPS:
			keep.append(s)
	var survivors := PackedInt32Array()
	for s in keep:
		var solv := solvent[base + s]
		if solv == -1 or keep.has(solv):
			survivors.append(s)
	if survivors.size() == n:
		return
	var new_index := PackedInt32Array()
	new_index.resize(SLOTS)
	new_index.fill(-1)
	for k in range(survivors.size()):
		new_index[survivors[k]] = k
	var subs := PackedInt32Array()
	var amts := PackedFloat32Array()
	var owns := PackedInt32Array()
	var solvs := PackedInt32Array()
	for s in survivors:
		subs.append(substance[base + s])
		amts.append(amount[base + s])
		owns.append(owner[base + s])
		var solv := solvent[base + s]
		solvs.append(-1 if solv == -1 else new_index[solv])
	for k in range(SLOTS):
		var i := base + k
		if k < survivors.size():
			substance[i] = subs[k]
			amount[i] = amts[k]
			owner[i] = owns[k]
			solvent[i] = solvs[k]
		else:
			substance[i] = 0
			amount[i] = 0.0
			owner[i] = OWNER_NONE
			solvent[i] = -1
	count[cell] = survivors.size()


func is_room_taking(i: int) -> bool:
	## Slot array index i. Gas and dissolved portions take no room (spec 4.3).
	return owner[i] != OWNER_GAS and solvent[i] == -1


func room(cell: int) -> float:
	if mask[cell] == MASK_WALL:
		return 0.0
	var taken := 0.0
	var base := cell * SLOTS
	for s in range(count[cell]):
		if is_room_taking(base + s):
			taken += amount[base + s]
	return maxf(0.0, 1.0 - taken)


func gas_quantity(cell: int) -> float:
	var q := 0.0
	var base := cell * SLOTS
	for s in range(count[cell]):
		if owner[base + s] == OWNER_GAS:
			q += amount[base + s]
	return q


func owner_amount(cell: int, own: int) -> float:
	## Room-taking amount held by one owner.
	var a := 0.0
	var base := cell * SLOTS
	for s in range(count[cell]):
		if owner[base + s] == own and solvent[base + s] == -1:
			a += amount[base + s]
	return a


func powder_amount(cell: int) -> float:
	return owner_amount(cell, OWNER_POWDER)


func liquid_amount(cell: int) -> float:
	return owner_amount(cell, OWNER_LIQUID)


func body_coverage(cell: int) -> float:
	var a := 0.0
	var base := cell * SLOTS
	for s in range(count[cell]):
		if owner[base + s] >= OWNER_BODY_BASE:
			a += amount[base + s]
	return a


func room_taking_density(cell: int, props: CellProps) -> float:
	## Mass of the room-taking content per cell volume; 0 for an empty cell.
	var d := 0.0
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		if is_room_taking(i):
			d += amount[i] * props.density[substance[i]]
	return d


func thermal_mass(cell: int, props: CellProps) -> float:
	## thermal_mass_raw floored at M_MIN, so temperature is always defined.
	return maxf(thermal_mass_raw(cell, props), M_MIN)


func thermal_mass_raw(cell: int, props: CellProps) -> float:
	## Sum of amount × density × heat_capacity, walls counting their material
	## at amount 1 (spec 7.1). Zero for an empty open cell.
	var m := 0.0
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		m += amount[i] * props.density[substance[i]] * props.heat_capacity[substance[i]]
	if mask[cell] == MASK_WALL:
		var w := wall_substance[cell]
		m += props.density[w] * props.heat_capacity[w]
	return m


func conductivity_of(cell: int, props: CellProps) -> float:
	## Amount-weighted conductivity of the portions; walls use their material.
	if mask[cell] == MASK_WALL:
		return props.conductivity[wall_substance[cell]]
	var k := 0.0
	var total := 0.0
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		k += amount[i] * props.conductivity[substance[i]]
		total += amount[i]
	if total <= 0.0:
		return 0.0
	return k / total
