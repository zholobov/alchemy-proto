# The pass-speed hygiene plan: its records

The working folder of the plan `docs/superpowers/plans/2026-12-30-pass-speed-hygiene.md` (`.superpowers/sdd/2026-12-30-pass-speed-hygiene/`, git-ignored), archived on 2026-12-30. The plan is item 5 of the work before the playtest (`../2026-12-30-before-playtest/README.md`): the four small candidates the pass-speed work's final review left open, none of which changes a result. It ran on the branch `feature/pass-speed-hygiene`, made from `experiment/blocky-grid` at `95a7d50`. Whether the branch is merged is the owner's to say.

## What is here

- `progress.md`: the plan's ledger as a plain file: the pre-flight scan, every dispatch and return with its clock time, the controller's own checks, the rulings H-R1 to H-R9, every minor finding and what became of it.
- `rulings-for-the-owner.md`: the decisions the controller took on the owner's behalf, each with what it costs if wrong.
- `claude-md-suggested-wording.md`: four places where `CLAUDE.md` is now narrower than the code or silent, each with an exact wording. The plan did not edit `CLAUDE.md`; the wordings were applied afterwards on the owner's word, and the file's head says how.
- `final-review.md`: the final whole-branch review, word for word. `final-fix-rereview.md`: the one scoped re-review of its fix wave, word for word.
- `2026-12-30-pass-speed-hygiene.tar.xz`: every other file of the folder, under the path it had there. A document that names `logs/task-<N>/<name>`, `logs/final-review/<name>`, `logs/final-fix/<name>` or `logs/final-evidence/<name>` "of the hygiene plan" names a file of this archive under that path. It also holds each task's brief (`task-<N>-brief.md`), report, hand-backs and review, the fix wave's report, the review packages (`review-*.diff`, `final-review-*.diff`), `project-rules.md` and `global-constraints.md`. Five files of the folder are not in it, because their bytes already stand in the repository's tree: the three files of hash lines (`logs/task-2/step6-hashes.txt`, `logs/task-2/ext-step6-hashes.txt`, `logs/final-fix/hashes.txt`), each byte-equal to `tests/perf/passes/gates/round-2/logs/e4-hashes-head.txt`, and, since the pack made at the close, `final-review.md` and `final-fix-rereview.md`, which stand beside the archive as the plain files named above; the archive's `_MANIFEST.tsv` names every file of the folder with its size and git blob hash, and for those five the tree's path.
- `pack_pass_speed_hygiene.py.txt` and `pack-report.txt`: how the archive was made and proven (the method of the two earlier plans' packs: every file whose bytes are not already in the repository's tree is packed with a manifest of the whole folder, the archive is unpacked into a scratch directory, and every unpacked file's git blob hash is compared with the manifest's).

## What the plan did

| Task | Commits | What stands now |
|---|---|---|
| 1. The unit runner's two silent roads | `6302669` | `tests/unit/run_unit_tests.gd` fails a suite whose `run_tests()` returns an empty Array, and a suite that defines a `_test_...` function it does not list. Two tests added (`unit_runner_unlisted_tests`, `unit_runner_every_suite_lists_its_tests`); all 79 suites pass the rule. |
| 2. Markers on the older copies of law text | `0838698`, `427fe87` | 48 comment lines `# In place: <Class>.<function>` in `src/cells/gas_field.gd` and `src/cells/liquid_bridge.gd` (the plan named three places; ruling H-R5 extended it to every copy found in the same functions). Each has a logged mutation run in which a test fails. |
| 3. A mistyped marker fails a guard | `5d31c4c` | `guard_in_place_no_near_miss`: a line that looks like a marker and is not one (`# in place:`, `#In place:`, `## In place:`, a marker behind code) fails. The tree holds none. |
| 4. The paint probe | `9271144`, `87de55c` | `tests/perf/passes/paint_probe.gd`, its run of record under `tests/perf/passes/gates/paint-probe/`, and section (8) of `tests/perf/passes/REPORT.md`: the two figures round 2 left unmeasured. |
| 5. The coverage audit | `a22563e` | 13 sentences corrected across the coverage file, the guard's comments, the record and the design; 5 left standing with reasons. |
| The final review's fix wave | `ec65703`, `d55dd8a`, `d2e54b7` | One owed marker (`_drop_liquid`'s walk, `liquid_fine_mass`); the texts on what holds the build's entry condition say what the logs show; the record names its logs. `d2e54b7` is the controller's own one-clause correction (ruling H-R9). |

The state at the head `d2e54b7`, each figure read by the controller from a log:

- **Every result identical.** `git diff 95a7d50..d2e54b7 -- src` is 49 added lines, each `# In place: <Class>.<function>`, and no removed line. The sixteen hash lines of the bridge and idle probes equal `tests/perf/passes/spike-1/hashes/h_base.txt` (`logs/final-fix/hashes.txt`). No `.tres`, no golden, no pinned figure changed. `project.godot` is in no commit.
- **The unit suite: 1153 of 1153** (1150 at the plan's start), no warning, no script error, the wrapper's "no script error": run by the controller in the checkout on this head, 20:32 to 20:37 (`logs/final-evidence/whole-suite-at-offered-head.log`), and by the fix wave at `d55dd8a` (`logs/final-fix/whole-suite.log`).
- **152 markers** under `src/cells`, the number of entries of `IN_PLACE_COPIES` (103 at the plan's start): 104 in the forms, 48 in four places outside them.
- **The probe's figures** (medians of three runs in one process each, forms against the references they replaced; the state hashes equal in every run): the powder pass 3.355 against 4.327 ms over a painted stroke's paint ticks (0.78) and 6.493 against 8.102 after (0.80); 3.911 against 5.101 and 4.593 against 5.686 in a pour (0.77, 0.80); the tick's `total` in the stroke's paint ticks 12.840 against 22.101 ms (0.58); the paint's displacement 81.5 against 128.7 microseconds a blob in the stroke (0.63) and 37.1 against 47.5 in the pour (0.78). `tests/perf/passes/REPORT.md`, section (8), has each with its log.

## How it was reviewed

One implementer a task (Opus, high effort) and one task reviewer (Opus, high effort); Task 4 had one fix round (a spread written as 3.4 percent where the logs give 3.3) with a scoped re-review (Sonnet, high effort). The final whole-branch review (Fable, high effort): ready to merge with fixes, no Critical, three Important (one the controller's: this archive). One fix agent, one scoped re-review: every finding addressed, no new Critical or Important.

The controller's own evidence runs, all in scratch copies of the tree (never the checkout), each through the wrapper: Task 1's two mutations the task had not run again; Task 3's two breaks on the committed text; the committed probe once (hashes and counts equal the committed log's); the whole unit suite with one of Task 2's mutations (below); the guard's break with a marker added.

## Small things left (none blocks the branch; none is built)

1. **The build's entry condition is held for three chosen changes, and a fourth passes every unit test.** With `LiquidBridge._take`'s sky test widened to the cell left of a sky cell (in the product and in `ReferenceLiquidBridge`) and the condition at the head of the build's direct entries left as it is, the whole unit suite reads 1153 of 1153 (`logs/final-evidence/whole-suite-mutation-14.log`). No scene lays liquid in such a cell on the build's direct entry, so there the marker alone tells of the copy. A scene that does would hold it. The committed texts say "fails no test of the rest suite", which is true and narrower than what this run shows.
2. **`unlisted_tests` counts a mention, not a listing**: a `_test_x(` inside a string of `run_tests`'s body, or a call whose result is not returned, passes; a suite that inherits `run_tests` or builds its list in a helper would fail loudly. No suite does either today. With it: no fixture with `run_tests` as the file's last function or an indented definition.
3. **`in_place_near_misses` takes a line's first `#`**, even inside a string literal; and `# In  place:` (two blanks) or `# In place -` (no colon) are outside its rule.
4. **`FixedMath.mul_div` written out in place carries no marker** (`GasField.refresh_list`, `HeatPass._conduct_chunk`, `GasPooling._remove_surplus`, `GasPooling._deliver_fast`): the guard's comment says so. Its parenthesis for `HeatPass._conduct_chunk` names the conductivity and leaves out the clamp written out in the same function (`heat_pass.gd:382`): the fix wave's re-review, one Minor, left open.
5. **The integration runner has neither of the unit runner's two new rules.**
6. **The probe**: `--only=<a name that is no scene>` runs nothing and quits 0 without a word; its `_us` "median" is the upper middle value of an even count (no figure of record uses it); with a scene's hashes differing the displacement's ratio is still printed (it rests on its own equality line); the takes' order is the same in every run, so an effect of the order is not ruled out (the record says so); `tests/COVERAGE.md` has no row for it.
7. **"The sixteen hashes" are thirteen hashes on sixteen lines** (three lines of the idle probe read "tick " with no hash). The comparison is sound; the wording predates this plan.
8. **`CLAUDE.md`**: `claude-md-suggested-wording.md`. Closed on 2026-12-30: the owner said "yes apply" and the four wordings are in `CLAUDE.md`.
9. **The sand design draft and the record name two figures for the painted stroke's tick** (14.7 ms awake in the draft, 17.764 ms over the first ticks after the paint in section (8)): different windows of one scene; neither text names the other.

## The owner's answer and the merge

On 2026-12-30 at about 23:22 the owner answered the finishing menu with `1`: merge back to `experiment/blocky-grid` locally. The controller ran the whole unit suite once more in the checkout on `421f054`, the head that was offered (23:23 to 23:28: 1153 of 1153, no warning, no script error, the wrapper's "no script error"; `logs/final-evidence/whole-suite-before-the-merge.log`), and then committed this section with the archive packed once more. That commit is the one `experiment/blocky-grid` is fast-forwarded to in the owner's worktree; it differs from `421f054` in documents of this folder and of `../2026-12-30-before-playtest/` alone. Nothing is pushed. The working folder is deleted after the fast-forward, and the branch `feature/pass-speed-hygiene` is kept.

