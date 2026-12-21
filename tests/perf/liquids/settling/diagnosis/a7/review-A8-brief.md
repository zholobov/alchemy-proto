# Review of Task A8: the pressure solve's changed flag, judged over the whole solve

You review one task: spec compliance and quality, two verdicts. You change
no file of the repository; your output is the review file named at the
end. This is a change to a law of the solver (when it may sleep), so the
reasoning is read as closely as the code.

## What to read

1. The task's brief: `.superpowers/sdd/2026-11-23-liquid-settling/task-A8-brief.md`
   (the requirements: the rule, the three hunks, the five tests, the five
   mutants, the gate).
2. The implementer's report: `.../task-A8-report.md`, logs in
   `.../task-A8-logs/`.
3. The diff: `.../review-A8-package.diff` (668 lines, context 10; six
   files). The hunks of `docs/superpowers/specs/2026-11-02-liquids-design.md`
   in it are the controller's (the amended 6.3 and 6.4), not the
   implementer's; review them too.
4. For the finding the rule answers: `.../task-A7-sleep-defect.md`,
   sections "What happens" and "The remedy tried".

The working tree is uncommitted on purpose (HEAD is older); the diff is
between two snapshots of the working tree and is the whole of the task.

## What to judge

Spec compliance, against the brief:
- the code of `stage_jacobi.gd` is the three hunks and nothing else (the
  report's code-equality check, `task-A8-logs/code_equality.diff`, is
  empty: confirm what it compared);
- the comments state the rule in force, with no history, and nothing
  false is left in `src/` about stage 8's flag (grep for yourself);
- the five tests are the ones asked, each with its derivation, its
  integer equalities and a "Break:" line that is true; the tracer test's
  pins are the figures the brief gives; the mutants M1 to M5 each failed
  the tests named (read the logs, not only the summary).

Quality, and the law itself:
- **The rule's proof.** Check for yourself that a clear flag implies the
  solve's result equals its start, for even and odd counts, counts 0, 1
  and 2 included, and that a result other than the start always sets the
  flag. Then check what the proof leaves out: is anything other than `p`
  left different by a solve whose flag is clear? `p_next` is: after an
  alternating solve it holds the other field. Find every reader of
  `p_next` in `src/` (the twin, the state's hash, the save, the bridge,
  the readback) and say whether any of them can see that difference, so
  that a skipped substep would not be the identity on what the next
  substep, the hash or a save reads. If the hash or the save covers
  `p_next`, say what follows.
- **Stale reads.** Sweep 0 must not read `dst`; sweeps from 1 read in
  `dst` only what this solve wrote. Confirm from the code, and that test
  3 would catch the other.
- **The derivations.** Re-derive by hand, from the substance's real
  `inv_rho` and the stage's rule (the gather, the oriented division, the
  dead band), the expected values of tests 1, 2 and 3; say where you
  agree and where not. For test 5 (pinned by replay: 30 cells, 11
  quanta): is what it asserts enough to show the pool rests on an
  alternating solve, and does it read the stage's inputs as stage 8 had
  them (the report says how it got them)?
- **The tracer test's Break line** and the re-worded comment: true to
  what the laws in force do?
- **The design's text** (6.3's new paragraph, 6.4's pointer and new
  paragraph): does it say what the code does, no more; do the test names
  it cites exist; do its figures (30 cells, 11 quanta, the factor -0.987,
  the decay of 0.07 of a quantum on a swing of 5, the four scenes asleep
  at ticks 46, 46, 63 and 103) trace to the note and to
  `.superpowers/sdd/2026-11-23-liquid-settling/task-A7-remedy-logs/record_a_compare.txt`?
- **The device.** `src/shaders/liquids/liq_jacobi.glsl` is not changed,
  by ruling: the shader takes the rule in the device tasks with a parity
  test. Check that nothing that runs headless now asserts the twin and
  the shader agree on the flag (so nothing is silently wrong today), and
  say what a port needs that the twin's three hunks do not show (what the
  dispatch must tell a sweep, which buffer it reads).
- Anything else a careful reader of a sleeping law would ask.

You may run focused checks: a script of your own or a single test file
through `tests/godot_safe.sh` (every run under `-d` goes through it; a
run it calls INVALID or STOPPED is not a result; never set `GODOT_SAFE`
yourself), one Godot process at a time, each under a time limit. Do not
run the whole unit suite (the controller runs the gate), and do not run
or change anything under `tests/perf/liquids/settling/diagnosis/`. A
deliberately broken copy is made outside the repository, under
`/private/tmp/claude-501/s/920716249564/scratchpad/a8_review/`, and
removed at the end. Another seat is running probe processes on this
machine; leave every process that is not yours alone.

Stopping processes (the owner's rule): signal only a process you
started, by the pid it had when you started it. Never `pkill` or
`killall`, never a pid from a listing, never a selection by name or
pattern. If a hook refuses a shell command, do not rephrase it: leave the
step and say so. List every process you stopped, or "none". You dispatch
no subagents and commit nothing.

## Output

Write the review to
`/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/review-A8-report.md`
with the Write tool: the two verdicts (spec compliance: compliant or
not; quality: approved or not), then findings classed Critical, Important
or Minor, each with file and line, what is wrong, and what would mend it;
then what you verified and how (the derivations you redid, the readers of
`p_next` you found, the runs you made), and what you did not verify.
Minor findings are collected for a later review, so a Minor needs no fix
to approve. Reply with ONLY, in under 15 lines: the two verdicts, the
count of findings by class with one line each for Critical and Important,
processes stopped, the review's path.
