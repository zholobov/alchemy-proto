# The gates of W1 to W5, in short (2026-12-28)

The full record is `tests/perf/passes/REPORT.md`. Base `40d9f59`, against head `4cfd9c9`, which is the run of record (the second run, after ledger ruling PS-R21). Machine: Apple M5 Max, Godot 4.8 (editor binary), loaded by other projects' runs.

| gate | figure (head `4cfd9c9`) | load | result |
|---|---|---|---|
| E4 bridge probe `--parts` | 5 scenes' hashes plain and timed equal to the base's; "the two state hashes are equal" in every scene | 8.05 to 8.38 | PASS |
| E4 idle probe `--parts` | -2122350584984973696 in its three rows | 8.38 to 8.35 | PASS |
| E4 gas probe | normalised lines of head and base equal (the diff file holds the command, its date and `diff exit 0`, no diff line); 24 of 24 M2 gas logs equal too | 8.35 | PASS |
| E5 unit suite | `Total: 1118  Passed: 1118  Failed: 0`, 0 WARNING, 0 SCRIPT ERROR | 8.12 to 9.78 | PASS |
| E5 integration, headless | `Total: 12  Passed: 1  Failed: 0  Skipped: 11` | 9.93 | PASS |
| M1 `moving` | means 64.889 / 119.579 ms = 0.5426 (at most 0.60) | 8.05 to 12.89 | PASS |
| M1 `layered_moving` | means 62.687 / 121.641 ms = 0.5153 | 8.05 to 12.89 | PASS |
| M1 heat's line, `moving` | 67.3 chunks visited on average, 68 at most (base 99.6, 100) | | as designed |
| M2 bridge `rest` | medians 0.791 / 0.750 ms = 1.0554 (at most 1.10) | 12.60 to 13.84 | PASS |
| M2 idle, unmarked | medians 0.737 / 0.690 ms = 1.0673 | 12.60 to 13.84 | PASS |
| M2 gas pour, tick 1 | medians 23.313 / 32.120 ms = 0.7258 | 12.60 to 13.84 | PASS |
| M2 gas puff, tick 1 | medians 21.421 / 66.623 ms = 0.3215 | 12.60 to 13.84 | PASS |

**The first run, on `60c4142`** (logs `logs/first-run-60c4142/`, loads 11.19 to 12.93):

- E4 passed.
- E5 passed: 1117 of 1117, and the integration runner at its norm.
- M1 passed: 0.5289 in `moving` and 0.5262 in `layered_moving`.
- M2 missed in two rows: `rest` 0.829 / 0.746 ms = 1.1112, and idle 0.768 / 0.696 ms = 1.1034. Pour (0.7313) and puff (0.3199) passed.
- Measured: the probes' parts place the difference in the powder pass (+0.078 and +0.071 ms; every other part within 0.002 ms).
- Read off the code, not timed on its own: that W1's search was the cost. The search runs at each of a run's three substeps, even in a world with no active chunk.
- L4 was amended (PS-R21, `daceb9f`) and the skip was built in `4cfd9c9`. Every gate was run again on it.
- Measured: after the skip, the head's powder pass at rest reads 0.471 and 0.470 ms against bases of 0.432 and 0.427 ms. On the first run it read 0.509 and 0.502 against 0.431 and 0.431. So the skip took off half of the powder difference in `rest` and two fifths in idle, the two runs being at different loads.

**The resting tick after the skip.** It is still slower than the base's, but under the gate. In `rest` it is 0.041 ms slower and in idle 0.047 ms, almost all of it in the powder pass (+0.039 and +0.043 ms). No run explains it. It is recorded as a finding, with no work decided.

**What is left of the head's `moving` tick** (64.9 ms, in ms):

- gas 32.2 (advection 9.8, the snapshot 6.8, pooling 4.3, diffusion 3.7, links 3.7, the touched cells' refresh 2.9)
- the bridge's build 17.1
- heat 9.6 (the pairs' walk 9.1)
- the apply 4.5
- powder 0.6

Further work falls under the design's section 9.
