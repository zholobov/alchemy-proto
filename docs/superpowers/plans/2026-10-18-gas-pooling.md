# Gas Pooling Implementation Plan (gas pass redesign)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the gas pass's explicit pressure exchange with pooling over connected bodies of free air, throttled links through powder piles, and whole-cell buoyant advection, so a disturbed field is level and asleep within 30 ticks and steam crosses the pot in about a second.

**Architecture:** The gas pass becomes four small classes over the same `CellWorld` arrays: `GasField` keeps persistent per-cell caches (kind, capacity, quantity, density, permeability) and the body labels; `GasPooling` levels every body that holds an active cell; `GasAdvection` walks gas parcels up in whole-cell exchange steps; `GasPass` keeps the definitions and constants, runs the order snapshot, links, advection, diffusion, trap, pooling, sky reset, and owns the sky ledger. Links and diffusion are written as flux lists computed from a read-only snapshot and applied afterwards (Jacobi form); advection is a sequential parcel walk on live state; pooling is a CPU reduction.

**Tech Stack:** Godot 4.6.2, GDScript, the headless unit runner `tests/unit/run_unit_tests.gd`, a headless perf probe under `tests/perf/`.

**Spec:** `docs/superpowers/specs/2026-10-18-gas-pooling-design.md` (sections 4 to 8), amending `docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md` sections 5, 6.5, 10.3 and 16. Executors read both.

## Global Constraints

- GDScript only; no worker thread, no C++, no GPU pass (design section 2, user decision).
- Never use `@warning_ignore`. Fix the root cause: `int(float(a) / float(b))` for integer division, `p_` prefixes against shadowing, `_` prefixes on unused parameters, typed loop variables over array literals (`for offset: Vector2i in [...]`). A script with a warning under `-d` is not done.
- Tabs, `class_name` on every class, `##` doc comments, typed variables, one class per file, one responsibility per class, as in `src/cells/`.
- Behaviour comes from generic laws and substance data. No rule names a situation ("steam over sand", "the burner").
- Constants kept with their values: `R_MIN` 0.05, `T_ZERO` 273, `T_AMBIENT` 20, `DIFF_RATE` 0.2, `LIQ_MIN` 0.125, `POWDER_SOLID` 0.5, `MOVE_EPS` 1e-5 (relative), `EQUALISE_FRACTION` 0.25, `PRESSURE_EPS` 0.005. Removed: `PRESSURE_RATE`, `BUOY_RATE`, `CAP`, `SKY_RATE`. New: `RISE_SPEED` 100 cells/s, `PORE_RATE` 2.5 per second, `SubstanceDef.permeability` default 1.0. Every rate scales with `dt` (`CellWorld.TICK_DT` 0.1 in the tick).
- Determinism: no randomness in the gas pass; fixed sweep orders (rows top-down, x ascending; body segments in ascending cell order); no iteration over Dictionaries in any pass.
- Conservation: amount per substance and energy conserved up to float rounding except through the sky, which the ledger accounts per tick; the dust rule (`compact` drops portions at or below `AMOUNT_EPS`) is the only other loss and only ever drops, never creates.
- Tests: headless, hand-derived numbers with the derivation in the test's doc comment, one stated break per test, measured values in the result message via `String.num(v, 6)`; `tests/COVERAGE.md` gains a row per new rule and ends the plan with no `GAP` row. Import before running: `godot --headless --import --path .`; run under `-d` so analyzer warnings print: `godot --path . --headless -d --script tests/unit/run_unit_tests.gd`. A suite missing from the output is a parse error: read the console. Never run a script with a known parse error under `-d` (it opens an interactive debugger break and hangs).
- Performance gate (headless, this machine, Task 6): idle tick under 1 ms; thin pour under 8 ms per tick while settling and asleep within 30 ticks of rest; steam puff under 8 ms per tick while rising and asleep within 30 ticks of leaving. A number above the gate is a failed plan to report, not a tuning note.
- Sandbox: `godot --path . src/cells/cells_sandbox.tscn`. "Build and run" means import and launch; never kill a running game; no test suite runs unless asked. Headless scene check: `godot --headless -d --quit-after 60 --path . src/cells/cells_sandbox.tscn` (prints no `SCRIPT ERROR` / `WARNING` lines).
- Branch `feature/gas-pooling` from `experiment/blocky-grid`. Commit after every task, never push unless asked, commit the `.uid` files the import generates next to new scripts. Commit trailer on every commit:

```
Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV
```

## Decisions this plan makes beyond the design (fold into the spec in Task 7)

Amended during execution; the rules as built are in the design document's section 9.

1. **One advection sweep, not two.** The design's mirror sweep (heavy gas sinking, bottom-up) would move every light-under-heavy pair a second time: after the up sweep lifts steam five cells, a bottom-up sweep finds air above steam at every row it passes and sinks it through the same parcel again, carrying the parcel to the top in one tick. Every exchange is symmetric, so a heavy gas sinks because the lighter gas beneath it rises through it; the top-down sweep alone covers both. Pinned by `advection_heavy_gas_sinks`.
2. **Pooling's surplus floor and mark threshold are `PRESSURE_EPS * C_i`; its deficit floor stays `MOVE_EPS * C_i`.** A trace of 1e-4 steam in a cell 5e-5 over the body pressure would otherwise be moved as a 5e-9 share, land under `AMOUNT_EPS` and be dropped by the dust rule every tick; the plan-1 floor already defines "settled" as within half a percent of pressure. A cell above that floor is levelled completely and its surplus spreads to every cell meaningfully below target (a puff of 1 in a 256-cell sealed body gives each cell 0.0039), so the body is level after one tick; a cell whose quantity changed by at most `PRESSURE_EPS * C_i` is changed and refreshed but not marked, so the puff marks only its own chunk and a levelled body marks nothing next tick.
3. **A sky body's surplus displaces the top layer instead of vanishing where it arose.** The design discards the surplus mix; for a unit of heavy gas or any gas that does not rise within the tick, that deletes half the puff on the spot. Here the surplus pool is deposited into the body's sky-adjacent cells and the same quantity of their own mix leaves through the sky, so what exits is the top's composition. Deficits are still filled with ambient air drawn from outside (design 4.2).
4. **Diffusion loses `CAP`** with the other removed constants: at `TICK_DT` a pair moves at most 2 percent of a substance's quantity and four pairs at most 8 percent, and `move_amount` never moves more than a cell holds; the dt-10 half of `gas_diffusion_cap_and_min_q` is dropped and its `min(Q)` half rebuilt without a temperature contrast (pooling would otherwise redistribute the energy diffusion carries).
5. **`refresh_cell` compacts dust.** The snapshot already loops a cell's slots; when it sees a portion at or below `AMOUNT_EPS` it calls `compact` so dust never survives a snapshot, and the pass no longer compacts every active cell (that sweep alone would cost several milliseconds on a half-awake grid). A sealed body under steady heating (a lidded pot, plan 3) is levelled every tick by the hot cells' surplus; the far cells change under the mark threshold and stay asleep, so the cost is the pooling reduction, not a wake-up.

## Review Focus

1. A deficit cell whose six slots hold none of the pool's substances: the overflow is counted, the cell is untouched, the matter reaches the other deficit cells or the sky-adjacent cells, nothing is lost. Test `pooling_full_cell_overflow` (Task 3).
2. A parcel whose upper cell cannot take its substance, or whose own cell cannot take the upper cell's mix (six slots): the step is refused before anything moves, the parcel stops with carry zero, amounts and energy unchanged. Test `advection_refused_by_full_cell` (Task 4).
3. A sealed body with one surplus cell and every deficit under the mark threshold: the surplus spreads to all of them, only the surplus cell's chunk is marked, nothing is lost. Test `pooling_floor_and_marks` (Task 3).
4. A parcel rising from an active chunk into a sleeping chunk: the exchange happens, both cells are marked, the sleeping chunk wakes next tick. Test `advection_crosses_into_sleeping_chunk` (Task 4).
5. A parcel reaching a sky cell on the grid's top row: the exchange into the sky happens, the parcel stops, no index goes out of range, the sky reset returns it to the ledger. Test `gas_sky_takes_parcel` (Task 5).

## File Structure

| file | responsibility |
|---|---|
| `src/substance/substance_def.gd` (modify) | `permeability` export in the Powder group |
| `src/cells/cell_props.gd` (modify) | `permeability` packed array, `add` parameter, `from_substances` copies it |
| `src/cells/cell_world.gd` (modify) | `can_take(cell, subs, own)`: whether a cell has a slot for each listed substance |
| `src/cells/gas_field.gd` (create) | persistent per-cell gas caches, kinds, link permeability, body labels (CSR), touch/refresh bookkeeping |
| `src/cells/gas_ledger.gd` (create) | per-tick totals of what left and entered through the sky, per substance and as energy |
| `src/cells/gas_pooling.gd` (create) | pooling of every body with an active cell: sealed bodies level to their mean, sky bodies to pressure 1 with the top-layer exit |
| `src/cells/gas_advection.gd` (create) | whole-cell buoyant steps with per-(cell, substance) carry |
| `src/cells/gas_pass.gd` (rewrite) | constants, static definitions (`tau`, `capacity`, `pressure`, `density_index`), run order, pile links, diffusion, trap, sky reset |
| `tests/unit/cell_test_helpers.gd` (modify) | `make_props` unchanged; helper `gas_of` shared by the gas suites |
| `tests/unit/test_cell_props.gd`, `test_substance_data.gd`, `test_cell_world.gd` (modify) | permeability and `can_take` rows |
| `tests/unit/test_gas_field.gd`, `test_gas_pooling.gd`, `test_gas_advection.gd` (create) | suites for the three new classes |
| `tests/unit/test_gas_pass.gd` (modify) | removed-behaviour tests replaced; unchanged-rule tests kept |
| `tests/unit/test_cell_tick.gd` (modify) | sealed scenes open their former sky cells; sky-ledger conservation; thin-pour and steam-puff sleep gates; `SLEEP_WINDOW` 30 |
| `tests/perf/gas_probe.gd` (create) | headless probe printing the three gate scenarios' tick costs and sleep ticks |
| `tests/COVERAGE.md` (modify) | section 6.5 rewritten from the design's section 4; new rows pinned |
| `docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md` (modify) | sections 5, 6.5, 10.3, 16 rewritten from the design plus the decisions above |
| `docs/superpowers/specs/2026-10-18-gas-pooling-design.md` (modify) | status line, measured numbers, the decisions above recorded |

Suite conventions (from `tests/unit/test_gas_pass.gd`): `class_name Test...`, `extends RefCounted`, `const H := preload("res://tests/unit/cell_test_helpers.gd")`, `static func run_tests() -> Array` listing `_test_...()` calls, each returning `H.result(name, ok, msg)` with the expected and measured values in `msg`; `_f(v)` is `String.num(v, 6)`. Fixture ids: `H.AIR` 1, `H.SAND` 2, `H.ASH` 3, `H.WATER` 4, `H.STEAM` 5, `H.IRON` 6, `H.GRAVEL` 7; densities air 0.0012, steam 0.0006, sand 2.5; heat capacities air 0.24, steam 0.5, sand 0.2. A sealed test world is one whose mask has no `MASK_SKY` cell and whose `run` gets an empty sky list (`NO_SKY`). A full sand cell (sand 1.0) has room 0, so its capacity is `R_MIN * tau` = 0.05 at ambient.

---

### Task 1: `permeability` substance property

**Files:**
- Modify: `src/substance/substance_def.gd` (Powder group, after `support_strength`)
- Modify: `src/cells/cell_props.gd`
- Test: `tests/unit/test_substance_data.gd`, `tests/unit/test_cell_props.gd`

**Interfaces:**
- Produces: `SubstanceDef.permeability: float` (export, default 1.0, doc: how freely gas passes through a packed cell of this powder, 1 fully, 0 sealed); `CellProps.permeability: PackedFloat32Array` (index 0 is 0.0); `CellProps.add(p_name, p_phase, p_density, p_heat_capacity, p_conductivity, p_support_strength = 10.0, p_color = Color.WHITE, p_permeability = 1.0) -> int`; `CellProps.from_substances` copies `d.permeability` (a null entry gets 0.0).

- [ ] **Step 1: Write the failing tests**

Append to `test_substance_data.gd` and `test_cell_props.gd`, registered in their `run_tests()`:

```
substance_permeability_default: load sand.tres and air.tres; assert permeability 1.0 on both (the resource files are not edited; the export's default applies). A SubstanceDef.new() with permeability set to 0.25 reads back 0.25.
props_permeability: H.make_props(): permeability[H.SAND] == 1.0, permeability[0] == 0.0; p.add("Clay", POWDER, 2.0, 0.2, 0.3, 10.0, Color.WHITE, 0.0) returns 8 and permeability[8] == 0.0; from_substances([null, water, null, d]) with d a SubstanceDef.new() whose permeability is 0.25: permeability == [0.0, 1.0, 0.0, 0.25]. Break: drop the parameter's default, or skip the copy in from_substances.
```

- [ ] **Step 2: Run the suite to see the two tests fail**

Run: `godot --headless --import --path . && godot --path . --headless -d --script tests/unit/run_unit_tests.gd`
Expected: the two new names print `[FAIL]` (or the suites report parse errors on the missing property); everything else `[PASS]`.

- [ ] **Step 3: Implement the property and the props column**

`@export var permeability: float = 1.0` in the Powder group; `var permeability := PackedFloat32Array([0.0])` in `CellProps`, appended in `add`, copied in `from_substances`.

- [ ] **Step 4: Run the suite to see it pass**

Expected: `Total` equals the previous total plus 2, `Failed: 0`, no `WARNING:` or `SCRIPT ERROR` lines.

- [ ] **Step 5: Commit**

```bash
git add src/substance/substance_def.gd src/cells/cell_props.gd tests/unit/test_substance_data.gd tests/unit/test_cell_props.gd
git commit -m "feat(cells): permeability substance property and props column"
```

---

### Task 2: `GasField` caches and bodies

**Files:**
- Create: `src/cells/gas_field.gd`
- Modify: `src/cells/cell_world.gd` (add `can_take`), `src/cells/gas_pass.gd` (add the two new constants only; nothing else changes yet)
- Test: `tests/unit/test_gas_field.gd` (create), `tests/unit/test_cell_world.gd` (append `world_can_take`)

**Interfaces:**
- Consumes: `GasPass.tau(world, cell)`, `GasPass.capacity(world, cell)`, `GasPass.density_index(world, props, cell)` (static, unchanged); `CellWorld.LIQ_MIN`, `PowderPass.POWDER_SOLID`, `CellProps.permeability`.
- Produces:
  - `GasPass.RISE_SPEED := 100.0` (cells per second), `GasPass.PORE_RATE := 2.5` (per second), added to the constants block with doc comments; the old constants stay until Task 5.
  - `CellWorld.can_take(cell: int, subs: PackedInt32Array, own: int) -> bool`: true when, for every substance in `subs`, the cell already holds a portion keyed (sub, own, solvent -1) or has a free slot left after counting the ones that need a new slot (`SLOTS - count[cell]` free slots; each missing substance takes one).
  - `GasField` (`class_name GasField extends RefCounted`):
    - `const KIND_FREE := 0`, `KIND_PILE := 1`, `KIND_CLOSED := 2`, `KIND_WALL := 3`, `KIND_SKY := 4`.
    - per cell: `kind: PackedInt32Array`, `tau: PackedFloat32Array`, `capacity: PackedFloat32Array` (C), `quantity: PackedFloat32Array` (Q), `density: PackedFloat32Array` (d), `perm: PackedFloat32Array`, `body_of: PackedInt32Array` (-1 for non-free cells), `sky_adjacent: PackedInt32Array` (1 when a free cell has a 4-neighbour of kind sky).
    - per body (CSR): `body_cells: PackedInt32Array` (every free cell, grouped by body, ascending cell order inside a body), `body_start: PackedInt32Array`, `body_size: PackedInt32Array`, `body_touches_sky: PackedInt32Array`, `body_count: int`.
    - `kinds_changed: bool`; `cell_count: int`.
    - `_init(world: CellWorld)`: sizes the arrays, `kind` filled with -1 so the first refresh of every cell counts as a kind change.
    - `static func kind_of(world: CellWorld, cell: int) -> int`: wall (mask) > sky (mask) > closed (`room <= AMOUNT_EPS` and `liquid_amount >= LIQ_MIN`) > pile (`powder_amount + body_coverage >= POWDER_SOLID`) > free.
    - `static func perm_of(world: CellWorld, props: CellProps, cell: int, k: int) -> float`: 1.0 for free and sky; 0.0 for wall and closed; for a pile the amount-weighted mean of its powder portions' `permeability` over powder plus body amount (bodies count 0): `sum(amount_s * perm_s for powder) / (powder_amount + body_coverage)`.
    - `refresh_cell(world, props, cell) -> void`: if any portion of the cell is at or below `AMOUNT_EPS`, `world.compact(cell)` first (decision 5); then kind, tau, capacity, quantity (sum of gas-owned portions), density (`GasPass.density_index`), perm; sets `kinds_changed` when the kind differs from the cached one.
    - `refresh_all(world, props) -> void`: every cell, then `rebuild_bodies(world)`.
    - `begin_tick() -> void`, `touch(cell) -> void`, `refresh_touched(world, props) -> void`: `touch` appends a cell once per tick (a per-cell stamp compared with a tick counter that `begin_tick` increments); `refresh_touched` refreshes each touched cell and clears the list; `touched: PackedInt32Array` is readable by the pass.
    - `rebuild_bodies(world) -> void`: iterative flood fill (explicit `PackedInt32Array` stack, 4-neighbours in the order right, down, left, up) over cells of kind free in ascending cell order, labelling `body_of`; `sky_adjacent` from the kinds; then a counting pass builds `body_start`/`body_size` and places every free cell in its body's segment in ascending cell order; `body_touches_sky[b]` is 1 when any member is sky-adjacent; clears `kinds_changed`.
    - `pressure(cell) -> float`: `quantity[cell] / capacity[cell]` from the cache.

- [ ] **Step 1: Write the failing tests**

Create `tests/unit/test_gas_field.gd` with these tests, and append `world_can_take` to `test_cell_world.gd`:

```
world_can_take: a cell holding air (gas) and sand (powder): can_take([AIR], OWNER_GAS) true (has it); can_take([STEAM], OWNER_GAS) true (a free slot); a cell with six body portions (OWNER_BODY_BASE + k, 0.01 each) and no gas: can_take([AIR], OWNER_GAS) false; a cell with five portions: can_take([AIR, STEAM], OWNER_GAS) false (two missing, one slot), can_take([AIR], OWNER_GAS) true. Break: ignore the owner in the lookup, or count missing substances against SLOTS instead of free slots.

gas_field_kinds: 7x1 world; (0,0) mask WALL; (1,0) mask SKY; (2,0) sand 0.875 + water LIQ_MIN; (3,0) sand 0.5; (4,0) sand 0.49; (5,0) water 0.5; (6,0) empty. refresh_all: kind == [WALL, SKY, CLOSED, PILE, FREE, FREE, FREE]; body_of == [-1, -1, -1, -1, 0, 0, 0]. Break: compare powder with > POWDER_SOLID, or class a half-liquid cell as closed.

gas_field_numbers: 2x1; (0,0) air 1.0 + steam 1.0 at 60 degrees; (1,0) sand 1.0 + air 0.1. refresh_all: tau[0] = 293/333 = 0.879880, capacity[0] = 0.879880, quantity[0] = 2, density[0] = 0.0009 * 0.879880 = 0.000791892, pressure(0) = 2.273038 (within 1e-5 each); capacity[1] = 0.05, quantity[1] = 0.1, pressure(1) = 2. Break: drop tau from capacity, or sum non-gas portions into quantity.

gas_field_perm: props with permeability[SAND] = 0.5, permeability[ASH] = 1.0; cells: free air (perm 1), sky (1), wall (0), closed (0), pile sand 0.25 + ash 0.25 (perm (0.125 + 0.25) / 0.5 = 0.75), pile sand 0.3 + body portion 0.3 (OWNER_BODY_BASE, iron) (perm 0.15 / 0.6 = 0.25), pile sand 0.5 with permeability[SAND] = 0 (perm 0). Break: weight by count instead of amount, or ignore body amount in the denominator.

gas_field_kinds_changed: 3x1 all air, refresh_all: kinds_changed false (rebuild cleared it), body_count 1. Change (1,0)'s air to 2.0 and refresh_cell: kinds_changed false. Add sand 1.0 to (1,0) and refresh_cell: kinds_changed true; rebuild_bodies: false again, body_count 2, body_of == [0, -1, 1]. Break: set kinds_changed on every refresh, or never.

gas_field_bodies: 5x3 world of air; wall column at x = 2 (all three rows): two bodies of 6 cells, body_of 0 on the left and 1 on the right, body_start [0, 6], body_size [6, 6], body_cells ascending within each segment. Then open the wall at (2,1): one body of 13 cells. Then make (2,1) a pile (sand 1.0) instead: two bodies again and body_of[(2,1)] == -1. Then make (2,1) closed (sand 0.875 + water LIQ_MIN): two bodies. Break: use 8-connectivity, or count pile cells as members.

gas_field_touches_sky: 1x16 column, (0,0) mask SKY, the rest air; refresh_all: body_count 1, body_touches_sky[0] == 1, sky_adjacent[1] == 1, sky_adjacent[2] == 0. With (0,0) mask OPEN instead: touches_sky 0 and the sky cell is a member (size 16). A sky cell is never a member (size 15 in the first case). Break: make the sky cell a member, or test adjacency against the mask of the cell itself.

gas_field_touch_refresh: 2x1 air; refresh_all; begin_tick; set (1,0)'s air to 3.0 directly; touch(1), touch(1), touch(0): touched == [1, 0] (no duplicate); quantity[1] still 1.0; refresh_touched: quantity[1] == 3.0, touched empty; begin_tick, touch(1): touched == [1] (a new tick accepts the cell again). Break: append without the stamp, or forget to clear.

gas_field_compacts_dust: 1x1 cell with steam 1e-8 and air 1.0; refresh_cell: count == 1 (the dust is gone), quantity 1.0. Break: skip the compact.
```

- [ ] **Step 2: Run the suite to see the new suite fail**

Expected: `test_gas_field.gd` reports no Array (`GasField` is not a class yet) or the tests `[FAIL]`; `world_can_take` `[FAIL]`.

- [ ] **Step 3: Implement `CellWorld.can_take`, the two constants and `GasField`**

Signatures as in the Interfaces block. `refresh_cell` makes one pass over the slots collecting powder amount, body coverage, liquid amount, gas quantity, gas mass sum and the permeability numerator, then derives the rest; it may call `GasPass.density_index` instead of recomputing the mass sum. `rebuild_bodies` resizes the per-body arrays to the number of bodies found.

- [ ] **Step 4: Run the suite to see it pass**

Expected: the eight new names `[PASS]`, `Failed: 0`, no warnings.

- [ ] **Step 5: Commit**

```bash
git add src/cells/gas_field.gd src/cells/gas_field.gd.uid src/cells/cell_world.gd src/cells/gas_pass.gd tests/unit/test_gas_field.gd tests/unit/test_gas_field.gd.uid tests/unit/test_cell_world.gd
git commit -m "feat(cells): GasField per-cell gas caches, kinds, permeability and body labels"
```

---

### Task 3: `GasLedger` and `GasPooling`

**Files:**
- Create: `src/cells/gas_ledger.gd`, `src/cells/gas_pooling.gd`
- Test: `tests/unit/test_gas_pooling.gd` (create)

**Interfaces:**
- Consumes: `GasField` (Task 2: `body_*`, `sky_adjacent`, `quantity`, `capacity`, `touch`), `CellWorld.can_take`, `CellWorld.add_with_energy`, `GasPass.PRESSURE_EPS`, `GasPass.MOVE_EPS`, `CellWorld.T_AMBIENT`, `CellProps.air_id`.
- Produces:
  - `GasLedger` (`extends RefCounted`): `left: Dictionary` and `entered: Dictionary` (substance id to amount), `energy_left: float`, `energy_entered: float`; `clear()`; `add_left(sub: int, q: float, e: float)`; `add_entered(sub: int, q: float, e: float)`; `net(sub: int) -> float` (left minus entered); `energy_net() -> float`.
  - `GasPooling` (`extends RefCounted`): `run(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, ledger: GasLedger) -> void`. Pools every body that holds at least one cell of an active chunk (`sleep.is_active`), each body independently, in body order. Marks (`sleep.mark_cell`) and touches (`field.touch`) every cell it changes, compacts every cell it removed from, counts an ineligible deficit cell in `world.overflow_count`. Never iterates a Dictionary.

The body algorithm (design 4.2 with decisions 2 and 3), per body `b` over its segment in `field.body_cells`:

1. `P = sum Q_i / sum C_i` over the segment, or `P = 1` when `body_touches_sky[b]`. Per cell `delta_i = Q_i - P * C_i`.
2. Surplus cells: `delta_i > PRESSURE_EPS * C_i`. Their union of gas substances is the pool's substance set (a sky body adds `air_id` to that set). Deficit cells: `-delta_i > MOVE_EPS * C_i` and `world.can_take(cell, pool_subs, OWNER_GAS)`; an ineligible deficit cell counts one overflow and is skipped. `S = sum of surplus deltas`, `D = sum of eligible deficits`. Marking rule for every cell the body algorithm changes: `sleep.mark_cell` only when the quantity it gave or received exceeds `PRESSURE_EPS * C_i` (surplus cells always qualify); every changed cell is touched regardless.
3. Sealed body: if `S == 0` or `D == 0`, nothing happens (no removal, no mark). Sky body: continue whenever `S > 0` or `D > 0`.
4. Removal: each surplus cell gives `delta_i / Q_i` of every gas portion (a share at or below `MOVE_EPS` of its portion stays), into the pool per substance with energy `share * density * heat_capacity * T_i`. `S_moved` is what actually left. Pool temperature `T_pool = pool_energy / sum(pool_s * density_s * heat_capacity_s)`.
5. Distribution, deficit cells in ascending cell order: sealed body gives cell i `deficit_i * S_moved / D` in the pool's composition (per substance capped at what the pool still holds), and the last deficit cell takes everything left in the pool; sky body gives `min(deficit_i, pool_left)` in the pool's composition, then any remaining deficit as `air_id` at `T_AMBIENT` through `add_with_energy`, recorded with `ledger.add_entered(air_id, q, q * density_air * heat_capacity_air * T_AMBIENT)` (skipped when `air_id` is 0).
6. Sky body leftover `L = pool_left > 0`: over the body's sky-adjacent cells (`sky_adjacent[cell] == 1`, ascending), with `C_exit = sum of their capacities`: cell e gives `L * C_e / C_exit` of its own mix proportionally to the sky (`ledger.add_left` per substance with energy at `T_e`), then receives the same quantity of the pool mix at `T_pool` (the last exit cell takes the pool's remainder; a cell that cannot take the pool substances counts an overflow and the next one takes its share; whatever no exit cell can take is recorded as left with the pool's energy). Every exit cell handled is touched, and marked by the same rule (its share against `PRESSURE_EPS * C_e`).

- [ ] **Step 1: Write the failing tests**

Create `tests/unit/test_gas_pooling.gd`. Each test builds a world, `var field := GasField.new(w); field.refresh_all(w, p)`, a `ChunkSleep` (`H.all_active(w)` unless stated), a `GasLedger`, and calls `GasPooling.new().run(w, p, field, sleep, ledger)`; a second run refreshes the field first (`field.refresh_all`), mirroring the snapshot the pass will do.

```
pooling_levels_two_cells: 2x1 sealed, air 2.0 | nothing. One run: 1.0 / 1.0 (within 1e-6), total 2, changed[0] == 1. begin_tick, refresh_all, run again: changed[0] == 0. Break: skip the deficit side, or mark unchanged cells.

pooling_hot_cell_holds_less: 2x1 sealed; A air 1.4 at 20 (C 1); B sand 0.2 at 313 degrees (room 0.8, tau 0.5, C 0.4, thermal mass 0.1 so the gas cannot cool it). P = 1.4 / 1.4 = 1: A 1.0, B 0.4 (within 1e-5); B's temperature 312.6629 (within 0.01); field.refresh_all then field.pressure(B) = 0.999425, within PRESSURE_EPS of 1. Break: use room instead of capacity for the target.

pooling_composition_and_pool_temperature: 2x1 sealed; A air 1.0 + steam 1.0 at 60 (C = 293/333 = 0.879880); B empty at 20 (C 1). P = 2 / 1.879880 = 1.063898, A's target 0.936102: A air 0.468051 + steam 0.468051, B air 0.531949 + steam 0.531949 (within 1e-5), B at 60 (within 0.01), A at 60, energy conserved (within 1e-6 of e0). Second run after refresh_all (both cells now at 60, C 0.879880 each, P = 2 / 1.759760): A and B quantity 1.0 each (within 1e-5). Break: take the surplus from the first gas slot only, or deliver at the cell's own temperature.

pooling_sealed_conserves: 4x4 sealed; air 2.0 at (0,0); steam 0.5 at 80 degrees at (3,3); air 1.0 in the other 14 cells. Five runs (refresh_all before each): air total 16.0 and steam 0.5 within 1e-6, energy within 1e-6 of e0, no amount negative; after the first run every cell's field.pressure is within PRESSURE_EPS of P_body. Break: create quantity in the last-cell remainder rule.

pooling_sky_surplus_exits_through_top: 1x4 column; (0,0) mask SKY with air 1.0; (0,1), (0,2), (0,3) air 1.0; steam 1.0 added at (0,3) (pressure 2). One run: (0,3) air 0.5 + steam 0.5; (0,2) air 1.0 untouched; (0,1) air 0.5 + steam 0.5 (its own air left, the pool mix arrived); ledger.left[AIR] == 1.0 and energy_left == 1 * 0.0012 * 0.24 * 20 = 0.00576 (within 1e-9), ledger.entered empty; steam total 1.0. Break: discard the pool (steam total 0.5), or skip the removal from the exit cell ((0,1) at quantity 2).

pooling_sky_deficit_draws_ambient: 1x3; (0,0) SKY air 1.0; (0,1) air 1.0; (0,2) air 0.4. One run: (0,2) air 1.0 at 20, ledger.entered[AIR] == 0.6, energy_entered == 0.6 * 0.0012 * 0.24 * 20 = 0.003456 (within 1e-9), ledger.left empty. With (0,2) empty instead: it gains an air portion of 1.0 at 20 (count 1). Break: fill deficits from the pool only.

pooling_sky_pinned_through_sleeping_cells: 1x16 column; (0,0) SKY; air 1.0 in rows 1..15; air 2.0 at (0,15). ChunkSleep with active[0] = 0 (rows 0-7) and active[1] = 1 (rows 8-15). One run: (0,15) air 1.0; ledger.left[AIR] == 1.0; rows 2..14 unchanged at 1.0; changed[1] == 1 (the exit cell (0,1) swapped a full unit, so changed[0] == 1 as well). Break: pool only cells of active chunks (the body would read P from the active half: 9 / 8, and (0,15) would end at 1.125).

pooling_inactive_body_untouched: 16x1 (two chunks); wall at (8,0); air 2.0 at (0,0) and nothing in (1..7,0); air 2.0 at (9,0) and nothing in (10..15,0); active[0] = 1, active[1] = 0. One run: cells 0..7 at 0.25 each; (9,0) still 2.0 and (10..15,0) empty. Break: flag every body.

pooling_floor_and_marks: 2x1 sealed air 1.0 | 1.004: unchanged, changed[0] == 0. 2x1 sealed air 1.0 | 1.012: 1.006 / 1.006 (within 1e-6), changed[0] == 1. 16x1 sealed (two chunks): (0,0) air 1.02, the other 15 cells 1.0 (P = 16.02 / 16 = 1.00125: surplus 0.01875 above the floor, every deficit 0.00125 above MOVE_EPS but below the mark threshold): every cell ends at 1.00125 (within 1e-6), air total 16.02, changed[0] == 1 and changed[1] == 0. Break: use MOVE_EPS as the surplus floor (the 1.004 case moves), use PRESSURE_EPS as the deficit floor (the 16x1 surplus stays put), or mark every changed cell (changed[1] == 1).

pooling_full_cell_overflow: 3x1 sealed; A air 3.0; B six body portions (OWNER_BODY_BASE + k, iron, 0.01 each: room 0.94, no gas); C empty. P = 3 / 2.94 = 1.020408; B's deficit 0.959184 is ineligible. One run: world.overflow_count == 1, B count 6 and gas 0, A air 1.020408, C air 1.979592 (within 1e-5: C takes all of S since D counts only C), air total 3.0 within 1e-6. Break: add to B anyway (the amount vanishes: total 2.04), or stop at the first ineligible cell.
```

- [ ] **Step 2: Run the suite to see the new suite fail**

Expected: `test_gas_pooling.gd` reports no Array or its tests `[FAIL]`; all other suites `[PASS]`.

- [ ] **Step 3: Implement `GasLedger` and `GasPooling`**

Signatures and the body algorithm as above. Scratch arrays (`delta` per cell, surplus/deficit cell lists, pool substance and amount arrays) are members reused across runs; a per-cell `delta` array is sized to `cell_count` once.

- [ ] **Step 4: Run the suite to see it pass**

Expected: the ten new names `[PASS]`, `Failed: 0`, no warnings.

- [ ] **Step 5: Commit**

```bash
git add src/cells/gas_ledger.gd src/cells/gas_ledger.gd.uid src/cells/gas_pooling.gd src/cells/gas_pooling.gd.uid tests/unit/test_gas_pooling.gd tests/unit/test_gas_pooling.gd.uid
git commit -m "feat(cells): GasPooling levels bodies of free air; GasLedger counts the sky"
```

---

### Task 4: `GasAdvection` whole-cell buoyant steps

**Files:**
- Create: `src/cells/gas_advection.gd`
- Test: `tests/unit/test_gas_advection.gd` (create)

**Interfaces:**
- Consumes: `GasField` (`kind`, `tau`, `density`, `quantity`, `perm`, `refresh_cell`), `GasPass.RISE_SPEED`, `GasPass.MOVE_EPS`, `CellWorld.can_take`, `CellWorld.add_with_energy`, `ChunkSleep.is_active`, `mark_cell`.
- Produces: `GasAdvection` (`extends RefCounted`): `carry: Dictionary` (key `cell * 1024 + substance`, value the fraction of the next step already covered); `run(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, dt: float) -> void`.

`run`: rows top-down, x ascending; a cell is visited when its chunk is active and its kind is free or pile; only the gas slots the cell holds when its processing begins are walked (`count` read once); after the slot loop the cell and every cell the walk exchanged with are compacted (a list the walk appends to).

The walk `_rise(world, props, field, sleep, cell, slot, budget_full)` for substance `s` with reference density `rho`, mirroring `PowderPass._process_cell`: `carry` taken from and erased at the origin key; `budget = RISE_SPEED * dt`; loop: target `u = cur - width` (none on row 0); stop when `u` is wall or closed; `f = clamp((d_u - rho * tau_cur) / d_u, 0, 1)` with `d_u = field.density[u]` (0 when `d_u <= AMOUNT_EPS`); stop when `f <= 0`; `cost = 1 / f`; `budget += carry * cost; carry = 0`; if `budget < cost`: `left = budget / cost`, stop; `budget -= cost`; `q = ` the parcel's live amount, `q_step = min(q, field.quantity[u]) * min(field.perm[cur], field.perm[u])`; stop when `q_step <= MOVE_EPS * q`; `_exchange(...)` or stop when it refuses; `field.refresh_cell` both cells, mark both; if `u` is sky, stop (the parcel left the world); `cur = u`, `slot = world.find_portion(u, s, OWNER_GAS)`. A stop for any reason but budget zeroes the carry; a stop for budget stores `left` at `cur * 1024 + s` (the parcel's current cell, overwriting whatever that key held). The remainder of a split parcel stays in its cell with no carry.

`_exchange(world, props, cur, u, slot, q_step) -> bool`: refuses (returns false, touching nothing) unless `world.can_take(u, [s], OWNER_GAS)` and `world.can_take(cur, gas substances of u, OWNER_GAS)`; else records `t_cur`, `t_u`, `frac = q_step / world.gas_quantity(u)`; removes `amount * frac` from every gas portion of `u` (remembering the shares), removes `q_step` from the parcel's slot, adds each share into `cur` at `t_u` and the parcel into `u` at `t_cur` through `add_with_energy`. Removing mass at a cell's own temperature leaves its temperature unchanged, so the two `add_with_energy` calls carry exactly the parcel's and the mix's energies.

- [ ] **Step 1: Write the failing tests**

Create `tests/unit/test_gas_advection.gd`. Each test: world, `field.refresh_all`, `H.all_active(w)` unless stated, `var adv := GasAdvection.new(); adv.run(w, p, field, sleep, DT)`; repeated runs refresh nothing further (advection refreshes what it changes). Add `H.gas_of(world, x, y, sub)` (quantity of one gas substance in a cell, 0 when absent) to `cell_test_helpers.gd` (the `_gas_of` of `test_gas_pass.gd` moves there; that suite's local copy may stay until Task 5).

```
advection_steam_crosses_fifty_cells: 1x72, air 1.0 everywhere, steam 1.0 added at (0,71). Lift (0.0012 - 0.0006) / 0.0012 = 0.5, 50 cells/s, five whole-cell steps per tick. After 10 runs: steam 1.0 at (0,21), no steam elsewhere, every cell's quantity 1.0 (within 1e-6), adv.carry empty. After 15 runs: steam at (0,0), carry empty (it stopped for want of a target). Break: a second (mirror) sweep, or a revisit of a risen parcel (the steam lands higher than row 21 after 10 runs).

advection_sweeps_top_down: 1x12, air 1.0, steam 1.0 at (0,10) and (0,11). One run: steam at (0,5) and (0,6), none at 10 or 11. Break: sweep bottom-up (the lower parcel sees steam above it, lift 0, and stays at row 11).

advection_exchange_keeps_pressure_and_energy: 1x3, air 1.0 at 20 in rows 0 and 1, steam 1.0 at 80 degrees at (0,2). One run: steam 1.0 at (0,0) at 80, air 1.0 at 20 in rows 1 and 2; field pressures (0,0) 1.204778, (0,1) 1.0, (0,2) 1.0 (within 1e-5: the parcel carries its pressure, no imbalance is created); energy e0 = 0.03552 conserved within 1e-9. Break: move the parcel without the mix (row 2 ends empty, row 0 at quantity 2).

advection_hot_air_convects: 1x2, air 1.0 in both, lower at 100. f = (0.0012 - 0.0012 * 293/373) / 0.0012 = 0.214477, cost 4.6625, two steps in the budget: one exchange, then no target. Upper 100 degrees, lower 20, quantities 1.0, carry empty, both cells marked. A 1x2 of air at equal temperature marks nothing and moves nothing. Break: compare rho against d_u without tau.

advection_stops_at_wall_closed_and_sealed_pile: three 1x3 columns with air 1.0 at (0,1) and steam 1.0 at (0,2): (a) (0,0) mask WALL; (b) (0,0) sand 0.875 + water LIQ_MIN (closed); (c) (0,0) sand 1.0 + air 0.05 with p.permeability[H.SAND] = 0.0. After one run each: steam 1.0 at (0,1), air 1.0 at (0,2), no steam at (0,0), carry empty. Break: let the parcel enter a closed cell, or drop perm from q_step.

advection_splits_at_a_cell_with_less_gas: 1x2, steam 1.0 at 20 at (0,1); air 0.785523 (= 293/373, pressure 1) at 100 degrees at (0,0). d_u = 0.000942627, f = 0.363481, cost 2.7512 (three steps in the budget), q_step = min(1.0, 0.785523) = 0.785523. One run: (0,0) steam 0.785523 at 20 (within 1e-5, 0.01); (0,1) steam 0.214477 + air 0.785523 at 82.2852 (within 1e-5, 0.01); energy e0 = 0.0286231 conserved within 1e-9; carry empty (the parcel stopped for want of a target, the remainder carries nothing). Break: cap the step at spare room (nothing moves at pressure 1), or deposit the mix at the parcel's temperature.

advection_pile_pore_per_step: 1x5; (0,0) air 1.0; (0,1), (0,2), (0,3) sand 1.0 + air 0.05 each (capacity 0.05, pressure 1); (0,4) steam 1.0. One run: (0,0) air 0.95 + steam 0.05, the pile cells air 0.05 each and no steam, (0,4) steam 0.95 + air 0.05 (within 1e-6), steam total 1.0. After 10 runs: (0,0) steam 0.5, (0,4) steam 0.5 + air 0.5 (within 1e-5). With p.permeability[H.SAND] = 0.5 the first run moves 0.025. Break: use spare room (a pore at pressure 1 has none), or forget to continue the parcel after the split (steam stops in (0,3)).

advection_carry_accumulates: custom props `CellProps.new()` with add("Heavy", GAS, 1.0, 0.5, 0.02) id 1 and add("Light", GAS, 0.875, 0.5, 0.02) id 2 (both exact in float32); 1x6, heavy 1.0 in rows 0..4, light 1.0 at (0,5). f = 0.125, cost 8, budget 10: steps per run 1, 1, 1, 2 (the design's 1.5 cells per tick is not exact in float32 density arithmetic; 1.25 is, and shows the same accumulation). The light gas's row after runs 1..4: 4, 3, 2, 0; carry at key (cell of the parcel) * 1024 + 2 after runs 1..3: 0.25, 0.5, 0.75 (within 1e-9) and no entry at the origin key; after run 4 the dictionary is empty. Break: keep the carry at the origin cell, or drop it.

advection_heavy_gas_sinks: H.make_props() plus add("Fume", GAS, 0.0024, 0.5, 0.02) id 8. 1x2: fume 1.0 at (0,0) over air 1.0 at (0,1): one run: air at (0,0), fume at (0,1) (the air rose at lift 0.5 and the fume came down). Fume 1.0 at (0,0) over an empty (0,1): nothing moves. Break: drop the lift for a lighter gas under a heavier one.

advection_enters_sky_and_stops: 1x3; (0,0) mask SKY with air 1.0; air 1.0 at (0,1); steam 1.0 at (0,2). One run: steam 1.0 in (0,0), air 1.0 in rows 1 and 2, carry empty. Break: treat sky as a wall (steam stops at (0,1)).

advection_crosses_into_sleeping_chunk: 1x16 air 1.0, steam 1.0 at (0,9); ChunkSleep with active[0] = 0 (rows 0-7), active[1] = 1. One run: steam at (0,4), changed[0] == 1 and changed[1] == 1. Break: refuse targets whose chunk sleeps.

advection_refused_by_full_cell: (a) 1x2: (0,0) air 1.0 plus five body portions (OWNER_BODY_BASE + k, iron, 0.01); (0,1) steam 1.0: the parcel's substance has no slot above: nothing moves, amounts unchanged, carry empty, nothing marked. (b) (0,0) air 1.0; (0,1) steam 1.0 plus five body portions: the mix cannot enter below: nothing moves. Break: skip the check (case b removes air from (0,0) and fails to add it: air total 0).
```

- [ ] **Step 2: Run the suite to see the new suite fail**

Expected: `test_gas_advection.gd` reports no Array or `[FAIL]`s; everything else passes (the two helpers are additions).

- [ ] **Step 3: Implement `GasAdvection`**

As specified in the Interfaces block. The walk keeps the parcel's slot by `find_portion` after each exchange; `_exchange` reads `u`'s gas portions into two local packed arrays before touching anything.

- [ ] **Step 4: Run the suite to see it pass**

Expected: the twelve new names `[PASS]`, `Failed: 0`, no warnings.

- [ ] **Step 5: Commit**

```bash
git add src/cells/gas_advection.gd src/cells/gas_advection.gd.uid tests/unit/test_gas_advection.gd tests/unit/test_gas_advection.gd.uid tests/unit/cell_test_helpers.gd
git commit -m "feat(cells): GasAdvection whole-cell buoyant steps with carry"
```

---

### Task 5: `GasPass` rewrite: order, links, diffusion, trap, sky reset

**Files:**
- Rewrite: `src/cells/gas_pass.gd`
- Modify: `tests/unit/test_gas_pass.gd` (replace the removed-behaviour tests, keep the rest), `tests/unit/test_cell_tick.gd` (the two sealed scenes only: `_sealed_mixed_scene` and `_sealed_air_world` set every former sky cell's mask to `MASK_OPEN` before emptying `sky_cells`; `_sealed_air_world` has none)

**Interfaces:**
- Consumes: `GasField`, `GasLedger`, `GasPooling`, `GasAdvection` (Tasks 2 to 4); `CellWorld.can_take`; `ChunkSleep.active`, `changed`, `chunk_of`, `chunks_x`, `chunk_count`; `Vessel.sky_cells`.
- Produces (`GasPass extends RefCounted`):
  - constants `R_MIN` 0.05, `T_ZERO` 273.0, `DIFF_RATE` 0.2, `PORE_RATE` 2.5, `RISE_SPEED` 100.0, `EQUALISE_FRACTION` 0.25, `PRESSURE_EPS` 0.005, `MOVE_EPS` 1e-5, each with its doc comment; `PRESSURE_RATE`, `BUOY_RATE`, `CAP`, `SKY_RATE` and the `flip` member removed.
  - statics `tau`, `capacity`, `pressure`, `density_index` unchanged (the inspector and the tests call them).
  - members `field: GasField` (null until the first run), `advection := GasAdvection.new()`, `pooling := GasPooling.new()`, `ledger := GasLedger.new()`.
  - `run(world, props, sky_cells: PackedInt32Array, sleep: ChunkSleep, dt: float) -> void`, unchanged signature; `CellTick` needs no change.

`run`, in order:
1. `ledger.clear()`. If `field` is null or sized for another world, create it and `refresh_all`. If `sleep.active_count() == 0`, return.
2. Snapshot: `field.begin_tick()`; for every chunk with `sleep.active[c] == 1 or sleep.changed[c] == 1` (changed catches this tick's heat and powder marks; active catches everything marked last tick, including the sandbox's paint), `field.refresh_cell` on each of its cells. If `field.kinds_changed`, `field.rebuild_bodies(world)`.
3. Pile links (design 4.3), a flux list then an apply: for every cell `c` of an active chunk whose kind is free or pile, and each in-bounds 4-neighbour `n` (right, down, left, up) whose kind is free or pile: emit the pair when `c` is a pile and (`n` is free, or `n` is a pile and (`n` is right or down of `c`, or `n`'s chunk is not active)); or when `c` is free, `n` is a pile and `n`'s chunk is not active. Free-free pairs never. Each pair once. Per pair from the snapshot: `perm_pair = min(perm[a], perm[b])`, skip at 0; `dp = P_a - P_b`, skip when `|dp| < PRESSURE_EPS`; `q_eq = dp / (1 / C_a + 1 / C_b)`; `q = min(perm_pair * PORE_RATE * dt, EQUALISE_FRACTION) * q_eq`; list (high, low, |q|). Apply: `_move_fraction(world, props, sleep, src, dst, q / field.quantity[src])` (the plan-1 function: every gas portion of `src` by that fraction, shares at or below `MOVE_EPS` of the portion skipped, energy carried, both cells marked when something moved, both compacted); touch both. Then `field.refresh_touched`.
4. `advection.run(world, props, field, sleep, dt)`.
5. Diffusion (design 4.4, unchanged formula, flux list): pairs from active cells as the plan-1 loop generated them (right and down from an active cell, left and up when that neighbour's chunk is not active), both kinds in {free, pile, sky}; `perm_pair = min(perm[a], perm[b])`, skip at 0; a pair whose two cells each hold a single gas portion of the same substance is skipped before any quantity is read; else `qa`, `qb` live, skip when either is at or below `AMOUNT_EPS`; per substance of the union `d = DIFF_RATE * (x_a - x_b) * dt * min(qa, qb) * perm_pair`, list (a, b, s, d) when `d > MOVE_EPS * qa_s`, (b, a, s, -d) when `d < -MOVE_EPS * qb_s`. Apply: `_move_substance(world, props, src, dst, sub, q)` (plan-1 function, returns what moved), mark both when it moved, compact both, touch both.
6. Trap: for every active cell of kind closed, `_trap` as in plan 1 (one `KIND_GAS` request per substance, quantity removed, mark). Touch.
7. `field.refresh_touched`; `pooling.run(world, props, field, sleep, ledger)`.
8. Sky reset `_reset_sky(world, props, sky_cells, sleep)`: for each listed cell, before rewriting it: every gas portion's amount minus (1.0 for `air_id`, else 0) is the net that leaves (positive into `ledger.left`, negative into `ledger.entered`, a missing air portion counts 1.0 entered); the energy net is `thermal_mass_raw * T` before minus `1 * density_air * heat_capacity_air * T_AMBIENT` after (positive left, negative entered). Then the gas portions are set to exactly air 1.0 (other gases zeroed, compact), `temperature = T_AMBIENT`; the cell is marked when the summed absolute net exceeds `MOVE_EPS` or the temperature changed by more than `MOVE_EPS`. With `air_id` 0 the cell is emptied of gas. Touch.
9. `field.refresh_touched`.

- [ ] **Step 1: Replace the removed-behaviour tests in `test_gas_pass.gd`**

Remove `_test_pressure_flattens_and_conserves`, `_test_sky_relaxes`, `_test_pressure_flux_and_cap`, `_test_pressure_carries_composition_and_energy`, `_test_buoyancy_rate`, `_test_sky_rate_clamps`, `_test_cross_sleeping_pair`, `_test_buoyancy_cap`, `_test_diffusion_cap_and_min_q`, `_test_pressure_floor` and their `run_tests` entries. Keep `gas_pressure_definition`, `gas_light_rises`, `gas_convection`, `gas_diffusion`, `gas_walls_block`, `gas_trapped`, `gas_dust_compacted`, `gas_sleeps`, `gas_trapped_mixture`, `gas_trace_diffuses`, `gas_density_index`, `gas_r_min`, `gas_diffusion_rate`, `gas_closed_cell_takes_nothing` (same numbers: the link formula is the plan-1 pair formula; update its comment: the sand 0.9 + water 0.1 cell is a pile), `gas_trace_loss_bounded`, `gas_full_cell_beside_air_settles` (same numbers; its break lines now name the link flux and `PRESSURE_EPS` check), `gas_marking` (unchanged: the puff's surplus spreads 1 / 256 per cell, under the mark threshold, so chunk 3 stays unmarked and a further tick marks nothing). Add, with `NO_SKY` unless a sky cell is named:

```
gas_pooling_levels_in_one_tick: 4x4, air 2.0 at (0,0), one tick: every cell 0.125 (within 1e-6), air total 2, every pair of neighbours within PRESSURE_EPS; begin_tick then a second tick marks no chunk. Break: run pooling before the transports (the second tick still levels something), or skip pooling.

gas_link_rates: 2x1; (0,0) sand 1.0 + air 0.1 (capacity 0.05, pressure 2); (1,0) air 1.0. q_eq = 1 / 21 = 0.047619. permeability 1: 0.088095 / 1.011905; 0.5: 0.094048 / 1.005952; 0: 0.1 / 1.0 (within 1e-6 each; the free cell is a body of one, so pooling leaves it). PORE_RATE 2.5, EQUALISE_FRACTION 0.25. Break: drop perm from the rate, or the min against EQUALISE_FRACTION (at dt 1 the rate term 2.5 would exceed it: assert dt 1.0 also gives 0.088095).

gas_link_carries_composition_and_energy: 2x1; (0,0) sand 1.0 + air 0.05 + steam 0.05 at 60 (capacity 0.05 * 293/333 = 0.043994, pressure 2.273038); (1,0) air 0.5 + steam 0.5 at 20 (equal mole fractions, so diffusion moves nothing). q_eq = 1.273038 / (1 / 0.043994 + 1) = 0.053646, a quarter 0.013411, a fraction 0.134115 of each pile portion: pile air 0.043294 + steam 0.043294 at 60; free air 0.506706 + steam 0.506706 at 20.5294 (within 1e-5, 0.01); energy conserved within 1e-6 of e0. Break: move from the first slot only, or carry no energy.

gas_link_floor: 2x1 pile sand 1.0 + air 0.0502 (pressure 1.004) beside air 1.0: unchanged, chunk unmarked. Air 0.0503 (pressure 1.006): pile 0.0502286, free 1.0000714 (within 1e-7), marked. PRESSURE_EPS 0.005. Break: drop the check.

gas_link_cross_sleeping_pair: 16x1 (two chunks); (7,0) sand 1.0 + air 0.1; (8,0) air 1.0; wall at (6,0); sleep begun twice then active set per case. Left active only, right only, both: 0.088095 / 1.011905 (once, never 0.085119 / 1.014881 from a second exchange); neither: 0.1 / 1.0. Break: emit the pair from both sides, or never from the free side.

gas_sealed_pile_holds_pressure: 3x1 all sand 1.0 (pile), air 0.05 / 0.2 / 0.05 (pressures 1 / 4 / 1), permeability[SAND] = 0: ten ticks change nothing and mark nothing. With permeability 1 the middle cell loses a quarter of each pair's q_eq in the first tick: q_eq = 3 / 40 = 0.075 each side, 0.01875 each: 0.06875 / 0.1625 / 0.06875 (within 1e-6). Break: skip pile-pile pairs.

gas_sealed_pile_blocks_all_three_transports: 1x3; (0,0) air 1.0; (0,1) sand 1.0 + air 0.05, permeability 0; (0,2) steam 1.0 + air 1.0 (pressure 2). Twenty ticks: (0,0) still air 1.0 with no steam, (0,1) air 0.05 with no steam, (0,2) unchanged. Break: gate only the link.

gas_steam_emerges_through_pile: 1x8; (0,0) SKY air 1.0; (0,1), (0,2), (0,3) air 1.0; (0,4), (0,5), (0,6) sand 1.0 + air 0.05; (0,7) steam 1.0 + air 1.0 (pressure 2, under the pile, a body of one). Tick 1: the steam parcel splits at the first pore, 0.05 climbs five steps to (0,2), and the link (0,7)-(0,6) moves a quarter of q_eq = 1 / 21 of the (0,7) mix into the pile. Assert after tick 1: steam at (0,2) within [0.04, 0.06] (diffusion takes 1e-3 to each neighbour), no steam in (0,4..6) above 0.02, (0,7) pressure below 2; over 30 ticks (summing ledger.left[STEAM] per tick): at least 0.8 of the steam has left through the sky, the pile cells hold under 0.1 steam each, and (0,7)'s pressure keeps falling. Break: cap the advection step at spare room (no steam emerges), or gate advection by perm only (set permeability 0: nothing emerges and the link moves nothing).

gas_sky_reset_and_ledger: 1x1 cell listed as sky (mask SKY) holding steam 1.0 at 100: after one tick air 1.0 at 20, no steam, count 1, ledger.left[STEAM] == 1.0, ledger.entered[AIR] == 1.0, energy_left == 0.03, energy_entered == 0.00576 (within 1e-9), chunk marked. A sky cell already at air 1.0 and 20: ledger empty, chunk unmarked. Break: record the full content as left and the full air as entered on a quiet cell (ledger non-empty), or forget the temperature.

gas_sky_takes_parcel: 1x3; (0,0) mask SKY listed as sky, air 1.0; (0,1) air 1.0; (0,2) steam 1.0 + air 1.0 at 20. One tick: the steam advects into the sky cell (two steps, stops there) and the sky's air comes down, the reset returns it: no steam in the world, ledger.left[STEAM] == 1.0 (within 1e-6), ledger.entered[AIR] == 1.0 (the sky cell had no air left), (0,2) at pressure 1 after pooling with ledger.left[AIR] == 1.0 (its surplus air left through (0,1), the exit cell), no index error. Break: refuse sky as an advection target.

gas_bodies_rebuilt_on_kind_change: 3x1 air 1.0, one tick: field.body_count == 1; add sand 1.0 to (1,0) (its air removed first) and mark it, tick: body_count == 2; tick again with only gas moving: body_of identical to the previous tick's copy. Break: rebuild every tick (the arrays are still equal, so also assert kinds_changed is false after the third tick and true after the second's snapshot by checking body labels differ between ticks 1 and 2).

gas_diffusion_min_q (replaces gas_diffusion_cap_and_min_q): 2x1; (0,0) air 1.0; (1,0) sand 0.5 + steam 0.5 (a pile at pressure 1, perm 1, same temperature): D_air = 0.2 * 1 * 0.1 * min(1, 0.5) = 0.01: air 0.99 + steam 0.01 left, steam 0.49 + air 0.01 right (within 1e-5), quantities 1.0 and 0.5 unchanged. Break: use max(Q).

gas_no_cap_at_tick_dt: 2x1 air 1.0 | steam 1.0 at dt TICK_DT: 0.02 each way (as gas_diffusion_rate); the removed CAP constant is absent (`GasPass.new().get_script().get_script_constant_map().has("CAP")` is false, likewise for PRESSURE_RATE, BUOY_RATE and SKY_RATE). Break: leave a removed constant in place.
```

- [ ] **Step 2: Run the suite to see the new tests fail against the old pass**

Expected: the new names `[FAIL]` (several with the old pass's numbers in the message); the kept tests still `[PASS]`.

- [ ] **Step 3: Rewrite `gas_pass.gd`**

As in the Interfaces block. Keep `_move_fraction`, `_move_substance`, `_collect_gas_substances`, `_gas_of`, `_trap` from plan 1 (drop the `CAP` clamps). The flux lists are four member packed arrays (`_src`, `_dst`, `_sub`, `_qty`) cleared per step.

- [ ] **Step 4: Open the former sky cells in the tick tests' sealed scenes**

In `_sealed_mixed_scene`: before `v.sky_cells = PackedInt32Array()`, loop `for cell in v.sky_cells: w.mask[cell] = CellWorld.MASK_OPEN`. `_sealed_air_world` builds its own mask with no sky cells: no change. Update the two tests' comments: the sealed world now has one body with no sky, pooled to its mean.

- [ ] **Step 5: Run the whole suite**

Expected: `Failed: 0`; `Total` = previous total minus 10 removed plus 13 added; no warnings. The kept tests `gas_light_rises`, `gas_trace_loss_bounded`, `tick_conserves_matter_and_energy` and `tick_settled_pile_sleeps` pass with their existing bounds; if one fails, report its measured numbers and the cause before touching its bound (a bound change is a plan deviation, not a tuning).

- [ ] **Step 6: Headless sandbox check**

Run: `godot --headless -d --quit-after 60 --path . src/cells/cells_sandbox.tscn 2>&1 | grep -E "SCRIPT ERROR|WARNING|ERROR" ; echo "exit $?"`
Expected: no matching lines (`exit 1` from grep).

- [ ] **Step 7: Commit**

```bash
git add src/cells/gas_pass.gd tests/unit/test_gas_pass.gd tests/unit/test_cell_tick.gd
git commit -m "feat(cells): gas pass pools bodies, throttles piles, advects whole cells; sky ledger"
```

---

### Task 6: Tick-level gates and the perf probe

**Files:**
- Modify: `tests/unit/test_cell_tick.gd`
- Create: `tests/perf/gas_probe.gd`

**Interfaces:**
- Consumes: `CellTick`, `Vessel.build`, `GasPass.ledger`, `ChunkSleep.active_count`.
- Produces: `tests/perf/gas_probe.gd` (`extends SceneTree`, run with `godot --path . --headless --script tests/perf/gas_probe.gd`), printing one block per scenario and quitting.

- [ ] **Step 1: Write the failing tick tests**

Append to `test_cell_tick.gd`; set `SLEEP_WINDOW` to 30 (design section 6) and update its comment with the measured values once green.

```
tick_conserves_through_sky: a 96x72 Vessel.build(H.IRON) world, air 1.0 in every non-wall cell, steam 1.0 at 150 degrees added at (48, 50), v.boundary_cells emptied (so the heat pass moves no energy across the boundary) and v.sky_cells kept, burner off. 100 ticks, summing t.gas.ledger.net(s) per substance and energy_net() per tick: for air and steam, total_now + sum(net) == total_0 within 1e-3; energy_now + sum(energy_net) == e0 within 1e-5 * e0; at least 0.9 of the steam left through the sky (ledger.left sum). Break: skip the ledger on the exit path, or on the sky reset.

tick_thin_pour_sleeps: the 96x72 vessel full of air; paint 3x3 sand blobs at centres x in range(20, 76, 3), y in range(60, 67, 3): for each in-bounds non-wall blob cell, remove its gas portions, add sand = room, mark the cell. Run ticks; rest = the first tick after which no powder amount changed (the _powder_vector rule of tick_settled_pile_sleeps). Assert: every chunk asleep within SLEEP_WINDOW (30) ticks of rest, asleep still at rest + 80, sand total unchanged, and the gas timing of every tick under 8 ms (record the maximum in the message). Break: skip the PRESSURE_EPS check in the links (the pores creep for hundreds of ticks).

tick_steam_puff_sleeps: the vessel full of air, steam 1.0 added at (48, 50), run until the world's steam total is below 1e-3 (leave_tick; assert it is under 60) and then until asleep: asleep within 30 ticks of leave_tick, still asleep 50 ticks later, the gas timing of every tick under 8 ms. Break: drop the sky reset's mark threshold (the top chunks never sleep), or revisit risen parcels.
```

- [ ] **Step 2: Run the suite to see the three tests fail or pass**

Expected: `tick_conserves_through_sky` passes once Task 5 is correct; the two sleep gates pass only if the design's claim holds on this code. A failure here is a finding against the design's gate: report the measured ticks and milliseconds; do not loosen the bounds.

- [ ] **Step 3: Write the perf probe**

`tests/perf/gas_probe.gd`: three scenarios on the 96x72 vessel with `H.make_props()`-style props built from `CellProps` directly (the probe must not need the autoload): (1) idle: 100 ticks on a quiet world, print mean and max `timings_ms["gas"]` and `["total"]`; (2) thin pour: the Task 6 paint, print per tick until asleep: tick, active chunks, gas ms, total ms, and the rest and asleep ticks; (3) steam puff: as the tick test, print the same per tick until asleep plus the steam total. Each block ends with a `GATE idle/pour/puff: PASS|FAIL` line against 1 ms / 8 ms / 8 ms and the 30-tick windows.

- [ ] **Step 4: Run the probe and record**

Run: `godot --path . --headless --script tests/perf/gas_probe.gd`
Expected: three `PASS` lines. Record the numbers (idle mean/max, pour max gas ms and asleep-after-rest ticks, puff max gas ms and asleep-after-leaving ticks) in this plan under "Measured" at the end of the task and in the design document's status line (Task 7). A `FAIL` is reported with its numbers as a failed plan.

- [ ] **Step 5: Commit**

```bash
git add tests/unit/test_cell_tick.gd tests/perf/gas_probe.gd tests/perf/gas_probe.gd.uid docs/superpowers/plans/2026-10-18-gas-pooling.md
git commit -m "test(cells): sky-ledger conservation, thin-pour and steam-puff sleep gates, gas perf probe"
```

**Measured (Apple M-series Mac, Godot 4.6.2 headless, 2026-10-19, after rulings R23, R25, R26, R27 and R28; the probe's build tick is the first tick of a new world, every chunk awake and the field built in it, printed on its own line and outside the pour and puff gates):** idle (100 ticks after the build tick, no chunk active) gas mean 0.002 / max 0.003 ms, whole tick mean 0.364 / max 0.399 ms, GATE idle PASS (2.251 / 2.363 ms before R25); pour build tick gas 37.388 ms, max beyond it 9.246 ms at tick 1 (10.126 before R28; 15.7 before R23), rest tick 1, asleep tick 2 (1 after rest; 1075 before R23), GATE pour FAIL on the milliseconds; puff build tick gas 37.914 ms, max beyond it 13.374 ms at tick 1 (14.261 before R28), leave tick 12, asleep tick 15 (3 after leaving), GATE puff FAIL on the milliseconds. Where the time goes (one tick by hand, 3 repeats; the pour's tick 1 has 30 active chunks, 1920 cells, nothing moving; the puff's 43, 2752 cells): pour snapshot 1.5, links 1.5, advection 1.7, diffusion 3.0, trap 0.07, pooling 1.3, sky reset 0.12 ms; puff snapshot 2.2, links 2.0, advection 3.2, diffusion 5.5, trap 0.11, pooling 0.5, sky reset 0.13 ms. R28 took 1.0 ms off the pour's tick and 0.8 off the puff's, all of it the advection sweep's skip of sleeping chunks eight cells at a time (2.9 to 1.7 and 4.4 to 3.2 ms); the other items are neutral here (the diffusion tables pay only on mixed pairs). What remains is GDScript per-cell work over the active chunks, about 0.25 ms per chunk (one refresh, four link checks, one advection walk and two to four diffusion pair checks per cell), plus pooling's pass over the 5900-cell atmosphere body (0.5 to 1.3 ms, the active scan included), so 8 ms holds up to about 25 active chunks; reported upward as a design finding. Full numbers in `.superpowers/sdd/2026-10-18-gas-pooling/task-6-report.md`.

---

### Task 7: Coverage audit and spec rewrite

**Files:**
- Modify: `tests/COVERAGE.md` (section 6.5 rewritten; section 5 gains the permeability row; 10.2 unchanged; 13.3 gains the sky-ledger row)
- Modify: `docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md` sections 5, 6.5, 10.3, 16
- Modify: `docs/superpowers/specs/2026-10-18-gas-pooling-design.md` (status line and a "9. As built" section)
- Modify: whichever `tests/unit/test_*.gd` owns a gap found (append tests, never weaken)

**Interfaces:**
- Consumes: every suite of Tasks 1 to 6.
- Produces: `tests/COVERAGE.md` with no `GAP` row; the main spec's 6.5 as the rules of record.

- [ ] **Step 1: Rebuild the 6.5 section of the matrix**

Replace the 6.5 table with one row per rule of the design's section 4 plus this plan's decisions, each naming its test(s) from Tasks 2 to 6 (seed list: cell classes and the precedence; capacity, pressure, density definitions; link permeability weighting and 0 for bodies; `kinds_changed` only on a kind change; bodies split by walls and closed cells, piles not members, one free cell joins, sky adjacency, labels reused and rebuilt; pooling: one-tick levelling, hot cell holds less, composition and pool temperature, sealed conservation, sky surplus exits through the top layer, sky deficit draws ambient, pinned through sleeping cells, inactive bodies untouched, `PRESSURE_EPS` floor, overflow; links: rates at permeability 1 / 0.5 / 0, composition and energy, floor, cross-sleeping once, pile-pile, sealed pile holds pressure, sealed powder blocks all three transports, full cell beside air settles and sleeps, steam emerges through a pile; advection: fifty cells in ten ticks, top-down sweep, pressure and energy kept, convection, stops at wall / closed / sealed pile, split, pore per step, carry, heavy gas sinks, enters sky, crosses into a sleeping chunk, refused by a full cell; diffusion rules kept, `min(Q)`, perm gating, no cap; trap rules kept; sky reset and ledger; marking; bodies rebuilt on kind change; whole-tick: sealed conservation, sky conservation, thin pour and steam puff gates, determinism). Keep the deferred rows (free-surface handoff, trapped pocket volume). Mark any rule without a test `GAP`, write its test in the owning suite, run, then set it `pinned`.

Run: `grep -c GAP tests/COVERAGE.md` → `0`; the suite green under `-d`.

- [ ] **Step 2: Rewrite the main spec**

Section 5's table gains `| permeability | 1.0 | gas transport through a packed powder cell: 1 fully, 0 sealed |`. Section 6.5 is replaced by the design's section 4 (4.1 to 4.6) amended by this plan's decisions 1 to 6 (one sweep; `PRESSURE_EPS` pooling floor; sky surplus through the top layer; no diffusion cap; whole-body marking; snapshot compacts dust), in the main spec's voice (rules, not history). Section 10.3 gains one sentence: the gas pass's fixed cost while anything moves is the pooling reduction over the atmosphere body, measured at the Task 6 numbers. Section 16: `RISE_SPEED` 100 cells/s and `PORE_RATE` 2.5 per second added, `PRESSURE_RATE`, `BUOY_RATE`, `SKY_RATE` removed, `EQUALISE_FRACTION` and `PRESSURE_EPS` noted as the link clamp and the link and pooling floor. The design document's status line becomes "implemented by `docs/superpowers/plans/2026-10-18-gas-pooling.md`"; append section 9 "As built" listing the six decisions and the measured numbers.

- [ ] **Step 3: Commit**

```bash
git add tests/COVERAGE.md tests/unit docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md docs/superpowers/specs/2026-10-18-gas-pooling-design.md
git commit -m "docs(spec): gas pass rules of record from the pooling design; coverage rows for every gas rule"
```

---

## Self-review notes

- **Spec coverage.** Design 4.1 is Task 2 (`GasField`), 4.2 Task 3 (`GasPooling`, `GasLedger`), 4.3 Task 5 (links), 4.4 Task 4 (`GasAdvection`) and Task 5 (diffusion with permeability), 4.5 Task 5 (`run` order), 4.6 Task 1 (`permeability`), 4.7 Tasks 2 and 5 (constants), 5 (interplay) by the kept powder and heat code and the tick tests of Task 6, 6 (testing) across every task's suite and the Task 7 audit, 7 (builder choices) decided in the Interfaces blocks, 8 (builder-check calls) honoured: persistent caches and labels (Task 2), exchange capped at `min(q, Q_u)` (Task 4), permeability gating links, advection and diffusion (Tasks 4 and 5), pile at `POWDER_SOLID` (Task 2), sealed tick scenes open their sky cells (Task 5), per-tick sky totals (Task 3's ledger, Task 5's reset), six-slot deficit as overflow (Task 3).
- **Types.** `GasField.refresh_cell(world, props, cell)` and `touch(cell)` are the only cache writers the pass calls; `GasPooling.run(world, props, field, sleep, ledger)` and `GasAdvection.run(world, props, field, sleep, dt)` take the field the pass owns; `CellWorld.can_take(cell, subs, own)` is used by pooling (eligibility) and advection (refusal); `GasPass.run` keeps plan 1's signature so `CellTick` and every existing test call site stand; `GasPass.ledger` is what the tick test reads.
- **Review Focus.** Item 1 `pooling_full_cell_overflow` (Task 3), item 2 `advection_refused_by_full_cell` (Task 4), item 3 `pooling_floor_and_marks` (Task 3), item 4 `advection_crosses_into_sleeping_chunk` (Task 4), item 5 `gas_sky_takes_parcel` (Task 5).
- **Proportion.** The plan carries signatures, algorithms the tests do not determine (pooling's pool bookkeeping, the parcel walk, pair generation, the sky ledger's delta rule) and the hand-derived numbers; no function bodies.
