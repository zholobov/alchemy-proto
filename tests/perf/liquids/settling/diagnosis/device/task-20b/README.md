# Task 20b's records (the settling work, at the owner's pause after Task 20; 2026-12-23)

Task 20b is a task added on the owner's word ("yes rewrite", 2026-12-23) after the count of the settle stage's steps (`../task-20/cost-probe/task-20-cost-probe.md`, ruling R323). The settle stage's device form, the pack `tests/integration/liquids/liquid_settle_pack.gd` and its transcription `src/shaders/liquids/liq_settle.glsl`, keeps for the length of one pass the slopes of a class (`slopes`) and the next class under a density (`next_class`): `CLASS_MEMO = 8` classes and `UNDER_MEMO = 9` askings, emptied by `begin_pass`. A class or an asking past that room is walked at every asking, so the two constants bound the memo and no result. The twin is untouched and no pin, hash or judged figure moved. Commit `dedcccc` (on base `4ce266d`); rulings R324 to R326 of the settling ledger.

| file | what it is |
| --- | --- |
| `task-20b-brief.md` | the task as the controller wrote it: the goal, the files, the invariant, the interfaces, the order of work, the mutations, the gates, the times to take, the run rules |
| `task-20b-report.md` | the implementer's report |
| `review-20b-report.md` | the one review, eight named risks: approved, four Minors |
| `scratch/` | the task's scratch runners as text (the twin and the pack on the two new states, the pack's tests alone, the six mutations by exact text, the run chains, the bounded wait for a quiet machine); records, not part of the project. Task 20's runners (`one_test.gd`, `profile_poured.gd`, `submissions.gd`, `crowd_scale.gd`) were used unchanged and are in `../task-20/scratch/` |

The record of every run is `tests/perf/liquids/settling/logs/device/task20b.md`, with the logs named `*task20b*` beside it. `tests/perf/liquids/REPORT.md` has the dated subsection "Since the settle stage keeps a pass's class sums".

## What rests on what

The memo is right because of the stage's own order: between `begin_pass` and `apply_best` the only stores are the `best_*` globals and the scratch (`due`), and neither walk reads them; `apply_best`, its callees and `finish_pair` ask neither memo. The reviewer read that at every call site of both texts. Between passes a class's slopes do differ (the count saw it 48 times in one phase), which is why the memo is a pass's and `begin_pass` empties it.

## What the runs showed

- Unit suite 1 051 of 1 051 (two new tests), no script error, no warning. Integration headless: 11 run, 1 passed, 0 failed, 10 skipped.
- Windowed, 11 of 11 on each driver (`gate_windowed_vulkan_task20b.log`, driver line "Vulkan 1.2.357"; `gate_windowed_metal_task20b.log`, driver line "Metal 4.0"). The twelve 96x72 scenes hold their committed hashes on both.
- Two new states of ten classes (`memo_ten_classes_upright`, `memo_ten_classes_side_by_side`) whose first candidate rests on the tenth class, past both memos' room: they go to the pack's states test, the twin's tests and the device's clause 12 (1 030 cases, 206 states and scenes, 23 solvers).
- Six mutations, each seen red in a valid run and taken out: in the pack, no reset of `slope_count` (4 tests fail), a full memo that returns entry 0's words (2), a full `next_class` memo that returns 0 (2); in the shader, on Vulkan, the same three (228, 8 and 8 differences from the twin). The unmutated stage parity: 0 differences.
- No Godot crash report was added (2 before, 2 after every run).

## The times, before and after

On the M5 Max, a quiet machine (the controller's taking, 1-minute load 1.6 to 1.8; the implementer's own after-runs were taken at loads of 2 to 10 and agree to within a few percent):

| measure | before (Task 20) | after, Vulkan | after, Metal |
| --- | --- | --- | --- |
| poured, the longest call of twelve substeps | 1 085.6 to 1 091.4 ms | 352.2 ms | 355.4, 355.5 ms |
| poured, the mean call | 243.5 to 244.0 ms | 96.0 ms | 96.9, 97.0 ms |
| poured, calls of 159 at or over 100 ms / 500 ms | 89 / 22 | 81 / 0 | 83 / 0 |
| wash, the longest call | 106.9 to 107.2 ms | 70.3 ms | 78.3, 77.8 ms |
| fill, the longest call | 88.3 to 88.8 ms | 57.2 ms | 56.6, 56.4 ms |
| poured at tick 57, the four settle phases of a substep | 113.5 ms (Vulkan) | 37.1 ms | 37.8 ms |
| the same four phases in the twin, GDScript on the CPU | 85.1 ms | 79.9 ms | 80.1 ms |
| one pair of 1 200 slivers in an over-full cell, phase 0 (Vulkan, the implementer's run) | 399 814.6 ms | 44 084.4 ms | |
| clause 12's slowest state, `edge_fill_at_the_words_end` (Vulkan, the implementer's quiet run) | 737.7 ms | 645.2 ms | |

Every scene but poured has its longest call under 100 ms. About half of poured's calls are still at or over the tick's 100 ms, the crowd of 1 200 still takes 44 s for one dispatch, and the arithmetic's edge state is where it was: the walks the memo does not serve (`read_key`, `first_of_key`, `is_paced`, `gain_of`, the walks that enumerate the candidates, `exchange_with`, `change_receiver`) are as they were and are the performance plan's.

The controller's estimate before the task, arithmetic from the step counts and not a measurement, was about 0.3 s at the longest and a mean of 60 to 70 ms: the longest came near (0.35 s) and the mean was missed by half.

## What was not as the brief had it

- **A file outside the brief's list changed**: `tests/unit/shader_fixtures/routines_only.glsl` names `liquid_settle.glslinc` by md5, so its one hash line took the new hash, as the static guard asks. The brief's omission.
- **The third shader mutation is red.** The brief allowed it to stay unproven on the device; the new states make the full-memo path decide a candidate, so it shows 8 differences.
- **The after-times were first taken on a loaded machine** (other programs' Godot processes, left alone); the controller took the profile and the submissions again on a quiet one. On the way the controller's first chain ran on Metal under logs named for Vulkan (an unquoted shell variable held the driver flag); the driver line of each log showed it before a figure was read, and the logs carry their true driver's name.

## The review (R326)

Approved, no Critical and no Important. Three Minors were slips in the records and are mended in the records' commit: `REPORT.md`'s "as before" on wash's longest call, the Vulkan run that gives the counts before, and the `slopes` row of `STAGES_REREAD.md` (it named `apply_best`'s callees alone where `finish_pair` stores particles too). The fourth, one blank line between two functions of `tests/unit/test_liquid_settle_pack.gd`, is parked for the final review.
