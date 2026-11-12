class_name TestHandoffPass
extends RefCounted
## Unit tests for the handoff pass (liquids design 2026-11-02, 7.5; core
## 6.3 in quanta; plan Task 14; rulings R37, R39, R50 to R60, R62 and R64). Sediment
## rest: a liquid-owned portion of a powder-phase substance in a cell over
## an obstacle (or over the grid's edge) whose readback velocity is under 8
## * REST_SPEED_Q on each axis moves to OWNER_POWDER and its remove is
## queued on the bridge, unless the cell's own liquid is at least as dense
## as the grain and can carry it: the light sediment stays, in slot order,
## while its mass fits the mass of the cell's liquid (the draft law, R56).
## Erosion and lift: a settled powder cell gives one powder portion per
## tick to a sediment spawn request in a 4-neighbour holding LIQ_MIN_Q of
## liquid (R57), with the energy_share of the eroded fine mass. Each such
## neighbour makes the portion an offer by its own liquid (R59): above its
## critical speed min(amount, EROSION_RATE_TICK_Q * (v - v_crit) / v_crit)
## when the powder is denser than that liquid, on any side; when it is
## not, the powder is light in that liquid and only the neighbour above
## the cell lifts it (R62), at any speed, by min(amount, spare /
## density), the spare being the mass of that neighbour's liquid less
## its light sediment (R56). The portion is the first in slot order with a
## positive offer (R58) and goes to the neighbour offering the most, the
## first in the order right, down, left, up. Every expected quantum is
## derived by hand in its test's comment from the chains of CellWorld and
## FixedMath (exact T1) and every assertion is an integer equality. The
## fixtures: an 8x8 world with an iron ring and air ONE at ambient in every
## open cell (or a bare world without walls) and a LiquidBridge whose
## readback is built by hand, every velocity 0 unless the test sets it, and
## whose obstacle mask is 1 exactly on the wall cells, as the apply of the
## tick before leaves it for a world without settled powder. The round trip
## runs the real tick over LiquidTestHelpers.cauldron with the twin solver.
##
## The figures the erosion tests share. EROSION_K_Q squared is 52_428 *
## 52_428 = 2_748_695_184. Sand (density_q 2_621_440) beside clear water
## (CellWorld.liquid_density 1_048_576, water's density_q, at any fill):
## the rational is 2_748_695_184 * (2_621_440 - 1_048_576 = 1_572_864) /
## 1_048_576 = 2_748_695_184 * 3 / 2 = 4_123_042_776, and 64_210 squared
## is 4_122_924_100, 64_211 squared 4_123_052_521, so v_crit = 64_210. The
## pile cell [air ONE gas, sand ONE powder] at ambient: thermal masses
## (1258 * 251_658) >> 20 = 301 and (2_621_440 * 209_715 =
## 549_755_289_600) >> 20 = 524_287, together 524_588, the energy (524_588
## * 19_202_048 = 10_073_163_956_224) >> 22 = 2_401_629 (remainder
## 1_835_008); fine thermal masses (2^20 * 1258 * 251_658 =
## 331_964_234_072_064) >> 30 = 309_165 and (2^20 * 549_755_289_600) >> 30
## = 536_870_400, together C = 537_179_565. m quanta of sand have the fine
## mass (m * 549_755_289_600) >> 30 and leave with energy_share = 2_401_629
## * that / 537_179_565, formed before the amount leaves.
##
## The figures the draft law's tests share. A mass is the raw product
## amount * density_q: a quantum of ash weighs 2^19, of water 2^20, of
## mercury 27 * 2^19, so water ONE / 8 carries 2^37, ONE / 4 2^38, ONE / 2
## 2^39 and ONE 2^40, and ash ONE weighs 2^39. The pile cell [air ONE gas,
## ash ONE powder] at ambient holds 481_426 over the fine mass C =
## 107_683_245 (derived in handoff_erosion_lighter_powder_floats); m quanta
## of ash have the fine mass (m * 109_951_057_920) >> 30.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const GAS := CellWorld.OWNER_GAS
const POWDER := CellWorld.OWNER_POWDER
const LIQUID := CellWorld.OWNER_LIQUID
const SEDIMENT := CellWorld.KIND_SEDIMENT
const REMOVE := LiquidEdits.REMOVE
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
## The rest rule's bound on each axis: 8 * REST_SPEED_Q = 5_240.
const REST := 8 * LiquidConstants.REST_SPEED_Q
## The erosion fixtures' pile cell (3, 6) and its right neighbour (4, 6),
## the pool, in the 8x8 ring world.
const PILE := 51
const POOL := 52
## The cell above the pile, (3, 5): the one neighbour whose liquid lifts a
## light powder (ruling R62). The rate law's fixtures keep the pool
## beside the pile.
const OVER := 43
## The rest fixtures' cell (2, 6) of the ring world, over the floor wall
## (2, 7) = 58, and the open cell above it, (2, 5).
const FLOOR := 50
const ABOVE := 42
## ambient_energy_of(ONE, water): a full cell of water at ambient.
const E_WATER := 4_800_512
## The ambient energy of the pile cell [air ONE gas, sand ONE powder].
const E_PILE := 2_401_629
## The two powders _boundary_props adds at the density of water.
const SILT := 9
const LOAM := 10
## The tick at which the round trip's grain rests and the state hash at
## that tick's hash point (CellTick.state_hash: the world's folded with the
## twin's), both pinned by replay at the commit of plan Task 14.
const REST_TICK := 2
const REST_HASH := -6883254615071834063
## The round trip's bound on its ticks.
const ROUND_TICKS := 6


static func run_tests() -> Array:
	return [
		_test_sediment_rests_to_powder(),
		_test_sediment_full_cell_rests_in_place(),
		_test_sediment_light_grain_stays(),
		_test_rest_draft_boundary(),
		_test_rest_running_load(),
		_test_rest_at_the_portion_bound(),
		_test_lift_offer_at_the_portion_bound(),
		_test_rest_restart_after_merge(),
		_test_sediment_rest_marks_and_keeps_energy(),
		_test_sediment_off_grid_bottom_rests(),
		_test_sediment_speed_bounds(),
		_test_sediment_dissolved_portion_stays(),
		_test_sediment_reads_bridge_mask(),
		_test_critical_speed(),
		_test_erosion_quanta(),
		_test_erosion_speed_threshold(),
		_test_erosion_lighter_powder_floats(),
		_test_erosion_light_offer(),
		_test_erosion_lift_own_liquid(),
		_test_erosion_fill_independent(),
		_test_erosion_energy_share(),
		_test_erosion_capped_by_amount(),
		_test_erosion_emptied_cell_clears_flag(),
		_test_erosion_skips_dissolved_and_empty(),
		_test_erosion_first_portion_with_offer(),
		_test_erosion_fastest_neighbour_and_tie(),
		_test_erosion_taker_by_offer(),
		_test_erosion_neighbours_in_bounds(),
		_test_erosion_needs_settled_and_liquid(),
		_test_erosion_massless_liquid_never(),
		_test_erosion_diagonal_speed(),
		_test_requests_sorted_and_marked(),
		_test_rest_before_erosion(),
		_test_rest_walk_completes_before_erosion(),
		_test_rest_round_trip_books(),
	]


static func _world(width: int = 8, height: int = 8) -> CellWorld:
	## A width by height world with an iron wall on its outer ring and air
	## ONE at ambient (energy 1378) in every open cell.
	var w := CellWorld.new(width, height)
	var p := L.props()
	for cell in range(w.cell_count):
		var x := w.cell_x(cell)
		var y := w.cell_y(cell)
		if x == 0 or y == 0 or x == width - 1 or y == height - 1:
			w.mask[cell] = CellWorld.MASK_WALL
			w.wall_substance[cell] = H.IRON
	H.fill_air(w, p)
	return w


static func _bare(width: int, height: int) -> CellWorld:
	## A width by height world without a wall: air ONE at ambient in every
	## cell, so its edge cells have neighbours off the grid.
	var w := CellWorld.new(width, height)
	H.fill_air(w, L.props())
	return w


static func _bridge(w: CellWorld, p: CellProps) -> LiquidBridge:
	## A bridge over the world as a build and the apply before it leave it
	## for the handoff pass: a readback of the world's size with every
	## velocity 0 and the obstacle mask 1 exactly on the world's wall cells.
	var b := LiquidBridge.new(w, p)
	var r := BridgeReadback.new()
	r.width = w.width
	r.height = w.height
	r.vel_x.resize(w.cell_count)
	r.vel_x.fill(0)
	r.vel_y.resize(w.cell_count)
	r.vel_y.fill(0)
	b.readback = r
	for cell in range(w.cell_count):
		b.obstacle_mask[cell] = 1 if w.mask[cell] == CellWorld.MASK_WALL else 0
	return b


static func _vel(b: LiquidBridge, cell: int, vx: int, vy: int) -> void:
	## Sets the readback velocity of the cell (POS_ONE per tick).
	b.readback.vel_x[cell] = vx
	b.readback.vel_y[cell] = vy


static func _sediment(w: CellWorld, p: CellProps, cell: int, sub: int, amount: int) -> void:
	## Adds amount of sub as OWNER_LIQUID to the cell (sediment when sub is
	## a powder-phase substance) and sets the cell's energy to ambient.
	w.add_portion(cell, sub, amount, LIQUID)
	w.set_ambient(cell, p)


static func _pile(w: CellWorld, p: CellProps, cell: int, sub: int, amount: int) -> void:
	## Adds amount of sub as OWNER_POWDER to the cell, flags the cell
	## settled as the powder pass does for a pile that did not move, and
	## sets the cell's energy to ambient.
	w.add_portion(cell, sub, amount, POWDER)
	w.settled[cell] = 1
	w.set_ambient(cell, p)


static func _pool(w: CellWorld, p: CellProps, cell: int, sub: int, amount: int) -> void:
	## Replaces what the cell holds by amount of sub as OWNER_LIQUID alone,
	## at ambient (a cell of a pool: no atmosphere).
	for s in range(w.count[cell]):
		w.amount[cell * CellWorld.SLOTS + s] = 0
	w.compact(cell)
	w.add_portion(cell, sub, amount, LIQUID)
	w.set_ambient(cell, p)


static func _run(w: CellWorld, p: CellProps, b: LiquidBridge) -> ChunkSleep:
	## Runs the pass once with every chunk active and none changed, and
	## returns the tracker, whose changed flags are the pass's marks.
	var sleep := H.awake(w)
	HandoffPass.new().run(w, p, b, sleep)
	return sleep


static func _slots(w: CellWorld, cell: int) -> Array[int]:
	## The cell's slots as [substance, amount, owner, ...] in slot order.
	var out: Array[int] = []
	for s in range(w.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		out.append_array([w.substance[i], w.amount[i], w.owner[i]])
	return out


static func _requests(w: CellWorld) -> Array[int]:
	## The world's spawn requests as [cell, substance, kind, amount,
	## energy, ...] in their order.
	var out: Array[int] = []
	for r in w.spawn_requests:
		var cell: int = r["cell"]
		var sub: int = r["substance"]
		var kind: int = r["kind"]
		var amount: int = r["amount"]
		var energy: int = r["energy"]
		out.append_array([cell, sub, kind, amount, energy])
	return out


static func _edit_rows(e: LiquidEdits) -> Array[int]:
	## The edits as [cell, kind, a, b, c, d, ...] in their order.
	var rows: Array[int] = []
	for i in range(e.size()):
		rows.append_array([e.cell[i], e.kind[i], e.a[i], e.b[i], e.c[i], e.d[i]])
	return rows


static func _slots_text(w: CellWorld, cell: int) -> String:
	## "sub:amount/owner ..." for the cell's slots, with its energy.
	var parts := PackedStringArray()
	for s in range(w.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		parts.append("%d:%d/%d" % [w.substance[i], w.amount[i], w.owner[i]])
	return "[" + " ".join(parts) + "] e %d" % w.energy[cell]


static func _rest_at(vx: int, vy: int) -> int:
	## Sand ONE / 4 as OWNER_LIQUID in the ring world's cell (2, 6) over the
	## floor wall with the readback velocity (vx, vy) there, the pass run
	## once: 1 when the portion is powder-owned with exactly its remove
	## queued, 0 when it is liquid-owned with no edit, -1 otherwise.
	var p := L.props()
	var w := _world()
	var b := _bridge(w, p)
	_sediment(w, p, FLOOR, H.SAND, ONE / 4)
	_vel(b, FLOOR, vx, vy)
	_run(w, p, b)
	var rested: Array[int] = [H.AIR, ONE, GAS, H.SAND, 262_144, POWDER]
	var stayed: Array[int] = [H.AIR, ONE, GAS, H.SAND, 262_144, LIQUID]
	var remove: Array[int] = [FLOOR, REMOVE, H.SAND, SEDIMENT, 262_144, 262_144]
	if _slots(w, FLOOR) == rested and _edit_rows(b.edits) == remove:
		return 1
	if _slots(w, FLOOR) == stayed and b.edits.size() == 0:
		return 0
	return -1


static func _beside(p: CellProps, pile_sub: int, pool_sub: int, pool_amount: int = ONE, at: int = POOL) -> CellWorld:
	## The ring world with a settled pile of pile_sub ONE (beside the cell's
	## air) in PILE and pool_amount of pool_sub alone in the cell at, both
	## at ambient: POOL, the pile's right neighbour, unless OVER, the cell
	## above the pile, is given.
	var w := _world()
	_pile(w, p, PILE, pile_sub, ONE)
	_pool(w, p, at, pool_sub, pool_amount)
	return w


static func _eroded_at(w: CellWorld, p: CellProps, vx: int, vy: int, at: int = POOL) -> Array[int]:
	## Runs the pass over a _beside world with the readback velocity (vx,
	## vy) in the liquid's cell at (POOL unless given): [PILE's powder
	## amount, PILE's energy, the mark of the world's one chunk, the number
	## of requests] and then the requests' rows.
	var b := _bridge(w, p)
	_vel(b, at, vx, vy)
	var sleep := _run(w, p, b)
	var out: Array[int] = [w.powder_amount(PILE), w.energy[PILE], sleep.changed[0], w.spawn_requests.size()]
	out.append_array(_requests(w))
	return out


static func _around(p: CellProps, cells: Array[int], subs: Array[int], amounts: Array[int],
		speeds: Array[int]) -> Array[int]:
	## A settled sand pile ONE (beside the cell's air, at ambient) in cell
	## (3, 5) = 43 of the ring world and amounts[k] of subs[k] alone, as
	## OWNER_LIQUID at ambient, in cells[k] with the readback velocity
	## (speeds[k], 0), the pass run once: the requests' rows, then the
	## pile's sand left and its energy.
	var w := _world()
	var b := _bridge(w, p)
	_pile(w, p, 43, H.SAND, ONE)
	for k in range(cells.size()):
		_pool(w, p, cells[k], subs[k], amounts[k])
		_vel(b, cells[k], speeds[k], 0)
	_run(w, p, b)
	var out := _requests(w)
	out.append_array([w.powder_amount(43), w.energy[43]])
	return out


static func _boundary_props() -> CellProps:
	## The fixture's substances and two more powders at the density of
	## water: silt (SILT = 9), authored at 1_000_000 ppm of density,
	## density_q 1_048_576, exactly water's, and loam (LOAM = 10), at
	## 1_000_001 ppm, density_q (1_000_001 * 2^20 = 1_048_577_048_576) /
	## 10^6 floored = 1_048_577, one quantum denser. The heat capacity of
	## both is sand's, 200_000 ppm (209_715).
	var p := L.props()
	p.add_ppm("Silt", SubstanceDef.Phase.POWDER, 1_000_000, 200_000, 300_000, 10_000_000, Color.WHITE, 1_000_000)
	p.add_ppm("Loam", SubstanceDef.Phase.POWDER, 1_000_001, 200_000, 300_000, 10_000_000, Color.WHITE, 1_000_000)
	return p


static func _rest_of(p: CellProps, portions: Array) -> Array[int]:
	## The ring world's cell (2, 6) over the floor wall holding, beside its
	## air, the liquid-owned portions [substance, amount, ...] at ambient,
	## with the readback velocity (0, 0), the pass run once: the cell's
	## slots [substance, amount, owner, ...], -1, the edits' rows, -1, the
	## chunk's mark, and 1 when the world's state hash is as it was.
	var w := _world()
	var b := _bridge(w, p)
	for k in range(0, portions.size(), 2):
		var sub: int = portions[k]
		var amount: int = portions[k + 1]
		w.add_portion(FLOOR, sub, amount, LIQUID)
	w.set_ambient(FLOOR, p)
	var hash_before := w.state_hash()
	var sleep := _run(w, p, b)
	var out := _slots(w, FLOOR)
	out.append(-1)
	out.append_array(_edit_rows(b.edits))
	out.append_array([-1, sleep.changed[0], 1 if w.state_hash() == hash_before else 0])
	return out


static func _rest_row(slots: Array, removes: Array) -> Array[int]:
	## The row _rest_of gives for a cell left with its air and the slots
	## [substance, amount, owner, ...] and with the removes of [substance,
	## amount, ...] queued in that order. A cell with a remove is marked
	## and its hash moved; one without is neither.
	var out: Array[int] = [H.AIR, ONE, GAS]
	for value: int in slots:
		out.append(value)
	out.append(-1)
	for k in range(0, removes.size(), 2):
		var sub: int = removes[k]
		var amount: int = removes[k + 1]
		out.append_array([FLOOR, REMOVE, sub, SEDIMENT, amount, amount])
	out.append_array([-1, 0 if removes.is_empty() else 1, 1 if removes.is_empty() else 0])
	return out


static func _rest_cell(p: CellProps, rows: Array) -> Array[int]:
	## As _rest_of, for portions given as [substance, amount, owner, ...]:
	## the cell holds them beside its air in that order, so a powder
	## portion can stand before the sediment that merges into it.
	var w := _world()
	var b := _bridge(w, p)
	for k in range(0, rows.size(), 3):
		var sub: int = rows[k]
		var amount: int = rows[k + 1]
		var own: int = rows[k + 2]
		w.add_portion(FLOOR, sub, amount, own)
	w.set_ambient(FLOOR, p)
	var hash_before := w.state_hash()
	var sleep := _run(w, p, b)
	var out := _slots(w, FLOOR)
	out.append(-1)
	out.append_array(_edit_rows(b.edits))
	out.append_array([-1, sleep.changed[0], 1 if w.state_hash() == hash_before else 0])
	return out


static func _afloat(p: CellProps, row: Array[int]) -> Array[int]:
	## The sediment a _rest_of row leaves liquid-owned, [substance, amount,
	## ...] in slot order: the slots before the row's first -1 whose owner
	## is OWNER_LIQUID and whose substance is powder-phase.
	var out: Array[int] = []
	var k := 0
	while k + 2 < row.size() and row[k] != -1:
		if row[k + 2] == LIQUID and p.phase[row[k]] == SubstanceDef.Phase.POWDER:
			out.append_array([row[k], row[k + 1]])
		k += 3
	return out


static func _floated(p: CellProps, pile_sub: int, pool_sub: int, speed: int) -> Array[int]:
	## An 8x16 ring world (two chunks, one over the other) with a settled
	## pile of pile_sub ONE beside its air in cell (3, 8) = 67 (chunk 1)
	## and pool_sub ONE alone in the cell above it, (3, 7) = 59 (chunk 0),
	## at the readback velocity (speed, 0), the pass run once: the
	## requests' rows, -1, the pile cell's slots, -1, its energy, its
	## settled flag and the two chunks' marks.
	var w := _world(8, 16)
	var b := _bridge(w, p)
	_pile(w, p, 67, pile_sub, ONE)
	_pool(w, p, 59, pool_sub, ONE)
	_vel(b, 59, speed, 0)
	var sleep := _run(w, p, b)
	var out := _requests(w)
	out.append(-1)
	out.append_array(_slots(w, 67))
	out.append_array([-1, w.energy[67], w.settled[67], sleep.changed[0], sleep.changed[1]])
	return out


static func _lay(w: CellWorld, p: CellProps, cell: int, portions: Array) -> void:
	## Replaces what the cell holds by the portions [substance, amount,
	## owner, ...] in that order, at ambient.
	for s in range(w.count[cell]):
		w.amount[cell * CellWorld.SLOTS + s] = 0
	w.compact(cell)
	for k in range(0, portions.size(), 3):
		var sub: int = portions[k]
		var amount: int = portions[k + 1]
		var own: int = portions[k + 2]
		w.add_portion(cell, sub, amount, own)
	w.set_ambient(cell, p)


static func _owned_rows(portions: Array, first: int) -> Array:
	## [substance, amount, OWNER_LIQUID, ...] for the [substance, amount,
	## ...] pairs of portions from the index first on.
	var rows: Array = []
	for k in range(first, portions.size(), 2):
		rows.append_array([portions[k], portions[k + 1], LIQUID])
	return rows


static func _offered(p: CellProps, pile_sub: int, pool: Array, speed: int = 0, at: int = OVER,
		pile_cell: int = PILE) -> Array[int]:
	## The ring world with a settled pile of pile_sub ONE beside its air in
	## pile_cell (PILE unless given) and the liquid-owned portions pool
	## ([substance, amount, ...]) alone in the cell at (OVER, the cell above
	## PILE, unless given) at the readback velocity (speed, 0), all at
	## ambient, the pass run once: the requests' rows, -1, the pile's powder
	## left, its energy, its settled flag and the chunk's mark.
	var w := _world()
	var b := _bridge(w, p)
	_pile(w, p, pile_cell, pile_sub, ONE)
	_lay(w, p, at, _owned_rows(pool, 0))
	_vel(b, at, speed, 0)
	var sleep := _run(w, p, b)
	var out := _requests(w)
	out.append_array([-1, w.powder_amount(pile_cell), w.energy[pile_cell], w.settled[pile_cell], sleep.changed[0]])
	return out


static func _taken(p: CellProps, pile_sub: int, pile_amount: int, neighbours: Array) -> Array[int]:
	## A settled pile of pile_amount of pile_sub (beside the cell's air, at
	## ambient) in cell (3, 5) = 43 of the ring world (right 44, down 51,
	## left 42, up 35) and, for each row [cell, speed, substance, amount,
	## ...] of neighbours, those portions liquid-owned and alone in the
	## cell at ambient with the readback velocity (speed, 0), the pass run
	## once: the requests' rows, then the pile's powder left and its
	## energy.
	var w := _world()
	var b := _bridge(w, p)
	_pile(w, p, 43, pile_sub, pile_amount)
	for row: Array in neighbours:
		var cell: int = row[0]
		var speed: int = row[1]
		_lay(w, p, cell, _owned_rows(row, 2))
		_vel(b, cell, speed, 0)
	_run(w, p, b)
	var out := _requests(w)
	out.append_array([w.powder_amount(43), w.energy[43]])
	return out


static func _walked(p: CellProps, pile: Array, speed: int) -> Array[int]:
	## The ring world with PILE holding the portions pile ([substance,
	## amount, owner, ...]) settled and at ambient and water ONE alone in
	## OVER, the cell above it, at the readback velocity (speed, 0), the
	## pass run once: the requests' rows, -1, the pile cell's slots, -1,
	## its energy and its settled flag.
	var w := _world()
	var b := _bridge(w, p)
	_lay(w, p, PILE, pile)
	w.settled[PILE] = 1
	_pool(w, p, OVER, H.WATER, ONE)
	_vel(b, OVER, speed, 0)
	_run(w, p, b)
	var out := _requests(w)
	out.append(-1)
	out.append_array(_slots(w, PILE))
	out.append_array([-1, w.energy[PILE], w.settled[PILE]])
	return out


static func _sediment_particles(twin: LiquidTwinSolver) -> int:
	## The number of live sediment particles the twin holds.
	var n := 0
	for i in range(twin.state.live):
		if twin.state.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_SEDIMENT:
			n += 1
	return n


static func _owned(w: CellWorld, sub: int, own: int) -> int:
	## The world's total of sub under the owner own, over every cell.
	var total := 0
	for i in range(w.cell_count * CellWorld.SLOTS):
		if w.substance[i] == sub and w.owner[i] == own and w.amount[i] > 0:
			total += w.amount[i]
	return total


static func _test_sediment_rests_to_powder() -> Dictionary:
	## Sediment rest (design 7.5). The 8x8 ring world, sand ONE / 4 =
	## 262_144 as OWNER_LIQUID beside the cell's air: a liquid-owned portion
	## of a powder-phase substance, sediment. (a) In cell (2, 6) = 50, over
	## the floor wall (2, 7) = 58 (obstacle mask 1), with the readback
	## velocity (0, 0): the portion moves to OWNER_POWDER (the cell holds no
	## sand powder, so move_owner re-owns the slot in place: the cell is
	## [air ONE gas, sand 262_144 powder]) and remove(50, sand,
	## KIND_SEDIMENT, 262_144 of 262_144) is queued, the edit row [50,
	## REMOVE, sand, 2, 262_144, 262_144]. The energy stays in the cell:
	## thermal masses 301 (air) and (mass_of(262_144, sand) = 655_360) *
	## 209_715 = 137_438_822_400, >> 20 = 131_071 (remainder 917_504),
	## together 131_372, at ambient (131_372 * 19_202_048 =
	## 2_522_611_449_856) >> 22 = 601_437 before the rest and after it. The
	## cell is marked and nothing is requested. (b) The same cell with the
	## readback velocity (8 * REST_SPEED_Q, 0) = (5_240, 0), a tenth of a
	## cell per tick: not under the bound, so nothing happens (the portion
	## stays liquid-owned, no edit, no mark). (c) In cell (2, 5) = 42 at
	## rest, over the open cell 50 (obstacle mask 0): nothing happens.
	## Break: drop the velocity test or the obstacle test of the rest rule,
	## or queue no remove for the moved portion.
	var p := L.props()
	var rested: Array[int] = [H.AIR, ONE, GAS, H.SAND, 262_144, POWDER]
	var stayed: Array[int] = [H.AIR, ONE, GAS, H.SAND, 262_144, LIQUID]
	var remove: Array[int] = [FLOOR, REMOVE, H.SAND, SEDIMENT, 262_144, 262_144]
	var none := PackedInt32Array([0])
	var a := _world()
	var bridge_a := _bridge(a, p)
	_sediment(a, p, FLOOR, H.SAND, ONE / 4)
	var a_sediment := LiquidBridge.is_sediment(a, p, FLOOR * CellWorld.SLOTS + 1)
	var a_energy := a.energy[FLOOR]
	var sleep_a := _run(a, p, bridge_a)
	var a_ok := (a_sediment and bridge_a.obstacle_mask[58] == 1 and a_energy == 601_437
		and _slots(a, FLOOR) == rested and _edit_rows(bridge_a.edits) == remove
		and a.energy[FLOOR] == 601_437 and sleep_a.changed == PackedInt32Array([1])
		and a.spawn_requests.is_empty() and a.overflow_count == 0)
	var b := _world()
	var bridge_b := _bridge(b, p)
	_sediment(b, p, FLOOR, H.SAND, ONE / 4)
	_vel(bridge_b, FLOOR, REST, 0)
	var hash_b := b.state_hash()
	var sleep_b := _run(b, p, bridge_b)
	var b_ok := (REST == 5_240 and _slots(b, FLOOR) == stayed and bridge_b.edits.size() == 0
		and b.state_hash() == hash_b and sleep_b.changed == none)
	var c := _world()
	var bridge_c := _bridge(c, p)
	_sediment(c, p, ABOVE, H.SAND, ONE / 4)
	var hash_c := c.state_hash()
	var sleep_c := _run(c, p, bridge_c)
	var c_ok := (bridge_c.obstacle_mask[FLOOR] == 0 and _slots(c, ABOVE) == stayed and bridge_c.edits.size() == 0
		and c.state_hash() == hash_c and sleep_c.changed == none)
	var ok := a_ok and b_ok and c_ok
	var msg := ("expected (a) [air ONE gas, sand 262_144 powder] at energy 601_437 with the remove [50, 0, 2, 2, 262_144, 262_144] and "
		+ "the mark, (b) at (5_240, 0) and (c) over an open cell nothing; got (a) %s (energy before %d) edits %s marks %s "
		+ "requests %d, (b) %s edits %d marks %s, (c) %s edits %d marks %s") % [
			_slots_text(a, FLOOR), a_energy, str(_edit_rows(bridge_a.edits)), str(sleep_a.changed), a.spawn_requests.size(),
			_slots_text(b, FLOOR), bridge_b.edits.size(), str(sleep_b.changed),
			_slots_text(c, ABOVE), bridge_c.edits.size(), str(sleep_c.changed)]
	return H.result("handoff_sediment_rests_to_powder", ok, msg)


static func _test_sediment_full_cell_rests_in_place() -> Dictionary:
	## R53: move_owner never refuses, so every sediment portion of a
	## resting cell that R56 does not hold back becomes powder in that
	## tick, a full cell's included. (a) Cell (2, 6) = 50 over the floor
	## wall, at rest, with every slot taken (SLOTS = 6) and no powder
	## portion a sediment could merge into: air ONE gas, water ONE / 4 =
	## 262_144 liquid, sand ONE / 8 = 131_072 liquid (sediment), steam ONE /
	## 16 = 65_536 liquid (a bubble), gravel 100_000 liquid (sediment) and
	## ash 131_072 powder, at the hand-set energy 7_654_321. The cell's
	## liquid is the water (density_q 1_048_576), lighter than the sand
	## (2_621_440) and the gravel (2_306_867), so both rest. Each is
	## re-owned in its slot: [air, water, sand 131_072 powder, steam,
	## gravel 100_000 powder, ash], six slots still and no overflow
	## counted; the removes in slot order with their amounts, [50, REMOVE,
	## sand, 2, 131_072, 131_072] and [50, REMOVE, gravel, 2, 100_000,
	## 100_000]; the air, the water, the bubble and the ash as they were;
	## the energy 7_654_321; the cell marked. (b) A merge, then a re-own in
	## place. The same cell holding air ONE gas, gravel 131_072 liquid,
	## sand 100_000 liquid, ash ONE / 16 = 65_536 liquid and sand ONE / 4 =
	## 262_144 powder (no liquid, so every grain rests). The gravel is
	## re-owned in slot 1. The sand merges into the cell's sand powder
	## (100_000 + 262_144 = 362_144) and its slot is compacted away, so the
	## ash, which stood after the sand, moves down into slot 2, the slot a
	## walk that kept its index across the merge would step over; the ash
	## is re-owned there. The cell: [air ONE gas, gravel 131_072 powder,
	## ash 65_536 powder, sand 362_144 powder]; the removes of the gravel,
	## the sand and the ash in that order, each with its own amount
	## (131_072, 100_000, 65_536: the three differ); no overflow; the
	## energy as it was. Break: keep the slot index across a merge ((b):
	## the ash stays liquid-owned), read the remove's amount or substance
	## after the move ((b): the sand's remove carries the 65_536, or the
	## name, of the ash that moved into its slot), or end the cell's walk
	## at its first move ((a): the gravel stays, one remove). Before R53
	## the move needed a free slot: (a) left the cell as it was with two
	## overflows counted, and (b) moved each re-owned portion to the
	## cell's end.
	var p := L.props()
	var a := _world()
	var bridge_a := _bridge(a, p)
	a.add_portion(FLOOR, H.WATER, ONE / 4, LIQUID)
	a.add_portion(FLOOR, H.SAND, ONE / 8, LIQUID)
	a.add_portion(FLOOR, H.STEAM, ONE / 16, LIQUID)
	a.add_portion(FLOOR, H.GRAVEL, 100_000, LIQUID)
	a.add_portion(FLOOR, H.ASH, ONE / 8, POWDER)
	a.energy[FLOOR] = 7_654_321
	var full: Array[int] = [H.AIR, ONE, GAS, H.WATER, 262_144, LIQUID, H.SAND, 131_072, LIQUID,
		H.STEAM, 65_536, LIQUID, H.GRAVEL, 100_000, LIQUID, H.ASH, 131_072, POWDER]
	var was_full := _slots(a, FLOOR) == full and a.count[FLOOR] == CellWorld.SLOTS
	var sleep_a := _run(a, p, bridge_a)
	var a_rested: Array[int] = [H.AIR, ONE, GAS, H.WATER, 262_144, LIQUID, H.SAND, 131_072, POWDER,
		H.STEAM, 65_536, LIQUID, H.GRAVEL, 100_000, POWDER, H.ASH, 131_072, POWDER]
	var a_removes: Array[int] = [FLOOR, REMOVE, H.SAND, SEDIMENT, 131_072, 131_072,
		FLOOR, REMOVE, H.GRAVEL, SEDIMENT, 100_000, 100_000]
	var a_ok := (was_full and _slots(a, FLOOR) == a_rested and a.count[FLOOR] == CellWorld.SLOTS and a.overflow_count == 0
		and _edit_rows(bridge_a.edits) == a_removes and a.energy[FLOOR] == 7_654_321
		and a.spawn_requests.is_empty() and sleep_a.changed == PackedInt32Array([1]))
	var b := _world()
	var bridge_b := _bridge(b, p)
	b.add_portion(FLOOR, H.GRAVEL, ONE / 8, LIQUID)
	b.add_portion(FLOOR, H.SAND, 100_000, LIQUID)
	b.add_portion(FLOOR, H.ASH, ONE / 16, LIQUID)
	b.add_portion(FLOOR, H.SAND, ONE / 4, POWDER)
	b.energy[FLOOR] = 7_654_321
	var sleep_b := _run(b, p, bridge_b)
	var b_rested: Array[int] = [H.AIR, ONE, GAS, H.GRAVEL, 131_072, POWDER, H.ASH, 65_536, POWDER, H.SAND, 362_144, POWDER]
	var b_removes: Array[int] = [FLOOR, REMOVE, H.GRAVEL, SEDIMENT, 131_072, 131_072,
		FLOOR, REMOVE, H.SAND, SEDIMENT, 100_000, 100_000, FLOOR, REMOVE, H.ASH, SEDIMENT, 65_536, 65_536]
	var b_ok := (_slots(b, FLOOR) == b_rested and b.overflow_count == 0 and _edit_rows(bridge_b.edits) == b_removes
		and b.energy[FLOOR] == 7_654_321 and b.spawn_requests.is_empty() and sleep_b.changed == PackedInt32Array([1]))
	var ok := a_ok and b_ok
	var msg := ("expected (a) the full cell's sand and gravel re-owned in their slots, [1:ONE/2 4:262144/3 2:131072/1 5:65536/3 "
		+ "7:100000/1 3:131072/1] e 7654321, with their two removes, no overflow and the mark, (b) [1:ONE/2 7:131072/1 "
		+ "3:65536/1 2:362144/1] e 7654321 with the removes of gravel 131072, sand 100000 and ash 65536; got (a) full %s, %s, "
		+ "edits %s, overflows "
		+ "%d, marks %s, (b) %s, edits %s, overflows %d, marks %s") % [
			str(was_full), _slots_text(a, FLOOR), str(_edit_rows(bridge_a.edits)), a.overflow_count, str(sleep_a.changed),
			_slots_text(b, FLOOR), str(_edit_rows(bridge_b.edits)), b.overflow_count, str(sleep_b.changed)]
	return H.result("handoff_sediment_full_cell_rests_in_place", ok, msg)


static func _test_sediment_light_grain_stays() -> Dictionary:
	## R50 (c) as amended by R56: a sediment portion no denser than its own
	## cell's liquid stays liquid-owned while that liquid can carry it (the
	## draft law; handoff_rest_draft_boundary and handoff_rest_running_load
	## pin the budget). The cell's liquid is CellWorld.liquid_density(cell),
	## the amount-weighted mean density_q of its liquid-phase liquid-owned
	## portions, 0 when it holds none, and then every grain rests as
	## before. Cell (2, 6) = 50 over the floor wall with its air, the
	## readback velocity (0, 0), a fresh world per case, each row the
	## cell's slots, the removes, the mark and whether the state hash
	## stood. Ash (density_q 524_288) ONE / 4, of mass 262_144 * 524_288 =
	## 137_438_953_472, with water ONE / 2 (1_048_576; carrier mass 524_288
	## * 1_048_576 = 549_755_813_888): stays, no remove, no mark, the same
	## hash. Ash with a single quantum of water: the carrier mass is 1 *
	## 1_048_576, far under the ash's, so the whole portion rests with its
	## remove (R56; under R50 (c) as it stood the quantum's density alone
	## kept the heap liquid-owned). Ash alone: rests in its slot with its
	## remove. Sand (2_621_440) with water: rests. Ash ONE / 8 and sand
	## with water: the sand rests, the ash stays, one remove. Sand ONE / 4
	## (262_144 * 2_621_440 = 687_194_767_360) with mercury ONE / 2
	## (14_155_776; carrier mass 524_288 * 14_155_776 = 7_421_703_487_488):
	## stays. The boundary of the densities: silt, of exactly water's
	## density_q (mass 262_144 * 1_048_576 = 274_877_906_944, under the
	## water's), stays in water; loam, one quantum denser (1_048_577),
	## rests. Sand with water ONE / 2 and mercury ONE / 4: the mean is
	## (524_288 * 1_048_576 + 262_144 * 14_155_776) / 786_432 = (2 *
	## 1_048_576 + 14_155_776) / 3 = 5_417_642, over the sand's, and the
	## carrier mass 549_755_813_888 + 3_710_851_743_744 =
	## 4_260_607_557_632, over the sand's 687_194_767_360: stays. Ash
	## beside a steam bubble (liquid-owned gas: no liquid): rests. A powder
	## authored at 0 ppm of density (density_q 0) alone: the cell holds no
	## liquid, so it rests whatever its density.
	## Break: rest every sediment portion of a resting cell (the ash in
	## water rests, and erosion entrains it again the tick after), take <
	## for the comparison of the densities (the silt rests), drop the test
	## for a cell with liquid (0 <= 0: the massless powder stays in a dry
	## cell), or read the cell's bulk density, room_taking_density (air
	## 1_258 + water 524_288 + silt 262_144 = 787_690, under the silt's
	## 1_048_576: the silt in water rests).
	var p := _boundary_props()
	var dust := p.add_ppm("Dust", SubstanceDef.Phase.POWDER, 0, 200_000, 300_000, 10_000_000, Color.WHITE, 1_000_000)
	var cases: Array = [
		["ash in water ONE / 2", [H.WATER, ONE / 2, H.ASH, ONE / 4],
			[H.WATER, 524_288, LIQUID, H.ASH, 262_144, LIQUID], []],
		["ash in one quantum of water", [H.WATER, 1, H.ASH, ONE / 4],
			[H.WATER, 1, LIQUID, H.ASH, 262_144, POWDER], [H.ASH, 262_144]],
		["ash alone", [H.ASH, ONE / 4],
			[H.ASH, 262_144, POWDER], [H.ASH, 262_144]],
		["sand in water", [H.WATER, ONE / 2, H.SAND, ONE / 4],
			[H.WATER, 524_288, LIQUID, H.SAND, 262_144, POWDER], [H.SAND, 262_144]],
		["ash and sand in water", [H.WATER, ONE / 2, H.ASH, ONE / 8, H.SAND, ONE / 4],
			[H.WATER, 524_288, LIQUID, H.ASH, 131_072, LIQUID, H.SAND, 262_144, POWDER], [H.SAND, 262_144]],
		["sand in mercury", [H.MERCURY, ONE / 2, H.SAND, ONE / 4],
			[H.MERCURY, 524_288, LIQUID, H.SAND, 262_144, LIQUID], []],
		["silt in water", [H.WATER, ONE / 2, SILT, ONE / 4],
			[H.WATER, 524_288, LIQUID, SILT, 262_144, LIQUID], []],
		["loam in water", [H.WATER, ONE / 2, LOAM, ONE / 4],
			[H.WATER, 524_288, LIQUID, LOAM, 262_144, POWDER], [LOAM, 262_144]],
		["sand in water and mercury", [H.WATER, ONE / 2, H.MERCURY, ONE / 4, H.SAND, ONE / 4],
			[H.WATER, 524_288, LIQUID, H.MERCURY, 262_144, LIQUID, H.SAND, 262_144, LIQUID], []],
		["ash beside a bubble", [H.STEAM, ONE / 16, H.ASH, ONE / 4],
			[H.STEAM, 65_536, LIQUID, H.ASH, 262_144, POWDER], [H.ASH, 262_144]],
		["massless powder alone", [dust, ONE / 4],
			[dust, 262_144, POWDER], [dust, 262_144]],
	]
	var wrong := PackedStringArray()
	for row: Array in cases:
		var got := _rest_of(p, row[1])
		var want := _rest_row(row[2], row[3])
		if got != want:
			wrong.append("%s: expected %s, got %s" % [row[0], str(want), str(got)])
	var densities: Array[int] = [p.density_q[H.ASH], p.density_q[H.WATER], p.density_q[H.SAND], p.density_q[H.MERCURY],
		p.density_q[SILT], p.density_q[LOAM], p.density_q[dust]]
	var densities_want: Array[int] = [524_288, 1_048_576, 2_621_440, 14_155_776, 1_048_576, 1_048_577, 0]
	var ok := dust == 11 and densities == densities_want and wrong.is_empty()
	var msg := ("expected [the cell's slots, -1, the removes, -1, the mark, the hash kept] to show the grain its "
		+ "cell's liquid carries left and the others rested, over the densities %s; got densities %s and the wrong "
		+ "rows: %s") % [str(densities_want), str(densities), "; ".join(wrong)]
	return H.result("handoff_sediment_light_grain_stays", ok, msg)


static func _test_rest_draft_boundary() -> Dictionary:
	## R56, the draft law at rest: a liquid floats only what it can carry.
	## The cell's carrier mass M is CellWorld.carrier_mass, the sum of
	## amount * density_q over its liquid-phase liquid-owned portions; a
	## sediment portion no denser than the cell's liquid stays liquid-owned
	## while the load so far plus its own amount * density_q is at most M,
	## in raw products. Cell (2, 6) = 50 over the floor wall, at rest, the
	## rows of _rest_of. (a) Water ONE / 8 = 131_072: M = 131_072 *
	## 1_048_576 = 137_438_953_472. Ash ONE / 4 = 262_144 (density_q
	## 524_288) weighs 262_144 * 524_288 = 137_438_953_472, exactly M: it
	## stays, no remove, no mark, the same hash. (b) One quantum of ash
	## more, 262_145: 137_439_477_760, 524_288 over M: the whole portion
	## rests, [water 131_072 liquid, ash 262_145 powder] with the remove of
	## 262_145. (c) A carrier of two liquids, water 131_072 and one quantum
	## of mercury (14_155_776 = 27 * 524_288): M = 137_438_953_472 +
	## 14_155_776 = 137_453_109_248, and the cell's liquid_density is that
	## over 131_073, 1_048_675 (remainder 130_973), over the ash's. Ash
	## 262_171 weighs 262_171 * 524_288 = 137_438_953_472 + 27 * 524_288 =
	## 137_453_109_248, exactly M: stays. (d) Ash 262_172, 524_288 over:
	## rests whole.
	## Break: take < for the budget ((a) and (c) rest); compare the masses
	## after a shift to FRAC ((b): 137_439_477_760 >> 20 = 131_072 = M >>
	## 20, the portion stays); form M as liquid_density * carrier_amount,
	## the floored quotient times the amount ((c): 1_048_675 * 131_073 =
	## 137_452_978_275, under the ash's mass: it rests); rest the part of
	## the portion over the budget and keep the rest ((b): one quantum
	## rests); or keep any light portion (R50 c as it stood: (b) and (d)
	## stay).
	var p := L.props()
	var cases: Array = [
		["ash at the carrier's mass", [H.WATER, ONE / 8, H.ASH, 262_144],
			[H.WATER, 131_072, LIQUID, H.ASH, 262_144, LIQUID], []],
		["one quantum of ash over it", [H.WATER, ONE / 8, H.ASH, 262_145],
			[H.WATER, 131_072, LIQUID, H.ASH, 262_145, POWDER], [H.ASH, 262_145]],
		["ash at the mass of water and mercury", [H.WATER, ONE / 8, H.MERCURY, 1, H.ASH, 262_171],
			[H.WATER, 131_072, LIQUID, H.MERCURY, 1, LIQUID, H.ASH, 262_171, LIQUID], []],
		["one quantum of ash over that", [H.WATER, ONE / 8, H.MERCURY, 1, H.ASH, 262_172],
			[H.WATER, 131_072, LIQUID, H.MERCURY, 1, LIQUID, H.ASH, 262_172, POWDER], [H.ASH, 262_172]],
	]
	var wrong := PackedStringArray()
	for row: Array in cases:
		var got := _rest_of(p, row[1])
		var want := _rest_row(row[2], row[3])
		if got != want:
			wrong.append("%s: expected %s, got %s" % [row[0], str(want), str(got)])
	var w := _world()
	w.add_portion(FLOOR, H.WATER, ONE / 8, LIQUID)
	var sums: Array[int] = [w.carrier_mass(FLOOR, p)]
	w.add_portion(FLOOR, H.MERCURY, 1, LIQUID)
	sums.append_array([w.carrier_mass(FLOOR, p), w.liquid_density(FLOOR, p)])
	var sums_want: Array[int] = [137_438_953_472, 137_453_109_248, 1_048_675]
	var ok := sums == sums_want and wrong.is_empty()
	var msg := ("expected the ash to stay at the carrier's mass and to rest whole one quantum over it, over the "
		+ "carrier masses and the density %s; got %s and the wrong rows: %s") % [
			str(sums_want), str(sums), "; ".join(wrong)]
	return H.result("handoff_rest_draft_boundary", ok, msg)


static func _test_rest_running_load() -> Dictionary:
	## R56: the rest walk carries one running load per cell, from 0, over
	## the slots in order: a light portion that fits is counted, one that
	## does not rests whole and is not, and a portion denser than the
	## cell's liquid rests and is no part of the load. Cell (2, 6) = 50 at
	## rest, the rows of _rest_of, silt of exactly water's density_q
	## (_boundary_props). Water ONE / 4 = 262_144 carries M = 262_144 *
	## 1_048_576 = 274_877_906_944; ash ONE / 4 weighs 137_438_953_472,
	## silt ONE / 4 274_877_906_944 (exactly M), sand ONE / 4
	## 687_194_767_360. (a) Water, ash, silt: the ash fits (the load is
	## 137_438_953_472); the silt would bring it to 412_316_860_416, over
	## M, and rests whole, though alone it fits. (b) Water, silt, ash: the
	## silt fits exactly; the ash does not and rests: the slot order
	## decides. (c) Water, sand, silt: the sand is denser than the water
	## and rests; counted, its mass alone would fill M; it is not, and the
	## silt stays. (d) Water, silt 262_145, ash: the silt weighs
	## 274_878_955_520, over M, and rests whole; it is no load, so the ash
	## fits and stays. (e) Water ONE / 2 (M = 549_755_813_888), ash, silt:
	## 137_438_953_472 + 274_877_906_944 = 412_316_860_416, under M: both
	## stay, no remove, no mark, the same hash. (f) The cell's liquid is
	## its carrier, not all it owns: water ONE / 8 (M = 137_438_953_472),
	## sand 786_432 and gravel 50_000 (density_q 2_306_867) as sediment.
	## Both are denser than the water and rest. The mean over every
	## liquid-owned portion, which was the powder pass's measure until
	## ruling R63, is (137_438_953_472 + 786_432 * 2_621_440 =
	## 2_061_584_302_080 + 50_000 * 2_306_867 = 115_343_350_000 =
	## 2_314_366_605_552) / 967_504 = 2_392_100 (remainder 287_152), over
	## the gravel's density.
	## Break: judge each portion against M alone, without the running load
	## ((a): the silt stays; (b): the ash stays); count a dense portion
	## ((c): the silt rests); count a rested light portion ((d): the ash
	## rests); walk the slots from the last ((a) and (b) change places);
	## read the cell's liquid as the mean over all it owns ((f): the gravel
	## is no denser than that mean and its 115_343_350_000 fit M: it stays).
	var p := _boundary_props()
	var cases: Array = [
		["ash fits, silt does not", [H.WATER, ONE / 4, H.ASH, ONE / 4, SILT, ONE / 4],
			[H.WATER, 262_144, LIQUID, H.ASH, 262_144, LIQUID, SILT, 262_144, POWDER], [SILT, 262_144]],
		["silt fits, ash does not", [H.WATER, ONE / 4, SILT, ONE / 4, H.ASH, ONE / 4],
			[H.WATER, 262_144, LIQUID, SILT, 262_144, LIQUID, H.ASH, 262_144, POWDER], [H.ASH, 262_144]],
		["sand rests and is no load", [H.WATER, ONE / 4, H.SAND, ONE / 4, SILT, ONE / 4],
			[H.WATER, 262_144, LIQUID, H.SAND, 262_144, POWDER, SILT, 262_144, LIQUID], [H.SAND, 262_144]],
		["a rested light portion is no load", [H.WATER, ONE / 4, SILT, 262_145, H.ASH, ONE / 4],
			[H.WATER, 262_144, LIQUID, SILT, 262_145, POWDER, H.ASH, 262_144, LIQUID], [SILT, 262_145]],
		["both fit", [H.WATER, ONE / 2, H.ASH, ONE / 4, SILT, ONE / 4],
			[H.WATER, 524_288, LIQUID, H.ASH, 262_144, LIQUID, SILT, 262_144, LIQUID], []],
		["gravel under sand in thin water", [H.WATER, ONE / 8, H.SAND, 786_432, H.GRAVEL, 50_000],
			[H.WATER, 131_072, LIQUID, H.SAND, 786_432, POWDER, H.GRAVEL, 50_000, POWDER],
			[H.SAND, 786_432, H.GRAVEL, 50_000]],
	]
	var wrong := PackedStringArray()
	for row: Array in cases:
		var got := _rest_of(p, row[1])
		var want := _rest_row(row[2], row[3])
		if got != want:
			wrong.append("%s: expected %s, got %s" % [row[0], str(want), str(got)])
	var w := _world()
	w.add_portion(FLOOR, H.WATER, ONE / 8, LIQUID)
	w.add_portion(FLOOR, H.SAND, 786_432, LIQUID)
	w.add_portion(FLOOR, H.GRAVEL, 50_000, LIQUID)
	var owned_mass := w.carrier_mass(FLOOR, p) + 786_432 * p.density_q[H.SAND] + 50_000 * p.density_q[H.GRAVEL]
	var measures: Array[int] = [p.density_q[SILT], p.density_q[H.GRAVEL], owned_mass / w.liquid_amount(FLOOR, p),
		w.liquid_density(FLOOR, p), w.carrier_mass(FLOOR, p)]
	var measures_want: Array[int] = [1_048_576, 2_306_867, 2_392_100, 1_048_576, 137_438_953_472]
	var ok := measures == measures_want and wrong.is_empty()
	var msg := ("expected the light portions to stay in slot order while the running load fits the carrier's mass, "
		+ "over [silt's density, gravel's, (f)'s liquid-owned mean, its liquid's density, its carrier mass] %s; "
		+ "got %s and the wrong rows: %s") % [str(measures_want), str(measures), "; ".join(wrong)]
	return H.result("handoff_rest_running_load", ok, msg)



static func _test_rest_at_the_portion_bound() -> Dictionary:
	## The draft law's raw masses at the portion's bound (exact design
	## 4.4, T3; rulings R65 and R135 of the liquids plan's ledger): every
	## portion here holds CellWorld.PORTION_MAX_Q = 2^25 quanta, and the
	## products amount * density_q, their running sum and the carrier
	## mass stay far inside 64 bits (a density_q a solver's table admits
	## is under 2^26, so a mass is under 2^51 and a cell's six under
	## 2^54). The cell of _rest_of, at rest over the floor wall. (a) Water
	## and ash: the carrier mass M = 2^25 * 2^20 = 2^45 =
	## 35_184_372_088_832; the ash weighs 2^25 * 524_288 = 2^44 =
	## 17_592_186_044_416, under M: it stays, no remove. (b) Water, ash and
	## silt (density_q 2^20, water's): the ash's 2^44 fits and takes the
	## running load there; the silt weighs 2^45, and 2^44 + 2^45 is over
	## M: the silt rests whole, a remove of 33_554_432 of 33_554_432. (c)
	## Water and sand: the sand is denser than the water and rests whole.
	## (d) Mercury and sand: M = 2^25 * 14_155_776 = 474_989_023_199_232;
	## the sand, light in mercury, weighs 2^25 * 2_621_440 =
	## 87_960_930_222_080, under M: it stays.
	## Break: form a mass in a word of 32 bits, or shift it down before the
	## comparison.
	var p := _boundary_props()
	var bound := CellWorld.PORTION_MAX_Q
	var cases: Array = [
		["ash in water", [H.WATER, bound, H.ASH, bound], [H.WATER, bound, LIQUID, H.ASH, bound, LIQUID], []],
		["ash and silt in water", [H.WATER, bound, H.ASH, bound, SILT, bound],
			[H.WATER, bound, LIQUID, H.ASH, bound, LIQUID, SILT, bound, POWDER], [SILT, bound]],
		["sand in water", [H.WATER, bound, H.SAND, bound], [H.WATER, bound, LIQUID, H.SAND, bound, POWDER], [H.SAND, bound]],
		["sand in mercury", [H.MERCURY, bound, H.SAND, bound], [H.MERCURY, bound, LIQUID, H.SAND, bound, LIQUID], []],
	]
	var wrong := PackedStringArray()
	for row: Array in cases:
		var got := _rest_of(p, row[1])
		var want := _rest_row(row[2], row[3])
		if got != want:
			wrong.append("%s: expected %s, got %s" % [row[0], str(want), str(got)])
	var masses: Array[int] = [bound * p.density_q[H.WATER], bound * p.density_q[H.ASH], bound * p.density_q[H.MERCURY], bound * p.density_q[H.SAND]]
	var ok := bound == 33_554_432 and masses == [35_184_372_088_832, 17_592_186_044_416, 474_989_023_199_232, 87_960_930_222_080] and wrong.is_empty()
	var msg := "expected the raw masses of 33554432 quanta of [water, ash, mercury, sand] = [35184372088832, 17592186044416, 474989023199232, 87960930222080] and the four cells' rows [the slots, -1, the removes, -1, the mark, the hash kept] as written; got %s and the wrong rows: %s" % [
		str(masses), "; ".join(wrong)]
	return H.result("handoff_rest_at_the_portion_bound", ok, msg)

static func _test_lift_offer_at_the_portion_bound() -> Dictionary:
	## The lift's offer where the lifting cell carries a sediment portion
	## at the portion's bound (core 6.3 as R56 and R62 give it; exact
	## design 4.4, T3; the tests' review of the safety item, Important 2
	## c): the offer is min(amount, (M - L) / rho_p), M the raw mass of the
	## cell's liquid and L the raw masses of the sediment it carries, each
	## a product amount * density_q. A settled pile of sand ONE in the
	## pile's cell; over it mercury 6_300_001 quanta carrying sand as
	## sediment at CellWorld.PORTION_MAX_Q = 2^25. M = 6_300_001 *
	## 14_155_776 = 89_181_402_955_776; L = 2^25 * 2_621_440 =
	## 87_960_930_222_080, a product of 47 bits; the spare is
	## 1_220_472_733_696 and the offer floor(1_220_472_733_696 / 2_621_440)
	## = 465_573 (465_573 * 2_621_440 = 1_220_471_685_120, the remainder
	## 1_048_576): 465_573 of the pile is lifted and 583_003 stays
	## settled. The energy it carries is the pile cell's share by fine
	## mass: the cell holds 2_401_629 over a fine mass of 536_870_400 (the
	## sand's, 549_755_289_600 >> 10) + 309_165 (its air's) = 537_179_565;
	## the lifted sand's is (465_573 * 549_755_289_600) >> 30 = 238_373_148
	## and floor(2_401_629 * 238_373_148 / 537_179_565) = 1_065_721, which
	## leaves the cell 1_335_908. The carried sediment stays liquid-owned
	## (its 2^46.3 fits under M) and queues no remove. Break: form a
	## carried portion's raw mass in fewer than 47 bits (at 45 it reads
	## 2^44 and the whole pile is lifted).
	var p := L.props()
	var bound := CellWorld.PORTION_MAX_Q
	var got := _offered(p, H.SAND, [H.MERCURY, 6_300_001, H.SAND, bound])
	var want: Array[int] = [OVER, H.SAND, SEDIMENT, 465_573, 1_065_721, -1, 583_003, 1_335_908, 1, 1]
	var masses: Array[int] = [6_300_001 * p.density_q[H.MERCURY], bound * p.density_q[H.SAND]]
	var ok := got == want and masses == [89_181_402_955_776, 87_960_930_222_080] and (masses[0] - masses[1]) / p.density_q[H.SAND] == 465_573
	var msg := "expected the raw masses [the mercury's, the carried sand's] = [89181402955776, 87960930222080] and the pass's row [the request's cell, substance, kind, amount, energy, -1, the pile left, its cell's energy, settled, the mark] = %s; got %s and %s" % [
		str(want), str(masses), str(got)]
	return H.result("handoff_lift_offer_at_the_portion_bound", ok, msg)


static func _test_rest_restart_after_merge() -> Dictionary:
	## R56 with R53: when a resting portion merges into the cell's powder
	## the cell is compacted and the scan starts over; the running load
	## starts over with it, so the portions that stayed are counted once
	## more and once only, and the cell is left with the same portions
	## afloat as one that needed no merge. Cell (2, 6) = 50 at rest; the
	## rows of _rest_of. The merge cell holds, after its air: sand ONE / 8
	## = 131_072 powder (slot 1), water ONE / 4 liquid (slot 2: M =
	## 274_877_906_944), ash ONE / 8 liquid (slot 3: 131_072 * 524_288 =
	## 68_719_476_736), sand ONE / 8 liquid (slot 4) and silt x liquid
	## (slot 5: x * 1_048_576). The walk: the ash fits (the load is
	## 68_719_476_736); the sand sediment, denser than the water, rests and
	## merges into slot 1 (262_144), its slot is compacted away and the
	## silt moves down into slot 4; the scan starts over with the load at
	## 0: the ash is counted again (68_719_476_736), then the silt is
	## judged. With x = 196_608: 206_158_430_208, and 68_719_476_736 +
	## 206_158_430_208 = 274_877_906_944 = M: it stays. With x = 196_609:
	## 206_159_478_784, the sum 274_878_955_520, over M: it rests whole in
	## its slot. The plain cell holds water, ash, sand sediment and silt x
	## and no sand powder: the sand is re-owned in its slot, nothing is
	## compacted and the walk goes on with its load: the same two
	## judgements. So both cells are left with [ash 131_072, silt 196_608]
	## afloat at x = 196_608 and [ash 131_072] at x = 196_609.
	## Break: keep the running load across the restart (the ash is counted
	## twice, 137_438_953_472, and the silt of 196_608 rests in the merge
	## cell); start the load over without starting the scan over, or start
	## neither over (the walk steps past the silt that moved into slot 4:
	## the silt of 196_609 stays in the merge cell).
	var p := _boundary_props()
	var merged_fits := _rest_cell(p, [H.SAND, ONE / 8, POWDER, H.WATER, ONE / 4, LIQUID, H.ASH, ONE / 8, LIQUID,
		H.SAND, ONE / 8, LIQUID, SILT, 196_608, LIQUID])
	var merged_over := _rest_cell(p, [H.SAND, ONE / 8, POWDER, H.WATER, ONE / 4, LIQUID, H.ASH, ONE / 8, LIQUID,
		H.SAND, ONE / 8, LIQUID, SILT, 196_609, LIQUID])
	var plain_fits := _rest_cell(p, [H.WATER, ONE / 4, LIQUID, H.ASH, ONE / 8, LIQUID, H.SAND, ONE / 8, LIQUID,
		SILT, 196_608, LIQUID])
	var plain_over := _rest_cell(p, [H.WATER, ONE / 4, LIQUID, H.ASH, ONE / 8, LIQUID, H.SAND, ONE / 8, LIQUID,
		SILT, 196_609, LIQUID])
	var merged_fits_want := _rest_row([H.SAND, 262_144, POWDER, H.WATER, 262_144, LIQUID, H.ASH, 131_072, LIQUID,
		SILT, 196_608, LIQUID], [H.SAND, 131_072])
	var merged_over_want := _rest_row([H.SAND, 262_144, POWDER, H.WATER, 262_144, LIQUID, H.ASH, 131_072, LIQUID,
		SILT, 196_609, POWDER], [H.SAND, 131_072, SILT, 196_609])
	var plain_fits_want := _rest_row([H.WATER, 262_144, LIQUID, H.ASH, 131_072, LIQUID, H.SAND, 131_072, POWDER,
		SILT, 196_608, LIQUID], [H.SAND, 131_072])
	var plain_over_want := _rest_row([H.WATER, 262_144, LIQUID, H.ASH, 131_072, LIQUID, H.SAND, 131_072, POWDER,
		SILT, 196_609, POWDER], [H.SAND, 131_072, SILT, 196_609])
	var both: Array[int] = [H.ASH, 131_072, SILT, 196_608]
	var ash_only: Array[int] = [H.ASH, 131_072]
	var afloat_ok := (_afloat(p, merged_fits) == both and _afloat(p, plain_fits) == both
		and _afloat(p, merged_over) == ash_only and _afloat(p, plain_over) == ash_only)
	var ok := (merged_fits == merged_fits_want and merged_over == merged_over_want and plain_fits == plain_fits_want
		and plain_over == plain_over_want and afloat_ok)
	var msg := ("expected the merge cell %s (silt 196_608) and %s (silt 196_609), the plain cell %s and %s, the "
		+ "same sediment afloat in both; got %s, %s, %s, %s, afloat %s %s %s %s") % [
			str(merged_fits_want), str(merged_over_want), str(plain_fits_want), str(plain_over_want),
			str(merged_fits), str(merged_over), str(plain_fits), str(plain_over),
			str(_afloat(p, merged_fits)), str(_afloat(p, merged_over)), str(_afloat(p, plain_fits)),
			str(_afloat(p, plain_over))]
	return H.result("handoff_rest_restart_after_merge", ok, msg)


static func _test_sediment_rest_marks_and_keeps_energy() -> Dictionary:
	## The rest keeps the cell's energy, marks the cell and takes every
	## sediment portion of the cell in one run. A 16x8 ring world (two
	## chunks), cell (10, 6) = 6 * 16 + 10 = 106 over the floor wall, at
	## rest, holding air ONE gas, sand ONE / 4 = 262_144 liquid, gravel ONE
	## / 8 = 131_072 liquid, water 262_144 liquid and steam ONE / 16 =
	## 65_536 liquid (a bubble), its energy set by hand to 1_234_567 (off
	## ambient, so an energy reset to ambient would show). The sand and the
	## gravel are both denser than the cell's water (2_621_440 and
	## 2_306_867 over 1_048_576), so both rest, each re-owned in its slot
	## (the cell holds no powder to merge into). The water is liquid and
	## the steam a bubble: neither is sediment, both stay liquid-owned. The
	## cell: [air ONE gas, sand 262_144 powder, gravel 131_072 powder,
	## water 262_144 liquid, steam 65_536 liquid]; the removes in the order
	## queued: [106, REMOVE, sand, 2, 262_144, 262_144] and [106, REMOVE,
	## gravel, 2, 131_072, 131_072]; the energy 1_234_567 as it was (the
	## rest moves no matter between cells: design 7.5, "the energy stays in
	## the cell"); the sand's and the gravel's totals over the world
	## unchanged; chunk 1 (x 8 to 15) marked and chunk 0 not.
	## Break: write the cell's energy at the rest, mark no cell, or end the
	## cell's walk at its first rested portion (the gravel stays).
	var p := L.props()
	var w := _world(16, 8)
	var b := _bridge(w, p)
	var cell := w.idx(10, 6)
	w.add_portion(cell, H.SAND, ONE / 4, LIQUID)
	w.add_portion(cell, H.GRAVEL, ONE / 8, LIQUID)
	w.add_portion(cell, H.WATER, ONE / 4, LIQUID)
	w.add_portion(cell, H.STEAM, ONE / 16, LIQUID)
	w.energy[cell] = 1_234_567
	var sand_before := H.total_amount(w, H.SAND)
	var gravel_before := H.total_amount(w, H.GRAVEL)
	var energy_before := H.total_energy(w)
	var sleep := _run(w, p, b)
	var after: Array[int] = [H.AIR, ONE, GAS, H.SAND, 262_144, POWDER, H.GRAVEL, 131_072, POWDER,
		H.WATER, 262_144, LIQUID, H.STEAM, 65_536, LIQUID]
	var removes: Array[int] = [cell, REMOVE, H.SAND, SEDIMENT, 262_144, 262_144, cell, REMOVE, H.GRAVEL, SEDIMENT, 131_072, 131_072]
	var ok := (cell == 106 and _slots(w, cell) == after and _edit_rows(b.edits) == removes
		and w.energy[cell] == 1_234_567 and H.total_energy(w) == energy_before
		and sand_before == 262_144 and H.total_amount(w, H.SAND) == 262_144
		and gravel_before == 131_072 and H.total_amount(w, H.GRAVEL) == 131_072
		and sleep.changed == PackedInt32Array([0, 1]) and w.overflow_count == 0 and w.spawn_requests.is_empty())
	var msg := ("expected [1:ONE/2 2:262144/1 7:131072/1 4:262144/3 5:65536/3] e 1234567, the removes of the sand and the gravel, "
		+ "marks [0, 1]; got %s edits %s marks %s, sand %d, gravel %d, overflows %d") % [
			_slots_text(w, cell), str(_edit_rows(b.edits)), str(sleep.changed), H.total_amount(w, H.SAND),
			H.total_amount(w, H.GRAVEL), w.overflow_count]
	return H.result("handoff_sediment_rest_marks_and_keeps_energy", ok, msg)


static func _test_sediment_off_grid_bottom_rests() -> Dictionary:
	## The grid's lower edge is an obstacle to the rest rule. A bare 4x4
	## world (no wall, so the bridge's obstacle mask is 0 everywhere) with
	## sand ONE / 4 as sediment in two cells at rest: the bottom-row cell
	## (0, 3) = 12, whose cell below would be 12 + 4 = 16 = cell_count, the
	## first index off the grid, rests ([air ONE gas, sand 262_144 powder],
	## the remove [12, REMOVE, sand, 2, 262_144, 262_144]); the cell (2, 2)
	## = 10 over the open bottom-row cell 14 stays liquid-owned. One
	## remove, the world's one chunk marked.
	## Break: read the mask below a bottom-row cell (an index past the
	## array's end), or take the grid's edge for open.
	var p := L.props()
	var w := _bare(4, 4)
	var b := _bridge(w, p)
	_sediment(w, p, 12, H.SAND, ONE / 4)
	_sediment(w, p, 10, H.SAND, ONE / 4)
	var sleep := _run(w, p, b)
	var rested: Array[int] = [H.AIR, ONE, GAS, H.SAND, 262_144, POWDER]
	var stayed: Array[int] = [H.AIR, ONE, GAS, H.SAND, 262_144, LIQUID]
	var remove: Array[int] = [12, REMOVE, H.SAND, SEDIMENT, 262_144, 262_144]
	var ok := (w.cell_count == 16 and b.obstacle_mask == PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
		and _slots(w, 12) == rested and _slots(w, 10) == stayed and _edit_rows(b.edits) == remove
		and sleep.changed == PackedInt32Array([1]))
	var msg := ("expected the bottom-row cell 12 rested with its remove and cell 10 over an open cell unchanged; got %s and %s, edits "
		+ "%s, marks %s") % [
			_slots_text(w, 12), _slots_text(w, 10), str(_edit_rows(b.edits)), str(sleep.changed)]
	return H.result("handoff_sediment_off_grid_bottom_rests", ok, msg)


static func _test_sediment_speed_bounds() -> Dictionary:
	## The rest rule's speed test is |vel_x| < 8 * REST_SPEED_Q and |vel_y|
	## < 8 * REST_SPEED_Q with 8 * 655 = 5_240. Sand ONE / 4 as sediment in
	## cell (2, 6) over the floor wall, a fresh world per velocity:
	## (5_239, 5_239), just under the bound on each axis, rests; (0, 5_240),
	## at the bound on vel_y alone, does not; (-5_239, -5_239) rests, the
	## bound being on the magnitude; (-5_240, 0) and (0, -5_240) do not (a
	## signed comparison would rest them: -5_240 < 5_240); (5_239, -5_239)
	## rests.
	## Break: compare the signed velocities, test one axis alone, or take
	## <= at the bound.
	var cases: Array[int] = [5_239, 5_239, 0, 5_240, -5_239, -5_239, -5_240, 0, 0, -5_240, 5_239, -5_239]
	var got: Array[int] = []
	for k in range(0, cases.size(), 2):
		got.append(_rest_at(cases[k], cases[k + 1]))
	var expected: Array[int] = [1, 0, 1, 0, 0, 1]
	var ok := REST == 5_240 and got == expected
	var msg := ("expected rest (1) or not (0) as [1, 0, 1, 0, 0, 1] for the velocities (5_239, 5_239), (0, 5_240), (-5_239, -5_239), "
		+ "(-5_240, 0), (0, -5_240), (5_239, -5_239); got %s") % str(got)
	return H.result("handoff_sediment_speed_bounds", ok, msg)


static func _test_sediment_dissolved_portion_stays() -> Dictionary:
	## Sediment is a room-taking portion: a powder-phase substance dissolved
	## in the cell's liquid is a solute, carried by the solvent's particles,
	## and never rests. Cell (2, 6) over the floor wall, at rest: air ONE
	## gas, water ONE / 2 liquid in slot 1, and sand ONE / 8 = 131_072
	## liquid-owned with slot 1 as its solvent. The pass changes nothing:
	## no edit, no mark, the same state hash, the solvent link intact. The
	## contrast and vacuity guard: the same sand without the solvent link
	## (and without the water) is sediment by LiquidBridge.is_sediment and
	## rests in the same cell, [air ONE gas, sand 131_072 powder] with the
	## remove [50, REMOVE, sand, 2, 131_072, 131_072]; the dissolved one is
	## not sediment.
	## Break: drop the solvent == -1 clause of LiquidBridge.is_sediment.
	var p := L.props()
	var w := _world()
	var b := _bridge(w, p)
	w.add_portion(FLOOR, H.WATER, ONE / 2, LIQUID)
	var slot := w.add_portion(FLOOR, H.SAND, ONE / 8, LIQUID, 1)
	w.set_ambient(FLOOR, p)
	var i := FLOOR * CellWorld.SLOTS + slot
	var dissolved_is := LiquidBridge.is_sediment(w, p, i)
	var free := _world()
	_sediment(free, p, FLOOR, H.SAND, ONE / 8)
	var free_is := LiquidBridge.is_sediment(free, p, FLOOR * CellWorld.SLOTS + 1)
	var free_bridge := _bridge(free, p)
	_run(free, p, free_bridge)
	var free_rested: Array[int] = [H.AIR, ONE, GAS, H.SAND, 131_072, POWDER]
	var free_remove: Array[int] = [FLOOR, REMOVE, H.SAND, SEDIMENT, 131_072, 131_072]
	var hash_before := w.state_hash()
	var sleep := _run(w, p, b)
	var after: Array[int] = [H.AIR, ONE, GAS, H.WATER, 524_288, LIQUID, H.SAND, 131_072, LIQUID]
	var ok := (slot == 2 and free_is and not dissolved_is and _slots(w, FLOOR) == after and w.solvent[i] == 1
		and b.edits.size() == 0 and w.state_hash() == hash_before and sleep.changed == PackedInt32Array([0])
		and _slots(free, FLOOR) == free_rested and _edit_rows(free_bridge.edits) == free_remove)
	var msg := ("expected the dissolved sand left as it was (no edit, no mark, solvent slot 1), is_sediment true for free sand "
		+ "and false for dissolved, and the free sand rested as [1:ONE/2 2:131072/1] with the remove %s; got %s solvent %d "
		+ "edits %s marks %s, is_sediment free %s dissolved %s, the free sand %s with the edits %s") % [
			str(free_remove), _slots_text(w, FLOOR), w.solvent[i], str(_edit_rows(b.edits)), str(sleep.changed), str(free_is),
			str(dissolved_is), _slots_text(free, FLOOR), str(_edit_rows(free_bridge.edits))]
	return H.result("handoff_sediment_dissolved_portion_stays", ok, msg)


static func _test_sediment_reads_bridge_mask() -> Dictionary:
	## The obstacle below is read from the bridge's obstacle mask, the mask
	## of the previous apply (walls and settled piles of at least half a
	## cell, one tick late by design), not from the world's wall mask. (a)
	## Sand ONE / 4 as sediment in cell (2, 5) = 42 at rest, the cell below
	## it, (2, 6) = 50, an open cell of the world that the bridge's mask
	## holds as an obstacle (a settled pile as the last apply saw it): the
	## sediment rests, with the remove [42, REMOVE, sand, 2, 262_144,
	## 262_144]. (b) The sediment in cell 50 over the floor wall with the
	## bridge's mask all 0, as it is before the first apply: nothing rests.
	## Break: read world.mask in the rest rule instead of the bridge's
	## obstacle mask.
	var p := L.props()
	var rested: Array[int] = [H.AIR, ONE, GAS, H.SAND, 262_144, POWDER]
	var stayed: Array[int] = [H.AIR, ONE, GAS, H.SAND, 262_144, LIQUID]
	var remove: Array[int] = [ABOVE, REMOVE, H.SAND, SEDIMENT, 262_144, 262_144]
	var a := _world()
	var bridge_a := _bridge(a, p)
	_sediment(a, p, ABOVE, H.SAND, ONE / 4)
	bridge_a.obstacle_mask[FLOOR] = 1
	var sleep_a := _run(a, p, bridge_a)
	var a_ok := (a.mask[FLOOR] == CellWorld.MASK_OPEN and _slots(a, ABOVE) == rested
		and _edit_rows(bridge_a.edits) == remove and sleep_a.changed == PackedInt32Array([1]))
	var b := _world()
	var bridge_b := _bridge(b, p)
	_sediment(b, p, FLOOR, H.SAND, ONE / 4)
	bridge_b.obstacle_mask.fill(0)
	var sleep_b := _run(b, p, bridge_b)
	var b_ok := (b.mask[58] == CellWorld.MASK_WALL and _slots(b, FLOOR) == stayed and bridge_b.edits.size() == 0
		and sleep_b.changed == PackedInt32Array([0]))
	var ok := a_ok and b_ok
	var msg := ("expected (a) the sediment over a masked open cell rested with its remove and (b) the one over a wall the mask does "
		+ "not hold left; got (a) %s edits %s, (b) %s edits %s") % [
			_slots_text(a, ABOVE), str(_edit_rows(bridge_a.edits)), _slots_text(b, FLOOR), str(_edit_rows(bridge_b.edits))]
	return H.result("handoff_sediment_reads_bridge_mask", ok, msg)


static func _test_critical_speed() -> Dictionary:
	## HandoffPass.critical_speed(rho_p, rho_l): the speed above which a
	## liquid of density rho_l erodes a powder of density rho_p (core 6.3:
	## v_crit = EROSION_K * sqrt(max(rho_p / rho_l - 1, 0))), in POS_ONE per
	## tick: the floor root of 2_748_695_184 * (rho_p - rho_l) / rho_l, and
	## 0 for a powder no denser than the liquid, which is light in it (what
	## a liquid does with a light powder is the lift law's, R62). Each
	## row [rho_p, rho_l, v_crit]. Sand in water: 2_748_695_184 *
	## 1_572_864 / 1_048_576 = 4_123_042_776, root 64_210 (the header).
	## Gravel (2_306_867) in water: 2_748_695_184 * 1_258_291 =
	## 3_458_658_411_770_544, / 1_048_576 = 3_298_433_696 (remainder
	## 553_648), root 57_431 (57_431 squared is 3_298_319_761, 57_432
	## squared 3_298_434_624). Sand in a liquid of density_q 838_860 (800_000
	## ppm): 2_748_695_184 * 1_782_580 = 4_899_769_061_094_720, / 838_860 =
	## 5_840_985_457 (remainder 635_700), root 76_426 (76_426 squared is
	## 5_840_933_476, 76_427 squared 5_841_086_329). One quantum denser
	## than water (1_048_577): 2_748_695_184 * 1 / 1_048_576 = 2_621
	## (remainder 377_488), root 51 (51 squared is 2_601, 52 squared
	## 2_704): the least critical speed of a denser powder in water. Equal
	## densities: 0. Ash (524_288) in water and in mercury (14_155_776): 0.
	## Sand in a liquid of density_q 7: 2_748_695_184 * 2_621_433 =
	## 7_205_520_262_278_672, / 7 = 1_029_360_037_468_381 (remainder 5),
	## root 32_083_641 (its square 1_029_360_019_816_881, the next
	## 1_029_360_083_984_164): far past the solver's velocity cap, 655_360.
	## The range: the densest int32 powder over the lightest liquid,
	## (2_147_483_647, 1): 2_748_695_184 * 2_147_483_646 =
	## 5_902_777_955_478_960_864, under 2^63 = 9_223_372_036_854_775_808,
	## root 2_429_563_326 (its square 5_902_777_955_044_182_276, the next
	## 5_902_777_959_903_308_929).
	## Break: take the densities' difference by magnitude (ash in mercury:
	## isqrt(2_748_695_184 * 13_631_488 / 14_155_776 = 2_646_891_658) =
	## 51_447), divide by rho_p (sand in water: isqrt(1_649_217_110) =
	## 40_610), or change EROSION_K_Q.
	var rows: Array = [
		[2_621_440, 1_048_576, 64_210],
		[2_306_867, 1_048_576, 57_431],
		[2_621_440, 838_860, 76_426],
		[1_048_577, 1_048_576, 51],
		[1_048_576, 1_048_576, 0],
		[524_288, 1_048_576, 0],
		[524_288, 14_155_776, 0],
		[2_621_440, 7, 32_083_641],
		[2_147_483_647, 1, 2_429_563_326],
	]
	var wrong := PackedStringArray()
	for row: Array in rows:
		var rho_p: int = row[0]
		var rho_l: int = row[1]
		var want: int = row[2]
		var got := HandoffPass.critical_speed(rho_p, rho_l)
		if got != want:
			wrong.append("(%d, %d): expected %d, got %d" % [rho_p, rho_l, want, got])
	var ok := HandoffPass.EROSION_K2 == 2_748_695_184 and wrong.is_empty()
	var msg := "expected EROSION_K2 2_748_695_184 and the critical speeds of the table; got %d and the wrong rows: %s" % [
		HandoffPass.EROSION_K2, "; ".join(wrong)]
	return H.result("handoff_critical_speed", ok, msg)


static func _test_erosion_quanta() -> Dictionary:
	## Erosion in quanta (core 6.3, design 7.5). The settled sand pile
	## [air ONE gas, sand ONE powder] in PILE = (3, 6) beside the water cell
	## POOL = (4, 6) (water ONE alone: carrier_amount ONE, liquid_density
	## 1_048_576) whose readback velocity is (130_000, 0), about two cells
	## per tick: v = isqrt(130_000 * 130_000) = 130_000. v_crit =
	## isqrt(2_748_695_184 * 1_572_864 / 1_048_576) = isqrt(4_123_042_776) =
	## 64_210 (64_210 squared is 4_122_924_100 and 64_211 squared
	## 4_123_052_521; the header). v > v_crit, so eroded = min(1_048_576,
	## 52_428 * (130_000 - 64_210 = 65_790) / 64_210) = 3_449_238_120 /
	## 64_210 = 53_718 (remainder 5_340). Its fine mass: (53_718 *
	## 549_755_289_600 = 29_531_754_646_732_800) >> 30 = 27_503_589
	## (remainder 827_326_464); its energy 2_401_629 * 27_503_589 =
	## 66_053_416_946_481, / 537_179_565 = 122_963 (remainder 206_095_386).
	## So one request {POOL, sand, KIND_SEDIMENT, 53_718, 122_963}; the pile
	## keeps 1_048_576 - 53_718 = 994_858 of sand and 2_401_629 - 122_963 =
	## 2_278_666 of energy; the pool cell is untouched (the request enters
	## the solver at the apply, not the world); no edit is queued; the
	## chunk is marked. At the readback velocity (60_000, 0), under v_crit:
	## nothing (the same state hash, no request, no mark).
	## Break: change EROSION_K_Q or EROSION_RATE_TICK_Q or the rational of
	## the critical speed, or drop the v <= v_crit guard (at 60_000 the
	## rate's figure is 52_428 * -4_210 / 64_210 = -3_437, a negative
	## request).
	var p := L.props()
	var w := _beside(p, H.SAND, H.WATER)
	var b := _bridge(w, p)
	_vel(b, POOL, 130_000, 0)
	var rho_p := p.density_q[H.SAND]
	var rho_l := w.liquid_density(POOL, p)
	var v_crit := HandoffPass.critical_speed(rho_p, rho_l)
	var energy_before := w.energy[PILE]
	var sleep := _run(w, p, b)
	var pile: Array[int] = [H.AIR, ONE, GAS, H.SAND, 994_858, POWDER]
	var pool: Array[int] = [H.WATER, ONE, LIQUID]
	var request: Array[int] = [POOL, H.SAND, SEDIMENT, 53_718, 122_963]
	var fast_ok := (rho_p == 2_621_440 and rho_l == 1_048_576 and w.liquid_amount(POOL, p) == ONE
		and LiquidConstants.EROSION_K_Q == 52_428 and LiquidConstants.EROSION_RATE_TICK_Q == 52_428
		and v_crit == 64_210 and energy_before == E_PILE
		and _requests(w) == request and _slots(w, PILE) == pile and w.energy[PILE] == 2_278_666
		and _slots(w, POOL) == pool and w.energy[POOL] == E_WATER and b.edits.size() == 0
		and w.settled[PILE] == 1 and sleep.changed == PackedInt32Array([1]))
	var slow := _beside(p, H.SAND, H.WATER)
	var bridge_slow := _bridge(slow, p)
	_vel(bridge_slow, POOL, 60_000, 0)
	var hash_slow := slow.state_hash()
	var sleep_slow := _run(slow, p, bridge_slow)
	var slow_ok := (slow.state_hash() == hash_slow and slow.spawn_requests.is_empty()
		and sleep_slow.changed == PackedInt32Array([0]))
	var ok := fast_ok and slow_ok
	var msg := ("expected v_crit 64_210, the request [52, 2, 2, 53_718, 122_963], the pile [1:ONE/2 2:994858/1] e 2278666 (from "
		+ "2_401_629), the pool untouched, the chunk marked, and at 60_000 nothing; got v_crit %d (rho_p %d, rho_l %d), requests "
		+ "%s, pile %s (from %d), pool %s, edits %d, marks %s, and at 60_000 requests %s marks %s") % [
			v_crit, rho_p, rho_l, str(_requests(w)), _slots_text(w, PILE), energy_before, _slots_text(w, POOL),
			b.edits.size(), str(sleep.changed), str(_requests(slow)), str(sleep_slow.changed)]
	return H.result("handoff_erosion_quanta", ok, msg)


static func _test_erosion_speed_threshold() -> Dictionary:
	## The quanta around the critical speed of sand in water, 64_210, a
	## fresh pile and pool per speed, each row [sand left, the pile's
	## energy, the mark, the request count, the request]. At 64_210, v ==
	## v_crit: no erosion. At 64_211: the rate's figure is 52_428 * 1 /
	## 64_210 = 0, under one quantum: nothing leaves, no request is made (a
	## request of amount 0 is none: the solver's spawn takes positive
	## amounts only) and nothing is marked. At 64_212: 52_428 * 2 = 104_856,
	## / 64_210 = 1 quantum (remainder 40_646); its fine mass (1 *
	## 549_755_289_600) >> 30 = 511 (remainder 1_073_217_536), its energy
	## 2_401_629 * 511 = 1_227_232_419, / 537_179_565 = 2 (remainder
	## 152_873_289): the pile keeps 1_048_575 and 2_401_627. At 64_213:
	## 52_428 * 3 = 157_284, / 64_210 = 2 quanta (remainder 28_864); fine
	## mass 1_099_510_579_200 >> 30 = 1_023 (remainder 1_072_693_248),
	## energy 2_401_629 * 1_023 = 2_456_866_467, / 537_179_565 = 4
	## (remainder 308_148_207): the pile keeps 1_048_574 and 2_401_625.
	## Break: append the request without the test for an eroded amount of 0
	## (a request of 0 at 64_211 and a mark), or floor the rate's figure at
	## one quantum.
	var p := L.props()
	var at_crit := _eroded_at(_beside(p, H.SAND, H.WATER), p, 64_210, 0)
	var one_over := _eroded_at(_beside(p, H.SAND, H.WATER), p, 64_211, 0)
	var two_over := _eroded_at(_beside(p, H.SAND, H.WATER), p, 64_212, 0)
	var three_over := _eroded_at(_beside(p, H.SAND, H.WATER), p, 64_213, 0)
	var nothing: Array[int] = [1_048_576, 2_401_629, 0, 0]
	var one_quantum: Array[int] = [1_048_575, 2_401_627, 1, 1, POOL, H.SAND, SEDIMENT, 1, 2]
	var two_quanta: Array[int] = [1_048_574, 2_401_625, 1, 1, POOL, H.SAND, SEDIMENT, 2, 4]
	var ok := at_crit == nothing and one_over == nothing and two_over == one_quantum and three_over == two_quanta
	var msg := ("expected [sand left, energy, mark, requests, the request] as %s at 64_210 and 64_211, %s at 64_212 and %s at 64_213; "
		+ "got %s, %s, %s, %s") % [
			str(nothing), str(one_quantum), str(two_quanta), str(at_crit), str(one_over), str(two_over), str(three_over)]
	return H.result("handoff_erosion_speed_threshold", ok, msg)


static func _test_erosion_lighter_powder_floats() -> Dictionary:
	## R50 (b) as amended by R56 and R62, core 6.3: "a powder lighter than
	## the liquid has v_crit 0 and is entrained at once, which is
	## floating", and a liquid lifts such a powder only from above it (R62,
	## the lift law). A settled pile no denser than the liquid of the cell
	## above it gives that liquid what it can still carry, at any speed, 0
	## included; a full cell of a liquid no lighter than the powder carries
	## a full cell of it (their masses are 2^20 * rho_l and 2^20 * rho_p),
	## so every pile here leaves whole (handoff_erosion_light_offer pins
	## the offers short of the portion, and the liquid beside and under the
	## pile, which lifts nothing). An 8x16 ring world (two chunks, one over
	## the other), the pile [air ONE gas, powder ONE] in (3, 8) = 67 and
	## the liquid ONE alone in the cell above it, (3, 7) = 59; each row is
	## the requests, -1, the pile cell's slots, -1, its energy, its settled
	## flag and the two chunks' marks. The figures are those this test
	## pinned before R62 with the liquid beside the pile: only the place
	## changed, and the cell the requests name. Ash (density_q 524_288)
	## under mercury (14_155_776) at the readback velocity (0, 0). The ash
	## pile at ambient: thermal masses 301 and (524_288 *
	## 209_715 = 109_951_057_920) >> 20 = 104_857, together 105_158, energy
	## (105_158 * 19_202_048 = 2_019_248_963_584) >> 22 = 481_426; fine
	## masses 309_165 and (2^20 * 109_951_057_920) >> 30 = 107_374_080,
	## together 107_683_245. The whole ash leaves with 481_426 *
	## 107_374_080 = 51_692_673_838_080, / 107_683_245 = 480_043 (remainder
	## 85_858_545): one request {59, ash, KIND_SEDIMENT, 1_048_576,
	## 480_043}; the cell is compacted to [air ONE gas] with 481_426 -
	## 480_043 = 1_383 of energy and its settled flag cleared (R52: it
	## holds no powder); both chunks are marked. The same row at (130_000,
	## 0), and for ash under water (1_048_576) at both speeds: the amount
	## does not depend on the speed. The boundary (_boundary_props). Silt,
	## of exactly water's density_q, under water at speed 0 weighs exactly
	## what the water carries (2^40 / 1_048_576 = ONE, the whole pile):
	## thermal masses 301 and (1_048_576 * 209_715) >> 20 = 209_715,
	## together 210_016, energy (210_016 * 19_202_048 = 4_032_737_312_768)
	## >> 22 = 961_479; fine masses 309_165 and (2^40 * 209_715) >> 30 =
	## 214_748_160, together 215_057_325; the whole silt leaves with
	## 961_479 * 214_748_160 = 206_475_846_128_640, / 215_057_325 = 960_096
	## (remainder 168_625_440), the cell left with 1_383. Loam, one quantum
	## denser (1_048_577), is the rate law's, which reads the liquid above
	## as it reads one on any side: v_crit = isqrt(2_748_695_184 * 1 / 1_048_576 =
	## 2_621) = 51 (handoff_critical_speed). Its pile: mass_of(ONE, loam) =
	## 1_048_577, thermal mass (1_048_577 * 209_715 = 219_902_325_555) >>
	## 20 = 209_715, with the air 210_016, energy 961_479; fine masses
	## 309_165 and (2^20 * 219_902_325_555) >> 30 = 214_748_364, together
	## 215_057_529. At the speeds 0 and 51: nothing (no request, the pile
	## whole at 961_479, the flag 1, no mark). At 52: eroded = 52_428 * (52
	## - 51 = 1) / 51 = 1_028 (remainder 0); its fine mass (1_028 *
	## 219_902_325_555 = 226_059_590_670_540) >> 30 = 210_534; the share
	## 961_479 * 210_534 = 202_424_019_786, / 215_057_529 = 941 (remainder
	## 54_884_997): the request {59, loam, KIND_SEDIMENT, 1_028, 941}, the
	## pile keeping 1_048_576 - 1_028 = 1_047_548, 961_479 - 941 = 960_538
	## and its flag.
	## Break: return for rho_p <= rho_l (the superseded R38: only the
	## loam's rows hold), apply the v <= v_crit guard to the light powder
	## (nothing at speed 0; above it the rate divides by a v_crit of 0),
	## take < for the light branch (the silt is then the rate law's, with
	## v_crit 0: nothing at speed 0), or leave the emptied cell's flag (the
	## superseded R41).
	var p := _boundary_props()
	var ash_row: Array[int] = [59, H.ASH, SEDIMENT, 1_048_576, 480_043, -1, H.AIR, ONE, GAS, -1, 1_383, 0, 1, 1]
	var silt_row: Array[int] = [59, SILT, SEDIMENT, 1_048_576, 960_096, -1, H.AIR, ONE, GAS, -1, 1_383, 0, 1, 1]
	var loam_whole: Array[int] = [-1, H.AIR, ONE, GAS, LOAM, ONE, POWDER, -1, 961_479, 1, 0, 0]
	var loam_row: Array[int] = [59, LOAM, SEDIMENT, 1_028, 941, -1, H.AIR, ONE, GAS, LOAM, 1_047_548, POWDER, -1, 960_538, 1, 1, 1]
	var cases: Array = [
		["ash under mercury at 0", H.ASH, H.MERCURY, 0, ash_row],
		["ash under mercury at 130_000", H.ASH, H.MERCURY, 130_000, ash_row],
		["ash under water at 0", H.ASH, H.WATER, 0, ash_row],
		["ash under water at 130_000", H.ASH, H.WATER, 130_000, ash_row],
		["silt under water at 0", SILT, H.WATER, 0, silt_row],
		["loam under water at 0", LOAM, H.WATER, 0, loam_whole],
		["loam under water at 51", LOAM, H.WATER, 51, loam_whole],
		["loam under water at 52", LOAM, H.WATER, 52, loam_row],
	]
	var wrong := PackedStringArray()
	for row: Array in cases:
		var pile_sub: int = row[1]
		var pool_sub: int = row[2]
		var speed: int = row[3]
		var want: Array[int] = row[4]
		var got := _floated(p, pile_sub, pool_sub, speed)
		if got != want:
			wrong.append("%s: expected %s, got %s" % [row[0], str(want), str(got)])
	var densities: Array[int] = [p.density_q[H.ASH], p.density_q[H.WATER], p.density_q[H.MERCURY], p.density_q[SILT],
		p.density_q[LOAM]]
	var densities_want: Array[int] = [524_288, 1_048_576, 14_155_776, 1_048_576, 1_048_577]
	var ok := densities == densities_want and wrong.is_empty()
	var msg := ("expected [the requests, -1, the pile's slots, -1, its energy, its settled flag, the two marks] to show the powder "
		+ "no denser than the liquid above it lifted whole at any speed, over the densities %s; got densities %s and the "
		+ "wrong rows: %s") % [str(densities_want), str(densities), "; ".join(wrong)]
	return H.result("handoff_erosion_lighter_powder_floats", ok, msg)


static func _test_erosion_light_offer() -> Dictionary:
	## R56 and R62, the draft law in the lift: the counting neighbour above
	## a pile offers a powder no denser than its liquid min(amount, spare /
	## rho_p), at any speed, with spare = max(0, M - L): M that neighbour's
	## carrier mass (the sum of amount * density_q over its liquid) and L
	## its float load (the same sum over its sediment no denser than its
	## liquid_density). The settled pile [air ONE gas, powder ONE] in PILE
	## and the liquid-owned portions named alone in OVER, the cell above
	## it, at the readback speed 0 unless said; each row is the request,
	## -1, the pile's powder left, its energy, its settled flag and the
	## mark. The ash pile holds 481_426 over the fine mass 107_683_245 and
	## m quanta of ash have the fine mass (m * 109_951_057_920) >> 30 (the
	## header). Every figure down to the fluff's is the one this test
	## pinned before R62 with the liquid beside the pile, in POOL: only the
	## place changed, and the cell the requests name.
	## Whole when the spare covers it. Water ONE: spare 2^40, / 2^19 =
	## 2^21, over the pile's ONE: the whole ash leaves with 480_043, the
	## cell left with 1_383 and its flag cleared (round 1's figures for one
	## ash cell and full water stand). Water ONE / 2: spare 2^39 =
	## 1_048_576 * 2^19 exactly, the same row: a liquid carries up to its
	## own mass. Floored when it does not. Water 524_287: spare 524_287 *
	## 2^20, / 2^19 = 1_048_574: fine mass (1_048_574 * 109_951_057_920 =
	## 115_291_820_607_406_080) >> 30 = 107_373_875, share 481_426 *
	## 107_373_875 = 51_692_575_145_750, / 107_683_245 = 480_042 (remainder
	## 94_849_460); the pile keeps 2 quanta, 1_384 and its flag. Water ONE
	## / 4: spare 2^38, 524_288: fine mass 53_687_040, share 481_426 *
	## 53_687_040 = 25_846_336_919_040, / 107_683_245 = 240_021 (remainder
	## 96_770_895); the pile keeps 524_288 and 241_405. The same row at the
	## speed 130_000: the light offer reads no speed. A ninth substance,
	## cork, a powder authored at 750_001 ppm (density_q 786_433), under
	## water ONE / 8: spare 2^37 = 137_438_953_472, / 786_433 = 174_762
	## (remainder 349_526). The cork pile: thermal masses 301 and (786_433
	## * 209_715 = 164_926_796_595) >> 20 = 157_286, together 157_587,
	## energy (157_587 * 19_202_048 = 3_025_993_138_176) >> 22 = 721_452;
	## fine masses 309_165 and (2^20 * 164_926_796_595) >> 30 =
	## 161_061_324, together 161_370_489; the eroded fine mass (174_762 *
	## 164_926_796_595 = 28_822_936_826_535_390) >> 30 = 26_843_451; share
	## 721_452 * 26_843_451 = 19_366_261_410_852, / 161_370_489 = 120_011
	## (remainder 27_655_473); the pile keeps 873_814 and 601_441.
	## The carrier's mass is the sum of its liquids' products. Water ONE /
	## 8 with one quantum of mercury (14_155_776 = 27 * 2^19): M =
	## 137_438_953_472 + 14_155_776 = 137_453_109_248, / 2^19 = 262_171
	## exactly (262_144 + 27); fine mass (262_171 * 109_951_057_920 =
	## 28_825_978_805_944_320) >> 30 = 26_846_284; share 481_426 *
	## 26_846_284 = 12_924_499_120_984, / 107_683_245 = 120_023 (remainder
	## 33_006_349); the pile keeps 786_405 and 361_403.
	## Nothing at spare 0. Water ONE / 8 with ash sediment ONE / 4: L =
	## 262_144 * 2^19 = 2^37 = M: no request, the pile whole at 481_426,
	## flagged, no mark. One quantum less of sediment, 262_143: L = 2^37 -
	## 2^19, spare 2^19: one quantum of ash, of fine mass 109_951_057_920
	## >> 30 = 102, with the share 481_426 * 102 = 49_105_452, /
	## 107_683_245 = 0; the pile keeps 1_048_575 and all its energy.
	## The taker's own light sediment is its load: water ONE / 2 with ash
	## sediment ONE / 2: M 2^39, L 2^38, spare 2^38: 524_288, the row of
	## water ONE / 4. So is a sediment exactly as dense as the liquid: an
	## eleventh substance, silt, a powder authored at 1_000_000 ppm
	## (density_q 1_048_576, the water's), ONE / 4 of it in water ONE / 2:
	## L = 262_144 * 2^20 = 2^38, the same row. Its dense sediment is not:
	## water ONE / 2 with sand sediment ONE / 2, at rest and at the speed
	## 130_000: L 0, spare 2^39: the whole ash, the first row. The sand is
	## still the liquid's when erosion reads the cell, at either speed: the
	## rest walk grounds nothing in OVER here, the cell under it being the
	## pile, an open cell, and _bridge's mask holding the walls alone.
	## A powder without density weighs nothing, so a carrier with density
	## takes it whole whatever its spare, and nothing is divided. A tenth
	## substance, fluff, a powder authored at 0 ppm, under water ONE / 8
	## with ash sediment ONE / 4 (spare 0): the whole fluff leaves with the
	## share 0 (its fine mass is 0) and the cell is left [air] with the
	## air's 1_378 ((301 * 19_202_048) >> 22), unflagged.
	## From beside and from below nothing (R62): a light powder lies beside
	## that liquid, or floats on it. The ash pile with water ONE in POOL,
	## its right neighbour, at rest and at 130_000; the ash pile in cell
	## (3, 5) = 43 over water ONE in (3, 6) = 51, at rest and at 130_000;
	## the cork pile beside water ONE / 8; the fluff pile beside water ONE
	## (the direction holds for a powder without density as for any light
	## one, R64): no request, the pile whole (the cork's 721_452 and the
	## fluff's 1_378 as derived above), flagged, no mark. Before R62 each
	## of these six left as its row above does.
	## The lifting cell is read for its liquid and its sediment alone. Water
	## ONE / 4 above the ash pile sharing its cell with ash powder ONE / 4,
	## the cell flagged settled as the powder pass leaves a pile that did
	## not move: the powder is no load, light as it is (it is not the
	## liquid's), and the flag is not the lift's to read, so the offer is
	## the row of water ONE / 4, 524_288 with 240_021; the lifting cell
	## itself, a settled cell with no liquid above it, gives nothing and
	## keeps its 262_144 of powder.
	## Break: entrain a light portion whole whatever the carrier (R50 b as
	## it stood: every row from the third to the silt's changes); divide
	## the spare by the neighbour's density (water ONE / 4 gives 262_144,
	## the cork 131_072); form the spare from carrier_amount *
	## liquid_density (with the mercury 131_073 * 1_048_675 =
	## 137_452_978_275, / 2^19 = 262_170); leave the load out (water ONE /
	## 8 with ash ONE / 4 offers 262_144, water ONE / 2 with ash ONE / 2
	## the whole pile); count every sediment as load (with the sand L =
	## 524_288 * 2_621_440, over M: nothing) or the strictly lighter alone
	## (the silt is no load: the whole pile); gate the light offer on a
	## speed (nothing at 0); divide by the fluff's density; let a liquid
	## beside or under the pile lift it, as before R62 (the whole pile in
	## five of the six rows, the cork's 174_762 in its own), or let the
	## cell below lift in place of the cell above (the rows of water ONE
	## under the pile leave whole and every row above gives nothing); let
	## a settled cell lift nothing (the last row gives nothing), or count
	## the lifting cell's powder as its load (2^38 - 262_144 * 2^19 = 2^37:
	## the last row gives 262_144).
	var p := L.props()
	var powder := SubstanceDef.Phase.POWDER
	var cork := p.add_ppm("Cork", powder, 750_001, 200_000, 300_000, 10_000_000, Color.WHITE, 1_000_000)
	var fluff := p.add_ppm("Fluff", powder, 0, 200_000, 300_000, 10_000_000, Color.WHITE, 1_000_000)
	var silt := p.add_ppm("Silt", powder, 1_000_000, 200_000, 300_000, 10_000_000, Color.WHITE, 1_000_000)
	var whole: Array[int] = [OVER, H.ASH, SEDIMENT, 1_048_576, 480_043, -1, 0, 1_383, 0, 1]
	var short: Array[int] = [OVER, H.ASH, SEDIMENT, 1_048_574, 480_042, -1, 2, 1_384, 1, 1]
	var half: Array[int] = [OVER, H.ASH, SEDIMENT, 524_288, 240_021, -1, 524_288, 241_405, 1, 1]
	var floored: Array[int] = [OVER, cork, SEDIMENT, 174_762, 120_011, -1, 873_814, 601_441, 1, 1]
	var mixed: Array[int] = [OVER, H.ASH, SEDIMENT, 262_171, 120_023, -1, 786_405, 361_403, 1, 1]
	var nothing: Array[int] = [-1, 1_048_576, 481_426, 1, 0]
	var quantum: Array[int] = [OVER, H.ASH, SEDIMENT, 1, 0, -1, 1_048_575, 481_426, 1, 1]
	var weightless: Array[int] = [OVER, fluff, SEDIMENT, 1_048_576, 0, -1, 0, 1_378, 0, 1]
	var cork_whole: Array[int] = [-1, 1_048_576, 721_452, 1, 0]
	var fluff_whole: Array[int] = [-1, 1_048_576, 1_378, 1, 0]
	var cases: Array = [
		["ash under water ONE", H.ASH, [H.WATER, ONE], 0, whole, OVER, PILE],
		["ash under water ONE / 2", H.ASH, [H.WATER, ONE / 2], 0, whole, OVER, PILE],
		["ash under water 524_287", H.ASH, [H.WATER, 524_287], 0, short, OVER, PILE],
		["ash under water ONE / 4", H.ASH, [H.WATER, ONE / 4], 0, half, OVER, PILE],
		["ash under water ONE / 4 at 130_000", H.ASH, [H.WATER, ONE / 4], 130_000, half, OVER, PILE],
		["cork under water ONE / 8", cork, [H.WATER, ONE / 8], 0, floored, OVER, PILE],
		["ash under water ONE / 8 and a quantum of mercury", H.ASH, [H.WATER, ONE / 8, H.MERCURY, 1], 0, mixed, OVER, PILE],
		["ash under water ONE / 8 carrying ash ONE / 4", H.ASH, [H.WATER, ONE / 8, H.ASH, ONE / 4], 0, nothing, OVER, PILE],
		["ash under water ONE / 8 carrying ash 262_143", H.ASH, [H.WATER, ONE / 8, H.ASH, 262_143], 0, quantum, OVER, PILE],
		["ash under water ONE / 2 carrying ash ONE / 2", H.ASH, [H.WATER, ONE / 2, H.ASH, ONE / 2], 0, half, OVER, PILE],
		["ash under water ONE / 2 carrying silt ONE / 4", H.ASH, [H.WATER, ONE / 2, silt, ONE / 4], 0, half, OVER, PILE],
		["ash under water ONE / 2 with sand sediment ONE / 2", H.ASH, [H.WATER, ONE / 2, H.SAND, ONE / 2], 0, whole,
			OVER, PILE],
		["ash under water ONE / 2 with sand sediment ONE / 2 at 130_000", H.ASH,
			[H.WATER, ONE / 2, H.SAND, ONE / 2], 130_000, whole, OVER, PILE],
		["fluff under water ONE / 8 carrying ash ONE / 4", fluff, [H.WATER, ONE / 8, H.ASH, ONE / 4], 0, weightless,
			OVER, PILE],
		["ash beside water ONE at 0", H.ASH, [H.WATER, ONE], 0, nothing, POOL, PILE],
		["ash beside water ONE at 130_000", H.ASH, [H.WATER, ONE], 130_000, nothing, POOL, PILE],
		["ash over water ONE at 0", H.ASH, [H.WATER, ONE], 0, nothing, 51, 43],
		["ash over water ONE at 130_000", H.ASH, [H.WATER, ONE], 130_000, nothing, 51, 43],
		["cork beside water ONE / 8", cork, [H.WATER, ONE / 8], 0, cork_whole, POOL, PILE],
		["fluff beside water ONE", fluff, [H.WATER, ONE], 0, fluff_whole, POOL, PILE],
	]
	var wrong := PackedStringArray()
	for row: Array in cases:
		var pile_sub: int = row[1]
		var pool: Array = row[2]
		var speed: int = row[3]
		var want: Array[int] = row[4]
		var at: int = row[5]
		var pile_cell: int = row[6]
		var got := _offered(p, pile_sub, pool, speed, at, pile_cell)
		if got != want:
			wrong.append("%s: expected %s, got %s" % [row[0], str(want), str(got)])
	var shared := _world()
	var shared_bridge := _bridge(shared, p)
	_pile(shared, p, PILE, H.ASH, ONE)
	_lay(shared, p, OVER, [H.WATER, ONE / 4, LIQUID, H.ASH, ONE / 4, POWDER])
	shared.settled[OVER] = 1
	_run(shared, p, shared_bridge)
	var shared_got := _requests(shared)
	shared_got.append_array([-1, shared.powder_amount(PILE), shared.energy[PILE], shared.powder_amount(OVER)])
	var shared_want: Array[int] = [OVER, H.ASH, SEDIMENT, 524_288, 240_021, -1, 524_288, 241_405, 262_144]
	if shared_got != shared_want:
		wrong.append("ash under water ONE / 4 sharing its settled cell with ash powder: expected %s, got %s" % [
			str(shared_want), str(shared_got)])
	var densities: Array[int] = [p.density_q[H.ASH], p.density_q[H.WATER], p.density_q[H.MERCURY], p.density_q[cork],
		p.density_q[fluff], p.density_q[silt]]
	var densities_want: Array[int] = [524_288, 1_048_576, 14_155_776, 786_433, 0, 1_048_576]
	var ok := cork == 9 and fluff == 10 and silt == 11 and densities == densities_want and wrong.is_empty()
	var msg := ("expected [the request, -1, the pile's powder left, its energy, its settled flag, the mark] to show "
		+ "a light powder lifted up to what the liquid above it can still carry, and by no liquid beside or under "
		+ "it, over the densities %s; got substances %d, %d and %d, densities %s and the wrong rows: %s") % [
			str(densities_want), cork, fluff, silt, str(densities), "; ".join(wrong)]
	return H.result("handoff_erosion_light_offer", ok, msg)


static func _test_erosion_lift_own_liquid() -> Dictionary:
	## R62, the lift law: a liquid lifts a lighter powder only from above
	## it, so every pile is asked by one liquid, the one over it, and takes
	## that liquid's own offer; a pile with liquid beside it and none above
	## takes nothing. (The run's tally of R56 is gone with the lateral
	## offer: a cell is the cell above exactly one cell and a cell erodes
	## one portion a tick, so no liquid is asked twice in a run.) The ring
	## world: ash piles ONE, each beside its cell's air and settled, in the
	## cells (2, 6) = 50 and (3, 6) = 51 of the row over the floor and in
	## (4, 5) = 44; water ONE / 4 alone in (2, 5) = 42, over the first
	## pile, and water ONE / 8 alone in (3, 5) = 43, over the second and on
	## the left of the third; all at ambient and at rest. The row is the
	## requests, -1, and for the cells 44, 50 and 51 the powder left, the
	## energy and the settled flag. Cell 44, first in index order, has the
	## water of cell 43 on its left and air above it: no offer, it keeps
	## its ONE and its 481_426. Cell 50 is offered by cell 42 min(ONE, 2^38
	## / 2^19) = 524_288 and gives it with 240_021, keeping 524_288 and
	## 241_405 (handoff_erosion_light_offer). Cell 51 is offered by cell 43
	## min(ONE, 2^37 / 2^19) = 262_144 and gives it with 481_426 *
	## 26_843_520 = 12_923_168_459_520, / 107_683_245 = 120_010 (remainder
	## 102_227_070), keeping 786_432 and 361_416. Each pile takes the offer
	## of its own liquid, and the two requests keep the walk's order, which
	## is the sorted one (P3: by cell).
	## Break: let the liquid beside lift (cell 44 gives cell 43 the 262_144
	## first, and cell 51 after it the same amount: three requests); offer
	## every pile the first liquid's spare, or one spare for the run (cell
	## 51 gives 524_288 or nothing); let the cell below lift in place of
	## the cell above (no request at all).
	var p := L.props()
	var w := _world()
	var b := _bridge(w, p)
	for cell: int in [44, 50, 51]:
		_pile(w, p, cell, H.ASH, ONE)
	_pool(w, p, 42, H.WATER, ONE / 4)
	_pool(w, p, 43, H.WATER, ONE / 8)
	var sleep := _run(w, p, b)
	var got := _requests(w)
	got.append(-1)
	for cell: int in [44, 50, 51]:
		got.append_array([w.powder_amount(cell), w.energy[cell], w.settled[cell]])
	var want: Array[int] = [42, H.ASH, SEDIMENT, 524_288, 240_021, 43, H.ASH, SEDIMENT, 262_144, 120_010, -1,
		1_048_576, 481_426, 1, 524_288, 241_405, 1, 786_432, 361_416, 1]
	var ok := got == want and sleep.changed == PackedInt32Array([1])
	var msg := ("expected [the requests, -1, and for the cells 44, 50 and 51 the powder left, the energy and the flag] "
		+ "%s: each pile under a liquid takes that liquid's offer and the pile beside one takes none; got %s, marks "
		+ "%s") % [str(want), str(got), str(sleep.changed)]
	return H.result("handoff_erosion_lift_own_liquid", ok, msg)


static func _test_erosion_fill_independent() -> Dictionary:
	## R50 (a): rho_l is the density of the neighbour's liquid,
	## CellWorld.liquid_density, the amount-weighted mean density_q of its
	## liquid-phase liquid-owned portions: it does not depend on the fill,
	## and powder or sediment in the neighbour is no part of it. The sand
	## pile beside clear water at ONE / 8 = 131_072, ONE / 2 and ONE, at
	## the readback velocity (130_000, 0): liquid_density 1_048_576 and
	## v_crit 64_210 each time, so the row of handoff_erosion_quanta each
	## time: 53_718 eroded with 122_963, the pile keeping 994_858 and
	## 2_278_666. The same row with water ONE / 2 and settled sand powder
	## ONE / 4 in the neighbour, and with water ONE / 2 and sand sediment
	## ONE / 4 (liquid-owned) there. R57: a neighbour counts by its carrier
	## amount, the amount of the liquid its density is read from. The pile
	## of cell (3, 5) = 43 with sand sediment ONE alone on its right, cell
	## 44, at the speed 300_000 (liquid_amount ONE, all of it sediment:
	## carrier_amount 0 and liquid_density 0): nothing erodes. With water
	## ONE on its left as well, cell 42, at the slower 130_000: the
	## sediment cell does not hide the water, and the request lands in cell
	## 42: [42, sand, 2, 53_718, 122_963].
	## Break: read the neighbour's bulk density, room_taking_density. At
	## water ONE / 2 it is 524_288: v_crit = isqrt(2_748_695_184 *
	## 2_097_152 / 524_288 = 2_748_695_184 * 4 = 10_994_780_736) = 104_856
	## exactly, and 52_428 * (130_000 - 104_856 = 25_144) = 1_318_249_632,
	## / 104_856 = 12_572 erodes. At ONE / 8 it is 131_072: v_crit =
	## isqrt(2_748_695_184 * 2_490_368 / 131_072 = 2_748_695_184 * 19 =
	## 52_225_208_496) = 228_528 (228_528 squared is 52_225_046_784,
	## 228_529 squared 52_225_503_841), over 130_000: nothing erodes. With
	## the sand ONE / 4 beside the water, powder or sediment, it is 524_288
	## + mass_of(262_144, sand) = 524_288 + 655_360 = 1_179_648: v_crit =
	## isqrt(2_748_695_184 * 1_441_792 / 1_179_648 = 2_748_695_184 * 11 / 9
	## = 3_359_516_336) = 57_961 (57_961 squared is 3_359_477_521, 57_962
	## squared 3_359_593_444), and 52_428 * (130_000 - 57_961 = 72_039) =
	## 3_776_860_692, / 57_961 = 65_162 erodes. Or take the mean over every
	## liquid-owned portion: with the sediment (2 * 1_048_576 + 2_621_440)
	## / 3 = 1_572_864, v_crit = isqrt(2_748_695_184 * 1_048_576 /
	## 1_572_864 = 1_832_463_456) = 42_807 (42_807 squared is
	## 1_832_439_249, 42_808 squared 1_832_524_864), and 52_428 * 87_193 =
	## 4_571_354_604, / 42_807 = 106_789 erodes. The gate's own break, a
	## neighbour counted by its liquid_amount as before R57, is
	## handoff_erosion_needs_settled_and_liquid (c)'s (the sediment cell
	## here holds no liquid at all, so it offers nothing whichever amount
	## gates it).
	var p := L.props()
	var want: Array[int] = [994_858, 2_278_666, 1, 1, POOL, H.SAND, SEDIMENT, 53_718, 122_963]
	var fills: Array[int] = [ONE / 8, ONE / 2, ONE]
	var densities: Array[int] = []
	var wrong := PackedStringArray()
	for fill in fills:
		var w := _beside(p, H.SAND, H.WATER, fill)
		densities.append(w.liquid_density(POOL, p))
		var got := _eroded_at(w, p, 130_000, 0)
		if got != want:
			wrong.append("water %d: %s" % [fill, str(got)])
	var with_powder := _beside(p, H.SAND, H.WATER, ONE / 2)
	with_powder.add_portion(POOL, H.SAND, ONE / 4, POWDER)
	with_powder.settled[POOL] = 1
	with_powder.set_ambient(POOL, p)
	densities.append(with_powder.liquid_density(POOL, p))
	var powder_bulk := with_powder.room_taking_density(POOL, p)
	var powder_got := _eroded_at(with_powder, p, 130_000, 0)
	if powder_got != want:
		wrong.append("water ONE / 2 with sand powder: %s" % str(powder_got))
	var with_sediment := _beside(p, H.SAND, H.WATER, ONE / 2)
	with_sediment.add_portion(POOL, H.SAND, ONE / 4, LIQUID)
	with_sediment.set_ambient(POOL, p)
	densities.append(with_sediment.liquid_density(POOL, p))
	var sediment_bulk := with_sediment.room_taking_density(POOL, p)
	var sediment_got := _eroded_at(with_sediment, p, 130_000, 0)
	if sediment_got != want:
		wrong.append("water ONE / 2 with sand sediment: %s" % str(sediment_got))
	var only := _beside(p, H.SAND, H.SAND)
	var only_ok := (only.liquid_amount(POOL, p) == ONE and only.carrier_amount(POOL, p) == 0
		and only.liquid_density(POOL, p) == 0)
	var alone := _around(p, [44], [H.SAND], [ONE], [300_000])
	var alone_want: Array[int] = [1_048_576, 2_401_629]
	var hidden := _around(p, [44, 42], [H.SAND, H.WATER], [ONE, ONE], [300_000, 130_000])
	var hidden_want: Array[int] = [42, H.SAND, SEDIMENT, 53_718, 122_963, 994_858, 2_278_666]
	var densities_want: Array[int] = [1_048_576, 1_048_576, 1_048_576, 1_048_576, 1_048_576]
	var ok := (densities == densities_want and powder_bulk == 1_179_648 and sediment_bulk == 1_179_648 and wrong.is_empty()
		and only_ok and alone == alone_want and hidden == hidden_want)
	var msg := ("expected %s beside water at ONE / 8, ONE / 2 and ONE and beside water ONE / 2 with sand ONE / 4 as powder and as "
		+ "sediment (liquid_density 1_048_576 each time, the bulk 1_179_648 with the sand), nothing beside sediment alone at "
		+ "300_000 (%s) and %s with water on the left; got densities %s, bulks %d and %d, the wrong rows: %s; sediment alone "
		+ "(liquid ONE, carrier 0, density 0: %s) %s, with the water %s") % [
			str(want), str(alone_want), str(hidden_want), str(densities), powder_bulk, sediment_bulk, "; ".join(wrong),
			str(only_ok), str(alone), str(hidden)]
	return H.result("handoff_erosion_fill_independent", ok, msg)


static func _test_erosion_energy_share() -> Dictionary:
	## The eroded matter leaves with energy_share of its fine thermal mass,
	## formed over the cell as it stands before the amount leaves, and the
	## eroded portion is the cell's first powder portion (is_powder) in slot
	## order. PILE holds air ONE gas, gravel ONE / 4 = 262_144 powder (slot
	## 1) and sand ONE / 2 = 524_288 powder (slot 2), settled, its energy
	## set by hand to 12_000_000 (off ambient: about five times); POOL
	## holds water ONE with the readback velocity (0, -200_000), v =
	## 200_000. The gravel erodes (density_q 2_306_867): v_crit =
	## isqrt(2_748_695_184 * (2_306_867 - 1_048_576 = 1_258_291) /
	## 1_048_576) = isqrt(3_458_658_411_770_544 / 1_048_576 = 3_298_433_696
	## (remainder 553_648)) = 57_431 (57_431 squared is 3_298_319_761,
	## 57_432 squared 3_298_434_624); eroded = min(262_144, 52_428 *
	## (200_000 - 57_431 = 142_569) = 7_474_607_532, / 57_431 = 130_149
	## (remainder 20_313)) = 130_149. The cell's fine thermal mass: air
	## 309_165, gravel (262_144 * 2_306_867 * 209_715 =
	## 126_821_233_565_368_320) >> 30 = 118_111_477, sand (524_288 *
	## 549_755_289_600) >> 30 = 268_435_200, together 386_855_842. The
	## eroded fine mass: (130_149 * (2_306_867 * 209_715 = 483_784_612_905)
	## = 62_964_083_584_972_845) >> 30 = 58_639_872 (remainder 464_566_317).
	## The share: 12_000_000 * 58_639_872 = 703_678_464_000_000, /
	## 386_855_842 = 1_818_968 (remainder 66_788_944). So the request
	## {POOL, gravel, KIND_SEDIMENT, 130_149, 1_818_968}; the pile keeps
	## gravel 262_144 - 130_149 = 131_995, its sand 524_288 untouched and
	## 12_000_000 - 1_818_968 = 10_181_032 of energy. Amount and energy are
	## conserved between the world and the request: the gravel before =
	## the gravel after + 130_149, the world's energy before = after +
	## 1_818_968.
	## Break: form the share after the amount left (over 328_215_970:
	## 2_143_949), by the coarse thermal masses (57_265 of 377_787:
	## 1_818_961), by the powder amounts (1_985_916) or by all amounts
	## (851_106); or erode the cell's last or densest powder portion (the
	## sand: v_crit 64_210, 110_873 eroded).
	var p := L.props()
	var w := _world()
	var b := _bridge(w, p)
	w.add_portion(PILE, H.GRAVEL, ONE / 4, POWDER)
	w.add_portion(PILE, H.SAND, ONE / 2, POWDER)
	w.settled[PILE] = 1
	w.energy[PILE] = 12_000_000
	_pool(w, p, POOL, H.WATER, ONE)
	_vel(b, POOL, 0, -200_000)
	var gravel_before := H.total_amount(w, H.GRAVEL)
	var energy_before := H.total_energy(w)
	var fine_before := w.thermal_mass_fine(PILE, p)
	var v_crit := HandoffPass.critical_speed(p.density_q[H.GRAVEL], w.liquid_density(POOL, p))
	var sleep := _run(w, p, b)
	var pile: Array[int] = [H.AIR, ONE, GAS, H.GRAVEL, 131_995, POWDER, H.SAND, 524_288, POWDER]
	var request: Array[int] = [POOL, H.GRAVEL, SEDIMENT, 130_149, 1_818_968]
	var ok := (p.density_q[H.GRAVEL] == 2_306_867 and v_crit == 57_431 and fine_before == 386_855_842
		and _requests(w) == request and _slots(w, PILE) == pile and w.energy[PILE] == 10_181_032
		and gravel_before == 262_144 and H.total_amount(w, H.GRAVEL) + 130_149 == gravel_before
		and H.total_amount(w, H.SAND) == 524_288
		and H.total_energy(w) + 1_818_968 == energy_before and sleep.changed == PackedInt32Array([1]))
	var msg := ("expected v_crit 57_431 over the fine mass 386_855_842, the request [52, 7, 2, 130_149, 1_818_968] and the pile "
		+ "[1:ONE/2 7:131995/1 2:524288/1] e 10181032; got v_crit %d, fine %d, requests %s, pile %s, gravel %d of %d, energy %d "
		+ "of %d") % [
			v_crit, fine_before, str(_requests(w)), _slots_text(w, PILE), H.total_amount(w, H.GRAVEL), gravel_before,
			H.total_energy(w), energy_before]
	return H.result("handoff_erosion_energy_share", ok, msg)


static func _test_erosion_capped_by_amount() -> Dictionary:
	## A portion under the rate's figure erodes whole and its slot is
	## compacted away. (a) PILE holds air ONE gas, sand 20_000 powder (slot
	## 1) and gravel ONE / 2 = 524_288 powder at ambient, settled; POOL
	## holds water ONE at the readback velocity (130_000, 0), where the
	## rate's figure for sand is 53_718 (handoff_erosion_quanta): eroded =
	## min(20_000, 53_718) = 20_000, all of the sand. The cell at ambient:
	## thermal masses 301 (air), (mass_of(20_000, sand) = 50_000) * 209_715
	## = 10_485_750_000, >> 20 = 9_999, and (mass_of(524_288, gravel) =
	## 1_153_433) * 209_715 = 241_892_201_595, >> 20 = 230_686, together
	## 240_986; energy (240_986 * 19_202_048 = 4_627_424_739_328) >> 22 =
	## 1_103_264. Fine masses: 309_165, (20_000 * 549_755_289_600 =
	## 10_995_105_792_000_000) >> 30 = 10_239_990 and (524_288 *
	## 483_784_612_905 = 253_642_467_130_736_640) >> 30 = 236_222_955,
	## together 246_772_110. The share: 1_103_264 * 10_239_990 =
	## 11_297_412_327_360, / 246_772_110 = 45_780 (remainder 185_131_560).
	## So the request {POOL, sand, KIND_SEDIMENT, 20_000, 45_780}, and the
	## pile is compacted to [air ONE gas, gravel 524_288 powder] with
	## 1_103_264 - 45_780 = 1_057_484 of energy. (b) PILE holds sand 20_000
	## powder alone (no air): thermal mass 9_999, energy (9_999 * 19_202_048
	## = 192_001_277_952) >> 22 = 45_776, fine mass 10_239_990. The eroded
	## fine mass is the cell's whole: energy_share gives the cell's whole
	## energy, the request {POOL, sand, KIND_SEDIMENT, 20_000, 45_776}, and
	## the cell is left empty: no slot, energy 0. The settled flag (R52):
	## (a) keeps it, the gravel being powder still in the cell; (b), left
	## without powder, has it cleared.
	## Break: erode the rate's figure whatever the portion holds (53_718 of
	## 20_000 leaves -33_718), leave the emptied slot uncompacted, or clear
	## the flag whenever the eroded portion empties ((a): 0).
	var p := L.props()
	var w := _world()
	var b := _bridge(w, p)
	w.add_portion(PILE, H.SAND, 20_000, POWDER)
	w.add_portion(PILE, H.GRAVEL, ONE / 2, POWDER)
	w.settled[PILE] = 1
	w.set_ambient(PILE, p)
	_pool(w, p, POOL, H.WATER, ONE)
	_vel(b, POOL, 130_000, 0)
	var a_energy := w.energy[PILE]
	var a_fine := w.thermal_mass_fine(PILE, p)
	var sleep := _run(w, p, b)
	var a_pile: Array[int] = [H.AIR, ONE, GAS, H.GRAVEL, 524_288, POWDER]
	var a_request: Array[int] = [POOL, H.SAND, SEDIMENT, 20_000, 45_780]
	var a_ok := (a_energy == 1_103_264 and a_fine == 246_772_110 and _requests(w) == a_request
		and _slots(w, PILE) == a_pile and w.count[PILE] == 2 and w.energy[PILE] == 1_057_484
		and w.settled[PILE] == 1 and sleep.changed == PackedInt32Array([1]))
	var v := _world()
	var bridge_v := _bridge(v, p)
	_pool(v, p, POOL, H.WATER, ONE)
	v.amount[PILE * CellWorld.SLOTS] = 0
	v.compact(PILE)
	v.add_portion(PILE, H.SAND, 20_000, POWDER)
	v.settled[PILE] = 1
	v.set_ambient(PILE, p)
	_vel(bridge_v, POOL, 130_000, 0)
	var b_energy := v.energy[PILE]
	var sleep_v := _run(v, p, bridge_v)
	var b_request: Array[int] = [POOL, H.SAND, SEDIMENT, 20_000, 45_776]
	var b_ok := (b_energy == 45_776 and _requests(v) == b_request and v.count[PILE] == 0 and v.energy[PILE] == 0
		and v.settled[PILE] == 0 and sleep_v.changed == PackedInt32Array([1]))
	var ok := a_ok and b_ok
	var msg := ("expected (a) the request [52, 2, 2, 20_000, 45_780] and the pile [1:ONE/2 7:524288/1] e 1057484 (from 1_103_264 over "
		+ "the fine mass 246_772_110) still settled, (b) the request [52, 2, 2, 20_000, 45_776] and an empty cell at energy 0 "
		+ "(from 45_776) with its settled flag cleared; got (a) %s, %s settled %d (from %d over %d), (b) %s, %s count %d "
		+ "settled %d (from %d)") % [
			str(_requests(w)), _slots_text(w, PILE), w.settled[PILE], a_energy, a_fine, str(_requests(v)), _slots_text(v, PILE),
			v.count[PILE], v.settled[PILE], b_energy]
	return H.result("handoff_erosion_capped_by_amount", ok, msg)


static func _test_erosion_emptied_cell_clears_flag() -> Dictionary:
	## R52: erosion clears the settled flag of a cell it leaves without
	## powder (world.powder_amount(cell) == 0 after the amount leaves) and
	## of no other; that is the pass's one write of the flag, which is the
	## powder pass's otherwise (the world's state hash folds the flag and
	## copy_from carries it, so a flag left on an emptied cell is state).
	## A settled cell without a powder portion erodes nothing. (a) A 4x4
	## world without walls, air ONE in every cell. Cell (1, 1) = 5 holds
	## air and sand 20_000 powder, settled, at ambient: thermal masses 301
	## + 9_999 = 10_300, energy (10_300 * 19_202_048 = 197_781_094_400) >>
	## 22 = 47_154; fine masses 309_165 + 10_239_990 = 10_549_155. Its
	## right neighbour (2, 1) = 6 holds water ONE at (130_000, 0), where
	## the rate's figure for sand is 53_718 (handoff_erosion_quanta). Run
	## 1: eroded = min(20_000, 53_718) = 20_000, all of the sand, with the
	## share 47_154 * 10_239_990 = 482_856_488_460, / 10_549_155 = 45_772
	## (remainder 565_800): the request {6, sand, KIND_SEDIMENT, 20_000,
	## 45_772}, and cell 5 is left [air ONE gas] with 47_154 - 45_772 =
	## 1_382 of energy and its flag cleared. (b) Partly eroded: the pile of
	## sand ONE beside water ONE at (130_000, 0) loses 53_718, keeps
	## 994_858 and its flag, which the next tick's erosion reads. (c) A
	## second powder portion left: the cell of
	## handoff_erosion_capped_by_amount (a), [air ONE gas, sand 20_000
	## powder, gravel ONE / 2 powder]: the sand erodes whole with 45_780,
	## the gravel stays (powder_amount 524_288, energy 1_057_484) and so
	## does the flag. (d) Run 2 over (a)'s world, the requests cleared as
	## the tick's begin does and cell 5's flag set again by hand, so that
	## what stops the erosion is the missing powder portion and not the
	## flag: the cell is settled, beside the same fast water, and holds no
	## powder portion: no request, no edit, no mark, the world as it was
	## (the flag included: the pass clears it only where it eroded). The
	## world's last cell (3, 3) = 15 is filled for the test, unsettled, its
	## sixth slot sand ONE / 4 powder: that is the world's last slot, the
	## one a slot index of -1 reads, so a pass that went on without a
	## powder portion would erode that sand into cell 6 with what is left
	## of cell 5's energy.
	## Break: leave the emptied cell's flag (the superseded R41), clear it
	## whenever a cell erodes ((b): 0), clear it when the eroded portion
	## empties whatever else the cell holds ((c): 0), or drop the return
	## for a cell without a powder portion.
	var p := L.props()
	var w := _bare(4, 4)
	var b := _bridge(w, p)
	_pile(w, p, 5, H.SAND, 20_000)
	_pool(w, p, 6, H.WATER, ONE)
	_vel(b, 6, 130_000, 0)
	w.add_portion(15, H.STEAM, ONE / 16, GAS)
	w.add_portion(15, H.WATER, ONE / 16, LIQUID)
	w.add_portion(15, H.ASH, ONE / 8, POWDER)
	w.add_portion(15, H.GRAVEL, ONE / 8, POWDER)
	w.add_portion(15, H.SAND, ONE / 4, POWDER)
	w.set_ambient(15, p)
	var last: Array[int] = [H.AIR, ONE, GAS, H.STEAM, 65_536, GAS, H.WATER, 65_536, LIQUID, H.ASH, 131_072, POWDER,
		H.GRAVEL, 131_072, POWDER, H.SAND, 262_144, POWDER]
	var last_energy := w.energy[15]
	var before := w.energy[5]
	var guards := (_slots(w, 15) == last and w.count[15] == CellWorld.SLOTS and w.settled[15] == 0 and w.settled[5] == 1
		and w.substance[w.substance.size() - 1] == H.SAND and w.amount[w.amount.size() - 1] == 262_144)
	var sleep := _run(w, p, b)
	var request: Array[int] = [6, H.SAND, SEDIMENT, 20_000, 45_772]
	var air: Array[int] = [H.AIR, ONE, GAS]
	var first := (before == 47_154 and _requests(w) == request and _slots(w, 5) == air and w.energy[5] == 1_382
		and w.settled[5] == 0 and sleep.changed == PackedInt32Array([1]))
	var first_text := "%s, %s settled %d (from %d), marks %s" % [
		str(_requests(w)), _slots_text(w, 5), w.settled[5], before, str(sleep.changed)]
	var part := _beside(p, H.SAND, H.WATER)
	var part_got := _eroded_at(part, p, 130_000, 0)
	var part_want: Array[int] = [994_858, 2_278_666, 1, 1, POOL, H.SAND, SEDIMENT, 53_718, 122_963]
	var part_ok := part_got == part_want and part.settled[PILE] == 1
	var two := _world()
	two.add_portion(PILE, H.SAND, 20_000, POWDER)
	two.add_portion(PILE, H.GRAVEL, ONE / 2, POWDER)
	two.settled[PILE] = 1
	two.set_ambient(PILE, p)
	_pool(two, p, POOL, H.WATER, ONE)
	var two_got := _eroded_at(two, p, 130_000, 0)
	var two_want: Array[int] = [524_288, 1_057_484, 1, 1, POOL, H.SAND, SEDIMENT, 20_000, 45_780]
	var two_ok := two_got == two_want and two.settled[PILE] == 1
	w.spawn_requests.clear()
	w.settled[5] = 1
	var hash_before := w.state_hash()
	var sleep_2 := _run(w, p, b)
	var second := (w.spawn_requests.is_empty() and b.edits.size() == 0 and w.state_hash() == hash_before
		and _slots(w, 5) == air and w.energy[5] == 1_382 and w.settled[5] == 1 and _slots(w, 15) == last
		and w.energy[15] == last_energy and sleep_2.changed == PackedInt32Array([0]))
	var ok := guards and first and part_ok and two_ok and second
	var msg := ("expected (a) the request [6, 2, 2, 20_000, 45_772] and cell 5 left [1:ONE/2] e 1382 (from 47_154) with its settled "
		+ "flag cleared, (b) %s and the flag 1, (c) %s and the flag 1, (d) nothing from the cell without powder, its flag set "
		+ "by hand: no request, no edit, no mark, cell 15 as it was with sand 262_144 in the world's last slot; got guards %s, "
		+ "(a) %s, (b) %s settled %d, (c) %s settled %d, (d) requests %s, edits %d, %s settled %d, cell 15 %s, marks %s") % [
			str(part_want), str(two_want), str(guards), first_text, str(part_got), part.settled[PILE], str(two_got),
			two.settled[PILE], str(_requests(w)), b.edits.size(), _slots_text(w, 5), w.settled[5], _slots_text(w, 15),
			str(sleep_2.changed)]
	return H.result("handoff_erosion_emptied_cell_clears_flag", ok, msg)


static func _test_erosion_skips_dissolved_and_empty() -> Dictionary:
	## R54 as amended by R58: erosion walks the cell's powder portions as
	## the powder pass reads one, CellWorld.is_powder (OWNER_POWDER, taking
	## room (solvent -1) and holding an amount), and erodes the first of
	## them a neighbour entrains a positive amount of. PILE holds, settled
	## and at ambient: air ONE gas (slot 0), water ONE / 8 = 131_072 liquid
	## (slot 1), ash ONE / 16 = 65_536 powder-owned and dissolved in the
	## water (slot 2, solvent 1), a gravel powder slot emptied by hand
	## (slot 3, amount 0; the cell is not compacted) and sand ONE / 2 =
	## 524_288 powder (slot 4). OVER, the cell above it, holds water ONE at
	## the readback velocity (130_000, 0): the rate law reads it there as
	## on any side, and it is the one place from which the dissolved ash
	## would be lifted if the walk took it for a powder portion (R62;
	## before that ruling the water lay beside the pile, in POOL, with the
	## same figures). The first powder portion is the sand, the
	## water above it offers it 53_718, and that erodes
	## (handoff_erosion_quanta: v_crit 64_210). The cell: thermal masses
	## 301, 131_072 (water: (131_072 * 1_048_576) >> 20), 6_553 (ash:
	## mass_of(65_536, ash) = 32_768; 32_768 * 209_715 = 6_871_941_120, >>
	## 20), 0 and 262_143 (sand: mass_of(524_288, sand) = 1_310_720;
	## 1_310_720 * 209_715 = 274_877_644_800, >> 20), together 400_069;
	## energy (400_069 * 19_202_048 = 7_682_144_141_312) >> 22 = 1_831_565.
	## Fine masses: 309_165, (131_072 * 2^40) >> 30 = 134_217_728, (65_536
	## * 109_951_057_920 = 7_205_752_531_845_120) >> 30 = 6_710_880, 0 and
	## (524_288 * 549_755_289_600) >> 30 = 268_435_200, together
	## 409_672_973. The eroded fine mass 27_503_589; the share 1_831_565 *
	## 27_503_589 = 50_374_610_986_785, / 409_672_973 = 122_962 (remainder
	## 402_880_759). The request {OVER, sand, KIND_SEDIMENT, 53_718,
	## 122_962}; the cell keeps sand 524_288 - 53_718 = 470_570 and
	## 1_831_565 - 122_962 = 1_708_603 of energy, its flag (powder is
	## left), the dissolved ash with its solvent link and the empty slot.
	## Break: read the portion by its owner alone, or without the solvent
	## (the dissolved ash, slot 2, is then the first: no denser than the
	## water above it, it is lifted whole, 65_536 with 1_831_565 *
	## 6_710_880 = 12_291_412_927_200, / 409_672_973 = 30_002). Since R58
	## the amount clause decides nothing in this walk: an empty slot is
	## offered min(0, ...) = 0 and the walk passes it.
	var p := L.props()
	var w := _world()
	var b := _bridge(w, p)
	var base := PILE * CellWorld.SLOTS
	w.add_portion(PILE, H.WATER, ONE / 8, LIQUID)
	w.add_portion(PILE, H.ASH, ONE / 16, POWDER, 1)
	w.add_portion(PILE, H.GRAVEL, ONE / 8, POWDER)
	w.add_portion(PILE, H.SAND, ONE / 2, POWDER)
	w.amount[base + 3] = 0
	w.settled[PILE] = 1
	w.set_ambient(PILE, p)
	_pool(w, p, OVER, H.WATER, ONE)
	_vel(b, OVER, 130_000, 0)
	var before: Array[int] = [H.AIR, ONE, GAS, H.WATER, 131_072, LIQUID, H.ASH, 65_536, POWDER, H.GRAVEL, 0, POWDER,
		H.SAND, 524_288, POWDER]
	var energy_before := w.energy[PILE]
	var fine_before := w.thermal_mass_fine(PILE, p)
	var guards := (_slots(w, PILE) == before and w.solvent[base + 2] == 1 and w.solvent[base + 4] == -1
		and energy_before == 1_831_565 and fine_before == 409_672_973)
	var sleep := _run(w, p, b)
	var after: Array[int] = [H.AIR, ONE, GAS, H.WATER, 131_072, LIQUID, H.ASH, 65_536, POWDER, H.GRAVEL, 0, POWDER,
		H.SAND, 470_570, POWDER]
	var request: Array[int] = [OVER, H.SAND, SEDIMENT, 53_718, 122_962]
	var ok := (guards and _requests(w) == request and _slots(w, PILE) == after and w.solvent[base + 2] == 1
		and w.energy[PILE] == 1_708_603 and w.settled[PILE] == 1 and b.edits.size() == 0
		and sleep.changed == PackedInt32Array([1]))
	var msg := ("expected the sand of slot 4 eroded past the dissolved ash and the empty gravel slot: the request [43, 2, 2, 53_718, "
		+ "122_962] and the cell [1:ONE/2 4:131072/3 3:65536/1 7:0/1 2:470570/1] e 1708603 (from 1_831_565 over the fine mass "
		+ "409_672_973), still settled; got guards %s, requests %s, %s (from %d over %d), the ash's solvent %d, settled %d, "
		+ "marks %s") % [
			str(guards), str(_requests(w)), _slots_text(w, PILE), energy_before, fine_before, w.solvent[base + 2],
			w.settled[PILE], str(sleep.changed)]
	return H.result("handoff_erosion_skips_dissolved_and_empty", ok, msg)


static func _test_erosion_first_portion_with_offer() -> Dictionary:
	## R58 (amends R54): erosion's portion is the first powder portion in
	## slot order of which a neighbour entrains a positive amount, one
	## portion per cell per tick. PILE holds air ONE and two powders,
	## settled and at ambient; OVER, the cell above it, holds water ONE (a
	## liquid lifts a light powder only from above, R62, and the rate law
	## reads it there as on any side; before R62 the water lay beside the
	## pile, in POOL, with the same figures); each row is the request, -1,
	## the pile cell's slots, -1, its energy and its settled flag. (a) Sand
	## ONE / 2 before ash ONE / 2, the water at rest: the sand, denser than
	## the water, is offered nothing under its threshold (v_crit 64_210),
	## and the walk goes on to the ash, which the water lifts: spare 2^40,
	## / 2^19 = 2^21, over the portion's 524_288. The
	## cell: thermal masses 301, 262_143 (sand: mass_of(524_288, sand) =
	## 1_310_720; 1_310_720 * 209_715 = 274_877_644_800, >> 20) and 52_428
	## (ash: mass_of(524_288, ash) = 262_144; 262_144 * 209_715 =
	## 54_975_528_960, >> 20), together 314_872; energy (314_872 *
	## 19_202_048 = 6_046_187_257_856) >> 22 = 1_441_523; fine masses
	## 309_165, (524_288 * 549_755_289_600) >> 30 = 268_435_200 and
	## (524_288 * 109_951_057_920) >> 30 = 53_687_040, together
	## 322_431_405. The ash leaves with 1_441_523 * 53_687_040 =
	## 77_391_102_961_920, / 322_431_405 = 240_023 (remainder 149_839_605);
	## the cell is compacted to [air, sand 524_288] with 1_201_500 and
	## keeps its flag (the sand is powder). (b) Ash before sand: the ash is
	## the first portion, the same request and the same cell. (c) One
	## portion per cell per tick: ash ONE / 2 before silt ONE / 4
	## (_boundary_props: of water's density, so the water would lift it as
	## well): only the ash leaves. Thermal masses 301, 52_428 and
	## (mass_of(262_144, silt) = 262_144) * 209_715 = 54_975_528_960, >> 20
	## = 52_428, together 105_157; energy (105_157 * 19_202_048 =
	## 2_019_229_761_536) >> 22 = 481_421; fine masses 309_165, 53_687_040
	## and (262_144 * 219_902_115_840) >> 30 = 53_687_040, together
	## 107_683_245; the share 481_421 * 53_687_040 = 25_846_068_483_840, /
	## 107_683_245 = 240_019 (remainder 43_702_185); the cell keeps [air,
	## silt 262_144] with 241_402. (d) The first portion with a positive
	## offer, not the largest offer: sand before ash with the water at
	## 130_000: the sand is offered 53_718 (handoff_erosion_quanta) and
	## leaves with its fine mass 27_503_589: 1_441_523 * 27_503_589 =
	## 39_647_056_126_047, / 322_431_405 = 122_962 (remainder 245_704_437);
	## the cell keeps sand 470_570, the ash and 1_318_561.
	## Break: judge the first powder portion alone (R54 as it stood: in (a)
	## the sand is offered nothing and the ash stays); go on after an
	## erosion ((c): the silt leaves as well, a second request); take the
	## portion with the largest offer ((d): the ash, 524_288).
	var p := _boundary_props()
	var half := ONE / 2
	var floated: Array[int] = [OVER, H.ASH, SEDIMENT, 524_288, 240_023, -1, H.AIR, ONE, GAS, H.SAND, 524_288, POWDER,
		-1, 1_201_500, 1]
	var one_want: Array[int] = [OVER, H.ASH, SEDIMENT, 524_288, 240_019, -1, H.AIR, ONE, GAS, SILT, 262_144, POWDER,
		-1, 241_402, 1]
	var fast_want: Array[int] = [OVER, H.SAND, SEDIMENT, 53_718, 122_962, -1, H.AIR, ONE, GAS, H.SAND, 470_570, POWDER,
		H.ASH, 524_288, POWDER, -1, 1_318_561, 1]
	var sand_first := _walked(p, [H.AIR, ONE, GAS, H.SAND, half, POWDER, H.ASH, half, POWDER], 0)
	var ash_first := _walked(p, [H.AIR, ONE, GAS, H.ASH, half, POWDER, H.SAND, half, POWDER], 0)
	var one := _walked(p, [H.AIR, ONE, GAS, H.ASH, half, POWDER, SILT, ONE / 4, POWDER], 0)
	var fast := _walked(p, [H.AIR, ONE, GAS, H.SAND, half, POWDER, H.ASH, half, POWDER], 130_000)
	var ok := sand_first == floated and ash_first == floated and one == one_want and fast == fast_want
	var msg := ("expected [the request, -1, the pile's slots, -1, its energy, its flag] as %s for sand before ash and "
		+ "for ash before sand under still water, %s for ash before silt, %s for sand before ash at 130_000; got %s, "
		+ "%s, %s, %s") % [
			str(floated), str(one_want), str(fast_want), str(sand_first), str(ash_first), str(one), str(fast)]
	return H.result("handoff_erosion_first_portion_with_offer", ok, msg)


static func _test_erosion_fastest_neighbour_and_tie() -> Dictionary:
	## R37's cases under R59: each of the 4-neighbours that count (R57)
	## makes its offer by its own speed and its own liquid_density, and the
	## request goes to the neighbour offering the most, the first in the
	## order right, down, left, up on a tie. The settled sand pile in cell
	## (3, 5) = 43 of the ring world (right 44, down 51, left 42, up 35),
	## each row the request [cell, sand, 2, amount, energy] and the pile's
	## sand and energy left. A ninth substance, oil, a liquid authored at
	## 800_000 ppm of density: density_q = 800_000 * 2^20 / 10^6 floored =
	## 838_860. (a) Water ONE on the right at 100_000 and oil ONE / 2 on
	## the left at 300_000. The right offers 52_428 * (100_000 - 64_210 =
	## 35_790) = 1_876_398_120, / 64_210 = 29_222 (remainder 53_500). The
	## left offers by rho_l = 838_860 (the oil's, whatever its fill):
	## v_crit = isqrt(2_748_695_184 * (2_621_440 - 838_860 = 1_782_580) /
	## 838_860 = 5_840_985_457) = 76_426 (handoff_critical_speed); 52_428 *
	## (300_000 - 76_426 = 223_574) = 11_721_537_672, / 76_426 = 153_371
	## (remainder 5_626), the larger offer, so the left takes it; fine mass
	## (153_371 * 549_755_289_600 = 84_316_518_521_241_600) >> 30 =
	## 78_525_877; energy 2_401_629 * 78_525_877 = 188_590_023_453_633, /
	## 537_179_565 = 351_074 (remainder 244_850_823); the pile keeps
	## 895_205 and 2_050_555. (b) The same two neighbours at the equal
	## speed 200_000: the right offers, by the water's density (v_crit
	## 64_210), 52_428 * (200_000 - 64_210 = 135_790) = 7_119_198_120, /
	## 64_210 = 110_873 (remainder 42_790), the left 52_428 * (200_000 -
	## 76_426 = 123_574) = 6_478_737_672, / 76_426 = 84_771 (remainder
	## 29_226): the right takes it; fine mass (110_873 * 549_755_289_600 =
	## 60_953_018_223_820_800) >> 30 = 56_766_921; energy 2_401_629 *
	## 56_766_921 = 136_333_083_714_309, / 537_179_565 = 253_794 (remainder
	## 133_194_699); the pile keeps 937_703 and 2_147_835. (c) The tie,
	## water ONE at 200_000 in every neighbour of a set, each offering
	## 110_873: {right, down, left, up} gives cell 44, {down, left, up}
	## cell 51, {left, up} cell 42, {up} cell 35, each with (b)'s figures.
	## Break: take >= in the scan for the largest offer (the last neighbour
	## making it: in (c) cell 35 for every set), take the first counting
	## neighbour whatever its offer (in (a) the right with 29_222), read a
	## neighbour's speed against another neighbour's density (in (a)
	## 300_000 over the water's v_crit 64_210: 52_428 * 235_790 / 64_210 =
	## 192_524), or scan in another order. The larger speed with the
	## smaller offer is handoff_erosion_taker_by_offer's (e).
	var p := L.props()
	var oil := p.add_ppm("Oil", SubstanceDef.Phase.LIQUID, 800_000, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	var faster := _around(p, [44, 42], [H.WATER, oil], [ONE, ONE / 2], [100_000, 300_000])
	var tie := _around(p, [44, 42], [H.WATER, oil], [ONE, ONE / 2], [200_000, 200_000])
	var faster_want: Array[int] = [42, H.SAND, SEDIMENT, 153_371, 351_074, 895_205, 2_050_555]
	var tie_want: Array[int] = [44, H.SAND, SEDIMENT, 110_873, 253_794, 937_703, 2_147_835]
	var sets: Array = [[44, 51, 42, 35], [51, 42, 35], [42, 35], [35]]
	var takers: Array[int] = []
	var order_ok := true
	for cells: Array in sets:
		var typed: Array[int] = []
		var subs: Array[int] = []
		var amounts: Array[int] = []
		var speeds: Array[int] = []
		for c: int in cells:
			typed.append(c)
			subs.append(H.WATER)
			amounts.append(ONE)
			speeds.append(200_000)
		var got := _around(p, typed, subs, amounts, speeds)
		var want: Array[int] = [typed[0], H.SAND, SEDIMENT, 110_873, 253_794, 937_703, 2_147_835]
		if got != want:
			order_ok = false
		takers.append(got[0] if got.size() == 7 else -1)
	var takers_want: Array[int] = [44, 51, 42, 35]
	var ok := (oil == 9 and p.density_q[oil] == 838_860 and faster == faster_want and tie == tie_want and order_ok
		and takers == takers_want)
	var msg := ("expected [cell, sand, 2, amount, energy, sand left, energy left] as %s for the faster left neighbour (oil, "
		+ "density_q 838_860) and %s for the tie, and the takers [44, 51, 42, 35] for the sets from right, from down, from left "
		+ "and up alone; got substance %d of density_q %d, %s, %s, takers %s (rows as expected: %s)") % [
			str(faster_want), str(tie_want), oil, p.density_q[oil], str(faster), str(tie), str(takers), str(order_ok)]
	return H.result("handoff_erosion_fastest_neighbour_and_tie", ok, msg)


static func _test_erosion_taker_by_offer() -> Dictionary:
	## R59 with R62: each counting neighbour, in the order right, down,
	## left, up, makes the portion an offer by its own liquid: the rate law
	## at that neighbour's speed and threshold when the powder is denser
	## than that liquid, on any side; the draft's when it is not, from the
	## neighbour above alone (a liquid lifts a light powder only from above
	## it; beside or under the pile such a liquid offers nothing). The
	## portion goes to the neighbour offering the most, the first such in
	## the order. The settled pile in cell (3, 5) = 43 of the ring world
	## (right 44, down 51, left 42, up 35); each row is the request, then
	## the pile's powder left and its energy. (a) The lift comes from above
	## alone, whatever the others' spare and speed. The ash pile ONE; on
	## its right water ONE at 300_000 (a spare of 2^40, and fast), above it
	## water ONE / 4 at rest (spare 2^38): the right offers nothing, the
	## cell above 2^38 / 2^19 = 524_288, and takes it with 240_021
	## (handoff_erosion_light_offer), the pile keeping 524_288 and 241_405.
	## (b) The offers are each neighbour's own. The sand pile ONE; on its
	## right water ONE at 64_210, its threshold exactly (v_crit 64_210:
	## nothing erodes at it, handoff_erosion_speed_threshold), above it
	## mercury ONE at rest. Sand (2_621_440) is lighter than mercury
	## (14_155_776), whose spare is 2^20 * 14_155_776 = 14_843_406_974_976,
	## / 2_621_440 = 5_662_310, over the pile's ONE: the mercury lifts the
	## whole sand with 2_401_629 * 536_870_400 = 1_289_363_521_881_600, /
	## 537_179_565 = 2_400_246 (remainder 419_708_610), the cell left with
	## 1_383. Beside the pile the same mercury takes nothing, at rest or at
	## 300_000: the sand is light in it, so there is no rate to erode it by
	## (v_crit 0), and it lifts only from above; the pile keeps its ONE and
	## its 2_401_629. Water beside the pile erodes the sand by the rate law
	## alone: nothing at rest, 53_718 with 122_963 at 130_000
	## (handoff_erosion_quanta), the pile keeping 994_858 and 2_278_666.
	## (c) A tie goes to the first in the order, and the cell above is the
	## last of it. A sand pile of 20_000 with water ONE on its left at
	## 130_000 (min(20_000, 53_718)) and mercury ONE above at rest
	## (min(20_000, 5_662_310)): both offer the whole portion and the left
	## takes it. That pile: thermal masses 301 and (mass_of(20_000, sand) =
	## 50_000) * 209_715 = 10_485_750_000, >> 20 = 9_999, together 10_300,
	## energy (10_300 * 19_202_048 = 197_781_094_400) >> 22 = 47_154; fine
	## masses 309_165 and (20_000 * 549_755_289_600 =
	## 10_995_105_792_000_000) >> 30 = 10_239_990, together 10_549_155; the
	## share 47_154 * 10_239_990 = 482_856_488_460, / 10_549_155 = 45_772
	## (remainder 565_800), the cell left with 1_382. (d) One liquid below
	## the clamp: the rate law grows with the speed, so the faster
	## neighbour still takes the portion (R37's case). The sand pile with
	## water ONE on its right at 130_000 (53_718) and on its left at
	## 200_000 (110_873, handoff_erosion_fastest_neighbour_and_tie (b)):
	## the left takes 110_873 with 253_794, the pile keeping 937_703 and
	## 2_147_835. At the clamp the offers are equal and the first in the
	## order takes the portion, whatever the speeds: the pile of 20_000
	## with the same two neighbours is offered min(20_000, 53_718) and
	## min(20_000, 110_873), and the right takes it with (c)'s 45_772. (e)
	## Two liquids: the larger offer, not the larger speed. A ninth
	## substance, oil (800_000 ppm: density_q 838_860, v_crit 76_426 for
	## sand, handoff_erosion_fastest_neighbour_and_tie). The sand pile with
	## water ONE on its right at 200_000 (110_873) and oil ONE on its left
	## at 210_000: 52_428 * (210_000 - 76_426 = 133_574) = 7_003_017_672, /
	## 76_426 = 91_631 (remainder 26_866): the right takes 110_873 with
	## 253_794. (f) A powder light in the liquid above it and dense in a
	## fast liquid beside it goes to the larger offer. The sand pile ONE
	## with water ONE on its right at 200_000 (110_873) and mercury ONE
	## above at rest (the whole ONE): the mercury lifts it whole, (b)'s
	## request. With mercury ONE / 8 above carrying sand sediment 607_788:
	## M = 131_072 * 14_155_776 = 1_855_425_871_872, L = 607_788 *
	## 2_621_440 = 1_593_279_774_720, spare 262_146_097_152, / 2_621_440 =
	## 100_000 (remainder 2_097_152), under the water's 110_873: the water
	## on the right takes 110_873 with 253_794, (d)'s request from cell 44.
	## Break: let the fastest counting neighbour judge (the superseded R37:
	## in (a) the right at 300_000 offers nothing, in (b) the water at
	## 64_210 offers nothing, in (e) the oil takes 91_631, of fine mass
	## (91_631 * 549_755_289_600) >> 30 = 46_915_027, with 2_401_629 *
	## 46_915_027 / 537_179_565 = 209_748, and the clamp's row goes to the
	## left); take the first neighbour with a positive offer ((d): the
	## right with 53_718; (f): the water with 110_873 in both rows); take
	## >= in the scan for the largest offer ((c): the mercury above; the
	## clamp's row: the left); judge every neighbour by one density; let a
	## liquid lift from beside ((a): the water on the right takes the whole
	## ash; (b): the mercury beside the pile takes the whole sand).
	var p := L.props()
	var oil := p.add_ppm("Oil", SubstanceDef.Phase.LIQUID, 800_000, 1_000_000, 600_000, 1_000_000, Color.WHITE,
		1_000_000, 300_000)
	var lifted: Array[int] = [35, H.SAND, SEDIMENT, 1_048_576, 2_400_246, 0, 1_383]
	var whole: Array[int] = [1_048_576, 2_401_629]
	var cases: Array = [
		["(a) the lift from above against speed and spare beside", H.ASH, ONE,
			[[44, 300_000, H.WATER, ONE], [35, 0, H.WATER, ONE / 4]],
			[35, H.ASH, SEDIMENT, 524_288, 240_021, 524_288, 241_405]],
		["(b) water at its threshold beside against still mercury above", H.SAND, ONE,
			[[44, 64_210, H.WATER, ONE], [35, 0, H.MERCURY, ONE]], lifted],
		["(b) still mercury beside", H.SAND, ONE, [[42, 0, H.MERCURY, ONE]], whole],
		["(b) mercury beside at 300_000", H.SAND, ONE, [[42, 300_000, H.MERCURY, ONE]], whole],
		["(b) still water beside", H.SAND, ONE, [[44, 0, H.WATER, ONE]], whole],
		["(b) water beside at 130_000", H.SAND, ONE, [[44, 130_000, H.WATER, ONE]],
			[44, H.SAND, SEDIMENT, 53_718, 122_963, 994_858, 2_278_666]],
		["(c) the whole portion from the left and from above", H.SAND, 20_000,
			[[42, 130_000, H.WATER, ONE], [35, 0, H.MERCURY, ONE]],
			[42, H.SAND, SEDIMENT, 20_000, 45_772, 0, 1_382]],
		["(d) one liquid below the clamp", H.SAND, ONE,
			[[44, 130_000, H.WATER, ONE], [42, 200_000, H.WATER, ONE]],
			[42, H.SAND, SEDIMENT, 110_873, 253_794, 937_703, 2_147_835]],
		["(d) one liquid at the clamp", H.SAND, 20_000,
			[[44, 130_000, H.WATER, ONE], [42, 200_000, H.WATER, ONE]],
			[44, H.SAND, SEDIMENT, 20_000, 45_772, 0, 1_382]],
		["(e) the larger offer at the smaller speed", H.SAND, ONE,
			[[44, 200_000, H.WATER, ONE], [42, 210_000, oil, ONE]],
			[44, H.SAND, SEDIMENT, 110_873, 253_794, 937_703, 2_147_835]],
		["(f) the lift's whole against the rate's 110_873", H.SAND, ONE,
			[[44, 200_000, H.WATER, ONE], [35, 0, H.MERCURY, ONE]], lifted],
		["(f) the lift's 100_000 against the rate's 110_873", H.SAND, ONE,
			[[44, 200_000, H.WATER, ONE], [35, 0, H.MERCURY, ONE / 8, H.SAND, 607_788]],
			[44, H.SAND, SEDIMENT, 110_873, 253_794, 937_703, 2_147_835]],
	]
	var wrong := PackedStringArray()
	for row: Array in cases:
		var pile_sub: int = row[1]
		var pile_amount: int = row[2]
		var neighbours: Array = row[3]
		var want: Array[int] = []
		want.assign(row[4])
		var got := _taken(p, pile_sub, pile_amount, neighbours)
		if got != want:
			wrong.append("%s: expected %s, got %s" % [row[0], str(want), str(got)])
	var crit := HandoffPass.critical_speed(p.density_q[H.SAND], p.density_q[oil])
	var ok := oil == 9 and p.density_q[oil] == 838_860 and crit == 76_426 and wrong.is_empty()
	var msg := ("expected [the request, the pile's powder left, its energy] to show the portion going to the neighbour "
		+ "that offers the most, the first in the order on a tie, a light powder offered by the liquid above alone "
		+ "(oil 9 of density_q 838_860, v_crit 76_426); got substance %d of density_q %d, v_crit %d and the wrong "
		+ "rows: %s") % [oil, p.density_q[oil], crit, "; ".join(wrong)]
	return H.result("handoff_erosion_taker_by_offer", ok, msg)


static func _test_erosion_neighbours_in_bounds() -> Dictionary:
	## R37: the neighbours are taken in bounds only. Bare 4x4 worlds (no
	## wall, so the piles stand on the grid's edges), water ONE at the
	## readback speed 130_000 in one cell. (a) The pile at (3, 1) = 7, the
	## end of its row, and the water at (0, 2) = 8, the start of the next
	## row: cell 7 + 1 is not its right neighbour, nothing erodes. (b) The
	## pile at (0, 2) = 8 and the water at (3, 1) = 7: cell 8 - 1 is not
	## its left neighbour, nothing erodes. (c) Piles at (2, 0) = 2, in the
	## top row, and (0, 3) = 12, in the bottom row, and the water at (2, 3)
	## = 14 and at (0, 0) = 0, both at 130_000: cell 2 - 4 = -2 is no cell
	## (a negative index would wrap to the end of the arrays, slot for slot
	## onto cell 14) and cell 12 + 4 = 16 is past the grid (taken modulo
	## the grid it would be cell 0); neither pile has a liquid neighbour
	## (the water cells' own neighbours are 1, 4, 10, 13 and 15), nothing
	## erodes and the run completes. (d) The control: the pile at (2, 1) =
	## 6 and the water at (3, 1) = 7, its right neighbour: the request [7,
	## sand, 2, 53_718, 122_963] of handoff_erosion_quanta. (e) A cell off
	## the grid makes no offer. The pile at (2, 0) = 2 with water ONE at
	## 130_000 on its right, cell 3, water ONE at 400_000 in the grid's
	## last cell, (3, 3) = 15, and still water ONE in its first, (0, 0) =
	## 0, neither a neighbour of the pile. The pile has no cell above; the
	## index -1 that stands for it would wrap onto cell 15 slot for slot,
	## whose offer at that speed, 274_175
	## (handoff_erosion_needs_settled_and_liquid), beats cell 3's and has
	## no taker, and an index clamped to the grid would read cell 0 at the
	## gate. The request is the control's into cell 3.
	## Break: scan the neighbours without the row-end tests (cell + 1 past
	## the row's end, cell - 1 before its start), or wrap at the grid's
	## ends (cell - width + cell_count from the top row, cell + width -
	## cell_count from the bottom row). Cell + width read as it is past the
	## grid is an out-of-bounds read, a script error and no value; cell -
	## width as it is below 0 breaks nothing, the scan skipping every
	## negative index; let the gate count a neighbour off the grid, by its
	## wrapped index or by a clamped one ((e): the request names cell -1).
	var p := L.props()
	var a := _bare(4, 4)
	_pile(a, p, 7, H.SAND, ONE)
	_pool(a, p, 8, H.WATER, ONE)
	var bridge_a := _bridge(a, p)
	_vel(bridge_a, 8, 130_000, 0)
	_run(a, p, bridge_a)
	var b := _bare(4, 4)
	_pile(b, p, 8, H.SAND, ONE)
	_pool(b, p, 7, H.WATER, ONE)
	var bridge_b := _bridge(b, p)
	_vel(bridge_b, 7, 130_000, 0)
	_run(b, p, bridge_b)
	var c := _bare(4, 4)
	_pile(c, p, 2, H.SAND, ONE)
	_pile(c, p, 12, H.SAND, ONE)
	_pool(c, p, 14, H.WATER, ONE)
	_pool(c, p, 0, H.WATER, ONE)
	var bridge_c := _bridge(c, p)
	_vel(bridge_c, 14, 130_000, 0)
	_vel(bridge_c, 0, 130_000, 0)
	_run(c, p, bridge_c)
	var d := _bare(4, 4)
	_pile(d, p, 6, H.SAND, ONE)
	_pool(d, p, 7, H.WATER, ONE)
	var bridge_d := _bridge(d, p)
	_vel(bridge_d, 7, 130_000, 0)
	_run(d, p, bridge_d)
	var e := _bare(4, 4)
	_pile(e, p, 2, H.SAND, ONE)
	_pool(e, p, 3, H.WATER, ONE)
	_pool(e, p, 15, H.WATER, ONE)
	_pool(e, p, 0, H.WATER, ONE)
	var bridge_e := _bridge(e, p)
	_vel(bridge_e, 3, 130_000, 0)
	_vel(bridge_e, 15, 400_000, 0)
	_run(e, p, bridge_e)
	var control: Array[int] = [7, H.SAND, SEDIMENT, 53_718, 122_963]
	var beside: Array[int] = [3, H.SAND, SEDIMENT, 53_718, 122_963]
	var ok := (a.spawn_requests.is_empty() and a.powder_amount(7) == ONE
		and b.spawn_requests.is_empty() and b.powder_amount(8) == ONE
		and c.spawn_requests.is_empty() and c.powder_amount(2) == ONE and c.powder_amount(12) == ONE
		and _requests(d) == control and d.powder_amount(6) == 994_858
		and _requests(e) == beside and e.powder_amount(2) == 994_858)
	var msg := ("expected no request across a row's end (a), a row's start (b) or the grid's top and bottom (c), the "
		+ "control's request [7, 2, 2, 53_718, 122_963] and (e) [3, 2, 2, 53_718, 122_963] beside a far fast cell; got "
		+ "(a) %s, (b) %s, (c) %s, control %s, (e) %s") % [
			str(_requests(a)), str(_requests(b)), str(_requests(c)), str(_requests(d)), str(_requests(e))]
	return H.result("handoff_erosion_neighbours_in_bounds", ok, msg)


static func _test_erosion_needs_settled_and_liquid() -> Dictionary:
	## The conditions of an eroding cell, each beside its contrast; the
	## rows are [powder left, the pile's energy, the mark, the request
	## count, the request]. (a) The sand pile beside water ONE at 130_000
	## with its settled flag 0 (a pile that moved this tick): nothing; with
	## the flag 1 it loses 53_718 (handoff_erosion_quanta). (b) The
	## neighbour's liquid counts from LIQ_MIN_Q = 131_072 up: water 131_071
	## alone at the speed 400_000: nothing; water 131_072: rho_l is the
	## water's 1_048_576 at that fill as at any (R50 a), v_crit 64_210,
	## eroded = 52_428 * (400_000 - 64_210 = 335_790) = 17_604_798_120, /
	## 64_210 = 274_175 (remainder 21_370); fine mass (274_175 *
	## 549_755_289_600 = 150_729_156_526_080_000) >> 30 = 140_377_466;
	## energy 2_401_629 * 140_377_466 = 337_134_593_292_114, / 537_179_565
	## = 627_601 (remainder 161_118_549); the pile keeps 774_401 and
	## 1_774_028. The lift has the same gate: the ash pile under water
	## 131_071 at rest (the water in OVER, the cell above it, R62) keeps
	## its ONE and its 481_426; under water
	## 131_072 the spare is 131_072 * 2^20 = 2^37, / 2^19 = 262_144,
	## leaving with 481_426 * 26_843_520 = 12_923_168_459_520, /
	## 107_683_245 = 120_010 (remainder 102_227_070), the pile keeping
	## 786_432 and 361_416. (c) R57: the amount that counts is the
	## carrier's, CellWorld.carrier_amount, over the liquid-phase portions
	## the density is read from, not liquid_amount, which sediment fills as
	## well. Each neighbour at 130_000, its portions liquid-owned and
	## alone. Sand sediment ONE (liquid_amount ONE, carrier 0): nothing.
	## Sand sediment ONE - 1 with one quantum of water (liquid_amount ONE,
	## carrier 1, liquid_density the water's): nothing, where R50 (d)
	## counted the cell and the pile lost 53_718. Sand sediment 917_504 =
	## ONE - LIQ_MIN_Q with water 131_071 (liquid_amount 1_048_575, carrier
	## LIQ_MIN_Q - 1): nothing. The same sediment with water 131_072
	## (liquid_amount ONE, carrier LIQ_MIN_Q): the cell counts and the pile
	## loses 53_718 as beside clear water.
	## Break: erode a cell whose settled flag is 0; count a neighbour with
	## any liquid (or from LIQ_MIN_Q + 1); gate the rate law alone (the ash
	## leaves under water 131_071: 131_071 * 2^20 / 2^19 = 262_142); count
	## a neighbour by its liquid_amount ((c): the pile loses 53_718 beside
	## one quantum of water and beside 131_071).
	var p := L.props()
	var moving := _beside(p, H.SAND, H.WATER)
	moving.settled[PILE] = 0
	var moving_got := _eroded_at(moving, p, 130_000, 0)
	var settled_got := _eroded_at(_beside(p, H.SAND, H.WATER), p, 130_000, 0)
	var thin := _beside(p, H.SAND, H.WATER, 131_071)
	var thin_liquid := thin.liquid_amount(POOL, p)
	var thin_got := _eroded_at(thin, p, 400_000, 0)
	var least := _beside(p, H.SAND, H.WATER, 131_072)
	var least_crit := HandoffPass.critical_speed(p.density_q[H.SAND], least.liquid_density(POOL, p))
	var least_got := _eroded_at(least, p, 400_000, 0)
	var light_thin := _eroded_at(_beside(p, H.ASH, H.WATER, 131_071, OVER), p, 0, 0, OVER)
	var light_least := _eroded_at(_beside(p, H.ASH, H.WATER, 131_072, OVER), p, 0, 0, OVER)
	var sand_nothing: Array[int] = [1_048_576, 2_401_629, 0, 0]
	var sand_settled: Array[int] = [994_858, 2_278_666, 1, 1, POOL, H.SAND, SEDIMENT, 53_718, 122_963]
	var sand_least: Array[int] = [774_401, 1_774_028, 1, 1, POOL, H.SAND, SEDIMENT, 274_175, 627_601]
	var ash_nothing: Array[int] = [1_048_576, 481_426, 0, 0]
	var ash_least: Array[int] = [786_432, 361_416, 1, 1, OVER, H.ASH, SEDIMENT, 262_144, 120_010]
	var carriers: Array = [
		["sediment alone", [H.SAND, ONE, LIQUID], sand_nothing],
		["sediment and one quantum of water", [H.SAND, ONE - 1, LIQUID, H.WATER, 1, LIQUID], sand_nothing],
		["sediment and water 131_071", [H.SAND, 917_504, LIQUID, H.WATER, 131_071, LIQUID], sand_nothing],
		["sediment and water 131_072", [H.SAND, 917_504, LIQUID, H.WATER, 131_072, LIQUID], sand_settled],
	]
	var sums: Array[int] = []
	var wrong := PackedStringArray()
	for row: Array in carriers:
		var w := _beside(p, H.SAND, H.WATER)
		_lay(w, p, POOL, row[1])
		sums.append_array([w.liquid_amount(POOL, p), w.carrier_amount(POOL, p), w.liquid_density(POOL, p)])
		var want: Array[int] = row[2]
		var got := _eroded_at(w, p, 130_000, 0)
		if got != want:
			wrong.append("%s: expected %s, got %s" % [row[0], str(want), str(got)])
	var sums_want: Array[int] = [1_048_576, 0, 0, 1_048_576, 1, 1_048_576, 1_048_575, 131_071, 1_048_576,
		1_048_576, 131_072, 1_048_576]
	var ok := (moving_got == sand_nothing and settled_got == sand_settled
		and CellWorld.LIQ_MIN_Q == 131_072 and thin_liquid == 131_071 and thin_got == sand_nothing
		and least_crit == 64_210 and least_got == sand_least
		and light_thin == ash_nothing and light_least == ash_least
		and sums == sums_want and wrong.is_empty())
	var msg := ("expected (a) unsettled %s, settled %s; (b) water 131_071 %s, water 131_072 (v_crit 64_210) %s, the "
		+ "ash pile %s and %s; (c) the neighbours' [liquid_amount, carrier_amount, liquid_density] %s and only the "
		+ "last counting; got (a) %s, %s; (b) %s, v_crit %d %s, the ash pile %s and %s; (c) %s and the wrong rows: "
		+ "%s") % [
			str(sand_nothing), str(sand_settled), str(sand_nothing), str(sand_least), str(ash_nothing), str(ash_least),
			str(sums_want), str(moving_got), str(settled_got), str(thin_got), least_crit, str(least_got),
			str(light_thin), str(light_least), str(sums), "; ".join(wrong)]
	return H.result("handoff_erosion_needs_settled_and_liquid", ok, msg)


static func _test_erosion_massless_liquid_never() -> Dictionary:
	## A liquid without density carries nothing and has no threshold: a
	## counting neighbour whose liquid_density is 0 offers nothing to any
	## powder, as a cell whose own liquid has none floats no sediment (the
	## rest rule: every grain rests there), so the rational of the critical
	## speed is never formed over a density of 0 and no spare is divided
	## for it. A ninth substance, a liquid authored at 0 ppm of density
	## (density_q 0), 131_072 of it alone in POOL: it counts by its amount
	## (carrier_amount 131_072 = LIQ_MIN_Q, R57) and its liquid_density is
	## 0 / 131_072 = 0. The sand pile beside it at the readback speed
	## 400_000: nothing erodes (the same state hash, no request, no mark).
	## Nor does the ash pile under it at rest (the massless liquid in OVER,
	## the cell above the pile, the one place a liquid lifts from, R62),
	## which keeps its ONE and its 481_426. Nor does a pile of a tenth
	## substance, fluff, a powder authored at 0 ppm (its cell holds the
	## air's energy alone: thermal masses 301 and 0, 1_378), under it: a
	## powder without density is no denser than that liquid, but a mass of
	## 0 carries none. Nor does the massless
	## liquid hide a slower neighbour whose liquid has a density: the pile
	## of cell (3, 5) = 43 with the massless liquid ONE on its right, cell
	## 44, at 300_000 and water ONE on its left, cell 42, at 130_000 gives
	## the request [42, sand, 2, 53_718, 122_963] (handoff_erosion_quanta).
	## The contrast: beside the same amount of water, 131_072, at 400_000
	## the pile loses 274_175 with the energy 627_601 (derived in
	## handoff_erosion_needs_settled_and_liquid (b)).
	## Break: let the massless neighbour make its offers (the rate law:
	## critical_speed's assertion on rho_l fails and, without it, the
	## rational divides by 0; the lift: the fluff, of density 0, is
	## lifted whole).
	var p := L.props()
	var void_sub := p.add_ppm("Void", SubstanceDef.Phase.LIQUID, 0, 1_000_000, 600_000, 1_000_000, Color.WHITE,
		1_000_000, 300_000)
	var fluff := p.add_ppm("Fluff", SubstanceDef.Phase.POWDER, 0, 200_000, 300_000, 10_000_000, Color.WHITE, 1_000_000)
	var w := _beside(p, H.SAND, void_sub, 131_072)
	var b := _bridge(w, p)
	_vel(b, POOL, 400_000, 0)
	var carrier := w.carrier_amount(POOL, p)
	var rho_l := w.liquid_density(POOL, p)
	var hash_before := w.state_hash()
	var sleep := _run(w, p, b)
	var ash_got := _eroded_at(_beside(p, H.ASH, void_sub, 131_072, OVER), p, 0, 0, OVER)
	var ash_want: Array[int] = [1_048_576, 481_426, 0, 0]
	var fluff_got := _eroded_at(_beside(p, fluff, void_sub, 131_072, OVER), p, 0, 0, OVER)
	var fluff_want: Array[int] = [1_048_576, 1_378, 0, 0]
	var hidden := _around(p, [44, 42], [void_sub, H.WATER], [ONE, ONE], [300_000, 130_000])
	var hidden_want: Array[int] = [42, H.SAND, SEDIMENT, 53_718, 122_963, 994_858, 2_278_666]
	var contrast := _eroded_at(_beside(p, H.SAND, H.WATER, 131_072), p, 400_000, 0)
	var eroded: Array[int] = [774_401, 1_774_028, 1, 1, POOL, H.SAND, SEDIMENT, 274_175, 627_601]
	var ok := (void_sub == 9 and p.density_q[void_sub] == 0 and fluff == 10 and p.density_q[fluff] == 0
		and carrier == 131_072 and rho_l == 0 and w.settled[PILE] == 1
		and w.state_hash() == hash_before and w.spawn_requests.is_empty() and sleep.changed == PackedInt32Array([0])
		and ash_got == ash_want and fluff_got == fluff_want and hidden == hidden_want and contrast == eroded)
	var msg := ("expected no erosion beside 131_072 of a liquid of density_q 0 (liquid_density 0) for sand at 400_000, "
		+ "no lift under it for ash %s and for a powder of density_q 0 %s, %s with water on the other side, and beside 131_072 of "
		+ "water %s; got substances %d (density_q %d) and %d (%d), carrier %d rho_l %d, requests %s, marks %s, ash %s, "
		+ "the massless powder %s, with the water %s, the contrast %s") % [
			str(ash_want), str(fluff_want), str(hidden_want), str(eroded), void_sub, p.density_q[void_sub], fluff,
			p.density_q[fluff], carrier, rho_l, str(_requests(w)), str(sleep.changed), str(ash_got), str(fluff_got),
			str(hidden), str(contrast)]
	return H.result("handoff_erosion_massless_liquid_never", ok, msg)


static func _test_erosion_diagonal_speed() -> Dictionary:
	## The neighbour's speed is the length of its velocity, v =
	## isqrt(vel_x^2 + vel_y^2). The sand pile beside water ONE at the
	## readback velocity (100_000, 70_000): 10_000_000_000 + 4_900_000_000 =
	## 14_900_000_000, and 122_065 squared is 14_899_864_225, 122_066
	## squared 14_900_108_356: v = 122_065. eroded = 52_428 * (122_065 -
	## 64_210 = 57_855) = 3_033_221_940, / 64_210 = 47_239 (remainder
	## 5_750); fine mass (47_239 * 549_755_289_600 =
	## 25_969_890_125_414_400) >> 30 = 24_186_344; energy 2_401_629 *
	## 24_186_344 = 58_086_625_154_376, / 537_179_565 = 108_132 (remainder
	## 324_431_796); the pile keeps 1_001_337 and 2_293_497. The velocity
	## (-70_000, -100_000) has the same length and gives the same row.
	## Break: take the larger axis for the speed (100_000: 52_428 * 35_790
	## / 64_210 = 29_222) or the axes' sum (170_000: 52_428 * 105_790 /
	## 64_210 = 86_378), or square a signed axis without its sign cancelling.
	var p := L.props()
	var got := _eroded_at(_beside(p, H.SAND, H.WATER), p, 100_000, 70_000)
	var mirrored := _eroded_at(_beside(p, H.SAND, H.WATER), p, -70_000, -100_000)
	var want: Array[int] = [1_001_337, 2_293_497, 1, 1, POOL, H.SAND, SEDIMENT, 47_239, 108_132]
	var ok := FixedMath.isqrt(14_900_000_000) == 122_065 and got == want and mirrored == want
	var msg := ("expected [sand left, energy, mark, requests, the request] as %s at (100_000, 70_000) and at (-70_000, -100_000); got "
		+ "%s and %s") % [
			str(want), str(got), str(mirrored)]
	return H.result("handoff_erosion_diagonal_speed", ok, msg)


static func _test_requests_sorted_and_marked() -> Dictionary:
	## The requests end in the canonical order and both cells of an erosion
	## are marked. A 32x16 ring world (4 by 2 chunks) with two settled sand
	## piles. The first, at (15, 7) = 7 * 32 + 15 = 239 (chunk 1), has
	## water ONE on its right, (16, 7) = 240 (chunk 2), at the speed
	## 130_000: the request [240, sand, 2, 53_718, 122_963]
	## (handoff_erosion_quanta). The second, at (4, 8) = 8 * 32 + 4 = 260
	## (chunk 4), has water ONE above it, (4, 7) = 7 * 32 + 4 = 228 (chunk
	## 0), at the speed 200_000: the request [228, sand, 2, 110_873,
	## 253_794] (handoff_erosion_fastest_neighbour_and_tie (b)). The walk
	## is in index order, so cell 239 erodes before cell 260 and the
	## requests are appended for cell 240, then cell 228; the run ends
	## with world.sort_spawn_requests (P3), by cell: 228 first. The marks:
	## chunks 0, 1, 2 and 4, the pile and the taker of each erosion.
	## Break: leave the requests in the walk's order (no sort at the end of
	## run), or mark the pile cell alone or the taker alone.
	var p := L.props()
	var w := _world(32, 16)
	var b := _bridge(w, p)
	var first := w.idx(15, 7)
	var first_pool := w.idx(16, 7)
	var second := w.idx(4, 8)
	var second_pool := w.idx(4, 7)
	_pile(w, p, first, H.SAND, ONE)
	_pool(w, p, first_pool, H.WATER, ONE)
	_vel(b, first_pool, 130_000, 0)
	_pile(w, p, second, H.SAND, ONE)
	_pool(w, p, second_pool, H.WATER, ONE)
	_vel(b, second_pool, 0, 200_000)
	var sleep := _run(w, p, b)
	var sorted: Array[int] = [228, H.SAND, SEDIMENT, 110_873, 253_794, 240, H.SAND, SEDIMENT, 53_718, 122_963]
	var ok := (first == 239 and first_pool == 240 and second == 260 and second_pool == 228
		and _requests(w) == sorted and w.powder_amount(first) == 994_858 and w.powder_amount(second) == 937_703
		and sleep.changed == PackedInt32Array([1, 1, 1, 0, 1, 0, 0, 0]))
	var msg := "expected the requests sorted by cell as %s and the chunks marked [1, 1, 1, 0, 1, 0, 0, 0]; got %s and %s" % [
		str(sorted), str(_requests(w)), str(sleep.changed)]
	return H.result("handoff_requests_sorted_and_marked", ok, msg)


static func _test_rest_before_erosion() -> Dictionary:
	## R39: one walk per rule, the rest walk first, so erosion judges a
	## cell as the rest left it. PILE = (3, 6), over the floor wall (3, 7)
	## = 59 and at rest, holds air ONE gas, sand 20_000 powder and sand ONE
	## / 4 = 262_144 liquid (sediment), settled as the powder pass left it,
	## at ambient: thermal masses 301, 9_999 (mass_of(20_000, sand) =
	## 50_000; 50_000 * 209_715 = 10_485_750_000, >> 20) and 131_071,
	## together 141_371; energy (141_371 * 19_202_048 = 2_714_612_727_808)
	## >> 22 = 647_214 (remainder 458_752). POOL = (4, 6) holds water ONE at
	## the readback velocity (130_000, 0). The rest walk: the sediment
	## merges into the cell's sand powder, [air ONE gas, sand 282_144
	## powder], with the remove [51, REMOVE, sand, 2, 262_144, 262_144];
	## the energy stays. The erosion walk then finds a first powder portion
	## of 282_144, over the rate's figure 53_718 (handoff_erosion_quanta),
	## so 53_718 erodes; the cell's fine mass is 309_165 + (282_144 *
	## 549_755_289_600 = 155_110_156_428_902_400) >> 30 = 144_457_590,
	## together 144_766_755; the eroded fine mass 27_503_589; the share
	## 647_214 * 27_503_589 = 17_800_707_851_046, / 144_766_755 = 122_961
	## (remainder 42_889_491). The request [52, sand, 2, 53_718, 122_961];
	## the pile keeps 282_144 - 53_718 = 228_426 and 647_214 - 122_961 =
	## 524_253.
	## Break: run the erosion walk before the rest walk (the first powder
	## portion is then the 20_000, eroded whole with the share 647_214 *
	## 10_239_990 / 144_766_755 = 45_780, and the rest leaves sand 262_144
	## powder), or run both rules cell by cell in one walk with the erosion
	## first.
	var p := L.props()
	var w := _world()
	var b := _bridge(w, p)
	w.add_portion(PILE, H.SAND, 20_000, POWDER)
	w.add_portion(PILE, H.SAND, ONE / 4, LIQUID)
	w.settled[PILE] = 1
	w.set_ambient(PILE, p)
	_pool(w, p, POOL, H.WATER, ONE)
	_vel(b, POOL, 130_000, 0)
	var energy_before := w.energy[PILE]
	var sleep := _run(w, p, b)
	var pile: Array[int] = [H.AIR, ONE, GAS, H.SAND, 228_426, POWDER]
	var remove: Array[int] = [PILE, REMOVE, H.SAND, SEDIMENT, 262_144, 262_144]
	var request: Array[int] = [POOL, H.SAND, SEDIMENT, 53_718, 122_961]
	var ok := (b.obstacle_mask[59] == 1 and energy_before == 647_214 and _slots(w, PILE) == pile
		and _edit_rows(b.edits) == remove and _requests(w) == request and w.energy[PILE] == 524_253
		and sleep.changed == PackedInt32Array([1]))
	var msg := ("expected the sediment rested and then 53_718 eroded from the merged portion: the pile [1:ONE/2 2:228426/1] e 524253 "
		+ "(from 647_214), the remove [51, 0, 2, 2, 262_144, 262_144], the request [52, 2, 2, 53_718, 122_961]; got %s (from "
		+ "%d), edits %s, requests %s") % [
			_slots_text(w, PILE), energy_before, str(_edit_rows(b.edits)), str(_requests(w))]
	return H.result("handoff_rest_before_erosion", ok, msg)


static func _test_rest_walk_completes_before_erosion() -> Dictionary:
	## R39 through the lift (R62): the rest walk runs before the erosion
	## walk, so the lift reads the liquid above a pile as the rest left it.
	## PILE = (3, 6) holds ash ONE settled powder beside its air (energy
	## 481_426: derived in handoff_erosion_lighter_powder_floats) and is an
	## obstacle in the bridge's mask, as the apply of the tick before
	## leaves a settled pile; the cell above it, OVER = (3, 5), holds water
	## ONE / 8 = 131_072 and ash ONE / 2 = 524_288 as sediment, both
	## liquid-owned, alone and at ambient: thermal masses 131_072 and
	## (mass_of(524_288, ash) = 262_144) * 209_715 = 54_975_528_960, >> 20
	## = 52_428, together 183_500, energy (183_500 * 19_202_048 =
	## 3_523_575_808_000) >> 22 = 840_085. Its carrier amount is LIQ_MIN_Q,
	## so it counts for erosion (R57), and its water, of mass 131_072 *
	## 2^20 = 2^37, lies under a sediment of 524_288 * 2^19 = 2^38: the
	## cell is over its draft and has no spare for the pile (R56). (a) OVER
	## at the readback velocity (5_239, 0), under the rest bound 5_240: the
	## rest walk moves its ash, more than the water carries, whole to
	## OWNER_POWDER in its slot with the remove [43, REMOVE, ash, 2,
	## 524_288, 524_288], the energy staying; the water then carries
	## nothing, and the erosion walk finds its whole draft spare over the
	## pile: 2^37 / 2^19 = 262_144 of the pile's ash is lifted into the
	## request [43, ash, 2, 262_144, 120_010] (481_426 * 26_843_520 =
	## 12_923_168_459_520, / 107_683_245 = 120_010, remainder 102_227_070),
	## the pile keeping 786_432, 361_416 and its flag. (b) The contrast,
	## OVER at (5_240, 0), at the bound: no rest, the sediment stays the
	## water's load, the spare is 0 and nothing is lifted: no request, no
	## edit, no mark, both cells as they were. Before R62 the over-draft
	## liquid lay beside the pile, in the next cell of the walks, and this
	## test told one walk per rule from one walk that rests and then erodes
	## cell by cell. A liquid lifts only from above now, and the cell above
	## is an earlier cell of either walk, so no state tells those two
	## orders apart any more: what the test pins is that the lift reads the
	## cell above after its rest.
	## Break: run the erosion walk before the rest walk ((a): the pile
	## finds no spare and requests nothing, and OVER's ash rests after it).
	var p := L.props()
	var a := _world()
	var bridge_a := _bridge(a, p)
	bridge_a.obstacle_mask[PILE] = 1
	_pile(a, p, PILE, H.ASH, ONE)
	_pool(a, p, OVER, H.WATER, ONE / 8)
	_sediment(a, p, OVER, H.ASH, ONE / 2)
	_vel(bridge_a, OVER, REST - 1, 0)
	var carrier_before := a.carrier_amount(OVER, p)
	var mass_before := a.carrier_mass(OVER, p)
	var pool_energy := a.energy[OVER]
	var sleep_a := _run(a, p, bridge_a)
	var b := _world()
	var bridge_b := _bridge(b, p)
	bridge_b.obstacle_mask[PILE] = 1
	_pile(b, p, PILE, H.ASH, ONE)
	_pool(b, p, OVER, H.WATER, ONE / 8)
	_sediment(b, p, OVER, H.ASH, ONE / 2)
	_vel(bridge_b, OVER, REST, 0)
	var sleep_b := _run(b, p, bridge_b)
	var pile: Array[int] = [H.AIR, ONE, GAS, H.ASH, ONE, POWDER]
	var eroded: Array[int] = [H.AIR, ONE, GAS, H.ASH, 786_432, POWDER]
	var rested: Array[int] = [H.WATER, 131_072, LIQUID, H.ASH, 524_288, POWDER]
	var remove: Array[int] = [OVER, REMOVE, H.ASH, SEDIMENT, 524_288, 524_288]
	var mixed: Array[int] = [H.WATER, 131_072, LIQUID, H.ASH, 524_288, LIQUID]
	var request: Array[int] = [OVER, H.ASH, SEDIMENT, 262_144, 120_010]
	var a_ok := (bridge_a.obstacle_mask[PILE] == 1 and REST == 5_240 and carrier_before == 131_072
		and mass_before == 137_438_953_472 and pool_energy == 840_085 and _slots(a, PILE) == eroded
		and a.energy[PILE] == 361_416 and a.settled[PILE] == 1 and _slots(a, OVER) == rested
		and a.energy[OVER] == 840_085 and _edit_rows(bridge_a.edits) == remove and _requests(a) == request
		and sleep_a.changed == PackedInt32Array([1]))
	var b_ok := (_slots(b, PILE) == pile and b.energy[PILE] == 481_426 and b.settled[PILE] == 1
		and _slots(b, OVER) == mixed and b.energy[OVER] == 840_085 and bridge_b.edits.size() == 0
		and b.spawn_requests.is_empty() and sleep_b.changed == PackedInt32Array([0]))
	var ok := a_ok and b_ok
	var msg := ("expected (a) at (5_239, 0) cell 43 rested, [4:131072/3 3:524288/1] e 840085, with the remove [43, 0, "
		+ "3, 2, 524_288, 524_288] and the request [43, 3, 2, 262_144, 120_010] from the pile under it, left [1:ONE/2 "
		+ "3:786432/1] e 361416 settled, (b) at (5_240, 0) no rest, no request, the pile [1:ONE/2 3:ONE/1] e 481426; "
		+ "got (a) carrier %d of mass %d, pile %s settled %d, cell 43 %s, edits %s, requests %s, marks %s, (b) pile %s "
		+ "settled %d, cell 43 %s, edits %d, requests %s, marks %s") % [
			carrier_before, mass_before, _slots_text(a, PILE), a.settled[PILE], _slots_text(a, OVER),
			str(_edit_rows(bridge_a.edits)), str(_requests(a)), str(sleep_a.changed),
			_slots_text(b, PILE), b.settled[PILE], _slots_text(b, OVER), bridge_b.edits.size(), str(_requests(b)),
			str(sleep_b.changed)]
	return H.result("handoff_rest_walk_completes_before_erosion", ok, msg)


static func _test_rest_round_trip_books() -> Dictionary:
	## The whole handoff through the real tick and the twin solver
	## (LiquidTestHelpers.cauldron(8, 8): its well's lowest cell is (4, 6) =
	## 52 over the floor wall (4, 7) = 60). One sand sediment spawn request
	## of SPAWN_AMOUNT_Q = 131_072, one particle, enters the solver in (4,
	## 5) = 44, the cell above the well's floor cell, before tick 0, with
	## the grain's ambient energy: e_ambient(thermal mass of sand ONE) =
	## (524_287 * 19_202_048 = 10_067_384_139_776) >> 22 = 2_400_251, by
	## the fine masses 67_108_800 of 536_870_400 (an eighth): 2_400_251 *
	## 67_108_800 = 161_077_964_308_800, / 536_870_400 = 300_031. The grain
	## is on the solver's side and in no ledger, so the first identity's
	## start is the scene's totals plus the grain (T2, ruling R34), and the
	## identity is chained from hash point to hash point: books_hold says
	## ok at every tick and the sand total, world plus handed, is 131_072
	## at every tick. The trace [sand as OWNER_LIQUID in the world, sand as
	## OWNER_POWDER, the twin's sediment particles] at each hash point: the
	## grain falls through cell 44, where the cell below is open and no
	## rest is due, and is first found in cell 52 over the wall at tick
	## REST_TICK (pinned by replay; the mask the rule reads is the apply's
	## of the tick before, and the readback velocity of a cell with under
	## half a cell of matter and no fluid neighbour is (0, 0)). At that
	## tick the pass moves the portion to OWNER_POWDER and the batch the
	## apply sent is exactly the remove [52, REMOVE, sand, KIND_SEDIMENT,
	## 131_072, 131_072], with no set_energy (the cell holds no liquid-
	## owned portion any more): the solver holds no particle from that
	## apply on and the sand stays 131_072 of powder in cell 52, which the
	## powder pass of the next tick finds at rest (settled). The state hash
	## at the rest tick's hash point is pinned by replay.
	## Break: queue no remove when the portion rests (the particle stays
	## and the next build enters the sand again: the books fail), queue a
	## remove of half the amount (the particle keeps the other half: the
	## books fail) or of another kind (the twin's apply asserts), or never
	## rest (the trace keeps its first row).
	var t := L.cauldron(8, 8)
	var twin := t.solver as LiquidTwinSolver
	var w := t.world
	var p := t.props
	var entry := w.idx(4, 5)
	var floor_cell := w.idx(4, 6)
	var grain_energy := w.ambient_energy_of(SPAWN, H.SAND, p)
	var amounts := {}
	for sub in range(1, p.size()):
		amounts[sub] = H.total_amount(w, sub)
	amounts[H.SAND] = int(amounts[H.SAND]) + SPAWN
	var point := {"amounts": amounts, "energy": H.total_energy(w) + grain_energy}
	var requests: Array[Dictionary] = [
		{"cell": entry, "substance": H.SAND, "kind": SEDIMENT, "amount": SPAWN, "energy": grain_energy}]
	twin.apply(LiquidEdits.new(), requests, CellTick.spigot_off(), 0)
	var spawned := _sediment_particles(twin)
	var books := PackedStringArray()
	var sand_totals: Array[int] = []
	var trace: Array[int] = []
	var rest_tick := -1
	var rest_rows: Array[int] = []
	var rest_hash := 0
	var rest_live := -1
	for k in range(ROUND_TICKS):
		t.run_tick()
		var held := L.books_hold(t, point["amounts"], point["energy"])
		if held != "ok":
			books.append("tick %d: %s" % [k, held])
		point = L.hash_point(t)
		sand_totals.append(int(point["amounts"][H.SAND]))
		trace.append_array([_owned(w, H.SAND, LIQUID), _owned(w, H.SAND, POWDER), _sediment_particles(twin)])
		if rest_tick < 0 and _owned(w, H.SAND, POWDER) > 0:
			rest_tick = k
			rest_rows = _edit_rows(t.bridge.sent)
			rest_hash = t.state_hash()
			rest_live = twin.live_count()
		t.run_substeps()
	var want_totals: Array[int] = []
	var want_trace: Array[int] = []
	for k in range(ROUND_TICKS):
		want_totals.append(SPAWN)
		if k < REST_TICK:
			want_trace.append_array([SPAWN, 0, 1])
		else:
			want_trace.append_array([0, SPAWN, 0])
	var want_rows: Array[int] = [floor_cell, REMOVE, H.SAND, SEDIMENT, SPAWN, SPAWN]
	var ok := (entry == 44 and floor_cell == 52 and grain_energy == 300_031 and spawned == 1
		and books.is_empty() and sand_totals == want_totals and trace == want_trace
		and rest_tick == REST_TICK and rest_rows == want_rows and rest_live == 0 and rest_hash == REST_HASH
		and w.powder_amount(floor_cell) == SPAWN and w.settled[floor_cell] == 1 and twin.live_count() == 0
		and t.messages.is_empty())
	var msg := ("expected one particle spawned, the books ok at each of %d ticks, the sand total %d at each, the trace [liquid-owned, "
		+ "powder-owned, sediment particles] %s, the rest at tick %d with the sent batch %s, no particle left and the hash %d, "
		+ "the sand settled as powder in cell 52; got spawned %d, books %s, totals %s, trace %s, rest tick %d, batch %s, live "
		+ "%d, hash %d, cell 52 %s settled %d, messages %s") % [
			ROUND_TICKS, SPAWN, str(want_trace), REST_TICK, str(want_rows), REST_HASH, spawned, str(books), str(sand_totals),
			str(trace), rest_tick, str(rest_rows), rest_live, rest_hash, _slots_text(w, floor_cell), w.settled[floor_cell],
			str(t.messages)]
	return H.result("handoff_rest_round_trip_books", ok, msg)
