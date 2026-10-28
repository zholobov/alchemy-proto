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
		_test_integer_fields(),
		_test_legacy_getters(),
		_test_defaults_integer(),
		_test_energy_ceiling(),
	]


## Per-cell energy maximum in thousandths of the energy unit: 2^17 units
## (design 4.4), the bound the ceiling rule of design 4.5 enforces on data.
const ENERGY_CEILING_MILLI := 131_072_000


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
	## sealed) is authored as permeability_ppm defaulting to 1_000_000, so
	## sand.tres and air.tres, which never set it, read 1.0 through the legacy
	## getter; 250_000 ppm set on a fresh def reads back as 0.25.
	## Break: change the export's default, or set permeability_ppm in sand.tres.
	var sand := load("res://data/substances/sand.tres") as SubstanceDef
	var air := load("res://data/substances/air.tres") as SubstanceDef
	var fresh := SubstanceDef.new()
	fresh.permeability_ppm = 250_000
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


static func _test_integer_fields() -> Dictionary:
	## Converted data reads back as the integers of design 4.5: ratios in parts
	## per million, temperatures in millidegrees absolute (celsius * 1000 +
	## 273_000, negative for no threshold), latent heats in thousandths. Air's
	## old -300 C melting point lies below absolute zero, so it is "no
	## threshold" (-1), its -200 C boiling point is 73_000, and its flash point
	## keeps the no-threshold sentinel; water's latent heats are 540_000 and
	## 80_000 and it boils at 373_000. Mercury's heat capacity is 33_000 ppm
	## (0.14 J/gK over water's 4.18; it had inherited water's default and
	## overran the energy ceiling of 4.5 at 13.5 * 1.0 * 10_000) and iron
	## filings' is 110_000 ppm, the iron ingot's (the data rulings of Task 2,
	## 2026-10-20; the legacy flash point at or below 0 C maps to the
	## no-threshold sentinel, which air's -1 shows). Break: edit a converted
	## key in air.tres, or restore mercury's default heat capacity.
	var air := load("res://data/substances/air.tres") as SubstanceDef
	var water := load("res://data/substances/water.tres") as SubstanceDef
	var mercury := load("res://data/substances/mercury.tres") as SubstanceDef
	var filings := load("res://data/substances/iron_filings.tres") as SubstanceDef
	if air == null or water == null or mercury == null or filings == null:
		return {"name": "substance_integer_fields", "pass": false,
			"msg": "expected air, water, mercury and iron filings to load; got air=%s water=%s mercury=%s filings=%s" % [
				_loaded(air), _loaded(water), _loaded(mercury), _loaded(filings)]}
	var expected: Array[int] = [1200, 240_000, 20_000, -1, 73_000, -1, 540_000, 80_000, 373_000, 33_000, 110_000]
	var got: Array[int] = [air.density_ppm, air.heat_capacity_ppm, air.conductivity_thermal_ppm,
		air.melting_point_mk, air.boiling_point_mk, air.flash_point_mk,
		water.latent_heat_vaporisation_milli, water.latent_heat_fusion_milli, water.boiling_point_mk,
		mercury.heat_capacity_ppm, filings.heat_capacity_ppm]
	var msg := ("expected air [density_ppm, heat_capacity_ppm, conductivity_thermal_ppm, melting_point_mk, "
		+ "boiling_point_mk, flash_point_mk] then water [latent_heat_vaporisation_milli, "
		+ "latent_heat_fusion_milli, boiling_point_mk] then mercury and iron filings heat_capacity_ppm %s; "
		+ "got %s") % [expected, got]
	return {"name": "substance_integer_fields", "pass": got == expected, "msg": msg}


static func _test_legacy_getters() -> Dictionary:
	## The old float names are read-only getters over the integer fields, so the
	## legacy simulation reads what it always did: a ppm field over a million
	## (air density 0.0012), a millidegree field over a thousand less 273 (water
	## boils at 100.0) or -1.0 when negative (air's melting point), a milli field
	## over a thousand (water's vaporisation 540.0). These are legacy floats, so
	## this test alone compares with is_equal_approx.
	## Break: return a ppm value unscaled, or drop the sentinel branch.
	var air := load("res://data/substances/air.tres") as SubstanceDef
	var water := load("res://data/substances/water.tres") as SubstanceDef
	if air == null or water == null:
		return {"name": "substance_legacy_getters", "pass": false,
			"msg": "expected air and water to load; got air=%s water=%s" % [_loaded(air), _loaded(water)]}
	var ok := (is_equal_approx(air.density, 0.0012) and is_equal_approx(air.melting_point, -1.0)
		and is_equal_approx(water.boiling_point, 100.0)
		and is_equal_approx(water.latent_heat_vaporisation, 540.0))
	var msg := ("expected air density 0.0012, air melting_point -1.0, water boiling_point 100.0, "
		+ "water latent_heat_vaporisation 540.0; got %s, %s, %s, %s") % [
			air.density, air.melting_point, water.boiling_point, water.latent_heat_vaporisation]
	return {"name": "substance_legacy_getters", "pass": ok, "msg": msg}


static func _test_defaults_integer() -> Dictionary:
	## A fresh def carries the old float defaults in the new units: density and
	## heat capacity 1_000_000 ppm, support strength 10_000_000, permeability
	## 1_000_000, flash point -1 (no threshold), acidity 7000 milli-pH.
	## Break: change a default in substance_def.gd.
	var fresh := SubstanceDef.new()
	var expected: Array[int] = [1_000_000, 1_000_000, 10_000_000, 1_000_000, -1, 7000]
	var got: Array[int] = [fresh.density_ppm, fresh.heat_capacity_ppm, fresh.support_strength_ppm,
		fresh.permeability_ppm, fresh.flash_point_mk, fresh.acidity_milli]
	var msg := ("expected fresh def [density_ppm, heat_capacity_ppm, support_strength_ppm, "
		+ "permeability_ppm, flash_point_mk, acidity_milli] %s; got %s") % [expected, got]
	return {"name": "substance_defaults_integer", "pass": got == expected, "msg": msg}


static func _energy_at_ceiling_milli(d: SubstanceDef) -> int:
	## Energy of one full cell of the substance taken to the 10,000 degree
	## ceiling with both latent heats paid, in thousandths of the energy unit:
	## density * (heat_capacity * 10_000 + L_f + L_v). heat_capacity_ppm * 10 is
	## heat_capacity * 10_000 degrees in thousandths, exactly (design 4.5).
	return d.density_ppm * (d.heat_capacity_ppm * 10 + d.latent_heat_fusion_milli
		+ d.latent_heat_vaporisation_milli) / FixedMath.PPM


static func _test_energy_ceiling() -> Dictionary:
	## The ceiling rule of design 4.5: for every substance in the registry the
	## energy of a full cell at the 10,000 degree ceiling, density *
	## (heat_capacity * 10_000 + latent_heat_fusion + latent_heat_vaporisation),
	## fits the per-cell maximum of 131_072_000 thousandths (design 4.4), and
	## the same check rejects a def beyond it. The synthetic def is diamond's
	## high estimate (density 3.51, heat capacity 0.5, vaporisation 14_000):
	## 3.51 * (0.5 * 10_000 + 14_000) = 66_690 fits; with the latent heat
	## raised to 40_000, 3.51 * 45_000 = 157_950 exceeds 131_072.
	## Break: set a substance's latent_heat_vaporisation_milli to 40_000_000.
	var registry := load("res://src/substance/substance_registry.gd")
	var paths: Array = registry.SUBSTANCE_PATHS
	var over := PackedStringArray()
	var highest_name := ""
	var highest := 0
	var loaded := 0
	for path in paths:
		var d := load(path) as SubstanceDef
		if d == null:
			over.append("%s (did not load)" % path)
			continue
		loaded += 1
		var energy := _energy_at_ceiling_milli(d)
		if energy > highest:
			highest = energy
			highest_name = d.substance_name
		if energy > ENERGY_CEILING_MILLI:
			over.append("%s %d" % [d.substance_name, energy])
	var diamond := SubstanceDef.new()
	diamond.density_ppm = 3_510_000
	diamond.heat_capacity_ppm = 500_000
	diamond.latent_heat_vaporisation_milli = 14_000_000
	var fits := _energy_at_ceiling_milli(diamond)
	diamond.latent_heat_vaporisation_milli = 40_000_000
	var exceeds := _energy_at_ceiling_milli(diamond)
	var ok := (loaded == 19 and over.is_empty() and fits == 66_690_000 and fits <= ENERGY_CEILING_MILLI
		and exceeds == 157_950_000 and exceeds > ENERGY_CEILING_MILLI)
	var msg := ("expected 19 substances all at or under %d, diamond 66_690_000 fits, diamond with "
		+ "latent heat 40_000_000 at 157_950_000 rejected; got %d loaded, over the ceiling %s, "
		+ "highest %s %d, diamond %d, raised %d") % [
			ENERGY_CEILING_MILLI, loaded, over, highest_name, highest, fits, exceeds]
	return {"name": "substance_energy_ceiling", "pass": ok, "msg": msg}
