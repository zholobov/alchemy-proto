class_name TestHeatPassF
extends RefCounted
## Unit tests for conduction, sources and boundary (spec 7.2, 7.3).

const H := preload("res://tests/unit/cell_test_helpers_f.gd")
const NONE: PackedInt32Array = []


static func run_tests() -> Array:
	return [
		_test_conduction_conserves_energy(),
		_test_never_overshoots_light_cell(),
		_test_clamp_quarter_of_equalising_energy(),
		_test_burner_adds_power(),
		_test_boundary_relaxes_to_ambient(),
		_test_void_neighbour_stays_finite(),
		_test_heat_activity_flags(),
		_test_substeps_spread_faster(),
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
	]


static func _f(v: float) -> String:
	## Float for a result message: six decimals, trailing zeros trimmed
	## (GDScript's % operator has no %g).
	return String.num(v, 6)


static func _flags(s: ChunkSleep) -> String:
	## The heat_active flags as "[0, 1, ...]", for a result message.
	var parts := PackedStringArray()
	for c in range(s.chunk_count):
		parts.append(str(s.heat_active[c]))
	return "[" + ", ".join(parts) + "]"


static func _two_cells(sub: int, ta: float, tb: float) -> Array:
	var w := CellWorldF.new(4, 4)
	var a := w.idx(1, 1)
	var b := w.idx(2, 1)
	w.add_portion(a, sub, 1.0, CellWorldF.OWNER_POWDER)
	w.add_portion(b, sub, 1.0, CellWorldF.OWNER_POWDER)
	w.temperature[a] = ta
	w.temperature[b] = tb
	return [w, a, b]


static func _test_conduction_conserves_energy() -> Dictionary:
	## sand 100/20 -> 95.2/24.8, energy unchanged
	var p := H.make_props()
	var setup := _two_cells(H.SAND, 100.0, 20.0)
	var w: CellWorldF = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	var e0 := H.total_energy(w, p)
	HeatPassF.new().run(w, p, NONE, NONE, H.all_active(w), CellWorldF.TICK_DT)
	var ok := (H.near(w.temperature[a], 95.2, 0.01) and H.near(w.temperature[b], 24.8, 0.01)
		and H.near(H.total_energy(w, p), e0, 1e-5 * e0))
	var msg := ("expected sand 95.2 / 24.8 within 0.01, total energy %s within %s; "
		+ "got %s / %s, total energy %s") % [
			_f(e0), _f(1e-5 * e0), _f(w.temperature[a]), _f(w.temperature[b]),
			_f(H.total_energy(w, p))]
	return H.result("heat_conserves_energy", ok, msg)


static func _test_never_overshoots_light_cell() -> Dictionary:
	## near-massless air warms a lot but never past the sand
	var p := H.make_props()
	var w := CellWorldF.new(4, 4)
	var a := w.idx(1, 1)
	var b := w.idx(2, 1)
	w.add_portion(a, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	w.add_portion(b, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	w.temperature[a] = 1000.0
	var e0 := H.total_energy(w, p)
	HeatPassF.new().run(w, p, NONE, NONE, H.all_active(w), CellWorldF.TICK_DT)
	var ok := (w.temperature[b] < w.temperature[a] and w.temperature[b] > 20.0
		and H.near(w.temperature[b], 264.8, 0.5) and H.near(H.total_energy(w, p), e0, 1e-5 * e0))
	var msg := ("expected air 264.8 within 0.5, above 20 and below the sand, total energy %s "
		+ "within %s; got air %s, sand %s, total energy %s") % [
			_f(e0), _f(1e-5 * e0), _f(w.temperature[b]), _f(w.temperature[a]),
			_f(H.total_energy(w, p))]
	return H.result("heat_no_overshoot", ok, msg)


static func _test_clamp_quarter_of_equalising_energy() -> Dictionary:
	## iron pair closes a quarter of the gap per tick
	var p := H.make_props()
	var setup := _two_cells(H.IRON, 100.0, 0.0)
	var w: CellWorldF = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	HeatPassF.new().run(w, p, NONE, NONE, H.all_active(w), CellWorldF.TICK_DT)
	var ok := H.near(w.temperature[a], 87.5, 0.01) and H.near(w.temperature[b], 12.5, 0.01)
	var msg := "expected iron 87.5 / 12.5 within 0.01; got %s / %s" % [
		_f(w.temperature[a]), _f(w.temperature[b])]
	return H.result("heat_clamp", ok, msg)


static func _test_burner_adds_power() -> Dictionary:
	## burner adds power × dt of energy only while on
	var p := H.make_props()
	var w := CellWorldF.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.IRON, 1.0, CellWorldF.OWNER_POWDER)
	var hp := HeatPassF.new()
	hp.burner_on = true
	hp.run(w, p, PackedInt32Array([c]), NONE, H.all_active(w), CellWorldF.TICK_DT)
	var on_ok := H.near(w.temperature[c], 20.0 + 5.776, 0.01)
	var t_on := w.temperature[c]
	hp.burner_on = false
	hp.run(w, p, PackedInt32Array([c]), NONE, H.all_active(w), CellWorldF.TICK_DT)
	var off_ok := H.near(w.temperature[c], 20.0 + 5.776, 0.01)
	var msg := ("expected iron 25.776 within 0.01 after one tick with the burner on and the same "
		+ "after one tick off; got %s on, %s off") % [_f(t_on), _f(w.temperature[c])]
	return H.result("heat_burner", on_ok and off_ok, msg)


static func _test_boundary_relaxes_to_ambient() -> Dictionary:
	## boundary cell moves a tenth of the way to ambient per tick
	var p := H.make_props()
	var w := CellWorldF.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.IRON, 1.0, CellWorldF.OWNER_POWDER)
	w.temperature[c] = 100.0
	HeatPassF.new().run(w, p, NONE, PackedInt32Array([c]), H.all_active(w), CellWorldF.TICK_DT)
	var ok := H.near(w.temperature[c], 92.0, 0.01)
	var msg := "expected boundary iron 92 within 0.01; got %s" % [_f(w.temperature[c])]
	return H.result("heat_boundary", ok, msg)


static func _test_void_neighbour_stays_finite() -> Dictionary:
	## a cell with nothing in it conducts nothing
	var p := H.make_props()
	var w := CellWorldF.new(4, 4)
	var a := w.idx(1, 1)
	w.add_portion(a, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	w.temperature[a] = 1000.0
	HeatPassF.new().run(w, p, NONE, NONE, H.all_active(w), CellWorldF.TICK_DT)
	var b := w.idx(2, 1)
	var ok := is_finite(w.temperature[b]) and is_equal_approx(w.temperature[b], 20.0)
	ok = ok and is_equal_approx(w.temperature[a], 1000.0)
	var msg := "expected empty neighbour 20 and sand 1000 unchanged; got neighbour %s, sand %s" % [
		_f(w.temperature[b]), _f(w.temperature[a])]
	return H.result("heat_void_neighbour", ok, msg)


static func _test_heat_activity_flags() -> Dictionary:
	## chunks sleep below HEAT_EPS and stay awake above it
	var p := H.make_props()
	var setup := _two_cells(H.SAND, 50.2, 50.0)
	var w: CellWorldF = setup[0]
	var s := H.all_active(w)
	HeatPassF.new().run(w, p, NONE, NONE, s, CellWorldF.TICK_DT)
	var asleep := true
	for c in range(s.chunk_count):
		asleep = asleep and s.heat_active[c] == 0
	var setup2 := _two_cells(H.SAND, 100.0, 20.0)
	var w2: CellWorldF = setup2[0]
	var s2 := H.all_active(w2)
	HeatPassF.new().run(w2, p, NONE, NONE, s2, CellWorldF.TICK_DT)
	var awake := s2.heat_active[0] == 1
	var msg := ("expected heat_active all 0 after sand 50.2/50.0 and [1] after sand 100/20; "
		+ "got %s and %s") % [_flags(s), _flags(s2)]
	return H.result("heat_activity", asleep and awake, msg)


static func _test_substeps_spread_faster() -> Dictionary:
	## four substeps close more of the gap than one
	var p := H.make_props()
	var setup := _two_cells(H.IRON, 100.0, 0.0)
	var w: CellWorldF = setup[0]
	var b: int = setup[2]
	var hp := HeatPassF.new()
	hp.substeps = 4
	hp.run(w, p, NONE, NONE, H.all_active(w), CellWorldF.TICK_DT)
	var ok := w.temperature[b] > 12.5 and w.temperature[b] < 50.0
	var msg := "expected cold iron above 12.5 and below 50 after four substeps (34.18); got %s" % [
		_f(w.temperature[b])]
	return H.result("heat_substeps", ok, msg)


static func _asleep(w: CellWorldF) -> ChunkSleep:
	## A tracker with active and changed clear (two quiet ticks) and heat_active
	## still set, for tests that set the flags by hand.
	var s := ChunkSleep.new(w.width, w.height)
	s.begin_tick()
	s.begin_tick()
	return s


static func _cross_case(left: int, right: int) -> PackedFloat32Array:
	## 16x8 world, two chunks side by side, an iron pair at (7,3)/(8,3) at 100/0
	## across the border; heat_active set per chunk, active clear; one tick.
	var p := H.make_props()
	var w := CellWorldF.new(16, 8)
	var a := w.idx(7, 3)
	var b := w.idx(8, 3)
	w.add_portion(a, H.IRON, 1.0, CellWorldF.OWNER_POWDER)
	w.add_portion(b, H.IRON, 1.0, CellWorldF.OWNER_POWDER)
	w.temperature[a] = 100.0
	w.temperature[b] = 0.0
	var s := _asleep(w)
	s.heat_active[0] = left
	s.heat_active[1] = right
	HeatPassF.new().run(w, p, NONE, NONE, s, CellWorldF.TICK_DT)
	return PackedFloat32Array([w.temperature[a], w.temperature[b]])


static func _test_cross_chunk_once() -> Dictionary:
	## A pair across a sleeping chunk border is exchanged exactly once whichever
	## side sleeps: iron 100/0 with equal masses has cap M/8, so one exchange
	## moves 12.5 each way, 87.5/12.5; a double exchange would give 78.125/21.875
	## (diff 75 then 9.375 more). Both asleep: nothing. Break: remove the
	## left_sleeps branch, or exchange the right pair from the sleeping side too.
	var only_left := _cross_case(1, 0)
	var only_right := _cross_case(0, 1)
	var both := _cross_case(1, 1)
	var neither := _cross_case(0, 0)
	var ok := true
	for r: PackedFloat32Array in [only_left, only_right, both]:
		ok = ok and H.near(r[0], 87.5, 0.01) and H.near(r[1], 12.5, 0.01)
	ok = ok and is_equal_approx(neither[0], 100.0) and is_equal_approx(neither[1], 0.0)
	var msg := ("expected 87.5 / 12.5 with the left chunk awake, the right chunk awake, and both, "
		+ "100 / 0 with neither; got %s / %s, %s / %s, %s / %s, %s / %s") % [
			_f(only_left[0]), _f(only_left[1]), _f(only_right[0]), _f(only_right[1]),
			_f(both[0]), _f(both[1]), _f(neither[0]), _f(neither[1])]
	return H.result("heat_cross_chunk_once", ok, msg)


static func _test_visits_transport_active() -> Dictionary:
	## A chunk that is active from transport (sleep.active set, heat_active clear)
	## is visited: sand 100/20 inside it conducts to 95.2/24.8; with both flags
	## clear it is left at 100/20. Break: make _visits read heat_active only.
	var p := H.make_props()
	var w := CellWorldF.new(16, 8)
	var a := w.idx(2, 3)
	var b := w.idx(3, 3)
	w.add_portion(a, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	w.add_portion(b, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	w.temperature[a] = 100.0
	w.temperature[b] = 20.0
	var s := _asleep(w)
	s.heat_active.fill(0)
	s.active[0] = 1
	HeatPassF.new().run(w, p, NONE, NONE, s, CellWorldF.TICK_DT)
	var visited := H.near(w.temperature[a], 95.2, 0.01) and H.near(w.temperature[b], 24.8, 0.01)
	var w2 := CellWorldF.new(16, 8)
	w2.add_portion(a, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	w2.add_portion(b, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	w2.temperature[a] = 100.0
	w2.temperature[b] = 20.0
	var s2 := _asleep(w2)
	s2.heat_active.fill(0)
	HeatPassF.new().run(w2, p, NONE, NONE, s2, CellWorldF.TICK_DT)
	var skipped := is_equal_approx(w2.temperature[a], 100.0) and is_equal_approx(w2.temperature[b], 20.0)
	var msg := ("expected 95.2 / 24.8 in a transport-active chunk and 100 / 20 in a chunk with both "
		+ "flags clear; got %s / %s and %s / %s") % [
			_f(w.temperature[a]), _f(w.temperature[b]), _f(w2.temperature[a]), _f(w2.temperature[b])]
	return H.result("heat_visits_transport_active", visited and skipped, msg)


static func _test_nonconducting_pair_sleeps() -> Dictionary:
	## Sand at 100 beside an empty cell (conductivity 0) differs by 80, far above
	## HEAT_EPS, yet the pair cannot conduct, so it does not keep the chunk
	## heat-active. Break: set next_active before the k <= 0 return.
	var p := H.make_props()
	var w := CellWorldF.new(4, 4)
	var a := w.idx(1, 1)
	w.add_portion(a, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	w.temperature[a] = 100.0
	var s := H.all_active(w)
	HeatPassF.new().run(w, p, NONE, NONE, s, CellWorldF.TICK_DT)
	var ok := s.heat_active[0] == 0 and is_equal_approx(w.temperature[a], 100.0)
	var msg := "expected heat_active [0] and sand still 100 beside a void; got %s and %s" % [
		_flags(s), _f(w.temperature[a])]
	return H.result("heat_nonconducting_pair_sleeps", ok, msg)


static func _test_burner_keeps_chunk_awake() -> Dictionary:
	## A burner cell is a source: its chunk stays heat-active while the burner is
	## on, and sleeps once it is off (nothing conducts around a lone iron cell).
	## Break: drop the next_active write in the burner loop.
	var p := H.make_props()
	var w := CellWorldF.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.IRON, 1.0, CellWorldF.OWNER_POWDER)
	var s := H.all_active(w)
	var hp := HeatPassF.new()
	hp.burner_on = true
	hp.run(w, p, PackedInt32Array([c]), NONE, s, CellWorldF.TICK_DT)
	var on_flags := _flags(s)
	var on_ok := s.heat_active[0] == 1
	hp.burner_on = false
	hp.run(w, p, PackedInt32Array([c]), NONE, s, CellWorldF.TICK_DT)
	var off_ok := s.heat_active[0] == 0
	var msg := "expected heat_active [1] with the burner on and [0] after a tick with it off; got %s and %s" % [
		on_flags, _flags(s)]
	return H.result("heat_burner_keeps_chunk_awake", on_ok and off_ok, msg)


static func _burner_run(extra_boundary: bool) -> float:
	## 40 heat ticks on the bare 96x72 vessel with the burner on, using the
	## vessel's lists; optionally the bottom burner cell (48,71) is forced into
	## the boundary list. Returns that cell's temperature.
	var p := H.make_props()
	var w := CellWorldF.new()
	var v := Vessel.build(w, H.IRON)
	var c := w.idx(48, 71)
	var boundary := v.boundary_cells.duplicate()
	if extra_boundary:
		boundary.append(c)
	var s := ChunkSleep.new(w.width, w.height)
	var hp := HeatPassF.new()
	hp.burner_on = true
	for _i in range(40):
		s.begin_tick()
		hp.run(w, p, v.burner_cells, boundary, s, CellWorldF.TICK_DT)
	return w.temperature[c]


static func _test_burner_not_relaxed() -> Dictionary:
	## With the vessel's own lists the bottom burner cell (48,71) is a source and
	## not a sink: it gains 50 * 0.1 / (7.87 * 0.11) = 5.78 per tick and only
	## leaks into its two relaxed edge-wall neighbours, so after 40 ticks it is
	## past 72 degrees and hotter than the same run with the cell forced into the
	## boundary list. Break: append burner cells to edge_wall_cells in Vessel.build.
	var w := CellWorldF.new()
	var v := Vessel.build(w, H.IRON)
	var is_burner := v.burner_cells.has(w.idx(48, 71))
	var t_source := _burner_run(false)
	var t_sink := _burner_run(true)
	var ok := is_burner and t_source > 72.0 and t_source > t_sink
	var msg := ("expected (48,71) to be a burner cell, above 72 after 40 ticks and above the forced-sink "
		+ "run; got burner %s, %s as a source, %s as a sink") % [str(is_burner), _f(t_source), _f(t_sink)]
	return H.result("heat_burner_not_relaxed", ok, msg)


static func _test_marks_changed() -> Dictionary:
	## A temperature change above TEMP_MARK_EPS (1e-4) marks the cell's chunk
	## changed: sand 100/20 moves 4.8 and marks; sand 20.00005/20 moves 3e-6
	## (Q = 0.03 * 5e-5, over M 0.5) and does not. Break: mark every touched cell.
	var p := H.make_props()
	var setup := _two_cells(H.SAND, 100.0, 20.0)
	var w: CellWorldF = setup[0]
	var s := ChunkSleep.new(w.width, w.height)
	s.begin_tick()
	HeatPassF.new().run(w, p, NONE, NONE, s, CellWorldF.TICK_DT)
	var marked := s.changed[0] == 1
	var setup2 := _two_cells(H.SAND, 20.00005, 20.0)
	var w2: CellWorldF = setup2[0]
	var a2: int = setup2[1]
	var s2 := ChunkSleep.new(w2.width, w2.height)
	s2.begin_tick()
	HeatPassF.new().run(w2, p, NONE, NONE, s2, CellWorldF.TICK_DT)
	var unmarked := s2.changed[0] == 0
	var eps_ok := is_equal_approx(HeatPassF.TEMP_MARK_EPS, 1e-4)
	var msg := ("expected changed [1] after sand 100/20 and [0] after sand 20.00005/20 (hot cell %s), "
		+ "TEMP_MARK_EPS 1e-4; got changed %d and %d, hot cell %s, TEMP_MARK_EPS %s") % [
			_f(20.00005 - 3e-6), s.changed[0], s2.changed[0], String.num(w2.temperature[a2], 7),
			String.num_scientific(HeatPassF.TEMP_MARK_EPS)]
	return H.result("heat_marks_changed", marked and unmarked and eps_ok, msg)


static func _test_wall_conducts() -> Dictionary:
	## A wall takes part in the heat pass with its material at amount 1 and the
	## pair conductivity is min(k): iron wall (M 7.87 * 0.11 = 0.8657, k 80) at 100
	## beside sand (M 0.5, k 0.3) at 20: k = 0.3, k dt = 0.03 below the cap
	## 0.8657 * 0.5 / (4 * 1.3657) = 0.0792, Q = 0.03 * 80 = 2.4: wall 100 - 2.4 /
	## 0.8657 = 97.228, sand 20 + 2.4 / 0.5 = 24.8 (max(k) would give sand 32.68).
	## Break: use maxf in _exchange, or skip walls in thermal_mass_raw.
	var p := H.make_props()
	var w := CellWorldF.new(4, 4)
	var wall := w.idx(1, 1)
	var sand := w.idx(2, 1)
	w.mask[wall] = CellWorldF.MASK_WALL
	w.wall_substance[wall] = H.IRON
	w.temperature[wall] = 100.0
	w.add_portion(sand, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	var e0 := H.total_energy(w, p)
	HeatPassF.new().run(w, p, NONE, NONE, H.all_active(w), CellWorldF.TICK_DT)
	var ok := (H.near(w.temperature[wall], 97.228, 0.01) and H.near(w.temperature[sand], 24.8, 0.01)
		and H.near(H.total_energy(w, p), e0, 1e-5 * e0))
	var msg := "expected wall 97.228 / sand 24.8 within 0.01, energy %s within %s; got %s / %s, energy %s" % [
		_f(e0), _f(1e-5 * e0), _f(w.temperature[wall]), _f(w.temperature[sand]), _f(H.total_energy(w, p))]
	return H.result("heat_wall_conducts", ok, msg)


static func _test_four_neighbours_no_overshoot() -> Dictionary:
	## Air (M 0.000288) at 20 with sand (M 0.5) at 1000 on all four sides: each
	## pair caps at 0.000288 * 0.5 / (4 * 0.500288) = 7.196e-5 (below k dt 0.002),
	## so the air gains 0.24986 of the remaining gap per pair, in the visiting
	## order N, W, E, S: 264.86, 448.54, 586.32, 689.68, always below every
	## neighbour (each sand cell loses under 0.15). Break: use M_c M_n / (M_c +
	## M_n) without the 4.
	var p := H.make_props()
	var w := CellWorldF.new(3, 3)
	var c := w.idx(1, 1)
	w.add_portion(c, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	var sides: Array[int] = [w.idx(1, 0), w.idx(0, 1), w.idx(2, 1), w.idx(1, 2)]
	for cell in sides:
		w.add_portion(cell, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
		w.temperature[cell] = 1000.0
	var e0 := H.total_energy(w, p)
	HeatPassF.new().run(w, p, NONE, NONE, H.all_active(w), CellWorldF.TICK_DT)
	var coldest := 1000.0
	var temps := PackedStringArray()
	for cell in sides:
		coldest = minf(coldest, w.temperature[cell])
		temps.append(_f(w.temperature[cell]))
	var ok := (H.near(w.temperature[c], 689.68, 0.5) and w.temperature[c] < coldest
		and H.near(H.total_energy(w, p), e0, 1e-5 * e0))
	var msg := ("expected air 689.68 within 0.5, below the coldest neighbour, energy %s within %s; "
		+ "got air %s, neighbours %s, energy %s") % [
			_f(e0), _f(1e-5 * e0), _f(w.temperature[c]), ", ".join(temps), _f(H.total_energy(w, p))]
	return H.result("heat_four_neighbours_no_overshoot", ok, msg)


static func _test_burner_dial() -> Dictionary:
	## burner_power is a dial: 25 per second gives half the default rise, 25 * 0.1
	## / 0.8657 = 2.888 on an iron cell, and 100 then adds 11.551 more.
	## Break: read the constant 50 instead of burner_power.
	var p := H.make_props()
	var w := CellWorldF.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.IRON, 1.0, CellWorldF.OWNER_POWDER)
	var hp := HeatPassF.new()
	hp.burner_on = true
	hp.burner_power = 25.0
	hp.run(w, p, PackedInt32Array([c]), NONE, H.all_active(w), CellWorldF.TICK_DT)
	var t_half := w.temperature[c]
	hp.burner_power = 100.0
	hp.run(w, p, PackedInt32Array([c]), NONE, H.all_active(w), CellWorldF.TICK_DT)
	var ok := H.near(t_half, 22.888, 0.01) and H.near(w.temperature[c], 22.888 + 11.551, 0.01)
	var msg := "expected 22.888 after a tick at power 25 and 34.439 after a tick at 100 (within 0.01); got %s then %s" % [
		_f(t_half), _f(w.temperature[c])]
	return H.result("heat_burner_dial", ok, msg)


static func _test_boundary_rate_clamps() -> Dictionary:
	## The boundary relaxes by min(1, BOUNDARY_RATE dt): a 0.5 s tick closes half
	## the gap (100 to 60) and a 2 s tick lands exactly on ambient, never past it.
	## Break: drop the minf.
	var p := H.make_props()
	var w := CellWorldF.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.IRON, 1.0, CellWorldF.OWNER_POWDER)
	w.temperature[c] = 100.0
	HeatPassF.new().run(w, p, NONE, PackedInt32Array([c]), H.all_active(w), 0.5)
	var t_half := w.temperature[c]
	w.temperature[c] = 100.0
	HeatPassF.new().run(w, p, NONE, PackedInt32Array([c]), H.all_active(w), 2.0)
	var ok := H.near(t_half, 60.0, 0.01) and H.near(w.temperature[c], 20.0, 1e-3)
	var msg := "expected 60 after a 0.5 s boundary tick and 20 after a 2 s one; got %s and %s" % [
		_f(t_half), _f(w.temperature[c])]
	return H.result("heat_boundary_rate_clamps", ok, msg)


static func _test_eps_threshold() -> Dictionary:
	## HEAT_EPS is 0.5: a sand pair 0.6 apart keeps its chunk heat-active, one
	## 0.4 apart lets it sleep. Break: change HEAT_EPS or use >=.
	var p := H.make_props()
	var setup := _two_cells(H.SAND, 20.6, 20.0)
	var w: CellWorldF = setup[0]
	var s := H.all_active(w)
	HeatPassF.new().run(w, p, NONE, NONE, s, CellWorldF.TICK_DT)
	var awake := s.heat_active[0] == 1
	var setup2 := _two_cells(H.SAND, 20.4, 20.0)
	var w2: CellWorldF = setup2[0]
	var s2 := H.all_active(w2)
	HeatPassF.new().run(w2, p, NONE, NONE, s2, CellWorldF.TICK_DT)
	var asleep := s2.heat_active[0] == 0
	var ok := awake and asleep and is_equal_approx(HeatPassF.HEAT_EPS, 0.5)
	var msg := "expected heat_active [1] for a 0.6 gap, [0] for 0.4, HEAT_EPS 0.5; got %s, %s, %s" % [
		_flags(s), _flags(s2), _f(HeatPassF.HEAT_EPS)]
	return H.result("heat_eps_threshold", ok, msg)
