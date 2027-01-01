# Re-check of commit 2269cbec (how "quiet" was read, PS3-R23, PS3-R24, runs-of-record papers)

Scope: the six points asked. Read-only: files, `git show`/`git diff`, `grep`, `cmp`, `diff`, `ls`, and two short read-only `python3 -B` scripts. No Godot, no test, no subagent, nothing signalled, nothing changed in the repository.

## Verdicts

1. record.txt's new paragraph: holds (one weak example, Minor 2).
2. REPORT.md (9.1) sentence and bullet: holds (one opening that could be fairer, Minor 3).
3. Ruling PS3-R23: holds in every fact and figure; one wording slip ("3 or more", Minor 1).
4. Ruling PS3-R24 and runs-of-record/README.md: holds for the papers, except a pointer to a file that does not exist (Important 1) and a small overstatement (Minor 4).
5. Records folder README.md: holds.
6. Scope, paths, pronoun, trailers: holds.

## Point 1: the new paragraph of record.txt (lines 76 to 88)

- The plan's words: `docs/superpowers/plans/2026-12-31-pass-speed-round-3.md:455`: "On a quiet machine (no other session running Godot; load under 3 before a take, each take's `uptime` kept)". The quote "no other session running Godot; load under 3 before a take" is exact and the section name "The timing gates" is right.
- "uptime's line before and after each take is in its log": a script over the 126 `m*.log` in `logs/` (M1 18, M4 48, M5 12, M2 48) found 2 or more `load averages` lines in every one (0 without).
- "the greatest of them all is 2.98": the same script, maximum over all those lines, 2.98 (`m5-r1-head.log`, line 2 before the take). It agrees with `logs/summary.txt` (M5 1.86 to 2.98; every other block lower).
- What the process check reads: `commits-2027-01-01/wait_quiet.sh.txt` reads `ps -Ao pcpu,comm`, counts comm matching `[Gg]odot` with pcpu above 20, and requires the count 0 and load under 3.0. "20 percent of a processor" holds. The check is made only in the wait that precedes the session (`quiet_runs.sh.txt`) or each attempt (`quiet_gates.sh.txt`); nothing reads the processes during a run. "Before a session or an attempt began, not during it" holds.
- "the lines QUIET in watcher.out and in m<gate>-wait<n>.txt": `session-2027-01-01/watcher.out` has "QUIET at 04:34:21: load 2.29, busy Godot processes 0"; every `gates-2027-01-01/m*-wait*.txt` ends in a QUIET line. Holds.
- "a busy Godot process is counted three minutes before M2's attempt began": `m2-wait1.txt` has "07:25:42 load 2.56, busy Godot processes 1" and "QUIET at 07:28:42"; `watcher.out` gives M2 attempt 1 beginning 07:28:42. Exactly three minutes. True as stated, but see Minor 2.
- "Other sessions did run Godot between the attempts": supported much more strongly by other wait files (m4-wait1 at 04:59:41 five busy; m5-wait4 up to 8 busy at 07:04:02, load 43.44).

## Point 2: REPORT.md (9.1), bullet "Whether the machine was quiet"

- The new sentence (load shown for every take of record, greatest 2.98; first clause read as no Godot process above 20 percent, checked before a session or an attempt and not during it; a run of another session inside an attempt would show only in those loads; PS3-R23; `logs/record.txt`, "the paragraph on what "quiet" was read as") says the same as record.txt. The heading in record.txt is `What "quiet" was read as`; the pointer matches it. The 2.98 agrees with the "Loads" bullet directly above (M5 1.86 to 2.98).
- The bullet reads as one statement after the sentence: the sentence sits straight after the opening and the watcher's times follow. The opening "For the takes of record, yes by the README's rule": the README's rule (`tests/perf/passes/gates/round-3/README.md:28`, REPORT.md line 442) is a load rule only ("a one-minute load under 3 before it"). The new sentence then says the plan's other clause was not observed inside an attempt. The "yes" is true of the load rule but is a flat yes to a question the sentence then qualifies. Minor 3, a mend is offered; not a falsehood.

## Point 3: ruling PS3-R23 (rulings-for-the-owner.md:64)

Checked against sources; all hold unless noted.

- Plan words quoted: exact (see point 1).
- "a watcher waited for a reading with the one-minute load under 3 and no Godot process using more than 20 percent": `wait_quiet.sh.txt`. Holds.
- "In the night's session the load stayed under 3 through M1 alone, so M1's takes of record are that session's": `session-2027-01-01/summary.txt` and record.txt: M1 2.28 to 2.67; M4/M5/M2 reached 6.32/6.67/5.86 before a take. Holds.
- "M4 took two attempts, M5 five, M2 one": `gates-2027-01-01/watcher.out`. Holds. "every attempt's logs are kept (`logs/gates-2027-01-01/`)": eight attempt folders present.
- "up to five times": `quiet_gates.sh.txt` `while [ "$n" -le 5 ]`. Holds (M5 needed the fifth).
- "by the script, by the loads alone, before any figure was read": `quiet_gates.sh.txt` decides with `grep -q 'INDICATIVE' summary.txt`, after `summarize.py.txt` has run, and its own comment says "decided by the loads alone, never by its figures". Precisely: the script keeps or sets aside by whether the summary holds the word INDICATIVE. In `summarize.py.txt` (lines 261 to 272) that word is also printed for too few takes, a hash difference, a take with no hash, or a commit-check flag, not the load alone. I read every set-aside attempt's `summary.txt`: each says "INDICATIVE (load above 3 before a take)" and nothing else, so in fact the loads alone decided every time. "Before any figure was read" means before a person read one (the script runs `summarize.py.txt` first); acceptable, and matches the script's own comment.
- "an attempt in which any take's load was 3 or more was set aside": `summarize.py.txt` line 66 `QUIET = 3.0`, line ~262 `any(b > QUIET for b in before)`: the rule is a load before a take strictly above 3.0. A load after a take does not count. See Minor 1.
- Ratios of attempts set aside: M4 attempt 1 0.1580 and 0.1010; M5 attempts 1 to 4 total 0.7518, 0.6923, 0.7057, 0.7688 (range 0.6923 to 0.7688), powder 0.5493, 0.5146, 0.5231, 0.5638 (range 0.5146 to 0.5638). All match the attempts' `summary.txt`. Bounds 0.83 and 0.67: plan line 460 and the summaries. Every one reads inside its bound. Holds.
- "the greatest is 2.98": verified (point 1).
- "(04:34 to 07:29)": first QUIET 04:34:21, M2 attempt 1 ended 07:29:19. "each against `start` taken in the same minutes": every gate's ratio is head over the `start` tree taken in the same run. Holds.
- "Other sessions ran Godot on this machine through the night": `session-2027-01-01/watcher.out` (busy Godot processes 9, 10, 13 ... from 22:42:16) and the wait files. Holds.

## Point 4: PS3-R24 and runs-of-record/README.md

Read: review (`text-round-review.md`), its hand-back, the re-check and its hand-back, implementer hand-back; `git show --stat` of 2af2b18c, cb77a350, cc3c4fa2, c27e3225.

- "an Opus implementer (cc3c4fa2) and one Opus review, which found every figure true to its source and one Important and two Minors, all of wording": review hand-back "0 Critical, 1 Important, 2 Minor"; "The nine gate figures ... checked", 519 tokens traced. Holds.
- The three findings: Important 1 is REPORT.md:7 (opening line, outside section (9)), still calling the figures indicative: matches. Minor 1: "medians scatter with the takes' loads", and the review itself says "the brief itself asked for 'the scatter is the load's'": matches "a reading the controller's own brief had asked for". Minor 2: after-the-merge.md's forward-looking sentences, no pointer: matches "lacked pointers to what the night brought". Holds.
- "mended the three in the two documents itself (c27e3225)": `git show --stat c27e3225`: after-the-merge.md and REPORT.md, 5 insertions, 5 deletions. Holds. "a Sonnet re-check ... found the three addressed and nothing new": re-check verdicts ADDRESSED x3, "New findings in the changed lines: none". Holds.
- "that re-check took every figure of the new sentences from the 54 logs again": the re-check's script re-derived Minor 1's figures from the 54 `cparts` logs; Minor 2's figures came from record.txt, REPORT.md and its script output (its own words). "Every figure ... from the 54 logs" is a little broad (Minor 4).
- runs-of-record/README.md item 1: cb77a350 and 2af2b18c each touch only files under `logs/` (checked with `git show --name-only | grep -v /logs/`: none), record.txt and summary.txt are in cb77a350; "Logs alone; no text of the record changed" holds. Times: 22:42 to 07:29 holds (watcher.out 22:42:16; `ended 07:29:19`).
- Item 2: cc3c4fa2, eight documents: holds (stat). Author time 07:40; hand-back "about 07:41" holds; dispatched "about 07:31" not verifiable but consistent with cb77a350 at 07:30.
- Item 3: review "Spec compliance met; quality not approved for one Important; two Minors": holds. "Every figure was found true": holds. What it could not verify (diff -r, crash count, scripts): the review's own list. Controller's later checks: I re-ran the comparison read-only: `src` of the timed head tree (`.../scratchpad/round-3/gates/head`) against the worktree's `src`: no difference; `gas_probe.gd`, `bridge_probe.gd`, `idle_probe.gd`, `paint_probe.gd`: `cmp` equal. `~/Library/Logs/DiagnosticReports` holds three `Godot-*.ips` (2026-12-25, 2026-12-28, 2026-12-31 17:18, all older than the night's runs). "The watchers' scripts ... whose one stop is `timeout 900` over their own take": `m4.sh.txt`, `m5.sh.txt`, `m2.sh.txt` carry `timeout 900 godot`; `wait_quiet.sh.txt`, `quiet_runs.sh.txt`, `quiet_gates.sh.txt` contain no kill or signal. Holds. The "about 07:49" time of the rerun is the controller's; not verifiable.
- Item 4: c27e3225 two documents; re-check "about 07:50"; commit time 07:49. Holds.
- Item 5: holds for what it says, see Important 1 for its last sentence.
- The papers listed in the folder exist: brief, report, hand-back, review-brief, review, review-hand-back, recheck, recheck-hand-back (8) plus README; the README's list names exactly these.
- The closing line "The briefs name files of the session's scratch folder by their paths there": both briefs contain "scratch". Holds.

## Point 5: the records folder README.md (three places)

- Line 10: "the 24 rulings (22 while the plan ran, two after the merge for the runs of record)": `rulings-for-the-owner.md` has 24 numbered entries (counted). Holds.
- Line 15: the `runs-of-record/` entry: says what the folder holds and points to the logs; its list is the list of the folder (its "the re-checks" is plural, only one re-check exists; trivial wording, Minor 5).
- Lines 107, 119, 120: "22 rulings (PS3-R1 to PS3-R22) while the plan ran and two after the merge ..." and the table rows for PS3-R23 and PS3-R24 match the entries (decision and cost if wrong). Line 124, open item 1: "how 'quiet' was read and how the gates were taken is ruling PS3-R23, the owner's to overturn": matches. Line 9 ("progress.md ... PS3-R1 to PS3-R22") stays correct because the two new rulings "carry no ledger line", as the rulings file says.

## Point 6: scope, paths, pronoun, trailers

- `git show --name-only 2269cbec`: the five texts (records README, rulings, runs-of-record folder of nine files, REPORT.md, record.txt) and nothing under `src`, `data`, `tests/unit`, `tests/integration`, no script.
- Scratch-folder paths: grep for `/private`, `scratchpad`, `claude-501`, `/tmp`, `/Users/` over the added lines outside `runs-of-record/`: none; in `runs-of-record/README.md`: none. Only the briefs and papers kept word for word carry them.
- Pronoun: grep for he/his/him/she/her over those added lines: none. "the owner" used.
- Message ends with `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>` then `Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV` (checked with `od -c`).

## Findings

**Important 1.** `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/runs-of-record/README.md`, line 9 (item 5). As it stands: "Anything that came after it is in `after.md` beside this file." No `after.md` exists in the folder or anywhere in the commit (`ls` of the folder; `git log -- .../after.md` empty; the only hit for `after.md` in the records folder is this sentence). Source: the commit's stat lists nine files in the folder and none is `after.md`. Mend: delete the sentence, or add the file in this commit (or the next) before the README is read as the folder's index.

**Minor 1.** `rulings-for-the-owner.md`, ruling PS3-R23 (b). As it stands: "an attempt in which any take's load was 3 or more was set aside whole". The script: `summarize.py.txt` flags a load before a take strictly above 3.0 (`any(b > QUIET for b in before)`, printed "load above 3 before a take"); a load after a take does not set an attempt aside. (The script's own header comment in `quiet_gates.sh.txt` says "3 or more", so the slip is inherited; no attempt sits at exactly 3.0, nor does a kept attempt have an after-load of 3 or more, so no fact is affected.) Mend: "an attempt in which the load before any take was above 3 (the summary's line INDICATIVE) was set aside whole".

**Minor 2.** `logs/record.txt` lines 86 to 87. As it stands: "Other sessions did run Godot between the attempts (a busy Godot process is counted three minutes before M2's attempt began)." The example is true, but it is the weakest in the wait files: the reading (07:25:42) is taken the moment M5's fifth attempt ended, one process, load 2.56, and the logs do not show whose process it was. Stronger: m4-wait1 (04:59:41, five busy Godot processes, load 5.51) or m5-wait4 (07:04:02, eight busy, load 43.44). Mend: cite one of those, or both.

**Minor 3.** `tests/perf/passes/REPORT.md` (9.1), bullet "Whether the machine was quiet", opening "For the takes of record, yes by the README's rule." The README's rule is the load rule alone; the sentence after it says the plan's Godot clause was read and not observed inside an attempt. Mend: "For the takes of record, yes by the README's rule (a load under 3 before a take); by the plan's words with the reading that follows." (optional).

**Minor 4.** `rulings-for-the-owner.md`, PS3-R24 "If wrong": "that re-check took every figure of the new sentences from the 54 logs again". The re-check re-derived Minor 1's sentences' figures from the 54 logs; the figures of the pointers in after-the-merge.md came from record.txt, REPORT.md and the script's output. Mend: "took the figures of the rewritten per-commit sentence from the 54 logs again and the pointers' figures from the record".

**Minor 5.** Records folder `README.md`, line 15: "the re-checks and their hand-backs" (one re-check exists). Mend: "the re-check and its hand-back".

## Could not verify

- The controller's "about 07:49" rerun of the head-tree comparison and crash count as events in time; I re-ran the same two comparisons now and they give the same result.
- That the one busy Godot process counted at 07:25:42 was another session's (the logs give a count only).
- That the files were staged by path, and the dispatch time 07:31.
- The contents of the packed logs in `after-the-merge-logs.tar.xz` (not part of this commit's statements).
