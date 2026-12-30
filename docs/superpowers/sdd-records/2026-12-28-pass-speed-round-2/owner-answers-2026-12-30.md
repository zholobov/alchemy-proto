# The owner's answers of 2026-12-30 at the close of round 2 of the pass-speed work

Asked by the controller on 2026-12-30 at about 11:10, in the final report of
round 2 (the branch `feature/pass-speed` at `ac2815d`, 31 commits on `4b7826c`,
where `experiment/blocky-grid` stood). Answered by the owner the same day in two
messages; the clock read 12:05 when the first was taken up and 12:08 when the
second was.

## The questions, as asked

1. **Merge and playtest build.** I recommend merging locally, so the Jan 3 build
   gets the faster tick.
2. **The `CLAUDE.md` item on the forms.** Seven of its statements are not exactly
   true of the tree; none sends a writer wrong. `claude-md-item-differences.md`
   in the records folder has the table and an exact wording. Take it, change it,
   or leave the item?
3. **Identity only on states a tick can reach.** This would let three dead
   branches of the build go. I recommend leaving it: they become live when
   dissolution gets a law.
4. **A third round.** I recommend deciding after the playtest.
5. **Small candidates, none built.** Markers on the three unmarked copies, a
   check for a mistyped marker, a probe that paints powder, and the unit
   runner's two silent roads (an empty result list; a test written but not
   listed).
6. **Still open from before.** Leave the painted sand block's behaviour for the
   playtest, or draft a remedy now? I recommend leaving it.

And the menu of the finishing step:

1. Merge back to `experiment/blocky-grid` locally
2. Push and create a Pull Request
3. Keep the branch as-is (I'll handle it later)

closed by: "Do you want me to merge `feature/pass-speed` into
`experiment/blocky-grid` locally (a fast-forward in your worktree
`gd-alchemy-proto-manual`, nothing pushed), push the branch and open a pull
request, or keep the branch as it is?"

## The answers, word for word

> merge

> for the other questions do your recommendations

## How the controller read them, question by question

1. "merge" is the menu's first line and question 1: `feature/pass-speed` is
   merged into `experiment/blocky-grid` locally, and round 2 is in the tree the
   build of the playtest of 2027-01-03 is made from. Nothing is pushed.
2. The report gave no "I recommend" on this question; it pointed at a wording
   the controller had proposed. The controller's recommendation is that
   proposal, so it replaced the item in `CLAUDE.md`. Each of its statements was
   first checked against the head by script, and one phrase was found inexact
   and changed: the pattern for the differentials' names also matched one scene
   of the soak. `claude-md-item-differences.md`, last section, has the phrase
   before and after and what was checked.
3. Left, as recommended. The three branches of the build that act on no state a
   tick reaches stay as built, and every form stays identical to its reference
   on every state, reachable or not.
4. No third round is begun. The question is put again after the playtest, with
   what is left of the moving tick (gas 17.6 ms, the bridge's build 8.2 ms,
   heat 4.6 ms, the apply 1.7 ms, powder 0.6 ms of 33.5 ms).
5. The report gave no recommendation on this question, so the controller states
   one here and acts on it: none of the four is built now. None changes a
   result and none protects anything before the next change to the cell world,
   and no such change is planned before the playtest. They are held as the
   first tasks of whatever is built after it: the unit runner's two silent
   roads first (they protect every test written later), then the markers on
   the three unmarked places with a holder for the build's entry condition,
   then the check for a mistyped marker. The powder scene's figure is measured
   before the question of a third round is put, since it bears on that answer.
   If the owner wants them built in the days before the playtest, that is a
   word away.
6. Left, as recommended. The sand's law is not touched before the playtest;
   the question of a remedy is put again after it
   (`sand-block/` in this folder holds the examination).

## What the answers set in motion

1. Before the merge, the tree to be merged was run once more, on a scratch copy
   of `ac2815d` made with `git archive` and imported, each run through the
   copy's `tests/godot_safe.sh` (12:06:08 to 12:11:34, loads 2.2 to 2.8): the whole unit suite
   `Total: 1150  Passed: 1150  Failed: 0`, no line with WARNING, SCRIPT ERROR, [FAIL] or PARTIAL RUN, the wrapper's last line
   `godot_safe: no script error (Godot's exit status 0).`, 325 s; the integration runner headless
   `Total: 12  Passed: 1  Failed: 0  Skipped: 11`, the wrapper's last line `godot_safe: no script error (Godot's exit status 0).`. The four logs of the run are in
   `merge-run-ac2815d.tar.xz` beside this file. Behind `ac2815d` stand
   two commits of documents alone: the new wording of the one `CLAUDE.md` item
   with its note, and this file with the run's logs and three rows of `../README.md`. No test opens
   any of those files (`tests/unit/run_unit_tests.gd` and
   `tests/unit/test_static_guards.gd` name `CLAUDE.md` in a printed line and in
   a comment, and read nothing of it).
2. The owner's worktree `/Users/zholobov/src/gd-alchemy-proto-manual` was read
   at 12:05: on `experiment/blocky-grid` at `4b7826c`, no changed and no
   untracked file. `4b7826c` is an ancestor of the branch's head, so the merge
   is a fast-forward (`git merge --ff-only feature/pass-speed`, run in that
   worktree; it is the one action made there). The finishing step's `git pull`
   was not made: the branch is 401 commits ahead of its remote and none behind
   by the local record, nothing has been pushed in this work, and a pull would
   write to the owner's worktree beyond the merge that was asked for.
3. The branch `feature/pass-speed` is kept, as after round 1: it is the branch
   the working checkout `/Users/zholobov/src/gd-alchemy-proto` stands on, and
   `experiment/blocky-grid` is checked out in the owner's worktree. After the
   merge the two names point at one commit.
4. What the merge brings into the owner's worktree: eight files under
   `src/cells` changed, none added and none removed there; eighteen new scripts
   under `tests/unit`, each naming a class. The game needs nothing new. The
   unit runner there needs one import first
   (`godot --headless --import --path .`), which the editor's next start also
   makes.
