class_name TestSubstanceData
extends RefCounted
## Unit tests for the piece-1 substance properties and resources (spec section 5).


static func run_tests() -> Array:
	return [
		_test_new_resources_load(),
		_test_water_latent_heat(),
		_test_defaults_on_old_resource(),
		_test_thermal_values(),
		_test_registry_ids(),
		_test_permeability_default(),
	]


static func _phase_name(p_phase: SubstanceDef.Phase) -> String:
	return str(SubstanceDef.Phase.keys()[p_phase])


static func _loaded(p_resource: SubstanceDef) -> String:
	return "loaded" if p_resource != null else "null"


static func _test_new_resources_load() -> Dictionary:
	var air := load("res://data/substances/air.tres") as SubstanceDef
	var sand := load("res://data/substances/sand.tres") as SubstanceDef
	var lead := load("res://data/substances/lead.tres") as SubstanceDef
	var ok := air != null and sand != null and lead != null
	var msg: String
	if ok:
		ok = (air.phase == SubstanceDef.Phase.GAS and is_equal_approx(air.density, 0.0012)
			and is_equal_approx(air.heat_capacity, 0.24)
			and sand.phase == SubstanceDef.Phase.POWDER and is_equal_approx(sand.density, 2.5)
			and lead.phase == SubstanceDef.Phase.SOLID and is_equal_approx(lead.density, 11.3))
		msg = ("expected air GAS d=0.0012 c=0.24, sand POWDER d=2.5, lead SOLID d=11.3; "
			+ "got air %s d=%s c=%s, sand %s d=%s, lead %s d=%s") % [
				_phase_name(air.phase), air.density, air.heat_capacity,
				_phase_name(sand.phase), sand.density,
				_phase_name(lead.phase), lead.density,
			]
	else:
		msg = "expected air, sand, lead to load; got air=%s sand=%s lead=%s" % [
			_loaded(air), _loaded(sand), _loaded(lead)]
	return {"name": "new_resources_load", "pass": ok, "msg": msg}


static func _test_water_latent_heat() -> Dictionary:
	var water := load("res://data/substances/water.tres") as SubstanceDef
	var ok := (water != null and is_equal_approx(water.latent_heat_vaporisation, 540.0)
		and is_equal_approx(water.latent_heat_fusion, 80.0)
		and is_equal_approx(water.heat_capacity, 1.0))
	var msg := "expected water L_v 540, L_f 80, c 1; got "
	if water == null:
		msg += "null (water.tres did not load)"
	else:
		msg += "L_v %s, L_f %s, c %s" % [
			water.latent_heat_vaporisation, water.latent_heat_fusion, water.heat_capacity]
	return {"name": "water_latent_heat", "pass": ok, "msg": msg}


static func _test_defaults_on_old_resource() -> Dictionary:
	var oil := load("res://data/substances/oil.tres") as SubstanceDef
	var ok := (oil != null and is_equal_approx(oil.heat_capacity, 1.0)
		and is_equal_approx(oil.support_strength, 10.0)
		and is_equal_approx(oil.latent_heat_fusion, 0.0))
	var msg := "expected oil defaults c 1, support 10, L_f 0; got "
	if oil == null:
		msg += "null (oil.tres did not load)"
	else:
		msg += "c %s, support %s, L_f %s" % [
			oil.heat_capacity, oil.support_strength, oil.latent_heat_fusion]
	return {"name": "defaults_on_old_resource", "pass": ok, "msg": msg}


static func _test_thermal_values() -> Dictionary:
	## The spec's thermal data: steam heat capacity 0.5, iron 0.11, ice 0.5 with
	## fusion 80 (plan value), and the vaporisation default 0 on oil.
	## Break: edit steam.tres heat_capacity.
	var steam := load("res://data/substances/steam.tres") as SubstanceDef
	var iron := load("res://data/substances/iron_ingot.tres") as SubstanceDef
	var ice := load("res://data/substances/ice.tres") as SubstanceDef
	var oil := load("res://data/substances/oil.tres") as SubstanceDef
	var ok := steam != null and iron != null and ice != null and oil != null
	var msg: String
	if ok:
		ok = (is_equal_approx(steam.heat_capacity, 0.5) and is_equal_approx(iron.heat_capacity, 0.11)
			and is_equal_approx(ice.heat_capacity, 0.5) and is_equal_approx(ice.latent_heat_fusion, 80.0)
			and is_equal_approx(oil.latent_heat_vaporisation, 0.0))
		msg = ("expected steam c 0.5, iron c 0.11, ice c 0.5 L_f 80, oil L_v 0; "
			+ "got steam c %s, iron c %s, ice c %s L_f %s, oil L_v %s") % [
				steam.heat_capacity, iron.heat_capacity, ice.heat_capacity, ice.latent_heat_fusion,
				oil.latent_heat_vaporisation]
	else:
		msg = "expected steam, iron ingot, ice and oil to load; got steam=%s iron=%s ice=%s oil=%s" % [
			_loaded(steam), _loaded(iron), _loaded(ice), _loaded(oil)]
	return {"name": "substance_thermal_values", "pass": ok, "msg": msg}


static func _test_registry_ids() -> Dictionary:
	## The three new resources are appended to SUBSTANCE_PATHS, so loading the list
	## in order gives registry ids 17 Air, 18 Sand, 19 Lead with id 1 unchanged,
	## and CellProps.from_substances mirrors them. Break: insert air.tres first.
	var registry := load("res://src/substance/substance_registry.gd")
	var paths: Array = registry.SUBSTANCE_PATHS
	var defs: Array = [null]
	for path in paths:
		defs.append(load(path) as SubstanceDef)
	var ok := paths.size() == 19 and defs.size() == 20
	var names := PackedStringArray()
	for i in range(1, defs.size()):
		var d := defs[i] as SubstanceDef
		names.append(d.substance_name if d != null else "null")
	if ok:
		ok = (names[0] == "Iron Filings" and names[16] == "Air" and names[17] == "Sand" and names[18] == "Lead"
			and str(paths[16]).ends_with("air.tres") and str(paths[17]).ends_with("sand.tres")
			and str(paths[18]).ends_with("lead.tres"))
	var props := CellProps.from_substances(defs)
	ok = ok and props.size() == 20 and props.air_id == 17 and props.names[18] == "Sand" and props.names[19] == "Lead"
	var msg := ("expected 19 paths, ids 1 Iron Filings, 17 Air, 18 Sand, 19 Lead, props size 20 with air_id 17; "
		+ "got %d paths, names %s, props size %d, air_id %d") % [
			paths.size(), str(names), props.size(), props.air_id]
	return {"name": "substance_registry_ids", "pass": ok, "msg": msg}


static func _test_permeability_default() -> Dictionary:
	## Permeability (how freely gas passes through a packed cell: 1 fully, 0
	## sealed) is an export defaulting to 1.0, so sand.tres and air.tres, which
	## never set it, read 1.0; a value set on a fresh def reads back.
	## Break: change the export's default, or set permeability in sand.tres.
	var sand := load("res://data/substances/sand.tres") as SubstanceDef
	var air := load("res://data/substances/air.tres") as SubstanceDef
	var fresh := SubstanceDef.new()
	fresh.permeability = 0.25
	var ok := sand != null and air != null
	var msg: String
	if ok:
		ok = (is_equal_approx(sand.permeability, 1.0) and is_equal_approx(air.permeability, 1.0)
			and is_equal_approx(fresh.permeability, 0.25))
		msg = ("expected sand 1, air 1, fresh def set to 0.25 reads 0.25; "
			+ "got sand %s, air %s, fresh def %s") % [sand.permeability, air.permeability, fresh.permeability]
	else:
		msg = "expected sand and air to load; got sand=%s air=%s" % [_loaded(sand), _loaded(air)]
	return {"name": "substance_permeability_default", "pass": ok, "msg": msg}
