class_name TestHandoffPass
extends RefCounted
## Unit tests for the handoff pass (liquids design 2026-11-02, 7.5; core
## 6.3 in quanta; plan Task 14; rulings R37, R38 and R39). Sediment rest: a
## liquid-owned portion of a powder-phase substance in a cell over an
## obstacle (or over the grid's edge) whose readback velocity is under 8 *
## REST_SPEED_Q on each axis moves to OWNER_POWDER and its remove is queued
## on the bridge. Erosion: a settled powder cell beside a liquid cell
## faster than the critical speed gives min(amount, EROSION_RATE_TICK_Q *
## (v - v_crit) / v_crit) of its first powder portion to a sediment spawn
## request in that neighbour, with the energy_share of the eroded fine
## mass. Every expected quantum is derived by hand in its test's comment
## from the chains of CellWorld and FixedMath (exact T1) and every
## assertion is an integer equality. The fixtures: an 8x8 world with an
## iron ring and air ONE at ambient in every open cell (or a bare world
## without walls) and a LiquidBridge whose readback is built by hand, every
## velocity 0 unless the test sets it, and whose obstacle mask is 1 exactly
## on the wall cells, as the apply of the tick before leaves it for a world
## without settled powder. The round trip runs the real tick over
## LiquidTestHelpers.cauldron with the twin solver.
##
## The figures the erosion tests share. EROSION_K_Q squared is 52_428 *
## 52_428 = 2_748_695_184. Sand (density_q 2_621_440) beside water ONE
## alone (room_taking_density = mass_of(ONE, water) = 1_048_576): the
## rational is 2_748_695_184 * (2_621_440 - 1_048_576 = 1_572_864) /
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
## The rest fixtures' cell (2, 6) of the ring world, over the floor wall
## (2, 7) = 58, and the open cell above it, (2, 5).
const FLOOR := 50
const ABOVE := 42
## ambient_energy_of(ONE, water): a full cell of water at ambient.
const E_WATER := 4_800_512
## The ambient energy of the pile cell [air ONE gas, sand ONE powder].
const E_PILE := 2_401_629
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
		_test_sediment_refused_move_queues_nothing(),
		_test_sediment_refused_portion_retried(),
		_test_sediment_rest_marks_and_keeps_energy(),
		_test_sediment_off_grid_bottom_rests(),
		_test_sediment_speed_bounds(),
		_test_sediment_dissolved_portion_stays(),
		_test_sediment_reads_bridge_mask(),
		_test_erosion_quanta(),
		_test_erosion_speed_threshold(),
		_test_erosion_lighter_powder_never(),
		_test_erosion_energy_share(),
		_test_erosion_capped_by_amount(),
		_test_erosion_emptied_cell_keeps_flag(),
		_test_erosion_fastest_neighbour_and_tie(),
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


static func _beside(p: CellProps, pile_sub: int, pool_sub: int, pool_amount: int = ONE) -> CellWorld:
	## The ring world with a settled pile of pile_sub ONE (beside the cell's
	## air) in PILE and pool_amount of pool_sub alone in POOL, its right
	## neighbour, both at ambient.
	var w := _world()
	_pile(w, p, PILE, pile_sub, ONE)
	_pool(w, p, POOL, pool_sub, pool_amount)
	return w


static func _eroded_at(w: CellWorld, p: CellProps, vx: int, vy: int) -> Array[int]:
	## Runs the pass over a _beside world with the readback velocity (vx,
	## vy) in POOL: [PILE's powder amount, PILE's energy, the mark of the
	## world's one chunk, the number of requests] and then the requests'
	## rows.
	var b := _bridge(w, p)
	_vel(b, POOL, vx, vy)
	var sleep := _run(w, p, b)
	var out: Array[int] = [w.powder_amount(PILE), w.energy[PILE], sleep.changed[0], w.spawn_requests.size()]
	out.append_array(_requests(w))
	return out


static func _around(cells: Array[int], amounts: Array[int], speeds: Array[int]) -> Array[int]:
	## A settled sand pile ONE (beside the cell's air, at ambient) in cell
	## (3, 5) = 43 of the ring world and water alone of amounts[k] at
	## ambient in cells[k] with the readback velocity (speeds[k], 0), the
	## pass run once: the requests' rows, then the pile's sand left and its
	## energy.
	var p := L.props()
	var w := _world()
	var b := _bridge(w, p)
	_pile(w, p, 43, H.SAND, ONE)
	for k in range(cells.size()):
		_pool(w, p, cells[k], H.WATER, amounts[k])
		_vel(b, cells[k], speeds[k], 0)
	_run(w, p, b)
	var out := _requests(w)
	out.append_array([w.powder_amount(43), w.energy[43]])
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
	## sand powder, so move_owner appends the powder portion and compacts:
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


static func _test_sediment_refused_move_queues_nothing() -> Dictionary:
	## A refused move leaves the portion and queues nothing. Cell (2, 6) =
	## 50 over the floor wall, at rest, with every slot taken (SLOTS = 6):
	## air ONE gas, steam ONE / 16 = 65_536 gas, water ONE / 4 = 262_144
	## liquid, sand ONE / 8 = 131_072 liquid (the sediment), ash 131_072
	## powder, gravel 131_072 powder. The sand's move to OWNER_POWDER needs
	## a seventh slot (the cell holds no sand powder to merge with), so
	## move_owner refuses and counts the overflow: the cell is as it was,
	## no remove is queued (a remove without the move would take the sand
	## from the solver while the world keeps it liquid-owned: the next
	## build would drop it, 131_072 of sand gone), no mark, overflow_count
	## 1. The contrast, sand 131_072 powder in the gravel's place: the move
	## merges into the cell's sand powder (131_072 + 131_072 = 262_144), the
	## emptied slot is compacted away ([air, steam, water, ash 131_072
	## powder, sand 262_144 powder]), the remove [50, REMOVE, sand, 2,
	## 131_072, 131_072] is queued, the cell marked, no overflow counted.
	## Break: ignore move_owner's answer (queue the remove and mark the
	## cell whatever it returns).
	var p := L.props()
	var w := _world()
	var b := _bridge(w, p)
	w.add_portion(FLOOR, H.STEAM, ONE / 16, GAS)
	w.add_portion(FLOOR, H.WATER, ONE / 4, LIQUID)
	w.add_portion(FLOOR, H.SAND, ONE / 8, LIQUID)
	w.add_portion(FLOOR, H.ASH, ONE / 8, POWDER)
	w.add_portion(FLOOR, H.GRAVEL, ONE / 8, POWDER)
	w.set_ambient(FLOOR, p)
	var full: Array[int] = [H.AIR, ONE, GAS, H.STEAM, 65_536, GAS, H.WATER, 262_144, LIQUID,
		H.SAND, 131_072, LIQUID, H.ASH, 131_072, POWDER, H.GRAVEL, 131_072, POWDER]
	var was_full := _slots(w, FLOOR) == full and w.count[FLOOR] == CellWorld.SLOTS
	var hash_before := w.state_hash()
	var sleep := _run(w, p, b)
	var refused := (was_full and _slots(w, FLOOR) == full and b.edits.size() == 0 and w.overflow_count == 1
		and w.state_hash() == hash_before and sleep.changed == PackedInt32Array([0]))
	var v := _world()
	var bridge_v := _bridge(v, p)
	v.add_portion(FLOOR, H.STEAM, ONE / 16, GAS)
	v.add_portion(FLOOR, H.WATER, ONE / 4, LIQUID)
	v.add_portion(FLOOR, H.SAND, ONE / 8, LIQUID)
	v.add_portion(FLOOR, H.ASH, ONE / 8, POWDER)
	v.add_portion(FLOOR, H.SAND, ONE / 8, POWDER)
	v.set_ambient(FLOOR, p)
	var v_energy := v.energy[FLOOR]
	var sleep_v := _run(v, p, bridge_v)
	var merged: Array[int] = [H.AIR, ONE, GAS, H.STEAM, 65_536, GAS, H.WATER, 262_144, LIQUID,
		H.ASH, 131_072, POWDER, H.SAND, 262_144, POWDER]
	var remove: Array[int] = [FLOOR, REMOVE, H.SAND, SEDIMENT, 131_072, 131_072]
	var taken := (_slots(v, FLOOR) == merged and _edit_rows(bridge_v.edits) == remove and v.overflow_count == 0
		and v.energy[FLOOR] == v_energy and sleep_v.changed == PackedInt32Array([1]))
	var ok := refused and taken
	var msg := ("expected the full cell unchanged with no edit, one overflow and no mark, and with sand powder to merge into [1:ONE/2 "
		+ "5:65536/2 4:262144/3 3:131072/1 2:262144/1] with the remove [50, 0, 2, 2, 131_072, 131_072]; got %s edits %s "
		+ "overflows %d marks %s, and %s edits %s overflows %d marks %s") % [
			_slots_text(w, FLOOR), str(_edit_rows(b.edits)), w.overflow_count, str(sleep.changed),
			_slots_text(v, FLOOR), str(_edit_rows(bridge_v.edits)), v.overflow_count, str(sleep_v.changed)]
	return H.result("handoff_sediment_refused_move_queues_nothing", ok, msg)


static func _test_sediment_refused_portion_retried() -> Dictionary:
	## A portion refused before a later portion's merge freed a slot rests
	## in the same tick, and every sediment portion of a cell rests in one
	## run. Five is the most a cell can re-own: six sediment portions fill
	## the cell with no free slot and no powder to merge with, so none of
	## them can move. A 4x4 world of empty cells (no air: all six slots are
	## needed) and two more powder-phase substances, chalk (9) and salt
	## (10). The bottom-row cell 12, at rest, holds ONE / 8 = 131_072 of
	## each: ash, gravel, chalk, salt and sand liquid-owned (five sediment
	## portions) and sand powder, at a hand-set energy 7_654_321. Round 1 of
	## the slot scan: ash, gravel, chalk and salt each need a seventh slot
	## and are refused (4 overflows counted), then the sand merges into the
	## sand powder (131_072 + 131_072 = 262_144) and its slot is compacted
	## away, which frees a slot. Rounds 2 to 5 restart the scan and re-own
	## the first sediment portion each (the ash, the gravel, the chalk, the
	## salt), which takes the free slot at the end while its old slot is
	## compacted away. The cell ends [sand 262_144, ash, gravel, chalk,
	## salt], all powder, at the energy it had, with the five removes in the
	## order sand, ash, gravel, chalk, salt and the cell marked. The
	## overflow count stays 4, the refusals of round 1: the world counts an
	## attempt, so the count stands although every portion rested.
	## Break: end the cell's rule at a refused move (the ash is refused
	## first: nothing rests, no remove, 1 overflow), or cap the rounds at
	## four (the salt stays sediment).
	var p := L.props()
	var chalk := p.add_ppm("Chalk", SubstanceDef.Phase.POWDER, 2_000_000, 200_000, 300_000, 10_000_000, Color.WHITE, 1_000_000)
	var salt := p.add_ppm("Salt", SubstanceDef.Phase.POWDER, 2_100_000, 200_000, 300_000, 10_000_000, Color.WHITE, 1_000_000)
	var w := CellWorld.new(4, 4)
	var b := _bridge(w, p)
	w.add_portion(12, H.ASH, ONE / 8, LIQUID)
	w.add_portion(12, H.GRAVEL, ONE / 8, LIQUID)
	w.add_portion(12, chalk, ONE / 8, LIQUID)
	w.add_portion(12, salt, ONE / 8, LIQUID)
	w.add_portion(12, H.SAND, ONE / 8, LIQUID)
	w.add_portion(12, H.SAND, ONE / 8, POWDER)
	w.energy[12] = 7_654_321
	var full: Array[int] = [H.ASH, 131_072, LIQUID, H.GRAVEL, 131_072, LIQUID, chalk, 131_072, LIQUID, salt, 131_072, LIQUID,
		H.SAND, 131_072, LIQUID, H.SAND, 131_072, POWDER]
	var was_full := (chalk == 9 and salt == 10 and _slots(w, 12) == full and w.count[12] == CellWorld.SLOTS
		and w.overflow_count == 0)
	var sleep := _run(w, p, b)
	var rested: Array[int] = [H.SAND, 262_144, POWDER, H.ASH, 131_072, POWDER, H.GRAVEL, 131_072, POWDER,
		chalk, 131_072, POWDER, salt, 131_072, POWDER]
	var removes: Array[int] = [12, REMOVE, H.SAND, SEDIMENT, 131_072, 131_072, 12, REMOVE, H.ASH, SEDIMENT, 131_072, 131_072,
		12, REMOVE, H.GRAVEL, SEDIMENT, 131_072, 131_072, 12, REMOVE, chalk, SEDIMENT, 131_072, 131_072,
		12, REMOVE, salt, SEDIMENT, 131_072, 131_072]
	var ok := (was_full and _slots(w, 12) == rested and w.energy[12] == 7_654_321 and _edit_rows(b.edits) == removes
		and w.overflow_count == 4 and w.spawn_requests.is_empty() and sleep.changed == PackedInt32Array([1]))
	var msg := ("expected the five sediment portions of the full cell rested in one run, [2:262144/1 3:131072/1 7:131072/1 "
		+ "9:131072/1 10:131072/1] e 7654321, with the removes of sand, ash, gravel, chalk and salt in that order, 4 overflows "
		+ "and the mark; got full %s, %s, edits %s, overflows %d, requests %d, marks %s") % [
			str(was_full), _slots_text(w, 12), str(_edit_rows(b.edits)), w.overflow_count, w.spawn_requests.size(),
			str(sleep.changed)]
	return H.result("handoff_sediment_refused_portion_retried", ok, msg)


static func _test_sediment_rest_marks_and_keeps_energy() -> Dictionary:
	## The rest keeps the cell's energy, marks the cell and takes every
	## sediment portion of the cell in one run. A 16x8 ring world (two
	## chunks), cell (10, 6) = 6 * 16 + 10 = 106 over the floor wall, at
	## rest, holding air ONE gas, sand ONE / 4 = 262_144 liquid, ash ONE / 8
	## = 131_072 liquid, water 262_144 liquid and steam ONE / 16 = 65_536
	## liquid (a bubble), its energy set by hand to 1_234_567 (off ambient,
	## so an energy reset to ambient would show). The sand rests first
	## (slot 1): move_owner appends sand powder in slot 5 and compacts, and
	## the ash, which stood directly after the sand, now stands in slot 1,
	## the slot a scan that kept its index across the move would step over;
	## the scan restarts and the ash rests the same way. The water is
	## liquid and the steam a bubble: neither is sediment, both stay
	## liquid-owned. The cell: [air ONE gas, water 262_144 liquid, steam
	## 65_536 liquid, sand 262_144 powder, ash 131_072 powder]; the removes
	## in the order queued: [106, REMOVE, sand, 2, 262_144, 262_144] and
	## [106, REMOVE, ash, 2, 131_072, 131_072]; the energy 1_234_567 as it
	## was (the rest moves no matter between cells: design 7.5, "the energy
	## stays in the cell"); the sand's and the ash's totals over the world
	## unchanged; chunk 1 (x 8 to 15) marked and chunk 0 not.
	## Break: hold the slot index across move_owner (no restart of the
	## cell's scan after a move), or write the cell's energy at the rest.
	var p := L.props()
	var w := _world(16, 8)
	var b := _bridge(w, p)
	var cell := w.idx(10, 6)
	w.add_portion(cell, H.SAND, ONE / 4, LIQUID)
	w.add_portion(cell, H.ASH, ONE / 8, LIQUID)
	w.add_portion(cell, H.WATER, ONE / 4, LIQUID)
	w.add_portion(cell, H.STEAM, ONE / 16, LIQUID)
	w.energy[cell] = 1_234_567
	var sand_before := H.total_amount(w, H.SAND)
	var ash_before := H.total_amount(w, H.ASH)
	var energy_before := H.total_energy(w)
	var sleep := _run(w, p, b)
	var after: Array[int] = [H.AIR, ONE, GAS, H.WATER, 262_144, LIQUID, H.STEAM, 65_536, LIQUID,
		H.SAND, 262_144, POWDER, H.ASH, 131_072, POWDER]
	var removes: Array[int] = [cell, REMOVE, H.SAND, SEDIMENT, 262_144, 262_144, cell, REMOVE, H.ASH, SEDIMENT, 131_072, 131_072]
	var ok := (cell == 106 and _slots(w, cell) == after and _edit_rows(b.edits) == removes
		and w.energy[cell] == 1_234_567 and H.total_energy(w) == energy_before
		and sand_before == 262_144 and H.total_amount(w, H.SAND) == 262_144
		and ash_before == 131_072 and H.total_amount(w, H.ASH) == 131_072
		and sleep.changed == PackedInt32Array([0, 1]) and w.overflow_count == 0 and w.spawn_requests.is_empty())
	var msg := ("expected [1:ONE/2 4:262144/3 5:65536/3 2:262144/1 3:131072/1] e 1234567, the removes of the sand and the ash, marks "
		+ "[0, 1]; got %s edits %s marks %s, sand %d, ash %d, overflows %d") % [
			_slots_text(w, cell), str(_edit_rows(b.edits)), str(sleep.changed), H.total_amount(w, H.SAND),
			H.total_amount(w, H.ASH), w.overflow_count]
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


static func _test_erosion_quanta() -> Dictionary:
	## Erosion in quanta (core 6.3, design 7.5). The settled sand pile
	## [air ONE gas, sand ONE powder] in PILE = (3, 6) beside the water cell
	## POOL = (4, 6) (water ONE alone: liquid_amount ONE, room_taking_density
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
	var rho_l := w.room_taking_density(POOL, p)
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


static func _test_erosion_lighter_powder_never() -> Dictionary:
	## A powder no denser than the liquid beside it never erodes (R38: no
	## erosion when rho_p <= rho_l; the core's v_crit has no real root for
	## it). A settled ash pile (density_q 524_288) beside a mercury cell
	## (mercury ONE alone: liquid_amount ONE, room_taking_density
	## 14_155_776) at the readback speeds 130_000, 655_360 (the solver's
	## velocity cap, ten cells per tick) and 2_000_000_000 (past anything a
	## solver returns; its square, 4 * 10^18, is under 2^63): the state
	## hash, the requests and the marks stay as they were each time. The
	## vacuity guards: the pile is settled, the neighbour's liquid counts,
	## the densities are the ones named. The contrast: the same ash pile
	## beside a liquid lighter than ash, water 524_287 alone (density
	## 524_287), at the speed 1_000 loses 675_738 with the energy 309_356
	## (derived in handoff_erosion_needs_settled_and_liquid (c)).
	## Break: take the densities' difference by magnitude: v_crit =
	## isqrt(2_748_695_184 * 13_631_488 / 14_155_776 = 2_646_891_658) =
	## 51_447 (51_447 squared is 2_646_793_809, 51_448 squared
	## 2_646_896_704) and at 130_000 the ash would lose 52_428 * 78_553 /
	## 51_447 = 80_050.
	var p := L.props()
	var speeds: Array[int] = [130_000, LiquidConstants.VEL_CAP_Q, 2_000_000_000]
	var unchanged := 0
	var guards := true
	var got := ""
	for speed in speeds:
		var w := _beside(p, H.ASH, H.MERCURY)
		var b := _bridge(w, p)
		_vel(b, POOL, speed, 0)
		guards = (guards and w.settled[PILE] == 1 and w.powder_amount(PILE) == ONE and w.liquid_amount(POOL, p) == ONE
			and w.room_taking_density(POOL, p) == 14_155_776 and p.density_q[H.ASH] == 524_288)
		var hash_before := w.state_hash()
		var sleep := _run(w, p, b)
		if w.state_hash() == hash_before and w.spawn_requests.is_empty() and sleep.changed == PackedInt32Array([0]):
			unchanged += 1
		got += "at %d: requests %s marks %s; " % [speed, str(_requests(w)), str(sleep.changed)]
	var contrast := _eroded_at(_beside(p, H.ASH, H.WATER, 524_287), p, 1_000, 0)
	var eroded: Array[int] = [372_838, 172_070, 1, 1, POOL, H.ASH, SEDIMENT, 675_738, 309_356]
	var ok := guards and unchanged == 3 and LiquidConstants.VEL_CAP_Q == 655_360 and contrast == eroded
	var msg := ("expected no erosion of ash beside mercury at 130_000, 655_360 and 2_000_000_000 (guards: a settled pile of "
		+ "ONE, liquid ONE of density 14_155_776, ash 524_288) and beside water 524_287 at 1_000 %s; got guards %s, %s"
		+ "the contrast %s") % [str(eroded), str(guards), got, str(contrast)]
	return H.result("handoff_erosion_lighter_powder_never", ok, msg)


static func _test_erosion_energy_share() -> Dictionary:
	## The eroded matter leaves with energy_share of its fine thermal mass,
	## formed over the cell as it stands before the amount leaves, and the
	## eroded portion is the cell's first OWNER_POWDER portion in slot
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
	var v_crit := HandoffPass.critical_speed(p.density_q[H.GRAVEL], w.room_taking_density(POOL, p))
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
	## the cell is left empty: no slot, energy 0.
	## Break: erode the rate's figure whatever the portion holds (53_718 of
	## 20_000 leaves -33_718), or leave the emptied slot uncompacted.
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
		and sleep.changed == PackedInt32Array([1]))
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
		and sleep_v.changed == PackedInt32Array([1]))
	var ok := a_ok and b_ok
	var msg := ("expected (a) the request [52, 2, 2, 20_000, 45_780] and the pile [1:ONE/2 7:524288/1] e 1057484 (from 1_103_264 over "
		+ "the fine mass 246_772_110), (b) the request [52, 2, 2, 20_000, 45_776] and an empty cell at energy 0 (from 45_776); "
		+ "got (a) %s, %s (from %d over %d), (b) %s, %s count %d (from %d)") % [
			str(_requests(w)), _slots_text(w, PILE), a_energy, a_fine, str(_requests(v)), _slots_text(v, PILE), v.count[PILE], b_energy]
	return H.result("handoff_erosion_capped_by_amount", ok, msg)


static func _test_erosion_emptied_cell_keeps_flag() -> Dictionary:
	## The pass never writes the settled flag (R39), and a settled cell
	## without a powder portion erodes nothing. A 4x4 world without walls,
	## air ONE in every cell. Cell (1, 1) = 5 holds air and sand 20_000
	## powder, settled, at ambient: thermal masses 301 + 9_999 = 10_300,
	## energy (10_300 * 19_202_048 = 197_781_094_400) >> 22 = 47_154; fine
	## masses 309_165 + 10_239_990 = 10_549_155. Its right neighbour (2, 1)
	## = 6 holds water ONE at (130_000, 0), where the rate's figure for sand
	## is 53_718 (handoff_erosion_quanta). Run 1: eroded = min(20_000,
	## 53_718) = 20_000, all of the sand, with the share 47_154 * 10_239_990
	## = 482_856_488_460, / 10_549_155 = 45_772 (remainder 565_800): the
	## request {6, sand, KIND_SEDIMENT, 20_000, 45_772}, and cell 5 is left
	## [air ONE gas] with 47_154 - 45_772 = 1_382 of energy and its flag
	## still 1: the flag is the powder pass's to write, which clears it only
	## where powder moves. Run 2, the requests cleared as the tick's begin
	## does: cell 5 is settled, beside the same fast water, and holds no
	## powder portion, so nothing erodes: no request, no edit, no mark, the
	## world as run 1 left it. The world's last cell (3, 3) = 15 is filled
	## for that run, unsettled, its sixth slot sand ONE / 4 powder: that is
	## the world's last slot, the one a slot index of -1 reads, so a pass
	## that went on without a powder portion would erode that sand into
	## cell 6 with what is left of cell 5's energy.
	## Break: clear the flag of a cell the pass emptied, or drop the return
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
	var guards := (_slots(w, 15) == last and w.count[15] == CellWorld.SLOTS and w.settled[15] == 0
		and w.substance[w.substance.size() - 1] == H.SAND and w.amount[w.amount.size() - 1] == 262_144)
	var sleep := _run(w, p, b)
	var request: Array[int] = [6, H.SAND, SEDIMENT, 20_000, 45_772]
	var air: Array[int] = [H.AIR, ONE, GAS]
	var first := (before == 47_154 and _requests(w) == request and _slots(w, 5) == air and w.energy[5] == 1_382
		and w.settled[5] == 1 and sleep.changed == PackedInt32Array([1]))
	var first_text := "%s, %s settled %d (from %d), marks %s" % [
		str(_requests(w)), _slots_text(w, 5), w.settled[5], before, str(sleep.changed)]
	w.spawn_requests.clear()
	var hash_before := w.state_hash()
	var sleep_2 := _run(w, p, b)
	var second := (w.spawn_requests.is_empty() and b.edits.size() == 0 and w.state_hash() == hash_before
		and _slots(w, 5) == air and w.energy[5] == 1_382 and w.settled[5] == 1 and _slots(w, 15) == last
		and w.energy[15] == last_energy and sleep_2.changed == PackedInt32Array([0]))
	var ok := guards and first and second
	var msg := ("expected run 1 the request [6, 2, 2, 20_000, 45_772] and cell 5 left [1:ONE/2] e 1382 (from 47_154) with its "
		+ "settled flag still 1, and run 2 nothing: no request, no edit, no mark, cell 15 as it was with sand 262_144 in the "
		+ "world's last slot; got guards %s, run 1 %s, run 2 requests %s, edits %d, %s settled %d, cell 15 %s, marks %s") % [
			str(guards), first_text, str(_requests(w)), b.edits.size(), _slots_text(w, 5), w.settled[5], _slots_text(w, 15),
			str(sleep_2.changed)]
	return H.result("handoff_erosion_emptied_cell_keeps_flag", ok, msg)


static func _test_erosion_fastest_neighbour_and_tie() -> Dictionary:
	## R37: among the 4-neighbours holding at least LIQ_MIN_Q of liquid, v
	## is the largest speed, the request goes to the first neighbour in the
	## order right, down, left, up holding it, and rho_l is that
	## neighbour's density. The settled sand pile in cell (3, 5) = 43 of
	## the ring world (right 44, down 51, left 42, up 35), each row the
	## request [cell, sand, 2, amount, energy] and the pile's sand and
	## energy left. (a) Water ONE on the right at 100_000 and water ONE / 2
	## on the left at 300_000: the left is the faster, so v = 300_000 and
	## rho_l = mass_of(524_288, water) = 524_288: v_crit =
	## isqrt(2_748_695_184 * (2_621_440 - 524_288 = 2_097_152) / 524_288 =
	## 2_748_695_184 * 4 = 10_994_780_736) = 104_856 exactly (twice
	## 52_428); eroded = 52_428 * (300_000 - 104_856 = 195_144) =
	## 10_231_009_632, / 104_856 = 97_572 (remainder 0); fine mass (97_572 *
	## 549_755_289_600 = 53_640_723_116_851_200) >> 30 = 49_956_816; energy
	## 2_401_629 * 49_956_816 = 119_977_738_053_264, / 537_179_565 =
	## 223_347 (remainder 293_749_209); the pile keeps 951_004 and
	## 2_178_282. (b) The same two neighbours at the equal speed 200_000:
	## the right, first in the order, takes the request with its density
	## 1_048_576: v_crit 64_210, eroded = 52_428 * (200_000 - 64_210 =
	## 135_790) = 7_119_198_120, / 64_210 = 110_873 (remainder 42_790); fine
	## mass (110_873 * 549_755_289_600 = 60_953_018_223_820_800) >> 30 =
	## 56_766_921; energy 2_401_629 * 56_766_921 = 136_333_083_714_309, /
	## 537_179_565 = 253_794 (remainder 133_194_699); the pile keeps 937_703
	## and 2_147_835. (c) The order, water ONE at 200_000 in every neighbour
	## of a set: {right, down, left, up} gives cell 44, {down, left, up}
	## cell 51, {left, up} cell 42, {up} cell 35, each with (b)'s figures.
	## Break: take >= in the scan for the fastest (the last neighbour
	## holding the largest speed: in (b) the left with 52_428 * (200_000 -
	## 104_856 = 95_144) / 104_856 = 47_572), take the first liquid
	## neighbour whatever its speed (in (a) the right at 100_000: 52_428 *
	## 35_790 / 64_210 = 29_222), take the largest speed with another
	## neighbour's density (in (a) 300_000 over v_crit 64_210: 192_524), or
	## scan in another order.
	var faster := _around([44, 42], [ONE, ONE / 2], [100_000, 300_000])
	var tie := _around([44, 42], [ONE, ONE / 2], [200_000, 200_000])
	var faster_want: Array[int] = [42, H.SAND, SEDIMENT, 97_572, 223_347, 951_004, 2_178_282]
	var tie_want: Array[int] = [44, H.SAND, SEDIMENT, 110_873, 253_794, 937_703, 2_147_835]
	var sets: Array = [[44, 51, 42, 35], [51, 42, 35], [42, 35], [35]]
	var takers: Array[int] = []
	var order_ok := true
	for cells: Array in sets:
		var typed: Array[int] = []
		var amounts: Array[int] = []
		var speeds: Array[int] = []
		for c: int in cells:
			typed.append(c)
			amounts.append(ONE)
			speeds.append(200_000)
		var got := _around(typed, amounts, speeds)
		var want: Array[int] = [typed[0], H.SAND, SEDIMENT, 110_873, 253_794, 937_703, 2_147_835]
		if got != want:
			order_ok = false
		takers.append(got[0] if got.size() == 7 else -1)
	var takers_want: Array[int] = [44, 51, 42, 35]
	var ok := faster == faster_want and tie == tie_want and order_ok and takers == takers_want
	var msg := ("expected [cell, sand, 2, amount, energy, sand left, energy left] as %s for the faster left neighbour and %s for the "
		+ "tie, and the takers [44, 51, 42, 35] for the sets from right, from down, from left and up alone; got %s, %s, takers "
		+ "%s (rows as expected: %s)") % [
			str(faster_want), str(tie_want), str(faster), str(tie), str(takers), str(order_ok)]
	return H.result("handoff_erosion_fastest_neighbour_and_tie", ok, msg)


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
	## sand, 2, 53_718, 122_963] of handoff_erosion_quanta.
	## Break: scan the neighbours without the row-end tests (cell + 1 past
	## the row's end, cell - 1 before its start), or wrap at the grid's
	## ends (cell - width + cell_count from the top row, cell + width -
	## cell_count from the bottom row). Cell + width read as it is past
	## the grid is an out-of-bounds read, a script error and no value;
	## cell - width as it is below 0 breaks nothing, the scan skipping
	## every negative index.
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
	var control: Array[int] = [7, H.SAND, SEDIMENT, 53_718, 122_963]
	var ok := (a.spawn_requests.is_empty() and a.powder_amount(7) == ONE
		and b.spawn_requests.is_empty() and b.powder_amount(8) == ONE
		and c.spawn_requests.is_empty() and c.powder_amount(2) == ONE and c.powder_amount(12) == ONE
		and _requests(d) == control and d.powder_amount(6) == 994_858)
	var msg := ("expected no request across a row's end (a), a row's start (b) or the grid's top and bottom (c), and the control's "
		+ "request [7, 2, 2, 53_718, 122_963]; got (a) %s, (b) %s, (c) %s, control %s") % [
			str(_requests(a)), str(_requests(b)), str(_requests(c)), str(_requests(d))]
	return H.result("handoff_erosion_neighbours_in_bounds", ok, msg)


static func _test_erosion_needs_settled_and_liquid() -> Dictionary:
	## The three conditions of an eroding cell, each beside its contrast;
	## the rows are [powder left, the pile's energy, the mark, the request
	## count, the request]. (a) The sand pile beside water ONE at 130_000
	## with its settled flag 0 (a pile that moved this tick): nothing; with
	## the flag 1 it loses 53_718 (handoff_erosion_quanta). (b) The
	## neighbour's liquid counts from LIQ_MIN_Q = 131_072 up: water 131_071
	## alone at the speed 400_000: nothing; water 131_072: rho_l =
	## mass_of(131_072, water) = 131_072, v_crit = isqrt(2_748_695_184 *
	## (2_621_440 - 131_072 = 2_490_368) / 131_072 = 2_748_695_184 * 19 =
	## 52_225_208_496) = 228_528 (228_528 squared is 52_225_046_784, 228_529
	## squared 52_225_503_841); eroded = 52_428 * (400_000 - 228_528 =
	## 171_472) = 8_989_934_016, / 228_528 = 39_338 (remainder 99_552); fine
	## mass (39_338 * 549_755_289_600 = 21_626_273_582_284_800) >> 30 =
	## 20_141_036; energy 2_401_629 * 20_141_036 = 48_371_296_147_644, /
	## 537_179_565 = 90_046 (remainder 425_037_654); the pile keeps
	## 1_009_238 and 2_311_583. (c) rho_p == rho_l does not erode: an ash
	## pile (density_q 524_288) beside water ONE / 2 alone (mass_of(524_288,
	## water) = 524_288) at 130_000 and at 655_360: nothing. With one
	## quantum of water less, 524_287 (density 524_287): the rational is
	## 2_748_695_184 * 1 / 524_287 = 5_242 (remainder 382_730), v_crit =
	## isqrt(5_242) = 72 (72 squared is 5_184, 73 squared 5_329), and at
	## the speed 1_000: eroded = min(ONE, 52_428 * 928 = 48_653_184, / 72 =
	## 675_738 (remainder 48)) = 675_738. The ash pile [air ONE gas, ash ONE
	## powder] at ambient: thermal masses 301 and (524_288 * 209_715 =
	## 109_951_057_920) >> 20 = 104_857, together 105_158, energy (105_158 *
	## 19_202_048 = 2_019_248_963_584) >> 22 = 481_426; fine masses 309_165
	## and (2^20 * 524_288 * 209_715) >> 30 = 107_374_080, together
	## 107_683_245; the eroded fine mass (675_738 * 109_951_057_920 =
	## 74_298_107_976_744_960) >> 30 = 69_195_505; energy 481_426 *
	## 69_195_505 = 33_312_515_190_130, / 107_683_245 = 309_356 (remainder
	## 57_249_910); the pile keeps 372_838 and 172_070.
	## Break: erode a cell whose settled flag is 0; count a neighbour with
	## any liquid (or from LIQ_MIN_Q + 1); take rho_p >= rho_l for the
	## density test (at equal densities critical_speed's assertion fails;
	## without it the rate divides by a v_crit of 0).
	var p := L.props()
	var moving := _beside(p, H.SAND, H.WATER)
	moving.settled[PILE] = 0
	var moving_got := _eroded_at(moving, p, 130_000, 0)
	var settled_got := _eroded_at(_beside(p, H.SAND, H.WATER), p, 130_000, 0)
	var thin := _beside(p, H.SAND, H.WATER, 131_071)
	var thin_liquid := thin.liquid_amount(POOL, p)
	var thin_got := _eroded_at(thin, p, 400_000, 0)
	var least := _beside(p, H.SAND, H.WATER, 131_072)
	var least_crit := HandoffPass.critical_speed(p.density_q[H.SAND], least.room_taking_density(POOL, p))
	var least_got := _eroded_at(least, p, 400_000, 0)
	var equal := _beside(p, H.ASH, H.WATER, ONE / 2)
	var equal_density := equal.room_taking_density(POOL, p)
	var equal_got := _eroded_at(equal, p, 130_000, 0)
	var equal_fast_got := _eroded_at(_beside(p, H.ASH, H.WATER, ONE / 2), p, 655_360, 0)
	var lighter := _beside(p, H.ASH, H.WATER, 524_287)
	var lighter_density := lighter.room_taking_density(POOL, p)
	var lighter_crit := HandoffPass.critical_speed(p.density_q[H.ASH], lighter_density)
	var lighter_got := _eroded_at(lighter, p, 1_000, 0)
	var sand_nothing: Array[int] = [1_048_576, 2_401_629, 0, 0]
	var sand_settled: Array[int] = [994_858, 2_278_666, 1, 1, POOL, H.SAND, SEDIMENT, 53_718, 122_963]
	var sand_least: Array[int] = [1_009_238, 2_311_583, 1, 1, POOL, H.SAND, SEDIMENT, 39_338, 90_046]
	var ash_nothing: Array[int] = [1_048_576, 481_426, 0, 0]
	var ash_lighter: Array[int] = [372_838, 172_070, 1, 1, POOL, H.ASH, SEDIMENT, 675_738, 309_356]
	var ok := (moving_got == sand_nothing and settled_got == sand_settled
		and CellWorld.LIQ_MIN_Q == 131_072 and thin_liquid == 131_071 and thin_got == sand_nothing
		and least_crit == 228_528 and least_got == sand_least
		and equal_density == 524_288 and p.density_q[H.ASH] == 524_288 and equal_got == ash_nothing and equal_fast_got == ash_nothing
		and lighter_density == 524_287 and lighter_crit == 72 and lighter_got == ash_lighter)
	var msg := ("expected (a) unsettled %s, settled %s; (b) water 131_071 %s, water 131_072 (v_crit 228_528) %s; (c) equal densities "
		+ "%s twice, water 524_287 (v_crit 72) %s; got (a) %s, %s; (b) %s, v_crit %d %s; (c) %s, %s, v_crit %d %s") % [
			str(sand_nothing), str(sand_settled), str(sand_nothing), str(sand_least), str(ash_nothing), str(ash_lighter),
			str(moving_got), str(settled_got), str(thin_got), least_crit, str(least_got),
			str(equal_got), str(equal_fast_got), lighter_crit, str(lighter_got)]
	return H.result("handoff_erosion_needs_settled_and_liquid", ok, msg)


static func _test_erosion_massless_liquid_never() -> Dictionary:
	## R38: no erosion when rho_l <= 0. A liquid so light that the
	## neighbour's portion has no mass in quanta: a ninth substance authored
	## at 7 ppm of density (density_q = 7 * 2^20 / 10^6 floored = 7), 131_072
	## of it alone in POOL: its liquid counts (liquid_amount 131_072 =
	## LIQ_MIN_Q) and room_taking_density = (131_072 * 7 = 917_504) >> 20 =
	## 0. The sand pile beside it at the readback speed 400_000: no rational
	## exists over a density of 0, nothing erodes (the same state hash, no
	## request, no mark). The contrast: beside the same amount of water (a
	## liquid with mass, density 131_072) at the same speed the pile loses
	## 39_338 with the energy 90_046 (derived in
	## handoff_erosion_needs_settled_and_liquid (b)).
	## Break: drop the rho_l <= 0 guard (critical_speed's assertion fails;
	## without it the rational divides by 0).
	var p := L.props()
	var ether := p.add_ppm("Ether", SubstanceDef.Phase.LIQUID, 7, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	var w := _beside(p, H.SAND, ether, 131_072)
	var b := _bridge(w, p)
	_vel(b, POOL, 400_000, 0)
	var liquid := w.liquid_amount(POOL, p)
	var rho_l := w.room_taking_density(POOL, p)
	var hash_before := w.state_hash()
	var sleep := _run(w, p, b)
	var contrast := _eroded_at(_beside(p, H.SAND, H.WATER, 131_072), p, 400_000, 0)
	var eroded: Array[int] = [1_009_238, 2_311_583, 1, 1, POOL, H.SAND, SEDIMENT, 39_338, 90_046]
	var ok := (ether == 9 and p.density_q[ether] == 7 and liquid == 131_072 and rho_l == 0 and w.settled[PILE] == 1
		and w.state_hash() == hash_before and w.spawn_requests.is_empty() and sleep.changed == PackedInt32Array([0])
		and contrast == eroded)
	var msg := ("expected no erosion beside 131_072 of a liquid of density_q 7 (room_taking_density 0) and beside 131_072 of "
		+ "water %s; got substance %d density_q %d liquid %d rho_l %d, requests %s, marks %s, the contrast %s") % [
			str(eroded), ether, p.density_q[ether], liquid, rho_l, str(_requests(w)), str(sleep.changed), str(contrast)]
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
	## R39: one walk per rule, so the rest walk is over every cell before
	## the erosion of any. PILE = (3, 6) holds sand ONE settled powder
	## beside its air; its right neighbour POOL = (4, 6), a later cell of
	## the walks, over the floor wall (4, 7) = 60, holds sand 1_040_000 as
	## sediment alone (liquid-owned, at ambient: mass_of = (1_040_000 *
	## 2_621_440 = 2_726_297_600_000) >> 20 = 2_600_000, thermal mass
	## (2_600_000 * 209_715 = 545_259_000_000) >> 20 = 519_999, energy
	## (519_999 * 19_202_048 = 9_985_045_757_952) >> 22 = 2_380_620). (a)
	## POOL at the readback velocity (5_000, 0), under the rest bound
	## 5_240: the rest walk moves its sediment to OWNER_POWDER with the
	## remove [52, REMOVE, sand, 2, 1_040_000, 1_040_000], the energy
	## staying, and the erosion walk then finds no liquid beside the pile
	## (POOL's liquid_amount is 0, under LIQ_MIN_Q): no request, the pile
	## and its energy as they were. (b) The contrast, POOL at (5_240, 0),
	## at the bound: no rest, and the sediment counts as the pile's liquid
	## neighbour (liquid_amount 1_040_000, the liquid and the sediment) of
	## density 2_600_000 under the sand's 2_621_440: v_crit =
	## isqrt(2_748_695_184 * 21_440 = 58_932_024_744_960, / 2_600_000 =
	## 22_666_163) = 4_760 (4_760 squared is 22_657_600, 4_761 squared
	## 22_667_121); eroded = 52_428 * (5_240 - 4_760 = 480) = 25_165_440, /
	## 4_760 = 5_286; its fine mass (5_286 * 549_755_289_600 =
	## 2_906_006_460_825_600) >> 30 = 2_706_429; the share 2_401_629 *
	## 2_706_429 = 6_499_838_372_841, / 537_179_565 = 12_099 (remainder
	## 502_815_906). The request [52, sand, 2, 5_286, 12_099]; the pile
	## keeps 1_048_576 - 5_286 = 1_043_290 and 2_401_629 - 12_099 =
	## 2_389_530.
	## Break: run both rules cell by cell in one walk, the rest first: in
	## (a) the pile's erosion then runs before POOL's rest, finds the
	## sediment there and takes 52_428 * (5_000 - 4_760 = 240) = 12_582_720,
	## / 4_760 = 2_643 from the pile.
	var p := L.props()
	var a := _world()
	var bridge_a := _bridge(a, p)
	_pile(a, p, PILE, H.SAND, ONE)
	_pool(a, p, POOL, H.SAND, 1_040_000)
	_vel(bridge_a, POOL, 5_000, 0)
	var sleep_a := _run(a, p, bridge_a)
	var b := _world()
	var bridge_b := _bridge(b, p)
	_pile(b, p, PILE, H.SAND, ONE)
	_pool(b, p, POOL, H.SAND, 1_040_000)
	_vel(bridge_b, POOL, REST, 0)
	var sleep_b := _run(b, p, bridge_b)
	var pile: Array[int] = [H.AIR, ONE, GAS, H.SAND, ONE, POWDER]
	var rested: Array[int] = [H.SAND, 1_040_000, POWDER]
	var remove: Array[int] = [POOL, REMOVE, H.SAND, SEDIMENT, 1_040_000, 1_040_000]
	var eroded_pile: Array[int] = [H.AIR, ONE, GAS, H.SAND, 1_043_290, POWDER]
	var sediment: Array[int] = [H.SAND, 1_040_000, LIQUID]
	var request: Array[int] = [POOL, H.SAND, SEDIMENT, 5_286, 12_099]
	var a_ok := (bridge_a.obstacle_mask[60] == 1 and _slots(a, PILE) == pile and a.energy[PILE] == E_PILE
		and _slots(a, POOL) == rested and a.energy[POOL] == 2_380_620 and _edit_rows(bridge_a.edits) == remove
		and a.spawn_requests.is_empty() and sleep_a.changed == PackedInt32Array([1]))
	var b_ok := (_slots(b, PILE) == eroded_pile and b.energy[PILE] == 2_389_530 and _slots(b, POOL) == sediment
		and b.energy[POOL] == 2_380_620 and bridge_b.edits.size() == 0 and _requests(b) == request
		and sleep_b.changed == PackedInt32Array([1]))
	var ok := a_ok and b_ok
	var msg := ("expected (a) at (5_000, 0) cell 52 rested, [2:1040000/1] e 2380620, with the remove [52, 0, 2, 2, 1_040_000, "
		+ "1_040_000] and nothing eroded from the pile [1:ONE/2 2:ONE/1] e 2401629, (b) at (5_240, 0) no rest and the request "
		+ "[52, 2, 2, 5_286, 12_099], the pile left [1:ONE/2 2:1043290/1] e 2389530; got (a) pile %s, cell 52 %s, edits %s, "
		+ "requests %s, marks %s, (b) pile %s, cell 52 %s, edits %d, requests %s, marks %s") % [
			_slots_text(a, PILE), _slots_text(a, POOL), str(_edit_rows(bridge_a.edits)), str(_requests(a)), str(sleep_a.changed),
			_slots_text(b, PILE), _slots_text(b, POOL), bridge_b.edits.size(), str(_requests(b)), str(sleep_b.changed)]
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
