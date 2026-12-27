# The settling plan's final review, its fix round: the scoped re-check (the controller's brief, 2026-12-27)

You check one small round of text fixes against the list it was to close. It is not a new review: the plan's final review is done (`final-review.md`).

## What to read

All paths under `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/` unless they start with `docs/`, `src/` or `tests/` (then under `/Users/zholobov/src/gd-alchemy-proto/`).

- `final-review.md`: part 2 (the findings M1, M2, M3, M6, each with its file, line, what is wrong and how the reviewer knows), part 7.2 (M8) and part 7.6 (the list restated whole, eight items).
- `final-fix-brief.md`: what the round was asked to do (the eight items; item 2 also in the shader include, by ruling R458; the mechanical checks; nothing but comment lines under `src/` and in tests).
- `review-final-fix.diff`: the round's whole change, base `bd4393d`, head 221455b (one commit).
- `final-fix-report.md`: the implementer's claims. Claims, not facts.
- **The include was not changed** (ruling R459): the implementer made item 2's change in `src/shaders/liquids/liquid_math.glslinc`, the unit test `guard_liquids_spirv_no_float_type` failed (every stage that includes it carries an `// include-hash` line for it, 30 stage files), and it restored the include to `bd4393d`; the patch is kept (`final-fix-logs/glslinc-item2.patch`) and the include's sentence waits for the include's next real change. So item 2 is the `.gd` half alone, the commit holds eight files, and no file under `src/shaders` may differ from `bd4393d`.
- The sources, where the diff's context is not enough: the eight files changed; `src/shaders/liquids/liquid_settle.glslinc` (who calls `less64`); `tests/integration/liquids/test_liquid_parity_stages.gd` (clause 12: the order words read and compared); `docs/superpowers/specs/2026-11-23-liquid-settling-design.md` 9.1; `docs/superpowers/specs/2026-12-26-liquid-settling-amendment-3-design.md` (8.3: C33; what amendment 3 replaced); `git log --oneline 1d1a797..HEAD` and `git show --stat <commit>` for any commit the round cites.

## What to answer: for each of the eight items, addressed, partly, or not, with the line that shows it

1. `src/cells/liquid_bridge.gd` about line 174: the sentence now names the portion's bound; is it true (each of the three figures above it against `CellWorld.PORTION_MAX_Q`'s value: find the constant)?
2. `less64`'s sentence in `src/liquids/liquid_math.gd` (the `.gd` half alone): does it now say what reads the routine, and is it true (`grep -rn less64 src tests`: every reader named, none invented; no S7 as the routine's use; is there a "section (m)" of the exactness probe `tests/perf/exact_arith/gpu_integer.gd` that holds it)? Is its wording fit for a comment that stays in the code (a phrase like "at the head" names a moment of this review, not a fact of the code: say so as a Minor if you find one)?
3. The settling design's line 427: the clause now says the order words are in no hash, save, upload or download and in no compare of the state's rows, and that the stage parity reads and compares them by its own reader (clause 12); is that what `test_liquid_parity_stages.gd` does? Is the correction marked with its date?
4. `tests/integration/liquids/liquid_settle_states.gd`'s header: one sentence that the comment at a state gives what the first law did on it; is it true of the passages at about `:455`, `:466-480`, `:884-885` (read them)?
5. `tests/integration/liquids/liquid_apply_states.gd` about line 172: does the paragraph now name all that is laid in the file (find every `static func laid_` and every state built in place), and keep its reason for `laid_ceiling`?
6. `tests/unit/test_liquid_settle_pair.gd` about line 378: the clause is gone and the sentence still reads whole.
7. `tests/unit/test_liquid_settle_sink.gd` about line 201: the clause is gone, or said to be no break with a true reason (check the pace's test in the code: paced when the viscosity is above `SHARE_PACE_Q`; at equality g * K / K = g).
8. `docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md`: one dated paragraph at the end of section 7 saying the laws are built on the twin and on the device. **Check every fact in it**: which laws (S19 to S22, S24, S25; S23 withdrawn: `grep -n "S23" <the document>`), each commit it cites against that commit's subject (`git show -s --format='%h %s' <commit>`), the tasks' numbers, the pointer to the settling design's 9.1. The lines 271 and 272 of the design as approved are not rewritten.

**And beside the items (the weight of this re-check):**
- **No executed line changed.** For every `.gd` file in the diff: `diff <(git show bd4393d:$f | grep -v '^[[:space:]]*#') <(git show 221455b:$f | grep -v '^[[:space:]]*#')` prints nothing; `git diff --stat bd4393d 221455b -- src/shaders` prints nothing. Run these yourself and give the output (empty, or what it printed).
- `git show --stat 221455b`: only the eight files (two under `src/liquids` and `src/cells`, two fixtures, two unit tests, two design documents); `project.godot` is not in it; the commit's parent is `bd4393d`; its message ends with the two attribution lines.
- Nothing new says or implies that the owner accepted four liquids or the sliver set (both are "told to the owner on 2026-12-26, not yet decided by the owner"), and nothing says more of the owner's decisions than amendment 3 does.
- Did the round change anything it was not asked to?
- Every figure, name and commit the round added, compared with its source (say how many you compared and how many differ).

## Rules

- Read-only: no edit, no commit, no git command that changes anything. **Run no Godot and no test**: this is a reading check. Use `grep`, `sed -n`, `head`, `cut`, `diff`, `git show`/`git diff`/`git log` for reading; never read a log whole.
- Signal no process at all (no signalling command of any kind, on any process). No subagents.
- When you write about the project's owner, write "the owner" (never "he", "him" or "his").
- Write your report with the file tool (not a shell heredoc) to `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/final-fix-recheck.md`: each item with its verdict and the line that shows it; the mechanical checks' output; then any new finding with a severity (Critical: a changed executed line, or a wrong statement about a law, a bound, a gate or the owner's decision; Important: a new statement that is false; Minor).

Then answer in at most 6 lines: the items addressed (count) and which are not; whether any executed line changed; new findings by severity; anything you could not check.
