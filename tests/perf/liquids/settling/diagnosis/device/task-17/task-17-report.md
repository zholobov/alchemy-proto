# Task 17 report: the device's boundary walk takes the size rule (round 2, DONE)

Status: **DONE**. Commit `5c7652d` on `feature/liquids`, not pushed: `feat(liquids): the device's merge and split take the size rule and the credit`, with the two trailers. `project.godot` is not staged; it is the owner's.

`liquid_parity_apply` **PASS on Vulkan and on Metal**, 0 differences over its 491 cases and every other clause. Headless: unit 1038 of 1038 passed, integration 11 run, 1 passed, 0 failed, 10 skipped, with no script error and no warning in any run. All dates are 2026-12-23 PST, and clock times were read with `date`.

Round 1 ended NEEDS_CONTEXT on two findings, and the controller ruled on both (R301 and R302). Sections marked **(round 2)** are new or changed. The rest carry over from round 1 and are still true.

## The two rulings and what was done for each (round 2)

**Ruling A (R301): the Metal refusal.**
- The guard came first. `shaders_names_clear_of_metal_functors` was added to `tests/unit/test_liquid_shaders.gd` with the other `shaders_*` tests and listed in `run_tests`.
  - It reads every `.glsl` and `.glslinc` under `src/shaders/liquids/`, 32 files, with the suite's own lister, `TestStaticGuards.glsl_functions`.
  - It holds that no function defined there takes one of the 19 names (plus, minus, multiplies, divides, modulus, negate, equal_to, not_equal_to, greater, less, greater_equal, less_equal, logical_and, logical_or, logical_not, bit_and, bit_or, bit_xor, bit_not).
  - It also checks that the lister finds `join`, `mend_run` and `merge_run` in `liq_merge_split.glsl`. That proves the reading by hand inside the test.
  - Its docstring says `divides` is the one name measured, cites the refused log, and says the rest of the family is refused without measuring. It ends with a Break note.
- Red: a scratch runner of that one test, through the wrapper, 02:11:28 to 02:11:29, log `logs/device/unit_task17_guard_red.log`. It printed `[FAIL] ... got 32 file(s), offenders ["liq_merge_split.glsl: divides"], the reading found them true`, and the wrapper said no script error.
- The rename. The stage's `divides` became `divides_at(amount, held)`: the definition, both calls (`splits_due`, `split_run`) and the four header mentions.
  - The function's comment says it is `LiquidApplyPack.divides` under another name, and why. Metal's library holds the function object `divides` (`metal_functional`), and the Metal source the engine translates to opens that namespace.
  - The comment quotes the error line and names the refused log and the guard.
  - One comment in the pack at `divides` names the stage's spelling. No code line of the pack changed.
- Green: the guard passes in the full unit suite (1038 of 1038), and Metal compiled the stage. Its log has no "Error compiling" line and no "ambiguous" line.

**Ruling B (R302): clause 2's premise.**
- `small_pool()` and `asleep_lists`' state now lay three waters of 20_000. `request()` is 20_000, k is `part(80_000)`, and the remove that wakes the pool is `part(79_300)`, on both sides.
- The header's sentences now say "three particles of 20_000 in one cell, a pool with nothing to mend, merge or split (small_pool says why)", "80_000 with what g spawned" and "700 of the 79_300 the cell holds".
- `small_pool`'s docstring derives the premise:
  - 20_000 is at or above SIZE_MIN_Q, 16_384, so there is no sliver;
  - it is at or under the spawn amount, 131_072, so neither clause splits it;
  - three, or four with the spawn, is under MERGE_ABOVE, 16, so there is no merge.
- `request()` and `asleep_lists` point to it.
- Hand check through the twelve applies:
  - the energy edit (d) changes no amount;
  - the spawn (g) adds a fourth 20_000, so the cell holds 80_000;
  - k takes `mul_div(20_000, 700, 80_000)` = 175 from each of the four (14_000_000 / 80_000 is exact, so no remainder), leaving 19_825;
  - the waking remove takes `mul_div(19_825, 700, 79_300)` = 175 from each (13_877_500 / 79_300 is exact), leaving 19_650.

  No step makes a sliver with a partner, or a particle above the spawn amount. I checked against `LiqApply._remove`: the shares, then the remainder, here 0.
- Every wanted list stands as it was, and both drivers meet them all: clause 2 has no line on either.
- `busy_pool` (clause 5) is unchanged in code. Its sentence did not claim that nothing mends, but I made it name the work its apply has: "slivers to mend (the three of 1000, under SIZE_MIN_Q) and a particle to split (400_001, above SIZE_MAX_Q)".

**Accepted items:**
- The tally key (to the stage for a clause 1 line) and the 29 hash lines from `md5 -q` stand.
- The box's twelve boundaries stay whole applies. One sentence each in `LiquidApplyStates`' header item on `box_cases()` and in `task17.md` says they do not tell the size rule from the old walk.

## What changed, file by file (in the commit)

- `src/shaders/liquids/liq_merge_split.glsl`: the size rule's walk, function for function as the pack has it.
  - `count_pass` is the pack's `_count`.
  - `mend_run` has the pack's two scans. Each step reads the sliver's amount in its test, and reads `a_j` in the step that weighs it. The second scan reads `a_i` and `a_j` at every step, as `merge_run` does. Neither is named behind a `join`.
  - `merge_run` is unchanged.
  - **(round 2)** `divides_at` (renamed from `divides`) and `splits_due` hold the two clauses and the cap of `SPLITS_PER_CELL`.
  - `split_run` takes the clauses and the cap, and returns whether it split.
  - `join` has a fifth mean, the sink credit's, standing behind the velocity's and before the two stores of an amount.
  - `sum_splits` holds each cell's count to `SPLITS_PER_CELL` (call 7).
  - `reshape_cell` runs the pack's order. Part 0 mends, counts, merges above `k.merge_above` and counts again, then stores `splits_due`. Part 2 counts and runs `split_run` when the count is above 0. One `atomicOr` of the wake stands at the end, so the stage's atomics go from 2 to 1.
  - There are three `const int` lines (call 2).
  - The header was rewritten; the R165 section is kept word for word.
  - **(round 2)** The mend's cost paragraph carries the measured figures. Its last placeholder is gone, and a grep for `MEASURED_` over `src` and `tests` finds nothing.
- `src/shaders/liquids/liquid_grid.glslinc`: `const int W_SINK_CREDIT = 14;` (call 1), and a re-wrap of the push-block paragraph. Every line from 95 on keeps its number. The new hash is `902d1b850fc300ecc7566ed10faf4fe2`.
- The 28 stages' and `tests/unit/shader_fixtures/routines_only.glsl`'s hash lines (29 lines). The `sed` slip on a diagnosis record was reversed at once in round 1. That file is not in the commit, and `git diff` on it is empty.
- `src/liquids/liquid_apply_rest.gd`: comments only, naming the mend and the two clauses.
- `tests/integration/liquids/liquid_apply_pack.gd`, comments only:
  - **(round 2)** the two stale comments are made true. Lines 47 to 49: the stage took the rule at Task 17, under the stage's names, and `_count` is `count_pass`. The cost paragraph's "None of this was measured" is replaced by the measured figures.
  - **(round 2)** the comment at `divides` names the stage's `divides_at`.
- `tests/integration/liquids/liquid_apply_states.gd`:
  - `drawn_sized` and its helpers moved here (call 3);
  - `box_replay()` and `box_cases()` were added (call 4);
  - **(round 2)** the box sentence was added;
  - **(round 2)** the `crowd_one_key` docstring is made true under the rule: "the first absorbs the others, down to MERGE_ABOVE, 4080 joins" was stale, and it now says the mend joins the 4095 slivers into the first, which holds 131_072;
  - **(round 2)** `crowd_keys`' docstring says its particles are slivers that the mend scans.
- `tests/integration/liquids/test_liquid_parity_apply.gd`:
  - 491 cases, clause 1 timed, and `case_of` / `by_case` (call 5);
  - **(round 2)** ruling B as above.
- `tests/unit/test_liquid_apply_pack.gd`: the generator comes from the fixture, and the new test is `apply_box_boundaries_replayed`.
- `tests/unit/test_liquid_constants.gd`: the static fact `MERGE_ABOVE >= SPLIT_BELOW` (call 6).
- **(round 2)** `tests/unit/test_liquid_shaders.gd`: the guard, as under ruling A.
- **(round 2)** `tests/perf/exact_arith/STAGES_REREAD.md`:
  - The stage's table is replaced whole and read against the rule at the commit's text: 13 functions, every row at its line number. The new rows are `count_pass`, `mend_run`, `divides_at` and `splits_due`, plus `reshape_cell`'s `woken`.
  - `mend_run`'s amounts are held by order; `merge_run`'s `least` and `split_run`'s `count` are held by a law, as before.
  - A dated bullet ("Task 17") was added: functions 160 to 164 (stages 106 to 110), atomics 40 to 39 (stages 39 to 38). I counted both from the files: 110 + 54 functions by the guards' definition pattern, and 39 code-line atomics, one of them in the grid's include.
  - The grid include's table stands. Its lines are all past L95, unmoved, and I checked them against the file.
  - "What the table holds" is kept true: the atomics' sentence now reads 39 and 38. The six values held by a law still include `merge_run`'s `least` and `split_run`'s `count`.
- **(round 2)** `tests/perf/liquids/settling/logs/device/task17.md`: the record in `task16c.md`'s form, covering:
  - both rounds' runs;
  - the table by test;
  - the red, round 1 and round 2 tallies by case;
  - clause 2's premise;
  - the box sentence;
  - the crowd's nine on both drivers with clause 1's times;
  - each failing test's first line;
  - the driver comparison;
  - the two scratch probes' texts.
- **(round 2)** Logs under `logs/device/`; the round-1 logs were renamed so their names say what they are:
  - `unit_task17_tests_first.log`
  - `windowed_vulkan_task17_red_key_by_letter.log` (was `..._red1`)
  - `windowed_vulkan_task17_red.log`
  - `unit_task17_before_rulings.log`
  - `windowed_vulkan_task17_before_rulings.log`
  - `windowed_metal_task17_refused.log`
  - `box_probe_task17.log`
  - `unit_task17_guard_red.log`
  - `unit_task17_after_rulings.log`
  - `integration_task17_after_rulings.log`
  - `windowed_vulkan_task17.log`
  - `windowed_metal_task17.log`
  - `unit_task17.log`
  - `integration_task17.log`

## The ten calls, one by one

1. `W_SINK_CREDIT`, the re-wrap and the 29 hash lines. Done.
2. The three `const int` lines, held by `shaders_stage_texts_agree`. Done.
3. `drawn_sized` runs as the stage alone, and its figures are unchanged (79 laid, 400 drawn, least 123). Done.
4. The box gives 12 WHOLE cases, with the headless proof `apply_box_boundaries_replayed` ([67, 1433972325552695852, 199]). Done, and **(round 2)** the sentence that they do not tell the rule apart is in the fixture and in `task17.md`.
5. The tally by case is in the message, with the accepted key. Done.
6. The static fact. Done.
7. `sum_splits` clamps to `SPLITS_PER_CELL`; there is no belt on part 2. Done.
8. **(round 2)** The stage's rows in `STAGES_REREAD.md` are replaced, with the dated bullet. Done.
9. The crowd: nothing laid, the nine timed on both drivers, and **(round 2)** the cost paragraphs carry the figures. Done.
10. Every extra file is touched as listed. Done.

## The brief's Interfaces, statement by statement

1. It consumes `LiquidApplyPack.merge_split` and `LiquidApplyStates`, as the transcription does.
2. The mend comes first in part 0, then `count_pass`, then the merge above `k.merge_above` with `count_pass` again, then `splits_due`. Part 2 counts and splits. A merged cell may split.
3. The clause and the cap are in `divides_at` **(round 2: the name)**, `splits_due` and `split_run`; the cap is `SPLITS_PER_CELL`.
4. `join` takes the credit's mean before the amount stores.
5. The half is a copy of the 16 words, the credit included.
6. The header takes the pack's mend argument, and the deferring sentence is gone.
7. R165 holds by form, and **(round 2)** the record's rows say so function by function.

## TDD evidence

- Round 1:
  - The unit suite with the tests in place: 1037 of 1037 passed. The new headless tests are fixture proofs and a static fact, not failing-first tests.
  - Vulkan red 1 used the letter's key; red 2 used the fixed key, with 799 differences. The tally by case is in `task17.md`.
  - Vulkan on the new stage: clause 1 equal on all 491, three clause-2 lines left.
  - Metal: refused.
- **(round 2)** The guard was red first on the tree as it stood (`unit_task17_guard_red.log`, offender `liq_merge_split.glsl: divides`), then green after the rename.
- **(round 2)** Clause 2's three lines were the red for ruling B: they are in the round-1 Vulkan log, `windowed_vulkan_task17_before_rulings.log`. After the amounts changed, both drivers show 0 differences.
- No tally list gained a name.

## Round 2's results (round 2)

- Headless after the rulings: unit 1038 of 1038 passed, no warning, no script error. Integration: 11 run, 1 passed, 0 failed, 10 skipped.
- Vulkan (02:19:54 to 02:24:43): 11 run, 4 passed, 7 failed. Wrapper: `no script error (Godot's exit status 1)`. `liquid_parity_apply` **PASS**: `0 difference(s) (by case: none); clause 1 took 45167 ms`.
- Metal (02:25:04 to 02:30:06): 11 run, 4 passed, 7 failed. Wrapper: `no script error (Godot's exit status 1)`. The stage compiled. `liquid_parity_apply` **PASS**: 0 differences; clause 1 took 53_268 ms. The log has the engine's one `WARNING: Never signaled fence.`, as the base's does.
- With timings and loads masked, every test's line is the same on both drivers (all eleven). Every round-2 Vulkan line but the apply parity's is the same as round 1's.
- The seven failing tests, with the same counts and first lines on both drivers and as in round 1:

  | test | differences | base |
  | --- | --- | --- |
  | `liquid_parity_stages` | 2 | 2 |
  | `liquid_parity_tick` | 177 | 177 |
  | `liquid_gpu_driver` | 4 | 4 |
  | `liquid_parity_readback` | 34 | 37 |
  | `liquid_parity_boundary` | 372 | 391 |
  | `liquid_lost_read` | 22 | 27 |
  | `liquid_scenarios_gpu` | 35 clauses | 35 clauses |

  None opens with `live` or an appended slot. They are whole-substep lines from the settle stage 14b, for Tasks 18 to 20.
- The crowd's nine (mean µs):

  | case | Vulkan | Metal |
  | --- | --- | --- |
  | crowd_edits | 27_417 | 27_445 |
  | crowd_compact | 232 | 229 |
  | crowd_spawn | 3_430 | 4_233 |
  | crowd_one_key | 19_315 | 19_081 |
  | crowd_at_spawn | 3_747 | 3_765 |
  | crowd_no_pair_512 | 18_386 | 16_929 |
  | crowd_no_pair_1024 | 71_643 | 65_828 |
  | crowd_keys_512 | 75_350 | 75_005 |
  | crowd_keys_1024 | 280_985 | 279_529 |

  - The largest Metal case, 280 ms, is under a third of the one-second wait, so no stop condition was met.
  - The mend on the keys' crowd is about twice the merge's search (281 - 98 = 183 ms at 1024), as the header's count says.
  - At the square's rate a cell of about 1900 such slivers would reach the second.
- The tree as committed: the edits after the windowed runs were comments only (the two cost paragraphs and the crowd docstrings; each edit replaced comment lines with comment lines). Headless gates on it: import 02:31:45 to 02:31:46; unit 02:31:46 to 02:36:17 (1038 of 1038 passed, no warning, no script error); integration 02:36:17 to 02:36:18 (11 run, 1 passed, 0 failed, 10 skipped).

## Every command that ran Godot (both rounds)

| round | command | start | end |
| --- | --- | --- | --- |
| 1 | `timeout 300 godot --headless --import --path .` | 01:29:54 | 01:29:55 |
| 1 | `GODOT_SAFE_TIMEOUT=900 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd` | 01:30:03 | 01:34:00 |
| 1 | `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd` (red 1) | 01:36:32 | 01:40:48 |
| 1 | the same (red 2) | 01:43:43 | 01:48:06 |
| 1 | `timeout 300 godot --headless --import --path .` | 01:49:44 | 01:49:45 |
| 1 | `GODOT_SAFE_TIMEOUT=900 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd` | 01:49:57 | 01:54:52 |
| 1 | `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd` | 01:55:23 | 02:00:46 |
| 1 | `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . -d --script tests/integration/run_integration_tests.gd` (Metal, refused) | 02:02:19 | 02:04:51 |
| 1 | `GODOT_SAFE_TIMEOUT=300 tests/godot_safe.sh --path . --headless -d --script <scratch>/box_probe.gd` | 02:06:48 | 02:07:06 |
| 2 | `GODOT_SAFE_TIMEOUT=300 tests/godot_safe.sh --path . --headless -d --script <scratch>/guard_runner.gd` (the guard, red) | 02:11:28 | 02:11:29 |
| 2 | `timeout 120 godot --headless --import --path .` | 02:13:56 | 02:13:58 |
| 2 | `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd` | 02:13:58 | 02:18:44 |
| 2 | `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd` | 02:19:45 | 02:19:46 |
| 2 | `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd` | 02:19:54 | 02:24:43 |
| 2 | `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . -d --script tests/integration/run_integration_tests.gd` (Metal) | 02:25:04 | 02:30:06 |
| 2 | `timeout 120 godot --headless --import --path .` | 02:31:45 | 02:31:46 |
| 2 | `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd` | 02:31:46 | 02:36:17 |
| 2 | `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd` | 02:36:17 | 02:36:18 |

- Every run had stdin from `/dev/null`, its output in a log and a time limit.
- The probe lock was absent before each one.
- At most one Godot process of mine was alive at a time.
- No new crash report appeared in `~/Library/Logs/DiagnosticReports/`; the newest is of 2026-12-16, checked after the last run.
- `GODOT_SAFE` was never set by hand.
- The wait loops of round 2 were bounded `until` loops on a background task's output file, each printing "gave up" at its bound. One reached its bound and printed it, and the next one saw the run end. None tested a process listing, and none is running now.

## Self-review (round 2)

- The diff was read against the Interfaces and the ten calls (above), and the two rulings' every item was done as worded.
- The twin and the pack's code lines are unchanged: `git diff` of `src/liquids/twin` is empty, and the pack's diff is `##` lines only.
- R165 holds at every new read in the stage, and the record's rows say how.
- There is no `@warning_ignore`, no `.tres` change, and no cap that changes a result (the cap of three is the rule's own `SPLITS_PER_CELL`, from the plan).
- `grep MEASURED_` over `src` and `tests` finds nothing.
- The stage and the guard cite the refused log at the path it is committed under.
- Staged by path. `project.godot` stays modified and unstaged, and nothing is pushed.

## Concerns

- The box's twelve boundaries hold the walk on whole applies, but they do not tell the size rule from the old walk: no sliver and nothing above SIZE_MAX_Q at any of them. Accepted, and recorded.
- The keys' crowd at 1024 costs 280 ms a dispatch on either driver. A cell of about 1900 slivers with no partner and no pair would reach Metal's one-second wait. That is a figure for plan Task 22, not something this task acts on.
- The `stale_items` state of clause 3 and `dead_slot_pool` of clause 5 also lay particles of 1000 (slivers). Their wanted lists pass on both drivers, and their sentences claim nothing the size rule breaks, so I left them as they are.
- The guard's name list is the `metal_functional` family as ruled. Only `divides` was measured.

Processes stopped: none.

## Files

- Commit `5c7652d` (53 files): the 38 modified files listed above (`liq_merge_split.glsl`, `liquid_grid.glslinc`, the 27 other stages, `routines_only.glsl`, `liquid_apply_rest.gd`, `liquid_apply_pack.gd`, `liquid_apply_states.gd`, `test_liquid_parity_apply.gd`, `test_liquid_apply_pack.gd`, `test_liquid_constants.gd`, `test_liquid_shaders.gd`, `STAGES_REREAD.md`), plus `task17.md` and the 14 logs under `tests/perf/liquids/settling/logs/device/`.
- Scratch, under `/private/tmp/claude-501/s/920716249564/scratchpad/t17/`: `guard_runner.gd`, `box_probe.gd`, `rows.md` (the stage's table as drafted), `task-17-report.round1.md` (the round-1 report as it was handed back).

## Fix round 1 (2026-12-23): NEEDS_CONTEXT, completed by fix round 2 and committed with it (2d365f9)

This round was handed back on eight read-count lines of `liquid_lost_read`. Ruling R304 (fix round 2, below) moved the two constants as this section proposed. The round's changes and logs went into one commit with fix round 2's: `2d365f9`. Its sections stand as written at the hand-back.

The review's I1 and M1 to M3 are fixed in the working tree, and every gate of the round has run. **I stopped before the commit** on the round's own condition: `liquid_lost_read` keeps lines I cannot give to a substep's state. Moving them would mean moving an expected figure, which the round forbids me to do on my own.

### The lines handed back

The all-lines run (`logs/device/windowed_vulkan_task17_all_lines.log`) prints all 11 of `liquid_lost_read`'s differences. Metal's are the same. Eight of the 11 are read counts:
- `8: [reads, buffers named, refused one by one, with the rest failed, under an earlier word, lines] = [56, 56, 56, 1, 2, 59], not [51, 51, 51, 1, 2, 54]`
- `9: [the slow road's reads, ...] = [56, 55, 55, 2, 1, 58], not [51, 50, 50, 2, 1, 53]`
- `15: [stamps, dispatches of the plan, reads, ...] = [58, 0, 58, 0, 0, 2, 0, 1, 1], not [53, 0, 53, 0, 0, 2, 0, 1, 1]`
- `16, f: [no readback, lines, reads, the proof's reads, proofs, none held] = [1, 1, 52, 0, 0, 1], not [1, 1, 51, 1, 1, 1]`
- `17, the load: [...] = [1, 0, 55, 1], not [1, 0, 50, 1]`
- `17, its reads: ... = [1, 1, 1, 1, 56, 1, 1, 0, 1, 0], not [1, 1, 1, 1, 51, 1, 1, 0, 1, 0]`
- the slow road's write-back behind a wait that gave up, two lines. The read that fails is `merge_count`'s 108 words, so the readback logs that read and not "the proof refused", and `lost()` names it.

They have one cause, which I traced from the code but did not rerun:
- The test's constants count 49 frame arrays: `DOWNLOAD_READS := 1 + 1 + 49` and `SLOW_READS := 1 + 1 + 1 + 48`, unchanged since `cd57344`.
- `LiquidGpuFrame.buffer_rows` has listed 54 arrays since commit `4aee27a` (Task 14), up from 49 before it. I counted the rows at each commit.
- So every read count is five more than the constants, and the seam's chosen read lands on `merge_count` instead of the proof.
- Task 17 added no buffer. These lines predate it and sat past the eighth listed line at the base, so no earlier run printed them.
- The fix would be the two constants, counted again from `buffer_rows`, with the derivations in the header (51 to 56, 50 to 55, 53 to 58), or a ruling that puts them elsewhere.

The other three lines are a substep's state:
- `an upload behind the loss: ...; the state after it: cell_start[41]: twin 5, gpu 6`;
- `the driver's three reads on a pool that ran and sleeps: before the loss [verdict, run, skipped] is [1, 42, 6], the twin's [1, 44, 4]`;
- `3: [lost() is "", lines, the tick is the twin's, ...] = [1, 0, 0, 1], not [1, 0, 1, 1]`.

### What changed (working tree)

- **I1, ruling R303.**
  - `tests/integration/liquids/test_liquid_lost_read.gd` gets `const POOL_AMOUNT := 20_000`, with the premise in its docstring. `pool()` lays three particles of `POOL_AMOUNT`, and its docstring derives "nothing to mend, merge or split". All eight spawn requests of 500 in the file became `POOL_AMOUNT`.
  - Clause 11's two functions call `U._pool_tick(solver, U.LAID, POOL_AMOUNT)`, and the clause's header sentence now gives the mend's arithmetic.
  - `tests/unit/test_liquid_lost.gd`: `_pool_tick(solver, laid = LAID, drop = DROP)`, and its docstring says why. I chose the parameter over moving DROP: the default keeps every headless figure in `test_liquid_lost.gd` and `test_liquid_bridge_rest.gd` as it is (their sentences need no edit), and only the windowed use lays drops that are no sliver.
  - I kept the paints at PAINT + k. The unit test's figures (3002 to 3009, 30_045, 24_044) are written on them. In the windowed clause the two paints taken are slivers, and the mend joins them into a drop of cell 5. The cell then holds 16, nothing merges, and the line's 254 stands (before the rule, the merge brought it back).
  - Every expected fault line stands unchanged. The five mend lines are gone on both drivers.
- **The sweep found a third instance**, and I restored it under the same ruling. `tests/integration/liquids/test_liquid_parity_readback.gd` `compare_hold_mark` laid three slivers of 1000 under the wanted `[21, 0, 0, 1, 8, 1]`. The base got `[21, 1, 0, ...]` (the twin has mended since Task 14) and round 2 got `[21, 1, 1, ...]`. It is laid at 20_000 now, with the premise stated in the clause header and in a comment, and it gives `[21, 0, 0, 1, 8, 1]` on both drivers.
- **M1.**
  - `dead_slot_pool`: "neither mends, merges nor splits (cell 5's one sliver has no live partner, and the particles of 60_000 are no slivers)".
  - `stale_items`: the docstring says the first apply's mend joins each cell's three into one particle of 3000, and the remove's total 3000 is still the cell's water.
  - `crowded_pool`: every particle and entry is above SIZE_MAX_Q, so the size clause would divide each, but the tail's applies leave no slot free behind their spawns (22 into 22, then 16 into 16).
  - The record's two sentences: `task17.md`'s paragraph is replaced with what the runs show; this section is the report's.
- **M2.** The guard holds `read == listed and listed > LiquidDispatchPlan.STAGE_FILES.size()`, where `read` counts the listed files whose text is not empty. Its docstring names the forms its reading recognises and the ones it would miss (a return type of two words or another type, a name on another line), in one sentence.
- **M3.** One paragraph in `task17.md`:
  - base, Task 16c: Vulkan 1_828 µs (max 4_005, load 6.85), Metal 3_919 µs;
  - round 2: 3_961 µs and 3_955 µs;
  - this round: Vulkan 22_744 µs at load 37.99 in the gate run and 3_951 µs in the diagnostic run at load 11.71, Metal 4_021 µs.

  The cause was not sought.
- **The records.** `task17.md` gains a "Fix round 1" section with the runs, the tally by kind and the sweep's table. The round-2 logs are kept as they are. This round's logs are `unit_task17_fix1.log`, `integration_task17_fix1.log`, `windowed_vulkan_task17_fix1.log`, `windowed_vulkan_task17_all_lines.log`, `windowed_metal_task17_fix1.log` and `sweep_probe_task17_fix1.log`, all untracked.

### The sweep's table

The size rule acts only in an apply. The table covers every fixture of the windowed tests that reaches one and holds a sliver with a partner of its key in its cell, or a particle above the spawn amount. The census is a headless probe, logged in `sweep_probe_task17_fix1.log`.

| fixture | what it lays | compared to | premise |
| --- | --- | --- | --- |
| parity_apply `small_pool`, `asleep_lists`, `request()` | 20_000 since round 2 | written lists | restored under R302 |
| parity_apply `busy_pool` | three slivers of 1000, 400_001 alone | written fault lines; the twin's state | holds; its sentence names the mend |
| parity_apply `split_wakes`, `stage_alone_wakes` | 400_001 alone | written wake and counts | holds (one split under either clause) |
| parity_apply `stale_items` | three slivers of 1000 a cell, cells 5 to 7 | written dispatches; the twin's state | holds; sentence made true |
| parity_apply `crowded_pool` | 250 of 600_000 | written entries, rows, counts | holds (no free slot behind the spawns); sentence made true |
| parity_apply `dead_slot_pool` | one sliver, no partner | written wake and cover | holds; sentence made true |
| parity_apply clauses 1 and 7 | by design | the twin's state; times | nothing owed |
| lost_read `pool()` and its requests | 1000 ×3, requests of 500 | written fault lines | false: restored (R303) |
| lost_read clause 11 (`_pool_tick`) | 254 of 2000, paints 3000 + k | the line's 254 | false: drops at 20_000 (R303) |
| unit `_pool_tick` users | the same, by default | the twin's own figures, headless | unchanged; they pass |
| readback `compare_hold_mark` | 1000 ×3 | written `[21, 0, 0, 1, 8, 1]` | false: restored |
| readback's rest scenes | 76 above the spawn amount, none above SIZE_MAX_Q, no sliver with a partner | written boundary figures | holds |
| parity scenes `crowded` (273), `one_cell` (144), `bubble_rising`, `laid_on_mercury`, `tall_pool`, `edge_16` | slivers with partners, or particles above the spawn amount | the twin's state | nothing owed |
| readback states `keys_past_the_slots`, `sums_past_a_word`, `a_crowded_cell`, `short_pool` | slivers with partners | the twin's readback; no apply | nothing owed |
| scenarios at 96x72 | pours | pinned by replay on the device | Task 20's re-take, as before |

### The all-lines run by kind (Vulkan)

- `liquid_parity_stages`, 2 differences: `cell_start` 1 and `particles` 1, whole substeps. A substep's state.
- `liquid_parity_tick`, 177 differences: `cell_start` 91 and `particles` 86. Every one is labelled by a substep or a call of substeps. A substep's state.
- `liquid_gpu_driver`, 4 differences: `particles` after calls of substeps. A substep's state.
- `liquid_parity_readback`, 34 differences:
  - in the state after a readback behind 1 or 12 substeps: `particles` 13 and `cell_start` 8;
  - in the readback built from that state: `slot_substance` 11 and `slot_count` 2.

  A substep's state. Between the base and round 2 the count fell from 37 to 34. Which three lines went cannot be traced, because the base printed eight.
- `liquid_parity_boundary`, 372 differences:

  | kind | count |
  | --- | --- |
  | hash | 67 |
  | the save's particles | 67 |
  | the counts bracket | 59 |
  | the readback's `live` | 55 |
  | the state's `live` | 50 |
  | `slot_count` | 20 |
  | the driver's words | 20 |
  | the state's `particles` | 17 |
  | `slot_substance` | 9 |
  | `changed` | 5 |
  | `slot_amount` | 2 |
  | the golden hash line | 1 |

  A substep's state, but by inference only. In each of the twelve scenes that differ, the first tick that differs shows the readback differing, which that tick's substeps build. No line separates a substep from the apply.
- `liquid_lost_read`, 11 differences: three a substep's state, and **eight read counts, not a substep's state**. These are handed back (above).
- `liquid_scenarios_gpu`, 35 clauses: pinned-by-replay figures and committed hashes. No line tells them apart. They are owed to Task 20's re-take.

### Totals

- **Headless:**
  - Unit: 1038 run, 1038 passed, no warning, no script error.
  - Integration: 11 run, 1 passed, 0 failed, 10 skipped.
- **Vulkan:** 11 run, 4 passed, 7 failed.
  - `liquid_parity_apply` PASS, with `0 difference(s) (by case: none)`.
  - `liquid_lost_read` FAIL, 11 differences: the three substep lines and the eight read counts.
- **Metal:** identical to Vulkan with timings masked, and `liquid_parity_apply` PASS.
- Against round 2, every test's line is the same except `liquid_parity_readback` (the hold mark only; still 34 differences) and `liquid_lost_read` (22 down to 11).

### Every command that ran Godot (fix round 1)

| command | start | end |
| --- | --- | --- |
| `timeout 120 godot --headless --import --path .` | 03:03:39 | 03:03:46 |
| `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd` | 03:03:46 | 03:11:35 |
| `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd` | 03:11:35 | 03:11:47 |
| `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd` (gate) | 03:12:05 | 03:20:55 |
| the same, with the listing limits raised (diagnostic; limits restored by a script in the same command) | 03:21:31 | 03:26:56 |
| `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . -d --script tests/integration/run_integration_tests.gd` (Metal) | 03:29:08 | 03:33:51 |
| `GODOT_SAFE_TIMEOUT=300 tests/godot_safe.sh --path . --headless -d --script <scratch>/sweep_probe.gd` | 03:34:25 | 03:34:35 |

- Each run had stdin from `/dev/null`, a log and a time limit, and the probe lock was absent before each.
- At most one Godot process of mine was alive at a time.
- There is no new crash report; the newest is of 2026-12-16, checked at 03:36.
- Every wait loop was bounded and printed "gave up" at its bound. None is running now.

### Self-review (fix round 1)

- No code line of the twin or of the stage changed.
- The test-code changes are fixture amounts (20_000) and the guard's count. Every other change is a comment.
- No expected figure or line moved. The listing limits are back at their committed values: `git diff` of those lines is empty, and `LISTED := 8` remains in the readback test.
- The gate Vulkan run took 8 min 50 s under a machine load of 36 to 38 that came from no run of mine. That is under the ten minutes.
- Nothing is staged or committed, and `project.godot` is untouched.

Processes stopped: none.

## Fix round 2 (2026-12-23): DONE, committed 2d365f9

Ruling R304 applied.

- **The constants, recounted by hand.**
  - `DOWNLOAD_READS := 1 + 1 + 54`: the driver's words, the scalars, and all 54 rows of `buffer_rows`. Every row holds a word on the pool with its lists built (3 live particles, 3 list entries, every other array sized by the grid, the slots or the table).
  - `SLOW_READS := 1 + 1 + 1 + 53`: the readback buffer's own read, the driver's words, the scalars, and every array except `cell_particles`, which holds no word on `escaped_past_the_room()`'s 2x2 state.
  - The five arrays of `4aee27a` hold a word on both states: `rest_liquid` and `p_air` hold a word per cell, `cell_sub_condensed` and `cell_slab_amount` a word per cell per id, and `slab_order` a word per id.
  - The constants' docstrings give this derivation. The test's figures were already formed from the constants, so only sentences changed: the header's clauses 8, 9, 11 (reflowed only), 15, 16 f and 17, and clause 15's docstring. They now read 56, 55 = DOWNLOAD_READS - 1, 58 = 2 + DOWNLOAD_READS, 58 = 1 + 55 + 2, and "the 56th". No expectation moved.
- **The hold, red first.**
  - `lost_read_counts_follow_buffer_rows` sits in `tests/unit/test_liquid_gpu_frame.gd`, beside `gpu_buffer_rows_cover_state`, with a helper `_rows_holding_a_word`. It reads `TestLiquidLostRead.DOWNLOAD_READS`, `SLOW_READS` and `pool()` directly; the windowed script is readable from the unit suite by its class_name.
  - Its message names the two constants as the place to recount. Its docstring says why it exists.
  - Red run, before the constants moved: the one test, run through the wrapper by a scratch runner. It gave FAIL, expected `[56, 56]`, got `[51, 51]` (1 + 1 + 49 and 1 + 1 + 1 + 48), with no script error. Log: `logs/device/unit_task17_fix2_red.log`.
- **The gates.**
  - Unit suite: 1039 run, 1039 passed, no warning, no script error.
  - Headless integration: 11 run, 1 passed, 0 failed, 10 skipped.
  - Vulkan, then Metal: 11 run, 4 passed, 7 failed on each.
    - `liquid_parity_apply` PASS on both, 0 differences.
    - `liquid_lost_read` FAILs with the three substep-state lines and nothing else: `cell_start[41]` behind the upload, `[1, 42, 6]` against the twin's `[1, 44, 4]`, and clause 3's `[1, 0, 0, 1]`. Neither log holds a line of the slow road's write-back; the fix-1 Vulkan log held one.
    - The other nine tests: every line is the same as fix round 1's once timings are masked. Metal's lines equal Vulkan's.
- **The machine load** was low this round, 1 to 9, and no run came near ten minutes. task17.md gives the load beside each run of both rounds. Its sandbox sentence says fix round 1's Vulkan gate figure (22_744 µs at load 37.99) is no measurement. This round: Vulkan 3_950 µs (max 3_957) at load 1.74, and Metal 1_822 µs (max 4_028) at 2.45. The cause was not sought.
- **The records.** In task17.md the old "Fix round 1" section is now "Fix rounds 1 and 2". It holds R303 and R304 and what each changed, the run table with the loads, the final tallies, the crowd and sandbox table of both rounds, the all-lines tally by kind (with the boundary's inference sentence), and the sweep's table.
- **The commit.** One commit, `2d365f9`, holds both fix rounds' tree changes and all their logs (the fix1 logs, the all-lines log, the fix2 logs and the red log), staged by path. `project.godot` is not in it.

### Every command that ran Godot (fix round 2)

| command | start | end | load at start |
| --- | --- | --- | --- |
| `GODOT_SAFE_TIMEOUT=300 tests/godot_safe.sh --path . --headless -d --script <scratch>/hold_runner.gd` (red) | 03:39:46 | 03:39:47 | 1.25 |
| `timeout 120 godot --headless --import --path .` | 03:41:53 | 03:41:54 | |
| `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd` | 03:41:54 | 03:45:44 | 1.13 |
| `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd` | 03:45:44 | 03:45:45 | |
| `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd` | 03:47:52 | 03:52:18 | 0.98 |
| `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --rendering-driver metal -d --script tests/integration/run_integration_tests.gd` | 03:52:34 | 03:57:16 | 3.36 |

- Each run had stdin from `/dev/null`, a log and a time limit, and the probe lock was absent before each.
- One Godot process at a time.
- No new crash report; the newest is still of 2026-12-16.
- Every wait loop was bounded and printed "gave up" at its bound. None is running.

### Self-review (fix round 2)

- No code line of the twin, the stage or the frame changed.
- In the windowed test, only the two constants' values changed among code lines, plus comment text.
- The hold is new test code. The red run covered the single test, not the whole suite.
- Concern: the hold's message prints the row count of a 4x4 grid built from literals (the pool's size). It is a message only.

Processes stopped: none.
