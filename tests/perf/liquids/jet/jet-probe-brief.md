# The jet on a sand pile: a measure for the owner (the controller's brief, 2026-12-27)

You make one measurement in a scratch copy of the repository `/Users/zholobov/src/gd-alchemy-proto` (Godot 4.8, GDScript; "Alchemy Prototype": a 2D simulation on a coarse cell grid, 96 by 72 in the game, integer fixed point). You change nothing in the checkout, commit nothing, push nothing. The result is a set of exact figures the project's owner will choose on.

## The question

The core design's acceptance list (`docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md`, section 13.3, about line 496) says: "water jet on a sand pile: the pile loses at least 10 cells in 5 s and sediment deposits downstream". The liquids design's own acceptance scenario 5 (`docs/superpowers/specs/2026-11-02-liquids-design.md`, about line 338; the set the owner approved on 2026-11-02) restates it without the figure: "The stream washes grains off the edge of a sand pile: the pile's edge cell loses powder, sediment particles exist downstream, and after the stream stops they rest and return to powder with the amounts conserved."

A coverage audit found today that no test reads the figure, and a reviewer read what the scenes of record lose: the 16 by 12 unit scene `scenario_5_stream_washes_sand` (`tests/unit/test_liquid_scenarios.gd`) erodes 29 649 quanta in all (one cell of sand is `FRAC_ONE` = 1 048 576 quanta: under 3 percent of a cell); the 96 by 72 "wash" scene of `tests/integration/liquids/test_liquid_scenarios_gpu.gd` (its ten sediment requests, about lines 265 to 267) 148 495 quanta, about 0.14 of a cell, in 60 ticks (6 s). The law (core 6.3; built in `src/cells/handoff_pass.gd`, `critical_speed` and the erosion amount about lines 160 to 181 and 335 to 348; constants in `src/liquids/liquid_constants.gd`: `EROSION_K_Q`, `EROSION_RATE_TICK_Q`, `VEL_CAP_Q`): a settled powder cell beside a liquid cell whose speed `v` exceeds `v_crit` loses `min(amount, EROSION_RATE_TICK_Q * (v - v_crit) / v_crit)` a tick; the scenes' landing speeds were 1.33 and 1.85 `v_crit` (`v_crit` 64 210 for sand in water).

**So: is "at least 10 cells in 5 s" out of reach of the law as built, or are the scenes of record simply gentle? What does the strongest stream a player can make in the sandbox take off a sand pile in 5 s (50 ticks)?**

## What to measure (the twin, headless; the device equals the twin word for word, so no window)

Build the scene as the tests build theirs (read how `test_liquid_scenarios_gpu.gd` builds "wash" for the twin and how `test_liquid_scenarios.gd` builds scenario 5: the world, the props, the bridge, `CellTick` with a `LiquidTwinSolver`, the spigot's events; reuse their helpers by loading the test scripts or by copying the few lines into your probe; the sandbox's own vessel and spigot are in `src/cells/cells_sandbox.gd`, `src/cells/sandbox_spigot.gd` and the files beside them: read what stream the player's spigot can make: its rate, its speed, its aim's limits, its nozzle's place). Count, for each arm, over ticks 1 to 50 of the stream (and to the end of the run): **the sand the pile lost** in quanta and in cells (quanta / 1 048 576, to three decimals), as the sum of the erosion requests and, as a check, as the fall of the settled powder's total; the number of distinct pile cells that eroded; for each tick the number of cells that eroded and the largest `v / v_crit` among the liquid cells beside the pile (as an integer ratio in thousandths); where the sediment ended (how much returned to powder, how far downstream by cells); and that the books closed (the sand's total conserved).

Arms (each a run of at least 60 ticks at 96 by 72; a smaller grid first to get the probe right):
- **A, the scene of record**: the 96 by 72 "wash" scene exactly as the test builds it: your count must give the test's own figure (148 495 quanta in its ten requests) before any other arm is believed. If it does not, stop and find out why.
- **B, the same stream kept on**: the same scene with the stream on for 50 ticks without a break.
- **C, the strongest stream the sandbox's spigot can make, best aimed**: the spigot's greatest rate and speed as the sandbox allows a player (not a value the player cannot reach), the nozzle and the aim placed to do the most to the pile (try at least four placements: straight down on the pile's top, down on its edge, along its face, level across its top from the side), 50 ticks each. Give each placement's figure and name the best.
- **D, the law's ceiling, for scale**: by arithmetic alone (no run): a cell beside liquid at `VEL_CAP_Q` loses how much a tick and a second; how many pile cells would have to erode at that rate, or at the best speed arm C saw, to give 10 cells in 5 s.
- **E (only if C falls short and time allows): a pile shaped to be washed**: a low wide pile (one or two cells high) under the best stream of C, since erosion is by exposed cells: does the figure change by a factor?

Say plainly for each arm what the pile looks like at the end (rows of the pile as text: `#` settled sand, `~` liquid, `.` open, `:` cells holding sediment or sand as liquid-owned), so the owner can see it.

## Rules (they bind you)

- **Work only in a scratch copy**: `mkdir -p /private/tmp/claude-501/s/920716249564/scratchpad/jet && git -C /Users/zholobov/src/gd-alchemy-proto archive bc4a49a | tar -x -C /private/tmp/claude-501/s/920716249564/scratchpad/jet` (the checkout is another agent's to write in right now: read nothing from its working tree, use `git show bc4a49a:<path>` or your copy), then import the copy once: `timeout 1800 godot --headless --import --path . < /dev/null`. Your probe script lives in the copy (for example `tests/perf/jet_probe.gd`, `extends SceneTree`).
- **A Godot run must never abort the engine.** Run the probe **without `-d`**: `timeout 1800 godot --path . --headless --script tests/perf/jet_probe.gd < /dev/null > <log> 2>&1` (a run of record carries no `-d`; without the debugger a script error prints and the engine goes on). If you ever run under `-d`, it goes through `tests/godot_safe.sh` and your script's entry carries the same guard as the head of `tests/unit/run_unit_tests.gd`; never set `GODOT_SAFE` by hand. Search every log for `ERROR` and `SCRIPT ERROR` lines: a run with one is not a result. One Godot process of yours at a time; every run with a time limit and stdin from `/dev/null`; headless only, no window.
- **Signal only a process that you started**, by the pid it had when you started it (for example `$!` in the same command) or by its task id; never by a name pattern (no `pkill`, no `killall`), never a pid taken from a listing (`pgrep`, `ps`, `lsof`). Other Godot processes on this machine belong to other projects: never signal them, never change their priority. A hook enforces this on shell commands; it may also refuse a command whose text merely holds a signalling command's name, or one that runs a script made in the same command (make the script in one command, run it in a later one). If the hook refuses a command, do not rephrase it to get it through: report it and go on with what does not need it.
- Integers in the probe's own sums (no float in what is counted; a ratio is printed as an integer in thousandths). No `@warning_ignore`. No subagents. No log read whole if it is large.
- The machine is loaded by other projects' runs: a 96 by 72 twin tick takes a second or several; a slow run is not a hung run. Print a line a tick so a run's progress shows in its log.
- When you write about the project's owner, write "the owner" (never "he", "him" or "his").
- Write your report with the file tool, not a shell heredoc.

## What you hand back

Keep the probe script (as `jet_probe.gd.txt`) and the logs under `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver/jet-probe/` (a git-ignored workspace; make the directory; logs as `.log`, no `.csv`). Write `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver/jet-probe-report.md`:

1. **The answer in three lines**: the most sand any stream a player can make took off a pile in 5 s (cells, to three decimals; the arm and placement); arm A's check against the test's figure; whether 10 cells in 5 s is within the law's reach and by what factor it is missed.
2. **A table**, one row an arm and placement: the stream (rate, speed, aim, ticks), sand lost in 50 ticks (quanta, cells), distinct cells eroded, the largest `v / v_crit` seen, sediment returned to powder, books closed.
3. **What limits it**, from the figures: the speed beside the pile against `v_crit`, how many cells are exposed, how long a cell stays exposed, whatever else the per-tick lines show (for example the stream burying the edge under a slow pool).
4. **Arm D's arithmetic**, written out.
5. The pile pictures at the end of each arm.
6. How the probe builds each scene (so the figures can be made again), the commands, the run times; anything in this brief the code contradicts (the code wins: say so); what you did not measure.

Then answer in at most 8 lines: the best figure and its arm; arm A's check; the factor to 10 cells; what limits it in one sentence; what you did not measure.
