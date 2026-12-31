class_name TestHeatPass
extends RefCounted
## Unit tests for the integer heat pass: conduction in snapshot form (exact
## arithmetic design 5.3, S1), the burner as a bounded temperature source
## (4.5), the boundary's floored tenth (R4), the energy ledgers (T2) and exact
## sleeping (R5, P5). Every expected value is an integer derived in the test's
## comment from the chains the pass and the world state; every assertion is an
## exact equality or an exact inequality. Energies written below come from
## energy_at(cap, t << 16) = (cap * (t << 16)) >> 22 = floor(cap * t / 64) with
## the full-cell thermal masses of make_props: sand (2_621_440 * 209_715) >> 20
## = 524_287, water 2^20, iron (8_252_293 * 115_343) >> 20 = 907_749 (powder
## cell or wall alike), air (1258 * 251_658) >> 20 = 301.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const P := preload("res://tests/unit/pass_speed_helpers.gd")
const NONE: PackedInt32Array = []
const ONE := FixedMath.FRAC_ONE
const DEG := FixedMath.TEMP_ONE

const CAP_SAND := 524_287
const CAP_WATER := 1_048_576
const CAP_IRON := 907_749
const CAP_AIR := 301

## floor(524_287 * 293 / 64) = floor(153_616_091 / 64).
const E_SAND_293 := 2_400_251
## floor(524_287 * 373 / 64) = floor(195_559_051 / 64).
const E_SAND_373 := 3_055_610
## floor(524_287 * 1273 / 64) = floor(667_417_351 / 64).
const E_SAND_1273 := 10_428_396
## floor(301 * 293 / 64) = floor(88_193 / 64).
const E_AIR_293 := 1378
## floor(301 * 373 / 64) = floor(112_273 / 64).
const E_AIR_373 := 1754
## 2^20 * t / 64 = 16_384 * t, exact for water.
const E_WATER_283 := 4_636_672
const E_WATER_293 := 4_800_512
const E_WATER_303 := 4_964_352
## floor(907_749 * 273 / 64) = floor(247_815_477 / 64).
const E_IRON_273 := 3_872_116
## floor(907_749 * 293 / 64) = floor(265_970_457 / 64).
const E_IRON_293 := 4_155_788
## floor(907_749 * 323 / 64) = floor(293_202_927 / 64).
const E_IRON_323 := 4_581_295
## floor(907_749 * 373 / 64) = floor(338_590_377 / 64).
const E_IRON_373 := 5_290_474
## floor(907_749 * 400 / 64) = floor(5_673_431.25).
const E_IRON_400 := 5_673_431
## floor(907_749 * 800 / 64) = floor(11_346_862.5).
const E_IRON_800 := 11_346_862
## floor(907_749 * 1000 / 64) = floor(907_749_000 / 64).
const E_IRON_1000 := 14_183_578
## floor(907_749 * 10_000 / 64) = floor(141_835_781.25).
const E_IRON_10000 := 141_835_781


static func run_tests() -> Array:
	return [
		_test_conduction_conserves_energy(),
		_test_never_overshoots_light_cell(),
		_test_clamp_quarter_of_equalising_energy(),
		_test_burner_only_while_on(),
		_test_boundary_relaxes_to_ambient(),
		_test_void_neighbour_holds_nothing(),
		_test_heat_activity_flags(),
		_test_substeps_repeat_the_cycle(),
		_test_cross_chunk_once(),
		_test_visits_transport_active(),
		_test_nonconducting_pair_sleeps(),
		_test_burner_keeps_chunk_awake(),
		_test_burner_not_relaxed(),
		_test_marks_changed(),
		_test_wall_conducts(),
		_test_four_neighbours_no_overshoot(),
		_test_burner_dial(),
		_test_boundary_rate_clamps(),
		_test_eps_threshold(),
		_test_water_pair_one_tick(),
		_test_air_pair_below_floor(),
		_test_air_pair_above_floor(),
		_test_orientation_mirrored(),
		_test_zero_mass_pair(),
		_test_clamp_never_overshoots(),
		_test_burner_source(),
		_test_burner_bounded(),
		_test_boundary_ledger(),
		_test_exact_sleeping(),
		_test_total_ledger_equality(),
		_test_range_iron_ceiling(),
		_test_range_liquid_portion(),
		_test_clamp_binds_at_the_portion_bound(),
		_test_substeps_two(),
		_test_visited_chunks_count(),
		_test_neighbour_woken_border_pair(),
		_test_marked_since_begin_tick_visited(),
		_test_mark_in_sleeping_chunk_visits_as_today(),
		_test_begin_ticks_without_heat_clear_record(),
		_test_two_cycles_rule_off(),
		_test_cycles_change_visits_as_today(),
		_test_cycles_record_outlives_idle_run(),
		_test_after_mark_all_visits_all(),
		_test_by_marks_burner_exact(),
		_test_hand_set_active_visited(),
		_test_heat_walk_is_the_reference_walk(),
		_test_heat_conductivities_formed_count(),
		_test_heat_by_marks_on_a_ragged_world(),
		_test_heat_relaxed_cells_count(),
		_test_heat_relax_by_marks_marked_write_exact(),
		_test_heat_relax_by_marks_guard(),
		_test_heat_relax_by_marks_hot_boundary_exact(),
		_test_heat_clamped_pairs_count(),
		_test_heat_clamped_pairs_are_the_reference_pairs(),
		_test_heat_clamped_cell_let_through_is_the_reference(),
		_test_heat_relaxed_cells_second_run_in_a_tick(),
	]


static func _flags(s: ChunkSleep) -> String:
	## The heat_active flags as "[0, 1, ...]", for a result message.
	var parts := PackedStringArray()
	for c in range(s.chunk_count):
		parts.append(str(s.heat_active[c]))
	return "[" + ", ".join(parts) + "]"


static func _fill_pair(w: CellWorld, a: int, b: int, sub: int, own: int, e_a: int, e_b: int) -> void:
	## One full cell of sub owned by own in a and b, holding energies e_a and e_b.
	w.add_portion(a, sub, ONE, own)
	w.add_portion(b, sub, ONE, own)
	w.energy[a] = e_a
	w.energy[b] = e_b


static func _pair(sub: int, own: int, e_a: int, e_b: int) -> Array:
	## A 4x4 world (one chunk) with the pair at (1,1) and (2,1): [world, a, b].
	var w := CellWorld.new(4, 4)
	var a := w.idx(1, 1)
	var b := w.idx(2, 1)
	_fill_pair(w, a, b, sub, own, e_a, e_b)
	return [w, a, b]


static func _border_pair(sub: int, own: int, e_a: int, e_b: int) -> Array:
	## A 16x8 world (chunks 0 and 1 side by side) with the pair at (7,3) and
	## (8,3), one cell in each chunk: [world, a, b].
	var w := CellWorld.new(16, 8)
	var a := w.idx(7, 3)
	var b := w.idx(8, 3)
	_fill_pair(w, a, b, sub, own, e_a, e_b)
	return [w, a, b]


static func _wall(w: CellWorld, cell: int, sub: int, e: int) -> void:
	## A wall of sub holding energy e.
	w.mask[cell] = CellWorld.MASK_WALL
	w.wall_substance[cell] = sub
	w.energy[cell] = e


static func _ledger_ok(hp: HeatPass, before: int, after: int) -> bool:
	## The T2 equality for one run.
	return after == before + hp.burner_energy_in - hp.burner_energy_out \
		+ hp.boundary_energy_in - hp.boundary_energy_out


static func _test_conduction_conserves_energy() -> Dictionary:
	## Sand 373/293 (3_055_610 / 2_400_251): temperature_q (3_055_610 << 22) /
	## 524_287 = 24_444_926 and (2_400_251 << 22) / 524_287 = 19_202_044, diff
	## 5_242_882; k = 314_572 / 10 = 31_457; clamp = mul_div(524_287, 524_287,
	## 4 * 1_048_574) = 274_876_858_369 / 4_194_296 = 65_535 (of 65_535.875);
	## rate 31_457; q = (31_457 * 5_242_882) >> 22 = 164_925_339_074 >> 22 =
	## 39_321 (of 39_321.5): 3_016_289 and 2_439_572, the sum 5_455_861 as
	## before (4.8 degrees each way, the float law's 95.2 / 24.8). Break: shift
	## by 20 instead of 22, or apply q to one side only.
	var p := H.make_props()
	var setup := _pair(H.SAND, CellWorld.OWNER_POWDER, E_SAND_373, E_SAND_293)
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	var e0 := H.total_energy(w)
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w))
	var ok := (w.energy[a] == 3_016_289 and w.energy[b] == 2_439_572
		and H.total_energy(w) == e0 and e0 == 5_455_861)
	var msg := "expected sand 3016289 / 2439572, total 5455861 before and after; got %d / %d, total %d before, %d after" % [
		w.energy[a], w.energy[b], e0, H.total_energy(w)]
	return H.result("heat_conserves_energy", ok, msg)


static func _test_never_overshoots_light_cell() -> Dictionary:
	## Sand at 1273 (10_428_396, temperature_q 83_427_327) beside a full cell of
	## air at 293 (1378, 19_201_830): diff 64_225_497; k = min(314_572, 20_971)
	## / 10 = 2097; clamp = mul_div(524_287, 301, 4 * 524_588) = 157_810_387 /
	## 2_098_352 = 75 (of 75.2); rate 75; q = (75 * 64_225_497) >> 22 =
	## 4_816_912_275 >> 22 = 1148: sand 10_427_248 (83_418_143), air 2526
	## ((2526 << 22) / 301 = 35_198_710, about 537 degrees), the air far
	## warmer yet below the sand, the sum 10_429_774 kept. Break: use the
	## plain min(k, cap) without the quarter, or max of the conductivities.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var a := w.idx(1, 1)
	var b := w.idx(2, 1)
	w.add_portion(a, H.SAND, ONE, CellWorld.OWNER_POWDER)
	w.add_portion(b, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.energy[a] = E_SAND_1273
	w.energy[b] = E_AIR_293
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w))
	var ta := w.temperature_q(a, p)
	var tb := w.temperature_q(b, p)
	var ok := (w.energy[a] == 10_427_248 and w.energy[b] == 2526 and tb < ta
		and tb == 35_198_710 and ta == 83_418_143 and H.total_energy(w) == 10_429_774)
	var msg := ("expected sand 10427248 (83418143) / air 2526 (35198710), air below sand, total 10429774; "
		+ "got %d (%d) / %d (%d), total %d") % [w.energy[a], ta, w.energy[b], tb, H.total_energy(w)]
	return H.result("heat_no_overshoot", ok, msg)


static func _test_clamp_quarter_of_equalising_energy() -> Dictionary:
	## Iron 373/273 (5_290_474 / 3_872_116; temperature_q 24_444_925 /
	## 17_891_324, diff 6_553_601): k = 83_886_080 / 10 = 8_388_608 but clamp =
	## mul_div(907_749, 907_749, 4 * 1_815_498) = 824_008_247_001 / 7_261_992 =
	## 113_468 (of 113_468.625, cap / 8), so rate 113_468 and q = (113_468 *
	## 6_553_601) >> 22 = 743_623_998_268 >> 22 = 177_293: 5_113_181 /
	## 4_049_409. The energy that would equalise the pair is (cap / 2 * diff)
	## >> 22 = (453_874 * 6_553_601) >> 22 = 709_178, and 4 * 177_293 = 709_172
	## is at most that: a quarter of the gap per tick (the float 87.5 / 12.5).
	## Break: drop the 4 in the clamp's divisor.
	var p := H.make_props()
	var setup := _pair(H.IRON, CellWorld.OWNER_POWDER, E_IRON_373, E_IRON_273)
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	var diff := w.temperature_q(a, p) - w.temperature_q(b, p)
	var equalising := FixedMath.mul_div(CAP_IRON / 2, diff, 1 << 22)
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w))
	var q := E_IRON_373 - w.energy[a]
	var ok := (diff == 6_553_601 and equalising == 709_178 and q == 177_293
		and w.energy[a] == 5_113_181 and w.energy[b] == 4_049_409 and 4 * q <= equalising)
	var msg := ("expected diff 6553601, equalising 709178, q 177293 (4q at most the equalising energy), "
		+ "iron 5113181 / 4049409; got diff %d, equalising %d, q %d, iron %d / %d") % [
			diff, equalising, q, w.energy[a], w.energy[b]]
	return H.result("heat_clamp", ok, msg)


static func _test_burner_only_while_on() -> Dictionary:
	## The burner acts only while on. An iron cell at ambient (4_155_788) in the
	## burner list: a tick with the burner off leaves it, books nothing and
	## lets the chunk sleep; a tick on sets energy_at(907_749, 800 << 16) =
	## 11_346_862 and books 7_191_074 in; a tick off again leaves that energy
	## (no relaxation, no booking). Break: skip the burner_on check, or relax a
	## burner cell when the burner is off.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.IRON, ONE, CellWorld.OWNER_POWDER)
	w.set_ambient(c, p)
	var s := H.all_active(w)
	var hp := HeatPass.new()
	var cells := PackedInt32Array([c])
	hp.run(w, p, cells, NONE, s)
	var off_e := w.energy[c]
	var off_in := hp.burner_energy_in
	var off_flags := _flags(s)
	var off_ok := off_e == E_IRON_293 and off_in == 0 and s.heat_active[0] == 0
	hp.burner_on = true
	hp.run(w, p, cells, NONE, s)
	var on_e := w.energy[c]
	var on_in := hp.burner_energy_in
	var on_ok := on_e == E_IRON_800 and on_in == 7_191_074
	hp.burner_on = false
	hp.run(w, p, cells, NONE, s)
	var again_ok := w.energy[c] == E_IRON_800 and hp.burner_energy_in == 0 and hp.burner_energy_out == 0
	var msg := ("expected 4155788 (0 in, asleep) off, 11346862 (7191074 in) on, 11346862 (0 in, 0 out) off again; "
		+ "got %d (%d in, heat_active %s) off, %d (%d in) on, %d (%d in, %d out) off again") % [
			off_e, off_in, off_flags, on_e, on_in, w.energy[c], hp.burner_energy_in, hp.burner_energy_out]
	return H.result("heat_burner", off_ok and on_ok and again_ok, msg)


static func _test_boundary_relaxes_to_ambient() -> Dictionary:
	## A boundary cell moves a floored tenth of its distance from ambient per
	## tick: iron at 373 (5_290_474) with e_ambient(907_749) = 4_155_788: d =
	## 1_134_686 / 10 = 113_468 (of 113_468.6), energy 5_177_006 (8.0 degrees
	## of the 80, the float 100 to 92), booked as boundary_energy_out. Break:
	## divide by TICK_HZ twice, or book the whole gap.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.IRON, ONE, CellWorld.OWNER_POWDER)
	w.energy[c] = E_IRON_373
	var hp := HeatPass.new()
	hp.run(w, p, NONE, PackedInt32Array([c]), H.all_active(w))
	var ok := (w.energy[c] == 5_177_006 and hp.boundary_energy_out == 113_468
		and hp.boundary_energy_in == 0)
	var msg := "expected boundary iron 5177006, out 113468, in 0; got %d, out %d, in %d" % [
		w.energy[c], hp.boundary_energy_out, hp.boundary_energy_in]
	return H.result("heat_boundary", ok, msg)


static func _test_void_neighbour_holds_nothing() -> Dictionary:
	## A cell with nothing in it has thermal mass 0, holds no energy and has no
	## temperature (4.3): sand at 1273 beside it keeps 10_428_396 exactly, the
	## void stays at 0 energy and reads temperature_q 0, nothing is booked and
	## the total is unchanged. Break: route q into a cap-0 cell, or floor the
	## thermal mass to a minimum.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var a := w.idx(1, 1)
	var b := w.idx(2, 1)
	w.add_portion(a, H.SAND, ONE, CellWorld.OWNER_POWDER)
	w.energy[a] = E_SAND_1273
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w))
	var ok := (w.energy[a] == E_SAND_1273 and w.energy[b] == 0 and w.temperature_q(b, p) == 0
		and H.total_energy(w) == E_SAND_1273)
	var msg := "expected sand 10428396, void energy 0 and temperature_q 0; got sand %d, void %d and %d" % [
		w.energy[a], w.energy[b], w.temperature_q(b, p)]
	return H.result("heat_void_neighbour", ok, msg)


static func _test_heat_activity_flags() -> Dictionary:
	## A chunk is heat-active for the next tick exactly when a pair in it moved
	## a quantum (R5). Sand 2_400_251 / 2_400_267 (16 quanta apart):
	## temperature_q 19_202_044 / 19_202_172, diff 128, (31_457 * 128) >> 22 =
	## 4_026_496 >> 22 = 0, so the chunk sleeps; sand 373/293 moves 39_321 and
	## keeps it awake. Break: flag every visited chunk, or compare diff to a
	## threshold instead of q to zero.
	var p := H.make_props()
	var setup := _pair(H.SAND, CellWorld.OWNER_POWDER, E_SAND_293, E_SAND_293 + 16)
	var w: CellWorld = setup[0]
	var s := H.all_active(w)
	HeatPass.new().run(w, p, NONE, NONE, s)
	var asleep := s.heat_active[0] == 0
	var setup2 := _pair(H.SAND, CellWorld.OWNER_POWDER, E_SAND_373, E_SAND_293)
	var w2: CellWorld = setup2[0]
	var s2 := H.all_active(w2)
	HeatPass.new().run(w2, p, NONE, NONE, s2)
	var awake := s2.heat_active[0] == 1
	var msg := "expected heat_active [0] after sand 16 quanta apart and [1] after sand 373/293; got %s and %s" % [
		_flags(s), _flags(s2)]
	return H.result("heat_activity", asleep and awake, msg)


static func _test_substeps_repeat_the_cycle() -> Dictionary:
	## Four substeps are four snapshot-apply cycles, each over a quarter of the
	## tick (core design 7.2): iron's per-substep rate 83_886_080 / 40 =
	## 2_097_152 still sits above the clamp 113_468, so every cycle is
	## clamp-limited and the dial lets the fast material spread further. Iron
	## 373/273 exchanges 177_293 (5_113_181 / 4_049_409), then from
	## temperature_q 23_625_733 / 18_710_516 (diff 4_915_217) 132_970
	## (4_980_211 / 4_182_379), then from 23_011_337 / 19_324_911 (3_686_426)
	## 99_728 (4_880_483 / 4_282_107), then from 22_550_539 / 19_785_710
	## (2_764_829) 74_796: 4_805_687 / 4_356_903, more of the gap than one
	## cycle closes. Break: apply the clamp once per tick, or snapshot once
	## for all substeps.
	var p := H.make_props()
	var setup := _pair(H.IRON, CellWorld.OWNER_POWDER, E_IRON_373, E_IRON_273)
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	var hp := HeatPass.new()
	hp.substeps = 4
	hp.run(w, p, NONE, NONE, H.all_active(w))
	var ok := w.energy[a] == 4_805_687 and w.energy[b] == 4_356_903 and w.energy[b] > 4_049_409
	var msg := "expected iron 4805687 / 4356903 after four substeps (one gives 5113181 / 4049409); got %d / %d" % [
		w.energy[a], w.energy[b]]
	return H.result("heat_substeps", ok, msg)


static func _cross_case(left: int, right: int) -> PackedInt64Array:
	## 16x8 world, two chunks side by side, iron 373/273 at (7,3)/(8,3) across
	## the border; heat_active set per chunk, active clear; one tick.
	var p := H.make_props()
	var setup := _border_pair(H.IRON, CellWorld.OWNER_POWDER, E_IRON_373, E_IRON_273)
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	var s := H.half_awake(w, 0, 0)
	s.heat_active[0] = left
	s.heat_active[1] = right
	HeatPass.new().run(w, p, NONE, NONE, s)
	return PackedInt64Array([w.energy[a], w.energy[b]])


static func _test_cross_chunk_once() -> Dictionary:
	## A pair across a sleeping chunk border is exchanged exactly once
	## whichever side sleeps: iron 373/273 moves 177_293 to 5_113_181 /
	## 4_049_409; a double exchange would add the second cycle's 132_970 and
	## give 4_980_211 / 4_182_379. Both asleep: nothing. Break: remove the
	## left_sleeps branch, or exchange the right pair from the sleeping side too.
	var only_left := _cross_case(1, 0)
	var only_right := _cross_case(0, 1)
	var both := _cross_case(1, 1)
	var neither := _cross_case(0, 0)
	var ok := true
	for r: PackedInt64Array in [only_left, only_right, both]:
		ok = ok and r[0] == 5_113_181 and r[1] == 4_049_409
	ok = ok and neither[0] == E_IRON_373 and neither[1] == E_IRON_273
	var msg := ("expected 5113181 / 4049409 with the left chunk awake, the right awake, and both, "
		+ "5290474 / 3872116 with neither; got %d / %d, %d / %d, %d / %d, %d / %d") % [
			only_left[0], only_left[1], only_right[0], only_right[1], both[0], both[1], neither[0], neither[1]]
	return H.result("heat_cross_chunk_once", ok, msg)


static func _test_visits_transport_active() -> Dictionary:
	## A chunk active from transport (sleep.active set, heat_active clear) is
	## visited: sand 373/293 inside it conducts to 3_016_289 / 2_439_572; with
	## both flags clear it is left at 3_055_610 / 2_400_251. Break: make
	## _visits read heat_active only.
	var p := H.make_props()
	var w := CellWorld.new(16, 8)
	var a := w.idx(2, 3)
	var b := w.idx(3, 3)
	_fill_pair(w, a, b, H.SAND, CellWorld.OWNER_POWDER, E_SAND_373, E_SAND_293)
	var s := H.half_awake(w, 1, 0)
	s.heat_active.fill(0)
	HeatPass.new().run(w, p, NONE, NONE, s)
	var visited := w.energy[a] == 3_016_289 and w.energy[b] == 2_439_572
	var w2 := CellWorld.new(16, 8)
	_fill_pair(w2, a, b, H.SAND, CellWorld.OWNER_POWDER, E_SAND_373, E_SAND_293)
	var s2 := H.half_awake(w2, 0, 0)
	s2.heat_active.fill(0)
	HeatPass.new().run(w2, p, NONE, NONE, s2)
	var skipped := w2.energy[a] == E_SAND_373 and w2.energy[b] == E_SAND_293
	var msg := ("expected 3016289 / 2439572 in a transport-active chunk and 3055610 / 2400251 in a chunk with "
		+ "both flags clear; got %d / %d and %d / %d") % [w.energy[a], w.energy[b], w2.energy[a], w2.energy[b]]
	return H.result("heat_visits_transport_active", visited and skipped, msg)


static func _test_nonconducting_pair_sleeps() -> Dictionary:
	## A pair with conductivity 0 on either side moves nothing and does not keep
	## its chunk heat-active: sand at 373 beside a full cell of an insulating
	## powder (sand's density and heat capacity, conductivity 0 ppm, so cap
	## 524_287 and energy 2_400_251 at 293) has k = min(314_572, 0) / 10 = 0
	## whatever the 80-degree gap. Break: set the next flag before the rate
	## check, or use the maximum conductivity.
	var p := H.make_props()
	var insulator := p.add_ppm("Insulator", SubstanceDef.Phase.POWDER, 2_500_000, 200_000, 0, 10_000_000,
		Color.WHITE, 1_000_000)
	var w := CellWorld.new(4, 4)
	var a := w.idx(1, 1)
	var b := w.idx(2, 1)
	w.add_portion(a, H.SAND, ONE, CellWorld.OWNER_POWDER)
	w.add_portion(b, insulator, ONE, CellWorld.OWNER_POWDER)
	w.energy[a] = E_SAND_373
	w.energy[b] = E_SAND_293
	var s := H.awake(w)
	HeatPass.new().run(w, p, NONE, NONE, s)
	var ok := (s.heat_active[0] == 0 and s.changed[0] == 0 and w.energy[a] == E_SAND_373
		and w.energy[b] == E_SAND_293 and w.conductivity_of(b, p) == 0)
	var msg := ("expected heat_active [0], changed 0, sand 3055610 and insulator 2400251 (conductivity 0); "
		+ "got %s, changed %d, %d and %d (conductivity %d)") % [
			_flags(s), s.changed[0], w.energy[a], w.energy[b], w.conductivity_of(b, p)]
	return H.result("heat_nonconducting_pair_sleeps", ok, msg)


static func _test_burner_keeps_chunk_awake() -> Dictionary:
	## A burner cell keeps its chunk heat-active exactly while the burner
	## changes its energy: a lone iron cell rises 4_155_788 to 11_346_862 on the
	## first tick on (awake); on the second tick on it is already at the target,
	## nothing changes, and the chunk sleeps (P5: a visit would do nothing); off,
	## it sleeps. Break: flag a burner chunk whenever the burner is on.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.IRON, ONE, CellWorld.OWNER_POWDER)
	w.set_ambient(c, p)
	var s := H.all_active(w)
	var hp := HeatPass.new()
	hp.burner_on = true
	var cells := PackedInt32Array([c])
	hp.run(w, p, cells, NONE, s)
	var first := _flags(s)
	var first_ok := s.heat_active[0] == 1 and w.energy[c] == E_IRON_800
	hp.run(w, p, cells, NONE, s)
	var second := _flags(s)
	var second_ok := s.heat_active[0] == 0 and hp.burner_energy_in == 0 and w.energy[c] == E_IRON_800
	hp.burner_on = false
	hp.run(w, p, cells, NONE, s)
	var off_ok := s.heat_active[0] == 0
	var msg := "expected heat_active [1] on the first tick on, [0] on the second (0 booked) and [0] off; got %s, %s (%d booked) and %s" % [
		first, second, hp.burner_energy_in, _flags(s)]
	return H.result("heat_burner_keeps_chunk_awake", first_ok and second_ok and off_ok, msg)


static func _burner_run(extra_boundary: bool) -> int:
	## 40 heat ticks on the bare 96x72 vessel with the burner on, using the
	## vessel's lists; optionally the bottom burner cell (48,71) is forced into
	## the boundary list. Returns that cell's energy.
	var p := H.make_props()
	var w := CellWorld.new()
	var v := Vessel.build(w, H.IRON)
	w.reset_energy_ambient(p)
	var c := w.idx(48, 71)
	var boundary := v.boundary_cells.duplicate()
	if extra_boundary:
		boundary.append(c)
	var s := ChunkSleep.new(w.width, w.height)
	var hp := HeatPass.new()
	hp.burner_on = true
	for _i in range(40):
		s.begin_tick()
		hp.run(w, p, v.burner_cells, boundary, s)
	return w.energy[c]


static func _test_burner_not_relaxed() -> Dictionary:
	## With the vessel's own lists the bottom burner cell (48,71) is a source
	## and not a sink: the burner sets it to 11_346_862 after conduction every
	## tick, so that is its energy after 40 ticks; forced into the boundary list
	## it is relaxed after the burner by (11_346_862 - 4_155_788) / 10 =
	## 719_107 to 10_627_755 every tick. Break: append burner cells to
	## edge_wall_cells in Vessel.build, or run the boundary before the burner.
	var w := CellWorld.new()
	var v := Vessel.build(w, H.IRON)
	var is_burner := v.burner_cells.has(w.idx(48, 71))
	var e_source := _burner_run(false)
	var e_sink := _burner_run(true)
	var ok := is_burner and e_source == E_IRON_800 and e_sink == 10_627_755 and e_source > e_sink
	var msg := ("expected (48,71) to be a burner cell, 11346862 as a source and 10627755 as a forced sink; "
		+ "got burner %s, %d as a source, %d as a sink") % [str(is_burner), e_source, e_sink]
	return H.result("heat_burner_not_relaxed", ok, msg)


static func _test_marks_changed() -> Dictionary:
	## A cell whose energy changed is marked for chunk sleeping, and only such a
	## cell: sand 373/293 moves 39_321 and marks the chunk; sand 2_400_251 /
	## 2_400_267 (diff 128 TEMP, q 0) does not. Break: mark every prepped cell.
	var p := H.make_props()
	var setup := _pair(H.SAND, CellWorld.OWNER_POWDER, E_SAND_373, E_SAND_293)
	var w: CellWorld = setup[0]
	var s := H.awake(w)
	HeatPass.new().run(w, p, NONE, NONE, s)
	var marked := s.changed[0] == 1
	var setup2 := _pair(H.SAND, CellWorld.OWNER_POWDER, E_SAND_293, E_SAND_293 + 16)
	var w2: CellWorld = setup2[0]
	var a2: int = setup2[1]
	var s2 := H.awake(w2)
	HeatPass.new().run(w2, p, NONE, NONE, s2)
	var unmarked := s2.changed[0] == 0 and w2.energy[a2] == E_SAND_293
	var msg := "expected changed [1] after sand 373/293 and [0] after sand 16 quanta apart (cold cell 2400251); got %d and %d (cold cell %d)" % [
		s.changed[0], s2.changed[0], w2.energy[a2]]
	return H.result("heat_marks_changed", marked and unmarked, msg)


static func _test_wall_conducts() -> Dictionary:
	## A wall takes part with its material at amount one and the pair
	## conductivity is the minimum: an iron wall at 373 (cap 907_749, energy
	## 5_290_474, temperature_q 24_444_925) beside sand at 293 (2_400_251,
	## 19_202_044), diff 5_242_881: k = min(83_886_080, 314_572) / 10 = 31_457
	## under clamp = mul_div(907_749, 524_287, 4 * 1_432_036) = 475_920_999_963
	## / 5_728_144 = 83_084; q = (31_457 * 5_242_881) >> 22 = 164_925_307_617
	## >> 22 = 39_321: wall 5_251_153, sand 2_439_572, sum 7_690_725 (the
	## maximum conductivity would give rate 83_084 and q 103_855). Break: use
	## maxi in the rate, or skip walls in thermal_mass.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var wall := w.idx(1, 1)
	var sand := w.idx(2, 1)
	_wall(w, wall, H.IRON, E_IRON_373)
	w.add_portion(sand, H.SAND, ONE, CellWorld.OWNER_POWDER)
	w.energy[sand] = E_SAND_293
	var e0 := H.total_energy(w)
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w))
	var ok := (w.energy[wall] == 5_251_153 and w.energy[sand] == 2_439_572
		and H.total_energy(w) == e0 and e0 == 7_690_725)
	var msg := "expected wall 5251153 / sand 2439572, total 7690725 before and after; got %d / %d, total %d before, %d after" % [
		w.energy[wall], w.energy[sand], e0, H.total_energy(w)]
	return H.result("heat_wall_conducts", ok, msg)


static func _test_four_neighbours_no_overshoot() -> Dictionary:
	## Four pairs listed from one snapshot (S1): air at 293 (1378) with sand at
	## 1273 (10_428_396) on all four sides sees the same pair four times, each
	## q = (75 * 64_225_497) >> 22 = 1148 (the clamp 75 is a quarter of the
	## equalising rate 300.9 floored), so the air gains 4 * 1148 to 5970 and
	## every sand cell loses 1148 to 10_427_248: air temperature_q (5970 << 22)
	## / 301 = 83_189_351, still below every neighbour's (10_427_248 << 22) /
	## 524_287 = 83_418_143, and the sum 1378 + 4 * 10_428_396 = 41_714_962 is
	## kept. (The float pass applied the pairs in sequence and gave 689.68 C;
	## the snapshot form gives 1269.4 K.) Break: use M_c M_n / (M_c + M_n)
	## without the 4, or apply each pair's q before computing the next.
	var p := H.make_props()
	var w := CellWorld.new(3, 3)
	var c := w.idx(1, 1)
	w.add_portion(c, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.energy[c] = E_AIR_293
	var sides: Array[int] = [w.idx(1, 0), w.idx(0, 1), w.idx(2, 1), w.idx(1, 2)]
	for cell in sides:
		w.add_portion(cell, H.SAND, ONE, CellWorld.OWNER_POWDER)
		w.energy[cell] = E_SAND_1273
	var e0 := H.total_energy(w)
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w))
	var t_air := w.temperature_q(c, p)
	var ok := w.energy[c] == 5970 and t_air == 83_189_351 and e0 == 41_714_962 and H.total_energy(w) == e0
	var energies := PackedStringArray()
	for cell in sides:
		ok = ok and w.energy[cell] == 10_427_248 and t_air < w.temperature_q(cell, p)
		energies.append(str(w.energy[cell]))
	var msg := ("expected air 5970 (83189351, below every neighbour), sand 10427248 each, total 41714962; "
		+ "got air %d (%d), sand %s, total %d") % [w.energy[c], t_air, ", ".join(energies), H.total_energy(w)]
	return H.result("heat_four_neighbours_no_overshoot", ok, msg)


static func _test_burner_dial() -> Dictionary:
	## burner_temperature_q is the dial: at 400 << 16 an iron cell at ambient is
	## set to energy_at(907_749, 26_214_400) = floor(907_749 * 6.25) = 5_673_431
	## (1_517_643 in); at 800 << 16 a tick later to 11_346_862 (5_673_431 more
	## in). Break: read the constant 800 instead of the dial.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.IRON, ONE, CellWorld.OWNER_POWDER)
	w.set_ambient(c, p)
	var hp := HeatPass.new()
	hp.burner_on = true
	hp.burner_temperature_q = 400 * DEG
	var cells := PackedInt32Array([c])
	hp.run(w, p, cells, NONE, H.all_active(w))
	var e_half := w.energy[c]
	var in_half := hp.burner_energy_in
	hp.burner_temperature_q = 800 * DEG
	hp.run(w, p, cells, NONE, H.all_active(w))
	var ok := (e_half == E_IRON_400 and in_half == 1_517_643 and w.energy[c] == E_IRON_800
		and hp.burner_energy_in == 5_673_431)
	var msg := "expected 5673431 (1517643 in) at 400 degrees then 11346862 (5673431 in) at 800; got %d (%d in) then %d (%d in)" % [
		e_half, in_half, w.energy[c], hp.burner_energy_in]
	return H.result("heat_burner_dial", ok, msg)


static func _boundary_once(e: int) -> PackedInt64Array:
	## A water cell holding e in the boundary list for one tick: [energy, in, out].
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.WATER, ONE, CellWorld.OWNER_LIQUID)
	w.energy[c] = e
	var hp := HeatPass.new()
	hp.run(w, p, NONE, PackedInt32Array([c]), H.all_active(w))
	return PackedInt64Array([w.energy[c], hp.boundary_energy_in, hp.boundary_energy_out])


static func _test_boundary_rate_clamps() -> Dictionary:
	## The boundary relaxation is a floored tenth (BOUNDARY_DIVISOR 10) that
	## never crosses ambient: water (e_ambient 4_800_512) 5 quanta above moves
	## 5 / 10 = 0 and stays; 10 above moves 1 to 4_800_521 (1 out); 10 below
	## moves 1 to 4_800_503 (1 in); at ambient nothing moves and nothing is
	## booked. Break: round the tenth up, or form the difference unsigned so
	## the cold cell loses energy.
	var above_5 := _boundary_once(E_WATER_293 + 5)
	var above_10 := _boundary_once(E_WATER_293 + 10)
	var below_10 := _boundary_once(E_WATER_293 - 10)
	var at := _boundary_once(E_WATER_293)
	var ok := (HeatPass.BOUNDARY_DIVISOR == 10
		and above_5[0] == E_WATER_293 + 5 and above_5[1] == 0 and above_5[2] == 0
		and above_10[0] == E_WATER_293 + 9 and above_10[1] == 0 and above_10[2] == 1
		and below_10[0] == E_WATER_293 - 9 and below_10[1] == 1 and below_10[2] == 0
		and at[0] == E_WATER_293 and at[1] == 0 and at[2] == 0)
	var msg := ("expected divisor 10; +5: 4800517 (0 in, 0 out); +10: 4800521 (0, 1); -10: 4800503 (1, 0); "
		+ "ambient: 4800512 (0, 0); got divisor %d; %d (%d, %d); %d (%d, %d); %d (%d, %d); %d (%d, %d)") % [
			HeatPass.BOUNDARY_DIVISOR, above_5[0], above_5[1], above_5[2], above_10[0], above_10[1], above_10[2],
			below_10[0], below_10[1], below_10[2], at[0], at[1], at[2]]
	return H.result("heat_boundary_rate_clamps", ok, msg)


static func _test_eps_threshold() -> Dictionary:
	## There is no HEAT_EPS: the threshold for staying awake is one energy
	## quantum of flux. Sand 2_400_251 / 2_400_267 (16 apart): temperature_q
	## diff 19_202_172 - 19_202_044 = 128, (31_457 * 128) >> 22 = 4_026_496 >>
	## 22 = 0, the chunk sleeps and nothing moves; 2_400_251 / 2_400_268 (17
	## apart): 19_202_180 - 19_202_044 = 136, (31_457 * 136) >> 22 = 4_278_152
	## >> 22 = 1, one quantum moves to 2_400_252 / 2_400_267 and the chunk
	## stays awake. Break: compare diff to a temperature threshold, or round q.
	var p := H.make_props()
	var setup := _pair(H.SAND, CellWorld.OWNER_POWDER, E_SAND_293, E_SAND_293 + 16)
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	var s := H.all_active(w)
	HeatPass.new().run(w, p, NONE, NONE, s)
	var asleep := s.heat_active[0] == 0 and w.energy[a] == E_SAND_293 and w.energy[b] == E_SAND_293 + 16
	var setup2 := _pair(H.SAND, CellWorld.OWNER_POWDER, E_SAND_293, E_SAND_293 + 17)
	var w2: CellWorld = setup2[0]
	var s2 := H.all_active(w2)
	HeatPass.new().run(w2, p, NONE, NONE, s2)
	var awake := s2.heat_active[0] == 1 and w2.energy[a] == E_SAND_293 + 1 and w2.energy[b] == E_SAND_293 + 16
	var msg := ("expected [0] and 2400251 / 2400267 for 16 quanta apart, [1] and 2400252 / 2400267 for 17; "
		+ "got %s and %d / %d, %s and %d / %d") % [
			_flags(s), w.energy[a], w.energy[b], _flags(s2), w2.energy[a], w2.energy[b]]
	return H.result("heat_eps_threshold", asleep and awake, msg)


static func _test_water_pair_one_tick() -> Dictionary:
	## Water at 303 (4_964_352) beside water at 293 (4_800_512): temperature_q
	## is 4 * energy for cap 2^20, 19_857_408 and 19_202_048, diff 655_360; k =
	## 629_145 / 10 = 62_914; clamp = mul_div(2^20, 2^20, 4 * 2^21) = 2^17 =
	## 131_072; rate 62_914; q = (62_914 * 655_360) >> 22 = 41_231_319_040 >> 22
	## = 9830 (of 9830.3): 4_954_522 and 4_810_342, the sum 9_764_864
	## unchanged. Break: any slip in the chain.
	var p := H.make_props()
	var setup := _pair(H.WATER, CellWorld.OWNER_LIQUID, E_WATER_303, E_WATER_293)
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w))
	var ok := w.energy[a] == 4_954_522 and w.energy[b] == 4_810_342 and H.total_energy(w) == 9_764_864
	var msg := "expected water 4954522 / 4810342, total 9764864; got %d / %d, total %d" % [
		w.energy[a], w.energy[b], H.total_energy(w)]
	return H.result("heat_water_pair_one_tick", ok, msg)


static func _test_air_pair_below_floor() -> Dictionary:
	## Two full cells of air, one in each of two chunks, at 1378 and
	## energy_at(301, 294 << 16) = (301 * 19_267_584) >> 22 = 5_799_542_784 >>
	## 22 = 1382 (about a degree apart): temperature_q (1378 << 22) / 301 =
	## 19_201_830 and (1382 << 22) / 301 = 19_257_568, diff 55_738 (the floors
	## of the two energies, not 65_536); clamp = mul_div(301, 301, 2408) = 90_601
	## / 2408 = 37 under k = 20_971 / 10 = 2097; q = (37 * 55_738) >> 22 =
	## 2_062_306 >> 22 = 0: nothing moves, neither chunk heat-active. Break:
	## round q up, or flag chunks by diff.
	var p := H.make_props()
	var setup := _border_pair(H.AIR, CellWorld.OWNER_GAS, E_AIR_293, 0)
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	var e_294 := w.energy_at(CAP_AIR, 294 * DEG)
	w.energy[b] = e_294
	var s := H.all_active(w)
	HeatPass.new().run(w, p, NONE, NONE, s)
	var ok := (e_294 == 1382 and w.energy[a] == 1378 and w.energy[b] == 1382
		and s.heat_active[0] == 0 and s.heat_active[1] == 0)
	var msg := "expected energy_at 1382, air 1378 / 1382 unchanged, heat_active [0, 0]; got %d, %d / %d, %s" % [
		e_294, w.energy[a], w.energy[b], _flags(s)]
	return H.result("heat_air_pair_below_floor", ok, msg)


static func _test_air_pair_above_floor() -> Dictionary:
	## The same pair at 1378 and energy_at(301, 295 << 16) = (301 * 19_333_120)
	## >> 22 = 5_819_269_120 >> 22 = 1387: temperature_q (1387 << 22) / 301 =
	## 19_327_241, diff 125_411, q = (37 * 125_411) >> 22 = 4_640_207 >> 22 = 1:
	## 1379 / 1386 and both chunks heat-active. Break: flag only the chunk
	## being visited.
	var p := H.make_props()
	var setup := _border_pair(H.AIR, CellWorld.OWNER_GAS, E_AIR_293, 0)
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	var e_295 := w.energy_at(CAP_AIR, 295 * DEG)
	w.energy[b] = e_295
	var s := H.all_active(w)
	HeatPass.new().run(w, p, NONE, NONE, s)
	var ok := (e_295 == 1387 and w.energy[a] == 1379 and w.energy[b] == 1386
		and s.heat_active[0] == 1 and s.heat_active[1] == 1)
	var msg := "expected energy_at 1387, air 1379 / 1386, heat_active [1, 1]; got %d, %d / %d, %s" % [
		e_295, w.energy[a], w.energy[b], _flags(s)]
	return H.result("heat_air_pair_above_floor", ok, msg)


static func _test_orientation_mirrored() -> Dictionary:
	## The pair is oriented from the hotter cell whichever index it has:
	## water 303/293 gives 4_954_522 / 4_810_342 and water 293/303 gives
	## 4_810_342 / 4_954_522, the mirror exactly. Break: always subtract from
	## the lower index.
	var p := H.make_props()
	var setup := _pair(H.WATER, CellWorld.OWNER_LIQUID, E_WATER_303, E_WATER_293)
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w))
	var setup2 := _pair(H.WATER, CellWorld.OWNER_LIQUID, E_WATER_293, E_WATER_303)
	var w2: CellWorld = setup2[0]
	HeatPass.new().run(w2, p, NONE, NONE, H.all_active(w2))
	var ok := (w.energy[a] == 4_954_522 and w.energy[b] == 4_810_342
		and w2.energy[a] == 4_810_342 and w2.energy[b] == 4_954_522)
	var msg := "expected 4954522 / 4810342 hot first and 4810342 / 4954522 cold first; got %d / %d and %d / %d" % [
		w.energy[a], w.energy[b], w2.energy[a], w2.energy[b]]
	return H.result("heat_orientation_mirrored", ok, msg)


static func _test_zero_mass_pair() -> Dictionary:
	## An empty open cell beside hot water: the empty cell has thermal mass 0
	## and no exchange involves it (4.3), so the water keeps 4_964_352, the
	## empty cell holds 0, the chunk sleeps and nothing is marked. Break: treat
	## cap 0 as a tiny mass.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var a := w.idx(1, 1)
	var b := w.idx(2, 1)
	w.add_portion(a, H.WATER, ONE, CellWorld.OWNER_LIQUID)
	w.energy[a] = E_WATER_303
	var s := H.awake(w)
	HeatPass.new().run(w, p, NONE, NONE, s)
	var ok := (w.energy[a] == E_WATER_303 and w.energy[b] == 0 and s.heat_active[0] == 0
		and s.changed[0] == 0)
	var msg := "expected water 4964352, empty 0, heat_active [0], changed 0; got %d, %d, %s, %d" % [
		w.energy[a], w.energy[b], _flags(s), s.changed[0]]
	return H.result("heat_zero_mass_pair", ok, msg)


static func _test_clamp_never_overshoots() -> Dictionary:
	## Iron wall (cap 907_749) at 1000 degrees (14_183_578, temperature_q
	## 65_535_999) beside air (cap 301) at 293 (1378, 19_201_830): diff
	## 46_334_169; clamp = mul_div(907_749, 301, 4 * 908_050) = 273_232_449 /
	## 3_632_200 = 75 under k = 2097; q = (75 * 46_334_169) >> 22 =
	## 3_475_062_675 >> 22 = 828. The energy that would equalise the pair is
	## mul_div(907_749 * 301 / 908_050, diff, 2^22) = (300 * 46_334_169) >> 22 =
	## 3314, and q is at most that (4 * 828 = 3312); the air ends at 2206,
	## temperature_q 30_739_649, below the iron's 65_532_173. Break: clamp to
	## the smaller cap instead of the quarter harmonic.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var iron := w.idx(1, 1)
	var air := w.idx(2, 1)
	_wall(w, iron, H.IRON, E_IRON_1000)
	w.add_portion(air, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.energy[air] = E_AIR_293
	var diff := w.temperature_q(iron, p) - w.temperature_q(air, p)
	var equalising := FixedMath.mul_div(CAP_IRON * CAP_AIR / (CAP_IRON + CAP_AIR), diff, 1 << 22)
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w))
	var q := E_IRON_1000 - w.energy[iron]
	var t_iron := w.temperature_q(iron, p)
	var t_air := w.temperature_q(air, p)
	var ok := (diff == 46_334_169 and equalising == 3314 and q == 828 and q <= equalising
		and w.energy[air] == 2206 and t_air == 30_739_649 and t_iron == 65_532_173 and t_air < t_iron)
	var msg := ("expected diff 46334169, equalising 3314, q 828 (at most the equalising energy), air 2206 at 30739649 "
		+ "below iron at 65532173; got diff %d, equalising %d, q %d, air %d at %d, iron at %d") % [
			diff, equalising, q, w.energy[air], t_air, t_iron]
	return H.result("heat_clamp_never_overshoots", ok, msg)


static func _test_burner_source() -> Dictionary:
	## One iron burner cell (a wall, cap 907_749) at ambient energy 4_155_788,
	## burner on, one tick with no neighbours: energy == energy_at(907_749,
	## 800 << 16) == (907_749 * 52_428_800) >> 22 == 47_592_190_771_200 >> 22
	## == 11_346_862 and burner_energy_in == 11_346_862 - 4_155_788 ==
	## 7_191_074; a second tick changes nothing and books 0; the burner off
	## leaves the energy. Break: add a power instead of setting the target, or
	## book the target instead of the difference.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	_wall(w, c, H.IRON, 0)
	w.set_ambient(c, p)
	var e0 := w.energy[c]
	var hp := HeatPass.new()
	hp.burner_on = true
	var cells := PackedInt32Array([c])
	hp.run(w, p, cells, NONE, H.all_active(w))
	var e1 := w.energy[c]
	var in1 := hp.burner_energy_in
	var out1 := hp.burner_energy_out
	hp.run(w, p, cells, NONE, H.all_active(w))
	var e2 := w.energy[c]
	var in2 := hp.burner_energy_in
	var out2 := hp.burner_energy_out
	hp.burner_on = false
	hp.run(w, p, cells, NONE, H.all_active(w))
	var ok := (e0 == 4_155_788 and w.energy_at(CAP_IRON, 800 * DEG) == 11_346_862
		and e1 == 11_346_862 and in1 == 7_191_074 and out1 == 0
		and e2 == 11_346_862 and in2 == 0 and out2 == 0 and w.energy[c] == 11_346_862)
	var msg := ("expected ambient 4155788, then 11346862 (7191074 in, 0 out), then 11346862 (0, 0), "
		+ "then 11346862 with the burner off; got %d, %d (%d, %d), %d (%d, %d), %d") % [
			e0, e1, in1, out1, e2, in2, out2, w.energy[c]]
	return H.result("heat_burner_source", ok, msg)


static func _test_burner_bounded() -> Dictionary:
	## The burner is bounded (4.5): an iron burner wall at (1,1) beside a full
	## cell of iron at (2,1) and water at (1,2), all at ambient, run 200 ticks
	## with the burner on and the sleep tracker ticking: no cell's
	## temperature_q ever exceeds 800 << 16 = 52_428_800 (the burner cell
	## itself reads (11_346_862 << 22) / 907_749 = 52_428_797, and the clamp
	## keeps a cooler cell below the hotter one), and total energy after each
	## tick equals before plus the booked burner energy. End state pinned by
	## replay: burner 11_346_862 (set every tick), iron 11_346_855, water
	## 13_107_153. Break: add a fixed power per tick.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var burner := w.idx(1, 1)
	var iron := w.idx(2, 1)
	var water := w.idx(1, 2)
	_wall(w, burner, H.IRON, 0)
	w.add_portion(iron, H.IRON, ONE, CellWorld.OWNER_POWDER)
	w.add_portion(water, H.WATER, ONE, CellWorld.OWNER_LIQUID)
	w.reset_energy_ambient(p)
	var s := ChunkSleep.new(w.width, w.height)
	var hp := HeatPass.new()
	hp.burner_on = true
	var cells := PackedInt32Array([burner])
	var watched: Array[int] = [burner, iron, water]
	var limit := 800 * DEG
	var hottest := 0
	var ledger := true
	for _i in range(200):
		var before := H.total_energy(w)
		s.begin_tick()
		hp.run(w, p, cells, NONE, s)
		ledger = ledger and _ledger_ok(hp, before, H.total_energy(w))
		for cell in watched:
			hottest = maxi(hottest, w.temperature_q(cell, p))
	var ok := (ledger and hottest <= limit and hottest == 52_428_797 and w.energy[burner] == E_IRON_800
		and w.energy[iron] == 11_346_855 and w.energy[water] == 13_107_153)
	var msg := ("expected the ledger equality every tick, hottest temperature_q 52428797 at most 52428800, "
		+ "end energies 11346862 / 11346855 / 13107153; got ledger %s, hottest %d, %d / %d / %d") % [
			str(ledger), hottest, w.energy[burner], w.energy[iron], w.energy[water]]
	return H.result("heat_burner_bounded", ok, msg)


static func _test_boundary_ledger() -> Dictionary:
	## The boundary books what it moves: a boundary water cell at 303
	## (4_964_352) loses d = (4_964_352 - 4_800_512) / 10 = 16_384 as
	## boundary_energy_out to 4_947_968; one at 283 (4_636_672) in the same
	## list, two cells away so no pair joins them, gains (4_800_512 -
	## 4_636_672) / 10 = 16_384 as boundary_energy_in to 4_653_056; the T2
	## equality holds with both booked. Break: book only one direction.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var hot := w.idx(1, 1)
	var cold := w.idx(3, 3)
	w.add_portion(hot, H.WATER, ONE, CellWorld.OWNER_LIQUID)
	w.add_portion(cold, H.WATER, ONE, CellWorld.OWNER_LIQUID)
	w.energy[hot] = E_WATER_303
	w.energy[cold] = E_WATER_283
	var e0 := H.total_energy(w)
	var hp := HeatPass.new()
	hp.run(w, p, NONE, PackedInt32Array([hot, cold]), H.all_active(w))
	var ok := (w.energy[hot] == 4_947_968 and hp.boundary_energy_out == 16_384
		and w.energy[cold] == 4_653_056 and hp.boundary_energy_in == 16_384
		and _ledger_ok(hp, e0, H.total_energy(w)))
	var msg := "expected hot 4947968 (16384 out), cold 4653056 (16384 in), ledger equal; got %d (%d out), %d (%d in), total %d from %d" % [
		w.energy[hot], hp.boundary_energy_out, w.energy[cold], hp.boundary_energy_in, H.total_energy(w), e0]
	return H.result("heat_boundary_ledger", ok, msg)


static func _test_exact_sleeping() -> Dictionary:
	## Exact sleeping (R5, P5): water 303/293 across a chunk border, the tracker
	## ticking, runs until the tick where q == 0. Pinned by replay: the 78th
	## tick is the first that moves nothing, with the pair at 4_882_440 /
	## 4_882_424 (temperature_q diff 64, (62_914 * 64) >> 22 = 4_026_496 >> 22 =
	## 0). Then heat_active is 0 for both chunks, the next tick (chunks
	## asleep) changes no energy, and a tick with every chunk forced awake
	## changes none either: the sleeping chunk gives the state a visited one
	## would. Break: flag chunks by a temperature threshold.
	var p := H.make_props()
	var setup := _border_pair(H.WATER, CellWorld.OWNER_LIQUID, E_WATER_303, E_WATER_293)
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	var s := ChunkSleep.new(w.width, w.height)
	var hp := HeatPass.new()
	var quiet_tick := 0
	for i in range(1, 500):
		s.begin_tick()
		hp.run(w, p, NONE, NONE, s)
		if s.heat_active[0] == 0 and s.heat_active[1] == 0:
			quiet_tick = i
			break
	var e_a := w.energy[a]
	var e_b := w.energy[b]
	var h0 := w.state_hash()
	s.begin_tick()
	hp.run(w, p, NONE, NONE, s)
	var asleep_same := w.state_hash() == h0 and s.active[0] == 0 and s.active[1] == 0
	s.mark_all()
	hp.run(w, p, NONE, NONE, s)
	var visited_same := w.state_hash() == h0 and s.heat_active[0] == 0 and s.heat_active[1] == 0
	var ok := quiet_tick == 78 and e_a == 4_882_440 and e_b == 4_882_424 and asleep_same and visited_same
	var msg := ("expected the first quiet tick at 78 with 4882440 / 4882424, the same hash after an asleep tick "
		+ "and after a forced visit; got tick %d with %d / %d, asleep same %s, visited same %s") % [
			quiet_tick, e_a, e_b, str(asleep_same), str(visited_same)]
	return H.result("heat_exact_sleeping", ok, msg)


static func _test_total_ledger_equality() -> Dictionary:
	## T2 over a scene: a 16x16 world with an iron wall along the bottom row
	## (the burner list), air in every other cell at ambient, the top row of
	## air at 373 (1754 each, the boundary list) and a 4x4 block of sand over
	## the air at (6..9, 6..9) at 1273 (cap 524_588, energy floor(524_588 *
	## 1273 / 64) = 10_434_383), burner on, 20 ticks with the tracker ticking:
	## after every tick total_energy == before + burner_energy_in -
	## burner_energy_out + boundary_energy_in - boundary_energy_out, and the
	## end total equals the start plus the sum of the bookings. The first tick
	## books 16 * 7_191_074 = 115_057_184 in at the burner and something out at
	## the boundary. End total pinned by replay: 348_874_846. Break: apply a
	## burner change without booking it, or relax a cell outside the ledger.
	var p := H.make_props()
	var w := CellWorld.new(16, 16)
	var burner := PackedInt32Array()
	var boundary := PackedInt32Array()
	for x in range(16):
		_wall(w, w.idx(x, 15), H.IRON, 0)
		burner.append(w.idx(x, 15))
		boundary.append(w.idx(x, 0))
	H.fill_air(w, p)
	for x in range(16):
		w.energy[w.idx(x, 0)] = E_AIR_373
	for y in range(6, 10):
		for x in range(6, 10):
			var c := w.idx(x, y)
			w.add_portion(c, H.SAND, ONE, CellWorld.OWNER_POWDER)
			w.energy[c] = w.energy_at(w.thermal_mass(c, p), 1273 * DEG)
	var e0 := H.total_energy(w)
	var s := ChunkSleep.new(w.width, w.height)
	var hp := HeatPass.new()
	hp.burner_on = true
	var booked := 0
	var every_tick := true
	var first_in := 0
	var first_out := 0
	for i in range(20):
		var before := H.total_energy(w)
		s.begin_tick()
		hp.run(w, p, burner, boundary, s)
		every_tick = every_tick and _ledger_ok(hp, before, H.total_energy(w))
		booked += hp.burner_energy_in - hp.burner_energy_out + hp.boundary_energy_in - hp.boundary_energy_out
		if i == 0:
			first_in = hp.burner_energy_in
			first_out = hp.boundary_energy_out
	var e_end := H.total_energy(w)
	var ok := (every_tick and e_end == e0 + booked and first_in == 115_057_184 and first_out > 0
		and e_end == 348_874_846)
	var msg := ("expected the equality every tick, end %d == start %d + booked %d, first tick 115057184 in and "
		+ "boundary out above 0, end total 348874846; got every tick %s, end %d, first %d in and %d out") % [
			e0 + booked, e0, booked, str(every_tick), e_end, first_in, first_out]
	return H.result("heat_total_ledger_equality", ok, msg)


static func _test_range_iron_ceiling() -> Dictionary:
	## The energy range (4.4): an iron wall at the 10_000 degree ceiling holds
	## energy_at(907_749, 10_000 << 16) = (907_749 * 655_360_000) >> 22 =
	## 594_902_384_640_000 >> 22 = 141_835_781 (8657 energy units, under the
	## 131_072-unit cell ceiling; the product and the temperature chain's
	## 141_835_781 << 22 both sit under 2^63). A tick beside a full cell of
	## ambient air (1378): temperature_q 655_359_998 and 19_201_830, diff
	## 636_158_168, rate 75 (the iron-air clamp), q = (75 * 636_158_168) >> 22
	## = 47_711_862_600 >> 22 = 11_375: iron 141_824_406, air 12_753 (2711
	## degrees), both non-negative, the sum 141_837_159 kept. Break: form the
	## product in 32 bits.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var iron := w.idx(1, 1)
	var air := w.idx(2, 1)
	_wall(w, iron, H.IRON, w.energy_at(CAP_IRON, 10_000 * DEG))
	w.add_portion(air, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.energy[air] = E_AIR_293
	var e0 := H.total_energy(w)
	var t0 := w.temperature_q(iron, p)
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w))
	var ok := (e0 == 141_835_781 + 1378 and t0 == 655_359_998 and w.energy[iron] == 141_824_406
		and w.energy[air] == 12_753 and w.energy[iron] >= 0 and w.energy[air] >= 0
		and H.total_energy(w) == e0)
	var msg := "expected iron 141835781 (655359998) then 141824406 / air 12753, total 141837159 kept; got %d (%d) then %d / %d, total %d" % [
		e0 - 1378, t0, w.energy[iron], w.energy[air], H.total_energy(w)]
	return H.result("heat_range_iron_ceiling", ok, msg)


static func _test_range_liquid_portion() -> Dictionary:
	## The conduction's range row for a liquid portion (exact design 4.4,
	## T3; rulings R65 and R135 of the liquids plan's ledger): two
	## neighbour cells, each holding a liquid portion at its bound,
	## CellWorld.PORTION_MAX_Q = 2^25 quanta, of Dense, a liquid at the
	## registry's ceiling (density 1_999_999 ppm by heat capacity
	## 2_000_000 ppm, quanta 2_097_150 and 2^21; conductivity 600_000 ppm,
	## 629_145), one at the 10_000-degree ceiling and one at ambient.
	## Thermal mass of each: ((2^25 * 2_097_150) >> 20 = 67_108_800, times
	## 2^21 >> 20) = 134_217_600. Energies: 134_217_600 * 10_000 / 64 =
	## 20_971_500_000 and 134_217_600 * 293 / 64 = 614_464_950, both exact;
	## temperatures 655_360_000 and 19_202_048, diff 636_157_952. The
	## rate: k = 629_145 / 10 = 62_914; the clamp mul_div(134_217_600,
	## 134_217_600, 4 * 268_435_200) = 16_777_200, an eighth of the mass,
	## its product 134_217_600^2 of 54 bits (six such portions in each
	## cell make it 60 bits: the line holds at the bound with room); the
	## rate is k. q = (62_914 * 636_157_952) >> 22 = 40_023_241_392_128
	## >> 22 = 9_542_284: the hot cell holds 20_961_957_716 and the cold
	## 624_007_234, the sum 21_585_964_950 kept. Break: form the clamp's
	## product or the shifted energy in 32 bits.
	var p := LiquidTestHelpers.dense_props()
	var dense := LiquidTestHelpers.DENSE
	var w := CellWorld.new(4, 4)
	var hot := w.idx(1, 1)
	var cold := w.idx(2, 1)
	w.add_portion(hot, dense, CellWorld.PORTION_MAX_Q, CellWorld.OWNER_LIQUID)
	w.add_portion(cold, dense, CellWorld.PORTION_MAX_Q, CellWorld.OWNER_LIQUID)
	var cap := w.thermal_mass(hot, p)
	w.energy[hot] = w.energy_at(cap, 10_000 * DEG)
	w.energy[cold] = w.energy_at(cap, 293 * DEG)
	var before: Array[int] = [cap, w.energy[hot], w.energy[cold], w.temperature_q(hot, p), w.temperature_q(cold, p)]
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w))
	var after: Array[int] = [w.energy[hot], w.energy[cold], H.total_energy(w)]
	var ok := before == [134_217_600, 20_971_500_000, 614_464_950, 655_360_000, 19_202_048] and after == [20_961_957_716, 624_007_234, 21_585_964_950]
	var msg := "expected [thermal mass, the hot cell's energy, the cold cell's, their temperatures] = [134217600, 20971500000, 614464950, 655360000, 19202048] and after a tick [hot, cold, total] = [20961957716, 624007234, 21585964950]; got %s and %s" % [
		str(before), str(after)]
	return H.result("heat_range_liquid_portion", ok, msg)


static func _test_clamp_binds_at_the_portion_bound() -> Dictionary:
	## The conduction clamp at the portion's bound, where it is the rate
	## (exact design 4.4, T3; the tests' review of the safety item,
	## Important 2 a: in heat_range_liquid_portion the rate is k, so no
	## figure there leans on the clamp's product). The two cells of that
	## test, each holding a liquid portion at its bound of a liquid at the
	## registry's ceiling, here Quick, whose conductivity is 256_000_000
	## ppm: conductivity_q 256_000_000 * 2^20 / 10^6 = 268_435_456 = 2^28
	## (a cell's mean, mul_div((2^25 * 2^28) >> 20, 2^20, 2^25), is 2^28
	## again), so k = 2^28 / 10 = 26_843_545, above the clamp
	## mul_div(134_217_600, 134_217_600, 4 * 268_435_200) = 16_777_200,
	## whose product 134_217_600^2 = 18_014_364_149_760_000 has 54 bits.
	## The rate is the clamp: q = (16_777_200 * 636_157_952) >> 22. The
	## product: 2^24 * 636_157_952 = 10_672_959_370_821_632, less 16 *
	## 636_157_952 = 10_178_527_232, is 10_672_949_192_294_400; shifted by
	## 22 it is 2_544_629_381 (the remainder 1_048_576). The hot cell holds
	## 20_971_500_000 - 2_544_629_381 = 18_426_870_619 and the cold
	## 614_464_950 + 2_544_629_381 = 3_159_094_331, the sum 21_585_964_950
	## kept. Break: form the clamp's product in fewer than 54 bits (at 53
	## the clamp reads 8_388_583 and q 1_272_312_112).
	var p := H.make_props()
	var quick := p.add_ppm("Quick", SubstanceDef.Phase.LIQUID, 1_999_999, 2_000_000, 256_000_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	var w := CellWorld.new(4, 4)
	var hot := w.idx(1, 1)
	var cold := w.idx(2, 1)
	w.add_portion(hot, quick, CellWorld.PORTION_MAX_Q, CellWorld.OWNER_LIQUID)
	w.add_portion(cold, quick, CellWorld.PORTION_MAX_Q, CellWorld.OWNER_LIQUID)
	var cap := w.thermal_mass(hot, p)
	w.energy[hot] = w.energy_at(cap, 10_000 * DEG)
	w.energy[cold] = w.energy_at(cap, 293 * DEG)
	var before: Array[int] = [p.conductivity_q[quick], w.conductivity_of(hot, p), cap, w.energy[hot], w.energy[cold]]
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w))
	var after: Array[int] = [w.energy[hot], w.energy[cold], H.total_energy(w)]
	var ok := (before == [268_435_456, 268_435_456, 134_217_600, 20_971_500_000, 614_464_950] and after == [18_426_870_619, 3_159_094_331, 21_585_964_950]
		and 134_217_600 * 134_217_600 == 18_014_364_149_760_000 and 16_777_200 * 636_157_952 == 10_672_949_192_294_400)
	var msg := "expected [Quick's conductivity_q, a cell's mean, its thermal mass, the hot cell's energy, the cold cell's] = [268435456, 268435456, 134217600, 20971500000, 614464950] and after a tick [hot, cold, total] = [18426870619, 3159094331, 21585964950]; got %s then %s" % [
		str(before), str(after)]
	return H.result("heat_clamp_binds_at_the_portion_bound", ok, msg)


static func _moved_by_air_pair(substeps: int) -> int:
	## Air 1387 / 1378 in a 4x4 world for one tick at the given substep count:
	## the energy the hot cell lost.
	var p := H.make_props()
	var setup := _pair(H.AIR, CellWorld.OWNER_GAS, 1387, E_AIR_293)
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var hp := HeatPass.new()
	hp.substeps = substeps
	hp.run(w, p, NONE, NONE, H.all_active(w))
	return 1387 - w.energy[a]


static func _test_substeps_two() -> Dictionary:
	## A substep is a fraction of the tick (core design 7.2): with substeps n
	## the per-substep rate is min(cond) / (TICK_HZ * n) under the quarter
	## clamp applied per substep. Water 303/293 (4_964_352 / 4_800_512,
	## temperature_q 4 * energy) with substeps 2: k = 629_145 / 20 = 31_457
	## under clamp 131_072; the first cycle sees 19_857_408 / 19_202_048 (diff
	## 655_360) and moves q1 = (31_457 * 655_360) >> 22 = 20_615_659_520 >> 22 =
	## 4915 to 4_959_437 / 4_805_427; the second re-derives 19_837_748 /
	## 19_221_708 (diff 616_040) and moves q2 = (31_457 * 616_040) >> 22 =
	## 19_378_770_280 >> 22 = 4620 to 4_954_817 / 4_810_047: 9535 in all, below
	## the single-substep 9830 (geometric decay within the tick). A
	## clamp-limited pair moves at least as much with more substeps: air 1387 /
	## 1378 (k = 20_971 / 20 = 1048 over clamp 37) moves 1 in the first cycle
	## (diff 125_411) and 0 in the second (19_313_306 - 19_215_764 = 97_542,
	## (37 * 97_542) >> 22 = 3_609_054 >> 22 = 0), the 1 of a single substep.
	## Break: divide k by TICK_HZ only, or clamp once per tick.
	var p := H.make_props()
	var k := 629_145 / (FixedMath.TICK_HZ * 2)
	var rate := mini(k, 131_072)
	var q1 := (rate * (4 * E_WATER_303 - 4 * E_WATER_293)) >> 22
	var hot_1 := E_WATER_303 - q1
	var cold_1 := E_WATER_293 + q1
	var q2 := (rate * (4 * hot_1 - 4 * cold_1)) >> 22
	var setup := _pair(H.WATER, CellWorld.OWNER_LIQUID, E_WATER_303, E_WATER_293)
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	var hp := HeatPass.new()
	hp.substeps = 2
	hp.run(w, p, NONE, NONE, H.all_active(w))
	var setup2 := _pair(H.WATER, CellWorld.OWNER_LIQUID, E_WATER_303, E_WATER_293)
	var w2: CellWorld = setup2[0]
	HeatPass.new().run(w2, p, NONE, NONE, H.all_active(w2))
	var single := E_WATER_303 - w2.energy[a]
	var air_two := _moved_by_air_pair(2)
	var air_one := _moved_by_air_pair(1)
	var ok := (k == 31_457 and q1 == 4915 and q2 == 4620 and q1 + q2 == 9535
		and w.energy[a] == hot_1 - q2 and w.energy[b] == cold_1 + q2
		and w.energy[a] == 4_954_817 and w.energy[b] == 4_810_047
		and single == 9830 and q1 + q2 < single
		and air_two == 1 and air_one == 1 and air_two >= air_one)
	var msg := ("expected k 31457, q1 4915, q2 4620 (9535 below the single-substep 9830), water 4954817 / 4810047, "
		+ "air pair 1 with two substeps and 1 with one; got k %d, q1 %d, q2 %d, single %d, water %d / %d, "
		+ "air %d and %d") % [k, q1, q2, single, w.energy[a], w.energy[b], air_two, air_one]
	return H.result("heat_substeps_two", ok, msg)


static func _air_world(width: int, height: int, p: CellProps) -> CellWorld:
	## A width by height world with FRAC_ONE of air in every cell, each at
	## ambient: thermal mass 301, energy e_ambient(301) = 1378.
	var w := CellWorld.new(width, height)
	H.fill_air(w, p)
	return w


static func _is_settled(s: ChunkSleep, cycles: int) -> bool:
	## What "settled" says of a sleeper behind its first heat run: the run
	## marked nothing, left no chunk heat-active and left the record of
	## heat's cycles at cycles.
	return s.changed.count(1) == 0 and s.heat_active.count(1) == 0 and s.heat_cycles == cycles


static func _test_visited_chunks_count() -> Dictionary:
	## Rule W4's count (pass-speed design E3): visited_chunks is the chunks
	## the run's conduction visited, summed over its cycles. 24 by 8 of air at
	## ambient is three chunks in a row and every pair a tie, so no run moves
	## anything. Run 1 follows the construction and one begin_tick: every
	## chunk is heat-active, 3 are visited, heat_active becomes [0, 0, 0], a
	## run of one cycle that visited every chunk writes the record 1, and the
	## run leaves the sleeper's count of ticks, 1, in heat_ticks. Then cell 0
	## is marked (chunk 0, nothing written) and begin_tick makes active
	## [1, 1, 0], chunk 1 woken by its neighbour's mark alone: run 2, which
	## finds one begin_tick since run 1 and no chunk marked since it, visits
	## chunk 0 only, 1, where the same sequence with by_marks false visits
	## both active chunks, 2, as today. Run 2 visited fewer than every chunk
	## and leaves the record at 1, the switch on or off, and heat_ticks at 2.
	## No run of the four changes the world's hash. Break: _leave does not
	## keep the record (it stays 0, the rule is never on and run 2 visits 2);
	## or _leave does not record the ticks (heat_ticks stays 0, run 2 finds
	## two begin_ticks behind it, clears the record and visits 2).
	var p := H.make_props()
	var visited := PackedInt32Array()
	var records := PackedInt32Array()
	var ticks := PackedInt32Array()
	var quiet := true
	var same := true
	for on: bool in [true, false]:
		var w := _air_world(24, 8, p)
		var h0 := w.state_hash()
		var s := ChunkSleep.new(w.width, w.height)
		var hp := HeatPass.new()
		hp.by_marks = on
		s.begin_tick()
		hp.run(w, p, NONE, NONE, s)
		visited.append(hp.visited_chunks)
		records.append(s.heat_cycles)
		ticks.append(s.heat_ticks)
		quiet = quiet and s.heat_active == PackedInt32Array([0, 0, 0])
		same = same and w.state_hash() == h0
		s.mark_cell(0)
		s.begin_tick()
		hp.run(w, p, NONE, NONE, s)
		visited.append(hp.visited_chunks)
		records.append(s.heat_cycles)
		ticks.append(s.heat_ticks)
		quiet = quiet and s.heat_active == PackedInt32Array([0, 0, 0])
		same = same and w.state_hash() == h0
	var ok := (visited == PackedInt32Array([3, 1, 3, 2]) and records == PackedInt32Array([1, 1, 1, 1])
		and ticks == PackedInt32Array([1, 2, 1, 2]) and quiet and same)
	var msg := ("expected visited_chunks [3, 1, 3, 2], the record [1, 1, 1, 1] and heat_ticks [1, 2, 1, 2] over the "
		+ "two runs with by_marks on, then off, heat_active [0, 0, 0] after each and the hash unchanged; got %s, %s "
		+ "and %s, quiet %s, hash unchanged %s") % [str(visited), str(records), str(ticks), str(quiet), str(same)]
	return H.result("heat_visited_chunks_count", ok, msg)


static func _hot_case(size: Vector2i, hot: Vector2i, across: Vector2i, on: bool, settle_cycles: int = 1,
		run_cycles: int = 1, late: bool = false) -> Dictionary:
	## A size.x by size.y world of air at ambient under a pass with by_marks
	## as given, settled by a run of settle_cycles cycles (a new sleeper,
	## begin_tick, one heat run); then the cell hot is written to 1754, a full
	## cell of air's energy at 373 K, and marked, then begin_tick and one run
	## of run_cycles cycles. With late the write comes behind the begin_tick:
	## cell 0 is marked (chunk 0, nothing written), begin_tick, then the write
	## and its mark, then the run. Returns "settled" (_is_settled behind the
	## first run), "active" and "woken" (active and neighbour_woken as the
	## second run found them), "visited" (the second run's visited_chunks),
	## "gained" (what the cell across holds above the 1378 it had), "hash" and
	## "heat" (heat_active) as the second run left them.
	var p := H.make_props()
	var w := _air_world(size.x, size.y, p)
	var s := ChunkSleep.new(w.width, w.height)
	var hp := HeatPass.new()
	hp.by_marks = on
	hp.substeps = settle_cycles
	s.begin_tick()
	hp.run(w, p, NONE, NONE, s)
	var settled := _is_settled(s, settle_cycles)
	var cell := w.idx(hot.x, hot.y)
	if late:
		s.mark_cell(0)
		s.begin_tick()
	w.energy[cell] = E_AIR_373
	s.mark_cell(cell)
	if not late:
		s.begin_tick()
	hp.substeps = run_cycles
	var active := s.active.duplicate()
	var woken := s.neighbour_woken.duplicate()
	hp.run(w, p, NONE, NONE, s)
	return {"settled": settled, "active": active, "woken": woken, "visited": hp.visited_chunks,
		"gained": w.energy[w.idx(across.x, across.y)] - E_AIR_293, "hash": w.state_hash(),
		"heat": s.heat_active.duplicate()}


static func _test_neighbour_woken_border_pair() -> Dictionary:
	## A chunk woken by its neighbour's mark alone is passed by, and the pair
	## it shares with the marked chunk is weighed from the marked side on
	## every side (pass-speed design E2, rule W4). Three placements of one hot
	## cell of air beside a chunk border, each world settled first: 16 by 8
	## with (7, 3) hot, the last column of chunk 0, whose right pair crosses
	## to (8, 3); 16 by 8 with (8, 3) hot, the first column of chunk 1, whose
	## left pair to (7, 3) is listed by chunk 1 only because the chunk to its
	## left is not visited; 8 by 16 with (3, 8) hot, the first row of the
	## lower chunk, whose up pair to (3, 7) is listed likewise. The pair's
	## flux by the chain _conduct_chunk's pair loop writes (the statements
	## HeatPass._exchange held before the walk was one loop): air 1754 beside
	## air 1378, thermal mass 301
	## both; temperatures (1754 << 22) / 301 = 24_441_226 and (1378 << 22) /
	## 301 = 19_201_830, diff 5_239_396; k = 20_971 / 10 = 2097; clamp =
	## mul_div(301, 301, 4 * 602) = 90_601 / 2408 = 37; rate 37; q = (37 *
	## 5_239_396) >> 22 = 193_857_652 >> 22 = 46. In each placement the marked
	## chunk alone is visited, 1 (with the rule off 2, as today), the cell
	## across gained exactly 46, the pair moved so both chunks are heat-active
	## [1, 1], and the hash and heat_active equal the off run's. Break:
	## _conduct_chunk's left_sleeps and up_sleeps read "heat-active or active"
	## in place of _visits (the second and third placements exchange nothing
	## across the border).
	var cases: Array = [
		[Vector2i(16, 8), Vector2i(7, 3), Vector2i(8, 3)],
		[Vector2i(16, 8), Vector2i(8, 3), Vector2i(7, 3)],
		[Vector2i(8, 16), Vector2i(3, 8), Vector2i(3, 7)],
	]
	var ok := true
	var got := PackedStringArray()
	for c: Array in cases:
		var on := _hot_case(c[0], c[1], c[2], true)
		var off := _hot_case(c[0], c[1], c[2], false)
		ok = (ok and on["settled"] == true and off["settled"] == true and on["visited"] == 1 and off["visited"] == 2
			and on["gained"] == 46 and off["gained"] == 46 and on["heat"] == PackedInt32Array([1, 1])
			and on["hash"] == off["hash"] and on["heat"] == off["heat"])
		got.append("settled %s / %s, visited %d / %d, gained %d / %d, heat_active %s / %s, hashes equal %s" % [
			str(on["settled"]), str(off["settled"]), on["visited"], off["visited"], on["gained"], off["gained"],
			str(on["heat"]), str(off["heat"]), str(on["hash"] == off["hash"])])
	var msg := ("expected in each of the three placements, on / off: settled true / true, visited 1 / 2, gained 46 "
		+ "/ 46, heat_active [1, 1] / [1, 1], hashes equal; got %s") % "; ".join(got)
	return H.result("heat_neighbour_woken_border_pair", ok, msg)


static func _test_marked_since_begin_tick_visited() -> Dictionary:
	## A chunk woken by a neighbour's mark alone and then marked itself,
	## between begin_tick and the heat run, is visited (plan Review Focus 5: a
	## caller outside the tick's flow): the rule is off for a run that begins
	## with any chunk marked since begin_tick (ruling PS-R16). 16 by 8
	## settled; cell 0 marked and begin_tick, so chunk 1 is active with no
	## mark of its own; then (12, 3), inside chunk 1, is written to 1754 and
	## marked. The run visits both chunks, 2, on and off; (13, 3) gained the
	## flux of its pair with (12, 3), 46 by the chain of
	## heat_neighbour_woken_border_pair (the same two energies and thermal
	## masses); the pairs that moved are all inside chunk 1, heat_active
	## [0, 1]; the hash equals the off run's. Break: the clause "no chunk
	## marked at the run's entry" dropped from _enter (chunk 1 is passed by:
	## visited_chunks reads 1 and (13, 3) gains nothing).
	var on := _hot_case(Vector2i(16, 8), Vector2i(12, 3), Vector2i(13, 3), true, 1, 1, true)
	var off := _hot_case(Vector2i(16, 8), Vector2i(12, 3), Vector2i(13, 3), false, 1, 1, true)
	var ok: bool = (on["settled"] == true and off["settled"] == true and on["visited"] == 2 and off["visited"] == 2
		and on["gained"] == 46 and off["gained"] == 46 and on["heat"] == PackedInt32Array([0, 1])
		and on["hash"] == off["hash"] and on["heat"] == off["heat"])
	var msg := ("expected on / off: settled true / true, visited 2 / 2, (13,3) gained 46 / 46, heat_active [0, 1] / "
		+ "[0, 1], hashes equal; got settled %s / %s, visited %d / %d, gained %d / %d, heat_active %s / %s, hashes "
		+ "equal %s") % [str(on["settled"]), str(off["settled"]), on["visited"], off["visited"], on["gained"],
			off["gained"], str(on["heat"]), str(off["heat"]), str(on["hash"] == off["hash"])]
	return H.result("heat_marked_since_begin_tick_visited", ok, msg)


static func _test_mark_in_sleeping_chunk_visits_as_today() -> Dictionary:
	## A mark made between begin_tick and the heat run in a chunk that sleeps,
	## beside a chunk woken by a neighbour's mark alone (plan Review Focus 5;
	## ruling PS-R16): the run visits as today, because the rule is off for a
	## run that begins with any chunk marked since begin_tick. 24 by 8
	## settled; cell 0 marked and begin_tick: active [1, 1, 0], neighbour_woken
	## [0, 1, 0]. Then (16, 3), the first column of chunk 2, which is neither
	## active nor heat-active, is written to 1754 and marked. Today's run
	## visits the two active chunks, 2, and chunk 1 lists its right pair
	## (15, 3)-(16, 3), which no other chunk weighs since chunk 2 is not
	## visited: air 1378 beside air 1754 moves 46 by the chain of
	## heat_neighbour_woken_border_pair, so (15, 3) gained 46, and the pair
	## that moved keeps chunks 1 and 2 heat-active, [0, 1, 1]. The run with
	## by_marks on does the same: 2 visited, 46 gained, the hash and
	## heat_active equal to the off run's. Break: the mark read for the
	## chunk's own `changed` alone, in _visits, as the rule was first built
	## (chunk 1, itself unmarked, is passed by: visited_chunks reads 1 and
	## (15, 3) gains nothing).
	var on := _hot_case(Vector2i(24, 8), Vector2i(16, 3), Vector2i(15, 3), true, 1, 1, true)
	var off := _hot_case(Vector2i(24, 8), Vector2i(16, 3), Vector2i(15, 3), false, 1, 1, true)
	var ok := true
	for r: Dictionary in [on, off]:
		ok = (ok and r["settled"] == true and r["active"] == PackedInt32Array([1, 1, 0])
			and r["woken"] == PackedInt32Array([0, 1, 0]) and r["visited"] == 2 and r["gained"] == 46
			and r["heat"] == PackedInt32Array([0, 1, 1]))
	ok = ok and on["hash"] == off["hash"] and on["heat"] == off["heat"]
	var msg := ("expected on / off: settled true / true, active [1, 1, 0] and neighbour_woken [0, 1, 0] before the "
		+ "run, visited 2 / 2, (15,3) gained 46 / 46, heat_active [0, 1, 1] / [0, 1, 1], hashes equal; got settled %s "
		+ "/ %s, active %s / %s, neighbour_woken %s / %s, visited %d / %d, gained %d / %d, heat_active %s / %s, "
		+ "hashes equal %s") % [str(on["settled"]), str(off["settled"]), str(on["active"]), str(off["active"]),
			str(on["woken"]), str(off["woken"]), on["visited"], off["visited"], on["gained"], off["gained"],
			str(on["heat"]), str(off["heat"]), str(on["hash"] == off["hash"])]
	return H.result("heat_mark_in_sleeping_chunk_visits_as_today", ok, msg)


static func _spent_mark_case(width: int, idle: bool, on: bool) -> Dictionary:
	## A width by 8 world of air at ambient under a pass with by_marks as
	## given, settled (a new sleeper, begin_tick, one heat run). Then (3, 3),
	## inside chunk 0, is written to 1754 and marked, and begin_tick is called
	## with no heat run behind it. With idle, a second begin_tick and a heat
	## run follow (no chunk is active). Then (12, 3), a cell of chunk 1, is
	## marked with nothing written, begin_tick, and the last run. Returns
	## "settled" (_is_settled behind the first run, with heat_ticks 1);
	## with idle "idle_visited", "idle_record" and "idle_hot" (visited_chunks,
	## heat_cycles and the energy of (3, 3) behind the idle run); "active" and
	## "woken" as the last run found them; "visited", "gained" (what (4, 3)
	## holds above the 1378 it had), "record" (heat_cycles), "ticks"
	## (heat_ticks), "hash" and "heat" (heat_active) as the last run left
	## them.
	var p := H.make_props()
	var w := _air_world(width, 8, p)
	var s := ChunkSleep.new(w.width, w.height)
	var hp := HeatPass.new()
	hp.by_marks = on
	s.begin_tick()
	hp.run(w, p, NONE, NONE, s)
	var got := {"settled": _is_settled(s, 1) and s.heat_ticks == 1}
	var hot := w.idx(3, 3)
	w.energy[hot] = E_AIR_373
	s.mark_cell(hot)
	s.begin_tick()
	if idle:
		s.begin_tick()
		hp.run(w, p, NONE, NONE, s)
		got["idle_visited"] = hp.visited_chunks
		got["idle_record"] = s.heat_cycles
		got["idle_hot"] = w.energy[hot]
	s.mark_cell(w.idx(12, 3))
	s.begin_tick()
	got["active"] = s.active.duplicate()
	got["woken"] = s.neighbour_woken.duplicate()
	hp.run(w, p, NONE, NONE, s)
	got["visited"] = hp.visited_chunks
	got["gained"] = w.energy[w.idx(4, 3)] - E_AIR_293
	got["record"] = s.heat_cycles
	got["ticks"] = s.heat_ticks
	got["hash"] = w.state_hash()
	got["heat"] = s.heat_active.duplicate()
	return got


static func _test_begin_ticks_without_heat_clear_record() -> Dictionary:
	## A begin_tick with no heat run behind it spends marks the heat pass
	## never saw, so the run that finds more than one begin_tick since the
	## last heat run clears the record of heat's cycles, and the rule stays
	## off until a run of one cycle has again visited every chunk (plan Review
	## Focus 5; ruling PS-R16). The pair, by the chain of
	## heat_neighbour_woken_border_pair: air at 1754 beside air at 1378 moves
	## 46. Scene A, 16 by 8 settled (heat_ticks 1): (3, 3), inside chunk 0,
	## written to 1754 and marked; begin_tick, the sleeper's second, with no
	## heat run behind it, spends the mark; (12, 3) of chunk 1 marked, nothing
	## written; begin_tick, the third: active [1, 1], neighbour_woken [1, 0].
	## The run finds ticks 3 above heat_ticks + 1 = 2, clears the record and
	## visits as today, 2; (4, 3) gained 46 from (3, 3), heat_active [1, 0];
	## the run visited both chunks at one cycle, so the record is 1 again, and
	## heat_ticks is 3; the hash equals the off run's. Scene B, 24 by 8
	## settled: the same write and its mark, then two begin_ticks (the
	## sleeper's second and third; no chunk is active) and run 1, which
	## clears the record, visits 0 and leaves it 0 (a run that visits nothing
	## does not restore it), (3, 3) still at 1754. Then (12, 3) marked,
	## nothing written, and begin_tick: active [1, 1, 1], neighbour_woken
	## [1, 0, 1]. Run 2 finds one begin_tick since run 1 (ticks 4, heat_ticks
	## 3), but the record is 0, so the rule is off and all three chunks are
	## visited as today, 3; (4, 3) gained 46, heat_active [1, 0, 0]; the
	## record is 1 again, heat_ticks 4, and the hash equals the off run's.
	## Break: the run that finds two begin_ticks leaves the rule off for
	## itself alone and keeps the record (scene B's run 2 passes chunk 0 by
	## and (4, 3) gains nothing).
	var a_on := _spent_mark_case(16, false, true)
	var a_off := _spent_mark_case(16, false, false)
	var b_on := _spent_mark_case(24, true, true)
	var b_off := _spent_mark_case(24, true, false)
	var ok := true
	for r: Dictionary in [a_on, a_off]:
		ok = (ok and r["settled"] == true and r["active"] == PackedInt32Array([1, 1])
			and r["woken"] == PackedInt32Array([1, 0]) and r["visited"] == 2 and r["gained"] == 46 and r["record"] == 1
			and r["ticks"] == 3 and r["heat"] == PackedInt32Array([1, 0]))
	for r: Dictionary in [b_on, b_off]:
		ok = (ok and r["settled"] == true and r["idle_visited"] == 0 and r["idle_record"] == 0
			and r["idle_hot"] == E_AIR_373 and r["active"] == PackedInt32Array([1, 1, 1])
			and r["woken"] == PackedInt32Array([1, 0, 1]) and r["visited"] == 3 and r["gained"] == 46
			and r["record"] == 1 and r["ticks"] == 4 and r["heat"] == PackedInt32Array([1, 0, 0]))
	ok = ok and a_on["hash"] == a_off["hash"] and b_on["hash"] == b_off["hash"]
	var got := PackedStringArray()
	for r: Dictionary in [a_on, a_off, b_on, b_off]:
		var idle_part := ""
		if r.has("idle_visited"):
			idle_part = "the idle run visited %d and left the record %d and (3,3) at %d, " % [r["idle_visited"],
				r["idle_record"], r["idle_hot"]]
		got.append("settled %s, %sactive %s, neighbour_woken %s, visited %d, gained %d, the record %d, heat_ticks %d, heat_active %s" % [
			str(r["settled"]), idle_part, str(r["active"]), str(r["woken"]), r["visited"], r["gained"], r["record"],
			r["ticks"], str(r["heat"])])
	var msg := ("expected scene A on and off: settled, active [1, 1], neighbour_woken [1, 0], visited 2, gained 46, "
		+ "the record 1, heat_ticks 3, heat_active [1, 0]; scene B on and off: settled, the idle run visited 0 and "
		+ "left the record 0 and (3,3) at 1754, active [1, 1, 1], neighbour_woken [1, 0, 1], visited 3, gained 46, "
		+ "the record 1, heat_ticks 4, heat_active [1, 0, 0]; hashes equal in both; got A on: %s; A off: %s; B on: "
		+ "%s; B off: %s; hashes equal %s and %s") % [got[0], got[1], got[2], got[3],
			str(a_on["hash"] == a_off["hash"]), str(b_on["hash"] == b_off["hash"])]
	return H.result("heat_begin_ticks_without_heat_clear_record", ok, msg)


static func _test_two_cycles_rule_off() -> Dictionary:
	## A run of two cycles visits as today whatever the record says (pass-speed
	## design E2; plan L13 holds it by the count, and the energies hold it as
	## well since the rule is decided once at the run's head). The first
	## placement of heat_neighbour_woken_border_pair, 16 by 8 with (7, 3)
	## written to 1754 and marked, then begin_tick: both chunks are active,
	## chunk 1 by its neighbour's mark alone. The run is made with substeps =
	## 2: two chunks in each of two cycles, visited_chunks 4, on and off, with
	## the world settled at one cycle (the record 1) and with it settled at
	## two (the record 2). The energies, for the record: k = 20_971 / 20 =
	## 1048 still stands above the clamp 37, so the first cycle moves the 46
	## of one cycle to each of the four cells around (7, 3), leaving 1754 -
	## 184 = 1570 beside 1424; the second re-derives (1570 << 22) / 301 =
	## 21_877_266 and (1424 << 22) / 301 = 19_842_820, diff 2_034_446, q =
	## (37 * 2_034_446) >> 22 = 75_274_502 >> 22 = 17 into (8, 3), which
	## gives each of (9, 3), (8, 2) and (8, 4) at 19_201_830 (diff 640_990)
	## (37 * 640_990) >> 22 = 23_716_630 >> 22 = 5: 1424 + 17 - 15 = 1426,
	## gained 48. heat_active [1, 1] and the hash equal the off run's. Break:
	## the rule's "one cycle this run" clause dropped from _enter (the first
	## reads 2: chunk 1 is passed by in both cycles, so the second weighs
	## none of (8, 3)'s pairs inside chunk 1 and (8, 3) keeps 1424 + 17 =
	## 1441, gained 63).
	var ok := true
	var got := PackedStringArray()
	for settle_cycles: int in [1, 2]:
		var on := _hot_case(Vector2i(16, 8), Vector2i(7, 3), Vector2i(8, 3), true, settle_cycles, 2)
		var off := _hot_case(Vector2i(16, 8), Vector2i(7, 3), Vector2i(8, 3), false, settle_cycles, 2)
		ok = (ok and on["settled"] == true and off["settled"] == true and on["visited"] == 4 and off["visited"] == 4
			and on["gained"] == 48 and off["gained"] == 48 and on["heat"] == PackedInt32Array([1, 1])
			and on["hash"] == off["hash"] and on["heat"] == off["heat"])
		got.append("settled at %d: settled %s / %s, visited %d / %d, gained %d / %d, heat_active %s / %s, hashes equal %s" % [
			settle_cycles, str(on["settled"]), str(off["settled"]), on["visited"], off["visited"], on["gained"],
			off["gained"], str(on["heat"]), str(off["heat"]), str(on["hash"] == off["hash"])])
	var msg := ("expected with the world settled at one cycle and at two, on / off: settled true / true, visited 4 "
		+ "/ 4, gained 48 / 48, heat_active [1, 1] / [1, 1], hashes equal; got %s") % "; ".join(got)
	return H.result("heat_two_cycles_rule_off", ok, msg)


static func _cycles_case(width: int, idle: bool, on: bool) -> Dictionary:
	## The sand pair of heat_cycles_change_visits_as_today in a width by 8
	## world: air at ambient (1378) in every cell but (11, 3) and (12, 3), two
	## cells inside chunk 1 (x 8 to 15) and away from its borders, which hold
	## FRAC_ONE of sand as powder and nothing else, at 2_400_268 and
	## 2_400_251. A new sleeper and a pass with by_marks as given: begin_tick
	## and a run of two cycles; with idle, begin_tick with nothing marked and
	## a run of one cycle; then cell 0 marked (chunk 0, nothing written),
	## begin_tick and a run of one cycle. Returns, a value a run, "visited"
	## (visited_chunks) and "records" (heat_cycles behind the run); "pair",
	## the energies of (11, 3) then (12, 3) behind each run; "still", whether
	## the runs before the last left the hash as it was, no chunk heat-active
	## and none marked; "hash" and "heat" (heat_active) at the end.
	var p := H.make_props()
	var w := CellWorld.new(width, 8)
	var hot := w.idx(11, 3)
	var cold := w.idx(12, 3)
	for cell in range(w.cell_count):
		if cell != hot and cell != cold:
			w.add_portion(cell, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.reset_energy_ambient(p)
	_fill_pair(w, hot, cold, H.SAND, CellWorld.OWNER_POWDER, E_SAND_293 + 17, E_SAND_293)
	var h0 := w.state_hash()
	var s := ChunkSleep.new(w.width, w.height)
	var hp := HeatPass.new()
	hp.by_marks = on
	var visited := PackedInt32Array()
	var records := PackedInt32Array()
	var pair := PackedInt64Array()
	var still := true
	var runs := PackedInt32Array([2, 1, 1]) if idle else PackedInt32Array([2, 1])
	for i in range(runs.size()):
		var last := i == runs.size() - 1
		if last:
			s.mark_cell(0)
		s.begin_tick()
		hp.substeps = runs[i]
		hp.run(w, p, NONE, NONE, s)
		visited.append(hp.visited_chunks)
		records.append(s.heat_cycles)
		pair.append(w.energy[hot])
		pair.append(w.energy[cold])
		if not last:
			still = still and w.state_hash() == h0 and s.heat_active.count(1) == 0 and s.changed.count(1) == 0
	return {"visited": visited, "records": records, "pair": pair, "still": still, "hash": w.state_hash(),
		"heat": s.heat_active.duplicate()}


static func _test_cycles_change_visits_as_today() -> Dictionary:
	## A run of one cycle behind a run of two visits as today, because a pair
	## that weighed nothing at two cycles may weigh a quantum at one
	## (pass-speed design E2 and C14). The pair, by the chain
	## _conduct_chunk's pair loop writes (the statements HeatPass._exchange
	## held before the walk was one loop): two
	## full cells of sand, thermal mass 524_287 each. The rate's term is k =
	## min(cond) / (TICK_HZ * substeps): 314_572 / 10 = 31_457 at one cycle
	## and 314_572 / 20 = 15_728 at two, both under the clamp mul_div(524_287,
	## 524_287, 4 * 1_048_574) = 65_535, so the rate is k. q = (rate * diff)
	## >> 22 is a quantum from rate * diff = 2^22 = 4_194_304 up: a
	## temperature difference of 134 TEMP units at one cycle (31_457 * 133 =
	## 4_183_781 falls short, 31_457 * 134 = 4_215_238 does not) and of 267 at
	## two (15_728 * 266 = 4_183_648, 15_728 * 267 = 4_199_376). The energies
	## are set in ENERGY quanta, and a sand cell's temperature, (energy << 22)
	## / 524_287, steps by 8 TEMP units a quantum: 2_400_251 (sand at ambient)
	## reads 19_202_044, 16 quanta more 19_202_172 (128 apart, short of 134),
	## 17 quanta more, 2_400_268, reads 19_202_180: 136 apart, the least
	## difference that weighs a quantum at one cycle, (31_457 * 136) >> 22 =
	## 4_278_152 >> 22 = 1, and none at two, (15_728 * 136) >> 22 = 2_139_008
	## >> 22 = 0. Each sand cell's pair with the air beside it (thermal mass
	## 301, 1378, temperature 19_201_830) weighs 0 at either: k = min(314_572,
	## 20_971) / 10 = 2097 or / 20 = 1048 over the clamp mul_div(524_287, 301,
	## 4 * 524_588) = 157_810_387 / 2_098_352 = 75, rate 75, and the larger
	## difference, 19_202_180 - 19_201_830 = 350, gives (75 * 350) >> 22 =
	## 26_250 >> 22 = 0. 16 by 8, the pair at (11, 3) and (12, 3). Run 1, two
	## cycles behind the construction: both chunks in both cycles, 4, nothing
	## moves, heat_active [0, 0], the record 2. Then cell 0 marked and
	## begin_tick: chunk 1 is active by its neighbour's mark alone. Run 2, one
	## cycle: the record found is 2, so the rule is off and both chunks are
	## visited, 2; the pair moves its quantum, 2_400_267 / 2_400_252 (then 120
	## apart, at rest), heat_active [0, 1]; run 2 visited every chunk at one
	## cycle, so the record is 1 again; the hash equals the off run's. Break:
	## the rule's `sleep.heat_cycles == 1` clause dropped from _enter (chunk 1
	## is passed by and the pair does not move).
	var on := _cycles_case(16, false, true)
	var off := _cycles_case(16, false, false)
	var pair := PackedInt64Array([E_SAND_293 + 17, E_SAND_293, E_SAND_293 + 16, E_SAND_293 + 1])
	var ok := true
	for r: Dictionary in [on, off]:
		ok = (ok and r["visited"] == PackedInt32Array([4, 2]) and r["records"] == PackedInt32Array([2, 1])
			and r["pair"] == pair and r["still"] == true and r["heat"] == PackedInt32Array([0, 1]))
	ok = ok and on["hash"] == off["hash"] and E_SAND_293 + 16 == 2_400_267 and E_SAND_293 + 1 == 2_400_252
	var msg := ("expected on and off: visited [4, 2], the record [2, 1], the pair [2400268, 2400251, 2400267, "
		+ "2400252], run 1 still, heat_active [0, 1], hashes equal; got on %s, %s, %s, still %s, %s; off %s, %s, %s, "
		+ "still %s, %s; hashes equal %s") % [str(on["visited"]), str(on["records"]), str(on["pair"]),
			str(on["still"]), str(on["heat"]), str(off["visited"]), str(off["records"]), str(off["pair"]),
			str(off["still"]), str(off["heat"]), str(on["hash"] == off["hash"])]
	return H.result("heat_cycles_change_visits_as_today", ok, msg)


static func _test_cycles_record_outlives_idle_run() -> Dictionary:
	## A run of one cycle that did not visit every chunk leaves the record of
	## heat's cycles as it found it (pass-speed design E2 and C14, 5.4 as
	## corrected on 2026-12-28; ruling PS-R15). 24 by 8, three chunks, with the
	## sand pair of heat_cycles_change_visits_as_today at (11, 3) and (12, 3)
	## inside chunk 1: 2_400_268 beside 2_400_251, which weighs 0 at two
	## cycles and 1 quantum at one. Run 1, two cycles behind the construction:
	## three chunks in two cycles, 6, nothing moves, the record 2. Run 2, one
	## cycle behind a begin_tick with nothing marked: no chunk is active or
	## heat-active, 0 visited, and the record stays 2. Then cell 0 marked and
	## begin_tick: active [1, 1, 0], chunk 1 by its neighbour's mark alone.
	## Run 3, one cycle: the record is 2, so the rule is off and chunks 0 and
	## 1 are visited as today, 2; the pair, last weighed at two cycles, moves
	## its quantum, 2_400_267 / 2_400_252, heat_active [0, 1, 0]; chunk 2 was
	## not visited, so the record stays 2; the hash and heat_active equal the
	## off run's. Break: _leave writes sleep.heat_cycles = substeps whatever
	## the run visited (the design's first wording: run 2 leaves 1, run 3
	## passes chunk 1 by, whose pair was last weighed at two cycles, and the
	## pair does not move).
	var on := _cycles_case(24, true, true)
	var off := _cycles_case(24, true, false)
	var pair := PackedInt64Array([E_SAND_293 + 17, E_SAND_293, E_SAND_293 + 17, E_SAND_293, E_SAND_293 + 16,
		E_SAND_293 + 1])
	var ok := true
	for r: Dictionary in [on, off]:
		ok = (ok and r["visited"] == PackedInt32Array([6, 0, 2]) and r["records"] == PackedInt32Array([2, 2, 2])
			and r["pair"] == pair and r["still"] == true and r["heat"] == PackedInt32Array([0, 1, 0]))
	ok = ok and on["hash"] == off["hash"] and on["heat"] == off["heat"]
	var msg := ("expected on and off: visited [6, 0, 2], the record [2, 2, 2], the pair [2400268, 2400251, "
		+ "2400268, 2400251, 2400267, 2400252], runs 1 and 2 still, heat_active [0, 1, 0], hashes equal; got on %s, "
		+ "%s, %s, still %s, %s; off %s, %s, %s, still %s, %s; hashes equal %s") % [str(on["visited"]),
			str(on["records"]), str(on["pair"]), str(on["still"]), str(on["heat"]), str(off["visited"]),
			str(off["records"]), str(off["pair"]), str(off["still"]), str(off["heat"]),
			str(on["hash"] == off["hash"])]
	return H.result("heat_cycles_record_outlives_idle_run", ok, msg)


static func _test_after_mark_all_visits_all() -> Dictionary:
	## mark_all in the middle of a run (plan Review Focus 5): heat visits
	## every chunk, as today. 24 by 8 of air at ambient, settled (3 visited,
	## the record 1); cell 0 marked and begin_tick, where a run would visit
	## chunk 0 alone (heat_visited_chunks_count); then mark_all, which clears
	## the record, 0, and makes every chunk heat-active. The run visits 3 and,
	## a run of one cycle that visited every chunk, leaves the record 1 and
	## heat_active [0, 0, 0]. begin_tick then finds every chunk itself changed
	## (mark_all's marks), so none was woken by a neighbour alone and the next
	## run visits 3 again, where every chunk is active and none heat-active.
	## Every pair is a tie: the hash never changes. Break: begin_tick writes
	## neighbour_woken 1 wherever the chunk comes out active, its own changed
	## flag not read (the last run visits 0).
	var p := H.make_props()
	var w := _air_world(24, 8, p)
	var h0 := w.state_hash()
	var s := ChunkSleep.new(w.width, w.height)
	var hp := HeatPass.new()
	s.begin_tick()
	hp.run(w, p, NONE, NONE, s)
	var settled := _is_settled(s, 1) and hp.visited_chunks == 3
	s.mark_cell(0)
	s.begin_tick()
	s.mark_all()
	var cleared := s.heat_cycles
	hp.run(w, p, NONE, NONE, s)
	var first := hp.visited_chunks
	var record := s.heat_cycles
	var heat := s.heat_active.duplicate()
	s.begin_tick()
	var active := s.active_count()
	hp.run(w, p, NONE, NONE, s)
	var second := hp.visited_chunks
	var ok := (settled and cleared == 0 and first == 3 and record == 1 and heat == PackedInt32Array([0, 0, 0])
		and active == 3 and second == 3 and w.state_hash() == h0)
	var msg := ("expected settled, the record 0 behind mark_all, then 3 visited with the record 1 and heat_active "
		+ "[0, 0, 0], then 3 active and 3 visited, the hash unchanged; got settled %s, the record %d, %d visited "
		+ "with the record %d and %s, %d active and %d visited, hash unchanged %s") % [str(settled), cleared, first,
			record, str(heat), active, second, str(w.state_hash() == h0)]
	return H.result("heat_after_mark_all_visits_all", ok, msg)


static func _test_by_marks_burner_exact() -> Dictionary:
	## The rule on and off give the same world tick for tick under the burner
	## (pass-speed design E2). 32 by 16 of air at ambient is four chunks by
	## two; the burner is on under the bottom row's cells x 12 to 19, handed
	## as the burner cells (chunks 5 and 6, the middle two of the lower row);
	## no boundary cells; the sleeper is stepped by begin_tick each tick and
	## heat runs alone, 30 ticks. Tick 1 follows the construction: all 8
	## chunks are visited on and off, every pair is a tie, and the burner
	## sets its eight cells to energy_at(301, 800 << 16) = floor(301 * 800 /
	## 64) = floor(3762.5) = 3762, which marks chunks 5 and 6 and keeps them
	## heat-active; a run of one cycle that visited every chunk, the record
	## is 1. Tick 2: begin_tick makes all 8 active (each of the other six
	## touches chunk 5 or 6), the six by a neighbour's mark alone, so the rule
	## visits chunks 5 and 6, 2, where the off run visits 8; and the hash
	## changes, a burner cell beside air at ambient moving (37 * ((3762 << 22)
	## / 301 - 19_201_830)) >> 22 = (37 * 33_220_002) >> 22 = 293. So tick 2
	## is a tick where the hash changed and the on run visited fewer chunks
	## than the off run (the corner chunks stay woken by a neighbour before
	## any heat reaches them). After every tick the two worlds' hashes and
	## heat_active are equal. Break: _conduct_chunk's left_sleeps and
	## up_sleeps read "heat-active or active" in place of _visits (no heat
	## crosses from chunk 5 into chunk 4 or from the lower row into the upper
	## while the chunk across is passed by, and the hashes part).
	var p := H.make_props()
	var worlds: Array[CellWorld] = []
	var sleeps: Array[ChunkSleep] = []
	var passes: Array[HeatPass] = []
	for on: bool in [true, false]:
		var w := _air_world(32, 16, p)
		var hp := HeatPass.new()
		hp.by_marks = on
		hp.burner_on = true
		worlds.append(w)
		sleeps.append(ChunkSleep.new(w.width, w.height))
		passes.append(hp)
	var burner := PackedInt32Array()
	for x in range(12, 20):
		burner.append(worlds[0].idx(x, 15))
	var equal_ticks := 0
	var fewer := false
	var on_visits := PackedInt32Array()
	var off_visits := PackedInt32Array()
	var prev := worlds[0].state_hash()
	for _tick in range(30):
		for i in range(2):
			sleeps[i].begin_tick()
			passes[i].run(worlds[i], p, burner, NONE, sleeps[i])
		var now := worlds[0].state_hash()
		if now == worlds[1].state_hash() and sleeps[0].heat_active == sleeps[1].heat_active:
			equal_ticks += 1
		if now != prev and passes[0].visited_chunks < passes[1].visited_chunks:
			fewer = true
		on_visits.append(passes[0].visited_chunks)
		off_visits.append(passes[1].visited_chunks)
		prev = now
	var ok := (equal_ticks == 30 and fewer and on_visits[0] == 8 and off_visits[0] == 8 and on_visits[1] == 2
		and off_visits[1] == 8 and worlds[0].energy[burner[0]] == 3762)
	var msg := ("expected the hash and heat_active equal after each of 30 ticks, a tick with the hash changed and "
		+ "fewer chunks visited on than off, visited 8 / 8 at tick 1 and 2 / 8 at tick 2, a burner cell at 3762; got "
		+ "%d equal ticks, fewer %s, visited on %s, off %s, a burner cell at %d") % [equal_ticks, str(fewer),
			str(on_visits), str(off_visits), worlds[0].energy[burner[0]]]
	return H.result("heat_by_marks_burner_exact", ok, msg)


static func _test_hand_set_active_visited() -> Dictionary:
	## An active flag set by hand is never passed by (pass-speed design 5.4,
	## rule W4): begin_tick writes neighbour_woken 1 only where it made the
	## chunk active itself and the chunk's own changed flag was 0, so a flag
	## a caller sets after it leaves neighbour_woken at 0 and the chunk is
	## visited as today. heat_visits_transport_active, the design's example,
	## cannot show it: its sleeper has had no heat run, so the record of
	## heat's cycles is 0 and the rule is off there whatever neighbour_woken
	## says. Here the record is 1. 16 by 8 of air at ambient, chunks 0 and 1
	## in a row; a new sleeper (ticks 0, every chunk changed by its
	## mark_all), begin_tick (ticks 1: active [1, 1], neighbour_woken
	## [0, 0]) and one heat run: every pair a tie, both chunks visited, a run
	## of one cycle that visited every chunk, so the record 1, heat_active
	## [0, 0], nothing marked and heat_ticks 1. A second begin_tick with
	## nothing marked (ticks 2): active [0, 0], neighbour_woken [0, 0]. Then
	## (12, 3), inside chunk 1, is written to 1754 and chunk 1's active flag
	## is set to 1 by hand, nothing marked. The run finds ticks 2, not above
	## heat_ticks + 1 = 2, so the record stays 1; one cycle and no chunk
	## changed: with by_marks true the rule is on. Chunk 0 is not active and
	## is not visited; chunk 1 is active, not heat-active, neighbour_woken 0:
	## visited, 1, on and off. Each of (12, 3)'s four pairs lies inside
	## chunk 1 and moves 46 by the chain of heat_neighbour_woken_border_pair
	## (air 1754 beside air 1378, thermal mass 301 both), so (13, 3) gained
	## 46 (its other three pairs are ties at 1378); the pairs that moved keep
	## chunk 1 alone heat-active, [0, 1]; the hash equals the off run's.
	## Break: begin_tick writes neighbour_woken 1 wherever the chunk's own
	## changed flag was 0, active not read (neighbour_woken reads [1, 1]
	## before the run and chunk 1 is passed by: visited_chunks 0, (13, 3)
	## gains nothing).
	var p := H.make_props()
	var runs: Array = []
	for switch_on: bool in [true, false]:
		var w := _air_world(16, 8, p)
		var s := ChunkSleep.new(w.width, w.height)
		var hp := HeatPass.new()
		hp.by_marks = switch_on
		s.begin_tick()
		hp.run(w, p, NONE, NONE, s)
		var settled := _is_settled(s, 1) and s.heat_ticks == 1
		s.begin_tick()
		w.energy[w.idx(12, 3)] = E_AIR_373
		s.active[1] = 1
		var woken := s.neighbour_woken.duplicate()
		hp.run(w, p, NONE, NONE, s)
		runs.append({"settled": settled, "woken": woken, "visited": hp.visited_chunks,
			"gained": w.energy[w.idx(13, 3)] - E_AIR_293, "hash": w.state_hash(), "heat": s.heat_active.duplicate()})
	var on_run: Dictionary = runs[0]
	var off_run: Dictionary = runs[1]
	var ok := true
	for r: Dictionary in runs:
		ok = (ok and r["settled"] == true and r["woken"] == PackedInt32Array([0, 0]) and r["visited"] == 1
			and r["gained"] == 46 and r["heat"] == PackedInt32Array([0, 1]))
	ok = ok and on_run["hash"] == off_run["hash"]
	var msg := ("expected on / off: settled true / true, neighbour_woken [0, 0] / [0, 0] before the run, visited "
		+ "1 / 1, (13,3) gained 46 / 46, heat_active [0, 1] / [0, 1], hashes equal; got settled %s / %s, "
		+ "neighbour_woken %s / %s, visited %d / %d, gained %d / %d, heat_active %s / %s, hashes equal %s") % [
			str(on_run["settled"]), str(off_run["settled"]), str(on_run["woken"]), str(off_run["woken"]),
			on_run["visited"], off_run["visited"], on_run["gained"], off_run["gained"], str(on_run["heat"]),
			str(off_run["heat"]), str(on_run["hash"] == off_run["hash"])]
	return H.result("heat_hand_set_active_visited", ok, msg)


static func _walk_world(p: CellProps) -> CellWorld:
	## The scene of heat_walk_is_the_reference_walk: 20 by 13 of air at
	## ambient (3 by 2 chunks, the last column of chunks 4 wide, the last
	## row 5 high) with a wall of iron at x = 9, y 3 to 8, at ambient for its
	## thermal mass, and a wall cell of iron at (0, 0) holding E_IRON_373;
	## (2, 2) and (15, 10) emptied of every portion (thermal mass 0, energy
	## 0); E_AIR_373 at (8, 5) beside the wall, at (3, 2) beside an empty
	## cell, at (5, 4) and (6, 4) inside chunk 0 and at (15, 7) and (15, 8)
	## across the border of chunks 1 and 4; (2, 10) emptied and given sand
	## ONE alone at E_SAND_373, and (3, 10) given sand ONE beside its air
	## ONE (a cell of two portions: air in slot 0, sand in slot 1), at
	## ambient for what it holds.
	var w := CellWorld.new(20, 13)
	for y in range(3, 9):
		_wall(w, w.idx(9, y), H.IRON, 0)
	_wall(w, w.idx(0, 0), H.IRON, 0)
	H.fill_air(w, p)
	w.energy[w.idx(0, 0)] = E_IRON_373
	for v: Vector2i in [Vector2i(2, 2), Vector2i(15, 10)]:
		var cell := w.idx(v.x, v.y)
		for s in range(w.count[cell]):
			w.amount[cell * CellWorld.SLOTS + s] = 0
		w.compact(cell)
		w.set_ambient(cell, p)
	for v: Vector2i in [Vector2i(8, 5), Vector2i(3, 2), Vector2i(5, 4), Vector2i(6, 4), Vector2i(15, 7),
			Vector2i(15, 8)]:
		w.energy[w.idx(v.x, v.y)] = E_AIR_373
	var sand := w.idx(2, 10)
	w.amount[sand * CellWorld.SLOTS] = 0
	w.compact(sand)
	w.add_portion(sand, H.SAND, ONE, CellWorld.OWNER_POWDER)
	w.energy[sand] = E_SAND_373
	var mixed := w.idx(3, 10)
	w.add_portion(mixed, H.SAND, ONE, CellWorld.OWNER_POWDER)
	w.set_ambient(mixed, p)
	return w


static func _law_q(snap: Array, a: int, b: int, cycles: int) -> int:
	## The law's flux of the pair (a, b) in a run's first cycle, from the
	## snapshot (_law_snapshot): 0 for a thermal mass of 0 on either side or
	## a tie, else q = (min(min(cond_h, cond_c) / (TICK_HZ * cycles),
	## mul_div(cap_h, cap_c, 4 * (cap_h + cap_c))) * diff) >> 22.
	var cap: PackedInt64Array = snap[0]
	var temp: PackedInt64Array = snap[1]
	var cond: PackedInt64Array = snap[2]
	if cap[a] == 0 or cap[b] == 0 or temp[a] == temp[b]:
		return 0
	var h := a
	var c := b
	if temp[a] < temp[b]:
		h = b
		c = a
	var k := mini(cond[h], cond[c]) / (FixedMath.TICK_HZ * cycles)
	var clamp_q := FixedMath.mul_div(cap[h], cap[c], 4 * (cap[h] + cap[c]))
	return (mini(k, clamp_q) * (temp[h] - temp[c])) >> 22


static func _chunks_visited(s: ChunkSleep, by_marks: bool, cycles: int) -> PackedInt32Array:
	## Which chunks a heat run of the given switch and cycles visits, from
	## the sleeper as begin_tick left it, by the statements of
	## HeatPass._enter and _visits: the record of heat's cycles read as 0
	## when more than one begin_tick went by since the last heat run; rule
	## W4 on for by_marks, one cycle, a record of 1 and no chunk marked
	## since begin_tick; a chunk visited when heat-active, or active and not
	## (the rule on and woken by a neighbour's mark alone).
	var record := 0 if s.ticks > s.heat_ticks + 1 else s.heat_cycles
	var rule := by_marks and cycles == 1 and record == 1 and not s.changed.has(1)
	var visited := PackedInt32Array()
	for c in range(s.chunk_count):
		var v := s.heat_active[c] == 1 or (s.active[c] == 1 and not (rule and s.neighbour_woken[c] == 1))
		visited.append(1 if v else 0)
	return visited


static func _scan_pass_by(w: CellWorld, snap: Array, s: ChunkSleep, visited: PackedInt32Array, cycles: int,
		seen: PackedInt32Array) -> void:
	## Sets the witnesses of the cross-in pairs: [7] a pair across the left
	## border of a visited chunk whose left neighbour is not visited, and [8]
	## across the top border of a visited chunk whose upper neighbour is not
	## visited, each with the law's flux above 0 (_law_q): the pairs the walk
	## lists from the visited side alone.
	for c in range(s.chunk_count):
		if visited[c] == 0:
			continue
		var cx0 := (c % s.chunks_x) * CellWorld.CHUNK
		var cy0 := (c / s.chunks_x) * CellWorld.CHUNK
		var x1 := mini(cx0 + CellWorld.CHUNK, w.width)
		var y1 := mini(cy0 + CellWorld.CHUNK, w.height)
		if cx0 > 0 and visited[c - 1] == 0:
			for y in range(cy0, y1):
				if _law_q(snap, w.idx(cx0 - 1, y), w.idx(cx0, y), cycles) > 0:
					seen[7] = 1
		if cy0 > 0 and visited[c - s.chunks_x] == 0:
			for x in range(cx0, x1):
				if _law_q(snap, w.idx(x, cy0 - 1), w.idx(x, cy0), cycles) > 0:
					seen[8] = 1


static func _law_snapshot(w: CellWorld, p: CellProps) -> Array:
	## Every cell's thermal mass, temperature and conductivity by the world's
	## law functions (thermal_mass, temperature_q, conductivity_of), and a
	## copy of the energies: [cap, temp, cond, energy], as a run's first
	## cycle finds them.
	var cap := PackedInt64Array()
	var temp := PackedInt64Array()
	var cond := PackedInt64Array()
	for cell in range(w.cell_count):
		cap.append(w.thermal_mass(cell, p))
		temp.append(w.temperature_q(cell, p))
		cond.append(w.conductivity_of(cell, p))
	return [cap, temp, cond, w.energy.duplicate()]


static func _scan_walk_pairs(w: CellWorld, snap: Array, cycles: int, seen: PackedInt32Array) -> void:
	## Looks among the right and down pairs of every cell for the witnesses
	## of heat_walk_is_the_reference_walk, from the snapshot taken before a
	## run (_law_snapshot) and the energies the run left, and sets each one
	## found to 1: [0] a pair with a wall cell that moves, [1] a pair with a
	## cell of thermal mass 0, [2] a tie, [3] a pair of two temperatures that
	## moves nothing (both energies as they were), [4] a pair across a chunk
	## border that moves, [5] a pair inside the ragged corner chunk (the
	## last, 4 by 5 cells) that moves, [9] a pair that moves at the rate
	## k (k below the clamp) whose lesser conductivity is that of an open
	## cell of two portions or more (the weighted mean decides the flux).
	## "Moves" is the law's flux of the pair's first cycle above 0: q =
	## (min(min(cond_h, cond_c) / (TICK_HZ * cycles), mul_div(cap_h, cap_c,
	## 4 * (cap_h + cap_c))) * diff) >> 22.
	var cap: PackedInt64Array = snap[0]
	var temp: PackedInt64Array = snap[1]
	var cond: PackedInt64Array = snap[2]
	var e0: PackedInt64Array = snap[3]
	var s := ChunkSleep.new(w.width, w.height)
	var corner := s.chunk_count - 1
	for y in range(w.height):
		for x in range(w.width):
			var a := w.idx(x, y)
			var partners := PackedInt32Array()
			if x + 1 < w.width:
				partners.append(a + 1)
			if y + 1 < w.height:
				partners.append(a + w.width)
			for b in partners:
				if cap[a] == 0 or cap[b] == 0:
					seen[1] = 1
					continue
				if temp[a] == temp[b]:
					seen[2] = 1
					continue
				if w.energy[a] == e0[a] and w.energy[b] == e0[b]:
					seen[3] = 1
				var h := a
				var c := b
				if temp[a] < temp[b]:
					h = b
					c = a
				var k := mini(cond[h], cond[c]) / (FixedMath.TICK_HZ * cycles)
				var clamp_q := FixedMath.mul_div(cap[h], cap[c], 4 * (cap[h] + cap[c]))
				var q := (mini(k, clamp_q) * (temp[h] - temp[c])) >> 22
				if q == 0:
					continue
				if w.mask[a] == CellWorld.MASK_WALL or w.mask[b] == CellWorld.MASK_WALL:
					seen[0] = 1
				if s.chunk_of(a) != s.chunk_of(b):
					seen[4] = 1
				if s.chunk_of(a) == corner and s.chunk_of(b) == corner:
					seen[5] = 1
				if k < clamp_q and cond[h] != cond[c]:
					var lesser := h if cond[h] < cond[c] else c
					if w.mask[lesser] != CellWorld.MASK_WALL and w.count[lesser] >= 2:
						seen[9] = 1


static func _walk_differ(hp: HeatPass, ref: HeatPass, wa: CellWorld, wb: CellWorld, sa: ChunkSleep,
		sb: ChunkSleep) -> String:
	## "" when the two worlds and sleepers are alike (PassSpeedHelpers.
	## worlds_differ) and the two passes' four ledgers are equal; else what
	## differs.
	var what := P.worlds_differ(wa, wb, sa, sb)
	if what != "":
		return what
	var la := [hp.burner_energy_in, hp.burner_energy_out, hp.boundary_energy_in, hp.boundary_energy_out]
	var lb := [ref.burner_energy_in, ref.burner_energy_out, ref.boundary_energy_in, ref.boundary_energy_out]
	if la != lb:
		return "ledgers %s against %s" % [str(la), str(lb)]
	return ""


static func _test_heat_walk_is_the_reference_walk() -> Dictionary:
	## The heat pass's walk of its pairs (round 2, form F3) against
	## ReferenceHeatPass, the walk the round started from, on two copies of
	## one scene in three sequences. Sequences 1 and 2 (_walk_world): two
	## burner cells, (4, 12) and (17, 12), on the bottom row, the bottom
	## row's 20 cells as boundary cells, burner_on true and substeps 2 in
	## both passes; six ticks, each a begin_tick of each sleeper and one run
	## of each pass, once with by_marks true in both and once false (at two
	## cycles rule W4 is off, so the two are one run: sequence 3 is the
	## rule's); then the same two passes run on a second world, 24 by 8 of
	## air at ambient with (4, 4) at E_AIR_373 (a new sleeper and one
	## begin_tick each), beside a new HeatPass of the same settings on a
	## third copy. Sequence 3: 20 by 13 of air at ambient, by_marks true and
	## substeps 1 in both passes, the burner off, no burner or boundary
	## cells; four ticks, (8, 8) written to E_AIR_373 and marked in both
	## worlds between the first and the second. After every run the two
	## worlds and sleepers are alike (PassSpeedHelpers.worlds_differ) and
	## the four ledgers equal, 18 runs compared; in sequence 3 the product's
	## visited_chunks equals the count of _chunks_visited behind each
	## begin_tick. The witnesses (_scan_walk_pairs behind each of the 16
	## ticks, _scan_pass_by behind each; [6] the second world), each 1:
	## [0] a wall pair that moves: (8, 5)-(9, 5) at tick 1, air 1754 at
	## temperature (1754 << 22) / 301 = 24_441_226 beside the iron wall at
	## e_ambient(907_749) = 4_155_788, temperature (4_155_788 << 22) /
	## 907_749 = 19_202_046; k = min(20_971, 83_886_080) / (10 * 2) = 1048,
	## clamp = mul_div(301, 907_749, 4 * 908_050) = 273_232_449 / 3_632_200
	## = 75, q = (75 * 5_239_180) >> 22 = 93; and (0, 0)-(1, 0) at tick 1,
	## the iron at 373, 5_290_474 at (5_290_474 << 22) / 907_749 =
	## 24_444_925, beside air at ambient: q = (75 * 5_243_095) >> 22 = 93.
	## The walk stamps a cell's snapshot by the first pair that holds it,
	## as that pair's first cell or its second: every cell of the wall at x
	## = 9 is first met as a second cell (the down pair from above or the
	## right pair from the left comes first in the walk), and (0, 0), the
	## walk's first cell, is met first as the first cell of its right pair,
	## so the two copies of thermal_mass's wall term are both reached.
	## [1] a cell of thermal mass 0: (2, 2) beside (3, 2), and (15, 10).
	## [2] a tie: two cells of air at ambient, 19_201_830 both, and (5, 4)-
	## (6, 4), 24_441_226 both. [3] two temperatures that move nothing:
	## (9, 3)-(10, 3) at tick 1, the wall at 19_202_046 beside air at
	## 19_201_830, q = (75 * 216) >> 22 = 0. Neither cell changes in either
	## cycle: in the first, every pair of (9, 3), (10, 3) and of their
	## neighbours (8, 3), (9, 2), (9, 4), (10, 2), (10, 4), (11, 3) is a tie
	## or an air-wall pair at ambient of q 0, so none of the six changes;
	## the second cycle's snapshot finds (9, 3)'s and (10, 3)'s neighbours as
	## they were, so its pairs of the two are the same ties and pairs of q 0
	## (what (8, 4) gains from (8, 5) in the first cycle reaches (8, 3) in
	## the second, and (9, 4) the 93 the wall (9, 5) gained, neither yet
	## (9, 3) or (10, 3)). [4] across a chunk border: (15, 8)-(16, 8) at
	## tick 1, chunks 4 and 5, 1754 against 1378: k = 20_971 / 20 = 1048,
	## clamp mul_div(301, 301, 2408) = 37, q = (37 * 5_239_396) >> 22 = 46.
	## [5] in the ragged corner chunk 5 (x 16 to 19, y 8 to 12): at tick 1
	## its pairs are ties, then the burner sets (17, 12) to energy_at(301,
	## 800 << 16) = floor(301 * 800 / 64) = 3762 and the boundary takes
	## (3762 - 1378) / 10 = 238 of it, 3524; at tick 2 (17, 11)-(17, 12) has
	## temperatures 19_201_830 and (3524 << 22) / 301 = 49_105_406, q = (37 *
	## 29_903_576) >> 22 = 263. [6] second_world: in both sequences the
	## second world's run changed its hash (the four pairs of (4, 4) move 46
	## each in the first cycle by the chain of [4]) and the product's world
	## and sleeper equal the new pass's. [7] and [8], sequence 3's tick 2:
	## the settling tick 1 walked every chunk (a new sleeper's mark_all), all
	## pairs ties, so heat_active [0, 0, 0, 0, 0, 0] and the record 1; (8, 8)
	## is chunk 4's first cell (column 1, row 1 of 3 by 2), and its mark
	## makes begin_tick wake all six chunks, five of them by that mark
	## alone; with one cycle, the record 1, no mark since begin_tick and two
	## ticks against heat_ticks 1 the rule is on, and chunk 4 alone is
	## visited. Its left neighbour 3 and upper neighbour 1 are passed by, so
	## (7, 8)-(8, 8) [7] and (8, 7)-(8, 8) [8] are listed from chunk 4: 1754
	## against 1378, k = 20_971 / 10 = 2097, clamp 37, q = (37 * 5_239_396)
	## >> 22 = 46 each. (8, 8) is met first as the first cell of its right
	## pair (8, 8)-(9, 8), the first pair chunk 4 lists, so the first cell's
	## copy of thermal_mass's portion term is reached on an open cell that
	## moves. [9] the weighted mean decides: (2, 10)-(3, 10) at tick 1, sand
	## 3_055_610 over (2_621_440 * 209_715) >> 20 = 524_287, temperature
	## (3_055_610 << 22) / 524_287 = 24_444_926, beside the cell of air ONE
	## and sand ONE, thermal mass 301 + 524_287 = 524_588, e_ambient
	## (524_588 * T_AMBIENT_Q) >> 22 = 2_401_629, temperature (2_401_629 <<
	## 22) / 524_588 = 19_202_044; its conductivity, the slots' sum
	## ((ONE * 20_971) >> 20) + ((ONE * 314_572) >> 20) = 335_543 times ONE
	## over the total 2 * ONE, is 167_771, below sand's 314_572; k = 167_771 / 20 = 8388 under clamp
	## mul_div(524_287, 524_588, 4 * 1_048_875) = 65_554, q = (8388 *
	## 5_242_882) >> 22 = 10_485 (without the division by the total it
	## would be 314_572 / 20 = 15_728 and q 19_660; with the slot index
	## fixed at slot 0, air twice, 20_971 / 20 = 1048 and the mass 602).
	## Expected: no difference and [1, 1, 1, 1, 1, 1, 1, 1, 1, 1].
	## Break: the wall's term left out of the thermal mass formed in the
	## loop (the wall's thermal mass reads 0 there, (8, 5)-(9, 5) moves
	## nothing in the product, and the worlds part at tick 1 by state_hash);
	## or one of the nine breaks of _conduct_chunk's loop of the round's
	## Task 1, fix round 1, each parting the worlds by state_hash but the
	## eighth: (1) cell a's thermal-mass copy without its portion term, at
	## sequence 3, tick 2; (2) cell b's without its portion term, at the
	## by_marks true sequence, tick 1, witness [6] 0; (3) the conductivity
	## copy's mean without its `* FRAC_ONE / total`, (4) its slot index
	## fixed at the cell's first slot, (5) the rate without its division by
	## div, each at the by_marks true sequence, tick 1; (6) the left-in
	## listing with cell + 1 for cell - 1 and (7) the up-in listing with
	## cell + width for cell - width, each at sequence 3, tick 2; (8) the
	## in-loop next_active chunk index with width / CHUNK for chunks_x, at
	## sequence 3, tick 2, by sleep.heat_active [0, 1, 1, 1, 0, 0] against
	## [0, 1, 0, 1, 1, 0]; (9) cell b's thermal-mass copy with its slot
	## index fixed at the first slot, at the by_marks true sequence, tick 1.
	var p := H.make_props()
	var seen := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	var first := ""
	var compared := 0
	var second_ok := 0
	for on: bool in [true, false]:
		var wa := _walk_world(p)
		var wb := _walk_world(p)
		var sa := ChunkSleep.new(wa.width, wa.height)
		var sb := ChunkSleep.new(wb.width, wb.height)
		var hp := HeatPass.new()
		var ref := ReferenceHeatPass.new()
		for each: HeatPass in [hp, ref]:
			each.by_marks = on
			each.burner_on = true
			each.substeps = 2
		var burner := PackedInt32Array([wa.idx(4, 12), wa.idx(17, 12)])
		var boundary := PackedInt32Array()
		for x in range(wa.width):
			boundary.append(wa.idx(x, 12))
		for tick in range(6):
			var snap := _law_snapshot(wa, p)
			sa.begin_tick()
			var visited := _chunks_visited(sa, on, 2)
			hp.run(wa, p, burner, boundary, sa)
			sb.begin_tick()
			ref.run(wb, p, burner, boundary, sb)
			compared += 1
			_scan_walk_pairs(wa, snap, 2, seen)
			_scan_pass_by(wa, snap, sa, visited, 2, seen)
			var what := _walk_differ(hp, ref, wa, wb, sa, sb)
			if what != "" and first == "":
				first = "by_marks %s, tick %d: %s" % [str(on), tick + 1, what]
		var w2a := _air_world(24, 8, p)
		w2a.energy[w2a.idx(4, 4)] = E_AIR_373
		var w2b := CellWorld.new(24, 8)
		w2b.copy_from(w2a)
		var w2c := CellWorld.new(24, 8)
		w2c.copy_from(w2a)
		var h0 := w2a.state_hash()
		var fresh := HeatPass.new()
		fresh.by_marks = on
		fresh.burner_on = true
		fresh.substeps = 2
		var s2: Array[ChunkSleep] = []
		for w2: CellWorld in [w2a, w2b, w2c]:
			var s := ChunkSleep.new(w2.width, w2.height)
			s.begin_tick()
			s2.append(s)
		hp.run(w2a, p, NONE, NONE, s2[0])
		ref.run(w2b, p, NONE, NONE, s2[1])
		fresh.run(w2c, p, NONE, NONE, s2[2])
		compared += 1
		var what2 := _walk_differ(hp, ref, w2a, w2b, s2[0], s2[1])
		if what2 != "" and first == "":
			first = "by_marks %s, the second world: %s" % [str(on), what2]
		if what2 == "" and P.worlds_differ(w2a, w2c, s2[0], s2[2]) == "" and w2a.state_hash() != h0:
			second_ok += 1
	if second_ok == 2:
		seen[6] = 1
	var w3a := _air_world(20, 13, p)
	var w3b := _air_world(20, 13, p)
	var s3a := ChunkSleep.new(w3a.width, w3a.height)
	var s3b := ChunkSleep.new(w3b.width, w3b.height)
	var hp3 := HeatPass.new()
	var ref3 := ReferenceHeatPass.new()
	var hot := w3a.idx(8, 8)
	for tick in range(4):
		if tick == 1:
			w3a.energy[hot] = E_AIR_373
			s3a.mark_cell(hot)
			w3b.energy[hot] = E_AIR_373
			s3b.mark_cell(hot)
		var snap3 := _law_snapshot(w3a, p)
		s3a.begin_tick()
		var visited3 := _chunks_visited(s3a, true, 1)
		hp3.run(w3a, p, NONE, NONE, s3a)
		s3b.begin_tick()
		ref3.run(w3b, p, NONE, NONE, s3b)
		compared += 1
		_scan_walk_pairs(w3a, snap3, 1, seen)
		_scan_pass_by(w3a, snap3, s3a, visited3, 1, seen)
		var what3 := _walk_differ(hp3, ref3, w3a, w3b, s3a, s3b)
		if what3 == "" and hp3.visited_chunks != visited3.count(1):
			what3 = "visited_chunks %d against the %d of _chunks_visited" % [hp3.visited_chunks, visited3.count(1)]
		if what3 != "" and first == "":
			first = "sequence 3, tick %d: %s" % [tick + 1, what3]
	var ok := first == "" and compared == 18 and seen == PackedInt32Array([1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	var msg := "expected 18 runs compared with no difference and the witnesses [1, 1, 1, 1, 1, 1, 1, 1, 1, 1]; got %d runs, %s, witnesses %s" % [
		compared, "no difference" if first == "" else first, str(seen)]
	return H.result("heat_walk_is_the_reference_walk", ok, msg)


static func _count_case(hp: HeatPass, on: bool) -> PackedInt32Array:
	## The statements of _hot_case on 24 by 8 with (4, 4) hot, under the pass
	## given with by_marks as given: a new sleeper, begin_tick, one run; then
	## (4, 4) written to E_AIR_373 and marked, begin_tick and one run.
	## Returns the pass's conductivities_formed behind each of the two runs.
	var p := H.make_props()
	var w := _air_world(24, 8, p)
	var s := ChunkSleep.new(w.width, w.height)
	hp.by_marks = on
	s.begin_tick()
	hp.run(w, p, NONE, NONE, s)
	var counts := PackedInt32Array([hp.conductivities_formed])
	var cell := w.idx(4, 4)
	w.energy[cell] = E_AIR_373
	s.mark_cell(cell)
	s.begin_tick()
	hp.run(w, p, NONE, NONE, s)
	counts.append(hp.conductivities_formed)
	return counts


static func _test_heat_conductivities_formed_count() -> Dictionary:
	## The count of form F3 (round 2, R2-L5): conductivities_formed is the
	## conductivities the run's walk formed, a cell's at most once a cycle
	## and only when a pair of it holds two thermal masses above 0 and two
	## temperatures; _enter resets it. 24 by 8 of air at ambient, three
	## chunks in a row (_count_case). Run 1 follows the construction: every
	## chunk is visited and every pair is a tie, out before a conductivity
	## is read: 0. Run 2: (4, 4) holds 1754 (temperature 24_441_226) among
	## air at 1378 (19_201_830); begin_tick makes active [1, 1, 0], chunk 1
	## woken by chunk 0's mark alone. Of the pairs walked, four hold (4, 4)
	## and differ ((3, 4) and (4, 3) list their right and down pairs to it,
	## (4, 4) its own two); the first of them forms the conductivity of both
	## its cells and each of the other three that of its neighbour of (4, 4)
	## alone: 1 + 4 = 5; every other pair is a tie. With by_marks true chunk
	## 1 is passed by; with it false chunk 1 is visited, and its pairs and
	## those it shares with chunk 0 are ties: 5 again. Expected [0, 5] on
	## and off; a ReferenceHeatPass on the same scene, whose walk is the
	## round's start and counts nothing, reads [0, 0].
	## Break: _cond_stamp not written (each of the four pairs forms both its
	## conductivities: run 2 reads 8).
	var on := _count_case(HeatPass.new(), true)
	var off := _count_case(HeatPass.new(), false)
	var ref := _count_case(ReferenceHeatPass.new(), true)
	var ok := (on == PackedInt32Array([0, 5]) and off == PackedInt32Array([0, 5])
		and ref == PackedInt32Array([0, 0]))
	var msg := "expected conductivities_formed [0, 5] on, [0, 5] off and [0, 0] for the reference; got %s, %s, %s" % [
		str(on), str(off), str(ref)]
	return H.result("heat_conductivities_formed_count", ok, msg)


static func _test_heat_by_marks_on_a_ragged_world() -> Dictionary:
	## Rule W4 on a world whose size is not a multiple of the chunk (round
	## 1's final review, Minor 13): 20 by 13 of air at ambient is 3 by 2
	## chunks (chunks_x = (20 + 7) / 8 = 3, chunks_y = (13 + 7) / 8 = 2),
	## the last column 4 wide and the last row 5 high; _hot_case writes
	## (18, 11), inside the corner chunk 5 (x 16 to 19, y 8 to 12), to 1754
	## behind a settling run, with (19, 11) the cell across. The settling run
	## follows the construction: every chunk visited, every pair a tie, the
	## record 1. Then chunk 5 is marked and begin_tick makes active every
	## chunk whose eight neighbours or itself hold chunk 5 (column 2, row
	## 1): columns 1 and 2 of rows 0 and 1, chunks 1, 2, 4 and 5, four, with
	## 1, 2 and 4 woken by chunk 5's mark alone. With by_marks true the run
	## visits chunk 5 alone: 1; with it false the four active chunks: 4.
	## (19, 11) lies in chunk 5, the last column, so its one pair that moves
	## is (18, 11)-(19, 11) (its pairs with (19, 10) and (19, 12) are ties),
	## and it gains 46 by the chain of heat_neighbour_woken_border_pair. Each
	## of the four pairs of (18, 11) lies inside chunk 5, so heat_active is
	## [0, 0, 0, 0, 0, 1]; the hash and heat_active are the off run's.
	## Break: the chunk index the walk forms for next_active, (y / CHUNK) *
	## chunks_x + x / CHUNK, formed by the world's width in whole chunks
	## (20 / 8 = 2) in place of chunks_x, 3 (the four pairs that move, all in
	## chunk 5 at column 2, row 1, mark index 1 * 2 + 2 = 4: heat_active
	## [0, 0, 0, 0, 1, 0]); or _conduct_chunk reading the chunk's origin by
	## the world's width in whole chunks, maxi(1, width / CHUNK) (chunk 5's
	## origin reads (8, 16), below the world, and (19, 11) gains nothing).
	var on := _hot_case(Vector2i(20, 13), Vector2i(18, 11), Vector2i(19, 11), true)
	var off := _hot_case(Vector2i(20, 13), Vector2i(18, 11), Vector2i(19, 11), false)
	var heat := PackedInt32Array([0, 0, 0, 0, 0, 1])
	var ok: bool = (on["settled"] == true and off["settled"] == true and on["visited"] == 1 and off["visited"] == 4
		and on["gained"] == 46 and off["gained"] == 46 and on["heat"] == heat and off["heat"] == heat
		and on["hash"] == off["hash"])
	var msg := ("expected on / off: settled true / true, visited 1 / 4, (19,11) gained 46 / 46, heat_active "
		+ "[0, 0, 0, 0, 0, 1] / [0, 0, 0, 0, 0, 1], hashes equal; got settled %s / %s, visited %d / %d, gained %d / "
		+ "%d, heat_active %s / %s, hashes equal %s") % [str(on["settled"]), str(off["settled"]), on["visited"],
			off["visited"], on["gained"], off["gained"], str(on["heat"]), str(off["heat"]),
			str(on["hash"] == off["hash"])]
	return H.result("heat_by_marks_on_a_ragged_world", ok, msg)


static func _row(w: CellWorld, y: int, without: int = -1) -> PackedInt32Array:
	## The cells of row y from x 0 to the last, the cell `without` left out
	## (-1: none).
	var cells := PackedInt32Array()
	for x in range(w.width):
		var cell := w.idx(x, y)
		if cell != without:
			cells.append(cell)
	return cells


static func _relaxed_sequence(p: CellProps, on: bool) -> Array:
	## heat_relaxed_cells_count's eight runs on one pass (relax_by_marks as
	## given) and one sleeper over 24 by 8 of air at ambient. Returns
	## [relaxed_cells behind each run, whether run 1 left no chunk marked].
	var w := _air_world(24, 8, p)
	var s := ChunkSleep.new(w.width, w.height)
	var hp := HeatPass.new()
	hp.relax_by_marks = on
	var bottom := _row(w, 7)
	var top := _row(w, 0)
	var counts := PackedInt32Array()
	s.mark_all()
	s.begin_tick()
	hp.run(w, p, NONE, bottom, s)
	counts.append(hp.relaxed_cells)
	var quiet := s.changed.count(1) == 0
	s.begin_tick()
	hp.run(w, p, NONE, bottom, s)
	counts.append(hp.relaxed_cells)
	s.mark_cell(w.idx(0, 7))
	s.begin_tick()
	hp.run(w, p, NONE, bottom, s)
	counts.append(hp.relaxed_cells)
	s.begin_tick()
	s.mark_cell(w.idx(23, 7))
	hp.run(w, p, NONE, bottom, s)
	counts.append(hp.relaxed_cells)
	s.begin_tick()
	s.begin_tick()
	hp.run(w, p, NONE, bottom, s)
	counts.append(hp.relaxed_cells)
	s.begin_tick()
	hp.run(w, p, NONE, top, s)
	counts.append(hp.relaxed_cells)
	s.begin_tick()
	hp.run(w, p, NONE, top, s)
	counts.append(hp.relaxed_cells)
	s.begin_tick()
	hp.relax_by_marks = false
	hp.run(w, p, NONE, top, s)
	counts.append(hp.relaxed_cells)
	return [counts, quiet]


static func _test_heat_relaxed_cells_count() -> Dictionary:
	## Rule W9's count (pass-speed design 16.5): relaxed_cells is the
	## boundary cells the last relaxation did not pass by. 24 by 8 of air at
	## ambient is three chunks in a row (x 0 to 7, 8 to 15, 16 to 23), every
	## pair a tie and every cell at its target e_ambient(301) = 1378, so no
	## run moves or marks anything (asserted behind run 1: the construction's
	## marks are spent by begin_tick and no chunk is marked behind the run).
	## The list is the 24 cells of the bottom row (y 7), three chunks' worth,
	## 8 a chunk; one pass, one sleeper. The guard holds when the last
	## relaxation was this pass's on the same world, sleeper and list, at the
	## sleeper's ticks one less than now.
	## Run 1: mark_all, begin_tick (ticks 1, every chunk active), run: no
	## relaxation before it, 24.
	## Run 2: begin_tick (ticks 2, nothing marked: active [0, 0, 0]), run:
	## the guard holds (ticks 1 = 2 - 1), no chunk active or marked: 0.
	## Run 3: (0, 7) marked (chunk 0), begin_tick (ticks 3, active [1, 1, 0]),
	## run: the guard holds, chunks 0 and 1 active, chunk 2 passed by: 16.
	## Run 4: begin_tick (ticks 4, active [0, 0, 0]), then (23, 7) marked
	## (chunk 2, marked since begin_tick), run: the guard holds, chunk 2
	## marked: 8.
	## Run 5: begin_tick (ticks 5, chunk 2's mark spent), begin_tick (ticks
	## 6), run: the last relaxation was at ticks 4, not 5: the rule is off,
	## 24.
	## Run 6: begin_tick (ticks 7), run with the 24 cells of the top row
	## (y 0): another list, the rule off, 24.
	## Run 7: begin_tick (ticks 8), run with the top row: the guard holds, no
	## chunk active or marked, 0.
	## Run 8: begin_tick (ticks 9), relax_by_marks false, run: 24.
	## Expected [24, 0, 16, 8, 24, 24, 0, 24]; a second pass with
	## relax_by_marks false from the start, on its own world and sleeper,
	## reads 24 eight times.
	## Break: the record's ticks written only when the rule is on: run 1 has
	## no record and writes none, so no later run finds the ticks one less
	## and the rule is never on: runs 2, 3, 4 and 7 read 24.
	var p := H.make_props()
	var on := _relaxed_sequence(p, true)
	var off := _relaxed_sequence(p, false)
	var ok: bool = (on[0] == PackedInt32Array([24, 0, 16, 8, 24, 24, 0, 24]) and on[1] == true
		and off[0] == PackedInt32Array([24, 24, 24, 24, 24, 24, 24, 24]) and off[1] == true)
	var msg := ("expected relaxed_cells [24, 0, 16, 8, 24, 24, 0, 24] with the rule on and 24 eight times with it "
		+ "off, nothing marked behind run 1 in either; got %s and %s, nothing marked %s and %s") % [str(on[0]),
			str(off[0]), str(on[1]), str(off[1])]
	return H.result("heat_relaxed_cells_count", ok, msg)


static func _test_heat_relaxed_cells_second_run_in_a_tick() -> Dictionary:
	## Rule W9's guard, its ticks clause on the side heat_relax_by_marks_guard
	## does not lay (the round's coverage audit, Task 9): the record's ticks
	## must be exactly one less than the sleeper's, so a second relaxation
	## within one tick, which finds the ticks equal, has the rule off and
	## weighs every listed cell (HeatPass._relax's comment: "a second call
	## within one tick finds the ticks equal and the rule off"). The scene of
	## heat_relaxed_cells_count: 24 by 8 of air at ambient, three chunks in a
	## row, the bottom row's 24 cells listed, one pass with relax_by_marks
	## true (as made) and one sleeper; no run moves or marks anything.
	## Run 1: mark_all, begin_tick (ticks 1), run: no record, 24.
	## Run 2: begin_tick (ticks 2, nothing active or marked), run: the
	## record at ticks 1, and 1 = 2 - 1: the rule on, every chunk passed
	## by: 0.
	## Run 3: no begin_tick, run: the record at ticks 2, the sleeper at 2,
	## not one less: the rule off, 24.
	## Run 4: begin_tick (ticks 3), run: the record run 3 wrote at ticks 2,
	## and 2 = 3 - 1: the rule on, 0.
	## Expected [24, 0, 24, 0].
	## Break: the ticks clause taking the record at the sleeper's ticks as
	## well as one less: run 3 finds the rule on and reads 0.
	var p := H.make_props()
	var w := _air_world(24, 8, p)
	var s := ChunkSleep.new(w.width, w.height)
	var hp := HeatPass.new()
	var bottom := _row(w, 7)
	var counts := PackedInt32Array()
	s.mark_all()
	s.begin_tick()
	hp.run(w, p, NONE, bottom, s)
	counts.append(hp.relaxed_cells)
	s.begin_tick()
	hp.run(w, p, NONE, bottom, s)
	counts.append(hp.relaxed_cells)
	hp.run(w, p, NONE, bottom, s)
	counts.append(hp.relaxed_cells)
	s.begin_tick()
	hp.run(w, p, NONE, bottom, s)
	counts.append(hp.relaxed_cells)
	var ok := counts == PackedInt32Array([24, 0, 24, 0]) and s.ticks == 3
	var msg := "expected relaxed_cells [24, 0, 24, 0] and the sleeper's ticks 3; got %s and %d" % [str(counts),
		s.ticks]
	return H.result("heat_relaxed_cells_second_run_in_a_tick", ok, msg)


static func _relax_scene(p: CellProps, iron: bool) -> CellWorld:
	## 24 by 8 of air at ambient, three chunks in a row; with iron, (20, 7)
	## an iron wall in place of its air, at ambient (cap 907_749, energy
	## E_IRON_293).
	var w := CellWorld.new(24, 8)
	if iron:
		var c := w.idx(20, 7)
		w.mask[c] = CellWorld.MASK_WALL
		w.wall_substance[c] = H.IRON
	H.fill_air(w, p)
	return w


static func _relax_pair(p: CellProps, worlds: Array[CellWorld], list: PackedInt32Array) -> Dictionary:
	## Two heat passes over the two worlds given, the first with
	## relax_by_marks true, the second with it false, each with a new
	## sleeper of its own; both run twice (begin_tick, run) with the list
	## given, so the first has its rule on from its second run. Returns
	## {"worlds", "sleeps", "passes"}, the rule's side first.
	var sleeps: Array[ChunkSleep] = []
	var passes: Array[HeatPass] = []
	for i in range(2):
		sleeps.append(ChunkSleep.new(worlds[i].width, worlds[i].height))
		var hp := HeatPass.new()
		hp.relax_by_marks = i == 0
		passes.append(hp)
	var pair := {"worlds": worlds, "sleeps": sleeps, "passes": passes}
	_relax_step(p, pair, list, true)
	_relax_step(p, pair, list, true)
	return pair


static func _scene_pair(p: CellProps, iron: bool, list: PackedInt32Array) -> Dictionary:
	## _relax_pair on two worlds of _relax_scene.
	var worlds: Array[CellWorld] = [_relax_scene(p, iron), _relax_scene(p, iron)]
	return _relax_pair(p, worlds, list)


static func _relax_step(p: CellProps, pair: Dictionary, list: PackedInt32Array, begin: bool) -> void:
	## One run of each pass of the pair on its world and sleeper, with no
	## burner cells and the list given; with begin, its sleeper's begin_tick
	## first.
	var worlds: Array[CellWorld] = pair["worlds"]
	var sleeps: Array[ChunkSleep] = pair["sleeps"]
	var passes: Array[HeatPass] = pair["passes"]
	for i in range(2):
		if begin:
			sleeps[i].begin_tick()
		passes[i].run(worlds[i], p, NONE, list, sleeps[i])


static func _raise(pair: Dictionary, mark: bool) -> int:
	## Raises the energy of (20, 7) by 1 000 quanta in both worlds of the
	## pair, with its mark on each world's sleeper when mark is true.
	## Returns the cell.
	var worlds: Array[CellWorld] = pair["worlds"]
	var sleeps: Array[ChunkSleep] = pair["sleeps"]
	var c := worlds[0].idx(20, 7)
	for i in range(2):
		worlds[i].energy[c] += 1000
		if mark:
			sleeps[i].mark_cell(c)
	return c


static func _test_heat_relax_by_marks_marked_write_exact() -> Dictionary:
	## A write with its mark is relaxed as with rule W9 off (pass-speed design
	## 16.7), and one without it is passed by. Each witness is a new pair
	## (_scene_pair: 24 by 8 of air at ambient, the bottom row the list, the
	## rule's pass and a pass with relax_by_marks false, each with its own
	## world and sleeper, both run twice: the second run has the first
	## pass's guard holding, and no chunk active or marked at ticks 2). The
	## write raises the energy of (20, 7), chunk 2, from its target 1378 to
	## 2378.
	## marked_before: the write marked, begin_tick (ticks 3, active [0, 1,
	## 1]), run. Chunk 2 is active by its own mark, so the pass visits it
	## (rule W4 passes chunk 1 by, woken by a neighbour alone) and the rule
	## weighs its cells: in both, each of the three pairs of (20, 7) ((19,
	## 7), (21, 7), (20, 6); none below the bottom row) moves q = (min(k,
	## clamp) * diff) >> 22 with k = 20_971 / 10 = 2097, clamp = 301 * 301 /
	## (4 * 602) = 37 and diff = (2378 << 22) / 301 - 19_201_830 =
	## 33_136_394 - 19_201_830 = 13_934_564: (37 * 13_934_564) >> 22 = 122;
	## (20, 7) holds 2378 - 366 = 2012, (19, 7) and (21, 7) 1500. The
	## relaxation then takes (2012 - 1378) / 10 = 63 and 122 / 10 = 12
	## twice: boundary_energy_out 87 in both, every cell's energy equal.
	## marked_since: begin_tick first (ticks 3, nothing marked, active
	## [0, 0, 0]), then the write and its mark, run: no chunk is active or
	## heat-active, so no pair is weighed; chunk 2 is marked, so the rule
	## weighs its cells: (20, 7) gives (2378 - 1378) / 10 = 100 in both,
	## boundary_energy_out 100, every cell equal.
	## unmarked_is_passed_by: begin_tick, the same write with no mark, run:
	## the chunk is asleep, so no pair of it is weighed; the rule's pass
	## passes every listed cell by and leaves (20, 7) at 2378, as written;
	## the second pass relaxes it by 100 (a tenth of 1 000, the cell at its
	## target before the write) to 2278; no other cell differs (each other
	## listed cell is at its target, a step of 0). The third witness shows
	## the scene reaches a cell the rule passes by, and is the test that
	## tells of a writer that does not mark.
	## Break: the rule's test reading active alone (not changed):
	## marked_since's (20, 7) is passed by and reads 2378 against 2278.
	var p := H.make_props()
	var bottom := _row(CellWorld.new(24, 8), 7)
	var before := _scene_pair(p, false, bottom)
	_raise(before, true)
	_relax_step(p, before, bottom, true)
	var bw: Array[CellWorld] = before["worlds"]
	var bp: Array[HeatPass] = before["passes"]
	var before_ok := (bw[0].energy == bw[1].energy and bp[0].boundary_energy_out == 87
		and bp[1].boundary_energy_out == 87)
	var since := _scene_pair(p, false, bottom)
	var ss: Array[ChunkSleep] = since["sleeps"]
	for s in ss:
		s.begin_tick()
	var c := _raise(since, true)
	_relax_step(p, since, bottom, false)
	var sw: Array[CellWorld] = since["worlds"]
	var sp: Array[HeatPass] = since["passes"]
	var since_ok := (sw[0].energy == sw[1].energy and sw[0].energy[c] == 2278
		and sp[0].boundary_energy_out == 100 and sp[1].boundary_energy_out == 100)
	var unmarked := _scene_pair(p, false, bottom)
	var us: Array[ChunkSleep] = unmarked["sleeps"]
	for s in us:
		s.begin_tick()
	_raise(unmarked, false)
	_relax_step(p, unmarked, bottom, false)
	var uw: Array[CellWorld] = unmarked["worlds"]
	var others := 0
	for cell in range(uw[0].cell_count):
		if cell != c and uw[0].energy[cell] != uw[1].energy[cell]:
			others += 1
	var unmarked_ok := uw[0].energy[c] == E_AIR_293 + 1000 and uw[1].energy[c] == E_AIR_293 + 900 and others == 0
	var ok := before_ok and since_ok and unmarked_ok
	var msg := ("expected marked_before: energies equal, boundary_energy_out 87 / 87; marked_since: energies equal, "
		+ "(20,7) 2278, out 100 / 100; unmarked_is_passed_by: (20,7) 2378 / 2278, no other cell differing; got "
		+ "marked_before equal %s, out %d / %d; marked_since equal %s, (20,7) %d / %d, out %d / %d; "
		+ "unmarked_is_passed_by (20,7) %d / %d, %d other cells differing") % [str(bw[0].energy == bw[1].energy),
			bp[0].boundary_energy_out, bp[1].boundary_energy_out, str(sw[0].energy == sw[1].energy),
			sw[0].energy[c], sw[1].energy[c], sp[0].boundary_energy_out, sp[1].boundary_energy_out,
			uw[0].energy[c], uw[1].energy[c], others]
	return H.result("heat_relax_by_marks_marked_write_exact", ok, msg)


static func _guard_said(witness: String, worlds: Array[CellWorld], sleeps: Array[ChunkSleep]) -> String:
	## "" when the two worlds hold the same energies, (20, 7) holds
	## E_IRON_293 + 900 in both (relaxed by 100 from its write) and the two
	## sleepers the run was handed hold the same flags; else the witness's
	## name and what it found.
	var c := worlds[0].idx(20, 7)
	var flags := P.sleepers_differ(sleeps[0], sleeps[1])
	if worlds[0].energy == worlds[1].energy and worlds[0].energy[c] == E_IRON_293 + 900 and flags == "":
		return ""
	return "%s: (20,7) %d / %d, energies equal %s, flags %s" % [witness, worlds[0].energy[c],
		worlds[1].energy[c], str(worlds[0].energy == worlds[1].energy), "equal" if flags == "" else flags]


static func _test_heat_relax_by_marks_guard() -> Dictionary:
	## Rule W9's guard, clause by clause (pass-speed design 16.5): each
	## witness has a write whose mark is no longer in the flags the run
	## reads, and the guard turns the rule off, so the rule's pass relaxes
	## the written cell as the pass with relax_by_marks false does. Each is a
	## new pair as in heat_relax_by_marks_marked_write_exact (_scene_pair,
	## run twice), with (20, 7) an iron wall (cap 907_749) in place of its
	## air: a boundary cell as the vessel's edge walls are, heavy enough that
	## its write moves no quantum by conduction, so its chunk can be quiet a
	## tick after the write while the cell stands off its target (an air
	## cell's write of 1 000 moves 122 to each neighbour, marks its chunk
	## and keeps it active, and no clause would then be needed). The iron at
	## ambient holds E_IRON_293 = 4_155_788, temperature (4_155_788 << 22) /
	## 907_749 = 19_202_046 against air's 19_201_830; a pair of it and air
	## has k = min(83_886_080, 20_971) / 10 = 2097 and clamp = 907_749 * 301
	## / (4 * 908_050) = 75, so at ambient (75 * 216) >> 22 = 0 and with the
	## write of 1 000 ((4_156_788 << 22) / 907_749 = 19_206_666, a difference
	## of 4836) (75 * 4836) >> 22 = 0: no pair moves. The write raises (20,
	## 7) by 1 000 to 4_156_788; relaxed, it loses 1 000 / 10 = 100 and
	## holds 4_156_688. Each witness asserts the two worlds' energies equal,
	## (20, 7) at 4_156_688 in both and the sleepers the run was handed
	## equal.
	## two_begin_ticks: the write marked, then two begin_ticks (ticks 4,
	## the mark spent by the first with no heat run behind it), run: the last
	## relaxation was at ticks 2, not 3.
	## other_sleeper: the write marked on each pair's sleeper; the run handed
	## a second sleeper of the same size, made (every chunk marked) and
	## stepped by three begin_ticks: ticks 3, one more than the last run's,
	## and nothing active (its heat_active, all 1 from construction, has the
	## pass visit every chunk, where no pair moves).
	## other_world: a second world of the scene, (20, 7) raised by 1 000 and
	## never marked, handed with the same sleeper and list one begin_tick on
	## (ticks 3, nothing active or heat-active).
	## other_list: the pair run twice with the bottom row without (20, 7);
	## the write marked, begin_tick (ticks 3, chunk 2 active), a run with
	## that list (no pair moves; its cells of chunk 2 at their targets);
	## begin_tick (ticks 4, nothing active), a run with the whole bottom row,
	## which holds (20, 7) where the last list did not.
	## list_grown_in_place: the same, the list one array object handed to
	## both passes; behind the run that spends the write's mark, (20, 7) is
	## appended to that object in place, and the next run is handed it:
	## the record holds a copy, which lacks (20, 7).
	## load: the write marked; a new pass (relax_by_marks as before) and a
	## new sleeper on the same world, the sleeper's construction marks spent
	## by a begin_tick and a second begin_tick with nothing marked (ticks 2,
	## nothing active): the new pass has no relaxation behind it, and its
	## first weighs all.
	## Break: the guard without its sleeper clause: other_sleeper's (20, 7)
	## is passed by and reads 4_156_788 against 4_156_688.
	var p := H.make_props()
	var c := CellWorld.new(24, 8).idx(20, 7)
	var bottom := _row(CellWorld.new(24, 8), 7)
	var found := PackedStringArray()
	var pair := _scene_pair(p, true, bottom)
	_raise(pair, true)
	var sleeps: Array[ChunkSleep] = pair["sleeps"]
	for s in sleeps:
		s.begin_tick()
	_relax_step(p, pair, bottom, true)
	found.append(_guard_said("two_begin_ticks", pair["worlds"], sleeps))
	pair = _scene_pair(p, true, bottom)
	_raise(pair, true)
	var worlds: Array[CellWorld] = pair["worlds"]
	var passes: Array[HeatPass] = pair["passes"]
	var seconds: Array[ChunkSleep] = []
	for i in range(2):
		var s2 := ChunkSleep.new(24, 8)
		for _n in range(3):
			s2.begin_tick()
		passes[i].run(worlds[i], p, NONE, bottom, s2)
		seconds.append(s2)
	found.append(_guard_said("other_sleeper", worlds, seconds))
	pair = _scene_pair(p, true, bottom)
	sleeps = pair["sleeps"]
	passes = pair["passes"]
	var others: Array[CellWorld] = []
	for i in range(2):
		var w2 := _relax_scene(p, true)
		w2.energy[c] += 1000
		sleeps[i].begin_tick()
		passes[i].run(w2, p, NONE, bottom, sleeps[i])
		others.append(w2)
	found.append(_guard_said("other_world", others, sleeps))
	var old := _row(CellWorld.new(24, 8), 7, c)
	pair = _scene_pair(p, true, old)
	_raise(pair, true)
	_relax_step(p, pair, old, true)
	_relax_step(p, pair, bottom, true)
	found.append(_guard_said("other_list", pair["worlds"], pair["sleeps"]))
	var grown := _row(CellWorld.new(24, 8), 7, c)
	pair = _scene_pair(p, true, grown)
	_raise(pair, true)
	_relax_step(p, pair, grown, true)
	grown.append(c)
	_relax_step(p, pair, grown, true)
	found.append(_guard_said("list_grown_in_place", pair["worlds"], pair["sleeps"]))
	pair = _scene_pair(p, true, bottom)
	_raise(pair, true)
	worlds = pair["worlds"]
	var fresh: Array[ChunkSleep] = []
	for i in range(2):
		var hp := HeatPass.new()
		hp.relax_by_marks = i == 0
		var s3 := ChunkSleep.new(24, 8)
		s3.begin_tick()
		s3.begin_tick()
		hp.run(worlds[i], p, NONE, bottom, s3)
		fresh.append(s3)
	found.append(_guard_said("load", worlds, fresh))
	var said := ""
	for line in found:
		if line != "":
			said += line + "; "
	var ok := said == ""
	var msg := ("expected each of two_begin_ticks, other_sleeper, other_world, other_list, list_grown_in_place and "
		+ "load to give equal energies, (20,7) at 4156688 in both and equal flags; got %s") % [
			"all of them" if ok else said]
	return H.result("heat_relax_by_marks_guard", ok, msg)


static func _test_heat_relax_by_marks_hot_boundary_exact() -> Dictionary:
	## Rule W9 against its off road under a real writer (pass-speed design
	## 16.7): the cells the heat pass's own _apply writes reach a boundary
	## cell through chunks that sleep. Two passes, the second with
	## relax_by_marks false, each on its own world and sleeper: 40 by 8 of
	## air at ambient (five chunks in a row, x 0 to 7 ... 32 to 39) with a
	## strip of iron wall in rows 6 and 7 from x 28 to x 35 (chunk 3 holds
	## x 28 to 31, chunk 4 x 32 to 35), at ambient; the list is the strip's
	## four cells of row 7 in the last chunk, (32, 7) to (35, 7). Both
	## passes run twice (_relax_pair; iron and air at ambient are at rest,
	## (75 * 216) >> 22 = 0, and iron beside iron is a tie), so the first
	## has its rule on. Then the iron of (30, 6), in chunk 3, is raised by
	## 30 degrees by hand, to E_IRON_323 = 4_581_295, with its mark; then
	## begin_tick and run a tick on each until both sleepers show no chunk
	## active and no chunk heat-active behind five ticks in a row, at most
	## 3 000 ticks. Asserts: every cell's energy and the sleepers' flags
	## (sleepers_differ) equal behind every tick, the end reached, and the
	## first pass's relaxed_cells 0 in each of the five (no chunk active or
	## marked, the guard holding).
	## Why the mutation shows: tick 1 visits chunk 3 alone (rule W4 passes
	## chunks 2 and 4 by, woken by its mark alone) and moves heat from (30,
	## 6) into (29, 6), (31, 6) and (30, 7), iron pairs at clamp 113_468; tick
	## 2 moves it on into (31, 7) and across the border into (32, 6) (a pair
	## into a chunk the pass does not visit is weighed from chunk 3's side);
	## tick 3 into (32, 7), from (31, 7) and (32, 6). With _apply marking,
	## chunk 3's own marks keep it active and tick 2's apply marks chunk 4,
	## active in tick 3, so the rule weighs (32, 7). With _apply marking
	## nothing, no chunk is active or marked from tick 2 on (heat_active
	## alone has the pass visit chunks 3 and 4), so in tick 3 the first pass
	## passes (32, 7) by and the second relaxes it.
	## Break: HeatPass._apply without its sleep.mark_cell(cell): the two
	## part by the third tick.
	var p := H.make_props()
	var worlds: Array[CellWorld] = []
	for _i in range(2):
		var w := CellWorld.new(40, 8)
		for y in [6, 7]:
			for x in range(28, 36):
				var cell := w.idx(x, y)
				w.mask[cell] = CellWorld.MASK_WALL
				w.wall_substance[cell] = H.IRON
		H.fill_air(w, p)
		worlds.append(w)
	var list := PackedInt32Array()
	for x in range(32, 36):
		list.append(worlds[0].idx(x, 7))
	var pair := _relax_pair(p, worlds, list)
	var sleeps: Array[ChunkSleep] = pair["sleeps"]
	var passes: Array[HeatPass] = pair["passes"]
	var hot := worlds[0].idx(30, 6)
	for i in range(2):
		worlds[i].energy[hot] = E_IRON_323
		sleeps[i].mark_cell(hot)
	var ticks := 0
	var quiet := 0
	var relaxed := PackedInt32Array()
	var diff := ""
	while diff == "" and quiet < 5 and ticks < 3000:
		_relax_step(p, pair, list, true)
		ticks += 1
		var flags := P.sleepers_differ(sleeps[0], sleeps[1])
		if worlds[0].energy != worlds[1].energy:
			diff = "tick %d: the energies differ, (32,7) %d / %d" % [ticks, worlds[0].energy[list[0]],
				worlds[1].energy[list[0]]]
		elif flags != "":
			diff = "tick %d: %s" % [ticks, flags]
		elif sleeps[0].active_count() == 0 and sleeps[0].heat_active.count(1) == 0:
			quiet += 1
			relaxed.append(passes[0].relaxed_cells)
		else:
			quiet = 0
			relaxed.clear()
	var ok := diff == "" and quiet == 5 and relaxed == PackedInt32Array([0, 0, 0, 0, 0])
	var msg := ("expected the two equal behind every tick, five quiet ticks in a row reached within 3000 and the "
		+ "rule's relaxed_cells 0 in each; got %s after %d ticks, %d quiet in a row, relaxed_cells %s") % [
			"no difference" if diff == "" else diff, ticks, quiet, str(relaxed)]
	return H.result("heat_relax_by_marks_hot_boundary_exact", ok, msg)


static func _clamp_count_case(hp: HeatPass, hot: bool) -> PackedInt32Array:
	## 4 by 4 (one chunk): a wall of iron at (1, 1), air ONE in every other
	## cell, every cell at ambient for what it holds; with hot, (3, 3)
	## written to E_AIR_373. One run of the pass given on a new sleeper with
	## every chunk active and heat-active: [clamped_pairs,
	## conductivities_formed] behind it.
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	_wall(w, w.idx(1, 1), H.IRON, 0)
	H.fill_air(w, p)
	if hot:
		w.energy[w.idx(3, 3)] = E_AIR_373
	hp.run(w, p, NONE, NONE, H.all_active(w))
	return PackedInt32Array([hp.clamped_pairs, hp.conductivities_formed])


static func _test_heat_clamped_pairs_count() -> Dictionary:
	## The count of form F10 (pass-speed design 2026-12-28, 16.6; R3-L5):
	## clamped_pairs is the pairs the run's walk put out by the clamp's test
	## (two thermal masses above 0, two temperatures, and the clamp times
	## the difference shifted right by 22 is 0), and conductivities_formed
	## the conductivities formed, now only for a pair the test let through;
	## _enter resets both. One HeatPass, two runs (_clamp_count_case). Run
	## 1, the soak's reference scene in small: air ONE has thermal mass
	## (1258 * 251_658) >> 20 = 301, e_ambient 1378, temperature (1378 <<
	## 22) / 301 = 19_201_830; the iron wall (8_252_293 * 115_343) >> 20 =
	## 907_749, e_ambient 4_155_788, temperature (4_155_788 << 22) / 907_749
	## = 19_202_046; difference 216. Clamp 301 * 907_749 / (4 * (301 +
	## 907_749)) = 273_232_449 / 3_632_200 = 75, and (75 * 216) >> 22 =
	## 16_200 >> 22 = 0: the wall's four pairs ((0, 1) and (1, 0) list their
	## right and down pairs to it, (1, 1) its own two) are put out before a
	## conductivity is formed, and every other pair is two cells of air at
	## ambient, a tie: [4, 0]. Run 2, the same scene with (3, 3) at 1754,
	## temperature (1754 << 22) / 301 = 24_441_226, difference 5_239_396
	## against its two neighbours: clamp 301 * 301 / (4 * 602) = 90_601 /
	## 2408 = 37, (37 * 5_239_396) >> 22 = 193_857_652 >> 22 = 46, let
	## through; the walk lists (3, 2)-(3, 3) first (the down pair of (3,
	## 2)), forming both conductivities, then (2, 3)-(3, 3) (the right pair
	## of (2, 3)), forming that of (2, 3) alone; the wall's four put out
	## again: [4, 3]. Run 2 widens the brief's scene, in which every pair
	## past the tie test is put out, so that clamped_pairs counted for every
	## such pair reads more (6). A ReferenceHeatPass, whose walk is the
	## round's start and counts nothing, reads [0, 0] in both.
	## Break: the count not reset in _enter (the second run reads [8, 3]).
	var hp := HeatPass.new()
	var first := _clamp_count_case(hp, false)
	var second := _clamp_count_case(hp, true)
	var ref := ReferenceHeatPass.new()
	var ref_first := _clamp_count_case(ref, false)
	var ref_second := _clamp_count_case(ref, true)
	var ok := (first == PackedInt32Array([4, 0]) and second == PackedInt32Array([4, 3])
		and ref_first == PackedInt32Array([0, 0]) and ref_second == PackedInt32Array([0, 0]))
	var msg := ("expected [clamped_pairs, conductivities_formed] [4, 0] then [4, 3], and [0, 0] twice for the "
		+ "reference; got %s then %s, and %s, %s") % [str(first), str(second), str(ref_first), str(ref_second)]
	return H.result("heat_clamped_pairs_count", ok, msg)


static func _lay(w: CellWorld, at: Vector2i, sub: int, amt: int, own: int, e: int) -> void:
	## A portion of sub, amount amt, owned by own, at the cell at, which
	## holds energy e.
	var cell := w.idx(at.x, at.y)
	w.add_portion(cell, sub, amt, own)
	w.energy[cell] = e


static func _clamp_world(quick: int, still: int) -> CellWorld:
	## The scene of heat_clamped_pairs_are_the_reference_pairs: 16 by 8
	## (chunks 0 and 1 side by side), every cell empty (thermal mass 0)
	## but the nine pairs of _clamp_pairs, each pair's cells with no other
	## neighbour that holds anything. Row 1: water 16_392 at (1, 1) and (2,
	## 1) holding 81_960 and 81_968; water 2^18 at (4, 1) and (5, 1),
	## 1_200_128 and 1_200_136; air ONE at (7, 1) and (8, 1), 1378 and 1754;
	## water ONE at (10, 1) and (11, 1), 4_800_512 and 4_800_522, and at
	## (13, 1) and (14, 1), 4_800_512 and 4_800_612. Row 3: water 2^18 at
	## (1, 3) and (2, 3), 1_200_128 and 1_200_228; the substance still
	## (conductivity 0) ONE at (4, 3), 4_964_352, beside water ONE at (5,
	## 3), 4_800_512; air ONE at (10, 3), 1378, beside a wall of iron at
	## (11, 3), 5_290_474; quick at PORTION_MAX_Q at (13, 3) and (14, 3),
	## 20_971_500_000 and 614_464_950.
	var w := CellWorld.new(16, 8)
	var liquid := CellWorld.OWNER_LIQUID
	var quarter := ONE / 4
	_lay(w, Vector2i(1, 1), H.WATER, 16_392, liquid, 81_960)
	_lay(w, Vector2i(2, 1), H.WATER, 16_392, liquid, 81_968)
	_lay(w, Vector2i(4, 1), H.WATER, quarter, liquid, 1_200_128)
	_lay(w, Vector2i(5, 1), H.WATER, quarter, liquid, 1_200_136)
	_lay(w, Vector2i(7, 1), H.AIR, ONE, CellWorld.OWNER_GAS, E_AIR_293)
	_lay(w, Vector2i(8, 1), H.AIR, ONE, CellWorld.OWNER_GAS, E_AIR_373)
	_lay(w, Vector2i(10, 1), H.WATER, ONE, liquid, E_WATER_293)
	_lay(w, Vector2i(11, 1), H.WATER, ONE, liquid, E_WATER_293 + 10)
	_lay(w, Vector2i(13, 1), H.WATER, ONE, liquid, E_WATER_293)
	_lay(w, Vector2i(14, 1), H.WATER, ONE, liquid, E_WATER_293 + 100)
	_lay(w, Vector2i(1, 3), H.WATER, quarter, liquid, 1_200_128)
	_lay(w, Vector2i(2, 3), H.WATER, quarter, liquid, 1_200_228)
	_lay(w, Vector2i(4, 3), still, ONE, liquid, E_WATER_303)
	_lay(w, Vector2i(5, 3), H.WATER, ONE, liquid, E_WATER_293)
	_lay(w, Vector2i(10, 3), H.AIR, ONE, CellWorld.OWNER_GAS, E_AIR_293)
	_wall(w, w.idx(11, 3), H.IRON, E_IRON_373)
	_lay(w, Vector2i(13, 3), quick, CellWorld.PORTION_MAX_Q, liquid, 20_971_500_000)
	_lay(w, Vector2i(14, 3), quick, CellWorld.PORTION_MAX_Q, liquid, 614_464_950)
	return w


static func _clamp_pairs() -> Array[Vector4i]:
	## The nine pairs of _clamp_world as (hot x, hot y, cold x, cold y), in
	## the order of the witnesses of heat_clamped_pairs_are_the_reference_pairs
	## (under_the_floor to portion_bound).
	return [Vector4i(2, 1, 1, 1), Vector4i(5, 1, 4, 1), Vector4i(11, 1, 10, 1), Vector4i(14, 1, 13, 1),
		Vector4i(2, 3, 1, 3), Vector4i(4, 3, 5, 3), Vector4i(11, 3, 10, 3), Vector4i(8, 1, 7, 1),
		Vector4i(13, 3, 14, 3)]


static func _clamp_laws(w: CellWorld, snap: Array) -> Array[PackedInt64Array]:
	## For each pair of _clamp_pairs, from the snapshot taken before a run
	## of one cycle (_law_snapshot) and the energies the run left in w:
	## [the clamp's product clamp * (temp_h - temp_c), k = min(cond_h,
	## cond_c) / TICK_HZ, the clamp mul_div(cap_h, cap_c, 4 * (cap_h +
	## cap_c)), the energy the hot cell lost].
	var cap: PackedInt64Array = snap[0]
	var temp: PackedInt64Array = snap[1]
	var cond: PackedInt64Array = snap[2]
	var e0: PackedInt64Array = snap[3]
	var laws: Array[PackedInt64Array] = []
	for v: Vector4i in _clamp_pairs():
		var h := w.idx(v.x, v.y)
		var c := w.idx(v.z, v.w)
		var clamp_q := FixedMath.mul_div(cap[h], cap[c], 4 * (cap[h] + cap[c]))
		laws.append(PackedInt64Array([clamp_q * (temp[h] - temp[c]), mini(cond[h], cond[c]) / FixedMath.TICK_HZ,
			clamp_q, e0[h] - w.energy[h]]))
	return laws


static func _test_heat_clamped_pairs_are_the_reference_pairs() -> Dictionary:
	## Form F10 (pass-speed design 2026-12-28, 16.6) against
	## ReferenceHeatPass, whose walk forms a pair's conductivities and its
	## flux by _prep and _exchange: a HeatPass and a ReferenceHeatPass on
	## two copies of _clamp_world (the props of make_props with quick, the
	## liquid of heat_clamp_binds_at_the_portion_bound, and still, a liquid
	## of 1_000_000 ppm density and heat capacity and conductivity 0), each
	## with its own new sleeper; two runs of one cycle, each behind a
	## begin_tick of each sleeper; then the same two passes with substeps 2
	## on fresh copies and fresh sleepers, one run. Behind each of the three
	## runs the two worlds and sleepers are alike (PassSpeedHelpers.
	## worlds_differ: energies, the hash and the sleepers' flags). Water's
	## thermal mass is its amount (density and heat capacity 2^20), so a
	## temperature is (e << 22) / amount; a conductivity of one slot is
	## ((amt * k) >> 20) * 2^20 / amt. The witnesses ([product, k, clamp,
	## the hot cell's loss] by _clamp_laws over the reference's run 1, each
	## an exact array), each 1:
	## [0] under_the_floor: water 16_392, temperatures (81_960 << 22) /
	## 16_392 = 5 * 2^22 = 20_971_520 and (81_968 << 22) / 16_392 =
	## 20_973_567 (8 * 2^22 = 16_392 * 2047 + 8), difference 2047; clamp
	## 16_392^2 / (4 * 32_784) = 268_697_664 / 131_136 = 2049; product 2049
	## * 2047 = 4_194_303 = 2^22 - 1, put out; k = (((16_392 * 629_145) >>
	## 20) * 2^20 / 16_392) / 10 = 629_132 / 10 = 62_913: [4_194_303,
	## 62_913, 2049, 0].
	## [1] at_the_floor: water 2^18, temperature 16 * e: 19_202_048 and
	## 19_202_176, difference 128; clamp 2^36 / 2^21 = 32_768; product
	## exactly 2^22, let through; k 629_144 / 10 = 62_914 above the clamp, so
	## the clamp binds and q = (32_768 * 128) >> 22 = 1: [4_194_304, 62_914,
	## 32_768, 1].
	## [2] rate_stops_it: water ONE, temperature 4 * e: 19_202_048 and
	## 19_202_088, difference 40; clamp 2^40 / 2^23 = 131_072, product
	## 5_242_880, let through; k = 629_145 / 10 = 62_914 below the clamp, q =
	## (62_914 * 40) >> 22 = 2_516_560 >> 22 = 0: [5_242_880, 62_914,
	## 131_072, 0].
	## [3] rate_below_clamp_moves: water ONE, difference 400, product
	## 52_428_800; q = (62_914 * 400) >> 22 = 25_165_600 >> 22 = 5:
	## [52_428_800, 62_914, 131_072, 5].
	## [4] clamp_binds: water 2^18, difference 1600, clamp 32_768 below k,
	## q = (32_768 * 1600) >> 22 = 52_428_800 >> 22 = 12: [52_428_800,
	## 62_914, 32_768, 12].
	## [5] zero_conductivity: still ONE (thermal mass 2^20), temperature 4 *
	## 4_964_352 = 19_857_408, against water at 19_202_048: difference
	## 655_360, clamp 131_072, product 85_899_345_920, let through; still's
	## conductivity 0, k = min(0, 629_145) / 10 = 0 and q 0: [85_899_345_920,
	## 0, 131_072, 0], and the snapshot's conductivity of (4, 3) is 0.
	## [6] wall_pair: the iron wall at 5_290_474, temperature (5_290_474 <<
	## 22) / 907_749 = 24_444_925, against air at 19_201_830: difference
	## 5_243_095, clamp 301 * 907_749 / (4 * 908_050) = 75, product
	## 393_232_125, k = min(20_971, 83_886_080) / 10 = 2097, q = 393_232_125
	## >> 22 = 93: [393_232_125, 2097, 75, 93], and (11, 3) is a wall.
	## [7] across_chunks: air 1754 at (8, 1), chunk 1, temperature
	## 24_441_226, against 1378 at (7, 1), chunk 0: difference 5_239_396,
	## clamp 301 * 301 / 2408 = 37, product 193_857_652, k 2097, q 46:
	## [193_857_652, 2097, 37, 46], the two cells' chunks differing.
	## [8] portion_bound: the pair of heat_clamp_binds_at_the_portion_bound,
	## thermal mass 134_217_600, temperatures 655_360_000 and 19_202_048,
	## difference 636_157_952, clamp 16_777_200 below k = 2^28 / 10 =
	## 26_843_545, product 10_672_949_192_294_400 (54 bits), q
	## 2_544_629_381: [10_672_949_192_294_400, 26_843_545, 16_777_200,
	## 2_544_629_381]. Where the clamp binds the test's product is the one
	## the flux forms, so its 64-bit bound is the law's own (exact design
	## 4.4); where the rate binds, the same caps and temperatures with a
	## rate above the clamp are a state the law bounds too.
	## [9] second_run: run 2 alike, and the product's [clamped_pairs,
	## conductivities_formed] [1, 16] behind run 1 (under_the_floor put
	## out, the eight others let through, two conductivities each) and [2,
	## 14] behind run 2: at_the_floor now 1_200_129 / 1_200_135, difference
	## 96, product 3_145_728, put out; every other pair is let through
	## again (rate_stops_it and zero_conductivity unchanged; the
	## differences rate_below_clamp_moves 360, clamp_binds 1216, wall_pair
	## 3_946_751, across_chunks 3_957_416 and portion_bound 477_118_465,
	## each product above 2^22).
	## [10] two_cycles: the third run alike and its counts [2, 32]: k halves
	## (water 31_457, air 1048, quick 13_421_772), under_the_floor is put
	## out in both cycles, and the other eight pass the test in both (at
	## the floor k 31_457 is below the clamp, so q = (31_457 * 128) >> 22 =
	## 0 and nothing moves in either cycle; the second cycle's differences,
	## rate_below_clamp_moves 384, clamp_binds 1248, wall_pair 3_946_751,
	## across_chunks 3_957_416 and portion_bound 508_926_247, each give a
	## product above 2^22): eight pairs, two conductivities each, once a
	## cycle.
	## The shift made 21 moves the counts alone: under_the_floor's pair, and
	## in run 2 at_the_floor's, each with a product between 2^21 and 2^22,
	## are let through and form their two conductivities ([0, 18], [0, 18],
	## [0, 36]), the energies unchanged.
	## Break: the test's shift made 23 (at_the_floor's pair, whose product
	## is exactly 2^22, moves one quantum in the reference and not in the
	## product).
	var p := H.make_props()
	var quick := p.add_ppm("Quick", SubstanceDef.Phase.LIQUID, 1_999_999, 2_000_000, 256_000_000, 1_000_000,
		Color.WHITE, 1_000_000, 300_000)
	var still := p.add_ppm("Still", SubstanceDef.Phase.LIQUID, 1_000_000, 1_000_000, 0, 1_000_000, Color.WHITE,
		1_000_000, 300_000)
	var hp := HeatPass.new()
	var ref := ReferenceHeatPass.new()
	var diffs := PackedStringArray()
	var counts: Array[PackedInt32Array] = []
	var laws: Array[PackedInt64Array] = []
	var zero_cond := -1
	var cross := false
	var wall := false
	for cycles: int in [1, 2]:
		hp.substeps = cycles
		ref.substeps = cycles
		var wa := _clamp_world(quick, still)
		var wb := _clamp_world(quick, still)
		var sa := ChunkSleep.new(wa.width, wa.height)
		var sb := ChunkSleep.new(wb.width, wb.height)
		for run in range(3 - cycles):
			var snap := _law_snapshot(wb, p)
			sa.begin_tick()
			hp.run(wa, p, NONE, NONE, sa)
			sb.begin_tick()
			ref.run(wb, p, NONE, NONE, sb)
			diffs.append(P.worlds_differ(wa, wb, sa, sb))
			counts.append(PackedInt32Array([hp.clamped_pairs, hp.conductivities_formed]))
			if cycles == 1 and run == 0:
				laws = _clamp_laws(wb, snap)
				var cond: PackedInt64Array = snap[2]
				zero_cond = cond[wb.idx(4, 3)]
				cross = sb.chunk_of(wb.idx(8, 1)) != sb.chunk_of(wb.idx(7, 1))
				wall = wb.mask[wb.idx(11, 3)] == CellWorld.MASK_WALL
	var want: Array[PackedInt64Array] = [
		PackedInt64Array([4_194_303, 62_913, 2049, 0]), PackedInt64Array([4_194_304, 62_914, 32_768, 1]),
		PackedInt64Array([5_242_880, 62_914, 131_072, 0]), PackedInt64Array([52_428_800, 62_914, 131_072, 5]),
		PackedInt64Array([52_428_800, 62_914, 32_768, 12]), PackedInt64Array([85_899_345_920, 0, 131_072, 0]),
		PackedInt64Array([393_232_125, 2097, 75, 93]), PackedInt64Array([193_857_652, 2097, 37, 46]),
		PackedInt64Array([10_672_949_192_294_400, 26_843_545, 16_777_200, 2_544_629_381])]
	var seen := PackedInt32Array()
	for i in range(want.size()):
		var hit := laws.size() == want.size() and laws[i] == want[i]
		if i == 5:
			hit = hit and zero_cond == 0
		elif i == 6:
			hit = hit and wall
		elif i == 7:
			hit = hit and cross
		seen.append(1 if hit else 0)
	var second := (diffs.size() == 3 and diffs[1] == "" and counts[0] == PackedInt32Array([1, 16])
		and counts[1] == PackedInt32Array([2, 14]))
	var two := diffs.size() == 3 and diffs[2] == "" and counts[2] == PackedInt32Array([2, 32])
	seen.append(1 if second else 0)
	seen.append(1 if two else 0)
	var alike := diffs.size() == 3 and diffs[0] == "" and diffs[1] == "" and diffs[2] == ""
	var ok := alike and seen == PackedInt32Array([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	var msg := ("expected the three runs alike, the product's [clamped_pairs, conductivities_formed] [1, 16], [2, "
		+ "14] and [2, 32], and the witnesses [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]; got differences %s, counts %s, "
		+ "witnesses %s, laws %s") % [str(diffs), str(counts), str(seen), str(laws)]
	return H.result("heat_clamped_pairs_are_the_reference_pairs", ok, msg)


static func _clamped_then_through(hp: HeatPass) -> Array:
	## The scene of heat_clamped_cell_let_through_is_the_reference: 4 by 4
	## (one chunk), an iron wall at (0, 1) at ambient (E_IRON_293), air ONE
	## at (1, 1) at ambient (E_AIR_293) and air ONE at (2, 1) at E_AIR_373,
	## every other cell empty (thermal mass 0). One run of hp on a new
	## sleeper with every chunk active and heat-active. Returns [the world,
	## the sleeper, [clamped_pairs, conductivities_formed] behind the run].
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	_wall(w, w.idx(0, 1), H.IRON, E_IRON_293)
	_lay(w, Vector2i(1, 1), H.AIR, ONE, CellWorld.OWNER_GAS, E_AIR_293)
	_lay(w, Vector2i(2, 1), H.AIR, ONE, CellWorld.OWNER_GAS, E_AIR_373)
	var s := H.all_active(w)
	hp.run(w, p, NONE, NONE, s)
	return [w, s, PackedInt32Array([hp.clamped_pairs, hp.conductivities_formed])]


static func _test_heat_clamped_cell_let_through_is_the_reference() -> Dictionary:
	## Form F10 (pass-speed design 2026-12-28, 16.6) on the path its other
	## scenes do not lay (the task review of Task 5, Minor 2; the round's
	## coverage audit, Task 9): a cell that stands in a pair the clamp's
	## test puts out and then, later in the same substep, in a pair it lets
	## through. The pair put out forms no conductivity and sets no
	## conductivity stamp, so the later pair forms the cell's conductivity
	## itself. A new HeatPass and a new ReferenceHeatPass, each on its own
	## copy of _clamped_then_through's scene, one run of one cycle. The
	## walk takes the chunk's cells row by row, x ascending, and lists each
	## cell's right pair, then its down pair (one chunk: no pair crosses in
	## from a chunk the pass does not visit); a pair with an empty cell is
	## out at the thermal-mass test and counted nowhere, which settles row
	## 0 and every pair below row 1.
	## At (0, 1) its right pair (0, 1)-(1, 1) comes first. The wall's
	## thermal mass is (8_252_293 * 115_343) >> 20 = 907_749, its
	## temperature (4_155_788 << 22) / 907_749 = 19_202_046; the air's is
	## (1378 << 22) / 301 = 19_201_830; the difference is 216. The clamp is
	## 907_749 * 301 / (4 * 908_050) = 273_232_449 / 3_632_200 = 75, and
	## (75 * 216) >> 22 = 16_200 >> 22 = 0: put out, clamped_pairs 1, no
	## conductivity formed.
	## At (1, 1) its right pair (1, 1)-(2, 1). (2, 1) is at
	## (1754 << 22) / 301 = 24_441_226, the difference 5_239_396, the clamp
	## 301 * 301 / (4 * 602) = 90_601 / 2408 = 37, and
	## (37 * 5_239_396) >> 22 = 193_857_652 >> 22 = 46: let through. The
	## conductivity of (2, 1), then of (1, 1), each
	## ((ONE * 20_971) >> 20) * ONE / ONE = 20_971 for air ONE, is formed:
	## conductivities_formed 2; k = 20_971 / 10 = 2097 is above the clamp,
	## so q = 46. (2, 1)'s own pairs hold an empty cell.
	## Behind the run: the wall 4_155_788, (1, 1) 1378 + 46 = 1424, and
	## (2, 1) 1754 - 46 = 1708; the product's [clamped_pairs,
	## conductivities_formed] [1, 2], the reference's [0, 0] (its walk
	## counts neither); the two worlds and sleepers alike
	## (PassSpeedHelpers.worlds_differ: energies, the hash and the flags).
	## The passes are new because a pass that formed the cell's
	## conductivity in an earlier substep holds the same value while the
	## cell's slots stand: only a new scratch, whose conductivities are 0,
	## or a changed cell shows a stamp set where none was formed.
	## Break: a pair put out setting both its cells' conductivity stamps
	## without forming their conductivities: at (1, 1)-(2, 1) the stamp of
	## (1, 1) stands, its conductivity is the new scratch's 0, so
	## k = min(20_971, 0) / 10 = 0 and nothing moves: (1, 1) 1378 and
	## (2, 1) 1754 in the product against 1424 and 1708 in the reference,
	## and conductivities_formed reads 1.
	var got := _clamped_then_through(HeatPass.new())
	var ref := _clamped_then_through(ReferenceHeatPass.new())
	var wa: CellWorld = got[0]
	var wb: CellWorld = ref[0]
	var diff := P.worlds_differ(wa, wb, got[1], ref[1])
	var energies := PackedInt64Array([wa.energy[wa.idx(0, 1)], wa.energy[wa.idx(1, 1)], wa.energy[wa.idx(2, 1)]])
	var ref_energies := PackedInt64Array([wb.energy[wb.idx(0, 1)], wb.energy[wb.idx(1, 1)],
		wb.energy[wb.idx(2, 1)]])
	var counts: PackedInt32Array = got[2]
	var ref_counts: PackedInt32Array = ref[2]
	var want := PackedInt64Array([4_155_788, 1424, 1708])
	var ok := (diff == "" and energies == want and ref_energies == want and counts == PackedInt32Array([1, 2])
		and ref_counts == PackedInt32Array([0, 0]))
	var msg := ("expected the worlds alike, the wall, (1, 1) and (2, 1) at [4155788, 1424, 1708] in both, the "
		+ "product's [clamped_pairs, conductivities_formed] [1, 2] and the reference's [0, 0]; got %s, %s and %s, "
		+ "counts %s and %s") % ["alike" if diff == "" else diff, str(energies), str(ref_energies), str(counts),
			str(ref_counts)]
	return H.result("heat_clamped_cell_let_through_is_the_reference", ok, msg)
