# Spike 3 of the pass-speed work: what a third round could buy on the merged code, with every result unchanged

You are a measuring seat. The code you write is throwaway: it lives in a scratch folder, is never committed, and only has to be right enough for its figures to be trusted. Your deliverable is a report of measured facts.

## Where this fits

Repo `/Users/zholobov/src/gd-alchemy-proto`, Godot 4.8, GDScript. The "cell world" (`src/cells`) is a 96 by 72 grid in integer fixed-point; a tick runs every 100 ms on the main thread. On 2026-12-28 the owner chose to make the cell world's CPU passes faster in GDScript, "as fast as possible"; the bar is **every result identical**. Two rounds are built and merged (`experiment/blocky-grid` at `03aade7`, 2026-12-30): round 1's rules W1 to W5 and round 2's forms F1 to F9. With a poured pool moving, the tick's CPU side went from 114.4 ms to 59.4 ms to 31.2 ms (the gates' medians, `tests/perf/passes/REPORT.md`, sections (3) and (7.3)).

The owner plays the build on 2027-01-03 and decides afterwards whether a third round is wanted. **Your report is what that decision will be made from.** The design's section 9 (`docs/superpowers/specs/2026-12-28-pass-speed-design.md`) ends the rounds "when a round's best candidate saves under 2 percent of the tick, or when the spike shows that what is left is work the laws ask for". Section (7.6) of the record says neither has been shown on the merged code: no spike has run on it. You are that spike. Both outcomes are useful: a list of candidates with measured savings, or a measured showing that what is left is the laws' own work. Do not lean toward either.

**Read first** (they hold the method that worked on this machine, the traps, and what is already known):

- `tests/perf/passes/REPORT.md`, sections (7.5) and (7.6): each form's part before and after, what is left, and the items "named and left, each measured by no spike".
- `tests/perf/passes/spike-2/README.md` and `report.md` (its sections 4 and 5 above all: what it did not build, the ideas that would change results, its reading of what is left). `tests/perf/passes/spike-1/README.md` for the method: the equality oracle, counting instruments, alternating takes, two forms timed in turn inside one process.
- The design's sections 9 and 15 (what a round may admit: results identical, and **no new duty on the code that writes the world**).
- `CLAUDE.md`, the Conventions items on W1 to W5, on F1 to F9 and on writers of the cell world.

## What the tick is made of today

The `moving` scene of `tests/perf/liquids/bridge_probe.gd` on the merged code, one take of 2026-12-30 at machine load 4 (the controller's, `/private/tmp/claude-501/s/920716249564/scratchpad/ps-ctl/pre-playtest/headless-bridge.log`), means in ms; the whole tick 29.9 (max 34.8):

| part | ms | what is known |
|---|---|---|
| gas | 15.7 | of it below |
| gas: advection | 5.0 | max 8.2; spike 2 left unbuilt a cached listing (its bound: 1.8 ms on its tree) |
| gas: the snapshot | 4.9 | 6 372 cells refreshed a tick, 0.77 us a cell; a kind changed and the bodies were rebuilt in 100 of 100 ticks |
| gas: pooling | 2.5 | |
| gas: diffusion | 1.2 | |
| gas: the touched cells' refresh | 0.7 | |
| gas: links | 0.6 | |
| gas: the trap | 0.4 | 948 closed cells read |
| the bridge's build | 7.3 | 3.07 us a cell of liquid, 2 377 cells; of them 1 900 hold another amount in each readback than in the other |
| heat | 4.1 | the pairs' walk 3.6 (67 chunks, 4 572 cells prepared, 0.79 us a cell); the fluxes applied 0.26 (927 cells changed) |
| the bridge's apply | 1.6 | 0.65 us a cell of liquid |
| the handoffs | 0.6 | |
| powder | 0.5 | no powder in this scene |

And a scene with powder, which neither probe of record holds. The controller's scratch probe of 2026-12-28 (`docs/superpowers/sdd-records/2026-12-28-pass-speed-round-2/sand-block/sand_block_probe.gd.txt`, its `README.md` beside it says what it does and why the block stays awake), run on the merged code today (`.../ps-ctl/pre-playtest/headless-sand-stroke-12.log`, `headless-sand-pour.log`, microseconds): a block of 476 sand cells painted by strokes, in which no grain moves after tick 33, keeps 64 chunks awake for 1 553 ticks, and in those ticks **the powder pass costs 7.2 to 8.2 ms** of a tick of 22 falling to 8 ms (gas 12.6 falling to 3); a heap being poured costs 6.7 ms of powder in a tick of 21 ms.

## The bar

**Result-identical.** A candidate counts only if, with it in, every scene of `tests/perf/liquids/bridge_probe.gd` and of `tests/perf/liquids/idle_probe.gd` prints the same state hash as your starting tree (the sixteen hash lines; the record's file is `tests/perf/passes/spike-1/hashes/h_base.txt`), the gas probe (`tests/perf/gas_probe.gd`) prints the same lines once its milliseconds and timing gates are taken out, the sand block probe's `stroke` and `pour` runs print the same lines once their timings are taken out, and the unit suite is still green in your scratch copy (1 150 of 1 150, no warning, no script error). No golden, no pinned figure and no `.tres` may change. A candidate that would change results is **not built**: bound it by a count or a timing and list it.

A candidate that would put a new duty on the code that writes the world (for instance a mark a writer must set a cell at a time) is outside what the design admits. Do not drop it for that: measure what it would save, say exactly what the duty would be and who would carry it, and list it apart, because whether to admit it is the owner's.

## What to look at, largest first

Count before you build: a count that shows a candidate cannot pay is a finding and saves the build. You may add a candidate you find while reading, under the same bar; say why. You may stop a candidate that resists: say what you learned.

1. **The bridge's build** (`src/cells/liquid_bridge.gd`, `build` and its direct paths; the reference is `tests/unit/reference_bridge_walks.gd`). Round 2 already wrote its walks in place. What is left is 3 us a cell over every cell of liquid, every tick. Count, in `moving`, `layered_moving` and the resting scenes: how many cells' inputs to the build (the readback's words for the cell, the world's own words it reads) differ from the tick before; how many cells take each of the build's paths; what a cell costs by path. Then say whether a build that passes by a cell whose inputs are unchanged would reproduce every word the full build writes, what it would have to remember to know that, and what it would save in each scene. Build it if the counts say it pays.
2. **Gas, the snapshot** (`src/cells/gas_field.gd`: the refresh of every cell of an active chunk, and `rebuild_bodies`). Count how many of the 6 372 cells refreshed a tick end with any word different from the tick before, and what decides that. A refresh that passes by an unchanged cell needs to know the cell was not written: say what in the tree already tells it (the chunk marks are a chunk at a time) and what would have to be added, and by whom. For the bodies: count in how many ticks the rebuilt numbering differs from the tick before's (membership or numbers), given that a kind changes every tick; a rebuild passed by must give the numbering the full rebuild would give, exactly.
3. **Gas, advection** (`src/cells/gas_advection.gd`). Spike 2's unbuilt items, measured on the merged code: a listing kept from one substep or one tick to the next with an exact rule for when it must be made again; substeps or columns passed by when nothing in them can move (count how many do nothing).
4. **Heat, the pairs' walk** (`src/cells/heat_pass.gd`). Count, of the 4 572 cells prepared a tick, how many take part in a pair that moves a quantum; whether a cell or a row of a visited chunk can be passed by on an exact test (every temperature in reach equal), and what that test costs against what it saves.
5. **Gas, pooling, diffusion, links, the trap, the touched cells' refresh** (`gas_pooling.gd`, `gas_pass.gd`, `gas_field.gd`): together 5.4 ms. Count what each walks and how much of the walk does something.
6. **Powder where there is powder** (`src/cells/powder_pass.gd`). Copy the sand block probe into your scratch copies (outside `tests/` and `tools/`, or with the entry guard; it must keep printing its lines). Say where the 7 to 8 ms go in a block in which no grain moves (the record's section (7.6) names `_find_holders`' carry walk and the pass's head as unmeasured), and whether a chunk or a cell of powder that provably cannot move this tick can be passed by on an exact test. Also give the figure round 2's record lacks: the powder pass's and the whole tick's microseconds in the `stroke` and `pour` runs on three trees, the base `40d9f59`, round 2's start `4b7826c` and the merged code, taken in turn.
7. **The paint's displacement** (`CellTick._displace_blob_gas`, `GasDisplacement.run`): the one form of round 2 with no figure. Time it in the `stroke` run against its reference (`tests/unit/reference_gas_displacement.gd`), two forms in turn in one process.
8. **The small parts at rest** (`tests/perf/liquids/idle_probe.gd`'s rows; the resting tick is about 0.6 ms, of which powder about 0.4): the powder pass returning at its head when no chunk is active (round 1's Minor 9). Small in milliseconds, but it is two thirds of the tick the game spends most of its time in: measure it.

## Ideas that would change results: bound them on the merged code, build none

The owner decides on these after the playtest, and wants each with a measured bound. For each, give the count or timing on the merged code that bounds what it could save, and one sentence on what a player could see change:

- a band around the gas kind's closed rule (476 cells changed kind a tick in spike 1's count, so the bodies are rebuilt every tick): what share of the snapshot's and the bodies' cost is owed to kinds flipping;
- a heat threshold (pairs that move a quantum or less);
- pooling's trigger;
- fewer advection substeps;
- anything of that sort you meet: for the sand block, the paint's displacement taking only free cells as exits, a faster pile link, a wider pressure band (the sand block record's "what was not measured").

## What the report must let the controller and the owner decide

For each result-identical candidate that passed: what it saves (its own part, and the whole tick in the combined run), what a real build would have to prove (the invariant in a sentence or two, and the test that would fail if it were broken), **where a law would then be written twice**, and whether it puts a duty on writers. At the end: the whole tick with everything in, against your starting tree, in `moving`, `layered_moving`, at rest, and in the sand block's `stroke` run; then your reading, in plain words, of whether a third round is worth building and what it would be, or whether what is left is the work the laws ask for. If the best candidate saves under 2 percent of the tick, say so in those words: it is one of the design's two end conditions.

## How to measure on this machine

- Work under `/private/tmp/claude-501/s/920716249564/scratchpad/pass-spike-3/`. Your starting tree is the merged code: an imported scratch copy stands at `/private/tmp/claude-501/s/920716249564/scratchpad/ps-ctl/tree-merge/` (commit `ac2815d`, whose `src` equals `03aade7`'s). **Do not edit it: copy it** (`cp -R`, once as your untouched start and once per candidate, or fewer copies with files switched, as you find easier). For the base and round 2's start, make a copy with `git -C /Users/zholobov/src/gd-alchemy-proto archive <commit> | tar -x -C <new empty folder>` and import it (`timeout 1800 godot --headless --import --path . < /dev/null`); a copy made that way has no git-ignored `*.import` files until it is imported.
- **Never edit, stage or commit anything in `/Users/zholobov/src/gd-alchemy-proto` itself**, never touch `/Users/zholobov/src/gd-alchemy-proto-manual`, and do not edit any folder under `.../scratchpad/` but your own.
- The probes of record run without `-d`: `timeout 900 godot --path . --headless --script tests/perf/liquids/bridge_probe.gd -- --parts < /dev/null > <log> 2>&1` (add `--only=moving,layered_moving` for timing takes; the hash check needs every scene); the idle probe likewise with `-- --parts`; the gas probe with no arguments (it takes a second). The unit suite runs under `-d` and therefore only through the wrapper: `GODOT_SAFE_TIMEOUT=3000 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null > <log> 2>&1`; it takes about five and a half minutes on a quiet machine. Run it once per candidate that passed its hashes and once for the combined set, not more. Its last line says whether it met a script error: a run the wrapper calls INVALID or STOPPED is not green whatever its totals say.
- A script of yours that is an entry point under `tests/` or `tools/` trips the entry guard (`tests/unit/test_entry_guard.gd`): keep yours outside those folders or give it the guard the probes carry.
- The machine was quiet today (load 3 to 6) but other projects' test runs come and go. Counts do not depend on load and are your primary facts. For milliseconds the most trustworthy figure is **two forms timed in turn inside one process** (spike 1's `logs/spike_refresh_bench.gd.txt` is the pattern); use it wherever a candidate is a rewrite of one walk. For whole-tick figures write `uptime` beside every take, run the starting tree and the candidate alternately at least three times each, and report each take, the mean and the spread; say plainly when the spread is as large as the saving. Run one Godot process of yours at a time, never two.
- Give every run a time limit (`timeout`, or the wrapper's `GODOT_SAFE_TIMEOUT`).

## Rules that bind you (the owner's; not negotiable)

- **Stopping processes.** Signal only a process that you started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid). Give every run a time limit. Other Godot processes on this machine belong to other projects (`gd-endless-drive` with a binary named `godot_checks` and its GUT runs, `gd-wfc-fps`, `gd-experiment-tetrorpg`, the peninsula trees): never signal them and never change their priority. A hook (`~/.claude/hooks/signal-guard.py`) refuses shell commands that contain such words, a command that writes a script and runs it in one go, and a command that runs a script whose text holds such a word: write a script in one command (or with the file tool) and run it in the next. If the hook refuses a command, do not rephrase it to get it through: stop that line of work and say so in your report.
- **A Godot run must never abort the engine.** Every run under `-d` goes through `tests/godot_safe.sh`, runs you expect to fail included. Never set `GODOT_SAFE` by hand (`GODOT_SAFE_TIMEOUT` and `GODOT_SAFE_MAX_ERRORS` are allowed).
- Never use `@warning_ignore`. GDScript only. Change no `.tres`. Do not push, commit, or open anything outside your scratch folder.
- Do not dispatch subagents. Do not read other sessions' transcripts.
- Write your report with the file tool, not with a shell command.
- When you write about the person who owns the project, write "the owner" (never a pronoun).

## The report

Write `/private/tmp/claude-501/s/920716249564/scratchpad/pass-spike-3/report.md`, and keep your logs, your scripts and the diff of each candidate (`diff -u` of your starting tree's file against yours, one file a candidate, and one for the combined tree) under `.../pass-spike-3/logs/`, `.../pass-spike-3/scripts/` and `.../pass-spike-3/diffs/`. In the report:

1. **The answer first, in five lines or fewer**: what a third round with identical results could take off the moving tick, off the resting tick and off the sand block's tick, in ms and percent, and whether you would build it.
2. **One table, a row a candidate**: what it is in one line; lines changed; the counts that explain the saving; the microseconds a cell or milliseconds of its own part before and after, with the spread; hashes and probe lines equal or not; the unit suite's totals and the wrapper's last line; whether it writes a law twice; whether it puts a duty on writers; your verdict (works / works with a condition / does not keep results / not worth it / not built: counts say it cannot pay).
3. **The combined run** of everything that passed: the whole tick and each part before and after, in the four scenes; hashes; gas probe; sand block lines; unit suite.
4. **For each candidate that passed**: the invariant, the test that would fail, where a law is written twice.
5. **The powder figures on the three trees**, and the paint's displacement against its reference.
6. **Ideas that would change results**, each with its bound on the merged code and what a player could see.
7. **What is left and what it is made of**, after everything: the parts' milliseconds, and for each whether it is calls and indexing that more rewriting would remove, or work the rules ask for. Say which of the design's two end conditions holds, if either.
8. **What you did not get to.**
9. Every statement of a figure names the log it was read from.

Aim for about three hours of work. The list is in order of what there is to win: if time runs out, stop where you are, run the combined check on what passed, and write the report; a list worked half through with clean figures is worth more than one worked through with doubtful ones. If one candidate resists for more than about twenty-five minutes, write down what you learned and go on.

Your final message to me: the status (DONE, DONE_WITH_CONCERNS or BLOCKED), the answer in the report's first five lines, one line a candidate (what it saved, whether results stayed identical, your verdict), and your concerns. The detail belongs in the report file.
