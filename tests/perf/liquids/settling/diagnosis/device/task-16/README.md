# Task 16's records (the settling plan, Phase C; 2026-12-22)

Task 16 ported to the device the laws of stage 7 (the outflow alone), stage 13 (S20: no FLIP term in a field at rest), stage 13b (gas alone) and the support's fit test that stages 13, 13b and 14 read. Commit `71c518d` on base `0e537d8`.

| file | what it is |
| --- | --- |
| `task-16-brief.md` | the plan's text of the task (2026-11-23) |
| `task-16-context.md` | the controller's restatement of the task as it was run (the same text as "Task 16 as it is run" in `docs/superpowers/plans/2026-12-22-liquid-settling-phase-c-tasks.md`) |
| `task-16-report.md` | the implementer's report: what changed file by file, the red and green runs, the windowed outcome on Vulkan and Metal, every command that ran Godot |
| `review-16-report.md` | the one review (spec compliance ✅, quality Approved; no Critical, no Important, four Minor) with its fifteen named checks and its own arithmetic for the hand derivations |

The run logs and the windowed table are beside the baseline, not here: `tests/perf/liquids/settling/logs/device/task16.md`, `unit_task16.log`, `unit_task16_red.log`, `integration_task16.log`, `particle_states_task16_red.log`, `windowed_vulkan_task16.log`, `windowed_metal_task16.log`, `windowed_vulkan_task16_red.log`.

The outcome in one line: both drivers 11 run, 3 passed, 8 failed; the stage parity 81 differences where the red run had 101, none in stage 7, 13, 13b or 14; what remains is Task 16b's (the cell sums and the density), Task 16c's (the pressure) and the settle stage's (Tasks 18 to 20). `liquid_scenarios_gpu` fails from this commit until Task 20 re-takes its pins.

The four Minors were not fixed in this task (the controller's ruling R292): two stale comments of `liquid_parity_scenes.gd` ride with Task 16b; a short comment line of `liquid_grid.glslinc` waits for the include's next change; the fit test's unasserted range and two unnamed branches of `LiqBuoyancy` go to the final review and Task 22's audit.
