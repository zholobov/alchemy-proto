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
		_test_viscosity_loaded(),
		_test_share_pace_is_mercury(),
		_test_conductivities_not_negative(),
		_test_densities_not_negative(),
	]


## Per-cell energy maximum in thousandths of the energy unit: 2^17 units
## (design 4.4), the bound the ceiling rule of design 4.5 enforces on data.
const ENERGY_CEILING_MILLI := 131_072_000
## The fine thermal-mass chain's bounds (design 4.3, enforced on data since
## the final review of 2026-11-01; restated by rulings R65 and R135 of the
## liquids plan's ledger, 2026-11-12): the chain is floor(amt * density_q *
## heat_capacity_q / 2^30). A gas may reach 2048 cells, 2^31 quanta, in one
## cell (the range table), and its density_q * heat_capacity_q must stay
## under 2^32 (what a 64-bit triple product needed at that amount; kept as
## the data's rule for a gas); a quantum is floor(ppm * 2^20 / 10^6), so
## that holds whenever density_ppm * heat_capacity_ppm is below 2^32 *
## 10^12 / 2^40 = 10^12 / 2^8 = 3_906_250_000, strictly: at exactly 62_500
## by 62_500 the quanta are exactly 2^16 each. Every other phase's product
## must stay under 2^42: density_ppm * heat_capacity_ppm below 4 * 10^12,
## strictly for the same reason (2_000_000 by 2_000_000 gives 2^21 by
## 2^21). That bound was written for matter that stays under two cells,
## 2^21 quanta, in a 64-bit product; a liquid portion may hold
## CellWorld.PORTION_MAX_Q, 2^25 quanta, so CellWorld.thermal_mass_fine_of
## now forms the product in two halves and holds for any amount a word
## holds, and 2^42 stands for what a liquid solver's particle of one cell
## carries in words (FRAC_ONE * 2^42 = 2^62, LiquidMath.thermal_mass_fine).
## The solvers hold their table to it on the quanta themselves
## (LiquidTableRange, the third rule of substance_energy_ceiling).
const FINE_GAS_PRODUCT_PPM := 3_906_250_000
const FINE_MATTER_PRODUCT_PPM := 4_000_000_000_000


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


static func _fine_product_limit(d: SubstanceDef) -> int:
	## The bound density_ppm * heat_capacity_ppm must stay under for the def's
	## phase: FINE_GAS_PRODUCT_PPM for a gas, FINE_MATTER_PRODUCT_PPM else.
	return FINE_GAS_PRODUCT_PPM if d.phase == SubstanceDef.Phase.GAS else FINE_MATTER_PRODUCT_PPM


static func _fine_fits(d: SubstanceDef) -> bool:
	## Whether the def's density and heat capacity product stays under its
	## phase's fine-chain bound.
	return d.density_ppm * d.heat_capacity_ppm < _fine_product_limit(d)


static func _fine_def(p_phase: SubstanceDef.Phase, p_density_ppm: int, p_heat_capacity_ppm: int) -> SubstanceDef:
	## A synthetic def with the given phase, density and heat capacity.
	var d := SubstanceDef.new()
	d.phase = p_phase
	d.density_ppm = p_density_ppm
	d.heat_capacity_ppm = p_heat_capacity_ppm
	return d


static func _test_energy_ceiling() -> Dictionary:
	## Two data rules over the whole registry. The ceiling rule of design
	## 4.5: for every substance the energy of a full cell at the 10,000
	## degree ceiling, density * (heat_capacity * 10_000 + latent_heat_fusion
	## + latent_heat_vaporisation), fits the per-cell maximum of 131_072_000
	## thousandths (design 4.4), and the same check rejects a def beyond it.
	## The synthetic def is diamond's high estimate (density 3.51, heat
	## capacity 0.5, vaporisation 14_000): 3.51 * (0.5 * 10_000 + 14_000) =
	## 66_690 fits; with the latent heat raised to 40_000, 3.51 * 45_000 =
	## 157_950 exceeds 131_072. The fine chain's bound of design 4.3 (the
	## constants above): density_ppm * heat_capacity_ppm below
	## 3_906_250_000 for a gas and below 4_000_000_000_000 for every other
	## phase; the registry's highest products are printed as information,
	## not pinned, so a new in-bound substance cannot fail this test (the
	## final review's minor of 2026-11-01, closed 2026-11-02). The synthetic pairs sit on the
	## bounds: a gas of 62_499 by 62_500 ppm (3_906_187_500) fits and one
	## of 62_500 by 62_500 (3_906_250_000, quanta 2^16 by 2^16: 2048 cells
	## would wrap) is rejected; a solid of 1_999_999 by 2_000_000
	## (3_999_998_000_000) fits and one of 2_000_000 by 2_000_000 (4 *
	## 10^12, quanta 2^21 by 2^21: a particle of one cell would pass the
	## words it is formed in) is rejected. Every
	## listed resource loads (loaded == paths.size(), above 0). The third
	## rule is the solvers' own (rulings R65, R109 and R135 of the liquids
	## plan's ledger, 2026-11-12): the registry as a substance table, built
	## as the autoload builds it (CellProps.from_substances over the listed
	## resources), has no fault by LiquidTableRange.faults, the check both
	## liquid solvers ask where they take their table, so the data is held
	## to what a liquid portion at its bound needs before any solver sees
	## it; and the same check refuses a table of one synthetic liquid
	## authored at 0 ppm of density, by its name and figure, refuses it
	## still at 124 ppm (the quantum 130, one under the check's edge, the
	## least at which one substance alone passes no word of a stage:
	## rulings R148 and R152 of 2026-11-12) and takes it at 125 ppm (the
	## quantum 131); a liquid of the registry more viscous than the
	## stability edge, 3 * FRAC_ONE, would fail here as data too (ruling
	## R152; its liquids stand under a quarter of it). Break: set a
	## substance's latent_heat_vaporisation_milli to 40_000_000, author a
	## gas at density 100_000 ppm with heat capacity 100_000_000 ppm, or
	## set a liquid's density_ppm to 0 in its resource.
	var registry := load("res://src/substance/substance_registry.gd")
	var paths: Array = registry.SUBSTANCE_PATHS
	var over := PackedStringArray()
	var highest_name := ""
	var highest := 0
	var fine_over := PackedStringArray()
	var fine_highest_gas := 0
	var fine_highest_other := 0
	var loaded := 0
	var defs: Array = [null]
	for path in paths:
		var d := load(path) as SubstanceDef
		defs.append(d)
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
		var product := d.density_ppm * d.heat_capacity_ppm
		if d.phase == SubstanceDef.Phase.GAS:
			fine_highest_gas = maxi(fine_highest_gas, product)
		else:
			fine_highest_other = maxi(fine_highest_other, product)
		if not _fine_fits(d):
			fine_over.append("%s %d" % [d.substance_name, product])
	var diamond := SubstanceDef.new()
	diamond.density_ppm = 3_510_000
	diamond.heat_capacity_ppm = 500_000
	diamond.latent_heat_vaporisation_milli = 14_000_000
	var fits := _energy_at_ceiling_milli(diamond)
	diamond.latent_heat_vaporisation_milli = 40_000_000
	var exceeds := _energy_at_ceiling_milli(diamond)
	var gas_fits := _fine_fits(_fine_def(SubstanceDef.Phase.GAS, 62_499, 62_500))
	var gas_rejected := not _fine_fits(_fine_def(SubstanceDef.Phase.GAS, 62_500, 62_500))
	var solid_fits := _fine_fits(_fine_def(SubstanceDef.Phase.SOLID, 1_999_999, 2_000_000))
	var solid_rejected := not _fine_fits(_fine_def(SubstanceDef.Phase.SOLID, 2_000_000, 2_000_000))
	var table_faults := LiquidTableRange.faults(CellProps.from_substances(defs))
	var nil_def := _fine_def(SubstanceDef.Phase.LIQUID, 0, 1_000_000)
	nil_def.substance_name = "Nil"
	var nil_fault := LiquidTableRange.fault(CellProps.from_substances([null, nil_def]))
	nil_def.density_ppm = 124
	var under_fault := LiquidTableRange.fault(CellProps.from_substances([null, nil_def]))
	nil_def.density_ppm = 125
	var edge_fault := LiquidTableRange.fault(CellProps.from_substances([null, nil_def]))
	var nil_want := "Nil (id 1): density_q 0 is not above 0 (a particle's buoyancy divides by it)"
	var under_want := "Nil (id 1): density_q 130 is under 131 (a cell's inverse density and the pressure solve's weights)"
	var ok := (loaded == paths.size() and loaded > 0 and over.is_empty() and fits == 66_690_000
		and fits <= ENERGY_CEILING_MILLI and exceeds == 157_950_000 and exceeds > ENERGY_CEILING_MILLI
		and fine_over.is_empty()
		and gas_fits and gas_rejected and solid_fits and solid_rejected
		and table_faults.is_empty() and nil_fault == nil_want and under_fault == under_want and edge_fault == "")
	var msg := ("expected every one of the %d listed substances loaded, all at or under %d, diamond 66_690_000 fits, "
		+ "diamond with latent heat 40_000_000 at 157_950_000 rejected; every product under the fine bounds (the "
		+ "highest printed, not pinned), the gas pair 62_499 by 62_500 fits and 62_500 by "
		+ "62_500 rejected, the solid pair 1_999_999 by 2_000_000 fits and 2_000_000 by 2_000_000 rejected; the "
		+ "registry as a solver's table without a fault, a liquid at 0 ppm of density refused as `%s`, at 124 ppm as "
		+ "`%s` and taken at 125 ppm; got %d "
		+ "loaded, over the ceiling %s, highest %s %d, diamond %d, raised %d; over the fine bounds %s, highest gas %d, "
		+ "other %d, gas pair %s %s, solid pair %s %s; the table's faults %s, the liquid at 0 ppm `%s`, at 124 ppm `%s`, "
		+ "at 125 ppm `%s`") % [
			paths.size(), ENERGY_CEILING_MILLI, nil_want, under_want, loaded, over, highest_name, highest, fits, exceeds, fine_over,
			fine_highest_gas, fine_highest_other, str(gas_fits), str(gas_rejected), str(solid_fits), str(solid_rejected),
			str(table_faults), nil_fault, under_fault, edge_fault]
	return {"name": "substance_energy_ceiling", "pass": ok, "msg": msg}


static func _test_viscosity_loaded() -> Dictionary:
	## The registry's resources carry viscosity_ppm (liquids design 6.5) and
	## from_substances copies it through add_ppm at the FRAC scale, as
	## authored: water.tres at 300_000 ppm is floor(314_572.8) = 314_572,
	## mercury.tres at 150_000 ppm floor(157_286.4) = 157_286, and sand.tres,
	## a powder, carries the SubstanceDef default of 1_000_000 ppm, FRAC_ONE
	## 1_048_576 (ruling R6 of 2026-11-02: the column holds what the data
	## says, and the solver's viscosity stage weighs liquid-kind particles
	## only, so the value damps nothing), read at the ids the registry's
	## order gives, with the column the size of names. The list is built
	## from SUBSTANCE_PATHS as the autoload's _load_substances builds its
	## substances, since the autoload itself is not registered while a
	## --script run loads the suites. Break: pass a constant in
	## from_substances, zero a non-liquid's value there, or edit the ppm in
	## water.tres.
	var registry := load("res://src/substance/substance_registry.gd")
	var paths: Array = registry.SUBSTANCE_PATHS
	var defs: Array = [null]
	for path in paths:
		defs.append(load(path) as SubstanceDef)
	var p := CellProps.from_substances(defs)
	var water := p.id_of("Water")
	var mercury := p.id_of("Mercury")
	var sand := p.id_of("Sand")
	var sized := water > 0 and mercury > 0 and sand > 0 and p.viscosity_q.size() == p.size()
	var expected: Array[int] = [314_572, 157_286, 1_048_576]
	var got: Array[int] = []
	if sized:
		got = [p.viscosity_q[water], p.viscosity_q[mercury], p.viscosity_q[sand]]
	var ok := sized and got == expected
	var msg := ("expected Water, Mercury and Sand listed, viscosity_q of size %d and [water, mercury, sand] %s; "
		+ "got Water %d, Mercury %d, Sand %d, size %d, %s") % [
			p.size(), expected, water, mercury, sand, p.viscosity_q.size(), got]
	return {"name": "substance_data_viscosity_loaded", "pass": ok, "msg": msg}


static func _test_share_pace_is_mercury() -> Dictionary:
	## The settle stage's pace constant K is mercury's viscosity (the
	## settling design 2026-11-23, 6.6 and 7.1; the controller's call C2):
	## LiquidConstants.SHARE_PACE_Q is 157_286, and the registry's mercury,
	## read from mercury.tres through from_substances at the id the
	## registry's order gives (as substance_data_viscosity_loaded builds
	## it), carries viscosity_q floor(150_000 * 2^20 / 10^6) = 157_286, the
	## same. The constant is the solver's and is not read from the data, so
	## a retuned mercury is seen here, not followed in silence. Break: edit
	## viscosity_ppm in mercury.tres, or change SHARE_PACE_Q.
	var registry := load("res://src/substance/substance_registry.gd")
	var paths: Array = registry.SUBSTANCE_PATHS
	var defs: Array = [null]
	for path in paths:
		defs.append(load(path) as SubstanceDef)
	var p := CellProps.from_substances(defs)
	var mercury := p.id_of("Mercury")
	var listed := mercury > 0 and p.viscosity_q.size() == p.size()
	var got := -1
	if listed:
		got = p.viscosity_q[mercury]
	var ok := listed and got == LiquidConstants.SHARE_PACE_Q and got == 157_286
	var msg := "expected Mercury listed with viscosity_q SHARE_PACE_Q %d = 157286; got Mercury %d, viscosity_q %d" % [
		LiquidConstants.SHARE_PACE_Q, mercury, got]
	return {"name": "substance_data_share_pace_is_mercury", "pass": ok, "msg": msg}


static func _test_conductivities_not_negative() -> Dictionary:
	## A guard of data (pass-speed design 2026-12-28, 16.6, form F10): the
	## heat pass tests a pair's clamp before its conductivities are formed
	## and passes by a pair whose clamp times its temperature difference
	## floors to 0, which leans on a rate that is not negative (the flux is
	## (min(rate, clamp) * diff) >> 22 and 0 <= min(rate, clamp) <= clamp
	## only when the rate is not negative; the law's own chain asks it, every
	## division seeing non-negative operands, exact design D1). The rate is
	## the lesser conductivity over TICK_HZ * substeps, and a cell's
	## conductivity is its wall's conductivity_q or its slots' mean of
	## theirs, so it is not negative when no row is. The registry as a
	## substance table, built as the autoload builds it
	## (CellProps.from_substances over SUBSTANCE_PATHS, as
	## substance_data_viscosity_loaded builds it): every listed resource
	## loads, the table has a row for each and the empty row 0, and no row
	## of conductivity_q is below 0 (the rows below 0, by name, are none).
	## Break: a row with a negative conductivity (a substance authored at
	## -1_000_000 ppm added to the table: its name is listed).
	var registry := load("res://src/substance/substance_registry.gd")
	var paths: Array = registry.SUBSTANCE_PATHS
	var defs: Array = [null]
	var loaded := 0
	for path in paths:
		var d := load(path) as SubstanceDef
		if d != null:
			loaded += 1
		defs.append(d)
	var p := CellProps.from_substances(defs)
	var below := PackedStringArray()
	for id in range(p.size()):
		if p.conductivity_q[id] < 0:
			below.append(p.names[id])
	var ok := (paths.size() > 0 and loaded == paths.size() and p.size() == paths.size() + 1
		and p.conductivity_q.size() == p.size() and below == PackedStringArray())
	var msg := ("expected every one of the %d listed resources loaded, a table of %d rows and no row of "
		+ "conductivity_q below 0; got %d loaded, %d rows, below 0: %s") % [paths.size(), paths.size() + 1, loaded,
			p.size(), str(below)]
	return {"name": "substance_data_conductivities_not_negative", "pass": ok, "msg": msg}


static func _test_densities_not_negative() -> Dictionary:
	## A guard of data (pass-speed design 2026-12-28, 16.6; the round's
	## coverage audit, Task 9): three proofs of the round that a mutation
	## can be shown by no state lean on a density that is not negative.
	## Form F11 (GasAdvection._rise_column): the copy's test "no gas above"
	## (density[u] <= 0) dropped fails no test, because a field's density
	## and a parcel's weight are each a sum or a shift of density_q times a
	## figure not below 0, so with density[u] at 0 every weight is at least
	## 0 and every slot is skipped (Task 6, mutation 5); a row below 0 makes
	## a weight below 0 against a density of 0, which the mutation would
	## hand to mul_div as its divisor. In the same copy the lift's clamp
	## dropped fails no test, because behind the skip a slot's weight lies
	## from 0 up to the density above, so the quotient lies in 0 to ONE
	## (Task 6, mutation 7b); a row below 0 makes a weight below 0, a
	## quotient above ONE, and two such slots then part on the clamp. Form
	## F12 (PowderPass._speed_walk): the full test `mass >= rho` made `>`
	## fails no test, because at mass equal to rho the verdict's quotient
	## is 0 (Task 7, mutation 24a, as the controller's correction to its
	## record words it); a row below 0 lets a portion of density 0 meet a
	## full target that holds a powder of that row, so lighter, and
	## room-taking matter whose floored masses sum to exactly 0, where the
	## mutation divides by 0. The registry as a substance table, built as
	## the autoload builds it (CellProps.from_substances over
	## SUBSTANCE_PATHS, as substance_data_conductivities_not_negative builds
	## it): every listed resource loads, the table has a row for each and
	## the empty row 0, and no row of density_q is below 0 (the rows below
	## 0, by name, are none).
	## Break: a row with a negative density (a substance authored at
	## -1_000_000 ppm of density added to the table: its name is listed).
	var registry := load("res://src/substance/substance_registry.gd")
	var paths: Array = registry.SUBSTANCE_PATHS
	var defs: Array = [null]
	var loaded := 0
	for path in paths:
		var d := load(path) as SubstanceDef
		if d != null:
			loaded += 1
		defs.append(d)
	var p := CellProps.from_substances(defs)
	var below := PackedStringArray()
	for id in range(p.size()):
		if p.density_q[id] < 0:
			below.append(p.names[id])
	var ok := (paths.size() > 0 and loaded == paths.size() and p.size() == paths.size() + 1
		and p.density_q.size() == p.size() and below == PackedStringArray())
	var msg := ("expected every one of the %d listed resources loaded, a table of %d rows and no row of "
		+ "density_q below 0; got %d loaded, %d rows, below 0: %s") % [paths.size(), paths.size() + 1, loaded,
			p.size(), str(below)]
	return {"name": "substance_data_densities_not_negative", "pass": ok, "msg": msg}
