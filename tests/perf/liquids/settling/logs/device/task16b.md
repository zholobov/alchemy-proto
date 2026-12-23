# The windowed integration runner after the settling plan's Task 16b (2026-12-22 to 2026-12-23)

Task 16b ports to the device the cell sums and the density of the settling design's amendment 1: stage 1 (`liq_clear`) clears the condensed sums, the liquid at rest and the slab bank; stage 2 (`liq_p2g` part 0) adds a condensed particle's amount to `cell_sub_condensed` and, inside `QUIET_SPEED_Q` on both axes, to `rest_liquid` (S19, S21); stage 3 (`liq_normalise` part 0) ranks the condensed sums in a cell that holds liquid (S19); stage 3b (`liq_p2g` part 1) lays a liquid or sediment particle in the slab bank and a gas particle's product in the mass words (S25); stage 3c (`liq_normalise` part 1) adds the thrust of the stratified slabs to the mass words, stores them, and writes `p_air` (S25, S22). `LiquidStateRange.fault` checks `slab_order`; `LiquidParity.pattern_state` gives it a permutation. Read against Task 16's record, `task16.md` (base `e3671ca`).

Every run went through `tests/godot_safe.sh` under `-d`, one Godot process at a time, stdin from `/dev/null`, each under `timeout`; no new crash report in `~/Library/Logs/DiagnosticReports/`. Clock times from `date`, PST.

- The parity's tally on the twin alone, headless, with the new `MUST_SEE` names in the list and the states that meet them not yet laid: a scratch script that calls `TestLiquidParityStages.prepare()` and prints each name's count, 23:28:23 to 23:28:33, log `seen_task16b_red.log` ("not met" names the five that no state met yet: the gas tie and the four quiet-speed bounds; the other ten new names were already met by the scenes).
- The same after the states were laid in `edge_16`, 23:33:18 to 23:33:29, log `seen_task16b_laid.log` ("not met" `[]`).
- Headless unit suite, red (Step 1's tests in place, nothing of `src/` changed): 23:28:50 to 23:33:09, log `unit_task16b_red.log`: 1036 run, 2 failed (`parity_pattern_state_distinct`, `state_range_fault_per_word`), no script error, no warning.
- Red, Vulkan (the tests and states in place, no shader or solver change): `tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd`, 23:33:35 to 23:37:29, log `windowed_vulkan_task16b_red.log`.
- The task's tree, headless: import 23:45:12 to 23:45:14; unit suite 23:45:14 to 23:48:54, log `unit_task16b.log` (1036 run, 1036 passed, no script error, no warning); integration runner 23:48:54 to 23:48:55, log `integration_task16b.log` (11 run, 1 passed, 0 failed, 10 skipped, no script error).
- Vulkan, the task's tree: the same command, 23:49:06 to 23:52:44, log `windowed_vulkan_task16b.log`.
- Metal, the task's tree: the same without the driver flag, 23:52:58 to 23:59:21, log `windowed_metal_task16b.log` (slower than Task 16's: the machine's load average stood at 19 to 25 during it, against 2 during the Vulkan run).

Each log's last line, `exit N`, is the wrapper's exit status appended by the command that ran it.

| test | base (Task 16, both) | red, Vulkan | Vulkan | Metal |
| --- | --- | --- | --- | --- |
| rb_obstacle_mask_blocks_liquid | PASS | PASS | PASS | PASS |
| liquid_gpu_smoke | PASS | PASS | PASS | PASS |
| liquid_table_refused | PASS | PASS | PASS | PASS |
| liquid_parity_stages | FAIL | FAIL | FAIL | FAIL |
| liquid_parity_tick | FAIL | FAIL | FAIL | FAIL |
| liquid_gpu_driver | FAIL | FAIL | FAIL | FAIL |
| liquid_parity_readback | FAIL | FAIL | FAIL | FAIL |
| liquid_parity_apply | FAIL | FAIL | FAIL | FAIL |
| liquid_parity_boundary | FAIL | FAIL | FAIL | FAIL |
| liquid_lost_read | FAIL | FAIL | FAIL | FAIL |
| liquid_scenarios_gpu | FAIL | FAIL | FAIL | FAIL |

Totals: 11 run, 3 passed, 8 failed, 0 skipped, no script error, in every run.

## The stage parity's differences by step

| step | base (Task 16) | red, Vulkan | Vulkan and Metal |
| --- | --- | --- | --- |
| stage liq_clear | 8 | 13 | none |
| stage liq_p2g | 12 | 12 | none |
| stage liq_normalise | 1 | 2 | none |
| stage liq_mass | 13 | 13 | none |
| stage liq_density | 12 | 13 | none |
| stage liq_jacobi | 9 | 9 | 9 |
| stage liq_gradient | 9 | 9 | 9 |
| the solve at 1, 2, 3, 39 and 41 sweeps, twice | 3 each | 3 each | 3 each |
| substep (the edge `gravity_after_a_load`) | 1 | 1 | 1 |
| 37 of 60 kept, two substeps (clause 10's whole-substep form) | 1 | 1 | 1 |
| total | 81 | 88 | 35 |

The red run's rise over the base (liq_clear 8 to 13, liq_normalise 1 to 2, liq_density 12 to 13) is the hand states' new stale scratch (`SCRATCH` gained `cell_sub_condensed`, `rest_liquid`, `cell_slab_amount`, `p_air`) and the cells laid in `edge_16`. On the task's tree no key names stage 1, 3, 3b or 3c, none names a stage Task 16 cleared, and clause 11 (the dominant state) holds no `liq_mass` line. What is left is Task 16c's (stages 8 and 9, the solve at other counts) and the two whole-substep forms. "Not met" is `[]` in the red run and on both drivers; the particle stages' 110 branches are met on their cases, 58 of them on the scenes' first inputs as well. The five `driver` lines are the base's, word for word (the twin's driver runs `LiqSettle`, the fixture's list does not: Task 20).

The first eight listed, the task's tree (both drivers): `fill_pouring, stage liq_jacobi: p[136]: twin 6019, gpu 5945`, `fill_pouring, stage liq_gradient: v[136]: twin 82768, gpu 82495`, the same scene's solve at 1, 2, 3, 39 and 41 sweeps (`p[136]`), then `bubble_rising, stage liq_jacobi: p[149]: twin 3333, gpu 3304`. The red run's first eight were the base's (`golden_tick_5, stage liq_clear: cell_sub_condensed[364]: twin 0, gpu 262144` and the same scene's liq_p2g, liq_mass and liq_density lines, then `fill_pouring`'s four).

## Each failing test's first difference (both drivers, word for word)

- `liquid_parity_stages`: above.
- `liquid_parity_tick`: 204 differences (red 229, Task 16's 220), the first `golden_tick_5, substep 0 of the tick: cell_start[41]: twin 5, gpu 6` (the red run's: `golden_tick_5, the stages one by one: cell_sub_condensed[508]`); its `driver` lines as at the base.
- `liquid_gpu_driver`: 4 differences (Task 16's 10), the first `the live count's law, 1 call(s): particles[48]: twin 222035, gpu 190781` (as at the base).
- `liquid_parity_readback`: 59 differences (red 61, Task 16's 59), the first `golden_tick_5 after 1 substep(s), the state after the readback: cell_start[41]: twin 5, gpu 6` (red: `cell_sub_condensed[508]`).
- `liquid_parity_apply`: 36 differences (Task 16's 39), the first `case merge_cascade, liq_merge_split: live: twin 58, gpu 57` (as at the base).
- `liquid_parity_boundary`: 441 differences (Task 16's 489), the first `golden, tick 7, the readback: slot_count[608]: twin 8, gpu 6` (Task 16's: `golden, tick 1, the state: cell_sub_condensed[364]: twin 262144, gpu 0`).
- `liquid_lost_read`: 27 differences (Task 16's 38), the first `an upload behind the loss: the tick's readback: equal; the state after it: cell_start[41]: twin 5, gpu 6` (Task 16's: `cell_sub_condensed[1228]`).
- `liquid_scenarios_gpu`: 34 clauses fail, the first `fill: UNMET, the rest: [particles moving, the largest speed] at the hash point of tick 79: expected [140, 41424], got [33, 5811]` (as at the base; its pins are Task 20's).

No failing test's printed lines name an array of stages 1 to 3c (`cell_sub_condensed`, `rest_liquid`, `cell_slab_amount`, `p_air`, the mass words, the fills, `dominant`, `mass`, `rho`, `inv_rho`, `type`) on either driver. The first array each names is now the driver's list (`cell_start`, the twin's settle stage moving particles: Task 20), a particle word after whole substeps, the boundary's merge (Task 17), or the pressure (Task 16c).

## The two drivers

Every test's line is the same on both drivers once the timings ("mean ... us", "max ... us") and the load averages are masked: eight identical word for word, and `liquid_parity_tick`, `liquid_parity_readback` and `liquid_parity_apply` differing only in those. The Metal log holds the engine's one `WARNING: Never signaled fence.`, as the base's does.

## The scratch tally probe

Not in the tree (an entry point under `tests/` carries the entry guard); its text, run as `tests/godot_safe.sh --path . --headless -d --script <scratch>/seen_probe.gd`:

```gdscript
extends SceneTree


func _init() -> void:
	var prepared := TestLiquidParityStages.prepare()
	var seen: Dictionary = prepared["seen"]
	var unseen := PackedStringArray()
	for what in TestLiquidParityStages.MUST_SEE:
		var n := int(seen.get(what, 0))
		print("seen %6d  %s" % [n, what])
		if n == 0:
			unseen.append(what)
	var met: Dictionary = prepared["met"]
	var unmet := PackedStringArray()
	for what in LiquidParticleStates.MUST_SEE:
		if int(met.get(what, 0)) == 0:
			unmet.append(what)
	var scenes: Array[Dictionary] = prepared["scenes"]
	print("scene gaps: %s" % str(LiquidParityScenes.faults(scenes)))
	print("not met: %s" % str(unseen))
	print("particle branches not met: %s" % str(unmet))
	quit(0)
```
