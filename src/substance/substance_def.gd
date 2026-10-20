class_name SubstanceDef
extends Resource
## Data definition for a substance. All substances are defined as .tres resources
## with these properties. Reactions emerge from property comparisons, not recipes.
##
## Every field the simulator reads is an integer in a declared human unit
## (exact arithmetic design 4.5), converted to its working scale by integer
## arithmetic at load:
## - ratios and fractions (`*_ppm`): parts per million of 1.0, water or 1.0
##   being 1_000_000;
## - temperatures (`*_mk`): millidegrees absolute, celsius * 1000 + 273_000;
##   a negative value means no threshold;
## - energies per unit mass and acidity (`*_milli`): thousandths of the energy
##   unit, or of a pH unit.
## The old float names remain as read-only getters at the end of this file for
## the legacy simulation; they are not exports, so data is authored once, in
## integers. Visual fields stay float; the renderer owns them.

enum Phase { SOLID, POWDER, LIQUID, GAS }

@export_group("Identity")
@export var substance_name: String = ""
@export var phase: Phase = Phase.POWDER

@export_group("Physical")
## Mass per unit volume, parts per million of water's. Drives buoyancy
## (Archimedes) in both the vapor sim and PIC/FLIP liquid sim: effective
## gravity = g × (1 - ambient_density / density), where ambient is AIR_DENSITY
## in VaporSim (gas behavior vs air) and also AIR_DENSITY in PIC/FLIP for now
## (liquids fall in an empty receptacle, not immersed in another liquid). Use
## real-world relative values: water=1_000_000, oil=800_000,
## mercury=13_500_000, steam=600, CO2≈2000, methane≈650. Air in our scale is
## 1200 (water is 1000× denser).
@export var density_ppm: int = 1_000_000
## For liquids, parts per million. Higher = thicker (honey > water).
@export var viscosity_ppm: int = 1_000_000
## PIC/FLIP blend factor used by pflip_g2p.glsl, parts per million. 1_000_000
## = pure FLIP (lively, preserves swirl), 0 = pure PIC (heavy, dissipative).
## 950_000 is a standard lively water; drop toward 700_000-850_000 for
## sluggish fluids like oil or tar.
@export_range(0, 1_000_000) var flip_ratio_ppm: int = 950_000

@export_group("Shape (SOLID phase only)")
## Polygon vertices in substance-local pixel coordinates, counter-
## clockwise. The rigid body's CollisionPolygon2D, visual, and fluid
## obstacle mask are all derived from this. Empty array falls back to
## the legacy 30×24 rectangle so existing substances keep working.
@export var polygon: PackedVector2Array = PackedVector2Array()

@export_group("Thermal")
## Temperature at which solid -> liquid, millidegrees absolute. Negative = no threshold.
@export var melting_point_mk: int = 1_273_000
## Temperature at which liquid -> gas, millidegrees absolute. Negative = no threshold.
@export var boiling_point_mk: int = 2_273_000
## Temperature at which it ignites, millidegrees absolute. Negative = non-flammable.
@export var flash_point_mk: int = -1
## How fast heat spreads through this, parts per million of 1.0.
@export var conductivity_thermal_ppm: int = 100_000
## Energy per unit mass per degree, parts per million of water's (spec section
## 5). The thermal mass of a portion is amount × density × heat_capacity.
@export var heat_capacity_ppm: int = 1_000_000
## Energy per unit mass to melt, released again when freezing, in thousandths
## of the energy unit. 0 = instant.
@export var latent_heat_fusion_milli: int = 0
## Energy per unit mass to boil, released again when condensing, in
## thousandths of the energy unit. 0 = instant.
@export var latent_heat_vaporisation_milli: int = 0

@export_group("Powder")
## Support factor of this powder as a medium for rigid bodies (spec 8.4), parts
## per million. Liquids use 1_000_000; a body sinks into powder until support
## equals its weight.
@export var support_strength_ppm: int = 10_000_000
## How freely gas passes through a packed cell of this powder, parts per
## million: 1_000_000 fully, 0 sealed.
@export var permeability_ppm: int = 1_000_000

@export_group("Flammability")
@export var flammability_ppm: int = 0  ## 0 = inert, 1_000_000 = extremely flammable.
@export var burn_rate_ppm: int = 0  ## How fast it burns, parts per million of 1.0.
## Heat released per unit mass burned, thousandths of the energy unit.
@export var energy_density_milli: int = 0
@export var burn_products: Array[Dictionary] = []  ## [{substance: "name", ratio: 0.5}]

@export_group("Reactivity")
## pH-like, thousandths of a pH unit: <7000 = acidic, >7000 = basic, 7000 = neutral.
@export var acidity_milli: int = 7000
@export var oxidizer_strength_ppm: int = 0  ## 0 to 1_000_000.
@export var reducer_strength_ppm: int = 0  ## 0 to 1_000_000.
@export var volatility_ppm: int = 0  ## How readily it becomes gas, 0 to 1_000_000.

@export_group("Electrical & Magnetic")
@export var conductivity_electric_ppm: int = 0  ## 0 = insulator, 1_000_000 = perfect conductor.
@export var magnetic_permeability_ppm: int = 0  ## 0 = non-magnetic, 1_000_000 = strongly magnetic.

@export_group("Visual")
@export var base_color: Color = Color.WHITE
@export var opacity: float = 1.0
@export var luminosity: float = 0.0  ## Light emission intensity. 0 = none.
@export var luminosity_color: Color = Color.WHITE
@export var glow_intensity: float = 0.0

## Legacy float views (design 4.5): the old names as read-only getters over the
## integer fields, in the old units, for the legacy simulation (src/simulation,
## src/fields, the receptacle, reaction_rules.gd, main.tscn, tests/gameplay)
## until plan 4 removes it. Not exports: no resource stores them and nothing
## assigns them. The cell world reads the integer fields.
var density: float:
	get:
		return _ratio(density_ppm)
var viscosity: float:
	get:
		return _ratio(viscosity_ppm)
var flip_ratio: float:
	get:
		return _ratio(flip_ratio_ppm)
var melting_point: float:
	get:
		return _celsius(melting_point_mk)
var boiling_point: float:
	get:
		return _celsius(boiling_point_mk)
var flash_point: float:
	get:
		return _celsius(flash_point_mk)
var conductivity_thermal: float:
	get:
		return _ratio(conductivity_thermal_ppm)
var heat_capacity: float:
	get:
		return _ratio(heat_capacity_ppm)
var latent_heat_fusion: float:
	get:
		return _per_thousand(latent_heat_fusion_milli)
var latent_heat_vaporisation: float:
	get:
		return _per_thousand(latent_heat_vaporisation_milli)
var support_strength: float:
	get:
		return _ratio(support_strength_ppm)
var permeability: float:
	get:
		return _ratio(permeability_ppm)
var flammability: float:
	get:
		return _ratio(flammability_ppm)
var burn_rate: float:
	get:
		return _ratio(burn_rate_ppm)
var energy_density: float:
	get:
		return _per_thousand(energy_density_milli)
var acidity: float:
	get:
		return _per_thousand(acidity_milli)
var oxidizer_strength: float:
	get:
		return _ratio(oxidizer_strength_ppm)
var reducer_strength: float:
	get:
		return _ratio(reducer_strength_ppm)
var volatility: float:
	get:
		return _ratio(volatility_ppm)
var conductivity_electric: float:
	get:
		return _ratio(conductivity_electric_ppm)
var magnetic_permeability: float:
	get:
		return _ratio(magnetic_permeability_ppm)


## A parts-per-million field as the legacy float ratio.
static func _ratio(ppm: int) -> float:
	return float(ppm) / 1e6


## A millidegree-absolute field as the legacy float in degrees Celsius; -1.0
## for a negative value (no threshold), which the legacy rules test with `> 0`.
static func _celsius(mk: int) -> float:
	if mk < 0:
		return -1.0
	return float(mk) / 1000.0 - 273.0


## A thousandths field as the legacy float.
static func _per_thousand(milli: int) -> float:
	return float(milli) / 1000.0
