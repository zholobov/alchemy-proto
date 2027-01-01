# Brief: round 3's record takes the timing gates' runs of record (text only)

Project: a Godot 4.8 / GDScript prototype. Round 3 of the "pass-speed" work (rules W6 to W10, forms F10 to F12 in the cell world's CPU passes, every result identical) is merged. Its record, `tests/perf/passes/REPORT.md` section (9), was written on 2026-12-31 from ONE timing session made on a LOADED machine: every ratio was inside its bound and every one was called INDICATIVE, no timing gate was read as passed, and the runs of record on a quiet machine were "owed". It also carries a finding in (9.10): the bridge's build, apply and handoffs read 3.3 to 7.9 percent more on `head` than on `start`.

In the night to 2027-01-01 the controller's watchers made the runs of record. Your job: bring the record and the documents that repeat it up to what those runs read. **Text only: you change no file under `src`, `data`, `tests/unit`, `tests/integration`, no script, no log, and you run no Godot and no test.**

Start EVERY shell command with `cd /Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3 && ...` (the shell's directory drifts). Branch `feature/pass-speed-round-3`, head `cb77a350`.

## Your sources (read these first, whole; copy figures digit for digit)

G = `tests/perf/passes/gates/round-3`

1. `G/logs/record.txt`: the controller's account of the runs of record: what is of record, how the takes were made, which attempts were set aside and why, the parts, what was not measured. **It is the authority for the story.**
2. `G/logs/summary.txt`: the summary script's own reading of the takes of record (nine figures: medians, least and greatest take, ratio, bound, loads, "the ratio is within the bound", the state hash lines). **It is the authority for every figure of a gate.**
3. `G/logs/session-2027-01-01/summary.txt` and `parts-summary.txt`: the night's whole session (its M1 takes are the ones of record; its M4, M5, M2 are indicative) and its parts' takes (load 2.86 to 4.73 before a take: indicative, but far quieter than the first session's).
4. `G/logs/commits-2027-01-01/summary.txt`: the bridge probe's takes on each commit of the round (load 2.75 to 6.56: indicative).
5. `G/logs/gates-2027-01-01/watcher.out` and each attempt's `summary.txt`: every attempt of M4, M5 and M2.
6. The earlier session, for what stays as history: `G/logs/loaded-session/summary.txt`, `parts-summary.txt`, `G/logs/session.txt`.
7. `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/after-the-merge.md`: what was done after the merge on 2026-12-31 (the windowed integration runner on both drivers, 12 of 12 each; the checklist's single takes).

## What to change

**A. `tests/perf/passes/REPORT.md`, section (9)** (from line 425; sub-sections (9.1) at 429, (9.3) 474, (9.4) 492, (9.5) 505, (9.6) 516, (9.7) 529, (9.8) 541, (9.10) 587, (9.11) 608).
- The section's head paragraph and (9.1): the timing gates now have runs of record, made on 2027-01-01 on a quiet machine, and each reads within its bound; say when, on which trees, by which scripts, at which loads, and point to `logs/record.txt` and `logs/summary.txt`. The loaded session of 2026-12-31 stays as the earlier, indicative session (one or two sentences and its ratios; do not delete its story, shorten it).
- (9.4) to (9.7): each gate's figures are the figures of record (start median, head median, ratio, bound, takes, loads, the summary's reading). Keep the loaded session's ratio beside each as the indicative reading that came first. For M4, M5 and M2 say in a sentence how the run of record was taken (an attempt kept or set aside by the loads alone; how many attempts; that each attempt set aside read inside its bound too), from `record.txt`.
- (9.8) and (9.11) (each part; what is left and what it is made of): these were written from the loaded session's parts' takes. Re-read every figure there against the night's `parts-summary.txt` and replace it with the night's (say its load, 2.86 to 4.73, and that it is indicative for the parts; the whole ticks of record are M1's). If a sentence's reasoning leaned on a share or a difference that has changed, rewrite the sentence from the new figures; do not keep a conclusion its figures no longer carry.
- (9.10): the finding on the bridge's lines is told as it now stands: what the loaded session read (keep its table or shorten it), the controller's experiment of 2026-12-31 (as written), and what the night's takes read: the parts' takes (the three lines equal on `start` and `head` to a hundredth of a millisecond in both moving scenes, plain and timed: give the figures) and the takes on each commit (the build's least take 6.27 to 6.45 ms on every one of the nine trees; give a small table of the nine medians and least takes for one block, and say the medians' scatter is the load's, e.g. c4's, which the commits behind it do not keep). **Assert no cause for the loaded session's reading.** Say plainly what is and is not shown: the difference was read on a loaded machine and is not read at a load of 2.9 to 4.7; no take of the parts was made at a load under 3 throughout.
- (9.3): add that the integration runner was run windowed on both drivers after the merge, on `82e6e341`: 12 of 12 on each (from `after-the-merge.md`), not owed.
- Anywhere in (9) that says a timing figure is indicative, not read as passed, or owed: make it true of today. Use the summary's own words for a gate: "within the bound", "of record". A figure that is still indicative (the parts, the takes on each commit, the loaded session) is still called indicative.

**B. `tests/COVERAGE.md`**, the gates' row of round 3 (line 1284, "16.10, the gates"): the timing gates of record with their nine ratios and where they are; the `Run:` line does not change.

**C. `docs/superpowers/specs/2026-12-28-pass-speed-design.md`**: the "As built" and "Measured" paragraphs of 16.10 (lines 471 and 473) and the opening paragraph of section 16 (line 343) where it says the runs of record are owed; 16.11 (line 489) only if a figure it quotes has changed. Small: the design says what was measured and points to the record.

**D. `tests/perf/passes/gates/round-3/README.md`**, "The logs" (lines 24 to 26): name `logs/record.txt`, `logs/summary.txt`, the takes of record in `logs/` itself, `logs/session-2027-01-01/`, `logs/gates-2027-01-01/`, `logs/commits-2027-01-01/`; "None is made yet" is no longer so. One line each.

**E. `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/README.md`**: the timing table and the paragraph under it ("every one is INDICATIVE"), the paragraph "The bridge's lines", "What is left of the tick" if a figure changed, and the open items 1 and 2 (the runs of record: made; the bridge's lines: what the night's takes read and what is left).
Also `rulings-for-the-owner.md` in the same folder: the line on PS3-R20 near the end ("The runs of record on a quiet machine are still owed.") and `after-the-merge.md`'s last section ("What waits for a quiet machine"): say what the watchers brought, in the file's own tone.

**F. `doc/notes/2026-11-02-manual-checklist-integer-build.md`**: the notes marked **2026-12-31** (in the head paragraph, item 34 and the line that begins "- While liquid moves a tick takes about 107 ms") say the round's paired takes are indicative and give 25.5 against 28.6 ms. Add what the run of record reads (the moving tick 23.2 against 26.1 ms on a quiet machine, 0.89) in a short addition marked **2027-01-01**; do not rewrite the notes of 2026-12-31.

**G.** `tests/perf/passes/gates/round-3/logs/session.txt` is the loaded session's account and a log: do not edit it.

## Rules of the text

- Every figure you write is in one of the sources above, digit for digit. Ratios as the summary prints them (four decimals). Where you derive a figure (a difference, a percentage), say it is derived and from what.
- A timing gate is "within its bound" and "of record" only where `logs/summary.txt` says so. Nothing else is called passed.
- No cause is asserted for what the loaded session read of the bridge's lines.
- Plain words, short sentences, the record's own tone; paragraphs as single lines as the files have them. The person who owns the project is "the owner", never a pronoun.
- Paths: files are named by their place in the repository. No path of a scratch folder.
- Do not touch `CLAUDE.md`, `project.godot`, any file under `src`, `data`, `tests/unit`, `tests/integration`, any script or log.

## Rules that bind you

- You dispatch no subagent.
- Edits by the Edit or Write tool (these are documents: a short script edit of a document is allowed where an exact replacement is long, but never of a file under `src` or `tests/unit`).
- No Godot run, no test run. (If you ever had to run Godot under `-d`, it would go through `tests/godot_safe.sh`; you have no reason to.)
- Stopping processes, verbatim from the owner's instructions: "Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). On macOS an option after the pattern of `pkill`/`pgrep` is read as a second pattern: `pkill -f name -n` once ended every other terminal tab and browser tab here (2026-12-15). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit. Put this rule in every subagent's brief. When a subagent says it stopped something, check what its command could match before calling it harmless. The hook `~/.claude/hooks/signal-guard.py` enforces this for shell commands. When it refuses a command, do not rephrase the command to get it through: ask me." You have no reason to signal anything.
- A refusal by a hook or the permission system is handed back as BLOCKED with its exact words; it is not retried in other words and not routed around.
- Shell notes: zsh (quote globs); `grep` is ugrep (no `\b` in `-E`); BSD sed; Python as `python3 -B` with a heredoc (`python3 -B - <<'EOF'`); keep tool output small. Do not read any other agent's transcript.
- Git: stage by path (never `git add -A` or `git add .`), one commit on `feature/pass-speed-round-3`, no push, no stash, no merge. The commit message ends with exactly these two lines:
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`
  `Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV`

## Before you hand back

- `git diff --stat cb77a350 HEAD` names only the documents above.
- Search the changed files for what is no longer true: `grep -n -i 'owed\|INDICATIVE\|indicative\|not read as\|none is made\|no gate' <file>` and read each hit in its sentence.
- Re-read each gate's figures in (9.4) to (9.7) against `logs/summary.txt` once more, line by line.

## Your report

Write the full report to `/private/tmp/claude-501/s/920716249564/scratchpad/round-3/followup/text-round-report.md`: per file, what changed (sub-section by sub-section for the record); every derived figure with its derivation; every sentence whose conclusion you rewrote because its figures changed, old and new; anything in the sources that did not agree with another source; anything you left unchanged on purpose. Your final message is short: status (DONE, DONE_WITH_CONCERNS, NEEDS_CONTEXT or BLOCKED), the commit id, the files changed, and your concerns.
