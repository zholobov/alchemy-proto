# The liquids plan is complete: the closing report to the owner

Date: 2026-12-27. Branch `feature/liquids`, nothing pushed, the merge held for the owner. The code's head is `afa0f48`; the commit after it holds this folder (records alone). `project.godot` still carries one line changed by the owner's editor, in no commit.

This file is the closing list: what is built, what is the owner's to decide, what stands as a known limit, what the final review found, what is held by reading alone, and where I was wrong. The rulings behind it are in `rulings-R173-onward.md` beside this file (every ruling from R173 on, both ledgers, each in the ledger's own words).

## 1. What stands

- **Both plans are built.** The settling plan (`docs/superpowers/plans/2026-11-23-liquid-settling.md`, with amendments 1 to 3) closed at `26e0041`. The liquids plan (`docs/superpowers/plans/2026-11-02-liquids-integer-solver.md`) has every task complete but **Task 22c, which is held for the owner's word** (section 2).
- **The tree is green on the head it closes on.** Unit suite under `-d`: 1 077 of 1 077, no warning, no script error (on `afa0f48`). The windowed runner: 12 of 12 on Vulkan and 12 of 12 on Metal (on `0dc9f5b`; `afa0f48` changes tests and the matrix alone). Headless integration: 12 run, 1 passed, 0 failed, 11 skipped (the GPU tests skip without a window).
- **The branch**: 256 commits over `experiment/blocky-grid` (`a098718`).
- **The final whole-branch review** (one Fable seat, two passes): no Critical finding, 2 Important, 9 Minor in the first pass and 5 Minor in the second; verdict "close after the listed fixes". The fixes are in (`6d11011`, `0dc9f5b`, `afa0f48`), re-checked by a second seat with mutations of its own (section 4).

## 2. What is the owner's to decide

Nothing in the tree waits on any of these; each document that touches one says "told to the owner, not yet decided by the owner".

1. **The merge.** Held, as the owner said. The menu is in the closing message.
2. **Four liquids and the sliver set as known limits of the flat law** (asked 2026-12-27 10:56). Four liquids: the same picture at rest under both laws, the flat law asleep 111 ticks later. The sliver set: right on screen, long awake. My recommendation: accept both.
3. **The performance road** (asked 15:30): the rules in GDScript first (my recommendation), a native-code spike, or leave it. The tick's CPU side with a poured pool moving was 117.3 ms mean and 140.0 at most in my headless take of 2026-12-27 on `5eaa4ea` at a machine load of 8 (gas 63.0, powder 20.4, the bridge's build 16.4, heat 12.4; at rest 0.69 ms); the liquids' frame gate G6 is recorded unmet.
4. **Task 22c** (asked 15:30): build it now or leave it unbuilt. My recommendation: not now. What the final review read of it: an apply that only sets energy leaves the device asleep while the CPU loses the verdict (about 1 157 dispatches and a full readback a tick); no windowed test asserts a time.
5. **Core 13.3's jet figure** (asked 21:31): "a water jet on a sand pile: the pile loses at least 10 cells in 5 s" is read by no test. Measured on the twin (`tests/perf/liquids/jet/jet-probe-report.md`): the erosion law alone takes at most 2.44 cells in 5 s (a flat bed) and 0.04 on a heap; by any cause a sloped bank loses 11.0 and 15.4 cells (slides the erosion sets off). The choice: a known limit (my recommendation), retire the figure for the liquids design's scenario 5, or change what erosion reads.
6. **`@warning_ignore` stands six times in `src/main.gd`** (lines 410, 412, 432, 451, 471, 473), from the float game before the cell world. No task of either plan touched the file, and no line of `src/cells`, `src/liquids`, `src/shaders/liquids`, `tests` or `tools` holds one. The project rule's letter is broken there; it is the owner's to rule on.
7. **The two working folders** (`.superpowers/sdd/2026-11-02-liquids-integer-solver/`, 244 MB, and `.superpowers/sdd/2026-11-23-liquid-settling/`; both git-ignored). I keep them (ruling R479): the ledgers, every task's brief, report and review, and the logs are there, and only the records named in the tree's documents were copied into git. They can be archived or deleted on the owner's word. Nine scratch worktrees of the spikes and checks also stand under the session's scratch folder `/private/tmp/claude-501/s/920716249564/scratchpad/` (`a3dev`, `a3rec`, `chk7` to `chk11`, `spike5`, `f7s33`; about 1.5 GB): each holds modified and untracked files (the spikes' switches and logs), so git refuses to remove it without force, and I did not force it. What I recorded of them is committed under `tests/perf/liquids/settling_spikes/` and `tests/perf/liquids/settling/`; whether every file in them exists elsewhere I did not check. A reboot clears that folder.
8. **Still open from before**: the owner's playtest pause and the decisions held for it (the gas pockets of risk B4: 2 of 40 fixtures never quiet; the spray burst, the stuck bubbles and the slow fading of the top layer; risk 2's tail; `odd:three`; the crowd scene's 44 s dispatch and the Metal fence timeout), and my unanswered offer of 2026-12-15 to widen the read-only transcript search.

## 3. Known limits that stand

Accepted by the owner:

- **The flat settle law** ("adopt", 2026-12-26; amendment 3): a deep pool moves longer after a pour (the body about a second longer, the pale top layer fading longer as a rule, a trail of pale cells under the stream), the deep column is 2 s later, 2 of 40 gas pockets never go quiet. Exact rest and sleep are no longer required (goal G1 as relaxed on 2026-12-24: "leftover motion too small to see").
- **The two-liquid pour's over-full cell** (accepted 2026-12-27 07:25): `pour2:wm` holds a cell 50.8 % over at a tick's end under the flat law (15.4 % under the first). Cause traced: the settle law's pressure push stacks excess at a pressure dip. A gate on the two-liquid pours reads today's figure (the bound 1 580 945 q, ruling R444). A fix only as its own spike if the owner asks (a limited pressure push first).
- **The gas gates** (8 ms and G5), accepted earlier and unchanged.

Told to the owner, not yet decided: four liquids, the sliver set, the jet's figure (section 2).

Seen on screen under the flat law in small scenes and recorded (`tests/perf/liquids/settling/REPORT.md`, "Seen on screen in small scenes"; ruling R428): the held-on spigot hands nothing once the 8 by 8 cauldron is full to its nozzle's row, where the first law kept a trickle; trapped air rises through the pool as a bubble over ticks 1 to 7, where the first law let it out in tick 1; water coming down closes a pocket of air that rises and escapes at tick 7. Also recorded there: the lone film (a lone particle over a full cell at a run's first apply reads as in flight and waits one boundary). In the wash scene a second cell erodes under the flat law: the first grain washed off the pile's edge rests as powder in the cell left of the landing cell, and at two ticks (20 and 31) that cell sends a request of its own, so the edge cell ends at 948 696 q and not at a cell less all requests (the derivation is in `tests/integration/liquids/test_liquid_scenarios_gpu.gd`, written at task F9 and its review).

## 4. What the final review found, and what was done

The record is this folder: `final-review-brief.md`, `final-review.md` (the first pass, head `c50c3cf`), `final-review-second-pass.md`, `final-fix-brief.md`, `final-fix-report.md`, `final-fix-recheck-brief.md`, `final-fix-recheck.md`, `carried-list.md` (the 149 small findings the task reviews had parked; the review's section 3 is their triage).

Fixed:

- **I1, the state hash did not see the bridge's carried rows** (escaped gas a full cell refused at the build: matter held in neither the world nor the solver at the hash point). `LiquidBridge.fold_carried` folds them behind a marker word, only while a row is carried. No pinned hash moved: my run of the twelve 96 by 72 scenes on the twin with the fold forced gave each scene its pin (`gate/detector-fold-scenes96.log`), and the unit goldens stand.
- **I2, a stopped sandbox queued the player's inputs without bound.** It now takes and drops them until R. Held by reading (section 5).
- **A tick that loses its solver in its apply was silent until the next tick.** It now says "tick N lost its solver in its apply: ..." in its own messages and the sandbox stops on that line (ruled to be built by R160, moved to this review by R167).
- **Eight design sentences** that said what was no longer so (core 4.3, 6.5.6, 6.7 twice, 13.3; liquids 3, 6.1, 7.3, 8), each as a dated amendment; the jet's line carries the measured figures and "told to the owner on 2026-12-27, not yet decided by the owner".
- **Comments and guards**: two stale comments, five stale sentences of `liquid_gpu_frame.gd`'s header (the second pass), the entry guard in three record scripts, one missing row of the matrix.
- **Two gaps in the new tests** the re-check found with its own mutations (the fold's test passed with a row's energy word left out, or with only the first row folded; the filter's test passed with its pattern loosened): closed in `afa0f48`, each red under its mutation.

Left, with the reason:

- **The review's M1**: an apply the GPU solver refuses on its arguments leaves the bridge's books ahead of the device. Not reachable from a tick that keeps the laws (the twin stops on its assert on the same input).
- **M2**: three doors of the GPU solver write while a call of substeps is recorded and not submitted. No road of the tree reaches it.
- **M3**: `_refuses_stages` logs an error at every call. Bounded today by its callers.
- **M5**: the lost-read test pins three counts that move if one wait takes half a second or more; on a machine loaded that far the test can fail with no defect. To be changed when Task 22c is built.
- **M7**: `@warning_ignore` in `src/main.gd` (section 2).
- **The re-check's M3**: while the sandbox is stopped, the B key still queues one burner event a press (bounded by the presses).
- **Of the carried list's 149 items**: 52 fixed, 33 gone, 64 stand; of the 64, seven rows were fixed in this dispatch, two are with the owner (the jet) and 55 are left, each small, each in `carried-list.md` with its triage in `final-review.md`, section 3.

**What the final review did not read.** It read the bridge, the tick, the GPU solver's frame and failure paths, and, of the GPU stages, the shared 32-bit math include and seven stages against the twin (grid to particle, merge and split, spawn, spigot, the three compaction stages). It did not read: the stages gradient, divergence, viscosity, extrapolate, wall_zero, gravity, save_vel, clear, cell_sort, surface, layer, cell_lists and velocity_field, `liq_merge_escaped` and `liq_seal` beyond a few lines, and the bodies of the grid and apply includes; 139 of the 194 rows of the coverage matrix's Part D. Those stages were each reviewed in their own tasks and are held word for word against the twin by the windowed parities on both drivers; the settle stages were reviewed by the settling plan's final review. The review opened no window: the device's equality with the twin is the runner's, run by me (section 6).

## 5. What is held by reading, not by a test

- **The sandbox's own lines** (`src/cells/cells_sandbox.gd`): the scene cannot load in a script run (it reads an autoload), so its wiring of the cadence, the filter and the stop is read, not run. Its frame cadence itself was moved into `SandboxCadence`, which a test runs (`a24685d`), and a windowed check of the real sandbox (hash for hash before and after) is recorded under `tests/perf/liquids/layer/` and was run again at this gate (section 6).
- **The twin's assert lines** are held by a text guard (`apply_assert_lines_guard`), not by a run: an assert that fires makes a run invalid under the wrapper.
- **Two rules of the GPU solver are held by guards that read the source's text** (`guard_no_frame_loop_accumulator` by names, `gpu_seal_in_no_hash_or_save` by lines): a rewrite in another form can pass them (Task 24b's last re-check, M5 and M6, carried).
- **Core 13.3's jet figure and "fps under load as today"** are read by no test; the matrix says so in their rows.
- **The settling probe's tracer measure** has no unit test (the settling review's M9).

## 6. The gates I ran at the close

All in scratch copies of the tree made with `git archive`, every run under `-d` through `tests/godot_safe.sh` with a time limit; logs in `gate/`, the table in `README.md`.

- **Before the fix**: the twin's twelve 96 by 72 scenes on `c50c3cf` with the hash fold forced whenever a row is carried: each scene's hash equals its pin.
- **On `0dc9f5b`** (22:58 to 23:20): import clean; unit 1 077 of 1 077; headless integration 12 / 1 / 0 / 11; **the windowed runner 12 of 12 on Vulkan** (driver line "Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max") **and 12 of 12 on Metal** ("Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)"), each log's error lines equal by kind to Task 23b's gate record; **the real sandbox windowed on Metal**, the cadence check: 132 lines a run, none differing between `c50c3cf` and the head or between the head's two runs.
- **On `afa0f48`** (23:21 to 23:25): import clean; unit 1 077 of 1 077, no `[FAIL]`, no `WARNING`, no script error; headless integration 12 / 1 / 0 / 11.

No crash report was added: `~/Library/Logs/DiagnosticReports/` holds the two known reports of 2026-12-25 and nothing newer.

## 7. Where I was wrong, and other things the owner should know

Each is in the ledgers with its ruling; where something of it remains in the tree, its line says so.

- **The sliver set** (2026-12-26): the spike never ran the flat law on it, and a sentence of mine in the amendment's design said it had. Reference corrected (`66870ad`, R425); nothing drawn changes on those rows over their whole length (`a773d52`).
- **Task 21's Critical came from a context error of mine**, and **Task 24a's Critical was rooted in my brief**: it cited ruling R132 for gate G6 without R136, so the design's amendment restated a sentence R136 had withdrawn ("neither gate fails by the solver's own calls"). Both were found by the task reviews and fixed in their rounds (for 24a: R468).
- **Ruling R458 was wrong** (I took a comment fix in a shared include to cost one line; it moves 30 include-hash lines) and was withdrawn by R459; the stale sentence stays in `liquid_math.glslinc` until the include's next real change.
- **The settling plan's final-review brief had a gap** (it left out three stages amendment 1 changed); the reviewer was sent back for them (R457).
- **Task 24b: a test that could not fail.** Its first holder of the sandbox's cadence read the source as text and passed with the rule broken; my round-1 brief had let "held by no test" stand; and my own first sandbox check had no power (it ran without the spigot, and a substep's index enters the solver through the spigot alone, so the mutation changed no line). Fixed by moving the cadence into code a test runs (`a24685d`) and by a check with the spigot on, in which 109 of 132 lines differ under the mutation (`tests/perf/liquids/layer/sandbox_cadence_check_result.txt`).
- **Three statements to the owner on 2026-12-27 were corrected the same day**: which part of the tick total a figure belonged to; the import time I had put on the CSV records (`ed6605c`'s message says more than was shown: the slow import was this machine's load); and "at rest under 1 ms", which was a headless figure.
- **The signal guard refused or timed out on commands several times over the two plans.** None of the commands signalled anything. The cases: the spikes' seats (commands writing report text that named the stop commands; about ten time-outs, after which one seat ran a script's commands one at a time, the same work by another route, told then); a read-only scan of mine (R360: not sent again); task F2's seat (a report written by a shell command: not rerun, written with the file tool); and one command of mine that wrote a script and ran it in one go (R445: I did what the guard's own message says, the script written in one command and run in the next, and took that text as the owner's word on this kind of refusal). No refusal in the liquids plan's closing stretch.
- **Between F8 and F9** the device ran the first law's settle with S33 at the boundary, which is neither law, for one task's length: a consequence of the plan's own task order (R438); F9 closed it.
- **K11** (the settle stage's time on the device) is recorded met on both drivers from takes at a machine load under 4 (`e92a8b2`: 1.45 and 1.40 ms for 3.0); takes under the heavy load of other projects' runs are kept in the record as not measured.
- **Ledger clock times**: several were written minutes ahead of the clock and corrected.

## 8. For the owner to read

- **`CLAUDE.md` gained lines in Task 24** (`8475983`, `86b74f1`): the integration runner's commands on both drivers with the rule that a change shown to be of comments alone owes no windowed run, the liquid probes of record, and the forms probe on both drivers. They are instructions every later session will follow.
- **`tests/COVERAGE.md`, Part D**: the liquids design's coverage matrix, 194 rows.
- **`tests/perf/liquids/REPORT.md`** and **`tests/perf/liquids/settling/REPORT.md`**: the measured record of both plans.

## 9. Decided by the owner on 2026-12-28

The owner answered every question of section 2 on 2026-12-28. `owner-decisions-2026-12-28.md` beside this file has each question, the answer in the owner's words and what was done. In short: the branch merged into `experiment/blocky-grid` locally (the step after this section's commit: a tree of `experiment/blocky-grid` that holds this section is the merged one); four liquids and the sliver set accepted as known limits; the passes to be made faster in GDScript (a work of its own, behind the merge); Task 22c left unbuilt; the jet's measured figures the record, the figure of 10 cells a known limit; the six `@warning_ignore` lines of `src/main.gd` removed and the guard widened to every script; the two working folders and the nine scratch worktrees archived into `docs/superpowers/sdd-records/` and then deleted; the playtest on 2027-01-03; my offer of 2026-12-15 closed with nothing run. Sections 1 to 8 above stand as written on 2026-12-27: where one says "not yet decided by the owner", this section and that file say what was decided.
