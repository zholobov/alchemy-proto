# The painted sand block, round 2: the third route

## Where this fits

The controller checked round 1 against your logs (the ticks, the unit totals and wrapper lines, the sixteen hashes, the gas probe lines, each tree against its diff): the figures hold. Your point 3 leaves the design draft without a complete remedy: the best measured change (G) still ends the painting with pores 33 percent over the share, by a route you found and did not measure. This round measures the candidate for that route, so the draft offers the owner a complete remedy on measured facts, or says on measured facts that there is none. Nothing is built in the repository; the owner decides after the playtest of 2027-01-03.

`report.md` stays as it is (do not edit it). This round's report is a second file.

## The candidate

Gas design 4.5 says: "Pooling last means every tick ends levelled, and a tick with no transport leaves no pending imbalance behind." The paint's displacement breaks that between two ticks: it leaves its exits far over the body's pressure, and the next gas pass's links read them before pooling levels them.

**The levelling (I):** a tick whose inputs displaced gas levels its bodies of free gas before the pile links read them. The tick's usual pooling at the end of the pass stays where it is.

Build it the smallest way you can defend. One shape, as a starting point and not an order: the paint's displacement sets a flag the gas pass reads; in `GasPass.run`, when the flag is set, the field is brought up to date as pooling needs it, `pooling.run` runs once, then the snapshot and the links run as they do now; the sky ledger holds the sum of both pooling runs; the flag is cleared. Say exactly what you built and why, which paints set the flag (every paint whose displacement moved gas, of any substance class, is the generic reading; say so if you had to narrow it and why), and what a paint tick costs with it in milliseconds.

## The trees

Each is the start with one diff (`diffs/variant-<X>.diff`):

- **I**: the levelling alone.
- **J**: A + C + I (G with the levelling). The main candidate.
- **K**: A + I. **L**: C + I. These two only say which parts are needed.
- **M**: J + E (H with the levelling).

## What to measure

- **I and J, the full matrix:** `stroke` 12, `stroke` 30, `events` 12, `pour`, `steam`: ticks awake after the last paint, pore gas at the painting's end, air conserved (say how the two pooling runs book in the sky ledger, and that the books still close every tick), the top-to-floor pressure profile at sleep, the awake tick's cost and the paint tick's cost. Then the checks: the sixteen hashes, the gas probe's lines, the unit suite through the wrapper (the failing tests by name, grouped as in round 1).
- **K and L:** `stroke` 12, `events` 12, `pour` only. No checks.
- **M:** `stroke` 12, `stroke` 30, `events` 12, `pour`, `steam`, and the unit suite only.

## Three questions the draft needs answered

1. **If J is not clean** (pores more than about 3 percent over the share when the painting ends, or `stroke` 12 awake for more than a few dozen ticks): where does the rest come from? Use the analysing run as you did for G. If one further small change follows from what it shows, build and measure it as **N** with J's matrix and checks. One such step, not a search.
2. **Sand painted where the blob has no free exit** (your "untested risk under A"). Choose the smallest honest scene, for example the last free cells above a laid block, closed in by walls or a lid; say what the scene is. Report ticks awake, pore figures and air conserved for the start, G and J. If such a scene cannot be made without being artificial, say so and why.
3. **A sealed vessel.** The same `stroke` 12 with the sky closed, if the probe can close the vessel (a lid of wall cells under the sky row, or the sky cells off): the start against J. Report the vessel's free-air pressure when the painting ends and when the world sleeps, the pore pressure, ticks awake, air conserved. This says whether J keeps "painting matter into a sealed vessel raises its pressure", and what the sealed case costs.

## How to work, and the rules that bind you (the owner's; not negotiable)

Everything from round 1's brief holds; it is repeated here so this file stands alone.

- Work under `/private/tmp/claude-501/s/920716249564/scratchpad/sand-variants/` only. New trees are copies of your `start/`. **Never edit, stage or commit anything in `/Users/zholobov/src/gd-alchemy-proto` itself**, never touch `/Users/zholobov/src/gd-alchemy-proto-manual`, and do not edit any folder under `.../scratchpad/` but your own (`ps-ctl/` and `pass-spike-3/` are read-only).
- The probes run without `-d`, each with a time limit (`timeout`). Every run under `-d` goes through the tree's `tests/godot_safe.sh`. Run one Godot process of yours at a time, never two. Write `uptime` beside every timed run. The counts and the ticks are your primary facts; milliseconds are secondary.
- **Stopping processes.** Signal only a process that you started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid). Give every run a time limit. Other Godot processes on this machine belong to other projects (`gd-endless-drive` with a binary named `godot_checks` and its GUT runs, `gd-wfc-fps`, `gd-experiment-tetrorpg`, the peninsula trees): never signal them and never change their priority. A hook (`~/.claude/hooks/signal-guard.py`) refuses shell commands that contain such words, a command that writes a script and runs it in one go, and a command that runs a script whose text holds such a word: write a script in one command (or with the file tool) and run it in the next. If the hook refuses a command, do not rephrase it to get it through: stop that line of work and say so in your report.
- **A Godot run must never abort the engine.** Every run under `-d` goes through `tests/godot_safe.sh`, runs you expect to fail included. Never set `GODOT_SAFE` by hand (`GODOT_SAFE_TIMEOUT` and `GODOT_SAFE_MAX_ERRORS` are allowed).
- Never use `@warning_ignore`. GDScript only. Change no `.tres`. Do not push, commit, or open anything outside your scratch folder.
- Do not dispatch subagents. Do not read other sessions' transcripts.
- Write your report with the file tool, not with a shell command.
- When you write about the person who owns the project, write "the owner" (never a pronoun).

## The report

Write `/private/tmp/claude-501/s/920716249564/scratchpad/sand-variants/report-2.md`. New logs go in `logs/` under new names (`var-I-...`, `check-var-I-...` and so on; overwrite no round 1 log), new scripts in `scripts/`, one diff a tree in `diffs/`.

Lead with the answer in at most six lines: is J clean; the ticks awake for J against the start and G in each mode; what else J moves (unit tests, hashes, gas probe lines, the paint tick's cost); what the sealed vessel and the no-exit scene show; what is worse. Then the table in round 1's shape with the new rows beside the start, G and H, then what you built, then what you did not get to.

Aim for about an hour. I and J come first; then the three questions; K, L and M last. If time runs out, stop and write the report: J measured cleanly is worth more than every tree measured doubtfully.

Your final message to me: the status (DONE, DONE_WITH_CONCERNS or BLOCKED), the report's first six lines, one line a tree, and your concerns. The detail belongs in the report file.
