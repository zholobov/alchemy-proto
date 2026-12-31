# The sand marks spike: the measuring seat's hand-back (Opus, high effort), verbatim

Received 2026-12-31, about 03:24. Saved by the controller from the session's transcript.

**Verdict:** build the split form, but only as a rule with a switch, a count, a soak scene, a differential with a mutation per writer, and a static guard on the 22 sites that use the lighter mark. It gives the same results everywhere I checked and saves real time. The catch is a duty: a forgotten per-cell mark is invisible to today's hashes, probes and suite.

**Awake tick, 12 rows (load 4 to 13, 8 rounds):** base 12.55 ms (range 11.39 to 17.72), split form 10.87 ms (9.79 to 15.59). Paired median -2.34 ms (-18.6%), lower in 7 of 8 rounds. The powder pass goes from 4.01 to 2.07 ms (-52%, lower in 8 of 8).
**30 rows (3 rounds):** tick 32.9 to 26.4 ms (-18%, lower in 3 of 3), powder pass 12.7 to 4.8 ms (-62%).
**First form** (no call site changed): about half the saving at 12 rows and a third at 30, because the gas writers mark cells inside the pile every tick.

**Moving tick:** 25.67 vs 25.61 ms, paired +0.07 ms (+0.3%), lower in 3 of 8. That is within the noise, and the in-process A/B also gives +0.3%. Rest and idle are within the noise too.

**Identity:** all 16 hashes are equal. The gas, stroke and pour probe lines with timings removed are equal, and so are the 30-row lines. Unit suite: 1159/1159 on both forms, 0 WARNING, the wrapper reports no script error. Verifying runs walked 35.4 million passed-by cells again and found no wrong verdict.

**Q3:** every writer of a word the verdict reads already calls `mark_cell` with that exact cell, so the first form needs no new code from any writer. The split form adds one: the 22 gas and heat sites may use the lighter mark only because they write gas, energy and the rise carry and nothing else.

**Forgotten-mark test:** with the bridge's build marks coarsened, everything that exists stayed green (all 16 hashes and all 1158 unit tests), and only my new ash scene caught it. With the paint's mark coarsened, the stroke probe lines and 7 unit tests failed.

**Not done:**
- The static guard is described, not written.
- No mutation for each writer beyond those two.
- No handoff or burner scenes.
- The first form's 30-row figure is a single run.
- No windowed runs.

**Refusals:** none. No process was signalled.

**Note:** the repository checkout now shows seven modified tracked files and an untracked `logs/final-fix/`. That is another session's work; nothing in it is mine.

Files are in /private/tmp/claude-501/s/920716249564/scratchpad/sand-marks-spike/:
- report.md
- diffs/cell-marks.diff (split form) and diffs/cell-marks-v1.diff (first form); both apply cleanly to tree-base
- logs/
- scripts/
