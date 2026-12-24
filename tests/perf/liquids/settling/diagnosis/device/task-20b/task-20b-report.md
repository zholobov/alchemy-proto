# Task 20b report: the settle stage's device form keeps a pass's class sums

Implementer's report, 2026-12-23. The brief: `task-20b-brief.md` beside this file (rulings R324, R325). The full record of the runs is `tests/perf/liquids/settling/logs/device/task20b.md`; this report gives the outcome, the figures and the concerns.

## Status

DONE_WITH_CONCERNS (the concerns are below; none touches a result). Commit `dedcccc` on `feature/liquids` (not pushed). This file is not part of the commit.

## What was done

- `tests/integration/liquids/liquid_settle_pack.gd`: `CLASS_MEMO = 8`, `UNDER_MEMO = 9`; members `slope_count`, `slope_rho`, `slope_words`, `under_count`, `under_key`, `under_next` (sized in `_init`); `slopes_walk` and `next_class_walk` hold the old bodies unchanged; `slopes` and `next_class` look in the memo, else walk and keep while there is room; `begin_pass` empties both. The header and `begin_pass`'s docstring say what is.
- `src/shaders/liquids/liquid_settle.glslinc`: the two constants (`const int NAME = <int>;`). New md5 `c0743724c89bd3b1ce466cf2e39f07eb`.
- `src/shaders/liquids/liq_settle.glsl`: the same functions and globals (`slope_rho`, `slope_a_hi`, `slope_a_lo` uint, `slope_b_hi`, `slope_b_lo` uint, `under_key`, `under_next`, the counts), `begin_pass`'s resets, the include-hash line, the header's "The loops", "The rule of a value read from a buffer" and "The cost" in the present tense. Line numbers: `begin_pass` 440, `slopes_walk` 512, `slopes` 559, `next_class_walk` 832, `next_class` 848.
- `tests/unit/shader_fixtures/routines_only.glsl`: its include-hash line for `liquid_settle.glslinc` set to the new md5 (the static guard `guard_liquids_spirv_no_float_type` refused the stale one; see the concerns).
- `tests/unit/test_liquid_settle_pack.gd`: `settle_pack_memo_equals_the_walk`, `settle_pack_memo_is_a_passs`; `STAGE_FUNCTIONS` 70 to 72 names (`slopes_walk`, `next_class_walk`), the guard's count and comment with it.
- `tests/integration/liquids/liquid_settle_states.gd`: `MEMO_DENSITIES`, `memo_props()`, `memo_classes()`, `memo_state(sort)`, `_memo_cases()`: `memo_ten_classes_upright` and `memo_ten_classes_side_by_side`, ten classes, the first pass's candidate the exchange of Memo0 against two eighths of Memo9, the tenth class, past both memos' room. Header count of hand-laid pairs four to six.
- `tests/perf/exact_arith/STAGES_REREAD.md`: five rows (`begin_pass`, `slopes_walk`, `slopes`, `next_class_walk`, `next_class`), the caption, a dated bullet: 239 functions over 34 files, 181 in the stages, `liq_settle` 72; atomics 39.
- `tests/perf/liquids/REPORT.md`: the subsection "Since the settle stage keeps a pass's class sums (the settling plan's Task 20b, 2026-12-23)", after Task 20's subsection.
- `tests/perf/liquids/settling/logs/device/task20b.md` and the logs `*_task20b.log`.

The invariant was read in every function of both texts before a line was written (listed in `task20b.md`): between `begin_pass` and `apply_best` only the `best_*` globals and the scratch (`due`) are stored, and neither walk reads them. It holds as written.

## Gates of record (the final tree, but a comment)

- import: exit 0 (18:50:31).
- unit, headless: 1051 run, 1051 passed, 0 warnings, `godot_safe: no script error (Godot's exit status 0).` (18:50:33 to 18:55:24, `gate_unit_task20b.log`). Again after the last comment edit: see "the last unit run" below.
- integration, headless (`GODOT_SAFE_TIMEOUT=600`): 11 run, 1 passed, 0 failed, 10 skipped; no script error.
- windowed Vulkan (`--rendering-driver vulkan`, `GODOT_SAFE_TIMEOUT=900`): 11 of 11; no script error; driver line `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max`. Clause 12: 1030 settle cases, 206 states and scenes on 23 solvers.
- windowed Metal (no flag): 11 of 11; no script error; driver line `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)`. The engine's one `WARNING: Never signaled fence.`, as in Task 20's gate; no `timeout waiting for fence`.
- Crash reports: 2 before the first run, 2 after the last.

After the gates one comment changed: the header of `liquid_settle_states.gd` counts its hand-laid pairs as six (was four) and names the two memo pairs. The import and the unit suite ran again on the final tree (20:32:06 to 20:36:40, `gate_unit_final_task20b.log`): 1051 run, 1051 passed, no warning, `godot_safe: no script error (Godot's exit status 0).`

## Failing first and mutations

- Failing first (Step B, the memo absent): 1051 run, 1049 passed, 2 failed, the two new tests, by assertion; no script error (`unit_red_task20b.log`). The new cases passed (Step A changed no behaviour).
- P1 (pack, `begin_pass` keeps `slope_count`): red, 4 failed: `settle_pack_memo_is_a_passs`, `settle_pack_equals_twin_on_states` (104 wrong), `settle_pack_equals_twin_drawn`, `settle_pack_every_kind_scene`.
- P2 (pack, memo full returns entry 0's words): red, 2 failed: `settle_pack_memo_equals_the_walk`, `settle_pack_equals_twin_on_states` (the two new cases).
- P3 (pack, memo full: `next_class` returns 0): red, the same 2.
- S1 (shader, `begin_pass` keeps `slope_count`), stage parity alone windowed on Vulkan: FAIL, 228 differences.
- S2 (shader, memo full returns entry 0's words): FAIL, 8 differences, the two new cases (each phase and the whole stage, plain and over stale slots).
- S3 (shader, memo full: `next_class` returns 0): FAIL, the same 8. S3 is red because both new cases' first candidate rests on the tenth class, past `UNDER_MEMO`.
- The unmutated stage parity alone on Vulkan: PASS, 0 differences. Every mutation was taken out by exact text; no trace of one is in the diff.

## Counts that moved

Unit tests 1049 to 1051; `STAGE_FUNCTIONS` 70 to 72; settle states 191 to 193 (comparisons 2483 to 2509); order-free comparisons 1734 to 1752, acting phases 177 to 179; names read by the text guard 302 to 314; clause 12 cases 1020 to 1030 (204 to 206 states and scenes; solvers 21 to 23); `STAGES_REREAD.md` 237 to 239 functions, 179 to 181 in the stages, `liq_settle` 70 to 72. No pin, hash or judged figure moved.

## Times before and after (no threshold set)

- poured, the longest call of twelve substeps: Vulkan 1085.6 to 367.8 ms, Metal 1088.2 to 375.8 ms; the mean 243.5 to 101.0 (Vulkan), 244.0 to 107.0 (Metal); calls at or over 500 ms 22 to 0 on both; at or over 100 ms 89 to 80 (Vulkan), 83 (Metal).
- wash's longest 106.9 to 74.9 / 78.7 ms; fill's 88.8 to 55.4 / 57.0 ms. Every scene but poured under 100 ms on both drivers.
- poured at tick 57, phases 0 to 3 alone on Vulkan: 46.8, 36.8, 29.0, 0.9 to 21.9, 10.2, 6.5, 0.8 ms.
- Clause 12's slowest run (`edge_fill_at_the_words_end`): Vulkan 737.7 to 645.2 ms (quiet) / 645.7 (the gate); Metal 771.3 to 810.1 ms under a load of 9 to 32: about where it was.
- crowded cell, 1200 particles: phase 0 399 814.6 to 44 084.4 ms; phase 2 from STOPPED at 600 s to 47 565.3 ms. 64 to 512 particles: unchanged (4 to 25 ms).

## Concerns

1. **The load.** Other Godot processes on the machine (not this task's; left alone) held the 1-minute load at 20 to 34 for long stretches (18:00 to 18:44, 19:00 to 19:45) and at 5 to 14 after. The after timings ran at loads of 2 to 10 (each in `task20b.md`), the before ones at 0.6 to 3.8. The direction of every large change (poured, the crowd at 1200) is far beyond what load would explain, and goes the other way; the small ones (clause 12's edge state, the small crowds, Metal's gate figures) are within the noise of the load.
2. **A fixture outside the brief's list changed.** `tests/unit/shader_fixtures/routines_only.glsl` (from commit 2c45d28) names `liquid_settle.glslinc` by md5, so its line had to take the new hash or `guard_liquids_spirv_no_float_type` fails. Only that line changed.
3. **P1 does not turn `settle_pack_memo_equals_the_walk` red**, by design: that test asks within one pass. `settle_pack_memo_is_a_passs` and the twin comparisons hold the reset.
4. **`STAGES_REREAD.md`'s "What the table holds"** names no function count, so the totals were written into the dated bullet only.
5. Clause 12's slowest state, `edge_fill_at_the_words_end`, does not gain from the memo; poured's and the crowd's costs were the ones the cost probe put in `slopes` and `next_class`. The remaining walks (out of scope here) are the next place to look if the stage's cost is reopened.
6. A comment edit came after the gates (concern-free, but named): see "Gates of record".

## Scratch runners used (not committed)

In `/private/tmp/claude-501/s/920716249564/scratchpad/t20b/`: `memo_twin.gd` (the twin, the tally and the pack on the two new states), `pack_only.gd` (the pack's tests alone), `mut.py` (P1 to P3, S1 to S3 by exact text), `stepC.py`, `run_pmuts.sh`, `run_smuts.sh`, `run_gates_headless.sh`, `run_gate_windowed.sh`, `run_timings.sh`, `wait_quiet.sh` (a bounded wait for a quiet machine), and Task 20's `one_test.gd`, `profile_poured.gd`, `submissions.gd`, `crowd_scale.gd`, copied unchanged.
