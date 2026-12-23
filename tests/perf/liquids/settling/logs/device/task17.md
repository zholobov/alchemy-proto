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

Load averages: red 2.84 3.42 5.12; round 1 on Vulkan 11.19 10.29 7.74; round 2 on Vulkan 3.57 7.75 10.21, on Metal 8.58 8.25 9.63. The largest, crowd_keys_1024 at 280 ms on Metal, is under a third of the second the Metal driver waits for a dispatch. The mend on the keys' crowd costs about twice the merge's search, as the stage's header counts it (n * n against n * (n - 1) / 2); the stage's and the pack's cost paragraphs carry these figures.

## Each failing test's first difference (both drivers, word for word, as at round 1)

- `liquid_parity_stages`: 2 (as at the base), `edge gravity_after_a_load, substep: cell_start[18]: twin 0, gpu 1` and `the stale pool, 37 of 60 kept, two substeps: particles[1]: twin 447751, gpu 338680` (whole substeps, the settle stage 14b: Tasks 18 to 20).
- `liquid_parity_tick`: 177 (as at the base), the first `golden_tick_5, substep 0 of the tick: cell_start[41]: twin 5, gpu 6`.
- `liquid_gpu_driver`: 4 (as at the base), the first `the live count's law, 1 call(s): particles[48]: twin 222035, gpu 190781`.
- `liquid_parity_readback`: 34 (base 37), the first `golden_tick_5 after 1 substep(s), the state after the readback: cell_start[41]: twin 5, gpu 6`.
- `liquid_parity_boundary`: 372 (base 391), the first `golden, tick 7, the readback: slot_count[608]: twin 8, gpu 6`.
- `liquid_lost_read`: 22 (base 27), the first `an upload behind the loss: the tick's readback: equal; the state after it: cell_start[41]: twin 5, gpu 6`; the base's `live: twin 1, gpu 3` is gone.
- `liquid_scenarios_gpu`: 35 clauses (as at the base).

None of them opens with a difference of `live` or of an appended slot. What they name is whole substeps (`cell_start`, `particles`: the twin's settle stage) and, behind them, the readback's fields.

## The two drivers

Every test's line is the same on both drivers once the timings ("mean ... us", "max ... us", "took ... ms") and the load averages are masked: all eleven. Every line of round 2 on Vulkan but `liquid_parity_apply`'s is the same, so masked, as round 1's on Vulkan. The Metal log holds the engine's one `WARNING: Never signaled fence.`, as the base's does.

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
