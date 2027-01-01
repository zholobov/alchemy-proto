# Round 3 of the pass-speed plan: its records (rules W6 to W10, forms F10 to F12)

The working folder of the plan `docs/superpowers/plans/2026-12-31-pass-speed-round-3.md` (`.superpowers/sdd/2026-12-31-pass-speed-round-3/`, git-ignored), archived on 2026-12-31. The design is section 16 of `docs/superpowers/specs/2026-12-28-pass-speed-design.md`. The owner asked for the round on 2026-12-31 at about 01:30 with "start all three in parallel now": more test hygiene (done, merged and pushed that morning), this third speed round, and a measuring spike on per-cell powder marks (done; its record is `tests/perf/passes/spike-4/`, committed on this branch as `7031aeb1`; the owner's answer: "sand marks idea after playtest", nothing of it built). The round is five speed rules (W6 to W10) and three rewritten forms (F10 to F12) in the cell world's CPU passes, every result identical.

Branch `feature/pass-speed-round-3`, in the worktree `.worktrees/round-3`, from `experiment/blocky-grid` at `0a534e6`. The base `940a540` (the hygiene plan) was merged in at `84a3a184`. The head before the archive's own commits is `db28af6c`. **Merged into `experiment/blocky-grid` by a fast-forward and pushed, on the owner's word "merge and push" (2026-12-31, about 20:58), given before the playtest of 2027-01-03; the timing runs of record were still owed then, and were made in the night to 2027-01-01 (open item 1).** The feature branch itself is not pushed. `CLAUDE.md` was not edited by the plan: `claude-md-suggested-wording.md` holds the wording of three bullets, which was applied after the merge on the owner's word (2026-12-31, about 22:00).

## What is here

- `progress.md`: the ledger, with the controller's rulings PS3-R1 to PS3-R22, in order with times. It is the authority for what happened.
- `rulings-for-the-owner.md`: the 24 rulings (22 while the plan ran, two after the merge for the runs of record), each with what it decided and what it costs if wrong.
- `final-review.md` (the whole-branch review; Fable, high effort) and `final-fix-rereview.md` (the fix wave's scoped re-review; Sonnet, high effort), each word for word.
- `claude-md-suggested-wording.md`: the new text of the three `CLAUDE.md` bullets the round makes out of date (the rules item, the forms item, the marks item), for the owner to apply or not.
- `2026-12-31-pass-speed-round-3.tar.xz`: every other file of the folder under the path it had there: the briefs (`task-N-brief.md`, `final-review-brief.md`, `final-fix-brief.md`, `task-10a-brief.md`, `task-10b-brief.md`, `task-10b-additions.md`), the implementers' hand-backs and the task reviews saved word for word, `reports/`, the review packages (`review-<from>..<to>.diff`), `final-review-parked.md` (the nineteen items the whole-branch review triaged), and the logs: `logs/task-1/` to `logs/task-9/`, `logs/final-review/` (with the reviewer's fuzz source), `logs/final-fix/`, `logs/merged-base/`, `logs/exp-bridge-lines/`, `logs/controller/`, `logs/final-head/` (the whole suite on `db28af6c`), `logs/merged/` (the whole suite on `58cc722f`, before the merge).
- `pack_pass_speed_round_3.py.txt` and `pack-report.txt`: how the archive was made and proven.
- `runs-of-record/`: the papers of the text round that brought the record to the timing gates' runs of record (2027-01-01): the implementer's brief, report and hand-back, the review's brief, the review and its hand-back, the re-checks and their hand-backs, word for word, and `README.md` there, which says what each is. The runs' own logs and the controller's account are under `tests/perf/passes/gates/round-3/logs/`.
- `after-the-merge.md` and `after-the-merge-logs.tar.xz`: what was done after the merge on the owner's "do the recommendations" (2026-12-31, about 22:00): the `CLAUDE.md` wording applied, the merged code measured for the playtest checklist, and the integration runner windowed on both drivers (12 of 12 on each, the first runs on the device with round 3 in). Not part of the plan's ledger, which was closed before.

## What was done

**The eight** (names, commits, switches and counts as `tests/perf/passes/REPORT.md` (9.2) gives them; each with a differential or a count test, a mutation check and a scene in `tests/unit/test_pass_speed_soak.gd`):

| | What it passes by or folds | Commit | Switch | Count |
|---|---|---|---|---|
| W6 | the powder pass returns at its head when no chunk is active | `cd8b0bfd` | `PowderPass.head_return` | `PowderPass.substeps_begun` |
| W7 | a powder substep in which no chunk holds powder passes its walks by | `cd8b0bfd` | `PowderPass.skip_unheld` | `PowderPass.substeps_walked` |
| W8 | `ChunkSleep.begin_tick` with no chunk marked fills its two arrays | `8122107a` | `ChunkSleep.quiet_fill` | `ChunkSleep.quiet_begin` |
| W9 | the boundary's relaxation passes by a cell whose chunk is neither active nor marked | `6cb603d5` | `HeatPass.relax_by_marks` | `HeatPass.relaxed_cells` |
| W10 | the gas snapshot passes by a chunk that only a neighbour's mark woke, while a chain of looks stands | `7fe4790a` | `GasPass.snap_by_marks` | `GasPass.snap_passed` |
| F10 | a pair's clamp is tested before its conductivities are formed | `8ae3c16f` | none | `HeatPass.clamped_pairs` |
| F11 | the rise's feeding test (`_feeding_slot`, `_lift`) is written into its walk | `6b040547` | none | `GasAdvection.rise_origins` |
| F12 | the fall's and the roll's speed factor in one walk of the target (`PowderPass._speed_walk`) | `2821b2e8` | none | `PowderPass.speed_walks` |

W9 and W10 read the marks strictly, as W4 of round 1 does (design 16.7 says what a writer of the world owes them). F11 and F12 write law statements again in place, each copy marked `# In place:` and held by a differential (ruling PS3-R2).

**The other tasks.**

- **Task 8, the gates' scripts** (`7957b436`, fix round `14066254`): the equality gates E4 and E5 and the scripts of the timing gates M1, M2, M4 and M5, with a README and logs, under `tests/perf/passes/gates/round-3/`. The whole-branch fix wave added the parts' takes (`parts.sh.txt`, `parts.py.txt`); the controller added `session.sh.txt`.
- **Task 9, the coverage audit** (`92ff1a45`, fix round `c7ed26f2`): a block of rows in `tests/COVERAGE.md` for every claim of design 16.5 to 16.7 (28 rows after the fix round: 22 `pinned`, 6 `comment (no test)`). It found two gaps and closed them (`gas_snap_reference_never_starts_chain`: nothing held that a reference never starts W10's chain; `heat_relaxed_cells_second_run_in_a_tick`: W9's equal-ticks side), and added four tests the controller's pointers asked for (`soak_set_rules_writes_every_switch`, `soak_set_references_carries_every_switch`, `heat_clamped_cell_let_through_is_the_reference`, `substance_data_densities_not_negative`).
- **Task 10a, section 16 as built** (`367828fa`): 29 differences between the design's text and what was built, each with its source, and the wording file for `CLAUDE.md`. Text alone.
- **Task 10b, the record** (`4e005933`, text round `db28af6c`): `tests/perf/passes/REPORT.md` section (9), the gates' row and `Run:` line in `tests/COVERAGE.md`, and a clause of the design's section 16.
- **The whole-branch review's fix wave** (`618bc88d`, `3e352c14`): seventeen items (below). No statement under `src` changed in it: two comments, shown to be comments alone.
- **The base merged in** (`84a3a184`): the hygiene plan's tests and documents, no file under `src`, `data` or `tests/perf`. The whole suite on the merged tree: 1183 of 1183.

## What the logs show

**Equality** (all green; every run through `tests/godot_safe.sh`, no script error in any).

- **Gate E4, run twice** (`tests/perf/passes/gates/round-3/logs/e4-*`): on `2821b2e8` (Task 8) and again on the fix wave's head `3e352c14` (`cb17ae5d`). Both times the 16 hash lines equal `h_base.txt`, the gas probe's normalised lines equal round 2's base, and the paint probe's normalised lines are equal on `start` and `head`, its state hashes the record's.
- **The unit suite:** 1154 at the round's start, 1173 behind the eight (`2821b2e8`), 1179 behind the coverage audit, 1180 behind the fix wave, 1183 on the merged branch (`84a3a184`) and again on the head before the archive's commits (`db28af6c`, 17:19 to 17:25) and on the head the merge was made from but for the archive's closing copy (`58cc722f`, 20:59 to 21:07); each time all passed, no warning, no script error.
- **The integration runner, headless,** on the merged branch at `4e005933`: `Total: 12  Passed: 1  Failed: 0  Skipped: 11`, as on `2821b2e8`. No windowed run was owed: no stage's text changed. One was made after the merge all the same, on both drivers: 12 of 12 on each (`after-the-merge.md`).
- **The reviewer's fuzz** (whole-branch review): six seeds of 2 500 hand-driven operations a variant, round 3's five switches on against off, with W10 passing 1 460 480 cells by in the variant whose chain never broke: no difference wherever one sleeper drives the world.
- **No Godot run of this plan crashed the engine.** The count of crash reports stood at 2 (both older) at every check until 17:14 on 2026-12-31. A third report was written at 17:18:23 (a Godot process launched at 17:18:16 that aborted six seconds later, its parent already gone). This plan ran no Godot then: the controller's last run before it ended at 17:04 and its next began at 17:19:45, and the one agent alive at that minute (the writer of this page) made reading commands and one file write, which the controller checked call by call (the ledger's line on it). Other projects' sessions were running Godot on this machine all day; the report names no project.

**Timing** (`tests/perf/passes/REPORT.md` section (9); `tests/perf/passes/gates/round-3/logs/record.txt`, the controller's account of the runs of record). The runs of record were made on a quiet machine in the night to 2027-01-01 (a one-minute load under 3 before every take of record), on trees `start` `0a534e6`, `head` `3e352c14` and `base` `40d9f59`: M1 in the night's run of `session.sh.txt` (04:34 to 04:38), M4, M5 and M2 by a second watcher that ran each gate's script whole behind a quiet reading and set aside, by the loads alone, an attempt whose summary held a line INDICATIVE (M4 one attempt set aside, M5 four, M2 none; each read inside its bounds too). Medians in ms, head over start, from `logs/summary.txt`, with the loaded session's ratio beside each:

| Gate | Figure | start median | head median | head/start | Bound | The loaded session (indicative) |
|---|---|---|---|---|---|---|
| M1 | `moving` tick | 26.112 | 23.217 | 0.8891 | at most 0.92 | 0.8899 |
| M1 | `layered_moving` tick | 26.294 | 23.345 | 0.8878 | at most 0.92 | 0.8670 |
| M4 | bridge `rest` tick | 0.575 | 0.091 | 0.1581 | at most 0.35 | 0.1541 |
| M4 | idle pool, no chunk marked | 0.536 | 0.054 | 0.1007 | at most 0.30 | 0.0997 |
| M5 | sand block, whole tick | 18.066 | 13.835 | 0.7659 | at most 0.83 | 0.7530 |
| M5 | sand block, powder pass | 6.596 | 3.703 | 0.5614 | at most 0.67 | 0.5530 |
| M2 | gas pour, tick 1 | 12.517 | 9.143 | 0.7304 | at most 1.10 | 0.7343 |
| M2 | gas puff, tick 1 | 10.053 | 8.031 | 0.7988 | at most 1.10 | 0.8093 |
| M2 | idle, marked every tick | 5.388 | 4.566 | 0.8474 | at most 1.10 | 0.8464 |

The summary prints each of the nine "the ratio is within the bound" and no line INDICATIVE. The loaded session of 2026-12-31 (150 takes, 16:38:01 to 16:51:10, every take `exit 0`; one-minute load 6.02 to 9.87, other projects' Godot runs all day, not this session's to stop, after a wait of two hours from 14:37 that never read a load under 3) read every ratio inside its bound too; its summary printed every one as INDICATIVE, and it stays as the earlier, indicative reading (`tests/perf/passes/gates/round-3/logs/session.txt`).

**The bridge's lines** ((9.10)). In the loaded session's parts' takes the bridge's build, apply and handoffs read 3.3 to 7.9 percent more on `head` than on `start` in both moving scenes, plain and timed (twelve pairs), though the round changed no file of the bridge: five files under `src` changed (the sleeper, advection, and the gas, heat and powder passes) and, of the probes, the two timed doubles alone. The whole tick was still less on `head`. The controller's experiment (16 takes, loads 9.46 to 12.02): the head tree against a copy with round 3's five switches off, hashes equal; the build read 8.088 against 8.318 in the plain block and 8.189 against 8.053 in the timed one, the ranges overlapping. The rules' passing-by does not show as the cause. **The night's takes do not read it** (indicative for their load): the parts' takes, at load 2.86 to 4.73, read the three lines equal on `start` and `head` to a hundredth of a millisecond in both moving scenes, plain and timed (`moving`, plain: the build 6.374 and 6.369, the apply 1.345 and 1.343, the handoffs 0.564 and 0.563); the takes on each of the nine trees (`start`, the seven code commits, `head`; load 2.75 to 6.56) read the build's least take at 6.27 to 6.45 ms on every one. **No run shows what made the loaded session's reading**, and none is asserted.

**What is left of the tick** ((9.11), the night's parts' takes on `head`, indicative for their load). In `moving` (23.026 ms with `--parts`) gas is 50.6 percent, the bridge's build 27.7 (the readback's work: 95.7 percent of its cells have new inputs every tick, so passing cells by cannot pay) and heat 12.9. The design's 16.11 calls this the last round of this road: a lower moving tick past it needs a change of result, a new duty on writers, or a road other than GDScript walking the cells, and which is the owner's to say.

## How it was reviewed

The implementers of Tasks 1 to 3, 5, 6, 8, 9, 10a and 10b were Opus at high effort; Tasks 4 and 7 were Fable at high effort. Every task had one reviewer (Opus, high effort); a fix round or a text round had one scoped re-review (Sonnet, high effort).

| Task | Verdict | What it cost |
|---|---|---|
| 1 (W6, W7) | Approved, 4 Minor | one proof (mutation 6 cannot fail) checked step by step by the reviewer; the controller ran mutation 5 on the committed text |
| 2 (W8) | Approved, 3 Minor | the reviewer compared the sha256 at the head of each of five mutation logs with the committed files |
| 3 (W9) | Approved, 5 Minor | blocked for about three hours on a refused edit (below) |
| 4 (W10) | Approved, 4 Minor | stopped before building: the guard was not exact (below); the reviewer tried to break the chain's induction through eleven kinds of sequence and found no break |
| 5 (F10) | Approved, 4 Minor | stopped before building: the mutation table was wrong (below) |
| 6 (F11) | Approved, 3 Minor | the Minors were errors of the report's words; the controller mended the report |
| 7 (F12) | Approved, 2 Minor | a bench of 32 targets by 3 powders, 96 comparisons |
| 8 (gates' scripts) | Needs fixes: 1 Important, 5 Minor | the summary read a failed take's figure; fix round 1, all six addressed |
| 9 (coverage audit) | Needs fixes: 1 Important, 6 Minor | a row left out a proof that leans on densities not negative; fix round 1, all eight addressed |
| 10a (section 16) | Approved, 6 Minor | one Important outside its files: a coverage row untrue of W10 (went to the fix wave) |
| 10b (the record) | Approved, 4 Minor | one text round (PS3-R21), all five items addressed |

**The two places the plan's own text was found wrong.** Each stopped an implementer before any code, each was shown by a logged run, and each was ruled by the controller.

- **Task 4, the guard of W10.** The plan's guard ("the last snapshot was one tick ago") is not exact two ticks behind a `begin_tick` that had no gas run: a stale chunk stays stale and the rule then passes it by (shown through `run`: the two fields differ). It cannot happen through `CellTick`, only in a pass driven by hand. Ruled PS3-R10: the guard is a chain of looks, and the chain alone; the implementer was resumed with it. The plan's section 16.5 was rewritten from the task's report.
- **Task 5, the mutation table of F10.** The plan's mutation 1 (the test's shift made 21) changes counts and no state, its Break line for test 2 cannot happen, and its mutation 6 fails nothing. Ruled PS3-R12: mutation 1 stays and is said for what it is; a mutation 1b (the shift made 23) is the one that breaks a result. From Task 6 on, PS3-R13 lets an implementer re-derive such a mutation and report it, stopping only where the rule or a pinned value is in question.

A smaller mistake of the plan was ruled three times without stopping anyone: a differential the plan says "passes first" holds a clause on a count the rule or form changes, which cannot hold before it (PS3-R8, R9, R11).

**Task 3, the refused edit.** The session's permission check refused twice the edit that writes W9 into `HeatPass._relax` (first as a script, then through the edit tool). The implementer stopped and handed back; the controller neither made the edit nor sent it another way, and asked the owner. The owner's word "approved" came at about 06:44. The implementer made the edit with the edit tool, with no refusal.

**The whole-branch review** (Fable, high effort; range `0a534e6..367828fa`): **no Critical; two Important, neither in `src`; ten Minor; "Ready to merge: with fixes"; none of the rulings PS3-R1 to PS3-R17 judged wrong.** Important 1: a coverage row said W10's chain is off for the first tick behind a load, which is untrue as built. Important 2: the timing summary script could print "within the bound" over takes whose state hashes differ. The reviewer found each of W6 to W10 and F10 to F12 exact by its own derivation from the code (W10 took the most time; PS3-R10 found correct) and by its fuzz. Its one fix wave (17 items, Opus, high effort; `618bc88d`, `3e352c14`): the two Important, Minors 3 to 12, two recommendations (a clause in 16.7 and the wording file, a sentence at `PassSpeedHelpers.sleepers_differ`), one optional test built (`gas_field_refresh_reads_its_own_cell_alone`), and the two parts scripts. Its one scoped re-review: every item addressed, no new breakage; the re-reviewer ran the summary script on altered folders and no figure with differing or missing hashes could read "within the bound".

**Task 10b's review:** the reviewer checked every figure of section (9) against its source (9 ratios, 21 medians, the bridge's table, the derived sand block lines, a token search of every number across 18 sources) and found no wrong figure, nothing called passed, no cause asserted. Its four Minors and the controller's addition (the integration runner's run on the merged branch) were mended in one text round; the re-review found all five addressed.

## The rulings

The controller made 22 rulings (PS3-R1 to PS3-R22) while the plan ran and two after the merge, for the runs of record (PS3-R23, PS3-R24); `rulings-for-the-owner.md` lists each with its cost if wrong, and any is the owner's to overturn. The whole-branch review judged R1 to R17 right; R18 to R22 were made after it and the scoped re-review or the text round read their work. The ones the owner is most likely to want to look at:

| | What the controller decided | If wrong |
|---|---|---|
| PS3-R1 | The plan is taken as the planner wrote it, with its ten open questions; four the owner may want to correct are in design 16.12 (C16: four of the eight do not meet section 9's two-percent letter; C19; C20; C22: no sand block probe) | The choice is one task's text to change before that task is dispatched |
| PS3-R2 | The in-place copies of F11 and F12 are built as planned, on section 15's authority | F12 is the one to drop (the round's largest copy, 15.6 percent of the sand block's tick) |
| PS3-R7 | While Task 3 waited on the owner's word for the refused edit, nothing else was dispatched and no task was taken out of order | The round stands still until the owner answers (it stood still for about three hours) |
| PS3-R10 | W10's guard is a chain of looks and the chain alone; the brief's "one tick ago" clause is dropped | A hole in the induction would show in the soak's comparison of the fields or the reviewer's proof; behind a broken chain W10 stays off (never in a `CellTick`), which costs speed and no result |
| PS3-R16 | The order of what was left: Task 10 split in two, the whole-branch review between the halves, then the timing session, then the record | The whole-branch reviewer did not read the timing; a gate that misses is found after the review and goes to the owner |
| PS3-R18 | The fix wave carries more than the review's findings: the optional own-cell test, two recommendations as text, the parts scripts | A larger fix diff for the one scoped re-review; a parts script that reads a label wrongly gives the record a wrong part |
| PS3-R20 | The timing session was run as it was at the wait's bound (two hours, load never under 3), every figure written as indicative | The record's numbers are replaced in one small text round when the quiet runs come |
| PS3-R21 | Task 10b's four Minors are mended in one text round with a re-check, not left to roll up | One more small text diff and one more re-check |
| PS3-R23 | The runs of record: "no other session running Godot" read as no Godot process above 20 percent of a processor, checked before an attempt and not during it; M4, M5 and M2 taken again gate by gate, an attempt kept or set aside by its loads alone | A run of another session inside an attempt of record would show only in the loads (2.98 the greatest); every attempt set aside reads inside its bound too |
| PS3-R24 | The review's three wording findings on the runs-of-record text round mended by the controller, with a re-check | A controller's edit of the record stands on a re-check alone |

## What is open, for the owner

1. **The runs of record on a quiet machine: made** (how "quiet" was read and how the gates were taken is ruling PS3-R23, the owner's to overturn). In the night to 2027-01-01 the controller's two watchers waited for a quiet reading and made them (`tests/perf/passes/gates/round-3/logs/record.txt`, `logs/summary.txt`): each of the nine figures reads "within the bound" (above). Not made at a load under 3 throughout: the parts' takes and the takes on each commit, which stay indicative.
2. **The bridge's lines** (9.10). The night's takes, at load 2.86 to 4.73 (the parts) and 2.75 to 6.56 (each commit), do not read the loaded session's rise, and no commit keeps a rise of the build; what made the loaded session's reading is not shown by any run. Left, if the owner wants the question closed on a quiet reading: the parts' takes at a load under 3 throughout.
3. **The merge:** done. The round was to be merged only after the playtest of 2027-01-03; the owner said "merge and push" on 2026-12-31 at about 20:58, and `experiment/blocky-grid` was fast-forwarded and pushed (the whole suite 1183 of 1183 on `58cc722f` first). The playtest therefore runs with round 3 in.
4. **The `CLAUDE.md` wording:** done. Applied after the merge on the owner's word "do the recommendations" (2026-12-31, about 22:00): the three bullets of `claude-md-suggested-wording.md` stand in `CLAUDE.md`. Before it was applied its names were checked against the merged tree (every name found, 172 marker lines under `src`, fourteen differentials).
5. **What was seen and not built** (design 16.8, (9.9)), each waiting for the owner: the two ideas that need a new duty on every writer (a mark for each cell written since its last gas refresh, about 0.9 ms of the moving tick; a mark for powder that cannot move, about 3.2 ms of the sand block's awake tick, measured in spike 4, the owner's answer "after the playtest"); W7 tested on the active chunks alone (another rule, not measured by the spike); mending a broken chain of W10 by a snapshot that refreshes every chunk; W9's two further steps; L1 and A3b (too little for the copies or caches they need); and anything that changes a result (design section 10).
6. **A mark counts only on the sleeper the passes are handed.** If a writer marks a cell on one sleeper and a pass is handed another sleeper, the pass sees no mark and can pass by a chunk that was written: the reviewer's fuzz shows the gas field left stale when a heat run is handed a second sleeper, and W4 of round 1 has the same exposure. No `CellTick` does it (it makes one sleeper). Nothing was built for it: the record calls it a margin taken away, not a duty added.
7. **The parked items the whole-branch review left standing** (its triage; each is in `final-review-parked.md`): `chunk_sleep_quiet_fill_is_the_walk` does not assert `quiet_begin` 0 behind a marked tick (another test pins it) (1); one long comment wrap, three ragged ones and one 77-character comment line (2, 7, 10); `_relax` compares its list twice a call, a statement change under `src` not worth re-running the gates (3); W9's guard has no clause on `props`, as W4 and W10 have none, and `CLAUDE.md` puts a changed row under `mark_all()` (4); the timed powder double walking a refused substep is seen by no test, time only, the coverage row says so (12); the skip's markers name three functions of the five it stands for (13); the induction's three cases sit in one chain of sentences (19). Two more from the rulings: **PS3-R19**, the limit of the own-cell test: it would not catch a refresh that reads another cell's cached field words, nor a world array none of its writers touch (the premise holds today for every array a refresh reads; the remedy is one more witness); **PS3-R22**, one word: the sentence at `REPORT.md` (9.6) gives "64 chunks active after the paint" without naming the scene, which is `stroke` (by the sub-section's head).
