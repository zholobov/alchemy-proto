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
