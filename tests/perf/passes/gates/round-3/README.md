# Round 3's gates: the scripts and how a figure is read

Round 3 of the pass-speed work (rules W6 to W10, forms F10 to F12; design `docs/superpowers/specs/2026-12-28-pass-speed-design.md`, section 16; plan `docs/superpowers/plans/2026-12-31-pass-speed-round-3.md`, Task 8 and "The timing gates"). This folder holds the scripts of the round's equality gate E4 and of its timing gates M1, M2, M4 and M5, and the logs of their runs (`logs/`). Task 8 ran E4 and E5 on the round's head and ran each timing script for one round only, to show it works: those figures are in `logs/indicative/`, each with its load, and are indicative, not the gates' runs of record. The runs of record are the controller's, on a quiet machine.

The scripts are text files: a shell script ends in `.sh.txt` and is run as `bash <file> <arguments>`, a Python script ends in `.py.txt` and is run as `python3 -B <file> <arguments>`. No script holds a fixed path of a scratch folder: each takes its trees' folder and its logs' folder as arguments, and the files it reads beside it (`../gas_norm.py.txt`, `../round-2/logs/e4-gas-base.norm.txt`, `../../spike-1/hashes/h_base.txt`, `paint_norm.py.txt`) are found from the script's own place. No script holds a word that sends a signal: every run has a time limit by `timeout` in front of it, and nothing stops another process.

## The trees

A tree is the repository's text at one commit, unpacked by `git archive` into a folder of the trees' folder and imported before its first run. Three trees: `start` is `0a534e6` (the round's start), `base` is `40d9f59` (before the pass-speed work; gate M1 alone runs it), `head` is the round's head. Each tree carries its commit in a file `TREE_COMMIT` at its root, which every log's head line prints. The unpacking and the import are two commands, the first before the second (a command may not run what it unpacked), from the repository's root, for each tree. The file's content is the full sha that `git rev-parse` gives (a short name such as `HEAD` is not read as a commit by `summarize.py.txt`), and `tar -C` needs the tree's folder made first:

```bash
c=$(git rev-parse <commit>) && mkdir -p <trees folder>/<tree> && git archive --add-virtual-file=TREE_COMMIT:$c $c | tar -x -C <trees folder>/<tree>
timeout 1800 godot --headless --import --path <trees folder>/<tree> < /dev/null
```

(Task 8 unpacked its trees without the option and wrote each tree's `TREE_COMMIT` by hand behind the unpacking; the file is the same.)

## The logs

- `logs/step1-import-<tree>.log`: the three trees' imports (Task 8, Step 1).
- `logs/e5-whole-suite-summary.txt` and `logs/e5-integration-headless.log`: gate E5 on the worktree at the round's head (Task 8, Step 2; the whole suite's full log stays in the plan's working folder, `logs/task-8/e5-whole-suite-head.log`, which the summary names).
- `logs/e4-*`: gate E4, written by `e4.sh.txt` (Task 8, Steps 3 to 5).
- `logs/indicative/`: each timing script run for one round by Task 8 (`run.out`, the takes' logs, `dry-listing.txt` with every script's order of trees over the gate's rounds, and `summary.txt`, `summarize.py.txt`'s output): indicative figures, taken on a loaded machine, not the gates' runs.
- The controller's runs of record write their takes into `logs/` (the scripts' logs' folder argument), apart from `logs/indicative/`, and are summarised from there.

## The rules every run keeps

- One Godot run at a time: no two takes at once, no take while a suite runs.
- Every probe runs with no `-d`, behind `timeout 900`, with `< /dev/null`.
- Every log begins with a line naming the tree, its folder, its commit, the round and the round's order of trees (timing logs), and the date; `uptime` stands under it and again behind the run's `exit <status>` line.
- Milliseconds are never taken from one take: a gate's figure is a ratio of medians of takes made in turn.

## The equality gate E4: `e4.sh.txt`

`bash e4.sh.txt <trees folder> <logs folder>` (trees `start` and `head`; either folder may be given relative to the current folder, and a folder that does not exist, or a trees folder without `start` and `head`, ends the script with status 2 before any run). It runs, one at a time:

| log | tree | probe |
|---|---|---|
| `e4-bridge-parts-head.log` | head | `tests/perf/liquids/bridge_probe.gd -- --parts` |
| `e4-idle-parts-head.log` | head | `tests/perf/liquids/idle_probe.gd -- --parts` |
| `e4-gas-head.log` | head | `tests/perf/gas_probe.gd` |
| `e4-paint-start.log` | start | `tests/perf/passes/paint_probe.gd` |
| `e4-paint-head.log` | head | `tests/perf/passes/paint_probe.gd` |

and then writes the checks:

- `e4-hashes-head.txt`: the Global Constraints' hash check, `grep -h "hash after the last tick" <bridge log> <idle log> | grep -o "tick -\?[0-9]*"` (16 lines); `e4-hashes.diff.txt`: its `diff` against `tests/perf/passes/spike-1/hashes/h_base.txt`, green at `diff exit 0` and no other line.
- `e4-gas-head.norm.txt`: the gas log normalised by `../gas_norm.py.txt`; `e4-gas.diff.txt`: its `diff` against round 2's `../round-2/logs/e4-gas-base.norm.txt`, green at `diff exit 0`.
- `e4-paint-start.norm.txt`, `e4-paint-head.norm.txt`: the two paint logs normalised by `paint_norm.py.txt`; `e4-paint.diff.txt`: their `diff`, green at `diff exit 0`; `e4-paint-hashes.txt`: both logs' state hash lines, to be read against the record's (`stroke` -1100131243989461843, `pour` 2650561245057032214).

`paint_norm.py.txt` (`python3 -B paint_norm.py.txt <log> <normalised file>`) takes out the log's own head line and its `uptime` lines, the probe's environment line, the `=== done` line, every `<number> ms` and `<number> us`, every figure of a `RATIO` line, and makes every run of spaces one. It keeps the rest as printed: the state hashes, the lines on the takes' equality, the counts of what the powder pass walked (chunks active, cells holding powder, `fall_walks`, `roll_walks`), the displacement's blobs, cells and pairs. Times and ratios alone are taken out: a count that a rule changed is a finding, not a line to normalise away.

## The timing gates

The definitions are the plan's ("The timing gates") and the design's (section 16.10):

- **A take** is one process of one probe on one tree, no `-d`. **A round** is one take a tree, the trees' order alternating between rounds. **A figure** is the mean the probe prints. **A gate's ratio** is the median over the rounds of the head's figure divided by the median of the start's.
- Two trees (M2, M4, M5): round `r` runs `start head` rotated left by `r % 2` (odd rounds `head start`, even rounds `start head`). Three trees (M1): round `r` runs `base start head` rotated left by `r % 3`, so six rounds take each order twice.
- Every timing script is run as `bash <script> <trees folder> <logs folder> <first round> <last round>`; a fifth argument `dry` prints each round's order and runs nothing. Either folder may be given relative to the current folder (each script makes both absolute before its first take); a folder that does not exist, or a missing argument, ends the script with status 2 before any take. A run of record takes the gate's rounds in one go (`1 6` or `1 12`); a later round is announced before its figures are read.

| gate | script | rounds | trees | takes of a round (each tree, in the round's order) | log names | the figure | bound (head over start) |
|---|---|---|---|---|---|---|---|
| M1 | `m1.sh.txt` | 6 | base, start, head | `bridge_probe.gd -- --only=moving,layered_moving` | `m1-r<r>-<tree>.log` | each scene's "the whole tick on the main thread: mean X ms" | at most 0.92 in both; head over base recorded with no bound |
| M4 | `m4.sh.txt` | 12 | start, head | `bridge_probe.gd -- --only=rest`, then `idle_probe.gd` | `m4-rest-r<r>-<tree>.log`, `m4-idle-r<r>-<tree>.log` | rest: "the whole tick on the main thread: mean X ms"; idle: the row "the same pool with no chunk marked", "the whole tick: mean X ms" | rest at most 0.35; idle at most 0.30 |
| M5 | `m5.sh.txt` | 6 | start, head | `paint_probe.gd -- --only=stroke` | `m5-r<r>-<tree>.log` | the line "forms, after ticks:": its `total mean` and its `powder mean` | total at most 0.83; powder at most 0.67 |
| M2 | `m2.sh.txt` | 12 | start, head | `gas_probe.gd`, then `idle_probe.gd` | `m2-gas-r<r>-<tree>.log`, `m2-idle-r<r>-<tree>.log` | the gas probe's pour and puff, the line "tick 1: ... total X ms" (as round 2 read them); idle: the row "the pool's chunks marked changed before every tick (the plan's probe)", "the whole tick: mean X ms" | each at most 1.10 |

The idle probe prints both its rows in every take; M4 reads the row with no chunk marked from its own takes and M2 the marked row from its own, so each gate's figures are of its own takes, made in turn with its other probe's.

`summarize.py.txt` (`python3 -B summarize.py.txt <logs folder> [m1|m2|m4|m5|all]`) prints a block for each figure: every take's figure with its round, the round's order, the tree's commit (from the log's head line), the load before and after the take (`uptime`'s one-minute figure) and the probe's exit status; the least and the greatest load over the figure's takes; each tree's median with its least and greatest take; the ratio head over start of the medians and its bound (and in M1 head over base, with no bound, and start over base for reference); and the state hash the takes print, or `STATE HASHES DIFFER` with each take's, and `NO HASH` with each take of a hash-printing probe that printed none. A take is read only when its log ends its run with `exit 0` (the probes exit 0 whatever their own GATE lines say): a take whose probe exited otherwise, or left no `exit` line, is named `EXIT <status>: left out of the medians`, a take whose figure line is missing is named `MISSING`, and a missing log `NO LOG`; none of them enters the medians, and no take is left out for its load. The commit check: `start` must begin with `0a534e6` and `base` with `40d9f59`, and each tree, the head included, must have one commit over all its takes; a tree that does not is named on a `COMMIT CHECK` line. The verdict counts the takes read, the least over the trees, not the rounds that have a log. Where that count is below the gate's number, or a take's load before it was above 3, or the commit check flagged a tree, the block prints `INDICATIVE (<the reasons>): no reading against the bound`, the ratio still printed above it; else it prints whether the ratio is within the bound. Section 16.10 says what follows a miss: a miss of M1, M4 or M5 with the counts as designed is recorded and brought to the owner as a finding; a miss of M2 is looked into before the branch is offered.

## How a figure is read

**What a figure holds.** Every figure of the timing gates is a mean the probe prints over a scene's kept ticks: the bridge probe's "whole tick on the main thread" (its own clock around `CellTick.run_tick`), the idle probe's and the paint probe's spans of `CellTick.timings_us` (the tick's own clock around each pass's `run`), and the gas probe's tick 1. None of the timing takes runs with `--parts`, so none installs a timed double (`TimedHeatPass`, `TimedPowderPass`, `TimedGasPass`): each figure is of the passes themselves. A figure is read only as a ratio of medians of takes made in turn, with each take's load beside it; a load above 3 before a take makes the figure indicative.

**1. The timed powder double's `sort` span on a head return (rule W6).** Since W6, `PowderPass.run` returns at its head when no chunk is active (`_returns_at_head`), behind its counts' reset and the spawn requests' sort. `tests/perf/liquids/timed_powder_pass.gd` then sorts the requests and notes every span of its run as 0, `fall`, `roll`, `rest`, `settle` and `sort` alike, so that a probe's lines keep their form and their count of ticks: on such a tick the `--parts` line "powder by its parts" reads 0 for the requests' sort though the sort was made, and the sort's time is in no part, only in the tick's own `powder` span and in the whole tick. So a `--parts` reading of a powder part on a tick at rest (no chunk active: the bridge probe's scenes `rest`, `layered` and `empty`, whose `--parts` blocks in `logs/e4-bridge-parts-head.log` show "chunks active in a tick's passes mean 0.0, max 0" and every powder part at 0.000 ms; the idle probe's `--parts` row is its marked one, 60 chunks active) is 0 on the head, and the part's time on `start` or `base` against 0 on the head is not a saving of the sort. For the figures here: no timing gate reads a timed double's span. M4's figures are the whole tick, which holds the head return's sort; M5's `powder mean` is the tick's own `powder` span (the paint probe never installs the timed passes), and in the stroke's after ticks 64 chunks are active in every tick, so the pass never returns at its head there. E4's `--parts` logs (`e4-bridge-parts-head.log`, `e4-idle-parts-head.log`) are read for their hash lines alone.

**2. The gas pass's `refreshed` figure under rule W10.** The `--parts` line "gas by its steps" prints "the snapshot ... (N cells refreshed: ... us a cell ...)", the count `TimedGasPass` notes from the snapshot's own count of its refresh list. Since W10 the snapshot passes by a chunk that only a neighbour's mark woke, and the count leaves out the cells of the chunks it passed by: on the head it reads less than on `start` or `base` in a scene where such chunks are active, and the "us a cell" beside it is the snapshot's time over fewer cells. The rows of `tests/perf/liquids/REPORT.md` near lines 5286, 5369 and 5608 (6372, 3840 and 6374 cells refreshed) were measured before the rule; on the head, E4's `--parts` logs read a mean of 4306.6 cells refreshed in `moving` and in `layered_moving` (`logs/e4-bridge-parts-head.log`, 99.6 chunks active) and 2688.0 in the idle probe's marked row (`logs/e4-idle-parts-head.log`, 60 chunks active). A smaller count on the head is the rule at work, not a failure. No script here prints that figure for two trees: the timing takes run no `--parts`, and E4's `--parts` runs are of the head alone, read for their hashes.

**3. The timed gas double's early-return look (rule W10).** `tests/perf/liquids/timed_gas_pass.gd` makes, where it returns with no chunk active (about line 80), the look (`_look`) that keeps rule W10's chain standing, as `GasPass.run` does; a missing look would break the chain and turn the rule off for the rest of the run with no sign in a figure. The timing takes do not run the double (no `--parts`): their figures are of `GasPass` itself, so they do not lean on the double's look. They lean on the rule itself, and **no line the probes print carries the rule's count (`GasPass.snap_passed`) or a figure from which it can be read**: the chunks active in a tick are the same with the rule on or off, and the `refreshed` count is printed only under `--parts`, which no timing take runs. (In E4's `--parts` logs of the head the count does show the rule acting in the double's runs: in `moving` a mean of 4306.6 cells refreshed against 99.6 active chunks of 64 cells, about 6374, the rows the REPORT measured before the rule. Those runs are not the gates' takes, and their scenes with no chunk active refresh nothing either way, so they do not show the look.) So the timing figures cannot show the rule on or off, and `summarize.py.txt` says so beside every gate's ratios. What holds the rule and the double's look is the unit suite: `gas_snap_passed_count` (`tests/unit/test_gas_pass.gd`; it runs a `GasPass` and a `TimedGasPass` and fails when a return with no chunk active makes no look) and `soak_timed_doubles_in_step` (`tests/unit/test_pass_speed_soak.gd`, which holds `gas.snap_passed` of the timed doubles equal to the pass's every tick). The probes are not changed for this (the plan names them among the files it never touches).
