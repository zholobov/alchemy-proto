# The windowed integration runner after the settling plan's Task 16 (2026-12-22)

Task 16 ports to the device stage 7 without the density correction, the support's fit test in the grid include (so stages 13, 13b and 14 read it, and stage 3b too, whose law stays Task 16b's), stage 13b for gas alone and S20 in stage 13; the push block's word 12 is `reserved_12`, 0, and `LiquidConstants.DENSITY_STIFFNESS_Q` is gone. Read against the baseline `../engine48/windowed_db36dd6.md` (commit `db36dd6`; nothing under `src/`, `tests/integration/` or the shader fixtures changed between it and this task's base `0e537d8`).

Every run went through `tests/godot_safe.sh` under `-d`, one window at a time, stdin from `/dev/null`; no new crash report.

- Red, before any shader or solver change (the tests of Step 1 in place), Vulkan: `tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd`, 22:36:33 to 22:42:44, log `windowed_vulkan_task16_red.log`.
- Vulkan, the task's tree: the same command, 22:58:27 to 23:02:09, log `windowed_vulkan_task16.log`.
- Metal, the task's tree: the same without the driver flag, 23:04:16 to 23:07:59, log `windowed_metal_task16.log`.

Headless, the task's tree: `unit_task16.log` (1036 run, 1036 passed, no script error, no warning) and `integration_task16.log` (11 run, 1 passed, 0 failed, 10 skipped). The red headless run is `unit_task16_red.log` (1036 run, 2 failed: `gpu_push_words_layout`, `liquid_constants_pinned`; no script error, no warning), and `particle_states_task16_red.log` is the fixture's own tests run alone with its new particles held out (`particle_states_meet_every_branch` red on the re-counted list).

| test | base (both) | red, Vulkan | Vulkan | Metal |
| --- | --- | --- | --- | --- |
| rb_obstacle_mask_blocks_liquid | PASS | PASS | PASS | PASS |
| liquid_gpu_smoke | PASS | PASS | PASS | PASS |
| liquid_table_refused | PASS | PASS | PASS | PASS |
| liquid_parity_stages | FAIL | FAIL | FAIL | FAIL |
| liquid_parity_tick | FAIL | FAIL | FAIL | FAIL |
| liquid_gpu_driver | FAIL | FAIL | FAIL | FAIL |
| liquid_parity_readback | FAIL | FAIL | FAIL | FAIL |
| liquid_parity_apply | FAIL | FAIL | FAIL | FAIL |
| liquid_parity_boundary | FAIL | FAIL | FAIL | FAIL |
| liquid_lost_read | FAIL | FAIL | FAIL | FAIL |
| liquid_scenarios_gpu | PASS | PASS | FAIL | FAIL |

Totals: base and red 11 run, 4 passed, 7 failed; the task's tree 11 run, 3 passed, 8 failed, on both drivers.

## The stage parity's differences by step

The test's message counts its differences by step since this task (`by_step`: the text of a line between its first ", " and the first ": " after it). The base's line had no such count; the red run is the base's device under this task's tests.

| step | red, Vulkan | Vulkan and Metal |
| --- | --- | --- |
| stage liq_clear | 8 | 8 |
| stage liq_p2g | 12 | 12 |
| stage liq_normalise | 1 | 1 |
| stage liq_mass | 13 | 13 |
| stage liq_density | 12 | 12 |
| stage liq_divergence | 7 | none |
| stage liq_jacobi | 9 | 9 |
| stage liq_gradient | 9 | 9 |
| the solve at 1, 2, 3, 39 and 41 sweeps, twice | 3 each | 3 each |
| stage liq_g2p | 5 | none |
| stage liq_buoyancy | 4 | none |
| stage liq_advect | 3 | none |
| stage:liq_buoyancy (the edge `buoyancy_at_a_words_ends`) | 1 | none |
| substep (the edge `gravity_after_a_load`) | 1 | 1 |
| 37 of 60 kept, two substeps (clause 10's whole-substep form) | 1 | 1 |
| total | 101 | 81 |

Every key left belongs to Tasks 16b (stages 1, 3, 3b, 3c) and 16c (stages 8 and 9, the solve at other counts) or is a whole-substep form, which 14b and both of those tasks reach. No key names a stage that was equal at the base. The `driver` lines are the base's five, word for word (the twin's driver runs `LiqSettle`, the fixture's list does not: Task 20). "Not met" is `[]` on both drivers (the particle stages' 110 branches on their cases); 57 of the 110 are met on the scenes' first inputs as well.

The first eight listed (both drivers): `golden_tick_5, stage liq_clear: cell_sub_condensed[364]: twin 0, gpu 262144`, then on the same scene `stage liq_p2g: cell_sub_condensed[364]`, `stage liq_mass: cell_mass_lo[56]`, `stage liq_density: cell_mass_lo[56]`, and `fill_pouring` with the same four (the base's fifth line, `golden_tick_5, stage liq_divergence: div[168]: twin -77600, gpu -65312`, is gone).

## Each failing test's first difference (both drivers, word for word)

- `liquid_parity_stages`: above.
- `liquid_parity_tick`: its `driver` lines, the first `golden_tick_5: substep 0: cell_start[41]: twin 5, gpu 6` (as at the base).
- `liquid_gpu_driver`: 10 differences, the first `the live count's law, 1 call(s): particles[48]: twin 222035, gpu 190781` (the base: `gpu 197522`).
- `liquid_parity_readback`: 59 differences (base 61), the first `golden_tick_5 after 1 substep(s), the state after the readback: cell_sub_condensed[508]: twin 349525, gpu 349526` (the base's first, `vel_y[152]: twin 0, gpu 5683`, is gone).
- `liquid_parity_apply`: 39 differences, the first `case merge_cascade, liq_merge_split: live: twin 58, gpu 57` (as at the base).
- `liquid_parity_boundary`: 489 differences (base 509), the first `golden, tick 1, the state: cell_sub_condensed[364]: twin 262144, gpu 0` (as at the base).
- `liquid_lost_read`: 38 differences, the first `an upload behind the loss: the tick's readback: equal; the state after it: cell_sub_condensed[1228]: twin 349525, gpu 218453` (the base: `the tick's readback: slot_count[608]: twin 10, gpu 8`).
- `liquid_scenarios_gpu`: 34 clauses fail, the first `fill: UNMET, the rest: [particles moving, the largest speed] at the hash point of tick 79: expected [140, 41424], got [33, 5811]`. Its `GOLDEN_96_*` figures are the device's own, taken before the settling design; the device's stages change here, and its pins are re-taken in Task 20 and by no task before.

The first array each names is one of stage 1's or stage 3's sums (`cell_sub_condensed`, 16b's), the driver's list (Task 20), a particle word after whole substeps, or the apply's merge (as at the base); none names stage 7, 13, 13b or 14 alone. That these tests differ by stage 14b and the boundary's walk alone cannot be claimed before 16b and 16c.

## The two drivers

Every test's line is the same on both drivers once the timings ("mean ... us", "max ... us") and the load averages are masked: eight identical word for word, and `liquid_parity_tick`, `liquid_parity_readback` and `liquid_parity_apply` differing only in those.
