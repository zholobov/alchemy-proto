class_name TestCellTick
extends RefCounted
## Unit tests for the tick order, timings and determinism (spec 6.7, 10.2).

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_runs_and_reports(),
		_test_deterministic_for_a_seed(),
		_test_reports_spawn_requests(),
	]


static func _f(v: float) -> String:
	## Float for a result message: six decimals, trailing zeros trimmed
	## (GDScript's % operator has no %g).
	return String.num(v, 6)


static func _first_diff_int(a: PackedInt32Array, b: PackedInt32Array) -> String:
	## "equal", or the sizes or the first index where two int arrays differ.
	if a.size() != b.size():
		return "sizes %d vs %d" % [a.size(), b.size()]
	for i in range(a.size()):
		if a[i] != b[i]:
			return "differs at %d (%d vs %d)" % [i, a[i], b[i]]
	return "equal"


static func _first_diff_float(a: PackedFloat32Array, b: PackedFloat32Array) -> String:
	## "equal", or the sizes or the first index where two float arrays differ.
	if a.size() != b.size():
		return "sizes %d vs %d" % [a.size(), b.size()]
	for i in range(a.size()):
		if a[i] != b[i]:
			return "differs at %d (%s vs %s)" % [i, _f(a[i]), _f(b[i])]
	return "equal"


static func _scene(seed_value: int) -> CellTick:
	## A 16x16 iron vessel full of air, a row of sand over a row of ash, one hot
	## steam portion, the burner on and the given run seed.
	var w := CellWorld.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorld.MASK_WALL:
			w.add_portion(cell, H.AIR, 1.0, CellWorld.OWNER_GAS)
	for x in range(5, 11):
		w.add_portion(w.idx(x, 3), H.SAND, 1.0, CellWorld.OWNER_POWDER)
		w.add_portion(w.idx(x, 4), H.ASH, 1.0, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(8, 9), H.STEAM, 1.0, CellWorld.OWNER_GAS)
	w.temperature[w.idx(8, 9)] = 100.0
	var t := CellTick.new(w, p, v)
	t.run_seed = seed_value
	t.heat.burner_on = true
	return t


static func _test_runs_and_reports() -> Dictionary:
	## one tick moves sand and reports timings
	var t := _scene(1)
	t.run_tick()
	var ok := t.tick_index == 1 and t.timings_ms.has("total") and t.timings_ms.has("powder")
	ok = ok and float(t.timings_ms["total"]) >= 0.0
	ok = ok and t.world.find_portion(t.world.idx(8, 3), H.SAND, CellWorld.OWNER_POWDER) == -1
	var msg := ("expected tick_index 1, timing keys total and powder, total at least 0 ms and no sand "
		+ "portion left at (8,3) after one tick; got tick_index %d, timings %s, sand slot at (8,3) %d") % [
			t.tick_index, str(t.timings_ms),
			t.world.find_portion(t.world.idx(8, 3), H.SAND, CellWorld.OWNER_POWDER)]
	return H.result("tick_runs", ok, msg)


static func _test_deterministic_for_a_seed() -> Dictionary:
	## same seed and inputs give identical arrays after 100 ticks
	var a := _scene(5)
	var b := _scene(5)
	for _i in range(100):
		a.run_tick()
		b.run_tick()
	var ok := (a.world.substance == b.world.substance and a.world.amount == b.world.amount
		and a.world.temperature == b.world.temperature and a.world.count == b.world.count)
	var msg := ("expected identical substance, amount, temperature and count arrays after 100 ticks "
		+ "with seed 5; got tick_index %d / %d, substance %s, amount %s, temperature %s, count %s") % [
			a.tick_index, b.tick_index,
			_first_diff_int(a.world.substance, b.world.substance),
			_first_diff_float(a.world.amount, b.world.amount),
			_first_diff_float(a.world.temperature, b.world.temperature),
			_first_diff_int(a.world.count, b.world.count)]
	return H.result("tick_deterministic", ok, msg)


static func _test_reports_spawn_requests() -> Dictionary:
	## sand reaching water produces a spawn request message
	var t := _scene(2)
	t.world.add_portion(t.world.idx(8, 6), H.WATER, 1.0, CellWorld.OWNER_LIQUID)
	t.run_tick()
	var ok := false
	for m in t.messages:
		if m.contains("spawn request"):
			ok = true
	var msg := ("expected a message containing \"spawn request\" from the tick in which the sand reaches "
		+ "the water; got messages %s (%d spawn request(s) in the world after that tick)") % [
			str(t.messages), t.world.spawn_requests.size()]
	return H.result("tick_messages", ok, msg)
