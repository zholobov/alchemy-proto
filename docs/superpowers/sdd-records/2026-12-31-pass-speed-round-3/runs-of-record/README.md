# The text round on the timing gates' runs of record (2027-01-01)

What happened, in order. The runs themselves, every attempt's logs and the controller's account are under `tests/perf/passes/gates/round-3/logs/` (`record.txt` first, then `summary.txt`).

1. **The runs** (the controller's two watchers, 2026-12-31 22:42 to 2027-01-01 07:29): commits `2af2b18c` (the night's session and the takes on each commit) and `cb77a350` (the runs of record, every attempt of M4, M5 and M2, `record.txt`, `summary.txt`). Logs alone; no text of the record changed.
2. **The text round** (an Opus implementer, high effort; dispatched about 07:31, handed back about 07:41): commit `cc3c4fa2`, eight documents. `text-round-brief.md` is what the implementer was given, `text-round-report.md` the implementer's full report, `text-round-handback.md` the hand-back as it came.
3. **The review** (one Opus reviewer, high effort; handed back about 07:47): `text-round-review-brief.md`, `text-round-review.md`, `text-round-review-handback.md`. Spec compliance met; quality not approved for one Important finding; two Minors. Every figure was found true to its source. What the review could not verify from the commit rests on the controller: the comparison of the timed head tree with the branch was run again at about 07:49 (`src` and the four probes equal, no difference), the count of crash reports was read again (three), and the watchers' scripts, kept in `tests/perf/passes/gates/round-3/logs/commits-2027-01-01/`, read the load and run the gates' scripts, whose one stop is `timeout 900` over their own take.
4. **The three mends** (the controller, ruling PS3-R24): commit `c27e3225`, two documents. **The re-check** (a Sonnet agent, high effort; handed back about 07:50): `text-round-recheck.md`, `text-round-recheck-handback.md`. All three addressed, no new finding.
5. **How "quiet" was read** (the controller, ruling PS3-R23), written into `record.txt`, the record's (9.1), the rulings and this folder's parent `README.md` in the commit that adds this file. Anything that came after it is in `after.md` beside this file.

The review package (the commit's diff as the reviewer read it) is not kept: `git diff cb77a350 cc3c4fa2` gives it again.

The briefs name files of the session's scratch folder by their paths there; those files are the ones kept here under the same names.
