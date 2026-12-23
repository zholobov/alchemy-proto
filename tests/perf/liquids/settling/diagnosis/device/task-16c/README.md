# Task 16c's records (the settling plan, Phase C; 2026-12-23)

Task 16c ported to the device the pressure's laws: an AIR side at the pressing cell's `p_air` (S22), the lower cell's weight on a vertical face (S24), and the changed flag taken over the whole solve (remedy A), in stage 8 (`liq_jacobi.glsl`) and stage 9 (`liq_gradient.glsl`), with the rows of `LiquidDispatchPlan.jacobi_rows`. Commit `3b54d38` on base `e1f168c`.

| file | what it is |
| --- | --- |
| `task-16c-brief.md` | the task's text (the section "Task 16c" of `docs/superpowers/plans/2026-12-22-liquid-settling-phase-c-tasks.md`, with the sections behind it) |
| `task-16c-context.md` | what the text could not know: the tree as Tasks 16 and 16b left it, the windowed state at the base, the two fixes that rode along, the re-read rule's record |
| `task-16c-report.md` | the implementer's report: what changed file by file, the red and green runs, the windowed outcome on Vulkan and Metal, every command that ran Godot |
| `review-16c-report.md` | the one review (spec compliance ✅, quality Approved; no Critical, no Important, five Minor) with its sixteen named checks and the flag worked by hand for every count of sweeps |

Beside this folder, `../stages-reread-round-report.md` is the report of the text round that read `tests/perf/exact_arith/STAGES_REREAD.md` again for the stages of Tasks 16 and 16b (commit `e1f168c`).

The run logs and the windowed table are beside the baseline, not here: `tests/perf/liquids/settling/logs/device/task16c.md` and the fourteen logs named `*task16c*` in that folder.

The outcome in one line: both drivers 11 run, 3 passed, 8 failed; the stage parity 2 differences where Task 16b left 35, both whole-substep forms, and its five driver lines; every device stage equals the twin's in sequence. What remains is the boundary walk's size rule (Task 17) and the settle stage (Tasks 18 to 20).

The Minors (the controller's ruling R300): three ride with Task 20 (a docstring of `liquid_edge_states.gd`, the docstring of `plan_jacobi_rows`, a cell laid by hand for "a FLUID cell with a pressing AIR cell under it"); the fourth is a sentence of `task16c.md` that stated an inference as shown, which now carries a dated correction.
