# Spike 7, part 3 brief: the motion `loudx` feeds, `ride`'s assertion, and the cures judged again against the scatter

Written by the controller on 2026-12-25. A spike: throwaway code in a scratch worktree, records kept. Nothing here goes into the tree. This part is law work: tracing first, then judging.

## Why this part exists

The owner is adopting the flat settle law with `loudx` (the arm **FX**, `LIQ_SPIKE=flat,change,both,paceup,paydue,loudx`) for its speed on the device, and asked first, in these words:

> let's spike and confirm we are not making any behavior worse or unrealistic while we drastically improve perf

Part 1 built the comparison (the tree's law, **R0**, against FX, on what the renderer draws). Part 2 traced two defects and built a cure for each behind switches (`lone,ride` for the lone amount; `loudway` for the sealed well), and folded neither in, because the judging rule the controller had fixed ("no scene later by more than 10 ticks, in one run an arm") is failed by a law against itself with its inputs a tick later. Part 2 also found two things it had no time to trace:

- **under `loudx` a pool of two liquids can go on moving by its own exchanges** (a3:5: sorted from tick 52, and from 128 with the inputs a tick later; the tree 43 and 34; the flat law without `loudx` 42 and 35);
- **`ride` meets a failed assertion** of the gradient stage in one gas-pocket fixture of 40.

So "nothing worse" is not confirmed, and the owner cannot be given a choice between FX, FX with cure 1 and FX with both while a trace could change it. This part closes those two, judges again by a rule that knows the scatter, and ends with one candidate and the list of what is still worse than the tree. A plain "this is the mechanism; no change that keeps the form ends it; this is what each way of leaving it costs" is a full answer for any item.

## Read first

- `report-2.md` in this folder, whole (the arms, the two cures in sentences, section 3.1's cycle in the well, section 3.4's a3:5, section 7's list of what was not traced), and `logs/tables2/` (`a3_5.txt`, `stranded.txt`, `fixtures_boundary.md`, the verdicts).
- `report.md` (part 1: the harness and its exact rules) and `brief.md` (what "worse" and "unrealistic" mean; it binds this part too).
- `../spike-5/report.md` section 2 (the flat law in words, the bound on a plan thread) and `../spike-5/report-2.md` sections 4.5 and 8 (`loudx`: what the quiet gate cost and what lifting it bought: gate K8, two liquids sorted within 30 ticks of the stop).
- In the worktree: `src/liquids/twin/settle_flat.gd` (`LiqSettleFlat`: `run`, `run_phase`, `_plan`, `_deliver`, `_apply`, and part 2's switches), `src/liquids/liq_spike.gd`, `src/liquids/twin/stage_merge_split.gd` (the size rule at the tick boundary, with `lone`), `src/liquids/twin/liquid_twin_solver.gd`, and the twin's gradient stage (the `_loss` that asserts).
- The settling design's goals and anti-goals, `docs/superpowers/specs/2026-11-23-liquid-settling-design.md` (G1 is relaxed by the owner: a right state with "leftover motion too small to see"; the anti-goals stand: no rest by tolerating a wrong state, no rule for a situation, no relocation farther than the neighbouring cell).

## The work, in order

### 1. The motion `loudx` feeds

Part 2 read it from the stage's counts (section 3.4): with the quiet gate lifted, exchanges are made in moving pairs at about 78 shares and 23 crossings with change a tick, and the pairs of two classes do not go quiet (315 to 416 loud a tick from tick 20 to tick 100) until, on some tick, they do. In the sealed well it traced the cycle substep by substep (section 3.1): an exchanged particle is set down at rest in mid-cell and falls; when it crosses the face the pair is loud and overfull and the relief lifts the denser liquid back; the exchange is then made again while the other is still moving.

**1a. Trace it in the open pool.** On a3:5 with its inputs a tick later (FX, ticks 60 to 128 are the long motion), follow particles, not counts: take one water particle and one mercury particle of a pair that exchanges, substep by substep, from one exchange to their next, and name the act that gives the motion back: the setting down (where in the new cell, with what velocity), the relief of the loud overfull pair that follows, the crossing with change, or something part 2 did not name. Say whether it is the well's cycle or another. Say why `loudpart` (no moving particle takes part in a loud pair's exchange) still ran 125 ticks, and what ends the motion on the tick it ends.

**1b. Say how wide it is.** Only a3:5 was looked at. Over the scenes of two liquids (the family's a3:0 to a3:5, a5, a6 and its other two-liquid scenes, pour2:mw, pour2:wm, w:pour2:Oil:Water, w:three, w:second:Mercury), with two samples an arm (plain, and `SPK_SHIFT=1`), under R0, the flat law without `loudx` (F9) and FX: the tick from which the scene is sorted, the ticks with a denser liquid drawn over a lighter, and the stage's count of loud pairs of two classes after the stop. List every scene in which FX's pair of samples lies beyond both R0's and F9's. R0, R0s, FX and FXs exist for the family and the pours in `logs/`; run only what is missing.

**1c. The narrowest change that ends it**, behind a switch, off by default. It has to keep what `loudx` bought (K8: pour2:mw and pour2:wm sorted within 30 ticks of the stop; the family's times) and the form below. Directions that exist, yours to weigh against what 1a shows, not a list to work through: how an exchange sets a particle down (the place in its new cell, its velocity); which class a loud overfull pair's relief lifts (part 2's `relieflight` did not end the well's cycle); part 2's `loudway` (it ends the well's cycle; on a3:5 it ran 57 and 45, two runs, not a result); a particle just exchanged taking no part again while it moves. It is a statement about particles, pairs and amounts: not about thin layers, wells or a named liquid. Then run the five wells with the tick boundary under it (`fixtures_boundary.md`: under FX they sort at 16 to 37 ticks for the tree's 5, c:small sorts and never rests): if the open pool's motion and the well's cycle are one thing, one change should end both, and `loudway` is then not needed.

If no change that keeps the form ends it, say what the choices are and what each costs in figures: `loudx` as it is (the motion, how wide by 1b), no `loudx` (K8 fails; spike 5 part 2 has the figures), or `loudx` narrowed.

### 2. `ride`'s assertion (bounded: about half an hour)

pockets:rest:6:2:3 at tick 2, `LiquidMath.div_oriented_i64` from the gradient stage's `_loss`: the quotient does not fit a signed word. `ride` alone meets it; `lone` alone, `loudway` alone and FX do not. Trace it to the state: which amounts in which cell make the quotient too large, which delivery of `ride` made that state, and whether the state breaks an invariant the law holds elsewhere (a cell's amount, a particle's size, an amount where gas is) or the gradient stage assumes something the law never promised.

A record to read beside it: under the tree's own law 2 of 40 gas-pocket fixtures stop the twin (Task 15's risk probes, `tests/perf/liquids/settling/REPORT.md`, "The risk probes (2026-12-22)", and `tests/perf/liquids/settling/logs/risks/`). Say whether `ride`'s is the same stop. Run the pockets set once under R0 (`tools/compare_arm.sh R0p - pockets`), so that the pockets rows have the tree to compare with; part 2 had none.

The result is one of: `ride` corrected (and the two-particle shape of the lone oil, the fixture `r:oil`, still cured with the boundary); `ride` dropped, with what `lone` alone leaves; another way for the two-particle shape.

### 3. Judge again, by a rule that knows the scatter

Fixed now, before any run of this part. It replaces the five points of `brief-2.md` where they differ.

**Samples.** A scene whose inputs arrive over time (the probe's sets, the sandbox scenes `w:*`, the 96x72 scenes `g:*`) has two samples an arm: plain, and with every input a tick later (`SPK_SHIFT=1`). A laid state (the bare scenes `b:*`, the fixtures) has one. The fixtures and the bare scenes are judged with the tick boundary run (`SPK_BOUNDARY=1`), as the game runs; without it only where a figure of part 1 or 2 is being compared.

**A time** (sorted, drawn sorted, drawn-still, at rest; ticks from the arm's own stop). With two samples an arm: the candidate is *later* than the reference on a scene when its sooner sample is more than 10 ticks after the reference's later sample, *sooner* when its later sample is more than 10 ticks before the reference's sooner one, otherwise the same. With one sample: later or sooner by more than 10 ticks, as in part 1.

**An end-state check or a flicker check** (A and B of `brief.md`). With two samples an arm: *worse* on a scene when `verdict.py`'s own rule calls the candidate worse in all four pairings of the samples; *better* likewise; otherwise the same. With one sample: as in part 1.

**Totals of a set**, given for each sample beside the other and never averaged: stranded drawn cells and the scenes that hold them, cells that hold liquid and are not drawn (count and q), live particles at the end, ticks with a denser liquid drawn over a lighter.

**A gate** passes for an arm when it passes on both samples; give both.

**A change is folded into the candidate when**, against the candidate without it:

1. it cures its defect by the measure that showed it, in both samples where there are two;
2. no scene of the ring is later or worse by the rules above, and none is later or worse against R0 that was not;
3. every gate the candidate passed still passes, no log of the ring holds a script error or a failed assertion, and the order set gives one solver hash plain, reversed and shuffled;
4. the books hold on every tick;
5. it keeps the form, and a substep's counted steps on poured at tick 57 stay within a quarter over FX's 6 209 (the heaviest thread beside it).

A change that fails a point is not bent until it passes: report it with its figures. If this rule too cannot tell a price from the scatter somewhere, say where, with the figures, and leave the rule as it is.

**The ring**: the family, pours, pours2 and the order set (two samples), the 53 fixtures with the boundary, the two oil rises and b:sinkrow:Mercury with the boundary, w:three, w:pour2:Oil:Water, w:second:Mercury, and pockets (for the script errors and against R0p).

**What is judged, in this order**: item 1c's change on FX; cure 1 on that (`lone`, with `ride` as item 2 left it); `loudway` on top only if the wells with the boundary are still later than the tree by the rule. Each is in or out by the five points.

Write the tool that applies the rule to the logs (the four pairings, the two-sample times) as a new file in `tools/`, and check it on a pair you can read by hand: FX against FXs must come out with nothing later and nothing worse.

### 4. The candidate, run through everything

Name what you end with **F13** (it may be FX itself). For it:

- the law as changed: the sentences added to or changed in section 2 of `../spike-5/report.md`, as `report-2.md` section 5 words the cures; the bound on a plan thread; the cost counts (`../spike-5/tools/cost_arm.sh`: poured at tick 57, fill at tick 52, the crowd); two lines a change on how the device form takes it. No GLSL is written.
- the whole comparison: every job of `logs/FX/arm.txt` but width:vessel (the controller is running it apart), with the second sample for the family, pours, pours2, the order set and the sandbox scenes; the bare scenes with the boundary under R0, FX and F13 as time allows, in this order: the two oil rises (R0b and FXb exist), b:sinkrow:Mercury, b:dam:Oil, b:dam:Water, b:column, then the rest;
- **the list the owner will read**: everything in which F13 is still later or worse than R0 by the rule above, by name and size, each marked drawn or not drawn, with what a player would see in a line, and whether you see a cure outside this part's time. Beside it, in one short table, what F13 does better than R0.

### 5. As time allows, in this order

c:small under FX with the boundary (it sorts at 37 and never rests: what moves); the drop that lingers in the air in g:fill (row 46 for the tree's 61 at tick 41; never looked at); the cells part 2's harness counts as beads under FC at a ledge (gen:2:6:8:4, gen:2:6:11:4, gen:2:11:11:2, odd:three).

## The form a change must keep

- Per phase: the cell lists, then one plan thread a pair that writes order words for the particles of its own two cells only, then one apply thread a particle that reads and writes its own words only. No loop to convergence, no valuing of candidates against each other, every walk bounded by the data's own sizes. A change at the tick boundary must be something the existing boundary stage can do in its own form.
- A limit that could change a result is a law: state it as one sentence of the law, with its constant, not as a guard.

## Where and how you work

- Work only in the detached worktree `/private/tmp/claude-501/s/920716249564/scratchpad/spike5` (HEAD `079f573`; it holds the whole change recorded in this folder's `spike-2.diff`; its folder `spk_gates` is the gates tool's output). Make no commit anywhere, stage nothing, push nothing. Two worktrees beside it, `scratchpad/chk7` and `scratchpad/chk8`, are the controller's: do not touch them.
- You may change the twin's law files behind switches of `LiqSpike`, every new one off by default. With every switch of parts 2 and 3 off, FX gives part 1's end hashes and R0 is R0: check both before your first change and after your last (`logs/tables2/hashcheck.txt` names the scenes and the hashes). Do not change the shaders or the device files.
- Change no tracked file of the main repository `/Users/zholobov/src/gd-alchemy-proto` but the running log. Write this part's records, and nothing else, into this folder: `report-3.md`; `spike-3.diff` (the worktree's whole change against `079f573`, made as `tools/make_diff2.sh` makes it, nothing left staged); new log folders under `logs/`, one an arm, with names no earlier part used; `logs/tables3/`; new tools as new files in `tools/`; the running log continued in `logs/running-log.md` under a heading for part 3. Do not change `report.md`, `report-2.md`, the briefs, `spike.diff`, `spike-2.diff`, `logs/tables/`, `logs/tables2/`, `logs/controller/` or any log folder of parts 1 and 2. The folders of spikes 5 and 6 are committed: change nothing in them (copy a tool here if you need to change it). Leave no Python cache folder behind in `tools/`. If a write is refused, write the file in the worktree and say in your hand-back where it is.
- Never write under `tests/perf/liquids/settling/logs/` (the record) of either tree. Never touch `project.godot` or anything under `data/`.
- Dispatch no subagents. Do not read other agents' transcript files.

## Rules for every Godot run

- Headless only; no windowed run in this part. Every run is under a time limit (`timeout`) and has `< /dev/null`. A run under `-d` goes through `tests/godot_safe.sh` with `GODOT_SAFE_TIMEOUT` set and an outer `timeout` a minute longer. The project's rule: a script error under `-d` with no terminal aborts the engine, and a Godot run must never abort the engine. A run the wrapper calls invalid or stopped is not a result. Never set `GODOT_SAFE` by hand. A new runner carries the entry guard's line directly under `_init` or `_process`, as the runners you read do.
- At most **six** Godot processes of yours at once (the controller has two long runs of its own going beside you, under `scratchpad/chk7`). Count them before every launch, parse checks included; parts 1 and 2 both slipped over their limit.
- No time is measured. The machine is loaded by other projects' Godot runs (under `gd-endless-drive` and `gd-wfc-fps`). They are not yours. Do not signal them and do not count them as yours.
- Count the Godot crash reports in `~/Library/Logs/DiagnosticReports/` before your first run and after your last (0 now) and put both counts in the report.
- A wait loop carries a bound and prints "gave up" when it reaches it. It never tests `pgrep -f` or `ps | grep` against a pattern its own command line holds. No wait loop is still running when you hand back.
- In zsh an unquoted variable is not split into words: write flags out, do not pass several through one variable. macOS `xargs -I` refuses a replaced line over 255 bytes (part 2 lost two starts to it).

## Stopping processes (the owner's rule, word for word)

> Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop.
>
> - Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). On macOS an option after the pattern of `pkill`/`pgrep` is read as a second pattern: `pkill -f name -n` once ended every other terminal tab and browser tab here (2026-12-15).
> - Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit.
> - Put this rule in every subagent's brief. When a subagent says it stopped something, check what its command could match before calling it harmless.
> - The hook `~/.claude/hooks/signal-guard.py` enforces this for shell commands. When it refuses a command, do not rephrase the command to get it through: ask me.

For you this means: every run is under a time limit, so nothing should need stopping by hand. If the hook refuses a command, do not rephrase it and do not get the same thing done another way: stop that step and put it in the hand-back. The hook also refuses a shell command whose text merely holds those command names, and a command that runs a script made in the same command: write a script with the file tool and run it in a later command.

## Time

About three hours. The order is the list's: 1a, 1b, 2 (bounded), 1c, 3, 4, 5. If time runs short, keep item 4's list for whatever candidate you have, with the two-sample family and pours, and drop the rest of the whole comparison and item 5. Do not hand back with a trace half read: 1a's answer, even "not found, this is how far the trace went", comes before any new idea is built.

## The report (`report-3.md`) and the hand-back

1. **The answer**: F13 in one line; then the list the owner will read, and the short table of what F13 does better.
2. **The motion `loudx` feeds**: the act as traced (1a); how wide (1b); the change, or the choices and their costs (1c); the wells under it.
3. **`ride`'s assertion**: the state, the cause, what became of `ride`.
4. **The judging**: the rule's tool and its check; each change against the five points, in or out.
5. **F13**: the law as changed, the bound, the cost counts, the device form in two lines a change.
6. **F13's comparison**: against R0 and against FX, by the two-sample rule; the gates on both samples; G4; the fixtures and the bare scenes with the boundary; pockets against R0p.
7. **What was not done.**
8. **Every command that ran Godot**, and what was stopped, refused or left running; the crash report counts.

Hand back in this form: a first line `STATUS:` with one sentence; F13 in one line; the list the owner will read; sections 2, 3 and 4 in three lines each; what was not done, in a line each; where the records are; stopped, refused, left running. Do not paste logs.
