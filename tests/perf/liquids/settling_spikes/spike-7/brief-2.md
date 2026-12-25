# Spike 7, part 2 brief: cures for what part 1 found worse, each judged by part 1's comparison

Written by the controller on 2026-12-24. A spike: throwaway code in a scratch worktree, records kept. Nothing here goes into the tree. This part is law work.

## Why this part exists

The owner is adopting the flat settle law with `loudx` (the arm **FX**, `LIQ_SPIKE=flat,change,both,paceup,paydue,loudx`) for its speed on the device, and asked first, in these words:

> let's spike and confirm we are not making any behavior worse or unrealistic while we drastically improve perf

Part 1 built the comparison (the tree's law, **R0**, against FX, judged on what the renderer draws) and ran it over 126 scenes and 45 fixtures. FX is the same or better almost everywhere, and worse in a short list. This part goes after that list: find each defect's mechanism in the law, cure it if a cure exists that keeps the law's form, and judge every cure with part 1's harness. A plain "no cure that keeps the form; this is the mechanism; this is what it costs to leave" is a full answer for any item.

## Read first

- `report.md` in this folder (part 1: the answer, the harness and its exact rules, every "worse" by name and size) and `brief.md` (what "worse" means; it binds this part too).
- `../spike-5/report.md` section 2 (the flat law in words: the plan of one pair, the bound on a plan thread) and `../spike-5/report-2.md` sections 3 (the bead, the sealed wells), 4.5 and 8 (`loudx`, `relief1`), 6 (the particle deficit and the share's giver).
- In the worktree: `src/liquids/twin/settle_flat.gd` (`LiqSettleFlat`: `run`, `run_phase`, `_plan`, `_deliver`, `_apply`), `src/liquids/liq_spike.gd` (the switches), `src/liquids/twin/stage_merge_split.gd` (the size rule at the tick boundary), `src/liquids/twin/liquid_twin_solver.gd`.
- `../spike-6/report.md` section 2 (the device form: one invocation a pair plans, one invocation a particle applies, six order words a particle): a cure has to fit it.
- The settling design's goals and anti-goals, `docs/superpowers/specs/2026-11-23-liquid-settling-design.md` (G1 is relaxed by the owner: a right state with "leftover motion too small to see"; the anti-goals stand: no rest by tolerating a wrong state, no rule for a situation, no relocation farther than the neighbouring cell).

## The defects, in order of priority

### 1. A lone amount of a liquid that cannot be passed on

Part 1's findings that may share one mechanism. Do not take the shared mechanism as given: trace each from the plan's conditions on the state that shows it, and say whether it is the bead of spike 5 (a particle alone of its key in its pair and larger than S13's optimum has no prefix crossing, no receiver for a share and no partner for a change) or something else.

- **Stranded film on ledges** (visible): at rest FX leaves 16 drawn cells detached from the pool over 8 family scenes (fill:8/16, 9/16, 10/16, 14/16, 16/16, gen:2:6:8:4, gen:2:11:11:4, gen:2:11:13:4), each about 68 000 to 100 000 q on a cauldron step beside a lower or empty cell; R0 leaves 7 over 5 scenes (so the tree has a milder form of it). Picture: `pictures/sheet_fill_9_16.png`.
- **A lone cell of oil inside water never rises** (a wrong state; not drawn, because the oil is nowhere dominant): b:rise:Oil and b:rise:Oil@17. Under FX, F9 and F12 the oil spreads into a film of a fifth of a cell along its row and the solver sleeps at tick 7; R0 rises it (there from 111 and 56). A whole row of oil rises under FX as under R0. The cell world's chemistry reads what a cell holds, not what is drawn, so this counts as wrong.
- **The bead fixtures** of spike 5 (h:bead, h:bead_w3, h:bead_ledge, h:keys_pair): unchanged under FX.
- **w:three keeps 23 384 q unsorted** (not drawn), possibly the same.

What a cure has to be: general (a rule about amounts and particles, not about ledges, oil or wells), inside the form (below), and without the cost spike 5 measured for `over` and `over1` under F9 (two-liquid scenes sorting 21 to 131 ticks later). Those costs were measured under the quiet gate; measure them again under FX before ruling the switches out. Other directions exist and are yours to weigh, for example the size rule at the tick boundary keeping a liquid's amount in a cell from standing as one particle too large to pass on, or the plan letting a lone particle cross whole under a condition that reads only the pair. Name the ones you considered and why each was kept or dropped.

### 2. `loudx` in a sealed well one cell wide

Five of spike 5's fixtures that R0 and F9 bring to rest in 5 to 16 ticks do not rest under FX within 300 ticks: c:prefix (sorted only from tick 84), c:small (from 229), d:ceil and d:one (two liquids still trading places at the end: d:one shows 89 moves and 90 crossings with change over the 300 ticks), d:one_two (ends unsorted by a whole cell). Drawn, this is a pocket whose cells swap colour for ever: the churn the relaxed G1 does not allow. `loudx` is the cause (F9 rests all five).

Find the cycle: after the exchange that sorts the well, which step of which pair moves the denser liquid up again, and why the pair stays loud. Then the narrowest change that ends it and keeps what `loudx` bought: K8 (two liquids sorted within 30 ticks of the stop), the family's times, pour2:wm at rest +26. If the cycle shows a defect in how a loud pair's relief and its exchange work against each other, cure that and not the well.

The fixture tool has no drawn measure: give your copy of it one (part 1's `spk_course.gd` lines), so that "swaps colour" is counted and not read from the cells.

### 3. The share's giver (the particle deficit)

FX keeps 11 to 23 % fewer particles than the tree: its share takes as giver the first particle of the class that does not cross, the tree's takes the largest, and small givers are mended away at the tick boundary (spike 5 part 2, section 6). Build the largest-giver choice behind a switch if it fits the form's bound (it is one more walk of the cell's list a class; say what it does to the bound), and measure: mends and live particles on pour:Water and pour2:mw, and whether anything in the comparison moves. If cure 1 touches the size rule, do this after it: the two may interact.

### 4. The smaller items: measure again after the cures, explain only what is still there and cheap

pour2:mw drawn-still 11 ticks later (+52 for +41); the oil dam drawn-still 20 ticks later (+130 for +110); a drop lingering in the air in g:fill around tick 41; b:sinkrow:Mercury sorted +142 for +95 (not drawn); w:pour2:Oil:Water sorted +42 for +29 (not drawn); the pit of pour:Water 537 q over a cell (K5; `relief1` cures it and part 1 found it buys nothing drawn and costs three late drawn sorts, so `relief1` is out of the candidate unless you find a reason).

## The form a cure must keep

- Per phase: the cell lists, then one plan thread a pair that writes order words for the particles of its own two cells only, then one apply thread a particle that reads and writes its own words only. No loop to convergence, no valuing of candidates against each other, every walk bounded by the data's own sizes. A cure at the tick boundary must be something the existing boundary stage can do in its own form.
- No GLSL is written in this part. For each cure say in two lines how the device form takes it (which words, which walk) and what it adds to the plan thread's bound.
- The cost is counted, not timed: `../spike-5/tools/cost_arm.sh` on poured at tick 57, fill at tick 52 and the crowd. FX's counts are 6 209 steps a substep and 205 in the heaviest thread on poured at tick 57 (the tree: 442 142). A cure that raises a substep's steps on that state by more than a quarter is reported with its figures and not folded in.

## How a cure is judged (fixed before any run)

Every cure is a switch of `LiqSpike`, off by default. With every new switch off, FX gives part 1's end hashes (check it on pour:Water, pour2:mw, fill:9/16, a5 and gen:2:11:13:4 before and after your changes).

A cure is folded into the candidate only if, against FX and by the harness's own rules:

1. it cures its defect by the measure that showed it (the stranded cells counted by `verdict.py`, the oil's arrival by `escenes.py`, the fixtures' rest and drawn changes);
2. no scene of the ring below becomes worse in A (a drawn check), in B (flicker) or in C (later by more than 10 ticks), and none becomes worse against R0 that was not;
3. every gate FX passes still passes (`tools/gates7.sh`), and the order set gives one hash plain, reversed and shuffled;
4. the books hold on every tick;
5. it keeps the form and the cost line above.

The ring for judging one cure: pours, pours2, the family, order, the bare scenes (`b:*`), w:three, w:pour2:Oil:Water, w:second:Mercury, and the 45 fixtures. R0's, R0s's and FX's logs of part 1 are in `logs/`: do not run those arms again.

A cure that fails a point is not bent until it passes: report it with its figures, and try the next idea or stop.

## The end: one candidate, run through everything

Name the arm you end with **F13** (it may be FX itself if nothing holds). For it:

- the law as changed: the sentences added to or changed in section 2 of `../spike-5/report.md` (with `loudx` as `report-2.md` section 8.2 words it), nothing repeated; the bound; the cost counts;
- the whole comparison: every job part 1 ran under FX (its `logs/FX/arm.txt` lists them; leave out width:vessel, which the controller is running apart), then `tools/verdict.py logs/R0 logs/F13 --yard logs/R0s`, `tools/verdict.py logs/FX logs/F13`, the fixtures table, the E scenes, the gates, G4;
- **the list the owner will read**: everything in which F13 is still worse than R0, by name and size, each marked drawn or not drawn, and for each whether you see a cure outside this part's time.

## Where and how you work

- Work only in the detached worktree `/private/tmp/claude-501/s/920716249564/scratchpad/spike5` (HEAD `079f573`; it holds spikes 5 and 6's change and part 1's harness, recorded in this folder's `spike.diff`). Make no commit anywhere, stage nothing, push nothing. Another worktree beside it, `scratchpad/chk7`, is the controller's: do not touch it.
- You may change the twin's law files (`settle_flat.gd`, `liq_spike.gd`, the twin's stages) behind switches. Do not change the shaders, the device files or the tree's own settle stage's results (R0 must stay R0: check its hash on pour2:mw after your changes).
- Change no tracked file of the main repository `/Users/zholobov/src/gd-alchemy-proto`. Write this part's records, and nothing else, into this folder: `report-2.md`, `spike-2.diff` (the worktree's whole change against `079f573`, made as `tools/make_diff.sh` makes it and leaving nothing staged), new log directories under `logs/` (one an arm, new names; part 1's stay as they are), tools into `tools/`, the running log continued in `logs/running-log.md` under a heading for part 2. Do not change `report.md`, `brief.md`, `spike.diff` or part 1's tables. The folders of spikes 5 and 6 are committed: change nothing in them (copy a tool here if you need to change it). If a write is refused, write the file in the worktree and say in your hand-back where it is.
- Never write under `tests/perf/liquids/settling/logs/` (the record) of either tree. Never touch `project.godot` or anything under `data/`.
- Dispatch no subagents. Do not read other agents' transcript files.

## Rules for every Godot run

- Headless only; no windowed run in this part. Every run is under a time limit (`timeout`) and has `< /dev/null`. A run under `-d` goes through `tests/godot_safe.sh` with `GODOT_SAFE_TIMEOUT` set and an outer `timeout` a minute longer. The project's rule: a script error under `-d` with no terminal aborts the engine, and a Godot run must never abort the engine. A run the wrapper calls invalid or stopped is not a result. Never set `GODOT_SAFE` by hand. A new runner carries the entry guard's line directly under `_init` or `_process`, as the runners you read do.
- At most **six** Godot processes of yours at once (the controller has two long runs of its own going beside you). Count them before every launch; part 1 slipped to nine by misreading a list.
- No time is measured. The machine is loaded by another project's Godot runs (under `gd-endless-drive`, at low priority). They are not yours. Do not signal them and do not count them as yours.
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

About two and a half hours. The order is the list's: defect 1, then 2, then F13's whole comparison, then 3, then 4. If time runs short, keep the whole comparison of whatever candidate you have and drop 3 and 4.

## The report (`report-2.md`) and the hand-back

1. **The answer**: F13 in one line; then the list the owner will read (what is still worse than R0, by name and size, drawn or not).
2. **Defect 1**: the mechanism of each finding as traced; the cures considered; what was built; the figures against the judging points.
3. **Defect 2**: the cycle as traced; the cure; the figures.
4. **Defect 3** and **4**, where done.
5. **F13**: the law as changed, the bound, the cost counts, how the device form takes each change.
6. **F13's comparison**: the section 1 table of part 1 made again for R0 against F13 and for FX against F13; the gates; G4; the fixtures; the E scenes.
7. **What was not done.**
8. **Every command that ran Godot**, and what was stopped, refused or left running; the crash report counts.

Hand back in this form: a first line `STATUS:` with one sentence; F13 in one line; the list the owner will read; sections 2 and 3 in three lines each; what was not done, in a line each; where the records are; stopped, refused, left running. Do not paste logs.
