# The final whole-branch review (Fable, high effort), verbatim

Range `0a534e6c..fd3cc619`. Received 2026-12-31, about 03:02. Saved by the controller from the session's transcript.

## Final review: `feature/entry-terms-hygiene`, `0a534e6c..fd3cc619`

Read-only review. I ran no Godot and changed nothing in the checkout; nothing was refused by the hook or the permission system. I unpacked five logs of the hygiene plan's archive into `/private/tmp/claude-501/s/920716249564/scratchpad/final-review/` to check an older claim.

### Strengths

- **Global Constraints hold.**
  - `git diff 0a534e6c..fd3cc619 -- src project.godot CLAUDE.md '*.tres'` is empty; seven files changed, all under `tests/` and `docs/`.
  - The only `@warning_ignore` in the diff is the plan quoting the rule.
  - All five commits carry both attribution lines.
  - No pronoun for the owner in the added document lines.
  - `test_static_guards.gd` changed in `##` lines only; the two test files gained lines and lost none.
- **Logs of record match what the reports say.**
  - `logs/task-2/whole-suite.log`: `Total: 1157  Passed: 1157  Failed: 0`, 0 WARNING, 0 SCRIPT ERROR, "no script error".
  - `logs/task-1/whole-suite.log`: 1156, the same.
  - The test file's sha256 at head (`883166…0a43`) is the one at the head of the task-2 runs.
  - No Godot crash report newer than 2026-12-28 in DiagnosticReports.
- **`checked` is right for every return.** Null, a non-Dictionary, a Dictionary missing a key, and the String `"SKIP: no device"` each become a `FAIL` whose msg begins with fixed text.
  - After `checked`, the loop only reads `str(r["msg"])`, the truthiness of `r["pass"]`, and formats `r["name"]` and `r["msg"]` with `%s`. None of these can raise on a result holding the three keys, whatever the value types.
  - A real script error in `run_test`, at its head and behind an `await`, is shown by the controller's two logs: each has the `[FAIL] … run_test() returned {  }` line, `Total: 12  Passed: 0  Failed: 1  Skipped: 11`, and the wrapper's `RUN INVALID`.
- **Review Focus items 1 to 3 are each held by a logged mutation.**
  - `mutation-msg-order.log`: statuses end `FAIL, SKIP`, tally `[9, 1, 6, 2]`.
  - `mutation-raw-append.log`: `1 call(s), 0 of them inside checked`.
  - `headless-compare.txt`: `diff exit 0`.
- **The new rest test cannot pass with a named cell off its direct entry.**
  - `build`'s loop counts `entered_alone` and `entered_open` only inside the condition (`liquid_bridge.gd:821`, `:839`, `:880`).
  - The scene's 14 named cells are the only cells the merge names without an entry, so `[7, 7]` plus the held check going into each build pins each cell's entry.
  - `variant-swapped.log` shows the held check naming a swapped pair while the counts still read `[7, 7]`.
  - I checked the geometry cell by cell: no named cell touches a second entered cell.
- **All six valid mutations part in the was run alone, by exactly that side's two cells at build 0.** All seven controls read `0 step(s) differing` and "parted: none".
- **`escaped-right` is written as an invalid run everywhere** (26 `SCRIPT ERROR` lines, all the closing assertion), never as a test failure.
- **`WordsBehindBuild` is sound (ruling T-R7).**
  - `CellTick.run_tick` calls `heat.run(...)` unconditionally, after `bridge.build`, `_apply_due()` (no event queued) and `sleep.begin_tick()` (`cell_tick.gd:262-267`).
  - The subclass duplicates six arrays and calls `super` with the same arguments, so the heat pass does what it did.
  - It is set before `dress`, so all three runs carry it; `dress` replaces only the bridge and the handoff pass.
  - `counts == [3, 0, 0]` shows the copy is never stale.
- **The older claims the comment keeps are still shown.** The hygiene plan's mutation 15 (escaped, `<= cell + 1`) and 18 (overflow, guarded) are valid runs, with `rest_gas_painted_into_a_resting_cell` and the crowd failing in the mutation and not in the control.

### Issues

#### Critical (Must Fix)

None.

#### Important (Should Fix)

1. **The run cited for "an escaped entry entered below its own cell" is the opposite shift.**
   - Where: `tests/unit/test_static_guards.gd:2196-2198`, `tests/COVERAGE.md:1228`, and the plan's table at `docs/superpowers/plans/2026-12-31-entry-terms-hygiene.md:123`. The design's line 300 leans on the guard's comment.
   - What is wrong: the shift specs are named after the cell whose entries the function reads, not the side the entry lands on. `specs/shift/escaped-below.json` is `readback.escaped_cell[cursor] == cell + world.width`, which enters an entry in the cell **above** its own, the same direction as the guarded `escaped-above`.
   - The plain shift that enters an entry below its own is `specs/shift/escaped-above.json` (`== cell - world.width`). Its log is `rest-escaped-above.log`: INVALID, the wrapper counts 64 lines, 32 `SCRIPT ERROR` lines, all the closing assertion.
   - Why it matters: the sentence is true, but the log it names shows something else. The fix wave is about to re-point exactly this citation (parked 5) and would cement it.
   - Fix: cite `logs/controller/shift/rest-escaped-above.log` (64 lines) and say in a clause how the shift specs are named.
   - Second part: "which cannot be written over one cursor for some entries and not others" is reasoning with no run. It can be written exactly as `escaped-right.json` is, with `world.width` for `1`. Either word it as untried ("the guarded form was not tried; its plain shift ends in…") or make the run named below.
   - The plan is at fault here; the implementer copied its row faithfully. Correct the plan's row, or note the correction in the record.

#### Minor (Nice to Have)

1. **"the gas pass" stands in three places, not two.** `tests/unit/test_liquid_bridge_rest.gd:1825-1826`, the class comment at `:3744-3745`, and `tests/COVERAGE.md:1230`. No run isolates the pass; say "a later pass of the tick" in all three.
2. **The guard's comment itself mixes the two wordings of parked 9.** `test_static_guards.gd:2181` says "first merge slot names a key"; `:2194` says "merge names a key", as do the F1 row's escaped-right clause and the design's line 300. Every spec tests `slot_substance[cell * MERGE_SLOTS] != 0`, so use the first-slot wording wherever this plan wrote.
3. **`run_integration_tests.gd:118-120` and `:14-16` say a `run_test` that met a script error "hands back no result".** The two controller logs show an empty Dictionary (the typed return's default). The unit runner's model says "returns an empty Dictionary"; the same words would be exact here. The head comment could add that the wrapper calls such a run invalid.
4. **The nine handed values hold no well-formed failure** (`pass` false, msg not `SKIP`). Review Focus 3 names "a failure", and the headless run has none either. The gate's skip carries `pass` false through the same branch, so nothing is at risk. May stay.
5. **The plan's Goal says "every change … that can be made without a script error".** The documents rightly say "the changes tried". The record's README should use the documents' words.
6. **Fix-wave caution: any edit to `test_liquid_bridge_rest.gd` changes the sha256 at the head of the 21 runs of record.** Keep the wave's edits there to `##` lines, show that by the diff, and run the rest suite and the whole suite again. The mutation runs then owe nothing.

### The ten parked findings

1. `COVERAGE.md:1168` "each an exact equality": **fix before merge**. One clause: the refusals' msg is checked by its prefix.
2. `rfind("checked(")` looseness: **may stay**. Both rewrites are contrived, and tightening changes test code and would owe the three mutation runs again.
3. `checked` checks keys, not types: **may stay, not graver**. All 12 `run_test`s hand back a bool `pass` today (I read each `var ok` / `pass_`), and the unit runner's model is the same. Record it for the owner: `"pass": "false"` or a non-empty Array reads PASS. If wanted later, add `r["pass"] is bool` in both runners together.
4. The script-error claim may name the controller's two runs: **fix before merge**. Text only, at least in the `COVERAGE.md:1168` row. Say what came back (an empty Dictionary), that each run reached its total, and that the wrapper called each invalid.
5. Citations to `logs/controller/…`: **fix before merge**. One of the four is **graver than Minor** (Important 1): the "below" citation names the wrong run.
6. The three copied helpers (T-R8): **may stay**. Sharing them edits the model's code and the hash of record for 65 lines.
7. "the gas pass": **fix before merge**, in three places (Minor 1).
8. The overflow changes read the third figure 0 in the change and the control alike: **may stay**. The documents rest on the parting, which is right. One clause in the 1230 row while it is open would help a reader; not required.
9. "merge names a key" against "first merge slot names a key": **fix before merge**, with 5, in the same sentences (Minor 2).
10. The cell-by-cell account of the controls' `[6, 8]`: **fix before merge**; mark it as reasoning or drop it. It agrees with the code: the second entry's test `positive and held + used <= SLOTS` (`liquid_bridge.gd:879`) admits a cell with no merge slot. No log shows it per cell, though.

### Stale wording in CLAUDE.md the owner should be offered

- **The entry-condition clause.** Now reads: "…`LiquidBridge._take`'s sky test widened to an open cell on each of the four sides of a sky cell (`rest_direct_entries_beside_a_sky_cell_three_ways`), one change of `_enter_escaped`'s test and one of `_enter_overflow`'s; a change that acts only in a cell…"
  - Proposed: "…(`rest_direct_entries_beside_a_sky_cell_three_ways`), `_enter_overflow`'s test changed to enter an overflow entry in the cell on each of the four sides of its own and `_enter_escaped`'s to enter an escaped entry in the cell left of or above its own, each when that cell's first merge slot names a key (`rest_direct_entries_beside_an_entered_cell_three_ways`; an escaped entry entered right of or below its own ends in the build's closing assertion, an invalid run and no test's failure), and the one change of each that the crowd's test and `rest_gas_painted_into_a_resting_cell` hold; a change that acts only in a cell…"
- **Optional new sentence beside the unit-suite rule.** "An integration test's `run_test` hands back a Dictionary holding `name`, `pass` and `msg`; anything else is a failure named after the test's file (`run_integration_tests.gd`'s `checked`), and the runner's one call of `run_test` stands inside `checked(` on its line (`integration_runner_checks_what_a_test_returns`, `integration_runner_checks_every_return`)."
- `.worktrees/round-3/CLAUDE.md` carries the same stale clause; it follows when that branch takes the base.

### Declined to judge

- A `run_test` that cannot be called (not static, another parameter count) or never returns (awaits a signal that never fires). The error is at the runner's own call line, or the run idles, and the wrapper stops it, never green. `checked` sees returns only, and the plan scoped it so.
- Value types in a result (parked 3): the plan's Interfaces block asks for keys only.
- The unit runner's own `checked` (the same key-only check): the plan forbids changing that file.
- `dress()` setting the BUILT seam by name (`set("_never_rests", true)`), which would silently do nothing if the member were renamed: the harness of all 44 rest tests, older than this plan.
- Builds with asserts compiled out, where "ends in the closing assertion" holds nothing for the escaped right and below directions: tests run under `-d`.
- The legacy `test_rb_obstacle_mask` handing back `"pass": true` with a msg "SKIPPED": counted as a skip by design, older than this plan.
- The soundness of the model test (`…beside_a_sky_cell…`) and of the crowd's and `gas_painted`'s older mutation claims beyond the five archived logs I read.
- The new test's run time: the plan measures no timing.
- "One class per file" for the inner class: ruled in T-R7 with a precedent. I concur and did not re-open it.

### Runs the controller should make

1. **The windowed integration runs, required before merge.** The runner's changed line has run headless only, with 1 test passing and 11 skipped.
   - Commands, after the fix wave: `tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd`, then the same without `--rendering-driver`.
   - Green means: the driver line at the head, 12 result lines with the same names and statuses as the last windowed record on `0a534e6`, a `Total:` line, and "no script error".
   - A `[FAIL] res://… — run_test() returned …` line would mean a GPU test has an early return without the three keys, which before this branch was a script error with no total.
   - The risk is low: a result that passes `checked` was printable before, and one that does not was a script error before.
2. **After the fix wave:** `-- --suite=test_static_guards` (16 of 16), then the whole unit suite (`Total: 1157  Passed: 1157  Failed: 0`, 0 WARNING, "no script error").
3. **Optional, for Important 1's second part: the guarded escaped-below change.**
   - Where: a scratch copy of the head, in `_enter_escaped` of `src/cells/liquid_bridge.gd` and its copy in `tests/unit/reference_liquid_bridge.gd`, the condition left.
   - Change: replace `readback.escaped_cell[cursor] == cell` with `((readback.escaped_cell[cursor] == cell and not (cell + world.width < world.cell_count and readback.slot_substance[(cell + world.width) * LiquidConstants.MERGE_SLOTS] != 0)) or (readback.escaped_cell[cursor] == cell - world.width and readback.slot_substance[cell * LiquidConstants.MERGE_SLOTS] != 0))`.
   - Command: `GODOT_SAFE_TIMEOUT=900 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd -- --suite=test_liquid_bridge_rest < /dev/null`.
   - INVALID by the closing assertion: cite this log for "below" in place of the reasoning.
   - Valid with every test passing: no scene lays a merge-naming cell below an escaped cell. The documents then say that for "below" the marker alone tells, or the scene gains a below side.
   - Valid with a test failing: write down which.
   - I expect the first: where the product hands the below cell to a direct entry, the entry stays behind the cursor, as it does for the right side.

### Assessment

**Ready to merge?** With fixes.

**Reasoning:** The code and both tests are sound and every mutation claim I re-read holds in its log. What remains is text: one citation that names the wrong run with a "cannot be written" no run shows, the citations to re-point, and four wordings. The windowed integration runs are still owed before the merge.

