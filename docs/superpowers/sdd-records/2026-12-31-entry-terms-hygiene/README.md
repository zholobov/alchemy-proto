# The entry condition's other two terms and the integration runner's result check: the plan's record

The working folder of the plan `docs/superpowers/plans/2026-12-31-entry-terms-hygiene.md` (`.superpowers/sdd/2026-12-31-entry-terms-hygiene/`, git-ignored), archived on 2026-12-31. The owner asked for it on 2026-12-31 at about 01:30: "start all three in parallel now", the third of three things the controller had said could start before the playtest of 2027-01-03 ("more test hygiene: widen the mutation checks for the other two tests the entry condition repeats, and give the integration runner the unit runner's two rules"). The other two run apart from this plan: the speed round on `feature/pass-speed-round-3`, and a measuring spike on per-cell marks for the powder pass.

Branch `feature/entry-terms-hygiene`, from `experiment/blocky-grid` at `0a534e6`. Nothing under `src/` changed; `CLAUDE.md` was not edited.

## What is here

- `progress.md`: the ledger, with the controller's rulings T-R1 to T-R12.
- `task-1-review.md`, `task-2-review.md` (Opus, high effort), `final-review.md` (the whole-branch review; Fable, high effort) and `final-fix-recheck.md` (the fix wave's scoped re-check; Sonnet, high effort), each word for word.
- `claude-md-suggested-wording.md`: the two wordings for `CLAUDE.md` that the work makes necessary, for the owner to apply or not.
- `2026-12-31-entry-terms-hygiene.tar.xz`: every other file of the folder under the path it had there (the files above stand in this folder as plain files and are not packed twice; the manifest names where they stand): the briefs, the implementers' and the fixer's reports and hand-backs, the review packages, and the logs: `logs/task-1/`, `logs/task-2/`, `logs/final-fix/` and `logs/controller/` (the controller's own runs, with their specs under `logs/controller/specs/` and their runners under `logs/controller/bin/`). **Every log a comment or a document of the repository cites "of the plan 2026-12-31-entry-terms-hygiene" is in this archive under the path cited.**
- `pack_entry_terms_hygiene.py.txt` and `pack-report.txt`: how the archive was made and proven (the script of the earlier packs with the plan's name changed: every unpacked file's blob hash compared with the manifest's).

## What was done

**Task 1, the integration runner's result check** (`7fe1998`). Of the unit runner's two rules only one has anything to apply to here: no file under `tests/integration` defines a `_test_...` function, so "lists every test" has no subject (ruling T-R2). The other one was missing: a `run_test` that handed back anything but a Dictionary holding `name`, `pass` and `msg` left the runner's print loop in a script error of its own, with no total and no quit, until the wrapper's limit. `run_integration_tests.gd` now passes every result through `checked`, which turns such a result into a failure named after the test's file. Two unit tests hold it: `integration_runner_checks_what_a_test_returns` (nine handed values) and `integration_runner_checks_every_return` (the runner's one call of `run_test` stands inside `checked(`).

**Task 2, the build's direct entries beside a cell with an escaped or an overflow entry** (`f723f88`, `fd3cc61`). The condition at the head of `LiquidBridge.build`'s two direct entries repeats three tests. The sky test got its hand-laid scene in the plan before this one. For the other two the controller first measured (below), found no silent hole, and found that four of the six clean changes were caught only by where a seeded random scene happens to lay its cells. One test was added, `rest_direct_entries_beside_an_entered_cell_three_ways`: a room of 11 by 8 with two cells that carry an overflow entry and two that carry an escaped entry, and fourteen named cells on their sides (the four sides of an overflow cell; left of, above and right of an escaped cell), on each side one cell taking the build's first direct entry and one the second.

## What the logs show

Each run through `tests/godot_safe.sh`.

**Before the test** (the controller's runs on `0a534e6`, the rest suite of 43 tests; `logs/controller/test_liquid_bridge_rest-<change>.log`): each change moves one entry function's test, in the product and in the reference, to the cell on one side when that cell's first merge slot names a key, and leaves the condition.

| Change | Before this plan | Now (`logs/task-2/mutation-<change>.log`, the suite of 44) |
|---|---|---|
| an overflow entry entered in the cell left of, right of, above or below its own | valid runs; the seeded crowd scene fails in each, and one more test in `-right` | the new test fails, naming that side's two cells and no other |
| an escaped entry entered in the cell left of or above its own | valid; the crowd scene fails, and one more test in `-left` | the new test fails, naming that side's two cells and two other cells |
| an escaped entry entered in the cell right of its own | RUN INVALID: the build's closing assertion that the escaped list is cell-ascending | the same: an invalid run, never a test's failure (`mutation-escaped-right.log`) |
| an escaped entry entered in the cell below its own | not run (the plan's table cited the opposite shift and said the change could not be written: the final review found both) | RUN INVALID by the same assertion, every one of its 35 `SCRIPT ERROR` lines (`logs/controller/head-test_liquid_bridge_rest-escaped-below.log`, run on `fd3cc61`) |

- **The controls** (`logs/task-2/control-<change>.log`: the same change with the condition changed to agree): in all seven the three runs stand alike (no step differing, no named cell parted) and the new test fails only on its pinned figures. A control changes the law itself, so other tests of the suite fail in it as well (one more in five of the seven, two more in `escaped-left`).
- **The swapped scene** (`logs/task-2/variant-swapped.log`): one side's first cell and another side's second cell swapped; the counts still read seven and seven, and the test fails naming those two cells.
- **A plain shift** of either entry function (the entries of the cell on one side and nothing else) ends in an invalid run in all eight (`logs/controller/shift/`), by the closing assertion or, for an overflow entry, by the twin's own assertion. The shift specs and logs are named after the cell whose entries the function reads, not the side the entry lands on.
- **The runner** (`logs/task-1/`): before the change a `run_test` handing back an empty Dictionary gave two script errors, no `Total:` line and the wrapper's stop at 180 s; after it, a `[FAIL]` line named after the file, `Total: 12  Passed: 0  Failed: 1  Skipped: 11` and the run over in seconds. The headless run is unchanged (`Total: 12  Passed: 1  Failed: 0  Skipped: 11`). Three mutations of `checked` each fail their named test. A real script error inside a `run_test`, at its head and behind an `await` (`logs/controller/script-error-*.log`): the runner receives an empty Dictionary, prints the failure, reaches its total, and the wrapper calls the run invalid.

**The controller's closing runs on `14a0921`, the head that was offered** (`logs/controller/`):

| Run | Result |
|---|---|
| the integration runner, windowed, Vulkan (`integration-vulkan.log`, 03:22 to 03:30) | `Total: 12  Passed: 12  Failed: 0  Skipped: 0`, no script error, no warning |
| the same, Metal (`integration-metal.log`, 03:30 to 03:36) | `Total: 12  Passed: 12  Failed: 0  Skipped: 0`, no script error; one `WARNING: Never signaled fence.`, the Metal line the earlier records hold (a decision held for the playtest) |
| the whole unit suite, headless (`whole-suite-14a0921.log`) | `Total: 1157  Passed: 1157  Failed: 0`, no warning, no script error (03:38 to 03:43, load 2.4) |

The twelve names and statuses are those of the last windowed record. `git diff 0a534e6..14a0921 -- src CLAUDE.md` is empty. No Godot run crashed the engine (the count of crash reports stayed at 2, both older).

## How it was reviewed

- Task 1: one implementer and one reviewer (both Opus, high effort): approved, four Minor, one claim the reviewer could not check (what a `run_test` that met a script error hands back), which the controller settled with two runs.
- Task 2: one implementer and one reviewer (both Opus, high effort): approved, five Minor, two sentences that said more than a log showed.
- The whole branch (Fable, high effort): ready to merge with fixes. One Important finding, the controller's own: the plan's table cited the wrong log for "an escaped entry entered below its own cell" and said the guarded change could not be written. The controller ran it (the last row of the table above). Six Minor, and the ten parked findings triaged.
- One fix wave (Sonnet, high effort; `ee0cf15`, `14a0921`): wording alone. The four script files it touched are byte-equal to `fd3cc61` with comment lines taken out. One scoped re-check (Sonnet, high effort): all findings fixed, approved, two Minor left.

## The rulings, with the cost of each if wrong

| | What the controller decided | If wrong |
|---|---|---|
| T-R1 | A two-task plan on the owner's line, no design document | The plan is the only document |
| T-R2 | Only the result check is given to the integration runner; "lists every test" has no subject there | A later convention of `_test_...` functions in integration files would need the rule then |
| T-R3 | The plan committed with Task 1 written and Task 2's text to follow the measurement | Task 2's text arrives late |
| T-R4 | The runner's loop appends `checked(await script.run_test(self), path)` with no variable | Nothing |
| T-R5 | Task 2 built though no silent hole was found | One test more than was needed |
| T-R6 | Two sentences that said more than a log showed went to the fix wave as wording, with no run | Two sentences stay reasoning and say so |
| T-R7 | The test reads the world as each build left it, by an inner class of the test file | "One class per file" bent once more in a test file |
| T-R8 | Three helpers that repeat the sky test's are left as copies | About 65 lines stand twice in a test file |
| T-R9 | The one fix wave is text alone | The closing runs would show a break at once |
| T-R10 | Left as they are: the text test's loose match, `checked` reading keys and not types, the copied helpers, the nine handed values holding no well-formed failure | Each is one small test change with its mutation |
| T-R11 | One more place of the same sentence taken into the same wave before its re-check | One comment line more in the wave's diff |
| T-R12 | The re-check's two Minor stay (no second wave) | One clause in three places |

## Small things left

1. **What is still not held.** A change of an entry function's test that acts only in a cell no scene of the rest suite lays fails no test while the condition is left; the marker above the condition is what tells of the copy there. An escaped entry entered right of or below its own cell ends in the build's closing assertion, which is an invalid run under `-d` and nothing at all in a build with assertions compiled out.
2. **`checked` reads the keys, not the types of their values**, in both runners: a result with `"pass": "false"` would read as a pass. All twelve integration tests hand back a bool today. If wanted: `r["pass"] is bool` in both runners together.
3. **A `run_test` that cannot be called or never returns** is not `checked`'s to see: the wrapper stops such a run, which is never green.
4. **The plan's Goal** says "every change ... that can be made without a script error"; the documents rightly say "the changes tried".
5. **Left by the rulings above**: the copied helpers (T-R8); the text test's `rfind("checked(")` also matches a name ending in `checked(`; the phrase "the branch's head after the final review" names no commit in three places (it is `fd3cc61`); two comment lines wrapped short.
6. **One log of the earlier hygiene plan's archive is an invalid run**: its mutation 16 (4 script error lines). No document cites it.
7. **The rest suite's harness sets one seam by name** (`dress()`'s `set("_never_rests", true)`), which would do nothing in silence if the member were renamed; older than this plan.
8. **`CLAUDE.md`**: one clause of the forms item was out of date (`claude-md-suggested-wording.md`, item 1); the owner had it applied on 2026-12-31. The speed round's worktree carries the old clause until that branch takes this one's base. Item 2 of that file, an optional sentence, is not applied.

## The close

The finishing menu was put to the owner on 2026-12-31 at about 03:50 with the branch at `b4c7ffb`. The owner's answer at about 04:35: "merge and push". The branch was fast-forwarded into `experiment/blocky-grid` and that branch pushed, after the whole unit suite on the commit merged. The whole unit suite on the commit merged, `b589c3d` (`logs/controller/whole-suite-b589c3d.log` in the archive): `Total: 1157  Passed: 1157  Failed: 0`, no warning, no script error; the remote branch then read `b589c3d`. The owner's answer on the wording at about 05:30: "apply wording". Item 1 was applied to `CLAUDE.md` in the commit that holds this sentence, on the feature branch, behind the merge.
