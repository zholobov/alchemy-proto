# The passes' speed work (W1 to W5): the gates and the record

The record of the plan `docs/superpowers/plans/2026-12-28-pass-speed.md`, Task 7, under the design `docs/superpowers/specs/2026-12-28-pass-speed-design.md` (section 7). Its gates: E4 (the probes' equality), E5 (the unit suite and the integration runner), M1 (the moving tick at most 0.60 of the base's) and M2 (the resting and gas ticks no slower, at most 1.10). Every gate passed on the run of record, the second run, on `4cfd9c9`. The first run, on `60c4142`, missed M2 in two rows; section (5) tells it.

The logs, the scripts as run and their summaries are under `tests/perf/passes/gates/` (`logs/` for the second run, `logs/first-run-60c4142/` for the first). The figures below are copied from the summaries the scripts printed from the logs (`logs/summary-*.txt`).

Section (7) is the record of round 2 (the forms F1 to F9, design section 15), with its own gates, scripts and logs under `gates/round-2/`. Section (8) is the paint probe's record (the hygiene plan's Task 4: the powder form F9 and the paint's displacement, each against its reference), with its scripts and logs under `gates/paint-probe/`.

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

## (7) Round 2: the forms F1 to F9

The record of round 2's plan (`docs/superpowers/plans/2026-12-28-pass-speed-round-2.md`, Task 10), under the design's section 15. Its gates (design section 15, "The gates"): E4 and E5 again; M1, the moving tick at most 0.60 of the round's start and at most 0.35 of the base; M2, the resting and gas ticks at most 1.10 of the round's start. **Every gate passed on the one run made.** The logs, the scripts as run and their summaries are under `tests/perf/passes/gates/round-2/` (`logs/`, `summary.md`); no file of round 1 under `gates/` was edited. Every figure below is copied from a summary the scripts printed from the logs (`round-2/logs/summary-*.txt`), except a few computed by hand from those summaries, each said so where it stands: the shares of (7.6) (its table's share column and the percentages of the sentence below the table), the 3.6 percent of (7.5)'s diffusion line, the sum of (7.5)'s "The nine lines together", the 13.4 percent of (7.6)'s "Whether the rounds end", the single rounds' ratios of (7.4)'s "How firm the resting rows are" and the differences of seconds in (7.7) (the figures of the controller's run in (7.4) are copied from its own summary). Each statement is marked as measured (its log named), read off the code, or not measured.

### (7.1) What was measured, where, how and when

- **Date.** 2026-12-30, PST. E4 from 08:01:37 to 08:01:57; E5 from 08:02:43 to 08:09:20; the unit suite's timing takes from 08:09:23 to 08:30:32; M1 from 08:30:41 to 08:41:43; M2 from 08:41:48 to 08:43:41.
- **Machine.** Apple M5 Max, macOS 27.3.0, Godot 4.8.stable.official (6b1d9928d), the editor binary (`debug build true`). Other projects' runs loaded the machine through the whole run: it was not quiet. The loads are uptime's 1-minute figures, written into each log before and after its take. No Godot run of this task overlapped another one of this task.
- **Trees.** Scratch copies under the session's scratchpad, `pass-gates-2/`, each filled by `git archive <commit> | tar -x` and imported with `timeout 1800 godot --headless --import --path . < /dev/null` (exit 0, no `ERROR` line; `round-2/logs/step1-import-<tree>.log`):
  - `base` = `40d9f59` (before round 1);
  - `start` = `4b7826c` (round 1's end, this round's start);
  - `head` = `662d407` (the branch's head after Task 9).
- **E5** ran in the checkout, on `662d407`, with the owner's uncommitted line in `project.godot`.
- **Commands** (every probe run carries no `-d`, `timeout 900` and `< /dev/null`; the scripts are `round-2/*.sh.txt` and `*.py.txt`):
  - E4 (`round-2/e4.sh.txt`): `bridge_probe.gd -- --parts` and `idle_probe.gd -- --parts` in `head`; `gas_probe.gd` in `head` and in `base`.
  - E5: `GODOT_SAFE_TIMEOUT=3000 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null`, then `GODOT_SAFE_TIMEOUT=900 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd < /dev/null`.
  - M1 (`round-2/m1.sh.txt 1 6`): six rounds of `bridge_probe.gd -- --parts --only=moving,layered_moving` on the three trees. Round `r` runs `base start head` rotated left by `r % 3` (round 1's final review, Minor 8), so each of the three orders ran twice: `start head base` in rounds 1 and 4, `head base start` in 2 and 5, `base start head` in 3 and 6 (`round-2/logs/step2-dry-listing.txt`; each log's first line names its round's order).
  - M2 (`round-2/m2.sh.txt 1 12`): twelve rounds, each holding `bridge_probe.gd -- --only=rest`, `idle_probe.gd` and `gas_probe.gd`, on `start` and `head`; `head` first in odd rounds, `start` first in even ones.
  - The summaries: `round-2/summarize.py.txt` (M1 and M2), `round-2/m2_parts.py.txt` (M2 by the probes' parts), `round-2/m2_table.py.txt` (M2's takes), `round-2/parts.py.txt` (each form's line, and the pour), round 1's `gates/left.py.txt` as it stands (section (7.6)), round 1's `gates/gas_norm.py.txt` as it stands (E4's gas comparison). `round-2/summarize.py.txt`, `m2_parts.py.txt` and `m2_table.py.txt` are round 1's with the round's trees; their docstrings say what changed. `parts.py.txt` is new.
- **The rule for the takes**, written before the first take (`round-2/logs/take-rules.txt`, 08:01:36): each gate's figure is the median of its rounds' takes, given with its least and greatest take; every take is in the tables; a take may be left out only if its own log shows it did not finish, never for the load. Every one of the 18 M1 takes and 72 M2 takes exited 0 with every line read: none was left out, none was retaken, and no round was added.
- **Loads.** E4 9.59 to 10.65; the unit suite (E5) 7.66 before and 8.61 after; the integration runner 8.88 before and 8.73 after; M1 5.51 to 13.68; M2 12.59 to 14.32.

### (7.2) Equality

**E4, the bridge and idle probes** (`round-2/logs/e4-bridge-parts-head.log`, `e4-idle-parts-head.log`, head `662d407`; measured). The 16 hash lines, taken as spike 1 took them (`grep -h "hash after the last tick" <the two logs> | grep -o "tick -\?[0-9]*"`, `round-2/logs/e4-hashes-head.txt`), are equal by `diff` to `tests/perf/passes/spike-1/hashes/h_base.txt`: `round-2/logs/e4-hashes.diff.txt` holds the command, its date and `diff exit 0`, and no diff line. The bridge probe prints "the two state hashes are equal" in its five scenes. Heat's line in `moving` reads "mean 67.3, max 68 chunks visited"; in the idle probe's marked row, 42.0 and 42.

**E4, the gas probe** (`round-2/logs/e4-gas-base.log`, `e4-gas-head.log`; measured). Normalised by round 1's `gates/gas_norm.py.txt` as it stands, the two logs give 34 lines each (`e4-gas-base.norm.txt`, `e4-gas-head.norm.txt`), equal: `round-2/logs/e4-gas.diff.txt` holds the command, its date and `diff exit 0`, and no diff line. Beyond the gate, the 24 gas logs of M2's takes (12 on `start`, 12 on `head`) normalise byte-equal to E4's base: 0 of 24 differ (`round-2/logs/e4-gas-m2-logs-check.txt`).

**E5** (head `662d407`; measured):

- **The unit suite.** `Total: 1148  Passed: 1148  Failed: 0`, with 0 `[FAIL]`, 0 `WARNING`, 0 `SCRIPT ERROR` and 0 `PARTIAL RUN` lines. The wrapper's last line was `godot_safe: no script error (Godot's exit status 0).` The run went from 08:02:43 to 08:09:10, 387 s. Its summary is `round-2/logs/e5-whole-suite-summary.txt`; the full log (about 740 KB) is in the plan's working folder, archived under `docs/superpowers/sdd-records/2026-12-28-pass-speed-round-2/` (`logs/task-10/e5-whole-suite-head-1.log`). The plan's brief gives 1147: the suite stands one test above the plan's count since the round's Task 4 (the ledger's ruling PS2-R20), and 1148 is the norm this run was held to.
- **The headless integration runner.** `Total: 12  Passed: 1  Failed: 0  Skipped: 11`, with 0 `WARNING` and 0 `SCRIPT ERROR` lines and the same last line of the wrapper (`round-2/logs/e5-integration-headless.log`).
- **No windowed run was owed.** No stage's text changed in the round (its Global Constraints).

### (7.3) M1: the moving tick

The figure is the bridge probe's line "the whole tick on the main thread: mean X ms" of each scene's plain pass (the first of the scene's two blocks), in ms. Logs `round-2/logs/m1-r<round>-<tree>.log`, summary `round-2/logs/summary-m1.txt` (measured). Rows are by round; the order column is the order the round ran its trees in.

| round | order | tree | load before | load after | `moving` | `layered_moving` |
|---|---|---|---|---|---|---|
| 1 | start head base | base | 9.72 | 8.82 | 110.396 | 111.018 |
| 1 | start head base | start | 7.61 | 8.00 | 57.989 | 58.780 |
| 1 | start head base | head | 8.00 | 9.72 | 29.839 | 30.015 |
| 2 | head base start | base | 8.81 | 7.89 | 117.269 | 116.080 |
| 2 | head base start | start | 7.89 | 7.38 | 57.106 | 51.401 |
| 2 | head base start | head | 8.82 | 8.81 | 28.952 | 28.227 |
| 3 | base start head | base | 7.38 | 6.71 | 101.394 | 107.995 |
| 3 | base start head | start | 6.71 | 5.51 | 59.463 | 57.661 |
| 3 | base start head | head | 5.51 | 5.71 | 29.250 | 30.884 |
| 4 | start head base | base | 6.07 | 8.98 | 112.818 | 121.981 |
| 4 | start head base | start | 5.71 | 6.15 | 59.302 | 63.615 |
| 4 | start head base | head | 6.15 | 6.07 | 32.538 | 30.643 |
| 5 | head base start | base | 8.37 | 9.77 | 115.934 | 149.793 |
| 5 | head base start | start | 9.77 | 12.23 | 80.273 | 80.275 |
| 5 | head base start | head | 8.98 | 8.37 | 33.386 | 35.235 |
| 6 | base start head | base | 12.23 | 13.68 | 154.368 | 169.666 |
| 6 | base start head | start | 13.68 | 13.10 | 92.419 | 93.323 |
| 6 | base start head | head | 13.10 | 13.31 | 47.277 | 45.576 |

| scene | base median (least to greatest) | start median | head median | head/start (at most 0.60) | head/base (at most 0.35) |
|---|---|---|---|---|---|
| `moving` | 114.376 (101.394 to 154.368) | 59.383 (57.106 to 92.419) | 31.188 (28.952 to 47.277) | **0.5252** PASS | **0.2727** PASS |
| `layered_moving` | 119.030 (107.995 to 169.666) | 61.198 (51.401 to 93.323) | 30.764 (28.227 to 45.576) | **0.5027** PASS | **0.2585** PASS |

- The start against the base, in the same takes: 0.5192 in `moving` and 0.5141 in `layered_moving` (round 1's gate run, head `4cfd9c9` against the base, gave 0.5426 and 0.5153 by means, section (3); `4b7826c`, round 1's end, stands six commits after `4cfd9c9`).
- Rounds 5 and 6 ran while the load rose (8.37 to 13.68); every tree's slowest take is in them. They stay in the medians by the rule above; the rotation puts each tree first, second and third once in rounds 1 to 3 and again in rounds 4 to 6.
- **Heat's line, `moving`** (the timed pass, measured): "mean 67.3, max 68 chunks visited" on `start` and on `head` in each of the six takes; 99.6 and 100 on `base`. Every take's plain and timed hashes are the scene's E4 hash, and every take prints "the two state hashes are equal" (`summary-m1.txt`).

### (7.4) M2: the resting ticks and the gas probe

Figures in ms, the rows as in section (4): the bridge probe's `rest` scene, the whole tick's mean; the idle probe's unmarked row, the whole tick's mean; the gas probe's pour and puff, the first tick's total. Twelve rounds, head `662d407`, start `4b7826c`. Logs `round-2/logs/m2-<rest|idle|gas>-r<round>-<tree>.log`, summary `round-2/logs/summary-m2.txt`, every take with its loads in `round-2/logs/summary-m2-table.md` (measured).

| row | start median (least to greatest) | head median (least to greatest) | ratio head/start | gate at most 1.10 |
|---|---|---|---|---|
| bridge `rest` | 1.200 (0.897 to 1.359) | 1.161 (0.947 to 1.408) | **0.9683** | PASS |
| idle, unmarked | 1.102 (0.853 to 1.327) | 0.990 (0.787 to 1.288) | **0.8988** | PASS |
| gas pour, tick 1 | 34.377 (25.451 to 43.672) | 24.024 (18.189 to 29.968) | **0.6988** | PASS |
| gas puff, tick 1 | 32.004 (23.849 to 41.582) | 20.379 (15.315 to 24.787) | **0.6368** | PASS |

- **By the probes' parts** (`round-2/logs/summary-m2-parts.txt`, medians of the same takes; measured): in `rest` the powder pass reads 0.696 on `start` and 0.663 on `head`, every other part within 0.006 ms; in idle the powder pass reads 0.696 and 0.601, heat 0.263 and 0.251, every other part within 0.006 ms. The gas probe's idle scene (not an M2 row) reads 1.093 and 1.073.
- **The spread.** At M2's loads (12.59 to 14.32) the resting takes spread from 0.79 to 1.41 ms over the two rows and the two trees, and the twelve takes of a tree overlap the other tree's. Round 1's M2 read 0.750 and 0.791 ms in `rest` at loads of 12.60 to 13.84 (section (4)); the two runs were on other days and their milliseconds are not compared here, only the ratios within each run.
- **How firm the resting rows are.** Taken round by round (each round's head take over its start take, computed by hand from `round-2/logs/summary-m2-table.md`), 3 of the 12 rounds of `rest` read above 1.10 on their own (round 1 1.112, round 5 1.135, round 7 1.138), and 1 of the 12 of idle (round 7 1.143). The gate is on the medians, and its result stands as above.
- **The controller's run of the resting scene on a quiet machine** (`tests/perf/passes/gates/round-2/controller-rest-trio/summary.txt`; the controller's evidence run, beside gate M2 and not a gate's run). The bridge probe's `rest` scene (`-- --only=rest`, no `-d`) on three trees in turn, `4cfd9c9` (the head of round 1's gates), `4b7826c` (this round's start) and `662d407` (this round's head), twelve rounds with the trees' order rotated every round, on 2026-12-30 from 08:58 to 09:01, at loads of 4.07 to 4.71 (72 readings). The medians of the twelve rounds: 0.6570 ms on `4cfd9c9`, 0.6555 on the start and 0.6325 on the head; the ratio of the medians head/start 0.9649 (start/`4cfd9c9` 0.9977); the single rounds' head/start from 0.9316 to 1.0265, none above 1.10; every take's state hash behind its last tick the same.

### (7.5) Each form's own part, before and after

**In `moving`** (`round-2/logs/summary-parts-moving.txt`, by `round-2/parts.py.txt` from M1's six takes on `start` and on `head`; medians in ms, with the share of the same pass's whole tick; measured). The build, the apply and the powder pass are the plain pass's lines, whose whole tick is 59.383 on `start` and 31.188 on `head`; the rest are the timed pass's lines (the probe's "heat by its parts", "powder by its parts" and "gas by its steps"), whose whole tick is 59.110 and 30.824. The spike's figure is the saving spike 2 measured in its steady rounds on its own trees (design section 15's table), for comparison only.

| form | the probe's line | `start` | `head` | head less start | spike 2's saving |
|---|---|---|---|---|---|
| F1 the build | "the bridge's build alone" | 15.627 (26.3 %) | 7.657 (24.6 %) | -7.970 | 8.4 |
| F2 advection's listing and rise | gas: "advection" | 9.095 (15.4 %) | 5.202 (16.9 %) | -3.893 | 4.0 |
| F3 heat's pairs' walk | heat: "the pairs' walk" | 8.331 (14.1 %) | 3.782 (12.3 %) | -4.548 | 4.8 |
| F4 links | gas: "links" | 3.397 (5.7 %) | 0.631 (2.0 %) | -2.766 | 2.8 |
| F4 pooling | gas: "pooling" | 3.952 (6.7 %) | 2.655 (8.6 %) | -1.296 | 1.4 |
| F5 the apply | "the bridge's apply" | 4.148 (7.0 %) | 1.622 (5.2 %) | -2.526 | 2.6 |
| F6 the bodies' flood fill | gas: "the snapshot" | 6.257 (10.6 %) | 5.107 (16.6 %) | -1.150 | 1.4 |
| F7 the touched cells' refresh | gas: "the touched cells' refresh" | 2.683 (4.5 %) | 0.752 (2.4 %) | -1.931 | 2.0 |
| F8 diffusion's walk | gas: "diffusion" | 3.417 (5.8 %) | 1.266 (4.1 %) | -2.150 | 1.0 |
| F9 the powder pass's fall and roll | powder: "the vertical phase" | 0.261 (0.4 %) | 0.283 (0.9 %) | +0.022 | 3.7, in a scene with powder in the pool |
| F9 | powder: "the diagonal phase" | 0.215 (0.4 %) | 0.187 (0.6 %) | -0.028 | |
| F9 | "powder" (the plain pass) | 0.516 (0.9 %) | 0.518 (1.7 %) | +0.002 | |

- **Lines a form shares with work it did not change** (read off the code and the probe's line names). F2's line is the whole of advection, its ten substeps over the live segments included, which no form changed. F6's line is the whole snapshot: the refresh of the written cells by `refresh_list` and the bodies' rebuild, of which F6 changed the flood fill alone. F1's line is the whole build, the bridge's displacement in it (`LiquidBridge.build` calls `_displace`, which calls `GasDisplacement.run`). F5's line is the whole apply. F9's lines are the powder pass's two phases. No probe prints a form's own statements apart from the rest of its line, so the differences above are the line's, not the form's alone; no split of a line was estimated.
- **Diffusion (F8) on the head** (D1 asked for this sentence on its own): diffusion's line went from 3.417 ms on `start` to 1.266 ms on `head` in `moving`, 2.150 ms less, 3.6 percent of the start's timed tick (59.110 ms; the percentage computed by hand); in `layered_moving` from 3.546 to 1.276 ms, 2.271 ms less (`round-2/logs/summary-parts-layered_moving.txt`). Measured.
- **The powder pass (F9).** The moving scenes hold no powder (the timed pass reads "mean 0.0, max 0 cells of them hold powder"). In `moving` its lines move by 0.03 ms or less either way (the table above). In `layered_moving` the vertical phase reads 0.286 on `start` and 0.270 on `head`, the diagonal phase 0.236 and 0.185, and the plain pass's powder line 0.528 and 0.499 (`round-2/logs/summary-parts-layered_moving.txt`); the lines do not say why the diagonal phase reads 0.05 ms less there. Where powder moves, in the gas probe's pour (`round-2/logs/summary-parts-pour.txt`, by `round-2/parts.py.txt pour` from M2's twelve gas takes on each tree; measured): the first tick's total 34.377 ms on `start` and 24.024 on `head`; its gas line 16.510 and 10.338; the tick less its gas line 17.867 and 13.783, 4.083 ms less. That remainder holds the powder pass with heat (F3 changed heat's walk), the handoffs and the sleep flags: the gas probe prints no line of the powder pass alone, so the powder pass's own part in the pour was not measured. Section (8) gives the powder pass's own line since, the form against its reference, in two scenes that paint sand, a pour of its own among them (`gates/paint-probe/summary.txt`).
- **The nine lines together.** The differences of the nine forms' lines in the table (F9 by its plain line) add to -28.23 ms (the sum computed by hand); the whole tick's difference is -28.194 ms in the plain pass and -28.286 ms in the timed pass. This is arithmetic on the medians above, not a run of its own. Medians do not add: a sum of differences of medians is not the difference of the medians of a sum, and the nine lines mix the plain pass's (the build, the apply, powder) with the timed pass's, so the nearness of -28.23 to the whole tick's difference is not a measurement that the nine forms are the whole saving. What was measured is the whole tick and each line on its own.
- **`layered_moving`** gives the same picture (`round-2/logs/summary-parts-layered_moving.txt`): the build 16.143 to 7.534, advection 9.438 to 5.162, the pairs' walk 8.689 to 3.781, links 3.556 to 0.603, pooling 4.090 to 2.579, the apply 4.349 to 1.597, the snapshot 6.456 to 5.007, the touched cells' refresh 2.827 to 0.746, diffusion 3.546 to 1.276 ms.

**F1, the build and the displacement: what the lines show net, and what they do not.**

- **Measured.** The build's line in `moving` went from 15.627 to 7.657 ms (-7.970); in `layered_moving` from 16.143 to 7.534 ms (-8.610). The bridge's displacement runs inside that line, so the figure is the net of everything F1 changed in the build together.
- **Read off the code (not timed on its own).** Four costs F1 adds on some cells or calls, named by the reviews of the round's Tasks 8 and 9:
  1. `GasDisplacement.run` makes two arrays of `world.cell_count` (`in_blob` and `dist`) at every call (`src/cells/gas_displacement.gd`).
  2. The build's loop scans a cell's merge slots before it chooses its path, and a cell that goes by the general functions has them scanned again by `_enter_slots`.
  3. `_fine_tables()` runs at the head of every `_drop_and_list` that walks its list and of every `_form_set_energy` (a loop over the props' substances).
  4. The drop's walk sums the fine masses of a wall cell before it hands the cell to `_drop_liquid`.
- **Not measured.** No probe's line shows any of these four apart from the rest of the build (or, for the third, the apply): the parts do not tell these costs apart. Their net with the rest of F1 is the -7.970 ms above.
- **The paint's displacement** (`CellTick._displace_blob_gas`, which runs `GasDisplacement.run` over a powder paint's blob): **no run measured it.** Read off the code: the bridge and idle probes hand readbacks and paint nothing; the gas probe lays its pour's sand by hand (`_paint_sand_blob`), not through `apply_inputs`, and its puff paints steam, which `CellTick` puts in no blob (only powder paint events form one). So what F1's two arrays of the world's size cost or save where the paint runs the displacement is not known from any run. Section (8) measures the paint's displacement since, the product against its reference, over the blobs of two scenes that paint sand (`gates/paint-probe/summary.txt`).

### (7.6) What is left and what it is made of

The head's `moving` tick, the means of M1's six head takes (round 1's `gates/left.py.txt` as it stands, `round-2/logs/summary-left-moving.txt`; measured), in ms; the table's totals are the plain pass's lines and its parts ("of it") the timed pass's, as the script's docstring says. The means hold round 6's take at load 13 (47.277 ms), so the whole tick's mean, 33.540, is above its median, 31.188. The shares are computed by hand: each divides a line's mean by the plain pass's mean whole tick, 33.540 ms, for the totals (the plain pass's lines) and for the parts alike (the timed pass's lines, whose own whole tick's mean is 33.144 ms over the same six takes, `round-2/logs/m1-r<round>-head.log`); the base is the plain tick's mean.

| part | mean | share | of it |
|---|---|---|---|
| the whole tick | 33.540 | | |
| gas | 17.597 | 52.5 % | advection 5.587; the snapshot 5.483 (the bodies rebuilt in 100 of 100 ticks); pooling 2.845; diffusion 1.367; the touched cells' refresh 0.805; links 0.669; the trap 0.484; the sky 0.155 |
| the bridge's build | 8.248 | 24.6 % | |
| heat | 4.555 | 13.6 % | the pairs' walk 4.043 (67.3 chunks a tick); the fluxes applied 0.305; the boundary 0.155 |
| the bridge's apply | 1.745 | 5.2 % | |
| the handoffs | 0.726 | 2.2 % | |
| powder | 0.550 | 1.6 % | |
| the sleep flags | 0.102 | 0.3 % | |

The largest single parts are the bridge's build (8.248, 24.6 percent of the tick), advection (5.587, 16.7 percent), the snapshot (5.483, 16.3 percent), heat's pairs' walk (4.043, 12.1 percent) and pooling (2.845, 8.5 percent), each percentage computed by hand on the plain tick's mean, 33.540 ms.

**Named and left, each measured by no spike** (design section 15, "What is not admitted"):

- **Round 1's Minor 9, the powder pass returning at its head when no chunk is active.** Not built and not timed. What bounds it, measured: the powder pass's line at rest on the head, 0.663 ms of the `rest` tick's 1.161 and 0.601 ms of the idle row's 0.990 (M2's medians, `round-2/logs/summary-m2-parts.txt`); in the moving tick, 0.550 ms (1.6 percent).
- **Round 1's Minor 12, `PowderPass._find_holders`' carry walk during a pour.** Not built and not timed. No probe prints the search alone; in the gas probe's pour it is inside the tick less its gas line (13.783 ms on the head, section (7.5)).
- **The second half of one text for `refresh_list` (`refresh_cell` as a list of one).** Not built and not timed. Read off the code: `refresh_cell` is called by `GasField.refresh_all` (a new world or a load) and by advection's exchange path (`GasAdvection._advance`), so in the moving tick its cost sits inside advection's line; spike 2's section 4 gives the exchange path as rare, 2.5 a tick in spike 1's count.
- **Spike 2's section 4, the items it did not build:** a cached listing for advection (spike 2's bound: the listing's 1.8 ms after its candidate 2, on its own tree), the displacement's moves in place (a moves' phase of 5.0 ms in an interim run, transcribed from the console), and advection's substeps (5.7 of 7.5 ms on its tree). None was built or timed as a speed-up by any spike; the bounds are spike 2's, on its trees, not measured on the head.

**Whether the rounds end** (design section 9: "The rounds end when a round's best candidate saves under 2 percent of the tick, or when the spike shows that what is left is work the laws ask for"). **Neither condition holds.**

- The first: this round's best form, F1, saved 7.970 ms of the start's 59.383 ms tick, 13.4 percent (the two figures measured, section (7.5); the percentage computed by hand). No candidate for a further round has been measured on the head, and the largest part left, the bridge's build, is 24.6 percent of the head's tick (section (7.6)).
- The second: no spike has run on the head. Spike 2, on its own combined tree, read what it left as "mostly the cost of GDScript walking the cells the rules ask it to walk" (its section 5). But its section 4 names result-identical items it did not measure, so it did not show that what is left is work the laws ask for.

This record therefore does not say that the rounds end. Whether a further round is made, and with which spike, is the controller's and the owner's to decide under section 9; this record decides no further work.

**Added 2026-12-30: spike 3 ran on the merged code** (`spike-3/README.md`, the owner's word of that day). Nine result-identical candidates together took the `moving` tick from 25.855 to 22.918 ms (11.4 percent), the resting tick from 0.586 to 0.092 ms and the awake tick of a painted sand block from 14.836 to 10.763 ms, headless at load 1.6 to 2.5, with the sixteen hashes equal and the unit suite at 1150 of 1150. By its reading neither end condition holds before such a round, and after it the first holds at its edge. Nothing of it is built; whether a third round is made is the owner's to say after the playtest of 2027-01-03.

### (7.7) The unit suite's times (not gates)

Owed since the round's Task 1, whose soak grew a third tick in every scene. Each take ran through the wrapper of the tree it ran in, one at a time, in this order. The figures are copied into `round-2/logs/unit-suite-times.txt`; the logs are in the plan's working folder, archived under `docs/superpowers/sdd-records/2026-12-28-pass-speed-round-2/` (`logs/task-10/`). Measured.

| order | take | tree | seconds | load before, after | total |
|---|---|---|---|---|---|
| 1 | the whole suite (E5's run) | head, the checkout | 387 | 7.66, 8.61 | 1148 |
| 2 | the whole suite | start, `pass-gates-2/start` | 314 | 8.73, 7.62 | 1121 |
| 3 | the whole suite | head, the checkout | 410 | 7.57, 9.17 | 1148 |
| 4 | the soak alone | start | 87 | 8.46, 6.05 | 10 |
| 5 | the soak alone | head | 186 | 6.05, 15.42 | 12 |
| 6 | the soak alone | start | 116 | 15.42, 11.47 | 10 |
| 7 | the soak alone | head | 141 | 11.47, 8.25 | 12 |

**The load.** The machine was not quiet: other projects' runs held the 1-minute load at 7.57 to 9.17 over the three whole-suite takes. In the soak takes it ranged from 6.05 to 15.42, and it rose from 6 to 15 during take 5.

**What the takes show.**

- At those loads the head's whole suite took 387 and 410 s, before and behind the start's 314 s: 73 and 96 s more (the differences computed by hand).
- Both head takes are under the plan's mark of 8 min 30 s (510 s).
- The soak alone took 87 and 116 s on the start against 186 and 141 s on the head. The head's soak has two scenes more (12 tests against 10, `soak_twin_pour` among them) and a third tick in every scene.
- The round's Task 9 read 791 s for its run of record at loads of 20 to 25. These takes, at loads of 7.57 to 9.17, read about half of that. That the 791 s was the machine's, as the controller ruled, is inferred from this and not measured: the inference rests on three takes at these loads, and no take was made at loads of 20 to 25 (below).

**What they do not show.**

- They do not show how the head's suite runs at loads of 20 to 25 today.
- They do not show which of the head's 27 further tests, or which part of the soak's third tick, takes the difference. The soak's two pairs of takes differ by 99 s and 25 s, at loads that moved during them.
- Each tree's whole suite was timed only once or twice, so these are not figures of a gate.

## (8) The paint probe: the powder form F9 and the paint's displacement, each against its reference

Written by the hygiene plan's Task 4 (`docs/superpowers/plans/2026-12-30-pass-speed-hygiene.md`; round 2's final review, M6). It gives the two figures section (7.5) says no run gave: the powder pass's form F9 in a scene that holds powder, and the paint's displacement (`CellTick._displace_blob_gas`, which runs `GasDisplacement.run` over a powder paint's blob). Every figure below is copied from `gates/paint-probe/summary.txt`, which `gates/paint-probe/summarize.py.txt` printed from the run of record's three logs, `gates/paint-probe/run-1.log`, `run-2.log` and `run-3.log`, or, where a statement names a run log, from that log, save the spreads and the shares of the tick, which are computed by hand from `summary.txt` and marked so where they stand; a figure is the median of the three runs unless it says otherwise. Each statement is measured (its log named) or read off the code (said so).

### (8.1) What the probe is and how it was run

- **The probe** (`tests/perf/passes/paint_probe.gd`; read off the code). The sandbox's 96x72 iron vessel full of air at ambient, no solver (`PassSpeedHelpers.vessel_tick`), sand painted by powder paint events through `CellTick.apply_inputs`, each scene laid by one function (`_lay`) for every take. Two scenes, the modes `stroke` and `pour` of the sand block probe kept under `docs/superpowers/sdd-records/2026-12-28-pass-speed-round-2/sand-block/`: `stroke`, the lowest 12 rows of open cells (499 cells) painted two 3x3 blobs a tick from the floor up, 34 paint ticks, 200 ticks in all; `pour`, a 3x3 blob at (48, 30) in each of the first 80 ticks, 120 ticks in all. A scene is run four times, each from a scene laid anew: with the forms (the tick as built), with the references (`PassSpeedHelpers.set_references`: the heat, powder and gas passes of round 2's start, round 1's rules on), with the forms, with the references; the first take of each is warm-up and its figures are not printed. The figures are `CellTick.timings_us`'s means over the ticks that apply paint and over the ticks after them; "the whole tick" is its `total`, which leaves out the inputs' time, the paint and its displacement included (`CellTick.run_tick` keeps the inputs out of every figure of `timings_us`; read off the code).
- **The paint's displacement** (read off the code). Before each paint tick of the forms' warm-up take the world is copied and the tick's blob listed by the paint's rule; behind the tick the listed blob is held to the cells the tick's input log entered with a figure above 0. `GasDisplacement.run` (the product) and `ReferenceGasDisplacement.run` (round 2's start) then run over every blob of the scene, each on a fresh copy of its world with a fresh sleeper, with the paint's arguments, thirty turns each in turn, each run timed alone; behind each reference run the two worlds left are compared array by array and the two sleepers flag by flag.
- **What a line holds** (read off the code). `ReferencePowderPass` overrides `_fall_column` and `_roll_pair` alone (with the two helpers they call), so the powder pass's line differs between the two runs by F9 alone: the holders' search, the rest rule and the settle are the product's in both. The whole tick's ratio holds every form of the heat, powder and gas passes together (F2, F3, F4's links and pooling, F6, F7, F8 and F9), not F9's.
- **The run of record.** 2026-12-30, from 19:06:37 to 19:08:02 PST, in the checkout on commit `5d31c4c` with the probe as this section's commit holds it (uncommitted when run), Apple M5 Max, macOS 27.3.0, Godot 4.8.stable.official (6b1d9928d), the editor binary (`debug build true`). Three runs in turn by `gates/paint-probe/run.sh.txt 1 3`, each `timeout 900 godot --path . --headless --script tests/perf/passes/paint_probe.gd < /dev/null`, no `-d`, one Godot process at a time, uptime written before and after each in its log. The loads (uptime's 1-minute figure): 2.51 and 2.40 (run 1), 2.40 and 2.54 (run 2), 2.54 and 2.11 (run 3). No run was above 8 and none was taken again. Each exited 0.
- **Equality** (measured, every run). The four takes of a scene left equal states in each of the three runs: `stroke` -1100131243989461843, `pour` 2650561245057032214, forms and references alike, and the probe's line "the two state hashes are equal" in both scenes. The displacement's worlds left were equal word for word in every pair (1 020 pairs a run in `stroke`, 2 400 in `pour`) (`run-1.log` to `run-3.log`, the line "equal word for word in every one of the ... pairs"), and none of the listed blobs differed from the tick's input log. That the equality line can fail was shown in a scratch copy of the tree with one statement of `PowderPass._fall_column` changed (its cells walked top down): the probe printed `HASHES DIFFER` and no ratio in both scenes (the hygiene plan's working folder, archived under `docs/superpowers/sdd-records/2026-12-30-pass-speed-hygiene/`: `logs/task-4/step3-mutation.log`). That the displacement's line can fail was shown in a scratch copy of the head `a22563e` with one statement of `GasDisplacement.run` changed (the share formed over one target more): in `pour` the probe printed `WORLDS DIFFER in 2400 of 2400 pairs` and no displacement ratio, while the scene's state hashes stayed equal to one another, the paint running the product's displacement under the forms and under the references alike, so the scene's line says nothing of the displacement (`logs/final-review/displacement-mutation.log`).

### (8.2) The powder pass and the whole tick, forms against references

In ms, the medians of the three runs; the ratio is the median of the three runs' own ratios (each run's forms mean over its references mean), forms over references (`gates/paint-probe/summary.txt`; measured).

| scene | ticks | powder, forms | powder, references | powder ratio | whole tick, forms | whole tick, references | whole tick ratio |
|---|---|---|---|---|---|---|---|
| `stroke`, the paint ticks | 34 | 3.355 | 4.327 | **0.7798** | 12.840 | 22.101 | 0.5828 |
| `stroke`, the ticks after | 166 | 6.493 | 8.102 | **0.8039** | 17.764 | 27.693 | 0.6438 |
| `pour`, the paint ticks | 80 | 3.911 | 5.101 | **0.7667** | 14.018 | 24.194 | 0.5784 |
| `pour`, the ticks after | 40 | 4.593 | 5.686 | **0.8049** | 11.294 | 17.660 | 0.6383 |

- **The spread.** The three runs' powder ratios: `stroke` 0.7670 to 0.7866 over the paint ticks and 0.7970 to 0.8171 after; `pour` 0.7601 to 0.7689 and 0.8045 to 0.8113. A line's milliseconds move by at most 3.3 percent from run to run (the references' powder line over `stroke`'s paint ticks, 4.234 to 4.375 ms; computed by hand from `summary.txt`'s run columns).
- **What the pass walked** (`run-1.log`, the same lines in all three logs and in both runs of a take; measured). `stroke`: over the paint ticks a mean of 54.0 chunks active (at most 108), 225.7 cells of them holding powder (at most 476); after them 64.0 chunks and 476.0 cells in every tick: the painted block stays awake through the 166 ticks. `pour`: 58.5 chunks (at most 108) and 197.8 cells (at most 323) over the paint ticks, 37.2 (at most 62) and 306.1 (at most 323) after them. In `stroke` 476 of the 499 cells took sand: the other 23 had no room when their stroke came (their events applied 0, and the blob takes a cell with room alone); what filled them was not traced.
- **Gas and heat** (`summary.txt`, medians; measured): gas 8.218 against 14.791 ms over `stroke`'s paint ticks and 9.629 against 15.998 after; heat 1.192 against 2.861 and 1.567 against 3.472; in `pour` gas 8.843 against 16.173 and 5.913 against 10.297, heat 1.190 against 2.867 and 0.731 against 1.603.

### (8.3) The paint's displacement, the product against its reference

Microseconds a blob, the mean over thirty turns of every blob of the scene, the medians of the three runs; the ratio is the median of the three runs' own ratios, product over reference (`gates/paint-probe/summary.txt`; measured).

| scene | blobs | cells in them | `GasDisplacement.run` | `ReferenceGasDisplacement.run` | ratio |
|---|---|---|---|---|---|
| `stroke` | 34 | 476 | 81.5 | 128.7 | **0.6338** |
| `pour` | 80 | 323 | 37.1 | 47.5 | **0.7828** |

- **The spread.** The three runs' ratios: `stroke` 0.6337 to 0.6418, `pour` 0.7495 to 0.7832; a form's microseconds a blob move by at most 5.1 percent from run to run (the product in `pour`, 35.6 to 37.4 us; computed by hand).
- **Where it stands in the tick** (computed by hand from the medians above): one blob a paint tick, so the product's 81.5 us is 0.6 percent of `stroke`'s paint tick (12.840 ms) and its 37.1 us 0.3 percent of `pour`'s (14.018 ms). The tick's figure is its `total`, which leaves out the inputs' time and so the displacement itself: each share is of the tick without the inputs.
- **F1's two arrays** (section (7.5), the first cost read off the code). The product makes two arrays of `world.cell_count` at every call; over these blobs it is faster than its reference whole. The probe times each run whole, so the arrays' own part is not split from the rest of the run.
- **Beside it, not compared.** Spike 3 timed the same law in the same `stroke` scene on its own tree and in its own run, 84.3 us against 132.1 us a run (`spike-3/README.md`); the two runs are not compared here.

### (8.4) What the probe does not show

- The powder ratio is the pass's whole line; F9's own statements are not timed apart from the rest of its two walks.
- The references are round 2's start (round 1's rules on), not the base `40d9f59`.
- One machine, one day, loads of 2.11 to 2.54. Milliseconds move by some percent between runs on this machine; the figures that count are the ratios of takes made in turn inside one process.
- The takes' order is the same in every run (forms, references, forms, references; in the displacement the product's turn before the reference's): an effect of the order is not ruled out.
