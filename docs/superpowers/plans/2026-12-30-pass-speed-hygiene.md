# Pass-Speed Hygiene (the four candidates of round 2's final review) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Close the four holes round 2's final review carried to the owner, none of which changes a result: the unit runner's two silent roads, the three places that repeat law text without a marker, a mistyped marker that no guard sees, and the missing figure for the powder form and the paint's displacement.

**Architecture:** Test-side changes and comment lines. The unit runner gains two failing results (an empty suite, a test defined and not listed). `src/cells` gains `# In place:` comment lines at three places and the pinned list grows with them; a second guard refuses a line that looks like a marker and is not one. A probe of record under `tests/perf/passes/` lays the sand block record's two scenes by the tick's own paint road and times each form against its reference in one process.

**Tech Stack:** Godot 4.8, GDScript. No new dependency.

**Spec:** There is no design document of its own for this plan; the owner asked for the four candidates in one line each ("do all 6", 2026-12-30, `docs/superpowers/sdd-records/2026-12-30-before-playtest/README.md`). What binds it:
- the pass-speed design `docs/superpowers/specs/2026-12-28-pass-speed-design.md`, section 15 (the markers, what holds a copy to its law function) and section 9 (every result identical);
- round 2's final review, `docs/superpowers/sdd-records/2026-12-28-pass-speed-round-2/final-review.md`: findings I3, M1 and M6 and the table "Section 4 candidates"; and the ledger's line on the runner's roads (`progress.md` beside it, the third `Task 12: minor (deferred)` line);
- the comment of `_test_in_place_copies_listed` in `tests/unit/test_static_guards.gd`, which names the three unmarked places and what holds each today;
- `CLAUDE.md`, Conventions. **`CLAUDE.md` is not edited by any task of this plan.**

A ruling the controller makes where these are silent is provisional and goes to the owner with the round's report.

## Global Constraints

- The work stands on the branch `feature/pass-speed-hygiene`, made from `experiment/blocky-grid`; whether it is merged is the owner's to say when the plan is closed.
- **Every result identical.** The only lines of `src/` this plan changes are comment lines (Task 2). After Task 2: each changed file of `src/cells` with its comments stripped is byte-equal to its text before; the sixteen state hashes of `tests/perf/liquids/bridge_probe.gd` and `tests/perf/liquids/idle_probe.gd` equal `tests/perf/passes/spike-1/hashes/h_base.txt`. No `.tres`, no golden and no pinned figure of a result changes.
- **A Godot run must never abort the engine.** Every run under `-d` goes through `tests/godot_safe.sh`, runs expected to fail included (a failing-first run, a mutation check). A run the wrapper calls INVALID or STOPPED is not green. Never set `GODOT_SAFE` by hand.
- Never use `@warning_ignore`. GDScript only. One class per file.
- A rule counts as held only by something that fails when the rule is broken: every new test's doc comment ends with a `Break:` sentence, and the task's report carries the log of a run in which that break was made and the test failed (the mutated text in the log's head).
- Each new test gets a row in `tests/COVERAGE.md` in the task that adds it.
- The unit suite's total is 1150 at the plan's start. A task states the total it leaves.
- Commits: stage by path; never `git add -A` or `git add .`; `project.godot` carries one line changed by the owner's editor and is never in a commit. Nothing is pushed.
- Stopping processes: signal only a process the session started, by the pid it had when started; never `pkill` or `killall`; give every run a time limit; one Godot run at a time.

## Review Focus

1. A suite file whose `run_tests` is correct but whose source the runner cannot read (an empty `source_code`): the runner must not fail it and must not pass an unlisted test silently either. Task 1's third test reads the files from disk for that reason.
2. A helper named `_test_...` that is not a test (it takes arguments, another test calls it): today there is none (1150 definitions, 1150 calls in 79 suites). Task 1's rule would list one as unlisted; the test's comment must say that such a helper is to be named otherwise.
3. A marker that is right in form and stands at the wrong place (above a statement that is not the copy): the pinned list cannot see it. Task 2's mutation run per marker is what shows each marker stands above text a test holds.
4. A marker line behind code, or with two `#`: the scanner passes it by without a word today. Task 3 makes each fail.
5. A probe whose two runs (the forms, the references) do not lay the same scene: every figure of Task 4 would compare unlike things. The probe prints both state hashes and says in one line whether they are equal, and refuses to print a ratio when they differ.

---

### Task 1: The unit runner lists an empty suite and a test that is not listed

**Files:**
- Modify: `tests/unit/run_unit_tests.gd` (`results_of`; a new static function)
- Test: `tests/unit/test_unit_runner.gd`
- Modify: `tests/COVERAGE.md` (the row `plan L1` and two new rows)

**Interfaces:**
- Produces: `static func unlisted_tests(source: String) -> PackedStringArray` in `run_unit_tests.gd`: the names, in the text's order, of the functions the text defines at a line's head as `func _test_<name>(` or `static func _test_<name>(` that the body of `run_tests` does not call. The body is the text from the line that begins `func run_tests(` or `static func run_tests(` up to the next line that begins `func ` or `static func `, or the text's end. A call is `_test_<name>(` in a line of that body, what stands behind the line's first `#` taken off, and not preceded by a letter, a digit or `_`. A text with no `run_tests` gives every `_test_` function it defines.
- Produces: `results_of(script, file_name)` keeps its four cases and gains two. A `run_tests()` that returns an empty Array gives one result, `{"name": file_name, "pass": false, "msg": "run_tests() returned an empty Array: the suite lists no test"}`. Behind a suite's own results, one result for each name of `unlisted_tests((script as Script).source_code)`: `{"name": file_name, "pass": false, "msg": "<name> is defined and not listed in run_tests()"}`.

- [ ] **Step 1: Write the failing tests** in `tests/unit/test_unit_runner.gd`, listed in its `run_tests`.

`_test_unit_runner_unlisted_tests` (result name `unit_runner_unlisted_tests`): five texts, each an exact equality on the `PackedStringArray` returned.

```gdscript
	var t1 := ("extends RefCounted\n\n\nstatic func run_tests() -> Array:\n\treturn [\n\t\t_test_a(),\n\t\t# _test_b(),\n\t]\n\n\n"
		+ "static func _test_a() -> Dictionary:\n\treturn {}\n\n\nstatic func _test_b() -> Dictionary:\n\treturn {}\n\n\n"
		+ "func _test_c() -> Dictionary:\n\treturn {}\n\n\nstatic func _helper_test_d() -> int:\n\treturn 0\n")
	var t2 := "extends RefCounted\n\n\nstatic func _test_a() -> Dictionary:\n\treturn {}\n"
	var t3 := ("extends RefCounted\n\n\nstatic func run_tests() -> Array:\n\treturn []\n\n\n"
		+ "static func other() -> Dictionary:\n\treturn _test_a()\n\n\nstatic func _test_a() -> Dictionary:\n\treturn {}\n")
	var t4 := ("extends RefCounted\n\n\nstatic func run_tests() -> Array:\n\tvar figures := {}\n\treturn [_test_a(figures), _test_b()]\n\n\n"
		+ "static func _test_a(_f: Dictionary) -> Dictionary:\n\treturn {}\n\n\nstatic func _test_b() -> Dictionary:\n\treturn {}\n")
	var t5 := ("extends RefCounted\n\n\nstatic func run_tests() -> Array:\n\treturn [not_test_a(), _test_ab()]\n\n\n"
		+ "static func _test_a() -> Dictionary:\n\treturn {}\n\n\nstatic func _test_ab() -> Dictionary:\n\treturn {}\n\n\n"
		+ "static func not_test_a() -> Dictionary:\n\treturn {}\n")
	# want: t1 ["_test_b", "_test_c"], t2 ["_test_a"], t3 ["_test_a"], t4 [], t5 ["_test_a"]
```

`_test_unit_runner_results_of_a_script` gains two cases, each an exact equality on the Array returned: (e) a script whose `run_tests` returns `[]` gives the one empty-suite result above with `"test_x.gd"`; (f) a script whose `run_tests` returns `[_test_a()]`, with `_test_a` returning `{"name": "a", "pass": true, "msg": "m"}` and a second function `_test_b` defined and not listed, gives that result and then `{"name": "test_x.gd", "pass": false, "msg": "_test_b is defined and not listed in run_tests()"}`.

`_test_unit_runner_every_suite_lists_its_tests` (result name `unit_runner_every_suite_lists_its_tests`): for every file `test_*.gd` of `res://tests/unit/`, read from disk with `FileAccess.get_file_as_string`, the text holds a `run_tests` and `RUNNER.unlisted_tests(text)` is empty; more than 70 files were read. The message names each file and name found. Its doc comment says that a helper which is not a test is not named `_test_...`.

- [ ] **Step 2: Run the one suite and see the three fail**

Run: `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd -- --suite=test_unit_runner`
Expected: the two new tests fail on the missing function (a script error the wrapper reports is a failing run of the right kind here; say so in the report), or, if a stub returning an empty list is put in first, `[FAIL]` on the two new tests and on the grown one.

- [ ] **Step 3: Implement `unlisted_tests` and the two cases of `results_of`** in `tests/unit/run_unit_tests.gd`, as the Interfaces block says. `results_of`'s doc comment names all six cases.

- [ ] **Step 4: Run the one suite green, then the whole suite**

Run the suite of Step 2: `Total: 6  Passed: 6  Failed: 0` under PARTIAL RUN. Then the whole suite: `Total: 1152  Passed: 1152  Failed: 0`, no WARNING, no SCRIPT ERROR, the wrapper's last line `godot_safe: no script error (Godot's exit status 0).`

- [ ] **Step 5: The breaks, each logged** (the mutated line in the log's head, the runner restored and its checksum equal afterwards): the empty-Array case taken out (case (e) fails); `unlisted_tests` returning an empty list (the first new test and case (f) fail); the comment not taken off a line (t1 gives `["_test_c"]`); the body read to the text's end (t3 gives `[]`); the test before the name's head dropped (t5 gives `[]`).

- [ ] **Step 6: `tests/COVERAGE.md`**: the row `plan L1` names the two new cases; one row each for `unit_runner_unlisted_tests` and `unit_runner_every_suite_lists_its_tests`.

- [ ] **Step 7: Commit**

```bash
git add tests/unit/run_unit_tests.gd tests/unit/test_unit_runner.gd tests/COVERAGE.md
git commit -m "test(runner): an empty suite and a test not listed in run_tests are listed as failed"
```

---

### Task 2: Markers on the three places that repeat law text without one

**Files:**
- Modify (comment lines alone): `src/cells/gas_field.gd` (`refresh_list`), `src/cells/liquid_bridge.gd` (`_drop_liquid`; the condition at the head of the two direct entries in `build`)
- Modify: `tests/unit/test_static_guards.gd` (`IN_PLACE_COPIES`; the comment of `_test_in_place_copies_listed`)
- Modify: `docs/superpowers/specs/2026-12-28-pass-speed-design.md` (section 15's count of markers), `tests/COVERAGE.md` (the row that gives the count, and the rows of the holders)
- Test (only if Step 3 finds no holder): the suite that holds the bridge's rest differentials

**Interfaces:**
- Consumes: the marker's two forms and the scanner as they stand (`IN_PLACE_PREFIX`, `in_place_lines`, `in_place_copies` in `tests/unit/test_static_guards.gd`; the comment of `_test_in_place_copies_listed` states the rules: one line `# In place: <Class>.<function>` for each function written in at that place, a nested one included, the calling function's line above the nested one's).
- Produces: `IN_PLACE_COPIES` longer by the new lines, in the files' order; the count 103 replaced by the new count wherever it is written (the design's section 15, `tests/COVERAGE.md`, the guard's comment and its `Break:` sentence).

- [ ] **Step 1: Read the three places and list the copies.** The final review's finding I3 names the functions: in `GasField.refresh_list`, `mass_of`, `thermal_mass_of`, `thermal_mass`, `e_ambient`, `tau_of`, `_kind_from`, `_density_from`, `_perm_from` and `room`; in `LiquidBridge._drop_liquid`, `liquid_energy_share`, `energy_share` and `compact`; at the head of the direct entries in `LiquidBridge.build`, the tests by which `_enter_escaped` and `_enter_overflow` find nothing for the cell and `_take`'s test of a sky cell. Check each against the code: the list in the report is yours, with the line each copy stands at, and a function the review names that is not in fact repeated there gets no marker and a sentence saying why.

- [ ] **Step 2: Write the guard's new expectation first.** Add the new lines to `IN_PLACE_COPIES` at their places and run `-- --suite=test_static_guards`: `guard_in_place_copies_listed` fails with the first difference at the first new line. Keep the log.

- [ ] **Step 3: For each copy, show what holds it.** One mutation run a copy: change the law function's statement (and the same statement in the test-side reference where the holding test compares against a reference that has its own copy), leave the marked copy as it is, run the holder's suite through the wrapper, and log the failing test. The holders the guard's comment names: `gas_field_refresh_list_is_refresh_cell` for `refresh_list`; `rest_direct_paths_write_the_worlds_own_words` for `_drop_liquid`. For the build's entry condition the comment says no holder is named: find the test of the rest suite's differentials against `ReferenceLiquidBridge` that fails when `_enter_escaped`'s test (then `_enter_overflow`'s, then `_take`'s sky test) is changed in the product's function and in that reference's own copy while the condition is left; if none fails, add one scene to that differential whose cells include one with an escaped entry at the cursor, one with an overflow entry and a sky cell, and show the three breaks on it. A copy for which no mutation can be shown by any array is recorded "no holder, by proof" with the proof in the report, after a wider scene was tried.

- [ ] **Step 4: Add the marker lines** in `src/cells` above each copy, in the form the rules give. Then prove the change is of comments alone: for each of the two files, its text at the task's base and its text now, each with every whole-line comment and every comment behind code taken off, are byte-equal (keep the script and its output).

- [ ] **Step 5: The guard's comment.** The sentences that name the three unmarked places become sentences that say they are marked and what holds each; the counts in the `Break:` sentence follow the new total.

- [ ] **Step 6: Run** `-- --suite=test_static_guards` green, the whole unit suite (the total is 1152, or 1153 with Step 3's scene if it is a test of its own: say which), and the sixteen hashes: `godot --path . --headless --script tests/perf/liquids/bridge_probe.gd` and `tests/perf/liquids/idle_probe.gd` without `-d`, their hash lines equal to `tests/perf/passes/spike-1/hashes/h_base.txt` line for line.

- [ ] **Step 7: The count in the documents.** `git grep -n 103 -- docs/superpowers/specs/2026-12-28-pass-speed-design.md tests/COVERAGE.md tests/unit/test_static_guards.gd` and replace each that counts the markers (macOS: no `\b` in the pattern). The rows of `tests/COVERAGE.md` for the holders say what each now holds.

- [ ] **Step 8: Commit**

```bash
git add src/cells/gas_field.gd src/cells/liquid_bridge.gd tests/unit/test_static_guards.gd tests/COVERAGE.md docs/superpowers/specs/2026-12-28-pass-speed-design.md
git commit -m "docs(cells): the three older copies of law text carry their markers, and the pinned list holds them"
```

---

### Task 3: A line that looks like a marker and is not one fails a guard

**Files:**
- Modify: `tests/unit/test_static_guards.gd` (a new static function and a new test)
- Modify: `tests/COVERAGE.md` (one row)

**Interfaces:**
- Consumes: `IN_PLACE_PREFIX`, `IN_PLACE_DIR`, `in_place_texts`.
- Produces: `static func in_place_near_misses(text: String, label: String) -> PackedStringArray`: as `label: <line number>: <the line, its edges stripped>`, every line of the text that holds a comment whose own text looks like a marker's head and that is not a marker line. A comment is the line from its first `#` on. It looks like a marker's head when, behind its leading `#` characters and blanks, it begins, case not regarded, with `in`, then nothing or one blank, `_` or `-`, then `place`, then blanks or none, then `:`. A marker line is one `in_place_lines` takes: the whole line, its edges stripped, begins with `IN_PLACE_PREFIX`.
- Produces: the test `_test_in_place_no_near_miss` (result name `guard_in_place_no_near_miss`).

- [ ] **Step 1: Write the failing test.** A fixture text, the near misses an exact equality:

```gdscript
	var fixture := ("\t# In place: CellWorld.mass_of\n"            # a marker: not a near miss
		+ "\t## In place: CellWorld.room\n"                          # 2: a doc line
		+ "\t#In place: CellWorld.room\n"                            # 3: no blank
		+ "\t# in place: CellWorld.room\n"                           # 4: the case
		+ "\t# In Place : CellWorld.room\n"                          # 5: the case and a blank before the colon
		+ "\t# Inplace: CellWorld.room\n\t# In-place: CellWorld.room\n"  # 6, 7
		+ "\tvar k := 1  # In place: CellWorld.idx\n"                # 8: behind code
		+ "\t# In place of the call, the loop\n"                     # prose: not one
		+ "\t## holds across a merge. Otherwise the slot is re-owned in place: the\n")  # prose: not one
	# want: lines 2 to 8, each as "fixture.gd: <n>: <the line stripped>"
```

and, over `in_place_texts(IN_PLACE_DIR)`, no near miss in any file of `src/cells` (the message lists each found), with more than 20 files read. Its doc comment ends with `Break:` naming two: the test of the case dropped (line 4 not found), and comments behind code not read (line 8 not found).

- [ ] **Step 2: Run** `-- --suite=test_static_guards`: the new test fails (the function is missing or a stub returns nothing).

- [ ] **Step 3: Implement `in_place_near_misses`.**

- [ ] **Step 4: Run the suite green**, then the whole unit suite: one more than Task 2 left.

- [ ] **Step 5: The two breaks, logged.** Then one more run that shows the guard on the tree itself: a copy of one marker of `src/cells/heat_pass.gd` changed to `# in place:` in a scratch copy of the tree, the guard failing and naming the file and line; the checkout is not edited for it.

- [ ] **Step 6: `tests/COVERAGE.md`** one row; the comment of `in_place_lines` says that a doc line and a marker behind code, which it does not take, are refused by this guard.

- [ ] **Step 7: Commit**

```bash
git add tests/unit/test_static_guards.gd tests/COVERAGE.md
git commit -m "test(guards): a line that looks like an In place marker and is not one fails"
```

---

### Task 4: The paint probe: the powder form and the paint's displacement, each against its reference

**Files:**
- Create: `tests/perf/passes/paint_probe.gd`
- Modify: `tests/perf/passes/REPORT.md` (a new section (8)), `tests/COVERAGE.md` (the row of M6's open figure, if one stands)
- Create: `tests/perf/passes/gates/paint-probe/` (the logs of the run of record and a `summary.txt`)

**Interfaces:**
- Consumes: `PassSpeedHelpers.vessel_tick`, `PassSpeedHelpers.set_references`, `PassSpeedHelpers.ticks_differ` (`tests/unit/pass_speed_helpers.gd`); `ReferenceGasDisplacement` (`tests/unit/reference_gas_displacement.gd`); the scenes of the controller's scratch probe `docs/superpowers/sdd-records/2026-12-28-pass-speed-round-2/sand-block/sand_block_probe.gd.txt`, modes `stroke` (12 rows) and `pour`, laid by `paint` events through `CellTick.apply_inputs` as that probe lays them; the entry guard every script entry point under `tests/` carries (`tests/unit/test_entry_guard.gd`).
- Produces: a probe run without `-d`, `godot --path . --headless --script tests/perf/passes/paint_probe.gd`, optional `-- --only=stroke|pour`. For each scene it lays the scene twice from one seed of events, once with the forms and once with the references installed, runs both the same number of ticks (`stroke`: 200 ticks; `pour`: 120), and prints: the two state hashes and one line saying they are equal, or `HASHES DIFFER` and no ratio; for each run the mean and max of the tick's `total`, `powder`, `gas` and `heat` over the ticks in which paint events were applied and over the ticks after them, taken in turn (forms, references, forms, references: two takes each inside the one process, the first take of each discarded as warm-up); the counts that say what the powder pass walked (chunks active, cells of them that hold powder); and, for the paint's displacement alone, the microseconds of `GasDisplacement.run` and of `ReferenceGasDisplacement`'s run over the same blobs on equal worlds, thirty turns each in turn, with a line saying the worlds they left are equal word for word. It quits 0 whatever the figures say.

- [ ] **Step 1: Write the probe** with the entry guard at the head of its `_init`, each scene's laying in one function used by both runs.

- [ ] **Step 2: Prove the script without figures**: `tests/godot_safe.sh --path . --headless -d --script tests/perf/passes/paint_probe.gd` runs to its end with no WARNING and no SCRIPT ERROR (the analyzer's warnings print only under `-d`); `-- --suite=test_entry_guard` green, which is what shows the probe refuses a bare `-d` run (do not make such a run by hand).

- [ ] **Step 3: Show the equality line can fail.** In a scratch copy of the tree, one statement of `PowderPass`'s walk changed: the probe prints `HASHES DIFFER` for the scene and no ratio. Log it. The checkout is not edited for it.

- [ ] **Step 4: The run of record.** Three runs of the probe in turn on a quiet machine (`uptime` before and after each in the log; a run taken at a load above 8 is taken again), no other Godot of this session running. `tests/perf/passes/gates/paint-probe/summary.txt` gives each run's figures and the medians.

- [ ] **Step 5: `tests/perf/passes/REPORT.md`, section (8)**: what the probe is and how it was run; the medians: the powder pass's and the whole tick's milliseconds with the forms and with the references in each scene and their ratio, the paint's displacement's microseconds a blob in both forms; the sentence of section (7) that says F9 has no figure in a scene with powder and the one that says the paint's displacement has none each gain a pointer to (8). Every figure names its log.

- [ ] **Step 6: The whole unit suite**, unchanged in its total from Task 3.

- [ ] **Step 7: Commit**

```bash
git add tests/perf/passes/paint_probe.gd tests/perf/passes/REPORT.md tests/perf/passes/gates/paint-probe tests/COVERAGE.md
git commit -m "perf(passes): the paint probe: the powder form and the paint's displacement against their references"
```

---

### Task 5: The coverage audit

**Files:**
- Modify: `tests/COVERAGE.md`

- [ ] **Step 1:** Every test this plan added has its row, and each row names the test by the name its suite lists. The rows that spoke of the three unmarked places, of the runner's silent roads and of the open figure say what stands now. The count of markers is one number in the design's section 15, in `tests/COVERAGE.md` and in the guard's comment, and it is the number of lines of `IN_PLACE_COPIES`.
- [ ] **Step 2:** `git grep` for "no marker", "not listed", "no figure" and "the owner's call" in `tests/COVERAGE.md`, `tests/unit/test_static_guards.gd`, `tests/perf/passes/REPORT.md` and the design: each sentence found that this plan made untrue is corrected, and each left standing is listed in the report with why it still holds.
- [ ] **Step 3:** The whole unit suite once more, and its total stated.
- [ ] **Step 4: Commit**

```bash
git add tests/COVERAGE.md
git commit -m "docs(coverage): the audit of the pass-speed hygiene plan"
```
