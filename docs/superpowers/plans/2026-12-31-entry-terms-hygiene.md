# The Integration Runner's Result Check and the Entry Condition's Other Two Terms Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Two test-side holes closed: an integration test that hands back no result becomes a named failure of a run that still ends with its summary, and the two terms of the build's entry condition that repeat `LiquidBridge._enter_escaped`'s and `LiquidBridge._enter_overflow`'s tests are held by a hand-laid scene for every change of those tests that can be made without a script error.

**Architecture:** Task 1 gives the integration runner the unit runner's result check (`checked`) and two unit tests. Task 2 adds one three-way differential test to the rest suite, on a hand-laid world, with mutation runs in a scratch copy. Test-side alone: `src/` is not changed.

**Tech Stack:** Godot 4.8, GDScript. No new dependency.

**Spec:** There is no design document of its own. The owner asked for it on 2026-12-31 ("start all three in parallel now"), after the controller described it as "more test hygiene: widening the mutation checks for the other two tests the entry condition repeats, and giving the integration runner the unit runner's two rules. Small and test-only." What binds it:
- the pass-speed design `docs/superpowers/specs/2026-12-28-pass-speed-design.md`, section 15 (what holds a copy to its law function) and section 9 (every result identical);
- the records of the two plans that left these two things open: `docs/superpowers/sdd-records/2026-12-30-pass-speed-hygiene/README.md` ("small things left", item 5) and `docs/superpowers/sdd-records/2026-12-30-entry-condition-beside-sky/README.md` ("small things left");
- `CLAUDE.md`, Conventions.

## What was found before the plan was written

**The integration runner.** The hygiene plan gave the unit runner two rules: a suite lists every `_test_...` function it defines, and a suite whose `run_tests()` returns an empty Array fails. Of the two, the first has nothing to apply to in the integration runner: no file under `tests/integration` defines a `_test_...` function (counted on `0a534e6`: 0 in each of the 22 files); a file is one test, `static func run_test(tree) -> Dictionary`, with one result, and the list of files is held already (`integration_runner_lists_every_test`). What the second rule stands for does apply: a test that produces nothing must be a failure. Today the runner's loop reads `var result: Dictionary = await script.run_test(self)` and prints `r["name"]` and `r["msg"]` of what came back. A `run_test` that meets a script error hands back no result; the loop then meets a script error of its own and the run never reaches its summary line or its `quit`. The unit runner has had the remedy since the liquids plan: `checked` (`tests/unit/run_unit_tests.gd`), which turns anything that is not a Dictionary holding `name`, `pass` and `msg` into a failing result named after the suite. The integration runner has no such check.

**The entry condition's other two terms.** Task 2's section "The gap, as measured" holds the runs.

## Global Constraints

- **No result changes.** `src/` is not changed by this plan: `git diff <base>..HEAD -- src` is empty. No `.tres` is changed. `project.godot` is never in a commit (the checkout shows ` M project.godot`, the owner's editor's line: leave it).
- **`CLAUDE.md` is not edited by a task** (nor permissions or any configuration). Wording the plan makes necessary goes to the owner in the plan's record.
- **Every Godot run under `-d` goes through `tests/godot_safe.sh`**, runs that are expected to fail included (a failing-first run, a mutation run). A run the wrapper calls INVALID or STOPPED is not a green run. Never set `GODOT_SAFE` by hand (`GODOT_SAFE_TIMEOUT` and `GODOT_SAFE_MAX_ERRORS` are allowed). Every run carries a time limit. One Godot run of your own at a time; other agents of this session run Godot on this machine at the same time (the owner asked for three lines of work at once), and their processes are not yours.
- **No window.** Every run of a task is headless. The windowed integration runs are the controller's, after the tasks.
- **Mutations and scene variants are made in a scratch copy** under `/private/tmp/claude-501/s/920716249564/scratchpad/terms/`, never in the checkout, and never staged.
- **Never use `@warning_ignore`.** The whole unit suite ends with 0 WARNING lines.
- **A rule counts as held only by something that fails when the rule is broken**: each claim of a test's comment and of the documents about what a test holds names a logged run.
- **The unit runner's rule**: a new test is a `_test_...` function called by name in `run_tests()`; a helper that is not a test is not named `_test_...`.
- **Totals.** The unit suite stands at 1154 on the plan's base. Task 1 adds 2 (1156), Task 2 adds 1 (1157).
- **Commits**: stage by path, never `git add -A` or `git add .`; no push; the commit message ends with the two attribution lines the dispatch gives.
- **Stopping processes**: the rule of the owner's global instructions, given in the dispatch word for word.
- When a document speaks of the person who owns the project it says "the owner", never a pronoun.

## Review Focus

- A failure that reads as a skip: the runner counts a result whose `msg` begins with `SKIP` as skipped, whatever its `pass` says. The failing result `checked` makes must never begin with `SKIP`, whatever the test handed back (the String `"SKIP: no device"` included).
- A check that is written and not used: the loop must hand every return of a `run_test` through `checked`; a test must fail when the loop appends the raw return.
- A real result that the check refuses: every result the listed tests hand back today (a pass, a failure, the gate's skip) goes through unchanged, shown by the headless run's lines being the same before and after.
- A test that passes for the wrong reason (Task 2): the scene must be shown to have met a direct entry in each cell it is for, by something the test itself checks.
- A mutation run the wrapper calls INVALID counted as a failure of a test: it is a finding of its own (the build's closing assertion fired), written as such, never as "the test fails".

---

### Task 1: The integration runner checks what a test hands back

**Seat:** Opus, high effort.

**Files:**
- Modify: `tests/integration/run_integration_tests.gd` (a static `checked`; the loop uses it; the head comment says what a test that hands back no result gives)
- Modify: `tests/unit/test_liquid_gpu_frame.gd` (two new tests beside `_test_integration_runner_counts_skips` and `_test_integration_runner_lists_every_test`; `run_tests()` lists them)
- Modify: `tests/COVERAGE.md` (the two rows beside the runner's two; the `Run:` line's total)
- Not changed: anything under `src/`, any `test_*.gd` under `tests/integration`, `TEST_SCRIPTS`, `tests/unit/run_unit_tests.gd`, `CLAUDE.md`

**Interfaces:**
- Consumes: `status_of`, `tally_of`, `summary_of`, `exit_code_of` of the integration runner, unchanged; `RUNNER` (the preload of the runner in `tests/unit/test_liquid_gpu_frame.gd`); the unit runner's `checked` as the model of the wording.
- Produces: `static func checked(r: Variant, path: String) -> Dictionary` in `tests/integration/run_integration_tests.gd`: `r` itself when it is a Dictionary holding `name`, `pass` and `msg`; otherwise `{"name": path, "pass": false, "msg": <what came back, and that it is no result holding name, pass and msg>}`, with a `msg` that begins with the words `run_test() returned` (so it can never begin with `SKIP`). Task 2 uses nothing of it.

- [ ] **Step 1: Read the two runners.** `tests/integration/run_integration_tests.gd` whole (144 lines), `checked` and `results_of` in `tests/unit/run_unit_tests.gd`, and the two runner tests in `tests/unit/test_liquid_gpu_frame.gd` (their comments' form: what is held, the figures, a `Break:` sentence).

- [ ] **Step 2: Show the hole on the base, in a scratch copy.** Make a copy of the base (`git archive HEAD | tar -x -C /private/tmp/claude-501/s/920716249564/scratchpad/terms/runner-base` in one command, the import in the next: `timeout 600 godot --headless --import --path <copy> < /dev/null`). In the copy alone, change `tests/integration/liquids/test_liquid_table_refused.gd` so that its `run_test` hands back an empty Dictionary at its first line (keep the change as a spec or a diff under the plan's logs). Run the integration runner there headless through the wrapper with `GODOT_SAFE_TIMEOUT=180`:

  `GODOT_SAFE_TIMEOUT=180 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd < /dev/null`

  Log it as `logs/task-1/hole-on-base.log`. Expected: a script error, no line `Total:`, and the wrapper's last line calling the run INVALID or STOPPED. Write down what the run in fact did; if it printed a `Total:` line, stop and report (the hole is not what this plan says it is).

- [ ] **Step 3: Record the headless run of the unchanged base** in the checkout, as `logs/task-1/headless-before.log` (the same command, no change to any file): its result lines and its `Total:` line are what Step 8 compares with.

- [ ] **Step 4: Write the two failing tests** in `tests/unit/test_liquid_gpu_frame.gd`, listed in `run_tests()` behind the runner's two:

  - `_test_integration_runner_checks_what_a_test_returns()`, result name `integration_runner_checks_what_a_test_returns`. Nine things handed to `RUNNER.checked(x, "res://tests/integration/t.gd")`, in this order: a pass `{"name": "a", "pass": true, "msg": "equal"}`; the gate's skip `{"name": "c", "pass": false, "msg": "SKIP: no local RenderingDevice"}`; `null`; an empty Dictionary; a Dictionary with no `name`; one with no `pass`; one with no `msg`; an Array holding the pass; the String `"SKIP: no device"`. It asserts: the first two come back as the same Dictionaries (`is_same`); each of the other seven comes back with `name` equal to the path, `pass` false and a `msg` that begins with `run_test() returned`; the statuses by `RUNNER.status_of` are `PASS, SKIP, FAIL, FAIL, FAIL, FAIL, FAIL, FAIL, FAIL`; the tally of the nine is `[9, 1, 7, 1]`, the line `Total: 9  Passed: 1  Failed: 7  Skipped: 1`, the exit code 1.
  - `_test_integration_runner_checks_every_return()`, result name `integration_runner_checks_every_return`. It reads the runner's own text (`(RUNNER as Script).source_code`), takes off what stands behind each line's first `#`, and asserts that a call `.run_test(` occurs exactly once in what is left and that it stands inside a call of `checked(` on the same line. Its `Break:` sentence names the loop appending the raw return.

  Each test's comment follows the form of the two beside it.

- [ ] **Step 5: Run the suite to see both fail.** `GODOT_SAFE_TIMEOUT=900 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd -- --suite=test_liquid_gpu_frame < /dev/null`, logged as `logs/task-1/failing-first.log`. Expected: the two new tests listed as failing. If the first cannot be listed as a failing result before `checked` exists (a call of a function that is not there is a script error, and the wrapper calls the run INVALID), say so in the report and keep the log: that run is then the failing-first evidence as an invalid run, not as a `[FAIL]` line.

- [ ] **Step 6: Write `checked` and use it.** In `tests/integration/run_integration_tests.gd`: the static function of the Interfaces block, its comment saying what it is for (the unit runner's `checked` is the model); the loop of `_run_all_tests` hands what `run_test` returns through it (the variable that takes the return is no longer typed `Dictionary`); the head comment's paragraph on what a test must expose gains one sentence on what a test that hands back anything else gives.

- [ ] **Step 7: Run the suite to see it pass**, the same command as Step 5, logged as `logs/task-1/suite-green.log`: every test of the suite passes, 0 WARNING lines, the wrapper's last line says no script error.

- [ ] **Step 8: Show the remedy end to end.** (a) In a second scratch copy made from the checkout's files as they now stand (the same way as Step 2: copy, then import), apply Step 2's change and run the same command, logged as `logs/task-1/hole-closed.log`. Expected: a line `[FAIL] res://tests/integration/liquids/test_liquid_table_refused.gd` whose text begins `run_test() returned`, the line `Total: 12` with `Failed: 1`, Godot's exit status 1, and the wrapper's last line saying it met no script error. (b) In the checkout, unchanged files: the headless run again, logged as `logs/task-1/headless-after.log`; its result lines and `Total:` line equal those of `headless-before.log` (compare the two with the times and any line that is not a result or a total taken off; keep the comparison's output).

- [ ] **Step 9: Mutation checks, in the second scratch copy** (each a spec or a diff kept under the logs; each run the one suite `test_liquid_gpu_frame` through the wrapper):
  - the loop appends the raw return (`results.append(await script.run_test(self))`, the variable untyped): `integration_runner_checks_every_return` fails;
  - `checked` hands back `r` whenever it is a Dictionary: `integration_runner_checks_what_a_test_returns` fails;
  - `checked`'s failure begins with what came back (`"%s returned by run_test()..."`): `integration_runner_checks_what_a_test_returns` fails, by the String `"SKIP: no device"` counted as a skip.

  Logs `logs/task-1/mutation-raw-append.log`, `mutation-any-dictionary.log`, `mutation-msg-order.log`. Each must show the named test's own `[FAIL]` line and the wrapper's last line saying it met no script error.

- [ ] **Step 10: The whole unit suite**, in the checkout: `GODOT_SAFE_TIMEOUT=1500 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null`, logged as `logs/task-1/whole-suite.log`. Expected: `Total: 1156  Passed: 1156  Failed: 0`, 0 WARNING lines, the wrapper's last line saying it met no script error.

- [ ] **Step 11: `tests/COVERAGE.md`.** Two rows beside the rows of the runner's two tests, each naming what it holds and the log that shows it fail; the `Run:` line's total 1 156.

- [ ] **Step 12: Commit**, by path:

  ```bash
  git add tests/integration/run_integration_tests.gd tests/unit/test_liquid_gpu_frame.gd tests/COVERAGE.md
  git commit
  ```

  Message: `test(runner): an integration test that hands back no result is a named failure`, a body of two or three sentences, the two attribution lines.

---

### Task 2: The entry condition's other two terms

*The task's text is written when the runs of "The gap, as measured" are in (they were being made as Task 1 was dispatched): the controller adds it in a commit of its own before the task is dispatched.*
