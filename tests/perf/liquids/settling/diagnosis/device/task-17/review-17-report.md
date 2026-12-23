# Review of Task 17 (the settling plan's Phase C): the device's boundary walk takes the size rule

Reviewer: the task's one reviewer. Commit under review `5c7652d` on base `bf8d3ff` (`feature/liquids`). Written 2026-12-23, 02:53 PST by `date`. I changed no file of the repository, made no commit, ran no Godot process and stopped no process. Scratch work is in `/private/tmp/claude-501/s/920716249564/scratchpad/t17-review/`.

## Verdicts

- **Spec compliance: not met, one Important gap.** The ten controller's calls, the brief's Interfaces, R301 and R302 are all done as worded. The departure from call 5's letter (the tally key runs to the stage's name) is sound and was accepted. The commit does nothing beyond the task. The gap is in Step 4: "what still differs runs a substep, by stage 14b alone". This does not hold for `liquid_lost_read`. At least five of its 22 differences come from this task's own change: the device now mends slivers, and that breaks premises the test was written under. The report and `task17.md` attribute them to stage 14b (finding I1).
- **Task quality: good.** The stage is a faithful transcription of `LiquidApplyPack.merge_split`, function for function. R165 holds at every new store, and the record's table matches the committed text line for line. Bounds, constants, hashes and guards check out, and the new tests are sound. What remains is three Minor findings.

## Findings by severity

### Critical

None.

### Important

**I1. `liquid_lost_read` holds differences that this task caused, and they are recorded as stage 14b's.**

Where:
- `tests/integration/liquids/test_liquid_lost_read.gd:385-391` (`pool()`), its users `checks_by_read` (:807), `check_named_behind_an_apply` (:1954) and `halted_apply_without_entries` (:1996);
- `tests/unit/test_liquid_lost.gd:294-302` (`_pool_tick`: `LAID` = 254 particles of `DROP` = 2000, `PAINT` = 3000);
- the claims in `tests/perf/liquids/settling/logs/device/task17.md` ("Each failing test's first difference": "What they name is whole substeps ... and, behind them, the readback's fields") and in `task-17-report.md` ("They are whole-substep lines from the settle stage 14b, for Tasks 18 to 20").

What is wrong. `pool()` lays three water particles of 1000 and says "a pool with nothing to merge or split". This is the premise R302 restored in the apply parity, but here it was left as it was. Those particles are slivers. Since this commit the device's apply mends them into one, so the device holds 1 where the hard-coded fault lines expect 3 (or 4 after the spawn of 500, also a sliver). The opening checks then find nothing to halt, and no fault is logged. The windowed `liquid_lost_read` line of round 2 (both drivers, word for word) lists, behind its first `cell_start[41]` line:
- `the check a fault's line names, an opening check alone behind a clean read: the read logged [], not ... the device holds 3`;
- `..., an apply behind a fault that was read: the read logged [], not ... the device holds 3`;
- `..., an opening check alone behind an apply that spawned and a clean read: the read logged [], not ... the device holds 4`;
- `the check a fault's line names behind an apply that ran, read by a readback: it logged [], not ... the device holds 4 ...; the readback against the twin's: changed: twin false, gpu true`. The call was not halted, so the device ran a substep the twin did not.
- `the boundary behind a halted apply that handed no entry: the boundary logged [... the device holds 16 ...], not ... the device holds 254`. `_pool_tick`'s 254 slivers of 2000, sixteen a cell, mend into one particle a cell: 16 particles, exactly the figure logged.

None of these lines is in the base's or the red run's listed eight. Those eight were the window's `live: twin 1, gpu 3` lines: the twin mended and the device did not. The arithmetic of the counts confirms it. The seven listed `live` lines of the base (27 differences) are gone in round 2, and round 2 has 22. So at least two of round 2's lines are not the base's, and the five above trace to the mend by hand. They are not "whole substeps", and stage 14b (Tasks 18 to 20) will not turn them equal.

The fix:
1. A controller's ruling of R302's kind for `test_liquid_lost_read.gd`. Restore `pool()`'s premise with amounts at or above SIZE_MIN_Q and at or under the spawn amount. Make the spawns of 500 in `checks_by_read` and `check_named_behind_an_apply` (and the other users of `pool()`) such that the counts the fault lines name still hold. For `halted_apply_without_entries`, either re-derive the fault line's `U.LAID` under the mend or lay the pool so nothing mends. Re-run Vulkan, then Metal.
2. Or a ruling that assigns these lines elsewhere.
3. In either case, correct the two sentences. Wording I would put in `task17.md`'s place: "Each opens with a difference of a substep's array (`cell_start`, `particles`) or of the readback (`slot_count`). Behind its first line, `liquid_lost_read` lists five lines of fault messages and one readback flag that this task causes: the device's mend joins the slivers of `pool()` and of `_pool_tick`, so the counts the expected lines name no longer hold (see the ruling). `liquid_parity_boundary`'s third line is `live: twin 75, gpu 73` at tick 7, as at the base. The lines past each test's eighth are not printed, so whether they are stage 14b's is not shown."

Severity: Important. No result of the stage is wrong, but a test the brief puts under stage 14b now fails for this task's reason, and the record says otherwise.

### Minor

**M1. Two sliver premises in the apply parity read as if the mend did not exist.**
- `tests/integration/liquids/test_liquid_parity_apply.gd:1134-1141` (`dead_slot_pool`) says "An apply that hands nothing drops the dead slot and neither merges nor splits, so it wakes nothing". The sentence is still true, because cell 5's one sliver of 1000 has no live partner. But the argument now needs "mends nothing" too, since a mend would wake.
- `stale_items` (:813) lays three slivers of 1000 in each of cells 5, 6 and 7. The first apply now mends each cell to one particle, so the second apply's remove, add and energy walk one particle where three were laid. Its header sentence (clause 3, "the items of a batch are the batch's own") claims nothing about this and its lists pass.

Fix: say "neither mends, merges nor splits (cell 5's sliver has no live partner)". In `stale_items`' docstring, either say that the mend joins each cell's three at the first apply, or lay 20_000 as clause 2 now does.

**M2. R301's guard is tied to today's file count and to one form of definition.** `tests/unit/test_liquid_shaders.gd:1198` requires `files == 32`. Task 18's `liq_settle.glsl` and `liquid_settle.glslinc` will turn the test red for a reason that is not its own. The reading (`TestStaticGuards.glsl_functions`, `tests/unit/test_static_guards.gd:561-572`) misses some definition forms that no file uses today:
- a return type of two words (`highp int f(`, `precise int f(`);
- a struct's return type;
- a definition whose return type stands on its own line;
- a global constant or variable of one of the names. Whether that would collide on Metal was not measured.

The docstring is honest: it names `divides` as the one measured and says the rest are refused without measuring.

Fix: hold `files` to `LiquidDispatchPlan.STAGE_FILES.size()` plus the includes found, or to at least 32. Optionally, widen the pattern to a qualifier before the type. Neither is urgent.

**M3. A moved figure is not in the record.** The sandbox's "apply that hands nothing" in clause 7 waited 3961 µs on Vulkan, against 1828 µs at the base (`windowed_vulkan_task16c.log`). Metal went from 3919 µs to 3955 µs. The load averages differ between the runs, and the cause (the mend's scan in every cell, or load) is not shown. `task17.md` reports the crowd's nine alone.

Fix: one line in `task17.md` with both figures and their loads, as a figure for plan Task 22, not a judgement.

## The named risks, one by one

### 1. The transcription (verified by reading, side by side)

- **`reshape_cell`.** Stage `liq_merge_split.glsl:692-716` against the pack's `liquid_apply_pack.gd:647-668` and the twin's `stage_merge_split.gd:185-200`. Part 0 runs `mend_run`, then `count_pass`, then, above `k.merge_above`, `merge_run` and `count_pass` again, then `splits_due` into the cell's word. Part 2 runs `count_pass` and then `split_run` when the count is above 0. The wake is one `atomicOr` at the end (:713-715) when the mend, the merge or the split reported one, equal to the pack's `or woken` chain. A mend wakes (:697).
- **`mend_run`.** Stage :514-553 against pack :671-704.
  - The walk's test is `== 0 || >= SIZE_MIN_Q`.
  - The first scan covers `kj < ki`; its test is `a_j == 0 || a_j > SIZE_MAX_Q - amount(i) || !same_key(j, i)`. It does `join(j, i)` (the absorber is the earlier entry, the lower index, as the twin's `[j, i]`) and then `break`.
  - The second scan covers `kj > ki` while `a_i` is live and under SIZE_MIN_Q; its test is the same with `a_i`, and it does `join(i, j)` and continues.
  - The stage's `kj >= n` break inside the loop is the pack's `range(ki + 1, n)`. Statement for statement equal.
  - The twin's `_sliver_pair` (:225-247) is one search started over. The header's argument (stage :688-732, the pack's :96-142) for the equality reads correctly to me. The headless test holds pack = twin on 79 + 400 states in both orders, and the windowed parity holds stage = twin on 491 cases.
- **`merge_run`.** Unchanged (:561-588), equal to the pack's :575-598.
- **`divides_at` and `splits_due`.** `divides_at` (:603-605) is `amount > SIZE_MAX_Q || (amount > k.spawn_amount_q && held < k.split_below)`, which is the pack's `divides` (:707-715) and the twin's `_split` clause (:334). `splits_due` (:611-622) has `due >= SPLITS_PER_CELL` as its break and `divides_at(amount, count + due)`, which is the pack's :718-729.
- **`split_run`.** Stage :640-670: the break is `made >= SPLITS_PER_CELL || before + made >= free_slots`, and the test is `!divides_at(amount, count + made)`. Pack :751-767. The twin's `made >= SPLIT_BELOW - 1` (:330) is `SPLITS_PER_CELL = SPLIT_BELOW - 1` (`liquid_apply_layout.gd:145`). There is no belt on part 2 (call 7).
- **`join`.** Stage :466-484 has five means, `W_SINK_CREDIT` the fifth (:475), all before the two stores of an amount (:476-477). Then come the four sums with j zeroed, in `SUM_WORDS` order. This is the twin's `MEAN_WORDS` and `SUM_WORDS` (:179-182) and the pack's :562-572. The order of the means is immaterial: each stores only its own word.
- **The half.** A copy of all 16 words (:657-659), so the credit is copied and not halved. Then `halve` on the four sum words only (:660-663). This is the twin's `_halve` (:347-367) and the pack's `split_to`.
- **`sum_splits`.** The clamp is at `SPLITS_PER_CELL` (:678). It never binds, since `splits_due` returns at most 3.
- **Statements of the stage with no counterpart in the pack.** These are the bound holds:
  - the clamp in `sum_splits` (the pack adds the word unclamped);
  - `clamp(sc.live, 0, k.capacity)`;
  - the `clamp` of the half's slot;
  - the loops' `k.capacity` bounds with their `>= n` breaks;
  - the one `atomicOr` in place of a returned bool;
  - `count_pass`'s `least`, formed again behind the merge and in part 2, where it is unused (the pack's `_count` forms it too).
- **Statements of the pack the stage lacks.** `s.particles.resize` in `sum_splits`, which is GDScript growth and not a law. None of these changes a result.
- **Integer ranges.**
  - `SIZE_MAX_Q - amount(i)`, with the amount in (0, 2^14), lies in (2^18 - 2^14, 2^18): positive.
  - A mend's join sums at most SIZE_MAX_Q = 2^18; a merge's at most 2^17.
  - In `mean_of`, a position (under the grid's width × 2^16, a word) or a velocity (the drawn states reach I32_MIN and I32_MAX), times an amount under 2^18, is under 2^49. The sum of two is under 2^50, well inside `mul64`/`add64`'s two words. The quotient by `a_i + a_j` is a weighted mean, inside the range of its two words.
  - A credit times an amount is under 2^16 × 2^18 = 2^34 (N9: under 2^36).
  - `count + due` and `count + made` are at most capacity + 3, and `before + made` at most 3 × cells + 3.
  - Energy and solute sums: see ⚠️.

### 2. Order-free and the re-read rule (verified by reading)

- **Who writes, who reads.**
  - `mend_run` stores, through `set_particle`, the words of i and j (means, amounts, energy, solutes) of its own cell's run. Runs are disjoint, so only that cell's invocation reads or writes them in part 0. `changed` takes an atomic OR.
  - `splits[SL_HEADER_WORDS + c]` is written once by cell c in part 0, read and rewritten by part 1's one invocation, and read by cell c in part 2. Part 2 writes no `splits` word.
  - The wake word takes atomic ORs and is read by no invocation of the stage.
  - The half's slots (part 2) are one per (cell, t), at or past `SL_FIRST`, past every listed particle.
- **R165 at each new store.**
  - In the first scan, `a_j` (:530) is used only in :531, before `join(j, i)` (:534), and the scan breaks behind it. The sliver's amount is read in the test itself (:531, :522), with no local.
  - In the second scan, `a_i` (:539) and `a_j` (:544) are read fresh at every step and used in :540 and :545, before `join(i, j)` (:548). Neither is named behind the join. This is `merge_run`'s worked form, and `crowd_one_key`'s 511 joins into index 0 by this scan pass on Vulkan.
  - `splits_due` stores nothing.
  - In `split_run`, the amount a step weighs is read in the call of `divides_at` before that step's stores.
  - `count` and `least` are out parameters assigned at two places (F16).
  - `woken` holds results of functions that store (F15).
- **`STAGES_REREAD.md`.** I checked the stage's table line by line against the committed text: every function name and every L-number of the 13 functions, `join` L466 to `main` L719. All are right, and every verdict reads correctly. The "header says it" references (L127 on, L259-268, L271-276) are right. The dated bullet follows the 16, 16b and 16c bullets' form.
- **The counts, mechanically** (a script over both trees, the guards' definition pattern on comment-stripped code):
  - Functions: 160 to 164, with stages 106 to 110 and `liq_merge_split` 9 to 13.
  - Atomics: 40 to 39, with stages 39 to 38, one in the grid's include, and `liq_merge_split` 2 to 1.
  - An atomic went away because the merge's OR (old `reshape_cell`) and the split's OR (old `split_run`) became the one OR at the end of `reshape_cell`.
- **The grid include's table.** The include's lines 48-64 became 48-63 (the re-wrap, one line fewer), and `W_SINK_CREDIT` came in at 94. So lines 64-93 moved by one, and line 95 onward is unmoved. Every L-number of the include's table is between L97 and L327. I checked all 15 functions' lines against the committed include, and they stand. No record cites the include's lines 64-93.

### 3. Bounds (verified by reading)

- `run_first` clamps to [0, capacity], and `run_count` to `capacity - first`. So for `ki` and `kj < n`, `first + k` is at most capacity - 1, and `run_particle` clamps the slot to capacity - 1. The second scan tests `kj >= n` before it forms an index.
- `at = i * 16 + W_AMOUNT` is inside the pool.
- An empty cell, or `live` = 0, gives n = 0, and no loop runs. A cell with one particle has empty scans. The last slot (first + n = capacity) is reached only at `k = n - 1`.
- `c` is held under the cell count in `main` (:728), so `cell_start[c + 1]` and the `splits` word are inside their buffers. The half's `to` is clamped.

### 4. Constants and guards (verified)

- `shaders_stage_texts_agree` (`tests/unit/test_liquid_shaders.gd:485-503`, :889-894) holds every `const int NAME = v;` line of the stage and of the includes to the constant of that name in `LiquidConstants` or `LiquidApplyLayout` (among the sources). So SIZE_MAX_Q, SIZE_MIN_Q, SPLITS_PER_CELL and the include's `W_SINK_CREDIT = 14` fail the test if either side moves.
- The include's committed text has md5 `902d1b850fc300ecc7566ed10faf4fe2` (`md5 -q` on `git show 5c7652d:` and on the file). All 29 hash lines name it: 28 stages and `routines_only.glsl`. The base text's md5 is `ed4ae319...`. The other three includes' hashes are unchanged.
- `liquid_constants_pinned` holds `MERGE_ABOVE >= SPLIT_BELOW` with its reason, and passes (`unit_task17.log:659`).

### 5. The tests' worth

- **(a)** `drawn_sized` moved without change. A mechanical diff of the moved bodies shows only the qualifiers (`blank`, `put`, `SEDIMENT`) and `_sized_row` → `_case`, which returns the same keys and `L.props()`. Seed 31_117, 400 states. `apply_pack_sized_equals_twin` still reads 79 laid and 400 drawn, with the tally `[1577, 775, 507, 2713, 533, 123, ...]`, equal to the base's (`unit_task16c.log`). Clause 1 runs them as the stage alone (`prepare`, `drawn_sized` cases of `MERGE_SPLIT`).
- **(b)** `apply_box_boundaries_replayed` passes: 12 cases at 12 ticks (latest 22), ended on `[67, 1433972325552695852, 199]`, 24 comparisons. The replay is `front_box(true)`'s loop. It reads `solver.state.spigot` each tick where `front_box` reads its captured state's, and the equal end hash shows the two are one. The ticks 1, 2, 3, 4, 5, 6, 9, 13, 18, 20, 21 and 22, and live 176 to 199, match `box_probe_task17.log`. The cases are what they say. As the fixture states, they do not tell the size rule from the old walk.
- **(c)** The verdict's text carries `0 difference(s) (by case: none)` and clause 1's time. The departure is sound: sized case names hold `": "` of their own (`size_walk_in_force_departs: the dead slot`, `size_returns_reshaped: 0`), and the letter's key merged distinct cases. That is shown by `windowed_vulkan_task17_red_key_by_letter.log` against `windowed_vulkan_task17_red.log`.
- **(d)** The red is for the right reason. `windowed_vulkan_task17_red.log`: 491 compared, 799 differences, every one a state difference of a sized or drawn case (726 over the 400 drawn), and no script error line. The guard's red names the offender.
- **(e)** R302's figures are derived by hand in `small_pool`'s docstring: the shares 175 and 175, exact. I re-derived them against `LiqApply._remove` (:156-183). The box figures are said to be "pinned by replay (exact T4)". `CASES` is a count. No new value is copied from the twin's output.
- **(f)** One mutation of the stage per behaviour, and the case that would fail. These are inferred from the case names and states; I ran no mutant.
  - Drop the mend: every sized case with slivers, `crowd_one_key` (clause 7), and the drawn states.
  - Drop the mend's first scan: `sized_ceiling_on_either_side` (the partner before the sliver).
  - Let the second scan stop at its first join: `crowd_one_key` (511 joins by that scan).
  - Ignore the mend's wake: `size_returns_reshaped: 1` (clause 1 compares the wake).
  - Drop the SIZE_MAX_Q clause: `size_division_edge` and `size_walk_in_force_departs: 3 above the size`.
  - Read `count` for `count + made`: `size_clause_in_force_counts_after_the_mend` and the box cases, six of which show "a particle the clause in force leaves once the pass's splits fill the cell".
  - Drop the credit's mean: `credit_merge_and_mend_mean`, `credit_range_merge_products` and the drawn states.
  - Halve the credit: `credit_split_copies`.
  - Cap three in one of `splits_due` or `split_run` and not the other: `size_cap_of_three` (live and appended slots).
  - **No case would fail** on dropping the count again behind the merge. That count is the twin's and is kept (R191), and as the constants stand no result hangs on it. The static fact in `liquid_constants_pinned` records this instead.

### 6. R301's guard (verified)

- It reads every `.glsl` and `.glslinc` under `src/shaders/liquids/` (32 files) through `TestStaticGuards.glsl_functions`, which matches definitions on comment-stripped code lines.
- It proves its reading on `join`, `mend_run` and `merge_run`.
- Its red log (`unit_task17_guard_red.log`) is a true red: `offenders ["liq_merge_split.glsl: divides"]`, with the wrapper's "no script error".
- The docstring says `divides` is the one measured.
- It would miss a two-word return type, a struct's return type, a definition split over lines, or a non-function global. No such form exists in the tree today; I grepped all four. See M2.

### 7. R302 (verified)

- No wanted list of clause 2 changed: the diff's hunks touch the header, `small_pool`, `busy_pool`'s docstring, `request`, `part(80_000)`, `part(79_300)`, `asleep_lists` and the message, and none of the `wanted` arrays.
- By hand, for applies a to l:
  - d sets energy only;
  - g spawns one particle of 20_000, at or under SPAWN, so the cell holds 80_000;
  - k takes 175 from each of the four (20_000 × 700 / 80_000, exact), leaving 19_825;
  - the waking remove takes 175 from each again (19_825 × 700 / 79_300 = 175 exactly), leaving 19_650;
  - no apply runs a substep or a spigot spawn.
  
  No sliver, no particle above the spawn amount, and at most four particles in the cell. The header's and the docstrings' sentences are true.
- `busy_pool`'s new sentence is true: three slivers that mend, and 400_001 above SIZE_MAX_Q.
- `stale_items` and `dead_slot_pool`: their sentences are still true, but see M1.
- R302's class of premise is also present in `test_liquid_lost_read.gd`, which this ruling did not reach: I1.

### 8. Comments only (verified mechanically)

- `liquid_apply_rest.gd` and `liquid_apply_pack.gd`, with comment lines stripped, are byte-equal to the base's.
- `git diff bf8d3ff 5c7652d -- src/liquids/twin` is empty.
- The 27 other stages and `routines_only.glsl` each differ by one line, the hash line (`git diff -U0`: 27 + 1 removals and additions, all of them hash lines).

### 9. Stale words (verified by grep and reading)

- Each comment the context's list names is made present tense: pack :47-49 and :155-162; states :157-163; `test_liquid_apply_pack.gd` :818 ("windowed parity that runs") and :968 ("takes"); the parity's header (491, the Break list).
- `crowd_one_key`'s docstring is corrected, and right: 511 joins by the second scan, then 3584 at the first step of the first scan, 4095 in all, the first holding 131_072, no split since 131_072 is not above SPAWN.
- No placeholder is left.
- The figures in the stage's and the pack's cost paragraphs equal the logs: 75/75 ms, 281/280 ms, 26 and 98 ms, 19 ms.
- The twin's header (:57-81, "Nothing here bounds a cell's count") is Task 21's, as the context says.

### 10. The windowed claims (verified from the logs)

- `liquid_parity_apply` PASSes on both drivers: "each of the 491 cases", `0 difference(s) (by case: none)`, clause 1 took 45_167 ms on Vulkan and 53_268 ms on Metal.
- Four PASS lines: `rb_obstacle_mask_blocks_liquid`, `liquid_gpu_smoke`, `liquid_table_refused`, `liquid_parity_apply`.
- Neither log has an "Error compiling", "ambiguous" or SCRIPT ERROR line. Metal has the one `WARNING: Never signaled fence.`
- The wrapper's last line is `godot_safe: no script error (Godot's exit status 1).` on both.
- The two drivers' eleven lines, diffed token by token, differ only in timings ("mean/max ... us", "took ... ms") and load averages (`drivers.txt` in the scratch folder).
- Round 2's Vulkan lines equal round 1's except `liquid_parity_apply`.
- The seven failing tests, with counts as the report gives them, and the array each first line names:

  | test | count | first line names |
  | --- | --- | --- |
  | `liquid_parity_stages` | 2 | `cell_start[18]` (edge gravity_after_a_load, substep) |
  | `liquid_parity_tick` | 177 | `cell_start[41]` |
  | `liquid_gpu_driver` | 4 | `particles[48]` |
  | `liquid_parity_readback` | 34 | `cell_start[41]` (the state after the readback) |
  | `liquid_parity_boundary` | 372 | `slot_count[608]` (the readback at tick 7); its third line is `live: twin 75, gpu 73`, as at the base |
  | `liquid_lost_read` | 22 | `cell_start[41]`; behind it the fault lines of I1 |
  | `liquid_scenarios_gpu` | 35 clauses | the fill scene's UNMET rest clause (no array) |

  None opens with `live` or an appended slot.

### 11. Claims larger than the evidence

1. **Report, "Round 2's results":** "They are whole-substep lines from the settle stage 14b, for Tasks 18 to 20." This is false for `liquid_lost_read` (I1). For the rest it is an inference: only the first eight lines of each test are printed. In its place: "Their first lines name substep arrays or the readback, as at the base. `liquid_lost_read` also lists five lines this task causes (I1). The lines past each test's eighth are not printed."
2. **`task17.md`, "Each failing test's first difference":** "What they name is whole substeps (`cell_start`, `particles`: the twin's settle stage) and, behind them, the readback's fields." This is wrong for `liquid_lost_read`. The wording to put in its place is under I1.
3. **`task17.md`, the same section:** the parenthesis "(whole substeps, the settle stage 14b: Tasks 18 to 20)" on `liquid_parity_stages` is the base's attribution, carried over. It is fair as an attribution, but it was not shown in this task. Write "as at the base, where they were found to be stage 14b's".
4. **The stage's header (`liq_merge_split.glsl:360`) and the pack's cost paragraph (`liquid_apply_pack.gd:156-162`):** "the mend is about twice it, as the count says". This is inferred by subtracting the old merge time from the new total, on the premise that the merge's search on `crowd_keys` is unchanged because the mend joins nothing there. That premise is right, but the mend was not timed alone. In its place: "the rest, about 183 ms at 1024, is about twice the merge's search, as the count says (the mend was not timed alone)."
5. **Report, "Concerns":** "A cell of about 1900 slivers with no partner ... would reach Metal's one-second wait". This is extrapolated at the square's rate, and the stage's header says so. It is fine as worded there.

### 12. The cost (verified against the logs; reachability inferred)

- The cost paragraphs equal the measured crowd times (above).
- The mend's longest walk in a full cell is n + S(n - 1), at most about n², the same order as the merge's n(n - 1)/2. The mend changes the constant (about three times the merge alone in all, on `crowd_keys`), not the order.
- The largest measured case, `crowd_keys_1024`, is about 281 ms on either driver, under a third of Metal's second.
- A slow cell needs many slivers that have no partner. Two slivers of one key are always partners (their sum is under 2^15), so such a cell needs that many distinct keys. Whether a tick can reach about 1900 of them in one cell is for plan Task 22 (⚠️).
- No cap was added. The only new hold, `sum_splits`' clamp at SPLITS_PER_CELL, never binds.

### 13. Project rules (verified)

- No `@warning_ignore` in the diff.
- No `.tres` changed, and `project.godot` is not in the commit (` M project.godot` stays unstaged).
- Only GDScript, GLSL and Markdown or logs changed.
- No situation-specific rule: the stage transcribes the generic size rule.
- One class per file is kept: `liquid_apply_states.gd` is one class, with the moved generator in it.
- Headless gates: `unit_task17.log` reports 1038 of 1038 passed with no script error, and `integration_task17.log` reports 11 run, 1 passed, 0 failed, 10 skipped, with no script error.
- No crash report newer than 2026-12-16 is in `~/Library/Logs/DiagnosticReports/`.

## What no run or reading of mine shows

- ⚠️ **The differences past the eighth of each failing windowed test.** No log prints them, so no log shows that the rest of `liquid_parity_tick`, `_readback`, `_boundary` and `_lost_read` are stage 14b's. `liquid_lost_read`'s listed lines show that some are not (I1). `liquid_parity_readback`'s count also moved (37 to 34), and one figure of its bracket moved from 0 to 1. I did not trace either.
- ⚠️ **Which case fails on each mutation (5f).** This is inferred from the cases' names and states; I ran no mutant.
- ⚠️ **Energy and solute sums of a mend's join.** The mend now joins amounts up to SIZE_MAX_Q, twice the merge's bound, so a join's energy or solute sum could pass a word for hot or heavily carried particles. The twin stores into a `PackedInt32Array` and the device adds in a word, so both wrap alike and parity holds. But I did not find or derive a bound that keeps the sum inside a word. That is a question for the law (the twin, Tasks 11 to 14), not for this transcription.
- ⚠️ **Whether a reachable tick holds enough partnerless slivers in one cell to near Metal's second.** This is for plan Task 22.
- ⚠️ **Whether the Vulkan sandbox apply's wait moving from 1.8 ms to 4.0 ms is the mend's cost or load (M3).**
- ⚠️ **Whether a non-function global of the Metal family's names would also be refused on Metal.** This was not measured.

Verified, as opposed to inferred: every statement under risks 2, 3, 4, 6, 7, 8, 9, 10 and 13, and risk 1's statement-by-statement comparison, were checked by reading the committed text, by scripts over the two trees, or by grep over the committed logs. Inferred: the order-of-cost argument under 12, the mutations under 5f, and I1's attribution of the five `liquid_lost_read` lines. The last of these is traced by hand from `pool()`, `_pool_tick` and the logged counts (16 = sixteen cells mended to one each), not by a run.

Godot runs made: none. Processes stopped: none.
