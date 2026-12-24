# Spike 6 brief: the flat settle stage on the device, held to the twin and timed

Written by the controller on 2026-12-24. A spike: throwaway code in a scratch worktree, records kept. Nothing here goes into the tree.

## Why this spike exists

The settle stage (stage 14b) is the liquid solver's cost on the device. Its form in the tree is a loop of up to 32 passes inside one invocation a pair, each pass valuing every candidate: on the heaviest poured tick the four settle phases of one substep take 37.1 ms on Vulkan and 37.8 ms on Metal, a tick of poured 96 ms in the mean and 352 ms at the longest (Task 20b's table).

Spike 5 found, on the CPU reference (the twin) only, a settle law with no such loop: per phase one invocation a pair plans its transfers into order words, then one invocation a particle carries out its own order. Its step counts are 40 to 117 times lower on the same state, but **no device code exists for it and every device figure so far is arithmetic**. The owner's question is whether this form unlocks the GPU. This spike measures it.

## The two questions

1. **Can the flat stage be written for the device so that the device equals the twin's flat stage bit for bit?** Say plainly if any part of the law does not fit one invocation a pair or one invocation a particle.
2. **What does it cost on the device, against the tree's settle stage measured in the same session?** The four settle phases of a heavy substep, a whole tick of the scenes, and the crowd.

Two arms, one text: **F9** = `LIQ_SPIKE=flat,change,both,paceup,paydue`, and **F9 + `loudx`** (one condition: a loud pair with the gravity guard open also plans its exchanges). The other switches of `LiqSpike` are not this spike's; leave them unported unless one costs a line.

## Read first

The law and its reference:

- `tests/perf/liquids/settling_spikes/spike-5/report.md`, section 2 (the law in words, the bound on a plan thread) and section 5 (the step counts); `report-2.md` section 8 (the two candidate sentences, `relief1` and `loudx`, with their code places).
- In the worktree: `src/liquids/twin/settle_flat.gd` (the flat stage, `LiqSettleFlat`: `run`, `run_phase`, `_plan`, `_deliver`, `_apply`; the order words `_op`, `_amt`, `_e`, `_sa`, `_sb`, `_gain`) and `src/liquids/liq_spike.gd` (the switches). `src/liquids/twin/liquid_twin_solver.gd` shows where the substep calls it.

How the tree's settle stage reached the device, and how it was held and timed:

- `tests/perf/liquids/settling/diagnosis/device/task-19/README.md` and `task-19-report.md`: `src/shaders/liquids/liq_settle.glsl` (the tree's stage, 70 functions: the gather of a pair, S13's optimum, the exchange's amount, the sink's credit, the two-word routines) with `liquid_settle.glslinc`; `run_stage("liq_settle_<phase>")`; the parity clause over `tests/integration/liquids/liquid_settle_states.gd` in `test_liquid_parity_stages.gd`.
- `src/liquids/liquid_dispatch_plan.gd` (a stage's dispatches by name: `liq_settle_<phase>` is `liq_cell_lists` and then the phase's one dispatch), `src/liquids/liquid_gpu_solver.gd` (`run_stage`, `upload_state`, `download_state`), `src/liquids/liquid_shaders.gd`.
- The timing runners and their records: `tests/perf/liquids/settling/diagnosis/device/task-20/scratch/profile_poured.gd.txt` (poured on the device to tick 57, the first substep stage by stage, the settle stage as its four phases, each submitted and waited for, with the twin at the same state), `submissions.gd.txt` (the longest and the mean call of twelve substeps on the 96x72 scenes), `crowd_scale.gd.txt` (one over-full cell of n slivers); `tests/perf/liquids/settling/diagnosis/device/task-20b/README.md` (the table of times to compare with) and `task-20b/scratch/run_timings.sh.txt`, `wait_quiet.sh.txt` (the chain: a bounded wait for a quiet machine, the lock, the driver line read from each log).
- Spike 5's own cost tools, which build the same states on the twin: `tests/perf/liquids/settling_spikes/spike-5/tools/spk_cost_scene.gd` (`-- poured 57`, `-- fill 52`), `spk_crowd.gd`.

## What to build, in the worktree only

- The flat stage's device form: per phase the cell lists (the existing `liq_cell_lists`), then a **plan** dispatch (one invocation a pair of the phase, reading its two cells' lists and particle words, writing order words of its own cells' particles only), then an **apply** dispatch (one invocation a particle, reading and writing its own words only). The order words go in a buffer of their own (six words a particle) or in room you find; say which.
- Take the tree's routines from `liq_settle.glsl` where the flat law uses the same ones (the gather, the optimum, the exchange's direction and amount, the paced share, the sink's gain and cap, the two-word arithmetic). Copying text is fine in a spike; so is an include.
- Names in the dispatch plan so that `run_stage` runs a flat phase alone and the stage whole, and a switch under which the substep runs the flat stage in place of `liq_settle`. `loudx` as a constant or a pushed value, so both arms run from one text.
- **Do not change the law to fit the device.** The twin's `LiqSettleFlat` is the reference as it stands. If something in it cannot be done by one invocation a pair or a particle within a fixed bound, stop on that point, say exactly what, and time what does run.
- Every loop of the shader carries a bound from the data's own sizes (the lists' room, the classes' count, `ROUNDS`); no bound that could end a walk early.

## Exactness first (no time is read before these)

1. **Phase by phase and the stage whole**: the device's flat stage against `LiqSettleFlat.run_phase` and `run` on the same uploaded state, compared word for word as the stage parity does: on poured at tick 57, on fill at tick 52, on the states of `liquid_settle_states.gd` (all that load; they were written for the tree's stage and serve here as inputs), and on a crowd of 64 and of 256. Report the count of differing words; the aim is 0 everywhere.
2. **Whole scenes**: poured, wash, fill and laid_scaled (the 96x72 scenes of `liquid_scenarios_96.gd`) on the device with the flat stage in the substep, against the twin under the same `LIQ_SPIKE`, at each tick's hash point. Under F9, and under F9 + `loudx` for poured.
3. **Both drivers** (Vulkan and Metal). A windowed run is called a driver's only after its log's driver line is read and quoted ("Vulkan 1.2.x", "Metal 4.0").
4. **One mutation seen red**: break the shader in one place (an order word dropped in the apply, or a comparison turned in the plan), see the parity count differences, take it out.
5. Run a parity twice on one driver to see the same words both times (the law claims no write depends on thread order; a difference between two runs would refute it).

If exactness is not reached in about 90 minutes, do not go on polishing: write down where the device differs (which state, which word, which step of the plan), and still take the times of section T1 on what runs, labelled "not equal to the twin". The time is this spike's purpose.

## The times

Taken as Task 20b's were: one timing run at a time; before each a bounded wait for a quiet machine (`wait_quiet.sh`'s form: the 1-minute load under 5, polled every 30 s, at most 40 polls, "gave up" printed at the bound, and then run anyway and say so); the lock file `/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/PROBE_OF_RECORD.lock` written before a timing run and removed after it (if it is there and younger than 20 minutes, wait; older is stale); the load printed with each figure; the tree's stage and the flat stage timed **in the same session**, alternating, because the machine is shared.

- **T1, the heavy substep.** Poured on the device to the hash point of tick 57 (`profile_poured`'s way). On that one state, the settle stage's four phases: the tree's `liq_settle_0` to `_3` (the record is 37.1 ms on Vulkan), the flat stage under F9, the flat stage under F9 + `loudx`. For the flat stage give the lists, the plan and the apply apart as well as summed, and the four phases as one submission as well as dispatch by dispatch. Three takes each; give the least and the middle. Then the same on fill at tick 52.
- **T2, the whole tick.** `submissions`' way: the longest and the mean call of twelve substeps, and the calls at or over 100 ms, on poured (160 ticks), wash and fill, with the tree's stage and with the flat stage (F9; F9 + `loudx` on poured). The two laws run different courses, so this compares scenes and not states: say so beside the table. The record with the tree's stage: poured 96.0 ms mean and 352.2 ms longest, wash 70.3 ms longest, fill 57.2 ms longest (Vulkan).
- **T3, the crowd.** One over-full cell of 64, 128, 256, 512 and 1 200 slivers (`crowd_scale`'s way): the flat stage's phase 0. For the tree's stage run 64, 128 and 256 only and quote the record for 1 200 (44 084 ms on Vulkan): do not run the tree's stage on 1 200.
- **T4, if time is left.** At poured tick 57, the substep's other stages summed, to say what share of a substep the settle stage is under each law.

Vulkan first for everything; Metal for T1 and T2's poured at least.

## Where and how you work

- Work only in the detached worktree `/private/tmp/claude-501/s/920716249564/scratchpad/spike5` (HEAD `079f573`; it holds spike 5's change, recorded in `spike-5/spike-2.diff`; already imported by Godot: run `godot --headless --import --path .` there again after adding a shader). Make no commit anywhere, stage nothing, push nothing.
- Change no tracked file of the main repository `/Users/zholobov/src/gd-alchemy-proto`. Write the spike's records, and nothing else, into `/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-6/`: `report.md`, `spike.diff` (the worktree's whole change against `079f573`, new files included, made as `spike-5/spike-2.diff` was and leaving nothing staged), `logs/`, `tools/` (your runners), `logs/running-log.md` (a dated line for each step as you go, so that a stop loses nothing). This brief is already there. Spike 5's folder is committed: change nothing in it. If a write is refused, write the file in the worktree and say in your hand-back where it is.
- Never write under `tests/perf/liquids/settling/logs/` (the record) of either tree. Never touch `project.godot` or anything under `data/`.
- Dispatch no subagents. Do not read other agents' transcript files.

## Rules for every Godot run

- The device needs a window, so this spike's device runs are windowed. Every run is under a time limit and has `< /dev/null`. A windowed run under `-d` goes through `tests/godot_safe.sh` with `GODOT_SAFE_TIMEOUT` set and an outer `timeout` a minute longer, as `run_timings.sh.txt` shows. The project's rule: a script error under `-d` with no terminal aborts the engine, and a Godot run must never abort the engine. A run the wrapper calls invalid or stopped is not a result. Never set `GODOT_SAFE` by hand. A new runner carries the entry guard's line directly under `_init` or `_process`, as the runners you read do.
- One timing run at a time and nothing else of yours running beside it. Otherwise at most two device runs at once and at most six Godot processes of yours in all.
- Count the Godot crash reports in `~/Library/Logs/DiagnosticReports/` before your first run and after your last (0 now) and put both counts in the report.
- A wait loop carries a bound and prints "gave up" when it reaches it. It never tests `pgrep -f` or `ps | grep` against a pattern its own command line holds. No wait loop is still running when you hand back.
- In zsh an unquoted variable is not split into words: write flags out, do not pass several through one variable (a driver flag passed that way once ran Metal under a Vulkan name).
- The machine is shared: another project's Godot runs (under `gd-endless-drive`, at low priority) may be going on. They are not yours. Do not signal them and do not count them as yours.

## Stopping processes (the owner's rule, word for word)

> Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop.
>
> - Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). On macOS an option after the pattern of `pkill`/`pgrep` is read as a second pattern: `pkill -f name -n` once ended every other terminal tab and browser tab here (2026-12-15).
> - Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit.
> - Put this rule in every subagent's brief. When a subagent says it stopped something, check what its command could match before calling it harmless.
> - The hook `~/.claude/hooks/signal-guard.py` enforces this for shell commands. When it refuses a command, do not rephrase the command to get it through: ask me.

For you this means: every run is under a time limit, so nothing should need stopping by hand. If the hook refuses a command, do not rephrase it and do not get the same thing done another way: stop that step and put it in the hand-back. The hook also refuses a shell command whose text merely holds those command names, and a command that runs a script made in the same command: write a script with the file tool and run it in a later command.

## Time

About three hours. The order: the shader and the parity on poured at tick 57 first; then T1; then the whole-scene parity and T2; then T3; then the rest of the parity states, Metal, T4. If the three hours end before T2, hand back with what is measured and say what is not.

## The report (`report.md`) and the hand-back

1. **The answer**, in a few lines and one table: the settle phases of the heavy substep and the whole tick of poured, the tree's stage against the flat stage, both drivers; and whether the device equals the twin.
2. **What was built**: the files, the buffers, the dispatches a phase and a substep, every loop's bound, what was taken from `liq_settle.glsl`.
3. **Exactness**: each check of the list above with its count of differences, the mutation's red count, the two runs compared.
4. **The times**: T1 to T4, each figure with its driver line, the load at the time and the number of takes; the tree's figures of this session beside the record's.
5. **What resisted the device form**, if anything: the part of the law, why, and what you did (never a change of the law).
6. **What was not done.**
7. **Every command that ran Godot**, and what was stopped, refused or left running; the crash report counts.

Hand back in this form: a first line `STATUS:` with one sentence; then the table of section 1; then the points of sections 5 and 6 in a line each; then where the records are; then stopped, refused, left running. Do not paste logs.
