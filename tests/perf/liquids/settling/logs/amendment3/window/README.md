# The window: the device still runs the old settle stage (amendment 3's plan, Task F6, Step 9)

From Task F6's commit to Task F9's the twin runs the flat law with the size rule S33 and the device still runs the first law's stage (`liq_settle.glsl`) and a boundary apply without S33. The windowed runner therefore compares two laws wherever a substep's settle stage or the boundary's division acts, and those lines are unequal by construction. This is the controller's run of the windowed integration runner on the working tree after Task F6's Part 2a (the law wired in, S33 in the twin and in the apply pack; nothing committed yet), 2026-12-26, 19:44 to 20:19, one window at a time, each through `tests/godot_safe.sh`:

```
tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd   (windowed_vulkan.log)
tests/godot_safe.sh --path . -d --script tests/integration/run_integration_tests.gd                              (windowed_metal.log)
```

| | driver line (the log's line 2) | script errors | totals |
|---|---|---|---|
| `windowed_vulkan.log` | `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` | 0 (`godot_safe: no script error`) | 11 run, 4 passed, 7 failed |
| `windowed_metal.log` | `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)` | 0 (`godot_safe: no script error`) | 11 run, 4 passed, 7 failed |

**No script error on either driver** (the pre-flight ruling R401: the runner stays free of script errors through the window). The same four lines pass and the same seven fail on both drivers, with the same first differences.

## Still passing (4)

`rb_obstacle_mask_blocks_liquid`, `liquid_gpu_smoke`, `liquid_table_refused`, `liquid_scenarios_gpu` (the twelve 96 by 72 scenes hold the device's own committed hashes, which stay the first law's until Task F9 re-pins them from the twin).

## Unequal in the window (7), with the first difference of each

| line | what it compares | the first difference (both drivers) |
|---|---|---|
| `liquid_parity_stages` | every stage of the substep on the device against the twin's | 372 differences, all at the settle stage: `stage liq_settle = 87`, its phases `liq_settle_0` to `_3` and the same over stale slots, and one scene kept over two substeps |
| `liquid_parity_tick` | scenes over a whole tick, the driver's states | the scenes' own figures differ where the settle stage runs (the passage's row, the width box, the edge's figures) |
| `liquid_gpu_driver` | the driver's skip and its words | the pinned words of a run that passes through the settle stage |
| `liquid_parity_readback` | the device's readback against the twin's on 13 scenes | 30 differences, the first: `fill_pouring after 12 substep(s): slot_count[604]: twin 4, gpu 6` |
| `liquid_parity_apply` | the boundary's apply stages on 506 cases | the cases where S33 divides a lone particle on the twin and not on the device |
| `liquid_parity_boundary` | 16 scenes at their hash points | 366 differences, the first: `golden, tick 7, the readback: slot_count[608]: twin 7, gpu 8` and the hash at tick 7 |
| `liquid_lost_read` | the solver's reads lost one at a time | 1 of 36 clause rows: the driver's three reads on a pool that ran and sleeps, `[verdict, run, skipped]` `[1, 44, 4]` on the device for the twin's `[1, 42, 6]` |

Each is of the kind the plan expected (the settle stage's parities, the tick and boundary parities, the driver's pins); `liquid_parity_apply` and `liquid_lost_read` join them through S33 and through a pool's substeps to sleep. They close in Task F8 (the device's stages standalone, S33 in `liq_merge_split.glsl`) and Task F9 (the substep takes them; 11 of 11 again on both drivers).

## The same run on the committed tree (2026-12-26, 22:16 to 22:52)

The run above was made on the working tree after Part 2a, before the replay pins of Part 2b. It was made again on Task F6's commit (`2e12d47`), the same two commands, one window at a time (`final_vulkan.log`, `final_metal.log`):

| | driver line (the log's line 2) | script errors | totals |
|---|---|---|---|
| `final_vulkan.log` | `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` | 0 (`godot_safe: no script error`) | 11 run, 4 passed, 7 failed |
| `final_metal.log` | `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)` | 0 (`godot_safe: no script error`) | 11 run, 4 passed, 7 failed |

The same four lines pass and the same seven are unequal on both drivers, each with the same first difference as in the first run and the same on the two drivers. This is the window's base for Tasks F8 and F9.

## The same run after Task F6's fix round (2026-12-26, 23:39 to 23:59, on `3ef76bf`)

The fix round laid two more states in the apply fixture (`sized_lone_over_a_lighter_majority`, `sized_lone_over_a_denser_majority`), so the windowed apply parity runs 508 cases for 506. The same two commands again, one window at a time (`fix1_vulkan.log`, `fix1_metal.log`):

| | driver line (the log's line 2) | script errors | totals |
|---|---|---|---|
| `fix1_vulkan.log` | `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` | 0 (`godot_safe: no script error`) | 11 run, 4 passed, 7 failed |
| `fix1_metal.log` | `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)` | 0 (`godot_safe: no script error`) | 11 run, 4 passed, 7 failed |

The same four lines pass and the same seven are unequal. With the times taken out, six of the seven lines read word for word as on `2e12d47`, and all seven read the same on the two drivers. The seventh, `liquid_parity_apply`, reads "508 compared" and 511 differences for 508: the one case added to its list is `sized_lone_over_a_denser_majority` (`liq_merge_split = 3`: the twin divides the lone water, the tree's shader has no lone clause yet); `sized_lone_over_a_lighter_majority` is equal, as nothing divides it on either side. Both are expected equal once Task F8 puts S33 into `liq_merge_split.glsl`, and the lighter one is then the state that holds the shader's density test. This is the window's base for Tasks F8 and F9.

## After Task F8 (2026-12-27, the working tree of Task F8's commit)

Task F8 put the flat law's two stages on the device standalone and S33 into `liq_merge_split.glsl`; the substep still runs `liq_settle.glsl`. The same two commands, one window at a time (`../../device/windowed_vulkan_taskF8.log`, `../../device/windowed_metal_taskF8.log`; the full record is `../../device/taskF8.md`): 11 run, 4 passed, 7 failed on each driver, no script error, every line the same on the two drivers but the times.

- Turned equal: `liquid_parity_apply` (508 cases, 0 differences).
- Newly unequal: `liquid_scenarios_gpu`. Its twelve scenes hold the device's own committed hashes, of the first law and of a boundary without S33; with S33 on the device's boundary they move (the record's mutant `nolone`, S33 turned off and nothing else, shows the cause). Task F9 re-pins them from the twin.
- Still unequal, for Task F9: `liquid_parity_stages` (6 differences, clause 1 alone: the substep's `liq_settle` on the scenes; clause 12, the flat stages alone, 0), `liquid_parity_tick` (479), `liquid_gpu_driver`, `liquid_parity_readback`, `liquid_parity_boundary` (350; `lone_into_rest`, the new S33 scene, 0), `liquid_lost_read` (the base's line).

## After Task F9 (2026-12-27): the window is closed

Task F9 put the flat law's stages into the device's substep (`liq_settle_flat`, 28 dispatches; `liq_settle.glsl` left the tree) and re-pinned the twelve 96 by 72 scenes from the twin's replay. The same two commands, one window at a time, on the task's final text (`../../device/windowed_vulkan_taskF9.log`, `../../device/windowed_metal_taskF9.log`; the full record is `../../device/taskF9.md`):

| | driver line (the log's line 2) | script errors | totals |
|---|---|---|---|
| `windowed_vulkan_taskF9.log` | `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` | 0 (`godot_safe: no script error`) | 11 run, 11 passed, 0 failed |
| `windowed_metal_taskF9.log` | `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)` | 0 (`godot_safe: no script error`) | 11 run, 11 passed, 0 failed |

The seven lines the window held unequal are equal on both drivers: `liquid_parity_stages`, `liquid_parity_tick`, `liquid_gpu_driver`, `liquid_parity_readback`, `liquid_parity_boundary`, `liquid_lost_read` (its clause 20 re-pinned to the twin's [1, 42, 6]) and `liquid_scenarios_gpu` (its scenes re-pinned from the twin). The window that opened at Task F6 is closed.
