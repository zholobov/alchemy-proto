# Round 3 after the merge: what was done on the owner's "do the recommendations" (2026-12-31, evening)

The round was merged and pushed at 21:08 on 2026-12-31 (`experiment/blocky-grid` at `82e6e341`). The owner then asked what is next before the playtest of 2027-01-03, the controller named four things and recommended the first three at once and the fourth whenever the machine is quiet, and the owner answered "do the recommendations" (about 22:00). This file is the record of what was done on that word. The plan's ledger is closed (`progress.md`, beside this file); nothing here changes a file under `src`, `data` or `tests`.

1. **The `CLAUDE.md` wording: applied** (`bae05224`). The three bullets of `claude-md-suggested-wording.md` stand in `CLAUDE.md` in the place of the three that described rounds 1 and 2 alone. Checked against the merged tree before it was applied: `CLAUDE.md` was byte-equal to the base's (`940a540`), each of the three bullets was found once by its first words, every name in back quotes in the new text is in `src` or `tests` (95 names; the seven reference files by their file names under `tests/unit/`), `src` holds 172 lines `# In place:`, and `tests/unit` holds fourteen differentials named as the forms item names them. No test reads `CLAUDE.md`.
2. **The merged code measured for the playtest checklist**: below. The checklist's lines that round 3 made untrue are corrected and marked **2026-12-31**.
3. **The integration runner, windowed, on both drivers**: below. 12 of 12 on each.
4. **The timing runs of record and the takes on each commit of the round** (for the finding on the bridge's lines) waited for a quiet machine. The last section says how, and what the watchers brought in the night to 2027-01-01.

All runs are the controller's, one Godot run at a time, in the worktree `.worktrees/round-3` at `82e6e341` (the pushed head) but for the two sand block takes, which ran in the scratch copy of `3e352c14` (its `src` and its probes are byte-equal to the pushed head's, compared with `diff -r`; the sand block probe is the one archived at `docs/superpowers/sdd-records/2026-12-28-pass-speed-round-2/sand-block/sand_block_probe.gd.txt`). Probes without `-d`; the integration runner under `-d` through `tests/godot_safe.sh`. Every log is headed and footed by the time and the machine's load. The logs are in `after-the-merge-logs.tar.xz` beside this file.

**The machine was not quiet.** The one-minute load read 12.9 to 18.7 through the Vulkan integration run, 16.7 falling to 7.3 through the Metal one, and 9.4 to 10.1 through the headless takes and the device probe on Metal, 9.6 falling to 6.9 on Vulkan: other projects' sessions ran Godot all evening. On 2026-12-30 the same takes were made at load 3.6 to 6.4. So the two columns below are not a measured saving: the timing session's paired takes are that (`tests/perf/passes/REPORT.md`, section (9)), and they are indicative too until the quiet runs are made (made in the night to 2027-01-01: the last section). These are single takes, to tell the owner what to expect on screen.

## Headless probes (the cell world's CPU side; no device)

| Scene | 2026-12-30, rounds 1 and 2 (load 4 to 6) | 2026-12-31, round 3 in (load 9 to 10) | Log |
|---|---|---|---|
| The bridge probe's `moving` pool, the whole tick | mean 29.852 ms, max 34.765 | mean 32.365 ms, max 34.752 | `headless-bridge.log` |
| of it | gas 15.695; the bridge's build 7.291; heat 4.091; apply 1.551; the handoffs 0.628; powder 0.492 | gas 16.334; the bridge's build 9.029; heat 4.086; apply 1.963; the handoffs 0.761; powder 0.066 | the same |
| The bridge probe's `layered_moving` pool | mean 30.917, max 33.646 | mean 31.899, max 35.418 | the same |
| The bridge probe's pool at `rest` | mean 0.671, max 1.173 | mean 0.131, max 0.380 | the same |
| The bridge probe, `empty` (no liquid) | mean 0.678, max 1.418 | mean 0.116, max 0.253 | the same |
| The gas probe, idle | the tick's total mean 0.614, max 1.005 (`GATE idle: FAIL`: the gate asks the largest under 1 ms) | total mean 0.076, max 0.180 (`GATE idle: PASS`) | `headless-gas.log` |
| The gas probe, the build tick (the first tick of a new world) | total 24.4 to 33.7 in its three scenes | total 28.7 to 38.1 | the same |
| The gas probe, `pour` (57 sand blobs) | tick 1: gas 5.917, total 14.560; asleep at tick 4 | tick 1: gas 6.938, total 12.674; asleep at tick 4 | the same |
| The gas probe, `puff` (one cell of steam) | tick 1: gas 10.474, total 11.751; 6 to 7 of gas while it rises; asleep at tick 15 | tick 1: gas 12.349, total 13.387; 6.7 to 7.8 of gas while it rises; asleep at tick 15 | the same |
| The idle probe, the pool's chunks marked every tick | mean 6.393, max 7.660 | mean 6.462, max 7.101 | `headless-idle.log` |
| The idle probe, everything asleep | mean 0.617, max 1.155 | mean 0.076, max 0.268 | the same |
| The sand block, `stroke`, 12 rows | asleep at tick 1 586, 1 553 ticks after the last paint; the tick 22.2 at the last paint (powder 7.2, gas 12.6), 20.3 at tick 399, 18.8 at 799, 14.7 at 1 199, 8.5 at 1 499 (powder 5.0), 1.0 at 1 599, asleep | asleep at tick 1 586, as before (results identical); the tick 19.8 at the last paint (powder 5.1, gas 12.8), 17.8 at tick 399, 16.7 at 799, 11.4 at 1 199, 7.1 at 1 499 (powder 3.2), 0.1 at 1 599, asleep | `headless-sand-stroke-12.log` |
| The sand block, `pour` | asleep at tick 120; the tick 21.3 at tick 79 (powder 6.7, gas 13.1) | asleep at tick 120; the tick 19.1 at tick 79 (powder 5.2, gas 12.3) | `headless-sand-pour.log` |

The gas probe's other gates read as on 2026-12-30: `pour` PASS, `pour throughput` PASS, `puff` FAIL (the 8 ms gas gate the owner accepted unmet), `puff throughput` PASS. Its idle gate read FAIL on 2026-12-30 by five thousandths of a millisecond and reads PASS here.

The seven state hashes these takes print (the bridge probe's five scenes and the idle probe's two rows) are each the one `tests/perf/passes/spike-1/hashes/h_base.txt` holds for its scene, and each equals the 2026-12-30 take's. No `WARNING` and no `ERROR` line in any of the five logs.

What the two columns show that the load does not explain: the ticks at rest and asleep (0.67 to 0.13 ms, 0.61 to 0.08 ms) and the powder pass (0.49 to 0.07 ms in the moving pool, 7.2 to 5.1 ms over the sand block), which fell at a higher load. What they do not show: the moving tick's saving. In the timing session's paired takes the moving tick's median is 25.493 ms against 28.646 (0.8899); in this evening's single take it reads 32.365, above the 2026-12-30 take, with the bridge's build at 9.029 against 7.291 and gas at 16.334 against 15.695. That is the machine's other work and perhaps the finding of the record's (9.10) (the bridge's lines read more on the new head); the takes on each commit, on a quiet machine, are what will say. (Added on 2027-01-01: those takes were made at a load of 2.75 to 6.56, not on a quiet machine, and read no commit that keeps a rise; the night's parts' takes read the bridge's lines equal on the old and the new head: the last section.)

## The device probe (`tests/perf/liquids/gpu_probe.gd`, windowed): the whole tick on the main thread

| Phase | Metal, 2026-12-30 | Metal, 2026-12-31 | Vulkan, 2026-12-30 | Vulkan, 2026-12-31 |
|---|---|---|---|---|
| The fill: 2 386 ticks | in 163.2 s | in 173.6 s | in 159.1 s | in 170.9 s |
| The cauldron half full, the spigot off, the pool still moving | mean 13.319 ms, max 17.374 | mean 13.847, max 16.970 | mean 12.689, max 15.753 | mean 11.827, max 14.724 |
| The spigot on | mean 24.999, max 32.332 | mean 23.226, max 30.982 | mean 23.661, max 29.761 | mean 23.947, max 31.011 |
| The burner under the half-full pool | mean 31.050, max 33.786 | mean 35.220, max 39.337 | mean 33.522, max 35.697 | mean 29.941, max 32.194 |
| A pool at rest | mean 0.778, max 1.388 | mean 0.240, max 0.313 | mean 0.705, max 0.792 | mean 0.221, max 0.365 |
| The same pool under the burner | mean 23.099, max 26.850 | mean 24.845, max 29.214 | mean 26.519, max 28.634 | mean 22.082, max 23.918 |
| Settling | mean 17.005, max 36.924 | mean 15.625, max 19.320 | mean 14.826, max 18.053 | mean 14.467, max 17.795 |
| The pool at its bound (110 392 particles) | mean 49.749, max 59.526 | mean 53.110, max 65.916 | mean 40.956, max 51.388 | mean 46.299, max 58.338 |

Logs: `windowed-gpu-probe-metal.log` (22:25:58 to 22:29:56), `windowed-gpu-probe-vulkan.log` (22:29:56 to 22:33:49), each status 0. The Metal log holds the one line `WARNING: Never signaled fence.` at its head, as on 2026-12-30 (the Metal fence timeout, one of the decisions held for the playtest); the Vulkan log holds none; neither holds an `ERROR` line. Both G6 gates read FAIL on both drivers, as before (the solver a frame 1.868 and 1.863 ms mean against a budget of 2 with maxima of 7.124 and 9.448; the readback and build 7.213 and 6.336 ms a tick against 2): budgets of the liquids design, which this work does not touch.

On the device the pool at rest is what round 3 changed for the eye of F3: about 0.2 ms where it read 0.7 to 0.8. The moving phases read inside the same range as on 2026-12-30, some above and some below, at twice that day's load.

## The integration runner, windowed

`tests/integration/run_integration_tests.gd` through `tests/godot_safe.sh` under `-d`, Vulkan then Metal, each log headed by its driver line:

| Driver line | Result | The wrapper's last line | Time | Load, before and behind |
|---|---|---|---|---|
| `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` | `Total: 12  Passed: 12  Failed: 0  Skipped: 0` | `godot_safe: no script error (Godot's exit status 0).` | 22:07:09 to 22:17:46 | 12.85, 18.69 |
| `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)` | `Total: 12  Passed: 12  Failed: 0  Skipped: 0` | `godot_safe: no script error (Godot's exit status 0).` | 22:18:00 to 22:24:56 | 16.67, 7.26 |

Twelve `[PASS]` lines, no `[FAIL]` and no SCRIPT ERROR in either. The Metal log holds the one `WARNING: Never signaled fence.`; the Vulkan log holds no warning. Each holds 323 `ERROR` lines, the count of the runs of record on `0dc9f5b` (`tests/perf/liquids/final-review/README.md`): the refusals the tests ask for. These runs were not owed (no stage's text changed in the pass-speed work) and were the first on the device with round 3's passes in; the last before them were on `ac2815d`, with rounds 1 and 2 (`docs/superpowers/sdd-records/2026-12-30-before-playtest/checklist-measurements.md`). Logs: `windowed-integration-vulkan.log`, `windowed-integration-metal.log`.

No crash report was written by these runs: `~/Library/Logs/DiagnosticReports/` holds three `Godot-*` reports, the two old ones and the one of 17:18:23 that the ledger tells of, and no new one.

## What the checklist took from this

`doc/notes/2026-11-02-manual-checklist-integer-build.md`: a note of 2026-12-31 in its head paragraph; item 15's idle figure and its other figures as this evening read; the last line of "Known and not yet mended" (the pool at rest on the device); item 33's ticks over the sand block; item 34's range while liquid moves and its figure once the pool is still.

## What waited for a quiet machine

- **The timing runs of record** (`tests/perf/passes/gates/round-3/session.sh.txt`: gates M1, M2, M4 and M5 and the parts' takes, on the trees `base` `40d9f59`, `start` `0a534e6` and `head` `3e352c14`).
- **The bridge probe's takes on each commit of the round** (the controller's experiment for the record's (9.10)): `moving` and `layered_moving` with `--parts` on `start`, on each of the seven code commits (`cd8b0bfd` W6 and W7, `8122107a` W8, `6cb603d5` W9, `7fe4790a` W10, `8ae3c16f` F10, `6b040547` F11, `2821b2e8` F12) and on `head`, six rounds, the trees' order rotated a round.
- Both are started by a watcher in the session's scratch folder that reads the machine's load every minute, starts nothing until the one-minute load is under 3 with no busy Godot process, and gives up at its bound; it signals nothing. What it brings is written here and into the record's section (9) when it is in.

**What the watchers brought** (the night to 2027-01-01; `tests/perf/passes/gates/round-3/logs/record.txt` is the controller's account, and the record's section (9) now holds the figures). The first watcher waited from 22:42:16, read a quiet machine at 04:34:21 (load 2.29), and ran the session from 04:34:21 to 04:46:17 and the takes on each commit from 04:46 to 04:58:26, every take `exit 0`. M1's 18 takes were made at load 2.28 to 2.67 and are of record: the moving tick 23.217 ms on the head against 26.112 on the start (0.8891), `layered_moving` 23.345 against 26.294 (0.8878), each within its bound of 0.92. Other runs began during M4, so the session's M4, M5 and M2 are indicative. A second watcher took each again, its script whole behind a quiet reading, from 04:59 to 07:29:19, and kept an attempt by the loads alone: M4 on its second attempt (0.1581 and 0.1007), M5 on its fifth (0.7659 and 0.5614), M2 on its first (0.7304, 0.7988 and 0.8474), each within its bound (`logs/summary.txt`); every attempt set aside read inside its bounds too. The bridge's lines: the night's parts' takes (load 2.86 to 4.73, indicative) read the build, the apply and the handoffs equal on `start` and `head` to a hundredth of a millisecond in both moving scenes, and the takes on each commit (load 2.75 to 6.56, indicative) read the build's least take at 6.27 to 6.45 ms on all nine trees. The loaded session's reading of those lines is not read again, and what made it is not shown. Not made at a load under 3 throughout: the parts' takes and the takes on each commit. `~/Library/Logs/DiagnosticReports/` held the same three Godot reports after the watchers as before them.
