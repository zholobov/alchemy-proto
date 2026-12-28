# Spike 1 of the pass-speed work: what would each speed-up of the cell world's CPU passes save, with every result unchanged?

You are a measuring seat. The code you write is throwaway: it lives in a scratch copy, is never committed, and only has to be right enough for its figures to be trusted. Your deliverable is a report of measured facts.

## Where this fits

Repo `/Users/zholobov/src/gd-alchemy-proto`, Godot 4.8, GDScript. The "cell world" (`src/cells`) is a 96 by 72 grid in integer fixed-point; a tick runs every 100 ms on the main thread. With a poured pool of liquid moving, the tick's CPU side costs about 117 ms (mean; 140 max), so the game cannot keep its own period. Where it goes, from the record's take of 2026-12-27 (headless, machine load 8, the probe's `moving` scene): gas 63.0 ms (the snapshot 13.5, links 3.4, advection 28.9, diffusion 9.4, the rest in the trap and pooling), powder 20.4 ms (in a scene that holds no powder), the bridge's build 16.4 ms, heat 12.4 ms, the bridge's apply 4.4 ms. The liquid solver itself is on the GPU and is not your subject.

On 2026-12-28 the owner chose to make these passes faster in GDScript first (over a native-code spike). Before any design is put to the owner, the candidates must be measured: the owner's standing rule is "first verify with exact tests and only then present me with choice based on exact facts". That is this spike.

## Read first (the record already did half the thinking)

- `tests/perf/liquids/REPORT.md`, section "The tick's CPU side with liquid in the world (plan Task 22b, 2026-11-15)": its "Probe 6" part (what a skip by content would have to hold for powder, gas and heat) and its "What the figures say" part (the table of microseconds a cell, and "What a rule would take away, in whatever language the walks are written"). Search for those headings; the file is long, read only that section.
- `tests/perf/liquids/bridge_probe.gd` (header comment: the scenes `rest`, `moving`, `layered`, `layered_moving`, `empty`; `-- --parts` prints each pass's time by its parts and what it walked; `-- --only=moving,layered_moving` picks scenes). Every scene prints **the world's state hash after its last tick**: a scene is a pure function of what is laid, so an equal hash before and after a change means the change moved no result. That hash is your equality oracle.
- `tests/perf/liquids/idle_probe.gd` (a pool whose chunks are marked changed at every tick; `-- --parts`), which also prints a state hash.
- The passes: `src/cells/cell_tick.gd` (`run_tick`), `chunk_sleep.gd` (one `changed` flag a chunk wakes every pass on it and on its neighbours), `powder_pass.gd`, `heat_pass.gd`, `gas_pass.gd`, `gas_field.gd`, `gas_advection.gd`, `gas_pooling.gd`, `gas_displacement.gd`, and the build in `liquid_bridge.gd` (`build`, line 619, with `_build_is_identity` and what they call; the file is 1 820 lines, read the build's road only).
- The timed doubles the probe uses: `tests/perf/liquids/timed_gas_pass.gd`, `timed_powder_pass.gd`, `timed_heat_pass.gd`, `timed_liquid_bridge.gd`.

## The bar

**Result-identical.** A candidate counts only if, with it in, every scene of `bridge_probe.gd` and of `idle_probe.gd` prints the same state hash as the base, and the unit suite is still green in your scratch copy (1 077 of 1 077 at the base). No golden, no pinned figure and no `.tres` may change. A candidate that would change results is not built: list it at the end with what it might save, from counts.

## The candidates

Measure each on its own first, then all that passed together. You may add a candidate you find while reading, under the same bar; say why.

1. **Powder: pass by a chunk that holds no powder.** The pass walks every cell of every active chunk in three substeps and finds nothing in a pool of liquid. The record names what must hold: no scratch of the pass left stale by a chunk passed by (its moved and fed flags), a grain of the chunk beside still enters through that chunk's own walk, and knowing "no powder here" must cost less than the walk (a search of the owners' array, a count kept by the world, or something else: try what is cheapest and say what you tried).
2. **Gas, the snapshot.** It refreshes every cell of the active chunks and rebuilds the bodies when any cell's kind changed, which in the moving pool is nearly every tick. Count first: of the cells refreshed in a tick, how many hold a value that differs from the tick before, and in how many ticks does a kind really change. Then try the cheapest refresh that keeps the field identical (only cells written since the last snapshot, only chunks marked, or another).
3. **Gas, advection and diffusion.** They sweep the cells of about a hundred active chunks. Count first: how many swept cells hold any gas, how many pairs produce a flux, how many are closed or walls. Then try passing by what provably produces nothing.
4. **Heat.** The pairs' walk prepares about 6 500 cells a tick. Count first: how many pairs move a quantum, how many chunks are at one temperature with their border neighbours. Then try passing by a pair or a chunk that provably moves nothing. The record says "None" for a skip by content in heat; test that sentence, do not trust it.
5. **The bridge's build: leave alone a cell whose merge slots already are its portions.** The record expects about a fifth saved in the poured pool and nearly all in a pool that moves within its cells.
6. **The loops themselves, same statements.** GDScript pays for every call and every repeated index computation. In ONE hot loop of your choice (say which and why: the one with the most microseconds a cell), inline the per-cell helper, hoist what does not change in the loop, replace divisions by precomputed tables where the values are the same, and measure microseconds a cell before and after. This tells the owner how much plain rewriting of the same rule is worth before any new rule. Results must be identical by construction and by hash.

## How to measure on this machine

- Work in a scratch copy: `mkdir -p /private/tmp/claude-501/s/920716249564/scratchpad/pass-spike-1/tree && git -C /Users/zholobov/src/gd-alchemy-proto archive 40d9f59 | tar -x -C /private/tmp/claude-501/s/920716249564/scratchpad/pass-spike-1/tree`, then one `timeout 1800 godot --headless --import --path . < /dev/null` there. Keep a second untouched copy as the base if that is easier than switching by hand. **Never edit, stage or commit anything in `/Users/zholobov/src/gd-alchemy-proto` itself**, and never touch `/Users/zholobov/src/gd-alchemy-proto-manual`.
- The probes of record run without `-d`: `timeout 900 godot --path . --headless --script tests/perf/liquids/bridge_probe.gd -- --parts --only=moving,layered_moving < /dev/null > <log> 2>&1`. The unit suite runs under `-d` and therefore only through the wrapper: `GODOT_SAFE_TIMEOUT=3000 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null > <log> 2>&1` (its last line says whether it met a script error; a run the wrapper calls INVALID or STOPPED is not green whatever its totals say). The unit suite took eight minutes today under load: run it once per candidate that passed its hashes and once for the combined set, not more.
- **The machine is loaded by other projects' test runs** (load averages of 10 to 38 today). So: counts (cells walked, cells changed, pairs with a flux) are your primary facts and do not depend on load. For milliseconds, write `uptime` beside every take, run base and candidate alternately at least three times each (base, candidate, base, candidate, ...), and report each take, the mean and the spread; say plainly when the spread is as large as the saving. Run one Godot process of yours at a time, never two.
- Give every run a time limit (`timeout`, or the wrapper's `GODOT_SAFE_TIMEOUT`).

## Rules that bind you (the owner's; not negotiable)

- **Stopping processes.** Signal only a process that you started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid). Give every run a time limit. Other Godot processes on this machine belong to other projects (`tests/run_all.gd --shard=N/22`, `gd-wfc-fps`, `gd-endless-drive`, `gd-experiment-tetrorpg`): never signal them and never change their priority. A hook (`~/.claude/hooks/signal-guard.py`) refuses shell commands that contain such words, and also a command that writes a script and runs it in one go: write a script in one command (or with the file tool) and run it in the next. If the hook refuses a command, do not rephrase it to get it through: stop that line of work and say so in your report.
- **A Godot run must never abort the engine.** Every run under `-d` goes through `tests/godot_safe.sh`, runs you expect to fail included. Never set `GODOT_SAFE` by hand.
- Never use `@warning_ignore`. GDScript only. Change no `.tres`. Do not push, commit, or open anything outside your scratch folder.
- Do not dispatch subagents. Do not read other sessions' transcripts.
- Write your report with the file tool, not with a shell command.
- When you write about the person who owns the project, write "the owner" (never "he", "him" or "his").

## The report

Write `/private/tmp/claude-501/s/920716249564/scratchpad/pass-spike-1/report.md`, and keep your logs and the diff of each candidate (`diff -u` of the base file against yours, one file a candidate) under `/private/tmp/claude-501/s/920716249564/scratchpad/pass-spike-1/logs/` and `.../diffs/`. In the report:

1. **One table, a row a candidate**: what it is in one line; lines changed; the counts that explain the saving; milliseconds before and after in `moving` and in `layered_moving` (the pass's own figure and the whole tick), with the spread; the state hashes equal or not, scene by scene (bridge probe's five and the idle probe's two rows); the unit suite's totals; your verdict (works / works with a condition / does not keep results / not worth it).
2. **The combined run**: every candidate that passed, together: the whole tick before and after, hashes, unit suite.
3. **For each candidate that passed: what a real build would have to prove** (the invariant in one or two sentences, and the test that would fail if it were broken), and anything that surprised you.
4. **What you did not get to**, and **ideas that would change results** (not built), each with the counts that bound what it could save.
5. Every statement of a figure names the log it was read from.

Aim for about ninety minutes of work. If one candidate resists for more than about twenty minutes, write down what you learned and go on to the next: a clear "could not make it result-identical, because ..." is a finding.

Your final message to me: the status (DONE, DONE_WITH_CONCERNS or BLOCKED), the table's top line for each candidate, the combined figure, and your concerns. The detail belongs in the report file.
