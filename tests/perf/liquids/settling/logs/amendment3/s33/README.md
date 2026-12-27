# S33's divisions and its refusals by the flight test, over the probe's sets (amendment 3's plan, Task F7; risk 56)

The tree's probe prints the settle tally's counts in its rows (`waits`, `passes_closed`, `books_bad`, `transfers`, `exchanges_made`) but not S33's two (`LiqSettleTally.lone_splits`, the divisions S33 made; `lone_flight`, the particles its flight test alone refused, every other condition of S33 met; both fed by `LiqMergeSplit.run` at every boundary and summed over the run), and no log of the record carried them. So they were read in a scratch copy of the tree, as the plan's constraints allow (a git worktree outside the repository, nothing committed from it).

## The scratch copy

`git worktree add --detach <scratchpad>/f7s33 3ef76bf`, with Task F7's change to the probe, the runner and the new unit test applied, and one line more: the probe's `_counts` returns the two keys besides the others. `scratch_copy.diff.txt` is that copy's `git diff` against `3ef76bf`, the tracked files' alone: the tree's change to the probe and the runner in this commit plus the `_counts` hunk, marked "Task F7's scratch copy alone". It lacks the new unit test, which was untracked in the copy (`tests/unit/test_settling_args.gd`, the same file as commit `e48cb65`'s) and changes no run. Imported headless, no error line.

## What ran

In the scratch copy, `SETTLING_JOBS=<1 or 2> SETTLING_TIMEOUT=10800 timeout 14000 tests/perf/liquids/settling/run_arm.sh s33 <jobs>` four times (the probe's defaults, headless, no `-d`, `< /dev/null`), 2026-12-27 00:05 to 02:14, two to five Godot processes at once beside the record's other runs; every set of the probe and every box of the width and sink sets, `pours2`'s two scenes, but `width:vessel` (9 446 s in H9's run; its figures are the vessel's, `w:bowl:96:72`'s) and the runner's scenes (the runner prints no row counts). `queue.txt`: 47 jobs, all status 0, none cut; no script error line in any log.

## What it shows

- `rows_whole.txt` (from `logs/amendment3/`: `python3 h9/rows_whole.py.txt s33 h9`): the scratch copy's 200 rows against H9's record: no key differs in any row; the rows carry `lone_splits` and `lone_flight` besides (186 rows: the eruption's two and the sliver set's twelve carry no tally counts, the sliver set running the settle stage alone and the eruption its own form), and lack only `width:vessel`, not run. The two counts change nothing else.
- `counts.txt` (from `logs/amendment3/`: `python3 s33/lone_counts.py.txt s33 h9/rows_whole.py.txt`): the two counts by set: 12 837 divisions in 97 rows, 33 213 refusals by the flight test in 77 rows. The most of each by scene: divisions 1 489 in `pour2:wm`, 1 165 in `odd:three`, 939 in `pour2:mw`, 468 in `game:poured`; refusals 8 891 in `pour2:mw`, 7 766 in `pour2:wm`, 4 013 in `odd:three`, 3 922 in `pour:Mercury`, 3 909 in `pour:Water`. No division and no refusal in `heap`, `pockets` (20 ticks), `rows`, `sink`, `slack`, `trap`.
