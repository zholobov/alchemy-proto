# Task 16c report: the device's pressure on amendment 1's laws and the flag over the whole solve

Status: DONE_WITH_CONCERNS (the concerns are small and listed at the end; every gate the brief names holds as it expects).

Commit: `3b54d38` on `feature/liquids` (parent `e1f168c`), `feat(liquids): the device's pressure on amendment 1's laws: the pressing cell, the lower cell's weight, the flag over the whole solve`, with the two trailer lines. Not pushed. `project.godot` not staged (still ` M`).

## What changed, file by file

- `src/shaders/liquids/liq_jacobi.glsl`: header rewritten (three parts; the gather's laws S22 and S24; the order-free paragraph restated: an invocation also reads its own cell of the buffer it writes in part 2, and no other cell of it, before its store; the roads paragraph gains N13 and N14; the flag's comparisons). `p_air` bound at binding 8 (9 bindings). `gather(y, nx, ny, ...)`: an AIR side weighs `inv_c` with `p_air[n]`; a FLUID side reads `p[n]` weighed by `inv_rho[n]` below (`ny > y`), the unsigned mean in the row, `inv_c` above. `sweep(x, y, compared)`: the old `if (kept_value != cur)` is gone; when `compared` (part 2) it reads `int over = p_next[c]`, takes `atomicOr(changed[flag_word()], 1)` where `kept_value != over`, then stores. New `copy_back(x, y)` (part 1): reads `last = p_next[c]` and `before = p[c]`, takes the flag where they differ, then `p[c] = last`. `main`: part 1 is the copy, otherwise `sweep(x, y, k.part == 2)`. Include-hash lines unchanged (no include edited).
- `src/shaders/liquids/liq_gradient.glsl`: header (S22, S24, N13; the order-free paragraph names `p_air`; the roads paragraph re-wrapped with the bound of a pressure minus a `p_air`). `p_air` bound at binding 7 (8 bindings). `loss`: a side that is not FLUID reads `p_air`; two FLUID sides weigh the mean only when `ty == hy`, else the "here" cell's `inv_rho`; `inv_rho[there]` when "there" alone is FLUID.
- `src/liquids/liquid_dispatch_plan.gd`: `jacobi_rows`: sweep 0 part 0, sweep k >= 1 part 2, sets as before, copy part 1 after an odd count; its docstring and the header's `liq_jacobi` entry.
- `src/liquids/liquid_gpu_solver.gd`: `run_jacobi`'s docstring only (the rows are recorded as they come, each with its part's block).
- `tests/unit/test_liquid_dispatch_plan.gd`: `plan_jacobi_rows` rewritten for the new rows.
- `tests/integration/liquids/test_liquid_parity_stages.gd`: eight `MUST_SEE` names and their tally in `seen_later`; the stage 9 tally forms its step as `LiqGradient._loss` does (`p_air`, S24's weight); clause 8 gains `FLAG_COUNTS`, `FLAG_WORDS`, `FLAG_FIELDS` and `compare_flag_states` (+ `_field`), held in `check()`'s verdict and message; `_gas_lead` holds the lower gas id (R297); header clauses 8 and 9 and the Break list updated.
- `tests/integration/liquids/liquid_parity_scenes.gd`: `alternating_pair()`, `scratch_column()`, `PAIR_INV`, and a header paragraph for them.
- `tests/integration/liquids/liquid_edge_states.gd`: `_air_side_word`'s docstring read again against S22 and made exact (why `p_air` is 0 there).
- `tests/unit/test_liquid_pressure.gd`: comments only: `gradient_three_cells` "the AIR side at p = 0" made "at its p_air, 0 here" (its paragraph re-wrapped); the 108-column line of `air_pressure_two_roads_equal` re-wrapped (R297).
- `tests/perf/exact_arith/STAGES_REREAD.md`: the `liq_gradient.glsl` and `liq_jacobi.glsl` tables replaced; a dated bullet in the header's form (160 functions, 106 in the stages, from 105 by `liq_jacobi` 3 to 4; 40 atomics, 39 in the stages); "What the table holds" says 40 and names the two of `liq_jacobi`.
- `tests/perf/liquids/settling/logs/device/task16c.md` and fourteen logs beside it.
- No file of `src/liquids/twin/` was touched (no twin header was made stale by this task: the twin's headers say nothing of the device).

## The brief's Interfaces, statement by statement

1. Consumes `LiqJacobi.run/terms/_sweep`, `LiqGradient._loss`, `p_air`, `inv_rho`, `jacobi_rows`, `PARTS` (4), `EXCHANGED`, `blocks_of`: used as they stand; `PARTS` 4 gives part 2 its block, so no push word and no solver code changed.
2. `gather` as `terms`: AIR side weight `inv_c`, pressure `p_air[n]`; FLUID side `p[n]`, weight `inv_rho[n]` below, the mean in the row, `inv_c` above. `p_air` joins (9 bindings). The roads paragraph gains N13 and N14. Done.
3. `loss` as `_loss`: non-FLUID reads `p_air`; weight `inv_rho[here]`, the mean for two FLUID in one row, `inv_rho[there]` when it alone is FLUID. `p_air` joins (8). Done.
4. The flag by parts: part 0 stores and compares nothing; part 2 reads `p_next[c]` by its declared name before the store and takes the atomic where the store differs; part 1 takes the flag where `p_next[c] != p[c]`, then copies. `if (kept_value != cur)` is gone. Done; no new push word; no sweep index.
5. `jacobi_rows` as written (65 and 66 dispatches a substep, unchanged); `run_jacobi` docstring only. Done.
6. The order-free paragraph restated. Done.
7. Clause 8 gains the alternating pair at 1, 2, 3 and 40 sweeps (twin flag 1, 0, 1, 0) and the state with `p_next` set in every cell; `changed` is among `LiquidParity.compare`'s arrays (`LiquidGpuFrame.buffer_rows` lists it). Form: the two states are typed by hand with no particle, so they cannot pass through stages 1 to 7 as `COUNT_STATES`' scenes do; they have their own constants and function beside `compare_jacobi_counts` and run once from the laid state, as the twin tests do, with the twin's flag and field held as a premise.
8. The scenes as `MUST_SEE` names counted by `seen_later`: "a FLUID cell with a pressing AIR cell above it", "... beside it", "... under it", "a FLUID cell with an AIR side that does not press", "a vertical kept face between FLUID cells of two densities with the denser below", "... with the lighter below", "a FLUID cell over a FLUID cell of another density", "a FLUID cell under a FLUID cell of another density".
9. Stale words: at the brief's cited lines they had already been rewritten by Task 14 (`4aee27a`); `air_side_word` read again against S22 and its sentence made exact; the remaining stale sentences found are fixed (parity stages header clause 9, `gradient_three_cells` (b)).

## The tests and where their derivations are

- `plan_jacobi_rows` (`tests/unit/test_liquid_dispatch_plan.gd`, `_test_jacobi_rows`): the rows of -1, 0, 1, 2, 3, 40 and 41 sweeps derived in the docstring, each Break named.
- Clause 8's typed states: the derivations in `LiquidParityScenes.alternating_pair` and `scratch_column` docstrings and in `FLAG_*`'s comment, citing `jacobi_alternation_leaves_flag_clear`, `jacobi_first_sweep_reads_no_scratch` and `jacobi_settle_fixed_point` (`tests/unit/test_liquid_pressure.gd`), which derive them by hand. The premise held on the twin (`flag_premise_task16c.log`).
- The `MUST_SEE` names are a vacuity tally, met as follows (`seen_task16c_tally.log`, `pressing_sides_task16c.log`): pressing above: `fill_pouring` (8, 8), `bubble_rising`, `tall_pool`, `edge_16` (8, 10) and (15, 14); beside: `wash_sediment`, `tall_pool`, `edge_16` (3, 16), (5, 16), (1, 16); under: `edge_16` alone, FLUID (15, 12) over the pressing (15, 13) of the right column (one instance, from the edge's drawn particles); not pressing: every scene but the empty one; over and under another density, denser below: `laid_on_mercury`, `tall_pool`, `layered_at_rest`, `crowded`, `edge_16`, `gas_pocket`; lighter below: `crowded` and `gas_pocket` (water over steam at (0, 2)/(0, 3)). The gas tie with the lower gas id: `edge_16` (10, 3), air id 1 against water id 4.

## TDD evidence (red, then green; the wrapper's last line of each)

- Tally red (names in the list, tally lines absent), 00:32:30 to 00:32:43: "not met" names the eight; `godot_safe: no script error (Godot's exit status 0).`
- Unit red, 00:33:50 to 00:38:40: 1036 run, 1035 passed, 1 failed, exactly `plan_jacobi_rows` (its rows of 2, 3 and 40 sweeps show part 0 where part 2 is wanted); no warning; `godot_safe: no script error (Godot's exit status 1).`
- Windowed red, Vulkan, 00:39:07 to 00:43:37: tally `stage liq_jacobi = 9; stage liq_gradient = 9; the solve at 1/2/3/39/41 sweeps, twice = 3 each; the solve at 2 sweeps, once = 1; the solve at 40 sweeps, once = 1; substep = 1; 37 of 60 kept, two substeps = 1` (37), "not met" `[]`; `godot_safe: no script error (Godot's exit status 1).`
- Unit green (first), 00:45:13 to 00:50:38: 1036/1036; integration headless 00:50:38 to 00:50:39: 11 run, 1 passed, 0 failed, 10 skipped; both `no script error (Godot's exit status 0).`
- Unit green (as committed), 01:02:35 to 01:06:33: 1036/1036, no warning; integration 01:06:33 to 01:06:35: 11/1/0/10; integration again after a comment re-wrap, 01:08:02 to 01:08:03: 11/1/0/10; all `no script error (Godot's exit status 0).`

## The windowed outcome (both drivers)

Vulkan 00:51:27 to 00:55:01, Metal 00:58:14 to 01:01:49: 11 run, 3 passed, 8 failed, 0 skipped, no script error (`godot_safe: no script error (Godot's exit status 1).` on both). The lines equal word for word on both drivers once timings and load averages are masked; Metal holds the engine's one `WARNING: Never signaled fence.`.

- `liquid_parity_stages`: 2 differences, by step `substep = 1; 37 of 60 kept, two substeps = 1`; "not met" `[]`; no key `stage liq_`, none for the solve's counts; `8 solves on the two typed states (premises not held [])`; 22 edge cases, 11 particle cases, clause 11 all hold. Remaining lines, each stage 14b's:
  - the five `driver` lines (byte-equal to Task 16b's): the twin's own driver runs `LiqSettle`, which `twin_stages()` and `SUBSTEP_STAGES` gain in Task 20;
  - `edge gravity_after_a_load, substep: cell_start[18]: twin 0, gpu 1` and `the stale pool, 37 of 60 kept, two substeps: particles[1]: twin 447751, gpu 338680`: whole substeps by the two drivers, where the twin's substep runs stage 14b and the device's does not; clause 1 shows all nineteen device stages equal alone, so the substep differs by that stage only (a list entry and a particle word the settle stage moved).
- `liquid_parity_tick`: 177 (204 before), first `golden_tick_5, substep 0 of the tick: cell_start[41]: twin 5, gpu 6`.
- `liquid_gpu_driver`: 4 (as before), first `the live count's law, 1 call(s): particles[48]: twin 222035, gpu 190781`.
- `liquid_parity_readback`: 37 (59), first `golden_tick_5 after 1 substep(s), the state after the readback: cell_start[41]: twin 5, gpu 6`; its `vel_x` lines are gone.
- `liquid_parity_apply`: 36 (as before), first `case merge_cascade, liq_merge_split: live: twin 58, gpu 57` (Task 17).
- `liquid_parity_boundary`: 391 (441), first `golden, tick 7, the readback: slot_count[608]: twin 8, gpu 6`.
- `liquid_lost_read`: 27 (as before), first `an upload behind the loss: the tick's readback: equal; the state after it: cell_start[41]: twin 5, gpu 6`.
- `liquid_scenarios_gpu`: 35 clauses (34), first `fill: UNMET, the rest: ... expected [140, 41424], got [0, 0]` (was `[33, 5811]`: the fill now rests on the device; pins Task 20's).
- PASS: `rb_obstacle_mask_blocks_liquid`, `liquid_gpu_smoke`, `liquid_table_refused`.
- No printed line of a failing test names `p`, `p_next`, `u`, `v` or `vel_x` as a difference on either driver; the arrays named are `cell_start`, `particles` (stage 14b), `slot_count`, `live` (Task 17).

## Step 4's expectations, one by one

- `liquid_parity_stages` FAIL for one reason: met (tally above; only the driver lines and the whole-substep forms remain; "not met" `[]`; nothing logged).
- The six others FAIL by stage 14b and the size rule alone: met as far as the printed lines show (their first arrays are those of Tasks 17 to 20, the counts fell or held). The runner prints at most eight of a test's differences, so "by nothing else" is read from the printed lines and the stage parity's full tally, not from every one of the 177 or 391.
- `liquid_scenarios_gpu` FAIL until Task 20: met. The three PASS: met.

## Godot commands (start and end from `date`)

1. `godot --headless --import --path .` 00:31:50 to 00:31:52.
2. Tally probe (full) through the wrapper, headless `-d`, 00:31:57 to 00:32:09.
3. Tally probe red, 00:32:30 to 00:32:43.
4. Pressing sides probe, 00:32:55 to 00:33:06.
5. Tally probe (restored), 00:33:20 to 00:33:32.
6. Premise probe, 00:33:42 to 00:33:43.
7. Unit red, 00:33:50 to 00:38:40.
8. Windowed Vulkan red, 00:39:07 to 00:43:37.
9. Import 00:45:05 to 00:45:07.
10. Unit 00:45:13 to 00:50:38; integration headless 00:50:38 to 00:50:39.
11. Import (about 2 s) then windowed Vulkan 00:51:27 to 00:55:01.
12. Windowed Metal 00:58:14 to 01:01:49.
13. Import 01:02:34 to 01:02:35; unit 01:02:35 to 01:06:33; integration headless 01:06:33 to 01:06:35.
14. Integration headless 01:08:02 to 01:08:03.

The largest number of Godot processes of mine alive at once: 1 (one run at a time; one window at a time). The probe lock was absent before every run. No new crash report in `~/Library/Logs/DiagnosticReports/` (newest 2026-12-16; the directory's count fell from 10 to 9 during the session, a rotation by the system, nothing of mine). No wait loop of mine is running.

## Self-review findings

- Interfaces read statement by statement (above): all met; the order-free paragraph restated; no comment in the changed files states "an AIR side stands at p = 0" or the mean on every face as in force.
- R165 at every store: part 2's `over` and the copy's `before` are each an operand of one comparison, the atomic stands before the store to their word, and nothing formed from them is used after it; the copy's `last` is stored to another buffer's word. The two new atomics stand between no read of their word and a use of it. The record's rows say so.
- "not met" `[]` in both windowed logs and the red one.
- The rows of `STAGES_REREAD.md` for the two files replaced with the committed text's line numbers (the gradient's checked again after its header re-wrap moved them by one).
- Staged by path; `project.godot` left out.
- Not done: no state was laid for the new names (every one was met already); the brief's stale-word line numbers were the plan base's and those sentences were already true.

## Concerns

- "A FLUID cell with a pressing AIR cell under it" is met by one instance only, in `edge_16`'s right column (FLUID (15, 12) over the pressing (15, 13)), which comes from the edge's drawn particles, not a cell laid for it. It is deterministic, but a later change to those draws or to stage 2's quiet test could silently move it; "not met" would then name it. A cell laid for it could be added in a later task if the controller wants one.
- Clause 8's two typed states have their own constants (`FLAG_COUNTS`, `FLAG_WORDS`, `FLAG_FIELDS`) and function, not rows of `COUNT_STATES`: they hold no particles and cannot go through stages 1 to 7, and they run the solve once from the laid state, as the twin tests do. The step names in the tally are "the solve at n sweeps, once".
- "By nothing else" for the six other failing tests rests on their printed lines (at most eight differences each) and their first arrays, as in Task 16b's record; their full difference lists were not tallied by step.
- `test_liquid_pressure.gd` still holds Task 14's "As built ..." sentences, which describe the twin before amendment 1 (the red of that task). They are the suite's convention for a test's failing-first state and were left as they are.

Processes stopped: none.
