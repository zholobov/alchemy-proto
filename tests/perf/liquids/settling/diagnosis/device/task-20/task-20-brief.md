### Task 20 (normal): The device's substep takes the stage; the windowed pins; the stall probe

**Files:**
- Modify: `src/liquids/liquid_dispatch_plan.gd` (`SUBSTEP_STAGES`), `liquid_gpu_solver.gd`
- Test: `tests/unit/test_liquid_dispatch_plan.gd`; `tests/integration/liquids/test_liquid_parity_tick.gd`, `test_liquid_parity_boundary.gd`, `test_liquid_gpu_driver.gd`, `test_liquid_scenarios_gpu.gd`; `tests/perf/liquids/REPORT.md`

**Interfaces:**
- `SUBSTEP_STAGES` names `liq_settle` between `liq_advect` and `liq_surface`; a substep is 89 dispatches, 90 with the spigot's (65 and 66 with the stage's 24). The within-tick skip covers them as every stage. The bridge, the readback, the hash's fold and the save's fields are unchanged in form (spec 9.2, 9.3): the particle buffer is taken whole, word 14 with it.

- [ ] **Step 1: Write the failing tests:** headless, `plan_dispatches_and_groups` re-derived (89 and 90, the stage's rows in their place); windowed, the tick parity over the stage (the substep stage by stage, the tick substep by substep, the call patterns, the scenes at rest as fixed points with the flag clear, a waiting passage keeping the device awake and a finished one letting it sleep), a save and a load on the device in the middle of a passage (a credit not 0 at the save; the continued run's hash equals the uninterrupted one's), and the boundary's parity over 20 ticks of the golden scene.
- [ ] **Step 2: Run: FAIL.** - [ ] **Step 3: Wire.**
- [ ] **Step 4: The windowed pins (spec 10.5, H8).** `GOLDEN_96_*` and every figure of `test_liquid_scenarios_gpu.gd` are re-taken from the device by replay, twice and on both drivers. The judges of `fill`, `fill_10`, `laid_scaled` and `poured` read `LiquidScenarios96.rest_clauses`: every clause is met, no clause is labelled UNMET, and `stale_unmet` and its calls go with the labels. The four scenes' hashes on the device equal those of the twin's `game` run of Task 14's record: a difference is a parity fault at the game's size and is found before any pin. A scene left unmet is a lost gate.
- [ ] **Step 5: Run both gates; then the whole windowed runner on Vulkan, then Metal: every test passes on both.** The window between the twin and the device is closed.
- [ ] **Step 6: The device stall probe (risk 12)**, by hand, on Metal and on Vulkan (`godot --path . --script tests/perf/liquids/device_stall/stall_probe.gd`, then with `--rendering-driver vulkan`), under the lock: its parts as recorded, now with the stage in the tick; the lines into `tests/perf/liquids/REPORT.md`'s section "A device that fails a wait", beside Task 14's count of the most valuations in a pair in a phase.
- [ ] **Step 7: Commit** `feat(liquids): the device's substep settles: tick parity on both drivers, the 96x72 scenes met and re-pinned`

## Phase D: the documents and the audit

