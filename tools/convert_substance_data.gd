extends SceneTree
## One-off conversion of data/substances/*.tres from the float fields of the
## old SubstanceDef to the integer fields of the exact arithmetic design
## (section 4.5). Run once from the project root:
##   godot --path . --headless --script tools/convert_substance_data.gd
## Each file listed in SubstanceRegistry.SUBSTANCE_PATHS is rewritten in place
## as text: every `key = value` line of its [resource] section whose key is a
## converted float field becomes the integer key in its declared unit, and
## every other line (the gd_resource header, ext_resource, script, name,
## phase, polygon, burn_products, colours and the visual floats) is kept
## verbatim. This script may use floats: it is the only place a float touches
## substance data, and it stays in the repo for provenance. A second run
## changes nothing, since the float keys are gone.

const REGISTRY := preload("res://src/substance/substance_registry.gd")

## Ratios and fractions: parts per million of 1.0, round(value * 1e6).
const PPM_FIELDS: Array[String] = [
	"density", "viscosity", "flip_ratio", "conductivity_thermal", "heat_capacity",
	"support_strength", "permeability", "flammability", "burn_rate", "oxidizer_strength",
	"reducer_strength", "volatility", "conductivity_electric", "magnetic_permeability",
]
## Temperatures: millidegrees absolute, round(celsius * 1000) + 273_000. A
## value below -273 C lies below absolute zero and cannot be a threshold, so
## it becomes -1 (no threshold). The flash point's legacy sentinel is -1.0
## for non-flammable, and the legacy rule ignites only when flash_point > 0
## (reaction_rules.gd), so a flash point at or below 0 C is also -1.
const TEMPERATURE_FIELDS: Array[String] = ["melting_point", "boiling_point", "flash_point"]
## Energies per unit mass and acidity: thousandths, round(value * 1000).
const MILLI_FIELDS: Array[String] = [
	"latent_heat_fusion", "latent_heat_vaporisation", "energy_density", "acidity",
]

const PPM := 1_000_000.0
const MILLI := 1000.0
const ABSOLUTE_ZERO_C := -273.0
const ABSOLUTE_OFFSET_MK := 273_000
const NO_THRESHOLD := -1

var _failed := false


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	for path in REGISTRY.SUBSTANCE_PATHS:
		_convert_file(path)
	quit(1 if _failed else 0)


func _convert_file(path: String) -> void:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("cannot read %s" % path)
		_failed = true
		return
	var lines := text.split("\n")
	var in_resource := false
	var converted := 0
	for i in lines.size():
		var line := lines[i]
		if line.begins_with("["):
			in_resource = line == "[resource]"
			continue
		var eq := line.find(" = ")
		if not in_resource or eq < 0:
			continue
		var key := line.substr(0, eq)
		var value := line.substr(eq + 3)
		var new_line := _convert_line(path, key, value)
		if new_line.is_empty():
			continue
		lines[i] = new_line
		converted += 1
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("cannot write %s" % path)
		_failed = true
		return
	file.store_string("\n".join(lines))
	file.close()
	print("%s: %d keys converted" % [path, converted])


## The integer `key = value` line for a converted float field, or "" when
## the key is not one (the line is kept as it is).
func _convert_line(path: String, key: String, value: String) -> String:
	var is_ppm := PPM_FIELDS.has(key)
	var is_temperature := TEMPERATURE_FIELDS.has(key)
	var is_milli := MILLI_FIELDS.has(key)
	if not (is_ppm or is_temperature or is_milli):
		return ""
	if not value.is_valid_float():
		push_error("%s: %s = %s is not a float" % [path, key, value])
		_failed = true
		return ""
	var v := value.to_float()
	if is_ppm:
		return "%s_ppm = %d" % [key, roundi(v * PPM)]
	if is_temperature:
		return "%s_mk = %d" % [key, _millidegrees(key, v)]
	return "%s_milli = %d" % [key, roundi(v * MILLI)]


func _millidegrees(key: String, celsius: float) -> int:
	if celsius < ABSOLUTE_ZERO_C:
		return NO_THRESHOLD
	if key == "flash_point" and celsius <= 0.0:
		return NO_THRESHOLD
	return roundi(celsius * MILLI) + ABSOLUTE_OFFSET_MK
