# The painted sand block that stays awake: why it takes so long, and what each remedy would do

You are a measuring seat. The code you write is throwaway: it lives in a scratch folder, is never committed, and only has to be right enough for its figures to be trusted. Your deliverable is a report of measured facts, from which the controller writes a design draft for the owner. **Nothing is to be built in the repository, and you recommend nothing as decided: every variant below changes a law of the game, and whether any is wanted is the owner's call after a playtest on 2027-01-03.**

## Where this fits

Repo `/Users/zholobov/src/gd-alchemy-proto`, Godot 4.8, GDScript. The "cell world" (`src/cells`) is a 96 by 72 grid in integer fixed-point; a tick runs every 100 ms. On 2026-12-28 the controller found that a block of sand painted in place keeps its chunks awake for minutes though no grain moves, and examined it: **read `docs/superpowers/sdd-records/2026-12-28-pass-speed-round-2/sand-block/README.md` first, whole.** In short: the sand does not move; what changes tick after tick is the air in the sand's pores. Painting sand beside sand presses the blob's air into the neighbouring sand cells (a sand cell's gas capacity is a twentieth of a free cell's and it gets an equal share), the strokes end with the pores at 6.5 times their share, and that air then leaves through the pile so slowly that a 12-row block is awake 1 553 ticks (2.6 minutes) after the last stroke. A heap poured from above sleeps 41 ticks after the last paint. That record says, of its own times: "The controller did not derive the measured times from the law; they are the probe's."

The probe of that record is `sand_block_probe.gd.txt` in the same folder (modes `bare`, `pore`, `events`, `stroke`, `pour`); `variant-b.diff` is the one variant tried so far. On the merged code of today the probe gives the same ticks (results are identical) at a lower cost: the controller's logs are `/private/tmp/claude-501/s/920716249564/scratchpad/ps-ctl/pre-playtest/headless-sand-stroke-12.log` and `headless-sand-pour.log`.

The laws involved, to read before you change anything: the gas design (`docs/superpowers/specs/` holds it; find the file whose sections 4.3, 4.4, 4.7 and 6 the comments of `src/cells/gas_pass.gd` and `gas_field.gd` cite), `src/cells/gas_pass.gd` (`PORE_SHIFT`, `_list_link`, the equalising transfer and its quarter), `src/cells/gas_field.gd` (`PRESSURE_EPS_Q`, the pressure band), `src/cells/gas_displacement.gd` (`run`: the exits and their shares), `src/cells/cell_tick.gd` (`_paint_applies`, `_displace_blob_gas` and its ruling R23: a painted cell keeps the pore share of what it holds), `src/cells/gas_pooling.gd`, and `src/cells/chunk_sleep.gd` (what keeps a chunk awake).

## Part 1: why it takes 1 553 ticks

Say, from the code and from counts in the `stroke` run (12 rows), what sets the pace. For every hundredth tick or so: how many links between two pile cells drive and how many stand inside the band; the largest and the median pressure difference across a driving link, and in which rows; how many quanta leave the pile a tick and through which cells (its top, its sides, the sky); which chunks a mark keeps awake and what wrote the mark. Then name the mechanism in plain words: is it the quarter of the transfer, the band cutting off small differences so that only a few links drive at a time, the small capacity of a pore, the path through the vessel to the sky, pooling, or something else. Check your account against the two block depths of the record (12 rows 1 254 ticks, 30 rows 6 478 in the `bare` mode): an account that does not give that growth is not yet right, and say so if you cannot close it.

## Part 2: the variants, each alone, each measured

Each is a change of a law. Build each as throwaway code in a scratch copy, one diff a variant against your untouched start, and run it. You may add a variant your account of Part 1 suggests; say why. You may drop one that turns out to be meaningless in the code as it is; say why.

| | The variant |
|---|---|
| A | The paint's displacement takes only cells that hold no powder as exits (`variant-b.diff`, as it stands). |
| B | The paint's displacement shares the blob's air among its exits by each exit's gas capacity (its room), not in equal shares. |
| C | A painted cell keeps the pore share of ambient air, not the pore share of what the cell held (ruling R23 the other way); the rest is displaced with the blob's air. |
| D | B and C together. |
| E | `PORE_SHIFT` 1 for 2: a pile link moves a half, not a quarter. |
| F | `PRESSURE_EPS_Q` doubled. |
| G | Anything else Part 1 points to (for instance: a rule for when a chunk whose only change is gas inside the band of a pile may sleep). |

For the start and for each variant, in the modes `stroke` (12 rows), `events` (12 rows) and `pour`, and `stroke` with 30 rows for the start and for whichever variants look best:

- the tick at which the world sleeps and the ticks awake after the last paint;
- the pore gas a cell when the painting ends, and the pile's pressure from top to floor when it sleeps;
- the tick's cost while awake (the probe's timings at a few ticks), with `uptime` beside the run;
- whether air is conserved as the probe counts it ("air in the world" against what left by the sky), since a displacement that loses or makes air is a defect of the variant, not a result.

And for each variant, what else it moves:

- **The unit suite, once**: `GODOT_SAFE_TIMEOUT=3000 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null > <log> 2>&1` (about five and a half minutes). A variant changes a law, so tests will fail: the list of failing tests is the finding (it says what the designs pin that the variant changes). Give the count and the names, grouped by suite. A run the wrapper calls INVALID or STOPPED (a script error) is a defect of your variant: mend it and run again.
- **The gas probe** (`godot --path . --headless --script tests/perf/gas_probe.gd`, a second): which of its lines differ from the start's once milliseconds are taken out.
- **The probes' hashes**: which of the sixteen state hashes of `tests/perf/liquids/bridge_probe.gd` and `tests/perf/liquids/idle_probe.gd` differ from the start's (`-- --parts`; the record's file is `tests/perf/passes/spike-1/hashes/h_base.txt`). A variant of the paint alone should leave all sixteen equal, since those scenes paint no sand: check it.
- **Steam through a pile**, which is what a player would see change under E and F and perhaps others: a scene of your own (in the probe, a new mode): a poured heap at rest, then steam laid on the floor under or beside it as the sandbox's right drag lays it (a `paint` event of steam; read `cells_sandbox.gd` for the event and its rate), for ten ticks. Report the tick at which the last steam has left the pile, the tick at which the world sleeps, and the largest pressure read inside the pile, for the start and for each variant.

## What the report must let the controller and the owner decide

1. **The answer first, in six lines or fewer**: what sets the pace; which variant or pair of variants makes a stroked block sleep soonest and by how much; what each of those changes elsewhere (tests that fail, what a player could see); and whether any variant makes something worse.
2. Part 1's account with its counts.
3. One table, a row a variant and the start: the ticks awake in each mode, the pore gas at the painting's end, air conserved or not, the unit suite's failing tests (count), the gas probe's lines changed (count), hashes changed (count), the steam scene's three figures.
4. For each variant: the failing tests by name and suite, and one sentence on what the law would then say in the design's own terms (which section and ruling it changes).
5. What you did not get to. Every statement of a figure names the log it was read from.

## How to work on this machine

- Work under `/private/tmp/claude-501/s/920716249564/scratchpad/sand-variants/`. Your starting tree is the merged code: an imported scratch copy stands at `/private/tmp/claude-501/s/920716249564/scratchpad/ps-ctl/tree-merge/` (commit `ac2815d`, whose `src` equals the merged head's). **Do not edit it: copy it** (`cp -R`), once as your untouched start and once a variant, or fewer copies with files switched. Copy the probe from the record into your copies as a `.gd` file outside `tests/` and `tools/` or with the entry guard the probes carry (a script entry point under `tests/` or `tools/` without the guard fails `tests/unit/test_entry_guard.gd`).
- **Never edit, stage or commit anything in `/Users/zholobov/src/gd-alchemy-proto` itself**, never touch `/Users/zholobov/src/gd-alchemy-proto-manual`, and do not edit any folder under `.../scratchpad/` but your own.
- The probes run without `-d`, each with a time limit (`timeout 900 godot --path . --headless --script <probe> -- <args> < /dev/null > <log> 2>&1`). Every run under `-d` goes through `tests/godot_safe.sh`. Run one Godot process of yours at a time, never two. Write `uptime` beside every timed run.
- The counts and the ticks do not depend on the machine's load and are your primary facts; milliseconds are secondary here.

## Rules that bind you (the owner's; not negotiable)

- **Stopping processes.** Signal only a process that you started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid). Give every run a time limit. Other Godot processes on this machine belong to other projects (`gd-endless-drive` with a binary named `godot_checks` and its GUT runs, `gd-wfc-fps`, `gd-experiment-tetrorpg`, the peninsula trees): never signal them and never change their priority. A hook (`~/.claude/hooks/signal-guard.py`) refuses shell commands that contain such words, a command that writes a script and runs it in one go, and a command that runs a script whose text holds such a word: write a script in one command (or with the file tool) and run it in the next. If the hook refuses a command, do not rephrase it to get it through: stop that line of work and say so in your report.
- **A Godot run must never abort the engine.** Every run under `-d` goes through `tests/godot_safe.sh`, runs you expect to fail included. Never set `GODOT_SAFE` by hand (`GODOT_SAFE_TIMEOUT` and `GODOT_SAFE_MAX_ERRORS` are allowed).
- Never use `@warning_ignore`. GDScript only. Change no `.tres`. Do not push, commit, or open anything outside your scratch folder.
- Do not dispatch subagents. Do not read other sessions' transcripts.
- Write your report with the file tool, not with a shell command.
- When you write about the person who owns the project, write "the owner" (never a pronoun).

## The report

Write `/private/tmp/claude-501/s/920716249564/scratchpad/sand-variants/report.md`; keep your logs, your scripts and one diff a variant under `.../sand-variants/logs/`, `.../sand-variants/scripts/` and `.../sand-variants/diffs/`.

Aim for about two hours of work. Part 1 comes first and is worth the most: a remedy chosen without knowing what sets the pace is a guess. If time runs out, stop where you are and write the report; variants measured cleanly are worth more than all of them measured doubtfully.

Your final message to me: the status (DONE, DONE_WITH_CONCERNS or BLOCKED), the answer in the report's first six lines, one line a variant, and your concerns. The detail belongs in the report file.
