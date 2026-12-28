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
