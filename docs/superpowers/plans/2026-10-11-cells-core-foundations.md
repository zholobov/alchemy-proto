# Cell World Foundations Implementation Plan (piece 1, plan 1 of 4)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the cell world of the coarse-grid core as a standalone sandbox scene: packed-array cells with portions, the vessel mask, chunk sleeping, the heat, powder and gas passes, a synchronous 10 Hz tick, the composition renderer, the inspector, and unit tests for all of it.

**Architecture:** Everything lives in `src/cells/`, one class per file, as pure functions over packed arrays with no scene access, so plan 4 can run the same code on a worker thread. The sandbox scene wires the classes together, ticks every sixth physics frame and draws through one canvas shader. No liquid solver and no bodies yet: the powder and gas passes already emit the spawn requests that plan 2 will hand to the solver.

**Tech Stack:** Godot 4.6.2, GDScript, canvas shaders, the headless unit runner `tests/unit/run_unit_tests.gd`.

**Spec:** `docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md`, sections 4, 5, 6.1, 6.5, 6.7, 7, 10.2 (synchronous), 11, 13.1, 14. Plan 2 covers the liquid bridge, erosion, sediment and chemistry (sections 6.3, 6.6, 7.4, 7.5, 9, 13.2), plan 3 the cell bodies (6.2, 8), plan 4 integration, the worker thread, dispensing, removals and the perf gate (10, 12, 13.3, 15).

**Coverage rule (user requirement, 2026-10-12):** every feature of the simulation is unit tested — reactions, heat transfer, every pass and every interaction. Task 13 closes this plan with a rule-by-rule audit against the spec (`tests/COVERAGE.md`); plans 2 to 4 each end with the same audit, and plan 2 carries one test per reaction rule and phase change plus the substance-pair interaction matrix (spec 13.1).

## Global Constraints

- GDScript only. No C++, no C#.
- Never use `@warning_ignore`. Fix the root cause: `int(float(a) / float(b))` instead of integer division, `p_` prefixes for parameters that would shadow a member, `_` prefixes for unused parameters. A script with a warning is not done.
- Tabs for indentation, `class_name` on every class, `##` doc comments, typed variables, as in `src/`.
- One class per file, one responsibility per class.
- Cells are the unit: speeds in cells per second, rates per second, every rule scaled by `CellWorld.TICK_DT`.
- Behaviour comes from generic laws and substance data. No situation-specific rules.
- Substances are data: new substances are `.tres` files appended to `SubstanceRegistry.SUBSTANCE_PATHS`, never inserted, so existing ids stay stable.
- Before running anything, import so new `class_name`s and `.uid` files exist: `godot --headless --import --path .`
- Unit tests: `godot --path . --headless --script tests/unit/run_unit_tests.gd`. A test file that fails to parse is skipped silently by the runner, so a missing suite in the output means a parse error: read the console.
- Sandbox: `godot --path . src/cells/cells_sandbox.tscn`. "Build and run" means import and launch. Never kill a running game. No test suite runs unless asked.
- Commit after every task with the trailer below. Never push unless asked. Commit the `.uid` files the import generates next to new scripts.
- Branch: `feature/cells-core`, created from `experiment/blocky-grid` after the spec and this plan are committed there.

Commit trailer, on every commit:

```
Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV
```

## Review Focus

1. A seventh distinct portion arriving in a full cell: nothing crashes, no amount goes negative, the overflow is counted so the tick can log it. Test in Task 3.
2. Powder on the bottom row and in the edge columns: no out-of-range index, the grain slides only inward, amount is conserved. Test in Task 7.
3. A hot cell next to an empty cell (no gas at all, thermal mass at the floor): temperatures stay finite and nothing is transferred into the void. Test in Task 6.
4. Gas dust: quantities below one millionth must be compacted away, or slots fill with dust and real portions overflow. Test in Task 8.
5. World sizes that are not multiples of the chunk size: the last chunk column and row are partial and every cell maps to a valid chunk. Test in Task 5.

## File Structure

| file | responsibility |
|---|---|
| `src/substance/substance_def.gd` (modify) | four new exported properties |
| `src/substance/substance_registry.gd` (modify) | three new resource paths appended |
| `data/substances/air.tres`, `sand.tres`, `lead.tres` (create); `water.tres`, `steam.tres`, `ice.tres`, `iron_ingot.tres` (modify) | substance data |
| `src/cells/cell_props.gd` | per-substance properties as packed arrays indexed by id |
| `src/cells/cell_world.gd` | constants, arrays, portion add/merge/compact, room, thermal mass, energy-carrying moves |
| `src/cells/vessel.gd` | static mask: walls, open interior, sky cells, burner cells, boundary cells |
| `src/cells/chunk_sleep.gd` | chunk changed/active flags |
| `src/cells/heat_pass.gd` | conduction, burner, boundary relaxation, heat activity |
| `src/cells/powder_pass.gd` | powder movement, gas back-flow, lighter swap, liquid handoff requests, settled flags |
| `src/cells/gas_pass.gd` | pressure, buoyancy, diffusion, trapped-gas requests, open sky |
| `src/cells/cell_tick.gd` | tick order, seeding, timings, messages |
| `src/cells/cell_renderer.gd`, `src/cells/cell_compose.gdshader` | cell layer encoding, palette, composition shader |
| `src/cells/cell_inspector.gd` | hover panel text |
| `src/cells/cells_sandbox.gd`, `cells_sandbox.tscn` | the runnable scene |
| `src/debug/perf_monitor.gd` (modify) | `report()` for timings measured elsewhere |
| `tests/unit/cell_test_helpers.gd` | shared fixtures: props, worlds, totals |
| `tests/unit/test_substance_data.gd`, `test_cell_props.gd`, `test_cell_world.gd`, `test_vessel.gd`, `test_chunk_sleep.gd`, `test_heat_pass.gd`, `test_powder_pass.gd`, `test_gas_pass.gd`, `test_cell_tick.gd`, `test_cell_renderer.gd`, `test_cell_inspector.gd` | unit suites |
| `tests/COVERAGE.md` | the spec-rule-to-test matrix (Task 13), extended by every later plan |

Test conventions (from `tests/unit/test_polygon_rasterizer.gd`): a suite is a `RefCounted` script with `static func run_tests() -> Array` returning `{"name": String, "pass": bool, "msg": String}` dictionaries, one per test. The runner discovers `tests/unit/test_*.gd`.

---

### Task 1: Substance properties and resources

**Files:**
- Modify: `src/substance/substance_def.gd`
- Modify: `src/substance/substance_registry.gd:16-33`
- Create: `data/substances/air.tres`, `data/substances/sand.tres`, `data/substances/lead.tres`
- Modify: `data/substances/water.tres`, `data/substances/steam.tres`, `data/substances/ice.tres`, `data/substances/iron_ingot.tres`
- Test: `tests/unit/test_substance_data.gd`

**Interfaces:**
- Produces: `SubstanceDef.heat_capacity: float`, `latent_heat_fusion: float`, `latent_heat_vaporisation: float`, `support_strength: float`; registry ids 17 `Air`, 18 `Sand`, 19 `Lead` (appended after `Wood`).

- [ ] **Step 1: Write the failing test**

Create `tests/unit/test_substance_data.gd`:

```gdscript
class_name TestSubstanceData
extends RefCounted
## Unit tests for the piece-1 substance properties and resources (spec section 5).


static func run_tests() -> Array:
	return [
		_test_new_resources_load(),
		_test_water_latent_heat(),
		_test_defaults_on_old_resource(),
	]


static func _test_new_resources_load() -> Dictionary:
	var air := load("res://data/substances/air.tres") as SubstanceDef
	var sand := load("res://data/substances/sand.tres") as SubstanceDef
	var lead := load("res://data/substances/lead.tres") as SubstanceDef
	var ok := air != null and sand != null and lead != null
	if ok:
		ok = (air.phase == SubstanceDef.Phase.GAS and is_equal_approx(air.density, 0.0012)
			and is_equal_approx(air.heat_capacity, 0.24)
			and sand.phase == SubstanceDef.Phase.POWDER and is_equal_approx(sand.density, 2.5)
			and lead.phase == SubstanceDef.Phase.SOLID and is_equal_approx(lead.density, 11.3))
	return {"name": "new_resources_load", "pass": ok, "msg": "air, sand, lead load with spec values"}


static func _test_water_latent_heat() -> Dictionary:
	var water := load("res://data/substances/water.tres") as SubstanceDef
	var ok := (water != null and is_equal_approx(water.latent_heat_vaporisation, 540.0)
		and is_equal_approx(water.latent_heat_fusion, 80.0)
		and is_equal_approx(water.heat_capacity, 1.0))
	return {"name": "water_latent_heat", "pass": ok, "msg": "water has L_v 540, L_f 80, c 1"}


static func _test_defaults_on_old_resource() -> Dictionary:
	var oil := load("res://data/substances/oil.tres") as SubstanceDef
	var ok := (oil != null and is_equal_approx(oil.heat_capacity, 1.0)
		and is_equal_approx(oil.support_strength, 10.0)
		and is_equal_approx(oil.latent_heat_fusion, 0.0))
	return {"name": "defaults_on_old_resource", "pass": ok, "msg": "untouched resources get the defaults"}
```

- [ ] **Step 2: Run it to verify it fails**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: the three `test_substance_data` entries print `[FAIL]` (the new resources do not exist and `heat_capacity` is not a property).

- [ ] **Step 3: Add the properties to `SubstanceDef`**

In `src/substance/substance_def.gd`, after the line `@export var conductivity_thermal: float = 0.1  ## How fast heat spreads through this. 0-1.` add:

```gdscript
## Energy per unit mass per degree (spec section 5). The thermal mass of a
## portion is amount × density × heat_capacity.
@export var heat_capacity: float = 1.0
## Energy per unit mass to melt, released again when freezing. 0 = instant.
@export var latent_heat_fusion: float = 0.0
## Energy per unit mass to boil, released again when condensing. 0 = instant.
@export var latent_heat_vaporisation: float = 0.0

@export_group("Powder")
## Support factor of this powder as a medium for rigid bodies (spec 8.4).
## Liquids use 1; a body sinks into powder until support equals its weight.
@export var support_strength: float = 10.0
```

- [ ] **Step 4: Create the three resources**

`data/substances/air.tres`:

```
[gd_resource type="Resource" script_class="SubstanceDef" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/substance/substance_def.gd" id="1"]

[resource]
script = ExtResource("1")
substance_name = "Air"
phase = 3
density = 0.0012
viscosity = 0.02
melting_point = -300.0
boiling_point = -200.0
flash_point = -1.0
conductivity_thermal = 0.02
heat_capacity = 0.24
flammability = 0.0
burn_rate = 0.0
energy_density = 0.0
burn_products = []
acidity = 7.0
oxidizer_strength = 0.2
reducer_strength = 0.0
volatility = 1.0
conductivity_electric = 0.0
magnetic_permeability = 0.0
base_color = Color(0.75, 0.8, 0.9, 1)
opacity = 0.0
luminosity = 0.0
luminosity_color = Color(1, 1, 1, 1)
glow_intensity = 0.0
```

`data/substances/sand.tres`:

```
[gd_resource type="Resource" script_class="SubstanceDef" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/substance/substance_def.gd" id="1"]

[resource]
script = ExtResource("1")
substance_name = "Sand"
phase = 1
density = 2.5
viscosity = 1.0
melting_point = 1700.0
boiling_point = 3000.0
flash_point = -1.0
conductivity_thermal = 0.3
heat_capacity = 0.2
support_strength = 10.0
flammability = 0.0
burn_rate = 0.0
energy_density = 0.0
burn_products = []
acidity = 7.0
oxidizer_strength = 0.0
reducer_strength = 0.0
volatility = 0.0
conductivity_electric = 0.0
magnetic_permeability = 0.0
base_color = Color(0.85, 0.75, 0.45, 1)
opacity = 1.0
luminosity = 0.0
luminosity_color = Color(1, 1, 1, 1)
glow_intensity = 0.0
```

`data/substances/lead.tres`:

```
[gd_resource type="Resource" script_class="SubstanceDef" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/substance/substance_def.gd" id="1"]

[resource]
script = ExtResource("1")
substance_name = "Lead"
phase = 0
density = 11.3
viscosity = 1.0
melting_point = 327.0
boiling_point = 1750.0
flash_point = -1.0
conductivity_thermal = 0.7
heat_capacity = 0.03
flammability = 0.0
burn_rate = 0.0
energy_density = 0.0
burn_products = []
acidity = 7.0
oxidizer_strength = 0.0
reducer_strength = 0.1
volatility = 0.0
conductivity_electric = 0.3
magnetic_permeability = 0.0
base_color = Color(0.35, 0.35, 0.4, 1)
opacity = 1.0
luminosity = 0.0
luminosity_color = Color(1, 1, 1, 1)
glow_intensity = 0.0
```

- [ ] **Step 5: Add thermal values to the existing resources**

Insert these lines after the `conductivity_thermal = ...` line of each file:

- `water.tres`: `heat_capacity = 1.0`, `latent_heat_fusion = 80.0`, `latent_heat_vaporisation = 540.0`
- `steam.tres`: `heat_capacity = 0.5`, `latent_heat_vaporisation = 540.0`
- `ice.tres`: `heat_capacity = 0.5`, `latent_heat_fusion = 80.0`
- `iron_ingot.tres`: `heat_capacity = 0.11`

- [ ] **Step 6: Register the resources**

In `src/substance/substance_registry.gd`, append to `SUBSTANCE_PATHS` after `"res://data/substances/wood.tres",`:

```gdscript
	"res://data/substances/air.tres",
	"res://data/substances/sand.tres",
	"res://data/substances/lead.tres",
```

- [ ] **Step 7: Run the tests to verify they pass**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: `[PASS] new_resources_load`, `[PASS] water_latent_heat`, `[PASS] defaults_on_old_resource`, and no new warnings in the console.

- [ ] **Step 8: Commit**

```bash
git add src/substance data/substances tests/unit/test_substance_data.gd tests/unit/test_substance_data.gd.uid
git commit -m "feat(substance): heat capacity, latent heats, support strength; add air, sand, lead

Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV"
```

---

### Task 2: CellProps

**Files:**
- Create: `src/cells/cell_props.gd`
- Create: `tests/unit/cell_test_helpers.gd`
- Test: `tests/unit/test_cell_props.gd`

**Interfaces:**
- Produces: `CellProps` with `names: PackedStringArray`, `phase: PackedInt32Array`, `density`, `heat_capacity`, `conductivity`, `support_strength: PackedFloat32Array`, `colors: PackedColorArray`, `air_id: int`; `add(name, phase, density, heat_capacity, conductivity, support_strength = 10.0, color = Color.WHITE) -> int`, `size() -> int`, `id_of(name) -> int` (0 when missing), `static from_substances(defs: Array) -> CellProps`.
- Produces: `CellTestHelpers.make_props()` with ids `AIR` 1, `SAND` 2, `ASH` 3, `WATER` 4, `STEAM` 5, `IRON` 6, and `CellTestHelpers.result(name, ok, msg)`.

- [ ] **Step 1: Write the helper and the failing test**

Create `tests/unit/cell_test_helpers.gd`:

```gdscript
class_name CellTestHelpers
extends RefCounted
## Shared fixtures for the cell-world unit tests. Not a suite: no test_ prefix.

const AIR := 1
const SAND := 2
const ASH := 3
const WATER := 4
const STEAM := 5
const IRON := 6


static func make_props() -> CellProps:
	## Ids: 1 air, 2 sand, 3 ash, 4 water, 5 steam, 6 iron.
	var p := CellProps.new()
	p.add("Air", SubstanceDef.Phase.GAS, 0.0012, 0.24, 0.02, 0.0, Color(0.8, 0.8, 0.9))
	p.add("Sand", SubstanceDef.Phase.POWDER, 2.5, 0.2, 0.3, 10.0, Color(0.85, 0.75, 0.45))
	p.add("Ash", SubstanceDef.Phase.POWDER, 0.5, 0.2, 0.1, 10.0, Color(0.4, 0.4, 0.4))
	p.add("Water", SubstanceDef.Phase.LIQUID, 1.0, 1.0, 0.6, 1.0, Color(0.2, 0.5, 0.9))
	p.add("Steam", SubstanceDef.Phase.GAS, 0.0006, 0.5, 0.02, 0.0, Color(0.9, 0.9, 0.95))
	p.add("Iron", SubstanceDef.Phase.SOLID, 7.87, 0.11, 80.0, 10.0, Color(0.5, 0.5, 0.55))
	return p


static func result(test_name: String, ok: bool, msg: String) -> Dictionary:
	return {"name": test_name, "pass": ok, "msg": msg}


static func near(a: float, b: float, tol: float) -> bool:
	return absf(a - b) <= tol
```

Create `tests/unit/test_cell_props.gd`:

```gdscript
class_name TestCellProps
extends RefCounted
## Unit tests for CellProps.

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_ids_and_lookup(),
		_test_from_substances_keeps_registry_ids(),
	]


static func _test_ids_and_lookup() -> Dictionary:
	var p := H.make_props()
	var ok := (p.size() == 7 and p.id_of("Sand") == H.SAND and p.id_of("Nothing") == 0
		and p.air_id == H.AIR and is_equal_approx(p.density[H.SAND], 2.5)
		and is_equal_approx(p.heat_capacity[H.IRON], 0.11)
		and p.phase[H.STEAM] == SubstanceDef.Phase.GAS
		and is_equal_approx(p.support_strength[H.WATER], 1.0))
	return H.result("props_ids_and_lookup", ok, "ids are sequential from 1, lookups by name")


static func _test_from_substances_keeps_registry_ids() -> Dictionary:
	var water := load("res://data/substances/water.tres") as SubstanceDef
	var air := load("res://data/substances/air.tres") as SubstanceDef
	var p := CellProps.from_substances([null, water, air])
	var ok := (p.size() == 3 and p.names[1] == "Water" and p.names[2] == "Air" and p.air_id == 2
		and is_equal_approx(p.density[2], 0.0012) and is_equal_approx(p.conductivity[1], 0.6)
		and p.colors[1].is_equal_approx(water.base_color))
	return H.result("props_from_substances", ok, "registry index i becomes props id i")
```

- [ ] **Step 2: Run it to verify it fails**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: parser errors naming `CellProps` in the console and no `props_` entries in the results.

- [ ] **Step 3: Write `CellProps`**

Create `src/cells/cell_props.gd`:

```gdscript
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
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: `[PASS] props_ids_and_lookup`, `[PASS] props_from_substances`.

- [ ] **Step 5: Commit**

```bash
git add src/cells tests/unit/cell_test_helpers.gd tests/unit/cell_test_helpers.gd.uid tests/unit/test_cell_props.gd tests/unit/test_cell_props.gd.uid
git commit -m "feat(cells): CellProps packed per-substance properties

Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV"
```

---

### Task 3: CellWorld

**Files:**
- Create: `src/cells/cell_world.gd`
- Modify: `tests/unit/cell_test_helpers.gd` (add `total_amount`, `total_energy`)
- Test: `tests/unit/test_cell_world.gd`

**Interfaces:**
- Produces: `CellWorld` constants `W`, `H`, `CELL_PX`, `SLOTS`, `STAMP_SLOTS`, `CHUNK`, `TICK_DT`, `PARTICLES_PER_CELL`, `OWNER_NONE/POWDER/GAS/LIQUID/BODY_BASE`, `MASK_OPEN/WALL/SKY`, `KIND_LIQUID/GAS/SEDIMENT`, `M_MIN`, `T_AMBIENT`, `AMOUNT_EPS`; arrays from spec 4.2; `spawn_requests: Array[Dictionary]`, `overflow_count: int`, `remainders: Dictionary`.
- Methods: `idx(x, y)`, `cell_x(cell)`, `cell_y(cell)`, `in_bounds(x, y)`, `find_portion(cell, sub, own, solv = -1) -> int`, `add_portion(cell, sub, amt, own, solv = -1) -> int`, `add_with_energy(cell, sub, amt, own, t, props) -> int`, `move_amount(src, s, dst, m, props) -> int`, `compact(cell)`, `is_room_taking(i)`, `room(cell)`, `gas_quantity(cell)`, `owner_amount(cell, own)`, `powder_amount(cell)`, `liquid_amount(cell)`, `body_coverage(cell)`, `room_taking_density(cell, props)`, `thermal_mass(cell, props)` (floored at `M_MIN`), `thermal_mass_raw(cell, props)`, `conductivity_of(cell, props)`, `begin_tick()`.

- [ ] **Step 1: Write the failing test**

Append to `tests/unit/cell_test_helpers.gd`:

```gdscript
static func total_amount(world: CellWorld, sub: int) -> float:
	var t := 0.0
	for i in range(world.cell_count * CellWorld.SLOTS):
		if world.substance[i] == sub:
			t += world.amount[i]
	return t


static func total_energy(world: CellWorld, props: CellProps) -> float:
	## Energy of every cell that holds matter; an empty open cell has none.
	var e := 0.0
	for cell in range(world.cell_count):
		if world.count[cell] == 0 and world.mask[cell] != CellWorld.MASK_WALL:
			continue
		e += world.thermal_mass_raw(cell, props) * world.temperature[cell]
	return e
```

Create `tests/unit/test_cell_world.gd`:

```gdscript
class_name TestCellWorld
extends RefCounted
## Unit tests for CellWorld portions, room, thermal mass and moves (spec 4, 7.1).

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_arrays_sized(),
		_test_add_merges_same_key(),
		_test_room_and_queries(),
		_test_overflow_counted_not_crashing(),
		_test_compact_drops_empty_and_orphans(),
		_test_thermal_mass(),
		_test_move_carries_energy(),
		_test_move_mixes_temperatures(),
		_test_move_never_overdraws(),
	]


static func _test_arrays_sized() -> Dictionary:
	var w := CellWorld.new(8, 8)
	var ok := (w.cell_count == 64 and w.substance.size() == 64 * CellWorld.SLOTS
		and w.count.size() == 64 and w.solvent[5] == -1
		and is_equal_approx(w.temperature[63], CellWorld.T_AMBIENT)
		and w.mask[0] == CellWorld.MASK_OPEN and w.idx(3, 2) == 19
		and w.cell_x(19) == 3 and w.cell_y(19) == 2 and not w.in_bounds(8, 0))
	return H.result("world_arrays_sized", ok, "arrays sized for 8x8, defaults set")


static func _test_add_merges_same_key() -> Dictionary:
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	var s0 := w.add_portion(c, H.SAND, 0.3, CellWorld.OWNER_POWDER)
	var s1 := w.add_portion(c, H.SAND, 0.2, CellWorld.OWNER_POWDER)
	var s2 := w.add_portion(c, H.SAND, 0.1, CellWorld.OWNER_BODY_BASE)
	var ok := (s0 == 0 and s1 == 0 and s2 == 1 and w.count[c] == 2
		and is_equal_approx(w.amount[c * CellWorld.SLOTS], 0.5)
		and w.find_portion(c, H.SAND, CellWorld.OWNER_BODY_BASE) == 1
		and w.find_portion(c, H.ASH, CellWorld.OWNER_POWDER) == -1)
	return H.result("world_add_merges_same_key", ok, "same substance+owner merges, other owner is a new slot")


static func _test_room_and_queries() -> Dictionary:
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(1, 1)
	w.add_portion(c, H.SAND, 0.4, CellWorld.OWNER_POWDER)
	var water := w.add_portion(c, H.WATER, 0.3, CellWorld.OWNER_LIQUID)
	w.add_portion(c, H.AIR, 1.0, CellWorld.OWNER_GAS)
	w.add_portion(c, H.ASH, 0.05, CellWorld.OWNER_LIQUID, water)
	var ok := (H.near(w.room(c), 0.3, 1e-6) and is_equal_approx(w.gas_quantity(c), 1.0)
		and is_equal_approx(w.powder_amount(c), 0.4) and is_equal_approx(w.liquid_amount(c), 0.3)
		and is_equal_approx(w.body_coverage(c), 0.0)
		and H.near(w.room_taking_density(c, p), 0.4 * 2.5 + 0.3, 1e-6))
	w.mask[c] = CellWorld.MASK_WALL
	ok = ok and is_equal_approx(w.room(c), 0.0)
	return H.result("world_room_and_queries", ok, "gas and dissolved take no room; walls have none")


static func _test_overflow_counted_not_crashing() -> Dictionary:
	var w := CellWorld.new(4, 4)
	var c := w.idx(0, 0)
	for sub in range(1, CellWorld.SLOTS + 1):
		w.add_portion(c, sub, 0.1, CellWorld.OWNER_POWDER)
	var extra := w.add_portion(c, 99, 0.1, CellWorld.OWNER_POWDER)
	var ok := extra == -1 and w.overflow_count == 1 and w.count[c] == CellWorld.SLOTS
	for s in range(CellWorld.SLOTS):
		ok = ok and w.amount[c * CellWorld.SLOTS + s] >= 0.0
	w.begin_tick()
	ok = ok and w.overflow_count == 0
	return H.result("world_overflow_counted", ok, "seventh portion refused, counted, reset by begin_tick")


static func _test_compact_drops_empty_and_orphans() -> Dictionary:
	var w := CellWorld.new(4, 4)
	var c := w.idx(0, 0)
	w.add_portion(c, H.SAND, 0.2, CellWorld.OWNER_POWDER)
	var water := w.add_portion(c, H.WATER, 0.0, CellWorld.OWNER_LIQUID)
	w.add_portion(c, H.ASH, 0.1, CellWorld.OWNER_LIQUID, water)
	var oil_like := w.add_portion(c, H.STEAM, 0.5, CellWorld.OWNER_GAS)
	w.add_portion(c, H.ASH, 0.1, CellWorld.OWNER_GAS, oil_like)
	w.compact(c)
	var ok := w.count[c] == 3
	ok = ok and w.find_portion(c, H.SAND, CellWorld.OWNER_POWDER) == 0
	var steam_slot := w.find_portion(c, H.STEAM, CellWorld.OWNER_GAS)
	ok = ok and steam_slot == 1
	ok = ok and w.find_portion(c, H.ASH, CellWorld.OWNER_GAS, steam_slot) == 2
	ok = ok and w.find_portion(c, H.WATER, CellWorld.OWNER_LIQUID) == -1
	return H.result("world_compact", ok, "empty solvent and its solute dropped, surviving solute re-pointed")


static func _test_thermal_mass() -> Dictionary:
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(0, 0)
	var empty_ok := is_equal_approx(w.thermal_mass(c, p), CellWorld.M_MIN)
	w.add_portion(c, H.SAND, 1.0, CellWorld.OWNER_POWDER)
	w.add_portion(c, H.AIR, 1.0, CellWorld.OWNER_GAS)
	var mixed_ok := H.near(w.thermal_mass(c, p), 2.5 * 0.2 + 0.0012 * 0.24, 1e-7)
	var wall := w.idx(1, 0)
	w.mask[wall] = CellWorld.MASK_WALL
	w.wall_substance[wall] = H.IRON
	var wall_ok := H.near(w.thermal_mass(wall, p), 7.87 * 0.11, 1e-6)
	var cond_ok := H.near(w.conductivity_of(c, p), (1.0 * 0.3 + 1.0 * 0.02) / 2.0, 1e-7)
	cond_ok = cond_ok and is_equal_approx(w.conductivity_of(wall, p), 80.0)
	return H.result("world_thermal_mass", empty_ok and mixed_ok and wall_ok and cond_ok,
		"mass × heat capacity per portion, walls count their material, floor M_MIN")


static func _test_move_carries_energy() -> Dictionary:
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, 1.0, CellWorld.OWNER_POWDER)
	w.temperature[a] = 100.0
	var e_before := H.total_energy(w, p)
	var slot := w.move_amount(a, 0, b, 1.0, p)
	w.compact(a)
	var ok := (slot == 0 and w.count[a] == 0 and is_equal_approx(w.powder_amount(b), 1.0)
		and H.near(w.temperature[b], 100.0, 0.1)
		and H.near(H.total_energy(w, p), e_before, 1e-6))
	return H.result("world_move_carries_energy", ok, "sand at 100 arriving in an empty cell makes it 100")


static func _test_move_mixes_temperatures() -> Dictionary:
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, 1.0, CellWorld.OWNER_POWDER)
	w.temperature[a] = 100.0
	w.add_portion(b, H.SAND, 0.5, CellWorld.OWNER_POWDER)
	w.temperature[b] = 20.0
	w.move_amount(a, 0, b, 0.5, p)
	var ok := (H.near(w.temperature[b], 60.0, 0.01) and is_equal_approx(w.temperature[a], 100.0)
		and is_equal_approx(w.powder_amount(a), 0.5) and is_equal_approx(w.powder_amount(b), 1.0))
	return H.result("world_move_mixes", ok, "equal masses at 100 and 20 give 60")


static func _test_move_never_overdraws() -> Dictionary:
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var a := w.idx(0, 0)
	var b := w.idx(1, 0)
	w.add_portion(a, H.SAND, 0.25, CellWorld.OWNER_POWDER)
	w.move_amount(a, 0, b, 5.0, p)
	var ok := (is_equal_approx(w.amount[a * CellWorld.SLOTS], 0.0)
		and is_equal_approx(w.powder_amount(b), 0.25)
		and w.move_amount(a, 0, b, 1.0, p) == -1)
	return H.result("world_move_never_overdraws", ok, "moving more than present moves what is there")
```

- [ ] **Step 2: Run it to verify it fails**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: parser errors naming `CellWorld`; no `world_` entries in the results.

- [ ] **Step 3: Write `CellWorld`**

Create `src/cells/cell_world.gd`:

```gdscript
class_name CellWorld
extends RefCounted
## Packed-array state of the cell world (spec section 4). A cell holds up to
## SLOTS portions (substance, amount, owner, solvent) and one temperature.
## Passes are pure functions over these arrays; nothing here touches the scene.

const W := 96
const H := 72
const CELL_PX := 8
const SLOTS := 6
const STAMP_SLOTS := 8
const CHUNK := 8
const TICK_DT := 0.1
const PARTICLES_PER_CELL := 8

const OWNER_NONE := 0
const OWNER_POWDER := 1
const OWNER_GAS := 2
const OWNER_LIQUID := 3
## Body N owns portions with owner OWNER_BODY_BASE + N.
const OWNER_BODY_BASE := 4

const MASK_OPEN := 0
const MASK_WALL := 1
const MASK_SKY := 2

## Particle kinds for spawn requests (spec 9.1).
const KIND_LIQUID := 0
const KIND_GAS := 1
const KIND_SEDIMENT := 2

## Floor of a cell's thermal mass, so temperature is always defined.
const M_MIN := 0.0001
const T_AMBIENT := 20.0
## Portions at or below this amount are dropped by compact().
const AMOUNT_EPS := 1e-6

var width: int
var height: int
var cell_count: int

# Per slot, indexed cell * SLOTS + slot.
var substance := PackedInt32Array()
var amount := PackedFloat32Array()
var owner := PackedInt32Array()
## Slot index of the solvent for a dissolved portion, -1 for a room-taking one.
var solvent := PackedInt32Array()

# Per cell.
var count := PackedInt32Array()
var temperature := PackedFloat32Array()
var mask := PackedInt32Array()
var wall_substance := PackedInt32Array()
## Fractional cells of fall distance carried to the next tick (spec 6.1).
var fall_carry := PackedFloat32Array()
## 1 when the cell's powder did not move last tick.
var settled := PackedInt32Array()
var stamp_body := PackedInt32Array()
var stamp_cell := PackedInt32Array()
var stamp_cov := PackedFloat32Array()
var stamp_count := PackedInt32Array()

## Fractional particles left over from solver edits, keyed cell * 1024 + substance.
var remainders: Dictionary = {}
## Matter handed to the liquid solver this tick:
## {"cell": int, "substance": int, "kind": int, "amount": float, "temperature": float}.
var spawn_requests: Array[Dictionary] = []
## Times add_portion found no free slot since begin_tick(); the tick logs it.
var overflow_count: int = 0


func _init(p_width: int = W, p_height: int = H) -> void:
	width = p_width
	height = p_height
	cell_count = width * height
	substance.resize(cell_count * SLOTS)
	amount.resize(cell_count * SLOTS)
	owner.resize(cell_count * SLOTS)
	solvent.resize(cell_count * SLOTS)
	solvent.fill(-1)
	count.resize(cell_count)
	temperature.resize(cell_count)
	temperature.fill(T_AMBIENT)
	mask.resize(cell_count)
	wall_substance.resize(cell_count)
	fall_carry.resize(cell_count)
	settled.resize(cell_count)
	stamp_body.resize(cell_count * STAMP_SLOTS)
	stamp_cell.resize(cell_count * STAMP_SLOTS)
	stamp_cov.resize(cell_count * STAMP_SLOTS)
	stamp_count.resize(cell_count)


func begin_tick() -> void:
	spawn_requests.clear()
	overflow_count = 0


func idx(x: int, y: int) -> int:
	return y * width + x


func cell_x(cell: int) -> int:
	return cell % width


func cell_y(cell: int) -> int:
	return int(float(cell) / float(width))


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and x < width and y >= 0 and y < height


func find_portion(cell: int, sub: int, own: int, solv: int = -1) -> int:
	## Slot index of the portion with this key, or -1.
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		if substance[i] == sub and owner[i] == own and solvent[i] == solv:
			return s
	return -1


func add_portion(cell: int, sub: int, amt: float, own: int, solv: int = -1) -> int:
	## Adds amt of sub owned by own, merging into a portion with the same key.
	## Returns the slot, or -1 when the cell has no free slot: then nothing
	## changes and overflow_count grows. Temperature is untouched; see
	## add_with_energy for mass that arrives at its own temperature.
	var s := find_portion(cell, sub, own, solv)
	if s >= 0:
		amount[cell * SLOTS + s] += amt
		return s
	if count[cell] >= SLOTS:
		overflow_count += 1
		return -1
	s = count[cell]
	var i := cell * SLOTS + s
	substance[i] = sub
	amount[i] = amt
	owner[i] = own
	solvent[i] = solv
	count[cell] = s + 1
	return s


func add_with_energy(cell: int, sub: int, amt: float, own: int, t: float, props: CellProps) -> int:
	## add_portion plus energy (spec 7.1): the cell's temperature becomes the
	## thermal-mass weighted mean of what it held and the mass arriving at t.
	## An empty cell holds no energy, so the first mass sets its temperature.
	var m0 := thermal_mass_raw(cell, props)
	var e := m0 * temperature[cell]
	var s := add_portion(cell, sub, amt, own, -1)
	if s < 0:
		return -1
	var cp := props.density[sub] * props.heat_capacity[sub]
	temperature[cell] = (e + amt * cp * t) / maxf(m0 + amt * cp, M_MIN)
	return s


func move_amount(src: int, s: int, dst: int, m: float, props: CellProps) -> int:
	## Moves up to m of slot s from src to dst, merging at dst and carrying the
	## energy of the moved mass. Returns the destination slot, or -1 when dst has
	## no free slot (nothing moves). The source slot may be left at amount 0:
	## call compact(src) when done iterating its slots.
	var i := src * SLOTS + s
	m = minf(m, amount[i])
	if m <= 0.0:
		return -1
	var dst_slot := add_with_energy(dst, substance[i], m, owner[i], temperature[src], props)
	if dst_slot < 0:
		return -1
	amount[i] -= m
	return dst_slot


func compact(cell: int) -> void:
	## Drops portions at or below AMOUNT_EPS, and dissolved portions whose solvent
	## is dropped, then rewrites the slots densely with solvent links re-pointed.
	var base := cell * SLOTS
	var n := count[cell]
	var keep := PackedInt32Array()
	for s in range(n):
		if amount[base + s] > AMOUNT_EPS:
			keep.append(s)
	var survivors := PackedInt32Array()
	for s in keep:
		var solv := solvent[base + s]
		if solv == -1 or keep.has(solv):
			survivors.append(s)
	if survivors.size() == n:
		return
	var new_index := PackedInt32Array()
	new_index.resize(SLOTS)
	new_index.fill(-1)
	for k in range(survivors.size()):
		new_index[survivors[k]] = k
	var subs := PackedInt32Array()
	var amts := PackedFloat32Array()
	var owns := PackedInt32Array()
	var solvs := PackedInt32Array()
	for s in survivors:
		subs.append(substance[base + s])
		amts.append(amount[base + s])
		owns.append(owner[base + s])
		var solv := solvent[base + s]
		solvs.append(-1 if solv == -1 else new_index[solv])
	for k in range(SLOTS):
		var i := base + k
		if k < survivors.size():
			substance[i] = subs[k]
			amount[i] = amts[k]
			owner[i] = owns[k]
			solvent[i] = solvs[k]
		else:
			substance[i] = 0
			amount[i] = 0.0
			owner[i] = OWNER_NONE
			solvent[i] = -1
	count[cell] = survivors.size()


func is_room_taking(i: int) -> bool:
	## Slot array index i. Gas and dissolved portions take no room (spec 4.3).
	return owner[i] != OWNER_GAS and solvent[i] == -1


func room(cell: int) -> float:
	if mask[cell] == MASK_WALL:
		return 0.0
	var taken := 0.0
	var base := cell * SLOTS
	for s in range(count[cell]):
		if is_room_taking(base + s):
			taken += amount[base + s]
	return maxf(0.0, 1.0 - taken)


func gas_quantity(cell: int) -> float:
	var q := 0.0
	var base := cell * SLOTS
	for s in range(count[cell]):
		if owner[base + s] == OWNER_GAS:
			q += amount[base + s]
	return q


func owner_amount(cell: int, own: int) -> float:
	## Room-taking amount held by one owner.
	var a := 0.0
	var base := cell * SLOTS
	for s in range(count[cell]):
		if owner[base + s] == own and solvent[base + s] == -1:
			a += amount[base + s]
	return a


func powder_amount(cell: int) -> float:
	return owner_amount(cell, OWNER_POWDER)


func liquid_amount(cell: int) -> float:
	return owner_amount(cell, OWNER_LIQUID)


func body_coverage(cell: int) -> float:
	var a := 0.0
	var base := cell * SLOTS
	for s in range(count[cell]):
		if owner[base + s] >= OWNER_BODY_BASE:
			a += amount[base + s]
	return a


func room_taking_density(cell: int, props: CellProps) -> float:
	## Mass of the room-taking content per cell volume; 0 for an empty cell.
	var d := 0.0
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		if is_room_taking(i):
			d += amount[i] * props.density[substance[i]]
	return d


func thermal_mass(cell: int, props: CellProps) -> float:
	## thermal_mass_raw floored at M_MIN, so temperature is always defined.
	return maxf(thermal_mass_raw(cell, props), M_MIN)


func thermal_mass_raw(cell: int, props: CellProps) -> float:
	## Sum of amount × density × heat_capacity, walls counting their material
	## at amount 1 (spec 7.1). Zero for an empty open cell.
	var m := 0.0
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		m += amount[i] * props.density[substance[i]] * props.heat_capacity[substance[i]]
	if mask[cell] == MASK_WALL:
		var w := wall_substance[cell]
		m += props.density[w] * props.heat_capacity[w]
	return m


func conductivity_of(cell: int, props: CellProps) -> float:
	## Amount-weighted conductivity of the portions; walls use their material.
	if mask[cell] == MASK_WALL:
		return props.conductivity[wall_substance[cell]]
	var k := 0.0
	var total := 0.0
	var base := cell * SLOTS
	for s in range(count[cell]):
		var i := base + s
		k += amount[i] * props.conductivity[substance[i]]
		total += amount[i]
	if total <= 0.0:
		return 0.0
	return k / total
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: all nine `world_` entries `[PASS]`, no warnings for `cell_world.gd`.

- [ ] **Step 5: Commit**

```bash
git add src/cells/cell_world.gd src/cells/cell_world.gd.uid tests/unit/cell_test_helpers.gd tests/unit/test_cell_world.gd tests/unit/test_cell_world.gd.uid
git commit -m "feat(cells): CellWorld packed portions, room, thermal mass, energy-carrying moves

Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV"
```

---

### Task 4: Vessel mask

**Files:**
- Create: `src/cells/vessel.gd`
- Test: `tests/unit/test_vessel.gd`

**Interfaces:**
- Produces: `Vessel` with `rim_y: int`, `burner_cells`, `sky_cells`, `edge_wall_cells`, `boundary_cells: PackedInt32Array` (edge walls plus sky), `static build(world: CellWorld, wall_id: int) -> Vessel`. Writes `world.mask` and `world.wall_substance`.

Geometry, taken from `receptacle.gd` and scaled to the grid: rows above `rim_y = height / 6` are open air; below the rim, columns `x < 2` and `x >= width - 2` are wall; between them rows above `cy = 0.55 * height` are open and rows below are open inside the ellipse with centre `(width / 2, cy)` and radii `(width / 2 - 2, 0.45 * height - 1)`. For 96x72: `rim_y` 12, `cy` 39, radii 46 and 31, so the lowest open cell of the middle column is `(48, 70)` and its burner cell `(48, 71)`.

- [ ] **Step 1: Write the failing test**

Create `tests/unit/test_vessel.gd`:

```gdscript
class_name TestVessel
extends RefCounted
## Unit tests for the vessel mask (spec 4.4).

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_shape_at_full_size(),
		_test_sky_edge_and_burner_cells(),
		_test_small_world_builds(),
	]


static func _test_shape_at_full_size() -> Dictionary:
	var w := CellWorld.new()
	var v := Vessel.build(w, H.IRON)
	var ok := v.rim_y == 12
	ok = ok and w.mask[w.idx(48, 40)] == CellWorld.MASK_OPEN
	ok = ok and w.mask[w.idx(2, 39)] == CellWorld.MASK_OPEN
	ok = ok and w.mask[w.idx(1, 39)] == CellWorld.MASK_WALL
	ok = ok and w.mask[w.idx(48, 70)] == CellWorld.MASK_OPEN
	ok = ok and w.mask[w.idx(48, 71)] == CellWorld.MASK_WALL
	ok = ok and w.mask[w.idx(5, 65)] == CellWorld.MASK_WALL
	ok = ok and w.mask[w.idx(0, 5)] == CellWorld.MASK_SKY
	ok = ok and w.mask[w.idx(0, 12)] == CellWorld.MASK_WALL
	ok = ok and w.mask[w.idx(40, 3)] == CellWorld.MASK_OPEN
	ok = ok and w.wall_substance[w.idx(1, 39)] == H.IRON
	return H.result("vessel_shape", ok, "straight walls above cy, ellipse below, open above the rim")


static func _test_sky_edge_and_burner_cells() -> Dictionary:
	var w := CellWorld.new()
	var v := Vessel.build(w, H.IRON)
	var ok := v.sky_cells.size() == 96 + 2 * 11
	ok = ok and v.burner_cells.has(w.idx(48, 71))
	for cell in v.burner_cells:
		ok = ok and w.mask[cell] == CellWorld.MASK_WALL
		ok = ok and w.mask[cell - w.width] == CellWorld.MASK_OPEN
	ok = ok and v.edge_wall_cells.has(w.idx(0, 71)) and v.edge_wall_cells.has(w.idx(95, 12))
	ok = ok and not v.edge_wall_cells.has(w.idx(0, 5))
	ok = ok and v.boundary_cells.size() == v.edge_wall_cells.size() + v.sky_cells.size()
	return H.result("vessel_sky_edge_burner", ok, "sky on top and above the rim, burner under the lowest open row")


static func _test_small_world_builds() -> Dictionary:
	var w := CellWorld.new(8, 8)
	var v := Vessel.build(w, H.IRON)
	var walls := 0
	for cell in range(w.cell_count):
		if w.mask[cell] == CellWorld.MASK_WALL:
			walls += 1
	var ok := walls > 0 and walls < w.cell_count and v.burner_cells.size() > 0 and v.rim_y == 1
	return H.result("vessel_small_world", ok, "8x8 world has walls, open cells and burner cells")
```

- [ ] **Step 2: Run it to verify it fails**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: parser errors naming `Vessel`; no `vessel_` entries.

- [ ] **Step 3: Write `Vessel`**

Create `src/cells/vessel.gd`:

```gdscript
class_name Vessel
extends RefCounted
## Static mask of the cauldron (spec 4.4): wall, open interior, open sky above
## the rim, plus the cell lists the passes need. Built once per world.

const WALL_MARGIN := 2

var rim_y: int
## Wall cells directly below the lowest open cell of each interior column.
var burner_cells := PackedInt32Array()
## Open cells on the grid edge above the rim; they relax toward ambient air.
var sky_cells := PackedInt32Array()
## Wall cells on the grid edge; they relax toward ambient temperature.
var edge_wall_cells := PackedInt32Array()
## edge_wall_cells followed by sky_cells, for the heat pass.
var boundary_cells := PackedInt32Array()


static func build(world: CellWorld, wall_id: int) -> Vessel:
	var v := Vessel.new()
	var w := world.width
	var h := world.height
	v.rim_y = int(float(h) / 6.0)
	var cy := int(float(h) * 0.55)
	var cx := int(float(w) / 2.0)
	var rx := int(float(w) / 2.0) - WALL_MARGIN
	var ry := int(float(h) * 0.45) - 1
	for y in range(h):
		for x in range(w):
			var cell := world.idx(x, y)
			var open := false
			if y < v.rim_y:
				open = true
			elif x >= WALL_MARGIN and x < w - WALL_MARGIN:
				if y < cy:
					open = true
				else:
					var dx := float(x - cx) / float(rx)
					var dy := float(y - cy) / float(ry)
					open = dx * dx + dy * dy <= 1.0
			if open:
				world.mask[cell] = CellWorld.MASK_OPEN
				world.wall_substance[cell] = 0
			else:
				world.mask[cell] = CellWorld.MASK_WALL
				world.wall_substance[cell] = wall_id
	for x in range(w):
		var top := world.idx(x, 0)
		world.mask[top] = CellWorld.MASK_SKY
		v.sky_cells.append(top)
	for y in range(1, v.rim_y):
		for x: int in [0, w - 1]:
			var side := world.idx(x, y)
			world.mask[side] = CellWorld.MASK_SKY
			v.sky_cells.append(side)
	for y in range(v.rim_y, h):
		for x: int in [0, w - 1]:
			var cell := world.idx(x, y)
			if world.mask[cell] == CellWorld.MASK_WALL:
				v.edge_wall_cells.append(cell)
	for x in range(1, w - 1):
		var bottom := world.idx(x, h - 1)
		if world.mask[bottom] == CellWorld.MASK_WALL:
			v.edge_wall_cells.append(bottom)
	for x in range(WALL_MARGIN, w - WALL_MARGIN):
		var y_low := -1
		for y in range(h - 1, -1, -1):
			if world.mask[world.idx(x, y)] != CellWorld.MASK_WALL:
				y_low = y
				break
		if y_low >= 0 and y_low + 1 < h and world.mask[world.idx(x, y_low + 1)] == CellWorld.MASK_WALL:
			v.burner_cells.append(world.idx(x, y_low + 1))
	v.boundary_cells.append_array(v.edge_wall_cells)
	v.boundary_cells.append_array(v.sky_cells)
	return v
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: `[PASS] vessel_shape`, `[PASS] vessel_sky_edge_burner`, `[PASS] vessel_small_world`.

- [ ] **Step 5: Commit**

```bash
git add src/cells/vessel.gd src/cells/vessel.gd.uid tests/unit/test_vessel.gd tests/unit/test_vessel.gd.uid
git commit -m "feat(cells): Vessel static mask with sky, edge and burner cells

Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV"
```

---

### Task 5: Chunk sleeping

**Files:**
- Create: `src/cells/chunk_sleep.gd`
- Modify: `tests/unit/cell_test_helpers.gd` (add `all_active`)
- Test: `tests/unit/test_chunk_sleep.gd`

**Interfaces:**
- Produces: `ChunkSleep` with `chunks_x`, `chunks_y`, `chunk_count: int`, `changed`, `active`, `heat_active: PackedInt32Array`; `_init(world: CellWorld)`, `chunk_of(cell) -> int`, `mark_cell(cell)`, `mark_all()`, `begin_tick()`, `is_active(cell) -> bool`, `active_count() -> int`.
- Produces: `CellTestHelpers.all_active(world) -> ChunkSleep`.

- [ ] **Step 1: Write the failing test**

Append to `tests/unit/cell_test_helpers.gd`:

```gdscript
static func all_active(world: CellWorld) -> ChunkSleep:
	## A sleep tracker with every chunk active and heat-active.
	var s := ChunkSleep.new(world)
	s.mark_all()
	return s
```

Create `tests/unit/test_chunk_sleep.gd`:

```gdscript
class_name TestChunkSleep
extends RefCounted
## Unit tests for chunk activity (spec 6.7).

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_chunk_grid_and_mapping(),
		_test_changed_wakes_neighbours_for_one_tick(),
		_test_partial_chunks_on_odd_sizes(),
	]


static func _test_chunk_grid_and_mapping() -> Dictionary:
	var w := CellWorld.new()
	var s := ChunkSleep.new(w)
	var ok := s.chunks_x == 12 and s.chunks_y == 9 and s.chunk_count == 108
	ok = ok and s.chunk_of(w.idx(0, 0)) == 0 and s.chunk_of(w.idx(95, 71)) == 107
	ok = ok and s.chunk_of(w.idx(8, 7)) == 1 and s.chunk_of(w.idx(7, 8)) == 12
	return H.result("sleep_chunk_mapping", ok, "12x9 chunks of 8 cells")


static func _test_changed_wakes_neighbours_for_one_tick() -> Dictionary:
	var w := CellWorld.new()
	var s := ChunkSleep.new(w)
	s.begin_tick()
	s.begin_tick()
	var quiet := s.active_count() == 0
	s.mark_cell(w.idx(10, 10))
	s.begin_tick()
	var nine := s.active_count() == 9 and s.is_active(w.idx(0, 0)) and s.is_active(w.idx(23, 23))
	nine = nine and not s.is_active(w.idx(24, 0))
	s.begin_tick()
	var quiet_again := s.active_count() == 0
	return H.result("sleep_wake_neighbours", quiet and nine and quiet_again,
		"a new tracker starts awake; a changed chunk wakes itself and its 8 neighbours for one tick")


static func _test_partial_chunks_on_odd_sizes() -> Dictionary:
	var w := CellWorld.new(10, 10)
	var s := ChunkSleep.new(w)
	var ok := s.chunks_x == 2 and s.chunks_y == 2 and s.chunk_of(w.idx(9, 9)) == 3
	ok = ok and s.chunk_of(w.idx(9, 0)) == 1 and s.chunk_of(w.idx(0, 9)) == 2
	s.begin_tick()
	s.begin_tick()
	ok = ok and s.active_count() == 0
	s.mark_cell(w.idx(9, 9))
	s.begin_tick()
	ok = ok and s.active_count() == 4
	return H.result("sleep_partial_chunks", ok, "10x10 world has 2x2 chunks and every cell maps inside")
```

- [ ] **Step 2: Run it to verify it fails**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: parser errors naming `ChunkSleep`; no `sleep_` entries. The helper file also fails to parse until the class exists, so every other cells suite is missing from this run too.

- [ ] **Step 3: Write `ChunkSleep`**

Create `src/cells/chunk_sleep.gd`:

```gdscript
class_name ChunkSleep
extends RefCounted
## Chunk activity flags (spec 6.7). Passes mark cells they change; at the next
## tick start a chunk is active when it or any of its 8 neighbours changed.
## The heat pass keeps its own flag, heat_active, by temperature difference.

var chunks_x: int
var chunks_y: int
var chunk_count: int
var changed := PackedInt32Array()
var active := PackedInt32Array()
var heat_active := PackedInt32Array()

var _width: int


func _init(world: CellWorld) -> void:
	_width = world.width
	chunks_x = int(ceil(float(world.width) / float(CellWorld.CHUNK)))
	chunks_y = int(ceil(float(world.height) / float(CellWorld.CHUNK)))
	chunk_count = chunks_x * chunks_y
	changed.resize(chunk_count)
	active.resize(chunk_count)
	heat_active.resize(chunk_count)
	mark_all()


func chunk_of(cell: int) -> int:
	var x := cell % _width
	var y := int(float(cell) / float(_width))
	return int(float(y) / float(CellWorld.CHUNK)) * chunks_x + int(float(x) / float(CellWorld.CHUNK))


func mark_cell(cell: int) -> void:
	changed[chunk_of(cell)] = 1


func mark_all() -> void:
	changed.fill(1)
	active.fill(1)
	heat_active.fill(1)


func begin_tick() -> void:
	## Computes active from changed and clears changed.
	for c in range(chunk_count):
		var cx := c % chunks_x
		var cy := int(float(c) / float(chunks_x))
		var a := 0
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var nx := cx + dx
				var ny := cy + dy
				if nx < 0 or ny < 0 or nx >= chunks_x or ny >= chunks_y:
					continue
				if changed[ny * chunks_x + nx] == 1:
					a = 1
		active[c] = a
	changed.fill(0)


func is_active(cell: int) -> bool:
	return active[chunk_of(cell)] == 1


func active_count() -> int:
	var n := 0
	for c in range(chunk_count):
		n += active[c]
	return n
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: the three `sleep_` entries `[PASS]`, and the earlier suites back in the output.

- [ ] **Step 5: Commit**

```bash
git add src/cells/chunk_sleep.gd src/cells/chunk_sleep.gd.uid tests/unit/cell_test_helpers.gd tests/unit/test_chunk_sleep.gd tests/unit/test_chunk_sleep.gd.uid
git commit -m "feat(cells): ChunkSleep activity flags

Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV"
```

---

### Task 6: Heat pass

**Files:**
- Create: `src/cells/heat_pass.gd`
- Test: `tests/unit/test_heat_pass.gd`

**Interfaces:**
- Produces: `HeatPass` with `HEAT_EPS`, `BOUNDARY_RATE`, `substeps: int`, `burner_power: float`, `burner_on: bool`; `run(world: CellWorld, props: CellProps, burner_cells: PackedInt32Array, boundary_cells: PackedInt32Array, sleep: ChunkSleep, dt: float)`. Writes `world.temperature`, calls `sleep.mark_cell` for cells whose temperature changed, replaces `sleep.heat_active`.

Numbers used by the tests, from spec 7.2 with the fixture masses: sand `M = 2.5 × 0.2 = 0.5`, iron `M = 7.87 × 0.11 = 0.8657`, air `M = 0.000288`.
- Two sand cells at 100 and 20: `k = 0.3`, `k·dt = 0.03`, cap `0.5·0.5 / (4·1.0) = 0.0625`, so `Q = 0.03 × 80 = 2.4` and each cell moves 4.8 degrees.
- Sand at 1000 beside air at 20: cap `0.5 × 0.000288 / (4 × 0.500288) = 7.19e-5`, smaller than `k·dt = 0.002`, so `Q = 7.19e-5 × 980 = 0.0705` and the air ends near 264.8, never above the sand.
- Two iron cells at 100 and 0: `k·dt = 8` far above the cap `0.1082`, so `Q = 10.82`, each cell moves 12.5 degrees: 87.5 and 12.5.
- Burner on an iron cell: `50 × 0.1 / 0.8657 = 5.776` degrees per tick.

- [ ] **Step 1: Write the failing test**

Create `tests/unit/test_heat_pass.gd`:

```gdscript
class_name TestHeatPass
extends RefCounted
## Unit tests for conduction, sources and boundary (spec 7.2, 7.3).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const NONE := PackedInt32Array()


static func run_tests() -> Array:
	return [
		_test_conduction_conserves_energy(),
		_test_never_overshoots_light_cell(),
		_test_clamp_quarter_of_equalising_energy(),
		_test_burner_adds_power(),
		_test_boundary_relaxes_to_ambient(),
		_test_void_neighbour_stays_finite(),
		_test_heat_activity_flags(),
		_test_substeps_spread_faster(),
	]


static func _two_cells(sub: int, ta: float, tb: float) -> Array:
	var w := CellWorld.new(4, 4)
	var a := w.idx(1, 1)
	var b := w.idx(2, 1)
	w.add_portion(a, sub, 1.0, CellWorld.OWNER_POWDER)
	w.add_portion(b, sub, 1.0, CellWorld.OWNER_POWDER)
	w.temperature[a] = ta
	w.temperature[b] = tb
	return [w, a, b]


static func _test_conduction_conserves_energy() -> Dictionary:
	var p := H.make_props()
	var setup := _two_cells(H.SAND, 100.0, 20.0)
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	var e0 := H.total_energy(w, p)
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w), CellWorld.TICK_DT)
	var ok := (H.near(w.temperature[a], 95.2, 0.01) and H.near(w.temperature[b], 24.8, 0.01)
		and H.near(H.total_energy(w, p), e0, 1e-6))
	return H.result("heat_conserves_energy", ok, "sand 100/20 -> 95.2/24.8, energy unchanged")


static func _test_never_overshoots_light_cell() -> Dictionary:
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var a := w.idx(1, 1)
	var b := w.idx(2, 1)
	w.add_portion(a, H.SAND, 1.0, CellWorld.OWNER_POWDER)
	w.add_portion(b, H.AIR, 1.0, CellWorld.OWNER_GAS)
	w.temperature[a] = 1000.0
	var e0 := H.total_energy(w, p)
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w), CellWorld.TICK_DT)
	var ok := (w.temperature[b] < w.temperature[a] and w.temperature[b] > 20.0
		and H.near(w.temperature[b], 264.8, 0.5) and H.near(H.total_energy(w, p), e0, 1e-6))
	return H.result("heat_no_overshoot", ok, "near-massless air warms a lot but never past the sand")


static func _test_clamp_quarter_of_equalising_energy() -> Dictionary:
	var p := H.make_props()
	var setup := _two_cells(H.IRON, 100.0, 0.0)
	var w: CellWorld = setup[0]
	var a: int = setup[1]
	var b: int = setup[2]
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w), CellWorld.TICK_DT)
	var ok := H.near(w.temperature[a], 87.5, 0.01) and H.near(w.temperature[b], 12.5, 0.01)
	return H.result("heat_clamp", ok, "iron pair closes a quarter of the gap per tick")


static func _test_burner_adds_power() -> Dictionary:
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.IRON, 1.0, CellWorld.OWNER_POWDER)
	var hp := HeatPass.new()
	hp.burner_on = true
	hp.run(w, p, PackedInt32Array([c]), NONE, H.all_active(w), CellWorld.TICK_DT)
	var on_ok := H.near(w.temperature[c], 20.0 + 5.776, 0.01)
	hp.burner_on = false
	hp.run(w, p, PackedInt32Array([c]), NONE, H.all_active(w), CellWorld.TICK_DT)
	var off_ok := H.near(w.temperature[c], 20.0 + 5.776, 0.01)
	return H.result("heat_burner", on_ok and off_ok, "burner adds power × dt of energy only while on")


static func _test_boundary_relaxes_to_ambient() -> Dictionary:
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var c := w.idx(1, 1)
	w.add_portion(c, H.IRON, 1.0, CellWorld.OWNER_POWDER)
	w.temperature[c] = 100.0
	HeatPass.new().run(w, p, NONE, PackedInt32Array([c]), H.all_active(w), CellWorld.TICK_DT)
	var ok := H.near(w.temperature[c], 92.0, 0.01)
	return H.result("heat_boundary", ok, "boundary cell moves a tenth of the way to ambient per tick")


static func _test_void_neighbour_stays_finite() -> Dictionary:
	var p := H.make_props()
	var w := CellWorld.new(4, 4)
	var a := w.idx(1, 1)
	w.add_portion(a, H.SAND, 1.0, CellWorld.OWNER_POWDER)
	w.temperature[a] = 1000.0
	HeatPass.new().run(w, p, NONE, NONE, H.all_active(w), CellWorld.TICK_DT)
	var b := w.idx(2, 1)
	var ok := is_finite(w.temperature[b]) and is_equal_approx(w.temperature[b], 20.0)
	ok = ok and is_equal_approx(w.temperature[a], 1000.0)
	return H.result("heat_void_neighbour", ok, "a cell with nothing in it conducts nothing")


static func _test_heat_activity_flags() -> Dictionary:
	var p := H.make_props()
	var setup := _two_cells(H.SAND, 50.2, 50.0)
	var w: CellWorld = setup[0]
	var s := H.all_active(w)
	HeatPass.new().run(w, p, NONE, NONE, s, CellWorld.TICK_DT)
	var asleep := true
	for c in range(s.chunk_count):
		asleep = asleep and s.heat_active[c] == 0
	var setup2 := _two_cells(H.SAND, 100.0, 20.0)
	var w2: CellWorld = setup2[0]
	var s2 := H.all_active(w2)
	HeatPass.new().run(w2, p, NONE, NONE, s2, CellWorld.TICK_DT)
	var awake := s2.heat_active[0] == 1
	return H.result("heat_activity", asleep and awake, "chunks sleep below HEAT_EPS and stay awake above it")


static func _test_substeps_spread_faster() -> Dictionary:
	var p := H.make_props()
	var setup := _two_cells(H.IRON, 100.0, 0.0)
	var w: CellWorld = setup[0]
	var b: int = setup[2]
	var hp := HeatPass.new()
	hp.substeps = 4
	hp.run(w, p, NONE, NONE, H.all_active(w), CellWorld.TICK_DT)
	var ok := w.temperature[b] > 12.5 and w.temperature[b] < 50.0
	return H.result("heat_substeps", ok, "four substeps close more of the gap than one")
```

- [ ] **Step 2: Run it to verify it fails**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: parser errors naming `HeatPass`; no `heat_` entries.

- [ ] **Step 3: Write `HeatPass`**

Create `src/cells/heat_pass.gd`:

```gdscript
class_name HeatPass
extends RefCounted
## Conduction between cells, sources and boundary relaxation (spec section 7).
## Energy moves; temperature follows from energy over thermal mass. Only
## heat-active chunks are visited, plus the pairs that cross into sleeping ones.

const HEAT_EPS := 0.5
const BOUNDARY_RATE := 1.0

var substeps := 1
var burner_power := 50.0
var burner_on := false

var _mass := PackedFloat32Array()
var _energy := PackedFloat32Array()
var _cond := PackedFloat32Array()
var _stamp := PackedInt32Array()
var _touched := PackedInt32Array()
var _tick := 0


func run(world: CellWorld, props: CellProps, burner_cells: PackedInt32Array,
		boundary_cells: PackedInt32Array, sleep: ChunkSleep, dt: float) -> void:
	_tick += 1
	var n := world.cell_count
	if _mass.size() != n:
		_mass.resize(n)
		_energy.resize(n)
		_cond.resize(n)
		_stamp.resize(n)
	_touched.clear()
	var next_active := PackedInt32Array()
	next_active.resize(sleep.chunk_count)
	var sub_dt := dt / float(substeps)
	for _step in range(substeps):
		for c in range(sleep.chunk_count):
			if sleep.heat_active[c] == 1:
				_conduct_chunk(world, props, sleep, c, sub_dt, next_active)
	if burner_on:
		for cell in burner_cells:
			_prep(world, props, cell)
			_energy[cell] += burner_power * dt
			next_active[sleep.chunk_of(cell)] = 1
	for cell in boundary_cells:
		_prep(world, props, cell)
		var t := _energy[cell] / _mass[cell]
		t += (CellWorld.T_AMBIENT - t) * minf(1.0, BOUNDARY_RATE * dt)
		_energy[cell] = t * _mass[cell]
	for cell in _touched:
		var t := _energy[cell] / _mass[cell]
		if absf(t - world.temperature[cell]) > 1e-4:
			sleep.mark_cell(cell)
		world.temperature[cell] = t
	sleep.heat_active = next_active


func _prep(world: CellWorld, props: CellProps, cell: int) -> void:
	## Caches mass, energy and conductivity of a cell once per tick.
	if _stamp[cell] == _tick:
		return
	_stamp[cell] = _tick
	_mass[cell] = world.thermal_mass(cell, props)
	_energy[cell] = _mass[cell] * world.temperature[cell]
	_cond[cell] = world.conductivity_of(cell, props)
	_touched.append(cell)


func _conduct_chunk(world: CellWorld, props: CellProps, sleep: ChunkSleep, chunk: int,
		dt: float, next_active: PackedInt32Array) -> void:
	var cx0 := (chunk % sleep.chunks_x) * CellWorld.CHUNK
	var cy0 := int(float(chunk) / float(sleep.chunks_x)) * CellWorld.CHUNK
	var x1 := mini(cx0 + CellWorld.CHUNK, world.width)
	var y1 := mini(cy0 + CellWorld.CHUNK, world.height)
	var left_sleeps := cx0 > 0 and sleep.heat_active[chunk - 1] == 0
	var up_sleeps := cy0 > 0 and sleep.heat_active[chunk - sleep.chunks_x] == 0
	for y in range(cy0, y1):
		for x in range(cx0, x1):
			var cell := world.idx(x, y)
			if x + 1 < world.width:
				_exchange(world, props, sleep, cell, cell + 1, dt, next_active)
			if y + 1 < world.height:
				_exchange(world, props, sleep, cell, cell + world.width, dt, next_active)
			if x == cx0 and left_sleeps:
				_exchange(world, props, sleep, cell - 1, cell, dt, next_active)
			if y == cy0 and up_sleeps:
				_exchange(world, props, sleep, cell - world.width, cell, dt, next_active)


func _exchange(world: CellWorld, props: CellProps, sleep: ChunkSleep, a: int, b: int,
		dt: float, next_active: PackedInt32Array) -> void:
	## Moves energy between two neighbours (spec 7.2). The clamp is a quarter of
	## the energy that would equalise the pair, so four neighbours can never push
	## a cell past any of them.
	_prep(world, props, a)
	_prep(world, props, b)
	var ta := _energy[a] / _mass[a]
	var tb := _energy[b] / _mass[b]
	var diff := ta - tb
	if absf(diff) > HEAT_EPS:
		next_active[sleep.chunk_of(a)] = 1
		next_active[sleep.chunk_of(b)] = 1
	var k := minf(_cond[a], _cond[b])
	if k <= 0.0 or diff == 0.0:
		return
	var cap := _mass[a] * _mass[b] / (4.0 * (_mass[a] + _mass[b]))
	var q := minf(k * dt, cap) * diff
	_energy[a] -= q
	_energy[b] += q
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: all eight `heat_` entries `[PASS]`.

- [ ] **Step 5: Commit**

```bash
git add src/cells/heat_pass.gd src/cells/heat_pass.gd.uid tests/unit/test_heat_pass.gd tests/unit/test_heat_pass.gd.uid
git commit -m "feat(cells): HeatPass conduction with equalising clamp, burner and boundary

Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV"
```

---

### Task 7: Powder pass

**Files:**
- Create: `src/cells/powder_pass.gd`
- Test: `tests/unit/test_powder_pass.gd`

**Interfaces:**
- Consumes: `CellWorld` (Task 3), `ChunkSleep` (Task 5).
- Produces: `PowderPass` with `FALL_SPEED`, `LIQ_MIN`, `POWDER_SOLID`, `BODY_SOLID`, `rng: RandomNumberGenerator`, `flip: bool`; `run(world: CellWorld, props: CellProps, sleep: ChunkSleep, dt: float)`. Appends sediment entries to `world.spawn_requests`, updates `world.settled` and `world.fall_carry`, marks changed cells.

How a portion moves (spec 6.1): each tick it gets a distance budget `FALL_SPEED * dt + fall_carry`. A step into a cell with room or liquid costs 1; a step that sinks through lighter powder costs `1 / f` with `f = (rho_p - rho_t) / rho_p`, `rho_t` the target's room-taking density. It steps until the budget runs out or no target accepts it. Targets: straight down, else one of the two diagonals in random order. The cell below the origin is not re-examined by the sweep because rows are processed bottom up.

- [ ] **Step 1: Write the failing test**

Create `tests/unit/test_powder_pass.gd`:

```gdscript
class_name TestPowderPass
extends RefCounted
## Unit tests for powder movement (spec 6.1).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const DT := CellWorld.TICK_DT


static func run_tests() -> Array:
	return [
		_test_falls_three_cells_per_tick(),
		_test_carry_accumulates(),
		_test_piles_slide_to_the_sides(),
		_test_denser_sinks_through_lighter(),
		_test_gas_moves_back(),
		_test_liquid_handoff(),
		_test_bodies_and_walls_block(),
		_test_edges_and_bottom_row(),
		_test_energy_travels_with_powder(),
		_test_sleeping_chunk_is_skipped(),
		_test_conserves_amount(),
	]


static func _world(w: int, h: int) -> CellWorld:
	return CellWorld.new(w, h)


static func _sand(world: CellWorld, x: int, y: int, amt: float = 1.0) -> void:
	world.add_portion(world.idx(x, y), H.SAND, amt, CellWorld.OWNER_POWDER)


static func _ash(world: CellWorld, x: int, y: int) -> void:
	world.add_portion(world.idx(x, y), H.ASH, 1.0, CellWorld.OWNER_POWDER)


static func _pass() -> PowderPass:
	var p := PowderPass.new()
	p.rng.seed = 7
	return p


static func _test_falls_three_cells_per_tick() -> Dictionary:
	var w := _world(4, 6)
	var p := H.make_props()
	_sand(w, 1, 0)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := (is_equal_approx(w.powder_amount(w.idx(1, 3)), 1.0) and w.count[w.idx(1, 0)] == 0
		and w.count[w.idx(1, 1)] == 0 and w.count[w.idx(1, 2)] == 0
		and w.settled[w.idx(1, 3)] == 0)
	return H.result("powder_falls_three", ok, "FALL_SPEED 30 at dt 0.1 is three cells")


static func _test_carry_accumulates() -> Dictionary:
	var w := _world(4, 8)
	var p := H.make_props()
	_sand(w, 1, 0)
	var pp := _pass()
	pp.run(w, p, H.all_active(w), 0.05)
	var first := is_equal_approx(w.powder_amount(w.idx(1, 1)), 1.0)
	pp.run(w, p, H.all_active(w), 0.05)
	var second := is_equal_approx(w.powder_amount(w.idx(1, 3)), 1.0)
	return H.result("powder_carry", first and second, "1.5 cells per tick: one, then two")


static func _test_piles_slide_to_the_sides() -> Dictionary:
	var w := _world(4, 4)
	var p := H.make_props()
	_sand(w, 1, 3)
	_sand(w, 1, 2)
	_sand(w, 1, 1)
	_pass().run(w, p, H.all_active(w), DT)
	var corners := w.powder_amount(w.idx(0, 3)) + w.powder_amount(w.idx(2, 3))
	var ok := (is_equal_approx(w.powder_amount(w.idx(1, 3)), 1.0) and is_equal_approx(corners, 2.0)
		and w.count[w.idx(1, 1)] == 0 and w.count[w.idx(1, 2)] == 0
		and H.near(H.total_amount(w, H.SAND), 3.0, 1e-6))
	return H.result("powder_piles", ok, "a column of three becomes a row of three")


static func _test_denser_sinks_through_lighter() -> Dictionary:
	var w := _world(4, 4)
	var p := H.make_props()
	for x in range(4):
		_ash(w, x, 3)
	for x in range(3):
		_ash(w, x, 2)
	_sand(w, 1, 1)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := (is_equal_approx(w.powder_amount(w.idx(1, 3)), 1.0)
		and w.find_portion(w.idx(1, 3), H.SAND, CellWorld.OWNER_POWDER) >= 0
		and w.find_portion(w.idx(1, 2), H.ASH, CellWorld.OWNER_POWDER) >= 0
		and w.find_portion(w.idx(1, 1), H.ASH, CellWorld.OWNER_POWDER) >= 0
		and H.near(H.total_amount(w, H.ASH), 7.0, 1e-6)
		and H.near(H.total_amount(w, H.SAND), 1.0, 1e-6))
	return H.result("powder_sinks_through_lighter", ok, "sand swaps down through two ash cells, ash rises")


static func _test_gas_moves_back() -> Dictionary:
	var w := _world(4, 4)
	var p := H.make_props()
	w.add_portion(w.idx(1, 3), H.AIR, 1.0, CellWorld.OWNER_GAS)
	_sand(w, 1, 2)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := (is_equal_approx(w.powder_amount(w.idx(1, 3)), 1.0)
		and is_equal_approx(w.gas_quantity(w.idx(1, 3)), 0.0)
		and is_equal_approx(w.gas_quantity(w.idx(1, 2)), 1.0))
	return H.result("powder_gas_back", ok, "air in the entered cell moves to the vacated one")


static func _test_liquid_handoff() -> Dictionary:
	var w := _world(4, 4)
	var p := H.make_props()
	w.add_portion(w.idx(1, 3), H.WATER, 1.0, CellWorld.OWNER_LIQUID)
	_sand(w, 1, 2)
	w.temperature[w.idx(1, 2)] = 50.0
	_pass().run(w, p, H.all_active(w), DT)
	var ok := w.spawn_requests.size() == 1
	if ok:
		var req: Dictionary = w.spawn_requests[0]
		ok = (int(req["cell"]) == w.idx(1, 3) and int(req["substance"]) == H.SAND
			and int(req["kind"]) == CellWorld.KIND_SEDIMENT
			and is_equal_approx(float(req["amount"]), 1.0)
			and is_equal_approx(float(req["temperature"]), 50.0))
	ok = ok and H.near(H.total_amount(w, H.SAND), 0.0, 1e-6)
	ok = ok and is_equal_approx(w.liquid_amount(w.idx(1, 3)), 1.0)
	return H.result("powder_liquid_handoff", ok, "powder entering liquid becomes a sediment spawn request")


static func _test_bodies_and_walls_block() -> Dictionary:
	var w := _world(4, 4)
	var p := H.make_props()
	for x in range(3):
		w.add_portion(w.idx(x, 3), H.IRON, 1.0, CellWorld.OWNER_BODY_BASE)
	_sand(w, 1, 2)
	_pass().run(w, p, H.all_active(w), DT)
	var body_ok := is_equal_approx(w.powder_amount(w.idx(1, 2)), 1.0) and w.settled[w.idx(1, 2)] == 1
	var w2 := _world(4, 4)
	for x in range(3):
		w2.mask[w2.idx(x, 3)] = CellWorld.MASK_WALL
	_sand(w2, 1, 2)
	_pass().run(w2, p, H.all_active(w2), DT)
	var wall_ok := is_equal_approx(w2.powder_amount(w2.idx(1, 2)), 1.0) and w2.settled[w2.idx(1, 2)] == 1
	return H.result("powder_blocked", body_ok and wall_ok, "body cells and walls below and diagonal keep powder put")


static func _test_edges_and_bottom_row() -> Dictionary:
	var w := _world(4, 4)
	var p := H.make_props()
	_sand(w, 0, 3)
	_sand(w, 3, 3)
	_sand(w, 0, 2)
	_sand(w, 3, 2)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := H.near(H.total_amount(w, H.SAND), 4.0, 1e-6)
	ok = ok and is_equal_approx(w.powder_amount(w.idx(0, 3)), 1.0)
	ok = ok and is_equal_approx(w.powder_amount(w.idx(3, 3)), 1.0)
	ok = ok and is_equal_approx(w.powder_amount(w.idx(1, 3)), 1.0)
	ok = ok and is_equal_approx(w.powder_amount(w.idx(2, 3)), 1.0)
	return H.result("powder_edges", ok, "edge grains slide inward only, bottom row stays, nothing is lost")


static func _test_energy_travels_with_powder() -> Dictionary:
	var w := _world(4, 4)
	var p := H.make_props()
	_sand(w, 1, 2)
	w.temperature[w.idx(1, 2)] = 100.0
	var e0 := H.total_energy(w, p)
	_pass().run(w, p, H.all_active(w), DT)
	var ok := H.near(w.temperature[w.idx(1, 3)], 100.0, 0.1) and H.near(H.total_energy(w, p), e0, 1e-6)
	return H.result("powder_energy", ok, "hot sand makes the cell it lands in hot")


static func _test_sleeping_chunk_is_skipped() -> Dictionary:
	var w := _world(4, 4)
	var p := H.make_props()
	_sand(w, 1, 0)
	var s := ChunkSleep.new(w)
	s.begin_tick()
	s.begin_tick()
	_pass().run(w, p, s, DT)
	var ok := is_equal_approx(w.powder_amount(w.idx(1, 0)), 1.0)
	return H.result("powder_sleeps", ok, "an inactive chunk is not visited")


static func _test_conserves_amount() -> Dictionary:
	var w := _world(8, 8)
	var p := H.make_props()
	for x in range(1, 7):
		_sand(w, x, 0)
		_sand(w, x, 1, 0.5)
		_ash(w, x, 2)
	var s := H.all_active(w)
	var pp := _pass()
	for _i in range(10):
		pp.run(w, p, s, DT)
	var ok := (H.near(H.total_amount(w, H.SAND), 9.0, 1e-5)
		and H.near(H.total_amount(w, H.ASH), 6.0, 1e-5))
	for i in range(w.cell_count * CellWorld.SLOTS):
		ok = ok and w.amount[i] >= 0.0
	return H.result("powder_conserves", ok, "ten ticks of mixed powders keep every amount")
```

- [ ] **Step 2: Run it to verify it fails**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: parser errors naming `PowderPass`; no `powder_` entries.

- [ ] **Step 3: Write `PowderPass`**

Create `src/cells/powder_pass.gd`:

```gdscript
class_name PowderPass
extends RefCounted
## Moves powder portions through air and settled piles (spec 6.1). Never through
## liquid: powder entering a liquid cell is handed to the solver as sediment.
## Sweeps bottom up over active chunks, alternating scan direction each tick.

const FALL_SPEED := 30.0
const LIQ_MIN := 0.125
const POWDER_SOLID := 0.5
const BODY_SOLID := 0.5
const EPS := 1e-6
## Returned by _move when the portion left the cell world.
const HANDED_OFF := -2

var rng := RandomNumberGenerator.new()
var flip := false

var _moved := PackedInt32Array()


func run(world: CellWorld, props: CellProps, sleep: ChunkSleep, dt: float) -> void:
	var n := world.cell_count
	if _moved.size() != n:
		_moved.resize(n)
	_moved.fill(0)
	flip = not flip
	for y in range(world.height - 1, -1, -1):
		for xi in range(world.width):
			var x := (world.width - 1 - xi) if flip else xi
			var cell := world.idx(x, y)
			if world.count[cell] == 0 or world.mask[cell] == CellWorld.MASK_WALL:
				continue
			if not sleep.is_active(cell):
				continue
			_process_cell(world, props, sleep, cell, dt)


func _process_cell(world: CellWorld, props: CellProps, sleep: ChunkSleep, cell: int, dt: float) -> void:
	var s := 0
	while s < world.count[cell]:
		var i := cell * CellWorld.SLOTS + s
		var is_powder := world.owner[i] == CellWorld.OWNER_POWDER and world.solvent[i] == -1
		if not is_powder or world.amount[i] <= EPS:
			s += 1
			continue
		var budget := FALL_SPEED * dt + world.fall_carry[cell]
		world.fall_carry[cell] = 0.0
		var cur := cell
		var cur_slot := s
		while budget > 0.0:
			var dst := _pick_target(world, props, cur, cur_slot)
			if dst < 0:
				break
			var f := _speed_factor(world, props, cur, cur_slot, dst)
			if f <= 0.0:
				break
			var cost := 1.0 / f
			if budget < cost:
				break
			budget -= cost
			var moved := _move(world, props, sleep, cur, cur_slot, dst)
			if cur != cell:
				world.compact(cur)
			if moved < 0:
				break
			cur = int(float(moved) / float(CellWorld.SLOTS))
			cur_slot = moved % CellWorld.SLOTS
		world.fall_carry[cur] = minf(budget, 1.0)
		s += 1
	world.compact(cell)
	if _moved[cell] == 0 and world.powder_amount(cell) > 0.0:
		world.settled[cell] = 1


func _pick_target(world: CellWorld, props: CellProps, cur: int, s: int) -> int:
	## Straight down when it can take the portion, else a random diagonal.
	var x := world.cell_x(cur)
	var y := world.cell_y(cur)
	if y + 1 >= world.height:
		return -1
	var below := cur + world.width
	if _can_enter(world, props, cur, s, below):
		return below
	var has_left := x > 0
	var has_right := x + 1 < world.width
	var first := -1
	var second := -1
	if rng.randf() < 0.5:
		first = below - 1 if has_left else -1
		second = below + 1 if has_right else -1
	else:
		first = below + 1 if has_right else -1
		second = below - 1 if has_left else -1
	if first >= 0 and _can_enter(world, props, cur, s, first):
		return first
	if second >= 0 and _can_enter(world, props, cur, s, second):
		return second
	return -1


func _can_enter(world: CellWorld, props: CellProps, cur: int, s: int, dst: int) -> bool:
	if world.mask[dst] == CellWorld.MASK_WALL:
		return false
	if world.body_coverage(dst) >= BODY_SOLID:
		return false
	if world.room(dst) > EPS:
		return true
	if world.liquid_amount(dst) >= LIQ_MIN:
		return true
	var rho := props.density[world.substance[cur * CellWorld.SLOTS + s]]
	if world.room_taking_density(dst, props) >= rho:
		return false
	return _lightest_powder_slot(world, props, dst, rho) >= 0


func _speed_factor(world: CellWorld, props: CellProps, cur: int, s: int, dst: int) -> float:
	## 1 into room or liquid; the density-difference fraction when sinking
	## through lighter powder.
	if world.room(dst) > EPS or world.liquid_amount(dst) >= LIQ_MIN:
		return 1.0
	var rho := props.density[world.substance[cur * CellWorld.SLOTS + s]]
	return clampf((rho - world.room_taking_density(dst, props)) / rho, 0.0, 1.0)


func _move(world: CellWorld, props: CellProps, sleep: ChunkSleep, src: int, s: int, dst: int) -> int:
	## One step of slot s from src into dst, which _can_enter accepted. Returns
	## dst * SLOTS + slot of the moved portion, HANDED_OFF when it became a spawn
	## request, or -1 when nothing moved.
	var i := src * CellWorld.SLOTS + s
	var sub := world.substance[i]
	var m := world.amount[i]
	var r := world.room(dst)
	if r > EPS:
		var taken := minf(m, r)
		if world.gas_quantity(dst) > EPS:
			_push_gas_back(world, props, dst, src, taken / r)
		var dst_slot := world.move_amount(src, s, dst, taken, props)
		if dst_slot < 0:
			return -1
		_mark(world, sleep, src, dst)
		return dst * CellWorld.SLOTS + dst_slot
	if world.liquid_amount(dst) >= LIQ_MIN:
		world.spawn_requests.append({
			"cell": dst, "substance": sub, "kind": CellWorld.KIND_SEDIMENT,
			"amount": m, "temperature": world.temperature[src],
		})
		world.amount[i] = 0.0
		_mark(world, sleep, src, dst)
		return HANDED_OFF
	var lighter := _lightest_powder_slot(world, props, dst, props.density[sub])
	if lighter < 0:
		return -1
	var j := dst * CellWorld.SLOTS + lighter
	var sw := minf(m, world.amount[j])
	var t_src := world.temperature[src]
	world.amount[i] -= sw
	var up := world.move_amount(dst, lighter, src, sw, props)
	if up < 0:
		world.amount[i] += sw
		return -1
	var dst_slot := world.add_with_energy(dst, sub, sw, CellWorld.OWNER_POWDER, t_src, props)
	if dst_slot < 0:
		world.move_amount(src, up, dst, sw, props)
		world.amount[i] += sw
		return -1
	world.compact(dst)
	_mark(world, sleep, src, dst)
	return dst * CellWorld.SLOTS + world.find_portion(dst, sub, CellWorld.OWNER_POWDER)


func _push_gas_back(world: CellWorld, props: CellProps, dst: int, src: int, frac: float) -> void:
	## Gas in the entered cell moves to the vacated cell in proportion to the
	## room taken, so the gas density of the entered cell is unchanged.
	var n := world.count[dst]
	for t in range(n):
		var j := dst * CellWorld.SLOTS + t
		if world.owner[j] == CellWorld.OWNER_GAS:
			world.move_amount(dst, t, src, world.amount[j] * frac, props)
	world.compact(dst)


func _lightest_powder_slot(world: CellWorld, props: CellProps, cell: int, rho: float) -> int:
	## Slot of the lightest powder portion lighter than rho, or -1.
	var best := -1
	var best_rho := rho
	var base := cell * CellWorld.SLOTS
	for t in range(world.count[cell]):
		var j := base + t
		if world.owner[j] != CellWorld.OWNER_POWDER or world.solvent[j] != -1 or world.amount[j] <= EPS:
			continue
		var d := props.density[world.substance[j]]
		if d < best_rho:
			best_rho = d
			best = t
	return best


func _mark(world: CellWorld, sleep: ChunkSleep, src: int, dst: int) -> void:
	sleep.mark_cell(src)
	sleep.mark_cell(dst)
	_moved[src] = 1
	_moved[dst] = 1
	world.settled[src] = 0
	world.settled[dst] = 0
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: all eleven `powder_` entries `[PASS]`. If `powder_piles` fails on which corner received the second grain, the test is still correct: it only checks the sum of both corners.

- [ ] **Step 5: Commit**

```bash
git add src/cells/powder_pass.gd src/cells/powder_pass.gd.uid tests/unit/test_powder_pass.gd tests/unit/test_powder_pass.gd.uid
git commit -m "feat(cells): PowderPass falling, piling, density swaps, liquid handoff

Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV"
```

---

### Task 8: Gas pass

**Files:**
- Create: `src/cells/gas_pass.gd`
- Test: `tests/unit/test_gas_pass.gd`

**Interfaces:**
- Consumes: `CellWorld`, `CellProps` (`air_id`), `ChunkSleep`.
- Produces: `GasPass` with `R_MIN`, `PRESSURE_RATE`, `BUOY_RATE`, `DIFF_RATE`, `SKY_RATE`, `T_ZERO`, `CAP`; `static tau(world, cell) -> float`, `static pressure(world, cell) -> float`, `static density_index(world, props, cell) -> float`; `run(world: CellWorld, props: CellProps, sky_cells: PackedInt32Array, sleep: ChunkSleep, dt: float)`. Appends gas entries to `world.spawn_requests`.

Definitions (spec 6.5 as refined): `tau = (T_AMBIENT + 273) / (T + 273)`; pressure `P = Q / max(room, R_MIN) / tau`, so one unit of ambient air in an empty cell has pressure 1; density index `d = sum(Q_s * rho_s) / Q * tau`, the mean reference density of the mix. Every exchange moves at most `CAP` = a quarter of the source quantity per tick. Buoyancy is per substance: in a vertical pair, substance `s` in the lower cell climbs by `BUOY_RATE * dt * Q_s * clamp((d_upper - rho_s * tau_lower) / d_upper, 0, 1)` and substance `s` in the upper cell sinks by `BUOY_RATE * dt * Q_s * clamp((rho_s * tau_upper - d_lower) / d_lower, 0, 1)`. Air over steam therefore separates (steam ends on top) while hot air under cold air mixes until the temperatures match, which is convection.

- [ ] **Step 1: Write the failing test**

Create `tests/unit/test_gas_pass.gd`:

```gdscript
class_name TestGasPass
extends RefCounted
## Unit tests for the atmosphere gas pass (spec 6.5).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const DT := CellWorld.TICK_DT
const NO_SKY := PackedInt32Array()


static func run_tests() -> Array:
	return [
		_test_pressure_definition(),
		_test_pressure_flattens_and_conserves(),
		_test_light_gas_rises_through_heavy(),
		_test_hot_air_convects(),
		_test_diffusion_mixes_sideways(),
		_test_walls_block(),
		_test_trapped_gas_becomes_request(),
		_test_sky_relaxes(),
		_test_dust_is_compacted(),
		_test_sleeping_chunk_is_skipped(),
	]


static func _gas(world: CellWorld, x: int, y: int, sub: int, q: float) -> void:
	world.add_portion(world.idx(x, y), sub, q, CellWorld.OWNER_GAS)


static func _gas_of(world: CellWorld, x: int, y: int, sub: int) -> float:
	var c := world.idx(x, y)
	var s := world.find_portion(c, sub, CellWorld.OWNER_GAS)
	return 0.0 if s < 0 else world.amount[c * CellWorld.SLOTS + s]


static func _test_pressure_definition() -> Dictionary:
	var w := CellWorld.new(2, 1)
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.AIR, 1.0)
	w.temperature[w.idx(1, 0)] = 313.0
	var ok := is_equal_approx(GasPass.pressure(w, w.idx(0, 0)), 1.0)
	ok = ok and H.near(GasPass.pressure(w, w.idx(1, 0)), 2.0, 1e-5)
	w.add_portion(w.idx(0, 0), H.SAND, 0.5, CellWorld.OWNER_POWDER)
	ok = ok and H.near(GasPass.pressure(w, w.idx(0, 0)), 2.0, 1e-5)
	return H.result("gas_pressure_definition", ok, "pressure 1 at ambient; doubles at 313 or in half the room")


static func _test_pressure_flattens_and_conserves() -> Dictionary:
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2.0)
	var s := H.all_active(w)
	var gp := GasPass.new()
	for _i in range(100):
		gp.run(w, p, NO_SKY, s, DT)
	var lo := 10.0
	var hi := 0.0
	for cell in range(w.cell_count):
		lo = minf(lo, w.gas_quantity(cell))
		hi = maxf(hi, w.gas_quantity(cell))
	var ok := H.near(H.total_amount(w, H.AIR), 2.0, 1e-5) and hi - lo < 0.02
	return H.result("gas_pressure_flattens", ok, "a puff spreads to a uniform 0.125 per cell")


static func _test_light_gas_rises_through_heavy() -> Dictionary:
	var w := CellWorld.new(1, 2)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 1, H.STEAM, 1.0)
	var s := H.all_active(w)
	var gp := GasPass.new()
	for _i in range(100):
		gp.run(w, p, NO_SKY, s, DT)
	var ok := _gas_of(w, 0, 0, H.STEAM) > 0.6 and _gas_of(w, 0, 1, H.AIR) > 0.6
	ok = ok and H.near(H.total_amount(w, H.AIR) + H.total_amount(w, H.STEAM), 2.0, 1e-5)
	return H.result("gas_light_rises", ok, "steam under air ends mostly on top, against diffusion")


static func _test_hot_air_convects() -> Dictionary:
	var w := CellWorld.new(1, 2)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 0, 1, H.AIR, 1.0)
	w.temperature[w.idx(0, 1)] = 100.0
	var e0 := H.total_energy(w, p)
	GasPass.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var ok := (w.temperature[w.idx(0, 0)] > 20.0 and w.temperature[w.idx(0, 1)] < 100.0
		and H.near(H.total_energy(w, p), e0, 1e-6))
	return H.result("gas_convection", ok, "hot air below carries energy upward")


static func _test_diffusion_mixes_sideways() -> Dictionary:
	var w := CellWorld.new(2, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 1.0)
	_gas(w, 1, 0, H.STEAM, 1.0)
	var s := H.all_active(w)
	var gp := GasPass.new()
	for _i in range(100):
		gp.run(w, p, NO_SKY, s, DT)
	var ok := H.near(_gas_of(w, 0, 0, H.AIR), 0.5, 0.05) and H.near(_gas_of(w, 1, 0, H.STEAM), 0.5, 0.05)
	ok = ok and H.near(H.total_amount(w, H.AIR), 1.0, 1e-5)
	return H.result("gas_diffusion", ok, "side by side gases mix to half and half")


static func _test_walls_block() -> Dictionary:
	var w := CellWorld.new(3, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2.0)
	w.mask[w.idx(1, 0)] = CellWorld.MASK_WALL
	var s := H.all_active(w)
	var gp := GasPass.new()
	for _i in range(10):
		gp.run(w, p, NO_SKY, s, DT)
	var ok := is_equal_approx(w.gas_quantity(w.idx(0, 0)), 2.0) and w.count[w.idx(1, 0)] == 0
	ok = ok and w.count[w.idx(2, 0)] == 0
	return H.result("gas_walls_block", ok, "no gas crosses or enters a wall")


static func _test_trapped_gas_becomes_request() -> Dictionary:
	var w := CellWorld.new(1, 1)
	var p := H.make_props()
	w.add_portion(0, H.WATER, 1.0, CellWorld.OWNER_LIQUID)
	_gas(w, 0, 0, H.AIR, 0.5)
	w.temperature[0] = 30.0
	GasPass.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var ok := w.spawn_requests.size() == 1 and is_equal_approx(w.gas_quantity(0), 0.0)
	if ok:
		var req: Dictionary = w.spawn_requests[0]
		ok = (int(req["kind"]) == CellWorld.KIND_GAS and int(req["substance"]) == H.AIR
			and is_equal_approx(float(req["amount"]), 0.5) and is_equal_approx(float(req["temperature"]), 30.0))
	return H.result("gas_trapped", ok, "gas in a full liquid cell becomes a gas spawn request")


static func _test_sky_relaxes() -> Dictionary:
	var w := CellWorld.new(1, 1)
	var p := H.make_props()
	_gas(w, 0, 0, H.STEAM, 1.0)
	w.temperature[0] = 100.0
	GasPass.new().run(w, p, PackedInt32Array([0]), H.all_active(w), DT)
	var ok := (H.near(_gas_of(w, 0, 0, H.STEAM), 0.5, 1e-6) and H.near(_gas_of(w, 0, 0, H.AIR), 0.5, 1e-6)
		and H.near(w.temperature[0], 60.0, 1e-6))
	return H.result("gas_sky", ok, "a sky cell moves halfway to ambient air per tick at SKY_RATE 5")


static func _test_dust_is_compacted() -> Dictionary:
	var w := CellWorld.new(3, 3)
	var p := H.make_props()
	_gas(w, 1, 1, H.STEAM, 1e-8)
	GasPass.new().run(w, p, NO_SKY, H.all_active(w), DT)
	var ok := w.count[w.idx(1, 1)] == 0
	return H.result("gas_dust_compacted", ok, "a quantity below AMOUNT_EPS does not keep its slot")


static func _test_sleeping_chunk_is_skipped() -> Dictionary:
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	_gas(w, 0, 0, H.AIR, 2.0)
	var s := ChunkSleep.new(w)
	s.begin_tick()
	s.begin_tick()
	GasPass.new().run(w, p, NO_SKY, s, DT)
	var ok := is_equal_approx(w.gas_quantity(w.idx(0, 0)), 2.0)
	return H.result("gas_sleeps", ok, "an inactive chunk exchanges nothing")
```

- [ ] **Step 2: Run it to verify it fails**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: parser errors naming `GasPass`; no `gas_` entries.

- [ ] **Step 3: Write `GasPass`**

Create `src/cells/gas_pass.gd`:

```gdscript
class_name GasPass
extends RefCounted
## Moves atmosphere gas between cells by pressure, buoyancy and diffusion
## (spec 6.5), turns trapped gas into spawn requests and relaxes open-sky cells.
## Pairs are visited once from the left or upper cell; a pair whose other cell
## sleeps is visited from the active one.

const R_MIN := 0.05
const PRESSURE_RATE := 2.0
const BUOY_RATE := 2.0
const DIFF_RATE := 0.2
const SKY_RATE := 5.0
const LIQ_MIN := 0.125
const T_ZERO := 273.0
## No exchange moves more than this fraction of a cell's quantity per tick.
const CAP := 0.25
const EPS := 1e-6
const MOVE_EPS := 1e-5

var flip := false


static func tau(world: CellWorld, cell: int) -> float:
	## Ambient absolute temperature over the cell's: below 1 when hot.
	return (CellWorld.T_AMBIENT + T_ZERO) / (world.temperature[cell] + T_ZERO)


static func pressure(world: CellWorld, cell: int) -> float:
	## Quantity over room at absolute temperature relative to ambient, so one
	## unit of ambient air in an empty cell has pressure 1.
	var r := maxf(world.room(cell), R_MIN)
	return world.gas_quantity(cell) / r / tau(world, cell)


static func density_index(world: CellWorld, props: CellProps, cell: int) -> float:
	## Mean reference density of the cell's gas mix per unit quantity, corrected
	## to ambient temperature; 0 when the cell holds no gas. Differences in
	## quantity are pressure's business and do not enter here.
	var q := 0.0
	var m := 0.0
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] == CellWorld.OWNER_GAS:
			q += world.amount[i]
			m += world.amount[i] * props.density[world.substance[i]]
	if q <= EPS:
		return 0.0
	return m / q * tau(world, cell)


func run(world: CellWorld, props: CellProps, sky_cells: PackedInt32Array, sleep: ChunkSleep, dt: float) -> void:
	flip = not flip
	for y in range(world.height):
		for xi in range(world.width):
			var x := (world.width - 1 - xi) if flip else xi
			var cell := world.idx(x, y)
			if world.mask[cell] == CellWorld.MASK_WALL or not sleep.is_active(cell):
				continue
			if x + 1 < world.width:
				_pair(world, props, sleep, cell, cell + 1, false, dt)
			if y + 1 < world.height:
				_pair(world, props, sleep, cell, cell + world.width, true, dt)
			if x > 0 and not sleep.is_active(cell - 1):
				_pair(world, props, sleep, cell - 1, cell, false, dt)
			if y > 0 and not sleep.is_active(cell - world.width):
				_pair(world, props, sleep, cell - world.width, cell, true, dt)
			_trap(world, sleep, cell)
			world.compact(cell)
	for cell in sky_cells:
		_relax_sky(world, props, sleep, cell, dt)


func _closed(world: CellWorld, cell: int) -> bool:
	## A cell with no room that holds liquid takes no gas.
	return world.room(cell) <= EPS and world.liquid_amount(cell) >= LIQ_MIN


func _pair(world: CellWorld, props: CellProps, sleep: ChunkSleep, a: int, b: int, vertical: bool, dt: float) -> void:
	## a is the left or upper cell, b the right or lower one.
	if world.mask[a] == CellWorld.MASK_WALL or world.mask[b] == CellWorld.MASK_WALL:
		return
	var qa := world.gas_quantity(a)
	var qb := world.gas_quantity(b)
	if qa <= EPS and qb <= EPS:
		return
	var a_closed := _closed(world, a)
	var b_closed := _closed(world, b)
	var flux := PRESSURE_RATE * (pressure(world, a) - pressure(world, b)) * dt
	if flux > 0.0 and qa > EPS and not b_closed:
		_move_fraction(world, props, sleep, a, b, minf(flux, CAP * qa) / qa)
	elif flux < 0.0 and qb > EPS and not a_closed:
		_move_fraction(world, props, sleep, b, a, minf(-flux, CAP * qb) / qb)
	if a_closed or b_closed:
		return
	if vertical:
		_buoyancy(world, props, sleep, a, b, dt)
	_diffusion(world, props, sleep, a, b, dt)


func _move_fraction(world: CellWorld, props: CellProps, sleep: ChunkSleep, src: int, dst: int, frac: float) -> void:
	## Moves this fraction of every gas portion of src into dst, with its energy.
	if frac <= 0.0:
		return
	var n := world.count[src]
	var moved := 0.0
	for s in range(n):
		var i := src * CellWorld.SLOTS + s
		if world.owner[i] != CellWorld.OWNER_GAS:
			continue
		var q := world.amount[i] * frac
		if q <= MOVE_EPS:
			continue
		if world.move_amount(src, s, dst, q, props) >= 0:
			moved += q
	if moved > 0.0:
		sleep.mark_cell(src)
		sleep.mark_cell(dst)
	world.compact(src)


func _buoyancy(world: CellWorld, props: CellProps, sleep: ChunkSleep, u: int, l: int, dt: float) -> void:
	## Per substance: lighter gas in the lower cell climbs and heavier gas in the
	## upper cell sinks, each judged against the other cell's mean density.
	var d_u := density_index(world, props, u)
	var d_l := density_index(world, props, l)
	var tau_u := tau(world, u)
	var tau_l := tau(world, l)
	var moved := 0.0
	if d_u > EPS:
		var n_l := world.count[l]
		for s in range(n_l):
			var i := l * CellWorld.SLOTS + s
			if world.owner[i] != CellWorld.OWNER_GAS:
				continue
			var lift := clampf((d_u - props.density[world.substance[i]] * tau_l) / d_u, 0.0, 1.0)
			var q := minf(BUOY_RATE * dt * lift, CAP) * world.amount[i]
			if q > MOVE_EPS and world.move_amount(l, s, u, q, props) >= 0:
				moved += q
	if d_l > EPS:
		var n_u := world.count[u]
		for s in range(n_u):
			var i := u * CellWorld.SLOTS + s
			if world.owner[i] != CellWorld.OWNER_GAS:
				continue
			var sink := clampf((props.density[world.substance[i]] * tau_u - d_l) / d_l, 0.0, 1.0)
			var q := minf(BUOY_RATE * dt * sink, CAP) * world.amount[i]
			if q > MOVE_EPS and world.move_amount(u, s, l, q, props) >= 0:
				moved += q
	if moved > 0.0:
		sleep.mark_cell(u)
		sleep.mark_cell(l)
	world.compact(u)
	world.compact(l)


func _diffusion(world: CellWorld, props: CellProps, sleep: ChunkSleep, a: int, b: int, dt: float) -> void:
	## Mixes composition toward equal mole fractions without net quantity flow.
	var qa := world.gas_quantity(a)
	var qb := world.gas_quantity(b)
	if qa <= EPS or qb <= EPS:
		return
	var qmin := minf(qa, qb)
	var subs := PackedInt32Array()
	_collect_gas_substances(world, a, subs)
	_collect_gas_substances(world, b, subs)
	var moved := 0.0
	for sub in subs:
		var xa := _gas_of(world, a, sub) / qa
		var xb := _gas_of(world, b, sub) / qb
		var d := DIFF_RATE * (xa - xb) * dt * qmin
		if d > MOVE_EPS:
			moved += _move_substance(world, props, a, b, sub, minf(d, CAP * _gas_of(world, a, sub)))
		elif d < -MOVE_EPS:
			moved += _move_substance(world, props, b, a, sub, minf(-d, CAP * _gas_of(world, b, sub)))
	if moved > 0.0:
		sleep.mark_cell(a)
		sleep.mark_cell(b)
	world.compact(a)
	world.compact(b)


func _collect_gas_substances(world: CellWorld, cell: int, out: PackedInt32Array) -> void:
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] == CellWorld.OWNER_GAS and not out.has(world.substance[i]):
			out.append(world.substance[i])


func _gas_of(world: CellWorld, cell: int, sub: int) -> float:
	var s := world.find_portion(cell, sub, CellWorld.OWNER_GAS)
	return 0.0 if s < 0 else world.amount[cell * CellWorld.SLOTS + s]


func _move_substance(world: CellWorld, props: CellProps, src: int, dst: int, sub: int, q: float) -> float:
	var s := world.find_portion(src, sub, CellWorld.OWNER_GAS)
	if s < 0 or q <= 0.0:
		return 0.0
	return q if world.move_amount(src, s, dst, q, props) >= 0 else 0.0


func _trap(world: CellWorld, sleep: ChunkSleep, cell: int) -> void:
	## Gas in a cell with no room and liquid becomes solver particles (spec 6.5).
	if not _closed(world, cell):
		return
	var total := 0.0
	var dominant := 0
	var dominant_q := 0.0
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] != CellWorld.OWNER_GAS:
			continue
		total += world.amount[i]
		if world.amount[i] > dominant_q:
			dominant_q = world.amount[i]
			dominant = world.substance[i]
		world.amount[i] = 0.0
	if total <= EPS:
		return
	world.spawn_requests.append({
		"cell": cell, "substance": dominant, "kind": CellWorld.KIND_GAS,
		"amount": total, "temperature": world.temperature[cell],
	})
	sleep.mark_cell(cell)


func _relax_sky(world: CellWorld, props: CellProps, sleep: ChunkSleep, cell: int, dt: float) -> void:
	## Open-sky cells drift toward one unit of ambient air at ambient temperature.
	var rate := minf(1.0, SKY_RATE * dt)
	var base := cell * CellWorld.SLOTS
	var changed := 0.0
	var has_air := false
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] != CellWorld.OWNER_GAS:
			continue
		var delta: float
		if world.substance[i] == props.air_id:
			has_air = true
			delta = (1.0 - world.amount[i]) * rate
		else:
			delta = -world.amount[i] * rate
		world.amount[i] += delta
		changed += absf(delta)
	if not has_air and props.air_id > 0:
		world.add_portion(cell, props.air_id, rate, CellWorld.OWNER_GAS)
		changed += rate
	var t_delta := (CellWorld.T_AMBIENT - world.temperature[cell]) * rate
	world.temperature[cell] += t_delta
	changed += absf(t_delta)
	world.compact(cell)
	if changed > MOVE_EPS:
		sleep.mark_cell(cell)
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: all ten `gas_` entries `[PASS]`.

- [ ] **Step 5: Commit**

```bash
git add src/cells/gas_pass.gd src/cells/gas_pass.gd.uid tests/unit/test_gas_pass.gd tests/unit/test_gas_pass.gd.uid
git commit -m "feat(cells): GasPass pressure, per-substance buoyancy, diffusion, trap and sky

Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV"
```

---

### Task 9: CellTick

**Files:**
- Create: `src/cells/cell_tick.gd`
- Test: `tests/unit/test_cell_tick.gd`

**Interfaces:**
- Consumes: `Vessel.burner_cells`, `boundary_cells`, `sky_cells`; `HeatPass.run`, `PowderPass.run`, `GasPass.run`.
- Produces: `CellTick` with `world`, `props`, `vessel`, `sleep: ChunkSleep`, `heat: HeatPass`, `powder: PowderPass`, `gas: GasPass`, `tick_index: int`, `run_seed: int`, `timings_ms: Dictionary` (keys `sleep`, `heat`, `powder`, `gas`, `total`), `messages: PackedStringArray`; `_init(world, props, vessel)`, `run_tick()`.

- [ ] **Step 1: Write the failing test**

Create `tests/unit/test_cell_tick.gd`:

```gdscript
class_name TestCellTick
extends RefCounted
## Unit tests for the tick order, timings and determinism (spec 6.7, 10.2).

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_runs_and_reports(),
		_test_deterministic_for_a_seed(),
		_test_reports_spawn_requests(),
	]


static func _scene(seed_value: int) -> CellTick:
	var w := CellWorld.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorld.MASK_WALL:
			w.add_portion(cell, H.AIR, 1.0, CellWorld.OWNER_GAS)
	for x in range(5, 11):
		w.add_portion(w.idx(x, 3), H.SAND, 1.0, CellWorld.OWNER_POWDER)
		w.add_portion(w.idx(x, 4), H.ASH, 1.0, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(8, 9), H.STEAM, 1.0, CellWorld.OWNER_GAS)
	w.temperature[w.idx(8, 9)] = 100.0
	var t := CellTick.new(w, p, v)
	t.run_seed = seed_value
	t.heat.burner_on = true
	return t


static func _test_runs_and_reports() -> Dictionary:
	var t := _scene(1)
	t.run_tick()
	var ok := t.tick_index == 1 and t.timings_ms.has("total") and t.timings_ms.has("powder")
	ok = ok and float(t.timings_ms["total"]) >= 0.0
	ok = ok and t.world.find_portion(t.world.idx(8, 3), H.SAND, CellWorld.OWNER_POWDER) == -1
	return H.result("tick_runs", ok, "one tick moves sand and reports timings")


static func _test_deterministic_for_a_seed() -> Dictionary:
	var a := _scene(5)
	var b := _scene(5)
	for _i in range(20):
		a.run_tick()
		b.run_tick()
	var ok := (a.world.substance == b.world.substance and a.world.amount == b.world.amount
		and a.world.temperature == b.world.temperature and a.world.count == b.world.count)
	return H.result("tick_deterministic", ok, "same seed and inputs give identical arrays after 20 ticks")


static func _test_reports_spawn_requests() -> Dictionary:
	var t := _scene(2)
	t.world.add_portion(t.world.idx(8, 6), H.WATER, 1.0, CellWorld.OWNER_LIQUID)
	t.run_tick()
	t.run_tick()
	var ok := false
	for m in t.messages:
		if m.contains("spawn request"):
			ok = true
	return H.result("tick_messages", ok, "sand reaching water produces a spawn request message")
```

- [ ] **Step 2: Run it to verify it fails**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: parser errors naming `CellTick`; no `tick_` entries.

- [ ] **Step 3: Write `CellTick`**

Create `src/cells/cell_tick.gd`:

```gdscript
class_name CellTick
extends RefCounted
## Runs one cell-world tick in spec 10.2 order. Synchronous in plan 1. Plan 4
## calls run_tick from a worker thread unchanged, which is why nothing in here
## touches the scene tree: messages and timings are collected, not logged.

var world: CellWorld
var props: CellProps
var vessel: Vessel
var sleep: ChunkSleep
var heat := HeatPass.new()
var powder := PowderPass.new()
var gas := GasPass.new()
var tick_index := 0
var run_seed := 42
## Milliseconds per pass from the last tick: sleep, heat, powder, gas, total.
var timings_ms: Dictionary = {}
## Warnings produced by the last tick, for the game log.
var messages := PackedStringArray()


func _init(p_world: CellWorld, p_props: CellProps, p_vessel: Vessel) -> void:
	world = p_world
	props = p_props
	vessel = p_vessel
	sleep = ChunkSleep.new(world)


func run_tick() -> void:
	var dt := CellWorld.TICK_DT
	messages.clear()
	world.begin_tick()
	powder.rng.seed = hash([run_seed, tick_index])
	var t0 := Time.get_ticks_usec()
	sleep.begin_tick()
	var t1 := Time.get_ticks_usec()
	heat.run(world, props, vessel.burner_cells, vessel.boundary_cells, sleep, dt)
	var t2 := Time.get_ticks_usec()
	powder.run(world, props, sleep, dt)
	var t3 := Time.get_ticks_usec()
	gas.run(world, props, vessel.sky_cells, sleep, dt)
	var t4 := Time.get_ticks_usec()
	timings_ms = {
		"sleep": (t1 - t0) / 1000.0,
		"heat": (t2 - t1) / 1000.0,
		"powder": (t3 - t2) / 1000.0,
		"gas": (t4 - t3) / 1000.0,
		"total": (t4 - t0) / 1000.0,
	}
	if world.overflow_count > 0:
		messages.append("tick %d: %d portion overflows" % [tick_index, world.overflow_count])
	if not world.spawn_requests.is_empty():
		messages.append("tick %d: %d spawn requests and no solver to take them" % [tick_index, world.spawn_requests.size()])
	tick_index += 1
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: `[PASS] tick_runs`, `[PASS] tick_deterministic`, `[PASS] tick_messages`.

- [ ] **Step 5: Commit**

```bash
git add src/cells/cell_tick.gd src/cells/cell_tick.gd.uid tests/unit/test_cell_tick.gd tests/unit/test_cell_tick.gd.uid
git commit -m "feat(cells): CellTick runs the passes in order with seeding and timings

Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV"
```

---

### Task 10: Composition renderer

**Files:**
- Create: `src/cells/cell_compose.gdshader`
- Create: `src/cells/cell_renderer.gd`
- Test: `tests/unit/test_cell_renderer.gd`

**Interfaces:**
- Produces: `CellRenderer extends TextureRect` with `RENDER_SOLID`, `PARTIAL_BELOW`, `FLAG_PARTIAL`, `FLAG_WALL`, `heat_overlay: bool`; `setup(world, props)`, `update_cells(world)`, `static encode_cells(world: CellWorld, props: CellProps, out: PackedByteArray)`, `static build_palette(props: CellProps) -> Image`. Plan 2 adds `set_liquid_texture(tex: Texture2D)` and plan 3 writes the body image; both uniforms exist already and are empty here.

Encoding of the cell layer, RGBA8 per cell: R the substance id of the largest powder portion when its amount reaches `RENDER_SOLID` (walls: the wall material), G flags (`FLAG_PARTIAL` below `PARTIAL_BELOW`, `FLAG_WALL`), B the dominant non-air gas id, A its quantity mapped 0..2 to 0..255.

- [ ] **Step 1: Write the failing test**

Create `tests/unit/test_cell_renderer.gd`:

```gdscript
class_name TestCellRenderer
extends RefCounted
## Unit tests for the cell-layer encoding and palette (spec 11.1). Textures are
## not created here because the headless runner has no rendering device.

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_encode_cells(),
		_test_palette(),
	]


static func _test_encode_cells() -> Dictionary:
	var w := CellWorld.new(3, 2)
	var p := H.make_props()
	w.add_portion(w.idx(0, 0), H.SAND, 1.0, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(1, 0), H.SAND, 0.5, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(2, 0), H.SAND, 0.2, CellWorld.OWNER_POWDER)
	w.mask[w.idx(0, 1)] = CellWorld.MASK_WALL
	w.wall_substance[w.idx(0, 1)] = H.IRON
	w.add_portion(w.idx(1, 1), H.AIR, 1.0, CellWorld.OWNER_GAS)
	w.add_portion(w.idx(1, 1), H.STEAM, 1.0, CellWorld.OWNER_GAS)
	w.add_portion(w.idx(2, 1), H.ASH, 0.3, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(2, 1), H.SAND, 0.6, CellWorld.OWNER_POWDER)
	var bytes := PackedByteArray()
	bytes.resize(w.cell_count * 4)
	CellRenderer.encode_cells(w, p, bytes)
	var ok := bytes[0] == H.SAND and bytes[1] == 0 and bytes[2] == 0 and bytes[3] == 0
	ok = ok and bytes[4] == H.SAND and bytes[5] == CellRenderer.FLAG_PARTIAL
	ok = ok and bytes[8] == 0
	ok = ok and bytes[12] == H.IRON and bytes[13] == CellRenderer.FLAG_WALL
	ok = ok and bytes[16] == 0 and bytes[18] == H.STEAM and bytes[19] == 127
	ok = ok and bytes[20] == H.SAND and bytes[21] == CellRenderer.FLAG_PARTIAL
	return H.result("renderer_encode", ok, "solid id with partial flag, wall flag, gas id and quantity byte")


static func _test_palette() -> Dictionary:
	var p := H.make_props()
	var img := CellRenderer.build_palette(p)
	var full := img.get_pixel(H.SAND, 0)
	var partial := img.get_pixel(H.SAND, 1)
	var ok := img.get_width() == 256 and img.get_height() == 2
	ok = ok and full.is_equal_approx(Color(0.85, 0.75, 0.45, 1.0))
	ok = ok and partial.r < full.r and is_equal_approx(partial.a, 1.0)
	ok = ok and img.get_pixel(0, 0).a == 0.0
	return H.result("renderer_palette", ok, "row 0 full tone, row 1 darker, id 0 transparent")
```

- [ ] **Step 2: Run it to verify it fails**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: parser errors naming `CellRenderer`; no `renderer_` entries.

- [ ] **Step 3: Write the shader**

Create `src/cells/cell_compose.gdshader`:

```glsl
shader_type canvas_item;
render_mode unshaded;

// One flat colour per cell, chosen in spec 11.1 order:
// body, then powder, then liquid, then gas tint, else background.
uniform sampler2D cell_tex : filter_nearest, repeat_disable;    // R solid id, G flags, B gas id, A gas quantity
uniform sampler2D liquid_tex : filter_nearest, repeat_disable;  // R substance id, G density, B kind (plan 2)
uniform sampler2D body_tex : filter_nearest, repeat_disable;    // R substance id (plan 3)
uniform sampler2D palette_tex : filter_nearest, repeat_disable; // 256 x 2: full tone, partial tone
uniform sampler2D temp_tex : filter_nearest, repeat_disable;    // R temperature
uniform vec2 grid_size = vec2(96.0, 72.0);
uniform bool heat_overlay = false;
uniform vec4 background : source_color = vec4(0.08, 0.08, 0.10, 1.0);

vec4 palette(int id, int tone) {
	return texelFetch(palette_tex, ivec2(id, tone), 0);
}

void fragment() {
	ivec2 cell = ivec2(floor(UV * grid_size));
	vec4 c = texelFetch(cell_tex, cell, 0);
	vec4 l = texelFetch(liquid_tex, cell, 0);
	int body_id = int(texelFetch(body_tex, cell, 0).r * 255.0 + 0.5);
	int solid_id = int(c.r * 255.0 + 0.5);
	int flags = int(c.g * 255.0 + 0.5);
	int gas_id = int(c.b * 255.0 + 0.5);
	int liquid_id = int(l.r * 255.0 + 0.5);
	vec4 col = background;
	if (body_id > 0) {
		col = palette(body_id, 0);
	} else if (solid_id > 0) {
		col = palette(solid_id, (flags & 1) != 0 ? 1 : 0);
	} else if (liquid_id > 0) {
		col = palette(liquid_id, l.g < 0.75 ? 1 : 0);
	} else if (gas_id > 0) {
		col = mix(background, palette(gas_id, 0), clamp(c.a * 2.0, 0.0, 1.0));
	}
	if (heat_overlay) {
		float t = texelFetch(temp_tex, cell, 0).r;
		float k = clamp((t - 20.0) / 200.0, 0.0, 1.0);
		vec3 heat = mix(vec3(0.1, 0.2, 0.9), vec3(1.0, 0.2, 0.05), k);
		col.rgb = mix(col.rgb, heat, 0.6);
	}
	COLOR = vec4(col.rgb, 1.0);
}
```

- [ ] **Step 4: Write `CellRenderer`**

Create `src/cells/cell_renderer.gd`:

```gdscript
class_name CellRenderer
extends TextureRect
## Draws the cell world through one composition shader (spec 11.1). The cell
## layer and temperature textures are rewritten per tick; the liquid and body
## layers are empty until plans 2 and 3 fill them.

const SHADER := preload("res://src/cells/cell_compose.gdshader")
const RENDER_SOLID := 0.25
const PARTIAL_BELOW := 0.75
const FLAG_PARTIAL := 1
const FLAG_WALL := 2

var heat_overlay: bool = false:
	set(value):
		heat_overlay = value
		if material:
			(material as ShaderMaterial).set_shader_parameter("heat_overlay", value)

var _props: CellProps
var _w: int
var _h: int
var _cell_bytes := PackedByteArray()
var _cell_img: Image
var _cell_tex: ImageTexture
var _temp_img: Image
var _temp_tex: ImageTexture
var _liquid_tex: ImageTexture
var _body_img: Image
var _body_tex: ImageTexture
var _palette_tex: ImageTexture


func setup(world: CellWorld, props: CellProps) -> void:
	_props = props
	_w = world.width
	_h = world.height
	custom_minimum_size = Vector2(_w * CellWorld.CELL_PX, _h * CellWorld.CELL_PX)
	size = custom_minimum_size
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cell_bytes.resize(_w * _h * 4)
	_cell_img = Image.create_from_data(_w, _h, false, Image.FORMAT_RGBA8, _cell_bytes)
	_cell_tex = ImageTexture.create_from_image(_cell_img)
	_temp_img = Image.create_from_data(_w, _h, false, Image.FORMAT_RF, world.temperature.to_byte_array())
	_temp_tex = ImageTexture.create_from_image(_temp_img)
	var empty_rgba := PackedByteArray()
	empty_rgba.resize(_w * _h * 4)
	_liquid_tex = ImageTexture.create_from_image(Image.create_from_data(_w, _h, false, Image.FORMAT_RGBA8, empty_rgba))
	var empty_r := PackedByteArray()
	empty_r.resize(_w * _h)
	_body_img = Image.create_from_data(_w, _h, false, Image.FORMAT_R8, empty_r)
	_body_tex = ImageTexture.create_from_image(_body_img)
	_palette_tex = ImageTexture.create_from_image(build_palette(props))
	texture = _cell_tex
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("cell_tex", _cell_tex)
	mat.set_shader_parameter("liquid_tex", _liquid_tex)
	mat.set_shader_parameter("body_tex", _body_tex)
	mat.set_shader_parameter("palette_tex", _palette_tex)
	mat.set_shader_parameter("temp_tex", _temp_tex)
	mat.set_shader_parameter("grid_size", Vector2(_w, _h))
	mat.set_shader_parameter("heat_overlay", heat_overlay)
	material = mat
	update_cells(world)


func update_cells(world: CellWorld) -> void:
	## Rewrites the cell layer and temperature textures from the world. Called
	## once per tick.
	encode_cells(world, _props, _cell_bytes)
	_cell_img.set_data(_w, _h, false, Image.FORMAT_RGBA8, _cell_bytes)
	_cell_tex.update(_cell_img)
	_temp_img.set_data(_w, _h, false, Image.FORMAT_RF, world.temperature.to_byte_array())
	_temp_tex.update(_temp_img)


static func build_palette(props: CellProps) -> Image:
	## 256 x 2 RGBA8: row 0 the substance colour, row 1 a darker partial tone.
	var img := Image.create_empty(256, 2, false, Image.FORMAT_RGBA8)
	for id in range(mini(props.size(), 256)):
		var c := props.colors[id]
		if id == 0:
			img.set_pixel(0, 0, Color(0, 0, 0, 0))
			img.set_pixel(0, 1, Color(0, 0, 0, 0))
			continue
		c.a = 1.0
		img.set_pixel(id, 0, c)
		img.set_pixel(id, 1, c.darkened(0.3))
	return img


static func encode_cells(world: CellWorld, props: CellProps, out: PackedByteArray) -> void:
	## RGBA8 per cell: R largest powder substance at or above RENDER_SOLID (walls:
	## the wall material), G flags, B dominant non-air gas, A gas quantity 0..2.
	for cell in range(world.cell_count):
		var r := 0
		var g := 0
		var b := 0
		var a := 0
		if world.mask[cell] == CellWorld.MASK_WALL:
			r = world.wall_substance[cell]
			g = FLAG_WALL
		else:
			var best_amt := 0.0
			var gas_amt := 0.0
			var base := cell * CellWorld.SLOTS
			for s in range(world.count[cell]):
				var i := base + s
				var own := world.owner[i]
				if own == CellWorld.OWNER_POWDER and world.solvent[i] == -1:
					if world.amount[i] > best_amt:
						best_amt = world.amount[i]
						r = world.substance[i]
				elif own == CellWorld.OWNER_GAS and world.substance[i] != props.air_id:
					if world.amount[i] > gas_amt:
						gas_amt = world.amount[i]
						b = world.substance[i]
			if best_amt < RENDER_SOLID:
				r = 0
			elif best_amt < PARTIAL_BELOW:
				g = FLAG_PARTIAL
			a = int(clampf(gas_amt / 2.0, 0.0, 1.0) * 255.0)
		var o := cell * 4
		out[o] = r
		out[o + 1] = g
		out[o + 2] = b
		out[o + 3] = a
```

- [ ] **Step 5: Run the tests to verify they pass**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: `[PASS] renderer_encode`, `[PASS] renderer_palette`. The shader is checked visually in Task 12.

- [ ] **Step 6: Commit**

```bash
git add src/cells/cell_compose.gdshader src/cells/cell_compose.gdshader.uid src/cells/cell_renderer.gd src/cells/cell_renderer.gd.uid tests/unit/test_cell_renderer.gd tests/unit/test_cell_renderer.gd.uid
git commit -m "feat(cells): composition shader and CellRenderer cell layer

Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV"
```

---

### Task 11: Inspector

**Files:**
- Create: `src/cells/cell_inspector.gd`
- Test: `tests/unit/test_cell_inspector.gd`

**Interfaces:**
- Produces: `CellInspector extends PanelContainer` with `pinned_cell: int` (-1 when unpinned); `show_cell(world, props, sleep, cell)`, `static describe(world: CellWorld, props: CellProps, sleep: ChunkSleep, cell: int) -> String`, `static owner_name(own: int) -> String`.

- [ ] **Step 1: Write the failing test**

Create `tests/unit/test_cell_inspector.gd`:

```gdscript
class_name TestCellInspector
extends RefCounted
## Unit tests for the inspector text (spec 11.2).

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_describe_lists_portions(),
		_test_owner_names(),
	]


static func _test_describe_lists_portions() -> Dictionary:
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(2, 1)
	w.add_portion(c, H.SAND, 0.4, CellWorld.OWNER_POWDER)
	w.add_portion(c, H.AIR, 1.0, CellWorld.OWNER_GAS)
	w.add_portion(c, H.IRON, 0.25, CellWorld.OWNER_BODY_BASE + 3)
	w.temperature[c] = 42.5
	var text := CellInspector.describe(w, p, H.all_active(w), c)
	var ok := (text.contains("(2, 1)") and text.contains("42.5") and text.contains("Sand 0.40 powder")
		and text.contains("Air 1.00 gas") and text.contains("Iron 0.25 body 3")
		and text.contains("room 0.35") and text.contains("active"))
	w.mask[c] = CellWorld.MASK_WALL
	w.wall_substance[c] = H.IRON
	var wall_text := CellInspector.describe(w, p, H.all_active(w), c)
	ok = ok and wall_text.contains("wall") and wall_text.contains("Iron")
	return H.result("inspector_describe", ok, "coordinates, temperature, room, every portion with owner")


static func _test_owner_names() -> Dictionary:
	var ok := (CellInspector.owner_name(CellWorld.OWNER_POWDER) == "powder"
		and CellInspector.owner_name(CellWorld.OWNER_GAS) == "gas"
		and CellInspector.owner_name(CellWorld.OWNER_LIQUID) == "liquid"
		and CellInspector.owner_name(CellWorld.OWNER_BODY_BASE) == "body 0"
		and CellInspector.owner_name(CellWorld.OWNER_NONE) == "none")
	return H.result("inspector_owner_names", ok, "owner codes read as words")
```

- [ ] **Step 2: Run it to verify it fails**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: parser errors naming `CellInspector`; no `inspector_` entries.

- [ ] **Step 3: Write `CellInspector`**

Create `src/cells/cell_inspector.gd`:

```gdscript
class_name CellInspector
extends PanelContainer
## Hover panel listing a cell's portions, temperature and gas pressure
## (spec 11.2). Pinning keeps one cell on screen while the pointer moves.

## Cell kept on screen regardless of the pointer, -1 when none.
var pinned_cell := -1

var _label: Label


func _ready() -> void:
	custom_minimum_size = Vector2(300, 160)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.7)
	style.set_corner_radius_all(4)
	add_theme_stylebox_override("panel", style)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 13)
	add_child(_label)


func show_cell(world: CellWorld, props: CellProps, sleep: ChunkSleep, cell: int) -> void:
	_label.text = describe(world, props, sleep, cell)


static func describe(world: CellWorld, props: CellProps, sleep: ChunkSleep, cell: int) -> String:
	var mask_names := PackedStringArray(["open", "wall", "sky"])
	var lines := PackedStringArray()
	var state := "active" if sleep.is_active(cell) else "asleep"
	lines.append("cell (%d, %d)  %s  chunk %s" % [world.cell_x(cell), world.cell_y(cell), mask_names[world.mask[cell]], state])
	lines.append("T %.1f  room %.2f  P %.2f" % [world.temperature[cell], world.room(cell), GasPass.pressure(world, cell)])
	if world.mask[cell] == CellWorld.MASK_WALL:
		lines.append("wall material %s" % props.names[world.wall_substance[cell]])
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		var suffix := ""
		if world.solvent[i] >= 0:
			suffix = "  dissolved in slot %d" % world.solvent[i]
		lines.append("  %s %.2f %s%s" % [props.names[world.substance[i]], world.amount[i], owner_name(world.owner[i]), suffix])
	return "\n".join(lines)


static func owner_name(own: int) -> String:
	match own:
		CellWorld.OWNER_POWDER:
			return "powder"
		CellWorld.OWNER_GAS:
			return "gas"
		CellWorld.OWNER_LIQUID:
			return "liquid"
	if own >= CellWorld.OWNER_BODY_BASE:
		return "body %d" % (own - CellWorld.OWNER_BODY_BASE)
	return "none"
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `godot --headless --import --path . && godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: `[PASS] inspector_describe`, `[PASS] inspector_owner_names`.

- [ ] **Step 5: Commit**

```bash
git add src/cells/cell_inspector.gd src/cells/cell_inspector.gd.uid tests/unit/test_cell_inspector.gd tests/unit/test_cell_inspector.gd.uid
git commit -m "feat(cells): CellInspector hover panel text

Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV"
```

---

### Task 12: Sandbox scene

**Files:**
- Modify: `src/debug/perf_monitor.gd:43-60`
- Create: `src/cells/cells_sandbox.gd`, `src/cells/cells_sandbox.tscn`

**Interfaces:**
- Consumes: everything above; `SubstanceRegistry.substances`; `GameLog.log_event(message, color)`; `PerfMonitor.begin_timing/end_timing`; `FPSOverlay`.
- Produces: `PerfMonitor.report(system_name: String, elapsed_ms: float)`; the scene `res://src/cells/cells_sandbox.tscn`.

Keys: `B` burner on/off, `H` heat overlay, `P` pin or unpin the hovered cell, `R` reset, left mouse paints sand, right mouse adds steam. `F2` and `F3` stay the game log and perf monitor.

- [ ] **Step 1: Add `report()` to the perf monitor**

In `src/debug/perf_monitor.gd` replace `end_timing` (lines 43 to 60) with:

```gdscript
func end_timing(system_name: String) -> void:
	if system_name not in _timings:
		return
	var elapsed_us: int = Time.get_ticks_usec() - int(_timings[system_name])
	report(system_name, elapsed_us / 1000.0)


func report(system_name: String, elapsed_ms: float) -> void:
	## Shows a timing measured elsewhere, such as one pass inside the cell tick.
	if system_name not in _labels:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override("font_color", Color.WHITE)
		add_child(label)
		_labels[system_name] = label

	_labels[system_name].text = "%s: %.2f ms" % [system_name, elapsed_ms]

	if _log_enabled and _log_file:
		_log_file.store_line("%d,%s,%.3f" % [Time.get_ticks_msec(), system_name, elapsed_ms])
```

- [ ] **Step 2: Write the sandbox script**

Create `src/cells/cells_sandbox.gd`:

```gdscript
extends Node2D
## Standalone sandbox for the cell world: vessel, powder, gas, heat, renderer
## and inspector, no liquid solver and no bodies (plan 1 of the coarse-grid core).
## Run: godot --path . src/cells/cells_sandbox.tscn
## Keys: B burner, H heat overlay, P pin cell, R reset; left mouse paints sand,
## right mouse adds steam; F2 game log, F3 perf monitor.

## Physics frames per cell tick: 60 Hz over 10 Hz.
const TICK_FRAMES := 6
const STEAM_PER_FRAME := 0.1

var props: CellProps
var world: CellWorld
var vessel: Vessel
var tick: CellTick
var renderer: CellRenderer
var inspector: CellInspector
var game_log: GameLog
var perf: PerfMonitor
var fps: FPSOverlay

var _frame := 0
var _sand_id := 0
var _steam_id := 0
var _iron_id := 0


func _ready() -> void:
	props = CellProps.from_substances(SubstanceRegistry.substances)
	_sand_id = props.id_of("Sand")
	_steam_id = props.id_of("Steam")
	_iron_id = props.id_of("Iron Ingot")
	renderer = CellRenderer.new()
	add_child(renderer)
	_reset()
	inspector = CellInspector.new()
	inspector.position = Vector2(renderer.size.x + 16, 16)
	add_child(inspector)
	game_log = GameLog.new()
	game_log.position = Vector2(renderer.size.x + 16, 420)
	add_child(game_log)
	perf = PerfMonitor.new()
	add_child(perf)
	perf.position = Vector2(renderer.size.x + 16, 200)
	fps = FPSOverlay.new()
	add_child(fps)
	game_log.log_event("cells sandbox: B burner, H heat, P pin, R reset, LMB sand, RMB steam", Color.CYAN)


func _reset() -> void:
	world = CellWorld.new()
	vessel = Vessel.build(world, _iron_id)
	for cell in range(world.cell_count):
		if world.mask[cell] != CellWorld.MASK_WALL:
			world.add_portion(cell, props.air_id, 1.0, CellWorld.OWNER_GAS)
	tick = CellTick.new(world, props, vessel)
	renderer.setup(world, props)


func _physics_process(_delta: float) -> void:
	_frame += 1
	if _frame % TICK_FRAMES != 0:
		return
	tick.run_tick()
	for key in ["heat", "powder", "gas", "total"]:
		perf.report("tick %s" % key, float(tick.timings_ms[key]))
	for message in tick.messages:
		game_log.log_event(message, Color.ORANGE)
	perf.begin_timing("render")
	renderer.update_cells(world)
	perf.end_timing("render")


func _process(_delta: float) -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_paint(_sand_id, true)
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_paint(_steam_id, false)
	var cell := inspector.pinned_cell if inspector.pinned_cell >= 0 else _cell_under_mouse()
	if cell >= 0:
		inspector.show_cell(world, props, tick.sleep, cell)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match (event as InputEventKey).keycode:
		KEY_B:
			tick.heat.burner_on = not tick.heat.burner_on
			game_log.log_event("burner %s" % ("on" if tick.heat.burner_on else "off"), Color.YELLOW)
		KEY_H:
			renderer.heat_overlay = not renderer.heat_overlay
		KEY_P:
			inspector.pinned_cell = -1 if inspector.pinned_cell >= 0 else _cell_under_mouse()
		KEY_R:
			_reset()
			game_log.log_event("reset", Color.YELLOW)


func _cell_under_mouse() -> int:
	var local := renderer.get_local_mouse_position()
	var x := int(floor(local.x / float(CellWorld.CELL_PX)))
	var y := int(floor(local.y / float(CellWorld.CELL_PX)))
	if not world.in_bounds(x, y):
		return -1
	return world.idx(x, y)


func _paint(sub: int, as_powder: bool) -> void:
	## Writes a 3x3 blob at the pointer: powder fills the room, gas adds quantity.
	var centre := _cell_under_mouse()
	if centre < 0 or sub <= 0:
		return
	var cx := world.cell_x(centre)
	var cy := world.cell_y(centre)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var x := cx + dx
			var y := cy + dy
			if not world.in_bounds(x, y):
				continue
			var cell := world.idx(x, y)
			if world.mask[cell] == CellWorld.MASK_WALL:
				continue
			if as_powder:
				var r := world.room(cell)
				if r > 0.0:
					world.add_portion(cell, sub, r, CellWorld.OWNER_POWDER)
			else:
				world.add_portion(cell, sub, STEAM_PER_FRAME, CellWorld.OWNER_GAS)
			tick.sleep.mark_cell(cell)
```

Create `src/cells/cells_sandbox.tscn`:

```
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://src/cells/cells_sandbox.gd" id="1"]

[node name="CellsSandbox" type="Node2D"]
script = ExtResource("1")
```

- [ ] **Step 3: Import and check for warnings**

Run: `godot --headless --import --path . 2>&1 | grep -i "warning\|error"`
Expected: no lines for files under `src/cells/`, `src/debug/perf_monitor.gd` or `tests/unit/`. Fix every warning at its root before continuing.

- [ ] **Step 4: Run the sandbox and check each behaviour**

Run: `godot --path . src/cells/cells_sandbox.tscn`

Check, and leave the game running when done:
- The vessel draws as grey iron walls with the oval bottom; the air above the rim is background colour; the FPS overlay is visible.
- Left-drag above the vessel: sand falls in visible 10 Hz steps and piles with sloped sides; a pile against the wall stays.
- Right-drag inside the vessel: steam shows as a white tint, rises, spreads, and fades out through the open sky at the top.
- Press B, then H: the bottom wall cells turn red over a few seconds, and the air above them warms and rises (steam painted near the bottom rises faster than before).
- Hover a cell: the inspector lists its portions; press P to pin and unpin.
- Press F3: the perf monitor shows `tick heat`, `tick powder`, `tick gas`, `tick total` and `render`. Record `tick total` with an idle vessel and with a large sand pile falling; both go into the commit message.
- Press R: the vessel resets.

- [ ] **Step 5: Run the unit tests once more**

Run: `godot --path . --headless --script tests/unit/run_unit_tests.gd`
Expected: every suite passes, `Failed: 0`.

- [ ] **Step 6: Commit**

```bash
git add src/cells src/debug/perf_monitor.gd
git commit -m "feat(cells): sandbox scene with painting, burner, heat overlay and inspector

Idle tick total: <ms> ms; falling pile: <ms> ms (M5 Max).

Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV"
```

Replace both `<ms>` with the numbers read from the perf monitor.

---

### Task 13: Coverage audit — every plan-1 simulation rule has a unit test

**Files:**
- Create: `tests/COVERAGE.md` (the feature-to-test matrix; plans 2 to 4 extend it)
- Modify: whichever `tests/unit/test_*.gd` suites own the gaps found (append tests; never rename or weaken an existing test)
- Modify, only if a new test exposes a defect: the `src/cells/` file at fault, in its own commit, reported as a concern

**Interfaces:**
- Consumes: every class and test helper of Tasks 1 to 12.
- Produces: `tests/COVERAGE.md` with no `GAP` rows; the unit suite as the executable definition of plan 1's behaviour.

**Why this task exists.** The user's standing requirement (2026-10-12): every feature of the simulation is unit tested — reactions, heat transfer, every pass and every interaction. The per-task suites pin the examples their briefs chose; this task walks the spec rule by rule and pins the rest. Plans 2 to 4 each end with the same audit, and plan 2 also carries one test per reaction rule and phase change plus the substance-pair interaction matrix (spec 13.1).

- [ ] **Step 1: Build the matrix**

Create `tests/COVERAGE.md` with one row per rule, formula, threshold or behaviour the spec states in plan 1's sections (4.1 to 4.4, 5, 6.1, 6.5, 6.7, 7.1 to 7.3, 10.2 synchronous, 11.1, 11.2). Columns: `| spec | behaviour | test(s) | status |`, status `pinned` (name the test functions that assert it) or `GAP`. Start from the seed list below, then re-read each spec section and add every rule the seed list misses; a rule in the spec with no row is a failed audit.

Seed rows (one line each; split a line into several rows when its parts are pinned by different tests):

- 4.2 a cell holds up to `SLOTS` portions (substance, amount, owner, solvent) and one temperature; arrays sized by `cell_count`; `idx`/`cell_x`/`cell_y` round-trip; `in_bounds` at all four edges.
- 4.3 room is one minus the room-taking amounts; gas and dissolved portions take no room; wall cells have room 0.
- 4.3 `add_portion` merges on (substance, owner, solvent) and takes a new slot for a new key; a seventh distinct portion returns -1, counts an overflow, changes no amount (Review Focus 1: assert the six kept amounts and that the refused substance is absent).
- 4.3 `compact` drops portions at or below `AMOUNT_EPS` and orphaned solutes, re-points surviving solutes, clears vacated slots.
- 4.3 `move_amount` clamps to the stored amount, carries energy at the source temperature, returns -1 for an empty source and for a full destination (destination untouched, overflow counted).
- 4.3 `begin_tick` resets `spawn_requests`, `overflow_count` and whatever else the code resets; spawn request entries carry cell, substance, kind, amount, temperature.
- 4.4 vessel: rows above the rim open, side walls, bowl ellipse, the lowest open cell of every interior column has its burner wall below it (exactly one per column, 92 at 96x72), 118 sky cells, 213 edge walls (burner cells excluded: a source is not a sink), boundary = edge walls then sky with no duplicates and no burner cell, an 8x8 world builds without error, `build` writes only `mask` and `wall_substance` and is idempotent.
- 5 defaults `heat_capacity` 1, latent heats 0, `support_strength` 10; air, sand, lead values; water, steam, ice, iron thermal values; ids 17 to 19 appended; `CellProps.from_substances` mirrors registry ids, tolerates `null` past index 0, `air_id` is 0 without an Air entry.
- 5 / 7.1 mass is amount times density; thermal mass is mass times heat capacity, walls at amount 1; `thermal_mass` floors at `M_MIN`, `thermal_mass_raw` does not; an empty open cell has no energy and its first arrival sets its temperature (also below `M_MIN`); a same-temperature arrival leaves the temperature unchanged.
- 6.1 powder falls `FALL_SPEED * dt` cells per tick; `fall_carry` keeps fractions (1.5 per tick gives one cell then two); walls stop it; straight down is preferred and a blocked grain takes a diagonal; piles form at the diagonal.
- 6.1 sinking through lighter powder costs `1 / f`; equal or heavier powder is not entered; a swap conserves amount and energy and compacts both cells.
- 6.1 entering a cell whose liquid is at or above `CellWorld.LIQ_MIN` emits a sediment spawn request with the grain's amount, substance and temperature and removes the grain from the cell world; below `LIQ_MIN` it does not.
- 6.1 gas displaced by an arriving grain returns to the grain's source cell at unchanged density; when the source cannot take it the overflow is counted.
- 6.1 `settled` is set for a grain that did not move and cleared when it moves; a settled pile in a sleeping chunk is not visited.
- 6.1 bottom row and edge columns: no out-of-range index, inward moves only, amount conserved (Review Focus 2); the sky cells on the grid edge are bounds-checked.
- 6.1 a grain carries its energy: temperature preserved, total energy conserved across a fall; changed cells are marked; the same seed gives the same result.
- 6.5 `tau` and `pressure` definitions (ambient air in an empty cell has pressure 1; two units 2; half the room 2); `density_index` of a mix.
- 6.5 pressure flux is capped at `CAP` of the source quantity per exchange, flattens a step to uniform, conserves quantity; `R_MIN` prevents division blow-up in a nearly full cell.
- 6.5 buoyancy per substance: steam ends above air; hot air under cold air mixes with energy conserved; a dense gas sinks.
- 6.5 diffusion goes uniform at `DIFF_RATE`; walls block every flux; a closed cell (room 0, liquid at or above `LIQ_MIN`) traps its gas into a `KIND_GAS` spawn request; quantities below one millionth are compacted away (Review Focus 4); sky cells relax toward one unit of ambient air at `SKY_RATE` and toward `T_AMBIENT`; a quiet gas field marks nothing.
- 6.7 `chunk_of` is valid for every cell including partial chunks (Review Focus 5); `begin_tick` wakes a chunk when it or any of its 8 neighbours changed and clears `changed`; it leaves `heat_active` alone; a new tracker starts awake; `mark_all` sets all three flags.
- 6.7 heat activity: a pair above `HEAT_EPS` keeps its chunk awake, a pair below lets it sleep, a pair that cannot conduct does not keep it awake, a transport-active chunk is visited; the burner keeps its chunk awake.
- 6.7 determinism: the same seed and inputs give identical arrays after 100 ticks.
- 7.2 conduction numbers (95.2/24.8), energy conserved, the quarter-equalising clamp (87.5/12.5), no overshoot against near-massless air (264.8), a void neighbour conducts nothing (Review Focus 3), substeps spread faster, pairs across a sleeping chunk border are exchanged exactly once, temperature changes above `TEMP_MARK_EPS` mark the cell changed and smaller ones do not.
- 7.3 the burner adds `burner_power * dt` per tick to each burner cell when on and nothing when off; boundary cells relax toward `T_AMBIENT` by `min(1, BOUNDARY_RATE * dt)`.
- 10.2 tick order is `begin_tick`, heat, powder, gas; `timings_ms` has the five keys; messages report overflows and spawn requests; the RNG is seeded from `run_seed` and `tick_index`; `tick_index` increments.
- 11.1 encoding: R is the largest powder id at or above `RENDER_SOLID` or the wall material, G carries `FLAG_PARTIAL` below `PARTIAL_BELOW` and `FLAG_WALL`, B the dominant non-air gas, A its quantity 0..2 mapped to 0..255; the palette is 256x2 with a darker second row and a transparent id 0; `heat_overlay` sets the shader uniform.
- 11.2 `describe` prints coordinates, mask name, chunk state, temperature, room, pressure, the wall material line for walls, and one portion line per slot with the owner name; pinning keeps the pinned cell.

Known gaps recorded by the task reviews (close them in this task if the owning task did not): `from_substances` with a `null` past index 0 and `air_id` without Air (Task 2); `move_amount` into a full destination and a direct `add_with_energy` call; the overflow test asserting the kept amounts (Task 3); exactly one burner per interior column and the 213 edge walls after the burner exclusion, 331 boundary cells (Task 4, amended by Task 6); the "starts awake" claim of the wake test (Task 5). From Task 6: the cross-chunk pair is exchanged exactly once (`heat_cross_chunk_once`: a 16x8 world, an iron pair at (7,3)/(8,3) straddling two chunks, each chunk asleep in turn, expect 75/25 after one tick and never 56.25/43.75); a transport-active chunk (`sleep.active` set, `heat_active` clear) is visited by the heat pass; with the vessel's own lists a burner cell heats past 72 °C (burner cells are not boundary cells). From Task 8: a trace below ~5e-5 deposited into a cell lacking that gas can fall under `AMOUNT_EPS` and be dropped by `compact` (the dust rule); pin that total gas over a long trace-spreading run stays within the eighth-cell tolerance of spec 13.3. From Task 9: a tick in which `add_portion` overflows a slot reports the `portion overflows` message (build a cell with six distinct portions and add a seventh through a pass or directly before the tick). From Task 11: `inspector_describe`'s wall case must assert `contains("wall material Iron")` (the brief's `contains("wall")` and `contains("Iron")` are satisfied by other lines); the dissolved-portion suffix (`dissolved in slot N`) has no test; `pinned_cell` semantics (set, kept across `show_cell` calls, cleared to -1) has no test.

- [ ] **Step 2: Write the failing tests for every GAP row**

Append each test to the suite that owns the behaviour (`test_cell_world.gd` for section 4, `test_vessel.gd` for 4.4, `test_substance_data.gd`/`test_cell_props.gd` for 5, `test_powder_pass.gd` for 6.1, `test_gas_pass.gd` for 6.5, `test_chunk_sleep.gd`/`test_heat_pass.gd` for 6.7 and 7, `test_cell_tick.gd` for 10.2, `test_cell_renderer.gd`/`test_cell_inspector.gd` for 11), registered in `run_tests()`. Conventions: `static func _test_<behaviour>() -> Dictionary`, a hand-derived expected value with the derivation in a comment, `H.result` messages carrying the measured values via `String.num(v, 6)`, totals checked with `H.total_amount` and `H.total_energy`, no unseeded randomness. A test that fails against the current code because the code is wrong is a finding: fix the code in a separate commit and report it as a concern with the spec sentence it violates.

Run: `godot --headless --import --path . && godot --path . --headless -d --script tests/unit/run_unit_tests.gd`
Expected: each new test `[PASS]` once its behaviour holds; `Total` equals the previous total plus the number of new tests; 0 `WARNING:`/`ERROR:` lines.

- [ ] **Step 3: Close the matrix**

Set every row to `pinned` with its test names. `grep -c GAP tests/COVERAGE.md` prints 0.

- [ ] **Step 4: Commit**

```bash
git add tests/COVERAGE.md tests/unit
git commit -m "test(cells): coverage matrix and tests for every plan-1 simulation rule

Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV"
```

---

## Self-review notes

- **Spec coverage.** Sections 4.1 to 4.4 are Tasks 3 and 4; section 5 is Task 1 (new properties, air, sand, lead, thermal values); 6.1 is Task 7 (the liquid handoff emits the request plan 2 consumes); 6.5 is Task 8; 6.7 is Task 5 plus the activity logic inside Tasks 6 to 8; 7.1 to 7.3 are Tasks 3 and 6; 10.2 order and timings are Task 9 without eviction, chemistry and handoffs, which plans 2 and 3 insert; 11.1 and 11.2 are Tasks 10 and 11, with the liquid and body layers left empty for plans 2 and 3; 13.1 is spread over every task's suite and closed by Task 13's rule-by-rule audit. Not in this plan, on purpose: 6.2, 6.3, 6.6, 7.4, 7.5, 8, 9, 10.1 threading, 12, 13.2, 13.3, 15.
- **Types.** `CellWorld.add_portion` returns the slot or -1 everywhere it is used; `move_amount` returns the destination slot and never removes slots, so every caller that iterates slots compacts afterwards; `PowderPass._move` returns `dst * SLOTS + slot`, `HANDED_OFF` (-2) or -1 and `_process_cell` tests `moved < 0` for both failure codes; `GasPass.pressure` is static and the inspector calls it as such; `Vessel.boundary_cells` is what `HeatPass.run` takes as `boundary_cells`.
- **Review Focus.** Item 1 is `world_overflow_counted` (Task 3), item 2 `powder_edges` (Task 7), item 3 `heat_void_neighbour` (Task 6), item 4 `gas_dust_compacted` (Task 8), item 5 `sleep_partial_chunks` (Task 5).
- **Deviations from the spec text, all folded back into the spec:** gas pressure is normalised so ambient air has pressure 1 and uses absolute temperature; buoyancy is per substance against the other cell's mean reference density per unit quantity (not per unit room, which would make a thin cell of air sink into a thick one); `DIFF_RATE` is 0.2 rather than 1.0, because at 1.0 diffusion out-mixes buoyancy and steam never stratifies above air; an empty cell carries no energy, so the first mass to arrive sets its temperature exactly.
