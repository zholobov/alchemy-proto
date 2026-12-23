# Task 16b's records (the settling plan, Phase C; 2026-12-22 to 2026-12-23)

Task 16b ported to the device the laws of the cell sums and the density: stage 1's three new clears, stage 3's condensed sums and resting amount (S21), the ranking on the condensed sums (S19), stage 3b's slab bank (S25) and stage 3c's slabs' thrust with the pressing cell's pressure `p_air` (S22's forming side). Commit `4becf8c` on base `e3671ca`.

| file | what it is |
| --- | --- |
| `task-16b-brief.md` | the task's text (the section "Task 16b" of `docs/superpowers/plans/2026-12-22-liquid-settling-phase-c-tasks.md`) |
| `task-16b-context.md` | what the text could not know: the tree as Task 16 left it, the windowed state at the base, the red runs' order, the comments that rode along |
| `task-16b-report.md` | the implementer's report: what changed file by file, the red and green runs, the windowed outcome on Vulkan and Metal, every command that ran Godot |
| `review-16b-report.md` | the one review (spec compliance ✅, quality Approved; no Critical, no Important, two Minor) with its eighteen named checks, its own arithmetic for two hand derivations and the list of changed functions for the re-read rule's record |

The run logs and the windowed table are beside the baseline, not here: `tests/perf/liquids/settling/logs/device/task16b.md`, `unit_task16b.log`, `unit_task16b_red.log`, `integration_task16b.log`, `seen_task16b_red.log`, `seen_task16b_laid.log`, `windowed_vulkan_task16b.log`, `windowed_metal_task16b.log`, `windowed_vulkan_task16b_red.log`.

The outcome in one line: both drivers 11 run, 3 passed, 8 failed; the stage parity 35 differences where Task 16 left 81, none in stages 1 to 3c; what remains is Task 16c's (the pressure: `liq_jacobi`, `liq_gradient`, the solve's counts) and the settle stage's (Tasks 18 to 20). Neither driver refused a stage of 22, 27 or 29 storage buffers.

The two Minors were not fixed in this task (the controller's ruling R297): a tally of the stage parity that does not hold the gas's id the lower one, and one over-long docstring line, both ride with Task 16c.
