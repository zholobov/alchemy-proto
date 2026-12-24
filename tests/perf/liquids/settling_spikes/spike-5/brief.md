# Spike 5 brief: a settle stage shaped for the GPU, under the relaxed rest goal

Written by the controller on 2026-12-24 for one spike agent. You know nothing of this project's history; everything you need is in this file and in the files it names. Read this whole brief before anything else.

## Why this spike exists

The project is a 2D alchemy simulation in Godot 4.8 (GDScript and GLSL compute shaders). Liquids are particles on a pressure grid (a PIC/FLIP solver in integers), with a CPU reference in GDScript (the "twin", `src/liquids/twin/`) that the GPU form must equal bit for bit. One stage of the solver, the settle stage (stage 14b, `LiqSettle`), makes poured pools come to rest in a right state. It is correct and it is slow on the GPU:

- For each pair of neighbouring cells it runs passes; each pass values every candidate (every particle as a whole move, every swap, exchange and share) on the pair as it stands, takes the best one, and repeats. In the heavy test pour one pair values about 100 candidates a pass, each by walking the pair's particles: up to 50 000 steps in one GPU thread, at about 1 microsecond a step, and the dispatch waits for its slowest pair.
- Measured: the settle stage is about 85 percent of a heavy substep on the device (37 ms against 6.5 ms for the 18 other stage calls). The counts are in `tests/perf/liquids/settling/diagnosis/device/task-20/cost-probe/task-20-cost-probe.md` and `tests/perf/liquids/settling/diagnosis/device/task-20b/README.md`.

On 2026-12-24 the owner relaxed one requirement of the settling design. The design's goal G1 was: a poured pool is asleep within a stated number of ticks, in an exact fixed point. The owner's words: "i accept the amendment of leftover motion is too small to see". So the goal is now: **after a disturbance ends, the pool reaches a right state and whatever motion is left is too small to see.** An exact fixed point and sleep are no longer required. They are still welcome where they happen, and you report them.

## The question

Is there a settle law built only from steps that are small, bounded work for one GPU thread, that gives the right state with leftover motion too small to see, with the books exact and the result independent of thread order? And how much work per thread does it need?

A clear "no, and here is the mechanism that defeats it" is a full result. Do not bend a measure to get a yes.

## Read first

1. `docs/superpowers/specs/2026-11-23-liquid-settling-design.md`: sections 1 to 4, all of 6 (the laws S1 to S18 and the size rule 6.11), 10.2 (scene sets and measures). It is long; these sections are what matter.
2. `tests/perf/liquids/settling_spikes/README.md`: how spikes 1 to 4 were run and recorded. This spike follows the same form.
3. The twin: `src/liquids/twin/liquid_twin_solver.gd` (find where a substep runs `LiqSettle`), the seven `src/liquids/twin/settle_*.gd` files, `src/liquids/twin/stage_cell_lists.gd`.
4. The probe: `tests/perf/liquids/settling/settling_probe.gd` (its header is the manual), `settling_scenes.gd`, `settling_measure.gd`, `settling_gates.gd`, `run_arm.sh`. The record of the laws in the tree: `tests/perf/liquids/settling/REPORT.md` and the logs under `tests/perf/liquids/settling/logs/record/` and `record_width/`.
5. How liquid is drawn: `src/liquids/liquid_layer.gd` and `src/cells/cell_compose.gdshader`.

## What "shaped for the GPU" means here (the spike's hard constraint)

Write the stage in GDScript in the twin, as explicit passes over arrays, so that each pass could be transcribed to one compute dispatch:

- A phase is a fixed, small number of passes (aim for four or fewer a phase; say the count you end with). No pass loop whose length depends on the state.
- A pass runs one thread per particle, per cell or per pair. A thread reads only arrays as the pass before left them, and fields no pass writes. Where a pass would read what it writes, it reads a copy made before the pass.
- A thread writes only its own element's words, or adds into, or takes a least or a greatest into, a shared slot. Those are the only shared writes, so thread order cannot matter.
- Work per thread is bounded by a small multiple of the number of particles in its one or two cells: a few walks of its own cell's list and the neighbour's. No loop of "choose the best, apply it, choose again". No candidate valued by a walk inside a walk.
- Integers only. Products and quotients the GPU can form in two words, signed quantities divided by orientation, as the stage in the tree does. No float.

Count the work: give every pass step counters (a step is one iteration of a walk over particles or classes) and report, per substep, the number of passes, the greatest step count of any one thread, and the sum over threads.

## What must still hold (unchanged from the settling design)

- **A right state** (G2): no cell holds more than a cell and a particle; no cell under liquid is empty; the surface is flat (to the dead band where the top layer reaches every column, to one particle where it is lone drops on a full row); heavier lies under lighter in every column; the owner's pit holds one cell.
- **Books** (G3): amount per substance, energy and solute amounts unchanged by every run of the stage, to the quantum. The probe's tick identity must hold on every tick of every scene.
- **Replay** (G4): the stage is an integer function of the state and does not depend on the order its threads run in. Show it: run passes with the thread order reversed or shuffled on at least four scenes and compare end hashes.
- **The motion that worked stays** (G5): the stream, the splash, the bubble's rise, the washing of sand (the probe's `motion` set and the conditions of scenarios 4 and 5).
- **Viscosity orders the liquids** (G6): a thicker liquid levels more slowly and lets a heavier one sink through it more slowly.
- **Forbidden even if it works**: moving matter farther than the neighbouring cell; a term keyed to a situation (the pit, a ledge, the top row); a rest reached by tolerating a wrong state; matter deleted by a threshold; a write whose value depends on thread order.

## "Too small to see", as a measure (the controller's ruling R327)

Liquid is drawn once a tick from the layer's bytes: a cell shows its dominant substance when its fill is at least a sixteenth of a cell, in a darker tone under three quarters of a cell. Read `liquid_layer.gd` and the compose shader, and state the exact function you use for a cell's drawn state (which substance, which tone, and the gas or sediment tint if the shader draws one).

Add these measures (in the worktree's probe, or a side script that reads the same runs):

- **still at**: the first tick after the stop from which no cell's drawn state changes until the run's end. A run must go at least 100 ticks past it (or to the scene's cap) for the figure to count.
- **flicker**: the number of cell-ticks whose drawn state changed in the run's last 50 ticks. The pass mark is 0.
- **fill motion**: the greatest change of one cell's `fill_all` between two tick ends in the last 50 ticks, in quanta. This is for a finer renderer later: report it, it has no pass mark.
- particles still moving at the end; the tick it fell asleep, if it did.

Where a scene runs on a bare twin with no readback, form the same two arrays the layer reads (`fill_all`, `dominant`) from the twin's state by the layer's own rule, and say so.

These measures are needed for the laws in the tree as well (arm R0), on the priority scenes at least, so that a new law is compared with the old one on the same terms.

## The controller's starting sketch (you may depart from it; say where and why)

The stage's potential (S6) depends only on per-cell totals: the fill, the class sums, the pressure. So the best transfer of a class across a face can be computed from totals alone, with fixed work, and then carried out by the particles in parallel.

- Keep as they are: S1 (where the stage runs), S2 (four phases of disjoint pairs), S3 (classes, keys, order), S4 (who takes part, in flight), S5 (the loud gate), S6 (the potential), S9 (how a crossing particle lands, with its velocity zeroed across the face), S11 (the dead band), S12 (the share's pace by viscosity), S13 (the optimum), S14 (a share carries energy and solutes in proportion), 6.11 (the size rule at the tick boundary).
- Replace S7, S8, S10, S15 and S17 (the pass loop and its candidates), and S18's credit if a plain rate serves:
  1. A pass over particles adds each particle's amount into its cell's sum for its class (and for its key, if you need it).
  2. A pass over pairs computes, from those sums, the optimum single transfer of each class by S13, and in a quiet pair of more than one class the optimum exchange of two classes (S15's closed form, on class sums), capped by the sink rate of S18 written as an amount a substep.
  3. A pass over particles carries the transfers out. Whole particles cross by a prefix rule: a particle crosses when the amounts of its class's taking-part particles before it in its cell's order, plus its own, come to no more than the transfer. What is left under one particle passes as shares to particles of the same key in the other cell (to the first of the key, or in proportion), the receivers' gains summed by adds.
- A transfer carried out this way never exceeds the optimum, so for one class it is still a descent of S6's potential, and exact rest may survive after all. Report whether it does.
- The known hard part is two liquids in full cells: whole particles of unequal amounts crossing both ways leave one cell over a cell (the reason S8 and S17 exist). Find what the parallel form does about it, and say what it costs.

## Arms

- **R0**: the laws in the tree, switch off. Check first that R0 in the worktree reproduces the record's end hash on one scene.
- **F1, F2, ...**: your law and its variants, each behind a switch (one small switch file, as spikes 1 to 4 used `src/liquids/liq_spike.gd`, read from the environment or the probe's arguments). Name each arm as a set of switches and keep the list in `tools/`.

## Scenes, in order of priority

Begin small and iterate on the law; run whole sets only for the arms worth it.

1. The two playtest pours (set `pours`) and the two-liquid pours (set `pours2`).
2. A dozen family scenes of your choice that cover one liquid, two liquids, and a ledge.
3. Then whole sets for the best arm: `family` (58), `outside` (8), `game` (6), `motion` (2), `sink`, `width`, `heap`, `order`.
4. The cost count at the heaviest ticks of the pours and the game scenes, and on a crowd (one over-full cell of 1 200 slivers; the fixture is described in the cost probe's record).

Compare every figure with the record's rows for the same scene.

## Where and how you work

- Work only in the detached worktree `/private/tmp/claude-501/s/920716249564/scratchpad/spike5` (HEAD `079f573`, already imported by Godot). Make no commit anywhere, stage nothing, push nothing.
- Change no tracked file of the main repository `/Users/zholobov/src/gd-alchemy-proto`. Write the spike's records, and nothing else, into `/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-5/`: `report.md`, `spike.diff` (the worktree's `git diff` against `079f573`), `logs/`, `tools/`. This brief is already there. If a write there is refused, write the file in the worktree, and say in your hand-back where it is.
- Point the probe's logs away from the record: set `SETTLING_DIR` to a directory under the worktree or the scratchpad. Never write under `tests/perf/liquids/settling/logs/` of either tree's record folders.
- Never touch `project.godot`, anything under `data/`, or the windowed and device tests. This spike is headless and on the twin alone. No GLSL is written in this spike.
- Dispatch no subagents. Do not read other agents' transcript files.

## Rules for every Godot run

- Headless, under `timeout`, with `< /dev/null`. At most six Godot processes at once (the owner may be using the machine).
- A probe run carries no `-d`. Any run under `-d` goes through `tests/godot_safe.sh` (the project's rule: a script error under `-d` with no terminal aborts the engine, and the owner's rule is that a Godot run must never abort the engine). A run the wrapper calls invalid or stopped is not a result. Never set `GODOT_SAFE` by hand.
- A wait loop carries a bound and prints "gave up" when it reaches it. It never tests `pgrep -f` or `ps | grep` against a pattern its own command line holds. No wait loop is still running when you hand back.
- In zsh an unquoted variable is not split into words: write flags out, do not pass several through one variable.

## Stopping processes (the owner's rule, verbatim)

"Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). On macOS an option after the pattern of `pkill`/`pgrep` is read as a second pattern: `pkill -f name -n` once ended every other terminal tab and browser tab here (2026-12-15). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit. Put this rule in every subagent's brief. When a subagent says it stopped something, check what its command could match before calling it harmless. The hook `~/.claude/hooks/signal-guard.py` enforces this for shell commands. When it refuses a command, do not rephrase the command to get it through: ask me."

For you this means: every run is under `timeout`, so nothing needs stopping by hand. If a hook refuses a command, do not rephrase it; note it in the report and go on another way that needs no signal. The hook also refuses a shell command whose text merely holds those command names, and a command that runs a script made in the same command: write a script in one command and run it in the next.

## Time

About four hours of wall time. If the law is not found in that time, stop and report what was tried, with the mechanism of each failure traced on one example. Keep a short running log of arms and findings in `logs/` as you go, so a broken-off spike still leaves its record.

## The report (`report.md`)

Write it for a reader who has not seen this brief:

1. The answer to the question, in three sentences.
2. The law as built: each pass with its thread unit, what it reads, what it writes, and its bound on work per thread. Every place it departs from the controller's sketch and why.
3. A table of arms against measures, the record's figures beside them: the right-state measures, still at, flicker, fill motion, asleep at, moving at the end, books, for the priority scenes and then per set.
4. Where it fails or is worse than the laws in the tree, each with its mechanism and one traced example.
5. The cost count: passes a substep, the greatest steps of one thread and the sum, at the heaviest ticks and on the crowd, beside the tree's stage (the cost probe's figures).
6. The order check and the books check, with the commands.
7. What the law leaves out that the tree's laws have, and what was not done.
8. Every command that ran Godot, and anything stopped or refused.

Hand back to the controller: a status line (found a law / found none / broken off), five lines of summary, and the paths of the records.
