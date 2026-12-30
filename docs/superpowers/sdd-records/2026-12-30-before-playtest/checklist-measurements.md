# The merged code measured for the playtest checklist (2026-12-30)

Run by the controller on 2026-12-30 from 12:22 to 12:46, on a scratch copy of `ac2815d` made with `git archive` and imported (its `src` is byte-equal to the merged head's: the commits behind `ac2815d` change documents alone). One Godot run at a time; machine load 3.6 to 6.4, and 11.9 at the end of the last run, the integration runner on Metal, where other projects' runs had begun (written at the head and foot of each log). Probes without `-d`; the integration runner under `-d` through `tests/godot_safe.sh`. The logs are in `checklist-measurements-logs.tar.xz` beside this file.

These are single takes on a quiet machine, to tell the owner what to expect on screen. They are not gates: the gates of record are `tests/perf/passes/REPORT.md`, sections (3), (4) and (7).

## Headless probes (the cell world's CPU side; no device)

| Scene | Figure | Log |
|---|---|---|
| The bridge probe's `moving` pool, the whole tick | mean 29.852 ms, max 34.765 ms (timed by parts: 29.696 and 34.150) | `headless-bridge.log` |
| of it | gas 15.695 (the snapshot 4.924, advection 4.997, pooling 2.525, diffusion 1.239, the touched cells' refresh 0.723, links 0.602, the trap 0.438); the bridge's build 7.291; heat 4.091; the bridge's apply 1.551; the handoffs 0.628; powder 0.492 | the same |
| The gas probe, idle | the tick's total mean 0.614 ms, max 1.005 ms | `headless-gas.log` |
| The gas probe, the build tick (the first tick of a new world) | total 24.4 to 33.7 ms in its three scenes | the same |
| The gas probe, `pour` (57 sand blobs) | tick 1: gas 5.917 ms, total 14.560 ms; asleep at tick 4 | the same |
| The gas probe, `puff` (one cell of steam) | tick 1: gas 10.474 ms, total 11.751 ms; 6 to 7 ms of gas while it rises; asleep at tick 15 | the same |
| The idle probe, everything asleep | the whole tick mean 0.617 ms, max 1.155 ms | `headless-idle.log` |
| The sand block, `stroke`, 12 rows | asleep at tick 1 586, 1 553 ticks after the last paint, as on 2026-12-28 (results identical); the tick 22.2 ms at the last paint (powder 7.2, gas 12.6), 20.3 at tick 399, 18.8 at 799, 14.7 at 1 199, 8.5 at 1 499 (powder 5.0), 0.8 asleep | `headless-sand-stroke-12.log` |
| The sand block, `pour` | asleep at tick 120, 41 ticks after the last paint; the tick 21.3 ms at tick 79 (powder 6.7, gas 13.1) | `headless-sand-pour.log` |

The sand block's ticks on 2026-12-28, before round 2's forms, at load 11 to 13: 38.3 ms at the last paint, 12.8 at tick 1 499 (the sand block record's table). The two takes are at different loads, so their ratio is not a measured saving.

All sixteen state hashes of the bridge and idle probes in these logs equal `tests/perf/passes/spike-1/hashes/h_base.txt` (`h_merge.txt` in the archive is the sixteen lines, compared with `cmp`).

## The device probe (`tests/perf/liquids/gpu_probe.gd`, windowed): the whole tick on the main thread

| Phase | Metal | Vulkan |
|---|---|---|
| The fill: 2 386 ticks | in 163.2 s | in 159.1 s |
| The cauldron half full, the spigot off, the pool still moving | mean 13.319 ms, max 17.374 | mean 12.689, max 15.753 |
| The spigot on | mean 24.999, max 32.332 | mean 23.661, max 29.761 |
| The burner under the half-full pool | mean 31.050, max 33.786 | mean 33.522, max 35.697 |
| A pool at rest | mean 0.778, max 1.388 | mean 0.705, max 0.792 |
| The same pool under the burner | mean 23.099, max 26.850 | mean 26.519, max 28.634 |
| Settling | mean 17.005, max 36.924 | mean 14.826, max 18.053 |
| The pool at its bound (110 392 particles) | mean 49.749, max 59.526 | mean 40.956, max 51.388 |

Logs: `windowed-gpu-probe-metal.log`, `windowed-gpu-probe-vulkan.log`. The Metal log holds one line `WARNING: Never signaled fence.` (`drivers/metal/rendering_device_driver_metal3.cpp:52`) at its head, the Metal fence timeout that is one of the decisions held for the playtest; the Vulkan log holds none. Both G6 gates read FAIL on both drivers (the solver a frame 1.7 and 1.4 ms mean with maxima of 7.8 and 8.9 against a budget of 2; the readback and build 6.2 ms a tick against 2): they are budgets of the liquids design, which this work does not touch.

## The integration runner, windowed

`tests/integration/run_integration_tests.gd` through `tests/godot_safe.sh` under `-d`, Vulkan then Metal, each log headed by its driver line:

| Driver line | Result | The wrapper's last line | Time |
|---|---|---|---|
| `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` | `Total: 12  Passed: 12  Failed: 0  Skipped: 0` | `godot_safe: no script error (Godot's exit status 0).` | 12:31:47 to 12:38:27 |
| `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)` | `Total: 12  Passed: 12  Failed: 0  Skipped: 0` | `godot_safe: no script error (Godot's exit status 0).` | 12:38:27 to 12:45:42 |

No `[FAIL]` and no SCRIPT ERROR in either. The Metal log holds the same one `WARNING: Never signaled fence.` at its head; the Vulkan log holds no warning. The `ERROR:` lines in both are the refusals the tests ask for (an unknown stage, a negative count, a refused substance table). These runs were not owed (no stage's text changed in the pass-speed work); they stand in for the part of a smoke run a machine can make. Logs: `windowed-integration-vulkan.log`, `windowed-integration-metal.log`.

No crash report was written: `~/Library/Logs/DiagnosticReports/` holds the two old `Godot-*` reports and no new one.

## What the checklist took from this

Item 15's figures, the last line of "Known and not yet mended", and the new items 33 and 34 (`doc/notes/2026-11-02-manual-checklist-integer-build.md`).
