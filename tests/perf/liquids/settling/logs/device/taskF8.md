# The windowed integration runner after amendment 3's Task F8 (2026-12-27)

Task F8 puts the flat settle law on the device, standalone: `src/shaders/liquids/liq_settle_plan.glsl` (a phase's plan, one invocation a pair over the nodes, writing six order words a particle slot into the new buffer `settle_orders`) and `src/shaders/liquids/liq_settle_apply.glsl` (a phase's apply, one invocation a particle slot, applying its slot's orders and clearing all six words), both from spike 8's texts under the tree's names with the switches fixed as LZ has them; and S33, the size rule's lone-particle clause, in `src/shaders/liquids/liq_merge_split.glsl` (`lone_divides`, `split_clause`). `LiquidDispatchPlan` knows `liq_settle_plan_<phase>` and `liq_settle_apply_<phase>` (one dispatch each), `liq_settle_flat_<phase>` (the five of the cell lists, the plan, the apply: 7) and `liq_settle_flat` (the four phases: 28); both files are in `STAGE_FILES`, neither in `SUBSTEP_STAGES` (the substep keeps `liq_settle` until Task F9). The frame holds an eleventh buffer beside the state's, `settle_orders`, six words a particle slot, the words of the twin's stage work array `LiquidState.settle_orders` (ruling R406: a row of `non_state_rows`, never uploaded, downloaded or compared).

From the guard that no function is defined by two files (`guard_liquids_shared_functions_one_text`), the helpers the plan shares with the first law's stage moved into includes: `in_flight` into the grid include (section `LIQUID_GRID_FLIGHT`; `liq_merge_split`, the plan and `liq_settle` read it), and twelve into the settle include's three new sections (`LIQUID_SETTLE_WORDS`, `LIQUID_SETTLE_CLASSES`, `LIQUID_SETTLE_LAW`); `liq_settle.glsl` lost its copies and renamed the four functions whose names the plan holds with other texts (`pass_takes_part`, `pass_optimum`, `pass_gain_of`, `pass_invocation`). No line of the twin changed.

Every run under `-d` went through `tests/godot_safe.sh`, at most two Godot processes of this task at a time and one window at a time, stdin from `/dev/null` for the gate runs, each with a time limit (`GODOT_SAFE_TIMEOUT`); no new crash report in `~/Library/Logs/DiagnosticReports/` (the newest is of 2026-12-25). Times are PST; where a run's start was not taken, the time is the log's end. A log's last line `exit N`, where it has one, is the wrapper's exit status appended by the command that ran it. The machine was loaded throughout (load averages 30 to 40).

## The runs

| run | time (PST) | log | result |
| --- | --- | --- | --- |
| the parities parsed, headless (scratch runner, the tests written, no stage yet) | ended 03:28 | `parse_headless_taskF8_red.log` | 3 run, all skipped (no device), no script error |
| Vulkan, red: the stage, apply and boundary parities (scratch runner) | ended 03:30 | `windowed_vulkan_taskF8_red.log` | 3 run, 3 failed, no script error: the stage parity's clause 12 refuses its 13 stage names as unknown to the dispatch plan (no device run); the apply parity fails on the S33 cases; the boundary parity 370 differences, `lone_into_rest` 4 (S33 absent on the device) |
| import, the stages in place | about 03:34 | | clean; `liq_settle_plan.glsl.import` and `liq_settle_apply.glsl.import` made |
| unit suite (the stages in place) | ended 03:40 | `unit_taskF8_shared_guard_red.log` | 1059 run, 1058 passed, 1 failed, no script error: `guard_liquids_shared_functions_one_text` (17 functions defined by the plan and another file, 4 of them with two texts) |
| Vulkan, the three parities (scratch runner, before the include move) | ended 03:39 | `parities_vulkan_taskF8_first.log` | 3 run, 1 passed (apply), 2 failed, no script error; clause 12 0 differences; the stage parity's 6 differences all at the substep's `liq_settle` (clause 1) |
| import, the shared helpers in the includes | about 03:42 | | clean |
| Vulkan, the three parities again (scratch runner) | ended 03:50 | `parities_vulkan_taskF8_second.log` | the same as the first: apply passes, clause 12 0 differences, the stage parity's 6 differences at the substep's `liq_settle`, the boundary's 350 none in `lone_into_rest` |
| unit suite | ended 03:53 | `unit_taskF8.log` | 1059 run, 1059 passed, no script error, no warning |
| integration, headless | 03:53:52 to 03:53:55 | `integration_taskF8.log` | 11 run, 1 passed, 0 failed, 10 skipped, no script error |
| Vulkan | 03:53:52 to 04:09:48 | `windowed_vulkan_taskF8.log` | 11 run, 4 passed, 7 failed, no script error |
| Metal | 04:10:54 to 04:34:37 | `windowed_metal_taskF8.log` | 11 run, 4 passed, 7 failed, no script error; the engine's one `WARNING: Never signaled fence.`, as the base's |
| mutants (scratch copy, Vulkan, below) | 04:34:57 to 05:05:04 | `mutants_taskF8/` | every mutant red; `nolone` shows the scenarios' cause |

Driver lines (each log's line 2): Vulkan `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max`; Metal `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)`.

The scratch runner (`/private/tmp/claude-501/s/920716249564/scratchpad/f8/tools/run_some.gd`, never in the tree) carries the runners' guard against a bare `-d` run and runs the test files named after `--` with the integration runner's harness.

**ERROR lines.** Searched in both full logs and set against the window's base (`../amendment3/window/fix1_vulkan.log`, `fix1_metal.log`) with the numbers masked: the same lines, the same counts, but one: `Attempted to free invalid ID` 7 times for the base's 6, on both drivers. All seven stand in `liquid_gpu_smoke`'s case `_failed_read_is_loud`, which frees the pressure buffer `p` by hand and then cleans the solver up: the device logs the freed buffer once more and once each the uniform set of every stage that binds `p` (the test's own comment). `liq_settle_plan.glsl` binds `p` (the guard's pressure term), so the solver, which sets up every file of `STAGE_FILES`, holds one more such set. No compile error of a stage: the compile ERROR lines (`not_declared_anywhere`, the float conversion, "3 compilation errors") are the base's, the smoke test's own broken fixtures.

## By test

| test | base (`fix1`, both drivers) | Vulkan | Metal |
| --- | --- | --- | --- |
| rb_obstacle_mask_blocks_liquid | PASS | PASS | PASS |
| liquid_gpu_smoke | PASS | PASS | PASS |
| liquid_table_refused | PASS | PASS | PASS |
| liquid_parity_stages | FAIL | FAIL | FAIL |
| liquid_parity_tick | FAIL | FAIL | FAIL |
| liquid_gpu_driver | FAIL | FAIL | FAIL |
| liquid_parity_readback | FAIL | FAIL | FAIL |
| liquid_parity_apply | FAIL | **PASS** | **PASS** |
| liquid_parity_boundary | FAIL | FAIL | FAIL |
| liquid_lost_read | FAIL | FAIL | FAIL |
| liquid_scenarios_gpu | PASS | **FAIL** | **FAIL** |

Every test's line is the same on the two drivers once the times ("... ms", "... us"), the load averages and the name of the slowest settle run are masked: all eleven.

Against the base, with the same masks:

- `liquid_parity_apply` turns equal: 508 cases compared, 0 differences, on both drivers (the base: 511 differences, the S33 cases).
- `liquid_parity_stages`: 6 differences for the base's 372: `stage liq_settle = 5; 37 of 60 kept, two substeps = 1`, clause 1 alone (the substep's stages on the scenes, the device's substep still running the first law). Clause 12 now compares the flat law's stages: 0 differences (the base's 366 were the first law's stages against the twin's flat law). Left for Task F9.
- `liquid_parity_boundary`: 17 scenes for 16 (`lone_into_rest` added) and 144 points for 139; 350 differences for 366, by scene `golden 65, golden_unread 18, wash 67, laid 0, laid_unread 0, bubble 44, sky 11, burner 0, refusal 12, tail 34, mixed 21, spigot_over_rest 10, spigot_over_rest_unread 7, calm_two_removes 46, calm_two_removes_unread 14, rest 0, lone_into_rest 0`, every branch of `MUST_SEE` (21, the six S33 names among them) met. The first difference is the base's (`golden, tick 7, the readback: slot_count[608]: twin 7, gpu 8`). The scenes that differ are those whose substeps run the settle stage; left for Task F9.
- `liquid_parity_tick`: 479 differences for 483, the same first difference (`fill_pouring, substep 9 of the tick: particles[721]: twin 661563, gpu 649156`); the width box's device hash and its two last figures moved (`[69, 5251031294200673716, -6775241876139465877, 190, 197, 9, 10]` for the base's `[..., 1433972325552695852, 190, 199, 9, 12]`): the device's boundary divides a lone particle now. Left for Task F9.
- `liquid_parity_readback`, `liquid_gpu_driver`, `liquid_lost_read`: the base's line word for word. Left for Task F9.
- `liquid_scenarios_gpu` **fails now** (it passed in the base): 22 clauses fail, among them every hash the scenes pin that a lone particle reaches (`fill`, `fill_10`, `poured`, `bubble`, ...). The scenes are pinned to the device's own committed hashes, the first law's and a boundary without S33 (the window's README: "which stay the first law's until Task F9 re-pins them from the twin"); with S33 now in `liq_merge_split.glsl` the device divides lone particles at the boundary and the scenes move. The mutant `nolone` below (S33 turned off in the scratch copy's `liq_merge_split.glsl`, nothing else) shows the cause. Nothing re-pinned: Task F9 re-pins the twelve scenes from the twin.

## Clause 12 (the flat law's stages alone)

The line each driver printed (the counts are the twin's over the phases' plans of every case):

- Vulkan: `clause 12 compared 225 settle cases (225 states and scenes, of them 212 of the fixture, on 25 solvers; 2025 runs, 1125 over stale slots) in 134434 ms; liq_settle_plan compiled in 59.6 ms and liq_settle_apply in 12.6 ms; the twin's counts over the phases' plans: steps 40604, steps_most 5121, transfers 345, exchanges_wanted 246, exchanges_made 165, round4 2, seats 384, fall_pairs 42, way_skips 137, pairs of 3 classes 54, pairs of 4 classes or more 23, plans with two exchanges made 7, paced plans with two exchanges made 1, loud pairs with sediment taking part 42, holders with an order 125, due holders that gave the share and pay 3, receivers or takers moving against the way 6`; the slowest run `xshare_scene_5, liq_settle_flat_1 over stale slots, 51.4 ms`.
- Metal: the same line but the times (`in 167893 ms`, the compiles), the slowest run `sink_medium_of_two_substances, liq_settle_plan_3 and liq_settle_apply_3, 81.3 ms`.

Each case (every state of `LiquidSettleStates.cases()`, 212 with the 19 sweep seeds, and each of the 13 parity scenes after the twin's stages through advection with its lists built) ran, for each phase, the plan (its order words compared with the twin plan's, the op word's 8 flag bits and words 1 to 5) and then the apply (the state compared, every order word read back 0), then each phase whole (`liq_settle_flat_<phase>`) and the stage whole (`liq_settle_flat`), the last five again over slots that hold words past `live`: 0 differences on either driver. The clause fails if it compared fewer runs than it expects, if the cases are not more than the fixture's, if a count of the twin's plans is 0, if a stage name is unknown, or if a device state or order read is missing (none was).

## Mutants

Each in the scratch copy `/private/tmp/claude-501/s/920716249564/scratchpad/f8/mut` (`git archive HEAD` with the task's working files laid over it, imported once and again after each change of a shader), one change at a time by `tools/mutate.py`, the stages restored from a pristine copy after each run, run through the copy's own `tests/godot_safe.sh` on Vulkan with the scratch runner. Logs in `mutants_taskF8/`.

Every mutant run ran the test files named, on Vulkan (driver line `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` in each log), with no script error and no compile ERROR line. The stage parity fails in the window anyway on its 6 differences of clause 1 (`stage liq_settle = 5; 37 of 60 kept, two substeps = 1`, the unmutated tree's); a mutant is red when its differences go beyond those.

| mutant | the one change | time (PST) | tests | result |
| --- | --- | --- | --- | --- |
| `rounds3`: the plan's round bound at 3 | `liq_settle_plan.glsl`: `turn < SETTLE_ROUNDS` to `turn < 3` | 04:34:57 to 04:38:57 | stages | **red**: 16 differences, 10 beyond the window's: `liq_settle_plan_2`'s order words, `liq_settle_apply_2`, `liq_settle_flat_2` (and over stale slots), the same at phase 1, `liq_settle_flat` (and over stale slots); the first `case sweep 2320, stage liq_settle_plan_2, the order words: slot 1, word 0: twin 123, gpu 56` |
| `noseat`: the apply's seat not taken | `liq_settle_apply.glsl`: the seat's test `if ((op & OP_SEAT) != 0 && ...)` made `if (false && ...)` | 04:38:57 to 04:43:57 | stages | **red**: 73 differences, 67 beyond the window's, at every phase's apply, phase whole and the stage whole; the first `case share_upright, stage liq_settle_apply_3: particles[35]: twin 40, gpu 60` |
| `nofall`: `liqfall` off (no fall clause) | `liq_settle_plan.glsl`: `bool fall = loud && gravity ...` made `bool fall = false && ...` | 04:43:57 to 04:47:55 | stages | **red**: 24 differences, 18 beyond the window's: `liq_settle_flat` 7 (and 7 over stale slots), phase 2's plan, apply and phase whole; the first `case sweep 22, stage liq_settle_flat: particles[30]: twin 0, gpu -1` |
| `fallall`: `liqfall`'s class count of every class (`loudfall`'s) | `liq_settle_plan.glsl`: `bitCount(no_gas) >= 2` to `n_cls >= 2` | 04:47:55 to 04:50:19 | stages | **red**: 12 differences, 6 beyond the window's: phase 3's plan, apply and phase whole, the stage whole; the first `case scene gas_pocket after stage 14, stage liq_settle_plan_3, the order words: slot 72, word 0: twin 0, gpu 132` |
| `noway`: `loudway`'s amount exclusion off | `liq_settle_plan.glsl`, the exchanges' sums: `if (takes_part(i) && !passed(i) && !(way && moving_against(...)))` to `if (takes_part(i) && !passed(i))` (the deliveries keep their way) | 04:50:19 to 04:53:06 | stages | **red**: 38 differences, 32 beyond the window's, at phases 2 and 3 and the stage whole; the first `case sweep 46, stage liq_settle_plan_2, the order words: slot 0, word 0: twin 180, gpu 48` |
| `alone`: S33's "alone of its key" always true | `liq_merge_split.glsl`, `lone_divides`: the walk's test `if (j != i && ... && same_key(i, j))` made `if (false && ...)` | 04:53:06 to 04:59:56 | apply, boundary | **red**: the apply parity fails, 775 differences (the tree's 0), by case first `case size_mend_partner_and_ceiling, liq_merge_split = 3`; the boundary 741 differences for the tree's 350, every scene now (`lone_into_rest` 27, `laid` 77, `rest` 12, ...). Its 8 ERROR lines are the two tests' own refusals, as in the unmutated runs |
| `nolone`: S33 off (a check of `liquid_scenarios_gpu`'s cause, not a mutant of the brief) | `liq_merge_split.glsl`, `split_clause`: `|| lone_divides(...)` made `|| (false && lone_divides(...))` | 04:59:56 to 05:05:04 | scenarios | `liquid_scenarios_gpu` **passes**, 0 clauses failed, every committed hash read (the `fill` scene's `-607841409693636938` among them): its failure in the full runs is S33's on the device's boundary |

After each run the copy's stages were restored from the pristine copy (`diff -r` empty after the last). The mutants touched the scratch copy alone; the checkout's shaders were never changed for them.

## A seventh mutant, asked by the task's review and run by the controller (2026-12-27, 05:47 to 05:49 PST)

The context's item 3 asked for a count of "an exchange capped" in the parity's count line; the task took none (the cap is inside the twin's delivery, and the twin does not change). The review counted on the twin instead (its own headless runs): the delivery's cap decides 10 of clause 12's 225 cases, and the pure exchange's cap (`liq_settle_plan.glsl:612`) none: under the law it cannot be reached, so no mutant of that line can be seen. The review asked for the device's side of the first:

| mutant | the one change | tests | result |
|---|---|---|---|
| `nocap`: the delivery's cap not applied | `liq_settle_plan.glsl:383`, inside `if (cap > 0)`: `share = min(share, cap);` made `share = share;` | stages | red: **64 differences for the window's 6**, the 58 more all of clause 12: `liq_settle_plan_2`'s order words 7, `liq_settle_apply_2` 7, `liq_settle_flat_2` 7 and 7 over stale slots; `liq_settle_plan_3`'s order words 4, `liq_settle_apply_3` 4, `liq_settle_flat_3` 4 and 4 over stale slots; `liq_settle_flat` 7 and 7 over stale slots. The first of them: case `xshare_sorts_water`, `liq_settle_plan_3`, slot 0, word 1: twin 40448, gpu 80896 |

Run in the controller's own copy of `6f0e79c` (`git archive`, imported headless with no ERROR line; `diff` against the commit's file shows line 383 alone), through that copy's `tests/godot_safe.sh` on Vulkan with the task's scratch runner: `GODOT_SAFE_TIMEOUT=1500 tests/godot_safe.sh --path . --rendering-driver vulkan -d --script <scratch>/run_some.gd -- res://tests/integration/liquids/test_liquid_parity_stages.gd`. Log `mutants_taskF8/mutant_nocap_vulkan.log`: line 2 `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max`, no ERROR line, "no script error", 225 cases compared (2025 runs). So the device parity sees the capped delivery.

The controller's own gate on `6f0e79c` (05:09 to 05:46 PST, in the checkout): import clean; unit 1059 run, 1059 passed, no warning, no script error; headless integration 11 run, 1 passed, 10 skipped; the windowed runner on Vulkan and on Metal (the two driver lines as above) 11 run, 4 passed, 7 failed, no script error, each driver's eleven result lines equal to this record's logs word for word with the times masked, and the same 320 ERROR lines by kind and count.
