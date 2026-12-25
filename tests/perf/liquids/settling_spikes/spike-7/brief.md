# Spike 7, part 1 brief: is the flat settle law's behaviour as good as today's, everywhere a player could see?

Written by the controller on 2026-12-24. A spike: throwaway code in a scratch worktree, records kept. Nothing here goes into the tree.

## Why this spike exists

Spikes 5 and 6 found a settle law shaped for the GPU (the "flat" law) and measured it on the device: the heavy substep's settle phases 1.5 ms for 29.8 ms, a poured tick 21 to 30 ms in the mean for 96 ms, none over the 100 ms budget for 82 of 159. On 2026-12-24 the owner said yes to adopting it and to its variant in which two liquids trade places while still moving (`loudx`), and asked for one thing before the design is written, in these words:

> let's spike and confirm we are not making any behavior worse or unrealistic while we drastically improve perf

This part builds the comparison that answers that, and runs it. A second part (another seat, later) will try cures for the known defects and judge each cure with the comparison you build, so the comparison has to be one command an arm.

You did not write the flat law and you are not asked to defend it. A plain list of where it is worse, with sizes, is the result wanted. So is a list of where today's law is the worse one, and of what looks wrong under both.

## The arms

- **R0**: the law in the tree (no `LIQ_SPIKE`).
- **FX**: `LIQ_SPIKE=flat,change,both,paceup,paydue,loudx` (spike 5's F9 with the quiet gate lifted for the exchanges). This is the candidate: it is the arm spike 6 timed at 21 ms a tick, and it has a device form that equals the twin word for word on both drivers.
- **F12**: FX with `relief1` added (`LIQ_SPIKE=flat,change,both,paceup,paydue,relief1,loudx`). Twin only, no device form. Run it where a cell over a cell of one liquid could matter (the one-liquid sets) and for the gates as a whole; it is the second candidate.

## Read first

- `tests/perf/liquids/settling_spikes/README.md` (the last section: spikes 5 and 6 in short).
- `tests/perf/liquids/settling_spikes/spike-5/report.md`, sections 1 to 3 (the law in words, what was run, the gates), and `report-2.md` whole (the known defects: the bead, the two sealed wells, the particle deficit, the vessel's later and rougher rest, the gate lines not passed; section 10 lists every command that ran Godot, which shows how each set is run under an arm).
- `tests/perf/liquids/settling_spikes/spike-6/report.md` (the device form; `tools/scene_hashes.gd` runs the 96x72 scenes on the device tick by tick).
- The settling design's goals, `docs/superpowers/specs/2026-11-23-liquid-settling-design.md` (G1 to G6 and the anti-goals; the owner has since relaxed G1: exact rest and sleep are not required, a right state with "leftover motion too small to see" is).
- The probe: `tests/perf/liquids/settling/settling_probe.gd` (the sets, the ROW lines, `--gates`), `settling_measure.gd` (the measures), `settling_scenes.gd`, `settling_gates.gd` (H1 to H5, K1 to K8), and in the worktree `tests/perf/liquids/settling/spk_seen.gd`: **what the player sees**, the drawn state of a cell by the renderer's own rule (`src/cells/cell_compose.gdshader`: a liquid cell is drawn as a flat block in its dominant substance's colour, darkened when its fill is under 0.75 of a cell, and not at all under a sixteenth). Liquid is drawn once a tick (10 Hz).
- The 96x72 scenes: `tests/integration/liquids/liquid_scenarios_96.gd` (poured, wash, fill, laid, and the builders for a ledge, a drop, a bubble, a calm pool).

## What "worse" and "unrealistic" mean here (fixed before any run)

Everything is judged on the drawn state first: a difference no drawn cell shows is recorded with its size and called not visible.

**A. The end state** (each arm at its rest, or at the run's end if it never rests). Absolute checks, applied to every arm alike:

1. Books: every substance's amount equal to the start's plus what was poured, to the q.
2. Order: no denser liquid drawn over a lighter one in a column where both cells are liquid (and the probe's unsorted amount in q).
3. Floating: no drawn liquid cell at rest with an empty cell (not wall, not liquid) directly under it.
4. Level: within one connected open pool, the surface's spread in q (the probe's measure), and the count of surface cells whose drawn state (full or partial) differs from both neighbours' (mottle).
5. Over and holes: the probe's `over` and hole measures; and the count of drawn liquid cells against the amount (a pool that draws visibly smaller or larger than its amount).
6. Stranded liquid: drawn liquid cells at rest that are not joined (4 neighbours) to a pool of 4 cells or more: the count and their amounts. Cells that hold two liquids beside an empty cell (the bead) are counted here too.
7. Speckle: drawn cells of one liquid whose liquid neighbours are all of another, away from the interface row.

An arm is **worse** at the end state when it fails a check the other passes in a way a drawn cell shows; **worse, not visible** when only the q figures differ.

**B. Stillness** (the relaxed G1). For each arm: the last tick on which any drawn cell changes ("drawn-still from"), and after it nothing may change: count every drawn change later than 20 ticks after the scene's stop-of-motion as flicker (a cell going A, B, A within 10 ticks counted apart: that is the churn a player would see). Run at least 100 ticks past each arm's rest in the picture scenes, to catch late churn. The solver's own sleep is recorded, not judged.

**C. Times.** From the scene's stop (the end of its last pour, or tick 0 for a laid scene): sorted from, drawn-still from, at rest. An arm is **later** when it is behind the other by more than 10 ticks (1 s), **sooner** when ahead by more than 10. Give the distribution over each set and list every scene that is later.

**D. The course of the motion** (G5: the motion that worked stays). Tick by tick during the pour and the settling: the liquid's centre of mass (x and y, by substance), the highest liquid row, the pool's leftmost and rightmost drawn columns, the count of airborne drawn cells (no drawn cell and no wall under them), the count of drawn cells, the probe's momentum, the speckle count. Two courses diverge by themselves, so each scene needs a yardstick: run R0 once more with the pour started one tick later (or, for a laid scene, mirrored left to right and read mirrored back) and take the gap between the two R0 courses as the scene's own scatter. The candidate's course is **unremarkable** where its gap to R0 is within twice that scatter, and **different** where it is not: for each "different" say in what (falls faster, spreads slower, sorts through sooner, splashes less) and by how much.

**E. Physical sense**, on scenes made for the purpose, each arm alike:

1. Left and right: a symmetric scene (a centred column of water let go in a symmetric box; a centred pour) keeps its centre of mass at the centre: the greatest offset in q over the run, and the difference of the two halves' amounts at rest.
2. Sinking speed: a cell of mercury let go at the top of a deep pool of water (and a pour of mercury into a pool of water at rest): ticks to reach the floor against its free fall through air over the same height, and against R0. The same for oil rising from the floor. With `loudx` a liquid sorts while it moves: say whether anything passes through a pool faster than it falls through air.
3. The front: a dam break (a column of water at one wall): the front's column tick by tick, and the ticks to level.
4. Viscosity (G6): the same pour of each liquid the data has: the order of their times to level is the order of their viscosities under each arm.
5. A second pour into a pool at rest, of the same liquid and of another: it wakes, and comes back to a right state.
6. Three liquids poured in turn into the game's vessel.
7. A long idle: a poured pool left for 600 ticks: nothing drawn changes after it is still.

A scene where every arm fails a check is the tree's own limit: record it as "under both" and go on.

## What to run

In this order of priority (the order is the order to drop from, from the bottom, if time runs short):

1. The harness itself, on pour:Water and pour2:mw under R0 and FX, until its rows and tables are right. Make a failure seen once: feed it a state with a floating cell, a wrong order and a flicker by hand and see each counted.
2. The pours, pours2 and the family under R0 and FX (A to D).
3. The scenes of E under R0 and FX.
4. The 96x72 scenes (poured, wash, fill, laid, and E's 5 to 7 at this size) under R0 and FX. These may run on the device (windowed, Vulkan): spike 6 showed the device equal to the twin for both arms, and a tick is tens of milliseconds there where the twin takes many seconds. If you do, check one scene's end hash against the twin's known hash for each arm before trusting the rest (the tree's poured pin is in `tests/integration/liquids/test_liquid_scenarios_gpu.gd`; the flat arms' are in spike 6's logs).
5. The pictures (below).
6. The other sets under FX against R0: the order set plain, reversed and shuffled (G4: the three must agree to the hash under FX, as they do under R0), the sink set, the width boxes with width:vessel, the game set, odd, outside, heap, rows, flips, deep, pockets, and spike 5 part 2's 45 fixtures (`tools/spk_fixtures.gd`). For R0 the record's logs may be read where a measure is in their rows already; a measure that is not there needs R0 run again.
7. The probe's gates as a whole over FX's logs and over F12's (`spike-5/tools/gates.sh` shows how), beside R0's.
8. F12 on the pours, the one-liquid family scenes and the fixtures.

## The pictures (for the owner's eyes)

For about ten scenes (pour:Water, pour2:wm, pour2:mw, the 96x72 poured, wash and fill, width:vessel, the three-liquid pour, the second pour, and every scene the tables call worse in a way a drawn cell shows), a PNG sheet: one row a chosen tick (several during the pour, the stop, then +5, +10, +20, +40 and the end), one column an arm (R0, FX), every cell drawn by the renderer's rule (the dominant substance's colour from the renderer's palette, darkened when partial; wall and empty as the sandbox shows them or plainly apart), with the scene, the arm and the tick written on it. And for the 96x72 poured scene and one two-liquid pour a side-by-side animation of the whole run (GIF or MP4). `Image.save_png` works headless; the machine has Python 3 with PIL 13, `ffmpeg` and ImageMagick (`magick`). Keep the folder under about 3 MB.

## The harness

- One command an arm: `tools/compare_arm.sh <arm name> <LIQ_SPIKE value or "-" for R0> [set ...]` runs the sets under the arm into `logs/<arm name>/`, and `tools/verdict.py <arm A logs> <arm B logs>` prints the tables and the verdict lines from the logs alone. Part 2 will run both on arms it makes; write the usage at the top of each.
- A compact line a tick and a line a scene, machine readable, so that every table is made by a script from the logs and none by hand.
- New measures go in new files of the spike (as `spk_seen.gd` is), behind an environment switch, off by default: with the switch off the probe's rows are as they were.
- Do not change the law: `src/liquids/twin/settle_flat.gd`, `src/liquids/liq_spike.gd`, the shaders and the tree's stages stay byte for byte as they are (part 2 changes the law, not you). If you find what looks like a defect in the law, write it down with the state that shows it.

## Where and how you work

- Work only in the detached worktree `/private/tmp/claude-501/s/920716249564/scratchpad/spike5` (HEAD `079f573`; it holds spikes 5 and 6's change, recorded in `spike-6/spike.diff`; already imported by Godot: run `godot --headless --import --path .` there again after adding a script). Make no commit anywhere, stage nothing, push nothing.
- Change no tracked file of the main repository `/Users/zholobov/src/gd-alchemy-proto`. Write the spike's records, and nothing else, into `/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7/`: `report.md`, `spike.diff` (the worktree's whole change against `079f573`, new files included, made as `spike-6/tools/make_diff.sh` makes it and leaving nothing staged), `logs/`, `tools/`, `pictures/`, `logs/running-log.md` (a dated line for each step as you go, so that a stop loses nothing). This brief is already there. The folders of spikes 5 and 6 are committed: change nothing in them. If a write is refused, write the file in the worktree and say in your hand-back where it is.
- Never write under `tests/perf/liquids/settling/logs/` (the record) of either tree: point `SETTLING_DIR` away from it, as spike 5's commands do. Never touch `project.godot` or anything under `data/`.
- Dispatch no subagents. Do not read other agents' transcript files.

## Rules for every Godot run

- Twin runs are headless. A device run needs a window. Every run is under a time limit (`timeout`) and has `< /dev/null`. A run under `-d` goes through `tests/godot_safe.sh` with `GODOT_SAFE_TIMEOUT` set and an outer `timeout` a minute longer (`spike-6/tools/run_one.sh` shows the form). The project's rule: a script error under `-d` with no terminal aborts the engine, and a Godot run must never abort the engine. A run the wrapper calls invalid or stopped is not a result. Never set `GODOT_SAFE` by hand. A new runner carries the entry guard's line directly under `_init` or `_process`, as the runners you read do.
- At most eight Godot processes of yours at once, of which at most two windowed.
- A windowed run is called a driver's only after its log's driver line is read and quoted.
- No time is measured in this part. The machine is heavily loaded today (the 1-minute load was 43 at 19:26) by another project's Godot runs (under `gd-endless-drive`, at low priority). They are not yours. Do not signal them and do not count them as yours. Plan for slow twin runs: short queues, one arm each, the long scenes on the device.
- Count the Godot crash reports in `~/Library/Logs/DiagnosticReports/` before your first run and after your last (0 now) and put both counts in the report.
- A wait loop carries a bound and prints "gave up" when it reaches it. It never tests `pgrep -f` or `ps | grep` against a pattern its own command line holds. No wait loop is still running when you hand back.
- In zsh an unquoted variable is not split into words: write flags out, do not pass several through one variable.

## Stopping processes (the owner's rule, word for word)

> Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop.
>
> - Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). On macOS an option after the pattern of `pkill`/`pgrep` is read as a second pattern: `pkill -f name -n` once ended every other terminal tab and browser tab here (2026-12-15).
> - Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit.
> - Put this rule in every subagent's brief. When a subagent says it stopped something, check what its command could match before calling it harmless.
> - The hook `~/.claude/hooks/signal-guard.py` enforces this for shell commands. When it refuses a command, do not rephrase the command to get it through: ask me.

For you this means: every run is under a time limit, so nothing should need stopping by hand. If the hook refuses a command, do not rephrase it and do not get the same thing done another way: stop that step and put it in the hand-back. The hook also refuses a shell command whose text merely holds those command names, and a command that runs a script made in the same command: write a script with the file tool and run it in a later command.

## Time

About two and a half hours. If the time ends before item 6 of "What to run", hand back with what is measured and say what is not: items 1 to 5 are the purpose.

## The report (`report.md`) and the hand-back

1. **The answer**, in a few lines and one table: for each of A to E, the scenes in which FX is better, the same, worse in a way a drawn cell shows, and worse only in q; then every "worse" by name with its size.
2. **The harness**: the measures as built (each with its exact rule), the commands, and the failure seen once.
3. **A, B, C by set**: the tables, the distributions, the later scenes.
4. **D**: the scenes' own scatter, and where FX's course is different and in what.
5. **E**: each scene, each arm.
6. **The pictures**: the list, with a line on what each shows.
7. **G4 and the gates**: the order set's hashes, the gate lines of each arm.
8. **F12 against FX**, where it was run.
9. **Under both**: what looks wrong under R0 as well.
10. **What was not done.**
11. **Every command that ran Godot**, and what was stopped, refused or left running; the crash report counts.

Hand back in this form: a first line `STATUS:` with one sentence; then the table of section 1 and the list of "worse" by name; then sections 9 and 10 in a line each; then where the records are; then stopped, refused, left running. Do not paste logs.
