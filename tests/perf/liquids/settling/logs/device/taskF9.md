# The device's substep runs the flat settle law: amendment 3's Task F9 (2026-12-27)

Task F9 puts the flat law's two stages into the device's substep: `LiquidDispatchPlan.SUBSTEP_STAGES` names `liq_settle_flat` (the four phases, each the cell lists, `liq_settle_plan_<phase>` over the nodes and `liq_settle_apply_<phase>` over the particles: 28 dispatches), so a substep is 93 dispatches with the spigot off and 94 with it on (89 and 90 under the first law, whose stage was 24). The first law's stage left the tree: `src/shaders/liquids/liq_settle.glsl`, the frame's scratch `settle_work` (the `non_state_rows` row and its two constants), the dispatch plan's `SETTLE` and `SETTLE_FILE` and the names `liq_settle_<phase>`, and the first law's constants of `liquid_settle.glslinc` (`SETTLE_PASS_CAP`, `PHASES`, `RHO_END`, the candidate kinds `NONE` to `CHANGE`, `PACED_KEYS`, `CLASS_MEMO`, `UNDER_MEMO`, and the scratch's `WORK_WORDS`, `GAIN_MASK`, `WORK_OUT`, `WORK_UPPER`). The plan clears the six order words of every particle of the runs its invocation owns before anything reads them (`clear_orders`, `clear_run_orders`: in a pair's second walk, at a pair's two early returns, and for a cell in no pair of the phase), so a phase over stale order words plans as over clear ones, as the twin's phase does behind its clear of the array; no dispatch is added. N17 holds on the device through the table check both solvers already ask at setup (`LiquidTableRange.fault`, which holds `class_fault`); `liquid_table_refused` gains the case. The twelve 96 by 72 scenes are re-pinned from the twin's replay. No line of the twin changed.

Every run under `-d` went through `tests/godot_safe.sh` with stdin from `/dev/null` and a time limit (`GODOT_SAFE_TIMEOUT`), at most two Godot processes of this task at a time and one window at a time, windowed runs from 06:15 on. Times are PST, read from `date`. No new crash report in `~/Library/Logs/DiagnosticReports/` (one Godot report there, of 2026-12-25). The machine was loaded throughout (load averages 12 to 46).

## The runs

| run | time (PST) | log | result |
| --- | --- | --- | --- |
| the dispatch plan's unit tests, red (the tests changed, the plan not yet; scratch runner) | 05:54 | `unit_dispatch_plan_taskF9_red.log` | 5 run, 3 failed (`plan_dispatches_and_groups`, `plan_substep_rows`, `plan_settle_dispatches`), no script error |
| the twin's replay of the twelve scenes, run A (the pins as they stood) | 05:53 to about 06:17 | scratch `f9/logs/scenes_twin_A.log`, copied as `scenes_twin_taskF9_before.log` | 12 judged, 27 failing clauses on the old pins (the figures below), the 12 device-only lines |
| unit suite (first) | 06:00 to 06:08 | scratch `f9/logs/unit_first.log` | 1059 run, 1058 passed, 1 failed: `guard_liquids_spirv_no_float_type`, the guard's fixture `routines_only.glsl` still named `PACED_KEYS` (mended: it names `SETTLE_CLASSES`) |
| Vulkan, first | 06:20:00 to 06:30:19 | `windowed_vulkan_taskF9_first.log` | 11 run, 10 passed, 1 failed (`liquid_lost_read`, clause 20's pin, below), no script error |
| the twin's replay, run B, skip on (the new pins) | 06:20 to 06:44:51 | `scenes_twin_taskF9_skip_on.log` | 12 judged, **0 failing clauses** but the 12 device-only lines |
| Metal, first | 06:32:50 to 06:45:04 | `windowed_metal_taskF9_first.log` | 11 run, 11 passed, no script error; one analyzer warning (`The variable "said" is declared below in the parent block.`, the new clause of `liquid_table_refused`; mended by a rename) |
| Vulkan, second | 06:48:45 to 07:14:37 | `windowed_vulkan_taskF9_second.log` | 11 run, 11 passed, no script error, no warning |
| the twin's replay, run C, skip off | 06:47:34 to 07:48:39 | `scenes_twin_taskF9_skip_off.log` | 12 judged, **0 hashes of 12 differ from the pins** (every substep run: [run, skipped] [n, 0] in each scene; the judges' sleep clauses fail by design there) |
| Metal, second | 07:16:31 to 07:25:51 | `windowed_metal_taskF9_second.log` | 11 run, 11 passed, no script error; the engine's one `WARNING: Never signaled fence.`, as F8's |
| unit suite | 07:26:44 to 07:35:49 | `unit_taskF9.log` | **1059 run, 1059 passed**, no script error, no warning |
| mutants (scratch copy, below) | 06:12 to 07:47 | `mutants_taskF9/` | `phase4` and `noclear` red; `rounds3` green on the tick parity and the scenes as they stood: the tick parity gained clause 12 (below), and `rounds3` is then red |
| Metal, the tick parity alone (scratch runner, clause 12 added) | ended 07:50 | | 1 run, 1 passed, no script error; clause 12 [1, 20, 1] |
| integration, headless (final text) | ended about 07:52 | `integration_taskF9.log` | 11 run, 1 passed, 0 failed, 10 skipped, no script error, no warning |
| Vulkan (final text) | 07:50:31 to 07:59:48 | `windowed_vulkan_taskF9.log` | **11 run, 11 passed**, no script error, no warning |
| Metal (final text) | 07:59:48 to 08:10:17 | `windowed_metal_taskF9.log` | **11 run, 11 passed**, no script error; the engine's one `WARNING: Never signaled fence.`, as F8's |
| the timing tools, a smoke check (Metal; not a take) | 08:11:01 to 08:11:16 | `settle_timing_smoke_taskF9.log`, `call_timing_smoke_taskF9.log` | both run to their end, no script error (below) |

Driver lines (each log's line 2): Vulkan `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max`; Metal `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)`.

## The pins, from the twin

`tests/perf/liquids/scenarios_96_twin.gd` runs the scenes on the twin through the windowed test's own functions and judges them by its judges (it gained `--skip-off`: the twin's `skip_enabled` false, every substep run; the hash is the line that counts there). Run A gave the twin's figures against the old pins; they were written into `test_liquid_scenarios_gpu.gd` as run A printed them; run B (skip on) then judged 0 failing clauses; run C (skip off) holds every hash.

| scene | hash before (the device's, Task 20) | hash now (the twin's) | other figures re-pinned (before, now) |
| --- | --- | --- | --- |
| fill | -607841409693636938 | 4452960484574539233 | `FILL_SLEEP` [68, 796, 152], [69, 805, 143] |
| fill_10 | -3352230652952975550 | 1985780144133065405 | `FILL_10_STILL` 44, 46; `FILL_10_REST` [12, 0], [7, 5] |
| laid | -7634901640062891814 | 304710817385528841 | `LAID_ASLEEP` 61, 62; `LAID_MOVED` [4, 8], [2, 4] |
| laid_scaled | 4544914863940141912 | 5206497204118154441 | `LAID_SCALED_BEFORE` 5096, 3795 |
| level | 1545591180102074579 | the same | |
| poured | -4206206308385234683 | 4488589862486720545 | `POURED_END` [117, 0, 0], [77, 0, 0]; `POURED_LAYERS` [0, 20], [0, 33] |
| calm | -3305144201358942931 | the same | |
| calm_fixed | 6659860000161495991 | the same | |
| bubble | -5107289595792772519 | 7954557432066216324 | `BUBBLE_REST` [9, 7, 5], [10, 3, 9]; `BUBBLE_SET_ENERGIES` [0, 17, 3, 3], [0, 1, 2, 12]; `BUBBLE_AMBIENT_BAND` [-6, 7], [-19, 4] |
| wash | 10458800410092856 | 782238095601321121 | `WASH_REQUESTS` 2 requests, 10 (on 8 ticks); `WASH_FIRST_SPEED` 82_576, 118_737; `WASH_SEDIMENT` [2, 30, 2, 47], [4, 49, 8, 45]; `WASH_EDGE_POWDER` derived 907_989, pinned 948_696 |
| drop | -3779104518951670680 | 5284935650632611803 | `DROP_LIVE` [.., 204, 204], [.., 208, 212]; `DROP_REST` [10, 7, 5], [21, 3, 9] |
| ledge | -4447452997344143391 | -3208279467927922879 | `LEDGE_ASLEEP` 21, 26; `LEDGE_ABOVE` 1, 2 |

Two of the wash judge's clauses were derived, and the twin's run under the flat law does not keep their derivation; each is now the twin's figure, and both are for the controller:

- "hash points with a request (the erosions' and no other)" was `WASH_REQUESTS.size()`, one request a hash point. The twin's run has two requests at tick 20 and two at tick 31; the clause now counts the ticks of `WASH_REQUESTS` (8), what it meant (a gas trapped at another tick would still be one more).
- the edge cell's powder at the end was derived as ONE less the landing cell's requests (907_989 now). ~~The twin's run ends at 948_696: it sends requests at a second cell, (55, 69), and 8 removes for the first law's 2. The figure is pinned by replay (`WASH_EDGE_POWDER`); the derivation is not re-stated.~~ Corrected on 2026-12-27 (fix round 1, Task F9's review, Important 2): that reason was wrong. A powder cell erodes one portion a tick, and the second request into the landing cell at ticks 20 and 31 comes from (56, 69), where the first grain washed off (tick 16) rested as powder at tick 17 (read on the twin's replay, tick by tick: (58, 69) loses 44_521, 40_427, 280, 14_652; (56, 69) loses 40_427 and 280 to the landing cell). The edge cell ends at ONE less one request a tick, 948_696, derived again; `WASH_EDGE_POWDER` is gone, and the judge asserts each sender's loss (see "Fix round 1").

`liquid_lost_read`'s clause 20 held the first law's figure ([asleep, 44 run, 4 skipped], re-taken at the settling plan's Task 20); the clause compares the device with the twin beside it before it compares the row, and the device equals the twin's [1, 42, 6] (the window's README named the same twin figure). The row is re-pinned to the twin's [1, 42, 6, 0, 0, 0, 3].

## The eleven lines, on both drivers

The eleven lines of the final logs (the second runs' the same but the tick parity's clause 12, added between them):

| line | what it compared (Vulkan; Metal the same) |
| --- | --- |
| `rb_obstacle_mask_blocks_liquid` | 47 mask cells (24 deep), 0 violations |
| `liquid_gpu_smoke` | the golden twin state back from a device, the failed read loud |
| `liquid_table_refused` | twelve clauses; the new 12: both solvers take the table of 24 distinct settle classes silently (a device runs a call of twelve substeps on it), refuse the table of 25 by the twin's line word for word, and the GPU solver that held 24 is refused at 25 |
| `liquid_parity_stages` | 260 stage comparisons over the 13 scenes (the substep's `liq_settle_flat` among the 20 stages), the edge and particle-stage cases, and clause 12: 225 settle cases (212 of the fixture) on 25 solvers, 2025 runs, 1125 over stale slots, **900 phases over stale order words** (225 cases x 4 phases); 0 differences |
| `liquid_parity_tick` | 29 staged, 156 substep and 65 pattern comparisons, the edge's 44, the passage and the width box ending on the twin's hash 5251031294200673716 at tick 69, and clause 12 (new): `sweep 7710` after a whole substep, [the twin's fourth rounds, the device's stages run, equal] = [1, 20, 1]; 0 differences |
| `liquid_gpu_driver` | 18 of 18 clauses compared (each with figures); a substep 93 dispatches, 94 with the spigot; 0 differences |
| `liquid_parity_readback` | 39 readbacks on the scenes, 30 on the laid states, the held ones; 0 differences |
| `liquid_parity_apply` | 508 cases; 0 differences; the tick behind the apply's own fault records 1 + 12 x 93 + 8 = 1125 dispatches |
| `liquid_parity_boundary` | 17 scenes, 144 points; the scene at rest [1146, 1] and [1125, 1] behind the readback and apply; 0 differences |
| `liquid_lost_read` | 36 clause rows, 36 of them compared; 0 differences |
| `liquid_scenarios_gpu` | the 12 scenes' clauses, 35 hashes read (each the twin's pin), the save and load, the costs at rest [29, 1], [1146, 1], [1125, 1] |

Each parity turned equal says its count, and fails on a count of 0 or under its fixture's: the stage parity (clause 12's stale order words, 900 = cases x phases, added here), the tick parity (`scenes` not empty, its substep and pattern counts above 0, added here), the driver (clauses compared = clauses, added here), the readback (scene and case counts above 0, added here), the boundary (points = expected, above 0, as before), the lost read (rows compared = rows, added here), the scenarios (hashes at least twice the scenes, as before).

## ERROR lines against Task F8's

Every ERROR line of the two final logs, numbers masked, kind by kind against F8's (`windowed_vulkan_taskF8.log`, `windowed_metal_taskF8.log`, 320 each): **322 on each driver**, every kind and count F8's but three:

- `LiquidTwinSolver.setup: the substance table is refused: the table: 25 distinct settle classes ...` 0 to 1, and `LiquidGpuSolver.setup: ...` the same line 0 to 2: the new clause 12 of `liquid_table_refused` (a fresh GPU solver and the one that held the cap's table, each refused once).
- `Attempted to free invalid ID` 7 to 6: `liquid_gpu_smoke`'s failed read frees the pressure buffer `p` behind the frame, and the frame's cleanup frees it again with the uniform sets of the stages bound to it; `liq_settle.glsl` bound `p` (its binding 7), and it is gone.

No compile ERROR line on either driver.

## Stale order words before a plan

The twin's phase clears its order array before its plans (`LiqSettle.run_phase`); the device's words are 0 between phases only by an invariant (the frame's buffers are made 0; a phase's plan writes the words of listed slots, every slot under `live` is listed (`liq_cell_lists` parts 1 and 3), and its apply clears all six words of every slot under `live`; a plan and its apply see the same `idle()` verdict, since only `liq_turn`, the spigot's mark, `liq_merge_split`'s wake at the boundary and the frame's seal write the driver's words, none of them between the two). The paths that could leave words behind were each read: a call halted between a plan and its apply (one submit a call, and the plan and apply share the verdict: both run or both return); a lost or failed read (a read writes no device buffer, and the order words are no state); `upload_state` and a load (they write the state's buffers, not `settle_orders`); `live` growing at the boundary by a spawn or a division (the new slots' words were cleared by the last apply over the larger count, or never written); the compaction (it moves particle words, never order words); the first substep after setup (the frame makes every buffer 0). None leaves a word, but the device no longer leans on the invariant: the plan clears the six words of every particle of the runs its invocation owns before anything reads them (a pair's second walk, its two early returns, and a cell in no pair of the phase), the twin's clear in the device's form, at no extra dispatch (28 a substep, as before). The stage parity's clause 12 holds it: every case and phase again with rubbish (1 to 250, never 0) in every word of the order buffer, read back whole as the premise: 900 phases, 0 differences; the mutant `noclear` (the clear's store made a store of the word itself) turns exactly those runs red.

## The tick parity's clause 12: a fourth round in a substep

The context's item 9 asks that `rounds3` (the plan's round bound at 3) turn `liquid_parity_tick` red. On the tick parity as it stood it did not (`mutant_rounds3_windowed_before_clause12.log`: passed), nor on the twelve 96 by 72 scenes (`mutant_rounds3_windowed_scenarios.log`: passed, every pin read): no state of either reaches a fourth round, which the stage parity's clause 12 alone held (its count `round4` 2). A scratch probe (`mutants_taskF9/substep_round4_probe.gd.txt`) ran one whole substep, stage by stage, on each of the 19 sweep states of the settle fixture, device beside twin: unmutated 0 differ (`probe_round4_none.log`), under `rounds3` one, `sweep 7710` (`probe_round4_rounds3.log`). The tick parity gained clause 12 on that state: the twin's settle stage on the state the stages before it leave has a pair equal only in the fourth round (`LiqSettleTally.round4` 1), the device's 20 stages run one by one, the state compared after them: [1, 20, 1]. Under `rounds3` it is red: `the fourth round, sweep 7710 after a substep: particles[16]: twin 147526, gpu 114617`, [1, 20, 0].

## Mutants

Each in the scratch copy `/private/tmp/claude-501/s/920716249564/scratchpad/f9/mut` (`git archive HEAD` with the task's working files laid over it, imported once and again by each run), one change at a time by `mutants_taskF9/mutate.py.txt`, applied and reverted by exact text, run through the copy's own `tests/godot_safe.sh`, windowed on Metal (each log's line 3 `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)`), no script error and no ERROR line in any run or its import. The checkout was never changed for them.

| mutant | the one change | tests | result |
| --- | --- | --- | --- |
| `phase4`: the settle stage's fourth phase not dispatched | `liquid_dispatch_plan.gd`, `SETTLE_FLAT`: `range(LiqSettle.PHASES)` to `range(LiqSettle.PHASES - 1)` | the dispatch plan's unit tests (headless); the tick parity | **red**: unit 5 run, 3 failed (`plan_dispatches_and_groups`, `plan_substep_rows`, `plan_settle_dispatches`); the tick parity 323 differences, the first `bubble_rising, substep 2 of the tick: cell_start[137]: twin 3, gpu 2` |
| `noclear`: the plan's clear does not clear | `liq_settle_plan.glsl`, `clear_orders`: the store of 0 made a store of the word itself | the stage parity | **red**: 1559 differences, every one over stale order words (each phase's plan's order words 224, and the applies) |
| `rounds3`: the plan's round bound at 3 | `liq_settle_plan.glsl`: `turn < SETTLE_ROUNDS` to `turn < 3` | the tick parity; the 96 by 72 scenes | before clause 12: **green** on both (above); with clause 12: **red**, 1 difference, clause 12's |

## Timing (K11)

The tools, in the tree beside `stall_probe.gd`: `tests/perf/liquids/device_stall/settle_timing.gd` (spike 6's `t1_settle.gd` under the tree's names, the flat law alone: the scene run on the device to a tick's hash point, then per take the substep's stages before the settle stage one by one, the four phases' cell lists, plan and apply as separate dispatches, `liq_surface`, and the stage whole as one submission; three takes, the middle printed) and `tests/perf/liquids/device_stall/call_timing.gd` (Task 20's submissions probe and spike 6's `t2_submissions.gd`, the tree's law alone: each call of twelve substeps timed from its record to the end of its wait, and each whole tick with its boundary). Both refuse a bare `-d` run.

The smoke check (Metal, 08:11, **not a take: load 24.1**): `settle_timing.gd -- poured 57 3`: live 404 at tick 57; the settle phases' plan and apply 1.42, 1.54, 1.55 ms (middle 1.54; plan 0.91, apply 0.62), the lists 2.18 ms, the stage whole as one submission 2.08 ms. `call_timing.gd -- calm`: 11 ticks, longest call 42.8 ms, mean 5.8 ms, none at 100 ms. These are no K11 figures.

K11's takes (Part B) were **not taken**. After the commit of Part A (`969507b`, 08:12) the one-minute load was 24.5; a bounded wait for a load under 4 (one check a minute, at most 60, spike 6's `wait_quiet.sh` form) read loads of 22.5 to 44.8 from 08:12 to 09:11 and gave up (`k11_wait_taskF9.log`; its least 22.50). The probe lock was never taken. The takes' script is ready in the scratch folder (`f9/tools/k11_takes.sh`: the lock, then `settle_timing.gd -- poured 57 3` and `call_timing.gd -- poured wash fill`, Vulkan then Metal, the load at each start and end).


## Fix round 1 (2026-12-27, Task F9's review: 0 Critical, 2 Important, 2 Minor; the device's code unchanged)

### Important 1: the plan's clear in a pair with no live particle

No case of the stage parity reached `liq_settle_plan.glsl`'s `if (!any_live) { clear_run_orders(cell_a); clear_run_orders(cell_b); return; }` (the review's count: 0 slots there over 225 cases and four phases).

- `tests/integration/liquids/liquid_settle_states.gd` (`_pair_cases`, after `flight_over_air`): two states, `dead_pair_alone` ("h": a dead water and a dead mercury particle in cell 5, a dead sand particle in cell 6) and `dead_pair_alone_upright` ("v", the same in cells 4 and 7). The phase that pairs the two cells (1 for "h", 3 for "v") finds them open, listed, and with no live particle (`LiqSettle.pair_runs` false); the other phases pair each cell with the ring. The twin's stage leaves each state as it is (no order, the state equal before and after, books whole; scratch `paths_probe.gd`, `mutants_taskF9/paths_probe_fix1.log`). The header names them.
- `tests/integration/liquids/test_liquid_parity_stages.gd`: `clear_paths(s, phase, paths)` (new, before `compare_settle`) sorts the listed slots of each case and phase that the plan clears without planning by the path it takes, by `LiqSettle.pairs_of`'s pairing and `LiqSettle.pair_runs`: in no pair, in a pair with an obstacle, in a pair of no live particle. `compare_settle` counts them beside its stale-order runs, prints them in its line and hands them back; `check` fails when any is 0. The clause's header says so.
- The counts, derived: the fixture 212 + 2 = 214 states; the cases 214 + the 13 scenes after stage 14 = 227; runs 227 x (4 phases + 5 whole stages) = 2043; over stale slots 227 x 5 = 1135; phases over stale order words 227 x 4 = 908. The paths: in a pair of no live particle, 3 slots a state in its one pairing phase, 6; with an obstacle, the review's 11 160 plus 3 slots in each of the three other phases of each state, 18, so 11 178; in no pair, 384 as before (the new states' cells are paired in every phase). The windowed line on Vulkan: "227 settle cases (227 states and scenes, of them 214 of the fixture, on 25 solvers; 2043 runs, 1135 over stale slots, 908 phases over stale order words, the slots there the plan clears unplanned by its path: in no pair 384, in a pair with an obstacle 11178, in a pair of no live particle 6)". No unit test pins the fixture's size.

Mutants (scratch copy, `liquid_parity_stages` alone, Metal, logs in `mutants_taskF9/`):

| mutant | change | the tree | result |
| --- | --- | --- | --- |
| `deadclear` | the two `clear_run_orders` lines inside `if (!any_live)` deleted | before the new states (HEAD 95c515a) | **green** (`mutant_deadclear_windowed_before_state.log`: 225 cases, 212 of the fixture) |
| `deadclear` | the same | with the new states and counts | **red**: 4 differences, all over stale order words, the first `case dead_pair_alone, stage liq_settle_plan_1 over stale order words, the order words: slot 0, word 0: twin 0, gpu 14` (`mutant_deadclear_windowed.log`) |
| `edgeclear` | the two `clear_run_orders(cell);` calls of `invocation` (L847, L857) made comments | with the new states and counts | **red**: 38 differences over stale order words in all four phases, the first `case scene_open_edges, stage liq_settle_plan_0 ...: slot 3, word 0: twin 0, gpu 56` (`mutant_edgeclear_windowed.log`) |

### Important 2: the wash scene's edge cell

The review's reading was checked on the twin's replay, tick by tick (scratch `wash_senders.gd`, kept as `mutants_taskF9/wash_senders.gd.txt`; log `wash_senders_taskF9_fix1.log`): the sand as powder in the landing cell's neighbours at each hash point.

- tick 16: one request into the landing cell (57, 69), 44_521; (58, 69), the edge, loses 44_521.
- tick 17: (56, 69), left of the landing cell over the floor wall, gains 44_521 as powder: the washed grain rested there (the rest rule).
- tick 20: two requests into the landing cell, 40_427 each; the edge loses 40_427 and (56, 69) loses 40_427.
- ticks 22, 24, 25, 34: (56, 69) erodes into (55, 69) (4094, 2735, 369, 710; it regains 4094 at tick 23).
- tick 31: two requests into the landing cell, 280 each; the edge loses 280 and (56, 69) loses 280.
- tick 35: one request, 14_652; the edge loses 14_652.
- end: the edge 948_696 = 1_048_576 - (44_521 + 40_427 + 280 + 14_652); the back cell 1_048_576; (56, 69) 6725 and (55, 69) 8487 (rested again at tick 45).

So the second sender is a powder cell, (56, 69), but not one of the pile: it holds the first grain washed off, rested. Its loss to the landing cell is 40_427 + 280 = 40_707, as the review read; its start is not a figure of the scene (0, then the rested grain), so what is asserted is its fall at each tick of a request into the landing cell.

- `tests/integration/liquids/test_liquid_scenarios_gpu.gd`: `WASH_RESTED` (new, (56, 69)); `WASH_EDGE_POWDER` removed (the derivation replaces it; the twin's replay below is the cross-check); `wash_own` records "falls", at each hash point with a request into the landing cell [tick, the edge cell's powder lost since the hash point before, `WASH_RESTED`'s]; `judge_wash` derives from `WASH_REQUESTS` the rows [tick, the tick's first request, the tick's others] = [[16, 44_521, 0], [20, 40_427, 40_427], [31, 280, 280], [35, 14_652, 0]] and expects "falls" to be them, and the edge cell's powder at the end to be ONE less the first request of each tick (948_696); its "Derived" paragraph says why (a powder cell erodes one portion a tick; which cell sends the second).
- The twin's replay of the scene with the skip on (`tests/godot_safe.sh --path . --headless -d --script tests/perf/liquids/scenarios_96_twin.gd -- wash`; `scenes_twin_wash_taskF9_fix1.log`): hash 782238095601321121 the pin, 0 failing clauses but the device-only line.
- Line 52 above is corrected in place (the old sentence struck).

### Gates

Import clean; unit 1059 run, 1059 passed, no script error, no warning (`unit_taskF9_fix1.log`); headless integration 11 run, 1 passed, 10 skipped, no script error (`integration_taskF9_fix1.log`); windowed (from 09:56, after the controller's window):

- Vulkan (09:57:51 to 10:07:12, `windowed_vulkan_taskF9_fix1.log`): line 2 `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max`; **11 run, 11 passed**; no script error; no warning.
- Metal (10:07:12 to 10:14:58, `windowed_metal_taskF9_fix1.log`): line 2 `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)`; **11 run, 11 passed**; no script error; the engine's one `WARNING: Never signaled fence.`.
- ERROR lines: 322 on each driver, equal kind by kind to Part A's final logs (`windowed_vulkan_taskF9.log`, `windowed_metal_taskF9.log`): the new states log nothing.

## K11 on the tree (2026-12-27, 10:16 to 10:17 PST; the controller's takes)

The machine went quiet by itself an hour after the bounded wait above gave up (10:15: 4.07; 10:16: 3.60). The takes were made at once by the controller, as the plan's Step 7 has them: on the head `26d3180` (this task's `969507b` and its fix round 1, which changed no stage's code), in a scratch copy made by `git archive`, under the probe lock, one window at a time, Vulkan then Metal, **each take started at a one-minute load average under 4** (the script, `k11_takes_taskF9.sh.txt`, waits for it before every take; its own lines, `k11_takes_taskF9.out.log`: quiet at the first check each time, 3.44, 3.32, 3.79, 3.57). Every run ended `godot_safe: no script error (Godot's exit status 0).`; every scene's end hash equals its pin.

**The stage** (`settle_timing.gd -- poured 57 3`: the four settle phases' plan and apply dispatches on `poured` at tick 57 as the device reaches it, live 404; the lists not counted; the middle of three takes; **at most 3.0 ms**):

| driver (log), the load at its start | the three takes | the middle | plan + apply (the middle of each) | the lists before them | the stage as one submission |
| --- | --- | --- | --- | --- | --- |
| Vulkan (`settle_timing_vulkan_taskF9.log`), 3.44 | 1.45, 1.43, 1.48 ms | **1.45 ms** | 0.85 + 0.58 | 2.08 ms | 1.98 ms |
| Metal (`settle_timing_metal_taskF9.log`), 3.32 | 1.40, 1.32, 1.42 ms | **1.40 ms** | 0.82 + 0.57 | 2.04 ms | 1.97 ms |

Beside them: the first law's stage on this state 29.8 ms (spike 6; Task 20b's tree); spike 6's flat law before its five cures 1.55 and 1.57 ms on a quiet machine; spike 8's 1.98 ms on Vulkan at a load of 37 and 1.66 ms on Metal at a load of 7 (Task F1).

**The call** (`call_timing.gd -- poured wash fill`: a call of the tick's twelve substeps, record, submit and wait, the boundary not in it; one run a driver; **no call of 100 ms or more**):

| driver (log), the load at its start | scene | the longest call (its tick) | the mean call | calls of 100 ms or more | the longest whole tick with its boundary |
| --- | --- | --- | --- | --- | --- |
| Vulkan (`call_timing_vulkan_taskF9.log`), 3.79 | poured (160 ticks) | 52.6 ms (51) | 18.2 ms | **0** | 118.2 ms |
| | wash (60) | 58.0 ms (55) | 40.0 ms | **0** | 149.3 ms |
| | fill (80) | 51.2 ms (1) | 34.9 ms | **0** | 121.9 ms |
| Metal (`call_timing_metal_taskF9.log`), 3.57 | poured | 59.5 ms (26) | 17.9 ms | **0** | 234.1 ms |
| | wash | 57.9 ms (59) | 40.8 ms | **0** | 147.6 ms |
| | fill | 63.2 ms (1) | 32.3 ms | **0** | 130.9 ms |

The Metal run started at 3.57 and the one-minute figure read 4.33 and 4.59 before its second and third scenes (`poured`, `wash`): the run's own work and the Vulkan run's before it are in that minute. The bound is an upper one and was held there too.

Beside them, recorded and not gated: Task 20b's tree (the first law on the device) on `poured`: longest call 367.8 ms and mean 101.0 ms on Vulkan, 375.8 and 107.0 on Metal, 80 and 83 calls of 100 ms or more, the longest whole tick 439.6 and 435.4 ms (`task20b.md`); spike 6's flat law on a quiet machine, longest / mean / longest whole tick: `poured` 51.1 / 21.3 / 116.0 ms on Vulkan and 50.5 / 20.7 / 114.7 on Metal, `wash` 55.6 / 39.2 / 117.2 and 49.1 / 38.0 / 111.0, `fill` 61.1 / 34.0 / 119.8 and 48.9 / 32.6 / 111.8 (spike 8's report, its T2 table's last column).

**K11 is met on the tree on both drivers**: the settle stage 1.45 ms (Vulkan) and 1.40 ms (Metal) for 3.0; no call of 100 ms or more in `poured`, `wash` or `fill` on either driver (the longest 58.0 ms on Vulkan, 63.2 ms on Metal). The takes under load made forty minutes before (`k11_loaded_taskF9.md`: the stage 2.61 and 2.70 ms at a load of 41; calls of 100 ms on Vulkan that moved from run to run) are settled by these: the long calls were the load's.

## The controller's gates on the task's commits (2026-12-27)

Each in a scratch copy of the tree made by `git archive`, never the checkout; every `-d` run through `tests/godot_safe.sh`; one window at a time.

| tree | when (PST) | import | unit | headless integration | windowed Vulkan | windowed Metal |
| --- | --- | --- | --- | --- | --- | --- |
| `95c515a` (Part A, `969507b`, and the wait's record) | 09:14 to 09:43 | status 0, no ERROR line | `Total: 1059  Passed: 1059  Failed: 0`, no warning | `Total: 11  Passed: 1  Failed: 0  Skipped: 10` | `Total: 11  Passed: 11  Failed: 0  Skipped: 0`, no warning | `Total: 11  Passed: 11  Failed: 0  Skipped: 0`, the engine's one `WARNING: Never signaled fence.` |
| `26d3180` (fix round 1) | 10:19 to 10:48 | (the copy's, 10:16: status 0, no ERROR line) | `Total: 1059  Passed: 1059  Failed: 0`, no warning | `Total: 11  Passed: 1  Failed: 0  Skipped: 10` | `Total: 11  Passed: 11  Failed: 0  Skipped: 0`, no warning | `Total: 11  Passed: 11  Failed: 0  Skipped: 0`, the one fence warning |

Every run's last line: `godot_safe: no script error (Godot's exit status 0).` The driver lines, read in each windowed log's line 2: `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` and `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)`. Against the implementer's logs: on `95c515a` the eleven result lines of each driver equal the implementer's word for word but timings, loads and the name of a slowest run; on both trees the ERROR lines are 322 a driver and equal to the implementer's kind by kind with the numbers masked. On `26d3180` the stage parity's line reads on both drivers: 227 settle cases (214 of the fixture), 2043 runs, 1135 over stale slots, 908 phases over stale order words, the slots the plan clears by its path: in no pair 384, in a pair with an obstacle 11178, in a pair of no live particle 6.

The task's review (one reviewer): spec compliant, 0 Critical, 2 Important (both on the tests' side, closed by fix round 1 and re-checked: both addressed), Minors kept for the whole-branch review.
