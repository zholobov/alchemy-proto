class_name TestGasPass
extends RefCounted
## Unit tests for the integer GasPass (gas design 4 and 9.1 as amended by the
## exact arithmetic design 2026-10-20): the run order, the pile links and
## diffusion as flux lists in quanta, the trap with energy shares by the fine
## chain, the sky reset with its exact ledger identity, the canonical sort of
## the spawn requests, and the definitions read from GasField (pressure,
## density index, R_MIN_Q, PRESSURE_EPS_Q). Every expected value is an
## integer derived in the test's comment from the chains of the pass, the
## field, pooling, advection and the world, or pinned by replay where a
## scenario runs for many ticks (labelled so); every assertion is exact.
## Facts of make_props used throughout: air ONE has mass 1258, coarse
## thermal mass 301 with e_ambient(301) = 1378 and fine thermal mass
## 309_165; air 2 ONE coarse 603 (e_ambient 2760), fine 618_331; steam ONE
## coarse 314 (e_ambient 1437), fine 322_048; sand ONE coarse 524_288, fine
## 536_870_400. A full sand cell has room 0, so its capacity is R_MIN_Q =
## 52_428 at ambient: air 104_856 in it reads pressure 2 ONE, 52_428 reads
## ONE, 209_712 reads 4 ONE. A pile-free link at pressures 2 ONE and ONE with
## capacities 52_428 and ONE has q_eq = mul_div(ONE, mul_div(52_428, ONE,
## 1_101_004) = 49_931, ONE) = 49_931 and moves its quarter 12_482 at
## permeability ONE; a pile-pile link at 4 ONE and ONE with capacities 52_428
## each has q_eq = mul_div(3 ONE, 26_214, ONE) = 78_642 and moves 19_660.
## Diffusion between pure gases of ONE each has scale ONE / 50 = 20_971 and
## moves 20_971 each way.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const P := preload("res://tests/unit/pass_speed_helpers.gd")
const ONE := FixedMath.FRAC_ONE
const TEMP := FixedMath.TEMP_ONE
const GAS := CellWorld.OWNER_GAS
const POWDER := CellWorld.OWNER_POWDER
const LIQUID := CellWorld.OWNER_LIQUID
const EPS := GasField.PRESSURE_EPS_Q
const NO_SKY: PackedInt32Array = []
## e_ambient(301) = floor(301 * 293 / 64), a full cell of air created at ambient.
const E_AIR := 1378
## Air in a full sand cell at pressure 2 ONE: 2 * R_MIN_Q.
const AIR_P2 := 104_856
## Air in a full sand cell at pressure ONE: R_MIN_Q.
const AIR_P1 := 52_428
## Air in a full sand cell at pressure 4 ONE.
const AIR_P4 := 209_712
## The quarter of q_eq 49_931 for the pile-free link at 2 ONE against ONE.
const LINK_Q := 12_482
## The quarter of q_eq 78_642 for the pile-pile link at 4 ONE against ONE.
const PILE_Q := 19_660
## ONE / 50: the diffusion flux between pure gases of ONE each.
const DIFF_Q := 20_971


static func run_tests() -> Array:
	return [
		_test_pressure_definition(),
		_test_light_gas_rises_through_heavy(),
		_test_hot_air_convects(),
		_test_diffusion_mixes_sideways(),
		_test_walls_block(),
		_test_trapped_gas_becomes_request(),
		_test_keeps_trace(),
		_test_sleeping_chunk_is_skipped(),
		_test_trapped_mixture(),
		_test_trace_diffuses(),
		_test_density_index(),
		_test_r_min(),
		_test_diffusion_rate(),
		_test_closed_cell_takes_nothing(),
		_test_marking(),
		_test_trace_loss_bounded(),
		_test_full_cell_beside_air_settles(),
		_test_pooling_levels_in_one_tick(),
		_test_link_rates(),
		_test_link_carries_composition_and_energy(),
		_test_link_floor(),
		_test_link_cross_sleeping_pair(),
		_test_sealed_pile_holds_pressure(),
		_test_sealed_pile_blocks_all_three_transports(),
		_test_steam_emerges_through_pile(),
		_test_sky_reset_and_ledger(),
		_test_sky_takes_parcel(),
		_test_bodies_rebuilt_on_kind_change(),
		_test_diffusion_min_q(),
		_test_no_cap_at_tick_dt(),
		_test_snapshot_refreshes_changed_chunk(),
		_test_field_exact_at_tick_end(),
		_test_snapshot_list_second_world(),
		_test_diffusion_scales_with_permeability(),
		_test_diffusion_cross_sleeping_pair(),
		_test_link_pile_pair_cross_sleeping(),
		_test_sky_reset_books_cooling(),
		_test_new_world_rebuilds_state(),
		_test_link_quanta(),
		_test_diffusion_quanta(),
		_test_sky_reset_exact(),
		_test_tick_conserves_quanta(),
		_test_orientation_link(),
		_test_same_sole_pairs_count(),
		_test_sole_current_after_exchange(),
		_test_pass_by_dead_handed_on(),
		_test_links_walk_is_the_reference_walk(),
		_test_diffusion_walk_is_the_reference_walk(),
		_test_link_calls_count(),
		_test_diffusion_calls_count(),
		_test_diffusion_one_way_pair(),
		_test_snap_passed_count(),
		_test_snap_by_marks_marked_write_exact(),
		_test_snap_by_marks_guard(),
		_test_snap_by_marks_under_heat_exact(),
		_test_snap_reference_never_starts_chain(),
	]


static func _gas(w: CellWorld, x: int, y: int, sub: int, amt: int) -> void:
	## Adds amt of sub as gas at (x, y).
	w.add_portion(w.idx(x, y), sub, amt, GAS)


static func _run(w: CellWorld, p: CellProps, sky: PackedInt32Array, s: ChunkSleep) -> GasPass:
	## One tick of a fresh pass; returns the pass for a test that reads it.
	var gp := GasPass.new()
	gp.run(w, p, sky, s)
	return gp


static func _left(gp: GasPass, sub: int) -> int:
	## What the pass's ledger counted as left of sub this tick, 0 when nothing.
	return int(gp.ledger.left.get(sub, 0))


static func _entered(gp: GasPass, sub: int) -> int:
	## What the pass's ledger counted as entered of sub this tick, 0 when nothing.
	return int(gp.ledger.entered.get(sub, 0))


static func _quantities(w: CellWorld) -> PackedInt64Array:
	## The gas quantity of every cell in cell order.
	var q := PackedInt64Array()
	for cell in range(w.cell_count):
		q.append(w.gas_quantity(cell))
	return q


static func _slots_text(w: CellWorld, cell: int) -> String:
	## "sub:amount/owner ..." for the cell's slots, with its energy.
	var parts := PackedStringArray()
	for s in range(w.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		parts.append("%d:%d/%d" % [w.substance[i], w.amount[i], w.owner[i]])
	return "[" + " ".join(parts) + "] e %d" % w.energy[cell]


static func _cells_text(w: CellWorld) -> String:
	## "(x,y) slots e energy" for every non-empty cell.
	var parts := PackedStringArray()
	for cell in range(w.cell_count):
		if w.count[cell] > 0:
			parts.append("(%d,%d) %s" % [w.cell_x(cell), w.cell_y(cell), _slots_text(w, cell)])
	return "; ".join(parts)


static func _isolated_row() -> CellWorld:
	## 5x1 with walls at (1,0) and (3,0): three cells no link, parcel,
	## diffusion flux or body shares, so one tick moves nothing and the pass's
	## field reads each cell's definitions.
	var w := CellWorld.new(5, 1)
	w.mask[1] = CellWorld.MASK_WALL
	w.mask[3] = CellWorld.MASK_WALL
	return w


static func _test_pressure_definition() -> Dictionary:
	## pressure = mul_div(Q, ONE, C) with C = (max(room, R_MIN_Q) * tau) >> 20
	## (GasField): ONE for a cell of air at ambient; 2 ONE for air ONE whose
	## energy is twice its ambient figure (2756 = 2 * 1378, so tau is exactly
	## ONE / 2 and C 524_288; 586 degrees absolute less a rounding hair); 2
	## ONE for air ONE in half the room (sand ONE / 2 as powder, a pile whose
	## room 524_288 is its capacity at ambient energy 1_201_501, coarse
	## thermal mass 262_444). The three cells are isolated by walls, so a tick
	## moves nothing (state hash unchanged) and the pass's field holds the
	## definitions. Break: drop tau from the capacity (the hot cell reads ONE),
	## or the room (the half cell reads ONE).
	var p := H.make_props()
	var w := _isolated_row()
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 2, 0, H.AIR, ONE)
	w.add_portion(4, H.SAND, ONE / 2, POWDER)
	_gas(w, 4, 0, H.AIR, ONE)
	w.reset_energy_ambient(p)
	w.energy[2] = 2 * w.e_ambient(w.thermal_mass(2, p))
	var hash_0 := w.state_hash()
	var gp := _run(w, p, NO_SKY, H.all_active(w))
	var f := gp.field
	var ok := (w.energy[2] == 2756 and w.energy[4] == 1_201_501 and f.pressure(0) == ONE and f.pressure(2) == 2 * ONE
		and f.pressure(4) == 2 * ONE and f.capacity[2] == 524_288 and f.capacity[4] == 524_288
		and f.tau[2] == ONE / 2 and w.state_hash() == hash_0)
	var msg := ("expected energies 2756 and 1_201_501, pressures ONE / 2 ONE / 2 ONE with capacities 524_288 and tau "
		+ "524_288 for the hot cell, nothing moved; got energies %d and %d, pressures %d / %d / %d, capacities %d "
		+ "and %d, tau %d, unchanged %s") % [
			w.energy[2], w.energy[4], f.pressure(0), f.pressure(2), f.pressure(4), f.capacity[2], f.capacity[4],
			f.tau[2], str(w.state_hash() == hash_0)]
	return H.result("gas_pressure_definition", ok, msg)


static func _test_light_gas_rises_through_heavy() -> Dictionary:
	## Steam under air ends mostly on top against diffusion. 1x2, air ONE
	## over steam ONE at ambient, 100 ticks with every chunk active. Tick 1:
	## the half lift exchanges the two cells whole at substep 2 (steam up,
	## air down), the air then has no lift under steam and diffusion returns
	## 20_971 each way; from tick 2 the steam's lift under the mix is small
	## (index 641 against its weight 629) and the carry grows slowly, so the
	## column settles where advection's returns balance diffusion's 1/50 per
	## tick: pinned by replay at steam 917_554 over air 20_971 + ... on top
	## and air 917_459 below, air plus steam exactly 2 ONE and the energy
	## 2815 (1378 + 1437) unchanged. Break: skip advection (the cells mix to
	## halves) or create matter in a move.
	var w := CellWorld.new(1, 2)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 0, 1, H.STEAM, ONE)
	w.reset_energy_ambient(p)
	var s := H.all_active(w)
	var gp := GasPass.new()
	for _i in range(100):
		gp.run(w, p, NO_SKY, s)
	var steam_top := H.gas_of(w, 0, 0, H.STEAM)
	var air_bottom := H.gas_of(w, 0, 1, H.AIR)
	var total := H.total_amount(w, H.AIR) + H.total_amount(w, H.STEAM)
	var ok := (steam_top == 917_554 and air_bottom == 917_459 and steam_top > ONE / 2 and total == 2 * ONE
		and H.total_energy(w) == 2815)
	var msg := ("expected steam 917_554 on top and air 917_459 below after 100 ticks, air plus steam 2 ONE, energy "
		+ "2815; got steam %d, air %d, total %d, energy %d: %s") % [
			steam_top, air_bottom, total, H.total_energy(w), _cells_text(w)]
	return H.result("gas_light_rises", ok, msg)


static func _test_hot_air_convects() -> Dictionary:
	## Hot air below carries its energy upward. 1x2 of air ONE at ambient
	## (1378 each); (0,1) set to 373 degrees: energy_at(301, 373 << 16) =
	## floor(301 * 373 / 64) = 1754, tau 823_795. Tick 1: the parcel's lift
	## under ambient air, mul_div(1258 - ((1258 * 823_795) >> 20 = 988),
	## ONE, 1258) = 225_052, grows the carry by 14_065 a substep, POS_ONE at
	## substep 5: the cells exchange whole (up = min(ONE, ONE) = ONE), the
	## hot air up with all 1754 and the ambient air down with 1378. Pooling
	## then levels the sealed body: the hot top cell (C = tau 823_795) and the
	## cold bottom (C ONE) at p = mul_div(2 ONE, ONE, 1_872_371) = 1_174_459;
	## the top's target (1_174_459 * 823_795) >> 20 = 922_692 leaves a
	## surplus 125_884 (fine 37_116 of 309_165, energy mul_div(1754, 37_116,
	## 309_165) = 210) that the bottom takes with 210. After: (0,0) air
	## 922_692 at 1544 (temperature_q 24_437_756, above ambient 19_201_830)
	## and (0,1) air 1_174_460 at 1588 (19_705_783, below 373 degrees), the
	## energy 3132 unchanged, one column visited. Break: carry no energy with
	## the exchange (the top stays at 1378 + 210).
	var w := CellWorld.new(1, 2)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 0, 1, H.AIR, ONE)
	w.reset_energy_ambient(p)
	w.energy[1] = w.energy_at(w.thermal_mass(1, p), 373 * TEMP)
	var e0 := H.total_energy(w)
	var gp := _run(w, p, NO_SKY, H.all_active(w))
	var ok := (w.energy[1] == 1588 and e0 == 3132 and H.gas_of(w, 0, 0, H.AIR) == 922_692 and w.energy[0] == 1544
		and H.gas_of(w, 0, 1, H.AIR) == 1_174_460 and w.temperature_q(0, p) == 24_437_756
		and w.temperature_q(1, p) == 19_705_783 and H.total_energy(w) == e0 and gp.advection.visited_columns == 1)
	var msg := ("expected 3132 before, then (0,0) air 922_692 at 1544 (temperature_q 24_437_756) and (0,1) air "
		+ "1_174_460 at 1588 (19_705_783), energy unchanged, 1 column visited; got %d before, %s, temperatures %d / "
		+ "%d, energy %d, %d column(s)") % [
			e0, _cells_text(w), w.temperature_q(0, p), w.temperature_q(1, p), H.total_energy(w),
			gp.advection.visited_columns]
	return H.result("gas_convection", ok, msg)


static func _test_diffusion_mixes_sideways() -> Dictionary:
	## Side by side gases mix toward halves. 2x1, air ONE beside steam ONE at
	## ambient, 100 ticks: each tick moves (20_971 * (x_a - x_b)) >> 20 of
	## each gas toward the poorer side, 20_971 at first and less as the
	## fractions close, so after 100 ticks the left cell holds air 533_145 +
	## steam 515_431 and the right its mirror (pinned by replay), each cell
	## still exactly ONE of gas, the air and steam totals ONE each and the
	## energy 2815 unchanged. Break: create matter in a diffusion move, or
	## move the flux without the matching return (the quantities drift).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 1, 0, H.STEAM, ONE)
	w.reset_energy_ambient(p)
	var s := H.all_active(w)
	var gp := GasPass.new()
	for _i in range(100):
		gp.run(w, p, NO_SKY, s)
	var ok := (H.gas_of(w, 0, 0, H.AIR) == 533_145 and H.gas_of(w, 0, 0, H.STEAM) == 515_431
		and H.gas_of(w, 1, 0, H.STEAM) == 533_145 and H.gas_of(w, 1, 0, H.AIR) == 515_431
		and w.gas_quantity(0) == ONE and w.gas_quantity(1) == ONE and H.total_amount(w, H.AIR) == ONE
		and H.total_amount(w, H.STEAM) == ONE and H.total_energy(w) == 2815)
	var msg := ("expected air 533_145 + steam 515_431 left and its mirror right after 100 ticks, ONE of gas each, "
		+ "totals ONE each, energy 2815; got %s, quantities %d / %d, totals %d / %d, energy %d") % [
			_cells_text(w), w.gas_quantity(0), w.gas_quantity(1), H.total_amount(w, H.AIR),
			H.total_amount(w, H.STEAM), H.total_energy(w)]
	return H.result("gas_diffusion", ok, msg)


static func _test_walls_block() -> Dictionary:
	## No gas crosses or enters a wall. 3x1: air 2 ONE at (0,0), a wall at
	## (1,0), nothing at (2,0); ten ticks: (0,0) keeps 2 ONE at 2760, the wall
	## and (2,0) stay empty. A wall is no link partner, no diffusion partner
	## and no body member. Break: let a wall diffuse (it takes 41_943 of air).
	var w := CellWorld.new(3, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2 * ONE)
	w.mask[1] = CellWorld.MASK_WALL
	w.reset_energy_ambient(p)
	var s := H.all_active(w)
	var gp := GasPass.new()
	for _i in range(10):
		gp.run(w, p, NO_SKY, s)
	var ok := (w.gas_quantity(0) == 2 * ONE and w.energy[0] == 2760 and w.count[1] == 0 and w.count[2] == 0
		and H.total_amount(w, H.AIR) == 2 * ONE)
	var msg := "expected gas 2 ONE at 2760 at (0,0), nothing in the wall (1,0) and nothing at (2,0); got %s" % [
		_cells_text(w)]
	return H.result("gas_walls_block", ok, msg)


static func _test_trapped_gas_becomes_request() -> Dictionary:
	## Gas in a closed cell (room 0 and liquid at or above LIQ_MIN_Q) becomes
	## a gas spawn request with its energy share by the fine chain. 1x1: water
	## ONE as liquid + air ONE / 2 at 303 degrees: coarse thermal mass
	## 1_048_576 + 150 = 1_048_726, energy floor(1_048_726 * 303 / 64) =
	## 4_965_062; fine thermal mass 2^30 + 154_582 = 1_073_896_406, the air's
	## 154_582 carrying mul_div(4_965_062, 154_582, 1_073_896_406) = 714. One
	## request {cell 0, substance air, kind KIND_GAS, amount 524_288, energy
	## 714}; the cell keeps the water alone at 4_965_062 - 714 = 4_964_348,
	## the chunk marked. Break: book the energy by the coarse chain
	## (mul_div(E, 150, 1_048_726) = 710), or leave the emptied slot (count 2).
	var w := CellWorld.new(1, 1)
	var p := H.make_props()
	w.add_portion(0, H.WATER, ONE, LIQUID)
	_gas(w, 0, 0, H.AIR, ONE / 2)
	w.energy[0] = w.energy_at(w.thermal_mass(0, p), 303 * TEMP)
	var e0 := w.energy[0]
	var s := H.awake(w)
	_run(w, p, NO_SKY, s)
	var ok := e0 == 4_965_062 and w.spawn_requests.size() == 1 and w.count[0] == 1 and w.gas_quantity(0) == 0
	if ok:
		var req: Dictionary = w.spawn_requests[0]
		ok = (int(req["cell"]) == 0 and int(req["substance"]) == H.AIR and int(req["kind"]) == CellWorld.KIND_GAS
			and int(req["amount"]) == ONE / 2 and int(req["energy"]) == 714 and w.energy[0] == 4_964_348
			and s.changed[0] == 1)
	var msg := ("expected energy 4_965_062 then one request {cell 0, substance %d, kind %d, amount 524_288, energy "
		+ "714}, the water alone at 4_964_348, chunk 0 marked; got %d, %d request(s) %s, %s, changed[0] %d") % [
			H.AIR, CellWorld.KIND_GAS, e0, w.spawn_requests.size(), str(w.spawn_requests), _slots_text(w, 0),
			s.changed[0]]
	return H.result("gas_trapped", ok, msg)


static func _test_keeps_trace() -> Dictionary:
	## R3: there is no dust. A single quantum of steam alone at (1,1) of an
	## empty 3x3 survives a tick with its slot: its body of nine has pressure
	## mul_div(1, ONE, 9 ONE) = 0 and the trace is inside every band, no
	## pair diffuses (a side without gas takes no part) and no lift reaches
	## it (the cell above holds no gas); the state hash is unchanged, nothing
	## is marked or touched. The float test gas_dust_compacted asserted the
	## opposite rule and is renamed. Break: compact amounts under a threshold
	## (count 0).
	var w := CellWorld.new(3, 3)
	var p := H.make_props()
	_gas(w, 1, 1, H.STEAM, 1)
	var hash_0 := w.state_hash()
	var s := H.awake(w)
	var gp := _run(w, p, NO_SKY, s)
	var ok := (w.count[4] == 1 and H.gas_of(w, 1, 1, H.STEAM) == 1 and w.state_hash() == hash_0
		and s.changed[0] == 0 and gp.field.touched.is_empty())
	var msg := ("expected the one-quantum steam kept at (1,1), the state unchanged, nothing marked or touched; got "
		+ "%s, unchanged %s, changed[0] %d, %d touched") % [
		_slots_text(w, 4), str(w.state_hash() == hash_0), s.changed[0], gp.field.touched.size()]
	return H.result("gas_keeps_trace", ok, msg)


static func _test_sleeping_chunk_is_skipped() -> Dictionary:
	## With no chunk active the pass returns before its snapshot: air 2 ONE at
	## (0,0) of a 4x4 (pressure 2 in a body that would level to ONE / 8) is
	## untouched, the state hash unchanged. Break: run the snapshot and
	## pooling whatever the active count (every cell at 131_072).
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2 * ONE)
	w.reset_energy_ambient(p)
	var s := ChunkSleep.new(w.width, w.height)
	s.begin_tick()
	s.begin_tick()
	var hash_0 := w.state_hash()
	_run(w, p, NO_SKY, s)
	var ok := s.active_count() == 0 and w.gas_quantity(0) == 2 * ONE and w.state_hash() == hash_0
	var msg := ("expected no active chunk, gas 2 ONE still at (0,0) and the state unchanged; got %d active, %d, "
		+ "unchanged %s") % [
		s.active_count(), w.gas_quantity(0), str(w.state_hash() == hash_0)]
	return H.result("gas_sleeps", ok, msg)


static func _test_trapped_mixture() -> Dictionary:
	## A closed cell's gas mixture leaves as one request per substance, each
	## with its energy share from the cell as it then is, and the requests
	## are put in canonical order (cell, substance, kind, amount, energy).
	## 1x1: water ONE + steam 500_000 + air 300_000 in that slot order at 333
	## degrees: coarse thermal mass 1_048_576 + 150 + 85 = 1_048_811, energy
	## floor(1_048_811 * 333 / 64) = 5_457_094; fine 2^30 + 153_564 + 88_453 =
	## 1_073_983_841. The steam (slot 1) is trapped first with
	## mul_div(5_457_094, 153_564, 1_073_983_841) = 780, then the air with
	## mul_div(5_456_314, 88_453, 1_073_830_277) = 449; appended in that
	## order, sorted to air (substance 1) before steam (5). The cell keeps the
	## water alone at 5_455_865; no air or steam remains in the world. Break:
	## skip the sort (steam first), or share from the cell before the steam
	## left (air 449 becomes 449 either way here, so the break shows on the
	## order).
	var w := CellWorld.new(1, 1)
	var p := H.make_props()
	w.add_portion(0, H.WATER, ONE, LIQUID)
	_gas(w, 0, 0, H.STEAM, 500_000)
	_gas(w, 0, 0, H.AIR, 300_000)
	w.energy[0] = w.energy_at(w.thermal_mass(0, p), 333 * TEMP)
	var e0 := w.energy[0]
	_run(w, p, NO_SKY, H.awake(w))
	var ok := e0 == 5_457_094 and w.spawn_requests.size() == 2
	if ok:
		var a: Dictionary = w.spawn_requests[0]
		var b: Dictionary = w.spawn_requests[1]
		ok = (int(a["substance"]) == H.AIR and int(a["amount"]) == 300_000 and int(a["energy"]) == 449
			and int(a["kind"]) == CellWorld.KIND_GAS and int(a["cell"]) == 0
			and int(b["substance"]) == H.STEAM and int(b["amount"]) == 500_000 and int(b["energy"]) == 780
			and int(b["kind"]) == CellWorld.KIND_GAS and int(b["cell"]) == 0
			and w.count[0] == 1 and w.energy[0] == 5_455_865 and H.total_amount(w, H.AIR) == 0
			and H.total_amount(w, H.STEAM) == 0)
	var msg := ("expected energy 5_457_094, then requests [air 300_000 at 449, steam 500_000 at 780] in that order, "
		+ "the water alone at 5_455_865 and no gas in the world; got %d, %s, %s, air %d, steam %d") % [
			e0, str(w.spawn_requests), _slots_text(w, 0), H.total_amount(w, H.AIR), H.total_amount(w, H.STEAM)]
	return H.result("gas_trapped_mixture", ok, msg)


static func _test_trace_diffuses() -> Dictionary:
	## A trace spreads without a relative churn threshold, down to the
	## quantum floor of the flux. 2x1: air ONE + steam 105 beside air ONE,
	## 200 ticks. Tick 1: x_a = mul_div(105, ONE, ONE + 105) = 104, x_b = 0,
	## scale = ((ONE * ONE) >> 20) / 50 = 20_971, d = (20_971 * 104) >> 20 =
	## 2 quanta of steam move right (and 2 of air left). The flux stays at or
	## above one quantum while the fractions differ by at least 51 quanta of
	## ONE (20_971 * 50 < ONE), so the trace spreads until the sides differ
	## by 51 quanta: 78 / 27 from tick 26 on (pinned by replay), total 105,
	## the energies 1378 each (a trace of steam has fine thermal mass 0 and
	## carries nothing). Break: skip moves under a part in 1e5 of the portion
	## (the 2-quantum flux is under 105 / 1e5).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 0, 0, H.STEAM, 105)
	_gas(w, 1, 0, H.AIR, ONE)
	w.reset_energy_ambient(p)
	var s := H.all_active(w)
	var gp := GasPass.new()
	gp.run(w, p, NO_SKY, s)
	var after_1 := H.gas_of(w, 1, 0, H.STEAM)
	for _i in range(199):
		gp.run(w, p, NO_SKY, s)
	var left := H.gas_of(w, 0, 0, H.STEAM)
	var right := H.gas_of(w, 1, 0, H.STEAM)
	var ok := (after_1 == 2 and left == 78 and right == 27 and H.total_amount(w, H.STEAM) == 105
		and H.total_amount(w, H.AIR) == 2 * ONE and w.energy[0] == E_AIR and w.energy[1] == E_AIR)
	var msg := ("expected 2 quanta of steam moved by tick 1, then 78 / 27 after 200 ticks, total 105, air 2 ONE, "
		+ "energies 1378; got %d, then %d / %d, total %d, air %d, energies %d / %d") % [
			after_1, left, right, H.total_amount(w, H.STEAM), H.total_amount(w, H.AIR), w.energy[0], w.energy[1]]
	return H.result("gas_trace_diffuses", ok, msg)


static func _test_density_index() -> Dictionary:
	## d = (mul_div(Σ mass, ONE, Q) * tau) >> 20 (GasField.density_index_of):
	## air ONE + steam ONE at ambient has masses 1258 + 629 = 1887 over 2 ONE,
	## mean 943, d 943; the same cell at twice its ambient energy (5630 = 2 *
	## e_ambient(615), tau exactly ONE / 2) reads (943 * 524_288) >> 20 =
	## 471; a cell without gas 0. Isolated by walls, nothing moves. Break:
	## drop the division by Q (1887), or the tau factor (943 for the hot cell).
	var w := _isolated_row()
	var p := H.make_props()
	for c: int in [0, 2]:
		w.add_portion(c, H.AIR, ONE, GAS)
		w.add_portion(c, H.STEAM, ONE, GAS)
	w.reset_energy_ambient(p)
	w.energy[2] = 2 * w.e_ambient(w.thermal_mass(2, p))
	var hash_0 := w.state_hash()
	var gp := _run(w, p, NO_SKY, H.all_active(w))
	var f := gp.field
	var ok := (w.energy[2] == 5630 and f.density[0] == 943 and f.density[2] == 471 and f.density[4] == 0
		and f.tau[2] == ONE / 2 and w.state_hash() == hash_0)
	var msg := ("expected energy 5630 for the hot cell and density index 943 / 471 / 0; got %d, %d / %d / %d, tau "
		+ "%d, unchanged %s") % [
		w.energy[2], f.density[0], f.density[2], f.density[4], f.tau[2], str(w.state_hash() == hash_0)]
	return H.result("gas_density_index", ok, msg)


static func _test_r_min() -> Dictionary:
	## C = max(room, R_MIN_Q) with R_MIN_Q = ONE / 20 = 52_428: air 104_856 in
	## a sand cell with room 10_000 (sand ONE - 10_000) has pressure
	## mul_div(104_856, ONE, 52_428) = 2 ONE, the same with room 0 (sand
	## ONE), while room 104_856 (sand ONE - 104_856) gives capacity 104_856
	## and pressure ONE. All three are piles isolated by walls. Break: drop
	## the max (the room-0 cell divides by 0; the room-10_000 cell reads 10
	## ONE), or change R_MIN_Q.
	var w := _isolated_row()
	var p := H.make_props()
	w.add_portion(0, H.SAND, ONE - 10_000, POWDER)
	w.add_portion(2, H.SAND, ONE, POWDER)
	w.add_portion(4, H.SAND, ONE - AIR_P2, POWDER)
	for c: int in [0, 2, 4]:
		w.add_portion(c, H.AIR, AIR_P2, GAS)
	w.reset_energy_ambient(p)
	var hash_0 := w.state_hash()
	var gp := _run(w, p, NO_SKY, H.all_active(w))
	var f := gp.field
	var ok := (CellWorld.R_MIN_Q == 52_428 and f.kind[0] == GasField.KIND_PILE and f.capacity[0] == 52_428
		and f.capacity[2] == 52_428 and f.capacity[4] == 104_856 and f.pressure(0) == 2 * ONE
		and f.pressure(2) == 2 * ONE and f.pressure(4) == ONE and w.state_hash() == hash_0)
	var msg := ("expected R_MIN_Q 52_428, capacities 52_428 / 52_428 / 104_856 and pressures 2 ONE / 2 ONE / ONE; "
		+ "got %d, kind %d, capacities %d / %d / %d, pressures %d / %d / %d, unchanged %s") % [
			CellWorld.R_MIN_Q, f.kind[0], f.capacity[0], f.capacity[2], f.capacity[4], f.pressure(0),
			f.pressure(2), f.pressure(4), str(w.state_hash() == hash_0)]
	return H.result("gas_r_min", ok, msg)


static func _test_diffusion_rate() -> Dictionary:
	## d = (scale * (x_a - x_b)) >> 20 with scale = ((min(Q_a, Q_b) *
	## perm_pair) >> 20) / DIFF_DIVISOR, DIFF_DIVISOR 50 (0.2 per second over
	## TICK_HZ): pure air 2 ONE beside pure steam 2 ONE at ambient (2760 and
	## 2879) exchanges scale = (2 ONE) / 50 = 41_943 of each, composition
	## only, each cell keeping 2 ONE of gas. The air's share of the left
	## cell's energy is mul_div(2760, 12_366, 618_331) = 55 (fine mass of
	## 41_943 of air) and the steam's mul_div(2879, 12_881, 644_096) = 57, so
	## the cells end at 2762 and 2877. Break: change DIFF_DIVISOR, or scale by
	## max(Q).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2 * ONE)
	_gas(w, 1, 0, H.STEAM, 2 * ONE)
	w.reset_energy_ambient(p)
	var e_steam := w.energy[1]
	_run(w, p, NO_SKY, H.all_active(w))
	var ok := (GasPass.DIFF_DIVISOR == 50 and e_steam == 2879 and H.gas_of(w, 0, 0, H.AIR) == 2 * ONE - 41_943
		and H.gas_of(w, 0, 0, H.STEAM) == 41_943 and H.gas_of(w, 1, 0, H.STEAM) == 2 * ONE - 41_943
		and H.gas_of(w, 1, 0, H.AIR) == 41_943 and w.gas_quantity(0) == 2 * ONE and w.gas_quantity(1) == 2 * ONE
		and w.energy[0] == 2762 and w.energy[1] == 2877)
	var msg := ("expected DIFF_DIVISOR 50, steam at 2879, then air 2_055_209 + steam 41_943 at 2762 left and steam "
		+ "2_055_209 + air 41_943 at 2877 right, 2 ONE of gas each; got %d, %d, %s, quantities %d / %d") % [
			GasPass.DIFF_DIVISOR, e_steam, _cells_text(w), w.gas_quantity(0), w.gas_quantity(1)]
	return H.result("gas_diffusion_rate", ok, msg)


static func _test_closed_cell_takes_nothing() -> Dictionary:
	## A closed cell (room 0 and liquid at or above LIQ_MIN_Q 131_072: sand
	## 917_504 + water 131_072) is neither free nor pile, so no link pairs
	## with it and no diffusion reaches it: air 2 ONE beside it keeps all of
	## it over five ticks (state hash unchanged) and, holding no gas, it
	## raises no request. Room 0 with liquid one quantum under LIQ_MIN_Q
	## (sand 917_505 + water 131_071) is a pile at capacity R_MIN_Q: the link
	## from the air cell at pressure 2 ONE (its C ONE) to the pile at 0 has
	## q_eq = mul_div(2 ONE, 49_931, ONE) = 99_862 and its quarter 24_965
	## enters in one tick with mul_div(2760, 7360, 618_331) = 32 of energy
	## (fine mass of 24_965 of air 7360): 2_072_187 at 2728 beside air 24_965
	## in the pile at 2_700_278 + 32. Break: compare the liquid with > in the
	## kind rule (the first cell is a pile and takes 24_965), or let a closed
	## cell pair in the link sweep.
	var p := H.make_props()
	var w := CellWorld.new(2, 1)
	_gas(w, 0, 0, H.AIR, 2 * ONE)
	w.add_portion(1, H.SAND, 917_504, POWDER)
	w.add_portion(1, H.WATER, CellWorld.LIQ_MIN_Q, LIQUID)
	w.reset_energy_ambient(p)
	var hash_0 := w.state_hash()
	var gp := GasPass.new()
	for _i in range(5):
		gp.run(w, p, NO_SKY, H.all_active(w))
	var closed_ok := (gp.field.kind[1] == GasField.KIND_CLOSED and w.gas_quantity(0) == 2 * ONE
		and w.gas_quantity(1) == 0 and w.spawn_requests.is_empty() and w.state_hash() == hash_0)
	var w2 := CellWorld.new(2, 1)
	_gas(w2, 0, 0, H.AIR, 2 * ONE)
	w2.add_portion(1, H.SAND, 917_505, POWDER)
	w2.add_portion(1, H.WATER, CellWorld.LIQ_MIN_Q - 1, LIQUID)
	w2.reset_energy_ambient(p)
	var e_pile := w2.energy[1]
	var gp2 := _run(w2, p, NO_SKY, H.all_active(w2))
	var open_ok := (gp2.field.kind[1] == GasField.KIND_PILE and e_pile == 2_700_278
		and w2.gas_quantity(0) == 2 * ONE - 24_965 and H.gas_of(w2, 1, 0, H.AIR) == 24_965
		and w2.energy[0] == 2728 and w2.energy[1] == 2_700_310)
	var msg := ("expected kind closed (%d), air 2 ONE / 0, no request and no change beside sand 917_504 + water "
		+ "131_072 after five ticks; kind pile (%d) with pile energy 2_700_278, then 2_072_187 at 2728 / 24_965 at "
		+ "2_700_310 beside sand 917_505 + water 131_071 after one; got kind %d, %d / %d, %d request(s), unchanged "
		+ "%s; kind %d, energy %d, %s") % [
			GasField.KIND_CLOSED, GasField.KIND_PILE, gp.field.kind[1], w.gas_quantity(0), w.gas_quantity(1),
			w.spawn_requests.size(), str(w.state_hash() == hash_0), gp2.field.kind[1], e_pile, _cells_text(w2)]
	return H.result("gas_closed_cell_takes_nothing", closed_ok and open_ok, msg)


static func _test_marking() -> Dictionary:
	## A quiet field (uniform air at ambient, two listed sky cells at ambient
	## air) marks no chunk; a puff of ambient air ONE at (0,0) of a 16x16
	## (set_ambient after the add, so the cell reads tau ONE and pressure 2
	## ONE) marks every chunk: pooling at p = mul_div(257 ONE, ONE, 256 ONE)
	## = ONE + 4096 takes the puff cell's surplus ONE - 4096 = 1_044_480 and
	## gives each other cell exactly 4096, and every cell it changes is
	## marked whatever its band (the Task 10 ruling: a delivery into a
	## sleeping chunk must wake it, P5); every cell ends at 1_052_672, and
	## the puff cell's energy share mul_div(2760, 307_958, 618_331) = 1374 is
	## delivered 5 or 6 per cell (1383 or 1384), the last cell taking what
	## remains (1385), and the giver keeps 2760 - 1374 = 1386. The band stays
	## the trigger: a third tick, every chunk active, finds the body in band
	## and marks nothing, and the next begin_tick puts every chunk to sleep.
	## Break: mark only above the band (chunk 3 unmarked), mark every
	## visited cell (the third tick marks), or never mark.
	var p := H.make_props()
	var w := CellWorld.new(16, 16)
	for cell in range(w.cell_count):
		w.add_portion(cell, H.AIR, ONE, GAS)
	w.reset_energy_ambient(p)
	var s := H.awake(w)
	var gp := GasPass.new()
	gp.run(w, p, PackedInt32Array([w.idx(0, 0), w.idx(15, 0)]), s)
	var quiet := s.changed == PackedInt32Array([0, 0, 0, 0]) and gp.ledger.left.is_empty()
	w.add_portion(0, H.AIR, ONE, GAS)
	w.set_ambient(0, p)
	var e_puff := w.energy[0]
	gp.run(w, p, NO_SKY, s)
	var puffed := (s.changed == PackedInt32Array([1, 1, 1, 1]) and w.gas_quantity(0) == ONE + 4096
		and w.gas_quantity(255) == ONE + 4096 and H.total_amount(w, H.AIR) == 257 * ONE and w.energy[0] == 1386
		and w.energy[1] == 1383 and e_puff == 2760)
	var after_puff := str(s.changed)
	s.begin_tick()
	gp.run(w, p, NO_SKY, s)
	var quiet_again := s.active_count() == 4 and s.changed == PackedInt32Array([0, 0, 0, 0])
	s.begin_tick()
	var asleep := s.active_count() == 0
	var msg := ("expected changed [0, 0, 0, 0] for a quiet field, then [1, 1, 1, 1] after a puff of 2760, every cell "
		+ "at 1_052_672 and the puff cell at 1386 beside 1383, then a third tick with every chunk active marking "
		+ "nothing and every chunk asleep after it; got quiet %s, puff %d, then %s, (0,0) %d at %d, (15,15) %d, "
		+ "(1,0) at %d, total %d, third tick quiet %s, asleep %s") % [
			str(quiet), e_puff, after_puff, w.gas_quantity(0), w.energy[0], w.gas_quantity(255), w.energy[1],
			H.total_amount(w, H.AIR), str(quiet_again), str(asleep)]
	return H.result("gas_marking", quiet and puffed and quiet_again and asleep, msg)


static func _test_trace_loss_bounded() -> Dictionary:
	## The former dust bound is an equality: a full cell of steam at (7,7) of
	## a 16x16 field of ambient air spreads for 300 ticks, and every move is a
	## transfer of quanta from one slot to another, so the steam total stays
	## exactly ONE, the air exactly 256 ONE, the energy exactly its initial
	## 354_205 (256 * 1378 + 1437), and no amount goes negative; the steam
	## never exceeds ONE at any tick. Pinned by replay: the steam reaches 41
	## cells and none is left at (7,7) (with lifts under the band at rest,
	## the traces diffusion spreads sideways stay where they are). Break:
	## create or drop matter in a diffusion move or an exchange.
	var w := CellWorld.new(16, 16)
	var p := H.make_props()
	for cell in range(w.cell_count):
		w.add_portion(cell, H.AIR, ONE, GAS)
	_gas(w, 7, 7, H.STEAM, ONE)
	w.reset_energy_ambient(p)
	var e0 := H.total_energy(w)
	var s := H.all_active(w)
	var gp := GasPass.new()
	var peak := 0
	for _i in range(300):
		gp.run(w, p, NO_SKY, s)
		peak = maxi(peak, H.total_amount(w, H.STEAM))
	var lowest := 0
	for i in range(w.cell_count * CellWorld.SLOTS):
		lowest = mini(lowest, w.amount[i])
	var cells_with_steam := 0
	for cell in range(w.cell_count):
		if w.find_portion(cell, H.STEAM, GAS) >= 0:
			cells_with_steam += 1
	var ok := (e0 == 354_205 and peak == ONE and H.total_amount(w, H.STEAM) == ONE
		and H.total_amount(w, H.AIR) == 256 * ONE and H.total_energy(w) == e0 and lowest == 0
		and cells_with_steam == 41 and H.gas_of(w, 7, 7, H.STEAM) == 0)
	var msg := ("expected energy 354_205, steam exactly ONE after 300 ticks and never above it, air 256 ONE, "
		+ "energy unchanged, no negative amount, 41 cells with steam and none at (7,7); got %d, steam %d (peak %d), "
		+ "air %d, energy %d, lowest %d, %d cells, %d at (7,7)") % [
			e0, H.total_amount(w, H.STEAM), peak, H.total_amount(w, H.AIR), H.total_energy(w), lowest,
			cells_with_steam, H.gas_of(w, 7, 7, H.STEAM)]
	return H.result("gas_trace_loss_bounded", ok, msg)


static func _test_full_cell_beside_air_settles() -> Dictionary:
	## A full sand cell holding air 104_856 (C R_MIN_Q, pressure 2 ONE) beside
	## air ONE (pressure ONE), no sky, driven as the tick drives it
	## (begin_tick before each run). Each tick the link moves a quarter of
	## q_eq out of the full cell (12_482 at first, each quantity floored), so
	## the pressure difference falls by about three quarters a tick (787_970,
	## 592_504, 444_369, ..., 60_960 after tick 10) without growing or
	## flipping sign, until it is under PRESSURE_EPS_Q: after tick 19 (0-based)
	## the difference is 4020 and nothing moves at tick 20, so the chunk is
	## unmarked and asleep from tick 21; at rest the air cell holds 1_098_715
	## at 1435 and the full cell 54_717 at 2_400_327 (pinned by replay), the
	## air total 1_153_432. The air cell is a body of one, so pooling never
	## moves it. Break: drop the PRESSURE_EPS_Q check of the link (it creeps
	## on and sleeps later), or the quarter (the pair overshoots and flips).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, ONE)
	w.add_portion(1, H.SAND, ONE, POWDER)
	_gas(w, 1, 0, H.AIR, AIR_P2)
	w.reset_energy_ambient(p)
	var s := ChunkSleep.new(w.width, w.height)
	var gp := GasPass.new()
	var diffs := PackedInt64Array()
	var q_prev := w.gas_quantity(1)
	var last_sign := 0
	var flips := 0
	var grew := 0
	var first_asleep := -1
	for i in range(60):
		s.begin_tick()
		if first_asleep < 0 and s.active_count() == 0:
			first_asleep = i
		gp.run(w, p, NO_SKY, s)
		var d := absi(gp.field.pressure(0) - gp.field.pressure(1))
		if i >= 5 and d > diffs[i - 1]:
			grew += 1
		diffs.append(d)
		var q := w.gas_quantity(1)
		var sgn := 0 if q == q_prev else (1 if q > q_prev else -1)
		if i >= 5 and sgn != 0 and last_sign != 0 and sgn != last_sign:
			flips += 1
		if sgn != 0:
			last_sign = sgn
		q_prev = q
	s.begin_tick()
	var asleep := s.active_count() == 0
	var ok := (grew == 0 and flips == 0 and diffs[0] == 787_970 and diffs[9] == 60_960 and diffs[59] == 4020
		and diffs[59] < EPS and first_asleep == 21 and asleep and w.gas_quantity(0) == 1_098_715
		and w.gas_quantity(1) == 54_717 and w.energy[0] == 1435 and w.energy[1] == 2_400_327
		and H.total_amount(w, H.AIR) == ONE + AIR_P2)
	var msg := ("expected the pressure difference never growing or flipping after tick 5, 787_970 at tick 0, 60_960 "
		+ "at tick 10 and 4020 (under PRESSURE_EPS_Q) at the end, the chunk first asleep at tick 21 and asleep after "
		+ "a quiet tick, air 1_098_715 at 1435 / 54_717 at 2_400_327, total 1_153_432; got %d growing, %d flips, "
		+ "diffs %d / %d / %d, first asleep %d, asleep %s, %s, total %d") % [
			grew, flips, diffs[0], diffs[9], diffs[59], first_asleep, str(asleep), _cells_text(w),
			H.total_amount(w, H.AIR)]
	return H.result("gas_full_cell_beside_air_settles", ok, msg)


static func _test_pooling_levels_in_one_tick() -> Dictionary:
	## A puff of air 2 ONE at (0,0) of an empty sealed 4x4 is one body of 16
	## cells (C ONE each, the puff cell at ambient 2760): no link, parcel or
	## diffusion flux applies to it, and pooling levels it in the first tick
	## to p = mul_div(2 ONE, ONE, 16 ONE) = 131_072 in every cell (the puff
	## gives 1_966_080 and the fifteen deficits of 131_072 take exactly that),
	## the air total still 2 ONE and every 4-neighbour pair within
	## PRESSURE_EPS_Q (the worst 776, from the energy floors: the puff gives
	## mul_div(2760, 579_685, 618_331) = 2587 and keeps 173, the deliveries
	## land 172 or 173 and the last takes the remaining 174, so the cells
	## read 172 to 174 at coarse thermal mass 37, one energy quantum being
	## 1.7 degrees there). A second tick after begin_tick moves nothing and
	## marks nothing: the one-quantum temperature differences give the air
	## of five cells raw lifts of 5098 (173 under 172: weight 1228 against
	## the index 1234) and 4276 (174 under 173), under LIFT_EPS_Q 5242, so no
	## column is listed; the chunk is quiet at tick 2 and asleep from tick 3.
	## Break: skip pooling (2 ONE / 0 after one tick), let the second tick
	## move gas, or drop the lift floor (four columns listed and the chunk
	## marked every tick).
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2 * ONE)
	w.reset_energy_ambient(p)
	var s := H.awake(w)
	var gp := GasPass.new()
	gp.run(w, p, NO_SKY, s)
	var q := _quantities(w)
	var e := w.energy.duplicate()
	var worst_pair := 0
	var f := gp.field
	for cell in range(w.cell_count):
		if w.cell_x(cell) + 1 < w.width:
			worst_pair = maxi(worst_pair, absi(f.pressure(cell) - f.pressure(cell + 1)))
		if w.cell_y(cell) + 1 < w.height:
			worst_pair = maxi(worst_pair, absi(f.pressure(cell) - f.pressure(cell + w.width)))
	var level := PackedInt64Array()
	level.resize(16)
	level.fill(131_072)
	var energies := PackedInt64Array([173, 172, 172, 172, 172, 172, 172, 172, 172, 172, 173, 173, 173, 173, 173, 174])
	var first_ok := (q == level and e == energies and H.total_amount(w, H.AIR) == 2 * ONE and worst_pair == 776
		and s.changed[0] == 1)
	s.begin_tick()
	gp.run(w, p, NO_SKY, s)
	var second_ok := (_quantities(w) == level and w.energy == energies and s.changed[0] == 0
		and gp.advection.visited_columns == 0)
	s.begin_tick()
	var asleep := s.active_count() == 0
	var msg := ("expected every cell at 131_072 with energies %s after one tick, air total 2 ONE, worst pair 776, "
		+ "chunk marked; then the same quantities and energies after a second tick, unmarked with no column "
		+ "visited, and the chunk asleep at tick 3; got %s with %s, total %d, worst pair %d, marked %d; then %s "
		+ "with %s, marked %d, %d column(s), asleep %s") % [
			str(energies), str(q), str(e), H.total_amount(w, H.AIR), worst_pair, 1 if first_ok else 0,
			str(_quantities(w)), str(w.energy), s.changed[0], gp.advection.visited_columns, str(asleep)]
	return H.result("gas_pooling_levels_in_one_tick", first_ok and second_ok and asleep, msg)


static func _link_rate_case(permeability_q: int) -> PackedInt64Array:
	## 2x1: (0,0) sand ONE + air 104_856 (a pile, capacity R_MIN_Q, pressure
	## 2 ONE) beside (1,0) air ONE, at ambient; sand at the given
	## permeability; one tick. Returns the two gas quantities and energies.
	var p := H.make_props()
	p.permeability_q[H.SAND] = permeability_q
	var w := CellWorld.new(2, 1)
	w.add_portion(0, H.SAND, ONE, POWDER)
	_gas(w, 0, 0, H.AIR, AIR_P2)
	_gas(w, 1, 0, H.AIR, ONE)
	w.reset_energy_ambient(p)
	_run(w, p, NO_SKY, H.all_active(w))
	return PackedInt64Array([w.gas_quantity(0), w.gas_quantity(1), w.energy[0], w.energy[1]])


static func _test_link_rates() -> Dictionary:
	## The pile link moves q = ((perm_pair >> PORE_SHIFT) * q_eq) >> 20 with
	## PORE_SHIFT 2 (2.5 per second over TICK_HZ is a quarter; the
	## EQUALISE_SHIFT 2 clamp is implied, perm being at most ONE). A full
	## sand cell with air 104_856 (pressure 2 ONE) beside air ONE: q_eq =
	## mul_div(ONE, mul_div(52_428, ONE, 1_101_004) = 49_931, ONE) = 49_931.
	## At permeability ONE (perm >> 2 = 262_144) the quarter 12_482 moves
	## with mul_div(2_400_384, 3680, 536_901_316) = 16 of energy (fine mass of
	## 12_482 of air 3680 over the pile's): 92_374 at 2_400_368 / 1_061_058
	## at 1394. At
	## 524_288 (0.5) an eighth, 6241 with 8: 98_615 / 1_054_817, energies
	## 2_400_376 / 1386. At 0 the pair is skipped: 104_856 / ONE at 2_400_384
	## / 1378. The free cell is a body of one, so pooling leaves what the
	## link delivered; both cells hold air alone, so diffusion skips the
	## pair. Break: drop perm from the rate (the 0.5 case moves a quarter),
	## or shift by 1 (a half moves).
	var full := _link_rate_case(ONE)
	var half := _link_rate_case(FixedMath.from_ppm(500_000))
	var sealed := _link_rate_case(0)
	var ok := (GasPass.PORE_SHIFT == 2 and GasPass.EQUALISE_SHIFT == 2
		and full == PackedInt64Array([AIR_P2 - LINK_Q, ONE + LINK_Q, 2_400_368, 1394])
		and half == PackedInt64Array([AIR_P2 - 6241, ONE + 6241, 2_400_376, 1386])
		and sealed == PackedInt64Array([AIR_P2, ONE, 2_400_384, 1378]))
	var msg := ("expected PORE_SHIFT 2 and EQUALISE_SHIFT 2, [92_374, 1_061_058, 2_400_368, 1394] at permeability "
		+ "ONE, [98_615, 1_054_817, 2_400_376, 1386] at 524_288 and [104_856, 1_048_576, 2_400_384, 1378] at 0; "
		+ "got %d and %d, %s, %s, %s") % [
			GasPass.PORE_SHIFT, GasPass.EQUALISE_SHIFT, str(full), str(half), str(sealed)]
	return H.result("gas_link_rates", ok, msg)


static func _test_link_carries_composition_and_energy() -> Dictionary:
	## The link moves the source's whole mix, each portion the same fraction
	## of the listed quantity, with its energy by the fine chain. 2x1: (0,0)
	## sand ONE + air 52_428 + steam 52_428 at 333 degrees (coarse thermal
	## mass 524_316, energy floor(524_316 * 333 / 64) = 2_728_081, tau
	## 922_621, C (52_428 * 922_621) >> 20 = 46_130, pressure 2_383_470);
	## (1,0) air 524_288 + steam 524_288 at ambient (1405, pressure ONE). dp
	## = 1_334_894, q_eq = mul_div(1_334_894, mul_div(46_130, ONE, 1_094_706)
	## = 44_186, ONE) = 56_251, its quarter 14_062; the pile's 104_856 of gas
	## gives each portion (52_428 * 14_062) / 104_856 = 7031, the air's share
	## of the energy mul_div(2_728_081, 2073, 536_901_960) = 10 (fine mass of
	## 7031 of air) and the steam's mul_div(2_728_071, 2159, 536_899_887) =
	## 10: the pile keeps air 45_397 + steam 45_397 at 2_728_061 and the free
	## cell holds 531_319 of each at 1425; the energy 2_729_486 is unchanged.
	## The two mixes have equal mole fractions (524_288 each), so diffusion
	## moves nothing. Break: move the flux from the first gas slot only (the
	## pile keeps its 52_428 of steam), or carry no energy (the free cell
	## stays at 1405).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	w.add_portion(0, H.SAND, ONE, POWDER)
	_gas(w, 0, 0, H.AIR, AIR_P1)
	_gas(w, 0, 0, H.STEAM, AIR_P1)
	_gas(w, 1, 0, H.AIR, ONE / 2)
	_gas(w, 1, 0, H.STEAM, ONE / 2)
	w.reset_energy_ambient(p)
	w.energy[0] = w.energy_at(w.thermal_mass(0, p), 333 * TEMP)
	var e0 := H.total_energy(w)
	_run(w, p, NO_SKY, H.all_active(w))
	var ok := (e0 == 2_729_486 and w.energy[0] + 20 == 2_728_081 and H.gas_of(w, 0, 0, H.AIR) == 45_397
		and H.gas_of(w, 0, 0, H.STEAM) == 45_397 and H.gas_of(w, 1, 0, H.AIR) == 531_319
		and H.gas_of(w, 1, 0, H.STEAM) == 531_319 and w.energy[0] == 2_728_061 and w.energy[1] == 1425
		and H.total_energy(w) == e0)
	var msg := ("expected energy 2_729_486 (the pile at 2_728_081), then the pile at air 45_397 + steam 45_397 at "
		+ "2_728_061 and the free cell at 531_319 of each at 1425, energy unchanged; got %d, %s, energy %d") % [
			e0, _cells_text(w), H.total_energy(w)]
	return H.result("gas_link_carries_composition_and_energy", ok, msg)


static func _test_link_floor() -> Dictionary:
	## A link whose pressure difference is under PRESSURE_EPS_Q (5242) moves
	## nothing and marks nothing: a full sand cell with air 52_690 reads
	## mul_div(52_690, ONE, 52_428) = ONE + 5240 beside air ONE, so both
	## quantities are kept with the chunk unmarked. At air 52_691 the pile
	## reads ONE + 5260: q_eq = mul_div(5260, 49_931, ONE) = 250, its quarter
	## (262_144 * 250) >> 20 = 62 moves (fine mass 18, energy share 0): 52_629
	## / 1_048_638 and the chunk marked. The pressure of a pile at R_MIN_Q
	## moves 20 quanta per quantum of air, so 5242 itself is not readable;
	## 5240 and 5260 bracket it. Break: change PRESSURE_EPS_Q, or drop the
	## check (the 5240 case moves 62 and marks).
	var p := H.make_props()
	var w := CellWorld.new(2, 1)
	w.add_portion(0, H.SAND, ONE, POWDER)
	_gas(w, 0, 0, H.AIR, 52_690)
	_gas(w, 1, 0, H.AIR, ONE)
	w.reset_energy_ambient(p)
	var s := H.awake(w)
	var gp := _run(w, p, NO_SKY, s)
	var still := (gp.field.pressure(0) == ONE + 5240 and w.gas_quantity(0) == 52_690 and w.gas_quantity(1) == ONE
		and s.changed[0] == 0)
	var w2 := CellWorld.new(2, 1)
	w2.add_portion(0, H.SAND, ONE, POWDER)
	_gas(w2, 0, 0, H.AIR, 52_691)
	_gas(w2, 1, 0, H.AIR, ONE)
	w2.reset_energy_ambient(p)
	var f2 := GasField.new(w2)
	f2.refresh_all(w2, p)
	var p_before := f2.pressure(0)
	var s2 := H.awake(w2)
	_run(w2, p, NO_SKY, s2)
	var moved := (p_before == ONE + 5260 and w2.gas_quantity(0) == 52_629 and w2.gas_quantity(1) == ONE + 62
		and w2.energy[0] == 2_400_320 and w2.energy[1] == E_AIR and s2.changed[0] == 1)
	var ok := still and moved and EPS == 5242
	var msg := ("expected pressure ONE + 5240 with 52_690 / ONE kept and the chunk unmarked, pressure ONE + 5260 "
		+ "then 52_629 / 1_048_638 with it marked and no energy moved, PRESSURE_EPS_Q 5242; got %d, %d / %d marked "
		+ "%d; %d, %d / %d, energies %d / %d, marked %d; %d") % [
			gp.field.pressure(0), w.gas_quantity(0), w.gas_quantity(1), s.changed[0], p_before, w2.gas_quantity(0),
			w2.gas_quantity(1), w2.energy[0], w2.energy[1], s2.changed[0], EPS]
	return H.result("gas_link_floor", ok, msg)


static func _cross_case(active_left: int, active_right: int) -> PackedInt64Array:
	## 16x1 world (two chunks); (7,0) sand ONE + air 104_856 (a pile at
	## pressure 2 ONE) beside (8,0) air ONE across the chunk border, walls at
	## (6,0) and (9,0) so the border pair is the pile's only link and the free
	## cell a body of one that pooling leaves alone; active set per chunk; one
	## tick. Returns the two gas quantities and energies.
	var p := H.make_props()
	var w := CellWorld.new(16, 1)
	w.mask[6] = CellWorld.MASK_WALL
	w.mask[9] = CellWorld.MASK_WALL
	w.add_portion(7, H.SAND, ONE, POWDER)
	_gas(w, 7, 0, H.AIR, AIR_P2)
	_gas(w, 8, 0, H.AIR, ONE)
	w.reset_energy_ambient(p)
	_run(w, p, NO_SKY, H.half_awake(w, active_left, active_right))
	return PackedInt64Array([w.gas_quantity(7), w.gas_quantity(8), w.energy[7], w.energy[8]])


static func _test_link_cross_sleeping_pair() -> Dictionary:
	## A pile-free pair across a chunk border is listed once: from the pile
	## when its chunk is active, from the free cell only when the pile's
	## chunk sleeps. With the left chunk active, the right one, or both, the
	## quarter 12_482 of q_eq 49_931 moves once with 16 of energy: 92_374 at
	## 2_400_368 / 1_061_058 at 1394, never a second exchange on top of the
	## first; with neither active the pass returns at once: 104_856 / ONE at
	## 2_400_384 / 1378. Break: list the pair from both sides when both
	## chunks are active (two moves), or never from the free side (the
	## right-only case moves nothing).
	var moved := PackedInt64Array([AIR_P2 - LINK_Q, ONE + LINK_Q, 2_400_368, 1394])
	var left := _cross_case(1, 0)
	var right := _cross_case(0, 1)
	var both := _cross_case(1, 1)
	var neither := _cross_case(0, 0)
	var ok := (left == moved and right == moved and both == moved
		and neither == PackedInt64Array([AIR_P2, ONE, 2_400_384, 1378]))
	var msg := ("expected %s with the left chunk active, the right, and both, [104_856, 1_048_576, 2_400_384, 1378] "
		+ "with neither; got %s, %s, %s, %s") % [str(moved), str(left), str(right), str(both), str(neither)]
	return H.result("gas_link_cross_sleeping_pair", ok, msg)


static func _pile_row(air_mid: int, permeability_q: int) -> Array:
	## 3x1 of full sand cells (piles, capacity R_MIN_Q each) holding air
	## 52_428, air_mid and 52_428 at ambient, sand at the given permeability.
	## Returns [props, world].
	var p := H.make_props()
	p.permeability_q[H.SAND] = permeability_q
	var w := CellWorld.new(3, 1)
	for x in range(3):
		w.add_portion(x, H.SAND, ONE, POWDER)
	_gas(w, 0, 0, H.AIR, AIR_P1)
	_gas(w, 1, 0, H.AIR, air_mid)
	_gas(w, 2, 0, H.AIR, AIR_P1)
	w.reset_energy_ambient(p)
	return [p, w]


static func _test_sealed_pile_holds_pressure() -> Dictionary:
	## Pile-pile links obey the pair permeability. 3x1 of full sand cells
	## with air 52_428 / 209_712 / 52_428 (pressures ONE / 4 ONE / ONE): at
	## permeability 0 every pair is skipped, so ten ticks change nothing
	## (state hash unchanged) and mark nothing. At permeability ONE each pair
	## has q_eq = mul_div(3 ONE, mul_div(52_428, 52_428, 104_856) = 26_214,
	## ONE) = 78_642 and its quarter 19_660 moves out of the middle cell each
	## way, each flux a fraction of the live source: the first takes (209_712
	## * 19_660) / 209_712 = 19_660, the second (190_052 * 19_660) / 190_052
	## = 19_660, so 72_088 / 170_392 / 72_088, each flux carrying 25 of
	## energy (fine mass 5796 of 536_932_232 at 2_400_526): 2_400_340 /
	## 2_400_476 / 2_400_340. Break: skip pile-pile pairs (the permeable row
	## keeps 52_428 / 209_712 / 52_428), or apply the second flux as a
	## fraction of the snapshot quantity (the middle keeps 170_392 only
	## because the floors coincide here, so this break shows in the energies:
	## 25 and 25 from a live source, 25 and 24 from the snapshot).
	var sealed: Array = _pile_row(AIR_P4, 0)
	var ps: CellProps = sealed[0]
	var w: CellWorld = sealed[1]
	var hash_0 := w.state_hash()
	var s := H.awake(w)
	var gp := GasPass.new()
	for _i in range(10):
		gp.run(w, ps, NO_SKY, s)
	var held := w.state_hash() == hash_0 and s.changed[0] == 0
	var open: Array = _pile_row(AIR_P4, ONE)
	var po: CellProps = open[0]
	var w2: CellWorld = open[1]
	var e_mid := w2.energy[1]
	_run(w2, po, NO_SKY, H.all_active(w2))
	var spread := (e_mid == 2_400_526
		and _quantities(w2) == PackedInt64Array([AIR_P1 + PILE_Q, AIR_P4 - 2 * PILE_Q, AIR_P1 + PILE_Q])
		and w2.energy == PackedInt64Array([2_400_340, 2_400_476, 2_400_340]))
	var msg := ("expected the sealed row unchanged and unmarked after ten ticks, then the permeable row from the "
		+ "middle's 2_400_526 to 72_088 / 170_392 / 72_088 at 2_400_340 / 2_400_476 / 2_400_340 after one tick; "
		+ "got unchanged %s marked %d, then %d, %s") % [
			str(w.state_hash() == hash_0), s.changed[0], e_mid, _cells_text(w2)]
	return H.result("gas_sealed_pile_holds_pressure", held and spread, msg)


static func _test_sealed_pile_blocks_all_three_transports() -> Dictionary:
	## A permeability-0 pile seals the link, the advection step and diffusion
	## alike (design 4.1; the Task 9 ruling makes a sealed pair's lift 0).
	## 1x3: (0,0) air ONE; (0,1) sand ONE + air 52_428 with sand at
	## permeability 0 (a pile whose pair permeability is 0); (0,2) steam ONE
	## + air ONE (pressure 2 ONE). The link (0,1)-(0,2) has perm_pair 0 and is
	## skipped; the steam parcel under the sealed pile has no lift and no
	## column is visited; both diffusion pairs are skipped at perm_pair 0;
	## (0,0) and (0,2) are bodies of one at their own pressure. Twenty ticks
	## leave the state hash unchanged. Break: gate only the link by perm
	## (steam enters the pore and climbs out).
	var p := H.make_props()
	p.permeability_q[H.SAND] = 0
	var w := CellWorld.new(1, 3)
	_gas(w, 0, 0, H.AIR, ONE)
	w.add_portion(1, H.SAND, ONE, POWDER)
	_gas(w, 0, 1, H.AIR, AIR_P1)
	_gas(w, 0, 2, H.STEAM, ONE)
	_gas(w, 0, 2, H.AIR, ONE)
	w.reset_energy_ambient(p)
	var hash_0 := w.state_hash()
	var s := H.all_active(w)
	var gp := GasPass.new()
	var visited := 0
	for _i in range(20):
		gp.run(w, p, NO_SKY, s)
		visited += gp.advection.visited_columns
	var ok := (gp.field.perm[1] == 0 and gp.field.kind[1] == GasField.KIND_PILE and visited == 0
		and w.state_hash() == hash_0 and H.gas_of(w, 0, 2, H.STEAM) == ONE and H.gas_of(w, 0, 1, H.AIR) == AIR_P1)
	var msg := ("expected the pile at permeability 0, no column visited in 20 ticks and the state unchanged; got "
		+ "perm %d, kind %d, %d column visits, unchanged %s: %s") % [
			gp.field.perm[1], gp.field.kind[1], visited, str(w.state_hash() == hash_0), _cells_text(w)]
	return H.result("gas_sealed_pile_blocks_all_three_transports", ok, msg)


static func _pile_column(permeability_q: int) -> Array:
	## 1x8: (0,0) sky with air ONE; (0,1), (0,2), (0,3) air ONE; (0,4), (0,5),
	## (0,6) sand ONE + air 52_428 (piles at pressure ONE); (0,7) steam ONE +
	## air ONE (pressure 2 ONE); all at ambient; sand at the given
	## permeability. Returns [props, world].
	var p := H.make_props()
	p.permeability_q[H.SAND] = permeability_q
	var w := CellWorld.new(1, 8)
	w.mask[0] = CellWorld.MASK_SKY
	for y in range(4):
		_gas(w, 0, y, H.AIR, ONE)
	for y in range(4, 7):
		w.add_portion(w.idx(0, y), H.SAND, ONE, POWDER)
		_gas(w, 0, y, H.AIR, AIR_P1)
	_gas(w, 0, 7, H.STEAM, ONE)
	_gas(w, 0, 7, H.AIR, ONE)
	w.reset_energy_ambient(p)
	return [p, w]


static func _steam_rows(w: CellWorld) -> PackedInt64Array:
	## The steam of each row of a one-cell-wide world, top down.
	var rows := PackedInt64Array()
	for y in range(w.height):
		rows.append(H.gas_of(w, 0, y, H.STEAM))
	return rows


static func _pore_steam(w: CellWorld) -> int:
	## The most steam held by any of the three pore cells of _pile_column.
	var most := 0
	for y in range(4, 7):
		most = maxi(most, H.gas_of(w, 0, y, H.STEAM))
	return most


static func _test_steam_emerges_through_pile() -> Dictionary:
	## Steam under a three-cell pile reaches the sky through the pores
	## (design 4.3, 4.4), while a sealed pile holds it. The _pile_column
	## world with sky [(0,0)]. Tick 1 in run order: the link (0,6)-(0,7)
	## (q_eq 49_931, quarter 12_482) moves (ONE * 12_482) / 2 ONE = 6241 of
	## each gas of (0,7) into the pore; advection then walks that steam up a
	## pore per two substeps at half lift (6241 up, 6241 of the pore's air
	## down, each step keeping the pair's quantity) into (0,2) by substep 8,
	## and splits the (0,7) parcel at the pore, up = min(1_042_335, Q_u) of
	## the pore's gas, two pore's worths of 52_428 following it with the
	## steam always the feeding portion of a mixed cell (the greatest lift);
	## after the tick the steam per row is [0, 124, 7040, 51_453, 1100,
	## 50_534, 13_654, 924_671] (diffusion's 124 at (0,1) and 923 of the
	## 7040 at (0,2)), nothing yet through the sky, (0,7) at pressure
	## 2_086_164 (below 2 ONE by the link's loss) and no pore above 104_857.
	## Over 30 ticks every quantum of the steam leaves through the sky (the
	## sum of left[STEAM] is ONE, the last 179 at tick 10, none left in the
	## world from tick 20), the pores never hold more than 82_650, (0,7)
	## ends at pressure 1_998_583 and the books close exactly: air in the
	## world plus net left is 5 ONE + 3 * 52_428 and the energy likewise its
	## initial 7_209_272 (pinned by replay). With sand at permeability 0 the
	## same 30 ticks move nothing above (0,7): the state hash is unchanged,
	## (0,7) at pressure 2 ONE, nothing left. Break: cap the advection step
	## at spare room (a pore at pressure ONE has none, so no steam emerges),
	## gate advection by perm but not the link (the sealed column's (0,7)
	## loses pressure), or feed the carry by slot order (a warmed air
	## portion under the sky starves the steam: 584_897 is still inside
	## after 30 ticks).
	var open: Array = _pile_column(ONE)
	var p: CellProps = open[0]
	var w: CellWorld = open[1]
	var sky := PackedInt32Array([0])
	var air_0 := H.total_amount(w, H.AIR)
	var e_0 := H.total_energy(w)
	var s := H.all_active(w)
	var gp := GasPass.new()
	gp.run(w, p, sky, s)
	var rows_1 := _steam_rows(w)
	var p7_1 := gp.field.pressure(7)
	var left_1 := _left(gp, H.STEAM)
	var left_sum := left_1
	var net_air := gp.ledger.net(H.AIR)
	var net_e := gp.ledger.energy_net()
	var pores_most := _pore_steam(w)
	for _i in range(29):
		gp.run(w, p, sky, s)
		left_sum += _left(gp, H.STEAM)
		net_air += gp.ledger.net(H.AIR)
		net_e += gp.ledger.energy_net()
		pores_most = maxi(pores_most, _pore_steam(w))
	var p7_30 := gp.field.pressure(7)
	var open_ok := (rows_1 == PackedInt64Array([0, 124, 7040, 51_453, 1100, 50_534, 13_654, 924_671])
		and p7_1 == 2_086_164 and left_1 == 0 and left_sum == ONE and H.total_amount(w, H.STEAM) == 0
		and pores_most == 82_650 and pores_most < AIR_P2 and p7_30 == 1_998_583
		and H.total_amount(w, H.AIR) + net_air == air_0 and air_0 == 5 * ONE + 3 * AIR_P1
		and H.total_energy(w) + net_e == e_0 and e_0 == 7_209_272)
	var sealed: Array = _pile_column(0)
	var ps: CellProps = sealed[0]
	var w2: CellWorld = sealed[1]
	var hash_0 := w2.state_hash()
	var s2 := H.all_active(w2)
	var gp2 := GasPass.new()
	var left_sealed := 0
	for _i in range(30):
		gp2.run(w2, ps, sky, s2)
		left_sealed += _left(gp2, H.STEAM)
	var sealed_ok := w2.state_hash() == hash_0 and gp2.field.pressure(7) == 2 * ONE and left_sealed == 0
	var msg := ("expected after tick 1 steam per row [0, 124, 7040, 51_453, 1100, 50_534, 13_654, 924_671], (0,7) at "
		+ "2_086_164, nothing left; over 30 ticks all ONE left and none inside, pores at most 82_650, (0,7) at "
		+ "1_998_583, the books closed on %d of air and energy 7_209_272; sealed: unchanged, (0,7) at 2 ONE, nothing "
		+ "left; got %s, %d, %d; %d left, %d inside, pores %d, (0,7) %d, books air %d, energy %d (of %d); sealed: "
		+ "unchanged %s, (0,7) %d, left %d") % [
			5 * ONE + 3 * AIR_P1, str(rows_1), p7_1, left_1, left_sum, H.total_amount(w, H.STEAM), pores_most,
			p7_30, H.total_amount(w, H.AIR) + net_air, H.total_energy(w) + net_e, e_0,
			str(w2.state_hash() == hash_0), gp2.field.pressure(7), left_sealed]
	return H.result("gas_steam_emerges_through_pile", open_ok and sealed_ok, msg)


static func _test_sky_reset_and_ledger() -> Dictionary:
	## The sky reset rewrites a listed cell to air ONE at ambient and books
	## the difference. A 1x1 sky cell holding steam ONE at 373 degrees
	## (energy floor(314 * 373 / 64) = 1830): the steam's net is its whole
	## ONE, left with all of the cell's energy (its fine mass is the cell's);
	## the missing air counts ONE entered with ambient_energy_of(ONE, air) =
	## 1378; the cell ends with air ONE alone (count 1) at exactly 1378, the
	## residual 1830 - 1378 - 1830 + 1378 = 0, energy_net() 452 = before minus
	## after, and its chunk marked. A sky cell already at air ONE and 1378 has
	## a zero net in amount and energy: the ledger stays empty, the chunk is
	## unmarked and the cell untouched. Break: book the full content as left
	## and the full air as entered on a quiet cell (ledger non-empty), or
	## forget the energy (the steam cell's energy left is 0).
	var p := H.make_props()
	var w := CellWorld.new(1, 1)
	w.mask[0] = CellWorld.MASK_SKY
	_gas(w, 0, 0, H.STEAM, ONE)
	w.energy[0] = w.energy_at(w.thermal_mass(0, p), 373 * TEMP)
	var e0 := w.energy[0]
	var s := H.awake(w)
	var gp := _run(w, p, PackedInt32Array([0]), s)
	var reset_ok := (e0 == 1830 and H.gas_of(w, 0, 0, H.AIR) == ONE and w.count[0] == 1 and w.energy[0] == E_AIR
		and _left(gp, H.STEAM) == ONE and _entered(gp, H.AIR) == ONE and gp.ledger.energy_left == 1830
		and gp.ledger.energy_entered == E_AIR and gp.ledger.energy_net() == 452 and s.changed[0] == 1)
	var reset := "%s, left[STEAM] %d, entered[AIR] %d, energy left %d entered %d net %d, changed[0] %d" % [
		_slots_text(w, 0), _left(gp, H.STEAM), _entered(gp, H.AIR), gp.ledger.energy_left,
		gp.ledger.energy_entered, gp.ledger.energy_net(), s.changed[0]]
	var w2 := CellWorld.new(1, 1)
	w2.mask[0] = CellWorld.MASK_SKY
	_gas(w2, 0, 0, H.AIR, ONE)
	w2.reset_energy_ambient(p)
	var s2 := H.awake(w2)
	var gp2 := _run(w2, p, PackedInt32Array([0]), s2)
	var quiet_ok := (gp2.ledger.left.is_empty() and gp2.ledger.entered.is_empty() and gp2.ledger.energy_left == 0
		and gp2.ledger.energy_entered == 0 and s2.changed[0] == 0 and gp2.field.touched.is_empty()
		and H.gas_of(w2, 0, 0, H.AIR) == ONE and w2.count[0] == 1 and w2.energy[0] == E_AIR)
	var quiet := "left %s, entered %s, energy left %d entered %d, changed[0] %d, %d touched, %s" % [
		str(gp2.ledger.left), str(gp2.ledger.entered), gp2.ledger.energy_left, gp2.ledger.energy_entered,
		s2.changed[0], gp2.field.touched.size(), _slots_text(w2, 0)]
	var msg := ("expected the steam cell (1830) reset to air ONE alone at 1378 with left[STEAM] ONE, entered[AIR] "
		+ "ONE, energy left 1830 and entered 1378 (net 452) and its chunk marked, and the quiet cell with an empty "
		+ "ledger, no mark and no touch; got energy %d, %s; quiet: %s") % [e0, reset, quiet]
	return H.result("gas_sky_reset_and_ledger", reset_ok and quiet_ok, msg)


static func _test_sky_takes_parcel() -> Dictionary:
	## A parcel may enter a sky cell on the top row and the reset books it.
	## 1x3: (0,0) mask SKY listed as sky, air ONE; (0,1) air ONE; (0,2) steam
	## ONE + air ONE at ambient (2815). One tick, in run order: no pile, so
	## no link; advection exchanges the steam up whole at substep 2 (up =
	## min(ONE, ONE), air ONE down with 1378, the steam with 1436 of 2815)
	## and again at substep 4 into the sky cell, where its motion ends;
	## diffusion between the sky cell and (0,1) moves 20_971 of steam down
	## (28) and 20_971 of air up (27); pooling of the sky body {(0,1), (0,2)}
	## at ONE takes (0,1)'s surplus 761 (air 745 + steam 15, each share
	## carrying 0) and (0,2)'s 1_047_436 of air (1376) into the pool, has no
	## deficit and pushes the pool's 1_048_196 into the exit cell (0,1), which
	## first gives all of its own mix, air 1_026_860 (1350) + steam 20_956
	## (29), to the sky and then takes the pool (air 1_048_181 + steam 15 at
	## 1376); the reset then returns the sky cell's steam 1_027_605 as left
	## with mul_div(1435, 315_606, 321_790) = 1407 (all but its air's share)
	## and counts its missing air 1_027_605 as entered with 1350.
	## After the tick: steam 15 in the world (the pool's trace, back in
	## (0,1)), left[STEAM] 1_048_561, left[AIR] 1_026_860, entered[AIR]
	## 1_027_605, energy left 2786 and entered 1350, (0,2) at air 1_049_716
	## (1381) and pressure 1_048_956 (inside its band), the air books 3 ONE
	## and the energy books 5571, no index error on the top row. Break:
	## refuse sky as an advection target (steam stays at (0,1) and leaves
	## only by diffusion), or skip diffusion with a sky cell (left[AIR] ONE,
	## entered[AIR] ONE).
	var w := CellWorld.new(1, 3)
	var p := H.make_props()
	w.mask[0] = CellWorld.MASK_SKY
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 0, 1, H.AIR, ONE)
	_gas(w, 0, 2, H.STEAM, ONE)
	_gas(w, 0, 2, H.AIR, ONE)
	w.reset_energy_ambient(p)
	var e0 := H.total_energy(w)
	var gp := _run(w, p, PackedInt32Array([0]), H.all_active(w))
	var l := gp.ledger
	var ok := (e0 == 5571 and H.total_amount(w, H.STEAM) == 15 and H.gas_of(w, 0, 1, H.STEAM) == 15
		and H.gas_of(w, 0, 1, H.AIR) == 1_048_181 and w.energy[1] == 1376 and H.gas_of(w, 0, 0, H.AIR) == ONE
		and w.count[0] == 1 and w.energy[0] == E_AIR and H.gas_of(w, 0, 2, H.AIR) == 1_049_716 and w.energy[2] == 1381
		and _left(gp, H.STEAM) == 1_048_561 and _left(gp, H.AIR) == 1_026_860 and _entered(gp, H.AIR) == 1_027_605
		and not l.entered.has(H.STEAM) and l.energy_left == 2786 and l.energy_entered == 1350
		and gp.field.pressure(2) == 1_048_956 and H.total_amount(w, H.AIR) + l.net(H.AIR) == 3 * ONE
		and H.total_energy(w) + l.energy_net() == e0)
	var msg := ("expected energy 5571, then steam 15 in (0,1) with air 1_048_181 at 1376, the sky cell at air ONE and "
		+ "1378, (0,2) air 1_049_716 at 1381 and pressure 1_048_956, left[STEAM] 1_048_561, left[AIR] 1_026_860, "
		+ "entered[AIR] 1_027_605, energy left 2786 entered 1350, air books 3 ONE, energy books 5571; got %d, %s, "
		+ "steam %d, pressure %d, left[STEAM] %d, left[AIR] %d, entered %s, energy left %d entered %d, air books %d, "
		+ "energy books %d") % [
			e0, _cells_text(w), H.total_amount(w, H.STEAM), gp.field.pressure(2), _left(gp, H.STEAM),
			_left(gp, H.AIR), str(l.entered), l.energy_left, l.energy_entered,
			H.total_amount(w, H.AIR) + l.net(H.AIR), H.total_energy(w) + l.energy_net()]
	return H.result("gas_sky_takes_parcel", ok, msg)


static func _test_bodies_rebuilt_on_kind_change() -> Dictionary:
	## Body labels are rebuilt only after a snapshot changed a kind (design
	## 4.2). 3x1 of air ONE at ambient: the first tick builds one body,
	## labels [0, 0, 0]. Then (1,0) loses its air and gains sand ONE at
	## ambient (a pile) and is marked: the next tick's snapshot raises
	## kinds_changed and rebuilds, two bodies with labels [0, -1, 1], while
	## the pile's links draw 12_482 (16 of energy) from each side: 1_036_094
	## at 1362 / 24_964 at 2_400_283 / 1_036_094 at 1362. A third tick, awake
	## through a mark on (0,0), moves gas only (the pile at 24_964 reads
	## pressure 499_... under its neighbours' and draws 6372 more from each:
	## 1_029_722 / 37_708 / 1_029_722): kinds are unchanged, kinds_changed
	## stays false after the tick and the labels are the previous tick's
	## exactly, still two bodies. Break: rebuild every tick (the arrays stay
	## equal, so the test also pins kinds_changed false after the third tick
	## and the labels differing between ticks 1 and 2).
	var w := CellWorld.new(3, 1)
	var p := H.make_props()
	for x in range(3):
		_gas(w, x, 0, H.AIR, ONE)
	w.reset_energy_ambient(p)
	var s := H.awake(w)
	var gp := GasPass.new()
	gp.run(w, p, NO_SKY, s)
	var count_1 := gp.field.body_count
	var labels_1 := gp.field.body_of.duplicate()
	var slot := w.find_portion(1, H.AIR, GAS)
	w.amount[CellWorld.SLOTS + slot] = 0
	w.compact(1)
	w.add_portion(1, H.SAND, ONE, POWDER)
	w.set_ambient(1, p)
	s.mark_cell(1)
	s.begin_tick()
	gp.run(w, p, NO_SKY, s)
	var count_2 := gp.field.body_count
	var labels_2 := gp.field.body_of.duplicate()
	var q_2 := _quantities(w)
	var e_2 := w.energy.duplicate()
	s.mark_cell(0)
	s.begin_tick()
	gp.run(w, p, NO_SKY, s)
	var ok := (count_1 == 1 and labels_1 == PackedInt32Array([0, 0, 0]) and count_2 == 2
		and labels_2 == PackedInt32Array([0, -1, 1]) and labels_1 != labels_2
		and q_2 == PackedInt64Array([ONE - LINK_Q, 2 * LINK_Q, ONE - LINK_Q])
		and e_2 == PackedInt64Array([1362, 2_400_283, 1362]) and gp.field.body_of == labels_2
		and gp.field.body_count == 2 and not gp.field.kinds_changed
		and _quantities(w) == PackedInt64Array([1_029_722, 37_708, 1_029_722]))
	var msg := ("expected 1 body with labels [0, 0, 0], then 2 bodies with labels [0, -1, 1] and 1_036_094 / 24_964 "
		+ "/ 1_036_094 at 1362 / 2_400_283 / 1362 after the sand, then the same labels, 2 bodies, kinds_changed "
		+ "false and 1_029_722 / 37_708 / 1_029_722 after a gas-only tick; got %d body(ies) %s, then %d %s with %s "
		+ "at %s, then %s with %d body(ies), kinds_changed %s, %s") % [
			count_1, str(labels_1), count_2, str(labels_2), str(q_2), str(e_2), str(gp.field.body_of),
			gp.field.body_count, str(gp.field.kinds_changed), str(_quantities(w))]
	return H.result("gas_bodies_rebuilt_on_kind_change", ok, msg)


static func _pile_face_case(permeability_q: int) -> Array:
	## 2x1: (0,0) air ONE; (1,0) sand ONE / 2 + steam ONE / 2, a pile (powder
	## at POWDER_SOLID_Q) with room ONE / 2, so pressure ONE like its
	## neighbour, at ambient (1378 and 1_200_842), sand at the given
	## permeability; one tick. Returns [world, pass].
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	p.permeability_q[H.SAND] = permeability_q
	_gas(w, 0, 0, H.AIR, ONE)
	w.add_portion(1, H.SAND, ONE / 2, POWDER)
	_gas(w, 1, 0, H.STEAM, ONE / 2)
	w.reset_energy_ambient(p)
	return [w, _run(w, p, NO_SKY, H.all_active(w))]


static func _test_diffusion_min_q() -> Dictionary:
	## Diffusion scales with min(Q_a, Q_b) and crosses a pile face at its
	## permeability. Air ONE beside a pile of sand ONE / 2 + steam ONE / 2
	## (pressure ONE, perm ONE, both at ambient): no link moves and pooling
	## leaves the free body of one. scale = ((min(ONE, 524_288) * ONE) >> 20)
	## / 50 = 10_485 (20_971 with max(Q)): air 1_038_091 + steam 10_485 left
	## (1379: the steam's 14 in, the air's 13 out) and steam 513_803 + air
	## 10_485 right (1_200_841), quantities ONE and 524_288 unchanged. Break:
	## use max(Q).
	var r: Array = _pile_face_case(ONE)
	var w: CellWorld = r[0]
	var gp: GasPass = r[1]
	var ok := (gp.field.kind[1] == GasField.KIND_PILE and gp.field.perm[1] == ONE
		and H.gas_of(w, 0, 0, H.AIR) == ONE - 10_485 and H.gas_of(w, 0, 0, H.STEAM) == 10_485
		and H.gas_of(w, 1, 0, H.STEAM) == ONE / 2 - 10_485 and H.gas_of(w, 1, 0, H.AIR) == 10_485
		and w.gas_quantity(0) == ONE and w.gas_quantity(1) == ONE / 2 and w.energy[0] == 1379
		and w.energy[1] == 1_200_841)
	var msg := ("expected a pile at perm ONE, air 1_038_091 + steam 10_485 at 1379 left and steam 513_803 + air "
		+ "10_485 at 1_200_841 right, quantities ONE and 524_288; got kind %d perm %d, %s, quantities %d / %d") % [
			gp.field.kind[1], gp.field.perm[1], _cells_text(w), w.gas_quantity(0), w.gas_quantity(1)]
	return H.result("gas_diffusion_min_q", ok, msg)


static func _test_no_cap_at_tick_dt() -> Dictionary:
	## The pass defines no float-era constant: its constant map holds exactly
	## DIFF_DIVISOR 50, PORE_SHIFT 2 and EQUALISE_SHIFT 2, and none of CAP,
	## PRESSURE_RATE, BUOY_RATE, SKY_RATE, DIFF_RATE, PORE_RATE, RISE_SPEED,
	## EQUALISE_FRACTION, R_MIN, T_ZERO, MOVE_EPS or PRESSURE_EPS (R_MIN_Q
	## lives on CellWorld, PRESSURE_EPS_Q on GasField, the rise rate on
	## GasAdvection); and at the tick rate pure air beside pure steam still
	## exchanges 20_971 each way with no per-move cap. Break: leave a removed
	## constant in place, or add a float one.
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 1, 0, H.STEAM, ONE)
	w.reset_energy_ambient(p)
	_run(w, p, NO_SKY, H.all_active(w))
	var script: GDScript = GasPass.new().get_script()
	var constants := script.get_script_constant_map()
	var names := PackedStringArray()
	for key in constants.keys():
		names.append(String(key))
	names.sort()
	var expected := PackedStringArray(["DIFF_DIVISOR", "EQUALISE_SHIFT", "PORE_SHIFT"])
	var ok := (names == expected and int(constants["DIFF_DIVISOR"]) == 50 and int(constants["PORE_SHIFT"]) == 2
		and int(constants["EQUALISE_SHIFT"]) == 2 and H.gas_of(w, 0, 0, H.STEAM) == DIFF_Q
		and H.gas_of(w, 1, 0, H.AIR) == DIFF_Q)
	var msg := ("expected the constant map %s with values 50, 2, 2 and 20_971 of each gas exchanged; got %s, steam "
		+ "%d, air %d") % [
		str(expected), str(constants), H.gas_of(w, 0, 0, H.STEAM), H.gas_of(w, 1, 0, H.AIR)]
	return H.result("gas_no_cap_at_tick_dt", ok, msg)


static func _sealed_row_24() -> CellWorld:
	## 24x1 sealed air ONE at ambient (three chunks), one body.
	var w := CellWorld.new(24, 1)
	for x in range(24):
		_gas(w, x, 0, H.AIR, ONE)
	return w


static func _test_snapshot_refreshes_changed_chunk() -> Dictionary:
	## The snapshot refreshes the cells of every chunk that is active or that
	## an earlier pass of the tick changed, so an energy the heat pass set in
	## a sleeping chunk reaches pooling the same tick (design 4.1). The 24x1
	## sealed row; a first tick with every chunk active builds the field and
	## moves nothing. Then (0,0) is marked and the tick begun: chunks 0 and 1
	## active, chunk 2 asleep; as the heat pass would, (23,0) is set to twice
	## its ambient energy (2756, tau ONE / 2, capacity 524_288) and marked
	## changed without being active. The second tick's pooling reads the
	## refreshed capacity: p = mul_div(24 ONE, ONE, 23 ONE + 524_288) =
	## 1_070_886, the hot cell's target (1_070_886 * 524_288) >> 20 = 535_443,
	## so it gives 513_133 (fine 151_293 of 309_165: 1348 of its 2756) and
	## each of the other 23 cells, 22_310 below target, takes mul_div(22_310,
	## 513_133, 513_130) = 22_310 with 58 or 59, the pool's 3 and 1 returning
	## to the giver: 1_070_886 in each cold cell (1436 or 1437) and 535_446 at
	## 1409 in the hot one, the air total 24 ONE, all three chunks marked.
	## Break: refresh only the active chunks' cells in the snapshot (the hot
	## cell's cached capacity stays ONE, nothing is out of band and every
	## cell keeps ONE).
	var w := _sealed_row_24()
	var p := H.make_props()
	w.reset_energy_ambient(p)
	var s := H.awake(w)
	var gp := GasPass.new()
	gp.run(w, p, NO_SKY, s)
	s.mark_cell(0)
	s.begin_tick()
	w.energy[23] = 2 * w.e_ambient(w.thermal_mass(23, p))
	s.mark_cell(23)
	var staged := (s.active == PackedInt32Array([1, 1, 0]) and s.changed == PackedInt32Array([0, 0, 1])
		and w.energy[23] == 2756)
	gp.run(w, p, NO_SKY, s)
	var level := true
	for x in range(23):
		level = level and w.gas_quantity(x) == 1_070_886 and (w.energy[x] == 1436 or w.energy[x] == 1437)
	var ok := (staged and w.gas_quantity(23) == 535_446 and w.energy[23] == 1409 and level
		and w.energy[0] == 1436 and w.energy[22] == 1437 and H.total_amount(w, H.AIR) == 24 * ONE
		and s.changed == PackedInt32Array([1, 1, 1]))
	var msg := ("expected chunks [1, 1, 0] active with [0, 0, 1] changed and the hot cell at 2756, then the hot cell "
		+ "at 535_446 and 1409, the other 23 at 1_070_886 and 1436 or 1437, air total 24 ONE, every chunk marked; "
		+ "got staged %s, hot cell %d at %d, (0,0) %d at %d, (22,0) %d at %d, level %s, total %d, changed %s") % [
			str(staged), w.gas_quantity(23), w.energy[23], w.gas_quantity(0), w.energy[0], w.gas_quantity(22),
			w.energy[22], str(level), H.total_amount(w, H.AIR), str(s.changed)]
	return H.result("gas_snapshot_refreshes_changed_chunk", ok, msg)


static func _test_field_exact_at_tick_end() -> Dictionary:
	## Every cell a step changes is touched and the run ends with the touched
	## cells refreshed, so the field is exact when the tick ends, in sleeping
	## chunks too (design 4.1). The 24x1 sealed row built by a first tick
	## with every chunk active. Then (0,0) is marked, the tick begun (chunks
	## 0 and 1 active, chunk 2 asleep) and air 104_857 added at (0,0) at
	## ambient (set_ambient: 1515, tau ONE): pooling levels the body to p =
	## mul_div(24 ONE + 104_857, ONE, 24 ONE) = ONE + 4369, the puff cell
	## giving 100_488 and each other cell taking 4369, every one of them
	## marked (the Task 10 ruling: pooling marks every cell it changed, so
	## chunk 2, asleep this tick, wakes for the next); the pool's last quantum
	## returns to the giver (1_052_946 beside 1_052_945 each). After the tick
	## the touched list is empty and every cell's cached quantity and
	## capacity equal the world's: (23,0), asleep during the tick, is cached
	## at 1_052_945 with capacity 1_050_090 (its 7 quanta of energy warmed it
	## a hair). Break: drop the run's final refresh_touched ((23,0) stays
	## cached at ONE and 23 cells stay listed), or mark only above the band
	## (changed [1, 0, 0]).
	var w := _sealed_row_24()
	var p := H.make_props()
	w.reset_energy_ambient(p)
	var s := H.awake(w)
	var gp := GasPass.new()
	gp.run(w, p, NO_SKY, s)
	s.mark_cell(0)
	s.begin_tick()
	_gas(w, 0, 0, H.AIR, 104_857)
	w.set_ambient(0, p)
	var e_puff := w.energy[0]
	gp.run(w, p, NO_SKY, s)
	var f := gp.field
	var exact := true
	for cell in range(w.cell_count):
		exact = (exact and f.quantity[cell] == w.gas_quantity(cell)
			and f.capacity[cell] == GasField.capacity_of(w, cell, p) and f.sole[cell] == GasPass._sole_gas(w, cell))
	var ok := (e_puff == 1515 and f.touched.is_empty() and exact and f.quantity[23] == ONE + 4369
		and f.capacity[23] == 1_050_090 and w.gas_quantity(23) == ONE + 4369 and w.gas_quantity(0) == ONE + 4370
		and H.total_amount(w, H.AIR) == 24 * ONE + 104_857 and s.changed == PackedInt32Array([1, 1, 1]))
	var msg := ("expected the puff at 1515, an empty touched list, every cached quantity and capacity equal to the "
		+ "world's, (23,0) at 1_052_945 with capacity 1_050_090 in the cache and the world, (0,0) at 1_052_946, "
		+ "changed [1, 1, 1]; got %d, %d touched, exact %s, (23,0) cached %d / %d, world %d, (0,0) %d, total %d, "
		+ "changed %s") % [
			e_puff, f.touched.size(), str(exact), f.quantity[23], f.capacity[23], w.gas_quantity(23),
			w.gas_quantity(0), H.total_amount(w, H.AIR), str(s.changed)]
	return H.result("gas_field_exact_at_tick_end", ok, msg)


static func _second_world_case(gp: GasPass, w: CellWorld, p: CellProps) -> bool:
	## Runs gp on w and a fresh pass on a copy of w, each with every chunk
	## active; whether the two fields agree array for array (_fields_agree:
	## the caches, sole, kinds_changed and the bodies) and the two worlds
	## hash equal.
	var copy := CellWorld.new(w.width, w.height)
	copy.copy_from(w)
	var fresh := GasPass.new()
	gp.run(w, p, NO_SKY, H.all_active(w))
	fresh.run(copy, p, NO_SKY, H.all_active(copy))
	return _fields_agree(gp.field, fresh.field) and w.state_hash() == copy.state_hash()


static func _test_snapshot_list_second_world() -> Dictionary:
	## A pass handed a second world of another size gives what a fresh pass
	## gives (Review Focus 3): its scratch, sized for the first world, grows
	## for the second. One GasPass runs the 24x1 sealed row (24 cells), then a
	## 16x16 world of air ONE with steam ONE added at (8,8) (256 cells, the
	## steam diffusing), then the row again (24 cells, the scratch now longer
	## than the world); before each run the world is copied and a fresh
	## GasPass runs the copy, every chunk active in both. After each run the
	## two fields are equal array for array (kind, tau, capacity, quantity,
	## density, perm, sole, kinds_changed, body_of, body_cells, body_start,
	## body_size, body_touches_sky, body_count) and the two worlds' state
	## hashes are equal. A differential test: it passes on any snapshot that
	## lists the cells it should, and fails on a pass whose scratch kept the
	## first world's size. Break: _refresh_cells sized at the pass's first
	## world alone (the second run writes past its end).
	var p := H.make_props()
	var row := _sealed_row_24()
	row.reset_energy_ambient(p)
	var square := CellWorld.new(16, 16)
	H.fill_air(square, p)
	_gas(square, 8, 8, H.STEAM, ONE)
	square.set_ambient(square.idx(8, 8), p)
	var gp := GasPass.new()
	var first := _second_world_case(gp, row, p)
	var second := _second_world_case(gp, square, p)
	var third := _second_world_case(gp, row, p)
	var ok := first and second and third and gp.field.cell_count == 24
	var msg := ("expected the pass's field equal to a fresh pass's and the world hashes equal after the 24x1 row, "
		+ "the 16x16 square and the row again, the field sized 24 at the end; got %s, %s, %s, sized %d") % [
			str(first), str(second), str(third), gp.field.cell_count]
	return H.result("gas_snapshot_list_second_world", ok, msg)


static func _test_diffusion_scales_with_permeability() -> Dictionary:
	## The pair permeability scales the diffusion flux (design 4.1, 4.4).
	## The pile face of gas_diffusion_min_q with sand at permeability
	## 524_288: scale = ((524_288 * 524_288) >> 20) / 50 = 5242 (10_485 at
	## permeability ONE): air 1_043_334 + steam 5242 left (1379) and steam
	## 519_046 + air 5242 right (1_200_841), quantities ONE and 524_288
	## unchanged. Break: drop perm_pair from the diffusion scale (10_485 each
	## way).
	var r: Array = _pile_face_case(FixedMath.from_ppm(500_000))
	var w: CellWorld = r[0]
	var gp: GasPass = r[1]
	var ok := (gp.field.perm[1] == 524_288 and H.gas_of(w, 0, 0, H.AIR) == ONE - 5242
		and H.gas_of(w, 0, 0, H.STEAM) == 5242 and H.gas_of(w, 1, 0, H.STEAM) == ONE / 2 - 5242
		and H.gas_of(w, 1, 0, H.AIR) == 5242 and w.gas_quantity(0) == ONE and w.gas_quantity(1) == ONE / 2
		and w.energy[0] == 1379 and w.energy[1] == 1_200_841)
	var msg := ("expected the pile at perm 524_288, air 1_043_334 + steam 5242 at 1379 left and steam 519_046 + air "
		+ "5242 at 1_200_841 right, quantities ONE and 524_288; got perm %d, %s, quantities %d / %d") % [
			gp.field.perm[1], _cells_text(w), w.gas_quantity(0), w.gas_quantity(1)]
	return H.result("gas_diffusion_scales_with_permeability", ok, msg)


static func _diffusion_cross_case(active_left: int, active_right: int) -> PackedInt64Array:
	## 16x1 world (two chunks); (7,0) air ONE beside (8,0) steam ONE across
	## the chunk border, walls at (6,0) and (9,0), so the pair is a sealed
	## body of two at pressure ONE that pooling leaves alone; active set per
	## chunk; one tick. Returns the air and steam at (7,0), then at (8,0),
	## then the two energies.
	var p := H.make_props()
	var w := CellWorld.new(16, 1)
	w.mask[6] = CellWorld.MASK_WALL
	w.mask[9] = CellWorld.MASK_WALL
	_gas(w, 7, 0, H.AIR, ONE)
	_gas(w, 8, 0, H.STEAM, ONE)
	w.reset_energy_ambient(p)
	_run(w, p, NO_SKY, H.half_awake(w, active_left, active_right))
	return PackedInt64Array([H.gas_of(w, 7, 0, H.AIR), H.gas_of(w, 7, 0, H.STEAM), H.gas_of(w, 8, 0, H.AIR),
		H.gas_of(w, 8, 0, H.STEAM), w.energy[7], w.energy[8]])


static func _test_diffusion_cross_sleeping_pair() -> Dictionary:
	## A diffusion pair across a chunk border is listed once: right and down
	## from an active cell, left and up only when that neighbour's chunk
	## sleeps (design 4.4). Pure air beside pure steam exchanges 20_971 each
	## way when the left chunk is active, the right one, or both: air
	## 1_027_605 + steam 20_971 at 1379 / steam 1_027_605 + air 20_971 at
	## 1436, never twice; with neither active the pass returns at once: ONE
	## / ONE at 1378 / 1437. Break: list the pair from both sides when both
	## chunks are active (41_942 each way), or never from the side whose
	## neighbour sleeps (the right-only case moves nothing).
	var mixed := PackedInt64Array([ONE - DIFF_Q, DIFF_Q, DIFF_Q, ONE - DIFF_Q, 1379, 1436])
	var left := _diffusion_cross_case(1, 0)
	var right := _diffusion_cross_case(0, 1)
	var both := _diffusion_cross_case(1, 1)
	var neither := _diffusion_cross_case(0, 0)
	var ok := (left == mixed and right == mixed and both == mixed
		and neither == PackedInt64Array([ONE, 0, 0, ONE, 1378, 1437]))
	var msg := ("expected %s with the left chunk active, the right, and both, and [ONE, 0, 0, ONE, 1378, 1437] with "
		+ "neither; got %s, %s, %s, %s") % [str(mixed), str(left), str(right), str(both), str(neither)]
	return H.result("gas_diffusion_cross_sleeping_pair", ok, msg)


static func _pile_cross_case(active_left: int, active_right: int) -> PackedInt64Array:
	## 16x1 world (two chunks); (7,0) sand ONE + air 209_712 (a pile at
	## pressure 4 ONE) beside (8,0) sand ONE + air 52_428 (a pile at pressure
	## ONE) across the chunk border, walls at (6,0) and (9,0); active set per
	## chunk; one tick. Returns the two gas quantities and energies.
	var p := H.make_props()
	var w := CellWorld.new(16, 1)
	w.mask[6] = CellWorld.MASK_WALL
	w.mask[9] = CellWorld.MASK_WALL
	w.add_portion(7, H.SAND, ONE, POWDER)
	_gas(w, 7, 0, H.AIR, AIR_P4)
	w.add_portion(8, H.SAND, ONE, POWDER)
	_gas(w, 8, 0, H.AIR, AIR_P1)
	w.reset_energy_ambient(p)
	_run(w, p, NO_SKY, H.half_awake(w, active_left, active_right))
	return PackedInt64Array([w.gas_quantity(7), w.gas_quantity(8), w.energy[7], w.energy[8]])


static func _test_link_pile_pair_cross_sleeping() -> Dictionary:
	## A pile-pile pair is listed from the left or upper pile when both
	## chunks are active, and from the pile whose neighbour's chunk sleeps
	## otherwise, so a pair across a chunk border moves once whichever side
	## sleeps (design 4.3, the heat pass's cross-sleep rule). Pressures 4 ONE
	## and ONE at capacity R_MIN_Q each: q_eq 78_642 and its quarter 19_660
	## move once with 25 of energy: 190_052 at 2_400_501 / 72_088 at
	## 2_400_340 with the left chunk active, the right, or both; with neither
	## the pass returns at once: 209_712 / 52_428 at 2_400_526 / 2_400_315.
	## Break: list a pile-pile pair from both sides when both chunks are
	## active (two moves: 170_392 / 91_748), or right and down only (the
	## right-only case moves nothing).
	var moved := PackedInt64Array([AIR_P4 - PILE_Q, AIR_P1 + PILE_Q, 2_400_501, 2_400_340])
	var left := _pile_cross_case(1, 0)
	var right := _pile_cross_case(0, 1)
	var both := _pile_cross_case(1, 1)
	var neither := _pile_cross_case(0, 0)
	var ok := (left == moved and right == moved and both == moved
		and neither == PackedInt64Array([AIR_P4, AIR_P1, 2_400_526, 2_400_315]))
	var msg := ("expected %s with the left chunk active, the right, and both, [209_712, 52_428, 2_400_526, "
		+ "2_400_315] with neither; got %s, %s, %s, %s") % [str(moved), str(left), str(right), str(both), str(neither)]
	return H.result("gas_link_pile_pair_cross_sleeping", ok, msg)


static func _sky_cell_case(air: int, t_k: int, energy: int = -1) -> Dictionary:
	## A 1x1 sky cell holding the given air at t_k degrees absolute (or at
	## the given energy when one is passed), reset by one tick: the energy
	## before and after, the ledger, the mark, and the air and count left in
	## the cell.
	var p := H.make_props()
	var w := CellWorld.new(1, 1)
	w.mask[0] = CellWorld.MASK_SKY
	_gas(w, 0, 0, H.AIR, air)
	w.energy[0] = w.energy_at(w.thermal_mass(0, p), t_k * TEMP) if energy < 0 else energy
	var e_before := w.energy[0]
	var s := H.awake(w)
	var gp := _run(w, p, PackedInt32Array([0]), s)
	return {"e_before": e_before, "e_after": w.energy[0], "ledger": gp.ledger, "marked": s.changed[0],
		"air": H.gas_of(w, 0, 0, H.AIR), "count": w.count[0]}


static func _test_sky_reset_books_cooling() -> Dictionary:
	## The sky reset books the retained matter's change to ambient as energy
	## alone, so energy_net() is the cell's energy before minus after (design
	## 4.2). Air ONE at 323 degrees (floor(301 * 323 / 64) = 1519): no amount
	## net, so nothing is listed as left or entered, while the residual 1519
	## - 1378 = 141 is energy left; the cell is marked for its energy change
	## alone. Air ONE at 283 degrees (1330) warms to ambient: 48 is energy
	## entered. Air ONE + 200_000 at 323 degrees (coarse thermal mass 359,
	## 1811; fine 368_134): 200_000 is left with mul_div(1811, 58_968,
	## 368_134) = 290 and the retained cell's cooling joins it as the
	## residual 1811 - 1378 - 290 = 143, so left[AIR] is 200_000 and the
	## energy left 433, again before minus after. Air 2 ONE at 2000 (212
	## degrees absolute, a cold surplus) separates the share from the
	## residual: ONE is left with mul_div(2000, 309_165, 618_331) = 999 (998
	## by the coarse chain, mul_div(2000, 301, 603)), and the residual 2000 -
	## 1378 - 999 = -377 is energy entered, so energy_left is 999,
	## energy_entered 377 and the net 622 = 2000 - 1378. The cell ends with
	## air ONE alone at 1378 in each case. Break: book only the amount nets
	## (energy_net 0 at 323 degrees), forget the mark on an energy-only
	## change (unmarked at 323 degrees), or share by the coarse chain (998).
	var cool := _sky_cell_case(ONE, 323)
	var warm := _sky_cell_case(ONE, 283)
	var mixed := _sky_cell_case(ONE + 200_000, 323)
	var cool_ledger: GasLedger = cool["ledger"]
	var warm_ledger: GasLedger = warm["ledger"]
	var mixed_ledger: GasLedger = mixed["ledger"]
	var cool_ok := (int(cool["e_before"]) == 1519 and int(cool["e_after"]) == E_AIR and cool_ledger.left.is_empty()
		and cool_ledger.entered.is_empty() and cool_ledger.energy_left == 141 and cool_ledger.energy_entered == 0
		and cool_ledger.energy_net() == 141 and int(cool["marked"]) == 1 and int(cool["air"]) == ONE
		and int(cool["count"]) == 1)
	var warm_ok := (int(warm["e_before"]) == 1330 and int(warm["e_after"]) == E_AIR and warm_ledger.left.is_empty()
		and warm_ledger.entered.is_empty() and warm_ledger.energy_left == 0 and warm_ledger.energy_entered == 48
		and warm_ledger.energy_net() == -48 and int(warm["marked"]) == 1 and int(warm["air"]) == ONE
		and int(warm["count"]) == 1)
	var mixed_left: int = mixed_ledger.left.get(H.AIR, 0)
	var mixed_ok := (int(mixed["e_before"]) == 1811 and int(mixed["e_after"]) == E_AIR and mixed_left == 200_000
		and mixed_ledger.entered.is_empty() and mixed_ledger.energy_entered == 0 and mixed_ledger.energy_left == 433
		and mixed_ledger.energy_net() == 433 and int(mixed["marked"]) == 1 and int(mixed["air"]) == ONE
		and int(mixed["count"]) == 1)
	var cold := _sky_cell_case(2 * ONE, 0, 2000)
	var cold_ledger: GasLedger = cold["ledger"]
	var cold_left: int = cold_ledger.left.get(H.AIR, 0)
	var cold_ok := (int(cold["e_after"]) == E_AIR and cold_left == ONE and cold_ledger.entered.is_empty()
		and cold_ledger.energy_left == 999 and cold_ledger.energy_entered == 377 and cold_ledger.energy_net() == 622
		and int(cold["marked"]) == 1 and int(cold["air"]) == ONE and int(cold["count"]) == 1)
	var msg := ("expected at 323 degrees 1519 to 1378 with nothing listed, energy left 141, marked; at 283 degrees "
		+ "1330 to 1378 with nothing listed, energy entered 48, marked; at air ONE + 200_000 and 323 degrees 1811 "
		+ "to 1378 with left[AIR] 200_000, energy left 433, marked; at air 2 ONE and 2000 left[AIR] ONE with energy "
		+ "left 999 and entered 377 (net 622), marked; air ONE alone in each; got 323: %d to %d, left "
		+ "%s entered %s, energy left %d entered %d, marked %d, air %d count %d; 283: %d to %d, left %s entered %s, "
		+ "energy left %d entered %d, marked %d, air %d count %d; mixed: %d to %d, left[AIR] %d, entered %s, energy "
		+ "left %d entered %d, marked %d, air %d count %d; cold: left[AIR] %d, entered %s, energy left %d entered "
		+ "%d net %d, marked %d, air %d count %d") % [
			int(cool["e_before"]), int(cool["e_after"]), str(cool_ledger.left), str(cool_ledger.entered),
			cool_ledger.energy_left, cool_ledger.energy_entered, int(cool["marked"]), int(cool["air"]),
			int(cool["count"]), int(warm["e_before"]), int(warm["e_after"]), str(warm_ledger.left),
			str(warm_ledger.entered), warm_ledger.energy_left, warm_ledger.energy_entered, int(warm["marked"]),
			int(warm["air"]), int(warm["count"]), int(mixed["e_before"]), int(mixed["e_after"]), mixed_left,
			str(mixed_ledger.entered), mixed_ledger.energy_left, mixed_ledger.energy_entered, int(mixed["marked"]),
			int(mixed["air"]), int(mixed["count"]), cold_left, str(cold_ledger.entered), cold_ledger.energy_left,
			cold_ledger.energy_entered, cold_ledger.energy_net(), int(cold["marked"]), int(cold["air"]),
			int(cold["count"])]
	return H.result("gas_sky_reset_books_cooling", cool_ok and warm_ok and mixed_ok and cold_ok, msg)


static func _test_new_world_rebuilds_state() -> Dictionary:
	## A run on another world, told apart by identity and not by size, builds
	## the field, the advection and the pooling afresh (main spec 6.5.1: the
	## whole grid is refreshed once, at the first tick on a world). 2x1 of
	## air ONE | ONE, every chunk active: one body of two cells. Then a second
	## 2x1 world with a wall at (1,0) and air ONE at (0,0): after its run the
	## field is the new world's, one body of one cell with kind[1] wall, and
	## all three objects differ from the first run's. Running the first world
	## again builds back: body_size[0] 2 and a fresh field once more. Break:
	## compare cell_count instead of identity: the second run keeps the first
	## world's field, advection and pooling (the snapshot then refreshes the
	## kept field's kinds in place, so the fresh-object checks are what catch
	## it).
	var p := H.make_props()
	var w1 := CellWorld.new(2, 1)
	_gas(w1, 0, 0, H.AIR, ONE)
	_gas(w1, 1, 0, H.AIR, ONE)
	w1.reset_energy_ambient(p)
	var gp := GasPass.new()
	gp.run(w1, p, NO_SKY, H.all_active(w1))
	var field_1 := gp.field
	var advection_1 := gp.advection
	var pooling_1 := gp.pooling
	var size_1 := gp.field.body_size[0]
	var w2 := CellWorld.new(2, 1)
	w2.mask[1] = CellWorld.MASK_WALL
	_gas(w2, 0, 0, H.AIR, ONE)
	w2.reset_energy_ambient(p)
	gp.run(w2, p, NO_SKY, H.all_active(w2))
	var count_2 := gp.field.body_count
	var size_2 := gp.field.body_size[0]
	var kind_2 := gp.field.kind[1]
	var fresh_2 := gp.field != field_1 and gp.advection != advection_1 and gp.pooling != pooling_1
	var field_2 := gp.field
	gp.run(w1, p, NO_SKY, H.all_active(w1))
	var size_3 := gp.field.body_size[0]
	var fresh_3 := gp.field != field_2
	var ok := (size_1 == 2 and count_2 == 1 and size_2 == 1 and kind_2 == GasField.KIND_WALL and fresh_2
		and size_3 == 2 and fresh_3 and gp.field.cell_count == 2)
	var msg := ("expected a body of 2 on the first world; then on the walled world 1 body of 1, kind[1] %d and a "
		+ "fresh field, advection and pooling; then a body of 2 and a fresh field on the first world again; got a "
		+ "body of %d; then %d body(ies) of %d, kind[1] %d, fresh %s; then a body of %d, fresh %s") % [
			GasField.KIND_WALL, size_1, count_2, size_2, kind_2, str(fresh_2), size_3, str(fresh_3)]
	return H.result("gas_new_world_rebuilds_state", ok, msg)


static func _test_link_quanta() -> Dictionary:
	## The link chain at the brief's anchor: a pile cell at pressure 2 ONE
	## beside a free cell at ONE, both capacity ONE, perm ONE. A pile has
	## room at most ONE / 2, so its capacity is ONE only at tau 2 ONE: sand
	## ONE / 2 as powder (room 524_288) + air 2 ONE with half its ambient
	## energy, 601_442 of e_ambient(262_143 + 603 = 262_746) = 1_202_884 (an
	## even figure, so tau = mul_div(1_202_884, ONE, 601_442) is exactly
	## 2_097_152 and C = (524_288 * 2_097_152) >> 20 = ONE; 146.5 degrees
	## absolute, a cell of cold dense air), pressure mul_div(2 ONE, ONE, ONE)
	## = 2 ONE; (1,0) air ONE at ambient, C ONE, pressure ONE. dp = ONE;
	## q_eq = mul_div(ONE, mul_div(ONE, ONE, 2 ONE) = 524_288, ONE) =
	## 524_288; q = ((ONE >> 2) * 524_288) >> 20 = (262_144 * 524_288) >> 20
	## = 131_072, the brief's anchors. Applied as a fraction of the live
	## source, the air portion moves (2 ONE * 131_072) / 2 ONE = 131_072 with
	## mul_div(601_442, 38_645, 269_053_531) = 86 of energy (fine mass of
	## 131_072 of air over the pile's 268_435_200 + 618_331): the pile keeps
	## air 1_966_080 at 601_356 and the free cell holds 1_179_648 at 1464
	## (a body of one, left as it is by pooling), the energy 602_820
	## unchanged and the chunk marked. Break: form q_eq from dp alone
	## (524_288 moves), or shift the permeability by 1 (262_144 moves).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	w.add_portion(0, H.SAND, ONE / 2, POWDER)
	_gas(w, 0, 0, H.AIR, 2 * ONE)
	_gas(w, 1, 0, H.AIR, ONE)
	w.reset_energy_ambient(p)
	var e_amb := w.energy[0]
	w.energy[0] = e_amb / 2
	var f0 := GasField.new(w)
	f0.refresh_all(w, p)
	var before := (e_amb == 1_202_884 and f0.kind[0] == GasField.KIND_PILE and f0.tau[0] == 2 * ONE
		and f0.capacity[0] == ONE and f0.capacity[1] == ONE and f0.pressure(0) == 2 * ONE and f0.pressure(1) == ONE
		and f0.perm[0] == ONE)
	var e0 := H.total_energy(w)
	var s := H.awake(w)
	_run(w, p, NO_SKY, s)
	var ok := (before and FixedMath.mul_div(ONE, FixedMath.mul_div(ONE, ONE, 2 * ONE), ONE) == 524_288
		and ((ONE >> GasPass.PORE_SHIFT) * 524_288) >> FixedMath.FRAC_SHIFT == 131_072
		and H.gas_of(w, 0, 0, H.AIR) == 2 * ONE - 131_072 and H.gas_of(w, 1, 0, H.AIR) == ONE + 131_072
		and w.energy[0] == 601_356 and w.energy[1] == 1464 and H.total_energy(w) == e0 and e0 == 602_820
		and s.changed[0] == 1)
	var msg := ("expected e_ambient 1_202_884, a pile at tau 2 ONE with capacities ONE and ONE at pressures 2 ONE and "
		+ "ONE, q_eq 524_288 and q 131_072, then air 1_966_080 at 601_356 beside 1_179_648 at 1464, energy 602_820 "
		+ "unchanged, marked; got %d, kind %d tau %d, capacities %d / %d, pressures %d / %d, then %s, energy %d, "
		+ "marked %d") % [
			e_amb, f0.kind[0], f0.tau[0], f0.capacity[0], f0.capacity[1], f0.pressure(0), f0.pressure(1),
			_cells_text(w), H.total_energy(w), s.changed[0]]
	return H.result("gas_link_quanta", ok, msg)


static func _test_diffusion_quanta() -> Dictionary:
	## The diffusion chain at the brief's anchor: a (steam ONE at 1437)
	## beside b (air ONE at 1378): scale = ((min(ONE, ONE) * ONE) >> 20) / 50
	## = 20_971; steam: x_a = mul_div(ONE, ONE, ONE) = ONE, x_b = 0, d =
	## (20_971 * ONE) >> 20 = 20_971 from a to b, listed first (the union
	## takes a's substances first); air the same the other way. The steam
	## moves with mul_div(1437, 6440, 322_048) = 28 of energy (fine mass of
	## 20_971 of steam), then the air with mul_div(1378, 6183, 309_165) = 27:
	## a holds steam 1_027_605 + air 20_971 at 1436 and b air 1_027_605 +
	## steam 20_971 at 1379, ONE of gas each, the energy 2815 unchanged, the
	## chunk marked, and both cells refreshed (an empty touched list). Break:
	## list the flux when d is above a fraction of the portion (nothing
	## changes here) or scale by the sum of the quantities (41_943).
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.STEAM, ONE)
	_gas(w, 1, 0, H.AIR, ONE)
	w.reset_energy_ambient(p)
	var e_steam := w.energy[0]
	var s := H.awake(w)
	var gp := _run(w, p, NO_SKY, s)
	var ok := (e_steam == 1437 and ((ONE * ONE) >> FixedMath.FRAC_SHIFT) / GasPass.DIFF_DIVISOR == DIFF_Q
		and H.gas_of(w, 0, 0, H.STEAM) == ONE - DIFF_Q and H.gas_of(w, 0, 0, H.AIR) == DIFF_Q
		and H.gas_of(w, 1, 0, H.AIR) == ONE - DIFF_Q and H.gas_of(w, 1, 0, H.STEAM) == DIFF_Q
		and w.gas_quantity(0) == ONE and w.gas_quantity(1) == ONE and w.energy[0] == 1436 and w.energy[1] == 1379
		and H.total_energy(w) == 2815 and s.changed[0] == 1 and gp.field.touched.is_empty())
	var msg := ("expected steam at 1437, scale 20_971, then steam 1_027_605 + air 20_971 at 1436 and air 1_027_605 + "
		+ "steam 20_971 at 1379, ONE of gas each, energy 2815, marked, nothing left touched; got %d, %s, "
		+ "quantities %d / %d, energy %d, marked %d, %d touched") % [
			e_steam, _cells_text(w), w.gas_quantity(0), w.gas_quantity(1), H.total_energy(w), s.changed[0],
			gp.field.touched.size()]
	return H.result("gas_diffusion_quanta", ok, msg)


static func _test_sky_reset_exact() -> Dictionary:
	## The sky reset's ledger identity at the brief's anchor: a sky cell with
	## 2 ONE of air at its ambient energy 2760 (coarse thermal mass 603: mass
	## 2516, (2516 * 251_658) >> 20; e_ambient (603 * 19_202_048) >> 22). The
	## air's net is 2 ONE - ONE = ONE, left with its energy share by the fine
	## chain mul_div(2760, 309_165, 618_331) = 1379 (the fine mass of 2 ONE of
	## air is (2_097_152 * 1258 * 251_658) >> 30 = 618_331); after: ONE at
	## ambient_energy_of(ONE, air) = e_ambient(301) = 1378; the residual 2760
	## - 1378 - 1379 = 3 is booked as energy left, so energy_left is 1382 and
	## energy_net() == 1382 == 2760 - 1378; nothing entered; the chunk marked.
	## Break: share by the coarse chain (mul_div(2760, 301, 603) = 1377 and
	## residual 5: the net still closes, so the break shows on the share), or
	## drop the residual (energy_net 1379).
	var w := CellWorld.new(1, 1)
	var p := H.make_props()
	w.mask[0] = CellWorld.MASK_SKY
	_gas(w, 0, 0, H.AIR, 2 * ONE)
	w.reset_energy_ambient(p)
	var e0 := w.energy[0]
	var tm_0 := w.thermal_mass(0, p)
	var s := H.awake(w)
	var gp := _run(w, p, PackedInt32Array([0]), s)
	var l := gp.ledger
	var ok := (e0 == 2760 and tm_0 == 603 and w.thermal_mass_fine_of(2 * ONE, H.AIR, p) == 618_331
		and FixedMath.mul_div(2760, 309_165, 618_331) == 1379 and w.ambient_energy_of(ONE, H.AIR, p) == E_AIR
		and _left(gp, H.AIR) == ONE and l.energy_left == 1382 and l.entered.is_empty() and l.energy_entered == 0
		and l.energy_net() == 1382 and l.energy_net() == e0 - w.energy[0] and w.energy[0] == E_AIR
		and H.gas_of(w, 0, 0, H.AIR) == ONE and w.count[0] == 1 and s.changed[0] == 1)
	var msg := ("expected 2760 before (thermal mass 603, fine 618_331, share 1379), then air ONE at 1378 with "
		+ "left[AIR] ONE, energy left 1382 (1379 + residual 3), nothing entered, energy_net 1382, marked; got %d "
		+ "(%d, %d, %d), then %s, left[AIR] %d, energy left %d, entered %s energy %d, net %d, marked %d") % [
			e0, tm_0, w.thermal_mass_fine_of(2 * ONE, H.AIR, p),
			FixedMath.mul_div(2760, 309_165, 618_331), _slots_text(w, 0), _left(gp, H.AIR), l.energy_left,
			str(l.entered), l.energy_entered, l.energy_net(), s.changed[0]]
	return H.result("gas_sky_reset_exact", ok, msg)


static func _test_tick_conserves_quanta() -> Dictionary:
	## Conservation to the quantum over the whole gas pass: the 96x72 vessel
	## (walls of iron, sky on the top row and the sides above the rim) full of
	## ambient air, with a steam puff of ONE at (48,50) heated to 423 degrees
	## absolute, driven for 100 ticks as the tick drives it (begin_tick
	## before each run). Every step moves quanta from one slot to another,
	## the sky's exits and entries are booked, and the sky reset books its
	## residual energy, so for air and steam total(after) == total(before) -
	## Σ ledger.net(sub) and energy likewise with energy_net(), exactly (the
	## float test allowed one part in a thousand of steam drift). The puff
	## leaves through the sky over the run, every quantum of it: pinned by
	## replay, the whole ONE is booked as left and none remains (the
	## single-quantum traces pooling delivers into cells of sleeping chunks
	## wake those chunks, the Task 10 ruling, and advection lifts them out;
	## under the band rule ten stayed parked). Break: drop the residual
	## booking of the sky reset, deliver a share without taking it from the
	## pool, or mark pooling's deliveries only above the band (ten inside).
	var p := H.make_props()
	var w := CellWorld.new()
	var vessel := Vessel.build(w, H.IRON)
	H.fill_air(w, p)
	var puff := w.idx(48, 50)
	w.add_portion(puff, H.STEAM, ONE, GAS)
	w.energy[puff] = w.energy_at(w.thermal_mass(puff, p), 423 * TEMP)
	var air_0 := H.total_amount(w, H.AIR)
	var steam_0 := H.total_amount(w, H.STEAM)
	var e_0 := H.total_energy(w)
	var s := ChunkSleep.new(w.width, w.height)
	var gp := GasPass.new()
	var net_air := 0
	var net_steam := 0
	var net_e := 0
	for _i in range(100):
		s.begin_tick()
		w.begin_tick()
		gp.run(w, p, vessel.sky_cells, s)
		net_air += gp.ledger.net(H.AIR)
		net_steam += gp.ledger.net(H.STEAM)
		net_e += gp.ledger.energy_net()
	var air := H.total_amount(w, H.AIR)
	var steam := H.total_amount(w, H.STEAM)
	var e := H.total_energy(w)
	var ok := (w.mask[puff] == CellWorld.MASK_OPEN and steam_0 == ONE and air == air_0 - net_air
		and steam == steam_0 - net_steam and e == e_0 - net_e and net_steam == ONE and steam == 0
		and w.overflow_count == 0)
	var msg := ("expected an open puff cell, steam ONE before, and after 100 ticks air %d - net %d, steam %d - net "
		+ "%d and energy %d - net %d exactly, all ONE of steam left through the sky and none inside, no overflow; "
		+ "got air %d (off by %d), steam %d (off by %d), energy %d (off by %d), overflow %d") % [
			air_0, net_air, steam_0, net_steam, e_0, net_e, air, air - (air_0 - net_air), steam,
			steam - (steam_0 - net_steam), e, e - (e_0 - net_e), w.overflow_count]
	return H.result("gas_tick_conserves_quanta", ok, msg)


static func _orientation_case(air_left: int, air_right: int) -> Array:
	## 2x1 of full sand cells (piles at capacity R_MIN_Q) holding the given
	## air at ambient, one tick from awake. Returns [quantities, energies,
	## changed[0]].
	var p := H.make_props()
	var w := CellWorld.new(2, 1)
	for x in range(2):
		w.add_portion(x, H.SAND, ONE, POWDER)
	_gas(w, 0, 0, H.AIR, air_left)
	_gas(w, 1, 0, H.AIR, air_right)
	w.reset_energy_ambient(p)
	var s := H.awake(w)
	_run(w, p, NO_SKY, s)
	return [_quantities(w), w.energy.duplicate(), s.changed[0]]


static func _test_orientation_link() -> Dictionary:
	## Swapping the pressures of a link pair gives the mirrored flux: the
	## pair is listed once from the left cell either way and oriented from
	## the higher pressure (dp formed as the higher less the lower, D1). Two
	## full sand cells with air 209_712 (4 ONE, 2_400_526) and 52_428 (ONE,
	## 2_400_315): q_eq 78_642, its quarter 19_660 moves right with
	## mul_div(2_400_526, 5796, 536_932_232) = 25 of energy: 190_052
	## at 2_400_501 / 72_088 at 2_400_340. Reversed, 52_428 and 209_712: the
	## same 19_660 moves left with 25: 72_088 at 2_400_340 / 190_052 at
	## 2_400_501, the exact mirror; the chunk marked both ways. Break: orient
	## the flux from the listing cell (the reversed case drains the poorer
	## cell), or form dp signed and shift it (a negative dp floors to the
	## wrong magnitude).
	var forward: Array = _orientation_case(AIR_P4, AIR_P1)
	var reverse: Array = _orientation_case(AIR_P1, AIR_P4)
	var q_f: PackedInt64Array = forward[0]
	var e_f: PackedInt64Array = forward[1]
	var q_r: PackedInt64Array = reverse[0]
	var e_r: PackedInt64Array = reverse[1]
	var ok := (q_f == PackedInt64Array([AIR_P4 - PILE_Q, AIR_P1 + PILE_Q])
		and e_f == PackedInt64Array([2_400_501, 2_400_340])
		and q_r == PackedInt64Array([AIR_P1 + PILE_Q, AIR_P4 - PILE_Q])
		and e_r == PackedInt64Array([2_400_340, 2_400_501])
		and int(forward[2]) == 1 and int(reverse[2]) == 1)
	var msg := ("expected 190_052 / 72_088 at 2_400_501 / 2_400_340 and the mirror 72_088 / 190_052 at 2_400_340 / "
		+ "2_400_501, both marked; got %s at %s marked %d, %s at %s marked %d") % [
			str(q_f), str(e_f), int(forward[2]), str(q_r), str(e_r), int(reverse[2])]
	return H.result("gas_orientation_link", ok, msg)


static func _test_same_sole_pairs_count() -> Dictionary:
	## Rule W3's count (design E3): the pairs the run's diffusion did not hand
	## to the listing. The 24x1 sealed row at ambient, every chunk awake (three
	## chunks, none asleep), one run. Diffusion forms from each of the 24
	## active cells its right pair while x + 1 < 24 (23 pairs), no down pair
	## (one row) and no left or up pair (no neighbour's chunk sleeps): 23
	## pairs, each air ONE beside air ONE, so both cells' sole is air (1) and
	## every pair is passed by: same_sole_pairs 23. A fresh pass with
	## sole_first false on a copy of the world hands all 23 to the listing:
	## 0. The listing moves nothing on such a pair, so the two worlds hash
	## equal. Break: count nowhere (23 reads 0), or pass pairs by with the
	## switch off as well (the off run's 0 reads 23).
	var p := H.make_props()
	var w := _sealed_row_24()
	w.reset_energy_ambient(p)
	var w_off := CellWorld.new(w.width, w.height)
	w_off.copy_from(w)
	var gp := GasPass.new()
	gp.run(w, p, NO_SKY, H.awake(w))
	var gp_off := GasPass.new()
	gp_off.sole_first = false
	gp_off.run(w_off, p, NO_SKY, H.awake(w_off))
	var ok := gp.same_sole_pairs == 23 and gp_off.same_sole_pairs == 0 and w.state_hash() == w_off.state_hash()
	var msg := "expected 23 pairs passed by with the rule on, 0 with it off, the worlds equal; got %d, %d, %s" % [
		gp.same_sole_pairs, gp_off.same_sole_pairs, str(w.state_hash() == w_off.state_hash())]
	return H.result("gas_same_sole_pairs_count", ok, msg)


static func _gas_portions(w: CellWorld, cell: int) -> int:
	## The cell's gas-owned slots, whatever their amounts.
	var n := 0
	for s in range(w.count[cell]):
		if w.owner[cell * CellWorld.SLOTS + s] == GAS:
			n += 1
	return n


static func _fields_agree(a: GasField, b: GasField) -> bool:
	## Whether two fields are equal array for array: the caches, sole,
	## kinds_changed and the bodies.
	return (a.kind == b.kind and a.tau == b.tau and a.capacity == b.capacity and a.quantity == b.quantity
		and a.density == b.density and a.perm == b.perm and a.sole == b.sole and a.kinds_changed == b.kinds_changed
		and a.body_of == b.body_of and a.body_cells == b.body_cells and a.body_start == b.body_start
		and a.body_size == b.body_size and a.body_touches_sky == b.body_touches_sky and a.body_count == b.body_count)


static func _test_sole_current_after_exchange() -> Dictionary:
	## Rule W3 reads the field's sole where diffusion runs, and an advection
	## exchange leaves it current there. A 3x16 world (one chunk column, two
	## chunk rows, all 48 cells awake) of air ONE at ambient with the air of
	## (1,10) replaced by steam ONE at ambient; a fresh GasPass with the rule
	## on and one with it off, each on its own copy, three ticks, every chunk
	## awake at each. Tick 1: the snapshot caches sole air (1) in every cell
	## but (1,10), steam (5) there. Steam's weight 629 against air's density
	## index 1258 lifts it by mul_div(629, ONE, 1258) = 524_288, so its carry
	## grows by (524_288 * POS_ONE) >> 20 = POS_ONE / 2 a substep and reaches
	## POS_ONE at the tick's second substep: the exchange moves
	## (min(ONE, ONE) * ONE) >> 20 = ONE, all the steam up into (1,9) and all
	## its air down into (1,10), and refreshes both cells through
	## refresh_cell, so (1,9)'s sole becomes steam; the parcel rises on the
	## same way at substeps 4, 6, 8 and 10 and ends the advection alone in
	## (1,5), sole steam, every other cell air alone, sole air. Diffusion then
	## forms 77 pairs (two right pairs in each of 16 rows, 32, and three down
	## pairs in each of 15 rows, 45): the four with (1,5), steam beside air,
	## must be listed (a stale sole of air there would pass them by and no
	## steam would diffuse), the other 73 are air beside air and are passed
	## by, so same_sole_pairs is 73, and steam moves into (1,4), (0,5), (2,5)
	## and (1,6) and air into (1,5): 5 cells hold two gas portions after
	## tick 1 (the test is not vacuous). In ticks 2 and 3 cells holding two
	## portions, sole -1, stand side by side ((1,5) beside (0,5)) and their
	## pairs must be listed too. After each tick the two worlds hash equal and
	## the two fields are equal array for array, sole included. Break:
	## refresh_cell leaves sole unwritten.
	var p := H.make_props()
	var w := CellWorld.new(3, 16)
	for cell in range(w.cell_count):
		w.add_portion(cell, H.STEAM if cell == w.idx(1, 10) else H.AIR, ONE, GAS)
	w.reset_energy_ambient(p)
	var w_off := CellWorld.new(w.width, w.height)
	w_off.copy_from(w)
	var gp := GasPass.new()
	var gp_off := GasPass.new()
	gp_off.sole_first = false
	var agree := PackedInt32Array()
	var mixed := 0
	var passed := 0
	for tick in range(3):
		gp.run(w, p, NO_SKY, H.awake(w))
		gp_off.run(w_off, p, NO_SKY, H.awake(w_off))
		agree.append(1 if w.state_hash() == w_off.state_hash() and _fields_agree(gp.field, gp_off.field) else 0)
		if tick == 0:
			passed = gp.same_sole_pairs
			for cell in range(w.cell_count):
				if _gas_portions(w, cell) == 2:
					mixed += 1
	var ok := agree == PackedInt32Array([1, 1, 1]) and mixed == 5 and passed == 73
	var msg := ("expected the worlds and fields equal after each of the three ticks [1, 1, 1], 5 cells holding two "
		+ "gas portions and 73 pairs passed by after tick 1; got %s, %d, %d") % [str(agree), mixed, passed]
	return H.result("gas_sole_current_after_exchange", ok, msg)


static func _test_pass_by_dead_handed_on() -> Dictionary:
	## Rule W2's switch on its road from the gas pass to its advection
	## (ledger ruling PS-R12): GasPass.run, and TimedGasPass.run statement for
	## statement, write pass_by_dead into the advection before every run; the
	## advection suite drives a GasAdvection directly and walks no such road.
	## The scene of advection_passed_segments_count: a 1x24 column of air ONE
	## at ambient (three chunk rows, so three segments) with the energy of row
	## 12 set to 1385, every chunk awake (H.awake), one whole gas run on each
	## of four copies of the world: a GasPass and a TimedGasPass, each with
	## pass_by_dead true and with it false. Inside the gas run the advection
	## sees what it sees run alone: the snapshot refreshes every cell of the
	## active chunks from the world (row 12's tau 1_043_276 and index 1251,
	## every other cell tau ONE and index 1258), and the links move nothing
	## in a free column (no pile). So, as that test derives, the listing
	## finds row 12 feeding toward row 11 at the lift 5834 and no other
	## feeding cell, segment 1 live and segments 0 and 2 not, and the ten
	## substeps pass segments 0 and 2 by: 2 * 10 = 20 with the switch on,
	## for the pass and for its double alike; with it off the advection
	## walks every segment and passes none by, 0. The rule is exact, and the
	## double runs the pass's own steps, so the four worlds hash equal after
	## the run. Break: GasPass.run not handing pass_by_dead to its advection
	## (the off run reads 20); the same line of the double's run.
	var p := H.make_props()
	var w := CellWorld.new(1, 24)
	for y in range(24):
		w.add_portion(w.idx(0, y), H.AIR, ONE, GAS)
	w.reset_energy_ambient(p)
	w.energy[12] = 1385
	var copies: Array[CellWorld] = []
	for _k in range(4):
		var c := CellWorld.new(w.width, w.height)
		c.copy_from(w)
		copies.append(c)
	var gp := GasPass.new()
	var gp_off := GasPass.new()
	gp_off.pass_by_dead = false
	var timed := TimedGasPass.new()
	var timed_off := TimedGasPass.new()
	timed_off.pass_by_dead = false
	gp.run(copies[0], p, NO_SKY, H.awake(copies[0]))
	gp_off.run(copies[1], p, NO_SKY, H.awake(copies[1]))
	timed.run(copies[2], p, NO_SKY, H.awake(copies[2]))
	timed_off.run(copies[3], p, NO_SKY, H.awake(copies[3]))
	var h := copies[0].state_hash()
	var equal := copies[1].state_hash() == h and copies[2].state_hash() == h and copies[3].state_hash() == h
	var ok := (gp.advection.passed_segments == 20 and timed.advection.passed_segments == 20
		and gp_off.advection.passed_segments == 0 and timed_off.advection.passed_segments == 0 and equal)
	var msg := ("expected 20 segments passed by in the pass and in its double with the switch on, 0 in both with it "
		+ "off, the four worlds equal; got %d, %d, %d, %d, %s") % [gp.advection.passed_segments,
			timed.advection.passed_segments, gp_off.advection.passed_segments, timed_off.advection.passed_segments,
			str(equal)]
	return H.result("gas_pass_by_dead_handed_on", ok, msg)


static func _test_links_walk_is_the_reference_walk() -> Dictionary:
	## Form F4's links (round 2): GasPass._links with the free cell's rule
	## of _list_link read before the call (a free cell calls _list_link
	## toward a pile neighbour alone; a pile cell toward each in-bounds
	## neighbour, as before) against the round's-start text
	## (ReferenceGasPass._links: every in-bounds neighbour of an active free
	## or pile cell handed to _list_link). GasPassWalks.differential
	## (tests/unit/gas_pass_walks.gd, whose comment gives the sequences and
	## the comparisons): sole_first true and then false, each ten ticks of
	## the scene below and four of its second world, the product, the
	## reference and an observer of each side by side, compared after every
	## run on the worlds and sleepers, the fields, the ledgers,
	## same_sole_pairs, the spawn requests, the flux arrays, the two
	## observers' link lists and the product's link_calls and
	## diffusion_calls against the calls derived from the state each walk
	## met. The scene, GasPassWalks.LINKS_MAP, 24 by 9 (six chunks, c = cy
	## * 3 + cx; '.' air ONE, '~' sky, '#' wall, 'w' closed, 's' steam ONE;
	## sand ONE with 'p' air R_MIN_Q (pressure ONE), 'P' air 2 R_MIN_Q (2
	## ONE), 'Q' air 4 R_MIN_Q (4 ONE), 'm' air and steam R_MIN_Q each (2
	## ONE)), chunks 0, 2 and 4 set asleep for the first seven ticks:
	##   .......P~...P...........
	##   .......QP...............
	##   ...........P............
	##   ........................
	##   .............QP.........
	##   .......P....smp.........
	##   .........P..P...P.......
	##   ...P.Q.P.#..w.P.P.......
	##   P....p..PPP....P.......P
	## A pile 'P' (capacity R_MIN_Q, 2 ONE) beside air ONE (capacity ONE,
	## ONE) lists LINK_Q, 'Q' beside 'P' (2 ONE between capacities R_MIN_Q)
	## mul_div(2 ONE, 26_214, ONE) = 52_428, a quarter 13_107, and 'Q'
	## beside 'p' PILE_Q: every pair laid for a listed link moves at least
	## a quantum at tick 0. Laid for each witness
	## (GasPassWalks.L_FREE_AWAKE and on; the test prints where each is
	## first seen):
	##   0 to 3, a free cell beside an awake pile on its right, down, left,
	##     up: (10, 2), (11, 1), (12, 2), (11, 3) around (11, 2), chunk 1;
	##   4 to 7, toward a sleeping pile, listed: (15, 6) beside (16, 6)
	##     (chunk 2), (8, 7) and (10, 7) above (8, 8) and (10, 8) (chunk 4),
	##     (8, 5) beside (7, 5) (chunk 0), (3, 8) under (3, 7) (chunk 0);
	##   8 to 11, a pile beside a free cell on each side, listed: (11, 2);
	##   12, 13, pile beside pile right and down, listed: (13, 4) beside (14,
	##     4) and above (13, 5) (4 ONE against 2 ONE);
	##   14, 15, a pile beside a sleeping pile left and up, listed: (8, 1)
	##     beside (7, 1), (5, 8) under (5, 7);
	##   16, 17, a pile beside an awake pile left and up: (14, 4), (13, 5);
	##   18, 19, a pile beside a wall and a closed cell: (9, 6) above (9,
	##     7), (12, 6) above (12, 7);
	##   20, an active sky cell beside a sleeping pile that _list_link's
	##     chain would list: (8, 0) beside (7, 0);
	##   21, 22, an active wall and closed cell: (9, 7), (12, 7);
	##   23 to 26, a free cell toward a pile next to the edge (x = width -
	##     2, y = height - 2, x = 1, y = 1): (22, 8), (8, 7), (1, 8), (12,
	##     1);
	##   27 to 30, a pile next to the edge: the second world's (18, 12),
	##     (14, 7) and the second world's (2, 15), the second world's (1,
	##     0) and (1, 5), (8, 1);
	##   31 to 34, a free cell on the edge whose neighbour past it is a pile
	##     or past the grid: (23, 7) before the pile (0, 8), and (0, 0),
	##     whose index -1 reads the pile (23, 8), both in chunks the natural
	##     ticks wake, and the second world's (19, 9) before (0, 10) and (0,
	##     4) after (19, 3); row 8's free cells; (9, 0), whose cell a row
	##     back wraps to the pile (9, 8);
	##   35 to 38, a pile on the edge (x = width - 1, y = height - 1, x = 0,
	##     y = 0): (23, 8), (0, 8), (0, 8), (12, 0);
	##   39, 40, the first and the last cell the snapshot lists making a
	##     call: the second world's (0, 0) beside the pile (1, 0); the pile
	##     (23, 8), the last cell of chunk 5;
	##   41, a free cell two of whose links are listed: (8, 7), beside the
	##     sleeping piles (8, 8) (chunk 4) and (7, 7) (chunk 0);
	##   42, 43, a free cell whose right and down links are both listed,
	##     the right's first, and one whose left and up links are, the
	##     left's first: (15, 7) (chunk 1) beside the sleeping piles (16, 7)
	##     (chunk 2) and (15, 8) (chunk 4); (16, 8) (chunk 5) beside the same
	##     two, (15, 8) on its left and (16, 7) above;
	##   44, the second world.
	## The second world, GasPassWalks.LINKS_SECOND_MAP, 20 by 17 (3 by 3
	## chunks, the last column and row partial), chunk 4 (x 8-15, y 8-15)
	## asleep: piles 'P' at (1, 0), (12, 0), (16, 1), (19, 3), (1, 5), (0,
	## 10), (15, 10), (18, 12), (2, 15), (5, 16), air ONE elsewhere. 2 * (10
	## + 4) = 28 runs compared. Expected: no difference, every witness 1 in
	## both sequences (no link reads sole_first), the second world's first
	## run equal to a fresh pass's in both, the reference's advection the
	## reference's in both.
	## Break: a free cell's left call dropped (the sleeping pile (7, 5)
	## beside the free (8, 5) not listed); the free cell's right test read
	## as == KIND_CLOSED; the free cell's right and down calls in swapped
	## order (the flux arrays differ at tick 0).
	var r := GasPassWalks.differential(GasPassWalks.LINKS)
	var all := PackedInt32Array()
	all.resize(GasPassWalks.L_COUNT)
	all.fill(1)
	var lists: Array = r["lists"]
	var ok: bool = (r["firsts"] == PackedStringArray(["none", "none"]) and r["compared"] == 28 and r["second_ok"] == 2
		and r["made_ok"] == 2 and lists[0] == all and lists[1] == all)
	var msg := ("expected 28 runs compared with no difference, the second world [2 of 2], the references made [2 of 2] "
		+ "and the witnesses %s in both sequences; got %d runs, differences %s, second world %d, made %d, "
		+ "witnesses %s, %s; first seen (on): %s") % [str(all), r["compared"], str(r["firsts"]), r["second_ok"],
			r["made_ok"], str(lists[0]), str(lists[1]), str(r["where"])]
	return H.result("gas_links_walk_is_the_reference_walk", ok, msg)


static func _test_diffusion_walk_is_the_reference_walk() -> Dictionary:
	## Form F8 (round 2): GasPass._diffusion with _diffuses read for a
	## pair's other cell before the call (_list_diffusion's first return
	## lists nothing for a pair one of whose cells does not diffuse) and
	## ChunkSleep.is_active written in place for the two backward pairs,
	## rule W3 (sole_first, rule, same_sole_pairs) as it stood, against the
	## round's-start text (ReferenceGasPass._diffusion: every pair formed
	## handed to _list_diffusion). GasPassWalks.differential as in
	## gas_links_walk_is_the_reference_walk, on the scene below,
	## GasPassWalks.DIFFUSION_MAP, 24 by 9 (the legend there; 'q' sand ONE
	## with steam R_MIN_Q), chunks 0, 2 and 3 (x 0-7 and 16-23 of rows 0-7,
	## x 0-7 of row 8) set asleep for the first seven ticks, so the left
	## pairs of x 8 (rows 0 to 8) and the up pairs of row 8 (x 16 to 23)
	## are formed:
	##   ........s..sssss........
	##   ........sp.sssss........
	##   .......ps~.sssss........
	##   .......~sw..p~w#........
	##   .......ws#.....q........
	##   .......#s...............
	##   .......ss.~.............
	##   ........s.s.....sq~w#...
	##   ........s.........sss...
	## Steam ONE beside air ONE lists DIFF_Q each way, steam ONE beside a
	## pile's R_MIN_Q of air ((R_MIN_Q * ONE) >> 20) / 50 = 1048 each way.
	## Laid for each witness (GasPassWalks.D_CELL and on; the test prints
	## where each is first seen):
	##   0 to 4, an active cell of kind free, pile, sky forming a listed
	##     pair, and an active closed and wall cell: the steam of column 8,
	##     the steam pile (15, 4) beside the air (16, 4), the sky (10, 6)
	##     above the steam (10, 7), the closed (9, 3), the wall (15, 3);
	##   5 to 24, a pair formed and not passed by on the right, down, left
	##     (chunk 0, 3) and up (chunk 2) with the other cell free, pile,
	##     sky, closed or wall: right of the steam (8, 0) to (8, 4) the
	##     cells (9, 0) to (9, 4) (air, pile, sky, closed, wall); under the
	##     steam of row 2, (11, 3) to (15, 3) (air, pile, sky, closed,
	##     wall); left of the steam (8, 1) to (8, 5) the cells (7, 1) to (7,
	##     5); above (16, 8) to (20, 8) the cells (16, 7) to (20, 7) (steam,
	##     a steam pile, sky, closed, wall);
	##   25 to 28, a pair passed by under rule W3 on each side (the rule on
	##     only): steam beside steam in columns 11 to 15 (right, down), (7,
	##     6) left of (8, 6), (21, 7) above (21, 8);
	##   29 to 32, a listed pair whose cell's sole is a substance and the
	##     other's another, on each side: the steam (8, 0) beside the air
	##     (9, 0); the steam (11, 2) over the air (11, 3); the steam (8, 1)
	##     beside the air (7, 1) (chunk 0); the air (16, 8) under the steam
	##     (16, 7);
	##   33, two cells of sole -1 (both mixed), listed: mixtures diffusion
	##     makes from tick 1;
	##   34, 35, a left and an up neighbour whose chunk is active, listed by
	##     its forward pair: (9, 0) right of the steam (8, 0), (11, 3) under
	##     (11, 2);
	##   36 to 39, a listed left pair in chunk row 1 ((8, 8) and (7, 8)),
	##     an up pair whose upper cell is in chunk row 1 and a left pair in
	##     chunk column 2 (the second world's (10, 16) and (8, 16) under
	##     (10, 15) and (8, 15), and (16, 10) beside (15, 10)), an up pair
	##     in chunk column 2 ((16, 8));
	##   40, 41, a right pair called at x = width - 2 and a down pair
	##     called at y = height - 2: the second world's (18, 0) beside (19,
	##     0), at that world's width - 2 (the first sequence first meets the
	##     witness in the first world, at tick 8 at (22, 0), as the test's
	##     print of where each is first seen shows); (8, 7) over (8, 8) once
	##     mixed;
	##   42, 43, an active diffusing cell at x 23 whose next cell would be
	##     read ((23, 8), the last cell) and one in the last row;
	##   44, 45, the first and the last cell the snapshot lists forming a
	##     pair: (8, 0), the first of chunk 1; (23, 8), the last of chunk 5,
	##     its up pair toward chunk 2;
	##   46, a cell whose left and up pairs are both listed, the left's
	##     entries first: the second world's air (8, 16), the corner of
	##     chunk 7, beside the steam (7, 16) (chunk 6) and under the steam
	##     (8, 15) (chunk 4);
	##   47, the second world.
	## The second world, GasPassWalks.DIFFUSION_SECOND_MAP, 20 by 17 (3 by
	## 3 chunks, the last column and row partial), chunks 4 (x 8-15, y
	## 8-15) and 6 (x 0-7, y 16) asleep: steam ONE at (18, 0), (0, 6), (15,
	## 10), (2, 15), (8, 15), (10, 15) and (7, 16), air ONE elsewhere ((19,
	## 5) and (0, 6) a pair a right bound loosened by one would form across
	## the row's end). 2 * (10 + 4) = 28
	## runs compared. Expected: no difference, the witnesses all 1 with
	## sole_first true and all but 25 to 28 with it false (no pair passed
	## by), the second world's first run equal to a fresh pass's in both,
	## the reference's advection the reference's in both.
	## Break: the right pair's kind test without KIND_SKY (the steam (8, 2)
	## and the sky (9, 2) not listed); the left pair's chunk read from x /
	## CHUNK (the left pairs of x 8 not formed).
	var r := GasPassWalks.differential(GasPassWalks.DIFFUSION)
	var all_on := PackedInt32Array()
	all_on.resize(GasPassWalks.D_COUNT)
	all_on.fill(1)
	var all_off := all_on.duplicate()
	for side in range(4):
		all_off[GasPassWalks.D_PASSED + side] = 0
	var lists: Array = r["lists"]
	var ok: bool = (r["firsts"] == PackedStringArray(["none", "none"]) and r["compared"] == 28 and r["second_ok"] == 2
		and r["made_ok"] == 2 and lists[0] == all_on and lists[1] == all_off)
	var msg := ("expected 28 runs compared with no difference, the second world [2 of 2], the references made [2 of 2] "
		+ "and the witnesses %s (on), %s (off); got %d runs, differences %s, second world %d, made %d, "
		+ "witnesses %s, %s; first seen (on): %s") % [str(all_on), str(all_off), r["compared"], str(r["firsts"]),
			r["second_ok"], r["made_ok"], str(lists[0]), str(lists[1]), str(r["where"])]
	return H.result("gas_diffusion_walk_is_the_reference_walk", ok, msg)


static func _test_diffusion_one_way_pair() -> Dictionary:
	## The diffusion's apply loop marks the chunk of an entry's source and
	## of its destination and touches the two cells (GasPass._diffusion).
	## A pair of two gases lists one entry each way whenever both of its
	## differences reach a quantum, so each cell is then the source of one
	## entry and the destination of the other and either half of a mark or
	## of a touch does the work; this scene lists one entry alone, across a
	## chunk border, so each half shows on its own. The 24x1 sealed row of
	## air ONE (chunks x 0-7, 8-15, 16-23) with (8, 0) holding air ONE - 50
	## and steam 51 and an iron wall at (9, 0) (no slot), every cell at
	## ambient for what it holds; a fresh GasPass with every chunk awake and
	## none changed (H.awake), and a ReferenceGasPass on a copy.
	## Before the diffusion: one row and no pile, so the links and the
	## advection move nothing. The walk: every pair of two air ONE cells is
	## passed by under rule W3 (both soles air), and the pair (9, 10) is not
	## formed from the wall, which does not diffuse. (8, 0)'s sole is -1
	## (two gas portions): its right pair meets the wall, kind wall, not
	## called; its left pair is the right pair of (7, 0), whose sole air
	## differs from -1, handed on, both free: called, the run's one call.
	## _list_diffusion(7, 8): Q 1_048_576 and 1_048_577 (ONE + 1), perm ONE
	## both, scale ((1_048_576 * ONE) >> 20) / 50 = 20_971. Air: x
	## mul_div(ONE, ONE, ONE) = ONE at (7, 0), mul_div(ONE - 50, ONE, ONE +
	## 1) = ONE - 51 at (8, 0) ((ONE - 50)(ONE + 1 - 1) / (ONE + 1) = ONE -
	## 50 - (ONE - 50) / (ONE + 1), floor ONE - 51); d = (20_971 * 51) >>
	## 20 = 1_069_521 >> 20 = 1, listed from (7, 0) to (8, 0). Steam: x 0
	## at (7, 0), mul_div(51, ONE, ONE + 1) = 50 at (8, 0) (51 - 51 / (ONE
	## + 1), floor 50); d = (20_971 * 50) >> 20 = 1_048_550 >> 20 = 0:
	## nothing listed, so no entry goes the other way. The list is [7, 8,
	## air, 1] (the last flux list of the run: the trap, pooling and the
	## sky reset push none). The apply moves air 1 from (7, 0) to (8, 0):
	## (7, 0) holds air ONE - 1, (8, 0) air ONE - 49 and steam 51; it marks
	## chunk 0 (the source) and chunk 1 (the destination) and touches the
	## two cells, which refresh_touched refreshes: quantity ONE - 1 and ONE
	## + 2. Pooling: the bodies are x 0-8 and x 10-23, and every cell's
	## capacity is ONE, (max(room, R_MIN_Q) * tau) >> 20 = (ONE * ONE) >>
	## 20. Room: gas takes no room, so a cell that holds gas alone has room
	## ONE. Tau, mul_div(e_ambient(cap), ONE, energy): a cell of air ONE
	## has mass (ONE * 1258) >> 20 = 1258 and thermal mass (1258 * 251_658)
	## >> 20 = 301, and at ambient energy e_ambient(301) = (301 *
	## T_AMBIENT_Q) >> 22 = 1378, so tau is mul_div(1378, ONE, 1378) = ONE;
	## (8, 0) before the move, air ONE - 50 of mass ((ONE - 50) * 1258) >>
	## 20 = 1257 and thermal mass (1257 * 251_658) >> 20 = 301 beside steam
	## 51 of mass (51 * 629) >> 20 = 0, holds 301 and 1378 as well. The
	## move keeps both cells' thermal mass and energy: one quantum of air has
	## fine thermal mass (1 * 1258 * 251_658) >> 30 = 316_585_764 >> 30 = 0,
	## so the energy_share it carries is 0 (CellWorld.move_amount); (7, 0)
	## at air ONE - 1 has mass ((ONE - 1) * 1258) >> 20 = 1257 and (8, 0) at
	## air ONE - 49 mass 1257 beside the steam's 0, thermal mass 301 each,
	## energy 1378 each, tau ONE at each. The first body's
	## pressure is mul_div(9 ONE + 1, ONE, 9 ONE) = ONE (floor), each
	## target (ONE * ONE) >> 20 = ONE, the deltas -1 at (7, 0) and +2 at
	## (8, 0) and 0 elsewhere, all within the band (PRESSURE_EPS_Q * ONE)
	## >> 20 = 5242 (GasPooling._classify_and_collect): the body is passed
	## by, no cell
	## written, none marked; the second body is at its target exactly. No
	## closed cell and no sky: the trap and the sky reset write nothing. So
	## chunk 0's only write is the source's and chunk 1's the
	## destination's, and nothing touches either cell again behind the
	## diffusion. Asserts: the list; the amounts of (7, 0) and (8, 0); the
	## sleeper's changed flags [1, 1, 0], each read on its own; the field's
	## quantity of the two cells (a cell the apply does not touch keeps its
	## cached quantity of the snapshot, ONE and ONE + 1); the run's one call
	## of the diffusion law (gp.diffusion_calls 1, derived above); the two
	## runs alike (GasPassWalks.runs_differ: the worlds and sleepers, the
	## fields, the ledgers, same_sole_pairs, the spawn requests and the flux
	## arrays).
	## Break: the apply's sleep.mark_cell(src) dropped (changed [0, 1, 0]);
	## sleep.mark_cell(dst) dropped ([1, 0, 0]); field.touch(src) dropped
	## (quantity ONE at (7, 0)); field.touch(dst) dropped (ONE + 1 at (8,
	## 0)).
	var p := H.make_props()
	var w := _sealed_row_24()
	var a := w.idx(8, 0)
	w.amount[a * CellWorld.SLOTS] = ONE - 50
	_gas(w, 8, 0, H.STEAM, 51)
	var wall := w.idx(9, 0)
	w.amount[wall * CellWorld.SLOTS] = 0
	w.compact(wall)
	w.mask[wall] = CellWorld.MASK_WALL
	w.wall_substance[wall] = H.IRON
	w.reset_energy_ambient(p)
	var copy := CellWorld.new(w.width, w.height)
	copy.copy_from(w)
	var s := H.awake(w)
	var s_copy := H.awake(copy)
	var gp := GasPass.new()
	var rp := ReferenceGasPass.new()
	gp.run(w, p, NO_SKY, s)
	rp.run(copy, p, NO_SKY, s_copy)
	var list := GasPassWalks.flux_list(gp)
	var amounts := [H.gas_of(w, 7, 0, H.AIR), H.gas_of(w, 7, 0, H.STEAM), H.gas_of(w, 8, 0, H.AIR),
		H.gas_of(w, 8, 0, H.STEAM)]
	var flags := [s.changed[0], s.changed[1], s.changed[2]]
	var cached := [gp.field.quantity[7], gp.field.quantity[8]]
	var what := GasPassWalks.runs_differ(gp, rp, w, copy, s, s_copy)
	var ok := (list == [[7, 8, H.AIR, 1]] and amounts == [ONE - 1, 0, ONE - 49, 51] and s.changed[0] == 1
		and s.changed[1] == 1 and s.changed[2] == 0 and cached == [ONE - 1, ONE + 2] and gp.diffusion_calls == 1
		and what == "")
	var msg := ("expected the list [[7, 8, %d, 1]], the amounts [%d, 0, %d, 51], changed [1, 1, 0], the quantities "
		+ "[%d, %d], diffusion_calls 1 and the two runs alike; got %s, %s, %s, %s, diffusion_calls %d, %s") % [H.AIR,
			ONE - 1, ONE - 49, ONE - 1, ONE + 2, str(list), str(amounts), str(flags), str(cached), gp.diffusion_calls,
			what]
	return H.result("gas_diffusion_one_way_pair", ok, msg)


static func _counts_behind(gp: GasPass, w: CellWorld, runs: int) -> Array:
	## runs runs of gp over w (make_props, no sky cell), each with a new
	## sleeper of every chunk awake (H.awake), then one with a sleeper of no
	## chunk active (a new sleeper's second begin_tick: nothing marked since
	## the first); [link_calls, diffusion_calls, same_sole_pairs] behind
	## each.
	var p := H.make_props()
	var out := []
	for _n in range(runs):
		gp.run(w, p, NO_SKY, H.awake(w))
		out.append([gp.link_calls, gp.diffusion_calls, gp.same_sole_pairs])
	var asleep := ChunkSleep.new(w.width, w.height)
	asleep.begin_tick()
	asleep.begin_tick()
	gp.run(w, p, NO_SKY, asleep)
	out.append([gp.link_calls, gp.diffusion_calls, gp.same_sole_pairs])
	return out


static func _row_with(x_special: int, special: String) -> CellWorld:
	## The 24x1 sealed row of air ONE with, at x_special: "sand", sand
	## PowderPass.POWDER_SOLID_Q added as powder beside its air; "wall", an
	## iron wall in place of the air; "steam", the wall at (12, 0) and steam
	## ONE added at x_special beside its air; every cell at ambient for what
	## it holds.
	var p := H.make_props()
	var w := _sealed_row_24()
	if special == "sand":
		w.add_portion(w.idx(x_special, 0), H.SAND, PowderPass.POWDER_SOLID_Q, POWDER)
	if special == "wall" or special == "steam":
		var c := w.idx(12, 0)
		w.amount[c * CellWorld.SLOTS] = 0
		w.compact(c)
		w.mask[c] = CellWorld.MASK_WALL
		w.wall_substance[c] = H.IRON
	if special == "steam":
		_gas(w, x_special, 0, H.STEAM, ONE)
	w.reset_energy_ambient(p)
	return w


static func _test_link_calls_count() -> Dictionary:
	## Form F4's links count (round 2, R2-L5): link_calls, the calls of
	## _list_link the run's links made, set to 0 at the head of every run
	## beside same_sole_pairs. The 24x1 sealed row of air ONE at ambient
	## (three chunks), a fresh GasPass, two runs with every chunk awake
	## (H.awake), then one with no chunk active. Every cell is free and no
	## neighbour a pile, so no cell calls: 0 (the round's-start walk called
	## _list_link for each in-bounds neighbour, right for x 0 to 22 and
	## left for x 1 to 23: 46). The run with no chunk active returns before
	## the snapshot, behind the count's reset: 0. With sand
	## PowderPass.POWDER_SOLID_Q added as powder at (12, 0) (its solid ONE /
	## 2 reaches POWDER_SOLID_Q: field.kind[12] == KIND_PILE, asserted
	## behind the three runs): the pile calls for its right (13) and its left
	## (11) neighbour, no down or up (one row), 2, and the free cells 11 and
	## 13 call toward it (their right and their left), 2: 4; a gas run moves
	## no powder and the kinds read nothing else that moves (a free cell's
	## room is ONE whatever its air, the pile's ONE / 2), so the second run
	## makes the same calls, 4; then 0. A ReferenceGasPass on copies of the
	## two rows runs the round's-start walk, which counts nothing: 0 behind
	## every run.
	## Break: a link call counted for every neighbour (46); the count's
	## reset behind the run's early return (the run with no chunk active
	## reads 4).
	var air := _counts_behind(GasPass.new(), _row_with(-1, ""), 2)
	var sand_pass := GasPass.new()
	var sand := _counts_behind(sand_pass, _row_with(12, "sand"), 2)
	var pile := sand_pass.field.kind[12] == GasField.KIND_PILE
	var ref_air := _counts_behind(ReferenceGasPass.new(), _row_with(-1, ""), 2)
	var ref_sand := _counts_behind(ReferenceGasPass.new(), _row_with(12, "sand"), 2)
	var got := [air[0][0], air[1][0], air[2][0], sand[0][0], sand[1][0], sand[2][0]]
	var ref := [ref_air[0][0], ref_air[1][0], ref_air[2][0], ref_sand[0][0], ref_sand[1][0], ref_sand[2][0]]
	var ok := got == [0, 0, 0, 4, 4, 0] and ref == [0, 0, 0, 0, 0, 0] and pile
	var msg := ("expected link_calls [0, 0, 0] on the air row and [4, 4, 0] with the sand pile (two runs awake, one "
		+ "with no chunk active), (12, 0) a pile, the reference 0 behind every run; got %s, pile %s, reference %s") % [
			str(got), str(pile), str(ref)]
	return H.result("gas_link_calls_count", ok, msg)


static func _test_diffusion_calls_count() -> Dictionary:
	## Form F8's count (round 2, R2-L5): diffusion_calls, the calls of
	## _list_diffusion the run's diffusion made, set to 0 at the head of
	## every run beside same_sole_pairs. The 24x1 sealed row of air ONE at
	## ambient with an iron wall at (12, 0) (no slot), every chunk awake (no
	## left or up pair: no chunk sleeps; no down pair: one row). With
	## sole_first false, a fresh GasPass, two runs awake, then one with no
	## chunk active: right pairs are formed by the diffusing cells with x +
	## 1 < 24, x 0 to 22 but the wall 12 (no diffusing cell), 22; cell 11's
	## meets the wall, kind wall, and is not handed on: 21 calls (23 cells
	## with a right neighbour, less the wall and cell 11's pair). Nothing
	## moves (every pair is air ONE beside air ONE, which _list_diffusion
	## leaves at its sole test; the two bodies, x 0-11 and 13-23, at their
	## pooling target, quantity ONE at capacity ONE; no link, one row for
	## advection, no sky cell), so the second run reads 21; then 0
	## (same_sole_pairs 0 throughout: the rule is off). With sole_first true
	## and steam ONE added to (5, 0) beside its air, one run awake, then one
	## with no chunk active: the links and the advection move nothing (no
	## pile; no cell above any), so diffusion meets the cells as laid; the
	## cached sole of (5, 0) is -1 (two gas portions), of the wall -1, of
	## every other cell air (1). Pair (4, 5): sole air against -1, handed
	## on, (5, 0) free: called. Pair (5, 6): the cell's sole -1, the rule
	## does not apply, (6, 0) free: called. Pair (11, 12): air against -1,
	## not passed by, the wall: not called. The other 19 of the 22 pairs are
	## air beside air, passed by (same_sole_pairs 19): 2 calls; then 0 and
	## 0. A ReferenceGasPass on copies runs the round's-start walk: 0 behind
	## every run.
	## Break: a pair counted before its kind test (22).
	var off_pass := GasPass.new()
	off_pass.sole_first = false
	var off := _counts_behind(off_pass, _row_with(12, "wall"), 2)
	var on := _counts_behind(GasPass.new(), _row_with(5, "steam"), 1)
	var ref_off_pass := ReferenceGasPass.new()
	ref_off_pass.sole_first = false
	var ref_off := _counts_behind(ref_off_pass, _row_with(12, "wall"), 2)
	var ref_on := _counts_behind(ReferenceGasPass.new(), _row_with(5, "steam"), 1)
	var got := [off[0][1], off[1][1], off[2][1], on[0][1], on[1][1]]
	var passed := [off[0][2], off[1][2], on[0][2], on[1][2]]
	var ref := [ref_off[0][1], ref_off[1][1], ref_off[2][1], ref_on[0][1], ref_on[1][1]]
	var ok := got == [21, 21, 0, 2, 0] and passed == [0, 0, 19, 0] and ref == [0, 0, 0, 0, 0]
	var msg := ("expected diffusion_calls [21, 21, 0] on the wall row with the rule off and [2, 0] with the steam and "
		+ "the rule on, same_sole_pairs [0, 0, 19, 0], the reference 0 behind every run; got %s, %s, reference %s") % [
			str(got), str(passed), str(ref)]
	return H.result("gas_diffusion_calls_count", ok, msg)


static func _air_world(width: int, p: CellProps) -> CellWorld:
	## width by 8 of air ONE at ambient: width / 8 chunks in a row, 64 cells
	## each, no wall and no sky cell.
	var w := CellWorld.new(width, 8)
	H.fill_air(w, p)
	return w


static func _fresh_field(w: CellWorld, p: CellProps) -> GasField:
	## A new field of w refreshed whole: what a pass's field equals when
	## every word of it is current.
	var f := GasField.new(w)
	f.refresh_all(w, p)
	return f


static func _test_snap_passed_count() -> Dictionary:
	## Rule W10's count (pass-speed design 16.5, its guard as ruled on
	## 2026-12-31, PS3-R10): snap_passed is the cells of the chunks the last
	## snapshot passed by, set to 0 at the head of every _snapshot. 24 by 8
	## of air at ambient is three chunks in a row (x 0 to 7, 8 to 15, 16 to
	## 23), 64 cells each, no sky cell; every cell holds air ONE at pressure
	## ONE, so no run moves or marks anything (asserted: the sleeper's
	## changed flags are the same behind each run as before it). Three
	## passes, each on its own world and sleeper: a GasPass, a GasPass with
	## snap_by_marks false from the start until run 8, and a TimedGasPass
	## (the probes' double, whose run repeats GasPass.run and calls the
	## pass's _start_chain, _look and _snapshot). The rule is on while the
	## pass's chain of looks stands: it starts where run refreshes the field
	## whole (run 1), and every later run here looks at the sleeper's ticks
	## one more than the look before it.
	## Run 1: mark_all, begin_tick (ticks 1, every chunk active by its own
	## mark, none woken by a neighbour), run: 0; 192 cells refreshed.
	## Run 2: cell 0 marked (chunk 0), begin_tick (active [1, 1, 0],
	## neighbour_woken [0, 1, 0]), run: chunk 1 passed by, 64; chunk 0
	## refreshed, 64.
	## Run 3: begin_tick with nothing marked (no chunk active), run: it
	## returns before its snapshot and the count holds run 2's 64; the
	## double notes 0 cells refreshed.
	## Run 4: cell 8 marked ((8, 0), chunk 1), begin_tick (active [1, 1, 1],
	## neighbour_woken [1, 0, 1]), run: the look of run 3's return kept the
	## chain, so chunks 0 and 2 are passed by, 128 (a fresh figure, not the
	## 64 held); chunk 1 refreshed, 64.
	## Run 5: cell 0 marked, begin_tick (active [1, 1, 0], neighbour_woken
	## [0, 1, 0]), then cell 8 marked (chunk 1: woken by a neighbour and
	## marked since), run: 0; chunks 0 and 1 refreshed, 128.
	## Run 6: cell 0 marked, begin_tick (it spends run 5's mark of chunk 1
	## as well: active [1, 1, 1], neighbour_woken [0, 0, 1]), run: chunk 2
	## passed by, 64; 128 refreshed.
	## Run 7: snap_by_marks false, cell 0 marked, begin_tick (active [1, 1,
	## 0], neighbour_woken [0, 1, 0]), run: 0; 128 refreshed.
	## Run 8: snap_by_marks true on all three passes, cell 0 marked,
	## begin_tick (the same flags), run: the looks made with the switch
	## false kept each chain (seven looks in sequence for the second pass,
	## one for the others), so chunk 1 is passed by, 64, by the second pass
	## as well; chunk 0 refreshed, 64.
	## Expected [0, 64, 64, 128, 0, 64, 0, 64] for the pass and for the
	## double, [0, 0, 0, 0, 0, 0, 0, 64] for the pass whose switch is false
	## until run 8, the double's "refreshed" [192, 64, 0, 64, 128, 128, 128,
	## 64] (the snapshot's own count of its refresh list), and behind every
	## run the three fields equal (fields_differ).
	## Break: GasPass.run's return with no chunk active making no look: run
	## 4's look finds the sleeper's ticks 4 against the record's 2 and the
	## chain is broken for good: runs 4, 6 and 8 read 0.
	var p := H.make_props()
	var passes: Array[GasPass] = [GasPass.new(), GasPass.new(), TimedGasPass.new()]
	passes[1].snap_by_marks = false
	var worlds: Array[CellWorld] = []
	var sleeps: Array[ChunkSleep] = []
	for _i in range(3):
		worlds.append(_air_world(24, p))
		sleeps.append(ChunkSleep.new(24, 8))
	var all := -1
	var none := -2
	var before := PackedInt32Array([all, 0, none, 8, 0, 0, 0, 0])
	var since := PackedInt32Array([none, none, none, none, 8, none, none, none])
	var counts: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	var marking := 0
	var parted := 0
	for r in range(8):
		for i in range(3):
			var s := sleeps[i]
			if r == 6:
				passes[i].snap_by_marks = false
			elif r == 7:
				passes[i].snap_by_marks = true
			if before[r] == all:
				s.mark_all()
			elif before[r] != none:
				s.mark_cell(before[r])
			s.begin_tick()
			if since[r] != none:
				s.mark_cell(since[r])
			var flags := s.changed.duplicate()
			passes[i].run(worlds[i], p, NO_SKY, s)
			counts[i].append(passes[i].snap_passed)
			if s.changed != flags:
				marking += 1
			if i > 0 and P.fields_differ(passes[0].field, passes[i].field) != "":
				parted += 1
	var refreshed: PackedInt64Array = (passes[2] as TimedGasPass).take()["refreshed"]
	var expected := PackedInt32Array([0, 64, 64, 128, 0, 64, 0, 64])
	var ok := (counts[0] == expected and counts[1] == PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 64])
		and counts[2] == expected and refreshed == PackedInt64Array([192, 64, 0, 64, 128, 128, 128, 64])
		and marking == 0 and parted == 0)
	var msg := ("expected snap_passed [0, 64, 64, 128, 0, 64, 0, 64] for the pass and for its double, [0, 0, 0, 0, "
		+ "0, 0, 0, 64] with the switch false until run 8, the double's refreshed [192, 64, 0, 64, 128, 128, 128, "
		+ "64], no run marking and no field parting from the first pass's; got %s, %s and %s, refreshed %s, %d "
		+ "runs marking, %d fields parted") % [str(counts[0]), str(counts[1]), str(counts[2]), str(refreshed),
			marking, parted]
	return H.result("gas_snap_passed_count", ok, msg)


static func _snap_pair(p: CellProps, width: int) -> Dictionary:
	## Two gas passes, the first with snap_by_marks true and the second with
	## it false, each on its own world of _air_world(width, p) and its own
	## sleeper, both run as runs 1 and 2 of gas_snap_passed_count (mark_all,
	## begin_tick, run; cell 0 marked, begin_tick, run). Behind them each
	## pass's chain of looks stands, its last look at the sleeper's ticks 2,
	## and no chunk is marked (air at ambient: no run moves anything).
	## Returns {"worlds", "sleeps", "passes"}, the rule's side first.
	var worlds: Array[CellWorld] = []
	var sleeps: Array[ChunkSleep] = []
	var passes: Array[GasPass] = []
	for i in range(2):
		var w := _air_world(width, p)
		var s := ChunkSleep.new(width, 8)
		var gp := GasPass.new()
		gp.snap_by_marks = i == 0
		s.mark_all()
		s.begin_tick()
		gp.run(w, p, NO_SKY, s)
		s.mark_cell(0)
		s.begin_tick()
		gp.run(w, p, NO_SKY, s)
		worlds.append(w)
		sleeps.append(s)
		passes.append(gp)
	return {"worlds": worlds, "sleeps": sleeps, "passes": passes}


static func _steam(pair: Dictionary, x: int, y: int, mark: bool) -> int:
	## The write of the rule's tests: steam ONE added as gas to (x, y) in
	## both worlds of the pair, the cell's energy left as it stands; with
	## mark, the cell marked on each world's sleeper. Returns the cell.
	var worlds: Array[CellWorld] = pair["worlds"]
	var sleeps: Array[ChunkSleep] = pair["sleeps"]
	var c := worlds[0].idx(x, y)
	for i in range(2):
		worlds[i].add_portion(c, H.STEAM, ONE, GAS)
		if mark:
			sleeps[i].mark_cell(c)
	return c


static func _begin(pair: Dictionary, cell: int) -> void:
	## begin_tick on both sleepers of the pair, cell marked on each first
	## when it is 0 or above.
	var sleeps: Array[ChunkSleep] = pair["sleeps"]
	for s in sleeps:
		if cell >= 0:
			s.mark_cell(cell)
		s.begin_tick()


static func _snap(p: CellProps, pair: Dictionary, by_run: bool = false) -> void:
	## _snapshot called directly on each pass of the pair with its own world
	## and sleeper; with by_run, a whole run in its place (no sky cell).
	var worlds: Array[CellWorld] = pair["worlds"]
	var sleeps: Array[ChunkSleep] = pair["sleeps"]
	var passes: Array[GasPass] = pair["passes"]
	for i in range(2):
		if by_run:
			passes[i].run(worlds[i], p, NO_SKY, sleeps[i])
		else:
			passes[i]._snapshot(worlds[i], p, sleeps[i])


static func _snap_said(witness: String, p: CellProps, worlds: Array[CellWorld], passes: Array[GasPass],
		passed: int) -> String:
	## "" when the two passes' fields are equal (fields_differ), each equals
	## a new field's refresh_all of its world, the two worlds hash equal and,
	## with passed 0 or above, the first pass's snap_passed is passed and
	## the second's 0; else the witness's name and what it found.
	var pair_said := P.fields_differ(passes[0].field, passes[1].field)
	var on_said := P.fields_differ(passes[0].field, _fresh_field(worlds[0], p))
	var off_said := P.fields_differ(passes[1].field, _fresh_field(worlds[1], p))
	var hashes := worlds[0].state_hash() == worlds[1].state_hash()
	var counted := passed < 0 or (passes[0].snap_passed == passed and passes[1].snap_passed == 0)
	if pair_said == "" and on_said == "" and off_said == "" and hashes and counted:
		return ""
	return "%s: the rule's field against the other's '%s', against a fresh one '%s', the other's against a fresh one '%s', hashes equal %s, snap_passed %d / %d" % [
		witness, pair_said, on_said, off_said, str(hashes), passes[0].snap_passed, passes[1].snap_passed]


static func _stale_cells(f: GasField, fresh: GasField) -> PackedInt32Array:
	## The cells in which one of the seven words of f (kind, tau, capacity,
	## quantity, density, perm, sole) is not fresh's, ascending.
	var cells := PackedInt32Array()
	for cell in range(f.cell_count):
		if (f.kind[cell] != fresh.kind[cell] or f.tau[cell] != fresh.tau[cell]
				or f.capacity[cell] != fresh.capacity[cell] or f.quantity[cell] != fresh.quantity[cell]
				or f.density[cell] != fresh.density[cell] or f.perm[cell] != fresh.perm[cell]
				or f.sole[cell] != fresh.sole[cell]):
			cells.append(cell)
	return cells


static func _seven_words(f: GasField, cell: int) -> Array:
	## [kind, tau, capacity, quantity, density, perm, sole] of cell in f.
	return [f.kind[cell], f.tau[cell], f.capacity[cell], f.quantity[cell], f.density[cell], f.perm[cell],
		f.sole[cell]]


static func _test_snap_by_marks_marked_write_exact() -> Dictionary:
	## A write with its mark is refreshed as with rule W10 off (pass-speed
	## design 16.7), and one without it is passed by. Each witness is a new
	## pair (_snap_pair: 24 by 8 of air at ambient, three chunks in a row,
	## the rule's pass and a pass with snap_by_marks false, each with its
	## own world and sleeper, both run twice: the first pass's chain stands,
	## its last look at ticks 2, nothing marked). The write is steam ONE
	## added as gas to (12, 3), a cell of chunk 1, its energy left at 1378.
	## The snapshot is then called directly, so that nothing moves the
	## steam before the fields are read.
	## The cell's seven words before the write: kind free, tau ONE, capacity
	## ONE (room ONE: gas takes none), quantity ONE, density 1258 (air's
	## mass 1258 over ONE, at tau ONE), perm ONE, sole air. Behind a refresh
	## of the written cell: thermal mass 301 + 314 = 615, e_ambient(615) =
	## (615 * 293 * 65536) >> 22 = 2815, tau = 2815 * ONE / 1378 =
	## 2_142_047 (1378 * 2_142_047 = 2_951_740_766, 674 short of 2815 *
	## ONE); capacity (ONE * 2_142_047) >> 20 = 2_142_047; quantity 2 ONE;
	## density: mass 1258 + 629 = 1887, mean 1887 * ONE / (2 ONE) = 943,
	## (943 * 2_142_047) >> 20 = 1926; sole -1 (two gas portions); kind and
	## perm as before (a write of gas moves neither).
	## marked_before: the write marked, then cell 0 marked, begin_tick
	## (ticks 3, active [1, 1, 1], neighbour_woken [0, 0, 1]), the
	## snapshot: chunk 1 is active by its own mark and is refreshed (the
	## rule passes chunk 2 by, which nothing wrote). The two fields are
	## equal and each equals a new field's refresh_all of its world.
	## marked_since: cell 0 marked, begin_tick (ticks 3, active [1, 1, 0],
	## neighbour_woken [0, 1, 0]), then the write with its mark (changed
	## [0, 1, 0]), the snapshot: chunk 1 is woken by a neighbour and marked
	## since, so it is refreshed. The same equalities.
	## unmarked_is_passed_by: cell 0 marked, begin_tick, the write with no
	## mark, the snapshot: chunk 1 is woken by a neighbour alone and not
	## marked, so the rule's pass passes its 64 cells by and keeps the
	## cell's words as they stood, while the second pass refreshes them: the
	## second's field equals a fresh one, and the first's differs from a
	## fresh one in (12, 3) and in no other cell, by tau, capacity,
	## quantity, density and sole. This witness shows the scene reaches a
	## cell the rule passes by, and is the test that tells of a writer that
	## does not mark.
	## Break: the rule's test reading neighbour_woken alone (not changed):
	## marked_since's chunk 1 is passed by, and the rule's field differs
	## from the other's by tau.
	var p := H.make_props()
	var found := PackedStringArray()
	var before := _snap_pair(p, 24)
	_steam(before, 12, 3, true)
	_begin(before, 0)
	_snap(p, before)
	found.append(_snap_said("marked_before", p, before["worlds"], before["passes"], -1))
	var since := _snap_pair(p, 24)
	_begin(since, 0)
	_steam(since, 12, 3, true)
	_snap(p, since)
	found.append(_snap_said("marked_since", p, since["worlds"], since["passes"], -1))
	var unmarked := _snap_pair(p, 24)
	_begin(unmarked, 0)
	var c := _steam(unmarked, 12, 3, false)
	_snap(p, unmarked)
	var uw: Array[CellWorld] = unmarked["worlds"]
	var up: Array[GasPass] = unmarked["passes"]
	var fresh := _fresh_field(uw[0], p)
	var stale := _stale_cells(up[0].field, fresh)
	var kept := _seven_words(up[0].field, c)
	var current := _seven_words(fresh, c)
	var off_said := P.fields_differ(up[1].field, _fresh_field(uw[1], p))
	var unmarked_ok := (stale == PackedInt32Array([c]) and off_said == ""
		and kept == [GasField.KIND_FREE, ONE, ONE, ONE, 1258, ONE, H.AIR]
		and current == [GasField.KIND_FREE, 2_142_047, 2_142_047, 2 * ONE, 1926, ONE, -1]
		and up[0].snap_passed == 64 and up[1].snap_passed == 0)
	var said := ""
	for line in found:
		if line != "":
			said += line + "; "
	var ok := said == "" and unmarked_ok
	var msg := ("expected marked_before and marked_since to give equal fields, each equal to a fresh one; "
		+ "unmarked_is_passed_by: the rule's field stale in cell %d alone, its words [0, ONE, ONE, ONE, 1258, ONE, "
		+ "1] against a fresh [0, 2142047, 2142047, 2 ONE, 1926, ONE, -1], the other's field equal to a fresh one, "
		+ "snap_passed 64 / 0; got %s; unmarked_is_passed_by stale cells %s, words %s against %s, the other's "
		+ "against a fresh one '%s', snap_passed %d / %d") % [c, "the first two as expected" if said == "" else said,
			str(stale), str(kept), str(current), off_said, up[0].snap_passed, up[1].snap_passed]
	return H.result("gas_snap_by_marks_marked_write_exact", ok, msg)


static func _test_snap_by_marks_guard() -> Dictionary:
	## Rule W10's chain of looks, clause by clause (pass-speed design 16.5,
	## its guard as ruled on 2026-12-31, PS3-R10): the rule is on while
	## every begin_tick of the sleeper since run refreshed the field whole
	## has had a look of the pass behind it (a snapshot, or a run's return
	## with no chunk active) on that world and that sleeper. Each witness
	## breaks the chain one way, with a write whose mark is no longer in
	## the flags the snapshot reads and whose chunk is then woken by a
	## neighbour alone: the rule must be off, so the rule's pass refreshes
	## the written cell as the pass with snap_by_marks false does. Each is a
	## new pair (_snap_pair, run twice, the last look at ticks 2) and ends
	## with the two fields equal, each equal to a new field's refresh_all of
	## its world, the two worlds hashing equal and snap_passed 0 in both, but
	## for load (64 against 0). The write is steam ONE added to a cell, as in
	## gas_snap_by_marks_marked_write_exact.
	## two_begin_ticks: the write to (12, 3) marked, begin_tick (ticks 3:
	## the mark spent with no look behind it), cell 0 marked, begin_tick
	## (ticks 4, active [1, 1, 0], neighbour_woken [0, 1, 0]: asserted, so
	## that chunk 1 stays woken by a neighbour alone), the snapshot: ticks 4
	## against the record's 2.
	## other_sleeper: the write to (12, 3) marked on each pair's sleeper;
	## the snapshot is handed a second sleeper of the same size, made (every
	## chunk marked), stepped by two begin_ticks (nothing active), cell 0
	## marked and a third begin_tick: ticks 3, one more than the record's,
	## neighbour_woken [0, 1, 0] (asserted).
	## missed_begin_tick, twice, by the snapshot and by whole runs: 32 by 8,
	## four chunks in a row. The write to (3, 3), chunk 0, marked;
	## begin_tick (ticks 3, the mark spent with no look); cell 24 marked
	## (chunk 3), begin_tick (ticks 4, active [0, 0, 1, 1]), a look: the
	## chain breaks (4 against 2), and chunk 0 sleeps, so neither pass
	## refreshes it; cell 8 marked (chunk 1), begin_tick (ticks 5, active
	## [1, 1, 1, 0], neighbour_woken [1, 0, 1, 0]), a look, one tick behind
	## the last: the chain stays broken, so chunk 0 is refreshed. A rule
	## that looked one look back alone would pass chunk 0 by here and keep
	## its stale words. By whole runs the steam, once seen, diffuses and is
	## pooled in both worlds alike: the hashes are equal.
	## second_world_twice: a second world for each pass, air at ambient with
	## steam ONE in (20, 3), chunk 2, never marked. Cell 0 marked,
	## begin_tick (ticks 3, active [1, 1, 0]), the snapshot handed the
	## second world: the chain breaks (another world), chunks 0 and 1 are
	## refreshed from it and chunk 2 keeps the first world's words; cell 8
	## marked, begin_tick (ticks 4, active [1, 1, 1], neighbour_woken [1,
	## 0, 1]), the snapshot handed the second world again, in sequence with
	## the last look: the chain stays broken, chunk 2 is refreshed, and the
	## field equals a fresh one of the second world.
	## load: the write to (12, 3) marked; a new pass (snap_by_marks as
	## before) and a new sleeper on the same world, the sleeper's
	## construction marks spent by a begin_tick, cell 0 marked, a second
	## begin_tick (active [1, 1, 0], neighbour_woken [0, 1, 0]), a whole
	## run: the new pass refreshes its new field whole, so its chain starts
	## on current words, and its first snapshot passes chunk 1 by. The run
	## refreshes the field whole at the sleeper's ticks 2 and starts the
	## chain there; the run's snapshot looks at ticks 2, equal to the
	## record's, so the chain stands; chunk 1 is active, woken by chunk 0's
	## mark alone, and not marked since: its 64 cells are passed by. The
	## other pass, its switch false, passes nothing by: 64 against 0.
	## Break: the look without its sleeper clause: other_sleeper's chunk 1
	## is passed by, and the rule's field differs from the other's by tau.
	## Break: two_begin_ticks staged with cell 8 marked in place of cell 0:
	## chunk 1 is active by its own mark and refreshed whatever the chain
	## says, so the witness holds nothing; neighbour_woken reads [1, 0, 1]
	## and the test fails on the staged flags.
	var p := H.make_props()
	var found := PackedStringArray()
	var pair := _snap_pair(p, 24)
	_steam(pair, 12, 3, true)
	_begin(pair, -1)
	_begin(pair, 0)
	var begun: Array[ChunkSleep] = pair["sleeps"]
	var staged := (begun[0].ticks == 4 and begun[0].active == PackedInt32Array([1, 1, 0])
		and begun[0].neighbour_woken == PackedInt32Array([0, 1, 0]))
	_snap(p, pair)
	found.append(_snap_said("two_begin_ticks", p, pair["worlds"], pair["passes"], 0))
	pair = _snap_pair(p, 24)
	_steam(pair, 12, 3, true)
	var worlds: Array[CellWorld] = pair["worlds"]
	var passes: Array[GasPass] = pair["passes"]
	for i in range(2):
		var s2 := ChunkSleep.new(24, 8)
		s2.begin_tick()
		s2.begin_tick()
		s2.mark_cell(0)
		s2.begin_tick()
		staged = staged and s2.ticks == 3 and s2.neighbour_woken == PackedInt32Array([0, 1, 0])
		passes[i]._snapshot(worlds[i], p, s2)
	found.append(_snap_said("other_sleeper", p, worlds, passes, 0))
	for by_run: bool in [false, true]:
		pair = _snap_pair(p, 32)
		_steam(pair, 3, 3, true)
		_begin(pair, -1)
		_begin(pair, 24)
		_snap(p, pair, by_run)
		_begin(pair, 8)
		var sleeps: Array[ChunkSleep] = pair["sleeps"]
		staged = staged and sleeps[0].neighbour_woken == PackedInt32Array([1, 0, 1, 0])
		_snap(p, pair, by_run)
		found.append(_snap_said("missed_begin_tick by %s" % ("runs" if by_run else "the snapshot"), p,
			pair["worlds"], pair["passes"], 0))
	pair = _snap_pair(p, 24)
	passes = pair["passes"]
	var firsts: Array[ChunkSleep] = pair["sleeps"]
	var seconds: Array[CellWorld] = []
	for _i in range(2):
		var second := _air_world(24, p)
		second.add_portion(second.idx(20, 3), H.STEAM, ONE, GAS)
		seconds.append(second)
	for mark: int in [0, 8]:
		_begin(pair, mark)
		for i in range(2):
			passes[i]._snapshot(seconds[i], p, firsts[i])
	staged = staged and firsts[0].neighbour_woken == PackedInt32Array([1, 0, 1])
	found.append(_snap_said("second_world_twice", p, seconds, passes, 0))
	pair = _snap_pair(p, 24)
	_steam(pair, 12, 3, true)
	worlds = pair["worlds"]
	var loaded: Array[GasPass] = []
	for i in range(2):
		var gp := GasPass.new()
		gp.snap_by_marks = i == 0
		var s3 := ChunkSleep.new(24, 8)
		s3.begin_tick()
		s3.mark_cell(0)
		s3.begin_tick()
		staged = staged and s3.neighbour_woken == PackedInt32Array([0, 1, 0])
		gp.run(worlds[i], p, NO_SKY, s3)
		loaded.append(gp)
	found.append(_snap_said("load", p, worlds, loaded, 64))
	var said := ""
	for line in found:
		if line != "":
			said += line + "; "
	var ok := said == "" and staged
	var msg := ("expected each of two_begin_ticks, other_sleeper, missed_begin_tick (by the snapshot and by runs), "
		+ "second_world_twice and load to give equal fields, each equal to a fresh one, equal hashes and "
		+ "snap_passed 0 / 0 (load 64 / 0), the flags staged as derived; got %s, staged %s") % [
			"all of them" if said == "" else said, str(staged)]
	return H.result("gas_snap_by_marks_guard", ok, msg)


static func _test_snap_by_marks_under_heat_exact() -> Dictionary:
	## Rule W10 against its off road under a real writer (pass-speed design
	## 16.7): the heat pass's own _apply writes cells of a chunk that a
	## neighbour's mark wakes in every tick. Two sides, the second's gas
	## pass with snap_by_marks false, each its own world, sleeper, heat pass
	## and gas pass: 24 by 8 of air at ambient (three chunks in a row) with
	## a 3 by 3 block of iron wall centred on (20, 4), in chunk 2, at
	## ambient but for its centre, raised to 800 degrees (E_IRON 800 =
	## (907_749 * 800 * 65536) >> 22 = 11_346_862) with its mark. Forty
	## ticks, each: cell 8 marked ((8, 0), chunk 1), begin_tick, the heat
	## pass's run (no burner cell, no boundary cell), the gas pass's run (no
	## sky cell). Behind the first tick steam ONE is put into cell 8 and the
	## cell set to ambient for what it holds (e_ambient(301 + 314) = 2815):
	## the write whose mark is the next tick's own mark of cell 8. Asserts:
	## behind every tick the two fields equal (fields_differ) and the two
	## worlds' hashes equal; behind the last tick each field equal to a new
	## field's refresh_all of its world; and the first gas pass's
	## snap_passed 0 behind tick 1 and 64 behind tick 2.
	## Tick 1: every chunk is active by the sleeper's construction marks and
	## none is woken by a neighbour: 0. The heat run moves energy from the
	## centre to its four iron neighbours and nothing else (iron beside
	## iron: rate = clamp = 907_749 / 8 = 113_468, the difference about 507
	## degrees; every other pair is a tie, or iron beside air at ambient,
	## (75 * 216) >> 22 = 0), and _apply marks chunk 2. The gas run finds
	## air ONE at ambient in every open cell and marks nothing.
	## Tick 2: begin_tick finds chunk 1 (cell 8) and chunk 2 (the apply)
	## marked: every chunk active, neighbour_woken [1, 0, 0]. The heat run
	## writes cells of chunk 2 alone (the block's iron and now the air
	## beside it; the steam's cell at ambient beside air at ambient gives
	## nothing: temperatures (2815 << 22) / 615 = 19_198_318 and
	## 19_201_830, clamp 301 * 615 / (4 * 916) = 50, (50 * 3512) >> 22 = 0),
	## so at the snapshot chunk 0 is woken by a neighbour alone and not
	## marked: its 64 cells are passed by. Chunk 2 is active by its own mark
	## and marked again, and is refreshed.
	## The steam is what gives a cell of the chunk passed by work in the
	## tick's sweeps (the scene without it has no pile, no mixed pair and no
	## closed cell, and the sweeps then read nothing of the list of active
	## cells that moves anything): in tick 2 the diffusion forms the pair
	## (7, 0)-(8, 0) from (7, 0), a cell of chunk 0, by its right side (from
	## (8, 0) the left pair is formed only when chunk 0 sleeps); scale =
	## ((ONE * ONE) >> 20) / 50 = 20_971, the steam's mole fractions 0 and
	## ONE / 2, so (20_971 * 524_288) >> 20 = 10_485 of steam goes left and
	## as much air right. A snapshot that left the cells of a chunk it
	## passes by off the list would not form that pair, and the two worlds
	## would part behind tick 2.
	## Why the mutation shows: with _apply marking nothing, tick 1 leaves
	## chunk 2 unmarked, so in tick 2 it is woken by chunk 1's mark alone
	## (neighbour_woken [1, 0, 1]) and still unmarked at the snapshot, while
	## heat_active has the heat pass visit it: the iron beside the centre,
	## some 63 degrees above ambient, gives the air beside the block
	## (75 * about 4_150_000) >> 22 = 74 quanta a pair, with no mark. The
	## first side's snapshot passes chunk 2 by and keeps those cells' tau;
	## the second side's refreshes it.
	## Break: HeatPass._apply without its sleep.mark_cell(cell): behind tick
	## 2 the two fields differ by tau.
	var p := H.make_props()
	var worlds: Array[CellWorld] = []
	var sleeps: Array[ChunkSleep] = []
	var heats: Array[HeatPass] = []
	var gases: Array[GasPass] = []
	for i in range(2):
		var w := CellWorld.new(24, 8)
		for y in range(3, 6):
			for x in range(19, 22):
				var cell := w.idx(x, y)
				w.mask[cell] = CellWorld.MASK_WALL
				w.wall_substance[cell] = H.IRON
		H.fill_air(w, p)
		var s := ChunkSleep.new(24, 8)
		var hot := w.idx(20, 4)
		w.energy[hot] = w.energy_at(w.thermal_mass(hot, p), 800 * TEMP)
		s.mark_cell(hot)
		var gp := GasPass.new()
		gp.snap_by_marks = i == 0
		worlds.append(w)
		sleeps.append(s)
		heats.append(HeatPass.new())
		gases.append(gp)
	var centre := worlds[0].energy[worlds[0].idx(20, 4)]
	var steam_energy := 0
	var diff := ""
	var passed := PackedInt32Array()
	var tick := 0
	while diff == "" and tick < 40:
		for i in range(2):
			sleeps[i].mark_cell(8)
			sleeps[i].begin_tick()
			heats[i].run(worlds[i], p, NO_SKY, NO_SKY, sleeps[i])
			gases[i].run(worlds[i], p, NO_SKY, sleeps[i])
		tick += 1
		passed.append(gases[0].snap_passed)
		var field := P.fields_differ(gases[0].field, gases[1].field)
		var hashes := worlds[0].state_hash() == worlds[1].state_hash()
		if field != "" or not hashes:
			diff = "tick %d: the fields %s, the hashes %s" % [tick,
				"equal" if field == "" else "differ by " + field, "equal" if hashes else "differ"]
		if tick == 1:
			for i in range(2):
				worlds[i].add_portion(8, H.STEAM, ONE, GAS)
				worlds[i].set_ambient(8, p)
			steam_energy = worlds[0].energy[8]
	var on_fresh := P.fields_differ(gases[0].field, _fresh_field(worlds[0], p))
	var off_fresh := P.fields_differ(gases[1].field, _fresh_field(worlds[1], p))
	var ok := (diff == "" and tick == 40 and centre == 11_346_862 and steam_energy == 2815
		and passed.slice(0, 2) == PackedInt32Array([0, 64]) and on_fresh == "" and off_fresh == "")
	var msg := ("expected the centre at 11346862, the steam's cell at 2815, the two sides equal behind each of 40 "
		+ "ticks, each field equal to a fresh one behind the last, the rule's snap_passed 0 behind tick 1 and 64 "
		+ "behind tick 2; got the centre at %d, the steam's cell at %d, %s after %d ticks, against a fresh one "
		+ "'%s' and '%s', snap_passed %s") % [centre, steam_energy,
			"no difference" if diff == "" else diff, tick, on_fresh, off_fresh, str(passed)]
	return H.result("gas_snap_by_marks_under_heat_exact", ok, msg)


static func _test_snap_reference_never_starts_chain() -> Dictionary:
	## Rule W10 in a reference (pass-speed design 16.5, its guard as ruled on
	## 2026-12-31, PS3-R10; the round's coverage audit, Task 9): only run's
	## whole refresh of a new world starts the chain of looks, and
	## ReferenceGasPass.run makes its field and takes the world as its own
	## before GasPass.run's test of the world, so the chain never starts in a
	## reference and the rule passes nothing by there, whatever its switch
	## holds: the soak's third tick is the round's start for this rule. A
	## GasPass and a ReferenceGasPass, each with snap_by_marks true (as
	## made), each on its own world of _air_world(24, p) (three chunks in a
	## row, 64 cells each, air ONE at ambient: no run moves or marks
	## anything) and its own sleeper, run as runs 1 and 2 of
	## gas_snap_passed_count. Run 1: mark_all, begin_tick (ticks 1, every
	## chunk active by its own mark, none woken by a neighbour), run: the
	## GasPass refreshes its field whole, starts its chain (the record at
	## ticks 1) and looks at ticks 1, in sequence; the reference makes its
	## field whole in its own run, GasPass.run finds the world its own and
	## starts no chain, and the snapshot's look finds no record and leaves
	## the flag false, as made; no chunk is woken: 0 for both. Run 2: cell 0
	## marked (chunk 0), begin_tick (ticks 2, active [1, 1, 0],
	## neighbour_woken [0, 1, 0]), run: the GasPass's look at ticks 2, one
	## more than the record's, on the recorded world and sleeper: its chain
	## stands and chunk 1 is passed by, 64; the reference's flag is false and
	## chunk 1 is refreshed, 0. Behind each run the two fields are equal
	## (fields_differ). Expected snap_passed [0, 64] and [0, 0].
	## Break: a look that finds no record starting the chain (the
	## reference's first snapshot makes such a look): the reference reads
	## [0, 64].
	var p := H.make_props()
	var passes: Array[GasPass] = [GasPass.new(), ReferenceGasPass.new()]
	var worlds: Array[CellWorld] = []
	var sleeps: Array[ChunkSleep] = []
	for _i in range(2):
		worlds.append(_air_world(24, p))
		sleeps.append(ChunkSleep.new(24, 8))
	var counts: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
	var parted := PackedStringArray()
	for r in range(2):
		for i in range(2):
			if r == 0:
				sleeps[i].mark_all()
			else:
				sleeps[i].mark_cell(0)
			sleeps[i].begin_tick()
			passes[i].run(worlds[i], p, NO_SKY, sleeps[i])
			counts[i].append(passes[i].snap_passed)
		parted.append(P.fields_differ(passes[0].field, passes[1].field))
	var is_ref := passes[1] is ReferenceGasPass and passes[1].field is ReferenceGasField
	var ok := (is_ref and counts[0] == PackedInt32Array([0, 64]) and counts[1] == PackedInt32Array([0, 0])
		and parted == PackedStringArray(["", ""]))
	var msg := ("expected snap_passed [0, 64] for the GasPass and [0, 0] for the ReferenceGasPass, its field a "
		+ "ReferenceGasField, the two fields equal behind both runs; got %s and %s, the reference's %s, fields %s") % [
			str(counts[0]), str(counts[1]), str(is_ref), str(parted)]
	return H.result("gas_snap_reference_never_starts_chain", ok, msg)
