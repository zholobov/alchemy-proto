# Review: `cc3c4fa2` (parent `cb77a350`), round 3's record takes the timing gates' runs of record

Reviewer's means: `git show`/`git diff`/`git blame`, `grep`, `sed`, `cmp`, and short `python3 -B` reading scripts, some kept in a scratch folder. Nothing in the repository was changed, no Godot or test was run, no subagent was dispatched, and nothing was signalled.

## Spec compliance: MET

Checked item by item against `text-round-brief.md`:

- **A. REPORT.md section (9).**
  - The head paragraph and (9.1) give the runs of record: when, on which trees, by which scripts and watchers, and at which loads. They point to `logs/record.txt` and `logs/summary.txt`. The loaded session is shortened to the earlier, indicative reading and keeps its ratios.
  - (9.4) to (9.7) carry the figures of record and the loaded session's ratio beside each. M4, M5 and M2 each say how the run of record was taken. The attempt counts and times match `gates-2027-01-01/watcher.out`, and every ratio of an attempt set aside matches that attempt's `summary.txt`.
  - (9.8) and (9.11) were re-read from the night's `parts-summary.txt` (checked by script, below). The sentences whose figures changed were rewritten. I checked the implementer's eight rewrites and agree with each.
  - (9.10) is told as the brief asks: the loaded session's table, the experiment, the night's parts' table, and a nine-row table of the takes on each commit. "What is and is not shown" asserts no cause.
  - (9.3) adds the windowed runner on `82e6e341`, 12 of 12 on each driver.
- **B. COVERAGE.md:1284.** Gives the nine ratios of record and head over base, where they are, and the loaded nine as INDICATIVE. The status cell is updated. The `Run:` line is unchanged.
- **C. Design.**
  - Line 343 no longer says "owed". Line 471 gives the runs of record, and line 473 has one sentence added.
  - Line 489 had one clause changed although none of its figures changed. The clause named (9.11)'s source ("the timing session's indicative takes"), and that source changed. Left alone, the clause would be untrue. The reviewer brief names 16.11 among the places to search for leftovers, so I count the change as in scope, not "more".
- **D. gates/round-3/README.md "The logs".** One line each for `record.txt`, `summary.txt`, the takes of record in `logs/`, `session-2027-01-01/`, `gates-2027-01-01/` and `commits-2027-01-01/`. "None is made yet" is gone. The folder contents named match `ls`: `session-2027-01-01/` holds 150 logs plus `run.out`, `watcher.out`, `summary.txt` and `parts-summary.txt`; `gates-2027-01-01/` holds the 8 attempt folders, the waits and `watcher.out`.
- **E. The records folder.** Updated: the README's table and the paragraph under it, "The bridge's lines", "What is left of the tick", open items 1 and 2, and line 5. `rulings-for-the-owner.md:74` was updated. In `after-the-merge.md`, item 4 and the last section were updated, and the heading became "What waited".
- **F. The checklist.** Three additions, each marked **2027-01-01**. They use the brief's own figures (23.2 against 26.1, 0.89). The notes of 2026-12-31 are byte-unchanged: the diff only appends to each of the three lines.
- **G. `logs/session.txt`.** Untouched: not in the diff.
- **Rules of the text:**
  - Files: `git diff --name-only cb77a350 cc3c4fa2` names the eight documents alone. Nothing under `src`, `data`, `tests/unit` or `tests/integration`, no script, no log, and neither `CLAUDE.md` nor `project.godot`.
  - Paths: no scratch path in any added line (grep for `/private`, `/tmp`, `scratchpad`, `claude-501`, `/Users/`: 0 hits).
  - The owner: no pronoun stands for the owner in any added line (script over the added lines).
  - Git: one commit, HEAD = `cc3c4fa2`, parent `cb77a350`. The message ends with the two trailer lines exactly as given.

## Quality: NOT APPROVED

One Important finding (a false statement left at the head of the record) keeps it from approval. It is a one-sentence mend. Everything else reads true to its source. Section (9) tells one clear story: what is of record, what came first, what is still indicative. The seven other documents agree with it and with each other.

## Findings

### Important 1: the record's own opening still says round 3's timing figures are indicative

- **File and line:** `tests/perf/passes/REPORT.md:7`, outside section (9). This line was not touched by the commit (`git blame`: `4e005933`, 2026-12-31 17:02).
- **As it stands:** "Section (9) is the record of round 3 (the rules W6 to W10 and the forms F10 to F12, design section 16), with its own gates, scripts and logs under `gates/round-3/`: its equality gates are green, and its timing figures come from one session on a loaded machine and are indicative."
- **What is wrong:** After this commit, section (9)'s head paragraph says the timing gates have runs of record and each of the nine reads "within the bound". The file's opening, the first thing a reader meets, says the opposite.
- **Source:** `tests/perf/passes/gates/round-3/logs/summary.txt`. All nine blocks print "... the ratio is within the bound", and none prints INDICATIVE.
- **Why it was missed:** The brief scoped A to section (9), so this is a gap in the brief, not a departure by the implementer. That is why spec compliance stays met.
- **Verified by:** a keyword scan of the whole of `REPORT.md` for "indicative / owed / loaded machine" outside lines 425 to 700, then reading line 7.
- **Mend:** end the sentence with "its equality gates are green, and its timing gates have runs of record on a quiet machine (2027-01-01), each within its bound; the first session, on a loaded machine, stays as the earlier, indicative reading."

### Minor 1: (9.10) says the commit takes' medians "scatter with the takes' loads", but round 1's low readings cannot be told apart from its low loads

- **File and line:** `tests/perf/passes/REPORT.md:623`.
- **As it stands:** "The medians scatter with the takes' loads, where the least takes do not, and no commit keeps a rise: c4's build median, 7.160, stands on five takes made at loads 3.71 to 6.03 that read 6.715 to 7.732, beside one made at 2.96 that read 6.394 ..."
- **What is wrong:** The figures are right. I re-read all six c4 logs: loads 2.96, 4.98, 3.71, 6.03, 5.58 and 5.21, with builds 6.394, 7.136, 7.184, 6.715, 7.410 and 7.732. The difficulty is the "with the loads" reading:
  - Over all 54 logs, the only takes made at a load under 3.29 are round 1's nine, one a tree. All nine read the build low, 6.329 to 6.413.
  - So a low load and the first round fall on the same takes, and the logs cannot separate them.
  - Above that, the load does not order the figures. c3's takes at 5.48 and 5.78 read 6.358 and 6.361, while its take at 4.33 read 7.323.
  - The sentence is not about the loaded session's finding, so it breaks no rule of the brief, and the brief itself asked for "the scatter is the load's". It is still an inference written as a reading. The implementer raised it as concern 1.
- **Source and check:** for each `logs/commits-2027-01-01/cparts-r<round>-<tree>.log`, the log's second line (uptime before the take) against the first "the bridge's build" mean in its `--- moving:` block. I sorted all 54 pairs by load.
- **Mend:** say what the logs show without the link to load. For example: "The medians scatter from take to take while the least takes do not, and no commit keeps a rise: the nine takes of round 1, the only ones made at a load under 3.29, read the build 6.329 to 6.413 on every tree; the takes of rounds 2 to 6, at loads 3.29 to 6.56, read 6.271 to 7.732 on any tree (c4's six: ...)". Keep the c4 detail and "the commits behind it read ...".

### Minor 2: `after-the-merge.md` keeps two forward-looking sentences that its new last section answers without pointing back to them

- **File and lines:** `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/after-the-merge.md`, line 11 (item 4) and the paragraph after the headless table.
- **As they stand:**
  - Item 4: "... wait for a quiet machine. The last section says how, and what the watchers brought ...". It is still in the present tense.
  - The paragraph after the headless table: "That is the machine's other work and perhaps the finding of the record's (9.10) ...; the takes on each commit, on a quiet machine, are what will say."
- **What is wrong:** The file is a dated record of the evening, and the implementer left these on purpose as history. A reader who stops at the headless paragraph is still told that quiet takes on each commit "will say". In fact those takes were made at load 2.75 to 6.56, not on a quiet machine, and read no commit that keeps a rise. The last section states both facts, but nothing in the earlier paragraph points there. The paragraph above the headless table says the same of the paired takes: "they are indicative too until the quiet runs are made".
- **Source:** `logs/record.txt`, "The parts and the bridge's lines" and "What was not measured on a quiet machine".
- **Mend (optional):** keep the history and add pointers: "waited" in item 4, and after "are what will say" add "(they were made at load 2.75 to 6.56 and read no commit that keeps a rise: the last section)".

## Cannot verify from the diff

- **"Staged by path"** (never `git add -A`). The commit's content, eight documents and nothing else, is what staging by path would give. How it was staged is not in the commit. The implementer's shell history would settle it.
- **Claims that rest on the controller's account alone:**
  - the `diff -r` of the head tree against `1372637a`;
  - "the watchers signalled nothing";
  - the three DiagnosticReports before and after.
  These are copied faithfully from `logs/record.txt`, but I did not re-run the `diff -r` and did not list the reports folder.
- **The windowed integration runs' log contents** (`after-the-merge-logs.tar.xz`). (9.3) copies `after-the-merge.md` faithfully: times, loads, totals and the wrapper's line. I did not unpack the archive.

## Checked and found right

- **The nine gate figures** in (9.4) to (9.7), the COVERAGE row, the design's 16.10, the records folder's README and `after-the-merge.md`. Every median with its least and greatest take, every ratio, head over base (0.2391, 0.2396), start over base (0.2689, 0.2698), every load range and every verdict were checked against `logs/summary.txt`. Each sits beside the right figure.
- **The loaded session's figures.** Its ratios (0.8899, 0.8670, 0.1541, 0.0997, 0.7530, 0.5530, 0.7343, 0.8093, 0.8464) and its M1 medians match `logs/loaded-session/summary.txt`.
- **The night session's indicative figures.** Its ratios (0.1575, 0.0987, 0.7702, 0.5697, 0.7337, 0.8085, 0.8559) match `session-2027-01-01/summary.txt`. The "reached 6.32 / 6.67 / 5.86" loads are before-take loads in that summary's tables: 6.32 is a "load before" of M4 idle's takes.
- **The attempts.** The times and loads of all eight attempts, and the ratios of the five set aside, match `gates-2027-01-01/watcher.out` and each attempt's `summary.txt`.
- **The copies of record.** The logs in `logs/` are byte-equal to their sources, checked by `cmp` on one log each from `m4-attempt2`, `m5-attempt5`, `m2-attempt1` and `session-2027-01-01`. File counts are m1 18, m4 48, m5 12 and m2 48, so 126 (derived) is right.
- **The night session's times.** 04:34:21 start, M1's last take 04:38:01, parts after 04:43:23, session end 04:46:17 (`session-2027-01-01/run.out`). Commits 04:46:17 to 04:58:26 (`commits-2027-01-01/run.out`). QUIET at 04:34:21, load 2.29, busy 0 (`watcher.out`).
- **(9.8)'s table and whole ticks.** A script parsed the night's `parts-summary.txt` and compared all 16 data rows (start with share, head with share, head less start): all equal. The blocks' whole ticks also match: 26.164/23.026, 26.169/23.063, 0.589/0.092, 0.595/0.097, 0.549/0.056 and 5.531/4.686.
- **`layered_moving`'s bullet** (4.441 to 3.680, 4.391 to 3.050, 3.268 to 2.622, 0.119 to 0.158, +0.039, 0.430 to 0.047): all match.
- **The refresh counts**, read from the logs by grep: 6371.8 and 4306.6 (12 logs a tree), 3840.0 and 2688.0 (6 a tree), in both sessions. The bodies were "rebuilt in 100 of 100 ticks" and the builds "skipped 118".
- **(9.10)'s night table** (12 cells) matches `parts-summary.txt`. "Equal to a hundredth" holds: the largest gap is 0.006.
- **The commits table.** All nine rows match `commits-2027-01-01/summary.txt`. The commit ids match the header of `commit_parts.sh.txt`. The least builds over all 36 block rows run 6.271 to 6.449, and `layered_moving` timed's greatest median is `start`'s 7.306.
- **(9.11)'s tables.** The `moving` and `rest` rows match, with every timed part of each "of it" column (script). The idle unmarked row matches (0.053 at 94.6 %, 0.002 at 3.6 %, 0.000, 0.000). In `rest`, every gas step and every powder part is 0.000.
- **The derived M5 medians**, recomputed from the `forms, after ticks:` line of the twelve `m5-r*-*.log` of record: gas 8.600 and 9.7965, heat 1.4555 and 1.585. The shares 62.2, 26.8 and 10.5 percent are right. Every take of record prints the walk line "chunks active mean 64.0, max 64; ... 476.0, max 476".
- **An automated figure check.** Every decimal figure and clock time in the commit's added lines (519 tokens) was searched for in the sources or the removed text. The only ones not found are the derived M5 figures and c4's 6.715, both verified above.
- **Leftovers outside the changed lines.** A keyword scan of all eight files found none. The hits that remain were either rewritten or stand as dated history, marked as such: PS3-R20 in the rulings at line 53, the SDD README's table row at 116, and design 469's "no windowed run is owed", which is the plan's rule. The one hit that is neither is Important 1, which sits in `REPORT.md` outside the files' changed lines.
