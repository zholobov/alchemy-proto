# Review of Task 20b (4ce266d..dedcccc): the settle stage's device form keeps a pass's class sums

Reviewer's report, 2026-12-23. Read-only review. No Godot run was made: no doubt came up that the existing logs do not answer.

### Spec Compliance
- ✅ Spec compliant. Every file on the brief's list is changed as asked:
  - the pack: constants, members sized in `_init`, `slopes_walk` and `next_class_walk`, the memo functions, `begin_pass`'s two resets, the header;
  - the include: the two constants;
  - the shader: globals, functions, resets, the include-hash line, the three header sections;
  - the two new tests, the two new cases, `STAGE_FUNCTIONS` 70 to 72;
  - `STAGES_REREAD.md` (five rows, the caption, a dated bullet), the `REPORT.md` subsection, `task20b.md` and its logs.

  Not touched, as required: the twin, any `.tres`, `project.godot`, `src/liquids/*.gd`, any other stage (`git diff 4ce266d dedcccc --stat` lists only the three `.gd` files under tests, the shader and include, the fixture and the records). The one file outside the list (`routines_only.glsl`) is a forced consequence of the brief's change to the include (risk 8).
- ⚠️ Cannot verify from the diff: that the invariant was read *before* a line was written, and the Step A order of work. The logs agree with the stated order: Step A green with 1049 (`unit_stepA_task20b.log`), then the failing-first run (`unit_red_task20b.log`).

### Named risks

1. **The memo's invariant: holds in both texts.**
   - `slopes` is called only from `transfer_change`, `optimum` and `xshare_g` (pack 676, 1052, 1118-1119; shader 600, 1136, 1211, 1216). `transfer_change` is called from `pair_change`, `moves_from` and `shares` (pack 688-689, 743, 1106). `pair_change` is called from `swaps`, `try_exchange`, `try_change` and `exchange_shares` (783, 887, 910, 1181). `next_class` is called only from `exchanges_from` (pack 834/838; shader 1006/1011). All of these are builders.
   - `apply_best` and its callees call neither function: pack 1374-1395, shader 1429-1450, covering `pay`, `take_share`, `take_exchange_share`, `pass_amount`, `pass_word`, `swap_places`, `exchange_words`, `seat`, `cross_over`, `cross_group` and `mark_paced`. Neither does `finish_pair` (pack 1272-1284; shader 1325-1336, walk accessors and `set_particle` only).
   - The pass loop (pack `settle_pair` 343-363; shader 1453-1471) runs `begin_pass` first in every turn. After it reaches the cap behind an `apply_best`, only `finish_pair` runs. So no asking stands behind a particle store without a `begin_pass` between.
   - Stores between `begin_pass` and `apply_best`: `work` / `settle_work` in `due` (pack 1257-1258; shader 744-745). Every particle store goes through `set_particle`, and only from the apply functions and `finish_pair`. The only direct `particles[...] =` is the grid include's `set_particle` (`liquid_grid.glslinc:325`).
   - The walks read `amount_of`, `class_of` (`substance_density`), `side_of` (`cell_of_particle`), the lists, and `hh_a` (set only in `begin_pair`: pack 477, shader 372). They do not read the scratch.
   - Shader globals are private to each invocation, so no cross-invocation hazard.
2. **The transcription: statement for statement.**
   - `slopes` (shader 559-578 against pack 643-657) and `next_class` (shader 848-861 against pack 807-818) have the same scan, the same keep-while-room test and the same raise-after-stores order.
   - The `slopes_walk` and `next_class_walk` bodies are the old ones under new names. The diff shows only the signature and comment lines changed.
   - `begin_pass`'s resets are in the same place in both (pack 545-546, shader 449-450).
   - The four `uint`/`int` arrays stand for `slope_words` in the order `slopes` returns.
   - No memo word is read before it is written. The arrays are read only at `n < count`. The count starts at 0 per invocation and is reset at every `begin_pass`. It is raised in the statement after the stores of its entry. `next_class(0)` is never asked (the chain stops at 0, pack 835).
   - The include's constants equal the pack's (8 and 9). The `include-hash` line equals `md5 src/shaders/liquids/liquid_settle.glslinc` = `c0743724c89bd3b1ce466cf2e39f07eb`.
3. **The tests: assert what the brief asks, on real behaviour.**
   - `settle_pack_memo_equals_the_walk` (`tests/unit/test_liquid_settle_pack.gd:318-390`) checks, per class:
     - kept against walk (351);
     - asked-again words and count (355);
     - the kept classes equal to the first eight;
     - the counts against `[1..8,8,8]` and `[1..9,9,9]` and the chain of eleven (381);
     - the asked-again answer (373).
   - `settle_pack_memo_is_a_passs` (393-429) asserts `before == [1, 1]`, `kept == v1`, `walked != v1`, `counts == [0, 0]` and `formed == walked_again != v1` (424). The failure messages show that v1 and the after-crossing walk really differ: `[152, …]` against `[126, …]` (`unit_mut_P1_task20b.log`, `unit_red_task20b.log`).
   - The new states (`liquid_settle_states.gd:1487-1511`) hold ten distinct classes (classes 212 992 … 13 107, checked by hand from the ppm values). Both cells are full (2^18 + 8 × 98 304 = 2^20; eight eighths = 2^20). The guard is open: 53 249 × 2.25·2^20 < 2^40.
   - The full-memo path decides a result, as the runs show:
     - P2 and P3 turn the states test red on exactly the two new cases (4 wrong);
     - S2 and S3 turn the device red on exactly their 8 comparisons.
   - Each mutation is caught by an assertion you can point at:
     - P1 by line 424 (`counts == [0, 0]`, got `[1, 0]`) and by the states' parity (104 wrong);
     - P2 by line 351;
     - P3 by line 369 (`next_class(18022) 0, the walk 13107`).
4. **The evidence.** Every log's last lines and the driver lines were read:
   - `unit_red`: Total 1051 / 1049 / 2 failed, the two new tests on the counts. Wrapper: "no script error (exit 1)".
   - `unit_mut_P1`: 1051 / 1047 / 4. `unit_mut_P2` and `unit_mut_P3`: 1051 / 1049 / 2. Each "no script error".
   - `stages_vulkan_S1`: 228 differences. `stages_vulkan_S2` and `stages_vulkan_S3`: 8 each. `stages_vulkan_CLEAN`: PASS, 0 differences. Each with the Vulkan 1.2.357 driver line, "no script error".
   - `gate_unit` and `gate_unit_final`: 1051 / 1051 (exit 0).
   - `gate_integration`: 11 run, 1 passed, 0 failed, 10 skipped (exit 0).
   - Windowed gates: Vulkan 11/11 (`Vulkan 1.2.357 … M5 Max`) and Metal 11/11 (`Metal 4.0 … (Apple9)`), both exit 0.
   - Errors and warnings in the gate logs match Task 20's fix-round gates exactly: ERROR 47 / 319 / 319, the one Metal `WARNING: Never signaled fence.`, no `timeout waiting for fence`. The unit gates hold no warning line.
   - Crash reports: 2 at review time.
   - No trace of a mutation is in the diff: both resets are present and the memo-full branch walks in both texts.
5. **No pin moved.**
   - The diff changes only `STAGE_FUNCTIONS`, its `== 72` and its comment among the test assertions.
   - `test_liquid_scenarios_gpu.gd` is not in the diff. All twelve hashes in `submissions_*_task20b.log` are found in it.
   - The other moved counts (193 states, 2509, 1752, clause 12's 1030 on 23 solvers) are computed by the tests, and the green gates confirm them.
6. **The figures.** Every time and count in `REPORT.md`, `task20b.md` and the shader header was checked against its log:
   - profile phases: 21.9 / 10.2 / 6.5 / 0.8 ms after, against 46.8 / 36.8 / 29.0 / 0.9 ms before;
   - poured: 367.8 / 101.0 / 80 / 0 (Vulkan) and 375.8 @64 / 107.0 / 83 / 0 (Metal), against 1085.6 / 243.5 and 1088.2 / 244.0 before;
   - wash and fill;
   - clause 12: 645.2, 645.7, 810.1, 737.7, 771.3 and 632.8 ms;
   - crowd: 44 084.4 / 47 565.3 ms against 399 814.6 ms.

   The header's "70 to 80 percent" holds: in the cost probe's item 1, `slopes` + `next_class` is 73.9 % (p0), 73.0 % (p1) and 79.0 % (p2). "Nearly all … the same class or key" holds too: item 3 gives 81 470 / 83 072 and 29 340 / 30 993 in p0. Two text slips are listed below (Minor 1 and 2).
7. **`STAGES_REREAD.md`.** The five rows say what the code does. Their line numbers equal the tree's: `begin_pass` L440, `slopes_walk` L512, `slopes` L559, `next_class_walk` L832, `next_class` L848. The caption marks the mixed numbering. The counts are 237 to 239 and 179 to 181. One wording slip is listed below (Minor 3).
8. **`routines_only.glsl`.** It is a one-line change, the include-hash md5 only (diff lines 1192-1193). It is the remedy the guard itself prescribes: `unit_stepA_stale_fixture_task20b.log` quotes the line to write. The fixture names the include the brief required to change, so it is the right remedy and the only one.

### Strengths
- The memo is the smallest form that keeps every result. There is no bound on results: with the memo full, the functions walk and keep nothing. The two texts are line-for-line twins, and the walk bodies are moved untouched.
- The new states were laid so that the full-memo path, not the memo, decides the first pass's candidate. This makes S3 red on the device, which the brief allowed to stay unproven.
- The mutation set is complete and each one was seen red through the wrapper with valid runs. P1 also reddens the states' twin parity (104 wrong), which shows that the reset is load-bearing on real states.
- The records are thorough and honest about load: the after-runs are labelled loaded, and the Metal clause 12 figure is called "not a measure".

### Issues
#### Critical (Must Fix)
None.

#### Important (Should Fix)
None.

#### Minor (Nice to Have)
1. `tests/perf/liquids/REPORT.md:3648`: "Every other scene's longest call is under 100 ms on both drivers, as before."
   - What is wrong: "as before" is contradicted by the table four lines above, and by `submissions_vulkan_task20.log` and `submissions_metal_task20.log`. Wash's longest call before was 106.9 ms on both drivers.
   - Why it matters: the record states a figure its own logs contradict.
   - Fix: say "is under 100 ms on both drivers (wash's was 106.9 ms before)", as `task20b.md:1154` already does.
2. `tests/perf/liquids/REPORT.md` (the poured and wash rows of the new table) and `task20b.md:1139` and `:1150`.
   - What is wrong: the Vulkan "before" cells mix Task 20's two Vulkan submission runs. The longest and mean (1085.6 / 243.5, wash 106.9 / 55.6) come from the first run, whose lines carry no 100 / 500 ms counts. The counts (89 / 22, and wash's "2 calls") come from the second run (1091.4 / 243.7, wash 107.2 / 55.2). `task20b.md` names the second run for poured but not for wash's count, and `REPORT.md` names neither.
   - Why it matters: a reader cannot tell which run a cell comes from.
   - Fix: footnote which run gives the counts.
3. `tests/perf/exact_arith/STAGES_REREAD.md:341` (the `slopes` row, "stores between").
   - What is wrong: it says "`particles` is stored by `apply_best`'s callees alone". `finish_pair` also stores `particles`, as the table's own caption says. The verdict is unaffected, because `finish_pair` asks neither memo.
   - Fix: "by `apply_best`'s callees and `finish_pair` alone, neither of which asks the memo".
4. `tests/unit/test_liquid_settle_pack.gd:430`: one blank line separates `_test_memo_is_a_passs` from `_test_equals_twin_on_states`, where the file uses two. Style only.

### Assessment
**Task quality:** Approved

**Reasoning:** The memo's invariant holds on every call path in both texts, the transcription is exact, and each mutation is caught by a named assertion in a valid red run. The gates are green on both drivers with every pin standing. The findings are four text and style slips in the records, none of which touches a result.
