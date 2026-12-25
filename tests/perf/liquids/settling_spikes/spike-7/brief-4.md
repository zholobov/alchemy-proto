# Spike 7, part 4 brief: the wide pool, `loudfall` and gas, the sets not yet run, and the package the owner decides on

Written by the controller on 2026-12-25. A spike: throwaway code in a scratch worktree, records kept. Nothing here goes into the tree. This part is law work: one trace, one small change, then a comparison finished and laid out for a reader who has not followed the spike.

## Why this part exists

The owner is adopting the flat settle law for its speed on the device, and asked first, in these words:

> let's spike and confirm we are not making any behavior worse or unrealistic while we drastically improve perf

Parts 1 to 3 compared the tree's law (**R0**) with the flat law with `loudx` (**FX**, `LIQ_SPIKE=flat,change,both,paceup,paydue,loudx`) on what the renderer draws, traced three defects and built a change for each behind switches. The arm part 3 carried through is **LU** = FX with `loudfall`, `lone` and `loudway`. On what is drawn it is not later or worse than the tree in any of the 85 scenes it ran, and better in several. The owner cannot be given the choice yet, because four things stand open:

1. **The wide pool.** In the full-width vessel (width:vessel, a bowl 92 columns wide, one liquid) FX goes on moving about twice as long after the pour stops, flickers until 12 s after it, and ends with a strip of thin cells at one wall. It is the one large regression a player would see, it is FX's own (one liquid, so not `loudx`'s), and its mechanism is not known.
2. **`loudfall` and gas.** With `loudfall` the twin stops on the tree's own arithmetic assertion in 4 of 40 gas-pocket fixtures (the tree 2, FX 0): a pocket's gas counts as a second class. `loudfall` kept to liquids was not built.
3. **Sets never run under the candidate**: outside, heap, flips, sink, game, odd, deep, and some sandbox scenes; part 1's course and sense measures.
4. **The lone cell of oil under water** never rises unless `ride` is on, and `ride` meets the tree's open bound in one more gas-pocket fixture.

This part closes 1 to 3, looks at 4 for a bounded time, and ends with **the package the owner decides on**. A plain "this is the mechanism; no change that keeps the form ends it; this is what each way of leaving it costs" is a full answer for item 1.

## Read first

- `report-3.md` in this folder, whole: section 1 (the list), 2.3 (`loudfall`), 4 (each change against the points), 5 (the law's sentences, the bound, the cost), 6 (what was run), 6.7 (what was read of the vessel from the logs), 7 (what was not done), 8 (the crash and its cause).
- `brief.md` (what "worse" and "unrealistic" mean: it binds this part), `report.md` (part 1's harness and its exact rules; the course measure D and the sense checks E), `report-2.md` sections 3 and 5.
- `logs/controller/README.md` and `logs/controller/vessel/` (the controller's vessel runs: the logs, the verdicts, the sheet and the animation).
- `../spike-5/report.md` section 2 (the flat law in words; the bound on a plan thread).
- In the worktree: `src/liquids/twin/settle_flat.gd`, `src/liquids/liq_spike.gd`, `src/liquids/twin/stage_merge_split.gd`, the tree's settle stage beside it (`src/liquids/twin/stage_settle.gd` and the files it calls), `tests/perf/liquids/settling/settling_probe.gd` (the width set), `spk_course.gd`.
- The settling design's goals and anti-goals, `docs/superpowers/specs/2026-11-23-liquid-settling-design.md` (G1 is relaxed by the owner: a right state with "leftover motion too small to see"; the anti-goals stand: no rest by tolerating a wrong state, no rule for a situation, no relocation farther than the neighbouring cell).

## The judging, as it stands now

The measures are part 3's (two samples an arm for scenes with inputs, `tools/judge2.py`; one sample with `SPK_BOUNDARY=1` for laid states). What changed is what they decide (the controller's ruling R354):

- **Blocking** for a change or an arm: anything drawn that is later or worse than the tree by the two-sample rule; a script error or failed assertion in a scene where the tree has none; the order set not giving one solver hash plain, reversed and shuffled; books not exact; the form broken, or a substep's counted steps on poured at tick 57 more than a quarter over FX's 6 209.
- **A price, listed for the owner and not blocking**: a time that is later where nothing drawn differs; a state that is right on screen and never asleep.

A change that fails a blocking point is not bent until it passes: report it with its figures.

## The work, in order

### 1. `loudfall` kept to liquids (bounded: half an hour of your time, plus its runs)

A new switch (leave `loudfall` as it is), off by default, with the law's sentence beside it: `loudfall`'s predicate counts liquid classes only, so that a pocket's gas is no second class to it. Read first how a gas class enters a pair (S3, S4) and say in a line whether "two liquid classes or more" is a statement the plan thread can make from words it already reads.

Then, with the arm **LV** = LU with the new switch in `loudfall`'s place:

- the pockets set once: which fixtures stop the twin, against FX's 0 and the tree's 2 (`logs/R0p`). If one still stops that FX does not, trace that one: the pair, its classes, the transfer asked.
- the family once, plain: every scene's end hash against `logs/LU/family.log`. No family scene holds gas, so they should be equal, and then LU's whole comparison is LV's and need not be run again. If a hash differs, say which scene and why before going on.
- a3:5 in its five samples (it is in the family: the four shifted ones are separate jobs).

LV is the candidate from here on if the pockets hold; otherwise LU is, with the pockets as they are, and say so.

### 2. The wide pool (the main item)

What is known, all from the controller's runs (one run an arm; the pour stops at tick 184; 10 ticks are a second):

| | the tree | FX |
| --- | --- | --- |
| at rest, ticks after the stop | 79 | 126 |
| drawn-still | 31 | 123 |
| motion 0 | 35 | 66 |
| particles moving at the stop, +12, +20, +32, +48 | 3 312, 2 827, 495, 12, 0 | 6 308, 8 191, 6 391, 3 636, 283 |
| drawn changes in ticks 185 to 214, 215 to 244, 245 to 309 | 368, 3, 0 | 741, 144, 13 |
| the end state | flat | a strip of 14 thin top cells at the right wall |
| live particles at the end | 19 538 | 16 245 |

**`lone` does not cure it.** The controller is running the same scene under FX with `lone` (which in one liquid is LU: fill:9/16 ends on LU's hash under it) and under FX with `lone,ride`. Both runs are past tick 319 and not yet ended (read from the running logs at 03:12; the finished logs and the verdicts will be in `logs/controller/vessel/`, the table in `logs/controller/README.md`):

| | the tree | FX | FX with `lone` | FX with `lone,ride` |
| --- | --- | --- | --- | --- |
| motion 0, ticks after the stop | 35 | 66 | 60 | 58 |
| particles moving at the stop, +12, +20, +32, +48 | 3 312, 2 827, 495, 12, 0 | 6 308, 8 191, 6 391, 3 636, 283 | 10 588, 7 570, 4 854, 1 694, 331 | 6 116, 5 859, 4 286, 2 166, 488 |
| ticks holding a drawn change, 215 to 244, 245 to 274, 275 on | 1, 0, 0 | 22, 7, 5 | 23, 12, 15 (to tick 315) | 25, 14, 7 (to tick 313) |
| the last drawn change, tick | 215 | 307 | 302 so far | 310 so far |

At tick 319 no particle moves under either, and the spread and the live count still change from tick to tick (shares still pass): with `lone` the still pool goes on trading amounts that now and then cross the drawn threshold.

Part 3 read from the logs (6.7), without tracing: the difference is there before the stop (32 to 37 % of FX's particles moving in the last 36 ticks of the pour for 17 to 27 %; the centre of mass 0.108 cells over its rest for 0.044), FX's moving count rises for 12 ticks after the stop and a sideways wave carries it; the smaller one-liquid scenes do not show it; b:dam:Water shows it weakly.

**2a. Make it cheap to look at.** A full vessel run on the twin takes over two hours, so no experiment can be the whole scene. Find the cheapest run that shows the difference at a size you can measure, and say what it is. Ways, yours to weigh:

- the vessel cut early (the first ticks hold few particles and run fast; the difference is there during the pour): a cut is harness only;
- a narrower bowl with the same stream, or the dam;
- **one stage on one state**: take the tree's state at a tick of the vessel's pour (the cost probe runs the flat stage on the tree's states: `../spike-5/tools/cost_arm.sh` and its runner) and run one substep's settle stage of each law on that same state. Compare what each moves: the amount passed across horizontal faces, the count of particles that cross (a crossing sets the particle's velocity on the pair's axis to zero, so crossings take motion out), the count of loud pairs and what they are allowed, the amount left undelivered against the optimum. This compares the laws on equal ground and costs seconds;
- the device: spike 6 ran scenes on the device in 10 to 19 s for the twin's 124 to 266 (`../spike-6/report.md`, its `tools/`). If its runner can run width:vessel under R0 and under FX with the course lines and without new shader code, the vessel's scatter (plain and inputs 1 to 4 ticks later, each law) is minutes of work and answers whether one run an arm misleads. See the rules for a windowed run below. Bounded: if it needs more than half an hour to set up, leave it and say what it would take.

**2b. The mechanism of the longer motion.** Name the act by which the tree's stage takes the heap and the wave down faster than the flat stage does. Candidates, none tested: the tree's pass loop moves more across a face in a phase where the flat law's one plan leaves a remainder or a paced share; the tree's passes cross more particles and so take more motion out; the flat law's particles are fewer and larger; a loud pair of one liquid is left to the substep's motion (relief only) under both laws but is loud more often under the flat one. Test, do not argue: one figure for each candidate from 2a's runs.

Then say which it is in the owner's terms. It matters which: if the tree's stage is damping a wave that the substep's own motion would carry, the flat law's longer slosh is the motion the solver's other stages make, and the question for the owner is taste; if the flat stage feeds the wave or holds the heap up, it is a defect.

**2c. The flicker and the strip.** After the bulk is still, FX changes 13 drawn cells between 6 and 12 s after the stop and ends with the strip. Part 3 read the strip as a slope of steps under twice the dead band (about 1 900 q a column: a rest of both laws) that under FX stands against a wall on an otherwise empty row and crosses the drawn threshold, with a step of 45 356 q at its foot. Verify that from particles on a cheap scene that ends the same way (a slope against a wall), and say what the late drawn changes are.

**2d. A change, if the mechanism gives one.** Behind a switch, off by default, in the form below, as a statement about particles, pairs and amounts (not about wide pools, walls or a named liquid). Judge it by the blocking points on 2a's cheap scene and on the one-liquid scenes of the ring (the family's twelve, both one-liquid pours in two samples, g:fill, the fills, the two dams with the boundary). If you have one, start the full vessel under the final arm as soon as the change is fixed (one process, `CAP=16200`, into its own arm folder) so that it has the most of your time; if it has not ended at your hand-back, leave it running, give its pid, its log and its command in the hand-back, and the controller takes it over.

If no change that keeps the form ends it, say what the choices are and what each costs.

### 3. The sets not yet run, under the candidate

Under the candidate of items 1 and 2 (LV, or LV with 2d's change), by part 3's tools:

- the sets outside, heap, flips, sink, game, odd and deep; the sandbox scenes w:second:Mercury, g:wash, g:laid and whatever else `logs/FX/arm.txt` lists that `logs/LU/arm.txt` does not; the second sample (`SPK_SHIFT=1`) for those with inputs, where the tree and FX have one in `logs/` (run the tree's or FX's second sample only where a later or worse verdict turns on it);
- the gates over both samples (K3 complete); the order set plain, reversed and shuffled if the arm changed since LU;
- part 1's course measure (D) and sense checks (E) for the candidate against the tree (`tools/verdict.py`), over everything the candidate has run.

If 2d changed the arm in one liquid, the one-liquid scenes of the ring run again under it; say which runs of LU still stand by a hash check and which were run again.

### 4. The lone cell of oil (bounded: half an hour)

b:rise:Oil and the fixture r:oil (the oil lying as two particles a cell under water): under FX and LU all of it sleeps unsorted at tick 7; the tree sorts it from 112 and 56. `ride` cures it and meets the tree's open bound in one more pocket fixture. Say in particles why the two-particle shape does not rise (which step of the plan drops the exchange: the three rounds, the credit, the dead band), and whether there is a way other than `ride`. Do not build more than one switch here.

### 5. The package the owner decides on

The owner has not followed the spike and will read this section and nothing else. Write it for that reader, as section 1 of the report:

- **The candidate in one line**, and what it is made of: for each change one plain sentence of what it does and what it cost.
- **What a player would see differently from today's law.** Only drawn differences, worst first, each with: what it looks like in a line, its size in seconds or cells, in how many scenes of how many, and a picture or animation made by `tools/pictures.py` (side by side with the tree, into `pictures/part4/`; small scenes only, the vessel's exist). Better as well as worse.
- **What is different and not seen**: the prices, in one table (later sorts, states never asleep, amounts).
- **What can stop the solver**: the pockets, against the tree's own two.
- **What it costs to run**: the counted steps against FX, and spike 6's device figures for FX beside them, marked as FX's.
- **What is still not known**, in a line each.
- **The choices that are the owner's**, each with what it buys and costs in figures. Do not recommend; the controller does that.

### 6. As time allows

`uplight` in a sealed well (why a sorted well goes on passing a particle under it); the thrower in a FLUID cell with room (part 3's 1a, not found).

## The form a change must keep

- Per phase: the cell lists, then one plan thread a pair that writes order words for the particles of its own two cells only, then one apply thread a particle that reads and writes its own words only. No loop to convergence, no valuing of candidates against each other, every walk bounded by the data's own sizes. A change at the tick boundary must be something the existing boundary stage can do in its own form.
- A limit that could change a result is a law: state it as one sentence of the law, with its constant, not as a guard.

## Where and how you work

- Work only in the detached worktree `/private/tmp/claude-501/s/920716249564/scratchpad/spike5` (HEAD `079f573`; it holds the whole change recorded in this folder's `spike-3.diff`; its folder `spk_gates` is the gates tool's output). Make no commit anywhere, stage nothing, push nothing. The worktrees `scratchpad/chk7`, `scratchpad/chk8` and `scratchpad/chk9` are the controller's: do not touch them.
- You may change the twin's law files behind switches of `LiqSpike`, every new one off by default. With every switch of parts 2 to 4 off, FX gives part 1's end hashes and R0 is R0: check both before your first change and after your last (`logs/tables3/hashcheck.txt` names the scenes and the hashes). Do not change the shaders or the device files.
- **Prints.** Part 3 left two trace prints outside their switch; every rows and pockets run then wrote 0.5 to 2.9 GB, and a tool that read one whole aborted the engine. So: a print you add is under its switch before the first queued run after it; after the first run of each kind following any edit, read the log's size before the queue goes on (a log of this spike is under 5 MB a set; one over 50 MB is a defect to mend first); give no log above 200 MB to any tool that reads it whole (`tools/gates7.sh` now refuses one). A print in the tree's own stage is allowed for item 2 behind a debug variable, and R0's hashes are checked after it.
- Change no tracked file of the main repository `/Users/zholobov/src/gd-alchemy-proto` but the running log. Write this part's records, and nothing else, into this folder: `report-4.md`; `spike-4.diff` (the worktree's whole change against `079f573`, made as `tools/make_diff3.sh` makes it, nothing left staged); new log folders under `logs/`, one an arm, with names no earlier part used; `logs/tables4/`; `pictures/part4/`; new tools as new files in `tools/`; the running log continued in `logs/running-log.md` under a heading for part 4. Do not change the reports, the briefs, the diffs, the tables or any log folder of parts 1 to 3, or `logs/controller/`. The folders of spikes 5 and 6 are committed: change nothing in them (copy a tool here if you need to change it). Run Python with `-B` and leave no cache folder in `tools/`. If a write is refused, write the file in the worktree and say in your hand-back where it is.
- Never write under `tests/perf/liquids/settling/logs/` (the record) of either tree. Never touch `project.godot` or anything under `data/`.
- Dispatch no subagents. Do not read other agents' transcript files.

## Rules for every Godot run

- Every run is under a time limit (`timeout`) and has `< /dev/null`. A run under `-d` goes through `tests/godot_safe.sh` with `GODOT_SAFE_TIMEOUT` set and an outer `timeout` a minute longer. The project's rule: a Godot run must never abort the engine. A run the wrapper calls invalid or stopped is not a result. Never set `GODOT_SAFE` by hand. A new runner carries the entry guard's line directly under `_init` or `_process`, as the runners you read do.
- Headless, but for item 2a's device runs. A windowed run is allowed only there, one windowed process at a time, through `tests/godot_safe.sh` as spike 6 ran its own (`../spike-6/report.md` section 8), never timed, and it is called a driver's only after its log's driver line is read and quoted.
- At most **six** Godot processes of yours at once, parse checks included. Count them before every launch. The controller has two long runs of its own going beside you (the vessel, under `scratchpad/chk8`): they are not yours and are not counted as yours.
- No time is measured. The machine is loaded by other projects' Godot runs (under `gd-endless-drive` and `gd-wfc-fps`). They are not yours. Do not signal them and do not count them as yours.
- Count the Godot crash reports in `~/Library/Logs/DiagnosticReports/` before your first run and after your last and put both counts in the report. Two are there now, part 3's: `Godot-2026-12-25-024611.ips` and `gtimeout-2026-12-25-024610.ips`. A new one is the first line of your hand-back.
- A wait loop carries a bound and prints "gave up" when it reaches it. It never tests `pgrep -f` or `ps | grep` against a pattern its own command line holds. No wait loop is still running when you hand back.
- In zsh an unquoted variable is not split into words: write flags out, do not pass several through one variable. macOS `xargs -I` refuses a replaced line over 255 bytes.
- A job once queued and taken cannot be stopped under the rule below: queue a wave only when its arm is fixed, and keep the queue short enough to re-lay.

## Stopping processes (the owner's rule, word for word)

> Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop.
>
> - Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). On macOS an option after the pattern of `pkill`/`pgrep` is read as a second pattern: `pkill -f name -n` once ended every other terminal tab and browser tab here (2026-12-15).
> - Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit.
> - Put this rule in every subagent's brief. When a subagent says it stopped something, check what its command could match before calling it harmless.
> - The hook `~/.claude/hooks/signal-guard.py` enforces this for shell commands. When it refuses a command, do not rephrase the command to get it through: ask me.

For you this means: every run is under a time limit, so nothing should need stopping by hand. If the hook refuses a command, do not rephrase it and do not get the same thing done another way: stop that step and put it in the hand-back. The hook also refuses a shell command whose text merely holds those command names, and a command that runs a script made in the same command: write a script with the file tool and run it in a later command.

**When the hook times out** (its message says "timed out; blocking"): that blocks the command as a refusal does. You may send the identical command once more after a minute. Do not split it, rewrite it or do its work with another tool; if it times out a second time, record the command and the time in the running log and go on without it. Short commands time out less: keep a command to one action, and put anything longer in a script file written with the file tool.

## Time

About three hours. The order is the list's: 1, 2, 3, 4, 5, 6, with item 3's runs queued as soon as item 1 fixes the arm, so that they run while you trace item 2. If time runs short: item 5's package comes before anything else is finished, for whatever candidate you have, saying what it rests on; item 2 without a change (2a to 2c answered) is a full answer; items 4 and 6 are the first to drop.

## The report (`report-4.md`) and the hand-back

1. **The package the owner decides on** (item 5).
2. **`loudfall` and gas**: the switch, its sentence, the pockets, the hash check against LU.
3. **The wide pool**: the cheap scene; the mechanism with one figure a candidate; the flicker and the strip; the change, or the choices.
4. **The sets not run before**: against the tree and against FX by the two-sample rule; the gates on both samples; D and E.
5. **The lone cell of oil.**
6. **The candidate**: the law's sentences as changed since part 3, the bound, the cost counts, the device form in two lines a change.
7. **What was not done.**
8. **Every command that ran Godot**, and what was stopped, refused, timed out or left running; the crash report counts.

Hand back in this form: a first line `STATUS:` with one sentence; the candidate in one line; the drawn differences from the tree, worst first, a line each; items 1 to 4 in three lines each; what was not done, a line each; where the records are; stopped, refused, timed out, left running. Do not paste logs.
