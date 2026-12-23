# The windowed integration runner after the settling plan's Task 17 (2026-12-23)

Task 17 ports to the device the tick boundary's walk under the size rule: stage `liq_merge_split` transcribes `LiquidApplyPack.merge_split` function for function. Part 0 mends the cell's slivers (`mend_run`), counts (`count_pass`), merges above MERGE_ABOVE and counts again, and stores the splits the two clauses take (`splits_due`, by `divides_at`: above SIZE_MAX_Q whatever the count, or above the spawn amount under SPLIT_BELOW), SPLITS_PER_CELL = 3 at the most; part 1's `sum_splits` holds a cell's count to SPLITS_PER_CELL; part 2 counts and splits by the same walk (`split_run`); `join` takes the sink credit's mean (`W_SINK_CREDIT = 14`, now in `liquid_grid.glslinc`, whose new hash the 29 include-hash lines name). The wake is one atomic OR at the end of `reshape_cell`. No line of the twin or of the pack's code changed.

The task ran in two rounds. Round 1 ended before the commit on two findings: Metal refused the stage (its function `divides` is ambiguous with Metal's function object `metal::divides`), and clause 2 of the apply's parity laid slivers that the size rule now mends, so its premise ("nothing to merge or split") had gone stale. The controller's rulings: R301, the stage's function renamed `divides_at`, the pack keeping `divides`, and a headless guard (`shaders_names_clear_of_metal_functors`) seen to fail before the rename; R302, clause 2's premise restored by its amounts (three particles of 20_000, a request of 20_000, the removes' totals 80_000 and 79_300), every wanted list kept.

Every run went through `tests/godot_safe.sh` under `-d`, one Godot process at a time, stdin from `/dev/null`, each with a time limit; no new crash report in `~/Library/Logs/DiagnosticReports/` (the newest is of 2026-12-16). Clock times from `date`, PST. Each log's last line, `exit N`, where it has one, is the wrapper's exit status appended by the command that ran it.

## Round 1

- Headless unit suite, the tests in place and nothing of `src/` changed: 01:30:03 to 01:34:00, log `unit_task17_tests_first.log`: 1037 run, 1037 passed, no script error, no warning.
- Red, Vulkan, the tally key by the letter of call 5 (the text before the first ": "): `tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd`, 01:36:32 to 01:40:48, log `windowed_vulkan_task17_red_key_by_letter.log`. Several sized case names hold a ": " of their own, so that key merged them; the key was made to run to the stage for a clause 1 line (accepted by the controller) and red run again.
- Red, Vulkan, with that key: 01:43:43 to 01:48:06, log `windowed_vulkan_task17_red.log` (tally below).
- The new stage, headless: import 01:49:44 to 01:49:45; unit suite 01:49:57 to 01:54:52, log `unit_task17_before_rulings.log` (1037 run, 1037 passed).
- Vulkan, the new stage: 01:55:23 to 02:00:46, log `windowed_vulkan_task17_before_rulings.log`: clause 1 equal on all 491 cases; three lines of clause 2 left (below).
- Metal, the new stage: the same command without the driver flag, 02:02:19 to 02:04:51, log `windowed_metal_task17_refused.log`: **RUN INVALID**; `Error compiling shader liq_merge_split: program_source:694:13: error: reference to 'divides' is ambiguous ... candidate found by name lookup is 'metal::divides'`, no solver with a device, two script errors behind it in `test_liquid_gpu_smoke.gd:481`. The engine did not abort.
- The box's boundaries, headless (the scratch probe below): 02:06:48 to 02:07:06, log `box_probe_task17.log`.

## Round 2

- The guard `shaders_names_clear_of_metal_functors` written before the rename and run red through a scratch runner of that one test: 02:11:28 to 02:11:29, log `unit_task17_guard_red.log`: `[FAIL] ... got 32 file(s), offenders ["liq_merge_split.glsl: divides"], the reading found them true`, no script error.
- Then the rename (`divides_at`), the pack's comment at `divides`, and clause 2's amounts (R302).
- Headless: import 02:13:56 to 02:13:58; unit suite 02:13:58 to 02:18:44, log `unit_task17_after_rulings.log` (1038 run, 1038 passed, the guard among them, no script error, no warning); integration runner 02:19:45 to 02:19:46, log `integration_task17_after_rulings.log` (11 run, 1 passed, 0 failed, 10 skipped, no script error).
- Vulkan: 02:19:54 to 02:24:43, log `windowed_vulkan_task17.log`.
- Metal: 02:25:04 to 02:30:06, log `windowed_metal_task17.log`. The stage compiled: no "Error compiling" line.
- After the windowed runs, comments alone changed: the measured figures in the stage's and the pack's cost paragraphs and the crowd's docstrings in `liquid_apply_states.gd` (each edit replaced comment lines with comment lines; no statement changed). The tree as committed, headless: import 02:31:45 to 02:31:46; unit suite 02:31:46 to 02:36:17, log `unit_task17.log` (1038 run, 1038 passed, no script error, no warning); integration runner 02:36:17 to 02:36:18, log `integration_task17.log` (11 run, 1 passed, 0 failed, 10 skipped, no script error).

| test | base (Task 16c, both) | red, Vulkan | round 1, Vulkan | round 1, Metal | Vulkan | Metal |
| --- | --- | --- | --- | --- | --- | --- |
| rb_obstacle_mask_blocks_liquid | PASS | PASS | PASS | PASS | PASS | PASS |
| liquid_gpu_smoke | PASS | PASS | PASS | FAIL (no device) | PASS | PASS |
| liquid_table_refused | PASS | PASS | PASS | FAIL (no device) | PASS | PASS |
| liquid_parity_stages | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL |
| liquid_parity_tick | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL |
| liquid_gpu_driver | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL |
| liquid_parity_readback | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL |
| liquid_parity_apply | FAIL | FAIL | FAIL | FAIL | **PASS** | **PASS** |
| liquid_parity_boundary | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL |
| liquid_lost_read | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL |
| liquid_scenarios_gpu | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL |

Totals: red and round 1 on Vulkan 11 run, 3 passed, 8 failed; round 1 on Metal 11 run, 1 passed, 10 failed, RUN INVALID; round 2 on both drivers 11 run, 4 passed, 7 failed, 0 skipped, no script error.

## The apply parity's tally by case

Red (the old stage, `windowed_vulkan_task17_red.log`): 799 differences over 491 cases; clause 1 took 45_482 ms.

- cases(): `merge_cascade` 2, `split_axes` 2, `split_axes_wide` 2, `merge_frees_no_slot` 1, `reshape_crowded` 1, `apply_mixed` 2, `apply_nothing` 2, `apply_full` 2, `apply_dense` 3;
- sized_cases(): `size_mend_partner_and_ceiling` 1, `size_division_edge` 3, `size_cap_of_three` 2 and its walk 2 3, `size_whole_cell_in_two_boundaries` 2 and its walk 2 2, `size_mend_merge_split_in_one_cell` 2, `size_clause_in_force_counts_after_the_mend` 3, `size_moves_nothing_between_cells` 2, `size_walk_in_force_departs: the mended cells` 2, `...: the dead slot` 1, `...: 3 above the size` 2, `size_returns_reshaped: 0` 2, `...: 1` 3, `credit_merge_and_mend_mean` 1, `credit_split_copies` 2, `credit_range_merge_products` 2, `sized_ceiling_on_either_side` 2; the fifteen `size_walk_in_force_within` states equal (the rule is silent on them);
- the 400 `sized drawn n` cases, every one, 726 lines;
- no `box_boundary` case;
- outside clause 1, 19 lines: clause 2 (`the rule, apply a/b/c/e/f/g/h` 1 each, `a pool asleep whose lists are stale` 1), clause 3 (`two batches` 1, `a batch's items, apply 1` 1 and `apply 2` 1), the faults (4), clause 7 (`the costs, crowd_one_key` 1) and three brackets whose "state the twin's" figure is 0 (`a fault a call left`, `the apply's own fault`, `the rule after the apply's own fault`); with cases()' 17 they are the base's 36.

Round 1, the new stage on Vulkan: clause 1 equal on all 491; three lines of clause 2, each a wanted list derived on the premise the size rule had broken (the pools' particles of 1000 and the request of 500 are slivers, which the walk mends, and a mend wakes): `the rule` (dispatches `[21, 21, 21, 27, 21, 21, 21, 21, 21, 0, 27, 21]` for the wanted `[21, 0, 0, 27, 0, 0, 21, 21, 21, 0, 27, 21]`), `a pool asleep whose lists are stale` (`[27, 1]` for `[27, 0]`) and `the cover` (`[1, 1, 1, 0]` for `[4, 1, 4, 0]`). Every state of the clause was the twin's.

Round 2, both drivers: **0 differences** (by case: none). Clause 1 took 45_167 ms on Vulkan and 53_268 ms on Metal.

## Clause 2's premise (ruling R302)

`small_pool()` and `asleep_lists`' state lay three water particles of 20_000 in cell 5, and `request()` spawns 20_000: at or above SIZE_MIN_Q (16_384), so no sliver to mend; at or under the spawn amount (131_072), so no clause to split by; three, or four with the spawn, under MERGE_ABOVE (16), so no merge. By hand, through the twelve applies: the energy edit (d) changes no amount; the spawn (g) adds a fourth particle of 20_000, 80_000 in the cell; the remove of k, 700 of 80_000 (`part(80_000)`), takes a share of 700 * 20_000 / 80_000 = 175 from each of the four (`FixedMath.mul_div`, exact, no remainder), leaving 19_825 each; the remove that wakes the pool, 700 of 79_300 (`part(79_300)`), takes 700 * 19_825 / 79_300 = 175 from each again, leaving 19_650. No step makes a sliver with a partner or a particle above the spawn amount. The wanted lists stand as they were, and both drivers meet them. `busy_pool` (clause 5) is unchanged; its docstring now names its three slivers of 1000 among the work its apply has.

## The box's twelve boundaries

`LiquidApplyStates.box_cases()` gives the twelve boundaries of the width box (width:16:Oil) whose apply raises the live count, as WHOLE cases, at ticks 1, 2, 3, 4, 5, 6, 9, 13, 18, 20, 21 and 22 (live 176 to 199); the headless `apply_box_boundaries_replayed` holds them to `TestLiquidSettleScenes.FRONT_BOUNDARY`. They do not tell the size rule from the walk before it: the probe found no sliver and no particle above SIZE_MAX_Q at any of the twelve, and every rise is a split by the clause in force, which the old walk made too (all twelve were equal on the old stage in the red run).

## The crowd's nine (clause 7; mean over 4 runs after one untimed, microseconds)

| case | red, Vulkan (old stage) | round 1, Vulkan | Vulkan | Metal |
| --- | --- | --- | --- | --- |
| crowd_edits (liq_apply) | 27_466 | 27_477 | 27_417 | 27_445 |
| crowd_compact (liq_compact) | 229 | 263 | 232 | 229 |
| crowd_spawn (liq_spawn) | 3_465 | 4_258 | 3_430 | 4_233 |
| crowd_one_key (4095 mend joins into the first) | 15_544 | 19_292 | 19_315 | 19_081 |
| crowd_at_spawn | 2_013 | 3_769 | 3_747 | 3_765 |
| crowd_no_pair_512 | 18_122 | 18_419 | 18_386 | 16_929 |
| crowd_no_pair_1024 | 71_106 | 71_656 | 71_643 | 65_828 |
| crowd_keys_512 (the mend's n * n beside the merge's n * (n - 1) / 2) | 26_360 | 75_437 | 75_350 | 75_005 |
| crowd_keys_1024 | 97_783 | 281_092 | 280_985 | 279_529 |

The sandbox's apply that hands nothing (clause 7) waited for the device 1_828 us on Vulkan at the base (Task 16c's log, load 6.85 13.86 14.92, its max 4_005 us) and 3_961 us in round 2 (load 3.57 7.75 10.21); on Metal 3_919 us and 3_955 us. One run each; the cause (the mend's scan of every cell, or the load) was not sought: a figure for plan Task 22, not a judgement. The fix rounds' figures, each beside its load, are in their section: fix round 1's Vulkan gate (22_744 us at a load of 37.99) is no measurement, the machine being loaded by a run that was not ours; fix round 2's, at loads under 3, are Vulkan 3_950 us (max 3_957) and Metal 1_822 us (max 4_028).

Load averages: red 2.84 3.42 5.12; round 1 on Vulkan 11.19 10.29 7.74; round 2 on Vulkan 3.57 7.75 10.21, on Metal 8.58 8.25 9.63. The largest, crowd_keys_1024 at 280 ms on Metal, is under a third of the second the Metal driver waits for a dispatch. The mend on the keys' crowd costs about twice the merge's search, as the stage's header counts it (n * n against n * (n - 1) / 2); the stage's and the pack's cost paragraphs carry these figures.

## Each failing test's first difference (both drivers, word for word, as at round 1)

- `liquid_parity_stages`: 2 (as at the base), `edge gravity_after_a_load, substep: cell_start[18]: twin 0, gpu 1` and `the stale pool, 37 of 60 kept, two substeps: particles[1]: twin 447751, gpu 338680` (whole substeps, the settle stage 14b: Tasks 18 to 20). (Added by the plan's controller on 2026-12-23 after the fix rounds' re-check, its note N1: that these two are the settle stage's is an inference. No line shows which stage makes them; what is shown is that the nineteen stages the device has equal the twin's when run one at a time from one upload, and that the twin's substep holds a stage the device's does not. Task 20 is where the two forms must turn equal.)
- `liquid_parity_tick`: 177 (as at the base), the first `golden_tick_5, substep 0 of the tick: cell_start[41]: twin 5, gpu 6`.
- `liquid_gpu_driver`: 4 (as at the base), the first `the live count's law, 1 call(s): particles[48]: twin 222035, gpu 190781`.
- `liquid_parity_readback`: 34 (base 37), the first `golden_tick_5 after 1 substep(s), the state after the readback: cell_start[41]: twin 5, gpu 6`.
- `liquid_parity_boundary`: 372 (base 391), the first `golden, tick 7, the readback: slot_count[608]: twin 8, gpu 6`.
- `liquid_lost_read`: 22 (base 27), the first `an upload behind the loss: the tick's readback: equal; the state after it: cell_start[41]: twin 5, gpu 6`; the base's `live: twin 1, gpu 3` is gone.
- `liquid_scenarios_gpu`: 35 clauses (as at the base).

What round 2 shows, said as the review of the task found it (fix round 1 corrects the sentence that stood here, which gave every line to the settle stage). Each test opens with a difference of a substep's array (`cell_start`, `particles`) or of the readback (`slot_count`), and the first lines and the arrays they name are as listed above. Each test prints its first eight differences alone, so the lines past the eighth were not shown in round 2 and were not shown to be the settle stage's. And round 2's `liquid_lost_read` held five lines that this task caused, the device's mend joining the slivers of `pool()` and of the unit suite's `_pool_tick`, so that the counts the expected fault lines name no longer held (three `the read logged [], not ...` lines, one call not halted with `changed: twin false, gpu true`, and `the device holds 16`, not `254`); fix round 1 restores those pools' premise (ruling R303), below.

## The two drivers

Every test's line is the same on both drivers once the timings ("mean ... us", "max ... us", "took ... ms") and the load averages are masked: all eleven. Every line of round 2 on Vulkan but `liquid_parity_apply`'s is the same, so masked, as round 1's on Vulkan. The Metal log holds the engine's one `WARNING: Never signaled fence.`, as the base's does.

## Fix rounds 1 and 2 (2026-12-23)

### Ruling R303 (fix round 1): the pools stand under the size rule

The review of the task found `liquid_lost_read` failing by this task's mend (its Important 1) and three minors. Ruling R303 (of R302's kind): `test_liquid_lost_read.gd`'s `pool()` lays three particles of `POOL_AMOUNT` = 20_000 and every spawn request its clauses hand is of 20_000 (no sliver, at or under the spawn amount: the counts the fault lines name stand); the unit suite's `_pool_tick` takes the drop's amount as a parameter (`drop`, DROP by default, so no headless figure moves) and clause 11 lays its drops at `POOL_AMOUNT`; its paints stay PAINT + k, slivers, which the mend joins into a drop of cell 5, so the cell holds 16 again and the fault line's 254 stands (before the rule the merge brought it back). By the sweep below, `compare_hold_mark` of `test_liquid_parity_readback.gd` laid three slivers of 1000 under a wanted list derived with nothing to wake (`[21, 0, 0, 1, 8, 1]`; round 2 got `[21, 1, 1, 1, 8, 1]`, the base `[21, 1, 0, 1, 8, 1]`, the twin having mended since Task 14): laid at 20_000 too. Sentences made true: `dead_slot_pool` (nothing mends: cell 5's sliver has no live partner), `stale_items` (the first apply's mend joins each cell's three), `crowded_pool` (the size clause would divide every particle, but the tail's applies leave no slot free behind their spawns), clause 11's header. The guard `shaders_names_clear_of_metal_functors` no longer holds the literal 32: it holds that it read every `.glsl` and `.glslinc` file the directory lists and that they are more than `LiquidDispatchPlan.STAGE_FILES`, and its docstring names the definitions its reading would miss.

### Ruling R304 (fix round 2): the read counts stand under the amendment's arrays

Fix round 1 handed back eight lines of `liquid_lost_read`: its two constants counted the arrays of `LiquidGpuFrame.buffer_rows` before Task 14's commit `4aee27a`, which added five (`cell_sub_condensed`, `rest_liquid`, `cell_slab_amount`, `p_air`, `slab_order`; 49 rows before it, 54 at it and at HEAD), and no headless test showed it, the windowed runner listing those lines past its eighth while it failed for other reasons. Recounted by hand: `DOWNLOAD_READS := 1 + 1 + 54` (the driver's words, the scalars, every one of the 54 arrays: on the pool with its lists built the particles hold 3 live, the lists 3 entries, and every other array is sized by the grid, the slots or the table) and `SLOW_READS := 1 + 1 + 1 + 53` (the readback buffer's own, the driver's words, the scalars, and every array but `cell_particles`, which holds no word on the 2x2 state of `LiquidReadbackStates.escaped_past_the_room()`, its lists holding no entry). Each of the five is sized by the grid (`rest_liquid`, `p_air`: a word per cell; `cell_sub_condensed`, `cell_slab_amount`: a word per cell per substance id) or the table (`slab_order`: a word per id), so each holds a word on both states. The test's figures were already formed from the constants (clauses 8, 9, 15, 16 f, 17 and the slow road's seam); only its header's and docstrings' sentences held literals, now written from the constants (56 = 1 + 1 + 54; 58 = 2 + DOWNLOAD_READS for clause 15; 55 = DOWNLOAD_READS - 1 for clause 17's load; 58 = 1 + 55 + 2 slow readbacks behind all of clause 9; the load's last read the 56th). No other expectation moved.

The hold: `lost_read_counts_follow_buffer_rows` in `tests/unit/test_liquid_gpu_frame.gd`, beside `gpu_buffer_rows_cover_state`. It reads `TestLiquidLostRead.DOWNLOAD_READS` and `SLOW_READS` and fails unless they are two, and three, plus one per row of `buffer_rows` that holds a word (`LiquidGpuFrame.used_words` above 0) on the pool with its lists built and on the slow road's state; its message names the two constants as the place to recount. Red first, before the constants moved: run alone through the wrapper by a scratch runner (`tests/godot_safe.sh --path . --headless -d --script <scratch>/hold_runner.gd`, which calls the one test and prints its line), log `unit_task17_fix2_red.log`: expected `[56, 56]`, got `[51, 51]` (1 + 1 + 49 and 1 + 1 + 1 + 48), no script error.

### The runs (each through the wrapper, one Godot process at a time, stdin from `/dev/null`, a time limit each; no new crash report, the newest still of 2026-12-16)

| round | run | time (PST) | load averages (1, 5, 15 min) at its start or end | log | result |
| --- | --- | --- | --- | --- | --- |
| 1 | import | 03:03:39 to 03:03:46 | | | clean |
| 1 | unit suite | 03:03:46 to 03:11:35 | | `unit_task17_fix1.log` | 1038 run, 1038 passed, no warning, no script error |
| 1 | integration, headless | 03:11:35 to 03:11:47 | | `integration_task17_fix1.log` | 11 run, 1 passed, 0 failed, 10 skipped |
| 1 | Vulkan, the gate | 03:12:05 to 03:20:55 | 37.99 35.95 27.52 (a load of 36 to 38 throughout, from no run of this task) | `windowed_vulkan_task17_fix1.log` | 11 run, 4 passed, 7 failed |
| 1 | Vulkan, all lines (the listing's limit raised in the working tree for this run alone: `LISTED` of five tests and the literal 8 of `liquid_gpu_driver` and `liquid_lost_read`, to 100_000; restored behind it, `git diff` on those lines empty) | 03:21:31 to 03:26:56 | 11.71 19.56 22.68 | `windowed_vulkan_task17_all_lines.log` | the tally below |
| 1 | Metal | 03:29:08 to 03:33:51 | 5.87 9.59 16.42 | `windowed_metal_task17_fix1.log` | as Vulkan's, masked |
| 1 | the sweep's census, headless (`sweep_probe.gd`, scratch) | 03:34:25 to 03:34:35 | | `sweep_probe_task17_fix1.log` | the table below |
| 2 | the hold alone, red | 03:39:46 to 03:39:47 | 1.25 3.59 10.40 | `unit_task17_fix2_red.log` | FAIL, `[51, 51]` for `[56, 56]`; no script error |
| 2 | import | 03:41:53 to 03:41:54 | | | clean |
| 2 | unit suite | 03:41:54 to 03:45:44 | 1.13 2.71 9.11 | `unit_task17_fix2.log` | 1039 run, 1039 passed, no warning, no script error |
| 2 | integration, headless | 03:45:44 to 03:45:45 | 1.09 1.82 7.20 | `integration_task17_fix2.log` | 11 run, 1 passed, 0 failed, 10 skipped |
| 2 | Vulkan | 03:47:52 to 03:52:18 | 0.98 1.50 6.33; 3.74 2.32 5.35 | `windowed_vulkan_task17_fix2.log` | 11 run, 4 passed, 7 failed |
| 2 | Metal | 03:52:34 to 03:57:16 | 3.36 2.30 5.29; 9.09 5.20 5.62 | `windowed_metal_task17_fix2.log` | 11 run, 4 passed, 7 failed; every line as Vulkan's once timings and loads are masked |

### The final tallies (fix round 2, both drivers)

- `liquid_parity_apply`: PASS on both, 0 differences (clause 1 took 45_219 ms on Vulkan, 46_156 ms on Metal; at fix round 1 98_390 ms on Vulkan under the load of 38, 58_569 ms in the all-lines run, 48_783 ms on Metal).
- `liquid_lost_read`: FAIL with three differences and nothing else, each a substep's state: `an upload behind the loss: the tick's readback: equal; the state after it: cell_start[41]: twin 5, gpu 6`; `the driver's three reads on a pool that ran and sleeps: before the loss [verdict, run, skipped] is [1, 42, 6], the twin's [1, 44, 4]`; clause 3, `[lost() is "", lines, the tick is the twin's, the refusals of two applies once lost again] = [1, 0, 0, 1], not [1, 0, 1, 1]`. The two lines of the slow road's write-back (fix round 1's "the readback logged [...], not the one line of the proof refused" and "lost() is `in readback ... merge_count ...`, not a proof refused") are gone: the logs hold no line of "the slow road's write-back behind a wait that gave up". (Added by the plan's controller on 2026-12-23, the re-check's note N2: of the three, the first alone names a state (`cell_start`). The second is the driver's count of substeps run and skipped on a pool that ran and sleeps, and the third is clause 3's "the tick is the twin's" flag. Both follow from a state that differs after substeps if the first does, and that is an inference: no run separates them. None is a fault message, a read count or the readback's flag, which were the kinds this task caused.)
- `liquid_parity_readback`: its hold mark `[21, 0, 0, 1, 8, 1]` on both, as wanted.
- The other six as at fix round 1, each test's line the same once timings and loads are masked: `rb_obstacle_mask_blocks_liquid`, `liquid_gpu_smoke`, `liquid_table_refused` PASS; `liquid_parity_stages`, `liquid_parity_tick`, `liquid_gpu_driver`, `liquid_parity_boundary`, `liquid_scenarios_gpu` FAIL, by the kinds the all-lines tally below gives.

The crowd's nine and the sandbox's apply, clause 7 (mean over 4 runs after one untimed, microseconds; a figure taken under a high load is no measurement, and fix round 1's Vulkan gate, at 37.99, is listed only for the record):

| run (load at the costs) | edits | compact | spawn | one_key | at_spawn | no_pair_512 | no_pair_1024 | keys_512 | keys_1024 | the sandbox's apply, its wait (max) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fix 1, Vulkan gate (37.99, no measurement) | 27_497 | 260 | 4_907 | 19_382 | 3_801 | 18_465 | 71_680 | 75_430 | 281_056 | 22_744 |
| fix 1, Vulkan all lines (11.71) | | | | | | | | | | 3_951 |
| fix 1, Metal (5.87) | 27_428 | 209 | 3_711 | 19_052 | 3_758 | 16_914 | 65_778 | 74_987 | 279_475 | 4_021 |
| fix 2, Vulkan (1.74) | 27_459 | 234 | 3_378 | 19_277 | 3_746 | 18_388 | 71_616 | 75_351 | 281_011 | 3_950 (3_957) |
| fix 2, Metal (2.45) | 27_440 | 210 | 3_521 | 19_076 | 3_753 | 16_905 | 65_780 | 74_978 | 279_495 | 1_822 (4_028) |

The sandbox's wait at low load stands near 3_950 us on Vulkan in both of its runs under 12 (base 1_828 us at 6.85); Metal's mean of 1_822 us beside its max of 4_028 us is one run of four applies. The cause was not sought: figures for plan Task 22.

What the all-lines run of fix round 1 shows, by kind (Vulkan; the boundary's kinds are a substep's by inference, as its row says):

| test | differences | by kind | a substep's state? |
| --- | --- | --- | --- |
| `liquid_parity_stages` | 2 | `cell_start` 1, `particles` 1, both whole substeps | yes |
| `liquid_parity_tick` | 177 | `cell_start` 91, `particles` 86, every one after a substep or a call of substeps ("substep n of the tick", "one call of 12", "two substeps in one call" and the like) | yes |
| `liquid_gpu_driver` | 4 | `particles` 4, after calls of substeps | yes |
| `liquid_parity_readback` | 34 | the state after a readback behind 1 or 12 substeps: `particles` 13, `cell_start` 8; the readback built of it: `slot_substance` 11, `slot_count` 2 | yes |
| `liquid_parity_boundary` | 372 | at a tick's hash point: the hash 67, the save's particles 67, [substeps run, skipped, readbacks built, live] 59, the readback's `live` 55, the state's `live` 50, the readback's `slot_count` 20, the driver's words 20, the state's `particles` 17, the readback's `slot_substance` 9, its `changed` 5, its `slot_amount` 2, the golden hash read and unread 1 | yes, by inference: in each of the twelve scenes that differ, the first tick that differs shows the readback differing (a `slot_*` field or `changed`), which the tick's substeps build; no line separates a substep from the apply |
| `liquid_lost_read` | 11 | the state behind an upload after the loss, `cell_start` 1; the substeps run and skipped on a pool that ran and sleeps 1, and clause 3's "the tick is the twin's" 1; and **eight read-count lines**: clauses 8, 9, 15, 16 f, 17 (two) and the slow road's write-back (two) expect `DOWNLOAD_READS` = 1 + 1 + 49 and `SLOW_READS` = 1 + 1 + 1 + 48 reads and see five more (56 for 51, 55 for 50, 58 for 53, 52 for 51), and the seam that fails a chosen read lands on `merge_count` where the proof was | three yes; **the eight are not**: `LiquidGpuFrame.buffer_rows` lists 54 arrays since commit `4aee27a` (Task 14) where the constants count 49; handed back at fix round 1 (an expected figure would move), recounted under R304 at fix round 2 and gone |
| `liquid_scenarios_gpu` | 35 clauses | pinned-by-replay figures and committed hashes of the device's run before the settle laws (rest, sleep, layering, requests, hashes) | not told apart by any line; the pins are Task 20's to re-take |

The sweep: every fixture the windowed tests lay or borrow that reaches an apply (the walk runs only there) and holds a sliver with a partner of its key in its cell or a particle above the spawn amount (the census: `sweep_probe_task17_fix1.log`).

| fixture | what it lays | compared to | premise |
| --- | --- | --- | --- |
| parity_apply `small_pool`, `asleep_lists`, `request()` | (round 2: 20_000) | written dispatches, covers, wakes | restored under R302 |
| parity_apply `busy_pool` | three slivers of 1000 in cell 5, 400_001 in cell 9 | written fault lines; the state the twin's | holds (it wants work of every stage; the sentence names the mend) |
| parity_apply `split_wakes`, `stage_alone_wakes` | 400_001 alone in a cell | written wake and counts | holds (one split under either clause) |
| parity_apply `stale_items` | three slivers of 1000 in each of cells 5, 6, 7 | written dispatches; the twin's state | holds; sentence made true (the mend joins them) |
| parity_apply `crowded_pool` (the tail) | 250 of 600_000, above SIZE_MAX_Q | written entries, rows, counts | holds (no slot free behind the spawns); sentence made true |
| parity_apply `dead_slot_pool` | one sliver of 1000, no partner | written wake and cover | holds; sentence made true |
| parity_apply clause 1 and 7 (cases, sized, drawn, box, crowd) | slivers and particles above the size, by design | the twin's state; times | nothing owed |
| lost_read `pool()` and its requests | three of 1000, requests of 500 | written fault lines | false since this task: restored under R303 |
| lost_read clause 11 (`_pool_tick`) | 254 drops of 2000, paints 3000 + k | the fault line's 254 | false since this task: drops at 20_000 (R303), paints kept |
| unit `_pool_tick` users (test_liquid_lost, test_liquid_bridge_rest) | the same, default | the twin's own figures, headless | unchanged (the twin has had the rule since Task 14; they pass) |
| readback `compare_hold_mark` | three slivers of 1000 | written `[21, 0, 0, 1, 8, 1]` | false since Task 14 on the twin, this task on the device: restored (20_000) |
| readback's two rest scenes (`calm_at_rest`, `layered_at_rest`) | none, and 76 above the spawn amount (none above SIZE_MAX_Q) | written boundary figures | holds (states the twin's own ticks reached; nothing divides or mends) |
| parity scenes `crowded`, `one_cell`, `bubble_rising`, `laid_on_mercury`, `tall_pool`, `edge_16` | slivers with partners (273, 144) or particles above the spawn amount | the twin's state (stages, tick, readback after substeps; an edge scene's request) | nothing owed |
| readback states `keys_past_the_slots`, `sums_past_a_word`, `a_crowded_cell`, `short_pool` | slivers with partners | the twin's readback; no apply | nothing owed |
| scenarios at 96x72 | the game's pours | pinned by replay on the device | owed to Task 20's re-take, as before |

## The scratch probes

Not in the tree (an entry point under `tests/` carries the entry guard); each run as `tests/godot_safe.sh --path . --headless -d --script <scratch>/<probe>.gd`. The box probe runs the twin's walk on each box case (the compaction and the cell lists first, as the whole apply does) and counts the slivers and the particles above SIZE_MAX_Q and above the spawn amount; it also prints `case_of` on sample lines:

```gdscript
extends SceneTree

func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run through tests/godot_safe.sh")
		quit(2)
		return
	var rows := LiquidApplyStates.box_cases()
	var seen := {}
	for row in rows:
		var s: LiquidState = row["state"]
		var s2 := LiquidParity.copy_of(s)
		LiqCompact.run(s2)
		LiqCellLists.run(s2)
		var after := LiquidParity.copy_of(s2)
		var woken := LiqMergeSplit.run(after, row["tick"], row["seed"])
		var one := {}
		LiquidApplyStates.tally_sized(s2, after, one)
		LiquidApplyStates.tally_sized(s2, after, seen)
		var slivers := 0
		var above := 0
		var spawnish := 0
		for i in range(s2.live):
			var a := s2.particle(i, LiquidConstants.W_AMOUNT)
			if a > 0 and a < LiquidConstants.SIZE_MIN_Q:
				slivers += 1
			if a > LiquidConstants.SIZE_MAX_Q:
				above += 1
			if a > LiquidConstants.SPAWN_AMOUNT_Q:
				spawnish += 1
		print("%s: live %d -> %d, slivers %d, above SIZE_MAX %d, above SPAWN %d, woken %s, shows %s" % [row["name"], s2.live, after.live, slivers, above, spawnish, str(woken), str(one.keys())])
	print("all box cases show: %s" % str(seen))
	for line: String in ["case size_walk_in_force_departs: the dead slot, liq_merge_split: live: twin 1, gpu 2", "case merge_cascade, liq_merge_split: live: twin 58, gpu 57", "the costs, crowd_one_key: particles[0]: x", "case box_boundary, tick 5, whole: live_count() answers", "two batches"]:
		print("case_of(%s) = [%s]" % [line, TestLiquidParityApply.case_of(line)])
	quit(0)
```

The guard's red runner runs `TestLiquidShaders._test_shaders_names_clear_of_metal_functors()` alone and prints its line:

```gdscript
extends SceneTree

func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run through tests/godot_safe.sh")
		quit(2)
		return
	var r: Dictionary = TestLiquidShaders._test_shaders_names_clear_of_metal_functors()
	print("[%s] %s — %s" % ["PASS" if r["pass"] else "FAIL", r["name"], r["msg"]])
	quit(0)
```
