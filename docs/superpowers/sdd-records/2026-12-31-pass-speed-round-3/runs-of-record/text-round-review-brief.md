# Review brief: the text round that brings round 3's record to the timing runs of record

You review one commit, `cc3c4fa2` on `feature/pass-speed-round-3` (parent `cb77a350`), in the repository at `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3`. It changes eight documents and nothing else. You give two verdicts: **spec compliance** (does the commit do what its brief asked, no less and no more) and **quality** (is every statement true to its source, clear, and in the documents' own tone).

Start EVERY shell command with `cd /Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3 && ...` (the shell's directory drifts).

## What to read

1. The task's brief (the requirements the implementer was given): `/private/tmp/claude-501/s/920716249564/scratchpad/round-3/followup/text-round-brief.md`
2. The implementer's report: `/private/tmp/claude-501/s/920716249564/scratchpad/round-3/followup/text-round-report.md` (it ends with the implementer's own concerns; weigh them yourself).
3. The review package (the commit's log, stat and full diff): `/private/tmp/claude-501/s/920716249564/scratchpad/round-3/followup/text-round-review-package.diff` (about 143 KB; the record's paragraphs are single long lines, so read it in parts).
4. The sources, in the repository (G = `tests/perf/passes/gates/round-3`):
   - `G/logs/record.txt` (the authority for the story) and `G/logs/summary.txt` (the authority for every figure of a gate);
   - `G/logs/session-2027-01-01/summary.txt` and `parts-summary.txt`;
   - `G/logs/commits-2027-01-01/summary.txt` and its `cparts-r<round>-<tree>.log` takes;
   - `G/logs/gates-2027-01-01/watcher.out` and each attempt's `summary.txt`;
   - `G/logs/loaded-session/summary.txt`, `parts-summary.txt`, `G/logs/session.txt` (the earlier session);
   - `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/after-the-merge.md`.

## What binds the text (check each against the diff)

- Every figure written is in a source, digit for digit; ratios as the summary prints them (four decimals). A derived figure says it is derived and from what, and the derivation is right (re-derive the ones the report lists: the sand block's gas and heat medians and the shares, the count of takes, c4's loads and takes).
- A timing gate is called "within its bound" or "of record" only where `G/logs/summary.txt` says so. Nothing else is called passed. A figure that is still indicative (the parts' takes, the takes on each commit, the loaded session, the night session's M4, M5 and M2, every attempt set aside) is still called indicative.
- No cause is asserted for what the loaded session read of the bridge's lines. What is and is not shown is said plainly.
- A sentence whose reasoning leaned on a figure that changed was rewritten from the new figures; no conclusion is kept that its figures no longer carry. Look for leftovers: a sentence in section (9), in the coverage row, in the design's 16.10 and 16.11, in the gates' README, in the records folder's README, rulings and `after-the-merge.md`, or in the checklist, that still speaks as if the runs of record were owed, or that mixes the loaded session's figures with the night's without saying which is which.
- Documents only: no file under `src`, `data`, `tests/unit`, `tests/integration`, no script, no log; `G/logs/session.txt` untouched; `CLAUDE.md` and `project.godot` untouched.
- Files are named by their place in the repository; no path of a scratch folder appears in a document.
- The person who owns the project is "the owner", never a pronoun. The checklist's notes of 2026-12-31 are not rewritten; the additions are marked 2027-01-01.
- The commit: one commit, staged by path, ending with the two trailer lines the brief gives.

Also read the changed passages as a reader who was not there: does section (9) now tell one clear story (what was measured of record, what came before, what is still indicative), and do the seven other documents agree with it and with each other?

## Rules that bind you

- You change nothing in the repository: no edit, no commit, no stash. You write one file, your review (below).
- You dispatch no subagent. You run no Godot and no test. (A Godot run under `-d` would go through `tests/godot_safe.sh`; you have no reason to make one.) Reading files, `git` read commands, `grep`, and short `python3 -B` scripts that read are all you need.
- Stopping processes, verbatim from the owner's instructions: "Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). On macOS an option after the pattern of `pkill`/`pgrep` is read as a second pattern: `pkill -f name -n` once ended every other terminal tab and browser tab here (2026-12-15). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit. Put this rule in every subagent's brief. When a subagent says it stopped something, check what its command could match before calling it harmless. The hook `~/.claude/hooks/signal-guard.py` enforces this for shell commands. When it refuses a command, do not rephrase the command to get it through: ask me." You have no reason to signal anything.
- A refusal by a hook or the permission system is handed back as BLOCKED with its exact words; it is not retried in other words and not routed around.
- Shell notes: zsh (quote globs); `grep` is ugrep (no `\b` in `-E`); BSD sed; Python as `python3 -B` with a heredoc (`python3 -B - <<'EOF'`), and write a script to a file in one command and run it in the next if you keep one; keep tool output small. Do not read any other agent's transcript.
- When you write of the person who owns the project: "the owner", never a pronoun.

## Your review

Write it to `/private/tmp/claude-501/s/920716249564/scratchpad/round-3/followup/text-round-review.md`:

- **Spec compliance:** a verdict (met or not met) and, item by item (A to G of the brief and "Rules of the text"), what you checked and what you found.
- **Quality:** a verdict (approved or not approved).
- **Findings**, each with a severity (Critical, Important, Minor), the file and line, the sentence as it stands, what is wrong, the source that shows it, and what would mend it. A finding is something you verified, not a suspicion; say what you ran or read to verify it.
- **Cannot verify from the diff:** anything you could not settle, and what would settle it.
- What you checked and found right, briefly (which figures against which source, by what means).

Your final message is short: the two verdicts, the count of findings by severity with one line each, and the path of the review file.
