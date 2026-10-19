class_name TestCellProps
extends RefCounted
## Unit tests for CellProps.

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_ids_and_lookup(),
		_test_from_substances_keeps_registry_ids(),
		_test_null_entry_and_no_air(),
		_test_permeability(),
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
	quarter.permeability = 0.25
	var built := CellProps.from_substances([null, water, null, quarter]).permeability
	var expected := PackedFloat32Array([0.0, 1.0, 0.0, 0.25])
	ok = ok and built == expected
	var msg := ("expected Clay id 8, column [0] 0, sand 1, Clay 0, "
		+ "from_substances [null, water, null, def 0.25] column %s; "
		+ "got Clay id %d, %s, from_substances column %s") % [expected, clay, column, built]
	return H.result("props_permeability", ok, msg)
