# The liquids plan's final whole-branch review (2026-12-27): the record

The plan `docs/superpowers/plans/2026-11-02-liquids-integer-solver.md` was reviewed as a whole after its last task (the settling plan, which ran inside it, has its own record: `tests/perf/liquids/settling/diagnosis/final-review/`). These files are the review's record, copied from the plan's working folder (git-ignored) so that they outlive it. The empty `.gdignore` keeps the engine from scanning the folder.

Start with `report-to-owner.md`: the closing list in plain words. The owner answered its open questions on 2026-12-28: `owner-decisions-2026-12-28.md` has each answer and what was done (the gates of that day are in `gate/`, named in that file).

## What was reviewed and how

- Head `c50c3cf` on `feature/liquids`, by one reviewer in two passes. The first pass read the bridge, the tick, the GPU solver's frame and its failure paths, the seams between the two plans and the carried list, and ran the unit suite and nine one-line mutations headless in a scratch copy (all nine caught). The second pass, asked for by the controller, read the shared 32-bit math include and seven GPU stages against the twin: grid to particle, merge and split, spawn, spigot, and the three compaction stages. The reviewer opened no window.
- `final-review-brief.md`: the brief. `final-review.md`: the first pass. `final-review-second-pass.md`: the second.
- `carried-list.md`: the 149 small findings the task reviews had parked for this review; the first pass's section 3 is their triage, and the second pass settles the four it had left undetermined (149 items: 52 fixed, 33 gone, 64 stand).
- **Not read by this review**: the stages gradient, divergence, viscosity, extrapolate, wall_zero, gravity, save_vel, clear, cell_sort, surface, layer, cell_lists and velocity_field, `liq_merge_escaped` and `liq_seal` beyond a few lines, the bodies of the grid and apply includes, and 139 of the 194 rows of `tests/COVERAGE.md`'s Part D. Each of those stages was reviewed in its own task and is held word for word against the twin by the windowed parities on both drivers.

## The verdict

"Close after the listed fixes": no Critical, 2 Important, 9 Minor in the first pass; no Critical, no Important, 5 Minor in the second (five stale sentences of one header comment).

- **I1**: `CellTick.state_hash` did not fold the bridge's carried rows (escaped gas a full cell refused at the build: matter in neither the world nor the solver at the hash point).
- **I2**: the sandbox with a stopped tick queued the player's inputs without bound.

## The fix dispatch

- `final-fix-brief.md`, `final-fix-report.md`: one implementer, three commits.
  - `6d11011`: `LiquidBridge.fold_carried` (the carried rows folded behind a marker word, only while a row is carried); the tick says "tick N lost its solver in its apply: ..." in the tick of the loss and the sandbox's filter stops on that line; the stopped sandbox takes and drops its inputs; two stale comments; the second pass's five header sentences (comment lines alone: each `.gd` file's text with its comment lines dropped equals `c50c3cf`'s); the entry guard in three record scripts; one row of the matrix.
  - `0dc9f5b`: eight dated amendments in the two designs (core 4.3, 6.5.6, 6.7 twice, 13.3; liquids 3, 6.1, 7.3, 8). The jet's line of core 13.3 carries the measured figures and "told to the owner on 2026-12-27, not yet decided by the owner".
  - `afa0f48`: tests alone, the two gaps the re-check found.
- `final-fix-recheck-brief.md`, `final-fix-recheck.md`: the scoped re-check by a second seat, with mutations of its own in its own scratch copy. Every finding addressed; no Critical, no Important, 3 Minor. Two of the three were gaps in the new tests (the fold's test passed with a row's energy word left out of the fold, or with the first row folded alone; the filter's test passed with its pattern loosened); both closed in `afa0f48`, and the seat's three mutations, rerun there, are each red on an assertion (the file's last section).
- `fix-logs/`: the implementer's red runs (`mut_a1` to `mut_a4` the fold; `mut_c1` to `mut_c3b` the tick's line and the filter; `mut_h1` to `mut_h3` the second addendum), the three suites green, and its scripts (`*.txt`). Its own gate logs stay in the working folder; the controller's are below.
- **Left, with rulings** (R476, R478): the review's M1 (an apply the GPU solver refuses on its arguments leaves the bridge's books ahead; not reachable from a tick that keeps the laws), M2 (three doors write while a call of substeps is recorded and not submitted; no road reaches it), M3 (`_refuses_stages` logs at every call), M5 (the lost-read test pins counts that move if one wait takes half a second), M7 (`@warning_ignore` six times in the legacy `src/main.gd`, outside the plan's range; the owner's to rule on), and the re-check's M3 (the B key queues one burner event a press while the sandbox is stopped).

## The gates

All the controller's, in scratch copies of the tree made with `git archive`, every run under `-d` through `tests/godot_safe.sh` with a time limit. Logs in `gate/`.

| tree | runs | result |
| --- | --- | --- |
| `c50c3cf` with the fold forced whenever a row is carried (the detector) | the twin's twelve 96 by 72 scenes, headless (`detector-fold-scenes96.log`, `detector-fold-run.sh.txt`) | each scene's hash equals its pin; `12 scene(s) judged; 0 failing clause(s) other than the device-only one`; no script error. The fold moves no 96 by 72 pin |
| `0dc9f5b` | import, unit, headless integration (`gate_0dc9f5b_*.log`, `gate_0dc9f5b.sh.txt`) | import: no ERROR line; unit `Total: 1077  Passed: 1077  Failed: 0`, no `[FAIL]`, no `WARNING`, no script error; headless integration `Total: 12  Passed: 1  Failed: 0  Skipped: 11` |
| `0dc9f5b` | the windowed runner on Vulkan (driver line `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max`) | `Total: 12  Passed: 12  Failed: 0  Skipped: 0`, no script error; 323 ERROR lines, by kind equal to Task 23b's gate record (`tests/perf/liquids/layer/`) with the freed IDs' numbers normalized |
| `0dc9f5b` | the windowed runner on Metal (driver line `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)`) | `Total: 12  Passed: 12  Failed: 0  Skipped: 0`, no script error; 323 ERROR lines, equal by kind to the same record; the one known `WARNING: Never signaled fence.` |
| `c50c3cf` and `0dc9f5b` | the real sandbox windowed on Metal, the check of `tests/perf/liquids/layer/sandbox_cadence_check.gd.txt` (`sandbox_check_*.log`) | 132 lines a run; 0 differ between the base and the head, 0 between the head's two runs |
| `afa0f48` (the code's head; tests alone over `0dc9f5b`) | import, unit, headless integration (`gate_afa0f48_*.log`, `gate_afa0f48.sh.txt`) | import: no ERROR line; unit `Total: 1077  Passed: 1077  Failed: 0`, no `[FAIL]`, no `WARNING`, no script error; headless integration `Total: 12  Passed: 1  Failed: 0  Skipped: 11`. No line outside `tests/unit` and `tests/COVERAGE.md` differs from `0dc9f5b`, so the windowed runs above stand for this head |

No crash report was added during the review, the fix or the gates.

## Also here

- `rulings-R173-onward.md`: every ruling the controller made from R173 on, collected by script from the two ledgers in the ledgers' own words (307 rulings, R173 to R479).
- `report-to-owner.md`: the closing report.
