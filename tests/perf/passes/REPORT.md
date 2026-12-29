# The passes' speed work (W1 to W5): the gates and the record

The record of the plan `docs/superpowers/plans/2026-12-28-pass-speed.md`, Task 7, under the design `docs/superpowers/specs/2026-12-28-pass-speed-design.md` (section 7). Its gates: E4 (the probes' equality), E5 (the unit suite and the integration runner), M1 (the moving tick at most 0.60 of the base's) and M2 (the resting and gas ticks no slower, at most 1.10). Every gate passed on the run of record, the second run, on `4cfd9c9`. The first run, on `60c4142`, missed M2 in two rows; section (5) tells it.

The logs, the scripts as run and their summaries are under `tests/perf/passes/gates/` (`logs/` for the second run, `logs/first-run-60c4142/` for the first). The figures below are copied from the summaries the scripts printed from the logs (`logs/summary-*.txt`).

## (1) What was measured, where, how and when

- **Date.** 2026-12-28. The first run from 15:49 to 16:04 PST, the second from 16:35 to 16:49 PST.
- **Machine.** Apple M5 Max, macOS 27.3.0, Godot 4.8.stable.official (6b1d9928d), the editor binary (`debug build true`). Other projects' runs loaded the machine through both runs. The loads below are uptime's 1-minute figures, written into each log before and after its run. No Godot run of this task overlapped another one of this task.
- **Trees.** Scratch copies under the session's scratchpad, `pass-gates/`, each filled by `git archive <commit> | tar -x` and imported with `timeout 1800 godot --headless --import --path <tree> < /dev/null` (exit 0, no `ERROR` line):
  - `base` = `40d9f59` (the base of the plan; the same tree in both runs);
  - `head` = `60c4142` (the first run);
  - `head2` = `4cfd9c9` (the second run: the branch's head after ledger ruling PS-R21).
- **E5** ran in the checkout, on the same commits, with the owner's uncommitted line in `project.godot`.
- **Commands** (every probe run carries no `-d`, a time limit and `< /dev/null`; the scripts are `gates/*.sh.txt` and `gates/*.py.txt`):
  - E4 (`gates/e4.sh.txt`): `timeout 900 godot --path . --headless --script tests/perf/liquids/bridge_probe.gd -- --parts < /dev/null` and `... tests/perf/liquids/idle_probe.gd -- --parts` in the head tree; `... tests/perf/gas_probe.gd` in the head tree and in `base`.
  - E5: `GODOT_SAFE_TIMEOUT=3000 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null`, then `GODOT_SAFE_TIMEOUT=900 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd < /dev/null`.
  - M1 (`gates/m1.sh.txt 1 3`): three rounds of `timeout 900 godot --path . --headless --script tests/perf/liquids/bridge_probe.gd -- --parts --only=moving,layered_moving < /dev/null`, `base` then the head in every round.
  - M2 (`gates/m2.sh.txt 1 12`): twelve rounds, each holding `bridge_probe.gd -- --only=rest`, `idle_probe.gd` and `gas_probe.gd`, `base` then the head for each.
  - The summaries: `gates/summarize.py.txt` (M1 and M2), `gates/m2_parts.py.txt` (M2 by the probes' parts), `gates/m2_table.py.txt` (M2's takes), `gates/left.py.txt` (section 6), `gates/gas_norm.py.txt` (E4's gas comparison).
- **The rule for the takes**, written before each run's first take (`logs/take-rules.txt`, 16:37:00; the first run's at 15:51:29): every take is in the tables. A take may be left out of a mean or median only for a timeout, a non-zero exit, a missing line or an overlapping run of this task, never for the load. No take was left out and none was retaken, in either run.
- **Loads, second run.** E4 8.05 to 8.38; the unit suite 8.12 before and 9.78 after; the integration runner 9.93; M1 8.05 to 12.89; M2 12.60 to 13.84.

## (2) Equality

**E4, the bridge and idle probes** (`logs/e4-bridge-parts-head.log`, `logs/e4-idle-parts-head.log`, head `4cfd9c9`). The hashes are the logs' own lines. Each scene prints its hash twice, once in the plain pass and once in the timed pass, and both equal the expected hash:

| scene | expected (design 7.2, the base's) | printed, plain | printed, timed | the probe's line |
|---|---|---|---|---|
| rest | -5445726393865922208 | -5445726393865922208 | -5445726393865922208 | "the two state hashes are equal" |
| moving | 3357900841158740455 | 3357900841158740455 | 3357900841158740455 | "the two state hashes are equal" |
| layered | -2226457793012063214 | -2226457793012063214 | -2226457793012063214 | "the two state hashes are equal" |
| layered_moving | 974940593262287895 | 974940593262287895 | 974940593262287895 | "the two state hashes are equal" |
| empty | 4583966146953827430 | 4583966146953827430 | 4583966146953827430 | "the two state hashes are equal" |
| idle probe, its three rows | -2122350584984973696 | -2122350584984973696, three times | | |

The 16 hash lines, in probe order, are equal by `diff` to the base's list `tests/perf/passes/spike-1/hashes/h_base.txt`. Heat's line in the same run: 67.3 chunks visited on average and 68 at most in `moving`, and 42.0 and 42 in the idle probe's marked row. The design's figures (section 5.4) are 67.3 and 68, and 42 of 60. The controller's own check of `4cfd9c9` in another scratch copy gave the same 16 lines (the plan's working folder, archived under `docs/superpowers/sdd-records/2026-12-28-pass-speed/`: `controller-checks/task4b-check.out`). That check is not a gate's run.

**E4, the gas probe** (`logs/e4-gas-base.log`, `logs/e4-gas-head.log`). Each log is normalised by `gates/gas_norm.py.txt`, which takes out:

- the uptime lines;
- the timing gates (the lines that begin `GATE`);
- every `<number> ms`;
- every figure after "every tick" or "the build tick", with the tick it fell on;

and makes runs of spaces one. The normalised files `logs/e4-gas-base.norm.txt` and `logs/e4-gas-head.norm.txt` (34 lines each) are equal: `logs/e4-gas.diff.txt` holds the command, its date and `diff exit 0`, and no diff line. The ticks named beside the maxima were in fact the same in both trees (tick 0 and tick 1). Beyond the gate, the 24 gas logs of M2's takes normalise byte-equal to E4's base as well: 0 of 24 differ.

**E5** (head `4cfd9c9`):

- **The unit suite.** `Total: 1118  Passed: 1118  Failed: 0`, with 0 `[FAIL]`, 0 `WARNING`, 0 `SCRIPT ERROR` and 0 `PARTIAL RUN` lines. The wrapper's last line was `godot_safe: no script error (Godot's exit status 0).` The run went from 16:36:54 to 16:41:56. Its summary is `logs/e5-whole-suite-summary.txt`. The full log, about 700 KB, is in the plan's working folder, archived under `docs/superpowers/sdd-records/2026-12-28-pass-speed/` (`logs/task-7/e5-whole-suite-second-run.log`).
- **The headless integration runner.** `Total: 12  Passed: 1  Failed: 0  Skipped: 11`, with 0 `WARNING` and 0 `SCRIPT ERROR` lines and the same last line of the wrapper (`logs/e5-integration-headless.log`).
- **No windowed run was owed.** No stage's text changed (design 7.2).

## (3) M1: the moving tick

The figure is the bridge probe's line "the whole tick on the main thread: mean X ms" of each scene's plain pass (the first of the scene's two blocks), in ms. Logs `logs/m1-r<round>-<tree>.log`, summary `logs/summary-m1.txt`. Head `4cfd9c9`, base `40d9f59`.

| round | tree | load before | load after | `moving` | `layered_moving` |
|---|---|---|---|---|---|
| 1 | base | 9.86 | 10.10 | 121.737 | 118.142 |
| 1 | head | 10.10 | 9.28 | 60.639 | 59.685 |
| 2 | base | 9.28 | 8.05 | 112.304 | 118.867 |
| 2 | head | 8.05 | 8.21 | 59.460 | 59.476 |
| 3 | base | 8.21 | 11.21 | 124.697 | 127.914 |
| 3 | head | 11.21 | 12.89 | 74.567 | 68.899 |

- `moving`: the means are base 119.579 ms and head 64.889 ms. The ratio is **0.5426**, against the gate's at most 0.60: PASS.
- `layered_moving`: the means are base 121.641 ms and head 62.687 ms. The ratio is **0.5153**: PASS.
- **For comparison, the design's figures.** The spike's combined tree measured 250.0 to 128.8 ms in `moving` (0.515; design 5.6). The design's non-goal "The 100 ms period as a promise" (its section 2) expects "about 60 ms for the CPU side" when its ratio is applied to the liquids record's 117 ms. That is an expectation, not a measurement. The 64.9 ms here is measured, on this probe, today.
- Round 3's takes ran while the load rose (8.21 to 12.89). They stay in the means by the rule above.

**The parts, before and after** (means of the three takes, ms, base to head). Gas, powder, heat and the build come from the plain pass. Gas's snapshot, advection and diffusion come from the timed pass.

| part | `moving` base | `moving` head | `layered_moving` base | `layered_moving` head |
|---|---|---|---|---|
| gas | 64.228 | 32.239 | 65.339 | 31.086 |
| gas: the snapshot | 13.469 | 6.809 | 14.099 | 6.498 |
| gas: advection | 29.014 | 9.771 | 30.474 | 9.336 |
| gas: diffusion | 9.344 | 3.687 | 9.610 | 3.500 |
| powder | 20.828 | 0.570 | 21.069 | 0.551 |
| heat | 12.658 | 9.619 | 12.900 | 9.316 |
| the bridge's build (untouched by the plan) | 16.642 | 17.091 | 17.028 | 16.547 |

**Heat's chunks line, `moving`.** On the head, "mean 67.3, max 68 chunks visited" in each of the three takes. On the base, 99.6 and 100. Chunks active in a tick's passes: 99.6, max 100 of 108 in both trees. Every take's plain and timed hashes are the scene's E4 hash, and every take prints "the two state hashes are equal".

## (4) M2: the resting ticks and the gas probe

Figures in ms. The rows:

- the bridge probe's `rest` scene, the whole tick's mean;
- the idle probe's second row (the pool with no chunk marked), the whole tick's mean;
- the gas probe's pour and puff, the first tick's total (the whole tick, L9).

Twelve rounds, head `4cfd9c9`, base `40d9f59`. Logs `logs/m2-<rest|idle|gas>-r<round>-<tree>.log`, summary `logs/summary-m2.txt` (every take with its loads before and after), table `logs/summary-m2-table.md`.

| row | base median (min to max) | head median (min to max) | ratio head/base | gate at most 1.10 |
|---|---|---|---|---|
| bridge `rest` | 0.750 (0.730 to 0.865) | 0.791 (0.775 to 0.914) | **1.0554** | PASS |
| idle, unmarked | 0.690 (0.674 to 0.791) | 0.737 (0.717 to 0.854) | **1.0673** | PASS |
| gas pour, tick 1 | 32.120 (31.210 to 36.475) | 23.313 (22.597 to 26.851) | **0.7258** | PASS |
| gas puff, tick 1 | 66.623 (65.607 to 78.368) | 21.421 (20.183 to 24.470) | **0.3215** | PASS |

Every take, with the load before it (uptime's 1-minute figure before the rest, idle and gas takes):

| round | tree | loads | rest | idle, unmarked | pour, tick 1 | puff, tick 1 |
|---|---|---|---|---|---|---|
| 1 | base | 12.74, 12.74, 12.60 | 0.751 | 0.684 | 36.475 | 78.146 |
| 1 | head | 12.74, 12.60, 12.60 | 0.793 | 0.854 | 26.851 | 24.457 |
| 2 | base | 12.80, 12.80, 13.05 | 0.854 | 0.770 | 36.037 | 78.368 |
| 2 | head | 12.80, 13.05, 13.05 | 0.907 | 0.832 | 26.756 | 23.885 |
| 3 | base | 13.21, 13.21, 13.43 | 0.865 | 0.791 | 36.335 | 77.042 |
| 3 | head | 13.21, 13.43, 13.56 | 0.901 | 0.836 | 26.122 | 24.213 |
| 4 | base | 13.56, 13.56, 13.83 | 0.842 | 0.789 | 32.097 | 66.053 |
| 4 | head | 13.56, 13.83, 13.84 | 0.914 | 0.845 | 22.597 | 20.199 |
| 5 | base | 13.84, 13.84, 13.70 | 0.730 | 0.674 | 35.131 | 75.428 |
| 5 | head | 13.84, 13.70, 13.64 | 0.777 | 0.736 | 25.304 | 24.470 |
| 6 | base | 13.64, 13.64, 13.75 | 0.833 | 0.675 | 31.578 | 66.394 |
| 6 | head | 13.64, 13.75, 13.75 | 0.876 | 0.725 | 22.770 | 21.431 |
| 7 | base | 13.61, 13.61, 13.40 | 0.735 | 0.699 | 32.142 | 66.144 |
| 7 | head | 13.61, 13.40, 13.40 | 0.788 | 0.738 | 22.988 | 21.030 |
| 8 | base | 13.40, 13.29, 13.10 | 0.736 | 0.682 | 31.210 | 66.399 |
| 8 | head | 13.29, 13.10, 13.10 | 0.775 | 0.737 | 23.304 | 20.183 |
| 9 | base | 13.10, 12.94, 12.78 | 0.743 | 0.722 | 31.947 | 66.846 |
| 9 | head | 13.10, 12.94, 12.78 | 0.784 | 0.717 | 23.053 | 20.702 |
| 10 | base | 12.78, 12.78, 12.83 | 0.748 | 0.690 | 31.393 | 66.218 |
| 10 | head | 12.78, 12.64, 12.83 | 0.799 | 0.730 | 23.231 | 21.411 |
| 11 | base | 12.83, 12.83, 12.68 | 0.769 | 0.691 | 31.685 | 65.607 |
| 11 | head | 12.83, 12.68, 12.62 | 0.789 | 0.737 | 23.322 | 21.459 |
| 12 | base | 12.62, 12.62, 12.73 | 0.737 | 0.683 | 32.168 | 69.071 |
| 12 | head | 12.62, 12.73, 12.60 | 0.776 | 0.725 | 23.496 | 21.292 |

## (5) Misses and findings

**The first run, on `60c4142`: M2 missed in two rows.**

- **Where it ran.** Trees `base` (`40d9f59`) and `head` (`60c4142`), 2026-12-28 from 15:49 to 16:04 PST, loads 11.19 to 12.93. The logs and summaries are kept whole under `gates/logs/first-run-60c4142/`. The scripts as run there are `gates/e4-first-run-60c4142.sh.txt`, `m1-first-run-60c4142.sh.txt` and `m2-first-run-60c4142.sh.txt`; their second line's comment was afterwards amended to name the run. The Python scripts are the same files as in the second run.
- **E4 passed.** The same 16 hash lines and the probe's line in every scene. The gas probe's normalised lines were equal.
- **E5 passed**, at the suite's norm of the day: `Total: 1117  Passed: 1117  Failed: 0`, no `WARNING`, no script error. The integration runner gave 12 run, 1 passed, 0 failed, 11 skipped.
- **M1 passed**: `moving` 64.809 / 122.540 ms = 0.5289, `layered_moving` 64.928 / 123.387 ms = 0.5262. Heat's line read 67.3 and 68.
- **M2 missed** in two rows. The bridge `rest` row: base median 0.746 ms, head 0.829 ms, ratio 1.1112. The idle unmarked row: base 0.696 ms, head 0.768 ms, ratio 1.1034. The gate is at most 1.10 in each. In both rows every one of the twelve head takes was above every base take. The pour (0.7313) and the puff (0.3199) passed.
- **Where, by the probes' parts (measured).** The medians of the same takes' plain passes (`first-run-60c4142/summary-m2-parts.txt`) place the difference in the powder pass: +0.078 ms in `rest` (0.431 to 0.509) and +0.071 ms in idle (0.431 to 0.502). Every other part moved 0.002 ms or less.
- **What was read off the code (not timed on its own).** In a world with no active chunk, the head's powder pass still ran W1's search for its flags (`PowderPass._find_holders`) at the head of each of its three substeps. That is what decision L4 then said ("not skipped when no chunk is active"). The spike had measured the resting tick unchanged with it (1.230 to 1.203 ms at a load of 15). That this search was the cost was read off the code. No run timed the search alone, and none ran with the switch off.
- **The amendment.** Ledger ruling PS-R21 amended L4: the search is skipped when no chunk is active, and only then. With no chunk active, no walk of the pass reads a flag. The amendment is `daceb9f` (the plan and design). `4cfd9c9` built it: "perf(passes): W1's search is skipped when no chunk is active (gate M2)". It adds the count `PowderPass.holder_searches` and the test `powder_no_search_at_rest`, so the suite's norm is 1118. Every gate was then run again, as sections (2) to (4) give.
- **What the skip took off (measured).** After the skip, the head's powder pass at rest reads 0.471 ms in `rest` and 0.470 ms in idle, against bases of 0.432 and 0.427 ms (second run, `logs/summary-m2-parts.txt`). The first run read 0.509 and 0.502 ms against bases of 0.431 and 0.431 ms. So the skip took the powder pass's difference from +0.078 to +0.039 ms in `rest` (half of it) and from +0.071 to +0.043 ms in idle (two fifths of it). The two runs were at different loads (12.14 to 12.90, then 12.60 to 13.84).
- **What no run explains.** The rest of the difference, +0.039 and +0.043 ms, is not explained by any run. It is the finding of the second run recorded below, with no work decided.

**Both runs' resting figures side by side** (medians of twelve takes, ms; each run's base measured in its own rounds):

| row | first run: base | first run: head `60c4142` | ratio | second run: base | second run: head `4cfd9c9` | ratio |
|---|---|---|---|---|---|---|
| bridge `rest`, whole tick | 0.746 | 0.829 | 1.1112 | 0.750 | 0.791 | 1.0554 |
| bridge `rest`, powder | 0.431 | 0.509 | 1.180 | 0.432 | 0.471 | 1.091 |
| idle unmarked, whole tick | 0.696 | 0.768 | 1.1034 | 0.690 | 0.737 | 1.0673 |
| idle unmarked, powder | 0.431 | 0.502 | 1.165 | 0.427 | 0.470 | 1.101 |
| gas probe's idle scene, resting ticks' total (not an M2 row) | 0.692 | 0.775 | 1.121 | 0.696 | 0.742 | 1.067 |

The loads were 12.14 to 12.90 over the first run's M2 and 12.60 to 13.84 over the second's.

**A finding of the second run, below the gate.** The resting tick is still slower on the head than on the base, by 0.041 ms in `rest` and 0.047 ms in idle (ratios 1.055 and 1.067). The parts put almost all of it in the powder pass again: +0.039 ms in `rest` and +0.043 ms in idle (`logs/summary-m2-parts.txt`). Every other part moved 0.002 ms or less. These runs do not say which line of the pass costs it, since no run timed the pass's own steps at rest. The figure is recorded here as it stands. No work on it is decided.

**Not measured.**

- The windowed runs on the two drivers (not owed: no stage's text changed).
- The pass's steps at rest.
- Any probe with the switches off.
- Any run outside the two trees and the checkout.
- `tests/COVERAGE.md`'s rows (design M3) belong to the coverage audit that ends the plan, not to this task.

## (6) What is left of the tick

The head's `moving` tick, the means of the second run's three M1 takes (`gates/left.py.txt`, `logs/summary-left-moving.txt`), in ms:

| part | mean | of it |
|---|---|---|
| the whole tick | 64.889 | |
| gas | 32.239 | advection 9.771; the snapshot 6.809 (the bodies rebuilt in 100 of 100 ticks); pooling 4.330; diffusion 3.687; links 3.670; the touched cells' refresh 2.948; the trap 0.488; the sky 0.154 |
| the bridge's build | 17.091 | |
| heat | 9.619 | the pairs' walk 9.064 (67.3 chunks a tick); the fluxes applied 0.301; the boundary 0.152 |
| the bridge's apply | 4.544 | |
| the handoffs | 0.710 | |
| powder | 0.570 | |
| the sleep flags | 0.101 | |

In this tick:

- The bridge's build, untouched by this plan, is now the largest single part after gas.
- Advection (9.771), the heat pairs' walk (9.064), the snapshot (6.809), the apply (4.544) and pooling (4.330) follow it, in that order; the table's totals are the plain pass's lines and its parts ("of it") the timed pass's, as `gates/left.py.txt`'s docstring says.
- Powder is under 1 percent of the tick.

What may be done about any of these is governed by the design's section 9, the rule of admission for further speed-ups, and by spike 2's measurements (`tests/perf/passes/spike-2/`). This record decides no further work.
