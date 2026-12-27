# The controller's gate on the settling plan's Task 22, the last before the plan's final review (2026-12-27)

Task 22 (the coverage audit) changed no file under `src/`: its commits are `e12d9f4` (the task: `tests/COVERAGE.md`'s Part C, one unit test added, records moved), `ba83b84` (the review's fix round 1: rows corrected, the alternation scan's second run, eleven comment lines in the windowed fixture `tests/integration/liquids/liquid_particle_states.gd`) and `40f0710` (one clause of one row). This gate is the controller's own, run in scratch copies of the tree made with `git archive` (never the checkout), and it is the gate the final review's brief cites for the windowed runner on both drivers.

Every run under `-d` went through `tests/godot_safe.sh` with stdin from `/dev/null` and a time limit (`GODOT_SAFE_TIMEOUT`), one Godot process of the gate at a time, one window at a time. Times are PST, read from `date`. No new crash report in `~/Library/Logs/DiagnosticReports/` (the two there are of 2026-12-25). Load averages 18 to 24 during the first gate, about 9 during the second (other projects' runs on the machine).

## The gate on `e12d9f4` (12:53 to 13:19), windows included

| run | result |
| --- | --- |
| import (`godot --headless --import --path .`, 900 s limit) | status 0, no `ERROR` line |
| unit suite (wrapper, `-d`, 1800 s) | `Total: 1062  Passed: 1062  Failed: 0`, no `[FAIL]`, no `WARNING`, "godot_safe: no script error (Godot's exit status 0)." |
| integration runner, headless (wrapper, `-d`) | `Total: 11  Passed: 1  Failed: 0  Skipped: 10`, no script error |
| integration runner, windowed, Vulkan (`--rendering-driver vulkan`; wrapper, `-d`, 3000 s) | driver line "Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max"; `Total: 11  Passed: 11  Failed: 0  Skipped: 0`, no `[FAIL]`, no `WARNING`, no script error; log `gate_windowed_vulkan_task22_controller.log` |
| integration runner, windowed, Metal (no driver flag; wrapper, `-d`, 3000 s) | driver line "Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)"; `Total: 11  Passed: 11  Failed: 0  Skipped: 0`, no `[FAIL]`, one `WARNING` ("Never signaled fence.", the known one), no script error; log `gate_windowed_metal_task22_controller.log` |

Each windowed log holds 322 `ERROR` lines, the shader compiler's and the lost-read test's expected ones. Compared by kind with the record's `windowed_vulkan_taskF9_fix1.log` and `windowed_metal_taskF9_fix1.log` (numbers masked): 254 kinds a driver, none differing.

The stage parity's line reads the same as on the record (Vulkan log line 732): "clause 12 compared 227 settle cases (227 states and scenes, of them 214 of the fixture, on 25 solvers; 2043 runs, 1135 over stale slots, 908 phases over stale order words".

## The gate on `ba83b84` (14:19 to 14:24), headless

| run | result |
| --- | --- |
| import | status 0, no `ERROR` line |
| unit suite (wrapper, `-d`, 1800 s) | `Total: 1062  Passed: 1062  Failed: 0`, no `[FAIL]`, no `WARNING`, no script error |
| integration runner, headless (wrapper, `-d`) | `Total: 11  Passed: 1  Failed: 0  Skipped: 10`, no script error |

No window was opened for `ba83b84`: of the files the windowed runner reads, the round changed `liquid_particle_states.gd` alone, by eleven added `##` comment lines and no other line (`git diff e12d9f4 ba83b84 -- tests/integration/liquids/liquid_particle_states.gd`), so the windowed result on `e12d9f4` stands for it. `40f0710` changes one clause of `tests/COVERAGE.md` and no code.

The headless logs of both gates are not kept here (the unit suite's is 685 KB and reads as every earlier one); the two windowed logs are.
