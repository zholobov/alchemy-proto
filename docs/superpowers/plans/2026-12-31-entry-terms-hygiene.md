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

### Task 2: A three-way test of the direct entries beside a cell with an escaped or an overflow entry

**Seat:** Opus, high effort.

#### The gap, as measured

The condition at the head of the two direct entries in `LiquidBridge.build` (`src/cells/liquid_bridge.gd`, the line under the three markers `# In place: LiquidBridge._take`, `# In place: LiquidBridge._enter_escaped`, `# In place: LiquidBridge._enter_overflow`) hands a cell to a direct entry only when the law gives the cell no escaped entry (`not (escaped_at < esc_n and esc[escaped_at] == cell)`) and no overflow entry (`no_overflow or not _overflow_of.has(cell)`). The two terms repeat the tests by which `_enter_escaped` and `_enter_overflow` find the cell's entries. A change of one of those tests parts from its copy only where it gives an entry to a cell the copy says has none and that cell takes a direct entry: so what matters is on which side of the entry's own cell such a cell stands. Until now each term was held for one change (the entry entered in the cell before its own: the hygiene plan's mutations 15 and 18).

The controller tried each term on each side, in a scratch copy of `0a534e6` (`/private/tmp/claude-501/s/920716249564/scratchpad/terms/`: the specs under `specs/`, the logs under `logs/`), each change made in the law function and in `ReferenceLiquidBridge`'s copy with the condition left, each run the rest suite (43 tests):

| change | what the law is changed to | the run |
|---|---|---|
| `overflow-left`, `-right`, `-above`, `-below` | an overflow entry is entered in the cell on that side of its own (`- 1`, `+ 1`, `- width`, `+ width`) when that cell's merge names a key, else in its own | valid; `rest_crowd_of_laid_readbacks_three_ways` fails in each (25 to 27 steps differing in the world's words), and `rest_direct_paths_write_the_worlds_own_words` in `-right` |
| `escaped-left`, `escaped-above` | an escaped entry is entered in the cell left of or above its own when that cell's merge names a key, else in its own | valid; the crowd test fails in each, and `rest_direct_paths_write_the_worlds_own_words` in `-left` |
| `escaped-right` | the same for the cell right of its own | INVALID (the wrapper counts 40 script error lines); every one of its 20 `SCRIPT ERROR` lines is `LiquidBridge.build: the escaped list is not cell-ascending`, the build's closing assertion: the direct entry leaves the entry behind the cursor |
| `escaped-below` | the same for the cell below its own, written as `escaped-right`'s is with `world.width` in the place of `1` (`logs/controller/specs/escaped-below.json`) | INVALID, run after the final review on the branch's head (the rest suite, the product and the reference changed, the condition left; the wrapper counts 70 script error lines); every one of its 35 `SCRIPT ERROR` lines is `LiquidBridge.build: the escaped list is not cell-ascending`, the build's closing assertion (`logs/controller/head-test_liquid_bridge_rest-escaped-below.log`) |

The row `escaped-below` first cited the plain shift `specs/shift/escaped-below.json`, which enters an entry above its own cell (the shift specs are named after the cell whose entries the function reads), and said the guarded form could not be written; the final review found both, and the run above replaced them.

Each of the seven has a control (the condition changed alike; logs `logs/test_liquid_bridge_rest-<change>-control.log`): in six the crowd test passes, and in `escaped-left`'s it fails on its pinned figures with 0 steps differing, so in every control the three runs stand alike and each failure above is the condition's. (`rest_direct_paths_write_the_worlds_own_words`, which pins what the entries leave, fails in six of the seven controls: the law is changed.)

Two more things the runs showed:
- The plain shifts (the entry function reads the entries of the cell on one side and nothing else: `specs/shift/`, eight) each fail 2 to 6 tests, and each run is INVALID: the escaped ones by the closing assertion (the wrapper counts 60 to 82 lines), the overflow ones by the twin's `LiqApply: SET_ENERGY on a cell without a live particle` (4 lines), since they put an entry into a cell with no liquid. That is why the changes above enter an entry on a side only "when that cell's merge names a key". The hygiene plan's own run of its mutation 16 was of this kind (its archived log is INVALID, 4 script error lines); no document cites it.
- So no change tried passes the suite. But one test alone, the crowd, is what catches four of the six valid changes, and it catches them by where its stream of numbers happens to lay its cells: nothing in it says that a direct entry stands on each side of an entered cell (`CROWD_MET` names no such thing). A later change of the crowd's laying could lose a side without a failing test.

This task gives each of the six valid changes a hand-laid holder, as the plan `2026-12-30-entry-condition-beside-sky` gave `_take`'s test (`rest_direct_entries_beside_a_sky_cell_three_ways`, the model for this one).

**Files:**
- Modify: `tests/unit/test_liquid_bridge_rest.gd` (the new test, its scene and helpers; `run_tests()` lists it)
- Modify: `tests/unit/test_static_guards.gd` (the comment above `guard_in_place_copies_listed` alone: no code, `IN_PLACE_COPIES` unchanged)
- Modify: `tests/COVERAGE.md` (the new test's row beside `rest_direct_entries_beside_a_sky_cell_three_ways`'s; the F1 row's and the guard's rows' words on the entry condition; the `Run:` line's total), `docs/superpowers/specs/2026-12-28-pass-speed-design.md` (section 15's sentence on the entry condition)
- Not changed: anything under `src/`, `tests/unit/reference_liquid_bridge.gd`, `CLAUDE.md`, the scenes and pinned figures of the suite's other tests

**Interfaces:**
- Consumes: in `tests/unit/test_liquid_bridge_rest.gd`, `run_alike(make: Callable, script: Array) -> Dictionary`, `_alike`, `_said`, the scene `_beside_sky(mode: int) -> CellTick` with `_beside_sky_readback`, `_beside_held`, `_beside_parted` and `_beside_label` (the model: read them first), and how the suite's other scenes lay an escaped entry and an overflow entry in a stub's readback (`_crowd_readback`; the scene of `rest_fifth_substance_three_ways`). The controller's fourteen specs, read-only: `/private/tmp/claude-501/s/920716249564/scratchpad/terms/specs/{overflow-left,overflow-right,overflow-above,overflow-below,escaped-left,escaped-above,escaped-right}.json` and the same names with `-control`; the tool that applies one, `terms/bin/mutate.py` (`apply|restore <spec> <tree>`); `terms/bin/run_terms.sh` as a model of a runner (it does not copy the checkout's test file into the tree: yours must).
- Produces: `_test_direct_entries_beside_an_entered_cell_three_ways()`, result name `rest_direct_entries_beside_an_entered_cell_three_ways`.

- [ ] **Step 1: Read the model.** `_test_direct_entries_beside_a_sky_cell_three_ways` and everything it calls, its comment's form, and its rows in `tests/COVERAGE.md`. Read the condition and the two entry functions in `src/cells/liquid_bridge.gd` (`build`'s head, `_enter_escaped`, `_enter_overflow`) and their copies in `tests/unit/reference_liquid_bridge.gd`. Read two specs (`overflow-left.json`, `escaped-above.json`) so the changed laws are plain.

- [ ] **Step 2: Lay the scene** `_beside_entries(mode: int) -> CellTick` (its readback by a helper of its own), on a hand-laid ring world with a stub solver, as `_beside_sky` is laid:
  - two cells with an overflow entry (the cell's merge slots in use and a fifth key in the overflow list) and two cells with an escaped entry (of a gas-phase substance), no two of the four adjacent and no two sharing a neighbour, none in a border column or row;
  - around each overflow cell, the cells left of, right of, above and below it are open cells that take a direct entry: around the first, the left and the above cell by the first direct entry (`entered_alone`: the cell holds no portion going in) and the right and the below cell by the second (`entered_open`: the cell keeps its air); around the second, the other way round. So each of the four sides has a cell of each entry: eight named cells;
  - around each escaped cell, the cells left of, above and right of it take a direct entry: around the first, left by the first entry, above by the second, right by the first; around the second, the other way round. Six named cells;
  - each named cell's merge names a key (it holds liquid in the readback), which is what the changed laws ask of the cell that takes an entry;
  - the run is three ticks with the script `[hold, 1, note]` a tick, as the model's.

- [ ] **Step 3: Write the test**, listed in `run_tests()` behind the model. It asserts: the three runs alike (`_alike(result)`); `result["counts"] == [3, 0, 0]`; behind each tick the fast run's `[entered_alone, entered_open]` (pin the figures by a first run and write them as constants computed from the scene's lists where they can be); going into each build, each named cell of the first entry holds no portion the liquid does not own and each named cell of the second holds at least one (the model's `_beside_held`); and when the runs part, the message names the named cells that part by side and entry (the model's `_beside_parted` and `_beside_label`). The comment follows the model's form: what is held, the scene, the figures, the logs of Step 5 by name, and a `Break:` sentence.

- [ ] **Step 4: Run the suite.** `GODOT_SAFE_TIMEOUT=900 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd -- --suite=test_liquid_bridge_rest < /dev/null`, logged as `logs/task-2/rest-suite.log`: `Total: 44  Passed: 44  Failed: 0`, 0 WARNING lines, the wrapper's last line saying it met no script error.

- [ ] **Step 5: The mutation runs, in a scratch copy of your own** (`/private/tmp/claude-501/s/920716249564/scratchpad/terms/task-2-tree`: `git archive HEAD | tar -x -C <it>` in one command, the import in the next; your runner copies the checkout's `tests/unit/test_liquid_bridge_rest.gd` in before each run, applies one spec, runs the rest suite through the wrapper, restores, and compares the tree's three files with the checkout's). One run a spec, fourteen runs, logs `logs/task-2/mutation-<name>.log` and `logs/task-2/control-<name>.log`:
  - `overflow-left`, `overflow-right`, `overflow-above`, `overflow-below`, `escaped-left`, `escaped-above`: the new test's own `[FAIL]` line, naming that side's two cells (one of each entry), and the wrapper's last line saying it met no script error;
  - `escaped-right`: write down what the run shows. Expected: the wrapper calls it INVALID and the script error lines are the build's closing assertion, with the new scene's functions in a backtrace among them; if instead the run is valid, the new test must fail by its own line, and say so in the report;
  - each control: the new test's message says the three runs are alike (it may still fail on its pinned figures, since the law is changed: say which figures), and no script error.

  If a mutation's run shows the new test passing, the scene does not hold that side: go back to Step 2.

- [ ] **Step 6: A scene variant, in the scratch copy alone**: the entries of one first-entry cell and one second-entry cell swapped (the one keeps its air, the other is emptied), the condition and the laws unchanged. Log `logs/task-2/variant-swapped.log`. Expected: the new test fails naming those two cells by the held check, with the three runs alike.

- [ ] **Step 7: The whole unit suite**, in the checkout: `GODOT_SAFE_TIMEOUT=1500 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null`, logged as `logs/task-2/whole-suite.log`. Expected: `Total: 1157  Passed: 1157  Failed: 0`, 0 WARNING lines, the wrapper's last line saying it met no script error.

- [ ] **Step 8: The documents.**
  - `tests/unit/test_static_guards.gd`, the comment above `guard_in_place_copies_listed`: where it says what holds `_enter_overflow`'s and `_enter_escaped`'s tests, it now names the new test for an overflow entry entered in the cell on any one of the four sides of its own, and for an escaped entry entered in the cell left of or above its own (each when that cell's merge names a key; the logs by name, of this plan), keeps the crowd test and `rest_gas_painted_into_a_resting_cell` for what they were shown to hold, and says in one sentence each that an escaped entry entered right of or below its own cell ends in the build's closing assertion (the log of `escaped-right`; the controller's `logs/shift/rest-escaped-below.log`) and that the plain shifts end in an invalid run. Run `tests/godot_safe.sh ... -- --suite=test_static_guards` after the edit (log `logs/task-2/static-guards.log`, every test passing).
  - `tests/COVERAGE.md`: the new test's row; every sentence that says the entry condition's other two terms are held "for one change" or the like; the `Run:` line's total 1 157.
  - `docs/superpowers/specs/2026-12-28-pass-speed-design.md`, section 15: the sentence on what holds the entry condition.

- [ ] **Step 9: Commit**, by path, in two commits: the test (`tests/unit/test_liquid_bridge_rest.gd`), then the documents (`tests/unit/test_static_guards.gd`, `tests/COVERAGE.md`, the design). Messages `test(bridge): the direct entries beside a cell with an escaped or an overflow entry, three ways` and `docs(coverage): the entry condition's other two terms held on the sides of an entered cell`, each with a body of two or three sentences and the two attribution lines.
