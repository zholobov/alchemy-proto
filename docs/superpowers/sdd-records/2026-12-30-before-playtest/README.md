# The work before the playtest of 2027-01-03: the owner's word and what came of it

Asked by the owner on 2026-12-30 between 12:13 and 12:22 (the clock was not
read at the moment), after round 2 of the pass-speed
work was merged into `experiment/blocky-grid` (`03aade7`): "what can we do
before jan 3". The controller offered six things and recommended the first two.
The owner's answer, word for word:

> do all 6

## The six things, as offered

1. **Update the playtest checklist.** It was last changed before both speed
   rounds and still says a tick takes about 107 ms while liquid moves, "in slow
   motion"; the probe now reads about 31 ms. I would measure the merged build,
   correct the expected numbers, and add a line for the painted sand block so
   you can judge it by eye. About an hour.
2. **Push.** The 434 commits on `experiment/blocky-grid` exist only on this Mac.
3. **A third speed spike in scratch.** Throwaway speed-ups on gas (17.6 ms) and
   the bridge's build (8.2 ms), plus a powder scene figure, so the third-round
   question comes with measured numbers. It changes nothing you playtest.
4. **A sand block remedy on paper.** A design draft only, nothing built.
5. **The four small candidates.** No result changes; about half a day of agent
   work.
6. **A smoke run by you.** Five minutes on the merged build.

Closed by: "Do you want me to update the checklist and fast-forward your
worktree `gd-alchemy-proto-manual` to include it, and should I push
`experiment/blocky-grid` to the remote?"

## How the controller read the answer

- Items 1 to 5 are the controller's to do, in that order where one waits on
  another, one agent at a time and one Godot run at a time.
- The fast-forward of the owner's worktree to the commit that holds the updated
  checklist, and one push of `experiment/blocky-grid` to `origin`, are covered
  by the answer (the closing question named both). Nothing else is merged into
  `experiment/blocky-grid` or pushed on this word: what items 3 to 5 produce
  stands on its own branch until the owner says where it goes.
- Item 6 as written is the owner's own five minutes at the sandbox, and stays
  the owner's. What a machine can do of it the controller does: the probes of
  record and the integration runner on the merged code, on both drivers.
- Nothing that changes a result is built before the playtest. Item 3 is
  throwaway code in a scratch folder; item 4 is a document.

## What came of each

(Filled in as each lands; each entry names its commit and its record.)

**Item 1, the checklist, and the machine's half of item 6 (2026-12-30, 12:22 to 12:46).** The merged code was measured on a scratch copy: the gas, bridge and idle probes and the sand block probe headless; the device probe and the integration runner windowed on Metal and on Vulkan. `checklist-measurements.md` has every figure and its log; `checklist-measurements-logs.tar.xz` holds the logs. In short: the tick with a pool moving reads 30 ms headless and 13 to 31 ms on the device by phase (25 with the spigot on), where the checklist said about 107 ms and slow motion; the integration runner passed 12 of 12 on both drivers; all sixteen state hashes equal the base's. `doc/notes/2026-11-02-manual-checklist-integer-build.md` gained a note at its head for the playtest, new figures in item 15 and in the last line of "Known and not yet mended", a pointer in item 14, and two items: 33 (the painted sand block that stays awake, for the owner to judge by eye) and 34 (speed while liquid moves). The owner's own five minutes at the sandbox remain the owner's.

**Item 2, the push (2026-12-30, 12:46).** The owner's worktree was fast-forwarded from `03aade7` to `95a7d50` (the checklist's commit; the worktree was clean and on `experiment/blocky-grid` when read). `git fetch` showed the remote's branch an ancestor (435 commits ahead, none behind), and `git push origin experiment/blocky-grid` moved it `dc44624..95a7d50`, no force. After it the branch is neither ahead of nor behind `origin/experiment/blocky-grid`. No other branch was pushed.

**Item 3, the spike (2026-12-30, 12:47 to 14:58).** One measuring seat (Opus, high effort) in the scratch folder. Its record is `tests/perf/passes/spike-3/` (the `README.md` there has the result, what it costs, the controller's checks and the controller's reading). In short: nine result-identical candidates together take the tick with a pool moving from 25.9 to 22.9 ms (11 percent), the resting tick from 0.59 to 0.09 ms and a painted sand block's awake tick from 14.8 to 10.8 ms; the seat would build seven of them and one more that is a single line. Neither of the design's end conditions holds before such a round; after it what is left is mostly the laws' own work. Nothing is built: the question of a third round goes to the owner after the playtest, with these figures.

**Item 4, the sand block on paper (2026-12-30, 15:03 to 17:51).** A second measuring seat (Opus, high effort) in the scratch folder. Round 1 (15:03 to 16:35): why the painted block takes 1 553 ticks to sleep, and what each of eight changes of a law would do. Its record is `sand-variants/` (the `README.md` there has the result, the controller's checks and the controller's reading). In short: the pile link's rate sets the pace (a quarter of the gap a tick, so the time grows with the depth squared), and the paint over-fills the pores by three routes; changing the paint's rule on two of them takes the stroked block from 1 553 awake ticks to 754 and the block laid in one go from 1 502 to 151, with the pour unchanged, all sixteen hashes equal and one unit test failing; the third route was found and not measured. Round 2 (16:41 to 17:36): levelling the displaced air before the links closes the third route, and a block laid in one tick then sleeps in 5 ticks; the stroked block still stays awake 581 to 688 ticks, by a fourth route in the powder pass; with the two paint changes a sealed pocket painted full did not sleep in 8 000 ticks, where the merged code sleeps after 3 163; steam under a heap stays awake about 700 ticks under every paint variant. The controller stopped the measuring there: the paint is not the root, the slow seepage is. The design draft written from both rounds is `docs/superpowers/specs/2026-12-30-painted-sand-block-design.md`: it weighs leaving the laws, making a still pile cheap to keep awake (no result changes), changing the paint's rule and changing the link's rate, and the controller's pick is to leave the laws and, if the awake block is felt at the playtest, to make the still pile cheap. A draft alone, for the owner's decision after the playtest: nothing is built.

**Item 5, the four small candidates (2026-12-30, 17:41 to 20:38).** The plan `docs/superpowers/plans/2026-12-30-pass-speed-hygiene.md`, five tasks, each with one implementer and one reviewer, then a whole-branch review, one fix wave and one re-check. Its record is `../2026-12-30-pass-speed-hygiene/` (the `README.md` there has what each task left, the state at the head, how it was reviewed, the small things left, the rulings and a wording for four places of `CLAUDE.md`, which the plan did not edit). In short: the unit runner now fails a suite that returns no test and a test that is defined and not listed; the older copies of law text carry their markers (49 comment lines in `src/cells`, 152 markers pinned, each with a logged run in which a test fails when its law function is changed and the copy is left); a mistyped marker fails a guard; and a new probe gives the two figures round 2 left unmeasured: the powder pass costs 0.77 to 0.80 of the form it replaced in scenes that hold powder, and the paint's displacement 0.63 and 0.78 (`tests/perf/passes/REPORT.md`, section (8)). No result changes: the branch's diff of `src` is those 49 comment lines and nothing else, the sixteen hash lines equal the base's, and the unit suite reads 1153 of 1153 on the head `d2e54b7` (1150 before). One thing the work turned up and did not mend: a change of `LiquidBridge._take`'s sky test, with its copy in the condition at the head of the build's direct entries left, fails no unit test (the marker alone tells of that copy; a scene that lays liquid beside a sky cell on that entry would hold it). All of it stands on the branch `feature/pass-speed-hygiene`, with items 3 and 4's records and the sand design draft; whether the branch is merged is the owner's to say.

A note on two figures for one scene: the sand design draft gives the painted 12-row block's awake tick as 14.7 ms (a still pile), and section (8) of the record gives 17.764 ms for the tick's `total` over the 166 ticks that follow the stroke. They are different windows of the same scene, and neither text names the other.

**The owner's answer on the branch (2026-12-30, about 23:22): `1`, merge back to `experiment/blocky-grid` locally.** The unit suite read 1153 of 1153 once more on the head before the merge, and `experiment/blocky-grid` is fast-forwarded in the owner's worktree to the commit that holds this line: items 3, 4 and 5 and the sand design draft are in it. Nothing is pushed: the remote's `experiment/blocky-grid` stays at `95a7d50` until the owner says otherwise.

**After item 5: the push, the `CLAUDE.md` wordings and the gap (2026-12-30 23:35 to 2026-12-31 00:31).** The owner said "yes apply" to the four wordings for `CLAUDE.md` (applied in `d57f5f9`, `experiment/blocky-grid` fast-forwarded to it), then "push and continue with the hygiene gap": `experiment/blocky-grid` was pushed at `d57f5f9`, and the one thing item 5 had turned up and not mended was closed by a one-task plan (`docs/superpowers/plans/2026-12-30-entry-condition-beside-sky.md`, record `../2026-12-30-entry-condition-beside-sky/`). A new test of the rest suite runs the liquid bridge's two direct entries in open cells on each of the four sides of a sky cell; the change of `LiquidBridge._take`'s sky test that passed 1153 of 1153 before now fails it, as do its three mirror changes. Test-side alone: nothing under `src/` changed, and the unit suite reads 1154 of 1154 on the head that was offered (`8a0971b`). The work stands on `feature/pass-speed-hygiene`; whether it is merged and pushed is the owner's to say.

