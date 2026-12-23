# The windowed integration runner after the settling plan's Task 16c (2026-12-23)

Task 16c ports to the device the pressure of the settling design's amendment 1 and the changed flag of remedy A: stage 8 (`liq_jacobi`) gathers an AIR side at its `p_air` with the cell's own weight (S22) and a FLUID side of the cell's column at the lower cell's `inv_rho` (S24), the mean staying in the row; its first sweep (part 0) compares nothing, every later sweep (part 2) compares its store with the word it overwrites, its own cell of the buffer it writes read before the store, and the copy after an odd count (part 1) compares `p_next` with `p` before it stores; stage 9 (`liq_gradient`) reads `p_air` for a side that is not FLUID and weighs a v face between two FLUID cells by the lower cell's `inv_rho`. `LiquidDispatchPlan.jacobi_rows` gives sweep 0 part 0, a sweep k >= 1 part 2 and the copy part 1, with the sets as before (65 and 66 dispatches a substep, unchanged).

Every run went through `tests/godot_safe.sh` under `-d`, one Godot process at a time, stdin from `/dev/null`, each with a time limit; no new crash report in `~/Library/Logs/DiagnosticReports/` (the newest is of 2026-12-16). Clock times from `date`, PST.

- The parity's tally on the twin alone, headless, with the eight new `MUST_SEE` names in the list and their tally lines not yet written: the scratch probe below, 00:32:30 to 00:32:43, log `seen_task16c_red.log` ("not met" names the eight). Every one of them is met by a state already laid, so no state was laid for them: the tally written, 00:33:20 to 00:33:32, log `seen_task16c_tally.log` ("not met" `[]`, the probe's per-scene lines say which state meets each name). Which FLUID cell has a pressing AIR side, and where: `pressing_sides_task16c.log` (00:32:55 to 00:33:06).
- The premise of clause 8's two states typed by hand on the twin alone (the flag 1, 0, 1, 0 and 0, 0, 0, 0 and the fields): 00:33:42 to 00:33:43, log `flag_premise_task16c.log` (every row held).
- Headless unit suite, red (Step 1's tests in place, nothing of `src/` changed): 00:33:50 to 00:38:40, log `unit_task16c_red.log`: 1036 run, 1 failed (`plan_jacobi_rows`), no script error, no warning.
- Red, Vulkan (the tests and the typed states in place, no shader or solver change): `tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd`, 00:39:07 to 00:43:37, log `windowed_vulkan_task16c_red.log`.
- The task's tree, headless, first: unit suite 00:45:13 to 00:50:38, log `unit_task16c_green1.log` (1036 run, 1036 passed); integration runner 00:50:38 to 00:50:39, log `integration_task16c_green1.log` (11 run, 1 passed, 0 failed, 10 skipped). A paragraph of `liq_gradient.glsl`'s header was re-wrapped after it (comments alone), so both were run again on the tree as committed, below.
- Vulkan, the task's tree: the same command, 00:51:27 to 00:55:01, log `windowed_vulkan_task16c.log`.
- Metal, the task's tree: the same without the driver flag, 00:58:14 to 01:01:49, log `windowed_metal_task16c.log`.
- The task's tree as committed, headless: import 01:02:34 to 01:02:35; unit suite 01:02:35 to 01:06:33, log `unit_task16c.log` (1036 run, 1036 passed, no script error, no warning); integration runner 01:06:33 to 01:06:35, log `integration_task16c.log` (11 run, 1 passed, 0 failed, 10 skipped, no script error).
- After it, one docstring of `compare_flag_states` in `test_liquid_parity_stages.gd` was re-wrapped (comments alone: the file's text with its comments stripped is equal before and after), and the integration runner, which loads the file, run headless again: 01:08:02 to 01:08:03, log `integration_task16c_after_comment.log` (11 run, 1 passed, 0 failed, 10 skipped, no script error, no warning).

Each log's last line, `exit N`, is the wrapper's exit status appended by the command that ran it.

| test | base (Task 16b, both) | red, Vulkan | Vulkan | Metal |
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

| step | base (Task 16b) | red, Vulkan | Vulkan and Metal |
| --- | --- | --- | --- |
| stage liq_jacobi | 9 | 9 | none |
| stage liq_gradient | 9 | 9 | none |
| the solve at 1, 2, 3, 39 and 41 sweeps, twice | 3 each | 3 each | none |
| the solve at 2 sweeps, once (the alternating pair) | (no such state) | 1 | none |
| the solve at 40 sweeps, once (the alternating pair) | (no such state) | 1 | none |
| substep (the edge `gravity_after_a_load`) | 1 | 1 | 1 |
| 37 of 60 kept, two substeps (clause 10's whole-substep form) | 1 | 1 | 1 |
| total | 35 | 37 | 2 |

The red run's two new lines are the alternating pair at 2 and 40 sweeps: the old device set the flag at every sweep that changed a cell, so an even count of a solve that swaps two fields set it where the twin, judging the solve whole, leaves it clear. At 1 and 3 sweeps both set it, and the stale column (`scratch_column`) equalled the twin's already, since the old device compared each store with the word it read and the column's every sweep reproduces its field: the column holds the new device to comparing nothing at sweep 0 (its `p_next` is stale). On the task's tree no key begins `stage liq_`, none names the solve at any count, and "not met" is `[]` in the red run and on both drivers; clause 9's 22 edge cases, clause 10's 11 cases with their 110 branches and clause 11 hold, and the two typed states' premises hold (`premises not held []`). What is left: the five `driver` lines (equal word for word to the base's) and the two whole-substep forms, `edge gravity_after_a_load, substep: cell_start[18]: twin 0, gpu 1` and `the stale pool, 37 of 60 kept, two substeps: particles[1]: twin 447751, gpu 338680`. Each runs whole substeps by the two drivers, and the twin's substep runs the settle stage, stage 14b (`LiqSettle`), which the device's substep does not hold before Tasks 19 and 20; clause 1 shows every one of the nineteen stages the device has equal to the twin's alone on every state, so the substeps differ by the stage between them and nothing else: a cell list after the settle stage moved a particle, and a particle word the settle stage wrote. (Added by the plan's controller on 2026-12-23 after the task's review, its Minor 4: that last clause is an inference, not something a run shows. Clause 1 uploads once and runs the nineteen stages one at a time in sequence, comparing after each; it never takes the whole substep's path, which is one recorded list with the driver's words and the turn. The comparison prints the first difference alone, and `changed` stands behind `cell_start` and `particles` in its order, so a difference there would not be seen behind these two lines. What the runs show: every array compared before `cell_start` is equal at both points, the two arrays named are ones the settle stage writes, and the keys and the five driver lines are byte-equal to Task 16b's. Task 20, which gives the device the stage, is where the two forms must turn equal.)

## Each failing test's first difference (both drivers, word for word)

- `liquid_parity_stages`: above.
- `liquid_parity_tick`: 177 differences (red and base 204), the first `golden_tick_5, substep 0 of the tick: cell_start[41]: twin 5, gpu 6`; its `driver` lines as at the base.
- `liquid_gpu_driver`: 4 differences (as at the base), the first `the live count's law, 1 call(s): particles[48]: twin 222035, gpu 190781`.
- `liquid_parity_readback`: 37 differences (red and base 59), the first `golden_tick_5 after 1 substep(s), the state after the readback: cell_start[41]: twin 5, gpu 6`; the `vel_x` lines the base listed are gone.
- `liquid_parity_apply`: 36 differences (as at the base), the first `case merge_cascade, liq_merge_split: live: twin 58, gpu 57` (Task 17's).
- `liquid_parity_boundary`: 391 differences (red and base 441), the first `golden, tick 7, the readback: slot_count[608]: twin 8, gpu 6`.
- `liquid_lost_read`: 27 differences (as at the base), the first `an upload behind the loss: the tick's readback: equal; the state after it: cell_start[41]: twin 5, gpu 6`.
- `liquid_scenarios_gpu`: 35 clauses fail (red and base 34), the first `fill: UNMET, the rest: [particles moving, the largest speed] at the hash point of tick 79: expected [140, 41424], got [0, 0]` (the base's got `[33, 5811]`: the fill's pool now rests at that hash point on the device; the pins are the old device's, Task 20's to re-take).

No failing test's printed lines name an array of stages 8 and 9 (`p`, `p_next`, `changed` as a difference, `u`, `v`) or a velocity read through them (`vel_x`) on either driver. The arrays they name: `cell_start` and `particles` (whole substeps, the twin's settle stage: Tasks 18 to 20), `slot_count` and `live` (the boundary's merge and its size rule: Task 17).

## The two drivers

Every test's line is the same on both drivers once the timings ("mean ... us", "max ... us") and the load averages are masked: eight identical word for word, and `liquid_parity_tick`, `liquid_parity_readback` and `liquid_parity_apply` differing only in those. The Metal log holds the engine's one `WARNING: Never signaled fence.`, as the base's does.

## The scratch probes

Not in the tree (an entry point under `tests/` carries the entry guard); each run as `tests/godot_safe.sh --path . --headless -d --script <scratch>/<probe>.gd`. The tally probe is Task 16b's with a block that prints, scene by scene, which of the new names each first input meets:

```gdscript
extends SceneTree

const NEW: PackedStringArray = [
	"a FLUID cell with a pressing AIR cell above it", "a FLUID cell with a pressing AIR cell beside it",
	"a FLUID cell with a pressing AIR cell under it", "a FLUID cell with an AIR side that does not press",
	"a FLUID cell over a FLUID cell of another density", "a FLUID cell under a FLUID cell of another density",
	"a vertical kept face between FLUID cells of two densities with the denser below",
	"a vertical kept face between FLUID cells of two densities with the lighter below",
	"a cell of liquid where a gas ties its largest sum over every kind",
]


func _init() -> void:
	var prepared := TestLiquidParityStages.prepare()
	var seen: Dictionary = prepared["seen"]
	var unseen := PackedStringArray()
	for what in TestLiquidParityStages.MUST_SEE:
		var n := int(seen.get(what, 0))
		print("seen %6d  %s" % [n, what])
		if n == 0:
			unseen.append(what)
	var scenes: Array[Dictionary] = prepared["scenes"]
	for scene in scenes:
		var inputs: Array[LiquidState] = scene["inputs"]
		var e := LiquidParity.copy_of(inputs[0])
		LiquidParityScenes.run_twin_stages(e, TestLiquidParityStages.SEEN_AFTER)
		var one := {}
		TestLiquidParityStages.seen_in(e, one)
		TestLiquidParityStages.seen_later(e, one)
		for what in NEW:
			if int(one.get(what, 0)) > 0:
				print("scene %s meets %d of: %s" % [scene["name"], int(one[what]), what])
	var met: Dictionary = prepared["met"]
	var unmet := PackedStringArray()
	for what in LiquidParticleStates.MUST_SEE:
		if int(met.get(what, 0)) == 0:
			unmet.append(what)
	print("scene gaps: %s" % str(LiquidParityScenes.faults(scenes)))
	print("not met: %s" % str(unseen))
	print("particle branches not met: %s" % str(unmet))
	quit(0)
```

The pressing sides probe prints, for every scene's first input after the twin's stages 1 to 7, each FLUID cell with an AIR side whose `p_air` is above 0 and the side's place (above, beside, under). The premise probe runs `LiqJacobi.run` on `LiquidParityScenes.alternating_pair()` and `scratch_column()` at each count of `TestLiquidParityStages.FLAG_COUNTS` and prints the flag, `p` and `p_next` against `FLAG_WORDS` and `FLAG_FIELDS`.
