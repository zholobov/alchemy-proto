# Spike 2 of the pass-speed work: what is left of the tick after spike 1, and what each further speed-up saves with every result unchanged

You are a measuring seat. The code you write is throwaway: it lives in a scratch copy, is never committed, and only has to be right enough for its figures to be trusted. Your deliverable is a report of measured facts.

## Where this fits

Repo `/Users/zholobov/src/gd-alchemy-proto`, Godot 4.8, GDScript. The "cell world" (`src/cells`) is a 96 by 72 grid in integer fixed-point; a tick runs every 100 ms on the main thread. With a poured pool of liquid moving, the tick's CPU side cost about 117 ms in the record's take (2026-12-27, machine load 8), so the game cannot keep its own period. On 2026-12-28 the owner chose to make these passes faster in GDScript, and, asked what counts as done, answered "as fast as possible". The bar is the controller's: **every result identical**.

Spike 1 (this morning) built five speed-ups as throwaway code and measured them: the tick's CPU side fell to 52 percent of the base's in both moving scenes, every state hash equal, the unit suite at 1 077 of 1 077. Its record is in the repo: `tests/perf/passes/spike-1/` (`README.md`, `report.md`, `diffs/combined.diff`, `logs/timing-summary.md`, `logs/counts.log`). **Read its README and its report first**: they hold the method that worked on this machine (the equality oracle, the counting instruments, alternating takes, a bench of two forms in one process), the traps (the scratch copies lack the git-ignored `*.import` files until copied from an imported tree; a scratch script that is an entry point under `tests/` or `tools/` trips the entry guard, so keep yours outside the tree or give it the guard), and the counts.

Spike 2 is the next round: **what is left**. Your starting point is spike 1's combined tree, which still stands, imported, at `/private/tmp/claude-501/s/920716249564/scratchpad/pass-spike-1/comb/` (do not edit it: copy it). In that tree, in the `moving` scene, under this machine's load (a take at load 33, `tests/perf/passes/spike-1/logs/time-r2-comb.log`; the record's figures for the same code would be about half), the tick's 137 ms were:

| part | ms | what is known |
|---|---|---|
| the bridge's build | 38 to 40 | 16 us a cell of liquid, 2 377 cells; untouched by spike 1 |
| gas: advection | 21.7 | after spike 1's segment flags; mostly the listing's feeding test over about 4 300 origin cells a tick |
| heat: the pairs' walk | 20.4 | 4.45 us a cell prepared, 4 570 cells in 67 chunks; in the untouched base (99 chunks) the walk made 12 623 pairs, of which 8 233 at one temperature and 697 that move a quantum, and `conductivity_of` was needed by 4 390 of them: count again in your starting tree |
| gas: pooling | 10.2 | not counted yet |
| the bridge's apply | 9.9 | 4.17 us a cell of liquid; untouched |
| gas: links | 7.9 | not counted yet |
| gas: the snapshot | 11.0 | of which the bodies' rebuild about 7.0 (476 cells change kind a tick, so it runs every tick) |
| gas: the touched cells' refresh | 6.6 | still calls `refresh_cell` a cell at a time; spike 1's `refresh_list` is 3.7 times faster a cell |
| gas: diffusion | 5.0 | lists 0 pairs that flux in this scene |
| the rest (handoffs, the trap, the sky, powder, the sleep flags) | about 5 | leave it |

## The bar

**Result-identical.** A candidate counts only if, with it in, every scene of `tests/perf/liquids/bridge_probe.gd` and of `tests/perf/liquids/idle_probe.gd` prints the same state hash as your starting tree, the gas probe (`tests/perf/gas_probe.gd`) prints the same lines once its milliseconds and timing gates are taken out, and the unit suite is still green in your scratch copy (1 077 of 1 077). No golden, no pinned figure and no `.tres` may change. A candidate that would change results is not built: list it at the end with the counts that bound what it could save.

## The candidates, largest first

Work down this list in order; measure each on its own against your starting tree, then all that passed together. Count before you build: a count that shows a candidate cannot pay is a finding and saves the build (spike 1's candidate 5 went that way). You may add a candidate you find while reading, under the same bar; say why. You may also stop a candidate that resists: say what you learned.

1. **The bridge's build** (`src/cells/liquid_bridge.gd`, `build` and what it calls; the file is long, read the build's road only; `tests/unit/reference_liquid_bridge.gd` is the test-side reference the product bridge is held to). First say where its 16 us a cell go: count the calls it makes a cell (the timed double `tests/perf/liquids/timed_liquid_bridge.gd` may already split it). Then the same statements with fewer calls: the arrays read through locals taken once, the per-cell helpers written in place, what does not change in the loop hoisted. Results identical by construction and by hash.
2. **Gas, advection's listing** (`src/cells/gas_advection.gd`, `_list_columns` and `_feeding_slot`). Count what the feeding test reads and how often its answer differs from the tick before; then the same statements in place, or passing by what provably cannot feed (say what the invariant would be).
3. **Heat, the pairs' walk** (`src/cells/heat_pass.gd`). The same statements in one loop; the conductivity read only for a pair that needs it (the same statements in another order); a pair at one temperature out before anything else is computed.
4. **Gas, pooling and links** (`src/cells/gas_pooling.gd`, `gas_pass.gd`). Count first what they walk and how much of it does something; then what the counts suggest.
5. **The bridge's apply** (`liquid_bridge.gd`, `apply`). As candidate 1.
6. **Gas, the bodies' rebuild** in the snapshot (`gas_field.gd`, `rebuild_bodies`). The same flood fill with fewer calls; and count how often a tick's kind changes really change a body's membership (476 cells change kind a tick in `moving`, standing four quanta short of closed). A rebuild that is passed by must reproduce the numbering the full rebuild would give, exactly.
7. **Gas, the touched cells' refresh** through the list form (`refresh_touched`, and the calls of `refresh_cell` in advection).
8. **Gas, diffusion's walk that is left.**
9. **Powder where there is powder.** Neither probe of spike 1 holds powder; the gas probe's `pour` scene does (57 sand blobs, asleep after four ticks), which is too short to time. Lay a scene with powder falling for some tens of ticks beside or into the moving pool (a scratch probe of yours, outside the tree or with the entry guard; it must print a state hash), and measure the powder pass's microseconds a cell of a chunk that holds powder, in your starting tree and with the same statements in one loop. This also answers what spike 1 left open: what its search for powder costs where there is powder.

## What the report must let the controller decide

For each candidate that passed: what it saves (its own part, and the whole tick in the combined run), what a real build would have to prove (the invariant in a sentence or two, and the test that would fail if it were broken), and **where a law would then be written twice** (which function's statements are repeated in the fast form), because each such place needs a test that holds the two together. At the end: the whole tick with everything in, against your starting tree and against spike 1's untouched base (`/private/tmp/claude-501/s/920716249564/scratchpad/pass-spike-1/base/`, also not to be edited), and your reading of what would be left and whether anything large remains that is not a matter of plain rewriting.

## How to measure on this machine

- Work under `/private/tmp/claude-501/s/920716249564/scratchpad/pass-spike-2/`: copy `pass-spike-1/comb/` there as your starting tree (it is 372 MB with its import; `cp -R` it once as the untouched start and once per candidate, or keep fewer copies and switch files, as you find easier), then make sure each copy is imported (`timeout 1800 godot --headless --import --path . < /dev/null`). **Never edit, stage or commit anything in `/Users/zholobov/src/gd-alchemy-proto` itself**, never touch `/Users/zholobov/src/gd-alchemy-proto-manual`, and do not edit spike 1's trees.
- The probes of record run without `-d`: `timeout 900 godot --path . --headless --script tests/perf/liquids/bridge_probe.gd -- --parts --only=moving,layered_moving < /dev/null > <log> 2>&1`; the idle probe likewise with `-- --parts`; the gas probe with no arguments (it takes a second). The unit suite runs under `-d` and therefore only through the wrapper: `GODOT_SAFE_TIMEOUT=3000 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null > <log> 2>&1` (its last line says whether it met a script error; a run the wrapper calls INVALID or STOPPED is not green whatever its totals say). The unit suite takes eight to nine minutes under today's load: run it once per candidate that passed its hashes, and once for the combined set, not more.
- **The machine is loaded by other projects' test runs** (load averages of 9 to 38 today). Counts do not depend on load and are your primary facts. For milliseconds, the most trustworthy figure today is **two forms timed in turn inside one process** (spike 1's `logs/spike_refresh_bench.gd.txt` is the pattern: microseconds a cell, thirty turns each, the results compared word for word); use it wherever a candidate is a rewrite of one walk. For whole-tick figures write `uptime` beside every take, run the starting tree and the candidate alternately at least three times each, and report each take, the mean and the spread; say plainly when the spread is as large as the saving. Run one Godot process of yours at a time, never two.
- Give every run a time limit (`timeout`, or the wrapper's `GODOT_SAFE_TIMEOUT`).

## Rules that bind you (the owner's; not negotiable)

- **Stopping processes.** Signal only a process that you started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid). Give every run a time limit. Other Godot processes on this machine belong to other projects (`tests/run_all.gd --shard=N/22`, `gd-wfc-fps`, `gd-endless-drive`, `gd-experiment-tetrorpg`, the peninsula trees): never signal them and never change their priority. A hook (`~/.claude/hooks/signal-guard.py`) refuses shell commands that contain such words, and also a command that writes a script and runs it in one go: write a script in one command (or with the file tool) and run it in the next. If the hook refuses a command, do not rephrase it to get it through: stop that line of work and say so in your report.
- **A Godot run must never abort the engine.** Every run under `-d` goes through `tests/godot_safe.sh`, runs you expect to fail included. Never set `GODOT_SAFE` by hand.
- Never use `@warning_ignore`. GDScript only. Change no `.tres`. Do not push, commit, or open anything outside your scratch folder.
- Do not dispatch subagents. Do not read other sessions' transcripts.
- Write your report with the file tool, not with a shell command.
- When you write about the person who owns the project, write "the owner" (never "he", "him" or "his").

## The report

Write `/private/tmp/claude-501/s/920716249564/scratchpad/pass-spike-2/report.md`, and keep your logs and the diff of each candidate (`diff -u` of your starting tree's file against yours, one file a candidate, and one for the combined tree) under `.../pass-spike-2/logs/` and `.../pass-spike-2/diffs/`. In the report:

1. **One table, a row a candidate**: what it is in one line; lines changed; the counts that explain the saving; the microseconds a cell or milliseconds of its own part before and after (the one-process bench where there is one, and the probe's part in `moving` and `layered_moving`), with the spread; the state hashes equal or not (bridge probe's five scenes, the idle probe's rows) and the gas probe's lines equal or not; the unit suite's totals and the wrapper's last line; your verdict (works / works with a condition / does not keep results / not worth it).
2. **The combined run**: every candidate that passed, together: the whole tick and each part before and after, against your starting tree and against spike 1's untouched base; hashes; gas probe; unit suite.
3. **For each candidate that passed**: the invariant, the test that would fail, and where a law is written twice.
4. **What you did not get to**, and **ideas that would change results** (not built), each with the counts that bound what it could save.
5. **What is left and what it is made of**, after everything: the parts' milliseconds, and whether the remaining cost is calls and indexing that more rewriting would remove, or work the rules really ask for.
6. Every statement of a figure names the log it was read from.

Aim for about three hours of work. The list is in order of what there is to win: if time runs out, stop where you are, run the combined check on what passed, and write the report; a list worked half through with clean figures is worth more than one worked through with doubtful ones. If one candidate resists for more than about twenty-five minutes, write down what you learned and go on.

Your final message to me: the status (DONE, DONE_WITH_CONCERNS or BLOCKED), one line a candidate (what it saved, whether results stayed identical, your verdict), the combined figure against both starting points, and your concerns. The detail belongs in the report file.
