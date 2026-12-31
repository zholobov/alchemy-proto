# The build's entry condition beside a sky cell: the plan's record

The working folder of the plan `docs/superpowers/plans/2026-12-30-entry-condition-beside-sky.md` (`.superpowers/sdd/2026-12-30-entry-condition-beside-sky/`, git-ignored), archived on 2026-12-31. The plan closes the one thing the pass-speed hygiene plan turned up and did not mend (`../2026-12-30-pass-speed-hygiene/README.md`, "small things left", item 1). The owner asked for it on 2026-12-30 at about 23:38: "push and continue with the hygiene gap".

## What is here

- `progress.md`: the ledger, with the controller's rulings E-R1 to E-R7.
- `task-1-review.md` and `task-1-fix1-recheck.md`: the task's review (Opus, high effort) and the fix round's scoped re-check (Sonnet, high effort), word for word.
- `2026-12-30-entry-condition-beside-sky.tar.xz`: every other file of the folder under the path it had there (the two review files above stand in this folder as plain files and are not packed twice; the manifest names where they stand): the ledger, the brief, the implementer's report and hand-backs, the two review packages, the logs (`logs/task-1/`, `logs/controller/`), and the mutation specs and tools (`scratch-tools/`). A document that names `logs/task-1/<name>` "of the plan `2026-12-30-entry-condition-beside-sky`" names a file of this archive. `_MANIFEST.tsv` inside it lists every file with its size and git blob hash.
- `pack_entry_condition_beside_sky.py.txt` and `pack-report.txt`: how the archive was made and proven (the script of the two earlier packs with the plan's name changed: every unpacked file's blob hash compared with the manifest's).

## The gap

`LiquidBridge._take` hands a merge portion out by the sky when its cell is a sky cell and into the world otherwise. The condition at the head of `LiquidBridge.build`'s two direct entries repeats that test (`mask == MASK_OPEN`), so a cell that passes it never reaches `_take`. The hygiene plan changed `_take`'s test in the product and in `ReferenceLiquidBridge`'s copy and left the condition. Widened to the cell under a sky cell, a test failed. Widened to the cell left of a sky cell, the whole unit suite passed 1153 of 1153.

The cause was the scenes, not the change: every scene of the rest suite laid its sky as a top row or as one cell, so no merge portion arrived in an open cell left of, right of or above a sky cell. The game's own vessel does lay such cells: `Vessel` makes the two side columns above the rim sky.

## What was done

One test, `rest_direct_entries_beside_a_sky_cell_three_ways` (`tests/unit/test_liquid_bridge_rest.gd`), and the sentences that spoke of the gap. Nothing under `src/` changed.

- **The scene.** A room of 10 by 8: the top row sky, rows 1 to 3 of both side columns sky (as the vessel's are above its rim), and two sky cells laid by hand in row 6. Eight named open cells, two on each side of a sky cell: left (8, 2) and (8, 3), right (1, 2) and (1, 3), below (3, 1) and (6, 1), above (3, 5) and (6, 5).
- **What arrives.** Water in every named cell and in all 16 sky cells, for three ticks. On each side one cell is emptied of its air and takes the build's first direct entry; the other keeps its air and takes the second.
- **What is compared.** The three runs the suite's three-way tests make (the product, the built run, the bridge as it was), by the suite's own comparison of every word.
- **What shows the scene is met.** The counts of the two direct entries, four and four behind each tick; the water out by the sky; and, going into every build, each named cell checked for what it holds (only liquid: the first entry; another portion: the second).

## What the logs show

Each run through `tests/godot_safe.sh`, each with the wrapper's "no script error", each on the final text of the test file (its sha256 at the head of the log).

| Change of `_take`'s sky test, the condition left | Before this plan | Now (`logs/task-1/mutation-<side>.log`) |
|---|---|---|
| widened to the cell left of a sky cell | rest suite 42 of 42; whole suite 1153 of 1153 | the new test fails, naming (8, 2) and (8, 3) |
| widened to the cell right of a sky cell | not run | the new test fails, naming (1, 2) and (1, 3); `rest_direct_paths_write_the_worlds_own_words` fails too |
| widened to the cell under a sky cell | the crowd test fails | the new test fails, naming (3, 1) and (6, 1); the crowd test fails too |
| widened to the cell above a sky cell | not run | the new test fails, naming (3, 5) and (6, 5) |

- **The controls** (`control-<side>.log`: the same change with the condition changed to agree): the three runs stand alike, and the new test fails on its own checks alone (three and three direct entries where four and four are pinned).
- **The swapped scene** (`fix1-swapped-scene.log`: one side's first cell keeps its air, another side's second cell is emptied): the counts still read four and four, and the test fails naming those two cells at every build.
- **The controller's own runs** (`logs/controller/`): the whole unit suite in a scratch copy with the left change, 1153 of 1154, the one failure the new test's (on `aa24dd7`); the rest suite with the left change on the final text, 42 of 43, the same; and the whole unit suite in the checkout on the head that was offered, `8a0971b`: **1154 of 1154**, no warning, no script error.

`git diff d57f5f9..8a0971b -- src` is empty. No Godot run crashed the engine (the count of crash reports stayed at 2, both older).

## How it was reviewed

One implementer (Opus, high effort), one reviewer (Opus, high effort): spec compliant, approved, no Critical, no Important, four Minor. The controller ruled two of them fixed at once (E-R5): which direct entry each cell takes was inferred and is now checked, and the scene's constants are written from its width. The same implementer made the fix (`c30e349`) with every log made again on the final text; a scoped re-check (Sonnet, high effort) found each addressed and nothing new. There was no separate whole-branch review (E-R6): the plan has one task, and its review read the whole code diff.

## The rulings, with the cost of each if wrong

| | What the controller decided | If wrong |
|---|---|---|
| E-R1 | The task ran on the owner's one line, with a one-task plan and no design document | One test and a few sentences to change or drop |
| E-R2 | The test covers the four sides of a sky cell and both direct entries, not the left side alone | Cells to take out of the scene |
| E-R3 | The branch is `feature/pass-speed-hygiene` again | A branch to rename |
| E-R4 | The plan's one wrong sentence corrected by the controller; the hygiene plan's archive left as it is | One sentence |
| E-R5 | Two Minor findings fixed in one round, not left | A check to take out |
| E-R6 | No separate whole-branch review | One review to run later, on a diff of about 250 lines |
| E-R7 | The controller corrected its own clause of `CLAUDE.md` (the forms item), which the new test made untrue | One clause to put back |

## Small things left

1. **What is still not held.** A change of `_take`'s test that acts only in a cell no scene of the rest suite lays (a cell two away from a sky cell, say) fails no test while the condition is left. The marker above the condition is what tells of the copy there. The guard's comment, `tests/COVERAGE.md`, the design's section 15 and `CLAUDE.md` say so.
2. **The two other tests the condition repeats.** `_enter_escaped`'s and `_enter_overflow`'s tests are held for the one change of each the hygiene plan tried; this plan did not widen them.
3. **One log of the hygiene plan's archive is an invalid run.** `logs/task-2/mutation-14c-condition-take-control.log` there is a run the wrapper called INVALID (an out-of-bounds read in the changed condition, 36 script error lines). No document cites it. This plan's `control-left.log` is the valid run of the same control.
4. **Three things the re-check named and the controller left**: the static guards' log carries no sha256 line (that suite does not run the new test); a line break inside one sentence of the test's comment; the held check does not read carried rows (the scene has none, and the pinned counts would catch one).

## The close

The finishing menu was put to the owner on 2026-12-31 at about 00:33 with the branch at `0189e3f`. The owner answered at about 01:08: "merge and push". The controller committed this section with the archive packed once more, fast-forwarded `experiment/blocky-grid` in the owner's worktree to that commit and pushed it. The unit suite was not run again for it: the merged head differs from `8a0971b`, the commit the suite read 1154 of 1154 on, in record documents under `docs/superpowers/sdd-records/` alone, and no test reads that folder. The working folder is deleted after the push, and the branch `feature/pass-speed-hygiene` is kept.
