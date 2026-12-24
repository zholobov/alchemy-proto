# Spike 5, part 2: the open questions of arm F9

2026-12-24. From the controller to the agent that ran part 1 (the same worktree, the same tools, the same rules).

## Why

Part 1 found a law (arm F9, `LIQ_SPIKE=flat,change,both,paceup,paydue`). Its report is committed at `c169cc2` and stands as written. Before the owner is asked to choose anything, the things the report leaves open are to be made facts. The owner's standing rule: "first verify with exact tests and only then present me with choice based on exact facts".

This part is not a hunt for a new law. It answers five questions about F9 and tries only the narrow remedies named below. A plain "no, and this is the mechanism" is a full answer to any of them.

## The questions, in order of priority

### 1. Are F9's rests fixed points of the tree's descent? (cheap; do it first)

The settling design proves the right state for a fixed point of the tree's stage (strict descent of S6 over its candidates). F9 never values a candidate, so its rest may be a state the tree's stage would still improve. The pit of pour:Water is one known case (537 q).

For every scene that came to rest under F9 in part 1 (family, outside, pours, pours2, heap, rows, flips, odd, and the game scenes that rest):

- Take F9's state at rest. Run the tree's settle stage once on a copy of it (`LiqSettle.run`, as `SettlingMeasure.settle_alone` does) with a tally. Report what it takes, by kind of candidate, and in which cells.
- Carry the state on under the laws in the tree (`SPK_THEN` with `LIQ_SPIKE` unset, as part 1 did for gen:1:6:8:2) for 60 ticks. Report whether the solver wakes, whether anything drawn changes (the R327 measures), the greatest fill change of one cell, and whether it comes to rest again and after how many ticks.

The table wanted: scene; candidates the tree takes at F9's rest (0 means a fixed point of both); the largest amount moved by one of them; drawn changes in the 60 ticks; at rest again at. Then one sentence: in how many of the scenes is F9's rest a fixed point of the tree's stage, and what is the largest thing the tree would still move in the others.

### 2. Can F9 rest in a wrong state? (about an hour)

Part 1's earlier arms did rest unsorted (F0, F1, F3, F8). F9 shows none in the scenes run, but the code has conditions under which an exchange delivers nothing: no particle small enough to cross by the prefix rule, no particle of the key in the other cell to take a share, and no crossing with change because the remainder is under `SIZE_MIN_Q` or no taker of the change has room. In gen:2:11:13:4 alone 3 456 of 6 659 wanted exchanges delivered nothing on one side.

Build small fixtures by hand (boxes 1 to 4 cells wide, a few rows; laid, not poured; sealed where it says so) that aim at those conditions, and run each under F9 and under the laws in the tree (R0) to rest or to 300 ticks:

- a. A sliver of the denser liquid alone at the surface, above a full cell of the lighter, with no lighter liquid in the sliver's own cell. Sizes 500 q, 5 000 q, 20 000 q.
- b. The mirror: a sliver of the lighter alone at the floor, under a full cell of the denser. The same sizes.
- c. Two liquids in full cells in the wrong order in a sealed one-cell-wide well, with particle amounts chosen so that no prefix of the one equals a prefix of the other (the F0 deadlock), and no free room anywhere.
- d. The same as c with every particle at or within the dead band of `SHARE_CEIL_Q`, so that no receiver has room.
- e. One substance whose particles all have different keys (different solutes or solute amounts as S3's key reads them), laid as a step in an open box and as a heavier-key layer over a lighter where the keys' classes differ: levelling and sorting with no particle of the same key anywhere.
- f. Three liquids stacked in the wrong order in a sealed well of full cells.
- g. Anything else the code's conditions suggest to you. You wrote them; you know where they are thin.

For each fixture: does it rest; is it sorted, level, with no cell over and no hole by the probe's measures; books; the same under R0. Report every fixture where F9 rests in a state that R0 does not rest in, with the mechanism named from the code's conditions. A fixture in which both rest wrong is the tree's own limit: say so and move on.

If a wrong rest is found, try a remedy only when it is narrow, general and keeps the form (for example the existing switch `change1`, the crossing with change down to the dead band). Otherwise report the mechanism.

### 3. K8: why do two liquids sort later?

Part 1 narrowed it to three candidates and stopped. Isolate it with a switch each, on pour2:wm, pour2:mw, game:poured and gen:2:11:13:4:

- i. The exchanges of a pair planned twice in a phase, the second time on the sums and the orders the first left (a fixed two, not a loop to convergence).
- ii. A swap of two whole particles where both sides delivered nothing: chosen by a rule of the walk (not by valuing candidates against each other), and only when it leaves no cell over a cell that was not and lowers S6 by the closed form's sign.
- iii. The crossing with change under wider conditions (`change1`; or when a receiver of the key exists but has no room).

For each: sorted from, at rest, K8's line, the exchange counts (wanted, made, nothing deliverable, under the dead band), and the steps of the heaviest thread for each particle of its pair. If one of them (or two together) meets K8, call the arm F11 and run the family, the sink set, the order set (reversed and shuffled), the pours and pours2 under it, and the gates. If none does, say which share of the lateness each accounts for and what is left.

### 4. K5: the narrow remedy for the pit

Not the dead band off (F10 showed what that costs). Try: the share of a single transfer whose giving cell holds more than a cell (`fill_from > FRAC_ONE`, the relief of compression) is exempt from the dead band, down to 1 q. Everything else keeps the dead band.

Run pour:Water, pour:Mercury and F10's six family scenes. Report the pit's fill, whether and when the pool falls asleep, the spread, and K5. If it holds without cost, fold it into F11 and say so.

### 5. Why are there fewer particles at rest?

Part 1: 11 % fewer over 72 scenes, 23 % fewer in pour2:mw and game:poured, mechanism not traced.

- On pour:Water and pour2:mw, tick by tick under R0 and F9: live particles; the size rule's mends and divisions at the tick boundary (6.11); particles emptied by giving their whole amount. Name the rule that makes the difference.
- Is there a floor? Read the count's curve to the end of the longest runs you have (the width boxes, game:poured): flat at rest, or still falling while the pool moves.
- The mean and the least number of particles in a full liquid cell at rest, under both.

### 6. The sets not run (in the background from the start, one process, low priority)

`width:vessel`, `deep` and `pockets` under F9, and under F11 if there is one and time allows. Their rows go into the gates run.

## Time

About three hours. Questions 1 to 4 are the purpose. If time runs short, drop question 5's second and third points first, then question 6's second arm.

## Where to work, and the rules

Everything of `brief.md` stands: the worktree `/private/tmp/claude-501/s/920716249564/scratchpad/spike5` only; no commit anywhere; nothing written in the main repository outside this folder; no `project.godot`, no `data/`, no GLSL, no windowed run, no subagents; `SETTLING_DIR` away from the record.

Records of this part:

- `report-2.md` in this folder. Do not change `report.md` or `brief.md`: they are committed.
- New log directories under `logs/` (new names; part 1's directories stay as they are), tools into `tools/`, and the running log continued in `logs/running-log.md` under a heading for part 2.
- At the end write the worktree's whole change against `079f573` to `spike-2.diff` (new files included, as part 1's was made). `spike.diff` stays as it is.

Godot runs, as in part 1: headless, every command under `timeout` (the parse checks too), `< /dev/null`, at most six Godot processes of yours at once, `-d` only through `tests/godot_safe.sh`, every wait loop bounded and printing "gave up", in zsh every flag written out and never passed through one variable.

The machine is loaded: another project's Godot runs (under `gd-endless-drive`, at low priority) are going on. They are not yours. Do not signal them, and do not count them as yours.

In part 1 a queue stopped by its pid left its running job behind as an orphan under its own `timeout`. That was within the rule, but plan the queues so that stopping one is not needed: short queues, one arm each.

The owner's rule on stopping processes, word for word:

> Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop.
>
> - Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). On macOS an option after the pattern of `pkill`/`pgrep` is read as a second pattern: `pkill -f name -n` once ended every other terminal tab and browser tab here (2026-12-15).
> - Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit.
> - Put this rule in every subagent's brief. When a subagent says it stopped something, check what its command could match before calling it harmless.
> - The hook `~/.claude/hooks/signal-guard.py` enforces this for shell commands. When it refuses a command, do not rephrase the command to get it through: ask me.

If the hook refuses a command, do not rephrase it and do not get the same thing done another way: stop that step and put it in the hand-back.

## The report and the hand-back

`report-2.md`, in this order:

1. The answers: one short paragraph for each of the six questions, the figure first.
2. Question 1's table and its one sentence.
3. Question 2's fixtures: what each was, what F9 did, what R0 did.
4. Question 3's arms against the four scenes, and F11's sets and gates if there is an F11.
5. Question 4's table.
6. Question 5's counts.
7. Question 6's rows.
8. If the recommended arm changed: the law as changed (what was added to section 2 of `report.md`, and nothing repeated), its bound, and the cost counts taken again on poured at tick 57, on fill at tick 52 and on the crowd.
9. What was not done.
10. Every command that ran Godot, and anything stopped, refused or left running.

Hand back as in part 1: the status in one line, the answers in a few lines each, where the records are, and what was refused, stopped or left running.
