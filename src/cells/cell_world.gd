class_name CellWorld
extends RefCounted
## Packed-array state of the integer cell world (exact arithmetic design
## 2026-10-20, sections 4 and 5). A cell holds up to SLOTS portions
## (substance, amount, owner, solvent) and one energy; its temperature is
## derived from the energy and the thermal mass each time it is asked and is
## never state (4.1, 4.2). Every quantity is an integer count of quanta at its
## design scale and every body here is integer-only: products stay in 64
## bits, divisions have non-negative operands and floor (D1, D4), and each
## derived chain is written above its function with its scales. Passes are
## pure functions over these arrays; nothing here touches the scene.

const W := 96
const H := 72
const CELL_PX := 8
const SLOTS := 6
const STAMP_SLOTS := 8
const CHUNK := 8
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

## Ambient temperature on the absolute scale (4.2): 293 degrees at TEMP_ONE.
const T_AMBIENT_Q := 293 * FixedMath.TEMP_ONE
## A cell counts as holding liquid when its liquid amount reaches an eighth
## of a cell (spec 6.1, 6.5); the powder and gas passes share it.
const LIQ_MIN_Q := FixedMath.FRAC_ONE / 8
## One twentieth of a cell as a floored quantum count (R4), the floor on the
## capacity the gas pass and the powder push-back divide by.
const R_MIN_Q := FixedMath.FRAC_ONE / 20
## Scale of the fine thermal mass that energy transport uses (ruling of
## 2026-10-20 on Task 8): a full cell of water is 2^30, of air 309_165, so a
## share of air above three quanta has a thermal mass and carries its energy
## (the FRAC-scale thermal mass floors anything under 4168 quanta of air to
## nothing). The coarse thermal_mass stays for capacity, tau, temperature and
## the burner and boundary targets.
const FINE_SHIFT := 30
## The low FINE_SHIFT bits of a density-capacity product, the half of it
## thermal_mass_fine_of multiplies apart.
const FINE_MASK := (1 << FINE_SHIFT) - 1
## The bound on a liquid portion, stated once (rulings R65 and R135 of the
## liquids plan's ledger, 2026-11-12; exact design 4.3 and 4.4, liquids
## design 4 and 7.4): 32 cells, 2^25 quanta, the most one OWNER_LIQUID
## portion, one substance of one cell, is taken to hold. A liquid portion
## is the solver's merge sum of one key (LiqMerge), entered by the
## bridge's build. It is no law of the physics. The settling design
## (2026-11-23, 7.4; its amendment 1's C14; its amendment 3's C33 and that
## call's note of 2026-12-27) bounds what a pool keeps and caps no arrival.
## At rest no cell holds more than a cell and a particle, except inside a
## region closed by obstacles that holds more than its room (7.4: matter is
## never deleted; gate H4 gives such a region C14's own verdict):
## odd:sealed, 25.5 cells of water in a sealed box of 24, rests with its
## fullest cell at 1_184_192 quanta and 4 cells over
## (tests/perf/liquids/settling/logs/amendment3/h9/odd.log). While a pour
## runs, the bound read at every tick's end is C33's, a gate: the probe's
## one-liquid pours are held at every tick's end to 1_310_976 quanta (on
## the record 1_053_495 in mercury, 1_081_131 in water); water poured onto
## mercury reached 1_580_945 at a tick's end, which the owner accepted on
## 2026-12-27 "as a known limit of this plan (limit 51), with a gate so
## that it cannot grow unnoticed; a fix is not part of this plan"; and the
## fills inside a tick are read by no gate: more than a cell and a quarter
## arrives there, in that pour up to 1_696_102 quanta at a mark of a tick
## under the flat law, the largest over its worst ticks (C33's note of
## 2026-12-27;
## tests/perf/liquids/settling/logs/amendment3/pour2_trace/README.md). The
## settling probe's deep column of mercury held 3_315_788 at its second
## tick, the fullest at a tick's end on the record of h9
## (tests/perf/liquids/settling/logs/amendment3/readings/fullest.txt).
## Under the laws before the settle stage a stream of a cell a tick stood
## 8_126_465 quanta, 7.75 cells, in one cell. The bound is the amount up to
## which every line of arithmetic that takes a liquid portion is exact, for
## every substance a solver's table admits (LiquidTableRange, asked where a
## solver takes its table): the fine and the coarse thermal mass, the
## energy's share, the temperature, the conduction clamp, the raw masses of
## the draft law. A portion above it is not cut and not lost: the bridge's
## build reports it in the tick's messages, once a tick, and the lines that
## hold a portion in a word (the merge's sum, a remove's operands) go on to
## the word's 2^31. The solver's cell mass, one word, leans on no portion
## but on the cell's whole fill, every key together (ruling R147 of
## 2026-11-12: stage 3b weighs a supported or majority particle at the
## cell's dominant density, LiqMass): a cell whose whole fill is at or
## under this bound weighs inside the word whatever its mix
## (LiquidTableRange's mass term), and the build measures each open cell's
## fill against it as well, every merge portion handed to the cell, the
## ones it refused among them, and says so, at the tick's boundary; between
## two boundaries nothing measures a cell (the twin stops on the store's
## assert, the device keeps the low word). With the registry as it stands
## the word holds to 159_072_862 quanta of fill, 151.7 cells, in a
## mercury-dominant cell and is passed from 159_072_863.
const PORTION_MAX_Q := 32 * FixedMath.FRAC_ONE

var width: int
var height: int
var cell_count: int

# Per slot, indexed cell * SLOTS + slot.
var substance := PackedInt32Array()
## FRAC_ONE scale: one full cell is 2^20 quanta.
var amount := PackedInt64Array()
var owner := PackedInt32Array()
## Slot index of the solvent for a dissolved portion, -1 for a room-taking one.
var solvent := PackedInt32Array()

# Per cell.
var count := PackedInt32Array()
## ENERGY_ONE scale: one cell of water warmed by one degree is 2^14 quanta.
## temperature_q() derives the temperature from it; an empty open cell holds 0.
var energy := PackedInt64Array()
var mask := PackedInt32Array()
var wall_substance := PackedInt32Array()
## POS_ONE scale: cells of fall distance carried to the next tick (spec 6.1).
var fall_carry := PackedInt64Array()
## Substance whose parcel owns the cell's advection carry, -1 for none (P6:
## the carry is state, so it lives here and not in the pass).
var rise_carry_sub := PackedInt32Array()
## POS_ONE scale: cells of rise that parcel carries to the next tick (P6).
var rise_carry := PackedInt64Array()
## 1 when the cell's powder did not move last tick.
var settled := PackedInt32Array()
var stamp_body := PackedInt32Array()
var stamp_cell := PackedInt32Array()
## FRAC_ONE scale.
var stamp_cov := PackedInt64Array()
var stamp_count := PackedInt32Array()

## Matter handed to the liquid solver this tick, {"cell": int,
## "substance": int, "kind": int, "amount": int, "energy": int}: the gas
## pass's trapped gas, the powder pass's grains entering liquid and the
## handoff pass's eroded sediment, each out of the world's books as the
## request is made (its amount zeroed, its energy_share taken), and the
## tick's liquid paint (CellTick._apply_liquid_paint: matter that was
## never in the world's books, entering at ambient and booked as the
## tick's paint); put in the canonical order by sort_spawn_requests. The
## bridge's apply hands the sorted list to the solver as its spawns and
## books it as handed until the next build returns it through the merge
## (liquids design 7.3 and 7.4; plan Tasks 13 and 15); begin_tick clears
## it, so a tick without a solver reports them as having no taker.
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
	energy.resize(cell_count)
	mask.resize(cell_count)
	wall_substance.resize(cell_count)
	fall_carry.resize(cell_count)
	rise_carry_sub.resize(cell_count)
	rise_carry_sub.fill(-1)
	rise_carry.resize(cell_count)
	settled.resize(cell_count)
	stamp_body.resize(cell_count * STAMP_SLOTS)
	stamp_cell.resize(cell_count * STAMP_SLOTS)
	stamp_cov.resize(cell_count * STAMP_SLOTS)
	stamp_count.resize(cell_count)


func begin_tick() -> void:
	spawn_requests.clear()
	overflow_count = 0


func sort_spawn_requests() -> void:
	## Puts spawn_requests in P3's canonical order, by cell, then substance,
	## then kind, then amount, then energy, so the list does not depend on
	## the order in which a pass's units appended the requests; every pass
	## that appends requests calls it at the end of its run. Equal requests
	## are interchangeable, so the sorted list is the same whatever the order
	## of the appends.
	spawn_requests.sort_custom(CellWorld._request_before)


func idx(x: int, y: int) -> int:
	return y * width + x


func cell_x(cell: int) -> int:
	return cell % width


func cell_y(cell: int) -> int:
	return cell / width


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


func add_portion(cell: int, sub: int, amt: int, own: int, solv: int = -1) -> int:
	## Adds amt of sub owned by own, merging into a portion with the same key.
	## Returns the slot, or -1 when the cell has no free slot: then nothing
	## changes and overflow_count grows. Energy is untouched; see
	## add_with_energy for matter that arrives with its energy.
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


func add_with_energy(cell: int, sub: int, amt: int, own: int, e: int) -> int:
	## add_portion plus e, the energy the arriving matter carries, added to
	## energy[cell] (R2: energy follows matter as a quantity, so no property
	## is read and no props are taken). A refused add (no free slot) returns
	## -1 and changes nothing.
	var s := add_portion(cell, sub, amt, own, -1)
	if s < 0:
		return -1
	energy[cell] += e
	return s


func move_amount(src: int, s: int, dst: int, m: int, props: CellProps) -> int:
	## Moves up to m of slot s from src to dst, merging at dst and carrying the
	## energy of the moved matter (R2): s_moved = thermal_mass_fine_of(m,
	## substance, props), the carried energy is energy_share(src, s_moved,
	## props), added at dst and subtracted from src. Returns the destination slot, or -1 when
	## the slot has nothing to move or dst has no free slot (nothing moves).
	## The source slot may be left at amount 0: call compact(src) when done
	## iterating its slots.
	var i := src * SLOTS + s
	m = mini(m, amount[i])
	if m <= 0:
		return -1
	var carried := energy_share(src, thermal_mass_fine_of(m, substance[i], props), props)
	var dst_slot := add_with_energy(dst, substance[i], m, owner[i], carried)
	if dst_slot < 0:
		return -1
	amount[i] -= m
	energy[src] -= carried
	return dst_slot


func move_owner(cell: int, slot: int, own: int) -> void:
	## Re-owns one slot (liquids design 7.5: a resting sediment becomes
	## powder; ruling R53) and never refuses. When the cell holds a portion
	## of the slot's substance and solvent under own, the slot merges into
	## it: its amount joins that portion, the slot is zeroed, the dissolved
	## portions it held follow it (their solvent re-pointed, R3: nothing is
	## dropped), and the cell is compacted, so no slot index of the cell
	## holds across a merge. Otherwise the slot is re-owned in place: the
	## owner is written and nothing else moves, so no free slot is needed,
	## no overflow is counted and the solvent links of its solutes stay as
	## they are. The energy is the cell's and does not move: R2 concerns a
	## change of cell, not of owner. A slot already under own is left as it
	## is (it would otherwise merge into itself).
	var i := cell * SLOTS + slot
	if owner[i] == own:
		return
	var d := find_portion(cell, substance[i], own, solvent[i])
	if d < 0:
		owner[i] = own
		return
	var base := cell * SLOTS
	amount[base + d] += amount[i]
	amount[i] = 0
	for s in range(count[cell]):
		if solvent[base + s] == slot:
			solvent[base + s] = d
	compact(cell)


func compact(cell: int) -> void:
	## Drops slots whose amount is 0 (R3: there is no dust threshold, a zero
	## amount is an empty slot) and dissolved portions whose solvent is
	## dropped, then rewrites the slots densely with solvent links re-pointed.
	## An orphaned solute's amount goes with its slot: unreachable until
	## dissolution exists, and the dissolution design (plan 2) must
	## precipitate before compaction or keep the solute as a room-taking
	## portion (design 5.2 R3, noted at the final review of 2026-11-01).
	var base := cell * SLOTS
	var n := count[cell]
	var keep := PackedInt32Array()
	for s in range(n):
		if amount[base + s] != 0:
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
	var amts := PackedInt64Array()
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
			amount[i] = 0
			owner[i] = OWNER_NONE
			solvent[i] = -1
	count[cell] = survivors.size()


func is_room_taking(i: int) -> bool:
	## Slot array index i. Gas and dissolved portions take no room (spec 4.3).
	return owner[i] != OWNER_GAS and solvent[i] == -1


func is_powder(i: int) -> bool:
	## Slot array index i. Whether the slot holds a powder portion as the
	## powder pass and erosion read one (ruling R54): powder-owned, room-
	## taking (not dissolved) and with amount (R3: a zero amount is an empty
	## slot awaiting compaction).
	return owner[i] == OWNER_POWDER and solvent[i] == -1 and amount[i] > 0


func room(cell: int) -> int:
	## FRAC_ONE scale: one cell less the room-taking amounts, never below 0;
	## a wall has none.
	if mask[cell] == MASK_WALL:
		return 0
	var taken := 0
	var base := cell * SLOTS
	for s in range(count[cell]):
		if is_room_taking(base + s):
			taken += amount[base + s]
	return maxi(0, FixedMath.FRAC_ONE - taken)


func gas_quantity(cell: int) -> int:
	## FRAC_ONE scale: the sum of the gas-owned amounts.
	var q := 0
	var base := cell * SLOTS
	for s in range(count[cell]):
		if owner[base + s] == OWNER_GAS:
			q += amount[base + s]
	return q


func owner_amount(cell: int, own: int) -> int:
	## FRAC_ONE scale: the room-taking amount held by one owner.
	var a := 0
	var base := cell * SLOTS
	for s in range(count[cell]):
		if owner[base + s] == own and solvent[base + s] == -1:
			a += amount[base + s]
	return a


func powder_amount(cell: int) -> int:
	return owner_amount(cell, OWNER_POWDER)


func liquid_amount(cell: int, props: CellProps) -> int:
	## FRAC_ONE scale: the room-taking OWNER_LIQUID amount of the substances
	## that are not gas-phase, the liquid and the sediment (liquids design
	## 7.4, builder check 2: the cell world's reading of the solver's
	## fill_liquid, so the gas pass's closed rule, which reads it against
	## LIQ_MIN_Q, agrees with the solver's free-surface rule; the powder
	## pass's hand-off rule read it until ruling R63 and reads the liquid
	## alone now, carrier_amount and liquid_density). A bubble, an
	## OWNER_LIQUID portion of a gas-phase substance, takes room
	## (is_room_taking) but is not liquid.
	var a := 0
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		if owner[i] == OWNER_LIQUID and solvent[i] == -1 and props.phase[substance[i]] != SubstanceDef.Phase.GAS:
			a += amount[i]
	return a


func carrier_amount(cell: int, props: CellProps) -> int:
	## FRAC_ONE scale: the amount of the cell's liquid, the carrier of the
	## draft law (rulings R56, R57): Σ amount over the room-taking
	## OWNER_LIQUID portions of LIQUID-phase substances. It is
	## liquid_density's divisor and what erosion's gate and the powder
	## pass's sink gate (R63) read against LIQ_MIN_Q, so the gates and the
	## measure read the same portions;
	## sediment, bubbles, dissolved portions and other owners' matter are no
	## part of it. Each of its portions is a liquid portion, a merge sum of
	## the bridge, at most PORTION_MAX_Q = 2^25 quanta (the bound, which the
	## build reports a portion above), and a cell has at most SLOTS
	## portions: under 2^28.
	var a := 0
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		if owner[i] == OWNER_LIQUID and solvent[i] == -1 and props.phase[substance[i]] == SubstanceDef.Phase.LIQUID:
			a += amount[i]
	return a


func carrier_mass(cell: int, props: CellProps) -> int:
	## Raw products (FRAC_ONE amount times FRAC density, never divided): the
	## mass of the cell's liquid, Σ amount * density_q over the portions
	## carrier_amount sums. It is liquid_density's dividend and what the
	## draft law weighs a float load against (ruling R56). The amounts sum
	## under 2^28 quanta (carrier_amount) and the density_q of a substance
	## a solver carries is under 2^26 (LiquidTableRange, where a solver
	## takes its table: a portion at the bound weighs inside a signed word,
	## 32 * density_q under 2^31; mercury is under 2^24), so the summed
	## products stay under 2^54 (D4), and past the bound they hold while
	## they stay under 2^63.
	var m := 0
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		if owner[i] == OWNER_LIQUID and solvent[i] == -1 and props.phase[substance[i]] == SubstanceDef.Phase.LIQUID:
			m += amount[i] * props.density_q[substance[i]]
	return m


func liquid_density(cell: int, props: CellProps) -> int:
	## FRAC scale: the density of the cell's liquid, core 6.3's rho_l (ruling
	## R50 a) and what a powder must be denser than to sink into the cell
	## (ruling R63): carrier_mass / carrier_amount (ruling R57), which is (Σ amount
	## * density_q) / Σ amount over the room-taking OWNER_LIQUID portions of
	## LIQUID-phase substances, the products summed and divided once, floor;
	## 0 when the cell holds no such portion. It is the amount-weighted mean
	## of the liquids' densities, so it does not depend on the fill (clear
	## water reads 1_048_576 at any amount), and sediment, bubbles,
	## dissolved portions and other owners' matter are no part of it. The
	## dividend's bound is carrier_mass's, under 2^54 (D4).
	var a := carrier_amount(cell, props)
	if a == 0:
		return 0
	return carrier_mass(cell, props) / a


func liquid_fine_mass(cell: int, props: CellProps) -> int:
	## FINE scale: Σ thermal_mass_fine_of over every OWNER_LIQUID portion,
	## bubbles and dissolved portions included (the solver's particles carry
	## energy whatever their kind), each portion's product shifted and the
	## results summed; 0 without liquid.
	var m := 0
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		if owner[i] == OWNER_LIQUID:
			m += thermal_mass_fine_of(amount[i], substance[i], props)
	return m


func liquid_energy_share(cell: int, props: CellProps) -> int:
	## ENERGY scale: energy_share(cell, liquid_fine_mass(cell, props), props),
	## the share of the cell's energy its liquid carries, floor (liquids
	## design 7.4 step 1: what leaves the cell at the build is formed by the
	## same function on the same state as the apply's set_energy, so the
	## solver is given exactly this); 0 without liquid.
	return energy_share(cell, liquid_fine_mass(cell, props), props)


func body_coverage(cell: int) -> int:
	## FRAC_ONE scale: the sum of the body-owned amounts.
	var a := 0
	var base := cell * SLOTS
	for s in range(count[cell]):
		if owner[base + s] >= OWNER_BODY_BASE:
			a += amount[base + s]
	return a


func room_taking_density(cell: int, props: CellProps) -> int:
	## Mass of the room-taking content per cell volume, FRAC scale:
	## Σ (amount * density_q) >> FRAC_SHIFT, each portion's product shifted
	## (its mass_of) and the masses summed; 0 for an empty cell.
	var d := 0
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		if is_room_taking(i):
			d += mass_of(amount[i], substance[i], props)
	return d


func mass_of(amt: int, sub: int, props: CellProps) -> int:
	## (amt * density_q[sub]) >> FRAC_SHIFT: a FRAC amount times a FRAC density
	## is a 2^40 product, shifted back to the FRAC scale, floor (4.3's mass_q).
	## The product stays in 64 bits for any amount a word holds, 2^31,
	## times any density_q a word holds: a liquid portion at its bound,
	## PORTION_MAX_Q = 2^25, of the densest substance a solver's table
	## admits (under 2^26) is a product under 2^51 and a mass under 2^31.
	return (amt * props.density_q[sub]) >> FixedMath.FRAC_SHIFT


func thermal_mass(cell: int, props: CellProps) -> int:
	## FRAC scale (4.3's cap_q): Σ (mass_of * heat_capacity_q) >> FRAC_SHIFT
	## over the portions, each portion's product shifted and the results
	## summed, so a cell's thermal mass is the sum of its portions'
	## thermal_mass_of; plus (density_q[w] * heat_capacity_q[w]) >> FRAC_SHIFT
	## for a wall cell of material w (the material at one full cell); 0 for an
	## empty open cell. Never floored to a minimum: a trace may read 0.
	var m := 0
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		m += thermal_mass_of(amount[i], substance[i], props)
	if mask[cell] == MASK_WALL:
		var w := wall_substance[cell]
		m += (props.density_q[w] * props.heat_capacity_q[w]) >> FixedMath.FRAC_SHIFT
	return m


func thermal_mass_of(amt: int, sub: int, props: CellProps) -> int:
	## The same chain for one portion: (mass_of(amt, sub) * heat_capacity_q[sub])
	## >> FRAC_SHIFT, the FRAC mass times the FRAC heat capacity shifted back
	## to the FRAC scale, floor. The second product is at most amt *
	## density_q * heat_capacity_q / 2^20: with the density-capacity product
	## under 2^42 (design 4.3) it is under 2^47 for a liquid portion at its
	## bound, 2^25 quanta, and under 2^53 for the 2^31 quanta a word holds;
	## the result is under 2^27 at the bound.
	return (mass_of(amt, sub, props) * props.heat_capacity_q[sub]) >> FixedMath.FRAC_SHIFT


func thermal_mass_fine_of(amt: int, sub: int, props: CellProps) -> int:
	## FINE scale (2^30): (amt * density_q[sub] * heat_capacity_q[sub]) >>
	## FINE_SHIFT, the triple product of three 2^20 values shifted to 2^30,
	## floor: one full cell of water is 2^30, of air 309_165. The triple
	## product is not formed in one word (rulings R65 and R135 of the
	## liquids plan's ledger, 2026-11-12: a liquid portion may hold
	## PORTION_MAX_Q, 2^25 quanta, where the 64-bit product wrapped from
	## eight cells of water, 2^23 quanta against its 2^40, and from two
	## cells of a substance at the data's bound). With P = density_q *
	## heat_capacity_q split at the shift, P = hi * 2^30 + lo:
	##   amt * hi + ((amt * lo) >> FINE_SHIFT)
	## which is floor(amt * P / 2^30) exactly, amt * hi * 2^30 being a
	## multiple of 2^30, and so the figure the one product gave wherever
	## that fitted: no result moves. lo is under 2^30, so amt * lo stays in
	## 64 bits for every amount under 2^33, any amount a word holds; P fits
	## for two quanta that are words; and the sum is the fine mass itself,
	## under 2^37 for a portion at the bound and under 2^43 at a word's
	## 2^31 while P is under 2^42. The data's two bounds stand (design 4.3,
	## enforced over the registry by substance_energy_ceiling): a gas's P
	## under 2^32 (density_ppm * heat_capacity_ppm below 3_906_250_000; air
	## is 1258 * 251_658) and every other phase's under 2^42 (the ppm
	## product below 4_000_000_000_000; water is 2^40), the second now for
	## what a solver's particle of one cell carries in words
	## (LiquidMath.thermal_mass_fine: FRAC_ONE * P under 2^62), which
	## LiquidTableRange holds on the quanta where a solver takes its table.
	var product := props.density_q[sub] * props.heat_capacity_q[sub]
	return amt * (product >> FINE_SHIFT) + ((amt * (product & FINE_MASK)) >> FINE_SHIFT)


func thermal_mass_fine(cell: int, props: CellProps) -> int:
	## FINE scale: Σ thermal_mass_fine_of over the portions, each portion's
	## product shifted and the results summed, plus thermal_mass_fine_of(
	## FRAC_ONE, w) for a wall cell of material w; 0 for an empty open cell.
	var m := 0
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		m += thermal_mass_fine_of(amount[i], substance[i], props)
	if mask[cell] == MASK_WALL:
		m += thermal_mass_fine_of(FixedMath.FRAC_ONE, wall_substance[cell], props)
	return m


func energy_share(cell: int, s_moved: int, props: CellProps) -> int:
	## R2, ENERGY scale: the energy that fine thermal mass s_moved (a
	## thermal_mass_fine_of value) leaving the cell carries: energy[cell] when
	## s_moved >= thermal_mass_fine(cell) (moving everything carries
	## everything), else mul_div(energy[cell], s_moved, thermal_mass_fine(cell)),
	## floor, the remainder staying with the cell; 0 when the fine thermal
	## mass is 0. The quotient is FixedMath.mul_div_wide's (rulings R65 and
	## R135 of the liquids plan's ledger, 2026-11-12): mul_div's own
	## figure wherever the energy times the fine mass fits 64 bits (an
	## energy below 2^31 times a fine mass below 2^32 always does), and the
	## same floor past it, where a cell holding a liquid portion at its
	## bound stands: a fine mass under 2^37 a portion and under 2^40 a
	## cell of six, an energy under 2^37 at the 10_000-degree ceiling (six
	## portions of a substance at the data's bound: 6 * 2^27 of thermal
	## mass at 655_360_000, 125_829_120_000), a product of up to 77 bits.
	## s_moved is under the cell's mass here, so the share is under the
	## energy.
	## The floor biases a cell that only gives toward warming (the remainder
	## stays with it each move, R1): measured 292.997 to 294.613 K over
	## about fifty ticks for a cell painted with 62_916 quanta of steam every
	## tick, then steady; accepted at the final review of 2026-11-01. The
	## unbiased share, rounded to nearest, (2 * E * s + C) / (2 * C), stays
	## exact and conserving if it ever matters (R2).
	var c := thermal_mass_fine(cell, props)
	if c == 0:
		return 0
	if s_moved >= c:
		return energy[cell]
	return FixedMath.mul_div_wide(energy[cell], s_moved, c)


func conductivity_of(cell: int, props: CellProps) -> int:
	## FRAC scale: walls read their material's conductivity_q; else the
	## amount-weighted mean mul_div(Σ amount * conductivity_q >> FRAC_SHIFT,
	## FRAC_ONE, Σ amount), each portion's product shifted before the sum;
	## 0 when the cell is empty. The sum of the shifted products times
	## FRAC_ONE is at most Σ amount * conductivity_q: six liquid portions
	## at their bound, under 2^28 quanta, keep it in 64 bits for any
	## conductivity_q under 2^35 (the registry's largest is under 2^20,
	## the unit fixture's iron under 2^27).
	if mask[cell] == MASK_WALL:
		return props.conductivity_q[wall_substance[cell]]
	var k := 0
	var total := 0
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		k += (amount[i] * props.conductivity_q[substance[i]]) >> FixedMath.FRAC_SHIFT
		total += amount[i]
	if total == 0:
		return 0
	return FixedMath.mul_div(k, FixedMath.FRAC_ONE, total)


func temperature_q(cell: int, props: CellProps) -> int:
	## TEMP scale (4.3's temp_q): (energy << 22) / thermal_mass, 2^14 energy
	## over 2^20 capacity to 2^16 temperature, floor; 0 when the thermal mass
	## is 0 (the cell has no temperature). The shift holds an energy under
	## 2^41: a cell of six liquid portions at their bound of a substance at
	## the data's bound holds under 2^37 at the 10_000-degree ceiling
	## (energy_share's figure).
	var c := thermal_mass(cell, props)
	if c == 0:
		return 0
	return (energy[cell] << 22) / c


func e_ambient(cap: int) -> int:
	## ENERGY scale: (cap * T_AMBIENT_Q) >> 22, the energy thermal mass cap
	## holds at ambient, 2^20 capacity times 2^16 temperature shifted to 2^14
	## energy, floor (4.3's e_amb_q, the floor the creation rule applies).
	return (cap * T_AMBIENT_Q) >> 22


func energy_at(s: int, t_q: int) -> int:
	## ENERGY scale: (s * t_q) >> 22, the energy of thermal mass s at
	## temperature t_q, the same scales and floor as e_ambient.
	return (s * t_q) >> 22


func ambient_energy_of(amt: int, sub: int, props: CellProps) -> int:
	## ENERGY scale: the energy amt of sub carries when it enters at ambient
	## (ambient air filling a sky body's deficit), the fine proportion of the
	## creation figure, so that an injection agrees with set_ambient:
	##   e_full = e_ambient(thermal_mass_of(FRAC_ONE, sub))          ENERGY, a full cell created at ambient
	##   e      = mul_div(e_full, thermal_mass_fine_of(amt, sub),
	##                    thermal_mass_fine_of(FRAC_ONE, sub))        ENERGY, floor
	## A full cell of air gives exactly e_ambient(301) = 1378, where the fine
	## chain's own (309_165 * T_AMBIENT_Q) >> 32 would read 1382; 100_000
	## quanta give mul_div(1378, 29_484, 309_165) = 131; a full cell of water
	## 4_800_512; 0 for the empty id or a massless substance (a full cell's
	## fine mass 0). e_full is under 2^25 while the density-capacity product
	## is under 2^42 (a full cell's thermal mass under 2^22 at T_AMBIENT_Q,
	## under 2^25), and a fine mass under 2^37, a liquid portion at its
	## bound, keeps the product in 64 bits (2^62); the callers are the
	## paints, at most a cell, and the sky's and the pools' air.
	var s_full := thermal_mass_fine_of(FixedMath.FRAC_ONE, sub, props)
	if s_full == 0:
		return 0
	var e_full := e_ambient(thermal_mass_of(FixedMath.FRAC_ONE, sub, props))
	return FixedMath.mul_div(e_full, thermal_mass_fine_of(amt, sub, props), s_full)


func set_ambient(cell: int, props: CellProps) -> void:
	## energy[cell] = e_ambient(thermal_mass(cell, props)): the cell holds at
	## ambient whatever its matter and wall amount to; 0 for an empty open cell.
	energy[cell] = e_ambient(thermal_mass(cell, props))


func reset_energy_ambient(props: CellProps) -> void:
	## set_ambient on every cell.
	for cell in range(cell_count):
		set_ambient(cell, props)


func state_hash() -> int:
	## P7, the replay signature: FNV-1a 64 over the state arrays in this
	## order: substance, amount, owner, solvent, count, energy, mask,
	## wall_substance, fall_carry, rise_carry_sub, rise_carry, settled,
	## stamp_body, stamp_cell, stamp_cov, stamp_count, element by element,
	## then width and height, each value folded by FixedMath.fnv1a64 starting
	## from FixedMath.FNV_OFFSET.
	var h := FixedMath.FNV_OFFSET
	h = _fold_i32(h, substance)
	h = _fold_i64(h, amount)
	h = _fold_i32(h, owner)
	h = _fold_i32(h, solvent)
	h = _fold_i32(h, count)
	h = _fold_i64(h, energy)
	h = _fold_i32(h, mask)
	h = _fold_i32(h, wall_substance)
	h = _fold_i64(h, fall_carry)
	h = _fold_i32(h, rise_carry_sub)
	h = _fold_i64(h, rise_carry)
	h = _fold_i32(h, settled)
	h = _fold_i32(h, stamp_body)
	h = _fold_i32(h, stamp_cell)
	h = _fold_i64(h, stamp_cov)
	h = _fold_i32(h, stamp_count)
	h = FixedMath.fnv1a64(h, width)
	h = FixedMath.fnv1a64(h, height)
	return h


func copy_from(other: CellWorld) -> void:
	## Takes the other world's dimensions and a duplicate of every state array
	## (what P6 saves and loads, so the copy hashes equal). The per-tick spawn
	## requests and overflow count are not state and are left as they are.
	width = other.width
	height = other.height
	cell_count = other.cell_count
	substance = other.substance.duplicate()
	amount = other.amount.duplicate()
	owner = other.owner.duplicate()
	solvent = other.solvent.duplicate()
	count = other.count.duplicate()
	energy = other.energy.duplicate()
	mask = other.mask.duplicate()
	wall_substance = other.wall_substance.duplicate()
	fall_carry = other.fall_carry.duplicate()
	rise_carry_sub = other.rise_carry_sub.duplicate()
	rise_carry = other.rise_carry.duplicate()
	settled = other.settled.duplicate()
	stamp_body = other.stamp_body.duplicate()
	stamp_cell = other.stamp_cell.duplicate()
	stamp_cov = other.stamp_cov.duplicate()
	stamp_count = other.stamp_count.duplicate()


static func _request_before(a: Dictionary, b: Dictionary) -> bool:
	## The total order of sort_spawn_requests: cell, substance, kind, amount,
	## energy.
	if a["cell"] != b["cell"]:
		return a["cell"] < b["cell"]
	if a["substance"] != b["substance"]:
		return a["substance"] < b["substance"]
	if a["kind"] != b["kind"]:
		return a["kind"] < b["kind"]
	if a["amount"] != b["amount"]:
		return a["amount"] < b["amount"]
	return a["energy"] < b["energy"]


static func _fold_i32(h: int, values: PackedInt32Array) -> int:
	## Folds every element of a 32-bit array into the hash in order.
	for v in values:
		h = FixedMath.fnv1a64(h, v)
	return h


static func _fold_i64(h: int, values: PackedInt64Array) -> int:
	## Folds every element of a 64-bit array into the hash in order.
	for v in values:
		h = FixedMath.fnv1a64(h, v)
	return h
