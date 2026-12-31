# Task 1: the reviewer's report (Opus, high effort), verbatim

Base `e508f58e`, head `7fe1998c`. Received 2026-12-31. Saved by the controller from the session's transcript.

### Spec Compliance
- ✅ Spec compliant. I checked every brief step I relied on against its log, reading the `[FAIL]`, `Total:` and `godot_safe:` lines and counting WARNING lines:
  - **Step 2, the hole on the base** (`hole-on-base.log`): two SCRIPT ERRORs, at `status_of` (run_integration_tests.gd:79, `msg`) and `_run_all_tests` (:137, `name`). There is no `Total:` line, and the wrapper ends `godot_safe: RUN STOPPED: it ran past 180 s; 4 script error line(s)`.
  - **Step 3, the base run in the checkout** (`headless-before.log`): `Total: 12  Passed: 1  Failed: 0  Skipped: 11`, no script error.
  - **Step 5, failing first** (`failing-first.log`): a parse error (`Static function "checked()" not found`). The wrapper calls the run `RUN INVALID`, which Step 5 allows.
  - **Step 7, green** (`suite-green.log`): 22/22, 0 WARNING lines, no script error.
  - **Step 8(a), the hole closed** (`hole-closed.log`): `[FAIL] res://tests/integration/liquids/test_liquid_table_refused.gd — run_test() returned {  }, ...`, then `Total: 12  Passed: 0  Failed: 1  Skipped: 11`, exit status 1, no script error. Its one WARNING ("Unreachable code") comes from the scratch `return {}` change alone (`hole-change.diff`).
  - **Step 8(b), before and after**: `headless-compare.txt` reads `diff exit 0`. The 13 result and total lines in `headless-before.results` are the real pass, the 11 skips and the total.
  - **Step 9, the three mutations**: each diff is the brief's mutation. Each log shows the named test's own `[FAIL]` line, `Total: 22  Passed: 21  Failed: 1` and `no script error (Godot's exit status 1)`.
    - msg-order: the String counted as a skip, statuses `[..., "FAIL", "SKIP"]` and tally `[9, 1, 6, 2]`.
    - any-Dictionary: well formed false.
    - raw-append: `1 call(s), 0 of them inside checked`.
  - **Step 10, whole suite** (`whole-suite.log`): `Total: 1156  Passed: 1156  Failed: 0`, 0 WARNING lines, no script error.
  - **Interfaces and scope**: the signature and the msg prefix `run_test() returned` match the Interfaces block (run_integration_tests.gd:114-124). Both tests are listed in `run_tests()` (test_liquid_gpu_frame.gd, after `_test_integration_runner_lists_every_test()`). The commit holds the three files only. `git diff e508f58e..7fe1998c -- src '*.tres' project.godot` is empty.
- On the implementer's four flags:
  1. **The loop has no variable** (run_integration_tests.gd:147). This is acceptable and better than the brief's wording: no typed variable takes the raw return, which is the point of Step 6. It is also the only form that satisfies Step 4's "on the same line" text test together with the brief's raw-append mutation.
  2. **The first test's failing-first run was INVALID.** Step 5 foresees exactly this, and `failing-first.log` shows it. The implementer also logged a real `[FAIL]` of the second test against the base runner (`failing-first-every-return-on-base.log`: 21 run, 1 failed, no script error), which is a plus.
  3. **The extra sentence in COVERAGE.md** (the opening list). It keeps that list complete in the form every earlier plan used, and it is true: the rows do sit after "9, where tests run". Acceptable.
  4. **The well-formedness gate** (test_liquid_gpu_frame.gd:1390). It makes the test stricter, not weaker: `ok` requires `well_formed`, and with the gate closed the statuses stay empty and fail anyway. Without it, the any-Dictionary mutation would have died in a script error instead of a named `[FAIL]`, which Step 9 requires. `mutation-any-dictionary.log` shows `well formed false, [], [], `` and -1`.
- ⚠️ Cannot verify from diff or logs: the comments say "a run_test that met a script error hands back no result" (run_integration_tests.gd:14-15 and :118-120, and the first test's comment). No logged run shows a real script error inside `run_test`; the logged hole is a literal `return {}`. The unit runner's model comment (run_unit_tests.gd:157-158) says an erroring typed function returns an empty Dictionary, which agrees with what was logged. A coroutine `run_test` that errors after an `await` is unshown either way.

### Strengths
- `checked` is correct for every value a `run_test` can hand back:
  - It hands back only a Dictionary holding all three keys.
  - Every other value becomes a failure whose msg begins with fixed text, so no input can produce a SKIP or a PASS. The `"SKIP: no device"` case is held by a logged mutation.
  - `status_of` reads `str(result["msg"])` (run_integration_tests.gd:82), so a well-keyed result with a non-String msg cannot crash the print loop either.
- The first test checks identity (`is_same`) for real results and per-field facts for the seven refusals. It also runs the real `status_of`, `tally_of`, `summary_of` and `exit_code_of` over the checked results, so it tests the whole path from check to tally, not `checked` alone.
- The text test strips comments, so the `##` lines that mention `run_test(` cannot fool it. Its paren-depth check really asks "inside the call" rather than "on the same line".
- The before/after comparison shows that real results (the pass and the 11 gate skips) go through unchanged.

### Issues
#### Critical (Must Fix)
None.

#### Important (Should Fix)
None.

#### Minor (Nice to Have)
1. **tests/COVERAGE.md:1166** says the first test's nine checks are "each an exact equality". The seven refusals' msg is checked by prefix (`begins_with("run_test() returned")`, test_liquid_gpu_frame.gd ~1376), not by equality. Reword to "each an exact equality, the refusals' msg by its prefix" or similar.
2. **The text test can be fooled by contrived harmful rewrites** (test_liquid_gpu_frame.gd:1421-1435):
   - `rfind("checked(")` also matches any name ending in `checked(`, such as `unchecked(await script.run_test(self))`.
   - A `checked(...)` call that is already closed earlier on the same line, followed by an unrelated open paren, still counts as "inside". Example: `checked(x, path); results.append(await script.run_test(self))` leaves depth 1.
   - Both are unlikely. A cheap tightening: require the character before `checked(` to be a non-identifier character, and walk the parens from `open` to `at` requiring depth to stay at or above 1 throughout.
   - Conversely, a harmless two-line rewrite (a `Variant` variable, then `checked(r, path)`) fails the test. That is plan-mandated by Step 4's "on the same line" and is the safe direction to fail in.
3. **`checked` checks keys, not types** (run_integration_tests.gd:121). A result with `"pass": "false"` (a String) would read as PASS through `status_of`'s truthiness. This is outside the brief's Interfaces block and no current test hands such a thing back. Mention it to the plan's record only if wanted.
4. **The unverified comment claim** above: the comments generalise from a logged `return {}` to "a run_test that met a script error". If the plan's rule that every claim names a logged run applies strictly to code comments too, either soften the wording to match the logged case or log a scratch run whose `run_test` meets a real runtime error.

### Assessment
**Task quality:** Approved
**Reasoning:** The check is right for every input, the loop uses it, each test fails under its named break by a logged run that met no script error, real results are shown to go through unchanged, and the totals, warnings and scope constraints all hold. The remaining items are wording and robustness polish. I ran no Godot run, and none is needed for this verdict.
