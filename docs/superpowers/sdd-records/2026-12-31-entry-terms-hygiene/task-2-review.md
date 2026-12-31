# Task 2: the reviewer's report (Opus, high effort), verbatim

Received 2026-12-31, about 02:49. Saved by the controller from the session's transcript.

### Spec Compliance
- ✅ Spec compliant. I checked every Step 5 to 8 expectation against its log. Every run of record is on the committed test file: the sha256 `883166…0a43` at the head of each log matches `git show HEAD:tests/unit/test_liquid_bridge_rest.gd`, and `static-guards.log`'s `933ccb…324d` matches HEAD's `test_static_guards.gd`. `git diff 0dd640cb..HEAD -- src project.godot '*.tres'` is empty. There are two commits, staged by path, with the brief's messages and both attribution lines.
  - **Step 4 (`rest-suite.log`):** `Total: 44  Passed: 44  Failed: 0`, 0 WARNING lines, and the last line is `godot_safe: no script error (Godot's exit status 0).`
  - **Step 7 (`whole-suite.log`):** `Total: 1157  Passed: 1157  Failed: 0` (line 1166), 0 WARNING lines, wrapper says no script error (line 1169). The new test is `[PASS]` at line 498.
  - **Step 8 (`static-guards.log`):** 16/16, 0 WARNING lines, no script error.
  - **The six valid changes:** each log has 0 SCRIPT ERROR lines and ends `no script error (Godot's exit status 1)`. In each, the new test's `[FAIL]` line names `was by build 0:` and exactly that side's first and second cell:
    - overflow-left: (1,2) and (3,5)
    - overflow-right: (5,5) and (3,2)
    - overflow-above: (2,1) and (4,4)
    - overflow-below: (4,6) and (2,3)
    - escaped-left: (5,2) and (7,5), plus "2 other cell(s)"
    - escaped-above: (8,4) and (6,1), plus "2 other cell(s)"
  - **`escaped-right`:** the wrapper says `RUN INVALID: 52 script error line(s)`. There are 26 `SCRIPT ERROR` lines and every one is `LiquidBridge.build: the escaped list is not cell-ascending` at `liquid_bridge.gd:950`. Six backtraces go through `_test_direct_entries_beside_an_entered_cell_three_ways` (18 go through the crowd test, 2 through trapped_gas). The report, the test comment (`test_liquid_bridge_rest.gd:1838-1841`), the guard comment and both documents all call this the closing assertion and an invalid run, never "the test fails". That satisfies the Review Focus line.
  - **The seven controls:** each has `0 step(s) differing`, "named cells parted: none", and no script error. Each fails on its own figures: `[6, 8, 0, …]` for the overflow controls and `[6, 8, 2, 49414144/…]` for the escaped ones, as the report says.
  - **Step 6 (`variant-swapped.log`):** 43/1 and the new test is the only failure. It still reads `[7, 7, 2, …]` with 0 steps differing. The held check names (1, 2) holding 1 portion and (6, 1) holding 0 going into builds 0, 1 and 2.
  - **Scratch tree:** every mutation, control and variant log carries `tree restored: equal to the checkout`.
- **Concern 1 (the `WordsBehindBuild` inner class):** I accept it. It is not a defect.
  - It changes only how a parting is named. The three-way comparison (`_differ` behind every tick through `run_alike`) is untouched.
  - I checked `src/cells/cell_tick.gd:123` and `:231-267`. The default heat pass is a bare `HeatPass.new()` that `_init` never configures. `run_tick` clears messages, then runs the build, the inputs (none here) and `sleep.begin_tick()`, and only then `heat.run(...)`. So the copy taken before `super` is exactly the world as the build left it.
  - `_beside_entries` sets `t.heat` before `dress` (line 1703), so all three runs share the class. `counts == [3, 0, 0]` ensures heat ran in every tick, so `words` is never stale.
  - `variant-after-tick.log` shows the model's form would name 8 named cells and 39 others, which would defeat the brief's "names the cells that part by side and entry". The change serves the brief's own requirement.
  - An inner class has a precedent (`tests/unit/test_liquid_scenarios.gd:263`, `CountingTwin`). It is the file's only class besides the suite.
- **Concern 2 (scratch logs cited):** this is a gap for the controller to close, listed under Minor below.
- ⚠️ Cannot verify from the diff and logs:
  - The claim that the gas pass is what moves the quantum of air. `draft3-diag-overflow-left.log` line 81 shows air amounts differing by 1 in far cells behind the tick (574219 vs 574220), but no run isolates which pass did it.
  - The cell-by-cell explanation of the controls' `[6, 8]` in the new COVERAGE row (line 1230). The counts agree with it, but no log shows which cell took which entry.

### Strengths
- The scene is laid exactly as Step 2 asks, which I checked coordinate by coordinate:
  - Overflow cells at (2,2) and (4,5), escaped cells at (6,2) and (8,5). Their pairwise Manhattan distances are all 4 or more, so none are adjacent or share a neighbour, and all their neighbours are open.
  - The 14 named cells are distinct, and the first/second pattern per side matches the brief.
  - The overflow and escaped entries are laid as the crowd lays them (`test_liquid_bridge_rest.gd:660-661`, `694-697`).
- The test asserts more than the brief required, and every figure is computed from the scene's lists (line 1872):
  - The fifth-substance line is said for both overflow cells, which shows both overflow entries were entered.
  - The world's air rises by two escaped entries per build, which shows both escaped entries were entered.
- A scene that lost its entries would fail. This is visible in `mutation-escaped-right.log`, where the air stays at 47·ONE.
- `_behind_build` reads the same six arrays in the same layout as `_slot_words` (line 3375).

### Issues
#### Critical (Must Fix)
None.

#### Important (Should Fix)
None.

#### Minor (Nice to Have)
1. **Controller's logs cited at paths that don't exist in the repo yet.** At `tests/unit/test_static_guards.gd:2198` and `:2202`, `tests/COVERAGE.md:1228`, and `docs/superpowers/specs/2026-12-28-pass-speed-design.md:300`, the documents cite "the controller's `logs/shift/…`" and "`logs/test_liquid_bridge_rest-<change>.log` of that plan". Those files exist only in the scratchpad (`terms/logs/` and `terms/logs/shift/`). I checked that they hold what is claimed:
   - `rest-escaped-below.log`: INVALID, 82 lines, 41 closing-assertion errors.
   - The four escaped shifts: closing assertion.
   - The four overflow shifts: INVALID, 4 lines each, `SET_ENERGY on a cell without a live particle`.

   This plan's record keeps the controller's logs under `logs/controller/` (that folder already exists there). Archived by that pattern, the citations would point nowhere. The controller should archive the files at exactly the cited relative paths (`logs/shift/`, `logs/test_liquid_bridge_rest-*.log`) before the scratchpad is cleared, or reword the citations to `logs/controller/…`.
2. **Duplicated helpers.** At `tests/unit/test_liquid_bridge_rest.gd:1706-1771`, `_entered_label`, `_entered_parted` and `_entered_held` repeat `_beside_label`, `_beside_parted` and `_beside_held` (lines 1477-1522) line for line, differing only in the constant lists. That cuts against "Keep scripts small and focused" in a file of about 3750 lines. Helpers taking `(sides, first, second, width)` would serve both tests. The report chose copies to leave the model untouched, which is defensible.
3. **Mechanism stated without a run that shows it.** `tests/unit/test_liquid_bridge_rest.gd:1825-1826` and the COVERAGE row at line 1230 attribute the far-off differences to "the gas pass". The cited `variant-after-tick.log` shows only that 8 named cells and 39 others part behind the tick. Either cite the diag draft or say "a later pass of the tick".
4. **Overflow mutations also fail on a figure the condition doesn't govern.** In the four overflow mutations the fast run's third figure reads 0, not 2 (`mutation-overflow-left.log:69`: `got [[7, 7, 0, …]`), so the test also fails on that figure regardless of the condition (the controls read 0 too). The documents rightly rest the claim on the parting, not on the failure alone, so nothing is wrong. A reader may still not see why the parting, not the FAIL, is the evidence. The report's "fast run's own counts stay [7, 7]" is accurate only for the first two figures.
5. **Inconsistent wording of the changed law's condition.** The design (line 300) says "that cell's merge names a key". The guard and COVERAGE say "first merge slot names a key", which is what the spec tests (`slot_substance[cell * MERGE_SLOTS] != 0`). They are equivalent while slots fill in order, but one wording throughout would read better.

### Assessment
**Task quality:** Approved
**Reasoning:** Every Step 4 to 8 expectation holds in its log, on the committed file. Each of the six valid changes fails the new test by exactly that side's two cells, every control stands alike, and `escaped-right` is written down correctly as an invalid run, never as a test failure. The `WordsBehindBuild` change is sound and needed to name parted cells by side; what remains is archiving the controller's cited logs and some polish.

No Godot run was made, and none is needed for this gate. Nothing was refused by a hook or the permission system.
