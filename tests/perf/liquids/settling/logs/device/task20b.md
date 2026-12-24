# Task 20b: the settle stage's device form keeps a pass's class sums (2026-12-23)

The settle stage on the device was correct and slow. The count made at the pause after Task 20 (`tests/perf/liquids/settling/diagnosis/device/task-20/cost-probe/task-20-cost-probe.md`, items 1 to 3) put 70 to 80 percent of the stage's member-walk steps on `poured` at tick 57, phases 0 to 2, in two functions, `slopes` and `next_class`, nearly all of them a walk already made in the same pass for the same key. This task makes the device form (the pack `tests/integration/liquids/liquid_settle_pack.gd` and its transcription `src/shaders/liquids/liq_settle.glsl`) form each once a pass and read it again from a memo of the pass. Rulings R324 and R325; the brief is `.superpowers/sdd/2026-11-23-liquid-settling/task-20b-brief.md`. No result changed: the twin (`src/liquids/twin/`) is not touched, no pin, hash or judged figure moved, and the stage on the device equals the twin on every state, as before.

Clock times are PST, read from `date`. Every `-d` run went through `tests/godot_safe.sh` with stdin from `/dev/null` and a time limit (`GODOT_SAFE_TIMEOUT` and a shell `timeout`). One Godot process of this task ran at a time, one window at a time, headless before windowed, Vulkan before Metal. The probe lock was absent before every run, and each timing run took it and removed it. Crash reports (`ls ~/Library/Logs/DiagnosticReports/ | grep -ic godot`): 2 before the first run, 2 after the last.

**The machine was loaded by others.** From 18:00 to about 18:44, and again from about 19:00, other Godot processes on the machine (not this task's, and left alone) held the 1-minute load between 20 and 34. The load of every run is in the tables. No correctness result depends on it; the times do, and the section on times says which runs were taken quiet.

## What changed

- **The pack** (`liquid_settle_pack.gd`):
  - two constants, `CLASS_MEMO = 8` (the classes whose slopes a pass keeps) and `UNDER_MEMO = 9` (the askings of `next_class` a pass keeps: `RHO_END` and eight classes, so a pair of eight classes is whole in both memos);
  - six members, sized in `_init` as `paced_keys` is: `slope_count`, `slope_rho` (`CLASS_MEMO` words), `slope_words` (`CLASS_MEMO << 2` words, four a class in the order `slopes` returns them), `under_count`, `under_key` and `under_next` (`UNDER_MEMO` words each);
  - `slopes_walk(rho_k)` and `next_class_walk(under)` are today's `slopes` and `next_class`, their bodies unchanged statement for statement;
  - `slopes(rho_k)` looks for the class among the first `slope_count` kept; found, it returns the four kept words and walks nothing; not found, it walks, keeps the class and its words while `slope_count < CLASS_MEMO` (and raises the count), and returns the walk's words. With the memo full it walks and keeps nothing. `next_class(under)` is the same over `under_key`, `under_next`, `under_count` and `UNDER_MEMO`;
  - `begin_pass` sets `slope_count = 0` and `under_count = 0` beside the statements that clear the best candidate;
  - no call site changed; no bound was added: a class or an asking past a memo's room is served by its walk at every asking, so the result is the same for any count of classes;
  - the header's paragraph on the class sums says what is: the two walks, and a new bullet on the memo, the invariant it rests on and why no figure of the memo bounds a result. `begin_pass`'s docstring names the empty memo.
- **The include** (`liquid_settle.glslinc`): `const int CLASS_MEMO = 8;` and `const int UNDER_MEMO = 9;`, after `PACED_KEYS`, with a comment, in the form the guard's reader takes. The stage's `include-hash` line is the new md5, `c0743724c89bd3b1ce466cf2e39f07eb`, and so is the fixture `tests/unit/shader_fixtures/routines_only.glsl`'s line, which names the same include (the static guard `guard_liquids_spirv_no_float_type` refused the stale line on the first Step A run; see the runs).
- **The shader** (`liq_settle.glsl`): the same functions under the same names, in its own forms: callee first (`slopes_walk` above `slopes`, `next_class_walk` above `next_class`), out parameters for the two-word slopes; the globals `slope_count`, `slope_rho[CLASS_MEMO]`, `slope_a_hi`, `slope_a_lo` (uint), `slope_b_hi`, `slope_b_lo` (uint), `under_count`, `under_key[UNDER_MEMO]`, `under_next[UNDER_MEMO]`; `begin_pass`'s two resets. The header: the GLSL's own forms (the four arrays where the pack has one of four words a class), "The loops" (the memo's two scans run to `slope_count` and `under_count`, each at most its constant; no word read before it is written), "The rule of a value read from a buffer" (a kept slope or next class is formed from particle words and used later in the same pass, before any store to the particles, and dies at `begin_pass`), "The cost" (what a pass walks, with the count's figures by reference).
- **The tests**: `tests/unit/test_liquid_settle_pack.gd` gains `settle_pack_memo_equals_the_walk` and `settle_pack_memo_is_a_passs`, and its `STAGE_FUNCTIONS` takes `slopes_walk` and `next_class_walk` (70 names to 72, the count in the text guard and its comment with it). `tests/integration/liquids/liquid_settle_states.gd` gains `MEMO_DENSITIES`, `memo_props()`, `memo_classes()`, `memo_state(sort)` and two cases in `cases()`, `memo_ten_classes_upright` and `memo_ten_classes_side_by_side` (below).
- **Records**: `tests/perf/exact_arith/STAGES_REREAD.md` (the five rows, the table's caption and a dated bullet; ruling R293), this file, `tests/perf/liquids/REPORT.md` (a subsection), the logs `*_task20b.log` beside this file.

## The invariant, read before a line was written

Between `begin_pass()` and `apply_best()` nothing that the walk of `slopes` or of `next_class` reads is stored. Read in the pack and in the shader, every function that can run in that span:

- the builders `moves_from`, `swaps`, `exchanges_from`, `exchange_with`, `try_exchange`, `try_change`, `change_receiver`, `shares`, `exchange_shares`; and what they call: `walk_start`, `walk_more`, `walk_in_a`, `walk_head`, `walk_next`, `run_end` (shader), `word_of`, `amount_of`, `class_of`, `viscosity_of`, `side_of`, `member_of`, `takes_part`, `same_key`, `toward_b`, `compression`, `comp_change`, `transfer_change`, `slopes`, `slope_of`, `cell_change`, `pair_change`, `value_under`, `offer`, `waits`, `due`, `gain_of`, `gain` (`sink_gain` in the shader), `share_cap`, `paces`, `paced_amount`, `next_class`, `first_of_key`, `is_paced`, `read_key`, `share_limit`, `held_to`, `optimum`, `xshare_g`, `xshare_amount`;
- the stores among them: `offer` and the builders' bodies store the best candidate's globals (`best_*`); `due` stores the scratch (`work` in the pack, `settle_work` in the shader), words 0 and 1 of the holder. Neither walk reads either: they read `W_AMOUNT`, the position words (through `side_of`, `cell_of_particle`), `W_SUBSTANCE` and `substance_density` (through `class_of`) and the cell lists;
- the particles are stored through `set_particle` in `apply_best`'s callees (`take_share`, `take_exchange_share`, `pass_amount`, `pass_word`, `swap_places`, `exchange_words`, `seat`, `cross_over`, `cross_group`) and in `finish_pair` alone; `mark_paced` (in the two `take_` functions) stores `paced_keys`, read by `is_paced` alone; `pay` stores the scratch; `begin_pair` stores the scratch and the pair's globals, before the first pass. None of them runs between `begin_pass` and `apply_best`;
- after `apply_best`, the next asking of either memo is behind the next `begin_pass` (`settle_pair`'s loop: `begin_pass`, the seven builders, the test of `best_kind`, `apply_best`; after the loop only `finish_pair`, which asks neither).

The invariant holds as the brief states it, in both texts. The cost probe's own memo saw the same: 0 differing results of a repeated key within a pass in every state it counted (item 3).

## The new cases (`LiquidSettleStates._memo_cases`)

`memo_props()` is the fixture's table with ten liquids "Memo0" to "Memo9", densest first, at 13.0, 9.0, 7.0, 5.0, 3.0, 2.0, 1.5, 1.2, 1.1 and 0.8 times water's density (ppm 13_000_000 down to 800_000), heat capacity 100_000 ppm, viscosity 100_000 ppm (unpaced). Their classes, densest first: 212 992, 147 456, 114 688, 81 920, 49 152, 32 768, 24 576, 19 660, 18 022, 13 107. `memo_state(sort)` lays both cells full (FRAC_ONE each): in a, a quarter of a cell of Memo0 and 98 304 q (three thirty-seconds) of each of Memo1 to Memo8; in b, eight eighths of Memo9. "v" (cell 4 over cell 7, phase 3) gives every particle of the upper cell a sink credit of POS_ONE; "h" (cells 5 and 6, phase 1) does not.

Why so: gravity is open (the guard: (212 992 * 262 144 >> 20) + 1 = 53 249, times 2^20 + 2^20 + 2^18 under 2^40) and the pair is not loud (no speed, liquids alone), so `moves_from` asks `slopes` for all ten classes in the first pass, densest first in a's order then b's, and `exchanges_from` walks the whole chain of classes, eleven askings from `RHO_END` down to 0, the tenth and the eleventh of them (under Memo8's class and under Memo9's) past the memo's room. With both cells full no move and no swap of unequal amounts is valued under (0, 0), and the only candidate of the first pass is the exchange of Memo0's quarter for two eighths of Memo9, the class past both memos' room: its second transfer's slopes are Memo9's (the tenth class asked) and its class is the chain's tenth. The twin (scratch `memo_twin.gd`, 17:58:50, valid run):

- `memo_ten_classes_upright`: phase 3 takes 9 passes (an exchange, six exchanges with change, two swaps); every particle of a ends in b and every Memo9 particle in a; the tally meets `pair: three classes or more`, `taken: exchange`, `exchange: one for many` (declared), and 19 other names;
- `memo_ten_classes_side_by_side`: phase 1 takes 4 passes (an exchange and three exchanges with change); declared `pair: three classes or more`, `pair: horizontal`, `taken: exchange`.

## The runs

| run | start | end | load (1 min) before / after | log | last line | result |
| --- | --- | --- | --- | --- | --- | --- |
| import, base | 17:40:38 | | 1.03 | `import_baseline_task20b.log` | | exit 0 |
| unit, base `4ce266d` | | 17:45:31 | 1.03 / 4.36 | `unit_baseline_task20b.log` | `godot_safe: no script error (Godot's exit status 0).` | **1049 run, 1049 passed**, no warning |
| import and unit, Step A | 17:46:50 | 17:51:23 | 3.34 / 1.66 | `unit_stepA_stale_fixture_task20b.log` | `godot_safe: no script error (Godot's exit status 1).` | 1049 run, 1048 passed: `guard_liquids_spirv_no_float_type`, the fixture `routines_only.glsl` naming the include by its old md5; the fixture's line set to the new md5 |
| import and unit, Step A again | 17:52:25 | 17:58:04 | 3.68 / 4.15 | `unit_stepA_task20b.log` | `godot_safe: no script error (Godot's exit status 0).` | **1049 run, 1049 passed** |
| the twin on the two new states (scratch `memo_twin.gd`, headless) | 17:58:50 | 17:58:52 | | (console; figures above) | `godot_safe: no script error (Godot's exit status 0).` | both states: the pack equals the twin in every phase, the tally's run equals the twin's (an earlier start the same minute was INVALID, a parse error of the scratch file itself: no source) |
| the pack's tests alone, Step B (scratch `pack_only.gd`) | 17:59:16 | 18:00:05 | | (console) | `no script error` | the two new tests FAIL on the counts, the other six PASS |
| import and unit, **failing first** (Step B) | 18:00:11 | 18:09:51 | 7.67 / 30.63 | `unit_red_task20b.log` | `godot_safe: no script error (Godot's exit status 1).` | **1051 run, 1049 passed, 2 failed**: `settle_pack_memo_equals_the_walk` (slope counts [0 x 10], under counts [0 x 11], no class kept) and `settle_pack_memo_is_a_passs` (counts [0, 0] after the first askings; the kept slopes the walk's); the new cases pass (Step A changed no behaviour) |
| the pack's tests alone, Step C | 18:10:51 | 18:12:00 | | (console) | `no script error` | all eight PASS |
| import and unit, Step C | 18:12:39 | 18:21:07 | 29.57 / 28.48 | `unit_green_task20b.log` | `godot_safe: no script error (Godot's exit status 0).` | **1051 run, 1051 passed**, no warning |
| P1, P2, P3 (below) | 18:21:33 | 18:43:41 | 27.18 / 5.24 | `unit_mut_P{1,2,3}_task20b.log` | `godot_safe: no script error (Godot's exit status 1).` each | each red, below |
| stage parity alone, Vulkan, unmutated (scratch `one_test.gd -- test_liquid_parity_stages`) | 18:44:56 | 18:45:59 | 2.37 / 2.73 | `stages_vulkan_CLEAN_task20b.log` | `godot_safe: no script error (Godot's exit status 0).` | PASS, 0 differences; driver line `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` |
| S1, S2, S3 (below) | 18:45:59 | 18:49:22 | 2.73 / 4.87 | `stages_vulkan_S{1,2,3}_task20b.log` | `godot_safe: no script error (Godot's exit status 1).` each | each FAIL, below; each driver line `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` |

After the mutations the pack's and the shader's texts were checked free of them (`grep -c "slope_count == CLASS_MEMO\|under_count == UNDER_MEMO"` 0 in both; P1's and S1's reset present). The two begin_pass docstrings were then given the memo, a comment change, and the gates ran on the final tree.

## The mutations

Each was edited in by a script (`mut.py`: one exact text replaced, asserted unique), run through the wrapper, and taken out the same way.

| mutation | what it does | run | what it turned red |
| --- | --- | --- | --- |
| P1 | the pack's `begin_pass` does not reset `slope_count` | unit suite, headless | 1051 run, 1047 passed, 4 failed: `settle_pack_memo_is_a_passs`; `settle_pack_equals_twin_on_states` (104 wrong, from `level_three_one` on: a slope kept across an apply); `settle_pack_equals_twin_drawn`; `settle_pack_every_kind_scene`. Not `settle_pack_memo_equals_the_walk`, which asks in one pass and never resets |
| P2 | the pack's `slopes` with the memo full returns entry 0's words where it should walk | unit suite, headless | 1051 run, 1049 passed, 2 failed: `settle_pack_memo_equals_the_walk`; `settle_pack_equals_twin_on_states` (4 wrong: the two new cases, the phase and the stage of each) |
| P3 | the pack's `next_class` with the memo full returns 0 where it should walk | unit suite, headless | 1051 run, 1049 passed, 2 failed: `settle_pack_memo_equals_the_walk`; `settle_pack_equals_twin_on_states` (4 wrong: the two new cases) |
| S1 | the shader's `begin_pass` does not reset `slope_count` | stage parity, windowed, Vulkan | FAIL, 228 differences: the stage comparisons on the scenes (`tall_pool`, `crowded`, `edge_16` first), the stale pool's two substeps, and clause 12's settle states and scenes (`level_three_one` first; `scene_rooms`, `scene_open_edges`, `scene_every_kind`, the xshare states among them) |
| S2 | the shader's `slopes` with the memo full returns entry 0's words | stage parity, windowed, Vulkan | FAIL, 8 differences: the two new cases, each phase alone and whole, plain and over stale slots |
| S3 | the shader's `next_class` with the memo full returns 0 | stage parity, windowed, Vulkan | FAIL, 8 differences: the same 8 |

**S3 is red on the device.** Both new cases' first pass rests on the class past both memos' room: the exchange of Memo0 for two eighths of Memo9 (the chain's tenth class; `next_class` of the ninth class is the tenth asking, past `UNDER_MEMO`). With S3 the chain ends before Memo9, no candidate is valued under (0, 0), and nothing moves: `particles[1]` (the first particle's position y) 73 728 where the twin has 188 415 (upright), `particles[0]` 81 920 where it has 180 223 (side by side). S2 gives the same differences: with entry 0's words (Memo0's slopes) for Memo9, the exchange's second transfer is valued positive and is not offered.

Not run, as the brief says: a mutation that leaves `under_count` unreset (the classes stand for the pair's life, so it changes no result); `settle_pack_memo_is_a_passs` holds that reset by the count.

## The gates of record (the final tree)

| gate | start | end | load (1 min) before / after | log | driver line | result |
| --- | --- | --- | --- | --- | --- | --- |
| import | 18:50:31 | 18:50:33 | 4.14 | `gate_import_task20b.log` | | exit 0 |
| unit, headless | 18:50:33 | 18:55:24 | 4.14 / 3.32 | `gate_unit_task20b.log` | | `godot_safe: no script error (Godot's exit status 0).`; **1051 run, 1051 passed**; no warning |
| integration, headless | 18:55:24 | 18:55:25 | 3.32 / 3.22 | `gate_integration_task20b.log` | | `godot_safe: no script error (Godot's exit status 0).`; **11 run, 1 passed, 0 failed, 10 skipped** |
| windowed, Vulkan | 18:56:17 | 19:09:28 | 3.28 / 9.65 (29.06 at 19:02) | `gate_windowed_vulkan_task20b.log` | `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` | `godot_safe: no script error (Godot's exit status 0).`; **11 of 11**; no fence timeout |
| windowed, Metal (no driver flag) | 19:10:21 | 19:23:24 | 8.88 / 31.52 | `gate_windowed_metal_task20b.log` | `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)` | `godot_safe: no script error (Godot's exit status 0).`; **11 of 11**; no `timeout waiting for fence`; the engine's one `WARNING: Never signaled fence.`, as in Task 20's gate |

After the gates one comment changed: the header of `liquid_settle_states.gd` counts its hand-laid pairs as six (was four) and names the two memo pairs. The import and the unit suite ran again on that final tree: 20:32:06 to 20:36:40, load 8.21 / 3.38, `gate_unit_final_task20b.log`, `godot_safe: no script error (Godot's exit status 0).`; **1051 run, 1051 passed**, no warning; crash reports 2.

On both drivers `liquid_lost_read` logs its 23 "the solver is lost" lines, its own seams, as before. Every scene hash and every pinned figure stands: `liquid_scenarios_gpu` holds the twelve 96x72 scenes to their committed hashes on both drivers, and no pin was edited.

## Every count that moved

None is a pin; each is derived from `LiquidSettleStates.cases()` or from the pack's text, and the tests compute it.

| count | where | before | after | derivation |
| --- | --- | --- | --- | --- |
| unit tests | the unit suite | 1049 | 1051 | the two new tests |
| the stage's functions | `STAGE_FUNCTIONS` and `settle_pack_text_guards`' `== 72` and comment | 70 | 72 | `slopes_walk`, `next_class_walk` |
| settle states | `settle_pack_equals_twin_on_states` | 191 | 193 | the two new cases |
| comparisons there | the same | 2483 | 2509 | 13 a state (4 phases x 3, and the stage): 191 x 13, 193 x 13 |
| order-free comparisons | `settle_pack_order_free` | 1734 | 1752 | each new state has at most one pair a phase: 2 stale scratches x 4 phases + the stage = 9 a state |
| phases in which the pack acts | the same | 177 | 179 | each new state acts in one phase (3 upright, 1 side by side) |
| names read | `settle_pack_text_guards` | 302 | 314 | the pack's new functions, members, constants and locals |
| clause 12's cases | `liquid_parity_stages`, clause 12 | 1020 (204 states and scenes) | 1030 (206) | 5 stage runs a case (four phases and the stage) |
| clause 12's solvers | the same | 21 | 23 | the two new cases are each the first of their shape on `memo_props`' table (`settle_key`) |
| the functions read in `STAGES_REREAD.md` | its header | 237 over 34 files, 179 in the stages | 239, 181 | `liq_settle` 70 to 72 |

## The times, before and after

Each timing run took the probe lock and removed it after (the lock was absent before each). A bounded wait (`wait_quiet.sh`: the 1-minute load under 5, polled every 30 s, at most 40 polls) went before each; where it gave up the run went on and its load is in the table. No threshold is set on any time. The before figures are Task 20's, from the logs named; Task 20's were taken on a quiet machine (load 0.6 to 3.8).

| run | start | end | load (1 min) before / after | log | driver line | last line |
| --- | --- | --- | --- | --- | --- | --- |
| `profile_poured.gd`, Vulkan | 19:44:59 | 19:45:12 | 9.38 / 8.92 (the wait gave up) | `profile_poured_vulkan_task20b.log` | `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` | `godot_safe: no script error (Godot's exit status 0).` |
| `submissions.gd`, Vulkan | 20:05:13 | 20:06:14 | 9.90 / 10.88 (the wait gave up) | `submissions_vulkan_task20b.log` | `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` | `godot_safe: no script error (Godot's exit status 0).` |
| `submissions.gd`, Metal | 20:20:44 | 20:21:37 | 4.82 / 6.72 | `submissions_metal_task20b.log` | `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)` | `godot_safe: no script error (Godot's exit status 0).` |
| `crowd_scale.gd -- 64 128 256 512`, Vulkan | 20:26:37 | 20:26:39 | 4.20 / 4.11 | `crowd_scale_vulkan_task20b.log` | `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` | `godot_safe: no script error (Godot's exit status 0).` |
| `crowd_scale.gd -- 1200`, Vulkan, `GODOT_SAFE_TIMEOUT=900` | 20:26:39 | 20:28:14 | 4.11 / 1.99 | `crowd_scale_1200_vulkan_task20b.log` | `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` | `godot_safe: no script error (Godot's exit status 0).` (not STOPPED) |

Clause 12's line (`liquid_parity_stages`), before from Task 20's fix-round gates, after from this task's gates and from the stage parity alone run quiet:

| | cases | clause 12 whole | `liq_settle` compiled | `guard_closed_by_an_out_particle`, ten runs | `edge_fill_at_the_words_end`, ten runs | the slowest run |
| --- | --- | --- | --- | --- | --- | --- |
| Vulkan before (`gate_windowed_vulkan_fix1_task20.log`, load 3.66) | 1020 | 43 099 ms | 21.9 ms | 198.7 ms | 2909.8 ms | edge_fill, liq_settle, 737.7 ms |
| Vulkan after, quiet (`stages_vulkan_CLEAN_task20b.log`, load 2.37) | 1030 | 43 248 ms | 19.1 ms | 184.1 ms | 2559.2 ms | edge_fill, liq_settle, 645.2 ms |
| Vulkan after, the gate (`gate_windowed_vulkan_task20b.log`, load 3.28 rising to 29) | 1030 | 53 042 ms | 23.5 ms | 184.5 ms | 2560.8 ms | edge_fill, liq_settle, 645.7 ms |
| Metal before (`gate_windowed_metal_fix1_task20.log`, load 3.78) | 1020 | 41 552 ms | 21.5 ms | 187.3 ms | 3020.8 ms | edge_fill, liq_settle over stale slots, 771.3 ms |
| Metal after, the gate (`gate_windowed_metal_task20b.log`, load 8.88 rising to 32) | 1030 | 61 647 ms | 45.3 ms | 180.3 ms | 3249.2 ms | edge_fill, liq_settle over stale slots, 810.1 ms |

Clause 12's slowest state moves little: `edge_fill_at_the_words_end` (the arithmetic's edge) pays its cost elsewhere than in repeated `slopes` and `next_class` walks; which walks those are was not counted here. The Metal gate ran under a load of 9 to 32 and its figures are not a measure of the change. Task 20's own stage parity alone (`clause12_alone_vulkan_task20.log`) read 632.8 ms for the same slowest run, so on Vulkan the edge state is where it was.

`profile_poured.gd` on Vulkan, poured at the hash point of tick 57 (the device's state equal to the twin's after every phase and after the substep, as before):

| phase alone, one submission | before (`profile_poured_vulkan_task20.log`, load 2.45) | after (load 9.4) |
| --- | --- | --- |
| `liq_settle_0` | 46.8 ms | 21.9 ms |
| `liq_settle_1` | 36.8 ms | 10.2 ms |
| `liq_settle_2` | 29.0 ms | 6.5 ms |
| `liq_settle_3` | 0.9 ms | 0.8 ms |
| the rest of the substep, 18 stages | 3.8 ms | 6.6 ms |

(The twin's phases on the CPU read 31.1, 32.3, 28.5 and 6.7 ms after against 27.3, 28.2, 24.3 and 5.3 before: the twin is unchanged, so this is the load.)

`submissions.gd`, the longest call of twelve substeps (one submission) and the mean over a scene's ticks; every hash at the last hash point equal to the committed one (`TestLiquidScenariosGpu`) on both drivers:

| scene | Vulkan before: longest / mean, ms | Vulkan after | Metal before | Metal after |
| --- | --- | --- | --- | --- |
| **poured** (160 ticks) | **1085.6** (tick 58) / 243.5; again 1091.4 / 243.7 | **367.8** (tick 58) / 101.0 | **1088.2** (58) / 244.0 | **375.8** (64) / 107.0 |
| poured: calls at or over 100 ms / 500 ms | 89 / 22 | 80 / 0 | 89 / 22 | 83 / 0 |
| poured: the longest whole tick | 1135.9; 1142.0 | 439.6 | | 435.4 |
| fill | 88.8 / 46.3 | 55.4 / 39.4 | 88.3 / 46.6 | 57.0 / 39.5 |
| fill_10 | 53.4 / 27.9 | 46.7 / 28.2 | 53.0 / 27.7 | 53.9 / 26.1 |
| laid (70 ticks after; 60 before) | 44.8 / 37.8 | 44.4 / 31.3 | 44.6 / 37.5 | 39.5 / 29.1 |
| laid_scaled | 45.9 / 30.0 | 45.3 / 28.2 | 45.3 / 29.7 | 41.4 / 26.2 |
| level | 28.1 / 4.3 | 18.9 / 4.5 | 27.9 / 4.4 | 32.2 / 4.7 |
| calm | 26.9 / 3.8 | 18.1 / 3.2 | 29.2 / 4.1 | 19.0 / 3.4 |
| calm_fixed | 26.3 / 5.5 | 16.5 / 4.5 | 26.5 / 5.6 | 17.1 / 4.5 |
| bubble | 47.3 / 12.0 | 45.4 / 11.9 | 46.7 / 12.0 | 49.8 / 13.1 |
| wash | 106.9 / 55.6 (2 calls at or over 100 ms) | 74.9 / 51.4 (0) | 106.9 / 54.8 (1) | 78.7 / 55.8 (0) |
| drop | 42.0 / 6.7 | 43.0 / 6.8 | 41.8 / 6.7 | 47.2 / 7.2 |
| ledge | 43.9 / 16.7 | 45.2 / 17.5 | 44.5 / 16.7 | 49.9 / 18.8 |

Before: `submissions_vulkan_task20.log` (loads 0.8 to 1.9) and `submissions_metal_task20.log` (0.6 to 0.7). That Vulkan log holds two runs: the first gives each scene's longest call and mean in the column above (poured 1085.6 / 243.5, wash 106.9 / 55.6) and printed no counts; the second (poured 1091.4 / 243.7, wash 107.2 / 55.2) gives the counts in that column (poured 89 / 22, wash 2 calls at or over 100 ms). Task 20's laid ran 60 ticks; its hash then was the 60-tick one. The Vulkan run after was taken under a load of about 10, the Metal run under about 5 to 7; every scene's longest call but poured's is under 100 ms (wash's two calls over it are gone), and poured's longest is under 500 ms on both drivers, far from Metal's two-second give-up.

`crowd_scale.gd` on Vulkan (the readback fixture's crowded cell of N particles, its id 9 dropped; the device's words equal to the twin's in every phase run):

| N | phase | before (`crowd_scale_vulkan_task20.log`): twin / device | after: twin / device |
| --- | --- | --- | --- |
| 64 | 0 / 2 | 1 / 10.1; 1 / 4.0 | 1 / 10.3; 1 / 4.6 |
| 128 | 0 / 2 | 2 / 13.2; 2 / 6.3 | 2 / 13.2; 2 / 8.2 |
| 256 | 0 / 2 | 3 / 17.3; 4 / 8.8 | 4 / 17.8; 4 / 8.7 |
| 512 | 0 / 2 | 7 / 25.0; 8 / 18.5 | 7 / 25.0; 8 / 18.3 |
| 1200 (over a cell, loud) | 0 | 511 / **399 814.6** | 538 / **44 084.4** |
| 1200 | 2 | `RUN STOPPED` at 600 s (Task 20's limit) | 1777 / **47 565.3** |

Under a cell's fill the crowd's times are where they were. Over a cell, at 1200, phase 0 takes a ninth of the time it took and phase 2 ends; the run ended in 95 s, under its 900 s limit.

## What was not done

- No subagent, no review of my own: the review is the controller's.
- The out-of-scope walks of the perf plan (`read_key`, `first_of_key`, `is_paced`, `gain_of`, the enumeration walks, `exchange_with`, `change_receiver`, any gather of members into arrays) are untouched.
- No mutation leaving `under_count` unreset (the brief's "not asked").
- Nothing pushed; `project.godot` neither staged nor changed.

The scratch runners used, in `/private/tmp/claude-501/s/920716249564/scratchpad/t20b/`: `memo_twin.gd` (new: the twin, the tally and the pack on the two new states), `pack_only.gd` (new: `TestLiquidSettlePack.run_tests()` alone), `mut.py` (new: the six mutations, applied and reverted by exact text), `run_pmuts.sh`, `run_smuts.sh`, `run_gates_headless.sh`, `run_gate_windowed.sh`, `run_timings.sh`, `wait_quiet.sh` (new: the run chains and a bounded wait for a quiet machine), and Task 20's `one_test.gd`, `profile_poured.gd`, `submissions.gd` and `crowd_scale.gd`, copied unchanged.

## The times again on a quiet machine (the controller's, 20:40 to 20:43 the same evening)

The after runs above were taken at loads of 2 to 10. The controller took the profile and the submissions again with the same runners at a 1-minute load of 1.6 to 1.8, under the probe lock, through the wrapper; crash reports 2 before and 2 after. `quiet_runs_task20b.log` holds each run's start, end, load, driver line and last line.

The first chain passed the driver flag through an unquoted shell variable, which zsh does not split: Godot got `--rendering-driver vulkan` as one word, ignored it and ran on Metal. Every log's driver line was read before a figure was taken from it (ruling R320), and the two logs first named for Vulkan were renamed for Metal: `profile_poured_metal_quiet_task20b.log`, `submissions_metal_quiet_run1_task20b.log`. The Vulkan runs were then made with the flag written out.

| run | log | driver line | last line |
| --- | --- | --- | --- |
| `profile_poured.gd`, Metal | `profile_poured_metal_quiet_task20b.log` | `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)` | `godot_safe: no script error (Godot's exit status 0).` |
| `submissions.gd`, Metal, run 1 | `submissions_metal_quiet_run1_task20b.log` | the same | the same |
| `submissions.gd`, Metal, run 2 | `submissions_metal_quiet_run2_task20b.log` | the same | the same |
| `profile_poured.gd`, Vulkan | `profile_poured_vulkan_quiet_task20b.log` | `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max` | the same |
| `submissions.gd`, Vulkan | `submissions_vulkan_quiet_task20b.log` | the same | the same |

poured at the hash point of tick 57, the device equal to the twin after every phase:

| | Vulkan | Metal | before (Task 20, Vulkan) |
| --- | --- | --- | --- |
| `liq_settle_0` to `liq_settle_3` | 19.6, 10.2, 6.5, 0.8 ms (37.1) | 20.3, 10.2, 6.5, 0.8 ms (37.8) | 46.8, 36.8, 29.0, 0.9 ms (113.5) |
| the rest of the substep, 18 stage calls | 6.5 ms | 6.3 ms | 3.8 ms |
| the twin's four phases on the CPU | 25.5, 26.2, 23.0, 5.2 ms (79.9) | 25.7, 26.2, 23.0, 5.2 ms (80.1) | 27.3, 28.2, 24.3, 5.3 ms (85.1) |

The longest call of twelve substeps and the mean, every hash at the last hash point equal to the committed one:

| scene | Vulkan: longest / mean, ms | Metal run 1 | Metal run 2 |
| --- | --- | --- | --- |
| **poured** | **352.2** (tick 58) / 96.0 | **355.4** (58) / 96.9 | **355.5** (58) / 97.0 |
| poured: calls at or over 100 ms / 500 ms | 81 / 0 | 83 / 0 | 83 / 0 |
| poured: the longest whole tick | 401.8 | 405.7 | 406.3 |
| fill | 57.2 / 39.2 | 56.6 / 38.9 | 56.4 / 38.7 |
| fill_10 | 45.2 / 25.8 | 45.5 / 25.8 | 44.9 / 25.8 |
| laid | 42.4 / 29.2 | 40.2 / 29.0 | 39.2 / 29.0 |
| laid_scaled | 41.0 / 26.5 | 39.8 / 26.1 | 42.9 / 26.2 |
| level | 28.0 / 4.4 | 27.7 / 4.5 | 27.6 / 4.4 |
| calm | 28.8 / 4.1 | 28.3 / 4.1 | 28.3 / 4.1 |
| calm_fixed | 26.4 / 5.6 | 25.7 / 5.7 | 25.8 / 5.7 |
| bubble | 42.0 / 11.3 | 41.2 / 11.2 | 41.3 / 11.2 |
| wash | 70.3 / 46.5 | 78.3 / 46.2 | 77.8 / 45.9 |
| drop | 38.3 / 6.3 | 37.8 / 6.2 | 37.8 / 6.2 |
| ledge | 40.7 / 15.7 | 38.1 / 15.5 | 38.2 / 15.5 |

On the quiet machine the figures of the loaded runs stand to within a few percent: poured's longest call is a third of what it was and its mean two fifths, no call reaches 500 ms, and 81 to 83 of its 159 calls are still at or over the tick's 100 ms. The controller's estimate before the task (about 0.3 s at the longest, a mean of 60 to 70 ms; arithmetic from the step counts) came near at the longest (0.35 s) and missed the mean by half.

## The review (one reviewer, 2026-12-23)

Approved: no Critical, no Important, four Minors. The reviewer read the memo's invariant at every call site in both texts (`slopes` from `transfer_change`, `optimum` and `xshare_g` alone; `next_class` from `exchanges_from` alone; `apply_best`, its callees and `finish_pair` call neither), the transcription statement for statement, the two tests' assertions against each mutation, every log named above with its driver line, and every figure of the texts against its log. Three of the Minors were slips in the records and are mended in the commit that adds this section: `REPORT.md`'s "as before" on wash, the run that gives the Vulkan counts before (the sentence added above), and the `slopes` row of `STAGES_REREAD.md`, which named `apply_best`'s callees alone where `finish_pair` stores particles too. The fourth, one blank line between two functions of `tests/unit/test_liquid_settle_pack.gd`, waits for the final review. The review's text is `tests/perf/liquids/settling/diagnosis/device/task-20b/review-20b-report.md`.

The import and the unit suite ran once more on the records' tree (20:46 to 20:50, the 1-minute load 1.45; `gate_import_records_task20b.log`, `gate_unit_records_task20b.log`): exit 0; 1051 run, 1051 passed, `godot_safe: no script error (Godot's exit status 0).`; crash reports 2.
