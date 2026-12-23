# Task 20, step 1: the settle stage's time by run, before the wiring (2026-12-23)

Task 20 puts the settle stage into the device's substep. The controller's order of work (ruling R310) measures before any wiring how long the stage's dispatches take, run by run, and hands back if one settle dispatch on any state takes 500 ms or more. The measurement gave 502.9 ms on Vulkan and 506.2 ms on Metal for one dispatch (phase 1 alone on `edge_fill_at_the_words_end`), so the task stopped there. **Nothing was wired, and nothing is committed.**

Clock times are PST, read from `date`. Every `-d` run went through `tests/godot_safe.sh` with stdin from `/dev/null` and a time limit. One Godot process ran at a time; the headless `game` queue is the exception (six probe processes, no window beside it). The probe lock was absent before each run. Crash reports: 2 Godot reports before the task (the newest of 2026-12-16), and 2 after.

## The runs

| run | time (PST) | load averages (1, 5, 15 min) | log | result |
| --- | --- | --- | --- | --- |
| the twin's settling probe, set `game`, six jobs at once (`SETTLING_JOBS=6 SETTLING_TIMEOUT=1800 SETTLING_LOCK=<the probe lock> tests/perf/liquids/settling/run_arm.sh task20 game@game:fill ... game@game:level`, no `-d`) | 09:07:16 to 09:11:32 | 1.40 1.32 1.52 before; 1.69 2.04 1.84 after | `logs/task20/game__game_*.log`, `logs/task20/queue.txt` | the six scenes' hashes equal those of Task 14's record (`logs/record/game.log`) bit for bit; every scene's `clauses []` |
| clause 12 alone, Vulkan (`tests/godot_safe.sh --path . --rendering-driver vulkan -d --script <scratch>/settle_only.gd`) | 09:11:58 to 09:12:51 | 1.50 1.99 1.82; 1.67 1.96 1.82 | `clause12_alone_vulkan_task20.log` | 1020 cases plain and 1020 over stale slots, 0 failures; `godot_safe: no script error (Godot's exit status 0).` |
| clause 12 alone, Metal (the same without the driver flag) | 09:13:03 to 09:13:56 | 1.56 1.93 1.81; 1.40 1.84 1.79 | `clause12_alone_metal_task20.log` | the same; the engine's one `WARNING: Never signaled fence.`; `godot_safe: no script error (Godot's exit status 0).` |
| import, on the tree as left (`timeout 300 godot --headless --import --path .`) | 09:15:14 to 09:15:15 | | | exit 0 |
| unit suite, the tree as left (`GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd`) | 09:15:15 to 09:19:44 | 1.62 1.78 1.76; 1.17 1.49 1.63 | `unit_task20_handback.log` | 1049 run, 1049 passed, no warning, `godot_safe: no script error (Godot's exit status 0).` |
| integration runner headless, the tree as left | 09:20:11 to 09:20:12 | 1.03 1.43 1.61 | `integration_task20_handback.log` | 11 run, 1 passed, 0 failed, 10 skipped; `godot_safe: no script error (Godot's exit status 0).` |

The scratch runner is Task 19's `settle_only.gd`, with only its comment changed. It calls `TestLiquidParityStages.compare_settle` alone.

## The twin's `game` set on this tree (for the device's four hashes, Step 4)

| scene | ticks run | CellTick hash at the last hash point | twin hash | clauses | Task 14's record |
| --- | --- | --- | --- | --- | --- |
| fill | 80 | -607841409693636938 | 6506968856538285947 | [] | equal |
| fill_10 | 75 | -3352230652952975550 | -4204966443411407862 | [] | equal |
| laid_scaled | 130 | 4544914863940141912 | 2888560320998282461 | [] | equal |
| poured | 160 | -4206206308385234683 | 4382220413277916255 | [] | equal |
| calm | 11 | -3305144201358942931 | -5961366963960923047 | (none read) | equal |
| level | 24 | 1545591180102074579 | -5877429945990932859 | (none read) | equal |

The probe runs laid_scaled for 130 ticks and poured for 160 (`SettlingScenes.GAME_TICKS`). `TestLiquidScenariosGpu.SCENES` runs them for 100 and 90. The device's hashes can be held to these figures only when the two tables agree, which is a Step 4 matter.

## Clause 12's runs, each one submission (`run_stage` records, submits and waits)

`liq_settle_<phase>` is one dispatch. `liq_settle` is the stage whole: 24 dispatches, the five of the cell lists before each phase. The times are milliseconds, timed around `run_stage` alone (the upload and the download fall outside the timer).

| state | run | Vulkan | Metal |
| --- | --- | --- | --- |
| edge_fill_at_the_words_end | liq_settle_0 | 1.5 | 4.3 |
| | liq_settle_0, stale slots | 0.3 | 0.2 |
| | **liq_settle_1** | **502.9** | **506.2** |
| | liq_settle_1, stale slots | 495.6 | 495.7 |
| | liq_settle_2 | 0.2 | 0.2 |
| | liq_settle_2, stale slots | 0.3 | 0.2 |
| | liq_settle_3 | 123.7 | 124.5 |
| | liq_settle_3, stale slots | 115.4 | 115.6 |
| | liq_settle (whole) | 632.8 | 634.5 |
| | liq_settle (whole), stale slots | 623.7 | 624.3 |
| | all ten | 2496.3 | 2505.7 |
| guard_closed_by_an_out_particle | liq_settle_0 / stale | 0.6 / 0.2 | 0.7 / 0.2 |
| | liq_settle_1 / stale | 42.7 / 42.3 | 42.7 / 42.2 |
| | liq_settle_2 / stale | 0.7 / 0.1 | 0.8 / 0.1 |
| | liq_settle_3 / stale | 0.5 / 0.1 | 0.9 / 0.2 |
| | liq_settle (whole) / stale | 43.0 / 42.5 | 43.1 / 42.5 |
| | all ten | 172.6 | 173.5 |

Clause 12's wall time was 44 436 ms on Vulkan and 44 516 ms on Metal. The stage compiled in 50.2 ms and 51.3 ms (Task 19's full runs: 17.7 and 19.8; its clause-alone runs: about 1.07 s).

`edge_fill_at_the_words_end` is the N1 edge state of `LiquidSettleStates._edge_cases`. It is a 13x10 ring whose cell 105 holds 2048 water particles (2047 whole cells and one a quantum short, 2^31 - 1 q), beside a single quantum in cell 106. Its pair runs by whole moves until the pass cap. The two cells are at x = 1 and 2, so the pair is one of phase 1. This explains why phase 1 alone holds nearly the whole cost; phase 3 holds 124 ms.

## What one wait covers (from the code)

- `LiquidGpuFrame.submit` submits everything recorded since the last submit. `LiquidGpuFrame.settle` is one `RenderingDevice.sync` for that submission. The gate takes the wait before the next record, write or read. So one wait covers one submission, whatever it holds.
- `LiquidGpuSolver.run_stage` records a stage's dispatches, submits once and waits. Each time above is therefore one submission: one dispatch for a phase, 24 for the whole stage.
- `LiquidGpuSolver.run_substeps(first, count)` records the call's opening check, then `count` times the substep's rows, and calls `_frame.submit()` once. A tick's call of twelve is one submission and one wait. Today that is 1 + 12 * 65 = 781 dispatches. With the stage wired it is 1 + 12 * 89 = 1069, holding twelve settle stages of 24 dispatches each.
- `LiquidGpuFrame.DOUBT_USEC` is 500_000. The frame treats a wait of 500 ms or more as in doubt, and the next write then asks the device for a proof.
- On Metal the driver gave up a wait after about 1002 ms (`timeout waiting for fence`). That figure is the REPORT's section "A device that fails a wait", recorded on Godot 4.6.2 on 2026-11-12 and 2026-11-15. It has not been taken again on 4.8.

## The work up to the stop

- Kept in the working tree (green by the runs below; uncommitted):
  - Clause 12 of `test_liquid_parity_stages.gd` prints each run's time, by stage and form, for the states of `TIMED_STATES` (the instrument of step 1).
  - Four comment-only riders: `_air_side_word`'s docstring (`liquid_edge_states.gd`); `_test_jacobi_rows`' docstring (`test_liquid_dispatch_plan.gd`); `dead_slot_pool`'s docstring re-wrapped (`test_liquid_parity_apply.gd`); and `liq_settle.glsl`'s header, which gains the clause on the functions' order (callee first). Its comment-stripped text is equal to the text before, blank lines aside.
- Written and then taken out of the tree, kept as a patch at `.superpowers/sdd/2026-11-23-liquid-settling/task-20-handback-full.patch` (the whole diff before they were taken out; it also holds what stays in the tree):
  - The headless tests of Step 1: `plan_dispatches_and_groups` with `liq_settle` among the stages, `plan_substep_rows` re-derived (89 and 90: 60 + 3 + 24 + 1 = 88, the turn, the spigot), and `plan_settle_dispatches` holding the stage in the substep between `liq_advect` and `liq_surface`.
  - The windowed derived counts: 65 and 66 to 89 and 90 (`test_liquid_gpu_driver.gd`, `test_liquid_parity_boundary.gd`, `test_liquid_scenarios_gpu.gd`), 781, 810 and 789 to 1069, 1098 and 1077, and 789 to 1077 in `test_liquid_parity_apply.gd`.
  - The rider that lays a full cell of water at (12, 8) of `edge_16`, over the AIR cell the obstacle bears. It is a new case of the stage parity, and no device run has held it but clause 12's (the scene after stage 14, equal on both drivers).
  These tests are red until the wiring, and the fixture is unproven, so they are not left in a tree that stays green.

# Task 20, steps 2 to 5, under rulings R311 and R312 (2026-12-23)

The controller answered the hand-back at step 1 with two rulings.
- **R311:** the 500 ms mark does not bind on the edge state for the wiring. It stays at step 5, for a tick's submission on the twelve 96x72 scenes.
- **R312:** `SCENES`' laid_scaled and poured take 130 and 160 ticks.

The patch was brought back into the tree, rider 3 with it, and the task went on from step 2. It stopped again at step 5: the poured scene's tick submissions pass 500 ms on both drivers. A second finding came up at step 4. With the settle stage in the substep, the readback parity's crowded-cell cost clause does not finish. **No pin was re-taken and nothing is committed.**

## The runs (PST, from `date`; every `-d` run through `tests/godot_safe.sh`, stdin `/dev/null`, one Godot process at a time; the probe lock absent before each)

| run | time | load (1 min) before / after | log | result |
| --- | --- | --- | --- | --- |
| twin, sink:1 by calls of twelve (scratch `sink_probe.gd`, headless) | 09:25:04 to 09:25:07 | 1.36 | (console) | 61 waiting substeps later read by clause 10; at rest after substep 81 with the hash 2388894800219281962 (sink:1's record); call 1's hash 2638287199084361692 = `SAVE_HASH` |
| unit, red (Step 1's three plan tests and the new clauses written; nothing wired) | 09:27:15 to 09:31:40 | 1.23 / 1.31 | `unit_red_task20.log` | 1049 run, 1046 passed, 3 failed (`plan_dispatches_and_groups`, `plan_substep_rows`, `plan_settle_dispatches`); `godot_safe: no script error (Godot's exit status 1).` |
| windowed runner, Vulkan, red | 09:32:41 to 09:38:19 | 1.08 / 1.79 | `windowed_red_vulkan_task20.log` | 11 run, 3 passed, 8 failed (the seven of the baseline and `liquid_parity_apply`, whose 789 is now 1077); `godot_safe: no script error (Godot's exit status 1).` |
| windowed runner, Vulkan, every line (the wiring in; `LISTED` and the two literal 8s at 100_000) | 09:39:27 to 09:57:47 | 1.58 / 0.47 | `all_lines_vulkan_task20.log` | `godot_safe: RUN STOPPED: it ran past 1100 s` during `liquid_parity_readback`; no result printed |
| `liquid_parity_readback` alone (scratch `one_test.gd`), Vulkan | 09:59:25 to 10:24:25 | | `all_lines_vulkan_task20_readback.log` | `RUN STOPPED: it ran past 1500 s`, in clause 7's crowded cell (below) |
| crowded cell, twin (scratch `crowd_probe.gd`, headless) | 10:24:53 to 10:24:54 | | `crowd_twin_task20.log` | `RUN STOPPED: it met more than 100 script errors`: `LiqSettlePair: a key word is outside the table or the kinds` (the fixture's solute id 9 against a table of nine ids, 0 to 8) |
| crowded cell, id 9 dropped, twin | 10:25:51 to 10:26:03 | | `crowd_twin_task20.log` | each phase alone on the laid state takes 36 to 59 ms and moves nothing; one substep takes 11 282 ms; `no script error` |
| crowded cell, id 9 dropped, device, Vulkan | 10:26:15 to 10:31:15 | 0.84 | `crowd_device_vulkan_task20.log` | phases alone take 159, 16, 150 and 16 ms, the stage whole 350 ms; one substep did not finish in 290 s; `RUN STOPPED: it ran past 300 s` |
| crowded cell after the twin's stages 1 to 14, twin (scratch `crowd_stages.gd`) | 10:33:47 to 10:33:59 | | `crowd_twin_task20.log` | phases 0 to 3: 1596, 744, 6091 and 2635 ms, each pair at the pass cap (32 passes) |
| the same, device, phase 0 | 10:34:08 to 10:49:08 | | `crowd_device_vulkan_task20.log` | phase 0 alone did not finish in 900 s; `RUN STOPPED` |
| crowded cell of N particles, phases 0 and 2, twin and device (scratch `crowd_scale.gd`) | 10:49:44 to 10:49:46 | | `crowd_scale_vulkan_task20.log` | N = 64, 128, 256 and 512 (under a cell's fill, so the pair is not loud): device 4 to 25 ms, twin 1 to 8 ms, equal |
| the same, N = 1200 (over a cell, loud) | 10:51:59 to 11:01:59 | | `crowd_scale_vulkan_task20.log` | phase 0: twin 511 ms, **device 399 814.6 ms**, equal; then `RUN STOPPED` at 600 s in phase 2 |
| six GPU tests, every line, Vulkan (one process, `one_test.gd`) | 11:02:29 to 11:06:42 | | `all_lines_vulkan_task20_six.log` | stages, tick, driver, apply and boundary PASS with 0 differences; lost read FAIL with 1 difference (below); `godot_safe: no script error (Godot's exit status 1).` |
| readback parity, crowded timing left out (scratch copy) | 11:09:29 to 11:09:51 | | `all_lines_vulkan_task20_readback_nocrowd.log` | 0 differences; fails only on its own count of cost lines (2, not 3, the copy's cut) |
| step 5, tick submissions, Vulkan (scratch `submissions.gd`) | 11:10:01 to 11:11:14 | 1.02 to 1.87 | `submissions_vulkan_task20.log` | below; `no script error` |
| the same, Vulkan, fill, poured and wash again, with counts | 11:13:14 to 11:14:09 | 1.08 / 0.75 | `submissions_vulkan_task20.log` | poured repeats |
| step 5, Metal | 11:14:19 to 11:15:32 | 0.63 / 0.67 | `submissions_metal_task20.log` | below; no error and no warning logged; crash reports 2 before and 2 after |
| rider 3's cells, twin (scratch `rider3.gd`, headless) | 11:15:52 to 11:15:53 | | `rider3_task20.log` | after stage 3c: (12, 8) FLUID over (12, 9) AIR with p_air 1638, beside (15, 12) FLUID over (15, 13) AIR with p_air 624 |
| unit, the wired tree | 11:16:02 to 11:20:57 | 0.85 / 4.12 | `unit_wired_task20.log` | 1049 run, 1048 passed, 1 failed: `shaders_every_submit_binds_the_driver_or_the_scalars` (a derived count, 30 lists, now 31: re-derived) |
| unit, the wired tree with that count re-derived (`tests/unit/test_liquid_shaders.gd`: 19 substep names among 20, 28 names, 31 lists) | 11:21:47 to 11:26:43 | 3.01 / 1.93 (other work on the machine; no timing is read from this run) | `unit_wired2_task20.log` | 1049 run, 1049 passed, no warning; `godot_safe: no script error (Godot's exit status 0).` |
| integration runner headless, the wired tree | 11:27:36 to 11:27:38 | | `integration_wired_task20.log` | 11 run, 1 passed, 10 skipped; `godot_safe: no script error (Godot's exit status 0).` |

The scratch runners are kept as `.gd.txt` files in `.superpowers/sdd/2026-11-23-liquid-settling/task-20-scratch/`, out of the tree.

## Step 4's every-line run, kind by kind against Task 17's tally (Vulkan)

| test | Task 17's tally | now |
| --- | --- | --- |
| stage parity | 2: cell_start 1, particles 1 (the whole-substep forms) | 0 differences; `driver []`; both whole-substep forms equal ("two substeps over the stale pool's particles past `live` to leave the twin's state with [37, 0] of its 60 kept") |
| tick parity | 177: cell_start 91, particles 86 | 0, with clauses 10 and 11 new and passing |
| driver | 4: particles | 0, with clause 16 new and passing |
| readback | 34: particles 13, cell_start 8, slot_substance 11, slot_count 2 | 0 differences on clauses 1 to 6 (the scratch copy); clause 7's crowded cell does not end |
| apply | (passed) | 0 (1077) |
| boundary | 372, every kind | 0 differences, 16 scenes |
| lost read | 3: cell_start after an upload behind a loss, [verdict, run, skipped], clause 3 | 2 of 3 gone. The one left is clause 20's pin `[1, 42, 6, 0, 0, 0, 3]`: the device now reads `[1, 44, 4, ...]`, and `ran_and_sleeps` compares it with the twin beside it and finds it equal (no "the twin's" line), so the 42 and 6 pin the old law |
| scenarios | 35 clauses | not run whole: step 5 stopped first (below); its four hashes on the device are held by the step-5 runs |

## Step 5: the longest submission of a tick (one call of twelve, recorded, submitted and waited for), the twelve 96x72 scenes

| scene | ticks | Vulkan longest (tick) / mean, ms | Metal longest (tick) / mean, ms | calls at or over 100 ms / 500 ms (both drivers) | CellTick hash at the last hash point (both drivers) |
| --- | --- | --- | --- | --- | --- |
| fill | 80 | 88.8 (51) / 46.3; again 88.9 | 88.3 (51) / 46.6 | 0 / 0 | -607841409693636938 = the twin's |
| fill_10 | 75 | 53.4 (30) / 27.9 | 53.0 (30) / 27.7 | 0 / 0 | -3352230652952975550 = the twin's |
| laid | 60 | 44.8 / 37.8 | 44.6 / 37.5 | 0 / 0 | 5631548653964183950 |
| laid_scaled | 130 | 45.9 (50) / 30.0 | 45.3 (20) / 29.7 | 0 / 0 | 4544914863940141912 = the twin's |
| level | 24 | 28.1 (1) / 4.3 | 27.9 (1) / 4.4 | 0 / 0 | 1545591180102074579 = the twin's (GOLDEN_96_LEVEL is -4124378582690384116) |
| **poured** | 160 | **1085.6 (58)** / 243.5; again **1091.4** | **1088.2 (58)** / 244.0 | **89 / 22** | -4206206308385234683 = the twin's |
| calm | 11 | 26.9 / 3.8 | 29.2 / 4.1 | 0 / 0 | -3305144201358942931 = the twin's |
| calm_fixed | 8 | 26.3 / 5.5 | 26.5 / 5.6 | 0 / 0 | 6659860000161495991 |
| bubble | 34 | 47.3 / 12.0 | 46.7 / 12.0 | 0 / 0 | -5107289595792772519 |
| wash | 60 | 106.9 (53) / 55.6 | 106.9 (53) / 54.8 | 2 on Vulkan, 1 on Metal / 0 | 10458800410092856 |
| drop | 40 | 42.0 / 6.7 | 41.8 / 6.7 | 0 / 0 | -3779104518951670680 |
| ledge | 32 | 43.9 / 16.7 | 44.5 / 16.7 | 0 / 0 | -4447452997344143391 |

- Recording a call takes 3 to 8 ms; the rest is the wait.
- poured's 22 calls at or over 500 ms fall in ticks 44 to 69, just after the spigot stops at tick 40. On Vulkan they are (tick: ms) 44: 735, 48: 584, 49: 645, 50: 518, 51: 536, 52: 625, 53: 526, 55: 748, 56: 889, 57: 1062, 58: 1091, 59: 701, 60: 769, 61: 626, 62: 844, 63: 1073, 64: 1055, 65: 997, 66: 743, 67: 606, 68: 531 and 69: 519. Metal's are within 1 % of these.
- On Godot 4.8, Metal waited through 1083.6 ms without giving up, logging nothing. That is past the 1 002 ms that 4.6.2 gave up at.
- Against the marks: every scene but poured stays under the tick's 100 ms, except wash at 106.9 ms (2 calls on Vulkan, 1 on Metal). poured passes the doubt's 500 ms 22 times and Metal's old wait of 1 002 ms 4 times.

## The crowded cell (the readback parity's clause 7)

`LiquidReadbackStates.a_crowded_cell()` is 16x16 with no wall. It holds 4096 particles in cell (8, 8): five keys, amounts of 1000 to 1006 q each (slivers), and a third solute id, 9, on every 97th particle against a table of ids 0 to 8.

`costs()` reads it back 13 times, each behind a frame of two substeps that is waited for. Wired, the settle stage meets it in every substep, and two things follow.
- The id 9 is outside the settle stage's keys. The twin asserts on it (`LiqSettlePair: a key word is outside the table or the kinds`). The device has no such guard, and `LiquidStateRange` does not refuse the state at upload.
- With the id dropped, the pair of an over-full cell runs to the pass cap in each phase. That takes the twin 11 s a substep and the device minutes a phase. At 1200 particles phase 0 takes the twin 511 ms and the device 399.8 s, with the words equal. The device's form walks a pair's members inside walks of them (`swaps`, `exchange_shares` and the per-key helpers, with no hash map), so its cost grows far faster than the twin's.

No game scene comes near such a cell. Step 5's figures show it: the largest tick submission comes from poured's mixing.

## Rider 3

The twin, headless, shows the new cell (12, 8) FLUID over (12, 9), a pressing AIR cell (p_air 1638). This is the second such case after (15, 12) over (15, 13). The stage parity and the tick parity pass with it on Vulkan. Metal was not run.

## Re-taken figures

None. No pin was re-taken, because step 5's stop comes before the pins.

# Task 20, part 3: under rulings R313 to R315 (2026-12-23), stopped at the order's step 2

R313 lifted step 5's mark under its two conditions. R314 changed the crowd's line of the readback parity's clause 7. R315 left the missing key guard, `LiquidStateRange` and the stage's cost alone; the crowd-scale figures above stand. Nothing was pinned: the whole windowed run showed failures of derived clauses beside the pins, and the order calls that a hand-back.

## The runs (PST, from `date`; every `-d` run through `tests/godot_safe.sh`, stdin `/dev/null`, one Godot process at a time; the probe lock absent before each)

| run | start | end | load (1 min) before / after | log | wrapper |
| --- | --- | --- | --- | --- | --- |
| the readback parity alone, Vulkan, every line (R314) | 11:32:57 | 11:33:25 | 1.55 / 2.08 | `readback_r314_vulkan_task20.log` | no script error, exit 0 |
| the whole windowed runner, Vulkan, LISTED raised | 11:33:36 | 11:42:58 | 1.84 / 4.85 | `all_lines_vulkan_task20_whole.log` | no script error, exit 1 (2 tests failed) |
| the twelve 96x72 scenes on the twin, headless, judged as the device's | 11:44:21 | 12:01:11 | 4.26 / 5.30 (headless, not timed) | `scenes_twin_task20.log` | no script error, exit 0 |
| the three derived clauses on the twin, headless | 12:02:35 | 12:04:47 | 3.48 / 3.93 | `derived_twin_task20.log` | no script error, exit 0 |

LISTED was restored after the whole run. All eight files were compared with their copies taken before the raise, and all are the same. Crash reports: 2 before the runs, 2 after.

## R314: the crowd's readbacks follow a waited upload

`readback_time` takes a third preparation: given `laid`, each readback, timed or not, follows `upload_state(laid)` and `settle()`. The crowd's line passes the fixture itself, so `a_crowded_cell()` is unchanged. The sandbox's two lines keep their two substeps and their hold. A readback that is not held, and that the solver does not count as run (`readbacks_run` does not rise by one), is now a line of failures. No such line came.

The readback parity alone on Vulkan passed with 0 differences on all seven clauses, in 26.7 s. The crowd's figure is now "mean 927 us and max 984 us over 12 readbacks, 1 read(s)". The last recorded one, behind two substeps, before the wiring (`windowed_red_vulkan_task20.log`), is "mean 539 us and max 588 us". The two do not measure the same work. The old figure is a readback built after two substeps that left the crowded cell as the stages made it. The new one is a readback built after an upload that rewrote every buffer with the fixture. The settle stage, which takes 15 minutes or more on that cell, is out of the measure.

## The whole windowed runner on Vulkan, every line

It ended in 562 s, at 9 of 11 passed. Every test but two passed with 0 differences: stages, tick (clauses 10 and 11 among them), driver (clause 16), readback (crowd line included), apply, boundary, smoke, refused table and mask.

- **liquid_lost_read** failed with 1 difference, clause 20's pin: `[1, 44, 4, 0, 0, 0, 3]`, not `[1, 42, 6, 0, 0, 0, 3]`.
- **liquid_scenarios_gpu** failed 38 clauses. Every scene's device hash equals the twin's hash at the same tick count, on all three runs of each scene:

| scene | ticks | hash (device = twin) |
| --- | --- | --- |
| fill | 80 | -607841409693636938 |
| fill_10 | 75 | -3352230652952975550 |
| laid | 60 | 5631548653964183950 |
| laid_scaled | 100 | 4544914863940141912 (the twin's at 130 too: asleep from 95) |
| level | 24 | 1545591180102074579 |
| poured | 90 | 3362312093341433603 (at 160: -4206206308385234683, as step 5) |
| calm | 11 | -3305144201358942931 (the pin) |
| calm_fixed | 8 | 6659860000161495991 (the pin) |
| bubble | 34 | -5107289595792772519 |
| wash | 60 | 10458800410092856 |
| drop | 40 | -3779104518951670680 |
| ledge | 32 | -4447452997344143391 |

The twin, judged by the test's own `judge` on its own facts, fails the same clauses with the same figures as the device. The only extra is "the readbacks that took the slow road: -1", which the twin has no count for.

The four rest scenes' `LiquidScenarios96.rest_clauses` on the twin (laid_scaled and poured at 130 and 160 ticks) are all `[]`.

The failures are of three kinds:

1. **Pins by replay and the UNMET clauses' pins.** These are expected:
   - `GOLDEN_96_*` other than calm and calm_fixed, and the save-and-load's GOLDEN_96_FILL;
   - FILL_*, FILL_10_*, LAID_ASLEEP, LAID_MOVED, the laid requests, LAID_SCALED_*, POURED_*;
   - BUBBLE_REST, WASH_*, DROP_*, LEDGE_WOKEN.
2. **Laid's "ends asleep" clause.** `asleep_from` is -1 at the scene's 60 ticks. The pool is still at tick 50 (moving 0, speed 0), yet it runs all twelve substeps of ticks 50 to 59 and five of tick 60. It sleeps from tick 61 on, which a run to 120 ticks shows. The clause holds one tick past the scene's length, so either LAID's ticks or the clause would change.
3. **Two derived clauses that the settle stage turns false, on the twin as on the device:**
   - **bubble, "SET_ENERGY edits while the bubble lives and at its credit": 23, derived 0.** The derivation is "at ambient the heat pass moves no energy across a pool cell's faces". With the settle stage, the pool's cells carry other energies after the bubble's passage. Tick 4 sends 17 SET_ENERGY edits (pool cells 6667 to 6678 at 4_072_109 to 4_795_004, beside the ambient cell's 4_800_512, and air cells 6575 to 6578). Ticks 5, 6 and 7 send 3 each.
   - **ledge, "[particles in the painted cell, in the cell above it]" at tick 13: [0, 1], derived [0, LEDGE_FILM] = [0, 3].** The three eighths pushed out of the new obstacle do not stay as three in the cell above. At tick 13 that cell holds one particle of 115_200, and the cell above-right holds two of 81_920 (live 291 to 292). At tick 14 those two fall into the cell on the right. The water clause holds.

Neither derived clause is a pin, and neither is a difference between the twin and the device. Each is a consequence of the settle law for what the scene's docstring derives. The order names only the scenarios' pins, lost read clause 20 and GOLDEN_96_LEVEL, so this is a hand-back. Nothing was pinned.

## Where the order stands

- Step 1 (R314) is done.
- Step 2 ended and showed the kinds above.
- Steps 3 to 7 are not begun.
- The stall probe has not run.
- No pin is changed.
- Nothing is committed.

# Task 20, part 4: under rulings R316 and R317 (2026-12-23), stopped at the bubble's edits

R317 asks for a check on the twin, headless, before the bubble's clause changes. For each of the 23 SET_ENERGY edits of ticks 3 to 6, it asks for the cell, the energy sent, the cell's contents, and the integer relation that ties the energy to the contents at ambient. The check ran (`bubble_edits_twin_task20.log`, 12:10:08 to 12:10:18 PST, load 3.07, scratch `bubble_edits.gd`). The first try was refused by Godot's parser at a const in the scratch. It was fixed and run again; the wrapper reported no script error. Nothing in the tree changed: R316 and the ledge's part of R317 were not begun.

## What holds for all 23

- **The apply's rule holds exactly.** Every one of the 23 edits (17 at tick 4, 3 at tick 5, 3 at tick 6, none at tick 3) is on a cell whose world holds liquid beside gas. Its figure is that cell's `CellWorld.liquid_energy_share` at the hash point: figure minus share is 0 in all 23. No refused merge portion enters. This is the headless model's relation (`_test_scenario_4_bubble_to_atmosphere`, ticks 3 to 7).
- **Each cell's world energy is the merge plus the gas's energy.** The merge is the sum of the cell's particles' energies.
- **The bubble keeps the trap's 179.** On tick 4's cell 6672, the steam particle holds 131_072 at 179.

## What does not hold exactly: the figure against the ambient energy of the cell's water

Let r_w = 4_800_512 / 2^30, water's ambient energy per fine mass; m_L, m_G and M the cell's liquid, gas and total fine masses; E_gas the world's gas energy in the cell. Then figure - r_w m_L = (δ_L + γ) m_L / M - (the share's floor, under 1), where:

- **δ_L = merge - r_w m_L** is the deviation the cell's particles carry.
- **γ = E_gas - r_w m_G** is the gas's energy below water's ambient per fine mass.

The γ term can be derived. Air's ambient energy is formed from a full cell's coarse figure: 1378 against the fine chain's 1382, per `CellWorld.ambient_energy_of`. So air sits 0.3 % under water per fine mass, and |γ| ≤ (r_w - 1378/309_165) × 309_165 + 1 = 4.22 + 1. In the air row's cells γ is -3.3 to -4.2. In the pool's cells it is -1.1 to +1.9.

The δ_L term has no bound I can derive by hand. In ticks 3 to 6 it runs from -5.14 to +6.02. Its source is the apply's partition: in the calm pool, every eighth gets floor(F × m_i / M), which is 600_063, one below its ambient 600_064, and the lowest live index takes the remainder, 600_069. The settle stage then moves those particles and passes shares between them. A share's floor conserves the total deviation and moves under one quantum from receiver to giver, but the stage carries whole remainders from cell to cell. Two examples:

- Cell 6675 at tick 4 lost its remainder particle and reads -5.14.
- Cell 6673 at tick 6 gathered two, with deviations 3, 1, 1, 2, 1, 1 and 1 after the apply, and reads +5.70.

A cell's δ_L is the sum of what its particles carry. That sum is bounded by the particles' own deviations, and those grow by under one quantum for each share received; I see no closed bound for that.

Figure minus the ambient energy of the cell's water, over the 23 edits: -6 to +7 quanta. The extremes are -6 at 6675 on tick 4 (water 1_046_101, ambient 4_789_181, figure 4_789_175) and +7 at 6673 on tick 6 (ambient 4_749_928, figure 4_749_935). The largest is 1.5 ppm of the cell's energy.

R317 says an edit whose energy is not ambient for its contents beyond a bound I can derive is a hand-back with the table. Here, the one relation that holds for all 23 is the apply's rule, which is the headless model's clause. The ambient part holds only up to δ_L, for which I can name the source but derive no bound. So this is a hand-back.

## The table: the 23 SET_ENERGY edits of ticks 3 to 6 (the twin, headless)

The merge is before the apply. The particles' deviations are after it, from the partition of the figure. "Ambient" is `ambient_energy_of` of the cell's liquid amount; for cell 6672 at tick 4 it is by fine mass, the steam's 40_256 included.

| tick | cell (col, row) | figure sent | liquid_energy_share | merge (the particles' sum) | world energy | water amount | ambient by fine | figure - ambient | merge - ambient | gas portions (the world) | water particles: count; energy - ambient_energy_of(amount) each | steam |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 4 | 6575 (47, 68) | 475932 | 475932 | 475937 | 477178 | 103959 | 475937 | -5 | +0 | air 944617 (fine 278514, ambient 1241) | 1; -5 |  |
| 4 | 6576 (48, 68) | 621527 | 621527 | 621531 | 622731 | 135760 | 621526 | 1 | +5 | air 912808 (fine 269135, ambient 1199) | 2; 2,0 |  |
| 4 | 6577 (49, 68) | 454251 | 454251 | 454255 | 455503 | 99223 | 454255 | -4 | +0 | air 949353 (fine 279910, ambient 1247) | 1; -4 |  |
| 4 | 6578 (50, 68) | 427660 | 427660 | 427665 | 428920 | 93415 | 427665 | -5 | +0 | air 955161 (fine 281622, ambient 1255) | 1; -5 |  |
| 4 | 6667 (43, 69) | 4795004 | 4795004 | 4795006 | 4795074 | 1047373 | 4795004 | 0 | +2 | air 52427 (fine 15457, ambient 68) | 8; 6,0,-1,-1,-1,-1,-1,-1 |  |
| 4 | 6668 (44, 69) | 4787802 | 4787802 | 4787804 | 4787872 | 1045800 | 4787803 | -1 | +1 | air 52427 (fine 15457, ambient 68) | 8; 4,-1,0,0,0,-1,-1,-1 |  |
| 4 | 6669 (45, 69) | 4783072 | 4783072 | 4783073 | 4783142 | 1044767 | 4783073 | -1 | +0 | air 52428 (fine 15458, ambient 68) | 8; 5,0,0,-1,-1,-1,-1,-1 |  |
| 4 | 6670 (46, 69) | 4789002 | 4789002 | 4789003 | 4789072 | 1046063 | 4789007 | -5 | -4 | air 52428 (fine 15458, ambient 68) | 8; 2,0,-1,-1,-1,-1,-1,-1 |  |
| 4 | 6671 (47, 69) | 4636167 | 4636167 | 4636168 | 4636237 | 1012678 | 4636166 | 1 | +2 | air 52427 (fine 15457, ambient 68) | 7; 2,0,0,0,0,0,0 |  |
| 4 | 6672 (48, 69) | 4072109 | 4072109 | 4072110 | 4072179 | 1020504 | 4072110 | -1 | +0 | air 52427 (fine 15457, ambient 68) | 7; 5,0,0,-1,-1,-1,-1 | steam particle 131072 at 179 |
| 4 | 6673 (49, 69) | 4628183 | 4628183 | 4628184 | 4628253 | 1010934 | 4628182 | 1 | +2 | air 52427 (fine 15457, ambient 68) | 7; 2,0,0,0,0,1,0 |  |
| 4 | 6674 (50, 69) | 4587417 | 4587417 | 4587418 | 4587487 | 1002030 | 4587418 | -1 | +0 | air 52428 (fine 15458, ambient 68) | 7; 4,0,0,-1,-1,-1,0 |  |
| 4 | 6675 (51, 69) | 4789175 | 4789175 | 4789176 | 4789245 | 1046101 | 4789181 | -6 | -5 | air 52428 (fine 15458, ambient 68) | 8; 1,0,-1,-1,-1,-1,-1,-1 |  |
| 4 | 6676 (52, 69) | 4780224 | 4780224 | 4780226 | 4780294 | 1044145 | 4780226 | -2 | +0 | air 52428 (fine 15458, ambient 68) | 8; 4,0,0,0,-1,-1,-1,-1 |  |
| 4 | 6677 (53, 69) | 4785696 | 4785696 | 4785698 | 4785766 | 1045340 | 4785697 | -1 | +1 | air 52427 (fine 15457, ambient 68) | 8; 4,0,0,0,0,-1,-1,-1 |  |
| 4 | 6678 (54, 69) | 4793131 | 4793131 | 4793133 | 4793201 | 1046964 | 4793132 | -1 | +1 | air 52427 (fine 15457, ambient 68) | 8; 6,0,0,-1,-1,-1,-1,-1 |  |
| 4 | 6768 (48, 70) | 4200447 | 4200447 | 4200448 | 4200620 | 917504 | 4200448 | -1 | +0 | air 131072 (fine 38645, ambient 172) | 7; 5,-1,-1,-1,-1,-1,-1 |  |
| 5 | 6576 (48, 68) | 372202 | 372202 | 372203 | 373478 | 81299 | 372196 | 6 | +7 | air 967248 (fine 285186, ambient 1271) | 2; 4,2 |  |
| 5 | 6666 (42, 69) | 4797754 | 4797754 | 4797756 | 4797824 | 1047974 | 4797755 | -1 | +1 | air 52427 (fine 15457, ambient 68) | 8; 6,-1,-1,-1,-1,-1,-1,-1 |  |
| 5 | 6679 (55, 69) | 4795196 | 4795196 | 4795198 | 4795266 | 1047415 | 4795196 | 0 | +2 | air 52427 (fine 15457, ambient 68) | 8; 6,0,-1,-1,-1,-1,-1,-1 |  |
| 6 | 6575 (47, 68) | 152507 | 152507 | 152509 | 153846 | 33312 | 152506 | 1 | +3 | air 1015201 (fine 299325, ambient 1334); steam 9 (fine 2, ambient 0) | 1; 1 |  |
| 6 | 6672 (48, 69) | 4736810 | 4736810 | 4736809 | 4736880 | 1034662 | 4736811 | -1 | -2 | air 52427 (fine 15457, ambient 68) | 9; 4,0,0,0,0,-1,0,0,-1 |  |
| 6 | 6673 (49, 69) | 4749935 | 4749935 | 4749934 | 4750005 | 1037527 | 4749928 | 7 | +6 | air 52427 (fine 15457, ambient 68) | 7; 3,1,1,2,1,1,1 |  |

## The decomposition, row by row (r_w = 4_800_512 / 2^30)

| tick | cell | figure - r_w m_L | δ_L = merge - r_w m_L (carried by the particles) | γ = E_gas - r_w m_G (the gas below water's ambient per fine mass) | (δ_L + γ) m_L / M | floor's part |
| --- | --- | --- | --- | --- | --- | --- |
| 4 | 6575 | -5.30 | -0.30 | -4.19 | -4.47 | -0.82 |
| 4 | 6576 | 0.75 | 4.75 | -3.26 | 1.49 | -0.74 |
| 4 | 6577 | -4.30 | -0.30 | -3.43 | -3.72 | -0.58 |
| 4 | 6578 | -5.55 | -0.55 | -4.08 | -4.62 | -0.93 |
| 4 | 6667 | -0.52 | 1.48 | -1.11 | 0.38 | -0.89 |
| 4 | 6668 | -1.12 | 0.88 | -1.11 | -0.23 | -0.89 |
| 4 | 6669 | -1.92 | -0.92 | -0.11 | -1.03 | -0.89 |
| 4 | 6670 | -5.17 | -4.17 | -0.11 | -4.28 | -0.89 |
| 4 | 6671 | 0.53 | 1.53 | -0.11 | 1.43 | -0.89 |
| 4 | 6672 | -1.85 | -0.85 | -0.11 | -0.96 | -0.89 |
| 4 | 6673 | 0.78 | 1.78 | -0.11 | 1.68 | -0.89 |
| 4 | 6674 | -1.59 | -0.59 | -0.11 | -0.70 | -0.89 |
| 4 | 6675 | -6.14 | -5.14 | -0.11 | -5.25 | -0.89 |
| 4 | 6676 | -2.33 | -0.33 | -1.11 | -1.44 | -0.89 |
| 4 | 6677 | -1.19 | 0.81 | -1.11 | -0.29 | -0.89 |
| 4 | 6678 | -1.06 | 0.94 | -1.11 | -0.17 | -0.89 |
| 4 | 6768 | -1.00 | 0.00 | -0.78 | -0.78 | -0.22 |
| 5 | 6576 | 5.02 | 6.02 | -0.02 | 5.98 | -0.96 |
| 5 | 6666 | -1.97 | 0.03 | -1.11 | -1.07 | -0.89 |
| 5 | 6679 | -0.80 | 1.20 | -1.11 | 0.10 | -0.89 |
| 6 | 6575 | 0.50 | 2.50 | -1.24 | 1.25 | -0.75 |
| 6 | 6672 | -1.97 | -2.97 | 1.89 | -1.07 | -0.89 |
| 6 | 6673 | 6.70 | 5.70 | 1.89 | 7.60 | -0.89 |

At tick 7 (in the headless model's range, outside the windowed clause's 3 to 6), the three edits run -18, +2 and +3 against ambient. The -18 is on 6575, where the world's gas holds 145 of steam left by the bubble. There the world's energy is 13 under the ambient sum of the cell's portions.

# Task 20, part 5: under rulings R316 to R318 (2026-12-23), to the end

Parts 1 to 4 stand as written. In this part:

- R316 set laid's length.
- R317 split the ledge's clause and asked for the bubble's check (part 4).
- R318 gave the bubble's clause its form.
- R313's conditions a and b and R314 (part 3) are answered below.
- R315 held: the missing key guard, `LiquidStateRange`, the stage's cost and every stage line are untouched, and the crowd-scale figures stand in part 2.
- R311 and R312 acted in part 2. R312's 130 and 160 ticks are in `SCENES`.

## What changed in `test_liquid_scenarios_gpu.gd`

- **R312 and R316.** `SCENES`: laid runs 70 ticks (was 60), laid_scaled 130 (was 100), poured 160 (was 90). Laid's comment says why it runs 70: under the settle stage it is asleep from tick 61, and the old 60 was five ticks past the old law's 55.
- **The brief's Step 4.** The judges of fill, fill_10, laid_scaled and poured read `LiquidScenarios96.rest_clauses` on the device's facts, and each expects them empty. `facts()` now sets `f["readings"] = C.rest_readings(last)`. No clause is labelled UNMET. `stale_unmet` and its calls are gone, and so is `open_width`, whose one caller it was. The header and the four docstrings now describe the scenes as met.
- **Pins that were labelled UNMET** stay pins by replay, without the label:
  - fill's moving, speed, sleep and flat figures;
  - fill_10's still tick, rest row and flat figures;
  - laid_scaled's and poured's end figures, layers, traps and sky.
- **Two pins changed form, and the rulings let me decide that:**
  - laid_scaled's and poured's "every substep from tick 11 on was run" flag became the tick from which every substep is skipped (`LAID_SCALED_END` and `POURED_END` are now [asleep from, moving, speed]).
  - laid_scaled's mercury, half a cell less while LAID_SCALED_SKY was not 0, is now whole, 24 cells.
- **fill_10's guard.** "The pins say the pool rests at a tick's edge: the scene does not show a rest in the middle of a tick" would fire under the settle stage. fill_10 now comes to rest at a tick's edge: 12 substeps run before the first hash point at rest, none slept through. I decided this myself, as a guard on a pin and not a derived clause. The guard now says "the pins say the pool does not come to rest" (`FILL_10_STILL < 0`). The rest in the middle of a tick is the scene drop's to show; its guard stands, and its pins [10, 7, 5] show it.
- **R318, the bubble.**
  - **Derived:** every SET_ENERGY of ticks 3 to 6 lands on a cell whose world holds liquid beside gas, and carries that cell's `liquid_energy_share`. The new `bubble_own` rows hold [tick, cell, figure, share, both held, distance]. This is the clause of the headless scenario 4.
  - **Pinned by replay, as observed:** `BUBBLE_SET_ENERGIES` [0, 17, 3, 3] by tick, and `BUBBLE_AMBIENT_BAND` [-6, 7]. The band is the distance from the ambient energy of the cell's liquid, `ambient_energy_of` summed over the cell's liquid-owned portions (the steam's 179 is included where the bubble stands; that is the one choice of wording I made). The docstring gives the three-part split: the air's part, derived and at most 5.22 quanta; the floor, under 1; and the remainders the particles carry from the calm pool's partition, with no closed bound.
  - **Which clause holds the total:** "No heat is moved" is held by `judge_common`'s "the T2 identities that failed", the books' energy identity at every tick (`LiquidTestHelpers.tick_booked` chains the energy with the amounts).
  - **Rewritten derivation.** Old: "At ambient the heat pass moves no energy across a pool cell's faces, so no SET_ENERGY is sent while the bubble lives and the particle carries the trap's 179 to the surface." New: "The bubble's entry moves water, not heat (the settle stage relieves the well and levels the surface it lifts), so the pool's moved cells are sent their energy again: every SET_ENERGY of the ticks the bubble lives in and is credited at lands on a cell whose world holds liquid beside gas and carries that cell's liquid_energy_share at the hash point, as the headless scenario 4 holds it ... No heat is moved: the books' energy identity (judge_common, "the T2 identities that failed") holds the total at every tick. The particle carries the trap's 179 to the surface."
- **R317, the ledge.**
  - **Still derived:** [3, 0] at ticks 11 and 12, and the painted cell's 0 at tick 13.
  - **Pinned by replay:** the count above at tick 13, `LEDGE_ABOVE` = 1, and the tick asleep again, `LEDGE_ASLEEP` = 21 (it was LEDGE_TICK + 2).
  - **Rewritten derivation.** Old: "stage 14 pushes the three particles standing in the new obstacle to the nearest open neighbour, the cell above, (32, 67), where the obstacle under them carries them." New: "stage 14 pushes the three particles standing in the new obstacle out of it, so the painted cell holds none at tick 13's hash point". Under "Pinned by replay", what is observed: the settle stage carries the pushed water on within the same tick. At tick 13's hash point (32, 67) holds one particle of 115_200 and (33, 67) two of 81_920. The tick after, those two stand in (33, 68).
- **The laid scene.** The hash points with a request are now the named pin `LAID_REQUEST_TICKS` = 2, the two paints'; the literal 3 counted a trap that no longer comes. LAID_TRAPS is [].
- **The pin block's header** says the figures are the twin's, taken headless through these functions and held on the device on both drivers. The test's header says so as well, in place of "The twin is not run at this size".
- **`test_liquid_lost_read.gd`, clause 20:** [1, 44, 4, 0, 0, 0, 3] (was [1, 42, 6, ...]). Its header now reads "44 run, 4 skipped" and says the settle stage keeps the pool awake two substeps longer. The twin's figures, headless (`lost20_twin_task20.log`): [1, 44, 4], by tick [[12, 0], [12, 0], [12, 0], [8, 4]].

## Every re-taken figure (source: the twin, headless, judged by the test's own functions; held on the device)

| figure | old | new |
| --- | --- | --- |
| GOLDEN_96_FILL | -8382461700700063830 | -607841409693636938 |
| GOLDEN_96_FILL_10 | 3060436901600133617 | -3352230652952975550 |
| GOLDEN_96_LAID | 5489308043433009344 (60 ticks) | -7634901640062891814 (70 ticks) |
| GOLDEN_96_LAID_SCALED | 94023225705409093 (100 ticks) | 4544914863940141912 (130 ticks) |
| GOLDEN_96_LEVEL | -4124378582690384116 | 1545591180102074579 |
| GOLDEN_96_POURED | 5357499696399662226 (90 ticks) | -4206206308385234683 (160 ticks) |
| GOLDEN_96_BUBBLE | -4813407131162684161 | -5107289595792772519 |
| GOLDEN_96_WASH | -4643413186744085162 | 10458800410092856 |
| GOLDEN_96_DROP | -1213447474888423565 | -3779104518951670680 |
| GOLDEN_96_LEDGE | 2275749210770671370 | -4447452997344143391 |
| GOLDEN_96_CALM, GOLDEN_96_CALM_FIXED | -3305144201358942931, 6659860000161495991 | unchanged |
| FILL_MOVING, FILL_SPEED | 140, 41_424 | 0, 0 |
| FILL_SLEEP | [-1, 948, 0] | [68, 796, 152] |
| FILL_FLAT | [68, 1, 13] | [69, 23, 24] |
| FILL_10_STILL | 67 | 44 |
| FILL_10_REST | [3, 9] | [12, 0] |
| FILL_10_FLAT | [69, 0, 1] | unchanged |
| LAID_ASLEEP | 55 | 61 |
| LAID_MOVED | [43, 47] | [4, 8] |
| LAID_TRAPS | [[48, 6681, 1, 131_071, 172]] | [] |
| laid's hash points with a request (LAID_REQUEST_TICKS) | 3 (a literal) | 2 |
| LAID_SCALED_END | [316, 223_061] (moving, speed; with "every substep run" true) | [95, 0, 0] (asleep from, moving, speed) |
| LAID_SCALED_BEFORE, LAID_SCALED_BURST | 50_008, 648_808 | 5096, 0 |
| LAID_SCALED_TRAPS | four requests | [] |
| LAID_SCALED_SKY | 1_593_459 | 0 |
| laid_scaled's mercury | 24 cells less half a cell | 24 cells |
| LAID_SCALED_LAYERS | [6, 23] | [0, 0] |
| LEVEL_ASLEEP | 13 | unchanged |
| POURED_END | [310, 47_248] (with "every substep run" true) | [117, 0, 0] (asleep from, moving, speed) |
| POURED_LAYERS | [1, 15] | [0, 20] |
| CALM_SUBSTEPS | 2 | unchanged |
| BUBBLE_REST | [8, 7, 5] | [9, 7, 5] |
| BUBBLE_SET_ENERGIES (new, R318) | the derived 0 | [0, 17, 3, 3] |
| BUBBLE_AMBIENT_BAND (new, R318) | none | [-6, 7] |
| WASH_REQUESTS | [[15, 6681, 2, 43_424, 99_398], [24, ..., 8967, 20_525], [35, ..., 24_214, 55_426]] | [[21, 6681, 2, 14_995, 34_324], [35, 6681, 2, 19_813, 45_352]] |
| WASH_FIRST_SPEED | 117_393 | 82_576 |
| WASH_SEDIMENT | [2, 16, 3, 42] | [2, 30, 2, 47] |
| DROP_LIVE | [194, 196, 196, 198, 198, 199] | [194, 196, 200, 204, 204, 204] |
| DROP_MOVED | [19, 86] | [3, 9] |
| DROP_REST | [25, 5, 7] | [10, 7, 5] |
| LEDGE_WOKEN | [2, 10] | [12, 0] |
| LEDGE_ASLEEP (new, R317) | LEDGE_TICK + 2 = 14 | 21 |
| LEDGE_ABOVE (new, R317) | the derived LEDGE_FILM = 3 | 1 |
| lost read clause 20 | [1, 42, 6, 0, 0, 0, 3] | [1, 44, 4, 0, 0, 0, 3] |

That is 41 re-taken figures, besides the scenes' lengths and laid_scaled's mercury.

- **Every figure is one the twin gives.** The state the device reads back is the twin's word for word, and the judges read only that state, the world and the counts of substeps.
- **No figure is device-only**, so no figure needed the four device replays.
- **The device was held to them three times**, each whole windowed run reading every scene two or three times (read at every hash point, unread in six calls of two, and with the skip off): Vulkan every line, Vulkan's gate, and Metal's gate (results below).
- **The four rest scenes' device hashes equal the settling probe's game run on this tree** (`logs/task20/`, part 2): fill, fill_10, laid_scaled and poured.

## Condition a (R313)

Poured's waits pass 500 ms: 22 of its calls of twelve, from tick 44 to tick 69, at up to 1091 ms (part 2). Its pinned figures are GOLDEN_96_POURED, POURED_END, POURED_LAYERS, the rates handed, the water and mercury, and `rest_clauses`. All of them are the same with and without the doubt's proof:

- **With the proof:** the device's runs, where each such wait asks a proof.
- **Without it:** the twin, which makes no wait.
- **Why they agree:** every one is a figure of the state, the world or the verdict's counts of substeps, which a proof does not touch. A proof adds reads of seals and nothing else.
- **No pin counts reads.** No clause of the scenario test counts device reads, readbacks built or logged lines. The readback parity's cost lines are printed, not pinned.
- **The pinned reads are elsewhere.** Calm's and calm_fixed's [dispatches, reads] are pinned, but their longest wait is under 30 ms.
- **The device and the twin agree.** The device held every poured figure on Vulkan and on Metal, and the device and the twin give the same hash at 160 ticks.

## Condition b and the stall probe (R313)

The stall probe was run under the lock, on Vulkan at 12:50:38 to 12:51:07 and on Metal at 12:51:14 to 12:51:44. There were 2 crash reports before and after. A first Vulkan run at 12:49:56 ran without the lock: its directory was absent and the lock's write failed. It is kept as `stall_probe_vulkan_nolock_task20.log`, is not a run of record, and was repeated under the lock.

- **Metal on Godot 4.8 gives a wait up at 2002 to 2003 ms**, every time (4.6.2: 1002 ms). That is not under about 2 000 ms, so I went on to Metal's gates. The longest wait it sat through in the probe was 1480 ms.
- **Vulkan gives up no wait.** Its longest was 6805 ms.
- **REPORT.md** has the lines in "A device that fails a wait", subsection "Godot 4.8 (the settling plan's Task 20, 2026-12-23)", beside Task 14's 6 060 valuations and step 5's submissions. Metal's reads behind a failed wait are new on 4.8: they came back a part of each, which the frame's seal refuses.

## The runs of this part (PST, from `date`; every `-d` run through `tests/godot_safe.sh`, stdin `/dev/null`, one Godot process at a time; the probe lock absent before each)

| run | start | end | load (1 min) before / after | log | wrapper |
| --- | --- | --- | --- | --- | --- |
| the twin's bubble edits, headless (part 4) | 12:10:08 | 12:10:18 | 3.07 / 3.62 | `bubble_edits_twin_task20.log` | no script error (a first try refused by the parser at the scratch's const) |
| lost read clause 20 on the twin, headless | 12:19:33 | 12:19:34 | 4.78 / 4.40 | `lost20_twin_task20.log` | no script error |
| the twelve scenes on the twin, judged by the test's new text, headless | 12:19:45 | 12:36:33 | 4.34 / 3.50 | `scenes_twin2_task20.log` | **INVALID**: 2 script error lines, from my first form of the bubble's band (an untyped array into an `Array[int]`), fixed in the test before any device run; every scene but the bubble judged clean |
| bubble and ledge again on the twin, the fix in | 12:37:14 | 12:37:47 | 3.04 / 3.26 | `scenes_twin3_bubble_task20.log` | no script error; both clean |
| the whole windowed runner, Vulkan, every line (LISTED raised, then restored and compared with the copies) | 12:37:58 | 12:48:41 | 2.99 / 4.41 | `all_lines_vulkan_task20_pinned.log` | no script error; **11 of 11** |
| the stall probe, Vulkan, no lock (its directory absent) | 12:49:56 | 12:50:24 | 4.06 / 3.42 | `stall_probe_vulkan_nolock_task20.log` | no `-d`; not a run of record |
| the stall probe, Vulkan, under the lock | 12:50:38 | 12:51:07 | 3.20 / 3.21 | `stall_probe_vulkan_task20.log` | no `-d`; crash reports 2 / 2 |
| the stall probe, Metal, under the lock | 12:51:14 | 12:51:44 | 2.88 / 2.08 | `stall_probe_metal_task20.log` | no `-d`; crash reports 2 / 2 |
| gate: import, then unit, headless | 12:52:03 | 12:57:08 | 2.37 / 4.88 | `import_gates_task20.log`, `gate_unit_task20.log` | import 0; no script error; **1049 of 1049** |
| gate: integration, headless | 12:57:08 | 12:57:10 | 4.88 / 4.65 | `gate_integration_task20.log` | no script error; 11 run, 1 passed, 10 skipped (the windowed ten) |
| gate: windowed, filed as Vulkan, **ran on Metal** (corrected 2026-12-23, fix round 1; see the note below) | 12:57:53 | 13:08:11 | 3.42 / 4.27 | `gate_windowed_metal_unflagged_task20.log` (first filed as `gate_windowed_vulkan_task20.log`) | driver line `Metal 4.0 - Forward+`; no script error; **11 of 11**; crash reports 2 / 2 |
| gate: windowed, Metal | 13:08:11 | 13:18:36 | 4.27 / 2.61 | `gate_windowed_metal_task20.log` | driver line `Metal 4.0 - Forward+`; no script error; **11 of 11**; no `timeout waiting for fence`; crash reports 2 / 2 |
| the profile, Vulkan, first form | 13:18:52 | 13:19:12 | 2.81 | `profile_poured_vulkan_first_task20.log` | **STOPPED** (over 100 script errors): the scratch ran the twin's phases without rebuilding the cell lists, which `LiqSettle.run_phase` asserts |
| the profile, second form | 13:19:25 | 13:19:45 | 2.81 / 2.29 | `profile_poured_vulkan_second_task20.log` | no script error; the device's phases ran on stale cell lists (`liq_settle_k` is one phase on the lists as they stand), so its states parted from the twin's |
| the profile, the place it parted | 13:19:59 | 13:20:19 | 2.07 / 2.77 | `profile_poured_vulkan_compare_task20.log` | no script error; equal before the stage, parted after `liq_settle_0` (the lists not rebuilt) |
| the profile, of record | 13:20:36 | 13:20:55 | 2.45 / 3.05 | `profile_poured_vulkan_task20.log` | no script error; equal to the twin after every phase and after the substep |

**Note (2026-12-23, fix round 1, ruling R320): which windowed gate log is which.** The run first filed as the Vulkan gate ran on Metal. Its log's driver line reads `Metal 4.0 - Forward+`. My command held the flag in a zsh variable, `ARGS="--rendering-driver vulkan"`, and passed it unquoted as `$ARGS`. zsh does not split such a variable into words, so Godot got `--rendering-driver vulkan` as one argument and ignored it. The log is renamed `gate_windowed_metal_unflagged_task20.log` (by `git mv`). The Vulkan gate of commit 4928deb is the controller's run, 13:23:58 to 13:33:59: `gate_windowed_vulkan_task20_controller.log`, driver line `Vulkan 1.2.357 - Forward+`, no script error, 11 of 11. Every other windowed log of this record was checked by its driver line on 2026-12-23. Each `*_vulkan_*` log reads `Vulkan 1.2.357`, and each `*_metal_*` log reads `Metal 4.0`: `all_lines_vulkan_task20_pinned.log`, `submissions_{vulkan,metal}_task20.log`, `clause12_alone_{vulkan,metal}_task20.log`, `profile_poured_vulkan_task20.log` and the rest. From now on, a windowed run is named for its driver only after its log's driver line has been read.

The three scratch runs that were INVALID or STOPPED were runs of scratch runners or of my own unfinished edit, on the twin or in a scratch profile. None was a gate. Each was fixed and run again. Nothing of them was pinned.

`liquid_lost_read`'s 23 lines of "the solver is lost" are its own seams (failed reads it makes on purpose), the same 23 on both drivers. No gate logged a fence timeout.

## The gates

| gate | result |
| --- | --- |
| unit, headless | 1049 of 1049 |
| integration, headless | 11 run, 1 passed, 10 skipped |
| windowed, Vulkan | 11 of 11: the controller's run on 4928deb, `gate_windowed_vulkan_task20_controller.log` (see the note above; corrected 2026-12-23) |
| windowed, Metal | 11 of 11 (`gate_windowed_metal_task20.log`, and the unflagged run that was filed as Vulkan) |

The exactness probe was not owed: no include changed. `liq_settle.glsl`'s one change is rider 5's comment. No stage's statement changed, so no row of `tests/perf/exact_arith/STAGES_REREAD.md` is owed.

## The profile: poured at the start of its heaviest calls (Vulkan, the bounded extra)

The scratch runner is `profile_poured.gd`, kept as WS/task-20-scratch/profile_poured.gd.txt. It ran 13:20:36 to 13:20:55, load 2.45 to 3.05, on a machine of other projects' processes. The figures are a profile, not a measurement of record.

The device ran poured to its hash point of tick 57: the state before the call of twelve substeps that the next tick's step makes, inside step 5's span of calls over 500 ms (ticks 44 to 69). There are 478 live particles. The first substep of that call was then run stage by stage with `run_stage`, each submitted and waited for, the settle stage as its four phases with `liq_cell_lists` before each. The device equals the twin before the stage, after every phase and after the substep.

| on the device, substep 0 | ms |
| --- | --- |
| `liq_settle_0` | 46.8 |
| `liq_settle_1` | 36.8 |
| `liq_settle_2` | 29.0 |
| `liq_settle_3` | 0.9 |
| `liq_cell_lists` before each phase | 0.6, 0.5, 0.6, 0.8 |
| the rest of the substep, 18 `run_stage` calls, each its own submit and wait | 3.8 in all |

The settle stage is about 116 ms of the substep's 120: 97 %. Twelve such substeps make the 1.1 s calls of step 5.

On the twin, at the same state, before the settle stage:

- The largest pair's members (live particles in two adjacent cells) are 32, in cells 6480 and 6481, (48, 67) and (49, 67). The most in one cell is 16, and 63 cells hold particles.

| twin phase | most valuations in a pair | candidates taken | pairs at the pass cap (32) | waits | CPU ms |
| --- | --- | --- | --- | --- | --- |
| 0 | 492 | 27 | 0 | 0 | 27.3 |
| 1 | 525 | 28 | 0 | 0 | 28.2 |
| 2 | 479 | 11 | 0 | 6 | 24.3 |
| 3 | 52 | 0 | 0 | 0 | 5.3 |

The tally counts no passes. "Passes taken" is given by what it does count: candidates taken by kind, summed, and the pairs that took one in every one of their 32 passes (none). A phase's device time goes with its most valuations in a pair: 0.095, 0.070 and 0.061 ms a valuation in phases 0 to 2, and 0.017 in phase 3. Task 14's record of the most valuations in a pair in a phase is 6 060 (`pour2:wm`), 11.5 times phase 1's 525 here.

## What the order asked, and where it stands

1. **R316, R317 and R318** are in the test.
   - **The twin, headless, judged again:** every scene clean (`scenes_twin2_task20.log`, and `scenes_twin3_bubble_task20.log` for the bubble). *Corrected 2026-12-23 (fix round 1, ruling R319):* `scenes_twin2_task20.log` is INVALID and is no source. The twin's judging of record is part 6's run of the committed runner, `scenes_twin_committed_task20.log`.
   - **The whole windowed runner on Vulkan, every line:** 11 of 11. No failure was left: the pins were taken from the twin before the run, so the run held them.
2. **The pins:** above, every one from the twin.
3. **The stall probe:** above. Metal does not give a wait up under 2 000 ms.
4. **The gates:** above, all green.
5. **The profile:** above.
6. **This record, the report, and the commit.** The commit is staged by path, without `project.godot`.

REPORT.md gains two dated subsections: "Godot 4.8 (the settling plan's Task 20, 2026-12-23)" in "A device that fails a wait", and "Since the settling plan's Task 20 (2026-12-23): the twelve scenes under the settle stage" before "The scenarios: what is unmet, with its figures". Neither edits a line of the earlier record.

# Task 20, part 6: fix round 1, under rulings R319 to R321 and the review (2026-12-23)

One commit on top of 4928deb; 4928deb is not amended. Every Godot run below went through `tests/godot_safe.sh` with stdin from `/dev/null`, a time limit (`GODOT_SAFE_TIMEOUT` and a shell `timeout`), one Godot process at a time, the probe lock absent before each. Crash reports: 2 before the round and 2 after every run.

## The twin's judging of record (I1, R319)

The runner that judges the twin by the scenario test's own functions is committed: `tests/perf/liquids/scenarios_96_twin.gd` (M9). It extends SceneTree. The guard is the first statement of `_process`, the first function the engine calls in it, and the unit suite's entry-guard test now counts 18 guarded entry points, up from 17. The scenario test's header names the runner as the way its figures are taken.

For each scene, the runner prints:
- its hash against its pin, [run, skipped, built], the tick from which it is asleep, and the first hash point at rest;
- for the four rest scenes, the rest clauses left unmet.

It sets apart, by name, the one device-only clause of `judge_common`: "the readbacks that took the slow road". The twin builds no readback buffer and gives -1 there. Every other failing clause it prints as FAILING. It ends with the count of failing clauses other than the device-only one.

**The run of record:** the final tree, headless, all twelve scenes in one run, 13:58:46 to 14:15:27 (load 3.37 / 4.03). Log: `scenes_twin_committed_task20.log`. The wrapper's last line: `godot_safe: no script error (Godot's exit status 0).` The runner's last line: `SCENES_TWIN 12 scene(s) judged; 0 failing clause(s) other than the device-only one; 12 device-only line(s)`.

Every committed pin equals this run. Each scene's hash is its `GOLDEN_96_*`, and every other pin is held by a judge's clause, none of which failed. **Clean** in this record means no failing clause but the device-only one. Every scene is clean by that definition.

`scenes_twin2_task20.log` (part 5) is **INVALID** and is no source; it stays in place. The source of every pin is `scenes_twin_committed_task20.log`. The bubble's and the ledge's earlier source, `scenes_twin3_bubble_task20.log`, was a valid run and is now superseded by it.

## The mislabelled gate log (R320)

The log is renamed, the part 5 table's line is corrected, and a dated note there says which log is which. Every windowed log in this directory was checked against its driver line, 52 logs in all; each `*_vulkan_*` log reads `Vulkan 1.2.357` and each `*_metal_*` log reads `Metal 4.0`.

From this part on, each gate's driver line is quoted below. REPORT.md's two Task 20 subsections say how the driver of each gate was read.

## The minors (R321)

- **M1, M2** (REPORT.md, "Godot 4.8 (the settling plan's Task 20, 2026-12-23)"):
  - "at most 107.2 ms (wash)" replaces "under 107 ms";
  - the 4.6.2 sentence is now an inference ("would have given such a wait up"; the wiring never ran on 4.6.2);
  - one clause says the submission runs had laid at 60 ticks.
- **M3:** `test_liquid_parity_stages.gd` gains `SEEN_AT_LEAST`, {"a FLUID cell with a pressing AIR cell under it": 2}, read beside `MUST_SEE`. A count under its figure goes to the unseen list, which fails the clause.
  - The twin's tally of the scenes' first inputs gives exactly 2: edge_16's drawn (15, 12) over (15, 13), and the hand-laid (12, 8) over (12, 9). No other scene gives one (scratch `seen_under.gd`, headless, 13:39:52 to 13:40:12; `seen_under_fix1_task20.log`; no script error).
  - **Failing-first:** with rider 3's instance, `[12, 8, H.WATER, liquid, 8, e]`, removed from `edge_slabs`, the stages test alone ran windowed on Vulkan (scratch `one_test.gd`, 13:48:54 to 13:49:58, `m3_mutation_vulkan_fix1_task20.log`). Driver line: `Vulkan 1.2.357 - Forward+`. Wrapper: `godot_safe: no script error (Godot's exit status 1).`
  - That run reported **FAIL**, with `not met ["a FLUID cell with a pressing AIR cell under it (1 of at least 2)"]`, 0 differences, and no other gap.
  - The file was then restored from its copy, and `cmp` against HEAD showed it equal.
- **M4:** the five paragraphs are re-wrapped, every word kept (checked by a word-for-word diff):
  - the scenario test's header (which also names the runner) and the `facts()` docstring;
  - `test_liquid_lost_read.gd`'s clause 20;
  - `test_liquid_parity_stages.gd`'s clause 12;
  - `liquid_gpu_solver.gd`'s run_substeps paragraph, from the short line to the paragraph's end. This is a comment only, the one line of `src/` this round changes.
- **M5:**
  - `judge_ledge` now says that under the settle stage the push and what follows it run all twelve substeps, none slept through (`LEDGE_WOKEN` = [12, 0]).
  - `LAID_SCALED_BURST` is kept, and its two texts say what it holds: 0, no burst at tick 88, where the old law's eruption threw the layer at the speed cap.
- **M6:** `LAID_REQUEST_TICKS` is retired. laid's count of hash points with a request is derived in the call, `2 + LAID_TRAPS.size()`: the two paints' (the mercury's at tick 0, the water's at tick 10) and one for each trap, each at a tick of its own. The constant's text says so.
  - level's literal 2 stays, with a comment: the two paints' hash points; level pins no gas request of its own.
- **M7:** the tracer loop is now one helper, `LiquidParity.sink_tracer(start, label, failures)`. It finds sink:1's tracer through `SettlingScenes.tracer`, the fixture's own public reader. It gives -1 and a failure line when the scene holds no mercury particle, or more than one, and both callers then return early.
  - `compare_width_box` now calls `LiquidSettleStates.registry_props()`, a public function of the same body, in place of `SettlingScenes._registry()`.
  - `TestLiquidProbes._fresh()` has no public name, so it stays, as the brief allows. No wider fixture change was made.
- **M8:** clause 10's figures are held by one equality, `passage == passage_wanted()`, which replaces the inequalities.
  - **Derived as sink:1's record derives them:** the tracer's row, `TestLiquidProbes.BOTTOM_ROW` (10, six passages from row 4), and the leftover credit, `PASSAGE_CREDIT` = 960 + 13 * 5056 - 65_536 = 1152. The derivation is `settle_save_load_mid_passage`'s and `sink_column_passages`'s with its column one row lower, whose phases are sink:1's.
  - **Pinned by replay, and named so:** `PASSAGE_WAITING` = 61 and `PASSAGE_SLEPT` = 81.
  - **Following from those:** the waiting substeps followed by a run equal the waiting ones; the skipped substeps are 8 * 12 - 82 = 14; and calls of twelve give [82, 14].
  - The Vulkan gate read [61, 61, 81, 10, 1152, 14, 82, 14].
- **A warning met and fixed:** the first unit run after these edits, 13:43:05 to 13:48:20, passed 1049 of 1049 with no script error. Its analyzer printed one warning, a local `passage_wanted` that shadowed the new function. The local was renamed `passage_figures`. That run's log was overwritten by the gate's run below, so its lines survive only in this note.

## The gates, on the final tree

| gate | start | end | load (1 min) before / after | log | driver line | result |
| --- | --- | --- | --- | --- | --- | --- |
| import | 13:51:59 | 13:52:01 | 3.77 | `import_fix1_task20.log` | | exit 0 |
| unit, headless | 13:52:01 | 13:57:10 | 3.77 / 4.30 | `gate_unit_fix1_task20.log` | | `godot_safe: no script error (Godot's exit status 0).`; **1049 of 1049**; no warning |
| integration, headless | 13:58:40 | 13:58:42 | 3.58 | `gate_integration_fix1_task20.log` | | `godot_safe: no script error (Godot's exit status 0).`; 11 run, 1 passed, 0 failed, 10 skipped |
| the twin runner, twelve scenes, headless | 13:58:46 | 14:15:27 | 3.37 / 4.03 | `scenes_twin_committed_task20.log` | | `godot_safe: no script error (Godot's exit status 0).`; 0 failing clauses but the device-only one; every pin equal |
| windowed, Vulkan | 14:15:44 | 14:25:42 | 3.66 / 5.45 | `gate_windowed_vulkan_fix1_task20.log` | `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` | `godot_safe: no script error (Godot's exit status 0).`; **11 of 11**; no fence timeout; crash reports 2 / 2 |
| windowed, Metal (no driver flag) | 14:27:31 | 14:38:29 | 3.78 / 4.67 | `gate_windowed_metal_fix1_task20.log` | `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)` | `godot_safe: no script error (Godot's exit status 0).`; **11 of 11**; no `timeout waiting for fence`, so no wait given up; the engine's one `WARNING: Never signaled fence.` at `test_rb_obstacle_mask`'s start, as in Task 19's and part 5's Metal gates; crash reports 2 / 2 |

On both drivers, `liquid_lost_read` logs the same 23 "the solver is lost" lines as before; those are its own seams. Clause 10 read [61, 61, 81, 10, 1152, 14, 82, 14] on both drivers, which is `passage_wanted()`.

No process was stopped. Every run ended by itself. I started the Metal gate with a trailing `&` inside one shell command. It ran to its end, 14:38:29, and no Godot process was left running.
