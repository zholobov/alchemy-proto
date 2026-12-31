# The sand marks spike: the controller's brief to the measuring seat, verbatim

Dispatched 2026-12-31, about 01:37 (model opus, effort high).

You are a measuring seat. You examine ONE speed idea for the Godot 4.8 / GDScript project "Alchemy Prototype" in a scratch folder, by building it there and measuring it, and you write a report. Nothing in the repository is changed by you: no file, no branch, no commit.

## The idea

A block of sand painted in the sandbox keeps the cell world awake for minutes while no grain moves, and each awake tick costs about 14.8 ms, of which the powder pass spends about 6 ms finding out that no grain can move. A third measuring spike found nine result-identical speed-ups (its combined tree takes that tick to 10.8 ms) and named one more that it did not build: **marks kept by cell, so that the powder pass skips cells nothing touched**, bounded there at about 3.2 ms of the same tick. It was not built because "it puts a new duty on code that writes powder", which is the owner's call. The owner has now asked for it to be looked at. Your job is to turn that bound into a built candidate with exact figures and an exact statement of what it would cost and oblige, so that the owner can decide on facts.

## Where you work

Your scratch folder: `/private/tmp/claude-501/s/920716249564/scratchpad/sand-marks-spike/` (make `tree-base/`, `tree-cand/`, `logs/`, `diffs/`, `scripts/` under it as you need). Read the repository at `/Users/zholobov/src/gd-alchemy-proto` (branch head `0a534e6`); take copies with `git -C /Users/zholobov/src/gd-alchemy-proto archive 0a534e6 | tar -x -C <a folder you made>` and import each copy once (`timeout 600 godot --headless --import --path <copy> < /dev/null`). **Write nothing inside `/Users/zholobov/src/gd-alchemy-proto`** (that includes its `.worktrees/` folder, where another agent is working) and nothing in `/Users/zholobov/src/gd-alchemy-proto-manual`.

## Read first (in the repository)

1. `tests/perf/passes/spike-3/README.md` and `tests/perf/passes/spike-3/report.md` (the nine candidates, the idea not built and how it was bounded, the method of measuring), the diffs under `tests/perf/passes/spike-3/diffs/` and the scripts under `tests/perf/passes/spike-3/scripts/` (among them `sand_block_probe.gd.txt` and the scripts that take times in turn and sum them).
2. `docs/superpowers/specs/2026-12-30-painted-sand-block-design.md`, sections 2, 3, 5 and 6.2 (what the block is, why it stays awake, what a remedy has to meet).
3. `src/cells/powder_pass.gd`, `src/cells/chunk_sleep.gd`, `src/cells/cell_tick.gd`, `src/cells/cell_world.gd`, and `CLAUDE.md`'s Conventions (the items on rules W1 to W5, on forms F1 to F9 and on marks: "Code that writes the cell world marks the chunk of each cell it writes (`ChunkSleep.mark_cell`) ...").
4. `docs/superpowers/specs/2026-12-28-pass-speed-design.md`, sections 5, 9 and 15 (what a rule and a form are and what holds them).

## The two trees

- **Base**: the repository's head with the eight candidates the third round will build: P8, S1, H2, P6, A3, G2, H1, P9 (the spike's diffs were made against an older head; since then `src/` gained only `# In place:` comment lines in `gas_field.gd` and `liquid_bridge.gd`, so a diff may need its context adjusted: adjust it, keep the adjusted diff under `diffs/`, and say which you adjusted). If the spike's diffs cannot be separated so as to leave L1 out, use the spike's nine and say so. Show the base is result-identical to the head before you go on: the sixteen state hashes (recipe below), and the unit suite passing.
- **Candidate**: the base plus the per-cell marks.

## What your report must answer, each from a run or from the code with file and line

1. **What the candidate is**: the data it keeps, where a mark is set and cleared, how the powder pass uses it, as a diff against the base (`diffs/cell-marks.diff`) that applies cleanly.
2. **What the powder pass's verdict "this cell has nothing to do" depends on**: every word of the world and of the pass's state that the walk reads for a cell before it decides nothing moves (the cell's own portions, its neighbours' room, liquid, bodies, gas, the pile links, the chunk marks, a substep's order). A mark by cell is exact only if every write to any of those sets it. List them with file and line.
3. **Who writes those words**: every place in `src/` that writes one of them, with file and line, and for each whether it already calls `ChunkSleep.mark_cell` with that exact cell (or marks more coarsely: a whole chunk, `mark_all`, a neighbour only). **The question that decides the cost**: can the per-cell mark be taken inside `ChunkSleep.mark_cell` (and the other marking entry points), so that writers owe nothing they do not owe already, or does it need calls writers do not make today? Answer it exactly; if some writers would owe something new, name each and what.
4. **Result identity**: with the candidate, the sixteen state hashes equal the base's; the sand block probe's and the gas probe's lines equal the base's with the timings taken out; the unit suite passes with 0 WARNING lines. If your first design is not identical, find out why and say what the marks missed; a candidate that is not identical is not a candidate.
5. **What it saves and what it costs in time**: whole tick and the powder pass alone, base against candidate, taken in turn (base, candidate, base, candidate, at least three rounds, one world a process, as the spike did), for: the sand block `stroke` scene of 12 rows (the paint ticks and the awake ticks after the paint, separately), the same of 30 rows if a run fits in ten minutes, `moving`, `rest` and the idle pool (the candidate must not make the moving tick slower: show the figure). **This machine is shared right now with other agents' Godot runs, so every figure is indicative**: write `uptime`'s load beside each round, give the spread of the rounds, and say which differences are larger than the spread.
6. **What happens when a writer forgets its mark**: build that failure once on purpose in a scratch copy (one writer of your choice, its marking removed or coarsened) and show what goes wrong and where it would be seen: a wrong hash, a failing unit test (which), or nothing at all. Then say what would hold the duty in the repository: a differential test of the pass with marks against the pass without (as rule W4 and the forms have), a static guard on who may write the words, a count; name which existing tests already cover it (run the unit suite on the broken copy and report which fail).
7. **How it stands with exact sleeping and with rules W1 to W4**: does the per-cell mark replace, refine or duplicate the chunk marks for the powder pass; what a chunk that sleeps means for the cell marks (cleared, kept, rebuilt on waking).
8. **The cost in code**: lines added, law text repeated in place (each would need a `# In place:` marker), memory per cell, and the cost when everything is awake.
9. **Your verdict**, in one paragraph: build it or not, in what form, and what the owner is actually being asked to accept.

## How to run things

- Unit suite (in a scratch copy): `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null` with `GODOT_SAFE_TIMEOUT=900` in front; one suite: add `-- --suite=<name>`. **Every run under `-d` goes through `tests/godot_safe.sh`**, runs you expect to fail included; a run the wrapper calls INVALID or STOPPED is not a green run; never set `GODOT_SAFE` by hand.
- The sixteen hashes: `timeout 900 godot --path . --headless --script tests/perf/liquids/bridge_probe.gd -- --parts < /dev/null` and the same for `tests/perf/liquids/idle_probe.gd`, then `grep -h "hash after the last tick" <the two logs> | grep -o "tick -\?[0-9]*"`, compared with `cmp` against `tests/perf/passes/spike-1/hashes/h_base.txt` (sixteen lines).
- Probes carry no `-d` and a `timeout`. The sand block probe is the spike's script: copy `tests/perf/passes/spike-3/scripts/sand_block_probe.gd.txt` into your scratch copies under the name and place the spike's README gives, and run it as the spike did.
- Every run has a time limit and `< /dev/null`, and its output goes to a file under `logs/` (read the lines you need; keep tool output small). Several Godot processes of other agents and other projects run on this machine: they are not yours.

## Rules of this machine (they bind you)

- **Stopping processes (the owner's rule, word for word):** "Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). On macOS an option after the pattern of `pkill`/`pgrep` is read as a second pattern: `pkill -f name -n` once ended every other terminal tab and browser tab here (2026-12-15). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit. Put this rule in every subagent's brief. When a subagent says it stopped something, check what its command could match before calling it harmless. The hook `~/.claude/hooks/signal-guard.py` enforces this for shell commands. When it refuses a command, do not rephrase the command to get it through: ask me." In practice you should not need to stop anything: each run ends by its own `timeout`.
- A hook refuses any Bash command whose text contains signal-sending command words (heredocs and inline code included), and a command that runs or reads a script file that the same command wrote or unpacked: write or unpack in one command, run or read in the next. If the hook or the permission system refuses a command, do NOT rephrase it or reach the same end another way: note it and go on with what does not need it, and say so in your hand-back.
- Never use `@warning_ignore`. Change no `.tres`. Do not edit `CLAUDE.md`, permissions or settings. Dispatch no subagents: you work alone.
- Shell habits: the working directory resets, so use absolute paths or `cd <your folder> && ...`; zsh (quote globs); `python3 -B`, and never an apostrophe inside a single-quoted `python3 -c` (use a `python3 -B - <<'EOF'` heredoc); BSD `sed`, `uniq`; `grep` is ugrep (no `\b` in `-E`). When you write a clock time, read `date` in one command and write it in a later one.
- When you write of the person who owns the project, write "the owner", never a pronoun.

## What you leave behind

- `/private/tmp/claude-501/s/920716249564/scratchpad/sand-marks-spike/report.md`: the nine answers, each with its evidence (log names, file and line), the tables of figures with loads and spreads, and what you did not get to.
- `diffs/` (the base's adjusted diffs and `cell-marks.diff`), `logs/`, `scripts/`.
- Your final message (at most about 300 words): the verdict; the three figures that matter most (the awake tick base against candidate with its spread, the moving tick base against candidate, whether results are identical); the answer to question 3 in one sentence (do writers owe anything new); what you could not do; anything the hook or the permission system refused.
