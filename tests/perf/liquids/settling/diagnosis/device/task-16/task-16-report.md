# Task 16 report: the device's changed stages (stage 7, the fit test, 13b for gas, S20)

Status: DONE_WITH_CONCERNS (the concerns are below; none touches a law or a result).
Commit: `71c518d` feat(liquids): the device's stage 7 without the correction, 13b for gas alone, the support by the fit test, stage 13 without the FLIP term in a field at rest. Base `0e537d8`. Not pushed. `project.godot` not staged.

## What was implemented, file by file

- `src/shaders/liquids/liq_divergence.glsl`: stage 7 is the outflow alone, as `LiqDivergence.run`. `correction` and `at_free_surface` are gone with the bindings only they read (`fill_all`, `fill_liquid`, `obstacle`). The rest is renumbered with no gap: type 0, u 1, v 2, div 3, scalars 4, driver 5. The header is restated. `#include "liquid_math.glslinc"` and its hash line stay (see statement 1).
- `src/shaders/liquids/liq_g2p.glsl`:
  - Part 0 (`g2p`) takes S20. The four samples go into locals; `field_at_rest` is four two-sided comparisons against `k.rest_speed_q`; when it holds, `old_x = pic_x` and `old_y = pic_y`, then the two blends.
  - Part 1 (`buoyancy`) returns when the amount is 0 or the kind is not `KIND_GAS`.
  - The header is restated: the parts, the re-read rule's places, the still field's comparisons.
- `src/shaders/liquids/liquid_grid.glslinc`:
  - Push member 12 is now `reserved_12`, with a comment saying why it keeps its place.
  - `carried_below` returns false when `fill_all[below] <= FRAC_ONE - amount`, and `supported` when `fill_all[dest] <= FRAC_ONE - amount`, as the twin does. Both functions' comments are rewritten.
- All 28 stage files and `tests/unit/shader_fixtures/routines_only.glsl`: the include-hash line is now `ed4ae319780edc34f06ac084eb8356cb`, the line the guard printed (the md5 of the include agrees).
- `src/liquids/liquid_gpu_frame.gd`: `PUSH_FIELDS[12] = "reserved_12"`, `push_words` passes 0 there, and both the header's GLSL block and the `push_words` docstring are updated.
- `src/liquids/liquid_constants.gd`: `DENSITY_STIFFNESS_Q` is removed with its comment, and "the stiffness" is dropped from the header's list of builder's values.
- `src/liquids/twin/stage_divergence.gd`: header comment only. It no longer says the device keeps the correction until Task 20; it says the device dropped it at Task 16 and the constant left with it.
- Comments that described the correction or the constant as in force, now in the past tense (comments only): `src/liquids/liquid_math.gd` (`mul_shr`), `tests/unit/test_liquid_math.gd:331`, `tests/unit/test_liquid_scenarios.gd:862` and `tests/integration/liquids/liquid_parity_scenes.gd:572`. `settle_probe.gd:67` and `probe_twin_solver.gd:13` already speak of the past and are unchanged.
- Tests: listed under Step 1 below.
- Records: `tests/perf/liquids/settling/logs/device/` holds `task16.md` (the table), `windowed_vulkan_task16.log`, `windowed_metal_task16.log`, `windowed_vulkan_task16_red.log`, `unit_task16.log`, `unit_task16_red.log`, `integration_task16.log` and `particle_states_task16_red.log`.

## The brief's Interfaces, statement by statement

1. Stage 7 is the outflow alone. Done, with the three bindings dropped and the rest renumbered.
   - The include of `liquid_math.glslinc` was not dropped. The context's condition was "if no routine of it is called any more". The stage itself calls none, but the grid include, which every stage takes, always compiles `stencil`, and `stencil` calls `mul_shr`. Without the shared routines the stage does not compile.
   - Every one of the 28 stages includes both files for that reason. The header of `liq_divergence.glsl` says so.
2. Word 12 is `reserved_12`, 0. Done in the four places that must agree: `PUSH_FIELDS`, `push_words`, the frame's header block and the include's block. `shaders_stage_texts_agree` passes.
3. `DENSITY_STIFFNESS_Q` is removed. A grep finds the name in no code. It remains only in:
   - comments that speak of the past;
   - the new fact and its message in `test_liquid_constants.gd`;
   - the spike and poured-pool `.diff` records.
4. Stage 13b skips every particle that is not gas. Done.
5. `carried_below` and `supported` read the fit test. Done. Stage 3b (`liq_p2g` part 1) reads it through `rests_in_medium` and stays unequal by its own law, which is 16b's.
6. Stage 3b by Task 14's outcome: moved to 16b by the controller. `liq_p2g.glsl` changed in its hash line only.
7. `MOTION_WORD_MASK` is 28799: already in place (R177), nothing to do. `shaders_stage_texts_agree` holds `const int MOTION_WORD_MASK = 28799;` of the include to `LiquidState.MOTION_WORD_MASK` by name and value, and passes in `unit_task16.log`. No new test (the controller's call).
8. `liq_spawn` and `liq_spigot` and word 14: read, and both write 0. `liq_spawn.glsl` lines 119 to 121 and `liq_spigot.glsl` lines 133 to 135 zero all `PARTICLE_WORDS` words of the slot, then store words 0 to 7 only. The include has no `W_SINK_CREDIT`. Nothing to do.
9. S20 in stage 13 (moved here): done as `LiqG2p.run` does it. There is no `abs`; each comparison is two-sided.

## Step 1: the tests

- `tests/unit/test_liquid_gpu_frame.gd` `gpu_push_words_layout`: word 12 of `expected` is 0 and `PUSH_FIELDS[12] == "reserved_12"` is asserted. The constant's reference is gone, and the comment and the Break note are updated.
- `tests/unit/test_liquid_constants.gd` `liquid_constants_pinned`: the name and its value are out of the three lists. A new fact reads the class's constant map, which must not hold `DENSITY_STIFFNESS_Q`. It reads the map through `var source: Script = LiquidConstants`, as `test_liquid_shaders.gd` does.
- `tests/integration/liquids/liquid_particle_states.gd`: `MUST_SEE` is 110 branches (91 before).
  - Stage 13, new branches: "a moving particle in a field at rest"; each of the four samples (new and saved, on u and on v) "one quantum under the rest speed" and "of the rest speed"; under a particle in an AIR cell, the cell below "it fits to the quantum" and "it misses by one quantum".
  - Stage 13b, re-counted on `LiqBuoyancy.run` as it stands: a particle that is no gas; a liquid and a sediment minority met by the skip; gas on each side of the fit test, with the bound laid by hand at `FRAC_ONE - amount` and one quantum above, sinking and rising; a lighter or heavier majority beyond; a bubble under an AIR cell. "A condensed particle afloat" is gone: 13b can no longer reach it.
  - Stage 14: the two fit-test bound names.
  - `_tally_g2p` restates the blend with S20.
  - New case `g2p_field_at_rest` (14x3): five particles on the still field's four bounds, one carried particle at 917_505 and one in free flight at 917_504.
  - `buoyancy_state` is 28x5 with 12 gas particles added (18 to 29).
  - `advect_state` gains particles 18 (fits to the quantum: gravity) and 19 (misses by one: carried).
  - The header and `buoyancy_state`'s docstring are restated.
- `tests/unit/test_liquid_particle_states.gd`:
  - `particle_states_meet_every_branch`: 11 cases, G2P on 2, 110 branches.
  - `particle_states_g2p_values`: the field case derived by hand: `[2883, -2818, 4126, -1576, 4126, -1576, 4125, -2883, 4125, -2818, 1944, -156, 5, 5]`.
  - `particle_states_buoyancy_values`: 30 particles, the new ones `[1738, 1738, 100, 100, 100, CAP, -3374, -3374, -100, -100, -100, -100]`.
  - `particle_states_advect_values`: 20 particles.
  - Each derivation is in the test's comment.
- `tests/integration/liquids/test_liquid_parity_stages.gd`:
  - The five correction names are gone, and so is `_at_free_surface`.
  - The four minority names now read the fit test ("over a cell it fits" / "it does not fit", "under a cell it fits" / "it does not fit").
  - `check()` prints after the count of differences "(by step: key = n; ...)", through the new `step_of` and `by_step`. Nothing else of `check()` changed.
  - The comments of clause 10 and `seen_in` are restated.
- `tests/integration/liquids/liquid_edge_states.gd`: `buoyancy_at_a_words_ends` was read again. Only its comment was stale: it said the device pushes liquids until Task 16. The comment is changed; the case is not.
- Before any red run, a headless scratch run of `prepare()` (twin only) confirmed the scenes still meet every parity name, including the four re-worded ones (6, 163, 3 and 91 times), and every one of the 110 particle branches.

## TDD evidence

Red headless (before any shader or solver change), 22:25:34 to 22:35:24:
- Command: `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd`.
- Result: 1036 run, 1034 passed, 2 failed: `gpu_push_words_layout` (word 12 read 32768, named `density_stiffness_q`) and `liquid_constants_pinned` ("the stiffness held true").
- No warning, no script error. The wrapper's last line: `godot_safe: no script error (Godot's exit status 1).`
- `particle_states_meet_every_branch` passed in that run, not failed. I laid the new states in the same edit as the re-counted list, so the run met both at once.
- To show it red as Step 2 asks, I held the new particles and the new case out of the fixture and ran the fixture's own tests alone through the wrapper (22:36:25 to 22:36:26), then restored the file (`cmp` equal).
  - `particle_states_meet_every_branch` failed: 10 cases, and "not met" listed the new stage 13 and 13b names.
  - The g2p, buoyancy and advect value tests failed with it.
  - The wrapper's last line: `godot_safe: no script error (Godot's exit status 0).`
  - Log: `particle_states_task16_red.log`.

Red windowed, Vulkan (before any shader change), 22:36:33 to 22:42:44:
- 11 run, 4 passed, 7 failed, no script error.
- `liquid_parity_stages`: 101 differences. By step:
  - stage liq_clear 8, stage liq_p2g 12, stage liq_mass 13, stage liq_density 12, stage liq_normalise 1;
  - **stage liq_divergence 7, stage liq_g2p 5, stage liq_buoyancy 4, stage liq_advect 3**;
  - stage liq_jacobi 9, stage liq_gradient 9, the solve at 1, 2, 3, 39 and 41 sweeps 3 each;
  - stage:liq_buoyancy (the edge) 1, substep 1, "37 of 60 kept, two substeps" 1.
- All four of this task's stages differ. Not met `[]`. Log: `windowed_vulkan_task16_red.log`.

Green headless, on the final text, after the second hash move:
- Unit, 22:52:19 to 22:56:47: 1036 run, 1036 passed, 0 failed. No warning, no script error. Wrapper: `godot_safe: no script error (Godot's exit status 0).`
- Integration (`GODOT_SAFE_TIMEOUT=600`), 22:56:47 to 22:56:48: 11 run, 1 passed, 0 failed, 10 skipped. Wrapper: `godot_safe: no script error (Godot's exit status 0).`
- An earlier green unit run on the first include text (22:45:37 to 22:50:27) also gave 1036 of 1036. The include was then re-wrapped (one over-long comment line), the hash lines moved again, and both gates were run again (the figures above).

## Windowed outcome (Vulkan 22:58:27 to 23:02:09, Metal 23:04:16 to 23:07:59)

Both drivers: 11 run, 3 passed, 8 failed, 0 skipped. `godot_safe: no script error`. No new crash report in DiagnosticReports (the newest is still 2026-12-16).

`liquid_parity_stages`: FAIL, 81 differences, the same on both drivers. By step:
- stage liq_clear 8, stage liq_p2g 12, stage liq_normalise 1, stage liq_mass 13, stage liq_density 12;
- stage liq_jacobi 9, stage liq_gradient 9, the solve at 1, 2, 3, 39 and 41 sweeps 3 each;
- substep 1 (the edge `gravity_after_a_load`), "37 of 60 kept, two substeps" 1.

Not met `[]`; 57 of the 110 particle branches are met on the first inputs too. The `driver` lines are the base's five, word for word. The first listed is `golden_tick_5, stage liq_clear: cell_sub_condensed[364]: twin 0, gpu 262144`.

Each failing test's line and the first array it names (both drivers):
- `liquid_parity_tick`: driver `golden_tick_5: substep 0: cell_start[41]: twin 5, gpu 6`.
- `liquid_gpu_driver`: 10 differences, `the live count's law, 1 call(s): particles[48]: twin 222035, gpu 190781`.
- `liquid_parity_readback`: 59 differences (61 at the base), `golden_tick_5 after 1 substep(s), the state after the readback: cell_sub_condensed[508]: twin 349525, gpu 349526`.
- `liquid_parity_apply`: 39 differences, `case merge_cascade, liq_merge_split: live: twin 58, gpu 57` (as at the base).
- `liquid_parity_boundary`: 489 differences (509 at the base), `golden, tick 1, the state: cell_sub_condensed[364]: twin 262144, gpu 0`.
- `liquid_lost_read`: 38 differences, `an upload behind the loss: the tick's readback: equal; the state after it: cell_sub_condensed[1228]: twin 349525, gpu 218453`.
- `liquid_scenarios_gpu`: 34 clauses failed, the first `fill: UNMET, the rest: [particles moving, the largest speed] at the hash point of tick 79: expected [140, 41424], got [33, 5811]`.

Step 4's expectations:
- Both headless gates clean: holds.
- The tally has no key `stage liq_divergence`, `stage liq_g2p`, `stage liq_buoyancy` or `stage liq_advect`: holds on both drivers.
- No key for a stage that was equal at the base (`liq_cell_lists`, `liq_wall_zero`, `liq_save_vel`, `liq_gravity`, `liq_extrapolate`, `liq_viscosity`, `liq_surface`): holds.
- The remaining keys are among those allowed: 16b's stages, 16c's stages and solve counts, and the whole-substep forms. Holds.
- Clause 10's `liq_g2p`, `liq_buoyancy` and `liq_advect` lines, their stale-slot forms included, are gone: holds (no such key).
- Clause 11 holds `liq_mass` alone: holds (no `liq_g2p`, `liq_buoyancy` or `liq_advect` key at all).
- "Not met" is `[]`: holds.
- The edge `buoyancy_at_a_words_ends` is equal: holds (the key `stage:liq_buoyancy` is gone).
- `liquid_parity_tick`, `liquid_gpu_driver`, `liquid_parity_readback`, `liquid_parity_apply`, `liquid_parity_boundary` and `liquid_lost_read` still FAIL: holds. Each first difference names 16b's sums (`cell_sub_condensed`), the driver's list (Task 20), a particle word after whole substeps, or the apply's merge as at the base. None names stage 7, 13, 13b or 14 alone. "By 14b and the boundary's walk alone" is not claimed, as the context says.
- `liquid_scenarios_gpu` leaves the passing list: holds (FAIL on both drivers; nothing in it was changed).
- `rb_obstacle_mask_blocks_liquid`, `liquid_gpu_smoke` and `liquid_table_refused` PASS on both drivers: holds.
- The two drivers agree but for timings: holds. Eight lines are identical word for word. `liquid_parity_tick`, `liquid_parity_readback` and `liquid_parity_apply` differ only in the "mean/max ... us" figures and the printed load averages; with those masked, all eleven are equal.

## Every command that ran Godot (start and end from `date`)

1. 22:24:50 to 22:25:20: `tests/godot_safe.sh --path . --headless --script <scratch>/seen_probe.gd` (twin-only check of the parity names; no `-d`).
2. 22:25:24 to 22:25:31: `godot --headless --import --path .`.
3. 22:25:34 to 22:35:24: the unit suite, red.
4. 22:36:25 to 22:36:26: `tests/godot_safe.sh --path . --headless -d --script <scratch>/states_probe.gd`, the fixture's tests alone, red.
5. 22:36:33 to 22:42:44: windowed, Vulkan, red.
6. 22:44:57 to 22:44:58: import.
7. 22:45:02 to 22:45:04: `tests/godot_safe.sh --path . --headless -d --script <scratch>/guard_probe.gd` (the static guards alone, for the hash line).
8. 22:45:32 to 22:45:34: import.
9. 22:45:37 to 22:50:27: the unit suite.
10. 22:52:05 to 22:52:10: import and the guard probe again, after the re-wrap.
11. 22:52:14 to 22:52:16: import.
12. 22:52:19 to 22:56:47: the unit suite.
13. 22:56:47 to 22:56:48: the integration runner, headless.
14. 22:58:27 to 23:02:09: windowed, Vulkan.
15. 23:04:16 to 23:07:59: windowed, Metal.

Every `-d` run went through the wrapper. The probe lock was absent before each. At most one Godot process of mine was alive at any time: every run was sequential, and the background runs were awaited by their completion notice.

## Files changed

51 paths in the commit:
- `src/liquids/` `liquid_constants.gd`, `liquid_gpu_frame.gd`, `liquid_math.gd` and `twin/stage_divergence.gd`;
- the 28 `.glsl` stages and `liquid_grid.glslinc`;
- `tests/integration/liquids/` `liquid_edge_states.gd`, `liquid_parity_scenes.gd`, `liquid_particle_states.gd` and `test_liquid_parity_stages.gd`;
- `tests/unit/` `shader_fixtures/routines_only.glsl`, `test_liquid_constants.gd`, `test_liquid_gpu_frame.gd`, `test_liquid_math.gd`, `test_liquid_particle_states.gd` and `test_liquid_scenarios.gd`;
- the 8 record files under `tests/perf/liquids/settling/logs/device/`.

`git diff --stat 0e537d8 -- src/liquids/twin`: `src/liquids/twin/stage_divergence.gd | 6 +++---`, one file, comment lines only (the one header). `tests/COVERAGE.md` is not edited.

## Self-review findings

- No `@warning_ignore` in any changed file.
- No comment still states the correction, the stiffness constant or the full support test as in force. I grepped for `DENSITY_STIFFNESS_Q`, `density_stiffness`, "correction", "full cell", "is full" and "Task 16" across `src/` and the touched tests.
- Every hash line was moved; no old hash remains under `src/` or `tests/`.
- Nothing staged beyond the task's files, `project.godot` excluded.
- Test output is clean: no warning or script error in either headless gate.
- The re-read rule (R165) holds:
  - in `g2p`, `blends` (which reads the amount) runs before the two stores;
  - in `buoyancy`, `rests_in_medium` runs before the store;
  - in `advect`, every read precedes the stores;
  - no stage stores the amount.
- Found and fixed before the commit:
  - an over-long line in the include's header, which cost a second hash move and a second unit run;
  - a missing "=" in my first edit of `test_liquid_math.gd`'s comment;
  - a stray "-" in a fixture comment;
  - a wrong Break note in `particle_states_buoyancy_values`, rewritten to what the cases show.

## Concerns

1. The context file expected the `liquid_math.glslinc` include to leave `liq_divergence.glsl`. It cannot, because the grid include's always-compiled `stencil` calls `mul_shr`. It stays; the stage's header says why.
2. `particle_states_meet_every_branch` was not red in the full red suite, because the states were laid in the same edit as the re-counted list. Its red is shown by a focused run with the new particles held out (`particle_states_task16_red.log`) instead.
3. Comment-only edits outside the brief's file list (each keeps a sentence from stating the correction as in force): `src/liquids/liquid_math.gd`, `tests/unit/test_liquid_math.gd`, `tests/unit/test_liquid_scenarios.gd` and `tests/integration/liquids/liquid_parity_scenes.gd`.
4. The committed records are about 2.3 MB: the two unit logs are about 660 KB each, as `engine48/unit.log` was, and three windowed logs plus the headless integration log.
5. One short line remains in the include's push-block paragraph ("// the twin's switch of"). It is cosmetic and was left rather than move the hash lines a third time.

Processes stopped: none.
