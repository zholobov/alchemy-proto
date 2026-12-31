### Strengths

- **Every result identical holds for the whole branch.** `git diff 95a7d50..a22563e -- src` is 48 added lines in two files (`src/cells/gas_field.gd` 41, `src/cells/liquid_bridge.gd` 7), each matching `# In place: <Class>.<function>`, and no removed line. The branch changes six `.gd` files in all (those two, the runner, its test, the guards, the probe), no `.tres`, no golden, and `project.godot` is in no commit.
- **The markers stand where the copies are.** I read all 48 beside the law functions they name (list under Checks) and found none at a wrong place. The nesting order (`thermal_mass` above `thermal_mass_of`, `kind_of` above `_kind_from`, `room` above `is_room_taking`) follows the rule the guard's comment states.
- **The mutation records are honest.** Each log carries the spec, the checksum before, mutated and after, and the wrapper's last line. The runs the wrapper called INVALID (`mutation-14c`, `-16`, `-16c`) are reported as such and not used. The condition's holders are shown with a control run each (`mutation-15` against `-15c`: `rest_gas_painted_into_a_resting_cell` fails only while the condition is left).
- **The runner's rule is small, loud and proven on the tree.** `tests/unit/run_unit_tests.gd:103-129`; `break-7-suite-leaves-a-test-out.log` shows both the disk-reading test and the runner's own line (`[FAIL] test_unit_runner.gd — _test_unit_runner_left_out is defined and not listed`), which also shows `source_code` is read on a loaded suite. All 79 suites write `run_tests` first, static, one call a line, so the rule fits the tree as it stands.
- **The probe compares like with like.** `tests/perf/passes/paint_probe.gd:108` lays every take by one function. The world is copied before the tick, which is the state the paint's displacement runs on (`CellTick._apply_due` displaces before the sand enters, `src/cells/cell_tick.gd:378-387`). The listed blob is checked against the tick's input log, the references read `fall_walks` 0 in every log, and `WORLD_ARRAYS` is every array `CellWorld.copy_from` copies.
- **The record reproduces.** `summarize.py.txt` run on the three committed logs prints `summary.txt` from its line 7 on, byte for byte; every figure of (8.2) and (8.3) I recomputed agrees.
- **Commits are clean:** each stages only its task's files; no `@warning_ignore` in any added line of code.

### Issues

#### Critical (Must Fix)

None.

#### Important (Should Fix)

**I1. Three texts say the build's entry condition is held by tests in general; the task's own log shows a law change that no test catches.**
- Where: `tests/unit/test_static_guards.gd:2124-2126` and `:2154-2165`; `docs/superpowers/specs/2026-12-28-pass-speed-design.md:300` (last sentence); `tests/COVERAGE.md:1219` (last clause).
- What: the design now says "the copy's holder fails until both are changed", and the guard's comment says the rest suite's differentials "hold the condition there". `logs/task-2/mutation-14-condition-take.log` changes `_take`'s sky test (a cell left of a sky cell leaves by the sky) in the product and in `ReferenceLiquidBridge`, leaves the condition, and reads `Total: 42  Passed: 42  Failed: 0`. The three holders were found by choosing changes until a test failed (the task report's concern 3 says so); the text the branch leaves dropped the old, true sentence "depends on the change".
- Why it matters: a developer who changes `_take`'s test, forgets the condition and sees green is told by the design that green means both were changed.
- The plan shares the fault: Task 2 Step 3 did not say which change of the law counts.
- Fix (text alone):
  1. `test_static_guards.gd:2125-2126`: "(the copy's holder fails until both are changed)" becomes "(the copy's holder fails until both are changed; for the condition of the build's direct entries, only for the changes named below)".
  2. `:2159`: "hold the condition there:" becomes "hold the condition for the three changes tried:".
  3. Behind "so the differential against it holds none of them." (`:2165`) add: "A change that acts in a cell no scene of the rest suite lays fails no test while the condition is left (_take's test widened to the cell left of a sky cell: 42 of 42 passed, the hygiene plan's logs/task-2/mutation-14-condition-take.log), so there the marker alone tells of the copy."
  4. Design `:300`, last sentence: "(a form's differential, or for a place outside the forms the test the guard's comment names)." becomes "(a form's differential, or for a place outside the forms the test or tests the guard's comment names). For the condition at the head of the build's two direct entries that was shown for three chosen changes alone: a change that acts in a cell no scene lays fails no test while the condition is left (the guard's comment names the run), and there the marker alone tells of the copy."
  5. `tests/COVERAGE.md:1219`: behind "each passing when the condition follows the change" add "; these are three chosen changes, and a fourth (`_take`'s test widened to the cell left of a sky cell) failed no test with the condition left, `logs/task-2/mutation-14-condition-take.log`".

**I2. `LiquidBridge._drop_liquid`'s walk that computes `massive` writes `CellWorld.liquid_fine_mass` in place with no marker, while three texts now say a marked place names every law function written in there.**
- Where: `src/cells/liquid_bridge.gd:1812-1818`. The twin walk in `_drop_and_list` carries the line at `:1679`.
- What: the walk is `liquid_fine_mass`'s sum over the liquid-owned portions, reduced to "is it above 0". The claim it breaks stands at the design `:300`, `test_static_guards.gd:2129-2130` and `tests/COVERAGE.md:1230`.
- Why it matters: a search for `# In place: CellWorld.liquid_fine_mass` after a change to that function does not find this walk. Ruling H-R5's own reason asks for the line; the ledger's Task 2 (m1) says the same.
- The mutation evidence is already made (this review, a clean run): `liquid_fine_mass` returning `maxi(0, m - 1)`, `_drop_liquid` left, gives `[FAIL] rest_direct_paths_write_the_worlds_own_words` with "case 0 dropped by _drop_liquid: ... 0 against ... 1" for cases 0 to 5, `Total: 42  Passed: 19  Failed: 23`, "godot_safe: no script error". Log: `/private/tmp/claude-501/s/920716249564/scratchpad/final-review/logs/mutation-liquid_fine_mass-less-one.log`.
- Fix:
  1. `tests/unit/test_static_guards.gd`: insert `"liquid_bridge.gd: # In place: CellWorld.liquid_fine_mass",` between lines 495 and 496 (the two consecutive `CellWorld.compact` entries). Run `--suite=test_static_guards` and keep the failing log.
  2. `src/cells/liquid_bridge.gd`: insert one line, one tab deep, `# In place: CellWorld.liquid_fine_mass`, directly above line 1812 (`while alone and s < held:`). Nothing else in `src`.
  3. Counts:
     - `test_static_guards.gd:2197` "150 marker lines against the 151 pinned" becomes "151 ... 152".
     - `:2200-2201` "(152 against 151)" becomes "(153 against 152)" and "(151 lines," becomes "(152 lines,". "the first difference at 94" stays: the new entry stands behind `heat_pass.gd`'s.
     - Design `:300` "the 151 marker lines" becomes "152".
     - `tests/COVERAGE.md:1230` "151 lines" becomes "152 lines" and "the 47 of four places" becomes "the 48".
  4. Names: `test_static_guards.gd:2144-2145` "(compact, liquid_energy_share and energy_share)" becomes "(liquid_fine_mass's walk, compact, liquid_energy_share and energy_share)"; `tests/COVERAGE.md:1219` "(`CellWorld.compact`, `liquid_energy_share`, `energy_share`)" gains `liquid_fine_mass`, with the log named `logs/final-review/mutation-liquid_fine_mass-less-one.log`.
  5. Gates for the fix:
     - `--suite=test_static_guards` green.
     - The guard's break rerun in a scratch copy (the `conductivity_of` marker removed: "151 against the 152 pinned, the first difference at 94").
     - The whole unit suite at 1153.
     - `git diff 95a7d50..HEAD -- src` is 49 added marker lines and nothing else.
     - The bridge and idle probes' hash lines `cmp`-equal to `h_base.txt`.

**I3 (the controller's, not the fix agent's). Two sentences cite a folder that does not exist at the head.**
- Where: `tests/COVERAGE.md:1179` and `tests/perf/passes/REPORT.md:387` name `docs/superpowers/sdd-records/2026-12-30-pass-speed-hygiene/`.
- Fix: the archive commit (ledger, briefs, reports, reviews, logs packed under their workspace paths, as the two earlier plans' were) is made before the branch is offered. It holds this review, the fix wave's logs and the two logs of this review named under Checks, as `logs/final-review/`.

#### Minor (Nice to Have)

- **M1. The displacement's equality line had never been shown to fail, and it is the only thing that holds the displacement's figures.** `tests/perf/passes/paint_probe.gd:363-377`. I ran the break: one statement of `GasDisplacement.run` changed in a scratch copy of the head (`var share := out / (targets.size() + 1)`), `--only=pour`. The probe printed `WORLDS DIFFER in 2400 of 2400 pairs (first: blob 0: amount): no ratio is printed`. The scene's line still read "the two state hashes are equal" (forms and references both 6017779367149201287), because the paint runs the product's displacement in the reference tick too. So the line can fail, and the scene's hash line says nothing of the displacement. Fix: record it (text C3 below).
- **M2. The head of `tests/perf/passes/REPORT.md` (line 7) names section (7) and not (8).** Fix: text C1.
- **M3. Section (8.4) does not say the takes' order is fixed.** Forms run before references in every run, and the product's turn before the reference's; round 2's gates rotated their order. Fix: text C4.
- **M4. `unlisted_tests` counts a mention, not a listing** (`run_unit_tests.gd:123-127`). A `_test_x(` inside a string of the body, or a call whose result is not returned, passes. A suite that hands Callables, builds its list in a helper or inherits `run_tests` fails loudly. May wait; when next touched, the doc comment of `_test_unit_runner_every_suite_lists_its_tests` should say that `run_tests` calls each test by name in its own body.
- **M5. `paint_probe.gd:97`: `--only=<a name that is no scene>` runs nothing and quits 0 without a word.** May wait.
- **M6. `tests/COVERAGE.md` has no row for the paint probe.** The plan asked for a change only "if one stands". May wait; a `probe (passes)` row pointing at section (8) would make it findable.
- **M7. When a scene's hashes differ the displacement's ratio is still printed** (`logs/task-4/step3-mutation.log`: "RATIO product over reference ... 0.6187" under `HASHES DIFFER`). It rests on its own equality line, so it is not wrong; the header says so. May wait.

**Texts for the one fix dispatch, beside I1 and I2:**
- **C1.** `REPORT.md:7`, add: "Section (8) is the paint probe's record (the hygiene plan's Task 4: the powder form F9 and the paint's displacement, each against its reference), with its scripts and logs under `gates/paint-probe/`."
- **C2.** `REPORT.md:379`: "or from those logs where it names one" becomes "or, where a statement names a run log, from that log".
- **C3.** `REPORT.md:387`:
  - Behind "(1 020 pairs a run in `stroke`, 2 400 in `pour`)" add "(`run-1.log` to `run-3.log`, the line "equal word for word in every one of the ... pairs")".
  - At the bullet's end add: "That the displacement's line can fail was shown in a scratch copy of the head `a22563e` with one statement of `GasDisplacement.run` changed (the share formed over one target more): in `pour` the probe printed `WORLDS DIFFER in 2400 of 2400 pairs` and no displacement ratio, while the scene's state hashes stayed equal to one another, the paint running the product's displacement under the forms and under the references alike, so the scene's line says nothing of the displacement (`logs/final-review/displacement-mutation.log`)."
- **C4.** `REPORT.md`, a fourth bullet of (8.4): "The takes' order is the same in every run (forms, references, forms, references; in the displacement the product's turn before the reference's): an effect of the order is not ruled out."
- **D.** `tests/COVERAGE.md`, the bare log names get their folder:
  - `:1208` `logs/task-1/break-1-empty-array-case-out.log` and `logs/task-1/break-2-unlisted-tests-empty.log`.
  - `:1209` `logs/task-1/break-2-unlisted-tests-empty.log` to `logs/task-1/break-5-no-test-before-head.log`.
  - `:1210` `logs/task-1/break-7-suite-leaves-a-test-out.log`.
  - `:1219` `logs/task-2/mutation-11-drop-liquid-compact.log` to `logs/task-2/mutation-13-drop-liquid-energy_share.log` and `logs/task-2/mutation-32-drop-and-list-compact.log`.
- **E.** `test_static_guards.gd:2183-2184`: "(the test that holds the copy is its holder)" becomes "(only a test that holds that copy to its law function would see it: a form's differential, or a holder named above)".

### Triage of the deferred minors

Task 1
- (m1) `Break:` sentence omits the empty list: drop (the neighbouring test's `Break:` sentence and the COVERAGE row name it; `break-2` shows both tests fail).
- (m2) no fixture: `run_tests` last, indented definition: may wait (the next change to `unlisted_tests`; all 79 suites write `run_tests` first).
- (m3) `#` in a string cuts the line: drop (the failure is loud and the doc comment states the rule).
- (m4) debugger prompt in the red log: drop (the wrapper called the run INVALID; the two crash reports on this machine are dated Dec 25 and Dec 28).

Task 2
- (m1) `_drop_liquid`'s `massive` walk unmarked: fix before merge (I2).
- (m2) `var solid` above its markers: drop (one line above the marked statement in the same walk; moving it is a `src` edit for no reader's gain).
- (m5) the report's checksum name and line offsets: drop (a workspace record; the runs stand).

Task 3
- (m1) first `#` inside a string literal: may wait (it needs a marker behind code on a line whose code holds "#"; when the rule is next touched, scan as `code_of` does).
- (m2) two blanks, or no colon: may wait (the same occasion).

Task 4
- warm-up line does not say which take: drop (the four hashes are on the line above).
- `_us` median is the upper middle: may wait (the next edit of the probe; no figure of record uses it).
- census taken after the whole tick: drop (without a solver nothing moves powder behind the powder pass, and the chunk count is `begin_tick`'s).
- displacement equality never shown to fail: fix before merge (shown in this review; record it, C3).
- `.uid` in the commit: drop (justified; the other probes' are tracked).
- head of section (8) on its sources: fix before merge (C2).

Task 5
- COVERAGE's bare log names: fix before merge (D).
- `REPORT.md:379` and `:387` name no log: fix before merge (C2, C3).
- guard comment `:2183` says nothing: fix before merge (E).
- design `:300` "the test", two named: fix before merge (I1, step 4).
- `COVERAGE.md:1106` silent on `_drop_liquid`: drop (row 15 F1 says it; one home is enough).
- the report's line numbers: drop (a workspace record).

### The rulings

- H-R1: stands.
- H-R2: stands.
- H-R3: stands (checksums before and after equal in every log I sampled; the `src` diff is comment lines alone).
- H-R4: costs more than it says. Not one sentence but four things for the owner: the forms item's "the differential fails until both are changed", its silence on the markers outside the forms and on the second guard, the runner's new rule, and the probe's command.
- H-R5: stands, and by its own reason the `liquid_fine_mass` line is owed (I2). All 48 markers it brought are right.
- H-R6: stands (`a22563e` changes four files; every changed line of `test_static_guards.gd` is a comment line).
- H-R7: stands (`git diff --name-only 95a7d50..78393d7` over `src`, `data`, `*.tres`, `*.gd`, `project.godot`: no file). Its stated cost is real: I read the first 40 lines of the design draft and none of the six earlier commits' records.

### For the owner: CLAUDE.md

Not to be edited by a fix. Counts as they will stand after I2.

1. **Conventions, the forms item.** "A line `# In place: ...` marks every place a form repeats a law function's statements ... and `guard_in_place_copies_listed` pins the list: a change to such a law function is made in the function and in each copy (the differential fails until both are changed)".
   Exact: "A line `# In place: ...` marks every place a form repeats a law function's statements (`<Class>.<function>`, or words for a helper that left `src`) and four places outside the forms that do the same (`GasField.refresh_cell`, `GasField.refresh_list`, `LiquidBridge._drop_liquid`'s whole-cell drop, the condition at the head of the build's two direct entries); `guard_in_place_copies_listed` pins the list and `guard_in_place_no_near_miss` fails on a line that looks like a marker and is not one: a change to such a law function is made in the function and in each copy (a form's differential fails until both are changed; for the four other places the tests the guard's comment names, which for the build's entry condition were shown on three chosen changes alone)".
2. **Conventions, the W1 to W5 item.** "`GasField.refresh_list` repeats `refresh_cell`'s statements ... so a change to a law function of the field is made in both".
   Still true, but narrower than the code. Exact: "... so a change to a law function either walk writes in place (the field's, `CellWorld`'s sums, `GasPass._sole_gas`: each marked `# In place:`) is made in the function and in both walks".
3. **Conventions, nothing on the runner's rule.**
   Exact: "A unit suite lists every test it defines: `run_tests()` calls each `_test_...` function by name in its own body, a helper that is not a test is not named `_test_...`, and a suite whose `run_tests()` returns an empty Array fails (`unit_runner_every_suite_lists_its_tests`)."
4. **Key Commands, nothing on the probe.**
   Exact: "# Paint probe: the powder form and the paint's displacement, each against its reference in one process; it quits 0 whatever its figures (tests/perf/passes/REPORT.md, section 8); no -d" and `godot --path . --headless --script tests/perf/passes/paint_probe.gd`.

### Checks I ran

- **The `src` diff:** `git diff 95a7d50..a22563e -- src`. 48 added lines, each matching `^\+\s*# In place: [A-Za-z_]+\.[A-Za-z_]+$`; 0 removed. `git log --stat 95a7d50..a22563e -- project.godot` is empty. `git diff --name-only` over `*.gd *.tres *.uid` gives the six scripts and the probe's `.uid`.
- **Counts:** 151 marker lines under `src/cells` (grep), 151 entries in `IN_PLACE_COPIES`; `conductivity_of` at index 94 by hand, agreeing with `mutation-33`.
- **Markers read beside their law functions (all 48):**
  - `refresh_cell`'s 16 (`gas_field.gd:252-292`).
  - `refresh_list`'s 25 (`:356-425`).
  - The condition's 3 (`liquid_bridge.gd:818-820`, against `_take:2054`, `_enter_escaped:2012`, `_enter_overflow:2025-2027`).
  - `_drop_and_list`'s `compact` (`:1692`).
  - `_drop_liquid`'s 3 (`:1820`, `:1830-1831`).
  - Law functions read in `cell_world.gd` (`compact`, `is_room_taking`, `room`, `gas_quantity`, `owner_amount`, `powder_amount`, `liquid_amount`, `liquid_fine_mass`, `liquid_energy_share`, `body_coverage`, `mass_of`, `thermal_mass`, `thermal_mass_of`, `energy_share`, `e_ambient`), in `gas_field.gd:109-217`, and `GasPass._sole_gas`.
  - The other way: one unmarked copy found (I2). `FixedMath.mul_div` is written in place unmarked in three statements of `refresh_list`, as in form F3 (see Declined).
- **Mutation logs:**
  - Read: 4, 24, 29, 12, 32, 15 with 15c, 14, 16, 17 with 17c, 18 with 18c, 33.
  - Tabulated 1 to 10 and 20 to 31: the holder fails in each, none INVALID, checksums restored.
  - 11, 12, 13 and 32 each list "dropped by _drop_liquid" and "dropped by the build" cases.
  - Task 1's breaks 3, 5, 7. Task 3's two controller breaks and the scratch-tree run.
  - Task 4's `step3-mutation.log` (`HASHES DIFFER` in both scenes, 0 `RATIO forms` lines).
- **Whole-suite log (`logs/task-5/whole-suite.log`):** `Total: 1153  Passed: 1153  Failed: 0`; 0 `[FAIL]`, 0 WARNING, 0 SCRIPT ERROR; last line "godot_safe: no script error (Godot's exit status 0)". The report says the only edit after its start was to a Markdown file. `guard_entry_points_refuse_a_bare_debugger`: 22 entry points, 0 bare.
- **Figures recomputed from `run-1.log` to `run-3.log`:**
  - All eight powder and whole-tick medians and ratios of (8.2).
  - The gas and heat medians.
  - Both rows of (8.3).
  - The largest spread of a millisecond line: 3.33 percent, the line the record names.
  - The displacement's 5.06 percent.
  - The shares: 0.63 and 0.26 percent.
  - The spike's 84.3 against 132.1 us (`spike-3/README.md:51`).
- **COVERAGE rows:** every changed row has 5 separators before and after and paired backticks.
- **Three Godot runs of my own,** in a scratch copy of the head, one at a time, each with a time limit; the checkout was not touched (`git status` shows only `project.godot` before and after). Scratch: `/private/tmp/claude-501/s/920716249564/scratchpad/final-review/`.
  1. The probe on a changed `GasDisplacement.run` (M1): `logs/displacement-mutation.log`.
  2. `--suite=test_liquid_bridge_rest` on a changed `liquid_fine_mass`. The wrapper called it INVALID: my scratch copy lacked scripts under `tests/perf`, so the errors were parse errors for missing classes. Not used as evidence (`logs/mutation-liquid_fine_mass-halved.log`).
  3. The same suite on the complete scratch copy with the gentler change (I2), clean: `logs/mutation-liquid_fine_mass-less-one.log`.
  - No new crash report (two `Godot-*.ips`, Dec 25 and Dec 28).
- **One command of mine was refused by the signal-guard hook.** It extracted files and read their checksums in one command. It signalled nothing. I made the extraction and the read in separate commands, as the hook's message and the brief's note say; the controller may rule on that.

### Declined to judge

- The sand block design draft (`7cbfa37`): read to line 40 only. Its awake tick (14.7 ms) and section (8)'s `stroke` ticks after the paint (17.764 ms over the first 166) are different windows of the same scene; neither text mentions the other.
- The six commits before `78393d7`: checked only that they change no script, `.tres` or `project.godot`.
- "The sixteen hashes": `h_base.txt` and the task's hash files hold 13 hashes on 16 lines (three lines read "tick " with nothing, cut from the idle probe's "a tick mean"). The comparison is sound; the count in the plan, the ledger and the record's wording predates this plan.
- `FixedMath.mul_div` written in place without a marker (`gas_field.gd:410`, `:417`, `:425`; `heat_pass.gd:379`): the forms' practice since round 2, stated nowhere in the guard's comment.
- The integration runner has neither of the two rules Task 1 gave the unit runner: outside the plan.
- Markers or near misses outside `src/cells`: the guards read that directory alone, by their design. A grep of the rest of `src` finds none today.
- A suite that inherits `run_tests`, or whose tests live in a file not named `test_*.gd`: none exists; the rule would fail the first and not see the second.

### Assessment

**Ready to merge?** With fixes

**Reasoning:** No result changed, no gate is wrong on the tree, and the runner, both guards and the probe do what the plan asked. What stands between the branch and the owner is text that claims more than the logs show for the build's entry condition (I1), one owed marker with its count (I2), the archive the record already cites (I3), and the short list of record sentences above. That is one fix dispatch and the controller's closing commit.
