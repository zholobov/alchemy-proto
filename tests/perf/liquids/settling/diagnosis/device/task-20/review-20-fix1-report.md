# Re-review of Task 20, fix round 1 (4928deb to 6281bd1)

### Finding Verdicts

- **I1 (the twin's judging from a valid run): ADDRESSED.** `scenes_twin_committed_task20.log` ends `godot_safe: no script error (Godot's exit status 0).` and `SCENES_TWIN 12 scene(s) judged; 0 failing clause(s) other than the device-only one; 12 device-only line(s)`. All twelve scenes ran in one headless run through the test's own judges. Each of the twelve hashes prints equal to its `GOLDEN_96_*` pin. The source files changed in the round have mtimes before 13:51:53, and the run began at 13:58:46, so it ran on the final tree. All 12 device-only lines read `expected 0, got -1`. The record (task20.md part 6, and the correction in part 5's "What the order asked") defines "clean" as "no failing clause but the device-only one". It names `scenes_twin2_task20.log` INVALID and no source. The report says the same.
- **M9 (runner committed): ADDRESSED.** `tests/perf/liquids/scenarios_96_twin.gd` extends SceneTree. The guard is the first statement of `_process`, and no `_initialize` or `_init` runs before it. The guard text is exact. The unit run's entry-guard line reads "18 entry point(s), 0 bare". The scenario test's header (`test_liquid_scenarios_gpu.gd:14-17`) names the runner. The I1 run was taken with it.
- **R320 (mislabelled log): ADDRESSED.** `gate_windowed_metal_unflagged_task20.log` exists (a pure rename in the stat). `gate_windowed_vulkan_task20_controller.log` is committed. The record's table line is corrected, with a dated note naming the controller's log as the Vulkan gate of 4928deb. REPORT.md's "11 of 11 on each" sentence carries the correction. Driver lines of this round's gates: `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` in `gate_windowed_vulkan_fix1_task20.log`, `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)` in `gate_windowed_metal_fix1_task20.log`. Both end `no script error (Godot's exit status 0)` and `Total: 11 Passed: 11 Failed: 0`. Both are quoted in the record's gate table.
- **M1 (wash 107.2 ms, laid at 60 ticks): ADDRESSED.** REPORT.md says "at most 107.2 ms (wash)" and adds the clause that these runs laid at 60 ticks, before R312.
- **M2 (4.6.2 inference): ADDRESSED.** It now reads "would have given such a wait up ... This is inferred from the two figures; the wiring never ran on 4.6.2."
- **M3 (second FLUID-over-pressing-AIR instance held): ADDRESSED.** `SEEN_AT_LEAST` = {"a FLUID cell with a pressing AIR cell under it": 2} (`test_liquid_parity_stages.gd`, the new const and the loop at 1436-1438). The loop appends to `unseen` when `seen < 2`, and `unseen.is_empty()` is part of `ok` (line 1536), so a count of 1 fails. `seen_under_fix1_task20.log` gives a total of exactly 2, all from edge_16. The mutation log `m3_mutation_vulkan_fix1_task20.log` has the driver line `Vulkan 1.2.357`, `exit status 1`, `[FAIL] liquid_parity_stages`, and `not met ["a FLUID cell with a pressing AIR cell under it (1 of at least 2)"]` with 0 differences. Exactly the intended failure. Restored by `cmp` per the report. I have no log of the cmp, only the record's claim, and `git status` shows only `project.godot` modified, so the tree is clean.
- **M4 (re-wrapped docstrings): ADDRESSED, with one new long line (see New Breakage).** The five paragraphs are re-wrapped in the diff, the words are the same, and under `src/` only the comment of `liquid_gpu_solver.gd` changed.
- **M5 (ledge and burst wording): ADDRESSED.** `judge_ledge` says "run all twelve, none slept through" (`LEDGE_WOKEN` = [12, 0]). `LAID_SCALED_BURST` is kept, and the const's text and the judge's text say it holds 0: no burst at tick 88.
- **M6 (`LAID_REQUEST_TICKS`): ADDRESSED.** The constant is retired. laid passes `2 + LAID_TRAPS.size()` (value 2, unchanged), and the const's text derives it (two paints plus one per trap). level's literal 2 gets a comment. The strength is the same.
- **M7 (one tracer helper, no underscore calls where a public name exists): ADDRESSED.**
  - `LiquidParity.sink_tracer` (`liquid_parity.gd:208`) reads `SettlingScenes.tracer(start, "sink:1")["particles"]`, which collects every mercury index. It gives a failure line and -1 unless exactly one is found.
  - Both callers (`compare_passage`, `save_mid_passage`) return `[]` on a negative result.
  - The old loop kept the last mercury index. Sink:1 holds one, and the gates passed, so behaviour is the same for the callers.
  - `compare_width_box` now calls the public `LiquidSettleStates.registry_props()`. Its body is the same as `SettlingScenes._registry()`: `SUBSTANCE_PATHS` loaded in order behind a null.
  - `TestLiquidProbes._fresh()` is left, and the record says so.
- **M8 (clause 10 by equality): ADDRESSED.**
  - `passage == passage_wanted()`, with `[61, 61, 81, BOTTOM_ROW, 1152, 14, 82, 14]`.
  - Arithmetic: 13 * 5056 = 65_728, minus 65_536 is 192, plus 5 * 192 = 960 gives 1152. The code writes `5 * 192 + 13 * 5056 - 65_536`, which is the same. skipped = 8 * 12 - 82 = 14. BOTTOM_ROW is 4 + 6 = 10.
  - Derived in the text (row, credit, skipped, the 82, the equality of waiting and followed). `PASSAGE_WAITING` = 61 and `PASSAGE_SLEPT` = 81 are named "pinned by replay (observed on the twin, not derived)".
  - It is stronger than before: `passage[2] >= 0` is now `== 81`, `passage[4] != 0` is `== 1152`, `[5]` and `[7]` are `== 14`, and `[6]` was unchecked and is now `== 82`. The message's `%s` and argument order line up.
  - The record says both drivers read the same row, and the gate runs passed.

### New Breakage in the Fix Diff

- **Minor, `tests/integration/liquids/test_liquid_scenarios_gpu.gd:223`.** M5's rewrite left a 123-column comment line: "## (0: no burst at tick 88, where the old law erupted); the gas requests; the bridge's sky figures summed over the run; and". This is the width M4 was fixing elsewhere. The paragraph before it, around lines 218-224 ("## the largest speed at the hash points of ticks 10 to 87 and at tick 88"), is ragged too. It is a wrap fix only.
- **Minor, `tests/perf/liquids/scenarios_96_twin.gd:881`.** The device-only filter matches the phrase "the readbacks that took the slow road" alone, not the value, so a line "expected 0, got 3" would also be set apart. The phrase belongs to exactly one clause (`test_liquid_scenarios_gpu.gd:709`), and all 12 logged lines read `got -1`. The twin builds no readback buffer, so a nonzero count there cannot occur. It is not wider than the one clause. A `got -1` check would make it exact.
- Checked and clean:
  - Scope: no pin value, scene or clause was weakened. The only pin removed is `LAID_REQUEST_TICKS`, and its value moved into the call unchanged.
  - No `@warning_ignore` in any file the diff touches.
  - `src/` holds only the comment re-wrap.
  - The unit total stays 1049, with no warning in the log.

### Out-of-Scope Observations

- `SettlingScenes._registry()` (private) is still called from other classes: `tests/integration/liquids/liquid_apply_states.gd:689` and the unit tests `test_liquid_settle_scenes.gd:1010` and `test_settling_measure.gd:522, 658, 794, 891`. M7 named only `compare_width_box`. A public name for it would clear the rest.
- The `13` in PASSAGE_CREDIT's text (65_536 / 5056 = 12.96, so 13 substeps) is not spelled out in the comment. It leans on "as sink:1's record derives them". The value equals the observed 1152 on both drivers.

### Every command that ran Godot (or "none"); processes stopped (or "none")

- Godot: none. I read the logs and the diffs only.
- Processes stopped: none.

### Verdict

**Fix round:** All findings addressed, no new Critical/Important breakage. Two Minors are new: the over-width comment line at `test_liquid_scenarios_gpu.gd:223`, and the looseness of the device-only filter in `scenarios_96_twin.gd`. Neither blocks.
