# The working folders of the liquids plan and the settling plan, as archived

Date: 2026-12-28. The owner's word on the two plan working folders and the nine scratch worktrees was "delete if safe" (the liquids ledger's ruling R483). This folder is what makes the deletion safe: everything that existed only there is here, packed.

The two folders were git-ignored scratch of the plans' execution (subagent-driven development):

- `.superpowers/sdd/2026-11-02-liquids-integer-solver/` (plan `docs/superpowers/plans/2026-11-02-liquids-integer-solver.md`)
- `.superpowers/sdd/2026-11-23-liquid-settling/` (plan `docs/superpowers/plans/2026-11-23-liquid-settling.md`)

Each held the plan's ledger (`progress.md`: every dispatch, hand-back, gate and ruling), every task's brief, report and review, the review packages, the probes and scripts of the seats, and their logs.

## What is here

| File | What it is |
|---|---|
| `2026-11-02-liquids-integer-solver/progress.md` | the liquids plan's ledger, as a plain file (rulings R1 on; the last lines are of 2026-12-28) |
| `2026-11-23-liquid-settling/progress.md` | the settling plan's ledger, as a plain file |
| `2026-11-02-liquids-integer-solver.tar.xz` | every file of the liquids folder whose bytes were not already in the tree |
| `2026-11-23-liquid-settling.tar.xz` | the same for the settling folder |
| `scratch-worktrees.tar.xz` | what the nine scratch worktrees of the spikes and checks held that was nowhere else |
| `pack-report.txt` | each archive's size, SHA-256 and counts, as the packing printed them |
| `inventory-summary.txt` | the inventory the decision was taken on: files and megabytes by kind, in the tree or not; the citations; the worktrees |
| `inventory.py.txt`, `pack_final.py.txt` | the two scripts (read-only on the folders; the second proves each archive by unpacking it) |

## How to read a path the tree's documents cite

The committed documents cite files of the two folders by path (82 distinct paths when the inventory was taken) and far more often by bare name (`task-22b-review-src.md`, `task-F10-review.md`). A path `.superpowers/sdd/<plan>/X` now reads:

1. `docs/superpowers/sdd-records/<plan>/progress.md` when X is `progress.md`;
2. else the file `X` inside `<plan>.tar.xz`;
3. else, when the archive does not hold it, the tree itself: the archive's `_MANIFEST.tsv` lists every file the folder held (path, size in bytes, git blob hash, and the tree's path where a file with the same bytes was when the archive was made). A file with a tree path in the fourth column was already committed and was not packed again.

To unpack one archive: `mkdir -p /tmp/sdd && tar -xJf docs/superpowers/sdd-records/<plan>.tar.xz -C /tmp/sdd`.

## What was left out

Compiled Python alone (`.pyc`: 8 files of the liquids folder, 5 of the settling folder). The review packages (`review-<base>..<head>.diff`: the commit list, the stat and the diff of a range) are regenerable from git and are packed all the same.

## The scratch worktrees

Nine git worktrees under the session's scratch folder held the spikes' and checks' switched sources: `a3dev`, `a3rec` (amendment 3's development and its record), `chk7` to `chk11` and `spike5` (the settling spikes and their checks), `f7s33` (task F7's S33 runs). Each stood detached on a commit that is an ancestor of the branch (`079f573`, `f59402d`, `3ef76bf`), so none held a commit of its own. `scratch-worktrees.tar.xz` holds, for each: `HEAD.txt` (its commit), `status.txt` (`git status --porcelain -uall` as it stood), `worktree.patch` (`git diff --binary HEAD`: its changed tracked files) and `untracked/` (its untracked files whose bytes were neither in the tree nor in a working folder). To stand one up again: check out the commit of `HEAD.txt` in a new worktree, apply `worktree.patch`, copy `untracked/` over it. What the worktrees measured is recorded under `tests/perf/liquids/settling_spikes/` and `tests/perf/liquids/settling/`.

## How the archives were proven

`pack_final.py` unpacked each archive into a scratch directory and compared the git blob hash of every unpacked file with the inventory's hash of the file it was packed from: none missing, none unexpected, none differing (the three "expected, unpacked" lines of `pack-report.txt`). After the commit, each committed archive was compared byte for byte with the one that was proven, and only then were the folders deleted and the worktrees removed.

## The pass-speed plan's working folder (added 2026-12-28)

`.superpowers/sdd/2026-12-28-pass-speed/` was the git-ignored working folder of the plan `docs/superpowers/plans/2026-12-28-pass-speed.md` (design `docs/superpowers/specs/2026-12-28-pass-speed-design.md`; branch `feature/pass-speed`, the commits from `40d9f59` to the one that added this section). It is archived by the owner's standing rule that a plan's records are moved into the repository before its working folder is deleted. Unlike the two folders above, all of it is inside one folder:

| File | What it is |
|---|---|
| `2026-12-28-pass-speed/progress.md` | the plan's ledger, as a plain file: every dispatch, hand-back, gate, check and ruling (PS-R1 to PS-R24); its last entry says what followed it |
| `2026-12-28-pass-speed/2026-12-28-pass-speed.tar.xz` | every file of the folder whose bytes were not already in the tree (302 files, 17.6 MB unpacked: the briefs, reports and reviews of every task, the final review, the fix wave's brief, report and re-review, the review packages, the seats' notes, the controller's checks and the logs), with `_MANIFEST.tsv` |
| `2026-12-28-pass-speed/pack-report.txt` | the archive's size, SHA-256 and counts, as the packing printed them |
| `2026-12-28-pass-speed/pack_pass_speed.py.txt` | the packing script (read-only on the folder; it proves the archive by unpacking it) |

A path `.superpowers/sdd/2026-12-28-pass-speed/X`, and a path the tree's documents give as of "the plan's workspace", "the plan's working folder" or "the plan's records" (`logs/task-<N>/...`, `logs/final-fix/...`, `controller-checks/...`), reads: `2026-12-28-pass-speed/progress.md` when X is `progress.md`; else the file X inside the archive; else the tree itself, by the fourth column of `_MANIFEST.tsv`, as above. To unpack: `mkdir -p /tmp/sdd && tar -xJf docs/superpowers/sdd-records/2026-12-28-pass-speed/2026-12-28-pass-speed.tar.xz -C /tmp/sdd`.

Proven as the two above were: the script unpacked the archive into a scratch directory and compared the git blob hash of each of the 302 unpacked files with the hash of the file it was packed from (none missing, none unexpected, none differing; `pack-report.txt`), and after the commit the committed archive was compared byte for byte with the proven one before the folder was deleted. Nothing was left out: the folder held no compiled Python. The ledger is in the archive too, with the same bytes as the plain file.

Three slips stand in the archived files as they were written; each is corrected in the ledger and in the tree:

- The controller's dispatch of Task 8 named "the soak's scenes that the W4 mutation fails" as what holds the writers' marks. That mutation takes out no mark. `tests/COVERAGE.md` row 5.4 was corrected in `108ceb7`, and what holds the marks is shown by the controller's check (`controller-checks/final-marks-check-summary.txt`: with a writer's marks made no-ops, tests fail for each of the eight writers).
- The ledger's entry of 16:18 and the first form of the record gave rule W1's search at rest as the cost of gate M2's first miss. The parts place the difference in the powder pass; that the search was the cost was read off the code, not timed. The record was corrected in `6d6a0d7`.
- `final-fix-brief.md` places the record's sentence on the order of the parts at `REPORT.md:185`; it stood at line 188.

## Round 2 of the pass-speed plan: its working folder (added 2026-12-30)

`.superpowers/sdd/2026-12-28-pass-speed-round-2/` was the git-ignored working folder of the plan `docs/superpowers/plans/2026-12-28-pass-speed-round-2.md` (design `docs/superpowers/specs/2026-12-28-pass-speed-design.md`, sections 9 and 15; branch `feature/pass-speed`, the commits from `4b7826c` to the one that added this section). It is archived by the owner's standing rule that a plan's records are moved into the repository before its working folder is deleted. All of it is inside the folder `2026-12-28-pass-speed-round-2/`:

| File | What it is |
|---|---|
| `progress.md` | the plan's ledger, as a plain file: every dispatch, hand-back, gate, check and ruling (PS2-R1 to PS2-R25 and the lines that begin `Ruling:`); its last entry says what followed it |
| `rulings-for-the-owner.md` | the rulings the controller made on the owner's behalf, in the ledger's order, each with what it costs if wrong, and the slips of process |
| `final-review.md` | the final whole-branch review of `4b7826c..43da042`, as the reviewer wrote it (its fix wave's brief, report and re-review are in the archive: `final-fix-brief.md`, `final-fix-report.md`, `final-rereview.md`) |
| `claude-md-item-differences.md` | the `CLAUDE.md` item on the forms F1 to F9 as the owner confirmed it, the seven places where it differs from the tree, and a wording that is exact (the controller's proposal; applied to `CLAUDE.md` on 2026-12-30 on the owner's word, one phrase changed, as the file's last section says) |
| `2026-12-28-pass-speed-round-2.tar.xz` | every file of the folder whose bytes were not already in the tree (13,234 files, 319.3 MB unpacked: the briefs, dispatches, reports and reviews of every task, the final review, the fix wave's brief, report and re-review, the review packages, the controller's notes and checks, and the logs, the mutation logs of every form among them), with `_MANIFEST.tsv` |
| `pack-report.txt` | the archive's size, SHA-256 and counts, as the packing printed them |
| `pack_pass_speed_round_2.py.txt` | the packing script (round 1's, the folder's name changed; read-only on the folder; it proves the archive by unpacking it) |
| `README.md` | two paragraphs that point here |
| `owner-answers-2026-12-28.md` | the owner's four answers that started the round (added when they were given) |
| `owner-answers-2026-12-30.md` | the owner's two answers at the round's close ("merge"; "for the other questions do your recommendations"), how each was read, and what was done on them |
| `merge-run-ac2815d.tar.xz` | the four logs of the run made on a scratch copy of the head before the merge (times, import, unit suite, headless integration runner) |
| `sand-block/` | the examination of the painted sand block that does not come to rest (the owner's answer 4; added when it was made) |

A path `.superpowers/sdd/2026-12-28-pass-speed-round-2/X`, and a path the tree's documents, tests' comments and coverage rows give as of "the plan's working folder", "the round's ledger" or "the round's records" (`logs/task-<n>/...`, `logs/task-<n>/mutation-<n>-<row>.log`, `task-<n>-report.md`), reads: `2026-12-28-pass-speed-round-2/progress.md` when X is `progress.md`; else the file X inside the archive; else the tree itself, by the fourth column of `_MANIFEST.tsv`, as above. To unpack: `mkdir -p /tmp/sdd && tar -xJf docs/superpowers/sdd-records/2026-12-28-pass-speed-round-2/2026-12-28-pass-speed-round-2.tar.xz -C /tmp/sdd` (about 319.3 MB).

Proven as the others were: the script unpacked the archive into a scratch directory and compared the git blob hash of each of the 13,234 unpacked files with the hash of the file it was packed from (none missing, none unexpected, none differing; `pack-report.txt`), and after the commit the committed archive was compared byte for byte with the proven one before the folder was deleted. Nothing was left out: the folder held no compiled Python. The ledger, the final review and the two notes are in the archive too, with the same bytes as the plain files.

What stands in the archived files as it was written:

- The task reports and their logs are archived as they stand. Where a task review found a report, a proof in a report's table or a log's head inexact, the ledger says so in a line marked `minor (deferred)` (lines 111, 218 to 221, 248, 251, 266, 267, 269, 274, 303 to 305, 311 and 352); the final review left those as they are, and the tree's documents and comments were corrected instead. The row line 221 asks for was run by the controller during the final review and is seen (`logs/final-review/controller-row-221.log`).
- The controller's dispatch of Task 3 asked for markers that named a class under `tests/`, against its own ruling PS2-R6; ruling PS2-R19 set it right and the task's fix round changed the markers (`rulings-for-the-owner.md`, ruling 21).
- The plan's totals from Task 4 on are one less than what was built (ruling PS2-R20: `gas_diffusion_one_way_pair` is a test of its own): the suite stood at 1150 at the round's end where the plan says 1149.
