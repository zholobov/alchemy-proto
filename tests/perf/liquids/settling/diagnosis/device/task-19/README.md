# Task 19's records (the settling plan, Phase C; 2026-12-23)

Task 19 gave the device the settle stage: `src/shaders/liquids/liq_settle.glsl` (70 functions) is `LiquidSettlePack` (Task 18) transcribed function for function, with its constants in `liquid_settle.glslinc` and the three two-word routines (`less64`, `sub64`, `mul64_32`) in `liquid_math.glslinc`. The stage runs standalone (`run_stage("liq_settle_<phase>")` and `run_stage("liq_settle")`); the substep does not name it until Task 20. Commit `2c45d28` on base `bf2d84b`.

| file | what it is |
| --- | --- |
| `task-19-brief.md` | the plan's text of the task |
| `task-19-context.md` | the task as it was run: the controller's pre-flight and its six calls |
| `task-19-report.md` | the implementer's report: every difference of the stage from the pack, the loop bounds, the runs on both drivers, the timings |
| `review-19-report.md` | the one review, fourteen named risks: spec compliant, approved, five Minors |

The run logs and the record are beside the baseline: `tests/perf/liquids/settling/logs/device/task19.md` (with the controller's dated notes at its end) and the logs named `*task19*` there.

## What the runs showed

- Unit suite 1 049 of 1 049; integration headless 11 run, 1 passed, 0 failed, 10 skipped.
- Windowed on Vulkan and on Metal: 11 run, 4 passed, 7 failed, the same tests as before the task, and each failing test's count of differences is the same figure as in Task 17's last run on both drivers.
- The new clause 12 of `liquid_parity_stages`: 1 020 cases (204 states and scenes, each of the four phases alone and the whole stage) and as many over stale slots, 0 differences on both drivers, every name of `MUST_MEET` met, `exchange_tries_tie` among the states. The red run failed all five stage names; a mutant stage (the exchange shares dropped) gave 124 differences.
- The exactness probe: 34 663 of 34 663 rows equal on Metal and on Vulkan, the three new routines among them.
- No cap; every shader loop carries a bound that cannot end it early (the review read each).

## What was not as the brief had it

- The stage was written whole, not a phase to equal before the next; the first device run was equal in every phase.
- `same_key` moved from `liq_merge_split.glsl` into a section of `liquid_readback.glslinc`, so two stages read one text (ruling R309); the apply's parity still passes on both drivers.
- The include holds the constants the pack reads, not the brief's span of `LiquidConstants`.

## Left for Task 20 and the pause after it (ruling R310)

- The stage's cost. The slowest thing measured is one submission of 24 dispatches at 635 ms, on a state of 2 049 particles with 2 048 in one cell (an edge of the arithmetic). No single dispatch was timed, and what one wait of the driver covers was not shown. Task 20's first step takes both figures before it wires the stage into the substep, and stops if either is at or over half the wait. No bound is added on any outcome.
- One clause for the stage's header (the functions stand callee first).
