# Task 20: what the plan's text cannot know (the controller's pre-flight, 2026-12-23)

The brief (`task-20-brief.md`) is the requirement. This file gives what the brief's text could not know when it was written, the order of work the controller asks for, and the controller's calls where the brief and the tree cross. Where this file and the brief differ, this file is the later word and each difference is listed under "The calls made in this file".

## The state of the tree

- Base: `61bc8c0` on `feature/liquids`, not pushed. `git status --short` is ` M project.godot` alone, and that file is the owner's: never staged.
- Headless gates at the base: unit 1 049 run and passed, no warning, no script error (about 4.5 to 5.5 minutes by the machine's load); integration 11 run, 1 passed, 0 failed, 10 skipped.
- Windowed at the base, both drivers equal but for timings: 11 run, 4 passed (`rb_obstacle_mask_blocks_liquid`, `liquid_gpu_smoke`, `liquid_table_refused`, `liquid_parity_apply`), 7 failed. The seven, with their counts of differences (Task 19's logs, the same figures as Task 17's): `liquid_parity_stages` 2, `liquid_parity_tick` 177, `liquid_gpu_driver` 4, `liquid_parity_readback` 34, `liquid_parity_boundary` 372, `liquid_lost_read` 3, `liquid_scenarios_gpu` 35 clauses. The breakdown by kind is the all-lines tally in `tests/perf/liquids/settling/logs/device/task17.md` (the section of fix round 1), and the way to print every line (which limits to raise) is in `tests/perf/liquids/settling/diagnosis/device/task-17/task-17-report.md`, "Fix round 1".
- Every device stage of the substep equals the twin's (Tasks 16 to 16c), the boundary's walk equals the twin's (Task 17), and the settle stage equals the twin's standalone in every phase on 1 020 cases on both drivers (Task 19, clause 12 of `liquid_parity_stages`). The device's substep does not name the settle stage: that is this task.
- That the seven tests fail by the stage's absence alone is an inference. This task is where it is shown or refuted.

## The order of work (the controller's; the brief's steps are inside it)

1. **Before any wiring: the stage's time by run (ruling R310).** Clause 12 of `tests/integration/liquids/test_liquid_parity_stages.gd` prints only the slowest run. Make it print each run's time for the slowest states (the stage name and the state: `edge_fill_at_the_words_end` and `guard_closed_by_an_out_particle` at least), run the clause alone on Vulkan then Metal (Task 19's report, `tests/perf/liquids/settling/diagnosis/device/task-19/task-19-report.md`, section 10, has the command it used for its `clause12_alone_*` logs), with the machine's load read before and after (`uptime`). Say from the code what one wait of the driver covers: `tests/perf/liquids/REPORT.md`, section "A device that fails a wait", records that on Metal the device's `sync` gave up at about 1 002 ms ("timeout waiting for fence"), which is a wait for a submission; `LiquidGpuSolver.run_substeps` and `LiquidGpuFrame.submit` say how many dispatches a submission of a tick holds. **Hand back before wiring** if a single settle dispatch on any state is at or over 500 ms.
2. **The brief's Step 1 and Step 2**: the failing tests, headless and windowed, each seen to fail.
3. **The brief's Step 3, the wiring.** With it, three things the brief's file list does not name (the crossings): `tests/integration/liquids/liquid_parity_scenes.gd` (`LiquidParityScenes.twin_stages()` gains `LiqSettle` between advection and the surface); `tests/integration/liquids/test_liquid_parity_stages.gd` (its five `driver` lines and its two whole-substep forms close here); `tests/integration/liquids/test_liquid_parity_apply.gd` (its clause "the apply's own fault in a tick" pins `1 + 12 * 65 + 8 = 789` dispatches at the header near line 237 and in `check()` near line 1563: with 89 a substep that is `1 + 12 * 89 + 8 = 1 077`, the derivation written).
4. **Right after the wiring and before any pin is re-taken: every difference printed, on Vulkan.** One run of the whole windowed runner with every line printed. Each kind of Task 17's all-lines tally must be gone, but for figures that pin the old laws (the scenarios' and any golden hash). In particular this run must SHOW the stage parity's two whole-substep forms equal (`edge gravity_after_a_load, substep` and `the stale pool, 37 of 60 kept, two substeps`), the five `driver` lines gone, the lost read's three lines gone, and the tick, readback and boundary parities at 0 but for a pinned hash. **A kind that stays is searched before any pin is re-taken**: a difference that arises only in sequence would be a parity fault that a re-taken pin would hide. If its cause is not found, hand back with the first differing word.
5. **The tick's submissions on the game's size (ruling R310).** With the stage in the substep, print for each of the twelve 96x72 scenes of `test_liquid_scenarios_gpu.gd` the longest submission of a tick in milliseconds, on both drivers, with the load. **Hand back before re-taking any pin** if a submission of a tick is at or over 500 ms on a scene (half of Metal's wait). The figures go into the report against two marks: the wait (about 1 000 ms on Metal) and the tick's 100 ms. No bound is added on any outcome: a cap is a law.
6. **The brief's Step 4, the pins.** See "The pins" below.
7. **The brief's Step 5**: both headless gates, then the whole windowed runner on Vulkan, then Metal: 11 of 11 on both.
8. **The brief's Step 6, the stall probe.** See "The stall probe" below.
9. The riders, the record, the commit.

## The brief's Interfaces, statement by statement

- **89 and 90.** A substep is 65 dispatches today and 66 with the spigot's (`tests/unit/test_liquid_dispatch_plan.gd` near lines 279 to 305); `dispatches_of("liq_settle")` is 24 (for each phase the five of `liq_cell_lists`, then the phase). The test's derivation is rewritten, not its figure alone.
- **`SUBSTEP_STAGES` names `liq_settle` between `liq_advect` and `liq_surface`**: the twin's order ends `..., LiqAdvect, LiqSettle, LiqSurface`.
- **"The within-tick skip covers them as every stage"**: the stage asks `idle()` first (Task 19).
- **"The bridge, the readback, the hash's fold and the save's fields are unchanged in form"**: the particle buffer is taken whole, word 14 (`W_SINK_CREDIT`) with it. `settle_work` is no state: never saved, uploaded, read back or compared.
- **The read counts.** `DOWNLOAD_READS` and `SLOW_READS` of `test_liquid_lost_read.gd` follow `LiquidGpuFrame.buffer_rows`; this task adds no state array, so they do not move; the headless hold `lost_read_counts_follow_buffer_rows` tells if they do.

## The windowed tests of Step 1, with what each must show

- **The tick parity over the stage**: the substep stage by stage, the tick substep by substep, the call patterns, the scenes at rest as fixed points with the flag clear, a waiting passage keeping the device awake and a finished one letting it sleep.
- **The width box with its boundaries (amendment 2's risk 41, ruling R288)** joins the tick parity here: the film's rest rests on the tick boundary's division, so bare substeps do not test it. `LiquidApplyStates.box_cases()` (Task 17) replays `width:16:Oil`; B1's record gives the twin at tick 67: hash 1433972325552695852, 199 live, 12 boundaries at which the live count rose. Take the figures from the twin headless on this tree first (the twin's laws have not changed since `4aee27a`; say if the figures differ from B1's), then hold the device to the twin tick by tick.
- **A save and a load on the device in the middle of a passage**: a credit not 0 at the save; the continued run's hash equals the uninterrupted one's.
- **The boundary's parity over 20 ticks of the golden scene.**
- Fixtures lay particles of at least `SIZE_MIN_Q` unless the mend is the subject (Task 17: three windowed fixtures failed by slivers the size rule joins).

## The pins (the brief's Step 4)

- A pin is re-taken only after step 4 of the order above shows the device equal to the twin. A re-taken pin over a device that differs from the twin would hide a parity fault.
- **A figure the twin can give is taken from the twin, headless, and the device is held to it.** The brief says the four scenes' hashes on the device (`fill`, `fill_10`, `laid_scaled`, `poured`) equal those of the twin's `game` run "of Task 14's record": that record predates nothing in the twin's laws as far as the controller knows, but do not lean on it: run the settling probe's set `game` on this tree (`tests/perf/liquids/settling/run_arm.sh`; its header gives the usage, the lock variable and the log directory; use an arm name of your own such as `task20`) and hold the device to those hashes. A difference is a parity fault at the game's size and is found before any pin.
- **`GOLDEN_96_*` and every figure of `test_liquid_scenarios_gpu.gd`** that no headless run gives are re-taken from the device by replay, twice, on both drivers, the four runs agreeing; the record lists every re-taken figure with its old and new value.
- **The judges of `fill`, `fill_10`, `laid_scaled` and `poured` read `LiquidScenarios96.rest_clauses`** (`tests/integration/liquids/liquid_scenarios_96.gd`): every clause is met, no clause is labelled UNMET, and `stale_unmet` and its calls go with the labels. **A scene left unmet is a lost gate**: if a clause is not met on the device, do not label it, loosen it or change the scene. Hand back with the scene, the clause and the figures (and what the twin shows for the same scene).
- The other eight scenes' judges keep their clauses; a figure that moves is a re-taken pin and is listed.

## The stall probe (the brief's Step 6)

- By hand, as the brief gives it: `godot --path . --script tests/perf/liquids/device_stall/stall_probe.gd`, then with `--rendering-driver vulkan`. No `-d`, so the wrapper is not owed; the probe stalls the device for seconds on purpose and opens a window; `tests/perf/liquids/REPORT.md`'s section gives its parts and its flags (read it first, and say whether the record there was last taken on Godot 4.6 or 4.8: the engine is 4.8 now).
- It is a run of record: take the probe lock (write the lock file, run, remove it; ruling R146), give each run a shell time limit, and read the count of Godot crash reports before and after (`ls ~/Library/Logs/DiagnosticReports/ | grep -ic godot`, 2 before this task). A new crash report stops the task: say so and hand back.
- Its lines go into `tests/perf/liquids/REPORT.md`'s section "A device that fails a wait", beside Task 14's count of the most valuations in a pair in a phase, with what step 5's submissions showed.

## The riders (small edits owed by earlier reviews; this task opens the files or their neighbours)

- `tests/integration/liquids/liquid_edge_states.gd`, the last sentence of `_air_side_word`'s docstring (near lines 398 to 400), reads "which is why no state of a substep shows the rule": say "which is why no state of a substep holds an AIR p word other than 0, the half of the rule this case shows (a pressing cell shows the other half, p_air against that 0)".
- `tests/unit/test_liquid_dispatch_plan.gd`, `_test_jacobi_rows`: the docstring's "whatever the constant is" against the verdict's pin `JACOBI_ITERATIONS == 40`: say the pin holds the hand derivation of 40 and 41.
- Lay by hand one FLUID cell over a borne pressing AIR cell (for example in `edge_16` of the edge states), so "a FLUID cell with a pressing AIR cell under it" no longer rests on the one instance the drawn particles give ((15, 12) over (15, 13), `p_air` 624). It is a new case of the stage parity and must be equal on both drivers.
- `tests/integration/liquids/test_liquid_parity_apply.gd`, `dead_slot_pool`'s docstring has one line past the paragraph's width: re-wrap it.
- `src/shaders/liquids/liq_settle.glsl`'s header says "statement for statement in its order": add one clause to its list of the GLSL's own forms saying the functions stand callee first, unlike the pack's order. Comment only; no include changes, so no hash line moves.
- No stage's statement is expected to change in this task. If one must, the rows of `tests/perf/exact_arith/STAGES_REREAD.md` for the changed functions are replaced with a dated bullet (ruling R293), and say why in the report.

## The run rules

- Every Godot run under `-d` goes through `tests/godot_safe.sh`, runs expected to fail included. A run the wrapper calls INVALID or STOPPED is neither red nor green. Never set `GODOT_SAFE` by hand. Give every run a time limit (`GODOT_SAFE_TIMEOUT`, and the shell tool's own); stdin from `/dev/null`.
- One Godot process at a time; one window at a time (the settling probe's headless `game` set through `run_arm.sh` may use its own process count, at most eight, with no window open beside it). Headless gates first; then windowed on Vulkan (`tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd`), then on Metal (the same without the driver flag). The whole windowed runner is about six minutes a driver now. Never `--generate-spirv-debug-info`.
- Before each run check that the probe lock is absent, and wait if it is there (a lock older than 20 minutes is stale; say so and go on): `/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/PROBE_OF_RECORD.lock`. For your own run of record (the stall probe) that file is the lock you write and remove.
- The owner's rule on stopping processes, verbatim: "Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). On macOS an option after the pattern of `pkill`/`pgrep` is read as a second pattern: `pkill -f name -n` once ended every other terminal tab and browser tab here (2026-12-15). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit. Put this rule in every subagent's brief. When a subagent says it stopped something, check what its command could match before calling it harmless. The hook `~/.claude/hooks/signal-guard.py` enforces this for shell commands. When it refuses a command, do not rephrase the command to get it through: ask me." If a hook refuses a command, do not rephrase it: stop and say so in the report. The hook also refuses a shell command whose text merely holds one of those command words, and one that runs a script made in the same command: write a script in one command and run it in the next.
- A wait loop carries a bound and prints "gave up"; it never tests a process listing against a pattern its own command line holds; none is left running at hand-back.
- Other Godot processes on this machine are other projects' and are left alone. Read the machine's load (`uptime`) beside every timing; a timing under load is not a measurement, and the record says which were.
- GDScript and GLSL only; never `@warning_ignore`; no `.tres` changed; no line of `src/liquids/twin/`. A cap that could change a result is a law: if one seems needed, stop and hand back.
- Stage by path, never `git add -A` or `git add .`, never `project.godot`; no push; no subagents.
- Read `date` before writing any clock time.
- Logs under `tests/perf/liquids/settling/logs/device/`, named `*_task20*.log` (the red runs, the all-lines run after the wiring, the gates of record on both drivers, the replays that give the pins, the stall probe's two runs), and the record `task20.md` in `task17.md`'s form, with the list of every re-taken figure. Scratch: `/private/tmp/claude-501/s/920716249564/scratchpad/t20`.

## When to stop and hand back (status NEEDS_CONTEXT or BLOCKED, with what the runs showed; commit nothing that is not green)

- A single settle dispatch at or over 500 ms (step 1), or a tick's submission at or over 500 ms on a 96x72 scene (step 5).
- After the wiring, a kind of difference stays whose cause is not found, or whose cause is in the twin, the pack or a stage of an earlier task.
- A clause of `rest_clauses` is not met on the device for one of the four scenes, or the device's hash of one of them is not the twin's.
- The four replays that give a pin do not agree.
- A cap seems needed; a driver refuses a stage; a new crash report appears; a hook refuses a command.

A hand-back with facts is a good outcome. A figure moved to make a line turn equal is not.

## The calls made in this file

1. The order of work puts two measurements (the stage's time by run; a tick's submissions at the game's size) and one all-lines run before any pin is re-taken (rulings R300, R303 and R310), which the brief's steps do not have.
2. The wiring takes three files the brief's list does not name (`liquid_parity_scenes.gd`, `test_liquid_parity_stages.gd`, `test_liquid_parity_apply.gd` with 789 becoming 1 077).
3. The four scenes' twin hashes are taken from a fresh headless run on this tree, not from Task 14's record.
4. A figure the twin can give is taken from the twin; only what no headless run gives is re-taken from the device.
5. The width box with its boundaries is in the tick parity (ruling R288).
6. Five riders from earlier reviews are in this task.
7. An unmet rest clause is a hand-back, never a label.
