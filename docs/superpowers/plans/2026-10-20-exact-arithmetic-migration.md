# Exact Arithmetic Migration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Move the existing cell world (world arrays, heat, powder and gas passes, tick, sandbox, tests) from float32 to integer fixed-point so that every tick is a pure integer function of its inputs, conservation closes to the quantum, and every cell-world test asserts equality.

**Architecture:** The float code is renamed out of the way (`*F` classes) in one mechanical step, then the integer world and each pass are built under the final names with their own tests, one pass per task, so the suite is green at every commit and each task's diff is new code. The last task deletes the float classes, tightens the static guards and rewrites the documents. Scales, rounding law and reproducibility rules come from the design; every law's intermediate chain is written in the code comment and in the test derivations.

**Tech Stack:** Godot 4.6.2, GDScript, headless unit runner `tests/unit/run_unit_tests.gd`, perf probes under `tests/perf/`.

**Spec:** `docs/superpowers/specs/2026-10-20-exact-arithmetic-design.md` (sections 4 to 8 bind every task; section 10 is this plan's scope). The core design it amends: `docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md`; the gas rules of record: `docs/superpowers/specs/2026-10-18-gas-pooling-design.md` section 9.

## Global Constraints

- GDScript only; one class per file; never `@warning_ignore`. The `INTEGER_DIVISION` warning is disabled for the project in Task 1 (design D5); every other warning is fixed at the root. The suite runs clean under `godot --path . --headless -d --script tests/unit/run_unit_tests.gd` after every task.
- Scales (design 4.1): `FRAC_ONE = 2^20` for amounts and every ratio or property, `ENERGY_ONE = 2^14`, `TEMP_ONE = 2^16`, `POS_ONE = 2^16`, `TURN_ONE = 2^16`, `TICK_HZ = 10`. State is `PackedInt64Array`; `PackedInt32Array` only for ids, masks, counts and flags.
- Absolute temperature everywhere (design 4.2): `T_AMBIENT_Q = 293 * TEMP_ONE = 19,202,048`; no `T_ZERO`; substance thresholds in millidegrees absolute with a negative value meaning "no threshold".
- Rounding law (design 5): non-negative operands at every division (D1); ratios compared by cross-multiplication (D3); `FixedMath.mul_div` for multiply-then-divide (D4); the giver keeps the remainder, a pool's leftover returns to its lowest-index giver (R1); energy follows thermal mass (R2); nothing deleted, no dust thresholds, a zero amount is an empty slot (R3); constants as integer rationals per second divided by `TICK_HZ` in the law (R4); `PRESSURE_EPS` stays, `HEAT_EPS`, `MOVE_EPS`, `AMOUNT_EPS`, `M_MIN`, `TEMP_MARK_EPS` go (R5).
- Reproducibility (design 6): no wall time, frame rate or mouse state in a pass; the stateless hash `FixedMath.hash32` replaces every `RandomNumberGenerator`; iteration in index order; sleeping is an exact no-op (P5); `CellWorld.state_hash()` is FNV-1a 64 over the state arrays in the fixed order of Task 4.
- Shader-readiness (design 8, S1 as amended 2026-10-20): every pass is a fixed number of substeps over work units that share no writes: cells for heat, links, diffusion and pooling; columns for the powder pass's vertical phase and for gas advection; column pairs alternating by parity for the powder pass's diagonal phase. Within a unit the order is fixed; across units it must not matter, and Tasks 6 and 9 prove it by running the units in reverse.
- The float-free guard (Task 11) scans `src/cells/*.gd` except `cell_renderer.gd`, `cell_inspector.gd`, `cells_sandbox.gd` and, until Task 12 deletes them, the `*_f.gd` files.
- Every expected value in a law test is derived by hand from the chain in the code comment and the derivation is written in the test (design T1); multi-tick scenario tests assert ledger equalities, structural facts and pinned hashes labelled "pinned by replay" (T1, T4). The numeric anchors in this plan were derived by hand from the same chains; where an implementer's derivation disagrees with an anchor, the chain wins, the test carries the correct derivation, and the report names the corrected anchor.
- Heat sources are bounded (design 4.5): the burner stub becomes a temperature source (Task 5), never a fixed power.
- Commit messages end with the two trailers the session uses; never push.

## Review Focus

- A 64-bit product that overflows inside a chain (energy times thermal mass, quantity times capacity): the law must stay under 2^63 at the range table's maxima. Pinned by the range tests of Tasks 4 and 5.
- A division fed a negative operand because a pair was not oriented (cold minus hot, deficit minus target): the mirrored input must give the mirrored result and `mul_div` must never see a negative. Pinned by the orientation tests of Tasks 5, 8 and 10.
- A sleeping chunk giving a different state from a visited one: pinned by the sleep-on and sleep-off hash test of Task 11.
- A float slipping into the update path through a constant, a `float()` cast, a `dt` parameter or Godot's `hash()`: pinned by the static guard of Task 11 and the `-d` warning check.
- A cell with zero thermal mass dividing by zero in a temperature, or receiving energy it cannot hold: pinned by the empty-cell tests of Tasks 4 and 5.
- Two work units writing one cell, or a result that depends on which unit ran first (a hidden sequential dependency in the powder or advection substeps): pinned by the reverse-unit-order hash tests of Tasks 6 and 9.

---

### Task 1: FixedMath, scales and the warning setting

**Files:**
- Create: `src/cells/fixed_math.gd`
- Create: `tests/unit/test_fixed_math.gd`
- Modify: `project.godot` (new `[debug]` section), `CLAUDE.md` (conventions)

**Interfaces:**
- Produces, all `static` on `class_name FixedMath`: constants `FRAC_SHIFT := 20`, `FRAC_ONE := 1 << 20`, `ENERGY_SHIFT := 14`, `ENERGY_ONE := 1 << 14`, `TEMP_SHIFT := 16`, `TEMP_ONE := 1 << 16`, `POS_SHIFT := 16`, `POS_ONE := 1 << 16`, `TURN_ONE := 1 << 16`, `TICK_HZ := 10`, `PPM := 1_000_000`, `FNV_OFFSET := -3750763034362895579` (the 64-bit FNV offset basis 14695981039346656037 as a signed int), `FNV_PRIME := 1099511628211`; functions `mul_div(a: int, b: int, c: int) -> int` (floor(a * b / c) for non-negative a, b and positive c; the product is formed in 64 bits, so callers keep a * b under 2^63), `div_floor(a: int, b: int) -> int` (floor division for any sign of a, positive b), `isqrt(n: int) -> int` (floor square root, Newton, n >= 0), `from_ppm(ppm: int) -> int` (`ppm * FRAC_ONE / PPM`, floor), `hash32(a: int, b: int, c: int, d: int) -> int` (stateless: fold the four values into one 64-bit word with the SplitMix64 finaliser applied after each xor-add, return the low 32 bits as a non-negative int; the exact steps are written in the code comment and are the published algorithm of design P2), `fnv1a64(h: int, v: int) -> int` (`(h ^ v) * FNV_PRIME`, wrapping, over whole 64-bit values).

- [ ] **Step 1: Write the failing tests**

`tests/unit/test_fixed_math.gd`, `static func run_tests() -> Array`, results as `{"name", "pass", "msg"}` like every suite:

```gdscript
# fixed_math_mul_div: mul_div(7, 5, 3) == 11; mul_div(2**40 + 1, 2**20, 2**20) == 2**40 + 1
#   (a float path would lose the +1 above 2^53); mul_div(0, 5, 3) == 0; mul_div(3, 3, 9) == 1
# fixed_math_div_floor: div_floor(-7, 2) == -4; div_floor(7, 2) == 3; div_floor(-8, 4) == -2
# fixed_math_isqrt: isqrt(0) == 0; isqrt(1) == 1; isqrt(3) == 1; isqrt(4) == 2; isqrt(15) == 3;
#   isqrt(16) == 4; isqrt(2**62) == 2**31; isqrt(2**62 - 1) == 2**31 - 1
# fixed_math_from_ppm: from_ppm(1_000_000) == 1_048_576; from_ppm(1200) == 1258;
#   from_ppm(240_000) == 251_658; from_ppm(0) == 0
# fixed_math_hash32: hash32(1, 2, 3, 4) == hash32(1, 2, 3, 4); hash32(1, 2, 3, 4) != hash32(1, 2, 4, 3);
#   0 <= hash32(x) < 2**32 for ten mixed inputs including negatives; hash32(0, 0, 0, 0) != 0
# fixed_math_fnv1a64: fnv1a64(FNV_OFFSET, 0) == FNV_OFFSET * FNV_PRIME (wrapping, computed in the
#   test with the same wrapping multiply); fnv1a64 over [1, 2] != fnv1a64 over [2, 1]
# fixed_math_scales: FRAC_ONE == 1_048_576, ENERGY_ONE == 16_384, TEMP_ONE == 65_536,
#   POS_ONE == 65_536, TURN_ONE == 65_536, TICK_HZ == 10
```

- [ ] **Step 2: Run the suite to verify the new tests fail**

Run: `godot --headless --import --path . && godot --path . --headless -d --script tests/unit/run_unit_tests.gd 2>&1 | tail -3`
Expected: the seven new tests report a parse failure or `FAIL` (the class does not exist); the 201 existing tests still pass.

- [ ] **Step 3: Implement `FixedMath`**

Integer-only body; `hash32` steps in the code comment; `isqrt` by Newton from `1 << ((bit_length + 1) / 2)` with an integer bit-length loop.

- [ ] **Step 4: Disable the integer-division warning and record it**

`project.godot`: add

```
[debug]

gdscript/warnings/integer_division=0
```

`CLAUDE.md`, under Conventions after the `@warning_ignore` line: "The `INTEGER_DIVISION` warning is disabled project-wide (`project.godot`): the cell world is integer fixed-point and integer division is the intended operation everywhere (design 2026-10-20, D5). `@warning_ignore` stays forbidden."

- [ ] **Step 5: Run the suite to verify it passes**

Run: the command of Step 2 with `-d`.
Expected: `Total: 208  Passed: 208  Failed: 0`, no `WARNING` lines.

- [ ] **Step 6: Commit**

```bash
git add src/cells/fixed_math.gd src/cells/fixed_math.gd.uid tests/unit/test_fixed_math.gd tests/unit/test_fixed_math.gd.uid project.godot CLAUDE.md
git commit -m "feat(cells): FixedMath scales and helpers; integer-division warning off project-wide"
```

---

### Task 2: Substance data in integers

**Files:**
- Modify: `src/substance/substance_def.gd`, `src/cells/cell_props.gd`, all 19 `data/substances/*.tres`
- Create: `tools/convert_substance_data.gd` (one-off, headless, may use floats)
- Modify: `tests/unit/test_substance_data.gd`, `tests/unit/test_cell_props.gd`

**Interfaces:**
- Produces on `SubstanceDef`: integer exports `density_ppm`, `viscosity_ppm`, `flip_ratio_ppm`, `conductivity_thermal_ppm`, `heat_capacity_ppm`, `support_strength_ppm`, `permeability_ppm`, `flammability_ppm`, `burn_rate_ppm`, `oxidizer_strength_ppm`, `reducer_strength_ppm`, `volatility_ppm`, `conductivity_electric_ppm`, `magnetic_permeability_ppm` (parts per million of 1.0; defaults are the old float defaults times a million: density 1_000_000, viscosity 1_000_000, flip_ratio 950_000, conductivity_thermal 100_000, heat_capacity 1_000_000, support_strength 10_000_000, permeability 1_000_000, others 0); `melting_point_mk`, `boiling_point_mk`, `flash_point_mk` (millidegrees absolute, `celsius * 1000 + 273_000`; defaults 1_273_000, 2_273_000, -1; negative means no threshold); `latent_heat_fusion_milli`, `latent_heat_vaporisation_milli`, `energy_density_milli` (thousandths of the energy unit per unit mass; default 0); `acidity_milli` (default 7000). Legacy float properties with the old names (`density`, `viscosity`, `flip_ratio`, `melting_point`, `boiling_point`, `flash_point`, `conductivity_thermal`, `heat_capacity`, `latent_heat_fusion`, `latent_heat_vaporisation`, `support_strength`, `permeability`, `flammability`, `burn_rate`, `energy_density`, `acidity`, `oxidizer_strength`, `reducer_strength`, `volatility`, `conductivity_electric`, `magnetic_permeability`) become read-only getters computed from the integer fields (`float(density_ppm) / 1e6`; temperatures `float(mk) / 1000.0 - 273.0`, -1.0 when negative), not exports, so the legacy simulation and `main.tscn` keep working (design 4.5).
- Produces on `CellProps`: integer arrays `density_q`, `heat_capacity_q`, `conductivity_q`, `support_strength_q`, `permeability_q` (`PackedInt64Array`, `FRAC_ONE` scale, index 0 empty) beside the float arrays, which stay until Task 12; `add_ppm(p_name, p_phase, density_ppm, heat_capacity_ppm, conductivity_ppm, support_strength_ppm, color, permeability_ppm) -> int` fills both (floats as `ppm / 1e6`); `from_substances` uses `add_ppm` from the integer fields. The float `add` stays for the float test helpers until Task 12.

- [ ] **Step 1: Write the failing tests**

In `test_substance_data.gd` add:

```gdscript
# substance_integer_fields: air.tres reads density_ppm 1200, heat_capacity_ppm 240_000,
#   conductivity_thermal_ppm 20_000, melting_point_mk -1 (was -300 C: no threshold),
#   boiling_point_mk 73_000 (was -200 C), flash_point_mk -1; water.tres reads
#   latent_heat_vaporisation_milli 540_000, latent_heat_fusion_milli 80_000, boiling_point_mk 373_000
# substance_legacy_getters: air.density == 0.0012 (is_equal_approx is allowed in this legacy test only),
#   air.melting_point == -1.0, water.boiling_point == 100.0, water.latent_heat_vaporisation == 540.0
# substance_defaults_integer: a fresh SubstanceDef has density_ppm 1_000_000, heat_capacity_ppm 1_000_000,
#   support_strength_ppm 10_000_000, permeability_ppm 1_000_000, flash_point_mk -1, acidity_milli 7000
# substance_energy_ceiling: for every substance in SubstanceRegistry.SUBSTANCE_PATHS,
#   density_ppm * (heat_capacity_ppm * 10 + latent_heat_fusion_milli + latent_heat_vaporisation_milli)
#   / 1_000_000 <= 131_072_000 (energy per cell at 10,000 degrees in thousandths; design 4.5),
#   and a synthetic def with density_ppm 3_510_000, heat_capacity_ppm 500_000,
#   latent_heat_vaporisation_milli 14_000_000 is rejected by the same check
#   (diamond's high estimate: 3.51 * (0.5 * 10000 + 14000) = 66,690 fits; raise the latent heat to
#   40_000_000 to exceed: 3.51 * 45000 = 157,950 > 131,072)
```

In `test_cell_props.gd` add:

```gdscript
# props_quanta_arrays: add_ppm("Air", GAS, 1200, 240_000, 20_000, 0, Color.WHITE, 1_000_000) gives
#   density_q[1] == 1258, heat_capacity_q[1] == 251_658, conductivity_q[1] == 20_971,
#   permeability_q[1] == 1_048_576, density[1] == 0.0012 (legacy float, is_equal_approx)
# props_from_substances_quanta: from_substances(registry list) gives density_q[air_id] == 1258
```

Update `substance_registry_ids` only if it reads a converted field.

- [ ] **Step 2: Run the suite to verify the new tests fail**

Expected: the new tests `FAIL`; existing pass.

- [ ] **Step 3: Write and run the conversion script**

`tools/convert_substance_data.gd` (`extends SceneTree`): for each path in `SubstanceRegistry.SUBSTANCE_PATHS`, load the resource as a `ConfigFile`-style text (read the `.tres` text, parse the `key = value` lines of the `[resource]` section), write the integer keys from the float values (`round(v * 1e6)` for ppm fields, `round(v * 1000) + 273_000` for temperatures with `-1` for any value below -273, `round(v * 1000)` for milli fields), drop the float keys, keep every other line. Run once: `godot --path . --headless --script tools/convert_substance_data.gd`. Then edit `substance_def.gd` (integer exports, legacy getters) so the converted files load.

- [ ] **Step 4: Implement `CellProps.add_ppm` and the quanta arrays**

- [ ] **Step 5: Run the suite, the legacy scene and the sandbox headless**

Run: the suite under `-d`; `godot --headless -d --quit-after 60 --path . src/main.tscn 2>&1 | grep -E "SCRIPT ERROR|WARNING|ERROR"`; the same for `src/cells/cells_sandbox.tscn`.
Expected: `Total: 214  Passed: 214  Failed: 0`; the sandbox prints nothing; the legacy `main.tscn` prints no line that the same command at the base commit does not print (controller ruling during execution: headless, it prints pre-existing RenderingDevice lines on this machine, and later in the branch hangs in the debugger on its own pre-existing error identically at the base).

- [ ] **Step 6: Commit**

```bash
git add src/substance/substance_def.gd src/cells/cell_props.gd data/substances tools/convert_substance_data.gd tools/convert_substance_data.gd.uid tests/unit/test_substance_data.gd tests/unit/test_cell_props.gd
git commit -m "feat(data): substance data as integers in declared units; CellProps quanta; legacy float getters"
```

---

### Task 3: Rename the float world and passes out of the way

**Files:**
- Rename (`git mv`): `src/cells/cell_world.gd` → `cell_world_f.gd` (`class_name CellWorldF`), `heat_pass.gd` → `heat_pass_f.gd` (`HeatPassF`), `powder_pass.gd` → `powder_pass_f.gd` (`PowderPassF`), `gas_pass.gd` → `gas_pass_f.gd` (`GasPassF`), `gas_field.gd` → `gas_field_f.gd` (`GasFieldF`), `gas_pooling.gd` → `gas_pooling_f.gd` (`GasPoolingF`), `gas_ledger.gd` → `gas_ledger_f.gd` (`GasLedgerF`), `gas_advection.gd` → `gas_advection_f.gd` (`GasAdvectionF`), `cell_tick.gd` → `cell_tick_f.gd` (`CellTickF`); with their `.uid` files.
- Rename: `tests/unit/cell_test_helpers.gd` → `cell_test_helpers_f.gd` (`CellTestHelpersF`); `test_cell_world.gd`, `test_heat_pass.gd`, `test_powder_pass.gd`, `test_gas_pass.gd`, `test_gas_field.gd`, `test_gas_pooling.gd`, `test_gas_advection.gd`, `test_cell_tick.gd` → the same names with `_f` before `.gd`.
- Modify: every reference in `src/cells/`, `tests/unit/`, `tests/perf/gas_probe.gd` (word-bounded replacement of the nine class names and `CellTestHelpers`); `src/cells/chunk_sleep.gd` (`_init(p_width: int, p_height: int)` instead of the world; `chunk_of` unchanged); `src/cells/vessel.gd` (`build(world, wall_id)` with `world` untyped, since it writes only `mask` and `wall_substance`); every `ChunkSleep.new(world)` call becomes `ChunkSleep.new(world.width, world.height)`.

**Interfaces:**
- Produces: `ChunkSleep.new(width: int, height: int)`; `Vessel.build(world, wall_id: int) -> Vessel` on either world. Nothing else changes behaviour: the suite count and every result are identical before and after.

- [ ] **Step 1: Rename and replace**

`git mv` each file; replace class names with word boundaries (`CellWorld` → `CellWorldF` must not touch `CellWorldF` twice); replace `CellTestHelpers` → `CellTestHelpersF` in the renamed test suites and in `test_cell_renderer.gd`, `test_cell_inspector.gd`, `test_vessel.gd`, `test_chunk_sleep.gd`, `test_cell_props.gd` (these keep running on the float world until Task 11 switches them).

- [ ] **Step 2: Loosen `ChunkSleep` and `Vessel`; fix call sites**

- [ ] **Step 3: Import, run the suite under `-d`, run the sandbox headless**

Expected: `Total: 214  Passed: 214  Failed: 0`, no warnings; the sandbox check prints nothing; `git diff --stat -M` shows every renamed file as a rename.

- [ ] **Step 4: Commit**

```bash
git add -A src/cells tests/unit tests/perf/gas_probe.gd
git commit -m "refactor(cells): float world and passes renamed to *F ahead of the integer rewrite"
```

---

### Task 4: Integer CellWorld

**Files:**
- Create: `src/cells/cell_world.gd` (`class_name CellWorld`)
- Create: `tests/unit/cell_test_helpers.gd` (`class_name CellTestHelpers`, integer fixtures)
- Create: `tests/unit/test_cell_world.gd`

**Interfaces:**
- Consumes: `FixedMath`, `CellProps` quanta arrays.
- Produces, constants: `W 96`, `H 72`, `CELL_PX 8`, `SLOTS 6`, `STAMP_SLOTS 8`, `CHUNK 8`, `PARTICLES_PER_CELL 8`, owner and mask and kind codes as before, `T_AMBIENT_Q := 293 * FixedMath.TEMP_ONE`, `LIQ_MIN_Q := FixedMath.FRAC_ONE / 8`, `R_MIN_Q := FixedMath.FRAC_ONE / 20` (52,428; used by the gas pass and the powder push-back). No `TICK_DT`, `M_MIN`, `AMOUNT_EPS`, `T_AMBIENT`.
- Produces, arrays: per slot `substance` Int32, `amount` Int64 (`FRAC_ONE` scale), `owner` Int32, `solvent` Int32; per cell `count` Int32, `energy` Int64 (`ENERGY_ONE`), `mask` Int32, `wall_substance` Int32, `fall_carry` Int64 (`POS_ONE`, the powder carry), `rise_carry_sub` Int32 (-1 none) and `rise_carry` Int64 (`POS_ONE`, the advection carry, moved here from the pass per design P6), `settled` Int32, `stamp_body` Int32, `stamp_cell` Int32, `stamp_cov` Int64 (`FRAC_ONE`), `stamp_count` Int32; `spawn_requests` entries `{"cell", "substance", "kind", "amount": int, "energy": int}`; `overflow_count`. No `temperature` array, no `remainders`.
- Produces, methods (same names and roles as the float world unless noted): `begin_tick`, `idx`, `cell_x`, `cell_y`, `in_bounds`, `find_portion`, `add_portion(cell, sub, amt: int, own, solv = -1) -> int` (energy untouched), `add_with_energy(cell, sub, amt: int, own, e: int, props) -> int` (adds the portion and `e` to `energy[cell]`; a refused add changes nothing), `move_amount(src, s, dst, m: int, props) -> int` (clamps `m` to the slot; carries `energy_share(src, thermal_mass_fine_of(m, sub, props), props)` per R2 and subtracts it from the source), `can_take` unchanged, `compact(cell)` (drops slots whose amount is 0 and orphaned solutes), `is_room_taking`, `room(cell) -> int`, `gas_quantity`, `owner_amount`, `powder_amount`, `liquid_amount`, `body_coverage` (all `FRAC_ONE` ints), `room_taking_density(cell, props) -> int` (`Σ (amount * density_q) >> FRAC_SHIFT`), `mass_of(amt: int, sub: int, props) -> int` (`(amt * density_q[sub]) >> FRAC_SHIFT`), `thermal_mass(cell, props) -> int` (`Σ (mass_of * heat_capacity_q) >> FRAC_SHIFT`, plus `(density_q[w] * heat_capacity_q[w]) >> FRAC_SHIFT` for a wall cell; 0 for an empty open cell), `thermal_mass_of(amt, sub, props) -> int` (the same chain for one portion), `thermal_mass_fine_of(amt, sub, props) -> int` and `thermal_mass_fine(cell, props) -> int` (controller ruling during Task 8: the fine chain `(amt * density_q * heat_capacity_q) >> 30`, scale 2^30, a full cell of water 2^30 and of air 309_165, used for energy transport because the coarse chain floors small gas shares to zero energy), `energy_share(cell, s_fine_moved: int, props) -> int` (`energy[cell]` when `s_fine_moved >= thermal_mass_fine(cell)`, else `mul_div(energy[cell], s_fine_moved, thermal_mass_fine(cell))`; 0 when the fine mass is 0), `ambient_energy_of(amt, sub, props) -> int` (`mul_div(e_ambient(thermal_mass_of(FRAC_ONE, sub)), thermal_mass_fine_of(amt, sub), thermal_mass_fine_of(FRAC_ONE, sub))`: the energy ambient matter brings in, a full cell giving exactly the creation figure, used for entered air and the sky reset), `conductivity_of(cell, props) -> int` (walls: the material; else `mul_div(Σ amount * conductivity_q >> FRAC_SHIFT, FRAC_ONE, Σ amount)`, 0 when empty), `temperature_q(cell, props) -> int` (`(energy << 22) / thermal_mass`, 0 when the thermal mass is 0), `e_ambient(cap: int) -> int` (`(cap * T_AMBIENT_Q) >> 22`), `energy_at(s: int, t_q: int) -> int` (`(s * t_q) >> 22`, the energy of thermal mass `s` at temperature `t_q`), `set_ambient(cell, props)` (`energy[cell] = e_ambient(thermal_mass(cell, props))`), `reset_energy_ambient(props)` (every cell), `state_hash() -> int` (FNV-1a 64 over, in this order: `substance`, `amount`, `owner`, `solvent`, `count`, `energy`, `mask`, `wall_substance`, `fall_carry`, `rise_carry_sub`, `rise_carry`, `settled`, `stamp_body`, `stamp_cell`, `stamp_cov`, `stamp_count`, element by element, then `width` and `height`), `copy_from(other: CellWorld)` (duplicates every array, for the save and load test).
- Produces on `CellTestHelpers`: `make_props()` with the same seven substances by `add_ppm` (air 1200 / 240_000 / 20_000 / 0 / perm 1_000_000; sand 2_500_000 / 200_000 / 300_000 / 10_000_000; ash 500_000 / 200_000 / 100_000 / 10_000_000; water 1_000_000 / 1_000_000 / 600_000 / 1_000_000; steam 600 / 500_000 / 20_000 / 0; iron 7_870_000 / 110_000 / 80_000_000 / 10_000_000; gravel 2_200_000 / 200_000 / 300_000 / 10_000_000), `result`, `total_amount(world, sub) -> int`, `total_energy(world) -> int` (sum of `energy`), `all_active`, `awake`, `half_awake` (sleep trackers via width and height), `gas_of(world, x, y, sub) -> int`, `fill_air(world, props)` (one `FRAC_ONE` of air in every open cell then `reset_energy_ambient`), `Q(x: float) -> int` is NOT provided: tests write quanta as integers or shifts.

- [ ] **Step 1: Write the failing tests**

Port the 24 tests of `test_cell_world_f.gd` to integers under the same names, each expected value derived in a comment. Anchors to use:

```gdscript
# world_ambient_air: one FRAC_ONE of air, set_ambient: thermal_mass == 301
#   (mass 1258; 1258 * 251_658 = 316_585_764; >> 20 = 301), energy == 1378
#   (301 * 19_202_048 = 5_779_816_448; >> 22 = 1378), temperature_q == 19_201_830
#   ((1378 << 22) / 301), i.e. 292.9967 degrees, below 293 by the floor: design 4.3
# world_ambient_water: one FRAC_ONE of water: thermal_mass == 1_048_576, energy == 4_800_512,
#   temperature_q == 19_202_048 exactly (293 degrees)
# world_empty_cell_no_temperature: an open cell with no portions has thermal_mass 0,
#   temperature_q 0, energy 0 after reset_energy_ambient
# world_wall_thermal_mass: a wall cell of iron (density_q 8_252_293, hc_q 115_343) has
#   thermal_mass (8_252_293 * 115_343) >> 20 == 907_749 (951_844_231_499 >> 20) and
#   e_ambient(907_749) == 4_155_788 ((907_749 * 19_202_048) >> 22)
# world_move_carries_energy_share: water cell at energy 4_964_352 (303 degrees: energy_at(1_048_576, 303 << 16)),
#   move half (524_288) to an empty cell: s_moved == 524_288, carried == 2_482_176, source keeps 2_482_176,
#   both cells read temperature_q 19_857_408 (303 degrees); sum of energies unchanged
# world_move_all_carries_all: moving the whole amount of the only portion carries all the energy, 0 stays
# world_move_remainder_stays: a water portion of 3 quanta (thermal mass 3) with energy set to 7; move 1 quantum:
#   carried == mul_div(7, 1, 3) == 2, the source keeps 5
# world_add_with_energy_sums: add_with_energy adds e exactly; a refused add (full cell) leaves energy and amounts
# world_compact_drops_zero_only: amount 1 survives compact; amount 0 is dropped (no dust threshold)
# world_state_hash: equal worlds hash equal; changing one amount by 1 changes the hash; copy_from gives an equal hash
# world_range_amount: a gas portion at 2047 * FRAC_ONE plus a second at FRAC_ONE sums to 2048 * FRAC_ONE in
#   gas_quantity; thermal_mass of 2048 * FRAC_ONE of air == 618_331 ((2_576_384 * 251_658) >> 20; mass first,
#   then capacity, as the chain orders it, not 2048 * 301)
# world_energy_share_zero_mass: energy_share on a cell with thermal mass 0 returns 0
```

The remaining ported tests keep their float-era intent (merge keys, overflow counting, `can_take`, room rules, `begin_tick`, bounds) with integer values.

- [ ] **Step 2: Run the suite to verify the new tests fail**

- [ ] **Step 3: Implement `CellWorld` and `CellTestHelpers`**

Every chain in a `##` comment above its function, as listed in Interfaces.

- [ ] **Step 4: Run the suite under `-d`**

Expected: all pass, no warnings; the float suites still pass.

- [ ] **Step 5: Commit**

```bash
git add src/cells/cell_world.gd src/cells/cell_world.gd.uid tests/unit/cell_test_helpers.gd tests/unit/cell_test_helpers.gd.uid tests/unit/test_cell_world.gd tests/unit/test_cell_world.gd.uid
git commit -m "feat(cells): integer CellWorld with energy state, thermal-mass chains and state hash"
```

---

### Task 5: Integer HeatPass

**Files:**
- Create: `src/cells/heat_pass.gd` (`class_name HeatPass`)
- Create: `tests/unit/test_heat_pass.gd`

**Interfaces:**
- Consumes: `CellWorld` (Task 4), `ChunkSleep`, `Vessel` cell lists.
- Produces: `run(world: CellWorld, props: CellProps, burner_cells: PackedInt32Array, boundary_cells: PackedInt32Array, sleep: ChunkSleep) -> void` (no `dt`); `var substeps := 1`; `var burner_temperature_q := 800 * FixedMath.TEMP_ONE` (the development dial: a burner cell is held at this absolute temperature, 527 Celsius; the stub is a temperature source, not a power, because design 4.5 bounds every source and a fixed power is unbounded; core design 7.3 is amended in Task 12); `var burner_on := false`; `const BOUNDARY_DIVISOR := 10` (one tenth per tick, from 1.0 per second); ledger ints reset each run: `burner_energy_in`, `burner_energy_out`, `boundary_energy_in`, `boundary_energy_out` (so `total energy after == before + burner_energy_in - burner_energy_out + boundary_energy_in - boundary_energy_out`); `sleep.heat_active[chunk]` set for the next tick exactly when a pair in the chunk moved at least one quantum this tick or the chunk holds a burner cell whose energy changed; a cell whose energy changed is `sleep.mark_cell`ed.
- The conduction law, snapshot form (design 5.3, S1): per visited chunk the pass first caches `cap`, `energy` (the snapshot) and `cond` per cell; for each pair once, with `h` the cell of higher `temperature_q` and `c` the other (ties move nothing): `diff = temp[h] - temp[c]`; `k = min(cond[h], cond[c]) / TICK_HZ`; `clamp = mul_div(cap[h], cap[c], 4 * (cap[h] + cap[c]))`; `rate = min(k, clamp)`; `q = (rate * diff) >> 22`; `delta[h] -= q; delta[c] += q`; after all pairs, `energy += delta`. A pair with `cond` 0 on either side or a cap of 0 on either side moves nothing. Substeps divide the tick's time (core design 7.2, controller ruling during execution): with `substeps` n each substep uses `k = min(cond) / (TICK_HZ * n)` and the clamp per substep, and the snapshot-apply cycle runs n times.
- Burner: while on, each burner cell's energy is set to `energy_at(cap, burner_temperature_q)` after conduction, the difference booked as `burner_energy_in` (rise) or `burner_energy_out` (fall); heat then reaches the vessel by conduction at the law's rate, so no cell can pass the burner's temperature. Boundary: for each boundary cell with cap > 0, `target = e_ambient(cap)`; if `energy > target`: `d = (energy - target) / BOUNDARY_DIVISOR; energy -= d; boundary_energy_out += d`; else `d = (target - energy) / BOUNDARY_DIVISOR; energy += d; boundary_energy_in += d`.

- [ ] **Step 1: Write the failing tests**

Port the 19 tests of `test_heat_pass_f.gd` under the same names with derived quanta, plus:

```gdscript
# heat_water_pair_one_tick: water at 303 degrees (energy 4_964_352) beside water at 293 (4_800_512),
#   cond_q 629_145: k = 62_914; clamp = 131_072; rate = 62_914; diff = 655_360;
#   q = (62_914 * 655_360) >> 22 == 9830; after: 4_954_522 and 4_810_342; sum 9_764_864 unchanged
# heat_air_pair_below_floor: two air cells, energies 1378 and energy_at(301, 294 << 16) == 1382 (about a degree
#   apart): temperature_q 19_201_830 and (1382 << 22) / 301 == 19_257_568, diff == 55_738 (the floors of the two
#   energies, not 65_536); clamp = mul_div(301, 301, 2408) == 37; q = (37 * 55_738) >> 22 == 0: nothing moves,
#   neither chunk heat-active
# heat_air_pair_above_floor: energies 1378 and energy_at(301, 295 << 16) == 1387: temperature_q 19_327_241,
#   diff == 125_411, q = (37 * 125_411) >> 22 == 1; both chunks heat-active
# heat_orientation_mirrored: swapping which cell is hot gives the mirrored energies exactly
# heat_zero_mass_pair: an empty open cell beside hot water: nothing moves, water unchanged
# heat_clamp_never_overshoots: iron wall (cap 907_749) at 1000 degrees beside air (cap 301) at 293:
#   q <= energy that would equalise; the air ends below the iron's temperature (compare temperature_q)
# heat_burner_source: one iron burner cell (cap 907_749) at ambient energy 4_155_788, burner on, one tick with
#   no neighbours: energy == energy_at(907_749, 800 << 16) == 11_346_862 ((907_749 * 52_428_800) >> 22) and
#   burner_energy_in == 7_191_074; a second tick changes nothing and books 0; burner off leaves the energy
# heat_burner_bounded: the burner cell beside iron and water for 200 ticks: no cell's temperature_q exceeds
#   800 << 16, and the ledger equality of heat_total_ledger_equality holds every tick
# heat_boundary_ledger: a boundary water cell at 303 degrees: d = (4_964_352 - 4_800_512) / 10 == 16_384,
#   boundary_energy_out == 16_384; a cell at 283 degrees (energy 4_636_672) gains 16_384 as boundary_energy_in
# heat_exact_sleeping: after the water pair test runs to the tick where q == 0, heat_active is 0 for both chunks
#   and the next tick changes no energy
# heat_total_ledger_equality: a 16x16 world with a hot block, burner on, 20 ticks:
#   total_energy(after) == total_energy(before) + Σ (burner_energy_in - burner_energy_out
#   + boundary_energy_in - boundary_energy_out) over the ticks
# heat_range_iron_ceiling: iron wall at 10_000 degrees: energy_at(907_749, 10_000 << 16) == 141_835_781
#   ((907_749 * 655_360_000) >> 22; 8658 energy units, under the 131,072-unit cell ceiling) and a tick beside
#   ambient air conducts without wrap (energies stay non-negative and sum)
# heat_substeps_two: water pair at substeps 2: per-substep rate min(62_914 / 2, 131_072) == 31_457, first exchange
#   (31_457 * 655_360) >> 22 == 4915, second from the re-derived snapshot (31_457 * 616_040) >> 22 == 4620, total
#   9535 below the single-substep 9830; a clamp-limited air pair moves at least as much with substeps 2 as with 1
```

- [ ] **Step 2: Run the suite to verify the new tests fail**

- [ ] **Step 3: Implement `HeatPass`**

Scratch `PackedInt64Array`s for cap, energy snapshot, cond and delta, sized once; the chunk visiting rule as the float pass (heat-active or transport-active, cross pairs once).

- [ ] **Step 4: Run the suite under `-d`**

- [ ] **Step 5: Commit**

```bash
git add src/cells/heat_pass.gd src/cells/heat_pass.gd.uid tests/unit/test_heat_pass.gd tests/unit/test_heat_pass.gd.uid
git commit -m "feat(cells): integer heat pass with snapshot conduction, exact sleeping and ledgers"
```

---

### Task 6: Integer PowderPass in column-parallel substeps

**Files:**
- Create: `src/cells/powder_pass.gd` (`class_name PowderPass`)
- Create: `tests/unit/test_powder_pass.gd`

**Interfaces:**
- Consumes: `CellWorld`.
- Produces: `run(world, props, sleep, tick_index: int) -> void`; `const FALL_SUBSTEPS := 3` (30 cells per second over `TICK_HZ`: one cell per substep at full speed); `const POWDER_SOLID_Q := FixedMath.FRAC_ONE / 2`; `const BODY_SOLID_Q := FixedMath.FRAC_ONE / 2`; `const HANDED_OFF := -2`; `var reverse_units := false` (tests only: columns and pairs processed in descending order; the result must not change). No `rng`, no `flip`, no `dt`.
- Structure (design S1): a tick is `FALL_SUBSTEPS` substeps; substep `k` has the global index `g = tick_index * FALL_SUBSTEPS + k` and runs two phases. The vertical phase treats every column as a work unit and walks it bottom-up. The diagonal phase treats column pairs as units: at parity `g % 2 == 0` the pairs are `(x, x + 1)` for even `x`, at parity 1 for odd `x`; an edge column left unpaired does nothing; a pair walks its rows bottom-up, the left column first within a row. A unit reads and writes only its own cells. A cell in a sleeping chunk is never an origin but may be a target. At the end of `run`, `world.sort_spawn_requests()` (controller ruling during Task 10: the canonical order cell, substance, kind, amount, energy lives on `CellWorld` and every pass that appends requests calls it) sorts the requests so their order does not depend on unit order.
- Vertical phase, per powder portion (owner powder, solvent -1) of an origin cell, in slot order: `f` (`FRAC_ONE`) for the cell below as the float pass's `_speed_factor` and `_can_enter` decide (`FRAC_ONE` into liquid or room, `clamp(mul_div(rho - d_dst, FRAC_ONE, rho), 0, FRAC_ONE)` when sinking through lighter powder, 0 when blocked or on the bottom row); `fall_carry[cell] += (f * POS_ONE) >> FRAC_SHIFT`; when `fall_carry[cell] >= POS_ONE` the portion moves one cell down by the float pass's `_move` rules in integers (liquid hand-off first; room with the gas push-back by `_lost_capacity_fraction`; else the swap with the lightest lighter powder, both directions by `move_amount` so energy follows R2) and the destination inherits `fall_carry[cell] - POS_ONE` while the origin's carry becomes 0 for its remaining portions. `room(dst) > 0` replaces the float dust test. `_lost_capacity_fraction(room_before, taken) -> int` in `FRAC_ONE`: `c_before = max(room_before, R_MIN_Q)`, `c_after = max(room_before - taken, R_MIN_Q)`, `FRAC_ONE - mul_div(c_after, FRAC_ONE, c_before)`; push-back moves `(amount * frac) >> FRAC_SHIFT` of every gas portion (R1). The sediment hand-off carries `"energy": energy_share(src, thermal_mass_of(m, sub), props)` and subtracts it.
- Diagonal phase: per powder portion whose cell below blocks it (`f == 0` straight down) and whose partner-column cell one row down can take it, with the diagonal's own `f` and the same `_move`. The carry grows once per substep (controller ruling during execution): by `(f * POS_ONE) >> FRAC_SHIFT` with `f` the straight-down factor when positive and otherwise the diagonal factor toward this substep's partner; the diagonal phase spends the carry but never adds to it, so a portion moves at most one cell per substep and three per tick, and a grain that fell in the vertical phase rolls only in a later substep. The carry is per cell (second ruling): it is fed by the first powder portion in slot order with a positive factor in the phase evaluated, that portion moves when the carry reaches `POS_ONE`, its cell-mates wait for a later substep, and an arriving remainder overwrites the destination's carry as the float pass did.
- Rest (controller ruling during execution): the carry resets to 0 at the end of a substep only when the straight-down factor and the factors toward both diagonal neighbours are all 0, regardless of parity (nowhere to go at all); otherwise a short carry is kept and accumulates across substeps and ticks. A cell whose carry changed without a move is marked, so a slow sink keeps its chunk awake (P5). `settled[cell] = 1` at the end of the tick for a cell whose powder neither left nor arrived in any substep; both cells of every move are marked and un-settled.

- [ ] **Step 1: Write the failing tests**

Port the rule-level tests of `test_powder_pass_f.gd` under their names where the rule survives (target order, blocking by walls and bodies, liquid hand-off, room before swap, denser blocks, lightest-lighter swap, push-back, refusals with no roll-back, settled and sleeping, conservation, overflow counting), re-deriving every value in substep semantics, and replace the sweep-specific ones (random diagonal, x flip, multi-cell walk, carry as a fraction of a step) with:

```gdscript
# powder_column_falls_together: a column of 5 grains of FRAC_ONE sand over a 4-cell hole in a 3x12 world: after one
#   tick every grain is exactly 3 rows lower, the column has no gap, and every fall_carry is 0
# powder_single_grain_three_cells: one grain in free air falls 3 cells in tick 1 and 6 after tick 2
# powder_sinking_pacing: a sand grain over a 10-tall column of ash: f == 838_860 (mul_div(2_621_440 - 524_288,
#   FRAC_ONE, 2_621_440)); the carry grows by (838_860 * 65_536) >> 20 == 52_428 per substep (POS scale):
#   52_428, 104_856 (move, 39_320), 91_748 (move, 26_212): 2 cells in tick 1 with fall_carry 26_212;
#   2 cells in tick 2 (carry 52_424); 3 cells in tick 3 (carry 13_100). (Corrected during execution: the
#   earlier numbers here were FRAC-scale.)
# powder_diagonal_parity: a grain on a one-cell peak with both diagonals free, in column 4 of a 9-wide world:
#   at global substep parity 0 (tick 0, substep 0) it rolls right to column 5; the same fixture in column 5 rolls
#   left to column 4; at parity 1 the sides swap
# powder_edge_column_unpaired: a grain in column 0 at a parity that leaves column 0 unpaired stays put that substep
# powder_gas_back_quanta: a grain of FRAC_ONE entering a cell with FRAC_ONE of air and room FRAC_ONE:
#   frac == FRAC_ONE - mul_div(52_428, FRAC_ONE, 1_048_576) == 996_148 (0.95); air moved
#   (1_048_576 * 996_148) >> 20 == 996_148, air kept 52_428; air energy follows R2
# powder_conserves_quanta: a 12x12 pour of 40 grains over 60 ticks: total sand and total energy equal before and
#   after, with the hand-off requests' amounts and energies counted
# powder_unit_order_independent: a 24x16 pour scenario run from equal worlds with reverse_units false and true
#   gives equal state_hash after 20 ticks
# powder_spawn_requests_canonical: hand-offs from two columns are listed in (cell, substance) order with either
#   reverse_units value
# powder_rest_carry_zero: a grain blocked in both phases of a substep (f == 0 straight down and diagonally) has
#   fall_carry 0 at its end; a grain with f == 838_860 and carry 838_860 keeps it (see powder_sinking_pacing)
# powder_sediment_handoff_energy: the hand-off request's energy equals the share subtracted from the source
```

- [ ] **Step 2: Run the suite to verify the new tests fail**

- [ ] **Step 3: Implement `PowderPass`**

- [ ] **Step 4: Run the suite under `-d`**

- [ ] **Step 5: Commit**

```bash
git add src/cells/powder_pass.gd src/cells/powder_pass.gd.uid tests/unit/test_powder_pass.gd tests/unit/test_powder_pass.gd.uid
git commit -m "feat(cells): integer powder pass in column-parallel substeps"
```

---

### Task 7: Integer GasField and GasLedger

**Files:**
- Create: `src/cells/gas_field.gd` (`class_name GasField`), `src/cells/gas_ledger.gd` (`class_name GasLedger`)
- Create: `tests/unit/test_gas_field.gd`

**Interfaces:**
- Consumes: `CellWorld`, `CellProps` quanta.
- Produces on `GasField`: `const PRESSURE_EPS_Q := 5242` (0.005 of `FRAC_ONE`, floor; read by `GasPooling` and `GasPass`); kinds as before; arrays `kind` Int32, `tau` Int64, `capacity` Int64, `quantity` Int64, `density` Int64, `perm` Int64 (`FRAC_ONE`), `body_of`, `sky_adjacent`, CSR bodies, `kinds_changed`, `touched`, the same methods (`kind_of`, `perm_of`, `refresh_cell`, `refresh_all`, `begin_tick`, `touch`, `refresh_touched`, `rebuild_bodies`, `pressure(cell) -> int` as `mul_div(quantity, FRAC_ONE, capacity)`); `refresh_cell` no longer compacts for dust (a zero-amount slot is compacted where it is created). Static definitions on `GasField` (moved here from the float `GasPass` so the field owns them): `tau_of(world, cell, props) -> int` (`FRAC_ONE` when the cell's thermal mass or energy is 0, else `mul_div(e_ambient(thermal_mass), FRAC_ONE, energy)`: ambient over actual, below `FRAC_ONE` when hot, exactly `FRAC_ONE` for a cell created at ambient), `capacity_of(world, cell, props) -> int` (`(max(room, R_MIN_Q) * tau) >> FRAC_SHIFT`), `density_index_of(world, props, cell) -> int` (`(mul_div(Σ amount * density_q >> FRAC_SHIFT, FRAC_ONE, q) * tau) >> FRAC_SHIFT`; 0 when q is 0). `_kind_from(mask, room, liquid, solid)`: closed when `room == 0 and liquid >= LIQ_MIN_Q`; pile when `solid >= POWDER_SOLID_Q`.
- Produces on `GasLedger`: `left`, `entered` as Dictionaries of int by substance id; `energy_left`, `energy_entered` ints; `add_left(sub, q: int, e: int)`, `add_entered`, `net(sub) -> int`, `energy_net() -> int`, `clear`.

- [ ] **Step 1: Write the failing tests**

Port the 8 tests of `test_gas_field_f.gd` under the same names, plus:

```gdscript
# field_tau_ambient_exact: a cell of FRAC_ONE air created at ambient has tau == FRAC_ONE and capacity == FRAC_ONE
#   (room FRAC_ONE; (1_048_576 * 1_048_576) >> 20)
# field_tau_hot: the same cell at energy 2756 (twice ambient): tau == 524_288, capacity == 524_288
# field_capacity_floor: a full sand cell with one gas quantum: room 0 → capacity == (52_428 * tau) >> 20
# field_density_index: half air half steam by quantity (524_288 each) at ambient: mass_sum == 943
#   ((524_288 * 1258 + 524_288 * 629) >> 20 == 989_331_456 >> 20); mean == mul_div(943, FRAC_ONE, 1_048_576) == 943;
#   index == (943 * tau) >> 20 == 943 with tau FRAC_ONE
# ledger_integers: add_left(5, 7, 3) twice gives left[5] == 14, energy_left == 6, net(5) == 14, energy_net() == 6
```

- [ ] **Step 2: Run the suite to verify the new tests fail**

- [ ] **Step 3: Implement `GasField` and `GasLedger`**

- [ ] **Step 4: Run the suite under `-d`**

- [ ] **Step 5: Commit**

```bash
git add src/cells/gas_field.gd src/cells/gas_field.gd.uid src/cells/gas_ledger.gd src/cells/gas_ledger.gd.uid tests/unit/test_gas_field.gd tests/unit/test_gas_field.gd.uid
git commit -m "feat(cells): integer gas field caches and ledger; tau as the ambient energy ratio"
```

---

### Task 8: Integer GasPooling

**Files:**
- Create: `src/cells/gas_pooling.gd` (`class_name GasPooling`)
- Create: `tests/unit/test_gas_pooling.gd`

**Interfaces:**
- Consumes: `GasField`, `GasLedger`, `CellWorld.energy_share`, `CellWorld.energy_at`.
- Produces: `run(world, props, field, sleep, ledger) -> void` with the float algorithm's structure (classify, sides, pool substances, slot check, remove surplus, distribute, exit leftover for sky bodies) in integers, reading `GasField.PRESSURE_EPS_Q`: targets `p * C >> FRAC_SHIFT` with `p` in `FRAC_ONE` (a sealed body's `p = mul_div(Σ Q, FRAC_ONE, Σ C)`); trigger when `|delta| > (PRESSURE_EPS_Q * C) >> FRAC_SHIFT` for any cell; every cell with `delta != 0` takes part (no `MOVE_EPS`); a surplus cell gives `(amount_i * delta) / Q` per gas portion (floor; the remainder stays, R1) and its energy share by thermal mass (R2) into the pool; a sealed body gives deficit cell `i` `mul_div(deficit_i, moved, deficit_sum)` of the pool mix (no "last takes the rest"); a sky body gives `min(deficit_i, pool_left)` then ambient air for the rest (`deficit - received`) with energy `ambient_energy_of(rest, air, props)` booked as entered; `_deliver` gives each pool substance `mul_div(give, held, pool_left)` (floor, no dust skip) with energy `mul_div(pool_energy, s_given, pool_thermal_mass)` where `s_given` is the thermal mass of what the cell received (the sum of `thermal_mass_of` over the delivered substances) and `pool_thermal_mass` the pool's thermal mass before the give, so energy follows thermal mass (R2) and the pool's energy remainder stays in the pool; after distribution and exits, what the pool still holds (quantity per substance and energy) returns to the lowest-index surplus cell by `add_with_energy` (R1 pool rule); a sky body's exits give `min(share, Q)` of their own mix to the sky with energy by R2, and `_discard_pool` books the pool's remainder as left only for a sky body (a sealed body's remainder returns). Marking (controller ruling during Task 10): a cell is marked and touched whenever pooling changed its quantity or energy; the band is the trigger only, so a trace delivered into a sleeping chunk wakes it and sleeping stays exact (P5).

- [ ] **Step 1: Write the failing tests**

Port the 16 tests of `test_gas_pooling_f.gd` under the same names with derived quanta, replacing every "last cell takes the rest" expectation by the floor-and-return rule, plus:

```gdscript
# pooling_sealed_conserves_exactly: a sealed body of 5 cells with quantities (3_000_001, 1_000_000, 1_000_000,
#   1_000_000, 1_000_000) at capacity FRAC_ONE each: p == mul_div(7_000_001, FRAC_ONE, 5_242_880) == 1_400_000
#   (7_000_001 / 5, floor); targets (1_400_000 * FRAC_ONE) >> 20 == 1_400_000 each; the surplus cell gives
#   1_600_001; the four deficits of 400_000 sum to 1_600_000; each deficit cell receives
#   mul_div(400_000, 1_600_001, 1_600_000) == 400_000; the pool's leftover 1 returns to the surplus cell, which
#   ends at 1_400_001; total quantity 7_000_001 before and after
# pooling_remainder_to_lowest_giver: two surplus cells (indices 3 and 9) and one deficit: the leftover lands in cell 3
# pooling_energy_follows_mass: the surplus cell at 303 degrees, deficits at 293: energies move by energy_share and
#   the body's energy total is unchanged to the quantum
# pooling_sky_entered_energy: a sky body deficit of 100_000 filled with ambient air books entered energy
#   ambient_energy_of(100_000, air) == mul_div(1378, 29_484, 309_165) == 131 (the fine proportion of the
#   creation figure; corrected during execution from the coarse chain's 128, see the Task 8 rulings)
# pooling_trigger_band_quanta: a body whose largest |delta| is exactly (5242 * C) >> 20 is not triggered;
#   one quantum more is
# pooling_orientation: a body with one deficit and one surplus swapped in index order gives the mirrored result
```

- [ ] **Step 2: Run the suite to verify the new tests fail**

- [ ] **Step 3: Implement `GasPooling`**

- [ ] **Step 4: Run the suite under `-d`**

- [ ] **Step 5: Commit**

```bash
git add src/cells/gas_pooling.gd src/cells/gas_pooling.gd.uid tests/unit/test_gas_pooling.gd tests/unit/test_gas_pooling.gd.uid
git commit -m "feat(cells): integer gas pooling; floored shares, remainder to the lowest-index giver"
```

---

### Task 9: Integer GasAdvection in column-parallel substeps

**Files:**
- Create: `src/cells/gas_advection.gd` (`class_name GasAdvection`)
- Create: `tests/unit/test_gas_advection.gd`

**Interfaces:**
- Consumes: `GasField`, `CellWorld.rise_carry_sub` / `rise_carry` (the carries live in the world; the pass keeps no carry arrays), `energy_share`.
- Produces: `run(world, props, field, sleep) -> void`; `const RISE_SUBSTEPS := 10` (100 cells per second over `TICK_HZ`: one cell per substep at full lift); `var reverse_units := false`; `var visited_columns := 0` (the columns the last run processed, for tests and the probe).
- Structure (design S1): at the start of a run the pass lists, from the refreshed field, the columns holding a gas portion with positive lift in a cell of an active chunk; a parcel never leaves its column and exchanges change only cells of such columns, so the list is exact for the whole tick, and a uniform atmosphere visits nothing. Then `RISE_SUBSTEPS` substeps, each treating every listed column as a work unit walked top-down, so a parcel that rose into a cell above is not processed again in the substep.
- Per gas portion of a cell in an active chunk, in slot order: the target `u` is the cell above (none on row 0; a wall or closed target, or a pair whose permeability `min(perm[cell], perm[u])` is 0, gives lift 0: controller ruling during execution, so a sealed parcel rests and its chunk sleeps); lift `f = clamp(mul_div(d_u - ((rho * tau_cur) >> FRAC_SHIFT), FRAC_ONE, d_u), 0, FRAC_ONE)` when `d_u > 0`, else 0, from the field's caches; the cell's carry belongs to one substance (`rise_carry_sub`), fed by the portion with the greatest lift (ties to the lowest slot; controller ruling during Task 10: the first-slot rule starved steam behind warm air), the carry value persisting across a change of feeder; a lift below `LIFT_EPS_Q = GasField.PRESSURE_EPS_Q` is 0 (the pressure band's half percent as a sleeping rule, design R5: a one-quantum temperature difference rests); `carry += (f * POS_ONE) >> FRAC_SHIFT`; when `carry >= POS_ONE` the parcel exchanges one cell up as the float pass's `_exchange` does in integers: `up = (min(q, Q_u) * perm_pair) >> FRAC_SHIFT` of the parcel goes up with its energy share (R2, by the fine chain: `energy_share(cur, thermal_mass_fine_of(up, s, props), props)`) and the same `up` of the upper cell's mix comes down as `(amount_m * up) / Q_u` per portion (floor; the remainder stays, R1) with their fine-chain energy shares, both slot checks before anything moves; `carry - POS_ONE` travels with the parcel to `u` and the origin's carry is cleared; a lift of 0, an `up` of 0 or a refused exchange leaves the carry 0 (a parcel at rest carries nothing); entering a sky cell ends the parcel's motion (the sky reset takes it). Both cells of an exchange are refreshed in the field and marked. No `AMOUNT_EPS` special cases.

- [ ] **Step 1: Write the failing tests**

Port the rule-level tests of `test_gas_advection_f.gd` under their names where the rule survives (lift from the density index, heavy gas sinks as the light gas rises, wall and closed targets stop, sky target ends, permeability throttles, refusals with no roll-back, remainders, marking and refresh, conservation), re-deriving every value in substep semantics (a steam parcel under ambient air: `d_u == 1258`, `(rho * tau) >> 20 == 629`, `f == mul_div(629, FRAC_ONE, 1258) == 524_288`), and add:

```gdscript
# advection_half_lift_five_cells: a FRAC_ONE steam parcel at the bottom of a 20-tall column of ambient air rises
#   exactly 5 cells in one tick (f 524_288; the carry grows (524_288 * 65_536) >> 20 == 32_768 per substep, POS
#   scale: moves at substeps 2, 4, 6, 8, 10) and ends with carry 0
# advection_near_full_lift_nine_cells: a steam parcel under a 12-tall column of a test-local heavy gas
#   (add_ppm density 1_200_000, hc 240_000; density_q 1_258_291): f == mul_div(1_258_291 - 629, FRAC_ONE,
#   1_258_291) == 1_048_051, increment 65_503 per substep; the carry is short at substep 1 and the parcel moves
#   at substeps 2 to 10: 9 cells in one tick, carry 65_206 at its end (full lift is the limit of a weightless
#   parcel, never reached). (Corrected during execution: the earlier figures here were FRAC-scale.)
# advection_exchange_quanta: parcel 300_000 steam under FRAC_ONE air at perm FRAC_ONE: up == 300_000,
#   down == 300_000 of air ((1_048_576 * 300_000) / 1_048_576), energies by R2, quantities of both cells unchanged
# advection_remainder_stays: a mix of two gases 1_000_001 and 1 under a parcel of 500_000: the share of the
#   1-quantum portion floors to 0 and stays; the pair's quantities differ by exactly that quantum
# advection_carry_in_world: a parcel whose carry is non-zero at the end of a tick (the implementer's fixture:
#   hot steam at f 613_475 ending the tick at row 6 with rise_carry 55_740 for the steam id, derived from the
#   chain) leaves world.rise_carry and rise_carry_sub set, and the state_hash differs from a world without the carry
# advection_skips_columns_without_lift: a uniform atmosphere: visited_columns == 0 and the state_hash is unchanged
# advection_unit_order_independent: a 24x24 field with three puffs run from equal worlds with reverse_units
#   false and true gives equal state_hash after 20 ticks
# advection_conserves_quanta: a 10x20 column of steam under air over 30 ticks: totals and energies equal
```

- [ ] **Step 2: Run the suite to verify the new tests fail**

- [ ] **Step 3: Implement `GasAdvection`**

- [ ] **Step 4: Run the suite under `-d`**

- [ ] **Step 5: Commit**

```bash
git add src/cells/gas_advection.gd src/cells/gas_advection.gd.uid tests/unit/test_gas_advection.gd tests/unit/test_gas_advection.gd.uid
git commit -m "feat(cells): integer gas advection in column substeps; carries in the world state"
```

---

### Task 10: Integer GasPass

**Files:**
- Create: `src/cells/gas_pass.gd` (`class_name GasPass`)
- Create: `tests/unit/test_gas_pass.gd`

**Interfaces:**
- Consumes: Tasks 7 to 9.
- Produces: `run(world, props, sky_cells, sleep) -> void` in the float order (snapshot, links, advection, diffusion, trap, refresh, pooling, sky reset, refresh); the pressure band is `GasField.PRESSURE_EPS_Q`; `const DIFF_DIVISOR := 50` (0.2 per second over `TICK_HZ`), `const PORE_SHIFT := 2` (2.5 per second over `TICK_HZ` is a quarter), `const EQUALISE_SHIFT := 2`; `field`, `advection`, `pooling`, `ledger`, new-world detection by identity as before. Links: `dp = pressure(c) - pressure(n)` oriented from the higher; skip when `dp < PRESSURE_EPS_Q`; `q_eq = mul_div(dp, mul_div(C_c, C_n, C_c + C_n), FRAC_ONE)`; `q = (((perm_pair >> PORE_SHIFT)) * q_eq) >> FRAC_SHIFT` (the `EQUALISE_SHIFT` clamp is implied because perm is at most `FRAC_ONE`); applied as a fraction of the live source quantity per gas portion: `(amount_i * q) / Q_src` floor. Diffusion per pair and substance: `scale = ((min(qa, qb) * perm_pair) >> FRAC_SHIFT) / DIFF_DIVISOR`; `xa = mul_div(qa_s, FRAC_ONE, qa)`, `xb` likewise; from the higher fraction to the lower: `d = (scale * (xa - xb)) >> FRAC_SHIFT`; no `MOVE_EPS`. Trap: as before with energy shares. Sky reset: every listed cell is rewritten to exactly `FRAC_ONE` of air at ambient energy for that air (`ambient_energy_of(FRAC_ONE, air) == e_ambient(301) == 1378` for one cell of air) and the ledger books per portion the amount minus its target (left with its energy share by the fine chain, or entered as ambient air with `ambient_energy_of(net, air, props)`), then the residual energy so that `ledger.energy_net() == energy_before - energy_after` exactly; a cell is marked when anything changed. Energy shares everywhere in the pass take fine masses (`thermal_mass_fine_of`), per the Task 8 ruling.

- [ ] **Step 1: Write the failing tests**

Port the 37 tests of `test_gas_pass_f.gd` under the same names with derived quanta, plus:

```gdscript
# gas_link_quanta: pile cell at pressure 2 * FRAC_ONE beside a free cell at FRAC_ONE, both capacity FRAC_ONE,
#   perm FRAC_ONE: q_eq == mul_div(1_048_576, 524_288, 1_048_576) == 524_288; q == (262_144 * 524_288) >> 20 == 131_072
# gas_diffusion_quanta: a (steam FRAC_ONE) beside b (air FRAC_ONE): scale == 1_048_576 / 50 == 20_971;
#   steam: xa == FRAC_ONE, xb == 0, d == 20_971 from a to b; air the same the other way
# gas_sky_reset_exact: a sky cell with 2 * FRAC_ONE of air at its ambient energy 2760 (coarse thermal mass 603:
#   mass 2516, (2516 * 251_658) >> 20; e_ambient (603 * 19_202_048) >> 22): left air 1_048_576 with energy share
#   by the fine chain mul_div(2760, 309_165, 618_331) == 1379 (the fine mass of 2 * FRAC_ONE of air is
#   (2_097_152 * 1258 * 251_658) >> 30 == 618_331); after: FRAC_ONE at ambient_energy_of == 1378; the
#   residual 2760 - 1378 - 1379 == 3 is booked as energy left; ledger.energy_net() == 1382 == 2760 - 1378
# gas_tick_conserves_quanta: the 96x72 vessel full of air with a steam puff, 100 ticks: for air and steam,
#   total(after) == total(before) - Σ ledger.net(sub), and energy likewise with energy_net, to the quantum
# gas_orientation_link: swapping the pressures of the link pair gives the mirrored flux
```

The former steam-drift bound of one part in a thousand becomes this equality.

- [ ] **Step 2: Run the suite to verify the new tests fail**

- [ ] **Step 3: Implement `GasPass`**

- [ ] **Step 4: Run the suite under `-d`**

- [ ] **Step 5: Commit**

```bash
git add src/cells/gas_pass.gd src/cells/gas_pass.gd.uid tests/unit/test_gas_pass.gd tests/unit/test_gas_pass.gd.uid
git commit -m "feat(cells): integer gas pass; links, diffusion and sky ledger exact to the quantum"
```

---

### Task 11: Tick, sandbox, renderer, inspector, determinism tests and static guards

**Files:**
- Create: `src/cells/cell_tick.gd` (`class_name CellTick`)
- Modify: `src/cells/cells_sandbox.gd`, `src/cells/cell_renderer.gd`, `src/cells/cell_inspector.gd`, `tests/perf/gas_probe.gd`
- Modify: `tests/unit/test_cell_renderer.gd`, `test_cell_inspector.gd`, `test_vessel.gd`, `test_chunk_sleep.gd`, `test_cell_props.gd` (switch from the F world and helpers to the integer ones)
- Create: `tests/unit/test_cell_tick.gd`, `tests/unit/test_static_guards.gd`

**Interfaces:**
- Produces on `CellTick`: `run_tick()` calling `world.begin_tick`, `sleep.begin_tick`, `heat.run`, `powder.run(world, props, sleep, tick_index)`, `gas.run`, then `timings_ms`, `messages`, `tick_index += 1`; `var run_seed := 42` (kept for the designs that will draw from `FixedMath.hash32`; nothing in this plan's passes is random); no `dt`; `apply_inputs(events: Array)` where an event carries a `"type"`: a `"paint"` event is `{"tick": int, "type", "cell": int, "substance": int, "amount": int, "owner": int}` applied at the start of the tick whose index matches (design P1), with powder paint displacing gas by the sandbox law and gas paint adding quantity, marking the cells, every due non-wall paint event logged (amount 0 included) so the log replays exactly; a `"burner"` event is `{"tick", "type": "burner", "on": bool}` applied to `heat.burner_on` and logged, the sandbox's burner key queuing it for the next tick (controller ruling during execution: the burner is an input, or a replay cannot reproduce a session that used it).
- Sandbox: mouse state is sampled each physics frame into a pending event per painted cell (powder: fill the room; steam: `STEAM_PER_FRAME_Q := 10_486` quanta, 0.01 of a cell, summed over the frames of a tick), and the pending events are handed to `apply_inputs` at the tick, so the tick sees inputs only at its boundary. `_displace_blob_gas` in quanta with `R_MIN_Q` and `GasField.tau_of` / `capacity_of`. The sandbox keeps an `inputs: Array` log of every applied event with its tick, the seed of the replay recorder to come.
- Renderer: the temperature image is built from `temperature_q` converted to float32 degrees in the renderer (allowed: a display boundary); amounts compared as ints. Inspector: temperature shown as `float(temperature_q) / TEMP_ONE`, amounts as `float(q) / FRAC_ONE`, pressure from the field's ints.
- Static guards: `test_static_guards.gd` reads every `src/cells/*.gd` not in the allowlist (`cell_renderer.gd`, `cell_inspector.gd`, `cells_sandbox.gd`, and any `*_f.gd`) with the `##` and `#` comment text stripped, and fails if a line contains `float(`, `: float`, `-> float`, `randf`, `randi`, `RandomNumberGenerator`, `PackedFloat32Array`, `PackedFloat64Array`, `is_equal_approx`, `hash(`, or a float literal (`\d+\.\d+`); and reads every `tests/unit/test_*.gd` except `test_polygon_rasterizer.gd`, `test_substance_data.gd`, `test_cell_props.gd` (legacy float getters) and `*_f.gd`, failing on `is_equal_approx`, `near(`, `absf(`.

- [ ] **Step 1: Write the failing tests**

`test_cell_tick.gd`: port the 13 tests of `test_cell_tick_f.gd` (order, timings, messages, overflow count, seed sensitivity, the pour and puff sleep gates with `SLEEP_WINDOW := 30`, conservation now as equalities), plus:

```gdscript
# tick_hash_repeats: two fresh vessels with fill_air and the same four-column pour inputs, 50 ticks: equal state_hash
# tick_sleep_exact: the same scenario with sleep.mark_all() before every tick versus normal sleeping: equal state_hash
#   after 50 ticks (design P5)
# tick_save_load_mid_run: save at tick 2 of the pour scene and tick 3 of the puff scene (carries and gas in flight;
#   controller ruling during execution: a settled world cannot catch a pass-state leak), copy_from into a new world
#   with a new CellTick at that tick_index, run to the scene's end: state_hash equals the uninterrupted run (design P6);
#   tick_sleep_exact and this test carry a vacuity guard (some tick with active_count below chunk_count while the
#   hash still changes), which needs a 64x48 scene, and tick_sleep_exact adds a burner-on pair
# tick_golden_pour: the four-column pour on the 32x16 vessel, 100 ticks: state_hash == <pinned by replay, written
#   by the implementer with the derivation "pinned 2026-10-xx from commit <hash>">
# tick_golden_puff: one FRAC_ONE steam puff at the vessel centre, 60 ticks: state_hash == <pinned by replay>
# tick_inputs_at_boundary: an event for tick 3 applied by apply_inputs changes nothing at ticks 0 to 2 (hash equal
#   to the input-free run through tick 2) and the state at tick 3
# tick_conserves_exactly: 100 ticks of pour plus puff with the burner on: per substance
#   total(after) == total(before) + Σ inputs - Σ gas.ledger.net(sub); energy likewise with the heat and gas ledgers
```

`test_static_guards.gd`: `guard_no_floats_in_update_path` (passes on the migrated files; a probe fixture string with `x * 0.5` is rejected by the scanner function), `guard_no_tolerances_in_cell_tests`.

- [ ] **Step 2: Run the suite to verify the new tests fail**

- [ ] **Step 3: Implement `CellTick`, switch the sandbox, renderer, inspector, the five switched suites and `gas_probe.gd`**

`gas_probe.gd` gains a throughput gate: `PASS` when the measured tick-1 pour and puff times are at most 1.2 times 9.2 ms and 13.4 ms (design G5 against the float baselines of core design 10.3); the 8 ms gate line stays as the user left it (accepted unmet).

- [ ] **Step 4: Run the suite under `-d`, the sandbox headless, the probe**

Expected: all pass, no warnings; the sandbox prints nothing; the probe prints its gates.

- [ ] **Step 5: Commit**

```bash
git add src/cells tests/unit tests/perf/gas_probe.gd
git commit -m "feat(cells): integer tick with boundary inputs; sandbox, renderer, inspector switched; determinism tests and static guards"
```

---

### Task 12: Remove the float world; documents and coverage audit

**Files:**
- Delete: every `src/cells/*_f.gd` with its `.uid`, every `tests/unit/*_f.gd` with its `.uid`, `tests/unit/cell_test_helpers_f.gd`
- Modify: `src/cells/cell_props.gd` (remove the float arrays and `add`), `tests/unit/test_static_guards.gd` (drop the `*_f.gd` allowance), `tests/unit/test_cell_props.gd`
- Modify: `docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md` (the rows of design 9.1: sections 2, 3, 4.1, 4.2, 6.1, 6.5, 6.7, 7.1 to 7.3, 10.2, 13.1, 13.3, 16 in integer terms; 7.3's burner stub becomes the temperature source of Task 5 with `burner_temperature_q` as the dial; 6.1 and 6.5 describe the column substeps of Tasks 6 and 9; the acceptance line for the 8 ms gate in 10.3: "2026-10-20: accepted as-is for now by the user"), `docs/superpowers/specs/2026-10-18-gas-pooling-design.md` section 9 (rules of record in quanta: `PRESSURE_EPS_Q`, the floor-and-return pooling rule, no dust rules, tau as the ambient energy ratio), `docs/superpowers/specs/2026-10-20-exact-arithmetic-design.md` (4.3: tau is ambient over actual as the code has it; the air example's derived numbers 301 and 1378; status line "implemented by the migration plan, commit <hash>"), `tests/COVERAGE.md` (every row in quanta and equality; new rows for design sections 4.1 to 4.5, 5.1 to 5.3, 6 P1 to P8, 7 T1 to T7, 8 S1 to S6, each naming its test; no `GAP`), `CLAUDE.md` (Key Commands: the GPU exactness probe `godot --path . -d --script tests/perf/exact_arith/gpu_integer.gd`, windowed, run by hand on a new machine)
- Modify: the vault is not touched (the item is already marked done).

- [ ] **Step 1: Delete the float files and the float arrays; tighten the guard**

- [ ] **Step 2: Run the suite under `-d`, the sandbox headless, the legacy scene headless, the probe**

Expected: the suite reports only integer suites, all passing, no warnings; both scenes print nothing; `grep -rn "Float32\|Float64\|float(" src/cells/*.gd` returns matches only in `cell_renderer.gd`, `cell_inspector.gd`, `cells_sandbox.gd`.

- [ ] **Step 3: Rewrite the documents and the coverage matrix**

Audit: every rule in design sections 4 to 8 and every rule of record in the amended core and gas designs has a row naming a passing test; a row without one is a plan defect to fix in this task, not a `GAP`.

- [ ] **Step 4: Commit**

```bash
git add -A src/cells tests/unit tests/COVERAGE.md docs/superpowers/specs CLAUDE.md
git commit -m "chore(cells): float world removed; specs and coverage in integer terms"
```
