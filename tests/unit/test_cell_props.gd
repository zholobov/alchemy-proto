class_name TestCellProps
extends RefCounted
## Unit tests for CellProps, the per-substance quanta columns of the integer
## world (exact arithmetic design 4.5): every value is an integer at the
## FRAC scale and every assertion an exact equality.

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_ids_and_lookup(),
		_test_from_substances_keeps_registry_ids(),
		_test_null_entry_and_no_air(),
		_test_permeability(),
		_test_quanta_arrays(),
		_test_from_substances_quanta(),
		_test_viscosity_column(),
	]


static func _phase_name(p_phase: int) -> String:
	return str(SubstanceDef.Phase.keys()[p_phase])


static func _column_sizes(p: CellProps) -> Array[int]:
	## The size of every column: names, phase, colors, then the six quanta
	## columns.
	return [p.names.size(), p.phase.size(), p.colors.size(), p.density_q.size(), p.heat_capacity_q.size(),
		p.conductivity_q.size(), p.support_strength_q.size(), p.permeability_q.size(), p.viscosity_q.size()]


static func _test_ids_and_lookup() -> Dictionary:
	## Ids are sequential from 1; lookups by name; the quanta of make_props
	## read back: sand density 2_500_000 ppm is 2_621_440, iron heat capacity
	## 110_000 ppm is floor(115_343.36) = 115_343, water support 1_000_000
	## ppm is FRAC_ONE. Break: start ids at 0, or append the ppm unconverted.
	var p := H.make_props()
	var ok := (p.size() == 9 and p.id_of("Sand") == H.SAND and p.id_of("Nothing") == 0
		and p.air_id == H.AIR and p.density_q[H.SAND] == 2_621_440
		and p.heat_capacity_q[H.IRON] == 115_343
		and p.phase[H.STEAM] == SubstanceDef.Phase.GAS
		and p.support_strength_q[H.WATER] == 1_048_576)
	var msg := ("expected size 9, Sand %d, Nothing 0, air_id %d, sand density_q 2_621_440, iron heat_capacity_q "
		+ "115_343, steam phase GAS, water support_strength_q 1_048_576; got size %d, Sand %d, Nothing %d, air_id %d") % [
			H.SAND, H.AIR, p.size(), p.id_of("Sand"), p.id_of("Nothing"), p.air_id]
	if p.size() > H.IRON:
		msg += ", sand density_q %d, iron heat_capacity_q %d, steam phase %s, water support_strength_q %d" % [
			p.density_q[H.SAND], p.heat_capacity_q[H.IRON], _phase_name(p.phase[H.STEAM]),
			p.support_strength_q[H.WATER]]
	return H.result("props_ids_and_lookup", ok, msg)


static func _test_from_substances_keeps_registry_ids() -> Dictionary:
	## Registry index i becomes props id i, with the quanta from the integer
	## fields: air's 1200 ppm density is 1258, water's 600_000 ppm
	## conductivity floor(629_145.6) = 629_145, and the colour is copied as
	## the resource holds it. Break: skip index 0, or read a legacy getter.
	var water := load("res://data/substances/water.tres") as SubstanceDef
	var air := load("res://data/substances/air.tres") as SubstanceDef
	var p := CellProps.from_substances([null, water, air])
	var ok := (p.size() == 3 and p.names[1] == "Water" and p.names[2] == "Air" and p.air_id == 2
		and p.density_q[2] == 1258 and p.conductivity_q[1] == 629_145
		and p.colors[1] == water.base_color)
	var expected_color := str(water.base_color) if water != null else "null"
	var msg := ("expected size 3, names [1] Water [2] Air, air_id 2, air density_q 1258, "
		+ "water conductivity_q 629_145, water color %s; got size %d, air_id %d") % [
			expected_color, p.size(), p.air_id]
	if p.size() >= 3:
		msg += ", names [1] %s [2] %s, air density_q %d, water conductivity_q %d, water color %s" % [
			p.names[1], p.names[2], p.density_q[2], p.conductivity_q[1], p.colors[1]]
	return H.result("props_from_substances", ok, msg)


static func _test_null_entry_and_no_air() -> Dictionary:
	## A null past index 0 becomes an empty substance (every column 0, the
	## colour transparent) so later ids stay aligned; without an Air entry
	## air_id is 0; add_ppm appends with every value given: Glass at
	## 2_000_000 ppm density is 2_097_152, support 10_000_000 ppm is
	## 10_485_760, colour white. Break: skip nulls in from_substances, or
	## start air_id at 1.
	var water := load("res://data/substances/water.tres") as SubstanceDef
	var sand := load("res://data/substances/sand.tres") as SubstanceDef
	var p := CellProps.from_substances([null, water, null, sand])
	var size_before := p.size()
	var ok := size_before == 4 and p.air_id == 0 and p.id_of("Air") == 0
	var aligned := "not checked (size %d)" % size_before
	if size_before == 4:
		ok = (ok and p.names[2] == "" and p.density_q[2] == 0 and p.phase[2] == 0 and p.heat_capacity_q[2] == 0
			and p.conductivity_q[2] == 0 and p.support_strength_q[2] == 0 and p.permeability_q[2] == 0
			and p.colors[2] == Color.TRANSPARENT and p.names[3] == "Sand" and p.id_of("Sand") == 3)
		aligned = "names [2] \"%s\" [3] %s, density_q[2] %d, support_strength_q[2] %d, colour[2] %s" % [
			p.names[2], p.names[3], p.density_q[2], p.support_strength_q[2], p.colors[2]]
	var glass := p.add_ppm("Glass", SubstanceDef.Phase.SOLID, 2_000_000, 800_000, 500_000, 10_000_000, Color.WHITE, 1_000_000)
	ok = (ok and glass == 4 and p.size() == 5 and p.density_q[glass] == 2_097_152
		and p.support_strength_q[glass] == 10_485_760 and p.colors[glass] == Color.WHITE)
	var msg := ("expected size 4 with [2] empty (name \"\", every quantum 0, transparent), [3] Sand, "
		+ "air_id 0, id_of(Air) 0, then Glass added as id 4 with density_q 2_097_152, support_strength_q "
		+ "10_485_760 and white; got size %d, %s, air_id %d, id_of(Air) %d, glass id %d, size %d, density_q[glass] "
		+ "%d, support_strength_q[glass] %d, colour[glass] %s") % [
			size_before, aligned, p.air_id, p.id_of("Air"), glass, p.size(), p.density_q[glass],
			p.support_strength_q[glass], p.colors[glass]]
	return H.result("props_null_entry_and_no_air", ok, msg)


static func _test_permeability() -> Dictionary:
	## The permeability column (how freely gas passes through a packed cell:
	## FRAC_ONE fully, 0 sealed): the empty id 0 is sealed, add_ppm takes the
	## value after the colour (Clay at 0 ppm is sealed), and from_substances
	## copies the def's value (250_000 ppm is 262_144) and seals a null entry.
	## Break: drop the parameter, or skip the copy in from_substances.
	var p := H.make_props()
	var clay := p.add_ppm("Clay", SubstanceDef.Phase.POWDER, 2_000_000, 200_000, 300_000, 10_000_000, Color.WHITE, 0)
	var ok := clay == 9 and p.permeability_q.size() == 10
	var column := "column size %d" % p.permeability_q.size()
	if ok:
		ok = p.permeability_q[0] == 0 and p.permeability_q[H.SAND] == 1_048_576 and p.permeability_q[clay] == 0
		column = "[0] %d, sand %d, Clay %d" % [p.permeability_q[0], p.permeability_q[H.SAND], p.permeability_q[clay]]
	var water := load("res://data/substances/water.tres") as SubstanceDef
	var quarter := SubstanceDef.new()
	quarter.permeability_ppm = 250_000
	var built := CellProps.from_substances([null, water, null, quarter]).permeability_q
	var expected := PackedInt64Array([0, 1_048_576, 0, 262_144])
	ok = ok and built == expected
	var msg := ("expected Clay id 9, column [0] 0, sand 1_048_576, Clay 0, "
		+ "from_substances [null, water, null, def 250_000 ppm] column %s; "
		+ "got Clay id %d, %s, from_substances column %s") % [expected, clay, column, built]
	return H.result("props_permeability", ok, msg)


static func _test_quanta_arrays() -> Dictionary:
	## add_ppm fills every column at the FRAC scale by FixedMath.from_ppm
	## (floor of ppm * 2^20 / 10^6): air's 1200 ppm density is 1258 quanta,
	## 240_000 ppm heat capacity 251_658, 20_000 ppm conductivity 20_971,
	## support 0, 1_000_000 ppm permeability 1_048_576; the empty id 0 is 0 in
	## every column and every column (names, phase, colors and the six
	## quanta) has two entries. Break: append the ppm value unconverted, or
	## skip a column.
	var p := CellProps.new()
	var id := p.add_ppm("Air", SubstanceDef.Phase.GAS, 1200, 240_000, 20_000, 0, Color.WHITE, 1_000_000)
	var sizes := _column_sizes(p)
	var all_two: Array[int] = [2, 2, 2, 2, 2, 2, 2, 2, 2]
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
		ok = got == expected and empty == zeros
	var msg := ("expected id 1, air_id 1, size 2, every column of size 2 with the quanta [1] %s and [0] all 0; "
		+ "got id %d, air_id %d, size %d, column sizes %s, [1] %s, [0] %s") % [
			expected, id, p.air_id, p.size(), sizes, got, empty]
	return H.result("props_quanta_arrays", ok, msg)


static func _test_from_substances_quanta() -> Dictionary:
	## from_substances reads the integer fields through add_ppm, so the registry
	## list gives density_q 1258 and heat_capacity_q 251_658 at air's id (17),
	## support_strength_q 10_485_760 and permeability_q 1_048_576 at sand's,
	## every column the size of names (20), and a null entry stays 0 in every
	## quanta column while water's density is a full 1_048_576, every column
	## again of one size (3). Break: route a column past the append, or skip
	## a null entry.
	var registry := load("res://src/substance/substance_registry.gd")
	var paths: Array = registry.SUBSTANCE_PATHS
	var defs: Array = [null]
	for path in paths:
		defs.append(load(path) as SubstanceDef)
	var p := CellProps.from_substances(defs)
	var sand := p.id_of("Sand")
	var sizes := _column_sizes(p)
	var all_twenty: Array[int] = [20, 20, 20, 20, 20, 20, 20, 20, 20]
	var ok := p.size() == 20 and sizes == all_twenty and p.air_id == 17 and sand == 18
	var expected: Array[int] = [1258, 251_658, 10_485_760, 1_048_576]
	var got: Array[int] = []
	if ok:
		got = [p.density_q[p.air_id], p.heat_capacity_q[p.air_id], p.support_strength_q[sand],
			p.permeability_q[sand]]
		ok = got == expected
	var water := load("res://data/substances/water.tres") as SubstanceDef
	var sparse := CellProps.from_substances([null, water, null])
	var sparse_sizes := _column_sizes(sparse)
	var all_three: Array[int] = [3, 3, 3, 3, 3, 3, 3, 3, 3]
	var sparse_expected: Array[int] = [1_048_576, 0, 0, 0, 0, 0, 0]
	var sparse_got: Array[int] = []
	if sparse_sizes == all_three:
		sparse_got = [sparse.density_q[1], sparse.density_q[2], sparse.heat_capacity_q[2],
			sparse.conductivity_q[2], sparse.support_strength_q[2], sparse.permeability_q[2],
			sparse.viscosity_q[2]]
	ok = ok and sparse_sizes == all_three and sparse_got == sparse_expected
	var msg := ("expected size 20 with every column of size 20, air_id 17, Sand 18, [air density_q, air "
		+ "heat_capacity_q, sand support_strength_q, sand permeability_q] %s, [null, water, null] with every "
		+ "column of size 3 and quanta [water density, then the null entry's six columns] %s; got size %d, "
		+ "column sizes %s, air_id %d, Sand %d, %s, sparse sizes %s, sparse %s") % [
			expected, sparse_expected, p.size(), sizes, p.air_id, sand, got, sparse_sizes, sparse_got]
	return H.result("props_from_substances_quanta", ok, msg)


static func _test_viscosity_column() -> Dictionary:
	## The viscosity column (liquids design 6.5: the liquid's one damping
	## knob, the rate stage 11 of the solver diffuses face velocity by; FRAC
	## scale through from_ppm): water's 300_000 ppm is floor(314_572.8) =
	## 314_572, mercury's 150_000 ppm floor(157_286.4) = 157_286, sand's
	## unauthored viscosity is 0 (the parameter is last and defaults to 0),
	## and the column has size() entries like every other. Break: drop the
	## default (every nine-argument call fails), route the column past the
	## append, or append the ppm unconverted.
	var p := H.make_props()
	var sized := p.viscosity_q.size() == p.size()
	var expected: Array[int] = [314_572, 157_286, 0]
	var got: Array[int] = []
	if sized:
		got = [p.viscosity_q[H.WATER], p.viscosity_q[H.MERCURY], p.viscosity_q[H.SAND]]
	var ok := sized and got == expected
	var msg := "expected viscosity_q of size %d with [water, mercury, sand] %s; got size %d, %s" % [
		p.size(), expected, p.viscosity_q.size(), got]
	return H.result("props_viscosity_column", ok, msg)
