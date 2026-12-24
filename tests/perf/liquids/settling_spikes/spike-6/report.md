# Spike 6: the flat settle stage on the device, held to the twin and timed

The brief is `brief.md`. The work was done on 2026-12-24 from 14:41 to about 15:10, in the scratch worktree `/private/tmp/claude-501/s/920716249564/scratchpad/spike5` (detached at `079f573`, with spike 5's change). The worktree's whole change is `spike.diff`. The runners are in `tools/`, every log in `logs/`, and the steps with their times in `logs/running-log.md`. Nothing was committed, staged or pushed, and no file of the main repository changed outside this folder.

Driver lines as the logs print them: **"Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max"** and **"Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)"**.

## 1. The answer

**Yes, the flat stage fits the device, and the device equals the twin bit for bit.** Every part of `LiqSettleFlat` under F9 and under F9 + `loudx` runs as one invocation a pair (the plan) and one invocation a particle (the apply), and every loop has a fixed bound. The device differs from the twin by 0 words in every check: each phase and the stage whole on 197 states (poured at tick 57, fill at tick 52, two crowds and the 193 settle states), under both arms, on both drivers, each run twice. The whole scenes poured (both arms), wash, fill and laid_scaled also agree at every tick's hash point, on both drivers. A mutation turned the check red (80 words).

**What it costs.** On the heavy substep (poured, tick 57) the four settle phases take about 1.5 ms where the tree's stage takes 29.8 ms, about 19 times less. A whole tick of poured has a mean of 30 ms and a longest of 50 ms, where the tree's has 96 ms and 349 ms. With the flat stage no call of poured, wash or fill reaches 100 ms. Once the flat stage is in, the four rebuilds of the cell lists (about 2.1 ms by dispatch) cost more than the settle stage itself.

All figures are in ms, given as the least and the middle of three takes in one session, on a load of 1.6 to 2.7. The two laws alternated within each take.

| measure | law | Vulkan 1.2.357 | Metal 4.0 |
| --- | --- | --- | --- |
| poured, tick 57: the four settle phases, dispatch by dispatch (lists not counted) | tree | 29.79 / 29.81 (record 37.1) | 29.70 / 29.82 (record 37.8) |
| | flat F9 (plan + apply) | 1.53 / 1.56 | 1.48 / 1.53 |
| | flat F9 + `loudx` | 1.51 / 1.55 | 1.53 / 1.57 |
| poured, tick 57: the stage whole as one submission, lists included | tree / F9 / F9 + `loudx` | 30.73 / 2.01 / 2.09 (least) | 30.74 / 2.00 / 2.05 (least) |
| poured, tick 57: one whole substep as one submission (T4) | tree / F9 / F9 + `loudx` | 32.45 / 3.78 / 3.87 (least) | 32.43 / 3.81 / 3.80 (least) |
| poured, the whole tick (a call of 12 substeps, 159 calls): mean / longest / calls at or over 100 ms | tree | 95.8 / 348.8 / 82 (record 96.0 / 352.2 / 81) | 95.6 / 347.8 / 81 |
| | flat F9 | 30.5 / 50.4 / 0 | 30.0 / 49.8 / 0 |
| | flat F9 + `loudx` | 21.3 / 51.1 / 0 | 20.7 / 50.5 / 0 |
| **does the device equal the twin?** | F9 and F9 + `loudx` | **yes, 0 words** | **yes, 0 words** |

The whole-tick rows compare scenes, not states. The two laws run different courses and sleep at different times: of poured's 1 908 substeps, 1 266 ran under the tree's law, 1 471 under F9 and 986 under F9 + `loudx`.

## 2. What was built (all in the worktree; `spike.diff`)

- **`src/shaders/liquids/liq_flat_plan.glsl`** (new) is the plan pass, `LiqSettleFlat._plan` under F9. It uses one invocation a node, 16 by 16 a group over the nodes as `liq_settle` does, and `part` is the phase. The invocation whose cell is the pair's `a` plans that pair. The file binds 13 buffers: the scalars, `particles` (read only), `cell_start`, `cell_particles`, `obstacle`, `type`, `p`, `fill_all`, `dominant`, `substance_density`, `substance_viscosity`, `driver` and `flat_orders`. It writes the order words of its own two cells' particles and nothing else. The same text compiled with `FLAT_LOUDX` defined is the arm F9 + `loudx` (the frame inserts `#define FLAT_LOUDX` after the `#version` line and builds a second pipeline, `liq_flat_plan_x`).
- **`src/shaders/liquids/liq_flat_apply.glsl`** (new) is the apply pass, `LiqSettleFlat._apply`. It runs one invocation a particle slot under `sc.live`, 64 a group, and `part` is the phase. It binds the scalars, `particles`, `changed`, `driver` and `flat_orders`. It reads its own order words and its own particle words. It writes its own words through the grid include's `set_particle`, so a changed motion word sets the changed flag as the twin's `set_particle` does. Then it clears its op word, which is what the twin's `_op.fill(0)` a phase does.
- **The order words** are a buffer of their own, `flat_orders`, six words a particle slot. It is added to `LiquidGpuFrame.non_state_rows`, is zero at setup, and is never uploaded or read back. The six words are: [0] the op word, [1] the share's amount, [2] its energy, [3] and [4] its two solute parts, and [5] the holder's gain. The op word holds the twin's seven `OP_` bits in bits 0 to 6. Above them are two marks the plan writes for its own later reads: bit 7 is `OP_OUT` (the particle takes no part, S4), and bits 8 to 15 hold the particle's class index into the pair's classes. The gather's second walk writes both marks, so the later walks repeat neither the flight test nor the class search. The apply masks these bits off.
- **`src/liquids/liquid_dispatch_plan.gd`** gains three stage files: `liq_flat_plan`, `liq_flat_plan_x` and `liq_flat_apply`. It also gains names for `run_stage`:
  - `liq_flat_plan_<p>`, `liq_flatx_plan_<p>` and `liq_flat_apply_<p>`, one dispatch each;
  - `liq_flat_<p>` and `liq_flatx_<p>`, a phase whole: the five dispatches of `liq_cell_lists`, then the plan, then the apply;
  - `liq_flat` and `liq_flatx`, the stage whole, which is the four phases in order.

  The switch is in `substep_rows`: when `LiqSpike.on("flat")` holds, the substep runs `liq_flat` in place of `liq_settle`, or `liq_flatx` when `loudx` is also on. The solver forms its rows at setup, so the arm in force at setup decides. **`src/liquids/liquid_gpu_frame.gd`** gains the buffer and the variant compile.
- **Dispatches.** A phase is 7 dispatches (5 for the lists, 1 plan, 1 apply), so a substep's settle stage is 28. The tree's stage is 6 a phase and 24 a substep.
- **The bound of every loop.**
  - A walk of a cell's run runs to `run_count`, which is at most the pool's slots.
  - A loop over classes runs to `n_cls`, which is at most `FLAT_CLASSES` = 24. A pair's classes are densities of distinct substances, so there are at most `sub_cap` of them. The registry has 19 substances, and the parity runner checks that every table it ran stays within 24.
  - The search that inserts a class runs to `n_cls`. The class pairs of the exchanges number n(n-1)/2. The rounds of an exchange run to `ROUNDS` = 3.
  - No loop has a bound that could end a walk early. The apply has no loop.
- **Taken from `liq_settle.glsl`, the same text:** `guard_open`, `slope_of`, `held_to`, the compression part of `optimum`, `paces`, `paced_amount`, `sink_gain`, `xshare_amount`, `in_flight` and `speeds`. From the includes it uses the two-word arithmetic, `mul_div_u` and `div_oriented64` (`liquid_math`); `cell_of_particle`, `carried_below`, `idle` and `set_particle` (`liquid_grid`); `same_key` (`liquid_readback`); `run_first`, `run_count` and `run_particle` (`liquid_apply`); and the settle constants (`liquid_settle`).
- **New text, the law's own steps:**
  - `slope_flat` forms the slope of S6 from the plan's class sums as they stand after the earlier transfers, as the twin's `LiqSettlePotential.slope` does on its arrays. The tree's stage forms it by a scan instead.
  - `optimum_flat` is S13's optimum on those sums.
  - `gain_flat` is S18's medium and gain. A class's amount over the pair does not change while the plan moves it, so the totals come from the sums.
  - `deliver`, `is_crosser` and `write_delivery` are the twin's `_deliver` and `_write` under F9.

## 3. Exactness

The counts below are words that differ over every array of the state's buffer list, the scalars and the changed flag. Before the device ran, the cell lists were rebuilt in the same way on both sides.

1. **Phase by phase and the stage whole** (`tools/flat_parity.gd`). Each run covers 197 cases with 5 stage runs each, 985 runs in all. The twin changed particle words in about 350 of them (6 511 to 7 309 words), so the checks do not compare states the stage leaves alone.

   | log | arm, driver | states | differing words | the same check run twice |
   | --- | --- | --- | --- | --- |
   | `p2_all_f9_vulkan` | F9, Vulkan | poured 57 and fill 52 (reached by the device under the arm), crowd 64 and 256, 193 settle states | 0 | 0 differences |
   | `p3_all_f9x_vulkan` | F9 + `loudx`, Vulkan | the same | 0 | 0 |
   | `p4_all_f9_vulkan` | F9, Vulkan | the same | 0 | not run twice |
   | `p6_tree_f9_vulkan`, `p7_tree_f9x_vulkan` | F9 and F9 + `loudx`, Vulkan | poured 57 (478 live) and fill 52 (284 live), reached under the tree's law: the T1 states | 0, 0 | 0, 0 |
   | `p8_all_f9_metal`, `p9_all_f9x_metal` | F9 and F9 + `loudx`, Metal | tree-course poured and fill, both crowds, the 193 states | 0, 0 | 0, 0 |

   T3's runs also compared phase 0 with the twin (`LiquidParity.compare`). The device was "equal" for the crowds of 64, 128, 256, 512 and 1 200, both as laid and scaled, on both drivers.
2. **Whole scenes** (`tools/scene_hashes.gd`, compared with `tools/compare_hashes.py`). The device ran with the flat stage in its substep; the twin's `LiquidTwinSolver` ran under the same `LIQ_SPIKE`. At every tick's hash point both the full hash (world, solver and bridge) and the solver state's hash agree. Differing ticks:
   - poured, F9, 160 ticks: 0 on Vulkan, 0 on Metal;
   - poured, F9 + `loudx`, 160 ticks: 0 and 0;
   - wash, F9, 60 ticks: 0 and 0;
   - fill, F9, 80 ticks: 0 and 0;
   - laid_scaled, F9, 130 ticks: 0 and 0.

   As a cross-check, T2's flat runs end on the same hashes as these device runs. On the twin these runs took 124 to 266 s; on the device, 10 to 19 s.
3. **Both drivers.** The driver lines are quoted at the head of this report, and every log carries its own.
4. **The mutation** (`p5_mutation_vulkan`). The receiver's comparison in the plan, `held < under`, was turned to `held <= under`, so a tie goes to the last receiver and not the first. The check went red: 80 differing words in 30 stage runs, all on settle states such as `pressed_100_40` (particle 9 word 6: twin 165 760, gpu 131 072). Poured and fill stayed at 0 because no tie occurs on them. The line was put back, and `cmp` against the backup shows the file equal.
5. **Thread order.** Every check of p2, p3 and p6 to p9 was run twice, and the second run's words equal the first's (0 differences).

## 4. The times

Each timing run went through `tools/run_timed.sh`, as Task 20b's chain did. It waits for a young lock of record, waits for a quiet machine (`wait_quiet.sh` at 5, which was quiet at the first poll every time), writes the lock, runs, then removes the lock. Each run is a wall time of `run_stage`: record, submit, wait. The laws alternated within each take, three takes each.

**T1, the heavy substep** (`tools/t1_settle.gd`). The scene ran on the device under the tree's law to the tick's hash point. Each take uploaded that state, ran the stages before the settle stage one by one, then ran one law's settle stage phase by phase, then `liq_surface`. Then the same input was uploaded again and the law's stage was run whole as one submission.

| state, driver, load | law | four phases: least / middle | plan / apply (middle) | by phase, middle take | lists before the 4 phases | stage whole, one submission |
| --- | --- | --- | --- | --- | --- | --- |
| poured 57, Vulkan, 1.6 to 1.8 | tree | 29.79 / 29.81 | n/a | 12.26, 10.21, 6.53, 0.80 | 2.21 / 2.26 | 30.73 / 30.78 |
| | F9 | 1.53 / 1.56 | 0.99 / 0.58 | 0.25+0.15, 0.23+0.14, 0.28+0.14, 0.24+0.13 | 2.12 / 2.20 | 2.01 / 2.04 |
| | F9 + `loudx` | 1.51 / 1.55 | 0.97 / 0.58 | 0.28+0.13 ... (log) | 1.99 / 2.08 | 2.09 / 2.09 |
| poured 57, Metal, 2.6 | tree | 29.70 / 29.82 | n/a | 12.19, 10.20, 6.52, 0.78 | 2.13 / 2.15 | 30.74 / 30.75 |
| | F9 | 1.48 / 1.53 | 0.97 / 0.59 | 0.22+0.13, 0.21+0.15, 0.23+0.17, 0.27+0.14 | 1.94 / 1.96 | 2.00 / 2.01 |
| | F9 + `loudx` | 1.53 / 1.57 | 0.98 / 0.60 | 0.23+0.14, 0.21+0.18, 0.23+0.13, 0.30+0.15 | 1.93 / 1.97 | 2.05 / 2.05 |
| fill 52, Vulkan, 1.7 to 2.1 | tree | 1.93 / 1.94 | n/a | 0.76, 0.61, 0.20, 0.36 | 2.01 / 2.05 | 2.98 / 2.98 |
| | F9 | 1.34 / 1.35 | 0.77 / 0.57 | 0.22+0.13, 0.22+0.14, 0.15+0.15, 0.17+0.14 | 2.05 / 2.06 | 1.90 / 1.90 |
| | F9 + `loudx` | 1.31 / 1.40 | 0.81 / 0.57 | (log) | 2.09 / 2.10 | 1.87 / 1.90 |
| fill 52, Metal, 2.4 | tree | 1.86 / 1.96 | n/a | 0.71, 0.71, 0.18, 0.35 | 2.07 / 2.11 | 2.93 / 2.95 |
| | F9 | 1.35 / 1.42 | 0.84 / 0.59 | 0.19+0.19, 0.25+0.14, 0.19+0.15, 0.23+0.13 | 1.97 / 2.03 | 1.84 / 1.84 |
| | F9 + `loudx` | 1.28 / 1.30 | 0.79 / 0.52 | 0.17+0.13, 0.27+0.10, 0.19+0.12, 0.17+0.16 | 1.98 / 2.06 | 1.86 / 1.86 |

The tree's stage in this session measured 29.8 ms on poured 57, against the record's 37.1 ms on Vulkan and 37.8 ms on Metal. The state is the same (478 live particles); why it is lower today was not looked into.

The flat stage's dispatches, 0.13 to 0.30 ms each, sit close to what one `run_stage` costs with nearly no work. The apply over 478 particles reads 0.13 to 0.17 ms. That is an inference from these figures, not a measurement of the floor, and no GPU timestamps were taken. On fill the tree's stage is already cheap, and the flat stage gains about 0.6 ms dispatch by dispatch and about 1.1 ms as one submission.

**T2, the whole tick** (`tools/t2_submissions.gd`, `submissions`' way: one call of twelve substeps a tick, the longest and the mean of record, submit and wait). One run each, the laws alternating within each scene. **The laws run different courses, so this compares scenes, not states.**

| scene, law | Vulkan: longest (tick) / mean / calls at or over 100 ms | Metal: the same | substeps [run, skipped] |
| --- | --- | --- | --- |
| poured, tree | 348.8 (58) / 95.8 / 82 | 347.8 (58) / 95.6 / 81 | 1 266, 642 |
| poured, F9 | 50.4 (50) / 30.5 / 0 | 49.8 (43) / 30.0 / 0 | 1 471, 437 |
| poured, F9 + `loudx` | 51.1 (36) / 21.3 / 0 | 50.5 (53) / 20.7 / 0 | 986, 922 |
| wash, tree | 75.1 (41) / 46.7 / 0 | 77.1 (41) / 46.3 / 0 | 708, 0 |
| wash, F9 | 55.6 (37) / 39.2 / 0 | 49.1 (39) / 38.0 / 0 | 708, 0 |
| fill, tree | 56.4 (34) / 38.5 / 0 | 55.3 (35) / 38.3 / 0 | 796, 152 |
| fill, F9 | 61.1 (32) / 34.0 / 0 | 48.9 (37) / 32.6 / 0 | 765, 183 |

The record with the tree's stage, on Vulkan: poured 96.0 mean and 352.2 longest, wash 70.3 longest, fill 57.2 longest. On Metal, Task 20b's record runs gave poured 355.4 and 355.5 longest and wash 78.3 and 77.8. The longest whole tick, boundary included, was 398.7 ms for poured under the tree's law, 122.5 under F9 and 116.0 under F9 + `loudx` (Vulkan).

**T3, the crowd** (`tools/t3_crowd.gd`, phase 0). The crowd is one cell of n slivers, crowd_scale's draw, built after the twin's stages 1 to 14 with the lists rebuilt on the CPU. Three takes each.

- **As laid** (crowd_scale's form, `t3_vulkan` and `t3_metal`). Below 1 200 slivers the cell is under-full, so the tree's stage is cheap there too.

  | n | flat plan + apply, Vulkan | Metal | flat phase with its lists, one submission, Vulkan | tree `liq_settle_0`, Vulkan | Metal |
  | --- | --- | --- | --- | --- | --- |
  | 64 | 0.50 / 0.69 | 0.57 / 0.58 | 0.45 / 0.65 | 2.21 / 2.71 | 3.04 / 3.07 |
  | 128 | 0.72 / 1.00 | 0.59 / 0.72 | 0.69 / 1.05 | 3.76 / 6.11 | 3.73 / 3.73 |
  | 256 | 0.98 / 1.02 | 0.90 / 1.01 | 0.96 / 1.03 | 7.28 / 7.30 | 7.24 / 7.25 |
  | 512 | 2.68 / 2.75 | 1.25 / 1.45 | 1.69 / 3.85 | not run | not run |
  | 1 200 (over-full, 1 176 live) | 2.79 / 2.84 | 2.73 / 2.75 | 3.88 / 3.88 | record 44 084.4 (Vulkan), not run | not run |

- **Over-full at every count** (spike 5's `scaled` form: each amount times 1 200 / n, so every cell holds about 1.18 cells; `t3_scaled_vulkan`, `t3_scaled256_tree_vulkan`, `t3_scaled_flat_metal`, `t3_scaled_metal`).

  | n | flat plan + apply, Vulkan | Metal (flat alone) | tree `liq_settle_0`, Vulkan | Metal |
  | --- | --- | --- | --- | --- |
  | 64 | 0.62 / 0.70 | 1.14 / 1.14 | 271.97 / 272.10 | 272.54 / 272.68 |
  | 128 | 0.79 / 0.87 | 1.72 / 1.75 | 812.59 / 812.64 | 812.82 / 812.98 |
  | 256 | 0.88 / 0.93 | 1.41 / 2.89 | 2 122.80 / 2 122.84 (a run of its own) | 2 002.13; doubtful, see below |
  | 512 | 1.57 / 2.31 | 1.83 / 2.78 | not run | not run |
  | 1 200 | 2.80 / 3.00 | 2.67 / 3.03 | (record, as laid: 44 084.4) | not run |

  On Metal the tree's 2-second dispatch at 256 printed "ERROR: timeout waiting for fence" three times (`rendering_device_driver_metal3.cpp:58`, from `LiquidGpuFrame.settle`). The flat plan dispatch that followed it in the same take read 7.2 and 122 ms, very likely the rest of the tree's dispatch. So the Metal tree figure at 256 and that run's flat figure at 256 are not taken. The flat figures on Metal come from `t3_scaled_flat_metal`, a run of the flat stage alone. On Vulkan, too, a flat plan dispatch run right after the tree's 2 s dispatch read 1.72 to 2.50 ms, against 0.73 to 0.76 ms in the run without it.

  The flat stage grows a little over linearly in the crowd (0.6 to 2.8 ms from 63 to 1 176 slivers). The tree's grows roughly with the square: 272, 813 and 2 123 ms for 64, 128 and 256.

**T4, the substep's share** (poured 57).

- **Dispatch by dispatch** (from T1): the stages other than the settle stage sum to 4.38 / 4.43 ms on Vulkan and 4.09 / 4.34 on Metal (the before-settle stages plus `liq_surface`). Computed from these figures, not measured: the tree's four phases are about 82 % of the substep (88 % with their lists), and the flat stage's about 19 % (46 % with the lists).
- **One substep as one submission** (`tools/t4_substep.gd`). Three solvers, each set up under one law, start from the same tick-57 state.

  | law | one substep: Vulkan | Metal | the call of twelve: Vulkan | Metal |
  | --- | --- | --- | --- | --- |
  | tree | 32.45 / 32.46 | 32.43 / 32.48 | 339.64 / 339.90 | 340.28 / 340.44 |
  | F9 | 3.78 / 3.80 | 3.81 / 3.88 | 36.19 / 36.37 | 35.94 / 36.00 |
  | F9 + `loudx` | 3.87 / 3.89 | 3.80 / 3.82 | 36.65 / 36.94 | 36.21 / 36.32 |

  Computed by difference with T1's stage-whole submissions: the settle stage with its lists is about 95 % of a tree substep (30.7 of 32.5) and about half of a flat substep (2.0 of 3.8).

## 5. What resisted the device form

Nothing in the law. No sentence of `LiqSettleFlat` under F9 or F9 + `loudx` needed more than one invocation a pair or a particle within a fixed bound, and none was changed. Four points of form differ from the twin's text, and none changes a result:

- The twin's `_crossers` list is a predicate on the device. A crosser is a live, taking-part particle of the delivery's class that is not passed over and may cross whole (not `no_whole`; in a paced delivery, due), and whose index is under the stopper's, or any index when nothing stopped. The runs are in ascending order, so index order is the walk's order. In the paced exchange the twin's loop over `cross_1` that adds `OP_PAY` is folded into the walk that writes `OP_CROSS`. The orders the twin's `_write`s place between a delivery's walk and its write touch no particle of that predicate. They are of another class, or in the other cell; see the comments in `write_delivery` and `exchanges`.
- The class arrays have a fixed size, `FLAT_CLASSES` = 24. The table has 19 substances.
- The plan's thread reads and writes its own particles' op words with no atomics. It is their one writer in the pass.
- The twin's asserts (two orders for one particle; the change within the receiver's room) have no device form, as the tree's stage drops its asserts.

## 6. What was not done

- No GPU timestamps were taken. Every figure is a wall time of `run_stage`, `run_substeps` or a call, and so includes the record, submit and wait. The per-dispatch figures of the flat stage are near that floor; this is an inference.
- The other switches of `LiqSpike` were not ported to the device (`shuf`, `nodead`, `nopace`, `nox`, `small`, `near`, `loudlevel`, `xchange`, `change1`, `quietchange`, `hold`, `relief`, `relief1`, `twice`, `swap`, `changeroom`, `over`, `over1`), nor were its step counters.
- The scene parity and T2 under F9 + `loudx` were run on poured only, as the brief asks. laid_scaled was not timed in T2.
- T3's tree on the over-full 256 on Metal is doubtful (the fence timeouts above). The tree was not run at 512 or 1 200.
- The worktree's unit suite and static guards were not run. The spike's text would fail some of them: for example, functions are defined in two files of the shader directory (`guard_open`, `slope_of`, `paced_amount` and others), and the dispatch plan's tests count rows and files. These are throwaway forms.
- Two analyzer warnings print in every `-d` run and were left alone: `settle_flat.gd`'s unused parameter `s` of `_over` (spike 5's code), and `t1_settle.gd`'s variable `load`, which shadows a built-in (a runner of this spike, left as it ran).

## 7. Every command that ran Godot, and what was stopped, refused or left running

All runs were from the worktree.

- **The import:** `timeout 300 godot --headless --import --path . < /dev/null` (`logs/import_worktree.log`). It printed one editor error from the shader importer's thread (`is_visible_in_tree`), which is not the solver's compile.
- **Every other run** went through the worktree's `tests/godot_safe.sh`, with `GODOT_SAFE_TIMEOUT` set and an outer `timeout` 60 s longer, under `-d`, with `< /dev/null`:
  - by `tools/run_one.sh`, with no lock:
    - `p1` to `p9` (`flat_parity.gd`). `p1` ran twice; the first run's log, which showed the compile error on the GLSL reserved word `out`, was overwritten by the second.
    - The fifteen `h_*` runs (`scene_hashes.gd`): five twins headless, ten on the device.
    - `try_t2` and `try_t3`, trial runs of the timing runners, not taken as times.
  - by `tools/run_timed.sh`, with the lock of record and the quiet wait:
    - `t1_poured57_vulkan`, `t1_fill52_vulkan`;
    - through `tools/t_chain.sh`: `t2_vulkan`, `t3_vulkan`, `t1_poured57_metal`, `t1_fill52_metal`, `t2_metal`, `t3_metal`;
    - then `t3_scaled_vulkan`, `t3_scaled256_tree_vulkan`, `t3_scaled_metal`, `t3_scaled_flat_metal`, `t4_poured57_vulkan`, `t4_poured57_metal`.
- **Vulkan runs** carried `--rendering-driver vulkan`. Metal runs carried no driver flag, Metal being the default. Each log's driver line was read: "Vulkan 1.2.357" in every `_vulkan` log and "Metal 4.0" in every `_metal` log.
- **Wrapper verdicts:** every run ended "godot_safe: no script error (Godot's exit status 0)". None was stopped by the wrapper or called invalid.
- **Concurrency:** at most two device runs and six Godot processes of this spike ran at once. Each timing run ran alone.
- **Nothing was stopped by hand** and no signal was sent; no command was refused. Nothing is left running: no Godot process of this spike, no wait loop.
- **Crash reports** in `~/Library/Logs/DiagnosticReports`: 0 files and 0 Godot before the first run; 0 and 0 after the last.
- **The lock of record** was written and removed by each timing run and is not present now.
