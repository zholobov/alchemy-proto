# Scoped re-check of fix commit 2d365f9 (base 5c7652d): the lost read's pools and read counts

Reviewer: one scoped re-check, 2026-12-23. I changed no file of the repository except this report, made no commit, ran no Godot process, dispatched no subagent, pushed nothing and stopped no process. Scratch files: `/private/tmp/claude-501/s/920716249564/scratchpad/t17-recheck/` (`noncomment.txt` holds the mechanical listing used in check 1, `v2.txt` and `m2.txt` the masked result lines of check 7).

## Verdict

**All findings of the review (I1, M1, M2, M3) are addressed: yes.** No Critical and no Important finding remains. Three Minor findings, all in the record's prose (task17.md): sentences that say a little more than the logs show. None touches code or an expected figure.

## Findings by severity

### Critical

None.

### Important

None.

### Minor

**N1. `task17.md:86` still gives two differences to the settle stage as a fact.**
Quote: "`liquid_parity_stages`: 2 (as at the base), ... (whole substeps, the settle stage 14b: Tasks 18 to 20)." The sentence is unchanged from the base commit's record (5c7652d, line 84). The two differences are printed whole and name `cell_start[18]` and `particles[1]` after substeps; no line says which stage makes them. This is the inference the review's I1 asked the record to stop stating (its wording: "whether they are stage 14b's is not shown"). The fix corrected the paragraph below it (line 94) but left this parenthesis.
Fix: "(whole substeps; the stage that makes them is not shown by any line)", or keep "Tasks 18 to 20" as the plan's assignment and say it is the plan's, not the log's.

**N2. `task17.md:133` says each of the three remaining `liquid_lost_read` differences is "a substep's state".**
Quote: "`liquid_lost_read`: FAIL with three differences and nothing else, each a substep's state". The table row at line 158 has the same reading ("three yes"). The three lines are verified present and complete in both fix-2 logs ("3 difference(s)", all printed). Only the first (`cell_start[41]` after the tick's substeps) is a state. The second is the driver's counts of substeps run and skipped ([1, 42, 6] against the twin's [1, 44, 4]); the third is clause 3's flag "the tick is the twin's" (0, not 1). They arise after substeps, which is what the lines show; "a substep's state" and, below, the table's "yes" are a reading. The record does not say "settle stage" here, so this is mild.
Fix: "each after substeps run" in place of "each a substep's state", and "after substeps" in the table's column.

**N3. `dead_slot_pool`'s new docstring sentence is one overlong line** (`tests/integration/liquids/test_liquid_parity_apply.gd`, about line 1150: "particles of 60_000 are no slivers), so it wakes nothing; and with the solver's count set"). The text is true; the other docstrings in the file are wrapped near 80 columns. Cosmetic.

Nothing found under src/, no `project.godot` in the commit, no `@warning_ignore` added, no expected value copied from the twin.

## The eight checks

### 1. No expectation moved (verified mechanically and by reading)

I listed every `+`/`-` line of the four files (`git diff -U0 5c7652d 2d365f9`) that is not a `#` or `##` comment: 41 lines with the headers (`noncomment.txt`). Every one of them:

`tests/integration/liquids/test_liquid_lost_read.gd`
- `const POOL_AMOUNT := 20_000`: new constant for fixtures (allowed).
- `DOWNLOAD_READS` 1 + 1 + 49 to 1 + 1 + 54; `SLOW_READS` 1 + 1 + 1 + 48 to 1 + 1 + 1 + 53: the two constants of R304 (the only expectation changes).
- `pool()`: `put(... 1000, 10)` to `put(... POOL_AMOUNT, 10)`: laid amount (allowed).
- Eight spawn requests `"amount": 500` to `POOL_AMOUNT`, in `sync_read`, `fault_read`, `checks_by_read`, `live_read`, `refused_writes`, `proof_answered`, `upload_in_doubt`, `check_named_behind_an_apply`: requests (allowed). No 500 is left in the file.
- Four `U._pool_tick(x)` to `U._pool_tick(x, U.LAID, POOL_AMOUNT)` (clause 11, `halted_apply` and `halted_apply_without_entries`): argument added to a fixture call (allowed).

`tests/integration/liquids/test_liquid_parity_apply.gd`: no non-comment line changed (docstrings only).

`tests/integration/liquids/test_liquid_parity_readback.gd`: one line, `compare_hold_mark`'s three live particles `1000` to `20_000` (laid amount, allowed). Its wanted `[21, 0, 0, 1, 8, 1]` is not in the diff.

`tests/unit/test_liquid_lost.gd`: `_pool_tick` gains `drop: int = DROP` (parameter) and its body uses `drop` where it used `DROP` (allowed).

No changed line alters an expected value, list or message other than the two R304 constants. The expected tables of `check()` (the lines that read `[DOWNLOAD_READS, DOWNLOAD_READS, DOWNLOAD_READS, 1, 2, DOWNLOAD_READS + 3]`, `[SLOW_READS, SLOW_READS - 1, ...]`, `[0, 52, 1, 4, 4]` and the rest) are not in the diff. The literal 52 in `[0, 52, 1, 4, 4]` is the cover 3 + 1 + 3 * 16, not a read count. A grep of the committed file for 48 to 59 outside comments finds only that 52 and the two constants.

### 2. R303's amounts hold the premise (worked by hand, against `stage_merge_split.gd`)

The rule in force (`src/liquids/twin/stage_merge_split.gd`): per cell, mend (a live particle under SIZE_MIN_Q = 16 384 with a live partner of its key, sum at most SIZE_MAX_Q = 262 144), then merge if more than MERGE_ABOVE = 16, then the split pass (above SIZE_MAX_Q always; above 131 072 when the cell holds fewer than SPLIT_BELOW = 4).

- `pool()`: three of 20 000 in cell 5. None is under 16 384, none above 131 072, count 3. Behind a request of 20 000 the cell holds four (80 000): still no sliver, no split, 4 under 16. The fault lines' 3 and 4 stand. The energy edits (`add_set_energy`) change no amount. Users checked: `checks_by_read` (3, then 4 behind a spawn), `live_read` (the device holds 4; the cover 3 + 1 + 3 * 16 = 52 is count arithmetic), `check_named_behind_an_apply` (4), `sync_read`, `fault_read`, `refused_writes`, `proof_answered`, `upload_in_doubt` and `read_stages_nothing`/`load_ends_it` (no spawn, or the twin's own state compared). `upload_in_doubt`'s `other` state lays one sliver of 700 alone in cell 6, but it is uploaded and downloaded, never applied, so the walk does not touch it.
- Spigot clauses (`on` is true in four of them): the apply hands the spigot dictionary but the spigot's particles come in the substeps; the apply's walk sees only the pool and the entry. No count a fault line names depends on it.
- `refused_batch` borrows the case `edits_two_batches` of `LiquidApplyStates.cases()`; it compares the device with the twin and holds no count of its own, so the mend (both sides do it) cannot move it. It is absent from the fix-2 differences.
- `compare_hold_mark`: a dead particle and three of 20 000 in cell 5, an apply that hands nothing. No sliver (the dead one is not live), nothing above 131 072, 3 under 16: it reshapes and wakes nothing, and the wanted `[21, 0, 0, 1, 8, 1]` stands. Both fix-2 logs show the figures as `[21, 0, 0, 1, 8, 1]` (round 2 got `[21, 1, 1, ...]`, the base `[21, 1, 0, ...]`, as the record says).
- Clause 11, `U._pool_tick(solver, 254, 20 000)`: sixteen drops of 20 000 in cells 0 to 14 and fourteen in cell 15 (15 * 16 + 14 = 254). A cell of sixteen holds 320 000 of the cell's 1 048 576. Count 16 is at MERGE_ABOVE, not above it, so no merge. Drops are no slivers, so the mend joins none of them. The first boundary's apply takes two of the ten paints (256 slots, two free), by amount order the paints 3000 and 3001, which are slivers with partners of their key (water, liquid) in cell 5. The cell reaches 18; the mend takes the lowest-index sliver, joins it into its lowest-index partner (a drop, at a lower index than the spawned slot), 23 000 then 26 001, each at most SIZE_MAX_Q and no sliver, and the cell is back at 16: 15 * 16 + 14 = 254, the fault line's figure. The merge (16 is not above 16) and the split (nothing above 131 072) do nothing. The header's sentence says exactly this and its arithmetic is right. In the halted-call clause (`halted_apply`) the device's apply does not run at all, so the mend plays no part and the rows handed again are paints, unchanged.
- The census log (`sweep_probe_task17_fix1.log`) agrees: `lost_read pool: [0, 0, 0]`, `pool tick windowed: [0, 0, 0]`, `pool tick default: [254, 0, 0]` (slivers with partners, above spawn amount, above SIZE_MAX).
- The fix-2 windowed logs hold no line of the clause-11 fault line and none of "the read logged [], not" (checked by grep, 0 each).

### 3. The `drop` parameter (verified by grep)

Call sites of `_pool_tick`: `tests/unit/test_liquid_lost.gd` lines 369, 376, 440, 446, 455, 504, 509 and `tests/unit/test_liquid_bridge_rest.gd` lines 1378, 1977: none passes a third argument (two of them pass `LAID_FAR` as the second). The windowed `test_liquid_lost_read.gd` passes `(U.LAID, POOL_AMOUNT)` at four sites. The default `drop := DROP` keeps every headless call as it was. Unit suite: 1 039 run, 1 039 passed.

### 4. R304's constants and the hold (verified)

- `LiquidGpuFrame.buffer_rows` (`src/liquids/liquid_gpu_frame.gd:441`) returns 54 rows (counted by hand and by pattern). Commit 4aee27a added `cell_sub_condensed`, `rest_liquid`, `cell_slab_amount`, `p_air`, `slab_order` (the diff of that commit shows the five lines added), so 49 before.
- `used_words`: particles hold `live * WORDS`, `cell_particles` holds `listed`, every other row all its `words`. On the 2x2 state of `escaped_past_the_room()` (`blank` builds no lists, so `cell_particles.size()` is 0; one particle laid) `cell_particles` is the one row with no word; every other row is sized by cells, faces, the substance table, keyed or merge counts and is above 0. On the 4x4 pool with `LiqCellLists.run` (3 live, 3 listed) all 54 hold a word. So 1 + 1 + 54 = 56 and 1 + 1 + 1 + 53 = 56, as committed.
- The new test `_test_lost_read_counts_follow_buffer_rows` (`tests/unit/test_liquid_gpu_frame.gd`, listed in `run_tests` after `_test_buffer_rows_cover_state`): it fails when a row is added to `buffer_rows` without a recount: **yes**. It computes `1 + 1 + rows holding a word` and `1 + 1 + 1 + rows holding a word` from `LiquidGpuFrame.buffer_rows(...)` and `used_words` on `TestLiquidLostRead.pool()` after `LiqCellLists.run` (clause 8's own state: `download_reads` does `pool()` then `LiqCellLists.run`) and on `LiquidReadbackStates.escaped_past_the_room()` (clause 9's: `slow_road_reads` and the seam clause use it), and compares to the two constants. A new array of LiquidState must be a row (the neighbouring `gpu_buffer_rows_cover_state` holds that), and a new row sized by grid, slots or table holds a word on both states, so the expectation rises and the constants no longer equal it. It would not notice a row that holds no word on both states, nor a change in the fixed "1 + 1" or "1 + 1 + 1" part (the docstring does not claim it would). The docstring is true to the code (what it holds, which states, the history with 4aee27a, "Break: add an array to LiquidState without recounting").
- Red log `unit_task17_fix2_red.log`: `[FAIL] lost_read_counts_follow_buffer_rows ... = [56, 56], ... (54 rows); got [51, 51]: recount the two constants there`, wrapper: "no script error". 51 = 1 + 1 + 49 and 1 + 1 + 1 + 48, the old constants, so the red run was on the old constants. In `unit_task17_fix2.log` the same test passes (line 197).
- The report's statement that the test's figures were already formed from the constants holds: no hand-edited 51/50/53/54/58 expectation is in the diff (check 1), and the committed `check()` forms its rows from `DOWNLOAD_READS` and `SLOW_READS` (`DOWNLOAD_READS + 3`, `2 + DOWNLOAD_READS`, `DOWNLOAD_READS - 1`, `SLOW_READS - 1`, `1 + SLOW_READS - 1 + 2`). Remaining numbers 48 to 59 in the file are all in comments or docstrings, and each is right: 56 = 1 + 1 + 54; 53 arrays; the 55 reads behind the buffer's own; 58 = 1 + 55 + 2; clause 15's 58 = 2 + 56; clause 17's 55 = 56 - 1 and the 56th read is `merge_solute_amt_b`, the last row; clause 16 f's 56. No leftover literal count in code.
- The all-lines log of fix 1 shows the failure these constants caused (`8: [56, 56, 56, 1, 2, 59], not [51, 51, 51, 1, 2, 54]`, `9: [56, 55, 55, 2, 1, 58], not [51, 50, 50, 2, 1, 53]` and the rest) and the fix-2 logs show none of it.

### 5. M2's guard (read; no run shows it red)

`_test_shaders_names_clear_of_metal_functors`: `offenders` is filled exactly as before from `TestStaticGuards.glsl_functions` against the 19 names, and `ok` still requires `offenders.is_empty()`, so a function of one of those names still fails it (by reading; I could not run it, and the commit has no red log for the new form). It no longer holds 32: `ok` requires `read == listed and listed > stages`, with `stages = LiquidDispatchPlan.STAGE_FILES.size()` (28; the directory holds 28 `.glsl` and 4 `.glslinc` = 32 listed). A new `.glsl` or `.glslinc` file raises `listed` and `read` together and, if it is a stage, `stages` by one too, so it passes with no edit (Task 18's `liq_settle.glsl` and `liquid_settle.glslinc` give 34 listed, 29 stages). "Every file listed was read" is real: `listed` is incremented before the read, `read` after a `text.is_empty()` check, so an empty or unreadable file makes them differ; a missing directory gives 0 listed and fails `listed > stages`. It is not a number compared with itself. What it does not do: it cannot tell a file whose text is read from one whose names the regex misses, and the docstring says so honestly (one-word return types void/bool/int/uint/integer or bool vector, unindented, name and "(" on one line; it names the two-word, other-type and next-line forms as missed). A global constant of one of the names is not named in the docstring; the review's M2 listed it as unmeasured, so this is not a defect. The guard passes in `unit_task17_fix2.log` (line 740).

### 6. M1 and the comments (worked from the fixtures as laid)

- `dead_slot_pool`: thirteen of 60 000 in cells 0 to 4 (13 under 16, none under 4 particles, 60 000 no sliver, under 131 072), then a dead particle and one of 1 000 in cell 5. The dead one is not live, so the sliver has no partner and stays; the apply drops the dead slot and mends, merges and splits nothing and wakes nothing. The new sentence ("neither mends, merges nor splits (cell 5's one sliver has no live partner, and the particles of 60_000 are no slivers)") is true. Style: that line is overlong (N3).
- `stale_items`: three of 1 000 in each of cells 5, 6, 7. The first apply (energy edits) mends each cell: 1 000 + 1 000 = 2 000, then + 1 000 = 3 000 (still under 16 384, but alone, so it stays): one particle of 3 000, as the twin's does. The second apply's remove (`add_remove(5, WATER, LIQUID, 700, 3000)`: 700 of the cell's total 3 000), add and energy then walk one particle. True. "The second batch's one item and three rows" is the clause's own claim and its dispatch figures are unchanged (`liquid_parity_apply` passes).
- `crowded_pool`: 250 particles of 600 000 (above SIZE_MAX_Q), 256 slots. The tail's requests spawn entries of about a cell each (8 * 1 013 623 in cell 3 per `TAIL_SECOND`), above SIZE_MAX_Q too. The first apply empties cell 0 (16 killed, 234 live, 22 free after compaction) and takes 22 entries into the 22; the second empties cell 1 and takes 16 into 16. The pool is full behind both spawns, and the split needs a free slot, so no split, before or under the rule. True.
- Lost read's header (clause 11 and the numbered clauses 8, 9, 15, 16 f, 17): clause 11's sentence is true (check 2). The counts in clauses 8, 9, 15, 16 f and 17 are true as derived in check 4.
- `compare_hold_mark`'s comment and the readback header ("three live ones of 20_000, no sliver and none above the spawn amount") are true (check 2).

### 7. The record against the logs (verified by grep)

- `windowed_vulkan_task17_fix2.log` and `windowed_metal_task17_fix2.log`: each "Total: 11  Passed: 4  Failed: 7  Skipped: 0"; `[PASS] liquid_parity_apply` (the record's clause-1 times, 45 219 ms and 46 156 ms, match); `liquid_lost_read` "3 difference(s)" with the three lines the record quotes; 0 lines of "the read logged [], not" and 0 of "the slow road's write-back"; wrapper's last line "godot_safe: no script error (Godot's exit status 1)." and `exit 1` on both. The Metal log holds one `WARNING: Never signaled fence.` (the record says the Metal log carries it, as the base's does). The masked result lines of the two logs are identical (11 lines compared).
- `unit_task17_fix2.log`: "Total: 1039  Passed: 1039  Failed: 0", no WARNING or SCRIPT ERROR line, wrapper "no script error (Godot's exit status 0)". `integration_task17_fix2.log`: 11 run, 1 passed, 10 skipped. The fix-1 totals (1 038; 11 / 4 / 7 on both drivers) also match.
- The crowd's nine figures and the sandbox's wait in the record's tables match the logs (Vulkan fix 2 3 950 us max 3 957, load 1.74; Metal fix 2 1 822 us max 4 028, load 2.45; fix 1 Vulkan 22 744 us at load 37.99; M3's base 1 828 us at 6.85, round-2 3 961 and 3 919 / 3 955). The newest crash report in `~/Library/Logs/DiagnosticReports/` is still of 16 December.
- The all-lines log shows `liquid_lost_read` with eleven differences, three states and eight read-count lines, as the table says; the readback's 34 differences name no hold-mark figure.
- Claims beyond what the logs show (the question asked): N1, N2 above. The record's final tally, the all-lines table's other rows and the boundary row are hedged (the boundary row says "by inference"; the scenarios row says "not told apart by any line; the pins are Task 20's to re-take"). I found no sentence in the fix section that says the remaining differences are shown to be the settle stage's; the settle attribution that remains is line 86 (N1), a pre-existing sentence, and the phrase "device's run before the settle laws" in the scenarios row, which its own hedge covers. The line-94 paragraph is exact: lines past each test's eighth were not shown.

### 8. Nothing else (verified)

- `git diff 5c7652d 2d365f9 -- src project.godot` is empty: no file under src/, `project.godot` not in the commit (it is modified in the working tree, as at the start, and not committed).
- `@warning_ignore`: the only added hits are inside the committed logs' guard line (`guard_integer_division_off_no_warning_ignore`); none in code.
- No expected value is the twin's output copied: the only changed expectations are the two constants, derived from the frame's row list; every other change is a laid amount, a request or a parameter.
- The untracked `tests/perf/liquids/settling/diagnosis/device/task-17/` is not in the commit and is not mine.

## What I did not verify (⚠️)

- ⚠️ I ran no Godot process, as ordered. Every statement about a run rests on the committed logs. That the new `shaders_names_clear_of_metal_functors` still fails on an offending name is read from the code (the `offenders` part is unchanged); no log shows the new form red. The pass of the red unit test and the guard is read from the logs, not rerun.
- ⚠️ The by-hand work of check 2 is against the twin's `stage_merge_split.gd`. The device's stage is a transcription of it (the review of 5c7652d verified that); I did not re-read the GLSL. The windowed logs (no clause-11 fault-line difference, no "read logged []") are the evidence that the device agrees at these fixtures.
- ⚠️ Whether the three remaining `liquid_lost_read` differences, and the other test's remaining differences, belong to the settle stage is not shown by any log and I did not try to show it (inferred only that nothing in them is the size rule's: the pools hold the premise and no mend can occur at these fixtures).
- ⚠️ `refused_batch`'s case `edits_two_batches` (from `liquid_apply_states.gd`) and the parity scenes the sweep marks "nothing owed" were not worked by hand; they compare with the twin, which applies the same rule, and none appears among the differences. The sweep's table in the record was not re-derived row by row; I spot-checked the census log and the rows touching hard-coded figures (`compare_hold_mark`, `pool()`, `_pool_tick`, `dead_slot_pool`, `stale_items`, `crowded_pool`).
- ⚠️ The crowd and sandbox figures were compared with the logs for the rows named above (all matched), not every cell of every table.

Statements marked "verified" above are from reading the diff, the sources or grep of the logs; "by reading" or "inferred" are marked in place.

Processes stopped: none.
