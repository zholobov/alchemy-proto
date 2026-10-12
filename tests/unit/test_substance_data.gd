class_name TestSubstanceData
extends RefCounted
## Unit tests for the piece-1 substance properties and resources (spec section 5).


static func run_tests() -> Array:
	return [
		_test_new_resources_load(),
		_test_water_latent_heat(),
		_test_defaults_on_old_resource(),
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
