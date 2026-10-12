class_name CellProps
extends RefCounted
## Per-substance properties as packed arrays indexed by substance id, so the
## passes never touch Resource objects in hot loops. Index 0 is the empty id.
## Ids match SubstanceRegistry ids when built with from_substances().

var names := PackedStringArray([""])
var phase := PackedInt32Array([0])
var density := PackedFloat32Array([0.0])
var heat_capacity := PackedFloat32Array([0.0])
var conductivity := PackedFloat32Array([0.0])
var support_strength := PackedFloat32Array([0.0])
var colors := PackedColorArray([Color.TRANSPARENT])
## Id of the substance named "Air", the atmosphere; 0 when absent.
var air_id: int = 0


func add(p_name: String, p_phase: int, p_density: float, p_heat_capacity: float,
		p_conductivity: float, p_support_strength: float = 10.0,
		p_color: Color = Color.WHITE) -> int:
	## Appends a substance and returns its id.
	names.append(p_name)
	phase.append(p_phase)
	density.append(p_density)
	heat_capacity.append(p_heat_capacity)
	conductivity.append(p_conductivity)
	support_strength.append(p_support_strength)
	colors.append(p_color)
	var id := names.size() - 1
	if p_name == "Air":
		air_id = id
	return id


func size() -> int:
	return names.size()


func id_of(p_name: String) -> int:
	## Id of the substance with this name, 0 when there is none.
	return maxi(names.find(p_name), 0)


static func from_substances(defs: Array) -> CellProps:
	## Builds props from a registry-style list whose index 0 is null; ids match
	## list indices. A null entry past index 0 becomes an empty substance.
	var props := CellProps.new()
	for i in range(1, defs.size()):
		var d := defs[i] as SubstanceDef
		if d == null:
			props.add("", 0, 0.0, 0.0, 0.0, 0.0, Color.TRANSPARENT)
			continue
		props.add(d.substance_name, d.phase, d.density, d.heat_capacity,
			d.conductivity_thermal, d.support_strength, d.base_color)
	return props
