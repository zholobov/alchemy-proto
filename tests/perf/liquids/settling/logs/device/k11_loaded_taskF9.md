# K11's two procedures on Task F9's tree, taken under load (2026-12-27): a record, not K11's takes

The controller's runs, after Task F9's hand-back without the timing (its bounded wait for a quiet machine gave up: `k11_wait_taskF9.log`, loads of 22.5 to 44.8 over an hour). The plan calls a timing take valid only at a load average under 4. **These runs were at a load of 36 to 43 and are not such takes.** They were made because both of K11's clauses are upper bounds and a load can only lengthen a timing: a bound held here is held on a quiet machine; a bound lost here decides nothing (the controller's ruling R446).

The tree: `95c515a` (Task F9's `969507b` and the record of the wait), in a scratch copy made by `git archive`, under the probe lock, one window at a time. The tools: `tests/perf/liquids/device_stall/settle_timing.gd -- poured 57 3` and `call_timing.gd -- poured wash fill`, each through `tests/godot_safe.sh`; the script: `k11_loaded_takes_taskF9.sh.txt`. Every run ended "godot_safe: no script error (Godot's exit status 0)." and every scene's end hash equals its pin (`fill` 4452960484574539233, `poured` 4488589862486720545, `wash` 782238095601321121).

## The stage (the four settle phases' plan and apply dispatches on `poured` at tick 57, the middle of three takes; the bound 3.0 ms)

| driver (log), the load at its start | the three takes | the middle | plan + apply (the middle of each) | the lists before them | the stage as one submission |
| --- | --- | --- | --- | --- | --- |
| Vulkan (`settle_timing_vulkan_loaded_taskF9.log`), 42.1 | 2.96, 2.00, 2.61 ms | **2.61 ms** | 1.83 + 0.78 | 6.74 ms | 3.79 ms |
| Metal (`settle_timing_metal_loaded_taskF9.log`), 41.2 | 2.63, 2.78, 2.70 ms | **2.70 ms** | 1.95 + 0.74 | 7.48 ms | 8.27 ms |

**The stage's bound is held on both drivers under a load of 41.** Beside them: the implementer's smoke check on Metal at a load of 24, 1.54 ms (`settle_timing_smoke_taskF9.log`); spike 8's 1.98 ms on Vulkan at a load of 37 and 1.66 ms on Metal at a load of 7; spike 6's 1.55 and 1.57 ms on a quiet machine (the law before its five cures). The load shows in every column (the lists and the whole submission most).

## The call (a call of the tick's twelve substeps; the bound: no call of 100 ms or more in `poured`, `wash` or `fill`)

| driver (log), the load at its start | scene | the longest call (its tick) | the mean call | calls of 100 ms or more | the longest whole tick |
| --- | --- | --- | --- | --- | --- |
| Vulkan (`call_timing_vulkan_loaded_taskF9.log`), 40.5 | fill | 128.5 ms (23) | 43.0 ms | **2** | 271.4 ms |
| | poured | 93.5 ms (43) | 20.1 ms | 0 | 265.7 ms |
| | wash | 59.7 ms (39) | 47.0 ms | 0 | 175.8 ms |
| Metal (`call_timing_metal_loaded_taskF9.log`), 43.4 | fill | 75.7 ms (48) | 42.6 ms | 0 | 191.4 ms |
| | poured | 52.5 ms (56) | 19.8 ms | 0 | 152.1 ms |
| | wash | 54.4 ms (39) | 46.8 ms | 0 | 147.3 ms |
| Vulkan, a second run 85 s after the first's end (`call_timing_vulkan_loaded_retake_taskF9.log`), 35.7 | fill | 164.1 ms (49) | 49.6 ms | **3** | 388.9 ms |
| | poured | 203.3 ms (23) | 26.0 ms | **5** | 587.1 ms |
| | wash | 75.0 ms (14) | 49.7 ms | 0 | 225.8 ms |

**The call's bound is held on Metal under a load of 43 and is not decided on Vulkan.** On Vulkan each of the two runs has calls of 100 ms or more, in a different scene and at different ticks each time (`fill` at tick 23 in the first, `fill` at tick 49 and `poured` at tick 23 in the second, where the first's `poured` had none), while the mean calls stand where spike 8 read them at a load of 31 (`poured` 20.1 ms for 20.1, `wash` 47.0 for 47.6, `fill` 43.0 for 41.0; spike 8's longest there 52.5, 54.0 and 55.6 ms, no call of 100 ms). Long calls that move from run to run under a load of 36 to 43 are what the plan's quiet-machine rule is for. A run on a quiet machine is owed for this clause on Vulkan; the takes' script for it is the implementer's (`taskF9.md`, its timing part).

## What is and is not said

- Said: on Task F9's tree the settle stage costs under 3.0 ms on both drivers even at a load of 41; no call reaches 100 ms on Metal even at a load of 43.
- Not said: "K11 met". The call clause on Vulkan stands undecided until a run on a quiet machine, and the figures recorded beside Task 20b's and spike 6's (the mean and longest call of each scene, the longest whole tick) are owed from that run too.

## Settled the same morning (added 2026-12-27, 10:20)

The machine went quiet at 10:15 and K11's takes were made at a load under 4 (`taskF9.md`, "K11 on the tree"): the stage 1.45 ms on Vulkan and 1.40 ms on Metal; no call of 100 ms or more on either driver (Vulkan's longest 52.6, 58.0 and 51.2 ms in `poured`, `wash` and `fill`). The long calls on Vulkan above were the load's.
