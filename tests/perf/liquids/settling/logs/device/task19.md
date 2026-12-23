# The windowed integration runner after the settling plan's Task 19 (2026-12-23)

Task 19 transcribes the settle stage's device form, `LiquidSettlePack` (`tests/integration/liquids/liquid_settle_pack.gd`), into `src/shaders/liquids/liq_settle.glsl` with its constants in `liquid_settle.glslinc`, function for function under the pack's names (70 functions, `run_end` the one the pack does not have; the pack's `gain` is `sink_gain`, its `same_key` the readback include's), and shows the stage bit-equal to the twin `LiqSettle` phase by phase and whole, standalone: `liq_settle_0` to `liq_settle_3` are one dispatch each over the nodes on the cell lists as they stand, `liq_settle` is the twin's `LiqSettle.run`, the five dispatches of `liq_cell_lists` before each phase (24 dispatches). The stage is in `LiquidDispatchPlan.STAGE_FILES` and in no substep (`SUBSTEP_STAGES` unchanged; Task 20 wires it). `liquid_math.glslinc` gained `less64`, `sub64` and `mul64_32`; `same_key` moved from `liq_merge_split.glsl` into the readback include's new section `LIQUID_READBACK_KEY`; the frame holds a tenth buffer beside the state's, `settle_work`, two words a particle slot. No line of the twin changed; the pack changed in two comments alone (ruling R308).

Every run under `-d` went through `tests/godot_safe.sh`, one Godot process at a time, stdin from `/dev/null`, each with a time limit; no new crash report in `~/Library/Logs/DiagnosticReports/` (the newest is of 2026-12-16). Clock times from `date`, PST. A log's last line `exit N`, where it has one, is the wrapper's exit status appended by the command that ran it.

## The runs

| run | time (PST) | log | result |
| --- | --- | --- | --- |
| import, the tests in place | 07:56:00 to 07:56:02 | | clean |
| unit suite, red (first try) | 07:56:06 to about 08:00 | `unit_task19_red_invalid.log` | **RUN INVALID** (3 script error lines): `test_liquid_gpu_frame.gd` named `LiquidGpuFrame.SETTLE_WORK`, which the base does not have, a parse error; the reference was taken out of the test (the row's name is a literal there) |
| unit suite, red | 08:03:01 to 08:07:27 | `unit_task19_red.log` | 1049 run, 1041 passed, 8 failed, no script error, no warning: `gpu_non_state_rows_no_state`, `plan_dispatches_and_groups`, `plan_settle_dispatches`, `guard_liquids_shaders_integer_only`, `guard_liquids_spirv_no_float_type`, `shaders_stage_texts_agree`, `shaders_names_clear_of_metal_functors`, `shaders_settle_constants_agree` |
| Vulkan, red | 08:08:39 to 08:13:40 | `windowed_vulkan_task19_red.log` | 11 run, 4 passed, 7 failed, no script error; clause 12: `liq_settle_0` 7, `_1` 89, `_2` 10, `_3` 87, `liq_settle` 172 cases differing, each again over stale slots (no stage of that name: `run_stage` refused it) |
| import, the stage in place | 08:16:26 to 08:16:27 | | clean |
| Vulkan, clause 12 alone (scratch runner, below) | 08:17:12 to 08:18:08 | `clause12_alone_vulkan_task19.log` | 1020 cases compared and 1020 over stale slots, 0 failures |
| Metal, clause 12 alone | 08:18:22 to 08:19:17 | `clause12_alone_metal_task19.log` | the same, 0 failures |
| Vulkan, clause 12 alone, the stage mutated (`exchange_shares()` dropped from `settle_pair`; restored behind it, `cmp` equal) | 08:19:40 to 08:20:37 | `clause12_alone_mutation_vulkan_task19.log` | 124 failures: `liq_settle_0` 2, `_1` 18, `_2` 2, `_3` 11, `liq_settle` 29, each again over stale slots; the first `case valued_h, stage liq_settle_1: particles[6]: twin 98304, gpu 80100` |
| import | 08:20:45 to 08:20:46 | | clean |
| unit suite | 08:20:46 to 08:25:16 | `unit_task19.log` | 1049 run, 1049 passed, no script error, no warning |
| exactness probe, Metal | 08:25:47 to 08:25:48 | `exact_probe_metal_task19.log` | `RESULT liquid_math: 34663 of 34663 equal \| driver metal` |
| exactness probe, Vulkan | 08:25:57 to 08:25:58 | `exact_probe_vulkan_task19.log` | `RESULT liquid_math: 34663 of 34663 equal \| driver vulkan` |
| integration, headless | 08:26:09 to 08:26:10 | `integration_task19.log` | 11 run, 1 passed, 0 failed, 10 skipped, no script error |
| Vulkan | 08:26:17 to 08:31:36 | `windowed_vulkan_task19.log` | 11 run, 4 passed, 7 failed, no script error |
| Metal | 08:33:40 to 08:38:59 | `windowed_metal_task19.log` | 11 run, 4 passed, 7 failed, no script error; the engine's one `WARNING: Never signaled fence.`, as the base's |

The scratch runner (`/private/tmp/claude-501/s/920716249564/scratchpad/t19/settle_only.gd`, never in the tree) carries the runners' guard against a bare `-d` run, and calls `TestLiquidParityStages.compare_settle(LiquidParityScenes.scenes(), failures)` alone, then prints the counts and the failures grouped by stage. After the windowed runs only `.md` files changed (this record, `STAGES_REREAD.md`, `REPORT.md`).

## By test

| test | base (red, Vulkan) | Vulkan | Metal |
| --- | --- | --- | --- |
| rb_obstacle_mask_blocks_liquid | PASS | PASS | PASS |
| liquid_gpu_smoke | PASS | PASS | PASS |
| liquid_table_refused | PASS | PASS | PASS |
| liquid_parity_stages | FAIL | FAIL | FAIL |
| liquid_parity_tick | FAIL | FAIL | FAIL |
| liquid_gpu_driver | FAIL | FAIL | FAIL |
| liquid_parity_readback | FAIL | FAIL | FAIL |
| liquid_parity_apply | PASS | PASS | PASS |
| liquid_parity_boundary | FAIL | FAIL | FAIL |
| liquid_lost_read | FAIL | FAIL | FAIL |
| liquid_scenarios_gpu | FAIL | FAIL | FAIL |

- `liquid_parity_stages`: its differences by step, red: `substep = 1; 37 of 60 kept, two substeps = 1` and clause 12's ten names above; both drivers now: `substep = 1; 37 of 60 kept, two substeps = 1`, 2 differences, the base's (whole substeps, which hold the settle stage on the twin's side and not on the device's until Task 20; that these two are the settle stage's is an inference, as Task 17's record says).
- Every other test's line is the red run's once the timings ("... ms", "... us") and the load averages are masked; `liquid_lost_read`'s line among them, so its read counts (`DOWNLOAD_READS`, `SLOW_READS`) did not move.
- Every test's line is the same on both drivers once the timings and the load averages are masked: all eleven.

## Clause 12 (the settle stage alone)

The line each driver printed:

- Vulkan: `liquid_parity_stages: clause 12 compared 1020 settle cases (204 states and scenes on 21 solvers, 1020 stage runs and as many over stale slots) in 45437 ms; liq_settle compiled in 17.7 ms; guard_closed_by_an_out_particle 173.4 ms over its ten runs; edge_fill_at_the_words_end 2505.2 ms over its ten runs; the slowest run edge_fill_at_the_words_end, liq_settle, 635.1 ms`
- Metal: `liquid_parity_stages: clause 12 compared 1020 settle cases (204 states and scenes on 21 solvers, 1020 stage runs and as many over stale slots) in 44469 ms; liq_settle compiled in 19.8 ms; guard_closed_by_an_out_particle 173.2 ms over its ten runs; edge_fill_at_the_words_end 2501.5 ms over its ten runs; the slowest run edge_fill_at_the_words_end, liq_settle, 633.6 ms`

Each of the 204 cases (every state of `LiquidSettleStates.cases()` and each of the 13 parity scenes after the twin's stages through advection with its lists built) ran five stages (`liq_settle_0` to `_3` and `liq_settle`), each once plainly and once over stale slots: 0 differences on either driver, in every buffer but `settle_work`, which the clause never compares. The settle states' tally met every name of `MUST_MEET` and none of `NEVER_MET`; `exchange_tries_tie` was among the cases compared (R307).

The compile time is the stage's own compile in a local RenderingDevice of the clause. In the clause-alone runs, where nothing compiled the stage before, it was 1086.3 ms on Vulkan and 1061.4 ms on Metal; in the full runs, behind tests whose solvers set up every stage file, 17.7 ms and 19.8 ms. That the drop is a cache of the earlier compiles is an inference; no run separates it.

The slowest states, the ten runs of each (four phases and the whole, each plain and over stale slots): `guard_closed_by_an_out_particle` (61 particles; 361 ms in GDScript at Task 18) 173 ms on both drivers; `edge_fill_at_the_words_end` (2049 particles; 4.7 s in GDScript) 2.5 s on both, its whole-stage run 634 ms (Metal) to 635 ms (Vulkan) as one submission of 24 dispatches, the slowest run of the clause on both. Its eight phase runs took the rest, about 1.23 s, some 154 ms each on the mean (an inference from the sums: the clause prints no phase's time alone). Every run finished; the longest submission, 635 ms, is under the second Metal waits for a dispatch, at about two thirds of it.

## The controller's dated notes (2026-12-23, ruling R310, on the review's Minors 1 and 2)

- The machine's load was not read during this task's runs, so none is given beside the timings above. The four full runs agree to within 2 ms on the slowest run (633.6 to 635.1 ms), which is the only sign that the machine was not loaded.
- The sentence on the slowest state says "its whole-stage run" as if there were one. The state's ten runs hold two whole-stage runs (plain and over stale slots) and the clause prints the slower alone. "The rest, about 1.23 s, some 154 ms each" assumes the other whole-stage run took about as long; no line shows it.
- "Under the second Metal waits for a dispatch" sets a submission of 24 dispatches against a wait whose scope (a dispatch or a submission) no run of this task shows, and no single dispatch of the stage was timed. Task 20's first step takes both figures before it wires the stage into the substep.
