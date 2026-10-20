class_name CellProps
extends RefCounted
## Per-substance properties as packed arrays indexed by substance id, so the
## passes never touch Resource objects in hot loops. Index 0 is the empty id.
## Ids match SubstanceRegistry ids when built with from_substances(). The
## float columns serve the float world and its test helpers through add()
## until Task 12; the `_q` columns serve the integer world and are filled by
## add_ppm(), which from_substances() uses.

var names := PackedStringArray([""])
var phase := PackedInt32Array([0])
var density := PackedFloat32Array([0.0])
var heat_capacity := PackedFloat32Array([0.0])
var conductivity := PackedFloat32Array([0.0])
var support_strength := PackedFloat32Array([0.0])
var colors := PackedColorArray([Color.TRANSPARENT])
## How freely gas passes through a packed cell of the substance: 1 fully, 0 sealed.
var permeability := PackedFloat32Array([0.0])
## The same five properties at the FRAC scale (FixedMath.FRAC_ONE is 1.0) for
## the integer world, from the ppm data by FixedMath.from_ppm; index 0 is the
## empty id.
var density_q := PackedInt64Array([0])
var heat_capacity_q := PackedInt64Array([0])
var conductivity_q := PackedInt64Array([0])
var support_strength_q := PackedInt64Array([0])
var permeability_q := PackedInt64Array([0])
## Id of the substance named "Air", the atmosphere; 0 when absent.
var air_id: int = 0


func add(p_name: String, p_phase: int, p_density: float, p_heat_capacity: float,
		p_conductivity: float, p_support_strength: float = 10.0,
		p_color: Color = Color.WHITE, p_permeability: float = 1.0) -> int:
	## Appends a substance and returns its id.
	names.append(p_name)
	phase.append(p_phase)
	density.append(p_density)
	heat_capacity.append(p_heat_capacity)
	conductivity.append(p_conductivity)
	support_strength.append(p_support_strength)
	colors.append(p_color)
	permeability.append(p_permeability)
	var id := names.size() - 1
	if p_name == "Air":
		air_id = id
	return id


func add_ppm(p_name: String, p_phase: int, p_density_ppm: int, p_heat_capacity_ppm: int,
		p_conductivity_ppm: int, p_support_strength_ppm: int, p_color: Color,
		p_permeability_ppm: int) -> int:
	## Appends a substance authored in parts per million (design 4.5) and
	## returns its id. The quanta columns hold FixedMath.from_ppm of each value
	## (FRAC scale, floor, integer arithmetic only); the float columns hold
	## ppm / 1e6 for the float world.
	var id := add(p_name, p_phase, float(p_density_ppm) / 1e6, float(p_heat_capacity_ppm) / 1e6,
		float(p_conductivity_ppm) / 1e6, float(p_support_strength_ppm) / 1e6, p_color,
		float(p_permeability_ppm) / 1e6)
	density_q.append(FixedMath.from_ppm(p_density_ppm))
	heat_capacity_q.append(FixedMath.from_ppm(p_heat_capacity_ppm))
	conductivity_q.append(FixedMath.from_ppm(p_conductivity_ppm))
	support_strength_q.append(FixedMath.from_ppm(p_support_strength_ppm))
	permeability_q.append(FixedMath.from_ppm(p_permeability_ppm))
	return id


func size() -> int:
	return names.size()


func id_of(p_name: String) -> int:
	## Id of the substance with this name, 0 when there is none.
	return maxi(names.find(p_name), 0)


static func from_substances(defs: Array) -> CellProps:
	## Builds props from a registry-style list whose index 0 is null; ids match
	## list indices. A null entry past index 0 becomes an empty substance. Reads
	## the integer fields, so no float touches the data on the way in.
	var props := CellProps.new()
	for i in range(1, defs.size()):
		var d := defs[i] as SubstanceDef
		if d == null:
			props.add_ppm("", 0, 0, 0, 0, 0, Color.TRANSPARENT, 0)
			continue
		props.add_ppm(d.substance_name, d.phase, d.density_ppm, d.heat_capacity_ppm,
			d.conductivity_thermal_ppm, d.support_strength_ppm, d.base_color, d.permeability_ppm)
	return props
