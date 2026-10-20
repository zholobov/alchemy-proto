class_name TestCellProps
extends RefCounted
## Unit tests for CellProps.

const H := preload("res://tests/unit/cell_test_helpers_f.gd")


static func run_tests() -> Array:
	return [
		_test_ids_and_lookup(),
		_test_from_substances_keeps_registry_ids(),
		_test_null_entry_and_no_air(),
		_test_permeability(),
		_test_quanta_arrays(),
		_test_from_substances_quanta(),
	]


static func _phase_name(p_phase: int) -> String:
	return str(SubstanceDef.Phase.keys()[p_phase])


static func _test_ids_and_lookup() -> Dictionary:
	## Ids are sequential from 1; lookups by name.
	var p := H.make_props()
	var ok := (p.size() == 8 and p.id_of("Sand") == H.SAND and p.id_of("Nothing") == 0
		and p.air_id == H.AIR and is_equal_approx(p.density[H.SAND], 2.5)
		and is_equal_approx(p.heat_capacity[H.IRON], 0.11)
		and p.phase[H.STEAM] == SubstanceDef.Phase.GAS
		and is_equal_approx(p.support_strength[H.WATER], 1.0))
	var msg := ("expected size 8, Sand %d, Nothing 0, air_id %d, sand density 2.5, iron c 0.11, "
		+ "steam phase GAS, water support 1; got size %d, Sand %d, Nothing %d, air_id %d") % [
			H.SAND, H.AIR, p.size(), p.id_of("Sand"), p.id_of("Nothing"), p.air_id]
	if p.size() > H.IRON:
		msg += ", sand density %s, iron c %s, steam phase %s, water support %s" % [
			p.density[H.SAND], p.heat_capacity[H.IRON], _phase_name(p.phase[H.STEAM]),
			p.support_strength[H.WATER]]
	return H.result("props_ids_and_lookup", ok, msg)


static func _test_from_substances_keeps_registry_ids() -> Dictionary:
	## Registry index i becomes props id i.
	var water := load("res://data/substances/water.tres") as SubstanceDef
	var air := load("res://data/substances/air.tres") as SubstanceDef
	var p := CellProps.from_substances([null, water, air])
	var ok := (p.size() == 3 and p.names[1] == "Water" and p.names[2] == "Air" and p.air_id == 2
		and is_equal_approx(p.density[2], 0.0012) and is_equal_approx(p.conductivity[1], 0.6)
		and p.colors[1].is_equal_approx(water.base_color))
	var expected_color := str(water.base_color) if water != null else "null"
	var msg := ("expected size 3, names [1] Water [2] Air, air_id 2, air density 0.0012, "
		+ "water conductivity 0.6, water color %s; got size %d, air_id %d") % [
			expected_color, p.size(), p.air_id]
	if p.size() >= 3:
		msg += ", names [1] %s [2] %s, air density %s, water conductivity %s, water color %s" % [
			p.names[1], p.names[2], p.density[2], p.conductivity[1], p.colors[1]]
	return H.result("props_from_substances", ok, msg)


static func _test_null_entry_and_no_air() -> Dictionary:
	## A null past index 0 becomes an empty substance so later ids stay aligned;
	## without an Air entry air_id is 0; add() defaults support 10 and colour
	## white. Break: skip nulls in from_substances, or start air_id at 1.
	var water := load("res://data/substances/water.tres") as SubstanceDef
	var sand := load("res://data/substances/sand.tres") as SubstanceDef
	var p := CellProps.from_substances([null, water, null, sand])
	var size_before := p.size()
	var ok := size_before == 4 and p.air_id == 0 and p.id_of("Air") == 0
	var aligned := "not checked (size %d)" % size_before
	if size_before == 4:
		ok = (ok and p.names[2] == "" and is_equal_approx(p.density[2], 0.0)
			and p.phase[2] == 0 and is_equal_approx(p.heat_capacity[2], 0.0)
			and is_equal_approx(p.conductivity[2], 0.0) and is_equal_approx(p.support_strength[2], 0.0)
			and p.colors[2] == Color.TRANSPARENT and p.names[3] == "Sand" and p.id_of("Sand") == 3)
		aligned = "names [2] \"%s\" [3] %s, density[2] %s, support[2] %s, colour[2] %s" % [
			p.names[2], p.names[3], p.density[2], p.support_strength[2], p.colors[2]]
	var glass := p.add("Glass", SubstanceDef.Phase.SOLID, 2.0, 0.8, 0.5)
	ok = ok and glass == 4 and p.size() == 5 and is_equal_approx(p.support_strength[glass], 10.0) and p.colors[glass] == Color.WHITE
	var msg := ("expected size 4 with [2] empty (name \"\", density 0, support 0, transparent), [3] Sand, "
		+ "air_id 0, id_of(Air) 0, then Glass added as id 4 with support 10 and white; got size %d, %s, "
		+ "air_id %d, id_of(Air) %d, glass id %d, size %d, support[glass] %s, colour[glass] %s") % [
			size_before, aligned, p.air_id, p.id_of("Air"), glass, p.size(), p.support_strength[glass], p.colors[glass]]
	return H.result("props_null_entry_and_no_air", ok, msg)


static func _test_permeability() -> Dictionary:
	## The permeability column (how freely gas passes through a packed cell:
	## 1 fully, 0 sealed): the empty id 0 is sealed, add() defaults to 1.0 and
	## takes an explicit value last, and from_substances copies the def's value
	## and seals a null entry.
	## Break: drop the parameter's default, or skip the copy in from_substances.
	var p := H.make_props()
	var clay := p.add("Clay", SubstanceDef.Phase.POWDER, 2.0, 0.2, 0.3, 10.0, Color.WHITE, 0.0)
	var ok := clay == 8 and p.permeability.size() == 9
	var column := "column size %d" % p.permeability.size()
	if ok:
		ok = (is_equal_approx(p.permeability[0], 0.0) and is_equal_approx(p.permeability[H.SAND], 1.0)
			and is_equal_approx(p.permeability[clay], 0.0))
		column = "[0] %s, sand %s, Clay %s" % [
			p.permeability[0], p.permeability[H.SAND], p.permeability[clay]]
	var water := load("res://data/substances/water.tres") as SubstanceDef
	var quarter := SubstanceDef.new()
	quarter.permeability_ppm = 250_000
	var built := CellProps.from_substances([null, water, null, quarter]).permeability
	var expected := PackedFloat32Array([0.0, 1.0, 0.0, 0.25])
	ok = ok and built == expected
	var msg := ("expected Clay id 8, column [0] 0, sand 1, Clay 0, "
		+ "from_substances [null, water, null, def 0.25] column %s; "
		+ "got Clay id %d, %s, from_substances column %s") % [expected, clay, column, built]
	return H.result("props_permeability", ok, msg)


static func _test_quanta_arrays() -> Dictionary:
	## add_ppm fills the integer columns at the FRAC scale by FixedMath.from_ppm
	## (floor of ppm * 2^20 / 10^6) and the float columns as ppm / 1e6: air's
	## 1200 ppm density is 1258 quanta, 240_000 ppm heat capacity 251_658,
	## 20_000 ppm conductivity 20_971, support 0, 1_000_000 ppm permeability
	## 1_048_576, the empty id 0 is 0 in every column, and density[1] reads
	## 0.0012 (the legacy float, so is_equal_approx).
	## Break: append the ppm value unconverted, or skip a column.
	var p := CellProps.new()
	var id := p.add_ppm("Air", SubstanceDef.Phase.GAS, 1200, 240_000, 20_000, 0, Color.WHITE, 1_000_000)
	var sizes: Array[int] = [p.density_q.size(), p.heat_capacity_q.size(), p.conductivity_q.size(),
		p.support_strength_q.size(), p.permeability_q.size()]
	var all_two: Array[int] = [2, 2, 2, 2, 2]
	var ok := id == 1 and p.air_id == 1 and p.size() == 2 and sizes == all_two
	var expected: Array[int] = [1258, 251_658, 20_971, 0, 1_048_576]
	var got: Array[int] = []
	var empty: Array[int] = []
	if ok:
		got = [p.density_q[1], p.heat_capacity_q[1], p.conductivity_q[1], p.support_strength_q[1],
			p.permeability_q[1]]
		empty = [p.density_q[0], p.heat_capacity_q[0], p.conductivity_q[0], p.support_strength_q[0],
			p.permeability_q[0]]
		var zeros: Array[int] = [0, 0, 0, 0, 0]
		ok = (got == expected and empty == zeros and is_equal_approx(p.density[1], 0.0012)
			and is_equal_approx(p.heat_capacity[1], 0.24) and is_equal_approx(p.conductivity[1], 0.02)
			and is_equal_approx(p.support_strength[1], 0.0) and is_equal_approx(p.permeability[1], 1.0))
	var msg := ("expected id 1, air_id 1, size 2, quanta columns of size 2 with [1] %s and [0] all 0, "
		+ "legacy floats [1] density 0.0012 c 0.24 k 0.02 support 0 permeability 1; "
		+ "got id %d, air_id %d, size %d, column sizes %s, [1] %s, [0] %s") % [
			expected, id, p.air_id, p.size(), sizes, got, empty]
	if p.size() == 2:
		msg += ", legacy floats density %s c %s k %s support %s permeability %s" % [
			p.density[1], p.heat_capacity[1], p.conductivity[1], p.support_strength[1], p.permeability[1]]
	return H.result("props_quanta_arrays", ok, msg)


static func _test_from_substances_quanta() -> Dictionary:
	## from_substances reads the integer fields through add_ppm, so the registry
	## list gives density_q 1258 and heat_capacity_q 251_658 at air's id (17),
	## support_strength_q 10_485_760 and permeability_q 1_048_576 at sand's, and
	## a null entry stays 0 in every quanta column while water's density is a
	## full 1_048_576. Break: route from_substances through the float add.
	var registry := load("res://src/substance/substance_registry.gd")
	var paths: Array = registry.SUBSTANCE_PATHS
	var defs: Array = [null]
	for path in paths:
		defs.append(load(path) as SubstanceDef)
	var p := CellProps.from_substances(defs)
	var sand := p.id_of("Sand")
	var ok := p.size() == 20 and p.density_q.size() == 20 and p.air_id == 17 and sand == 18
	var expected: Array[int] = [1258, 251_658, 10_485_760, 1_048_576]
	var got: Array[int] = []
	if ok:
		got = [p.density_q[p.air_id], p.heat_capacity_q[p.air_id], p.support_strength_q[sand],
			p.permeability_q[sand]]
		ok = got == expected
	var water := load("res://data/substances/water.tres") as SubstanceDef
	var sparse := CellProps.from_substances([null, water, null])
	var sparse_expected: Array[int] = [1_048_576, 0, 0, 0, 0, 0]
	var sparse_got: Array[int] = []
	if sparse.size() == 3 and sparse.density_q.size() == 3:
		sparse_got = [sparse.density_q[1], sparse.density_q[2], sparse.heat_capacity_q[2],
			sparse.conductivity_q[2], sparse.support_strength_q[2], sparse.permeability_q[2]]
	ok = ok and sparse_got == sparse_expected
	var msg := ("expected size 20, density_q size 20, air_id 17, Sand 18, [air density_q, air "
		+ "heat_capacity_q, sand support_strength_q, sand permeability_q] %s, [null, water, null] "
		+ "quanta [water density, then the null entry's five columns] %s; got size %d, density_q size %d, "
		+ "air_id %d, Sand %d, %s, sparse %s") % [
			expected, sparse_expected, p.size(), p.density_q.size(), p.air_id, sand, got, sparse_got]
	return H.result("props_from_substances_quanta", ok, msg)
