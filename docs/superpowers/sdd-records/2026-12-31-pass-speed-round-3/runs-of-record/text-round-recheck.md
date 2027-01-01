# Re-check of commit c27e3225 (mends to the text round on the runs of record)

Scope: the three findings of text-round-review.md and the truth of the mends against their sources. Nothing changed in the repository; no Godot run; one read-only Python script over the 54 logs.

## Verdicts

1. Important 1: ADDRESSED.
2. Minor 1: ADDRESSED.
3. Minor 2: ADDRESSED.
4. Commit scope and trailers: as asked.

## 1. Important 1 (REPORT.md line 7)

- Line 7 now ends: "its equality gates are green, and its timing gates have runs of record on a quiet machine (2027-01-01), each within its bound; the first session, on a loaded machine, stays as the earlier, indicative reading."
- `logs/summary.txt`: nine blocks, each with "6 (or 12) takes a tree (the gate's 6/12): the ratio is within the bound" (lines 30, 62, 99, 133, 167, 204, 239, 264, 287); none prints INDICATIVE. The loads over each block's takes (summary.txt "load over every take of this figure") are 1.86 to 2.98 at most, so "quiet machine" holds for the nine. `record.txt` agrees: M1 at 2.28 to 2.67, M4 attempt 2 at 2.32 to 2.85, M5 attempt 5 at 1.86 to 2.98, M2 attempt 1 at 2.42 to 2.90, each "of record".
- Keyword scan of REPORT.md lines 1 to 424 for indicative / owed / loaded / quiet / round 3 / section (9): the hits are line 7 (now mended), line 55, 166, 227 ("No windowed run was owed": about integer-stage text, not timing), lines 202, 277, 350, 362 (round 1 and round 2 machine-load notes and the unit-suite soak "owed since Task 1": not round 3's figures), line 73 ("Round 3's takes ran while the load rose (8.21 to 12.89)": in round 1's section, about an older set of takes that sit in a rule for the means, not about section (9)'s gates) and line 190 (the numbers 9.771 etc., not section (9)). No sentence in lines 1 to 424 says round 3's timing figures are indicative or its runs of record owed.

## 2. Minor 1 (REPORT.md line 628 paragraph)

Script: for each of the 54 `cparts-r<round>-<tree>.log`, load = first load average on line 2; build = the first "the bridge's build alone ... mean X ms" after the line starting `--- moving:` (the plain block). Every figure of the new sentences re-derives:

- Round 1: 9 takes, 9 distinct trees, loads 2.75 to 3.26, builds 6.329 to 6.413. Matches "the nine takes of round 1, one a tree and the only ones made at a load under 3.29 (2.75 to 3.26), read the build 6.329 to 6.413". The nine takes under 3.29 are exactly round 1's (the list of takes under 3.29 is round 1, c1 to head and start).
- Rounds 2 to 6: 45 takes, loads 3.29 to 6.56, builds 6.271 to 7.732. Matches.
- c3: round 4 at load 5.48 read 6.358, round 6 at 5.78 read 6.361, round 2 at 4.33 read 7.323. Matches. (Its round 3 take, at 4.29, read 6.314 and round 5, at 5.18, read 7.316: not named, the sentence says "does not order", and the Pearson correlation of load with build over the 45 takes of rounds 2 to 6 is 0.013, so the claim stands.)
- c4: loads 2.96, 4.98, 3.71, 6.03, 5.58, 5.21; builds 6.394, 7.136, 7.184, 6.715, 7.410, 7.732; median 7.160. The five takes above 3.5 lie at loads 3.71 to 6.03 and read 6.715 to 7.732; the one at 2.96 read 6.394. Matches.
- Medians behind c4: c5 6.697, c6 6.720, c7 6.536, head 6.412. Matches (and the table rows above it).
- Link to load: the paragraph no longer asserts one. "The medians scatter from take to take" is the reading; "What the scatter follows is not shown by these takes"; "A low load and the first round fall on the same nine takes, so the logs cannot tell the two apart". No cause is given for the loaded session's reading.
- Agreement with "What is and is not shown": that paragraph says the loaded session read 3.3 to 7.9 percent more on head at 7.61 to 8.77, the night's parts' takes (load 2.86 to 4.73 per `parts-summary.txt`) do not read it, no commit keeps a rise, no cause asserted, and not measured: a parts' take under 3 throughout (greatest 4.73, 6.56 for the commits; `record.txt` "What was not measured on a quiet machine"). The two paragraphs do not conflict; the new one is the same position (not shown) applied to the scatter.

## 3. Minor 2 (after-the-merge.md)

- Line 8 (item 4) now says "waited for a quiet machine", keeping "The last section says how, and what the watchers brought".
- Line 12 keeps the evening's sentence "they are indicative too until the quiet runs are made" and adds "(made in the night to 2027-01-01: the last section)".
- Line 36 keeps "are what will say" and adds "(Added on 2027-01-01: those takes were made at a load of 2.75 to 6.56, not on a quiet machine, and read no commit that keeps a rise; the night's parts' takes read the bridge's lines equal on the old and the new head: the last section.)".
- Sources: takes on each commit at load 2.75 to 6.56 (my script; `record.txt` line 83); no commit keeps a rise (REPORT.md (9.10) and `record.txt`: the build's least take 6.27 to 6.45 on all nine trees, and my medians above: no commit's median stays above start's 6.380 beyond c4's, which the same paragraph shows to be scatter, and head reads 6.412); parts' takes: build, apply and handoffs equal on start and head to a hundredth of a millisecond (`record.txt` lines 78 to 82; start is the pre-round head `0a534e6`, head is `3e352c14`: "old and new head" is right). The last section ("What waited for a quiet machine" and "What the watchers brought") exists and holds these.
- The evening's text is kept; only the pointers were added. The last section's heading is in the past tense, and it agrees.

## 4. Commit scope and trailers

`git show --stat c27e3225`: two files only, `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/after-the-merge.md` (3 lines) and `tests/perf/passes/REPORT.md` (2 lines), parent `cc3c4fa2`. The message ends with `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV`.

## New findings in the changed lines

None. One observation, not a finding: `after-the-merge.md` line 77 (not in the diff) still says "What it brings is written here and into the record's section (9) when it is in", a present tense that the next paragraph answers at once.

## Could not verify

- Whether the staging was by path (not in the commit); the controller's remarks on the watchers signalling nothing and the DiagnosticReports count (three before and after) rest on `record.txt` alone.
- The "quiet machine" of the gates is taken from the loads the logs print (1.86 to 2.98); I did not check the machine's other processes.
