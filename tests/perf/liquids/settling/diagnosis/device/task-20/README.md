# Task 20's records (the settling plan, Phase C; 2026-12-23)

Task 20 wired the settle stage into the device's substep: `LiquidDispatchPlan.SUBSTEP_STAGES` names `liq_settle` between `liq_advect` and `liq_surface`. A substep is 89 dispatches (90 with the spigot), and a tick's call of twelve is one submission of 1 + 12 * 89 = 1069 dispatches. With that the window between the twin and the device is closed: every windowed parity test passes on Vulkan and on Metal, and the 96x72 scenes were re-pinned from the twin. Commits `4928deb` (on base `61bc8c0`) and `6281bd1` (the review's fix round).

| file | what it is |
| --- | --- |
| `task-20-brief.md` | the plan's text of the task |
| `task-20-context.md` | the task as it was run: the controller's order of work, the rule for pins, the riders, the stop conditions |
| `review-20-rulings.md` | the eight rulings given while the task ran (R311 to R318), whole; R319 to R322 are below |
| `task-20-report.md` | the implementer's report in six parts: it handed back four times for a ruling (parts 1 to 4), finished (part 5), then did the review's fix round (part 6) |
| `review-20-report.md` | the one review, thirteen named risks: one Important, nine Minors |
| `review-20-fix1-report.md` | the re-check of the fix round: every finding addressed, two new Minors parked |
| `cost-probe/` | a count made at the pause (R323): where the settle stage's steps go, by function and by pair, with its report, runners and logs |
| `scratch/` | the task's scratch runners as text (the submissions' timing, the crowd, the profile of poured, the bubble's edits, the first form of the twin's judging); records, not part of the project |

The run logs and the record are beside the baseline: `tests/perf/liquids/settling/logs/device/task20.md` (six parts) and the logs named `*task20*` there; the twin's `game` set is in `tests/perf/liquids/settling/logs/task20/`. `tests/perf/liquids/REPORT.md` has the two dated subsections (the twelve scenes under the settle stage; the stall probe on Godot 4.8).

## What the runs showed

- Unit suite 1 049 of 1 049, no script error, no warning. Integration headless: 11 run, 1 passed, 0 failed, 10 skipped.
- Windowed, 11 of 11 on each driver, on the final tree (`gate_windowed_vulkan_fix1_task20.log`, driver line "Vulkan 1.2.357"; `gate_windowed_metal_fix1_task20.log`, driver line "Metal 4.0"). Metal gave no wait up.
- Every count of differences that Task 17's last run still showed (the stages, the tick, the driver, the readback, the apply, the boundary, the lost read) is 0.
- The twin, judged by the scenario test's own judges in one valid headless run of all twelve scenes (`tests/perf/liquids/scenarios_96_twin.gd`, log `scenes_twin_committed_task20.log`): each hash equals its pin, and no clause fails but the one the twin cannot give (the device's slow-road count).
- The four rest scenes (`fill`, `fill_10`, `laid_scaled`, `poured`) meet every clause of `LiquidScenarios96.rest_clauses` on the twin and on both drivers. No clause is labelled UNMET.
- No Godot crash report was added (2 before, 2 after every run).

## What the task measured about the stage's cost (for the owner's pause)

- **A tick's call on the twelve 96x72 scenes** (`submissions_{vulkan,metal}_task20.log`): `poured` (427 live particles, water falling through mercury) has a mean of 244 ms and a longest call of 1 085.6 to 1 091.4 ms; 22 of its ticks pass 500 ms. The other eleven scenes stay at or under 107.2 ms.
- **The profile of poured's heavy tick** (`profile_poured_vulkan_task20.log`, the hash point of tick 57, 478 live, load about 3): the four settle phases take 46.8, 36.8, 29.0 and 0.9 ms on the device, and the rest of the substep 3.8 ms. The twin in GDScript does the same four phases in 27.3, 28.2, 24.3 and 5.3 ms. The largest pair there has 32 particles and no pair is at the pass cap.
- **A crowd in one over-full cell** (`crowd_scale_vulkan_task20.log`): one pair of 1 200 slivers takes the twin 511 ms and the device 399 815 ms for one dispatch, with equal results.
- **The stall probe on Godot 4.8** (`stall_probe_{vulkan,metal}_task20.log`): Metal gives a wait up after 2 002 to 2 003 ms (1 002 ms on 4.6.2); Vulkan gives none up. poured's longest call is under that by less than a factor of two.

## The count made at the pause (R323, 2026-12-23): where the stage's steps go

A counting copy of `LiquidSettlePack`, proven equal word for word to the pack and to the twin on every state counted, run headless. One step is one iteration of a loop over a pair's members or over the paced keys. The report is `cost-probe/task-20-cost-probe.md`.

- **poured at tick 57:** the four phases take 154 535, 147 518, 131 317 and 8 772 steps. `slopes` holds 52 to 63 % of the steps of phases 0 to 2 and `next_class` 16 to 21 %.
- **Repeated work:** 75 to 80 % of the steps of phases 0 to 2 are a keyed walk repeating, inside one pass, a walk already made for the same key in that pass. No such repeat gave a different result (0 in every state counted): nothing a valuation reads changes before the pass applies its best candidate. In phase 0, `slopes` repeats 81 470 of its 83 072 steps.
- **The heaviest pair** has 22 to 33 % of a phase's steps (27 members, 5 passes and 588 valuations in phase 0). Its steps against the device's measured time for the phase give roughly 0.9 to 1.0 µs a step (rough: a whole dispatch's time over one invocation's steps).
- **fill at its heaviest tick (52):** the same pattern; `slopes` holds 66 to 78 % of the steps and the repeats within a pass 60 to 75 %.
- **A crowd in one over-full cell** (the crowd fixture scaled to the 1 200 run's fill; n = 64, 128, 256): the steps grow about as n squared a pass, with the passes at the cap of 32 from 128 on, and 84 to 90 % of the steps are repeats within a pass.
- **Not measured:** the twin's own inner steps; a device time under any other form; how the shader compiler treats the repeated reads.

## What was not as the brief had it

- **The pins come from the twin, not from device replays.** The brief has every figure re-taken from the device by replay, twice on both drivers. The context changed that for every figure the twin can give: taken from the twin headless, and the device held to it. All 41 re-taken figures were of that kind.
- **Three scenes run longer** (R312, R316): `laid` 70 ticks, `laid_scaled` 130 and `poured` 160.
- **Two derived clauses were restated for the law in force** (R317, R318). The bubble's energy edits each carry their cell's liquid energy share (derived); their count by tick and their distance from ambient (-6 to +7 quanta) are pins by replay. The ledge's count in the cell above at tick 13 is a pin.
- **The readback cost's crowd line** times readbacks behind a waited upload, not behind two substeps (R314): the settle stage cannot carry that 4 096-sliver fixture through a substep in the runner's time.
- **The 500 ms mark of the order of work was lifted twice** (R311, R313), once for an arithmetic edge state and once for `poured`, so that the pins and gates could go on; the cost itself is the owner's decision at the pause.

## The review and its fix round (R319 to R322)

- **The controller's own finding (R320).** The log first filed as the Vulkan gate had run on Metal. The controller ran the Vulkan gate on `4928deb` itself (`gate_windowed_vulkan_task20_controller.log`, 11 of 11); the mislabelled log is renamed `gate_windowed_metal_unflagged_task20.log`.
- **The review's Important (R319).** The twin's judging behind ten scenes' pins had come from a run the wrapper called invalid. The fix round committed the runner and took one valid run of all twelve scenes; every pin equalled it.
- **The nine Minors (R321)** rode with the round: two sentences of `REPORT.md`, the second pressing-AIR instance held at a count of 2 (seen to fail at 1), five re-wrapped docstrings, the ledge's and the burst's wording, one pin derived in place of named, a shared tracer helper, and the passage clause as one equality.
- **Parked for the final review (R322):** one over-width comment line, the runner's filter by phrase, the remaining underscore calls across classes, and the items of R315 and R318 (no key guard on the device and no refusal of an out-of-table solute id at upload; no closed bound for a particle's energy drift under the stage's shares).
