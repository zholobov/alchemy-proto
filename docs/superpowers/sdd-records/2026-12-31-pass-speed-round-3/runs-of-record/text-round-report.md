# Text round: round 3's record takes the timing gates' runs of record

Status: DONE_WITH_CONCERNS (the concerns are small; see the end)
Commit: `cc3c4fa2` on `feature/pass-speed-round-3` (parent `cb77a350`), not pushed. One commit, staged by path, the two trailer lines as given.
`git diff --stat cb77a350 HEAD` names eight files, all documents:
- `tests/perf/passes/REPORT.md`
- `tests/COVERAGE.md`
- `docs/superpowers/specs/2026-12-28-pass-speed-design.md`
- `tests/perf/passes/gates/round-3/README.md`
- `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/README.md`
- `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/rulings-for-the-owner.md`
- `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/after-the-merge.md`
- `doc/notes/2026-11-02-manual-checklist-integer-build.md`

No Godot run, no test run, no subagent, no signal. No file under `src`, `data`, `tests/unit`, `tests/integration`, no script and no log was touched (`logs/session.txt` included). The long-line edits of `REPORT.md` were made by a Python script in the scratch folder, one exact replacement per line range, each range checked by its first line's prefix before it was replaced. The other files were edited by exact-string replacement, each checked to occur once.

## A. `tests/perf/passes/REPORT.md`, section (9)

- **Head paragraph:** E4 and E5 green. The timing gates have runs of record from the night to 2027-01-01, on a quiet machine, with the nine ratios each "within the bound" (`logs/summary.txt`), and `logs/record.txt` to be read first. The loaded session is now told in two sentences as the earlier, indicative reading. The bridge finding points to (9.10). The logs list names `record.txt`, `summary.txt`, the takes of record in `logs/`, `session-2027-01-01/`, `gates-2027-01-01/` and `commits-2027-01-01/` beside the loaded session's files. The sources line now names `logs/summary.txt` for the gates, `loaded-session/summary.txt` for the reading beside each, the night's `parts-summary.txt` for (9.8), (9.11) and the night's bridge lines, `commits-2027-01-01/summary.txt`, and `loaded-session/parts-summary.txt` for (9.10)'s old table. The list of derived figures now includes the count of takes of record.
- **(9.1):**
  - Date: the 2026-12-31 items, plus the windowed runner after the merge and the night's times: session 04:34:21 to 04:46:17, M1 ending 04:38:01, commits 04:46:17 to 04:58:26, and M4, M5 and M2 of record from `watcher.out`. The loaded session's per-gate end times were dropped to shorten it.
  - Machine: adds the night, the watchers signalling nothing, and the three crash reports before and after.
  - Trees: the runs of record were on the same trees.
  - Timed head: adds record.txt's `diff -r` against `1372637a`.
  - Commands: adds the two watchers and what each ran.
  - Rule for the takes: adds the rule of record: load under 3, 126 takes `exit 0`, no INDICATIVE line, attempts set aside by loads alone. The loaded session's sentence is kept.
  - Loads: the loads of record by figure; the parts' loads (2.86 to 4.73 bridge, 2.75 to 3.94 idle); the commits' loads (2.75 to 6.56); the loaded session's loads kept.
  - Whether quiet: yes for the takes of record; the night session's M4, M5 and M2 are indicative (6.32, 6.67, 5.86); the parts' takes and the commits' takes were not at a load under 3 throughout; the loaded session's story shortened.
- **(9.3):** "The timing takes agree" now cites `logs/summary.txt` (same five hashes; the loaded summary printed the same, which I checked). New bullet: the windowed runner after the merge on `82e6e341`, Vulkan 22:07:09 to 22:17:46 and Metal 22:18:00 to 22:24:56, 12 of 12 on each, the wrapper's line, from `after-the-merge.md`. It was not owed, and it was the first run on the device with round 3 in.
- **(9.4) to (9.7):** each table now has the figures of record (medians with least and greatest, the ratio "within the bound", the bound) and a column "the loaded session's head/start (indicative)". The verdict is quoted word for word: "6 takes a tree (the gate's 6): the ratio is within the bound", or "12 takes ...". How each run of record was taken:
  - M1: the night session's takes, all at load under 3, kept whole.
  - M4: attempt 1 set aside (0.1580, 0.1010), attempt 2 of record.
  - M5: attempts 1 to 4 set aside (four pairs of ratios given), attempt 5 of record.
  - M2: attempt 1 of record, none set aside.
  - The night session's indicative readings of M4, M5 and M2 are given too.
  - (9.4) keeps the loaded session's medians in one sentence, and its start/base beside the new 0.2689 and 0.2698.
  - (9.6) re-derives the gas and heat medians from the logs of record (below) and re-checks the walk counts line (all 12 logs of record read "chunks active mean 64.0, max 64; ... 476.0, max 476").
  - I checked the figures token by token by a script against `logs/summary.txt` (36 tokens: every median with its range, every ratio, head/base, every load range). None was missing. The loaded ratios were checked against `loaded-session/summary.txt`.
- **(9.8):** the head paragraph covers the night's parts' takes (04:43:23 to 04:46:17, their loads, INDICATIVE) and says the whole ticks of record are M1's and M4's and the night's figures replace the loaded session's. All 17 table rows were re-read from the night's `parts-summary.txt`. The bullets on F12 (6.596 to 3.703, 0.5614 within its bound), `layered_moving` and the refresh counts were updated. I checked that the night's logs print the same counts: 6371.8 and 4306.6, 3840.0 and 2688.0, rebuilt in 100 of 100, skipped 118. The first bullet was rewritten (below).
- **(9.10):**
  - "No miss of a bound" names the nine of record and the indicative readings.
  - "The loaded session is indicative" adds the runs of record's departure from one run of `session.sh.txt`.
  - The bridge bullet: header rewritten; the loaded session's table kept as it was; the git-diff paragraph kept (one verb to the past); the controller's experiment kept as written except its last sentence ("waits for the runs of record" became "waited for a quieter machine").
  - New: a table of the night's parts' takes (four blocks, three lines, start and head and the summary's difference); a paragraph and a nine-row table on the takes on each commit (`moving`, plain: tick, build median with least and greatest, apply, handoffs, with the commit ids from `commit_parts.sh.txt`'s header); a sentence on the scatter; and "What is and is not shown", which asserts no cause.
  - W9's cost was re-read (0.119 and 0.157, +0.038; 0.119 and 0.158, +0.039; heat 3.564 to 2.974). The refresh bullet says "both sessions".
- **(9.11):** the intro now says indicative with the loads, and the parts' ticks against M1 and M4 of record are 23.026 against 23.217 and 0.092 against 0.091. The `moving`, `rest` and idle unmarked tables and their bullets were re-read from the night's summary. The sand block table and bullets use the figures of record. The closing paragraph says which figures are indicative.

### Sentences rewritten because their figures changed (old, then new)

1. (9.8) first bullet. Old: "**Not every line's saving reached the tick.** In the same blocks the bridge's build, the bridge's apply and the handoffs read more on `head` than on `start` (in `moving`'s plain block the build +0.365, the apply +0.092, the handoffs +0.028), though the round changed no file of the bridge ...". New: "**The bridge's lines read the same on both trees here.** ... read equal on `start` and `head` to a hundredth of a millisecond (in `moving`'s plain block the build 6.374 and 6.369, the apply 1.345 and 1.343, the handoffs 0.564 and 0.563). The loaded session had read them more on `head`: section (9.10) tells ...".
2. (9.11) intro. Old: "The parts' takes run with `--parts`, so their whole tick is not M1's or M4's figure: the moving tick reads 26.688 here against M1's 25.493, the resting tick 0.108 against M4's 0.106." The old figures showed the parts' tick above M1's. The night's parts' moving tick (23.026) is below M1's of record (23.217), so the "so" no longer carries. New: "The parts' takes run with `--parts` and at another load than the gates' takes of record, so their whole tick is not M1's or M4's figure: the moving tick reads 23.026 here against M1's 23.217, the resting tick 0.092 against M4's 0.091."
3. (9.11) the build. Old: "**The bridge's build, 7.353 (27.5 percent), its `head` figure as printed** (it reads more than on `start`, (9.10))". New: "**The bridge's build, 6.369 (27.7 percent)** (equal to `start`'s 6.374 to a hundredth, (9.10))".
4. (9.10) the bridge bullet's header. Old: "**The bridge's lines read more on `head`, though the round changed no file of the bridge.**" New: "... read more on `head` in the loaded session, though the round changed no file of the bridge; the night's takes do not read it."
5. (9.10) the git-diff paragraph's last sentence. "is still less" became "was still less" (it is of the loaded blocks), and the pointer "((9.8))" was dropped, since (9.8) now holds the night's figures.
6. (9.10) the experiment's last sentence. Old: "the question waits for the runs of record on a quiet machine, where the parts' takes on each commit of the round would say which change moves the lines." New: "the question waited for a quieter machine, where ..."
7. (9.11) closing. Old: "the figures above, indicative as they are, were not taken to test that reading." New: "the figures above (the parts' indicative for their load, the sand block's of record) were not taken to test that reading."
8. (9.11) and (9.6) "not split by any run of this session" became "not split by any run of record" (the sand block's takes are M5's of record).

No other conclusion leaned on a changed share. Shares moved a little: gas 50.9 to 50.6 percent, build 27.5 to 27.7, heat 12.7 to 12.9. The orders of the rows stay as they were, except that in `rest` powder (0.5 %) and the readback (1.1 %) keep their old order with equal medians of 0.001.

## B. `tests/COVERAGE.md`, line 1284

The timing part of the evidence cell now gives the runs of record: where they are (`logs/record.txt`, `logs/summary.txt`, the takes in `logs/`), the nine ratios and head over base 0.2391 and 0.2396, each "the ratio is within the bound". It then gives the loaded session's nine as the earlier, INDICATIVE reading. Status cell: "probe (passes): E4 and E5 green; M1, M2, M4 and M5 within their bounds, of record". The `Run:` line is unchanged. The row's label "(Task 8, E4 again behind the fix wave, the timing session)" is left as it was.

## C. Design, `docs/superpowers/specs/2026-12-28-pass-speed-design.md`

- Line 343: "runs of record ... still owed" became: the gates were first read in the loaded session (indicative), and their runs of record on a quiet machine, in the night to 2027-01-01, read each of the nine within its bound.
- Line 471 (As built): the timing sentence now gives the runs of record with the nine ratios and head over base, "within the bound", the loaded session's nine as indicative, and the pointer to section (9).
- Line 473 (Measured): one sentence added: the runs of record were made so, by the controller's watchers, in the night to 2027-01-01 (the record's (9.1)).
- Line 489 (16.11): its figures are the spike's and did not change. I changed only the clause "from the timing session's indicative takes", which is no longer true of (9.11). It now reads "from the parts' takes of 2027-01-01 (indicative for their load) and the sand block's takes of record". This goes slightly beyond "only if a figure it quotes has changed": the clause named the source, and the source changed.

## D. `tests/perf/passes/gates/round-3/README.md`, "The logs"

The three lines became eight, one line each:
- `session.txt`, now called the loaded session's account;
- `loaded-session/` (unchanged in substance);
- `record.txt`;
- `summary.txt`;
- the takes of record in `logs/` itself;
- `session-2027-01-01/`;
- `gates-2027-01-01/`;
- `commits-2027-01-01/`.

"None is made yet" is gone.

## E. The SDD records folder

- `README.md`: the timing paragraph and table now show the runs of record, with a column for the loaded session's ratio. The paragraph under the table says the summary prints "the ratio is within the bound" for all nine, with the loaded session as the earlier indicative reading. "The bridge's lines" gains what the night read, and no cause is asserted. "What is left of the tick" now reads 23.026 ms, 50.6, 27.7 and 12.9 percent. Open item 1 is "made" and open item 2 says what the night read and what is left. Also line 5's "still owed then (open item 1)" now adds "and were made in the night to 2027-01-01", since open item 1 now says "made".
- `rulings-for-the-owner.md` line 74: "still owed" became: then owed; made in the night to 2027-01-01 by the watchers; each within the bound; figures replaced in one text round, as the ruling's cost foresaw.
- `after-the-merge.md`: item 4 adds "and what the watchers brought". The last section's heading is now "What waited for a quiet machine". After its list comes one paragraph, "What the watchers brought": the times, M1 of record, the second watcher's attempts and the ratios of record, the bridge's lines, what was not measured, and the crash reports.

## F. The checklist

There are three additions marked **2027-01-01**: in the head paragraph, at the end of the line "- While liquid moves ...", and at the end of item 34. Each says the runs of record on a quiet machine read the moving tick 23.2 ms against 26.1 before the round (0.89). The 2026-12-31 notes were not rewritten.

## Derived figures, with their derivations

- The M5 medians, each the median of six takes' means on the `forms, after ticks:` line of `logs/m5-r1..6-<tree>.log` (the logs of record):
  - Gas on head: 8.600 = (8.597 + 8.603) / 2, from 8.519, 8.578, 8.597, 8.603, 8.605, 8.621.
  - Gas on start: 9.7965 = (9.793 + 9.800) / 2, from 9.740, 9.782, 9.793, 9.800, 9.876, 10.044.
  - Heat on head: 1.4555 = (1.455 + 1.456) / 2, from 1.448, 1.454, 1.455, 1.456, 1.459, 1.459.
  - Heat on start: 1.585 = (1.584 + 1.586) / 2, from 1.581, 1.583, 1.584, 1.586, 1.603, 1.621.
  - The same script reproduced the summary's total and powder medians (13.8355 is printed as 13.835; 3.703; 18.0655 is printed as 18.066; 6.596).
- The sand block's shares: 8.600 / 13.835 = 62.16 %, printed as 62.2 %; 3.703 / 13.835 = 26.77 %, printed as 26.8 %; 1.4555 / 13.835 = 10.52 %, printed as 10.5 %.
- The count of takes of record, 126 = 18 + 48 + 12 + 48 (the counts as `record.txt` gives them).
- The loaded session's percentages in (9.10)'s old table are unchanged (derived before).
- Not derived but read from the takes' logs by grep (the logs `cparts-r<round>-c4.log`, the `--- moving:` block, the first uptime line):
  - c4's six takes: loads 2.96, 4.98, 3.71, 6.03, 5.58, 5.21, with build means 6.394, 7.136, 7.184, 6.715, 7.410, 7.732.
  - Hence "five takes at loads 3.71 to 6.03 that read 6.715 to 7.732, beside one at 2.96 that read 6.394".
  - The ranges in that sentence are my reading of the six lines.
- "the build's least take at 6.27 to 6.45 ms on every one of the nine trees": this is `record.txt`'s sentence. I checked it against the summary's four blocks (least of all 36: 6.271; greatest: 6.449). I added "in each of the four blocks", which holds.

## Where the sources did not agree, or needed care

- The parts' loads: `record.txt` and the brief give "2.86 to 4.73" for the parts' takes. That is the bridge scenes' range; `parts-summary.txt` gives 2.75 to 3.94 before an idle take. The record gives both.
- M2's load: `record.txt` gives M2 attempt 1's load as 2.42 to 2.90, and the summary gives pour and puff 2.54 to 2.90 and idle marked 2.42 to 2.90. Both are in the text where each belongs.
- The night session's loads: `record.txt` says "the load before a take reached 6.32 in M4", while the night session's summary gives M4 rest 2.67 to 6.26 and M4 idle 2.67 to 6.32 (before and after). I used record.txt's words ("reached 6.32").
- I found no disagreement of figures between `record.txt`, `logs/summary.txt`, each attempt's `summary.txt` and `watcher.out`. Every attempt's two or three ratios match record.txt. The takes of record in `logs/` are byte-equal to the copies in `m4-attempt2`, `m5-attempt5`, `m2-attempt1` and `session-2027-01-01` (spot-checked by `cmp` on one log of each).

## Left unchanged on purpose

- `logs/session.txt` and every log and script.
- The historical sentences that were true when written:
  - `after-the-merge.md`'s "indicative too until the quiet runs are made" and its speculation paragraph on the moving take ("perhaps the finding of the record's (9.10)"), which the new last section answers;
  - the rulings' PS3-R20 text at line 53;
  - the SDD README's PS3-R20 table row;
  - design line 469's "no windowed run is owed" (the plan's rule).
- (9.9)'s figures (the spike's).
- The checklist's 2026-12-31 notes.

## Concerns

1. (9.10)'s sentence "The medians scatter with the takes' loads, where the least takes do not, and no commit keeps a rise". The brief asked me to say the scatter is the load's. I gave the facts (c4's loads and takes) and kept the wording to "scatter with the takes' loads". This is a causal reading of the night's takes, not of the loaded session's reading, and it is not a tight correlation: c3's take at load 5.48 read 6.358. A reviewer may want it softer still.
2. Design line 489 was changed in one clause although its figures did not change (see C).
3. The bridge bullet's loaded table is kept whole rather than shortened. The brief allowed either.
