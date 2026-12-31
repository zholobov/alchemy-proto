class_name TestPowderPass
extends RefCounted
## Unit tests for the integer powder pass (core design 6.1 as amended by the
## exact arithmetic design 2026-10-20: FALL_SUBSTEPS column-parallel substeps
## of a vertical and a diagonal phase, S1; the carry in POS_ONE accumulating
## the FRAC_ONE speed factor; the displacement law in quanta, R1; energy by
## thermal mass, R2; no randomness, the diagonal side being the pair parity).
## Every expected value is an integer derived in the test's comment from the
## chains of the pass and the world; every assertion is an exact equality.
## Energies are energy_at(cap, t << 16) = floor(cap * t / 64) with the
## full-cell thermal masses of make_props: sand 524_287, ash 104_857, gravel
## 461_372, air 301 (the chains are in test_heat_pass.gd); energy moves with
## matter by the fine thermal mass (2^30: sand ONE 536_870_400, air ONE
## 309_165), the chain of CellWorld.thermal_mass_fine_of.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const P := preload("res://tests/unit/pass_speed_helpers.gd")
const ONE := FixedMath.FRAC_ONE
const POS := FixedMath.POS_ONE
const POWDER := CellWorld.OWNER_POWDER
const GAS := CellWorld.OWNER_GAS
const LIQUID := CellWorld.OWNER_LIQUID
const BODY := CellWorld.OWNER_BODY_BASE
const WALL := CellWorld.MASK_WALL

## floor(524_287 * 293 / 64) = floor(153_616_091 / 64).
const E_SAND_293 := 2_400_251
## floor(524_287 * 373 / 64) = floor(195_559_051 / 64).
const E_SAND_373 := 3_055_610
## floor(104_857 * 293 / 64) = floor(30_723_101 / 64).
const E_ASH_293 := 480_048
## floor(301 * 293 / 64) = floor(88_193 / 64).
const E_AIR_293 := 1378
## floor(461_372 * 293 / 64) = floor(135_181_996 / 64).
const E_GRAVEL_293 := 2_112_218
## Sand over a full cell of ash: mul_div(2_621_440 - 524_288, ONE, 2_621_440)
## = 2_097_152 * 2^20 / 2_621_440 = floor(838_860.8).
const F_SAND_ASH := 838_860
## (838_860 * POS_ONE) >> FRAC_SHIFT = 838_860 >> 4 = floor(52_428.75).
const INC_SAND_ASH := 52_428
## The witnesses of powder_walks_are_the_reference_walks, by index.
const W_COUNT := 23


static func run_tests() -> Array:
	return [
		_test_column_falls_together(),
		_test_single_grain_three_cells(),
		_test_sinking_pacing(),
		_test_diagonal_parity(),
		_test_edge_column_unpaired(),
		_test_gas_back_quanta(),
		_test_conserves_quanta(),
		_test_unit_order_independent(),
		_test_spawn_requests_canonical(),
		_test_rest_carry_zero(),
		_test_sediment_handoff_energy(),
		_test_one_cell_per_substep(),
		_test_slow_diagonal_accumulates(),
		_test_mixed_cell_one_increment(),
		_test_swapped_up_waits_a_tick(),
		_test_right_edge_unpaired(),
		_test_sleeping_exact(),
		_test_slow_sink_stays_awake(),
		_test_piles(),
		_test_landed_column_stays_packed(),
		_test_swap_below_frees_grain_same_phase(),
		_test_sinks_through_lighter(),
		_test_liquid_handoff(),
		_test_blocked(),
		_test_edges(),
		_test_energy(),
		_test_sleeps(),
		_test_conserves(),
		_test_handoff_half_liquid(),
		_test_thin_liquid_takes_powder(),
		_test_slow_sink(),
		_test_blocked_carry_zero(),
		_test_edges_deterministic(),
		_test_handoff_at_liq_min(),
		_test_gas_back_partial(),
		_test_gas_back_overflow(),
		_test_fill_keeps_pore_gas(),
		_test_partial_swap(),
		_test_swap_compacts(),
		_test_body_threshold(),
		_test_settled_clears_on_move(),
		_test_marks_changed_chunks(),
		_test_portions_independent(),
		_test_swap_full_target_no_leak(),
		_test_swap_lowest_slot_on_tie(),
		_test_light_powder_stays_on_liquid(),
		_test_light_powder_enters_wet_room(),
		_test_dense_powder_sinks_whole(),
		_test_sink_boundary(),
		_test_sinks_into_water_with_own_sediment(),
		_test_no_sink_full_cell_swaps(),
		_test_walked_chunks_count(),
		_test_entry_into_empty_chunk_rest_rule(),
		_test_stale_carry_in_empty_chunk_cleared(),
		_test_chunk_emptied_in_first_substep(),
		_test_pass_by_empty_pour_exact(),
		_test_second_world_resizes(),
		_test_no_search_at_rest(),
		_test_powder_walks_are_the_reference_walks(),
		_test_powder_walks_count(),
		_test_substeps_count(),
		_test_head_return_exact(),
		_test_skip_unheld_exact(),
		_test_speed_walk_is_the_speed_factor(),
		_test_speed_walks_count(),
		_test_constants(),
	]


static func _column(world: CellWorld, x: int) -> String:
	## Powder quanta down column x as "[a, b, ...]", top row first.
	var parts := PackedStringArray()
	for y in range(world.height):
		parts.append(str(world.powder_amount(world.idx(x, y))))
	return "[" + ", ".join(parts) + "]"


static func _row(world: CellWorld, y: int) -> String:
	## Powder quanta along row y as "[a, b, ...]", x = 0 first.
	var parts := PackedStringArray()
	for x in range(world.width):
		parts.append(str(world.powder_amount(world.idx(x, y))))
	return "[" + ", ".join(parts) + "]"


static func _powder_cells(world: CellWorld) -> String:
	## "(x,y) quanta" for every cell holding powder, for a result message.
	var parts := PackedStringArray()
	for cell in range(world.cell_count):
		var a := world.powder_amount(cell)
		if a > 0:
			parts.append("(%d,%d) %d" % [world.cell_x(cell), world.cell_y(cell), a])
	return "[" + ", ".join(parts) + "]"


static func _powder_portions(world: CellWorld) -> int:
	## Number of powder portions found by scanning every cell's slots.
	var n := 0
	for cell in range(world.cell_count):
		for k in range(world.count[cell]):
			var i := cell * CellWorld.SLOTS + k
			if world.owner[i] == POWDER and world.amount[i] > 0:
				n += 1
	return n


static func _powder_vector(world: CellWorld) -> PackedInt64Array:
	## Powder quanta per cell in cell order.
	var v := PackedInt64Array()
	v.resize(world.cell_count)
	for cell in range(world.cell_count):
		v[cell] = world.powder_amount(cell)
	return v


static func _spans_vector(world: CellWorld, spans: PackedInt32Array) -> PackedInt64Array:
	## Powder ONE in every cell of the spans, triples (x, top, bottom) of rows
	## inclusive, and 0 elsewhere, as a per-cell vector in cell order.
	var v := PackedInt64Array()
	v.resize(world.cell_count)
	v.fill(0)
	for k in range(0, spans.size(), 3):
		for y in range(spans[k + 1], spans[k + 2] + 1):
			v[world.idx(spans[k], y)] = ONE
	return v


static func _floating_grains(world: CellWorld) -> int:
	## Number of powder cells whose cell below is open and holds no powder.
	var n := 0
	for cell in range(world.cell_count - world.width):
		var below := cell + world.width
		if world.mask[below] != WALL and world.powder_amount(cell) > 0 and world.powder_amount(below) == 0:
			n += 1
	return n


static func _sand(world: CellWorld, x: int, y: int, amt: int = ONE) -> void:
	world.add_portion(world.idx(x, y), H.SAND, amt, POWDER)


static func _ash(world: CellWorld, x: int, y: int, amt: int = ONE) -> void:
	world.add_portion(world.idx(x, y), H.ASH, amt, POWDER)


static func _wall(world: CellWorld, x: int, y: int) -> void:
	var c := world.idx(x, y)
	world.mask[c] = WALL
	world.wall_substance[c] = H.IRON


static func _grain_at(world: CellWorld, x: int, y: int, sub: int = H.SAND) -> bool:
	## Whether (x, y) holds exactly one full cell of powder, and it is sub.
	var c := world.idx(x, y)
	return world.find_portion(c, sub, POWDER) >= 0 and world.powder_amount(c) == ONE


static func _run(world: CellWorld, props: CellProps, sleep: ChunkSleep, tick_index: int = 0) -> PowderPass:
	## One tick of a fresh pass; returns the pass for a test that reads it.
	var pp := PowderPass.new()
	pp.run(world, props, sleep, tick_index)
	return pp


static func _all_carries_zero(world: CellWorld) -> bool:
	for cell in range(world.cell_count):
		if world.fall_carry[cell] != 0:
			return false
	return true


static func _carries(world: CellWorld) -> String:
	## "(x,y) carry" for every cell with a non-zero fall_carry.
	var parts := PackedStringArray()
	for cell in range(world.cell_count):
		if world.fall_carry[cell] != 0:
			parts.append("(%d,%d) %d" % [world.cell_x(cell), world.cell_y(cell), world.fall_carry[cell]])
	return "[" + ", ".join(parts) + "]"


static func _requests(world: CellWorld) -> String:
	## "(cell sub amount energy)" of every spawn request in list order.
	var parts := PackedStringArray()
	for r in world.spawn_requests:
		parts.append("(%d %d %d %d)" % [r["cell"], r["substance"], r["amount"], r["energy"]])
	return "[" + ", ".join(parts) + "]"


static func _pour_scenario(wd: int, ht: int, ticks: int, grains: int, mixed: bool,
		pp: PowderPass, sleeping: bool) -> Dictionary:
	## A wd x ht scene: air at ambient in every open cell; the bottom row an
	## iron wall floor with a water pool (ONE, liquid) over its middle third;
	## a one-cell wall peak three rows up at a quarter of the width and a
	## three-cell wall ledge four rows up at three quarters. Each tick t below
	## grains paints one full grain at ambient into row 0 at x = 1 + (t * 7) %
	## (wd - 2): sand, or ash for every third grain when mixed. With sleeping
	## the tracker runs begin_tick each tick and the painted cell is marked, as
	## the sandbox does; otherwise every chunk is marked all each tick.
	## Returns the world, the tracker, the energy before the first tick, the
	## amount and energy painted, the amount per substance and the energy of
	## every hand-off request over the run, the last tick's request list and
	## the vacuity guard: whether some tick changed the state hash while
	## fewer than all chunks were active (never with every chunk marked all).
	var p := H.make_props()
	var w := CellWorld.new(wd, ht)
	var bottom := ht - 1
	for x in range(wd):
		if x >= wd / 3 and x < 2 * wd / 3:
			w.add_portion(w.idx(x, bottom), H.WATER, ONE, LIQUID)
		else:
			_wall(w, x, bottom)
	_wall(w, wd / 4, bottom - 3)
	for x in range(3 * wd / 4 - 1, 3 * wd / 4 + 2):
		_wall(w, x, bottom - 4)
	H.fill_air(w, p)
	var s := ChunkSleep.new(wd, ht)
	var e_sand := w.e_ambient(w.thermal_mass_of(ONE, H.SAND, p))
	var e_ash := w.e_ambient(w.thermal_mass_of(ONE, H.ASH, p))
	var painted_amount := {H.SAND: 0, H.ASH: 0}
	var handed_amount := {H.SAND: 0, H.ASH: 0}
	var painted_energy := 0
	var handed_energy := 0
	var initial_energy := H.total_energy(w)
	var guard := false
	var prev := w.state_hash()
	for t in range(ticks):
		w.begin_tick()
		if sleeping:
			s.begin_tick()
		else:
			s.mark_all()
		if t < grains:
			var sub := H.ASH if mixed and t % 3 == 2 else H.SAND
			var e := e_ash if sub == H.ASH else e_sand
			var c := w.idx(1 + (t * 7) % (wd - 2), 0)
			w.add_with_energy(c, sub, ONE, POWDER, e)
			painted_amount[sub] += ONE
			painted_energy += e
			s.mark_cell(c)
		pp.run(w, p, s, t)
		for r in w.spawn_requests:
			handed_amount[r["substance"]] += r["amount"]
			handed_energy += r["energy"]
		var h := w.state_hash()
		guard = guard or H.slept_while_changing(s, prev, h)
		prev = h
	return {
		"world": w, "sleep": s, "initial_energy": initial_energy,
		"painted_amount": painted_amount, "painted_energy": painted_energy,
		"handed_amount": handed_amount, "handed_energy": handed_energy,
		"last_requests": w.spawn_requests.duplicate(true), "guard": guard,
	}


static func _test_column_falls_together() -> Dictionary:
	## A column of five full grains in a one-wide shaft (3x12, columns 0 and 2
	## walls, the floor at row 11) at rows 2 to 6 over the four-cell hole of
	## rows 7 to 10. The vertical phase walks the column bottom up, so in each
	## substep the lowest grain moves into the free cell below and every grain
	## above follows into the cell just vacated: f = ONE into room, the carry
	## POS_ONE each substep, the remainder 0. Three substeps move every grain
	## three rows: rows 5 to 9, no gap, rows 2 to 4 and row 10 empty, every
	## fall_carry 0, and the walls keep the diagonal phase from rolling anything.
	## Break: walk the column top down (the grains collide and only the lowest
	## moves), or give the pair phase an increment without a free partner.
	var p := H.make_props()
	var w := CellWorld.new(3, 12)
	for y in range(12):
		_wall(w, 0, y)
		_wall(w, 2, y)
	_wall(w, 1, 11)
	for y in range(2, 7):
		_sand(w, 1, y)
	_run(w, p, H.all_active(w))
	var ok := true
	for y in range(12):
		var want := ONE if y >= 5 and y <= 9 else 0
		ok = ok and w.powder_amount(w.idx(1, y)) == want
	ok = ok and _all_carries_zero(w) and H.total_amount(w, H.SAND) == 5 * ONE
	var msg := "expected column 1 [0, 0, 0, 0, 0, ONE, ONE, ONE, ONE, ONE, 0, 0] and every carry 0; got %s, carries %s" % [
		_column(w, 1), _carries(w)]
	return H.result("powder_column_falls_together", ok, msg)


static func _test_single_grain_three_cells() -> Dictionary:
	## One grain at (1,0) of a 3x8 world full of air: into room f = ONE, the
	## carry reaches POS_ONE each substep, so tick 1 ends with the grain at
	## (1,3) and tick 2 at (1,6), carry 0 both times (30 cells per second over
	## TICK_HZ 10). Its straight-down f is never 0, so the diagonal phase never
	## takes it. The air pushed back on each landing stays in the column: air
	## total 8 * 3 cells. Break: use two substeps, or let the carry keep the
	## remainder of the increment.
	var p := H.make_props()
	var w := CellWorld.new(3, 8)
	H.fill_air(w, p)
	w.add_with_energy(w.idx(1, 0), H.SAND, ONE, POWDER, E_SAND_293)
	var s := H.all_active(w)
	var pp := _run(w, p, s, 0)
	var first := _grain_at(w, 1, 3) and _powder_portions(w) == 1 and _all_carries_zero(w)
	var after_first := _column(w, 1)
	pp.run(w, p, s, 1)
	var second := _grain_at(w, 1, 6) and _powder_portions(w) == 1 and _all_carries_zero(w)
	var ok := first and second and H.total_amount(w, H.AIR) == 24 * ONE
	var msg := "expected the grain at (1,3) after tick 1 and (1,6) after tick 2, one portion, carries 0, air 24 ONE; got %s then %s, carries %s, air %d" % [
		after_first, _column(w, 1), _carries(w), H.total_amount(w, H.AIR)]
	return H.result("powder_single_grain_three_cells", ok, msg)


static func _sinking_world() -> CellWorld:
	## A 1x11 shaft: sand at (0,0) over ten full cells of ash, rows 1 to 10.
	var w := CellWorld.new(1, 11)
	_sand(w, 0, 0)
	for y in range(1, 11):
		_ash(w, 0, y)
	return w


static func _test_sinking_pacing() -> Dictionary:
	## Sand over a ten-tall column of ash: d_dst = (ONE * 524_288) >> 20 =
	## 524_288 below rho 2_621_440, so f = mul_div(2_097_152, ONE, 2_621_440) =
	## 838_860 and the increment is (838_860 << 16) >> 20 = 52_428 per substep.
	## The carry: tick 1: 52_428; 104_856 >= 65_536 moves, 39_320; 91_748
	## moves, 26_212: two cells, carry 26_212. Tick 2: 78_640 moves, 13_104;
	## 65_532 is short by 4; 117_960 moves, 52_424: two cells. Tick 3: 104_852,
	## 91_744, 78_636 all move: three cells, carry 13_100. Seven cells in three
	## ticks; the ash swapped up each time keeps its total. The brief's figures
	## for this test were at the FRAC scale (838_860 per substep); the carry is
	## POS_ONE scale per the world and the brief's own rule. Break: skip the
	## >> FRAC_SHIFT, or reset a short carry at the substep's end.
	var p := H.make_props()
	var w := _sinking_world()
	var s := H.all_active(w)
	var f := FixedMath.mul_div(2_621_440 - 524_288, ONE, 2_621_440)
	var pp := _run(w, p, s, 0)
	var t1 := _grain_at(w, 0, 2) and w.fall_carry[w.idx(0, 2)] == 26_212
	var after1 := "%s carry %d" % [_column(w, 0), w.fall_carry[w.idx(0, 2)]]
	pp.run(w, p, s, 1)
	var t2 := _grain_at(w, 0, 4) and w.fall_carry[w.idx(0, 4)] == 52_424
	var after2 := "%s carry %d" % [_column(w, 0), w.fall_carry[w.idx(0, 4)]]
	pp.run(w, p, s, 2)
	var t3 := _grain_at(w, 0, 7) and w.fall_carry[w.idx(0, 7)] == 13_100
	var ok := (f == F_SAND_ASH and ((F_SAND_ASH * POS) >> FixedMath.FRAC_SHIFT) == INC_SAND_ASH
		and t1 and t2 and t3 and H.total_amount(w, H.ASH) == 10 * ONE and H.total_amount(w, H.SAND) == ONE)
	var msg := ("expected f 838860, increment 52428, the sand at row 2 (carry 26212), row 4 (52424), row 7 (13100) "
		+ "after ticks 1 to 3, ash 10 ONE; got f %d, %s, then %s, then %s carry %d, ash %d") % [
			f, after1, after2, _powder_cells(w), w.fall_carry[w.idx(0, 7)], H.total_amount(w, H.ASH)]
	return H.result("powder_sinking_pacing", ok, msg)


static func _peak_world(grain_x: int) -> CellWorld:
	## A 9x4 world: a wall floor on row 3, a one-cell wall peak at (grain_x, 2)
	## and the grain on it at (grain_x, 1); both diagonals (grain_x +- 1, 2) free.
	var w := CellWorld.new(9, 4)
	for x in range(9):
		_wall(w, x, 3)
	_wall(w, grain_x, 2)
	_sand(w, grain_x, 1)
	return w


static func _test_diagonal_parity() -> Dictionary:
	## The diagonal side is the pair parity, not a draw. Global substep g =
	## tick_index * 3 + k; at parity 0 the pairs are (0,1), (2,3), (4,5), (6,7),
	## at parity 1 (1,2), (3,4), (5,6), (7,8). A grain on a one-cell peak is
	## blocked straight down (f 0), so in the pair phase f = ONE into the
	## partner column's free cell one row down: at tick 0 (g 0, parity 0) column
	## 4 rolls right to (5,2) and column 5 rolls left to (4,2); at tick 1 (g 3,
	## parity 1) column 4 rolls left to (3,2) and column 5 right to (6,2). The
	## later substeps of each tick find the floor and the walls and move
	## nothing. Break: pair by the wrong parity, or roll both sides.
	var p := H.make_props()
	var a := _peak_world(4)
	_run(a, p, H.all_active(a), 0)
	var b := _peak_world(5)
	_run(b, p, H.all_active(b), 0)
	var c := _peak_world(4)
	_run(c, p, H.all_active(c), 1)
	var d := _peak_world(5)
	_run(d, p, H.all_active(d), 1)
	var ok := (_grain_at(a, 5, 2) and _powder_portions(a) == 1 and _grain_at(b, 4, 2) and _powder_portions(b) == 1
		and _grain_at(c, 3, 2) and _powder_portions(c) == 1 and _grain_at(d, 6, 2) and _powder_portions(d) == 1)
	var msg := "expected (5,2), (4,2) at parity 0 and (3,2), (6,2) at parity 1; got %s, %s, %s, %s" % [
		_powder_cells(a), _powder_cells(b), _powder_cells(c), _powder_cells(d)]
	return H.result("powder_diagonal_parity", ok, msg)


static func _edge_world() -> CellWorld:
	## A 2x6 world: a wall at (0,1), the grain on it at (0,0), column 1 open.
	var w := CellWorld.new(2, 6)
	_wall(w, 0, 1)
	_sand(w, 0, 0)
	return w


static func _test_edge_column_unpaired() -> Dictionary:
	## At parity 1 the pairs start at column 1, so in a two-wide world no pair
	## exists and column 0 is unpaired: the grain stays put for that substep
	## with nothing added to its carry (0, kept: (1,1) is an exit). From tick 1
	## (g 3, 4, 5: parities 1, 0, 1) it waits, rolls to (1,1) at g 4 and falls
	## to (1,2) at g 5. From tick 0 (g 0, 1, 2) it rolls at once and falls
	## twice to (1,3). Break: pair an edge column with itself or with the
	## off-grid column.
	var p := H.make_props()
	var waited := _edge_world()
	_run(waited, p, H.all_active(waited), 1)
	var rolled := _edge_world()
	_run(rolled, p, H.all_active(rolled), 0)
	var ok := (_grain_at(waited, 1, 2) and _powder_portions(waited) == 1 and _all_carries_zero(waited)
		and _grain_at(rolled, 1, 3) and _powder_portions(rolled) == 1)
	var msg := "expected (1,2) from tick 1 (one substep unpaired) and (1,3) from tick 0; got %s carries %s, and %s" % [
		_powder_cells(waited), _carries(waited), _powder_cells(rolled)]
	return H.result("powder_edge_column_unpaired", ok, msg)


static func _test_gas_back_quanta() -> Dictionary:
	## A full grain at ambient (sand, 2_400_251) entering a cell of air ONE at
	## ambient (1378, thermal mass 301) with room ONE: c_before = max(ONE,
	## R_MIN_Q) = ONE, c_after = max(0, 52_428) = 52_428, frac = ONE -
	## mul_div(52_428, ONE, ONE) = 996_148; the air moved back is (ONE *
	## 996_148) >> 20 = 996_148 and 52_428 stays in the pore (R1). Energy
	## follows by the fine thermal mass (R2, 2^30): the moved air's is
	## (996_148 * 1258 * 251_658) >> 30 = 293_707 of the cell's 309_165, its
	## share mul_div(1378, 293_707, 309_165) = 1309, leaving 69 in the air
	## cell; the sand (fine 536_870_400) then leaves a cell of fine thermal
	## mass 536_870_400 + 293_707 = 537_164_107 holding 2_401_560 with
	## mul_div(2_401_560, 536_870_400, 537_164_107) = 2_400_246, so the entered
	## cell holds 69 + 2_400_246 = 2_400_315 and the vacated cell 1314, the
	## total 2_401_629 kept. Break: push back taken / room (all the air), or
	## carry energy by amount instead of thermal mass.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var target := w.idx(1, 3)
	var src := w.idx(1, 2)
	w.add_portion(target, H.AIR, ONE, GAS)
	w.energy[target] = E_AIR_293
	_sand(w, 1, 2)
	w.energy[src] = E_SAND_293
	var frac := ONE - FixedMath.mul_div(52_428, ONE, 1_048_576)
	_run(w, p, H.all_active(w))
	var ok := (frac == 996_148 and ((ONE * frac) >> FixedMath.FRAC_SHIFT) == 996_148
		and w.powder_amount(target) == ONE and H.gas_of(w, 1, 3, H.AIR) == 52_428
		and H.gas_of(w, 1, 2, H.AIR) == 996_148 and w.powder_amount(src) == 0
		and w.energy[target] == 2_400_315 and w.energy[src] == 1314
		and H.total_energy(w) == 2_401_629 and H.total_amount(w, H.AIR) == ONE)
	var msg := ("expected frac 996148, target sand ONE air 52428 energy 2400315, source air 996148 energy 1314, "
		+ "total 2401629; got frac %d, target sand %d air %d energy %d, source air %d sand %d energy %d, total %d") % [
			frac, w.powder_amount(target), H.gas_of(w, 1, 3, H.AIR), w.energy[target],
			H.gas_of(w, 1, 2, H.AIR), w.powder_amount(src), w.energy[src], H.total_energy(w)]
	return H.result("powder_gas_back_quanta", ok, msg)


static func _test_conserves_quanta() -> Dictionary:
	## T2 ledger: a 12x12 pour of 40 full sand grains over 60 ticks, with
	## piles on the floor, the peak and the ledge, swaps, push-backs and
	## hand-offs into the pool. Sand in the world plus the amount of every
	## hand-off request equals the 40 ONE painted; the energy in the world plus
	## the energy of every request equals the energy before the first tick
	## plus the energy painted. Both branches are exercised: some sand handed
	## off and some still in the world. Break: drop a remainder anywhere, or
	## hand off a portion without its energy share.
	var pp := PowderPass.new()
	var r := _pour_scenario(12, 12, 60, 40, false, pp, false)
	var w: CellWorld = r["world"]
	var sand_world := H.total_amount(w, H.SAND)
	var sand_handed: int = r["handed_amount"][H.SAND]
	var e_after := H.total_energy(w) + int(r["handed_energy"])
	var e_before: int = r["initial_energy"] + r["painted_energy"]
	var painted: int = r["painted_amount"][H.SAND]
	var ok := (sand_world + sand_handed == 40 * ONE and sand_handed > 0 and sand_world > 0
		and e_after == e_before and painted == 40 * ONE)
	var msg := "expected sand %d in the world + handed off == %d and energy %d == %d; got %d + %d, %d" % [
		sand_world, 40 * ONE, e_after, e_before, sand_world, sand_handed, e_after]
	return H.result("powder_conserves_quanta", ok, msg)


static func _test_unit_order_independent() -> Dictionary:
	## S1: columns and pairs share no writes, so the units may run in any
	## order. A 24x16 mixed pour over 20 ticks with the tracker sleeping, run
	## twice from equal worlds, with reverse_units false and true, gives equal
	## state hashes, equal (canonically ordered) request lists on the last
	## tick, and a hash that differs from the empty world. Break: let a unit
	## read or write a neighbouring column, or leave the requests in append
	## order.
	var forward := PowderPass.new()
	var a := _pour_scenario(24, 16, 20, 20, true, forward, true)
	var backward := PowderPass.new()
	backward.reverse_units = true
	var b := _pour_scenario(24, 16, 20, 20, true, backward, true)
	var wa: CellWorld = a["world"]
	var wb: CellWorld = b["world"]
	var ha := wa.state_hash()
	var hb := wb.state_hash()
	var moved := H.total_amount(wa, H.SAND) + H.total_amount(wa, H.ASH) < 20 * ONE or _powder_portions(wa) > 1
	var same_requests: bool = a["last_requests"] == b["last_requests"]
	var same_energy: bool = a["handed_energy"] == b["handed_energy"]
	var ok := (ha == hb and ha != CellWorld.new(24, 16).state_hash() and backward.reverse_units
		and same_requests and same_energy and moved)
	var msg := "expected equal hashes with reverse_units false and true and equal request lists; got %d and %d, requests %s and %s" % [
		ha, hb, str(a["last_requests"]), str(b["last_requests"])]
	return H.result("powder_unit_order_independent", ok, msg)


static func _canonical_world() -> CellWorld:
	## A 4x4 world: water ONE at (1,3) and (2,3); gravel then sand in (1,2),
	## sand in (2,2); energies at ambient. Both powders are denser than the
	## water, so both sink (rulings R55 and R63; the fixture held ash for
	## the gravel until R55, under which ash stays on water).
	var w := CellWorld.new(4, 4)
	w.add_portion(w.idx(1, 3), H.WATER, ONE, LIQUID)
	w.add_portion(w.idx(2, 3), H.WATER, ONE, LIQUID)
	w.add_portion(w.idx(1, 2), H.GRAVEL, ONE, POWDER)
	_sand(w, 1, 2)
	_sand(w, 2, 2)
	w.reset_energy_ambient(H.make_props())
	return w


static func _test_spawn_requests_canonical() -> Dictionary:
	## Hand-offs from two columns into the pool: cell 13 (1,3) takes the
	## gravel (slot 0) and the sand (slot 1) of (1,2), cell 14 takes the sand
	## of (2,2); the gravel, first in slot order, hands off at g 0 and the
	## sand of the same cell at g 1. The list is sorted by (cell, substance,
	## kind, amount, energy), here [(13, sand 2), (13, gravel 7), (14, sand
	## 2)] whether the columns ran forward (appending 13 gravel, 14 sand, 13
	## sand) or in reverse, with the same energies. Break: skip the sort, or
	## sort by cell only.
	var p := H.make_props()
	var a := _canonical_world()
	_run(a, p, H.all_active(a))
	var b := _canonical_world()
	var pp := PowderPass.new()
	pp.reverse_units = true
	pp.run(b, p, H.all_active(b), 0)
	var ok := a.spawn_requests.size() == 3 and b.spawn_requests.size() == 3
	if ok:
		var keys: Array = []
		for r in a.spawn_requests:
			keys.append([r["cell"], r["substance"], r["kind"], r["amount"]])
		ok = (keys == [[13, H.SAND, CellWorld.KIND_SEDIMENT, ONE], [13, H.GRAVEL, CellWorld.KIND_SEDIMENT, ONE],
			[14, H.SAND, CellWorld.KIND_SEDIMENT, ONE]] and a.spawn_requests == b.spawn_requests)
	var msg := "expected [(13 2 ONE), (13 7 ONE), (14 2 ONE)] in both orders; got %s forward and %s reversed" % [
		_requests(a), _requests(b)]
	return H.result("powder_spawn_requests_canonical", ok, msg)


static func _test_rest_carry_zero() -> Dictionary:
	## Rest means no exit in any direction. A grain at rest carries nothing:
	## sand at (1,1) of a 3x3 world over a wall row has f 0 straight down and
	## toward both diagonals, so a carry of 1234 planted before the tick is 0
	## at the end of its first substep (and the tick), the grain unmoved and
	## settled. A grain with a positive f and a short carry keeps it: the sand
	## over ash of powder_sinking_pacing ends tick 1 with 26_212. The three
	## directions count whatever the parity: sand at (1,1) of a 3x5 world over
	## walls at (1,2) and (0,2) with (2,2) free, carry 1234 planted: at g 0
	## (parity 0) its partner is the walled side and nothing is added, but
	## (2,2) is an exit so the carry survives; at g 1 (pairs (1,2)) 1234 +
	## POS_ONE rolls it to (2,2) with remainder 1234; at g 2 it falls to (2,3)
	## with 1234 still carried over the free (2,4). Break: zero the carry
	## whenever no move happened, or test only this substep's partner.
	var p := H.make_props()
	var w := CellWorld.new(3, 3)
	for x in range(3):
		_wall(w, x, 2)
	_sand(w, 1, 1)
	var c := w.idx(1, 1)
	w.fall_carry[c] = 1234
	_run(w, p, H.all_active(w))
	var rested := w.fall_carry[c] == 0 and _grain_at(w, 1, 1) and w.settled[c] == 1
	var w2 := _sinking_world()
	_run(w2, p, H.all_active(w2))
	var kept := _grain_at(w2, 0, 2) and w2.fall_carry[w2.idx(0, 2)] == 26_212
	var w3 := CellWorld.new(3, 5)
	_wall(w3, 0, 2)
	_wall(w3, 1, 2)
	_sand(w3, 1, 1)
	w3.fall_carry[w3.idx(1, 1)] = 1234
	_run(w3, p, H.all_active(w3), 0)
	var kept_unpaired := _grain_at(w3, 2, 3) and w3.fall_carry[w3.idx(2, 3)] == 1234 and _powder_portions(w3) == 1
	var msg := "expected carry 0 for the blocked grain (settled), 26212 for the sinking one at row 2, and the grain with an unpaired exit at (2,3) with 1234; got %d settled %d, %s carry %d, and %s carry %d" % [
		w.fall_carry[c], w.settled[c], _powder_cells(w2), w2.fall_carry[w2.idx(0, 2)], _powder_cells(w3),
		w3.fall_carry[w3.idx(2, 3)]]
	return H.result("powder_rest_carry_zero", rested and kept and kept_unpaired, msg)


static func _test_sediment_handoff_energy() -> Dictionary:
	## A source cell of sand ONE and air ONE (gas) at ambient: coarse thermal
	## mass 524_287 + 301 = 524_588, energy e_ambient = (524_588 * 293) >> 6 =
	## 2_401_629. The sand hands off over water with the R2 share by the fine
	## thermal mass (2^30): the sand's 536_870_400 of the cell's 536_870_400 +
	## 309_165 = 537_179_565, mul_div(2_401_629, 536_870_400, 537_179_565) =
	## 2_400_246 in the request, and the source keeps 1383 for its air; the
	## amounts leave the air where it is. Break: put the whole cell energy in
	## the request, or forget to subtract it.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var src := w.idx(1, 2)
	var target := w.idx(1, 3)
	w.add_portion(target, H.WATER, ONE, LIQUID)
	_sand(w, 1, 2)
	w.add_portion(src, H.AIR, ONE, GAS)
	w.reset_energy_ambient(p)
	var e0 := w.energy[src]
	_run(w, p, H.all_active(w))
	var ok := e0 == 2_401_629 and w.spawn_requests.size() == 1
	if ok:
		var r: Dictionary = w.spawn_requests[0]
		ok = (int(r["energy"]) == 2_400_246 and int(r["amount"]) == ONE and int(r["cell"]) == target
			and int(r["substance"]) == H.SAND and w.energy[src] == 1383
			and w.energy[src] + int(r["energy"]) == e0 and H.gas_of(w, 1, 2, H.AIR) == ONE and w.count[src] == 1)
	var msg := "expected source 2401629 before, request energy 2400246, source 1383 after with its air; got %d before, %s, source %d after, air %d" % [
		e0, _requests(w), w.energy[src], H.gas_of(w, 1, 2, H.AIR)]
	return H.result("powder_sediment_handoff_energy", ok, msg)


static func _test_one_cell_per_substep() -> Dictionary:
	## A portion's carry grows once per substep, so it moves at most one cell
	## per substep and three per tick. A 6x6 staircase: walls at (0,2), (1,3),
	## (2,4), (3,5); the grain at (0,0). g 0: it falls to (0,1) (f ONE below)
	## and, fed by that fall, does not roll although (1,2) is free and column
	## 0 is paired; g 1 (parity 1): column 0 is unpaired, it waits (its carry
	## 0 kept, (1,2) being an exit); g 2 (parity 0): it rolls to (1,2). Tick 0:
	## two cells. g 3 (pairs (1,2)): it rolls to (2,3); g 4 (pairs (2,3)): to
	## (3,4); g 5 (pairs (3,4)): to (4,5), the bottom row. Tick 1: exactly
	## three cells, one per substep. A second increment per substep would put
	## it at (3,4) after tick 0, four cells. Break: add the diagonal
	## increment to a cell the vertical phase fed.
	var p := H.make_props()
	var w := CellWorld.new(6, 6)
	_wall(w, 0, 2)
	_wall(w, 1, 3)
	_wall(w, 2, 4)
	_wall(w, 3, 5)
	_sand(w, 0, 0)
	var s := H.all_active(w)
	var pp := _run(w, p, s, 0)
	var first := _grain_at(w, 1, 2) and _powder_portions(w) == 1
	var after_first := _powder_cells(w)
	pp.run(w, p, s, 1)
	var second := _grain_at(w, 4, 5) and _powder_portions(w) == 1 and _all_carries_zero(w)
	var msg := "expected the grain at (1,2) after tick 0 and at (4,5) after tick 1 (three cells, one per substep); got %s then %s" % [
		after_first, _powder_cells(w)]
	return H.result("powder_one_cell_per_substep", first and second, msg)


static func _test_slow_diagonal_accumulates() -> Dictionary:
	## A grain whose only exit is a slow diagonal moves instead of stalling:
	## sand at (1,1) of a 3x6 world over a wall, walls filling columns 0 and 1
	## from row 2 down, ash ONE in (2,2) to (2,5). Toward (2,2) f = 838_860
	## (increment 52_428), a target only at parity 1 (pairs (1,2)). g 0: no
	## partner exit, the carry stays 0; g 1: 52_428; g 2: parity 0 pairs it
	## with the walled side, nothing is added and the rest rule keeps the
	## carry because (2,2) is an exit; tick 0 ends with 52_428. g 3 (tick 1,
	## substep 0): 104_856 >= POS_ONE, the swap: sand to (2,2) with 39_320,
	## ash up to (1,1); then straight down through the ash: g 4: 91_748,
	## swap to (2,3) with 26_212; g 5: 78_640, swap to (2,4) with 13_104. Tick
	## 1 ends with the sand at (2,4) carrying 13_104 over the ash at (2,5),
	## ash at (1,1), (2,2), (2,3) and (2,5): the first move at tick 1,
	## substep 0 shows in the two falls that follow it. Break: reset the
	## carry when this substep's partner side is blocked (the grain never
	## moves).
	var p := H.make_props()
	var w := CellWorld.new(3, 6)
	for y in range(2, 6):
		_wall(w, 0, y)
		_wall(w, 1, y)
		_ash(w, 2, y)
	_sand(w, 1, 1)
	var s := H.all_active(w)
	var pp := _run(w, p, s, 0)
	var waited := _grain_at(w, 1, 1) and w.fall_carry[w.idx(1, 1)] == 52_428
	var after_first := "%s carry %d" % [_powder_cells(w), w.fall_carry[w.idx(1, 1)]]
	pp.run(w, p, s, 1)
	var moved := (_grain_at(w, 2, 4) and w.fall_carry[w.idx(2, 4)] == 13_104 and _grain_at(w, 1, 1, H.ASH)
		and _grain_at(w, 2, 2, H.ASH) and _grain_at(w, 2, 3, H.ASH) and _grain_at(w, 2, 5, H.ASH)
		and H.total_amount(w, H.ASH) == 4 * ONE and H.total_amount(w, H.SAND) == ONE)
	var msg := "expected the sand waiting at (1,1) with carry 52428 after tick 0, then at (2,4) with carry 13104 and ash at (1,1), (2,2), (2,3), (2,5); got %s then %s carry %d" % [
		after_first, _powder_cells(w), w.fall_carry[w.idx(2, 4)]]
	return H.result("powder_slow_diagonal_accumulates", waited and moved, msg)


static func _test_mixed_cell_one_increment() -> Dictionary:
	## A cell's carry grows once per substep, fed by its first powder portion
	## in slot order with a positive factor; cell-mates wait. Sand ONE (slot
	## 0) and gravel ONE (slot 1) share (0,0) of a 1x8 shaft over ash ONE in
	## rows 1 to 7. Sand over ash: f 838_860, increment 52_428; gravel over
	## ash: f = mul_div(2_306_867 - 524_288, ONE, 2_306_867) = floor(810_263.9)
	## = 810_263, increment 810_263 >> 4 = 50_641. g 0: the sand feeds
	## 52_428 and the gravel waits (a second increment would give 103_069 and
	## move the gravel first); g 1: 104_856, the sand swaps to row 1 (39_320)
	## and the ash comes up behind the gravel; g 2: the sand to row 2
	## (26_212); the gravel, now the cell's first portion and over ash, feeds
	## 50_641. Tick 0: row 0 gravel + ash with carry 50_641, row 2 sand with
	## 26_212. g 3: the sand to row 3 (13_104); the gravel at 101_282 swaps to
	## row 1 (35_746), the ash up, merging into ash 2 ONE at row 0; g 4: the
	## sand short at 65_532; the gravel at 86_387 swaps to row 2 (20_851)
	## under which the sand sits, no exit, so the rest rule drops it to 0;
	## g 5: the sand at 117_960 to row 4 (52_424); the gravel over the ash it
	## left feeds 50_641. Tick 1: ash 2 ONE at row 0, ash at 1, gravel at 2
	## with 50_641, ash at 3, sand at 4 with 52_424, ash at 5 to 7. Break:
	## feed every portion of a cell, or feed the last instead of the first.
	var p := H.make_props()
	var w := CellWorld.new(1, 8)
	_sand(w, 0, 0)
	w.add_portion(w.idx(0, 0), H.GRAVEL, ONE, POWDER)
	for y in range(1, 8):
		_ash(w, 0, y)
	var s := H.all_active(w)
	var f := FixedMath.mul_div(2_306_867 - 524_288, ONE, 2_306_867)
	var pp := _run(w, p, s, 0)
	var top := w.idx(0, 0)
	var first := (w.count[top] == 2 and w.find_portion(top, H.GRAVEL, POWDER) == 0
		and w.find_portion(top, H.ASH, POWDER) == 1 and w.powder_amount(top) == 2 * ONE
		and w.fall_carry[top] == 50_641 and _grain_at(w, 0, 1, H.ASH) and _grain_at(w, 0, 2)
		and w.fall_carry[w.idx(0, 2)] == 26_212)
	var after_first := "%s carries %s" % [_powder_cells(w), _carries(w)]
	pp.run(w, p, s, 1)
	var second := (w.count[top] == 1 and w.find_portion(top, H.ASH, POWDER) == 0
		and w.powder_amount(top) == 2 * ONE and w.fall_carry[top] == 0 and _grain_at(w, 0, 1, H.ASH)
		and _grain_at(w, 0, 2, H.GRAVEL) and w.fall_carry[w.idx(0, 2)] == 50_641 and _grain_at(w, 0, 3, H.ASH)
		and _grain_at(w, 0, 4) and w.fall_carry[w.idx(0, 4)] == 52_424 and _grain_at(w, 0, 5, H.ASH)
		and H.total_amount(w, H.ASH) == 7 * ONE and H.total_amount(w, H.GRAVEL) == ONE
		and H.total_amount(w, H.SAND) == ONE)
	var ok := f == 810_263 and ((f * POS) >> FixedMath.FRAC_SHIFT) == 50_641 and first and second
	var msg := ("expected gravel f 810263 (increment 50641); after tick 0 gravel + ash at row 0 with carry 50641 "
		+ "and sand at row 2 with 26212; after tick 1 ash 2 ONE at row 0, gravel at row 2 with 50641, sand at row 4 "
		+ "with 52424; got f %d, %s, then %s carries %s") % [f, after_first, _powder_cells(w), _carries(w)]
	return H.result("powder_mixed_cell_one_increment", ok, msg)


static func _test_swapped_up_waits_a_tick() -> Dictionary:
	## Slots added during a phase wait for the next phase, and a fed cell is
	## skipped by the diagonal phase: 3x3, sand at (1,1) over ash at (1,2),
	## ash at (0,2), (2,2) open. g 0: the sand feeds 52_428; g 1: 104_856, the
	## swap puts the ash into (1,1) behind the sand's slot, so it is not
	## stepped in that vertical phase, and (1,1) is fed, so the diagonal phase
	## (pairs (1,2), (2,2) free) skips it; the sand's remainder 39_320 drops
	## on the bottom row; g 2 (pairs (0,1)): its partner (0,2) is full ash.
	## Tick 0 ends with the ash still at (1,1), the sand at (1,2) and (2,2)
	## empty, every carry 0. g 3 (pairs (1,2)): the ash rolls to (2,2). Break:
	## step a slot added during the phase, or let the diagonal phase feed a
	## fed cell.
	var p := H.make_props()
	var w := CellWorld.new(3, 3)
	_sand(w, 1, 1)
	_ash(w, 1, 2)
	_ash(w, 0, 2)
	var s := H.all_active(w)
	var pp := _run(w, p, s, 0)
	var waited := (_grain_at(w, 1, 1, H.ASH) and _grain_at(w, 1, 2) and w.count[w.idx(2, 2)] == 0
		and _all_carries_zero(w))
	var after_first := _powder_cells(w)
	pp.run(w, p, s, 1)
	var fell := (w.count[w.idx(1, 1)] == 0 and _grain_at(w, 2, 2, H.ASH) and _grain_at(w, 1, 2)
		and _grain_at(w, 0, 2, H.ASH) and H.total_amount(w, H.ASH) == 2 * ONE
		and H.total_amount(w, H.SAND) == ONE)
	var msg := "expected the ash swapped up to (1,1) to stay there through tick 0 (sand at (1,2), (2,2) empty) and to roll to (2,2) in tick 1; got %s then %s" % [
		after_first, _powder_cells(w)]
	return H.result("powder_swapped_up_waits_a_tick", waited and fell, msg)


static func _test_right_edge_unpaired() -> Dictionary:
	## The last column is unpaired at the parity whose pairs stop short of
	## it: in a 3x6 world the pairs are (0,1) at parity 0 and (1,2) at parity
	## 1. Sand at (2,0) over a wall at (2,1) with column 1 open: from tick 0
	## (g 0 even) it stays that substep with carry 0 (kept, (1,1) being an
	## exit), rolls left to (1,1) at g 1 and falls to (1,2) at g 2; from tick
	## 1 (g 3 odd) it rolls at once, then falls twice to (1,3). Break: pair
	## the last column with the off-grid column, or roll on the wrong parity.
	var p := H.make_props()
	var waited := CellWorld.new(3, 6)
	_wall(waited, 2, 1)
	_sand(waited, 2, 0)
	_run(waited, p, H.all_active(waited), 0)
	var rolled := CellWorld.new(3, 6)
	_wall(rolled, 2, 1)
	_sand(rolled, 2, 0)
	_run(rolled, p, H.all_active(rolled), 1)
	var ok := (_grain_at(waited, 1, 2) and _powder_portions(waited) == 1 and _all_carries_zero(waited)
		and _grain_at(rolled, 1, 3) and _powder_portions(rolled) == 1)
	var msg := "expected (1,2) from tick 0 (one substep unpaired) and (1,3) from tick 1; got %s carries %s, and %s" % [
		_powder_cells(waited), _carries(waited), _powder_cells(rolled)]
	return H.result("powder_right_edge_unpaired", ok, msg)


static func _test_sleeping_exact() -> Dictionary:
	## P5: a chunk asleep gives the same state as a chunk visited. The 24x16
	## mixed pour over 30 ticks with the tracker sleeping (begin_tick each
	## tick, the pass marking every move and every carry change) hashes equal
	## to the same pour with every chunk marked all each tick. Vacuity guard
	## in the tick suite's form (the final review of 2026-11-01): the
	## sleeping run had a tick where the hash changed while fewer than all
	## chunks were active, so the comparison covers ticks where sleeping and
	## change overlap; and some chunk is asleep at the end. Break: stop
	## marking a cell whose carry changed without a move (a slow sink stalls
	## when its chunk sleeps).
	var a := _pour_scenario(24, 16, 30, 20, true, PowderPass.new(), true)
	var b := _pour_scenario(24, 16, 30, 20, true, PowderPass.new(), false)
	var wa: CellWorld = a["world"]
	var wb: CellWorld = b["world"]
	var sa: ChunkSleep = a["sleep"]
	var asleep := sa.active_count() < sa.chunk_count
	var guard: bool = a["guard"]
	var same_energy: bool = a["handed_energy"] == b["handed_energy"]
	var ok := wa.state_hash() == wb.state_hash() and asleep and guard and same_energy
	var msg := ("expected equal hashes sleeping and awake, the sleeping run partly asleep while changing and some "
		+ "chunk asleep at the end; got %d and %d, guard %s, active %d of %d") % [
		wa.state_hash(), wb.state_hash(), str(guard), sa.active_count(), sa.chunk_count]
	return H.result("powder_sleeping_exact", ok, msg)


static func _test_slow_sink_stays_awake() -> Dictionary:
	## P5 for a sink slower than one move per tick: the carry is state, so a
	## cell whose carry changed without a move is marked and its chunk stays
	## active. Sand at (1,6) over a gravel row in a 24x8 world (chunks 0, 1,
	## 2 side by side) with the tracker running begin_tick each tick: the
	## carry grows 23_592 per tick (see powder_slow_sink), chunk 0 is active
	## at ticks 1 and 2 although nothing moved while chunk 2, no neighbour of
	## it, sleeps from tick 1, and the swap happens at tick 2's last substep
	## (the remainder 5240 dropped on the bottom row). Break: mark only moves
	## (chunk 0 sleeps after tick 0 and the sand never sinks).
	var p := H.make_props()
	var w := CellWorld.new(24, 8)
	for x in range(8):
		w.add_portion(w.idx(x, 7), H.GRAVEL, ONE, POWDER)
	_sand(w, 1, 6)
	var s := ChunkSleep.new(24, 8)
	var pp := PowderPass.new()
	s.begin_tick()
	pp.run(w, p, s, 0)
	s.begin_tick()
	var awake1 := s.active[0] == 1 and s.active[2] == 0 and _grain_at(w, 1, 6)
	pp.run(w, p, s, 1)
	s.begin_tick()
	var awake2 := s.active[0] == 1 and s.active[2] == 0 and _grain_at(w, 1, 6)
	pp.run(w, p, s, 2)
	var swapped := _grain_at(w, 1, 7) and _grain_at(w, 1, 6, H.GRAVEL) and w.fall_carry[w.idx(1, 7)] == 0
	var msg := "expected chunk 0 awake and chunk 2 asleep at ticks 1 and 2 with the sand waiting, then the swap with carry 0; got %s / %s, cells %s, carry %d" % [
		awake1, awake2, _powder_cells(w), w.fall_carry[w.idx(1, 7)]]
	return H.result("powder_slow_sink_stays_awake", awake1 and awake2 and swapped, msg)


static func _test_piles() -> Dictionary:
	## A column of three (sand at (1,1), (1,2), (1,3) of a 4x4 world) becomes
	## a row of three by the parity rule, one cell per portion per substep,
	## within one tick (the float suite's pinned outcome; the diagonal phase
	## as amended 2026-11-02): at g 0 (pairs (0,1), (2,3)) the grain at
	## (1,2), blocked by the sand below, rolls left to (0,3); the grain at
	## (1,1), found blocked by the vertical phase and now with room below,
	## steps down to (1,2) in the same phase (passed over until the next
	## vertical phase before the amendment, so the row completed only in
	## tick 1); at g 1 (pairs (1,2)) it is blocked again and rolls right to
	## (2,3); at g 2 every grain is on the bottom row. Tick 0 ends with row 3
	## [ONE, ONE, ONE, 0], (1,1) and (1,2) empty and every carry 0 (whole
	## portions at f ONE); tick 1 moves nothing and settles the three. Sand
	## total 3 ONE. Break: pass over the grain whose support rolled away (it
	## waits for the vertical phase of g 1 and the row completes only in
	## tick 1), or roll to a fixed side (the second roll finds (0,3) full
	## and (2,3) stays empty).
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	_sand(w, 1, 3)
	_sand(w, 1, 2)
	_sand(w, 1, 1)
	var s := H.all_active(w)
	var pp := _run(w, p, s, 0)
	var first := (_grain_at(w, 0, 3) and _grain_at(w, 1, 3) and _grain_at(w, 2, 3)
		and w.powder_amount(w.idx(3, 3)) == 0 and w.count[w.idx(1, 1)] == 0 and w.count[w.idx(1, 2)] == 0
		and _all_carries_zero(w))
	var after_first := _powder_cells(w)
	pp.run(w, p, s, 1)
	var second := (_grain_at(w, 0, 3) and _grain_at(w, 1, 3) and _grain_at(w, 2, 3)
		and w.powder_amount(w.idx(3, 3)) == 0 and w.count[w.idx(1, 1)] == 0 and w.count[w.idx(1, 2)] == 0
		and w.settled[w.idx(0, 3)] == 1 and w.settled[w.idx(1, 3)] == 1 and w.settled[w.idx(2, 3)] == 1
		and H.total_amount(w, H.SAND) == 3 * ONE)
	var msg := "expected row 3 [ONE, ONE, ONE, 0] with (1,1), (1,2) empty and carries 0 after tick 0, unchanged and settled after tick 1; got %s then %s, settled %d %d %d" % [
		after_first, _powder_cells(w), w.settled[w.idx(0, 3)], w.settled[w.idx(1, 3)], w.settled[w.idx(2, 3)]]
	return H.result("powder_piles", first and second, msg)


static func _landed_block_world() -> CellWorld:
	## A 9x12 world: a wall floor on row 11 and a 3x8 block of full sand at
	## x 3 to 5, rows 0 to 7, over the three open rows 8 to 10.
	var w := CellWorld.new(9, 12)
	for x in range(9):
		_wall(w, x, 11)
	for x in range(3, 6):
		for y in range(8):
			_sand(w, x, y)
	return w


static func _test_landed_column_stays_packed() -> Dictionary:
	## The diagonal phase, amended 2026-11-02: a cell the vertical phase found
	## blocked takes its straight-down step in the diagonal phase when a roll
	## earlier in the pair's walk has vacated the cell below it, so a packed
	## column that lands compacts instead of dilating into a lattice of
	## one-row holes (the sandbox striping of 2026-11-02). A 9x12 world, a
	## wall floor on row 11, a 3x8 block of full sand at x 3 to 5, rows 0 to
	## 7, over the three open rows 8 to 10. Tick 0 (g 0, 1, 2) is free fall:
	## every grain moves one cell per substep (f ONE, carry POS_ONE,
	## remainder 0) and the vertical phase feeds every cell, so the diagonal
	## phase skips them all; the block lands as rows 3 to 10, nothing rolled,
	## every carry 0. Tick 1 (g 3, 4, 5; parities 1, 0, 1): the vertical
	## phase finds every grain on full sand or the wall and feeds nothing;
	## each pair then walks its rows bottom up, the left column first.
	##   g 3, pairs (3,4) and (5,6): in (3,4) every target is full. In (5,6)
	##   (5,10) has walls below and across; (5,9) is blocked below and rolls
	##   to the empty (6,10); (5,8) now has room below and falls to (5,9), as
	##   (5,7) to (5,8) and so on to (5,3) into (5,4): column 5 rows 4 to 10,
	##   column 6 row 10, no hole.
	##   g 4, pairs (2,3), (4,5), (6,7): (3,9) rolls to (2,10) and (3,8) down
	##   to (3,3) each fall one: column 3 rows 4 to 10, column 2 row 10; in
	##   (4,5) every target is full (column 4 rows 3 to 10 beside column 5
	##   rows 4 to 10); (6,10) sits on the wall.
	##   g 5, pairs (3,4) and (5,6): (3,4) is full against full; (5,9)'s
	##   target (6,10) is full, (5,8) rolls to (6,9) and (5,7) down to (5,4)
	##   each fall one: column 5 rows 5 to 10, column 6 rows 9 to 10.
	## After tick 1: column 2 row 10, column 3 rows 4 to 10, column 4 rows 3
	## to 10, column 5 rows 5 to 10, column 6 rows 9 to 10; 24 ONE in all,
	## every carry 0 and no powder cell over an empty open cell (the floating
	## count 0). The pass-over rule gave instead, after tick 1, columns 2 and
	## 3 at rows 5, 7, 9, 10, columns 4 and 5 at rows 5, 7, 8, 9, 10 and
	## column 6 at rows 5 to 10: six grains over holes. S1: the same two
	## ticks with reverse_units (columns and pairs in descending order) give
	## the same powder vector and state hash, the straight-down step writing
	## only the pair's own column; the mixed pour of
	## powder_unit_order_independent never meets this branch, so this is its
	## pin. Break: pass over a portion whose cell below a roll has just
	## vacated (the lattice), roll it into the partner column instead of
	## stepping it down (column 6 gains a second grain at g 3), feed such a
	## cell twice (two cells in one substep), or let a pair read its
	## neighbour's column (the reversed run differs).
	var p := H.make_props()
	var w := _landed_block_world()
	var s := H.all_active(w)
	var pp := _run(w, p, s, 0)
	var r := _landed_block_world()
	var rs := H.all_active(r)
	var rp := PowderPass.new()
	rp.reverse_units = true
	rp.run(r, p, rs, 0)
	var landed := (_powder_vector(w) == _spans_vector(w, [3, 3, 10, 4, 3, 10, 5, 3, 10]) and _all_carries_zero(w)
		and _powder_vector(r) == _powder_vector(w))
	var after_first := _powder_cells(w)
	pp.run(w, p, s, 1)
	rp.run(r, p, rs, 1)
	var packed := (_powder_vector(w) == _spans_vector(w, [2, 10, 10, 3, 4, 10, 4, 3, 10, 5, 5, 10, 6, 9, 10])
		and _floating_grains(w) == 0 and _all_carries_zero(w) and H.total_amount(w, H.SAND) == 24 * ONE)
	var same_reversed := _powder_vector(r) == _powder_vector(w) and r.state_hash() == w.state_hash()
	var msg := ("expected the block at rows 3 to 10 of columns 3 to 5 after tick 0, then column 2 row 10, column 3 "
		+ "rows 4 to 10, column 4 rows 3 to 10, column 5 rows 5 to 10, column 6 rows 9 to 10 after tick 1 with no "
		+ "grain over an empty cell, carries 0, sand 24 ONE, and the same state with reverse_units; got %s then %s, "
		+ "floating %d, carries %s, sand %d, reversed equal %s (hash %d vs %d)") % [
			after_first, _powder_cells(w), _floating_grains(w), _carries(w), H.total_amount(w, H.SAND),
			str(same_reversed), r.state_hash(), w.state_hash()]
	return H.result("powder_landed_column_stays_packed", landed and packed and same_reversed, msg)


static func _test_swap_below_frees_grain_same_phase() -> Dictionary:
	## The amended rule's swap case: a roll that swaps lighter powder up into
	## the cell below a blocked grain lets that grain take its sinking
	## increment in the same diagonal phase. A 3x4 world with walls at (0,2),
	## (2,2), (1,3) and (0,3): sand ONE at (1,1) and (1,2), ash ONE at (2,3),
	## and (1,2)'s carry planted at 13_108 (as powder_rest_carry_zero plants
	## one), so that one sand-over-ash increment (f 838_860, inc 52_428)
	## reaches POS_ONE 65_536 exactly at the first substep that pairs (1,2).
	## g 0 (parity 0, pair (0,1)): the vertical phase finds (1,2) on the wall
	## and (1,1) on full sand and feeds nothing; (1,2)'s target (0,3) is wall;
	## the rest rule keeps 13_108, (2,3) being an exit. g 1 (parity 1, pair
	## (1,2)): (1,2) toward the ash at (2,3): 13_108 + 52_428 = 65_536, the
	## swap: sand to (2,3) with carry 0, ash up to (1,2), both fed; then
	## (1,1), unfed, now over ash: f 838_860 straight down, carry 52_428 (the
	## amended step; passed over before, carry 0), kept at rest since the
	## ash is an exit. g 2 (vertical): 104_856, the swap: sand to (1,2)
	## inheriting 39_320, ash up to (1,1); the diagonal phase skips both fed
	## cells, and the rest rule drops the 39_320 since (1,2) has no exit
	## (wall below and at (0,3), equal-density sand at (2,3)). Tick 0 ends
	## with ash at (1,1), sand at (1,2) and (2,3), every carry 0, three
	## portions, sand 2 ONE, ash ONE. The pass-over rule ended it with the
	## sand still at (1,1) carrying 52_428 over the ash at (1,2) (its swap
	## only at g 3). Break: pass over a portion with lighter powder below in
	## the diagonal phase, or reset a kept carry at g 0.
	var p := H.make_props()
	var w := CellWorld.new(3, 4)
	_wall(w, 0, 2)
	_wall(w, 2, 2)
	_wall(w, 1, 3)
	_wall(w, 0, 3)
	_sand(w, 1, 1)
	_sand(w, 1, 2)
	_ash(w, 2, 3)
	w.fall_carry[w.idx(1, 2)] = 13_108
	_run(w, p, H.all_active(w), 0)
	var ok := (_grain_at(w, 1, 1, H.ASH) and _grain_at(w, 1, 2) and _grain_at(w, 2, 3) and _all_carries_zero(w)
		and _powder_portions(w) == 3 and H.total_amount(w, H.SAND) == 2 * ONE and H.total_amount(w, H.ASH) == ONE)
	var msg := "expected ash at (1,1), sand at (1,2) and (2,3), every carry 0 after tick 0; got %s (ash slot at (1,1) %d, sand slot at (1,2) %d, sand slot at (2,3) %d), carries %s" % [
		_powder_cells(w), w.find_portion(w.idx(1, 1), H.ASH, POWDER), w.find_portion(w.idx(1, 2), H.SAND, POWDER),
		w.find_portion(w.idx(2, 3), H.SAND, POWDER), _carries(w)]
	return H.result("powder_swap_below_frees_grain_same_phase", ok, msg)


static func _test_sinks_through_lighter() -> Dictionary:
	## Sand at (1,1) over ash at (1,2) and (1,3), ash also filling the rest of
	## rows 2 and 3 but (3,2): f = 838_860, increment 52_428, so the sand
	## swaps down at substeps 1 and 2 (carries 104_856 and 91_748) and ends
	## the tick at (1,3) on the bottom row, where the rest rule drops its
	## remainder 26_212 to 0 (no exit in any direction), the ash it passed at
	## (1,2) and (1,1). The ash swapped up is blocked below by the sand and
	## diagonally by full ash, so it stays. Ash total 7 ONE, sand ONE. Break:
	## compare rho to d_dst the other way, or move the ash without the sand.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	for x in range(4):
		_ash(w, x, 3)
	for x in range(3):
		_ash(w, x, 2)
	_sand(w, 1, 1)
	_run(w, p, H.all_active(w))
	var ok := (_grain_at(w, 1, 3) and _grain_at(w, 1, 2, H.ASH) and _grain_at(w, 1, 1, H.ASH)
		and _all_carries_zero(w)
		and H.total_amount(w, H.ASH) == 7 * ONE and H.total_amount(w, H.SAND) == ONE)
	var msg := "expected sand at (1,3) and ash at (1,2), (1,1), every carry 0, ash 7 ONE; got %s, carries %s, ash %d" % [
		_powder_cells(w), _carries(w), H.total_amount(w, H.ASH)]
	return H.result("powder_sinks_through_lighter", ok, msg)


static func _test_liquid_handoff() -> Dictionary:
	## Powder entering liquid becomes a sediment spawn request with the whole
	## amount and the source's energy share, the portion removed: sand ONE at
	## 373 degrees (3_055_610, alone in its cell, so the share is everything)
	## over water ONE. The liquid stays, the sand total is 0, the source holds
	## no energy. Break: move the sand into the water cell instead.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var target := w.idx(1, 3)
	var src := w.idx(1, 2)
	w.add_portion(target, H.WATER, ONE, LIQUID)
	_sand(w, 1, 2)
	w.energy[src] = E_SAND_373
	_run(w, p, H.all_active(w))
	var ok := w.spawn_requests.size() == 1
	if ok:
		var req: Dictionary = w.spawn_requests[0]
		ok = (int(req["cell"]) == target and int(req["substance"]) == H.SAND
			and int(req["kind"]) == CellWorld.KIND_SEDIMENT and int(req["amount"]) == ONE
			and int(req["energy"]) == E_SAND_373)
	ok = (ok and H.total_amount(w, H.SAND) == 0 and w.liquid_amount(target, p) == ONE and w.energy[src] == 0
		and w.count[src] == 0)
	var msg := "expected one request {cell %d, sand, kind %d, amount ONE, energy %d}, sand total 0, liquid ONE, source energy 0; got %s, sand %d, liquid %d, source energy %d" % [
		target, CellWorld.KIND_SEDIMENT, E_SAND_373, _requests(w), H.total_amount(w, H.SAND),
		w.liquid_amount(target, p), w.energy[src]]
	return H.result("powder_liquid_handoff", ok, msg)


static func _test_blocked() -> Dictionary:
	## Body cells (iron ONE owned by a body, coverage ONE >= BODY_SOLID_Q) and
	## walls below and on both diagonals keep the grain put and settled.
	## Break: compare coverage to a different threshold, or let a wall take
	## powder.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	for x in range(3):
		w.add_portion(w.idx(x, 3), H.IRON, ONE, BODY)
	_sand(w, 1, 2)
	_run(w, p, H.all_active(w))
	var body_ok := _grain_at(w, 1, 2) and w.settled[w.idx(1, 2)] == 1 and _powder_portions(w) == 1
	var w2 := CellWorld.new(4, 4)
	for x in range(3):
		_wall(w2, x, 3)
	_sand(w2, 1, 2)
	_run(w2, p, H.all_active(w2))
	var wall_ok := _grain_at(w2, 1, 2) and w2.settled[w2.idx(1, 2)] == 1 and _powder_portions(w2) == 1
	var msg := "expected the grain kept and settled at (1,2) over a body row and over a wall row; got body %s settled %d, wall %s settled %d" % [
		_powder_cells(w), w.settled[w.idx(1, 2)], _powder_cells(w2), w2.settled[w2.idx(1, 2)]]
	return H.result("powder_blocked", body_ok and wall_ok, msg)


static func _test_edges() -> Dictionary:
	## Edge grains slide inward only and the bottom row stays: sand at (0,3),
	## (3,3), (0,2), (3,2) of a 4x4 world. At g 0 the pairs (0,1) and (2,3)
	## roll (0,2) to (1,3) and (3,2) to (2,3); the off-grid diagonals are
	## never indexed. Row 3 is [ONE, ONE, ONE, ONE], the total 4 ONE. Break:
	## index the column at -1 or at width.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	_sand(w, 0, 3)
	_sand(w, 3, 3)
	_sand(w, 0, 2)
	_sand(w, 3, 2)
	_run(w, p, H.all_active(w))
	var ok := H.total_amount(w, H.SAND) == 4 * ONE
	for x in range(4):
		ok = ok and _grain_at(w, x, 3)
	ok = ok and _powder_portions(w) == 4
	var msg := "expected row 3 [ONE, ONE, ONE, ONE] and total 4 ONE; got row 3 %s, row 2 %s, total %d" % [
		_row(w, 3), _row(w, 2), H.total_amount(w, H.SAND)]
	return H.result("powder_edges", ok, msg)


static func _test_energy() -> Dictionary:
	## Every move carries energy: a grain alone in its cell carries all of it
	## (s_moved >= the cell's thermal mass, R2). Sand at (1,0) holding
	## 3_055_610 lands at (1,3) after one tick with 3_055_610, the cells it
	## left at 0, the total unchanged. Break: leave the energy in the source.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	_sand(w, 1, 0)
	w.energy[w.idx(1, 0)] = E_SAND_373
	_run(w, p, H.all_active(w))
	var ok := (_grain_at(w, 1, 3) and w.energy[w.idx(1, 3)] == E_SAND_373 and H.total_energy(w) == E_SAND_373
		and w.energy[w.idx(1, 0)] == 0 and w.energy[w.idx(1, 1)] == 0 and w.energy[w.idx(1, 2)] == 0)
	var msg := "expected (1,3) holding the sand with energy %d and the rest of the column 0; got %s, energies %d / %d / %d / %d" % [
		E_SAND_373, _column(w, 1), w.energy[w.idx(1, 0)], w.energy[w.idx(1, 1)], w.energy[w.idx(1, 2)],
		w.energy[w.idx(1, 3)]]
	return H.result("powder_energy", ok, msg)


static func _test_sleeps() -> Dictionary:
	## A cell of a sleeping chunk is never an origin: sand at (1,0) with every
	## chunk asleep stays. Break: ignore sleep.active.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	_sand(w, 1, 0)
	var s := ChunkSleep.new(w.width, w.height)
	s.begin_tick()
	s.begin_tick()
	_run(w, p, s)
	var ok := _grain_at(w, 1, 0) and _powder_portions(w) == 1
	var msg := "expected the sand still at (1,0) with every chunk asleep; got column 1 %s" % [_column(w, 1)]
	return H.result("powder_sleeps", ok, msg)


static func _test_conserves() -> Dictionary:
	## Ten ticks of mixed powders keep every quantum: sand ONE and ONE / 2 and
	## ash ONE in columns 1 to 6 of an 8x8 world (sand 9 ONE, ash 6 ONE), no
	## negative amount anywhere. Break: lose a swap's remainder.
	var p := H.make_props()
	var w := CellWorld.new(8, 8)
	for x in range(1, 7):
		_sand(w, x, 0)
		_sand(w, x, 1, ONE / 2)
		_ash(w, x, 2)
	var s := H.all_active(w)
	var pp := PowderPass.new()
	for t in range(10):
		pp.run(w, p, s, t)
	var ok := H.total_amount(w, H.SAND) == 9 * ONE and H.total_amount(w, H.ASH) == 6 * ONE
	var smallest := 0
	for i in range(w.cell_count * CellWorld.SLOTS):
		smallest = mini(smallest, w.amount[i])
	ok = ok and smallest == 0
	var msg := "expected sand %d and ash %d after ten ticks and no negative amount; got sand %d, ash %d, smallest %d" % [
		9 * ONE, 6 * ONE, H.total_amount(w, H.SAND), H.total_amount(w, H.ASH), smallest]
	return H.result("powder_conserves", ok, msg)


static func _test_handoff_half_liquid() -> Dictionary:
	## Liquid at or above LIQ_MIN_Q takes the whole grain as sediment even
	## when the cell has room: water ONE / 2 at (1,3) takes the full grain of
	## (1,2) as one request of ONE, leaving the powder at 0, the liquid at
	## ONE / 2 and the source empty. Break: test room before liquid.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var target := w.idx(1, 3)
	w.add_portion(target, H.WATER, ONE / 2, LIQUID)
	_sand(w, 1, 2)
	_run(w, p, H.all_active(w))
	var ok := w.spawn_requests.size() == 1
	if ok:
		var req: Dictionary = w.spawn_requests[0]
		ok = (int(req["cell"]) == target and int(req["substance"]) == H.SAND
			and int(req["kind"]) == CellWorld.KIND_SEDIMENT and int(req["amount"]) == ONE)
	ok = (ok and w.powder_amount(target) == 0 and w.liquid_amount(target, p) == ONE / 2 and w.count[w.idx(1, 2)] == 0
		and H.total_amount(w, H.SAND) == 0)
	var msg := "expected one request of ONE over water ONE / 2, powder 0 and liquid %d at (1,3), (1,2) empty; got %s, powder %d, liquid %d, (1,2) count %d" % [
		ONE / 2, _requests(w), w.powder_amount(target), w.liquid_amount(target, p), w.count[w.idx(1, 2)]]
	return H.result("powder_handoff_half_liquid", ok, msg)


static func _test_thin_liquid_takes_powder() -> Dictionary:
	## Liquid below LIQ_MIN_Q does not hand off: water ONE / 10 = 104_857 at
	## (0,3) of a 1x4 world leaves room ONE - 104_857 = 943_719, and the room
	## rule takes min(ONE, 943_719) of the grain at (0,2). The 104_857 left
	## behind then faces a full cell whose room-taking density (943_719 *
	## 2_621_440 >> 20 = 2_359_297, plus 104_857 of water) 2_464_154 is below
	## rho but holds no powder lighter than sand, so it stays. No request;
	## sand total ONE. Break: hand off below LIQ_MIN_Q, or take the whole grain.
	var p := H.make_props()
	var w := CellWorld.new(1, 4)
	var target := w.idx(0, 3)
	w.add_portion(target, H.WATER, ONE / 10, LIQUID)
	_sand(w, 0, 2)
	_run(w, p, H.all_active(w))
	var ok := (w.spawn_requests.size() == 0 and w.powder_amount(target) == 943_719
		and w.powder_amount(w.idx(0, 2)) == 104_857 and w.liquid_amount(target, p) == 104_857
		and H.total_amount(w, H.SAND) == ONE)
	var msg := "expected no request, powder 943719 and liquid 104857 at (0,3), 104857 left at (0,2); got %d request(s), powder %d, liquid %d, (0,2) %d" % [
		w.spawn_requests.size(), w.powder_amount(target), w.liquid_amount(target, p), w.powder_amount(w.idx(0, 2))]
	return H.result("powder_thin_liquid_takes_powder", ok, msg)


static func _slow_sink_waiting(w: CellWorld) -> bool:
	## Sand still at (1,2), the gravel row untouched.
	return _grain_at(w, 1, 2) and _grain_at(w, 1, 3, H.GRAVEL)


static func _test_slow_sink() -> Dictionary:
	## Sand over gravel: d_dst = 2_306_867, f = mul_div(314_573, ONE,
	## 2_621_440) = 125_829, the increment (125_829 << 16) >> 20 = 7864 per
	## substep, 23_592 per tick: carries 23_592 and 47_184 after ticks 1 and
	## 2 (the sand waiting, the carry kept across ticks), then 55_048, 62_912,
	## 70_776 in tick 3 and the swap at its last substep, the remainder 5240
	## dropped to 0 at that substep's end because the sand's new cell is on
	## the bottom row (no exit). The full swap carries each grain's whole
	## energy (R2 from the state before the swap): the sand's 3_055_610 goes
	## down, the gravel's 2_112_218 comes up; totals sand ONE, gravel 4 ONE,
	## energy 3_055_610 + 4 * 2_112_218. Break: zero a short carry, or compute
	## the second direction's share after the first has moved.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	for x in range(4):
		w.add_portion(w.idx(x, 3), H.GRAVEL, ONE, POWDER)
		w.energy[w.idx(x, 3)] = E_GRAVEL_293
	_sand(w, 1, 2)
	w.energy[w.idx(1, 2)] = E_SAND_373
	var e0 := H.total_energy(w)
	var s := H.all_active(w)
	var pp := _run(w, p, s, 0)
	var still1 := _slow_sink_waiting(w)
	var carry1 := w.fall_carry[w.idx(1, 2)]
	pp.run(w, p, s, 1)
	var still2 := _slow_sink_waiting(w)
	var carry2 := w.fall_carry[w.idx(1, 2)]
	pp.run(w, p, s, 2)
	var swapped := (_grain_at(w, 1, 3) and _grain_at(w, 1, 2, H.GRAVEL)
		and w.fall_carry[w.idx(1, 3)] == 0 and w.energy[w.idx(1, 3)] == E_SAND_373
		and w.energy[w.idx(1, 2)] == E_GRAVEL_293)
	var conserved := (H.total_amount(w, H.SAND) == ONE and H.total_amount(w, H.GRAVEL) == 4 * ONE
		and H.total_energy(w) == e0 and e0 == E_SAND_373 + 4 * E_GRAVEL_293)
	var ok := still1 and still2 and carry1 == 23_592 and carry2 == 47_184 and swapped and conserved
	var msg := ("expected the sand waiting after ticks 1 and 2 with carry 23592 then 47184, swapped below the gravel "
		+ "after tick 3 with carry 0, energies %d down / %d up, total %d; got waiting %s/%s, carry %d/%d, "
		+ "swapped %s, carry %d, energies %d / %d, total %d, cells %s") % [
			E_SAND_373, E_GRAVEL_293, e0, still1, still2, carry1, carry2, swapped, w.fall_carry[w.idx(1, 3)],
			w.energy[w.idx(1, 3)], w.energy[w.idx(1, 2)], H.total_energy(w), _powder_cells(w)]
	return H.result("powder_slow_sink", ok, msg)


static func _test_blocked_carry_zero() -> Dictionary:
	## A grain on a wall row carries nothing into the next tick: a planted
	## carry of 1234 is 0 after each of two ticks, the sand kept and settled.
	## Break: keep the carry of a blocked grain.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	for x in range(4):
		_wall(w, x, 3)
	_sand(w, 1, 2)
	w.fall_carry[w.idx(1, 2)] = 1234
	var pp := _run(w, p, H.all_active(w), 0)
	var carry1 := w.fall_carry[w.idx(1, 2)]
	pp.run(w, p, H.all_active(w), 1)
	var carry2 := w.fall_carry[w.idx(1, 2)]
	var ok := carry1 == 0 and carry2 == 0 and _grain_at(w, 1, 2) and w.settled[w.idx(1, 2)] == 1
	var msg := "expected fall_carry 0 after each of two ticks on a wall row, the sand at (1,2) settled; got carry %d then %d, cells %s, settled %d" % [
		carry1, carry2, _powder_cells(w), w.settled[w.idx(1, 2)]]
	return H.result("powder_blocked_carry_zero", ok, msg)


static func _test_edges_deterministic() -> Dictionary:
	## Off-grid diagonals are rejected and no in-grid candidate accepts: in a
	## 1x4 shaft with a wall at (0,3) the grain from (0,0) falls two cells and
	## stops at (0,2) (the third substep finds the wall); a corner grain at
	## (0,2) over a wall with denser iron powder at (1,3) stays; sky grains at
	## (0,0) and (3,0) over walls with iron powder on their inner diagonals
	## stay. Totals and portion counts unchanged. Break: index a column at -1
	## or width, or let denser powder take a grain.
	var p := H.make_props()
	var w1 := CellWorld.new(1, 4)
	_wall(w1, 0, 3)
	_sand(w1, 0, 0)
	_run(w1, p, H.all_active(w1))
	var narrow_ok := _grain_at(w1, 0, 2) and H.total_amount(w1, H.SAND) == ONE and _powder_portions(w1) == 1
	var w2 := CellWorld.new(4, 4)
	_wall(w2, 0, 3)
	w2.add_portion(w2.idx(1, 3), H.IRON, ONE, POWDER)
	_sand(w2, 0, 2)
	_run(w2, p, H.all_active(w2))
	var corner_ok := (_grain_at(w2, 0, 2) and H.total_amount(w2, H.SAND) == ONE
		and H.total_amount(w2, H.IRON) == ONE and _powder_portions(w2) == 2)
	var w3 := CellWorld.new(4, 4)
	for x in range(4):
		_wall(w3, x, 2)
	_wall(w3, 0, 1)
	_wall(w3, 3, 1)
	w3.add_portion(w3.idx(1, 1), H.IRON, ONE, POWDER)
	w3.add_portion(w3.idx(2, 1), H.IRON, ONE, POWDER)
	_sand(w3, 0, 0)
	_sand(w3, 3, 0)
	_run(w3, p, H.all_active(w3))
	var sky_ok := (_grain_at(w3, 0, 0) and _grain_at(w3, 3, 0) and H.total_amount(w3, H.SAND) == 2 * ONE
		and H.total_amount(w3, H.IRON) == 2 * ONE and _powder_portions(w3) == 4)
	var msg := "expected the shaft grain at (0,2), the corner grain at (0,2), the sky grains at (0,0) and (3,0); got %s, %s, %s" % [
		_powder_cells(w1), _powder_cells(w2), _powder_cells(w3)]
	return H.result("powder_edges_deterministic", narrow_ok and corner_ok and sky_ok, msg)


static func _test_handoff_at_liq_min() -> Dictionary:
	## Liquid at exactly LIQ_MIN_Q (131_072) holds liquid: the whole grain
	## becomes a sediment request with the source's energy (3_055_610, the
	## sand alone) although the cell has room 917_504; the source is left
	## empty with carry 0 and unsettled. Break: use > LIQ_MIN_Q.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var target := w.idx(1, 3)
	var src := w.idx(1, 2)
	w.add_portion(target, H.WATER, CellWorld.LIQ_MIN_Q, LIQUID)
	_sand(w, 1, 2)
	w.energy[src] = E_SAND_373
	_run(w, p, H.all_active(w))
	var ok := w.spawn_requests.size() == 1
	if ok:
		var req: Dictionary = w.spawn_requests[0]
		ok = (int(req["cell"]) == target and int(req["substance"]) == H.SAND
			and int(req["kind"]) == CellWorld.KIND_SEDIMENT and int(req["amount"]) == ONE
			and int(req["energy"]) == E_SAND_373)
	ok = (ok and H.total_amount(w, H.SAND) == 0 and w.count[src] == 0 and w.fall_carry[src] == 0
		and w.settled[src] == 0 and w.powder_amount(target) == 0 and w.energy[src] == 0)
	var msg := "expected one request {cell %d, sand, ONE, energy %d} over water 131072, the source empty with carry 0 and settled 0; got %s, source count %d, carry %d, settled %d, energy %d" % [
		target, E_SAND_373, _requests(w), w.count[src], w.fall_carry[src], w.settled[src], w.energy[src]]
	return H.result("powder_handoff_at_liq_min", ok, msg)


static func _test_gas_back_partial() -> Dictionary:
	## A quarter grain (262_144) entering a half-full cell (sand 524_288, air
	## ONE, room 524_288) takes 262_144 and sends back frac = ONE -
	## mul_div(max(262_144, R_MIN_Q), ONE, 524_288) = 524_288, half of the
	## air: 524_288 back, 524_288 kept in room 262_144, so gas over room is 2
	## before and after (ONE * 262_144 == 524_288 * 524_288 by cross-
	## multiplication). Break: send back taken alone, or the whole gas.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var target := w.idx(1, 3)
	var src := w.idx(1, 2)
	_sand(w, 1, 3, ONE / 2)
	w.add_portion(target, H.AIR, ONE, GAS)
	_sand(w, 1, 2, ONE / 4)
	var gas_before := w.gas_quantity(target)
	var room_before := w.room(target)
	_run(w, p, H.all_active(w))
	var ok := (w.powder_amount(target) == 786_432 and w.gas_quantity(target) == 524_288
		and w.gas_quantity(src) == 524_288 and w.powder_amount(src) == 0
		and gas_before * w.room(target) == w.gas_quantity(target) * room_before
		and H.total_amount(w, H.AIR) == ONE)
	var msg := "expected target sand 786432 and air 524288, source air 524288 and no sand, gas over room unchanged, air ONE; got target sand %d air %d, source air %d sand %d, room %d then %d, air total %d" % [
		w.powder_amount(target), w.gas_quantity(target), w.gas_quantity(src), w.powder_amount(src),
		room_before, w.room(target), H.total_amount(w, H.AIR)]
	return H.result("powder_gas_back_partial", ok, msg)


static func _test_gas_back_overflow() -> Dictionary:
	## When the source cannot take the displaced gas (its six slots hold the
	## grain and five other gases), the gas stays where it was, the overflow
	## is counted and nothing is lost: the grain still enters. Source gases
	## 5 * 104_857 = 524_285. Break: drop the gas, or skip the move when the
	## push-back fails.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var src := w.idx(1, 2)
	var target := w.idx(1, 3)
	_sand(w, 1, 2)
	for sub: int in [H.ASH, H.WATER, H.STEAM, H.IRON, H.GRAVEL]:
		w.add_portion(src, sub, ONE / 10, GAS)
	w.add_portion(target, H.AIR, ONE, GAS)
	_run(w, p, H.all_active(w))
	var ok := (w.overflow_count == 1 and w.powder_amount(target) == ONE and w.gas_quantity(target) == ONE
		and w.count[src] == 5 and w.gas_quantity(src) == 524_285 and H.total_amount(w, H.AIR) == ONE
		and H.total_amount(w, H.SAND) == ONE and w.find_portion(src, H.AIR, GAS) == -1)
	var msg := "expected overflow 1, target sand ONE with its air ONE kept, source five gases 524285 and no air; got overflow %d, target sand %d air %d, source count %d gas %d air slot %d" % [
		w.overflow_count, w.powder_amount(target), w.gas_quantity(target), w.count[src], w.gas_quantity(src),
		w.find_portion(src, H.AIR, GAS)]
	return H.result("powder_gas_back_overflow", ok, msg)


static func _drop_into_air(amt: int) -> CellWorld:
	## A 4x4 world with air ONE at (1,3) and a sand grain of amt at (1,2),
	## after one tick with every chunk active: the grain lands in the air cell.
	var w := CellWorld.new(4, 4)
	w.add_portion(w.idx(1, 3), H.AIR, ONE, GAS)
	_sand(w, 1, 2, amt)
	_run(w, H.make_props(), H.all_active(w))
	return w


static func _test_fill_keeps_pore_gas() -> Dictionary:
	## Ruling R23 in quanta: a cell gives up gas in proportion to the capacity
	## it loses, C = max(room, R_MIN_Q), so at tau ONE its quantity stays equal
	## to its capacity (pressure 1). A full grain into air ONE: frac 996_148,
	## 996_148 back and 52_428 = R_MIN_Q kept in the pore, the capacity of
	## room 0; a half grain: frac ONE - mul_div(524_288, ONE, ONE) = 524_288,
	## 524_288 back and 524_288 kept, the capacity of room 524_288. Air total
	## ONE in both. Break: push back taken / room (the full cell keeps none).
	var full := _drop_into_air(ONE)
	var half := _drop_into_air(ONE / 2)
	var target := full.idx(1, 3)
	var src := full.idx(1, 2)
	var full_ok := (full.powder_amount(target) == ONE and full.gas_quantity(target) == 52_428
		and full.gas_quantity(target) == maxi(full.room(target), CellWorld.R_MIN_Q)
		and full.gas_quantity(src) == 996_148 and full.powder_amount(src) == 0
		and H.total_amount(full, H.AIR) == ONE)
	var half_ok := (half.powder_amount(target) == ONE / 2 and half.gas_quantity(target) == 524_288
		and half.gas_quantity(target) == maxi(half.room(target), CellWorld.R_MIN_Q)
		and half.gas_quantity(src) == 524_288 and half.powder_amount(src) == 0
		and H.total_amount(half, H.AIR) == ONE)
	var msg := "expected full: sand ONE, air 52428 kept, 996148 back; half: sand 524288, air 524288 kept, 524288 back; got full sand %d air %d back %d, half sand %d air %d back %d" % [
		full.powder_amount(target), full.gas_quantity(target), full.gas_quantity(src),
		half.powder_amount(target), half.gas_quantity(target), half.gas_quantity(src)]
	return H.result("powder_fill_keeps_pore_gas", full_ok and half_ok, msg)


static func _test_partial_swap() -> Dictionary:
	## Sand ONE over a full cell of ash 629_145 and gravel 419_431: d_dst =
	## (629_145 * 524_288 >> 20 = 314_572) + (419_431 * 2_306_867 >> 20 =
	## 922_748) = 1_237_320, f = mul_div(1_384_120, ONE, 2_621_440) = 553_648,
	## the increment 34_603; the carry reaches 69_206 at substep 1 and the
	## swap is min(ONE, 629_145) = 629_145 with the lightest portion, the
	## ash, which moves up; the bottom inherits 3670, which the rest rule
	## zeroes at the end of substep 1 (the bottom row has no exit). The sand
	## left on top, 419_431, faces sand 629_145 +
	## gravel 419_431 (d 1_572_862 + 922_748 = 2_495_610, f = mul_div(125_830,
	## ONE, 2_621_440) = 50_332, increment 3145) and waits with carry 3145.
	## Break: swap the whole grain, or pick the first powder slot.
	var p := H.make_props()
	var w := CellWorld.new(1, 2)
	var top := w.idx(0, 0)
	var bottom := w.idx(0, 1)
	_sand(w, 0, 0)
	w.add_portion(bottom, H.ASH, 629_145, POWDER)
	w.add_portion(bottom, H.GRAVEL, 419_431, POWDER)
	_run(w, p, H.all_active(w))
	var sand_top := w.find_portion(top, H.SAND, POWDER)
	var ash_top := w.find_portion(top, H.ASH, POWDER)
	var sand_bottom := w.find_portion(bottom, H.SAND, POWDER)
	var gravel_bottom := w.find_portion(bottom, H.GRAVEL, POWDER)
	var ok := (sand_top >= 0 and ash_top >= 0 and sand_bottom >= 0 and gravel_bottom >= 0
		and w.count[top] == 2 and w.count[bottom] == 2
		and w.amount[top * CellWorld.SLOTS + sand_top] == 419_431
		and w.amount[top * CellWorld.SLOTS + ash_top] == 629_145
		and w.amount[bottom * CellWorld.SLOTS + sand_bottom] == 629_145
		and w.amount[bottom * CellWorld.SLOTS + gravel_bottom] == 419_431
		and w.find_portion(bottom, H.ASH, POWDER) == -1
		and w.fall_carry[top] == 3145 and w.fall_carry[bottom] == 0
		and H.total_amount(w, H.SAND) == ONE and H.total_amount(w, H.ASH) == 629_145
		and H.total_amount(w, H.GRAVEL) == 419_431)
	var msg := ("expected top sand 419431 and ash 629145 (count 2, carry 3145), bottom sand 629145 and gravel 419431 "
		+ "(count 2, carry 0), no ash below; got top count %d [sand slot %d, ash slot %d] powder %d carry %d, "
		+ "bottom count %d [sand slot %d, gravel slot %d, ash slot %d] powder %d carry %d") % [
			w.count[top], sand_top, ash_top, w.powder_amount(top), w.fall_carry[top], w.count[bottom],
			sand_bottom, gravel_bottom, w.find_portion(bottom, H.ASH, POWDER), w.powder_amount(bottom),
			w.fall_carry[bottom]]
	return H.result("powder_partial_swap", ok, msg)


static func _test_swap_compacts() -> Dictionary:
	## A full swap leaves both cells compacted (one portion each at slot 0),
	## the sand's energy travelling down and the ash's up, each the whole of
	## its cell (R2, shares taken before either side moves): sand at 373
	## (3_055_610) over ash at ambient (480_048) swaps at substep 1 (carry
	## 104_856); the bottom row and the sand below then rest both carries to
	## 0. Energy total 3_535_658. Break: skip compact(dst), or let the ash take
	## its share after the sand has arrived (both cells end mixed).
	var p := H.make_props()
	var w := CellWorld.new(1, 2)
	var top := w.idx(0, 0)
	var bottom := w.idx(0, 1)
	_sand(w, 0, 0)
	w.energy[top] = E_SAND_373
	_ash(w, 0, 1)
	w.energy[bottom] = E_ASH_293
	var e0 := H.total_energy(w)
	_run(w, p, H.all_active(w))
	var ok := (w.count[top] == 1 and w.count[bottom] == 1
		and w.find_portion(top, H.ASH, POWDER) == 0 and w.find_portion(bottom, H.SAND, POWDER) == 0
		and w.energy[bottom] == E_SAND_373 and w.energy[top] == E_ASH_293
		and H.total_energy(w) == e0 and e0 == 3_535_658 and _all_carries_zero(w))
	var msg := "expected count 1 / 1 with ash on top at %d and sand below at %d, total %d, carries 0; got count %d / %d, ash top slot %d, sand bottom slot %d, energies %d / %d, total %d, carries %s" % [
		E_ASH_293, E_SAND_373, e0, w.count[top], w.count[bottom], w.find_portion(top, H.ASH, POWDER),
		w.find_portion(bottom, H.SAND, POWDER), w.energy[top], w.energy[bottom], H.total_energy(w), _carries(w)]
	return H.result("powder_swap_compacts", ok, msg)


static func _test_body_threshold() -> Dictionary:
	## Body coverage at exactly BODY_SOLID_Q (524_288) blocks although half
	## the cell is free; coverage 419_430 leaves room 629_146 and the grain
	## takes it, 419_430 staying above over a cell that is then full and
	## denser than sand. Break: use > BODY_SOLID_Q.
	var p := H.make_props()
	var w := CellWorld.new(1, 4)
	w.add_portion(w.idx(0, 3), H.IRON, ONE / 2, BODY)
	_sand(w, 0, 2)
	_run(w, p, H.all_active(w))
	var blocked := _grain_at(w, 0, 2) and w.settled[w.idx(0, 2)] == 1 and w.powder_amount(w.idx(0, 3)) == 0
	var w2 := CellWorld.new(1, 4)
	w2.add_portion(w2.idx(0, 3), H.IRON, 419_430, BODY)
	_sand(w2, 0, 2)
	_run(w2, p, H.all_active(w2))
	var entered := w2.powder_amount(w2.idx(0, 3)) == 629_146 and w2.powder_amount(w2.idx(0, 2)) == 419_430
	var ok := blocked and entered and PowderPass.BODY_SOLID_Q == ONE / 2
	var msg := "expected the grain blocked and settled over body 524288, and 629146 entering over body 419430 with 419430 left; got over 524288 column %s settled %d, over 419430 column %s, BODY_SOLID_Q %d" % [
		_column(w, 0), w.settled[w.idx(0, 2)], _column(w2, 0), PowderPass.BODY_SOLID_Q]
	return H.result("powder_body_threshold", ok, msg)


static func _test_settled_clears_on_move() -> Dictionary:
	## settled is set on a grain that did not move, cleared for both cells
	## when it moves, and set again once it rests. Break: never clear settled
	## in _mark.
	var p := H.make_props()
	var w := CellWorld.new(1, 4)
	_wall(w, 0, 3)
	_sand(w, 0, 2)
	var pp := _run(w, p, H.all_active(w), 0)
	var rested := w.settled[w.idx(0, 2)]
	w.mask[w.idx(0, 3)] = CellWorld.MASK_OPEN
	pp.run(w, p, H.all_active(w), 1)
	var moved_src := w.settled[w.idx(0, 2)]
	var moved_dst := w.settled[w.idx(0, 3)]
	var fell := _grain_at(w, 0, 3)
	pp.run(w, p, H.all_active(w), 2)
	var rested_again := w.settled[w.idx(0, 3)]
	var ok := rested == 1 and moved_src == 0 and moved_dst == 0 and fell and rested_again == 1
	var msg := "expected settled 1 over the wall, 0 at both cells the tick it falls (sand at (0,3)), 1 again a tick later; got %d, then %d / %d with %s, then %d" % [
		rested, moved_src, moved_dst, _powder_cells(w), rested_again]
	return H.result("powder_settled_clears_on_move", ok, msg)


static func _test_marks_changed_chunks() -> Dictionary:
	## Both cells of a step mark their chunks changed: a grain falling from
	## (1,6) to (1,9) in a 16x16 world marks chunks 0 and 2, not 1 and 3.
	## Break: drop the mark_cell calls in _mark.
	var p := H.make_props()
	var w := CellWorld.new(16, 16)
	_sand(w, 1, 6)
	var s := H.awake(w)
	_run(w, p, s)
	var ok := (s.changed[0] == 1 and s.changed[2] == 1 and s.changed[1] == 0 and s.changed[3] == 0
		and _grain_at(w, 1, 9))
	var msg := "expected changed [1, 0, 1, 0] and the sand at (1,9); got [%d, %d, %d, %d], column 1 %s" % [
		s.changed[0], s.changed[1], s.changed[2], s.changed[3], _column(w, 1)]
	return H.result("powder_marks_changed_chunks", ok, msg)


static func _test_portions_independent() -> Dictionary:
	## Each powder portion moves on its own f, one portion per cell per
	## substep: sand ONE / 2 (slot 0) and ash ONE / 2 (slot 1) sharing (0,0)
	## of a 1x4 world. g 0: the sand, first in slot order with f ONE, feeds
	## the cell and falls to (0,1); the ash waits. g 1: the sand falls to
	## (0,2); the ash, now the cell's first portion over an empty cell, feeds
	## and falls to (0,1). g 2: the sand reaches the bottom row, the ash
	## (0,2). Tick 1, g 3: the ash enters the room the sand leaves beside it
	## in (0,3). Break: feed every portion of a cell (both land in tick 0), or
	## process only slot 0 (the ash never moves).
	var p := H.make_props()
	var w := CellWorld.new(1, 4)
	_sand(w, 0, 0, ONE / 2)
	_ash(w, 0, 0, ONE / 2)
	var s := H.all_active(w)
	var pp := _run(w, p, s, 0)
	var bottom := w.idx(0, 3)
	var first := (w.count[w.idx(0, 0)] == 0 and w.count[w.idx(0, 1)] == 0
		and w.find_portion(w.idx(0, 2), H.ASH, POWDER) >= 0 and w.powder_amount(w.idx(0, 2)) == ONE / 2
		and w.find_portion(bottom, H.SAND, POWDER) >= 0 and w.powder_amount(bottom) == ONE / 2)
	var after_first := _powder_cells(w)
	pp.run(w, p, s, 1)
	var second := (w.count[w.idx(0, 2)] == 0 and w.count[bottom] == 2
		and w.find_portion(bottom, H.SAND, POWDER) >= 0 and w.find_portion(bottom, H.ASH, POWDER) >= 0
		and w.powder_amount(bottom) == ONE and H.total_amount(w, H.SAND) == ONE / 2
		and H.total_amount(w, H.ASH) == ONE / 2)
	var msg := "expected sand ONE / 2 at (0,3) and ash ONE / 2 at (0,2) after tick 0, both at (0,3) (count 2) after tick 1; got %s then %s, (0,3) count %d" % [
		after_first, _powder_cells(w), w.count[bottom]]
	return H.result("powder_portions_independent", first and second, msg)


static func _test_swap_full_target_no_leak() -> Dictionary:
	## A swap into a cell whose six slots hold no portion of the sinking
	## substance is refused before anything moves: sand ONE at 373 over ash
	## 524_288 + gravel 524_288 (room 0, density 262_144 + 1_153_433 =
	## 1_415_577 below sand's, f = mul_div(1_205_863, ONE, 2_621_440) =
	## 482_345, increment 30_146) with air, water, steam and iron 104_857 as
	## gas in the other four slots. The carry reaches 90_438 at substep 2, the
	## move is refused and the carry rests to 0; amounts, slot counts and
	## energies are unchanged and no overflow is counted. Break: move one
	## direction before checking the other.
	var p := H.make_props()
	var w := CellWorld.new(1, 2)
	var top := w.idx(0, 0)
	var bottom := w.idx(0, 1)
	_sand(w, 0, 0)
	w.energy[top] = E_SAND_373
	w.add_portion(bottom, H.ASH, ONE / 2, POWDER)
	w.add_portion(bottom, H.GRAVEL, ONE / 2, POWDER)
	for sub: int in [H.AIR, H.WATER, H.STEAM, H.IRON]:
		w.add_portion(bottom, sub, ONE / 10, GAS)
	w.set_ambient(bottom, p)
	var e_bottom := w.energy[bottom]
	var h0 := w.state_hash()
	_run(w, p, H.all_active(w))
	var ok := (w.count[bottom] == CellWorld.SLOTS and w.count[top] == 1 and w.overflow_count == 0
		and w.find_portion(top, H.SAND, POWDER) == 0 and w.powder_amount(top) == ONE
		and w.powder_amount(bottom) == ONE and w.find_portion(bottom, H.SAND, POWDER) == -1
		and w.find_portion(top, H.ASH, POWDER) == -1 and w.energy[top] == E_SAND_373
		and w.energy[bottom] == e_bottom and w.fall_carry[top] == 0)
	var settled_only := ok and w.settled[top] == 1 and w.settled[bottom] == 1
	w.settled[top] = 0
	w.settled[bottom] = 0
	var unchanged := w.state_hash() == h0
	var msg := "expected the sand kept on top at %d (count 1), the bottom's six slots and %d kept, overflow 0, carry 0, the state unchanged but for settled; got top count %d energy %d carry %d, bottom count %d energy %d, overflow %d, settled %s, unchanged %s" % [
		E_SAND_373, e_bottom, w.count[top], w.energy[top], w.fall_carry[top], w.count[bottom], w.energy[bottom],
		w.overflow_count, settled_only, unchanged]
	return H.result("powder_swap_full_target_no_leak", ok and settled_only and unchanged, msg)


static func _test_swap_lowest_slot_on_tie() -> Dictionary:
	## P3: a tie between lighter powders of equal density is broken by the
	## lowest slot. make_props plus Ash2 (ash's ppm values, id 9). Sand ONE
	## over a full cell of ash 524_288 (slot 0) and Ash2 524_288 (slot 1),
	## both at density_q 524_288: d_dst = 262_144 + 262_144 = 524_288, f =
	## F_SAND_ASH 838_860, increment 52_428; the carry reaches 104_856 at
	## substep 1 and the swap of min(ONE, 524_288) = 524_288 takes the ash,
	## slot 0, which moves up; the bottom inherits 39_320, which the rest
	## rule zeroes (the bottom row has no exit). The sand left on top,
	## 524_288, faces sand 524_288 + Ash2 524_288 (d 1_310_720 + 262_144 =
	## 1_572_864, f = mul_div(1_048_576, ONE, 2_621_440) = 419_430, increment
	## 26_214) and waits at substep 2 with carry 26_214. With the two slots
	## the other way round Ash2 moves up and the ash stays. Break: pick the
	## last slot among equals, or the first powder slot whatever its density.
	var p := H.make_props()
	var ash2 := p.add_ppm("Ash2", SubstanceDef.Phase.POWDER, 500_000, 200_000, 100_000, 10_000_000, Color.WHITE, 1_000_000)
	var results: Array[String] = []
	var ok := ash2 == 9 and p.density_q[ash2] == p.density_q[H.ASH]
	for first_is_ash: bool in [true, false]:
		var w := CellWorld.new(1, 2)
		var top := w.idx(0, 0)
		var bottom := w.idx(0, 1)
		_sand(w, 0, 0)
		var first := H.ASH if first_is_ash else ash2
		var second := ash2 if first_is_ash else H.ASH
		w.add_portion(bottom, first, 524_288, POWDER)
		w.add_portion(bottom, second, 524_288, POWDER)
		_run(w, p, H.all_active(w))
		var up_slot := w.find_portion(top, first, POWDER)
		var stayed_slot := w.find_portion(bottom, second, POWDER)
		var sand_top := w.find_portion(top, H.SAND, POWDER)
		var sand_bottom := w.find_portion(bottom, H.SAND, POWDER)
		var case_ok := (up_slot >= 0 and stayed_slot >= 0 and sand_top >= 0 and sand_bottom >= 0
			and w.count[top] == 2 and w.count[bottom] == 2
			and w.amount[top * CellWorld.SLOTS + up_slot] == 524_288
			and w.amount[bottom * CellWorld.SLOTS + stayed_slot] == 524_288
			and w.amount[top * CellWorld.SLOTS + sand_top] == 524_288
			and w.amount[bottom * CellWorld.SLOTS + sand_bottom] == 524_288
			and w.find_portion(top, second, POWDER) == -1 and w.find_portion(bottom, first, POWDER) == -1
			and w.fall_carry[top] == 26_214 and w.fall_carry[bottom] == 0)
		ok = ok and case_ok
		results.append("first %d up: %s (top %s carry %d, bottom %s carry %d)" % [
			first, str(case_ok), _powder_cells(w), w.fall_carry[top], _row(w, 1), w.fall_carry[bottom]])
	var msg := "expected Ash2 id 9 at ash's density and, in both slot orders, the slot-0 powder swapped up (524_288 of it over the sand's 524_288 left, top carry 26_214, bottom carry 0); got id %d, density_q %d vs %d, %s" % [
		ash2, p.density_q[ash2], p.density_q[H.ASH], "; ".join(results)]
	return H.result("powder_swap_lowest_slot_on_tie", ok, msg)


static func _cell_rows(world: CellWorld, cell: int) -> Array:
	## The cell's slots as [substance, amount, owner] rows in slot order.
	var rows := []
	for s in range(world.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		rows.append([world.substance[i], world.amount[i], world.owner[i]])
	return rows


static func _onto(p: CellProps, sub: int, dst_rows: Array, ticks: int = 1) -> Array:
	## A 1x4 world (one column, so nothing rolls): dst_rows, [substance,
	## amount, owner] each, in (0,3) at energy 1_000_000 and one full cell
	## of the powder sub in (0,2) at energy 480_048, run for `ticks` ticks of
	## one pass, each over a tracker that starts with nothing changed.
	## Returns [the requests of every tick as [cell, substance, kind,
	## amount, energy] rows, (0,2)'s slots as [substance, amount, owner]
	## rows, its energy, (0,3)'s slots, its energy, the fall_carry of (0,2)
	## and of (0,3), the settled flag of (0,2), the number of chunks the last
	## tick marked changed].
	var w := CellWorld.new(1, 4)
	var src := w.idx(0, 2)
	var dst := w.idx(0, 3)
	for row: Array in dst_rows:
		w.add_portion(dst, int(row[0]), int(row[1]), int(row[2]))
	w.energy[dst] = 1_000_000
	w.add_portion(src, sub, ONE, POWDER)
	w.energy[src] = 480_048
	var pp := PowderPass.new()
	var requests := []
	var changed := 0
	for tick in range(ticks):
		w.begin_tick()
		var s := H.awake(w)
		pp.run(w, p, s, tick)
		for r in w.spawn_requests:
			requests.append([r["cell"], r["substance"], r["kind"], r["amount"], r["energy"]])
		changed = 0
		for c in range(s.chunk_count):
			changed += s.changed[c]
	return [requests, _cell_rows(w, src), w.energy[src], _cell_rows(w, dst), w.energy[dst], w.fall_carry[src],
		w.fall_carry[dst], w.settled[src], changed]


static func _test_light_powder_stays_on_liquid() -> Dictionary:
	## Sinking needs density, read from the liquid alone (rulings R55 and
	## R63): a powder goes down into a cell's liquid only when the cell
	## holds LIQ_MIN_Q of liquid (carrier_amount) and the powder is denser
	## than it (liquid_density). Ash (524_288) over (a) a full cell of
	## water, liquid_density 1_048_576, and (b) a full cell of ash sediment
	## alone, which holds no liquid at all (carrier_amount 0: sediment is no
	## carrier). Neither sinks. Neither cell has room, and the full-cell
	## rule finds a room-taking density (1_048_576, 524_288) not below the
	## ash's, so f is 0 and nothing moves: no request, the source keeps its
	## ONE of powder and its energy 480_048, the destination its slots and
	## its 1_000_000, both carries stay 0, the source is settled and no
	## chunk is marked changed. The rows are R55's; under R63 (b) stays for
	## want of a liquid, where under R55 it stayed at equal density.
	## Break: hand off into any liquid at or above LIQ_MIN_Q, as before R55
	## (a request of ONE in (a)); gate on liquid_amount, which the sediment
	## fills, with the liquid's density, 0 for a cell without liquid ((b)
	## hands off); keep the old test in _speed_factor alone (f is ONE: the
	## carry is written and the chunk marked before _move refuses).
	var p := H.make_props()
	var water := [[H.WATER, ONE, LIQUID]]
	var sediment := [[H.ASH, ONE, LIQUID]]
	var got := [_onto(p, H.ASH, water), _onto(p, H.ASH, sediment)]
	var grain := [[H.ASH, ONE, POWDER]]
	var want := [[[], grain, 480_048, water, 1_000_000, 0, 0, 1, 0],
		[[], grain, 480_048, sediment, 1_000_000, 0, 0, 1, 0]]
	return H.result("powder_light_powder_stays_on_liquid", got == want,
		("expected, as [requests, source slots, its energy, target slots, its energy, the two carries, settled, "
		+ "changed chunks], ash over full water and over a full cell of ash sediment to stay: %s; got %s") % [
			str(want), str(got)])


static func _test_light_powder_enters_wet_room() -> Dictionary:
	## A powder that does not sink finds the liquid cell a cell like any
	## other (rulings R55 and R63): it enters the room as powder. (a) Ash
	## ONE over water ONE / 4: the ash is lighter than the cell's liquid
	## (1_048_576), the room is ONE - 262_144 = 786_432, and min(ONE,
	## 786_432) = 786_432 moves in substep 0 as an OWNER_POWDER portion with
	## its R2 share: the fine thermal masses are (786_432 * 524_288 *
	## 209_715) >> 30 = 384 * 209_715 = 80_530_560 of (2^20 * 524_288 *
	## 209_715) >> 30 = 512 * 209_715 = 107_374_080, three quarters, so
	## 480_048 * 3 / 4 = 360_036 goes down (the target 1_360_036) and
	## 120_012 stays. The 262_144 left then faces a full cell of room-taking
	## density 262_144 + (786_432 * 524_288 >> 20 = 393_216) = 655_360, not
	## below the ash's 524_288, and stays. (b) Ash ONE over ash sediment
	## ONE / 2 alone (no liquid, carrier_amount 0: no sinking, R63): the
	## room ONE / 2 takes 524_288 with 480_048 / 2 = 240_024 (the target
	## 1_240_024), and the 524_288 left faces a full cell of density 524_288
	## and stays. No request in either case; both cells moved, so the source
	## is not settled and its chunk is marked.
	## Break: hand off into any liquid at or above LIQ_MIN_Q (a request of
	## ONE, the source empty), in _move alone or in both readers; measure
	## the destination with room_taking_density ((a) reads 262_144, under
	## the ash's 524_288, and hands off).
	var p := H.make_props()
	var got := [_onto(p, H.ASH, [[H.WATER, ONE / 4, LIQUID]]), _onto(p, H.ASH, [[H.ASH, ONE / 2, LIQUID]])]
	var want := [
		[[], [[H.ASH, 262_144, POWDER]], 120_012, [[H.WATER, 262_144, LIQUID], [H.ASH, 786_432, POWDER]], 1_360_036,
			0, 0, 0, 1],
		[[], [[H.ASH, 524_288, POWDER]], 240_024, [[H.ASH, 524_288, LIQUID], [H.ASH, 524_288, POWDER]], 1_240_024,
			0, 0, 0, 1],
	]
	return H.result("powder_light_powder_enters_wet_room", got == want,
		("expected, as [requests, source slots, its energy, target slots, its energy, the two carries, settled, "
		+ "changed chunks], ash to enter the room over water ONE / 4 and over ash sediment ONE / 2 as powder: "
		+ "%s; got %s") % [str(want), str(got)])


static func _test_dense_powder_sinks_whole() -> Dictionary:
	## A powder denser than the destination's liquid sinks by hand-off,
	## whole and with no room test (rulings R55 and R63; core 6.1): sand
	## (2_621_440) over (a) a full cell of water (carrier_amount ONE,
	## liquid_density 1_048_576) gives one request [cell 3, sand,
	## KIND_SEDIMENT, ONE, 480_048] (the share of everything is everything),
	## the source empty at energy 0, the destination untouched, the chunk
	## marked. (b) A full cell of ash sediment alone is no liquid to sink
	## into (R63: carrier_amount 0; R55 read liquid_amount, which the
	## sediment fills, and the sand sank whole): the cell has no room, and
	## the full-cell rule finds no powder in it to sink through (its
	## room-taking density 524_288 is under the sand's, but the sediment is
	## liquid-owned), so f is 0 and the sand stays: no request, the source
	## whole and settled, no chunk marked. The sediment rests or moves on
	## before the sand can follow (R63's cost).
	## Break: gate on liquid_amount ((b) hands off whole, as before R63);
	## require room for a hand-off ((a) stays).
	var p := H.make_props()
	var water := [[H.WATER, ONE, LIQUID]]
	var sediment := [[H.ASH, ONE, LIQUID]]
	var got := [_onto(p, H.SAND, water), _onto(p, H.SAND, sediment)]
	var request := [[3, H.SAND, CellWorld.KIND_SEDIMENT, ONE, 480_048]]
	var want := [[request, [], 0, water, 1_000_000, 0, 0, 0, 1],
		[[], [[H.SAND, ONE, POWDER]], 480_048, sediment, 1_000_000, 0, 0, 1, 0]]
	return H.result("powder_dense_powder_sinks_whole", got == want,
		("expected, as [requests, source slots, its energy, target slots, its energy, the two carries, settled, "
		+ "changed chunks], sand handed off whole over full water and left whole over a full cell of ash "
		+ "sediment alone: %s; got %s") % [str(want), str(got)])


static func _test_sink_boundary() -> Dictionary:
	## The sink predicate is strict and reads the liquid alone (rulings R55
	## and R63): density_q[sub] > liquid_density(dst). The fixture gains
	## four powders: silt at 1_000_000 ppm (density_q 1_048_576, water's),
	## loam at 1_000_001 ppm (1_000_001 * 2^20 / 10^6 = 1_048_577.048
	## floored, 1_048_577), peat at 750_000 ppm (750_000 * 2^20 / 10^6 =
	## 786_432 exactly) and mull at 750_001 ppm (786_433.048 floored,
	## 786_433). Over a full cell of clear water (1_048_576) the silt stays
	## and the loam sinks whole. Over a full cell of water ONE / 2 carrying
	## ash sediment ONE / 2 the carrier is 524_288, over LIQ_MIN_Q, and the
	## measure is the water's own 1_048_576: the sediment is no part of it.
	## The mean over both, (2^19 * 2^20 + 2^19 * 2^19) / 2^20 = 524_288 +
	## 262_144 = 786_432, was R55's measure, by which the mull sank into a
	## liquid it is light in. Under R63 the peat and the mull stay, the
	## silt stays, and the loam, one quantum denser than the water, sinks
	## whole. A powder that stays faces a full cell whose room-taking
	## density is not below its own (the silt over water at 1_048_576, the
	## peat over the mixed cell at 786_432) or one that holds no powder to
	## sink through (the mull and the silt over the mixed cell, whose
	## sediment is liquid-owned): f 0, nothing moves.
	## Break: >= for > (the silt sinks, over both cells); measure with the
	## liquid-owned mean, as before R63 (the mull and the silt sink into the
	## mixed cell).
	var p := H.make_props()
	var powder := SubstanceDef.Phase.POWDER
	var silt := p.add_ppm("Silt", powder, 1_000_000, 200_000, 300_000, 10_000_000, Color.WHITE, 1_000_000)
	var loam := p.add_ppm("Loam", powder, 1_000_001, 200_000, 300_000, 10_000_000, Color.WHITE, 1_000_000)
	var peat := p.add_ppm("Peat", powder, 750_000, 200_000, 300_000, 10_000_000, Color.WHITE, 1_000_000)
	var mull := p.add_ppm("Mull", powder, 750_001, 200_000, 300_000, 10_000_000, Color.WHITE, 1_000_000)
	var densities := [p.density_q[silt], p.density_q[loam], p.density_q[peat], p.density_q[mull]]
	var water := [[H.WATER, ONE, LIQUID]]
	var mixed := [[H.WATER, ONE / 2, LIQUID], [H.ASH, ONE / 2, LIQUID]]
	var got := [_onto(p, silt, water), _onto(p, loam, water), _onto(p, peat, mixed), _onto(p, mull, mixed),
		_onto(p, silt, mixed), _onto(p, loam, mixed)]
	var want := [
		[[], [[silt, ONE, POWDER]], 480_048, water, 1_000_000, 0, 0, 1, 0],
		[[[3, loam, CellWorld.KIND_SEDIMENT, ONE, 480_048]], [], 0, water, 1_000_000, 0, 0, 0, 1],
		[[], [[peat, ONE, POWDER]], 480_048, mixed, 1_000_000, 0, 0, 1, 0],
		[[], [[mull, ONE, POWDER]], 480_048, mixed, 1_000_000, 0, 0, 1, 0],
		[[], [[silt, ONE, POWDER]], 480_048, mixed, 1_000_000, 0, 0, 1, 0],
		[[[3, loam, CellWorld.KIND_SEDIMENT, ONE, 480_048]], [], 0, mixed, 1_000_000, 0, 0, 0, 1],
	]
	var ok := densities == [1_048_576, 1_048_577, 786_432, 786_433] and got == want
	return H.result("powder_sink_boundary", ok,
		("expected densities [1048576, 1048577, 786432, 786433] and, as [requests, source slots, its energy, "
		+ "target slots, its energy, the two carries, settled, changed chunks], silt to stay on water and loam to "
		+ "sink; over water carrying ash sediment peat, mull and silt to stay and loam to sink: %s; got %s and "
		+ "%s") % [str(want), str(densities), str(got)])


static func _test_sinks_into_water_with_own_sediment() -> Dictionary:
	## Sand over a cell of water carrying sand sediment sinks while the
	## water is a liquid there: the gate and the measure read the liquid
	## alone (ruling R63: carrier_amount >= LIQ_MIN_Q and density_q[sub] >
	## liquid_density; R55 read the liquid-owned mean, which the sediment
	## pulls up to (2^17 * 2^20 + 7 * 2^17 * 5 * 2^19) / 2^20 = 37 * 2^16 =
	## 2_424_832 in (a) and to 2_621_438 in (c), still under the sand's
	## 2_621_440). Each cell is full; the rows are [carrier_amount,
	## liquid_density] and the pass's result. (a) Water ONE / 8 = 131_072 =
	## LIQ_MIN_Q with sand sediment 7 * ONE / 8 = 917_504: the carrier is at
	## the gate and the water's 1_048_576 is under the sand's density: the
	## whole portion is handed off, one request [3, sand, KIND_SEDIMENT,
	## ONE, 480_048]. (b) The gate's boundary: water 131_071 with sand
	## sediment 917_505: the carrier is LIQ_MIN_Q - 1, no sink; the cell is
	## full and holds no powder to sink through, so the sand stays. (c) One
	## quantum of water with sand sediment ONE - 1: carrier 1, no sink (R55
	## sank it: liquid_amount ONE and the mean under the sand's density).
	## (d) Sand sediment ONE alone: no liquid (carrier 0, liquid_density
	## 0), no sink, and the full cell (room-taking density 2_621_440)
	## blocks the sand. In (b) to (d) the sediment rests or moves on before
	## the sand can follow (R63's cost).
	## Break: gate on liquid_amount ((b) and (c) hand off, and (d) too, the
	## density of no liquid reading 0); gate from LIQ_MIN_Q + 1 ((a)
	## stays); compare with the densest liquid-owned portion ((a) stays).
	var p := H.make_props()
	var cells := [
		[[H.WATER, ONE / 8, LIQUID], [H.SAND, 7 * ONE / 8, LIQUID]],
		[[H.WATER, 131_071, LIQUID], [H.SAND, 917_505, LIQUID]],
		[[H.WATER, 1, LIQUID], [H.SAND, ONE - 1, LIQUID]],
		[[H.SAND, ONE, LIQUID]],
	]
	var measures := []
	var got := []
	for rows: Array in cells:
		var w := CellWorld.new(1, 1)
		for row: Array in rows:
			w.add_portion(0, int(row[0]), int(row[1]), int(row[2]))
		measures.append([w.carrier_amount(0, p), w.liquid_density(0, p), w.room(0)])
		got.append(_onto(p, H.SAND, rows))
	var request := [[3, H.SAND, CellWorld.KIND_SEDIMENT, ONE, 480_048]]
	var grain := [[H.SAND, ONE, POWDER]]
	var want := [
		[request, [], 0, cells[0], 1_000_000, 0, 0, 0, 1],
		[[], grain, 480_048, cells[1], 1_000_000, 0, 0, 1, 0],
		[[], grain, 480_048, cells[2], 1_000_000, 0, 0, 1, 0],
		[[], grain, 480_048, cells[3], 1_000_000, 0, 0, 1, 0],
	]
	var measures_want := [[131_072, 1_048_576, 0], [131_071, 1_048_576, 0], [1, 1_048_576, 0], [0, 0, 0]]
	var ok := measures == measures_want and got == want
	return H.result("powder_sinks_into_water_with_own_sediment", ok,
		("expected the cells' [carrier_amount, liquid_density, room] %s and, as [requests, source slots, its "
		+ "energy, target slots, its energy, the two carries, settled, changed chunks], sand to sink into water "
		+ "LIQ_MIN_Q carrying its sediment and to stay over water 131_071, one quantum and none: %s; got %s and "
		+ "%s") % [str(measures_want), str(want), str(measures), str(got)])


static func _test_no_sink_full_cell_swaps() -> Dictionary:
	## A powder that does not sink into a full liquid cell is judged by the
	## full-cell rule, as against any other full cell (rulings R55, R63):
	## sand ONE over mercury ONE / 8 with ash powder 7 * ONE / 8. The cell
	## holds liquid (131_072 = LIQ_MIN_Q) but the sand is lighter than that
	## liquid (mercury, 14_155_776), so nothing is handed off; the cell
	## has no room; its room-taking density is (131_072 * 14_155_776 >> 20 =
	## 1_769_472) + (917_504 * 524_288 >> 20 = 458_752) = 2_228_224, under
	## the sand's 2_621_440, and it holds a lighter powder, so f =
	## mul_div(2_621_440 - 2_228_224, ONE, 2_621_440) = 393_216 * 2 / 5 =
	## 157_286 (floor of 157_286.4) and the increment is (157_286 * 65_536)
	## >> 20 = 9_830. The carry reads 3 * 9_830 = 29_490 after tick 0 and
	## 58_980 after tick 1 with nothing moved (the cell settled, its chunk
	## marked for the carry); substep 0 of tick 2 brings it to 68_810 >=
	## POS_ONE and the sand swaps min(ONE, 917_504) = 917_504 with the ash:
	## (0,2) holds sand 131_072 and ash 917_504, (0,3) mercury 131_072 and
	## sand 917_504 as powder, and the remainder 68_810 - 65_536 = 3_274 the
	## bottom row inherits is zeroed by the rest rule. The energies after
	## the swap are not pinned here (powder_partial_swap pins a swap's
	## shares); their sum is the 1_480_048 the two cells started with. No
	## request in any tick.
	## Break: hand off into any liquid at or above LIQ_MIN_Q in _move (a
	## request of ONE at tick 2); keep the old test in _speed_factor alone (f
	## is ONE and the swap happens in substep 0 of tick 0).
	var p := H.make_props()
	var cell := [[H.MERCURY, ONE / 8, LIQUID], [H.ASH, 7 * ONE / 8, POWDER]]
	var got := [_onto(p, H.SAND, cell, 1), _onto(p, H.SAND, cell, 2), _onto(p, H.SAND, cell, 3)]
	var swapped: Array = got[2]
	var energy_sum: int = swapped[2] + swapped[4]
	swapped[2] = -1
	swapped[4] = -1
	var grain := [[H.SAND, ONE, POWDER]]
	var want := [
		[[], grain, 480_048, cell, 1_000_000, 29_490, 0, 1, 1],
		[[], grain, 480_048, cell, 1_000_000, 58_980, 0, 1, 1],
		[[], [[H.SAND, 131_072, POWDER], [H.ASH, 917_504, POWDER]], -1,
			[[H.MERCURY, 131_072, LIQUID], [H.SAND, 917_504, POWDER]], -1, 0, 0, 0, 1],
	]
	return H.result("powder_no_sink_full_cell_swaps", got == want and energy_sum == 1_480_048,
		("expected, as [requests, source slots, its energy, target slots, its energy, the two carries, settled, "
		+ "changed chunks] after 1, 2 and 3 ticks (the energies of the third replaced by -1, their sum "
		+ "1480048), sand to sink through the ash of a mercury cell by the full-cell rule: %s; got %s, sum %d") % [
			str(want), str(got), energy_sum])


static func _w1_run(w: CellWorld, p: CellProps, on: bool, reverse: bool = false) -> PowderPass:
	## One tick (index 0) of a fresh pass over w, every chunk awake
	## (H.awake), rule W1 set by on and the units' order by reverse; returns
	## the pass for its walked_chunks.
	var pp := PowderPass.new()
	pp.pass_by_empty = on
	pp.reverse_units = reverse
	pp.run(w, p, H.awake(w), 0)
	return pp


static func _test_walked_chunks_count() -> Dictionary:
	## Rule W1's count (design E3): walked_chunks is, over a run's
	## FALL_SUBSTEPS = 3 substeps, the chunks the rest rule walked. A 24x16
	## world of air ONE at ambient has (24 + 7) / 8 = 3 by (16 + 7) / 8 = 2
	## = 6 chunks, every one awake (H.awake). With no powder-owned slot and
	## every fall carry 0, _find_holders flags no chunk, so the run walks
	## none: 0. With pass_by_empty false the flags are all 1 and the rest
	## rule walks the six active chunks in each substep: 6 * 3 = 18. With
	## sand ONE at (0, 15) on the bottom row, which has no exit (the cell
	## below is off the grid: f 0 straight down, and both diagonal targets
	## are -1), the grain's chunk (15 / 8) * 3 + 0 / 8 = 3 is flagged by its
	## powder-owned slot at each substep's head and no chunk else is, so
	## the run walks 1 * 3 = 3. Each world's hash equals that of the same
	## scene run with the rule off. Break: _find_holders fills the flags
	## with 1 with the rule on (the first count reads 18).
	var p := H.make_props()
	var w := CellWorld.new(24, 16)
	H.fill_air(w, p)
	var w_off := CellWorld.new(24, 16)
	H.fill_air(w_off, p)
	var w_sand := CellWorld.new(24, 16)
	_sand(w_sand, 0, 15)
	H.fill_air(w_sand, p)
	var w_sand_off := CellWorld.new(24, 16)
	_sand(w_sand_off, 0, 15)
	H.fill_air(w_sand_off, p)
	var pp := _w1_run(w, p, true)
	var pp_off := _w1_run(w_off, p, false)
	var pp_sand := _w1_run(w_sand, p, true)
	_w1_run(w_sand_off, p, false)
	var ok := (pp.walked_chunks == 0 and pp_off.walked_chunks == 18 and pp_sand.walked_chunks == 3
		and w.state_hash() == w_off.state_hash() and w_sand.state_hash() == w_sand_off.state_hash())
	var msg := ("expected walked_chunks 0 (air), 18 (air, the rule off) and 3 (the grain at (0,15)), and each "
		+ "hash equal to its off run's; got %d, %d, %d, hashes equal %s and %s") % [pp.walked_chunks,
			pp_off.walked_chunks, pp_sand.walked_chunks, str(w.state_hash() == w_off.state_hash()),
			str(w_sand.state_hash() == w_sand_off.state_hash())]
	return H.result("powder_walked_chunks_count", ok, msg)


static func _entry_scene(ht: int, carry: int, p: CellProps, y: int = 7) -> CellWorld:
	## An 8 x ht world of air ONE at ambient with sand ONE at (3, y), (3, 7)
	## being the lowest row of chunk row 0, whose fall_carry is preset to
	## carry.
	var w := CellWorld.new(8, ht)
	_sand(w, 3, y)
	H.fill_air(w, p)
	w.fall_carry[w.idx(3, y)] = carry
	return w


static func _test_entry_into_empty_chunk_rest_rule() -> Dictionary:
	## Rule W1 (design E2; L12): a grain entering a chunk that held nothing
	## at the substep's head flags it, so the rest rule walks it that
	## substep. Sand ONE at (3, 5) under air, its fall_carry preset to
	## POS_ONE - 1 = 65_535 (ledger ruling PS-R13: the plan's first preset,
	## POS_ONE - 2 * inc - 1 at (3, 7), is -65_537, a carry no world holds).
	## inc, the carry a full grain of sand gains a substep falling through
	## air: the cell below holds air alone, which takes no room, so room =
	## ONE > 0 and _speed_factor gives f = ONE; _advance's inc = (ONE *
	## POS_ONE) >> FRAC_SHIFT = (2^20 * 2^16) >> 20 = 2^16 = 65_536 =
	## POS_ONE. Substep 0: the carry 65_535 + 65_536 = 131_071 >= POS_ONE,
	## the grain enters (3, 6), which inherits 131_071 - 65_536 = 65_535 =
	## POS_ONE - 1, and (3, 5) carries 0. It moves one cell and not two:
	## the vertical phase walks the column bottom up, so (3, 6) was walked
	## before the grain arrived, and the arrival is fed (_fed), so the
	## diagonal phase skips it; the carry grows once a substep. Substep 1
	## the same, into (3, 7) with 65_535; substep 2, the tick's third, the
	## same across the chunk border into (3, 8) with 65_535, (3, 7)
	## carrying 0. (3, 8) lies in chunk 1 (rows 8 on), which at the heads
	## of all three substeps holds no powder-owned slot and no carry (the
	## grain is at (3, 5), (3, 6), (3, 7), in chunk 0), so its flag is 0
	## there and only the entry in substep 2 sets it. walked_chunks with
	## the rule on: chunk 0 alone in substeps 0 and 1, chunks 0 and 1 in
	## substep 2: 1 + 1 + 2 = 4; with the rule off 2 * 3 = 6. Scene A, 8x9
	## (chunk 1 is row 8 alone): (3, 8) is the bottom row, no exit, so the
	## rest rule clears the remainder, fall_carry 0, and marks the cell,
	## which the entry's own _mark has marked already: changed[1] == 1 in
	## both scenes is set by the entry, and the carry, 0 against 65_535, is
	## what shows the rest rule's work. Scene B, 8x16: (3, 9) below holds
	## air, an exit, so the remainder is kept: POS_ONE - 1 = 65_535. In both
	## the grain ends the tick at (3, 8) (one that crossed in an earlier
	## substep would have gone on below it in scene B). Every chunk awake
	## (H.awake), one tick; in each scene four runs, the rule on and off,
	## the units forward and reversed, with these values and equal hashes.
	## Break: a grain's entry does not set its chunk's flag (scene A keeps
	## POS_ONE - 1).
	var p := H.make_props()
	var inc := (ONE * POS) >> FixedMath.FRAC_SHIFT
	var got := []
	var hashes := []
	for scene: int in [9, 16]:
		var first := 0
		var same := true
		for bits: int in [1, 3, 0, 2]:
			var w := _entry_scene(scene, POS - 1, p, 5)
			var s := H.awake(w)
			var pp := PowderPass.new()
			pp.pass_by_empty = (bits & 1) == 1
			pp.reverse_units = (bits & 2) == 2
			pp.run(w, p, s, 0)
			got.append([w.fall_carry[w.idx(3, 8)], 1 if _grain_at(w, 3, 8) else 0, _powder_portions(w),
				s.changed[1], pp.walked_chunks])
			if bits == 1:
				first = w.state_hash()
			same = same and w.state_hash() == first
		hashes.append(1 if same else 0)
	var a_on := [0, 1, 1, 1, 4]
	var a_off := [0, 1, 1, 1, 6]
	var b_on := [POS - 1, 1, 1, 1, 4]
	var b_off := [POS - 1, 1, 1, 1, 6]
	var want := [a_on, a_on, a_off, a_off, b_on, b_on, b_off, b_off]
	var ok := inc == 65_536 and inc == POS and got == want and hashes == [1, 1]
	var msg := ("expected inc 65536 = POS_ONE, [carry of (3,8), the grain at (3,8), powder portions, changed[1], "
		+ "walked_chunks] %s over the on, on reversed, off and off reversed runs of the 8x9 and 8x16 scenes, and "
		+ "equal hashes in each [1, 1]; got %d, %s, %s") % [str(want), inc, str(got), str(hashes)]
	return H.result("powder_entry_into_empty_chunk_rest_rule", ok, msg)


static func _test_stale_carry_in_empty_chunk_cleared() -> Dictionary:
	## Rule W1 (design E2): a chunk with a fall carry and no powder is
	## flagged by the carry and walked by the rest rule. A 16x8 world of
	## air ONE at ambient, (16 + 7) / 8 = 2 chunks in one row, with
	## fall_carry 1234 at (10, 3), in chunk 10 / 8 = 1, and no powder; every
	## chunk awake (H.awake), one tick. Substep 0: no slot is powder-owned;
	## fall_carry.count(0) = 127 differs from the 128 cells, so the carries
	## are walked and chunk 1 is flagged. Its columns hold air alone, so the
	## two phases write nothing; the rest rule walks chunk 1 alone and finds
	## (10, 3) with a carry and no exit (_has_exit is false for a cell with
	## no powder): its carry becomes 0 and the cell is marked, changed [0,
	## 1]. Substeps 1 and 2: no powder and every carry 0, so no chunk is
	## flagged and none walked: walked_chunks 1. The run with the rule off
	## (2 * 3 = 6 walks) ends at the same hash. Break: the flag found from
	## the owners alone.
	var p := H.make_props()
	var w := CellWorld.new(16, 8)
	H.fill_air(w, p)
	w.fall_carry[w.idx(10, 3)] = 1234
	var w_off := CellWorld.new(16, 8)
	H.fill_air(w_off, p)
	w_off.fall_carry[w_off.idx(10, 3)] = 1234
	var sleep := H.awake(w)
	var pp := PowderPass.new()
	pp.run(w, p, sleep, 0)
	_w1_run(w_off, p, false)
	var ok := (w.fall_carry[w.idx(10, 3)] == 0 and sleep.changed == PackedInt32Array([0, 1])
		and pp.walked_chunks == 1 and w.state_hash() == w_off.state_hash())
	var msg := ("expected the carry of (10,3) 0, changed [0, 1], walked_chunks 1 and the off run's hash; got %d, "
		+ "%s, %d, hashes equal %s") % [w.fall_carry[w.idx(10, 3)], str(sleep.changed), pp.walked_chunks,
			str(w.state_hash() == w_off.state_hash())]
	return H.result("powder_stale_carry_in_empty_chunk_cleared", ok, msg)


static func _test_chunk_emptied_in_first_substep() -> Dictionary:
	## Rule W1 (design E2, risk 3): the flags are found again at every
	## substep's head, so a chunk the grain left is passed by from the next
	## substep on. An 8x16 world with sand ONE at (3, 7) under air
	## (_entry_scene, chunks 0 and 1) with the carry preset to POS_ONE - 1 =
	## 65_535; inc = 65_536 as derived in
	## powder_entry_into_empty_chunk_rest_rule. Substep 0:
	## 65_535 + 65_536 = 131_071 >= POS_ONE, the grain enters (3, 8) with
	## 131_071 - 65_536 = 65_535, flagging chunk 1; the rest rule walks
	## chunks 0 (flagged at the head) and 1: 2. Substeps 1 and 2: chunk 0
	## holds no powder and (3, 7) carries 0, so only chunk 1 is flagged; the
	## grain steps to (3, 9) and (3, 10), each time with 65_535; the rest
	## rule walks chunk 1 alone: 1 + 1. So after the first tick
	## walked_chunks = 2 + 1 + 1 = 4, against 2 * 3 = 6 with the rule off.
	## Three ticks, H.awake before the first and begin_tick before each
	## later one (tick 1 marked both chunks, so both are active in tick 2),
	## the grain reaching (3, 13) and then (3, 15); four runs, the rule on
	## and off, the units forward and reversed: the hash and settled after
	## every tick are equal across the four. Break (the test is not
	## vacuous): the flags found once a run (the count reads 6).
	var p := H.make_props()
	var first_hashes := PackedInt64Array()
	var first_settled := []
	var equal := PackedInt32Array()
	var walked := PackedInt32Array()
	for bits: int in [1, 3, 0, 2]:
		var w := _entry_scene(16, POS - 1, p)
		var s := H.awake(w)
		var pp := PowderPass.new()
		pp.pass_by_empty = (bits & 1) == 1
		pp.reverse_units = (bits & 2) == 2
		var hashes := PackedInt64Array()
		var settled := []
		for t in range(3):
			if t > 0:
				s.begin_tick()
			pp.run(w, p, s, t)
			if t == 0:
				walked.append(pp.walked_chunks)
			hashes.append(w.state_hash())
			settled.append(w.settled.duplicate())
		if bits == 1:
			first_hashes = hashes
			first_settled = settled
		equal.append(1 if hashes == first_hashes and settled == first_settled else 0)
	var ok := walked == PackedInt32Array([4, 4, 6, 6]) and equal == PackedInt32Array([1, 1, 1, 1])
	var msg := ("expected walked_chunks after the first tick [4, 4, 6, 6] over the on, on reversed, off and off "
		+ "reversed runs and the hash and settled after each of 3 ticks equal across them [1, 1, 1, 1]; got %s, %s") % [
			str(walked), str(equal)]
	return H.result("powder_chunk_emptied_in_first_substep", ok, msg)


static func _test_pass_by_empty_pour_exact() -> Dictionary:
	## Rule W1 changes no result (Review Focus 2): the suite's
	## _pour_scenario, 30 ticks, 20 grains, mixed, at 24x16 (3 by 2 chunks)
	## and at 13x11, a world whose width and height are not multiples of
	## the chunk size ((13 + 7) / 8 = 2 by (11 + 7) / 8 = 2 chunks, the last
	## column of chunks 5 cells wide and the last row 3 high). At each size
	## six runs, each with a fresh pass: the rule on and off, each sleeping
	## and all awake, and the rule on with reverse_units, sleeping and all
	## awake. Across the runs of a size the hashes are equal and so is the
	## energy handed off. walked_chunks (the last tick's) of the four
	## forward on runs summed is below that of the four off runs: in each
	## run the rule walks a subset of the chunks the off run walks (the
	## same active chunks, those holding nothing passed by), so the on sum
	## is at most the off sum, and below it when some active chunk holds
	## nothing on a last tick. Break: _find_holders fills the flags with 1
	## with the rule on (the two sums are equal, 30 against 30).
	var equal := PackedInt32Array()
	var on_walked := 0
	var off_walked := 0
	for size: Vector2i in [Vector2i(24, 16), Vector2i(13, 11)]:
		var first_hash := 0
		var first_energy := 0
		for bits: int in [3, 1, 2, 0, 7, 5]:
			var pp := PowderPass.new()
			pp.pass_by_empty = (bits & 1) == 1
			pp.reverse_units = (bits & 4) == 4
			var r := _pour_scenario(size.x, size.y, 30, 20, true, pp, (bits & 2) == 2)
			var w: CellWorld = r["world"]
			var energy: int = r["handed_energy"]
			if bits == 3:
				first_hash = w.state_hash()
				first_energy = energy
			equal.append(1 if w.state_hash() == first_hash and energy == first_energy else 0)
			if bits == 3 or bits == 1:
				on_walked += pp.walked_chunks
			elif bits == 2 or bits == 0:
				off_walked += pp.walked_chunks
	var ok := equal == PackedInt32Array([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]) and on_walked < off_walked
	var msg := ("expected the hash and handed energy equal across the six runs of 24x16 and of 13x11 (twelve 1) "
		+ "and the forward on runs' walked_chunks summed below the off runs'; got %s, %d against %d") % [
			str(equal), on_walked, off_walked]
	return H.result("powder_pass_by_empty_pour_exact", ok, msg)


static func _test_second_world_resizes() -> Dictionary:
	## A pass handed a second world of another size (Review Focus 3): _holds
	## is sized to sleep.chunk_count in _find_holders, whenever that differs
	## from its size. One PowderPass runs the first five ticks of the 13x11
	## pour (_pour_scenario, 20 grains, mixed; 2 * 2 = 4 chunks), then those
	## of the 24x16 pour (3 * 2 = 6), then those of a new 13x11 pour (4
	## again), every chunk awake in all three (mark_all a tick); after each,
	## the world's hash equals that of the same pour run with a fresh pass.
	## Break: _holds sized at the pass's first world alone (the second pour
	## reads past its end).
	var pp := PowderPass.new()
	var agree := PackedInt32Array()
	for size: Vector2i in [Vector2i(13, 11), Vector2i(24, 16), Vector2i(13, 11)]:
		var a := _pour_scenario(size.x, size.y, 5, 20, true, pp, false)
		var b := _pour_scenario(size.x, size.y, 5, 20, true, PowderPass.new(), false)
		var wa: CellWorld = a["world"]
		var wb: CellWorld = b["world"]
		agree.append(1 if wa.state_hash() == wb.state_hash() else 0)
	var ok := agree == PackedInt32Array([1, 1, 1])
	var msg := "expected the worlds of the reused pass and of fresh passes equal after 13x11, 24x16 and 13x11 [1, 1, 1]; got %s" % [
		str(agree)]
	return H.result("powder_second_world_resizes", ok, msg)


static func _rest_scene(p: CellProps) -> CellWorld:
	## A 24x16 world of air ONE at ambient with sand ONE at rest at (0, 15),
	## the scene of powder_walked_chunks_count.
	var w := CellWorld.new(24, 16)
	_sand(w, 0, 15)
	H.fill_air(w, p)
	return w


static func _slept(w: CellWorld, mark_grain: bool) -> ChunkSleep:
	## A sleeper of w brought to rest: ChunkSleep.new marks every chunk
	## (mark_all), the first begin_tick makes every chunk active and clears
	## the marks, the second finds none and makes every chunk asleep. With
	## mark_grain the grain's cell (0, 15) is then marked and a third
	## begin_tick makes its chunk and that chunk's neighbours active.
	var s := ChunkSleep.new(w.width, w.height)
	s.begin_tick()
	s.begin_tick()
	if mark_grain:
		s.mark_cell(w.idx(0, 15))
		s.begin_tick()
	return s


static func _test_no_search_at_rest() -> Dictionary:
	## Rule W1's search is made only while some chunk is active (L4 as
	## amended by ledger ruling PS-R21; L3's holder_searches). The scene of
	## powder_walked_chunks_count: a 24x16 world, (24 + 7) / 8 = 3 by
	## (16 + 7) / 8 = 2 = 6 chunks, of air ONE at ambient with sand ONE at
	## (0, 15) on the bottom row, which has no exit (the cell below is off
	## the grid and both diagonal targets are -1): at rest. One run, tick 0,
	## a fresh pass in each case. (a) Every chunk asleep (_slept, active
	## [0, 0, 0, 0, 0, 0]): no walk reads a flag, so none of the
	## FALL_SUBSTEPS = 3 substeps makes a search: holder_searches 0; the rest
	## rule walks no chunk: walked_chunks 0; and nothing is written: the
	## world's state_hash() after the run equals the one before it. (b) The
	## grain's cell marked before the last begin_tick: its chunk is
	## (15 / 8) * 3 + 0 / 8 = 3, at chunk column 0 and row 1, whose
	## neighbours within the grid are chunks 0, 1 and 4, so active is
	## [1, 1, 0, 1, 1, 0]; the run calls neither begin_tick nor mark_all,
	## the only writers of active, so a chunk is active at the head of each
	## substep and each makes one search: 1 * FALL_SUBSTEPS = 3. (c) As (b)
	## with pass_by_empty false: the off road fills every flag with 1 and
	## makes no search: 0. Break: the skip's line out of _find_holders ((a)
	## reads 3).
	var p := H.make_props()
	var w_a := _rest_scene(p)
	var s_a := _slept(w_a, false)
	var before := w_a.state_hash()
	var pp_a := PowderPass.new()
	pp_a.run(w_a, p, s_a, 0)
	var w_b := _rest_scene(p)
	var s_b := _slept(w_b, true)
	var pp_b := PowderPass.new()
	pp_b.run(w_b, p, s_b, 0)
	var w_c := _rest_scene(p)
	var s_c := _slept(w_c, true)
	var pp_c := PowderPass.new()
	pp_c.pass_by_empty = false
	pp_c.run(w_c, p, s_c, 0)
	var asleep := PackedInt32Array([0, 0, 0, 0, 0, 0])
	var woken := PackedInt32Array([1, 1, 0, 1, 1, 0])
	var ok := (s_a.active == asleep and pp_a.holder_searches == 0 and pp_a.walked_chunks == 0
		and w_a.state_hash() == before and s_b.active == woken and pp_b.holder_searches == 3
		and s_c.active == woken and pp_c.holder_searches == 0)
	var msg := ("expected (a) active %s, holder_searches 0, walked_chunks 0 and the hash unchanged; (b) active %s, "
		+ "holder_searches 3; (c) the same active, holder_searches 0; got (a) %s, %d, %d, unchanged %s; (b) %s, %d; "
		+ "(c) %s, %d") % [str(asleep), str(woken), str(s_a.active), pp_a.holder_searches, pp_a.walked_chunks,
			str(w_a.state_hash() == before), str(s_b.active), pp_b.holder_searches, str(s_c.active),
			pp_c.holder_searches]
	return H.result("powder_no_search_at_rest", ok, msg)


static func _walks_world(p: CellProps) -> CellWorld:
	## The scene of powder_walks_are_the_reference_walks: 21 by 13 (3 by 2
	## chunks of 8: chunk columns x 0-7, 8-15 and 16-20, five wide; chunk
	## rows y 0-7 and 8-12, five high; chunk c = cy * 3 + cx), air ONE at
	## ambient in every open cell, and laid by hand:
	## walls (iron) at (0, 6), (1, 6), (6, 7), (7, 7), (8, 3), (8, 4),
	## (9, 4), (10, 3), (10, 4), (13, 3), (14, 6), (15, 6), (8, 11),
	## (9, 11), (14, 11), (14, 12), (15, 12), (16, 12), and W = (2, 4), a
	## wall cell holding sand ONE;
	## S0 = (0, 0), sand ONE on the wall (0, 1), beside S1 = (1, 0), sand
	## ONE over the air of (1, 1): S1 falls into (1, 1) in the vertical
	## phase of tick 0 k 0, so in pair (0, 1) S0's target is full and S0
	## stays (were row 0 left out of the vertical phase, S0, the left side,
	## would roll into (1, 1) first and S1 stay over it);
	## sand ONE at G2 = (2, 2) over G1 = (2, 3) on W; RR = (10, 2) on a
	## wall; SR = (15, 3) in the air above the wall (15, 6); B = (7, 6) on
	## the walls (6, 7) and (7, 7); SG = (18, 2) in the air of chunk 2;
	## (7, 9) in the air of chunk 3; (8, 10) on the walls (8, 11), (9, 11);
	## Ga = (6, 3) on the wall (6, 4) under Gb = (6, 2), beside Gc = (7, 2)
	## on the wall (7, 3), with (7, 4) air: in pair (6, 7) at tick 0 k 0 Ga
	## rolls into (7, 4), then in row 2 the left side Gb steps straight down
	## into (6, 3) before the right side's turn, and Gc, whose target is
	## (6, 3), stays (walked right side first, Gc would take (6, 3) and Gb
	## stay); the wall (7, 3) also keeps Q' from rolling its rest away at
	## k 1, so the uncompacted amount-0 slot of Q' outlives tick 0; Gl =
	## (10, 8) on the wall (10, 9) under Gh = (10, 7), across the border of
	## chunk rows 1 and 0: in pair (10, 11) at tick 0 k 0 Gl, of chunk row 1,
	## rolls into (11, 9) before Gh, of chunk row 0, steps straight down
	## into (10, 8) (walked top down, Gh would roll into (11, 8));
	## the heap over columns 11 to 13: sand at (11, 12), (12, 11), (12, 12),
	## ash ONE at (11, 11), (13, 10), (13, 11) and at (15, 11), with (13, 12)
	## air: in the vertical phase of tick 0 k 0 column 13, walked bottom up,
	## lets (13, 11) fall into the grid's last row and (13, 10) into (13, 11)
	## behind it, so in pair (12, 13) (12, 11), over the sand (12, 12), has
	## f 838_860 toward the ash now in (13, 12) and does not roll (without
	## that fall it would roll whole into (13, 12), air); and (13, 11) holds
	## ash ONE when the ash of X' is stepped at k 1 (pair (13, 14)), so that
	## ash has f 0 toward it, as toward (15, 11) at k 0 and k 2 (X''s sand
	## then swaps ONE / 2 into (13, 11), its carry 52_428 + 52_428 = 104_856
	## at or above POS_ONE, and at k 2's vertical phase that sand swaps on
	## into (13, 12));
	## and X = (11, 10) and X' = (14, 10) each [ash ONE / 2, sand ONE / 2,
	## air], X' on the wall (14, 11);
	## R = (0, 5) and R' = (9, 3), each [ash ONE / 2, air] on a wall with
	## both diagonal cells below walls; Q = (0, 4) over R and Q' = (8, 2) on
	## the wall (8, 3) beside R', each [ash amount 0 (powder-owned, solvent
	## -1, left uncompacted), air, sand ONE]; T = (5, 1) in the air and
	## RL = (13, 2) on a wall, each [ash ONE / 2, air, sand ONE / 2]; D =
	## (11, 6) in the air, [water ONE (liquid), sand ONE / 4 powder-owned
	## dissolved in slot 0 (solvent 0), air]. Every cell at ambient for
	## what it holds.
	var w := CellWorld.new(21, 13)
	for v: Vector2i in [Vector2i(0, 6), Vector2i(1, 6), Vector2i(6, 7), Vector2i(7, 7), Vector2i(8, 3),
			Vector2i(8, 4), Vector2i(9, 4), Vector2i(10, 3), Vector2i(10, 4), Vector2i(13, 3), Vector2i(14, 6),
			Vector2i(15, 6), Vector2i(8, 11), Vector2i(9, 11), Vector2i(14, 11), Vector2i(14, 12),
			Vector2i(15, 12), Vector2i(16, 12), Vector2i(6, 4), Vector2i(7, 3), Vector2i(10, 9),
			Vector2i(0, 1), Vector2i(2, 4)]:
		_wall(w, v.x, v.y)
	w.add_portion(w.idx(2, 4), H.SAND, ONE, POWDER)
	for v: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 2), Vector2i(2, 3), Vector2i(10, 2),
			Vector2i(15, 3), Vector2i(7, 6),
			Vector2i(18, 2), Vector2i(7, 9), Vector2i(8, 10), Vector2i(6, 2), Vector2i(7, 2), Vector2i(6, 3),
			Vector2i(10, 7), Vector2i(10, 8), Vector2i(11, 12), Vector2i(12, 11), Vector2i(12, 12)]:
		_sand(w, v.x, v.y)
	for v: Vector2i in [Vector2i(11, 11), Vector2i(13, 10), Vector2i(13, 11), Vector2i(15, 11)]:
		_ash(w, v.x, v.y)
	for v: Vector2i in [Vector2i(0, 5), Vector2i(9, 3), Vector2i(5, 1), Vector2i(13, 2)]:
		_ash(w, v.x, v.y, ONE / 2)
	for v: Vector2i in [Vector2i(11, 10), Vector2i(14, 10)]:
		_ash(w, v.x, v.y, ONE / 2)
		_sand(w, v.x, v.y, ONE / 2)
	for v: Vector2i in [Vector2i(0, 4), Vector2i(8, 2)]:
		_ash(w, v.x, v.y)
		w.amount[w.idx(v.x, v.y) * CellWorld.SLOTS] = 0
	var d := w.idx(11, 6)
	w.add_portion(d, H.WATER, ONE, LIQUID)
	w.add_portion(d, H.SAND, ONE / 4, POWDER, 0)
	H.fill_air(w, p)
	for v: Vector2i in [Vector2i(5, 1), Vector2i(13, 2)]:
		_sand(w, v.x, v.y, ONE / 2)
		w.set_ambient(w.idx(v.x, v.y), p)
	for v: Vector2i in [Vector2i(0, 4), Vector2i(8, 2)]:
		_sand(w, v.x, v.y)
		w.set_ambient(w.idx(v.x, v.y), p)
	return w


static func _choice(w: CellWorld, p: CellProps, cell: int, below: int, target: int, roll: bool) -> PackedInt32Array:
	## The step the laws give the cell's slots in a walk (CellWorld.is_powder,
	## PowderPass._speed_factor): each slot's f toward below and, in the
	## diagonal phase (roll), toward target where f below is 0. Returns
	## [chosen: the first is_powder slot whose f is above 0, -1 when none;
	## its f; its destination; zero: 1 when a powder-owned slot of solvent
	## -1 and amount 0 whose f is above 0 stands before the chosen one
	## (anywhere, when none is chosen); dissolved: the same for a
	## powder-owned slot of amount above 0 and solvent not -1; blocked: 1
	## when an is_powder slot of f 0 stands before the chosen one; powders:
	## the is_powder slots of the cell].
	var out := PackedInt32Array([-1, 0, -1, 0, 0, 0, 0])
	for s in range(w.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		var dst := below
		var f := PowderPass._speed_factor(w, p, cell, s, below)
		if roll and f == 0:
			dst = target
			f = PowderPass._speed_factor(w, p, cell, s, target)
		if w.is_powder(i):
			out[6] += 1
			if out[0] < 0 and f > 0:
				out[0] = s
				out[1] = f
				out[2] = dst
			elif out[0] < 0:
				out[5] = 1
		elif out[0] < 0 and w.owner[i] == POWDER and f > 0:
			if w.amount[i] == 0 and w.solvent[i] == -1:
				out[3] = 1
			elif w.amount[i] > 0 and w.solvent[i] != -1:
				out[4] = 1
	return out


static func _waits(w: CellWorld, p: CellProps, cell: int, below: int, target: int, roll: bool, sub: int) -> bool:
	## Whether the cell holds an is_powder slot of a substance other than
	## sub whose f (formed as _choice forms it) gives a carry increment
	## (f * POS_ONE) >> FRAC_SHIFT above 0.
	for s in range(w.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		if not w.is_powder(i) or w.substance[i] == sub:
			continue
		var f := PowderPass._speed_factor(w, p, cell, s, below)
		if roll and f == 0:
			f = PowderPass._speed_factor(w, p, cell, s, target)
		if (f * POS) >> FixedMath.FRAC_SHIFT > 0:
			return true
	return false


static func _holds_zero(w: CellWorld, cell: int) -> bool:
	## Whether the cell holds a powder-owned slot of solvent -1 and amount 0.
	for s in range(w.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		if w.owner[i] == POWDER and w.solvent[i] == -1 and w.amount[i] == 0:
			return true
	return false


static func _see(seen: PackedInt32Array, where: PackedStringArray, n: int, at: String) -> void:
	## Sets witness n, keeping where it was first seen.
	if seen[n] == 0:
		seen[n] = 1
		where[n] = at


static func _seen_before(w: CellWorld, p: CellProps, s: ChunkSleep, cell: int, below: int, target: int,
		roll: bool, at: String, seen: PackedInt32Array, where: PackedStringArray) -> PackedInt32Array:
	## The witnesses a walked cell's state shows before its step (the
	## indices of powder_walks_are_the_reference_walks, r 0 in the vertical
	## phase and 1 in the diagonal): 6 + r an amount-0 slot passed, 8 + r a
	## dissolved slot passed, 12 + r an is_powder slot of f 0 passed before
	## the chosen one; and, where the chosen portion's carry reaches POS_ONE
	## (fall_carry + ((f * POS_ONE) >> FRAC_SHIFT), _advance's rule), 0 a
	## fall, 1 a straight-down step in the diagonal phase, 2 a roll right, 3
	## a roll left, 20 and 21 a roll right or left into a chunk that is not
	## active. Returns [reached, chosen, its substance, its amount, whether
	## the cell holds an amount-0 slot, powders] for _seen_after.
	var r := 1 if roll else 0
	var ch := _choice(w, p, cell, below, target, roll)
	if ch[3] == 1:
		_see(seen, where, 6 + r, at)
	if ch[4] == 1:
		_see(seen, where, 8 + r, at)
	if ch[0] < 0:
		return PackedInt32Array([0, -1, -1, 0, 0, ch[6]])
	if ch[5] == 1:
		_see(seen, where, 12 + r, at)
	var i := cell * CellWorld.SLOTS + ch[0]
	var reached := w.fall_carry[cell] + ((ch[1] * POS) >> FixedMath.FRAC_SHIFT) >= POS
	if reached and not roll:
		_see(seen, where, 0, at)
	elif reached and ch[2] == below:
		_see(seen, where, 1, at)
	elif reached:
		var right := w.cell_x(ch[2]) > w.cell_x(cell)
		_see(seen, where, 2 if right else 3, at)
		if s.active[s.chunk_of(ch[2])] == 0:
			_see(seen, where, 20 if right else 21, at)
	return PackedInt32Array([1 if reached else 0, ch[0], w.substance[i], w.amount[i],
		1 if _holds_zero(w, cell) else 0, ch[6]])


static func _seen_after(w: CellWorld, p: CellProps, cell: int, below: int, target: int, roll: bool,
		pre: PackedInt32Array, at: String, seen: PackedInt32Array, where: PackedStringArray) -> void:
	## The witnesses a walked cell's step shows, from _seen_before's
	## record: 4 + r a portion of another substance left waiting with a
	## carry increment above 0 after the chosen one's carry reached POS_ONE
	## (the cell held two is_powder slots or more); 14 + r the chosen
	## portion left in part (its amount below what it was and above 0) by a
	## cell that holds an amount-0 slot.
	if pre[0] == 0:
		return
	var r := 1 if roll else 0
	if pre[5] >= 2 and _waits(w, p, cell, below, target, roll, pre[2]):
		_see(seen, where, 4 + r, at)
	var i := cell * CellWorld.SLOTS + pre[1]
	var left := w.amount[i]
	if pre[4] == 1 and w.owner[i] == POWDER and w.substance[i] == pre[2] and left > 0 and left < pre[3]:
		_see(seen, where, 14 + r, at)


static func _side_passed(o: PowderPass, w: CellWorld, p: CellProps, s: ChunkSleep, x: int, y: int, c: int,
		partner_x: int, roll: bool, at: String, seen: PackedInt32Array, where: PackedStringArray) -> void:
	## A cell (x, y) of a chunk c that a walk passes by (partner_x its
	## pair's other column in the diagonal phase): witness 18 + r when the
	## chunk is active (so its flag of rule W1 is 0); 16 + r when it is not
	## and the cell, open, holding slots and (in the diagonal phase) not
	## fed, has a portion the laws would step (_choice).
	var r := 1 if roll else 0
	if s.active[c] == 1:
		_see(seen, where, 18 + r, at)
		return
	var cell := w.idx(x, y)
	if w.count[cell] == 0 or w.mask[cell] == CellWorld.MASK_WALL or (roll and o._fed[cell] == 1):
		return
	var below := -1
	var target := -1
	if y + 1 < w.height:
		below = cell + w.width
		if roll:
			target = w.idx(partner_x, y + 1)
	if _choice(w, p, cell, below, target, roll)[0] >= 0:
		_see(seen, where, 16 + r, at)


static func _wall_seen(w: CellWorld, p: CellProps, cell: int, below: int, target: int, roll: bool, at: String,
		seen: PackedInt32Array, where: PackedStringArray) -> void:
	## Witness 10 + r: a wall cell holding a portion the laws would step
	## (_choice), which the walk passes by.
	if w.mask[cell] == CellWorld.MASK_WALL and w.count[cell] > 0 and _choice(w, p, cell, below, target, roll)[0] >= 0:
		_see(seen, where, 11 if roll else 10, at)


static func _observed_run(o: ReferencePowderPass, w: CellWorld, p: CellProps, s: ChunkSleep, tick: int,
		seen: PackedInt32Array, where: PackedStringArray) -> void:
	## PowderPass.run's statements (its counts aside) with the reference's
	## walks (ReferencePowderPass._fall_column, _roll_pair) written out,
	## each walked cell's step (o._fall_cell, o._roll_cell) between the
	## witnesses _seen_before and _seen_after look for, and each cell a walk
	## passes by looked at (_side_passed, _wall_seen): the witnesses of
	## powder_walks_are_the_reference_walks on the state each cell's step
	## meets.
	o._size_scratch(w.cell_count)
	o._moved.fill(0)
	for k in range(PowderPass.FALL_SUBSTEPS):
		var g := tick * PowderPass.FALL_SUBSTEPS + k
		o._fed.fill(0)
		o._find_holders(w, s)
		for u in range(w.width):
			var x := (w.width - 1 - u) if o.reverse_units else u
			var cx := x / CellWorld.CHUNK
			for cy in range(s.chunks_y - 1, -1, -1):
				var c := cy * s.chunks_x + cx
				var y1 := mini((cy + 1) * CellWorld.CHUNK, w.height)
				if s.active[c] == 0 or o._holds[c] == 0:
					for y in range(y1 - 1, cy * CellWorld.CHUNK - 1, -1):
						_side_passed(o, w, p, s, x, y, c, -1, false, "tick %d k %d (%d, %d)" % [tick, k, x, y], seen,
							where)
					continue
				for y in range(y1 - 1, cy * CellWorld.CHUNK - 1, -1):
					var cell := y * w.width + x
					var below := cell + w.width if y + 1 < w.height else -1
					var at := "tick %d k %d (%d, %d)" % [tick, k, x, y]
					if w.count[cell] == 0 or w.mask[cell] == CellWorld.MASK_WALL:
						_wall_seen(w, p, cell, below, -1, false, at, seen, where)
						continue
					var pre := _seen_before(w, p, s, cell, below, -1, false, at, seen, where)
					o._fall_cell(w, p, s, cell, below)
					_seen_after(w, p, cell, below, -1, false, pre, at, seen, where)
		var parity := g & 1
		var pairs := (w.width - parity) / 2
		for u in range(pairs):
			var pair := (pairs - 1 - u) if o.reverse_units else u
			_observed_pair(o, w, p, s, parity + 2 * pair, "tick %d k %d" % [tick, k], seen, where)
		o._rest(w, p, s)
	o._settle(w, s)
	w.sort_spawn_requests()


static func _observed_pair(o: ReferencePowderPass, w: CellWorld, p: CellProps, s: ChunkSleep, x0: int,
		when: String, seen: PackedInt32Array, where: PackedStringArray) -> void:
	## ReferencePowderPass._roll_pair's statements for the pair (x0, x0 + 1),
	## with _roll_cell's guard and its below and target written out around
	## each walked cell's step (o._roll_cell) and each side passed by looked
	## at; the witnesses as _observed_run gives them.
	var left_cx := x0 / CellWorld.CHUNK
	var right_cx := (x0 + 1) / CellWorld.CHUNK
	for cy in range(s.chunks_y - 1, -1, -1):
		var chunk_row := cy * s.chunks_x
		var left_awake := s.active[chunk_row + left_cx] == 1 and o._holds[chunk_row + left_cx] == 1
		var right_awake := s.active[chunk_row + right_cx] == 1 and o._holds[chunk_row + right_cx] == 1
		var y1 := mini((cy + 1) * CellWorld.CHUNK, w.height)
		for y in range(y1 - 1, cy * CellWorld.CHUNK - 1, -1):
			for side in range(2):
				var x := x0 + side
				var partner_x := x0 + 1 - side
				var at := "%s (%d, %d)" % [when, x, y]
				if not (left_awake if side == 0 else right_awake):
					_side_passed(o, w, p, s, x, y, chunk_row + (left_cx if side == 0 else right_cx), partner_x, true, at,
						seen, where)
					continue
				var cell := w.idx(x, y)
				var below := -1
				var target := -1
				if y + 1 < w.height:
					below = cell + w.width
					target = w.idx(partner_x, y + 1)
				if w.count[cell] == 0 or w.mask[cell] == CellWorld.MASK_WALL or o._fed[cell] == 1:
					_wall_seen(w, p, cell, below, target, true, at, seen, where)
					o._roll_cell(w, p, s, x, y, partner_x)
					continue
				var pre := _seen_before(w, p, s, cell, below, target, true, at, seen, where)
				o._roll_cell(w, p, s, x, y, partner_x)
				_seen_after(w, p, cell, below, target, true, pre, at, seen, where)


static func _walks_differ(wa: CellWorld, wb: CellWorld, sa: ChunkSleep, sb: ChunkSleep) -> String:
	## "" when the two worlds and sleepers are alike (PassSpeedHelpers.
	## worlds_differ) and the two spawn request lists equal; else what
	## differs.
	var what := P.worlds_differ(wa, wb, sa, sb)
	if what != "":
		return what
	if wa.spawn_requests != wb.spawn_requests:
		return "spawn_requests %s against %s" % [str(wa.spawn_requests), str(wb.spawn_requests)]
	return ""


static func _test_powder_walks_are_the_reference_walks() -> Dictionary:
	## Form F9 (round 2): the powder pass's two walks, _fall_column and
	## _roll_pair, each one loop that steps a cell's portions in place,
	## against ReferencePowderPass, the walks the round started from, on
	## copies of one scene. Scene: _walks_world, 21 by 13. Four sequences:
	## pass_by_empty (rule W1) true and false, each with reverse_units false
	## and true, the same settings in the product and the reference. Each
	## sequence: thirty ticks, tick index 0 up, each a begin_tick of every
	## world and every sleeper (new sleepers, so tick 0 has every chunk
	## active) and, for ticks 0 to 9, chunks 2 and 3 set asleep (active 0)
	## after it, as H.half_awake sets its flags; then one run of each pass.
	## Then the same two passes run on a second world, 24 by 16, air ONE at
	## ambient with sand ONE at (0, 15), the scene of
	## powder_walked_chunks_count (a sleeper of every chunk awake each),
	## beside a new PowderPass of the same settings on a third copy; and on
	## a third world, the swap world (_swap_world, 3 by 3), three runs, tick
	## index 0 to 2, a sleeper of every chunk awake each. After
	## every run the two worlds and sleepers are alike
	## (PassSpeedHelpers.worlds_differ) and the spawn request lists equal,
	## 4 * (30 + 1 + 3) = 136 runs compared. A third copy of the scene is run by a
	## second ReferencePowderPass whose run and walks are written out here
	## (_observed_run, _observed_pair), each walked cell's step its own
	## _fall_cell or _roll_cell; it is held to the reference after every
	## run, and before and after each step it reads the witnesses from the
	## state that step meets, by the laws (_choice: CellWorld.is_powder and
	## PowderPass._speed_factor; a carry reaches POS_ONE by _advance's rule,
	## fall_carry + ((f * POS_ONE) >> FRAC_SHIFT) >= POS_ONE). Parities: the
	## substep k of tick t has g = 3t + k, so the diagonal phase pairs
	## (x, x + 1) for even x at tick 0's k 0 and k 2 and tick 1's k 1, and
	## for odd x at tick 0's k 1 and tick 1's k 0 and k 2. f of a portion
	## toward air ONE is ONE (room ONE above 0); toward a full cell it is 0
	## unless lighter powder is there: sand over a full cell of ash, d =
	## (ONE * 524_288) >> 20 = 524_288 against rho 2_621_440, f =
	## mul_div(2_097_152, ONE, 2_621_440) = 838_860, an increment of
	## 838_860 >> 4 = 52_428 a substep; ash over ash, d 524_288 >= rho
	## 524_288, f 0; sand over sand, f 0. The witnesses, each 1 where first
	## seen (the message prints where, for the first sequence), r 0 for the
	## vertical phase and 1 for the diagonal:
	## [0] a fall's carry reaches POS_ONE: Q (0, 4) at tick 0 k 0, its sand
	## toward R, which holds ash ONE / 2: room ONE / 2, f ONE, carry 0 +
	## POS_ONE.
	## [1] a straight-down step in the diagonal phase: G2 (2, 2) at tick 0
	## k 0, pair (2, 3). Neither G1 nor G2 took a step in the vertical
	## phase (G1 over the wall W, f 0; G2 over G1, sand over sand, f 0), so
	## neither is fed; the pair walks row 3 before row 2, G1 rolls (witness
	## [2]) and (2, 3) holds air alone: G2's f straight down is ONE.
	## [2] a roll right: G1 (2, 3) at tick 0 k 0, f 0 toward the wall W
	## below, ONE toward (3, 4), air.
	## [3] a roll left: (11, 11), ash ONE of the heap, at tick 0 k 0, pair
	## (10, 11), right side: over the sand (11, 12), f 0; toward (10, 12),
	## air, ONE. (RL rolls left in the same phase, pair (12, 13).)
	## [4] and [5] a second powder slot left waiting: T (5, 1) at tick 0 k 0
	## (r 0): its first powder slot, ash ONE / 2, moves whole into (5, 2)
	## (room ONE), the cell is compacted to [air, sand ONE / 2], and the sand
	## toward (5, 2), now room ONE / 2, has f ONE: an increment above 0 the
	## walk does not give it. RL (13, 2) at tick 0 k 0 (r 1), pair (12, 13),
	## right side: the ash rolls whole into (12, 3) and the sand, f 0 below
	## (the wall), has f ONE toward (12, 3).
	## [6] and [7] an amount-0 slot passed: Q at tick 0 k 0 (r 0), its slot
	## 0, ash of amount 0, f ONE toward R; Q' (8, 2) at tick 0 k 0 (r 1),
	## pair (8, 9), left side, not fed (over the wall (8, 3) every f is 0 in
	## the vertical phase): its amount-0 slot has f 0 below and ONE toward
	## R' (9, 3), room ONE / 2.
	## [8] and [9] a dissolved slot passed: D (11, 6) at tick 0 k 0, in both
	## phases (pair (10, 11), right side; no is_powder slot, so not fed):
	## its sand ONE / 4 of solvent 0 has f ONE toward (11, 7), air.
	## [10] and [11] a wall cell holding a portion with a positive f: W
	## (2, 4) at tick 0 k 0, its sand toward (2, 5), air: ONE; both walks
	## pass it by.
	## [12] and [13] an is_powder slot of f 0 before the chosen one: X
	## (11, 10) at tick 0 k 0 (r 0): ash ONE / 2 over the ash (11, 11), f 0;
	## its sand, f 838_860 (an increment of 52_428, the carry below
	## POS_ONE). X' (14, 10) at tick 0 k 0 (r 1), pair (14, 15), left side,
	## not fed (over the wall (14, 11) every f is 0 in the vertical phase):
	## ash f 0 below and 0 toward the ash (15, 11); sand f 0 below and
	## 838_860 toward (15, 11).
	## [14] and [15] a portion left in part by a cell holding an amount-0
	## slot: Q at tick 0 k 0 (r 0): its sand ONE meets room ONE / 2 in R,
	## min(ONE, ONE / 2) moves and ONE / 2 stays; Q' at tick 0 k 0 (r 1):
	## its sand rolls ONE / 2 into R'.
	## [16] and [17] a chunk passed by asleep where a cell holds a portion
	## with a positive f: chunk 3 at tick 0 k 0, (7, 9), sand over air: f
	## ONE (column 7, r 0; pair (6, 7), r 1, not fed: no walk reaches chunk
	## 3).
	## [18] and [19] a chunk passed by awake for rule W1 (its flag 0): chunk
	## 5 (x 16 to 20, y 8 to 12) at tick 0 k 0, which holds no
	## powder-owned slot and no carry (its one wall, (16, 12), holds no
	## slot): column 16 (r 0), pair (16, 17) (r 1). With the rule off every
	## flag is 1, and a chunk is passed by only asleep: 0 in the two
	## sequences of the rule off.
	## [20] a roll right into a chunk not active: SR (15, 3) falls to
	## (15, 4) at tick 0 k 0 and to (15, 5), over the wall (15, 6), at k 1
	## (f ONE, carry 0 + POS_ONE each time; fed both times, so it takes no
	## diagonal step); at k 2 (pair (14, 15), right side) its target (14, 6)
	## is a wall; at tick 1 k 0, pair (15, 16), its chunk 1 awake and
	## chunk 2 set asleep, it rolls into (16, 6), f ONE.
	## [21] a roll left into a chunk not active: (8, 10) over the wall
	## (8, 11) at tick 0 k 1, pair (7, 8), right side (chunk 4 awake, chunk 3
	## set asleep): at k 0 its target (9, 11) was a wall; now (7, 11), air,
	## f ONE.
	## [22] a hand-off: RR (10, 2) rolls into (11, 3) at tick 0 k 0 and falls
	## to (11, 4) and (11, 5) at k 1 and k 2; at tick 1 k 0, toward D, it
	## sinks (carrier_amount ONE >= LIQ_MIN_Q, density 2_621_440 above
	## water's 1_048_576): f ONE, a spawn request behind tick 1's run.
	## second_world: in all four sequences the second world's run settles
	## the grain (settled 0 to 1, so the hash changes) and the product's
	## world equals the reference's and the new pass's.
	## the swap world: C = (1, 0) [ash ONE / 2, sand ONE / 2] over B = (1, 1),
	## sand ONE, between the walls (0, 1) and (2, 1), over [ash ONE, sand
	## ONE, ash ONE] on the bottom row, and air ONE in every open cell, all
	## at ambient. Tick 0 k 0: in the vertical phase no f is positive (C's ash
	## over the sand B and C's sand over it, B's sand over the sand (1, 2),
	## the bottom row's below -1); in pair (0, 1) B, the right side, has f 0
	## straight down and 838_860 toward the ash (0, 2), carry 52_428, and
	## C has f 0 toward its target, the wall (0, 1). k 1, pair (1, 2), B
	## the left side: carry 52_428 + 52_428 = 104_856 reaches POS_ONE and B
	## swaps its sand ONE with the ash ONE of (2, 2) (room 0, ash the
	## lighter), so B holds ash ONE; then C, row 0, not fed: its ash has f
	## 0 straight down (ash over ash) and toward the wall (2, 1); its sand,
	## the second slot, has f 838_860 straight down, toward the ash now in
	## B: carry 52_428 (the f of the slot's own substance; formed for slot
	## 0's ash it would be 0, and the target a wall, so C would not step).
	## k 2's vertical phase: C's sand reaches 104_856 and swaps ONE / 2 into
	## B. The rest rule at each substep's end keeps the two carries the
	## chain adds to (_rest clears a carry only where _has_exit is false):
	## behind k 0 B's 52_428 beside its sand's f 838_860 toward the ash
	## (0, 2), and behind k 1 C's 52_428 beside its sand's f 838_860
	## straight down toward the ash in B. Behind tick 0: C holds ash ONE
	## and no sand, B sand ONE / 2 (swap_ok, in each sequence).
	## Expected: no difference, 136 runs (124 and the swap world's 3 in
	## each sequence), the swap world 4 of 4, the second world 4 of 4, and the
	## witnesses twenty-three 1 in the two sequences of the rule on, and the
	## same with [18] and [19] 0 in the two of the rule off.
	## Break: the break behind the first move left out of the in-loop fall
	## (T's sand ONE / 2 then moves in the same substep too, and the worlds
	## part at tick 0 by state_hash).
	var p := H.make_props()
	var lists: Array[PackedInt32Array] = []
	var firsts := PackedStringArray()
	var where0 := PackedStringArray()
	var compared := 0
	var second_ok := 0
	var swap_ok := 0
	for on: bool in [true, false]:
		for reverse: bool in [false, true]:
			var wa := _walks_world(p)
			var wb := _walks_world(p)
			var wc := _walks_world(p)
			var sa := ChunkSleep.new(wa.width, wa.height)
			var sb := ChunkSleep.new(wb.width, wb.height)
			var sc := ChunkSleep.new(wc.width, wc.height)
			var hp := PowderPass.new()
			var ref := ReferencePowderPass.new()
			var obs := ReferencePowderPass.new()
			for each: PowderPass in [hp, ref, obs]:
				each.pass_by_empty = on
				each.reverse_units = reverse
			var seen := PackedInt32Array()
			seen.resize(W_COUNT)
			seen.fill(0)
			var where := PackedStringArray()
			where.resize(W_COUNT)
			var first := ""
			for tick in range(30):
				for w: CellWorld in [wa, wb, wc]:
					w.begin_tick()
				for s: ChunkSleep in [sa, sb, sc]:
					s.begin_tick()
					if tick < 10:
						s.active[2] = 0
						s.active[3] = 0
				hp.run(wa, p, sa, tick)
				ref.run(wb, p, sb, tick)
				_observed_run(obs, wc, p, sc, tick, seen, where)
				if wc.spawn_requests.size() > 0:
					_see(seen, where, 22, "tick %d" % tick)
				compared += 1
				var what := _walks_differ(wa, wb, sa, sb)
				if what == "":
					what = _walks_differ(wb, wc, sb, sc)
					if what != "":
						what = "the observed reference: " + what
				if what != "" and first == "":
					first = "tick %d: %s" % [tick, what]
			var w2a := CellWorld.new(24, 16)
			_sand(w2a, 0, 15)
			H.fill_air(w2a, p)
			var w2b := CellWorld.new(24, 16)
			w2b.copy_from(w2a)
			var w2c := CellWorld.new(24, 16)
			w2c.copy_from(w2a)
			var h0 := w2a.state_hash()
			var fresh := PowderPass.new()
			fresh.pass_by_empty = on
			fresh.reverse_units = reverse
			var s2a := H.awake(w2a)
			var s2b := H.awake(w2b)
			var s2c := H.awake(w2c)
			hp.run(w2a, p, s2a, 0)
			ref.run(w2b, p, s2b, 0)
			fresh.run(w2c, p, s2c, 0)
			compared += 1
			var what2 := _walks_differ(w2a, w2b, s2a, s2b)
			if what2 != "" and first == "":
				first = "the second world: %s" % what2
			if what2 == "" and _walks_differ(w2a, w2c, s2a, s2c) == "" and w2a.state_hash() != h0:
				second_ok += 1
			var w3a := _swap_world(p)
			var w3b := _swap_world(p)
			for tick in range(3):
				var s3a := H.awake(w3a)
				var s3b := H.awake(w3b)
				hp.run(w3a, p, s3a, tick)
				ref.run(w3b, p, s3b, tick)
				compared += 1
				var what3 := _walks_differ(w3a, w3b, s3a, s3b)
				if what3 != "" and first == "":
					first = "the swap world, tick %d: %s" % [tick, what3]
				if (tick == 0 and _powder_of(w3a, 1, 0, H.SAND) == 0 and _powder_of(w3a, 1, 0, H.ASH) == ONE
						and _powder_of(w3a, 1, 1, H.SAND) == ONE / 2):
					swap_ok += 1
			lists.append(seen)
			firsts.append(first if first != "" else "none")
			if where0.is_empty():
				where0 = where
	var all_on := PackedInt32Array()
	all_on.resize(W_COUNT)
	all_on.fill(1)
	var all_off := all_on.duplicate()
	all_off[18] = 0
	all_off[19] = 0
	var no_diff := firsts == PackedStringArray(["none", "none", "none", "none"])
	var ok := (no_diff and compared == 136 and second_ok == 4 and swap_ok == 4 and lists[0] == all_on
		and lists[1] == all_on and lists[2] == all_off and lists[3] == all_off)
	var msg := ("expected 136 runs compared with no difference, the second world [4 of 4], the swap world [4 of 4] "
		+ "and the witnesses %s (on), "
		+ "%s (off); got %d runs, differences (on, on reversed, off, off reversed) %s, second world %d of 4, "
		+ "swap world %d of 4, witnesses %s, %s, %s, %s; first seen (on): %s") % [str(all_on), str(all_off),
			compared, str(firsts), second_ok, swap_ok, str(lists[0]), str(lists[1]), str(lists[2]),
			str(lists[3]), str(where0)]
	return H.result("powder_walks_are_the_reference_walks", ok, msg)


static func _swap_world(p: CellProps) -> CellWorld:
	## The swap world of powder_walks_are_the_reference_walks, 3 by 3:
	## C = (1, 0) [ash ONE / 2, sand ONE / 2], B = (1, 1) sand ONE between
	## the walls (0, 1) and (2, 1), the bottom row ash ONE, sand ONE, ash
	## ONE; then air ONE in every open cell and every cell at ambient
	## (H.fill_air).
	var w := CellWorld.new(3, 3)
	_wall(w, 0, 1)
	_wall(w, 2, 1)
	_ash(w, 1, 0, ONE / 2)
	_sand(w, 1, 0, ONE / 2)
	_sand(w, 1, 1)
	_ash(w, 0, 2)
	_sand(w, 1, 2)
	_ash(w, 2, 2)
	H.fill_air(w, p)
	return w


static func _powder_of(w: CellWorld, x: int, y: int, sub: int) -> int:
	## The amount of the powder portion of sub in (x, y), 0 where there is
	## none.
	var cell := w.idx(x, y)
	var s := w.find_portion(cell, sub, POWDER)
	return 0 if s < 0 else w.amount[cell * CellWorld.SLOTS + s]


static func _walk_counts(pp: PowderPass, w: CellWorld, p: CellProps, on: bool) -> PackedInt32Array:
	## Two runs of the pass over w, each of tick index 0 with a new sleeper
	## of every chunk awake (H.awake), rule W1 set by on; returns
	## [fall_walks, roll_walks, settle_walks] behind the first run, then
	## behind the second.
	pp.pass_by_empty = on
	var counts := PackedInt32Array()
	for _n in range(2):
		pp.run(w, p, H.awake(w), 0)
		counts.append_array(PackedInt32Array([pp.fall_walks, pp.roll_walks, pp.settle_walks]))
	return counts


static func _test_powder_walks_count() -> Dictionary:
	## The counts of form F9 over rule W1's walks (round 2, R2-L5; ledger
	## ruling PS-R22): fall_walks, the column and chunk pairs _fall_column
	## walked; roll_walks, the pair and chunk-row pairs _roll_pair walked (a
	## side or both); settle_walks, the chunks _settle walked; each over a
	## run and set to 0 at its head. The three worlds of
	## powder_walked_chunks_count: 24 by 16, (24 + 7) / 8 = 3 by (16 + 7) /
	## 8 = 2 = 6 chunks of air ONE at ambient, every chunk awake (H.awake),
	## tick index 0, so the substeps' global indices 0, 1, 2 have parities
	## 0, 1, 0, with (24 - 0) / 2 = 12 pairs (x0 0, 2, ..., 22), (24 - 1) /
	## 2 = 11 (x0 1, 3, ..., 21; column 23 unpaired) and 12. Air, rule on:
	## no powder-owned slot and no carry, so _find_holders flags no chunk
	## and no walk goes on to a chunk's rows: [0, 0, 0]. Air, rule off:
	## every flag 1; the fall walks each of 24 columns through 2 chunk rows
	## in each of 3 substeps, 24 * 2 * 3 = 144; the roll walks each pair
	## through 2 chunk rows, (12 + 11 + 12) * 2 = 70; the settle walks the
	## 6 chunks once: [144, 70, 6]. The grain, sand ONE at (0, 15) on the
	## bottom row, rule on: it has no exit (below is off the grid and both
	## diagonal targets are -1), so nothing moves and no _mark flags another
	## chunk, and chunk (15 / 8) * 3 + 0 / 8 = 3 alone is flagged at each
	## substep's head. The fall walks columns 0 to 7 in chunk row 1, 8 a
	## substep, 24; the roll walks, in chunk row 1, the pairs with a side in
	## chunk column 0: at parity 0 x0 0, 2, 4, 6, and at parity 1 x0 1, 3,
	## 5 and 7 (the pair (7, 8) straddles chunk columns 0 and 1 and is
	## walked once, for its left side), 4 + 4 + 4 = 12; the settle walks
	## chunk 3: [24, 12, 1]. Each world's pass runs twice (tick index 0, a
	## new sleeper of every chunk awake each time); the second run meets
	## what the first did (the air is unchanged, the grain still at rest),
	## so it reads the same three counts: each is its last run's. A
	## ReferencePowderPass on the same three worlds overrides the two walks
	## that count, so it reads fall_walks and roll_walks 0; its _settle is
	## the product's, so settle_walks reads as the product's: [0, 0, 0],
	## [0, 0, 6] and [0, 0, 1], each twice.
	## Break: the fall's pass-by reading sleep.active alone (the grain's
	## world reads 144 for the fall: every chunk is walked).
	var p := H.make_props()
	var air := CellWorld.new(24, 16)
	H.fill_air(air, p)
	var air_off := CellWorld.new(24, 16)
	H.fill_air(air_off, p)
	var got := [_walk_counts(PowderPass.new(), air, p, true), _walk_counts(PowderPass.new(), air_off, p, false),
		_walk_counts(PowderPass.new(), _rest_scene(p), p, true)]
	var air_r := CellWorld.new(24, 16)
	H.fill_air(air_r, p)
	var air_off_r := CellWorld.new(24, 16)
	H.fill_air(air_off_r, p)
	var ref := [_walk_counts(ReferencePowderPass.new(), air_r, p, true),
		_walk_counts(ReferencePowderPass.new(), air_off_r, p, false),
		_walk_counts(ReferencePowderPass.new(), _rest_scene(p), p, true)]
	var want := [PackedInt32Array([0, 0, 0, 0, 0, 0]), PackedInt32Array([144, 70, 6, 144, 70, 6]),
		PackedInt32Array([24, 12, 1, 24, 12, 1])]
	var want_ref := [PackedInt32Array([0, 0, 0, 0, 0, 0]), PackedInt32Array([0, 0, 6, 0, 0, 6]),
		PackedInt32Array([0, 0, 1, 0, 0, 1])]
	var ok := got == want and ref == want_ref
	var msg := ("expected [fall_walks, roll_walks, settle_walks] behind each of two runs %s (air, air with the rule "
		+ "off, the grain at (0,15)) "
		+ "and %s for the reference; got %s and %s") % [str(want), str(want_ref), str(got), str(ref)]
	return H.result("powder_walks_count", ok, msg)


static func _air_world(p: CellProps, wd: int = 24, ht: int = 16) -> CellWorld:
	## A wd by ht world of air ONE at ambient in every cell.
	var w := CellWorld.new(wd, ht)
	H.fill_air(w, p)
	return w


static func _substeps_case(p: CellProps, sand: bool, awake: bool, head: bool, skip: bool,
		by_empty: bool) -> Array:
	## One run (tick index 0) of a new PowderPass and, beside it on its own
	## copy of the world and sleeper, of a new TimedPowderPass, both with
	## head_return head, skip_unheld skip and pass_by_empty by_empty, over a
	## 24x16 world of air (with sand, _rest_scene's grain at (0, 15)) under
	## a sleeper of every chunk awake (H.awake) or of every chunk asleep
	## (_slept). Returns [the pass's [substeps_begun, substeps_walked], the
	## double's, 1 when the two worlds' hashes are equal behind the runs
	## else 0, the sleeper's active_count() before the run].
	var got := []
	var hashes := PackedInt64Array()
	var active := -1
	for pp: PowderPass in [PowderPass.new(), TimedPowderPass.new()]:
		pp.head_return = head
		pp.skip_unheld = skip
		pp.pass_by_empty = by_empty
		var w := _rest_scene(p) if sand else _air_world(p)
		var s := H.awake(w) if awake else _slept(w, false)
		active = s.active_count()
		pp.run(w, p, s, 0)
		got.append(PackedInt32Array([pp.substeps_begun, pp.substeps_walked]))
		hashes.append(w.state_hash())
	return [got[0], got[1], 1 if hashes[0] == hashes[1] else 0, active]


static func _test_substeps_count() -> Dictionary:
	## The counts of rules W6 and W7 (design 2026-12-28, section 16.4):
	## substeps_begun, the substeps a run began (0 on rule W6's head
	## return, else FALL_SUBSTEPS = 3), and substeps_walked, those whose
	## fall, roll and rest walks were made (rule W7 passes the others by).
	## A 24x16 world of air ONE at ambient, (24 + 7) / 8 = 3 by (16 + 7) /
	## 8 = 2 = 6 chunks; seven runs, each of a new pass, tick index 0
	## (_substeps_case). (1) Every chunk active (H.awake: active_count() 6),
	## the switches as made: some chunk is active, so W6 does not return
	## and the three substeps begin: 3; at each substep's head _find_holders
	## searches (pass_by_empty true, a chunk active) and finds no
	## powder-owned slot and every fall carry 0, so no flag is 1 and W7
	## passes each substep's walks by: 0. [3, 0]. (2) The same with
	## skip_unheld false: every substep walked, [3, 3]. (3) The same with
	## pass_by_empty false: _find_holders fills every flag with 1, so no
	## substep is passed by: [3, 3]. (4) Sand ONE at (0, 15) (_rest_scene),
	## every chunk active: its chunk (15 / 8) * 3 + 0 / 8 = 3 is flagged by
	## its powder-owned slot at each substep's head (the grain has no exit
	## and stays): [3, 3]. (5) Air, no chunk active (_slept, asserted:
	## active_count() 0): W6 returns at the run's head, behind the counts'
	## reset: [0, 0]. (6) The same with head_return false: the three
	## substeps begin; _find_holders fills the flags with 0 and makes no
	## search with no chunk active, so W7 passes all three by: [3, 0]. (7)
	## The same with both false: [3, 3]. Each run is made beside a
	## TimedPowderPass with the same switches on a copy of the world, which
	## calls the pass's _returns_at_head and _begin_substep and must read
	## the same pairs (Review Focus 4), and the two worlds' hashes are equal
	## behind each run.
	## Break: _begin_substep always true (run 1 reads [3, 3]).
	var p := H.make_props()
	var cases := [
		[false, true, true, true, true], [false, true, true, false, true], [false, true, true, true, false],
		[true, true, true, true, true], [false, false, true, true, true], [false, false, false, true, true],
		[false, false, false, false, true],
	]
	var got := []
	var timed := []
	var hashes := PackedInt32Array()
	var actives := PackedInt32Array()
	for c: Array in cases:
		var r := _substeps_case(p, c[0], c[1], c[2], c[3], c[4])
		got.append(r[0])
		timed.append(r[1])
		hashes.append(r[2])
		actives.append(r[3])
	var want := [PackedInt32Array([3, 0]), PackedInt32Array([3, 3]), PackedInt32Array([3, 3]),
		PackedInt32Array([3, 3]), PackedInt32Array([0, 0]), PackedInt32Array([3, 0]), PackedInt32Array([3, 3])]
	var want_active := PackedInt32Array([6, 6, 6, 6, 0, 0, 0])
	var ok := (got == want and timed == want and hashes == PackedInt32Array([1, 1, 1, 1, 1, 1, 1])
		and actives == want_active)
	var msg := ("expected [substeps_begun, substeps_walked] %s over the seven runs, the timed double's the same, "
		+ "the hashes equal [1, 1, 1, 1, 1, 1, 1] and active_count() before the runs %s; got %s, the double %s, "
		+ "hashes %s, active %s") % [str(want), str(want_active), str(got), str(timed), str(hashes), str(actives)]
	return H.result("powder_substeps_count", ok, msg)


static func _blob_world(p: CellProps) -> CellWorld:
	## A 24x16 world of air ONE at ambient with a 3 by 3 blob of sand ONE at
	## x 10 to 12, y 1 to 3, every cell at ambient (H.fill_air).
	var w := CellWorld.new(24, 16)
	for y in range(1, 4):
		for x in range(10, 13):
			_sand(w, x, y)
	H.fill_air(w, p)
	return w


static func _pair_differs(wa: CellWorld, wb: CellWorld, sa: ChunkSleep, sb: ChunkSleep) -> String:
	## "" when the two worlds' hashes, the two sleepers' flags
	## (PassSpeedHelpers.sleepers_differ) and the two spawn request lists
	## are equal, else the first that differs.
	if wa.state_hash() != wb.state_hash():
		return "state_hash %d against %d" % [wa.state_hash(), wb.state_hash()]
	var flags := P.sleepers_differ(sa, sb)
	if flags != "":
		return flags
	if _requests(wa) != _requests(wb):
		return "requests %s against %s" % [_requests(wa), _requests(wb)]
	return ""


static func _seven_counts(pp: PowderPass) -> PackedInt32Array:
	## The pass's counts of its last run: substeps_begun, substeps_walked,
	## walked_chunks, holder_searches, fall_walks, roll_walks, settle_walks.
	return PackedInt32Array([pp.substeps_begun, pp.substeps_walked, pp.walked_chunks, pp.holder_searches,
		pp.fall_walks, pp.roll_walks, pp.settle_walks])


static func _test_head_return_exact() -> Dictionary:
	## Rule W6 changes no result (design 2026-12-28, section 16.5): with no
	## chunk active every walk of the pass (the fall, the roll, the rest
	## rule, the settling) reads sleep.active and passes the chunk by, and
	## nothing inside a run writes active, so a run returning at its head
	## changes nothing but its counts and the requests' order, which it
	## sorts as every run ends. Witnesses (each 1 when it holds):
	## equal: the blob of _blob_world, a pass as made beside one with
	## head_return false, each on its own world and sleeper (ChunkSleep.new,
	## every chunk marked), each tick w.begin_tick, sleep.begin_tick and the
	## run, until a tick whose begin_tick left active_count() 0 (the blob at
	## rest), five ticks more, then sand ONE painted at (4, 0) with its
	## energy at ambient and its mark on both (before the tick's
	## begin_tick), on until a tick whose begin_tick left active_count() 0
	## again, at most 300 ticks in all: the worlds' hashes, the sleepers'
	## flags and the request lists equal behind every tick, and the end
	## reached. slept: the five ticks were reached. returned: in each of the
	## five no chunk is active (a tick at rest marks nothing), so the first
	## pass reads substeps_begun 0 and the second 3. woke: the tick behind
	## the paint has the painted chunk (0) and its neighbours active, so both
	## read 3. sorted: a 24x16 world of air with no chunk active (_slept),
	## two sediment requests laid by hand, cell 40 before cell 30 (out of
	## the canonical order, cell first): behind the run (substeps_begun 0,
	## the head return) the list equals the one sort_spawn_requests leaves
	## on a copy, cell 30 first. second_world (Review Focus 6: the return
	## leaves the scratch unsized): the first pass of equal, which ran on
	## the 24x16 world, is handed a 40x24 world of air with sand ONE at
	## (20, 2), first with no chunk active (_slept: its counts [0, 0, 0, 0,
	## 0, 0, 0], the world unchanged), then under a new sleeper with every
	## chunk awake (H.awake: the substeps begin, the scratch is sized to the
	## 960 cells and _holds to the 5 by 3 = 15 chunks): after each run the
	## world, the sleeper's flags and the seven counts (_seven_counts) equal
	## those of a new pass on its own copy.
	## Break: the head return without world.sort_spawn_requests() (sorted
	## is 0).
	var p := H.make_props()
	var on := PowderPass.new()
	var off := PowderPass.new()
	off.head_return = false
	var w_on := _blob_world(p)
	var w_off := _blob_world(p)
	var s_on := ChunkSleep.new(24, 16)
	var s_off := ChunkSleep.new(24, 16)
	var e_sand := w_on.e_ambient(w_on.thermal_mass_of(ONE, H.SAND, p))
	var diff := ""
	var phase := 0
	var rest_ticks := 0
	var returned := 1
	var woke := PackedInt32Array()
	var ticks := 0
	while ticks < 300 and diff == "" and phase < 4:
		if phase == 2:
			for pair: Array in [[w_on, s_on], [w_off, s_off]]:
				var pw: CellWorld = pair[0]
				var ps: ChunkSleep = pair[1]
				pw.add_with_energy(pw.idx(4, 0), H.SAND, ONE, POWDER, e_sand)
				ps.mark_cell(pw.idx(4, 0))
		w_on.begin_tick()
		w_off.begin_tick()
		s_on.begin_tick()
		s_off.begin_tick()
		var idle := s_on.active_count() == 0
		on.run(w_on, p, s_on, ticks)
		off.run(w_off, p, s_off, ticks)
		diff = _pair_differs(w_on, w_off, s_on, s_off)
		if phase == 0:
			if idle:
				phase = 1
		elif phase == 1:
			if not (idle and on.substeps_begun == 0 and off.substeps_begun == 3):
				returned = 0
			rest_ticks += 1
			if rest_ticks == 5:
				phase = 2
		elif phase == 2:
			woke = PackedInt32Array([on.substeps_begun, off.substeps_begun])
			phase = 3
		elif idle:
			phase = 4
		ticks += 1
	var equal := 1 if diff == "" and phase == 4 else 0
	var slept := 1 if rest_ticks == 5 else 0
	if slept == 0:
		returned = 0
	var woke_ok := 1 if woke == PackedInt32Array([3, 3]) else 0
	var w_sort := _air_world(p)
	var w_copy := _air_world(p)
	for wr: CellWorld in [w_sort, w_copy]:
		for cell: int in [40, 30]:
			wr.spawn_requests.append({
				"cell": cell, "substance": H.SAND, "kind": CellWorld.KIND_SEDIMENT, "amount": ONE, "energy": 7,
			})
	var laid := _requests(w_sort)
	var pp_sort := PowderPass.new()
	pp_sort.run(w_sort, p, _slept(w_sort, false), 0)
	w_copy.sort_spawn_requests()
	var sorted := 1 if (pp_sort.substeps_begun == 0 and _requests(w_sort) == _requests(w_copy)
		and _requests(w_copy) != laid) else 0
	var second := []
	var w_used := _air_world(p, 40, 24)
	_sand(w_used, 20, 2)
	var w_new := _air_world(p, 40, 24)
	_sand(w_new, 20, 2)
	var fresh := PowderPass.new()
	var s_used := _slept(w_used, false)
	var s_new := _slept(w_new, false)
	var before := w_used.state_hash()
	on.run(w_used, p, s_used, 0)
	fresh.run(w_new, p, s_new, 0)
	second.append([_seven_counts(on), _seven_counts(fresh), w_used.state_hash() == before,
		_pair_differs(w_used, w_new, s_used, s_new)])
	s_used = H.awake(w_used)
	s_new = H.awake(w_new)
	on.run(w_used, p, s_used, 1)
	fresh.run(w_new, p, s_new, 1)
	second.append([_seven_counts(on), _seven_counts(fresh), w_used.state_hash() != before,
		_pair_differs(w_used, w_new, s_used, s_new)])
	var second_ok := 1 if (second[0][0] == PackedInt32Array([0, 0, 0, 0, 0, 0, 0]) and second[0][0] == second[0][1]
		and second[0][2] and second[0][3] == "" and second[1][0][0] == 3 and second[1][0] == second[1][1]
		and second[1][2] and second[1][3] == "") else 0
	var got := PackedInt32Array([equal, slept, returned, woke_ok, sorted, second_ok])
	var ok := got == PackedInt32Array([1, 1, 1, 1, 1, 1])
	var msg := ("expected [equal, slept, returned, woke, sorted, second_world] [1, 1, 1, 1, 1, 1]; got %s (equal: "
		+ "%s after %d ticks, phase %d; rest ticks %d; woke %s; sorted %s from %s, the copy %s; second world %s)") % [
			str(got), "no difference" if diff == "" else diff, ticks, phase, rest_ticks, str(woke),
			_requests(w_sort), laid, _requests(w_copy), str(second)]
	return H.result("powder_head_return_exact", ok, msg)


static func _test_skip_unheld_exact() -> Dictionary:
	## Rule W7 changes no result (design 2026-12-28, section 16.5): each of
	## the fall, the roll and the rest rule passes by every chunk whose flag
	## of _holds is 0, and a flag is set within a substep only by a grain's
	## move, which only a walk makes; so a substep with no flag 1 behind its
	## search for holders writes nothing in its walks. A fall carry that is
	## not 0 sets its chunk's flag, so a stale carry is still met by the
	## rest rule; with pass_by_empty off every flag is 1. The test reads
	## this substep's flags, found by its own search. Witnesses (each 1 when
	## it holds): stale_carry: the scene of
	## powder_stale_carry_in_empty_chunk_cleared (16x8 air, fall_carry 1234
	## at (10, 3) in chunk 1, no powder, every chunk awake), a pass as made
	## beside one with skip_unheld false: substep 0's search flags chunk 1
	## by the carry, the rest rule clears it (no powder, no exit); substeps
	## 1 and 2 find no powder and every carry 0, so the first pass passes
	## their walks by: [3, 1], the second [3, 3]; the worlds' hashes and
	## carries equal, the carry 0. painted_between: a 24x16 world of air,
	## every chunk awake (H.awake), a run (tick 0) reads [3, 0] (no flag
	## found); sand ONE painted at (4, 2) with its energy at ambient and its
	## mark, sleep.begin_tick (chunk 0 and its neighbours active), a second
	## run (tick 1): its first substep's own search finds the sand's chunk
	## (0; the grain falls through air within chunk 0's rows, at most row 5
	## by the third substep), so every substep is walked: [3, 3]; the world
	## and the sleeper's flags equal those of a pass with skip_unheld false
	## run alike. pour_equal: the blob of _blob_world under ChunkSleep.new,
	## 40 ticks (w.begin_tick, sleep.begin_tick, the run), a pass as made
	## beside one with skip_unheld false: hashes, sleepers' flags and
	## requests equal behind every tick. flags_off: pass_by_empty false,
	## skip_unheld true, 24x16 air awake: every flag 1, [3, 3].
	## Break: the skip tested before the search for holders (painted_between
	## is 0: the second run reads the first run's flags, all 0, and walks
	## nothing).
	var p := H.make_props()
	var pairs := []
	var carries := []
	var hashes := PackedInt64Array()
	for skip: bool in [true, false]:
		var w := _air_world(p, 16, 8)
		w.fall_carry[w.idx(10, 3)] = 1234
		var pp := PowderPass.new()
		pp.skip_unheld = skip
		pp.run(w, p, H.awake(w), 0)
		pairs.append(PackedInt32Array([pp.substeps_begun, pp.substeps_walked]))
		carries.append(w.fall_carry)
		hashes.append(w.state_hash())
	var stale := 1 if (pairs[0] == PackedInt32Array([3, 1]) and pairs[1] == PackedInt32Array([3, 3])
		and hashes[0] == hashes[1] and carries[0] == carries[1] and carries[0][10 + 3 * 16] == 0) else 0
	var painted_reads := []
	var painted_worlds := []
	var painted_sleeps := []
	for skip: bool in [true, false]:
		var w := _air_world(p)
		var s := H.awake(w)
		var pp := PowderPass.new()
		pp.skip_unheld = skip
		pp.run(w, p, s, 0)
		painted_reads.append(PackedInt32Array([pp.substeps_begun, pp.substeps_walked]))
		var e_sand := w.e_ambient(w.thermal_mass_of(ONE, H.SAND, p))
		w.add_with_energy(w.idx(4, 2), H.SAND, ONE, POWDER, e_sand)
		s.mark_cell(w.idx(4, 2))
		s.begin_tick()
		pp.run(w, p, s, 1)
		painted_reads.append(PackedInt32Array([pp.substeps_begun, pp.substeps_walked]))
		painted_worlds.append(w)
		painted_sleeps.append(s)
	var painted := 1 if (painted_reads[0] == PackedInt32Array([3, 0]) and painted_reads[1] == PackedInt32Array([3, 3])
		and _pair_differs(painted_worlds[0], painted_worlds[1], painted_sleeps[0], painted_sleeps[1]) == "") else 0
	var a := PowderPass.new()
	var b := PowderPass.new()
	b.skip_unheld = false
	var w_a := _blob_world(p)
	var w_b := _blob_world(p)
	var s_a := ChunkSleep.new(24, 16)
	var s_b := ChunkSleep.new(24, 16)
	var pour_diff := ""
	var t := 0
	while t < 40 and pour_diff == "":
		w_a.begin_tick()
		w_b.begin_tick()
		s_a.begin_tick()
		s_b.begin_tick()
		a.run(w_a, p, s_a, t)
		b.run(w_b, p, s_b, t)
		pour_diff = _pair_differs(w_a, w_b, s_a, s_b)
		t += 1
	var pour := 1 if pour_diff == "" and t == 40 else 0
	var w_off := _air_world(p)
	var pp_off := PowderPass.new()
	pp_off.pass_by_empty = false
	pp_off.run(w_off, p, H.awake(w_off), 0)
	var flags_off := 1 if pp_off.substeps_begun == 3 and pp_off.substeps_walked == 3 else 0
	var got := PackedInt32Array([stale, painted, pour, flags_off])
	var ok := got == PackedInt32Array([1, 1, 1, 1])
	var msg := ("expected [stale_carry, painted_between, pour_equal, flags_off] [1, 1, 1, 1]; got %s (stale carry "
		+ "%s; painted between %s; pour %s after %d ticks; flags off [%d, %d])") % [str(got), str(pairs),
			str(painted_reads), "no difference" if pour_diff == "" else pour_diff, t, pp_off.substeps_begun,
			pp_off.substeps_walked]
	return H.result("powder_skip_unheld_exact", ok, msg)


static func _test_speed_walk_is_the_speed_factor() -> Dictionary:
	## Form F12 held to its law (design 2026-12-28, section 16.6):
	## PowderPass._speed_walk, one walk of the target's slots, gives what
	## PowderPass._speed_factor gives through its calls, on the bench of
	## tests/unit/powder_speed_walks.gd (PowderSpeedWalks, whose header lays
	## out the world, derives every case's factor from the law's rules and
	## says which states no tick makes: they are laid by hand, design
	## section 15, "States outside the design"). Nothing is run. The
	## bench's table is the fixture's and one liquid as dense as sand
	## (Syrup, the id PowderSpeedWalks.SYRUP); its powders are sand, ash and
	## gravel, 3, each ONE / 2 as slot 1 of its source cell (n, 0) behind
	## air (sources: the powders found there at slot 1, 3). The bench has
	## 32 cases (its header's list: off the grid, cell 0, two walls, five
	## of body coverage, six of a carrier at and one under LIQ_MIN_Q, two
	## of two liquids, sediment, a bubble, a liquid in a body, two
	## dissolved slots, gas, an empty cell, three of the room, two of a
	## full cell's powder, two of a lighter powder that is none, and the
	## floors: 1 + 1 + 2 + 5 + 6 + 2 + 1 + 1 + 1 + 2 + 1 + 1 + 3 + 2 + 2 +
	## 1). Every powder is weighed against every case's target by both
	## functions: 3 * 32 = 96 comparisons (compared), 96 equal (equal), and
	## the law's factor is the one the bench derives in all 96
	## (as_derived), so each case is the state its header says. Of the 96
	## factors the header's wants give: ONE in the six cases of room for
	## all three powders (first_cell, body_under_solid, dissolved_sand,
	## gas_alone, empty, one_quantum_of_room), 6 * 3 = 18, and for sand and
	## gravel in water_at_min and mercury_then_water, 2 * 2 = 4: 22; a
	## value strictly between for sand and gravel in over_full, full_ash
	## and floors_differ, 3 * 2 = 6; and 0 in the other 96 - 22 - 6 = 68.
	## Break: the walk's lighter-powder test without its amount (a > 0):
	## lighter_of_no_amount differs for sand (the walk 419_430 =
	## floor((2_621_440 - 1_572_864) * 2^20 / 2_621_440 = 419_430.4)
	## against the law's 0) and for gravel (333_637 = floor(734_003 * 2^20
	## / 2_306_867 = 333_637.7) against 0): 94 equal.
	var p := PowderSpeedWalks.props()
	var w := PowderSpeedWalks.bench(p)
	var cases := PowderSpeedWalks.cases(w)
	var sources := 0
	var compared := 0
	var equal := 0
	var as_derived := 0
	var verdicts := PackedInt32Array([0, 0, 0])
	var differing := PackedStringArray()
	var n := 0
	for sub in range(p.size()):
		if p.phase[sub] != SubstanceDef.Phase.POWDER:
			continue
		var cur := w.idx(n, 0)
		var s := w.find_portion(cur, sub, POWDER)
		if s == 1:
			sources += 1
			for c: Dictionary in cases:
				var dst: int = c["cell"]
				var want: PackedInt32Array = c["want"]
				var law := PowderPass._speed_factor(w, p, cur, s, dst)
				var walk := PowderPass._speed_walk(w.count, w.mask, w.owner, w.solvent, w.amount, w.substance,
					p.density_q, p.phase, sub, dst)
				compared += 1
				if walk == law:
					equal += 1
				if n < want.size() and law == want[n]:
					as_derived += 1
				if walk != law or n >= want.size() or law != want[n]:
					differing.append("%s for %s: the walk %d, the law %d, derived %s" % [c["name"], p.names[sub], walk,
						law, str(want[n]) if n < want.size() else "none"])
				verdicts[0 if law == 0 else (1 if law == ONE else 2)] += 1
		n += 1
	var ok := (p.id_of("Syrup") == PowderSpeedWalks.SYRUP and cases.size() == 32 and sources == 3 and compared == 96
		and equal == 96 and as_derived == 96 and verdicts == PackedInt32Array([68, 22, 6]))
	var msg := ("expected Syrup at id %d, 32 cases, 3 sources, 96 comparisons, 96 equal, 96 as the bench derives, and "
		+ "the law's factors [0, ONE, between] [68, 22, 6]; got id %d, %d cases, %d sources, %d compared, %d equal, "
		+ "%d as derived, %s; differing: [%s]") % [PowderSpeedWalks.SYRUP, p.id_of("Syrup"), cases.size(), sources,
			compared, equal, as_derived, str(verdicts), "; ".join(differing)]
	return H.result("powder_speed_walk_is_the_speed_factor", ok, msg)


static func _carried_scene(p: CellProps) -> CellWorld:
	## A 24x16 world of air ONE at ambient with walls at (0, 15) and (1, 15)
	## and sand ONE at (0, 14), over them, its cell's fall carry laid at 1
	## by hand (a stale carry, as powder_stale_carry_in_empty_chunk_cleared
	## lays one): a grain at rest above the bottom row that the rest rule
	## weighs once.
	var w := CellWorld.new(24, 16)
	_wall(w, 0, 15)
	_wall(w, 1, 15)
	_sand(w, 0, 14)
	H.fill_air(w, p)
	w.fall_carry[w.idx(0, 14)] = 1
	return w


static func _speed_walks_of(pp: PowderPass, w: CellWorld, p: CellProps) -> int:
	## speed_walks behind one run of pp over w, tick index 0, under a new
	## sleeper of every chunk awake (H.awake).
	pp.run(w, p, H.awake(w), 0)
	return pp.speed_walks


static func _test_speed_walks_count() -> Dictionary:
	## Form F12's count (design 2026-12-28, section 16.4; plan R3-L3):
	## speed_walks, the calls of _speed_walk the last run's _fall_column and
	## _roll_pair made, set to 0 at the run's head. Four readings, each one
	## run of tick index 0 over a 24x16 world, (24 + 7) / 8 = 3 by (16 + 7)
	## / 8 = 2 = 6 chunks, every chunk awake (H.awake); the substeps'
	## global indices 0, 1, 2 have parities 0, 1, 0, so the roll pairs
	## columns (0, 1) in substeps 0 and 2 and leaves column 0 unpaired in
	## substep 1 (its pairs start at x0 1).
	## (1) Sand ONE at (0, 15) in air (_rest_scene), slot 0 of its cell,
	## the air slot 1; the one powder slot of the world, and it never
	## moves (its targets are off the grid), so chunk 3 is flagged at each
	## substep's head and walked. The fall weighs the slot against the
	## cell below, -1 on the bottom row: 1 call a substep, 3. The roll of
	## substeps 0 and 2 meets the cell unfed (a factor of 0 feeds nothing),
	## weighs the slot straight down (-1: 0) and then toward the partner's
	## cell one row down (-1: 0): 2 calls each, 4; in substep 1 the cell's
	## column is in no pair: 0. The air slot is no powder and no other
	## cell holds powder: 3 + 4 = 7. The rest rule weighs nothing: the
	## cell's carry is 0.
	## (2) Air alone (_air_world): no chunk is flagged, the walks are
	## passed by (rule W7), and no slot is powder: 0.
	## (3) A ReferencePowderPass on (1)'s scene: its two walks are the
	## overridden ones, which call _speed_factor and count nothing: 0.
	## (4) The grain above the bottom row with a carry (_carried_scene):
	## sand ONE at (0, 14) over walls at (0, 15) and (1, 15), fall carry 1.
	## The fall weighs the slot against the wall below: 1 call a substep,
	## 3. The roll of substeps 0 and 2 weighs it against the wall below
	## and then against the partner's cell one row down, (1, 15), a wall:
	## 2 calls each, 4; substep 1: 0. 7 again. Here the rest rule of
	## substep 0 does weigh the slot: the carry is not 0, so _has_exit asks
	## _speed_factor toward (0, 15), a wall, toward the cell down-left, off
	## the grid, and toward (1, 15), a wall; all 0, so the carry is cleared
	## and the later substeps' rest rule passes the cell by. Those three
	## weighings are _speed_factor's own and are not counted.
	## [7, 0, 0, 7].
	## Break: the rest rule adding to speed_walks each cell it hands to
	## _has_exit: (4) reads 8, the others as they do ((1)'s grain holds no
	## carry and (2) and (3) add nothing); or the roll counting a slot it
	## weighs once, not each call: (1) and (4) read 3 + 2 = 5.
	var p := H.make_props()
	var got := PackedInt32Array([_speed_walks_of(PowderPass.new(), _rest_scene(p), p),
		_speed_walks_of(PowderPass.new(), _air_world(p), p),
		_speed_walks_of(ReferencePowderPass.new(), _rest_scene(p), p),
		_speed_walks_of(PowderPass.new(), _carried_scene(p), p)])
	var want := PackedInt32Array([7, 0, 0, 7])
	var ok := got == want
	var msg := ("expected speed_walks %s behind one run (the grain at (0,15), air, a ReferencePowderPass on the grain, "
		+ "the grain with a carry over walls); got %s") % [str(want), str(got)]
	return H.result("powder_speed_walks_count", ok, msg)


static func _test_constants() -> Dictionary:
	## The 6.1 constants in quanta: FALL_SUBSTEPS 3 (30 cells per second over
	## TICK_HZ 10), POWDER_SOLID_Q and BODY_SOLID_Q ONE / 2, HANDED_OFF -2,
	## LIQ_MIN_Q ONE / 8 = 131_072 and R_MIN_Q 52_428 on the world; a fresh
	## pass runs its units forward. Break: change any value.
	var pp := PowderPass.new()
	var ok := (PowderPass.FALL_SUBSTEPS == 3 and PowderPass.FALL_SUBSTEPS * FixedMath.TICK_HZ == 30
		and PowderPass.POWDER_SOLID_Q == 524_288 and PowderPass.BODY_SOLID_Q == 524_288
		and PowderPass.HANDED_OFF == -2 and CellWorld.LIQ_MIN_Q == 131_072 and CellWorld.R_MIN_Q == 52_428
		and not pp.reverse_units)
	var msg := "expected FALL_SUBSTEPS 3, POWDER_SOLID_Q 524288, BODY_SOLID_Q 524288, HANDED_OFF -2, LIQ_MIN_Q 131072, R_MIN_Q 52428, reverse_units false; got %d, %d, %d, %d, %d, %d, %s" % [
		PowderPass.FALL_SUBSTEPS, PowderPass.POWDER_SOLID_Q, PowderPass.BODY_SOLID_Q, PowderPass.HANDED_OFF,
		CellWorld.LIQ_MIN_Q, CellWorld.R_MIN_Q, pp.reverse_units]
	return H.result("powder_constants", ok, msg)
