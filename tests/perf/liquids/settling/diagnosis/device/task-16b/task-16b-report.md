# Task 16b report: the device's cell sums and density on amendment 1's laws

Status: DONE_WITH_CONCERNS (the concerns are small and listed at the end; every Step 4 expectation is met on both drivers).

Commit: `4becf8c` on `feature/liquids` (base `e3671ca`), message
`feat(liquids): the device's cell sums and density on amendment 1's laws: the condensed sums, the resting amount, the slab bank, the pressing cell's pressure`
with the two trailer lines. Not pushed. `project.godot` (the owner's change) left modified and unstaged.

## Changes, file by file

- `src/shaders/liquids/liq_clear.glsl` (stage 1): header restated; new bindings 18 `CellSubCondensed`, 19 `RestLiquid`, 20 `CellSlabAmount`, `Driver` moved to 21 (22 bindings). The cell's invocation zeroes `rest_liquid[c]`, and in its sub loop `cell_sub_condensed[c*sub_cap+sub]` and `cell_slab_amount[c*sub_cap+sub]`, as LiqClear does.
- `src/shaders/liquids/liq_p2g.glsl` (stages 2 and 3b): header restated (what part 0 sums now, the four two-sided comparisons and why they equal the twin's `absi(v) < QUIET_SPEED_Q` for every word, part 1's gas / condensed split, and the order-free paragraph: every write an atomic add, no plain store). `const int QUIET_SPEED_Q = 16384;` after the include lines. New bindings 24 `CellSubCondensed`, 25 `RestLiquid`, 26 `CellSlabAmount` (27). Part 0: where `kind != KIND_GAS`, the amount also goes to `cell_sub_condensed[at]`, and to `rest_liquid[c]` when `vx > -Q && vx < Q && vy > -Q && vy < Q`. Part 1 (`mass_of`): `held = rests_in_medium(i)`; a gas particle adds `mul64(amount, substance_density[held ? dominant_of(c) : own])` to the two mass words and returns; a liquid or sediment particle adds nothing to the mass words and `atomicAdd(cell_slab_amount[c * sub_cap + (held ? own : dominant_of(c))], amount)`.
- `src/shaders/liquids/liq_normalise.glsl` (stages 3 and 3c): header rewritten (part 0's S19 ranking; part 1's order; the one read of another cell's words; R165). `cell_mass_lo/hi` now writable; new bindings 23 `CellSubCondensed`, 24 `CellSlabAmount`, 25 `SlabOrder`, 26 `SubstanceDensity`, 27 `RestLiquid` (all readonly), 28 `PAir` (29 bindings). Part 0 ranks `cell_sub_condensed` where `cell_amount_liquid[c] > 0`, else `cell_sub_amount`, the lower id on a tie (strict `>` over ascending ids, as before). Part 1, new functions: `type_of(c)` (WALL / FLUID / AIR from obstacle and fill_all, used for the cell's own type and for the cell below); `slabs_density(c)` (LiqDensity's slabs: first walk over `slab_order` forms `total` from the kept amounts; `if (total <= 0) return 0u;` with a comment that the twin asserts it and the device returns 0 rather than divide; second walk forms `hb`, `ht` through `udiv64_32` of the amount shifted up by 20 across two words, `w` as `mul_shr(ht, ht, 20) - mul_shr(hb, hb, 20)`, `sum += mul64(substance_density[id], w)` through `add64`; returns `shr64(sum, 20)`); `rest_weight(rest)` (`mul64(rest, gravity_substep_q)`, shifted up by `inv_rho_shift` across the two words, `udiv64_32` by `fluid_fill_q`, every constant from the push block); `air_pressure(c, t, inv)` (0 unless AIR, `rest_liquid[c] > 0` and `inv > 0`; 0 when the cell below is on the grid, no obstacle and `type_of(below) != TYPE_FLUID`; else `rest_weight(rest) / inv`). `density()` reads fill_all, fill_liquid and the two mass words once; where fill_liquid > 0 adds `mul64(fill_liquid, rho_liquid)` and stores both words; then mass, rho, inv_rho and the type from the held values; then `p_air[c]`.
- `src/liquids/liquid_state_range.gd`: the header list gains `slab_order` (its range alone, why not a permutation check); `fault()` checks it after the flag and before the particles, `"slab_order[%d] is %d, no id of the table's %d"`.
- `src/liquids/twin/stage_density.gd`: header comment only, made stale by this task: "(the GLSL's road while FLUID_FILL_Q is 2^19 and INV_RHO_SHIFT 16; ...)" now says that the GLSL, since Task 16b, takes rest_weight's road in two words with the three push-block constants. No code line changed.
- `tests/unit/test_liquid_pressure.gd`: docstring only, in `_test_air_pressure_two_roads_equal`: "(the GPU's road while ...)" restated the same way. This file is not in the brief's Files list; the comment became false with this task.
- `tests/integration/liquids/liquid_parity.gd`: `const SLAB_ORDER := "slab_order"`; `pattern_state` gives slab_order `sub_cap - 1 - i` and every other array its hash draws; docstring says why.
- `tests/integration/liquids/liquid_parity_scenes.gd`: two stale comments reworded (crowded's "a cell it fits, a cell it does not fit"; gas_pocket's "(4, 6) ... which the density correction pulled on until the settling plan's Task 16"); `SCRATCH` gains `cell_sub_condensed`, `rest_liquid`, `cell_slab_amount`, `p_air`; `edge_16`'s header and `edge_state` docstring rewritten with the derivations; `const EDGE_OBSTACLE: Array[int] = [12, 10]`; `static func edge_slabs() -> Array[Array]` holds the new rows, appended to `edge_state`'s particles.
- `tests/integration/liquids/test_liquid_parity_stages.gd`: 15 new `MUST_SEE` names and their counting in `seen_in` (new helpers `_quiet_bound`, `_slabs`, `_gas_lead`); the tie tally now reads the ranked sums.
- `tests/unit/test_liquid_state_range.gd`, `tests/unit/test_liquid_gpu_frame.gd`: the failing-first tests (below).
- Records: `tests/perf/liquids/settling/logs/device/task16b.md` and the logs `windowed_vulkan_task16b.log`, `windowed_metal_task16b.log`, `windowed_vulkan_task16b_red.log`, `unit_task16b.log`, `unit_task16b_red.log`, `integration_task16b.log`, `seen_task16b_red.log`, `seen_task16b_laid.log`.

## The Interfaces, statement by statement

1. liq_clear zeroes `rest_liquid[c]` and, in the sub loop, `cell_sub_condensed` and `cell_slab_amount`; 22 bindings. Done; `stage liq_clear` gone from the tally.
2. liq_p2g part 0: condensed sum where `kind != KIND_GAS`; `rest_liquid` under four two-sided comparisons, no abs; `const int QUIET_SPEED_Q = 16384;` (held by `shaders_stage_texts_agree`, PASS). Done.
3. liq_p2g part 1 as LiqMass: `held = rests_in_medium(i)`; gas into the mass words with `substance_density[held ? dominant_of(c) : own]`; liquid and sediment into `cell_slab_amount[c*sub_cap + (held ? own : dominant_of(c))]`, nothing into the mass words; 27 bindings. Done; `stage liq_p2g` and `stage liq_mass` gone.
4. liq_normalise part 0: ranks `cell_sub_condensed` where `cell_amount_liquid[c] > 0`, else `cell_sub_amount`, lower id on a tie. Done; `stage liq_normalise` gone.
5. liq_normalise part 1 as LiqDensity: thrust where fill_liquid > 0 with slabs in `slab_order`, total from kept amounts, `hb`/`ht` by `udiv64_32`, `w` by `mul_shr` difference of floored squares, the sum by `mul64`/`add64`, `rho_liquid = shr64(sum, 20)`; `fill_liquid * rho_liquid` added to the mass words, which the stage stores; `total > 0` tested before the division, commented; then mass, rho, inv_rho, type; then p_air in part 1's own invocation with the cell below judged from `obstacle[below]` and `fill_all[below]` through the one type-forming function `type_of`, also used for the cell's own type; `rest_weight` by the twin's road in two words with push-block constants (`mul64`, shift, `udiv64_32`), no shift by 3. 29 bindings. Done; `stage liq_density` gone. The include files are unchanged, so no include-hash line moved.
6. `LiquidStateRange.fault`: slab_order row after the flag and before the particles, the brief's wording; header list gains it. Done.
7. `LiquidParity.pattern_state`: slab_order the ids falling. Done.
8. `LiquidParityScenes.SCRATCH`: the four names. Done.
9. New `MUST_SEE` names counted by `seen_in`. Done, 15 names (see below). I extended the hand state `edge_16` and added no 14th state.
10. Clause 11 (`compare_dominant`): no change needed, and none made; it holds no `liq_mass` line on either driver.

## Tests and where their figures are derived

- `state_range_fault_per_word` (`tests/unit/test_liquid_state_range.gd`, `_test_fault_per_word`, from line 146): 6 new cases: `slab_order[0] = -1` gives `"slab_order[0] is -1, no id of the table's 9"`; `[8] = 9` gives `"slab_order[8] is 9, no id of the table's 9"`; the two ends in range (`[0] = 0`, `[8] = 8`) give `""`; flag 2 with `[0] = -1` gives the flag's fault (order after flag); a particle out of the grid with `[8] = 9` gives the order's fault (order before particles). The pool's own order is held `[8, 6, 2, 7, 4, 3, 1, 5, 0]` (the fixture table's ids by density falling, derived in the test's docstring from the ids and densities). Break: drop the check, or move it after the particles.
- `parity_pattern_state_distinct` (`tests/unit/test_liquid_gpu_frame.gd`): slab_order a permutation of the ids, `[1, 0]` at 2 ids and `[8, 7, ..., 0]` at 9.
- `liquid_parity_stages` (`tests/integration/liquids/test_liquid_parity_stages.gd`, `MUST_SEE` from line 201, `seen_in` from line 249): the 15 names (2 for S19, 4 for S21, 5 for S25, 4 for S22):
  - S19: "a cell of liquid whose largest sum over every kind is a gas's" (`_gas_lead`, line 410), "a cell of liquid where a gas ties its largest sum over every kind"; the tie tally now reads the ranked sums (condensed where the cell holds liquid).
  - S21: "a condensed particle at rest one quantum inside the quiet speed on x", "... at the quiet speed on x", and the same on y (`_quiet_bound`, line 388: `|v| == Q - 1` and `|v| == Q`, either sign).
  - S25: "a cell of two slabs", "a cell of three slabs" (`_slabs`, line 401: the cell's nonzero entries of the twin's bank), "a condensed minority in its own slab", "a condensed minority in its leader's slab", "a gas particle in a cell of two slabs or more".
  - S22: "an AIR cell pressing on a FLUID cell", "an AIR cell pressing on an obstacle", "an AIR cell pressing in the bottom row", "an AIR cell with liquid at rest over an AIR cell" (p_air > 0 by what is below; the last p_air 0 with rest_liquid > 0 over AIR).
- Where the met states are laid: `edge_state` (`tests/integration/liquids/liquid_parity_scenes.gd`, from line 680) with its docstring's derivations, rows in `edge_slabs()` (line 759), `EDGE_OBSTACLE` at (12, 10) (line 203): S19 cells (8, 3) water 2e + air gas 3e (gas leads) and (10, 3) water 2e + air 2e (tie); S21 row 5, x 1 to 8, one water particle e each at velocities (Q-1, 0), (1-Q, 0), (Q, 0), (-Q, 0) and the same on y; S25 (2, 9) and (3, 9) mercury 8e each (FLUID under the cells above), (2, 7) water 5e, (2, 8) water 4e + mercury e + sand sediment e + ash sediment e/2 + air gas e/2 (three slabs, the docstring's amounts 131_072 / 131_072 / 589_824), (3, 8) water 5e + mercury e + steam gas e/2, (5, 8) water 5e + mercury e; S22 (8, 9) water 2e over (8, 10) water 8e (pressing on FLUID), (12, 9) water 2e over the obstacle, (4, 16) water e in the bottom row. A particle's place: corner + ((2(n%4)+1)/8, (2(n/4)+1)/4) of a cell; energy 300_000.

## TDD evidence (each wrapper run's last line)

1. The tally, twin only, list in place, states not laid (scratch probe, headless `-d`): "not met" = the gas tie and the four quiet-speed names; the other ten already met by the scenes. `godot_safe: no script error`. Log `seen_task16b_red.log`.
2. Unit suite, red: 1036 run, 1034 passed, 2 failed, exactly `parity_pattern_state_distinct` and `state_range_fault_per_word`; 0 warnings. `godot_safe: no script error (Godot's exit status 1).` Log `unit_task16b_red.log`.
3. The tally after the states were laid: "not met" `[]`, particle branches not met `[]`, scene gaps `[]`. `godot_safe: no script error`. Log `seen_task16b_laid.log`.
4. Windowed Vulkan, red (tests and states in place, shaders unchanged): 11 run, 3 passed, 8 failed; "not met" `[]`; the tally holds the five stage keys (liq_clear 13, liq_p2g 12, liq_normalise 2, liq_mass 13, liq_density 13), 88 differences. `godot_safe: no script error (Godot's exit status 1).` Log `windowed_vulkan_task16b_red.log`.
5. After the implementation: import clean; unit 1036 / 1036, 0 warnings, `godot_safe: no script error (Godot's exit status 0).`; integration headless 11 run, 1 passed, 0 failed, 10 skipped, `godot_safe: no script error (Godot's exit status 0).`
6. Windowed Vulkan and Metal: 11 run, 3 passed, 8 failed each, `godot_safe: no script error (Godot's exit status 1).`

## Windowed outcome (both drivers identical once timings and load averages are masked)

`liquid_parity_stages`: "not met" `[]`, 35 differences, by step: `stage liq_jacobi` 9, `stage liq_gradient` 9, the solve at 1, 2, 3, 39, 41 sweeps, twice, 3 each, `substep` 1, `37 of 60 kept, two substeps` 1. First array: `fill_pouring, stage liq_jacobi: p[136]: twin 6019, gpu 5945`.

Each other failing test, its line and first array (word for word the same on both):
- `liquid_parity_tick`: 204 differences, `golden_tick_5, substep 0 of the tick: cell_start[41]: twin 5, gpu 6`.
- `liquid_gpu_driver`: 4 differences, `the live count's law, 1 call(s): particles[48]: twin 222035, gpu 190781`.
- `liquid_parity_readback`: 59 differences, `golden_tick_5 after 1 substep(s), the state after the readback: cell_start[41]: twin 5, gpu 6`.
- `liquid_parity_apply`: 36 differences, `case merge_cascade, liq_merge_split: live: twin 58, gpu 57`.
- `liquid_parity_boundary`: 441 differences, `golden, tick 7, the readback: slot_count[608]: twin 8, gpu 6`.
- `liquid_lost_read`: 27 differences, `an upload behind the loss: the tick's readback: equal; the state after it: cell_start[41]: twin 5, gpu 6`.
- `liquid_scenarios_gpu`: 34 clauses, `fill: UNMET, the rest: [particles moving, the largest speed] at the hash point of tick 79: expected [140, 41424], got [33, 5811]`.

No failing test names an array of stages 1 to 3c on either driver.

## Step 4's expectations, one by one

- `liquid_parity_stages` still FAILs: yes, both.
- No key `stage liq_clear`, `stage liq_p2g`, `stage liq_normalise`, `stage liq_mass`, `stage liq_density`: none, both.
- No key that Task 16 removed (liq_divergence, liq_g2p, liq_buoyancy, liq_advect and the rest): none, both.
- Clause 11 holds no `liq_mass` line: none, both.
- The remaining keys only `stage liq_jacobi`, `stage liq_gradient`, the solve counts, the whole-substep forms: yes (`jacobi:<n>` keys do not occur at all).
- The other six failing tests still fail: yes (tick, driver, readback, apply, boundary, lost_read).
- `liquid_scenarios_gpu` fails: yes.
- The three passing pass (`rb_obstacle_mask_blocks_liquid`, `liquid_gpu_smoke`, `liquid_table_refused`): yes, both.
- Neither driver refused the 22-, 27- or 29-binding sets.

## Every Godot command, with times (PST, from `date`)

All through `tests/godot_safe.sh` except the import, stdin `/dev/null`, under `timeout`; the probe lock was absent before each.

| run | command | start | end |
| --- | --- | --- | --- |
| tally, red | `tests/godot_safe.sh --path . --headless -d --script <scratch>/seen_probe.gd` | 2026-12-22 23:28:23 | 23:28:33 |
| unit, red | `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd` | 23:28:50 | 23:33:09 |
| tally, laid | the probe again | 23:33:18 | 23:33:29 |
| windowed Vulkan, red | `tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd` | 23:33:35 | 23:37:29 |
| import | `godot --headless --import --path .` | 23:39:29 | 23:39:30 |
| unit, first green | the unit command | 23:39:36 | 23:43:24 (1036 / 1036) |
| import, after two comment-only shader edits | the import command | 23:45:12 | 23:45:14 |
| unit, of record | the unit command | 23:45:14 | 23:48:54 |
| integration, headless | `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd` | 23:48:54 | 23:48:55 |
| windowed Vulkan | as the red one | 23:49:06 | 23:52:44 |
| windowed Metal | `tests/godot_safe.sh --path . -d --script tests/integration/run_integration_tests.gd` | 23:52:58 | 23:59:21 |

The unit run was made twice after the implementation: between the first green run and the gates I reworded two shader comments (liq_p2g's order-free paragraph now says every write is an atomic add and no plain store is made; liq_normalise's says part 1 reads its own mass words before it stores them), so the run of record, the headless integration and both windowed runs are on the committed tree. The Metal run took 6.5 minutes against Vulkan's 3.6: the machine's load average was 19 to 25 during it (another session's work, not mine).

Most Godot processes of mine alive at once: 1. No new crash report in `~/Library/Logs/DiagnosticReports/` (listing before and after compared). The Metal log has the engine's one `WARNING: Never signaled fence.`, as Task 16's had.

## Self-review

- Each shader body was checked against its twin class line by line: the four comparisons against `absi(v) < QUIET_SPEED_Q`, `dominant_of(c)` (stage 3's word, read in 3b) for the held gas density and the unheld slab, the slab walks in `slab_order` with zero amounts skipped, the floored-square weight difference, the order of mass, rho, inv_rho, type, p_air, and `air_pressure`'s conditions in the twin's order. The parity agrees on every hand state and scene for every stage of 1 to 3c on both drivers.
- R165: part 1 reads the two mass words into locals before it stores them and forms everything after from those locals.
- Order-free: part 1 reads one other cell's words, the cell below's obstacle and fill_all, neither written in that dispatch; type is not read across cells.
- No `@warning_ignore`, no `.tres` change, no include change, no twin code line changed.
- Tests: none weakened; the two red failures were exactly the two named.

## Concerns

1. Two comment-only edits outside the brief's Files list, each a comment this task made false: the header of `src/liquids/twin/stage_density.gd` (a twin file: no code line touched) and the docstring of `_test_air_pressure_two_roads_equal` in `tests/unit/test_liquid_pressure.gd`.
2. The new states extend `edge_16` and add no 14th hand state (the brief left it to me). `edge_16` now holds an obstacle at (12, 10), and its header no longer says "no obstacle".
3. `slabs_density`'s `total <= 0` guard returns 0 where the twin asserts: unreachable on a state where fill_liquid > 0 (every condensed amount lands in some slab), commented as such.
4. The Metal run was slow under another session's load; the outcome is unaffected.

Processes stopped: none.
