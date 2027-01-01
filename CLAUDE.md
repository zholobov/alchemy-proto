# Alchemy Prototype

2D alchemy simulation — emergent chemical reactions from property-based substance interactions.

## Tech Stack

- Godot 4.x, GDScript
- Native desktop (Windows, macOS, Linux); the web export was dropped on 2026-10-11 and its preset, scene override and workflow removed on 2026-11-02

## Project Layout

- `src/` — all game code (GDScript + scenes)
- `src/liquids/` — the cell world's liquid solver: the interface `LiquidSolver`, the GPU solver and its helpers; its GDScript twin, the reference the GPU is held to word for word, under `src/liquids/twin/` (liquids design `docs/superpowers/specs/2026-11-02-liquids-design.md`)
- `src/shaders/liquids/` — the liquid solver's integer GLSL stages and their includes
- `data/substances/` — substance definitions as `.tres` resource files
- `assets/` — sprites, shaders, audio
- `doc/` — project documentation (vision, notes)
- `docs/superpowers/specs/` — design specs

## Architecture

Three simulation systems (particle grid, fluid sim, rigid bodies) coordinated by a mediator. Six extensible fields (temperature, pressure, electricity, light, magnetism, sound) feed back into the simulation to produce emergent behavior.

See `docs/superpowers/specs/2026-04-05-alchemy-prototype-design.md` for full design spec.

## Conventions

- GDScript only — no C#/C++ unless performance demands it
- Substances are data (`.tres`), not code — add new substances by creating resource files
- A liquid's damping is its data: `viscosity_ppm` (`SubstanceDef`), which `CellProps.add_ppm` converts to `viscosity_q` for the liquid solver; every row carries it, and the solver weighs liquid particles alone
- Fields extend `field_base.gd` — pluggable architecture
- One class per file, one responsibility per class
- Keep scripts small and focused
- FPS overlay always visible, game log togglable, perf logging available
- **Never use `@warning_ignore`** — fix the root cause of every warning. In float code outside the cell world (`src/simulation`, `src/fields`, the receptacle, the renderer's display boundary) use explicit `float()` casts where a float quotient is meant; rename parameters to avoid shadowing; remove truly unused parameters.
- **A Godot run must never abort the engine.** Under `-d` (the local debugger, which the analyzer's warnings need) a script error with no terminal attached makes Godot abort, and the system logs a crash. So every run under `-d` goes through `tests/godot_safe.sh`, runs that are expected to fail included (a failing-first test run, a mutation check). A run the wrapper calls invalid (it met a script error) is not a green run, whatever its totals say. The script entry points under `tests/` and `tools/` refuse a bare `-d` run; `tests/unit/test_entry_guard.gd` holds that, so a new probe or runner carries the same guard. Never work around the refusal by setting `GODOT_SAFE` by hand in an unattended run.
- A unit suite lists every test it defines: `run_tests()` calls each `_test_...` function by name in its own body, a helper that is not a test is not named `_test_...`, and a suite whose `run_tests()` returns an empty Array fails (`unit_runner_every_suite_lists_its_tests`).
- The `INTEGER_DIVISION` warning is disabled project-wide (`project.godot`): the cell world (`src/cells`) is integer fixed-point and integer division is the intended operation everywhere in it (design 2026-10-20, D5); no `float()` cast belongs in its update path, which the static guard `tests/unit/test_static_guards.gd` enforces. `@warning_ignore` stays forbidden.
- Each of the pass-speed rules W1 to W4 and W6 to W10 (design 2026-12-28, sections 5 and 16) carries a switch, on by default (`PowderPass.pass_by_empty`, `GasPass.pass_by_dead`, `GasPass.sole_first`, `HeatPass.by_marks`; W6 `PowderPass.head_return`, W7 `PowderPass.skip_unheld`, W8 `ChunkSleep.quiet_fill`, which stands on the sleeper since the rule is its `begin_tick`'s, W9 `HeatPass.relax_by_marks`, W10 `GasPass.snap_by_marks`), a count (W1 to W4's with a fifth, `PowderPass.holder_searches`, since the powder search is not made at rest, which `powder_no_search_at_rest` holds; W6 `PowderPass.substeps_begun`, W7 `PowderPass.substeps_walked`, W8 `ChunkSleep.quiet_begin`, W9 `HeatPass.relaxed_cells`, W10 `GasPass.snap_passed`), and a scene in `tests/unit/test_pass_speed_soak.gd` (for W6, W8 and W9 `soak_sleeps_and_wakes`, for W7 and W10 `soak_pool_moving` and `soak_layered_pool_moving`); `PassSpeedHelpers.set_rules` writes every switch (`soak_set_rules_writes_every_switch`) and `set_references` carries each replaced pass's switches to its reference, the tick keeping its sleeper (`soak_set_references_carries_every_switch`); W5 carries neither switch nor count: `GasField.refresh_list` repeats `refresh_cell`'s statements and `gas_field_refresh_list_is_refresh_cell` holds the two together, so a change to a law function either walk writes in place (the field's, `CellWorld`'s, `GasPass._sole_gas`: each marked `# In place:`) is made in the function and in each walk that marks it; the timed doubles under `tests/perf/liquids/` call the passes' shared methods (W6's and W7's `PowderPass._returns_at_head` and `_begin_substep`, W10's `GasPass._start_chain` and `_look`) and `soak_timed_doubles_in_step` holds their counts.
- Each of the pass-speed forms F1 to F12 (design 2026-12-28, sections 9, 15 and 16) is written once in `src/cells`, with no switch. The form it replaced is its reference under `tests/unit/` (`reference_heat_pass.gd`, `reference_powder_pass.gd`, `reference_gas_pass.gd`, `reference_gas_advection.gd`, `reference_gas_pooling.gd`, `reference_gas_field.gd`, `reference_bridge_walks.gd`: each a subclass that overrides the walk and holds the helpers that left `src`; `ReferenceGasDisplacement` for the static displacement); round 3's forms (F10 a pair's clamp tested before its conductivities in `HeatPass._conduct_chunk`, F11 the rise's feeding test in `GasAdvection._rise_column`, F12 the speed factor in one walk of the target, `PowderPass._speed_walk`) add none: round 2's `ReferenceHeatPass`, `ReferenceGasAdvection` and `ReferencePowderPass` still call the law functions those forms write in, `PowderPass._speed_factor` stays in `src` for the rest rule and is what F12 is compared with, and `GasAdvection._feeding_slot` stays in `src` as F11's law with no caller there. `PassSpeedHelpers.set_references` installs the heat, powder, gas and bridge references into a `CellTick`, and those make or call the others. What holds a form to its reference: a differential test (fourteen, named `*_is_the_reference_*` or `*_are_the_reference_*`, and `gas_field_refresh_touched_is_the_reference` and `heat_clamped_cell_let_through_is_the_reference`; F10's are `heat_clamped_pairs_are_the_reference_pairs` and the last, F11's is the widened `advection_walks_are_the_reference_walks`; and for F12 `powder_speed_walk_is_the_speed_factor`, the walk against `_speed_factor` on the bench `tests/unit/powder_speed_walks.gd`) with a mutation check a law copy, or where no state can show a mutation its proof in the task's report (kept in `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/`; the proofs that lean on the substances' data are held by `substance_data_conductivities_not_negative` and `substance_data_densities_not_negative`); a count pinned in a test (the displacement by arrays has none; round 3's are `HeatPass.clamped_pairs`, `GasAdvection.rise_origins` and `PowderPass.speed_walks`); the reference third tick of the ten pair scenes in `tests/unit/test_pass_speed_soak.gd` (the paint's displacement runs the product there too, so `displacement_run_is_the_reference_run` alone holds it); and gate E4's hashes. A line `# In place: ...` marks every place a form repeats a law function's statements (`<Class>.<function>`, or words for a helper that left `src` or for a text that has no function, as F10's `# In place: the pair's flux (the clamp in the rate's place)`) and four places outside the forms that do the same (`GasField.refresh_cell`, `GasField.refresh_list`, `LiquidBridge._drop_liquid`'s whole-cell drop, the condition at the head of `LiquidBridge.build`'s two direct entries); `guard_in_place_copies_listed` pins the list (172 marker lines, 20 of them round 3's: F10's one, F11's four, F12's fifteen) and `guard_in_place_no_near_miss` fails on a line that looks like a marker and is not one: a change to such a law function is made in the function and in each copy (a form's differential fails until both are changed; for the four other places the tests the guard's comment names, which for the build's entry condition were shown on the changes tried alone: `LiquidBridge._take`'s sky test widened to an open cell on each of the four sides of a sky cell (`rest_direct_entries_beside_a_sky_cell_three_ways`), `_enter_overflow`'s test changed to enter an overflow entry in the cell on each of the four sides of its own and `_enter_escaped`'s to enter an escaped entry in the cell left of or above its own, each when that cell's first merge slot names a key (`rest_direct_entries_beside_an_entered_cell_three_ways`; an escaped entry entered right of or below its own ends in the build's closing assertion, an invalid run and no test's failure), and the one change of each that the crowd's test and `rest_gas_painted_into_a_resting_cell` hold; a change that acts only in a cell no scene of the rest suite lays fails no test there, so the marker is what tells of that copy), and a reference is changed only when the law itself changes.
- Code that writes the cell world marks the chunk of each cell it writes (`ChunkSleep.mark_cell`), as exact sleeping asks. Three readers read those marks strictly, rule W4 (heat passes by a chunk that only a neighbour's mark woke), rule W9 (the boundary's relaxation passes by a cell whose chunk is neither active nor marked) and rule W10 (the gas snapshot does not refresh a chunk that only a neighbour's mark woke), so a write whose own chunk is not marked is no longer covered by a mark next door: heat passes its chunk by, a boundary cell so written is not relaxed toward ambient, and the gas field keeps the cell's seven words as they stood at its last refresh, each until the next mark of the cell's own chunk (design 2026-12-28, 16.7). W9 reads them inside its guard (one `begin_tick` since its last relaxation, on the same world, sleeper and list); W10 inside its chain of looks (`GasPass._look`: every `begin_tick` since the pass refreshed this world's field whole has had a snapshot or an early return of the pass behind it, on the same world and sleeper; a chain once broken leaves the rule off until `run` next refreshes a field whole (the pass handed another world), which costs speed and no result and never happens inside `CellTick`). A mark counts only on the sleeper the passes are handed: a writer's mark made on another sleeper than the one the readers are handed is no mark for them (no `CellTick` does it: it makes one sleeper). The columns of `CellProps` are written by `cell_props.gd` alone (`guard_props_columns_written_by_cell_props_alone`), and a row in use is not changed while a sleeper is live. Code that breaks either calls `ChunkSleep.mark_all()` after its writes: every chunk is then marked, so heat visits every chunk, the next relaxation passes nothing by and the next snapshot refreshes every cell.

## Key Commands

```bash
# Run the project (from Godot editor or CLI)
godot --path . src/main.tscn

# Cells sandbox (cell world: painting, burner, heat overlay, inspector)
godot --path . src/cells/cells_sandbox.tscn

# Import after adding scripts, then the unit tests under -d: GDScript
# analyzer warnings print only when the debugger (-d) is on. Every run
# under -d goes through tests/godot_safe.sh (see Conventions): its last
# line says whether the run met a script error
godot --headless --import --path .
tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd
# one suite, for a failing-first or mutation run; it prints PARTIAL RUN and
# is never a run of record
tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd -- --suite=test_heat_pass

# Integration tests (the liquid solver's GPU parities and its 96x72
# scenarios): windowed, on both drivers at every change of a stage's text
# (a change shown to be of comments alone, the text with comments stripped
# byte-equal and the include-hash lines equal, owes none), Vulkan then Metal,
# never with --generate-spirv-debug-info; a run counts for a driver only by
# the driver line at the head of its log. Headless, the GPU tests print a
# counted SKIP line
tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd
tests/godot_safe.sh --path . -d --script tests/integration/run_integration_tests.gd
tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd

# Liquid probes of record (tests/perf/liquids/REPORT.md holds the record):
# the device probe windowed on both drivers, the bridge and idle probes
# headless; no -d
godot --path . --script tests/perf/liquids/gpu_probe.gd
godot --path . --rendering-driver vulkan --script tests/perf/liquids/gpu_probe.gd
godot --path . --headless --script tests/perf/liquids/bridge_probe.gd
godot --path . --headless --script tests/perf/liquids/idle_probe.gd

# Gas perf probe: prints a PASS/FAIL gate per scenario (idle, pour, puff)
# and the G5 throughput gate; not part of the unit suite
godot --path . --headless --script tests/perf/gas_probe.gd

# Paint probe: the powder form and the paint's displacement, each against
# its reference in one process; it quits 0 whatever its figures
# (tests/perf/passes/REPORT.md, section 8); no -d
godot --path . --headless --script tests/perf/passes/paint_probe.gd

# Settling probe: runs one scene set of the liquid settle stage on the twin and
# prints a PASS/FAIL gate per set; not part of the unit suite (a run of record
# carries no -d; tests/perf/liquids/settling/REPORT.md holds the record)
timeout 3600 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --set=<name> < /dev/null

# GPU exactness probe (design 2026-10-20, T7): windowed, run by hand on a new
# machine or Godot version; it answers "does this machine's GPU agree with the
# CPU on integer arithmetic" (tests/perf/exact_arith/REPORT.md holds the record)
tests/godot_safe.sh --path . -d --script tests/perf/exact_arith/gpu_integer.gd

# Forms probe (probe 5 of the same record): windowed, run by hand on every
# driver of a new machine or Godot version, before the integration runner;
# it answers "does this driver keep a value read from a buffer across a
# store to its word"
tests/godot_safe.sh --path . -d --script tests/perf/exact_arith/gpu_reread_forms.gd
tests/godot_safe.sh --path . -d --rendering-driver vulkan --script tests/perf/exact_arith/gpu_reread_forms.gd
```
