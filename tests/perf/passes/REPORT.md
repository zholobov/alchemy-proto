# The passes' speed work (W1 to W5): the gates and the record

The record of the plan `docs/superpowers/plans/2026-12-28-pass-speed.md`, Task 7, under the design `docs/superpowers/specs/2026-12-28-pass-speed-design.md` (section 7). Its gates: E4 (the probes' equality), E5 (the unit suite and the integration runner), M1 (the moving tick at most 0.60 of the base's) and M2 (the resting and gas ticks no slower, at most 1.10). Every gate passed on the run of record, the second run, on `4cfd9c9`. The first run, on `60c4142`, missed M2 in two rows; section (5) tells it.

The logs, the scripts as run and their summaries are under `tests/perf/passes/gates/` (`logs/` for the second run, `logs/first-run-60c4142/` for the first). The figures below are copied from the summaries the scripts printed from the logs (`logs/summary-*.txt`).

Section (7) is the record of round 2 (the forms F1 to F9, design section 15), with its own gates, scripts and logs under `gates/round-2/`. Section (8) is the paint probe's record (the hygiene plan's Task 4: the powder form F9 and the paint's displacement, each against its reference), with its scripts and logs under `gates/paint-probe/`. Section (9) is the record of round 3 (the rules W6 to W10 and the forms F10 to F12, design section 16), with its own gates, scripts and logs under `gates/round-3/`: its equality gates are green, and its timing gates have runs of record on a quiet machine (2027-01-01), each within its bound; the first session, on a loaded machine, stays as the earlier, indicative reading.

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

## (9) Round 3: the rules W6 to W10 and the forms F10 to F12

The record of round 3's plan (`docs/superpowers/plans/2026-12-31-pass-speed-round-3.md`, Task 10), under the design's section 16. Its gates (design section 16.10): E4, the probes' equality (the sixteen hash lines, the gas probe's lines and, new for this round since F12 acts only where powder is, the paint probe's lines); E5, the unit suite and the headless integration runner; M1, the moving tick at most 0.92 of the round's start in `moving` and in `layered_moving`, the head over the base recorded with no bound; M4, the bridge probe's `rest` tick at most 0.35 of the start's and the idle pool's tick with no chunk marked at most 0.30; M5, the awake sand block's tick (the paint probe's `stroke`, the ticks after the paint) at most 0.83 and its powder pass's line at most 0.67; M2, no slower elsewhere: the gas probe's pour and puff and the idle row marked every tick, each at most 1.10. **E4 and E5 are green. The timing gates have their runs of record, made in the night to 2027-01-01 on a quiet machine (a one-minute load under 3 before every take of record), and the summary reads each of the nine figures "within the bound"** (`logs/summary.txt`): M1 0.8891 in `moving` and 0.8878 in `layered_moving` against at most 0.92; M4 0.1581 and 0.1007 against at most 0.35 and 0.30; M5 0.7659 and 0.5614 against at most 0.83 and 0.67; M2 0.7304, 0.7988 and 0.8474 against at most 1.10. How they were taken, and which attempts were set aside, is the controller's account `logs/record.txt`: read it before any figure. The first full session, on 2026-12-31 on a loaded machine (load 6.02 to 9.87 before and behind its takes; the ledger's ruling PS3-R20), read every ratio inside its bound too, and its summary printed every one as INDICATIVE; it stays in the record as the earlier, indicative reading, beside each figure of record. A finding of that session on the bridge's lines, which read more on the head though the round changed no file of the bridge, is told in (9.10) with what the night's takes read of them. The scripts, their README and the logs are under `tests/perf/passes/gates/round-3/`: the account of the runs of record `logs/record.txt`, their summary `logs/summary.txt` and their takes in `logs/` itself (`m1-*`, `m4-*`, `m5-*`, `m2-*`); the night's whole session `logs/session-2027-01-01/` (`run.out`, `watcher.out`, the 150 takes' logs, `summary.txt` and `parts-summary.txt`); every attempt of M4, M5 and M2 `logs/gates-2027-01-01/`; the takes on each commit of the round `logs/commits-2027-01-01/` (with the watchers' scripts); the loaded session's account `logs/session.txt` and its logs `logs/loaded-session/` (`run.out`, the 150 takes' logs, `summary.txt` and `parts-summary.txt`); E4's and E5's logs `logs/e4-*` and `logs/e5-*`; no file of round 1 or round 2 under `gates/` was edited. Every figure of a gate below is copied from `logs/summary.txt` (printed by `summarize.py.txt`; M1, M2, M4, M5), and the loaded session's reading beside it from `logs/loaded-session/summary.txt`; the parts' figures of (9.8) and (9.11) and the night's bridge lines of (9.10) from `logs/session-2027-01-01/parts-summary.txt` (printed by `parts.py.txt`); the takes on each commit from `logs/commits-2027-01-01/summary.txt`; the loaded session's bridge lines of (9.10) from `logs/loaded-session/parts-summary.txt`; anything else from the log or file named where it stands. A few are computed by hand, each marked "derived" with its operands where it stands: the gas and heat medians of M5's takes of record and the shares of the sand block's tick ((9.6), (9.11)), the count of the takes of record ((9.1)), and the percentages of the loaded session's bridge lines ((9.10)). Each statement is measured (its file named), read off the code or the design, or not measured.

### (9.1) What was measured, where, how and when

- **Date.** PST. On 2026-12-31: gate E4 on the head from 14:21:59 to 14:24:53 (the first line of `logs/e4-bridge-parts-head.log` and the date lines of `logs/e4-*.diff.txt`); the whole unit suite on the merged branch from 14:26:00 to 14:35:10 (its log's head and last lines); the loaded timing session from 16:38:01 to 16:51:10 (`logs/loaded-session/run.out`'s first line and its `session end` line); Task 8's E5 on `2821b2e8` from 10:56:18 to 11:02:34 (`logs/e5-whole-suite-summary.txt`) and its integration runner at 11:03:41 (`logs/e5-integration-headless.log`); the headless integration runner again, on the merged branch at `4e005933`, from 17:04:02 to 17:04:04 (the date lines of its log, `logs/merged-base/integration-headless.log` in the packed archive); after the merge, the windowed integration runner on `82e6e341`, from 22:07:09 to 22:24:56 ((9.3)). In the night to 2027-01-01, the runs of record (`logs/record.txt`): the night's session from 04:34:21 to 04:46:17, its first part M1's 18 takes, which ended at 04:38:01 (`logs/session-2027-01-01/run.out`); the takes on each commit from 04:46:17 to 04:58:26 (`logs/commits-2027-01-01/run.out`); M4's attempt of record from 05:20:22 to 05:20:58, M5's from 07:22:04 to 07:25:42 and M2's from 07:28:42 to 07:29:19 (`logs/gates-2027-01-01/watcher.out`).
- **Machine.** Apple M5 Max, macOS 27.3.0, Godot 4.8.stable.official (6b1d9928d), the editor binary (`debug build true`): each take's log prints "Godot Engine v4.8.stable.official.6b1d9928d" and the probe's line "Godot 4.8-stable (official) | debug build true | macOS 27.3.0 | Apple M5 Max". Other projects' Godot runs loaded the machine all day on 2026-12-31 and through the night; they were not these sessions' to stop, and the watchers that waited for a quiet reading signalled nothing (`logs/session.txt`, `logs/record.txt`). No run of these sessions overlapped another of their runs. `~/Library/Logs/DiagnosticReports/` held three Godot reports before the watchers and the same three after them (`logs/record.txt`).
- **Trees.** Scratch copies under the session's scratch folder, each made by `git archive --add-virtual-file=TREE_COMMIT:<commit> <commit> | tar -x` and imported before its first run (the README, "The trees"; `logs/session.txt`):
  - `base` = `40d9f59` (before the pass-speed work; M1 alone);
  - `start` = `0a534e6` (the round's start);
  - `head` = `3e352c14` (the whole-branch review's fix wave).
  `run.out` prints each tree's full commit at its head, and each summary's commit check read one commit a tree over all its takes: "base 40d9f59a; start 0a534e6c; head 3e352c14". The runs of record ran on the same three trees (`logs/record.txt`, `logs/summary.txt`).
- **The timed head stands for the branch's head.** Behind `3e352c14` the branch holds `cb17ae5d` (E4's logs on `3e352c14`), `84a3a184` (the base `940a540` merged in: the entry terms hygiene plan's tests and documents) and `06b6872a` (the session's logs, its account, `session.sh.txt` and the README's line). Run for this record: `git diff --stat 3e352c14 06b6872a -- src data` prints nothing, and the same command over `tests/perf` names files under `tests/perf/passes/gates/round-3/` alone. The controller compared the head tree's `src` and its probes under `tests/perf` with those of the pushed head (`experiment/blocky-grid` at `1372637a`) by `diff -r` on 2026-12-31: byte-equal; the commits behind `3e352c14` change documents, logs and the gates' scripts alone (`logs/record.txt`).
- **E5** ran in the worktree: Task 8's on `2821b2e8`, the fix wave's on its own text behind `367828fa`, and the merged branch's on the tree of `84a3a184` (the log's head line names the index's tree `729e8e74`, which is `84a3a184`'s). The headless integration runner ran on `2821b2e8` (Task 8) and again on the merged branch at `4e005933` (the controller's run); between `84a3a184` and `4e005933` no file under `src`, `data`, `tests/unit` or `tests/integration` changed (`git diff --stat 84a3a184 4e005933`, run for this record, names documents and files under `tests/perf/passes/` alone).
- **Commands** (every take carries no `-d`, `timeout 900` and `< /dev/null`; the scripts are `round-3/*.sh.txt` and `*.py.txt`, as the README gives them): `session.sh.txt` as it stands, which runs in turn, one Godot run at a time, `m1.sh.txt <trees> <logs> 1 6` (three trees, 18 takes of `bridge_probe.gd -- --only=moving,layered_moving`), `m4.sh.txt ... 1 12` (`bridge_probe.gd -- --only=rest` and `idle_probe.gd` on two trees, 48 takes), `m5.sh.txt ... 1 6` (`paint_probe.gd -- --only=stroke`, 12 takes), `m2.sh.txt ... 1 12` (`gas_probe.gd` and `idle_probe.gd` on two trees, 48 takes) and `parts.sh.txt ... 1 6` (`bridge_probe.gd -- --parts --only=moving,layered_moving,rest` and `idle_probe.gd -- --parts` on two trees, 24 takes), then `python3 -B summarize.py.txt <logs> all > summary.txt` and `python3 -B parts.py.txt <logs> > parts-summary.txt`. E4: `e4.sh.txt` (the README's table). **The runs of record** ran the same scripts through two watchers (`quiet_runs.sh.txt` and `quiet_gates.sh.txt`, with `wait_quiet.sh.txt`, in `logs/commits-2027-01-01/`), which waited for a quiet reading (the one-minute load under 3 and no Godot process using more than 20 percent of a processor, read every 60 seconds) before they began: the first ran `session.sh.txt` whole into `logs/session-2027-01-01/`, and its M1 takes are M1's run of record; the second ran each of `m4.sh.txt ... 1 12`, `m5.sh.txt ... 1 6` and `m2.sh.txt ... 1 12` whole into a folder of its own under `logs/gates-2027-01-01/`, a quiet reading before every attempt, and read it with `summarize.py.txt`. The takes of record were copied into `logs/` itself, and `logs/summary.txt` is `summarize.py.txt`'s reading (`all`) of them (`logs/record.txt`).
- **The rounds and their orders.** M1: round `r` runs `base start head` rotated left by `r % 3`, so `start head base` in rounds 1 and 4, `head base start` in 2 and 5, `base start head` in 3 and 6. Two trees (M2, M4, M5, the parts): odd rounds `head start`, even rounds `start head`. Each block of `summary.txt` gives every take's round and order.
- **The rule for the takes** (the README's, written before the first take): a gate's figure is the ratio of the medians of its rounds' takes; a take is read only behind `exit 0`; none is left out for the load. **For the runs of record** the README's rule for a run of record held as well: every take of record had a one-minute load under 3 before it and ended `exit 0`, 126 of them (derived: M1's 18, M4's 48, M5's 12 and M2's 48, as `logs/record.txt` counts them), and `logs/summary.txt` prints no line INDICATIVE. A gate's attempt whose summary held a line INDICATIVE was set aside whole and the gate attempted again; whether an attempt was kept was decided by the script, by the loads alone, before anyone read its figures, and every attempt's logs are kept ((9.5) to (9.7)). **The loaded session:** all 150 takes ended `exit 0` (`run.out`: 150 `done` lines, each `exit 0`); each of the five scripts and both summaries exited 0. None was left out, none was retaken, no round was added, and neither summary holds a `NO LOG`, `NO LINE`, `NO HASH`, `EXIT` or `STATE HASHES DIFFER` line (`logs/session.txt`).
- **Loads** (uptime's one-minute figure before and behind each take, from the logs). The runs of record, by figure (`logs/summary.txt`): M1 2.28 to 2.67, M4 2.32 to 2.85, M5 1.86 to 2.98, M2's pour and puff 2.54 to 2.90 and its idle row 2.42 to 2.90. The night's parts' takes: 2.86 to 4.73 before a bridge take and 2.75 to 3.94 before an idle take (`logs/session-2027-01-01/parts-summary.txt`), so they are indicative; the takes on each commit: 2.75 to 6.56 before a take (`logs/commits-2027-01-01/summary.txt`), indicative as well. The loaded session: 6.02 to 9.87 over the 300 readings of its 150 takes (`logs/session.txt`); by figure, M1 6.02 to 7.22, M4 7.08 to 7.36, M5 7.24 to 9.59, M2 8.32 to 9.29 (`logs/loaded-session/summary.txt`), its parts' takes 7.61 to 8.77 before a bridge take and 7.58 to 9.87 before an idle take (`logs/loaded-session/parts-summary.txt`). E4 on the head: 18.42 to 31.24 (the uptime lines of `logs/e4-*.log`). The merged branch's suite: 43.41 before, 21.86 behind; the integration runner on `4e005933`: 11.08 before, 10.83 behind (its log's two uptime lines).
- **Whether the machine was quiet.** For the takes of record, yes by the README's rule (a one-minute load under 3 before a take). The plan's words for a quiet machine are "no other session running Godot; load under 3 before a take" (the plan, "The timing gates"): the load is shown for every take of record (the greatest, before or after a take, is 2.98), and the first clause was read as no Godot process using more than 20 percent of a processor, checked before a session or an attempt began and not during it, so a run of another session inside an attempt of record would show only in those loads (ruling PS3-R23; `logs/record.txt`, the paragraph on what "quiet" was read as). The first watcher waited from 22:42:16 on 2026-12-31 and read its first quiet reading at 04:34:21 on 2027-01-01 (load 2.29, no busy Godot process; `logs/session-2027-01-01/watcher.out`). Other runs began during the night session's M4, so its M4, M5 and M2 takes are indicative (the load before a take reached 6.32 in M4, 6.67 in M5 and 5.86 in M2) and stay in `logs/session-2027-01-01/` alone; the second watcher took those three gates again ((9.5) to (9.7)). Not measured on a quiet machine: the parts' takes and the takes on each commit at a load under 3 throughout (`logs/record.txt`, "What was not measured on a quiet machine"). The loaded session of 2026-12-31 was not quiet: every take began above 6, after a wait from 14:37 to 16:37 that never read a load under 3 with no busy Godot process, and it was run at the wait's bound (ruling PS3-R20; `logs/session.txt`). The rulings are kept in `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/rulings-for-the-owner.md`.

### (9.2) What was built

The eight, with the design's names, the spike's ids, switches and counts (design section 16.2 and 16.4; the commits from the branch's history). Spike 3 is `tests/perf/passes/spike-3/` (`README.md`, `report.md`).

| name | spike's id | what | commit | switch | count | kind |
|---|---|---|---|---|---|---|
| W6 | P8 | the powder pass returns at its head when no chunk is active | `cd8b0bfd` | `PowderPass.head_return` | `PowderPass.substeps_begun` | rule |
| W7 | P9 | a powder substep in which no chunk holds powder passes its walks by | `cd8b0bfd` | `PowderPass.skip_unheld` | `PowderPass.substeps_walked` | rule |
| W8 | S1 | `ChunkSleep.begin_tick` with no chunk marked fills its two arrays | `8122107a` | `ChunkSleep.quiet_fill` | `ChunkSleep.quiet_begin` | rule |
| W9 | H2 | the boundary's relaxation passes by a cell whose chunk is neither active nor marked | `6cb603d5` | `HeatPass.relax_by_marks` | `HeatPass.relaxed_cells` | rule, reading the marks |
| W10 | G2 | the gas snapshot passes by a chunk that only a neighbour's mark woke | `7fe4790a` | `GasPass.snap_by_marks` | `GasPass.snap_passed` | rule, reading the marks |
| F10 | H1 | a pair's clamp is tested before its conductivities are formed | `8ae3c16f` | none | `HeatPass.clamped_pairs` | form |
| F11 | A3 | the rise's feeding test written into its walk | `6b040547` | none | `GasAdvection.rise_origins` | form |
| F12 | P6 | the fall's and the roll's speed factor in one walk of the target | `2821b2e8` | none | `PowderPass.speed_walks` | form |

What each passes by or folds (read off the design's 16.5 and 16.6):

- **W6** passes by the whole powder run when `sleep.active` holds no 1: the counts are reset, the spawn requests sorted, and the run returns.
- **W7** passes by a substep's fall, roll and rest rule when no holder flag (`PowderPass._holds`) is 1; the search flags sleeping chunks too, so while some chunk is active a substep is passed by only when no chunk of the world holds powder or a carry.
- **W8** passes by `begin_tick`'s walk when no `changed` flag is 1, and fills `active` and `neighbour_woken` with 0.
- **W9** passes by a boundary cell whose chunk is neither active nor marked, inside its guard (this heat pass relaxed the same list on the same world and sleeper exactly one `begin_tick` ago).
- **W10** passes by the refresh of a chunk whose `neighbour_woken` is 1 and `changed` 0, while its chain of looks stands (ruling PS3-R10); the chunk is still listed for the tick's sweeps.
- **F10** folds the pair's clamp test ahead of its conductivities, so a pair whose `(clamp * diff) >> 22` is 0 is put out with no conductivity formed.
- **F11** folds `GasAdvection._feeding_slot` and `_lift` into the rise's walk, the arrays read through locals taken once a call.
- **F12** folds `PowderPass._speed_factor` and the eleven functions it calls into one walk of the target's slots (`PowderPass._speed_walk`).

The unit suite behind each stage: 1154 at the round's start (design section 16); 1173 of 1173 on `2821b2e8` behind the seven tasks that built the eight (Task 8's E5, `logs/e5-whole-suite-summary.txt`); 1179 of 1179 behind Task 9, the coverage audit (`logs/task-9/suite-of-record-2.log`); 1180 of 1180 behind the whole-branch review's fix wave (`logs/final-fix/suite-of-record.log`); 1183 of 1183 on the merged branch, the base's three tests among them (`logs/merged-base/suite.log`). The three logs named by their folder are in the plan's working folder, archived in the packed `2026-12-31-pass-speed-round-3.tar.xz` under `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/`.

### (9.3) Equality

**E4, run twice** (the logs `tests/perf/passes/gates/round-3/logs/e4-*`; measured).

- **On `2821b2e8`, the round's last form** (Task 8, the diffs dated 11:05:23; loads 9.34 to 10.55 over the five takes, Task 8's report in the packed archive). That run's logs stand in the history at `14066254`: the 16 hash lines equal `tests/perf/passes/spike-1/hashes/h_base.txt` (`diff exit 0`, `lines: 16`), the gas probe's normalised lines equal round 2's base, and the paint probe's normalised lines are equal on the start and the head, both scenes' state hashes the record's.
- **On `3e352c14`, behind the fix wave** (14:21:59 to 14:24:53, loads 18.42 to 31.24; every probe exited 0). The 16 hash lines (`logs/e4-hashes-head.txt`: thirteen hashes, and three lines `tick ` with no number from the idle probe's "a tick mean", as in `h_base.txt`) equal `h_base.txt`: `logs/e4-hashes.diff.txt` reads `diff exit 0`, `lines: 16`, and no diff line. The bridge probe prints "the two state hashes are equal" in each of its five scenes. The gas probe's log, normalised by `../gas_norm.py.txt` (34 lines, `logs/e4-gas-head.norm.txt`), equals round 2's `../round-2/logs/e4-gas-base.norm.txt` (`logs/e4-gas.diff.txt`: `diff exit 0`). The paint probe's logs on `start` and on `head`, normalised by `paint_norm.py.txt` (43 lines each), are equal (`logs/e4-paint.diff.txt`: `diff exit 0`), the walk's counts included: in `stroke` after the paint, under the forms, "chunks active mean 64.0, max 64; cells of them holding powder mean 476.0, max 476; fall_walks mean 432.0, max 432; roll_walks mean 219.0, max 220" on both trees. The paint probe's state hashes (`logs/e4-paint-hashes.txt`) are the record's on both trees, in all four takes of each scene: `stroke` -1100131243989461843, `pour` 2650561245057032214.
- **The timing takes agree.** `logs/summary.txt` prints one state hash a figure over every take of record: `moving` 3357900841158740455, `layered_moving` 974940593262287895, `rest` -5445726393865922208, the idle pool -2122350584984973696 (both rows), `stroke` -1100131243989461843; the first four are among E4's sixteen lines, the last is the paint probe's record. The loaded session's summary printed the same five.

**E5** (measured).

- **The unit suite, Task 8, on `2821b2e8`:** `Total: 1173  Passed: 1173  Failed: 0`, 0 `[FAIL]`, 0 `WARNING`, 0 `SCRIPT ERROR`, 0 `PARTIAL RUN` lines, the wrapper's last line `godot_safe: no script error (Godot's exit status 0).`, 376 s, load 8.87 before and 10.75 after (`logs/e5-whole-suite-summary.txt`).
- **The unit suite behind the fix wave:** `Total: 1180  Passed: 1180  Failed: 0`, no `WARNING` or `SCRIPT ERROR` line, the same last line of the wrapper (`logs/final-fix/suite-of-record.log`, in the packed archive).
- **The unit suite on the merged branch** (the tree of `84a3a184`): `Total: 1183  Passed: 1183  Failed: 0`, no `[FAIL]`, `WARNING`, `SCRIPT ERROR` or `PARTIAL RUN` line, the wrapper's last line `godot_safe: no script error (Godot's exit status 0).` (`logs/merged-base/suite.log`, in the packed archive).
- **The headless integration runner, on `2821b2e8`:** `Total: 12  Passed: 1  Failed: 0  Skipped: 11`, no `SCRIPT ERROR` line, the same last line of the wrapper (`logs/e5-integration-headless.log`). **Again on the merged branch, at `4e005933`** (the controller's run through `tests/godot_safe.sh`, 17:04:02 to 17:04:04, load 11.08 before and 10.83 behind): `Total: 12  Passed: 1  Failed: 0  Skipped: 11`, no `WARNING` and no `SCRIPT ERROR` line, the wrapper's line `godot_safe: no script error (Godot's exit status 0).` (`logs/merged-base/integration-headless.log`, in the packed archive `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/2026-12-31-pass-speed-round-3.tar.xz`). The commits behind `2821b2e8` changed two comments under `src` and no statement (`git diff 2821b2e8 3e352c14 -- src`), and no file under `tests/integration`.
- **No windowed run was owed:** no stage's text changed in the round (design 16.10, E5).
- **The windowed runner was run all the same after the merge**, on `82e6e341`, on both drivers through `tests/godot_safe.sh` under `-d` (2026-12-31; Vulkan from 22:07:09 to 22:17:46, load 12.85 before and 18.69 behind; Metal from 22:18:00 to 22:24:56, load 16.67 before and 7.26 behind): `Total: 12  Passed: 12  Failed: 0  Skipped: 0` on each, each log headed by its driver line and ending with the wrapper's line `godot_safe: no script error (Godot's exit status 0).` (`docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/after-the-merge.md`; the logs in `after-the-merge-logs.tar.xz` beside it). These were the first runs on the device with round 3's passes in.

**Beside the gates, not a gate.** The whole-branch review drove two vessel ticks of 32 by 24 by hand through one random sequence, six seeds of 2 500 operations a variant, with the round's five switches on against off: where one sleeper drives the world nothing differed, with every rule passing work by (its variant F: W10 passed 1 460 480 cells by, W9 40 524 cells, W6 309 substeps, W7 84 substeps, W8 103 fills); the variants that differ hand a heat run a second sleeper (16.7's consequence, and W4's since round 1) (`docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/final-review.md`).

### (9.4) M1: the moving tick

The figure is the bridge probe's line "the whole tick on the main thread: mean X ms" of each scene, in ms. The run of record: the night's session's M1 takes (2027-01-01, 04:34:21 to 04:38:01), six rounds designed, six takes read a tree (18 takes), loads 2.28 to 2.67, all 18 made at a load under 3 and kept whole (`logs/record.txt`). Every take with its round, order, commit and loads is in `logs/summary.txt` (logs `m1-r<round>-<tree>.log` in `logs/` itself; measured).

| scene | base median (least to greatest) | start median (least to greatest) | head median (least to greatest) | head/start (at most 0.92) | head/base (no bound) | the loaded session's head/start (indicative) |
|---|---|---|---|---|---|---|
| `moving` | 97.097 (96.084 to 107.077) | 26.112 (25.734 to 26.169) | 23.217 (22.774 to 23.840) | 0.8891, within the bound | 0.2391 | 0.8899 |
| `layered_moving` | 97.452 (96.741 to 105.498) | 26.294 (26.094 to 26.853) | 23.345 (22.901 to 27.451) | 0.8878, within the bound | 0.2396 | 0.8670 |

- **The summary's verdict,** word for word under each ratio: "6 takes a tree (the gate's 6): the ratio is within the bound". The loaded session's summary printed under each "INDICATIVE (load above 3 before a take): no reading against the bound"; its medians were 28.646 on `start` and 25.493 on `head` in `moving`, 30.031 and 26.038 in `layered_moving` (`logs/loaded-session/summary.txt`).
- For reference, the summary's start/base: 0.2689 in `moving`, 0.2698 in `layered_moving` (the loaded session's 0.2675 and 0.2775). The spike's ratios, which the bound was set from, were 0.886 and 0.887 (design 16.10).
- The summary's note beside M1: "rule W10's count (GasPass.snap_passed) is in no line these takes print: the figures cannot show the rule on or off; the unit test gas_snap_passed_count holds it".

### (9.5) M4: the resting and the unmarked idle tick

Figures in ms. `rest`: the bridge probe's "the whole tick on the main thread" (logs `m4-rest-r<round>-<tree>.log`); the idle row: the idle probe's row "the same pool with no chunk marked", "the whole tick" (logs `m4-idle-r<round>-<tree>.log`). Twelve rounds designed, twelve takes read a tree (24 a figure), loads 2.32 to 2.85 (`logs/summary.txt`; measured). **How the run of record was taken** (`logs/record.txt`): the night session's M4 takes are indicative (other runs began during them; they read 0.1575 and 0.0987 and stay in `logs/session-2027-01-01/`), so the second watcher ran `m4.sh.txt` whole, twice: attempt 1 (05:07:42 to 05:08:21, load 2.87 to 4.09) was set aside by its loads, and attempt 2 (05:20:22 to 05:20:58, load 2.32 to 2.85) is of record. The attempt set aside read 0.1580 and 0.1010, inside its bounds too; it is not counted.

| figure | start median (least to greatest) | head median (least to greatest) | head/start | bound | the loaded session's head/start (indicative) | the spike's ratio (16.10) |
|---|---|---|---|---|---|---|
| bridge `rest` | 0.575 (0.570 to 0.579) | 0.091 (0.090 to 0.095) | 0.1581, within the bound | at most 0.35 | 0.1541 | 0.157 |
| idle, no chunk marked | 0.536 (0.535 to 0.543) | 0.054 (0.054 to 0.055) | 0.1007, within the bound | at most 0.30 | 0.0997 | 0.101 |

The summary's verdict under each ratio, word for word: "12 takes a tree (the gate's 12): the ratio is within the bound".

### (9.6) M5: the awake sand block's tick

The paint probe's `stroke` scene (the sand block record's scene: the lowest 12 rows of open cells painted with sand, 34 paint ticks and 166 after them), its line "forms, after ticks:": the `total mean` and the `powder mean`, in ms. Six rounds designed, six takes read a tree, loads 1.86 to 2.98 (`logs/summary.txt`, logs `m5-r<round>-<tree>.log` in `logs/` itself; measured). **How the run of record was taken** (`logs/record.txt`): the night session's M5 takes are indicative (the load before a take reached 6.67; they read 0.7702 and 0.5697), so the second watcher ran `m5.sh.txt` whole, five times: attempts 1 to 4 (05:20:58 to 07:14:03; loads 1.99 to 5.96, 1.85 to 8.09, 2.33 to 10.34 and 2.17 to 8.90) were set aside by their loads, and attempt 5 (07:22:04 to 07:25:42, load 1.86 to 2.98) is of record. The attempts set aside read 0.7518 and 0.5493, 0.6923 and 0.5146, 0.7057 and 0.5231, 0.7688 and 0.5638: each inside its bounds too, none counted. In every take of record the powder pass walked, in the ticks after the paint, "chunks active mean 64.0, max 64; cells of them holding powder mean 476.0, max 476" (each log): the block stays awake through the 166 ticks, so W6 never returns there and every grain is weighed by F12's walk.

| figure | start median (least to greatest) | head median (least to greatest) | head/start | bound | the loaded session's head/start (indicative) | the spike's ratio (16.10) |
|---|---|---|---|---|---|---|
| the whole tick (`total mean`) | 18.066 (17.961 to 18.467) | 13.835 (13.705 to 13.880) | 0.7659, within the bound | at most 0.83 | 0.7530 | 0.771 |
| the powder pass (`powder mean`) | 6.596 (6.518 to 6.722) | 3.703 (3.660 to 3.722) | 0.5614, within the bound | at most 0.67 | 0.5530 | 0.563 |

- **The summary's verdict** under each ratio, word for word: "6 takes a tree (the gate's 6): the ratio is within the bound".
- **The other passes' lines of the same takes** (derived: no script prints their medians; each is the median of the six takes' means on the same line of each log of record, in ms). Gas on `head` 8.600 (the six: 8.519, 8.578, 8.597, 8.603, 8.605, 8.621), on `start` 9.7965 (9.740, 9.782, 9.793, 9.800, 9.876, 10.044); heat on `head` 1.4555 (1.448, 1.454, 1.455, 1.456, 1.459, 1.459), on `start` 1.585 (1.581, 1.583, 1.584, 1.586, 1.603, 1.621). Rules and forms of this round act in these two lines, W10, F10 and F11 among them, and no line of the paint probe splits them. Whether W9 passes a boundary cell by here no line says: after the paint 64 chunks are active, against at most 108 in the paint ticks (`logs/e4-paint-head.norm.txt`), but the probe prints no count of the relaxation and no line on where the boundary's cells lie.
- **No probe prints the powder pass by its parts in this scene:** the paint probe has one option, `--only=<scene>`, and prints the tick by its passes alone (the README, "The parts' takes"), so F12's own part is not split from the rest of the powder line here.

### (9.7) M2: no slower elsewhere

Figures in ms. The gas probe's pour and puff, "tick 1: ... total X ms" (logs `m2-gas-r<round>-<tree>.log`); the idle probe's row "the pool's chunks marked changed before every tick (the plan's probe)", "the whole tick" (logs `m2-idle-r<round>-<tree>.log`). Twelve rounds designed, twelve takes read a tree, loads 2.54 to 2.90 for pour and puff and 2.42 to 2.90 for the idle row (`logs/summary.txt`; measured). The bound is at most 1.10 for each. **How the run of record was taken** (`logs/record.txt`): the night session's M2 takes are indicative (the load before a take reached 5.86; they read 0.7337, 0.8085 and 0.8559), so the second watcher ran `m2.sh.txt` whole; its first attempt (07:28:42 to 07:29:19, load 2.42 to 2.90) is of record, and none was set aside.

| figure | start median (least to greatest) | head median (least to greatest) | head/start | the loaded session's head/start (indicative) |
|---|---|---|---|---|
| gas pour, tick 1 | 12.517 (12.151 to 13.854) | 9.143 (8.999 to 9.384) | 0.7304, within the bound | 0.7343 |
| gas puff, tick 1 | 10.053 (9.929 to 10.869) | 8.031 (7.926 to 8.322) | 0.7988, within the bound | 0.8093 |
| idle, marked every tick | 5.388 (5.313 to 5.473) | 4.566 (4.523 to 5.008) | 0.8474, within the bound | 0.8464 |

The summary's verdict under each ratio, word for word: "12 takes a tree (the gate's 12): the ratio is within the bound". No row reads slower on the head; the spike gave the marked row 0.859 and did not measure pour and puff (design 16.10).

### (9.8) Each rule's and form's own part, before and after

From the night's parts' takes (`parts.sh.txt` 1 to 6, the last part of the night's session, 2027-01-01, 04:43:23 to 04:46:17 by `logs/session-2027-01-01/run.out`; the logs `parts-bridge-r<round>-<tree>.log` and `parts-idle-r<round>-<tree>.log` in `logs/session-2027-01-01/`, six takes read a tree). The load before a take was 2.86 to 4.73 (bridge) and 2.75 to 3.94 (idle), so every block of `parts-summary.txt` is INDICATIVE for the load: the parts' figures are indicative, and the whole ticks of record are M1's and M4's ((9.4), (9.5)). This sub-section was first written from the loaded session's parts' takes (`logs/loaded-session/parts-summary.txt`, load 7.58 to 9.87); the night's replace them. Medians in ms, with the line's share of its own block's whole tick as `parts-summary.txt` prints it; the difference is the summary's "head - start" (measured). **Parts are not gates:** no bound is read against them, and a part's figure is of the timed doubles (`TimedHeatPass`, `TimedPowderPass`, `TimedGasPass`) where the block is "timed". The blocks' whole ticks: `moving` plain 26.164 on `start` and 23.026 on `head`, timed 26.169 and 23.063; `rest` plain 0.589 and 0.092, timed 0.595 and 0.097; the idle row with no chunk marked (plain alone) 0.549 and 0.056; the idle row marked, timed 5.531 and 4.686. The spike's saving is the candidate's alone against the merged tree, on the spike's own trees and bench (design 16.2; `spike-3/report.md`, section 2), for comparison only.

| rule or form | scene, block | the probe's line | `start` (share) | `head` (share) | head less start | the spike's saving |
|---|---|---|---|---|---|---|
| W6 | `rest`, plain | powder | 0.341 (57.8 %) | 0.001 (0.5 %) | -0.340 | 61.6 % of the resting tick (the pass 400.3 to 0.6 us) |
| W6 | idle, no chunk marked, plain | powder | 0.340 (61.9 %) | 0.000 (0.0 %) | -0.340 | |
| W7 | `moving`, plain | powder | 0.430 (1.6 %) | 0.046 (0.2 %) | -0.385 | 1.9 % of the moving tick (the pass 475 to 45 us) |
| W7 | `moving`, timed | powder: the vertical phase | 0.242 (0.9 %) | 0.040 (0.2 %) | -0.202 | |
| W7 | `moving`, timed | powder: the diagonal phase | 0.165 (0.6 %) | 0.000 (0.0 %) | -0.165 | |
| W7 | `moving`, timed | powder: the rest rule | 0.015 (0.1 %) | 0.000 (0.0 %) | -0.015 | |
| W8 | `rest`, plain | the sleep flags | 0.073 (12.5 %) | 0.000 (0.0 %) | -0.073 | 11.3 % of the resting tick (73.2 to 0.4 us) |
| W8 | idle, no chunk marked, plain | sleep flags | 0.073 (13.3 %) | 0.000 (0.0 %) | -0.073 | |
| W9 | `rest`, timed | heat: the boundary | 0.117 (19.8 %) | 0.037 (38.3 %) | -0.080 | 12.6 % of the resting tick (heat 135.7 to 53.5 us); it costs 38 us where every chunk is awake |
| W9 | idle, no chunk marked, plain | heat | 0.134 (24.4 %) | 0.053 (94.6 %) | -0.081 | |
| W9 | `moving`, timed | heat: the boundary | 0.119 (0.5 %) | 0.157 (0.7 %) | +0.038 | (the cost: the boundary 136 to 175 us, `spike-3/report.md`) |
| W10 | `moving`, timed | gas: the snapshot | 4.424 (16.9 %) | 3.659 (15.9 %) | -0.765 | 3.0 % of the moving tick (the snapshot -15.1 %) |
| W10 | idle, marked, timed | gas: the snapshot | 1.518 (27.4 %) | 1.128 (24.1 %) | -0.389 | |
| F10 | `moving`, timed | heat: the pairs' walk | 3.204 (12.2 %) | 2.582 (11.2 %) | -0.622 | 2.0 % of the moving tick (the pairs' walk -16.4 %) |
| F10 | idle, marked, timed | heat: the pairs' walk | 1.275 (23.1 %) | 1.218 (26.0 %) | -0.057 | |
| F11 | `moving`, timed | gas: advection | 4.353 (16.6 %) | 3.033 (13.2 %) | -1.320 | 5.4 % of the moving tick (advection -32.3 %) |
| F11 | idle, marked, timed | gas: advection | 0.340 (6.1 %) | 0.340 (7.2 %) | -0.001 | |
| F12 | none of these scenes | | | | | 15.6 % of the sand block's tick (the powder pass -43.5 %) |

- **The bridge's lines read the same on both trees here.** In the same blocks the bridge's build, the bridge's apply and the handoffs, which the round did not change, read equal on `start` and `head` to a hundredth of a millisecond (in `moving`'s plain block the build 6.374 and 6.369, the apply 1.345 and 1.343, the handoffs 0.564 and 0.563). The loaded session had read them more on `head`: section (9.10) tells that finding and what the night's takes read of it. The whole tick is less on `head` in every block (above).
- **F12** acts only where powder moves or is weighed, and none of these scenes holds moving powder (the bridge probe's moving scenes hold no powder, and at rest W6 returns at the pass's head). Its saving shows in M5's powder line, section (9.6): 6.596 to 3.703 ms on the medians of record, the ratio 0.5614 (within its bound), against the spike's combined 6 418 to 3 614 us (0.563, design 16.10). That line holds W7 and the holders' search as well, not F12 alone.
- **`layered_moving`** gives the same picture (`parts-summary.txt`, the timed block unless said): the snapshot 4.441 to 3.680, advection 4.391 to 3.050, the pairs' walk 3.268 to 2.622, the boundary 0.119 to 0.158 (+0.039), powder in the plain block 0.430 to 0.047.
- **W10 in the parts' takes' own counts** (read from the logs, not by a script; README note 2). The timed gas pass's snapshot line prints "N cells refreshed": in `moving` and in `layered_moving` a mean of 6371.8 on `start` and 4306.6 on `head`, in each of the six takes a tree (`parts-bridge-r<round>-<tree>.log`); in the idle row marked, 3840.0 and 2688.0 in each of the six (`parts-idle-r<round>-<tree>.log`). The loaded session's parts' takes read the same counts. The rule acted in these runs; the timing gates' takes print no such count.
- **Lines a rule or form shares with other work** (read off the code and the probe's line names, as in section (7.5)). The snapshot's line holds the refresh and the bodies' rebuild (in `moving` the bodies are rebuilt in 100 of 100 ticks on both trees); advection's line holds the listing (F2's) and the ten substeps; the pairs' walk holds every pair met, the clamp's test among them; the powder line in `moving` holds the holders' search, which W7 keeps. No probe prints a rule's or a form's own statements apart from the rest of its line, so each difference above is the line's.
- **The timed powder double on a head return** (README note 1). In `rest`, where no chunk is active, `TimedPowderPass` notes every powder part as 0 on the head, the requests' sort included though it was made: the timed block's powder parts at 0 on the head are not a saving of the sort. W6's saving is read from the plain block's powder line above.

### (9.9) What was seen and not built

From the design's 16.8 (and 16.5, 16.7), each with why it waits. None is built; none was timed on the head.

- **L1, a pile cell's four links listed in one function.** 2.5 percent of the sand block's awake tick and nothing in `moving`, for three laws written again. Left out: too little for three copies.
- **A3b, the listing's verdict kept for the substeps.** On top of F11, 0.42 to 0.51 ms of the moving tick (1.7 to 2.1 percent); no law copy, but a cache with a clearing rule whose first form met 221 script errors in the unit suite. Left out: at the rule's threshold, for a new thing every later change of the exchange would have to keep.
- **W9's two further steps.** No test of the chunks when every chunk is active (the 38 us), and no walk of the list when no chunk is active or marked. Not admitted, for want of a measurement.
- **Counted and bounded, not built:** the bridge's build passing by an unchanged cell (4.3 percent of its cells unchanged, a bound of 0.27 ms before the test's own cost); the bodies' rebuild passed by (the numbering changes in 99 of 99 ticks); advection's listing kept between ticks (476 cells change kind a tick).
- **Two ideas that need a new duty on every writer,** which only the owner can admit: a mark for each cell written since its last gas refresh (about 0.9 ms of the moving tick), and a mark for powder that cannot move (about 3.2 ms of the sand block's awake tick). Spike 4 measured the second on top of this round's eight as spike 3 wrote them (`tests/perf/passes/spike-4/`); the owner's answer of 2026-12-31 is "sand marks idea after playtest": nothing of it is built before the playtest of 2027-01-03.
- **W7 tested on the active chunks alone.** `_find_holders` flags sleeping chunks too, so a pile asleep in one corner keeps every substep walked while only liquid or gas moves elsewhere. Another rule, not measured by the spike: the owner's to admit.
- **A broken chain of W10 mended** by a snapshot that refreshes every chunk (ruling PS3-R10). Not built: it needs a witness and a mutation of its own, and the product never breaks the chain, so a broken chain costs speed only in a pass driven by hand.
- **A mark counts only on the sleeper the passes are handed** (16.7). A write marked on another sleeper than the readers' is no mark for them: the whole-branch review's variant E shows the gas field left stale under W10 when a heat run is handed a second sleeper. No `CellTick` does that (it makes one sleeper); it is a margin taken away, not a duty added, and nothing was built for it.
- **Anything that changes a result** (the design's section 10, and spike 3's section 6 with a bound for each): the owner's.

### (9.10) Misses and findings

- **No miss of a bound:** every ratio of (9.4) to (9.7) lies inside its bound: the nine of record, each printed "the ratio is within the bound" (`logs/summary.txt`), and, each indicative, the loaded session's nine, the night session's M4, M5 and M2 readings and every attempt set aside.
- **The loaded session is indicative,** as the head of this section says (ruling PS3-R20). Its account names one departure: the logs are in `logs/loaded-session/`, not in `logs/` itself, which the README keeps for runs of record (`logs/session.txt`, "Departures": "Nothing else"). **The runs of record depart from one run of `session.sh.txt`:** M1's takes of record are those of the night's session, and M4's, M5's and M2's were taken again by the second watcher, each gate's script run whole; every attempt's logs, kept or set aside, stay in `logs/gates-2027-01-01/` (`logs/record.txt`).
- **The bridge's lines read more on `head` in the loaded session, though the round changed no file of the bridge; the night's takes do not read it.** In the loaded session's `parts-summary.txt` (`logs/loaded-session/`) the bridge's build, the bridge's apply and the handoffs read more on `head` than on `start` in `moving` and in `layered_moving`, in the plain block and in the timed one, all twelve pairs (medians in ms, measured; the percentage of each is derived, the difference over the `start` median):

  | scene, block | the bridge's build | the bridge's apply | the handoffs |
  |---|---|---|---|
  | `moving`, plain | 6.988 to 7.353, +0.365 (5.2 %) | 1.479 to 1.571, +0.092 (6.2 %) | 0.621 to 0.649, +0.028 (4.5 %) |
  | `moving`, timed | 7.107 to 7.396, +0.289 (4.1 %) | 1.508 to 1.577, +0.069 (4.6 %) | 0.629 to 0.651, +0.021 (3.3 %) |
  | `layered_moving`, plain | 7.152 to 7.657, +0.505 (7.1 %) | 1.523 to 1.644, +0.121 (7.9 %) | 0.631 to 0.667, +0.037 (5.9 %) |
  | `layered_moving`, timed | 7.162 to 7.480, +0.318 (4.4 %) | 1.530 to 1.604, +0.074 (4.8 %) | 0.632 to 0.655, +0.023 (3.6 %) |

  (The differences are the summary's "head - start", as printed; each percentage, derived, is that printed difference divided by the printed `start` median beside it.) Run for this record: `git diff --stat 0a534e6 3e352c14 -- src` names `src/cells/chunk_sleep.gd`, `gas_advection.gd`, `gas_pass.gd`, `heat_pass.gd` and `powder_pass.gd` alone, and `git diff --stat 0a534e6 3e352c14 -- tests/perf/liquids` names `timed_gas_pass.gd` and `timed_powder_pass.gd` alone: no file of the bridge, the tick or the probes' scripts; of the probes' doubles, the two timed passes alone. The whole tick, which the gates read, was still less on `head` in every one of these blocks.

  **The controller's experiment** (2026-12-31, 16:55:03 to 16:57:29, loads 9.46 to 12.02 before a take; its files are `logs/exp-bridge-lines/` in `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/2026-12-31-pass-speed-round-3.tar.xz`: `README.txt`, `parts-moving.txt`, `switches-off.diff.txt`, `run.out` and the takes' logs). Four rounds of the parts' takes, 16 takes, every one `exit 0`, on the session's head tree against a copy of the head tree with round 3's five switches off by default (`quiet_fill`, `snap_by_marks`, `relax_by_marks`, `head_return`, `skip_unheld` made false; in those logs and in `parts-moving.txt` the tree named "start" is that copy); the state hashes of the two trees equal in every scene. In `moving` (`parts-moving.txt`, medians of four takes, ms, the rules off, then on): the plain block's whole tick 30.549 and 30.084, the build 8.088 and 8.318 (+0.230), the apply 1.723 and 1.784, the handoffs 0.702 and 0.724; the timed block's whole tick 30.960 and 29.047, the build 8.189 and 8.053 (-0.136), the apply 1.738 and 1.734, the handoffs 0.712 and 0.701; the two trees' ranges overlap in every one of these lines. Its reading, in its README's terms: with the five rules off the bridge's lines read about what they read with the rules on (one block a little more, the other a little less), so the rules' passing-by does not show as the cause of the bridge's slower lines. **No run shows the cause:** the forms F10 to F12, the rules' bookkeeping (which stays with a switch off), or the layout of the process's memory are each possible, and none is tested. A load of 9 to 12 is far from quiet; the question waited for a quieter machine, where the parts' takes on each commit of the round would say which change moves the lines.

  **What the night's takes read** (2027-01-01; indicative for their load). The parts' takes of the night's session (load 2.86 to 4.73 before a take; `logs/session-2027-01-01/parts-summary.txt`) read the three lines equal on `start` and `head` to a hundredth of a millisecond in both moving scenes, plain and timed (medians in ms, `start` and `head`, then the summary's "head - start"):

  | scene, block | the bridge's build | the bridge's apply | the handoffs |
  |---|---|---|---|
  | `moving`, plain | 6.374 and 6.369, -0.006 | 1.345 and 1.343, -0.002 | 0.564 and 0.563, -0.001 |
  | `moving`, timed | 6.376 and 6.372, -0.004 | 1.345 and 1.341, -0.003 | 0.563 and 0.564, +0.001 |
  | `layered_moving`, plain | 6.413 and 6.412, -0.001 | 1.357 and 1.356, -0.002 | 0.564 and 0.564, -0.000 |
  | `layered_moving`, timed | 6.418 and 6.424, +0.005 | 1.360 and 1.356, -0.004 | 0.563 and 0.566, +0.003 |

  The bridge probe's parts' takes on each commit of the round (`logs/commits-2027-01-01/`, 04:46:17 to 04:58:26: `moving` and `layered_moving` with `--parts` on `start`, on each of the seven code commits and on `head`, six rounds with the trees' order rotated a round, 54 takes, every one `exit 0`, the state hashes equal over all 54; load 2.75 to 6.56 before a take, so INDICATIVE) read the build's least take at 6.27 to 6.45 ms on every one of the nine trees, in each of the four blocks (`logs/commits-2027-01-01/summary.txt`). The `moving` scene's plain block, medians of six takes in ms:

  | tree | adds | commit | the whole tick | the bridge's build, median (least to greatest) | the bridge's apply | the handoffs |
  |---|---|---|---|---|---|---|
  | `start` | | `0a534e6` | 26.125 | 6.380 (6.329 to 7.560) | 1.340 | 0.563 |
  | c1 | W6, W7 | `cd8b0bfd` | 27.108 | 6.703 (6.366 to 7.362) | 1.413 | 0.593 |
  | c2 | W8 | `8122107a` | 26.746 | 6.633 (6.271 to 7.486) | 1.393 | 0.587 |
  | c3 | W9 | `6cb603d5` | 25.706 | 6.359 (6.314 to 7.323) | 1.337 | 0.563 |
  | c4 | W10 | `7fe4790a` | 28.147 | 7.160 (6.394 to 7.732) | 1.526 | 0.630 |
  | c5 | F10 | `8ae3c16f` | 25.638 | 6.697 (6.375 to 7.601) | 1.413 | 0.595 |
  | c6 | F11 | `6b040547` | 24.365 | 6.720 (6.375 to 7.406) | 1.417 | 0.602 |
  | c7 | F12 | `2821b2e8` | 23.636 | 6.536 (6.324 to 7.451) | 1.379 | 0.576 |
  | `head` | | `3e352c14` | 23.274 | 6.412 (6.343 to 7.162) | 1.353 | 0.563 |

  The medians scatter from take to take, where the least takes do not, and no commit keeps a rise: c4's build median, 7.160, stands on five takes made at loads 3.71 to 6.03 that read 6.715 to 7.732, beside one made at 2.96 that read 6.394 (the logs `cparts-r<round>-c4.log`), and the commits behind it read 6.697, 6.720, 6.536 and 6.412. What the scatter follows is not shown by these takes. In this block the nine takes of round 1, one a tree and the only ones made at a load under 3.29 (2.75 to 3.26), read the build 6.329 to 6.413; the 45 takes of rounds 2 to 6, at loads 3.29 to 6.56, read it 6.271 to 7.732 (read from the 54 logs: the uptime line before a take and the build's mean in the plain block). A low load and the first round fall on the same nine takes, so the logs cannot tell the two apart, and above 3.29 the load does not order the readings: c3's takes at loads 5.48 and 5.78 read 6.358 and 6.361, its take at 4.33 read 7.323. In the other three blocks the medians scatter as well (the greatest build median of `layered_moving`'s timed block is `start`'s, 7.306), and the least takes stay within 6.27 to 6.45 (`summary.txt`).

  **What is and is not shown.** The loaded session read the three lines 3.3 to 7.9 percent more on `head`, at a load of 7.61 to 8.77 before a bridge take. At a load of 2.86 to 4.73 the night's parts' takes do not read it, and the takes on each commit show no commit that keeps a rise of the build. What made the loaded session's reading is not shown by any run, and no cause is asserted here. Not measured: a take of the parts at a load under 3 throughout (the greatest load before a parts' take was 4.73, before a take on a commit 6.56; `logs/record.txt`).
- **W9's cost in the moving scenes** (measured, the night's `parts-summary.txt`). Heat's boundary reads 0.119 ms on `start` and 0.157 on `head` in `moving` (+0.038), 0.119 and 0.158 in `layered_moving` (+0.039), where every chunk is awake: the per-cell test the spike named as a cost of 38 us (design 16.2). Heat's line as a whole still reads less on the head (3.564 to 2.974 in `moving`'s plain block).
- **W10's count is in no line the timing takes print** (the summary's note beside each gate; README note 3): the timing figures cannot show the rule on or off. What holds the rule is the unit suite (`gas_snap_passed_count`, `soak_timed_doubles_in_step`); the parts' takes show it acting in the timed double's runs ((9.8)).
- **The probes' `refreshed` figure reads less under W10** (README note 2). The rows of `tests/perf/liquids/REPORT.md` that give a refreshed count (6372 cells refreshed near line 5286, 3840 near line 5369, 6374 near line 5608) were measured before the rule. On the head the parts' takes of both sessions read 4306.6 in `moving` and `layered_moving` and 2688.0 in the idle row marked ((9.8)). A smaller count on the head is the rule at work, not a failure.
- **A limit of the fix wave's new test, parked** (ruling PS3-R19): `gas_field_refresh_reads_its_own_cell_alone` would not catch a refresh that reads another cell's cached field words, nor a read of a world array none of its writers touch. It holds the premise for every world array a refresh reads today, which is what W10's proof leans on.

### (9.11) What is left and what it is made of

By the design's 16.11 this is the last round of this road, so, as its section 9 asks of a last round, here is what is left on the head and what it is made of. The head's medians, in ms, from the night's `parts-summary.txt`'s "what is left on the head" (measured, the parts' takes, indicative for the load: 2.86 to 4.73 before a bridge take, 2.75 to 3.94 before an idle take). In each table the rows are the plain block's lines with the plain block's share as the summary prints it, and "of it" gives the timed block's parts. The parts' takes run with `--parts` and at another load than the gates' takes of record, so their whole tick is not M1's or M4's figure: the moving tick reads 23.026 here against M1's 23.217, the resting tick 0.092 against M4's 0.091.

**`moving`** (the plain block's whole tick 23.026; the timed block's 23.063):

| part | median | share | of it (the timed block) |
|---|---|---|---|
| the whole tick | 23.026 | 100.0 % | |
| gas | 11.652 | 50.6 % | the snapshot 3.659; advection 3.033; pooling 2.215; diffusion 1.097; the touched cells' refresh 0.636; links 0.528; the trap 0.382; the sky 0.120; the requests' sort 0.000 |
| the bridge's build | 6.369 | 27.7 % | |
| heat | 2.974 | 12.9 % | the pairs' walk 2.582; the fluxes applied 0.236; the boundary 0.157; the burner 0.000 |
| the bridge's apply | 1.343 | 5.8 % | |
| the handoffs | 0.563 | 2.4 % | |
| the sleep flags | 0.081 | 0.4 % | |
| powder | 0.046 | 0.2 % | the vertical phase 0.040; settle 0.005; the requests' sort 0.001; the diagonal phase 0.000; the rest rule 0.000 |
| the readback taken | 0.001 | 0.0 % | |

What each large part is (the design's 16.11 and 16.8, and spike 3's section 7, which read it on its own tree; the shares of the timed parts are the summary's, of the timed tick):

- **The bridge's build, 6.369 (27.7 percent)** (equal to `start`'s 6.374 to a hundredth, (9.10)): the readback's work. 95.7 percent of its cells have new inputs every tick, so passing cells by cannot pay; what is left would need a lower-level rewrite or the GPU writing the world's words.
- **The snapshot, 3.659 (15.9 percent):** the bodies' rebuild, the law's work (the numbering changes every tick, rebuilt in 100 of 100 ticks here), and the refresh of 4306.6 cells a tick, of which about 0.9 ms is cells not written since their last refresh, which only a new duty removes (16.8).
- **Advection, 3.033 (13.2 percent):** the listing, remade every tick because kinds change every tick, and ten substeps, the law's. A3b would take a further 0.42 to 0.51 ms, not built (16.8).
- **Heat's pairs' walk, 2.582 (11.2 percent):** mostly the law's walk: 8 630.9 pairs a tick in `moving`, 694.7 of which move (spike 3's count); behind F10 a pair that cannot move costs one test.
- **Pooling, 2.215 (9.6 percent):** the law's work under its trigger.
- **The bridge's apply, 1.343 (5.8 percent):** no spike examined it (spike 3, section 7).
- **Diffusion, the touched cells' refresh, links, the trap, the sky** (1.097 to 0.120): walked, and not split further by any run.

**`rest`** (the plain block's whole tick 0.092):

| part | median | share | of it (the timed block) |
|---|---|---|---|
| the whole tick | 0.092 | 100.0 % | |
| heat | 0.053 | 57.3 % | the boundary 0.037; the pairs' walk 0.012; the fluxes applied 0.000; the burner 0.000 |
| the bridge's apply | 0.016 | 17.3 % | |
| the handoffs | 0.010 | 10.8 % | |
| the bridge's build | 0.008 | 8.6 % | |
| gas | 0.002 | 2.2 % | every step 0.000 |
| powder | 0.001 | 0.5 % | every part 0.000 (the double's head return, README note 1) |
| the readback taken | 0.001 | 1.1 % | |
| the sleep flags | 0.000 | 0.0 % | |

- **Heat's boundary, 0.037:** W9's per-cell test walking the boundary list when no chunk is active or marked; passing the walk by is W9's second further step, not admitted for want of a measurement (16.5). The pairs' walk, 0.012, visits no chunk (E4's `--parts` log: "mean 0.0, max 0 chunks visited").
- **The bridge's apply, the handoffs and the build** (0.016, 0.010, 0.008): the bridge at rest, its build passed by as the identity in 118 of 120 ticks (the parts' logs: "ran 2, skipped 118 as the identity").

**The idle pool with no chunk marked** (the plain row alone; the whole tick 0.056): heat 0.053 (94.6 %), gas 0.002 (3.6 %), powder 0.000 (0.0 %), sleep flags 0.000 (0.0 %). The row prints no parts; by the `rest` scene's timed parts and the design's 16.5, heat's 0.053 is the relaxation's walk of the boundary list.

**The awake sand block** (M5's six head takes of record of `stroke`, the ticks after the paint; no parts, section (9.6)):

| part | median | share | of it |
|---|---|---|---|
| the whole tick | 13.835 (measured, `logs/summary.txt`) | | |
| gas | 8.600 (derived, (9.6)) | 62.2 % (derived: 8.600 / 13.835) | not split by any run of record |
| powder | 3.703 (measured, `logs/summary.txt`) | 26.8 % (derived: 3.703 / 13.835) | not split by any probe |
| heat | 1.4555 (derived, (9.6)) | 10.5 % (derived: 1.4555 / 13.835) | not split by any run of record |

Medians do not add: the three lines' medians are not a split of the whole tick's median.

- **Powder, 3.703:** the fall and the roll weigh every grain that cannot move in every substep while its chunk is active; F12 makes each weighing cheaper and passes none by (16.9). Only a mark for still powder, a new duty on writers (spike 4; the owner's answer: after the playtest), would pass it by.
- **Gas, 8.600:** on the spike's tree the links of the pile's cells were the largest part (3.40 ms, every flux moved: the law's work at the pile link's rate), then advection, the snapshot, pooling and diffusion (spike 3, section 7); L1 was left out (16.8). No run of record splits the gas line in this scene.
- **Heat, 1.4555:** not split in this scene by any run.

**Whether the rounds end.** This record measured no candidate beyond the eight. The design's 16.11 gives spike 3's reading, that after this round the first end condition holds at its edge (the best candidate left that needs no new duty, A3b, about 2 percent of the moving tick) and the second in part; the figures above (the parts' indicative for their load, the sand block's of record) were not taken to test that reading. Past this round a lower moving tick needs a change of result (section 10 of the design), a new duty on writers, or a road other than GDScript walking the cells; which, if any, is the owner's to say.
