# The windowed integration runner on Godot 4.8, before the device tasks (2026-12-22)

Run by the controller on commit `db36dd6` (the twin on the settling design's laws with amendments 1 and 2; the device on the laws before them), through `tests/godot_safe.sh` under `-d`, one window each:

- Vulkan: `tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd`, 20:37:34 to 20:41:36, log `windowed_vulkan_db36dd6.log`.
- Metal: the same without the driver flag, 20:41:49 to 20:45:45, log `windowed_metal_db36dd6.log`.

Both: 11 run, 4 passed, 7 failed, 0 skipped; `godot_safe: no script error`; no new crash report.

| test | Vulkan | Metal |
| --- | --- | --- |
| rb_obstacle_mask_blocks_liquid | PASS | PASS |
| liquid_gpu_smoke | PASS | PASS |
| liquid_table_refused | PASS | PASS |
| liquid_parity_stages | FAIL | FAIL |
| liquid_parity_tick | FAIL | FAIL |
| liquid_gpu_driver | FAIL | FAIL |
| liquid_parity_readback | FAIL | FAIL |
| liquid_parity_apply | FAIL | FAIL |
| liquid_parity_boundary | FAIL | FAIL |
| liquid_lost_read | FAIL | FAIL |
| liquid_scenarios_gpu | PASS | PASS |

The seven failing tests compare the device with the twin. This is the window the settling plan names (its Global Constraints, "The window between the twin and the device"; ruling R172): from Task 14's commit to Task 20's the twin runs the new laws and the device the old ones, so the windowed runner is knowingly unequal and the two headless commands are the gate. `liquid_scenarios_gpu` passes: the twelve 96x72 scenes hold their committed hashes on the device on both drivers, the device's stages being unchanged.

The two drivers agree: four of the seven failure lines are identical word for word (`liquid_parity_stages`, `liquid_gpu_driver`, `liquid_parity_boundary`, `liquid_lost_read`), and the other three (`liquid_parity_tick`, `liquid_parity_readback`, `liquid_parity_apply`) differ only in the timings they print (the first differing character of each is inside a "mean ... us" figure).

Where the device first leaves the twin, from `liquid_parity_stages` (both drivers): 99 differences, the first `golden_tick_5, stage liq_clear: cell_sub_condensed[364]: twin 0, gpu 262144` (a field the device does not fill yet); the driver's lines begin `golden_tick_5: substep 0: cell_start[41]: twin 5, gpu 6`. These lines are the base Task 16 and Task 16b read their "first differing stage" against.

The GPU exactness probe on Godot 4.8 is `gpu_integer.log` here (2026-12-16).
