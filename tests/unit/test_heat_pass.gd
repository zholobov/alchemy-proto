class_name TestHeatPass
extends RefCounted
## Unit tests for conduction, sources and boundary (spec 7.2, 7.3).

const H := preload("res://tests/unit/cell_test_helpers.gd")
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
	var w := CellWorld.new(4, 4)
	var a := w.idx(1, 1)
	var b := w.idx(2, 1)
	w.add_portion(a, sub, 1.0, CellWorld.OWNER_POWDER)
	w.add_portion(b, sub, 1.0, CellWorld.OWNER_POWDER)
	w.temperature[a] = ta
	w.temperature[b] = tb
	return [w, a, b]


static func _test_conduction_conserves_energy() -> Dictionary:
	## sand 100/20 -> 95.2/24.8, energy unchanged
	var p := H.make_props()
	var setup := _two_cells(H.SAND, 100.0, 20.0)
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	var e0 := H.total_energy(w, p)
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w), CellWorld.TICK_DT)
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
	var w := CellWorld.new(4, 4)
	var a := w.idx(1, 1)
	var b := w.idx(2, 1)
	w.add_portion(a, H.SAND, 1.0, CellWorld.OWNER_POWDER)
	w.add_portion(b, H.AIR, 1.0, CellWorld.OWNER_GAS)
	w.temperature[a] = 1000.0
	var e0 := H.total_energy(w, p)
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w), CellWorld.TICK_DT)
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
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w), CellWorld.TICK_DT)
	var ok := H.near(w.temperature[a], 87.5, 0.01) and H.near(w.temperature[b], 12.5, 0.01)
	var msg := "expected iron 87.5 / 12.5 within 0.01; got %s / %s" % [
		_f(w.temperature[a]), _f(w.temperature[b])]
	return H.result("heat_clamp", ok, msg)


static func _test_burner_adds_power() -> Dictionary:
	## burner adds power × dt of energy only while on
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.IRON, 1.0, CellWorld.OWNER_POWDER)
	var hp := HeatPass.new()
	hp.burner_on = true
	hp.run(w, p, PackedInt32Array([c]), NONE, H.all_active(w), CellWorld.TICK_DT)
	var on_ok := H.near(w.temperature[c], 20.0 + 5.776, 0.01)
	var t_on := w.temperature[c]
	hp.burner_on = false
	hp.run(w, p, PackedInt32Array([c]), NONE, H.all_active(w), CellWorld.TICK_DT)
	var off_ok := H.near(w.temperature[c], 20.0 + 5.776, 0.01)
	var msg := ("expected iron 25.776 within 0.01 after one tick with the burner on and the same "
		+ "after one tick off; got %s on, %s off") % [_f(t_on), _f(w.temperature[c])]
	return H.result("heat_burner", on_ok and off_ok, msg)


static func _test_boundary_relaxes_to_ambient() -> Dictionary:
	## boundary cell moves a tenth of the way to ambient per tick
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.IRON, 1.0, CellWorld.OWNER_POWDER)
	w.temperature[c] = 100.0
	HeatPass.new().run(w, p, NONE, PackedInt32Array([c]), H.all_active(w), CellWorld.TICK_DT)
	var ok := H.near(w.temperature[c], 92.0, 0.01)
	var msg := "expected boundary iron 92 within 0.01; got %s" % [_f(w.temperature[c])]
	return H.result("heat_boundary", ok, msg)


static func _test_void_neighbour_stays_finite() -> Dictionary:
	## a cell with nothing in it conducts nothing
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var a := w.idx(1, 1)
	w.add_portion(a, H.SAND, 1.0, CellWorld.OWNER_POWDER)
	w.temperature[a] = 1000.0
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w), CellWorld.TICK_DT)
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
	var w: CellWorld = setup[0]
	var s := H.all_active(w)
	HeatPass.new().run(w, p, NONE, NONE, s, CellWorld.TICK_DT)
	var asleep := true
	for c in range(s.chunk_count):
		asleep = asleep and s.heat_active[c] == 0
	var setup2 := _two_cells(H.SAND, 100.0, 20.0)
	var w2: CellWorld = setup2[0]
	var s2 := H.all_active(w2)
	HeatPass.new().run(w2, p, NONE, NONE, s2, CellWorld.TICK_DT)
	var awake := s2.heat_active[0] == 1
	var msg := ("expected heat_active all 0 after sand 50.2/50.0 and [1] after sand 100/20; "
		+ "got %s and %s") % [_flags(s), _flags(s2)]
	return H.result("heat_activity", asleep and awake, msg)


static func _test_substeps_spread_faster() -> Dictionary:
	## four substeps close more of the gap than one
	var p := H.make_props()
	var setup := _two_cells(H.IRON, 100.0, 0.0)
	var w: CellWorld = setup[0]
	var b: int = setup[2]
	var hp := HeatPass.new()
	hp.substeps = 4
	hp.run(w, p, NONE, NONE, H.all_active(w), CellWorld.TICK_DT)
	var ok := w.temperature[b] > 12.5 and w.temperature[b] < 50.0
	var msg := "expected cold iron above 12.5 and below 50 after four substeps (34.18); got %s" % [
		_f(w.temperature[b])]
	return H.result("heat_substeps", ok, msg)
