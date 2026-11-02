class_name CellProps
extends RefCounted
## Per-substance properties as packed arrays indexed by substance id, so the
## passes never touch Resource objects in hot loops. Index 0 is the empty id.
## Ids match SubstanceRegistry ids when built with from_substances(). Every
## simulated property is an integer at the FRAC scale (FixedMath.FRAC_ONE is
## 1.0), filled by add_ppm() from parts per million through
## FixedMath.from_ppm (exact arithmetic design 4.5); the colours are display
## data for the renderer. Every column has one entry per id, names.size().

var names := PackedStringArray([""])
var phase := PackedInt32Array([0])
var colors := PackedColorArray([Color.TRANSPARENT])
## FRAC: density as a ratio to water.
var density_q := PackedInt64Array([0])
## FRAC: heat capacity as a ratio to water's.
var heat_capacity_q := PackedInt64Array([0])
## FRAC: thermal conductivity as a ratio.
var conductivity_q := PackedInt64Array([0])
## FRAC: the powder support factor for bodies.
var support_strength_q := PackedInt64Array([0])
## FRAC: how freely gas passes through a packed cell of the substance,
## FRAC_ONE fully, 0 sealed.
var permeability_q := PackedInt64Array([0])
## FRAC: the substance's viscosity as the resource authors it (liquids
## design 2026-11-02, 6.5; ruling R6 of 2026-11-02): the rate the liquid
## solver's stage 11 diffuses face velocity by, weighed over KIND_LIQUID
## particles only, so a non-liquid's value never damps anything and the
## data stays as authored. The registry's solids and powders carry the
## SubstanceDef default of 1_000_000 ppm (FRAC_ONE), air 20_000, steam
## 50_000; the unit fixture leaves every non-liquid at the parameter's 0.
var viscosity_q := PackedInt64Array([0])
## Id of the substance named "Air", the atmosphere; 0 when absent.
var air_id: int = 0


func add_ppm(p_name: String, p_phase: int, p_density_ppm: int, p_heat_capacity_ppm: int,
		p_conductivity_ppm: int, p_support_strength_ppm: int, p_color: Color,
		p_permeability_ppm: int, p_viscosity_ppm: int = 0) -> int:
	## Appends a substance authored in parts per million (design 4.5) and
	## returns its id. Each quanta column holds FixedMath.from_ppm of its
	## value (FRAC scale, floor, integer arithmetic only); every column grows
	## by one, so all stay the size of names. The viscosity comes last and
	## defaults to 0, so a caller that authors none passes nothing (the unit
	## fixture's non-liquids); from_substances passes every resource's value.
	names.append(p_name)
	phase.append(p_phase)
	colors.append(p_color)
	density_q.append(FixedMath.from_ppm(p_density_ppm))
	heat_capacity_q.append(FixedMath.from_ppm(p_heat_capacity_ppm))
	conductivity_q.append(FixedMath.from_ppm(p_conductivity_ppm))
	support_strength_q.append(FixedMath.from_ppm(p_support_strength_ppm))
	permeability_q.append(FixedMath.from_ppm(p_permeability_ppm))
	viscosity_q.append(FixedMath.from_ppm(p_viscosity_ppm))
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
	## list indices. A null entry past index 0 becomes an empty substance. Reads
	## the integer fields, so no float touches the data on the way in.
	var props := CellProps.new()
	for i in range(1, defs.size()):
		var d := defs[i] as SubstanceDef
		if d == null:
			props.add_ppm("", 0, 0, 0, 0, 0, Color.TRANSPARENT, 0, 0)
			continue
		props.add_ppm(d.substance_name, d.phase, d.density_ppm, d.heat_capacity_ppm,
			d.conductivity_thermal_ppm, d.support_strength_ppm, d.base_color, d.permeability_ppm,
			d.viscosity_ppm)
	return props
