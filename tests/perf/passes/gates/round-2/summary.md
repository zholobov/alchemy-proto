# The gates of round 2 (F1 to F9), in short (2026-12-30)

The full record is `tests/perf/passes/REPORT.md`, section (7). Trees: base `40d9f59` (before round 1), start `4b7826c` (round 1's end, this round's start), head `662d407`. Machine: Apple M5 Max, Godot 4.8 (editor binary), loaded by other projects' runs. Every gate passed; no take was left out and none was retaken.

| gate | figure (head `662d407`) | load | result |
|---|---|---|---|
| E4 bridge and idle probes `--parts` | the 16 hash lines equal `spike-1/hashes/h_base.txt` (`logs/e4-hashes.diff.txt`: `diff exit 0`, no diff line); "the two state hashes are equal" in the five scenes | 9.59 to 10.65 | PASS |
| E4 gas probe | normalised lines of head and base equal (`logs/e4-gas.diff.txt`: `diff exit 0`); 24 of 24 M2 gas logs equal to the base's too (`logs/e4-gas-m2-logs-check.txt`) | 9.59 (the two gas takes) | PASS |
| E5 unit suite | `Total: 1148  Passed: 1148  Failed: 0`, 0 WARNING, 0 SCRIPT ERROR, the wrapper's clean last line; 387 s (`logs/e5-whole-suite-summary.txt`) | 7.66 to 8.61 | PASS |
| E5 integration, headless | `Total: 12  Passed: 1  Failed: 0  Skipped: 11` (`logs/e5-integration-headless.log`) | 8.88 before, 8.73 after | PASS |
| M1 `moving`, head/start | medians 31.188 / 59.383 ms = 0.5252 (at most 0.60) | 5.51 to 13.68 | PASS |
| M1 `moving`, head/base | medians 31.188 / 114.376 ms = 0.2727 (at most 0.35) | 5.51 to 13.68 | PASS |
| M1 `layered_moving`, head/start | medians 30.764 / 61.198 ms = 0.5027 | 5.51 to 13.68 | PASS |
| M1 `layered_moving`, head/base | medians 30.764 / 119.030 ms = 0.2585 | 5.51 to 13.68 | PASS |
| M1 heat's line, `moving` | 67.3 chunks visited on average, 68 at most on start and head in all six takes (base 99.6, 100) | | as designed |
| M2 bridge `rest` | medians 1.161 / 1.200 ms = 0.9683 (at most 1.10) | 12.65 to 14.32 (the rest takes) | PASS |
| M2 idle, unmarked | medians 0.990 / 1.102 ms = 0.8988 | 12.59 to 14.32 (the idle takes) | PASS |
| M2 gas pour, tick 1 | medians 24.024 / 34.377 ms = 0.6988 | 12.59 to 14.22 (the gas probe's takes) | PASS |
| M2 gas puff, tick 1 | medians 20.379 / 32.004 ms = 0.6368 | 12.59 to 14.22 (the gas probe's takes) | PASS |

M1: six rounds, the trees' order rotated (each of the three orders twice: `logs/step2-dry-listing.txt`, every log's first line). M2: twelve rounds, the two trees' order alternating, loads 12.59 to 14.32 over all its takes. Figures are medians of the takes; every take is in `logs/summary-m1.txt`, `logs/summary-m2.txt` and `logs/summary-m2-table.md`.

**Each form's line in `moving`, start to head** (medians of six takes, ms; `logs/summary-parts-moving.txt`): the build (F1) 15.627 to 7.657; advection (F2) 9.095 to 5.202; heat's pairs' walk (F3) 8.331 to 3.782; links (F4) 3.397 to 0.631; pooling (F4) 3.952 to 2.655; the apply (F5) 4.148 to 1.622; the snapshot (F6, the bodies' rebuild in it) 6.257 to 5.107; the touched cells' refresh (F7) 2.683 to 0.752; diffusion (F8) 3.417 to 1.266; the powder pass (F9) 0.516 to 0.518, the scene holding no powder. The gas probe's pour, tick 1 (`logs/summary-parts-pour.txt`): total 34.377 to 24.024, gas 16.510 to 10.338, the rest of the tick 17.867 to 13.783 (no line of the powder pass alone).

**What is left of the head's `moving` tick** (means of six takes, `../left.py.txt`, `logs/summary-left-moving.txt`; 33.5 ms): gas 17.6 (advection 5.6, the snapshot 5.5, pooling 2.8, diffusion 1.4, the touched cells' refresh 0.8, links 0.7); the bridge's build 8.2 (24.6 percent of the tick); heat 4.6 (the pairs' walk 4.0); the apply 1.7; powder 0.6. Neither of section 9's conditions for the rounds' end holds; see the record.

**The unit suite's times** (not gates; `logs/unit-suite-times.txt`): the whole suite on head 387 s, on start 314 s, on head again 410 s, at loads 7.57 to 9.17; the soak alone on start 87 and 116 s, on head 186 and 141 s, at loads 6.05 to 15.42.
