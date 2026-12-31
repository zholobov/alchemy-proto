# The fix wave's scoped re-check (Sonnet, high effort), verbatim

Range `fd3cc619..14a0921b`. Received 2026-12-31, about 03:24. Saved by the controller from the session's transcript.

### Finding Verdicts

1. **A: ✅ Fixed.**
   - The guard comment (`tests/unit/test_static_guards.gd`, comment above `guard_in_place_copies_listed`) now says "below it, on the same terms (when that cell's first merge slot names a key), by the controller's run on the branch's head after the final review, logs/controller/head-test_liquid_bridge_rest-escaped-below.log of that plan".
   - The F1 row of `tests/COVERAGE.md` ("15 F1, the build's two direct entries and the plain drop") carries the same clause. It also names the spec `logs/controller/specs/escaped-below.json` and says "the wrapper counting 70 script error lines, its 35 `SCRIPT ERROR` lines all `LiquidBridge.build: the escaped list is not cell-ascending`".
   - The plan's last table row is now `escaped-below`. One sentence under the table says the row first cited the plain shift `specs/shift/escaped-below.json` (which enters an entry above its own cell) and said the guarded form could not be written, and that the final review found both.
   - Logs read: `logs/controller/head-test_liquid_bridge_rest-escaped-below.log` has `grep -c 'SCRIPT ERROR'` = 35, all "Assertion failed: LiquidBridge.build: the escaped list is not cell-ascending". Its line 600 is `godot_safe: RUN INVALID: 70 script error line(s)`. The spec file exists. The brief's 64 and 32 figures for `controller/shift/rest-escaped-above.log` also hold (line 551, 32 `SCRIPT ERROR` lines).
   - The design (line ~300) carried no "cannot be written" clause, so nothing was needed there. Its "right of or below its own cell ends in the build's closing assertion" is now backed by the head log.
   - The row cites a head that is not named by hash. This is minor (see New Issues).

2. **B: ✅ Fixed.**
   - A repo-wide `grep -rn "logs/shift\|logs/test_liquid_bridge_rest" tests docs` now finds only the plan's own lines 127 and 170, which the brief says to keep.
   - The guard comment and the F1 row use `logs/controller/shift/` and, in the design, `logs/controller/test_liquid_bridge_rest-<change>.log`.
   - Both the guard comment and the F1 row add "each shift's spec and log are named after the cell whose entries the function reads". The `controller/shift/` folder exists.

3. **C: ✅ Fixed.**
   - "the gas pass" is replaced by "a later pass of the tick" in the test's comment (`tests/unit/test_liquid_bridge_rest.gd` ~1825), the `WordsBehindBuild` comment (~3744) and the new COVERAGE row.
   - None of the three names a pass.
   - `logs/task-2/variant-after-tick.log` still shows "39 other cell(s)" and the named cells parted.

4. **D: ✅ Fixed.**
   - "that cell's first merge slot names a key" now stands in the guard comment's escaped-right clause, the F1 row's escaped-right clause and the design (~300).
   - The older "(an overflow entry entered in the cell before its own when that cell's merge names a key)" sentence is left in both the guard comment and the F1 row, as asked.

5. **E: ✅ Fixed.**
   - The runner's head comment says "returns an empty Dictionary, the typed return's default ... tests/godot_safe.sh calls such a run invalid, for the script error".
   - The `checked` comment says "returns an empty Dictionary (the typed return's default)".
   - The comment in `tests/unit/test_liquid_gpu_frame.gd` (~1355) has the same wording.
   - The coverage row of `integration_runner_checks_what_a_test_returns` names `logs/controller/script-error-in-run_test.log` and `logs/controller/script-error-behind-an-await.log`.
   - Both logs show the `[FAIL] ... run_test() returned {  }` line (lines 20 and 18), `Total: 12  Passed: 0  Failed: 1  Skipped: 11`, and `godot_safe: RUN INVALID: 2 script error line(s)`.
   - None of the added or changed comment lines holds `.run_test(`.

6. **F: ✅ Fixed.**
   - The row now says "each an exact equality except that a refusal's msg is checked by its prefix `run_test() returned`, not as a whole".

7. **G: ✅ Fixed.**
   - The row says "the account of why is reasoning from the second direct entry's test, `positive and held + used <= SLOTS`, at `src/cells/liquid_bridge.gd:879` ... no log shows it cell by cell".
   - The `[6, 8]` figures are cited to `logs/task-2/control-<change>.log`.

8. **H: ✅ Fixed.**
   - The clause says the fast run's third figure reads 0 where the scene reads 2, in the change and in its control alike, for `mutation-overflow-left.log` and `control-overflow-left.log` and the same pair for the other three sides.
   - Logs read: all four overflow mutation logs give `got [[7, 7, 0, ...`, all four controls give `got [[6, 8, 0, ...`, and the scene reads `[7, 7, 2, ...`.
   - The clause says the parting of that side's two cells in the was run is what shows the condition's part. That matches "the named cells parted from the fast run's: was by build 0".

### Checks on the fix diff
- **Comment-only claim:** every added or removed line in the three script files and in `test_liquid_gpu_frame.gd` is a `##` comment line. A scan of all `+` lines in the diff found only comment lines, COVERAGE table rows, the plan's table row and its one new sentence, and the design bullet. The fixer's `comments-alone.txt` says "ALL EQUAL" and the diff agrees with it.
- **Pronouns:** the added lines hold none (a grep for he, his, him, she and her gave 0).
- **Citations:** every cited path that I checked exists under `logs/controller/`, `logs/task-2/` or `logs/controller/specs/`.
- **Fixer's test logs:** `suite-test_static_guards.log` shows 16/16 and `suite-test_liquid_bridge_rest.log` 44/44. `suite-test_liquid_gpu_frame.log` and `suite-test_liquid_gpu_frame-second.log` both show 22/22. `integration-headless.log` shows `Total: 12  Passed: 1  Failed: 0  Skipped: 11`. `whole-suite.log` shows 1157/1157 with 0 WARNING lines. Each of these logs ends `godot_safe: no script error (Godot's exit status 0).`

### New Issues in the Fix Diff
- **Critical:** None.
- **Important:** None.
- **Minor:**
  - The phrase "the branch's head after the final review" (guard comment, F1 row, plan row) names no commit. The head log says it ran on `fd3cc619`, which would pin it. The fixer flagged this itself.
  - `tests/unit/test_liquid_gpu_frame.gd:1355` wraps its edited comment so that one line is short ("or its quit. Nine things handed back for"). It is cosmetic. The same goes for the short line "and msg the print loop could not read: ..." / "the run's summary and its quit. The" in `run_integration_tests.gd`.

### Out-of-Scope Observations
- `tests/unit/test_liquid_gpu_frame.gd:1414` and `:1417` already hold the characters `.run_test(` in comment lines. They are untouched by the fix and describe the text test, so they block nothing.
- The plan's own text (lines 5, 18, 52 and 104 for "hands back no result", and its table rows for escaped-left and escaped-above with "that cell's merge") keeps its earlier wording, as the brief allows.
- `project.godot` has an uncommitted editor-version line. It is the owner's and is not in the fix.

### Assessment
**Fix wave:** Approved
**Reasoning:** All eight findings, plus the added gpu-frame item, are fixed. Every sentence that states what a log shows matches the lines I read in those logs. The fix touches only comment lines and document text, and the fixer's test logs show the totals and wrapper lines it reports.
